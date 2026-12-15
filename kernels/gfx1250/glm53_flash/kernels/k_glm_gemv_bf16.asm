; ============================================================================
; glm53_flash/kernels/k_glm_gemv_bf16.asm - gfx1250-strict General BF16 GEMV
;
; Computes y_f32[n] = dot(bf16_to_f32(W_bf16[n, :]), x_f32[:]) for n = 0..N-1.
; Supports ANY N and ANY K multiple of 64 (128, 512, 4096, 8192, 16384).
; 1 Wave32 (32 lanes) per output row n = tgid_x; 2 elems/lane = 64 K/iter.
;
; Kernarg (32B):
;   +0x00: u64 y_out    (f32[N])
;   +0x08: u64 x_in     (f32[K])
;   +0x10: u64 W_bf16   (bf16[N, K])
;   +0x18: u32 N
;   +0x1C: u32 K        (multiple of 64)
; Launch: block_x = 32, grid_x = N * 32, lds_bytes = 0
; ============================================================================
bits 64
%include "gfx1250_strict.inc"

GFX1250_KERNEL_DESC 256, 32, 0, 16, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = row n
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=y, s[6:7]=x, s[8:9]=W, s10=N, s11=K
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      2, 10
    R4_S_CBRANCH_SCC1    .ok
    R4_S_ENDPGM
.ok:
    ; W += n * K * 2 (max 154880 * 4096 * 2 = 1.27 GB < 4 GB)
    R4_S_LSHL_B32        12, 11, R_IMM(1)           ; s12 = row_bytes = K * 2
    R4_S_MUL_I32         13, 2, 12
    R4_S_ADD_CO_U32      8, 8, 13
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)

    R4_S_LSHR_B32        15, 11, R_IMM(6)           ; n_iters = K / 64
    R4_S_MOV_B32         16, R_IMM(0)               ; iter = 0
    R4_S_MOV_B32_LIT     17, 128                    ; W stride = 64 * 2 B
    R4_S_MOV_B32_LIT     18, 256                    ; x stride = 64 * 4 B
    R4_S_MOV_B32_LIT     19, 0xFFFF0000

    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 0             ; v1 = lane * 4 (2 BF16 = 4 B)
    R4_V_LSHLREV_B32_E32 2, R_IMM(3), 0             ; v2 = lane * 8 (2 F32 = 8 B)
    R4_V_MOV_B32_E32     3, R_IMM(0)                ; v3 = acc

.k_lp:
    R4_GLOBAL_LOAD_B32   4, 1, 8, 0                 ; v4 = {w_hi, w_lo} (2 BF16)
    R4_GLOBAL_LOAD_B64   6, 2, 6, 0                 ; v[6:7] = {x0, x1} (2 F32)
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHLREV_B32_E32 8, R_IMM(16), 4            ; w0 f32
    R4_V_AND_B32_E32     9, 19, 4                   ; w1 f32
    R4_V_FMAC_F32_E32    3, R_VSRC(8), 6
    R4_V_FMAC_F32_E32    3, R_VSRC(9), 7

    R4_S_ADD_CO_U32      8, 8, 17
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_ADD_CO_U32      6, 6, 18
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_ADD_CO_U32      16, 16, R_IMM(1)
    R4_S_CMP_LT_U32      16, 15
    R4_S_CBRANCH_SCC1    .k_lp

    R4_WAVE32_SUM_F32    3, 4

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 20, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_S_LSHL_B32        13, 2, R_IMM(2)
    R4_V_MOV_B32_E32     1, 13
    R4_GLOBAL_STORE_B32  1, 3, 4, 0
    R4_S_WAIT_STORECNT   0
.done:
    R4_S_ENDPGM
