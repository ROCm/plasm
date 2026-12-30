; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; serving/fast_dense/fast_dense_isa.inc - Shared RDNA4 (gfx1201) ISA Macros
; for FAST6-G1 (FAST6-V2-G1-EBCH12-C2K) and FAST8 (I8-H128-B128H) kernels.
; All encodings translate cleanly to gfx1151 via plasm_isa.py / translate_pf_wmma.py.
; ============================================================================

%ifndef FAST_DENSE_ISA_INC
%define FAST_DENSE_ISA_INC

%include "stq_isa.inc"

; VOP3P WMMA: v_wmma_i32_16x16x16_iu8 v[vdst:vdst+7], src0(2), src1(2), src2(8 or 0) neg_lo:[1,1,0]
%macro FD_V_WMMA_I32_16X16X16_I8 4
    dd (0xCC444000 | ((%1) & 0xFF))
    dd (0x78000000 | (((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; VOP3: v_lshl_or_b32 vdst, src0, src1, src2 (op=0x256)
%macro FD_V_LSHL_OR_B32 4
    dd (0xD6560000 | ((%1) & 0xFF))
    dd ((((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; SOP2: s_min_u32 / s_max_u32
%macro FD_S_MIN_U32 3
    dd (0x89800000 | (((%1) & 0x7F) << 16) | (((%3) & 0xFF) << 8) | ((%2) & 0xFF))
%endmacro

; Helper: 64-bit SGPR pair s[%1:%1+1] += u32 SGPR %2
%macro FD_S_ADD64_U32 2
    R4_S_ADD_CO_U32      %1, %1, %2
    R4_S_ADD_CO_CI_U32   ((%1) + 1), ((%1) + 1), R_IMM(0)
%endmacro

; Exact clamped_relu2(x) = bf16(max(0, bf16(16 * tanh(bf16(max(0, x)) / 16)))^2)
; Args: v_x, v_t0, v_t1, s_neg_log2e_8(0xBE38AA3B), s_16f(0x41800000),
;       s_thresh(0x3D800000=0.0625f), s_0x7fff, s_0xffff0000
%macro FD_CLAMPED_RELU2_F32 8
    R4_V_MAX_NUM_F32_E32 %1, R_IMM(0), %1
    ; Inner bf16 RNE rounding on xp to match sushi activation(x) bit-for-bit
    R4_V_BFE_U32         %2, R_VSRC(%1), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32  %2, %7, %2
    R4_V_ADD_NC_U32_E32  %1, R_VSRC(%1), %2
    R4_V_AND_B32_E32     %1, %8, %1
    R4_V_MUL_F32_E32     %2, %4, %1                 ; (-log2(e)/8) * xp <= 0
    R4_V_EXP_F32_E32     %2, R_VSRC(%2)             ; exp(-xp / 8)
    R4_V_SUB_F32_E32     %3, R_F1, %2               ; 1 - e
    R4_V_ADD_F32_E32     %2, R_F1, %2               ; 1 + e
    R4_V_RCP_F32_E32     %2, R_VSRC(%2)
    R4_V_MUL_F32_E32     %3, R_VSRC(%3), %2         ; tanh(xp / 16)
    R4_V_MUL_F32_E32     %3, %5, %3                 ; 16 * tanh(xp / 16)
    R4_V_CMP_LT_F32_E32  %6, %1                     ; 0.0625 < xp ?
    R4_V_CNDMASK_B32_E32 %1, R_VSRC(%1), %3
    R4_V_BFE_U32         %2, R_VSRC(%1), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32  %2, %7, %2
    R4_V_ADD_NC_U32_E32  %1, R_VSRC(%1), %2
    R4_V_AND_B32_E32     %1, %8, %1
    R4_V_MUL_F32_E32     %1, R_VSRC(%1), %1
    R4_V_BFE_U32         %2, R_VSRC(%1), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32  %2, %7, %2
    R4_V_ADD_NC_U32_E32  %1, R_VSRC(%1), %2
    R4_V_AND_B32_E32     %1, %8, %1
%endmacro

; Apply 4 SplitMix64 sign bits (in low 4 bits of %1) to v24..v27 (uses %2=tmp, %3=0x80000000 SGPR)
%macro FD_APPLY_SIGN4_V24_27 3
    R4_V_LSHLREV_B32_E32 %2, R_IMM(31), %1
    R4_V_AND_B32_E32     %2, %3, %2
    R4_V_XOR_B32_E32     24, R_VSRC(%2), 24
    R4_V_LSHLREV_B32_E32 %2, R_IMM(30), %1
    R4_V_AND_B32_E32     %2, %3, %2
    R4_V_XOR_B32_E32     25, R_VSRC(%2), 25
    R4_V_LSHLREV_B32_E32 %2, R_IMM(29), %1
    R4_V_AND_B32_E32     %2, %3, %2
    R4_V_XOR_B32_E32     26, R_VSRC(%2), 26
    R4_V_LSHLREV_B32_E32 %2, R_IMM(28), %1
    R4_V_AND_B32_E32     %2, %3, %2
    R4_V_XOR_B32_E32     27, R_VSRC(%2), 27
%endmacro

; Normalized 128-pt FWHT on v24..v27 using v1=lane, %1=(lane^16)*4, %2=SGPR(FD_HAD_SCALE_F32)
%macro FD_FWHT128_V24_27_NORM 2
    STQ_FWHT128_V24_27_REG %1
    R4_V_MUL_F32_E32     24, %2, 24
    R4_V_MUL_F32_E32     25, %2, 25
    R4_V_MUL_F32_E32     26, %2, 26
    R4_V_MUL_F32_E32     27, %2, 27
%endmacro

; Compute 8-bit c_mid parity mask in s_dst (%1) from 4-bit s_cmid (%2),
; using s_par_lo=0x66CCAA00 (%3), s_par_hi=0x963C5AF0 (%4), s_0xff=0xFF (%5), s_tmp (%6).
; Bit s (0..7) of s_dst equals parity(c_mid & (8 | s)).
%macro FD_MID_MASK_SALU 6
    R4_S_AND_B32         %6, %2, R_IMM(3)
    R4_S_LSHL_B32        %6, %6, R_IMM(3)
    R4_S_BITCMP1_B32     %2, R_IMM(2)
    R4_S_CBRANCH_SCC1    %%use_hi
    R4_S_LSHR_B32        %6, %3, %6
    R4_S_BRANCH          %%chk_inv
%%use_hi:
    R4_S_LSHR_B32        %6, %4, %6
%%chk_inv:
    R4_S_BITCMP1_B32     %2, R_IMM(3)
    R4_S_CBRANCH_SCC0    %%done
    R4_S_XOR_B32         %6, %6, %5
%%done:
    R4_S_MOV_B32         %1, %6
%endmacro

; Decode 4 FP32 weights from LDS BOOK_G1C_F32 (+0..8191) -> v[vdst..vdst+3] (%1..%1+3)
; Inputs: v_q16 (%2), v_l8 (%3), v_pm4 (%4), s_book_bytes (%5 = book_id << 9).
; Clobbers: v16, v17, v18.
%macro FD_DECODE4_F32_BOOK 5
    R4_V_AND_B32_E32     16, R_IMM(1),  %4
    R4_V_AND_B32_E32     17, R_IMM(3),  %3
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(2), R_VSRC(17)
    R4_V_AND_B32_E32     18, R_IMM(15), %2
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(4), R_VSRC(18)
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(2), %5
    R4_DS_LOAD_B32       ((%1) + 0), 16, 0

    R4_V_BFE_U32         16, R_VSRC(%4), R_IMM(1), R_IMM(1)
    R4_V_BFE_U32         17, R_VSRC(%3), R_IMM(2), R_IMM(2)
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(2), R_VSRC(17)
    R4_V_BFE_U32         18, R_VSRC(%2), R_IMM(4), R_IMM(4)
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(4), R_VSRC(18)
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(2), %5
    R4_DS_LOAD_B32       ((%1) + 1), 16, 0

    R4_V_BFE_U32         16, R_VSRC(%4), R_IMM(2), R_IMM(1)
    R4_V_BFE_U32         17, R_VSRC(%3), R_IMM(4), R_IMM(2)
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(2), R_VSRC(17)
    R4_V_BFE_U32         18, R_VSRC(%2), R_IMM(8), R_IMM(4)
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(4), R_VSRC(18)
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(2), %5
    R4_DS_LOAD_B32       ((%1) + 2), 16, 0

    R4_V_BFE_U32         16, R_VSRC(%4), R_IMM(3), R_IMM(1)
    R4_V_BFE_U32         17, R_VSRC(%3), R_IMM(6), R_IMM(2)
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(2), R_VSRC(17)
    R4_V_BFE_U32         18, R_VSRC(%2), R_IMM(12), R_IMM(4)
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(4), R_VSRC(18)
    FD_V_LSHL_OR_B32     16, R_VSRC(16), R_IMM(2), %5
    R4_DS_LOAD_B32       ((%1) + 3), 16, 0
%endmacro

; Load BOOK_G1C_SIGNED_I8[2048] -> LDS+0 as f32[2048] (8192 B),
; G1_HIGH_U16[128] -> LDS+8192 (256 B), G1_LOW_U16[16] -> LDS+8448 (32 B).
; Expects: v0 = tid (0..255), s[%1:%1+1] = tables GPU VA.
; Clobbers: v24..v34, s20..s21. Issues s_barrier at end.
%macro FD_LOAD_G1_TABLES_F32_LDS 1
    ; Each of 256 threads loads 8 signed i8s (global_load_b64) -> 2x ds_store_b128 in LDS
    R4_V_LSHLREV_B32_E32 28, R_IMM(3), 0            ; v28 = tid * 8
    R4_GLOBAL_LOAD_B64   24, 28, %1, 0              ; v24,v25 = 8 signed i8 entries
    R4_V_LSHLREV_B32_E32 29, R_IMM(2), 0            ; v29 = tid * 4
    R4_V_CMP_GT_U32_E32  R_IMM(64), 0               ; tid < 64
    R4_S_AND_SAVEEXEC_B32 20, S_VCC_LO
    R4_GLOBAL_LOAD_B32   26, 29, %1, FD_TBL_G1_HIGH_OFF
    R4_S_MOV_B32         S_EXEC_LO, 20
    R4_V_CMP_GT_U32_E32  R_IMM(8), 0                ; tid < 8
    R4_S_AND_SAVEEXEC_B32 20, S_VCC_LO
    R4_GLOBAL_LOAD_B32   27, 29, %1, FD_TBL_G1_LOW_OFF
    R4_S_MOV_B32         S_EXEC_LO, 20
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHLREV_B32_E32 30, R_IMM(5), 0            ; v30 = tid * 32
%assign _j 0
%rep 4
    R4_V_BFE_I32         (31 + _j), R_VSRC(24), R_IMM(_j * 8), R_IMM(8)
    R4_V_CVT_F32_I32_E32 (31 + _j), R_VSRC(31 + _j)
%assign _j (_j + 1)
%endrep
    R4_DS_STORE_B128     30, 31, 0
%assign _j 0
%rep 4
    R4_V_BFE_I32         (31 + _j), R_VSRC(25), R_IMM(_j * 8), R_IMM(8)
    R4_V_CVT_F32_I32_E32 (31 + _j), R_VSRC(31 + _j)
%assign _j (_j + 1)
%endrep
    R4_DS_STORE_B128     30, 31, 16

    R4_V_CMP_GT_U32_E32  R_IMM(64), 0
    R4_S_AND_SAVEEXEC_B32 20, S_VCC_LO
    R4_DS_STORE_B32      29, 26, 8192
    R4_S_MOV_B32         S_EXEC_LO, 20
    R4_V_CMP_GT_U32_E32  R_IMM(8), 0
    R4_S_AND_SAVEEXEC_B32 20, S_VCC_LO
    R4_DS_STORE_B32      29, 27, 8448
    R4_S_MOV_B32         S_EXEC_LO, 20
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
%endmacro

; Load BOOK_G1C_SIGNED_I8[2048] -> LDS+0 as u32[2048] (low byte = signed i8, 8192 B),
; G1_HIGH_U16[128] -> LDS+8192 (256 B), G1_LOW_U16[16] -> LDS+8448 (32 B).
%macro FD_LOAD_G1_TABLES_I32_LDS 1
    R4_V_LSHLREV_B32_E32 28, R_IMM(3), 0
    R4_GLOBAL_LOAD_B64   24, 28, %1, 0
    R4_V_LSHLREV_B32_E32 29, R_IMM(2), 0
    R4_V_CMP_GT_U32_E32  R_IMM(64), 0
    R4_S_AND_SAVEEXEC_B32 20, S_VCC_LO
    R4_GLOBAL_LOAD_B32   26, 29, %1, FD_TBL_G1_HIGH_OFF
    R4_S_MOV_B32         S_EXEC_LO, 20
    R4_V_CMP_GT_U32_E32  R_IMM(8), 0
    R4_S_AND_SAVEEXEC_B32 20, S_VCC_LO
    R4_GLOBAL_LOAD_B32   27, 29, %1, FD_TBL_G1_LOW_OFF
    R4_S_MOV_B32         S_EXEC_LO, 20
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHLREV_B32_E32 30, R_IMM(5), 0
%assign _j 0
%rep 4
    R4_V_BFE_U32         (31 + _j), R_VSRC(24), R_IMM(_j * 8), R_IMM(8)
%assign _j (_j + 1)
%endrep
    R4_DS_STORE_B128     30, 31, 0
%assign _j 0
%rep 4
    R4_V_BFE_U32         (31 + _j), R_VSRC(25), R_IMM(_j * 8), R_IMM(8)
%assign _j (_j + 1)
%endrep
    R4_DS_STORE_B128     30, 31, 16

    R4_V_CMP_GT_U32_E32  R_IMM(64), 0
    R4_S_AND_SAVEEXEC_B32 20, S_VCC_LO
    R4_DS_STORE_B32      29, 26, 8192
    R4_S_MOV_B32         S_EXEC_LO, 20
    R4_V_CMP_GT_U32_E32  R_IMM(8), 0
    R4_S_AND_SAVEEXEC_B32 20, S_VCC_LO
    R4_DS_STORE_B32      29, 27, 8448
    R4_S_MOV_B32         S_EXEC_LO, 20
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
%endmacro

; Load BOOK_G1C_SIGNED_I8[2048] -> LDS+0 as u16[2048] (low byte = signed i8, 4096 B),
; G1_HIGH_U16[128] -> LDS+4096 (256 B), G1_LOW_U16[16] -> LDS+4352 (32 B).
; Total LDS = 4384 B (saves 4 KiB vs I32 table; 1x ds_store_b128 per thread).
; Clobbers: v24..v34, s20..s21. Issues s_barrier at end.
%macro FD_LOAD_G1_TABLES_U16_LDS 1
    R4_V_LSHLREV_B32_E32 28, R_IMM(3), 0            ; tid * 8
    R4_GLOBAL_LOAD_B64   24, 28, %1, 0              ; v24,v25 = 8 signed i8
    R4_V_LSHLREV_B32_E32 29, R_IMM(2), 0            ; tid * 4
    R4_V_CMP_GT_U32_E32  R_IMM(64), 0
    R4_S_AND_SAVEEXEC_B32 20, S_VCC_LO
    R4_GLOBAL_LOAD_B32   26, 29, %1, FD_TBL_G1_HIGH_OFF
    R4_S_MOV_B32         S_EXEC_LO, 20
    R4_V_CMP_GT_U32_E32  R_IMM(8), 0
    R4_S_AND_SAVEEXEC_B32 20, S_VCC_LO
    R4_GLOBAL_LOAD_B32   27, 29, %1, FD_TBL_G1_LOW_OFF
    R4_S_MOV_B32         S_EXEC_LO, 20
    R4_S_WAIT_LOADCNT    0

    ; Expand 8 bytes (v24, v25) -> 4 u32s (8 u16 zero-extended bytes) in v31..v34
    R4_S_MOV_B32_LIT     20, 0x04010400             ; {0, b1, 0, b0} (0x04 picks byte 0 of v30=0)
    R4_S_MOV_B32_LIT     21, 0x04030402             ; {0, b3, 0, b2}
    R4_V_MOV_B32_E32     30, R_IMM(0)
    R4_V_PERM_B32        31, R_VSRC(30), R_VSRC(24), 20
    R4_V_PERM_B32        32, R_VSRC(30), R_VSRC(24), 21
    R4_V_PERM_B32        33, R_VSRC(30), R_VSRC(25), 20
    R4_V_PERM_B32        34, R_VSRC(30), R_VSRC(25), 21
    R4_V_LSHLREV_B32_E32 30, R_IMM(4), 0            ; tid * 16
    R4_DS_STORE_B128     30, 31, 0

    R4_V_CMP_GT_U32_E32  R_IMM(64), 0
    R4_S_AND_SAVEEXEC_B32 20, S_VCC_LO
    R4_DS_STORE_B32      29, 26, 4096
    R4_S_MOV_B32         S_EXEC_LO, 20
    R4_V_CMP_GT_U32_E32  R_IMM(8), 0
    R4_S_AND_SAVEEXEC_B32 20, S_VCC_LO
    R4_DS_STORE_B32      29, 27, 4352
    R4_S_MOV_B32         S_EXEC_LO, 20
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
%endmacro

%endif
