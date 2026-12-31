; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_bf16_gemv.asm - RDNA4 (gfx1201) Shape-Tuned
; 3-Wave b128 BF16 GEMV/Matmul (B = 1..8) + Optional Accumulate-Into-Out
;
; Shape-tuned for ALL Mistral 5 Nano protected BF16 linears:
;   - w_decay + w_beta   : [96, 3072]        (4 iters, 96 WGs = 288 waves)
;   - MoE gate           : [512, 3072]       (4 iters, 512 WGs = 1536 waves)
;   - MoE down_proj      : [768, 3072]       (4 iters, 768 WGs = 2304 waves)
;   - MoE up_proj        : [1536/3072, 768]  (1 iter!, optional accumulate_into_out)
;   - Indexer wq_b       : [512, 3072]       (4 iters)
;   - Indexer wk         : [128, 3072]       (4 iters)
;   - Indexer weights    : [4, 3072]         (4 iters)
;
; Geometry:
;   - block_x = 96 (3 Wave32s/WG): 96 lanes x 8 BF16 weights (global_load_b128)
;     = 768 elements/iter Zero padding for BOTH K=768 (1 iter) AND K=3072 (4 iters)
;   - Dedicated zero-branch B=1 fast path + double-buffered single-weight-read
;     B=2..8 streaming path (skips inactive tokens >= n_tok).
;   - Optional flags bit 0 (accumulate_into_out): y[t, row] += dot(W[row], x[t])
;     for zero-pass shared_w2 + up_proj fusion
;
; Kernarg (48B):
;   +0x00: u64 y_f32          (f32[B, N], stride y_stride_bytes)
;   +0x08: u64 W_bf16         (bf16[N, K], row-major)
;   +0x10: u64 x_f32          (f32[B, K], stride x_stride_bytes)
;   +0x18: u32 N              (output rows)
;   +0x1C: u32 K              (any multiple of 768, e.g. 768 or 3072)
;   +0x20: u32 y_stride_bytes (e.g. N * 4)
;   +0x24: u32 x_stride_bytes (e.g. K * 4)
;   +0x28: u32 n_tok          (1..8)
;   +0x2C: u32 flags          (bit 0: 1 = accumulate_into_out, 0 = overwrite)
;
; Launch: block_x = 96, grid_x = N * 96, lds_bytes = 64
; VGPRs: 40 (v0..v39), max occupancy on gfx1201
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"

RDNA4_KERNEL_DESC 256, 48, 64, 40, 0, 0x80
times (256 - 64) db 0

; 8-elem BF16 (unpacked in v16..v19, v36..v39) x F32 dot
%macro BF16_FMAC8 3                 ; acc_v, xlo_base_v, xhi_base_v
    R4_V_FMAC_F32_E32    %1, R_VSRC(16), (%2 + 0)
    R4_V_FMAC_F32_E32    %1, R_VSRC(17), (%2 + 1)
    R4_V_FMAC_F32_E32    %1, R_VSRC(18), (%2 + 2)
    R4_V_FMAC_F32_E32    %1, R_VSRC(19), (%2 + 3)
    R4_V_FMAC_F32_E32    %1, R_VSRC(36), (%3 + 0)
    R4_V_FMAC_F32_E32    %1, R_VSRC(37), (%3 + 1)
    R4_V_FMAC_F32_E32    %1, R_VSRC(38), (%3 + 2)
    R4_V_FMAC_F32_E32    %1, R_VSRC(39), (%3 + 3)
%endmacro

%macro DPP_RED4 4
    R4_V_ADD_F32_DPP     %1, %1, %1, 0x00B1
    R4_V_ADD_F32_DPP     %2, %2, %2, 0x00B1
    R4_V_ADD_F32_DPP     %3, %3, %3, 0x00B1
    R4_V_ADD_F32_DPP     %4, %4, %4, 0x00B1
    R4_V_ADD_F32_DPP     %1, %1, %1, 0x004E
    R4_V_ADD_F32_DPP     %2, %2, %2, 0x004E
    R4_V_ADD_F32_DPP     %3, %3, %3, 0x004E
    R4_V_ADD_F32_DPP     %4, %4, %4, 0x004E
    R4_V_ADD_F32_DPP     %1, %1, %1, 0x0164
    R4_V_ADD_F32_DPP     %2, %2, %2, 0x0164
    R4_V_ADD_F32_DPP     %3, %3, %3, 0x0164
    R4_V_ADD_F32_DPP     %4, %4, %4, 0x0164
    R4_V_ADD_F32_DPP     %1, %1, %1, 0x0168
    R4_V_ADD_F32_DPP     %2, %2, %2, 0x0168
    R4_V_ADD_F32_DPP     %3, %3, %3, 0x0168
    R4_V_ADD_F32_DPP     %4, %4, %4, 0x0168
%endmacro

    ; --- Load kernargs ---
    R4_S_MOV_B32         2,  S_TTMP9                ; s2 = row (0..N-1)
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=y, s[6:7]=W, s[8:9]=x0, s10=N, s11=K
    R4_S_LOAD_B128       24, 0, 32                  ; s24=y_stride, s25=x_stride, s26=n_tok, s27=flags
    R4_S_WAIT_KMCNT      0

    ; n_iters = K / 768 = (K >> 8) / 3 via magic 0x55555556
    R4_S_LSHR_B32        12, 11, R_IMM(8)           ; K / 256
    R4_S_MOV_B32_LIT     13, 0x55555556
    R4_S_MUL_HI_U32      12, 12, 13                 ; s12 = n_iters (1 for K=768, 4 for K=3072)

    ; W_ptr += row * (K * 2)
    R4_S_LSHL_B32        13, 11, R_IMM(1)
    R4_S_MUL_I32         14, 2,  13
    R4_S_ADD_CO_U32      6,  6,  14
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)

    R4_S_MOV_B32         15, R_IMM(0)               ; iter = 0
    R4_S_MOV_B32_LIT     16, 1536                   ; 768 * 2 bytes/iter for W_bf16
    R4_S_MOV_B32_LIT     17, 3072                   ; 768 * 4 bytes/iter for x_f32
    R4_S_MOV_B32_LIT     36, 0xFFFF0000             ; BF16 high-half mask

    R4_V_LSHLREV_B32_E32 10, R_IMM(4), 0            ; v10 = tid * 16 (W b128)
    R4_V_LSHLREV_B32_E32 11, R_IMM(5), 0            ; v11 = tid * 32 (x 2*b128)

    ; Zero 8 accumulators: v[1, 2, 4, 5, 6, 7, 8, 9]
    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_V_MOV_B32_E32     2, R_IMM(0)
    R4_V_MOV_B32_E32     4, R_IMM(0)
    R4_V_MOV_B32_E32     5, R_IMM(0)
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_V_MOV_B32_E32     7, R_IMM(0)
    R4_V_MOV_B32_E32     8, R_IMM(0)
    R4_V_MOV_B32_E32     9, R_IMM(0)

    ; Fast dedicated B == 1 path (zero multi-tok overhead)
    R4_S_CMP_EQ_U32      26, R_IMM(1)
    R4_S_CBRANCH_SCC0    .setup_multi

.lp_b1:
    R4_GLOBAL_LOAD_B128  12, 10, 6, 0
    R4_GLOBAL_LOAD_B128  20, 11, 8, 0
    R4_GLOBAL_LOAD_B128  24, 11, 8, 16
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHLREV_B32_E32 16, R_IMM(16), 12
    R4_V_AND_B32_E32     17, 36, 12
    R4_V_LSHLREV_B32_E32 18, R_IMM(16), 13
    R4_V_AND_B32_E32     19, 36, 13
    R4_V_LSHLREV_B32_E32 36, R_IMM(16), 14
    R4_V_AND_B32_E32     37, 36, 14
    R4_V_LSHLREV_B32_E32 38, R_IMM(16), 15
    R4_V_AND_B32_E32     39, 36, 15

    BF16_FMAC8           1, 20, 24

    R4_S_ADD_CO_U32      15, 15, R_IMM(1)
    R4_S_CMP_LT_U32      15, 12
    R4_S_CBRANCH_SCC0    .reduce_b1
    R4_S_ADD_CO_U32      6,  6,  16
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_S_ADD_CO_U32      8,  8,  17
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)
    R4_S_BRANCH          .lp_b1

.reduce_b1:
    R4_WAVE32_SUM_F32    1, 12
    ; Waves 1 and 2 lane 0 write to LDS[0] and LDS[4]
    R4_V_AND_B32_E32     12, R_IMM(31), 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 12
    R4_S_AND_SAVEEXEC_B32 14, S_VCC_LO
    R4_V_LSHRREV_B32_E32 13, R_IMM(5), 0            ; wave (0, 1, 2)
    R4_V_CMP_NE_U32_E32  R_IMM(0), 13
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_V_ADD_NC_U32_E32  13, R_NEG(1), 13           ; 0 for wave 1, 1 for wave 2
    R4_V_LSHLREV_B32_E32 13, R_IMM(2), 13           ; 0 for wave 1, 4 for wave 2
    R4_DS_STORE_B32      13, 1, 0
    R4_S_WAIT_DSCNT      0
    R4_S_MOV_B32         S_EXEC_LO, 14
    R4_S_BARRIER

    ; Wave 0 lane 0 (tid == 0) sums waves 0+1+2 and stores/accumulates y[0, row]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 14, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_V_MOV_B32_E32     10, R_IMM(0)
    R4_DS_LOAD_B32       12, 10, 0
    R4_DS_LOAD_B32       13, 10, 4
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     1, R_VSRC(1), 12
    R4_V_ADD_F32_E32     1, R_VSRC(1), 13

    R4_S_LSHL_B32        17, 2, R_IMM(2)
    R4_S_ADD_CO_U32      4,  4, 17
    R4_S_ADD_CO_CI_U32   5,  5, R_IMM(0)
    R4_S_AND_B32         18, 27, R_IMM(1)
    R4_S_CMP_EQ_U32      18, R_IMM(0)
    R4_S_CBRANCH_SCC1    .st_b1
    R4_GLOBAL_LOAD_B32   12, 10, 4, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     1, R_VSRC(1), 12
.st_b1:
    R4_GLOBAL_STORE_B32  10, 1, 4, 0
    R4_S_BRANCH          .done

; ============================================================================
; Multi-token path (B = 2..8): single W_bf16 read, double-buffered x streaming
; ============================================================================
.setup_multi:
    R4_S_ADD_CO_U32      18, 8,  25
    R4_S_ADD_CO_CI_U32   19, 9,  R_IMM(0)
    R4_S_ADD_CO_U32      20, 18, 25
    R4_S_ADD_CO_CI_U32   21, 19, R_IMM(0)
    R4_S_ADD_CO_U32      22, 20, 25
    R4_S_ADD_CO_CI_U32   23, 21, R_IMM(0)
    R4_S_ADD_CO_U32      28, 22, 25
    R4_S_ADD_CO_CI_U32   29, 23, R_IMM(0)
    R4_S_ADD_CO_U32      30, 28, 25
    R4_S_ADD_CO_CI_U32   31, 29, R_IMM(0)
    R4_S_ADD_CO_U32      32, 30, 25
    R4_S_ADD_CO_CI_U32   33, 31, R_IMM(0)
    R4_S_ADD_CO_U32      34, 32, 25
    R4_S_ADD_CO_CI_U32   35, 33, R_IMM(0)

.lp_multi:
    R4_GLOBAL_LOAD_B128  12, 10, 6,  0              ; 8 BF16 weights ONCE
    R4_GLOBAL_LOAD_B128  20, 11, 8,  0              ; tok 0
    R4_GLOBAL_LOAD_B128  24, 11, 8,  16
    R4_GLOBAL_LOAD_B128  28, 11, 18, 0              ; tok 1 (always valid since n_tok >= 2)
    R4_GLOBAL_LOAD_B128  32, 11, 18, 16
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHLREV_B32_E32 16, R_IMM(16), 12
    R4_V_AND_B32_E32     17, 36, 12
    R4_V_LSHLREV_B32_E32 18, R_IMM(16), 13
    R4_V_AND_B32_E32     19, 36, 13
    R4_V_LSHLREV_B32_E32 36, R_IMM(16), 14
    R4_V_AND_B32_E32     37, 36, 14
    R4_V_LSHLREV_B32_E32 38, R_IMM(16), 15
    R4_V_AND_B32_E32     39, 36, 15

    BF16_FMAC8           1, 20, 24
    R4_S_CMP_LT_U32      R_IMM(2), 26               ; 2 < n_tok?
    R4_S_CBRANCH_SCC0    .finish_t1_only
    R4_GLOBAL_LOAD_B128  20, 11, 20, 0              ; tok 2
    R4_GLOBAL_LOAD_B128  24, 11, 20, 16

    BF16_FMAC8           2, 28, 32
    R4_S_CMP_LT_U32      R_IMM(3), 26               ; 3 < n_tok?
    R4_S_CBRANCH_SCC0    .finish_t2_only
    R4_GLOBAL_LOAD_B128  28, 11, 22, 0              ; tok 3
    R4_GLOBAL_LOAD_B128  32, 11, 22, 16
    R4_S_WAIT_LOADCNT    0

    BF16_FMAC8           4, 20, 24
    R4_S_CMP_LT_U32      R_IMM(4), 26               ; 4 < n_tok?
    R4_S_CBRANCH_SCC0    .finish_t3_only
    R4_GLOBAL_LOAD_B128  20, 11, 28, 0              ; tok 4
    R4_GLOBAL_LOAD_B128  24, 11, 28, 16

    BF16_FMAC8           5, 28, 32
    R4_S_CMP_LT_U32      R_IMM(5), 26               ; 5 < n_tok?
    R4_S_CBRANCH_SCC0    .finish_t4_only
    R4_GLOBAL_LOAD_B128  28, 11, 30, 0              ; tok 5
    R4_GLOBAL_LOAD_B128  32, 11, 30, 16
    R4_S_WAIT_LOADCNT    0

    BF16_FMAC8           6, 20, 24
    R4_S_CMP_LT_U32      R_IMM(6), 26               ; 6 < n_tok?
    R4_S_CBRANCH_SCC0    .finish_t5_only
    R4_GLOBAL_LOAD_B128  20, 11, 32, 0              ; tok 6
    R4_GLOBAL_LOAD_B128  24, 11, 32, 16

    BF16_FMAC8           7, 28, 32
    R4_S_CMP_LT_U32      R_IMM(7), 26               ; 7 < n_tok?
    R4_S_CBRANCH_SCC0    .finish_t6_only
    R4_GLOBAL_LOAD_B128  28, 11, 34, 0              ; tok 7
    R4_GLOBAL_LOAD_B128  32, 11, 34, 16
    R4_S_WAIT_LOADCNT    0

    BF16_FMAC8           8, 20, 24
    BF16_FMAC8           9, 28, 32
    R4_S_BRANCH          .multi_next

.finish_t1_only:
    BF16_FMAC8           2, 28, 32
    R4_S_BRANCH          .multi_next
.finish_t2_only:
    R4_S_WAIT_LOADCNT    0
    BF16_FMAC8           4, 20, 24
    R4_S_BRANCH          .multi_next
.finish_t3_only:
    BF16_FMAC8           5, 28, 32
    R4_S_BRANCH          .multi_next
.finish_t4_only:
    R4_S_WAIT_LOADCNT    0
    BF16_FMAC8           6, 20, 24
    R4_S_BRANCH          .multi_next
.finish_t5_only:
    BF16_FMAC8           7, 28, 32
    R4_S_BRANCH          .multi_next
.finish_t6_only:
    R4_S_WAIT_LOADCNT    0
    BF16_FMAC8           8, 20, 24

.multi_next:
    R4_S_ADD_CO_U32      15, 15, R_IMM(1)
    R4_S_CMP_LT_U32      15, 12
    R4_S_CBRANCH_SCC0    .reduce_multi

    R4_S_ADD_CO_U32      6,  6,  16
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_S_ADD_CO_U32      8,  8,  17
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)
    R4_S_ADD_CO_U32      18, 18, 17
    R4_S_ADD_CO_CI_U32   19, 19, R_IMM(0)
    R4_S_ADD_CO_U32      20, 20, 17
    R4_S_ADD_CO_CI_U32   21, 21, R_IMM(0)
    R4_S_ADD_CO_U32      22, 22, 17
    R4_S_ADD_CO_CI_U32   23, 23, R_IMM(0)
    R4_S_ADD_CO_U32      28, 28, 17
    R4_S_ADD_CO_CI_U32   29, 29, R_IMM(0)
    R4_S_ADD_CO_U32      30, 30, 17
    R4_S_ADD_CO_CI_U32   31, 31, R_IMM(0)
    R4_S_ADD_CO_U32      32, 32, 17
    R4_S_ADD_CO_CI_U32   33, 33, R_IMM(0)
    R4_S_ADD_CO_U32      34, 34, 17
    R4_S_ADD_CO_CI_U32   35, 35, R_IMM(0)
    R4_S_BRANCH          .lp_multi

.reduce_multi:
    DPP_RED4             1, 2, 4, 5
    DPP_RED4             6, 7, 8, 9
    R4_V_MOV_B32_E32     10, R_IMM(64)
    R4_DS_BPERMUTE_B32   11, 10, 1
    R4_DS_BPERMUTE_B32   12, 10, 2
    R4_DS_BPERMUTE_B32   13, 10, 4
    R4_DS_BPERMUTE_B32   14, 10, 5
    R4_DS_BPERMUTE_B32   15, 10, 6
    R4_DS_BPERMUTE_B32   16, 10, 7
    R4_DS_BPERMUTE_B32   17, 10, 8
    R4_DS_BPERMUTE_B32   18, 10, 9
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     1, R_VSRC(1), 11
    R4_V_ADD_F32_E32     2, R_VSRC(2), 12
    R4_V_ADD_F32_E32     4, R_VSRC(4), 13
    R4_V_ADD_F32_E32     5, R_VSRC(5), 14
    R4_V_ADD_F32_E32     6, R_VSRC(6), 15
    R4_V_ADD_F32_E32     7, R_VSRC(7), 16
    R4_V_ADD_F32_E32     8, R_VSRC(8), 17
    R4_V_ADD_F32_E32     9, R_VSRC(9), 18

    ; Waves 1 and 2 lane 0 write 8 sums to LDS[(wave-1)*32 + tok*4] (64 bytes total)
    R4_V_AND_B32_E32     11, R_IMM(31), 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 11
    R4_S_AND_SAVEEXEC_B32 14, S_VCC_LO
    R4_V_LSHRREV_B32_E32 10, R_IMM(5), 0            ; wave (0, 1, 2)
    R4_V_CMP_NE_U32_E32  R_IMM(0), 10
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_V_ADD_NC_U32_E32  10, R_NEG(1), 10           ; 0 or 1
    R4_V_LSHLREV_B32_E32 10, R_IMM(5), 10           ; 0 or 32
    R4_DS_STORE_B32      10, 1, 0
    R4_DS_STORE_B32      10, 2, 4
    R4_DS_STORE_B32      10, 4, 8
    R4_DS_STORE_B32      10, 5, 12
    R4_DS_STORE_B32      10, 6, 16
    R4_DS_STORE_B32      10, 7, 20
    R4_DS_STORE_B32      10, 8, 24
    R4_DS_STORE_B32      10, 9, 28
    R4_S_WAIT_DSCNT      0
    R4_S_MOV_B32         S_EXEC_LO, 14
    R4_S_BARRIER

    ; Wave 0 lane 0 (tid == 0) adds waves 1 & 2 from LDS, optionally accumulates into y, and stores
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 14, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done

    R4_V_MOV_B32_E32     10, R_IMM(0)
    R4_DS_LOAD_B32       11, 10, 0
    R4_DS_LOAD_B32       12, 10, 4
    R4_DS_LOAD_B32       13, 10, 8
    R4_DS_LOAD_B32       14, 10, 12
    R4_DS_LOAD_B32       15, 10, 16
    R4_DS_LOAD_B32       16, 10, 20
    R4_DS_LOAD_B32       17, 10, 24
    R4_DS_LOAD_B32       18, 10, 28
    R4_DS_LOAD_B32       20, 10, 32
    R4_DS_LOAD_B32       21, 10, 36
    R4_DS_LOAD_B32       22, 10, 40
    R4_DS_LOAD_B32       23, 10, 44
    R4_DS_LOAD_B32       24, 10, 48
    R4_DS_LOAD_B32       25, 10, 52
    R4_DS_LOAD_B32       26, 10, 56
    R4_DS_LOAD_B32       27, 10, 60
    R4_S_WAIT_DSCNT      0

    R4_V_ADD_F32_E32     1, R_VSRC(1), 11
    R4_V_ADD_F32_E32     2, R_VSRC(2), 12
    R4_V_ADD_F32_E32     4, R_VSRC(4), 13
    R4_V_ADD_F32_E32     5, R_VSRC(5), 14
    R4_V_ADD_F32_E32     6, R_VSRC(6), 15
    R4_V_ADD_F32_E32     7, R_VSRC(7), 16
    R4_V_ADD_F32_E32     8, R_VSRC(8), 17
    R4_V_ADD_F32_E32     9, R_VSRC(9), 18

    R4_V_ADD_F32_E32     1, R_VSRC(1), 20
    R4_V_ADD_F32_E32     2, R_VSRC(2), 21
    R4_V_ADD_F32_E32     4, R_VSRC(4), 22
    R4_V_ADD_F32_E32     5, R_VSRC(5), 23
    R4_V_ADD_F32_E32     6, R_VSRC(6), 24
    R4_V_ADD_F32_E32     7, R_VSRC(7), 25
    R4_V_ADD_F32_E32     8, R_VSRC(8), 26
    R4_V_ADD_F32_E32     9, R_VSRC(9), 27

    R4_S_LSHL_B32        17, 2, R_IMM(2)
    R4_S_ADD_CO_U32      4,  4, 17
    R4_S_ADD_CO_CI_U32   5,  5, R_IMM(0)

    ; Store/accumulate active tokens 0..n_tok-1
    R4_S_AND_B32         27, 27, R_IMM(1)           ; s27 = accumulate_into_out

%macro STORE_OR_ACC 2               ; tok_idx, acc_v
    R4_S_CMP_LT_U32      R_IMM(%1), 26
    R4_S_CBRANCH_SCC0    .done
%if %1 > 0
    R4_S_ADD_CO_U32      4, 4, 24
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
%endif
    R4_S_CMP_EQ_U32      27, R_IMM(0)
    R4_S_CBRANCH_SCC1    .st_tok_%[%1]
    R4_GLOBAL_LOAD_B32   12, 10, 4, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     %2, R_VSRC(%2), 12
.st_tok_%[%1]:
    R4_GLOBAL_STORE_B32  10, %2, 4, 0
%endmacro

    STORE_OR_ACC         0, 1
    STORE_OR_ACC         1, 2
    STORE_OR_ACC         2, 4
    STORE_OR_ACC         3, 5
    STORE_OR_ACC         4, 6
    STORE_OR_ACC         5, 7
    STORE_OR_ACC         6, 8
    STORE_OR_ACC         7, 9

.done:
    R4_S_ENDPGM
