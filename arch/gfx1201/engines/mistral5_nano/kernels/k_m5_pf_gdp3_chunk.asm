; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_pf_gdp3_chunk.asm - RDNA4 (gfx1201) Chunked Prefill
;   GDP-3 Linear Attention (Chunkwise Parallel WY + FP16 WMMA)
;
; Modes (kernarg +0x98, block_x=256, LDS=40960B, VGPRs=128, SGPRs=0x80):
;   mode=0: Sequential chunk (0 workspace, M < 16), grid_x = n_heads*256.
;   mode=1: GDP3_WY_PREP (C_sub=16, L=48), grid_x = n_heads*((rows+15)/16)*256.
;           Outputs per (h,c) at wy_ws+(h*n_chunks+c)*45056B: +0x0000 W_f16[48,128],
;           +0x3000 U_f32[48,64], +0x6000 K_dec_T_f16[128,48], +0x9000 Q_dec_f16[16,128],
;           +0xA000 QK_c_f16[16,48], +0xA600 g_end_f32.
;   mode=2: GDP3_WY_SCAN (FP16-WMMA scan, S_mat[128,64] in v32..v63), grid_x = n_heads*256.
;
; Kernarg (160B): +0x00 q_in, +0x08 k_in, +0x10 v_in, +0x18 gate_in, +0x20 decay_logit,
;   +0x28 beta_logit, +0x30 q_conv_w, +0x38 k_conv_w, +0x40 v_conv_w, +0x48 q_conv_st,
;   +0x50 k_conv_st, +0x58 v_conv_st, +0x60 S_mat, +0x68 A_log, +0x70 dt_bias,
;   +0x78 o_norm, +0x80 out_f32, +0x88 rows, +0x8C n_heads(12|24), +0x90 wy_ws,
;   +0x98 mode(0|1|2), +0x9C f32 decay_lb (0 -> -1e30f; Flash uses -20.0f).
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"
%include "pf_isa.inc"

RDNA4_KERNEL_DESC 256, 160, 40960, 128, 0, 0x80
times (256 - 64) db 0

; ============================================================================
; Shared Helper Macros
; ============================================================================

; SiLU(v%1) -> v%1 (uses v%2 scratch)
%macro PF_SILU_V 2
    R4_V_MUL_F32_LIT     %2, 0xBFB8AA3B, %1
    R4_V_EXP_F32_E32     %2, R_VSRC(%2)
    R4_V_ADD_F32_E32     %2, R_F1, %2
    R4_V_RCP_F32_E32     %2, R_VSRC(%2)
    R4_V_MUL_F32_E32     %1, R_VSRC(%1), %2
%endmacro

; 4-tap Conv1D + LDS state shift + SiLU (Mode 0 only)
%macro CONV1D_LDS_SILU_V3 4
    R4_DS_LOAD_B32       11, 6, ((%3) + 0)
    R4_DS_LOAD_B32       12, 6, ((%3) + 4)
    R4_DS_LOAD_B32       13, 6, ((%3) + 8)
    R4_DS_LOAD_B64       14, 5, (%4)
    R4_S_WAIT_DSCNT      0
    R4_V_LSHLREV_B32_E32 16, R_IMM(16), 14
    R4_V_AND_B32_E32     17, 52, 14
    R4_V_LSHLREV_B32_E32 18, R_IMM(16), 15
    R4_V_AND_B32_E32     19, 52, 15
    R4_V_MUL_F32_E32     20, R_VSRC(11), 16
    R4_V_FMAC_F32_E32    20, R_VSRC(12), 17
    R4_V_FMAC_F32_E32    20, R_VSRC(13), 18
    R4_V_FMAC_F32_E32    20, R_VSRC(%1), 19
    R4_DS_STORE_B32      6, 12, ((%3) + 0)
    R4_DS_STORE_B32      6, 13, ((%3) + 4)
    R4_DS_STORE_B32      6, %1, ((%3) + 8)
    PF_SILU_V            20, 21
    R4_V_MOV_B32_E32     %2, R_VSRC(20)
%endmacro

; 2-buffer pipelined 32-elem dot S_reg[0..31] . LDS[vec_off + qtr*128] (Mode 0)
%macro DOT32_PIPE 1
    R4_DS_LOAD_B128      16, 9, ((%1) + 0)
    R4_DS_LOAD_B128      20, 9, ((%1) + 16)
    R4_V_MOV_B32_E32     12, R_IMM(0)
    R4_V_MOV_B32_E32     13, R_IMM(0)
    R4_V_MOV_B32_E32     14, R_IMM(0)
    R4_V_MOV_B32_E32     15, R_IMM(0)
%assign _g 0
%rep 8
    %assign _buf (16 + ((_g) & 1) * 4)
    %if _g < 7
        R4_S_WAIT_DSCNT  1
    %else
        R4_S_WAIT_DSCNT  0
    %endif
    R4_V_FMAC_F32_E32    12, R_VSRC(32 + _g*4 + 0), (_buf + 0)
    R4_V_FMAC_F32_E32    13, R_VSRC(32 + _g*4 + 1), (_buf + 1)
    R4_V_FMAC_F32_E32    14, R_VSRC(32 + _g*4 + 2), (_buf + 2)
    R4_V_FMAC_F32_E32    15, R_VSRC(32 + _g*4 + 3), (_buf + 3)
    %if _g < 6
        R4_DS_LOAD_B128  _buf, 9, ((%1) + (_g + 2) * 16)
    %endif
%assign _g (_g + 1)
%endrep
    R4_V_ADD_F32_E32     12, R_VSRC(12), 13
    R4_V_ADD_F32_E32     14, R_VSRC(14), 15
    R4_V_ADD_F32_E32     12, R_VSRC(12), 14
%endmacro

; 2-buffer pipelined 32-elem rank-1 S_reg += v15 * LDS (Mode 0)
%macro RANK1_32_PIPE 1
    R4_DS_LOAD_B128      16, 9, ((%1) + 0)
    R4_DS_LOAD_B128      20, 9, ((%1) + 16)
%assign _g 0
%rep 8
    %assign _buf (16 + ((_g) & 1) * 4)
    %if _g < 7
        R4_S_WAIT_DSCNT  1
    %else
        R4_S_WAIT_DSCNT  0
    %endif
    R4_V_FMAC_F32_E32    (32 + _g*4 + 0), R_VSRC(15), (_buf + 0)
    R4_V_FMAC_F32_E32    (32 + _g*4 + 1), R_VSRC(15), (_buf + 1)
    R4_V_FMAC_F32_E32    (32 + _g*4 + 2), R_VSRC(15), (_buf + 2)
    R4_V_FMAC_F32_E32    (32 + _g*4 + 3), R_VSRC(15), (_buf + 3)
    %if _g < 6
        R4_DS_LOAD_B128  _buf, 9, ((%1) + (_g + 2) * 16)
    %endif
%assign _g (_g + 1)
%endrep
%endmacro

; Unrolled Householder Step (Mode 0)
%macro HH_STEP_V3 4
    DOT32_PIPE           %1
    R4_DS_STORE_B32      8, 12, (%3)
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
    R4_DS_LOAD_B32       16, 2, ((%3) + 0x000)
    R4_DS_LOAD_B32       17, 2, ((%3) + 0x100)
    R4_DS_LOAD_B32       18, 2, ((%3) + 0x200)
    R4_DS_LOAD_B32       19, 2, ((%3) + 0x300)
    R4_DS_LOAD_B32       20, 2, (%2)
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    R4_V_SUB_F32_E32     15, R_VSRC(20), 16
    R4_V_MUL_F32_E32     15, %4, 15
    RANK1_32_PIPE        %1
%endmacro

; Mode 1 Helper: Load 1 tap (tap = 0..3) of a stream for global token g = s14
; Args: tap_imm, dst_vgpr, in_ptr_sgpr, in_off, in_stride_sgpr, st_ptr_sgpr, st_off, v_in_off, v_st_off, lbl_pfx
; Uses s[16:19] scratch
%macro M1_LOAD_TAP 10
    R4_S_ADD_CO_U32      16, 14, R_IMM(%1)          ; g + tap
    R4_S_CMP_LT_U32      16, R_IMM(3)
    R4_S_CBRANCH_SCC0    .lt_in_%10_%1
    ; Negative token -> conv_st[g + tap]
    R4_S_LSHL_B32        17, 16, R_IMM(2)           ; (g + tap) * 4
    R4_S_MOV_B32         18, %6
    R4_S_MOV_B32         19, (%6 + 1)
    PF_S_ADD64_U32       18, 17
    R4_GLOBAL_LOAD_B32   %2, %9, 18, (%7)
    R4_S_BRANCH          .lt_dn_%10_%1
.lt_in_%10_%1:
    R4_S_SUB_CO_U32      17, 16, R_IMM(3)           ; src_idx = g + tap - 3
    R4_S_MUL_I32         17, 17, %5                 ; * row_stride
    R4_S_MOV_B32         18, %3
    R4_S_MOV_B32         19, (%3 + 1)
    PF_S_ADD64_U32       18, 17
    R4_GLOBAL_LOAD_B32   %2, %8, 18, (%4)
.lt_dn_%10_%1:
%endmacro

; Mode 1 Helper: 4-tap dot with bf16 weights at LDS[w_off + v_w8] + SiLU -> dst_v
; Args: t0, t1, t2, t3, w_lds_off, v_w8, dst_v (uses v16..v21, s52=0xFFFF0000)
%macro M1_CONV4_SILU 7
    R4_DS_LOAD_B64       16, %6, (%5)
    R4_S_WAIT_DSCNT      0
    R4_V_LSHLREV_B32_E32 18, R_IMM(16), 16
    R4_V_AND_B32_E32     19, 52, 16
    R4_V_LSHLREV_B32_E32 20, R_IMM(16), 17
    R4_V_AND_B32_E32     21, 52, 17
    R4_V_MUL_F32_E32     %7, R_VSRC(%1), 18
    R4_V_FMAC_F32_E32    %7, R_VSRC(%2), 19
    R4_V_FMAC_F32_E32    %7, R_VSRC(%3), 20
    R4_V_FMAC_F32_E32    %7, R_VSRC(%4), 21
    PF_SILU_V            %7, 18
%endmacro

; Mode 1 Helper: 16x16 FP32 matmul in LDS for 256 threads (r=tid>>4, c=tid&15), 4-deep pipelined
; C[r, c] = (acc_init) + sign * sum_{k=0..15} A[r, k] * B[k, c]
; Args: a_base, a_stride, b_base, b_stride, c_base, c_stride, mode_op (0=pos, 1=neg, 2=add_to_v20)
; Expects v10=r, v11=c; uses v12..v19, v21..v28, s16
%macro M1_MM16_LDS 7
    R4_S_MOV_B32_LIT     16, (%2)
    R4_V_MUL_LO_U32      12, 16, R_VSRC(10)         ; r * a_stride
    R4_V_LSHLREV_B32_E32 13, R_IMM(2), 11           ; c * 4
    R4_V_MOV_B32_E32     14, R_IMM(0)               ; acc = 0
%assign _kb4 0
%rep 4
    R4_DS_LOAD_B128      15, 12, ((%1) + _kb4 * 16) ; A[r, k0..k3] in 1 single ds_load_b128
    R4_DS_LOAD_B32       21, 13, ((%3) + (_kb4*4 + 0) * (%4))
    R4_DS_LOAD_B32       22, 13, ((%3) + (_kb4*4 + 1) * (%4))
    R4_DS_LOAD_B32       23, 13, ((%3) + (_kb4*4 + 2) * (%4))
    R4_DS_LOAD_B32       24, 13, ((%3) + (_kb4*4 + 3) * (%4))
    R4_S_WAIT_DSCNT      0
    R4_V_FMAC_F32_E32    14, R_VSRC(15), 21
    R4_V_FMAC_F32_E32    14, R_VSRC(16), 22
    R4_V_FMAC_F32_E32    14, R_VSRC(17), 23
    R4_V_FMAC_F32_E32    14, R_VSRC(18), 24
%assign _kb4 (_kb4 + 1)
%endrep
%if %7 == 1
    R4_V_MUL_F32_E32     14, R_FN1, 14
%elif %7 == 2
    R4_V_ADD_F32_E32     14, R_VSRC(20), 14
%endif
%if %6 == 64
    R4_S_MOV_B32         16, R_IMM(64)
%else
    R4_S_MOV_B32_LIT     16, (%6)
%endif
    R4_V_MUL_LO_U32      15, 16, R_VSRC(10)         ; r * c_stride
    R4_V_ADD_NC_U32_E32  15, R_VSRC(15), 13         ; + c * 4
    R4_DS_STORE_B32      15, 14, (%5)
%endmacro

; Mode 2 Helper: 3-way unrolled W[mt] @ S_f16 -> reduce -> u_corr_f16_T[dv, mt*16..+15]
; Args: mt (0, 1, 2)
%macro M2_WS_MT 1
    R4_GLOBAL_LOAD_B128  16, 5, 70, ((%1) * 4096)   ; W_f16[mt*16 + l15, w*16 + lhi*8..+7]
    R4_S_WAIT_LOADCNT    0
    PF_V_WMMA_F32_16X16X16_F16 80,  R_VSRC(16), R_VSRC(64), R_IMM(0)
    PF_V_WMMA_F32_16X16X16_F16 88,  R_VSRC(16), R_VSRC(68), R_IMM(0)
    PF_V_WMMA_F32_16X16X16_F16 96,  R_VSRC(16), R_VSRC(72), R_IMM(0)
    PF_V_WMMA_F32_16X16X16_F16 104, R_VSRC(16), R_VSRC(76), R_IMM(0)
%assign _nt 0
%rep 4
%assign _r 0
%rep 8
    R4_DS_STORE_B32      6, (80 + _nt*8 + _r), (_r * 256 + _nt * 64)
%assign _r (_r + 1)
%endrep
%assign _nt (_nt + 1)
%endrep
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
    ; Reduce 4 rows (r_grp*4 + 0..3) of column dv across 8 waves (2 rows batched per wait)
    R4_GLOBAL_LOAD_B32   20, 7, 70, (0x3000 + (%1)*4096 + 0)
    R4_GLOBAL_LOAD_B32   21, 7, 70, (0x3000 + (%1)*4096 + 256)
    R4_GLOBAL_LOAD_B32   22, 7, 70, (0x3000 + (%1)*4096 + 512)
    R4_GLOBAL_LOAD_B32   23, 7, 70, (0x3000 + (%1)*4096 + 768)
%assign _kp 0
%rep 2
    R4_DS_LOAD_B32       24, 7, (0x0000 + (_kp*2 + 0)*256)
    R4_DS_LOAD_B32       25, 7, (0x1000 + (_kp*2 + 0)*256)
    R4_DS_LOAD_B32       26, 7, (0x2000 + (_kp*2 + 0)*256)
    R4_DS_LOAD_B32       27, 7, (0x3000 + (_kp*2 + 0)*256)
    R4_DS_LOAD_B32       28, 7, (0x4000 + (_kp*2 + 0)*256)
    R4_DS_LOAD_B32       29, 7, (0x5000 + (_kp*2 + 0)*256)
    R4_DS_LOAD_B32       30, 7, (0x6000 + (_kp*2 + 0)*256)
    R4_DS_LOAD_B32       31, 7, (0x7000 + (_kp*2 + 0)*256)
    R4_DS_LOAD_B32       80, 7, (0x0000 + (_kp*2 + 1)*256)
    R4_DS_LOAD_B32       81, 7, (0x1000 + (_kp*2 + 1)*256)
    R4_DS_LOAD_B32       82, 7, (0x2000 + (_kp*2 + 1)*256)
    R4_DS_LOAD_B32       83, 7, (0x3000 + (_kp*2 + 1)*256)
    R4_DS_LOAD_B32       84, 7, (0x4000 + (_kp*2 + 1)*256)
    R4_DS_LOAD_B32       85, 7, (0x5000 + (_kp*2 + 1)*256)
    R4_DS_LOAD_B32       86, 7, (0x6000 + (_kp*2 + 1)*256)
    R4_DS_LOAD_B32       87, 7, (0x7000 + (_kp*2 + 1)*256)
    R4_S_WAIT_DSCNT      8
    R4_V_ADD_F32_E32     24, R_VSRC(24), 25
    R4_V_ADD_F32_E32     26, R_VSRC(26), 27
    R4_V_ADD_F32_E32     28, R_VSRC(28), 29
    R4_V_ADD_F32_E32     30, R_VSRC(30), 31
    R4_V_ADD_F32_E32     24, R_VSRC(24), 26
    R4_V_ADD_F32_E32     28, R_VSRC(28), 30
    R4_V_ADD_F32_E32     (16 + _kp*2), R_VSRC(24), 28
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     80, R_VSRC(80), 81
    R4_V_ADD_F32_E32     82, R_VSRC(82), 83
    R4_V_ADD_F32_E32     84, R_VSRC(84), 85
    R4_V_ADD_F32_E32     86, R_VSRC(86), 87
    R4_V_ADD_F32_E32     80, R_VSRC(80), 82
    R4_V_ADD_F32_E32     84, R_VSRC(84), 86
    R4_V_ADD_F32_E32     (16 + _kp*2 + 1), R_VSRC(80), 84
%assign _kp (_kp + 1)
%endrep
    R4_S_WAIT_LOADCNT    0
    R4_V_SUB_F32_E32     16, R_VSRC(20), 16
    R4_V_SUB_F32_E32     17, R_VSRC(21), 17
    R4_V_SUB_F32_E32     18, R_VSRC(22), 18
    R4_V_SUB_F32_E32     19, R_VSRC(23), 19
    PF_PACK_2F16_RNE     24, 16, 17, 26
    PF_PACK_2F16_RNE     25, 18, 19, 26
    R4_DS_STORE_B64      8, 24, (0x8000 + (%1) * 32)
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
%endmacro

; ============================================================================
; Mode Dispatch (+0x98: 0 = seq v3, 1 = WY_PREP, 2 = WY_SCAN)
; ============================================================================
    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid_x
    R4_S_LOAD_B32        18, 0, 0x98                ; s18 = mode (never touch s0:s1)
    R4_S_LOAD_B64        4, 0, 0x88                 ; s4 = rows, s5 = n_heads
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_EQ_U32      18, R_IMM(1)
    R4_S_CBRANCH_SCC1    .mode1_wy_prep
    R4_S_CMP_EQ_U32      18, R_IMM(2)
    R4_S_CBRANCH_SCC1    .mode2_wy_scan

; ============================================================================
; MODE 0: Legacy 8-Wave Pipelined Sequential Chunk (0 workspace, M >= 1)
; ============================================================================
    R4_S_LOAD_B64        6, 0, 0x60                 ; s[6:7] = S_mat
    R4_S_LOAD_B128       8, 0, 0x68                 ; s[8:9] = A_log, s[10:11] = dt_bias
    R4_S_WAIT_KMCNT      0

    R4_V_AND_B32_E32     1, R_IMM(63), 0            ; v1 = dv
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 1             ; v2 = dv * 4
    R4_V_LSHRREV_B32_E32 10, R_IMM(6), 0
    R4_V_READFIRSTLANE_B32 3, 10                    ; s3 = qtr (0..3)
    R4_S_LSHR_B32        38, 3, R_IMM(1)            ; s38 = half_wg (0 or 1)
    R4_S_MOV_B32_LIT     15, 127
    R4_V_AND_B32_E32     3, 15, 0                   ; v3 = ch128 (0..127)
    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 3             ; v4 = ch128 * 4
    R4_V_LSHLREV_B32_E32 5, R_IMM(3), 3             ; v5 = ch128 * 8
    R4_V_ADD_NC_U32_E32  6, R_VSRC(4), 5            ; v6 = ch128 * 12
    R4_V_LSHRREV_B32_E32 7, R_IMM(5), 0
    R4_V_LSHLREV_B32_E32 7, R_IMM(2), 7             ; v7 = wave * 4
    R4_V_LSHLREV_B32_E32 8, R_IMM(2), 0             ; v8 = tid * 4
    R4_S_LSHL_B32        15, 3, R_IMM(7)
    R4_V_MOV_B32_E32     9, 15                      ; v9 = qtr * 128

    R4_S_MOV_B32_LIT     52, 0xFFFF0000

    R4_S_LSHL_B32        16, 2, R_IMM(1)
    PF_S_ADD64_U32       8, 16
    PF_S_ADD64_U32       10, 16
    R4_V_MOV_B32_E32     25, R_IMM(0)
    R4_GLOBAL_LOAD_U16   10, 25, 8, 0
    R4_GLOBAL_LOAD_U16   11, 25, 10, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 10, R_IMM(16), 10
    R4_V_LSHLREV_B32_E32 11, R_IMM(16), 11
    R4_V_MUL_F32_LIT     10, 0x3FB8AA3B, 10
    R4_V_EXP_F32_E32     10, R_VSRC(10)
    R4_V_MUL_F32_E32     10, R_FN1, 10
    R4_V_READFIRSTLANE_B32 12, 10
    R4_V_READFIRSTLANE_B32 13, 11

    R4_S_LSHL_B32        16, 2, R_IMM(15)
    R4_S_LSHL_B32        17, 3, R_IMM(13)
    R4_S_ADD_CO_U32      16, 16, 17
    PF_S_ADD64_U32       6, 16
%assign _j 0
%rep 32
    R4_GLOBAL_LOAD_B32   (32 + _j), 2, 6, (_j * 256)
%assign _j (_j + 1)
%endrep

    R4_S_LOAD_B256       20, 0, 0x30
    R4_S_LOAD_B128       28, 0, 0x50
    R4_S_LOAD_B64        40, 0, 0x78
    R4_S_WAIT_KMCNT      0

    R4_S_LSHL_B32        16, 2, R_IMM(10)
    PF_S_ADD64_U32       20, 16
    R4_S_MOV_B32_LIT     16, 3072
    R4_S_MUL_I32         17, 2, 16
    PF_S_ADD64_U32       22, 17
    R4_S_MOV_B32_LIT     16, 1536
    R4_S_MUL_I32         17, 2, 16
    PF_S_ADD64_U32       24, 17
    PF_S_ADD64_U32       26, 17
    R4_S_MOV_B32_LIT     16, 4608
    R4_S_MUL_I32         17, 2, 16
    PF_S_ADD64_U32       28, 17
    R4_S_MOV_B32_LIT     16, 2304
    R4_S_MUL_I32         17, 2, 16
    PF_S_ADD64_U32       30, 17
    R4_S_LSHL_B32        16, 2, R_IMM(7)
    PF_S_ADD64_U32       40, 16

    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC0    .init_hi
    R4_GLOBAL_LOAD_B64   14, 5, 20, 0
    R4_GLOBAL_LOAD_B32   11, 6, 26, 0
    R4_GLOBAL_LOAD_B32   12, 6, 26, 4
    R4_GLOBAL_LOAD_B32   13, 6, 26, 8
    R4_GLOBAL_LOAD_B64   16, 5, 22, 1024
    R4_GLOBAL_LOAD_B32   18, 6, 28, 1536
    R4_GLOBAL_LOAD_B32   19, 6, 28, 1540
    R4_GLOBAL_LOAD_B32   20, 6, 28, 1544
    R4_S_WAIT_LOADCNT    0
    R4_DS_STORE_B64      5, 14, 0x1000
    R4_DS_STORE_B32      6, 11, 0x2600
    R4_DS_STORE_B32      6, 12, 0x2604
    R4_DS_STORE_B32      6, 13, 0x2608
    R4_DS_STORE_B64      5, 16, 0x1800
    R4_DS_STORE_B32      6, 18, 0x3200
    R4_DS_STORE_B32      6, 19, 0x3204
    R4_DS_STORE_B32      6, 20, 0x3208
    R4_S_CMP_EQ_U32      3, R_IMM(0)
    R4_S_CBRANCH_SCC0    .init_v
    R4_V_LSHLREV_B32_E32 10, R_IMM(1), 1
    R4_GLOBAL_LOAD_U16   11, 10, 40, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 11, R_IMM(16), 11
    R4_DS_STORE_B32      2, 11, 0x4700
    R4_S_BRANCH          .init_v
.init_hi:
    R4_GLOBAL_LOAD_B64   14, 5, 22, 0
    R4_GLOBAL_LOAD_B32   11, 6, 28, 0
    R4_GLOBAL_LOAD_B32   12, 6, 28, 4
    R4_GLOBAL_LOAD_B32   13, 6, 28, 8
    R4_GLOBAL_LOAD_B64   16, 5, 22, 2048
    R4_GLOBAL_LOAD_B32   18, 6, 28, 3072
    R4_GLOBAL_LOAD_B32   19, 6, 28, 3076
    R4_GLOBAL_LOAD_B32   20, 6, 28, 3080
    R4_S_WAIT_LOADCNT    0
    R4_DS_STORE_B64      5, 14, 0x1400
    R4_DS_STORE_B32      6, 11, 0x2C00
    R4_DS_STORE_B32      6, 12, 0x2C04
    R4_DS_STORE_B32      6, 13, 0x2C08
    R4_DS_STORE_B64      5, 16, 0x1C00
    R4_DS_STORE_B32      6, 18, 0x3800
    R4_DS_STORE_B32      6, 19, 0x3804
    R4_DS_STORE_B32      6, 20, 0x3808
.init_v:
    R4_S_CMP_LT_U32      3, R_IMM(3)
    R4_S_CBRANCH_SCC0    .init_done
    R4_V_LSHLREV_B32_E32 10, R_IMM(3), 0
    R4_V_ADD_NC_U32_E32  11, R_VSRC(8), 10
    R4_GLOBAL_LOAD_B64   14, 10, 24, 0
    R4_GLOBAL_LOAD_B32   16, 11, 30, 0
    R4_GLOBAL_LOAD_B32   17, 11, 30, 4
    R4_GLOBAL_LOAD_B32   18, 11, 30, 8
    R4_S_WAIT_LOADCNT    0
    R4_DS_STORE_B64      10, 14, 0x2000
    R4_DS_STORE_B32      11, 16, 0x3E00
    R4_DS_STORE_B32      11, 17, 0x3E04
    R4_DS_STORE_B32      11, 18, 0x3E08
.init_done:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_S_LOAD_B256       40, 0, 0x00
    R4_S_LOAD_B128       48, 0, 0x20
    R4_S_LOAD_B64        54, 0, 0x80
    R4_S_WAIT_KMCNT      0

    R4_S_LSHL_B32        16, 2, R_IMM(9)
    PF_S_ADD64_U32       40, 16
    R4_S_MOV_B32_LIT     16, 1536
    R4_S_MUL_I32         17, 2, 16
    PF_S_ADD64_U32       42, 17
    R4_S_MOV_B32_LIT     16, 768
    R4_S_MUL_I32         17, 2, 16
    PF_S_ADD64_U32       44, 17
    R4_S_LSHL_B32        16, 2, R_IMM(8)
    PF_S_ADD64_U32       46, 16
    PF_S_ADD64_U32       54, 16
    R4_S_LSHL_B32        16, 2, R_IMM(2)
    PF_S_ADD64_U32       48, 16
    R4_S_MUL_I32         16, 2, R_IMM(12)
    PF_S_ADD64_U32       50, 16

    R4_S_LSHL_B32        56, 5, R_IMM(9)
    R4_S_MOV_B32_LIT     16, 1536
    R4_S_MUL_I32         57, 5, 16
    R4_S_MOV_B32_LIT     16, 768
    R4_S_MUL_I32         58, 5, 16
    R4_S_LSHL_B32        59, 5, R_IMM(8)
    R4_S_LSHL_B32        60, 5, R_IMM(2)
    R4_S_MUL_I32         61, 5, R_IMM(12)

    R4_S_MOV_B32         14, R_IMM(0)

.tok_lp:
    R4_S_LOAD_B32        24, 48, 0
    R4_S_LOAD_B32        25, 50, 0
    R4_S_LOAD_B32        26, 50, 4
    R4_S_LOAD_B32        27, 50, 8
    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC0    .burst_hi
    R4_GLOBAL_LOAD_B32   10, 4, 40, 0
    R4_GLOBAL_LOAD_B32   26, 4, 42, 512
    R4_GLOBAL_LOAD_B32   27, 8, 44, 0
    R4_S_CMP_EQ_U32      3, R_IMM(0)
    R4_S_CBRANCH_SCC0    .burst_wait
    R4_GLOBAL_LOAD_B32   28, 2, 46, 0
    R4_S_BRANCH          .burst_wait
.burst_hi:
    R4_GLOBAL_LOAD_B32   10, 4, 42, 0
    R4_GLOBAL_LOAD_B32   26, 4, 42, 1024
    R4_S_CMP_LT_U32      3, R_IMM(3)
    R4_S_CBRANCH_SCC0    .burst_wait
    R4_GLOBAL_LOAD_B32   27, 8, 44, 0
.burst_wait:
    R4_S_WAIT_LOADCNT    0

    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC0    .conv_hi
    CONV1D_LDS_SILU_V3   10, 29, 0x2600, 0x1000
    CONV1D_LDS_SILU_V3   26, 26, 0x3200, 0x1800
    R4_S_BRANCH          .conv_ab_sum
.conv_hi:
    CONV1D_LDS_SILU_V3   10, 29, 0x2C00, 0x1400
    CONV1D_LDS_SILU_V3   26, 26, 0x3800, 0x1C00
.conv_ab_sum:
    R4_V_MUL_F32_E32     21, R_VSRC(29), 29
    R4_WAVE32_SUM_F32    21, 22
    R4_V_MUL_F32_E32     23, R_VSRC(26), 26
    R4_WAVE32_SUM_F32    23, 22
    R4_V_AND_B32_E32     22, R_IMM(31), 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 22
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_DS_STORE_B32      7, 21, 0x0F00
    R4_DS_STORE_B32      7, 23, 0x0F20
    R4_S_MOV_B32         S_EXEC_LO, 18

    R4_S_CMP_LT_U32      3, R_IMM(3)
    R4_S_CBRANCH_SCC0    .bar1
    R4_V_LSHLREV_B32_E32 22, R_IMM(3), 0
    R4_V_ADD_NC_U32_E32  23, R_VSRC(8), 22
    R4_DS_LOAD_B32       11, 23, 0x3E00
    R4_DS_LOAD_B32       12, 23, 0x3E04
    R4_DS_LOAD_B32       13, 23, 0x3E08
    R4_DS_LOAD_B64       14, 22, 0x2000
    R4_S_WAIT_DSCNT      0
    R4_V_LSHLREV_B32_E32 16, R_IMM(16), 14
    R4_V_AND_B32_E32     17, 52, 14
    R4_V_LSHLREV_B32_E32 18, R_IMM(16), 15
    R4_V_AND_B32_E32     19, 52, 15
    R4_V_MUL_F32_E32     20, R_VSRC(11), 16
    R4_V_FMAC_F32_E32    20, R_VSRC(12), 17
    R4_V_FMAC_F32_E32    20, R_VSRC(13), 18
    R4_V_FMAC_F32_E32    20, R_VSRC(27), 19
    R4_DS_STORE_B32      23, 12, 0x3E00
    R4_DS_STORE_B32      23, 13, 0x3E04
    R4_DS_STORE_B32      23, 27, 0x3E08
    PF_SILU_V            20, 21
    R4_DS_STORE_B32      8,  20, 0x0800
.bar1:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_S_LSHL_B32        18, 38, R_IMM(4)
    R4_V_MOV_B32_E32     22, 18
    R4_DS_LOAD_B32       16, 22, 0x0F00
    R4_DS_LOAD_B32       17, 22, 0x0F04
    R4_DS_LOAD_B32       18, 22, 0x0F08
    R4_DS_LOAD_B32       19, 22, 0x0F0C
    R4_DS_LOAD_B32       20, 22, 0x0F20
    R4_DS_LOAD_B32       21, 22, 0x0F24
    R4_DS_LOAD_B32       23, 22, 0x0F28
    R4_DS_LOAD_B32       24, 22, 0x0F2C
    R4_S_WAIT_DSCNT      0

    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    R4_V_ADD_F32_LIT     16, 0x358637BD, 16
    R4_V_RSQ_F32_E32     16, R_VSRC(16)

    R4_V_ADD_F32_E32     20, R_VSRC(20), 21
    R4_V_ADD_F32_E32     23, R_VSRC(23), 24
    R4_V_ADD_F32_E32     20, R_VSRC(20), 23
    R4_V_ADD_F32_LIT     20, 0x358637BD, 20
    R4_V_RSQ_F32_E32     20, R_VSRC(20)
    R4_V_MUL_F32_E32     26, R_VSRC(26), 20

    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC0    .st_k0k2
    R4_V_MUL_F32_LIT     16, 0x3DB504F3, 16
    R4_V_MUL_F32_E32     29, R_VSRC(29), 16
    R4_DS_STORE_B32      4, 29, 0x0000
    R4_DS_STORE_B32      4, 26, 0x0400
    R4_S_BRANCH          .decay_beta
.st_k0k2:
    R4_V_MUL_F32_E32     29, R_VSRC(29), 16
    R4_DS_STORE_B32      4, 29, 0x0200
    R4_DS_STORE_B32      4, 26, 0x0600

.decay_beta:
    R4_S_WAIT_KMCNT      0
    R4_V_MOV_B32_E32     10, 24
    R4_V_ADD_F32_E32     10, 13, 10
    R4_V_MUL_F32_LIT     11, 0x3FB8AA3B, 10
    R4_V_EXP_F32_E32     11, R_VSRC(11)
    R4_V_ADD_F32_E32     11, R_F1, 11
    R4_V_LOG_F32_E32     11, R_VSRC(11)
    R4_V_MUL_F32_LIT     11, 0x3F317218, 11
    R4_S_MOV_B32_LIT     28, 0x41A00000
    R4_V_CMP_LT_F32_E32  28, 10
    R4_V_CNDMASK_B32_E32 10, R_VSRC(11), 10
    R4_V_MUL_F32_E32     10, 12, 10
    R4_S_LOAD_B32        28, 0, 0x9C
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_EQ_U32      28, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m0_lb_ok
    R4_S_MOV_B32_LIT     28, 0xF149F2CA
.m0_lb_ok:
    R4_V_MAX_NUM_F32_E32 10, 28, 10
    R4_V_MUL_F32_LIT     10, 0x3FB8AA3B, 10
    R4_V_EXP_F32_E32     10, R_VSRC(10)
    R4_V_READFIRSTLANE_B32 24, 10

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

%assign _j 0
%rep 32
    R4_V_MUL_F32_E32     (32 + _j), 24, (32 + _j)
%assign _j (_j + 1)
%endrep

    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    HH_STEP_V3           0x0200, 0x0800, 0x0B00, 25
    HH_STEP_V3           0x0400, 0x0900, 0x4800, 26
    HH_STEP_V3           0x0600, 0x0A00, 0x0B00, 27

    DOT32_PIPE           0x0000
    R4_DS_STORE_B32      8, 12, 0x4800
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_S_CMP_EQ_U32      3, R_IMM(0)
    R4_S_CBRANCH_SCC0    .after_out_p1
    R4_DS_LOAD_B32       16, 2, 0x4800
    R4_DS_LOAD_B32       17, 2, 0x4900
    R4_DS_LOAD_B32       18, 2, 0x4A00
    R4_DS_LOAD_B32       19, 2, 0x4B00
    R4_DS_LOAD_B32       22, 2, 0x4700
    R4_S_WAIT_DSCNT      0

    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    PF_SILU_V            28, 21
    R4_V_MUL_F32_E32     16, R_VSRC(16), 28
    R4_V_MUL_F32_E32     20, R_VSRC(16), 16
    R4_WAVE32_SUM_F32    20, 21
    R4_V_AND_B32_E32     21, R_IMM(31), 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 21
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_DS_STORE_B32      7, 20, 0x0F40
    R4_S_MOV_B32         S_EXEC_LO, 18
.after_out_p1:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_S_CMP_EQ_U32      3, R_IMM(0)
    R4_S_CBRANCH_SCC0    .tok_next
    R4_V_MOV_B32_E32     25, R_IMM(0)
    R4_DS_LOAD_B32       20, 25, 0x0F40
    R4_DS_LOAD_B32       21, 25, 0x0F44
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     20, R_VSRC(20), 21
    R4_V_MUL_F32_LIT     20, 0x3C800000, 20
    R4_V_ADD_F32_LIT     20, 0x3727C5AC, 20
    R4_V_RSQ_F32_E32     20, R_VSRC(20)
    R4_V_MUL_F32_E32     16, R_VSRC(16), 20
    R4_V_MUL_F32_E32     16, R_VSRC(16), 22
    R4_GLOBAL_STORE_B32  2,  16, 54, 0

.tok_next:
    PF_S_ADD64_U32       40, 56
    PF_S_ADD64_U32       42, 57
    PF_S_ADD64_U32       44, 58
    PF_S_ADD64_U32       46, 59
    PF_S_ADD64_U32       48, 60
    PF_S_ADD64_U32       50, 61
    PF_S_ADD64_U32       54, 59

    R4_S_ADD_CO_U32      14, 14, R_IMM(1)
    R4_S_CMP_LT_U32      14, 4
    R4_S_CBRANCH_SCC1    .tok_lp

%assign _j 0
%rep 32
    R4_GLOBAL_STORE_B32  2, (32 + _j), 6, (_j * 256)
%assign _j (_j + 1)
%endrep

    R4_S_LOAD_B64        26, 0, 0x48
    R4_S_LOAD_B128       28, 0, 0x50
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32_LIT     16, 1536
    R4_S_MUL_I32         17, 2, 16
    PF_S_ADD64_U32       26, 17
    R4_S_MOV_B32_LIT     16, 4608
    R4_S_MUL_I32         17, 2, 16
    PF_S_ADD64_U32       28, 17
    R4_S_MOV_B32_LIT     16, 2304
    R4_S_MUL_I32         17, 2, 16
    PF_S_ADD64_U32       30, 17

    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC0    .wb_hi
    R4_DS_LOAD_B32       11, 6, 0x2600
    R4_DS_LOAD_B32       12, 6, 0x2604
    R4_DS_LOAD_B32       13, 6, 0x2608
    R4_DS_LOAD_B32       18, 6, 0x3200
    R4_DS_LOAD_B32       19, 6, 0x3204
    R4_DS_LOAD_B32       20, 6, 0x3208
    R4_S_WAIT_DSCNT      0
    R4_GLOBAL_STORE_B32  6, 11, 26, 0
    R4_GLOBAL_STORE_B32  6, 12, 26, 4
    R4_GLOBAL_STORE_B32  6, 13, 26, 8
    R4_GLOBAL_STORE_B32  6, 18, 28, 1536
    R4_GLOBAL_STORE_B32  6, 19, 28, 1540
    R4_GLOBAL_STORE_B32  6, 20, 28, 1544
    R4_S_BRANCH          .wb_v
.wb_hi:
    R4_DS_LOAD_B32       11, 6, 0x2C00
    R4_DS_LOAD_B32       12, 6, 0x2C04
    R4_DS_LOAD_B32       13, 6, 0x2C08
    R4_DS_LOAD_B32       18, 6, 0x3800
    R4_DS_LOAD_B32       19, 6, 0x3804
    R4_DS_LOAD_B32       20, 6, 0x3808
    R4_S_WAIT_DSCNT      0
    R4_GLOBAL_STORE_B32  6, 11, 28, 0
    R4_GLOBAL_STORE_B32  6, 12, 28, 4
    R4_GLOBAL_STORE_B32  6, 13, 28, 8
    R4_GLOBAL_STORE_B32  6, 18, 28, 3072
    R4_GLOBAL_STORE_B32  6, 19, 28, 3076
    R4_GLOBAL_STORE_B32  6, 20, 28, 3080
.wb_v:
    R4_S_CMP_LT_U32      3, R_IMM(3)
    R4_S_CBRANCH_SCC0    .done
    R4_V_LSHLREV_B32_E32 10, R_IMM(3), 0
    R4_V_ADD_NC_U32_E32  11, R_VSRC(8), 10
    R4_DS_LOAD_B32       16, 11, 0x3E00
    R4_DS_LOAD_B32       17, 11, 0x3E04
    R4_DS_LOAD_B32       18, 11, 0x3E08
    R4_S_WAIT_DSCNT      0
    R4_GLOBAL_STORE_B32  11, 16, 30, 0
    R4_GLOBAL_STORE_B32  11, 17, 30, 4
    R4_GLOBAL_STORE_B32  11, 18, 30, 8
    R4_S_BRANCH          .done

; ============================================================================
; MODE 1: GDP3_WY_PREP (Chunkwise Parallel WY, C_sub = 16, L = 48)
;   grid_x = n_heads * n_chunks * 256, block_x = 256, lds_bytes = 40960
;   tgid_x = h * n_chunks + c
; ============================================================================
.mode1_wy_prep:
    R4_S_ADD_CO_U32      6, 4, R_IMM(15)
    R4_S_LSHR_B32        6, 6, R_IMM(4)             ; s6 = n_chunks = (rows+15)>>4
    R4_S_MOV_B32         7, R_IMM(0)                ; s7 = h
    R4_S_MOV_B32         8, 2                       ; s8 = c
.m1_div_lp:
    R4_S_CMP_GE_U32      8, 6
    R4_S_CBRANCH_SCC0    .m1_div_done
    R4_S_SUB_CO_U32      8, 8, 6
    R4_S_ADD_CO_U32      7, 7, R_IMM(1)
    R4_S_BRANCH          .m1_div_lp
.m1_div_done:
    R4_S_LSHL_B32        9, 8, R_IMM(4)             ; s9 = r0 = c * 16
    R4_S_SUB_CO_U32      10, 4, 9                   ; rem = rows - r0
    R4_S_MOV_B32         16, R_IMM(16)
    PF_S_MIN_U32         10, 10, 16                 ; s10 = rc = min(16, rem)
    R4_S_MUL_I32         11, 10, R_IMM(3)           ; s11 = L = 3 * rc

    ; Compute s[70:71] = wy_ptr = wy_ws + tgid_x * 45056 (0xB000)
    R4_S_LOAD_B64        70, 0, 0x90
    R4_S_LOAD_B128       64, 0, 0x68                ; s[64:65]=A_log, s[66:67]=dt_bias
    R4_S_WAIT_KMCNT      0
    R4_S_MOV_B32_LIT     16, 45056
    R4_S_MUL_I32         17, 2, 16
    PF_S_ADD64_U32       70, 17

    ; Common thread coords
    R4_V_LSHRREV_B32_E32 10, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 3, 10                    ; s3 = wave (0..7)
    R4_S_LSHR_B32        38, 3, R_IMM(2)            ; s38 = half_wg (0 or 1)
    R4_S_LSHR_B32        39, 3, R_IMM(1)            ; s39 = qtr (0..3)
    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; v1 = lane (0..31)
    R4_V_AND_B32_E32     2, R_IMM(15), 0            ; v2 = l15 (0..15)
    R4_V_LSHRREV_B32_E32 3, R_IMM(4), 1             ; v3 = lhi (0 or 1)
    R4_S_MOV_B32_LIT     16, 127
    R4_V_AND_B32_E32     4, 16, 0                   ; v4 = ch128 (0..127)
    R4_V_LSHLREV_B32_E32 5, R_IMM(2), 4             ; v5 = ch128 * 4
    R4_V_LSHLREV_B32_E32 6, R_IMM(3), 4             ; v6 = ch128 * 8
    R4_V_ADD_NC_U32_E32  7, R_VSRC(5), 6            ; v7 = ch128 * 12
    R4_V_LSHLREV_B32_E32 8, R_IMM(2), 0             ; v8 = tid * 4
    R4_V_LSHLREV_B32_E32 9, R_IMM(3), 0             ; v9 = tid * 8
    R4_V_ADD_NC_U32_E32  10, R_VSRC(8), 9           ; v10 = tid * 12
    R4_S_MOV_B32_LIT     52, 0xFFFF0000

    ; --- Step 1A: Compute s12 = -exp(A_log[h]), s13 = dt_bias[h] ---
    R4_S_LSHL_B32        16, 7, R_IMM(1)
    PF_S_ADD64_U32       64, 16
    PF_S_ADD64_U32       66, 16
    R4_V_MOV_B32_E32     25, R_IMM(0)
    R4_GLOBAL_LOAD_U16   12, 25, 64, 0
    R4_GLOBAL_LOAD_U16   13, 25, 66, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 12, R_IMM(16), 12
    R4_V_LSHLREV_B32_E32 13, R_IMM(16), 13
    R4_V_MUL_F32_LIT     12, 0x3FB8AA3B, 12
    R4_V_EXP_F32_E32     12, R_VSRC(12)
    R4_V_MUL_F32_E32     12, R_FN1, 12
    R4_V_READFIRSTLANE_B32 12, 12                   ; s12 = -exp(A_log[h])
    R4_V_READFIRSTLANE_B32 13, 13                   ; s13 = dt_bias[h]

    ; --- Cache conv_w into LDS 0x5800..0x6DFF (5.5 KiB) ---
    ;   q_cw: 0x5800 (1024B), k_cw: 0x5C00 (3072B), v_cw: 0x6800 (1536B)
    R4_S_LOAD_B256       20, 0, 0x30                ; s20:q_cw, s22:k_cw, s24:v_cw, s26:q_st
    R4_S_LOAD_B128       28, 0, 0x50                ; s28:k_st, s30:v_st
    R4_S_LOAD_B256       40, 0, 0x00                ; s40:q_in, s42:k_in, s44:v_in, s46:gate_in
    R4_S_LOAD_B128       48, 0, 0x20                ; s48:decay_logit, s50:beta_logit
    R4_S_WAIT_KMCNT      0

    ; Offset conv_w & conv_st & input ptrs by head h (s7)
    R4_S_LSHL_B32        16, 7, R_IMM(10)           ; h * 1024
    PF_S_ADD64_U32       20, 16
    R4_S_MOV_B32_LIT     16, 3072
    R4_S_MUL_I32         17, 7, 16
    PF_S_ADD64_U32       22, 17
    R4_S_MOV_B32_LIT     16, 1536
    R4_S_MUL_I32         17, 7, 16
    PF_S_ADD64_U32       24, 17
    PF_S_ADD64_U32       26, 17
    R4_S_MOV_B32_LIT     16, 4608
    R4_S_MUL_I32         17, 7, 16
    PF_S_ADD64_U32       28, 17
    R4_S_MOV_B32_LIT     16, 2304
    R4_S_MUL_I32         17, 7, 16
    PF_S_ADD64_U32       30, 17

    R4_S_LSHL_B32        16, 7, R_IMM(9)            ; h * 512
    PF_S_ADD64_U32       40, 16
    R4_S_MOV_B32_LIT     16, 1536
    R4_S_MUL_I32         17, 7, 16
    PF_S_ADD64_U32       42, 17
    R4_S_MOV_B32_LIT     16, 768
    R4_S_MUL_I32         17, 7, 16
    PF_S_ADD64_U32       44, 17
    R4_S_LSHL_B32        16, 7, R_IMM(2)            ; h * 4
    PF_S_ADD64_U32       48, 16
    R4_S_MUL_I32         16, 7, R_IMM(12)           ; h * 12
    PF_S_ADD64_U32       50, 16

    ; Row strides (bytes): s56=q(H*512), s57=k(H*1536), s58=v(H*768), s60=decay(H*4), s61=beta(H*12)
    R4_S_LSHL_B32        56, 5, R_IMM(9)
    R4_S_MOV_B32_LIT     16, 1536
    R4_S_MUL_I32         57, 5, 16
    R4_S_MOV_B32_LIT     16, 768
    R4_S_MUL_I32         58, 5, 16
    R4_S_LSHL_B32        60, 5, R_IMM(2)
    R4_S_MUL_I32         61, 5, R_IMM(12)

    ; Coop load q_cw (0x5800), k_cw (0x5C00), v_cw (0x6800)
    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m1_cw_hi
    R4_GLOBAL_LOAD_B64   14, 6, 20, 0               ; q_cw
    R4_GLOBAL_LOAD_B64   16, 6, 22, 1024            ; k1_cw
    R4_S_WAIT_LOADCNT    0
    R4_DS_STORE_B64      6, 14, 0x5800
    R4_DS_STORE_B64      6, 16, 0x6000
    R4_S_BRANCH          .m1_cw_v
.m1_cw_hi:
    R4_GLOBAL_LOAD_B64   14, 6, 22, 0               ; k0_cw
    R4_GLOBAL_LOAD_B64   16, 6, 22, 2048            ; k2_cw
    R4_S_WAIT_LOADCNT    0
    R4_DS_STORE_B64      6, 14, 0x5C00
    R4_DS_STORE_B64      6, 16, 0x6400
.m1_cw_v:
    R4_S_CMP_LT_U32      39, R_IMM(3)
    R4_S_CBRANCH_SCC0    .m1_gb_prep
    R4_GLOBAL_LOAD_B64   14, 9, 24, 0               ; v_cw (192 threads * 8B = 1536B)
    R4_S_WAIT_LOADCNT    0
    R4_DS_STORE_B64      9, 14, 0x6800

.m1_gb_prep:
    ; Wave 0, lanes 0..15 compute g_log[t] -> 0x8E00 and B[3t+0..2] -> 0x8E40
    R4_S_CMP_EQ_U32      3, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m1_s1a_bar
    R4_V_CMP_GT_U32_E32  R_IMM(16), 0
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_gb_w0_done

    R4_V_MOV_B32_E32     14, R_IMM(0)               ; default g_log = 0
    R4_V_MOV_B32_E32     15, R_IMM(0)               ; default b0 = 0
    R4_V_MOV_B32_E32     16, R_IMM(0)               ; default b1 = 0
    R4_V_MOV_B32_E32     17, R_IMM(0)               ; default b2 = 0
    R4_V_CMP_GT_U32_E32  10, 0                      ; rc > t ?
    R4_S_AND_SAVEEXEC_B32 19, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_gb_st
    R4_V_ADD_NC_U32_E32  20, 9, 0                   ; g = r0 + t
    R4_V_MUL_LO_U32      21, 60, R_VSRC(20)         ; g * H * 4
    R4_V_MUL_LO_U32      22, 61, R_VSRC(20)         ; g * H * 12
    R4_GLOBAL_LOAD_B32   14, 21, 48, 0              ; decay_logit[g, h]
    R4_GLOBAL_LOAD_B32   15, 22, 50, 0              ; beta_logit[g, h, 0]
    R4_GLOBAL_LOAD_B32   16, 22, 50, 4              ; beta_logit[g, h, 1]
    R4_GLOBAL_LOAD_B32   17, 22, 50, 8              ; beta_logit[g, h, 2]
    R4_S_WAIT_LOADCNT    0

    ; g_log = max(-exp(A_log) * softplus(decay + dt_bias), -1e30)
    R4_V_ADD_F32_E32     14, 13, 14
    R4_V_MUL_F32_LIT     20, 0x3FB8AA3B, 14
    R4_V_EXP_F32_E32     20, R_VSRC(20)
    R4_V_ADD_F32_E32     20, R_F1, 20
    R4_V_LOG_F32_E32     20, R_VSRC(20)
    R4_V_MUL_F32_LIT     20, 0x3F317218, 20
    R4_S_MOV_B32_LIT     16, 0x41A00000
    R4_V_CMP_LT_F32_E32  16, 14
    R4_V_CNDMASK_B32_E32 14, R_VSRC(20), 14
    R4_V_MUL_F32_E32     14, 12, 14
    R4_S_LOAD_B32        16, 0, 0x9C
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_EQ_U32      16, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m1_lb_ok
    R4_S_MOV_B32_LIT     16, 0xF149F2CA
.m1_lb_ok:
    R4_V_MAX_NUM_F32_E32 14, 16, 14

    ; sigmoid(beta[0..2])
%assign _u 0
%rep 3
    R4_V_MUL_F32_LIT     (15 + _u), 0xBFB8AA3B, (15 + _u)
    R4_V_EXP_F32_E32     (15 + _u), R_VSRC(15 + _u)
    R4_V_ADD_F32_E32     (15 + _u), R_F1, (15 + _u)
    R4_V_RCP_F32_E32     (15 + _u), R_VSRC(15 + _u)
%assign _u (_u + 1)
%endrep
.m1_gb_st:
    R4_S_MOV_B32         S_EXEC_LO, 19
    R4_DS_STORE_B32      8, 14, 0x8E00              ; g_log[t]
    R4_DS_STORE_B32      10, 15, 0x8E40             ; B[3t+0] (v10 = t * 12)
    R4_DS_STORE_B32      10, 16, 0x8E44             ; B[3t+1]
    R4_DS_STORE_B32      10, 17, 0x8E48             ; B[3t+2]
    R4_S_WAIT_DSCNT      0

    ; Lane 0 computes inclusive prefix sum G_tok[0..15] + stores g_end to wy_ptr+0xA600
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 19, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_gb_p_done
    R4_V_MOV_B32_E32     20, R_IMM(0)               ; running G_sum = 0.0f
    R4_V_MOV_B32_E32     21, R_IMM(0)               ; byte off = 0
    R4_S_MOV_B32         16, R_IMM(0)               ; t = 0..15
.m1_gsum_lp:
    R4_DS_LOAD_B32       22, 21, 0x8E00
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     20, R_VSRC(20), 22
    R4_DS_STORE_B32      21, 20, 0x8E00             ; G_tok[t] (for t>=rc, g_log=0 -> holds G_end)
    R4_V_ADD_NC_U32_E32  21, R_IMM(4), 21
    R4_S_ADD_CO_U32      16, 16, R_IMM(1)
    R4_S_CMP_LT_U32      16, R_IMM(16)
    R4_S_CBRANCH_SCC1    .m1_gsum_lp
    ; g_end = exp(G_tok[15] == G_tok[rc-1]) -> store wy_ptr + 0xA600 & LDS 0x8F80
    R4_V_MOV_B32_E32     21, R_IMM(0)
    R4_DS_STORE_B32      21, 20, 0x8F80             ; G_end (log space)
    R4_V_MUL_F32_LIT     20, 0x3FB8AA3B, 20
    R4_V_EXP_F32_E32     20, R_VSRC(20)
    R4_GLOBAL_STORE_B32  21, 20, 70, 0xA600         ; g_end_f32
.m1_gb_p_done:
    R4_S_MOV_B32         S_EXEC_LO, 19
.m1_gb_w0_done:
    R4_S_MOV_B32         S_EXEC_LO, 18

.m1_s1a_bar:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; --- Step 1B: Parallel Conv1D + SiLU + L2-norm for t = 0..rc-1 ---
    ; Precompute permanent offsets:
    ;   v11 = wave * 4 (for L2-norm red 0x8F00/0x8F20)
    ;   v30 = ch128 * 2 (FP16 row offset)
    ;   v31 = dv * 96 + u_v * 2 (BV_f16_T base offset for qtr < 3)
    R4_S_LSHL_B32        16, 3, R_IMM(2)
    R4_V_MOV_B32_E32     11, 16                     ; v11 = wave * 4
    R4_V_LSHLREV_B32_E32 30, R_IMM(1), 4            ; v30 = ch128 * 2
    R4_V_AND_B32_E32     12, R_IMM(63), 0           ; dv = tid & 63
    R4_S_MOV_B32_LIT     16, 96
    R4_V_MUL_LO_U32      31, 16, R_VSRC(12)         ; dv * 96
    R4_S_LSHL_B32        16, 39, R_IMM(1)           ; qtr * 2 = u_v * 2
    R4_V_ADD_NC_U32_E32  31, 16, 31                 ; v31 = dv * 96 + u_v * 2

    R4_S_MOV_B32         15, R_IMM(0)               ; s15 = t = 0..rc-1
.m1_conv_lp:
    R4_S_ADD_CO_U32      14, 9, 15                  ; s14 = g = r0 + t

    ; Load 4 taps for Pass A (v22..v25) and Pass B (v26..v29)
    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m1_ld_hi
    ; half_wg == 0: Pass A = q, Pass B = k1
    M1_LOAD_TAP 0, 22, 40, 0,   56, 26, 0,    5, 7, qa
    M1_LOAD_TAP 1, 23, 40, 0,   56, 26, 0,    5, 7, qa
    M1_LOAD_TAP 2, 24, 40, 0,   56, 26, 0,    5, 7, qa
    M1_LOAD_TAP 3, 25, 40, 0,   56, 26, 0,    5, 7, qa
    M1_LOAD_TAP 0, 26, 42, 512, 57, 28, 1536, 5, 7, k1
    M1_LOAD_TAP 1, 27, 42, 512, 57, 28, 1536, 5, 7, k1
    M1_LOAD_TAP 2, 28, 42, 512, 57, 28, 1536, 5, 7, k1
    M1_LOAD_TAP 3, 29, 42, 512, 57, 28, 1536, 5, 7, k1
    R4_S_BRANCH          .m1_ld_v
.m1_ld_hi:
    ; half_wg == 1: Pass A = k0, Pass B = k2
    M1_LOAD_TAP 0, 22, 42, 0,    57, 28, 0,    5, 7, k0
    M1_LOAD_TAP 1, 23, 42, 0,    57, 28, 0,    5, 7, k0
    M1_LOAD_TAP 2, 24, 42, 0,    57, 28, 0,    5, 7, k0
    M1_LOAD_TAP 3, 25, 42, 0,    57, 28, 0,    5, 7, k0
    M1_LOAD_TAP 0, 26, 42, 1024, 57, 28, 3072, 5, 7, k2
    M1_LOAD_TAP 1, 27, 42, 1024, 57, 28, 3072, 5, 7, k2
    M1_LOAD_TAP 2, 28, 42, 1024, 57, 28, 3072, 5, 7, k2
    M1_LOAD_TAP 3, 29, 42, 1024, 57, 28, 3072, 5, 7, k2
.m1_ld_v:
    R4_S_CMP_LT_U32      39, R_IMM(3)
    R4_S_CBRANCH_SCC0    .m1_ld_wait
    M1_LOAD_TAP 0, 32, 44, 0, 58, 30, 0, 8, 10, vv
    M1_LOAD_TAP 1, 33, 44, 0, 58, 30, 0, 8, 10, vv
    M1_LOAD_TAP 2, 34, 44, 0, 58, 30, 0, 8, 10, vv
    M1_LOAD_TAP 3, 35, 44, 0, 58, 30, 0, 8, 10, vv
.m1_ld_wait:
    R4_S_WAIT_LOADCNT    0

    ; Conv4 + SiLU for Pass A -> v22, Pass B -> v26
    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m1_c_hi
    M1_CONV4_SILU        22, 23, 24, 25, 0x5800, 6, 22
    M1_CONV4_SILU        26, 27, 28, 29, 0x6000, 6, 26
    R4_S_BRANCH          .m1_c_sum
.m1_c_hi:
    M1_CONV4_SILU        22, 23, 24, 25, 0x5C00, 6, 22
    M1_CONV4_SILU        26, 27, 28, 29, 0x6400, 6, 26
.m1_c_sum:
    R4_V_MUL_F32_E32     23, R_VSRC(22), 22
    R4_WAVE32_SUM_F32    23, 24
    R4_V_MUL_F32_E32     25, R_VSRC(26), 26
    R4_WAVE32_SUM_F32    25, 24
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_DS_STORE_B32      11, 23, 0x8F00
    R4_DS_STORE_B32      11, 25, 0x8F20
    R4_S_MOV_B32         S_EXEC_LO, 18

    ; Conv4 + SiLU for V (qtr < 3) -> * B[3*t + u_v] -> f16 -> BV_f16_T[dv, 3*t + u_v]
    R4_S_CMP_LT_U32      39, R_IMM(3)
    R4_S_CBRANCH_SCC0    .m1_c_bar
    M1_CONV4_SILU        32, 33, 34, 35, 0x6800, 9, 32
    R4_S_MUL_I32         16, 15, R_IMM(3)           ; 3*t
    R4_S_ADD_CO_U32      16, 16, 39                 ; 3*t + u_v
    R4_S_LSHL_B32        17, 16, R_IMM(2)           ; * 4
    R4_V_MOV_B32_E32     18, 17
    R4_DS_LOAD_B32       19, 18, 0x8E40             ; B[3*t + u_v]
    R4_S_WAIT_DSCNT      0
    R4_V_MUL_F32_E32     32, R_VSRC(32), 19         ; B * V
    R4_V_CVT_F16_F32_E32 32, R_VSRC(32)
    R4_S_MUL_I32         16, 15, R_IMM(6)           ; 3*t * 2 = t * 6
    R4_V_ADD_NC_U32_E32  18, 16, 31                 ; dv*96 + (3*t + u_v)*2
    PF_DS_STORE_B16      18, 32, 0x4000             ; BV_f16_T[dv, 3*t + u_v]
.m1_c_bar:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; L2-norm Pass A (v22) & Pass B (v26) -> pack FP16x2 -> store Q_f16, Q_dec_f16, K_f16
    R4_S_LSHL_B32        18, 38, R_IMM(4)
    R4_V_MOV_B32_E32     19, 18
    R4_DS_LOAD_B32       16, 19, 0x8F00
    R4_DS_LOAD_B32       17, 19, 0x8F04
    R4_DS_LOAD_B32       18, 19, 0x8F08
    R4_DS_LOAD_B32       20, 19, 0x8F0C
    R4_DS_LOAD_B32       21, 19, 0x8F20
    R4_DS_LOAD_B32       23, 19, 0x8F24
    R4_DS_LOAD_B32       24, 19, 0x8F28
    R4_DS_LOAD_B32       25, 19, 0x8F2C
    R4_S_LSHL_B32        16, 15, R_IMM(2)
    R4_V_MOV_B32_E32     27, 16
    R4_DS_LOAD_B32       28, 27, 0x8E00             ; G_tok[t]
    R4_S_WAIT_DSCNT      0

    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 20
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    R4_V_ADD_F32_LIT     16, 0x358637BD, 16
    R4_V_RSQ_F32_E32     16, R_VSRC(16)

    R4_V_ADD_F32_E32     21, R_VSRC(21), 23
    R4_V_ADD_F32_E32     24, R_VSRC(24), 25
    R4_V_ADD_F32_E32     21, R_VSRC(21), 24
    R4_V_ADD_F32_LIT     21, 0x358637BD, 21
    R4_V_RSQ_F32_E32     21, R_VSRC(21)
    R4_V_MUL_F32_E32     26, R_VSRC(26), 21         ; k1_hat or k2_hat

    R4_S_MUL_I32         16, 15, R_IMM(3)           ; 3*t
    R4_S_LSHL_B32        16, 16, R_IMM(8)           ; (3*t) * 256
    R4_S_LSHL_B32        17, 15, R_IMM(8)           ; t * 256

    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m1_st_k0k2

    ; half_wg == 0: q_hat (unit L2, 1/sqrt(128) deferred to Mode 2 FP32) -> Q_f16 + Q_dec_f16
    R4_V_MUL_F32_E32     22, R_VSRC(22), 16         ; q_hat (unit norm preserves FP16 range)
    R4_V_MUL_F32_LIT     28, 0x3FB8AA3B, 28
    R4_V_EXP_F32_E32     28, R_VSRC(28)             ; exp(G_tok[t])
    R4_V_MUL_F32_E32     29, R_VSRC(22), 28         ; q_dec = q_hat * exp(G_tok[t])

    R4_V_MOV_B32_DPP     23, 22, 0x00B1
    PF_PACK_2F16_RNE     24, 22, 23, 23             ; Q_f16 pair (RNE)
    R4_V_MOV_B32_DPP     23, 29, 0x00B1
    PF_PACK_2F16_RNE     25, 29, 23, 23             ; Q_dec_f16 pair (RNE)
    R4_V_MOV_B32_DPP     23, 26, 0x00B1
    PF_PACK_2F16_RNE     27, 26, 23, 23             ; K1_f16 pair (RNE)

    R4_V_AND_B32_E32     28, R_IMM(1), 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 28
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_V_ADD_NC_U32_E32  20, 17, 30                 ; t*256 + ch*2
    R4_DS_STORE_B32      20, 24, 0x3000             ; Q_f16[t, ch]
    R4_GLOBAL_STORE_B32  20, 25, 70, 0x9000         ; Q_dec_f16[t, ch]
    R4_V_ADD_NC_U32_E32  21, 16, 30                 ; (3*t)*256 + ch*2
    R4_DS_STORE_B32      21, 27, 0x0100             ; K_f16[3*t + 1, ch]
    R4_S_MOV_B32         S_EXEC_LO, 18
    R4_S_BRANCH          .m1_conv_next

.m1_st_k0k2:
    ; half_wg == 1: k0_hat -> K_f16[3t+0], k2_hat -> K_f16[3t+2]
    R4_V_MUL_F32_E32     22, R_VSRC(22), 16         ; k0_hat
    R4_V_MOV_B32_DPP     23, 22, 0x00B1
    PF_PACK_2F16_RNE     24, 22, 23, 23
    R4_V_MOV_B32_DPP     23, 26, 0x00B1
    PF_PACK_2F16_RNE     27, 26, 23, 23
    R4_V_AND_B32_E32     28, R_IMM(1), 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 28
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_V_ADD_NC_U32_E32  21, 16, 30                 ; (3*t)*256 + ch*2
    R4_DS_STORE_B32      21, 24, 0x0000             ; K_f16[3*t + 0, ch]
    R4_DS_STORE_B32      21, 27, 0x0200             ; K_f16[3*t + 2, ch]
    R4_S_MOV_B32         S_EXEC_LO, 18

.m1_conv_next:
    R4_S_ADD_CO_U32      15, 15, R_IMM(1)
    R4_S_CMP_LT_U32      15, 10                     ; t < rc
    R4_S_CBRANCH_SCC1    .m1_conv_lp

    ; --- Tail Zero-Pad if rc < 16 (zero Q_f16[rc..15], Q_dec_f16[rc..15], K_f16[L..47], BV_f16_T[:, L..47]) ---
    R4_S_CMP_LT_U32      10, R_IMM(16)
    R4_S_CBRANCH_SCC0    .m1_s1_done
    R4_V_MOV_B32_E32     24, R_IMM(0)
    R4_S_MOV_B32         15, 10                     ; t = rc..15
.m1_zpad_lp:
    R4_S_LSHL_B32        17, 15, R_IMM(8)           ; t * 256
    R4_S_MUL_I32         16, 15, R_IMM(3)
    R4_S_LSHL_B32        16, 16, R_IMM(8)           ; (3*t) * 256
    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m1_zpad_k
    R4_V_AND_B32_E32     28, R_IMM(1), 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 28
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_V_ADD_NC_U32_E32  20, 17, 30
    R4_DS_STORE_B32      20, 24, 0x3000
    R4_GLOBAL_STORE_B32  20, 24, 70, 0x9000
    R4_V_ADD_NC_U32_E32  21, 16, 30
    R4_DS_STORE_B32      21, 24, 0x0100
    R4_S_MOV_B32         S_EXEC_LO, 18
    R4_S_BRANCH          .m1_zpad_v
.m1_zpad_k:
    R4_V_AND_B32_E32     28, R_IMM(1), 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 28
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_V_ADD_NC_U32_E32  21, 16, 30
    R4_DS_STORE_B32      21, 24, 0x0000
    R4_DS_STORE_B32      21, 24, 0x0200
    R4_S_MOV_B32         S_EXEC_LO, 18
.m1_zpad_v:
    R4_S_CMP_LT_U32      39, R_IMM(3)
    R4_S_CBRANCH_SCC0    .m1_zpad_next
    R4_S_MUL_I32         16, 15, R_IMM(6)
    R4_V_ADD_NC_U32_E32  18, 16, 31
    PF_DS_STORE_B16      18, 24, 0x4000
.m1_zpad_next:
    R4_S_ADD_CO_U32      15, 15, R_IMM(1)
    R4_S_CMP_LT_U32      15, R_IMM(16)
    R4_S_CBRANCH_SCC1    .m1_zpad_lp

.m1_s1_done:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; ========================================================================
    ; Mode 1 — Step 2: KK (6 lower-tri tiles, Waves 0..5) + QK_c (3 tiles, Waves 6..7)
    ;   Via native 16x16x16 FP16 WMMA (K=128 = 8 WMMAs/tile)
    ; ========================================================================
    ; Precompute WMMA base LDS offset for row (l15) & k-half (lhi):
    ;   v12 = l15 * 256 + lhi * 16
    R4_V_LSHLREV_B32_E32 12, R_IMM(8), 2            ; l15 * 256
    R4_V_LSHLREV_B32_E32 13, R_IMM(4), 3            ; lhi * 16
    R4_V_ADD_NC_U32_E32  12, R_VSRC(12), 13

    R4_S_CMP_LT_U32      3, R_IMM(6)
    R4_S_CBRANCH_SCC0    .m1_step2_qk

    ; --- Waves 0..5: Map wave -> (ti, tj) in {(0,0),(1,0),(1,1),(2,0),(2,1),(2,2)} ---
    ; w=0:(0,0), w=1:(1,0), w=2:(1,1), w=3:(2,0), w=4:(2,1), w=5:(2,2)
    R4_S_MOV_B32         16, R_IMM(0)               ; s16 = ti
    R4_S_MOV_B32         17, R_IMM(0)               ; s17 = tj
    R4_S_CMP_EQ_U32      3, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m1_kk_go
    R4_S_MOV_B32         16, R_IMM(1)
    R4_S_CMP_EQ_U32      3, R_IMM(1)
    R4_S_CBRANCH_SCC1    .m1_kk_go
    R4_S_MOV_B32         17, R_IMM(1)
    R4_S_CMP_EQ_U32      3, R_IMM(2)
    R4_S_CBRANCH_SCC1    .m1_kk_go
    R4_S_MOV_B32         16, R_IMM(2)
    R4_S_MOV_B32         17, R_IMM(0)
    R4_S_CMP_EQ_U32      3, R_IMM(3)
    R4_S_CBRANCH_SCC1    .m1_kk_go
    R4_S_MOV_B32         17, R_IMM(1)
    R4_S_CMP_EQ_U32      3, R_IMM(4)
    R4_S_CBRANCH_SCC1    .m1_kk_go
    R4_S_MOV_B32         17, R_IMM(2)
.m1_kk_go:
    R4_S_LSHL_B32        18, 16, R_IMM(12)          ; ti * 4096
    R4_S_LSHL_B32        19, 17, R_IMM(12)          ; tj * 4096
    R4_V_ADD_NC_U32_E32  14, 18, 12                 ; A LDS addr (K_f16[ti*16 + l15, k])
    R4_V_ADD_NC_U32_E32  15, 19, 12                 ; B LDS addr (K_f16[tj*16 + l15, k])

%assign _kb 0
%rep 8
    R4_DS_LOAD_B128      16, 14, (_kb * 32)
    R4_DS_LOAD_B128      20, 15, (_kb * 32)
    R4_S_WAIT_DSCNT      0
    %if _kb == 0
        PF_V_WMMA_F32_16X16X16_F16 32, R_VSRC(16), R_VSRC(20), R_IMM(0)
    %else
        PF_V_WMMA_F32_16X16X16_F16 32, R_VSRC(16), R_VSRC(20), R_VSRC(32)
    %endif
%assign _kb (_kb + 1)
%endrep

    ; Apply B[i] * exp(G[i] - G[j]) for i > j, 1.0 for i == j, 0.0 for i < j -> AT_f32[i, j] (0x5800)
    R4_S_LSHL_B32        18, 16, R_IMM(4)           ; ti * 16
    R4_S_LSHL_B32        19, 17, R_IMM(4)           ; tj * 16
    R4_V_ADD_NC_U32_E32  24, 19, 2                  ; v24 = j = tj*16 + l15
    R4_S_MOV_B32_LIT     20, 21846
    R4_V_MUL_LO_U32      25, 20, R_VSRC(24)
    R4_V_LSHRREV_B32_E32 25, R_IMM(16), 25          ; t_j = j // 3
    R4_V_LSHLREV_B32_E32 25, R_IMM(2), 25
    R4_DS_LOAD_B32       26, 25, 0x8E00             ; v26 = G_j = G_tok[t_j]
    R4_V_LSHLREV_B32_E32 27, R_IMM(3), 3            ; lhi * 8
    R4_V_ADD_NC_U32_E32  27, 18, 27                 ; v27 = i_base = ti*16 + lhi*8
    R4_S_MOV_B32_LIT     21, 192
    R4_V_MUL_LO_U32      28, 21, R_VSRC(27)         ; i_base * 192
    R4_V_LSHLREV_B32_E32 29, R_IMM(2), 24           ; j * 4
    R4_V_ADD_NC_U32_E32  28, R_VSRC(28), 29         ; v28 = AT_f32 base off for (i_base, j)
    R4_S_WAIT_DSCNT      0

%assign _r 0
%rep 8
    R4_V_ADD_NC_U32_E32  22, R_IMM(_r), 27          ; i = i_base + _r
    R4_V_MUL_LO_U32      23, 20, R_VSRC(22)
    R4_V_LSHRREV_B32_E32 23, R_IMM(16), 23          ; t_i = i // 3
    R4_V_LSHLREV_B32_E32 23, R_IMM(2), 23
    R4_DS_LOAD_B32       25, 23, 0x8E00             ; G_i
    R4_V_LSHLREV_B32_E32 23, R_IMM(2), 22
    R4_DS_LOAD_B32       29, 23, 0x8E40             ; B_i
    R4_S_WAIT_DSCNT      0
    R4_V_SUB_F32_E32     25, R_VSRC(25), 26         ; G_i - G_j
    R4_V_MUL_F32_LIT     25, 0x3FB8AA3B, 25
    R4_V_EXP_F32_E32     25, R_VSRC(25)             ; exp(G_i - G_j)
    R4_V_MUL_F32_E32     25, R_VSRC(25), 29         ; B_i * exp(G_i - G_j)
    R4_V_MUL_F32_E32     25, R_VSRC(32 + _r), 25    ; A[i, j]
    ; Mask: i > j -> A[i,j], i == j -> 1.0, i < j -> 0.0
    R4_V_MOV_B32_E32     29, R_IMM(0)
    R4_V_CMP_GT_U32_E32  R_VSRC(22), 24             ; i > j ?
    R4_V_CNDMASK_B32_E32 25, R_VSRC(29), 25
    R4_V_MOV_B32_E32     29, R_F1
    R4_V_CMP_EQ_U32_E32  R_VSRC(22), 24             ; i == j ?
    R4_V_CNDMASK_B32_E32 25, R_VSRC(25), 29
    R4_DS_STORE_B32      28, 25, (0x5800 + _r * 192)
%assign _r (_r + 1)
%endrep
    R4_S_BRANCH          .m1_step2_bar

.m1_step2_qk:
    ; --- Waves 6 & 7: QK_c[16, 48] = Q_f16 @ K_f16^T -> wy_ptr+0xA000 ---
    ; Wave 6 does tj=0 and tj=1; Wave 7 does tj=2 AND zeroes upper-tri AT_f32
    R4_S_CMP_EQ_U32      3, R_IMM(6)
    R4_S_CBRANCH_SCC0    .m1_w7_qk
    R4_S_MOV_B32         17, R_IMM(0)               ; tj = 0
    R4_S_MOV_B32         18, R_IMM(2)               ; end = 2 (does tj=0, 1)
    R4_S_BRANCH          .m1_qk_lp
.m1_w7_qk:
    ; Wave 7: first zero upper-tri blocks (0,1), (0,2), (1,2) of AT_f32 (0x5800)
    R4_V_MOV_B32_E32     24, R_IMM(0)
    R4_V_LSHLREV_B32_E32 25, R_IMM(2), 1            ; lane * 4 (0..124 -> covers cols 16..47 for 1 row)
    R4_S_MOV_B32         16, R_IMM(0)               ; row = 0..15 (cols 16..47 = 32 floats)
.m1_zup1:
    R4_S_MOV_B32_LIT     17, 192
    R4_S_MUL_I32         17, 16, 17
    R4_V_ADD_NC_U32_E32  26, 17, 25
    R4_DS_STORE_B32      26, 24, (0x5800 + 64)      ; AT[row, 16..47] = 0
    R4_S_ADD_CO_U32      16, 16, R_IMM(1)
    R4_S_CMP_LT_U32      16, R_IMM(16)
    R4_S_CBRANCH_SCC1    .m1_zup1
    ; Rows 16..31, cols 32..47 (16 floats -> lanes 0..15)
    R4_V_CMP_GT_U32_E32  R_IMM(16), 1
    R4_S_AND_SAVEEXEC_B32 19, S_VCC_LO
    R4_S_MOV_B32         16, R_IMM(16)
.m1_zup2:
    R4_S_MOV_B32_LIT     17, 192
    R4_S_MUL_I32         17, 16, 17
    R4_V_ADD_NC_U32_E32  26, 17, 25
    R4_DS_STORE_B32      26, 24, (0x5800 + 128)     ; AT[row, 32..47] = 0
    R4_S_ADD_CO_U32      16, 16, R_IMM(1)
    R4_S_CMP_LT_U32      16, R_IMM(32)
    R4_S_CBRANCH_SCC1    .m1_zup2
    R4_S_MOV_B32         S_EXEC_LO, 19

    R4_S_MOV_B32         17, R_IMM(2)               ; tj = 2
    R4_S_MOV_B32         18, R_IMM(3)               ; end = 3

.m1_qk_lp:
    R4_S_LSHL_B32        19, 17, R_IMM(12)          ; tj * 4096
    R4_V_ADD_NC_U32_E32  15, 19, 12                 ; B = K_f16[tj*16 + l15, k]
%assign _kb 0
%rep 8
    R4_DS_LOAD_B128      16, 12, (0x3000 + _kb * 32) ; A = Q_f16[l15, k]
    R4_DS_LOAD_B128      20, 15, (_kb * 32)          ; B = K_f16[tj*16 + l15, k]
    R4_S_WAIT_DSCNT      0
    %if _kb == 0
        PF_V_WMMA_F32_16X16X16_F16 32, R_VSRC(16), R_VSRC(20), R_IMM(0)
    %else
        PF_V_WMMA_F32_16X16X16_F16 32, R_VSRC(16), R_VSRC(20), R_VSRC(32)
    %endif
%assign _kb (_kb + 1)
%endrep

    ; Apply causal mask (j <= 3*t + 2) & exp(G_t - G_j) -> pack FP16x2 -> wy_ptr+0xA000
    R4_S_LSHL_B32        19, 17, R_IMM(4)           ; tj * 16
    R4_V_ADD_NC_U32_E32  24, 19, 2                  ; v24 = j = tj*16 + l15
    R4_S_MOV_B32_LIT     20, 21846
    R4_V_MUL_LO_U32      25, 20, R_VSRC(24)
    R4_V_LSHRREV_B32_E32 25, R_IMM(16), 25          ; t_j = j // 3
    R4_V_LSHLREV_B32_E32 25, R_IMM(2), 25
    R4_DS_LOAD_B32       26, 25, 0x8E00             ; v26 = G_j
    R4_V_LSHLREV_B32_E32 27, R_IMM(3), 3            ; v27 = t_base = lhi * 8
    R4_S_MOV_B32_LIT     21, 96
    R4_V_MUL_LO_U32      28, 21, R_VSRC(27)         ; t_base * 96
    R4_V_LSHLREV_B32_E32 29, R_IMM(1), 24           ; j * 2
    R4_V_ADD_NC_U32_E32  28, R_VSRC(28), 29         ; v28 = QK_c_f16 byte off for (t_base, j)
    R4_S_WAIT_DSCNT      0

%assign _r 0
%rep 8
    R4_V_ADD_NC_U32_E32  22, R_IMM(_r), 27          ; t = t_base + _r
    R4_V_LSHLREV_B32_E32 23, R_IMM(2), 22
    R4_DS_LOAD_B32       25, 23, 0x8E00             ; G_t
    R4_S_WAIT_DSCNT      0
    R4_V_SUB_F32_E32     25, R_VSRC(25), 26         ; G_t - G_j
    R4_V_MUL_F32_LIT     25, 0x3FB8AA3B, 25
    R4_V_EXP_F32_E32     25, R_VSRC(25)
    R4_V_MUL_F32_E32     25, R_VSRC(32 + _r), 25
    ; Causal mask: (3*t + 2) >= j  <=>  (3*t + 3) > j
    R4_V_MUL_LO_U32      23, R_IMM(3), R_VSRC(22)
    R4_V_ADD_NC_U32_E32  23, R_IMM(3), 23           ; 3*t + 3
    R4_V_MOV_B32_E32     29, R_IMM(0)
    R4_V_CMP_GT_U32_E32  R_VSRC(23), 24             ; (3*t + 3) > j ?
    R4_V_CNDMASK_B32_E32 25, R_VSRC(29), 25
    ; Pack adjacent j (l15, l15^1) via DPP 0x00B1 -> even lanes global_store_b32
    R4_V_MOV_B32_DPP     29, 25, 0x00B1
    PF_PACK_2F16_RNE     25, 25, 29, 29
    R4_V_AND_B32_E32     29, R_IMM(1), 2
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 29
    R4_S_AND_SAVEEXEC_B32 19, S_VCC_LO
    R4_GLOBAL_STORE_B32  28, 25, 70, (0xA000 + _r * 96)
    R4_S_MOV_B32         S_EXEC_LO, 19
%assign _r (_r + 1)
%endrep

    R4_S_ADD_CO_U32      17, 17, R_IMM(1)
    R4_S_CMP_LT_U32      17, 18
    R4_S_CBRANCH_SCC1    .m1_qk_lp

.m1_step2_bar:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; ========================================================================
    ; Mode 1 — Step 3: Exact FP32 Block-16 Inversion of 48x48 AT_f32 (0x5800)
    ;   Step B0: Waves 0, 1, 2 invert M00, M11, M22 in-place (16 lanes, 0 bar)
    ;   Step B1..B4: Exact FP32 off-diag T10, T21, T20 (256 threads in parallel)
    ;   Step B5: Pack AT_f32[48, 48] -> T_f16[48, 48] at 0x7C00
    ; ========================================================================
    R4_S_CMP_LT_U32      3, R_IMM(3)
    R4_S_CBRANCH_SCC0    .m1_b0_bar
    ; Wave b (0,1,2) inverts 16x16 diagonal block starting at row/col = b*16
    ; Base byte offset in AT_f32: b * (16*192 + 16*4) = b * 3136
    R4_V_CMP_GT_U32_E32  R_IMM(16), 1               ; lanes 0..15 only
    R4_S_AND_SAVEEXEC_B32 19, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_b0_w_done
    R4_S_MOV_B32_LIT     16, 3136
    R4_S_MUL_I32         16, 3, 16                  ; blk_base = wave * 3136
    R4_V_LSHLREV_B32_E32 14, R_IMM(2), 1            ; j * 4
    R4_V_ADD_NC_U32_E32  14, 16, 14                 ; blk_base + j * 4

    R4_S_MOV_B32         17, R_IMM(1)               ; i = 1..15
.m1_b0_i_lp:
    R4_S_MOV_B32_LIT     18, 192
    R4_S_MUL_I32         18, 17, 18                 ; i * 192
    R4_S_ADD_CO_U32      20, 16, 18                 ; row_i_base = blk_base + i * 192
    R4_V_MOV_B32_E32     20, R_IMM(0)               ; sum = 0.0f
    R4_S_MOV_B32         21, R_IMM(0)               ; m = 0..i-1
.m1_b0_m_lp:
    R4_S_LSHL_B32        22, 21, R_IMM(2)           ; m * 4
    R4_S_ADD_CO_U32      22, 20, 22                 ; blk_base + i*192 + m*4
    R4_V_MOV_B32_E32     21, 22
    R4_DS_LOAD_B32       22, 21, 0x5800             ; A[i, m] (broadcast across lanes)
    R4_S_MOV_B32_LIT     23, 192
    R4_S_MUL_I32         23, 21, 23                 ; m * 192
    R4_V_ADD_NC_U32_E32  23, 23, 14                 ; blk_base + m*192 + j*4
    R4_DS_LOAD_B32       24, 23, 0x5800             ; T[m, j] (0 for m < j)
    R4_S_WAIT_DSCNT      0
    R4_V_FMAC_F32_E32    20, R_VSRC(22), 24
    R4_S_ADD_CO_U32      21, 21, R_IMM(1)
    R4_S_CMP_LT_U32      21, 17
    R4_S_CBRANCH_SCC1    .m1_b0_m_lp

    ; Only lanes j < i write T[i, j] = -sum into AT[i, j]
    R4_V_MUL_F32_E32     20, R_FN1, 20
    R4_V_CMP_GT_U32_E32  17, 1                      ; i > j ?
    R4_S_AND_SAVEEXEC_B32 22, S_VCC_LO
    R4_V_ADD_NC_U32_E32  23, 18, 14                 ; blk_base + i*192 + j*4
    R4_DS_STORE_B32      23, 20, 0x5800
    R4_S_MOV_B32         S_EXEC_LO, 22
    R4_S_WAIT_DSCNT      0

    R4_S_ADD_CO_U32      17, 17, R_IMM(1)
    R4_S_CMP_LT_U32      17, R_IMM(16)
    R4_S_CBRANCH_SCC1    .m1_b0_i_lp
.m1_b0_w_done:
    R4_S_MOV_B32         S_EXEC_LO, 19
.m1_b0_bar:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Step B1..B4: 256 threads (v10 = r = tid>>4, v11 = c = tid&15)
    ; AT block offsets (stride=192):
    ;   T00: 0x5800 (0,0)     M10/T10: 0x6400 (16,0)   T11: 0x6440 (16,16)
    ;   M20/T20: 0x7000 (32,0) M21/T21: 0x7040 (32,16) T22: 0x7080 (32,32)
    ; Temp 16x16 blocks (stride=64): X10=0x7C00, X21=0x8000, X20=0x8400, T21_tmp=0x8800
    R4_V_LSHRREV_B32_E32 10, R_IMM(4), 0            ; v10 = r (0..15)
    R4_V_AND_B32_E32     11, R_IMM(15), 0           ; v11 = c (0..15)

    ; B1: X10 = M10 @ T00, X21 = M21 @ T11, X20 = M20 @ T00
    M1_MM16_LDS 0x6400, 192, 0x5800, 192, 0x7C00, 64, 0
    M1_MM16_LDS 0x7040, 192, 0x6440, 192, 0x8000, 64, 0
    M1_MM16_LDS 0x7000, 192, 0x5800, 192, 0x8400, 64, 0
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; B2: T10 = -T11 @ X10 -> AT(0x6400); T21 = -T22 @ X21 -> T21_tmp(0x8800)
    M1_MM16_LDS 0x6440, 192, 0x7C00, 64,  0x6400, 192, 1
    M1_MM16_LDS 0x7080, 192, 0x8000, 64,  0x8800, 64,  1
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; B3: Z20 = X20 + M21 @ T10 -> 0x7C00
    R4_V_LSHLREV_B32_E32 19, R_IMM(6), 10           ; r * 64
    R4_V_LSHLREV_B32_E32 18, R_IMM(2), 11           ; c * 4
    R4_V_ADD_NC_U32_E32  19, R_VSRC(19), 18         ; r*64 + c*4
    R4_DS_LOAD_B32       20, 19, 0x8400             ; v20 = X20[r, c]
    R4_S_WAIT_DSCNT      0
    M1_MM16_LDS 0x7040, 192, 0x6400, 192, 0x7C00, 64, 2
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; B4: T20 = -T22 @ Z20 -> AT(0x7000); copy T21_tmp(0x8800) -> AT(0x7040)
    M1_MM16_LDS 0x7080, 192, 0x7C00, 64,  0x7000, 192, 1
    R4_V_LSHLREV_B32_E32 19, R_IMM(6), 10
    R4_V_LSHLREV_B32_E32 18, R_IMM(2), 11
    R4_V_ADD_NC_U32_E32  19, R_VSRC(19), 18
    R4_DS_LOAD_B32       20, 19, 0x8800
    R4_S_MOV_B32_LIT     16, 192
    R4_V_MUL_LO_U32      19, 16, R_VSRC(10)
    R4_V_ADD_NC_U32_E32  19, R_VSRC(19), 18
    R4_S_WAIT_DSCNT      0
    R4_DS_STORE_B32      19, 20, 0x7040
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; B5: Pack AT_f32[48, 48] (0x5800) -> T_f16[48, 48] (0x7C00, 1152 pairs = 5 iters of 256)
    R4_S_MOV_B32_LIT     16, 1152
    R4_S_MOV_B32_LIT     18, 256
    R4_S_MOV_B32         17, R_IMM(0)
    R4_V_MOV_B32_E32     14, R_VSRC(0)              ; idx = tid, tid+256, ...
.m1_pack_t_lp:
    R4_V_CMP_GT_U32_E32  16, 14
    R4_S_AND_SAVEEXEC_B32 19, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_pack_t_skip
    R4_V_LSHLREV_B32_E32 15, R_IMM(3), 14           ; idx * 8 (2 floats in AT_f32)
    R4_V_LSHLREV_B32_E32 16, R_IMM(2), 14           ; idx * 4 (2 fp16s in T_f16)
    R4_DS_LOAD_B64       18, 15, 0x5800
    R4_S_WAIT_DSCNT      0
    PF_PACK_2F16_RNE     20, 18, 19, 21
    R4_DS_STORE_B32      16, 20, 0x7C00
.m1_pack_t_skip:
    R4_S_MOV_B32         S_EXEC_LO, 19
    R4_V_ADD_NC_U32_E32  14, 18, 14
    R4_S_ADD_CO_U32      17, 17, R_IMM(1)
    R4_S_CMP_LT_U32      17, R_IMM(5)
    R4_S_CBRANCH_SCC1    .m1_pack_t_lp
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; ========================================================================
    ; Mode 1 — Step 4A: U_f32[48, 64] = T_f16[48, 48] @ BV_f16_T[64, 48] -> wy_ptr+0x3000
    ;   12 tiles (mt=0..2, nt=0..3) across 8 waves:
    ;   Waves 0..3 do (mt=0, nt=w) and (mt=1, nt=w); Waves 4..7 do (mt=2, nt=w-4)
    ; ========================================================================
    R4_S_MOV_B32_LIT     16, 96
    R4_V_MUL_LO_U32      12, 16, R_VSRC(2)          ; l15 * 96
    R4_V_LSHLREV_B32_E32 13, R_IMM(4), 3            ; lhi * 16
    R4_V_ADD_NC_U32_E32  12, R_VSRC(12), 13         ; v12 = l15*96 + lhi*16 (row stride 96)

    R4_S_AND_B32         17, 3, R_IMM(3)            ; s17 = nt = wave & 3 (0..3)
    R4_S_CMP_LT_U32      3, R_IMM(4)
    R4_S_CBRANCH_SCC0    .m1_u_w47
    R4_S_MOV_B32         16, R_IMM(0)               ; mt = 0
    R4_S_MOV_B32         18, R_IMM(2)               ; end = 2 (mt=0, 1)
    R4_S_BRANCH          .m1_u_lp
.m1_u_w47:
    R4_S_MOV_B32         16, R_IMM(2)               ; mt = 2
    R4_S_MOV_B32         18, R_IMM(3)               ; end = 3

.m1_u_lp:
    R4_S_MOV_B32_LIT     19, 1536                   ; 16 * 96
    R4_S_MUL_I32         20, 16, 19                 ; mt * 1536
    R4_S_MUL_I32         21, 17, 19                 ; nt * 1536
    R4_V_ADD_NC_U32_E32  14, 20, 12                 ; A = T_f16[mt*16 + l15, k]
    R4_V_ADD_NC_U32_E32  15, 21, 12                 ; B = BV_f16_T[nt*16 + l15, k]
%assign _kb 0
%rep 3
    R4_DS_LOAD_B128      16, 14, (0x7C00 + _kb * 32)
    R4_DS_LOAD_B128      20, 15, (0x4000 + _kb * 32)
    R4_S_WAIT_DSCNT      0
    %if _kb == 0
        PF_V_WMMA_F32_16X16X16_F16 32, R_VSRC(16), R_VSRC(20), R_IMM(0)
    %else
        PF_V_WMMA_F32_16X16X16_F16 32, R_VSRC(16), R_VSRC(20), R_VSRC(32)
    %endif
%assign _kb (_kb + 1)
%endrep

    ; Store U_f32[mt*16 + lhi*8 + r, nt*16 + l15] -> wy_ptr + 0x3000
    R4_S_LSHL_B32        20, 16, R_IMM(12)          ; mt * 4096 (16 * 256)
    R4_S_LSHL_B32        21, 17, R_IMM(6)           ; nt * 64   (16 * 4)
    R4_S_ADD_CO_U32      20, 20, 21
    R4_V_LSHLREV_B32_E32 24, R_IMM(11), 3           ; lhi * 2048 (8 * 256)
    R4_V_LSHLREV_B32_E32 25, R_IMM(2), 2            ; l15 * 4
    R4_V_ADD_NC_U32_E32  24, R_VSRC(24), 25
    R4_V_ADD_NC_U32_E32  24, 20, 24
%assign _r 0
%rep 8
    R4_GLOBAL_STORE_B32  24, (32 + _r), 70, (0x3000 + _r * 256)
%assign _r (_r + 1)
%endrep

    R4_S_ADD_CO_U32      16, 16, R_IMM(1)
    R4_S_CMP_LT_U32      16, 18
    R4_S_CBRANCH_SCC1    .m1_u_lp

    R4_S_BARRIER                                    ; all waves done reading BV_f16_T (0x4000)

    ; ========================================================================
    ; Mode 1 — Step 4B: Build BK_f16_T[128, 48] (0x4000..0x6FFF) AND
    ;   write K_dec_T_f16[128, 48] -> wy_ptr + 0x6000
    ; ========================================================================
    ; First 48 threads compute scale_BK[i] = B[i]*exp(G[i]) -> 0x7000
    ; and scale_KD[i] = exp(G_end - G[i]) -> 0x7100
    R4_V_CMP_GT_U32_E32  R_IMM(48), 0
    R4_S_AND_SAVEEXEC_B32 19, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_sc_done
    R4_S_MOV_B32_LIT     20, 21846
    R4_V_MUL_LO_U32      14, 20, R_VSRC(0)
    R4_V_LSHRREV_B32_E32 14, R_IMM(16), 14          ; t_i = i // 3
    R4_V_LSHLREV_B32_E32 14, R_IMM(2), 14
    R4_V_MOV_B32_E32     15, R_IMM(0)
    R4_DS_LOAD_B32       16, 14, 0x8E00             ; G_i
    R4_DS_LOAD_B32       17, 8,  0x8E40             ; B_i (v8 = tid*4)
    R4_DS_LOAD_B32       18, 15, 0x8F80             ; G_end
    R4_S_WAIT_DSCNT      0
    R4_V_MUL_F32_LIT     19, 0x3FB8AA3B, 16
    R4_V_EXP_F32_E32     19, R_VSRC(19)             ; exp(G_i)
    R4_V_MUL_F32_E32     19, R_VSRC(19), 17         ; scale_BK = B_i * exp(G_i)
    R4_V_SUB_F32_E32     20, R_VSRC(18), 16         ; G_end - G_i
    R4_V_MUL_F32_LIT     20, 0x3FB8AA3B, 20
    R4_V_EXP_F32_E32     20, R_VSRC(20)             ; scale_KD = exp(G_end - G_i)
    R4_DS_STORE_B32      8, 19, 0x7000
    R4_DS_STORE_B32      8, 20, 0x7100
.m1_sc_done:
    R4_S_MOV_B32         S_EXEC_LO, 19
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; 256 threads: dk = tid & 127 (v4), half = tid >> 7 (s38: i = half*24 + 0..23)
    ; 12 pairs p = 0..11: load K_f16[i0, dk] & K_f16[i1, dk], scale -> BK_f16_T & K_dec_T_f16
    R4_S_MOV_B32_LIT     16, 96
    R4_V_MUL_LO_U32      14, 16, R_VSRC(4)          ; dk * 96
    R4_S_MUL_I32         16, 38, R_IMM(48)          ; half * 24 * 2
    R4_V_ADD_NC_U32_E32  14, 16, 14                 ; v14 = dst base (dk*96 + half*48)
    R4_S_MUL_I32         16, 38, R_IMM(24)          ; s16 = i_start = half * 24
    R4_S_LSHL_B32        17, 16, R_IMM(8)           ; i_start * 256
    R4_V_ADD_NC_U32_E32  15, 17, 30                 ; v15 = src base in K_f16 (i_start*256 + dk*2)
    R4_S_LSHL_B32        18, 16, R_IMM(2)           ; i_start * 4 (scale table off)
    R4_V_MOV_B32_E32     24, 18                     ; v24 = scale LDS offset

%assign _p 0
%rep 12
    PF_DS_LOAD_U16       16, 15, (_p * 512 + 0)     ; K_f16[i0, dk]
    PF_DS_LOAD_U16       17, 15, (_p * 512 + 256)   ; K_f16[i1, dk]
    R4_DS_LOAD_B32       18, 24, (0x7000 + _p * 8 + 0) ; scale_BK[i0]
    R4_DS_LOAD_B32       19, 24, (0x7000 + _p * 8 + 4) ; scale_BK[i1]
    R4_DS_LOAD_B32       20, 24, (0x7100 + _p * 8 + 0) ; scale_KD[i0]
    R4_DS_LOAD_B32       21, 24, (0x7100 + _p * 8 + 4) ; scale_KD[i1]
    R4_S_WAIT_DSCNT      0
    R4_V_CVT_F32_F16_E32 16, R_VSRC(16)
    R4_V_CVT_F32_F16_E32 17, R_VSRC(17)
    R4_V_MUL_F32_E32     22, R_VSRC(16), 18
    R4_V_MUL_F32_E32     23, R_VSRC(17), 19
    PF_PACK_2F16_RNE     22, 22, 23, 23
    R4_DS_STORE_B32      14, 22, (0x4000 + _p * 4)  ; BK_f16_T[dk, i0..i1]
    R4_V_MUL_F32_E32     22, R_VSRC(16), 20
    R4_V_MUL_F32_E32     23, R_VSRC(17), 21
    PF_PACK_2F16_RNE     22, 22, 23, 23
    R4_GLOBAL_STORE_B32  14, 22, 70, (0x6000 + _p * 4) ; K_dec_T_f16[dk, i0..i1]
%assign _p (_p + 1)
%endrep
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; ========================================================================
    ; Mode 1 — Step 4C: W_f16[48, 128] = T_f16[48, 48] @ BK_f16_T[128, 48] -> wy_ptr+0x0000
    ;   exactly 3 tiles per wave: nt = wave (0..7), mt = 0, 1, 2
    ; ========================================================================
    R4_S_MOV_B32_LIT     19, 1536                   ; 16 * 96
    R4_S_MUL_I32         21, 3, 19                  ; wave * 1536
    R4_V_ADD_NC_U32_E32  15, 21, 12                 ; B = BK_f16_T[wave*16 + l15, k]

    R4_S_MOV_B32         16, R_IMM(0)               ; mt = 0..2
.m1_w_lp:
    R4_S_MUL_I32         20, 16, 19                 ; mt * 1536
    R4_V_ADD_NC_U32_E32  14, 20, 12                 ; A = T_f16[mt*16 + l15, k]
%assign _kb 0
%rep 3
    R4_DS_LOAD_B128      16, 14, (0x7C00 + _kb * 32)
    R4_DS_LOAD_B128      20, 15, (0x4000 + _kb * 32)
    R4_S_WAIT_DSCNT      0
    %if _kb == 0
        PF_V_WMMA_F32_16X16X16_F16 32, R_VSRC(16), R_VSRC(20), R_IMM(0)
    %else
        PF_V_WMMA_F32_16X16X16_F16 32, R_VSRC(16), R_VSRC(20), R_VSRC(32)
    %endif
%assign _kb (_kb + 1)
%endrep

    ; Pack adjacent cols (l15, l15^1) via DPP 0x00B1 -> even lanes global_store_b32
    ; dst byte off = (mt*16 + lhi*8 + r)*256 + (wave*16 + l15)*2
    R4_S_LSHL_B32        20, 16, R_IMM(12)          ; mt * 4096
    R4_S_LSHL_B32        21, 3, R_IMM(5)            ; wave * 32
    R4_S_ADD_CO_U32      20, 20, 21
    R4_V_LSHLREV_B32_E32 24, R_IMM(11), 3           ; lhi * 2048
    R4_V_LSHLREV_B32_E32 25, R_IMM(1), 2            ; l15 * 2
    R4_V_ADD_NC_U32_E32  24, R_VSRC(24), 25
    R4_V_ADD_NC_U32_E32  24, 20, 24
    R4_V_AND_B32_E32     29, R_IMM(1), 2
%assign _r 0
%rep 8
    R4_V_MOV_B32_DPP     25, (32 + _r), 0x00B1
    PF_PACK_2F16_RNE     25, (32 + _r), 25, 26
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 29
    R4_S_AND_SAVEEXEC_B32 22, S_VCC_LO
    R4_GLOBAL_STORE_B32  24, 25, 70, (_r * 256)
    R4_S_MOV_B32         S_EXEC_LO, 22
%assign _r (_r + 1)
%endrep

    R4_S_ADD_CO_U32      16, 16, R_IMM(1)
    R4_S_CMP_LT_U32      16, R_IMM(3)
    R4_S_CBRANCH_SCC1    .m1_w_lp

    R4_S_BRANCH          .done

; ============================================================================
; MODE 2: GDP3_WY_SCAN (FP16-WMMA State Scan, S_mat[128, 64] in v32..v63)
;   grid_x = n_heads * 256, block_x = 256, lds_bytes = 40960
;   LDS Map:
;     0x0000..0x7FFF (32,768 B): red_buf[8 waves, 16 rows, 64 cols] (f32)
;     0x8000..0x97FF ( 6,144 B): u_corr_f16_T[64, 48] (f16, stride 96 B)
;     0x9800..0x98FF (   256 B): o_norm[64] (f32, cached once)
; ============================================================================
.mode2_wy_scan:
    ; s2 = h, s4 = rows, s5 = n_heads
    R4_S_ADD_CO_U32      12, 4, R_IMM(15)
    R4_S_LSHR_B32        12, 12, R_IMM(4)           ; s12 = n_chunks = (rows+15)>>4

    R4_S_LOAD_B64        6,  0, 0x60                ; s[6:7] = S_mat
    R4_S_LOAD_B64        8,  0, 0x78                ; s[8:9] = o_norm
    R4_S_LOAD_B64        46, 0, 0x18                ; s[46:47] = gate_in
    R4_S_LOAD_B64        54, 0, 0x80                ; s[54:55] = out_f32
    R4_S_LOAD_B64        70, 0, 0x90                ; s[70:71] = wy_ws
    R4_S_WAIT_KMCNT      0

    R4_V_LSHRREV_B32_E32 10, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 3, 10                    ; s3 = wave (0..7)
    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; v1 = lane (0..31)
    R4_V_AND_B32_E32     2, R_IMM(15), 0            ; v2 = l15 (0..15)
    R4_V_LSHRREV_B32_E32 3, R_IMM(4), 1             ; v3 = lhi (0 or 1)

    ; Load S_mat[h, wave*16 + lhi*8 + r, nt*16 + l15] -> v32..v63 ONCE
    R4_S_LSHL_B32        16, 2, R_IMM(15)           ; h * 32768
    R4_S_LSHL_B32        17, 3, R_IMM(12)           ; wave * 4096
    R4_S_ADD_CO_U32      16, 16, 17
    PF_S_ADD64_U32       6, 16
    R4_V_LSHLREV_B32_E32 4, R_IMM(11), 3            ; lhi * 2048
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 2            ; l15 * 4
    R4_V_ADD_NC_U32_E32  4, R_VSRC(4), 10           ; v4 = S_mat thread base off
%assign _nt 0
%rep 4
%assign _r 0
%rep 8
    R4_GLOBAL_LOAD_B32   (32 + _nt*8 + _r), 4, 6, (_r * 256 + _nt * 64)
%assign _r (_r + 1)
%endrep
%assign _nt (_nt + 1)
%endrep

    ; Cache o_norm[h, 0..63] (bf16 -> f32) into LDS 0x9800 (tid < 64)
    R4_S_LSHL_B32        16, 2, R_IMM(7)            ; h * 128
    PF_S_ADD64_U32       8, 16
    R4_S_CMP_LT_U32      3, R_IMM(2)                ; waves 0..1 (tid 0..63)
    R4_S_CBRANCH_SCC0    .m2_init_ptrs
    R4_V_LSHLREV_B32_E32 10, R_IMM(1), 0
    R4_GLOBAL_LOAD_U16   11, 10, 8, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 11, R_IMM(16), 11
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 0
    R4_DS_STORE_B32      10, 11, 0x9800

.m2_init_ptrs:
    ; wy_ptr = wy_ws + (h * n_chunks) * 45056
    R4_S_MUL_I32         16, 2, 12                  ; h * n_chunks
    R4_S_MOV_B32_LIT     17, 45056
    R4_S_MUL_I32         16, 16, 17
    PF_S_ADD64_U32       70, 16
    R4_S_MOV_B32_LIT     72, 45056                  ; s72 = wy chunk stride

    ; gate_ptr, out_ptr += h * 256; s59 = H * 256; s62 = 16 * H * 256
    R4_S_LSHL_B32        16, 2, R_IMM(8)
    PF_S_ADD64_U32       46, 16
    PF_S_ADD64_U32       54, 16
    R4_S_LSHL_B32        59, 5, R_IMM(8)            ; s59 = row_stride_64
    R4_S_LSHL_B32        62, 59, R_IMM(4)           ; s62 = 16 * row_stride_64

    ; Precompute permanent VGPR offsets for Mode 2:
    ;   v5  = W_f16 / Q_dec_f16 global_load_b128 off: l15*256 + wave*32 + lhi*16
    ;   v6  = red_buf store off: wave*4096 + lhi*2048 + l15*4
    ;   v7  = W_S reduce / U_f32 load off: (tid>>6)*1024 + (tid&63)*4
    ;   v8  = u_corr_f16_T store off: (tid&63)*96 + (tid>>6)*8
    ;   v9  = K_dec_T_f16 global_load_b128 off: wave*1536 + l15*96 + lhi*16
    ;   v10 = QK_c_f16 global_load_b128 off: l15*96 + lhi*16
    ;   v11 = u_corr_f16_T WMMA B load base: l15*96 + lhi*16 (add nt*1536 via offset)
    ;   v12 = Y reduce red_buf off: (tid>>4)*256 + (tid&15)*16
    ;   v13 = Y reduce gate/out global off: (tid>>4)*row_stride_64 + (tid&15)*16
    ;   v14 = Y reduce o_norm LDS off: (tid&15)*16
    ;   v15 = t = tid >> 4 (0..15)
    R4_V_LSHLREV_B32_E32 5, R_IMM(8), 2             ; l15 * 256
    R4_S_LSHL_B32        16, 3, R_IMM(5)            ; wave * 32
    R4_V_ADD_NC_U32_E32  5, 16, 5
    R4_V_LSHLREV_B32_E32 16, R_IMM(4), 3            ; lhi * 16
    R4_V_ADD_NC_U32_E32  5, R_VSRC(5), 16

    R4_S_LSHL_B32        16, 3, R_IMM(12)           ; wave * 4096
    R4_V_ADD_NC_U32_E32  6, 16, 4                   ; wave*4096 + lhi*2048 + l15*4

    R4_V_LSHRREV_B32_E32 16, R_IMM(6), 0            ; r_grp = tid >> 6 (0..3)
    R4_V_AND_B32_E32     17, R_IMM(63), 0           ; dv = tid & 63
    R4_V_LSHLREV_B32_E32 7, R_IMM(10), 16           ; r_grp * 1024 (4 * 256)
    R4_V_LSHLREV_B32_E32 18, R_IMM(2), 17           ; dv * 4
    R4_V_ADD_NC_U32_E32  7, R_VSRC(7), 18

    R4_S_MOV_B32_LIT     16, 96
    R4_V_MUL_LO_U32      8, 16, R_VSRC(17)          ; dv * 96
    R4_V_LSHRREV_B32_E32 18, R_IMM(6), 0            ; r_grp = tid >> 6
    R4_V_LSHLREV_B32_E32 18, R_IMM(3), 18           ; r_grp * 8
    R4_V_ADD_NC_U32_E32  8, R_VSRC(8), 18

    R4_V_MUL_LO_U32      10, 16, R_VSRC(2)          ; l15 * 96
    R4_V_LSHLREV_B32_E32 18, R_IMM(4), 3            ; lhi * 16
    R4_V_ADD_NC_U32_E32  10, R_VSRC(10), 18         ; v10 = v11 = l15*96 + lhi*16
    R4_V_MOV_B32_E32     11, R_VSRC(10)
    R4_S_MOV_B32_LIT     16, 1536
    R4_S_MUL_I32         16, 3, 16                  ; wave * 1536
    R4_V_ADD_NC_U32_E32  9, 16, 10                  ; v9 = wave*1536 + l15*96 + lhi*16

    R4_V_LSHRREV_B32_E32 15, R_IMM(4), 0            ; v15 = t = tid >> 4 (0..15)
    R4_V_LSHLREV_B32_E32 14, R_IMM(4), 2            ; v14 = (tid & 15) * 16 (dv_grp * 16B)
    R4_V_LSHLREV_B32_E32 12, R_IMM(8), 15           ; t * 256
    R4_V_ADD_NC_U32_E32  12, R_VSRC(12), 14         ; v12 = t*256 + dv_grp*16
    R4_V_MUL_LO_U32      13, 59, R_VSRC(15)         ; t * row_stride_64
    R4_V_ADD_NC_U32_E32  13, R_VSRC(13), 14         ; v13 = t*row_stride_64 + dv_grp*16

    R4_S_WAIT_LOADCNT    0                          ; S_mat ready in v32..v63
    R4_S_WAIT_DSCNT      0                          ; o_norm ready in LDS 0x9800
    R4_S_BARRIER

    R4_S_MOV_B32         14, R_IMM(0)               ; s14 = c = 0..n_chunks-1

; ============================================================================
; Mode 2 Main Sub-Chunk Loop (16 tokens per iteration, FP16 WMMA)
; ============================================================================
.m2_chunk_lp:
    R4_S_LSHL_B32        15, 14, R_IMM(4)           ; r0 = c * 16
    R4_S_SUB_CO_U32      15, 4, 15                  ; rem = rows - r0
    R4_S_MOV_B32         16, R_IMM(16)
    PF_S_MIN_U32         15, 15, 16                 ; s15 = rc = min(16, rem)

    ; 1) Pack S_f32 (v32..v63) -> S_f16 (v64..v79) with unbiased RNE (zero LDS)
%assign _p 0
%rep 16
    PF_PACK_2F16_RNE     (64 + _p), (32 + _p*2), (32 + _p*2 + 1), 16
%assign _p (_p + 1)
%endrep

    ; 2) Prefetch g_end_f32 from wy_ptr + 0xA600 -> s24
    R4_V_MOV_B32_E32     24, R_IMM(0)
    R4_GLOBAL_LOAD_B32   24, 24, 70, 0xA600

    ; 3) Compute u_corr_f16_T[64, 48] = f16(U - W @ S) for mt = 0, 1, 2
    ;    Wait for g_end_f32 before mt=0 uses v24
    R4_S_WAIT_LOADCNT    0
    R4_V_READFIRSTLANE_B32 24, 24                   ; s24 = g_end_f32

    M2_WS_MT 0
    M2_WS_MT 1
    M2_WS_MT 2

    ; 4) Compute Y = Q_dec @ S_f16 + QK_c @ u_corr_f16_T -> Gated RMSNorm -> out_f32
    ;    Waves 0..3 first compute QK_c[16, 48] @ u_corr_f16_T[w*16..+15, 0..47] -> v112..v119
    R4_S_CMP_LT_U32      3, R_IMM(4)
    R4_S_CBRANCH_SCC0    .m2_q_s
    R4_S_MOV_B32_LIT     16, 1536
    R4_S_MUL_I32         16, 3, 16                  ; wave * 1536
    R4_V_ADD_NC_U32_E32  28, 16, 11                 ; B = u_corr_f16_T[wave*16 + l15, k]
%assign _kb 0
%rep 3
    R4_GLOBAL_LOAD_B128  16, 10, 70, (0xA000 + _kb * 32)
    R4_DS_LOAD_B128      20, 28, (0x8000 + _kb * 32)
    R4_S_WAIT_LOADCNT    0
    R4_S_WAIT_DSCNT      0
    %if _kb == 0
        PF_V_WMMA_F32_16X16X16_F16 112, R_VSRC(16), R_VSRC(20), R_IMM(0)
    %else
        PF_V_WMMA_F32_16X16X16_F16 112, R_VSRC(16), R_VSRC(20), R_VSRC(112)
    %endif
%assign _kb (_kb + 1)
%endrep

.m2_q_s:
    R4_GLOBAL_LOAD_B128  16, 5, 70, 0x9000          ; Q_dec_f16[l15, w*16 + lhi*8..+7]
    R4_S_WAIT_LOADCNT    0
    PF_V_WMMA_F32_16X16X16_F16 80,  R_VSRC(16), R_VSRC(64), R_IMM(0)
    PF_V_WMMA_F32_16X16X16_F16 88,  R_VSRC(16), R_VSRC(68), R_IMM(0)
    PF_V_WMMA_F32_16X16X16_F16 96,  R_VSRC(16), R_VSRC(72), R_IMM(0)
    PF_V_WMMA_F32_16X16X16_F16 104, R_VSRC(16), R_VSRC(76), R_IMM(0)

    ; Add QK_c @ u_corr (v112..v119) into wave's matching nt tile (w = 0..3)
    R4_S_CMP_EQ_U32      3, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m2_add_w1
%assign _r 0
%rep 8
    R4_V_ADD_F32_E32     (80 + _r), R_VSRC(80 + _r), (112 + _r)
%assign _r (_r + 1)
%endrep
    R4_S_BRANCH          .m2_st_y
.m2_add_w1:
    R4_S_CMP_EQ_U32      3, R_IMM(1)
    R4_S_CBRANCH_SCC0    .m2_add_w2
%assign _r 0
%rep 8
    R4_V_ADD_F32_E32     (88 + _r), R_VSRC(88 + _r), (112 + _r)
%assign _r (_r + 1)
%endrep
    R4_S_BRANCH          .m2_st_y
.m2_add_w2:
    R4_S_CMP_EQ_U32      3, R_IMM(2)
    R4_S_CBRANCH_SCC0    .m2_add_w3
%assign _r 0
%rep 8
    R4_V_ADD_F32_E32     (96 + _r), R_VSRC(96 + _r), (112 + _r)
%assign _r (_r + 1)
%endrep
    R4_S_BRANCH          .m2_st_y
.m2_add_w3:
    R4_S_CMP_EQ_U32      3, R_IMM(3)
    R4_S_CBRANCH_SCC0    .m2_st_y
%assign _r 0
%rep 8
    R4_V_ADD_F32_E32     (104 + _r), R_VSRC(104 + _r), (112 + _r)
%assign _r (_r + 1)
%endrep

.m2_st_y:
%assign _nt 0
%rep 4
%assign _r 0
%rep 8
    R4_DS_STORE_B32      6, (80 + _nt*8 + _r), (_r * 256 + _nt * 64)
%assign _r (_r + 1)
%endrep
%assign _nt (_nt + 1)
%endrep
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; 256 threads reduce Y[16, 64] (4 floats/thread via ds_load_b128), gated RMSNorm -> out_f32
    R4_V_MOV_B32_E32     80, R_IMM(0)               ; gate[0..3] default 0
    R4_V_MOV_B32_E32     81, R_IMM(0)
    R4_V_MOV_B32_E32     82, R_IMM(0)
    R4_V_MOV_B32_E32     83, R_IMM(0)
    R4_V_CMP_GT_U32_E32  15, 15                     ; rc (s15) > t (v15) ?
    R4_S_AND_SAVEEXEC_B32 19, S_VCC_LO
    R4_GLOBAL_LOAD_B128  80, 13, 46, 0              ; gate_in[r0+t, h, dv..dv+3]
    R4_S_MOV_B32         S_EXEC_LO, 19

    R4_DS_LOAD_B128      16, 12, 0x0000
    R4_DS_LOAD_B128      20, 12, 0x1000
    R4_DS_LOAD_B128      24, 12, 0x2000
    R4_DS_LOAD_B128      28, 12, 0x3000
    R4_DS_LOAD_B128      84, 14, 0x9800             ; o_norm[dv..dv+3]
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     16, R_VSRC(16), 20
    R4_V_ADD_F32_E32     17, R_VSRC(17), 21
    R4_V_ADD_F32_E32     18, R_VSRC(18), 22
    R4_V_ADD_F32_E32     19, R_VSRC(19), 23
    R4_V_ADD_F32_E32     24, R_VSRC(24), 28
    R4_V_ADD_F32_E32     25, R_VSRC(25), 29
    R4_V_ADD_F32_E32     26, R_VSRC(26), 30
    R4_V_ADD_F32_E32     27, R_VSRC(27), 31
    R4_V_ADD_F32_E32     16, R_VSRC(16), 24
    R4_V_ADD_F32_E32     17, R_VSRC(17), 25
    R4_V_ADD_F32_E32     18, R_VSRC(18), 26
    R4_V_ADD_F32_E32     19, R_VSRC(19), 27

    R4_DS_LOAD_B128      20, 12, 0x4000
    R4_DS_LOAD_B128      24, 12, 0x5000
    R4_DS_LOAD_B128      28, 12, 0x6000
    R4_DS_LOAD_B128      88, 12, 0x7000
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     20, R_VSRC(20), 24
    R4_V_ADD_F32_E32     21, R_VSRC(21), 25
    R4_V_ADD_F32_E32     22, R_VSRC(22), 26
    R4_V_ADD_F32_E32     23, R_VSRC(23), 27
    R4_V_ADD_F32_E32     28, R_VSRC(28), 88
    R4_V_ADD_F32_E32     29, R_VSRC(29), 89
    R4_V_ADD_F32_E32     30, R_VSRC(30), 90
    R4_V_ADD_F32_E32     31, R_VSRC(31), 91
    R4_V_ADD_F32_E32     20, R_VSRC(20), 28
    R4_V_ADD_F32_E32     21, R_VSRC(21), 29
    R4_V_ADD_F32_E32     22, R_VSRC(22), 30
    R4_V_ADD_F32_E32     23, R_VSRC(23), 31

    R4_V_ADD_F32_E32     16, R_VSRC(16), 20         ; y0 (unscaled)
    R4_V_ADD_F32_E32     17, R_VSRC(17), 21         ; y1
    R4_V_ADD_F32_E32     18, R_VSRC(18), 22         ; y2
    R4_V_ADD_F32_E32     19, R_VSRC(19), 23         ; y3
    R4_V_MUL_F32_LIT     16, 0x3DB504F3, 16         ; * 1/sqrt(128) in FP32
    R4_V_MUL_F32_LIT     17, 0x3DB504F3, 17
    R4_V_MUL_F32_LIT     18, 0x3DB504F3, 18
    R4_V_MUL_F32_LIT     19, 0x3DB504F3, 19

    R4_S_WAIT_LOADCNT    0                          ; gate[0..3] ready in v80..v83
    PF_SILU_V            80, 24
    PF_SILU_V            81, 24
    PF_SILU_V            82, 24
    PF_SILU_V            83, 24
    R4_V_MUL_F32_E32     16, R_VSRC(16), 80         ; z0
    R4_V_MUL_F32_E32     17, R_VSRC(17), 81         ; z1
    R4_V_MUL_F32_E32     18, R_VSRC(18), 82         ; z2
    R4_V_MUL_F32_E32     19, R_VSRC(19), 83         ; z3

    R4_V_MUL_F32_E32     24, R_VSRC(16), 16
    R4_V_FMAC_F32_E32    24, R_VSRC(17), 17
    R4_V_FMAC_F32_E32    24, R_VSRC(18), 18
    R4_V_FMAC_F32_E32    24, R_VSRC(19), 19
    ; 16-lane DPP sum across dv_grp=0..15 (zero LDS, zero BARRIER)
    R4_V_ADD_F32_DPP     24, 24, 24, 0x00B1
    R4_V_ADD_F32_DPP     24, 24, 24, 0x004E
    R4_V_ADD_F32_DPP     24, 24, 24, 0x0164
    R4_V_ADD_F32_DPP     24, 24, 24, 0x0168
    R4_V_MUL_F32_LIT     24, 0x3C800000, 24         ; / 64.0f
    R4_V_ADD_F32_LIT     24, 0x3727C5AC, 24         ; + 1e-5f
    R4_V_RSQ_F32_E32     24, R_VSRC(24)             ; inv_rms

    R4_V_MUL_F32_E32     16, R_VSRC(16), 24
    R4_V_MUL_F32_E32     17, R_VSRC(17), 24
    R4_V_MUL_F32_E32     18, R_VSRC(18), 24
    R4_V_MUL_F32_E32     19, R_VSRC(19), 24
    R4_V_MUL_F32_E32     16, R_VSRC(16), 84
    R4_V_MUL_F32_E32     17, R_VSRC(17), 85
    R4_V_MUL_F32_E32     18, R_VSRC(18), 86
    R4_V_MUL_F32_E32     19, R_VSRC(19), 87

    R4_V_CMP_GT_U32_E32  15, 15                     ; rc > t ?
    R4_S_AND_SAVEEXEC_B32 19, S_VCC_LO
    R4_GLOBAL_STORE_B128 13, 16, 54, 0              ; out_f32[r0+t, h, dv..dv+3]
    R4_S_MOV_B32         S_EXEC_LO, 19

    ; 5) State Update: S = g_end * S + K_dec_T[w*16..+15, 0..47] @ u_corr_f16_T[64, 48]
    ;    12 FP16 WMMAs per wave, zero cross-wave reduction
%assign _j 0
%rep 32
    R4_V_MUL_F32_E32     (32 + _j), 24, (32 + _j)
%assign _j (_j + 1)
%endrep

%assign _kb 0
%rep 3
    R4_GLOBAL_LOAD_B128  16, 9,  70, (0x6000 + _kb * 32) ; K_dec_T_f16[w*16 + l15, kb*16..+7]
    R4_DS_LOAD_B128      20, 11, (0x8000 + 0*1536 + _kb * 32)
    R4_DS_LOAD_B128      24, 11, (0x8000 + 1*1536 + _kb * 32)
    R4_S_WAIT_LOADCNT    0
    R4_S_WAIT_DSCNT      1
    PF_V_WMMA_F32_16X16X16_F16 32, R_VSRC(16), R_VSRC(20), R_VSRC(32)
    R4_DS_LOAD_B128      20, 11, (0x8000 + 2*1536 + _kb * 32)
    R4_S_WAIT_DSCNT      1
    PF_V_WMMA_F32_16X16X16_F16 40, R_VSRC(16), R_VSRC(24), R_VSRC(40)
    R4_DS_LOAD_B128      24, 11, (0x8000 + 3*1536 + _kb * 32)
    R4_S_WAIT_DSCNT      1
    PF_V_WMMA_F32_16X16X16_F16 48, R_VSRC(16), R_VSRC(20), R_VSRC(48)
    R4_S_WAIT_DSCNT      0
    PF_V_WMMA_F32_16X16X16_F16 56, R_VSRC(16), R_VSRC(24), R_VSRC(56)
%assign _kb (_kb + 1)
%endrep

    R4_S_BARRIER                                    ; ensure u_corr_f16_T & red_buf free for next chunk

    PF_S_ADD64_U32       70, 72
    PF_S_ADD64_U32       46, 62
    PF_S_ADD64_U32       54, 62

    R4_S_ADD_CO_U32      14, 14, R_IMM(1)
    R4_S_CMP_LT_U32      14, 12
    R4_S_CBRANCH_SCC1    .m2_chunk_lp

; ============================================================================
; Mode 2 Epilogue: Write Final S_mat + Update Final 3-Tap Conv1D States
; ============================================================================
%assign _nt 0
%rep 4
%assign _r 0
%rep 8
    R4_GLOBAL_STORE_B32  4, (32 + _nt*8 + _r), 6, (_r * 256 + _nt * 64)
%assign _r (_r + 1)
%endrep
%assign _nt (_nt + 1)
%endrep

    ; Update q_conv_st, k_conv_st, v_conv_st with final 3 tokens (rows-3, rows-2, rows-1)
    ; (falling back to old conv_st if rows < 3; read ALL 3 taps BEFORE writing -> 0 race)
    R4_S_LOAD_B256       40, 0, 0x00                ; q_in, k_in, v_in, gate_in
    R4_S_LOAD_B64        26, 0, 0x48                ; q_conv_st
    R4_S_LOAD_B128       28, 0, 0x50                ; k_conv_st, v_conv_st
    R4_S_WAIT_KMCNT      0

    R4_S_LSHL_B32        16, 2, R_IMM(9)            ; h * 512
    PF_S_ADD64_U32       40, 16
    R4_S_MOV_B32_LIT     16, 1536
    R4_S_MUL_I32         17, 2, 16
    PF_S_ADD64_U32       42, 17
    PF_S_ADD64_U32       26, 17
    R4_S_MOV_B32_LIT     16, 768
    R4_S_MUL_I32         17, 2, 16
    PF_S_ADD64_U32       44, 17
    R4_S_MOV_B32_LIT     16, 4608
    R4_S_MUL_I32         17, 2, 16
    PF_S_ADD64_U32       28, 17
    R4_S_MOV_B32_LIT     16, 2304
    R4_S_MUL_I32         17, 2, 16
    PF_S_ADD64_U32       30, 17

    R4_S_LSHL_B32        56, 5, R_IMM(9)
    R4_S_MOV_B32_LIT     16, 1536
    R4_S_MUL_I32         57, 5, 16
    R4_S_MOV_B32_LIT     16, 768
    R4_S_MUL_I32         58, 5, 16

    R4_S_LSHR_B32        38, 3, R_IMM(2)            ; half_wg (0 or 1)
    R4_S_LSHR_B32        39, 3, R_IMM(1)            ; qtr (0..3)
    R4_S_MOV_B32_LIT     16, 127
    R4_V_AND_B32_E32     4, 16, 0                   ; ch128
    R4_V_LSHLREV_B32_E32 5, R_IMM(2), 4             ; ch128 * 4
    R4_V_LSHLREV_B32_E32 6, R_IMM(3), 4             ; ch128 * 8
    R4_V_ADD_NC_U32_E32  7, R_VSRC(5), 6            ; ch128 * 12
    R4_V_LSHLREV_B32_E32 8, R_IMM(2), 0             ; tid * 4
    R4_V_LSHLREV_B32_E32 9, R_IMM(3), 0             ; tid * 8
    R4_V_ADD_NC_U32_E32  10, R_VSRC(8), 9           ; tid * 12

    ; Use M1_LOAD_TAP with s14 = rows Then tap=0 -> rows-3, tap=1 -> rows-2, tap=2 -> rows-1
    R4_S_MOV_B32         14, 4                      ; s14 = rows
    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m2_wb_hi
    M1_LOAD_TAP 0, 22, 40, 0,   56, 26, 0,    5, 7, wbqa
    M1_LOAD_TAP 1, 23, 40, 0,   56, 26, 0,    5, 7, wbqa
    M1_LOAD_TAP 2, 24, 40, 0,   56, 26, 0,    5, 7, wbqa
    M1_LOAD_TAP 0, 26, 42, 512, 57, 28, 1536, 5, 7, wbk1
    M1_LOAD_TAP 1, 27, 42, 512, 57, 28, 1536, 5, 7, wbk1
    M1_LOAD_TAP 2, 28, 42, 512, 57, 28, 1536, 5, 7, wbk1
    R4_S_WAIT_LOADCNT    0
    R4_GLOBAL_STORE_B32  7, 22, 26, 0
    R4_GLOBAL_STORE_B32  7, 23, 26, 4
    R4_GLOBAL_STORE_B32  7, 24, 26, 8
    R4_GLOBAL_STORE_B32  7, 26, 28, 1536
    R4_GLOBAL_STORE_B32  7, 27, 28, 1540
    R4_GLOBAL_STORE_B32  7, 28, 28, 1544
    R4_S_BRANCH          .m2_wb_v
.m2_wb_hi:
    M1_LOAD_TAP 0, 22, 42, 0,    57, 28, 0,    5, 7, wbk0
    M1_LOAD_TAP 1, 23, 42, 0,    57, 28, 0,    5, 7, wbk0
    M1_LOAD_TAP 2, 24, 42, 0,    57, 28, 0,    5, 7, wbk0
    M1_LOAD_TAP 0, 26, 42, 1024, 57, 28, 3072, 5, 7, wbk2
    M1_LOAD_TAP 1, 27, 42, 1024, 57, 28, 3072, 5, 7, wbk2
    M1_LOAD_TAP 2, 28, 42, 1024, 57, 28, 3072, 5, 7, wbk2
    R4_S_WAIT_LOADCNT    0
    R4_GLOBAL_STORE_B32  7, 22, 28, 0
    R4_GLOBAL_STORE_B32  7, 23, 28, 4
    R4_GLOBAL_STORE_B32  7, 24, 28, 8
    R4_GLOBAL_STORE_B32  7, 26, 28, 3072
    R4_GLOBAL_STORE_B32  7, 27, 28, 3076
    R4_GLOBAL_STORE_B32  7, 28, 28, 3080
.m2_wb_v:
    R4_S_CMP_LT_U32      39, R_IMM(3)
    R4_S_CBRANCH_SCC0    .done
    M1_LOAD_TAP 0, 22, 44, 0, 58, 30, 0, 8, 10, wbv
    M1_LOAD_TAP 1, 23, 44, 0, 58, 30, 0, 8, 10, wbv
    M1_LOAD_TAP 2, 24, 44, 0, 58, 30, 0, 8, 10, wbv
    R4_S_WAIT_LOADCNT    0
    R4_GLOBAL_STORE_B32  10, 22, 30, 0
    R4_GLOBAL_STORE_B32  10, 23, 30, 4
    R4_GLOBAL_STORE_B32  10, 24, 30, 8

.done:
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
