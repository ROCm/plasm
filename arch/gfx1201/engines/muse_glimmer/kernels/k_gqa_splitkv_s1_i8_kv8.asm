; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/muse_glimmer/kernels/k_gqa_splitkv_s1_i8_kv8.asm
; Pure-NASM RDNA4 (gfx1201) 8-Wave Cooperative INT8-WMMA BQ=8 Split-KV Flash-GQA
; Stage 1 for HINT8 H_128 KV8 (layout: see k_qk_norm_rope_kv_kv8.asm).
; (32 Q / 2 KV = 16 Q heads per KV head, HD=128)
; Accumulates unnormalized O_part' in rotated domain (pure inverse H_128 applied
; in k_gqa_splitkv_s2_kv8).
;
; Kernarg (64B):
;   +0x00: u64 O_part       (float[n_splits, B, 32, 128], split_stride = B * 16384 B)
;   +0x08: u64 qkvg         (float[B, 8704], Q' at +0, stride 34816 B)
;   +0x10: u64 K_cache      (kv8[MAX_SLOTS, slot_bytes])
;   +0x18: u64 V_cache      (kv8[MAX_SLOTS, slot_bytes])
;   +0x20: u64 row_meta     ({u32 pos, u32 slot}[B])
;   +0x28: u32 is_swa
;   +0x2C: u32 slot_bytes   (n_pos * 260)
;   +0x30: u32 B
;   +0x34: u32 log2_splits  (1..5 -> n_splits = 2..32)
;   +0x38: u64 ml_part      (float2[n_splits, B, 32], split_stride = B * 256 B)
; Launch: block_x = 256, grid_x = ((B + 7) >> 3) * 2 * (1 << log2_splits) * 256,
;         lds_bytes = 16384
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "q8_1_inline.inc"

%macro R4_S_MUL_HI_U32 3
    dd (0x96800000 | (((%1) & 0x7F) << 16) | (((%3) & 0xFF) << 8) | ((%2) & 0xFF))
%endmacro

%macro R4_V_WMMA_I32_16X16X16_I8_I8 4
    dd (0xCC444000 | ((%1) & 0xFF))
    dd (0x78000000 | (((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

%macro R4_V_WMMA_I32_16X16X16_I8_U8 4
    dd (0xCC444000 | ((%1) & 0xFF))
    dd (0x38000000 | (((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

%macro R4_DS_STORE_B8 3
    dd (0xD8780000 | ((%3) & 0xFFFF))
    dd ((((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro R4_DS_LOAD_U16 3
    dd (0xD8F00000 | ((%3) & 0xFFFF))
    dd ((((%1) & 0xFF) << 24) | ((%2) & 0xFF))
%endmacro

%macro R4_DS_STORE_B64 3
    dd (0xD9340000 | ((%3) & 0xFFFF))
    dd ((((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro R4_DS_LOAD_B64 3
    dd (0xD9D80000 | ((%3) & 0xFFFF))
    dd ((((%1) & 0xFF) << 24) | ((%2) & 0xFF))
%endmacro

%macro R4_DS_STORE_B128 3
    dd (0xDB7C0000 | ((%3) & 0xFFFF))
    dd ((((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro R4_DS_LOAD_B128 3
    dd (0xDBFC0000 | ((%3) & 0xFFFF))
    dd ((((%1) & 0xFF) << 24) | ((%2) & 0xFF))
%endmacro

%macro R4_V_DUAL_MUL_F32 6
    dd (0xC8C60000 | (((%3) & 0xFF) << 9) | ((%2) & 0x1FF))
    dd ((((%1) & 0xFF) << 24) | ((((%4) >> 1) & 0x7F) << 17) | (((%6) & 0xFF) << 9) | ((%5) & 0x1FF))
%endmacro

%macro R4_V_DUAL_FMAC_F32 6
    dd (0xC8000000 | (((%3) & 0xFF) << 9) | ((%2) & 0x1FF))
    dd ((((%1) & 0xFF) << 24) | ((((%4) >> 1) & 0x7F) << 17) | (((%6) & 0xFF) << 9) | ((%5) & 0x1FF))
%endmacro

%macro R4_V_DUAL_ADD_F32 6
    dd (0xC9080000 | (((%3) & 0xFF) << 9) | ((%2) & 0x1FF))
    dd ((((%1) & 0xFF) << 24) | ((((%4) >> 1) & 0x7F) << 17) | (((%6) & 0xFF) << 9) | ((%5) & 0x1FF))
%endmacro

%macro R4_V_DUAL_FMAAK_F32 7
    dd (0xC8420000 | (((%3) & 0xFF) << 9) | ((%2) & 0x1FF))
    dd ((((%1) & 0xFF) << 24) | ((((%4) >> 1) & 0x7F) << 17) | (((%6) & 0xFF) << 9) | ((%5) & 0x1FF))
    dd (%7)
%endmacro

%macro R4_V_DUAL_MAX_NUM_F32 6
    dd (0xCA940000 | (((%3) & 0xFF) << 9) | ((%2) & 0x1FF))
    dd ((((%1) & 0xFF) << 24) | ((((%4) >> 1) & 0x7F) << 17) | (((%6) & 0xFF) << 9) | ((%5) & 0x1FF))
%endmacro

%macro R4_V_DUAL_SUB_F32 6
    dd (0xC94A0000 | (((%3) & 0xFF) << 9) | ((%2) & 0x1FF))
    dd ((((%1) & 0xFF) << 24) | ((((%4) >> 1) & 0x7F) << 17) | (((%6) & 0xFF) << 9) | ((%5) & 0x1FF))
%endmacro

%macro R4_V_CVT_PK_U8_F32 4
    dd (0xD6260000 | ((%1) & 0xFF))
    dd ((((%4) & 0x1FF) << 18) | ((R_IMM(%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

%define LDS_VT_I8       0
%define LDS_V_I8        3072
%define LDS_K_I8        5248
%define LDS_K_SCALE     7424
%define LDS_V_SCALE     7488

%macro QUANT4_I8_PACK 8
    R4_V_MUL_F32_E32     %7, R_VSRC(%2), %6
    R4_V_RNDNE_F32_E32   %7, R_VSRC(%7)
    R4_V_MIN_NUM_F32_E32 %7, 36, %7
    R4_V_MAX_NUM_F32_E32 %7, 37, %7
    R4_V_CVT_I32_F32_E32 %1, R_VSRC(%7)
    R4_V_AND_B32_E32     %1, 25, %1

    R4_V_MUL_F32_E32     %7, R_VSRC(%3), %6
    R4_V_RNDNE_F32_E32   %7, R_VSRC(%7)
    R4_V_MIN_NUM_F32_E32 %7, 36, %7
    R4_V_MAX_NUM_F32_E32 %7, 37, %7
    R4_V_CVT_I32_F32_E32 %8, R_VSRC(%7)
    R4_V_AND_B32_E32     %8, 25, %8
    R4_V_LSHLREV_B32_E32 %8, R_IMM(8), %8
    R4_V_OR_B32_E32      %1, R_VSRC(%1), %8

    R4_V_MUL_F32_E32     %7, R_VSRC(%4), %6
    R4_V_RNDNE_F32_E32   %7, R_VSRC(%7)
    R4_V_MIN_NUM_F32_E32 %7, 36, %7
    R4_V_MAX_NUM_F32_E32 %7, 37, %7
    R4_V_CVT_I32_F32_E32 %8, R_VSRC(%7)
    R4_V_AND_B32_E32     %8, 25, %8
    R4_V_LSHLREV_B32_E32 %8, R_IMM(16), %8
    R4_V_OR_B32_E32      %1, R_VSRC(%1), %8

    R4_V_MUL_F32_E32     %7, R_VSRC(%5), %6
    R4_V_RNDNE_F32_E32   %7, R_VSRC(%7)
    R4_V_MIN_NUM_F32_E32 %7, 36, %7
    R4_V_MAX_NUM_F32_E32 %7, 37, %7
    R4_V_CVT_I32_F32_E32 %8, R_VSRC(%7)
    R4_V_LSHLREV_B32_E32 %8, R_IMM(24), %8
    R4_V_OR_B32_E32      %1, R_VSRC(%1), %8
%endmacro

%macro ONLINE_SOFTMAX_RAW_RESCALE 1
    R4_V_DUAL_MAX_NUM_F32 114, R_VSRC(72), 73, 115, R_VSRC(74), 75
    R4_V_DUAL_MAX_NUM_F32 116, R_VSRC(76), 77, 117, R_VSRC(78), 79
    R4_V_DUAL_MAX_NUM_F32 114, R_VSRC(114), 115, 117, R_VSRC(116), 117
    R4_V_MAX_NUM_F32_E32 114, R_VSRC(114), 117
    R4_DS_BPERMUTE_B32   115, 4, 114
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 114, R_VSRC(114), 115

    R4_V_CMP_LT_F32_E32  R_VSRC(5), 114
    R4_S_MOV_B32         31, S_VCC_LO
    R4_V_MAX_NUM_F32_E32 118, R_VSRC(5), 114
    R4_V_SUB_F32_E32     116, R_VSRC(5), 118
    R4_V_EXP_F32_E32     116, R_VSRC(116)
    R4_V_MOV_B32_E32     5, R_VSRC(118)
    R4_V_MOV_B32_E32     119, R_VSRC(118)

%assign _r 0
%rep 4
    R4_V_DUAL_SUB_F32    (72 + 2*_r), R_VSRC(72 + 2*_r), 118, (73 + 2*_r), R_VSRC(73 + 2*_r), 119
%assign _r (_r + 1)
%endrep
%assign _r 0
%rep 8
    R4_V_EXP_F32_E32     (72 + _r), R_VSRC(72 + _r)
%assign _r (_r + 1)
%endrep

    R4_V_DUAL_ADD_F32    114, R_VSRC(72), 73, 115, R_VSRC(74), 75
    R4_V_DUAL_ADD_F32    120, R_VSRC(76), 77, 121, R_VSRC(78), 79
    R4_V_DUAL_ADD_F32    114, R_VSRC(114), 115, 121, R_VSRC(120), 121
    R4_V_ADD_F32_E32     114, R_VSRC(114), 121
    R4_DS_BPERMUTE_B32   115, 4, 114
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     114, R_VSRC(114), 115
    R4_V_FMAC_F32_E32    114, R_VSRC(6), 116
    R4_V_MOV_B32_E32     6, R_VSRC(114)

    R4_S_CMP_EQ_U32      30, R_IMM(0)
    R4_S_CBRANCH_SCC0    %1
    R4_S_CMP_EQ_U32      31, R_IMM(0)
    R4_S_CBRANCH_SCC1    %1
    R4_V_MOV_B32_E32     117, R_VSRC(116)
%assign _sr 8
%rep 32
    R4_V_DUAL_MUL_F32    _sr, R_VSRC(116), _sr, (_sr + 1), R_VSRC(117), (_sr + 1)
%assign _sr (_sr + 2)
%endrep
%1:
    R4_S_MOV_B32         30, R_IMM(0)
%endmacro

%macro DEQUANT_S_HINT8 1
    R4_DS_LOAD_B128      118, 100, ((%1) + 0)
    R4_DS_LOAD_B128      122, 100, ((%1) + 16)
    R4_V_MOV_B32_E32     114, R_VSRC(96)
    R4_V_MOV_B32_E32     115, R_VSRC(96)
%assign _r 0
%rep 8
    R4_V_CVT_F32_I32_E32 (72 + _r), R_VSRC(72 + _r)
%assign _r (_r + 1)
%endrep
%assign _r 0
%rep 4
    R4_V_DUAL_MUL_F32    (72 + 2*_r), R_VSRC(114), (72 + 2*_r), (73 + 2*_r), R_VSRC(115), (73 + 2*_r)
%assign _r (_r + 1)
%endrep
    R4_S_WAIT_DSCNT      0
%assign _r 0
%rep 4
    R4_V_DUAL_MUL_F32    (72 + 2*_r), R_VSRC(118 + 2*_r), (72 + 2*_r), (73 + 2*_r), R_VSRC(119 + 2*_r), (73 + 2*_r)
%assign _r (_r + 1)
%endrep
%endmacro

%macro PREP_P_HEAD128 1
    R4_DS_LOAD_B128      110, 100, ((%1) + 0)
    R4_DS_LOAD_B128      114, 100, ((%1) + 16)
    R4_S_WAIT_DSCNT      0

%assign _r 0
%rep 4
    R4_V_DUAL_MUL_F32    (110 + 2*_r), R_VSRC(72 + 2*_r), (110 + 2*_r), (111 + 2*_r), R_VSRC(73 + 2*_r), (111 + 2*_r)
%assign _r (_r + 1)
%endrep

    R4_V_DUAL_MAX_NUM_F32 72, R_VSRC(110), 111, 73, R_VSRC(112), 113
    R4_V_DUAL_MAX_NUM_F32 74, R_VSRC(114), 115, 75, R_VSRC(116), 117
    R4_V_DUAL_MAX_NUM_F32 72, R_VSRC(72),  73,  75, R_VSRC(74),  75
    R4_V_MAX_NUM_F32_E32  106, R_VSRC(72), 75

    R4_DS_BPERMUTE_B32   107, 4, 106
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 106, R_VSRC(106), 107

    R4_V_RCP_F32_E32     72, R_VSRC(106)
    R4_V_MUL_F32_E32     72, 33, 72
    R4_V_CMP_LT_F32_E32  R_IMM(0), 106
    R4_V_CNDMASK_B32_E32 72, R_IMM(0), 72
    R4_V_MOV_B32_E32     73, R_VSRC(72)
    R4_V_MUL_F32_LIT     106, 0x3B808081, 106
    R4_V_MOV_B32_E32     107, R_VSRC(106)

    R4_V_DUAL_FMAAK_F32  110, R_VSRC(72), 110, 111, R_VSRC(73), 111, 0x3F000000
    R4_V_DUAL_FMAAK_F32  112, R_VSRC(72), 112, 113, R_VSRC(73), 113, 0x3F000000
    R4_V_DUAL_FMAAK_F32  114, R_VSRC(72), 114, 115, R_VSRC(73), 115, 0x3F000000
    R4_V_DUAL_FMAAK_F32  116, R_VSRC(72), 116, 117, R_VSRC(73), 117, 0x3F000000
    R4_V_CVT_PK_U8_F32   102, R_VSRC(110), 0, R_IMM(0)
    R4_V_CVT_PK_U8_F32   102, R_VSRC(111), 1, R_VSRC(102)
    R4_V_CVT_PK_U8_F32   102, R_VSRC(112), 2, R_VSRC(102)
    R4_V_CVT_PK_U8_F32   102, R_VSRC(113), 3, R_VSRC(102)
    R4_V_CVT_PK_U8_F32   103, R_VSRC(114), 0, R_IMM(0)
    R4_V_CVT_PK_U8_F32   103, R_VSRC(115), 1, R_VSRC(103)
    R4_V_CVT_PK_U8_F32   103, R_VSRC(116), 2, R_VSRC(103)
    R4_V_CVT_PK_U8_F32   103, R_VSRC(117), 3, R_VSRC(103)
%endmacro

%macro WMMA_PV_I8_QUAD 6
    R4_DS_LOAD_B64       110, 3, (((%2) + 0) * (%6))
    R4_DS_LOAD_B64       112, 3, (((%2) + 1) * (%6))
    R4_S_WAIT_DSCNT      1
    R4_V_WMMA_I32_16X16X16_I8_U8 72,  R_VSRC(110), R_VSRC(%3), R_IMM(0)
    R4_S_WAIT_DSCNT      0
    R4_V_WMMA_I32_16X16X16_I8_U8 114, R_VSRC(112), R_VSRC(%3), R_IMM(0)
    R4_DS_LOAD_B64       110, 3, (((%2) + 2) * (%6))
    R4_DS_LOAD_B64       112, 3, (((%2) + 3) * (%6))

%assign _k 0
%rep 8
    R4_V_CVT_F32_I32_E32 (72 + _k), R_VSRC(72 + _k)
%assign _k (_k + 1)
%endrep
%assign _k 0
%rep 4
    R4_V_DUAL_FMAC_F32   (8 + ((%1) + 0)*8 + 2*_k), R_VSRC(%4), (72 + 2*_k), (8 + ((%1) + 0)*8 + 2*_k + 1), R_VSRC(%5), (73 + 2*_k)
%assign _k (_k + 1)
%endrep

    R4_S_WAIT_DSCNT      1
    R4_V_WMMA_I32_16X16X16_I8_U8 72,  R_VSRC(110), R_VSRC(%3), R_IMM(0)

%assign _k 0
%rep 8
    R4_V_CVT_F32_I32_E32 (114 + _k), R_VSRC(114 + _k)
%assign _k (_k + 1)
%endrep
%assign _k 0
%rep 4
    R4_V_DUAL_FMAC_F32   (8 + ((%1) + 1)*8 + 2*_k), R_VSRC(%4), (114 + 2*_k), (8 + ((%1) + 1)*8 + 2*_k + 1), R_VSRC(%5), (115 + 2*_k)
%assign _k (_k + 1)
%endrep

    R4_S_WAIT_DSCNT      0
    R4_V_WMMA_I32_16X16X16_I8_U8 114, R_VSRC(112), R_VSRC(%3), R_IMM(0)

%assign _k 0
%rep 8
    R4_V_CVT_F32_I32_E32 (72 + _k), R_VSRC(72 + _k)
%assign _k (_k + 1)
%endrep
%assign _k 0
%rep 4
    R4_V_DUAL_FMAC_F32   (8 + ((%1) + 2)*8 + 2*_k), R_VSRC(%4), (72 + 2*_k), (8 + ((%1) + 2)*8 + 2*_k + 1), R_VSRC(%5), (73 + 2*_k)
%assign _k (_k + 1)
%endrep

%assign _k 0
%rep 8
    R4_V_CVT_F32_I32_E32 (114 + _k), R_VSRC(114 + _k)
%assign _k (_k + 1)
%endrep
%assign _k 0
%rep 4
    R4_V_DUAL_FMAC_F32   (8 + ((%1) + 3)*8 + 2*_k), R_VSRC(%4), (114 + 2*_k), (8 + ((%1) + 3)*8 + 2*_k + 1), R_VSRC(%5), (115 + 2*_k)
%assign _k (_k + 1)
%endrep
%endmacro

RDNA4_KERNEL_DESC 256, 64, 16384, 128, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9
    R4_S_LOAD_B256       4,  0, 0
    R4_S_LOAD_B128       12, 0, 32
    R4_S_LOAD_B128       56, 0, 48
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32         38, 56
    R4_S_MOV_B32         60, R_IMM(1)
    R4_S_LSHL_B32        60, 60, 57
    R4_S_SUB_CO_U32      61, 60, R_IMM(1)
    R4_S_AND_B32         61, 2, 61
    R4_S_LSHR_B32        2,  2, 57

    R4_S_LSHR_B32        39, 2, R_IMM(1)
    R4_S_LSHL_B32        39, 39, R_IMM(3)
    R4_S_AND_B32         18, 2, R_IMM(1)

    R4_V_LSHRREV_B32_E32 112, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 17, 112
    R4_S_ADD_CO_U32      16, 39, 17

    R4_S_MOV_B32         40, R_IMM(0)
    R4_S_ADD_CO_U32      19, 39, R_IMM(7)
    R4_S_CMP_LT_U32      19, 38
    R4_S_CBRANCH_SCC0    .coop_chk_done

    R4_S_LSHL_B32        19, 39, R_IMM(3)
    R4_S_ADD_CO_U32      32, 12, 19
    R4_S_ADD_CO_CI_U32   33, 13, R_IMM(0)
    R4_S_LOAD_B256       40, 32, 0
    R4_S_LOAD_B256       48, 32, 32
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_EQ_U32      41, 43
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_EQ_U32      41, 45
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_EQ_U32      41, 47
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_EQ_U32      41, 49
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_EQ_U32      41, 51
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_EQ_U32      41, 53
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_EQ_U32      41, 55
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_GE_U32      42, 40
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_GE_U32      44, 42
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_GE_U32      46, 44
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_GE_U32      48, 46
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_GE_U32      50, 48
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_GE_U32      52, 50
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_GE_U32      54, 52
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_SUB_CO_U32      19, 54, 40
    R4_S_CMP_LT_U32      19, R_IMM(16)
    R4_S_CBRANCH_SCC0    .not_coop

    R4_S_MOV_B32         28, 54
    R4_S_MOV_B32         24, 40
    R4_S_MOV_B32         40, R_IMM(1)
    R4_S_BRANCH          .coop_chk_done
.not_coop:
    R4_S_MOV_B32         40, R_IMM(0)
.coop_chk_done:

    R4_S_CMP_LT_U32      16, 38
    R4_S_CBRANCH_SCC1    .row_in_bounds
    R4_S_ENDPGM
.row_in_bounds:

    R4_S_MUL_I32         19, 61, 38
    R4_S_ADD_CO_U32      19, 19, 16
    R4_S_LSHL_B32        32, 19, R_IMM(14)
    R4_S_LSHL_B32        33, 18, R_IMM(13)
    R4_S_ADD_CO_U32      32, 32, 33
    R4_S_ADD_CO_U32      4, 4, 32
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)

    R4_S_LSHL_B32        32, 19, R_IMM(8)
    R4_S_LSHL_B32        33, 18, R_IMM(7)
    R4_S_ADD_CO_U32      32, 32, 33
    R4_S_ADD_CO_U32      58, 58, 32
    R4_S_ADD_CO_CI_U32   59, 59, R_IMM(0)

    R4_S_CMP_EQ_U32      40, R_IMM(0)
    R4_S_CBRANCH_SCC0    .chk_coop_split
    R4_S_CMP_EQ_U32      61, R_IMM(0)
    R4_S_CBRANCH_SCC1    .need_compute
    R4_S_BRANCH          .store_empty_ml

.chk_coop_split:
    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    .wg_ts_zero
    R4_S_MOV_B32_LIT     19, 2048
    R4_S_CMP_GE_U32      24, 19
    R4_S_CBRANCH_SCC0    .wg_ts_zero
    R4_S_MOV_B32_LIT     19, 2047
    R4_S_SUB_CO_U32      24, 24, 19
    R4_S_LSHR_B32        24, 24, R_IMM(4)
    R4_S_LSHL_B32        24, 24, R_IMM(4)
    R4_S_BRANCH          .wg_ts_done
.wg_ts_zero:
    R4_S_MOV_B32         24, R_IMM(0)
.wg_ts_done:

    R4_S_SUB_CO_U32      62, 28, 24
    R4_S_LSHR_B32        62, 62, R_IMM(4)
    R4_S_ADD_CO_U32      62, 62, R_IMM(1)
    R4_S_ADD_CO_U32      63, 62, 60
    R4_S_SUB_CO_U32      63, 63, R_IMM(1)
    R4_S_LSHR_B32        63, 63, 57
    R4_S_MUL_I32         64, 61, 63
    R4_S_CMP_LT_U32      64, 62
    R4_S_CBRANCH_SCC0    .store_empty_ml
    R4_S_ADD_CO_U32      65, 64, 63
    R4_S_CMP_LT_U32      65, 62
    R4_S_CBRANCH_SCC1    .thi_ok
    R4_S_MOV_B32         65, 62
.thi_ok:
    R4_S_LSHL_B32        64, 64, R_IMM(4)
    R4_S_ADD_CO_U32      64, 24, 64
    R4_S_LSHL_B32        65, 65, R_IMM(4)
    R4_S_ADD_CO_U32      65, 24, 65
    R4_S_SUB_CO_U32      65, 65, R_IMM(1)
    R4_S_CMP_LT_U32      65, 28
    R4_S_CBRANCH_SCC0    .tend_ok
    R4_S_MOV_B32         28, 65
.tend_ok:
    R4_S_MOV_B32         24, 64

.need_compute:
    R4_S_LSHL_B32        19, 16, R_IMM(3)
    R4_S_ADD_CO_U32      12, 12, 19
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)
    R4_S_LOAD_B64        20, 12, 0
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32_LIT     19, 34816
    R4_S_MUL_I32         19, 16, 19
    R4_S_LSHL_B32        32, 18, R_IMM(13)
    R4_S_ADD_CO_U32      19, 19, 32
    R4_S_ADD_CO_U32      6, 6, 19
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)

    R4_S_MUL_I32         19, 21, 15
    R4_S_MUL_HI_U32      32, 21, 15
    R4_S_ADD_CO_U32      8, 8, 19
    R4_S_ADD_CO_CI_U32   9, 9, 32
    R4_S_ADD_CO_U32      10, 10, 19
    R4_S_ADD_CO_CI_U32   11, 11, 32

    R4_COLL_S_MUL_HI_U32_LIT 19, 15, 0x00FC0FC1
    R4_S_LSHL_B32        19, 19, R_IMM(8)

    R4_S_LSHL_B32        32, 18, R_IMM(1)
    R4_S_ADD_CO_U32      19, 19, 32
    R4_S_ADD_CO_U32      12, 8, 19
    R4_S_ADD_CO_CI_U32   13, 9, R_IMM(0)
    R4_S_ADD_CO_U32      42, 10, 19
    R4_S_ADD_CO_CI_U32   43, 11, R_IMM(0)

    R4_S_LSHL_B32        32, 18, R_IMM(7)
    R4_S_ADD_CO_U32      8, 8, 32
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 32
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

    R4_V_AND_B32_E32     112, R_IMM(31), 0
    R4_V_AND_B32_E32     1, R_IMM(15), 112
    R4_V_LSHRREV_B32_E32 74, R_IMM(4), 112
    R4_V_XOR_B32_E32     4, R_IMM(16), 112
    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 4

    R4_S_MOV_B32_LIT     25, 0xFF
    R4_S_MOV_B32_LIT     33, 0x437F0000
    R4_S_MOV_B32_LIT     34, 0x7FFFFFFF
    R4_S_MOV_B32_LIT     36, 0x42FE0000
    R4_S_MOV_B32_LIT     37, 0xC2FE0000
    R4_S_MOV_B32_LIT     44, 0x05010400
    R4_S_MOV_B32_LIT     45, 0x05040100
    R4_S_MOV_B32_LIT     46, 0x07060302

    ; Quantize rotated Q' [16, 128] ONCE per 128-dim head (zero q_sum)
    R4_V_LSHLREV_B32_E32 72, R_IMM(9), 1
    R4_V_LSHLREV_B32_E32 75, R_IMM(5), 74
    R4_V_ADD_NC_U32_E32  72, R_VSRC(72), 75

    R4_V_MOV_B32_E32     104, R_IMM(0)
%assign _ldb 0
%rep 8
    R4_GLOBAL_LOAD_B128  108, 72, 6, (_ldb * 64 + 0)
    R4_GLOBAL_LOAD_B128  112, 72, 6, (_ldb * 64 + 16)
    R4_S_WAIT_LOADCNT    0
%assign _j 0
%rep 8
    R4_V_AND_B32_E32     106, 34, (108 + _j)
    R4_V_MAX_NUM_F32_E32 104, R_VSRC(104), 106
%assign _j (_j + 1)
%endrep
%assign _ldb (_ldb + 1)
%endrep
    R4_DS_BPERMUTE_B32   106, 4, 104
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 104, R_VSRC(104), 106

    R4_V_MUL_F32_LIT     96, 0x3A839B24, 104
    R4_V_RCP_F32_E32     106, R_VSRC(104)
    R4_V_MUL_F32_E32     106, 36, 106
    R4_V_CMP_LT_F32_E32  R_IMM(0), 104
    R4_V_CNDMASK_B32_E32 106, R_IMM(0), 106

%assign _ldb 0
%rep 8
    R4_GLOBAL_LOAD_B128  108, 72, 6, (_ldb * 64 + 0)
    R4_GLOBAL_LOAD_B128  112, 72, 6, (_ldb * 64 + 16)
    R4_S_WAIT_LOADCNT    0
    QUANT4_I8_PACK       (80 + _ldb * 2 + 0), 108, 109, 110, 111, 106, 104, 105
    QUANT4_I8_PACK       (80 + _ldb * 2 + 1), 112, 113, 114, 115, 106, 104, 105
%assign _ldb (_ldb + 1)
%endrep

    R4_S_MOV_B32         26, R_IMM(0)
    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    .own_ts_done
    R4_S_MOV_B32_LIT     19, 2048
    R4_S_CMP_GE_U32      20, 19
    R4_S_CBRANCH_SCC0    .own_ts_done
    R4_S_MOV_B32_LIT     19, 2047
    R4_S_SUB_CO_U32      26, 20, 19
.own_ts_done:

%assign _r 8
%rep 64
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep
    R4_V_MOV_B32_LIT     5, 0xF1000000
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_S_MOV_B32_LIT     27, 4095
    R4_S_MOV_B32_LIT     29, 0xF1000000
    R4_S_MOV_B32         30, R_IMM(1)

    R4_S_CMP_EQ_U32      40, R_IMM(0)
    R4_S_CBRANCH_SCC1    .fallback_path

    ; =========================================================================
    ; FAST 8-WAVE COOPERATIVE HINT8 INT8-WMMA PATH
    ; =========================================================================
    R4_V_AND_B32_E32     112, R_IMM(16), 0
    R4_V_LSHRREV_B32_E32 112, R_IMM(4), 112
    R4_V_LSHLREV_B32_E32 100, R_IMM(5), 112

    R4_S_MOV_B32_LIT     19, 136
    R4_V_MUL_LO_U32      2, 19, R_VSRC(1)
    R4_V_LSHLREV_B32_E32 113, R_IMM(3), 112
    R4_V_ADD_NC_U32_E32  2, R_VSRC(2), 113
    R4_V_MOV_B32_LIT     114, LDS_K_I8
    R4_V_ADD_NC_U32_E32  2, R_VSRC(2), 114

    R4_V_MUL_LO_U32      3, R_IMM(24), R_VSRC(1)
    R4_V_ADD_NC_U32_E32  3, R_VSRC(3), 113

    R4_V_LSHRREV_B32_E32 113, R_IMM(4), 0
    R4_V_AND_B32_E32     114, R_IMM(15), 0
    R4_V_MUL_LO_U32      7, 19, R_VSRC(113)
    R4_V_LSHLREV_B32_E32 115, R_IMM(3), 114
    R4_V_ADD_NC_U32_E32  7, R_VSRC(7), 115
    R4_V_MOV_B32_LIT     115, LDS_V_I8
    R4_V_ADD_NC_U32_E32  101, R_VSRC(7), 115
    R4_V_MOV_B32_LIT     115, LDS_K_I8
    R4_V_ADD_NC_U32_E32  7, R_VSRC(7), 115

.coop_loop:
    R4_V_LSHRREV_B32_E32 118, R_IMM(4), 0
    R4_V_ADD_NC_U32_E32  118, 24, 118
    R4_V_CMP_GE_U32_E32  28, 118
    R4_S_MOV_B32         31, S_VCC_LO

    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    .coop_nowrap
    R4_V_AND_B32_E32     118, 27, 118
.coop_nowrap:
    R4_V_LSHLREV_B32_E32 119, R_IMM(8), 118
    R4_V_AND_B32_E32     120, R_IMM(15), 0
    R4_V_LSHLREV_B32_E32 120, R_IMM(3), 120
    R4_V_ADD_NC_U32_E32  119, R_VSRC(119), 120

    R4_S_ADD_CO_U32      19, 24, R_IMM(15)
    R4_S_CMP_GE_U32      28, 19
    R4_S_CBRANCH_SCC0    .coop_load_part

    R4_GLOBAL_LOAD_B64   114, 119, 8,  0
    R4_S_CMP_EQ_U32      17, R_IMM(0)
    R4_S_CBRANCH_SCC0    .coop_full_v_other
    R4_V_ADD_NC_U32_E32  118, 24, 0
    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    .coop_fsc_nowrap
    R4_V_AND_B32_E32     118, 27, 118
.coop_fsc_nowrap:
    R4_V_LSHLREV_B32_E32 118, R_IMM(2), 118
    R4_V_CMP_GT_U32_E32  R_IMM(16), 0
    R4_S_AND_SAVEEXEC_B32 32, S_VCC_LO
    R4_GLOBAL_LOAD_U16   116, 118, 12, 0
    R4_S_MOV_B32         S_EXEC_LO, 32
    R4_GLOBAL_LOAD_B64   110, 119, 10, 0
    R4_S_AND_SAVEEXEC_B32 32, S_VCC_LO
    R4_GLOBAL_LOAD_U16   112, 118, 42, 0
    R4_S_MOV_B32         S_EXEC_LO, 32
    R4_S_WAIT_LOADCNT    2
    R4_S_BRANCH          .coop_w0_store_k
.coop_full_v_other:
    R4_GLOBAL_LOAD_B64   110, 119, 10, 0
    R4_S_BRANCH          .coop_wait_k_other

.coop_load_part:
    R4_V_MOV_B32_E32     114, R_IMM(0)
    R4_V_MOV_B32_E32     115, R_IMM(0)
    R4_V_MOV_B32_E32     110, R_IMM(0)
    R4_V_MOV_B32_E32     111, R_IMM(0)
    R4_S_AND_SAVEEXEC_B32 32, 31
    R4_GLOBAL_LOAD_B64   114, 119, 8,  0
    R4_GLOBAL_LOAD_B64   110, 119, 10, 0
    R4_S_MOV_B32         S_EXEC_LO, 32

    R4_S_CMP_EQ_U32      17, R_IMM(0)
    R4_S_CBRANCH_SCC0    .coop_wait_k_other

    R4_V_MOV_B32_E32     116, R_IMM(0)
    R4_V_MOV_B32_E32     112, R_IMM(0)
    R4_V_ADD_NC_U32_E32  118, 24, 0
    R4_V_CMP_GT_U32_E32  R_IMM(16), 0
    R4_S_MOV_B32         31, S_VCC_LO
    R4_V_CMP_GE_U32_E32  28, 118
    R4_S_AND_B32         31, S_VCC_LO, 31
    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    .coop_sc_nowrap
    R4_V_AND_B32_E32     118, 27, 118
.coop_sc_nowrap:
    R4_V_LSHLREV_B32_E32 118, R_IMM(2), 118
    R4_S_AND_SAVEEXEC_B32 32, 31
    R4_GLOBAL_LOAD_U16   116, 118, 12, 0
    R4_GLOBAL_LOAD_U16   112, 118, 42, 0
    R4_S_MOV_B32         S_EXEC_LO, 32
    R4_S_WAIT_LOADCNT    1
.coop_w0_store_k:
    R4_DS_STORE_B64      7, 114, 0

    R4_V_CMP_GT_U32_E32  R_IMM(16), 0
    R4_S_AND_SAVEEXEC_B32 32, S_VCC_LO
    R4_V_LSHLREV_B32_E32 118, R_IMM(2), 0
    R4_V_CVT_F32_F16_E32 119, R_VSRC(116)
    R4_DS_STORE_B32      118, 119, LDS_K_SCALE
    R4_S_MOV_B32         S_EXEC_LO, 32
    R4_S_BRANCH          .coop_k_bar

.coop_wait_k_other:
    R4_S_WAIT_LOADCNT    1
    R4_DS_STORE_B64      7, 114, 0

.coop_k_bar:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_S_CMP_GE_U32      20, 24
    R4_S_CBRANCH_SCC0    .coop_v_store
    R4_S_ADD_CO_U32      19, 24, R_IMM(15)
    R4_S_CMP_GE_U32      19, 26
    R4_S_CBRANCH_SCC0    .coop_v_store

    R4_DS_LOAD_B64       114, 2, 0
    R4_DS_LOAD_B64       116, 2, 16
    R4_S_WAIT_DSCNT      1
    R4_V_WMMA_I32_16X16X16_I8_I8 72, R_VSRC(114), R_VSRC(80), R_IMM(0)
    R4_DS_LOAD_B64       114, 2, 32
    R4_S_WAIT_DSCNT      1
    R4_V_WMMA_I32_16X16X16_I8_I8 72, R_VSRC(116), R_VSRC(82), R_VSRC(72)
    R4_DS_LOAD_B64       116, 2, 48
    R4_S_WAIT_DSCNT      1
    R4_V_WMMA_I32_16X16X16_I8_I8 72, R_VSRC(114), R_VSRC(84), R_VSRC(72)
    R4_DS_LOAD_B64       114, 2, 64
    R4_S_WAIT_DSCNT      1
    R4_V_WMMA_I32_16X16X16_I8_I8 72, R_VSRC(116), R_VSRC(86), R_VSRC(72)
    R4_DS_LOAD_B64       116, 2, 80
    R4_S_WAIT_DSCNT      1
    R4_V_WMMA_I32_16X16X16_I8_I8 72, R_VSRC(114), R_VSRC(88), R_VSRC(72)
    R4_DS_LOAD_B64       114, 2, 96
    R4_S_WAIT_DSCNT      1
    R4_V_WMMA_I32_16X16X16_I8_I8 72, R_VSRC(116), R_VSRC(90), R_VSRC(72)
    R4_DS_LOAD_B64       116, 2, 112
    R4_S_WAIT_DSCNT      1
    R4_V_WMMA_I32_16X16X16_I8_I8 72, R_VSRC(114), R_VSRC(92), R_VSRC(72)
    R4_S_WAIT_DSCNT      0
    R4_V_WMMA_I32_16X16X16_I8_I8 72, R_VSRC(116), R_VSRC(94), R_VSRC(72)

    DEQUANT_S_HINT8      LDS_K_SCALE

    R4_S_CMP_GE_U32      24, 26
    R4_S_CBRANCH_SCC0    .coop_mask
    R4_S_ADD_CO_U32      19, 24, R_IMM(15)
    R4_S_CMP_GE_U32      20, 19
    R4_S_CBRANCH_SCC1    .coop_softmax

.coop_mask:
    R4_V_AND_B32_E32     118, R_IMM(16), 0
    R4_V_LSHRREV_B32_E32 118, R_IMM(1), 118
    R4_V_ADD_NC_U32_E32  118, 24, 118
    R4_V_MOV_B32_E32     117, 29
%assign _r 0
%rep 8
    R4_V_CMP_LE_U32_E32  26, 118
    R4_S_MOV_B32         31, S_VCC_LO
    R4_V_CMP_GE_U32_E32  20, 118
    R4_S_AND_B32         S_VCC_LO, S_VCC_LO, 31
    R4_V_CNDMASK_B32_E32 (72 + _r), R_VSRC(117), (72 + _r)
%if _r < 7
    R4_V_ADD_NC_U32_E32  118, R_IMM(1), 118
%endif
%assign _r (_r + 1)
%endrep

.coop_softmax:
    ONLINE_SOFTMAX_RAW_RESCALE .coop_skip_resc

.coop_v_store:
    R4_S_WAIT_LOADCNT    0
    R4_DS_STORE_B64      101, 110, 0

    R4_S_CMP_EQ_U32      17, R_IMM(0)
    R4_S_CBRANCH_SCC0    .coop_v_bar
    R4_V_CMP_GT_U32_E32  R_IMM(16), 0
    R4_S_AND_SAVEEXEC_B32 32, S_VCC_LO
    R4_V_LSHLREV_B32_E32 118, R_IMM(2), 0
    R4_V_CVT_F32_F16_E32 119, R_VSRC(112)
    R4_DS_STORE_B32      118, 119, LDS_V_SCALE
    R4_S_MOV_B32         S_EXEC_LO, 32

.coop_v_bar:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_LSHRREV_B32_E32 110, R_IMM(2), 0
    R4_V_AND_B32_E32     111, R_IMM(3), 0
    R4_S_MOV_B32_LIT     19, 544
    R4_V_MUL_LO_U32      120, 19, R_VSRC(111)
    R4_V_LSHLREV_B32_E32 121, R_IMM(1), 110
    R4_V_ADD_NC_U32_E32  120, R_VSRC(120), 121
    R4_V_MOV_B32_LIT     121, LDS_V_I8
    R4_V_ADD_NC_U32_E32  120, R_VSRC(120), 121

    R4_V_MUL_LO_U32      121, R_IMM(48), R_VSRC(110)
    R4_V_LSHLREV_B32_E32 122, R_IMM(2), 111
    R4_V_ADD_NC_U32_E32  121, R_VSRC(121), 122

    R4_DS_LOAD_U16       112, 120, 0
    R4_DS_LOAD_U16       113, 120, 136
    R4_DS_LOAD_U16       114, 120, 272
    R4_DS_LOAD_U16       115, 120, 408
    R4_S_WAIT_DSCNT      0

    R4_V_PERM_B32        116, R_VSRC(113), R_VSRC(112), 44
    R4_V_PERM_B32        117, R_VSRC(115), R_VSRC(114), 44
    R4_V_PERM_B32        118, R_VSRC(117), R_VSRC(116), 45
    R4_V_PERM_B32        119, R_VSRC(117), R_VSRC(116), 46
    R4_DS_STORE_B32      121, 118, 0
    R4_DS_STORE_B32      121, 119, 24

    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_S_CMP_GE_U32      20, 24
    R4_S_CBRANCH_SCC0    .coop_next_blk
    R4_S_ADD_CO_U32      19, 24, R_IMM(15)
    R4_S_CMP_GE_U32      19, 26
    R4_S_CBRANCH_SCC0    .coop_next_blk

    PREP_P_HEAD128       LDS_V_SCALE

    WMMA_PV_I8_QUAD      0, 0, 102, 106, 107, 384
    WMMA_PV_I8_QUAD      4, 4, 102, 106, 107, 384

.coop_next_blk:
    R4_S_ADD_CO_U32      24, 24, R_IMM(16)
    R4_S_CMP_GE_U32      28, 24
    R4_S_CBRANCH_SCC1    .coop_loop

    R4_S_BARRIER
    R4_S_BRANCH          .split_epilogue

    ; =========================================================================
    ; BARRIER-FREE FALLBACK PATH
    ; =========================================================================
.fallback_path:
    R4_S_LSHR_B32        24, 26, R_IMM(4)
    R4_S_LSHL_B32        24, 24, R_IMM(4)
    R4_S_LSHL_B32        32, 17, R_IMM(11)
    R4_V_AND_B32_E32     112, R_IMM(16), 0
    R4_V_LSHRREV_B32_E32 112, R_IMM(4), 112
    R4_V_LSHLREV_B32_E32 7, R_IMM(3), 112

    R4_V_LSHLREV_B32_E32 100, R_IMM(5), 112
    R4_V_MOV_B32_LIT     113, 1536
    R4_V_ADD_NC_U32_E32  100, R_VSRC(100), 113
    R4_V_ADD_NC_U32_E32  100, 32, 100

    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 1
    R4_V_ADD_NC_U32_E32  3, R_VSRC(3), 7
    R4_V_ADD_NC_U32_E32  3, 32, 3

.fb_loop:
    R4_V_ADD_NC_U32_E32  2, 24, 1
    R4_V_CMP_LE_U32_E32  26, 2
    R4_S_MOV_B32         31, S_VCC_LO
    R4_V_CMP_GE_U32_E32  20, 2
    R4_S_AND_B32         28, S_VCC_LO, 31
    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    .fb_nowrap
    R4_V_AND_B32_E32     2, 27, 2
.fb_nowrap:
    R4_V_LSHLREV_B32_E32 101, R_IMM(2), 2
    R4_V_LSHLREV_B32_E32 2, R_IMM(8), 2
    R4_V_ADD_NC_U32_E32  2, R_VSRC(2), 7

    R4_V_MOV_B32_E32     110, R_IMM(0)
    R4_V_MOV_B32_E32     112, R_IMM(0)
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 7
    R4_S_AND_B32         31, S_VCC_LO, 28
    R4_S_AND_SAVEEXEC_B32 19, 31
    R4_GLOBAL_LOAD_U16   110, 101, 12, 0
    R4_GLOBAL_LOAD_U16   112, 101, 42, 0
    R4_S_MOV_B32         S_EXEC_LO, 19
    R4_S_WAIT_LOADCNT    0

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 7
    R4_S_AND_SAVEEXEC_B32 19, S_VCC_LO
    R4_V_LSHLREV_B32_E32 118, R_IMM(2), 1
    R4_V_ADD_NC_U32_E32  118, 32, 118
    R4_V_CVT_F32_F16_E32 114, R_VSRC(110)
    R4_V_CVT_F32_F16_E32 115, R_VSRC(112)
    R4_DS_STORE_B32      118, 114, 1536
    R4_DS_STORE_B32      118, 115, 1600
    R4_S_MOV_B32         S_EXEC_LO, 19

%macro FB_K_LOAD_WMMA 2
    R4_V_MOV_B32_E32     114, R_IMM(0)
    R4_V_MOV_B32_E32     115, R_IMM(0)
    R4_S_AND_SAVEEXEC_B32 19, 28
    R4_GLOBAL_LOAD_B64   114, 2, 8, ((%1) * 16)
    R4_S_MOV_B32         S_EXEC_LO, 19
    R4_S_WAIT_LOADCNT    0
    R4_V_WMMA_I32_16X16X16_I8_I8 72, R_VSRC(114), R_VSRC(80 + (%1) * 2), %2
%endmacro

    FB_K_LOAD_WMMA       0, R_IMM(0)
    FB_K_LOAD_WMMA       1, R_VSRC(72)
    FB_K_LOAD_WMMA       2, R_VSRC(72)
    FB_K_LOAD_WMMA       3, R_VSRC(72)
    FB_K_LOAD_WMMA       4, R_VSRC(72)
    FB_K_LOAD_WMMA       5, R_VSRC(72)
    FB_K_LOAD_WMMA       6, R_VSRC(72)
    FB_K_LOAD_WMMA       7, R_VSRC(72)

    DEQUANT_S_HINT8      0

    R4_S_CMP_GE_U32      24, 26
    R4_S_CBRANCH_SCC0    .fb_mask
    R4_S_ADD_CO_U32      19, 24, R_IMM(15)
    R4_S_CMP_GE_U32      20, 19
    R4_S_CBRANCH_SCC1    .fb_softmax
.fb_mask:
    R4_V_ADD_NC_U32_E32  118, 24, 7
    R4_V_MOV_B32_E32     117, 29
%assign _r 0
%rep 8
    R4_V_CMP_LE_U32_E32  26, 118
    R4_S_MOV_B32         31, S_VCC_LO
    R4_V_CMP_GE_U32_E32  20, 118
    R4_S_AND_B32         S_VCC_LO, S_VCC_LO, 31
    R4_V_CNDMASK_B32_E32 (72 + _r), R_VSRC(117), (72 + _r)
%if _r < 7
    R4_V_ADD_NC_U32_E32  118, R_IMM(1), 118
%endif
%assign _r (_r + 1)
%endrep

.fb_softmax:
    ONLINE_SOFTMAX_RAW_RESCALE .fb_skip_resc

    PREP_P_HEAD128       64

    R4_V_MOV_B32_E32     124, R_VSRC(2)
    R4_S_MOV_B32         41, R_IMM(0)
.fb_vpass:
    R4_V_LSHLREV_B32_E32 125, R_IMM(4), 7
    R4_V_ADD_NC_U32_E32  125, R_VSRC(125), 1
    R4_V_ADD_NC_U32_E32  125, 32, 125
    R4_S_MOV_B32         19, R_IMM(0)
.fb_vtr_lp:
    R4_V_MOV_B32_E32     112, R_IMM(0)
    R4_V_MOV_B32_E32     113, R_IMM(0)
    R4_S_AND_SAVEEXEC_B32 31, 28
    R4_GLOBAL_LOAD_B64   112, 124, 10, 0
    R4_S_MOV_B32         S_EXEC_LO, 31
    R4_S_WAIT_LOADCNT    0

    R4_DS_STORE_B8       125, 112, 0
    R4_V_LSHRREV_B32_E32 114, R_IMM(8), 112
    R4_DS_STORE_B8       125, 114, 16
    R4_V_LSHRREV_B32_E32 114, R_IMM(16), 112
    R4_DS_STORE_B8       125, 114, 32
    R4_V_LSHRREV_B32_E32 114, R_IMM(24), 112
    R4_DS_STORE_B8       125, 114, 48
    R4_DS_STORE_B8       125, 113, 64
    R4_V_LSHRREV_B32_E32 114, R_IMM(8), 113
    R4_DS_STORE_B8       125, 114, 80
    R4_V_LSHRREV_B32_E32 114, R_IMM(16), 113
    R4_DS_STORE_B8       125, 114, 96
    R4_V_LSHRREV_B32_E32 114, R_IMM(24), 113
    R4_DS_STORE_B8       125, 114, 112

    R4_V_ADD_NC_U32_E32  124, R_IMM(16), 124
    R4_V_MOV_B32_LIT     114, 256
    R4_V_ADD_NC_U32_E32  125, R_VSRC(125), 114
    R4_S_ADD_CO_U32      19, 19, R_IMM(1)
    R4_S_CMP_LT_U32      19, R_IMM(4)
    R4_S_CBRANCH_SCC1    .fb_vtr_lp
    R4_S_WAIT_DSCNT      0

    R4_S_CMP_EQ_U32      41, R_IMM(0)
    R4_S_CBRANCH_SCC0    .fb_vwmma_hi
    WMMA_PV_I8_QUAD      0, 0, 102, 106, 107, 256
    R4_S_MOV_B32         41, R_IMM(1)
    R4_S_BRANCH          .fb_vpass
.fb_vwmma_hi:
    WMMA_PV_I8_QUAD      4, 0, 102, 106, 107, 256

    R4_S_ADD_CO_U32      24, 24, R_IMM(16)
    R4_S_CMP_GE_U32      20, 24
    R4_S_CBRANCH_SCC1    .fb_loop

    ; =========================================================================
    ; SPLIT-KV EPILOGUE: store (m_raw, l) + unnormalized O' to O_part
    ; =========================================================================
.split_epilogue:
    R4_V_MUL_F32_LIT     114, 0x40FAEEC8, 5
    R4_V_CMP_LT_F32_E32  R_IMM(0), 6
    R4_V_CNDMASK_B32_E32 5, R_VSRC(5), 114
    R4_V_AND_B32_E32     112, R_IMM(31), 0
    R4_V_LSHLREV_B32_E32 113, R_IMM(3), 112
    R4_V_CMP_GT_U32_E32  R_IMM(16), 112
    R4_S_AND_SAVEEXEC_B32 32, S_VCC_LO
    R4_GLOBAL_STORE_B32  113, 5, 58, 0
    R4_GLOBAL_STORE_B32  113, 6, 58, 4
    R4_S_MOV_B32         S_EXEC_LO, 32

    R4_S_CMP_EQ_U32      30, R_IMM(0)
    R4_S_CBRANCH_SCC1    .store_o_part
    R4_S_ENDPGM

.store_empty_ml:
    R4_V_AND_B32_E32     112, R_IMM(31), 0
    R4_V_LSHLREV_B32_E32 113, R_IMM(3), 112
    R4_V_MOV_B32_LIT     5, 0xF1000000
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_V_CMP_GT_U32_E32  R_IMM(16), 112
    R4_S_AND_SAVEEXEC_B32 32, S_VCC_LO
    R4_GLOBAL_STORE_B32  113, 5, 58, 0
    R4_GLOBAL_STORE_B32  113, 6, 58, 4
    R4_S_MOV_B32         S_EXEC_LO, 32
    R4_S_ENDPGM

.store_o_part:
    R4_S_LSHL_B32        28, 17, R_IMM(11)
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 112
    R4_V_LSHRREV_B32_E32 113, R_IMM(4), 112
    R4_V_LSHLREV_B32_E32 118, R_IMM(7), 1
    R4_V_LSHLREV_B32_E32 119, R_IMM(5), 113
    R4_V_ADD_NC_U32_E32  118, R_VSRC(118), 119
    R4_V_ADD_NC_U32_E32  118, 28, 118

    R4_S_MOV_B32_LIT     29, 128
    R4_S_MOV_B32_LIT     30, 512

%macro STORE_O_CHUNK 1
    %assign _ob0 (8 + (%1) * 16)
    %assign _ob1 (_ob0 + 8)
    R4_DS_STORE_B128     118, (_ob0 + 0), 0
    R4_DS_STORE_B128     118, (_ob0 + 4), 16
    R4_DS_STORE_B128     118, (_ob1 + 0), 64
    R4_DS_STORE_B128     118, (_ob1 + 4), 80
    R4_S_WAIT_DSCNT      0

    R4_V_ADD_NC_U32_E32  7, 28, 2
    R4_S_MOV_B32         24, 4
    R4_S_MOV_B32         25, 5
    R4_S_MOV_B32         26, R_IMM(0)
%%och_lp:
    R4_DS_LOAD_B32       114, 7, 0
    R4_S_WAIT_DSCNT      0
    R4_GLOBAL_STORE_B32  2, 114, 24, ((%1) * 128)
    R4_V_ADD_NC_U32_E32  7, 29, 7
    R4_S_ADD_CO_U32      24, 24, 30
    R4_S_ADD_CO_CI_U32   25, 25, R_IMM(0)
    R4_S_ADD_CO_U32      26, 26, R_IMM(1)
    R4_S_CMP_LT_U32      26, R_IMM(16)
    R4_S_CBRANCH_SCC1    %%och_lp
%endmacro

    STORE_O_CHUNK        0
    STORE_O_CHUNK        1
    STORE_O_CHUNK        2
    STORE_O_CHUNK        3

    R4_S_ENDPGM
