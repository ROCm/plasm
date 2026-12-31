; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; serving/stq/k_stq_pair1_m5_w2.asm - RDNA4 (gfx1201) Single-Read Deduplicated
; STQ PAIR1 Mistral 5 MoE w2 Down-Reduce
;
; Supports B = 1..8, mixed rates n in [24..64], per-expert ragged padded_H
; (K_exp = desc[e].padded_H, exp_in_f32 stride H_max*4), pack and pair_major
; tile orders, w16 / w18 / w16_18 windows, optional split_u, and both direct
; resident VAs and WsEngine slot_ptrs.
;
; Kernarg (112B):
;   +0x00: u64 out_f32          (f32[split_u, B, L], stride n_tok*L*4 per split)
;   +0x08: u64 exp_in_f32       (f32[B, topk, H_max])
;   +0x10: u64 topk_w           (f32[B, topk])
;   +0x18: u64 exp_desc         (M5ExpDesc[n_exp], 64B/expert)
;   +0x20: u64 slot_ptrs        (u64[n_exp] or 0 to use desc[e].w2_trellis_va)
;   +0x28: u64 uniq_ids         (u32[U_max], 0xFFFFFFFF early break)
;   +0x30: u64 uniq_mask        (u32[U_max], 8-bit active token mask)
;   +0x38: u64 uniq_slots       (u32[U_max], 8x 4-bit nibbles, slot 0..topk-1)
;   +0x40: u64 pair1_table      (21x 16B: {mult, (32-rot)&31, mask0, mask1})
;   +0x48: u32 H_max            (exp_in_f32 stride, multiple of 128)
;   +0x4C: u32 L                (output latent dim, multiple of 128)
;   +0x50: u32 n_tok            (B in 1..8)
;   +0x54: u32 topk             (slots per token, e.g. 10)
;   +0x58: u32 split_u          (>= 1)
;   +0x5C: u32 flags            (bit 0: tile_order; bits 2:1: win_mode)
;   +0x60: u32 num_uniq         (max entries to scan, <= 80)
;   +0x64: u32 reserved[3]
;
; Launch: block_x = 256, grid_x = (split_u * (L / 128)) * 256, lds_bytes = 4096
; VGPRs: 48 (v0..v47)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "stq_isa.inc"
%include "stq_tables.inc"

RDNA4_KERNEL_DESC 256, 112, 4096, 48, 0, 0x80
times (256 - 64) db 0

%macro M5W2_PAIR1_DECODE_4_UNSCALED 0
    R4_V_ALIGNBIT_B32    24, R_VSRC(32), R_VSRC(33), 37
    R4_V_ALIGNBIT_B32    25, R_VSRC(32), R_VSRC(33), 38
    R4_V_LSHRREV_B32_E32 26, 39, 33
    R4_V_AND_B32_E32     24, 36, 24
    R4_V_AND_B32_E32     25, 36, 25
    R4_V_AND_B32_E32     26, 36, 26
    R4_V_AND_B32_E32     27, 36, 33
    R4_V_MUL_U32_U24_E32 28, 68, 24
    R4_V_MUL_U32_U24_E32 29, 68, 25
    R4_V_MUL_U32_U24_E32 30, 68, 26
    R4_V_MUL_U32_U24_E32 31, 68, 27
    R4_V_MUL_U32_U24_E32 24, 67, 24
    R4_V_MUL_U32_U24_E32 25, 67, 25
    R4_V_MUL_U32_U24_E32 26, 67, 26
    R4_V_MUL_U32_U24_E32 27, 67, 27
    R4_V_LSHL_ADD_U32    24, R_VSRC(28), R_IMM(16), R_VSRC(24)
    R4_V_LSHL_ADD_U32    25, R_VSRC(29), R_IMM(16), R_VSRC(25)
    R4_V_LSHL_ADD_U32    26, R_VSRC(30), R_IMM(16), R_VSRC(26)
    R4_V_LSHL_ADD_U32    27, R_VSRC(31), R_IMM(16), R_VSRC(27)
    R4_V_ALIGNBIT_B32    28, R_VSRC(24), R_VSRC(24), 33
    R4_V_ALIGNBIT_B32    29, R_VSRC(25), R_VSRC(25), 33
    R4_V_ALIGNBIT_B32    30, R_VSRC(26), R_VSRC(26), 33
    R4_V_ALIGNBIT_B32    31, R_VSRC(27), R_VSRC(27), 33
    R4_V_AND_B32_E32     24, 34, 24
    R4_V_AND_B32_E32     25, 34, 25
    R4_V_AND_B32_E32     26, 34, 26
    R4_V_AND_B32_E32     27, 34, 27
    R4_V_AND_B32_E32     28, 35, 28
    R4_V_AND_B32_E32     29, 35, 29
    R4_V_AND_B32_E32     30, 35, 30
    R4_V_AND_B32_E32     31, 35, 31
    R4_V_ADD_F16_LO_E32  24, 24
    R4_V_ADD_F16_LO_E32  25, 25
    R4_V_ADD_F16_LO_E32  26, 26
    R4_V_ADD_F16_LO_E32  27, 27
    R4_V_ADD_F16_HI_E32  24, 28
    R4_V_ADD_F16_HI_E32  25, 29
    R4_V_ADD_F16_HI_E32  26, 30
    R4_V_ADD_F16_HI_E32  27, 31
%endmacro

%macro M5W2_PAIR1_DECODE_4_LO32 0
    R4_V_LSHRREV_B32_E32 24, 37, 33
    R4_V_LSHRREV_B32_E32 25, 38, 33
    R4_V_LSHRREV_B32_E32 26, 39, 33
    R4_V_AND_B32_E32     24, 36, 24
    R4_V_AND_B32_E32     25, 36, 25
    R4_V_AND_B32_E32     26, 36, 26
    R4_V_AND_B32_E32     27, 36, 33
    R4_V_MUL_U32_U24_E32 28, 68, 24
    R4_V_MUL_U32_U24_E32 29, 68, 25
    R4_V_MUL_U32_U24_E32 30, 68, 26
    R4_V_MUL_U32_U24_E32 31, 68, 27
    R4_V_MUL_U32_U24_E32 24, 67, 24
    R4_V_MUL_U32_U24_E32 25, 67, 25
    R4_V_MUL_U32_U24_E32 26, 67, 26
    R4_V_MUL_U32_U24_E32 27, 67, 27
    R4_V_LSHL_ADD_U32    24, R_VSRC(28), R_IMM(16), R_VSRC(24)
    R4_V_LSHL_ADD_U32    25, R_VSRC(29), R_IMM(16), R_VSRC(25)
    R4_V_LSHL_ADD_U32    26, R_VSRC(30), R_IMM(16), R_VSRC(26)
    R4_V_LSHL_ADD_U32    27, R_VSRC(31), R_IMM(16), R_VSRC(27)
    R4_V_ALIGNBIT_B32    28, R_VSRC(24), R_VSRC(24), 33
    R4_V_ALIGNBIT_B32    29, R_VSRC(25), R_VSRC(25), 33
    R4_V_ALIGNBIT_B32    30, R_VSRC(26), R_VSRC(26), 33
    R4_V_ALIGNBIT_B32    31, R_VSRC(27), R_VSRC(27), 33
    R4_V_AND_B32_E32     24, 34, 24
    R4_V_AND_B32_E32     25, 34, 25
    R4_V_AND_B32_E32     26, 34, 26
    R4_V_AND_B32_E32     27, 34, 27
    R4_V_AND_B32_E32     28, 35, 28
    R4_V_AND_B32_E32     29, 35, 29
    R4_V_AND_B32_E32     30, 35, 30
    R4_V_AND_B32_E32     31, 35, 31
    R4_V_ADD_F16_LO_E32  24, 24
    R4_V_ADD_F16_LO_E32  25, 25
    R4_V_ADD_F16_LO_E32  26, 26
    R4_V_ADD_F16_LO_E32  27, 27
    R4_V_ADD_F16_HI_E32  24, 28
    R4_V_ADD_F16_HI_E32  25, 29
    R4_V_ADD_F16_HI_E32  26, 30
    R4_V_ADD_F16_HI_E32  27, 31
%endmacro

%macro M5W2_DOT_DUAL 4
    R4_V_DUAL_DOT2ACC_F32_F16 %1, 24, %3, %2, 27, %4
    R4_V_DUAL_DOT2ACC_F32_F16 %1, 25, %4, %2, 26, %3
%endmacro

%macro M5W2_DOT_DUAL_REV 4
    R4_V_DUAL_DOT2ACC_F32_F16 %1, 27, %4, %2, 24, %3
    R4_V_DUAL_DOT2ACC_F32_F16 %1, 26, %3, %2, 25, %4
%endmacro

%macro M5W2_DOT_ACTIVE 1
%assign _t 0
%rep 8
    R4_S_BITCMP1_B32     13, R_IMM(_t)
    R4_S_CBRANCH_SCC0    .dap_%1_%[_t]
    R4_DS_LOAD_B32       30, 41, (_t * 256 + 0)
    R4_DS_LOAD_B32       31, 41, (_t * 256 + 16)
    R4_S_WAIT_DSCNT      0
%if (_t & 1) == 0
    M5W2_DOT_DUAL        (8 + _t), (16 + (_t ^ 1)), 30, 31
%else
    M5W2_DOT_DUAL_REV    (16 + (_t ^ 1)), (8 + _t), 30, 31
%endif
.dap_%1_%[_t]:
%assign _t (_t + 1)
%endrep
%endmacro

%macro M5W2_CONSUME_2T_PF 2
    R4_S_WAIT_LOADCNT    3
    R4_DS_BPERMUTE_B32   32, 3,  %1
    R4_DS_BPERMUTE_B32   33, 4,  %1
    R4_DS_BPERMUTE_B32   21, 13, %1
    R4_DS_BPERMUTE_B32   22, 14, %1
    R4_DS_LOAD_B32       17, 41, (%2 + 0)
    R4_DS_LOAD_B32       18, 41, (%2 + 16)
    R4_DS_LOAD_B32       19, 41, (%2 + 32)
    R4_DS_LOAD_B32       20, 41, (%2 + 48)
    R4_S_WAIT_DSCNT      0
    R4_GLOBAL_LOAD_B32   %1, 15, 6, 0
    R4_S_ADD_CO_U32      6,  6, 64
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
    R4_V_ALIGNBIT_B32    33, R_VSRC(33), R_VSRC(32), R_VSRC(45)
    M5W2_PAIR1_DECODE_4_LO32
    M5W2_DOT_DUAL        8, 23, 17, 18
    R4_V_ALIGNBIT_B32    33, R_VSRC(22), R_VSRC(21), R_VSRC(45)
    M5W2_PAIR1_DECODE_4_LO32
    M5W2_DOT_DUAL        8, 23, 19, 20
%endmacro

%macro M5W2_CONSUME_2T_TAIL 3
    R4_S_WAIT_LOADCNT    %3
    R4_DS_BPERMUTE_B32   32, 3,  %1
    R4_DS_BPERMUTE_B32   33, 4,  %1
    R4_DS_BPERMUTE_B32   21, 13, %1
    R4_DS_BPERMUTE_B32   22, 14, %1
    R4_DS_LOAD_B32       17, 41, (%2 + 0)
    R4_DS_LOAD_B32       18, 41, (%2 + 16)
    R4_DS_LOAD_B32       19, 41, (%2 + 32)
    R4_DS_LOAD_B32       20, 41, (%2 + 48)
    R4_S_WAIT_DSCNT      0
    R4_V_ALIGNBIT_B32    33, R_VSRC(33), R_VSRC(32), R_VSRC(45)
    M5W2_PAIR1_DECODE_4_LO32
    M5W2_DOT_DUAL        8, 23, 17, 18
    R4_V_ALIGNBIT_B32    33, R_VSRC(22), R_VSRC(21), R_VSRC(45)
    M5W2_PAIR1_DECODE_4_LO32
    M5W2_DOT_DUAL        8, 23, 19, 20
%endmacro

%macro M5W2_CONSUME_HI64_PF 2
    R4_S_WAIT_LOADCNT    3
    R4_DS_BPERMUTE_B32   32, 3,  %1
    R4_DS_BPERMUTE_B32   33, 4,  %1
    R4_DS_BPERMUTE_B32   34, 44, %1
    R4_DS_LOAD_B32       17, 41, (%2 + 0)
    R4_DS_LOAD_B32       18, 41, (%2 + 16)
    R4_S_WAIT_DSCNT      0
    R4_GLOBAL_LOAD_B32   %1, 2, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
    R4_V_ALIGNBIT_B32    28, R_VSRC(33), R_VSRC(32), R_VSRC(45)
    R4_V_ALIGNBIT_B32    32, R_VSRC(34), R_VSRC(33), R_VSRC(45)
    R4_V_MOV_B32_E32     33, R_VSRC(28)
    M5W2_PAIR1_DECODE_4_UNSCALED
    M5W2_DOT_DUAL        8, 23, 17, 18
%endmacro

%macro M5W2_CONSUME_HI64_TAIL 3
    R4_S_WAIT_LOADCNT    %3
    R4_DS_BPERMUTE_B32   32, 3,  %1
    R4_DS_BPERMUTE_B32   33, 4,  %1
    R4_DS_BPERMUTE_B32   34, 44, %1
    R4_DS_LOAD_B32       17, 41, (%2 + 0)
    R4_DS_LOAD_B32       18, 41, (%2 + 16)
    R4_S_WAIT_DSCNT      0
    R4_V_ALIGNBIT_B32    28, R_VSRC(33), R_VSRC(32), R_VSRC(45)
    R4_V_ALIGNBIT_B32    32, R_VSRC(34), R_VSRC(33), R_VSRC(45)
    R4_V_MOV_B32_E32     33, R_VSRC(28)
    M5W2_PAIR1_DECODE_4_UNSCALED
    M5W2_DOT_DUAL        8, 23, 17, 18
%endmacro

    ; --- Load scalar config ---
    R4_S_MOV_B32         2,  S_TTMP9                ; tgid = split_id * (L/128) + nb
    R4_S_LOAD_B64        44, 0, 72                  ; s44=H_max, s45=L
    R4_S_LOAD_B64        46, 0, 80                  ; s46=n_tok, s47=topk
    R4_S_LOAD_B64        48, 0, 88                  ; s48=split_u, s49=flags
    R4_S_LOAD_B32        50, 0, 96                  ; s50=num_uniq
    R4_S_WAIT_KMCNT      0

    ; Decode split_id (s52) = tgid / (L/128), nb (s15) = tgid % (L/128)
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

    ; --- Lane & wave geometry ---
    R4_V_AND_B32_E32     1,  R_IMM(31), 0
    R4_V_LSHRREV_B32_E32 2,  R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 16, 2                    ; s16 = wave (0..7)

    R4_V_AND_B32_E32     5,  R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 5,  R_IMM(2), 5
    R4_V_LSHLREV_B32_E32 6,  R_IMM(3), 1
    R4_S_LSHL_B32        21, 16, R_IMM(8)
    R4_V_ADD_NC_U32_E32  7,  21, 6
    R4_V_LSHLREV_B32_E32 40, R_IMM(4), 1
    R4_V_XOR_B32_E32     42, R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 42, R_IMM(2),  42

    R4_S_MOV_B32_LIT     60, STQ_PERM_LO
    R4_S_MOV_B32_LIT     61, STQ_PERM_HI
    R4_S_MOV_B32_LIT     23, STQ_HAD_SCALE_F32
    R4_S_MOV_B32_LIT     24, STQ_HAD_SCALE_4096_F32
    R4_S_MOV_B32_LIT     28, 256
    R4_S_MOV_B32_LIT     29, 512

    ; Zero output accumulators v36..v39 (4 cols for token t = wave)
    R4_V_MOV_B32_E32     36, R_IMM(0)
    R4_V_MOV_B32_E32     37, R_IMM(0)
    R4_V_MOV_B32_E32     38, R_IMM(0)
    R4_V_MOV_B32_E32     39, R_IMM(0)

    R4_S_MOV_B32         20, 52                     ; u = split_id, split_id + split_u, ...

    ; ========================================================================
    ; Outer loop over unique active experts u < num_uniq
    ; ========================================================================
.u_loop:
    R4_S_CMP_LT_U32      20, 50
    R4_S_CBRANCH_SCC0    .u_done

    R4_S_LOAD_B64        4,  0, 40                  ; uniq_ids
    R4_S_LOAD_B64        54, 0, 48                  ; uniq_mask
    R4_S_LOAD_B64        56, 0, 56                  ; uniq_slots
    R4_S_WAIT_KMCNT      0

    R4_S_LSHL_B32        21, 20, R_IMM(2)
    R4_S_ADD_CO_U32      4,  4,  21
    R4_S_ADD_CO_CI_U32   5,  5,  R_IMM(0)
    R4_S_ADD_CO_U32      54, 54, 21
    R4_S_ADD_CO_CI_U32   55, 55, R_IMM(0)
    R4_S_ADD_CO_U32      56, 56, 21
    R4_S_ADD_CO_CI_U32   57, 57, R_IMM(0)
    R4_S_LOAD_B32        12, 4,  0                  ; s12 = e
    R4_S_LOAD_B32        13, 54, 0                  ; s13 = mask
    R4_S_LOAD_B32        14, 56, 0                  ; s14 = slots
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32_LIT     21, 0xFFFFFFFF
    R4_S_CMP_EQ_U32      12, 21
    R4_S_CBRANCH_SCC1    .u_done
    R4_S_CMP_EQ_U32      13, R_IMM(0)
    R4_S_CBRANCH_SCC1    .u_next

    ; Load exp_desc (+0x18), slot_ptrs (+0x20), pair1_table (+0x40)
    R4_S_LOAD_B64        4,  0, 24                  ; exp_desc
    R4_S_LOAD_B64        54, 0, 32                  ; slot_ptrs
    R4_S_LOAD_B64        56, 0, 64                  ; pair1_table
    R4_S_WAIT_KMCNT      0

    ; desc_ptr = exp_desc + (e << 6)
    R4_S_LSHL_B32        21, 12, R_IMM(6)
    R4_S_LSHR_B32        25, 12, R_IMM(26)
    R4_S_ADD_CO_U32      4,  4,  21
    R4_S_ADD_CO_CI_U32   5,  5,  25

    ; Load desc[e]: w2_suh (+0x10), w2_svh (+0x18), padded_H (+0x20), rate_n2 (+0x28), w2_slot_off (+0x2C), w2_trellis_va (+0x38)
    R4_S_LOAD_B64        8,  4, 16                  ; s[8:9]   = w2_suh_va
    R4_S_LOAD_B64        58, 4, 24                  ; s[58:59] = w2_svh_va
    R4_S_LOAD_B32        51, 4, 32                  ; s51      = padded_H (K_exp)
    R4_S_LOAD_B64        40, 4, 40                  ; s40      = rate_n2, s41 = w2_slot_off
    R4_S_LOAD_B64        6,  4, 56                  ; s[6:7]   = w2_trellis_va
    R4_S_WAIT_KMCNT      0

    ; If slot_ptrs != 0, override w2_trellis_va = slot_ptrs[e] + w2_slot_off
    R4_S_OR_B32          21, 54, 55
    R4_S_CMP_EQ_U32      21, R_IMM(0)
    R4_S_CBRANCH_SCC1    .have_w2_va
    R4_S_LSHL_B32        21, 12, R_IMM(3)
    R4_S_ADD_CO_U32      54, 54, 21
    R4_S_ADD_CO_CI_U32   55, 55, R_IMM(0)
    R4_S_LOAD_B64        6,  54, 0
    R4_S_WAIT_KMCNT      0
    R4_S_OR_B32          21, 6, 7
    R4_S_CMP_EQ_U32      21, R_IMM(0)
    R4_S_CBRANCH_SCC1    .u_next
    R4_S_ADD_CO_U32      6,  6,  41
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
.have_w2_va:
    R4_S_OR_B32          21, 6, 7
    R4_S_CMP_EQ_U32      21, R_IMM(0)
    R4_S_CBRANCH_SCC1    .u_next
    R4_S_CMP_EQ_U32      51, R_IMM(0)
    R4_S_CBRANCH_SCC1    .u_next

    R4_S_LSHR_B32        17, 51, R_IMM(7)           ; s17 = K_blocks = padded_H / 128

    ; Load PAIR1 row {mult, rshift, mask0, mask1}
    R4_S_SUB_CO_U32      21, 40, R_IMM(24)
    R4_S_LSHL_B32        21, 21, R_IMM(3)
    R4_S_ADD_CO_U32      56, 56, 21
    R4_S_ADD_CO_CI_U32   57, 57, R_IMM(0)
    R4_S_LOAD_B128       32, 56, 0
    R4_S_LOAD_B64        10, 0,  8                  ; exp_in_f32
    R4_S_WAIT_KMCNT      0

    ; Compute win_mask (s36) from flags[2:1]
    R4_S_MOV_B32_LIT     36, STQ_WIN_W16_MASK
    R4_S_LSHR_B32        21, 49, R_IMM(1)
    R4_S_AND_B32         21, 21, R_IMM(3)
    R4_S_CMP_EQ_U32      21, R_IMM(0)
    R4_S_CBRANCH_SCC1    .win_done
    R4_S_CMP_EQ_U32      21, R_IMM(1)
    R4_S_CBRANCH_SCC1    .win_18
    R4_S_CMP_GE_U32      40, R_IMM(48)
    R4_S_CBRANCH_SCC0    .win_done
.win_18:
    R4_S_MOV_B32_LIT     36, STQ_WIN_W18_MASK
.win_done:

    ; See k_stq_pair1_moe_dn.asm for per-lane shift/bpermute setup.
    R4_S_LSHR_B32        41, 40, R_IMM(1)
    R4_S_SUB_CO_U32      42, 41, R_IMM(1)
    R4_S_LSHR_B32        37, 40, R_IMM(3)
    R4_S_SUB_CO_U32      37, 41, 37
    R4_S_LSHR_B32        38, 40, R_IMM(2)
    R4_S_SUB_CO_U32      38, 41, 38
    R4_S_MUL_I32         39, 40, R_IMM(3)
    R4_S_LSHR_B32        39, 39, R_IMM(3)
    R4_S_SUB_CO_U32      39, 41, 39

    R4_V_MIN_U32_E32     2,  42, 1
    R4_V_LSHLREV_B32_E32 2,  R_IMM(2), 2

    R4_V_MOV_B32_E32     28, 42
    R4_V_ADD_NC_U32_E32  29, R_IMM(1), 1
    R4_V_MUL_LO_U32      29, R_VSRC(29), 41
    R4_V_SUB_NC_U32_E32  45, R_IMM(0), 29
    R4_V_AND_B32_E32     45, R_IMM(31), 45
    R4_V_ADD_NC_U32_E32  3,  R_NEG(1), 29
    R4_V_LSHRREV_B32_E32 3,  R_IMM(5), 3
    R4_V_ADD_NC_U32_E32  4,  R_NEG(1), 3
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 3
    R4_V_CNDMASK_B32_E32 4,  R_VSRC(4), 28
    R4_V_ADD_NC_U32_E32  44, R_NEG(1), 4
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 4
    R4_V_CNDMASK_B32_E32 44, R_VSRC(44), 28
    R4_V_LSHLREV_B32_E32 3,  R_IMM(2), 3
    R4_V_LSHLREV_B32_E32 4,  R_IMM(2), 4
    R4_V_LSHLREV_B32_E32 44, R_IMM(2), 44

    ; Compute T_ptr(tk=0, tn=nb*8+wave) and k_stride_bytes (s22) using padded_H (s51) & L (s45)
    R4_S_LSHL_B32        21, 15, R_IMM(3)
    R4_S_ADD_CO_U32      21, 21, 16
    R4_S_LSHL_B32        42, 40, R_IMM(1)
    R4_S_AND_B32         25, 49, R_IMM(1)
    R4_S_CMP_EQ_U32      25, R_IMM(0)
    R4_S_CBRANCH_SCC0    .pm_stride

    ; pack: OT = L / 16
    R4_S_LSHR_B32        22, 45, R_IMM(4)
    R4_S_MUL_I32         22, 22, 42
    R4_S_MUL_I32         25, 21, 42
    R4_S_MUL_HI_U32      43, 21, 42
    R4_S_BRANCH          .add_t_off

.pm_stride:
    ; pair_major: IT * 2 = padded_H >> 3
    R4_S_LSHL_B32        22, 42, R_IMM(1)
    R4_S_LSHR_B32        25, 21, R_IMM(1)
    R4_S_LSHR_B32        43, 51, R_IMM(3)
    R4_S_MUL_I32         25, 25, 43
    R4_S_AND_B32         43, 21, R_IMM(1)
    R4_S_OR_B32          25, 25, 43
    R4_S_MUL_HI_U32      43, 25, 42
    R4_S_MUL_I32         25, 25, 42

.add_t_off:
    R4_S_ADD_CO_U32      6,  6,  25
    R4_S_ADD_CO_CI_U32   7,  7,  43

    ; Extract slot_wave = (slots >> (wave * 4)) & 15 -> s31
    R4_S_LSHL_B32        21, 16, R_IMM(2)
    R4_S_LSHR_B32        31, 14, 21
    R4_S_AND_B32         31, 31, R_IMM(15)

    ; Advance exp_in_f32 by (wave * topk + slot_wave) * H_max * 4
    R4_S_MUL_I32         21, 16, 47
    R4_S_ADD_CO_U32      21, 21, 31
    R4_S_LSHL_B32        25, 44, R_IMM(2)           ; H_max * 4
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
    R4_S_MOV_B32_LIT     66, 0xFFFF
    R4_S_AND_B32         67, 32, 66
    R4_S_LSHR_B32        68, 32, R_IMM(16)

    ; See k_stq_pair1_moe_dn.asm for single-token fast-path dispatch.
    R4_S_SUB_CO_U32      66, 13, R_IMM(1)
    R4_S_AND_B32         66, 13, 66
    R4_S_CMP_EQ_U32      66, R_IMM(0)
    R4_S_CBRANCH_SCC0    .kb_loop
    R4_COLL_S_CTZ_I32_B32 62, 13
    R4_S_CMP_LT_U32      R_IMM(32), 40
    R4_S_CBRANCH_SCC0    .fast_n32_entry
    R4_S_BRANCH          .fast_n64_entry

    ; ========================================================================
    ; Multi-token K-block loop (kb = 0 .. padded_H/128 - 1)
    ; ========================================================================
.kb_loop:
    R4_S_BITCMP1_B32     13, 16
    R4_S_CBRANCH_SCC0    .kb_pf_w_only
    R4_GLOBAL_LOAD_B128  24, 40, 10, 0
    R4_GLOBAL_LOAD_B64   28, 6,  8,  0

.kb_pf_w_only:
    R4_GLOBAL_LOAD_B32   47, 2, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
    R4_GLOBAL_LOAD_B32   43, 2, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)

    R4_S_BITCMP1_B32     13, 16
    R4_S_CBRANCH_SCC0    .skip_rot
    R4_S_WAIT_LOADCNT    2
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
    R4_DS_STORE_B64      7, 28, 0
    R4_S_WAIT_DSCNT      0

.skip_rot:
    R4_S_BARRIER
    R4_S_ADD_CO_U32      8,  8,  28
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 29
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

    R4_S_MOV_B32         27, R_IMM(0)
    R4_V_MOV_B32_E32     41, R_VSRC(5)

    R4_S_CMP_LT_U32      R_IMM(32), 40
    R4_S_CBRANCH_SCC1    .kt_loop

.kt_loop_lo32:
    R4_S_WAIT_LOADCNT    1
    R4_DS_BPERMUTE_B32   32, 3,  47
    R4_DS_BPERMUTE_B32   33, 4,  47
    R4_S_WAIT_DSCNT      0
    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC0    .no_tpf_a32
    R4_GLOBAL_LOAD_B32   47, 2, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
.no_tpf_a32:
    R4_V_ALIGNBIT_B32    33, R_VSRC(33), R_VSRC(32), R_VSRC(45)
    M5W2_PAIR1_DECODE_4_LO32
    M5W2_DOT_ACTIVE      a32
    R4_V_ADD_NC_U32_E32  41, R_IMM(32), 41

    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC0    .wait_b0_32
    R4_S_WAIT_LOADCNT    1
    R4_S_BRANCH          .wait_b_ok32
.wait_b0_32:
    R4_S_WAIT_LOADCNT    0
.wait_b_ok32:
    R4_DS_BPERMUTE_B32   32, 3,  43
    R4_DS_BPERMUTE_B32   33, 4,  43
    R4_S_WAIT_DSCNT      0
    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC0    .no_tpf_b32
    R4_GLOBAL_LOAD_B32   43, 2, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
.no_tpf_b32:
    R4_V_ALIGNBIT_B32    33, R_VSRC(33), R_VSRC(32), R_VSRC(45)
    M5W2_PAIR1_DECODE_4_LO32
    M5W2_DOT_ACTIVE      b32
    R4_V_ADD_NC_U32_E32  41, R_IMM(32), 41
    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_LT_U32      27, R_IMM(4)
    R4_S_CBRANCH_SCC1    .kt_loop_lo32
    R4_S_BRANCH          .kb_next_multi

.kt_loop:
    R4_S_WAIT_LOADCNT    1
    R4_DS_BPERMUTE_B32   32, 3,  47
    R4_DS_BPERMUTE_B32   33, 4,  47
    R4_DS_BPERMUTE_B32   34, 44, 47
    R4_S_WAIT_DSCNT      0
    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC0    .no_tpf_a
    R4_GLOBAL_LOAD_B32   47, 2, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
.no_tpf_a:
    R4_V_ALIGNBIT_B32    28, R_VSRC(33), R_VSRC(32), R_VSRC(45)
    R4_V_ALIGNBIT_B32    32, R_VSRC(34), R_VSRC(33), R_VSRC(45)
    R4_V_MOV_B32_E32     33, R_VSRC(28)
    M5W2_PAIR1_DECODE_4_UNSCALED
    M5W2_DOT_ACTIVE      a64
    R4_V_ADD_NC_U32_E32  41, R_IMM(32), 41

    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC0    .wait_b0
    R4_S_WAIT_LOADCNT    1
    R4_S_BRANCH          .wait_b_ok
.wait_b0:
    R4_S_WAIT_LOADCNT    0
.wait_b_ok:
    R4_DS_BPERMUTE_B32   32, 3,  43
    R4_DS_BPERMUTE_B32   33, 4,  43
    R4_DS_BPERMUTE_B32   34, 44, 43
    R4_S_WAIT_DSCNT      0
    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC0    .no_tpf_b
    R4_GLOBAL_LOAD_B32   43, 2, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
.no_tpf_b:
    R4_V_ALIGNBIT_B32    28, R_VSRC(33), R_VSRC(32), R_VSRC(45)
    R4_V_ALIGNBIT_B32    32, R_VSRC(34), R_VSRC(33), R_VSRC(45)
    R4_V_MOV_B32_E32     33, R_VSRC(28)
    M5W2_PAIR1_DECODE_4_UNSCALED
    M5W2_DOT_ACTIVE      b64
    R4_V_ADD_NC_U32_E32  41, R_IMM(32), 41
    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_LT_U32      27, R_IMM(4)
    R4_S_CBRANCH_SCC1    .kt_loop

.kb_next_multi:
    R4_S_BARRIER
    R4_S_ADD_CO_U32      26, 26, R_IMM(1)
    R4_S_CMP_LT_U32      26, 17
    R4_S_CBRANCH_SCC1    .kb_loop
    R4_S_BRANCH          .epilogue_multi

    ; ========================================================================
    ; Fast Path 1: single token (s62), n <= 32, dual-tile loads
    ; ========================================================================
.fast_n32_entry:
    R4_S_LOAD_B64        10, 0, 8
    R4_S_WAIT_KMCNT      0
    R4_S_LSHL_B32        21, 62, R_IMM(2)
    R4_S_LSHR_B32        21, 14, 21
    R4_S_AND_B32         21, 21, R_IMM(15)          ; slot_act
    R4_S_MUL_I32         66, 62, 47                 ; s62 * topk
    R4_S_ADD_CO_U32      66, 66, 21
    R4_S_LSHL_B32        25, 44, R_IMM(2)           ; H_max * 4
    R4_S_MUL_I32         66, 66, 25
    R4_S_LSHL_B32        21, 16, R_IMM(9)
    R4_S_ADD_CO_U32      66, 66, 21
    R4_S_ADD_CO_U32      10, 10, 66
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_LSHL_B32        21, 16, R_IMM(8)
    R4_S_ADD_CO_U32      8,  8,  21
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)

    R4_S_SUB_CO_U32      66, 41, R_IMM(1)
    R4_S_LSHL_B32        64, 22, R_IMM(1)
    R4_V_AND_B32_E32     28, R_IMM(15), 1
    R4_V_MIN_U32_E32     28, 66, 28
    R4_V_LSHLREV_B32_E32 15, R_IMM(2), 28
    R4_V_ADD_NC_U32_E32  29, 22, 15
    R4_V_CMP_LE_U32_E32  R_IMM(16), 1
    R4_V_CNDMASK_B32_E32 15, R_VSRC(15), 29
    R4_V_ADD_NC_U32_E32  13, R_IMM(64), 3
    R4_V_ADD_NC_U32_E32  14, R_IMM(64), 4
    R4_S_MOV_B32         65, R_IMM(0)

.fast_n32_kb:
    R4_S_ADD_CO_U32      66, 26, 16
    R4_S_CMP_LT_U32      66, 17
    R4_S_CBRANCH_SCC0    .fn32_pf_w_only
    R4_GLOBAL_LOAD_B128  24, 40, 10, 0
    R4_GLOBAL_LOAD_B64   28, 6,  8,  0
    R4_S_MOV_B32_LIT     21, 4096
    R4_S_ADD_CO_U32      10, 10, 21
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_MOV_B32_LIT     21, 2048
    R4_S_ADD_CO_U32      8,  8,  21
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)

.fn32_pf_w_only:
    R4_GLOBAL_LOAD_B32   9,  15, 6, 0
    R4_S_ADD_CO_U32      6,  6,  64
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_GLOBAL_LOAD_B32   10, 15, 6, 0
    R4_S_ADD_CO_U32      6,  6,  64
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_GLOBAL_LOAD_B32   11, 15, 6, 0
    R4_S_ADD_CO_U32      6,  6,  64
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_GLOBAL_LOAD_B32   12, 15, 6, 0
    R4_S_ADD_CO_U32      6,  6,  64
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)

    R4_S_CMP_LT_U32      66, 17
    R4_S_CBRANCH_SCC0    .fn32_skip_rot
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
    STQ_FWHT128_V24_27
    R4_V_MUL_F32_E32     24, 23, 24
    R4_V_MUL_F32_E32     25, 23, 25
    R4_V_MUL_F32_E32     26, 23, 26
    R4_V_MUL_F32_E32     27, 23, 27
    R4_V_CVT_PK_RTZ_F16_F32_E32 28, R_VSRC(24), 25
    R4_V_CVT_PK_RTZ_F16_F32_E32 29, R_VSRC(26), 27
    R4_V_ADD_NC_U32_E32  32, 65, 7
    R4_DS_STORE_B64      32, 28, 0
    R4_S_WAIT_DSCNT      0

.fn32_skip_rot:
    R4_S_BARRIER
    R4_S_SUB_CO_U32      66, 17, 26
    R4_S_CMP_LT_U32      66, R_IMM(8)
    R4_S_CBRANCH_SCC1    .fn32_cnt_ok
    R4_S_MOV_B32         66, R_IMM(8)
.fn32_cnt_ok:
    R4_V_ADD_NC_U32_E32  41, 65, 5
    R4_S_SUB_CO_U32      66, 66, R_IMM(1)
    R4_S_CMP_EQ_U32      66, R_IMM(0)
    R4_S_CBRANCH_SCC1    .fn32_tail

.fn32_inner:
    M5W2_CONSUME_2T_PF   9,  0
    M5W2_CONSUME_2T_PF   10, 64
    M5W2_CONSUME_2T_PF   11, 128
    M5W2_CONSUME_2T_PF   12, 192
    R4_V_ADD_NC_U32_E32  41, 28, 41
    R4_S_SUB_CO_U32      66, 66, R_IMM(1)
    R4_S_CMP_EQ_U32      66, R_IMM(0)
    R4_S_CBRANCH_SCC0    .fn32_inner

.fn32_tail:
    M5W2_CONSUME_2T_TAIL 9,  0,   3
    M5W2_CONSUME_2T_TAIL 10, 64,  2
    M5W2_CONSUME_2T_TAIL 11, 128, 1
    M5W2_CONSUME_2T_TAIL 12, 192, 0

    R4_S_MOV_B32_LIT     66, 2048
    R4_S_XOR_B32         65, 65, 66
    R4_S_ADD_CO_U32      26, 26, R_IMM(8)
    R4_S_CMP_LT_U32      26, 17
    R4_S_CBRANCH_SCC1    .fast_n32_kb
    R4_S_BARRIER
    R4_S_BRANCH          .epilogue_single

    ; ========================================================================
    ; Fast Path 2: single token (s62), n in [34..64], 4-tile pipeline
    ; ========================================================================
.fast_n64_entry:
    R4_S_LOAD_B64        10, 0, 8
    R4_S_WAIT_KMCNT      0
    R4_S_LSHL_B32        21, 62, R_IMM(2)
    R4_S_LSHR_B32        21, 14, 21
    R4_S_AND_B32         21, 21, R_IMM(15)
    R4_S_MUL_I32         66, 62, 47
    R4_S_ADD_CO_U32      66, 66, 21
    R4_S_LSHL_B32        25, 44, R_IMM(2)
    R4_S_MUL_I32         66, 66, 25
    R4_S_LSHL_B32        21, 16, R_IMM(9)
    R4_S_ADD_CO_U32      66, 66, 21
    R4_S_ADD_CO_U32      10, 10, 66
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_LSHL_B32        21, 16, R_IMM(8)
    R4_S_ADD_CO_U32      8,  8,  21
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)
    R4_S_MOV_B32         65, R_IMM(0)

.fast_n64_kb:
    R4_S_ADD_CO_U32      66, 26, 16
    R4_S_CMP_LT_U32      66, 17
    R4_S_CBRANCH_SCC0    .fn64_pf_w_only
    R4_GLOBAL_LOAD_B128  24, 40, 10, 0
    R4_GLOBAL_LOAD_B64   28, 6,  8,  0
    R4_S_MOV_B32_LIT     21, 4096
    R4_S_ADD_CO_U32      10, 10, 21
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_MOV_B32_LIT     21, 2048
    R4_S_ADD_CO_U32      8,  8,  21
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)

.fn64_pf_w_only:
    R4_GLOBAL_LOAD_B32   9,  2, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
    R4_GLOBAL_LOAD_B32   10, 2, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
    R4_GLOBAL_LOAD_B32   11, 2, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
    R4_GLOBAL_LOAD_B32   12, 2, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)

    R4_S_CMP_LT_U32      66, 17
    R4_S_CBRANCH_SCC0    .fn64_skip_rot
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
    STQ_FWHT128_V24_27
    R4_V_MUL_F32_E32     24, 23, 24
    R4_V_MUL_F32_E32     25, 23, 25
    R4_V_MUL_F32_E32     26, 23, 26
    R4_V_MUL_F32_E32     27, 23, 27
    R4_V_CVT_PK_RTZ_F16_F32_E32 28, R_VSRC(24), 25
    R4_V_CVT_PK_RTZ_F16_F32_E32 29, R_VSRC(26), 27
    R4_V_ADD_NC_U32_E32  32, 65, 7
    R4_DS_STORE_B64      32, 28, 0
    R4_S_WAIT_DSCNT      0

.fn64_skip_rot:
    R4_S_BARRIER
    R4_S_SUB_CO_U32      66, 17, 26
    R4_S_CMP_LT_U32      66, R_IMM(8)
    R4_S_CBRANCH_SCC1    .fn64_cnt_ok
    R4_S_MOV_B32         66, R_IMM(8)
.fn64_cnt_ok:
    R4_V_ADD_NC_U32_E32  41, 65, 5
    R4_S_SUB_CO_U32      66, 66, R_IMM(1)
    R4_S_CMP_EQ_U32      66, R_IMM(0)
    R4_S_CBRANCH_SCC1    .fn64_tail

.fn64_inner:
    M5W2_CONSUME_HI64_PF 9,  0
    M5W2_CONSUME_HI64_PF 10, 32
    M5W2_CONSUME_HI64_PF 11, 64
    M5W2_CONSUME_HI64_PF 12, 96
    M5W2_CONSUME_HI64_PF 9,  128
    M5W2_CONSUME_HI64_PF 10, 160
    M5W2_CONSUME_HI64_PF 11, 192
    M5W2_CONSUME_HI64_PF 12, 224
    R4_V_ADD_NC_U32_E32  41, 28, 41
    R4_S_SUB_CO_U32      66, 66, R_IMM(1)
    R4_S_CMP_EQ_U32      66, R_IMM(0)
    R4_S_CBRANCH_SCC0    .fn64_inner

.fn64_tail:
    M5W2_CONSUME_HI64_PF   9,  0
    M5W2_CONSUME_HI64_PF   10, 32
    M5W2_CONSUME_HI64_PF   11, 64
    M5W2_CONSUME_HI64_PF   12, 96
    M5W2_CONSUME_HI64_TAIL 9,  128, 3
    M5W2_CONSUME_HI64_TAIL 10, 160, 2
    M5W2_CONSUME_HI64_TAIL 11, 192, 1
    M5W2_CONSUME_HI64_TAIL 12, 224, 0

    R4_S_MOV_B32_LIT     66, 2048
    R4_S_XOR_B32         65, 65, 66
    R4_S_ADD_CO_U32      26, 26, R_IMM(8)
    R4_S_CMP_LT_U32      26, 17
    R4_S_CBRANCH_SCC1    .fast_n64_kb
    R4_S_BARRIER

.epilogue_single:
    STQ_K_RED4_2         8, 23
    R4_V_AND_B32_E32     28, R_IMM(3), 1
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 28
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .lds_skip
    R4_V_LSHRREV_B32_E32 29, R_IMM(2), 1
    R4_S_LSHL_B32        21, 16, R_IMM(4)
    R4_V_ADD_NC_U32_E32  29, 21, 29
    R4_V_LSHLREV_B32_E32 29, R_IMM(2), 29
    R4_S_LSHL_B32        66, 62, R_IMM(9)
    R4_V_ADD_NC_U32_E32  29, 66, 29
    R4_DS_STORE_B32      29, 8,  0
    R4_DS_STORE_B32      29, 23, 32
    R4_S_BRANCH          .lds_skip

    ; ========================================================================
    ; Expert Epilogue: K_RED4 -> LDS -> FWHT128 -> w2_svh * HAD_SCALE_4096 * topk_w -> acc
    ; ========================================================================
.epilogue_multi:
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

    ; Load topk_w[wave, slot_wave] and w2_svh (saved in s[58:59]) + nb * 256
    R4_S_LOAD_B64        10, 0, 16                  ; topk_w
    R4_S_WAIT_KMCNT      0

    R4_S_MUL_I32         21, 16, 47
    R4_S_ADD_CO_U32      21, 21, 31
    R4_S_LSHL_B32        21, 21, R_IMM(2)
    R4_S_ADD_CO_U32      10, 10, 21
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_LOAD_B32        21, 10, 0                  ; s21 = topk_w[wave, slot_wave]

    R4_S_LSHL_B32        25, 15, R_IMM(8)
    R4_S_ADD_CO_U32      4,  58, 25
    R4_S_ADD_CO_CI_U32   5,  59, R_IMM(0)
    R4_GLOBAL_LOAD_B64   28, 6,  4, 0
    R4_S_WAIT_KMCNT      0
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

    ; ========================================================================
    ; Final Store: wave < n_tok -> out_f32[(split_id * n_tok + wave) * L * 4 + nb * 512]
    ; ========================================================================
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
