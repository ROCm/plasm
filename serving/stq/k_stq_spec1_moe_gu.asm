; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; serving/stq/k_stq_spec1_moe_gu.asm - RDNA4 (gfx1201) Single-Read Deduplicated
; STQ SPEC1 MoE Gate+Up+SwiGLU (B = 1..8, mixed even rates n in [16..128],
; per-unique-expert pointers for resident / Pool A VRAM / Pool B GTT streaming,
; pack and pair_major tile orders, w15 / w16 windows)
;
; Kernarg (128B; mirrors k_stq_pair1_moe_gu.asm):
;   +0x00: u64 out_f32          (f32[B, topk, N])
;   +0x08: u64 x_f32            (f32[B, K], unrotated, stride K*4)
;   +0x10: u64 gate_ptrs        (u64[num_uniq], GPU VA of gate trellis; 0 = skip)
;   +0x18: u64 up_ptrs          (u64[num_uniq], GPU VA of up trellis)
;   +0x20: u64 gate_suh_ptrs    (u64[num_uniq], GPU VA of gate suh fp16[K])
;   +0x28: u64 gate_svh_ptrs    (u64[num_uniq], GPU VA of gate svh fp16[N])
;   +0x30: u64 up_suh_ptrs      (u64[num_uniq], GPU VA of up suh fp16[K])
;   +0x38: u64 up_svh_ptrs      (u64[num_uniq], GPU VA of up svh fp16[N])
;   +0x40: u64 gate_n           (u32[num_uniq], even rate n in [16..128])
;   +0x48: u64 up_n             (u32[num_uniq], even rate n in [16..128])
;   +0x50: u64 uniq_mask        (u32[num_uniq], 8-bit active token mask; 0 = skip)
;   +0x58: u64 uniq_slots       (u32[num_uniq], 8x 4-bit nibbles, slot 0..topk-1)
;   +0x60: u64 spec1_table      (57x 8B: {mult, mask} for n = 16, 18, ..., 128)
;   +0x68: u32 K                (hidden dim, multiple of 128)
;   +0x6C: u32 N                (intermediate dim, multiple of 128)
;   +0x70: u32 topk             (slots per token, e.g. 10)
;   +0x74: u32 flags            (bit 0: tile_order 0=pack,1=pair_major;
;                                bit 1: win_mode 0=w15 (0x7FFF), 1=w16 (0xFFFF))
;   +0x78: f32 swiglu_limit     (0.0f = unclamped; >0 clamps gate<=L, up in [-L,L])
;   +0x7C: u32 reserved
;
; Launch: block_x = 256, grid_x = (num_uniq_max * (N / 128)) * 256, lds_bytes = 4096
; VGPRs: 64 (v0..v63)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "stq_isa.inc"
%include "stq_tables.inc"

RDNA4_KERNEL_DESC 256, 128, 4096, 64, 0, 0x80
times (256 - 64) db 0

; Gather word at index v_idx (0..W-1) from v_wA (0..31) and v_wB (32..W-1).
; Clobbers v47..v49.
%macro SPEC1_GATHER_W64 4           ; v_dst, v_idx, v_wA, v_wB
    R4_V_AND_B32_E32     47, R_IMM(31), %2
    R4_V_LSHLREV_B32_E32 47, R_IMM(2),  47
    R4_DS_BPERMUTE_B32   48, 47, %3
    R4_DS_BPERMUTE_B32   49, 47, %4
    R4_S_WAIT_DSCNT      0
    R4_V_CMP_LE_U32_E32  R_IMM(32), %2
    R4_V_CNDMASK_B32_E32 %1, R_VSRC(48), 49
%endmacro

; Extract codeword at uniform shift s_sh (0..56) from 96-bit window (v56=d2, v55=d1, v54=d0).
; Clobbers s72.
%macro SPEC1_EXTRACT_CW96 2         ; v_dst, s_sh
    R4_S_CMP_LT_U32      %2, R_IMM(32)
    R4_S_CBRANCH_SCC0    %%hi
    R4_V_ALIGNBIT_B32    %1, R_VSRC(55), R_VSRC(54), %2
    R4_S_BRANCH          %%done
%%hi:
    R4_S_SUB_CO_U32      72, %2, R_IMM(32)
    R4_V_ALIGNBIT_B32    %1, R_VSRC(56), R_VSRC(55), 72
%%done:
%endmacro

; Decode 4 SPEC1 codewords (v28..v31) -> 2 unscaled fp16x2 in (%1, %2)
; using full-rate u24 multiply (s62=mult_lo16, s63=mult_hi16), s33=mask, s34=win_mask.
; Clobbers v28..v35.
%macro SPEC1_DEC_4_U24 2            ; v_dst0, v_dst1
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

; Decode 8 SPEC1 weights from 64-bit window (v55=d1, v54=d0) for W <= 32 (all sh_j < 32).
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

; Decode 8 SPEC1 weights from 96-bit window (v56=d2, v55=d1, v54=d0) for W > 32.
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
    R4_S_CBRANCH_SCC0    .dap_gu_%1_%[_t]
    R4_DS_LOAD_B32       30, 41, (_t * 256 + 0)
    R4_DS_LOAD_B32       31, 41, (_t * 256 + 16)
    R4_S_WAIT_DSCNT      0
%if (_t & 1) == 0
    DOT_TILE_1TOK_DUAL     (8 + _t), (16 + (_t ^ 1)), 30, 31
%else
    DOT_TILE_1TOK_DUAL_REV (16 + (_t ^ 1)), (8 + _t), 30, 31
%endif
.dap_gu_%1_%[_t]:
%assign _t (_t + 1)
%endrep
%endmacro

    ; --- Load geometry & tables from kernarg ---
    R4_S_MOV_B32         2,  S_TTMP9
    R4_S_LOAD_B128       28, 0, 104                 ; s28=K, s29=N, s30=topk, s31=flags
    R4_S_LOAD_B128       4,  0, 80                  ; s[4:5]=uniq_mask, s[6:7]=uniq_slots
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32         18, 28                     ; s18 = K
    R4_S_MOV_B32         19, 29                     ; s19 = N

    R4_S_LSHR_B32        21, 19, R_IMM(7)           ; s21 = N >> 7
    R4_S_MOV_B32         3,  R_IMM(0)               ; s3 = u
    R4_S_MOV_B32         15, 2                      ; s15 = nb
.div_u:
    R4_S_CMP_LT_U32      15, 21
    R4_S_CBRANCH_SCC1    .div_u_done
    R4_S_SUB_CO_U32      15, 15, 21
    R4_S_ADD_CO_U32      3,  3,  R_IMM(1)
    R4_S_BRANCH          .div_u
.div_u_done:

    R4_S_LSHL_B32        21, 3,  R_IMM(2)
    R4_S_ADD_CO_U32      4,  4,  21
    R4_S_ADD_CO_CI_U32   5,  5,  R_IMM(0)
    R4_S_ADD_CO_U32      6,  6,  21
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_S_LOAD_B32        13, 4,  0                  ; s13 = mask
    R4_S_LOAD_B32        14, 6,  0                  ; s14 = slots
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_EQ_U32      13, R_IMM(0)
    R4_S_CBRANCH_SCC1    .exit

    R4_V_AND_B32_E32     1,  R_IMM(31), 0
    R4_V_LSHRREV_B32_E32 2,  R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 16, 2
    R4_S_LSHR_B32        17, 18, R_IMM(7)           ; s17 = K / 128

    R4_V_AND_B32_E32     5,  R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 5,  R_IMM(2), 5            ; v5 = (lane & 3) * 4
    R4_V_LSHLREV_B32_E32 6,  R_IMM(3), 1            ; v6 = lane * 8
    R4_S_LSHL_B32        21, 16, R_IMM(8)
    R4_V_ADD_NC_U32_E32  7,  21, 6                  ; v7 = wave*256 + lane*8
    R4_V_LSHLREV_B32_E32 40, R_IMM(4), 1            ; v40 = lane * 16
    R4_V_XOR_B32_E32     42, R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 42, R_IMM(2),  42          ; v42 = (lane ^ 16) * 4

    R4_S_MOV_B32_LIT     23, STQ_HAD_SCALE_F32
    R4_S_MOV_B32_LIT     24, STQ_HAD_SCALE_4096_F32
    R4_S_MOV_B32_LIT     28, 256
    R4_S_MOV_B32_LIT     29, 512

    ; win_mask (s34) from flags[1]: 0=w15 (0x7FFF), 1=w16 (0xFFFF)
    R4_S_MOV_B32_LIT     34, STQ_WIN_W15_MASK
    R4_S_BITCMP1_B32     31, R_IMM(1)
    R4_S_CBRANCH_SCC0    .win_ok
    R4_S_MOV_B32_LIT     34, STQ_WIN_W16_MASK
.win_ok:

    R4_S_MOV_B32         20, R_IMM(0)               ; pass = 0 (gate), 1 (up)

.pass_start:
    R4_S_CMP_EQ_U32      20, R_IMM(0)
    R4_S_CBRANCH_SCC0    .load_up_tables
    R4_S_LOAD_B64        4,  0, 16                  ; gate_ptrs
    R4_S_LOAD_B64        8,  0, 32                  ; gate_suh_ptrs
    R4_S_LOAD_B64        42, 0, 64                  ; gate_n
    R4_S_LOAD_B64        10, 0, 8                   ; x_f32
    R4_S_BRANCH          .deref_ptrs
.load_up_tables:
    R4_S_LOAD_B64        4,  0, 24                  ; up_ptrs
    R4_S_LOAD_B64        8,  0, 48                  ; up_suh_ptrs
    R4_S_LOAD_B64        42, 0, 72                  ; up_n
    R4_S_LOAD_B64        10, 0, 8                   ; x_f32

.deref_ptrs:
    R4_S_WAIT_KMCNT      0
    R4_S_LSHL_B32        21, 3, R_IMM(3)
    R4_S_ADD_CO_U32      4,  4, 21
    R4_S_ADD_CO_CI_U32   5,  5, R_IMM(0)
    R4_S_ADD_CO_U32      8,  8, 21
    R4_S_ADD_CO_CI_U32   9,  9, R_IMM(0)
    R4_S_LSHL_B32        21, 3, R_IMM(2)
    R4_S_ADD_CO_U32      42, 42, 21
    R4_S_ADD_CO_CI_U32   43, 43, R_IMM(0)

    R4_S_LOAD_B64        6,  4,  0                  ; trellis_va[u]
    R4_S_LOAD_B64        54, 8,  0                  ; suh_va[u]
    R4_S_LOAD_B32        35, 42, 0                  ; s35 = n (16..128)
    R4_S_LOAD_B64        56, 0,  96                 ; spec1_table
    R4_S_WAIT_KMCNT      0
    R4_S_MOV_B32         8,  54
    R4_S_MOV_B32         9,  55

    R4_S_OR_B32          21, 6, 7
    R4_S_CMP_EQ_U32      21, R_IMM(0)
    R4_S_CBRANCH_SCC1    .exit

    ; Lookup spec1_table[(n - 16) >> 1] = {mult, mask} (8B/entry -> (n - 16) << 2)
    R4_S_SUB_CO_U32      21, 35, R_IMM(16)
    R4_S_LSHL_B32        21, 21, R_IMM(2)
    R4_S_ADD_CO_U32      4,  56, 21
    R4_S_ADD_CO_CI_U32   5,  57, R_IMM(0)
    R4_S_LOAD_B64        32, 4,  0                  ; s32 = mult, s33 = mask
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32_LIT     21, 0xFFFF
    R4_S_AND_B32         62, 32, 21                 ; s62 = mult_lo16
    R4_S_LSHR_B32        63, 32, R_IMM(16)          ; s63 = mult_hi16

    ; W = n >> 1, Wm1 = W - 1, sh0..sh6 in s64..s70
    R4_S_LSHR_B32        36, 35, R_IMM(1)           ; s36 = W
    R4_S_SUB_CO_U32      37, 36, R_IMM(1)           ; s37 = W - 1

    R4_S_LSHR_B32        64, 35, R_IMM(4)
    R4_S_SUB_CO_U32      64, 36, 64                 ; sh0
    R4_S_LSHR_B32        65, 35, R_IMM(3)
    R4_S_SUB_CO_U32      65, 36, 65                 ; sh1
    R4_S_MUL_I32         66, 35, R_IMM(3)
    R4_S_LSHR_B32        66, 66, R_IMM(4)
    R4_S_SUB_CO_U32      66, 36, 66                 ; sh2
    R4_S_LSHR_B32        67, 35, R_IMM(2)
    R4_S_SUB_CO_U32      67, 36, 67                 ; sh3
    R4_S_MUL_I32         68, 35, R_IMM(5)
    R4_S_LSHR_B32        68, 68, R_IMM(4)
    R4_S_SUB_CO_U32      68, 36, 68                 ; sh4
    R4_S_MUL_I32         69, 35, R_IMM(3)
    R4_S_LSHR_B32        69, 69, R_IMM(3)
    R4_S_SUB_CO_U32      69, 36, 69                 ; sh5
    R4_S_MUL_I32         70, 35, R_IMM(7)
    R4_S_LSHR_B32        70, 70, R_IMM(4)
    R4_S_SUB_CO_U32      70, 36, 70                 ; sh6

    ; Load offsets v2 = min(lane, W-1)*4, v3 = min(lane+32, W-1)*4
    R4_V_MIN_U32_E32     2,  37, 1
    R4_V_LSHLREV_B32_E32 2,  R_IMM(2), 2
    R4_V_ADD_NC_U32_E32  3,  R_IMM(32), 1
    R4_V_MIN_U32_E32     3,  37, 3
    R4_V_LSHLREV_B32_E32 3,  R_IMM(2), 3

    ; Bit-window indices: v4=last, v50=prev1, v51=prev2, v52=prev3, v53=s
    R4_V_MOV_B32_E32     28, 37
    R4_V_ADD_NC_U32_E32  29, R_IMM(1), 1
    R4_V_MUL_LO_U32      29, R_VSRC(29), 36         ; end = (lane+1)*W
    R4_V_SUB_NC_U32_E32  53, R_IMM(0), 29
    R4_V_AND_B32_E32     53, R_IMM(31), 53          ; v53 = s
    R4_V_ADD_NC_U32_E32  4,  R_NEG(1), 29
    R4_V_LSHRREV_B32_E32 4,  R_IMM(5), 4            ; last
    R4_V_ADD_NC_U32_E32  50, R_NEG(1), 4
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 4
    R4_V_CNDMASK_B32_E32 50, R_VSRC(50), 28         ; prev1
    R4_V_ADD_NC_U32_E32  51, R_NEG(1), 50
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 50
    R4_V_CNDMASK_B32_E32 51, R_VSRC(51), 28         ; prev2
    R4_V_ADD_NC_U32_E32  52, R_NEG(1), 51
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 51
    R4_V_CNDMASK_B32_E32 52, R_VSRC(52), 28         ; prev3

    ; Pre-multiply by 4 for W <= 32
    R4_S_CMP_LT_U32      R_IMM(32), 36
    R4_S_CBRANCH_SCC1    .keep_raw_idx
    R4_V_LSHLREV_B32_E32 4,  R_IMM(2), 4
    R4_V_LSHLREV_B32_E32 50, R_IMM(2), 50
    R4_V_LSHLREV_B32_E32 51, R_IMM(2), 51
.keep_raw_idx:

    ; Compute T_ptr(kt=0, tn=nb*8+wave) and k_stride_bytes (s22)
    R4_S_LSHL_B32        21, 15, R_IMM(3)
    R4_S_ADD_CO_U32      21, 21, 16
    R4_S_LSHL_B32        42, 35, R_IMM(1)           ; tile_bytes = n * 2
    R4_S_AND_B32         25, 31, R_IMM(1)           ; tile_order
    R4_S_CMP_EQ_U32      25, R_IMM(0)
    R4_S_CBRANCH_SCC0    .pm_stride

    R4_S_LSHR_B32        22, 19, R_IMM(4)
    R4_S_MUL_I32         22, 22, 42
    R4_S_MUL_I32         25, 21, 42
    R4_S_MUL_HI_U32      43, 21, 42
    R4_S_BRANCH          .add_t_off

.pm_stride:
    R4_S_LSHL_B32        22, 42, R_IMM(1)
    R4_S_LSHR_B32        25, 21, R_IMM(1)
    R4_S_LSHR_B32        43, 18, R_IMM(3)
    R4_S_MUL_I32         25, 25, 43
    R4_S_AND_B32         43, 21, R_IMM(1)
    R4_S_OR_B32          25, 25, 43
    R4_S_MUL_HI_U32      43, 25, 42
    R4_S_MUL_I32         25, 25, 42

.add_t_off:
    R4_S_ADD_CO_U32      6,  6,  25
    R4_S_ADD_CO_CI_U32   7,  7,  43

    ; Advance x_f32 by wave * K * 4
    R4_S_LSHL_B32        21, 18, R_IMM(2)
    R4_S_MUL_I32         21, 16, 21
    R4_S_ADD_CO_U32      10, 10, 21
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

    ; Zero accumulators v8..v23
%assign _r 8
%rep 16
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    R4_S_MOV_B32         26, R_IMM(0)               ; kb = 0 .. K_blocks - 1
    R4_S_MOV_B32         71, R_IMM(0)               ; lds_ping = 0 / 2048

    ; ========================================================================
    ; Outer K-block loop (handles B=1..8 and ALL even SPEC1 rates n in [16..128])
    ; ========================================================================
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

    R4_V_ADD_NC_U32_E32  41, 71, 5                  ; v41 = lds_ping + (lane&3)*4
    R4_S_MOV_B32         27, R_IMM(0)               ; kt = 0..7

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
    ; Tile A (v43)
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

    ; Tile B (v44)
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

    SPEC1_GATHER_W64     57, 4,  43, 44             ; w_last
    SPEC1_GATHER_W64     58, 50, 43, 44             ; w_prev1
    SPEC1_GATHER_W64     59, 51, 43, 44             ; w_prev2
    SPEC1_GATHER_W64     60, 52, 43, 44             ; w_prev3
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
    ; Epilogue 1: 4-lane DPP K-reduction -> 4 KiB LDS transpose [tok][128]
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

    ; ========================================================================
    ; Epilogue 2: active wave t -> FWHT128 * (HAD_SCALE * 4096) * svh -> SiLU or store
    ; ========================================================================
    R4_S_BITCMP1_B32     13, 16
    R4_S_CBRANCH_SCC0    .after_epilogue

    R4_S_LSHL_B32        21, 16, R_IMM(9)
    R4_V_ADD_NC_U32_E32  29, 21, 40
    R4_DS_LOAD_B32       24, 29, 0
    R4_DS_LOAD_B32       25, 29, 4
    R4_DS_LOAD_B32       26, 29, 8
    R4_DS_LOAD_B32       27, 29, 12
    R4_S_WAIT_DSCNT      0

    STQ_FWHT128_V24_27

    R4_S_CMP_EQ_U32      20, R_IMM(0)
    R4_S_CBRANCH_SCC0    .ld_up_svh
    R4_S_LOAD_B64        4,  0, 40
    R4_S_BRANCH          .svh_ptr_ready
.ld_up_svh:
    R4_S_LOAD_B64        4,  0, 56
.svh_ptr_ready:
    R4_S_WAIT_KMCNT      0
    R4_S_LSHL_B32        21, 3, R_IMM(3)
    R4_S_ADD_CO_U32      54, 4, 21
    R4_S_ADD_CO_CI_U32   55, 5, R_IMM(0)
    R4_S_LOAD_B64        4,  54, 0
    R4_S_WAIT_KMCNT      0

    R4_S_LSHL_B32        21, 15, R_IMM(8)
    R4_S_ADD_CO_U32      4,  4,  21
    R4_S_ADD_CO_CI_U32   5,  5,  R_IMM(0)
    R4_GLOBAL_LOAD_B64   28, 6,  4, 0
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

    R4_S_LOAD_B32        4,  0, 120
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_EQ_U32      20, R_IMM(0)
    R4_S_CBRANCH_SCC0    .do_up_store

    R4_S_CMP_EQ_U32      4, R_IMM(0)
    R4_S_CBRANCH_SCC1    .gate_no_clamp
    R4_S_BITCMP1_B32     4, R_IMM(31)
    R4_S_CBRANCH_SCC1    .gate_no_clamp
    R4_V_MIN_NUM_F32_E32 24, 4, 24
    R4_V_MIN_NUM_F32_E32 25, 4, 25
    R4_V_MIN_NUM_F32_E32 26, 4, 26
    R4_V_MIN_NUM_F32_E32 27, 4, 27
.gate_no_clamp:

    R4_S_MOV_B32_LIT     21, 0xBFB8AA3B
%assign _k 0
%rep 4
    R4_V_MUL_F32_E32     32, 21, (24 + _k)
    R4_V_EXP_F32_E32     32, R_VSRC(32)
    R4_V_ADD_F32_E32     32, R_F1, 32
    R4_V_RCP_F32_E32     32, R_VSRC(32)
    R4_V_MUL_F32_E32     (36 + _k), R_VSRC(24 + _k), 32
%assign _k (_k + 1)
%endrep
    R4_S_BRANCH          .after_epilogue

.do_up_store:
    R4_S_CMP_EQ_U32      4, R_IMM(0)
    R4_S_CBRANCH_SCC1    .up_no_clamp
    R4_S_BITCMP1_B32     4, R_IMM(31)
    R4_S_CBRANCH_SCC1    .up_no_clamp
    R4_S_MOV_B32_LIT     5, 0x80000000
    R4_S_XOR_B32         5, 4, 5
    R4_V_MIN_NUM_F32_E32 24, 4, 24
    R4_V_MIN_NUM_F32_E32 25, 4, 25
    R4_V_MIN_NUM_F32_E32 26, 4, 26
    R4_V_MIN_NUM_F32_E32 27, 4, 27
    R4_V_MAX_NUM_F32_E32 24, 5, 24
    R4_V_MAX_NUM_F32_E32 25, 5, 25
    R4_V_MAX_NUM_F32_E32 26, 5, 26
    R4_V_MAX_NUM_F32_E32 27, 5, 27
.up_no_clamp:

    R4_V_MUL_F32_E32     24, R_VSRC(36), 24
    R4_V_MUL_F32_E32     25, R_VSRC(37), 25
    R4_V_MUL_F32_E32     26, R_VSRC(38), 26
    R4_V_MUL_F32_E32     27, R_VSRC(39), 27

    R4_S_LOAD_B64        4,  0, 0
    R4_S_WAIT_KMCNT      0

    R4_S_LSHL_B32        21, 16, R_IMM(2)
    R4_S_LSHR_B32        21, 14, 21
    R4_S_AND_B32         21, 21, R_IMM(15)
    R4_S_MUL_I32         25, 16, 30
    R4_S_ADD_CO_U32      21, 21, 25
    R4_S_LSHL_B32        25, 19, R_IMM(2)
    R4_S_MUL_I32         21, 21, 25
    R4_S_LSHL_B32        25, 15, R_IMM(9)
    R4_S_ADD_CO_U32      21, 21, 25
    R4_S_ADD_CO_U32      4,  4,  21
    R4_S_ADD_CO_CI_U32   5,  5,  R_IMM(0)

    R4_GLOBAL_STORE_B128 40, 24, 4, 0

.after_epilogue:
    R4_S_CMP_EQ_U32      20, R_IMM(0)
    R4_S_CBRANCH_SCC0    .exit
    R4_S_BARRIER
    R4_S_MOV_B32         20, R_IMM(1)
    R4_S_BRANCH          .pass_start

.exit:
    R4_S_ENDPGM
