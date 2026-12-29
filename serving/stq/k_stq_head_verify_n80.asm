; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; serving/stq/k_stq_head_verify_n80.asm - RDNA4 (gfx1201) Exact STQ SPEC1 n=80
; Candidate-Chunk Verifier for LM Head (B = 1..8, any N/K multiples of 128)
;
; 1 WG per (token t, hot chunk h): tgid = t * H + h, nb = hot_chunks[tgid].
; Evaluates all 128 exact logits of chunk nb using SPEC1 n=80 (2 coalesced
; global_load_b32/lane + on-the-fly H128(x[t] * suh) + FWHT128 * (HAD_SCALE *
; 4096) * svh) and writes the exact chunk winner (out_val[tgid], out_idx[tgid]).
;
; Kernarg (96B; identical ABI to k_stq_head_verify_n96):
;   +0x00: u64 out_val_f32    (f32[B * H])
;   +0x08: u64 out_idx_u32    (u32[B * H])
;   +0x10: u64 hot_chunks_u32 (u32[B * H], chunk IDs 0..N/128-1)
;   +0x18: u64 trellis        (SPEC1 n=80 weights, pack or pair_major)
;   +0x20: u64 x_f32          (f32[B, K], unrotated)
;   +0x28: u64 suh_fp16       (fp16[K])
;   +0x30: u64 svh_fp16       (fp16[N])
;   +0x38: u32 N              (vocab size, multiple of 128)
;   +0x3C: u32 K              (hidden dim, multiple of 128)
;   +0x40: u32 H              (candidate chunks per token)
;   +0x44: u32 n_tok          (B in 1..8)
;   +0x48: u32 mult           (SPEC1 mult)
;   +0x4C: u32 mask           (SPEC1 mask)
;   +0x50: u32 win_mask       (0x7FFF w15, 0xFFFF w16)
;   +0x54: u32 tile_order     (0 = pack, 1 = pair_major)
;   +0x58: u64 reserved
;
; Launch: block_x = 256 (8 Wave32s), grid_x = (B * H) * 256, lds_bytes = 4096
; VGPRs: 56 (v0..v55)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "stq_isa.inc"
%include "stq_tables.inc"

RDNA4_KERNEL_DESC 256, 96, 4096, 56, 0, 0x80
times (256 - 64) db 0

; VOPC: v_cmp_eq_f32_e32 src0, vsrc1 -> vcc_lo = (src0 == vsrc1) (op=0x12)
%macro V_CMP_EQ_F32_E32 2
    dd (0x7C240000 | (((%2) & 0xFF) << 9) | ((%1) & 0x1FF))
%endmacro

%macro VFY_ARGMAX_MERGE 5           ; bval, bidx, cval, cidx, stmp
    V_CMP_EQ_F32_E32     R_VSRC(%3), %1
    R4_S_MOV_B32         %5, S_VCC_LO
    R4_V_CMP_LT_U32_E32  R_VSRC(%4), %2
    R4_S_AND_B32         %5, %5, S_VCC_LO
    R4_V_CMP_GT_F32_E32  R_VSRC(%3), %1
    R4_S_OR_B32          S_VCC_LO, S_VCC_LO, %5
    R4_V_CNDMASK_B32_E32 %1, R_VSRC(%1), %3
    R4_V_CNDMASK_B32_E32 %2, R_VSRC(%2), %4
%endmacro

%macro VFY_N80_UNPACK_WIN 2         ; v_wA, v_wB -> d0=v46, d1=v47
    R4_DS_BPERMUTE_B32   28, 41, %1
    R4_DS_BPERMUTE_B32   31, 41, %2
    R4_DS_BPERMUTE_B32   29, 42, %1
    R4_DS_BPERMUTE_B32   32, 42, %2
    R4_DS_BPERMUTE_B32   30, 43, %1
    R4_DS_BPERMUTE_B32   33, 43, %2
    R4_S_WAIT_DSCNT      0
    R4_S_MOV_B32         S_VCC_LO, 57
    R4_V_CNDMASK_B32_E32 28, R_VSRC(28), 31
    R4_S_MOV_B32         S_VCC_LO, 58
    R4_V_CNDMASK_B32_E32 29, R_VSRC(29), 32
    R4_S_MOV_B32         S_VCC_LO, 59
    R4_V_CNDMASK_B32_E32 30, R_VSRC(30), 33
    R4_V_ALIGNBIT_B32    46, R_VSRC(29), R_VSRC(28), R_VSRC(48)
    R4_V_ALIGNBIT_B32    47, R_VSRC(30), R_VSRC(29), R_VSRC(48)
%endmacro

%macro VFY_N80_DECODE_8 0
    R4_V_LSHRREV_B32_E32 28, R_IMM(3),  47
    R4_V_ALIGNBIT_B32    29, R_VSRC(47), R_VSRC(46), R_IMM(30)
    R4_V_ALIGNBIT_B32    30, R_VSRC(47), R_VSRC(46), R_IMM(25)
    R4_V_ALIGNBIT_B32    31, R_VSRC(47), R_VSRC(46), R_IMM(20)
    R4_V_AND_B32_E32     28, 35, 28
    R4_V_AND_B32_E32     29, 35, 29
    R4_V_AND_B32_E32     30, 35, 30
    R4_V_AND_B32_E32     31, 35, 31
    R4_V_MUL_U32_U24_E32 32, 63, 28
    R4_V_MUL_U32_U24_E32 33, 63, 29
    R4_V_MUL_U32_U24_E32 34, 63, 30
    R4_V_MUL_U32_U24_E32 35, 63, 31
    R4_V_MUL_U32_U24_E32 28, 62, 28
    R4_V_MUL_U32_U24_E32 29, 62, 29
    R4_V_MUL_U32_U24_E32 30, 62, 30
    R4_V_MUL_U32_U24_E32 31, 62, 31
    R4_V_LSHL_ADD_U32    28, R_VSRC(32), R_IMM(16), R_VSRC(28)
    R4_V_LSHL_ADD_U32    29, R_VSRC(33), R_IMM(16), R_VSRC(29)
    R4_V_LSHL_ADD_U32    30, R_VSRC(34), R_IMM(16), R_VSRC(30)
    R4_V_LSHL_ADD_U32    31, R_VSRC(35), R_IMM(16), R_VSRC(31)
    R4_V_AND_B32_E32     28, 34, 28
    R4_V_AND_B32_E32     29, 34, 29
    R4_V_AND_B32_E32     30, 34, 30
    R4_V_AND_B32_E32     31, 34, 31
    R4_V_ADD_F16_LO_E32  24, 28
    R4_V_ADD_F16_LO_E32  25, 30
    R4_V_ADD_F16_HI_E32  24, 29
    R4_V_ADD_F16_HI_E32  25, 31

    R4_V_LSHRREV_B32_E32 28, R_IMM(15), 46
    R4_V_LSHRREV_B32_E32 29, R_IMM(10), 46
    R4_V_LSHRREV_B32_E32 30, R_IMM(5),  46
    R4_V_AND_B32_E32     28, 35, 28
    R4_V_AND_B32_E32     29, 35, 29
    R4_V_AND_B32_E32     30, 35, 30
    R4_V_AND_B32_E32     31, 35, 46
    R4_V_MUL_U32_U24_E32 32, 63, 28
    R4_V_MUL_U32_U24_E32 33, 63, 29
    R4_V_MUL_U32_U24_E32 34, 63, 30
    R4_V_MUL_U32_U24_E32 35, 63, 31
    R4_V_MUL_U32_U24_E32 28, 62, 28
    R4_V_MUL_U32_U24_E32 29, 62, 29
    R4_V_MUL_U32_U24_E32 30, 62, 30
    R4_V_MUL_U32_U24_E32 31, 62, 31
    R4_V_LSHL_ADD_U32    28, R_VSRC(32), R_IMM(16), R_VSRC(28)
    R4_V_LSHL_ADD_U32    29, R_VSRC(33), R_IMM(16), R_VSRC(29)
    R4_V_LSHL_ADD_U32    30, R_VSRC(34), R_IMM(16), R_VSRC(30)
    R4_V_LSHL_ADD_U32    31, R_VSRC(35), R_IMM(16), R_VSRC(31)
    R4_V_AND_B32_E32     28, 34, 28
    R4_V_AND_B32_E32     29, 34, 29
    R4_V_AND_B32_E32     30, 34, 30
    R4_V_AND_B32_E32     31, 34, 31
    R4_V_ADD_F16_LO_E32  26, 28
    R4_V_ADD_F16_LO_E32  27, 30
    R4_V_ADD_F16_HI_E32  26, 29
    R4_V_ADD_F16_HI_E32  27, 31
%endmacro

%macro VFY_DOT_DUAL 4
    R4_V_DUAL_DOT2ACC_F32_F16 %1, 24, %3, %2, 27, %4
    R4_V_DUAL_DOT2ACC_F32_F16 %1, 25, %4, %2, 26, %3
%endmacro

%macro VFY_ARGMAX_DPP 1
    R4_V_MOV_B32_DPP     28, 33, %1
    R4_V_MOV_B32_DPP     29, 34, %1
    VFY_ARGMAX_MERGE     33, 34, 28, 29, 48
%endmacro

    ; --- Load kernargs ---
    R4_S_MOV_B32         3,  S_TTMP9
    R4_S_LOAD_B256       4,  0, 0
    R4_S_LOAD_B256       12, 0, 32
    R4_S_LOAD_B256       36, 0, 64
    R4_S_WAIT_KMCNT      0

    R4_S_MUL_I32         44, 37, 36
    R4_S_CMP_LT_U32      3,  44
    R4_S_CBRANCH_SCC0    .done

    R4_S_MOV_B32         45, R_IMM(0)               ; s45 = t
    R4_S_MOV_B32         46, 3
.div_t:
    R4_S_CMP_LT_U32      46, 36
    R4_S_CBRANCH_SCC1    .div_t_done
    R4_S_SUB_CO_U32      46, 46, 36
    R4_S_ADD_CO_U32      45, 45, R_IMM(1)
    R4_S_BRANCH          .div_t
.div_t_done:

    R4_S_LSHL_B32        46, 3, R_IMM(2)
    R4_S_ADD_CO_U32      48, 8, 46
    R4_S_ADD_CO_CI_U32   49, 9, R_IMM(0)
    R4_S_LOAD_B32        2,  48, 0                  ; s2 = nb
    R4_S_WAIT_KMCNT      0

    R4_S_LSHR_B32        46, 18, R_IMM(7)
    R4_S_CMP_LT_U32      2,  46
    R4_S_CBRANCH_SCC1    .nb_ok
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 48, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_S_LSHL_B32        46, 3, R_IMM(2)
    R4_V_MOV_B32_E32     1,  46
    R4_V_MOV_B32_LIT     2,  0xF1000000
    R4_V_MOV_B32_E32     3,  R_IMM(0)
    R4_GLOBAL_STORE_B32  1,  2, 4, 0
    R4_GLOBAL_STORE_B32  1,  3, 6, 0
    R4_S_BRANCH          .done
.nb_ok:

    R4_S_MOV_B32         20, 18                     ; s20 = N
    R4_S_MOV_B32         21, 19                     ; s21 = K
    R4_S_MOV_B32         33, 38                     ; s33 = mult
    R4_S_MOV_B32         34, 39                     ; s34 = mask
    R4_S_MOV_B32         35, 40                     ; s35 = win_mask
    R4_S_MOV_B32         42, 41                     ; s42 = tile_order
    R4_S_MOV_B32         50, 16                     ; s[50:51] = svh
    R4_S_MOV_B32         51, 17
    R4_S_MOV_B32         52, 4                      ; s[52:53] = out_val
    R4_S_MOV_B32         53, 5
    R4_S_MOV_B32         54, 6                      ; s[54:55] = out_idx
    R4_S_MOV_B32         55, 7

    R4_V_AND_B32_E32     1,  R_IMM(31), 0
    R4_V_LSHRREV_B32_E32 2,  R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 16, 2
    R4_S_LSHR_B32        17, 21, R_IMM(7)

    R4_S_MOV_B32         6,  10
    R4_S_MOV_B32         7,  11
    R4_S_LSHL_B32        46, 21, R_IMM(2)
    R4_S_MUL_I32         46, 45, 46
    R4_S_LSHL_B32        48, 16, R_IMM(9)
    R4_S_ADD_CO_U32      46, 46, 48
    R4_S_ADD_CO_U32      8,  12, 46
    R4_S_ADD_CO_CI_U32   9,  13, R_IMM(0)
    R4_S_LSHL_B32        48, 16, R_IMM(8)
    R4_S_ADD_CO_U32      10, 14, 48
    R4_S_ADD_CO_CI_U32   11, 15, R_IMM(0)

    ; T_ptr(kt=0, tn=nb*8+wave) and k_stride_bytes (s22); tile = 160 B
    R4_S_LSHL_B32        46, 2,  R_IMM(3)
    R4_S_ADD_CO_U32      46, 46, 16
    R4_S_MOV_B32_LIT     47, 160
    R4_S_CMP_EQ_U32      42, R_IMM(0)
    R4_S_CBRANCH_SCC0    .pm_stride

    R4_S_LSHR_B32        48, 20, R_IMM(4)
    R4_S_MUL_I32         22, 48, 47
    R4_S_MOV_B32         48, 46
    R4_S_BRANCH          .add_t_off

.pm_stride:
    R4_S_MOV_B32_LIT     22, 320
    R4_S_LSHR_B32        48, 46, R_IMM(1)
    R4_S_LSHR_B32        49, 21, R_IMM(4)
    R4_S_MUL_I32         48, 48, 49
    R4_S_LSHL_B32        48, 48, R_IMM(1)
    R4_S_AND_B32         49, 46, R_IMM(1)
    R4_S_OR_B32          48, 48, 49

.add_t_off:
    R4_S_MUL_HI_U32      49, 48, 47
    R4_S_MUL_I32         48, 48, 47
    R4_S_ADD_CO_U32      6,  6,  48
    R4_S_ADD_CO_CI_U32   7,  7,  49

    ; Precompute n=80 (W=40) load & bpermute geometry
    R4_V_LSHLREV_B32_E32 2,  R_IMM(2), 1
    R4_V_ADD_NC_U32_E32  40, R_IMM(32), 1
    R4_V_MIN_U32_E32     40, R_IMM(39), 40
    R4_V_LSHLREV_B32_E32 40, R_IMM(2), 40

    R4_V_ADD_NC_U32_E32  28, R_IMM(1), 1
    R4_V_MUL_LO_U32      28, R_VSRC(28), R_IMM(40)
    R4_V_SUB_NC_U32_E32  48, R_IMM(0), 28
    R4_V_AND_B32_E32     48, R_IMM(31), 48
    R4_V_ADD_NC_U32_E32  41, R_NEG(1), 28
    R4_V_LSHRREV_B32_E32 41, R_IMM(5), 41
    R4_V_MOV_B32_E32     29, R_IMM(39)
    R4_V_ADD_NC_U32_E32  42, R_NEG(1), 41
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 41
    R4_V_CNDMASK_B32_E32 42, R_VSRC(42), 29
    R4_V_ADD_NC_U32_E32  43, R_NEG(1), 42
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 42
    R4_V_CNDMASK_B32_E32 43, R_VSRC(43), 29

    R4_V_CMP_LE_U32_E32  R_IMM(32), 41
    R4_S_MOV_B32         57, S_VCC_LO
    R4_V_CMP_LE_U32_E32  R_IMM(32), 42
    R4_S_MOV_B32         58, S_VCC_LO
    R4_V_CMP_LE_U32_E32  R_IMM(32), 43
    R4_S_MOV_B32         59, S_VCC_LO
    R4_V_AND_B32_E32     41, R_IMM(31), 41
    R4_V_AND_B32_E32     42, R_IMM(31), 42
    R4_V_AND_B32_E32     43, R_IMM(31), 43
    R4_V_LSHLREV_B32_E32 41, R_IMM(2), 41
    R4_V_LSHLREV_B32_E32 42, R_IMM(2), 42
    R4_V_LSHLREV_B32_E32 43, R_IMM(2), 43

    R4_V_AND_B32_E32     3,  R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 3,  R_IMM(2), 3
    R4_V_LSHLREV_B32_E32 4,  R_IMM(3), 1
    R4_S_LSHL_B32        48, 16, R_IMM(8)
    R4_V_ADD_NC_U32_E32  5,  48, 4
    R4_V_LSHLREV_B32_E32 6,  R_IMM(4), 1
    R4_V_XOR_B32_E32     7,  R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 7,  R_IMM(2), 7

    R4_S_MOV_B32_LIT     23, STQ_HAD_SCALE_F32
    R4_S_MOV_B32_LIT     24, STQ_HAD_SCALE_4096_F32
    R4_S_MOV_B32_LIT     48, 0xFFFF
    R4_S_AND_B32         62, 33, 48
    R4_S_LSHR_B32        63, 33, R_IMM(16)

    R4_V_MOV_B32_E32     8,  R_IMM(0)
    R4_V_MOV_B32_E32     23, R_IMM(0)

    R4_S_MOV_B32         26, R_IMM(0)
    R4_S_MOV_B32         31, R_IMM(0)

.sb_loop:
    R4_S_ADD_CO_U32      48, 26, 16
    R4_S_CMP_LT_U32      48, 17
    R4_S_CBRANCH_SCC0    .pf_w_only

    R4_GLOBAL_LOAD_B128  24, 6, 8,  0
    R4_GLOBAL_LOAD_B64   28, 4, 10, 0
    R4_S_MOV_B32_LIT     49, 4096
    R4_S_ADD_CO_U32      8,  8,  49
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)
    R4_S_MOV_B32_LIT     49, 2048
    R4_S_ADD_CO_U32      10, 10, 49
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

.pf_w_only:
    R4_GLOBAL_LOAD_B32   36, 2,  6, 0
    R4_GLOBAL_LOAD_B32   37, 40, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
    R4_GLOBAL_LOAD_B32   38, 2,  6, 0
    R4_GLOBAL_LOAD_B32   39, 40, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)

    R4_S_CMP_LT_U32      48, 17
    R4_S_CBRANCH_SCC0    .skip_rot
    R4_S_WAIT_LOADCNT    4

    R4_V_LSHRREV_B32_E32 30, R_IMM(16), 28
    R4_V_LSHRREV_B32_E32 31, R_IMM(16), 29
    R4_V_CVT_F32_F16_E32 28, R_VSRC(28)
    R4_V_CVT_F32_F16_E32 30, R_VSRC(30)
    R4_V_CVT_F32_F16_E32 29, R_VSRC(29)
    R4_V_CVT_F32_F16_E32 31, R_VSRC(31)

    R4_V_MUL_F32_E32     24, R_VSRC(28), 24
    R4_V_MUL_F32_E32     25, R_VSRC(30), 25
    R4_V_MUL_F32_E32     26, R_VSRC(29), 26
    R4_V_MUL_F32_E32     27, R_VSRC(31), 27

    STQ_FWHT128_V24_27_REG 7

    R4_V_MUL_F32_E32     24, 23, 24
    R4_V_MUL_F32_E32     25, 23, 25
    R4_V_MUL_F32_E32     26, 23, 26
    R4_V_MUL_F32_E32     27, 23, 27
    R4_V_CVT_PK_RTZ_F16_F32_E32 28, R_VSRC(24), 25
    R4_V_CVT_PK_RTZ_F16_F32_E32 29, R_VSRC(26), 27
    R4_V_ADD_NC_U32_E32  32, 31, 5
    R4_DS_STORE_B64      32, 28, 0
    R4_S_WAIT_DSCNT      0

.skip_rot:
    R4_S_BARRIER
    R4_S_SUB_CO_U32      48, 17, 26
    R4_S_CMP_LT_U32      48, R_IMM(8)
    R4_S_CBRANCH_SCC1    .sb_cnt_ok
    R4_S_MOV_B32         48, R_IMM(8)
.sb_cnt_ok:
    R4_S_LSHL_B32        27, 48, R_IMM(2)
    R4_S_SUB_CO_U32      27, 27, R_IMM(1)
    R4_V_ADD_NC_U32_E32  0,  31, 3

.kt_loop:
    R4_S_WAIT_LOADCNT    2
    VFY_N80_UNPACK_WIN   36, 37
    R4_GLOBAL_LOAD_B32   36, 2,  6, 0
    R4_GLOBAL_LOAD_B32   37, 40, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
    R4_DS_LOAD_B32       44, 0, 0
    R4_DS_LOAD_B32       45, 0, 16
    VFY_N80_DECODE_8
    R4_S_WAIT_DSCNT      0
    VFY_DOT_DUAL         8,  23, 44, 45

    R4_S_WAIT_LOADCNT    2
    VFY_N80_UNPACK_WIN   38, 39
    R4_GLOBAL_LOAD_B32   38, 2,  6, 0
    R4_GLOBAL_LOAD_B32   39, 40, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
    R4_DS_LOAD_B32       44, 0, 32
    R4_DS_LOAD_B32       45, 0, 48
    VFY_N80_DECODE_8
    R4_S_WAIT_DSCNT      0
    VFY_DOT_DUAL         8,  23, 44, 45

    R4_V_ADD_NC_U32_E32  0,  R_IMM(64), 0
    R4_S_SUB_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_EQ_U32      27, R_IMM(0)
    R4_S_CBRANCH_SCC0    .kt_loop

    ; Tail pair
    R4_S_WAIT_LOADCNT    2
    VFY_N80_UNPACK_WIN   36, 37
    R4_DS_LOAD_B32       44, 0, 0
    R4_DS_LOAD_B32       45, 0, 16
    VFY_N80_DECODE_8
    R4_S_WAIT_DSCNT      0
    VFY_DOT_DUAL         8,  23, 44, 45

    R4_S_WAIT_LOADCNT    0
    VFY_N80_UNPACK_WIN   38, 39
    R4_DS_LOAD_B32       44, 0, 32
    R4_DS_LOAD_B32       45, 0, 48
    VFY_N80_DECODE_8
    R4_S_WAIT_DSCNT      0
    VFY_DOT_DUAL         8,  23, 44, 45

    R4_S_MOV_B32_LIT     48, 2048
    R4_S_XOR_B32         31, 31, 48
    R4_S_ADD_CO_U32      26, 26, R_IMM(8)
    R4_S_CMP_LT_U32      26, 17
    R4_S_CBRANCH_SCC1    .sb_loop

    R4_V_MOV_B32_E32     16, R_VSRC(23)
    R4_S_BARRIER

    ; --- 4-lane DPP K-reduction -> LDS[0..511] ---
    STQ_K_RED4_2         8, 16
    R4_V_AND_B32_E32     28, R_IMM(3), 1
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 28
    R4_S_AND_SAVEEXEC_B32 48, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .lds_skip
    R4_V_LSHRREV_B32_E32 29, R_IMM(2), 1
    R4_S_LSHL_B32        49, 16, R_IMM(4)
    R4_V_ADD_NC_U32_E32  29, 49, 29
    R4_V_LSHLREV_B32_E32 29, R_IMM(2), 29
    R4_DS_STORE_B32      29, 8,  0
    R4_DS_STORE_B32      29, 16, 32
.lds_skip:
    R4_S_MOV_B32         S_EXEC_LO, 48
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; --- Wave 0: FWHT128 * (HAD_SCALE * 4096) * svh -> 128-way argmax ---
    R4_S_CMP_EQ_U32      16, R_IMM(0)
    R4_S_CBRANCH_SCC0    .done

    R4_DS_LOAD_B32       24, 6, 0
    R4_DS_LOAD_B32       25, 6, 4
    R4_DS_LOAD_B32       26, 6, 8
    R4_DS_LOAD_B32       27, 6, 12
    R4_S_WAIT_DSCNT      0

    STQ_FWHT128_V24_27_REG 7

    R4_S_LSHL_B32        48, 2, R_IMM(8)
    R4_S_ADD_CO_U32      50, 50, 48
    R4_S_ADD_CO_CI_U32   51, 51, R_IMM(0)
    R4_GLOBAL_LOAD_B64   28, 4,  50, 0
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHRREV_B32_E32 30, R_IMM(16), 28
    R4_V_LSHRREV_B32_E32 31, R_IMM(16), 29
    R4_V_CVT_F32_F16_E32 28, R_VSRC(28)
    R4_V_CVT_F32_F16_E32 30, R_VSRC(30)
    R4_V_CVT_F32_F16_E32 29, R_VSRC(29)
    R4_V_CVT_F32_F16_E32 31, R_VSRC(31)

    R4_V_MUL_F32_E32     24, 24, 24
    R4_V_MUL_F32_E32     25, 24, 25
    R4_V_MUL_F32_E32     26, 24, 26
    R4_V_MUL_F32_E32     27, 24, 27
    R4_V_MUL_F32_E32     24, R_VSRC(28), 24
    R4_V_MUL_F32_E32     25, R_VSRC(30), 25
    R4_V_MUL_F32_E32     26, R_VSRC(29), 26
    R4_V_MUL_F32_E32     27, R_VSRC(31), 27

    R4_S_LSHL_B32        48, 2, R_IMM(7)
    R4_V_LSHLREV_B32_E32 20, R_IMM(2), 1
    R4_V_ADD_NC_U32_E32  20, 48, 20

    R4_V_MOV_B32_E32     33, R_VSRC(24)
    R4_V_MOV_B32_E32     34, R_VSRC(20)

    R4_V_ADD_NC_U32_E32  20, R_IMM(1), 20
    R4_V_CMP_GT_F32_E32  R_VSRC(25), 33
    R4_V_CNDMASK_B32_E32 33, R_VSRC(33), 25
    R4_V_CNDMASK_B32_E32 34, R_VSRC(34), 20

    R4_V_ADD_NC_U32_E32  20, R_IMM(1), 20
    R4_V_CMP_GT_F32_E32  R_VSRC(26), 33
    R4_V_CNDMASK_B32_E32 33, R_VSRC(33), 26
    R4_V_CNDMASK_B32_E32 34, R_VSRC(34), 20

    R4_V_ADD_NC_U32_E32  20, R_IMM(1), 20
    R4_V_CMP_GT_F32_E32  R_VSRC(27), 33
    R4_V_CNDMASK_B32_E32 33, R_VSRC(33), 27
    R4_V_CNDMASK_B32_E32 34, R_VSRC(34), 20

    VFY_ARGMAX_DPP       0x00B1
    VFY_ARGMAX_DPP       0x004E
    VFY_ARGMAX_DPP       0x0164
    VFY_ARGMAX_DPP       0x0168
    R4_DS_BPERMUTE_B32   28, 7, 33
    R4_DS_BPERMUTE_B32   29, 7, 34
    R4_S_WAIT_DSCNT      0
    VFY_ARGMAX_MERGE     33, 34, 28, 29, 48

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 48, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_S_LSHL_B32        49, 3, R_IMM(2)
    R4_V_MOV_B32_E32     20, 49
    R4_GLOBAL_STORE_B32  20, 33, 52, 0
    R4_GLOBAL_STORE_B32  20, 34, 54, 0

.done:
    R4_S_ENDPGM
