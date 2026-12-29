; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; serving/stq/k_stq_spec1_n80_fast.asm - RDNA4 (gfx1201) Specialized STQ SPEC1
; n=80 (K=5, 160B/tile) Dense & Grouped Matvec (B = 1..8, w15 / w16, pack /
; pair_major, arbitrary split_k >= 1, single or grouped n_groups >= 1)
;
; Uses 2 coalesced global_load_b32/lane (160B/tile, zero OOB), 6 batched
; ds_bpermute_b32 + static masks for 64-bit window unpack, 2-tile pipelining,
; ping-pong LDS for H128(x * suh), and full-rate u24 multiply 4-way decode.
;
; Kernarg (112B; identical ABI to k_stq_spec1_n96_fast & k_stq_spec1_n64_fast):
;   +0x00: u64 y_f32                (f32[split_k, B, n_groups * N])
;   +0x08: u64 trellis              (base VA, or u64[n_groups] if flags[1]=1)
;   +0x10: u64 x_f32                (f32[B, n_groups * K], unrotated)
;   +0x18: u64 suh_fp16             (fp16 base VA, or u64[n_groups] if flags[1]=1)
;   +0x20: u64 svh_fp16             (fp16 base VA, or u64[n_groups] if flags[1]=1)
;   +0x28: u32 N                    (per-group output dim, multiple of 128)
;   +0x2C: u32 K                    (per-group input dim, multiple of 128)
;   +0x30: u32 y_stride_bytes       (token stride in y_f32)
;   +0x34: u32 n_tok                (B in 1..8)
;   +0x38: u32 n                    (80; retained for ABI compatibility)
;   +0x3C: u32 mult                 (SPEC1/STD1 mult)
;   +0x40: u32 mask                 (SPEC1/STD1 mask)
;   +0x44: u32 win_mask             (0x7FFF w15, 0xFFFF w16)
;   +0x48: u32 flags                (bit 0: tile_order 0=pack,1=pair_major;
;                                    bit 1: 0=contiguous groups,1=ptr tables)
;   +0x4C: u32 split_k              (>= 1)
;   +0x50: u32 split_out_stride     (byte stride between splits when split_k > 1)
;   +0x54: u32 n_groups             (0 or 1 = single matrix; >1 = grouped)
;   +0x58: u64 trellis_group_stride (bytes/group if flags[1]=0; 0=auto)
;   +0x60: u32 x_group_stride       (bytes/group in x_f32; 0=auto K*4)
;   +0x64: u32 y_group_stride       (bytes/group in y_f32; 0=auto N*4)
;   +0x68: u32 x_tok_stride         (bytes/token in x_f32; 0=auto n_groups*K*4)
;   +0x6C: u32 reserved
;
; Launch: block_x = 256, grid_x = (max(1,n_groups) * split_k * (N/128)) * 256
; LDS: 4096 bytes (two 2048B ping-pong buffers), VGPRs: 56 (v0..v55)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "stq_isa.inc"
%include "stq_tables.inc"

RDNA4_KERNEL_DESC 256, 112, 4096, 56, 0, 0x80
times (256 - 64) db 0

; Unpack 64-bit aligned codeword window (d0=v46, d1=v47) from loaded pair
; (%1=wA [0..31], %2=wB [32..39]). Uses v41..v43 (bpermute addrs), v48 (s),
; s57..s59 (>=32 masks). Clobbers v28..v33.
%macro SPEC1_N80_UNPACK_WIN 2       ; v_wA, v_wB
    R4_DS_BPERMUTE_B32   28, 41, %1
    R4_DS_BPERMUTE_B32   31, 41, %2
    R4_DS_BPERMUTE_B32   29, 42, %1
    R4_DS_BPERMUTE_B32   32, 42, %2
    R4_DS_BPERMUTE_B32   30, 43, %1
    R4_DS_BPERMUTE_B32   33, 43, %2
    R4_S_WAIT_DSCNT      0
    R4_S_MOV_B32         S_VCC_LO, 57
    R4_V_CNDMASK_B32_E32 28, R_VSRC(28), 31         ; v28 = w_last
    R4_S_MOV_B32         S_VCC_LO, 58
    R4_V_CNDMASK_B32_E32 29, R_VSRC(29), 32         ; v29 = w_prev1
    R4_S_MOV_B32         S_VCC_LO, 59
    R4_V_CNDMASK_B32_E32 30, R_VSRC(30), 33         ; v30 = w_prev2
    R4_V_ALIGNBIT_B32    46, R_VSRC(29), R_VSRC(28), R_VSRC(48)
    R4_V_ALIGNBIT_B32    47, R_VSRC(30), R_VSRC(29), R_VSRC(48)
%endmacro

; Decode 8 SPEC1 n=80 weights from (d0=v46, d1=v47) -> unscaled fp16x2 in v24..v27
; (shifts 35, 30, 25, 20, 15, 10, 5, 0) using full-rate u24 multiply (s62/s63).
%macro SPEC1_N80_DECODE_8 0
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

%macro DOT_TILE_1TOK 4
    R4_V_DOT2_F32_F16    %1, R_VSRC(24), R_VSRC(%3), R_VSRC(%1)
    R4_V_DOT2_F32_F16    %1, R_VSRC(25), R_VSRC(%4), R_VSRC(%1)
    R4_V_DOT2_F32_F16    %2, R_VSRC(26), R_VSRC(%3), R_VSRC(%2)
    R4_V_DOT2_F32_F16    %2, R_VSRC(27), R_VSRC(%4), R_VSRC(%2)
%endmacro

%macro DOT_TILE_1TOK_DUAL 4
    R4_V_DUAL_DOT2ACC_F32_F16 %1, 24, %3, %2, 27, %4
    R4_V_DUAL_DOT2ACC_F32_F16 %1, 25, %4, %2, 26, %3
%endmacro

    ; --- Load kernargs ---
    R4_S_MOV_B32         3,  S_TTMP9                ; s3 = tgid
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=y, s[6:7]=trellis, s[8:9]=x, s[10:11]=suh
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=svh, s14=N, s15=K, s16=y_stride, s17=n_tok, s18=n, s19=mult
    R4_S_LOAD_B128       36, 0, 64                  ; s36=mask, s37=win_mask, s38=flags, s39=split_k
    R4_S_LOAD_B128       40, 0, 80                  ; s40=split_out_stride, s41=n_groups, s[42:43]=tr_g_stride
    R4_S_LOAD_B128       44, 0, 96                  ; s44=x_g_stride, s45=y_g_stride, s46=x_tok_stride, s47=rsv
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32         20, 14                     ; s20 = N
    R4_S_MOV_B32         21, 15                     ; s21 = K
    R4_S_MOV_B32         25, 16                     ; s25 = y_stride_bytes
    R4_S_MOV_B32         15, 17                     ; s15 = n_tok
    R4_S_MOV_B32         33, 19                     ; s33 = mult
    R4_S_MOV_B32         34, 36                     ; s34 = mask
    R4_S_MOV_B32         35, 37                     ; s35 = win_mask
    R4_S_MOV_B32         36, 38                     ; s36 = flags
    R4_S_MOV_B32         37, 39                     ; s37 = split_k
    R4_S_MOV_B32         38, 40                     ; s38 = split_out_stride
    R4_S_MOV_B32         40, 41                     ; s40 = n_groups
    R4_S_CMP_EQ_U32      40, R_IMM(0)
    R4_S_CBRANCH_SCC0    .ng_ok
    R4_S_MOV_B32         40, R_IMM(1)
.ng_ok:

    ; Decompose tgid = (g * split_k + split_id) * nb_per_split + nb
    R4_S_LSHR_B32        48, 20, R_IMM(7)           ; s48 = nb_per_split = N >> 7
    R4_S_MOV_B32         49, R_IMM(0)               ; s49 = q = g * split_k + split_id
    R4_S_MOV_B32         2,  3                      ; s2  = nb
.div_nb:
    R4_S_CMP_LT_U32      2,  48
    R4_S_CBRANCH_SCC1    .div_nb_done
    R4_S_SUB_CO_U32      2,  2,  48
    R4_S_ADD_CO_U32      49, 49, R_IMM(1)
    R4_S_BRANCH          .div_nb
.div_nb_done:

    R4_S_MOV_B32         3,  R_IMM(0)               ; s3  = g (0..n_groups-1)
    R4_S_MOV_B32         39, 49                     ; s39 = split_id (0..split_k-1)
.div_sp:
    R4_S_CMP_LT_U32      39, 37
    R4_S_CBRANCH_SCC1    .div_sp_done
    R4_S_SUB_CO_U32      39, 39, 37
    R4_S_ADD_CO_U32      3,  3,  R_IMM(1)
    R4_S_BRANCH          .div_sp
.div_sp_done:

    ; Partition K_blocks = K/128 across split_k (handles uneven division)
    R4_S_LSHR_B32        48, 21, R_IMM(7)
    R4_S_MOV_B32         17, R_IMM(0)
.div_kb:
    R4_S_CMP_LT_U32      48, 37
    R4_S_CBRANCH_SCC1    .div_kb_done
    R4_S_SUB_CO_U32      48, 48, 37
    R4_S_ADD_CO_U32      17, 17, R_IMM(1)
    R4_S_BRANCH          .div_kb
.div_kb_done:
    R4_S_MUL_I32         41, 39, 17
    R4_S_CMP_LT_U32      39, 48
    R4_S_CBRANCH_SCC0    .kb_ge_r
    R4_S_ADD_CO_U32      41, 41, 39
    R4_S_ADD_CO_U32      17, 17, R_IMM(1)
    R4_S_BRANCH          .kb_part_done
.kb_ge_r:
    R4_S_ADD_CO_U32      41, 41, 48
.kb_part_done:
    R4_S_CMP_EQ_U32      17, R_IMM(0)
    R4_S_CBRANCH_SCC1    .done

    ; --- Resolve group g pointers/offsets ---
    R4_S_CMP_EQ_U32      40, R_IMM(1)
    R4_S_CBRANCH_SCC1    .grp_single

    R4_S_CMP_EQ_U32      44, R_IMM(0)
    R4_S_CBRANCH_SCC0    .xgs_ok
    R4_S_LSHL_B32        44, 21, R_IMM(2)
.xgs_ok:
    R4_S_CMP_EQ_U32      45, R_IMM(0)
    R4_S_CBRANCH_SCC0    .ygs_ok
    R4_S_LSHL_B32        45, 20, R_IMM(2)
.ygs_ok:
    R4_S_CMP_EQ_U32      46, R_IMM(0)
    R4_S_CBRANCH_SCC0    .xts_ok
    R4_S_LSHL_B32        46, 21, R_IMM(2)
    R4_S_MUL_I32         46, 46, 40
.xts_ok:

    R4_S_MUL_I32         48, 3,  44
    R4_S_MUL_HI_U32      49, 3,  44
    R4_S_ADD_CO_U32      8,  8,  48
    R4_S_ADD_CO_CI_U32   9,  9,  49
    R4_S_MUL_I32         48, 3,  45
    R4_S_MUL_HI_U32      49, 3,  45
    R4_S_ADD_CO_U32      4,  4,  48
    R4_S_ADD_CO_CI_U32   5,  5,  49

    R4_S_BITCMP1_B32     36, R_IMM(1)
    R4_S_CBRANCH_SCC1    .grp_ptr_tbl

    R4_S_OR_B32          48, 42, 43
    R4_S_CMP_EQ_U32      48, R_IMM(0)
    R4_S_CBRANCH_SCC0    .trgs_ok
    ; Auto trellis_group_stride = (K/16)*(N/16)*160
    R4_S_LSHR_B32        48, 21, R_IMM(4)
    R4_S_LSHR_B32        49, 20, R_IMM(4)
    R4_S_MUL_I32         48, 48, 49
    R4_S_MOV_B32_LIT     49, 160
    R4_S_MUL_HI_U32      43, 48, 49
    R4_S_MUL_I32         42, 48, 49
.trgs_ok:
    R4_S_MUL_HI_U32      49, 3,  42
    R4_S_MUL_I32         48, 3,  42
    R4_S_MUL_I32         50, 3,  43
    R4_S_ADD_CO_U32      49, 49, 50
    R4_S_ADD_CO_U32      6,  6,  48
    R4_S_ADD_CO_CI_U32   7,  7,  49

    R4_S_LSHL_B32        48, 21, R_IMM(1)
    R4_S_MUL_I32         48, 3,  48
    R4_S_ADD_CO_U32      10, 10, 48
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

    R4_S_LSHL_B32        48, 20, R_IMM(1)
    R4_S_MUL_I32         48, 3,  48
    R4_S_ADD_CO_U32      12, 12, 48
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)
    R4_S_BRANCH          .grp_ready

.grp_ptr_tbl:
    R4_S_LSHL_B32        48, 3,  R_IMM(3)
    R4_S_ADD_CO_U32      50, 6,  48
    R4_S_ADD_CO_CI_U32   51, 7,  R_IMM(0)
    R4_S_ADD_CO_U32      52, 10, 48
    R4_S_ADD_CO_CI_U32   53, 11, R_IMM(0)
    R4_S_ADD_CO_U32      54, 12, 48
    R4_S_ADD_CO_CI_U32   55, 13, R_IMM(0)
    R4_S_LOAD_B64        6,  50, 0
    R4_S_LOAD_B64        10, 52, 0
    R4_S_LOAD_B64        12, 54, 0
    R4_S_WAIT_KMCNT      0
    R4_S_BRANCH          .grp_ready

.grp_single:
    R4_S_CMP_EQ_U32      46, R_IMM(0)
    R4_S_CBRANCH_SCC0    .grp_ready
    R4_S_LSHL_B32        46, 21, R_IMM(2)

.grp_ready:
    ; --- Lane & wave geometry ---
    R4_V_AND_B32_E32     1,  R_IMM(31), 0           ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2,  R_IMM(5),  0           ; v2 = wave (0..7)
    R4_V_READFIRSTLANE_B32 16, 2                    ; s16 = wave (0..7)

    ; T_ptr(kt = kb_start*8, tn = nb*8 + wave) & k_stride (s22); tile = 160 B
    R4_S_LSHL_B32        51, 2,  R_IMM(3)
    R4_S_ADD_CO_U32      51, 51, 16                 ; s51 = tn
    R4_S_MOV_B32_LIT     52, 160                    ; tile_bytes = 80 * 2
    R4_S_LSHL_B32        53, 41, R_IMM(3)           ; kt_start = kb_start * 8
    R4_S_AND_B32         48, 36, R_IMM(1)           ; tile_order
    R4_S_CMP_EQ_U32      48, R_IMM(0)
    R4_S_CBRANCH_SCC0    .pm_stride

    ; pack: tile_idx = kt_start * OT + tn, k_stride = OT * 160
    R4_S_LSHR_B32        54, 20, R_IMM(4)           ; OT = N / 16
    R4_S_MUL_I32         22, 54, 52
    R4_S_MUL_I32         54, 53, 54
    R4_S_ADD_CO_U32      54, 54, 51
    R4_S_BRANCH          .add_t_off

.pm_stride:
    ; pair_major: tile_idx = ((tn>>1)*IT + kt_start)*2 + (tn&1), k_stride = 320
    R4_S_MOV_B32_LIT     22, 320
    R4_S_LSHR_B32        54, 51, R_IMM(1)
    R4_S_LSHR_B32        55, 21, R_IMM(4)           ; IT = K / 16
    R4_S_MUL_I32         54, 54, 55
    R4_S_ADD_CO_U32      54, 54, 53
    R4_S_LSHL_B32        54, 54, R_IMM(1)
    R4_S_AND_B32         55, 51, R_IMM(1)
    R4_S_OR_B32          54, 54, 55

.add_t_off:
    R4_S_MUL_HI_U32      55, 54, 52
    R4_S_MUL_I32         54, 54, 52
    R4_S_ADD_CO_U32      6,  6,  54
    R4_S_ADD_CO_CI_U32   7,  7,  55

    ; Advance x_f32 and suh for B=1 (8-wave parallel) vs B>1 (1 wave/tok)
    R4_S_CMP_EQ_U32      15, R_IMM(1)
    R4_S_CBRANCH_SCC0    .init_x_multi

    R4_S_ADD_CO_U32      54, 41, 16
    R4_S_LSHL_B32        48, 54, R_IMM(9)
    R4_S_ADD_CO_U32      8,  8,  48
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)
    R4_S_LSHL_B32        48, 54, R_IMM(8)
    R4_S_ADD_CO_U32      10, 10, 48
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_BRANCH          .init_x_done

.init_x_multi:
    R4_S_MUL_I32         54, 16, 46
    R4_S_MUL_HI_U32      55, 16, 46
    R4_S_LSHL_B32        48, 41, R_IMM(9)
    R4_S_ADD_CO_U32      54, 54, 48
    R4_S_ADD_CO_CI_U32   55, 55, R_IMM(0)
    R4_S_ADD_CO_U32      8,  8,  54
    R4_S_ADD_CO_CI_U32   9,  9,  55

    R4_S_LSHL_B32        54, 41, R_IMM(8)
    R4_S_ADD_CO_U32      10, 10, 54
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

.init_x_done:
    ; Precompute static n=80 (W=40) load & bpermute geometry:
    ;   v2  = lane * 4                 (wA load off: words 0..31)
    ;   v40 = min(lane + 32, 39) * 4   (wB load off: words 32..39, zero OOB)
    ;   end = (lane + 1) * 40; v48 = s = (-end) & 31
    ;   last = (end - 1) >> 5; prev1 = (last==0 ? 39 : last-1); prev2 = (prev1==0 ? 39 : prev1-1)
    ;   s57..s59 = (last/prev1/prev2 >= 32); v41..v43 = (idx & 31) * 4
    R4_V_LSHLREV_B32_E32 2,  R_IMM(2), 1
    R4_V_ADD_NC_U32_E32  40, R_IMM(32), 1
    R4_V_MIN_U32_E32     40, R_IMM(39), 40
    R4_V_LSHLREV_B32_E32 40, R_IMM(2), 40

    R4_V_ADD_NC_U32_E32  28, R_IMM(1), 1
    R4_V_MUL_LO_U32      28, R_VSRC(28), R_IMM(40)  ; end
    R4_V_SUB_NC_U32_E32  48, R_IMM(0), 28
    R4_V_AND_B32_E32     48, R_IMM(31), 48          ; v48 = s
    R4_V_ADD_NC_U32_E32  41, R_NEG(1), 28
    R4_V_LSHRREV_B32_E32 41, R_IMM(5), 41           ; last
    R4_V_MOV_B32_E32     29, R_IMM(39)
    R4_V_ADD_NC_U32_E32  42, R_NEG(1), 41
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 41
    R4_V_CNDMASK_B32_E32 42, R_VSRC(42), 29         ; prev1
    R4_V_ADD_NC_U32_E32  43, R_NEG(1), 42
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 42
    R4_V_CNDMASK_B32_E32 43, R_VSRC(43), 29         ; prev2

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

    ; Lane offsets
    R4_V_AND_B32_E32     3,  R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 3,  R_IMM(2), 3            ; v3 = (lane & 3) * 4
    R4_V_LSHLREV_B32_E32 4,  R_IMM(3), 1            ; v4 = lane * 8 (suh/svh)
    R4_S_LSHL_B32        54, 16, R_IMM(8)           ; wave * 256
    R4_V_ADD_NC_U32_E32  5,  54, 4                  ; v5 = wave * 256 + lane * 8
    R4_V_LSHLREV_B32_E32 6,  R_IMM(4), 1            ; v6 = lane * 16
    R4_V_XOR_B32_E32     7,  R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 7,  R_IMM(2), 7            ; v7 = (lane ^ 16) * 4

    ; Constants
    R4_S_MOV_B32_LIT     23, STQ_HAD_SCALE_F32
    R4_S_MOV_B32_LIT     24, STQ_HAD_SCALE_4096_F32
    R4_S_MOV_B32_LIT     28, 256
    R4_S_MOV_B32_LIT     29, 512
    R4_S_MOV_B32_LIT     48, 0xFFFF
    R4_S_AND_B32         62, 33, 48                 ; s62 = mult & 0xFFFF
    R4_S_LSHR_B32        63, 33, R_IMM(16)          ; s63 = mult >> 16

    ; Zero accumulators v8..v23
%assign _r 8
%rep 16
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    R4_S_MOV_B32         26, R_IMM(0)               ; kb = 0 .. kb_count - 1
    R4_S_MOV_B32         31, R_IMM(0)               ; ping-pong LDS offset (0 / 2048)

    R4_S_CMP_EQ_U32      15, R_IMM(1)
    R4_S_CBRANCH_SCC0    .kb_loop

    ; ========================================================================
    ; B=1 Fast Loop (8-wave parallel x_rot superblocks + 2-tile pipeline)
    ; ========================================================================
.b1_sb_loop:
    R4_S_ADD_CO_U32      48, 26, 16                 ; my_kb = kb_base + wave
    R4_S_CMP_LT_U32      48, 17
    R4_S_CBRANCH_SCC0    .b1_pf_w_only

    R4_GLOBAL_LOAD_B128  24, 6, 8,  0
    R4_GLOBAL_LOAD_B64   28, 4, 10, 0
    R4_S_MOV_B32_LIT     49, 4096
    R4_S_ADD_CO_U32      8,  8,  49
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)
    R4_S_MOV_B32_LIT     49, 2048
    R4_S_ADD_CO_U32      10, 10, 49
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

.b1_pf_w_only:
    ; Prefetch 2 tiles (4 global_load_b32): Tile A -> (v36,v37), Tile B -> (v38,v39)
    R4_GLOBAL_LOAD_B32   36, 2,  6, 0
    R4_GLOBAL_LOAD_B32   37, 40, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
    R4_GLOBAL_LOAD_B32   38, 2,  6, 0
    R4_GLOBAL_LOAD_B32   39, 40, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)

    R4_S_CMP_LT_U32      48, 17
    R4_S_CBRANCH_SCC0    .b1_skip_rot
    ; Wait for x + suh; keep all 4 weight tile loads pending during FWHT128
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
    R4_V_ADD_NC_U32_E32  32, 31, 5                  ; lds_ping + wave*256 + lane*8
    R4_DS_STORE_B64      32, 28, 0
    R4_S_WAIT_DSCNT      0

.b1_skip_rot:
    R4_S_BARRIER
    R4_S_SUB_CO_U32      48, 17, 26                 ; rem = kb_count - kb_base
    R4_S_CMP_LT_U32      48, R_IMM(8)
    R4_S_CBRANCH_SCC1    .b1_cnt_ok
    R4_S_MOV_B32         48, R_IMM(8)
.b1_cnt_ok:
    R4_S_LSHL_B32        27, 48, R_IMM(2)           ; s27 = cnt * 4 tile pairs
    R4_S_SUB_CO_U32      27, 27, R_IMM(1)           ; (cnt*4 - 1) >= 3 branchless pairs
    R4_V_ADD_NC_U32_E32  0,  31, 3                  ; v0 = lds_ping + (lane&3)*4

.kt_loop_b1:
    ; --- Tile A (v36, v37), always prefetches ---
    R4_S_WAIT_LOADCNT    2
    SPEC1_N80_UNPACK_WIN 36, 37
    R4_GLOBAL_LOAD_B32   36, 2,  6, 0
    R4_GLOBAL_LOAD_B32   37, 40, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
    R4_DS_LOAD_B32       44, 0, 0
    R4_DS_LOAD_B32       45, 0, 16
    SPEC1_N80_DECODE_8
    R4_S_WAIT_DSCNT      0
    DOT_TILE_1TOK_DUAL   8, 23, 44, 45

    ; --- Tile B (v38, v39), always prefetches ---
    R4_S_WAIT_LOADCNT    2
    SPEC1_N80_UNPACK_WIN 38, 39
    R4_GLOBAL_LOAD_B32   38, 2,  6, 0
    R4_GLOBAL_LOAD_B32   39, 40, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
    R4_DS_LOAD_B32       44, 0, 32
    R4_DS_LOAD_B32       45, 0, 48
    SPEC1_N80_DECODE_8
    R4_S_WAIT_DSCNT      0
    DOT_TILE_1TOK_DUAL   8, 23, 44, 45

    R4_V_ADD_NC_U32_E32  0,  R_IMM(64), 0
    R4_S_SUB_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_EQ_U32      27, R_IMM(0)
    R4_S_CBRANCH_SCC0    .kt_loop_b1

    ; --- Tail pair (LOADCNT -> 0) ---
    R4_S_WAIT_LOADCNT    2
    SPEC1_N80_UNPACK_WIN 36, 37
    R4_DS_LOAD_B32       44, 0, 0
    R4_DS_LOAD_B32       45, 0, 16
    SPEC1_N80_DECODE_8
    R4_S_WAIT_DSCNT      0
    DOT_TILE_1TOK_DUAL   8, 23, 44, 45

    R4_S_WAIT_LOADCNT    0
    SPEC1_N80_UNPACK_WIN 38, 39
    R4_DS_LOAD_B32       44, 0, 32
    R4_DS_LOAD_B32       45, 0, 48
    SPEC1_N80_DECODE_8
    R4_S_WAIT_DSCNT      0
    DOT_TILE_1TOK_DUAL   8, 23, 44, 45

    R4_S_MOV_B32_LIT     48, 2048
    R4_S_XOR_B32         31, 31, 48
    R4_S_ADD_CO_U32      26, 26, R_IMM(8)
    R4_S_CMP_LT_U32      26, 17
    R4_S_CBRANCH_SCC1    .b1_sb_loop

    R4_V_MOV_B32_E32     16, R_VSRC(23)
    R4_S_BRANCH          .epilogue_start

    ; ========================================================================
    ; B=2..8 Outer K-block loop (zero-drain x_rot overlap + peeled final pair)
    ; ========================================================================
.kb_loop:
    R4_S_CMP_LT_U32      16, 15                     ; wave < n_tok?
    R4_S_CBRANCH_SCC0    .bm_pf_w_only

    R4_GLOBAL_LOAD_B128  24, 6, 8,  0
    R4_GLOBAL_LOAD_B64   28, 4, 10, 0

.bm_pf_w_only:
    R4_GLOBAL_LOAD_B32   36, 2,  6, 0
    R4_GLOBAL_LOAD_B32   37, 40, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
    R4_GLOBAL_LOAD_B32   38, 2,  6, 0
    R4_GLOBAL_LOAD_B32   39, 40, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)

    R4_S_CMP_LT_U32      16, 15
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

    R4_S_ADD_CO_U32      8,  8,  29
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 28
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

    R4_V_ADD_NC_U32_E32  0,  31, 3
    R4_S_MOV_B32         27, R_IMM(0)

    ; ========================================================================
    ; B=2..8 Multi-Token Inner Loop (pairs 0..2 branchless + peeled pair 3)
    ; ========================================================================
.kt_loop_multi:
    ; --- Tile A ---
    R4_S_WAIT_LOADCNT    2
    SPEC1_N80_UNPACK_WIN 36, 37
    R4_GLOBAL_LOAD_B32   36, 2,  6, 0
    R4_GLOBAL_LOAD_B32   37, 40, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
    SPEC1_N80_DECODE_8

    R4_DS_LOAD_B32       28, 0, 0
    R4_DS_LOAD_B32       29, 0, 16
    R4_DS_LOAD_B32       30, 0, 256
    R4_DS_LOAD_B32       31, 0, 272
    R4_DS_LOAD_B32       32, 0, 512
    R4_DS_LOAD_B32       33, 0, 528
    R4_DS_LOAD_B32       34, 0, 768
    R4_DS_LOAD_B32       35, 0, 784
    R4_S_WAIT_DSCNT      0
    DOT_TILE_1TOK        8,  16, 28, 29
    DOT_TILE_1TOK        9,  17, 30, 31
    DOT_TILE_1TOK        10, 18, 32, 33
    DOT_TILE_1TOK        11, 19, 34, 35

    R4_S_CMP_LT_U32      R_IMM(4), 15
    R4_S_CBRANCH_SCC0    .bm_after_a
    R4_DS_LOAD_B32       28, 0, 1024
    R4_DS_LOAD_B32       29, 0, 1040
    R4_DS_LOAD_B32       30, 0, 1280
    R4_DS_LOAD_B32       31, 0, 1296
    R4_DS_LOAD_B32       32, 0, 1536
    R4_DS_LOAD_B32       33, 0, 1552
    R4_DS_LOAD_B32       34, 0, 1792
    R4_DS_LOAD_B32       35, 0, 1808
    R4_S_WAIT_DSCNT      0
    DOT_TILE_1TOK        12, 20, 28, 29
    DOT_TILE_1TOK        13, 21, 30, 31
    DOT_TILE_1TOK        14, 22, 32, 33
    DOT_TILE_1TOK        15, 23, 34, 35
.bm_after_a:

    ; --- Tile B ---
    R4_S_WAIT_LOADCNT    2
    SPEC1_N80_UNPACK_WIN 38, 39
    R4_GLOBAL_LOAD_B32   38, 2,  6, 0
    R4_GLOBAL_LOAD_B32   39, 40, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
    SPEC1_N80_DECODE_8

    R4_DS_LOAD_B32       28, 0, 32
    R4_DS_LOAD_B32       29, 0, 48
    R4_DS_LOAD_B32       30, 0, 288
    R4_DS_LOAD_B32       31, 0, 304
    R4_DS_LOAD_B32       32, 0, 544
    R4_DS_LOAD_B32       33, 0, 560
    R4_DS_LOAD_B32       34, 0, 800
    R4_DS_LOAD_B32       35, 0, 816
    R4_S_WAIT_DSCNT      0
    DOT_TILE_1TOK        8,  16, 28, 29
    DOT_TILE_1TOK        9,  17, 30, 31
    DOT_TILE_1TOK        10, 18, 32, 33
    DOT_TILE_1TOK        11, 19, 34, 35

    R4_S_CMP_LT_U32      R_IMM(4), 15
    R4_S_CBRANCH_SCC0    .bm_after_b
    R4_DS_LOAD_B32       28, 0, 1056
    R4_DS_LOAD_B32       29, 0, 1072
    R4_DS_LOAD_B32       30, 0, 1312
    R4_DS_LOAD_B32       31, 0, 1328
    R4_DS_LOAD_B32       32, 0, 1568
    R4_DS_LOAD_B32       33, 0, 1584
    R4_DS_LOAD_B32       34, 0, 1824
    R4_DS_LOAD_B32       35, 0, 1840
    R4_S_WAIT_DSCNT      0
    DOT_TILE_1TOK        12, 20, 28, 29
    DOT_TILE_1TOK        13, 21, 30, 31
    DOT_TILE_1TOK        14, 22, 32, 33
    DOT_TILE_1TOK        15, 23, 34, 35
.bm_after_b:

    R4_V_ADD_NC_U32_E32  0,  R_IMM(64), 0
    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC1    .kt_loop_multi

    ; --- Peeled pair 3 (Tiles 6 & 7, drains LOADCNT to 0) ---
    R4_S_WAIT_LOADCNT    2
    SPEC1_N80_UNPACK_WIN 36, 37
    SPEC1_N80_DECODE_8

    R4_DS_LOAD_B32       28, 0, 0
    R4_DS_LOAD_B32       29, 0, 16
    R4_DS_LOAD_B32       30, 0, 256
    R4_DS_LOAD_B32       31, 0, 272
    R4_DS_LOAD_B32       32, 0, 512
    R4_DS_LOAD_B32       33, 0, 528
    R4_DS_LOAD_B32       34, 0, 768
    R4_DS_LOAD_B32       35, 0, 784
    R4_S_WAIT_DSCNT      0
    DOT_TILE_1TOK        8,  16, 28, 29
    DOT_TILE_1TOK        9,  17, 30, 31
    DOT_TILE_1TOK        10, 18, 32, 33
    DOT_TILE_1TOK        11, 19, 34, 35

    R4_S_CMP_LT_U32      R_IMM(4), 15
    R4_S_CBRANCH_SCC0    .bm_after_ta
    R4_DS_LOAD_B32       28, 0, 1024
    R4_DS_LOAD_B32       29, 0, 1040
    R4_DS_LOAD_B32       30, 0, 1280
    R4_DS_LOAD_B32       31, 0, 1296
    R4_DS_LOAD_B32       32, 0, 1536
    R4_DS_LOAD_B32       33, 0, 1552
    R4_DS_LOAD_B32       34, 0, 1792
    R4_DS_LOAD_B32       35, 0, 1808
    R4_S_WAIT_DSCNT      0
    DOT_TILE_1TOK        12, 20, 28, 29
    DOT_TILE_1TOK        13, 21, 30, 31
    DOT_TILE_1TOK        14, 22, 32, 33
    DOT_TILE_1TOK        15, 23, 34, 35
.bm_after_ta:

    R4_S_WAIT_LOADCNT    0
    SPEC1_N80_UNPACK_WIN 38, 39
    SPEC1_N80_DECODE_8

    R4_DS_LOAD_B32       28, 0, 32
    R4_DS_LOAD_B32       29, 0, 48
    R4_DS_LOAD_B32       30, 0, 288
    R4_DS_LOAD_B32       31, 0, 304
    R4_DS_LOAD_B32       32, 0, 544
    R4_DS_LOAD_B32       33, 0, 560
    R4_DS_LOAD_B32       34, 0, 800
    R4_DS_LOAD_B32       35, 0, 816
    R4_S_WAIT_DSCNT      0
    DOT_TILE_1TOK        8,  16, 28, 29
    DOT_TILE_1TOK        9,  17, 30, 31
    DOT_TILE_1TOK        10, 18, 32, 33
    DOT_TILE_1TOK        11, 19, 34, 35

    R4_S_CMP_LT_U32      R_IMM(4), 15
    R4_S_CBRANCH_SCC0    .kb_next
    R4_DS_LOAD_B32       28, 0, 1056
    R4_DS_LOAD_B32       29, 0, 1072
    R4_DS_LOAD_B32       30, 0, 1312
    R4_DS_LOAD_B32       31, 0, 1328
    R4_DS_LOAD_B32       32, 0, 1568
    R4_DS_LOAD_B32       33, 0, 1584
    R4_DS_LOAD_B32       34, 0, 1824
    R4_DS_LOAD_B32       35, 0, 1840
    R4_S_WAIT_DSCNT      0
    DOT_TILE_1TOK        12, 20, 28, 29
    DOT_TILE_1TOK        13, 21, 30, 31
    DOT_TILE_1TOK        14, 22, 32, 33
    DOT_TILE_1TOK        15, 23, 34, 35

.kb_next:
    R4_S_MOV_B32_LIT     48, 2048
    R4_S_XOR_B32         31, 31, 48
    R4_S_ADD_CO_U32      26, 26, R_IMM(1)
    R4_S_CMP_LT_U32      26, 17
    R4_S_CBRANCH_SCC1    .kb_loop

.epilogue_start:
    R4_S_BARRIER

    ; ========================================================================
    ; Epilogue 1: 4-lane DPP K-reduction -> 4 KiB LDS transpose [tok][128]
    ; ========================================================================
    STQ_K_RED4_2         8, 16
    R4_S_CMP_EQ_U32      15, R_IMM(1)
    R4_S_CBRANCH_SCC1    .red_done
%assign _t 1
%rep 7
    STQ_K_RED4_2         (8 + _t), (16 + _t)
%assign _t (_t + 1)
%endrep
.red_done:

    R4_V_AND_B32_E32     28, R_IMM(3), 1
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 28
    R4_S_AND_SAVEEXEC_B32 54, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .lds_skip

    R4_V_LSHRREV_B32_E32 29, R_IMM(2), 1
    R4_S_LSHL_B32        55, 16, R_IMM(4)
    R4_V_ADD_NC_U32_E32  29, 55, 29
    R4_V_LSHLREV_B32_E32 29, R_IMM(2), 29

    R4_DS_STORE_B32      29, 8,  0
    R4_DS_STORE_B32      29, 16, 32
    R4_S_CMP_EQ_U32      15, R_IMM(1)
    R4_S_CBRANCH_SCC1    .lds_skip
%assign _t 1
%rep 7
    R4_DS_STORE_B32      29, (8  + _t), (_t * 512 + 0)
    R4_DS_STORE_B32      29, (16 + _t), (_t * 512 + 32)
%assign _t (_t + 1)
%endrep

.lds_skip:
    R4_S_MOV_B32         S_EXEC_LO, 54
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; ========================================================================
    ; Epilogue 2: wave (0..n_tok-1) -> FWHT128 * (HAD_SCALE * 4096) * svh -> store
    ; ========================================================================
    R4_S_CMP_LT_U32      16, 15
    R4_S_CBRANCH_SCC0    .done

    R4_S_LSHL_B32        54, 16, R_IMM(9)
    R4_V_ADD_NC_U32_E32  29, 54, 6
    R4_DS_LOAD_B32       24, 29, 0
    R4_DS_LOAD_B32       25, 29, 4
    R4_DS_LOAD_B32       26, 29, 8
    R4_DS_LOAD_B32       27, 29, 12
    R4_S_WAIT_DSCNT      0

    STQ_FWHT128_V24_27_REG 7

    R4_S_LSHL_B32        54, 2, R_IMM(8)
    R4_S_ADD_CO_U32      12, 12, 54
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)
    R4_GLOBAL_LOAD_B64   28, 4,  12, 0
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

    ; Store y[split_id * split_out_stride + wave * y_stride + nb * 512 + lane * 16]
    R4_S_MUL_I32         54, 16, 25
    R4_S_LSHL_B32        55, 2,  R_IMM(9)
    R4_S_ADD_CO_U32      54, 54, 55
    R4_S_MUL_I32         55, 39, 38
    R4_S_ADD_CO_U32      54, 54, 55
    R4_S_ADD_CO_U32      4,  4,  54
    R4_S_ADD_CO_CI_U32   5,  5,  R_IMM(0)
    R4_GLOBAL_STORE_B128 6,  24, 4, 0

.done:
    R4_S_ENDPGM
