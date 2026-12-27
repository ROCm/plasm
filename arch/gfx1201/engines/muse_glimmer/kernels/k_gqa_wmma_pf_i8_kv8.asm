; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/muse_glimmer/kernels/k_gqa_wmma_pf_i8_kv8.asm
; Pure-NASM RDNA4 (gfx1201) 8-Wave Cooperative INT8-WMMA Flash-GQA Prefill SDPA
; for HINT8 H_128 KV8 (layout: see k_qk_norm_rope_kv_kv8.asm).
; (32 Q / 2 KV = 16 Q heads per KV head, HD=128)
; + SWA-2048 Ring / Global Full Causal + Pure Inverse H_128 + Sigmoid Gate + inline Q8_1
;
; Kernarg (56B):
;   +0x00: u64 out_q8       (Q8_1[B, 128], stride 5120 B)
;   +0x08: u64 qkvg         (float[B, 8704], Q' at +0, Gate at +18432, stride 34816 B)
;   +0x10: u64 K_cache      (kv8[MAX_SLOTS, slot_bytes])
;   +0x18: u64 V_cache      (kv8[MAX_SLOTS, slot_bytes])
;   +0x20: u64 row_meta     ({u32 pos, u32 slot}[B])
;   +0x28: u32 is_swa
;   +0x2C: u32 slot_bytes   (n_pos * 260)
;   +0x30: u32 B
;   +0x34: u32 pad
; Launch: block_x = 256, grid_x = ((B + 7) >> 3) * 2 * 256, lds_bytes = 16384
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "q8_1_inline.inc"

%macro R4_S_MUL_HI_U32 3
    dd (0x96800000 | (((%1) & 0x7F) << 16) | (((%3) & 0xFF) << 8) | ((%2) & 0xFF))
%endmacro

; VOP3P WMMA: signed i8 (A) x signed i8 (B) -> i32 (neg_lo:[1,1,0])
%macro R4_V_WMMA_I32_16X16X16_I8_I8 4
    dd (0xCC444000 | ((%1) & 0xFF))
    dd (0x78000000 | (((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; VOP3P WMMA: signed i8 (A) x unsigned u8 (B) -> i32 (neg_lo:[1,0,0])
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

; Cooperative LDS map (7,552 B total; 1 scale per 128-dim head, zero bias):
%define LDS_VT_I8       0               ; 128 * 24 = 3,072 B (0..3071)
%define LDS_V_I8        3072            ; 16 * 136 = 2,176 B (3072..5247)
%define LDS_K_I8        5248            ; 16 * 136 = 2,176 B (5248..7423)
%define LDS_K_SCALE     7424            ; 64 B (16 f32)
%define LDS_V_SCALE     7488            ; 64 B (16 f32)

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

; Online softmax in log2 domain + rescale O[0..63] *= alpha.
; Preserves v[110:112] (in-flight V_i8 & V_sc in coop path). Clobbers v[114:125].
%macro ONLINE_SOFTMAX_RESCALE 1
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

; Single-group symmetric S dequantization: S_log2 = cvt(S_i32) * q_scale * scale_k[t]
; Preserves v[110:112] (in-flight V_i8 & V_sc).
%macro DEQUANT_S_HINT8 1                ; off_k_scale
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

; Single-group P preparation (zero bias, 1 V scale per 128-dim head):
;   Produces P_u8 in v[102:103], p_scale in v106/v107 (even/odd).
; Consumes P[0..7] in v[72:79]. Preserves v2, v3, v100, v101.
%macro PREP_P_HEAD128 1                 ; off_v_scale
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
    R4_V_MAX_NUM_F32_E32 106, R_VSRC(106), 107      ; p_max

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

%macro WMMA_PV_I8_QUAD 6                ; o_db0, lds_db0, v_pu8, v_ps_e, v_ps_o, db_stride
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

%macro WAVE32_FWHT128_STRIDE32 4
    R4_V_XOR_B32_E32     106, R_VSRC(96), %1
    R4_V_ADD_F32_DPP     %1, %1, 106, 0x00B1
    R4_V_XOR_B32_E32     106, R_VSRC(96), %2
    R4_V_ADD_F32_DPP     %2, %2, 106, 0x00B1
    R4_V_XOR_B32_E32     106, R_VSRC(96), %3
    R4_V_ADD_F32_DPP     %3, %3, 106, 0x00B1
    R4_V_XOR_B32_E32     106, R_VSRC(96), %4
    R4_V_ADD_F32_DPP     %4, %4, 106, 0x00B1

    R4_V_XOR_B32_E32     106, R_VSRC(97), %1
    R4_V_ADD_F32_DPP     %1, %1, 106, 0x004E
    R4_V_XOR_B32_E32     106, R_VSRC(97), %2
    R4_V_ADD_F32_DPP     %2, %2, 106, 0x004E
    R4_V_XOR_B32_E32     106, R_VSRC(97), %3
    R4_V_ADD_F32_DPP     %3, %3, 106, 0x004E
    R4_V_XOR_B32_E32     106, R_VSRC(97), %4
    R4_V_ADD_F32_DPP     %4, %4, 106, 0x004E

    R4_V_XOR_B32_E32     106, R_VSRC(98), %1
    R4_V_ADD_F32_DPP     %1, %1, 106, 0x0164
    R4_V_XOR_B32_E32     106, R_VSRC(98), %2
    R4_V_ADD_F32_DPP     %2, %2, 106, 0x0164
    R4_V_XOR_B32_E32     106, R_VSRC(98), %3
    R4_V_ADD_F32_DPP     %3, %3, 106, 0x0164
    R4_V_XOR_B32_E32     106, R_VSRC(98), %4
    R4_V_ADD_F32_DPP     %4, %4, 106, 0x0164

    R4_V_XOR_B32_E32     106, R_VSRC(99), %1
    R4_V_ADD_F32_DPP     %1, %1, 106, 0x0168
    R4_V_XOR_B32_E32     106, R_VSRC(99), %2
    R4_V_ADD_F32_DPP     %2, %2, 106, 0x0168
    R4_V_XOR_B32_E32     106, R_VSRC(99), %3
    R4_V_ADD_F32_DPP     %3, %3, 106, 0x0168
    R4_V_XOR_B32_E32     106, R_VSRC(99), %4
    R4_V_ADD_F32_DPP     %4, %4, 106, 0x0168

    R4_DS_BPERMUTE_B32   106, 4, %1
    R4_DS_BPERMUTE_B32   107, 4, %2
    R4_DS_BPERMUTE_B32   108, 4, %3
    R4_DS_BPERMUTE_B32   109, 4, %4
    R4_S_WAIT_DSCNT      0
    R4_V_XOR_B32_E32     110, R_VSRC(100), %1
    R4_V_ADD_F32_E32     %1, R_VSRC(106), 110
    R4_V_XOR_B32_E32     110, R_VSRC(100), %2
    R4_V_ADD_F32_E32     %2, R_VSRC(107), 110
    R4_V_XOR_B32_E32     110, R_VSRC(100), %3
    R4_V_ADD_F32_E32     %3, R_VSRC(108), 110
    R4_V_XOR_B32_E32     110, R_VSRC(100), %4
    R4_V_ADD_F32_E32     %4, R_VSRC(109), 110

    R4_V_ADD_F32_E32     106, R_VSRC(%1), %2
    R4_V_SUB_F32_E32     107, R_VSRC(%1), %2
    R4_V_ADD_F32_E32     108, R_VSRC(%3), %4
    R4_V_SUB_F32_E32     109, R_VSRC(%3), %4

    R4_V_ADD_F32_E32     %1, R_VSRC(106), 108
    R4_V_ADD_F32_E32     %2, R_VSRC(107), 109
    R4_V_SUB_F32_E32     %3, R_VSRC(106), 108
    R4_V_SUB_F32_E32     %4, R_VSRC(107), 109
%endmacro

RDNA4_KERNEL_DESC 256, 56, 16384, 128, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9
    R4_S_LOAD_B256       4,  0, 0
    R4_S_LOAD_B128       12, 0, 32
    R4_S_LOAD_B32        38, 0, 48
    R4_S_WAIT_KMCNT      0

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

    R4_S_MOV_B32         41, 40
    R4_S_MOV_B32         28, 54
    R4_S_MOV_B32         40, R_IMM(1)
    R4_S_BRANCH          .coop_chk_done
.not_coop:
    R4_S_MOV_B32         40, R_IMM(0)
.coop_chk_done:

    R4_S_CMP_LT_U32      16, 38
    R4_S_CBRANCH_SCC1    .row_in_bounds
    R4_S_ENDPGM
.row_in_bounds:

    R4_S_LSHL_B32        19, 16, R_IMM(3)
    R4_S_ADD_CO_U32      12, 12, 19
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)
    R4_S_LOAD_B64        20, 12, 0
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32_LIT     19, 5120
    R4_S_MUL_I32         19, 16, 19
    R4_S_ADD_CO_U32      4, 4, 19
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)

    R4_S_MOV_B32_LIT     19, 34816
    R4_S_MUL_I32         19, 16, 19
    R4_S_LSHL_B32        32, 18, R_IMM(13)
    R4_S_ADD_CO_U32      19, 19, 32
    R4_S_ADD_CO_U32      6, 6, 19
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_MOV_B32_LIT     19, 18432
    R4_S_ADD_CO_U32      22, 6, 19
    R4_S_ADD_CO_CI_U32   23, 7, R_IMM(0)

    ; 64-bit slot offset + sc_base = mul_hi_u32(slot_bytes, 0x00FC0FC1) << 8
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
    R4_S_ADD_CO_U32      12, 8, 19                  ; K_sc_base
    R4_S_ADD_CO_CI_U32   13, 9, R_IMM(0)
    R4_S_ADD_CO_U32      42, 10, 19                 ; V_sc_base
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

    ; Quantize rotated Q' [16 Q heads, 128 F32] ONCE per 128-dim head (zero q_sum)
    ;   -> Q_i8 in v[80:95], v96 = (amax_q / 127) * log2(e) / sqrt(128)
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
    R4_V_MAX_NUM_F32_E32 104, R_VSRC(104), 106      ; amax_q across all 128 dims

    R4_V_MUL_F32_LIT     96, 0x3A839B24, 104        ; (amax_q/127) * log2(e)/sqrt(128)
    R4_V_RCP_F32_E32     106, R_VSRC(104)
    R4_V_MUL_F32_E32     106, 36, 106
    R4_V_CMP_LT_F32_E32  R_IMM(0), 104
    R4_V_CNDMASK_B32_E32 106, R_IMM(0), 106         ; inv_sq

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
    R4_S_MOV_B32         24, R_IMM(0)
    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    .coop_ts_ok
    R4_S_MOV_B32_LIT     19, 2048
    R4_S_CMP_GE_U32      41, 19
    R4_S_CBRANCH_SCC0    .coop_ts_ok
    R4_S_MOV_B32_LIT     19, 2047
    R4_S_SUB_CO_U32      24, 41, 19
    R4_S_LSHR_B32        24, 24, R_IMM(4)
    R4_S_LSHL_B32        24, 24, R_IMM(4)
.coop_ts_ok:

    R4_V_AND_B32_E32     112, R_IMM(16), 0
    R4_V_LSHRREV_B32_E32 112, R_IMM(4), 112
    R4_V_LSHLREV_B32_E32 100, R_IMM(5), 112         ; v100 = half * 32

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

    R4_GLOBAL_LOAD_B64   114, 119, 8,  0            ; K_i8 (signed int8)
    R4_S_CMP_EQ_U32      17, R_IMM(0)
    R4_S_CBRANCH_SCC0    .coop_full_v_other
    R4_V_ADD_NC_U32_E32  118, 24, 0
    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    .coop_fsc_nowrap
    R4_V_AND_B32_E32     118, 27, 118
.coop_fsc_nowrap:
    R4_V_LSHLREV_B32_E32 118, R_IMM(2), 118         ; t_slot * 4
    R4_V_CMP_GT_U32_E32  R_IMM(16), 0
    R4_S_AND_SAVEEXEC_B32 32, S_VCC_LO
    R4_GLOBAL_LOAD_U16   116, 118, 12, 0            ; K_sc (2 B f16)
    R4_S_MOV_B32         S_EXEC_LO, 32
    R4_GLOBAL_LOAD_B64   110, 119, 10, 0            ; V_i8 (overlapped)
    R4_S_AND_SAVEEXEC_B32 32, S_VCC_LO
    R4_GLOBAL_LOAD_U16   112, 118, 42, 0            ; V_sc (2 B f16, overlapped)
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

    ; Single-accumulator symmetric S_i32 = K_i8 @ Q_i8^T across all 128 dims (8x I8_I8 WMMA)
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
    ONLINE_SOFTMAX_RESCALE .coop_skip_resc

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

    ; Zero-bank-conflict V_i8[16, 128] -> V_T_i8[128, 16] transpose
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
    R4_S_BRANCH          .epilogue

    ; =========================================================================
    ; BARRIER-FREE FALLBACK PATH (private 2 KiB LDS/wave)
    ;   +0    .. +1023 : V_T_i8[64, 16]
    ;   +1536 .. +1599 : K_scale (16 f32)
    ;   +1600 .. +1663 : V_scale (16 f32)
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
    R4_V_LSHLREV_B32_E32 101, R_IMM(2), 2           ; sc_vaddr = t_slot * 4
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

%macro FB_K_LOAD_WMMA 2                 ; db, acc_src_expr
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
    ONLINE_SOFTMAX_RESCALE .fb_skip_resc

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

    ; Epilogue: O'/l * inv_sqrt_128 -> pure HINT8 H_128 -> Gate -> Q8_1
.epilogue:
    R4_V_RCP_F32_E32     116, R_VSRC(6)
    R4_V_MUL_F32_LIT     116, 0x3DB504F3, 116
    R4_V_MOV_B32_E32     117, R_VSRC(116)

%assign _r 8
%rep 32
    R4_V_DUAL_MUL_F32    _r, R_VSRC(116), _r, (_r + 1), R_VSRC(117), (_r + 1)
%assign _r (_r + 2)
%endrep

    R4_S_LSHL_B32        28, 17, R_IMM(11)
    R4_V_AND_B32_E32     72, R_IMM(31), 0
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 72
    R4_V_LSHRREV_B32_E32 73, R_IMM(4), 72
    R4_V_LSHRREV_B32_E32 74, R_IMM(2), 1

    R4_V_AND_B32_E32     118, R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 118, R_IMM(9), 118
    R4_V_LSHLREV_B32_E32 119, R_IMM(5), 73
    R4_V_ADD_NC_U32_E32  118, R_VSRC(118), 119
    R4_V_ADD_NC_U32_E32  118, 28, 118

    ; Precompute H_128 lane butterfly sign masks in v[96:100]
    R4_V_LSHLREV_B32_E32 96, R_IMM(31), 72
    R4_V_AND_B32_E32     97, R_IMM(2), 72
    R4_V_LSHLREV_B32_E32 97, R_IMM(30), 97
    R4_V_AND_B32_E32     98, R_IMM(4), 72
    R4_V_LSHLREV_B32_E32 98, R_IMM(29), 98
    R4_V_AND_B32_E32     99, R_IMM(8), 72
    R4_V_LSHLREV_B32_E32 99, R_IMM(28), 99
    R4_V_AND_B32_E32     100, R_IMM(16), 72
    R4_V_LSHLREV_B32_E32 100, R_IMM(27), 100

    R4_S_MOV_B32_LIT     30, 512
    R4_S_MOV_B32         24, 22
    R4_S_MOV_B32         25, 23
    R4_S_LSHL_B32        19, 18, R_IMM(4)
    R4_S_MOV_B32         26, R_IMM(0)

.epi_g_lp:
    R4_V_CMP_EQ_U32_E32  26, 74
    R4_S_AND_SAVEEXEC_B32 31, S_VCC_LO
%assign _db 0
%rep 8
    R4_DS_STORE_B128     118, (8 + _db * 8 + 0), (_db * 64 + 0)
    R4_DS_STORE_B128     118, (8 + _db * 8 + 4), (_db * 64 + 16)
%assign _db (_db + 1)
%endrep
    R4_S_MOV_B32         S_EXEC_LO, 31
    R4_S_WAIT_DSCNT      0

    R4_V_ADD_NC_U32_E32  7, 28, 2
    R4_S_MOV_B32         27, R_IMM(0)

.epi_h_lp:
    R4_DS_LOAD_B32       114, 7, 0
    R4_DS_LOAD_B32       115, 7, 128
    R4_DS_LOAD_B32       116, 7, 256
    R4_DS_LOAD_B32       117, 7, 384
    R4_GLOBAL_LOAD_B32   120, 2, 24, 0
    R4_GLOBAL_LOAD_B32   121, 2, 24, 128
    R4_GLOBAL_LOAD_B32   122, 2, 24, 256
    R4_GLOBAL_LOAD_B32   123, 2, 24, 384
    R4_S_WAIT_DSCNT      0

    WAVE32_FWHT128_STRIDE32 114, 115, 116, 117

    R4_S_WAIT_LOADCNT    0

    R4_S_LSHL_B32        29, 19, R_IMM(7)
    R4_V_ADD_NC_U32_E32  6, 29, 72

%macro EP_GATE_Q8 2
    R4_V_MUL_F32_LIT     %2, 0xBFB8AA3B, %2
    R4_V_EXP_F32_E32     %2, R_VSRC(%2)
    R4_V_ADD_F32_E32     %2, R_F1, %2
    R4_V_RCP_F32_E32     %2, R_VSRC(%2)
    R4_V_MUL_F32_E32     %1, R_VSRC(%1), %2
    WAVE32_QUANT_Q8_1    %1, 6, 4, 80, 32
    R4_V_ADD_NC_U32_E32  6, R_IMM(32), 6
%endmacro

    EP_GATE_Q8           114, 120
    EP_GATE_Q8           115, 121
    EP_GATE_Q8           116, 122
    EP_GATE_Q8           117, 123

    R4_V_ADD_NC_U32_E32  7, 30, 7
    R4_S_ADD_CO_U32      24, 24, 30
    R4_S_ADD_CO_CI_U32   25, 25, R_IMM(0)
    R4_S_ADD_CO_U32      19, 19, R_IMM(1)
    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_LT_U32      27, R_IMM(4)
    R4_S_CBRANCH_SCC1    .epi_h_lp

    R4_S_ADD_CO_U32      26, 26, R_IMM(1)
    R4_S_CMP_LT_U32      26, R_IMM(4)
    R4_S_CBRANCH_SCC1    .epi_g_lp

    R4_S_ENDPGM
