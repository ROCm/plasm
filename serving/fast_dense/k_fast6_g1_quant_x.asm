; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; serving/fast_dense/k_fast6_g1_quant_x.asm - RDNA4 (gfx1201)
; Fused sm64_fwht128_v1 + Per-Row INT8 Activation Quantization for FAST6-G1 WMMA
;
; 2-pass zero-scratch row quantizer: 1 WG (256 threads = 8 waves) per row m.
;   Pass 1: rotate x[m, 0..K-1] and reduce per-row amax across all G=K/128 groups.
;   Pass 2: rotate x[m, 0..K-1], quantize to i8 in [-127, 127], write x_q8 & x_sc.
;
; Kernarg (64B):
;   +0x00: u64 x_q8             (i8[M, K], row stride K)
;   +0x08: u64 x_sc             (f32[M])
;   +0x10: u64 x_f32            (f32[M, K], row stride x_tok_stride)
;   +0x18: u64 tables           (FastDenseTables 6656B GPU VA)
;   +0x20: u32 M                (>= 1)
;   +0x24: u32 K                (multiple of 128, <= 32768)
;   +0x28: u32 k_offset_g       (k_base / 128)
;   +0x2C: u32 x_tok_stride     (bytes, e.g. K * 4)
;   +0x30: u32 flags            (bit 1: X_ALREADY_ROTATED;
;                                bit 2: ROTATE_ONLY_F32 -> write rotated f32[M, K] to x_q8 ptr, skip quant)
;   +0x34: u32 reserved
;   +0x38: u64 reserved2
;
; Launch: block_x = 256, grid_x = M * 256, lds_bytes = 64
; VGPRs: 48 (v0..v47)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "fast_dense_tables.inc"
%include "fast_dense_isa.inc"

RDNA4_KERNEL_DESC 256, 64, 64, 48, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2,  S_TTMP9                ; s2 = row m
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=x_q8 (or out_f32), s[6:7]=x_sc, s[8:9]=x_f32, s[10:11]=tables
    R4_S_LOAD_B256       12, 0, 32                  ; s12=M, s13=K, s14=k_off_g, s15=x_st, s16=flags
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      2,  12
    R4_S_CBRANCH_SCC0    .exit

    R4_S_MOV_B32_LIT     20, FD_TBL_SM64_OFF
    FD_S_ADD64_U32       10, 20                     ; sm64_base
    R4_S_LSHR_B32        22, 13, R_IMM(7)           ; s22 = G = K / 128

    R4_V_AND_B32_E32     1,  R_IMM(31), 0           ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2,  R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 23, 2                    ; s23 = wave (0..7)

    R4_V_LSHLREV_B32_E32 8,  R_IMM(4),  1           ; v8 = lane * 16 (f32x4 off)
    R4_V_LSHLREV_B32_E32 11, R_IMM(2),  1           ; v11 = lane * 4 (i8x4 store off)
    R4_V_LSHRREV_B32_E32 9,  R_IMM(3),  1
    R4_V_LSHLREV_B32_E32 9,  R_IMM(2),  9           ; v9 = (lane >> 3) * 4
    R4_V_AND_B32_E32     10, R_IMM(7),  1
    R4_V_LSHLREV_B32_E32 10, R_IMM(2),  10          ; v10 = (lane & 7) * 4
    R4_V_XOR_B32_E32     42, R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 42, R_IMM(2),  42          ; v42 = (lane ^ 16) * 4

    R4_S_MOV_B32_LIT     24, FD_HAD_SCALE_F32
    R4_S_MOV_B32_LIT     25, 0x80000000
    R4_S_MOV_B32_LIT     26, 0x7FFFFFFF

    ; Advance x_f32 (s[8:9]) += m * x_tok_stride
    R4_S_MUL_I32         20, 2,  15
    FD_S_ADD64_U32       8,  20

    ; Fast single-pass ROTATE_ONLY_F32 mode (flags & 4): write rotated f32[M, K] to s[4:5]
    R4_S_BITCMP1_B32     16, R_IMM(2)
    R4_S_CBRANCH_SCC0    .quant_mode

    R4_S_MUL_I32         20, 2,  13                 ; m * K
    R4_S_LSHL_B32        20, 20, R_IMM(2)           ; m * K * 4
    FD_S_ADD64_U32       4,  20                     ; out_f32 + m * K * 4

    R4_S_MOV_B32         27, 23                     ; s27 = g = wave
.rot_lp:
    R4_S_CMP_LT_U32      27, 22
    R4_S_CBRANCH_SCC0    .exit
    R4_S_LSHL_B32        20, 27, R_IMM(9)           ; g * 512
    R4_S_ADD_CO_U32      28, 8,  20
    R4_S_ADD_CO_CI_U32   29, 9,  R_IMM(0)
    R4_GLOBAL_LOAD_B128  24, 8,  28, 0
    R4_S_ADD_CO_U32      20, 27, 14                 ; g + k_off_g
    R4_S_LSHL_B32        20, 20, R_IMM(4)
    R4_S_ADD_CO_U32      28, 10, 20
    R4_S_ADD_CO_CI_U32   29, 11, R_IMM(0)
    R4_GLOBAL_LOAD_B32   13, 9,  28, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHRREV_B32_E32 13, R_VSRC(10), 13
    FD_APPLY_SIGN4_V24_27 13, 14, 25
    FD_FWHT128_V24_27_NORM 42, 24
    R4_S_LSHL_B32        20, 27, R_IMM(9)           ; g * 512
    R4_S_ADD_CO_U32      28, 4,  20
    R4_S_ADD_CO_CI_U32   29, 5,  R_IMM(0)
    R4_GLOBAL_STORE_B128 8,  24, 28, 0
    R4_S_ADD_CO_U32      27, 27, R_IMM(8)
    R4_S_BRANCH          .rot_lp

.quant_mode:
    ; Advance x_q8 (s[4:5]) += m * K and x_sc (s[6:7]) += m * 4
    R4_S_MUL_I32         20, 2,  13                 ; m * K
    FD_S_ADD64_U32       4,  20                     ; x_q8 + m * K
    R4_S_LSHL_B32        20, 2,  R_IMM(2)
    FD_S_ADD64_U32       6,  20                     ; x_sc + m * 4

    ; ========================================================================
    ; Pass 1: compute per-row amax across g = wave, wave+8, ... < G
    ; ========================================================================
    R4_V_MOV_B32_E32     40, R_IMM(0)               ; v40 = local amax
    R4_S_MOV_B32         27, 23                     ; s27 = g
.p1_loop:
    R4_S_CMP_LT_U32      27, 22
    R4_S_CBRANCH_SCC0    .p1_done

    R4_S_LSHL_B32        20, 27, R_IMM(9)           ; g * 512
    R4_S_ADD_CO_U32      28, 8,  20
    R4_S_ADD_CO_CI_U32   29, 9,  R_IMM(0)
    R4_GLOBAL_LOAD_B128  24, 8,  28, 0

    R4_S_BITCMP1_B32     16, R_IMM(1)
    R4_S_CBRANCH_SCC1    .p1_wait_only
    R4_S_ADD_CO_U32      20, 27, 14
    R4_S_LSHL_B32        20, 20, R_IMM(4)
    R4_S_ADD_CO_U32      28, 10, 20
    R4_S_ADD_CO_CI_U32   29, 11, R_IMM(0)
    R4_GLOBAL_LOAD_B32   13, 9,  28, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHRREV_B32_E32 13, R_VSRC(10), 13
    FD_APPLY_SIGN4_V24_27 13, 14, 25
    FD_FWHT128_V24_27_NORM 42, 24
    R4_S_BRANCH          .p1_abs
.p1_wait_only:
    R4_S_WAIT_LOADCNT    0
.p1_abs:
    R4_V_AND_B32_E32     24, 26, 24
    R4_V_AND_B32_E32     25, 26, 25
    R4_V_AND_B32_E32     26, 26, 26
    R4_V_AND_B32_E32     27, 26, 27
    R4_V_MAX_NUM_F32_E32 24, R_VSRC(24), 25
    R4_V_MAX_NUM_F32_E32 26, R_VSRC(26), 27
    R4_V_MAX_NUM_F32_E32 24, R_VSRC(24), 26
    R4_V_MAX_NUM_F32_E32 40, R_VSRC(40), 24

    R4_S_ADD_CO_U32      27, 27, R_IMM(8)
    R4_S_BRANCH          .p1_loop

.p1_done:
    ; Wave32 max reduction
    R4_V_MAX_NUM_F32_DPP 40, 40, 40, 0x00B1
    R4_V_MAX_NUM_F32_DPP 40, 40, 40, 0x004E
    R4_V_MAX_NUM_F32_DPP 40, 40, 40, 0x0164
    R4_V_MAX_NUM_F32_DPP 40, 40, 40, 0x0168
    R4_DS_BPERMUTE_B32   41, 42, 40
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 40, R_VSRC(40), 41

    ; Store wave max -> LDS[wave*4]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 20, S_VCC_LO
    R4_S_LSHL_B32        21, 23, R_IMM(2)
    R4_V_MOV_B32_E32     14, 21
    R4_DS_STORE_B32      14, 40, 0
    R4_S_MOV_B32         S_EXEC_LO, 20
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; All lanes read 8 wave maxes from LDS[0..31] -> global amax in v40
    R4_V_MOV_B32_E32     14, R_IMM(0)
    R4_DS_LOAD_B128      16, 14, 0
    R4_DS_LOAD_B128      20, 14, 16
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 16, R_VSRC(16), 17
    R4_V_MAX_NUM_F32_E32 18, R_VSRC(18), 19
    R4_V_MAX_NUM_F32_E32 20, R_VSRC(20), 21
    R4_V_MAX_NUM_F32_E32 22, R_VSRC(22), 23
    R4_V_MAX_NUM_F32_E32 16, R_VSRC(16), 18
    R4_V_MAX_NUM_F32_E32 20, R_VSRC(20), 22
    R4_V_MAX_NUM_F32_E32 40, R_VSRC(16), 20         ; v40 = row amax

    ; xs = (amax > 0) ? max(amax / 127.0f, 1e-20f) : 0.0f
    R4_S_MOV_B32_LIT     30, 0x3C010204             ; 1.0f / 127.0f
    R4_S_MOV_B32_LIT     31, 0x1E3CE508             ; 1e-20f
    R4_V_MUL_F32_E32     41, 30, 40                 ; amax / 127.0f
    R4_V_MAX_NUM_F32_E32 41, 31, 41                 ; max(..., 1e-20f)
    R4_V_CMP_LT_F32_E32  R_IMM(0), 40               ; 0 < amax ?
    R4_V_MOV_B32_E32     43, R_IMM(0)
    R4_V_CNDMASK_B32_E32 41, R_VSRC(43), 41         ; v41 = xs
    R4_V_RCP_F32_E32     44, R_VSRC(41)
    R4_V_CNDMASK_B32_E32 44, R_VSRC(43), 44         ; v44 = inv_s = (amax > 0) ? 1/xs : 0
    R4_V_READFIRSTLANE_B32 32, 44                   ; s32 = inv_s

    ; Thread 0 stores xs to x_sc[m]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 20, S_VCC_LO
    R4_GLOBAL_STORE_B32  43, 41, 6, 0
    R4_S_MOV_B32         S_EXEC_LO, 20

    ; ========================================================================
    ; Pass 2: rotate & quantize each group g -> x_q8[m, g*128..+127]
    ; ========================================================================
    R4_S_MOV_B32_LIT     33, 0xC2FE0000             ; -127.0f
    R4_S_MOV_B32_LIT     34, 0x42FE0000             ; +127.0f
    R4_S_MOV_B32_LIT     35, 0x00000400             ; perm0
    R4_S_MOV_B32_LIT     36, 0x05040100             ; perm1

    R4_S_MOV_B32         27, 23                     ; s27 = g
.p2_loop:
    R4_S_CMP_LT_U32      27, 22
    R4_S_CBRANCH_SCC0    .exit

    R4_S_LSHL_B32        20, 27, R_IMM(9)
    R4_S_ADD_CO_U32      28, 8,  20
    R4_S_ADD_CO_CI_U32   29, 9,  R_IMM(0)
    R4_GLOBAL_LOAD_B128  24, 8,  28, 0

    R4_S_BITCMP1_B32     16, R_IMM(1)
    R4_S_CBRANCH_SCC1    .p2_wait_only
    R4_S_ADD_CO_U32      20, 27, 14
    R4_S_LSHL_B32        20, 20, R_IMM(4)
    R4_S_ADD_CO_U32      28, 10, 20
    R4_S_ADD_CO_CI_U32   29, 11, R_IMM(0)
    R4_GLOBAL_LOAD_B32   13, 9,  28, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHRREV_B32_E32 13, R_VSRC(10), 13
    FD_APPLY_SIGN4_V24_27 13, 14, 25
    FD_FWHT128_V24_27_NORM 42, 24
    R4_S_BRANCH          .p2_quant
.p2_wait_only:
    R4_S_WAIT_LOADCNT    0
.p2_quant:
%assign _c 0
%rep 4
    R4_V_MUL_F32_E32     (24 + _c), 32, (24 + _c)
    R4_V_RNDNE_F32_E32   (24 + _c), R_VSRC(24 + _c)
    R4_V_MAX_NUM_F32_E32 (24 + _c), 33, (24 + _c)
    R4_V_MIN_NUM_F32_E32 (24 + _c), 34, (24 + _c)
    R4_V_CVT_I32_F32_E32 (24 + _c), R_VSRC(24 + _c)
%assign _c (_c + 1)
%endrep
    R4_V_PERM_B32        24, R_VSRC(25), R_VSRC(24), 35
    R4_V_PERM_B32        26, R_VSRC(27), R_VSRC(26), 35
    R4_V_PERM_B32        24, R_VSRC(26), R_VSRC(24), 36

    R4_S_LSHL_B32        20, 27, R_IMM(7)           ; g * 128
    R4_S_ADD_CO_U32      28, 4,  20
    R4_S_ADD_CO_CI_U32   29, 5,  R_IMM(0)
    R4_GLOBAL_STORE_B32  11, 24, 28, 0

    R4_S_ADD_CO_U32      27, 27, R_IMM(8)
    R4_S_BRANCH          .p2_loop

.exit:
    R4_S_ENDPGM
