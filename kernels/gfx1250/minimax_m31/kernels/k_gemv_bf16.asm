; ============================================================================
; minimax_m31/kernels/k_gemv_bf16.asm - gfx1250 BF16 GEMV (for lm_head)
;
; Computes y[m] = dot(bf16_to_f32(W[m, :]), x[:]) for m = 0..M-1.
; 1 Wave32 per row m = tgid_x, 128 K-elements/iter (4 BF16s + 4 F32s/lane).
;
; Kernarg (32B):
;   +0x00: u64 y_out  (f32[M])
;   +0x08: u64 W_bf16 (bf16[M, K])
;   +0x10: u64 x_f32  (f32[K])
;   +0x18: u32 M (25008)
;   +0x1C: u32 K (6144, multiple of 128)
; Launch: block_x = 32, grid_x = M * 32, lds_bytes = 0
; ============================================================================
bits 64
%include "gfx1250_strict.inc"

GFX1250_KERNEL_DESC 256, 32, 0, 20, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = row m
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=y, s[6:7]=W, s[8:9]=x, s10=M, s11=K
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      2, 10
    R4_S_CBRANCH_SCC1    .row_ok
    R4_S_ENDPGM
.row_ok:

    ; Advance W by m * K * 2 (max 25008 * 12288 = 307 MB < 4 GB)
    R4_S_LSHL_B32        12, 11, R_IMM(1)           ; K * 2
    R4_S_MUL_I32         13, 2, 12
    R4_S_ADD_CO_U32      6, 6, 13
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)

    R4_S_LSHR_B32        15, 11, R_IMM(7)           ; n_iters = K / 128
    R4_S_MOV_B32         16, R_IMM(0)
    R4_S_MOV_B32_LIT     17, 256                    ; W stride = 128 * 2 B
    R4_S_MOV_B32_LIT     18, 512                    ; x stride = 128 * 4 B
    R4_S_MOV_B32_LIT     19, 0xFFFF0000

    R4_V_MOV_B32_E32     1, R_IMM(0)                ; acc
    R4_V_LSHLREV_B32_E32 2, R_IMM(3), 0             ; lane * 8 (W b64 offset)
    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 0             ; lane * 16 (x b128 offset)

.k_lp:
    R4_GLOBAL_LOAD_B64   4, 2, 6, 0                 ; v[4:5] = 4 x BF16
    R4_GLOBAL_LOAD_B128  8, 3, 8, 0                 ; v[8:11] = 4 x F32
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHLREV_B32_E32 12, R_IMM(16), 4
    R4_V_AND_B32_E32     13, 19, 4
    R4_V_LSHLREV_B32_E32 14, R_IMM(16), 5
    R4_V_AND_B32_E32     15, 19, 5

    R4_V_FMAC_F32_E32    1, R_VSRC(12), 8
    R4_V_FMAC_F32_E32    1, R_VSRC(13), 9
    R4_V_FMAC_F32_E32    1, R_VSRC(14), 10
    R4_V_FMAC_F32_E32    1, R_VSRC(15), 11

    R4_S_ADD_CO_U32      6, 6, 17
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_ADD_CO_U32      8, 8, 18
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_ADD_CO_U32      16, 16, R_IMM(1)
    R4_S_CMP_LT_U32      16, 15
    R4_S_CBRANCH_SCC1    .k_lp

    R4_WAVE32_SUM_F32    1, 12

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 20, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_S_LSHL_B32        21, 2, R_IMM(2)
    R4_S_ADD_CO_U32      4, 4, 21
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_V_MOV_B32_E32     2, R_IMM(0)
    R4_GLOBAL_STORE_B32  2, 1, 4, 0
.done:
    R4_S_ENDPGM
