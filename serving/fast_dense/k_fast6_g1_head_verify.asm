; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; serving/fast_dense/k_fast6_g1_head_verify.asm - RDNA4 (gfx1201)
; Exact FAST6-G1 Hot-Chunk Verifier (128 vocab rows/chunk split into 4 sub-WGs)
;
; Evaluates the exact FP32 FAST6-G1 dot product on H hot chunks per token
; (128 rows/chunk, 32 rows/sub-WG, 4 rows/wave across 8 Wave32s) and writes
; per-sub-WG argmax (out_max_val[t, h*4+sub], out_max_idx[t, h*4+sub]).
; Works for any K multiple of 128 (Nano K=3072, Flash K=5632) and B=1..8.
;
; Kernarg (80B):
;   +0x00: u64 out_max_val      (f32[n_tok, H * 4])
;   +0x08: u64 out_max_idx      (u32[n_tok, H * 4])
;   +0x10: u64 w_i32            (i32[N_loc, k_words])
;   +0x18: u64 sc_f32           (f32[N_loc])
;   +0x20: u64 x_f32            (f32[n_tok, K], unrotated, stride K * 4)
;   +0x28: u64 hot_chunks       (u32[n_tok, H])
;   +0x30: u64 tables           (FastDenseTables 6656B GPU VA)
;   +0x38: u32 N_loc            (vocab shard size)
;   +0x3C: u32 K                (hidden dim, multiple of 128)
;   +0x40: u32 k_words          (words_for_k(K))
;   +0x44: u32 H                (power of 2, e.g. 32 or 64)
;   +0x48: u32 n_tok            (1..8)
;   +0x4C: u32 H_log2           (bits 0..15 = H_log2, bit 16 = X_ALREADY_ROTATED)
;
; Launch: block_x = 256, grid_x = (n_tok * H * 4) * 256, lds_bytes = 9280
; VGPRs: 48 (v0..v47)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "fast_dense_tables.inc"
%include "fast_dense_isa.inc"

RDNA4_KERNEL_DESC 256, 80, 9280, 48, 0, 0x80
times (256 - 64) db 0

; LDS layout (9,280 B):
;   +0x0000 (0):    BOOK_G1C_F32[2048] (8192 B)
;   +0x2000 (8192): G1_HIGH_U16[128]   (256 B)
;   +0x2100 (8448): G1_LOW_U16[16]     (32 B)
;   +0x2200 (8704): X_ROT_F32[128]     (512 B)
;   +0x2400 (9216): WAVE_MAX_VAL[8]    (32 B) + WAVE_MAX_IDX[8] (32 B)
%define LDS_X_ROT           8704
%define LDS_WMAX            9216

; VOPC: v_cmp_eq_f32_e32 src0, vsrc1
%macro HV_V_CMP_EQ_F32_E32 2
    dd (0x7C240000 | (((%2) & 0xFF) << 9) | ((%1) & 0x1FF))
%endmacro

    R4_S_MOV_B32         2,  S_TTMP9                ; s2 = tgid (0 .. n_tok*H*4 - 1)
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=max_val, s[6:7]=max_idx, s[8:9]=w_i32, s[10:11]=sc
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=x_f32, s[14:15]=hot_chunks, s[16:17]=tables, s18=N_loc, s19=K
    R4_S_LOAD_B128       40, 0, 64                  ; s40=k_words, s41=H, s42=n_tok, s43=H_log2
    R4_S_WAIT_KMCNT      0

    ; Unpack H_log2 (bits 0..15 -> s43) and X_ALREADY_ROTATED (bit 16 -> s68)
    R4_S_LSHR_B32        68, 43, R_IMM(16)
    R4_S_MOV_B32_LIT     20, 0xFFFF
    R4_S_AND_B32         43, 43, 20

    ; Decode tgid: sub = tgid & 3, th = tgid >> 2, t = th >> H_log2
    R4_S_AND_B32         44, 2,  R_IMM(3)           ; s44 = sub (0..3)
    R4_S_LSHR_B32        45, 2,  R_IMM(2)           ; s45 = t*H + h
    R4_S_LSHR_B32        46, 45, 43                 ; s46 = t (0..n_tok-1)

    ; Load chunk_id = hot_chunks[t*H + h] -> s47
    R4_S_LSHL_B32        20, 45, R_IMM(2)
    FD_S_ADD64_U32       14, 20
    R4_S_LOAD_B32        47, 14, 0

    FD_LOAD_G1_TABLES_F32_LDS 16

    R4_V_AND_B32_E32     1,  R_IMM(31), 0           ; v1 = lane
    R4_V_LSHRREV_B32_E32 2,  R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 48, 2                    ; s48 = wave (0..7)

    R4_S_WAIT_KMCNT      0                          ; s47 = chunk_id ready

    ; Advance x_f32 (s[12:13]) += t * K * 4
    R4_S_MUL_I32         20, 46, 19
    R4_S_LSHL_B32        20, 20, R_IMM(2)
    FD_S_ADD64_U32       12, 20

    ; sm64_base (s[16:17]) += FD_TBL_SM64_OFF
    R4_S_MOV_B32_LIT     20, FD_TBL_SM64_OFF
    FD_S_ADD64_U32       16, 20

    R4_S_LSHR_B32        49, 19, R_IMM(7)           ; s49 = G = K / 128
    R4_S_LSHL_B32        50, 40, R_IMM(2)           ; s50 = row_bytes = k_words * 4
    R4_S_MUL_I32         51, 49, R_IMM(3)
    R4_S_LSHL_B32        51, 51, R_IMM(5)           ; s51 = G * 96 (meta offset)

    ; This wave evaluates 4 rows: row_base = chunk_id*128 + sub*32 + wave*4 -> s52
    R4_S_LSHL_B32        52, 47, R_IMM(7)
    R4_S_LSHL_B32        20, 44, R_IMM(5)
    R4_S_ADD_CO_U32      52, 52, 20
    R4_S_LSHL_B32        20, 48, R_IMM(2)
    R4_S_ADD_CO_U32      52, 52, 20                 ; s52 = row0

    ; Precompute lane offsets
    R4_V_LSHLREV_B32_E32 2,  R_IMM(1),  1
    R4_V_ADD_NC_U32_E32  3,  R_IMM(64), 1
    R4_V_LSHRREV_B32_E32 4,  R_IMM(2),  1
    R4_V_OR_B32_E32      5,  R_IMM(8),  4
    R4_V_AND_B32_E32     6,  R_IMM(3),  1
    R4_V_LSHLREV_B32_E32 6,  R_IMM(2),  6
    R4_V_LSHLREV_B32_E32 7,  R_IMM(1),  4
    R4_V_LSHLREV_B32_E32 8,  R_IMM(4),  1
    R4_V_LSHRREV_B32_E32 9,  R_IMM(3),  1
    R4_V_LSHLREV_B32_E32 9,  R_IMM(2),  9
    R4_V_AND_B32_E32     10, R_IMM(7),  1
    R4_V_LSHLREV_B32_E32 10, R_IMM(2),  10
    R4_V_XOR_B32_E32     42, R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 42, R_IMM(2),  42
    R4_S_MOV_B32_LIT     20, LDS_X_ROT
    R4_V_ADD_NC_U32_E32  43, 20, 8                  ; v43 = LDS_X_ROT + lane * 16

    R4_S_MOV_B32_LIT     54, FD_HAD_SCALE_F32
    R4_S_MOV_B32_LIT     55, 0x80000000
    R4_S_MOV_B32_LIT     64, 0x66CCAA00
    R4_S_MOV_B32_LIT     65, 0x963C5AF0
    R4_S_MOV_B32_LIT     66, 0x000000FF
    R4_S_MOV_B32_LIT     67, 0x0000FFFF

    ; Zero 4 row accumulators v44..v47
    R4_V_MOV_B32_E32     44, R_IMM(0)
    R4_V_MOV_B32_E32     45, R_IMM(0)
    R4_V_MOV_B32_E32     46, R_IMM(0)
    R4_V_MOV_B32_E32     47, R_IMM(0)

    ; Clamp wave's 4 row base: if row0 + 3 >= N_loc, clamp row0 to 0 for safe loads
    R4_S_ADD_CO_U32      20, 52, R_IMM(3)
    R4_S_MOV_B32         53, 52
    R4_S_CMP_LT_U32      20, 18
    R4_S_CBRANCH_SCC1    .r0_safe
    R4_S_MOV_B32         53, R_IMM(0)
.r0_safe:
    ; w_row0 -> s[56:57]
    R4_S_MUL_HI_U32      21, 53, 50
    R4_S_MUL_I32         20, 53, 50
    R4_S_ADD_CO_U32      56, 8,  20
    R4_S_ADD_CO_CI_U32   57, 9,  21

    ; Loop g = 0 .. G - 1
    R4_S_MOV_B32         58, R_IMM(0)
    R4_S_BITCMP1_B32     68, R_IMM(0)               ; X_ALREADY_ROTATED?
    R4_S_CBRANCH_SCC1    .rot_g_loop

.g_loop:
    ; Wave 0 loads & rotates x[t, g*128..+127] into LDS_X_ROT
    R4_S_CMP_EQ_U32      48, R_IMM(0)
    R4_S_CBRANCH_SCC0    .skip_x
    R4_S_LSHL_B32        20, 58, R_IMM(9)
    R4_S_ADD_CO_U32      22, 12, 20
    R4_S_ADD_CO_CI_U32   23, 13, R_IMM(0)
    R4_GLOBAL_LOAD_B128  24, 8,  22, 0
    R4_S_LSHL_B32        20, 58, R_IMM(4)
    R4_S_ADD_CO_U32      22, 16, 20
    R4_S_ADD_CO_CI_U32   23, 17, R_IMM(0)
    R4_GLOBAL_LOAD_B32   13, 9,  22, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHRREV_B32_E32 13, R_VSRC(10), 13
    FD_APPLY_SIGN4_V24_27 13, 14, 55
    FD_FWHT128_V24_27_NORM 42, 54
    R4_DS_STORE_B128     43, 24, 0
    R4_S_WAIT_DSCNT      0
.skip_x:
    R4_S_BARRIER

    ; All waves read x_rot -> v36..v39
    R4_DS_LOAD_B128      36, 43, 0
    R4_S_WAIT_DSCNT      0

    ; Evaluate 4 rows (r = 0..3) of this wave for group g
    R4_S_MOV_B32         60, 56
    R4_S_MOV_B32         61, 57
%assign _r 0
%rep 4
    R4_S_ADD_CO_U32      62, 60, 51                 ; meta_base = w_row + G*96
    R4_S_ADD_CO_CI_U32   63, 61, R_IMM(0)
    R4_S_LSHL_B32        20, 58, R_IMM(1)
    R4_S_AND_B32         21, 20, R_NEG(4)
    R4_S_ADD_CO_U32      22, 62, 21
    R4_S_ADD_CO_CI_U32   23, 63, R_IMM(0)
    R4_S_LOAD_B32        24, 22, 0

    R4_S_MUL_I32         20, 58, R_IMM(3)
    R4_S_LSHL_B32        20, 20, R_IMM(5)
    R4_S_ADD_CO_U32      26, 60, 20
    R4_S_ADD_CO_CI_U32   27, 61, R_IMM(0)
    R4_GLOBAL_LOAD_U16   11, 2,  26, 0
    R4_GLOBAL_LOAD_U8    12, 3,  26, 0

    R4_S_WAIT_KMCNT      0
    R4_S_AND_B32         20, 58, R_IMM(1)
    R4_S_LSHL_B32        20, 20, R_IMM(4)
    R4_S_LSHR_B32        24, 24, 20
    R4_S_AND_B32         24, 24, 67

    R4_S_AND_B32         25, 24, R_IMM(15)
    R4_S_LSHL_B32        25, 25, R_IMM(9)
    R4_S_LSHR_B32        26, 24, R_IMM(4)
    R4_S_LSHR_B32        27, 26, R_IMM(8)
    R4_S_LSHL_B32        27, 27, R_IMM(4)
    R4_S_AND_B32         28, 26, R_IMM(15)
    R4_S_LSHL_B32        28, 28, R_IMM(1)
    R4_S_LSHR_B32        29, 26, R_IMM(4)
    R4_S_AND_B32         29, 29, R_IMM(15)

    R4_V_ADD_NC_U32_E32  14, 27, 7
    R4_DS_LOAD_U16       15, 14, 8192
    R4_V_MOV_B32_E32     14, 28
    R4_DS_LOAD_U16       16, 14, 8448

    FD_MID_MASK_SALU     29, 29, 64, 65, 66, 30
    R4_V_BFE_I32         17, 29, R_VSRC(4), R_IMM(1)

    R4_S_WAIT_LOADCNT_DSCNT 0

    R4_V_XOR_B32_E32     15, R_VSRC(15), 16
    R4_V_XOR_B32_E32     15, R_VSRC(15), 17
    R4_V_LSHRREV_B32_E32 15, R_VSRC(6), 15
    R4_V_AND_B32_E32     15, R_IMM(15), 15

    FD_DECODE4_F32_BOOK  20, 11, 12, 15, 25

    R4_S_WAIT_DSCNT      0
    R4_V_FMAC_F32_E32    (44 + _r), R_VSRC(20), 36
    R4_V_FMAC_F32_E32    (44 + _r), R_VSRC(21), 37
    R4_V_FMAC_F32_E32    (44 + _r), R_VSRC(22), 38
    R4_V_FMAC_F32_E32    (44 + _r), R_VSRC(23), 39

%if _r < 3
    FD_S_ADD64_U32       60, 50
%endif
%assign _r (_r + 1)
%endrep

    R4_S_BARRIER
    R4_S_ADD_CO_U32      58, 58, R_IMM(1)
    R4_S_CMP_LT_U32      58, 49
    R4_S_CBRANCH_SCC1    .g_loop
    R4_S_BRANCH          .hv_epilogue

; --- Zero-Barrier Pipelined Fast Path (X_ALREADY_ROTATED, 4 rows overlapped!) ---
; Issues x_rot(g) + row0 + row1 loads together, prefetches row2 while decoding row0
; and row3 while decoding row1, zero s_barrier inside K-group loop!
%macro HV_ISSUE_ROW 4
    R4_S_ADD_CO_U32      62, %4, 51
    R4_S_ADD_CO_CI_U32   63, ((%4) + 1), R_IMM(0)
    R4_S_LSHL_B32        20, 58, R_IMM(1)
    R4_S_AND_B32         21, 20, R_NEG(4)
    R4_S_ADD_CO_U32      22, 62, 21
    R4_S_ADD_CO_CI_U32   23, 63, R_IMM(0)
    R4_S_LOAD_B32        %1, 22, 0
    R4_S_MUL_I32         20, 58, R_IMM(3)
    R4_S_LSHL_B32        20, 20, R_IMM(5)
    R4_S_ADD_CO_U32      26, %4, 20
    R4_S_ADD_CO_CI_U32   27, ((%4) + 1), R_IMM(0)
    R4_GLOBAL_LOAD_U16   %2, 2,  26, 0
    R4_GLOBAL_LOAD_U8    %3, 3,  26, 0
%endmacro

%macro HV_DECODE_ROW_META 3
    R4_S_AND_B32         20, 58, R_IMM(1)
    R4_S_LSHL_B32        20, 20, R_IMM(4)
    R4_S_LSHR_B32        24, %1, 20
    R4_S_AND_B32         24, 24, 67
    R4_S_AND_B32         25, 24, R_IMM(15)
    R4_S_LSHL_B32        25, 25, R_IMM(9)
    R4_S_LSHR_B32        26, 24, R_IMM(4)
    R4_S_LSHR_B32        27, 26, R_IMM(8)
    R4_S_LSHL_B32        27, 27, R_IMM(4)
    R4_S_AND_B32         28, 26, R_IMM(15)
    R4_S_LSHL_B32        28, 28, R_IMM(1)
    R4_S_LSHR_B32        29, 26, R_IMM(4)
    R4_S_AND_B32         29, 29, R_IMM(15)
    R4_V_ADD_NC_U32_E32  14, 27, 7
    R4_DS_LOAD_U16       15, 14, 8192
    R4_V_MOV_B32_E32     14, 28
    R4_DS_LOAD_U16       16, 14, 8448
    FD_MID_MASK_SALU     29, 29, 64, 65, 66, 30
    R4_V_BFE_I32         17, 29, R_VSRC(4), R_IMM(1)
    R4_S_WAIT_DSCNT      0
    R4_V_XOR_B32_E32     15, R_VSRC(15), 16
    R4_V_XOR_B32_E32     15, R_VSRC(15), 17
    R4_V_LSHRREV_B32_E32 15, R_VSRC(6),  15
    R4_V_AND_B32_E32     15, R_IMM(15),  15
    FD_DECODE4_F32_BOOK  20, %2, %3, 15, 25
%endmacro

.rot_g_loop:
    ; Load x_rot(g) -> v36..v39 + row0 (s69, v11, v12) + row1 (s70, v32, v33)
    R4_S_LSHL_B32        20, 58, R_IMM(9)
    R4_S_ADD_CO_U32      22, 12, 20
    R4_S_ADD_CO_CI_U32   23, 13, R_IMM(0)
    R4_GLOBAL_LOAD_B128  36, 8,  22, 0              ; x_rot(g)

    R4_S_MOV_B32         60, 56
    R4_S_MOV_B32         61, 57
    HV_ISSUE_ROW         69, 11, 12, 60             ; row 0 -> s69, v11, v12
    FD_S_ADD64_U32       60, 50
    HV_ISSUE_ROW         70, 32, 33, 60             ; row 1 -> s70, v32, v33

    ; Row 0: wait for x_rot + row 0 (row 1 stays in flight!), prefetch row 2 while BOOK loads
    R4_S_WAIT_LOADCNT    2
    R4_S_WAIT_KMCNT      0
    HV_DECODE_ROW_META   69, 11, 12
    FD_S_ADD64_U32       60, 50
    HV_ISSUE_ROW         69, 11, 12, 60             ; row 2 -> s69, v11, v12
    R4_S_WAIT_DSCNT      0
    R4_V_FMAC_F32_E32    44, R_VSRC(20), 36
    R4_V_FMAC_F32_E32    44, R_VSRC(21), 37
    R4_V_FMAC_F32_E32    44, R_VSRC(22), 38
    R4_V_FMAC_F32_E32    44, R_VSRC(23), 39

    ; Row 1: wait for row 1 (row 2 stays in flight!), prefetch row 3 while BOOK loads
    R4_S_WAIT_LOADCNT    2
    R4_S_WAIT_KMCNT      0
    HV_DECODE_ROW_META   70, 32, 33
    FD_S_ADD64_U32       60, 50
    HV_ISSUE_ROW         70, 32, 33, 60             ; row 3 -> s70, v32, v33
    R4_S_WAIT_DSCNT      0
    R4_V_FMAC_F32_E32    45, R_VSRC(20), 36
    R4_V_FMAC_F32_E32    45, R_VSRC(21), 37
    R4_V_FMAC_F32_E32    45, R_VSRC(22), 38
    R4_V_FMAC_F32_E32    45, R_VSRC(23), 39

    ; Row 2: wait for row 2 (row 3 stays in flight!)
    R4_S_WAIT_LOADCNT    2
    R4_S_WAIT_KMCNT      0
    HV_DECODE_ROW_META   69, 11, 12
    R4_S_WAIT_DSCNT      0
    R4_V_FMAC_F32_E32    46, R_VSRC(20), 36
    R4_V_FMAC_F32_E32    46, R_VSRC(21), 37
    R4_V_FMAC_F32_E32    46, R_VSRC(22), 38
    R4_V_FMAC_F32_E32    46, R_VSRC(23), 39

    ; Row 3: wait for row 3
    R4_S_WAIT_LOADCNT    0
    R4_S_WAIT_KMCNT      0
    HV_DECODE_ROW_META   70, 32, 33
    R4_S_WAIT_DSCNT      0
    R4_V_FMAC_F32_E32    47, R_VSRC(20), 36
    R4_V_FMAC_F32_E32    47, R_VSRC(21), 37
    R4_V_FMAC_F32_E32    47, R_VSRC(22), 38
    R4_V_FMAC_F32_E32    47, R_VSRC(23), 39

    R4_S_ADD_CO_U32      58, 58, R_IMM(1)
    R4_S_CMP_LT_U32      58, 49
    R4_S_CBRANCH_SCC1    .rot_g_loop

.hv_epilogue:

    ; ========================================================================
    ; Epilogue: reduce 4 rows, scale by sc[row0..row0+3], find wave max -> LDS -> WG max
    ; ========================================================================
    R4_S_LSHL_B32        20, 53, R_IMM(2)
    FD_S_ADD64_U32       10, 20
    R4_S_LOAD_B128       60, 10, 0                  ; s60..s63 = sc[row0..row0+3]

%assign _r 0
%rep 4
    R4_WAVE32_SUM_F32    (44 + _r), 28
%assign _r (_r + 1)
%endrep
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32_LIT     25, 0xFF800000             ; -inf
    R4_V_MOV_B32_E32     30, 25                     ; v30 = best_val
    R4_V_MOV_B32_E32     31, R_IMM(0)               ; v31 = best_idx

%assign _r 0
%rep 4
    R4_V_MUL_F32_E32     (44 + _r), (60 + _r), (44 + _r)
    R4_S_ADD_CO_U32      26, 52, R_IMM(_r)          ; row = row0 + _r
    R4_S_CMP_LT_U32      26, 18
    R4_S_CBRANCH_SCC0    .skip_m_%[_r]
    R4_V_CMP_GT_F32_E32  R_VSRC(44 + _r), 30
    R4_V_CNDMASK_B32_E32 30, R_VSRC(30), (44 + _r)
    R4_V_MOV_B32_E32     29, 26
    R4_V_CNDMASK_B32_E32 31, R_VSRC(31), 29
.skip_m_%[_r]:
%assign _r (_r + 1)
%endrep

    ; Lane 0 of each wave writes (v30, v31) to LDS_WMAX[wave]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 20, S_VCC_LO
    R4_S_LSHL_B32        21, 48, R_IMM(2)
    R4_S_MOV_B32_LIT     22, LDS_WMAX
    R4_S_ADD_CO_U32      21, 21, 22
    R4_V_MOV_B32_E32     28, 21
    R4_DS_STORE_B32      28, 30, 0
    R4_DS_STORE_B32      28, 31, 32
    R4_S_MOV_B32         S_EXEC_LO, 20
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Wave 0 lanes 0..7 reduce across 8 waves
    R4_S_CMP_EQ_U32      48, R_IMM(0)
    R4_S_CBRANCH_SCC0    .exit

    R4_V_CMP_GT_U32_E32  R_IMM(8), 1
    R4_V_MOV_B32_E32     30, 25                     ; -inf for lanes >= 8
    R4_V_MOV_B32_E32     31, R_NEG(1)
    R4_S_AND_SAVEEXEC_B32 20, S_VCC_LO
    R4_V_LSHLREV_B32_E32 28, R_IMM(2), 1
    R4_S_MOV_B32_LIT     22, LDS_WMAX
    R4_V_ADD_NC_U32_E32  28, 22, 28
    R4_DS_LOAD_B32       30, 28, 0
    R4_DS_LOAD_B32       31, 28, 32
    R4_S_MOV_B32         S_EXEC_LO, 20
    R4_S_WAIT_DSCNT      0

%macro HV_DPP_MAX 1
    R4_V_MOV_B32_DPP     34, 30, %1
    R4_V_MOV_B32_DPP     35, 31, %1
    HV_V_CMP_EQ_F32_E32  R_VSRC(34), 30
    R4_S_MOV_B32         24, S_VCC_LO
    R4_V_CMP_LT_U32_E32  R_VSRC(35), 31
    R4_S_AND_B32         24, 24, S_VCC_LO
    R4_V_CMP_GT_F32_E32  R_VSRC(34), 30
    R4_S_OR_B32          S_VCC_LO, S_VCC_LO, 24
    R4_V_CNDMASK_B32_E32 30, R_VSRC(30), 34
    R4_V_CNDMASK_B32_E32 31, R_VSRC(31), 35
%endmacro

    HV_DPP_MAX           0x00B1
    HV_DPP_MAX           0x004E
    HV_DPP_MAX           0x0164

    ; Lane 0 writes out_max_val[tgid], out_max_idx[tgid]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 20, S_VCC_LO
    R4_S_LSHL_B32        21, 2, R_IMM(2)
    FD_S_ADD64_U32       4,  21
    FD_S_ADD64_U32       6,  21
    R4_V_MOV_B32_E32     28, R_IMM(0)
    R4_GLOBAL_STORE_B32  28, 30, 4, 0
    R4_GLOBAL_STORE_B32  28, 31, 6, 0
    R4_S_MOV_B32         S_EXEC_LO, 20

.exit:
    R4_S_ENDPGM
