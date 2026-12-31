; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; serving/fast_dense/k_fast6_g1_dequant_rows.asm - RDNA4 (gfx1201)
; FAST6-G1 (FAST6-V2-G1-EBCH12-C2K) Row Dequantization & Embedding Gather
;
; Decodes M rows (contiguous r0..r0+M-1 when ids_u32==0, or indexed ids[m]
; when ids_u32!=0 for tok_embeddings gather) -> f32[M, K].
; When (flags & 1) == 0: applies inverse sm64_fwht128_v1 (FWHT128 then sm64_sign).
; When (flags & 1) == 1: outputs raw rotated weights (q_i8 * sc) without FWHT/sign.
;
; Kernarg (64B):
;   +0x00: u64 y_f32            (f32[M, K], stride K * 4)
;   +0x08: u64 w_i32            (i32[N, k_words])
;   +0x10: u64 sc_f32           (f32[N])
;   +0x18: u64 ids_u32          (optional u32[M]; 0 = contiguous rows r0 + m)
;   +0x20: u64 tables           (FastDenseTables 6656B GPU VA)
;   +0x28: u32 M                (>= 1)
;   +0x2C: u32 K                (multiple of 128, <= 32768)
;   +0x30: u32 k_words          (words_for_k(K))
;   +0x34: u32 r0_or_N          (start row if ids==0; vocab N bounds check if ids!=0)
;   +0x38: u32 k_offset_g       (k_base / 128, usually 0)
;   +0x3C: u32 flags            (bit 0: 0=inv-rotate [embed], 1=raw rotated weights)
;
; Launch: block_x = 256 (8 Wave32s), grid_x = M * 256, lds_bytes = 8704
; VGPRs: 48 (v0..v47)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "fast_dense_tables.inc"
%include "fast_dense_isa.inc"

RDNA4_KERNEL_DESC 256, 64, 8704, 48, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2,  S_TTMP9                ; s2 = row m (0..M-1)
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=y, s[6:7]=w, s[8:9]=sc, s[10:11]=ids
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=tables, s14=M, s15=K, s16=k_words, s17=r0_or_N, s18=k_off_g, s19=flags
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      2,  14
    R4_S_CBRANCH_SCC0    .exit

    ; Populate LDS tables: BOOK_F32[2048]@0, G1_HIGH[128]@8192, G1_LOW[16]@8448
    FD_LOAD_G1_TABLES_F32_LDS 12

    ; Determine source row index n -> s22
    R4_S_OR_B32          23, 10, 11
    R4_S_CMP_EQ_U32      23, R_IMM(0)
    R4_S_CBRANCH_SCC1    .contig_row
    ; Indexed gather: load ids[m]
    R4_S_LSHL_B32        23, 2, R_IMM(2)
    FD_S_ADD64_U32       10, 23
    R4_S_LOAD_B32        22, 10, 0
    R4_S_WAIT_KMCNT      0
    ; Bounds check against r0_or_N (vocab N)
    R4_S_CMP_LT_U32      22, 17
    R4_S_CBRANCH_SCC1    .row_ok
    R4_S_MOV_B32         22, R_IMM(0)
    R4_S_BRANCH          .row_ok
.contig_row:
    R4_S_ADD_CO_U32      22, 17, 2                  ; n = r0 + m
.row_ok:

    ; Load row scale sc[n] -> s23 (f32)
    R4_S_LSHL_B32        24, 22, R_IMM(2)
    FD_S_ADD64_U32       8,  24
    R4_S_LOAD_B32        23, 8,  0                  ; s23 = sc[n]

    ; Advance y_f32 (s[4:5]) += m * K * 4
    R4_S_MUL_I32         24, 2,  15
    R4_S_LSHL_B32        24, 24, R_IMM(2)
    FD_S_ADD64_U32       4,  24

    ; Advance w_i32 (s[6:7]) += (u64)n * (k_words * 4)
    R4_S_LSHL_B32        24, 16, R_IMM(2)           ; row_bytes = k_words * 4
    R4_S_MUL_HI_U32      25, 22, 24
    R4_S_MUL_I32         24, 22, 24
    R4_S_ADD_CO_U32      6,  6,  24
    R4_S_ADD_CO_CI_U32   7,  7,  25

    ; Compute meta_base (s[8:9]) = w_row + G * 96 (24 * G u32 words)
    R4_S_LSHR_B32        26, 15, R_IMM(7)           ; s26 = G = K / 128
    R4_S_MUL_I32         24, 26, R_IMM(3)
    R4_S_LSHL_B32        24, 24, R_IMM(5)           ; G * 96 bytes
    R4_S_ADD_CO_U32      8,  6,  24
    R4_S_ADD_CO_CI_U32   9,  7,  R_IMM(0)

    ; sm64_base (s[10:11]) = tables + FD_TBL_SM64_OFF
    R4_S_MOV_B32_LIT     24, FD_TBL_SM64_OFF
    R4_S_ADD_CO_U32      10, 12, 24
    R4_S_ADD_CO_CI_U32   11, 13, R_IMM(0)

    ; Wave & lane geometry
    R4_V_AND_B32_E32     1,  R_IMM(31), 0           ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2,  R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 27, 2                    ; s27 = wave (0..7)

    ; Precompute per-lane constants:
    ;   v2 = lane * 2  (q16 byte offset in blk)
    ;   v3 = 64 + lane (l8 byte offset in blk)
    ;   v4 = sub16 = lane >> 2 (0..7)
    ;   v5 = (8 | sub16)
    ;   v6 = (lane & 3) * 4 (shift for pm4 in mask16)
    ;   v7 = sub16 * 2 (u16 offset in G1_HIGH row)
    ;   v8 = lane * 16 (f32x4 store byte offset in group)
    ;   v9 = (lane >> 3) * 4 (sm64 u32 word byte offset inside group)
    ;   v10 = (lane & 7) * 4 (sm64 bit shift inside u32)
    ;   v42 = (lane ^ 16) * 4 (for STQ_FWHT128)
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

    R4_S_MOV_B32_LIT     28, FD_HAD_SCALE_F32
    R4_S_MOV_B32_LIT     29, 0x80000000

    R4_S_WAIT_KMCNT      0                          ; s23 = sc[n] ready

    ; Loop g = wave, wave + 8, ... < G
    R4_S_MOV_B32         30, 27                     ; s30 = g
.g_loop:
    R4_S_CMP_LT_U32      30, 26
    R4_S_CBRANCH_SCC0    .exit

    ; Load meta_u16 = ((u16*)meta_base)[g] via aligned 4B s_load_b32
    R4_S_LSHL_B32        31, 30, R_IMM(1)           ; g * 2
    R4_S_AND_B32         32, 31, R_NEG(4)           ; aligned byte off
    R4_S_ADD_CO_U32      34, 8,  32
    R4_S_ADD_CO_CI_U32   35, 9,  R_IMM(0)
    R4_S_LOAD_B32        33, 34, 0

    ; Compute blk ptr = w_row + g * 96 -> s[36:37]
    R4_S_MUL_I32         32, 30, R_IMM(3)
    R4_S_LSHL_B32        32, 32, R_IMM(5)
    R4_S_ADD_CO_U32      36, 6,  32
    R4_S_ADD_CO_CI_U32   37, 7,  R_IMM(0)

    ; Load q16 (u16) and l8 (u8) coalesced across 32 lanes
    R4_GLOBAL_LOAD_U16   11, 2,  36, 0              ; v11 = q16
    R4_GLOBAL_LOAD_U8    12, 3,  36, 0              ; v12 = l8

    ; Prefetch sm64 sign word for (g + k_offset_g)
    R4_S_ADD_CO_U32      32, 30, 18
    R4_S_LSHL_B32        32, 32, R_IMM(4)           ; (g + k_off_g) * 16 bytes
    R4_S_ADD_CO_U32      38, 10, 32
    R4_S_ADD_CO_CI_U32   39, 11, R_IMM(0)
    R4_GLOBAL_LOAD_B32   13, 9,  38, 0              ; v13 = sm64 word

    R4_S_WAIT_KMCNT      0
    ; Extract meta_u16 -> s33
    R4_S_AND_B32         31, 30, R_IMM(1)
    R4_S_LSHL_B32        31, 31, R_IMM(4)           ; 0 or 16
    R4_S_LSHR_B32        33, 33, 31
    R4_S_MOV_B32_LIT     31, 0xFFFF
    R4_S_AND_B32         33, 33, 31                 ; s33 = meta_u16

    ; book_base_bytes = (meta_u16 & 15) << 9 -> s34
    R4_S_AND_B32         34, 33, R_IMM(15)
    R4_S_LSHL_B32        34, 34, R_IMM(9)
    ; code12 = meta_u16 >> 4 -> s35
    R4_S_LSHR_B32        35, 33, R_IMM(4)
    ; c_hi_bytes = (code12 >> 8) * 16 -> s36
    R4_S_LSHR_B32        36, 35, R_IMM(8)
    R4_S_LSHL_B32        36, 36, R_IMM(4)
    ; c_lo_bytes = (code12 & 15) * 2 -> s37
    R4_S_AND_B32         37, 35, R_IMM(15)
    R4_S_LSHL_B32        37, 37, R_IMM(1)
    ; c_mid = (code12 >> 4) & 15 -> s38
    R4_S_LSHR_B32        38, 35, R_IMM(4)
    R4_S_AND_B32         38, 38, R_IMM(15)

    ; Lookup g1_high[(c_hi)*8 + sub16] and g1_low[c_lo] from LDS
    R4_V_ADD_NC_U32_E32  14, 36, 7                  ; c_hi*16 + sub16*2
    R4_DS_LOAD_U16       15, 14, 8192               ; v15 = g1_high
    R4_V_MOV_B32_E32     14, 37
    R4_DS_LOAD_U16       16, 14, 8448               ; v16 = g1_low

    ; Compute inv = parity(c_mid & (8 | sub16)) -> v17 (0 or 0xFFFFFFFF)
    R4_V_AND_B32_E32     17, 38, 5
    R4_V_LSHRREV_B32_E32 18, R_IMM(2), 17
    R4_V_XOR_B32_E32     17, R_VSRC(18), 17
    R4_V_LSHRREV_B32_E32 18, R_IMM(1), 17
    R4_V_XOR_B32_E32     17, R_VSRC(18), 17
    R4_V_AND_B32_E32     17, R_IMM(1), 17
    R4_V_SUB_NC_U32_E32  17, R_IMM(0), 17           ; 0 or 0xFFFFFFFF

    R4_S_WAIT_LOADCNT_DSCNT 0

    ; mask16 = g1_high ^ g1_low ^ inv; pm4 = (mask16 >> q_in_16*4) & 15
    R4_V_XOR_B32_E32     15, R_VSRC(15), 16
    R4_V_XOR_B32_E32     15, R_VSRC(15), 17
    R4_V_LSHRREV_B32_E32 15, R_VSRC(6), 15
    R4_V_AND_B32_E32     15, R_IMM(15), 15          ; v15 = pm4

    ; Decode 4 book indices (byte offsets = book_base_bytes | (idx << 2))
    ; Element 0: ((pm4 & 1) << 8) | ((l8 & 3) << 6) | ((q16 & 15) << 2)
    R4_V_AND_B32_E32     16, R_IMM(1),  15
    R4_V_LSHLREV_B32_E32 16, R_IMM(8),  16
    R4_V_AND_B32_E32     17, R_IMM(3),  12
    R4_V_LSHLREV_B32_E32 17, R_IMM(6),  17
    R4_V_AND_B32_E32     18, R_IMM(15), 11
    R4_V_LSHLREV_B32_E32 18, R_IMM(2),  18
    R4_V_OR_B32_E32      16, R_VSRC(16), 17
    R4_V_OR_B32_E32      16, R_VSRC(16), 18
    R4_V_OR_B32_E32      16, 34, 16
    R4_DS_LOAD_B32       24, 16, 0

    ; Element 1: ((pm4 & 2) << 7) | ((l8 & 12) << 4) | (((q16 >> 4) & 15) << 2)
    R4_V_AND_B32_E32     16, R_IMM(2),  15
    R4_V_LSHLREV_B32_E32 16, R_IMM(7),  16
    R4_V_AND_B32_E32     17, R_IMM(12), 12
    R4_V_LSHLREV_B32_E32 17, R_IMM(4),  17
    R4_V_BFE_U32         18, R_VSRC(11), R_IMM(4), R_IMM(4)
    R4_V_LSHLREV_B32_E32 18, R_IMM(2),  18
    R4_V_OR_B32_E32      16, R_VSRC(16), 17
    R4_V_OR_B32_E32      16, R_VSRC(16), 18
    R4_V_OR_B32_E32      16, 34, 16
    R4_DS_LOAD_B32       25, 16, 0

    ; Element 2: ((pm4 & 4) << 6) | ((l8 & 48) << 2) | (((q16 >> 8) & 15) << 2)
    R4_V_AND_B32_E32     16, R_IMM(4),  15
    R4_V_LSHLREV_B32_E32 16, R_IMM(6),  16
    R4_V_AND_B32_E32     17, R_IMM(48), 12
    R4_V_LSHLREV_B32_E32 17, R_IMM(2),  17
    R4_V_BFE_U32         18, R_VSRC(11), R_IMM(8), R_IMM(4)
    R4_V_LSHLREV_B32_E32 18, R_IMM(2),  18
    R4_V_OR_B32_E32      16, R_VSRC(16), 17
    R4_V_OR_B32_E32      16, R_VSRC(16), 18
    R4_V_OR_B32_E32      16, 34, 16
    R4_DS_LOAD_B32       26, 16, 0

    ; Element 3: ((pm4 & 8) << 5) | ((l8 & 192)) | (((q16 >> 12) & 15) << 2)
    R4_V_AND_B32_E32     16, R_IMM(8),  15
    R4_V_LSHLREV_B32_E32 16, R_IMM(5),  16
    R4_V_BFE_U32         17, R_VSRC(12), R_IMM(6), R_IMM(2)
    R4_V_LSHLREV_B32_E32 17, R_IMM(6),  17
    R4_V_BFE_U32         18, R_VSRC(11), R_IMM(12), R_IMM(4)
    R4_V_LSHLREV_B32_E32 18, R_IMM(2),  18
    R4_V_OR_B32_E32      16, R_VSRC(16), 17
    R4_V_OR_B32_E32      16, R_VSRC(16), 18
    R4_V_OR_B32_E32      16, 34, 16
    R4_DS_LOAD_B32       27, 16, 0

    R4_S_WAIT_DSCNT      0

    ; Scale by sc[n] (s23)
    R4_V_MUL_F32_E32     24, 23, 24
    R4_V_MUL_F32_E32     25, 23, 25
    R4_V_MUL_F32_E32     26, 23, 26
    R4_V_MUL_F32_E32     27, 23, 27

    ; Skip inverse rotation if (flags & 1) != 0
    R4_S_BITCMP1_B32     19, R_IMM(0)
    R4_S_CBRANCH_SCC1    .store_g

    FD_FWHT128_V24_27_NORM 42, 28
    R4_V_LSHRREV_B32_E32 13, R_VSRC(10), 13
    FD_APPLY_SIGN4_V24_27 13, 14, 29

.store_g:
    ; Store to y_f32 + g * 512 + lane * 16
    R4_S_LSHL_B32        32, 30, R_IMM(9)           ; g * 512
    R4_S_ADD_CO_U32      34, 4,  32
    R4_S_ADD_CO_CI_U32   35, 5,  R_IMM(0)
    R4_GLOBAL_STORE_B128 8,  24, 34, 0

    R4_S_ADD_CO_U32      30, 30, R_IMM(8)
    R4_S_BRANCH          .g_loop

.exit:
    R4_S_ENDPGM
