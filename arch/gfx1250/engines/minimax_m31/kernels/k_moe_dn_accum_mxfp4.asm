; ============================================================================
; minimax_m31/kernels/k_moe_dn_accum_mxfp4.asm
; gfx1250 GPU-Indirect EP8 Routed Experts Down + Weighted Accumulate (OCP MXFP4)
;
; For each output row m = tgid_x (0..6143):
;   Loops slot = 0..3:
;     e = local_ids[slot]; if e >= 16 (unsigned, rejects -1): skip
;     total += local_w[slot] * dot(dequant_mxfp4(W_down[e, m]), h_in[slot, :])
;   If any local expert was active: y_io[m] += total (RMW into shared expert partial).
;   If zero local experts active on this GPU: exits immediately without touching y_io!
;
; Kernarg (48B):
;   +0x00: u64 y_io      (f32[6144], read-modify-write += routed experts)
;   +0x08: u64 W_down    (u8[16, 6144, 1536])
;   +0x10: u64 S_down    (u8[16, 6144, 96])
;   +0x18: u64 h_in      (f32[4, 3072])
;   +0x20: u64 local_ids (i32[4])
;   +0x28: u64 local_w   (f32[4])
; Launch: block_x = 32, grid_x = 6144 * 32, lds_bytes = 32
; ============================================================================
bits 64
%include "gfx1250_strict.inc"

GFX1250_KERNEL_DESC 256, 48, 32, 32, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9
    R4_S_LOAD_B256       4,  0, 0
    R4_S_LOAD_B128       12, 0, 32
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32_LIT     16, 6144
    R4_S_CMP_LT_U32      2, 16
    R4_S_CBRANCH_SCC1    .row_ok
    R4_S_ENDPGM
.row_ok:

    R4_S_LOAD_B128       32, 12, 0
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      32, R_IMM(16)
    R4_S_CBRANCH_SCC1    .has_active
    R4_S_CMP_LT_U32      33, R_IMM(16)
    R4_S_CBRANCH_SCC1    .has_active
    R4_S_CMP_LT_U32      34, R_IMM(16)
    R4_S_CBRANCH_SCC1    .has_active
    R4_S_CMP_LT_U32      35, R_IMM(16)
    R4_S_CBRANCH_SCC1    .has_active
    R4_S_ENDPGM
.has_active:

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 17, S_VCC_LO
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
    R4_S_MOV_B32         S_EXEC_LO, 17

    R4_S_MOV_B32_LIT     16, 1536
    R4_S_MUL_I32         16, 2, 16
    R4_S_ADD_CO_U32      6, 6, 16
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)

    R4_S_MOV_B32_LIT     16, 96
    R4_S_MUL_I32         16, 2, 16
    R4_S_ADD_CO_U32      8, 8, 16
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)

    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 0
    R4_V_LSHLREV_B32_E32 3, R_IMM(5), 0
    R4_V_LSHRREV_B32_E32 4, R_IMM(2), 0

    R4_S_MOV_B32         16, R_IMM(0)
    R4_S_MOV_B32_LIT     28, 0x900000
    R4_S_MOV_B32_LIT     29, 0x090000
    R4_S_MOV_B32_LIT     30, 128
    R4_S_MOV_B32_LIT     31, 1024

.slot_lp:
    R4_S_LSHL_B32        17, 16, R_IMM(2)
    R4_S_ADD_CO_U32      18, 12, 17
    R4_S_ADD_CO_CI_U32   19, 13, R_IMM(0)
    R4_S_LOAD_B32        20, 18, 0
    R4_S_ADD_CO_U32      22, 14, 17
    R4_S_ADD_CO_CI_U32   23, 15, R_IMM(0)
    R4_S_LOAD_B32        21, 22, 0
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      20, R_IMM(16)
    R4_S_CBRANCH_SCC0    .slot_next

    R4_S_MUL_I32         17, 20, 28
    R4_S_ADD_CO_U32      22, 6, 17
    R4_S_ADD_CO_CI_U32   23, 7, R_IMM(0)

    R4_S_MUL_I32         17, 20, 29
    R4_S_ADD_CO_U32      24, 8, 17
    R4_S_ADD_CO_CI_U32   25, 9, R_IMM(0)

    R4_S_MOV_B32_LIT     17, 0x3000
    R4_S_MUL_I32         17, 16, 17
    R4_S_ADD_CO_U32      26, 10, 17
    R4_S_ADD_CO_CI_U32   27, 11, R_IMM(0)

    R4_V_MOV_B32_E32     26, R_IMM(0)
    R4_S_MOV_B32         18, R_IMM(0)

.k256_lp:
    R4_GLOBAL_LOAD_B32   5,  2, 22, 0
    R4_GLOBAL_LOAD_U8    6,  4, 24, 0
    R4_GLOBAL_LOAD_B128  8,  3, 26, 0
    R4_GLOBAL_LOAD_B128  12, 3, 26, 16
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHLREV_B32_E32 6, R_IMM(23), 6
    R4_V_MOV_B32_E32     7, R_IMM(0)

    %assign _b 0
    %rep 2
    %assign _xb (8 + _b * 4)
    %if _b > 0
    R4_V_LSHRREV_B32_E32 5, R_IMM(16), 5
    %endif
    R4_V_AND_B32_E32     16, R_IMM(7), 5
    R4_V_LSHLREV_B32_E32 16, R_IMM(2), 16
    R4_DS_LOAD_B32       17, 16, 0

    R4_V_LSHRREV_B32_E32 27, R_IMM(4), 5
    R4_V_AND_B32_E32     16, R_IMM(7), 27
    R4_V_LSHLREV_B32_E32 16, R_IMM(2), 16
    R4_DS_LOAD_B32       18, 16, 0

    R4_V_LSHRREV_B32_E32 28, R_IMM(8), 5
    R4_V_AND_B32_E32     16, R_IMM(7), 28
    R4_V_LSHLREV_B32_E32 16, R_IMM(2), 16
    R4_DS_LOAD_B32       19, 16, 0

    R4_V_LSHRREV_B32_E32 29, R_IMM(12), 5
    R4_V_AND_B32_E32     16, R_IMM(7), 29
    R4_V_LSHLREV_B32_E32 16, R_IMM(2), 16
    R4_DS_LOAD_B32       20, 16, 0

    R4_V_AND_B32_E32     21, R_IMM(8), 5
    R4_V_LSHLREV_B32_E32 21, R_IMM(28), 21
    R4_V_AND_B32_E32     22, R_IMM(8), 27
    R4_V_LSHLREV_B32_E32 22, R_IMM(28), 22
    R4_V_AND_B32_E32     23, R_IMM(8), 28
    R4_V_LSHLREV_B32_E32 23, R_IMM(28), 23
    R4_V_AND_B32_E32     24, R_IMM(8), 29
    R4_V_LSHLREV_B32_E32 24, R_IMM(28), 24

    R4_S_WAIT_DSCNT      0

    R4_V_OR_B32_E32      17, R_VSRC(17), 21
    R4_V_FMAC_F32_E32    7,  R_VSRC(17), (_xb + 0)
    R4_V_OR_B32_E32      18, R_VSRC(18), 22
    R4_V_FMAC_F32_E32    7,  R_VSRC(18), (_xb + 1)
    R4_V_OR_B32_E32      19, R_VSRC(19), 23
    R4_V_FMAC_F32_E32    7,  R_VSRC(19), (_xb + 2)
    R4_V_OR_B32_E32      20, R_VSRC(20), 24
    R4_V_FMAC_F32_E32    7,  R_VSRC(20), (_xb + 3)
    %assign _b _b + 1
    %endrep

    R4_V_FMAC_F32_E32    26, R_VSRC(7), 6

    R4_S_ADD_CO_U32      22, 22, 30
    R4_S_ADD_CO_CI_U32   23, 23, R_IMM(0)
    R4_S_ADD_CO_U32      24, 24, R_IMM(8)
    R4_S_ADD_CO_CI_U32   25, 25, R_IMM(0)
    R4_S_ADD_CO_U32      26, 26, 31
    R4_S_ADD_CO_CI_U32   27, 27, R_IMM(0)
    R4_S_ADD_CO_U32      18, 18, R_IMM(1)
    R4_S_CMP_LT_U32      18, R_IMM(12)
    R4_S_CBRANCH_SCC1    .k256_lp

    R4_V_FMAC_F32_E32    1, 21, 26

.slot_next:
    R4_S_ADD_CO_U32      16, 16, R_IMM(1)
    R4_S_CMP_LT_U32      16, R_IMM(4)
    R4_S_CBRANCH_SCC1    .slot_lp

    R4_WAVE32_SUM_F32    1, 16
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 17, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_S_LSHL_B32        18, 2, R_IMM(2)
    R4_S_ADD_CO_U32      4, 4, 18
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_V_MOV_B32_E32     2, R_IMM(0)
    R4_GLOBAL_LOAD_B32   3, 2, 4, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     1, R_VSRC(1), 3
    R4_GLOBAL_STORE_B32  2, 1, 4, 0
.done:
    R4_S_ENDPGM
