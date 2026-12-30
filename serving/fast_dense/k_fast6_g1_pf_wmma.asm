; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; serving/fast_dense/k_fast6_g1_pf_wmma.asm - RDNA4 (gfx1201) Wide-M INT8 WMMA
; Prefill GEMM for FAST6-G1 (FAST6-V2-G1-EBCH12-C2K)
;
; Coalesced-weight + bank-conflict-free XOR-swizzled LDS + 3 tile modes:
;   - Mode 0 (bits 18:17 = 00): BM = 32  x BN = 128 x BK = 128 (8 waves x 16N)
;   - Mode 1 (bits 18:17 = 01): BM = 64  x BN = 128 x BK = 128 (8 waves x 16N)
;   - Mode 2 (bits 18:17 = 10): BM = 128 x BN = 64  x BK = 128 (2M x 4N waves!)
;       * Each pair of waves (wave_m = 0, 1) shares 16 weight rows in LDS
;         (each wave decodes ONLY 8 rows instead of 16 -> 2x faster weight decode
;         and 2x less weight bandwidth per FLOP!).
;       * Single merged s_barrier per K-group for both X_Q8 and W_TILE!
;   - Total LDS = 29,184 B (28.5 KiB < 32 KiB -> 2 WGs/CU on gfx1151 & gfx1201).
;   - Translates automatically to gfx1151 via translate_pf_wmma.py.
;
; Kernarg (64B):
;   +0x00: u64 y_f32            (f32[M, N], stride N * 4)
;   +0x08: u64 w_i32            (i32[N, k_words])
;   +0x10: u64 w_sc             (f32[N])
;   +0x18: u64 x_q8             (i8[M, K], row stride K)
;   +0x20: u64 x_sc             (f32[M])
;   +0x28: u64 tables           (FastDenseTables 6656B GPU VA)
;   +0x30: u32 M                (>= 1)
;   +0x34: u32 N                (arbitrary >= 1)
;   +0x38: u32 K                (multiple of 128, <= 32768)
;   +0x3C: u32 packed_cfg       (bits 0..15 = k_words, bit 16 = FUSE_CRELU2,
;                                bit 17 = BM64_BN128, bit 18 = BM128_BN64)
;
; Launch: block_x = 256, lds_bytes = 29184,
;         grid_x = ((M+BM-1)/BM) * ((N+BN-1)/BN) * 256
; VGPRs: 96 (v0..v95)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "fast_dense_tables.inc"
%include "fast_dense_isa.inc"

RDNA4_KERNEL_DESC 256, 64, 29184, 96, 0, 0x80
times (256 - 64) db 0

; LDS layout (29,184 B < 32,768 B -> 2 WGs/CU):
;   +0x0000 (0):     BOOK_G1C_U16[2048]   (4096 B, low byte = signed i8)
;   +0x1000 (4096):  G1_HIGH_U16[128]     (256 B)
;   +0x1100 (4352):  G1_LOW_U16[16]       (32 B)
;   +0x1200 (4608):  X_Q8[BM][128]        (8192 B for BM<=64, 16384 B for BM=128)
;   BM<=64  +0x3200 (12800): W_TILE[8][16][128] (16384 B)
;   BM==128 +0x5200 (20992): W_TILE[4][16][128] (8192 B)
%define LDS_X_Q8            4608
%define LDS_W_TILE_N128     12800
%define LDS_W_TILE_N64      20992

%macro PF_DECODE4_PACK_U32 4
    R4_V_AND_B32_E32     16, R_IMM(1),  %3
    R4_V_AND_B32_E32     17, R_IMM(3),  %2
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(2), R_VSRC(17)
    R4_V_AND_B32_E32     18, R_IMM(15), %1
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(4), R_VSRC(18)
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(1), %4
    R4_DS_LOAD_U16       20, 16, 0

    R4_V_BFE_U32         16, R_VSRC(%3), R_IMM(1), R_IMM(1)
    R4_V_BFE_U32         17, R_VSRC(%2), R_IMM(2), R_IMM(2)
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(2), R_VSRC(17)
    R4_V_BFE_U32         18, R_VSRC(%1), R_IMM(4), R_IMM(4)
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(4), R_VSRC(18)
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(1), %4
    R4_DS_LOAD_U16       21, 16, 0

    R4_V_BFE_U32         16, R_VSRC(%3), R_IMM(2), R_IMM(1)
    R4_V_BFE_U32         17, R_VSRC(%2), R_IMM(4), R_IMM(2)
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(2), R_VSRC(17)
    R4_V_BFE_U32         18, R_VSRC(%1), R_IMM(8), R_IMM(4)
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(4), R_VSRC(18)
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(1), %4
    R4_DS_LOAD_U16       22, 16, 0

    R4_V_BFE_U32         16, R_VSRC(%3), R_IMM(3), R_IMM(1)
    R4_V_BFE_U32         17, R_VSRC(%2), R_IMM(6), R_IMM(2)
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(2), R_VSRC(17)
    R4_V_BFE_U32         18, R_VSRC(%1), R_IMM(12), R_IMM(4)
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(4), R_VSRC(18)
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(1), %4
    R4_DS_LOAD_U16       23, 16, 0

    R4_S_WAIT_DSCNT      0
    R4_V_PERM_B32        28, R_VSRC(21), R_VSRC(20), 56
    R4_V_PERM_B32        29, R_VSRC(23), R_VSRC(22), 56
    R4_V_PERM_B32        20, R_VSRC(29), R_VSRC(28), 57
%endmacro

    R4_S_MOV_B32         2,  S_TTMP9                ; s2 = tgid
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=y, s[6:7]=w, s[8:9]=w_sc, s[10:11]=x_q8
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=x_sc, s[14:15]=tables, s16=M, s17=N
    R4_S_LOAD_B64        18, 0, 56                  ; s18=K, s19=packed_cfg
    R4_S_WAIT_KMCNT      0

    ; Unpack k_words -> s40, flags -> s41 (bit0=crelu2, bit1=BM64_BN128, bit2=BM128_BN64)
    R4_S_MOV_B32_LIT     20, 0xFFFF
    R4_S_AND_B32         40, 19, 20                 ; s40 = k_words
    R4_S_LSHR_B32        41, 19, R_IMM(16)          ; s41 = flags

    ; Populate LDS tables: BOOK_U16@0, G1_HIGH@4096, G1_LOW@4352
    FD_LOAD_G1_TABLES_U16_LDS 14

    ; Wave & lane geometry
    R4_V_AND_B32_E32     1,  R_IMM(31), 0           ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2,  R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 47, 2                    ; s47 = wave (0..7)
    R4_V_AND_B32_E32     3,  R_IMM(15), 1           ; v3 = lane & 15
    R4_V_LSHRREV_B32_E32 4,  R_IMM(4),  1           ; v4 = half h = lane >> 4

    ; Decompose tgid = mb * n_nb + nb; compute WG m_base (s45), wg_m_rem (s68),
    ; wave m_base_w (s69), wave m_rem_w (s46), wave n_base (s48), r_start (s70), r_end (s71),
    ; wave W_TILE base (s55), wave X_Q8 base (v51), wave B base (v52).
    R4_S_BITCMP1_B32     41, R_IMM(2)               ; BM128_BN64?
    R4_S_CBRANCH_SCC1    .cfg_m128

    ; --- BM=32 or BM=64, BN=128 (8 waves x 16N, each wave decodes r=0..15) ---
    R4_S_MOV_B32_LIT     20, 127
    R4_S_ADD_CO_U32      42, 17, 20
    R4_S_LSHR_B32        42, 42, R_IMM(7)           ; n_nb = (N + 127) >> 7
    R4_S_MOV_B32         43, R_IMM(0)
    R4_S_MOV_B32         44, 2
.div_n128:
    R4_S_CMP_GE_U32      44, 42
    R4_S_CBRANCH_SCC0    .div_n128_done
    R4_S_SUB_CO_U32      44, 44, 42
    R4_S_ADD_CO_U32      43, 43, R_IMM(1)
    R4_S_BRANCH          .div_n128
.div_n128_done:
    R4_S_BITCMP1_B32     41, R_IMM(1)
    R4_S_CBRANCH_SCC1    .cfg_m64
    R4_S_LSHL_B32        45, 43, R_IMM(5)           ; m_base = mb * 32
    R4_S_MOV_B32         20, R_IMM(32)
    R4_S_BRANCH          .cfg_m32_64_ok
.cfg_m64:
    R4_S_LSHL_B32        45, 43, R_IMM(6)           ; m_base = mb * 64
    R4_S_MOV_B32         20, R_IMM(64)
.cfg_m32_64_ok:
    R4_S_CMP_LT_U32      45, 16
    R4_S_CBRANCH_SCC0    .exit
    R4_S_SUB_CO_U32      68, 16, 45
    FD_S_MIN_U32         68, 68, 20                 ; s68 = wg_m_rem (1..32 or 1..64)
    R4_S_MOV_B32         69, 45                     ; s69 = wave_m_base = m_base
    R4_S_MOV_B32         46, 68                     ; s46 = wave_m_rem = wg_m_rem
    R4_S_LSHL_B32        48, 44, R_IMM(7)           ; nb * 128
    R4_S_LSHL_B32        20, 47, R_IMM(4)           ; wave * 16
    R4_S_ADD_CO_U32      48, 48, 20                 ; s48 = n_base
    R4_S_MOV_B32         70, R_IMM(0)               ; r_start = 0
    R4_S_MOV_B32         71, R_IMM(16)              ; r_end = 16
    R4_S_LSHL_B32        55, 47, R_IMM(11)          ; wave * 2048
    R4_S_MOV_B32_LIT     20, LDS_W_TILE_N128
    R4_S_ADD_CO_U32      55, 55, 20                 ; s55 = W_TILE base
    R4_S_MOV_B32_LIT     21, LDS_X_Q8               ; s21 = wave X_Q8 base
    R4_S_BRANCH          .cfg_common

.cfg_m128:
    ; --- BM=128, BN=64 (2M x 4N waves: wave_n=wave&3, wave_m=wave>>2, 8 rows/wave!) ---
    R4_S_ADD_CO_U32      42, 17, R_IMM(63)
    R4_S_LSHR_B32        42, 42, R_IMM(6)           ; n_nb = (N + 63) >> 6
    R4_S_MOV_B32         43, R_IMM(0)
    R4_S_MOV_B32         44, 2
.div_n64:
    R4_S_CMP_GE_U32      44, 42
    R4_S_CBRANCH_SCC0    .div_n64_done
    R4_S_SUB_CO_U32      44, 44, 42
    R4_S_ADD_CO_U32      43, 43, R_IMM(1)
    R4_S_BRANCH          .div_n64
.div_n64_done:
    R4_S_LSHL_B32        45, 43, R_IMM(7)           ; m_base = mb * 128
    R4_S_CMP_LT_U32      45, 16
    R4_S_CBRANCH_SCC0    .exit
    R4_S_SUB_CO_U32      68, 16, 45
    R4_S_MOV_B32_LIT     20, 128
    FD_S_MIN_U32         68, 68, 20                 ; s68 = wg_m_rem (1..128)

    R4_S_AND_B32         22, 47, R_IMM(3)           ; s22 = wave_n (0..3)
    R4_S_LSHR_B32        23, 47, R_IMM(2)           ; s23 = wave_m (0 or 1)
    R4_S_LSHL_B32        20, 23, R_IMM(6)           ; wave_m * 64
    R4_S_ADD_CO_U32      69, 45, 20                 ; s69 = wave_m_base = m_base + wave_m * 64
    ; wave_m_rem = max(0, min(64, wg_m_rem - wave_m*64))
    R4_S_MOV_B32         46, R_IMM(0)
    R4_S_CMP_LT_U32      20, 68
    R4_S_CBRANCH_SCC0    .m128_rem_ok
    R4_S_SUB_CO_U32      46, 68, 20
    R4_S_MOV_B32         24, R_IMM(64)
    FD_S_MIN_U32         46, 46, 24                 ; s46 = wave_m_rem (0..64)
.m128_rem_ok:
    R4_S_LSHL_B32        48, 44, R_IMM(6)           ; nb * 64
    R4_S_LSHL_B32        20, 22, R_IMM(4)           ; wave_n * 16
    R4_S_ADD_CO_U32      48, 48, 20                 ; s48 = n_base
    R4_S_LSHL_B32        70, 23, R_IMM(3)           ; r_start = wave_m * 8 (0 or 8)
    R4_S_ADD_CO_U32      71, 70, R_IMM(8)           ; r_end   = r_start + 8 (8 or 16)
    R4_S_LSHL_B32        55, 22, R_IMM(11)          ; wave_n * 2048
    R4_S_MOV_B32_LIT     20, LDS_W_TILE_N64
    R4_S_ADD_CO_U32      55, 55, 20                 ; s55 = shared W_TILE[wave_n] base
    R4_S_LSHL_B32        21, 23, R_IMM(13)          ; wave_m * 8192
    R4_S_MOV_B32_LIT     20, LDS_X_Q8
    R4_S_ADD_CO_U32      21, 21, 20                 ; s21 = wave X_Q8 base

.cfg_common:
    R4_V_ADD_NC_U32_E32  2,  48, 3                  ; v2 = n (for epilogue)
    R4_V_LSHLREV_B32_E32 51, R_IMM(7),  3           ; (lane & 15) * 128
    R4_V_ADD_NC_U32_E32  51, 21, 51                 ; v51 = wave A0 LDS base
    R4_V_LSHLREV_B32_E32 52, R_IMM(7),  3
    R4_V_ADD_NC_U32_E32  52, 55, 52                 ; v52 = wave B LDS base

    ; Coalesced row decode lane offsets
    R4_V_LSHLREV_B32_E32 5,  R_IMM(1),  1           ; v5 = lane * 2 (q16 off)
    R4_V_ADD_NC_U32_E32  6,  R_IMM(64), 1           ; v6 = 64 + lane (l8 off)
    R4_V_LSHRREV_B32_E32 48, R_IMM(2),  1           ; v48 = sub16_lane (0..7)
    R4_V_AND_B32_E32     49, R_IMM(3),  1
    R4_V_LSHLREV_B32_E32 49, R_IMM(2),  49          ; v49 = (lane & 3) * 4
    R4_V_LSHLREV_B32_E32 50, R_IMM(1),  48          ; v50 = sub16_lane * 2

    ; Row byte stride & G = K / 128
    R4_S_LSHL_B32        49, 40, R_IMM(2)           ; s49 = row_bytes
    R4_S_LSHR_B32        52, 18, R_IMM(7)           ; s52 = G
    R4_S_MUL_I32         53, 52, R_IMM(3)
    R4_S_LSHL_B32        53, 53, R_IMM(5)           ; s53 = G * 96

    ; Cooperative X_Q8 load geometry (256 threads x 16B = 32 rows per pass, up to 4 passes for BM=128)
    R4_V_LSHRREV_B32_E32 7,  R_IMM(3),  0           ; v7 = m0 (0..31)
    R4_V_AND_B32_E32     8,  R_IMM(7),  0           ; v8 = k_blk (0..7)
    R4_V_LSHLREV_B32_E32 10, R_IMM(4),  8           ; k_loc = k_blk * 16
    R4_V_MUL_LO_U32      12, R_VSRC(7), 18          ; m0 * K
    R4_V_ADD_NC_U32_E32  10, R_VSRC(12), 10         ; v10 = m0 * K + k_loc

    R4_V_AND_B32_E32     12, R_IMM(15), 7           ; m0 & 15
    R4_V_LSHLREV_B32_E32 13, R_IMM(1),  8           ; k_blk * 2
    R4_V_XOR_B32_E32     14, R_VSRC(13), 12
    R4_V_ADD_NC_U32_E32  13, R_IMM(1),  13
    R4_V_XOR_B32_E32     15, R_VSRC(13), 12
    R4_V_LSHLREV_B32_E32 12, R_IMM(7),  7           ; m0 * 128
    R4_S_MOV_B32_LIT     20, LDS_X_Q8
    R4_V_ADD_NC_U32_E32  12, 20, 12
    FD_V_LSHL_OR_B32     9,  R_VSRC(14), R_IMM(3), R_VSRC(12) ; v9  = swiz store addr lo u64
    FD_V_LSHL_OR_B32     11, R_VSRC(15), R_IMM(3), R_VSRC(12) ; v11 = swiz store addr hi u64

    ; Advance x_q8 (s[10:11]) += m_base * K; s54 = 32 * K
    R4_S_MUL_I32         20, 45, 18
    FD_S_ADD64_U32       10, 20
    R4_S_LSHL_B32        54, 18, R_IMM(5)           ; s54 = 32 * K

    R4_S_MOV_B32_LIT     56, 0x00000400
    R4_S_MOV_B32_LIT     57, 0x05040100
    R4_S_MOV_B32_LIT     61, 0x66CCAA00
    R4_S_MOV_B32_LIT     62, 0x963C5AF0
    R4_S_MOV_B32_LIT     63, 0x000000FF
    R4_S_MOV_B32_LIT     64, 0x0000FFFF

%assign _r 64
%rep 32
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    ; ========================================================================
    ; Outer K-Group Loop: g = 0 .. G - 1
    ; ========================================================================
    R4_S_MOV_B32         58, R_IMM(0)               ; s58 = g
.g_loop:
    ; --- Step 1: Cooperative load X_Q8[0..wg_m_rem-1, g*128..+127] -> XOR-swizzled LDS_X_Q8 ---
    R4_S_LSHL_B32        20, 58, R_IMM(7)           ; g * 128
    R4_S_ADD_CO_U32      22, 10, 20
    R4_S_ADD_CO_CI_U32   23, 11, R_IMM(0)

    ; Pass 0: rows 0..31 -> LDS +0
    R4_V_MOV_B32_E32     24, R_IMM(0)
    R4_V_MOV_B32_E32     25, R_IMM(0)
    R4_V_MOV_B32_E32     26, R_IMM(0)
    R4_V_MOV_B32_E32     27, R_IMM(0)
    R4_V_CMP_GT_U32_E32  68, 7
    R4_S_AND_SAVEEXEC_B32 24, S_VCC_LO
    R4_GLOBAL_LOAD_B128  24, 10, 22, 0
    R4_S_MOV_B32         S_EXEC_LO, 24

    R4_S_CMP_LT_U32      R_IMM(32), 68              ; wg_m_rem > 32 ?
    R4_S_CBRANCH_SCC0    .x_st0_only

    ; Pass 1: rows 32..63 -> LDS +4096
    R4_S_ADD_CO_U32      26, 22, 54
    R4_S_ADD_CO_CI_U32   27, 23, R_IMM(0)
    R4_V_MOV_B32_E32     28, R_IMM(0)
    R4_V_MOV_B32_E32     29, R_IMM(0)
    R4_V_MOV_B32_E32     30, R_IMM(0)
    R4_V_MOV_B32_E32     31, R_IMM(0)
    R4_V_ADD_NC_U32_E32  12, R_IMM(32), 7
    R4_V_CMP_GT_U32_E32  68, 12
    R4_S_AND_SAVEEXEC_B32 24, S_VCC_LO
    R4_GLOBAL_LOAD_B128  28, 10, 26, 0
    R4_S_MOV_B32         S_EXEC_LO, 24
    R4_S_WAIT_LOADCNT    0
    R4_DS_STORE_B64      9,  24, 0
    R4_DS_STORE_B64      11, 26, 0
    R4_DS_STORE_B64      9,  28, 4096
    R4_DS_STORE_B64      11, 30, 4096

    R4_S_CMP_LT_U32      R_IMM(64), 68              ; wg_m_rem > 64 ? (BM=128 only)
    R4_S_CBRANCH_SCC0    .x_done

    ; Pass 2: rows 64..95 -> LDS +8192
    R4_S_ADD_CO_U32      26, 26, 54
    R4_S_ADD_CO_CI_U32   27, 27, R_IMM(0)
    R4_V_MOV_B32_E32     24, R_IMM(0)
    R4_V_MOV_B32_E32     25, R_IMM(0)
    R4_V_MOV_B32_E32     26, R_IMM(0)
    R4_V_MOV_B32_E32     27, R_IMM(0)
    R4_V_ADD_NC_U32_E32  12, R_IMM(64), 7
    R4_V_CMP_GT_U32_E32  68, 12
    R4_S_AND_SAVEEXEC_B32 24, S_VCC_LO
    R4_GLOBAL_LOAD_B128  24, 10, 26, 0
    R4_S_MOV_B32         S_EXEC_LO, 24

    R4_S_MOV_B32_LIT     20, 96
    R4_S_CMP_LT_U32      20, 68                     ; wg_m_rem > 96 ?
    R4_S_CBRANCH_SCC0    .x_st2_only

    ; Pass 3: rows 96..127 -> LDS +12288
    R4_S_ADD_CO_U32      26, 26, 54
    R4_S_ADD_CO_CI_U32   27, 27, R_IMM(0)
    R4_V_MOV_B32_E32     28, R_IMM(0)
    R4_V_MOV_B32_E32     29, R_IMM(0)
    R4_V_MOV_B32_E32     30, R_IMM(0)
    R4_V_MOV_B32_E32     31, R_IMM(0)
    R4_V_ADD_NC_U32_E32  12, 20, 7
    R4_V_CMP_GT_U32_E32  68, 12
    R4_S_AND_SAVEEXEC_B32 24, S_VCC_LO
    R4_GLOBAL_LOAD_B128  28, 10, 26, 0
    R4_S_MOV_B32         S_EXEC_LO, 24
    R4_S_WAIT_LOADCNT    0
    R4_DS_STORE_B64      9,  24, 8192
    R4_DS_STORE_B64      11, 26, 8192
    R4_DS_STORE_B64      9,  28, 12288
    R4_DS_STORE_B64      11, 30, 12288
    R4_S_BRANCH          .x_done
.x_st2_only:
    R4_S_WAIT_LOADCNT    0
    R4_DS_STORE_B64      9,  24, 8192
    R4_DS_STORE_B64      11, 26, 8192
    R4_S_BRANCH          .x_done
.x_st0_only:
    R4_S_WAIT_LOADCNT    0
    R4_DS_STORE_B64      9,  24, 0
    R4_DS_STORE_B64      11, 26, 0
.x_done:

    ; --- Step 2: Coalesced wave decode of rows r_start..r_end-1 -> W_TILE ---
    ; (Disjoint from X_Q8 LDS range -> ONE merged s_barrier after Step 2!)
    R4_S_MUL_I32         65, 58, R_IMM(3)
    R4_S_LSHL_B32        65, 65, R_IMM(5)           ; g * 96
    R4_S_LSHL_B32        66, 58, R_IMM(1)
    R4_S_AND_B32         66, 66, R_NEG(4)           ; (g * 2) & ~3
    R4_S_AND_B32         67, 58, R_IMM(1)
    R4_S_LSHL_B32        67, 67, R_IMM(4)           ; (g & 1) * 16

    ; Prefetch row r_start into (s34, v32, v33)
    R4_S_MOV_B32         59, 70                     ; s59 = r = r_start
    R4_S_ADD_CO_U32      20, 48, 59
    R4_S_CMP_LT_U32      20, 17
    R4_S_CBRANCH_SCC1    .r0_ok
    R4_S_MOV_B32         20, R_IMM(0)
.r0_ok:
    R4_S_MUL_HI_U32      21, 20, 49
    R4_S_MUL_I32         22, 20, 49
    R4_S_ADD_CO_U32      22, 6,  22
    R4_S_ADD_CO_CI_U32   23, 7,  21
    R4_S_ADD_CO_U32      24, 22, 53
    R4_S_ADD_CO_CI_U32   25, 23, R_IMM(0)
    R4_S_ADD_CO_U32      24, 24, 66
    R4_S_ADD_CO_CI_U32   25, 25, R_IMM(0)
    R4_S_LOAD_B32        34, 24, 0
    R4_S_ADD_CO_U32      22, 22, 65
    R4_S_ADD_CO_CI_U32   23, 23, R_IMM(0)
    R4_GLOBAL_LOAD_U16   32, 5,  22, 0
    R4_GLOBAL_LOAD_U8    33, 6,  22, 0

.row_loop:
    R4_S_WAIT_LOADCNT    0
    R4_S_WAIT_KMCNT      0
    R4_S_MOV_B32         24, 34
    R4_V_MOV_B32_E32     12, R_VSRC(32)
    R4_V_MOV_B32_E32     13, R_VSRC(33)

    R4_S_ADD_CO_U32      60, 59, R_IMM(1)
    R4_S_CMP_LT_U32      60, 71                     ; r + 1 < r_end ?
    R4_S_CBRANCH_SCC0    .row_nopf
    R4_S_ADD_CO_U32      20, 48, 60
    R4_S_CMP_LT_U32      20, 17
    R4_S_CBRANCH_SCC1    .rn_ok
    R4_S_MOV_B32         20, R_IMM(0)
.rn_ok:
    R4_S_MUL_HI_U32      21, 20, 49
    R4_S_MUL_I32         22, 20, 49
    R4_S_ADD_CO_U32      22, 6,  22
    R4_S_ADD_CO_CI_U32   23, 7,  21
    R4_S_ADD_CO_U32      26, 22, 53
    R4_S_ADD_CO_CI_U32   27, 23, R_IMM(0)
    R4_S_ADD_CO_U32      26, 26, 66
    R4_S_ADD_CO_CI_U32   27, 27, R_IMM(0)
    R4_S_LOAD_B32        34, 26, 0
    R4_S_ADD_CO_U32      22, 22, 65
    R4_S_ADD_CO_CI_U32   23, 23, R_IMM(0)
    R4_GLOBAL_LOAD_U16   32, 5,  22, 0
    R4_GLOBAL_LOAD_U8    33, 6,  22, 0
.row_nopf:

    R4_S_LSHR_B32        24, 24, 67
    R4_S_AND_B32         24, 24, 64
    R4_S_AND_B32         25, 24, R_IMM(15)
    R4_S_LSHL_B32        25, 25, R_IMM(8)
    R4_S_LSHR_B32        26, 24, R_IMM(4)
    R4_S_LSHR_B32        27, 26, R_IMM(8)
    R4_S_LSHL_B32        27, 27, R_IMM(4)
    R4_S_AND_B32         28, 26, R_IMM(15)
    R4_S_LSHL_B32        28, 28, R_IMM(1)
    R4_S_LSHR_B32        29, 26, R_IMM(4)
    R4_S_AND_B32         29, 29, R_IMM(15)

    R4_V_ADD_NC_U32_E32  14, 27, 50
    R4_DS_LOAD_U16       15, 14, 4096
    R4_V_MOV_B32_E32     14, 28
    R4_DS_LOAD_U16       16, 14, 4352
    FD_MID_MASK_SALU     29, 29, 61, 62, 63, 30
    R4_V_BFE_I32         17, 29, R_VSRC(48), R_IMM(1)
    R4_S_WAIT_DSCNT      0

    R4_V_XOR_B32_E32     15, R_VSRC(15), 16
    R4_V_XOR_B32_E32     15, R_VSRC(15), 17
    R4_V_LSHRREV_B32_E32 15, R_VSRC(49), 15
    R4_V_AND_B32_E32     15, R_IMM(15),  15

    PF_DECODE4_PACK_U32  12, 13, 15, 25

    R4_S_LSHL_B32        20, 59, R_IMM(1)
    R4_V_XOR_B32_E32     21, 20, 1
    R4_S_LSHL_B32        22, 59, R_IMM(7)
    R4_S_ADD_CO_U32      22, 55, 22
    FD_V_LSHL_OR_B32     21, R_VSRC(21), R_IMM(2), 22
    R4_DS_STORE_B32      21, 20, 0

    R4_S_MOV_B32         59, 60
    R4_S_CMP_LT_U32      59, 71
    R4_S_CBRANCH_SCC1    .row_loop

    ; ONE merged barrier synchronizes BOTH X_Q8 and shared W_TILE across all 8 waves!
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; --- Step 3: Inner loop over sub16 = 0 .. 7 (0-bank-conflict A & B loads + 0..4 WMMAs) ---
    R4_S_CMP_EQ_U32      46, R_IMM(0)               ; wave_m_rem == 0 (tail WG wave_m=1)?
    R4_S_CBRANCH_SCC1    .sub_skip

    R4_S_MOV_B32         59, R_IMM(0)
.sub_loop:
    R4_S_LSHL_B32        20, 59, R_IMM(1)
    R4_V_ADD_NC_U32_E32  24, 20, 4
    R4_V_XOR_B32_E32     24, R_VSRC(24), 3
    FD_V_LSHL_OR_B32     25, R_VSRC(24), R_IMM(3), R_VSRC(52) ; B LDS addr
    FD_V_LSHL_OR_B32     26, R_VSRC(24), R_IMM(3), R_VSRC(51) ; A0 LDS addr

    R4_DS_LOAD_B64       34, 25, 0
    R4_DS_LOAD_B64       36, 26, 0
    R4_S_CMP_LT_U32      R_IMM(16), 46
    R4_S_CBRANCH_SCC0    .wmma_1
    R4_DS_LOAD_B64       38, 26, 2048
    R4_S_CMP_LT_U32      R_IMM(32), 46
    R4_S_CBRANCH_SCC0    .wmma_2
    R4_DS_LOAD_B64       40, 26, 4096
    R4_S_CMP_LT_U32      R_IMM(48), 46
    R4_S_CBRANCH_SCC0    .wmma_3
    R4_DS_LOAD_B64       42, 26, 6144
    R4_S_WAIT_DSCNT      3
    FD_V_WMMA_I32_16X16X16_I8 64, R_VSRC(36), R_VSRC(34), R_VSRC(64)
    R4_S_WAIT_DSCNT      2
    FD_V_WMMA_I32_16X16X16_I8 72, R_VSRC(38), R_VSRC(34), R_VSRC(72)
    R4_S_WAIT_DSCNT      1
    FD_V_WMMA_I32_16X16X16_I8 80, R_VSRC(40), R_VSRC(34), R_VSRC(80)
    R4_S_WAIT_DSCNT      0
    FD_V_WMMA_I32_16X16X16_I8 88, R_VSRC(42), R_VSRC(34), R_VSRC(88)
    R4_S_BRANCH          .sub_next
.wmma_3:
    R4_S_WAIT_DSCNT      2
    FD_V_WMMA_I32_16X16X16_I8 64, R_VSRC(36), R_VSRC(34), R_VSRC(64)
    R4_S_WAIT_DSCNT      1
    FD_V_WMMA_I32_16X16X16_I8 72, R_VSRC(38), R_VSRC(34), R_VSRC(72)
    R4_S_WAIT_DSCNT      0
    FD_V_WMMA_I32_16X16X16_I8 80, R_VSRC(40), R_VSRC(34), R_VSRC(80)
    R4_S_BRANCH          .sub_next
.wmma_2:
    R4_S_WAIT_DSCNT      1
    FD_V_WMMA_I32_16X16X16_I8 64, R_VSRC(36), R_VSRC(34), R_VSRC(64)
    R4_S_WAIT_DSCNT      0
    FD_V_WMMA_I32_16X16X16_I8 72, R_VSRC(38), R_VSRC(34), R_VSRC(72)
    R4_S_BRANCH          .sub_next
.wmma_1:
    R4_S_WAIT_DSCNT      0
    FD_V_WMMA_I32_16X16X16_I8 64, R_VSRC(36), R_VSRC(34), R_VSRC(64)

.sub_next:
    R4_S_ADD_CO_U32      59, 59, R_IMM(1)
    R4_S_CMP_LT_U32      59, R_IMM(8)
    R4_S_CBRANCH_SCC1    .sub_loop

.sub_skip:
    R4_S_BARRIER
    R4_S_ADD_CO_U32      58, 58, R_IMM(1)
    R4_S_CMP_LT_U32      58, 52
    R4_S_CBRANCH_SCC1    .g_loop

    ; ========================================================================
    ; Epilogue: scale by w_sc[n] * x_sc[wave_m_base + m_loc], optional crelu2
    ; ========================================================================
    R4_S_CMP_EQ_U32      46, R_IMM(0)
    R4_S_CBRANCH_SCC1    .exit

    R4_V_CMP_GT_U32_E32  17, 2
    R4_V_MOV_B32_E32     5,  R_IMM(0)
    R4_V_CNDMASK_B32_E32 5,  R_VSRC(5), 2
    R4_V_LSHLREV_B32_E32 21, R_IMM(2), 5
    R4_GLOBAL_LOAD_B32   20, 21, 8, 0               ; v20 = w_sc[n_safe]

    ; Advance x_sc (s[12:13]) += wave_m_base * 4
    R4_S_LSHL_B32        20, 69, R_IMM(2)
    FD_S_ADD64_U32       12, 20

    ; Advance y_f32 (s[4:5]) += wave_m_base * N * 4; y_row_stride = N * 4 -> s60
    R4_S_LSHL_B32        60, 17, R_IMM(2)
    R4_S_MUL_HI_U32      21, 69, 60
    R4_S_MUL_I32         20, 69, 60
    R4_S_ADD_CO_U32      4,  4,  20
    R4_S_ADD_CO_CI_U32   5,  5,  21

    R4_S_MOV_B32_LIT     61, 0xBE38AA3B
    R4_S_MOV_B32_LIT     62, 0x41800000
    R4_S_MOV_B32_LIT     63, 0x3D800000
    R4_S_MOV_B32_LIT     64, 0x00007FFF
    R4_S_MOV_B32_LIT     65, 0xFFFF0000

    R4_V_CMP_GT_U32_E32  17, 2
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .exit

    R4_S_WAIT_LOADCNT    0

    R4_V_LSHLREV_B32_E32 22, R_IMM(3), 4
    R4_V_LSHLREV_B32_E32 23, R_IMM(2), 2

%macro EP_STORE_TILE 2
%assign _r 0
%rep 8
    R4_V_ADD_NC_U32_E32  24, R_IMM((%2) + _r), 22
    R4_V_CMP_GT_U32_E32  46, 24
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .ep_skip_%2_%[_r]
    R4_V_LSHLREV_B32_E32 25, R_IMM(2), 24
    R4_GLOBAL_LOAD_B32   26, 25, 12, 0
    R4_V_CVT_F32_I32_E32 ((%1) + _r), R_VSRC((%1) + _r)
    R4_S_WAIT_LOADCNT    0
    R4_V_MUL_F32_E32     26, R_VSRC(26), 20
    R4_V_MUL_F32_E32     ((%1) + _r), R_VSRC((%1) + _r), 26
    R4_S_BITCMP1_B32     41, R_IMM(0)
    R4_S_CBRANCH_SCC0    .ep_noc_%2_%[_r]
    FD_CLAMPED_RELU2_F32 ((%1) + _r), 27, 28, 61, 62, 63, 64, 65
.ep_noc_%2_%[_r]:
    R4_V_MUL_LO_U32      25, R_VSRC(24), 60
    R4_V_ADD_NC_U32_E32  25, R_VSRC(25), 23
    R4_GLOBAL_STORE_B32  25, ((%1) + _r), 4, 0
.ep_skip_%2_%[_r]:
    R4_S_MOV_B32         S_EXEC_LO, 26
%assign _r (_r + 1)
%endrep
%endmacro

    EP_STORE_TILE        64, 0
    R4_S_CMP_LT_U32      R_IMM(16), 46
    R4_S_CBRANCH_SCC0    .exit
    EP_STORE_TILE        72, 16
    R4_S_CMP_LT_U32      R_IMM(32), 46
    R4_S_CBRANCH_SCC0    .exit
    EP_STORE_TILE        80, 32
    R4_S_CMP_LT_U32      R_IMM(48), 46
    R4_S_CBRANCH_SCC0    .exit
    EP_STORE_TILE        88, 48

.exit:
    R4_S_ENDPGM
