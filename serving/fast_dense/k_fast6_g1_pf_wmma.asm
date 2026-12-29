; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; serving/fast_dense/k_fast6_g1_pf_wmma.asm - RDNA4 (gfx1201) Wide-M INT8 WMMA
; Prefill GEMM for FAST6-G1 (FAST6-V2-G1-EBCH12-C2K)
;
; Consumes pre-rotated per-row quantized (x_q8[M, K], x_sc[M]) from
; k_fast6_g1_quant_x and computes y[M, N] = (x_q8 @ W_i8^T) * (x_sc * w_sc)
; with optional fused clamped_relu2 (flags & 1).
;
; Tile: BM=32 (2x 16-row WMMA) x BN=128 (8 waves x 16 N-cols) x BK=128.
; Each lane decodes 8 consecutive FAST6-G1 weights (1 u32 H + 1 u16 L) directly
; into its WMMA B operand (2 VGPRs) without shuffles or LDS transpose.
; Translates automatically to gfx1151 via translate_pf_wmma.py.
;
; Kernarg (64B):
;   +0x00: u64 y_f32            (f32[M, N], stride y_tok_stride)
;   +0x08: u64 w_i32            (i32[N, k_words])
;   +0x10: u64 w_sc             (f32[N])
;   +0x18: u64 x_q8             (i8[M, K], row stride K)
;   +0x20: u64 x_sc             (f32[M])
;   +0x28: u64 tables           (FastDenseTables 6656B GPU VA)
;   +0x30: u32 M                (>= 1)
;   +0x34: u32 N                (arbitrary >= 1)
;   +0x38: u32 K                (multiple of 128, <= 32768)
;   +0x3C: u32 packed_cfg       (bits 0..15 = k_words, bit 16 = FUSE_CRELU2)
;
; Launch: block_x = 256, grid_x = ((M+31)/32) * ((N+127)/128) * 256, lds_bytes = 12800
; VGPRs: 88 (v0..v87)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "fast_dense_tables.inc"
%include "fast_dense_isa.inc"

RDNA4_KERNEL_DESC 256, 64, 12800, 88, 0, 0x80
times (256 - 64) db 0

; LDS layout (12,800 B):
;   +0x0000 (0):    BOOK_G1C_I32[2048]  (8192 B, low byte = signed i8)
;   +0x2000 (8192): G1_HIGH_U16[128]    (256 B)
;   +0x2100 (8448): G1_LOW_U16[16]      (32 B)
;   +0x2200 (8704): X_Q8[32][128]       (4096 B, row m_loc at 8704 + m_loc * 128)
%define LDS_X_Q8            8704

    R4_S_MOV_B32         2,  S_TTMP9                ; s2 = tgid
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=y, s[6:7]=w, s[8:9]=w_sc, s[10:11]=x_q8
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=x_sc, s[14:15]=tables, s16=M, s17=N
    R4_S_LOAD_B64        18, 0, 56                  ; s18=K, s19=packed_cfg
    R4_S_WAIT_KMCNT      0

    ; Unpack k_words -> s40, flags -> s41
    R4_S_MOV_B32_LIT     20, 0xFFFF
    R4_S_AND_B32         40, 19, 20                 ; s40 = k_words
    R4_S_LSHR_B32        41, 19, R_IMM(16)          ; s41 = flags (bit 0 = FUSE_CRELU2)

    ; Decompose tgid = mb * n_nb + nb, where n_nb = (N + 127) >> 7
    R4_S_MOV_B32_LIT     20, 127
    R4_S_ADD_CO_U32      42, 17, 20
    R4_S_LSHR_B32        42, 42, R_IMM(7)           ; s42 = n_nb
    R4_S_MOV_B32         43, R_IMM(0)               ; s43 = mb
    R4_S_MOV_B32         44, 2                      ; s44 = nb
.div_nb:
    R4_S_CMP_GE_U32      44, 42
    R4_S_CBRANCH_SCC0    .div_done
    R4_S_SUB_CO_U32      44, 44, 42
    R4_S_ADD_CO_U32      43, 43, R_IMM(1)
    R4_S_BRANCH          .div_nb
.div_done:

    ; Populate LDS tables: BOOK_I32@0, G1_HIGH@8192, G1_LOW@8448
    FD_LOAD_G1_TABLES_I32_LDS 14

    ; m_base = mb * 32 -> s45; m_rem = min(32, M - m_base) -> s46
    R4_S_LSHL_B32        45, 43, R_IMM(5)           ; s45 = m_base
    R4_S_CMP_LT_U32      45, 16
    R4_S_CBRANCH_SCC0    .exit
    R4_S_SUB_CO_U32      46, 16, 45
    R4_S_MOV_B32         20, R_IMM(32)
    FD_S_MIN_U32         46, 46, 20                 ; s46 = m_rem (1..32)

    ; Wave & lane geometry
    R4_V_AND_B32_E32     1,  R_IMM(31), 0           ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2,  R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 47, 2                    ; s47 = wave (0..7)

    ; n_base = nb * 128 + wave * 16 -> s48; lane row n = n_base + (lane & 15) -> v2
    R4_S_LSHL_B32        48, 44, R_IMM(7)
    R4_S_LSHL_B32        20, 47, R_IMM(4)
    R4_S_ADD_CO_U32      48, 48, 20                 ; s48 = n_base
    R4_V_AND_B32_E32     3,  R_IMM(15), 1           ; v3 = lane & 15 (0..15)
    R4_V_LSHRREV_B32_E32 4,  R_IMM(4),  1           ; v4 = half h = lane >> 4 (0 or 1)
    R4_V_ADD_NC_U32_E32  2,  48, 3                  ; v2 = n

    ; Safe wave base n_base_safe = (n_base < N) ? n_base : 0 -> s20
    R4_S_MOV_B32         20, 48
    R4_S_CMP_LT_U32      20, 17
    R4_S_CBRANCH_SCC1    .wb_ok
    R4_S_MOV_B32         20, R_IMM(0)
.wb_ok:
    ; Safe row index n_safe = (n < N) ? n : n_base_safe -> v5
    R4_V_CMP_GT_U32_E32  17, 2                      ; vcc = (N > n)
    R4_V_MOV_B32_E32     5,  20
    R4_V_CNDMASK_B32_E32 5,  R_VSRC(5), 2           ; v5 = n_safe (always in [n_base_safe, n_base_safe+15])

    ; Base pointer for n_base_safe: w_base_wave = w_i32 + (u64)n_base_safe * row_bytes -> s[50:51]
    R4_S_LSHL_B32        49, 40, R_IMM(2)           ; s49 = row_bytes = k_words * 4
    R4_S_MUL_HI_U32      21, 20, 49
    R4_S_MUL_I32         22, 20, 49
    R4_S_ADD_CO_U32      50, 6,  22
    R4_S_ADD_CO_CI_U32   51, 7,  21                 ; s[50:51] = w_base_wave
    ; Per-lane offset inside wave's 16 rows: (n_safe - n_base_safe) * row_bytes (0..15 * row_bytes)
    R4_V_MOV_B32_E32     7,  20
    R4_V_SUB_NC_U32_E32  6,  R_VSRC(5), 7           ; v6 = n_safe - n_base_safe (0..15)
    R4_V_MUL_LO_U32      6,  R_VSRC(6), 49          ; v6 = lane row byte offset from s[50:51]

    ; G = K / 128 -> s52; meta_wave_base = w_base_wave + G * 96 -> s[54:55]
    R4_S_LSHR_B32        52, 18, R_IMM(7)           ; s52 = G
    R4_S_MUL_I32         20, 52, R_IMM(3)
    R4_S_LSHL_B32        20, 20, R_IMM(5)
    R4_S_ADD_CO_U32      54, 50, 20
    R4_S_ADD_CO_CI_U32   55, 51, R_IMM(0)           ; s[54:55] = meta_wave_base

    ; Cooperative X_Q8 tile load geometry (256 threads * 16B = 4096B = 32 rows * 128B):
    ;   m_loc = tid >> 3 (0..31) -> v7
    ;   k_loc = (tid & 7) * 16   -> v8
    ;   x_lds_st = LDS_X_Q8 + tid * 16 -> v9
    ;   x_glob_off = m_loc * K + k_loc -> v10 (offset from x_q8 + m_base * K)
    R4_V_LSHRREV_B32_E32 7,  R_IMM(3),  0           ; v7 = m_loc (0..31)
    R4_V_AND_B32_E32     8,  R_IMM(7),  0
    R4_V_LSHLREV_B32_E32 8,  R_IMM(4),  8           ; v8 = k_loc (0, 16, ..., 112)
    R4_V_LSHLREV_B32_E32 9,  R_IMM(4),  0
    R4_S_MOV_B32_LIT     20, LDS_X_Q8
    R4_V_ADD_NC_U32_E32  9,  20, 9                  ; v9 = LDS_X_Q8 + tid * 16
    R4_V_MUL_LO_U32      10, R_VSRC(7), 18          ; m_loc * K
    R4_V_ADD_NC_U32_E32  10, R_VSRC(10), 8          ; v10 = m_loc * K + k_loc
    ; Advance x_q8 (s[10:11]) += m_base * K
    R4_S_MUL_I32         20, 45, 18
    FD_S_ADD64_U32       10, 20

    ; LDS read base for WMMA A operand (M-tile 0 at +0, M-tile 1 at +2048):
    ;   v11 = LDS_X_Q8 + (lane & 15) * 128 + h * 8
    R4_V_LSHLREV_B32_E32 11, R_IMM(7),  3           ; (lane & 15) * 128
    R4_V_LSHLREV_B32_E32 12, R_IMM(3),  4           ; h * 8
    R4_V_ADD_NC_U32_E32  11, R_VSRC(11), 12
    R4_S_MOV_B32_LIT     20, LDS_X_Q8
    R4_V_ADD_NC_U32_E32  11, 20, 11                 ; v11 = A0 LDS read base (for sub16=0)

    ; Precompute h * 4 (v12 = H-word byte offset), h * 2 (v13 = L-u16 byte offset), h * 8 (v14 = mask16 shift)
    R4_V_LSHLREV_B32_E32 12, R_IMM(2),  4           ; v12 = h * 4
    R4_V_LSHLREV_B32_E32 13, R_IMM(1),  4           ; v13 = h * 2
    R4_V_LSHLREV_B32_E32 14, R_IMM(3),  4           ; v14 = h * 8

    ; Precompute per-lane H-base = v6 + h*4 -> v15, L-base = v6 + 64 + h*2 -> v16
    R4_V_ADD_NC_U32_E32  15, R_VSRC(6), 12
    R4_V_ADD_NC_U32_E32  16, R_IMM(64), 6
    R4_V_ADD_NC_U32_E32  16, R_VSRC(16), 13

    ; Permute selectors for packing 4 bytes into 1 u32
    R4_S_MOV_B32_LIT     56, 0x00000400
    R4_S_MOV_B32_LIT     57, 0x05040100

    ; Zero WMMA i32 accumulators: v64..v71 (M-tile 0), v72..v79 (M-tile 1)
%assign _r 64
%rep 16
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    ; ========================================================================
    ; Outer K-Group Loop: g = 0 .. G - 1
    ; ========================================================================
    R4_S_MOV_B32         58, R_IMM(0)               ; s58 = g
.g_loop:
    ; Step 1: Cooperative load X_Q8[m_base..+31, g*128..+127] -> LDS_X_Q8
    R4_S_LSHL_B32        20, 58, R_IMM(7)           ; g * 128
    R4_S_ADD_CO_U32      22, 10, 20
    R4_S_ADD_CO_CI_U32   23, 11, R_IMM(0)
    R4_V_MOV_B32_E32     24, R_IMM(0)
    R4_V_MOV_B32_E32     25, R_IMM(0)
    R4_V_MOV_B32_E32     26, R_IMM(0)
    R4_V_MOV_B32_E32     27, R_IMM(0)
    R4_V_CMP_GT_U32_E32  46, 7                      ; m_rem > m_loc ?
    R4_S_AND_SAVEEXEC_B32 24, S_VCC_LO
    R4_GLOBAL_LOAD_B128  24, 10, 22, 0
    R4_S_MOV_B32         S_EXEC_LO, 24

    ; Step 2: Load per-lane meta_u16 for group g from meta_wave_base + g*2 + v6
    R4_S_LSHL_B32        20, 58, R_IMM(1)           ; g * 2
    R4_S_ADD_CO_U32      26, 54, 20
    R4_S_ADD_CO_CI_U32   27, 55, R_IMM(0)
    R4_GLOBAL_LOAD_U16   17, 6,  26, 0              ; v17 = meta_u16

    R4_S_WAIT_LOADCNT    0
    R4_DS_STORE_B128     9,  24, 0                  ; store X_Q8 to LDS
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Unpack per-lane meta_u16 (v17):
    ;   v18 = book_base_bytes = (meta & 15) << 9
    ;   v19 = c_hi_bytes      = ((meta >> 12) & 15) << 4
    ;   v20 = c_lo_val        = G1_LOW[(meta >> 4) & 15]
    ;   v21 = c_mid           = (meta >> 8) & 15
    R4_V_AND_B32_E32     18, R_IMM(15), 17
    R4_V_LSHLREV_B32_E32 18, R_IMM(9),  18          ; v18 = book_base_bytes
    R4_V_BFE_U32         19, R_VSRC(17), R_IMM(12), R_IMM(4)
    R4_V_LSHLREV_B32_E32 19, R_IMM(4),  19          ; v19 = c_hi * 16
    R4_V_BFE_U32         20, R_VSRC(17), R_IMM(4),  R_IMM(4)
    R4_V_LSHLREV_B32_E32 20, R_IMM(1),  20          ; c_lo * 2
    R4_DS_LOAD_U16       20, 20, 8448               ; v20 = g1_low[c_lo]
    R4_V_BFE_U32         21, R_VSRC(17), R_IMM(8),  R_IMM(4) ; v21 = c_mid

    ; Compute blk_wave_base = w_base_wave + g * 96 -> s[28:29]
    R4_S_MUL_I32         20, 58, R_IMM(3)
    R4_S_LSHL_B32        20, 20, R_IMM(5)
    R4_S_ADD_CO_U32      28, 50, 20
    R4_S_ADD_CO_CI_U32   29, 51, R_IMM(0)

    R4_S_WAIT_DSCNT      0                          ; v20 = g1_low ready

    ; Step 3: Inner loop over sub16 = 0 .. 7 (16 K-elements per step -> 2 WMMAs)
    R4_S_MOV_B32         59, R_IMM(0)               ; s59 = sub16 (0..7)
.sub_loop:
    ; Load H word (u32, 8 nibbles) and L half-word (u16, 8 2-bit pairs)
    R4_S_LSHL_B32        20, 59, R_IMM(3)           ; sub16 * 8
    R4_S_ADD_CO_U32      30, 28, 20
    R4_S_ADD_CO_CI_U32   31, 29, R_IMM(0)
    R4_GLOBAL_LOAD_B32   22, 15, 30, 0              ; v22 = h_word (8 q4)

    R4_S_LSHL_B32        20, 59, R_IMM(2)           ; sub16 * 4
    R4_S_ADD_CO_U32      30, 28, 20
    R4_S_ADD_CO_CI_U32   31, 29, R_IMM(0)
    R4_GLOBAL_LOAD_U16   23, 16, 30, 0              ; v23 = l_half (8 l2)

    ; Load A0 (and A1 if m_rem > 16) from LDS_X_Q8 at v11 + sub16 * 16
    R4_S_LSHL_B32        20, 59, R_IMM(4)           ; sub16 * 16
    R4_V_ADD_NC_U32_E32  24, 20, 11
    R4_DS_LOAD_B64       36, 24, 0                  ; v[36:37] = A0
    R4_S_CMP_LT_U32      R_IMM(16), 46
    R4_S_CBRANCH_SCC0    .no_a1
    R4_DS_LOAD_B64       38, 24, 2048               ; v[38:39] = A1
.no_a1:

    ; Compute mask8 for (sub16, h): g1_high[c_hi*8 + sub16] ^ g1_low ^ inv
    R4_S_LSHL_B32        20, 59, R_IMM(1)           ; sub16 * 2
    R4_V_ADD_NC_U32_E32  25, 20, 19
    R4_DS_LOAD_U16       26, 25, 8192               ; v26 = g1_high
    R4_S_OR_B32          20, 59, R_IMM(8)           ; 8 | sub16
    R4_V_AND_B32_E32     27, 20, 21                 ; c_mid & (8 | sub16)
    R4_V_LSHRREV_B32_E32 28, R_IMM(2), 27
    R4_V_XOR_B32_E32     27, R_VSRC(28), 27
    R4_V_LSHRREV_B32_E32 28, R_IMM(1), 27
    R4_V_XOR_B32_E32     27, R_VSRC(28), 27
    R4_V_AND_B32_E32     27, R_IMM(1), 27
    R4_V_SUB_NC_U32_E32  27, R_IMM(0), 27           ; inv mask

    R4_S_WAIT_LOADCNT_DSCNT 0

    R4_V_XOR_B32_E32     26, R_VSRC(26), 20
    R4_V_XOR_B32_E32     26, R_VSRC(26), 27
    R4_V_LSHRREV_B32_E32 26, R_VSRC(14), 26         ; v26 = mask8 (low 8 bits)

    ; Decode 8 i8 weights from BOOK_G1C_I32 -> v40..v47, pack into B = v[34:35]
%assign _j 0
%rep 8
    R4_V_BFE_U32         27, R_VSRC(26), R_IMM(_j), R_IMM(1)
    R4_V_LSHLREV_B32_E32 27, R_IMM(8),   27
    R4_V_BFE_U32         28, R_VSRC(23), R_IMM(_j * 2), R_IMM(2)
    R4_V_LSHLREV_B32_E32 28, R_IMM(6),   28
    R4_V_BFE_U32         29, R_VSRC(22), R_IMM(_j * 4), R_IMM(4)
    R4_V_LSHLREV_B32_E32 29, R_IMM(2),   29
    R4_V_OR_B32_E32      27, R_VSRC(27), 28
    R4_V_OR_B32_E32      27, R_VSRC(27), 29
    R4_V_OR_B32_E32      27, R_VSRC(18), 27
    R4_DS_LOAD_B32       (40 + _j), 27, 0
%assign _j (_j + 1)
%endrep
    R4_S_WAIT_DSCNT      0

    ; Pack v40..v43 -> v34 (B.lo), v44..v47 -> v35 (B.hi)
    R4_V_PERM_B32        30, R_VSRC(41), R_VSRC(40), 56
    R4_V_PERM_B32        31, R_VSRC(43), R_VSRC(42), 56
    R4_V_PERM_B32        34, R_VSRC(31), R_VSRC(30), 57
    R4_V_PERM_B32        30, R_VSRC(45), R_VSRC(44), 56
    R4_V_PERM_B32        31, R_VSRC(47), R_VSRC(46), 56
    R4_V_PERM_B32        35, R_VSRC(31), R_VSRC(30), 57

    ; Issue INT8 WMMA for M-tile 0 (and M-tile 1 if m_rem > 16)
    FD_V_WMMA_I32_16X16X16_I8 64, R_VSRC(36), R_VSRC(34), R_VSRC(64)
    R4_S_CMP_LT_U32      R_IMM(16), 46
    R4_S_CBRANCH_SCC0    .sub_next
    FD_V_WMMA_I32_16X16X16_I8 72, R_VSRC(38), R_VSRC(34), R_VSRC(72)
.sub_next:
    R4_S_ADD_CO_U32      59, 59, R_IMM(1)
    R4_S_CMP_LT_U32      59, R_IMM(8)
    R4_S_CBRANCH_SCC1    .sub_loop

    R4_S_BARRIER
    R4_S_ADD_CO_U32      58, 58, R_IMM(1)
    R4_S_CMP_LT_U32      58, 52
    R4_S_CBRANCH_SCC1    .g_loop

    ; ========================================================================
    ; Epilogue: scale by w_sc[n] * x_sc[m], optional crelu2, coalesced store
    ;   Lane l holds col n = v2, rows m = m_base + (h*8 + r) for M-tile 0,
    ;   and m_base + 16 + (h*8 + r) for M-tile 1.
    ; ========================================================================
    ; Load w_sc[n_safe] -> v20
    R4_V_LSHLREV_B32_E32 21, R_IMM(2), 5            ; n_safe * 4
    R4_GLOBAL_LOAD_B32   20, 21, 8, 0               ; v20 = w_sc[n]

    ; Advance x_sc (s[12:13]) += m_base * 4
    R4_S_LSHL_B32        20, 45, R_IMM(2)
    FD_S_ADD64_U32       12, 20

    ; Advance y_f32 (s[4:5]) += m_base * N * 4; y_row_stride = N * 4 -> s60
    R4_S_LSHL_B32        60, 17, R_IMM(2)           ; s60 = N * 4
    R4_S_MUL_HI_U32      21, 45, 60
    R4_S_MUL_I32         20, 45, 60
    R4_S_ADD_CO_U32      4,  4,  20
    R4_S_ADD_CO_CI_U32   5,  5,  21

    ; Prepare crelu2 constants in s61..s65
    R4_S_MOV_B32_LIT     61, 0xBE38AA3B
    R4_S_MOV_B32_LIT     62, 0x41800000
    R4_S_MOV_B32_LIT     63, 0x3D800000
    R4_S_MOV_B32_LIT     64, 0x00007FFF
    R4_S_MOV_B32_LIT     65, 0xFFFF0000

    ; Mask out lanes with n >= N permanently for epilogue stores
    R4_V_CMP_GT_U32_E32  17, 2                      ; N > n ?
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .exit

    R4_S_WAIT_LOADCNT    0                          ; v20 = w_sc[n] ready

    ; v22 = (h * 8) (row base within 16-row tile); v23 = n * 4 (col byte offset in row)
    R4_V_LSHLREV_B32_E32 22, R_IMM(3), 4            ; v22 = h * 8 (0 or 8)
    R4_V_LSHLREV_B32_E32 23, R_IMM(2), 2            ; v23 = n * 4

%macro EP_STORE_TILE 2                              ; acc_base_vgpr, m_tile_off (0 or 16)
%assign _r 0
%rep 8
    R4_V_ADD_NC_U32_E32  24, R_IMM((%2) + _r), 22   ; v24 = m_loc (0..31)
    R4_V_CMP_GT_U32_E32  46, 24                     ; m_rem > m_loc ?
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .ep_skip_%2_%[_r]
    R4_V_LSHLREV_B32_E32 25, R_IMM(2), 24
    R4_GLOBAL_LOAD_B32   26, 25, 12, 0              ; v26 = x_sc[m_base + m_loc]
    R4_V_CVT_F32_I32_E32 ((%1) + _r), R_VSRC((%1) + _r)
    R4_S_WAIT_LOADCNT    0
    R4_V_MUL_F32_E32     26, R_VSRC(26), 20         ; x_sc * w_sc
    R4_V_MUL_F32_E32     ((%1) + _r), R_VSRC((%1) + _r), 26
    R4_S_BITCMP1_B32     41, R_IMM(0)
    R4_S_CBRANCH_SCC0    .ep_noc_%2_%[_r]
    FD_CLAMPED_RELU2_F32 ((%1) + _r), 27, 28, 61, 62, 63, 64, 65
.ep_noc_%2_%[_r]:
    R4_V_MUL_LO_U32      25, R_VSRC(24), 60         ; m_loc * N * 4
    R4_V_ADD_NC_U32_E32  25, R_VSRC(25), 23         ; + n * 4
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

.exit:
    R4_S_ENDPGM
