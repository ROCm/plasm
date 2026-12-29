; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_gdp3_step.asm - RDNA4 (gfx1201) Fused GDP-3
;   Linear-Attention Decode Step (B=1..4 with optional per-step MTP3 snapshots)
;
; 1 WG = 128 threads/head (grid_x = n_heads*128, LDS = 3584B). S_mat[128,64] stays
; in v32..v95 across all rows r=0..rows-1: Conv1D(k=4)+SiLU -> L2-norm q_hat/k_hat ->
; exp(g) decay -> 3 sequential Householder updates -> y = S^T q_hat -> gated RMSNorm
; (group=64, eps=1e-5) -> optional snap_S[r] & conv snapshots for MTP3 rollback.
;
; Kernarg (176B = 0xB0):
;   +0x00 q_in, +0x08 k_in, +0x10 v_in, +0x18 gate_in, +0x20 decay_logit, +0x28 beta_logit
;   +0x30 q_conv_w, +0x38 k_conv_w, +0x40 v_conv_w, +0x48 q_conv_st, +0x50 k_conv_st, +0x58 v_conv_st
;   +0x60 S_mat, +0x68 A_log, +0x70 dt_bias, +0x78 o_norm, +0x80 out_f32
;   +0x88 snap_S, +0x90 snap_q_conv, +0x98 snap_k_conv, +0xA0 snap_v_conv (0 = skip)
;   +0xA8 u32 rows (1..4), +0xAC u32 n_heads (12|20|24|40), +0xB0 f32 decay_lb (0 => -1e30f)
; LDS: +0x000 q_hat(512B), +0x200 k_hat(1536B), +0x800 v_conv(768B), +0xB00 red(512B), +0xD00 wave_red(16B)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"

RDNA4_KERNEL_DESC 256, 192, 3584, 96, 0, 0x80
times (256 - 64) db 0

; Local GFX12 DS_LOAD_B128 macro (verified via llvm-mc --mcpu=gfx1201)
%macro M5_DS_LOAD_B128 3
    dd (0xDBFC0000 | ((%3) & 0xFFFF))
    dd ((((%1) & 0xFF) << 24) | ((%2) & 0xFF))
%endmacro

; Helper: add 32-bit unsigned SGPR %3 to 64-bit SGPR pair [%1:%1+1]
%macro S_ADD64_U32 3
    R4_S_ADD_CO_U32      %1, %1, %3
    R4_S_ADD_CO_CI_U32   (%1 + 1), (%1 + 1), R_IMM(0)
%endmacro

; Helper: SiLU(v%1) -> v%1 (uses v%2 scratch)
%macro SILU_V 2
    R4_V_MUL_F32_LIT     %2, 0xBFB8AA3B, %1         ; -x * log2(e)
    R4_V_EXP_F32_E32     %2, R_VSRC(%2)             ; exp(-x)
    R4_V_ADD_F32_E32     %2, R_F1, %2               ; 1 + exp(-x)
    R4_V_RCP_F32_E32     %2, R_VSRC(%2)             ; sigmoid(x)
    R4_V_MUL_F32_E32     %1, R_VSRC(%1), %2         ; x * sigmoid(x)
%endmacro

; Helper: 128-thread sum of v%1 -> v%2 using Wave32 DPP + 1x DS_LOAD_B128
; Uses v%3, v24..v27, s50 scratch; all 128 threads must participate
%macro SUM_128_F32 4
    R4_V_MOV_B32_E32     %2, R_VSRC(%1)
    R4_WAVE32_SUM_F32    %2, %3
    R4_V_AND_B32_E32     %3, R_IMM(31), 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), %3
    R4_S_AND_SAVEEXEC_B32 50, S_VCC_LO
    R4_DS_STORE_B32      7, %2, 0xD00
    R4_S_MOV_B32         S_EXEC_LO, 50
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
    M5_DS_LOAD_B128      24, 8, 0xD00
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     24, R_VSRC(24), 25
    R4_V_ADD_F32_E32     26, R_VSRC(26), 27
    R4_V_ADD_F32_E32     %2, R_VSRC(24), 26
    R4_S_BARRIER
%endmacro

; ============================================================================
; Prologue & Constant Setup
; ============================================================================
    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = h (0..n_heads-1)
    R4_S_LOAD_B64        4, 0, 0xA8                 ; s4 = rows, s5 = n_heads
    R4_S_LOAD_B64        6, 0, 0x60                 ; s[6:7] = S_mat
    R4_S_LOAD_B128       8, 0, 0x68                 ; s[8:9] = A_log, s[10:11] = dt_bias
    R4_S_WAIT_KMCNT      0

    ; Thread coordinates (v0..v9 live for entire kernel)
    R4_V_AND_B32_E32     1, R_IMM(63), 0            ; v1 = dv (0..63)
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 1             ; v2 = dv * 4
    R4_V_LSHRREV_B32_E32 3, R_IMM(6), 0             ; v3 = half (0 or 1)
    R4_V_READFIRSTLANE_B32 3, 3                     ; s3 = half (uniform per wave)
    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 0             ; v4 = tid * 4
    R4_V_LSHLREV_B32_E32 5, R_IMM(3), 0             ; v5 = tid * 8  (BF16[4] conv_w)
    R4_V_ADD_NC_U32_E32  6, R_VSRC(4), 5            ; v6 = tid * 12 (F32[3] conv_st)
    R4_V_LSHRREV_B32_E32 7, R_IMM(5), 0             ; wave_id (0..3)
    R4_V_LSHLREV_B32_E32 7, R_IMM(2), 7             ; v7 = wave_id * 4
    R4_S_LSHL_B32        15, 3, R_IMM(8)            ; s15 = half * 256
    R4_V_MOV_B32_E32     9, 15                      ; v9 = half * 256 (LDS base for ds_load_b128)
    R4_V_MOV_B32_E32     8, R_IMM(0)                ; v8 = 0 constant

    R4_S_MOV_B32_LIT     52, 0xFFFF0000             ; s52 = BF16 hi mask

    ; Compute s12 = -exp(bf16(A_log[h])), s13 = bf16(dt_bias[h])
    R4_S_LSHL_B32        16, 2, R_IMM(1)            ; h * 2
    S_ADD64_U32          8, 8, 16
    S_ADD64_U32          10, 10, 16
    R4_GLOBAL_LOAD_U16   10, 8, 8, 0                ; A_log[h]
    R4_GLOBAL_LOAD_U16   11, 8, 10, 0               ; dt_bias[h]
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 10, R_IMM(16), 10
    R4_V_LSHLREV_B32_E32 11, R_IMM(16), 11
    R4_V_MUL_F32_LIT     10, 0x3FB8AA3B, 10         ; A_log * log2(e)
    R4_V_EXP_F32_E32     10, R_VSRC(10)             ; exp(A_log)
    R4_V_MUL_F32_E32     10, R_FN1, 10              ; -exp(A_log)
    R4_V_READFIRSTLANE_B32 12, 10                   ; s12 = -exp(A_log[h])
    R4_V_READFIRSTLANE_B32 13, 11                   ; s13 = dt_bias[h]

    ; Advance S_mat (s[6:7]) to head h + half * 16384
    R4_S_LSHL_B32        16, 2, R_IMM(15)           ; h * 32768
    R4_S_LSHL_B32        17, 3, R_IMM(14)           ; half * 16384
    R4_S_ADD_CO_U32      16, 16, 17
    S_ADD64_U32          6, 6, 16

    ; Load S_mat[h, half*64 + 0..63, dv] ONCE into v32..v95
%assign _j 0
%rep 64
    R4_GLOBAL_LOAD_B32   (32 + _j), 2, 6, (_j * 256)
%assign _j (_j + 1)
%endrep
    R4_S_WAIT_LOADCNT    0

    ; Main token loop: s14 = r = 0 .. rows-1
    R4_S_MOV_B32         14, R_IMM(0)
.tok_lp:
    ; s15 = r * n_heads + h (head index for row r)
    R4_S_MUL_I32         15, 14, 5
    R4_S_ADD_CO_U32      15, 15, 2

; ============================================================================
; 1. Q: Conv1D (k=4) + SiLU + L2-norm (scale = 1/sqrt(128)) -> LDS[0x000]
; ============================================================================
    R4_S_LOAD_B64        20, 0, 0x00                ; s[20:21] = q_in
    R4_S_LOAD_B64        22, 0, 0x30                ; s[22:23] = q_conv_w
    R4_S_LOAD_B64        24, 0, 0x48                ; s[24:25] = q_conv_st
    R4_S_LOAD_B64        26, 0, 0x90                ; s[26:27] = snap_q_conv
    R4_S_WAIT_KMCNT      0

    R4_S_LSHL_B32        16, 15, R_IMM(9)           ; (r*H + h) * 512
    S_ADD64_U32          20, 20, 16
    R4_S_LSHL_B32        16, 2, R_IMM(10)           ; h * 1024 (128*4*2)
    S_ADD64_U32          22, 22, 16
    R4_S_MOV_B32_LIT     16, 1536                   ; 128 * 3 * 4
    R4_S_MUL_I32         17, 2, 16                  ; h * 1536
    S_ADD64_U32          24, 24, 17

    R4_GLOBAL_LOAD_B32   10, 4, 20, 0               ; v10 = xr = q_in[r, h, tid]
    R4_GLOBAL_LOAD_B32   11, 6, 24, 0               ; v11 = s0
    R4_GLOBAL_LOAD_B32   12, 6, 24, 4               ; v12 = s1
    R4_GLOBAL_LOAD_B32   13, 6, 24, 8               ; v13 = s2
    R4_GLOBAL_LOAD_B64   14, 5, 22, 0               ; v[14:15] = bf16 w[0..3]
    R4_S_WAIT_LOADCNT    0

    ; Unpack w[0..3] -> v16..v19
    R4_V_LSHLREV_B32_E32 16, R_IMM(16), 14
    R4_V_AND_B32_E32     17, 52, 14
    R4_V_LSHLREV_B32_E32 18, R_IMM(16), 15
    R4_V_AND_B32_E32     19, 52, 15

    ; acc = s0*w0 + s1*w1 + s2*w2 + xr*w3
    R4_V_MUL_F32_E32     20, R_VSRC(11), 16
    R4_V_FMAC_F32_E32    20, R_VSRC(12), 17
    R4_V_FMAC_F32_E32    20, R_VSRC(13), 18
    R4_V_FMAC_F32_E32    20, R_VSRC(10), 19

    ; Shift q_conv_st: [s1, s2, xr]
    R4_GLOBAL_STORE_B32  6, 12, 24, 0
    R4_GLOBAL_STORE_B32  6, 13, 24, 4
    R4_GLOBAL_STORE_B32  6, 10, 24, 8

    ; Optional snap_q_conv[r, h, tid, 0..2] (skip r >= 3: never rolled back)
    R4_S_CMP_LT_U32      14, R_IMM(3)
    R4_S_CBRANCH_SCC0    .no_snap_q
    R4_S_OR_B32          18, 26, 27
    R4_S_CMP_EQ_U32      18, R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_snap_q
    R4_S_MUL_I32         17, 15, 16                 ; (r*H + h) * 1536
    S_ADD64_U32          26, 26, 17
    R4_GLOBAL_STORE_B32  6, 12, 26, 0
    R4_GLOBAL_STORE_B32  6, 13, 26, 4
    R4_GLOBAL_STORE_B32  6, 10, 26, 8
.no_snap_q:

    ; SiLU + L2-norm q -> LDS[0x000]
    SILU_V               20, 21
    R4_V_MUL_F32_E32     21, R_VSRC(20), 20
    SUM_128_F32          21, 22, 23, 24             ; v22 = sum(q^2)
    R4_V_ADD_F32_LIT     22, 0x358637BD, 22         ; + 1e-6f
    R4_V_RSQ_F32_E32     22, R_VSRC(22)
    R4_V_MUL_F32_LIT     22, 0x3DB504F3, 22         ; * 1/sqrt(128)
    R4_V_MUL_F32_E32     20, R_VSRC(20), 22
    R4_DS_STORE_B32      4, 20, 0x000

; ============================================================================
; 2. K[u=0..2]: Conv1D (k=4) + SiLU + L2-norm (unit) -> LDS[0x200 + u*512]
; ============================================================================
    R4_S_LOAD_B64        20, 0, 0x08                ; k_in
    R4_S_LOAD_B64        22, 0, 0x38                ; k_conv_w
    R4_S_LOAD_B64        24, 0, 0x50                ; k_conv_st
    R4_S_LOAD_B64        26, 0, 0x98                ; snap_k_conv
    R4_S_WAIT_KMCNT      0

    ; Base pointers for head h (and row r for k_in, snap_k_conv)
    R4_S_MOV_B32_LIT     16, 1536                   ; 3 * 128 * 4
    R4_S_MUL_I32         17, 15, 16
    S_ADD64_U32          20, 20, 17                 ; k_in + (r*H + h)*1536
    R4_S_MOV_B32_LIT     16, 3072                   ; 3 * 128 * 4 * 2
    R4_S_MUL_I32         17, 2, 16
    S_ADD64_U32          22, 22, 17                 ; k_conv_w + h*3072
    R4_S_MOV_B32_LIT     16, 4608                   ; 3 * 128 * 3 * 4
    R4_S_MUL_I32         17, 2, 16
    S_ADD64_U32          24, 24, 17                 ; k_conv_st + h*4608
    R4_S_OR_B32          28, 26, 27                 ; s28 != 0 iff snap_k_conv != 0 && r < 3
    R4_S_CMP_LT_U32      14, R_IMM(3)
    R4_S_CBRANCH_SCC1    .k_sn_ok
    R4_S_MOV_B32         28, R_IMM(0)
.k_sn_ok:
    R4_S_CMP_EQ_U32      28, R_IMM(0)
    R4_S_CBRANCH_SCC1    .k_loop_init
    R4_S_MUL_I32         17, 15, 16
    S_ADD64_U32          26, 26, 17                 ; snap_k_conv + (r*H + h)*4608
.k_loop_init:
    R4_S_MOV_B32         18, R_IMM(0)               ; s18 = u = 0..2
.k_conv_lp:
    R4_GLOBAL_LOAD_B32   10, 4, 20, 0               ; xr
    R4_GLOBAL_LOAD_B32   11, 6, 24, 0               ; s0
    R4_GLOBAL_LOAD_B32   12, 6, 24, 4               ; s1
    R4_GLOBAL_LOAD_B32   13, 6, 24, 8               ; s2
    R4_GLOBAL_LOAD_B64   14, 5, 22, 0               ; bf16 w[0..3]
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHLREV_B32_E32 16, R_IMM(16), 14
    R4_V_AND_B32_E32     17, 52, 14
    R4_V_LSHLREV_B32_E32 18, R_IMM(16), 15
    R4_V_AND_B32_E32     19, 52, 15

    R4_V_MUL_F32_E32     20, R_VSRC(11), 16
    R4_V_FMAC_F32_E32    20, R_VSRC(12), 17
    R4_V_FMAC_F32_E32    20, R_VSRC(13), 18
    R4_V_FMAC_F32_E32    20, R_VSRC(10), 19

    R4_GLOBAL_STORE_B32  6, 12, 24, 0
    R4_GLOBAL_STORE_B32  6, 13, 24, 4
    R4_GLOBAL_STORE_B32  6, 10, 24, 8

    R4_S_CMP_EQ_U32      28, R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_snap_k
    R4_GLOBAL_STORE_B32  6, 12, 26, 0
    R4_GLOBAL_STORE_B32  6, 13, 26, 4
    R4_GLOBAL_STORE_B32  6, 10, 26, 8
    R4_S_MOV_B32_LIT     16, 1536
    S_ADD64_U32          26, 26, 16
.no_snap_k:

    SILU_V               20, 21
    R4_V_MUL_F32_E32     21, R_VSRC(20), 20
    SUM_128_F32          21, 22, 23, 24
    R4_V_ADD_F32_LIT     22, 0x358637BD, 22         ; + 1e-6f
    R4_V_RSQ_F32_E32     22, R_VSRC(22)
    R4_V_MUL_F32_E32     20, R_VSRC(20), 22

    R4_S_LSHL_B32        19, 18, R_IMM(9)           ; u * 512
    R4_V_ADD_NC_U32_E32  25, 19, 4                  ; u*512 + tid*4
    R4_DS_STORE_B32      25, 20, 0x200

    ; Advance k_in (+512), k_conv_w (+1024), k_conv_st (+1536)
    R4_S_MOV_B32_LIT     16, 512
    S_ADD64_U32          20, 20, 16
    R4_S_MOV_B32_LIT     16, 1024
    S_ADD64_U32          22, 22, 16
    R4_S_MOV_B32_LIT     16, 1536
    S_ADD64_U32          24, 24, 16
    R4_S_ADD_CO_U32      18, 18, R_IMM(1)
    R4_S_CMP_LT_U32      18, R_IMM(3)
    R4_S_CBRANCH_SCC1    .k_conv_lp

; ============================================================================
; 3. V[u=0..2]: Conv1D (k=4) + SiLU -> LDS[0x800 + u*256] (192 ch = 128 + 64)
; ============================================================================
    R4_S_LOAD_B64        20, 0, 0x10                ; v_in
    R4_S_LOAD_B64        22, 0, 0x40                ; v_conv_w
    R4_S_LOAD_B64        24, 0, 0x58                ; v_conv_st
    R4_S_LOAD_B64        26, 0, 0xA0                ; snap_v_conv
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32_LIT     16, 768                    ; 3 * 64 * 4
    R4_S_MUL_I32         17, 15, 16
    S_ADD64_U32          20, 20, 17                 ; v_in + (r*H + h)*768
    R4_S_MOV_B32_LIT     16, 1536                   ; 3 * 64 * 4 * 2
    R4_S_MUL_I32         17, 2, 16
    S_ADD64_U32          22, 22, 17                 ; v_conv_w + h*1536
    R4_S_MOV_B32_LIT     16, 2304                   ; 3 * 64 * 3 * 4
    R4_S_MUL_I32         17, 2, 16
    S_ADD64_U32          24, 24, 17                 ; v_conv_st + h*2304
    R4_S_OR_B32          28, 26, 27
    R4_S_CMP_LT_U32      14, R_IMM(3)
    R4_S_CBRANCH_SCC1    .v_sn_ok
    R4_S_MOV_B32         28, R_IMM(0)
.v_sn_ok:
    R4_S_CMP_EQ_U32      28, R_IMM(0)
    R4_S_CBRANCH_SCC1    .v_pass1
    R4_S_MUL_I32         17, 15, 16
    S_ADD64_U32          26, 26, 17                 ; snap_v_conv + (r*H + h)*2304

.v_pass1:
    ; Pass 1: all 128 threads process channels 0..127 (u=0 and u=1)
    R4_GLOBAL_LOAD_B32   10, 4, 20, 0
    R4_GLOBAL_LOAD_B32   11, 6, 24, 0
    R4_GLOBAL_LOAD_B32   12, 6, 24, 4
    R4_GLOBAL_LOAD_B32   13, 6, 24, 8
    R4_GLOBAL_LOAD_B64   14, 5, 22, 0
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHLREV_B32_E32 16, R_IMM(16), 14
    R4_V_AND_B32_E32     17, 52, 14
    R4_V_LSHLREV_B32_E32 18, R_IMM(16), 15
    R4_V_AND_B32_E32     19, 52, 15
    R4_V_MUL_F32_E32     20, R_VSRC(11), 16
    R4_V_FMAC_F32_E32    20, R_VSRC(12), 17
    R4_V_FMAC_F32_E32    20, R_VSRC(13), 18
    R4_V_FMAC_F32_E32    20, R_VSRC(10), 19

    R4_GLOBAL_STORE_B32  6, 12, 24, 0
    R4_GLOBAL_STORE_B32  6, 13, 24, 4
    R4_GLOBAL_STORE_B32  6, 10, 24, 8
    R4_S_CMP_EQ_U32      28, R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_snap_v1
    R4_GLOBAL_STORE_B32  6, 12, 26, 0
    R4_GLOBAL_STORE_B32  6, 13, 26, 4
    R4_GLOBAL_STORE_B32  6, 10, 26, 8
.no_snap_v1:
    SILU_V               20, 21
    R4_DS_STORE_B32      4, 20, 0x800               ; LDS[0x800..0x9FF] = v[0..1]

    ; Pass 2: half == 0 (tid = 0..63) processes channels 128..191 (u=2)
    R4_S_CMP_EQ_U32      3, R_IMM(0)
    R4_S_CBRANCH_SCC0    .v_done
    R4_GLOBAL_LOAD_B32   10, 4, 20, 512
    R4_GLOBAL_LOAD_B32   11, 6, 24, 1536
    R4_GLOBAL_LOAD_B32   12, 6, 24, 1540
    R4_GLOBAL_LOAD_B32   13, 6, 24, 1544
    R4_GLOBAL_LOAD_B64   14, 5, 22, 1024
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHLREV_B32_E32 16, R_IMM(16), 14
    R4_V_AND_B32_E32     17, 52, 14
    R4_V_LSHLREV_B32_E32 18, R_IMM(16), 15
    R4_V_AND_B32_E32     19, 52, 15
    R4_V_MUL_F32_E32     20, R_VSRC(11), 16
    R4_V_FMAC_F32_E32    20, R_VSRC(12), 17
    R4_V_FMAC_F32_E32    20, R_VSRC(13), 18
    R4_V_FMAC_F32_E32    20, R_VSRC(10), 19

    R4_GLOBAL_STORE_B32  6, 12, 24, 1536
    R4_GLOBAL_STORE_B32  6, 13, 24, 1540
    R4_GLOBAL_STORE_B32  6, 10, 24, 1544
    R4_S_CMP_EQ_U32      28, R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_snap_v2
    R4_GLOBAL_STORE_B32  6, 12, 26, 1536
    R4_GLOBAL_STORE_B32  6, 13, 26, 1540
    R4_GLOBAL_STORE_B32  6, 10, 26, 1544
.no_snap_v2:
    SILU_V               20, 21
    R4_DS_STORE_B32      4, 20, 0xA00               ; LDS[0xA00..0xAFF] = v[2]

.v_done:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

; ============================================================================
; 4. Log-decay g[r, h] and S_reg *= exp(g)
; ============================================================================
    R4_S_LOAD_B128       20, 0, 0x20                ; s[20:21]=decay_logit, s[22:23]=beta_logit
    R4_S_WAIT_KMCNT      0
    R4_S_LSHL_B32        16, 15, R_IMM(2)           ; (r*H + h) * 4
    S_ADD64_U32          20, 20, 16
    R4_S_LOAD_B32        24, 20, 0                  ; s24 = decay_logit[r, h]
    ; Advance beta_logit to (r*H + h) * 12 (4-byte aligned, use 3 x s_load_b32)
    R4_S_MUL_I32         17, 15, R_IMM(12)
    S_ADD64_U32          22, 22, 17
    R4_S_LOAD_B32        25, 22, 0                  ; s25 = beta_logit[r, h, 0]
    R4_S_LOAD_B32        26, 22, 4                  ; s26 = beta_logit[r, h, 1]
    R4_S_LOAD_B32        27, 22, 8                  ; s27 = beta_logit[r, h, 2]
    R4_S_WAIT_KMCNT      0

    ; xv = decay_logit + dt_bias
    R4_V_MOV_B32_E32     10, 24
    R4_V_ADD_F32_E32     10, 13, 10
    ; sp = (xv > 20.0f) ? xv : log2(1 + exp2(xv*log2e)) * ln2
    R4_V_MUL_F32_LIT     11, 0x3FB8AA3B, 10
    R4_V_EXP_F32_E32     11, R_VSRC(11)
    R4_V_ADD_F32_E32     11, R_F1, 11
    R4_V_LOG_F32_E32     11, R_VSRC(11)
    R4_V_MUL_F32_LIT     11, 0x3F317218, 11
    R4_S_MOV_B32_LIT     28, 0x41A00000             ; 20.0f
    R4_V_CMP_LT_F32_E32  28, 10                     ; vcc = (20.0 < xv)
    R4_V_CNDMASK_B32_E32 10, R_VSRC(11), 10
    ; g = max(-exp(A_log) * sp, decay_lb) where decay_lb = (ka[0xB0] != 0) ? ka[0xB0] : -1e30f
    R4_V_MUL_F32_E32     10, 12, 10
    R4_S_LOAD_B32        28, 0, 0xB0
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_EQ_U32      28, R_IMM(0)
    R4_S_CBRANCH_SCC0    .lb_ok
    R4_S_MOV_B32_LIT     28, 0xF149F2CA             ; -1e30f
.lb_ok:
    R4_V_MAX_NUM_F32_E32 10, 28, 10
    ; decay = exp(g)
    R4_V_MUL_F32_LIT     10, 0x3FB8AA3B, 10
    R4_V_EXP_F32_E32     10, R_VSRC(10)
    R4_V_READFIRSTLANE_B32 24, 10                   ; s24 = decay

    ; Precompute beta[0..2] = sigmoid(beta_logit[0..2]) -> s25..s27
%assign _u 0
%rep 3
    R4_V_MOV_B32_E32     10, (25 + _u)
    R4_V_MUL_F32_LIT     10, 0xBFB8AA3B, 10
    R4_V_EXP_F32_E32     10, R_VSRC(10)
    R4_V_ADD_F32_E32     10, R_F1, 10
    R4_V_RCP_F32_E32     10, R_VSRC(10)
    R4_V_READFIRSTLANE_B32 (25 + _u), 10
%assign _u (_u + 1)
%endrep

    ; Scale all 64 S_reg[0..63] by decay (s24)
%assign _j 0
%rep 64
    R4_V_MUL_F32_E32     (32 + _j), 24, (32 + _j)
%assign _j (_j + 1)
%endrep

; ============================================================================
; 5. Sequential Rank-3 Householder Delta Updates (u = 0, 1, 2)
; ============================================================================
    R4_S_MOV_B32         29, R_IMM(0)               ; s29 = u = 0..2
.hh_lp:
    ; Select beta_u -> s30
    R4_S_MOV_B32         30, 25
    R4_S_CMP_EQ_U32      29, R_IMM(1)
    R4_S_CBRANCH_SCC0    .chk_b2
    R4_S_MOV_B32         30, 26
.chk_b2:
    R4_S_CMP_EQ_U32      29, R_IMM(2)
    R4_S_CBRANCH_SCC0    .b_ready
    R4_S_MOV_B32         30, 27
.b_ready:
    ; v14 = half*256 + u*512 (LDS offset in k_hat)
    R4_S_LSHL_B32        31, 29, R_IMM(9)
    R4_V_ADD_NC_U32_E32  14, 31, 9

    ; pred_half = sum_{j=0..63} S_reg[j] * k_hat[u, half*64 + j] (double-buffered DS_LOAD_B128)
    R4_V_MOV_B32_E32     15, R_IMM(0)
    M5_DS_LOAD_B128      16, 14, 0x200
%assign _g 0
%rep 16
%assign _cur (16 + ((_g & 1) * 4))
%assign _nxt (16 + (((_g + 1) & 1) * 4))
%if _g < 15
    M5_DS_LOAD_B128      _nxt, 14, (0x200 + (_g + 1) * 16)
    R4_S_WAIT_DSCNT      1
%else
    R4_S_WAIT_DSCNT      0
%endif
    R4_V_FMAC_F32_E32    15, R_VSRC(32 + _g*4 + 0), (_cur + 0)
    R4_V_FMAC_F32_E32    15, R_VSRC(32 + _g*4 + 1), (_cur + 1)
    R4_V_FMAC_F32_E32    15, R_VSRC(32 + _g*4 + 2), (_cur + 2)
    R4_V_FMAC_F32_E32    15, R_VSRC(32 + _g*4 + 3), (_cur + 3)
%assign _g (_g + 1)
%endrep

    ; Cross-half reduction via LDS_red[0xB00 + tid*4]
    R4_DS_STORE_B32      4, 15, 0xB00
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_S_LSHL_B32        31, 29, R_IMM(8)           ; u * 256
    R4_V_ADD_NC_U32_E32  13, 31, 2                  ; u*256 + dv*4
    R4_DS_LOAD_B32       16, 2, 0xB00               ; pred_0
    R4_DS_LOAD_B32       17, 2, 0xC00               ; pred_1
    R4_DS_LOAD_B32       18, 13, 0x800              ; v_u[dv]
    R4_S_WAIT_DSCNT      0

    R4_V_ADD_F32_E32     16, R_VSRC(16), 17         ; pred
    R4_V_SUB_F32_E32     15, R_VSRC(18), 16         ; v_u - pred
    R4_V_MUL_F32_E32     15, 30, 15                 ; delta = beta_u * (v_u - pred)

    ; Rank-1 update: S_reg[j] += delta * k_hat[u, half*64 + j] (double-buffered DS_LOAD_B128)
    M5_DS_LOAD_B128      16, 14, 0x200
%assign _g 0
%rep 16
%assign _cur (16 + ((_g & 1) * 4))
%assign _nxt (16 + (((_g + 1) & 1) * 4))
%if _g < 15
    M5_DS_LOAD_B128      _nxt, 14, (0x200 + (_g + 1) * 16)
    R4_S_WAIT_DSCNT      1
%else
    R4_S_WAIT_DSCNT      0
%endif
    R4_V_FMAC_F32_E32    (32 + _g*4 + 0), R_VSRC(15), (_cur + 0)
    R4_V_FMAC_F32_E32    (32 + _g*4 + 1), R_VSRC(15), (_cur + 1)
    R4_V_FMAC_F32_E32    (32 + _g*4 + 2), R_VSRC(15), (_cur + 2)
    R4_V_FMAC_F32_E32    (32 + _g*4 + 3), R_VSRC(15), (_cur + 3)
%assign _g (_g + 1)
%endrep

    R4_S_BARRIER
    R4_S_ADD_CO_U32      29, 29, R_IMM(1)
    R4_S_CMP_LT_U32      29, R_IMM(3)
    R4_S_CBRANCH_SCC1    .hh_lp

; ============================================================================
; 6. Output Read y = S^T @ q_hat + Per-Head Gated RMSNorm (group=64, eps=1e-5)
; ============================================================================
    R4_V_MOV_B32_E32     15, R_IMM(0)
    M5_DS_LOAD_B128      16, 9, 0x000
%assign _g 0
%rep 16
%assign _cur (16 + ((_g & 1) * 4))
%assign _nxt (16 + (((_g + 1) & 1) * 4))
%if _g < 15
    M5_DS_LOAD_B128      _nxt, 9, (0x000 + (_g + 1) * 16)
    R4_S_WAIT_DSCNT      1
%else
    R4_S_WAIT_DSCNT      0
%endif
    R4_V_FMAC_F32_E32    15, R_VSRC(32 + _g*4 + 0), (_cur + 0)
    R4_V_FMAC_F32_E32    15, R_VSRC(32 + _g*4 + 1), (_cur + 1)
    R4_V_FMAC_F32_E32    15, R_VSRC(32 + _g*4 + 2), (_cur + 2)
    R4_V_FMAC_F32_E32    15, R_VSRC(32 + _g*4 + 3), (_cur + 3)
%assign _g (_g + 1)
%endrep

    R4_DS_STORE_B32      4, 15, 0xB00
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Load gate_in, o_norm, out_f32 pointers
    R4_S_LOAD_B64        20, 0, 0x18                ; gate_in
    R4_S_LOAD_B64        22, 0, 0x78                ; o_norm (bf16[H, 64])
    R4_S_LOAD_B64        24, 0, 0x80                ; out_f32
    R4_S_WAIT_KMCNT      0

    R4_S_LSHL_B32        16, 15, R_IMM(8)           ; (r*H + h) * 256
    S_ADD64_U32          20, 20, 16
    S_ADD64_U32          24, 24, 16
    R4_S_LSHL_B32        16, 2, R_IMM(7)            ; h * 128 (64 * 2 bytes)
    S_ADD64_U32          22, 22, 16

    ; All 4 waves do the lightweight y/gate math, only waves 0..1 (half==0) write LDS[0xD00..0xD04] & out_f32
    R4_DS_LOAD_B32       16, 2, 0xB00               ; y_0
    R4_DS_LOAD_B32       17, 2, 0xC00               ; y_1
    R4_GLOBAL_LOAD_B32   18, 2, 20, 0               ; gate[r, h, dv]
    R4_V_LSHLREV_B32_E32 14, R_IMM(1), 1            ; dv * 2
    R4_GLOBAL_LOAD_U16   19, 14, 22, 0              ; o_norm[h, dv] (bf16)
    R4_S_WAIT_LOADCNT_DSCNT 0

    R4_V_ADD_F32_E32     16, R_VSRC(16), 17         ; y = y_0 + y_1
    SILU_V               18, 21                     ; silu(gate)
    R4_V_MUL_F32_E32     16, R_VSRC(16), 18         ; z = y * silu(gate)
    R4_V_MUL_F32_E32     20, R_VSRC(16), 16         ; z^2
    R4_WAVE32_SUM_F32    20, 21                     ; wave sum of z^2

    ; Waves 0 & 1 lane 0 store wave sums to LDS[0xD00] and LDS[0xD04]
    R4_V_AND_B32_E32     21, R_IMM(31), 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 21
    R4_S_AND_SAVEEXEC_B32 50, S_VCC_LO
    R4_DS_STORE_B32      7, 20, 0xD00
    R4_S_MOV_B32         S_EXEC_LO, 50
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_S_CMP_EQ_U32      3, R_IMM(0)
    R4_S_CBRANCH_SCC0    .after_out_store
    R4_DS_LOAD_B32       20, 8, 0xD00
    R4_DS_LOAD_B32       21, 8, 0xD04
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     20, R_VSRC(20), 21         ; sum_sq over 64
    R4_V_MUL_F32_LIT     20, 0x3C800000, 20         ; / 64.0f
    R4_V_ADD_F32_LIT     20, 0x3727C5AC, 20         ; + 1e-5f
    R4_V_RSQ_F32_E32     20, R_VSRC(20)             ; inv_rms
    R4_V_LSHLREV_B32_E32 19, R_IMM(16), 19          ; bf16 -> f32 o_norm
    R4_V_MUL_F32_E32     16, R_VSRC(16), 20         ; z * inv_rms
    R4_V_MUL_F32_E32     16, R_VSRC(16), 19         ; * o_norm
    R4_GLOBAL_STORE_B32  2, 16, 24, 0               ; out_f32[r, h, dv]
.after_out_store:

; ============================================================================
; 7. Optional per-step snapshot snap_S[r, h, :, :] for MTP3 rollback (skip r>=3)
; ============================================================================
    R4_S_CMP_LT_U32      14, R_IMM(3)
    R4_S_CBRANCH_SCC0    .next_tok
    R4_S_LOAD_B64        26, 0, 0x88                ; snap_S
    R4_S_WAIT_KMCNT      0
    R4_S_OR_B32          28, 26, 27
    R4_S_CMP_EQ_U32      28, R_IMM(0)
    R4_S_CBRANCH_SCC1    .next_tok
    R4_S_LSHL_B32        16, 15, R_IMM(15)          ; (r*H + h) * 32768
    R4_S_LSHL_B32        17, 3, R_IMM(14)           ; half * 16384
    R4_S_ADD_CO_U32      16, 16, 17
    S_ADD64_U32          26, 26, 16
%assign _j 0
%rep 64
    R4_GLOBAL_STORE_B32  2, (32 + _j), 26, (_j * 256)
%assign _j (_j + 1)
%endrep

.next_tok:
    R4_S_WAIT_STORECNT   0                          ; ensure conv_st writes visible to next token
    R4_S_BARRIER
    R4_S_ADD_CO_U32      14, 14, R_IMM(1)
    R4_S_CMP_LT_U32      14, 4
    R4_S_CBRANCH_SCC1    .tok_lp

    ; Write final S_mat[h, half*64 + 0..63, dv] ONCE back to VRAM
%assign _j 0
%rep 64
    R4_GLOBAL_STORE_B32  2, (32 + _j), 6, (_j * 256)
%assign _j (_j + 1)
%endrep
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
