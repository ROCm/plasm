; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; MoE gate/up TDM-ring kernel for M > 96 (gfx1250):
;   - Streams W1/W3 (gu_pack_tp4, 1024 B contiguous per K-step) via 1D tensor_load_to_lds
;     into per-wave LDS ring (GR_NB buffers x GR_S K-steps = GR_S * 1024 B/slot).
;   - Issues initial GR_NB W1 TDM loads BEFORE GR_FILL so cold W1 HBM latency hides behind X fill.
;   - Drops VGPRs from 160 -> 96 (10 waves/SIMD.) while keeping exact 112 B ABI and bit-exact output.
;   - Zero unclosed dummy loads: exact NSEG segments, s_wait_tensorcnt 0 on last segment.
;
; Build knobs:
;   GR_S    : K-steps per TDM segment (2 or 4; divides 20)
;   GR_NB   : TDM ring buffers per wave (3 or 4)
;   GR_WTH  : TDM cache flag (0x10 = TDM_FLAG_TH_NT, 0x00 = TDM_FLAG_DEFAULT)
;   GR_STH  : scale global_load_b32 TH hint (0=RT, 1=TH_LOAD_NT, 4=TH_LOAD_NT_RT)
;   GR_EARLY: 1 = issue first GR_NB W1 TDM loads BEFORE GR_FILL; 0 = in .fill_last
%include "dsv41_w4a8_isa.inc"
%include "dsv41_moe_abi.inc"

%ifndef GR_S
%define GR_S 2
%endif
%ifndef GR_NB
%define GR_NB 3
%endif
%ifndef GR_WTH
%define GR_WTH TDM_FLAG_TH_NT
%endif
%ifndef GR_STH
%define GR_STH 1
%endif
%ifndef GR_EARLY
%define GR_EARLY 1
%endif
%ifndef GR_EARLY_WS
%define GR_EARLY_WS 0
%endif
%ifndef GR_NOWMMAWAIT
%define GR_NOWMMAWAIT 0
%endif

%if (GR_S != 1 && GR_S != 2 && GR_S != 4) || (GR_NB < 2 || GR_NB > 6)
%error "GR_S must be 1, 2, or 4; GR_NB in 2..6"
%endif

%define GR_SEG_B   (GR_S * 1024)
%define GR_SEG_DW  (GR_S * 256)
%define GR_RING_B  (GR_NB * GR_SEG_B)
%define GR_NSEG_W  (20 / GR_S)
%define GR_NSEG    (40 / GR_S)
%define GR_DX      2
%define GR_DSW     8

; ---- LDS: X half (40960 B), XS half (1344 B), EPI (384 B) -> L_TDM = 43008 B + 6 wave TDM rings
%define L_XS       40960
%define L_EPI      (L_XS + 1344)
%define L_TDM      43008
%define GR_LDS     ((L_TDM + 6 * GR_RING_B + 511) & ~511)
%if GR_LDS > 327680
%error "LDS exceeds 320 KiB"
%endif

; ---- VGPR (<= 96 VGPRs = 10 waves/SIMD.)
; v0..15: lane, lane&15, lane>>4, tmp3, tmp4, lane*16, (lane&15)*4, row_toks, row_wts, min(lane,19)*4,
;         v10..14 X LDS read addrs, v15 (lane>>3)*2048
%define V_WLDS     16                           ; L_TDM + wave * GR_RING_B + lane * 16
%define V_ACC      18                           ; 16 VGPRs [gate 8, up 8] (even-aligned)
%define V_X        34                           ; [GR_DX][16] = 32 VGPRs (v34..65, even-aligned)
%define V_XS       66                           ; [GR_DX] = 2 VGPRs (v66..67)
%define V_W        68                           ; [2][8] = 16 VGPRs (v68..83, double-buffered, even-aligned.)
%define V_WS       84                           ; [GR_DSW] = 8 VGPRs (v84..91)
%define GR_VTOP    92                           ; epilogue E=34 uses E..E+55 = v34..v89
%define GR_VGPRS   ((GR_VTOP + 15) & ~15)       ; 96 VGPRs (10 waves/SIMD.)

; fill scratch inside V_X (v34..65, dead during fill)
%define F_D(i)     (V_X + 4 * (i))              ; v34..49 (16 VGPRs)
%define F_L(i)     (V_X + 16 + (i))             ; v50..53
%define F_G(i)     (V_X + 20 + (i))             ; v54..57
%define F_SD(i)    (V_X + 24 + (i))             ; v58..60
%define F_SL(i)    (V_X + 27 + (i))             ; v61..63
%define F_SG(i)    (V_X + 30 + (i))             ; v64..66 (uses v64,65,66 — V_XS dead during fill.)
; epilogue scratch (V_X, V_XS, V_W, V_WS dead in epilogue: v34..89 = 56 VGPRs.)
%define E          V_X

; ---- SGPR
; s0..1 kernarg, s2 wg, s3 wave, s8..35 kernargs
; s36 rows, s37 slot, s38=0, s40/s41 X/XS half byte off, s42 half, s43 all rows, s44 task, s45 expert,
; s46 blk, s47 tile, s48..51 task hdr, s56 scale permute, s57 blocks/task, s58 LDS free,
; s59..60 epi rows/slot, s61 5*rows, s62 item, s63 chunks waiting
; s68..75 temps
; s76..79 TDM D0 (4-aligned.), s80..87 TDM D1 (8-aligned.), s88 wave TDM LDS base

%macro GR_READLANE 3
    dd (0xD7600000 | (%1))
    dd (0x02000000 | ((%3) << 9) | (256 + (%2)))
%endmacro

%macro GR_ADD64 3
    R4_S_ADD_CO_U32      (%1), (%1), (%2)
    R4_S_ADD_CO_CI_U32   ((%1) + 1), ((%1) + 1), (%3)
%endmacro

%macro GR_BARRIER 0
    G1250_S_BARRIER_SIGNAL -1
    G1250_S_BARRIER_WAIT   -1
%endmacro

%macro GR_LOAD_W32 4 ; vdst, vaddr, saddr, offset
%if GR_STH == 0
    R4_GLOBAL_LOAD_B32   %1, %2, %3, %4
%else
    dd (0xEE050000 | ((%3) & 0x7F))
    dd (((GR_STH) << 20) | ((%1) & 0xFF))
    dd ((((%4) & 0xFFFFFF) << 8) | ((%2) & 0xFF))
%endif
%endmacro

; Scale load for K-step j (0..19 = W1S, 20..39 = W3S)
%macro GR_LOAD_WS 1
    %assign _sl ((%1) % GR_DSW)
    %if (%1) < 20
        %assign _sb 14
    %else
        %assign _sb 18
    %endif
    %assign _wk ((%1) % 20)
    GR_LOAD_W32          (V_WS + _sl), 6, _sb, (_wk * 64)
%endmacro

; Issue 1D TDM load for segment %1 (0..GR_NSEG-1) into ring slot (%1 % GR_NB)
; Clobbers s68, s77, s78, s79. Assumes s76=1, s80..87=D1, s88=wave_tdm_base.
%macro GR_TDM_SEG 1
    %assign _slot ((%1) % GR_NB)
    %if (%1) < GR_NSEG_W
        %assign _wb 12
        %assign _off ((%1) * GR_SEG_B)
    %else
        %assign _wb 16
        %assign _off (((%1) - GR_NSEG_W) * GR_SEG_B)
    %endif
    %if _slot == 0
        R4_S_MOV_B32     77, 88
    %else
        R4_S_MOV_B32_LIT 68, (_slot * GR_SEG_B)
        R4_S_ADD_CO_U32  77, 88, 68
    %endif
    %if _off == 0
        R4_S_MOV_B32     78, _wb
        R4_S_MOV_B32     79, (_wb + 1)
    %else
        R4_S_MOV_B32_LIT 68, _off
        R4_S_ADD_CO_U32  78, _wb, 68
        R4_S_ADD_CO_CI_U32 79, (_wb + 1), R_IMM(0)
    %endif
    R4_S_MOV_B32_LIT     68, 0x80000000
    R4_S_OR_B32          79, 79, 68
    G1250_TENSOR_LOAD_TO_LDS 76, 80, GR_WTH
    R4_V_NOP
%endmacro

; Load W of K-step %1 from TDM LDS ring into V_W[%1 % 2][0..7]
%macro GR_LOAD_W_LDS 1
    %assign _lseg  ((%1) / GR_S)
    %assign _lsub  ((%1) % GR_S)
    %assign _lslot (_lseg % GR_NB)
    %assign _lboff ((_lslot * GR_S + _lsub) * 1024)
    %assign _lwd   (V_W + 8 * ((%1) & 1))
    R4_DS_LOAD_B128      (_lwd + 0), V_WLDS, (_lboff + 0)
    R4_DS_LOAD_B128      (_lwd + 4), V_WLDS, (_lboff + 512)
%endmacro

; Load X of K-step %1 from LDS into V_X[%1 % GR_DX] and V_XS[%1 % GR_DX]
%macro GR_LOAD_X 1
    %assign _xk ((%1) % 20)
    %assign _xb (V_X + 16 * ((%1) % GR_DX))
    R4_DS_LOAD_B128      (_xb + 0),  10, (_xk * 2048)
    R4_DS_LOAD_B128      (_xb + 4),  11, (_xk * 2048)
    R4_DS_LOAD_B128      (_xb + 8),  12, (_xk * 2048)
    R4_DS_LOAD_B128      (_xb + 12), 13, (_xk * 2048)
    R4_DS_LOAD_B32       (V_XS + ((%1) % GR_DX)), 14, (_xk * 4)
%endmacro

; X chunk s62 into fill slot %1; s62 += 6
%macro GR_FILL 1
    R4_S_MOV_B32_LIT     68, 0xCCCCCCCD
    G1250_S_MUL_HI_U32   70, 62, 68
    R4_S_LSHR_B32        70, 70, R_IMM(2)
    R4_S_MUL_I32         68, 70, R_IMM(5)
    R4_S_SUB_CO_U32      71, 62, 68
    GR_READLANE          73, 7, 70
    R4_S_MUL_I32         73, 73, 27
    R4_S_LSHL_B32        68, 71, R_IMM(9)
    R4_S_ADD_CO_U32      73, 73, 68
    R4_S_ADD_CO_U32      73, 73, 40
    R4_V_ADD_NC_U32_E32  F_G(%1), 73, 5
    R4_GLOBAL_LOAD_B128  F_D(%1), F_G(%1), 8, 0
    R4_S_LSHR_B32        72, 70, R_IMM(1)
    R4_S_AND_B32         68, 70, R_IMM(1)
    R4_S_LSHL_B32        68, 68, R_IMM(2)
    R4_S_XOR_B32         72, 72, 68
    R4_S_LSHL_B32        73, 71, R_IMM(13)
    R4_S_LSHL_B32        68, 70, R_IMM(7)
    R4_S_ADD_CO_U32      73, 73, 68
    R4_V_AND_B32_E32     F_L(%1), R_IMM(7), 0
    R4_V_XOR_B32_E32     F_L(%1), 72, F_L(%1)
    R4_V_LSHLREV_B32_E32 F_L(%1), R_IMM(4), F_L(%1)
    R4_V_ADD_NC_U32_E32  F_L(%1), R_VSRC(F_L(%1)), 15
    R4_V_ADD_NC_U32_E32  F_L(%1), 73, F_L(%1)
    R4_S_ADD_CO_U32      62, 62, R_IMM(6)
%endmacro

%macro GR_FILL_XS 1
    R4_S_ADD_CO_U32      70, 3, R_IMM(6 * (%1))
    R4_S_CMP_LT_U32      70, 43
    R4_S_CBRANCH_SCC0    %%skip
    GR_READLANE          73, 7, 70
    R4_S_MOV_B32_LIT     68, 160
    R4_S_MUL_I32         73, 73, 68
    R4_S_ADD_CO_U32      73, 73, 41
    R4_V_ADD_NC_U32_E32  F_SG(%1), 73, 9
    R4_GLOBAL_LOAD_B32   F_SD(%1), F_SG(%1), 10, 0
    R4_S_MOV_B32_LIT     68, 84
    R4_S_MUL_I32         73, 70, 68
    R4_S_MOV_B32_LIT     69, L_XS
    R4_S_ADD_CO_U32      73, 73, 69
    R4_V_ADD_NC_U32_E32  F_SL(%1), 73, 9
%%skip:
%endmacro

%macro GR_STORE_XS 1
    R4_S_ADD_CO_U32      70, 3, R_IMM(6 * (%1))
    R4_S_CMP_LT_U32      70, 43
    R4_S_CBRANCH_SCC0    %%skip
    R4_DS_STORE_B32      F_SL(%1), F_SD(%1), 0
%%skip:
%endmacro

%macro GR_LDS_FREE 0
    R4_S_CMP_EQ_U32      58, R_IMM(0)
    R4_S_CBRANCH_SCC0    %%free
    GR_BARRIER
    R4_S_MOV_B32         58, R_IMM(1)
%%free:
%endmacro

%macro GR_READ_ADDR 4
    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_V_CMP_GT_U32_E32  %2, 1
    R4_V_CNDMASK_B32_E32 3, R_VSRC(3), 1
    R4_S_MOV_B32_LIT     68, 84
    R4_V_MUL_LO_U32      ((%1) + 4), R_VSRC(3), 68
    R4_S_MOV_B32_LIT     68, %4
    R4_V_ADD_NC_U32_E32  ((%1) + 4), 68, ((%1) + 4)
    R4_V_LSHRREV_B32_E32 4, R_IMM(1), 3
    R4_V_AND_B32_E32     ((%1) + 0), R_IMM(1), 3
    R4_V_LSHLREV_B32_E32 ((%1) + 0), R_IMM(2), ((%1) + 0)
    R4_V_XOR_B32_E32     4, R_VSRC(4), ((%1) + 0)
    R4_V_XOR_B32_E32     4, R_VSRC(2), 4
    R4_V_LSHLREV_B32_E32 3, R_IMM(7), 3
    R4_S_MOV_B32_LIT     68, %3
    R4_V_ADD_NC_U32_E32  3, 68, 3
    %assign _c 0
    %rep 4
        %if _c == 0
            %assign _x 0
        %elif _c == 1
            %assign _x 4
        %elif _c == 2
            %assign _x 2
        %else
            %assign _x 6
        %endif
        R4_V_XOR_B32_E32     ((%1) + _c), R_IMM(_x), 4
        R4_V_LSHLREV_B32_E32 ((%1) + _c), R_IMM(4), ((%1) + _c)
        R4_V_ADD_NC_U32_E32  ((%1) + _c), R_VSRC((%1) + _c), 3
        %assign _c _c + 1
    %endrep
%endmacro

DSV41_GFX1250_KDESC DSV41_GU_KERNARG_SIZE, GR_LDS, GR_VGPRS, _gr_start, _gr_end
_gr_start:
    G1250_ENTRY_PREFETCH_SE 80
    R4_S_MOV_B32         2, S_TTMP9
    R4_S_LOAD_B256       8,  0, 0x00            ; x, xs, w1, w1s
    R4_S_LOAD_B256       16, 0, 0x20            ; w3, w3s, tasks, out
    R4_S_LOAD_B256       24, 0, 0x40            ; out_s, n_tasks, H, I, mid_k, mid_s, exp_w
    R4_S_LOAD_B128       32, 0, 0x60            ; exp_s, flags, n_tasks_ptr
    G1250_S_WAIT_XCNT    0
    R4_S_WAIT_KMCNT      0
    R4_V_READFIRSTLANE_B32 3, 0
    R4_S_LSHR_B32        3, 3, R_IMM(5)
    R4_V_AND_B32_E32     0, R_IMM(31), 0
    R4_V_AND_B32_E32     1, R_IMM(15), 0
    R4_V_LSHRREV_B32_E32 2, R_IMM(4), 0

    R4_S_MOV_B32_LIT     68, 5120
    R4_S_CMP_EQ_U32      27, 68
    R4_S_CBRANCH_SCC0    .exit
    G1250_S_CMP_EQ_U64_ZERO 34
    R4_S_CBRANCH_SCC1    .count_known
    G1250_S_LOAD_B32_DEV 26, 34, 0x0
    R4_S_WAIT_KMCNT      0
.count_known:
    R4_S_CMP_EQ_U32      26, R_NEG(1)
    R4_S_CBRANCH_SCC1    .exit

    R4_S_MOV_B32_LIT     69, 0xAAAAAAAB
    G1250_S_MUL_HI_U32   44, 2, 69
    R4_S_MOV_B32_LIT     68, 576
    R4_S_CMP_EQ_U32      28, 68
    R4_S_CBRANCH_SCC0    .not_tp
    R4_S_MOV_B32         57, R_IMM(6)
    R4_S_LSHR_B32        44, 44, R_IMM(2)
    R4_S_BRANCH          .have_task
.not_tp:
    R4_S_MOV_B32_LIT     68, 2304
    R4_S_CMP_EQ_U32      28, 68
    R4_S_CBRANCH_SCC0    .exit
    R4_S_MOV_B32         57, R_IMM(24)
    R4_S_LSHR_B32        44, 44, R_IMM(4)
.have_task:
    R4_S_CMP_LT_U32      44, 26
    R4_S_CBRANCH_SCC0    .exit
    R4_S_MUL_I32         68, 44, 57
    R4_S_SUB_CO_U32      46, 2, 68
    R4_S_MUL_I32         47, 46, R_IMM(6)
    R4_S_ADD_CO_U32      47, 47, 3              ; tile

    R4_S_MOV_B32_LIT     68, DSV41_TASK_SIZE
    R4_S_MUL_I32         70, 44, 68
    G1250_S_MUL_HI_U32   71, 44, 68
    GR_ADD64             20, 70, 71
    R4_S_LOAD_B128       48, 20, DSV41_TASK_EXPERT_ID
    R4_S_WAIT_KMCNT      0
    R4_S_MOV_B32         38, R_IMM(0)
    R4_S_MOV_B32         45, 48
    R4_S_MOV_B32         36, 49
    R4_S_MOV_B32         37, 50
    R4_S_MOV_B32         43, 36
    R4_S_CMP_EQ_U32      43, R_IMM(0)
    R4_S_CBRANCH_SCC1    .exit

    R4_V_LSHLREV_B32_E32 6, R_IMM(2), 1
    R4_GLOBAL_LOAD_B32   7, 6, 20, DSV41_TASK_TOK_INDICES
    R4_GLOBAL_LOAD_B32   8, 6, 20, DSV41_TASK_TOK_WEIGHTS

    ; weights of (expert, tile)
    R4_S_MOV_B32_LIT     68, 40960
    R4_S_MUL_I32         68, 47, 68
    R4_S_MUL_I32         70, 45, 31
    G1250_S_MUL_HI_U32   71, 45, 31
    GR_ADD64             70, 68, R_IMM(0)
    GR_ADD64             12, 70, 71             ; w1
    GR_ADD64             16, 70, 71             ; w3
    R4_S_MOV_B32_LIT     68, 2560
    R4_S_MUL_I32         68, 47, 68
    R4_S_MUL_I32         70, 45, 32
    G1250_S_MUL_HI_U32   71, 45, 32
    GR_ADD64             70, 68, R_IMM(0)
    GR_ADD64             14, 70, 71             ; w1s
    GR_ADD64             18, 70, 71             ; w3s
    R4_S_MOV_B32_LIT     56, DSV41_WMMA_SCALE_PERM

    ; Setup TDM 1D descriptor (D1 = s[80:87], D0[0] = s76 = 1, s88 = wave TDM LDS base)
    R4_S_MOV_B32         76, R_IMM(1)
    R4_S_MOV_B32_LIT     80, 0x00020000         ; TDM_DSIZE_B32 << 16
    R4_S_MOV_B32_LIT     81, (GR_SEG_DW << 16)  ; tensor_dim0 << 16
    R4_S_MOV_B32_LIT     82, 0x00010000         ; tensor_dim1 = 1
    R4_S_MOV_B32_LIT     83, (GR_SEG_DW << 16)  ; tile_dim0 << 16
    R4_S_MOV_B32         84, R_IMM(1)           ; tile_dim1 = 1
    R4_S_MOV_B32_LIT     85, GR_SEG_DW          ; stride = dim0 (NONZERO required.)
    R4_S_MOV_B32_LIT     86, 0x00010000         ; dim1_stride << 16 (NONZERO required.)
    R4_S_MOV_B32         87, R_IMM(0)

    R4_S_MOV_B32_LIT     68, GR_RING_B
    R4_S_MUL_I32         88, 3, 68
    R4_S_MOV_B32_LIT     68, L_TDM
    R4_S_ADD_CO_U32      88, 88, 68             ; s88 = L_TDM + wave * GR_RING_B

    R4_V_LSHLREV_B32_E32 5, R_IMM(4), 0         ; v5 = lane * 16
    R4_V_ADD_NC_U32_E32  V_WLDS, 88, 5          ; V_WLDS = s88 + lane * 16
    R4_V_LSHRREV_B32_E32 15, R_IMM(3), 0
    R4_V_LSHLREV_B32_E32 15, R_IMM(11), 15
    R4_V_MOV_B32_E32     9, R_IMM(19)
    R4_V_CMP_GT_U32_E32  R_IMM(20), 0
    R4_V_CNDMASK_B32_E32 9, R_VSRC(9), 0
    R4_V_LSHLREV_B32_E32 9, R_IMM(2), 9
    %assign _r 0
    %rep 16
        R4_V_MOV_B32_E32 (V_ACC + _r), R_IMM(0)
        %assign _r _r + 1
    %endrep
    R4_S_WAIT_LOADCNT    0                      ; v7, v8 ready
    GR_READ_ADDR         10, 36, 0, L_XS
    R4_S_MUL_I32         61, 43, R_IMM(5)
    R4_S_MOV_B32         42, R_IMM(0)
    R4_S_MOV_B32         40, R_IMM(0)
    R4_S_MOV_B32         41, R_IMM(0)
    R4_S_MOV_B32         58, R_IMM(1)           ; half 0: X LDS untouched, no pre-fill barrier

; ======================================================================== one half: 20 K-steps
.half:
%if GR_EARLY
    ; Launch first GR_NB W1 TDM segments RIGHT NOW, overlapping cold W1 HBM latency with GR_FILL.
    %assign _q 0
    %rep GR_NB
        GR_TDM_SEG       _q
        %assign _q _q + 1
    %endrep
%endif
%if GR_EARLY_WS
    ; Launch first GR_DSW W1S scale loads RIGHT NOW (v84..91 disjoint from GR_FILL v34..66.)
    %assign _j 0
    %rep GR_DSW
        GR_LOAD_WS       _j
        %assign _j _j + 1
    %endrep
%endif
    R4_S_MOV_B32         62, 3
.fill:
    R4_S_MOV_B32         63, R_IMM(0)
    %assign _i 0
    %rep 4
        R4_S_CMP_LT_U32      62, 61
        R4_S_CBRANCH_SCC0    .fill_last
        GR_FILL              _i
        R4_S_ADD_CO_U32      63, 63, R_IMM(1)
        %assign _i _i + 1
    %endrep
    R4_S_CMP_LT_U32      62, 61
    R4_S_CBRANCH_SCC0    .fill_last
    GR_LDS_FREE
%if GR_EARLY_WS
    R4_S_WAIT_LOADCNT    GR_DSW
%else
    R4_S_WAIT_LOADCNT    0
%endif
    %assign _i 0
    %rep 4
        R4_DS_STORE_B128     F_L(_i), F_D(_i), 0
        %assign _i _i + 1
    %endrep
    R4_S_WAIT_DSCNT      0
    R4_S_BRANCH          .fill
.fill_last:
    %assign _i 0
    %rep 3
        GR_FILL_XS           _i
        %assign _i _i + 1
    %endrep
%if !GR_EARLY
    %assign _q 0
    %rep GR_NB
        GR_TDM_SEG       _q
        %assign _q _q + 1
    %endrep
%endif
%if !GR_EARLY_WS
    ; Prefetch first GR_DSW scale words (tiny 32-bit loads, stay in flight during X store + barrier)
    %assign _j 0
    %rep GR_DSW
        GR_LOAD_WS       _j
        %assign _j _j + 1
    %endrep
%endif
    GR_LDS_FREE
    R4_S_WAIT_LOADCNT    GR_DSW                 ; X and XS are here; scales stay in flight
    %assign _i 0
    %rep 4
        R4_S_CMP_LT_U32      R_IMM(_i), 63
        R4_S_CBRANCH_SCC0    .fill_xs
        R4_DS_STORE_B128     F_L(_i), F_D(_i), 0
        %assign _i _i + 1
    %endrep
.fill_xs:
    %assign _i 0
    %rep 3
        GR_STORE_XS          _i
        %assign _i _i + 1
    %endrep
    R4_S_WAIT_DSCNT      0
    GR_BARRIER

    ; Prime seg 0 + X[0] + W[0] from LDS
    %assign _rt0 (GR_NSEG - 1)
    %if _rt0 > GR_NB - 1
        %assign _rt0 (GR_NB - 1)
    %endif
    G1250_S_WAIT_TENSORCNT _rt0
    GR_LOAD_X            0
    GR_LOAD_W_LDS        0

    %assign _j 0
    %rep 40
        %assign _seg (_j / GR_S)
        %assign _sub (_j % GR_S)
        R4_S_WAIT_DSCNT      0                  ; BOTH X[_j] and W[_j] are now 100% in VGPRs.
        %if _sub == GR_S - 1 && (_seg + GR_NB < GR_NSEG)
            ; All ds_loads from TDM slot (_seg % GR_NB) completed at s_wait_dscnt 0 above.
            GR_TDM_SEG       (_seg + GR_NB)
        %endif
        %if _j + 1 < 40
            GR_LOAD_X        (_j + 1)           ; overlap X[_j+1] LDS load with WMMA[_j]
            %if _sub + 1 < GR_S
                GR_LOAD_W_LDS (_j + 1)          ; seg _seg already in LDS -> overlap W[_j+1] too.
            %endif
        %endif
        %assign _fl (39 - _j)
        %if _fl > GR_DSW - 1
            %assign _fl (GR_DSW - 1)
        %endif
        R4_S_WAIT_LOADCNT    _fl
        R4_V_PERM_B32        (V_XS + (_j % GR_DX)), R_VSRC(V_XS + (_j % GR_DX)), R_VSRC(V_XS + (_j % GR_DX)), 56
        R4_V_PERM_B32        (V_WS + (_j % GR_DSW)), R_VSRC(V_WS + (_j % GR_DSW)), R_VSRC(V_WS + (_j % GR_DSW)), 56
        %assign _ac (V_ACC + 8 * (_j / 20))
        G1250_V_WMMA_SCALE_F32_16X16X128_FP8_FP4 _ac, (V_X + 16 * (_j % GR_DX)), (V_W + 8 * (_j & 1)), _ac, (V_XS + (_j % GR_DX)), (V_WS + (_j % GR_DSW))
%if !GR_NOWMMAWAIT
        G1250_WMMA_WAIT_VALU_MIXED
%endif
        %if _j + GR_DSW < 40
            GR_LOAD_WS       (_j + GR_DSW)
        %endif
        %if _j + 1 < 40 && _sub == GR_S - 1
            %assign _rtn (GR_NSEG - 1 - (_seg + 1))
            %if _rtn > GR_NB - 1
                %assign _rtn (GR_NB - 1)
            %endif
            G1250_S_WAIT_TENSORCNT _rtn         ; wait for seg _seg+1 in LDS (overlaps WMMA.)
            GR_LOAD_W_LDS    (_j + 1)
        %endif
        %assign _j _j + 1
    %endrep

%if GR_NOWMMAWAIT
    G1250_WMMA_WAIT_VALU_MIXED
%endif
    G1250_S_WAIT_TENSORCNT 0                    ; guarantee 0 open TDM loads before next half / epilogue
    R4_S_WAIT_DSCNT      0
    R4_S_CMP_EQ_U32      42, R_IMM(0)
    R4_S_CBRANCH_SCC0    .epilogue
    R4_S_MOV_B32         42, R_IMM(1)
    R4_S_MOV_B32_LIT     40, 2560
    R4_S_MOV_B32_LIT     41, 80
    R4_S_MOV_B32_LIT     68, 20480
    GR_ADD64             12, 68, R_IMM(0)
    GR_ADD64             16, 68, R_IMM(0)
    R4_S_MOV_B32_LIT     68, 1280
    GR_ADD64             14, 68, R_IMM(0)
    GR_ADD64             18, 68, R_IMM(0)
    R4_S_MOV_B32         58, R_IMM(0)           ; half 1: sync before overwriting half-0 X LDS
    R4_S_BRANCH          .half

; ======================================================================== SwiGLU, BF16, MXFP8, stores (identical to sweep.asm)
.epilogue:
    R4_S_MOV_B32         59, 36
    R4_S_MOV_B32         60, 37
    R4_S_MOV_B32         43, R_IMM(0)
%define E_A   (E + 0)
%define E_B   (E + 8)
%define E_C   (E + 16)
%define E_DA  (E + 24)
%define E_SA  (E + 32)
%define E_T   (E + 40)
%define E_K   (E + 50)
%if E_K + 6 > GR_VTOP
%error "epilogue registers"
%endif
    %assign _i 0
    %rep 3
        R4_V_XOR_B32_E32     (E_K + _i), R_IMM(_i + 1), 0
        R4_V_LSHLREV_B32_E32 (E_K + _i), R_IMM(2), (E_K + _i)
        %assign _i _i + 1
    %endrep
    R4_V_MOV_B32_E32     (E_K + 3), R_IMM(0)
    R4_V_MOV_B32_LIT     (E_K + 4), 0x00007F7F
    R4_S_LSHR_B32        46, 47, R_IMM(1)
    R4_S_AND_B32         47, 47, R_IMM(1)
    R4_S_LSHL_B32        68, 46, R_IMM(1)
    R4_S_ADD_CO_U32      68, 68, 47
    R4_S_MOV_B32         57, R_IMM(0)
    R4_S_CMP_EQ_U32      68, R_IMM(35)
    R4_S_CBRANCH_SCC0    .no_pad
    R4_S_MOV_B32_LIT     68, 576
    R4_S_CMP_EQ_U32      28, 68
    R4_S_CBRANCH_SCC0    .no_pad
    R4_S_AND_B32         57, 33, R_IMM(1)
.no_pad:

.task_out:
    R4_S_MOV_B32_LIT     64, DSV41_F32_POS_10
    R4_S_MOV_B32_LIT     65, DSV41_F32_NEG_10
    R4_S_MOV_B32_LIT     66, DSV41_F32_NEG_LOG2E
    R4_S_MOV_B32_LIT     67, DSV41_BF16_RND_BIAS
    R4_S_MOV_B32_LIT     68, DSV41_BF16_TRUNC_MASK
    R4_S_MOV_B32_LIT     69, DSV41_F32_ABS_MASK
    R4_S_MOV_B32_LIT     70, DSV41_F32_MXFP8_FLOOR
    R4_S_MOV_B32_LIT     71, DSV41_F32_INV_448
    R4_S_MOV_B32_LIT     72, DSV41_F32_MANT_MASK
    R4_S_MOV_B32_LIT     73, 254
    R4_S_MOV_B32_LIT     74, DSV41_F32_POS_448
    R4_S_MOV_B32_LIT     75, DSV41_F32_NEG_448
    %assign _i 0
    %rep 8
        GR_READLANE          76, 8, R_IMM(_i)
        GR_READLANE          77, 8, R_IMM(_i + 8)
        R4_V_MOV_B32_E32     (E_T + 1), 77
        R4_V_CMP_NE_U32_E32  R_IMM(0), 2
        R4_V_CNDMASK_B32_E32 (E_T + 0), 76, (E_T + 1)
        DSV41_CLAMPED_SWIGLU_WEIGHT_BF16 (V_ACC + _i), (V_ACC + 8 + _i), (E_T + 0), (E_T + 1), 64, 65, 66, 67, 68
        R4_V_AND_B32_E32     (E_A + _i), 69, (V_ACC + _i)
        G1250_V_MAX_NUM_F32_DPP (E_A + _i), (E_A + _i), (E_A + _i), 0x00B1
        G1250_V_MAX_NUM_F32_DPP (E_A + _i), (E_A + _i), (E_A + _i), 0x004E
        G1250_V_MAX_NUM_F32_DPP (E_A + _i), (E_A + _i), (E_A + _i), 0x0164
        G1250_V_MAX_NUM_F32_DPP (E_A + _i), (E_A + _i), (E_A + _i), 0x0168
        %assign _i _i + 1
    %endrep
    R4_S_MOV_B32_LIT     77, L_EPI
    R4_S_ADD_CO_U32      77, 77, 43
    R4_S_LSHL_B32        76, 3, R_IMM(6)
    R4_S_ADD_CO_U32      76, 76, 77
    R4_V_LSHLREV_B32_E32 (E_T + 2), R_IMM(5), 2
    R4_V_ADD_NC_U32_E32  (E_T + 0), 76, (E_T + 2)
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 78, S_VCC_LO
    R4_DS_STORE_B128     (E_T + 0), (E_A + 0), 0
    R4_DS_STORE_B128     (E_T + 0), (E_A + 4), 16
    R4_S_MOV_B32         S_EXEC_LO, 78
    R4_S_WAIT_DSCNT      0
    GR_BARRIER
    R4_S_XOR_B32         76, 3, R_IMM(1)
    R4_S_LSHL_B32        76, 76, R_IMM(6)
    R4_S_ADD_CO_U32      76, 76, 77
    R4_V_ADD_NC_U32_E32  (E_T + 0), 76, (E_T + 2)
    R4_DS_LOAD_B128      (E_B + 0), (E_T + 0), 0
    R4_DS_LOAD_B128      (E_B + 4), (E_T + 0), 16
    R4_S_WAIT_DSCNT      0

    R4_S_LSHL_B32        80, 60, R_IMM(4)
    R4_S_MUL_I32         76, 80, 29
    G1250_S_MUL_HI_U32   77, 80, 29
    R4_S_MUL_I32         78, 80, 30
    G1250_S_MUL_HI_U32   79, 80, 30
    R4_S_LSHL_B32        80, 46, R_IMM(5)
    R4_S_LSHL_B32        81, 47, R_IMM(4)
    R4_S_ADD_CO_U32      80, 80, 81
    GR_ADD64             76, 80, R_IMM(0)
    GR_ADD64             76, 22, 23
    GR_ADD64             78, 46, R_IMM(0)
    GR_ADD64             78, 24, 25
    R4_V_LSHLREV_B32_E32 (E_T + 8), R_IMM(3), 2
    %assign _i 0
    %rep 8
        R4_V_MAX_NUM_F32_E32 (E_A + _i), R_VSRC(E_A + _i), (E_B + _i)
        DSV41_MXFP8_QUANT_SCALE (E_A + _i), (E_C + _i), (E_T + 1), (E_T + 2), 70, 71, 72, 73
        R4_V_MUL_F32_E32     (E_T + 3), R_VSRC(E_T + 1), (V_ACC + _i)
        R4_V_MIN_NUM_F32_E32 (E_T + 3), 74, (E_T + 3)
        R4_V_MAX_NUM_F32_E32 (E_T + 3), 75, (E_T + 3)
        R4_DS_BPERMUTE_B32   (E_T + 4), (E_K + 0), (E_T + 3)
        R4_DS_BPERMUTE_B32   (E_T + 5), (E_K + 1), (E_T + 3)
        R4_DS_BPERMUTE_B32   (E_T + 6), (E_K + 2), (E_T + 3)
        R4_S_WAIT_DSCNT      0
        G1250_V_CVT_PK_FP8_F32_LO (E_B + _i), (E_T + 3), (E_T + 4)
        G1250_V_CVT_PK_FP8_F32_HI (E_B + _i), (E_T + 5), (E_T + 6)
        R4_V_ADD_NC_U32_E32  (E_T + 7), R_IMM(_i), (E_T + 8)
        R4_V_MUL_LO_U32      (E_DA + _i), R_VSRC(E_T + 7), 29
        R4_V_ADD_NC_U32_E32  (E_DA + _i), R_VSRC(E_DA + _i), 1
        R4_V_MUL_LO_U32      (E_SA + _i), R_VSRC(E_T + 7), 30
        %assign _i _i + 1
    %endrep

    R4_S_CMP_LT_U32      59, R_IMM(8)
    G1250_S_CSELECT_B32  80, 59, R_IMM(8)
    R4_S_SUB_CO_U32      81, 59, R_IMM(8)
    R4_S_CMP_LT_U32      59, R_IMM(8)
    G1250_S_CSELECT_B32  81, R_IMM(0), 81
%macro GR_ROWS 7
    R4_S_MOV_B32_LIT     S_EXEC_LO, %1
    %assign _i 0
    %rep 8
        R4_S_CMP_LT_U32      R_IMM(_i), 80
        R4_S_CBRANCH_SCC0    %%done
        R4_S_CMP_EQ_U32      81, R_IMM(_i)
        R4_S_CBRANCH_SCC0    %%same_%[_i]
        G1250_S_WAIT_XCNT    0
        R4_S_MOV_B32_LIT     S_EXEC_LO, ((%1) & 0xFFFF)
%%same_%[_i]:
        %2                   (%3 + _i), (%4 + (%5) * _i), %6, %7
        %assign _i _i + 1
    %endrep
%%done:
    G1250_S_WAIT_XCNT    0
%endmacro
    GR_ROWS              0x11111111, R4_GLOBAL_STORE_B32, E_DA, E_B, 1, 76, 0
    R4_S_CMP_EQ_U32      47, R_IMM(0)
    R4_S_CBRANCH_SCC0    .scales_done
    GR_ROWS              0x00010001, G1250_GLOBAL_STORE_B8, E_SA, E_C, 1, 78, 0
.scales_done:
    R4_S_CMP_EQ_U32      57, R_IMM(0)
    R4_S_CBRANCH_SCC1    .pad_done
    GR_ROWS              0x00010001, G1250_GLOBAL_STORE_B16, E_SA, (E_K + 4), 0, 78, 1
    R4_S_MOV_B32         S_EXEC_LO, R_NEG(1)
    R4_V_ADD_NC_U32_E32  (E_K + 5), R_VSRC(6), 0
    R4_V_SUB_NC_U32_E32  (E_K + 5), R_VSRC(E_K + 5), 0
    R4_V_SUB_NC_U32_E32  (E_K + 5), R_VSRC(E_K + 5), 1
    %assign _i 0
    %rep 8
        R4_V_ADD_NC_U32_E32  (E_DA + _i), R_VSRC(E_DA + _i), (E_K + 5)
        %assign _i _i + 1
    %endrep
    GR_ROWS              0xFFFFFFFF, R4_GLOBAL_STORE_B32, E_DA, (E_K + 3), 0, 76, 16
.pad_done:
    R4_S_MOV_B32         S_EXEC_LO, R_NEG(1)
.exit:
    R4_S_WAIT_STORECNT   0
    G1250_S_SENDMSG_DEALLOC_VGPRS
    R4_S_ENDPGM
_gr_end:
