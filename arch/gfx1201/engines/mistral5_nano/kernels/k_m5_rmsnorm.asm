; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_rmsnorm.asm - RDNA4 (gfx1201) Shape-Tuned RMSNorm
;   for D=768 (MoE latent_norm) and D=3072 (MTP norms) + Optional Fused
;   In-Place Residual Add (mtp_h = bf16r(mtp_h + res_in))
;
; Features:
;   - Supports D=768, D=3072 fast paths and general D (e.g. 1536, 5632 for Flash)
;   - Supports arbitrary in_stride and out_stride (e.g. out_stride=24576 to
;     scatter mtp_norm_e / mtp_norm_h straight into ACT_MTP_CONCAT[row, 6144])
;   - If res_in != 0: computes x = x_in + res_in (optionally bf16r if flags&4),
;     writes updated x back to x_in in-place, then RMSNorms x -> out_f32
;   - flags:
;       bit 0 (1): bf16r(out) before storing out_f32
;       bit 1 (2): bf16r(x_in) before RMSNorm (when res_in == 0)
;       bit 2 (4): bf16r(x_in + res_in) when res_in != 0
;
; Kernarg (64B):
;   +0x00: u64 out_f32     (f32[rows, ...], stride out_stride)
;   +0x08: u64 x_in        (f32[rows, ...], stride in_stride; updated if res_in!=0)
;   +0x10: u64 norm_w      (bf16[D])
;   +0x18: u64 res_in      (f32[rows, ...], stride in_stride, or 0)
;   +0x20: u32 D           (768 or 3072)
;   +0x24: u32 in_stride   (bytes/row, e.g. D*4)
;   +0x28: u32 out_stride  (bytes/row, e.g. D*4 or 24576)
;   +0x2C: u32 flags
;   +0x30: f32 eps         (if 0 -> 1e-5f)
;   +0x34: u32 res_stride  (bytes/row for res_in; if 0 -> in_stride)
;   +0x38: u64 reserved
; Launch: grid_x = rows * 256, block_x = 256, lds_bytes = 32
; VGPRs: 32 (v0..v31)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"

RDNA4_KERNEL_DESC 256, 64, 32, 32, 0, 0x80
times (256 - 64) db 0

; Exact BF16 RNE rounding (uses s30=0x7FFF, s31=0xFFFF0000)
%macro BF16R_INPLACE 2
    R4_V_BFE_U32         %2, R_VSRC(%1), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32  %2, 30, %2
    R4_V_ADD_NC_U32_E32  %1, R_VSRC(%2), %1
    R4_V_AND_B32_E32     %1, 31, %1
%endmacro

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = row
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=out, s[6:7]=x_in, s[8:9]=norm_w, s[10:11]=res_in
    R4_S_LOAD_B256       12, 0, 32                  ; s12=D, s13=in_stride, s14=out_stride, s15=flags, s16=eps, s17=res_stride
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32_LIT     30, 0x00007FFF
    R4_S_MOV_B32_LIT     31, 0xFFFF0000

    ; Default eps = 1e-5f if s16 == 0
    R4_S_CMP_EQ_U32      16, R_IMM(0)
    R4_S_CBRANCH_SCC0    .eps_ok
    R4_S_MOV_B32_LIT     16, 0x3727C5AC
.eps_ok:
    ; Default res_stride = in_stride if s17 == 0
    R4_S_CMP_EQ_U32      17, R_IMM(0)
    R4_S_CBRANCH_SCC0    .rstr_ok
    R4_S_MOV_B32         17, 13
.rstr_ok:

    ; Advance out += row*out_stride, x_in += row*in_stride
    R4_S_MUL_I32         20, 2, 14
    R4_S_ADD_CO_U32      4, 4, 20
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)

    R4_S_MUL_I32         20, 2, 13
    R4_S_ADD_CO_U32      6, 6, 20
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)

    ; Advance res_in += row*res_stride if non-null; s21 = (res_in != 0)
    R4_S_OR_B32          21, 10, 11
    R4_S_CMP_EQ_U32      21, R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_res_adv
    R4_S_MUL_I32         20, 2, 17
    R4_S_ADD_CO_U32      10, 10, 20
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
.no_res_adv:

    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0             ; v1 = tid * 16 (F32 B128)
    R4_V_LSHLREV_B32_E32 2, R_IMM(3), 0             ; v2 = tid * 8  (BF16 B64)

    ; Dispatch D == 768, D == 3072, or general D (e.g. 1536, 5632)
    R4_S_MOV_B32_LIT     20, 768
    R4_S_CMP_EQ_U32      12, 20
    R4_S_CBRANCH_SCC1    .mode_768
    R4_S_MOV_B32_LIT     20, 3072
    R4_S_CMP_EQ_U32      12, 20
    R4_S_CBRANCH_SCC0    .mode_gen

; ============================================================================
; D = 3072 (256 threads x 12 floats = 3 x B128)
; ============================================================================
    R4_GLOBAL_LOAD_B128  16, 1, 6, 0
    R4_GLOBAL_LOAD_B128  20, 1, 6, 4096
    R4_GLOBAL_LOAD_B128  24, 1, 6, 8192

    R4_S_CMP_EQ_U32      21, R_IMM(0)
    R4_S_CBRANCH_SCC1    .d3072_no_res

    ; Load res_in into v4..v15, add to v16..v27
    R4_GLOBAL_LOAD_B128  4,  1, 10, 0
    R4_GLOBAL_LOAD_B128  8,  1, 10, 4096
    R4_GLOBAL_LOAD_B128  12, 1, 10, 8192
    R4_S_WAIT_LOADCNT    0
%assign _i 0
%rep 12
    R4_V_ADD_F32_E32     (16 + _i), R_VSRC(16 + _i), (4 + _i)
%assign _i (_i + 1)
%endrep
    R4_S_AND_B32         22, 15, R_IMM(4)
    R4_S_CMP_EQ_U32      22, R_IMM(0)
    R4_S_CBRANCH_SCC1    .d3072_res_st
%assign _i 0
%rep 12
    BF16R_INPLACE        (16 + _i), 29
%assign _i (_i + 1)
%endrep
.d3072_res_st:
    ; Write updated x_in in-place
    R4_COLL_GLOBAL_STORE_B128 1, 16, 6, 0
    R4_COLL_GLOBAL_STORE_B128 1, 20, 6, 4096
    R4_COLL_GLOBAL_STORE_B128 1, 24, 6, 8192
    R4_S_BRANCH          .d3072_sumsq

.d3072_no_res:
    R4_S_WAIT_LOADCNT    0
    R4_S_AND_B32         22, 15, R_IMM(2)
    R4_S_CMP_EQ_U32      22, R_IMM(0)
    R4_S_CBRANCH_SCC1    .d3072_sumsq
%assign _i 0
%rep 12
    BF16R_INPLACE        (16 + _i), 29
%assign _i (_i + 1)
%endrep

.d3072_sumsq:
    R4_V_MOV_B32_E32     28, R_IMM(0)
%assign _i 0
%rep 12
    R4_V_FMAC_F32_E32    28, R_VSRC(16 + _i), (16 + _i)
%assign _i (_i + 1)
%endrep

    ; 256-thread sum reduction
    R4_WAVE32_SUM_F32    28, 29
    R4_V_AND_B32_E32     29, R_IMM(31), 0
    R4_V_LSHRREV_B32_E32 3, R_IMM(5), 0
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 3
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 29
    R4_S_AND_SAVEEXEC_B32 23, S_VCC_LO
    R4_DS_STORE_B32      3, 28, 0
    R4_S_MOV_B32         S_EXEC_LO, 23
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_DS_LOAD_B32       4,  3, 0
    R4_DS_LOAD_B32       5,  3, 4
    R4_DS_LOAD_B32       6,  3, 8
    R4_DS_LOAD_B32       7,  3, 12
    R4_DS_LOAD_B32       8,  3, 16
    R4_DS_LOAD_B32       9,  3, 20
    R4_DS_LOAD_B32       10, 3, 24
    R4_DS_LOAD_B32       11, 3, 28
    R4_GLOBAL_LOAD_B64   12, 2, 8, 0
    R4_GLOBAL_LOAD_B64   14, 2, 8, 2048
    R4_GLOBAL_LOAD_B64   30, 2, 8, 4096
    R4_S_WAIT_DSCNT      0

    R4_V_ADD_F32_E32     4,  R_VSRC(4),  5
    R4_V_ADD_F32_E32     6,  R_VSRC(6),  7
    R4_V_ADD_F32_E32     8,  R_VSRC(8),  9
    R4_V_ADD_F32_E32     10, R_VSRC(10), 11
    R4_V_ADD_F32_E32     4,  R_VSRC(4),  6
    R4_V_ADD_F32_E32     8,  R_VSRC(8),  10
    R4_V_ADD_F32_E32     28, R_VSRC(4),  8

    ; inv_rms = rsqrt(sum_sq / 3072.0 + eps)
    R4_V_MUL_F32_LIT     28, 0x39AAAAAB, 28
    R4_V_ADD_F32_E32     28, 16, 28
    R4_V_RSQ_F32_E32     28, R_VSRC(28)

    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 4,  R_IMM(16), 12
    R4_V_AND_B32_E32     5,  31, 12
    R4_V_LSHLREV_B32_E32 6,  R_IMM(16), 13
    R4_V_AND_B32_E32     7,  31, 13
    R4_V_LSHLREV_B32_E32 8,  R_IMM(16), 14
    R4_V_AND_B32_E32     9,  31, 14
    R4_V_LSHLREV_B32_E32 10, R_IMM(16), 15
    R4_V_AND_B32_E32     11, 31, 15
    R4_V_LSHLREV_B32_E32 12, R_IMM(16), 30
    R4_V_AND_B32_E32     13, 31, 30
    R4_V_LSHLREV_B32_E32 14, R_IMM(16), 31
    R4_V_AND_B32_E32     15, 31, 31

%assign _i 0
%rep 12
    R4_V_MUL_F32_E32     (16 + _i), R_VSRC(16 + _i), 28
    R4_V_MUL_F32_E32     (16 + _i), R_VSRC(16 + _i), (4 + _i)
%assign _i (_i + 1)
%endrep

    R4_S_AND_B32         22, 15, R_IMM(1)
    R4_S_CMP_EQ_U32      22, R_IMM(0)
    R4_S_CBRANCH_SCC1    .d3072_out
%assign _i 0
%rep 12
    BF16R_INPLACE        (16 + _i), 29
%assign _i (_i + 1)
%endrep
.d3072_out:
    R4_COLL_GLOBAL_STORE_B128 1, 16, 4, 0
    R4_COLL_GLOBAL_STORE_B128 1, 20, 4, 4096
    R4_COLL_GLOBAL_STORE_B128 1, 24, 4, 8192
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM

; ============================================================================
; D = 768 (threads 0..191 handle 4 floats each = 768 floats; 192..255 pad 0)
; ============================================================================
.mode_768:
    R4_V_MOV_B32_E32     16, R_IMM(0)
    R4_V_MOV_B32_E32     17, R_IMM(0)
    R4_V_MOV_B32_E32     18, R_IMM(0)
    R4_V_MOV_B32_E32     19, R_IMM(0)

    R4_S_MOV_B32_LIT     20, 192
    R4_V_CMP_GT_U32_E32  20, 0                      ; vcc = (tid < 192)
    R4_S_AND_SAVEEXEC_B32 24, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .d768_rejoin

    R4_GLOBAL_LOAD_B128  16, 1, 6, 0
    R4_S_CMP_EQ_U32      21, R_IMM(0)
    R4_S_CBRANCH_SCC1    .d768_no_res
    R4_GLOBAL_LOAD_B128  4,  1, 10, 0
    R4_S_WAIT_LOADCNT    0
%assign _i 0
%rep 4
    R4_V_ADD_F32_E32     (16 + _i), R_VSRC(16 + _i), (4 + _i)
%assign _i (_i + 1)
%endrep
    R4_S_AND_B32         22, 15, R_IMM(4)
    R4_S_CMP_EQ_U32      22, R_IMM(0)
    R4_S_CBRANCH_SCC1    .d768_res_st
%assign _i 0
%rep 4
    BF16R_INPLACE        (16 + _i), 29
%assign _i (_i + 1)
%endrep
.d768_res_st:
    R4_COLL_GLOBAL_STORE_B128 1, 16, 6, 0
    R4_S_BRANCH          .d768_rejoin

.d768_no_res:
    R4_S_WAIT_LOADCNT    0
    R4_S_AND_B32         22, 15, R_IMM(2)
    R4_S_CMP_EQ_U32      22, R_IMM(0)
    R4_S_CBRANCH_SCC1    .d768_rejoin
%assign _i 0
%rep 4
    BF16R_INPLACE        (16 + _i), 29
%assign _i (_i + 1)
%endrep

.d768_rejoin:
    R4_S_MOV_B32         S_EXEC_LO, 24

    R4_V_MOV_B32_E32     28, R_IMM(0)
    R4_V_FMAC_F32_E32    28, R_VSRC(16), 16
    R4_V_FMAC_F32_E32    28, R_VSRC(17), 17
    R4_V_FMAC_F32_E32    28, R_VSRC(18), 18
    R4_V_FMAC_F32_E32    28, R_VSRC(19), 19

    R4_WAVE32_SUM_F32    28, 29
    R4_V_AND_B32_E32     29, R_IMM(31), 0
    R4_V_LSHRREV_B32_E32 3, R_IMM(5), 0
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 3
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 29
    R4_S_AND_SAVEEXEC_B32 23, S_VCC_LO
    R4_DS_STORE_B32      3, 28, 0
    R4_S_MOV_B32         S_EXEC_LO, 23
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_DS_LOAD_B32       4,  3, 0
    R4_DS_LOAD_B32       5,  3, 4
    R4_DS_LOAD_B32       6,  3, 8
    R4_DS_LOAD_B32       7,  3, 12
    R4_DS_LOAD_B32       8,  3, 16
    R4_DS_LOAD_B32       9,  3, 20
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     4, R_VSRC(4), 5
    R4_V_ADD_F32_E32     6, R_VSRC(6), 7
    R4_V_ADD_F32_E32     8, R_VSRC(8), 9
    R4_V_ADD_F32_E32     4, R_VSRC(4), 6
    R4_V_ADD_F32_E32     28, R_VSRC(4), 8           ; sum over 6 active waves (192 threads = 768 floats)

    ; inv_rms = rsqrt(sum_sq / 768.0 + eps); 1/768.0f = 0x3AAAAAAB
    R4_V_MUL_F32_LIT     28, 0x3AAAAAAB, 28
    R4_V_ADD_F32_E32     28, 16, 28
    R4_V_RSQ_F32_E32     28, R_VSRC(28)

    R4_V_CMP_GT_U32_E32  20, 0
    R4_S_AND_SAVEEXEC_B32 24, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .d768_done

    R4_GLOBAL_LOAD_B64   12, 2, 8, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 4, R_IMM(16), 12
    R4_V_AND_B32_E32     5, 31, 12
    R4_V_LSHLREV_B32_E32 6, R_IMM(16), 13
    R4_V_AND_B32_E32     7, 31, 13
%assign _i 0
%rep 4
    R4_V_MUL_F32_E32     (16 + _i), R_VSRC(16 + _i), 28
    R4_V_MUL_F32_E32     (16 + _i), R_VSRC(16 + _i), (4 + _i)
%assign _i (_i + 1)
%endrep

    R4_S_AND_B32         22, 15, R_IMM(1)
    R4_S_CMP_EQ_U32      22, R_IMM(0)
    R4_S_CBRANCH_SCC1    .d768_st
%assign _i 0
%rep 4
    BF16R_INPLACE        (16 + _i), 29
%assign _i (_i + 1)
%endrep
.d768_st:
    R4_COLL_GLOBAL_STORE_B128 1, 16, 4, 0
.d768_done:
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM

; ============================================================================
; GENERAL D (any multiple of 4, e.g. D=1536 latent_norm, D=5632 Flash MTP)
; ============================================================================
.mode_gen:
    R4_S_LSHL_B32        25, 12, R_IMM(2)           ; s25 = D * 4
    R4_S_MOV_B32_LIT     26, 4096                   ; chunk stride (256 * 16B)

    ; Pass 1: optional residual add (+ in-place x_in write) + sum_sq
    R4_V_MOV_B32_E32     28, R_IMM(0)
    R4_S_MOV_B32         27, R_IMM(0)               ; base = 0
.gen_p1_lp:
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0
    R4_V_ADD_NC_U32_E32  1, 27, 1
    R4_V_CMP_GT_U32_E32  25, 1
    R4_S_AND_SAVEEXEC_B32 24, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .gen_p1_nx
    R4_GLOBAL_LOAD_B128  16, 1, 6, 0
    R4_S_CMP_EQ_U32      21, R_IMM(0)
    R4_S_CBRANCH_SCC1    .gen_p1_nores
    R4_GLOBAL_LOAD_B128  4, 1, 10, 0
    R4_S_WAIT_LOADCNT    0
%assign _i 0
%rep 4
    R4_V_ADD_F32_E32     (16 + _i), R_VSRC(16 + _i), (4 + _i)
%assign _i (_i + 1)
%endrep
    R4_S_AND_B32         22, 15, R_IMM(4)
    R4_S_CMP_EQ_U32      22, R_IMM(0)
    R4_S_CBRANCH_SCC1    .gen_p1_rst
%assign _i 0
%rep 4
    BF16R_INPLACE        (16 + _i), 29
%assign _i (_i + 1)
%endrep
.gen_p1_rst:
    R4_COLL_GLOBAL_STORE_B128 1, 16, 6, 0
    R4_S_BRANCH          .gen_p1_sq
.gen_p1_nores:
    R4_S_WAIT_LOADCNT    0
    R4_S_AND_B32         22, 15, R_IMM(2)
    R4_S_CMP_EQ_U32      22, R_IMM(0)
    R4_S_CBRANCH_SCC1    .gen_p1_sq
%assign _i 0
%rep 4
    BF16R_INPLACE        (16 + _i), 29
%assign _i (_i + 1)
%endrep
.gen_p1_sq:
    R4_V_FMAC_F32_E32    28, R_VSRC(16), 16
    R4_V_FMAC_F32_E32    28, R_VSRC(17), 17
    R4_V_FMAC_F32_E32    28, R_VSRC(18), 18
    R4_V_FMAC_F32_E32    28, R_VSRC(19), 19
.gen_p1_nx:
    R4_S_MOV_B32         S_EXEC_LO, 24
    R4_S_ADD_CO_U32      27, 27, 26
    R4_S_CMP_LT_U32      27, 25
    R4_S_CBRANCH_SCC1    .gen_p1_lp
    R4_S_WAIT_STORECNT   0

    ; 256-thread sum reduction
    R4_WAVE32_SUM_F32    28, 29
    R4_V_AND_B32_E32     29, R_IMM(31), 0
    R4_V_LSHRREV_B32_E32 3, R_IMM(5), 0
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 3
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 29
    R4_S_AND_SAVEEXEC_B32 23, S_VCC_LO
    R4_DS_STORE_B32      3, 28, 0
    R4_S_MOV_B32         S_EXEC_LO, 23
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_DS_LOAD_B32       4,  3, 0
    R4_DS_LOAD_B32       5,  3, 4
    R4_DS_LOAD_B32       6,  3, 8
    R4_DS_LOAD_B32       7,  3, 12
    R4_DS_LOAD_B32       8,  3, 16
    R4_DS_LOAD_B32       9,  3, 20
    R4_DS_LOAD_B32       10, 3, 24
    R4_DS_LOAD_B32       11, 3, 28
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     4,  R_VSRC(4),  5
    R4_V_ADD_F32_E32     6,  R_VSRC(6),  7
    R4_V_ADD_F32_E32     8,  R_VSRC(8),  9
    R4_V_ADD_F32_E32     10, R_VSRC(10), 11
    R4_V_ADD_F32_E32     4,  R_VSRC(4),  6
    R4_V_ADD_F32_E32     8,  R_VSRC(8),  10
    R4_V_ADD_F32_E32     28, R_VSRC(4),  8

    ; inv_rms = rsqrt(sum_sq / float(D) + eps) -> v28
    R4_V_CVT_F32_U32_E32 4, 12
    R4_V_RCP_F32_E32     4, R_VSRC(4)
    R4_V_MUL_F32_E32     28, R_VSRC(28), 4
    R4_V_ADD_F32_E32     28, 16, 28
    R4_V_RSQ_F32_E32     28, R_VSRC(28)

    ; Pass 2: reload x_in + norm_w, apply inv_rms * w, optional bf16r, store out_f32
    R4_S_MOV_B32         27, R_IMM(0)
.gen_p2_lp:
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0
    R4_V_ADD_NC_U32_E32  1, 27, 1
    R4_V_CMP_GT_U32_E32  25, 1
    R4_S_AND_SAVEEXEC_B32 24, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .gen_p2_nx
    R4_V_LSHRREV_B32_E32 2, R_IMM(1), 1
    R4_GLOBAL_LOAD_B128  16, 1, 6, 0
    R4_GLOBAL_LOAD_B64   12, 2, 8, 0
    R4_S_WAIT_LOADCNT    0
    R4_S_CMP_EQ_U32      21, R_IMM(0)
    R4_S_CBRANCH_SCC0    .gen_p2_nobf_in
    R4_S_AND_B32         22, 15, R_IMM(2)
    R4_S_CMP_EQ_U32      22, R_IMM(0)
    R4_S_CBRANCH_SCC1    .gen_p2_nobf_in
%assign _i 0
%rep 4
    BF16R_INPLACE        (16 + _i), 29
%assign _i (_i + 1)
%endrep
.gen_p2_nobf_in:
    R4_V_LSHLREV_B32_E32 4, R_IMM(16), 12
    R4_V_AND_B32_E32     5, 31, 12
    R4_V_LSHLREV_B32_E32 6, R_IMM(16), 13
    R4_V_AND_B32_E32     7, 31, 13
%assign _i 0
%rep 4
    R4_V_MUL_F32_E32     (16 + _i), R_VSRC(16 + _i), 28
    R4_V_MUL_F32_E32     (16 + _i), R_VSRC(16 + _i), (4 + _i)
%assign _i (_i + 1)
%endrep
    R4_S_AND_B32         22, 15, R_IMM(1)
    R4_S_CMP_EQ_U32      22, R_IMM(0)
    R4_S_CBRANCH_SCC1    .gen_p2_st
%assign _i 0
%rep 4
    BF16R_INPLACE        (16 + _i), 29
%assign _i (_i + 1)
%endrep
.gen_p2_st:
    R4_COLL_GLOBAL_STORE_B128 1, 16, 4, 0
.gen_p2_nx:
    R4_S_MOV_B32         S_EXEC_LO, 24
    R4_S_ADD_CO_U32      27, 27, 26
    R4_S_CMP_LT_U32      27, 25
    R4_S_CBRANCH_SCC1    .gen_p2_lp
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
