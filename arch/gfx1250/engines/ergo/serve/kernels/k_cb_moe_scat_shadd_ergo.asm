; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; serve/kernels/k_cb_moe_scat_shadd_ergo.asm - expert scatter + the token-parallel shared expert's normed rows
;
; Replaces k_cb_ergo_moe_norm_scatter_y16_ergo -> k_cb_ergo_norm_add_bf16_rows:
;   out[m] = bf16_rne( sum_k w[m, k] * RMSNorm(y[slot]) * exp_norm[e]  +  RMSNorm(sh[m - r0]) * sh_norm )
; over the routes k = 0..7 with slot = tok_tile_slot[m, k] >= 0, e = topk_ids[m, k]; the shared term is there for
; r0 <= m < r0 + n. RMSNorm(v) = v * rsqrt(mean(v^2) + eps). The sum stays F32 until the end (the pair above rounds the
; routed sum to BF16 before the addition).
;
; One workgroup of 8 waves a row; thread t owns columns 4t + 1024 i + 0..3, i = 0..7. Up to ROUTES routes are loaded at
; once (rows and norm vectors) and share one barrier; rows with more routes take more rounds.
;
; Kernarg (80 B):
;   +0x00 out bf16[M, 8192]   +0x08 y bf16[tiles * BM, 8192]   +0x10 tok_tile_slot i32[M, 8]   +0x18 topk_weights f32[M, 8]
;   +0x20 exp_norm f32[64, 8192]   +0x28 topk_ids i32[M, 8] (local expert)
;   +0x30 u32 M   +0x34 f32 eps   +0x38 u32 r0   +0x3C u32 n
;   +0x40 sh bf16[n, 8192]    +0x48 sh_norm f32[8192]
; Launch: block_x = 256, grid_x = M * 256, lds_bytes = 256
; ============================================================================
bits 64
%include "gfx1250_ext.inc"

%ifndef ROUTES
%define ROUTES 3
%endif
%define X(r)    (24 + 16 * (r))             ; bf16 row, 8 x 2 VGPRs
%define N(r)    (24 + 16 * ROUTES + 32 * (r))   ; norm vector, 8 x 4
%define ACC     (24 + 48 * ROUTES)
%define TMP     (ACC + 32)                  ; 5 a route: 4 columns, sum of squares
%define VGPRS   (TMP + 5 * ROUTES)
%if VGPRS > 256
%error at most 3 routes a round
%endif

%define S_OUT   4
%define S_Y     6
%define S_SLOT  8
%define S_W     10
%define S_EN    12
%define S_IDS   14
%define S_M     16
%define S_EPS   17
%define S_R0    18
%define S_N     19
%define S_SH    20
%define S_SHN   22
%define S_MASK  24                          ; routes left; bit 8 = the shared row
%define S_LDSB  25                          ; LDS half of this round: 0, 128
%define S_K     26
%define S_AX(r) (32 + 4 * (r))
%define S_AN(r) (34 + 4 * (r))
%define S_WT(r) (56 + (r))

%macro ADDR64 3
    R4_S_ADD_CO_U32      %1, %2, %3
    R4_S_ADD_CO_CI_U32   (%1 + 1), (%2 + 1), R_IMM(0)
%endmacro
%macro EXPAND 3                             ; f32 v[%1 .. + 3] = the 4 columns of piece %3 of X row %2
    R4_V_LSHLREV_B32_E32 (%1), R_IMM(16), (%2 + 2 * %3)
    G1250_V_AND_B32_E32  (%1 + 1), S_LIT32, (%2 + 2 * %3), 0xffff0000
    R4_V_LSHLREV_B32_E32 (%1 + 2), R_IMM(16), (%2 + 2 * %3 + 1)
    G1250_V_AND_B32_E32  (%1 + 3), S_LIT32, (%2 + 2 * %3 + 1), 0xffff0000
%endmacro

    G1250_KERNEL_DESC_FULL 256, 0, 80, (0xE00F0000 | ((VGPRS - 1) / 16)), 0x84, (PREF_UNITS << 4), 0x0408, 0
_code:
    G1250_S_MOV_B64      64, R_IMM(0)
    G1250_V_NOP
    R4_S_MOV_B32         2, S_TTMP9
    R4_S_LOAD_B256       4, 0, 0
    R4_S_LOAD_B256       12, 0, 32
    R4_S_LOAD_B128       S_SH, 0, 64                ; sh, sh_norm
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0             ; tid * 16 (f32 b128 offset)
    R4_V_LSHLREV_B32_E32 2, R_IMM(3), 0             ; tid * 8  (bf16 b64 offset)
    R4_V_AND_B32_E32     3, R_IMM(31), 0
    R4_V_LSHRREV_B32_E32 12, R_IMM(5), 0
    R4_V_LSHLREV_B32_E32 12, R_IMM(2), 12           ; wave * 4
    R4_V_MOV_B32_E32     13, R_IMM(0)
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 3             ; lane * 4
    %assign _i 0
    %rep 32
    R4_V_MOV_B32_E32     (ACC + _i), R_IMM(0)
    %assign _i _i + 1
    %endrep
    R4_S_WAIT_KMCNT      0
    R4_S_LSHL_B32        28, 2, R_IMM(5)
    ADDR64               S_SLOT, S_SLOT, 28
    ADDR64               S_W, S_W, 28
    ADDR64               S_IDS, S_IDS, 28
    R4_S_MOV_B32_LIT     S_EXEC_LO, 0xFF
    G1250_S_WAIT_ALU     0x0f9f
    R4_GLOBAL_LOAD_B32   4, 3, S_SLOT, 0
    R4_GLOBAL_LOAD_B32   5, 3, S_W, 0
    R4_GLOBAL_LOAD_B32   6, 3, S_IDS, 0
    R4_S_LSHL_B32        28, 2, R_IMM(14)
    ADDR64               S_OUT, S_OUT, 28
    R4_S_SUB_CO_U32      29, 2, S_R0                ; row of sh
    R4_S_LSHL_B32        28, 29, R_IMM(14)
    ADDR64               S_SH, S_SH, 28
    R4_S_MOV_B32         S_LDSB, R_IMM(0)
    R4_S_MOV_B32_LIT     46, 0x39000000             ; 1 / 8192
    R4_S_MOV_B32_LIT     47, 256
    R4_S_CMP_LT_U32      29, S_N
    G1250_S_CSELECT_B32  47, 47, R_IMM(0)
    R4_S_WAIT_LOADCNT    0
    G1250_V_CMP_GT_I32_E32 R_IMM(0), 4              ; negative slot: not local
    R4_S_MOV_B32         S_EXEC_LO, R_NEG(1)
    R4_S_MOV_B32_LIT     28, 0xFF
    R4_S_XOR_B32         S_MASK, S_VCC_LO, 28
    R4_S_OR_B32          S_MASK, S_MASK, 47
.round:
    G1250_S_BCNT1_I32_B32 28, S_MASK
    %assign _n ROUTES
    %rep ROUTES - 1
    R4_S_CMP_GE_U32      28, R_IMM(_n)
    R4_S_CBRANCH_SCC1    .go %+ _n
    %assign _n _n - 1
    %endrep
    R4_S_CMP_EQ_U32      28, R_IMM(0)
    R4_S_CBRANCH_SCC1    .out

%macro ROUND 1                              ; the next %1 routes
    %assign _r 0
    %rep %1
    G1250_ENC_SOP1       0x08, S_K, S_MASK, 0       ; s_ctz_i32_b32
    R4_S_SUB_CO_U32      28, S_MASK, R_IMM(1)
    R4_S_AND_B32         S_MASK, S_MASK, 28
    R4_S_CMP_EQ_U32      S_K, R_IMM(8)
    R4_S_CBRANCH_SCC1    %%sh %+ _r
    G1250_V_READLANE_B32 28, R_VSRC(4), S_K
    G1250_V_READLANE_B32 S_WT(_r), R_VSRC(5), S_K
    G1250_V_READLANE_B32 30, R_VSRC(6), S_K
    R4_S_LSHR_B32        29, 28, R_IMM(18)
    R4_S_LSHL_B32        28, 28, R_IMM(14)
    R4_S_ADD_CO_U32      S_AX(_r), S_Y, 28
    R4_S_ADD_CO_CI_U32   (S_AX(_r) + 1), (S_Y + 1), 29
    R4_S_LSHL_B32        30, 30, R_IMM(15)
    ADDR64               S_AN(_r), S_EN, 30
    R4_S_BRANCH          %%ok %+ _r
%%sh %+ _r:
    R4_S_MOV_B32         S_AX(_r), S_SH
    R4_S_MOV_B32         (S_AX(_r) + 1), (S_SH + 1)
    R4_S_MOV_B32         S_AN(_r), S_SHN
    R4_S_MOV_B32         (S_AN(_r) + 1), (S_SHN + 1)
    R4_S_MOV_B32         S_WT(_r), R_F1
%%ok %+ _r:
    %assign _r _r + 1
    %endrep
    G1250_S_WAIT_ALU     0x0f9f                     ; the round before has read the registers the loads overwrite
    %assign _r 0
    %rep %1
    %assign _i 0
    %rep 8
    R4_GLOBAL_LOAD_B64   (X(_r) + 2 * _i), 2, S_AX(_r), (2048 * _i)
    %assign _i _i + 1
    %endrep
    %assign _r _r + 1
    %endrep
    %assign _r 0
    %rep %1
    %assign _i 0
    %rep 8
    R4_GLOBAL_LOAD_B128  (N(_r) + 4 * _i), 1, S_AN(_r), (4096 * _i)
    %assign _i _i + 1
    %endrep
    %assign _r _r + 1
    %endrep
    R4_S_WAIT_LOADCNT    (8 * %1)
    ; sum of squares of the thread's 32 columns, then of the wave's
    %assign _r 0
    %rep %1
    R4_V_MOV_B32_E32     (TMP + 5 * _r + 4), R_IMM(0)
    %assign _r _r + 1
    %endrep
    %assign _i 0
    %rep 8
    %assign _r 0
    %rep %1
    EXPAND (TMP + 5 * _r), X(_r), _i
    %assign _r _r + 1
    %endrep
    %assign _j 0
    %rep 4
    %assign _r 0
    %rep %1
    R4_V_FMAC_F32_E32    (TMP + 5 * _r + 4), R_VSRC(TMP + 5 * _r + _j), (TMP + 5 * _r + _j)
    %assign _r _r + 1
    %endrep
    %assign _j _j + 1
    %endrep
    %assign _i _i + 1
    %endrep
    %assign _x 0
    %rep 4
    %assign _r 0
    %rep %1
    %if _x == 0
    R4_V_ADD_F32_DPP     (TMP + 5 * _r + 4), (TMP + 5 * _r + 4), (TMP + 5 * _r + 4), 0x00B1   ; lane ^ 1
    %elif _x == 1
    R4_V_ADD_F32_DPP     (TMP + 5 * _r + 4), (TMP + 5 * _r + 4), (TMP + 5 * _r + 4), 0x004E   ; lane ^ 2
    %elif _x == 2
    R4_V_ADD_F32_DPP     (TMP + 5 * _r + 4), (TMP + 5 * _r + 4), (TMP + 5 * _r + 4), 0x0164   ; lane ^ 4
    %else
    R4_V_ADD_F32_DPP     (TMP + 5 * _r + 4), (TMP + 5 * _r + 4), (TMP + 5 * _r + 4), 0x0168   ; lane ^ 8
    %endif
    %assign _r _r + 1
    %endrep
    %assign _x _x + 1
    %endrep
    %assign _r 0
    %rep %1
    G1250_V_PERMLANEX16_B32 (TMP + 5 * _r), R_VSRC(TMP + 5 * _r + 4), R_IMM(0), R_IMM(0) ; lane 16 (0) for lane 0 (16)
    %assign _r _r + 1
    %endrep
    %assign _r 0
    %rep %1
    R4_V_ADD_F32_E32     (TMP + 5 * _r + 4), R_VSRC(TMP + 5 * _r + 4), (TMP + 5 * _r)
    %assign _r _r + 1
    %endrep
    R4_V_ADD_NC_U32_E32  14, S_LDSB, 12
    R4_V_MOV_B32_E32     15, S_LDSB
    R4_S_MOV_B32         S_EXEC_LO, R_IMM(1)
    G1250_S_WAIT_ALU     0x0f9f
    %assign _r 0
    %rep %1
    R4_DS_STORE_B32      14, (TMP + 5 * _r + 4), (32 * _r)
    %assign _r _r + 1
    %endrep
    R4_S_MOV_B32         S_EXEC_LO, R_NEG(1)
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
    G1250_S_WAIT_ALU     0x0f9f
    ; the row's sum: v[16 ..] = the 8 waves' of one route
    %assign _r 0
    %rep %1
    R4_DS_LOAD_B128      16, 15, (32 * _r)
    R4_DS_LOAD_B128      20, 15, (32 * _r + 16)
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     20, R_VSRC(20), 21
    R4_V_ADD_F32_E32     22, R_VSRC(22), 23
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    R4_V_ADD_F32_E32     20, R_VSRC(20), 22
    R4_V_ADD_F32_E32     16, R_VSRC(16), 20
    R4_V_MUL_F32_E32     16, 46, 16
    R4_V_ADD_F32_E32     16, S_EPS, 16
    R4_V_RSQ_F32_E32     16, R_VSRC(16)
    R4_V_MUL_F32_E32     (TMP + 5 * _r + 4), S_WT(_r), 16
    G1250_S_WAIT_ALU     0x0f9f
    %assign _r _r + 1
    %endrep
    G1250_S_XOR_B32      S_LDSB, S_LDSB, S_LIT32, 128
    R4_S_WAIT_LOADCNT    0
    %assign _r 0
    %rep %1
    %assign _i 0
    %rep 8
    EXPAND (TMP + 5 * _r), X(_r), _i
    %assign _j 0
    %rep 4
    R4_V_MUL_F32_E32     (N(_r) + 4 * _i + _j), R_VSRC(TMP + 5 * _r + _j), (N(_r) + 4 * _i + _j)
    %assign _j _j + 1
    %endrep
    %assign _j 0
    %rep 4
    R4_V_FMAC_F32_E32    (ACC + 4 * _i + _j), R_VSRC(N(_r) + 4 * _i + _j), (TMP + 5 * _r + 4)
    %assign _j _j + 1
    %endrep
    %assign _i _i + 1
    %endrep
    %assign _r _r + 1
    %endrep
    R4_S_BRANCH          .round
%endmacro
    ROUND 1
    %assign _n 2
    %rep ROUTES - 1
.go %+ _n:
    ROUND _n
    %assign _n _n + 1
    %endrep

.out:
    %assign _j 0
    %rep 16
    G1250_V_CVT_PK_BF16_F32 (ACC + _j), R_VSRC(ACC + 2 * _j), R_VSRC(ACC + 2 * _j + 1)
    %assign _j _j + 1
    %endrep
    G1250_S_WAIT_ALU     0x0f9f
    %assign _i 0
    %rep 8
    G1250_GLOBAL_STORE_B64 2, (ACC + 2 * _i), S_OUT, (2048 * _i)
    %assign _i _i + 1
    %endrep
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
_code_end:
PREF_UNITS equ ((_code_end - _code + 127) / 128)
    times 1024 dd 0xBF800000
