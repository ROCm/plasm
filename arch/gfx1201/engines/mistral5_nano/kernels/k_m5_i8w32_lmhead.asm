; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_i8w32_lmhead.asm - RDNA4 (gfx1201) Shape-Tuned
; int8_w32 lm_head (K=3072, N=131072 TP2 / 262144 TP1, B=1..4)
; Exact FP32 Logits + Optional Fused Per-WG Argmax Partials
;
; Format: int8_w32
;   - W_i8    : int8[N, 3072]  (3072 bytes/row, 96 groups of 32 int8s)
;   - W_scale : fp16[N, 96]    (192 bytes/row, 1 fp16 scale per 32 int8s)
;   - x_f32   : f32[B, 3072]   (stride 12288 bytes/tok)
;
; Architecture:
;   - block_x = 256 (8 Wave32s/WG). Each wave processes 2 adjacent rows at a time,
;     reusing L1-cached x_f32 loads across both rows
;   - 100% coalesced 512B global_load_b128 for W_i8 (4 cache lines/load),
;     100% coalesced 32B global_load_u16 for W_scale.
;   - Exact FP32 accumulation (zero activation quantization; bit-accurate FP32).
;   - Skips inactive tokens (>= n_tok) cleanly (zero wasted work at B=1).
;   - Dual output mode:
;       * out_logits_f32 != 0 : writes exact f32[B, N] logits
;       * out_max_val    != 0 : reduces 8 waves via 256B LDS and writes per-WG
;                               (out_max_val[B, num_wg], out_max_idx[B, num_wg])
;
; Kernarg (64B):
;   +0x00: u64 out_logits_f32 (f32[B, N], stride N*4; 0 to skip logits write)
;   +0x08: u64 W_i8           (int8[N, 3072])
;   +0x10: u64 W_scale        (fp16[N, 96])
;   +0x18: u64 x_f32          (f32[B, 3072], stride 12288)
;   +0x20: u64 out_max_val    (f32[B, num_wg], stride num_wg*4; 0 to skip argmax)
;   +0x28: u64 out_max_idx    (u32[B, num_wg], stride num_wg*4)
;   +0x30: u32 N              (multiple of 16; e.g. 131072 or 262144)
;   +0x34: u32 n_tok          (1..4)
;   +0x38: u32 rows_per_wg    (multiple of 16; e.g. 128 or 256)
;   +0x3C: u32 num_wg         (N / rows_per_wg)
;
; Launch: block_x = 256, grid_x = num_wg * 256, lds_bytes = 256
; VGPRs: 56 (v0..v55), max 16 waves/SIMD occupancy on gfx1201
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"

RDNA4_KERNEL_DESC 256, 64, 256, 56, 0, 0x80
times (256 - 64) db 0

; Unpack 4 signed int8s from v_src -> 4 FP32 in v_d0..v_d3
%macro UNPACK_I8X4_F32 5            ; v_src, v_d0, v_d1, v_d2, v_d3
    R4_V_BFE_I32         %2, R_VSRC(%1), R_IMM(0),  R_IMM(8)
    R4_V_BFE_I32         %3, R_VSRC(%1), R_IMM(8),  R_IMM(8)
    R4_V_BFE_I32         %4, R_VSRC(%1), R_IMM(16), R_IMM(8)
    R4_V_BFE_I32         %5, R_VSRC(%1), R_IMM(24), R_IMM(8)
    R4_V_CVT_F32_I32_E32 %2, R_VSRC(%2)
    R4_V_CVT_F32_I32_E32 %3, R_VSRC(%3)
    R4_V_CVT_F32_I32_E32 %4, R_VSRC(%4)
    R4_V_CVT_F32_I32_E32 %5, R_VSRC(%5)
%endmacro

; 4-elem FMAC: acc += w0..w3 * x[v30..v33]
%macro FMAC4_X30 5                  ; v_acc, v_w0, v_w1, v_w2, v_w3
    R4_V_FMAC_F32_E32    %1, R_VSRC(%2), 30
    R4_V_FMAC_F32_E32    %1, R_VSRC(%3), 31
    R4_V_FMAC_F32_E32    %1, R_VSRC(%4), 32
    R4_V_FMAC_F32_E32    %1, R_VSRC(%5), 33
%endmacro

; Process one 32-bit word (4 int8s) for BOTH row0 (v20+w_idx) and row1 (v24+w_idx) across active tokens 0..n_tok-1
; Assumes x[tok0] for this word is already in flight or loaded in v30..v33
%macro PROC_WORD_I8 2               ; w_idx (0..3), x_byte_off (0,16,32,48)
    UNPACK_I8X4_F32      (20 + %1), 34, 35, 36, 37
    UNPACK_I8X4_F32      (24 + %1), 38, 39, 40, 41
    R4_S_WAIT_LOADCNT    0
    FMAC4_X30            12, 34, 35, 36, 37
    FMAC4_X30            16, 38, 39, 40, 41
    R4_S_CMP_LT_U32      R_IMM(1), 13               ; 1 < n_tok?
    R4_S_CBRANCH_SCC0    .pw_next_%[%1]
    R4_GLOBAL_LOAD_B128  30, 4, 24, %2              ; x[tok1]
    R4_S_WAIT_LOADCNT    0
    FMAC4_X30            13, 34, 35, 36, 37
    FMAC4_X30            17, 38, 39, 40, 41
    R4_S_CMP_LT_U32      R_IMM(2), 13               ; 2 < n_tok?
    R4_S_CBRANCH_SCC0    .pw_next_%[%1]
    R4_GLOBAL_LOAD_B128  30, 4, 26, %2              ; x[tok2]
    R4_S_WAIT_LOADCNT    0
    FMAC4_X30            14, 34, 35, 36, 37
    FMAC4_X30            18, 38, 39, 40, 41
    R4_S_CMP_LT_U32      R_IMM(3), 13               ; 3 < n_tok?
    R4_S_CBRANCH_SCC0    .pw_next_%[%1]
    R4_GLOBAL_LOAD_B128  30, 4, 28, %2              ; x[tok3]
    R4_S_WAIT_LOADCNT    0
    FMAC4_X30            15, 34, 35, 36, 37
    FMAC4_X30            19, 38, 39, 40, 41
.pw_next_%[%1]:
%if %1 < 3
    R4_GLOBAL_LOAD_B128  30, 4, 22, (%2 + 16)       ; prefetch x[tok0] for next word
%endif
%endmacro

%macro ARGMAX_DPP_3 1
    R4_V_MOV_B32_DPP     34, 30, %1
    R4_V_MOV_B32_DPP     35, 31, %1
    R4_V_CMP_GT_F32_E32  R_VSRC(34), 30
    R4_V_CNDMASK_B32_E32 30, R_VSRC(30), 34
    R4_V_CNDMASK_B32_E32 31, R_VSRC(31), 35
%endmacro

    ; --- Load kernargs ---
    R4_S_MOV_B32         2,  S_TTMP9                ; s2 = wg
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=logits, s[6:7]=W_i8, s[8:9]=W_scale, s[10:11]=x_f32
    R4_S_LOAD_B256       40, 0, 32                  ; s[40:41]=max_val, s[42:43]=max_idx, s44=N, s45=n_tok, s46=rows_per_wg, s47=num_wg
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32         12, 44                     ; s12 = N
    R4_S_MOV_B32         13, 45                     ; s13 = n_tok (1..4)
    R4_S_MOV_B32         14, 46                     ; s14 = rows_per_wg
    R4_S_MOV_B32         15, 47                     ; s15 = num_wg

    ; Lane & wave geometry
    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2, R_IMM(5),  0            ; v2 = wave (0..7)
    R4_V_READFIRSTLANE_B32 16, 2                    ; s16 = wave (0..7)

    ; Constant lane offsets:
    ;   v2 = lane * 16 (W_i8 b128)
    ;   v3 = (lane >> 1) * 2 (W_scale u16)
    ;   v4 = lane * 64 (x_f32 b128 base)
    R4_V_LSHLREV_B32_E32 2, R_IMM(4), 1
    R4_V_LSHRREV_B32_E32 3, R_IMM(1), 1
    R4_V_LSHLREV_B32_E32 3, R_IMM(1), 3
    R4_V_LSHLREV_B32_E32 4, R_IMM(6), 1

    ; Initialize wave-local argmax trackers: v48..v51 = -2^99, v52..v55 = 0
    R4_V_MOV_B32_LIT     48, 0xF1000000
    R4_V_MOV_B32_LIT     49, 0xF1000000
    R4_V_MOV_B32_LIT     50, 0xF1000000
    R4_V_MOV_B32_LIT     51, 0xF1000000
    R4_V_MOV_B32_E32     52, R_IMM(0)
    R4_V_MOV_B32_E32     53, R_IMM(0)
    R4_V_MOV_B32_E32     54, R_IMM(0)
    R4_V_MOV_B32_E32     55, R_IMM(0)

    ; Row loop setup:
    ;   row0 = wg * rows_per_wg + wave * 2
    ;   row_end = min((wg + 1) * rows_per_wg, N)
    ;   step = 16 rows per pair iter (8 waves * 2 rows)
    R4_S_MUL_I32         17, 2, 14                  ; wg * rows_per_wg
    R4_S_ADD_CO_U32      18, 17, 14                 ; (wg + 1) * rows_per_wg
    R4_S_CMP_LT_U32      12, 18                     ; N < row_end?
    R4_S_CBRANCH_SCC0    .row_end_ok
    R4_S_MOV_B32         18, 12                     ; clamp row_end = N
.row_end_ok:
    R4_S_LSHL_B32        19, 16, R_IMM(1)           ; wave * 2
    R4_S_ADD_CO_U32      17, 17, 19                 ; s17 = cur_row0

    ; Precompute constants
    R4_S_MOV_B32_LIT     36, 3072                   ; W_i8 row bytes
    R4_S_MOV_B32_LIT     37, 192                    ; W_scale row bytes
    R4_S_MOV_B32_LIT     38, 12288                  ; x_f32 tok stride (3072 * 4)
    R4_S_LSHL_B32        39, 12, R_IMM(2)           ; logits tok stride (N * 4)

    R4_S_CMP_LT_U32      17, 18
    R4_S_CBRANCH_SCC0    .rows_done

.row_pair_loop:
    ; Set up W_i8 ptrs: s[20:21] = row0, s[30:31] = row1
    R4_S_MUL_I32         19, 17, 36                 ; row0 * 3072
    R4_S_ADD_CO_U32      20, 6,  19
    R4_S_ADD_CO_CI_U32   21, 7,  R_IMM(0)
    R4_S_ADD_CO_U32      30, 20, 36                 ; row1 = row0 + 3072
    R4_S_ADD_CO_CI_U32   31, 21, R_IMM(0)

    ; Set up W_scale ptrs: s[32:33] = row0, s[34:35] = row1
    R4_S_MUL_I32         19, 17, 37                 ; row0 * 192
    R4_S_ADD_CO_U32      32, 8,  19
    R4_S_ADD_CO_CI_U32   33, 9,  R_IMM(0)
    R4_S_ADD_CO_U32      34, 32, 37                 ; row1 = row0 + 192
    R4_S_ADD_CO_CI_U32   35, 33, R_IMM(0)

    ; Set up x_f32 ptrs for tok 0..3: s[22:23], s[24:25], s[26:27], s[28:29]
    R4_S_MOV_B32         22, 10
    R4_S_MOV_B32         23, 11
    R4_S_ADD_CO_U32      24, 22, 38
    R4_S_ADD_CO_CI_U32   25, 23, R_IMM(0)
    R4_S_ADD_CO_U32      26, 24, 38
    R4_S_ADD_CO_CI_U32   27, 25, R_IMM(0)
    R4_S_ADD_CO_U32      28, 26, 38
    R4_S_ADD_CO_CI_U32   29, 27, R_IMM(0)

    ; Zero row0 total accs (v44..v47 -> wait: v4 is x_off Use v5..v11 + v42)
    ; Wait: let's keep total accs in:
    ;   row0 tok0..3: v5, v6, v7, v42
    ;   row1 tok0..3: v8, v9, v10, v11
    R4_V_MOV_B32_E32     5,  R_IMM(0)
    R4_V_MOV_B32_E32     6,  R_IMM(0)
    R4_V_MOV_B32_E32     7,  R_IMM(0)
    R4_V_MOV_B32_E32     42, R_IMM(0)
    R4_V_MOV_B32_E32     8,  R_IMM(0)
    R4_V_MOV_B32_E32     9,  R_IMM(0)
    R4_V_MOV_B32_E32     10, R_IMM(0)
    R4_V_MOV_B32_E32     11, R_IMM(0)

    R4_S_MOV_B32         48, R_IMM(0)               ; s48 = k_iter (0..5 -> 6 * 512 = 3072)

.k_loop:
    ; Coalesced loads for row0 & row1 (16 int8s + fp16 scale each) + x[tok0, word0]
    R4_GLOBAL_LOAD_B128  20, 2, 20, 0               ; W_i8 row0 (512B across wave)
    R4_GLOBAL_LOAD_B128  24, 2, 30, 0               ; W_i8 row1 (512B across wave)
    R4_GLOBAL_LOAD_U16   28, 3, 32, 0               ; W_scale row0
    R4_GLOBAL_LOAD_U16   29, 3, 34, 0               ; W_scale row1
    R4_GLOBAL_LOAD_B128  30, 4, 22, 0               ; x[tok0, w0]

    ; Zero 16-elem half-group accumulators (v12..v15 row0, v16..v19 row1)
    R4_V_MOV_B32_E32     12, R_IMM(0)
    R4_V_MOV_B32_E32     13, R_IMM(0)
    R4_V_MOV_B32_E32     14, R_IMM(0)
    R4_V_MOV_B32_E32     15, R_IMM(0)
    R4_V_MOV_B32_E32     16, R_IMM(0)
    R4_V_MOV_B32_E32     17, R_IMM(0)
    R4_V_MOV_B32_E32     18, R_IMM(0)
    R4_V_MOV_B32_E32     19, R_IMM(0)

    R4_S_WAIT_LOADCNT    0

    R4_V_CVT_F32_F16_E32 28, R_VSRC(28)             ; scale0
    R4_V_CVT_F32_F16_E32 29, R_VSRC(29)             ; scale1

    PROC_WORD_I8         0, 0
    PROC_WORD_I8         1, 16
    PROC_WORD_I8         2, 32
    PROC_WORD_I8         3, 48

    ; Accumulate scaled 16-elem half-group dots into totals
    R4_V_FMAC_F32_E32    5,  R_VSRC(28), 12
    R4_V_FMAC_F32_E32    8,  R_VSRC(29), 16
    R4_S_CMP_LT_U32      R_IMM(1), 13
    R4_S_CBRANCH_SCC0    .k_adv
    R4_V_FMAC_F32_E32    6,  R_VSRC(28), 13
    R4_V_FMAC_F32_E32    9,  R_VSRC(29), 17
    R4_S_CMP_LT_U32      R_IMM(2), 13
    R4_S_CBRANCH_SCC0    .k_adv
    R4_V_FMAC_F32_E32    7,  R_VSRC(28), 14
    R4_V_FMAC_F32_E32    10, R_VSRC(29), 18
    R4_S_CMP_LT_U32      R_IMM(3), 13
    R4_S_CBRANCH_SCC0    .k_adv
    R4_V_FMAC_F32_E32    42, R_VSRC(28), 15
    R4_V_FMAC_F32_E32    11, R_VSRC(29), 19

.k_adv:
    R4_S_ADD_CO_U32      48, 48, R_IMM(1)
    R4_S_CMP_LT_U32      48, R_IMM(6)
    R4_S_CBRANCH_SCC0    .k_done

    R4_S_MOV_B32_LIT     19, 512
    R4_S_ADD_CO_U32      20, 20, 19
    R4_S_ADD_CO_CI_U32   21, 21, R_IMM(0)
    R4_S_ADD_CO_U32      30, 30, 19
    R4_S_ADD_CO_CI_U32   31, 31, R_IMM(0)

    R4_S_ADD_CO_U32      32, 32, R_IMM(32)
    R4_S_ADD_CO_CI_U32   33, 33, R_IMM(0)
    R4_S_ADD_CO_U32      34, 34, R_IMM(32)
    R4_S_ADD_CO_CI_U32   35, 35, R_IMM(0)

    R4_S_MOV_B32_LIT     19, 2048
    R4_S_ADD_CO_U32      22, 22, 19
    R4_S_ADD_CO_CI_U32   23, 23, R_IMM(0)
    R4_S_ADD_CO_U32      24, 24, 19
    R4_S_ADD_CO_CI_U32   25, 25, R_IMM(0)
    R4_S_ADD_CO_U32      26, 26, 19
    R4_S_ADD_CO_CI_U32   27, 27, R_IMM(0)
    R4_S_ADD_CO_U32      28, 28, 19
    R4_S_ADD_CO_CI_U32   29, 29, R_IMM(0)
    R4_S_BRANCH          .k_loop

.k_done:
    ; Wave32 DPP + bpermute reduction for active tokens (result in lane 0)
    R4_WAVE32_SUM_F32    5,  30
    R4_WAVE32_SUM_F32    8,  30
    R4_S_CMP_LT_U32      R_IMM(1), 13
    R4_S_CBRANCH_SCC0    .red_done
    R4_WAVE32_SUM_F32    6,  30
    R4_WAVE32_SUM_F32    9,  30
    R4_S_CMP_LT_U32      R_IMM(2), 13
    R4_S_CBRANCH_SCC0    .red_done
    R4_WAVE32_SUM_F32    7,  30
    R4_WAVE32_SUM_F32    10, 30
    R4_S_CMP_LT_U32      R_IMM(3), 13
    R4_S_CBRANCH_SCC0    .red_done
    R4_WAVE32_SUM_F32    42, 30
    R4_WAVE32_SUM_F32    11, 30

.red_done:
    ; Lane 0 writes logits (if out_logits_f32 != 0) & updates wave-local argmax
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 49, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .after_l0

    ; Check if out_logits_f32 != 0
    R4_S_OR_B32          19, 4, 5
    R4_S_CMP_EQ_U32      19, R_IMM(0)
    R4_S_CBRANCH_SCC1    .skip_logits_st

    R4_S_LSHL_B32        19, 17, R_IMM(2)           ; row0 * 4
    R4_S_ADD_CO_U32      20, 4,  19
    R4_S_ADD_CO_CI_U32   21, 5,  R_IMM(0)
    R4_V_MOV_B32_E32     32, R_IMM(0)

    ; Store tok 0 (row0, row1) as b64
    R4_V_MOV_B32_E32     30, R_VSRC(5)
    R4_V_MOV_B32_E32     31, R_VSRC(8)
    R4_GLOBAL_STORE_B64  32, 30, 20, 0
    R4_S_CMP_LT_U32      R_IMM(1), 13
    R4_S_CBRANCH_SCC0    .skip_logits_st

    R4_S_ADD_CO_U32      20, 20, 39
    R4_S_ADD_CO_CI_U32   21, 21, R_IMM(0)
    R4_V_MOV_B32_E32     30, R_VSRC(6)
    R4_V_MOV_B32_E32     31, R_VSRC(9)
    R4_GLOBAL_STORE_B64  32, 30, 20, 0
    R4_S_CMP_LT_U32      R_IMM(2), 13
    R4_S_CBRANCH_SCC0    .skip_logits_st

    R4_S_ADD_CO_U32      20, 20, 39
    R4_S_ADD_CO_CI_U32   21, 21, R_IMM(0)
    R4_V_MOV_B32_E32     30, R_VSRC(7)
    R4_V_MOV_B32_E32     31, R_VSRC(10)
    R4_GLOBAL_STORE_B64  32, 30, 20, 0
    R4_S_CMP_LT_U32      R_IMM(3), 13
    R4_S_CBRANCH_SCC0    .skip_logits_st

    R4_S_ADD_CO_U32      20, 20, 39
    R4_S_ADD_CO_CI_U32   21, 21, R_IMM(0)
    R4_V_MOV_B32_E32     30, R_VSRC(42)
    R4_V_MOV_B32_E32     31, R_VSRC(11)
    R4_GLOBAL_STORE_B64  32, 30, 20, 0

.skip_logits_st:
    ; Update wave-local argmax if out_max_val != 0
    R4_S_OR_B32          19, 40, 41
    R4_S_CMP_EQ_U32      19, R_IMM(0)
    R4_S_CBRANCH_SCC1    .after_l0

    R4_V_MOV_B32_E32     30, 17                     ; v30 = row0
    R4_V_ADD_NC_U32_E32  31, R_IMM(1), 30           ; v31 = row1

%macro UPD_MAX 3                    ; v_best_val, v_best_idx, v_r0_val, (v_r1_val is next)
    R4_V_CMP_GT_F32_E32  R_VSRC(%3), %1
    R4_V_CNDMASK_B32_E32 %1, R_VSRC(%1), %3
    R4_V_CNDMASK_B32_E32 %2, R_VSRC(%2), 30
%endmacro
%macro UPD_MAX1 3
    R4_V_CMP_GT_F32_E32  R_VSRC(%3), %1
    R4_V_CNDMASK_B32_E32 %1, R_VSRC(%1), %3
    R4_V_CNDMASK_B32_E32 %2, R_VSRC(%2), 31
%endmacro

    UPD_MAX              48, 52, 5
    UPD_MAX1             48, 52, 8
    R4_S_CMP_LT_U32      R_IMM(1), 13
    R4_S_CBRANCH_SCC0    .after_l0
    UPD_MAX              49, 53, 6
    UPD_MAX1             49, 53, 9
    R4_S_CMP_LT_U32      R_IMM(2), 13
    R4_S_CBRANCH_SCC0    .after_l0
    UPD_MAX              50, 54, 7
    UPD_MAX1             50, 54, 10
    R4_S_CMP_LT_U32      R_IMM(3), 13
    R4_S_CBRANCH_SCC0    .after_l0
    UPD_MAX              51, 55, 42
    UPD_MAX1             51, 55, 11

.after_l0:
    R4_S_MOV_B32         S_EXEC_LO, 49
    R4_S_ADD_CO_U32      17, 17, R_IMM(16)          ; next pair (+16 rows across 8 waves)
    R4_S_CMP_LT_U32      17, 18
    R4_S_CBRANCH_SCC1    .row_pair_loop

.rows_done:
    ; If out_max_val == 0, exit immediately
    R4_S_OR_B32          19, 40, 41
    R4_S_CMP_EQ_U32      19, R_IMM(0)
    R4_S_CBRANCH_SCC1    .exit

    ; Lane 0 of each of 8 waves writes wave-local (best_val[0..3], best_idx[0..3]) to LDS (256B)
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 49, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .skip_lds_max

    R4_S_LSHL_B32        19, 16, R_IMM(2)           ; wave * 4
    R4_V_MOV_B32_E32     32, 19
    R4_DS_STORE_B32      32, 48, 0                  ; tok 0 val
    R4_DS_STORE_B32      32, 52, 32                 ; tok 0 idx
    R4_DS_STORE_B32      32, 49, 64                 ; tok 1 val
    R4_DS_STORE_B32      32, 53, 96                 ; tok 1 idx
    R4_DS_STORE_B32      32, 50, 128                ; tok 2 val
    R4_DS_STORE_B32      32, 54, 160                ; tok 2 idx
    R4_DS_STORE_B32      32, 51, 192                ; tok 3 val
    R4_DS_STORE_B32      32, 55, 224                ; tok 3 idx
    R4_S_WAIT_DSCNT      0

.skip_lds_max:
    R4_S_MOV_B32         S_EXEC_LO, 49
    R4_S_BARRIER

    ; Wave 0 reduces 8 waves via 3-step DPP (lanes 0..7) and lane 0 writes per-WG partials
    R4_S_CMP_EQ_U32      16, R_IMM(0)
    R4_S_CBRANCH_SCC0    .exit

    R4_V_AND_B32_E32     32, R_IMM(7), 1
    R4_V_LSHLREV_B32_E32 32, R_IMM(2), 32           ; (lane & 7) * 4
    R4_S_LSHL_B32        20, 2,  R_IMM(2)           ; wg * 4
    R4_S_LSHL_B32        21, 15, R_IMM(2)           ; num_wg * 4 (tok stride)
    R4_S_ADD_CO_U32      40, 40, 20
    R4_S_ADD_CO_CI_U32   41, 41, R_IMM(0)
    R4_S_ADD_CO_U32      42, 42, 20
    R4_S_ADD_CO_CI_U32   43, 43, R_IMM(0)

    R4_S_MOV_B32         19, R_IMM(0)               ; tok = 0..n_tok-1
    R4_V_MOV_B32_E32     36, R_IMM(0)

.tok_max_lp:
    R4_DS_LOAD_B32       30, 32, 0
    R4_DS_LOAD_B32       31, 32, 32
    R4_S_WAIT_DSCNT      0

    ARGMAX_DPP_3         0x00B1                     ; xor 1
    ARGMAX_DPP_3         0x004E                     ; xor 2
    ARGMAX_DPP_3         0x0164                     ; xor 4

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 49, S_VCC_LO
    R4_GLOBAL_STORE_B32  36, 30, 40, 0
    R4_GLOBAL_STORE_B32  36, 31, 42, 0
    R4_S_MOV_B32         S_EXEC_LO, 49

    R4_S_ADD_CO_U32      19, 19, R_IMM(1)
    R4_S_CMP_LT_U32      19, 13
    R4_S_CBRANCH_SCC0    .exit

    R4_V_ADD_NC_U32_E32  32, R_IMM(64), 32
    R4_S_ADD_CO_U32      40, 40, 21
    R4_S_ADD_CO_CI_U32   41, 41, R_IMM(0)
    R4_S_ADD_CO_U32      42, 42, 21
    R4_S_ADD_CO_CI_U32   43, 43, R_IMM(0)
    R4_S_BRANCH          .tok_max_lp

.exit:
    R4_S_ENDPGM
