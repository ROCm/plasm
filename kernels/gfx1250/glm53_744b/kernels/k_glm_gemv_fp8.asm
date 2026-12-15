; ============================================================================
; glm53_744b/kernels/k_glm_gemv_fp8.asm - gfx1250-strict Block-128x128 FP8 GEMV
;
; Computes y[m] = sum_{kb=0..K/128-1} S[(m>>7)*(K>>7) + kb] *
;                 dot(e4m3fn(W[m, kb*128..+127]), x[kb*128..+127])
;
; Exact OCP FP8 E4M3FN (1 sign, 4 exp bias=7, 3 mant, subnormals exact)
; decoded via a 128-entry (512B) positive-magnitude LUT built in LDS at startup:
;   exp = idx >> 3, mant = idx & 7
;   if exp == 0: val = (float)mant * 2^-9 (0x3B000000)
;   else:        val = ((exp + 120) << 23) | (mant << 20)
;
; 1 Wave32 per output row m = tgid_x. Each iter = 128 K-elements (1 FP8 block):
;   - Each lane loads 4 FP8 bytes (B32) + 4 F32 inputs (B128)
;   - Scalar loads 1 F32 block scale S[(m>>7)*(K>>7) + kb]
;
; Kernarg (40B):
;   +0x00: u64 y_out    (f32[M])
;   +0x08: u64 W_fp8    (u8[M, K])
;   +0x10: u64 S_f32    (f32[ceil(M/128), K/128])
;   +0x18: u64 x_f32    (f32[K])
;   +0x20: u32 M
;   +0x24: u32 K        (multiple of 128)
; Launch: block_x = 32, grid_x = M * 32, lds_bytes = 512
; ============================================================================
bits 64
%include "gfx1250_strict.inc"

GFX1250_KERNEL_DESC 256, 40, 512, 24, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = row m
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=y, s[6:7]=W, s[8:9]=S, s[10:11]=x
    R4_S_LOAD_B64        12, 0, 32                  ; s12=M, s13=K
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      2, 12
    R4_S_CBRANCH_SCC1    .row_ok
    R4_S_ENDPGM
.row_ok:

    ; Build 128-entry OCP E4M3FN positive magnitude LUT in LDS[0..508]
    ; 32 lanes x 4 iterations (idx = lane + 32*j)
    R4_S_MOV_B32_LIT     19, 120
    R4_S_MOV_B32_LIT     20, 0x3B000000             ; 2^-9
    %assign _j 0
    %rep 4
    %if _j == 0
    R4_V_MOV_B32_E32     1, R_VSRC(0)
    %else
    R4_V_ADD_NC_U32_E32  1, R_IMM(32), 1
    %endif
    R4_V_LSHRREV_B32_E32 2, R_IMM(3), 1             ; v2 = exp (0..15)
    R4_V_AND_B32_E32     3, R_IMM(7), 1             ; v3 = mant (0..7)
    ; Normal path: ((exp + 120) << 23) | (mant << 20)
    R4_V_ADD_NC_U32_E32  4, 19, 2
    R4_V_LSHLREV_B32_E32 4, R_IMM(23), 4
    R4_V_LSHLREV_B32_E32 5, R_IMM(20), 3
    R4_V_OR_B32_E32      4, R_VSRC(4), 5            ; v4 = normal f32 bits
    ; Subnormal path (exp == 0): float(mant) * 2^-9
    R4_V_CVT_F32_U32_E32 5, R_VSRC(3)
    R4_V_MUL_F32_E32     5, 20, 5                   ; v5 = subnormal f32
    ; Select: vcc = (exp == 0) ? v5 : v4
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 2
    R4_V_CNDMASK_B32_E32 4, R_VSRC(4), 5
    R4_V_LSHLREV_B32_E32 6, R_IMM(2), 1             ; lds byte off = idx * 4
    R4_DS_STORE_B32      6, 4, 0
    %assign _j _j + 1
    %endrep
    R4_S_WAIT_DSCNT      0

    ; Advance W_fp8 by m * K
    R4_S_MUL_I32         14, 2, 13
    R4_S_ADD_CO_U32      6, 6, 14
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)

    ; Advance S_f32 by (m >> 7) * (K >> 7) * 4
    R4_S_LSHR_B32        14, 13, R_IMM(7)           ; s14 = n_blocks = K / 128
    R4_S_LSHR_B32        15, 2, R_IMM(7)            ; s15 = m >> 7
    R4_S_MUL_I32         15, 15, 14                 ; scale row offset in f32s
    R4_S_LSHL_B32        15, 15, R_IMM(2)           ; bytes
    R4_S_ADD_CO_U32      8, 8, 15
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)

    ; Loop setup
    R4_S_MOV_B32         15, R_IMM(0)               ; kb = 0
    R4_S_MOV_B32_LIT     16, 128                    ; W stride = 128B
    R4_S_MOV_B32_LIT     17, 512                    ; x stride = 512B
    R4_S_MOV_B32_LIT     19, 0x7F
    R4_S_MOV_B32_LIT     20, 0x80

    R4_V_MOV_B32_E32     1, R_IMM(0)                ; v1 = acc = 0.0f
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 0             ; v2 = lane * 4 (W B32 off)
    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 0             ; v3 = lane * 16 (x B128 off)

.k_lp:
    R4_S_LOAD_B32        18, 8, 0                   ; s18 = w_scale for this 128-K block
    R4_GLOBAL_LOAD_B32   5, 2, 6, 0                 ; v5 = 4 x FP8 bytes
    R4_GLOBAL_LOAD_B128  8, 3, 10, 0                ; v[8:11] = 4 x F32 inputs
    R4_S_WAIT_LOADCNT    0

    R4_V_MOV_B32_E32     7, R_IMM(0)                ; v7 = block_dot = 0.0f

    %assign _b 0
    %rep 4
    %if _b > 0
    R4_V_LSHRREV_B32_E32 5, R_IMM(8), 5
    %endif
    R4_V_AND_B32_E32     12, 19, 5                  ; mag_idx = byte & 0x7F
    R4_V_LSHLREV_B32_E32 12, R_IMM(2), 12
    R4_DS_LOAD_B32       13, 12, 0
    R4_V_AND_B32_E32     14, 20, 5                  ; sign = byte & 0x80
    R4_V_LSHLREV_B32_E32 14, R_IMM(24), 14          ; << 24 -> bit 31
    R4_S_WAIT_DSCNT      0
    R4_V_OR_B32_E32      13, R_VSRC(13), 14
    R4_V_FMAC_F32_E32    7, R_VSRC(13), (8 + _b)
    %assign _b _b + 1
    %endrep

    R4_S_WAIT_KMCNT      0
    R4_V_FMAC_F32_E32    1, 18, 7                   ; acc += w_scale * block_dot

    R4_S_ADD_CO_U32      6, 6, 16
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_ADD_CO_U32      8, 8, R_IMM(4)
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 17
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_ADD_CO_U32      15, 15, R_IMM(1)
    R4_S_CMP_LT_U32      15, 14
    R4_S_CBRANCH_SCC1    .k_lp

    ; Wave32 DPP reduction -> lane 0 stores y[m]
    R4_WAVE32_SUM_F32    1, 12
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 21, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_S_LSHL_B32        22, 2, R_IMM(2)
    R4_V_MOV_B32_E32     13, 22
    R4_GLOBAL_STORE_B32  13, 1, 4, 0
    R4_S_WAIT_STORECNT   0
.done:
    R4_S_ENDPGM
