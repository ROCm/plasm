; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; serving/stq/k_stq_build_head_2bit_n80.asm - RDNA4 (gfx1201) Load-Time 2-Bit
; Lloyd-Max LM Head Shadow Builder from STQ SPEC1 n=80 Weights
;
; Identical ABI and output format to k_stq_build_head_2bit.asm (n=96), using
; SPEC1 n=80 (160B/tile, W=40 u32 words) decode.
;
; Kernarg (64B):
;   +0x00: u64 W_2bit      (output buffer, (N/128) * (K/128) * 4352 bytes)
;   +0x08: u64 trellis     (SPEC1 n=80 weights, pack or pair_major)
;   +0x10: u64 suh_fp16    (fp16[K])
;   +0x18: u64 svh_fp16    (fp16[N])
;   +0x20: u32 N           (vocab size, multiple of 128)
;   +0x24: u32 K           (hidden dim, multiple of 128)
;   +0x28: u32 mult        (SPEC1 mult, e.g. 0x8000387B for spec1-w15 n=80)
;   +0x2C: u32 mask        (SPEC1 mask, e.g. 0x8FE08FF7 for spec1-w15 n=80)
;   +0x30: u32 win_mask    (0x7FFF w15, 0xFFFF w16)
;   +0x34: u32 tile_order  (0 = pack, 1 = pair_major)
;   +0x38: u64 reserved
;
; Launch: block_x = 256 (8 Wave32s), grid_x = (N/128) * (K/128) * 256
; LDS: 32768 bytes (128x128 fp16), VGPRs: 56 (v0..v55)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "stq_isa.inc"
%include "stq_tables.inc"

RDNA4_KERNEL_DESC 256, 64, 32768, 56, 0, 0x80
times (256 - 64) db 0

%macro BUILD_N80_UNPACK_WIN 0
    R4_DS_BPERMUTE_B32   28, 41, 36
    R4_DS_BPERMUTE_B32   31, 41, 37
    R4_DS_BPERMUTE_B32   29, 42, 36
    R4_DS_BPERMUTE_B32   32, 42, 37
    R4_DS_BPERMUTE_B32   30, 43, 36
    R4_DS_BPERMUTE_B32   33, 43, 37
    R4_S_WAIT_DSCNT      0
    R4_S_MOV_B32         S_VCC_LO, 57
    R4_V_CNDMASK_B32_E32 28, R_VSRC(28), 31
    R4_S_MOV_B32         S_VCC_LO, 58
    R4_V_CNDMASK_B32_E32 29, R_VSRC(29), 32
    R4_S_MOV_B32         S_VCC_LO, 59
    R4_V_CNDMASK_B32_E32 30, R_VSRC(30), 33
    R4_V_ALIGNBIT_B32    46, R_VSRC(29), R_VSRC(28), R_VSRC(48)
    R4_V_ALIGNBIT_B32    47, R_VSRC(30), R_VSRC(29), R_VSRC(48)
%endmacro

%macro BUILD_N80_DECODE_8_SCALED 0
    R4_V_LSHRREV_B32_E32 28, R_IMM(3),  47
    R4_V_ALIGNBIT_B32    29, R_VSRC(47), R_VSRC(46), R_IMM(30)
    R4_V_ALIGNBIT_B32    30, R_VSRC(47), R_VSRC(46), R_IMM(25)
    R4_V_ALIGNBIT_B32    31, R_VSRC(47), R_VSRC(46), R_IMM(20)
    R4_V_AND_B32_E32     28, 35, 28
    R4_V_AND_B32_E32     29, 35, 29
    R4_V_AND_B32_E32     30, 35, 30
    R4_V_AND_B32_E32     31, 35, 31
    R4_V_MUL_LO_U32      28, R_VSRC(28), 33
    R4_V_MUL_LO_U32      29, R_VSRC(29), 33
    R4_V_MUL_LO_U32      30, R_VSRC(30), 33
    R4_V_MUL_LO_U32      31, R_VSRC(31), 33
    R4_V_AND_B32_E32     28, 34, 28
    R4_V_AND_B32_E32     29, 34, 29
    R4_V_AND_B32_E32     30, 34, 30
    R4_V_AND_B32_E32     31, 34, 31
    R4_V_PERM_B32        32, R_VSRC(29), R_VSRC(28), 60
    R4_V_PERM_B32        33, R_VSRC(29), R_VSRC(28), 61
    R4_V_PERM_B32        34, R_VSRC(31), R_VSRC(30), 60
    R4_V_PERM_B32        35, R_VSRC(31), R_VSRC(30), 61
    R4_V_PK_ADD_F16      24, R_VSRC(32), R_VSRC(33)
    R4_V_PK_ADD_F16      25, R_VSRC(34), R_VSRC(35)

    R4_V_LSHRREV_B32_E32 28, R_IMM(15), 46
    R4_V_LSHRREV_B32_E32 29, R_IMM(10), 46
    R4_V_LSHRREV_B32_E32 30, R_IMM(5),  46
    R4_V_AND_B32_E32     28, 35, 28
    R4_V_AND_B32_E32     29, 35, 29
    R4_V_AND_B32_E32     30, 35, 30
    R4_V_AND_B32_E32     31, 35, 46
    R4_V_MUL_LO_U32      28, R_VSRC(28), 33
    R4_V_MUL_LO_U32      29, R_VSRC(29), 33
    R4_V_MUL_LO_U32      30, R_VSRC(30), 33
    R4_V_MUL_LO_U32      31, R_VSRC(31), 33
    R4_V_AND_B32_E32     28, 34, 28
    R4_V_AND_B32_E32     29, 34, 29
    R4_V_AND_B32_E32     30, 34, 30
    R4_V_AND_B32_E32     31, 34, 31
    R4_V_PERM_B32        32, R_VSRC(29), R_VSRC(28), 60
    R4_V_PERM_B32        33, R_VSRC(29), R_VSRC(28), 61
    R4_V_PERM_B32        34, R_VSRC(31), R_VSRC(30), 60
    R4_V_PERM_B32        35, R_VSRC(31), R_VSRC(30), 61
    R4_V_PK_ADD_F16      26, R_VSRC(32), R_VSRC(33)
    R4_V_PK_ADD_F16      27, R_VSRC(34), R_VSRC(35)

    R4_V_PK_MUL_F16      24, R_VSRC(24), 36
    R4_V_PK_MUL_F16      25, R_VSRC(25), 36
    R4_V_PK_MUL_F16      26, R_VSRC(26), 36
    R4_V_PK_MUL_F16      27, R_VSRC(27), 36
%endmacro

%macro QUANT_2BIT_1 2
    R4_V_MOV_B32_E32     %1, R_IMM(0)
    R4_V_CMP_LT_F32_E32  47, %2
    R4_V_ADD_NC_U32_E32  35, R_IMM(1), %1
    R4_V_CNDMASK_B32_E32 %1, R_VSRC(%1), 35
    R4_V_CMP_LT_F32_E32  R_IMM(0), %2
    R4_V_ADD_NC_U32_E32  35, R_IMM(1), %1
    R4_V_CNDMASK_B32_E32 %1, R_VSRC(%1), 35
    R4_V_CMP_LT_F32_E32  46, %2
    R4_V_ADD_NC_U32_E32  35, R_IMM(1), %1
    R4_V_CNDMASK_B32_E32 %1, R_VSRC(%1), 35
%endmacro

    R4_S_MOV_B32         3,  S_TTMP9
    R4_S_LOAD_B256       4,  0, 0
    R4_S_LOAD_B256       12, 0, 32
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32         20, 12
    R4_S_MOV_B32         21, 13
    R4_S_MOV_B32         33, 14
    R4_S_MOV_B32         34, 15
    R4_S_MOV_B32         35, 16
    R4_S_MOV_B32         37, 17

    R4_S_LSHR_B32        25, 21, R_IMM(7)
    R4_S_MOV_B32         2,  R_IMM(0)
    R4_S_MOV_B32         26, 3
.div_g:
    R4_S_CMP_LT_U32      26, 25
    R4_S_CBRANCH_SCC1    .div_g_done
    R4_S_SUB_CO_U32      26, 26, 25
    R4_S_ADD_CO_U32      2,  2,  R_IMM(1)
    R4_S_BRANCH          .div_g
.div_g_done:

    R4_S_MOV_B32_LIT     28, 4352
    R4_S_MUL_HI_U32      29, 3, 28
    R4_S_MUL_I32         28, 3, 28
    R4_S_ADD_CO_U32      4,  4, 28
    R4_S_ADD_CO_CI_U32   5,  5, 29

    R4_V_AND_B32_E32     1,  R_IMM(31), 0
    R4_V_LSHRREV_B32_E32 2,  R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 16, 2

    ; T_ptr(kt = g*8, tn = nb*8 + wave) and k_stride_bytes (s22); tile = 160 B
    R4_S_LSHL_B32        51, 2,  R_IMM(3)
    R4_S_ADD_CO_U32      51, 51, 16
    R4_S_MOV_B32_LIT     52, 160
    R4_S_LSHL_B32        53, 26, R_IMM(3)
    R4_S_CMP_EQ_U32      37, R_IMM(0)
    R4_S_CBRANCH_SCC0    .pm_stride

    R4_S_LSHR_B32        54, 20, R_IMM(4)
    R4_S_MUL_I32         22, 54, 52
    R4_S_MUL_I32         54, 53, 54
    R4_S_ADD_CO_U32      54, 54, 51
    R4_S_BRANCH          .add_t_off

.pm_stride:
    R4_S_MOV_B32_LIT     22, 320
    R4_S_LSHR_B32        54, 51, R_IMM(1)
    R4_S_LSHR_B32        55, 21, R_IMM(4)
    R4_S_MUL_I32         54, 54, 55
    R4_S_ADD_CO_U32      54, 54, 53
    R4_S_LSHL_B32        54, 54, R_IMM(1)
    R4_S_AND_B32         55, 51, R_IMM(1)
    R4_S_OR_B32          54, 54, 55

.add_t_off:
    R4_S_MUL_HI_U32      55, 54, 52
    R4_S_MUL_I32         54, 54, 52
    R4_S_ADD_CO_U32      6,  6,  54
    R4_S_ADD_CO_CI_U32   7,  7,  55

    ; Precompute n=80 (W=40) load & bpermute geometry
    R4_V_LSHLREV_B32_E32 2,  R_IMM(2), 1
    R4_V_ADD_NC_U32_E32  40, R_IMM(32), 1
    R4_V_MIN_U32_E32     40, R_IMM(39), 40
    R4_V_LSHLREV_B32_E32 40, R_IMM(2), 40

    R4_V_ADD_NC_U32_E32  28, R_IMM(1), 1
    R4_V_MUL_LO_U32      28, R_VSRC(28), R_IMM(40)
    R4_V_SUB_NC_U32_E32  48, R_IMM(0), 28
    R4_V_AND_B32_E32     48, R_IMM(31), 48
    R4_V_ADD_NC_U32_E32  41, R_NEG(1), 28
    R4_V_LSHRREV_B32_E32 41, R_IMM(5), 41
    R4_V_MOV_B32_E32     29, R_IMM(39)
    R4_V_ADD_NC_U32_E32  42, R_NEG(1), 41
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 41
    R4_V_CNDMASK_B32_E32 42, R_VSRC(42), 29
    R4_V_ADD_NC_U32_E32  43, R_NEG(1), 42
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 42
    R4_V_CNDMASK_B32_E32 43, R_VSRC(43), 29

    R4_V_CMP_LE_U32_E32  R_IMM(32), 41
    R4_S_MOV_B32         57, S_VCC_LO
    R4_V_CMP_LE_U32_E32  R_IMM(32), 42
    R4_S_MOV_B32         58, S_VCC_LO
    R4_V_CMP_LE_U32_E32  R_IMM(32), 43
    R4_S_MOV_B32         59, S_VCC_LO
    R4_V_AND_B32_E32     41, R_IMM(31), 41
    R4_V_AND_B32_E32     42, R_IMM(31), 42
    R4_V_AND_B32_E32     43, R_IMM(31), 43
    R4_V_LSHLREV_B32_E32 41, R_IMM(2), 41
    R4_V_LSHLREV_B32_E32 42, R_IMM(2), 42
    R4_V_LSHLREV_B32_E32 43, R_IMM(2), 43

    R4_S_MOV_B32_LIT     36, STQ_SCALE_PK_F16
    R4_S_MOV_B32_LIT     60, STQ_PERM_LO
    R4_S_MOV_B32_LIT     61, STQ_PERM_HI
    R4_S_MOV_B32_LIT     23, STQ_HAD_SCALE_F32

    R4_V_XOR_B32_E32     7,  R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 7,  R_IMM(2), 7

    ; Phase 1: Decode 8x8 SPEC1 n=80 tiles -> LDS fp16[k=0..127][n=0..127]
    R4_V_AND_B32_E32     28, R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 28, R_IMM(9), 28
    R4_V_LSHRREV_B32_E32 29, R_IMM(2), 1
    R4_S_LSHL_B32        28, 16, R_IMM(4)
    R4_V_ADD_NC_U32_E32  29, 28, 29
    R4_V_LSHLREV_B32_E32 29, R_IMM(1), 29
    R4_V_ADD_NC_U32_E32  3,  R_VSRC(28), 29

    R4_S_MOV_B32         27, R_IMM(0)
.ph1_loop:
    R4_GLOBAL_LOAD_B32   36, 2,  6, 0
    R4_GLOBAL_LOAD_B32   37, 40, 6, 0
    R4_S_WAIT_LOADCNT    0

    BUILD_N80_UNPACK_WIN
    BUILD_N80_DECODE_8_SCALED

    R4_V_LSHRREV_B32_E32 28, R_IMM(16), 24
    R4_V_LSHRREV_B32_E32 29, R_IMM(16), 25
    R4_V_LSHRREV_B32_E32 30, R_IMM(16), 26
    R4_V_LSHRREV_B32_E32 31, R_IMM(16), 27

    R4_DS_STORE_B16      3, 24, 0
    R4_DS_STORE_B16      3, 28, 256
    R4_DS_STORE_B16      3, 25, 2048
    R4_DS_STORE_B16      3, 29, 2304
    R4_DS_STORE_B16      3, 26, 16
    R4_DS_STORE_B16      3, 30, 272
    R4_DS_STORE_B16      3, 27, 2064
    R4_DS_STORE_B16      3, 31, 2320

    R4_V_MOV_B32_LIT     32, 4096
    R4_V_ADD_NC_U32_E32  3,  R_VSRC(3), 32
    R4_S_ADD_CO_U32      6,  6,  22
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_LT_U32      27, R_IMM(8)
    R4_S_CBRANCH_SCC1    .ph1_loop

    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Phase 2: H128 along K * suh
    R4_V_LSHLREV_B32_E32 4,  R_IMM(3), 1
    R4_S_LSHL_B32        28, 26, R_IMM(8)
    R4_S_ADD_CO_U32      8,  8,  28
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)
    R4_GLOBAL_LOAD_B64   28, 4,  8,  0
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHRREV_B32_E32 30, R_IMM(16), 28
    R4_V_LSHRREV_B32_E32 31, R_IMM(16), 29
    R4_V_CVT_F32_F16_E32 8,  R_VSRC(28)
    R4_V_CVT_F32_F16_E32 9,  R_VSRC(30)
    R4_V_CVT_F32_F16_E32 10, R_VSRC(29)
    R4_V_CVT_F32_F16_E32 11, R_VSRC(31)
    R4_V_MUL_F32_E32     8,  23, 8
    R4_V_MUL_F32_E32     9,  23, 9
    R4_V_MUL_F32_E32     10, 23, 10
    R4_V_MUL_F32_E32     11, 23, 11

    R4_V_LSHLREV_B32_E32 3,  R_IMM(10), 1
    R4_S_LSHL_B32        28, 16, R_IMM(1)
    R4_V_ADD_NC_U32_E32  3,  28, 3

    R4_S_MOV_B32         27, R_IMM(0)
.ph2_loop:
    R4_DS_LOAD_U16       24, 3, 0
    R4_DS_LOAD_U16       25, 3, 256
    R4_DS_LOAD_U16       26, 3, 512
    R4_DS_LOAD_U16       27, 3, 768
    R4_S_WAIT_DSCNT      0
    R4_V_CVT_F32_F16_E32 24, R_VSRC(24)
    R4_V_CVT_F32_F16_E32 25, R_VSRC(25)
    R4_V_CVT_F32_F16_E32 26, R_VSRC(26)
    R4_V_CVT_F32_F16_E32 27, R_VSRC(27)

    STQ_FWHT128_V24_27_REG 7

    R4_V_MUL_F32_E32     24, R_VSRC(8),  24
    R4_V_MUL_F32_E32     25, R_VSRC(9),  25
    R4_V_MUL_F32_E32     26, R_VSRC(10), 26
    R4_V_MUL_F32_E32     27, R_VSRC(11), 27

    R4_V_CVT_F16_F32_E32 24, R_VSRC(24)
    R4_V_CVT_F16_F32_E32 25, R_VSRC(25)
    R4_V_CVT_F16_F32_E32 26, R_VSRC(26)
    R4_V_CVT_F16_F32_E32 27, R_VSRC(27)

    R4_DS_STORE_B16      3, 24, 0
    R4_DS_STORE_B16      3, 25, 256
    R4_DS_STORE_B16      3, 26, 512
    R4_DS_STORE_B16      3, 27, 768
    R4_S_WAIT_DSCNT      0

    R4_V_ADD_NC_U32_E32  3,  R_IMM(16), 3
    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_LT_U32      27, R_IMM(16)
    R4_S_CBRANCH_SCC1    .ph2_loop

    R4_S_BARRIER

    ; Phase 3: H128 along N * svh
    R4_S_LSHL_B32        28, 2, R_IMM(8)
    R4_S_ADD_CO_U32      10, 10, 28
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_GLOBAL_LOAD_B64   28, 4,  10, 0
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHRREV_B32_E32 30, R_IMM(16), 28
    R4_V_LSHRREV_B32_E32 31, R_IMM(16), 29
    R4_V_CVT_F32_F16_E32 8,  R_VSRC(28)
    R4_V_CVT_F32_F16_E32 9,  R_VSRC(30)
    R4_V_CVT_F32_F16_E32 10, R_VSRC(29)
    R4_V_CVT_F32_F16_E32 11, R_VSRC(31)
    R4_V_MUL_F32_E32     8,  23, 8
    R4_V_MUL_F32_E32     9,  23, 9
    R4_V_MUL_F32_E32     10, 23, 10
    R4_V_MUL_F32_E32     11, 23, 11

    R4_S_LSHL_B32        28, 16, R_IMM(8)
    R4_V_ADD_NC_U32_E32  3,  28, 4

    R4_S_MOV_B32         27, R_IMM(0)
.ph3_loop:
    R4_DS_LOAD_B64       28, 3, 0
    R4_S_WAIT_DSCNT      0
    R4_V_LSHRREV_B32_E32 30, R_IMM(16), 28
    R4_V_LSHRREV_B32_E32 31, R_IMM(16), 29
    R4_V_CVT_F32_F16_E32 24, R_VSRC(28)
    R4_V_CVT_F32_F16_E32 25, R_VSRC(30)
    R4_V_CVT_F32_F16_E32 26, R_VSRC(29)
    R4_V_CVT_F32_F16_E32 27, R_VSRC(31)

    STQ_FWHT128_V24_27_REG 7

    R4_V_MUL_F32_E32     24, R_VSRC(8),  24
    R4_V_MUL_F32_E32     25, R_VSRC(9),  25
    R4_V_MUL_F32_E32     26, R_VSRC(10), 26
    R4_V_MUL_F32_E32     27, R_VSRC(11), 27

    R4_V_CVT_PK_RTZ_F16_F32_E32 28, R_VSRC(24), 25
    R4_V_CVT_PK_RTZ_F16_F32_E32 29, R_VSRC(26), 27
    R4_DS_STORE_B64      3,  28, 0
    R4_S_WAIT_DSCNT      0

    R4_V_MOV_B32_LIT     32, 2048
    R4_V_ADD_NC_U32_E32  3,  R_VSRC(3), 32
    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_LT_U32      27, R_IMM(16)
    R4_S_CBRANCH_SCC1    .ph3_loop

    R4_S_BARRIER

    ; Phase 4: Quantize each row r in 0..127 -> 2-bit Lloyd-Max
    R4_V_LSHLREV_B32_E32 3,  R_IMM(10), 1
    R4_S_LSHL_B32        28, 16, R_IMM(1)
    R4_V_ADD_NC_U32_E32  3,  28, 3

    R4_V_AND_B32_E32     5,  R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 5,  R_IMM(1), 5

    R4_V_LSHRREV_B32_E32 28, R_IMM(2), 1
    R4_V_AND_B32_E32     29, R_IMM(3), 28
    R4_V_LSHLREV_B32_E32 29, R_IMM(2), 29
    R4_V_MOV_B32_LIT     30, 256
    R4_V_MOV_B32_LIT     31, 2304
    R4_V_CMP_LE_U32_E32  R_IMM(4), 28
    R4_V_CNDMASK_B32_E32 30, R_VSRC(30), 31
    R4_V_ADD_NC_U32_E32  6,  R_VSRC(30), 29

    R4_S_MOV_B32_LIT     40, 0x3C000000
    R4_S_MOV_B32_LIT     41, 0x2EDBE6FF
    R4_S_MOV_B32_LIT     42, 0x80000000
    R4_S_MOV_B32_LIT     43, 0xBFC00000

    R4_S_MOV_B32         27, R_IMM(0)
    R4_S_MOV_B32         44, 16
.ph4_loop:
    R4_DS_LOAD_U16       24, 3, 0
    R4_DS_LOAD_U16       25, 3, 256
    R4_DS_LOAD_U16       26, 3, 512
    R4_DS_LOAD_U16       27, 3, 768
    R4_S_WAIT_DSCNT      0
    R4_V_CVT_F32_F16_E32 24, R_VSRC(24)
    R4_V_CVT_F32_F16_E32 25, R_VSRC(25)
    R4_V_CVT_F32_F16_E32 26, R_VSRC(26)
    R4_V_CVT_F32_F16_E32 27, R_VSRC(27)

    R4_V_MUL_F32_E32     28, R_VSRC(24), 24
    R4_V_FMAC_F32_E32    28, R_VSRC(25), 25
    R4_V_FMAC_F32_E32    28, R_VSRC(26), 26
    R4_V_FMAC_F32_E32    28, R_VSRC(27), 27
    R4_WAVE32_SUM_F32    28, 29
    R4_V_MUL_F32_E32     28, 40, 28
    R4_V_MAX_NUM_F32_E32 28, 41, 28
    R4_V_RSQ_F32_E32     29, R_VSRC(28)
    R4_V_MUL_F32_E32     28, R_VSRC(28), 29
    R4_V_READFIRSTLANE_B32 46, 28
    R4_S_XOR_B32         47, 46, 42

    QUANT_2BIT_1         20, 24
    QUANT_2BIT_1         21, 25
    QUANT_2BIT_1         22, 26
    QUANT_2BIT_1         23, 27

    R4_V_CVT_F32_U32_E32 28, R_VSRC(20)
    R4_V_CVT_F32_U32_E32 29, R_VSRC(21)
    R4_V_CVT_F32_U32_E32 30, R_VSRC(22)
    R4_V_CVT_F32_U32_E32 31, R_VSRC(23)
    R4_V_ADD_F32_E32     28, 43, 28
    R4_V_ADD_F32_E32     29, 43, 29
    R4_V_ADD_F32_E32     30, 43, 30
    R4_V_ADD_F32_E32     31, 43, 31

    R4_V_MUL_F32_E32     32, R_VSRC(24), 28
    R4_V_FMAC_F32_E32    32, R_VSRC(25), 29
    R4_V_FMAC_F32_E32    32, R_VSRC(26), 30
    R4_V_FMAC_F32_E32    32, R_VSRC(27), 31
    R4_V_MUL_F32_E32     33, R_VSRC(28), 28
    R4_V_FMAC_F32_E32    33, R_VSRC(29), 29
    R4_V_FMAC_F32_E32    33, R_VSRC(30), 30
    R4_V_FMAC_F32_E32    33, R_VSRC(31), 31

    R4_WAVE32_SUM_F32    32, 34
    R4_WAVE32_SUM_F32    33, 34
    R4_V_MAX_NUM_F32_E32 33, 41, 33
    R4_V_RCP_F32_E32     33, R_VSRC(33)
    R4_V_MUL_F32_E32     32, R_VSRC(32), 33
    R4_V_CVT_F16_F32_E32 32, R_VSRC(32)

    R4_V_LSHLREV_B32_E32 21, R_IMM(8),  21
    R4_V_LSHLREV_B32_E32 22, R_IMM(16), 22
    R4_V_LSHLREV_B32_E32 23, R_IMM(24), 23
    R4_V_OR_B32_E32      20, R_VSRC(20), 21
    R4_V_OR_B32_E32      22, R_VSRC(22), 23
    R4_V_OR_B32_E32      20, R_VSRC(20), 22
    R4_V_LSHLREV_B32_E32 20, R_VSRC(5), 20
    R4_V_MOV_B32_DPP     21, 20, 0x00B1
    R4_V_OR_B32_E32      20, R_VSRC(20), 21
    R4_V_MOV_B32_DPP     21, 20, 0x004E
    R4_V_OR_B32_E32      20, R_VSRC(20), 21

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 48, S_VCC_LO
    R4_S_LSHL_B32        49, 44, R_IMM(1)
    R4_V_MOV_B32_E32     34, 49
    R4_GLOBAL_STORE_B16  34, 32, 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 48

    R4_V_AND_B32_E32     34, R_IMM(3), 1
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 34
    R4_S_AND_SAVEEXEC_B32 48, S_VCC_LO
    R4_S_LSHL_B32        49, 44, R_IMM(4)
    R4_V_ADD_NC_U32_E32  34, 49, 6
    R4_GLOBAL_STORE_B32  34, 20, 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 48

    R4_V_ADD_NC_U32_E32  3,  R_IMM(16), 3
    R4_S_ADD_CO_U32      44, 44, R_IMM(8)
    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_LT_U32      27, R_IMM(16)
    R4_S_CBRANCH_SCC1    .ph4_loop

    R4_S_ENDPGM
