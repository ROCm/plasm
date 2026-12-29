; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; serving/stq/k_stq_pair1_m5_pf_w1_crelu2.asm - RDNA4 (gfx1201) Wide-M FP16
; WMMA Prefill STQ PAIR1 Mistral 5 MoE w1 + Fused clamped_relu2
;
; Consumes CSR + BM=32 tile descriptors from k_m5_pf_router_sort.asm:
;   - Each WG handles 1 active tile (le, off, cnt in 1..32) x 128 N-cols (nb)
;   - Supports mixed rates n in [24..64], ragged padded_H <= H_max, pack and
;     pair_major tile orders, w16 / w18 / w16_18 windows, and direct/slot_ptrs
;   - Dynamically skips 2nd M-tile WMMA when cnt <= 16
;   - Translates to gfx1151 via translate_pf_wmma.py
;
; Kernarg (112B):
;   +0x00: u64 exp_mid_f32      (f32[P, H_max], contiguous CSR output)
;   +0x08: u64 x_f32            (f32[M, L], unrotated)
;   +0x10: u64 exp_desc         (M5ExpDesc[n_exp], 64B/expert)
;   +0x18: u64 slot_ptrs        (u64[n_exp] or 0 to use desc[e].w1_trellis_va)
;   +0x20: u64 sorted_tok       (u32[P], token index in 0..M-1)
;   +0x28: u64 tile_exp         (u32[max_tiles], local expert le)
;   +0x30: u64 tile_off         (u32[max_tiles], CSR start offset)
;   +0x38: u64 tile_cnt         (u32[max_tiles], count 1..32)
;   +0x40: u64 meta             (u32[4]: meta[0] = n_tiles)
;   +0x48: u64 pair1_table      (21x 16B: {mult, (32-rot)&31, mask0, mask1})
;   +0x50: u32 L                (expert latent dim, multiple of 128)
;   +0x54: u32 H_max            (max expert hidden dim, multiple of 128)
;   +0x58: u32 flags            (bit 0: tile_order; bits 2:1: win_mode; bit 3: NO_CRELU2)
;   +0x5C: u32 reserved[5]
;
; Launch: block_x = 256, grid_x = (max_tiles * (H_max / 128)) * 256, lds_bytes = 12288
; VGPRs: 64 (v0..v63)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "stq_isa.inc"
%include "stq_tables.inc"

RDNA4_KERNEL_DESC 256, 112, 12288, 64, 0, 0x80
times (256 - 64) db 0

; VOP3P WMMA FP16: v_wmma_f32_16x16x16_f16 v[vdst:vdst+7], src0(4), src1(4), src2(8)
%macro M5PF_V_WMMA_F32_F16 4
    dd (0xCC404000 | ((%1) & 0xFF))
    dd (0x18000000 | (((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; Decode 4 PAIR1 pairs (v32=hi32, v33=lo32) -> scaled fp16x2 (*4096) in v24..v27.
; Scaling by 4096.0 (exact power of 2 in v13) avoids FP16 subnormals inside WMMA.
%macro M5PF_PAIR1_DECODE_4_SCALED 0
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
    R4_V_PK_MUL_F16      24, R_VSRC(24), R_VSRC(13)
    R4_V_PK_MUL_F16      25, R_VSRC(25), R_VSRC(13)
    R4_V_PK_MUL_F16      26, R_VSRC(26), R_VSRC(13)
    R4_V_PK_MUL_F16      27, R_VSRC(27), R_VSRC(13)
%endmacro

%macro M5PF_CLAMPED_RELU2_F32 8
    R4_V_MAX_NUM_F32_E32 %1, R_IMM(0), %1
    R4_V_BFE_U32         %2, R_VSRC(%1), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32  %2, %7, %2
    R4_V_ADD_NC_U32_E32  %1, R_VSRC(%1), %2
    R4_V_AND_B32_E32     %1, %8, %1
    R4_V_MUL_F32_E32     %2, %4, %1
    R4_V_EXP_F32_E32     %2, R_VSRC(%2)
    R4_V_SUB_F32_E32     %3, R_F1, %2
    R4_V_ADD_F32_E32     %2, R_F1, %2
    R4_V_RCP_F32_E32     %2, R_VSRC(%2)
    R4_V_MUL_F32_E32     %3, R_VSRC(%3), %2
    R4_V_MUL_F32_E32     %3, %5, %3
    R4_V_CMP_LT_F32_E32  %6, %1
    R4_V_CNDMASK_B32_E32 %1, R_VSRC(%1), %3
    R4_V_BFE_U32         %2, R_VSRC(%1), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32  %2, %7, %2
    R4_V_ADD_NC_U32_E32  %1, R_VSRC(%1), %2
    R4_V_AND_B32_E32     %1, %8, %1
    R4_V_MUL_F32_E32     %1, R_VSRC(%1), %1
    R4_V_BFE_U32         %2, R_VSRC(%1), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32  %2, %7, %2
    R4_V_ADD_NC_U32_E32  %1, R_VSRC(%1), %2
    R4_V_AND_B32_E32     %1, %8, %1
%endmacro

    ; --- Prologue & Active Tile Check ---
    R4_S_MOV_B32         2,  S_TTMP9                ; tgid = ti * (H_max/128) + nb
    R4_S_LOAD_B128       28, 0, 80                  ; s28=L, s29=H_max, s30=flags, s31=rsv
    R4_S_LOAD_B64        4,  0, 64                  ; meta
    R4_S_LOAD_B64        56, 0, 72                  ; pair1_table
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32         18, 28                     ; s18 = L
    R4_S_MOV_B32         19, 29                     ; s19 = H_max
    R4_S_MOV_B32         31, 30                     ; s31 = flags

    ; Decode ti (s3) = tgid / (H_max/128), nb (s15) = tgid % (H_max/128)
    R4_S_LSHR_B32        21, 19, R_IMM(7)
    R4_S_MOV_B32         3,  R_IMM(0)
    R4_S_MOV_B32         15, 2
.div_ti:
    R4_S_CMP_LT_U32      15, 21
    R4_S_CBRANCH_SCC1    .div_ti_done
    R4_S_SUB_CO_U32      15, 15, 21
    R4_S_ADD_CO_U32      3,  3,  R_IMM(1)
    R4_S_BRANCH          .div_ti
.div_ti_done:

    R4_S_LOAD_B32        21, 4,  0                  ; n_tiles = meta[0]
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_LT_U32      3,  21
    R4_S_CBRANCH_SCC0    .exit

    ; Load tile_exp[ti] (s12=le), tile_off[ti] (s13=off), tile_cnt[ti] (s14=cnt)
    R4_S_LOAD_B64        4,  0, 40                  ; tile_exp
    R4_S_LOAD_B64        6,  0, 48                  ; tile_off
    R4_S_LOAD_B64        8,  0, 56                  ; tile_cnt
    R4_S_WAIT_KMCNT      0
    R4_S_LSHL_B32        21, 3, R_IMM(2)
    R4_S_ADD_CO_U32      4,  4, 21
    R4_S_ADD_CO_CI_U32   5,  5, R_IMM(0)
    R4_S_ADD_CO_U32      6,  6, 21
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
    R4_S_ADD_CO_U32      8,  8, 21
    R4_S_ADD_CO_CI_U32   9,  9, R_IMM(0)
    R4_S_LOAD_B32        12, 4, 0                   ; s12 = le
    R4_S_LOAD_B32        13, 6, 0                   ; s13 = off
    R4_S_LOAD_B32        14, 8, 0                   ; s14 = cnt (1..32)
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    .exit

    ; Load exp_desc (+0x10), slot_ptrs (+0x18)
    R4_S_LOAD_B64        4,  0, 16                  ; exp_desc
    R4_S_LOAD_B64        54, 0, 24                  ; slot_ptrs
    R4_S_WAIT_KMCNT      0

    ; desc_ptr = exp_desc + (le << 6)
    R4_S_LSHL_B32        21, 12, R_IMM(6)
    R4_S_LSHR_B32        25, 12, R_IMM(26)
    R4_S_ADD_CO_U32      4,  4,  21
    R4_S_ADD_CO_CI_U32   5,  5,  25

    ; Load desc[le]: w1_suh (+0x00), w1_svh (+0x08), padded_H (+0x20), rate_n1 (+0x24), w1_trellis_va (+0x30)
    R4_S_LOAD_B64        8,  4, 0                   ; s[8:9]   = w1_suh_va
    R4_S_LOAD_B64        58, 4, 8                   ; s[58:59] = w1_svh_va
    R4_S_LOAD_B64        48, 4, 32                  ; s48=padded_H, s49=rate_n1
    R4_S_LOAD_B64        6,  4, 48                  ; s[6:7]   = w1_trellis_va
    R4_S_WAIT_KMCNT      0

    ; Early exit if nb * 128 >= padded_H
    R4_S_LSHL_B32        21, 15, R_IMM(7)
    R4_S_CMP_LT_U32      21, 48
    R4_S_CBRANCH_SCC0    .exit

    ; Override with slot_ptrs[le] if slot_ptrs != 0
    R4_S_OR_B32          21, 54, 55
    R4_S_CMP_EQ_U32      21, R_IMM(0)
    R4_S_CBRANCH_SCC1    .have_w1_va
    R4_S_LSHL_B32        21, 12, R_IMM(3)
    R4_S_ADD_CO_U32      54, 54, 21
    R4_S_ADD_CO_CI_U32   55, 55, R_IMM(0)
    R4_S_LOAD_B64        6,  54, 0
    R4_S_WAIT_KMCNT      0
.have_w1_va:
    R4_S_OR_B32          21, 6, 7
    R4_S_CMP_EQ_U32      21, R_IMM(0)
    R4_S_CBRANCH_SCC1    .exit

    R4_S_MOV_B32         40, 49                     ; s40 = rate_n1

    ; Look up PAIR1 row
    R4_S_SUB_CO_U32      21, 40, R_IMM(24)
    R4_S_LSHL_B32        21, 21, R_IMM(3)
    R4_S_ADD_CO_U32      4,  56, 21
    R4_S_ADD_CO_CI_U32   5,  57, R_IMM(0)
    R4_S_LOAD_B128       32, 4,  0                  ; s32=mult, s33=rshift, s34=mask0, s35=mask1
    R4_S_LOAD_B64        10, 0,  8                  ; s[10:11] = x_f32
    R4_S_LOAD_B64        50, 0,  32                 ; s[50:51] = sorted_tok
    R4_S_WAIT_KMCNT      0

    ; Pre-split mult into u16 halves
    R4_S_MOV_B32_LIT     66, 0xFFFF
    R4_S_AND_B32         67, 32, 66
    R4_S_LSHR_B32        68, 32, R_IMM(16)

    ; Compute win_mask (s36)
    R4_S_MOV_B32_LIT     36, STQ_WIN_W16_MASK
    R4_S_LSHR_B32        21, 31, R_IMM(1)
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

    ; Wave & lane geometry
    R4_V_AND_B32_E32     1,  R_IMM(31), 0           ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2,  R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 16, 2                    ; s16 = wave (0..7)
    R4_S_LSHR_B32        17, 18, R_IMM(7)           ; s17 = K_blocks = L / 128

    ; PAIR1 bit-window geometry
    R4_S_LSHR_B32        41, 40, R_IMM(1)           ; W
    R4_S_SUB_CO_U32      42, 41, R_IMM(1)           ; W - 1
    R4_S_LSHR_B32        37, 40, R_IMM(3)
    R4_S_SUB_CO_U32      37, 41, 37                 ; sh1
    R4_S_LSHR_B32        38, 40, R_IMM(2)
    R4_S_SUB_CO_U32      38, 41, 38                 ; sh3
    R4_S_MUL_I32         39, 40, R_IMM(3)
    R4_S_LSHR_B32        39, 39, R_IMM(3)
    R4_S_SUB_CO_U32      39, 41, 39                 ; sh5

    R4_V_MIN_U32_E32     2,  42, 1
    R4_V_LSHLREV_B32_E32 2,  R_IMM(2), 2            ; v2 = min(lane, W-1)*4

    R4_V_MOV_B32_E32     28, 42
    R4_V_ADD_NC_U32_E32  29, R_IMM(1), 1
    R4_V_MUL_LO_U32      29, R_VSRC(29), 41         ; end
    R4_V_SUB_NC_U32_E32  6,  R_IMM(0), 29
    R4_V_AND_B32_E32     6,  R_IMM(31), 6           ; v6 = s
    R4_V_ADD_NC_U32_E32  3,  R_NEG(1), 29
    R4_V_LSHRREV_B32_E32 3,  R_IMM(5), 3            ; last
    R4_V_ADD_NC_U32_E32  4,  R_NEG(1), 3
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 3
    R4_V_CNDMASK_B32_E32 4,  R_VSRC(4), 28          ; prev
    R4_V_ADD_NC_U32_E32  5,  R_NEG(1), 4
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 4
    R4_V_CNDMASK_B32_E32 5,  R_VSRC(5), 28          ; prev2
    R4_V_LSHLREV_B32_E32 3,  R_IMM(2), 3            ; v3 = last*4
    R4_V_LSHLREV_B32_E32 4,  R_IMM(2), 4            ; v4 = prev*4
    R4_V_LSHLREV_B32_E32 5,  R_IMM(2), 5            ; v5 = prev2*4

    ; Lane offsets
    R4_V_LSHLREV_B32_E32 7,  R_IMM(3), 1            ; v7 = lane * 8
    R4_V_LSHLREV_B32_E32 8,  R_IMM(4), 1            ; v8 = lane * 16
    R4_V_XOR_B32_E32     9,  R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 9,  R_IMM(2),  9           ; v9 = (lane ^ 16) * 4

    ; LDS_B_WR (v10) = 8192 + wave*512 + (lane>>2)*32 + (lane&3)*4
    R4_S_LSHL_B32        21, 16, R_IMM(9)
    R4_S_MOV_B32_LIT     25, 8192
    R4_S_ADD_CO_U32      21, 21, 25                 ; 8192 + wave*512
    R4_V_LSHRREV_B32_E32 28, R_IMM(2), 1
    R4_V_LSHLREV_B32_E32 28, R_IMM(5), 28
    R4_V_AND_B32_E32     29, R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 29, R_IMM(2), 29
    R4_V_ADD_NC_U32_E32  10, R_VSRC(28), 29
    R4_V_ADD_NC_U32_E32  10, 21, 10                 ; v10 = LDS_B_WR

    ; LDS_B_RD (v11) = 8192 + wave*512 + (lane&15)*32 + (lane>>4)*16
    R4_V_AND_B32_E32     28, R_IMM(15), 1
    R4_V_LSHLREV_B32_E32 28, R_IMM(5), 28
    R4_V_LSHRREV_B32_E32 29, R_IMM(4), 1
    R4_V_LSHLREV_B32_E32 29, R_IMM(4), 29
    R4_V_ADD_NC_U32_E32  11, R_VSRC(28), 29
    R4_V_ADD_NC_U32_E32  11, 21, 11                 ; v11 = LDS_B_RD

    ; LDS_A_RD0 (v12) = (lane&15)*256 + (lane>>4)*16
    R4_V_AND_B32_E32     28, R_IMM(15), 1
    R4_V_LSHLREV_B32_E32 28, R_IMM(8), 28
    R4_V_ADD_NC_U32_E32  12, R_VSRC(28), 29         ; v12 = LDS_A_RD0

    R4_V_MOV_B32_LIT     13, STQ_SCALE_PK_F16       ; v13 = (4096.0f16, 4096.0f16)
    R4_S_MOV_B32_LIT     23, STQ_HAD_SCALE_F32

    ; Compute T_ptr(tk=0, tn=nb*8+wave) and k_stride_bytes (s22)
    R4_S_LSHL_B32        21, 15, R_IMM(3)
    R4_S_ADD_CO_U32      21, 21, 16                 ; tn = nb*8 + wave
    R4_S_LSHL_B32        42, 40, R_IMM(1)           ; tile_bytes = n * 2
    R4_S_AND_B32         25, 31, R_IMM(1)           ; tile_order
    R4_S_CMP_EQ_U32      25, R_IMM(0)
    R4_S_CBRANCH_SCC0    .pm_stride

    R4_S_LSHR_B32        22, 48, R_IMM(4)           ; OT = padded_H / 16
    R4_S_MUL_I32         22, 22, 42
    R4_S_MUL_I32         25, 21, 42
    R4_S_MUL_HI_U32      43, 21, 42
    R4_S_BRANCH          .add_t_off

.pm_stride:
    R4_S_LSHL_B32        22, 42, R_IMM(1)           ; 2 * tile_bytes
    R4_S_LSHR_B32        25, 21, R_IMM(1)
    R4_S_LSHR_B32        43, 18, R_IMM(3)           ; IT * 2 = L >> 3
    R4_S_MUL_I32         25, 25, 43
    R4_S_AND_B32         43, 21, R_IMM(1)
    R4_S_OR_B32          25, 25, 43
    R4_S_MUL_HI_U32      43, 25, 42
    R4_S_MUL_I32         25, 25, 42

.add_t_off:
    R4_S_ADD_CO_U32      6,  6,  25
    R4_S_ADD_CO_CI_U32   7,  7,  43

    ; Zero WMMA accumulators v48..v63 (acc0: v48..v55, acc1: v56..v63)
%assign _r 48
%rep 16
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    R4_S_MOV_B32         26, R_IMM(0)               ; s26 = kb = 0 .. L/128 - 1

    ; ========================================================================
    ; K-Block Loop (kb = 0 .. L/128 - 1)
    ; ========================================================================
.kb_loop:
    ; Load suh[kb*128..+127] (4 fp16/lane -> 4 f32 in v16..v19)
    R4_S_LSHL_B32        21, 26, R_IMM(8)           ; kb * 256
    R4_S_ADD_CO_U32      4,  8,  21
    R4_S_ADD_CO_CI_U32   5,  9,  R_IMM(0)
    R4_GLOBAL_LOAD_B64   16, 7,  4, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHRREV_B32_E32 18, R_IMM(16), 16
    R4_V_LSHRREV_B32_E32 19, R_IMM(16), 17
    R4_V_CVT_F32_F16_E32 16, R_VSRC(16)
    R4_V_CVT_F32_F16_E32 18, R_VSRC(18)
    R4_V_CVT_F32_F16_E32 17, R_VSRC(17)
    R4_V_CVT_F32_F16_E32 19, R_VSRC(19)

    ; Cooperatively load & rotate rows r = wave, wave+8, wave+16, wave+24 (< cnt)
    R4_S_MOV_B32         27, 16                     ; s27 = r
.rot_row_lp:
    R4_S_CMP_LT_U32      27, 14                     ; r < cnt?
    R4_S_CBRANCH_SCC0    .rot_done

    ; tok = sorted_tok[off + r]
    R4_S_ADD_CO_U32      21, 13, 27
    R4_S_LSHL_B32        21, 21, R_IMM(2)
    R4_S_ADD_CO_U32      4,  50, 21
    R4_S_ADD_CO_CI_U32   5,  51, R_IMM(0)
    R4_S_LOAD_B32        25, 4,  0                  ; s25 = tok
    R4_S_WAIT_KMCNT      0

    ; x_ptr = x_f32 + (tok * L + kb * 128) * 4
    R4_S_MUL_I32         21, 25, 18                 ; tok * L
    R4_S_LSHL_B32        25, 26, R_IMM(7)           ; kb * 128
    R4_S_ADD_CO_U32      21, 21, 25
    R4_S_LSHL_B32        25, 21, R_IMM(2)
    R4_S_LSHR_B32        43, 21, R_IMM(30)
    R4_S_ADD_CO_U32      4,  10, 25
    R4_S_ADD_CO_CI_U32   5,  11, 43
    R4_GLOBAL_LOAD_B128  24, 8,  4, 0
    R4_S_WAIT_LOADCNT    0

    R4_V_MUL_F32_E32     24, R_VSRC(16), 24
    R4_V_MUL_F32_E32     25, R_VSRC(18), 25
    R4_V_MUL_F32_E32     26, R_VSRC(17), 26
    R4_V_MUL_F32_E32     27, R_VSRC(19), 27
    STQ_FWHT128_V24_27_REG 9
    R4_V_MUL_F32_E32     24, 23, 24
    R4_V_MUL_F32_E32     25, 23, 25
    R4_V_MUL_F32_E32     26, 23, 26
    R4_V_MUL_F32_E32     27, 23, 27
    R4_V_CVT_PK_RTZ_F16_F32_E32 28, R_VSRC(24), 25
    R4_V_CVT_PK_RTZ_F16_F32_E32 29, R_VSRC(26), 27

    ; Store to LDS_X_F16[r * 256 + lane * 8]
    R4_S_LSHL_B32        21, 27, R_IMM(8)
    R4_V_ADD_NC_U32_E32  30, 21, 7
    R4_DS_STORE_B64      30, 28, 0

    R4_S_ADD_CO_U32      27, 27, R_IMM(8)
    R4_S_BRANCH          .rot_row_lp
.rot_done:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; --- 8 WMMA K-subtiles (tk_sub = 0..7) ---
    R4_S_MOV_B32         27, R_IMM(0)               ; tk_sub = 0..7
    R4_V_MOV_B32_E32     15, R_VSRC(12)             ; v15 = LDS_A_RD0 + tk_sub*32

.tk_loop:
    R4_GLOBAL_LOAD_B32   14, 2,  6, 0
    R4_S_ADD_CO_U32      6,  6,  22
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)

    ; Load WMMA A for M-tile 0 (rows 0..15) while tile weight loads
    R4_DS_LOAD_B128      40, 15, 0
    R4_S_WAIT_LOADCNT    0

    R4_DS_BPERMUTE_B32   32, 3,  14
    R4_DS_BPERMUTE_B32   33, 4,  14
    R4_DS_BPERMUTE_B32   34, 5,  14
    R4_S_WAIT_DSCNT      0

    R4_V_ALIGNBIT_B32    28, R_VSRC(33), R_VSRC(32), R_VSRC(6)
    R4_V_ALIGNBIT_B32    32, R_VSRC(34), R_VSRC(33), R_VSRC(6)
    R4_V_MOV_B32_E32     33, R_VSRC(28)
    M5PF_PAIR1_DECODE_4_SCALED

    ; Transpose 16x16 FP16 tile into WMMA B (v44..v47) via wave-private 512B LDS
    R4_DS_STORE_B32      10, 24, 0
    R4_DS_STORE_B32      10, 25, 16
    R4_DS_STORE_B32      10, 26, 256
    R4_DS_STORE_B32      10, 27, 272
    R4_S_WAIT_DSCNT      0
    R4_DS_LOAD_B128      44, 11, 0
    R4_S_WAIT_DSCNT      0

    ; M-tile 0 WMMA: acc0 (v48..v55) += A0 (v40..v43) * B (v44..v47)^T
    M5PF_V_WMMA_F32_F16  48, R_VSRC(40), R_VSRC(44), R_VSRC(48)

    ; M-tile 1 WMMA if cnt > 16
    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .skip_m1
    R4_DS_LOAD_B128      40, 15, 4096
    R4_S_WAIT_DSCNT      0
    M5PF_V_WMMA_F32_F16  56, R_VSRC(40), R_VSRC(44), R_VSRC(56)
.skip_m1:

    R4_V_ADD_NC_U32_E32  15, R_IMM(32), 15
    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_LT_U32      27, R_IMM(8)
    R4_S_CBRANCH_SCC1    .tk_loop

    R4_S_BARRIER
    R4_S_ADD_CO_U32      26, 26, R_IMM(1)
    R4_S_CMP_LT_U32      26, 17
    R4_S_CBRANCH_SCC1    .kb_loop

    ; ========================================================================
    ; Output pass: transpose M-tiles via LDS, apply FWHT128, svh, activation
    ; ========================================================================
    ; Load w1_svh[nb*128..+127] -> v16..v19 (pre-multiplied by HAD_SCALE)
    R4_S_LSHL_B32        21, 15, R_IMM(8)
    R4_S_ADD_CO_U32      4,  58, 21
    R4_S_ADD_CO_CI_U32   5,  59, R_IMM(0)
    R4_GLOBAL_LOAD_B64   16, 7,  4, 0
    R4_S_LOAD_B64        4,  0,  0                  ; s[4:5] = exp_mid_f32
    R4_S_WAIT_KMCNT      0
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHRREV_B32_E32 18, R_IMM(16), 16
    R4_V_LSHRREV_B32_E32 19, R_IMM(16), 17
    R4_V_CVT_F32_F16_E32 16, R_VSRC(16)
    R4_V_CVT_F32_F16_E32 18, R_VSRC(18)
    R4_V_CVT_F32_F16_E32 17, R_VSRC(17)
    R4_V_CVT_F32_F16_E32 19, R_VSRC(19)
    R4_V_MUL_F32_E32     16, 23, 16
    R4_V_MUL_F32_E32     18, 23, 18
    R4_V_MUL_F32_E32     17, 23, 17
    R4_V_MUL_F32_E32     19, 23, 19

    ; Precompute LDS scatter base v14 = ((lane>>4)*8)*512 + (wave*16 + (lane&15))*4
    R4_V_LSHRREV_B32_E32 28, R_IMM(4), 1
    R4_V_LSHLREV_B32_E32 28, R_IMM(12), 28          ; (lane>>4) * 4096
    R4_S_LSHL_B32        21, 16, R_IMM(6)           ; wave * 64
    R4_V_AND_B32_E32     29, R_IMM(15), 1
    R4_V_LSHLREV_B32_E32 29, R_IMM(2), 29           ; (lane&15) * 4
    R4_V_ADD_NC_U32_E32  14, R_VSRC(28), 29
    R4_V_ADD_NC_U32_E32  14, 21, 14

    ; crelu2 constants in s32..s36
    R4_S_MOV_B32_LIT     32, 0xBE38AA3B
    R4_S_MOV_B32_LIT     33, 0x41800000
    R4_S_MOV_B32_LIT     34, 0x3D800000
    R4_S_MOV_B32_LIT     35, 0x00007FFF
    R4_S_MOV_B32_LIT     36, 0xFFFF0000

    R4_S_MOV_B32         26, R_IMM(0)               ; s26 = r_base (0 or 16)
.ep_tile:
    ; Scatter acc0 (r_base==0) or acc1 (r_base==16) to LDS_OUT[0..8191]
    R4_S_CMP_EQ_U32      26, R_IMM(0)
    R4_S_CBRANCH_SCC0    .ep_sc_m1
%assign _k 0
%rep 8
    R4_DS_STORE_B32      14, (48 + _k), (_k * 512)
%assign _k (_k + 1)
%endrep
    R4_S_BRANCH          .ep_sc_done
.ep_sc_m1:
%assign _k 0
%rep 8
    R4_DS_STORE_B32      14, (56 + _k), (_k * 512)
%assign _k (_k + 1)
%endrep
.ep_sc_done:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Each wave processes r_loc = wave and r_loc = wave + 8
    R4_S_MOV_B32         27, 16                     ; r_loc
.ep_row_lp:
    R4_S_ADD_CO_U32      21, 26, 27                 ; r_tot = r_base + r_loc
    R4_S_CMP_LT_U32      21, 14                     ; r_tot < cnt?
    R4_S_CBRANCH_SCC0    .ep_row_done

    R4_S_LSHL_B32        25, 27, R_IMM(9)           ; r_loc * 512
    R4_V_ADD_NC_U32_E32  30, 25, 8                  ; r_loc*512 + lane*16
    R4_DS_LOAD_B128      24, 30, 0
    R4_S_WAIT_DSCNT      0

    STQ_FWHT128_V24_27_REG 9
    R4_V_MUL_F32_E32     24, R_VSRC(16), 24
    R4_V_MUL_F32_E32     25, R_VSRC(18), 25
    R4_V_MUL_F32_E32     26, R_VSRC(17), 26
    R4_V_MUL_F32_E32     27, R_VSRC(19), 27

    R4_S_BITCMP1_B32     31, R_IMM(3)
    R4_S_CBRANCH_SCC1    .ep_no_cr
    M5PF_CLAMPED_RELU2_F32 24, 28, 29, 32, 33, 34, 35, 36
    M5PF_CLAMPED_RELU2_F32 25, 28, 29, 32, 33, 34, 35, 36
    M5PF_CLAMPED_RELU2_F32 26, 28, 29, 32, 33, 34, 35, 36
    M5PF_CLAMPED_RELU2_F32 27, 28, 29, 32, 33, 34, 35, 36
.ep_no_cr:

    ; dst = exp_mid_f32 + ((off + r_tot) * H_max + nb * 128) * 4
    R4_S_ADD_CO_U32      25, 13, 21                 ; off + r_tot
    R4_S_LSHL_B32        42, 19, R_IMM(2)           ; H_max * 4
    R4_S_MUL_HI_U32      43, 25, 42
    R4_S_MUL_I32         25, 25, 42
    R4_S_LSHL_B32        42, 15, R_IMM(9)           ; nb * 512
    R4_S_ADD_CO_U32      25, 25, 42
    R4_S_ADD_CO_CI_U32   43, 43, R_IMM(0)
    R4_S_ADD_CO_U32      6,  4,  25
    R4_S_ADD_CO_CI_U32   7,  5,  43
    R4_GLOBAL_STORE_B128 8,  24, 6, 0

    R4_S_ADD_CO_U32      27, 27, R_IMM(8)
    R4_S_CMP_LT_U32      27, R_IMM(16)
    R4_S_CBRANCH_SCC1    .ep_row_lp
.ep_row_done:

    R4_S_CMP_EQ_U32      26, R_IMM(0)
    R4_S_CBRANCH_SCC0    .exit
    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .exit
    R4_S_BARRIER
    R4_S_MOV_B32         26, R_IMM(16)
    R4_S_BRANCH          .ep_tile

.exit:
    R4_S_ENDPGM
