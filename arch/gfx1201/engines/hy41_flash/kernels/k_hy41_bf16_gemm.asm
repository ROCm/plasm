; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; k_hy41_bf16_gemm.asm - Batched f32-accumulated BF16/F32 linear projection.
; Computes y[t, n] = sum_{k=0..K-1} x[t, k] * W[n, k] [+ bias[n]].
;
; Kernarg (64 B):
;   +0x00: u64 out_f32    ([B, N] f32)
;   +0x08: u64 x_f32      ([B, K] f32)
;   +0x10: u64 w_ptr      ([N, K] bf16 or f32)
;   +0x18: u64 bias_ptr   ([N] bf16 or f32, or 0 for no bias)
;   +0x20: u32 B          (batch rows >= 1)
;   +0x24: u32 N          (output rows)
;   +0x28: u32 K          (input cols, multiple of 4)
;   +0x2C: u32 flags      (bit0: 0=W bf16 / 1=W f32; bit1: 0=bias bf16 / 1=bias f32)
;
; Launch: block_x = 128 (4 Wave32s), grid_x = B * N * 128, lds_bytes = 32
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "hy41_gpu_isa.inc"

RDNA4_KERNEL_DESC 256, 64, 32, 24, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = wg_id = t * N + n
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=out, s[6:7]=x, s[8:9]=w, s[10:11]=bias
    R4_S_LOAD_B128       12, 0, 32                  ; s12=B, s13=N, s14=K, s15=flags
    R4_S_WAIT_KMCNT      0

    ; Fast path when B == 1: t = 0, n = wg_id
    R4_S_CMP_EQ_U32      12, R_IMM(1)
    R4_S_CBRANCH_SCC0    .div_bn
    R4_S_MOV_B32         16, R_IMM(0)               ; t = 0
    R4_S_MOV_B32         17, 2                      ; n = wg_id
    R4_S_BRANCH          .bn_ok
.div_bn:
    HY41_SDIV24          16, 17, 2, 13, 18, 19      ; s16 = t, s17 = n
.bn_ok:
    R4_S_CMP_LT_U32      16, 12
    R4_S_CBRANCH_SCC0    .exit
    R4_S_CMP_LT_U32      17, 13
    R4_S_CBRANCH_SCC0    .exit

    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2, R_IMM(5),  0            ; v2 = wave (0..3)
    R4_V_READFIRSTLANE_B32 20, 2                    ; s20 = wave (0..3)

    ; Advance x_ptr to row t: x += t * K * 4
    R4_S_LSHL_B32        21, 14, R_IMM(2)           ; s21 = K * 4 (x row bytes)
    R4_S_MUL_I32         22, 16, 21
    R4_S_MUL_HI_U32      23, 16, 21
    R4_S_ADD_CO_U32      6, 6, 22
    R4_S_ADD_CO_CI_U32   7, 7, 23

    ; Advance w_ptr to row n: stride = K*2 (bf16) or K*4 (f32)
    R4_S_AND_B32         24, 15, R_IMM(1)           ; s24 = w_is_f32
    R4_S_LSHL_B32        25, 14, R_IMM(1)           ; K * 2
    R4_S_CMP_EQ_U32      24, R_IMM(0)
    R4_S_CBRANCH_SCC1    .w_stride_ok
    R4_S_MOV_B32         25, 21                     ; K * 4
.w_stride_ok:
    R4_S_MUL_I32         22, 17, 25
    R4_S_MUL_HI_U32      23, 17, 25
    R4_S_ADD_CO_U32      8, 8, 22
    R4_S_ADD_CO_CI_U32   9, 9, 23

    ; Main K-reduction loop (4 elements/thread per step, 512 elements/step across 128 threads)
    R4_V_MOV_B32_E32     4, R_IMM(0)                ; v4 = acc
    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 0             ; v3 = tid * 16 (x byte off)
    R4_V_LSHLREV_B32_E32 5, R_IMM(3), 0             ; v5 = tid * 8  (bf16 byte off)
    R4_S_MOV_B32_LIT     26, 2048                   ; 128 * 16
    R4_S_MOV_B32_LIT     27, 1024                   ; 128 * 8

.k_lp:
    R4_V_CMP_GT_U32_E32  21, 3                      ; vcc = (K*4 > v3)
    R4_S_AND_SAVEEXEC_B32 28, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .k_done
    R4_GLOBAL_LOAD_B128  8, 3, 6, 0                 ; x[k..k+3]
    R4_S_CMP_EQ_U32      24, R_IMM(0)
    R4_S_CBRANCH_SCC0    .ld_f32
    R4_GLOBAL_LOAD_B64   12, 5, 8, 0                ; 4 bf16 weights
    R4_S_WAIT_LOADCNT    0
    R4_V_AND_B32_LIT     15, 0xFFFF0000, 13         ; w3
    R4_V_LSHLREV_B32_E32 14, R_IMM(16),  13         ; w2
    R4_V_AND_B32_LIT     13, 0xFFFF0000, 12         ; w1
    R4_V_LSHLREV_B32_E32 12, R_IMM(16),  12         ; w0
    R4_S_BRANCH          .do_fma
.ld_f32:
    R4_GLOBAL_LOAD_B128  12, 3, 8, 0
    R4_S_WAIT_LOADCNT    0
.do_fma:
    R4_V_FMAC_F32_E32    4, R_VSRC(8),  12
    R4_V_FMAC_F32_E32    4, R_VSRC(9),  13
    R4_V_FMAC_F32_E32    4, R_VSRC(10), 14
    R4_V_FMAC_F32_E32    4, R_VSRC(11), 15
    R4_V_ADD_NC_U32_E32  3, 26, 3
    R4_V_ADD_NC_U32_E32  5, 27, 5
    R4_S_MOV_B32         S_EXEC_LO, 28
    R4_S_BRANCH          .k_lp

.k_done:
    R4_S_MOV_B32         S_EXEC_LO, 28
    R4_WAVE32_SUM_F32    4, 6
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 28, S_VCC_LO
    R4_S_LSHL_B32        22, 20, R_IMM(2)
    R4_V_MOV_B32_E32     3, 22
    R4_DS_STORE_B32      3, 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 28
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Thread 0 sums 4 waves, adds optional bias[n], stores out[t*N + n]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 28, S_VCC_LO
    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_DS_LOAD_B32       8,  3, 0
    R4_DS_LOAD_B32       9,  3, 4
    R4_DS_LOAD_B32       10, 3, 8
    R4_DS_LOAD_B32       11, 3, 12
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     8, R_VSRC(8), 9
    R4_V_ADD_F32_E32     10, R_VSRC(10), 11
    R4_V_ADD_F32_E32     8, R_VSRC(8), 10

    ; Check bias_ptr != 0
    R4_S_OR_B32          22, 10, 11
    R4_S_CMP_EQ_U32      22, R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_bias
    R4_S_AND_B32         23, 15, R_IMM(2)           ; bit1: bias_is_f32
    R4_S_CMP_EQ_U32      23, R_IMM(0)
    R4_S_CBRANCH_SCC0    .bias_f32
    R4_S_LSHL_B32        22, 17, R_IMM(1)           ; n * 2
    R4_V_MOV_B32_E32     3, 22
    R4_GLOBAL_LOAD_U16   9, 3, 10, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 9, R_IMM(16), 9
    R4_V_ADD_F32_E32     8, R_VSRC(8), 9
    R4_S_BRANCH          .no_bias
.bias_f32:
    R4_S_LSHL_B32        22, 17, R_IMM(2)           ; n * 4
    R4_V_MOV_B32_E32     3, 22
    R4_GLOBAL_LOAD_B32   9, 3, 10, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     8, R_VSRC(8), 9

.no_bias:
    ; out_off = wg_id * 4 (64-bit safe)
    R4_S_MUL_I32         22, 16, 13
    R4_S_ADD_CO_U32      22, 22, 17                 ; t*N + n
    R4_S_LSHL_B32        23, 22, R_IMM(2)
    R4_S_LSHR_B32        24, 22, R_IMM(30)
    R4_S_ADD_CO_U32      4, 4, 23
    R4_S_ADD_CO_CI_U32   5, 5, 24
    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_GLOBAL_STORE_B32  3, 8, 4, 0

.exit:
    R4_S_ENDPGM
