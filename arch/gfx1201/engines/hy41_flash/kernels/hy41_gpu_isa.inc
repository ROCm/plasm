; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/hy41_flash/kernels/hy41_gpu_isa.inc
; Shared RDNA4 (gfx1201) ISA macros and constants for Hy4.1-Flash kernels.
; Every encoding translates cleanly to gfx1151 via plasm_isa.py.
; ============================================================================

%ifndef HY41_GPU_ISA_INC
%define HY41_GPU_ISA_INC

; --- Hy4.1-Flash FP32 constants ---
%define HY41_RMS_EPS_F32        0x3727C5AC  ; 1e-5f
%define HY41_HC_EPS_F32         0x358637BD  ; 1e-6f
%define HY41_HC_MAG_F32         0x40000000  ; 2.0f
%define HY41_ENGRAM_EPS_F32     0x34000000  ; 2^-23 = 1.1920929e-7f (std.math.floatEps(f32))
%define HY41_INV_SQRT_3072      0x3C93CD3A  ; 1.0 / sqrt(3072.0) = 0.018042196f
%define HY41_INV_3072           0x39AAAB00  ; approx; exact = 0x39AAAAAB
%define HY41_INV_3072_EXACT     0x39AAAAAB  ; 1.0 / 3072.0f
%define HY41_INV_12288_EXACT    0x38AAAAAB  ; 1.0 / 12288.0f
%define HY41_INV_1024_EXACT     0x3A800000  ; 1.0 / 1024.0f
%define HY41_INV_512_EXACT      0x3B000000  ; 1.0 / 512.0f
%define HY41_INV_128_EXACT      0x3C000000  ; 1.0 / 128.0f
%define HY41_INV_96_EXACT       0x3C2AAAAB  ; 1.0 / 96.0f
%define HY41_ATTN_SCALE_F32     0x3D800000  ; 1.0 / sqrt(256.0) = 0.0625f
%define HY41_IDX_WSCALE_F32     0x3CB504F3  ; 1.0 / sqrt(2048.0) = 0.022097087f
%define HY41_ROUTED_SCALE_F32   0x407FDF3B  ; 3.998f
%define HY41_ROUTE_EPS_F32      0x1E3CE508  ; 1e-20f
%define HY41_LOG2_E             0x3FB8AA3B  ; log2(e)
%define HY41_NEG_LOG2_E         0xBFB8AA3B  ; -log2(e)
%define HY41_NEG_INF            0xFF800000  ; -inf
%define HY41_POS_INF            0x7F800000  ; +inf

; 3-term Cody-Waite 2*pi constants (exact up to 1M context)
%define HY41_TWOPI_P0_NEG       0xC0C90000  ; -6.28125f
%define HY41_TWOPI_P1_NEG       0xBAFDA000  ; -0.0019350051879882812f
%define HY41_TWOPI_P2_NEG       0xB4A22169  ; -3.019915979507e-7f

; --- Extra verified RDNA4 encodings ---
%macro R4_V_SQRT_F32_E32 2
    dd (0x7E006600 | (((%1) & 0xFF) << 17) | ((%2) & 0x1FF))
%endmacro

%macro R4_V_NOT_B32_E32 2
    dd (0x7E006E00 | (((%1) & 0xFF) << 17) | ((%2) & 0x1FF))
%endmacro

%macro R4_V_AND_B32_LIT 3
    dd ((0x1B << 25) | (((%1) & 0xFF) << 17) | (((%3) & 0xFF) << 9) | 0xFF)
    dd (%2)
%endmacro

%macro R4_V_OR_B32_LIT 3
    dd ((0x1C << 25) | (((%1) & 0xFF) << 17) | (((%3) & 0xFF) << 9) | 0xFF)
    dd (%2)
%endmacro

%macro R4_V_XOR_B32_LIT 3
    dd ((0x1D << 25) | (((%1) & 0xFF) << 17) | (((%3) & 0xFF) << 9) | 0xFF)
    dd (%2)
%endmacro

%macro R4_V_ADD_NC_U32_LIT 3
    dd ((0x25 << 25) | (((%1) & 0xFF) << 17) | (((%3) & 0xFF) << 9) | 0xFF)
    dd (%2)
%endmacro

%macro R4_V_MIN_NUM_F32_LIT 3
    dd ((0x15 << 25) | (((%1) & 0xFF) << 17) | (((%3) & 0xFF) << 9) | 0xFF)
    dd (%2)
%endmacro

%macro R4_V_MAX_NUM_F32_LIT 3
    dd ((0x16 << 25) | (((%1) & 0xFF) << 17) | (((%3) & 0xFF) << 9) | 0xFF)
    dd (%2)
%endmacro

%macro R4_V_CMP_EQ_F32_E32 2
    dd (0x7C240000 | (((%2) & 0xFF) << 9) | ((%1) & 0x1FF))
%endmacro

%macro R4_V_CMP_LE_F32_E32 2
    dd (0x7C260000 | (((%2) & 0xFF) << 9) | ((%1) & 0x1FF))
%endmacro

%macro R4_V_CMP_GE_F32_E32 2
    dd (0x7C2C0000 | (((%2) & 0xFF) << 9) | ((%1) & 0x1FF))
%endmacro

%macro R4_V_CMP_U_F32_E32 2
    dd (0x7C300000 | (((%2) & 0xFF) << 9) | ((%1) & 0x1FF))
%endmacro

%macro R4_V_CMP_LT_I32_E32 2
    dd (0x7C820000 | (((%2) & 0xFF) << 9) | ((%1) & 0x1FF))
%endmacro

%macro R4_V_CMP_GT_I32_E32 2
    dd (0x7C880000 | (((%2) & 0xFF) << 9) | ((%1) & 0x1FF))
%endmacro

%macro R4_V_CMP_GE_I32_E32 2
    dd (0x7C8C0000 | (((%2) & 0xFF) << 9) | ((%1) & 0x1FF))
%endmacro

%macro R4_V_FMA_F32_LIT1 4
    dd (0xD6130000 | ((%1) & 0xFF))
    dd ((((%4) & 0x1FF) << 18) | (0xFF << 9) | ((%2) & 0x1FF))
    dd (%3)
%endmacro

%macro R4_S_MUL_HI_U32 3
    dd (0x96800000 | (((%1) & 0x7F) << 16) | (((%3) & 0xFF) << 8) | ((%2) & 0xFF))
%endmacro

%macro R4_S_ADD_CO_U32_LIT 3
    dd (0x8000FF00 | (((%1) & 0x7F) << 16) | ((%2) & 0xFF))
    dd (%3)
%endmacro

%macro R4_S_SUB_CO_U32_LIT 3
    dd (0x8080FF00 | (((%1) & 0x7F) << 16) | ((%2) & 0xFF))
    dd (%3)
%endmacro

%macro R4_S_XOR_B32_LIT 3
    dd (0x8D00FF00 | (((%1) & 0x7F) << 16) | ((%2) & 0xFF))
    dd (%3)
%endmacro

%macro R4_S_MIN_U32 3
    dd (0x89800000 | (((%1) & 0x7F) << 16) | (((%3) & 0xFF) << 8) | ((%2) & 0xFF))
%endmacro

%macro R4_S_MAX_U32 3
    dd (0x8A800000 | (((%1) & 0x7F) << 16) | (((%3) & 0xFF) << 8) | ((%2) & 0xFF))
%endmacro

%macro R4_S_CMP_LG_U32 2
    dd (0xBF070000 | (((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro R4_S_CMP_GT_U32 2
    dd (0xBF080000 | (((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro R4_S_CMP_LE_U32 2
    dd (0xBF0B0000 | (((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro R4_S_CMP_GE_I32 2
    dd (0xBF030000 | (((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro R4_S_CMP_LT_I32 2
    dd (0xBF040000 | (((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro R4_S_ASHR_I32 3
    dd (0x86000000 | (((%1) & 0x7F) << 16) | (((%3) & 0xFF) << 8) | ((%2) & 0xFF))
%endmacro

%macro R4_S_BCNT1_I32_B32 2
    dd (0xBE801800 | (((%1) & 0x7F) << 16) | ((%2) & 0xFF))
%endmacro

%macro R4_V_MBCNT_LO_U32_ZERO 2
    dd (0xD71F0000 | ((%1) & 0xFF))
    dd (0x00010000 | ((%2) & 0x1FF))
%endmacro

%macro R4_DS_ADD_U32 3
    dd (0xD8000000 | ((%3) & 0xFFFF))
    dd ((((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro R4_GLOBAL_STORE_B64 4
    dd (0xEE06C000 | ((%3) & 0x7F))
    dd (((%2) & 0xFF) << 23)
    dd ((((%4) & 0xFFFFFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro R4_GLOBAL_STORE_B128 4
    dd (0xEE074000 | ((%3) & 0x7F))
    dd (((%2) & 0xFF) << 23)
    dd ((((%4) & 0xFFFFFF) << 8) | ((%1) & 0xFF))
%endmacro

; --- 24-bit unsigned scalar division: s_q = s_num / s_den, s_r = s_num % s_den ---
; Clobbers s_cnt, s_tmp.
%macro HY41_SDIV24 6                ; s_q, s_r, s_num, s_den, s_cnt, s_tmp
    R4_S_MOV_B32         %1, R_IMM(0)
    R4_S_MOV_B32         %2, R_IMM(0)
    R4_S_MOV_B32         %5, R_IMM(23)
%%lp:
    R4_S_LSHL_B32        %2, %2, R_IMM(1)
    R4_S_LSHR_B32        %6, %3, %5
    R4_S_AND_B32         %6, %6, R_IMM(1)
    R4_S_OR_B32          %2, %2, %6
    R4_S_CMP_GE_U32      %2, %4
    R4_S_CBRANCH_SCC0    %%nosub
    R4_S_SUB_CO_U32      %2, %2, %4
    R4_S_LSHL_B32        %6, R_IMM(1), %5
    R4_S_OR_B32          %1, %1, %6
%%nosub:
    R4_S_CMP_EQ_U32      %5, R_IMM(0)
    R4_S_CBRANCH_SCC1    %%done
    R4_S_SUB_CO_U32      %5, %5, R_IMM(1)
    R4_S_BRANCH          %%lp
%%done:
%endmacro

; --- Refined rcp(d) and rsqrt(x) ---
%macro HY41_RCP_NR_F32 3            ; v_r, v_d, v_tmp
    R4_V_RCP_F32_E32     %1, R_VSRC(%2)
    R4_V_MUL_F32_E32     %3, R_VSRC(%2), %1
    R4_V_SUB_F32_E32     %3, R_F2, %3
    R4_V_MUL_F32_E32     %1, R_VSRC(%1), %3
%endmacro

%macro HY41_RSQ_NR_F32 4            ; v_r, v_x, v_tmp0, v_tmp1
    R4_V_RSQ_F32_E32     %1, R_VSRC(%2)
    R4_V_MUL_F32_E32     %3, R_F05, %2
    R4_V_MUL_F32_E32     %4, R_VSRC(%1), %1
    R4_V_MUL_F32_E32     %3, R_VSRC(%3), %4
    R4_V_MOV_B32_LIT     %4, 0x3FC00000
    R4_V_SUB_F32_E32     %3, R_VSRC(%4), %3
    R4_V_MUL_F32_E32     %1, R_VSRC(%1), %3
%endmacro

; --- Sigmoid: v_dst = 1 / (1 + exp(-v_src)), clobbers v_tmp ---
%macro HY41_SIGMOID_F32 3           ; v_dst, v_src, v_tmp
    R4_V_MUL_F32_LIT     %3, HY41_NEG_LOG2_E, %2
    R4_V_EXP_F32_E32     %3, R_VSRC(%3)
    R4_V_ADD_F32_E32     %3, R_F1, %3
    HY41_RCP_NR_F32      %1, %3, %3
%endmacro

; --- Pack two f32 -> bf16x2 u32 (IEEE-754 RNE) ---
%macro HY41_PACK_BF16X2 5           ; vdst, v_lo, v_hi, vtmp0, vtmp1
    R4_V_LSHRREV_B32_E32 %4, R_IMM(16), %2
    R4_V_AND_B32_E32     %4, R_IMM(1), %4
    R4_V_ADD_NC_U32_LIT  %4, 0x00007FFF, %4
    R4_V_ADD_NC_U32_E32  %4, R_VSRC(%2), %4
    R4_V_LSHRREV_B32_E32 %4, R_IMM(16), %4
    R4_V_LSHRREV_B32_E32 %5, R_IMM(16), %3
    R4_V_AND_B32_E32     %5, R_IMM(1), %5
    R4_V_ADD_NC_U32_LIT  %5, 0x00007FFF, %5
    R4_V_ADD_NC_U32_E32  %5, R_VSRC(%3), %5
    R4_V_AND_B32_LIT     %5, 0xFFFF0000, %5
    R4_V_OR_B32_E32      %1, R_VSRC(%4), %5
%endmacro

; --- Unpack bf16x2 u32 -> two f32 ---
%macro HY41_UNPACK_BF16X2 3         ; v_lo, v_hi, v_packed
    R4_V_LSHLREV_B32_E32 %1, R_IMM(16), %3
    R4_V_AND_B32_LIT     %2, 0xFFFF0000, %3
%endmacro

; --- Cody-Waite range-reduced cos/sin of angle v_theta (radians) ---
%macro HY41_SINCOS_F32 5            ; v_cos, v_sin, v_theta, v_tmp0, v_tmp1
    R4_V_MUL_F32_E32     %4, R_INV2PI, %3
    R4_V_RNDNE_F32_E32   %4, R_VSRC(%4)
    R4_V_FMA_F32_LIT1    %5, R_VSRC(%4), HY41_TWOPI_P0_NEG, R_VSRC(%3)
    R4_V_FMA_F32_LIT1    %5, R_VSRC(%4), HY41_TWOPI_P1_NEG, R_VSRC(%5)
    R4_V_FMA_F32_LIT1    %5, R_VSRC(%4), HY41_TWOPI_P2_NEG, R_VSRC(%5)
    R4_V_MUL_F32_E32     %5, R_INV2PI, %5
    R4_V_COS_F32_E32     %1, R_VSRC(%5)
    R4_V_SIN_F32_E32     %2, R_VSRC(%5)
%endmacro

; --- Float sort key (NaN high, -0 == +0) ---
%macro HY41_FLOAT_SORT_KEY 4        ; v_key, v_f32, v_tmp0, v_tmp1
    R4_V_MOV_B32_E32     %4, R_IMM(0)
    R4_V_CMP_EQ_F32_E32  R_IMM(0), %2
    R4_V_CNDMASK_B32_E32 %3, R_VSRC(%2), %4
    R4_V_NOT_B32_E32     %4, R_VSRC(%3)
    R4_V_OR_B32_LIT      %1, 0x80000000, %3
    R4_V_CMP_GT_I32_E32  R_IMM(0), %3
    R4_V_CNDMASK_B32_E32 %1, R_VSRC(%1), %4
    R4_V_MOV_B32_E32     %4, R_NEG(1)
    R4_V_CMP_U_F32_E32   R_VSRC(%2), %2
    R4_V_CNDMASK_B32_E32 %1, R_VSRC(%1), %4
%endmacro

%macro R4_DS_LOAD_B128 3
    dd (0xDBFC0000 | ((%3) & 0xFFFF))
    dd ((((%1) & 0xFF) << 24) | ((%2) & 0xFF))
%endmacro

%macro R4_DS_STORE_B128 3
    dd (0xDB7C0000 | ((%3) & 0xFFFF))
    dd ((((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro R4_DS_STORE_B64 3
    dd (0xD9340000 | ((%3) & 0xFFFF))
    dd ((((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro R4_DS_LOAD_B64 3
    dd (0xD9D80000 | ((%3) & 0xFFFF))
    dd ((((%1) & 0xFF) << 24) | ((%2) & 0xFF))
%endmacro

%macro R4_DS_STORE_B16 3
    dd (0xD87C0000 | ((%3) & 0xFFFF))
    dd ((((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro R4_DS_LOAD_U16 3
    dd (0xD8F00000 | ((%3) & 0xFFFF))
    dd ((((%1) & 0xFF) << 24) | ((%2) & 0xFF))
%endmacro

%macro R4_DS_LOAD_U16_D16_HI 3
    dd (0xDA9C0000 | ((%3) & 0xFFFF))
    dd ((((%1) & 0xFF) << 24) | ((%2) & 0xFF))
%endmacro

%endif
