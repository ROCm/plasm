; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; DeepSeek-V4.1-Flash TP4 Routed MoE Stage-2 (W4A8 Big-M, M > 96) — TDM-Ring Kernel (gfx1250)
;   - Exact 176-byte Dsv41MoeDnArgs ABI & exact dn_pack_tp4 W2 layout (out_mode 0 & 2).
;   - Streams W2 (4 tiles x 5 K-steps = 20 KB per wave) via 1D tensor_load_to_lds into
;     per-wave LDS ring (DR_NB buffers x DR_S K-steps).
;   - Issues initial DR_NB W2 TDM loads BEFORE cooperative MID fill (DR_EARLY_TDM=1),
;     hiding cold W2 HBM latency behind MID global loads + LDS stores + WG barrier.
;   - Drops VGPRs from 160/192 -> 112 VGPRs (4 WGs/CU = 32 waves/CU.) with double-buffered
;     V_W[0..1] and A[0..1], zero unclosed TDM dummies, and explicit s_wait_tensorcnt 0.
;
; Build knobs:
;   DR_S          : K-steps per TDM segment (1, 2, 4, or 5; divides 20)
;   DR_NB         : TDM ring buffers per wave (2..6)
;   DR_WTH        : TDM cache flag (0x10 = TDM_FLAG_TH_NT, 0x00 = TDM_FLAG_DEFAULT)
;   DR_STH        : scale global_load_b32 TH hint (0=RT, 1=TH_LOAD_NT, 4=TH_LOAD_NT_RT)
;   DR_EARLY_TDM  : 1 = launch initial W2 TDM BEFORE MID loads; 0 = before barrier
;   DR_NOWMMAWAIT : 1 = omit inner v_nopx4 (keep once after K-loop); 0 = keep inner waits

bits 64
%include "dsv41_w4a8_isa.inc"
%include "dsv41_moe_abi.inc"

%ifndef DR_S
%define DR_S 2
%endif
%ifndef DR_NB
%define DR_NB 3
%endif
%ifndef DR_WTH
%define DR_WTH TDM_FLAG_TH_NT
%endif
%ifndef DR_STH
%define DR_STH 4
%endif
%ifndef DR_EARLY_TDM
%define DR_EARLY_TDM 1
%endif
%ifndef DR_NOWMMAWAIT
%define DR_NOWMMAWAIT 1
%endif

%if (DR_S != 1 && DR_S != 2 && DR_S != 4 && DR_S != 5) || (DR_NB < 2 || DR_NB > 6)
%error "DR_S must be 1, 2, 4, or 5; DR_NB in 2..6"
%endif

%define DR_SEG_B                (DR_S * 1024)
%define DR_SEG_DW               (DR_S * 256)
%define DR_RING_B               (DR_NB * DR_SEG_B)
%define DR_NSEG                 (20 / DR_S)
%define DR_DSW                  8

%define DN_BIG_ROW_STRIDE       144
%define DN_BIG_STEP_BYTES       2304
%define DN_BIG_SCALE_LDS_BASE   11520
%define L_TDM                   12288
%define DN_BIG_LDS_BYTES        ((L_TDM + 8 * DR_RING_B + 511) & ~511)
%if DN_BIG_LDS_BYTES > 327680
%error "LDS exceeds 320 KiB"
%endif

; ---- VGPR Layout (104 -> 112 VGPRs = 4 WGs/CU = 32 waves/CU.)
;   v0..6  : lane, lane_row, lane_half, lane*16, lane_row*4, LDS A read, LDS sA read
;   v7     : sA[0] (and temp v_sc_lds during MID fill)
;   v8     : V_WLDS (wave TDM base + lane * 16)
;   v9     : sA[1]
;   v12..15: MID fill / epilogue scratch
;   v16..31: A[0] (16 VGPRs, even-aligned)
;   v32..47: W[0..1] (2 x 8 = 16 VGPRs, double-buffered, even-aligned.)
;   v48..63: A[1] (16 VGPRs, even-aligned)
;   v64..95: Acc0..3 (32 F32 VGPRs)
;   v96..103: V_WS[0..7] (8 VGPRs)
%define V_WLDS                  8
%define V_SA0                   7
%define V_SA1                   9
%define V_A0                    16
%define V_A1                    48
%define V_W                     32
%define V_WS                    96
%define DR_VTOP                 104
%define DN_BIG_VGPR_COUNT       ((DR_VTOP + 15) & ~15)

%macro DR_LOAD_W32 4 ; vdst, vaddr, saddr, offset
%if DR_STH == 0
    R4_GLOBAL_LOAD_B32   %1, %2, %3, %4
%else
    dd (0xEE050000 | ((%3) & 0x7F))
    dd (((DR_STH) << 20) | ((%1) & 0xFF))
    dd ((((%4) & 0xFFFFFF) << 8) | ((%2) & 0xFF))
%endif
%endmacro

%macro DR_LOAD_WS 1 ; step 0..19
    %assign _sw_sl ((%1) % DR_DSW)
    %assign _sw_wt ((%1) / 5)
    %assign _sw_wk ((%1) % 5)
    %if _sw_wt == 3
        %assign _sw_sb 66
    %else
        %assign _sw_sb (38 + 4 * _sw_wt)
    %endif
    DR_LOAD_W32          (V_WS + _sw_sl), 4, _sw_sb, (_sw_wk * 64)
%endmacro

; Issue 1D TDM load for W2 segment %1 (0..DR_NSEG-1) into ring slot (%1 % DR_NB)
; Uses s[76:79]=D0, s[80:87]=D1, s88=wave_tdm_base, clobbers s72.
%macro DR_TDM_SEG 1
    %assign _ts_slot ((%1) % DR_NB)
    %if _ts_slot == 0
        R4_S_MOV_B32     77, 88
    %else
        R4_S_MOV_B32_LIT 72, (_ts_slot * DR_SEG_B)
        R4_S_ADD_CO_U32  77, 88, 72
    %endif
%if DR_S == 1 || DR_S == 5
    ; Works for ANY w2_row_bytes using subtile pointers s36/40/44/64.
    %assign _ts_wt (((%1) * DR_S) / 5)
    %assign _ts_wk (((%1) * DR_S) % 5)
    %if _ts_wt == 3
        %assign _ts_wb 64
    %else
        %assign _ts_wb (36 + 4 * _ts_wt)
    %endif
    %assign _ts_off (_ts_wk * 1024)
%else
    ; Contiguous 20 KB W2 slice from sub0 (s[36:37]) when w2_row_bytes == 320
    %assign _ts_wb  36
    %assign _ts_off ((%1) * DR_SEG_B)
%endif
    %if _ts_off == 0
        R4_S_MOV_B32     78, _ts_wb
        R4_S_MOV_B32     79, (_ts_wb + 1)
    %else
        R4_S_MOV_B32_LIT 72, _ts_off
        R4_S_ADD_CO_U32  78, _ts_wb, 72
        R4_S_ADD_CO_CI_U32 79, (_ts_wb + 1), R_IMM(0)
    %endif
    R4_S_MOV_B32_LIT     72, 0x80000000
    R4_S_OR_B32          79, 79, 72
    G1250_TENSOR_LOAD_TO_LDS 76, 80, DR_WTH
    R4_V_NOP
%endmacro

%macro DR_LOAD_W_LDS 1 ; step 0..19 -> V_W[(%1)&1][0..7]
    %assign _lw_seg  ((%1) / DR_S)
    %assign _lw_sub  ((%1) % DR_S)
    %assign _lw_slot (_lw_seg % DR_NB)
    %assign _lw_boff ((_lw_slot * DR_S + _lw_sub) * 1024)
    %assign _lw_vd   (V_W + 8 * ((%1) & 1))
    R4_DS_LOAD_B128      (_lw_vd + 0), V_WLDS, (_lw_boff + 0)
    R4_DS_LOAD_B128      (_lw_vd + 4), V_WLDS, (_lw_boff + 512)
%endmacro

%macro DR_LOAD_A 1 ; step 0..19 -> A[(%1)&1]
    %if ((%1) & 1) == 0
        %assign _la_v V_A0
        %assign _la_c V_SA0
    %else
        %assign _la_v V_A1
        %assign _la_c V_SA1
    %endif
    %assign _la_k ((%1) % 5)
    DS_LOAD_B128         (_la_v + 0),  5, (_la_k * DN_BIG_STEP_BYTES + 0)
    DS_LOAD_B128         (_la_v + 4),  5, (_la_k * DN_BIG_STEP_BYTES + 64)
    DS_LOAD_B128         (_la_v + 8),  5, (_la_k * DN_BIG_STEP_BYTES + 32)
    DS_LOAD_B128         (_la_v + 12), 5, (_la_k * DN_BIG_STEP_BYTES + 96)
    R4_DS_LOAD_B32       _la_c, 6, (DN_BIG_SCALE_LDS_BASE + _la_k * 64)
%endmacro

DSV41_GFX1250_KDESC DSV41_DN_KERNARG_SIZE, DN_BIG_LDS_BYTES, DN_BIG_VGPR_COUNT, _dn_tdm_start, _dn_tdm_end

_dn_tdm_start:
    G1250_ENTRY_PREFETCH_SE 80
    R4_S_MOV_B32         2, S_TTMP9

    R4_S_LOAD_B256       8,  0, 0x00                ; mid_fp8, mid_scale, w2_fp4, w2_scale
    R4_S_LOAD_B256       16, 0, 0x20                ; task_list, out_ptr, n_tasks, H, I_local, mid_k_stride
    R4_S_LOAD_B128       24, 0, 0x40                ; mid_s_stride, exp_w_stride, exp_s_stride, out_mode
    R4_S_LOAD_B128       28, 0, 0x50                ; w2_row_bytes, w2_s_row_bytes, n_tasks_ptr
    G1250_S_WAIT_XCNT    0
    R4_S_WAIT_KMCNT      0

    R4_V_READFIRSTLANE_B32 3, 0
    R4_S_LSHR_B32        3, 3, R_IMM(5)             ; s3 = wave_id (0..7)
    R4_V_AND_B32_E32     0, R_IMM(31), 0            ; v0 = lane_id (0..31)

    ; out_mode guard (0 or 2)
    R4_S_CMP_EQ_U32      27, R_IMM(DSV41_MOE_DN_OUT_PICK_F32)
    R4_S_CBRANCH_SCC1    .mode_ok
    R4_S_CMP_EQ_U32      27, R_IMM(DSV41_MOE_DN_OUT_ATOMIC_F32)
    R4_S_CBRANCH_SCC0    .early_exit
.mode_ok:
    G1250_S_CMP_EQ_U64_ZERO 30
    R4_S_CBRANCH_SCC1    .ntasks_ready
    G1250_S_LOAD_B32_DEV 20, 30, 0x0
    R4_S_WAIT_KMCNT      0
.ntasks_ready:
    R4_S_CMP_EQ_U32      20, R_NEG(1)
    R4_S_CBRANCH_SCC1    .early_exit
    R4_S_CMP_EQ_U32      20, R_IMM(0)
    R4_S_CBRANCH_SCC1    .early_exit

    R4_S_LSHR_B32        32, 21, R_IMM(9)           ; n_wgs_per_task = H >> 9
    R4_S_CMP_EQ_U32      32, R_IMM(0)
    R4_S_CBRANCH_SCC1    .early_exit

    R4_S_CMP_EQ_U32      32, R_IMM(10)
    R4_S_CBRANCH_SCC0    .div_general
    R4_S_MOV_B32_LIT     72, 0xCCCCCCCD
    G1250_S_MUL_HI_U32   30, 2, 72
    R4_S_LSHR_B32        30, 30, R_IMM(3)
    R4_S_MUL_I32         72, 30, 32
    R4_S_SUB_CO_U32      31, 2, 72
    R4_S_BRANCH          .div_done
.div_general:
    R4_S_MOV_B32         30, R_IMM(0)
    R4_S_MOV_B32         31, 2
.div_lp:
    R4_S_CMP_LT_U32      31, 32
    R4_S_CBRANCH_SCC1    .div_done
    R4_S_SUB_CO_U32      31, 31, 32
    R4_S_ADD_CO_U32      30, 30, R_IMM(1)
    R4_S_BRANCH          .div_lp
.div_done:

    R4_S_CMP_LT_U32      30, 20
    R4_S_CBRANCH_SCC0    .early_exit

    ; Advance task_list ptr s[16:17]
    R4_S_MOV_B32_LIT     72, DSV41_TASK_SIZE
    R4_S_MUL_I32         73, 30, 72
    G1250_S_MUL_HI_U32   74, 30, 72
    R4_S_ADD_CO_U32      16, 16, 73
    R4_S_ADD_CO_CI_U32   17, 17, 74

    R4_S_LOAD_B128       72, 16, DSV41_TASK_EXPERT_ID
    R4_S_WAIT_KMCNT      0
    R4_S_MOV_B32         33, 72                     ; expert_id
    R4_S_MOV_B32         34, 73                     ; n_toks
    R4_S_MOV_B32         35, 74                     ; slot_id

    R4_S_CMP_EQ_U32      34, R_IMM(0)
    R4_S_CBRANCH_SCC1    .early_exit

    ; Launch background SMEM load for 16 output row indices s[48:63] (hidden behind Stage A+B.)
    R4_S_CMP_EQ_U32      27, R_IMM(DSV41_MOE_DN_OUT_ATOMIC_F32)
    R4_S_CBRANCH_SCC1    .load_tok_ids_bg
    G1250_S_LOAD_B512    48, 16, DSV41_TASK_PICK_INDICES
    R4_S_BRANCH          .bg_ids_issued
.load_tok_ids_bg:
    G1250_S_LOAD_B512    48, 16, DSV41_TASK_TOK_INDICES
.bg_ids_issued:

    ; Compute W2 subtile pointers + TDM descriptor RIGHT AWAY so cold W2 TDM starts FIRST.
    R4_S_LSHL_B32        69, 31, R_IMM(9)
    R4_S_LSHL_B32        72, 3,  R_IMM(6)
    R4_S_ADD_CO_U32      69, 69, 72                 ; n_base

    R4_S_MUL_I32         72, 33, 25
    G1250_S_MUL_HI_U32   73, 33, 25
    R4_S_MUL_I32         74, 69, 28
    R4_S_ADD_CO_U32      72, 72, 74
    R4_S_ADD_CO_CI_U32   73, 73, R_IMM(0)
    R4_S_ADD_CO_U32      12, 12, 72
    R4_S_ADD_CO_CI_U32   13, 13, 73

    R4_S_MUL_I32         72, 33, 26
    G1250_S_MUL_HI_U32   73, 33, 26
    R4_S_MUL_I32         74, 69, 29
    R4_S_ADD_CO_U32      72, 72, 74
    R4_S_ADD_CO_CI_U32   73, 73, R_IMM(0)
    R4_S_ADD_CO_U32      14, 14, 72
    R4_S_ADD_CO_CI_U32   15, 15, 73

    R4_S_LSHL_B32        70, 28, R_IMM(4)           ; 16 * w2_row_bytes
    R4_S_LSHL_B32        71, 29, R_IMM(4)           ; 16 * w2_s_row_bytes
    R4_S_MOV_B32         36, 12
    R4_S_MOV_B32         37, 13
    R4_S_MOV_B32         38, 14
    R4_S_MOV_B32         39, 15
    R4_S_ADD_CO_U32      40, 36, 70
    R4_S_ADD_CO_CI_U32   41, 37, R_IMM(0)
    R4_S_ADD_CO_U32      42, 38, 71
    R4_S_ADD_CO_CI_U32   43, 39, R_IMM(0)
    R4_S_ADD_CO_U32      44, 40, 70
    R4_S_ADD_CO_CI_U32   45, 41, R_IMM(0)
    R4_S_ADD_CO_U32      46, 42, 71
    R4_S_ADD_CO_CI_U32   47, 43, R_IMM(0)
    R4_S_ADD_CO_U32      64, 44, 70
    R4_S_ADD_CO_CI_U32   65, 45, R_IMM(0)
    R4_S_ADD_CO_U32      66, 46, 71
    R4_S_ADD_CO_CI_U32   67, 47, R_IMM(0)

    ; Setup TDM 1D descriptor (D0=s[76:79], D1=s[80:87], s88=wave TDM LDS base)
    R4_S_MOV_B32         76, R_IMM(1)
    R4_S_MOV_B32_LIT     80, 0x00020000             ; TDM_DSIZE_B32 << 16
    R4_S_MOV_B32_LIT     81, (DR_SEG_DW << 16)
    R4_S_MOV_B32_LIT     82, 0x00010000             ; dim1 = 1
    R4_S_MOV_B32_LIT     83, (DR_SEG_DW << 16)
    R4_S_MOV_B32         84, R_IMM(1)
    R4_S_MOV_B32_LIT     85, DR_SEG_DW              ; stride = dim0 (NONZERO.)
    R4_S_MOV_B32_LIT     86, 0x00010000             ; dim1_stride << 16 (NONZERO.)
    R4_S_MOV_B32         87, R_IMM(0)
    R4_S_MOV_B32_LIT     72, DR_RING_B
    R4_S_MUL_I32         88, 3, 72
    R4_S_MOV_B32_LIT     72, L_TDM
    R4_S_ADD_CO_U32      88, 88, 72                 ; s88 = L_TDM + wave * DR_RING_B

%if DR_EARLY_TDM
    ; Launch first min(DR_NB, DR_NSEG) W2 TDM segments RIGHT NOW, BEFORE MID fill.
    %assign _ninit DR_NB
    %if _ninit > DR_NSEG
        %assign _ninit DR_NSEG
    %endif
    %assign _q 0
    %rep _ninit
        DR_TDM_SEG       _q
        %assign _q _q + 1
    %endrep
%endif

    ; ========================================================================
    ; Stage A: Cooperative 8-Wave Load of ALL 16x640 MID + 16x20 MID_scale
    ; ========================================================================
    R4_V_AND_B32_E32     1, R_IMM(15), 0
    R4_V_LSHRREV_B32_E32 2, R_IMM(4), 0
    R4_S_AND_B32         4, 3, R_IMM(3)
    R4_S_LSHR_B32        5, 3, R_IMM(2)

    R4_S_LSHL_B32        72, 35, R_IMM(4)
    R4_S_MUL_I32         73, 72, 23
    G1250_S_MUL_HI_U32   74, 72, 23
    R4_S_ADD_CO_U32      8,  8,  73
    R4_S_ADD_CO_CI_U32   9,  9,  74
    R4_S_MUL_I32         73, 72, 24
    G1250_S_MUL_HI_U32   74, 72, 24
    R4_S_ADD_CO_U32      10, 10, 73
    R4_S_ADD_CO_CI_U32   11, 11, 74

    R4_S_SUB_CO_U32      72, 34, R_IMM(1)
    R4_S_LSHL_B32        73, 4,  R_IMM(2)
    R4_V_LSHRREV_B32_E32 28, R_IMM(3), 0
    R4_V_ADD_NC_U32_E32  28, 73, 28
    R4_V_MOV_B32_E32     29, 72
    R4_V_CMP_LT_U32_E32  72, 28
    R4_V_CNDMASK_B32_E32 29, R_VSRC(28), 29
    R4_V_AND_B32_E32     30, R_IMM(7), 0
    R4_V_LSHLREV_B32_E32 30, R_IMM(4), 30

    R4_S_LSHL_B32        74, 5, R_IMM(7)
    R4_V_MUL_LO_U32      13, R_VSRC(29), 23
    R4_V_ADD_NC_U32_E32  13, R_VSRC(13), 30
    R4_V_ADD_NC_U32_E32  13, 74, 13

    R4_S_MOV_B32_LIT     74, DN_BIG_ROW_STRIDE
    R4_V_MUL_LO_U32      14, R_VSRC(28), 74
    R4_V_ADD_NC_U32_E32  14, R_VSRC(14), 30
    R4_S_MOV_B32_LIT     75, DN_BIG_STEP_BYTES
    R4_S_MUL_I32         75, 5, 75
    R4_V_ADD_NC_U32_E32  14, 75, 14

    R4_GLOBAL_LOAD_B128  16, 13, 8, 0
    R4_GLOBAL_LOAD_B128  20, 13, 8, 256

    R4_S_CMP_LT_U32      3, R_IMM(4)
    R4_S_CBRANCH_SCC0    .mid_load_scales
    R4_GLOBAL_LOAD_B128  24, 13, 8, 512
    R4_S_BRANCH          .mid_loads_issued
.mid_load_scales:
    R4_S_CMP_LT_U32      3, R_IMM(7)
    R4_S_CBRANCH_SCC0    .mid_loads_issued
    R4_V_MOV_B32_E32     29, 72
    R4_V_CMP_LT_U32_E32  72, 1
    R4_V_CNDMASK_B32_E32 29, R_VSRC(1), 29
    R4_S_LSHL_B32        73, 4, R_IMM(1)
    R4_V_ADD_NC_U32_E32  30, 73, 2
    R4_V_MOV_B32_E32     31, R_IMM(4)
    R4_V_CMP_LT_U32_E32  R_IMM(4), 30
    R4_V_CNDMASK_B32_E32 31, R_VSRC(30), 31
    R4_V_LSHLREV_B32_E32 31, R_IMM(2), 31
    R4_V_MUL_LO_U32      15, R_VSRC(29), 24
    R4_V_ADD_NC_U32_E32  15, R_VSRC(15), 31
    R4_V_LSHLREV_B32_E32 7,  R_IMM(6), 30
    R4_V_LSHLREV_B32_E32 31, R_IMM(2), 1
    R4_V_ADD_NC_U32_E32  7,  R_VSRC(7), 31
    R4_GLOBAL_LOAD_B32   12, 15, 10, 0
.mid_loads_issued:

    ; Permanent K-loop lane offsets + V_WLDS + Acc zeroing (hidden under MID loads.)
    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 0
    R4_V_ADD_NC_U32_E32  V_WLDS, 88, 3              ; V_WLDS = s88 + lane * 16
    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 1
    R4_V_LSHLREV_B32_E32 6, R_IMM(2), 1
    R4_S_MOV_B32_LIT     74, DN_BIG_ROW_STRIDE
    R4_V_MUL_LO_U32      5, R_VSRC(1), 74
    R4_V_LSHLREV_B32_E32 28, R_IMM(4), 2
    R4_V_ADD_NC_U32_E32  5, R_VSRC(5), 28
    R4_S_MOV_B32_LIT     32, DSV41_WMMA_SCALE_PERM

    %assign _r 64
    %rep 32
        R4_V_MOV_B32_E32 _r, R_IMM(0)
        %assign _r _r + 1
    %endrep

    ; Prefetch first DR_DSW scale words AFTER MID loads (FIFO loadcnt: wait DR_DSW -> MID done, scales in flight.)
    %assign _j 0
    %rep DR_DSW
        DR_LOAD_WS       _j
        %assign _j _j + 1
    %endrep

    R4_S_WAIT_LOADCNT    DR_DSW
    DS_STORE_B128        14, 16, 0
    DS_STORE_B128        14, 20, (2 * DN_BIG_STEP_BYTES)
    R4_S_CMP_LT_U32      3, R_IMM(4)
    R4_S_CBRANCH_SCC0    .mid_store_scales
    DS_STORE_B128        14, 24, (4 * DN_BIG_STEP_BYTES)
    R4_S_BRANCH          .mid_stored
.mid_store_scales:
    R4_S_CMP_LT_U32      3, R_IMM(7)
    R4_S_CBRANCH_SCC0    .mid_stored
    R4_V_PERM_B32        12, R_VSRC(12), R_VSRC(12), 32
    R4_DS_STORE_B32      7, 12, DN_BIG_SCALE_LDS_BASE
.mid_stored:

%if !DR_EARLY_TDM
    %assign _ninit DR_NB
    %if _ninit > DR_NSEG
        %assign _ninit DR_NSEG
    %endif
    %assign _q 0
    %rep _ninit
        DR_TDM_SEG       _q
        %assign _q _q + 1
    %endrep
%endif

    R4_S_WAIT_DSCNT      0
    G1250_S_BARRIER_SIGNAL -1
    G1250_S_BARRIER_WAIT   -1

    ; ========================================================================
    ; Stage B: 20 WMMA steps (4 tiles x 5 K-steps) with TDM-ring W2 + double-buffered A & W
    ; ========================================================================
    %assign _rt0 (DR_NSEG - 1)
    %if _rt0 > DR_NB - 1
        %assign _rt0 (DR_NB - 1)
    %endif
    G1250_S_WAIT_TENSORCNT _rt0
    DR_LOAD_A            0
    DR_LOAD_W_LDS        0

    %assign _j 0
    %rep 20
        %assign _seg (_j / DR_S)
        %assign _sub (_j % DR_S)
        R4_S_WAIT_DSCNT      0                      ; A[_j] and W[_j] are 100% in VGPRs.
        %if _sub == DR_S - 1 && (_seg + DR_NB < DR_NSEG)
            DR_TDM_SEG       (_seg + DR_NB)         ; slot (_seg % DR_NB) ds_loads done -> refill.
        %endif
        %if _j + 1 < 20
            DR_LOAD_A        (_j + 1)               ; overlap A[_j+1] with WMMA[_j]
            %if _sub + 1 < DR_S
                DR_LOAD_W_LDS (_j + 1)              ; seg _seg already in LDS -> overlap W[_j+1] too.
            %endif
        %endif
        %assign _fl (19 - _j)
        %if _fl > DR_DSW - 1
            %assign _fl (DR_DSW - 1)
        %endif
        R4_S_WAIT_LOADCNT    _fl
        R4_V_PERM_B32        (V_WS + (_j % DR_DSW)), R_VSRC(V_WS + (_j % DR_DSW)), R_VSRC(V_WS + (_j % DR_DSW)), 32
        %if (_j & 1) == 0
            %assign _av V_A0
            %assign _ac V_SA0
        %else
            %assign _av V_A1
            %assign _ac V_SA1
        %endif
        G1250_V_WMMA_SCALE_F32_16X16X128_FP8_FP4 (64 + 8 * (_j / 5)), _av, (V_W + 8 * (_j & 1)), (64 + 8 * (_j / 5)), _ac, (V_WS + (_j % DR_DSW))
%if !DR_NOWMMAWAIT
        G1250_WMMA_WAIT_VALU_MIXED
%endif
        %if _j + DR_DSW < 20
            DR_LOAD_WS       (_j + DR_DSW)
        %endif
        %if _j + 1 < 20 && _sub == DR_S - 1
            %assign _rtn (DR_NSEG - 1 - (_seg + 1))
            %if _rtn > DR_NB - 1
                %assign _rtn (DR_NB - 1)
            %endif
            G1250_S_WAIT_TENSORCNT _rtn
            DR_LOAD_W_LDS    (_j + 1)
        %endif
        %assign _j _j + 1
    %endrep

%if DR_NOWMMAWAIT
    G1250_WMMA_WAIT_VALU_MIXED
%endif
    G1250_S_WAIT_TENSORCNT 0                        ; guarantee 0 open TDM loads before epilogue.

    ; ========================================================================
    ; Stage C: Epilogue — 4 Subtiles (64 Cols / Wave, Mode 0 & Mode 2)
    ; ========================================================================
    R4_S_WAIT_KMCNT      0                          ; s[48:63] row indices ready
    R4_V_ADD_NC_U32_E32  12, 69, 1
    R4_S_CMP_LT_U32      34, R_IMM(8)
    G1250_S_CSELECT_B32  68, 34, R_IMM(8)
    R4_S_SUB_CO_U32      70, 34, R_IMM(8)
    R4_S_CMP_LT_U32      34, R_IMM(8)
    G1250_S_CSELECT_B32  70, R_IMM(0), 70
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 2

%macro DR_EP_ROWS 1
    %assign _i 0
    %rep 8
        %if _i > 0
            R4_S_CMP_LT_U32      R_IMM(_i), 68
            R4_S_CBRANCH_SCC0    .dn_done
        %endif
        R4_S_CMP_EQ_U32      70, R_IMM(_i)
        R4_S_CBRANCH_SCC0    %%same_%[_i]
        %if _i > 0
            G1250_S_WAIT_XCNT    0
        %endif
        R4_S_MOV_B32_LIT     S_EXEC_LO, 0x0000FFFF
%%same_%[_i]:
        R4_V_MOV_B32_E32     15, (48 + _i)
        R4_V_CNDMASK_B32_E32 15, (56 + _i), 15
        R4_V_MUL_LO_U32      (16 + _i), R_VSRC(15), 21
        R4_V_ADD_NC_U32_E32  (16 + _i), R_VSRC(16 + _i), 12
        R4_V_LSHLREV_B32_E32 (16 + _i), R_IMM(2), (16 + _i)
        %1                   (16 + _i), (64 + _i), 18, 0
        %1                   (16 + _i), (72 + _i), 18, 64
        %1                   (16 + _i), (80 + _i), 18, 128
        %1                   (16 + _i), (88 + _i), 18, 192
        %assign _i _i + 1
    %endrep
%endmacro

    R4_S_CMP_EQ_U32      27, R_IMM(DSV41_MOE_DN_OUT_ATOMIC_F32)
    R4_S_CBRANCH_SCC1    .ep_mode2_opt
    DR_EP_ROWS           R4_GLOBAL_STORE_B32
    R4_S_BRANCH          .dn_done
.ep_mode2_opt:
    DR_EP_ROWS           G1250_GLOBAL_ATOMIC_ADD_F32_DEV

.dn_done:
    R4_S_WAIT_STORECNT   0
.early_exit:
    G1250_S_SENDMSG_DEALLOC_VGPRS
    R4_S_ENDPGM
_dn_tdm_end:
