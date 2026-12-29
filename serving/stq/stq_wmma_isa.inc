; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; serving/stq/stq_wmma_isa.inc - Shared RDNA4 (gfx1201) WMMA & Prefill Macros
; for STQ Prefill Kernels (self-contained inside serving/stq/)
; ============================================================================

%ifndef STQ_WMMA_ISA_INC
%define STQ_WMMA_ISA_INC

; VOP3P WMMA: v_wmma_f32_16x16x16_f16 vdst[8], src0[4], src1[4], src2[8]
%macro R4_V_WMMA_F32_16X16X16_F16 4
    dd (0xCC404000 | ((%1) & 0xFF))
    dd (0x18000000 | (((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; Canonical VOP3P v_pk_mul_f16 (op_sel_hi=[1,1,0], passes both ROCm & LLVM-21)
%macro STQ_V_PK_MUL_F16 3
    dd (0xCC104000 | ((%1) & 0xFF))
    dd (0x18000000 | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; General 128-point register-only FWHT on v[base..base+3] using 7 scratch regs
; v[tmp..tmp+6], v_lane (0..31), and v_x16 ((lane ^ 16) * 4).
%macro STQ_PF_FWHT_DPP_STAGE 5      ; base, tmp, v_lane, dpp_ctrl, bit_mask
    R4_V_MOV_B32_DPP     ((%2) + 0), ((%1) + 0), %4
    R4_V_MOV_B32_DPP     ((%2) + 1), ((%1) + 1), %4
    R4_V_MOV_B32_DPP     ((%2) + 2), ((%1) + 2), %4
    R4_V_MOV_B32_DPP     ((%2) + 3), ((%1) + 3), %4
    R4_V_AND_B32_E32     ((%2) + 6), R_IMM(%5), %3
    R4_V_CMP_NE_U32_E32  R_IMM(0), ((%2) + 6)
    R4_V_ADD_F32_E32     ((%2) + 4), R_VSRC((%1) + 0), ((%2) + 0)
    R4_V_SUB_F32_E32     ((%2) + 5), R_VSRC((%2) + 0), ((%1) + 0)
    R4_V_CNDMASK_B32_E32 ((%1) + 0), R_VSRC((%2) + 4), ((%2) + 5)
    R4_V_ADD_F32_E32     ((%2) + 4), R_VSRC((%1) + 1), ((%2) + 1)
    R4_V_SUB_F32_E32     ((%2) + 5), R_VSRC((%2) + 1), ((%1) + 1)
    R4_V_CNDMASK_B32_E32 ((%1) + 1), R_VSRC((%2) + 4), ((%2) + 5)
    R4_V_ADD_F32_E32     ((%2) + 4), R_VSRC((%1) + 2), ((%2) + 2)
    R4_V_SUB_F32_E32     ((%2) + 5), R_VSRC((%2) + 2), ((%1) + 2)
    R4_V_CNDMASK_B32_E32 ((%1) + 2), R_VSRC((%2) + 4), ((%2) + 5)
    R4_V_ADD_F32_E32     ((%2) + 4), R_VSRC((%1) + 3), ((%2) + 3)
    R4_V_SUB_F32_E32     ((%2) + 5), R_VSRC((%2) + 3), ((%1) + 3)
    R4_V_CNDMASK_B32_E32 ((%1) + 3), R_VSRC((%2) + 4), ((%2) + 5)
%endmacro

%macro STQ_PF_FWHT128 4             ; base(4), tmp(7), v_lane, v_x16
    R4_V_ADD_F32_E32     ((%2) + 0), R_VSRC((%1) + 0), ((%1) + 1)
    R4_V_SUB_F32_E32     ((%2) + 1), R_VSRC((%1) + 0), ((%1) + 1)
    R4_V_ADD_F32_E32     ((%2) + 2), R_VSRC((%1) + 2), ((%1) + 3)
    R4_V_SUB_F32_E32     ((%2) + 3), R_VSRC((%1) + 2), ((%1) + 3)
    R4_V_ADD_F32_E32     ((%1) + 0), R_VSRC((%2) + 0), ((%2) + 2)
    R4_V_ADD_F32_E32     ((%1) + 1), R_VSRC((%2) + 1), ((%2) + 3)
    R4_V_SUB_F32_E32     ((%1) + 2), R_VSRC((%2) + 0), ((%2) + 2)
    R4_V_SUB_F32_E32     ((%1) + 3), R_VSRC((%2) + 1), ((%2) + 3)
    STQ_PF_FWHT_DPP_STAGE %1, %2, %3, 0x00B1, 1
    STQ_PF_FWHT_DPP_STAGE %1, %2, %3, 0x004E, 2
    STQ_PF_FWHT_DPP_STAGE %1, %2, %3, 0x0164, 4
    STQ_PF_FWHT_DPP_STAGE %1, %2, %3, 0x0168, 8
    R4_DS_BPERMUTE_B32   ((%2) + 0), %4, ((%1) + 0)
    R4_DS_BPERMUTE_B32   ((%2) + 1), %4, ((%1) + 1)
    R4_DS_BPERMUTE_B32   ((%2) + 2), %4, ((%1) + 2)
    R4_DS_BPERMUTE_B32   ((%2) + 3), %4, ((%1) + 3)
    R4_S_WAIT_DSCNT      0
    R4_V_AND_B32_E32     ((%2) + 6), R_IMM(16), %3
    R4_V_CMP_NE_U32_E32  R_IMM(0), ((%2) + 6)
    R4_V_ADD_F32_E32     ((%2) + 4), R_VSRC((%1) + 0), ((%2) + 0)
    R4_V_SUB_F32_E32     ((%2) + 5), R_VSRC((%2) + 0), ((%1) + 0)
    R4_V_CNDMASK_B32_E32 ((%1) + 0), R_VSRC((%2) + 4), ((%2) + 5)
    R4_V_ADD_F32_E32     ((%2) + 4), R_VSRC((%1) + 1), ((%2) + 1)
    R4_V_SUB_F32_E32     ((%2) + 5), R_VSRC((%2) + 1), ((%1) + 1)
    R4_V_CNDMASK_B32_E32 ((%1) + 1), R_VSRC((%2) + 4), ((%2) + 5)
    R4_V_ADD_F32_E32     ((%2) + 4), R_VSRC((%1) + 2), ((%2) + 2)
    R4_V_SUB_F32_E32     ((%2) + 5), R_VSRC((%2) + 2), ((%1) + 2)
    R4_V_CNDMASK_B32_E32 ((%1) + 2), R_VSRC((%2) + 4), ((%2) + 5)
    R4_V_ADD_F32_E32     ((%2) + 4), R_VSRC((%1) + 3), ((%2) + 3)
    R4_V_SUB_F32_E32     ((%2) + 5), R_VSRC((%2) + 3), ((%1) + 3)
    R4_V_CNDMASK_B32_E32 ((%1) + 3), R_VSRC((%2) + 4), ((%2) + 5)
%endmacro

; Register-only STQ TENSOR_CORE_PERM (p0..p3) -> gfx1201 WMMA 16x16 fragment.
%macro STQ_W_TRANSPOSE_G12 9        ; v_dst, v_p0, v_p1, v_p2, v_p3, v_tmp4, v_perm_w, s_q0, s_q1
    R4_S_MOV_B32         S_VCC_LO, %8
    R4_V_CNDMASK_B32_E32 ((%6) + 0), R_VSRC(%4), %2
    R4_V_CNDMASK_B32_E32 ((%6) + 1), R_VSRC(%5), %3
    R4_V_MOV_B32_DPP     ((%6) + 2), ((%6) + 0), 0x00B1
    R4_V_MOV_B32_DPP     ((%6) + 3), ((%6) + 1), 0x00B1
    R4_V_CNDMASK_B32_E32 %2, R_VSRC(%2), ((%6) + 2)
    R4_V_CNDMASK_B32_E32 %4, R_VSRC((%6) + 2), %4
    R4_V_CNDMASK_B32_E32 %3, R_VSRC(%3), ((%6) + 3)
    R4_V_CNDMASK_B32_E32 %5, R_VSRC((%6) + 3), %5

    R4_S_MOV_B32         S_VCC_LO, %9
    R4_V_CNDMASK_B32_E32 ((%6) + 0), R_VSRC(%3), %2
    R4_V_CNDMASK_B32_E32 ((%6) + 1), R_VSRC(%5), %4
    R4_V_MOV_B32_DPP     ((%6) + 2), ((%6) + 0), 0x004E
    R4_V_MOV_B32_DPP     ((%6) + 3), ((%6) + 1), 0x004E
    R4_V_CNDMASK_B32_E32 %2, R_VSRC(%2), ((%6) + 2)
    R4_V_CNDMASK_B32_E32 %4, R_VSRC(%4), ((%6) + 3)
    R4_V_CNDMASK_B32_E32 %3, R_VSRC((%6) + 2), %3
    R4_V_CNDMASK_B32_E32 %5, R_VSRC((%6) + 3), %5

    R4_DS_BPERMUTE_B32   ((%1) + 0), %7, %2
    R4_DS_BPERMUTE_B32   ((%1) + 1), %7, %4
    R4_DS_BPERMUTE_B32   ((%1) + 2), %7, %3
    R4_DS_BPERMUTE_B32   ((%1) + 3), %7, %5
    R4_S_WAIT_DSCNT      0
%endmacro

%endif
