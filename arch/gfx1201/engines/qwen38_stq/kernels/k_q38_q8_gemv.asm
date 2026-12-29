; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; k_q38_q8_gemv.asm - RDNA4 (gfx1201, auto-translates to gfx1151)
; MLX 8-bit Affine (gs=64 or gs=128) Batched GEMV / 32-Token Tiled GEMM
;   out[b, row] = out_scale * sum_k x[b, k] * (scale[row, k/gs] * q[row, k] + bias[row, k/gs])
;
; Shape-optimized 4-wave WG (block_x=128, 4 rows per WG, 1 Wave32 per row):
;   - Dedicated 2x-unrolled B==1 decode fast path (256 elems/iter, 2x fewer
;     WAIT_LOADCNT stalls on hc.down K=10240 & hc.up K=320).
;   - Streams weights in 32-token register blocks (v[8..39] = 32 accumulators)
;     for B > 1, cutting Q8 weight traffic by 32x vs B=1 during prefill.
;   - Coalesced 128-byte (32 x u32) global weight loads; zero LDS (ds_bpermute).
;   - Supports K % 128 == 0 or 64 (e.g. K=320 for hc.up).
;   - Optional post-activation: act_mode=0 (none), act_mode=1 (SiLU).
;
; Kernarg (64B):
;   +0x00: u64 out_f32     (f32[B, N])
;   +0x08: u64 x_f32       (f32[B, K])
;   +0x10: u64 w_u32       (u32[N, K/4])
;   +0x18: u64 sc_bf16     (bf16[N, K/gs])
;   +0x20: u64 bi_bf16     (bf16[N, K/gs])
;   +0x28: u32 N           (output rows)
;   +0x2C: u32 K           (input cols, multiple of 64)
;   +0x30: u32 B           (batch tokens >= 1)
;   +0x34: u32 gs          (64 or 128)
;   +0x38: f32 out_scale   (0.0f -> 1.0f; e.g. 0.25f for HC down)
;   +0x3C: u32 act_mode    (0=linear, 1=SiLU)
;
; Launch: block_x = 128 (4 Wave32s),
;         grid_x  = ((N + 3) / 4) * ((B + 31) / 32) * 128,
;         lds_bytes = 0, VGPRs = 64
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "stq_isa.inc"

RDNA4_KERNEL_DESC 256, 64, 0, 64, 0, 0x80
times (256 - 64) db 0

; Helper macro: load & FMAC 4-token sub-group %1 (0..7) into accs v[8+%1*4 .. 11+%1*4]
; Uses s[46:47] as walking x_ptr, s31 = K*4, v3 = x_off, v[40:55] = 4 x B128, v[56:59] = w0..w3
%macro Q8_SUBGRP 2
    R4_S_CMP_LT_U32      R_IMM(%1 * 4), 26
    R4_S_CBRANCH_SCC0    %2
    R4_GLOBAL_LOAD_B128  40, 3, 46, 0               ; tok g*4 + 0
    R4_S_CMP_LT_U32      R_IMM(%1 * 4 + 1), 26
    R4_S_CBRANCH_SCC0    %%wt
    R4_S_ADD_CO_U32      48, 46, 31
    R4_S_ADD_CO_CI_U32   49, 47, R_IMM(0)
    R4_GLOBAL_LOAD_B128  44, 3, 48, 0               ; tok g*4 + 1
    R4_S_CMP_LT_U32      R_IMM(%1 * 4 + 2), 26
    R4_S_CBRANCH_SCC0    %%wt
    R4_S_ADD_CO_U32      50, 48, 31
    R4_S_ADD_CO_CI_U32   51, 49, R_IMM(0)
    R4_GLOBAL_LOAD_B128  48, 3, 50, 0               ; tok g*4 + 2
    R4_S_CMP_LT_U32      R_IMM(%1 * 4 + 3), 26
    R4_S_CBRANCH_SCC0    %%wt
    R4_S_ADD_CO_U32      52, 50, 31
    R4_S_ADD_CO_CI_U32   53, 51, R_IMM(0)
    R4_GLOBAL_LOAD_B128  52, 3, 52, 0               ; tok g*4 + 3
%%wt:
    R4_S_WAIT_LOADCNT    0
    R4_V_FMAC_F32_E32    (8 + %1 * 4 + 0), R_VSRC(56), 40
    R4_V_FMAC_F32_E32    (8 + %1 * 4 + 0), R_VSRC(57), 41
    R4_V_FMAC_F32_E32    (8 + %1 * 4 + 0), R_VSRC(58), 42
    R4_V_FMAC_F32_E32    (8 + %1 * 4 + 0), R_VSRC(59), 43
    R4_S_CMP_LT_U32      R_IMM(%1 * 4 + 1), 26
    R4_S_CBRANCH_SCC0    %2
    R4_V_FMAC_F32_E32    (8 + %1 * 4 + 1), R_VSRC(56), 44
    R4_V_FMAC_F32_E32    (8 + %1 * 4 + 1), R_VSRC(57), 45
    R4_V_FMAC_F32_E32    (8 + %1 * 4 + 1), R_VSRC(58), 46
    R4_V_FMAC_F32_E32    (8 + %1 * 4 + 1), R_VSRC(59), 47
    R4_S_CMP_LT_U32      R_IMM(%1 * 4 + 2), 26
    R4_S_CBRANCH_SCC0    %2
    R4_V_FMAC_F32_E32    (8 + %1 * 4 + 2), R_VSRC(56), 48
    R4_V_FMAC_F32_E32    (8 + %1 * 4 + 2), R_VSRC(57), 49
    R4_V_FMAC_F32_E32    (8 + %1 * 4 + 2), R_VSRC(58), 50
    R4_V_FMAC_F32_E32    (8 + %1 * 4 + 2), R_VSRC(59), 51
    R4_S_CMP_LT_U32      R_IMM(%1 * 4 + 3), 26
    R4_S_CBRANCH_SCC0    %2
    R4_V_FMAC_F32_E32    (8 + %1 * 4 + 3), R_VSRC(56), 52
    R4_V_FMAC_F32_E32    (8 + %1 * 4 + 3), R_VSRC(57), 53
    R4_V_FMAC_F32_E32    (8 + %1 * 4 + 3), R_VSRC(58), 54
    R4_V_FMAC_F32_E32    (8 + %1 * 4 + 3), R_VSRC(59), 55
%if %1 < 7
    R4_S_ADD_CO_U32      46, 52, 31
    R4_S_ADD_CO_CI_U32   47, 53, R_IMM(0)
%endif
%endmacro

%macro W32_RED4 1
%assign _xor 1
%rep 5
    R4_V_XOR_B32_E32     63, R_IMM(_xor), 1
    R4_V_LSHLREV_B32_E32 63, R_IMM(2), 63
    R4_DS_BPERMUTE_B32   40, 63, (%1 + 0)
    R4_DS_BPERMUTE_B32   41, 63, (%1 + 1)
    R4_DS_BPERMUTE_B32   42, 63, (%1 + 2)
    R4_DS_BPERMUTE_B32   43, 63, (%1 + 3)
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     (%1 + 0), R_VSRC(%1 + 0), 40
    R4_V_ADD_F32_E32     (%1 + 1), R_VSRC(%1 + 1), 41
    R4_V_ADD_F32_E32     (%1 + 2), R_VSRC(%1 + 2), 42
    R4_V_ADD_F32_E32     (%1 + 3), R_VSRC(%1 + 3), 43
%assign _xor (_xor * 2)
%endrep
%endmacro

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=out, s[6:7]=x, s[8:9]=w, s[10:11]=sc
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=bi, s14=N, s15=K, s16=B, s17=gs, s18=out_scale, s19=act_mode
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_EQ_U32      18, R_IMM(0)
    R4_S_CBRANCH_SCC0    .scale_ok
    R4_S_MOV_B32_LIT     18, 0x3F800000
.scale_ok:

    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 20, 2                    ; s20 = wave (0..3)

    ; Grid layout: n_blk_cnt = (N + 3) >> 2; b_blk = tgid / n_blk_cnt, n_blk = tgid % n_blk_cnt
    R4_S_ADD_CO_U32      21, 14, R_IMM(3)
    R4_S_LSHR_B32        21, 21, R_IMM(2)
    R4_S_MOV_B32         22, R_IMM(0)
    R4_S_MOV_B32         23, 2
.div_bn:
    R4_S_CMP_LT_U32      23, 21
    R4_S_CBRANCH_SCC1    .div_bn_done
    R4_S_SUB_CO_U32      23, 23, 21
    R4_S_ADD_CO_U32      22, 22, R_IMM(1)
    R4_S_BRANCH          .div_bn
.div_bn_done:

    ; row = n_blk * 4 + wave; exit if row >= N
    R4_S_LSHL_B32        24, 23, R_IMM(2)
    R4_S_ADD_CO_U32      24, 24, 20
    R4_S_CMP_LT_U32      24, 14
    R4_S_CBRANCH_SCC0    .done

    ; b0 = b_blk * 32; nb = min(32, B - b0)
    R4_S_LSHL_B32        25, 22, R_IMM(5)           ; s25 = b0
    R4_S_CMP_LT_U32      25, 16
    R4_S_CBRANCH_SCC0    .done
    R4_S_SUB_CO_U32      26, 16, 25
    R4_S_CMP_LT_U32      26, R_IMM(32)
    R4_S_CBRANCH_SCC1    .nb_ok
    R4_S_MOV_B32         26, R_IMM(32)              ; s26 = nb (1..32)
.nb_ok:

    ; Offset w_u32 += row * K
    R4_S_MUL_I32         27, 24, 15
    R4_S_MUL_HI_U32      28, 24, 15
    R4_S_ADD_CO_U32      8, 8, 27
    R4_S_ADD_CO_CI_U32   9, 9, 28

    ; sc_stride_bytes = (K / gs) * 2
    R4_S_MOV_B32         29, R_IMM(6)
    R4_S_CMP_EQ_U32      17, R_IMM(64)
    R4_S_CBRANCH_SCC1    .gs_is_64
    R4_S_MOV_B32         29, R_IMM(7)
.gs_is_64:
    R4_S_LSHR_B32        30, 15, 29
    R4_S_LSHL_B32        30, 30, R_IMM(1)
    R4_S_MUL_I32         27, 24, 30
    R4_S_MUL_HI_U32      28, 24, 30
    R4_S_ADD_CO_U32      10, 10, 27
    R4_S_ADD_CO_CI_U32   11, 11, 28
    R4_S_ADD_CO_U32      12, 12, 27
    R4_S_ADD_CO_CI_U32   13, 13, 28

    ; s[32:33] = x_base = x + b0 * (K * 4); s31 = K * 4
    R4_S_LSHL_B32        31, 15, R_IMM(2)
    R4_S_MUL_I32         27, 25, 31
    R4_S_MUL_HI_U32      28, 25, 31
    R4_S_ADD_CO_U32      32, 6, 27
    R4_S_ADD_CO_CI_U32   33, 7, 28

    ; Per-lane byte offsets within a 128-element chunk
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 1             ; v2 = w_off = lane * 4
    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 1             ; v3 = x_off = lane * 16
    R4_V_MOV_B32_E32     4, R_IMM(0)                ; v4 = sb_off
    R4_S_MOV_B32         40, R_IMM(2)               ; s40 = sb_step (2 for gs=128, 4 for gs=64)
    R4_S_CMP_EQ_U32      17, R_IMM(64)
    R4_S_CBRANCH_SCC0    .sb_init_ok
    R4_V_LSHRREV_B32_E32 4, R_IMM(4), 1
    R4_V_LSHLREV_B32_E32 4, R_IMM(1), 4
    R4_S_MOV_B32         40, R_IMM(4)
.sb_init_ok:

    R4_S_LSHR_B32        41, 15, R_IMM(7)           ; k_iters = K / 128
    R4_S_MOV_B32_LIT     42, 128                    ; w_step
    R4_S_MOV_B32_LIT     43, 512                    ; x_step

    ; === Dedicated 2x-unrolled B==1 decode fast path ===
    R4_S_CMP_EQ_U32      26, R_IMM(1)
    R4_S_CBRANCH_SCC0    .multi_tok_path

    R4_V_MOV_B32_E32     8, R_IMM(0)
    R4_S_LSHR_B32        54, 41, R_IMM(1)           ; pairs = k_iters / 2
    R4_S_CMP_EQ_U32      54, R_IMM(0)
    R4_S_CBRANCH_SCC1    .b1_odd_chk
    R4_S_MOV_B32_LIT     55, 256                    ; 2 * w_step
    R4_S_MOV_B32_LIT     56, 1024                   ; 2 * x_step
    R4_S_LSHL_B32        57, 40, R_IMM(1)           ; 2 * sb_step
    R4_V_ADD_NC_U32_E32  5, 40, 4                   ; v5 = sb_off + sb_step
.b1_pair_lp:
    ; Issue BOTH chunks (0 and +128) in flight together!
    R4_GLOBAL_LOAD_B32   60, 2, 8,  0
    R4_GLOBAL_LOAD_U16   61, 4, 10, 0
    R4_GLOBAL_LOAD_U16   62, 4, 12, 0
    R4_GLOBAL_LOAD_B128  40, 3, 32, 0
    R4_GLOBAL_LOAD_B32   48, 2, 8,  128
    R4_GLOBAL_LOAD_U16   49, 5, 10, 0
    R4_GLOBAL_LOAD_U16   50, 5, 12, 0
    R4_GLOBAL_LOAD_B128  44, 3, 32, 512
    R4_S_WAIT_LOADCNT    0

    ; Chunk 0
    R4_V_LSHLREV_B32_E32 61, R_IMM(16), 61
    R4_V_LSHLREV_B32_E32 62, R_IMM(16), 62
    R4_V_BFE_U32         56, R_VSRC(60), R_IMM(0),  R_IMM(8)
    R4_V_BFE_U32         57, R_VSRC(60), R_IMM(8),  R_IMM(8)
    R4_V_BFE_U32         58, R_VSRC(60), R_IMM(16), R_IMM(8)
    R4_V_BFE_U32         59, R_VSRC(60), R_IMM(24), R_IMM(8)
    R4_V_CVT_F32_U32_E32 56, R_VSRC(56)
    R4_V_CVT_F32_U32_E32 57, R_VSRC(57)
    R4_V_CVT_F32_U32_E32 58, R_VSRC(58)
    R4_V_CVT_F32_U32_E32 59, R_VSRC(59)
    R4_V_MUL_F32_E32     56, R_VSRC(56), 61
    R4_V_MUL_F32_E32     57, R_VSRC(57), 61
    R4_V_MUL_F32_E32     58, R_VSRC(58), 61
    R4_V_MUL_F32_E32     59, R_VSRC(59), 61
    R4_V_ADD_F32_E32     56, R_VSRC(56), 62
    R4_V_ADD_F32_E32     57, R_VSRC(57), 62
    R4_V_ADD_F32_E32     58, R_VSRC(58), 62
    R4_V_ADD_F32_E32     59, R_VSRC(59), 62
    R4_V_FMAC_F32_E32    8, R_VSRC(56), 40
    R4_V_FMAC_F32_E32    8, R_VSRC(57), 41
    R4_V_FMAC_F32_E32    8, R_VSRC(58), 42
    R4_V_FMAC_F32_E32    8, R_VSRC(59), 43

    ; Chunk 1
    R4_V_LSHLREV_B32_E32 49, R_IMM(16), 49
    R4_V_LSHLREV_B32_E32 50, R_IMM(16), 50
    R4_V_BFE_U32         56, R_VSRC(48), R_IMM(0),  R_IMM(8)
    R4_V_BFE_U32         57, R_VSRC(48), R_IMM(8),  R_IMM(8)
    R4_V_BFE_U32         58, R_VSRC(48), R_IMM(16), R_IMM(8)
    R4_V_BFE_U32         59, R_VSRC(48), R_IMM(24), R_IMM(8)
    R4_V_CVT_F32_U32_E32 56, R_VSRC(56)
    R4_V_CVT_F32_U32_E32 57, R_VSRC(57)
    R4_V_CVT_F32_U32_E32 58, R_VSRC(58)
    R4_V_CVT_F32_U32_E32 59, R_VSRC(59)
    R4_V_MUL_F32_E32     56, R_VSRC(56), 49
    R4_V_MUL_F32_E32     57, R_VSRC(57), 49
    R4_V_MUL_F32_E32     58, R_VSRC(58), 49
    R4_V_MUL_F32_E32     59, R_VSRC(59), 49
    R4_V_ADD_F32_E32     56, R_VSRC(56), 50
    R4_V_ADD_F32_E32     57, R_VSRC(57), 50
    R4_V_ADD_F32_E32     58, R_VSRC(58), 50
    R4_V_ADD_F32_E32     59, R_VSRC(59), 50
    R4_V_FMAC_F32_E32    8, R_VSRC(56), 44
    R4_V_FMAC_F32_E32    8, R_VSRC(57), 45
    R4_V_FMAC_F32_E32    8, R_VSRC(58), 46
    R4_V_FMAC_F32_E32    8, R_VSRC(59), 47

    R4_V_ADD_NC_U32_E32  2, 55, 2
    R4_V_ADD_NC_U32_E32  3, 56, 3
    R4_V_ADD_NC_U32_E32  4, 57, 4
    R4_V_ADD_NC_U32_E32  5, 57, 5
    R4_S_SUB_CO_U32      54, 54, R_IMM(1)
    R4_S_CMP_EQ_U32      54, R_IMM(0)
    R4_S_CBRANCH_SCC0    .b1_pair_lp

.b1_odd_chk:
    R4_S_AND_B32         54, 41, R_IMM(1)
    R4_S_CMP_EQ_U32      54, R_IMM(0)
    R4_S_CBRANCH_SCC1    .k_tail_chk
    R4_GLOBAL_LOAD_B32   60, 2, 8,  0
    R4_GLOBAL_LOAD_U16   61, 4, 10, 0
    R4_GLOBAL_LOAD_U16   62, 4, 12, 0
    R4_GLOBAL_LOAD_B128  40, 3, 32, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 61, R_IMM(16), 61
    R4_V_LSHLREV_B32_E32 62, R_IMM(16), 62
    R4_V_BFE_U32         56, R_VSRC(60), R_IMM(0),  R_IMM(8)
    R4_V_BFE_U32         57, R_VSRC(60), R_IMM(8),  R_IMM(8)
    R4_V_BFE_U32         58, R_VSRC(60), R_IMM(16), R_IMM(8)
    R4_V_BFE_U32         59, R_VSRC(60), R_IMM(24), R_IMM(8)
    R4_V_CVT_F32_U32_E32 56, R_VSRC(56)
    R4_V_CVT_F32_U32_E32 57, R_VSRC(57)
    R4_V_CVT_F32_U32_E32 58, R_VSRC(58)
    R4_V_CVT_F32_U32_E32 59, R_VSRC(59)
    R4_V_MUL_F32_E32     56, R_VSRC(56), 61
    R4_V_MUL_F32_E32     57, R_VSRC(57), 61
    R4_V_MUL_F32_E32     58, R_VSRC(58), 61
    R4_V_MUL_F32_E32     59, R_VSRC(59), 61
    R4_V_ADD_F32_E32     56, R_VSRC(56), 62
    R4_V_ADD_F32_E32     57, R_VSRC(57), 62
    R4_V_ADD_F32_E32     58, R_VSRC(58), 62
    R4_V_ADD_F32_E32     59, R_VSRC(59), 62
    R4_V_FMAC_F32_E32    8, R_VSRC(56), 40
    R4_V_FMAC_F32_E32    8, R_VSRC(57), 41
    R4_V_FMAC_F32_E32    8, R_VSRC(58), 42
    R4_V_FMAC_F32_E32    8, R_VSRC(59), 43
    R4_V_ADD_NC_U32_E32  2, 42, 2
    R4_V_ADD_NC_U32_E32  3, 43, 3
    R4_V_ADD_NC_U32_E32  4, 40, 4
    R4_S_BRANCH          .k_tail_chk

    ; === Multi-token path (B = 2..32 tiled register blocking) ===
.multi_tok_path:
%assign _a 8
%rep 32
    R4_V_MOV_B32_E32     _a, R_IMM(0)
%assign _a (_a + 1)
%endrep

    R4_S_CMP_EQ_U32      41, R_IMM(0)
    R4_S_CBRANCH_SCC1    .k_tail_chk

.k_loop:
    R4_GLOBAL_LOAD_B32   60, 2, 8,  0
    R4_GLOBAL_LOAD_U16   61, 4, 10, 0
    R4_GLOBAL_LOAD_U16   62, 4, 12, 0
    R4_S_MOV_B32         46, 32
    R4_S_MOV_B32         47, 33
    R4_GLOBAL_LOAD_B128  40, 3, 46, 0
    R4_S_CMP_LT_U32      R_IMM(1), 26
    R4_S_CBRANCH_SCC0    .k_w0_wt
    R4_S_ADD_CO_U32      48, 46, 31
    R4_S_ADD_CO_CI_U32   49, 47, R_IMM(0)
    R4_GLOBAL_LOAD_B128  44, 3, 48, 0
    R4_S_CMP_LT_U32      R_IMM(2), 26
    R4_S_CBRANCH_SCC0    .k_w0_wt
    R4_S_ADD_CO_U32      50, 48, 31
    R4_S_ADD_CO_CI_U32   51, 49, R_IMM(0)
    R4_GLOBAL_LOAD_B128  48, 3, 50, 0
    R4_S_CMP_LT_U32      R_IMM(3), 26
    R4_S_CBRANCH_SCC0    .k_w0_wt
    R4_S_ADD_CO_U32      52, 50, 31
    R4_S_ADD_CO_CI_U32   53, 51, R_IMM(0)
    R4_GLOBAL_LOAD_B128  52, 3, 52, 0
.k_w0_wt:
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHLREV_B32_E32 61, R_IMM(16), 61
    R4_V_LSHLREV_B32_E32 62, R_IMM(16), 62
    R4_V_BFE_U32         56, R_VSRC(60), R_IMM(0),  R_IMM(8)
    R4_V_BFE_U32         57, R_VSRC(60), R_IMM(8),  R_IMM(8)
    R4_V_BFE_U32         58, R_VSRC(60), R_IMM(16), R_IMM(8)
    R4_V_BFE_U32         59, R_VSRC(60), R_IMM(24), R_IMM(8)
    R4_V_CVT_F32_U32_E32 56, R_VSRC(56)
    R4_V_CVT_F32_U32_E32 57, R_VSRC(57)
    R4_V_CVT_F32_U32_E32 58, R_VSRC(58)
    R4_V_CVT_F32_U32_E32 59, R_VSRC(59)
    R4_V_MUL_F32_E32     56, R_VSRC(56), 61
    R4_V_MUL_F32_E32     57, R_VSRC(57), 61
    R4_V_MUL_F32_E32     58, R_VSRC(58), 61
    R4_V_MUL_F32_E32     59, R_VSRC(59), 61
    R4_V_ADD_F32_E32     56, R_VSRC(56), 62
    R4_V_ADD_F32_E32     57, R_VSRC(57), 62
    R4_V_ADD_F32_E32     58, R_VSRC(58), 62
    R4_V_ADD_F32_E32     59, R_VSRC(59), 62

    R4_V_FMAC_F32_E32    8,  R_VSRC(56), 40
    R4_V_FMAC_F32_E32    8,  R_VSRC(57), 41
    R4_V_FMAC_F32_E32    8,  R_VSRC(58), 42
    R4_V_FMAC_F32_E32    8,  R_VSRC(59), 43
    R4_S_CMP_LT_U32      R_IMM(1), 26
    R4_S_CBRANCH_SCC0    .k_next
    R4_V_FMAC_F32_E32    9,  R_VSRC(56), 44
    R4_V_FMAC_F32_E32    9,  R_VSRC(57), 45
    R4_V_FMAC_F32_E32    9,  R_VSRC(58), 46
    R4_V_FMAC_F32_E32    9,  R_VSRC(59), 47
    R4_S_CMP_LT_U32      R_IMM(2), 26
    R4_S_CBRANCH_SCC0    .k_next
    R4_V_FMAC_F32_E32    10, R_VSRC(56), 48
    R4_V_FMAC_F32_E32    10, R_VSRC(57), 49
    R4_V_FMAC_F32_E32    10, R_VSRC(58), 50
    R4_V_FMAC_F32_E32    10, R_VSRC(59), 51
    R4_S_CMP_LT_U32      R_IMM(3), 26
    R4_S_CBRANCH_SCC0    .k_next
    R4_V_FMAC_F32_E32    11, R_VSRC(56), 52
    R4_V_FMAC_F32_E32    11, R_VSRC(57), 53
    R4_V_FMAC_F32_E32    11, R_VSRC(58), 54
    R4_V_FMAC_F32_E32    11, R_VSRC(59), 55

    R4_S_ADD_CO_U32      46, 52, 31
    R4_S_ADD_CO_CI_U32   47, 53, R_IMM(0)
    Q8_SUBGRP            1, .k_next
    Q8_SUBGRP            2, .k_next
    Q8_SUBGRP            3, .k_next
    Q8_SUBGRP            4, .k_next
    Q8_SUBGRP            5, .k_next
    Q8_SUBGRP            6, .k_next
    Q8_SUBGRP            7, .k_next

.k_next:
    R4_V_ADD_NC_U32_E32  2, 42, 2
    R4_V_ADD_NC_U32_E32  3, 43, 3
    R4_V_ADD_NC_U32_E32  4, 40, 4
    R4_S_SUB_CO_U32      41, 41, R_IMM(1)
    R4_S_CMP_EQ_U32      41, R_IMM(0)
    R4_S_CBRANCH_SCC0    .k_loop

.k_tail_chk:
    R4_S_MOV_B32_LIT     41, 64
    R4_S_AND_B32         41, 15, 41
    R4_S_CMP_EQ_U32      41, R_IMM(0)
    R4_S_CBRANCH_SCC1    .k_reduce

    R4_V_CMP_GT_U32_E32  R_IMM(16), 1
    R4_S_AND_SAVEEXEC_B32 44, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .k_tail_done

    R4_GLOBAL_LOAD_B32   60, 2, 8,  0
    R4_GLOBAL_LOAD_U16   61, 4, 10, 0
    R4_GLOBAL_LOAD_U16   62, 4, 12, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 61, R_IMM(16), 61
    R4_V_LSHLREV_B32_E32 62, R_IMM(16), 62
    R4_V_BFE_U32         56, R_VSRC(60), R_IMM(0),  R_IMM(8)
    R4_V_BFE_U32         57, R_VSRC(60), R_IMM(8),  R_IMM(8)
    R4_V_BFE_U32         58, R_VSRC(60), R_IMM(16), R_IMM(8)
    R4_V_BFE_U32         59, R_VSRC(60), R_IMM(24), R_IMM(8)
    R4_V_CVT_F32_U32_E32 56, R_VSRC(56)
    R4_V_CVT_F32_U32_E32 57, R_VSRC(57)
    R4_V_CVT_F32_U32_E32 58, R_VSRC(58)
    R4_V_CVT_F32_U32_E32 59, R_VSRC(59)
    R4_V_MUL_F32_E32     56, R_VSRC(56), 61
    R4_V_MUL_F32_E32     57, R_VSRC(57), 61
    R4_V_MUL_F32_E32     58, R_VSRC(58), 61
    R4_V_MUL_F32_E32     59, R_VSRC(59), 61
    R4_V_ADD_F32_E32     56, R_VSRC(56), 62
    R4_V_ADD_F32_E32     57, R_VSRC(57), 62
    R4_V_ADD_F32_E32     58, R_VSRC(58), 62
    R4_V_ADD_F32_E32     59, R_VSRC(59), 62

    R4_S_MOV_B32         46, 32
    R4_S_MOV_B32         47, 33
    Q8_SUBGRP            0, .k_tail_done
    Q8_SUBGRP            1, .k_tail_done
    Q8_SUBGRP            2, .k_tail_done
    Q8_SUBGRP            3, .k_tail_done
    Q8_SUBGRP            4, .k_tail_done
    Q8_SUBGRP            5, .k_tail_done
    Q8_SUBGRP            6, .k_tail_done
    Q8_SUBGRP            7, .k_tail_done

.k_tail_done:
    R4_S_MOV_B32         S_EXEC_LO, 44

.k_reduce:
    R4_S_CMP_EQ_U32      26, R_IMM(1)
    R4_S_CBRANCH_SCC0    .k_red_multi
%assign _xor 1
%rep 5
    R4_V_XOR_B32_E32     63, R_IMM(_xor), 1
    R4_V_LSHLREV_B32_E32 63, R_IMM(2), 63
    R4_DS_BPERMUTE_B32   40, 63, 8
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     8, R_VSRC(8), 40
%assign _xor (_xor * 2)
%endrep
    R4_S_BRANCH          .scale_act

.k_red_multi:
    W32_RED4             8
%assign _sg 1
%rep 7
    R4_S_CMP_LT_U32      R_IMM(_sg * 4), 26
    R4_S_CBRANCH_SCC0    .scale_act
    W32_RED4             (8 + _sg * 4)
%assign _sg (_sg + 1)
%endrep

.scale_act:
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 44, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done

    R4_S_LSHL_B32        45, 14, R_IMM(2)
    R4_S_MUL_I32         27, 25, 45
    R4_S_MUL_HI_U32      28, 25, 45
    R4_S_ADD_CO_U32      4, 4, 27
    R4_S_ADD_CO_CI_U32   5, 5, 28
    R4_V_MOV_B32_E32     63, 24
    R4_V_LSHLREV_B32_E32 63, R_IMM(2), 63           ; row * 4

%assign _t 0
%rep 32
%if _t > 0
    R4_S_CMP_LT_U32      R_IMM(_t), 26
    R4_S_CBRANCH_SCC0    .done
    R4_S_ADD_CO_U32      4, 4, 45
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
%endif
    R4_V_MUL_F32_E32     (8 + _t), 18, (8 + _t)
    R4_S_CMP_EQ_U32      19, R_IMM(1)
    R4_S_CBRANCH_SCC0    .st_%[_t]
    R4_V_MUL_F32_LIT     40, 0xBFB8AA3B, (8 + _t)
    R4_V_EXP_F32_E32     40, R_VSRC(40)
    R4_V_ADD_F32_E32     40, R_F1, 40
    R4_V_RCP_F32_E32     40, R_VSRC(40)
    R4_V_MUL_F32_E32     (8 + _t), R_VSRC(8 + _t), 40
.st_%[_t]:
    R4_GLOBAL_STORE_B32  63, (8 + _t), 4, 0
%assign _t (_t + 1)
%endrep

.done:
    R4_S_ENDPGM
