; ============================================================================
; minimax_m31/kernels/k_moe_gu_swigluoai_mxfp4.asm
; gfx1250 GPU-Indirect EP8 Routed Experts Gate + Up + SwiGLU-OAI (OCP MXFP4)
;
; For each slot s in 0..3 and row m in 0..3071 (tgid = s * 4096 + m):
;   - If m >= 3072: exit immediately.
;   - Reads e = local_ids[s]. If e >= 16 (unsigned, rejects -1): exit immediately!
;   - Computes g = dot(dequant_mxfp4(W_gate[e, m]), x)
;              u = dot(dequant_mxfp4(W_up[e, m]),   x)
;   - Stores h_out[s, m] = swigluoai(g, u) (alpha=1.702, limit=7.0).
;
; Fast wide-load design:
;   - 256 K-elements/iter (K=6144 -> 24 iters):
;     * Each lane loads 8 FP4 nibbles (B32) of Wg + 8 FP4 nibbles (B32) of Wu
;     * Single E8M0 scale byte per lane (lane >> 2) for Wg & Wu
;     * 2x B128 loads of x (8 F32s, reused across gate & up!)
;   - Batched LDS LUT loads: 4x DS_LOAD_B32 issued together per WAIT_DSCNT 0!
;
; Kernarg (56B):
;   +0x00: u64 h_out     (f32[4, 3072])
;   +0x08: u64 W_gate    (u8[16, 3072, 3072])
;   +0x10: u64 S_gate    (u8[16, 3072, 192])
;   +0x18: u64 W_up      (u8[16, 3072, 3072])
;   +0x20: u64 S_up      (u8[16, 3072, 192])
;   +0x28: u64 x_f32     (f32[6144])
;   +0x30: u64 local_ids (i32[4])
; Launch: block_x = 32, grid_x = 4 * 4096 * 32, lds_bytes = 32
; ============================================================================
bits 64
%include "gfx1250_strict.inc"

GFX1250_KERNEL_DESC 256, 56, 32, 32, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = s * 4096 + m
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=h, s[6:7]=Wg, s[8:9]=Sg, s[10:11]=Wu
    R4_S_LOAD_B128       12, 0, 32                  ; s[12:13]=Su, s[14:15]=x
    R4_S_LOAD_B64        16, 0, 48                  ; s[16:17]=local_ids
    R4_S_WAIT_KMCNT      0

    R4_S_LSHR_B32        18, 2, R_IMM(12)           ; s18 = slot
    R4_S_MOV_B32_LIT     19, 4095
    R4_S_AND_B32         19, 2, 19                  ; s19 = m
    R4_S_MOV_B32_LIT     20, 3072
    R4_S_CMP_LT_U32      19, 20
    R4_S_CBRANCH_SCC1    .m_ok
    R4_S_ENDPGM
.m_ok:

    R4_S_LSHL_B32        20, 18, R_IMM(2)
    R4_S_ADD_CO_U32      16, 16, 20
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_S_LOAD_B32        20, 16, 0                  ; s20 = e (0..15 or -1)
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      20, R_IMM(16)
    R4_S_CBRANCH_SCC1    .active
    R4_S_ENDPGM
.active:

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

    R4_S_MOV_B32_LIT     22, 3072
    R4_S_MUL_I32         21, 20, 22
    R4_S_ADD_CO_U32      21, 21, 19

    R4_S_MUL_I32         23, 21, 22
    R4_S_ADD_CO_U32      6,  6,  23
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 23
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

    R4_S_MOV_B32_LIT     22, 192
    R4_S_MUL_I32         23, 21, 22
    R4_S_ADD_CO_U32      8,  8,  23
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)
    R4_S_ADD_CO_U32      12, 12, 23
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)

    R4_S_MOV_B32         21, R_IMM(24)
    R4_S_MOV_B32         22, R_IMM(0)
    R4_S_MOV_B32_LIT     23, 128
    R4_S_MOV_B32_LIT     24, 1024

    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_V_MOV_B32_E32     2, R_IMM(0)
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 0
    R4_V_LSHLREV_B32_E32 4, R_IMM(5), 0
    R4_V_LSHRREV_B32_E32 5, R_IMM(2), 0

.k256_lp:
    R4_GLOBAL_LOAD_B32   6,  3, 6,  0
    R4_GLOBAL_LOAD_U8    7,  5, 8,  0
    R4_GLOBAL_LOAD_B32   26, 3, 10, 0
    R4_GLOBAL_LOAD_U8    27, 5, 12, 0
    R4_GLOBAL_LOAD_B128  8,  4, 14, 0
    R4_GLOBAL_LOAD_B128  12, 4, 14, 16
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHLREV_B32_E32 7,  R_IMM(23), 7
    R4_V_LSHLREV_B32_E32 27, R_IMM(23), 27
    R4_V_MOV_B32_E32     28, R_IMM(0)
    R4_V_MOV_B32_E32     29, R_IMM(0)

    %assign _p 0
    %rep 4
    %assign _x0 (8 + _p * 2)
    %assign _x1 (9 + _p * 2)
    %if _p > 0
    R4_V_LSHRREV_B32_E32 6,  R_IMM(8), 6
    R4_V_LSHRREV_B32_E32 26, R_IMM(8), 26
    %endif
    R4_V_AND_B32_E32     16, R_IMM(7), 6
    R4_V_LSHLREV_B32_E32 16, R_IMM(2), 16
    R4_DS_LOAD_B32       17, 16, 0

    R4_V_LSHRREV_B32_E32 30, R_IMM(4), 6
    R4_V_AND_B32_E32     16, R_IMM(7), 30
    R4_V_LSHLREV_B32_E32 16, R_IMM(2), 16
    R4_DS_LOAD_B32       18, 16, 0

    R4_V_AND_B32_E32     16, R_IMM(7), 26
    R4_V_LSHLREV_B32_E32 16, R_IMM(2), 16
    R4_DS_LOAD_B32       19, 16, 0

    R4_V_LSHRREV_B32_E32 31, R_IMM(4), 26
    R4_V_AND_B32_E32     16, R_IMM(7), 31
    R4_V_LSHLREV_B32_E32 16, R_IMM(2), 16
    R4_DS_LOAD_B32       20, 16, 0

    R4_V_AND_B32_E32     21, R_IMM(8), 6
    R4_V_LSHLREV_B32_E32 21, R_IMM(28), 21
    R4_V_AND_B32_E32     22, R_IMM(8), 30
    R4_V_LSHLREV_B32_E32 22, R_IMM(28), 22
    R4_V_AND_B32_E32     23, R_IMM(8), 26
    R4_V_LSHLREV_B32_E32 23, R_IMM(28), 23
    R4_V_AND_B32_E32     24, R_IMM(8), 31
    R4_V_LSHLREV_B32_E32 24, R_IMM(28), 24

    R4_S_WAIT_DSCNT      0

    R4_V_OR_B32_E32      17, R_VSRC(17), 21
    R4_V_FMAC_F32_E32    28, R_VSRC(17), _x0
    R4_V_OR_B32_E32      18, R_VSRC(18), 22
    R4_V_FMAC_F32_E32    28, R_VSRC(18), _x1
    R4_V_OR_B32_E32      19, R_VSRC(19), 23
    R4_V_FMAC_F32_E32    29, R_VSRC(19), _x0
    R4_V_OR_B32_E32      20, R_VSRC(20), 24
    R4_V_FMAC_F32_E32    29, R_VSRC(20), _x1
    %assign _p _p + 1
    %endrep

    R4_V_FMAC_F32_E32    1, R_VSRC(28), 7
    R4_V_FMAC_F32_E32    2, R_VSRC(29), 27

    R4_S_ADD_CO_U32      6,  6,  23
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_S_ADD_CO_U32      8,  8,  R_IMM(8)
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 23
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_ADD_CO_U32      12, 12, R_IMM(8)
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)
    R4_S_ADD_CO_U32      14, 14, 24
    R4_S_ADD_CO_CI_U32   15, 15, R_IMM(0)
    R4_S_ADD_CO_U32      22, 22, R_IMM(1)
    R4_S_CMP_LT_U32      22, 21
    R4_S_CBRANCH_SCC1    .k256_lp

    R4_WAVE32_SUM_F32    1, 16
    R4_WAVE32_SUM_F32    2, 16

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done

    R4_S_MOV_B32_LIT     26, 0x40E00000
    R4_S_MOV_B32_LIT     27, 0xC0E00000
    R4_S_MOV_B32_LIT     28, 0xC01D266A

    R4_V_MIN_NUM_F32_E32 1, 26, 1
    R4_V_MIN_NUM_F32_E32 2, 26, 2
    R4_V_MAX_NUM_F32_E32 2, 27, 2
    R4_V_ADD_F32_E32     2, R_F1, 2
    R4_V_MUL_F32_E32     3, 28, 1
    R4_V_EXP_F32_E32     3, R_VSRC(3)
    R4_V_ADD_F32_E32     3, R_F1, 3
    R4_V_RCP_F32_E32     3, R_VSRC(3)
    R4_V_MUL_F32_E32     1, R_VSRC(1), 3
    R4_V_MUL_F32_E32     1, R_VSRC(1), 2

    R4_S_MOV_B32_LIT     26, 3072
    R4_S_MUL_I32         27, 18, 26
    R4_S_ADD_CO_U32      27, 27, 19
    R4_S_LSHL_B32        27, 27, R_IMM(2)
    R4_S_ADD_CO_U32      4, 4, 27
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_GLOBAL_STORE_B32  3, 1, 4, 0
.done:
    R4_S_ENDPGM
