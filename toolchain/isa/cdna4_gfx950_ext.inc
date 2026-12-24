; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; toolchain/isa/cdna4_gfx950_ext.inc - gfx950 instruction macros of compiled kernels
;
; Written by arch/gfx950/tools/hsaco2plasm.py: import the kernels again rather than edit it.
; One C4X_<MNEMONIC> macro per instruction, named as in LLVM's assembler, on top of one
; C4X_ENC_<format> encoder per format. Sources take the R_* and S_* names of cdna4_gfx950.inc.
; ============================================================================

%ifndef CDNA4_GFX950_EXT_INC
%define CDNA4_GFX950_EXT_INC
%include "cdna4_gfx950.inc"

%macro C4X_ENC_DS 8 ; op, vdst, addr, data0, data1, offset, gds, acc
    dd 0xD8000000 | ((%1) << 17) | ((%6) & 0xFFFF) | (((%7) & 0x1) << 16) | (((%8) & 0x1) << 25)
    dd (((%2) & 0xFF) << 24) | ((%3) & 0xFF) | (((%4) & 0xFF) << 8) | (((%5) & 0xFF) << 16)
%endmacro

%macro C4X_ENC_FLAT 10 ; op, vdst, addr, data, saddr, offset, cpol, sc1, seg, acc  (cpol: sc0 | nt << 1; seg: bits 13..15 (2 = scratch, 4 = global))
    dd 0xDC000000 | ((%1) << 18) | ((%6) & 0x1FFF) | (((%7) & 0x3) << 16) | (((%8) & 0x1) << 25) | (((%9) & 0x7) << 13)
    dd (((%2) & 0xFF) << 24) | ((%3) & 0xFF) | (((%4) & 0xFF) << 8) | (((%5) & 0x7F) << 16) | (((%10) & 0x1) << 23)
%endmacro

%macro C4X_ENC_MUBUF 9 ; op, vdata, srsrc, vaddr, soffset, offset, flags, acc, b25  (flags: bits 12..17 (offen, idxen, sc0, sc1, lds, nt))
    dd 0xE0000000 | ((%1) << 18) | ((%6) & 0xFFF) | (((%7) & 0x3F) << 12) | (((%9) & 0x1) << 25)
    dd (((%2) & 0xFF) << 8) | ((((%3) / 4) & 0x1F) << 16) | ((%4) & 0xFF) | (((%5) & 0xFF) << 24) | (((%8) & 0x7) << 21)
%endmacro

%macro C4X_ENC_SMEM 6 ; op, sdata, sbase, offset, soffset, flags  (flags: bits 13..17 (soffset enable, nv, glc, imm))
    dd 0xC0000000 | ((%1) << 18) | (((%2) & 0x7F) << 6) | (((%3) / 2) & 0x3F) | (((%6) & 0x1F) << 13)
    dd ((%4) & 0x1FFFFF) | (((%5) & 0x7F) << 25)
%endmacro

%macro C4X_ENC_SOP1 3 ; op, sdst, ssrc0
    dd 0xBE800000 | ((%1) << 8) | (((%2) & 0x7F) << 16) | ((%3) & 0xFF)
%endmacro

%macro C4X_ENC_SOP1_LIT 4 ; op, sdst, ssrc0, lit
    dd 0xBE800000 | ((%1) << 8) | (((%2) & 0x7F) << 16) | ((%3) & 0xFF)
    dd ((%4) & 0xFFFFFFFF)
%endmacro

%macro C4X_ENC_SOP2 4 ; op, sdst, ssrc0, ssrc1
    dd 0x80000000 | ((%1) << 23) | (((%2) & 0x7F) << 16) | ((%3) & 0xFF) | (((%4) & 0xFF) << 8)
%endmacro

%macro C4X_ENC_SOP2_LIT 5 ; op, sdst, ssrc0, ssrc1, lit
    dd 0x80000000 | ((%1) << 23) | (((%2) & 0x7F) << 16) | ((%3) & 0xFF) | (((%4) & 0xFF) << 8)
    dd ((%5) & 0xFFFFFFFF)
%endmacro

%macro C4X_ENC_SOPC 3 ; op, ssrc0, ssrc1
    dd 0xBF000000 | ((%1) << 16) | ((%2) & 0xFF) | (((%3) & 0xFF) << 8)
%endmacro

%macro C4X_ENC_SOPK 3 ; op, sdst, simm16
    dd 0xB0000000 | ((%1) << 23) | (((%2) & 0x7F) << 16) | ((%3) & 0xFFFF)
%endmacro

%macro C4X_ENC_SOPP 2 ; op, simm16
    dd 0xBF800000 | ((%1) << 16) | ((%2) & 0xFFFF)
%endmacro

%macro C4X_ENC_VOP1 3 ; op, vdst, src0
    dd 0x7E000000 | ((%1) << 9) | (((%2) & 0xFF) << 17) | ((%3) & 0x1FF)
%endmacro

%macro C4X_ENC_VOP1_DPP 4 ; op, vdst, src0, ctl
    dd 0x7E0000FA | ((%1) << 9) | (((%2) & 0xFF) << 17)
    dd ((%3) & 0xFF) | (((%4) & 0xFFFFFF) << 8)
%endmacro

%macro C4X_ENC_VOP1_LIT 4 ; op, vdst, src0, lit
    dd 0x7E000000 | ((%1) << 9) | (((%2) & 0xFF) << 17) | ((%3) & 0x1FF)
    dd ((%4) & 0xFFFFFFFF)
%endmacro

%macro C4X_ENC_VOP1_SDWA 4 ; op, vdst, src0, ctl
    dd 0x7E0000F9 | ((%1) << 9) | (((%2) & 0xFF) << 17)
    dd ((%3) & 0xFF) | (((%4) & 0xFFFFFF) << 8)
%endmacro

%macro C4X_ENC_VOP2 4 ; op, vdst, src0, vsrc1
    dd 0x00000000 | ((%1) << 25) | (((%2) & 0xFF) << 17) | ((%3) & 0x1FF) | (((%4) & 0xFF) << 9)
%endmacro

%macro C4X_ENC_VOP2_DPP 5 ; op, vdst, src0, vsrc1, ctl
    dd 0x000000FA | ((%1) << 25) | (((%2) & 0xFF) << 17) | (((%4) & 0xFF) << 9)
    dd ((%3) & 0xFF) | (((%5) & 0xFFFFFF) << 8)
%endmacro

%macro C4X_ENC_VOP2_LIT 5 ; op, vdst, src0, vsrc1, lit
    dd 0x00000000 | ((%1) << 25) | (((%2) & 0xFF) << 17) | ((%3) & 0x1FF) | (((%4) & 0xFF) << 9)
    dd ((%5) & 0xFFFFFFFF)
%endmacro

%macro C4X_ENC_VOP2_SDWA 5 ; op, vdst, src0, vsrc1, ctl
    dd 0x000000F9 | ((%1) << 25) | (((%2) & 0xFF) << 17) | (((%4) & 0xFF) << 9)
    dd ((%3) & 0xFF) | (((%5) & 0xFFFFFF) << 8)
%endmacro

%macro C4X_ENC_VOP3 7 ; op, vdst, src0, src1, src2, m0, m1  (m0: bits 8..15 (abs, op_sel, clamp); m1: omod, neg)
    dd 0xD0000000 | ((%1) << 16) | ((%2) & 0xFF) | (((%6) & 0xFF) << 8)
    dd ((%3) & 0x1FF) | (((%4) & 0x1FF) << 9) | (((%5) & 0x1FF) << 18) | (((%7) & 0x1F) << 27)
%endmacro

%macro C4X_ENC_VOP3B 8 ; op, vdst, sdst, src0, src1, src2, m0, m1  (m0: clamp; m1: omod, neg)
    dd 0xD0000000 | ((%1) << 16) | ((%2) & 0xFF) | (((%3) & 0x7F) << 8) | (((%7) & 0x1) << 15)
    dd ((%4) & 0x1FF) | (((%5) & 0x1FF) << 9) | (((%6) & 0x1FF) << 18) | (((%8) & 0x1F) << 27)
%endmacro

%macro C4X_ENC_VOP3P 7 ; op, vdst, src0, src1, src2, m0, m1  (m0: bits 8..15 (neg_hi or cbsz, op_sel or abid, op_sel_hi[2], clamp or acc_cd); m1: op_sel_hi[1:0], neg_lo or blgp)
    dd 0xD3800000 | ((%1) << 16) | ((%2) & 0xFF) | (((%6) & 0xFF) << 8)
    dd ((%3) & 0x1FF) | (((%4) & 0x1FF) << 9) | (((%5) & 0x1FF) << 18) | (((%7) & 0x1F) << 27)
%endmacro

%macro C4X_ENC_VOPC 3 ; op, src0, vsrc1
    dd 0x7C000000 | ((%1) << 17) | ((%2) & 0x1FF) | (((%3) & 0xFF) << 9)
%endmacro

%macro C4X_BUFFER_INV 4-8 0, 0x0, 0, 0 ; vdata, srsrc, vaddr, soffset, offset, flags, acc, b25
    C4X_ENC_MUBUF 0x29, %1, %2, %3, %4, %5, %6, %7, %8
%endmacro

%macro C4X_DS_ADD_U32 4-7 0, 0, 0 ; vdst, addr, data0, data1, offset, gds, acc
    C4X_ENC_DS 0x0, %1, %2, %3, %4, %5, %6, %7
%endmacro

%macro C4X_DS_MIN_U32 4-7 0, 0, 0 ; vdst, addr, data0, data1, offset, gds, acc
    C4X_ENC_DS 0x7, %1, %2, %3, %4, %5, %6, %7
%endmacro

%macro C4X_DS_READ2_B32 2-5 0, 0, 0 ; vdst, addr, offset, gds, acc
    C4X_ENC_DS 0x37, %1, %2, 0, 0, %3, %4, %5
%endmacro

%macro C4X_DS_READ_B128 2-5 0, 0, 0 ; vdst, addr, offset, gds, acc
    C4X_ENC_DS 0xFF, %1, %2, 0, 0, %3, %4, %5
%endmacro

%macro C4X_DS_READ_B32 2-5 0, 0, 0 ; vdst, addr, offset, gds, acc
    C4X_ENC_DS 0x36, %1, %2, 0, 0, %3, %4, %5
%endmacro

%macro C4X_DS_WRITE2ST64_B32 3-6 0, 0, 0 ; addr, data0, data1, offset, gds, acc
    C4X_ENC_DS 0xF, 0, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_DS_WRITE2_B32 3-6 0, 0, 0 ; addr, data0, data1, offset, gds, acc
    C4X_ENC_DS 0xE, 0, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_DS_WRITE_B128 2-5 0, 0, 0 ; addr, data0, offset, gds, acc
    C4X_ENC_DS 0xDF, 0, %1, %2, 0, %3, %4, %5
%endmacro

%macro C4X_DS_WRITE_B32 2-5 0, 0, 0 ; addr, data0, offset, gds, acc
    C4X_ENC_DS 0xD, 0, %1, %2, 0, %3, %4, %5
%endmacro

%macro C4X_DS_WRITE_B64 2-5 0, 0, 0 ; addr, data0, offset, gds, acc
    C4X_ENC_DS 0x4D, 0, %1, %2, 0, %3, %4, %5
%endmacro

%macro C4X_GLOBAL_ATOMIC_ADD 4-9 0, 0, 0, 4, 0 ; vdst, addr, data, saddr, offset, cpol, sc1, seg, acc
    C4X_ENC_FLAT 0x42, %1, %2, %3, %4, %5, %6, %7, %8, %9
%endmacro

%macro C4X_GLOBAL_LOAD_DWORD 3-8 0, 0, 0, 4, 0 ; vdst, addr, saddr, offset, cpol, sc1, seg, acc
    C4X_ENC_FLAT 0x14, %1, %2, 0, %3, %4, %5, %6, %7, %8
%endmacro

%macro C4X_GLOBAL_LOAD_DWORDX2 3-8 0, 0, 0, 4, 0 ; vdst, addr, saddr, offset, cpol, sc1, seg, acc
    C4X_ENC_FLAT 0x15, %1, %2, 0, %3, %4, %5, %6, %7, %8
%endmacro

%macro C4X_GLOBAL_LOAD_DWORDX3 3-8 0, 0, 0, 4, 0 ; vdst, addr, saddr, offset, cpol, sc1, seg, acc
    C4X_ENC_FLAT 0x16, %1, %2, 0, %3, %4, %5, %6, %7, %8
%endmacro

%macro C4X_GLOBAL_LOAD_DWORDX4 3-8 0, 0, 0, 4, 0 ; vdst, addr, saddr, offset, cpol, sc1, seg, acc
    C4X_ENC_FLAT 0x17, %1, %2, 0, %3, %4, %5, %6, %7, %8
%endmacro

%macro C4X_GLOBAL_LOAD_USHORT 3-8 0, 0, 0, 4, 0 ; vdst, addr, saddr, offset, cpol, sc1, seg, acc
    C4X_ENC_FLAT 0x12, %1, %2, 0, %3, %4, %5, %6, %7, %8
%endmacro

%macro C4X_GLOBAL_STORE_DWORD 3-8 0, 0, 0, 4, 0 ; addr, data, saddr, offset, cpol, sc1, seg, acc
    C4X_ENC_FLAT 0x1C, 0, %1, %2, %3, %4, %5, %6, %7, %8
%endmacro

%macro C4X_GLOBAL_STORE_DWORDX4 3-8 0, 0, 0, 4, 0 ; addr, data, saddr, offset, cpol, sc1, seg, acc
    C4X_ENC_FLAT 0x1F, 0, %1, %2, %3, %4, %5, %6, %7, %8
%endmacro

%macro C4X_S_ADDC_U32 3 ; sdst, ssrc0, ssrc1
    C4X_ENC_SOP2 0x4, %1, %2, %3
%endmacro

%macro C4X_S_ADD_I32 3 ; sdst, ssrc0, ssrc1
    C4X_ENC_SOP2 0x2, %1, %2, %3
%endmacro

%macro C4X_S_ADD_I32_LIT 4 ; sdst, ssrc0, ssrc1, lit
    C4X_ENC_SOP2_LIT 0x2, %1, %2, %3, %4
%endmacro

%macro C4X_S_ADD_U32 3 ; sdst, ssrc0, ssrc1
    C4X_ENC_SOP2 0x0, %1, %2, %3
%endmacro

%macro C4X_S_ADD_U32_LIT 4 ; sdst, ssrc0, ssrc1, lit
    C4X_ENC_SOP2_LIT 0x0, %1, %2, %3, %4
%endmacro

%macro C4X_S_ANDN2_B64 3 ; sdst, ssrc0, ssrc1
    C4X_ENC_SOP2 0x13, %1, %2, %3
%endmacro

%macro C4X_S_ANDN2_SAVEEXEC_B64 2 ; sdst, ssrc0
    C4X_ENC_SOP1 0x23, %1, %2
%endmacro

%macro C4X_S_AND_B32 3 ; sdst, ssrc0, ssrc1
    C4X_ENC_SOP2 0xC, %1, %2, %3
%endmacro

%macro C4X_S_AND_B32_LIT 4 ; sdst, ssrc0, ssrc1, lit
    C4X_ENC_SOP2_LIT 0xC, %1, %2, %3, %4
%endmacro

%macro C4X_S_AND_B64 3 ; sdst, ssrc0, ssrc1
    C4X_ENC_SOP2 0xD, %1, %2, %3
%endmacro

%macro C4X_S_AND_SAVEEXEC_B64 2 ; sdst, ssrc0
    C4X_ENC_SOP1 0x20, %1, %2
%endmacro

%macro C4X_S_BARRIER 1 ; simm16
    C4X_ENC_SOPP 0xA, %1
%endmacro

%macro C4X_S_BCNT1_I32_B64 2 ; sdst, ssrc0
    C4X_ENC_SOP1 0xD, %1, %2
%endmacro

%macro C4X_S_BFE_U32_LIT 4 ; sdst, ssrc0, ssrc1, lit
    C4X_ENC_SOP2_LIT 0x25, %1, %2, %3, %4
%endmacro

%macro C4X_S_BITCMP0_B32 2 ; ssrc0, ssrc1
    C4X_ENC_SOPC 0xC, %1, %2
%endmacro

%macro C4X_S_BRANCH 1 ; label
    C4_SOPP_BR 0x02, %1
%endmacro

%macro C4X_S_CBRANCH_EXECNZ 1 ; label
    C4_SOPP_BR 0x09, %1
%endmacro

%macro C4X_S_CBRANCH_EXECZ 1 ; label
    C4_SOPP_BR 0x08, %1
%endmacro

%macro C4X_S_CBRANCH_SCC0 1 ; label
    C4_SOPP_BR 0x04, %1
%endmacro

%macro C4X_S_CBRANCH_SCC1 1 ; label
    C4_SOPP_BR 0x05, %1
%endmacro

%macro C4X_S_CBRANCH_VCCNZ 1 ; label
    C4_SOPP_BR 0x07, %1
%endmacro

%macro C4X_S_CBRANCH_VCCZ 1 ; label
    C4_SOPP_BR 0x06, %1
%endmacro

%macro C4X_S_CMPK_GT_U32 2 ; sdst, simm16
    C4X_ENC_SOPK 0xA, %1, %2
%endmacro

%macro C4X_S_CMPK_LT_U32 2 ; sdst, simm16
    C4X_ENC_SOPK 0xC, %1, %2
%endmacro

%macro C4X_S_CMP_EQ_U32 2 ; ssrc0, ssrc1
    C4X_ENC_SOPC 0x6, %1, %2
%endmacro

%macro C4X_S_CMP_GE_U32 2 ; ssrc0, ssrc1
    C4X_ENC_SOPC 0x9, %1, %2
%endmacro

%macro C4X_S_CMP_GT_U32 2 ; ssrc0, ssrc1
    C4X_ENC_SOPC 0x8, %1, %2
%endmacro

%macro C4X_S_CMP_LG_U32 2 ; ssrc0, ssrc1
    C4X_ENC_SOPC 0x7, %1, %2
%endmacro

%macro C4X_S_CMP_LT_I32 2 ; ssrc0, ssrc1
    C4X_ENC_SOPC 0x4, %1, %2
%endmacro

%macro C4X_S_CMP_LT_U32 2 ; ssrc0, ssrc1
    C4X_ENC_SOPC 0xA, %1, %2
%endmacro

%macro C4X_S_CSELECT_B32 3 ; sdst, ssrc0, ssrc1
    C4X_ENC_SOP2 0xA, %1, %2, %3
%endmacro

%macro C4X_S_CSELECT_B32_LIT 4 ; sdst, ssrc0, ssrc1, lit
    C4X_ENC_SOP2_LIT 0xA, %1, %2, %3, %4
%endmacro

%macro C4X_S_CSELECT_B64 3 ; sdst, ssrc0, ssrc1
    C4X_ENC_SOP2 0xB, %1, %2, %3
%endmacro

%macro C4X_S_ENDPGM 1 ; simm16
    C4X_ENC_SOPP 0x1, %1
%endmacro

%macro C4X_S_FF1_I32_B32 2 ; sdst, ssrc0
    C4X_ENC_SOP1 0x10, %1, %2
%endmacro

%macro C4X_S_FF1_I32_B64 2 ; sdst, ssrc0
    C4X_ENC_SOP1 0x11, %1, %2
%endmacro

%macro C4X_S_LOAD_DWORD 3-5 0, 0x10 ; sdata, sbase, offset, soffset, flags
    C4X_ENC_SMEM 0x0, %1, %2, %3, %4, %5
%endmacro

%macro C4X_S_LOAD_DWORDX16 3-5 0, 0x10 ; sdata, sbase, offset, soffset, flags
    C4X_ENC_SMEM 0x4, %1, %2, %3, %4, %5
%endmacro

%macro C4X_S_LOAD_DWORDX2 3-5 0, 0x10 ; sdata, sbase, offset, soffset, flags
    C4X_ENC_SMEM 0x1, %1, %2, %3, %4, %5
%endmacro

%macro C4X_S_LOAD_DWORDX4 3-5 0, 0x10 ; sdata, sbase, offset, soffset, flags
    C4X_ENC_SMEM 0x2, %1, %2, %3, %4, %5
%endmacro

%macro C4X_S_LOAD_DWORDX8 3-5 0, 0x10 ; sdata, sbase, offset, soffset, flags
    C4X_ENC_SMEM 0x3, %1, %2, %3, %4, %5
%endmacro

%macro C4X_S_LSHL_B32 3 ; sdst, ssrc0, ssrc1
    C4X_ENC_SOP2 0x1C, %1, %2, %3
%endmacro

%macro C4X_S_LSHL_B64 3 ; sdst, ssrc0, ssrc1
    C4X_ENC_SOP2 0x1D, %1, %2, %3
%endmacro

%macro C4X_S_LSHR_B32 3 ; sdst, ssrc0, ssrc1
    C4X_ENC_SOP2 0x1E, %1, %2, %3
%endmacro

%macro C4X_S_MAX_U32 3 ; sdst, ssrc0, ssrc1
    C4X_ENC_SOP2 0x9, %1, %2, %3
%endmacro

%macro C4X_S_MOVK_I32 2 ; sdst, simm16
    C4X_ENC_SOPK 0x0, %1, %2
%endmacro

%macro C4X_S_MOV_B32 2 ; sdst, ssrc0
    C4X_ENC_SOP1 0x0, %1, %2
%endmacro

%macro C4X_S_MOV_B32_LIT 3 ; sdst, ssrc0, lit
    C4X_ENC_SOP1_LIT 0x0, %1, %2, %3
%endmacro

%macro C4X_S_MOV_B64 2 ; sdst, ssrc0
    C4X_ENC_SOP1 0x1, %1, %2
%endmacro

%macro C4X_S_MOV_B64_LIT 3 ; sdst, ssrc0, lit
    C4X_ENC_SOP1_LIT 0x1, %1, %2, %3
%endmacro

%macro C4X_S_MULK_I32 2 ; sdst, simm16
    C4X_ENC_SOPK 0xF, %1, %2
%endmacro

%macro C4X_S_MUL_HI_U32 3 ; sdst, ssrc0, ssrc1
    C4X_ENC_SOP2 0x2C, %1, %2, %3
%endmacro

%macro C4X_S_MUL_HI_U32_LIT 4 ; sdst, ssrc0, ssrc1, lit
    C4X_ENC_SOP2_LIT 0x2C, %1, %2, %3, %4
%endmacro

%macro C4X_S_MUL_I32 3 ; sdst, ssrc0, ssrc1
    C4X_ENC_SOP2 0x24, %1, %2, %3
%endmacro

%macro C4X_S_MUL_I32_LIT 4 ; sdst, ssrc0, ssrc1, lit
    C4X_ENC_SOP2_LIT 0x24, %1, %2, %3, %4
%endmacro

%macro C4X_S_NOP 1 ; simm16
    C4X_ENC_SOPP 0x0, %1
%endmacro

%macro C4X_S_OR_B32 3 ; sdst, ssrc0, ssrc1
    C4X_ENC_SOP2 0xE, %1, %2, %3
%endmacro

%macro C4X_S_OR_B64 3 ; sdst, ssrc0, ssrc1
    C4X_ENC_SOP2 0xF, %1, %2, %3
%endmacro

%macro C4X_S_OR_SAVEEXEC_B64 2 ; sdst, ssrc0
    C4X_ENC_SOP1 0x21, %1, %2
%endmacro

%macro C4X_S_WAITCNT 1 ; simm16
    C4X_ENC_SOPP 0xC, %1
%endmacro

%macro C4X_S_XOR_B64 3 ; sdst, ssrc0, ssrc1
    C4X_ENC_SOP2 0x11, %1, %2, %3
%endmacro

%macro C4X_V_ADD3_U32 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x1FF, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_ADDC_CO_U32_E32 3 ; vdst, src0, vsrc1
    C4X_ENC_VOP2 0x1C, %1, %2, %3
%endmacro

%macro C4X_V_ADDC_CO_U32_E64 4-7 0, 0x0, 0x0 ; vdst, sdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3B 0x11C, %1, %2, %3, %4, %5, %6, %7
%endmacro

%macro C4X_V_ADD_CO_U32_E32 3 ; vdst, src0, vsrc1
    C4X_ENC_VOP2 0x19, %1, %2, %3
%endmacro

%macro C4X_V_ADD_CO_U32_E32_LIT 4 ; vdst, src0, vsrc1, lit
    C4X_ENC_VOP2_LIT 0x19, %1, %2, %3, %4
%endmacro

%macro C4X_V_ADD_F32_DPP 4 ; vdst, src0, vsrc1, ctl
    C4X_ENC_VOP2_DPP 0x1, %1, %2, %3, %4
%endmacro

%macro C4X_V_ADD_F32_E32 3 ; vdst, src0, vsrc1
    C4X_ENC_VOP2 0x1, %1, %2, %3
%endmacro

%macro C4X_V_ADD_LSHL_U32 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x1FE, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_ADD_U32_E32 3 ; vdst, src0, vsrc1
    C4X_ENC_VOP2 0x34, %1, %2, %3
%endmacro

%macro C4X_V_ADD_U32_E32_LIT 4 ; vdst, src0, vsrc1, lit
    C4X_ENC_VOP2_LIT 0x34, %1, %2, %3, %4
%endmacro

%macro C4X_V_ALIGNBIT_B32 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x1CE, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_AND_B32_E32 3 ; vdst, src0, vsrc1
    C4X_ENC_VOP2 0x13, %1, %2, %3
%endmacro

%macro C4X_V_AND_B32_E32_LIT 4 ; vdst, src0, vsrc1, lit
    C4X_ENC_VOP2_LIT 0x13, %1, %2, %3, %4
%endmacro

%macro C4X_V_AND_OR_B32 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x201, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_ASHRREV_I16_E32 3 ; vdst, src0, vsrc1
    C4X_ENC_VOP2 0x2C, %1, %2, %3
%endmacro

%macro C4X_V_BFE_I32 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x1C9, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_BFE_U32 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x1C8, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_BITOP3_B32 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x234, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_CMP_EQ_U32_E32 2 ; src0, vsrc1
    C4X_ENC_VOPC 0xCA, %1, %2
%endmacro

%macro C4X_V_CMP_EQ_U32_E64 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0xCA, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_CMP_GT_F32_E32 2 ; src0, vsrc1
    C4X_ENC_VOPC 0x44, %1, %2
%endmacro

%macro C4X_V_CMP_GT_F32_E64 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x44, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_CMP_GT_U32_E32 2 ; src0, vsrc1
    C4X_ENC_VOPC 0xCC, %1, %2
%endmacro

%macro C4X_V_CMP_GT_U32_E64 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0xCC, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_CMP_LE_U32_E32 2 ; src0, vsrc1
    C4X_ENC_VOPC 0xCB, %1, %2
%endmacro

%macro C4X_V_CMP_LE_U32_E64 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0xCB, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_CMP_LT_U32_E32 2 ; src0, vsrc1
    C4X_ENC_VOPC 0xC9, %1, %2
%endmacro

%macro C4X_V_CMP_NE_U32_E32 2 ; src0, vsrc1
    C4X_ENC_VOPC 0xCD, %1, %2
%endmacro

%macro C4X_V_CMP_NE_U32_E64 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0xCD, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_CNDMASK_B32_E32 3 ; vdst, src0, vsrc1
    C4X_ENC_VOP2 0x0, %1, %2, %3
%endmacro

%macro C4X_V_CNDMASK_B32_E64 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x100, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_CVT_F32_F16_E32 2 ; vdst, src0
    C4X_ENC_VOP1 0xB, %1, %2
%endmacro

%macro C4X_V_CVT_F32_F16_SDWA 3 ; vdst, src0, ctl
    C4X_ENC_VOP1_SDWA 0xB, %1, %2, %3
%endmacro

%macro C4X_V_CVT_F32_I32_E32 2 ; vdst, src0
    C4X_ENC_VOP1 0x5, %1, %2
%endmacro

%macro C4X_V_CVT_F32_I32_SDWA 3 ; vdst, src0, ctl
    C4X_ENC_VOP1_SDWA 0x5, %1, %2, %3
%endmacro

%macro C4X_V_CVT_I32_F32_E32 2 ; vdst, src0
    C4X_ENC_VOP1 0x8, %1, %2
%endmacro

%macro C4X_V_CVT_I32_F32_SDWA 3 ; vdst, src0, ctl
    C4X_ENC_VOP1_SDWA 0x8, %1, %2, %3
%endmacro

%macro C4X_V_DOT2C_I32_I16_E32 3 ; vdst, src0, vsrc1
    C4X_ENC_VOP2 0x38, %1, %2, %3
%endmacro

%macro C4X_V_DOT4C_I32_I8_E32 3 ; vdst, src0, vsrc1
    C4X_ENC_VOP2 0x39, %1, %2, %3
%endmacro

%macro C4X_V_DOT4_U32_U8 3-6 0, 0x40, 0x3 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3P 0x29, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_EXP_F32_E32 2 ; vdst, src0
    C4X_ENC_VOP1 0x20, %1, %2
%endmacro

%macro C4X_V_FMAC_F32_E32_LIT 4 ; vdst, src0, vsrc1, lit
    C4X_ENC_VOP2_LIT 0x3B, %1, %2, %3, %4
%endmacro

%macro C4X_V_FMAMK_F32 4 ; vdst, src0, vsrc1, lit
    C4X_ENC_VOP2_LIT 0x17, %1, %2, %3, %4
%endmacro

%macro C4X_V_FMA_F32 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x1CB, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_LDEXP_F32 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x288, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_LSHLREV_B32_E32 3 ; vdst, src0, vsrc1
    C4X_ENC_VOP2 0x12, %1, %2, %3
%endmacro

%macro C4X_V_LSHL_ADD_U32 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x1FD, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_LSHL_ADD_U64 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x208, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_LSHL_OR_B32 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x200, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_LSHRREV_B32_E32 3 ; vdst, src0, vsrc1
    C4X_ENC_VOP2 0x10, %1, %2, %3
%endmacro

%macro C4X_V_LSHRREV_B32_E64 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x110, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_MAD_U32_U24 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x1C3, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_MAD_U64_U32 4-7 0, 0x0, 0x0 ; vdst, sdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3B 0x1E8, %1, %2, %3, %4, %5, %6, %7
%endmacro

%macro C4X_V_MAX3_F32 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x1D3, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_MAX_F32_E32 3 ; vdst, src0, vsrc1
    C4X_ENC_VOP2 0xB, %1, %2, %3
%endmacro

%macro C4X_V_MBCNT_HI_U32_B32 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x28D, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_MBCNT_LO_U32_B32 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x28C, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_MOV_B32_DPP 3 ; vdst, src0, ctl
    C4X_ENC_VOP1_DPP 0x1, %1, %2, %3
%endmacro

%macro C4X_V_MOV_B32_E32 2 ; vdst, src0
    C4X_ENC_VOP1 0x1, %1, %2
%endmacro

%macro C4X_V_MOV_B32_E32_LIT 3 ; vdst, src0, lit
    C4X_ENC_VOP1_LIT 0x1, %1, %2, %3
%endmacro

%macro C4X_V_MOV_B64_E32 2 ; vdst, src0
    C4X_ENC_VOP1 0x38, %1, %2
%endmacro

%macro C4X_V_MUL_F32_E32 3 ; vdst, src0, vsrc1
    C4X_ENC_VOP2 0x5, %1, %2, %3
%endmacro

%macro C4X_V_MUL_F32_E32_LIT 4 ; vdst, src0, vsrc1, lit
    C4X_ENC_VOP2_LIT 0x5, %1, %2, %3, %4
%endmacro

%macro C4X_V_MUL_I32_I24_E32 3 ; vdst, src0, vsrc1
    C4X_ENC_VOP2 0x6, %1, %2, %3
%endmacro

%macro C4X_V_MUL_LO_U32 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x285, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_MUL_U32_U24_E32 3 ; vdst, src0, vsrc1
    C4X_ENC_VOP2 0x8, %1, %2, %3
%endmacro

%macro C4X_V_MUL_U32_U24_E32_LIT 4 ; vdst, src0, vsrc1, lit
    C4X_ENC_VOP2_LIT 0x8, %1, %2, %3, %4
%endmacro

%macro C4X_V_MUL_U32_U24_SDWA 4 ; vdst, src0, vsrc1, ctl
    C4X_ENC_VOP2_SDWA 0x8, %1, %2, %3, %4
%endmacro

%macro C4X_V_NOT_B32_E32 2 ; vdst, src0
    C4X_ENC_VOP1 0x2B, %1, %2
%endmacro

%macro C4X_V_OR3_B32 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x202, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_OR_B32_E32 3 ; vdst, src0, vsrc1
    C4X_ENC_VOP2 0x14, %1, %2, %3
%endmacro

%macro C4X_V_OR_B32_E32_LIT 4 ; vdst, src0, vsrc1, lit
    C4X_ENC_VOP2_LIT 0x14, %1, %2, %3, %4
%endmacro

%macro C4X_V_PERM_B32 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x1ED, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_PK_ADD_F32 3-6 0, 0x40, 0x3 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3P 0x32, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_PK_FMA_F32 3-6 0, 0x40, 0x3 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3P 0x30, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_PK_MUL_F32 3-6 0, 0x40, 0x3 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3P 0x31, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_RCP_F32_E32 2 ; vdst, src0
    C4X_ENC_VOP1 0x22, %1, %2
%endmacro

%macro C4X_V_READFIRSTLANE_B32 2 ; vdst, src0
    C4X_ENC_VOP1 0x2, %1, %2
%endmacro

%macro C4X_V_READLANE_B32 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x289, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_RNDNE_F32_E32 2 ; vdst, src0
    C4X_ENC_VOP1 0x1E, %1, %2
%endmacro

%macro C4X_V_RSQ_F32_E32 2 ; vdst, src0
    C4X_ENC_VOP1 0x24, %1, %2
%endmacro

%macro C4X_V_SAD_HI_U8 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x1DA, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_SAD_U8 3-6 0, 0x0, 0x0 ; vdst, src0, src1, src2, m0, m1
    C4X_ENC_VOP3 0x1D9, %1, %2, %3, %4, %5, %6
%endmacro

%macro C4X_V_SUB_F32_E32 3 ; vdst, src0, vsrc1
    C4X_ENC_VOP2 0x2, %1, %2, %3
%endmacro

%macro C4X_V_SUB_U32_E32 3 ; vdst, src0, vsrc1
    C4X_ENC_VOP2 0x35, %1, %2, %3
%endmacro

%endif
