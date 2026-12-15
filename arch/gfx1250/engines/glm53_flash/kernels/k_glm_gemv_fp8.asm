; ============================================================================
; glm53_flash/kernels/k_glm_gemv_fp8.asm - gfx1250-strict 128x128 Block FP8 GEMV
;
; Computes y_f32[n] = dot(dequant_fp8(W[n,:], S[n/128, k/128]), x_f32[:])
; Uses precomputed exact 256-entry OCP E4M3FN -> F32 LUT copied to LDS[0..1023].
; 1 Wave32 (32 lanes) per output row n = tgid_x; 4 elems/lane = 128 K/iter
; (1 exact 128-element FP8 scale block per iteration!).
;
; Kernarg (48B):
;   +0x00: u64 y_out    (f32[N])
;   +0x08: u64 x_in     (f32[K])
;   +0x10: u64 W_fp8    (u8[N, K])
;   +0x18: u64 S_f32    (f32[N/128, K/128])
;   +0x20: u64 fp8_lut  (f32[256])
;   +0x28: u32 N
;   +0x2C: u32 K        (multiple of 128)
; Launch: block_x = 32, grid_x = N * 32, lds_bytes = 1024
; ============================================================================
bits 64
%include "gfx1250_strict.inc"

GFX1250_KERNEL_DESC 256, 48, 1024, 24, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = row n
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=y, s[6:7]=x, s[8:9]=W, s[10:11]=S
    R4_S_LOAD_B128       12, 0, 32                  ; s[12:13]=lut, s14=N, s15=K
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      2, 14
    R4_S_CBRANCH_SCC1    .ok
    R4_S_ENDPGM
.ok:
    ; Load 256-entry FP8 LUT into LDS[0..1023]: 32 lanes x 8 dwords = 256 entries
    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 0             ; v1 = lane * 4
    %assign _u 0
    %rep 8
    R4_GLOBAL_LOAD_B32   4, 1, 12, (_u * 128)
    R4_S_WAIT_LOADCNT    0
    R4_DS_STORE_B32      1, 4, (_u * 128)
    %assign _u _u + 1
    %endrep
    R4_S_WAIT_DSCNT      0

    ; W += n * K (max 16384 * 4096 = 64 MB < 4 GB)
    R4_S_MUL_I32         16, 2, 15
    R4_S_ADD_CO_U32      8, 8, 16
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)

    ; S += (n / 128) * (K / 128) * 4
    R4_S_LSHR_B32        18, 15, R_IMM(7)           ; s18 = n_blocks = K / 128
    R4_S_LSHR_B32        16, 2,  R_IMM(7)           ; n / 128
    R4_S_MUL_I32         16, 16, 18
    R4_S_LSHL_B32        16, 16, R_IMM(2)
    R4_S_ADD_CO_U32      10, 10, 16
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

    R4_S_MOV_B32         19, R_IMM(0)               ; blk = 0
    R4_S_MOV_B32_LIT     20, 128                    ; W stride = 128 B
    R4_S_MOV_B32_LIT     21, 512                    ; x stride = 128 * 4 B
    R4_S_MOV_B32_LIT     22, 0xFF

    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 0             ; v1 = lane * 4 (4 FP8 bytes)
    R4_V_LSHLREV_B32_E32 2, R_IMM(4), 0             ; v2 = lane * 16 (4 F32)
    R4_V_MOV_B32_E32     3, R_IMM(0)                ; v3 = acc

.blk_lp:
    R4_S_LOAD_B32        23, 10, 0                  ; s23 = block scale F32
    R4_GLOBAL_LOAD_B32   4,  1, 8, 0                ; v4 = 4 FP8 bytes
    R4_GLOBAL_LOAD_B128  8,  2, 6, 0                ; v[8:11] = 4 F32 inputs
    R4_S_WAIT_KMCNT      0
    R4_S_WAIT_LOADCNT    0

    R4_V_MOV_B32_E32     5, R_IMM(0)                ; v5 = block dot

    ; Byte 0
    R4_V_AND_B32_E32     12, 22, 4
    R4_V_LSHLREV_B32_E32 12, R_IMM(2), 12
    R4_DS_LOAD_B32       13, 12, 0
    ; Byte 1
    R4_V_LSHRREV_B32_E32 14, R_IMM(8), 4
    R4_V_AND_B32_E32     14, 22, 14
    R4_V_LSHLREV_B32_E32 14, R_IMM(2), 14
    R4_DS_LOAD_B32       15, 14, 0
    ; Byte 2
    R4_V_LSHRREV_B32_E32 16, R_IMM(16), 4
    R4_V_AND_B32_E32     16, 22, 16
    R4_V_LSHLREV_B32_E32 16, R_IMM(2), 16
    R4_DS_LOAD_B32       17, 16, 0
    ; Byte 3
    R4_V_LSHRREV_B32_E32 18, R_IMM(24), 4
    R4_V_LSHLREV_B32_E32 18, R_IMM(2), 18
    R4_DS_LOAD_B32       19, 18, 0
    R4_S_WAIT_DSCNT      0

    R4_V_FMAC_F32_E32    5, R_VSRC(13), 8
    R4_V_FMAC_F32_E32    5, R_VSRC(15), 9
    R4_V_FMAC_F32_E32    5, R_VSRC(17), 10
    R4_V_FMAC_F32_E32    5, R_VSRC(19), 11

    R4_V_FMAC_F32_E32    3, 23, 5                   ; acc += scale * block_dot

    R4_S_ADD_CO_U32      8, 8, 20
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_ADD_CO_U32      6, 6, 21
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, R_IMM(4)
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_ADD_CO_U32      19, 19, R_IMM(1)
    R4_S_CMP_LT_U32      19, 18
    R4_S_CBRANCH_SCC1    .blk_lp

    R4_WAVE32_SUM_F32    3, 4

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 24, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_S_LSHL_B32        16, 2, R_IMM(2)
    R4_V_MOV_B32_E32     1, 16
    R4_GLOBAL_STORE_B32  1, 3, 4, 0
    R4_S_WAIT_STORECNT   0
.done:
    R4_S_ENDPGM
