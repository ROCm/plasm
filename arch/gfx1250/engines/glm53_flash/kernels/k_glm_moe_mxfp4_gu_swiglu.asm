; ============================================================================
; glm53_flash/kernels/k_glm_moe_mxfp4_gu_swiglu.asm - gfx1250-strict
;   GPU-Indirect Quark MXFP4 Gate+Up+Clamped-SwiGLU (limit = 10.0f)
;
; Processes n_slots (8 for routed experts, 1 for shared expert) in 1 dispatch!
; For each slot s in 0..n_slots-1 and output row m in 0..2047:
;   - Reads e = local_ids[s]. If e < 0, exits immediately!
;   - Computes g = dot(dequant_mxfp4(W_gate[e, m, :]), x[:])
;   - Computes u = dot(dequant_mxfp4(W_up[e, m, :]),   x[:])
;   - Clamped SwiGLU: out[s, m] = silu(min(g, 10.0f)) * clamp(u, -10.0f, 10.0f)
;
; Parallelism: 1 Wave32 (32 lanes) per (s, m): tgid = s * 2048 + m!
;   K = 4096 -> 32 iterations of 128 K-elements (4 MXFP4 blocks of 32/iter).
;   Uses 8-entry E2M1 positive mag LUT in LDS[0..28].
;
; Kernarg (64B):
;   +0x00: u64 out_mid     (f32[n_slots, 2048])
;   +0x08: u64 x_in        (f32[4096])
;   +0x10: u64 local_ids   (i32[n_slots])
;   +0x18: u64 W_gate      (u8[n_exp, 2048, 2048])
;   +0x20: u64 S_gate      (u8[n_exp, 2048, 128])
;   +0x28: u64 W_up        (u8[n_exp, 2048, 2048])
;   +0x30: u64 S_up        (u8[n_exp, 2048, 128])
;   +0x38: u32 n_slots     (8 or 1)
;   +0x3C: u32 _pad
; Launch: block_x = 32, grid_x = n_slots * 2048 * 32, lds_bytes = 32
; ============================================================================
bits 64
%include "gfx1250_strict.inc"

GFX1250_KERNEL_DESC 256, 64, 32, 28, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid = s*2048 + m
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=out, s[6:7]=x, s[8:9]=ids, s[10:11]=Wg
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=Sg, s[14:15]=Wu, s[16:17]=Su, s18=n_slots
    R4_S_WAIT_KMCNT      0

    ; s19 = s = tgid >> 11, s20 = m = tgid & 2047
    R4_S_LSHR_B32        19, 2, R_IMM(11)
    R4_S_MOV_B32_LIT     21, 2047
    R4_S_AND_B32         20, 2, 21

    ; Load e = local_ids[s]
    R4_S_LSHL_B32        21, 19, R_IMM(2)
    R4_S_ADD_CO_U32      8, 8, 21
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_LOAD_B32        22, 8, 0                   ; s22 = local expert id e
    R4_S_WAIT_KMCNT      0

    ; If e < 0 (bit 31 set, i.e. unsigned >= 0x80000000), exit!
    R4_S_MOV_B32_LIT     21, 0x80000000
    R4_S_CMP_GE_U32      22, 21
    R4_S_CBRANCH_SCC0    .active
    R4_S_ENDPGM
.active:

    ; Init 8-entry E2M1 mag LUT in LDS[0..28]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 23, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .lut_ok
    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_V_MOV_B32_LIT     2, 0x00000000
    R4_DS_STORE_B32      1, 2, 0
    R4_V_MOV_B32_LIT     2, 0x3F000000
    R4_DS_STORE_B32      1, 2, 4
    R4_V_MOV_B32_LIT     2, 0x3F800000
    R4_DS_STORE_B32      1, 2, 8
    R4_V_MOV_B32_LIT     2, 0x3FC00000
    R4_DS_STORE_B32      1, 2, 12
    R4_V_MOV_B32_LIT     2, 0x40000000
    R4_DS_STORE_B32      1, 2, 16
    R4_V_MOV_B32_LIT     2, 0x40400000
    R4_DS_STORE_B32      1, 2, 20
    R4_V_MOV_B32_LIT     2, 0x40800000
    R4_DS_STORE_B32      1, 2, 24
    R4_V_MOV_B32_LIT     2, 0x40C00000
    R4_DS_STORE_B32      1, 2, 28
    R4_S_WAIT_DSCNT      0
.lut_ok:
    R4_S_MOV_B32         S_EXEC_LO, 23

    ; Global row index = e * 2048 + m
    R4_S_LSHL_B32        24, 22, R_IMM(11)
    R4_S_ADD_CO_U32      24, 24, 20                 ; s24 = g_row = e*2048 + m (max 144*2048 = 294912)

    ; W byte offset = g_row * 2048 (64-bit: lo = g_row<<11, hi = g_row>>21)
    R4_S_LSHL_B32        25, 24, R_IMM(11)
    R4_S_LSHR_B32        26, 24, R_IMM(21)
    R4_S_ADD_CO_U32      10, 10, 25
    R4_S_ADD_CO_CI_U32   11, 11, 26
    R4_S_ADD_CO_U32      14, 14, 25
    R4_S_ADD_CO_CI_U32   15, 15, 26

    ; S byte offset = g_row * 128 (max 37.7 MB < 4 GB)
    R4_S_LSHL_B32        25, 24, R_IMM(7)
    R4_S_ADD_CO_U32      12, 12, 25
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)
    R4_S_ADD_CO_U32      16, 16, 25
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)

    ; Loop K=4096 in 32 iters of 128 K-elems
    R4_S_MOV_B32         27, R_IMM(0)               ; iter = 0
    R4_S_MOV_B32         28, R_IMM(32)              ; 4096 / 128 = 32
    R4_S_MOV_B32_LIT     29, 64                     ; W stride = 64 B
    R4_S_MOV_B32_LIT     30, 512                    ; x stride = 512 B

    R4_V_MOV_B32_E32     1, R_IMM(0)                ; v1 = acc_gate
    R4_V_MOV_B32_E32     2, R_IMM(0)                ; v2 = acc_up
    R4_V_LSHLREV_B32_E32 3, R_IMM(1), 0             ; v3 = lane * 2  (W u16 offset)
    R4_V_LSHLREV_B32_E32 4, R_IMM(4), 0             ; v4 = lane * 16 (x b128 offset)
    R4_V_LSHRREV_B32_E32 5, R_IMM(3), 0             ; v5 = lane >> 3 (S u8 offset)

.k_lp:
    R4_GLOBAL_LOAD_B128  8,  4, 6,  0               ; v[8:11] = 4 x F32 inputs
    R4_GLOBAL_LOAD_U16   12, 3, 10, 0               ; v12 = 4 gate FP4 nibbles
    R4_GLOBAL_LOAD_U8    13, 5, 12, 0               ; v13 = gate e8m0
    R4_GLOBAL_LOAD_U16   14, 3, 14, 0               ; v14 = 4 up FP4 nibbles
    R4_GLOBAL_LOAD_U8    15, 5, 16, 0               ; v15 = up e8m0
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHLREV_B32_E32 13, R_IMM(23), 13          ; gate scale f32
    R4_V_LSHLREV_B32_E32 15, R_IMM(23), 15          ; up scale f32
    R4_V_MOV_B32_E32     6, R_IMM(0)                ; gate block dot
    R4_V_MOV_B32_E32     7, R_IMM(0)                ; up block dot

    %assign _n 0
    %rep 4
    ; Gate nibble
    R4_V_AND_B32_E32     16, R_IMM(7), 12
    R4_V_LSHLREV_B32_E32 16, R_IMM(2), 16
    R4_DS_LOAD_B32       17, 16, 0
    R4_V_AND_B32_E32     18, R_IMM(8), 12
    R4_V_LSHLREV_B32_E32 18, R_IMM(28), 18
    ; Up nibble
    R4_V_AND_B32_E32     19, R_IMM(7), 14
    R4_V_LSHLREV_B32_E32 19, R_IMM(2), 19
    R4_DS_LOAD_B32       20, 19, 0
    R4_V_AND_B32_E32     21, R_IMM(8), 14
    R4_V_LSHLREV_B32_E32 21, R_IMM(28), 21
    R4_S_WAIT_DSCNT      0
    R4_V_OR_B32_E32      17, R_VSRC(17), 18
    R4_V_OR_B32_E32      20, R_VSRC(20), 21
    R4_V_FMAC_F32_E32    6, R_VSRC(17), (8 + _n)
    R4_V_FMAC_F32_E32    7, R_VSRC(20), (8 + _n)
    %if _n < 3
    R4_V_LSHRREV_B32_E32 12, R_IMM(4), 12
    R4_V_LSHRREV_B32_E32 14, R_IMM(4), 14
    %endif
    %assign _n _n + 1
    %endrep

    R4_V_FMAC_F32_E32    1, R_VSRC(6), 13
    R4_V_FMAC_F32_E32    2, R_VSRC(7), 15

    R4_S_ADD_CO_U32      6,  6,  30
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 29
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_ADD_CO_U32      12, 12, R_IMM(4)
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)
    R4_S_ADD_CO_U32      14, 14, 29
    R4_S_ADD_CO_CI_U32   15, 15, R_IMM(0)
    R4_S_ADD_CO_U32      16, 16, R_IMM(4)
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_LT_U32      27, 28
    R4_S_CBRANCH_SCC1    .k_lp

    R4_WAVE32_SUM_F32    1, 6
    R4_WAVE32_SUM_F32    2, 6

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 23, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done

    ; Clamped SwiGLU (limit = 10.0f)
    R4_S_MOV_B32_LIT     31, 0x41200000             ; +10.0f
    R4_S_MOV_B32_LIT     32, 0xC1200000             ; -10.0f
    R4_S_MOV_B32_LIT     33, 0xBFB8AA3B             ; -log2(e)
    R4_V_MIN_NUM_F32_E32 1, 31, 1                   ; min(g, 10)
    R4_V_MAX_NUM_F32_E32 2, 32, 2                   ; max(u, -10)
    R4_V_MIN_NUM_F32_E32 2, 31, 2                   ; min(u, 10)
    R4_V_MUL_F32_E32     6, 33, 1
    R4_V_EXP_F32_E32     6, R_VSRC(6)
    R4_V_ADD_F32_E32     6, R_F1, 6
    R4_V_RCP_F32_E32     6, R_VSRC(6)
    R4_V_MUL_F32_E32     1, R_VSRC(1), 6
    R4_V_MUL_F32_E32     1, R_VSRC(1), 2

    ; Store out_mid[s * 2048 + m] = out_mid[tgid]
    R4_S_LSHL_B32        25, 2, R_IMM(2)
    R4_V_MOV_B32_E32     3, 25
    R4_GLOBAL_STORE_B32  3, 1, 4, 0
    R4_S_WAIT_STORECNT   0
.done:
    R4_S_ENDPGM
