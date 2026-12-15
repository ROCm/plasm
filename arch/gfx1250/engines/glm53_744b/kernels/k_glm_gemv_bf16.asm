; ============================================================================
; glm53_744b/kernels/k_glm_gemv_bf16.asm - gfx1250-strict Zero-LDS 2-Row BF16 GEMV
;
; Computes y_f32[m] = dot(bf16_to_f32(W_bf16[m, :]), x_f32[:])
; Used for MoE router gate [256, 6144] and TP8 LM head [19360, 6144].
;
; 1 Wave32 per 2 output rows (m = tgid*2, m+1), ZERO LDS.
; Each iter = 128 K-elements (4 F32s/lane from x, 4 BF16s/lane from W0 & W1).
;
; Kernarg (32B):
;   +0x00: u64 y_f32    (f32[M])
;   +0x08: u64 W_bf16   (bf16[M, K])
;   +0x10: u64 x_f32    (f32[K])
;   +0x18: u32 M        (even: 256 or 19360)
;   +0x1C: u32 K        (multiple of 128: 6144)
; Launch: block_x = 32, grid_x = (M / 2) * 32 = M * 16, lds_bytes = 0
; ============================================================================
bits 64
%include "gfx1250_strict.inc"

GFX1250_KERNEL_DESC 256, 32, 0, 24, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=y, s[6:7]=W, s[8:9]=x, s10=M, s11=K
    R4_S_WAIT_KMCNT      0

    R4_S_LSHL_B32        12, 2, R_IMM(1)            ; s12 = m = tgid * 2
    R4_S_CMP_LT_U32      12, 10
    R4_S_CBRANCH_SCC1    .in_bounds
    R4_S_ENDPGM
.in_bounds:

    ; W0 = W + m * (K * 2), W1 = W0 + K * 2
    R4_S_LSHL_B32        13, 11, R_IMM(1)           ; s13 = K * 2
    R4_S_MUL_I32         14, 12, 13
    R4_S_ADD_CO_U32      6, 6, 14
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_ADD_CO_U32      16, 6, 13
    R4_S_ADD_CO_CI_U32   17, 7, R_IMM(0)

    R4_S_LSHR_B32        14, 11, R_IMM(7)           ; n_iters = K / 128
    R4_S_MOV_B32         15, R_IMM(0)
    R4_S_MOV_B32_LIT     18, 256                    ; W stride = 128 * 2
    R4_S_MOV_B32_LIT     19, 512                    ; x stride = 128 * 4
    R4_S_MOV_B32_LIT     20, 0xFFFF0000

    R4_V_LSHLREV_B32_E32 1, R_IMM(3), 0             ; v1 = lane * 8 (W B64 off)
    R4_V_LSHLREV_B32_E32 2, R_IMM(4), 0             ; v2 = lane * 16 (x B128 off)
    R4_V_MOV_B32_E32     3, R_IMM(0)                ; acc0
    R4_V_MOV_B32_E32     4, R_IMM(0)                ; acc1

.k_lp:
    R4_GLOBAL_LOAD_B64   8,  1, 6,  0               ; v[8:9]   = 4 BF16 W0
    R4_GLOBAL_LOAD_B64   10, 1, 16, 0               ; v[10:11] = 4 BF16 W1
    R4_GLOBAL_LOAD_B128  12, 2, 8,  0               ; v[12:15] = 4 F32 x
    R4_S_WAIT_LOADCNT    0

    ; Row 0
    R4_V_LSHLREV_B32_E32 16, R_IMM(16), 8
    R4_V_AND_B32_E32     17, 20, 8
    R4_V_LSHLREV_B32_E32 18, R_IMM(16), 9
    R4_V_AND_B32_E32     19, 20, 9
    R4_V_FMAC_F32_E32    3, R_VSRC(16), 12
    R4_V_FMAC_F32_E32    3, R_VSRC(17), 13
    R4_V_FMAC_F32_E32    3, R_VSRC(18), 14
    R4_V_FMAC_F32_E32    3, R_VSRC(19), 15

    ; Row 1
    R4_V_LSHLREV_B32_E32 16, R_IMM(16), 10
    R4_V_AND_B32_E32     17, 20, 10
    R4_V_LSHLREV_B32_E32 18, R_IMM(16), 11
    R4_V_AND_B32_E32     19, 20, 11
    R4_V_FMAC_F32_E32    4, R_VSRC(16), 12
    R4_V_FMAC_F32_E32    4, R_VSRC(17), 13
    R4_V_FMAC_F32_E32    4, R_VSRC(18), 14
    R4_V_FMAC_F32_E32    4, R_VSRC(19), 15

    R4_S_ADD_CO_U32      6,  6,  18
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_S_ADD_CO_U32      16, 16, 18
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_S_ADD_CO_U32      8,  8,  19
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)
    R4_S_ADD_CO_U32      15, 15, R_IMM(1)
    R4_S_CMP_LT_U32      15, 14
    R4_S_CBRANCH_SCC1    .k_lp

    R4_WAVE32_SUM_F32    3, 16
    R4_WAVE32_SUM_F32    4, 16

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 21, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_S_LSHL_B32        22, 12, R_IMM(2)
    R4_V_MOV_B32_E32     1, 22
    R4_GLOBAL_STORE_B32  1, 3, 4, 0
    R4_GLOBAL_STORE_B32  1, 4, 4, 4
    R4_S_WAIT_STORECNT   0
.done:
    R4_S_ENDPGM
