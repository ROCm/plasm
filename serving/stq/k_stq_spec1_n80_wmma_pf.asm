; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; serving/stq/k_stq_spec1_n80_wmma_pf.asm - RDNA4 (gfx1201) FP16 WMMA STQ
; SPEC1 n=80 w15 Batched Prefill GEMM (B = 1..64+, pack & pair_major, split_k)
;
; Matches the 96B kernarg ABI of k_stq_spec1_n96_wmma_pf.asm.
; Launch: block_x = 256, grid_x = (G * split_k * ceil(B/64) * (N/128)) * 256,
;         lds_bytes = 8192, VGPRs = 96
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "stq_isa.inc"
%include "stq_tables.inc"

RDNA4_KERNEL_DESC 256, 96, 8192, 96, 0, 0x80
times (256 - 64) db 0

; VOP3P WMMA: v_wmma_f32_16x16x16_f16 vdst[8], src0[4], src1[4], src2[8]
%macro N80_V_WMMA_F32_16X16X16_F16 4
    dd (0xCC404000 | ((%1) & 0xFF))
    dd (0x18000000 | (((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

%macro N80_V_PK_MUL_F16 3
    dd (0xCC104000 | ((%1) & 0xFF))
    dd (0x18000000 | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; General 128-point register FWHT on v[base..base+3], scratch v[tmp..tmp+6]
%macro N80_FWHT_DPP_STAGE 5         ; base, tmp, v_lane, dpp_ctrl, bit_mask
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

%macro N80_FWHT128 4                ; base(4), tmp(7), v_lane, v_x16
    R4_V_ADD_F32_E32     ((%2) + 0), R_VSRC((%1) + 0), ((%1) + 1)
    R4_V_SUB_F32_E32     ((%2) + 1), R_VSRC((%1) + 0), ((%1) + 1)
    R4_V_ADD_F32_E32     ((%2) + 2), R_VSRC((%1) + 2), ((%1) + 3)
    R4_V_SUB_F32_E32     ((%2) + 3), R_VSRC((%1) + 2), ((%1) + 3)
    R4_V_ADD_F32_E32     ((%1) + 0), R_VSRC((%2) + 0), ((%2) + 2)
    R4_V_ADD_F32_E32     ((%1) + 1), R_VSRC((%2) + 1), ((%2) + 3)
    R4_V_SUB_F32_E32     ((%1) + 2), R_VSRC((%2) + 0), ((%2) + 2)
    R4_V_SUB_F32_E32     ((%1) + 3), R_VSRC((%2) + 1), ((%2) + 3)
    N80_FWHT_DPP_STAGE   %1, %2, %3, 0x00B1, 1
    N80_FWHT_DPP_STAGE   %1, %2, %3, 0x004E, 2
    N80_FWHT_DPP_STAGE   %1, %2, %3, 0x0164, 4
    N80_FWHT_DPP_STAGE   %1, %2, %3, 0x0168, 8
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

; STQ TENSOR_CORE_PERM -> gfx1201 WMMA 16x16 fragment
%macro N80_W_TRANSPOSE_G12 9        ; v_dst, v_p0, v_p1, v_p2, v_p3, v_tmp4, v_perm_w, s_q0, s_q1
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

%macro SPEC1_DEC_PAIR_SCALED 3      ; v_dst, v_cw0, v_cw1
    R4_V_AND_B32_E32     78, 35, %2
    R4_V_AND_B32_E32     79, 35, %3
    R4_V_MUL_U32_U24_E32 80, 65, 78
    R4_V_MUL_U32_U24_E32 81, 65, 79
    R4_V_MUL_U32_U24_E32 78, 64, 78
    R4_V_MUL_U32_U24_E32 79, 64, 79
    R4_V_LSHL_ADD_U32    78, R_VSRC(80), R_IMM(16), R_VSRC(78)
    R4_V_LSHL_ADD_U32    79, R_VSRC(81), R_IMM(16), R_VSRC(79)
    R4_V_AND_B32_E32     80, 34, 78
    R4_V_AND_B32_E32     81, 34, 79
    R4_V_ADD_F16_LO_E32  %1, 80
    R4_V_ADD_F16_HI_E32  %1, 81
    N80_V_PK_MUL_F16     %1, R_VSRC(%1), R_VSRC(66)
%endmacro

%macro SPEC1_N80_KTILE 3            ; kt_idx (0..3), v_wA, v_wB
    %assign _xrd (60 + (%1))
%if (%1) < 3
    R4_S_WAIT_LOADCNT    2
%else
    R4_S_WAIT_LOADCNT    0
%endif

    R4_DS_BPERMUTE_B32   70, 4, %2
    R4_DS_BPERMUTE_B32   73, 4, %3
    R4_DS_BPERMUTE_B32   71, 5, %2
    R4_DS_BPERMUTE_B32   74, 5, %3
    R4_DS_BPERMUTE_B32   72, 6, %2
    R4_DS_BPERMUTE_B32   75, 6, %3
    R4_S_WAIT_DSCNT      0

    R4_S_MOV_B32         S_VCC_LO, 56
    R4_V_CNDMASK_B32_E32 70, R_VSRC(70), 73
    R4_S_MOV_B32         S_VCC_LO, 57
    R4_V_CNDMASK_B32_E32 71, R_VSRC(71), 74
    R4_S_MOV_B32         S_VCC_LO, 58
    R4_V_CNDMASK_B32_E32 72, R_VSRC(72), 75

%if (%1) < 2
    R4_GLOBAL_LOAD_B32   %2, 2, 6, 0
    R4_GLOBAL_LOAD_B32   %3, 3, 6, 0
    R4_S_ADD_CO_U32      6, 6, 22
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
%endif

    R4_V_ALIGNBIT_B32    73, R_VSRC(71), R_VSRC(70), R_VSRC(7)
    R4_V_ALIGNBIT_B32    74, R_VSRC(72), R_VSRC(71), R_VSRC(7)

    ; Unpack 8 SPEC1 n=80 codewords (shifts 35, 30, 25, 20, 15, 10, 5, 0)
    R4_V_LSHRREV_B32_E32 76, R_IMM(3),  74
    R4_V_ALIGNBIT_B32    77, R_VSRC(74), R_VSRC(73), R_IMM(30)
    SPEC1_DEC_PAIR_SCALED 70, 76, 77

    R4_V_ALIGNBIT_B32    76, R_VSRC(74), R_VSRC(73), R_IMM(25)
    R4_V_ALIGNBIT_B32    77, R_VSRC(74), R_VSRC(73), R_IMM(20)
    SPEC1_DEC_PAIR_SCALED 71, 76, 77

    R4_V_LSHRREV_B32_E32 76, R_IMM(15), 73
    R4_V_LSHRREV_B32_E32 77, R_IMM(10), 73
    SPEC1_DEC_PAIR_SCALED 72, 76, 77

    R4_V_LSHRREV_B32_E32 76, R_IMM(5),  73
    SPEC1_DEC_PAIR_SCALED 75, 76, 73

    R4_DS_LOAD_B128      44, _xrd, 0
    N80_W_TRANSPOSE_G12  40, 70, 71, 72, 75, 76, 54, 62, 63

    R4_S_CMP_LT_U32      R_IMM(1), 43
    R4_S_CBRANCH_SCC0    %%mt0_only

    R4_DS_LOAD_B128      48, _xrd, 2048
    N80_V_WMMA_F32_16X16X16_F16 8,  R_VSRC(40), R_VSRC(44), R_VSRC(8)
    R4_S_WAIT_DSCNT      0

    R4_S_CMP_LT_U32      R_IMM(2), 43
    R4_S_CBRANCH_SCC0    %%mt1_last

    R4_DS_LOAD_B128      44, _xrd, 4096
    N80_V_WMMA_F32_16X16X16_F16 16, R_VSRC(40), R_VSRC(48), R_VSRC(16)
    R4_S_WAIT_DSCNT      0

    R4_S_CMP_LT_U32      R_IMM(3), 43
    R4_S_CBRANCH_SCC0    %%mt2_last

    R4_DS_LOAD_B128      48, _xrd, 6144
    N80_V_WMMA_F32_16X16X16_F16 24, R_VSRC(40), R_VSRC(44), R_VSRC(24)
    R4_S_WAIT_DSCNT      0
    N80_V_WMMA_F32_16X16X16_F16 32, R_VSRC(40), R_VSRC(48), R_VSRC(32)
    R4_S_BRANCH          %%kt_done

%%mt0_only:
    N80_V_WMMA_F32_16X16X16_F16 8,  R_VSRC(40), R_VSRC(44), R_VSRC(8)
    R4_S_BRANCH          %%kt_done
%%mt1_last:
    N80_V_WMMA_F32_16X16X16_F16 16, R_VSRC(40), R_VSRC(48), R_VSRC(16)
    R4_S_BRANCH          %%kt_done
%%mt2_last:
    N80_V_WMMA_F32_16X16X16_F16 24, R_VSRC(40), R_VSRC(44), R_VSRC(24)
%%kt_done:
%endmacro

    R4_S_MOV_B32         2,  S_TTMP9
    R4_S_LOAD_B256       4,  0, 0
    R4_S_LOAD_B256       12, 0, 32
    R4_S_LOAD_B128       48, 0, 64
    R4_S_LOAD_B64        44, 0, 80
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32         20, 12
    R4_S_MOV_B32         21, 13
    R4_S_MOV_B32         23, 14
    R4_S_MOV_B32         25, 15
    R4_S_MOV_B32         26, 16
    R4_S_MOV_B32         27, 17
    R4_S_MOV_B32         37, 18
    R4_S_MOV_B32         38, 19
    R4_S_MOV_B32         33, 48
    R4_S_MOV_B32         34, 49
    R4_S_MOV_B32         35, 50
    R4_S_MOV_B32         36, 51

    R4_S_CMP_EQ_U32      25, R_IMM(0)
    R4_S_CBRANCH_SCC0    .have_yrs
    R4_S_LSHL_B32        25, 20, R_IMM(2)
.have_yrs:
    R4_S_CMP_EQ_U32      27, R_IMM(0)
    R4_S_CBRANCH_SCC0    .have_G
    R4_S_MOV_B32         27, R_IMM(1)
.have_G:
    R4_S_CMP_EQ_U32      37, R_IMM(0)
    R4_S_CBRANCH_SCC0    .have_sk
    R4_S_MOV_B32         37, R_IMM(1)
.have_sk:
    R4_S_CMP_EQ_U32      33, R_IMM(0)
    R4_S_CBRANCH_SCC0    .have_mult
    R4_S_MOV_B32_LIT     33, 0x8000387B             ; SPEC1 n=80 w15 mult
.have_mult:
    R4_S_MOV_B32_LIT     64, 0xFFFF
    R4_S_AND_B32         64, 33, 64
    R4_S_LSHR_B32        65, 33, R_IMM(16)
    R4_S_CMP_EQ_U32      34, R_IMM(0)
    R4_S_CBRANCH_SCC0    .have_mask
    R4_S_MOV_B32_LIT     34, 0x8FE08FF7             ; SPEC1 n=80 w15 mask
.have_mask:
    R4_S_CMP_EQ_U32      35, R_IMM(0)
    R4_S_CBRANCH_SCC0    .have_wmask
    R4_S_MOV_B32_LIT     35, STQ_WIN_W15_MASK
.have_wmask:
    R4_S_CMP_EQ_U32      44, R_IMM(0)
    R4_S_CBRANCH_SCC0    .have_xrs
    R4_S_LSHL_B32        44, 21, R_IMM(1)
.have_xrs:
    R4_S_CMP_EQ_U32      45, R_IMM(0)
    R4_S_CBRANCH_SCC0    .have_xgs
    R4_S_MUL_I32         45, 23, 44
.have_xgs:

    ; Decode tgid -> nb (s15), bm (s40), split_id (s39), g (s41)
    R4_S_LSHR_B32        46, 20, R_IMM(7)
    R4_S_MOV_B32         47, R_IMM(0)
    R4_S_MOV_B32         15, 2
.div_nb:
    R4_S_CMP_LT_U32      15, 46
    R4_S_CBRANCH_SCC1    .div_nb_done
    R4_S_SUB_CO_U32      15, 15, 46
    R4_S_ADD_CO_U32      47, 47, R_IMM(1)
    R4_S_BRANCH          .div_nb
.div_nb_done:

    R4_S_ADD_CO_U32      46, 23, R_IMM(63)
    R4_S_LSHR_B32        46, 46, R_IMM(6)
    R4_S_MOV_B32         48, R_IMM(0)
    R4_S_MOV_B32         40, 47
.div_bm:
    R4_S_CMP_LT_U32      40, 46
    R4_S_CBRANCH_SCC1    .div_bm_done
    R4_S_SUB_CO_U32      40, 40, 46
    R4_S_ADD_CO_U32      48, 48, R_IMM(1)
    R4_S_BRANCH          .div_bm
.div_bm_done:

    R4_S_MOV_B32         41, R_IMM(0)
    R4_S_MOV_B32         39, 48
.div_sk:
    R4_S_CMP_LT_U32      39, 37
    R4_S_CBRANCH_SCC1    .div_sk_done
    R4_S_SUB_CO_U32      39, 39, 37
    R4_S_ADD_CO_U32      41, 41, R_IMM(1)
    R4_S_BRANCH          .div_sk
.div_sk_done:

    R4_S_LSHL_B32        42, 40, R_IMM(6)
    R4_S_SUB_CO_U32      30, 23, 42
    R4_S_CMP_LT_U32      30, R_IMM(64)
    R4_S_CBRANCH_SCC1    .tok_clamped
    R4_S_MOV_B32         30, R_IMM(64)
.tok_clamped:
    R4_S_ADD_CO_U32      43, 30, R_IMM(15)
    R4_S_LSHR_B32        43, 43, R_IMM(4)

    R4_S_LSHR_B32        46, 21, R_IMM(6)
    R4_S_MOV_B32         17, R_IMM(0)
.div_kc:
    R4_S_CMP_LT_U32      46, 37
    R4_S_CBRANCH_SCC1    .div_kc_done
    R4_S_SUB_CO_U32      46, 46, 37
    R4_S_ADD_CO_U32      17, 17, R_IMM(1)
    R4_S_BRANCH          .div_kc
.div_kc_done:
    R4_S_MUL_I32         49, 39, 17

    R4_V_AND_B32_E32     1,  R_IMM(31), 0
    R4_V_LSHRREV_B32_E32 70, R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 16, 70

    ; Advance trellis ptr (tile = 160 B)
    R4_S_LSHR_B32        50, 21, R_IMM(4)
    R4_S_LSHR_B32        51, 20, R_IMM(4)
    R4_S_MUL_I32         52, 50, 51
    R4_S_MUL_I32         52, 41, 52

    R4_S_LSHL_B32        53, 15, R_IMM(3)
    R4_S_ADD_CO_U32      53, 53, 16
    R4_S_LSHL_B32        54, 49, R_IMM(2)
    R4_S_MOV_B32_LIT     55, 160

    R4_S_CMP_EQ_U32      36, R_IMM(0)
    R4_S_CBRANCH_SCC0    .pm_stride

    R4_S_MUL_I32         22, 51, 55
    R4_S_MUL_I32         46, 54, 51
    R4_S_ADD_CO_U32      46, 46, 53
    R4_S_ADD_CO_U32      52, 52, 46
    R4_S_BRANCH          .add_t_off

.pm_stride:
    R4_S_LSHL_B32        22, 55, R_IMM(1)
    R4_S_LSHR_B32        46, 53, R_IMM(1)
    R4_S_MUL_I32         46, 46, 50
    R4_S_ADD_CO_U32      46, 46, 54
    R4_S_LSHL_B32        46, 46, R_IMM(1)
    R4_S_AND_B32         47, 53, R_IMM(1)
    R4_S_OR_B32          46, 46, 47
    R4_S_ADD_CO_U32      52, 52, 46

.add_t_off:
    R4_S_MUL_I32         46, 52, 55
    R4_S_MUL_HI_U32      47, 52, 55
    R4_S_ADD_CO_U32      6,  6,  46
    R4_S_ADD_CO_CI_U32   7,  7,  47

    R4_S_MUL_I32         46, 41, 45
    R4_S_MUL_HI_U32      47, 41, 45
    R4_S_ADD_CO_U32      8,  8,  46
    R4_S_ADD_CO_CI_U32   9,  9,  47
    R4_S_MUL_I32         46, 42, 44
    R4_S_MUL_HI_U32      47, 42, 44
    R4_S_ADD_CO_U32      8,  8,  46
    R4_S_ADD_CO_CI_U32   9,  9,  47
    R4_S_LSHL_B32        46, 49, R_IMM(7)
    R4_S_ADD_CO_U32      8,  8,  46
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)

    R4_S_LSHL_B32        46, 20, R_IMM(1)
    R4_S_MUL_I32         47, 41, 46
    R4_S_MUL_HI_U32      48, 41, 46
    R4_S_ADD_CO_U32      10, 10, 47
    R4_S_ADD_CO_CI_U32   11, 11, 48
    R4_S_LSHL_B32        46, 15, R_IMM(8)
    R4_S_ADD_CO_U32      10, 10, 46
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

    ; Precompute static bit-window for n=80 (W=40)
    R4_V_LSHLREV_B32_E32 2,  R_IMM(2), 1
    R4_V_ADD_NC_U32_E32  3,  R_IMM(32), 1
    R4_V_MIN_U32_E32     3,  R_IMM(39), 3
    R4_V_LSHLREV_B32_E32 3,  R_IMM(2), 3

    R4_V_ADD_NC_U32_E32  70, R_IMM(1), 1
    R4_V_MUL_LO_U32      70, R_VSRC(70), R_IMM(40)  ; end = (lane + 1) * 40
    R4_V_SUB_NC_U32_E32  7,  R_IMM(0), 70
    R4_V_AND_B32_E32     7,  R_IMM(31), 7           ; s
    R4_V_ADD_NC_U32_E32  4,  R_NEG(1), 70
    R4_V_LSHRREV_B32_E32 4,  R_IMM(5), 4            ; last
    R4_V_MOV_B32_E32     71, R_IMM(39)
    R4_V_ADD_NC_U32_E32  5,  R_NEG(1), 4
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 4
    R4_V_CNDMASK_B32_E32 5,  R_VSRC(5), 71          ; prev1
    R4_V_ADD_NC_U32_E32  6,  R_NEG(1), 5
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 5
    R4_V_CNDMASK_B32_E32 6,  R_VSRC(6), 71          ; prev2

    R4_V_CMP_LE_U32_E32  R_IMM(32), 4
    R4_S_MOV_B32         56, S_VCC_LO
    R4_V_CMP_LE_U32_E32  R_IMM(32), 5
    R4_S_MOV_B32         57, S_VCC_LO
    R4_V_CMP_LE_U32_E32  R_IMM(32), 6
    R4_S_MOV_B32         58, S_VCC_LO
    R4_V_AND_B32_E32     4,  R_IMM(31), 4
    R4_V_AND_B32_E32     5,  R_IMM(31), 5
    R4_V_AND_B32_E32     6,  R_IMM(31), 6
    R4_V_LSHLREV_B32_E32 4,  R_IMM(2), 4
    R4_V_LSHLREV_B32_E32 5,  R_IMM(2), 5
    R4_V_LSHLREV_B32_E32 6,  R_IMM(2), 6

    ; v54 = (4*(lane&7) + 2*(lane>>4) + ((lane>>3)&1)) * 4
    R4_V_AND_B32_E32     54, R_IMM(7), 1
    R4_V_LSHLREV_B32_E32 54, R_IMM(2), 54
    R4_V_LSHRREV_B32_E32 70, R_IMM(4), 1
    R4_V_LSHLREV_B32_E32 70, R_IMM(1), 70
    R4_V_ADD_NC_U32_E32  54, R_VSRC(54), 70
    R4_V_LSHRREV_B32_E32 70, R_IMM(3), 1
    R4_V_AND_B32_E32     70, R_IMM(1), 70
    R4_V_ADD_NC_U32_E32  54, R_VSRC(54), 70
    R4_V_LSHLREV_B32_E32 54, R_IMM(2), 54

    R4_V_LSHRREV_B32_E32 58, R_IMM(3), 0
    R4_V_ADD_NC_U32_E32  59, R_IMM(32), 58
    R4_V_AND_B32_E32     70, R_IMM(7), 0
    R4_V_MUL_LO_U32      56, R_VSRC(58), 44
    R4_V_LSHLREV_B32_E32 71, R_IMM(4), 70
    R4_V_ADD_NC_U32_E32  56, R_VSRC(56), 71
    R4_S_LSHL_B32        46, 44, R_IMM(5)
    R4_V_ADD_NC_U32_E32  57, 46, 56

    R4_V_AND_B32_E32     71, R_IMM(7), 58
    R4_V_XOR_B32_E32     71, R_VSRC(70), 71
    R4_V_LSHLREV_B32_E32 71, R_IMM(4), 71
    R4_V_LSHLREV_B32_E32 55, R_IMM(7), 58
    R4_V_ADD_NC_U32_E32  55, R_VSRC(55), 71

    R4_V_AND_B32_E32     70, R_IMM(15), 1
    R4_V_LSHLREV_B32_E32 70, R_IMM(7), 70
    R4_V_AND_B32_E32     71, R_IMM(7), 1
    R4_V_LSHRREV_B32_E32 72, R_IMM(4), 1
%assign _k 0
%rep 4
    R4_V_ADD_NC_U32_E32  (60 + _k), R_IMM(_k * 2), 72
    R4_V_XOR_B32_E32     (60 + _k), R_VSRC(60 + _k), 71
    R4_V_LSHLREV_B32_E32 (60 + _k), R_IMM(4), (60 + _k)
    R4_V_ADD_NC_U32_E32  (60 + _k), R_VSRC(70), (60 + _k)
%assign _k (_k + 1)
%endrep

    R4_V_AND_B32_E32     68, R_IMM(15), 1
    R4_V_LSHLREV_B32_E32 68, R_IMM(9), 68
    R4_S_LSHL_B32        46, 16, R_IMM(6)
    R4_V_ADD_NC_U32_E32  68, 46, 68
    R4_V_LSHLREV_B32_E32 70, R_IMM(5), 72
    R4_V_ADD_NC_U32_E32  68, R_VSRC(68), 70

    R4_V_XOR_B32_E32     67, R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 67, R_IMM(2), 67

    R4_V_MOV_B32_LIT     64, STQ_PERM_LO
    R4_V_MOV_B32_LIT     65, STQ_PERM_HI
    R4_V_MOV_B32_LIT     66, STQ_SCALE_PK_F16
    R4_S_MOV_B32_LIT     62, 0xAAAAAAAA
    R4_S_MOV_B32_LIT     63, 0xCCCCCCCC
    R4_S_MOV_B32_LIT     29, 128

    R4_V_CMP_GT_U32_E32  30, 58
    R4_S_MOV_B32         59, S_VCC_LO
    R4_V_CMP_GT_U32_E32  30, 59
    R4_S_MOV_B32         60, S_VCC_LO

%assign _r 8
%rep 32
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    R4_S_MOV_B32         24, R_IMM(0)

.kc_loop:
    R4_S_CMP_EQ_U32      30, R_IMM(64)
    R4_S_CBRANCH_SCC0    .x_load_partial

    R4_GLOBAL_LOAD_B128  92, 56, 8, 0
    R4_GLOBAL_LOAD_B128  88, 57, 8, 0
    R4_GLOBAL_LOAD_B32   52, 2,  6, 0
    R4_GLOBAL_LOAD_B32   53, 3,  6, 0
    R4_S_ADD_CO_U32      6,  6,  22
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_GLOBAL_LOAD_B32   82, 2,  6, 0
    R4_GLOBAL_LOAD_B32   83, 3,  6, 0
    R4_S_ADD_CO_U32      6,  6,  22
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_S_WAIT_LOADCNT    4
    R4_DS_STORE_B128     55, 92, 0
    R4_DS_STORE_B128     55, 88, 4096
    R4_S_BRANCH          .x_store_sync

.x_load_partial:
    R4_V_MOV_B32_E32     92, R_IMM(0)
    R4_V_MOV_B32_E32     93, R_IMM(0)
    R4_V_MOV_B32_E32     94, R_IMM(0)
    R4_V_MOV_B32_E32     95, R_IMM(0)
    R4_S_AND_SAVEEXEC_B32 46, 59
    R4_GLOBAL_LOAD_B128  92, 56, 8, 0
    R4_S_MOV_B32         S_EXEC_LO, 46

    R4_S_CMP_LT_U32      R_IMM(32), 30
    R4_S_CBRANCH_SCC0    .x_part_no_b
    R4_V_MOV_B32_E32     88, R_IMM(0)
    R4_V_MOV_B32_E32     89, R_IMM(0)
    R4_V_MOV_B32_E32     90, R_IMM(0)
    R4_V_MOV_B32_E32     91, R_IMM(0)
    R4_S_AND_SAVEEXEC_B32 46, 60
    R4_GLOBAL_LOAD_B128  88, 57, 8, 0
    R4_S_MOV_B32         S_EXEC_LO, 46
.x_part_no_b:
    R4_S_WAIT_LOADCNT    0
    R4_DS_STORE_B128     55, 92, 0
    R4_S_CMP_LT_U32      R_IMM(32), 30
    R4_S_CBRANCH_SCC0    .x_part_pf
    R4_DS_STORE_B128     55, 88, 4096
.x_part_pf:
    R4_GLOBAL_LOAD_B32   52, 2,  6, 0
    R4_GLOBAL_LOAD_B32   53, 3,  6, 0
    R4_S_ADD_CO_U32      6,  6,  22
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_GLOBAL_LOAD_B32   82, 2,  6, 0
    R4_GLOBAL_LOAD_B32   83, 3,  6, 0
    R4_S_ADD_CO_U32      6,  6,  22
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)

.x_store_sync:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_S_ADD_CO_U32      8,  8,  29
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)

    SPEC1_N80_KTILE      0, 52, 53
    SPEC1_N80_KTILE      1, 82, 83
    SPEC1_N80_KTILE      2, 52, 53
    SPEC1_N80_KTILE      3, 82, 83

    R4_S_BARRIER
    R4_S_ADD_CO_U32      24, 24, R_IMM(1)
    R4_S_CMP_LT_U32      24, 17
    R4_S_CBRANCH_SCC1    .kc_loop

    R4_V_LSHLREV_B32_E32 70, R_IMM(3), 1
    R4_GLOBAL_LOAD_B64   84, 70, 10, 0
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHRREV_B32_E32 86, R_IMM(16), 84
    R4_V_LSHRREV_B32_E32 87, R_IMM(16), 85
    R4_V_CVT_F32_F16_E32 84, R_VSRC(84)
    R4_V_CVT_F32_F16_E32 86, R_VSRC(86)
    R4_V_CVT_F32_F16_E32 85, R_VSRC(85)
    R4_V_CVT_F32_F16_E32 87, R_VSRC(87)

    R4_S_MOV_B32_LIT     46, STQ_HAD_SCALE_F32
    R4_V_MUL_F32_E32     84, 46, 84
    R4_V_MUL_F32_E32     70, 46, 86
    R4_V_MUL_F32_E32     86, 46, 85
    R4_V_MOV_B32_E32     85, R_VSRC(70)
    R4_V_MUL_F32_E32     87, 46, 87

    R4_S_MUL_I32         46, 39, 38
    R4_S_MUL_HI_U32      47, 39, 38
    R4_S_ADD_CO_U32      4,  4,  46
    R4_S_ADD_CO_CI_U32   5,  5,  47
    R4_S_MUL_I32         46, 41, 26
    R4_S_MUL_HI_U32      47, 41, 26
    R4_S_ADD_CO_U32      4,  4,  46
    R4_S_ADD_CO_CI_U32   5,  5,  47
    R4_S_MUL_I32         46, 42, 25
    R4_S_MUL_HI_U32      47, 42, 25
    R4_S_ADD_CO_U32      4,  4,  46
    R4_S_ADD_CO_CI_U32   5,  5,  47
    R4_S_LSHL_B32        46, 15, R_IMM(9)
    R4_S_ADD_CO_U32      4,  4,  46
    R4_S_ADD_CO_CI_U32   5,  5,  R_IMM(0)

    R4_V_LSHLREV_B32_E32 69, R_IMM(4), 1
    R4_S_LSHL_B32        46, 16, R_IMM(9)
    R4_V_ADD_NC_U32_E32  79, 46, 69

%macro EPILOGUE_MT 1
    R4_S_CMP_LT_U32      R_IMM(%1), 43
    R4_S_CBRANCH_SCC0    .done

    R4_DS_STORE_B128     68, (8 + (%1) * 8 + 0), 0
    R4_DS_STORE_B128     68, (8 + (%1) * 8 + 4), 16
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_S_ADD_CO_U32      48, 16, R_IMM((%1) * 16)
    R4_S_CMP_LT_U32      48, 30
    R4_S_CBRANCH_SCC0    %%skip_ta

    R4_DS_LOAD_B128      70, 79, 0
    R4_S_WAIT_DSCNT      0
    N80_FWHT128          70, 88, 1, 67
    R4_V_MUL_F32_E32     70, R_VSRC(70), 84
    R4_V_MUL_F32_E32     71, R_VSRC(71), 85
    R4_V_MUL_F32_E32     72, R_VSRC(72), 86
    R4_V_MUL_F32_E32     73, R_VSRC(73), 87

    R4_S_MUL_I32         46, 48, 25
    R4_S_MUL_HI_U32      47, 48, 25
    R4_S_ADD_CO_U32      50, 4,  46
    R4_S_ADD_CO_CI_U32   51, 5,  47
    R4_GLOBAL_STORE_B128 69, 70, 50, 0
%%skip_ta:

    R4_S_ADD_CO_U32      48, 16, R_IMM((%1) * 16 + 8)
    R4_S_CMP_LT_U32      48, 30
    R4_S_CBRANCH_SCC0    %%skip_tb

    R4_DS_LOAD_B128      70, 79, 4096
    R4_S_WAIT_DSCNT      0
    N80_FWHT128          70, 88, 1, 67
    R4_V_MUL_F32_E32     70, R_VSRC(70), 84
    R4_V_MUL_F32_E32     71, R_VSRC(71), 85
    R4_V_MUL_F32_E32     72, R_VSRC(72), 86
    R4_V_MUL_F32_E32     73, R_VSRC(73), 87

    R4_S_MUL_I32         46, 48, 25
    R4_S_MUL_HI_U32      47, 48, 25
    R4_S_ADD_CO_U32      50, 4,  46
    R4_S_ADD_CO_CI_U32   51, 5,  47
    R4_GLOBAL_STORE_B128 69, 70, 50, 0
%%skip_tb:
%if (%1) < 3
    R4_S_BARRIER
%endif
%endmacro

    EPILOGUE_MT          0
    EPILOGUE_MT          1
    EPILOGUE_MT          2
    EPILOGUE_MT          3

.done:
    R4_S_ENDPGM
