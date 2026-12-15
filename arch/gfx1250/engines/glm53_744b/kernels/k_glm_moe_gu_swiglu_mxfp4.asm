; ============================================================================
; glm53_744b/kernels/k_glm_moe_gu_swiglu_mxfp4.asm - EP8 Routed Gate+Up+SwiGLU
;
; For each slot s in 0..7 and row m in 0..2047 (tgid = s * 2048 + m):
;   - Reads e = local_ids[s]. If e < 0 (not on this GPU), exits immediately!
;   - Computes g = dot(dequant_mxfp4(W_gate[e, m]), x)
;              u = dot(dequant_mxfp4(W_up[e, m]),   x)
;   - Stores h[s, m] = (g / (1 + exp(-g))) * u
;
; K = 6144 (48 iters of 128), M = 2048.
; Expert strides:
;   W_gate / W_up: 2048 * 3072 = 6,291,456 bytes (0x600000) per expert
;   S_gate / S_up: 2048 * 192  =   393,216 bytes (0x060000) per expert
;
; Kernarg (56B):
;   +0x00: u64 h_out        (f32[8, 2048])
;   +0x08: u64 W_gate       (u8[32, 2048, 3072])
;   +0x10: u64 S_gate       (u8[32, 2048, 192])
;   +0x18: u64 W_up         (u8[32, 2048, 3072])
;   +0x20: u64 S_up         (u8[32, 2048, 192])
;   +0x28: u64 x_f32        (f32[6144])
;   +0x30: u64 local_ids    (i32[8])
; Launch: block_x = 32, grid_x = 8 * 2048 * 32, lds_bytes = 32
; ============================================================================
bits 64
%include "gfx1250_strict.inc"

GFX1250_KERNEL_DESC 256, 56, 32, 28, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = s * 2048 + m
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=h, s[6:7]=Wg, s[8:9]=Sg, s[10:11]=Wu
    R4_S_LOAD_B128       12, 0, 32                  ; s[12:13]=Su, s[14:15]=x
    R4_S_LOAD_B64        16, 0, 48                  ; s[16:17]=local_ids
    R4_S_WAIT_KMCNT      0

    ; slot s = tgid >> 11 (0..7), row m = tgid & 2047
    R4_S_LSHR_B32        18, 2, R_IMM(11)           ; s18 = slot
    R4_S_MOV_B32_LIT     19, 2047
    R4_S_AND_B32         19, 2, 19                  ; s19 = m

    ; Load e = local_ids[slot]
    R4_S_LSHL_B32        20, 18, R_IMM(2)
    R4_S_ADD_CO_U32      16, 16, 20
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_S_LOAD_B32        20, 16, 0                  ; s20 = e (0..31 or -1)
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      20, R_IMM(32)              ; unsigned < 32 rejects -1!
    R4_S_CBRANCH_SCC1    .active
    R4_S_ENDPGM
.active:

    ; Init 8-entry E2M1 mag LUT in LDS[0..28]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 21, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .lut_done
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
.lut_done:
    R4_S_MOV_B32         S_EXEC_LO, 21

    ; W offset = e * 0x600000 + m * 3072 = (e * 2048 + m) * 3072
    ; S offset = (e * 2048 + m) * 192
    R4_S_LSHL_B32        21, 20, R_IMM(11)          ; e * 2048
    R4_S_ADD_CO_U32      21, 21, 19                 ; row_global = e * 2048 + m (max 65535)
    R4_S_MOV_B32_LIT     22, 3072
    R4_S_MUL_I32         23, 21, 22                 ; W byte off (max 201M, fits u32!)
    R4_S_ADD_CO_U32      6,  6,  23
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 23
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

    R4_S_MOV_B32_LIT     22, 192
    R4_S_MUL_I32         23, 21, 22                 ; S byte off
    R4_S_ADD_CO_U32      8,  8,  23
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)
    R4_S_ADD_CO_U32      12, 12, 23
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)

    ; Loop 48 iters (K = 6144 / 128)
    R4_S_MOV_B32         21, R_IMM(48)
    R4_S_MOV_B32         22, R_IMM(0)
    R4_S_MOV_B32_LIT     23, 64                     ; W stride
    R4_S_MOV_B32_LIT     24, 512                    ; x stride

    R4_V_MOV_B32_E32     1, R_IMM(0)                ; acc_gate
    R4_V_MOV_B32_E32     2, R_IMM(0)                ; acc_up
    R4_V_LSHLREV_B32_E32 3, R_IMM(1), 0             ; v3 = lane * 2 (W u16 off)
    R4_V_LSHLREV_B32_E32 4, R_IMM(4), 0             ; v4 = lane * 16 (x b128 off)
    R4_V_LSHRREV_B32_E32 5, R_IMM(3), 0             ; v5 = lane >> 3 (S u8 off)

.k_lp:
    R4_GLOBAL_LOAD_U16   6,  3, 6,  0               ; v6 = Wg 4 nibs
    R4_GLOBAL_LOAD_U8    7,  5, 8,  0               ; v7 = Sg e8m0
    R4_GLOBAL_LOAD_U16   8,  3, 10, 0               ; v8 = Wu 4 nibs
    R4_GLOBAL_LOAD_U8    9,  5, 12, 0               ; v9 = Su e8m0
    R4_GLOBAL_LOAD_B128  10, 4, 14, 0               ; v[10:13] = 4 F32 x
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHLREV_B32_E32 7, R_IMM(23), 7            ; scale_g
    R4_V_LSHLREV_B32_E32 9, R_IMM(23), 9            ; scale_u
    R4_V_MOV_B32_E32     14, R_IMM(0)               ; bdot_g
    R4_V_MOV_B32_E32     15, R_IMM(0)               ; bdot_u

    %assign _n 0
    %rep 4
    %if _n > 0
    R4_V_LSHRREV_B32_E32 6, R_IMM(4), 6
    R4_V_LSHRREV_B32_E32 8, R_IMM(4), 8
    %endif
    ; Gate nibble
    R4_V_AND_B32_E32     16, R_IMM(7), 6
    R4_V_LSHLREV_B32_E32 16, R_IMM(2), 16
    R4_DS_LOAD_B32       17, 16, 0
    R4_V_AND_B32_E32     18, R_IMM(8), 6
    R4_V_LSHLREV_B32_E32 18, R_IMM(28), 18
    ; Up nibble
    R4_V_AND_B32_E32     19, R_IMM(7), 8
    R4_V_LSHLREV_B32_E32 19, R_IMM(2), 19
    R4_DS_LOAD_B32       20, 19, 0
    R4_V_AND_B32_E32     21, R_IMM(8), 8
    R4_V_LSHLREV_B32_E32 21, R_IMM(28), 21
    R4_S_WAIT_DSCNT      0
    R4_V_OR_B32_E32      17, R_VSRC(17), 18
    R4_V_FMAC_F32_E32    14, R_VSRC(17), (10 + _n)
    R4_V_OR_B32_E32      20, R_VSRC(20), 21
    R4_V_FMAC_F32_E32    15, R_VSRC(20), (10 + _n)
    %assign _n _n + 1
    %endrep

    R4_V_FMAC_F32_E32    1, R_VSRC(14), 7
    R4_V_FMAC_F32_E32    2, R_VSRC(15), 9

    R4_S_ADD_CO_U32      6,  6,  23
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_S_ADD_CO_U32      8,  8,  R_IMM(4)
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 23
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_ADD_CO_U32      12, 12, R_IMM(4)
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)
    R4_S_ADD_CO_U32      14, 14, 24
    R4_S_ADD_CO_CI_U32   15, 15, R_IMM(0)
    R4_S_ADD_CO_U32      22, 22, R_IMM(1)
    R4_S_CMP_LT_U32      22, 21
    R4_S_CBRANCH_SCC1    .k_lp

    R4_WAVE32_SUM_F32    1, 16                      ; v1 = gate
    R4_WAVE32_SUM_F32    2, 16                      ; v2 = up

    ; Lane 0 computes silu(gate) * up and stores to h_out[tgid]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_V_MUL_F32_LIT     3, 0xBFB8AA3B, 1           ; -gate * log2(e)
    R4_V_EXP_F32_E32     3, R_VSRC(3)               ; exp(-gate)
    R4_V_ADD_F32_E32     3, R_F1, 3                 ; 1 + exp(-gate)
    R4_V_RCP_F32_E32     3, R_VSRC(3)               ; sigmoid(gate)
    R4_V_MUL_F32_E32     1, R_VSRC(1), 3            ; silu(gate)
    R4_V_MUL_F32_E32     1, R_VSRC(1), 2            ; silu(gate) * up
    R4_S_LSHL_B32        26, 2, R_IMM(2)            ; tgid * 4
    R4_V_MOV_B32_E32     4, 26
    R4_GLOBAL_STORE_B32  4, 1, 4, 0
    R4_S_WAIT_STORECNT   0
.done:
    R4_S_ENDPGM
