; ============================================================================
; minimax_m31/kernels/k_gemv_f32.asm - gfx1250 F32 GEMV (for MoE Router Gate)
;
; Computes y[m] = dot(W[m, :], x[:]) for m = 0..M-1 (F32 weights & inputs).
; 1 Wave32 per row m = tgid_x, 128 K-elements/iter (4 F32s/lane via B128).
;
; Kernarg (32B):
;   +0x00: u64 y_out (f32[M])
;   +0x08: u64 W_f32 (f32[M, K])
;   +0x10: u64 x_f32 (f32[K])
;   +0x18: u32 M (128)
;   +0x1C: u32 K (fixed at 6144)
; Launch: block_x = 32, grid_x = M * 32, lds_bytes = 0
; ============================================================================
bits 64
%include "gfx1250_strict.inc"

GFX1250_KERNEL_DESC 256, 32, 0, 104, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = row m
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=y, s[6:7]=W, s[8:9]=x, s10=M, s11=K
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      2, 10
    R4_S_CBRANCH_SCC1    .row_ok
    R4_S_ENDPGM
.row_ok:
    ; The unrolled loop is specialized for the MiniMax hidden size.
    R4_S_MOV_B32_LIT 12, 6144
    R4_S_CMP_EQ_U32 11, 12
    R4_S_CBRANCH_SCC1 .width_ok
    R4_S_ENDPGM
.width_ok:

    R4_S_LSHL_B32        12, 11, R_IMM(2)           ; K * 4
    R4_S_MUL_I32         13, 2, 12
    R4_S_ADD_CO_U32      6, 6, 13
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)

    R4_S_LSHR_B32        15, 11, R_IMM(7)           ; n_iters = K / 128
    R4_S_MOV_B32         16, R_IMM(0)
    R4_S_MOV_B32_LIT     17, 6144                   ; 12 tiles of 128 floats

    R4_V_MOV_B32_E32     1, R_IMM(0)                ; acc
    R4_V_LSHLREV_B32_E32 2, R_IMM(4), 0             ; lane * 16 (b128 offset)

    ; The router is always K=6144. Give its 128 waves 12 independent
    ; cache lines per operand in flight, preserving the accumulation order.
.k_lp:
    %assign t 0
    %rep 12
        R4_GLOBAL_LOAD_B128 4+8*t, 2, 6, 512*t
        R4_GLOBAL_LOAD_B128 8+8*t, 2, 8, 512*t
        %assign t t+1
    %endrep
    %assign t 0
    %rep 12
        R4_S_WAIT_LOADCNT (22-2*t)
        %assign j 0
        %rep 4
            R4_V_FMAC_F32_E32 1, R_VSRC(4+8*t+j), 8+8*t+j
            %assign j j+1
        %endrep
        %assign t t+1
    %endrep

    R4_S_ADD_CO_U32      6, 6, 17
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_ADD_CO_U32      8, 8, 17
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_ADD_CO_U32      16, 16, R_IMM(12)
    R4_S_CMP_LT_U32      16, 15
    R4_S_CBRANCH_SCC1    .k_lp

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
