; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/pf_isa.inc - Verified GFX12 (RDNA4 / gfx1201) ISA
; Macros for Mistral 5 Nano Wide-M WMMA Prefill Kernels.
; Every encoding verified directly via /usr/lib/llvm-21/bin/llvm-mc --mcpu=gfx1201.
; ============================================================================

; VOP3P WMMA BF16: v_wmma_f32_16x16x16_bf16 v[vdst:vdst+7], src0(4), src1(4), src2(8 or 0)
%macro PF_V_WMMA_F32_16X16X16_BF16 4
    dd (0xCC414000 | ((%1) & 0xFF))
    dd (0x18000000 | (((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; VOP3P WMMA FP16: v_wmma_f32_16x16x16_f16 v[vdst:vdst+7], src0(4), src1(4), src2(8 or 0)
%macro PF_V_WMMA_F32_16X16X16_F16 4
    dd (0xCC404000 | ((%1) & 0xFF))
    dd (0x18000000 | (((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; VOP2: v_cvt_pk_rtz_f16_f32_e32 vdst, src0, vsrc1 (pack 2 F32 -> 2 FP16 RTZ in 1 cycle)
%macro PF_V_CVT_PK_RTZ_F16_F32_E32 3
    dd ((0x2F << 25) | (((%1) & 0xFF) << 17) | (((%3) & 0xFF) << 9) | ((%2) & 0x1FF))
%endmacro

; VOP3: v_pack_b32_f16 vdst, src0, src1 (pack 2 low-16 FP16s into 1 VGPR)
%macro PF_V_PACK_B32_F16 3
    dd (0xD7110000 | ((%1) & 0xFF))
    dd ((((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; Unbiased RNE FP32x2 -> FP16x2 pack (dst, v_lo, v_hi, v_tmp; dst may equal v_lo)
%macro PF_PACK_2F16_RNE 4
    R4_V_CVT_F16_F32_E32 %4, R_VSRC(%3)
    R4_V_CVT_F16_F32_E32 %1, R_VSRC(%2)
    PF_V_PACK_B32_F16    %1, R_VSRC(%1), R_VSRC(%4)
%endmacro

; VOP1: v_cvt_pk_f32_fp8_e32 v[vdst:vdst+1], src0 (low 2 FP8 E4M3FN bytes -> 2 F32)
%macro PF_V_CVT_PK_F32_FP8_LO 2
    dd (0x7E00DC00 | (((%1) & 0xFF) << 17) | ((%2) & 0x1FF))
%endmacro

; VOP3: v_cvt_pk_f32_fp8_e64 v[vdst:vdst+1], src0 op_sel:[1,0] (high 2 FP8 bytes -> 2 F32)
%macro PF_V_CVT_PK_F32_FP8_HI 2
    dd (0xD5EE0800 | ((%1) & 0xFF))
    dd ((%2) & 0x1FF)
%endmacro

; VOP3: v_cvt_pk_fp8_f32 vdst, src0, src1 (low 2 bytes) / op_sel:[0,0,1] (high 2 bytes)
%macro PF_V_CVT_PK_FP8_F32_LO 3
    dd (0xD7690000 | ((%1) & 0xFF))
    dd ((((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

%macro PF_V_CVT_PK_FP8_F32_HI 3
    dd (0xD7694000 | ((%1) & 0xFF))
    dd ((((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; GLOBAL: global_atomic_add_f32 vaddr, vdata, saddr, offset
%macro PF_GLOBAL_ATOMIC_ADD_F32 4
    dd (0xEE158000 | ((%3) & 0x7F))
    dd (((%2) & 0xFF) << 23)
    dd ((((%4) & 0xFFFFFF) << 8) | ((%1) & 0xFF))
%endmacro

; global_store_b8 (%1..%4: va, vd, sa, off)
%macro PF_GLOBAL_STORE_B8 4
    dd (0xEE060000 | ((%3) & 0x7F))
    dd (((%2) & 0xFF) << 23)
    dd ((((%4) & 0xFFFFFF) << 8) | ((%1) & 0xFF))
%endmacro

; ds_store_b128 (%1=va, %2=vd[4], %3=off16)
%macro PF_DS_STORE_B128 3
    dd (0xDB7C0000 | ((%3) & 0xFFFF))
    dd ((((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

; ds_store_b16 (%1=va, %2=vd, %3=off16)
%macro PF_DS_STORE_B16 3
    dd (0xD87C0000 | ((%3) & 0xFFFF))
    dd ((((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

; DS: ds_load_u16 vdst, vaddr, offset16
%macro PF_DS_LOAD_U16 3
    dd (0xD8F00000 | ((%3) & 0xFFFF))
    dd ((((%1) & 0xFF) << 24) | ((%2) & 0xFF))
%endmacro

; DS: ds_add_u32 vaddr, vdata, offset16
%macro PF_DS_ADD_U32 3
    dd (0xD8000000 | ((%3) & 0xFFFF))
    dd ((((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

; DS: ds_add_rtn_u32 vdst, vaddr, vdata, offset16
%macro PF_DS_ADD_RTN_U32 4
    dd (0xD8800000 | ((%4) & 0xFFFF))
    dd ((((%1) & 0xFF) << 24) | (((%3) & 0xFF) << 8) | ((%2) & 0xFF))
%endmacro

; SOP2: s_min_u32 / s_max_u32
%macro PF_S_MIN_U32 3
    dd (0x89800000 | (((%1) & 0x7F) << 16) | (((%3) & 0xFF) << 8) | ((%2) & 0xFF))
%endmacro

%macro PF_S_MAX_U32 3
    dd (0x8A800000 | (((%1) & 0x7F) << 16) | (((%3) & 0xFF) << 8) | ((%2) & 0xFF))
%endmacro

; SOPC: s_cmp_ge_i32 ssrc0, ssrc1
%macro PF_S_CMP_GE_I32 2
    dd (0xBF030000 | (((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

; VOPC: v_cmp_eq_f32_e32 / v_cmp_le_f32_e32 / v_cmp_neq_f32_e32
%macro PF_V_CMP_EQ_F32_E32 2
    dd (0x7C240000 | (((%2) & 0xFF) << 9) | ((%1) & 0x1FF))
%endmacro

%macro PF_V_CMP_LE_F32_E32 2
    dd (0x7C260000 | (((%2) & 0xFF) << 9) | ((%1) & 0x1FF))
%endmacro

%macro PF_V_CMP_NEQ_F32_E32 2
    dd (0x7C3A0000 | (((%2) & 0xFF) << 9) | ((%1) & 0x1FF))
%endmacro

; VOP2: v_max_u32_e32 vdst, src0, vsrc1
%macro PF_V_MAX_U32_E32 3
    dd ((0x14 << 25) | (((%1) & 0xFF) << 17) | (((%3) & 0xFF) << 9) | ((%2) & 0x1FF))
%endmacro

; SOP1: s_bcnt1_i32_b32 sdst, ssrc0 (popcount of 32-bit scalar bitmask)
%macro PF_S_BCNT1_I32_B32 2
    dd (0xBE801800 | (((%1) & 0x7F) << 16) | ((%2) & 0xFF))
%endmacro

; VOP3: v_mbcnt_lo_u32_b32 vdst, src0, src1 (popcount of src0 & ((1 << lane) - 1) + src1)
%macro PF_V_MBCNT_LO_U32_B32 3
    dd (0xD71F0000 | ((%1) & 0xFF))
    dd ((((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; Helper: 64-bit SGPR pair [%1:%1+1] += u32 SGPR %2
%macro PF_S_ADD64_U32 2
    R4_S_ADD_CO_U32      %1, %1, %2
    R4_S_ADD_CO_CI_U32   (%1 + 1), (%1 + 1), R_IMM(0)
%endmacro
