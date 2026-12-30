; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; serving/fast_dense/k_fast6_g1_gemv.asm - RDNA4 (gfx1201)
; FAST6-G1 (FAST6-V2-G1-EBCH12-C2K) Decode GEMV (B = 1..8, arbitrary N >= 1,
; K % 128 == 0, split_k = 2^split_k_shift, optional k_offset_g, crelu2, acc)
;
; 256 threads (8 Wave32s) = 8 rows/WG (flags bit3=0) or 16 rows/WG (flags bit3=1).
; Fast path (flags & 2 = X_ALREADY_ROTATED):
;   - ZERO s_barrier inside the K-group loop (waves run 100% independently).
;   - 2-row/wave mode (flags & 8, B in {1, 4}, split_k=1): shares x_rot in
;     registers across 2 rows per wave (2x fewer WGs, 2x less LDS table load,
;     2x less x_rot traffic, 4-8 global loads continuously in flight).
;   - 1-row/wave mode (flags & 8 == 0): 2-stage software-pipelined B==1 and B==4.
;   - Scalar c_mid parity mask + 24-VALU v_lshl_or_b32 book address decode.
; Fallback path ((flags & 2) == 0):
;   - Cooperatively rotates x[0..B-1] into LDS_X_ROT per K=128 group.
;
; Kernarg (80B):
;   +0x00: u64 y_f32            (f32[split_k, B, N], tok stride y_tok_stride)
;   +0x08: u64 w_i32            (i32[N, k_words])
;   +0x10: u64 sc_f32           (f32[N])
;   +0x18: u64 x_f32            (f32[B, K], stride x_tok_stride)
;   +0x20: u64 tables           (FastDenseTables 6656B GPU VA)
;   +0x28: u32 N                (arbitrary >= 1)
;   +0x2C: u32 K                (multiple of 128, <= 32768)
;   +0x30: u32 k_words          (words_for_k(K))
;   +0x34: u32 B                (1..8)
;   +0x38: u32 split_k_shift    (0..4 -> split_k = 1, 2, 4, 8, 16)
;   +0x3C: u32 k_offset_g       (k_base / 128, for TP2 row-parallel K-sharding)
;   +0x40: u32 y_tok_stride     (bytes, e.g. N * 4)
;   +0x44: u32 y_split_stride   (bytes, e.g. B * N * 4)
;   +0x48: u32 x_tok_stride     (bytes, e.g. K * 4)
;   +0x4C: u32 flags            (bit 0: FUSE_CRELU2; bit 1: X_ALREADY_ROTATED;
;                                bit 2: ACCUMULATE_Y when split_k == 1;
;                                bit 3: ROWS_PER_WAVE_2 [16 rows/WG, B in {1,4}, sk=1])
;
; Launch: block_x = 256, lds_bytes = 12800,
;         grid_x = (((N+7)/8) << sk_shift)*256  [bit3=0] or ((N+15)/16)*256 [bit3=1]
; VGPRs: 56 (v0..v55)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "fast_dense_tables.inc"
%include "fast_dense_isa.inc"

RDNA4_KERNEL_DESC 256, 80, 12800, 56, 0, 0x80
times (256 - 64) db 0

; LDS layout (12,800 B):
;   +0x0000 (0):    BOOK_G1C_F32[2048]  (8192 B)
;   +0x2000 (8192): G1_HIGH_U16[128]    (256 B)
;   +0x2100 (8448): G1_LOW_U16[16]      (32 B)
;   +0x2200 (8704): X_ROT_F32[8][128]   (4096 B, fallback unrotated path only)
%define LDS_X_ROT           8704

%macro GEMV_UNPACK_META_LDS 1
    R4_S_AND_B32         25, %1, R_IMM(15)
    R4_S_LSHL_B32        25, 25, R_IMM(9)           ; s25 = book_base_bytes
    R4_S_LSHR_B32        26, %1, R_IMM(4)           ; s26 = code12
    R4_S_LSHR_B32        27, 26, R_IMM(8)
    R4_S_LSHL_B32        27, 27, R_IMM(4)           ; s27 = c_hi * 16
    R4_S_AND_B32         28, 26, R_IMM(15)
    R4_S_LSHL_B32        28, 28, R_IMM(1)           ; s28 = c_lo * 2
    R4_S_LSHR_B32        29, 26, R_IMM(4)
    R4_S_AND_B32         29, 29, R_IMM(15)          ; s29 = c_mid

    R4_V_ADD_NC_U32_E32  14, 27, 7
    R4_DS_LOAD_U16       15, 14, 8192
    R4_V_MOV_B32_E32     14, 28
    R4_DS_LOAD_U16       16, 14, 8448

    FD_MID_MASK_SALU     29, 29, 58, 59, 60, 30
    R4_V_BFE_I32         17, 29, R_VSRC(4), R_IMM(1)
%endmacro

%macro GEMV_EXTRACT_META16 2
    R4_S_AND_B32         20, %2, R_IMM(1)
    R4_S_LSHL_B32        20, 20, R_IMM(4)
    R4_S_LSHR_B32        %1, %1, 20
    R4_S_AND_B32         %1, %1, 61                 ; s61 = 0xFFFF
%endmacro

; Prefetch (meta -> %1, q16 -> %2, l8 -> %3) for group %4 using w_base=%5, meta_base=%6
%macro GEMV_PREFETCH_W_PTR 6
    R4_S_LSHL_B32        20, %4, R_IMM(1)
    R4_S_AND_B32         21, 20, R_NEG(4)
    R4_S_ADD_CO_U32      22, %6, 21
    R4_S_ADD_CO_CI_U32   23, ((%6) + 1), R_IMM(0)
    R4_S_LOAD_B32        %1, 22, 0
    R4_S_MUL_I32         20, %4, R_IMM(3)
    R4_S_LSHL_B32        20, 20, R_IMM(5)
    R4_S_ADD_CO_U32      26, %5, 20
    R4_S_ADD_CO_CI_U32   27, ((%5) + 1), R_IMM(0)
    R4_GLOBAL_LOAD_U16   %2, 2,  26, 0
    R4_GLOBAL_LOAD_U8    %3, 3,  26, 0
%endmacro

%macro GEMV_PREFETCH_W 4
    GEMV_PREFETCH_W_PTR  %1, %2, %3, %4, 6, 8
%endmacro

    R4_S_MOV_B32         2,  S_TTMP9                ; s2 = tgid
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=y, s[6:7]=w, s[8:9]=sc, s[10:11]=x
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=tables, s14=N, s15=K, s16=k_words, s17=B, s18=sk_shift, s19=k_off_g
    R4_S_LOAD_B128       40, 0, 64                  ; s40=y_tok_st, s41=y_spl_st, s42=x_tok_st, s43=flags
    R4_S_WAIT_KMCNT      0

    ; Decompose tgid: split_id = tgid & ((1<<sk_shift)-1), row_blk = tgid >> sk_shift
    R4_S_MOV_B32         20, R_IMM(1)
    R4_S_LSHL_B32        21, 20, 18                 ; s21 = split_k
    R4_S_SUB_CO_U32      20, 21, R_IMM(1)
    R4_S_AND_B32         44, 2,  20                 ; s44 = split_id
    R4_S_LSHR_B32        45, 2,  18                 ; s45 = row_blk

    ; Compute g_start, g_end across G = K / 128
    R4_S_LSHR_B32        46, 15, R_IMM(7)           ; s46 = G = K / 128
    R4_S_ADD_CO_U32      20, 46, 21
    R4_S_SUB_CO_U32      20, 20, R_IMM(1)
    R4_S_LSHR_B32        20, 20, 18                 ; g_per_split
    R4_S_MUL_I32         47, 44, 20                 ; s47 = g_start
    R4_S_ADD_CO_U32      48, 47, 20
    FD_S_MIN_U32         48, 48, 46                 ; s48 = g_end

    ; Populate LDS tables (all 256 threads participate)
    FD_LOAD_G1_TABLES_F32_LDS 12

    ; Wave & lane geometry
    R4_V_AND_B32_E32     1,  R_IMM(31), 0           ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2,  R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 49, 2                    ; s49 = wave (0..7)

    ; Precompute lane offsets
    R4_V_LSHLREV_B32_E32 2,  R_IMM(1),  1           ; v2 = lane * 2 (q16 off)
    R4_V_ADD_NC_U32_E32  3,  R_IMM(64), 1           ; v3 = 64 + lane (l8 off)
    R4_V_LSHRREV_B32_E32 4,  R_IMM(2),  1           ; v4 = sub16 (0..7)
    R4_V_AND_B32_E32     6,  R_IMM(3),  1
    R4_V_LSHLREV_B32_E32 6,  R_IMM(2),  6           ; v6 = (lane & 3) * 4
    R4_V_LSHLREV_B32_E32 7,  R_IMM(1),  4           ; v7 = sub16 * 2
    R4_V_LSHLREV_B32_E32 8,  R_IMM(4),  1           ; v8 = lane * 16 (f32x4 off in group)
    R4_V_LSHRREV_B32_E32 9,  R_IMM(3),  1
    R4_V_LSHLREV_B32_E32 9,  R_IMM(2),  9           ; v9 = (lane >> 3) * 4
    R4_V_AND_B32_E32     10, R_IMM(7),  1
    R4_V_LSHLREV_B32_E32 10, R_IMM(2),  10          ; v10 = (lane & 7) * 4
    R4_V_XOR_B32_E32     42, R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 42, R_IMM(2),  42          ; v42 = (lane ^ 16) * 4

    ; Scalar parity & meta constants
    R4_S_MOV_B32_LIT     54, FD_HAD_SCALE_F32
    R4_S_MOV_B32_LIT     55, 0x80000000
    R4_S_MOV_B32_LIT     58, 0x66CCAA00
    R4_S_MOV_B32_LIT     59, 0x963C5AF0
    R4_S_MOV_B32_LIT     60, 0x000000FF
    R4_S_MOV_B32_LIT     61, 0x0000FFFF

    ; Zero accumulators v48..v55
%assign _b 0
%rep 8
    R4_V_MOV_B32_E32     (48 + _b), R_IMM(0)
%assign _b (_b + 1)
%endrep

    ; Dispatch to 2-rows-per-wave mode if flags & 8 (ROWS_PER_WAVE_2)
    R4_S_BITCMP1_B32     43, R_IMM(3)
    R4_S_CBRANCH_SCC1    .r2_setup

; ============================================================================
; 1-ROW-PER-WAVE SETUP (8 rows/WG)
; ============================================================================
    R4_S_LSHL_B32        50, 45, R_IMM(3)
    R4_S_ADD_CO_U32      50, 50, 49                 ; s50 = n
    R4_S_CMP_LT_U32      50, 14
    R4_S_MOV_B32         51, R_IMM(0)
    R4_S_CBRANCH_SCC0    .row_oob
    R4_S_MOV_B32         51, R_IMM(1)
.row_oob:
    R4_S_MOV_B32         52, 50
    R4_S_CMP_EQ_U32      51, R_IMM(1)
    R4_S_CBRANCH_SCC1    .nsafe_ok
    R4_S_MOV_B32         52, R_IMM(0)
.nsafe_ok:
    R4_S_LSHL_B32        20, 52, R_IMM(2)
    FD_S_ADD64_U32       8,  20
    R4_S_LOAD_B32        53, 8,  0                  ; s53 = sc[n]

    R4_S_LSHL_B32        20, 16, R_IMM(2)
    R4_S_MUL_HI_U32      21, 52, 20
    R4_S_MUL_I32         20, 52, 20
    R4_S_ADD_CO_U32      6,  6,  20
    R4_S_ADD_CO_CI_U32   7,  7,  21

    R4_S_MUL_I32         20, 46, R_IMM(3)
    R4_S_LSHL_B32        20, 20, R_IMM(5)
    R4_S_ADD_CO_U32      8,  6,  20
    R4_S_ADD_CO_CI_U32   9,  7,  R_IMM(0)

    R4_S_MOV_B32_LIT     20, FD_TBL_SM64_OFF
    FD_S_ADD64_U32       12, 20

    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32         56, 47                     ; s56 = g
    R4_S_CMP_LT_U32      56, 48
    R4_S_CBRANCH_SCC0    .k_done

    R4_S_BITCMP1_B32     43, R_IMM(1)
    R4_S_CBRANCH_SCC0    .unrot_setup

    R4_S_CMP_EQ_U32      51, R_IMM(1)
    R4_S_CBRANCH_SCC0    .exit

    R4_S_CMP_EQ_U32      17, R_IMM(1)
    R4_S_CBRANCH_SCC1    .rot_b1_start
    R4_S_CMP_EQ_U32      17, R_IMM(4)
    R4_S_CBRANCH_SCC1    .rot_b4_start
    R4_S_BRANCH          .rot_gen_start

; ============================================================================
; 2-ROWS-PER-WAVE FAST PATH (16 rows/WG, X_ALREADY_ROTATED, sk=1, B in {1, 4})
;   s50 = n0, s66 = (n0+1 < N), s53 = sc[n0], s68 = sc[n1]
;   s[6:7]=w_row0, s[8:9]=meta0, s[62:63]=w_row1, s[64:65]=meta1
;   v48..v51 = row0 accs, v52..v55 = row1 accs
; ============================================================================
.r2_setup:
    R4_S_LSHL_B32        50, 45, R_IMM(4)           ; row_blk * 16
    R4_S_LSHL_B32        20, 49, R_IMM(1)           ; wave * 2
    R4_S_ADD_CO_U32      50, 50, 20                 ; s50 = n0
    R4_S_CMP_LT_U32      50, 14
    R4_S_CBRANCH_SCC0    .exit                      ; OOB wave exits immediately (0 barriers!)

    R4_S_ADD_CO_U32      67, 50, R_IMM(1)           ; n1 = n0 + 1
    R4_S_CMP_LT_U32      67, 14
    R4_S_MOV_B32         66, R_IMM(0)
    R4_S_CBRANCH_SCC0    .r2_n1_oob
    R4_S_MOV_B32         66, R_IMM(1)
    R4_S_BRANCH          .r2_n1_ok
.r2_n1_oob:
    R4_S_MOV_B32         67, 50                     ; safe n1 = n0
.r2_n1_ok:
    ; Load sc[n0] -> s53, sc[n1] -> s68
    R4_S_LSHL_B32        20, 50, R_IMM(2)
    R4_S_ADD_CO_U32      22, 8,  20
    R4_S_ADD_CO_CI_U32   23, 9,  R_IMM(0)
    R4_S_LOAD_B32        53, 22, 0                  ; s53 = sc[n0]
    R4_S_LSHL_B32        20, 67, R_IMM(2)
    R4_S_ADD_CO_U32      22, 8,  20
    R4_S_ADD_CO_CI_U32   23, 9,  R_IMM(0)
    R4_S_LOAD_B32        68, 22, 0                  ; s68 = sc[n1]

    ; Compute w_row0 -> s[6:7], w_row1 -> s[62:63]
    R4_S_LSHL_B32        20, 16, R_IMM(2)           ; row_bytes = k_words * 4
    R4_S_MUL_HI_U32      21, 67, 20
    R4_S_MUL_I32         22, 67, 20
    R4_S_ADD_CO_U32      62, 6,  22
    R4_S_ADD_CO_CI_U32   63, 7,  21                 ; s[62:63] = w_row1

    R4_S_MUL_HI_U32      21, 50, 20
    R4_S_MUL_I32         22, 50, 20
    R4_S_ADD_CO_U32      6,  6,  22
    R4_S_ADD_CO_CI_U32   7,  7,  21                 ; s[6:7] = w_row0

    ; meta0 -> s[8:9], meta1 -> s[64:65]
    R4_S_MUL_I32         20, 46, R_IMM(3)
    R4_S_LSHL_B32        20, 20, R_IMM(5)           ; G * 96
    R4_S_ADD_CO_U32      8,  6,  20
    R4_S_ADD_CO_CI_U32   9,  7,  R_IMM(0)
    R4_S_ADD_CO_U32      64, 62, 20
    R4_S_ADD_CO_CI_U32   65, 63, R_IMM(0)

    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32         56, 47                     ; s56 = g
    R4_S_CMP_LT_U32      56, 48
    R4_S_CBRANCH_SCC0    .r2_done

    ; Prefetch row0(g_start) -> (s24, v11, v12) and row1(g_start) -> (s35, v32, v33)
    GEMV_PREFETCH_W_PTR  24, 11, 12, 56, 6,  8
    GEMV_PREFETCH_W_PTR  35, 32, 33, 56, 62, 64

    R4_S_CMP_EQ_U32      17, R_IMM(4)
    R4_S_CBRANCH_SCC1    .r2_b4_lp

; Helper macro: unpack meta16 for row0 (s24 -> s25 book0, v15 hi, v16 lo, v17 mid)
; and row1 (s35 -> s36 book1, v19 hi, v34 lo, v35 mid) with ONE merged s_wait_dscnt 0!
%macro R2_UNPACK_BOTH_META 1
    GEMV_EXTRACT_META16  24, %1
    R4_S_AND_B32         25, 24, R_IMM(15)
    R4_S_LSHL_B32        25, 25, R_IMM(9)           ; s25 = book0_bytes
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
    FD_MID_MASK_SALU     29, 29, 58, 59, 60, 30
    R4_V_BFE_I32         17, 29, R_VSRC(4), R_IMM(1)

    GEMV_EXTRACT_META16  35, %1
    R4_S_AND_B32         36, 35, R_IMM(15)
    R4_S_LSHL_B32        36, 36, R_IMM(9)           ; s36 = book1_bytes
    R4_S_LSHR_B32        26, 35, R_IMM(4)
    R4_S_LSHR_B32        27, 26, R_IMM(8)
    R4_S_LSHL_B32        27, 27, R_IMM(4)
    R4_S_AND_B32         28, 26, R_IMM(15)
    R4_S_LSHL_B32        28, 28, R_IMM(1)
    R4_S_LSHR_B32        29, 26, R_IMM(4)
    R4_S_AND_B32         29, 29, R_IMM(15)
    R4_V_ADD_NC_U32_E32  14, 27, 7
    R4_DS_LOAD_U16       19, 14, 8192
    R4_V_MOV_B32_E32     14, 28
    R4_DS_LOAD_U16       34, 14, 8448
    FD_MID_MASK_SALU     29, 29, 58, 59, 60, 30
    R4_V_BFE_I32         35, 29, R_VSRC(4), R_IMM(1)

    R4_S_WAIT_DSCNT      0
    R4_V_XOR_B32_E32     15, R_VSRC(15), 16
    R4_V_XOR_B32_E32     15, R_VSRC(15), 17
    R4_V_LSHRREV_B32_E32 15, R_VSRC(6),  15
    R4_V_AND_B32_E32     15, R_IMM(15),  15
    R4_V_XOR_B32_E32     19, R_VSRC(19), 34
    R4_V_XOR_B32_E32     19, R_VSRC(19), 35
    R4_V_LSHRREV_B32_E32 19, R_VSRC(6),  19
    R4_V_AND_B32_E32     19, R_IMM(15),  19

    FD_DECODE4_F32_BOOK  20, 11, 12, 15, 25         ; w0 -> v20..v23
    FD_DECODE4_F32_BOOK  28, 32, 33, 19, 36         ; w1 -> v28..v31
%endmacro

; --- 2-Row/Wave B == 1 Interleaved Pipelined Loop ---
.r2_b1_lp:
    ; Issue x_rot(g) -> v24..v27 (loads in flight: [r0_q, r0_l, r1_q, r1_l, x])
    R4_S_LSHL_B32        20, 56, R_IMM(9)
    R4_S_ADD_CO_U32      22, 10, 20
    R4_S_ADD_CO_CI_U32   23, 11, R_IMM(0)
    R4_GLOBAL_LOAD_B128  24, 8,  22, 0

    R4_S_WAIT_LOADCNT    1                          ; r0 + r1 weights ready (x in flight!)
    R4_S_WAIT_KMCNT      0
    R2_UNPACK_BOTH_META  56

    R4_S_ADD_CO_U32      57, 56, R_IMM(1)
    R4_S_CMP_LT_U32      57, 48
    R4_S_CBRANCH_SCC0    .r2_b1_last
    ; Prefetch BOTH row0(g+1) and row1(g+1) while all 8 BOOK LDS loads are in flight!
    GEMV_PREFETCH_W_PTR  24, 11, 12, 57, 6,  8
    GEMV_PREFETCH_W_PTR  35, 32, 33, 57, 62, 64
    R4_S_WAIT_DSCNT      4                          ; w0 ready (w1 still returning!)
    R4_S_WAIT_LOADCNT    4                          ; x ready (r0', r1' in flight!)
    R4_V_FMAC_F32_E32    48, R_VSRC(20), 24
    R4_V_FMAC_F32_E32    48, R_VSRC(21), 25
    R4_V_FMAC_F32_E32    48, R_VSRC(22), 26
    R4_V_FMAC_F32_E32    48, R_VSRC(23), 27
    R4_S_WAIT_DSCNT      0                          ; w1 ready
    R4_V_FMAC_F32_E32    52, R_VSRC(28), 24
    R4_V_FMAC_F32_E32    52, R_VSRC(29), 25
    R4_V_FMAC_F32_E32    52, R_VSRC(30), 26
    R4_V_FMAC_F32_E32    52, R_VSRC(31), 27

    R4_S_MOV_B32         56, 57
    R4_S_BRANCH          .r2_b1_lp

.r2_b1_last:
    R4_S_WAIT_DSCNT      4
    R4_S_WAIT_LOADCNT    0
    R4_V_FMAC_F32_E32    48, R_VSRC(20), 24
    R4_V_FMAC_F32_E32    48, R_VSRC(21), 25
    R4_V_FMAC_F32_E32    48, R_VSRC(22), 26
    R4_V_FMAC_F32_E32    48, R_VSRC(23), 27
    R4_S_WAIT_DSCNT      0
    R4_V_FMAC_F32_E32    52, R_VSRC(28), 24
    R4_V_FMAC_F32_E32    52, R_VSRC(29), 25
    R4_V_FMAC_F32_E32    52, R_VSRC(30), 26
    R4_V_FMAC_F32_E32    52, R_VSRC(31), 27
    R4_S_BRANCH          .r2_done

; --- 2-Row/Wave B == 4 Interleaved Pipelined Loop ---
.r2_b4_lp:
    ; Issue x0..x3 -> v24..v27, v36..v39, v40..v43, v44..v47 (8 loads in flight!)
    R4_S_LSHL_B32        20, 56, R_IMM(9)
    R4_S_ADD_CO_U32      22, 10, 20
    R4_S_ADD_CO_CI_U32   23, 11, R_IMM(0)
    R4_GLOBAL_LOAD_B128  24, 8,  22, 0              ; x0
    FD_S_ADD64_U32       22, 42
    R4_GLOBAL_LOAD_B128  36, 8,  22, 0              ; x1
    FD_S_ADD64_U32       22, 42
    R4_GLOBAL_LOAD_B128  40, 8,  22, 0              ; x2
    FD_S_ADD64_U32       22, 42
    R4_GLOBAL_LOAD_B128  44, 8,  22, 0              ; x3

    R4_S_WAIT_LOADCNT    4                          ; r0 + r1 weights ready (x0..x3 in flight!)
    R4_S_WAIT_KMCNT      0
    R2_UNPACK_BOTH_META  56

    R4_S_ADD_CO_U32      57, 56, R_IMM(1)
    R4_S_CMP_LT_U32      57, 48
    R4_S_CBRANCH_SCC0    .r2_b4_last

    ; Prefetch BOTH row0(g+1) and row1(g+1) while all 8 BOOK LDS loads are in flight!
    GEMV_PREFETCH_W_PTR  24, 11, 12, 57, 6,  8
    GEMV_PREFETCH_W_PTR  35, 32, 33, 57, 62, 64
    R4_S_WAIT_DSCNT      4                          ; w0 ready
    R4_S_WAIT_LOADCNT    7                          ; x0 ready
    R4_V_FMAC_F32_E32    48, R_VSRC(20), 24
    R4_V_FMAC_F32_E32    48, R_VSRC(21), 25
    R4_V_FMAC_F32_E32    48, R_VSRC(22), 26
    R4_V_FMAC_F32_E32    48, R_VSRC(23), 27
    R4_S_WAIT_LOADCNT    6                          ; x1 ready
    R4_V_FMAC_F32_E32    49, R_VSRC(20), 36
    R4_V_FMAC_F32_E32    49, R_VSRC(21), 37
    R4_V_FMAC_F32_E32    49, R_VSRC(22), 38
    R4_V_FMAC_F32_E32    49, R_VSRC(23), 39
    R4_S_WAIT_LOADCNT    5                          ; x2 ready
    R4_V_FMAC_F32_E32    50, R_VSRC(20), 40
    R4_V_FMAC_F32_E32    50, R_VSRC(21), 41
    R4_V_FMAC_F32_E32    50, R_VSRC(22), 42
    R4_V_FMAC_F32_E32    50, R_VSRC(23), 43
    R4_S_WAIT_LOADCNT    4                          ; x3 ready (r0', r1' in flight!)
    R4_V_FMAC_F32_E32    51, R_VSRC(20), 44
    R4_V_FMAC_F32_E32    51, R_VSRC(21), 45
    R4_V_FMAC_F32_E32    51, R_VSRC(22), 46
    R4_V_FMAC_F32_E32    51, R_VSRC(23), 47

    R4_S_WAIT_DSCNT      0                          ; w1 ready
    R4_V_FMAC_F32_E32    52, R_VSRC(28), 24
    R4_V_FMAC_F32_E32    52, R_VSRC(29), 25
    R4_V_FMAC_F32_E32    52, R_VSRC(30), 26
    R4_V_FMAC_F32_E32    52, R_VSRC(31), 27
    R4_V_FMAC_F32_E32    53, R_VSRC(28), 36
    R4_V_FMAC_F32_E32    53, R_VSRC(29), 37
    R4_V_FMAC_F32_E32    53, R_VSRC(30), 38
    R4_V_FMAC_F32_E32    53, R_VSRC(31), 39
    R4_V_FMAC_F32_E32    54, R_VSRC(28), 40
    R4_V_FMAC_F32_E32    54, R_VSRC(29), 41
    R4_V_FMAC_F32_E32    54, R_VSRC(30), 42
    R4_V_FMAC_F32_E32    54, R_VSRC(31), 43
    R4_V_FMAC_F32_E32    55, R_VSRC(28), 44
    R4_V_FMAC_F32_E32    55, R_VSRC(29), 45
    R4_V_FMAC_F32_E32    55, R_VSRC(30), 46
    R4_V_FMAC_F32_E32    55, R_VSRC(31), 47

    R4_S_MOV_B32         56, 57
    R4_S_BRANCH          .r2_b4_lp

.r2_b4_last:
    R4_S_WAIT_DSCNT      4
    R4_S_WAIT_LOADCNT    3
    R4_V_FMAC_F32_E32    48, R_VSRC(20), 24
    R4_V_FMAC_F32_E32    48, R_VSRC(21), 25
    R4_V_FMAC_F32_E32    48, R_VSRC(22), 26
    R4_V_FMAC_F32_E32    48, R_VSRC(23), 27
    R4_S_WAIT_LOADCNT    2
    R4_V_FMAC_F32_E32    49, R_VSRC(20), 36
    R4_V_FMAC_F32_E32    49, R_VSRC(21), 37
    R4_V_FMAC_F32_E32    49, R_VSRC(22), 38
    R4_V_FMAC_F32_E32    49, R_VSRC(23), 39
    R4_S_WAIT_LOADCNT    1
    R4_V_FMAC_F32_E32    50, R_VSRC(20), 40
    R4_V_FMAC_F32_E32    50, R_VSRC(21), 41
    R4_V_FMAC_F32_E32    50, R_VSRC(22), 42
    R4_V_FMAC_F32_E32    50, R_VSRC(23), 43
    R4_S_WAIT_LOADCNT    0
    R4_V_FMAC_F32_E32    51, R_VSRC(20), 44
    R4_V_FMAC_F32_E32    51, R_VSRC(21), 45
    R4_V_FMAC_F32_E32    51, R_VSRC(22), 46
    R4_V_FMAC_F32_E32    51, R_VSRC(23), 47
    R4_S_WAIT_DSCNT      0
    R4_V_FMAC_F32_E32    52, R_VSRC(28), 24
    R4_V_FMAC_F32_E32    52, R_VSRC(29), 25
    R4_V_FMAC_F32_E32    52, R_VSRC(30), 26
    R4_V_FMAC_F32_E32    52, R_VSRC(31), 27
    R4_V_FMAC_F32_E32    53, R_VSRC(28), 36
    R4_V_FMAC_F32_E32    53, R_VSRC(29), 37
    R4_V_FMAC_F32_E32    53, R_VSRC(30), 38
    R4_V_FMAC_F32_E32    53, R_VSRC(31), 39
    R4_V_FMAC_F32_E32    54, R_VSRC(28), 40
    R4_V_FMAC_F32_E32    54, R_VSRC(29), 41
    R4_V_FMAC_F32_E32    54, R_VSRC(30), 42
    R4_V_FMAC_F32_E32    54, R_VSRC(31), 43
    R4_V_FMAC_F32_E32    55, R_VSRC(28), 44
    R4_V_FMAC_F32_E32    55, R_VSRC(29), 45
    R4_V_FMAC_F32_E32    55, R_VSRC(30), 46
    R4_V_FMAC_F32_E32    55, R_VSRC(31), 47

; --- 2-Row/Wave Epilogue ---
.r2_done:
    R4_S_LSHL_B32        21, 50, R_IMM(2)           ; n0 * 4
    FD_S_ADD64_U32       4,  21                     ; y + n0 * 4
    R4_S_MOV_B32_LIT     30, 0xBE38AA3B
    R4_S_MOV_B32_LIT     31, 0x41800000
    R4_S_MOV_B32_LIT     32, 0x3D800000
    R4_S_MOV_B32_LIT     33, 0x00007FFF
    R4_S_MOV_B32_LIT     34, 0xFFFF0000
    R4_V_MOV_B32_E32     19, R_IMM(0)

%assign _b 0
%rep 4
%if _b > 0
    R4_S_CMP_LT_U32      R_IMM(_b), 17
    R4_S_CBRANCH_SCC0    .exit
%endif
    ; Row 0
    R4_WAVE32_SUM_F32    (48 + _b), 28
    R4_V_MUL_F32_E32     (48 + _b), 53, (48 + _b)
    R4_S_BITCMP1_B32     43, R_IMM(2)
    R4_S_CBRANCH_SCC0    .r2_noacc0_%[_b]
    R4_S_LOAD_B32        26, 4, 0
    R4_S_WAIT_KMCNT      0
    R4_V_ADD_F32_E32     (48 + _b), 26, (48 + _b)
.r2_noacc0_%[_b]:
    R4_S_BITCMP1_B32     43, R_IMM(0)
    R4_S_CBRANCH_SCC0    .r2_nocr0_%[_b]
    FD_CLAMPED_RELU2_F32 (48 + _b), 28, 29, 30, 31, 32, 33, 34
.r2_nocr0_%[_b]:
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_GLOBAL_STORE_B32  19, (48 + _b), 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 25

    ; Row 1 (if n0 + 1 < N)
    R4_S_CMP_EQ_U32      66, R_IMM(1)
    R4_S_CBRANCH_SCC0    .r2_skip1_%[_b]
    R4_WAVE32_SUM_F32    (52 + _b), 28
    R4_V_MUL_F32_E32     (52 + _b), 68, (52 + _b)
    R4_S_BITCMP1_B32     43, R_IMM(2)
    R4_S_CBRANCH_SCC0    .r2_noacc1_%[_b]
    R4_S_LOAD_B32        26, 4, 4
    R4_S_WAIT_KMCNT      0
    R4_V_ADD_F32_E32     (52 + _b), 26, (52 + _b)
.r2_noacc1_%[_b]:
    R4_S_BITCMP1_B32     43, R_IMM(0)
    R4_S_CBRANCH_SCC0    .r2_nocr1_%[_b]
    FD_CLAMPED_RELU2_F32 (52 + _b), 28, 29, 30, 31, 32, 33, 34
.r2_nocr1_%[_b]:
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_GLOBAL_STORE_B32  19, (52 + _b), 4, 4
    R4_S_MOV_B32         S_EXEC_LO, 25
.r2_skip1_%[_b]:
    FD_S_ADD64_U32       4,  40
%assign _b (_b + 1)
%endrep
    R4_S_BRANCH          .exit

; ============================================================================
; 1-ROW/WAVE FAST PATH 1: X_ALREADY_ROTATED, B == 1 (Zero barriers, 2-stage)
; ============================================================================
.rot_b1_start:
    GEMV_PREFETCH_W      24, 11, 12, 56
    R4_S_LSHL_B32        20, 56, R_IMM(9)
    R4_S_ADD_CO_U32      22, 10, 20
    R4_S_ADD_CO_CI_U32   23, 11, R_IMM(0)
    R4_GLOBAL_LOAD_B128  24, 8,  22, 0

    R4_S_ADD_CO_U32      57, 56, R_IMM(1)
    R4_S_CMP_LT_U32      57, 48
    R4_S_CBRANCH_SCC0    .b1_tail_a

    GEMV_PREFETCH_W      35, 31, 32, 57
    R4_S_LSHL_B32        20, 57, R_IMM(9)
    R4_S_ADD_CO_U32      22, 10, 20
    R4_S_ADD_CO_CI_U32   23, 11, R_IMM(0)
    R4_GLOBAL_LOAD_B128  36, 8,  22, 0

.b1_pipe_lp:
    R4_S_WAIT_LOADCNT    3
    R4_S_WAIT_KMCNT      0
    GEMV_EXTRACT_META16  24, 56
    GEMV_UNPACK_META_LDS 24
    R4_S_WAIT_DSCNT      0
    R4_V_XOR_B32_E32     15, R_VSRC(15), 16
    R4_V_XOR_B32_E32     15, R_VSRC(15), 17
    R4_V_LSHRREV_B32_E32 15, R_VSRC(6),  15
    R4_V_AND_B32_E32     15, R_IMM(15),  15
    FD_DECODE4_F32_BOOK  20, 11, 12, 15, 25

    R4_S_ADD_CO_U32      56, 56, R_IMM(2)
    R4_S_CMP_LT_U32      56, 48
    R4_S_CBRANCH_SCC0    .b1_a_nopf
    GEMV_PREFETCH_W      24, 11, 12, 56
    R4_S_WAIT_DSCNT      0
    R4_V_FMAC_F32_E32    48, R_VSRC(20), 24
    R4_V_FMAC_F32_E32    48, R_VSRC(21), 25
    R4_V_FMAC_F32_E32    48, R_VSRC(22), 26
    R4_V_FMAC_F32_E32    48, R_VSRC(23), 27
    R4_S_LSHL_B32        20, 56, R_IMM(9)
    R4_S_ADD_CO_U32      22, 10, 20
    R4_S_ADD_CO_CI_U32   23, 11, R_IMM(0)
    R4_GLOBAL_LOAD_B128  24, 8,  22, 0

    R4_S_WAIT_LOADCNT    3
    R4_S_WAIT_KMCNT      0
    GEMV_EXTRACT_META16  35, 57
    GEMV_UNPACK_META_LDS 35
    R4_S_WAIT_DSCNT      0
    R4_V_XOR_B32_E32     15, R_VSRC(15), 16
    R4_V_XOR_B32_E32     15, R_VSRC(15), 17
    R4_V_LSHRREV_B32_E32 15, R_VSRC(6),  15
    R4_V_AND_B32_E32     15, R_IMM(15),  15
    FD_DECODE4_F32_BOOK  20, 31, 32, 15, 25

    R4_S_ADD_CO_U32      57, 57, R_IMM(2)
    R4_S_CMP_LT_U32      57, 48
    R4_S_CBRANCH_SCC0    .b1_b_nopf
    GEMV_PREFETCH_W      35, 31, 32, 57
    R4_S_WAIT_DSCNT      0
    R4_V_FMAC_F32_E32    48, R_VSRC(20), 36
    R4_V_FMAC_F32_E32    48, R_VSRC(21), 37
    R4_V_FMAC_F32_E32    48, R_VSRC(22), 38
    R4_V_FMAC_F32_E32    48, R_VSRC(23), 39
    R4_S_LSHL_B32        20, 57, R_IMM(9)
    R4_S_ADD_CO_U32      22, 10, 20
    R4_S_ADD_CO_CI_U32   23, 11, R_IMM(0)
    R4_GLOBAL_LOAD_B128  36, 8,  22, 0
    R4_S_BRANCH          .b1_pipe_lp

.b1_a_nopf:
    R4_S_WAIT_DSCNT      0
    R4_V_FMAC_F32_E32    48, R_VSRC(20), 24
    R4_V_FMAC_F32_E32    48, R_VSRC(21), 25
    R4_V_FMAC_F32_E32    48, R_VSRC(22), 26
    R4_V_FMAC_F32_E32    48, R_VSRC(23), 27
    R4_S_WAIT_LOADCNT    0
    R4_S_WAIT_KMCNT      0
    GEMV_EXTRACT_META16  35, 57
    GEMV_UNPACK_META_LDS 35
    R4_S_WAIT_DSCNT      0
    R4_V_XOR_B32_E32     15, R_VSRC(15), 16
    R4_V_XOR_B32_E32     15, R_VSRC(15), 17
    R4_V_LSHRREV_B32_E32 15, R_VSRC(6),  15
    R4_V_AND_B32_E32     15, R_IMM(15),  15
    FD_DECODE4_F32_BOOK  20, 31, 32, 15, 25
    R4_S_WAIT_DSCNT      0
    R4_V_FMAC_F32_E32    48, R_VSRC(20), 36
    R4_V_FMAC_F32_E32    48, R_VSRC(21), 37
    R4_V_FMAC_F32_E32    48, R_VSRC(22), 38
    R4_V_FMAC_F32_E32    48, R_VSRC(23), 39
    R4_S_BRANCH          .k_done

.b1_b_nopf:
    R4_S_WAIT_DSCNT      0
    R4_V_FMAC_F32_E32    48, R_VSRC(20), 36
    R4_V_FMAC_F32_E32    48, R_VSRC(21), 37
    R4_V_FMAC_F32_E32    48, R_VSRC(22), 38
    R4_V_FMAC_F32_E32    48, R_VSRC(23), 39
.b1_tail_a:
    R4_S_WAIT_LOADCNT    0
    R4_S_WAIT_KMCNT      0
    GEMV_EXTRACT_META16  24, 56
    GEMV_UNPACK_META_LDS 24
    R4_S_WAIT_DSCNT      0
    R4_V_XOR_B32_E32     15, R_VSRC(15), 16
    R4_V_XOR_B32_E32     15, R_VSRC(15), 17
    R4_V_LSHRREV_B32_E32 15, R_VSRC(6),  15
    R4_V_AND_B32_E32     15, R_IMM(15),  15
    FD_DECODE4_F32_BOOK  20, 11, 12, 15, 25
    R4_S_WAIT_DSCNT      0
    R4_V_FMAC_F32_E32    48, R_VSRC(20), 24
    R4_V_FMAC_F32_E32    48, R_VSRC(21), 25
    R4_V_FMAC_F32_E32    48, R_VSRC(22), 26
    R4_V_FMAC_F32_E32    48, R_VSRC(23), 27
    R4_S_BRANCH          .k_done

; ============================================================================
; 1-ROW/WAVE FAST PATH 2: X_ALREADY_ROTATED, B == 4
; ============================================================================
.rot_b4_start:
    GEMV_PREFETCH_W      24, 11, 12, 56
.b4_lp:
    R4_S_WAIT_LOADCNT    0
    R4_S_WAIT_KMCNT      0
    GEMV_EXTRACT_META16  24, 56
    GEMV_UNPACK_META_LDS 24
    R4_S_WAIT_DSCNT      0
    R4_V_XOR_B32_E32     15, R_VSRC(15), 16
    R4_V_XOR_B32_E32     15, R_VSRC(15), 17
    R4_V_LSHRREV_B32_E32 15, R_VSRC(6),  15
    R4_V_AND_B32_E32     15, R_IMM(15),  15
    FD_DECODE4_F32_BOOK  20, 11, 12, 15, 25

    R4_S_LSHL_B32        20, 56, R_IMM(9)
    R4_S_ADD_CO_U32      22, 10, 20
    R4_S_ADD_CO_CI_U32   23, 11, R_IMM(0)
    R4_GLOBAL_LOAD_B128  24, 8,  22, 0
    FD_S_ADD64_U32       22, 42
    R4_GLOBAL_LOAD_B128  36, 8,  22, 0

    R4_S_ADD_CO_U32      57, 56, R_IMM(1)
    R4_S_CMP_LT_U32      57, 48
    R4_S_CBRANCH_SCC0    .b4_nopf
    FD_S_ADD64_U32       22, 42
    R4_GLOBAL_LOAD_B128  31, 8,  22, 0
    FD_S_ADD64_U32       22, 42
    R4_GLOBAL_LOAD_B128  44, 8,  22, 0
    GEMV_PREFETCH_W      24, 11, 12, 57

    R4_S_WAIT_DSCNT      0
    R4_S_WAIT_LOADCNT    5
    R4_V_FMAC_F32_E32    48, R_VSRC(20), 24
    R4_V_FMAC_F32_E32    48, R_VSRC(21), 25
    R4_V_FMAC_F32_E32    48, R_VSRC(22), 26
    R4_V_FMAC_F32_E32    48, R_VSRC(23), 27
    R4_S_WAIT_LOADCNT    4
    R4_V_FMAC_F32_E32    49, R_VSRC(20), 36
    R4_V_FMAC_F32_E32    49, R_VSRC(21), 37
    R4_V_FMAC_F32_E32    49, R_VSRC(22), 38
    R4_V_FMAC_F32_E32    49, R_VSRC(23), 39
    R4_S_WAIT_LOADCNT    3
    R4_V_FMAC_F32_E32    50, R_VSRC(20), 31
    R4_V_FMAC_F32_E32    50, R_VSRC(21), 32
    R4_V_FMAC_F32_E32    50, R_VSRC(22), 33
    R4_V_FMAC_F32_E32    50, R_VSRC(23), 34
    R4_S_WAIT_LOADCNT    2
    R4_V_FMAC_F32_E32    51, R_VSRC(20), 44
    R4_V_FMAC_F32_E32    51, R_VSRC(21), 45
    R4_V_FMAC_F32_E32    51, R_VSRC(22), 46
    R4_V_FMAC_F32_E32    51, R_VSRC(23), 47

    R4_S_MOV_B32         56, 57
    R4_S_BRANCH          .b4_lp

.b4_nopf:
    FD_S_ADD64_U32       22, 42
    R4_GLOBAL_LOAD_B128  31, 8,  22, 0
    FD_S_ADD64_U32       22, 42
    R4_GLOBAL_LOAD_B128  44, 8,  22, 0
    R4_S_WAIT_DSCNT      0
    R4_S_WAIT_LOADCNT    3
    R4_V_FMAC_F32_E32    48, R_VSRC(20), 24
    R4_V_FMAC_F32_E32    48, R_VSRC(21), 25
    R4_V_FMAC_F32_E32    48, R_VSRC(22), 26
    R4_V_FMAC_F32_E32    48, R_VSRC(23), 27
    R4_S_WAIT_LOADCNT    2
    R4_V_FMAC_F32_E32    49, R_VSRC(20), 36
    R4_V_FMAC_F32_E32    49, R_VSRC(21), 37
    R4_V_FMAC_F32_E32    49, R_VSRC(22), 38
    R4_V_FMAC_F32_E32    49, R_VSRC(23), 39
    R4_S_WAIT_LOADCNT    1
    R4_V_FMAC_F32_E32    50, R_VSRC(20), 31
    R4_V_FMAC_F32_E32    50, R_VSRC(21), 32
    R4_V_FMAC_F32_E32    50, R_VSRC(22), 33
    R4_V_FMAC_F32_E32    50, R_VSRC(23), 34
    R4_S_WAIT_LOADCNT    0
    R4_V_FMAC_F32_E32    51, R_VSRC(20), 44
    R4_V_FMAC_F32_E32    51, R_VSRC(21), 45
    R4_V_FMAC_F32_E32    51, R_VSRC(22), 46
    R4_V_FMAC_F32_E32    51, R_VSRC(23), 47
    R4_S_BRANCH          .k_done

; ============================================================================
; 1-ROW/WAVE FAST PATH 3: X_ALREADY_ROTATED, generic B = 2,3,5..8
; ============================================================================
.rot_gen_start:
.rot_gen_lp:
    GEMV_PREFETCH_W      24, 11, 12, 56
    R4_S_WAIT_KMCNT      0
    GEMV_EXTRACT_META16  24, 56
    GEMV_UNPACK_META_LDS 24
    R4_S_WAIT_LOADCNT_DSCNT 0
    R4_V_XOR_B32_E32     15, R_VSRC(15), 16
    R4_V_XOR_B32_E32     15, R_VSRC(15), 17
    R4_V_LSHRREV_B32_E32 15, R_VSRC(6),  15
    R4_V_AND_B32_E32     15, R_IMM(15),  15
    FD_DECODE4_F32_BOOK  20, 11, 12, 15, 25

    R4_S_LSHL_B32        20, 56, R_IMM(9)
    R4_S_ADD_CO_U32      22, 10, 20
    R4_S_ADD_CO_CI_U32   23, 11, R_IMM(0)
    R4_S_WAIT_DSCNT      0
%assign _b 0
%rep 8
%if _b > 0
    R4_S_CMP_LT_U32      R_IMM(_b), 17
    R4_S_CBRANCH_SCC0    .rot_gen_dot_done
    FD_S_ADD64_U32       22, 42
%endif
    R4_GLOBAL_LOAD_B128  24, 8,  22, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_FMAC_F32_E32    (48 + _b), R_VSRC(20), 24
    R4_V_FMAC_F32_E32    (48 + _b), R_VSRC(21), 25
    R4_V_FMAC_F32_E32    (48 + _b), R_VSRC(22), 26
    R4_V_FMAC_F32_E32    (48 + _b), R_VSRC(23), 27
%assign _b (_b + 1)
%endrep
.rot_gen_dot_done:
    R4_S_ADD_CO_U32      56, 56, R_IMM(1)
    R4_S_CMP_LT_U32      56, 48
    R4_S_CBRANCH_SCC1    .rot_gen_lp
    R4_S_BRANCH          .k_done

; ============================================================================
; FALLBACK PATH: Unrotated x (flags & 2 == 0)
; ============================================================================
.unrot_setup:
    R4_S_LSHL_B32        20, 49, R_IMM(9)
    R4_S_MOV_B32_LIT     21, LDS_X_ROT
    R4_S_ADD_CO_U32      20, 20, 21
    R4_V_ADD_NC_U32_E32  43, 20, 8
    R4_V_ADD_NC_U32_E32  44, 21, 8

.g_loop:
    R4_S_CMP_LT_U32      49, 17
    R4_S_CBRANCH_SCC0    .skip_x_load

    R4_S_MUL_I32         20, 49, 42
    R4_S_LSHL_B32        21, 56, R_IMM(9)
    R4_S_ADD_CO_U32      20, 20, 21
    R4_S_ADD_CO_U32      22, 10, 20
    R4_S_ADD_CO_CI_U32   23, 11, R_IMM(0)
    R4_GLOBAL_LOAD_B128  24, 8,  22, 0

    R4_S_ADD_CO_U32      20, 56, 19
    R4_S_LSHL_B32        20, 20, R_IMM(4)
    R4_S_ADD_CO_U32      22, 12, 20
    R4_S_ADD_CO_CI_U32   23, 13, R_IMM(0)
    R4_GLOBAL_LOAD_B32   13, 9,  22, 0
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHRREV_B32_E32 13, R_VSRC(10), 13
    FD_APPLY_SIGN4_V24_27 13, 14, 55
    FD_FWHT128_V24_27_NORM 42, 54
    R4_DS_STORE_B128     43, 24, 0
.skip_x_load:

    GEMV_PREFETCH_W      24, 11, 12, 56
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_S_WAIT_KMCNT      0
    GEMV_EXTRACT_META16  24, 56
    GEMV_UNPACK_META_LDS 24
    R4_S_WAIT_LOADCNT_DSCNT 0

    R4_V_XOR_B32_E32     15, R_VSRC(15), 16
    R4_V_XOR_B32_E32     15, R_VSRC(15), 17
    R4_V_LSHRREV_B32_E32 15, R_VSRC(6),  15
    R4_V_AND_B32_E32     15, R_IMM(15),  15
    FD_DECODE4_F32_BOOK  20, 11, 12, 15, 25

%assign _b 0
%rep 8
%if _b > 0
    R4_S_CMP_LT_U32      R_IMM(_b), 17
    R4_S_CBRANCH_SCC0    .dot_done
%endif
    R4_DS_LOAD_B128      24, 44, (_b * 512)
    R4_S_WAIT_DSCNT      0
    R4_V_FMAC_F32_E32    (48 + _b), R_VSRC(20), 24
    R4_V_FMAC_F32_E32    (48 + _b), R_VSRC(21), 25
    R4_V_FMAC_F32_E32    (48 + _b), R_VSRC(22), 26
    R4_V_FMAC_F32_E32    (48 + _b), R_VSRC(23), 27
%assign _b (_b + 1)
%endrep
.dot_done:
    R4_S_BARRIER

    R4_S_ADD_CO_U32      56, 56, R_IMM(1)
    R4_S_CMP_LT_U32      56, 48
    R4_S_CBRANCH_SCC1    .g_loop

; ============================================================================
; 1-Row/Wave Epilogue
; ============================================================================
.k_done:
    R4_S_CMP_EQ_U32      51, R_IMM(1)
    R4_S_CBRANCH_SCC0    .exit

    R4_S_MUL_I32         20, 44, 41
    R4_S_LSHL_B32        21, 50, R_IMM(2)
    R4_S_ADD_CO_U32      20, 20, 21
    FD_S_ADD64_U32       4,  20

    R4_S_MOV_B32_LIT     30, 0xBE38AA3B
    R4_S_MOV_B32_LIT     31, 0x41800000
    R4_S_MOV_B32_LIT     32, 0x3D800000
    R4_S_MOV_B32_LIT     33, 0x00007FFF
    R4_S_MOV_B32_LIT     34, 0xFFFF0000
    R4_V_MOV_B32_E32     19, R_IMM(0)

%assign _b 0
%rep 8
%if _b > 0
    R4_S_CMP_LT_U32      R_IMM(_b), 17
    R4_S_CBRANCH_SCC0    .exit
%endif
    R4_WAVE32_SUM_F32    (48 + _b), 28
    R4_V_MUL_F32_E32     (48 + _b), 53, (48 + _b)
    R4_S_BITCMP1_B32     43, R_IMM(2)
    R4_S_CBRANCH_SCC0    .no_acc_%[_b]
    R4_S_LOAD_B32        26, 4, 0
    R4_S_WAIT_KMCNT      0
    R4_V_ADD_F32_E32     (48 + _b), 26, (48 + _b)
.no_acc_%[_b]:
    R4_S_BITCMP1_B32     43, R_IMM(0)
    R4_S_CBRANCH_SCC0    .no_crelu_%[_b]
    FD_CLAMPED_RELU2_F32 (48 + _b), 28, 29, 30, 31, 32, 33, 34
.no_crelu_%[_b]:
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_GLOBAL_STORE_B32  19, (48 + _b), 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 25
    FD_S_ADD64_U32       4,  40
%assign _b (_b + 1)
%endrep

.exit:
    R4_S_ENDPGM
