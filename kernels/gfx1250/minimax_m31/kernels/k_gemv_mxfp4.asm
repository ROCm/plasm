; ============================================================================
; minimax_m31/kernels/k_gemv_mxfp4.asm - gfx1250 OCP MXFP4 GEMV (w/ scale+accum)
;
; Computes y[m] = dot(dequant_mxfp4(W[m, :]), x[:]) * scale_out
; If (flags & 1): y[m] += dot * scale_out.
;
; Kernarg (48B):
;   +0x00: u64 y_out   (f32[M])
;   +0x08: u64 W_fp4   (u8[M, K/2])
;   +0x10: u64 S_e8m0  (u8[M, K/32])
;   +0x18: u64 x_f32   (f32[K])
;   +0x20: u32 M
;   +0x24: u32 K (multiple of 128: 6144 or 3072)
;   +0x28: f32 scale_out (1.0f or router weight)
;   +0x2C: u32 flags (bit 0: accumulate into y_out)
; Launch: block_x = 32, grid_x = M * 32, lds_bytes = 32
; ============================================================================
bits 64
%include "gfx1250_strict.inc"

GFX1250_KERNEL_DESC 256, 48, 32, 24, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = row m
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=y, s[6:7]=W, s[8:9]=S, s[10:11]=x
    R4_S_LOAD_B128       12, 0, 32                  ; s12=M, s13=K, s14=scale_out, s15=flags
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      2, 12
    R4_S_CBRANCH_SCC1    .row_ok
    R4_S_ENDPGM
.row_ok:

    ; Initialize 8-entry E2M1 positive magnitude LUT in LDS[0..28]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 16, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .lut_done
    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_V_MOV_B32_LIT     2, 0x00000000              ; 0.0f
    R4_DS_STORE_B32      1, 2, 0
    R4_V_MOV_B32_LIT     2, 0x3F000000              ; 0.5f
    R4_DS_STORE_B32      1, 2, 4
    R4_V_MOV_B32_LIT     2, 0x3F800000              ; 1.0f
    R4_DS_STORE_B32      1, 2, 8
    R4_V_MOV_B32_LIT     2, 0x3FC00000              ; 1.5f
    R4_DS_STORE_B32      1, 2, 12
    R4_V_MOV_B32_LIT     2, 0x40000000              ; 2.0f
    R4_DS_STORE_B32      1, 2, 16
    R4_V_MOV_B32_LIT     2, 0x40400000              ; 3.0f
    R4_DS_STORE_B32      1, 2, 20
    R4_V_MOV_B32_LIT     2, 0x40800000              ; 4.0f
    R4_DS_STORE_B32      1, 2, 24
    R4_V_MOV_B32_LIT     2, 0x40C00000              ; 6.0f
    R4_DS_STORE_B32      1, 2, 28
    R4_S_WAIT_DSCNT      0
.lut_done:
    R4_S_MOV_B32         S_EXEC_LO, 16

    ; Advance W by m * (K/2), S by m * (K/32)
    R4_S_LSHR_B32        17, 13, R_IMM(1)
    R4_S_MUL_I32         18, 2, 17
    R4_S_ADD_CO_U32      6, 6, 18
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)

    R4_S_LSHR_B32        17, 13, R_IMM(5)
    R4_S_MUL_I32         18, 2, 17
    R4_S_ADD_CO_U32      8, 8, 18
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)

    R4_S_LSHR_B32        18, 13, R_IMM(7)           ; n_iters = K / 128
    R4_S_MOV_B32         19, R_IMM(0)
    R4_S_MOV_B32_LIT     20, 64
    R4_S_MOV_B32_LIT     21, 4
    R4_S_MOV_B32_LIT     22, 512

    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_V_LSHLREV_B32_E32 2, R_IMM(1), 0
    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 0
    R4_V_LSHRREV_B32_E32 4, R_IMM(3), 0

.k_lp:
    R4_GLOBAL_LOAD_U16   5, 2, 6, 0
    R4_GLOBAL_LOAD_U8    6, 4, 8, 0
    R4_GLOBAL_LOAD_B128  8, 3, 10, 0
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHLREV_B32_E32 6, R_IMM(23), 6
    R4_V_MOV_B32_E32     7, R_IMM(0)

    %assign _ni 0
    %rep 4
    %if _ni > 0
    R4_V_LSHRREV_B32_E32 5, R_IMM(4), 5
    %endif
    R4_V_AND_B32_E32     12, R_IMM(7), 5
    R4_V_LSHLREV_B32_E32 12, R_IMM(2), 12
    R4_DS_LOAD_B32       13, 12, 0
    R4_V_AND_B32_E32     14, R_IMM(8), 5
    R4_V_LSHLREV_B32_E32 14, R_IMM(28), 14
    R4_S_WAIT_DSCNT      0
    R4_V_OR_B32_E32      13, R_VSRC(13), 14
    R4_V_FMAC_F32_E32    7, R_VSRC(13), (8 + _ni)
    %assign _ni _ni + 1
    %endrep

    R4_V_FMAC_F32_E32    1, R_VSRC(7), 6

    R4_S_ADD_CO_U32      6, 6, 20
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_ADD_CO_U32      8, 8, 21
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 22
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_ADD_CO_U32      19, 19, R_IMM(1)
    R4_S_CMP_LT_U32      19, 18
    R4_S_CBRANCH_SCC1    .k_lp

    R4_WAVE32_SUM_F32    1, 12

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 16, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_V_MUL_F32_E32     1, 14, 1                   ; acc *= scale_out
    R4_S_LSHL_B32        17, 2, R_IMM(2)
    R4_S_ADD_CO_U32      4, 4, 17
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_V_MOV_B32_E32     2, R_IMM(0)
    R4_S_AND_B32         18, 15, R_IMM(1)
    R4_S_CMP_EQ_U32      18, R_IMM(0)
    R4_S_CBRANCH_SCC1    .store_only
    R4_GLOBAL_LOAD_B32   3, 2, 4, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     1, R_VSRC(1), 3
.store_only:
    R4_GLOBAL_STORE_B32  2, 1, 4, 0
.done:
    R4_S_ENDPGM
