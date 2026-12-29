; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; k_q38_q8_gemv.asm - RDNA4 (gfx1201, auto-translates to gfx1151)
; MLX 8-bit Affine (gs=64 or gs=128) Batched GEMV / Skinny GEMM
;   out[b, row] = out_scale * sum_k x[b, k] * (scale[row, k/gs] * q[row, k] + bias[row, k/gs])
;
; Shape-optimized 4-wave WG (block_x=128, 4 rows per WG, 1 Wave32 per row):
;   - Supports B = 1..64+ (streams weights in 4-token register blocks for B>1,
;     cutting weight traffic by 4x during prefill/MTP).
;   - Coalesced 128-byte (32 x u32) global weight loads: each lane reads 4
;     packed u8 weights (1 u32) per K-step of 128 elements (1 group for gs=128,
;     2 groups for gs=64 -> lane < 16 uses group g0, lane >= 16 uses g1).
;   - Zero LDS Uses DPP butterfly + permlanex16 for wave32 reduction.
;   - Optional post-activation: act_mode=0 (none), act_mode=1 (SiLU).
;
; Kernarg (64B):
;   +0x00: u64 out_f32     (f32[B, N])
;   +0x08: u64 x_f32       (f32[B, K])
;   +0x10: u64 w_u32       (u32[N, K/4])
;   +0x18: u64 sc_bf16     (bf16[N, K/gs])
;   +0x20: u64 bi_bf16     (bf16[N, K/gs])
;   +0x28: u32 N           (output rows)
;   +0x2C: u32 K           (input cols, multiple of 128)
;   +0x30: u32 B           (batch tokens >= 1)
;   +0x34: u32 gs          (64 or 128)
;   +0x38: f32 out_scale   (0.0f -> 1.0f; e.g. 0.25f for HC down)
;   +0x3C: u32 act_mode    (0=linear, 1=SiLU)
;
; Launch: block_x = 128 (4 Wave32s),
;         grid_x  = ((N + 3) / 4) * ((B + 3) / 4) * 128,
;         lds_bytes = 0, VGPRs = 48
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "stq_isa.inc"

RDNA4_KERNEL_DESC 256, 64, 0, 48, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=out, s[6:7]=x, s[8:9]=w, s[10:11]=sc
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=bi, s14=N, s15=K, s16=B, s17=gs, s18=out_scale, s19=act_mode
    R4_S_WAIT_KMCNT      0

    ; Default out_scale = 1.0f if 0
    R4_S_CMP_EQ_U32      18, R_IMM(0)
    R4_S_CBRANCH_SCC0    .scale_ok
    R4_S_MOV_B32_LIT     18, 0x3F800000
.scale_ok:

    ; Wave id (0..3) and lane id (0..31)
    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 20, 2                    ; s20 = wave (0..3)

    ; Grid layout: n_blk_cnt = (N + 3) >> 2; b_blk = tgid / n_blk_cnt, n_blk = tgid % n_blk_cnt
    R4_S_ADD_CO_U32      21, 14, R_IMM(3)
    R4_S_LSHR_B32        21, 21, R_IMM(2)           ; s21 = n_blk_cnt
    R4_S_MOV_B32         22, R_IMM(0)               ; b_blk
    R4_S_MOV_B32         23, 2                      ; n_blk
.div_bn:
    R4_S_CMP_LT_U32      23, 21
    R4_S_CBRANCH_SCC1    .div_bn_done
    R4_S_SUB_CO_U32      23, 23, 21
    R4_S_ADD_CO_U32      22, 22, R_IMM(1)
    R4_S_BRANCH          .div_bn
.div_bn_done:

    ; row = n_blk * 4 + wave; exit if row >= N
    R4_S_LSHL_B32        24, 23, R_IMM(2)
    R4_S_ADD_CO_U32      24, 24, 20                 ; s24 = row
    R4_S_CMP_LT_U32      24, 14
    R4_S_CBRANCH_SCC0    .done

    ; b0 = b_blk * 4; nb = min(4, B - b0)
    R4_S_LSHL_B32        25, 22, R_IMM(2)           ; s25 = b0
    R4_S_CMP_LT_U32      25, 16
    R4_S_CBRANCH_SCC0    .done
    R4_S_SUB_CO_U32      26, 16, 25                 ; rem = B - b0
    R4_S_CMP_LT_U32      26, R_IMM(4)
    R4_S_CBRANCH_SCC1    .nb_ok
    R4_S_MOV_B32         26, R_IMM(4)               ; s26 = nb (1..4)
.nb_ok:

    ; Offset w_u32 += row * K (since K/4 u32 = K bytes)
    R4_S_MUL_I32         27, 24, 15
    R4_S_MUL_HI_U32      28, 24, 15
    R4_S_ADD_CO_U32      8, 8, 27
    R4_S_ADD_CO_CI_U32   9, 9, 28

    ; sc_stride_bytes = (K / gs) * 2
    R4_S_MOV_B32         29, R_IMM(6)               ; shift=6 for gs=64
    R4_S_CMP_EQ_U32      17, R_IMM(64)
    R4_S_CBRANCH_SCC1    .gs_is_64
    R4_S_MOV_B32         29, R_IMM(7)               ; shift=7 for gs=128
.gs_is_64:
    R4_S_LSHR_B32        30, 15, 29                 ; K / gs
    R4_S_LSHL_B32        30, 30, R_IMM(1)           ; sc_row_bytes
    R4_S_MUL_I32         27, 24, 30
    R4_S_MUL_HI_U32      28, 24, 30
    R4_S_ADD_CO_U32      10, 10, 27
    R4_S_ADD_CO_CI_U32   11, 11, 28
    R4_S_ADD_CO_U32      12, 12, 27
    R4_S_ADD_CO_CI_U32   13, 13, 28

    ; X row pointers for b0..b0+3 (clamped to b0+nb-1 so loads are always in-bounds)
    R4_S_LSHL_B32        31, 15, R_IMM(2)           ; s31 = x_row_bytes = K * 4
    R4_S_MUL_I32         27, 25, 31
    R4_S_MUL_HI_U32      28, 25, 31
    R4_S_ADD_CO_U32      32, 6, 27
    R4_S_ADD_CO_CI_U32   33, 7, 28                  ; s[32:33] = x0
    R4_S_MOV_B32         34, 32
    R4_S_MOV_B32         35, 33
    R4_S_MOV_B32         36, 32
    R4_S_MOV_B32         37, 33
    R4_S_MOV_B32         38, 32
    R4_S_MOV_B32         39, 33
    R4_S_CMP_LT_U32      R_IMM(1), 26
    R4_S_CBRANCH_SCC0    .xptrs_ok
    R4_S_ADD_CO_U32      34, 32, 31
    R4_S_ADD_CO_CI_U32   35, 33, R_IMM(0)           ; x1
    R4_S_CMP_LT_U32      R_IMM(2), 26
    R4_S_CBRANCH_SCC0    .xptrs_ok
    R4_S_ADD_CO_U32      36, 34, 31
    R4_S_ADD_CO_CI_U32   37, 35, R_IMM(0)           ; x2
    R4_S_CMP_LT_U32      R_IMM(3), 26
    R4_S_CBRANCH_SCC0    .xptrs_ok
    R4_S_ADD_CO_U32      38, 36, 31
    R4_S_ADD_CO_CI_U32   39, 37, R_IMM(0)           ; x3
.xptrs_ok:

    ; Per-lane byte offsets within a 128-element chunk:
    ;   w_off = lane * 4 (u32 -> 4 bytes = 4 quantized weights)
    ;   x_off = lane * 16 (4 f32s)
    ;   sb_lane_off = (gs==64) ? ((lane >> 4) * 2) : 0
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 1             ; v2 = w_off
    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 1             ; v3 = x_off
    R4_V_MOV_B32_E32     4, R_IMM(0)                ; v4 = sb_off
    R4_S_MOV_B32         40, R_IMM(2)               ; s40 = sb_step_bytes (2 for gs=128, 4 for gs=64)
    R4_S_CMP_EQ_U32      17, R_IMM(64)
    R4_S_CBRANCH_SCC0    .sb_init_ok
    R4_V_LSHRREV_B32_E32 4, R_IMM(4), 1
    R4_V_LSHLREV_B32_E32 4, R_IMM(1), 4             ; (lane >= 16) ? 2 : 0
    R4_S_MOV_B32         40, R_IMM(4)
.sb_init_ok:

    ; Zero 4 accumulators v8..v11
    R4_V_MOV_B32_E32     8,  R_IMM(0)
    R4_V_MOV_B32_E32     9,  R_IMM(0)
    R4_V_MOV_B32_E32     10, R_IMM(0)
    R4_V_MOV_B32_E32     11, R_IMM(0)

    ; Loop k_blk = K / 128 iterations, plus optional 64-elem tail (e.g. K=320)
    R4_S_LSHR_B32        41, 15, R_IMM(7)           ; s41 = k_iters
    R4_S_MOV_B32_LIT     42, 128                    ; w_step = 128 B
    R4_S_MOV_B32_LIT     43, 512                    ; x_step = 512 B
    R4_S_CMP_EQ_U32      41, R_IMM(0)
    R4_S_CBRANCH_SCC1    .k_tail_chk

.k_loop:
    R4_GLOBAL_LOAD_B32   12, 2, 8,  0               ; v12 = packed 4x u8 weights
    R4_GLOBAL_LOAD_U16   13, 4, 10, 0               ; v13 = bf16 scale
    R4_GLOBAL_LOAD_U16   14, 4, 12, 0               ; v14 = bf16 bias
    R4_GLOBAL_LOAD_B128  16, 3, 32, 0               ; v[16:19] = x0[0..3]
    R4_S_CMP_LT_U32      R_IMM(1), 26
    R4_S_CBRANCH_SCC0    .ld_wait
    R4_GLOBAL_LOAD_B128  20, 3, 34, 0               ; v[20:23] = x1[0..3]
    R4_S_CMP_LT_U32      R_IMM(2), 26
    R4_S_CBRANCH_SCC0    .ld_wait
    R4_GLOBAL_LOAD_B128  24, 3, 36, 0               ; v[24:27] = x2[0..3]
    R4_S_CMP_LT_U32      R_IMM(3), 26
    R4_S_CBRANCH_SCC0    .ld_wait
    R4_GLOBAL_LOAD_B128  28, 3, 38, 0               ; v[28:31] = x3[0..3]
.ld_wait:
    R4_S_WAIT_LOADCNT    0

    ; Unpack scale & bias -> f32
    R4_V_LSHLREV_B32_E32 13, R_IMM(16), 13          ; v13 = scale f32
    R4_V_LSHLREV_B32_E32 14, R_IMM(16), 14          ; v14 = bias f32

    ; Unpack 4 u8 weights -> f32 w0..w3 in v32..v35
    R4_V_BFE_U32         32, R_VSRC(12), R_IMM(0),  R_IMM(8)
    R4_V_BFE_U32         33, R_VSRC(12), R_IMM(8),  R_IMM(8)
    R4_V_BFE_U32         34, R_VSRC(12), R_IMM(16), R_IMM(8)
    R4_V_BFE_U32         35, R_VSRC(12), R_IMM(24), R_IMM(8)
    R4_V_CVT_F32_U32_E32 32, R_VSRC(32)
    R4_V_CVT_F32_U32_E32 33, R_VSRC(33)
    R4_V_CVT_F32_U32_E32 34, R_VSRC(34)
    R4_V_CVT_F32_U32_E32 35, R_VSRC(35)
    R4_V_MUL_F32_E32     32, R_VSRC(32), 13
    R4_V_MUL_F32_E32     33, R_VSRC(33), 13
    R4_V_MUL_F32_E32     34, R_VSRC(34), 13
    R4_V_MUL_F32_E32     35, R_VSRC(35), 13
    R4_V_ADD_F32_E32     32, R_VSRC(32), 14
    R4_V_ADD_F32_E32     33, R_VSRC(33), 14
    R4_V_ADD_F32_E32     34, R_VSRC(34), 14
    R4_V_ADD_F32_E32     35, R_VSRC(35), 14

    ; Accumulate token 0
    R4_V_FMAC_F32_E32    8, R_VSRC(32), 16
    R4_V_FMAC_F32_E32    8, R_VSRC(33), 17
    R4_V_FMAC_F32_E32    8, R_VSRC(34), 18
    R4_V_FMAC_F32_E32    8, R_VSRC(35), 19

    R4_S_CMP_LT_U32      R_IMM(1), 26
    R4_S_CBRANCH_SCC0    .k_next
    R4_V_FMAC_F32_E32    9, R_VSRC(32), 20
    R4_V_FMAC_F32_E32    9, R_VSRC(33), 21
    R4_V_FMAC_F32_E32    9, R_VSRC(34), 22
    R4_V_FMAC_F32_E32    9, R_VSRC(35), 23

    R4_S_CMP_LT_U32      R_IMM(2), 26
    R4_S_CBRANCH_SCC0    .k_next
    R4_V_FMAC_F32_E32    10, R_VSRC(32), 24
    R4_V_FMAC_F32_E32    10, R_VSRC(33), 25
    R4_V_FMAC_F32_E32    10, R_VSRC(34), 26
    R4_V_FMAC_F32_E32    10, R_VSRC(35), 27

    R4_S_CMP_LT_U32      R_IMM(3), 26
    R4_S_CBRANCH_SCC0    .k_next
    R4_V_FMAC_F32_E32    11, R_VSRC(32), 28
    R4_V_FMAC_F32_E32    11, R_VSRC(33), 29
    R4_V_FMAC_F32_E32    11, R_VSRC(34), 30
    R4_V_FMAC_F32_E32    11, R_VSRC(35), 31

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

    ; Tail 64 elements (lanes 0..15 active, 1 group for gs=64)
    R4_V_CMP_GT_U32_E32  R_IMM(16), 1
    R4_S_AND_SAVEEXEC_B32 44, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .k_tail_done

    R4_GLOBAL_LOAD_B32   12, 2, 8,  0
    R4_GLOBAL_LOAD_U16   13, 4, 10, 0
    R4_GLOBAL_LOAD_U16   14, 4, 12, 0
    R4_GLOBAL_LOAD_B128  16, 3, 32, 0
    R4_S_CMP_LT_U32      R_IMM(1), 26
    R4_S_CBRANCH_SCC0    .tld_wait
    R4_GLOBAL_LOAD_B128  20, 3, 34, 0
    R4_S_CMP_LT_U32      R_IMM(2), 26
    R4_S_CBRANCH_SCC0    .tld_wait
    R4_GLOBAL_LOAD_B128  24, 3, 36, 0
    R4_S_CMP_LT_U32      R_IMM(3), 26
    R4_S_CBRANCH_SCC0    .tld_wait
    R4_GLOBAL_LOAD_B128  28, 3, 38, 0
.tld_wait:
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHLREV_B32_E32 13, R_IMM(16), 13
    R4_V_LSHLREV_B32_E32 14, R_IMM(16), 14
    R4_V_BFE_U32         32, R_VSRC(12), R_IMM(0),  R_IMM(8)
    R4_V_BFE_U32         33, R_VSRC(12), R_IMM(8),  R_IMM(8)
    R4_V_BFE_U32         34, R_VSRC(12), R_IMM(16), R_IMM(8)
    R4_V_BFE_U32         35, R_VSRC(12), R_IMM(24), R_IMM(8)
    R4_V_CVT_F32_U32_E32 32, R_VSRC(32)
    R4_V_CVT_F32_U32_E32 33, R_VSRC(33)
    R4_V_CVT_F32_U32_E32 34, R_VSRC(34)
    R4_V_CVT_F32_U32_E32 35, R_VSRC(35)
    R4_V_MUL_F32_E32     32, R_VSRC(32), 13
    R4_V_MUL_F32_E32     33, R_VSRC(33), 13
    R4_V_MUL_F32_E32     34, R_VSRC(34), 13
    R4_V_MUL_F32_E32     35, R_VSRC(35), 13
    R4_V_ADD_F32_E32     32, R_VSRC(32), 14
    R4_V_ADD_F32_E32     33, R_VSRC(33), 14
    R4_V_ADD_F32_E32     34, R_VSRC(34), 14
    R4_V_ADD_F32_E32     35, R_VSRC(35), 14

    R4_V_FMAC_F32_E32    8, R_VSRC(32), 16
    R4_V_FMAC_F32_E32    8, R_VSRC(33), 17
    R4_V_FMAC_F32_E32    8, R_VSRC(34), 18
    R4_V_FMAC_F32_E32    8, R_VSRC(35), 19

    R4_S_CMP_LT_U32      R_IMM(1), 26
    R4_S_CBRANCH_SCC0    .k_tail_done
    R4_V_FMAC_F32_E32    9, R_VSRC(32), 20
    R4_V_FMAC_F32_E32    9, R_VSRC(33), 21
    R4_V_FMAC_F32_E32    9, R_VSRC(34), 22
    R4_V_FMAC_F32_E32    9, R_VSRC(35), 23

    R4_S_CMP_LT_U32      R_IMM(2), 26
    R4_S_CBRANCH_SCC0    .k_tail_done
    R4_V_FMAC_F32_E32    10, R_VSRC(32), 24
    R4_V_FMAC_F32_E32    10, R_VSRC(33), 25
    R4_V_FMAC_F32_E32    10, R_VSRC(34), 26
    R4_V_FMAC_F32_E32    10, R_VSRC(35), 27

    R4_S_CMP_LT_U32      R_IMM(3), 26
    R4_S_CBRANCH_SCC0    .k_tail_done
    R4_V_FMAC_F32_E32    11, R_VSRC(32), 28
    R4_V_FMAC_F32_E32    11, R_VSRC(33), 29
    R4_V_FMAC_F32_E32    11, R_VSRC(34), 30
    R4_V_FMAC_F32_E32    11, R_VSRC(35), 31

.k_tail_done:
    R4_S_MOV_B32         S_EXEC_LO, 44

.k_reduce:

    ; Wave32 butterfly reduction via ds_bpermute (100% gfx1201 + gfx1151 clean)
    ; XOR masks: 1, 2, 4, 8, 16
%assign _xor 1
%rep 5
    R4_V_XOR_B32_E32     40, R_IMM(_xor), 1
    R4_V_LSHLREV_B32_E32 40, R_IMM(2), 40
    R4_DS_BPERMUTE_B32   41, 40, 8
    R4_DS_BPERMUTE_B32   42, 40, 9
    R4_DS_BPERMUTE_B32   43, 40, 10
    R4_DS_BPERMUTE_B32   44, 40, 11
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     8,  R_VSRC(8),  41
    R4_V_ADD_F32_E32     9,  R_VSRC(9),  42
    R4_V_ADD_F32_E32     10, R_VSRC(10), 43
    R4_V_ADD_F32_E32     11, R_VSRC(11), 44
%assign _xor (_xor * 2)
%endrep

    ; Apply out_scale (s18) and optional SiLU (s19 == 1)
    R4_V_MUL_F32_E32     8,  18, 8
    R4_V_MUL_F32_E32     9,  18, 9
    R4_V_MUL_F32_E32     10, 18, 10
    R4_V_MUL_F32_E32     11, 18, 11

    R4_S_CMP_EQ_U32      19, R_IMM(1)
    R4_S_CBRANCH_SCC0    .store_out
%assign _r 8
%rep 4
    R4_V_MUL_F32_LIT     41, 0xBFB8AA3B, _r         ; -x * log2(e)
    R4_V_EXP_F32_E32     41, R_VSRC(41)
    R4_V_ADD_F32_E32     41, R_F1, 41
    R4_V_RCP_F32_E32     41, R_VSRC(41)
    R4_V_MUL_F32_E32     _r, R_VSRC(_r), 41
%assign _r (_r + 1)
%endrep

.store_out:
    ; Lane 0 writes out[(b0 + t) * N + row] for t = 0..nb-1
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 44, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done

    R4_S_LSHL_B32        45, 14, R_IMM(2)           ; out_row_bytes = N * 4
    R4_S_MUL_I32         27, 25, 45
    R4_S_MUL_HI_U32      28, 25, 45
    R4_S_ADD_CO_U32      4, 4, 27
    R4_S_ADD_CO_CI_U32   5, 5, 28
    R4_V_MOV_B32_E32     40, 24
    R4_V_LSHLREV_B32_E32 40, R_IMM(2), 40           ; row * 4

    R4_GLOBAL_STORE_B32  40, 8, 4, 0
    R4_S_CMP_LT_U32      R_IMM(1), 26
    R4_S_CBRANCH_SCC0    .done
    R4_S_ADD_CO_U32      4, 4, 45
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_GLOBAL_STORE_B32  40, 9, 4, 0
    R4_S_CMP_LT_U32      R_IMM(2), 26
    R4_S_CBRANCH_SCC0    .done
    R4_S_ADD_CO_U32      4, 4, 45
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_GLOBAL_STORE_B32  40, 10, 4, 0
    R4_S_CMP_LT_U32      R_IMM(3), 26
    R4_S_CBRANCH_SCC0    .done
    R4_S_ADD_CO_U32      4, 4, 45
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_GLOBAL_STORE_B32  40, 11, 4, 0

.done:
    R4_S_ENDPGM
