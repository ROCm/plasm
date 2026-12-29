; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; serving/fast_dense/k_fast8_gemv.asm - RDNA4 (gfx1201)
; FAST8 (I8-H128-B128H, G=128 or FAST8-B64, G=64) Decode GEMV (B = 1..8)
;
; Wire contract:
;   w_i8:   int8 [N, K] row-major, pre-rotated along K by sm64_fwht128_v1
;   sc_f16: fp16 [K/G_sc, N] group-major (G_sc in {128, 64})
;
; Kernarg (80B):
;   +0x00: u64 y_f32            (f32[B, N], stride y_tok_stride)
;   +0x08: u64 w_i8             (i8[N, K])
;   +0x10: u64 sc_f16           (fp16[K/G_sc, N], stride N * 2)
;   +0x18: u64 x_f32            (f32[B, K], stride x_tok_stride)
;   +0x20: u64 tables           (FastDenseTables 6656B GPU VA)
;   +0x28: u32 N                (arbitrary >= 1)
;   +0x2C: u32 K                (multiple of 128, <= 32768)
;   +0x30: u32 g_sc             (128 or 64)
;   +0x34: u32 B                (1..8)
;   +0x38: u32 k_offset_g       (k_base / 128)
;   +0x3C: u32 y_tok_stride     (bytes, e.g. N * 4)
;   +0x40: u32 x_tok_stride     (bytes, e.g. K * 4)
;   +0x44: u32 flags            (bit 1: X_ALREADY_ROTATED)
;   +0x48: u64 reserved
;
; Launch: block_x = 256 (8 waves = 8 rows), grid_x = ((N + 7) / 8) * 256, lds_bytes = 4096
; VGPRs: 56 (v0..v55)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "fast_dense_tables.inc"
%include "fast_dense_isa.inc"

RDNA4_KERNEL_DESC 256, 80, 4096, 56, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2,  S_TTMP9                ; s2 = row_blk
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=y, s[6:7]=w, s[8:9]=sc, s[10:11]=x
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=tables, s14=N, s15=K, s16=g_sc, s17=B, s18=k_off_g, s19=y_st
    R4_S_LOAD_B64        40, 0, 64                  ; s40=x_st, s41=flags
    R4_S_WAIT_KMCNT      0

    R4_V_AND_B32_E32     1,  R_IMM(31), 0           ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2,  R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 42, 2                    ; s42 = wave (0..7)

    R4_S_LSHL_B32        43, 2,  R_IMM(3)
    R4_S_ADD_CO_U32      43, 43, 42                 ; s43 = n
    R4_S_CMP_LT_U32      43, 14
    R4_S_MOV_B32         44, R_IMM(0)
    R4_S_CBRANCH_SCC0    .oob
    R4_S_MOV_B32         44, R_IMM(1)
.oob:
    R4_S_MOV_B32         45, 43
    R4_S_CMP_EQ_U32      44, R_IMM(1)
    R4_S_CBRANCH_SCC1    .nsafe
    R4_S_MOV_B32         45, R_IMM(0)
.nsafe:

    ; w_row (s[6:7]) += (u64)n_safe * K
    R4_S_MUL_HI_U32      21, 45, 15
    R4_S_MUL_I32         20, 45, 15
    R4_S_ADD_CO_U32      6,  6,  20
    R4_S_ADD_CO_CI_U32   7,  7,  21

    ; sc_f16 (s[8:9]) += n_safe * 2; row stride between groups = N * 2 (s46)
    R4_S_LSHL_B32        20, 45, R_IMM(1)
    FD_S_ADD64_U32       8,  20
    R4_S_LSHL_B32        46, 14, R_IMM(1)           ; s46 = N * 2

    ; sm64_base (s[12:13]) += FD_TBL_SM64_OFF
    R4_S_MOV_B32_LIT     20, FD_TBL_SM64_OFF
    FD_S_ADD64_U32       12, 20

    R4_S_LSHR_B32        47, 15, R_IMM(7)           ; s47 = G = K / 128

    ; Lane offsets
    R4_V_LSHLREV_B32_E32 2,  R_IMM(2),  1           ; v2 = lane * 4 (i8x4 off in group)
    R4_V_LSHLREV_B32_E32 8,  R_IMM(4),  1           ; v8 = lane * 16 (f32x4 off)
    R4_V_LSHRREV_B32_E32 9,  R_IMM(3),  1
    R4_V_LSHLREV_B32_E32 9,  R_IMM(2),  9           ; v9 = (lane >> 3) * 4
    R4_V_AND_B32_E32     10, R_IMM(7),  1
    R4_V_LSHLREV_B32_E32 10, R_IMM(2),  10          ; v10 = (lane & 7) * 4
    R4_V_XOR_B32_E32     42, R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 42, R_IMM(2),  42          ; v42 = (lane ^ 16) * 4
    R4_S_LSHL_B32        20, 42, R_IMM(9)           ; wave * 512
    R4_V_ADD_NC_U32_E32  43, 20, 8                  ; v43 = LDS store addr for wave

    R4_S_MOV_B32_LIT     50, FD_HAD_SCALE_F32
    R4_S_MOV_B32_LIT     51, 0x80000000
    R4_V_MOV_B32_E32     19, R_IMM(0)               ; v19 = 0 for scalar-like global_load_u16

%assign _b 0
%rep 8
    R4_V_MOV_B32_E32     (48 + _b), R_IMM(0)
%assign _b (_b + 1)
%endrep

    R4_S_MOV_B32         48, R_IMM(0)               ; s48 = g (0..G-1)
.g_loop:
    ; Cooperative load & rotate x[0..B-1] into LDS[0..4095]
    R4_S_CMP_LT_U32      42, 17
    R4_S_CBRANCH_SCC0    .skip_x

    R4_S_MUL_I32         20, 42, 40
    R4_S_LSHL_B32        21, 48, R_IMM(9)
    R4_S_ADD_CO_U32      20, 20, 21
    R4_S_ADD_CO_U32      22, 10, 20
    R4_S_ADD_CO_CI_U32   23, 11, R_IMM(0)
    R4_GLOBAL_LOAD_B128  24, 8,  22, 0

    R4_S_BITCMP1_B32     41, R_IMM(1)
    R4_S_CBRANCH_SCC1    .x_wait
    R4_S_ADD_CO_U32      20, 48, 18
    R4_S_LSHL_B32        20, 20, R_IMM(4)
    R4_S_ADD_CO_U32      22, 12, 20
    R4_S_ADD_CO_CI_U32   23, 13, R_IMM(0)
    R4_GLOBAL_LOAD_B32   13, 9,  22, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHRREV_B32_E32 13, R_VSRC(10), 13
    FD_APPLY_SIGN4_V24_27 13, 14, 51
    FD_FWHT128_V24_27_NORM 42, 50
    R4_S_BRANCH          .x_st
.x_wait:
    R4_S_WAIT_LOADCNT    0
.x_st:
    R4_DS_STORE_B128     43, 24, 0
.skip_x:

    ; Load 4 int8 weights for lane (128B coalesced across 32 lanes)
    R4_S_LSHL_B32        20, 48, R_IMM(7)           ; g * 128
    R4_S_ADD_CO_U32      22, 6,  20
    R4_S_ADD_CO_CI_U32   23, 7,  R_IMM(0)
    R4_GLOBAL_LOAD_B32   15, 2,  22, 0

    ; Load group scale fp16: if g_sc==128 -> sc[g, n]; if g_sc==64 -> sc[2g+(lane>>4), n]
    R4_S_CMP_EQ_U32      16, R_IMM(64)
    R4_S_CBRANCH_SCC1    .sc_g64
    R4_S_MUL_I32         20, 48, 46                 ; g * N * 2
    R4_S_ADD_CO_U32      24, 8,  20
    R4_S_ADD_CO_CI_U32   25, 9,  R_IMM(0)
    R4_GLOBAL_LOAD_U16   16, 19, 24, 0
    R4_S_BRANCH          .sc_issued
.sc_g64:
    R4_S_LSHL_B32        20, 48, R_IMM(1)           ; 2 * g
    R4_S_MUL_I32         20, 20, 46
    R4_S_ADD_CO_U32      24, 8,  20
    R4_S_ADD_CO_CI_U32   25, 9,  R_IMM(0)
    R4_V_LSHRREV_B32_E32 14, R_IMM(4), 1            ; 0 for lanes 0..15, 1 for 16..31
    R4_V_MUL_LO_U32      14, R_VSRC(14), 46         ; 0 or N*2
    R4_GLOBAL_LOAD_U16   16, 14, 24, 0
.sc_issued:

    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
    R4_S_WAIT_LOADCNT    0

    ; Convert scale fp16 -> f32 (v16) and unpack 4 signed i8 -> f32 * sc (v20..v23)
    R4_V_CVT_F32_F16_E32 16, R_VSRC(16)
%assign _j 0
%rep 4
    R4_V_BFE_I32         (20 + _j), R_VSRC(15), R_IMM(_j * 8), R_IMM(8)
    R4_V_CVT_F32_I32_E32 (20 + _j), R_VSRC(20 + _j)
    R4_V_MUL_F32_E32     (20 + _j), R_VSRC(16), (20 + _j)
%assign _j (_j + 1)
%endrep

%assign _b 0
%rep 8
%if _b > 0
    R4_S_CMP_LT_U32      R_IMM(_b), 17
    R4_S_CBRANCH_SCC0    .dot_done
%endif
    R4_DS_LOAD_B128      24, 8, (_b * 512)
    R4_S_WAIT_DSCNT      0
    R4_V_FMAC_F32_E32    (48 + _b), R_VSRC(20), 24
    R4_V_FMAC_F32_E32    (48 + _b), R_VSRC(21), 25
    R4_V_FMAC_F32_E32    (48 + _b), R_VSRC(22), 26
    R4_V_FMAC_F32_E32    (48 + _b), R_VSRC(23), 27
%assign _b (_b + 1)
%endrep
.dot_done:
    R4_S_BARRIER

    R4_S_ADD_CO_U32      48, 48, R_IMM(1)
    R4_S_CMP_LT_U32      48, 47
    R4_S_CBRANCH_SCC1    .g_loop

    ; Epilogue
    R4_S_CMP_EQ_U32      44, R_IMM(1)
    R4_S_CBRANCH_SCC0    .exit
    R4_S_LSHL_B32        20, 43, R_IMM(2)
    FD_S_ADD64_U32       4,  20

%assign _b 0
%rep 8
%if _b > 0
    R4_S_CMP_LT_U32      R_IMM(_b), 17
    R4_S_CBRANCH_SCC0    .exit
%endif
    R4_WAVE32_SUM_F32    (48 + _b), 28
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_GLOBAL_STORE_B32  19, (48 + _b), 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 25
    FD_S_ADD64_U32       4,  19
%assign _b (_b + 1)
%endrep

.exit:
    R4_S_ENDPGM
