; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; serving/stq/k_stq_spec1_moe_dn.asm - RDNA4 (gfx1201) Single-Read Deduplicated
; STQ SPEC1 MoE Down-Reduce (B = 1..8, mixed even rates n in [16..128],
; per-unique-expert pointers for resident / Pool A VRAM / Pool B GTT streaming,
; pack and pair_major tile orders, w15 / w16 windows, optional split_u)
;
; Kernarg (128B; mirrors k_stq_pair1_moe_dn.asm):
;   +0x00: u64 out_f32          (f32[split_u, B, N], stride n_tok*N*4 per split)
;   +0x08: u64 exp_in_f32       (f32[B, topk, K])
;   +0x10: u64 topk_w           (f32[B, topk])
;   +0x18: u64 dn_ptrs          (u64[num_uniq], GPU VA of down trellis; 0 = break)
;   +0x20: u64 dn_suh_ptrs      (u64[num_uniq], GPU VA of down suh fp16[K])
;   +0x28: u64 dn_svh_ptrs      (u64[num_uniq], GPU VA of down svh fp16[N])
;   +0x30: u64 dn_n             (u32[num_uniq], even rate n in [16..128])
;   +0x38: u64 uniq_mask        (u32[num_uniq], 8-bit active token mask)
;   +0x40: u64 uniq_slots       (u32[num_uniq], 8x 4-bit nibbles, slot 0..topk-1)
;   +0x48: u64 spec1_table      (57x 8B: {mult, mask} for n = 16, 18, ..., 128)
;   +0x50: u32 K                (intermediate dim, multiple of 128)
;   +0x54: u32 N                (hidden dim, multiple of 128)
;   +0x58: u32 n_tok            (B in 1..8)
;   +0x5C: u32 topk             (slots per token, e.g. 10)
;   +0x60: u32 split_u          (>= 1)
;   +0x64: u32 flags            (bit 0: tile_order 0=pack,1=pair_major;
;                                bit 1: win_mode 0=w15 (0x7FFF), 1=w16 (0xFFFF))
;   +0x68: u32 num_uniq         (max entries to scan)
;   +0x6C: u32 reserved
;
; Launch: block_x = 256, grid_x = (split_u * (N / 128)) * 256, lds_bytes = 4096
; VGPRs: 64 (v0..v63)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "stq_isa.inc"
%include "stq_tables.inc"

RDNA4_KERNEL_DESC 256, 128, 4096, 64, 0, 0x80
times (256 - 64) db 0

%macro SPEC1_GATHER_W64 4
    R4_V_AND_B32_E32     47, R_IMM(31), %2
    R4_V_LSHLREV_B32_E32 47, R_IMM(2),  47
    R4_DS_BPERMUTE_B32   48, 47, %3
    R4_DS_BPERMUTE_B32   49, 47, %4
    R4_S_WAIT_DSCNT      0
    R4_V_CMP_LE_U32_E32  R_IMM(32), %2
    R4_V_CNDMASK_B32_E32 %1, R_VSRC(48), 49
%endmacro

%macro SPEC1_EXTRACT_CW96 2
    R4_S_CMP_LT_U32      %2, R_IMM(32)
    R4_S_CBRANCH_SCC0    %%hi
    R4_V_ALIGNBIT_B32    %1, R_VSRC(55), R_VSRC(54), %2
    R4_S_BRANCH          %%done
%%hi:
    R4_S_SUB_CO_U32      72, %2, R_IMM(32)
    R4_V_ALIGNBIT_B32    %1, R_VSRC(56), R_VSRC(55), 72
%%done:
%endmacro

%macro SPEC1_DEC_4_U24 2
    R4_V_AND_B32_E32     28, 34, 28
    R4_V_AND_B32_E32     29, 34, 29
    R4_V_AND_B32_E32     30, 34, 30
    R4_V_AND_B32_E32     31, 34, 31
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
    R4_V_AND_B32_E32     28, 33, 28
    R4_V_AND_B32_E32     29, 33, 29
    R4_V_AND_B32_E32     30, 33, 30
    R4_V_AND_B32_E32     31, 33, 31
    R4_V_ADD_F16_LO_E32  %1, 28
    R4_V_ADD_F16_LO_E32  %2, 30
    R4_V_ADD_F16_HI_E32  %1, 29
    R4_V_ADD_F16_HI_E32  %2, 31
%endmacro

%macro SPEC1_DEC8_W32 0
    R4_V_ALIGNBIT_B32    28, R_VSRC(55), R_VSRC(54), 64
    R4_V_ALIGNBIT_B32    29, R_VSRC(55), R_VSRC(54), 65
    R4_V_ALIGNBIT_B32    30, R_VSRC(55), R_VSRC(54), 66
    R4_V_ALIGNBIT_B32    31, R_VSRC(55), R_VSRC(54), 67
    SPEC1_DEC_4_U24      24, 25
    R4_V_ALIGNBIT_B32    28, R_VSRC(55), R_VSRC(54), 68
    R4_V_ALIGNBIT_B32    29, R_VSRC(55), R_VSRC(54), 69
    R4_V_ALIGNBIT_B32    30, R_VSRC(55), R_VSRC(54), 70
    R4_V_MOV_B32_E32     31, R_VSRC(54)
    SPEC1_DEC_4_U24      26, 27
%endmacro

%macro SPEC1_DEC8_W64 0
    SPEC1_EXTRACT_CW96   28, 64
    SPEC1_EXTRACT_CW96   29, 65
    SPEC1_EXTRACT_CW96   30, 66
    SPEC1_EXTRACT_CW96   31, 67
    SPEC1_DEC_4_U24      24, 25
    SPEC1_EXTRACT_CW96   28, 68
    SPEC1_EXTRACT_CW96   29, 69
    SPEC1_EXTRACT_CW96   30, 70
    R4_V_MOV_B32_E32     31, R_VSRC(54)
    SPEC1_DEC_4_U24      26, 27
%endmacro

%macro DOT_TILE_1TOK_DUAL 4
    R4_V_DUAL_DOT2ACC_F32_F16 %1, 24, %3, %2, 27, %4
    R4_V_DUAL_DOT2ACC_F32_F16 %1, 25, %4, %2, 26, %3
%endmacro

%macro DOT_TILE_1TOK_DUAL_REV 4
    R4_V_DUAL_DOT2ACC_F32_F16 %1, 27, %4, %2, 24, %3
    R4_V_DUAL_DOT2ACC_F32_F16 %1, 26, %3, %2, 25, %4
%endmacro

%macro DOT_ACTIVE_PAIRS 1
%assign _t 0
%rep 8
    R4_S_BITCMP1_B32     13, R_IMM(_t)
    R4_S_CBRANCH_SCC0    .dap_dn_%1_%[_t]
    R4_DS_LOAD_B32       30, 41, (_t * 256 + 0)
    R4_DS_LOAD_B32       31, 41, (_t * 256 + 16)
    R4_S_WAIT_DSCNT      0
%if (_t & 1) == 0
    DOT_TILE_1TOK_DUAL     (8 + _t), (16 + (_t ^ 1)), 30, 31
%else
    DOT_TILE_1TOK_DUAL_REV (16 + (_t ^ 1)), (8 + _t), 30, 31
%endif
.dap_dn_%1_%[_t]:
%assign _t (_t + 1)
%endrep
%endmacro

    ; --- Load geometry & scalar config ---
    R4_S_MOV_B32         2,  S_TTMP9
    R4_S_LOAD_B256       44, 0, 80                  ; s44=K, s45=N, s46=n_tok, s47=topk,
                                                    ; s48=split_u, s49=flags, s50=num_uniq, s51=rsv
    R4_S_WAIT_KMCNT      0

    ; Decode split_id (s52) = tgid / (N/128), nb (s15) = tgid % (N/128)
    R4_S_LSHR_B32        21, 45, R_IMM(7)
    R4_S_MOV_B32         52, R_IMM(0)
    R4_S_MOV_B32         15, 2
.div_sp:
    R4_S_CMP_LT_U32      15, 21
    R4_S_CBRANCH_SCC1    .div_sp_done
    R4_S_SUB_CO_U32      15, 15, 21
    R4_S_ADD_CO_U32      52, 52, R_IMM(1)
    R4_S_BRANCH          .div_sp
.div_sp_done:

    R4_V_AND_B32_E32     1,  R_IMM(31), 0
    R4_V_LSHRREV_B32_E32 2,  R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 16, 2
    R4_S_LSHR_B32        17, 44, R_IMM(7)           ; K / 128

    R4_V_AND_B32_E32     5,  R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 5,  R_IMM(2), 5
    R4_V_LSHLREV_B32_E32 6,  R_IMM(3), 1
    R4_S_LSHL_B32        21, 16, R_IMM(8)
    R4_V_ADD_NC_U32_E32  7,  21, 6
    R4_V_LSHLREV_B32_E32 40, R_IMM(4), 1
    R4_V_XOR_B32_E32     42, R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 42, R_IMM(2),  42

    R4_S_MOV_B32_LIT     23, STQ_HAD_SCALE_F32
    R4_S_MOV_B32_LIT     24, STQ_HAD_SCALE_4096_F32
    R4_S_MOV_B32_LIT     28, 256
    R4_S_MOV_B32_LIT     29, 512

    ; win_mask (s34) from flags[1]
    R4_S_MOV_B32_LIT     34, STQ_WIN_W15_MASK
    R4_S_BITCMP1_B32     49, R_IMM(1)
    R4_S_CBRANCH_SCC0    .win_ok
    R4_S_MOV_B32_LIT     34, STQ_WIN_W16_MASK
.win_ok:

    ; Zero final output accumulators v36..v39
    R4_V_MOV_B32_E32     36, R_IMM(0)
    R4_V_MOV_B32_E32     37, R_IMM(0)
    R4_V_MOV_B32_E32     38, R_IMM(0)
    R4_V_MOV_B32_E32     39, R_IMM(0)

    ; u = split_id; loop u < num_uniq step split_u
    R4_S_MOV_B32         20, 52
.u_loop:
    R4_S_CMP_LT_U32      20, 50
    R4_S_CBRANCH_SCC0    .u_done

    ; Load dn_ptrs (+0x18), dn_suh_ptrs (+0x20), dn_n (+0x30), uniq_mask (+0x38), uniq_slots (+0x40)
    R4_S_LOAD_B64        4,  0, 24                  ; dn_ptrs
    R4_S_LOAD_B64        8,  0, 32                  ; dn_suh_ptrs
    R4_S_LOAD_B64        54, 0, 48                  ; dn_n
    R4_S_LOAD_B64        56, 0, 56                  ; uniq_mask
    R4_S_LOAD_B64        58, 0, 64                  ; uniq_slots
    R4_S_WAIT_KMCNT      0

    R4_S_LSHL_B32        21, 20, R_IMM(3)
    R4_S_ADD_CO_U32      4,  4,  21
    R4_S_ADD_CO_CI_U32   5,  5,  R_IMM(0)
    R4_S_ADD_CO_U32      8,  8,  21
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)
    R4_S_LSHL_B32        21, 20, R_IMM(2)
    R4_S_ADD_CO_U32      54, 54, 21
    R4_S_ADD_CO_CI_U32   55, 55, R_IMM(0)
    R4_S_ADD_CO_U32      56, 56, 21
    R4_S_ADD_CO_CI_U32   57, 57, R_IMM(0)
    R4_S_ADD_CO_U32      58, 58, 21
    R4_S_ADD_CO_CI_U32   59, 59, R_IMM(0)

    R4_S_LOAD_B64        6,  4,  0                  ; trellis_va[u]
    R4_S_LOAD_B64        4,  8,  0                  ; suh_va[u]
    R4_S_LOAD_B32        35, 54, 0                  ; s35 = n
    R4_S_LOAD_B32        13, 56, 0                  ; s13 = mask
    R4_S_LOAD_B32        14, 58, 0                  ; s14 = slots
    R4_S_WAIT_KMCNT      0
    R4_S_MOV_B32         8,  4
    R4_S_MOV_B32         9,  5

    R4_S_OR_B32          21, 6, 7
    R4_S_CMP_EQ_U32      21, R_IMM(0)
    R4_S_CBRANCH_SCC1    .u_done
    R4_S_CMP_EQ_U32      13, R_IMM(0)
    R4_S_CBRANCH_SCC1    .u_next

    ; Lookup spec1_table (+0x48)[(n - 16) >> 1] = {mult, mask}
    R4_S_LOAD_B64        54, 0, 72
    R4_S_WAIT_KMCNT      0
    R4_S_SUB_CO_U32      21, 35, R_IMM(16)
    R4_S_LSHL_B32        21, 21, R_IMM(2)
    R4_S_ADD_CO_U32      54, 54, 21
    R4_S_ADD_CO_CI_U32   55, 55, R_IMM(0)
    R4_S_LOAD_B64        32, 54, 0                  ; s32=mult, s33=mask
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32_LIT     21, 0xFFFF
    R4_S_AND_B32         62, 32, 21
    R4_S_LSHR_B32        63, 32, R_IMM(16)

    ; W = n >> 1, Wm1 = W - 1, sh0..sh6 in s64..s70
    R4_S_LSHR_B32        36, 35, R_IMM(1)
    R4_S_SUB_CO_U32      37, 36, R_IMM(1)

    R4_S_LSHR_B32        64, 35, R_IMM(4)
    R4_S_SUB_CO_U32      64, 36, 64
    R4_S_LSHR_B32        65, 35, R_IMM(3)
    R4_S_SUB_CO_U32      65, 36, 65
    R4_S_MUL_I32         66, 35, R_IMM(3)
    R4_S_LSHR_B32        66, 66, R_IMM(4)
    R4_S_SUB_CO_U32      66, 36, 66
    R4_S_LSHR_B32        67, 35, R_IMM(2)
    R4_S_SUB_CO_U32      67, 36, 67
    R4_S_MUL_I32         68, 35, R_IMM(5)
    R4_S_LSHR_B32        68, 68, R_IMM(4)
    R4_S_SUB_CO_U32      68, 36, 68
    R4_S_MUL_I32         69, 35, R_IMM(3)
    R4_S_LSHR_B32        69, 69, R_IMM(3)
    R4_S_SUB_CO_U32      69, 36, 69
    R4_S_MUL_I32         70, 35, R_IMM(7)
    R4_S_LSHR_B32        70, 70, R_IMM(4)
    R4_S_SUB_CO_U32      70, 36, 70

    R4_V_MIN_U32_E32     2,  37, 1
    R4_V_LSHLREV_B32_E32 2,  R_IMM(2), 2
    R4_V_ADD_NC_U32_E32  3,  R_IMM(32), 1
    R4_V_MIN_U32_E32     3,  37, 3
    R4_V_LSHLREV_B32_E32 3,  R_IMM(2), 3

    R4_V_MOV_B32_E32     28, 37
    R4_V_ADD_NC_U32_E32  29, R_IMM(1), 1
    R4_V_MUL_LO_U32      29, R_VSRC(29), 36
    R4_V_SUB_NC_U32_E32  53, R_IMM(0), 29
    R4_V_AND_B32_E32     53, R_IMM(31), 53
    R4_V_ADD_NC_U32_E32  4,  R_NEG(1), 29
    R4_V_LSHRREV_B32_E32 4,  R_IMM(5), 4
    R4_V_ADD_NC_U32_E32  50, R_NEG(1), 4
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 4
    R4_V_CNDMASK_B32_E32 50, R_VSRC(50), 28
    R4_V_ADD_NC_U32_E32  51, R_NEG(1), 50
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 50
    R4_V_CNDMASK_B32_E32 51, R_VSRC(51), 28
    R4_V_ADD_NC_U32_E32  52, R_NEG(1), 51
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 51
    R4_V_CNDMASK_B32_E32 52, R_VSRC(52), 28

    R4_S_CMP_LT_U32      R_IMM(32), 36
    R4_S_CBRANCH_SCC1    .keep_raw_idx
    R4_V_LSHLREV_B32_E32 4,  R_IMM(2), 4
    R4_V_LSHLREV_B32_E32 50, R_IMM(2), 50
    R4_V_LSHLREV_B32_E32 51, R_IMM(2), 51
.keep_raw_idx:

    ; Compute T_ptr(kt=0, tn=nb*8+wave) and k_stride_bytes (s22)
    R4_S_LSHL_B32        21, 15, R_IMM(3)
    R4_S_ADD_CO_U32      21, 21, 16
    R4_S_LSHL_B32        42, 35, R_IMM(1)
    R4_S_AND_B32         25, 49, R_IMM(1)
    R4_S_CMP_EQ_U32      25, R_IMM(0)
    R4_S_CBRANCH_SCC0    .pm_stride

    R4_S_LSHR_B32        22, 45, R_IMM(4)
    R4_S_MUL_I32         22, 22, 42
    R4_S_MUL_I32         25, 21, 42
    R4_S_MUL_HI_U32      43, 21, 42
    R4_S_BRANCH          .add_t_off

.pm_stride:
    R4_S_LSHL_B32        22, 42, R_IMM(1)
    R4_S_LSHR_B32        25, 21, R_IMM(1)
    R4_S_LSHR_B32        43, 44, R_IMM(3)
    R4_S_MUL_I32         25, 25, 43
    R4_S_AND_B32         43, 21, R_IMM(1)
    R4_S_OR_B32          25, 25, 43
    R4_S_MUL_HI_U32      43, 25, 42
    R4_S_MUL_I32         25, 25, 42

.add_t_off:
    R4_S_ADD_CO_U32      6,  6,  25
    R4_S_ADD_CO_CI_U32   7,  7,  43

    ; Compute wave's slot_wave (s31) and exp_in_f32 ptr: exp_in + (wave*topk + slot_wave)*K*4
    R4_S_LSHL_B32        31, 16, R_IMM(2)
    R4_S_LSHR_B32        31, 14, 31
    R4_S_AND_B32         31, 31, R_IMM(15)
    R4_S_LOAD_B64        10, 0,  8
    R4_S_WAIT_KMCNT      0
    R4_S_MUL_I32         21, 16, 47
    R4_S_ADD_CO_U32      21, 21, 31
    R4_S_LSHL_B32        25, 44, R_IMM(2)
    R4_S_MUL_I32         21, 21, 25
    R4_S_ADD_CO_U32      10, 10, 21
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

    ; Zero per-expert accumulators v8..v23
%assign _r 8
%rep 16
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    R4_S_MOV_B32         26, R_IMM(0)
    R4_S_MOV_B32         71, R_IMM(0)

.kb_loop:
    R4_S_BITCMP1_B32     13, 16
    R4_S_CBRANCH_SCC0    .skip_rot

    R4_GLOBAL_LOAD_B128  24, 40, 10, 0
    R4_GLOBAL_LOAD_B64   28, 6,  8,  0
    R4_S_WAIT_LOADCNT    0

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

    STQ_FWHT128_V24_27

    R4_V_MUL_F32_E32     24, 23, 24
    R4_V_MUL_F32_E32     25, 23, 25
    R4_V_MUL_F32_E32     26, 23, 26
    R4_V_MUL_F32_E32     27, 23, 27
    R4_V_CVT_PK_RTZ_F16_F32_E32 28, R_VSRC(24), 25
    R4_V_CVT_PK_RTZ_F16_F32_E32 29, R_VSRC(26), 27
    R4_V_ADD_NC_U32_E32  32, 71, 7
    R4_DS_STORE_B64      32, 28, 0
    R4_S_WAIT_DSCNT      0

.skip_rot:
    R4_S_BARRIER

    R4_S_ADD_CO_U32      10, 10, 29
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_ADD_CO_U32      8,  8,  28
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)

    R4_V_ADD_NC_U32_E32  41, 71, 5
    R4_S_MOV_B32         27, R_IMM(0)

    R4_S_CMP_LT_U32      R_IMM(32), 36
    R4_S_CBRANCH_SCC1    .kt_loop_w64

    ; --- Fast inner loop for W <= 32 (n <= 64): 1 load/tile, 2-tile pipelined ---
    R4_GLOBAL_LOAD_B32   43, 2, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
    R4_GLOBAL_LOAD_B32   44, 2, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)

.kt_loop_w32:
    R4_S_WAIT_LOADCNT    1
    R4_DS_BPERMUTE_B32   28, 4,  43
    R4_DS_BPERMUTE_B32   29, 50, 43
    R4_DS_BPERMUTE_B32   30, 51, 43
    R4_S_WAIT_DSCNT      0
    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC0    .w32_no_pfa
    R4_GLOBAL_LOAD_B32   43, 2, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
.w32_no_pfa:
    R4_V_ALIGNBIT_B32    54, R_VSRC(29), R_VSRC(28), R_VSRC(53)
    R4_V_ALIGNBIT_B32    55, R_VSRC(30), R_VSRC(29), R_VSRC(53)
    SPEC1_DEC8_W32
    DOT_ACTIVE_PAIRS     w32a
    R4_V_ADD_NC_U32_E32  41, R_IMM(32), 41

    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC0    .w32_wait0_b
    R4_S_WAIT_LOADCNT    1
    R4_S_BRANCH          .w32_bperm_b
.w32_wait0_b:
    R4_S_WAIT_LOADCNT    0
.w32_bperm_b:
    R4_DS_BPERMUTE_B32   28, 4,  44
    R4_DS_BPERMUTE_B32   29, 50, 44
    R4_DS_BPERMUTE_B32   30, 51, 44
    R4_S_WAIT_DSCNT      0
    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC0    .w32_no_pfb
    R4_GLOBAL_LOAD_B32   44, 2, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
.w32_no_pfb:
    R4_V_ALIGNBIT_B32    54, R_VSRC(29), R_VSRC(28), R_VSRC(53)
    R4_V_ALIGNBIT_B32    55, R_VSRC(30), R_VSRC(29), R_VSRC(53)
    SPEC1_DEC8_W32
    DOT_ACTIVE_PAIRS     w32b
    R4_V_ADD_NC_U32_E32  41, R_IMM(32), 41

    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_LT_U32      27, R_IMM(4)
    R4_S_CBRANCH_SCC1    .kt_loop_w32
    R4_S_BRANCH          .kb_next

    ; --- General inner loop for W > 32 (66 <= n <= 128): 2 loads/tile ---
.kt_loop_w64:
    R4_GLOBAL_LOAD_B32   43, 2, 6, 0
    R4_GLOBAL_LOAD_B32   44, 3, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
    R4_S_WAIT_LOADCNT    0

    SPEC1_GATHER_W64     57, 4,  43, 44
    SPEC1_GATHER_W64     58, 50, 43, 44
    SPEC1_GATHER_W64     59, 51, 43, 44
    SPEC1_GATHER_W64     60, 52, 43, 44
    R4_V_ALIGNBIT_B32    54, R_VSRC(58), R_VSRC(57), R_VSRC(53)
    R4_V_ALIGNBIT_B32    55, R_VSRC(59), R_VSRC(58), R_VSRC(53)
    R4_V_ALIGNBIT_B32    56, R_VSRC(60), R_VSRC(59), R_VSRC(53)

    SPEC1_DEC8_W64
    DOT_ACTIVE_PAIRS     w64

    R4_V_ADD_NC_U32_E32  41, R_IMM(32), 41
    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_LT_U32      27, R_IMM(8)
    R4_S_CBRANCH_SCC1    .kt_loop_w64

.kb_next:
    R4_S_MOV_B32_LIT     21, 2048
    R4_S_XOR_B32         71, 71, 21
    R4_S_ADD_CO_U32      26, 26, R_IMM(1)
    R4_S_CMP_LT_U32      26, 17
    R4_S_CBRANCH_SCC1    .kb_loop

    R4_S_BARRIER

    ; ========================================================================
    ; Expert Epilogue: K_RED4 -> LDS -> FWHT128 -> svh * HAD_SCALE_4096 * topk_w -> acc
    ; ========================================================================
%assign _t 0
%rep 8
    R4_S_BITCMP1_B32     13, R_IMM(_t)
    R4_S_CBRANCH_SCC0    .skip_red_%[_t]
    STQ_K_RED4_2         (8 + _t), (16 + (_t ^ 1))
.skip_red_%[_t]:
%assign _t (_t + 1)
%endrep

    R4_V_AND_B32_E32     28, R_IMM(3), 1
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 28
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .lds_skip

    R4_V_LSHRREV_B32_E32 29, R_IMM(2), 1
    R4_S_LSHL_B32        21, 16, R_IMM(4)
    R4_V_ADD_NC_U32_E32  29, 21, 29
    R4_V_LSHLREV_B32_E32 29, R_IMM(2), 29

%assign _t 0
%rep 8
    R4_S_BITCMP1_B32     13, R_IMM(_t)
    R4_S_CBRANCH_SCC0    .skip_st_%[_t]
    R4_DS_STORE_B32      29, (8  + _t),       (_t * 512 + 0)
    R4_DS_STORE_B32      29, (16 + (_t ^ 1)), (_t * 512 + 32)
.skip_st_%[_t]:
%assign _t (_t + 1)
%endrep

.lds_skip:
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_S_BITCMP1_B32     13, 16
    R4_S_CBRANCH_SCC0    .u_barrier

    R4_S_LSHL_B32        21, 16, R_IMM(9)
    R4_V_ADD_NC_U32_E32  29, 21, 40
    R4_DS_LOAD_B32       24, 29, 0
    R4_DS_LOAD_B32       25, 29, 4
    R4_DS_LOAD_B32       26, 29, 8
    R4_DS_LOAD_B32       27, 29, 12
    R4_S_WAIT_DSCNT      0

    STQ_FWHT128_V24_27

    R4_S_LOAD_B64        54, 0, 40                  ; dn_svh_ptrs
    R4_S_LOAD_B64        10, 0, 16                  ; topk_w
    R4_S_WAIT_KMCNT      0

    R4_S_LSHL_B32        21, 20, R_IMM(3)
    R4_S_ADD_CO_U32      54, 54, 21
    R4_S_ADD_CO_CI_U32   55, 55, R_IMM(0)
    R4_S_LOAD_B64        4,  54, 0

    R4_S_MUL_I32         21, 16, 47
    R4_S_ADD_CO_U32      21, 21, 31
    R4_S_LSHL_B32        21, 21, R_IMM(2)
    R4_S_ADD_CO_U32      10, 10, 21
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_LOAD_B32        21, 10, 0
    R4_S_WAIT_KMCNT      0

    R4_S_LSHL_B32        25, 15, R_IMM(8)
    R4_S_ADD_CO_U32      4,  4,  25
    R4_S_ADD_CO_CI_U32   5,  5,  R_IMM(0)
    R4_GLOBAL_LOAD_B64   28, 6,  4, 0
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHRREV_B32_E32 30, R_IMM(16), 28
    R4_V_LSHRREV_B32_E32 31, R_IMM(16), 29
    R4_V_CVT_F32_F16_E32 28, R_VSRC(28)
    R4_V_CVT_F32_F16_E32 30, R_VSRC(30)
    R4_V_CVT_F32_F16_E32 29, R_VSRC(29)
    R4_V_CVT_F32_F16_E32 31, R_VSRC(31)

    R4_V_MOV_B32_E32     32, 24
    R4_V_MUL_F32_E32     32, 21, 32
    R4_V_MUL_F32_E32     28, R_VSRC(32), 28
    R4_V_MUL_F32_E32     30, R_VSRC(32), 30
    R4_V_MUL_F32_E32     29, R_VSRC(32), 29
    R4_V_MUL_F32_E32     31, R_VSRC(32), 31

    R4_V_FMAC_F32_E32    36, R_VSRC(28), 24
    R4_V_FMAC_F32_E32    37, R_VSRC(30), 25
    R4_V_FMAC_F32_E32    38, R_VSRC(29), 26
    R4_V_FMAC_F32_E32    39, R_VSRC(31), 27

.u_barrier:
    R4_S_BARRIER
.u_next:
    R4_S_ADD_CO_U32      20, 20, 48
    R4_S_BRANCH          .u_loop

.u_done:
    R4_S_CMP_LT_U32      16, 46
    R4_S_CBRANCH_SCC0    .exit

    R4_S_LOAD_B64        4,  0, 0
    R4_S_WAIT_KMCNT      0

    R4_S_MUL_I32         21, 52, 46
    R4_S_ADD_CO_U32      21, 21, 16
    R4_S_LSHL_B32        25, 45, R_IMM(2)
    R4_S_MUL_I32         21, 21, 25
    R4_S_LSHL_B32        25, 15, R_IMM(9)
    R4_S_ADD_CO_U32      21, 21, 25
    R4_S_ADD_CO_U32      4,  4,  21
    R4_S_ADD_CO_CI_U32   5,  5,  R_IMM(0)
    R4_GLOBAL_STORE_B128 40, 36, 4, 0

.exit:
    R4_S_ENDPGM
