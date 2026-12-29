; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; serving/fast_dense/k_fast6_g1_gemv.asm - RDNA4 (gfx1201)
; FAST6-G1 (FAST6-V2-G1-EBCH12-C2K) Decode GEMV (B = 1..8, arbitrary N >= 1,
; K % 128 == 0, split_k = 2^split_k_shift, optional k_offset_g & fused crelu2)
;
; 256 threads (8 Wave32s) = 8 output rows per WG.
; All 8 waves cooperatively rotate x[0..B-1] for each K=128 group into LDS
; (4096 B), then each wave decodes its own row's 128 weights (64B q16 + 32B l8
; coalesced global loads + 8 KiB BOOK_G1C_F32 LDS lookup) and dots against
; x_rot[0..B-1] in FP32.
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
;   +0x4C: u32 flags            (bit 0: FUSE_CRELU2; bit 1: X_ALREADY_ROTATED)
;
; Launch: block_x = 256, grid_x = (((N + 7) / 8) << split_k_shift) * 256, lds_bytes = 12800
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
;   +0x2200 (8704): X_ROT_F32[8][128]   (4096 B, token b at 8704 + b * 512)
%define LDS_X_ROT           8704

    R4_S_MOV_B32         2,  S_TTMP9                ; s2 = tgid
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=y, s[6:7]=w, s[8:9]=sc, s[10:11]=x
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=tables, s14=N, s15=K, s16=k_words, s17=B, s18=sk_shift, s19=k_off_g
    R4_S_LOAD_B128       40, 0, 64                  ; s40=y_tok_st, s41=y_spl_st, s42=x_tok_st, s43=flags
    R4_S_WAIT_KMCNT      0

    ; Decompose tgid: split_id = tgid & ((1<<sk_shift)-1), row_blk = tgid >> sk_shift
    R4_S_MOV_B32         20, R_IMM(1)
    R4_S_LSHL_B32        21, 20, 18                 ; s21 = split_k
    R4_S_SUB_CO_U32      20, 21, R_IMM(1)           ; split_mask
    R4_S_AND_B32         44, 2,  20                 ; s44 = split_id
    R4_S_LSHR_B32        45, 2,  18                 ; s45 = row_blk

    ; Compute g_start, g_end for this split_id across G = K / 128
    R4_S_LSHR_B32        46, 15, R_IMM(7)           ; s46 = G = K / 128
    ; g_per_split = (G + split_k - 1) >> sk_shift
    R4_S_ADD_CO_U32      20, 46, 21
    R4_S_SUB_CO_U32      20, 20, R_IMM(1)
    R4_S_LSHR_B32        20, 20, 18                 ; g_per_split
    R4_S_MUL_I32         47, 44, 20                 ; s47 = g_start
    R4_S_ADD_CO_U32      48, 47, 20                 ; g_end_raw
    FD_S_MIN_U32         48, 48, 46                 ; s48 = g_end = min(g_end_raw, G)

    ; Populate LDS tables (all 256 threads participate before any wave skips)
    FD_LOAD_G1_TABLES_F32_LDS 12

    ; Wave & lane geometry
    R4_V_AND_B32_E32     1,  R_IMM(31), 0           ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2,  R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 49, 2                    ; s49 = wave (0..7)

    ; Output row n = row_blk * 8 + wave -> s50; s51 = (n < N)
    R4_S_LSHL_B32        50, 45, R_IMM(3)
    R4_S_ADD_CO_U32      50, 50, 49                 ; s50 = n
    R4_S_CMP_LT_U32      50, 14
    R4_S_MOV_B32         51, R_IMM(0)
    R4_S_CBRANCH_SCC0    .row_oob
    R4_S_MOV_B32         51, R_IMM(1)
.row_oob:

    ; Clamp n_safe = (n < N) ? n : 0 -> s52 (so weight/scale pointers are always valid)
    R4_S_MOV_B32         52, 50
    R4_S_CMP_EQ_U32      51, R_IMM(1)
    R4_S_CBRANCH_SCC1    .nsafe_ok
    R4_S_MOV_B32         52, R_IMM(0)
.nsafe_ok:

    ; Load row scale sc[n_safe] -> s53
    R4_S_LSHL_B32        20, 52, R_IMM(2)
    FD_S_ADD64_U32       8,  20
    R4_S_LOAD_B32        53, 8,  0                  ; s53 = sc[n]

    ; Advance w_i32 (s[6:7]) += (u64)n_safe * (k_words * 4)
    R4_S_LSHL_B32        20, 16, R_IMM(2)
    R4_S_MUL_HI_U32      21, 52, 20
    R4_S_MUL_I32         20, 52, 20
    R4_S_ADD_CO_U32      6,  6,  20
    R4_S_ADD_CO_CI_U32   7,  7,  21

    ; meta_base (s[8:9]) = w_row + G * 96
    R4_S_MUL_I32         20, 46, R_IMM(3)
    R4_S_LSHL_B32        20, 20, R_IMM(5)
    R4_S_ADD_CO_U32      8,  6,  20
    R4_S_ADD_CO_CI_U32   9,  7,  R_IMM(0)

    ; sm64_base (s[12:13]) += FD_TBL_SM64_OFF
    R4_S_MOV_B32_LIT     20, FD_TBL_SM64_OFF
    FD_S_ADD64_U32       12, 20

    ; Precompute lane offsets
    R4_V_LSHLREV_B32_E32 2,  R_IMM(1),  1           ; v2 = lane * 2 (q16 off)
    R4_V_ADD_NC_U32_E32  3,  R_IMM(64), 1           ; v3 = 64 + lane (l8 off)
    R4_V_LSHRREV_B32_E32 4,  R_IMM(2),  1           ; v4 = sub16 (0..7)
    R4_V_OR_B32_E32      5,  R_IMM(8),  4           ; v5 = 8 | sub16
    R4_V_AND_B32_E32     6,  R_IMM(3),  1
    R4_V_LSHLREV_B32_E32 6,  R_IMM(2),  6           ; v6 = (lane & 3) * 4
    R4_V_LSHLREV_B32_E32 7,  R_IMM(1),  4           ; v7 = sub16 * 2
    R4_V_LSHLREV_B32_E32 8,  R_IMM(4),  1           ; v8 = lane * 16 (f32x4 off in group)
    R4_V_LSHRREV_B32_E32 9,  R_IMM(3),  1
    R4_V_LSHLREV_B32_E32 9,  R_IMM(2),  9           ; v9 = (lane >> 3) * 4 (sm64 word off)
    R4_V_AND_B32_E32     10, R_IMM(7),  1
    R4_V_LSHLREV_B32_E32 10, R_IMM(2),  10          ; v10 = (lane & 7) * 4 (sm64 bit shift)
    R4_V_XOR_B32_E32     42, R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 42, R_IMM(2),  42          ; v42 = (lane ^ 16) * 4
    ; v43 = LDS_X_ROT + wave * 512 + lane * 16 (for cooperative x_rot store by wave == tok)
    R4_S_LSHL_B32        20, 49, R_IMM(9)
    R4_S_MOV_B32_LIT     21, LDS_X_ROT
    R4_S_ADD_CO_U32      20, 20, 21
    R4_V_ADD_NC_U32_E32  43, 20, 8
    ; v44 = LDS_X_ROT + lane * 16 (for reading x_rot[b] at offset b * 512)
    R4_V_ADD_NC_U32_E32  44, 21, 8

    R4_S_MOV_B32_LIT     54, FD_HAD_SCALE_F32
    R4_S_MOV_B32_LIT     55, 0x80000000

    ; Zero accumulators v48..v55 (8 tokens)
%assign _b 0
%rep 8
    R4_V_MOV_B32_E32     (48 + _b), R_IMM(0)
%assign _b (_b + 1)
%endrep

    ; Wait for sc[n] load
    R4_S_WAIT_KMCNT      0

    ; Check empty split (g_start >= g_end)
    R4_S_MOV_B32         56, 47                     ; s56 = g
    R4_S_CMP_LT_U32      56, 48
    R4_S_CBRANCH_SCC0    .k_done

; ============================================================================
; Main K-Group Loop (g = g_start .. g_end - 1)
; ============================================================================
.g_loop:
    ; Phase 1: Wave w < B loads x[w, g*128..+127], rotates (unless X_ALREADY_ROTATED), stores to LDS_X_ROT[w]
    R4_S_CMP_LT_U32      49, 17                     ; wave < B ?
    R4_S_CBRANCH_SCC0    .skip_x_load

    R4_S_MUL_I32         20, 49, 42                 ; wave * x_tok_stride
    R4_S_LSHL_B32        21, 56, R_IMM(9)           ; g * 512
    R4_S_ADD_CO_U32      20, 20, 21
    R4_S_ADD_CO_U32      22, 10, 20
    R4_S_ADD_CO_CI_U32   23, 11, R_IMM(0)
    R4_GLOBAL_LOAD_B128  24, 8,  22, 0

    R4_S_BITCMP1_B32     43, R_IMM(1)               ; X_ALREADY_ROTATED?
    R4_S_CBRANCH_SCC1    .x_wait_store

    R4_S_ADD_CO_U32      20, 56, 19                 ; g + k_offset_g
    R4_S_LSHL_B32        20, 20, R_IMM(4)           ; * 16 bytes
    R4_S_ADD_CO_U32      22, 12, 20
    R4_S_ADD_CO_CI_U32   23, 13, R_IMM(0)
    R4_GLOBAL_LOAD_B32   13, 9,  22, 0
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHRREV_B32_E32 13, R_VSRC(10), 13
    FD_APPLY_SIGN4_V24_27 13, 14, 55
    FD_FWHT128_V24_27_NORM 42, 54
    R4_S_BRANCH          .x_store_lds

.x_wait_store:
    R4_S_WAIT_LOADCNT    0
.x_store_lds:
    R4_DS_STORE_B128     43, 24, 0
.skip_x_load:

    ; Phase 2: In parallel with x_rot LDS store, each wave loads its own row's meta_u16, q16, l8
    R4_S_LSHL_B32        20, 56, R_IMM(1)
    R4_S_AND_B32         21, 20, R_NEG(4)
    R4_S_ADD_CO_U32      22, 8,  21
    R4_S_ADD_CO_CI_U32   23, 9,  R_IMM(0)
    R4_S_LOAD_B32        24, 22, 0                  ; meta word

    R4_S_MUL_I32         20, 56, R_IMM(3)
    R4_S_LSHL_B32        20, 20, R_IMM(5)
    R4_S_ADD_CO_U32      26, 6,  20
    R4_S_ADD_CO_CI_U32   27, 7,  R_IMM(0)
    R4_GLOBAL_LOAD_U16   11, 2,  26, 0              ; v11 = q16
    R4_GLOBAL_LOAD_U8    12, 3,  26, 0              ; v12 = l8

    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER                                    ; x_rot[0..B-1] ready in LDS

    R4_S_WAIT_KMCNT      0
    R4_S_AND_B32         20, 56, R_IMM(1)
    R4_S_LSHL_B32        20, 20, R_IMM(4)
    R4_S_LSHR_B32        24, 24, 20
    R4_S_MOV_B32_LIT     20, 0xFFFF
    R4_S_AND_B32         24, 24, 20                 ; s24 = meta_u16

    R4_S_AND_B32         25, 24, R_IMM(15)
    R4_S_LSHL_B32        25, 25, R_IMM(9)           ; s25 = book_base_bytes
    R4_S_LSHR_B32        26, 24, R_IMM(4)           ; s26 = code12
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

    R4_V_AND_B32_E32     17, 29, 5
    R4_V_LSHRREV_B32_E32 18, R_IMM(2), 17
    R4_V_XOR_B32_E32     17, R_VSRC(18), 17
    R4_V_LSHRREV_B32_E32 18, R_IMM(1), 17
    R4_V_XOR_B32_E32     17, R_VSRC(18), 17
    R4_V_AND_B32_E32     17, R_IMM(1), 17
    R4_V_SUB_NC_U32_E32  17, R_IMM(0), 17

    R4_S_WAIT_LOADCNT_DSCNT 0

    R4_V_XOR_B32_E32     15, R_VSRC(15), 16
    R4_V_XOR_B32_E32     15, R_VSRC(15), 17
    R4_V_LSHRREV_B32_E32 15, R_VSRC(6), 15
    R4_V_AND_B32_E32     15, R_IMM(15), 15          ; v15 = pm4

    ; Decode 4 f32 weights -> v20..v23
    R4_V_AND_B32_E32     16, R_IMM(1),  15
    R4_V_LSHLREV_B32_E32 16, R_IMM(8),  16
    R4_V_AND_B32_E32     17, R_IMM(3),  12
    R4_V_LSHLREV_B32_E32 17, R_IMM(6),  17
    R4_V_AND_B32_E32     18, R_IMM(15), 11
    R4_V_LSHLREV_B32_E32 18, R_IMM(2),  18
    R4_V_OR_B32_E32      16, R_VSRC(16), 17
    R4_V_OR_B32_E32      16, R_VSRC(16), 18
    R4_V_OR_B32_E32      16, 25, 16
    R4_DS_LOAD_B32       20, 16, 0

    R4_V_AND_B32_E32     16, R_IMM(2),  15
    R4_V_LSHLREV_B32_E32 16, R_IMM(7),  16
    R4_V_AND_B32_E32     17, R_IMM(12), 12
    R4_V_LSHLREV_B32_E32 17, R_IMM(4),  17
    R4_V_BFE_U32         18, R_VSRC(11), R_IMM(4), R_IMM(4)
    R4_V_LSHLREV_B32_E32 18, R_IMM(2),  18
    R4_V_OR_B32_E32      16, R_VSRC(16), 17
    R4_V_OR_B32_E32      16, R_VSRC(16), 18
    R4_V_OR_B32_E32      16, 25, 16
    R4_DS_LOAD_B32       21, 16, 0

    R4_V_AND_B32_E32     16, R_IMM(4),  15
    R4_V_LSHLREV_B32_E32 16, R_IMM(6),  16
    R4_V_AND_B32_E32     17, R_IMM(48), 12
    R4_V_LSHLREV_B32_E32 17, R_IMM(2),  17
    R4_V_BFE_U32         18, R_VSRC(11), R_IMM(8), R_IMM(4)
    R4_V_LSHLREV_B32_E32 18, R_IMM(2),  18
    R4_V_OR_B32_E32      16, R_VSRC(16), 17
    R4_V_OR_B32_E32      16, R_VSRC(16), 18
    R4_V_OR_B32_E32      16, 25, 16
    R4_DS_LOAD_B32       22, 16, 0

    R4_V_AND_B32_E32     16, R_IMM(8),  15
    R4_V_LSHLREV_B32_E32 16, R_IMM(5),  16
    R4_V_BFE_U32         17, R_VSRC(12), R_IMM(6), R_IMM(2)
    R4_V_LSHLREV_B32_E32 17, R_IMM(6),  17
    R4_V_BFE_U32         18, R_VSRC(11), R_IMM(12), R_IMM(4)
    R4_V_LSHLREV_B32_E32 18, R_IMM(2),  18
    R4_V_OR_B32_E32      16, R_VSRC(16), 17
    R4_V_OR_B32_E32      16, R_VSRC(16), 18
    R4_V_OR_B32_E32      16, 25, 16
    R4_DS_LOAD_B32       23, 16, 0

    ; Dot against x_rot[b] for b = 0..B-1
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
    R4_S_BARRIER                                    ; ensure all waves finished reading X_ROT before next g

    R4_S_ADD_CO_U32      56, 56, R_IMM(1)
    R4_S_CMP_LT_U32      56, 48
    R4_S_CBRANCH_SCC1    .g_loop

; ============================================================================
; Epilogue: Wave32 reduction, multiply by sc[n], optional crelu2, store y
; ============================================================================
.k_done:
    R4_S_CMP_EQ_U32      51, R_IMM(1)               ; n < N ?
    R4_S_CBRANCH_SCC0    .exit

    ; Output base for (split_id, b=0, n): y + split_id * y_split_stride + n * 4
    R4_S_MUL_I32         20, 44, 41
    R4_S_LSHL_B32        21, 50, R_IMM(2)
    R4_S_ADD_CO_U32      20, 20, 21
    FD_S_ADD64_U32       4,  20

    ; Prepare crelu2 constants if (flags & 1) and split_k == 1
    R4_S_MOV_B32_LIT     30, 0xBE38AA3B             ; -log2(e)/8
    R4_S_MOV_B32_LIT     31, 0x41800000             ; 16.0f
    R4_S_MOV_B32_LIT     32, 0x3D800000             ; 0.0625f
    R4_S_MOV_B32_LIT     33, 0x00007FFF
    R4_S_MOV_B32_LIT     34, 0xFFFF0000
    R4_V_MOV_B32_E32     19, R_IMM(0)               ; v19 = 0 offset for lane 0 store

%assign _b 0
%rep 8
%if _b > 0
    R4_S_CMP_LT_U32      R_IMM(_b), 17
    R4_S_CBRANCH_SCC0    .exit
%endif
    R4_WAVE32_SUM_F32    (48 + _b), 28
    R4_V_MUL_F32_E32     (48 + _b), 53, (48 + _b)   ; * sc[n]
    R4_S_BITCMP1_B32     43, R_IMM(0)               ; FUSE_CRELU2?
    R4_S_CBRANCH_SCC0    .no_crelu_%[_b]
    FD_CLAMPED_RELU2_F32 (48 + _b), 28, 29, 30, 31, 32, 33, 34
.no_crelu_%[_b]:
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1                ; lane 0 only
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_GLOBAL_STORE_B32  19, (48 + _b), 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 25
    FD_S_ADD64_U32       4,  40                     ; += y_tok_stride
%assign _b (_b + 1)
%endrep

.exit:
    R4_S_ENDPGM
