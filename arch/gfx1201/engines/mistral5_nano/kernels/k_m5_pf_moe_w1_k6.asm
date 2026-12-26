; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_pf_moe_w1_k6.asm - RDNA4 (gfx1201) Grouped Wide-M
;   Prefill MoE w1 (K=768 -> N=4096) + Fused exact clamped_relu2 Epilogue
;   EXL3-INT8 K2=6 (3.0 bpw, 96B/tile, BM=32 = 2x16 INT8 WMMA per weight read)
;
; Consumes CSR + BM=32 tile descriptors from k_m5_pf_router_sort.asm:
;   - Each WG handles 1 active tile (le, off, cnt in 1..32) x 128 N-cols (nb=0..31)
;   - Decodes each K2=6 trellis tile ONCE for all 1..32 tokens routed to expert le
;   - Dynamically skips 2nd M-tile WMMA when cnt <= 16
;   - Writes contiguous CSR-sorted output exp_mid[(off + r), 4096] (100% coalesced)
;   - Define -DNO_CRELU2 to omit clamped_relu2 for linear-only debugging
;
; Kernarg (96B):
;   +0x00: u64 exp_mid_f32      (f32[P,4096] if w2_suh==0; or exp_mid_q8[(ti*32+nb)*4224] if w2_suh!=0;
;                                or z_q8_out[(ti*6+kb)*4224] in Mode Q when stride_trellis==0)
;   +0x08: u64 w1_trellis_base  (expert le at + le * stride_trellis; 1,179,648B)
;   +0x10: u64 w1_suh_base      (fp16[n_loc, K], or 0 to read pre-quantized z_q8 from +0x20)
;   +0x18: u64 w1_svh_base      (fp16[n_loc, 4096], expert le at + le * 8192)
;   +0x20: u64 x_f32_base       (f32[M, K], or z_q8[(ti*6+kb)*4224] when w1_suh_base==0)
;   +0x28: u64 sorted_tok       (u32[P], token index in 0..M-1)
;   +0x30: u64 tile_exp         (u32[max_tiles], local expert le)
;   +0x38: u64 tile_off         (u32[max_tiles], CSR start offset)
;   +0x40: u64 tile_cnt         (u32[max_tiles], count 1..32)
;   +0x48: u64 meta             (u32[4]: meta[0] = n_tiles)
;   +0x50: u32 stride_trellis   (1179648 for GEMM, or 0 for Mode Q pre-quantize z_in->z_q8)
;   +0x54: u32 K                (768, multiple of 128)
;   +0x58: u64 w2_suh_base      (0 = FP32 exp_mid_f32 out; non-0 = FUSED w2_suh+FWHT128->exp_mid_q8 out)
;
; Launch:
;   Mode Q (stride_trellis==0): block_x=256, grid_x=(max_tiles*6)*256, lds_bytes=0
;   GEMM   (stride_trellis!=0): block_x=256, grid_x=(max_tiles*32)*256, lds_bytes=8192
;   VGPRs = 64 (v0..v63)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"
%include "pf_isa.inc"

RDNA4_KERNEL_DESC 256, 96, 8192, 64, 0, 0x80
times (256 - 64) db 0

; K2=6 prefill quad0->v18, quad1->(v29,v28,v30,v31); w0=v24, w1=v25, s_hi=v13, s_lo=v14
%macro PF_DECODE_K6_HEAD 0
    R4_V_ALIGNBIT_B32    26, R_VSRC(24), R_VSRC(25), R_VSRC(13) ; u_hi
    R4_V_ALIGNBIT_B32    27, R_VSRC(24), R_VSRC(25), R_VSRC(14) ; u_lo
    R4_V_LSHRREV_B32_E32 29, R_IMM(16), 26
    R4_V_BFE_U32         28, R_VSRC(26), R_IMM(13), R_IMM(16)
    R4_V_BFE_U32         30, R_VSRC(26), R_IMM(10), R_IMM(16)
    R4_V_BFE_U32         31, R_VSRC(26), R_IMM(7),  R_IMM(16)
    R4_V_MUL_U32_U24_E32 29, 24, 29
    R4_V_MUL_U32_U24_E32 28, 24, 28
    R4_V_MUL_U32_U24_E32 30, 24, 30
    R4_V_MUL_U32_U24_E32 31, 24, 31
    R4_V_SAD_U8          29, R_VSRC(29), R_IMM(0), 40
    R4_V_SAD_U8          28, R_VSRC(28), R_IMM(0), 40
    R4_V_SAD_U8          30, R_VSRC(30), R_IMM(0), 40
    R4_V_SAD_U8          31, R_VSRC(31), R_IMM(0), 40
    R4_V_LSHRREV_B32_E32 29, R_IMM(2), 29
    R4_V_LSHRREV_B32_E32 28, R_IMM(2), 28
    R4_V_LSHRREV_B32_E32 30, R_IMM(2), 30
    R4_V_LSHRREV_B32_E32 31, R_IMM(2), 31
    R4_V_PERM_B32        28, R_VSRC(28), R_VSRC(29), 44
    R4_V_PERM_B32        30, R_VSRC(31), R_VSRC(30), 44
    R4_V_PERM_B32        18, R_VSRC(30), R_VSRC(28), 45
    R4_V_BFE_U32         29, R_VSRC(26), R_IMM(4), R_IMM(16)
    R4_V_BFE_U32         28, R_VSRC(26), R_IMM(1), R_IMM(16)
    R4_V_BFE_U32         30, R_VSRC(27), R_IMM(3), R_IMM(16)
    R4_V_AND_B32_E32     31, 49, 27
%endmacro

%macro PF_DECODE_K6_TAIL 0
    R4_V_MUL_U32_U24_E32 29, 24, 29
    R4_V_MUL_U32_U24_E32 28, 24, 28
    R4_V_MUL_U32_U24_E32 30, 24, 30
    R4_V_MUL_U32_U24_E32 31, 24, 31
    R4_V_SAD_U8          29, R_VSRC(29), R_IMM(0), 40
    R4_V_SAD_U8          28, R_VSRC(28), R_IMM(0), 40
    R4_V_SAD_U8          30, R_VSRC(30), R_IMM(0), 40
    R4_V_SAD_U8          31, R_VSRC(31), R_IMM(0), 40
    R4_V_LSHRREV_B32_E32 29, R_IMM(2), 29
    R4_V_LSHRREV_B32_E32 28, R_IMM(2), 28
    R4_V_LSHRREV_B32_E32 30, R_IMM(2), 30
    R4_V_LSHRREV_B32_E32 31, R_IMM(2), 31
    R4_V_PERM_B32        28, R_VSRC(28), R_VSRC(29), 44
    R4_V_PERM_B32        30, R_VSRC(31), R_VSRC(30), 44
    R4_V_PERM_B32        19, R_VSRC(30), R_VSRC(28), 45
%endmacro

; Uses v17 (sign bit scratch), v28..v31, v11 ((lane^16)*4), s47 (0x80000000)
%macro PF_FWHT_DPP_W1 2
    R4_V_LSHLREV_B32_E32 17, R_IMM(%2), 1
%if %2 != 31
    R4_V_AND_B32_E32     17, 47, 17
%endif
    R4_V_XOR_B32_E32     28, R_VSRC(17), 24
    R4_V_XOR_B32_E32     29, R_VSRC(17), 25
    R4_V_XOR_B32_E32     30, R_VSRC(17), 26
    R4_V_XOR_B32_E32     31, R_VSRC(17), 27
    R4_V_ADD_F32_DPP     24, 24, 28, %1
    R4_V_ADD_F32_DPP     25, 25, 29, %1
    R4_V_ADD_F32_DPP     26, 26, 30, %1
    R4_V_ADD_F32_DPP     27, 27, 31, %1
%endmacro

%macro PF_FWHT128_W1 0
    R4_V_ADD_F32_E32     28, R_VSRC(24), 25
    R4_V_SUB_F32_E32     29, R_VSRC(24), 25
    R4_V_ADD_F32_E32     30, R_VSRC(26), 27
    R4_V_SUB_F32_E32     31, R_VSRC(26), 27
    R4_V_ADD_F32_E32     24, R_VSRC(28), 30
    R4_V_ADD_F32_E32     25, R_VSRC(29), 31
    R4_V_SUB_F32_E32     26, R_VSRC(28), 30
    R4_V_SUB_F32_E32     27, R_VSRC(29), 31
    PF_FWHT_DPP_W1       0x00B1, 31
    PF_FWHT_DPP_W1       0x004E, 30
    PF_FWHT_DPP_W1       0x0164, 29
    PF_FWHT_DPP_W1       0x0168, 28
    R4_DS_BPERMUTE_B32   28, 11, 24
    R4_DS_BPERMUTE_B32   29, 11, 25
    R4_DS_BPERMUTE_B32   30, 11, 26
    R4_DS_BPERMUTE_B32   31, 11, 27
    R4_V_LSHLREV_B32_E32 17, R_IMM(27), 1
    R4_V_AND_B32_E32     17, 47, 17
    R4_V_XOR_B32_E32     24, R_VSRC(17), 24
    R4_V_XOR_B32_E32     25, R_VSRC(17), 25
    R4_V_XOR_B32_E32     26, R_VSRC(17), 26
    R4_V_XOR_B32_E32     27, R_VSRC(17), 27
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     24, R_VSRC(28), 24
    R4_V_ADD_F32_E32     25, R_VSRC(29), 25
    R4_V_ADD_F32_E32     26, R_VSRC(30), 26
    R4_V_ADD_F32_E32     27, R_VSRC(31), 27
%endmacro

; ============================================================================
; Prologue & Mode Dispatch (stride_trellis == 0 -> Mode Q pre-quantizer)
; ============================================================================
    R4_S_MOV_B32         2,  S_TTMP9
    R4_S_LOAD_B64        50, 0, 80                  ; s50 = stride_trellis, s51 = K
    R4_S_LOAD_B64        30, 0, 72                  ; s[30:31] = meta
    R4_S_LOAD_B256       32, 0, 48                  ; s[32:33]=tile_exp, s[34:35]=tile_off, s[36:37]=tile_cnt
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_EQ_U32      50, R_IMM(0)
    R4_S_CBRANCH_SCC1    .mode_q_prequant

    R4_S_LSHR_B32        3,  2, R_IMM(5)            ; s3  = ti (tile idx)
    R4_S_AND_B32         15, 2, R_IMM(31)           ; s15 = nb (0..31)

    R4_S_LOAD_B32        21, 30, 0                  ; s21 = n_tiles
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_LT_U32      3,  21                     ; ti < n_tiles?
    R4_S_CBRANCH_SCC0    .exit

    R4_S_LSHL_B32        21, 3, R_IMM(2)
    PF_S_ADD64_U32       32, 21
    PF_S_ADD64_U32       34, 21
    PF_S_ADD64_U32       36, 21
    R4_S_LOAD_B32        12, 32, 0                  ; s12 = le (local expert)
    R4_S_LOAD_B32        13, 34, 0                  ; s13 = off (CSR start)
    R4_S_LOAD_B32        14, 36, 0                  ; s14 = cnt (1..32)
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    .exit

    R4_S_LSHR_B32        17, 51, R_IMM(7)           ; s17 = K / 128 (= 6)
    R4_S_MOV_B32         18, 50                     ; s18 = stride_trellis
    R4_S_MOV_B32         19, 51                     ; s19 = K
    R4_S_LSHL_B32        20, 19, R_IMM(2)           ; s20 = K * 4 (x row stride)

    ; Lane & wave geometry
    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; v1 = lane
    R4_V_LSHRREV_B32_E32 2, R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 16, 2                    ; s16 = wave (0..7)

    ; Preload this wave's 4 token indices from sorted_tok[off + wave + 8*i] into s52..s55
    R4_S_LOAD_B64        32, 0, 40                  ; s[32:33] = sorted_tok
    R4_S_WAIT_KMCNT      0
    R4_S_ADD_CO_U32      21, 13, 16                 ; off + wave
    R4_S_LSHL_B32        21, 21, R_IMM(2)
    PF_S_ADD64_U32       32, 21
    R4_S_MOV_B32         52, R_IMM(0)
    R4_S_MOV_B32         53, R_IMM(0)
    R4_S_MOV_B32         54, R_IMM(0)
    R4_S_MOV_B32         55, R_IMM(0)
%assign _i 0
%rep 4
    R4_S_ADD_CO_U32      21, 16, R_IMM(_i * 8)
    R4_S_CMP_LT_U32      21, 14
    R4_S_CBRANCH_SCC0    .tok_ld_done
    R4_S_LOAD_B32        (52 + _i), 32, (_i * 32)
%assign _i (_i + 1)
%endrep
.tok_ld_done:

    ; Precompute K2=6 per-lane addresses (v3=load, v4=bp0, v2=bp1, v13=s_hi, v14=s_lo)
    R4_V_MIN_U32_E32     3, R_IMM(23), 1
    R4_V_LSHLREV_B32_E32 3, R_IMM(2),  3
    R4_V_MUL_LO_U32      28, R_VSRC(1), R_IMM(24)
    R4_V_MOV_B32_E32     29, R_IMM(13)
    R4_V_SUB_NC_U32_E32  28, R_VSRC(28), 29
    R4_V_MOV_B32_LIT     29, 755
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_V_CNDMASK_B32_E32 28, R_VSRC(28), 29
    R4_V_LSHRREV_B32_E32 4, R_IMM(5), 28
    R4_V_ADD_NC_U32_E32  2, R_IMM(1), 4
    R4_V_MOV_B32_E32     29, R_IMM(0)
    R4_V_CMP_EQ_U32_E32  R_IMM(23), 4
    R4_V_CNDMASK_B32_E32 2, R_VSRC(2), 29
    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 4
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 2

    R4_V_AND_B32_E32     13, R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 13, R_IMM(3), 13
    R4_V_ADD_NC_U32_E32  13, R_IMM(13), 13
    R4_V_AND_B32_E32     13, R_IMM(31), 13          ; v13 = s_hi
    R4_V_MOV_B32_E32     29, R_IMM(5)
    R4_V_SUB_NC_U32_E32  14, R_VSRC(13), 29         ; v14 = s_lo

    ; v5 = WMMA A LDS load base: (lane & 15) * 16 + (lane >> 4) * 8 (all 16 rows)
    R4_V_AND_B32_E32     5,  R_IMM(15), 1
    R4_V_LSHLREV_B32_E32 5,  R_IMM(4), 5
    R4_V_LSHRREV_B32_E32 28, R_IMM(4), 1
    R4_V_LSHLREV_B32_E32 29, R_IMM(3), 28
    R4_V_ADD_NC_U32_E32  5,  R_VSRC(5), 29

    ; v9 = LDS amax load addr: 4096 + (lane >> 4) * 32
    R4_V_LSHLREV_B32_E32 9,  R_IMM(5), 28
    R4_V_MOV_B32_LIT     29, 4096
    R4_V_ADD_NC_U32_E32  9,  R_VSRC(29), 9

    ; v7 = LDS qx store addr: (lane >> 2) * 512 + wave * 16 + (lane & 3) * 4
    R4_V_LSHRREV_B32_E32 7,  R_IMM(2), 1
    R4_V_LSHLREV_B32_E32 7,  R_IMM(9), 7
    R4_S_LSHL_B32        21, 16, R_IMM(4)
    R4_V_ADD_NC_U32_E32  7,  21, 7
    R4_V_AND_B32_E32     28, R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 28, R_IMM(2), 28
    R4_V_ADD_NC_U32_E32  7,  R_VSRC(7), 28

    ; v8 = LDS amax store addr: 4096 + wave * 4
    R4_S_LSHL_B32        21, 16, R_IMM(2)
    R4_V_MOV_B32_LIT     28, 4096
    R4_V_ADD_NC_U32_E32  8,  21, 28

    R4_V_LSHLREV_B32_E32 6,  R_IMM(3), 1            ; v6 = lane * 8
    R4_V_LSHLREV_B32_E32 10, R_IMM(4), 1            ; v10 = lane * 16
    R4_V_XOR_B32_E32     11, R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 11, R_IMM(2), 11           ; v11 = (lane ^ 16) * 4

    ; Load weight & x base pointers
    R4_S_LOAD_B64        6,  0, 8                   ; w1_trellis_base
    R4_S_LOAD_B64        8,  0, 16                  ; w1_suh_base
    R4_S_LOAD_B64        10, 0, 32                  ; x_f32_base
    R4_S_WAIT_KMCNT      0

    ; Resolve expert w1 trellis VA (see M5_STRIDE_PTR_TABLE in m5_consts.inc)
    R4_S_CMP_EQ_U32      18, R_IMM(1)
    R4_S_CBRANCH_SCC0    .pf_w1_tr_contig
    R4_S_LSHL_B32        21, 12, R_IMM(3)
    PF_S_ADD64_U32       6,  21
    R4_S_LOAD_B64        6,  6,  0
    R4_S_WAIT_KMCNT      0
    R4_S_MOV_B32         21, R_IMM(0)
    R4_S_BRANCH          .pf_w1_tr_intra
.pf_w1_tr_contig:
    R4_S_MUL_I32         21, 12, 18
.pf_w1_tr_intra:
    R4_S_MOV_B32_LIT     25, 768
    R4_S_MUL_I32         25, 15, 25
    R4_S_ADD_CO_U32      21, 21, 25
    R4_S_MOV_B32_LIT     25, 96
    R4_S_MUL_I32         25, 16, 25
    R4_S_ADD_CO_U32      21, 21, 25
    PF_S_ADD64_U32       6,  21

    ; Advance suh ptr: + le * K * 2
    R4_S_LSHL_B32        21, 19, R_IMM(1)
    R4_S_MUL_I32         21, 12, 21
    PF_S_ADD64_U32       8,  21

    ; Convert s52..s55 from token IDs to byte offsets (tok * K * 4) for fast address gen
    R4_S_MUL_I32         52, 52, 20
    R4_S_MUL_I32         53, 53, 20
    R4_S_MUL_I32         54, 54, 20
    R4_S_MUL_I32         55, 55, 20

    ; Constants (SGPRs)
    R4_S_MOV_B32_LIT     24, 0x00DCD12D
    R4_S_MOV_B32_LIT     22, 24576                  ; (4096/16) * 96
    R4_S_MOV_B32_LIT     28, 256                    ; suh kb step
    R4_S_MOV_B32_LIT     29, 512                    ; x kb step
    R4_S_MOV_B32_LIT     40, 515
    R4_S_MOV_B32_LIT     41, 0x7FFFFFFF
    R4_S_MOV_B32_LIT     42, 0x42FDFF7D             ; 126.999f
    R4_S_MOV_B32_LIT     43, 0x2B8CBCCC             ; 1e-12f
    R4_S_MOV_B32_LIT     44, 0x00000400
    R4_S_MOV_B32_LIT     45, 0x05040100
    R4_S_MOV_B32_LIT     46, 512                    ; LDS kt_sub stride (32 * 16B)
    R4_S_MOV_B32_LIT     47, 0x80000000
    R4_S_MOV_B32_LIT     48, 4096                   ; LDS qx flip mask
    R4_S_MOV_B32_LIT     49, 0xFFFF
    R4_S_MOV_B32_LIT     50, 128                    ; LDS amax flip mask

    ; Zero 16 outer FP32 accumulators: v32..v47
%assign _r 32
%rep 16
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    ; Check if w1_suh_base == 0 -> zero-FWHT, zero-BARRIER pre-quantized z_q8 input mode
    R4_S_LOAD_B64        32, 0, 16                  ; raw w1_suh_base
    R4_S_WAIT_KMCNT      0
    R4_S_OR_B32          21, 32, 33
    R4_S_CMP_EQ_U32      21, R_IMM(0)
    R4_S_CBRANCH_SCC1    .w1_preq_in

    R4_S_MOV_B32         26, R_IMM(0)               ; s26 = kb = 0..5

; ============================================================================
; Main K-Block Loop (BK = 128)
; ============================================================================
.kb_loop:
    ; Burst-prefetch suh + ALL up to 4 tokens (into free v48..v63) + first 2 K2=6 tiles
    R4_GLOBAL_LOAD_B64   18, 6, 8, 0
%assign _i 0
%rep 4
    R4_S_ADD_CO_U32      21, 16, R_IMM(_i * 8)
    R4_S_CMP_LT_U32      21, 14
    R4_S_CBRANCH_SCC0    .w1_burst_done
    R4_S_ADD_CO_U32      32, 10, (52 + _i)
    R4_S_ADD_CO_CI_U32   33, 11, R_IMM(0)
    R4_GLOBAL_LOAD_B128  (48 + _i * 4), 10, 32, 0
%assign _i (_i + 1)
%endrep
.w1_burst_done:
    R4_GLOBAL_LOAD_B32   15, 3, 6, 0
    PF_S_ADD64_U32       6,  22
    R4_GLOBAL_LOAD_B32   16, 3, 6, 0
    PF_S_ADD64_U32       6,  22
    R4_S_WAIT_LOADCNT    2                          ; suh + ALL tokens ready, 2 trellis tiles in flight

    R4_V_LSHRREV_B32_E32 20, R_IMM(16), 18
    R4_V_LSHRREV_B32_E32 21, R_IMM(16), 19
    R4_V_CVT_F32_F16_E32 18, R_VSRC(18)
    R4_V_CVT_F32_F16_E32 20, R_VSRC(20)
    R4_V_CVT_F32_F16_E32 19, R_VSRC(19)
    R4_V_CVT_F32_F16_E32 21, R_VSRC(21)

    ; Cooperatively rotate & quantize all burst-loaded tokens (zero global waits)
%macro X_ROT_QUANT_W1 1             ; i in 0..3
    R4_S_ADD_CO_U32      21, 16, R_IMM((%1) * 8)
    R4_S_CMP_LT_U32      21, 14
    R4_S_CBRANCH_SCC0    .x_rot_done
    R4_V_MUL_F32_E32     24, R_VSRC(18), (48 + (%1)*4 + 0)
    R4_V_MUL_F32_E32     25, R_VSRC(20), (48 + (%1)*4 + 1)
    R4_V_MUL_F32_E32     26, R_VSRC(19), (48 + (%1)*4 + 2)
    R4_V_MUL_F32_E32     27, R_VSRC(21), (48 + (%1)*4 + 3)
    PF_FWHT128_W1
    R4_V_AND_B32_E32     28, 41, 24
    R4_V_AND_B32_E32     29, 41, 25
    R4_V_AND_B32_E32     30, 41, 26
    R4_V_AND_B32_E32     31, 41, 27
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 29
    R4_V_MAX_NUM_F32_E32 30, R_VSRC(30), 31
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 30
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x00B1
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x004E
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x0164
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x0168
    R4_DS_BPERMUTE_B32   29, 11, 28
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 29
    R4_V_MAX_NUM_F32_E32 28, 43, 28
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 23, S_VCC_LO
    R4_DS_STORE_B32      8,  28, ((%1) * 32)
    R4_S_MOV_B32         S_EXEC_LO, 23
    R4_V_RCP_F32_E32     29, R_VSRC(28)
    R4_V_MUL_F32_E32     29, 42, 29
    R4_V_MUL_F32_E32     24, R_VSRC(29), 24
    R4_V_MUL_F32_E32     25, R_VSRC(29), 25
    R4_V_MUL_F32_E32     26, R_VSRC(29), 26
    R4_V_MUL_F32_E32     27, R_VSRC(29), 27
    R4_V_RNDNE_F32_E32   24, R_VSRC(24)
    R4_V_RNDNE_F32_E32   25, R_VSRC(25)
    R4_V_RNDNE_F32_E32   26, R_VSRC(26)
    R4_V_RNDNE_F32_E32   27, R_VSRC(27)
    R4_V_CVT_I32_F32_E32 24, R_VSRC(24)
    R4_V_CVT_I32_F32_E32 25, R_VSRC(25)
    R4_V_CVT_I32_F32_E32 26, R_VSRC(26)
    R4_V_CVT_I32_F32_E32 27, R_VSRC(27)
    R4_V_PERM_B32        30, R_VSRC(25), R_VSRC(24), 44
    R4_V_PERM_B32        31, R_VSRC(27), R_VSRC(26), 44
    R4_V_PERM_B32        30, R_VSRC(31), R_VSRC(30), 45
    R4_DS_STORE_B32      7,  30, ((%1) * 128)
%endmacro

    X_ROT_QUANT_W1       0
    X_ROT_QUANT_W1       1
    X_ROT_QUANT_W1       2
    X_ROT_QUANT_W1       3
.x_rot_done:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    PF_S_ADD64_U32       8,  28
    PF_S_ADD64_U32       10, 29

    ; Zero inner INT32 WMMA accumulators v48..v63
%assign _r 48
%rep 16
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    R4_S_MOV_B32         27, R_IMM(0)               ; kt_pair = 0..3
    R4_V_MOV_B32_E32     12, R_VSRC(5)              ; v12 = LDS A cursor

; ============================================================================
; Inner kt_pair = 0..3 Loop: Decode K2=6 ONCE -> 1 or 2 WMMA (up to 32 toks)
; ============================================================================
.kt_loop:
    ; --- Tile A (v15) ---
    R4_S_WAIT_LOADCNT    1
    R4_DS_BPERMUTE_B32   24, 4, 15
    R4_DS_BPERMUTE_B32   25, 2, 15
    R4_DS_LOAD_B64       20, 12, 0
    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .no_a1_a
    R4_DS_LOAD_B64       22, 12, 256
    R4_S_WAIT_DSCNT      2
    R4_S_BRANCH          .dec_a
.no_a1_a:
    R4_S_WAIT_DSCNT      1
.dec_a:
    PF_DECODE_K6_HEAD

    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC0    .no_tpf_a
    R4_GLOBAL_LOAD_B32   15, 3, 6, 0
    PF_S_ADD64_U32       6,  22
.no_tpf_a:

    PF_DECODE_K6_TAIL
    R4_S_WAIT_DSCNT      0
    R4_V_WMMA_I32_16X16X16_I8 48, R_VSRC(20), R_VSRC(18), R_VSRC(48)
    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .after_wmma_a
    R4_V_WMMA_I32_16X16X16_I8 56, R_VSRC(22), R_VSRC(18), R_VSRC(56)
.after_wmma_a:
    R4_V_ADD_NC_U32_E32  12, 46, 12

    ; --- Tile B (v16) ---
    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC0    .wait_b0
    R4_S_WAIT_LOADCNT    1
    R4_S_BRANCH          .wait_b_ok
.wait_b0:
    R4_S_WAIT_LOADCNT    0
.wait_b_ok:
    R4_DS_BPERMUTE_B32   24, 4, 16
    R4_DS_BPERMUTE_B32   25, 2, 16
    R4_DS_LOAD_B64       20, 12, 0
    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .no_a1_b
    R4_DS_LOAD_B64       22, 12, 256
    R4_S_WAIT_DSCNT      2
    R4_S_BRANCH          .dec_b
.no_a1_b:
    R4_S_WAIT_DSCNT      1
.dec_b:
    PF_DECODE_K6_HEAD

    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC0    .no_tpf_b
    R4_GLOBAL_LOAD_B32   16, 3, 6, 0
    PF_S_ADD64_U32       6,  22
.no_tpf_b:

    PF_DECODE_K6_TAIL
    R4_S_WAIT_DSCNT      0
    R4_V_WMMA_I32_16X16X16_I8 48, R_VSRC(20), R_VSRC(18), R_VSRC(48)
    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .after_wmma_b
    R4_V_WMMA_I32_16X16X16_I8 56, R_VSRC(22), R_VSRC(18), R_VSRC(56)
.after_wmma_b:
    R4_V_ADD_NC_U32_E32  12, 46, 12

    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_LT_U32      27, R_IMM(4)
    R4_S_CBRANCH_SCC1    .kt_loop

    ; Dequantize & accumulate into outer FP32 v32..v47
    R4_DS_LOAD_B128      24, 9, 0
    R4_DS_LOAD_B128      28, 9, 16
    R4_S_WAIT_DSCNT      0
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (48 + _t), R_VSRC(48 + _t)
    R4_V_FMAC_F32_E32    (32 + _t), R_VSRC(24 + _t), (48 + _t)
%assign _t (_t + 1)
%endrep
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (52 + _t), R_VSRC(52 + _t)
    R4_V_FMAC_F32_E32    (36 + _t), R_VSRC(28 + _t), (52 + _t)
%assign _t (_t + 1)
%endrep

    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .acc_done
    R4_DS_LOAD_B128      24, 9, 64
    R4_DS_LOAD_B128      28, 9, 80
    R4_S_WAIT_DSCNT      0
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (56 + _t), R_VSRC(56 + _t)
    R4_V_FMAC_F32_E32    (40 + _t), R_VSRC(24 + _t), (56 + _t)
%assign _t (_t + 1)
%endrep
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (60 + _t), R_VSRC(60 + _t)
    R4_V_FMAC_F32_E32    (44 + _t), R_VSRC(28 + _t), (60 + _t)
%assign _t (_t + 1)
%endrep
.acc_done:
    R4_S_BARRIER
    R4_S_ADD_CO_U32      26, 26, R_IMM(1)
    R4_S_CMP_LT_U32      26, 17
    R4_S_CBRANCH_SCC1    .kb_loop

; W1 epilogue (2x 8 KiB LDS passes, see k_m5_pf_exl3_k12.asm):
;   w2_suh_base != 0 fuses w2_suh + FWHT128 + INT8 quant -> exp_mid_q8, else FP32 exp_mid_f32
.w1_epilogue:
    R4_S_LOAD_B64        4,  0, 24                  ; w1_svh_base
    R4_S_LOAD_B64        6,  0, 0                   ; exp_mid_f32 or exp_mid_q8
    R4_S_LOAD_B64        56, 0, 88                  ; w2_suh_base (0 = fp32 out, non-0 = fused q8 out)
    R4_S_WAIT_KMCNT      0

    R4_S_OR_B32          58, 56, 57                 ; s58 != 0 => fused q8 output

    R4_S_LSHL_B32        21, 12, R_IMM(13)          ; le * 8192
    R4_S_LSHL_B32        25, 15, R_IMM(8)           ; nb * 256
    R4_S_ADD_CO_U32      21, 21, 25
    PF_S_ADD64_U32       4,  21
    R4_GLOBAL_LOAD_B64   18, 6, 4, 0                ; w1_svh

    R4_S_CMP_EQ_U32      58, R_IMM(0)
    R4_S_CBRANCH_SCC1    .ep_fp32_setup

    ; Fused Q8 output setup: load w2_suh[le, nb*128..+127] -> v[2:3], compute exp_mid_q8 & amax ptrs
    PF_S_ADD64_U32       56, 21                     ; w2_suh + le*8192 + nb*256
    R4_GLOBAL_LOAD_B64   2,  6, 56, 0
    ; block_base = exp_mid_q8 + (ti * 32 + nb) * 4224 -> s[6:7]
    R4_S_LSHL_B32        21, 3,  R_IMM(5)
    R4_S_ADD_CO_U32      21, 21, 15                 ; ti*32 + nb
    R4_S_MOV_B32_LIT     25, 4224
    R4_S_MUL_I32         21, 21, 25
    PF_S_ADD64_U32       6,  21
    ; amax_ptr = block_base + 4096 + wave * 4 -> s[8:9]
    R4_S_LSHL_B32        25, 16, R_IMM(2)
    R4_S_MOV_B32_LIT     21, 4096
    R4_S_ADD_CO_U32      21, 21, 25
    R4_S_ADD_CO_U32      8,  6,  21
    R4_S_ADD_CO_CI_U32   9,  7,  R_IMM(0)
    R4_V_MOV_B32_E32     8,  R_IMM(0)
    R4_S_BRANCH          .ep_addr_ok

.ep_fp32_setup:
    R4_S_ADD_CO_U32      21, 13, 16
    R4_S_LSHL_B32        21, 21, R_IMM(14)
    R4_S_LSHL_B32        25, 15, R_IMM(9)
    R4_S_ADD_CO_U32      21, 21, 25
    PF_S_ADD64_U32       6,  21
    R4_S_MOV_B32_LIT     20, 131072

.ep_addr_ok:
    R4_V_AND_B32_E32     28, R_IMM(15), 1
    R4_S_LSHL_B32        21, 16, R_IMM(4)
    R4_V_ADD_NC_U32_E32  22, 21, 28
    R4_V_LSHLREV_B32_E32 22, R_IMM(2), 22
    R4_V_LSHRREV_B32_E32 28, R_IMM(4), 1
    R4_V_LSHLREV_B32_E32 28, R_IMM(12), 28
    R4_V_ADD_NC_U32_E32  22, R_VSRC(22), 28

    R4_S_LSHL_B32        21, 16, R_IMM(9)
    R4_V_ADD_NC_U32_E32  12, 21, 10

    R4_S_WAIT_LOADCNT    0
    R4_V_LSHRREV_B32_E32 20, R_IMM(16), 18
    R4_V_LSHRREV_B32_E32 21, R_IMM(16), 19
    R4_V_CVT_F32_F16_E32 18, R_VSRC(18)
    R4_V_CVT_F32_F16_E32 20, R_VSRC(20)
    R4_V_CVT_F32_F16_E32 19, R_VSRC(19)
    R4_V_CVT_F32_F16_E32 21, R_VSRC(21)
    R4_S_MOV_B32_LIT     21, 0x35DF7F71
    R4_V_MUL_F32_E32     18, 21, 18
    R4_V_MUL_F32_E32     20, 21, 20
    R4_V_MUL_F32_E32     19, 21, 19
    R4_V_MUL_F32_E32     21, 21, 21

    R4_S_CMP_EQ_U32      58, R_IMM(0)
    R4_S_CBRANCH_SCC1    .ep_suh_done
    R4_V_LSHRREV_B32_E32 4,  R_IMM(16), 2
    R4_V_LSHRREV_B32_E32 5,  R_IMM(16), 3
    R4_V_CVT_F32_F16_E32 2,  R_VSRC(2)
    R4_V_CVT_F32_F16_E32 4,  R_VSRC(4)
    R4_V_CVT_F32_F16_E32 3,  R_VSRC(3)
    R4_V_CVT_F32_F16_E32 5,  R_VSRC(5)
.ep_suh_done:

%ifndef NO_CRELU2
    R4_S_MOV_B32_LIT     30, 0xBE38AA3B
    R4_S_MOV_B32_LIT     31, 0x41800000
    R4_S_MOV_B32_LIT     32, 0x3D800000
    R4_S_MOV_B32_LIT     33, 0x00007FFF
    R4_S_MOV_B32_LIT     34, 0xFFFF0000
%endif

%macro W1_EP_PASS16 4               ; acc_base, tok_off, p_base, lbl
%if %2 > 0
    R4_S_CMP_LT_U32      R_IMM(%2), 14
    R4_S_CBRANCH_SCC0    .exit
    R4_S_BARRIER
%endif
%assign _t 0
%rep 8
    R4_DS_STORE_B32      22, ((%1) + _t), (_t * 512)
%assign _t (_t + 1)
%endrep
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
%assign _p 0
%rep 2
    R4_S_ADD_CO_U32      21, 16, R_IMM((%2) + _p * 8)
    R4_S_CMP_LT_U32      21, 14
    R4_S_CBRANCH_SCC0    .%[%4]_done
    R4_DS_LOAD_B128      24, 12, (_p * 4096)
    R4_S_WAIT_DSCNT      0
    PF_FWHT128_W1
    R4_V_MUL_F32_E32     24, R_VSRC(18), 24
    R4_V_MUL_F32_E32     25, R_VSRC(20), 25
    R4_V_MUL_F32_E32     26, R_VSRC(19), 26
    R4_V_MUL_F32_E32     27, R_VSRC(21), 27
%ifndef NO_CRELU2
    M5_CLAMPED_RELU2_F32 24, 30, 31, 30, 31, 32, 33, 34
    M5_CLAMPED_RELU2_F32 25, 30, 31, 30, 31, 32, 33, 34
    M5_CLAMPED_RELU2_F32 26, 30, 31, 30, 31, 32, 33, 34
    M5_CLAMPED_RELU2_F32 27, 30, 31, 30, 31, 32, 33, 34
%endif
    R4_S_CMP_EQ_U32      58, R_IMM(0)
    R4_S_CBRANCH_SCC0    .%[%4]_q8_%[_p]
    R4_GLOBAL_STORE_B128 10, 24, 6, 0
    PF_S_ADD64_U32       6,  20
    R4_S_BRANCH          .%[%4]_st_ok_%[_p]
.%[%4]_q8_%[_p]:
    ; Fused w2_suh * h1 -> FWHT128 -> amax + INT8 quant -> exp_mid_q8
    R4_V_MUL_F32_E32     24, R_VSRC(2), 24
    R4_V_MUL_F32_E32     25, R_VSRC(4), 25
    R4_V_MUL_F32_E32     26, R_VSRC(3), 26
    R4_V_MUL_F32_E32     27, R_VSRC(5), 27
    PF_FWHT128_W1
    R4_V_AND_B32_E32     28, 41, 24
    R4_V_AND_B32_E32     29, 41, 25
    R4_V_AND_B32_E32     30, 41, 26
    R4_V_AND_B32_E32     31, 41, 27
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 29
    R4_V_MAX_NUM_F32_E32 30, R_VSRC(30), 31
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 30
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x00B1
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x004E
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x0164
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x0168
    R4_DS_BPERMUTE_B32   29, 11, 28
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 29
    R4_V_MAX_NUM_F32_E32 28, 43, 28
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 23, S_VCC_LO
    R4_GLOBAL_STORE_B32  8,  28, 8, (((%3) + _p) * 32)
    R4_S_MOV_B32         S_EXEC_LO, 23
    R4_V_RCP_F32_E32     29, R_VSRC(28)
    R4_V_MUL_F32_E32     29, 42, 29
    R4_V_MUL_F32_E32     24, R_VSRC(29), 24
    R4_V_MUL_F32_E32     25, R_VSRC(29), 25
    R4_V_MUL_F32_E32     26, R_VSRC(29), 26
    R4_V_MUL_F32_E32     27, R_VSRC(29), 27
    R4_V_RNDNE_F32_E32   24, R_VSRC(24)
    R4_V_RNDNE_F32_E32   25, R_VSRC(25)
    R4_V_RNDNE_F32_E32   26, R_VSRC(26)
    R4_V_RNDNE_F32_E32   27, R_VSRC(27)
    R4_V_CVT_I32_F32_E32 24, R_VSRC(24)
    R4_V_CVT_I32_F32_E32 25, R_VSRC(25)
    R4_V_CVT_I32_F32_E32 26, R_VSRC(26)
    R4_V_CVT_I32_F32_E32 27, R_VSRC(27)
    R4_V_PERM_B32        30, R_VSRC(25), R_VSRC(24), 44
    R4_V_PERM_B32        31, R_VSRC(27), R_VSRC(26), 44
    R4_V_PERM_B32        30, R_VSRC(31), R_VSRC(30), 45
    R4_GLOBAL_STORE_B32  7,  30, 6, (((%3) + _p) * 128)
.%[%4]_st_ok_%[_p]:
%assign _p (_p + 1)
%endrep
.%[%4]_done:
%endmacro

    W1_EP_PASS16         32, 0,  0, ep0
    W1_EP_PASS16         40, 16, 2, ep1
    R4_S_BRANCH          .exit

; ============================================================================
; Pre-Quantized Input Path (w1_suh_base == 0): zero FWHT, zero Inner Barriers
;   Reads z_q8 from s[10:11] at (ti * total_kb + kb) * 4224 directly from L2
; ============================================================================
.w1_preq_in:
    ; Advance z_q8 ptr (s[10:11]) += ti * total_kb * 4224
    R4_S_MUL_I32         21, 3,  17
    R4_S_MOV_B32_LIT     25, 4224
    R4_S_MUL_I32         21, 21, 25
    PF_S_ADD64_U32       10, 21
    ; v9 = (lane >> 4) * 32 (amax offset inside +4096..+4223)
    R4_V_LSHRREV_B32_E32 28, R_IMM(4), 1
    R4_V_LSHLREV_B32_E32 9,  R_IMM(5), 28

    ; Prime first 2 K2=6 trellis tiles
    R4_GLOBAL_LOAD_B32   15, 3, 6, 0
    PF_S_ADD64_U32       6,  22
    R4_GLOBAL_LOAD_B32   16, 3, 6, 0
    PF_S_ADD64_U32       6,  22

    R4_S_MOV_B32         26, R_IMM(0)               ; kb = 0..total_kb-1
.w1p_kb_lp:
%assign _r 48
%rep 16
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep
    R4_S_MOV_B32         27, R_IMM(0)               ; kt_pair = 0..3
    R4_S_MOV_B32         32, 10                     ; qx cursor
    R4_S_MOV_B32         33, 11

.w1p_kt_lp:
    ; --- Tile A (v15) ---
    R4_GLOBAL_LOAD_B64   20, 5, 32, 0
    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .w1p_no_a1a
    R4_GLOBAL_LOAD_B64   22, 5, 32, 256
    R4_S_WAIT_LOADCNT    3                          ; v15 ready, v16 + A0 + A1 in flight
    R4_S_BRANCH          .w1p_deca
.w1p_no_a1a:
    R4_S_WAIT_LOADCNT    2                          ; v15 ready, v16 + A0 in flight
.w1p_deca:
    PF_S_ADD64_U32       32, 46                     ; +512
    R4_DS_BPERMUTE_B32   24, 4, 15
    R4_DS_BPERMUTE_B32   25, 2, 15
    R4_S_WAIT_DSCNT      0
    PF_DECODE_K6_HEAD

    ; Prefetch next Tile A unless last pair of last kb
    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC1    .w1p_tpfa
    R4_S_ADD_CO_U32      21, 26, R_IMM(1)
    R4_S_CMP_LT_U32      21, 17
    R4_S_CBRANCH_SCC0    .w1p_no_tpfa
.w1p_tpfa:
    R4_GLOBAL_LOAD_B32   15, 3, 6, 0
    PF_S_ADD64_U32       6,  22
    PF_DECODE_K6_TAIL
    R4_S_WAIT_LOADCNT    1                          ; A0/A1 ready, next v15 stays in flight
    R4_S_BRANCH          .w1p_wmmaa
.w1p_no_tpfa:
    PF_DECODE_K6_TAIL
    R4_S_WAIT_LOADCNT    0
.w1p_wmmaa:
    R4_V_WMMA_I32_16X16X16_I8 48, R_VSRC(20), R_VSRC(18), R_VSRC(48)
    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .w1p_tile_b
    R4_V_WMMA_I32_16X16X16_I8 56, R_VSRC(22), R_VSRC(18), R_VSRC(56)

    ; --- Tile B (v16) ---
.w1p_tile_b:
    R4_GLOBAL_LOAD_B64   20, 5, 32, 0
    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .w1p_no_a1b
    R4_GLOBAL_LOAD_B64   22, 5, 32, 256
.w1p_no_a1b:
    PF_S_ADD64_U32       32, 46
    ; Check if next v15 was issued (still 1 more load in flight)
    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC1    .w1p_has_v15
    R4_S_ADD_CO_U32      21, 26, R_IMM(1)
    R4_S_CMP_LT_U32      21, 17
    R4_S_CBRANCH_SCC0    .w1p_no_v15
.w1p_has_v15:
    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .w1p_wb2
    R4_S_WAIT_LOADCNT    3                          ; v16 ready, v15+A0+A1 in flight
    R4_S_BRANCH          .w1p_decb
.w1p_wb2:
    R4_S_WAIT_LOADCNT    2
    R4_S_BRANCH          .w1p_decb
.w1p_no_v15:
    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .w1p_wb1
    R4_S_WAIT_LOADCNT    2
    R4_S_BRANCH          .w1p_decb
.w1p_wb1:
    R4_S_WAIT_LOADCNT    1
.w1p_decb:
    R4_DS_BPERMUTE_B32   24, 4, 16
    R4_DS_BPERMUTE_B32   25, 2, 16
    R4_S_WAIT_DSCNT      0
    PF_DECODE_K6_HEAD

    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC1    .w1p_tpfb
    R4_S_ADD_CO_U32      21, 26, R_IMM(1)
    R4_S_CMP_LT_U32      21, 17
    R4_S_CBRANCH_SCC0    .w1p_no_tpfb
.w1p_tpfb:
    R4_GLOBAL_LOAD_B32   16, 3, 6, 0
    PF_S_ADD64_U32       6,  22
    PF_DECODE_K6_TAIL
    R4_S_WAIT_LOADCNT    1                          ; A0/A1 ready, next v16 stays in flight
    R4_S_BRANCH          .w1p_wmmab
.w1p_no_tpfb:
    PF_DECODE_K6_TAIL
    R4_S_WAIT_LOADCNT    0
.w1p_wmmab:
    R4_V_WMMA_I32_16X16X16_I8 48, R_VSRC(20), R_VSRC(18), R_VSRC(48)
    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .w1p_kt_next
    R4_V_WMMA_I32_16X16X16_I8 56, R_VSRC(22), R_VSRC(18), R_VSRC(56)
.w1p_kt_next:
    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_LT_U32      27, R_IMM(4)
    R4_S_CBRANCH_SCC1    .w1p_kt_lp

    ; Dequantize & accumulate from z_q8 amax at s[10:11] + 4096 (s[32:33] is ALREADY at +4096)
    R4_GLOBAL_LOAD_B128  24, 9, 32, 0
    R4_GLOBAL_LOAD_B128  28, 9, 32, 16
    R4_S_WAIT_LOADCNT    0
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (48 + _t), R_VSRC(48 + _t)
    R4_V_FMAC_F32_E32    (32 + _t), R_VSRC(24 + _t), (48 + _t)
%assign _t (_t + 1)
%endrep
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (52 + _t), R_VSRC(52 + _t)
    R4_V_FMAC_F32_E32    (36 + _t), R_VSRC(28 + _t), (52 + _t)
%assign _t (_t + 1)
%endrep

    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .w1p_acc_done
    R4_GLOBAL_LOAD_B128  24, 9, 32, 64
    R4_GLOBAL_LOAD_B128  28, 9, 32, 80
    R4_S_WAIT_LOADCNT    0
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (56 + _t), R_VSRC(56 + _t)
    R4_V_FMAC_F32_E32    (40 + _t), R_VSRC(24 + _t), (56 + _t)
%assign _t (_t + 1)
%endrep
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (60 + _t), R_VSRC(60 + _t)
    R4_V_FMAC_F32_E32    (44 + _t), R_VSRC(28 + _t), (60 + _t)
%assign _t (_t + 1)
%endrep
.w1p_acc_done:
    R4_S_MOV_B32_LIT     25, 4224
    PF_S_ADD64_U32       10, 25                     ; next kb block (+4224)
    R4_S_ADD_CO_U32      26, 26, R_IMM(1)
    R4_S_CMP_LT_U32      26, 17
    R4_S_CBRANCH_SCC1    .w1p_kb_lp
    R4_S_BRANCH          .w1_epilogue

; ============================================================================
; MODE Q (stride_trellis == 0): Pre-Quantize z_in[tok] * w1_suh[le] -> z_q8
;   grid_x = (max_tiles * (K/128)) * 256, block_x = 256, lds_bytes = 0
;   tgid_x = ti * total_kb + kb; writes 4224B (4096B qx + 128B amax) per WG
; ============================================================================
.mode_q_prequant:
    R4_S_LSHR_B32        17, 51, R_IMM(7)           ; s17 = total_kb (= 6)
    R4_S_MOV_B32         25, 2                      ; s25 = tgid_x
    R4_S_MOV_B32         3,  R_IMM(0)               ; s3 = ti
    R4_S_MOV_B32         15, 2                      ; s15 = kb
.mq_div:
    R4_S_CMP_GE_U32      15, 17
    R4_S_CBRANCH_SCC0    .mq_div_ok
    R4_S_SUB_CO_U32      15, 15, 17
    R4_S_ADD_CO_U32      3,  3,  R_IMM(1)
    R4_S_BRANCH          .mq_div
.mq_div_ok:
    R4_S_LOAD_B32        21, 30, 0                  ; n_tiles
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_LT_U32      3,  21
    R4_S_CBRANCH_SCC0    .exit

    R4_S_LSHL_B32        21, 3, R_IMM(2)
    PF_S_ADD64_U32       32, 21
    PF_S_ADD64_U32       34, 21
    PF_S_ADD64_U32       36, 21
    R4_S_LOAD_B32        12, 32, 0                  ; le
    R4_S_LOAD_B32        13, 34, 0                  ; off
    R4_S_LOAD_B32        14, 36, 0                  ; cnt
    R4_S_LOAD_B64        4,  0,  0                  ; z_q8_out
    R4_S_LOAD_B64        8,  0,  16                 ; w1_suh_base
    R4_S_LOAD_B64        10, 0,  32                 ; x_f32_base
    R4_S_LOAD_B64        32, 0,  40                 ; sorted_tok
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    .exit

    R4_V_AND_B32_E32     1, R_IMM(31), 0
    R4_V_LSHRREV_B32_E32 2, R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 16, 2                    ; wave (0..7)

    R4_S_LSHL_B32        20, 51, R_IMM(2)           ; K * 4
    R4_S_ADD_CO_U32      21, 13, 16
    R4_S_LSHL_B32        21, 21, R_IMM(2)
    PF_S_ADD64_U32       32, 21
    R4_S_MOV_B32         52, R_IMM(0)
    R4_S_MOV_B32         53, R_IMM(0)
    R4_S_MOV_B32         54, R_IMM(0)
    R4_S_MOV_B32         55, R_IMM(0)
%assign _i 0
%rep 4
    R4_S_ADD_CO_U32      21, 16, R_IMM(_i * 8)
    R4_S_CMP_LT_U32      21, 14
    R4_S_CBRANCH_SCC0    .mq_tok_ok
    R4_S_LOAD_B32        (52 + _i), 32, (_i * 32)
%assign _i (_i + 1)
%endrep
.mq_tok_ok:
    R4_S_WAIT_KMCNT      0
    R4_S_MUL_I32         52, 52, 20
    R4_S_MUL_I32         53, 53, 20
    R4_S_MUL_I32         54, 54, 20
    R4_S_MUL_I32         55, 55, 20

    ; x_f32 += kb * 512; w1_suh += le * K * 2 + kb * 256
    R4_S_LSHL_B32        21, 15, R_IMM(9)
    PF_S_ADD64_U32       10, 21
    R4_S_LSHL_B32        21, 51, R_IMM(1)
    R4_S_MUL_I32         21, 12, 21
    R4_S_LSHL_B32        22, 15, R_IMM(8)
    R4_S_ADD_CO_U32      21, 21, 22
    PF_S_ADD64_U32       8,  21

    ; z_q8_out += tgid_x * 4224 -> s[4:5]; amax_out = s[4:5] + 4096 + wave*4 -> s[6:7]
    R4_S_MOV_B32_LIT     21, 4224
    R4_S_MUL_I32         21, 25, 21
    PF_S_ADD64_U32       4,  21
    R4_S_LSHL_B32        22, 16, R_IMM(2)
    R4_S_MOV_B32_LIT     21, 4096
    R4_S_ADD_CO_U32      21, 21, 22
    R4_S_ADD_CO_U32      6,  4,  21
    R4_S_ADD_CO_CI_U32   7,  5,  R_IMM(0)

    R4_S_MOV_B32_LIT     41, 0x7FFFFFFF
    R4_S_MOV_B32_LIT     42, 0x42FDFF7D
    R4_S_MOV_B32_LIT     43, 0x2B8CBCCC
    R4_S_MOV_B32_LIT     44, 0x00000400
    R4_S_MOV_B32_LIT     45, 0x05040100
    R4_S_MOV_B32_LIT     47, 0x80000000

    R4_V_LSHLREV_B32_E32 6,  R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 10, R_IMM(4), 1
    R4_V_XOR_B32_E32     11, R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 11, R_IMM(2), 11
    R4_V_LSHRREV_B32_E32 7,  R_IMM(2), 1
    R4_V_LSHLREV_B32_E32 7,  R_IMM(9), 7
    R4_S_LSHL_B32        21, 16, R_IMM(4)
    R4_V_ADD_NC_U32_E32  7,  21, 7
    R4_V_AND_B32_E32     28, R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 28, R_IMM(2), 28
    R4_V_ADD_NC_U32_E32  7,  R_VSRC(7), 28
    R4_V_MOV_B32_E32     8,  R_IMM(0)

    ; Burst load suh + all up to 4 tokens into v48..v63
    R4_GLOBAL_LOAD_B64   18, 6, 8, 0
%assign _i 0
%rep 4
    R4_S_ADD_CO_U32      21, 16, R_IMM(_i * 8)
    R4_S_CMP_LT_U32      21, 14
    R4_S_CBRANCH_SCC0    .mq_burst_ok
    R4_S_ADD_CO_U32      32, 10, (52 + _i)
    R4_S_ADD_CO_CI_U32   33, 11, R_IMM(0)
    R4_GLOBAL_LOAD_B128  (48 + _i * 4), 10, 32, 0
%assign _i (_i + 1)
%endrep
.mq_burst_ok:
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHRREV_B32_E32 20, R_IMM(16), 18
    R4_V_LSHRREV_B32_E32 21, R_IMM(16), 19
    R4_V_CVT_F32_F16_E32 18, R_VSRC(18)
    R4_V_CVT_F32_F16_E32 20, R_VSRC(20)
    R4_V_CVT_F32_F16_E32 19, R_VSRC(19)
    R4_V_CVT_F32_F16_E32 21, R_VSRC(21)

%macro MQ_STORE_TOK 1
    R4_S_ADD_CO_U32      21, 16, R_IMM((%1) * 8)
    R4_S_CMP_LT_U32      21, 14
    R4_S_CBRANCH_SCC0    .exit
    R4_V_MUL_F32_E32     24, R_VSRC(18), (48 + (%1)*4 + 0)
    R4_V_MUL_F32_E32     25, R_VSRC(20), (48 + (%1)*4 + 1)
    R4_V_MUL_F32_E32     26, R_VSRC(19), (48 + (%1)*4 + 2)
    R4_V_MUL_F32_E32     27, R_VSRC(21), (48 + (%1)*4 + 3)
    PF_FWHT128_W1
    R4_V_AND_B32_E32     28, 41, 24
    R4_V_AND_B32_E32     29, 41, 25
    R4_V_AND_B32_E32     30, 41, 26
    R4_V_AND_B32_E32     31, 41, 27
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 29
    R4_V_MAX_NUM_F32_E32 30, R_VSRC(30), 31
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 30
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x00B1
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x004E
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x0164
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x0168
    R4_DS_BPERMUTE_B32   29, 11, 28
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 29
    R4_V_MAX_NUM_F32_E32 28, 43, 28
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 23, S_VCC_LO
    R4_GLOBAL_STORE_B32  8,  28, 6, ((%1) * 32)
    R4_S_MOV_B32         S_EXEC_LO, 23
    R4_V_RCP_F32_E32     29, R_VSRC(28)
    R4_V_MUL_F32_E32     29, 42, 29
    R4_V_MUL_F32_E32     24, R_VSRC(29), 24
    R4_V_MUL_F32_E32     25, R_VSRC(29), 25
    R4_V_MUL_F32_E32     26, R_VSRC(29), 26
    R4_V_MUL_F32_E32     27, R_VSRC(29), 27
    R4_V_RNDNE_F32_E32   24, R_VSRC(24)
    R4_V_RNDNE_F32_E32   25, R_VSRC(25)
    R4_V_RNDNE_F32_E32   26, R_VSRC(26)
    R4_V_RNDNE_F32_E32   27, R_VSRC(27)
    R4_V_CVT_I32_F32_E32 24, R_VSRC(24)
    R4_V_CVT_I32_F32_E32 25, R_VSRC(25)
    R4_V_CVT_I32_F32_E32 26, R_VSRC(26)
    R4_V_CVT_I32_F32_E32 27, R_VSRC(27)
    R4_V_PERM_B32        30, R_VSRC(25), R_VSRC(24), 44
    R4_V_PERM_B32        31, R_VSRC(27), R_VSRC(26), 44
    R4_V_PERM_B32        30, R_VSRC(31), R_VSRC(30), 45
    R4_GLOBAL_STORE_B32  7,  30, 4, ((%1) * 128)
%endmacro
    MQ_STORE_TOK         0
    MQ_STORE_TOK         1
    MQ_STORE_TOK         2
    MQ_STORE_TOK         3

.exit:
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
