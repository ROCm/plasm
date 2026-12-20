; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/exl3_isa.inc - Extra RDNA4 (gfx1201) ISA Encodings
; Adapted from qwen4-exl3/kernels/exl3_isa.inc + Mistral 5 Nano additions.
; Verified directly against llvm-mc --triple=amdgcn-amd-amdhsa --mcpu=gfx1201.
; ============================================================================

; VOP3: v_alignbit_b32 vdst, src0, src1, src2 (op=0x216)
%macro R4_V_ALIGNBIT_B32 4
    dd (0xD6160000 | ((%1) & 0xFF))
    dd ((((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; VOP3: v_sad_u8 vdst, src0, src1, src2 (op=0x222)
%macro R4_V_SAD_U8 4
    dd (0xD6220000 | ((%1) & 0xFF))
    dd ((((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; VOP3: v_sad_hi_u8 vdst, src0, src1, src2 (op=0x223)
%macro R4_V_SAD_HI_U8 4
    dd (0xD6230000 | ((%1) & 0xFF))
    dd ((((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; VOP3P: v_pk_fma_f16 vdst, src0, src1, src2 (op=0x0E, op_sel_hi=[1,1,1])
%macro R4_V_PK_FMA_F16 4
    dd (0xCC0E4000 | ((%1) & 0xFF))
    dd (0x18000000 | (((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; VOP3P: v_dot2_f32_f16 vdst, src0, src1, src2 (op=0x13, op_sel_hi=[1,1,1])
%macro R4_V_DOT2_F32_F16 4
    dd (0xCC134000 | ((%1) & 0xFF))
    dd (0x18000000 | (((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; VOP3P: v_dot2_f32_bf16 vdst, src0, src1, src2 (op=0x1A, op_sel_hi=[1,1,1])
%macro R4_V_DOT2_F32_BF16 4
    dd (0xCC1A4000 | ((%1) & 0xFF))
    dd (0x18000000 | (((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; VOP1 DPP: v_mov_b32_dpp vdst, vsrc0, dpp_ctrl16 (row_mask=0xf, bank_mask=0xf)
%macro R4_V_MOV_B32_DPP 3
    dd (0x7E0002FA | (((%1) & 0xFF) << 17))
    dd (0xFF000000 | (((%3) & 0xFFFF) << 8) | ((%2) & 0xFF))
%endmacro

; VOP1: v_cvt_f16_f32_e32 vdst, src0 (op=0x0A)
%macro R4_V_CVT_F16_F32_E32 2
    dd (0x7E001400 | (((%1) & 0xFF) << 17) | ((%2) & 0x1FF))
%endmacro

; VOP2: v_min_u32_e32 vdst, src0, vsrc1 (op=0x13)
%macro R4_V_MIN_U32_E32 3
    dd ((0x13 << 25) | (((%1) & 0xFF) << 17) | (((%3) & 0xFF) << 9) | ((%2) & 0x1FF))
%endmacro

; VOP2: v_cvt_pk_rtz_f16_f32_e32 vdst, src0, vsrc1 (op=0x2F)
%macro R4_V_CVT_PK_RTZ_F16_F32_E32 3
    dd ((0x2F << 25) | (((%1) & 0xFF) << 17) | (((%3) & 0xFF) << 9) | ((%2) & 0x1FF))
%endmacro

; ds_store_b64 (%1=vaddr, %2=vdata, %3=off16)
%macro R4_DS_STORE_B64 3
    dd (0xD9340000 | ((%3) & 0xFFFF))
    dd ((((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

; DS: ds_load_b64 vdst, vaddr, offset16
%macro R4_DS_LOAD_B64 3
    dd (0xD9D80000 | ((%3) & 0xFFFF))
    dd ((((%1) & 0xFF) << 24) | ((%2) & 0xFF))
%endmacro

; global_store_b16 (%1..%4: va, vd, sa, off)
%macro R4_GLOBAL_STORE_B16 4
    dd (0xEE064000 | ((%3) & 0x7F))
    dd (((%2) & 0xFF) << 23)
    dd ((((%4) & 0xFFFFFF) << 8) | ((%1) & 0xFF))
%endmacro

; global_store_b64 (%1..%4: va, vd, sa, off)
%macro R4_GLOBAL_STORE_B64 4
    dd (0xEE06C000 | ((%3) & 0x7F))
    dd (((%2) & 0xFF) << 23)
    dd ((((%4) & 0xFFFFFF) << 8) | ((%1) & 0xFF))
%endmacro

; global_store_b128 (%1..%4: va, vd, sa, off)
%macro R4_GLOBAL_STORE_B128 4
    dd (0xEE074000 | ((%3) & 0x7F))
    dd (((%2) & 0xFF) << 23)
    dd ((((%4) & 0xFFFFFF) << 8) | ((%1) & 0xFF))
%endmacro

; SOP2: s_mul_hi_u32 sdst, ssrc0, ssrc1
%macro R4_S_MUL_HI_U32 3
    dd (0x96800000 | (((%1) & 0x7F) << 16) | (((%3) & 0xFF) << 8) | ((%2) & 0xFF))
%endmacro

; SOPC: s_bitcmp1_b32 ssrc0, ssrc1 -> scc = ((ssrc0 >> (ssrc1 & 31)) & 1)
%macro R4_S_BITCMP1_B32 2
    dd (0xBF0D0000 | (((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

; SOP1: s_ctz_i32_b32 sdst, ssrc0
%macro R4_S_CTZ_I32_B32 2
    dd (0xBE800800 | (((%1) & 0x7F) << 16) | ((%2) & 0xFF))
%endmacro

; VOP2: v_mul_u32_u24_e32 vdst, src0, vsrc1 (op=0x0B)
%macro R4_V_MUL_U32_U24_E32 3
    dd ((0x0B << 25) | (((%1) & 0xFF) << 17) | (((%3) & 0xFF) << 9) | ((%2) & 0x1FF))
%endmacro

; VOP3: v_lshl_or_b32 vdst, src0, src1, src2 (op=0x256)
%macro R4_V_LSHL_OR_B32 4
    dd (0xD6560000 | ((%1) & 0xFF))
    dd ((((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; VOP3P: v_pk_add_f16 vdst, src0, src1 (op=0x0F, op_sel_hi=[1,1])
%macro R4_V_PK_ADD_F16 3
    dd (0xCC0F4000 | ((%1) & 0xFF))
    dd (0x1A000000 | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; DS: ds_load_b128 vdst, vaddr, offset16
%macro R4_DS_LOAD_B128 3
    dd (0xDBFC0000 | ((%3) & 0xFFFF))
    dd ((((%1) & 0xFF) << 24) | ((%2) & 0xFF))
%endmacro

; VOP3P WMMA: v_wmma_i32_16x16x16_iu8 v[vdst:vdst+7], src0(2), src1(2), src2(8 or 0) neg_lo:[1,1,0]
; Signed i8 x signed i8 -> i32
%macro R4_V_WMMA_I32_16X16X16_I8 4
    dd (0xCC444000 | ((%1) & 0xFF))
    dd (0x78000000 | (((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; VOP2 DPP: v_max_num_f32_dpp vdst, vsrc0, vsrc1, dpp_ctrl16 (op=0x16 -> 0x2C0000FA)
%macro R4_V_MAX_NUM_F32_DPP 4
    dd (0x2C0000FA | (((%1) & 0xFF) << 17) | (((%3) & 0xFF) << 9))
    dd (0xFF000000 | (((%4) & 0xFFFF) << 8) | ((%2) & 0xFF))
%endmacro

; Exact clamped_relu2(x) = bf16r(max(bf16r(16.0 * tanhf(x / 16.0)), 0.0)^2)
; Args: v_x, v_t0, v_t1, s_neg_log2e_8 (0xBE38AA3B), s_16f (0x41800000),
;       s_thresh (0x3D800000 = 0.0625f), s_0x7fff, s_0xffff0000
; Exact 0-ULP BF16 match across [-inf, +inf], NaN-free for large x.
%macro M5_CLAMPED_RELU2_F32 8
    R4_V_MAX_NUM_F32_E32 %1, R_IMM(0), %1           ; xp = max(x, 0.0)
    R4_V_MUL_F32_E32     %2, %4, %1                 ; (-log2(e)/8) * xp <= 0
    R4_V_EXP_F32_E32     %2, R_VSRC(%2)             ; e = exp(-xp / 8) in [0, 1]
    R4_V_SUB_F32_E32     %3, R_F1, %2               ; 1 - e
    R4_V_ADD_F32_E32     %2, R_F1, %2               ; 1 + e in [1, 2]
    R4_V_RCP_F32_E32     %2, R_VSRC(%2)             ; 1 / (1 + e)
    R4_V_MUL_F32_E32     %3, R_VSRC(%3), %2         ; tanh(xp / 16)
    R4_V_MUL_F32_E32     %3, %5, %3                 ; 16 * tanh(xp / 16)
    R4_V_CMP_LT_F32_E32  %6, %1                     ; 0.0625 < xp ?
    R4_V_CNDMASK_B32_E32 %1, R_VSRC(%1), %3         ; avoid (1-e) cancellation for tiny xp
    ; bf16r (round-to-nearest-even)
    R4_V_BFE_U32         %2, R_VSRC(%1), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32  %2, %7, %2
    R4_V_ADD_NC_U32_E32  %1, R_VSRC(%1), %2
    R4_V_AND_B32_E32     %1, %8, %1
    ; square
    R4_V_MUL_F32_E32     %1, R_VSRC(%1), %1
    ; bf16r(v^2)
    R4_V_BFE_U32         %2, R_VSRC(%1), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32  %2, %7, %2
    R4_V_ADD_NC_U32_E32  %1, R_VSRC(%1), %2
    R4_V_AND_B32_E32     %1, %8, %1
%endmacro
