; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_head_verify_i8w32.asm - RDNA4 (gfx1201) Bit-Exact
;   FP32 int8_w32 Hot-Chunk Verifier (128 rows/chunk split across 4 sub-WGs)
;
; For H = 16 hot chunks/tok (2,048 exact rows/GPU = 4,096 rows across TP=2):
;   - Launches n_tok * H * 4 WGs (64 WGs at B=1 = 100% CU fill 256 WGs at B=4)
;   - Each WG evaluates 32 contiguous rows of chunk `hot_chunks[t, h]` using
;     EXACT FP32 int8_w32 dot product (zero activation quantization; bit-exact
;     match to k_m5_i8w32_lmhead.asm).
;   - 8 Wave32s/WG, 2 row-pairs (4 rows) per wave -> reduces 8 waves in 64B LDS
;     -> writes per-sub-WG (out_max_val[t, h*4+sub], out_max_idx[t, h*4+sub]).
;
; Kernarg (64B):
;   +0x00: u64 out_max_val   (f32[n_tok, H * 4])
;   +0x08: u64 out_max_idx   (u32[n_tok, H * 4])
;   +0x10: u64 W_i8          (int8[N_loc, 3072])
;   +0x18: u64 W_scale       (fp16[N_loc, 96])
;   +0x20: u64 x_f32         (f32[n_tok, 3072], stride 12288)
;   +0x28: u64 hot_chunks    (u32[n_tok, H])
;   +0x30: u32 N_loc         (131072 or 262144)
;   +0x34: u32 H             (e.g. 16; must be power-of-2 or any >= 1)
;   +0x38: u32 n_tok         (1..4)
;   +0x3C: u32 H_log2        (e.g. 4 for H=16)
; Launch: block_x = 256, grid_x = (n_tok * H * 4) * 256, lds_bytes = 64
; VGPRs: 40 (v0..v39) -> max occupancy
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"

RDNA4_KERNEL_DESC 256, 64, 64, 40, 0, 0x80
times (256 - 64) db 0

%macro UNPACK_I8X4_F32 5
    R4_V_BFE_I32         %2, R_VSRC(%1), R_IMM(0),  R_IMM(8)
    R4_V_BFE_I32         %3, R_VSRC(%1), R_IMM(8),  R_IMM(8)
    R4_V_BFE_I32         %4, R_VSRC(%1), R_IMM(16), R_IMM(8)
    R4_V_BFE_I32         %5, R_VSRC(%1), R_IMM(24), R_IMM(8)
    R4_V_CVT_F32_I32_E32 %2, R_VSRC(%2)
    R4_V_CVT_F32_I32_E32 %3, R_VSRC(%3)
    R4_V_CVT_F32_I32_E32 %4, R_VSRC(%4)
    R4_V_CVT_F32_I32_E32 %5, R_VSRC(%5)
%endmacro

%macro FMAC4_X30 5
    R4_V_FMAC_F32_E32    %1, R_VSRC(%2), 30
    R4_V_FMAC_F32_E32    %1, R_VSRC(%3), 31
    R4_V_FMAC_F32_E32    %1, R_VSRC(%4), 32
    R4_V_FMAC_F32_E32    %1, R_VSRC(%5), 33
%endmacro

%macro PROC_WORD_1TOK 2
    UNPACK_I8X4_F32      (20 + %1), 10, 11, 14, 15
    UNPACK_I8X4_F32      (24 + %1), 16, 17, 18, 19
    R4_S_WAIT_LOADCNT    0
    FMAC4_X30            12, 10, 11, 14, 15
    FMAC4_X30            13, 16, 17, 18, 19
%if %1 < 3
    R4_GLOBAL_LOAD_B128  30, 4, 22, (%2 + 16)
%endif
%endmacro

%macro ARGMAX_DPP_3 1
    R4_V_MOV_B32_DPP     34, 30, %1
    R4_V_MOV_B32_DPP     35, 31, %1
    R4_V_CMP_GT_F32_E32  R_VSRC(34), 30
    R4_V_CNDMASK_B32_E32 30, R_VSRC(30), 34
    R4_V_CNDMASK_B32_E32 31, R_VSRC(31), 35
%endmacro

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid (0 .. n_tok*H*4 - 1)
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=max_val, s[6:7]=max_idx, s[8:9]=W_i8, s[10:11]=W_scale
    R4_S_LOAD_B256       40, 0, 32                  ; s[40:41]=x_f32, s[42:43]=hot_chunks, s44=N_loc, s45=H, s46=n_tok, s47=H_log2
    R4_S_WAIT_KMCNT      0

    ; Decode tgid: sub = tgid & 3, th = tgid >> 2, h = th & (H-1), t = th >> H_log2
    R4_S_AND_B32         12, 2, R_IMM(3)            ; s12 = sub (0..3)
    R4_S_LSHR_B32        13, 2, R_IMM(2)            ; s13 = t*H + h
    R4_S_LSHR_B32        14, 13, 47                 ; s14 = t (0..n_tok-1)

    ; Load chunk_id = hot_chunks[t*H + h]
    R4_S_LSHL_B32        15, 13, R_IMM(2)
    R4_S_ADD_CO_U32      42, 42, 15
    R4_S_ADD_CO_CI_U32   43, 43, R_IMM(0)
    R4_S_LOAD_B32        15, 42, 0                  ; s15 = chunk_id
    R4_S_WAIT_KMCNT      0

    ; Advance x_f32 to token t (+ t * 12288)
    R4_S_MOV_B32_LIT     38, 12288
    R4_S_MUL_I32         19, 14, 38
    R4_S_ADD_CO_U32      40, 40, 19
    R4_S_ADD_CO_CI_U32   41, 41, R_IMM(0)

    ; Lane & wave geometry
    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; v1 = lane
    R4_V_LSHRREV_B32_E32 2, R_IMM(5), 0             ; v2 = wave
    R4_V_READFIRSTLANE_B32 16, 2                    ; s16 = wave (0..7)

    R4_V_LSHLREV_B32_E32 2, R_IMM(4), 1             ; lane * 16 (W_i8 b128)
    R4_V_LSHRREV_B32_E32 3, R_IMM(1), 1
    R4_V_LSHLREV_B32_E32 3, R_IMM(1), 3             ; (lane >> 1) * 2 (W_scale u16)
    R4_V_LSHLREV_B32_E32 4, R_IMM(6), 1             ; lane * 64 (x_f32 b128)

    ; Initialize wave-local argmax: v36 = -2^99, v37 = 0
    R4_V_MOV_B32_LIT     36, 0xF1000000
    R4_V_MOV_B32_E32     37, R_IMM(0)

    ; cur_row0 = chunk_id * 128 + sub * 32 + wave * 2 (2 iters of +16 => 32 rows/WG)
    R4_S_LSHL_B32        17, 15, R_IMM(7)
    R4_S_LSHL_B32        19, 12, R_IMM(5)
    R4_S_ADD_CO_U32      17, 17, 19
    R4_S_ADD_CO_U32      18, 17, R_IMM(32)          ; row_end = sub_base + 32
    R4_S_LSHL_B32        19, 16, R_IMM(1)
    R4_S_ADD_CO_U32      17, 17, 19                 ; s17 = cur_row0

    R4_S_MOV_B32_LIT     36, 3072
    R4_S_MOV_B32_LIT     37, 192

.row_pair_lp:
    ; W_i8 ptrs (64-bit safe)
    R4_S_MUL_I32         19, 17, 36
    R4_S_MUL_HI_U32      24, 17, 36
    R4_S_ADD_CO_U32      20, 8,  19
    R4_S_ADD_CO_CI_U32   21, 9,  24
    R4_S_ADD_CO_U32      30, 20, 36
    R4_S_ADD_CO_CI_U32   31, 21, R_IMM(0)

    ; W_scale ptrs (64-bit safe)
    R4_S_MUL_I32         19, 17, 37
    R4_S_MUL_HI_U32      24, 17, 37
    R4_S_ADD_CO_U32      32, 10, 19
    R4_S_ADD_CO_CI_U32   33, 11, 24
    R4_S_ADD_CO_U32      34, 32, 37
    R4_S_ADD_CO_CI_U32   35, 33, R_IMM(0)

    ; x_f32 ptr -> s[22:23]
    R4_S_MOV_B32         22, 40
    R4_S_MOV_B32         23, 41

    R4_V_MOV_B32_E32     5, R_IMM(0)                ; row0 total acc
    R4_V_MOV_B32_E32     8, R_IMM(0)                ; row1 total acc
    R4_S_MOV_B32         48, R_IMM(0)               ; k_iter = 0..5

.k_lp:
    R4_GLOBAL_LOAD_B128  20, 2, 20, 0
    R4_GLOBAL_LOAD_B128  24, 2, 30, 0
    R4_GLOBAL_LOAD_U16   28, 3, 32, 0
    R4_GLOBAL_LOAD_U16   29, 3, 34, 0
    R4_GLOBAL_LOAD_B128  30, 4, 22, 0
    R4_V_MOV_B32_E32     12, R_IMM(0)
    R4_V_MOV_B32_E32     13, R_IMM(0)
    R4_S_WAIT_LOADCNT    0

    R4_V_CVT_F32_F16_E32 28, R_VSRC(28)
    R4_V_CVT_F32_F16_E32 29, R_VSRC(29)

    PROC_WORD_1TOK       0, 0
    PROC_WORD_1TOK       1, 16
    PROC_WORD_1TOK       2, 32
    PROC_WORD_1TOK       3, 48

    R4_V_FMAC_F32_E32    5, R_VSRC(28), 12
    R4_V_FMAC_F32_E32    8, R_VSRC(29), 13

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
    R4_S_BRANCH          .k_lp

.k_done:
    R4_WAVE32_SUM_F32    5, 30
    R4_WAVE32_SUM_F32    8, 30

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 49, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .after_l0

    R4_V_MOV_B32_E32     30, 17                     ; row0
    R4_V_ADD_NC_U32_E32  31, R_IMM(1), 30           ; row1
    R4_V_CMP_GT_F32_E32  R_VSRC(5), 36
    R4_V_CNDMASK_B32_E32 36, R_VSRC(36), 5
    R4_V_CNDMASK_B32_E32 37, R_VSRC(37), 30
    R4_V_CMP_GT_F32_E32  R_VSRC(8), 36
    R4_V_CNDMASK_B32_E32 36, R_VSRC(36), 8
    R4_V_CNDMASK_B32_E32 37, R_VSRC(37), 31

.after_l0:
    R4_S_MOV_B32         S_EXEC_LO, 49
    R4_S_ADD_CO_U32      17, 17, R_IMM(16)
    R4_S_CMP_LT_U32      17, 18
    R4_S_CBRANCH_SCC1    .row_pair_lp

    ; 8-wave reduction in 64B LDS -> out_max_val[tgid], out_max_idx[tgid]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 49, S_VCC_LO
    R4_S_LSHL_B32        19, 16, R_IMM(2)
    R4_V_MOV_B32_E32     32, 19
    R4_DS_STORE_B32      32, 36, 0
    R4_DS_STORE_B32      32, 37, 32
    R4_S_WAIT_DSCNT      0
    R4_S_MOV_B32         S_EXEC_LO, 49
    R4_S_BARRIER

    R4_S_CMP_EQ_U32      16, R_IMM(0)
    R4_S_CBRANCH_SCC0    .exit

    R4_V_AND_B32_E32     32, R_IMM(7), 1
    R4_V_LSHLREV_B32_E32 32, R_IMM(2), 32
    R4_DS_LOAD_B32       30, 32, 0
    R4_DS_LOAD_B32       31, 32, 32
    R4_S_WAIT_DSCNT      0

    ARGMAX_DPP_3         0x00B1
    ARGMAX_DPP_3         0x004E
    ARGMAX_DPP_3         0x0164

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 49, S_VCC_LO
    R4_S_LSHL_B32        19, 2, R_IMM(2)            ; tgid * 4
    R4_V_MOV_B32_E32     32, 19
    R4_GLOBAL_STORE_B32  32, 30, 4, 0
    R4_GLOBAL_STORE_B32  32, 31, 6, 0
    R4_S_MOV_B32         S_EXEC_LO, 49
    R4_S_WAIT_STORECNT   0

.exit:
    R4_S_ENDPGM
