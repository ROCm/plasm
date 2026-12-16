; ============================================================================
; minimax_m31/kernels/k_gemv_f32.asm - gfx1250 Fast F32 GEMV (for MoE Router Gate)
;
; Computes y[m] = dot(W[m, :], x[:]) for m = 0..M-1 (FP32 weights).
; 1 Wave32 per row m = tgid_x, 256 K-elements/iter (8 weights and activations per lane).
; Optional 128-K tail if K & 128.
;
; Kernarg (32B):
;   +0x00: u64 y_out (f32[M])
;   +0x08: u64 W_f32 (f32[M, K])
;   +0x10: u64 x     (act[K])
;   +0x18: u32 M (128)
;   +0x1C: u32 K (6144, multiple of 128)
; Launch: block_x = 32, grid_x = M * 32, lds_bytes = 0
; ============================================================================
bits 64
%include "gfx1250_strict.inc"
%include "kernels/prefill.inc"

GFX1250_KERNEL_DESC 256, 32, 0, 24, 0, 0x80
times (256 - 64) db 0

    MM_ROW_ID
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=y, s[6:7]=W, s[8:9]=x, s10=M, s11=K
    R4_S_WAIT_KMCNT      0
    MM_ADVANCE MM_LOGIT_BYTES, 4
    MM_ADVANCE MM_ROW_BYTES, 8

    R4_S_CMP_LT_U32      2, 10
    R4_S_CBRANCH_SCC1    .row_ok
    R4_S_ENDPGM
.row_ok:

    R4_S_LSHL_B32        12, 11, R_IMM(2)           ; K * 4
    R4_S_MUL_I32         13, 2, 12
    R4_S_ADD_CO_U32      6, 6, 13
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)

    R4_V_MOV_B32_E32     1, R_IMM(0)                ; acc0
    R4_V_MOV_B32_E32     20, R_IMM(0)               ; acc1

    R4_S_LSHR_B32        15, 11, R_IMM(8)           ; n_iters = K / 256
    R4_S_CMP_EQ_U32      15, R_IMM(0)
    R4_S_CBRANCH_SCC1    .check_tail

    R4_S_MOV_B32         16, R_IMM(0)
    R4_S_MOV_B32_LIT     17, 1024                   ; stride = 256 * 4 B
    R4_V_LSHLREV_B32_E32 2, R_IMM(5), 0             ; lane * 32 (2xB128 offset)

    R4_S_MOV_B32_LIT 18, 256*ACT_BYTES
    R4_V_LSHLREV_B32_E32 3, R_IMM(3+ACT_SHIFT), 0
.k256_lp:
    R4_GLOBAL_LOAD_B128  4,  2, 6, 0
    R4_GLOBAL_LOAD_B128  8,  2, 6, 16
    ACT_LOAD4 12, 3, 8, 0
    ACT_LOAD4 16, 3, 8, 4*ACT_BYTES
    R4_S_WAIT_LOADCNT    0
    ACT_WIDEN4 12
    ACT_WIDEN4 16

    R4_V_FMAC_F32_E32    1,  R_VSRC(4), 12
    R4_V_FMAC_F32_E32    20, R_VSRC(5), 13
    R4_V_FMAC_F32_E32    1,  R_VSRC(6), 14
    R4_V_FMAC_F32_E32    20, R_VSRC(7), 15
    R4_V_FMAC_F32_E32    1,  R_VSRC(8), 16
    R4_V_FMAC_F32_E32    20, R_VSRC(9), 17
    R4_V_FMAC_F32_E32    1,  R_VSRC(10), 18
    R4_V_FMAC_F32_E32    20, R_VSRC(11), 19

    R4_S_ADD_CO_U32      6, 6, 17
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_ADD_CO_U32      8, 8, 18
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_ADD_CO_U32      16, 16, R_IMM(1)
    R4_S_CMP_LT_U32      16, 15
    R4_S_CBRANCH_SCC1    .k256_lp

.check_tail:
    R4_V_ADD_F32_E32     1, R_VSRC(1), 20
    R4_S_MOV_B32_LIT     17, 128
    R4_S_AND_B32         17, 11, 17
    R4_S_CMP_EQ_U32      17, R_IMM(0)
    R4_S_CBRANCH_SCC1    .reduce

    R4_V_LSHLREV_B32_E32 2, R_IMM(4), 0
    R4_GLOBAL_LOAD_B128  4, 2, 6, 0
    R4_V_LSHLREV_B32_E32 3, R_IMM(2+ACT_SHIFT), 0
    ACT_LOAD4 8, 3, 8, 0
    R4_S_WAIT_LOADCNT 0
    ACT_WIDEN4 8
    R4_V_FMAC_F32_E32    1, R_VSRC(4), 8
    R4_V_FMAC_F32_E32    1, R_VSRC(5), 9
    R4_V_FMAC_F32_E32    1, R_VSRC(6), 10
    R4_V_FMAC_F32_E32    1, R_VSRC(7), 11

.reduce:
    R4_WAVE32_SUM_F32    1, 12

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_S_LSHL_B32        19, 2, R_IMM(2)
    R4_S_ADD_CO_U32      4, 4, 19
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_V_MOV_B32_E32     2, R_IMM(0)
    R4_GLOBAL_STORE_B32  2, 1, 4, 0
.done:
    R4_S_ENDPGM
