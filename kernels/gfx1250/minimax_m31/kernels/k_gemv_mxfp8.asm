; ============================================================================
; minimax_m31/kernels/k_gemv_mxfp8.asm - gfx1250 OCP MXFP8 (F8_E4M3 + E8M0) GEMV
;
; Computes y[m] = dot(dequant_mxfp8(W[m, :]), x[:]) for m = 0..M-1.
; Optional accumulate mode (flags & 1): y[m] += dot.
;
; OCP MXFP8 layout (Quark / MiniMax M3.1):
;   - W_fp8:  [M, K] F8_E4M3FN (1 byte per weight)
;   - S_e8m0: [M, K/32] uint8 (scale_f32 = (u32)e8m0 << 23)
;   - x_f32:  [K] float32
;
; Exact branchless IEEE FP8 E4M3FN -> F32 (ZERO LDS, 0 mismatches across all 254 values):
;   sign = (b & 0x80) << 24
;   e    = (b >> 3) & 0xF
;   norm = sign | (((b & 0x7F) + 960) << 20)     ; 120 << 3 = 960
;   sub  = sign | float_bits((float)(b & 7) * 2^-9)
;   val  = (e == 0) ? sub : norm
;
; 1 Wave32 per row m = tgid_x. Each iter processes 128 K-elements (4 blocks of 32):
;   - Each lane reads 4 FP8 bytes (B32) + 4 F32 inputs (B128) + 1 E8M0 scale byte (lane >> 3)
;
; Kernarg (48B):
;   +0x00: u64 y_out  (f32[M])
;   +0x08: u64 W_fp8  (u8[M, K])
;   +0x10: u64 S_e8m0 (u8[M, K/32])
;   +0x18: u64 x_f32  (f32[K])
;   +0x20: u32 M
;   +0x24: u32 K (multiple of 128: 6144, 1536, 1024, 384)
;   +0x28: u32 flags (bit 0: accumulate into y_out)
;   +0x2C: u32 _pad
; Launch: block_x = 32, grid_x = M * 32, lds_bytes = 0
; ============================================================================
bits 64
%include "gfx1250_strict.inc"

GFX1250_KERNEL_DESC 256, 48, 0, 24, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = row m
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=y, s[6:7]=W, s[8:9]=S, s[10:11]=x
    R4_S_LOAD_B128       12, 0, 32                  ; s12=M, s13=K, s14=flags
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      2, 12
    R4_S_CBRANCH_SCC1    .row_ok
    R4_S_ENDPGM
.row_ok:

    ; Advance W by m * K and S by m * (K/32)
    R4_S_MUL_I32         16, 2, 13
    R4_S_ADD_CO_U32      6, 6, 16
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)

    R4_S_LSHR_B32        15, 13, R_IMM(5)           ; K/32
    R4_S_MUL_I32         16, 2, 15
    R4_S_ADD_CO_U32      8, 8, 16
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)

    R4_S_LSHR_B32        19, 13, R_IMM(7)           ; s19 = n_iters = K / 128
    R4_S_MOV_B32         20, R_IMM(0)               ; s20 = iter
    R4_S_MOV_B32_LIT     21, 128                    ; W stride = 128 B
    R4_S_MOV_B32_LIT     22, 4                      ; S stride = 4 B
    R4_S_MOV_B32_LIT     23, 512                    ; x stride = 512 B
    R4_S_MOV_B32_LIT     24, 960                    ; 120 << 3
    R4_S_MOV_B32_LIT     25, 0x3B000000             ; 2^-9 = 0.001953125f
    R4_S_MOV_B32_LIT     26, 0x7F
    R4_S_MOV_B32_LIT     27, 0x80

    R4_V_MOV_B32_E32     1, R_IMM(0)                ; v1 = acc
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 0             ; v2 = lane * 4 (W B32 offset)
    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 0             ; v3 = lane * 16 (x B128 offset)
    R4_V_LSHRREV_B32_E32 4, R_IMM(3), 0             ; v4 = lane >> 3 (S u8 offset)

.k_lp:
    R4_GLOBAL_LOAD_B32   5, 2, 6, 0                 ; v5 = 4 x FP8 bytes
    R4_GLOBAL_LOAD_U8    6, 4, 8, 0                 ; v6 = e8m0 scale
    R4_GLOBAL_LOAD_B128  8, 3, 10, 0                ; v[8:11] = 4 x F32 inputs
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHLREV_B32_E32 6, R_IMM(23), 6            ; v6 = scale_f32
    R4_V_MOV_B32_E32     7, R_IMM(0)                ; v7 = block_dot

    ; Decode 4 FP8 bytes in v5 and FMA with v[8..11]
    %assign _bi 0
    %rep 4
    %if _bi > 0
    R4_V_LSHRREV_B32_E32 5, R_IMM(8), 5
    %endif
    ; sign = (b & 0x80) << 24
    R4_V_AND_B32_E32     12, 27, 5
    R4_V_LSHLREV_B32_E32 12, R_IMM(24), 12          ; v12 = sign
    ; norm = sign | (((b & 0x7F) + 960) << 20)
    R4_V_AND_B32_E32     13, 26, 5                  ; v13 = b & 0x7F
    R4_V_ADD_NC_U32_E32  14, 24, 13                 ; (b & 0x7F) + 960
    R4_V_LSHLREV_B32_E32 14, R_IMM(20), 14
    R4_V_OR_B32_E32      14, R_VSRC(14), 12         ; v14 = norm_f32
    ; sub = sign | float((b & 7) * 2^-9)
    R4_V_AND_B32_E32     15, R_IMM(7), 13
    R4_V_CVT_F32_U32_E32 15, R_VSRC(15)
    R4_V_MUL_F32_E32     15, 25, 15
    R4_V_OR_B32_E32      15, R_VSRC(15), 12         ; v15 = sub_f32
    ; e = (b & 0x7F) >> 3; select (e == 0) ? sub : norm
    R4_V_LSHRREV_B32_E32 13, R_IMM(3), 13
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 13               ; vcc = (e == 0)
    R4_V_CNDMASK_B32_E32 14, R_VSRC(14), 15         ; v14 = decoded FP8 f32
    R4_V_FMAC_F32_E32    7, R_VSRC(14), (8 + _bi)
    %assign _bi _bi + 1
    %endrep

    R4_V_FMAC_F32_E32    1, R_VSRC(7), 6

    R4_S_ADD_CO_U32      6, 6, 21
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_ADD_CO_U32      8, 8, 22
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 23
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_ADD_CO_U32      20, 20, R_IMM(1)
    R4_S_CMP_LT_U32      20, 19
    R4_S_CBRANCH_SCC1    .k_lp

    R4_WAVE32_SUM_F32    1, 12

    ; Lane 0 stores (or accumulates) y[m]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 16, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_S_LSHL_B32        17, 2, R_IMM(2)
    R4_S_ADD_CO_U32      4, 4, 17
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_V_MOV_B32_E32     2, R_IMM(0)
    R4_S_AND_B32         18, 14, R_IMM(1)
    R4_S_CMP_EQ_U32      18, R_IMM(0)
    R4_S_CBRANCH_SCC1    .store_only
    R4_GLOBAL_LOAD_B32   3, 2, 4, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     1, R_VSRC(1), 3
.store_only:
    R4_GLOBAL_STORE_B32  2, 1, 4, 0
.done:
    R4_S_ENDPGM
