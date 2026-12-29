; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; DeepSeek-V4.1-Flash TP4 Routed MoE Stage-2 (W4A8 Big-M, M > 96) — W7 b128-LDS Preload TDM Kernel (gfx1250)
;   - Exact 176-byte Dsv41MoeDnArgs ABI & exact dn_pack_tp4 W2/W2S layout (out_mode 0 & 2).
;   - Streams W2 (4 tiles x 5 K-steps = 20 KB per wave) via 1D tensor_load_to_lds into
;     per-wave LDS ring (DR_NB buffers x DR_S K-steps).
;   - Preloads all 20 K-steps of W2S (1,280 B contiguous per wave, 256B-aligned) via only
;     3 coalesced global loads (2x global_load_b128 + 1x global_load_b64 = 512 + 512 + 256 B)
;     issued during Stage A after MID loads (s_wait_loadcnt 3 before MID ds_store).
;   - After WG barrier: waits loadcnt 0, pre-permutes all 10 VGPRs once (10 v_perm_b32), and
;     stores to a per-wave 1,280 B LDS buffer (L_W2S = 12288, 10,240 B total, 0 bank conflicts).
;   - Inside the 20-step WMMA loop: zero global_load, zero s_wait_loadcnt, zero v_perm_b32.
;     Reads pre-permuted paired scales via 10 conflict-free ds_load_b32 (double-buffered in
;     V_WS[0..1]) using native MATRIX_SCALE_ROW0 (even steps) and MATRIX_SCALE_ROW1 (odd steps).
;   - DR_S=2, DR_NB=3 -> LDS = 71,680 B <= 81,920 B -> 4 WGs/CU = 32 waves/CU.
;   - DR_S=4, DR_NB=2 -> LDS = 88,064 B -> 3 WGs/CU with only 5 TDM ops.
;   - Mandatory v_nop emitted immediately after EVERY tensor_load_to_lds.
;
; Build knobs:
;   DR_S          : K-steps per TDM segment (1, 2, 4, or 5; divides 20)
;   DR_NB         : TDM ring buffers per wave (2..6)
;   DR_WTH        : W2 TDM cache flag (0x10 = TH_LOAD_NT, 0x00 = default)
;   DR_STH        : W2S scale global_load TH hint (0=cached RT, 1=TH_LOAD_NT, 4=TH_LOAD_NT_RT)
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
%define DR_STH 0
%endif
%ifndef DR_EARLY_TDM
%define DR_EARLY_TDM 1
%endif
%ifndef DR_NOWMMAWAIT
%define DR_NOWMMAWAIT 0
%endif

%if (DR_S != 1 && DR_S != 2 && DR_S != 4 && DR_S != 5) || (DR_NB < 2 || DR_NB > 6)
%error "DR_S must be 1, 2, 4, or 5; DR_NB in 2..6"
%endif

%define DR_SEG_B                (DR_S * 1024)
%define DR_SEG_DW               (DR_S * 256)
%define DR_RING_B               (DR_NB * DR_SEG_B)
%define DR_NSEG                 (20 / DR_S)
%define DR_W2S_B                1280

; ---- LDS Layout ----
;   0..11519       : MID FP8 (5 K-steps x 2304 B)
;   11520..11839   : MID scales (5 K-steps x 64 B, pre-permuted)
;   12288..22527   : W2S per-wave (8 waves x 1280 B = 10,240 B, 256B-aligned)
;   22528..end     : W2 per-wave TDM ring (8 waves x DR_NB x DR_S x 1024 B)
%define DN_BIG_ROW_STRIDE       144
%define DN_BIG_STEP_BYTES       2304
%define DN_BIG_SCALE_LDS_BASE   11520
%define L_W2S                   12288
%define L_TDM                   (L_W2S + 8 * DR_W2S_B)
%define DN_BIG_LDS_BYTES        ((L_TDM + 8 * DR_RING_B + 511) & ~511)
%if DN_BIG_LDS_BYTES > 327680
%error "LDS exceeds 320 KiB"
%endif

; ---- VGPR Layout (106 -> 112 VGPRs = 4 WGs/CU VGPR budget.) ----
;   v0..3 : lane, lane_row, lane_half, lane*16 | v4 : V_WSLDS (s89 + lane * 4, paired 128-B ds_load_b32 addr)
;   v5..6 : LDS A read addr, LDS sA read addr | v7 : sA[0] (and temp v_sc_lds during MID fill) | v8 : V_WLDS (s88 + lane * 16) | v9 : sA[1]
;   v10 : lane * 8 (global_load_b64 addr, then s89 + lane * 8 for ds_store_b64) | v11 : s89 + lane * 16 (ds_store_b128 addr)
;   v12..15: MID fill / epilogue scratch | v16..31: A[0] (16 VGPRs, even-aligned) | v32..47: W[0..1] (2 x 8 = 16 VGPRs, double-buffered, even-aligned)
;   v48..63: A[1] (16 VGPRs, even-aligned) | v64..95: Acc0..3 (32 F32 VGPRs)
;   v96..105: W2S preload buffer (2x b128 + 1x b64); v96..v97 reused as V_WS[0..1] in loop
%define V_WSLDS                 4
%define V_WLDS                  8
%define V_SA0                   7
%define V_SA1                   9
%define V_A0                    16
%define V_A1                    48
%define V_W                     32
%define V_WS                    96
%define DR_VTOP                 106
%define DN_BIG_VGPR_COUNT       ((DR_VTOP + 15) & ~15)

; Native gfx1250 FP8 x FP4 scaled WMMA reading B-scale from lanes 16..31 (MATRIX_SCALE_ROW1)
%macro G1250_V_WMMA_SCALE_F32_16X16X128_FP8_FP4_BROW1 6 ; vdst, vsrcA(16), vsrcB(8), vsrcC, vscaleA, vscaleB
    dd 0xCC350000
    dd (0x0A020100 | (((%6) & 0xFF) << 9) | ((%5) & 0xFF))
    dd (0xCC334000 | ((%1) & 0xFF))
    dd (0x04020100 | (((%4) & 0xFF) << 18) | (((%3) & 0xFF) << 9) | ((%2) & 0xFF))
%endmacro

; ds_store_b64 vaddr, vdata[0:1], offset16 (verified via llvm-mc -mcpu=gfx1250)
%macro R4_DS_STORE_B64 3 ; vaddr, vdata, offset16
    dd (0xD9340000 | ((%3) & 0xFFFF))
    dd ((((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro DR_LOAD_W64 4 ; vdst(2 regs), vaddr, saddr, offset
%if DR_STH == 0
    R4_GLOBAL_LOAD_B64   %1, %2, %3, %4
%else
    dd (0xEE054000 | ((%3) & 0x7F))
    dd (((DR_STH) << 20) | ((%1) & 0xFF))
    dd ((((%4) & 0xFFFFFF) << 8) | ((%2) & 0xFF))
%endif
%endmacro

%macro DR_LOAD_W128 4 ; vdst(4 regs), vaddr, saddr, offset
%if DR_STH == 0
    R4_GLOBAL_LOAD_B128  %1, %2, %3, %4
%else
    dd (0xEE05C000 | ((%3) & 0x7F))
    dd (((DR_STH) << 20) | ((%1) & 0xFF))
    dd ((((%4) & 0xFFFFFF) << 8) | ((%2) & 0xFF))
%endif
%endmacro

; Issue 1D TDM load for W2 segment %1 (0..DR_NSEG-1) into ring slot (%1 % DR_NB)
%macro DR_TDM_SEG 1
    %assign _ts_slot ((%1) % DR_NB)
    %if _ts_slot == 0
        R4_S_MOV_B32     77, 88
    %else
        R4_S_MOV_B32_LIT 72, (_ts_slot * DR_SEG_B)
        R4_S_ADD_CO_U32  77, 88, 72
    %endif
%if DR_S == 1 || DR_S == 5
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

; Paired conflict-free LDS scale load: pair p (0..9) -> V_WS[p & 1] (lanes 0..15=2p, 16..31=2p+1)
%macro DR_LOAD_WS_LDS_PAIR 1 ; pair 0..9
    R4_DS_LOAD_B32       (V_WS + ((%1) & 1)), V_WSLDS, ((%1) * 128)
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

    ; Stride guards: contiguous 1,280 B W2S requires w2_s_row_bytes == 20;
    ; DR_S in {2,4} contiguous 20 KB W2 requires w2_row_bytes == 320.
    R4_S_CMP_EQ_U32      29, R_IMM(20)
    R4_S_CBRANCH_SCC0    .early_exit
%if DR_S == 2 || DR_S == 4
    R4_S_MOV_B32_LIT     72, 320
    R4_S_CMP_EQ_U32      28, 72
    R4_S_CBRANCH_SCC0    .early_exit
%endif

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

    ; Launch background SMEM load for 16 output row indices s[48:63]
    R4_S_CMP_EQ_U32      27, R_IMM(DSV41_MOE_DN_OUT_ATOMIC_F32)
    R4_S_CBRANCH_SCC1    .load_tok_ids_bg
    G1250_S_LOAD_B512    48, 16, DSV41_TASK_PICK_INDICES
    R4_S_BRANCH          .bg_ids_issued
.load_tok_ids_bg:
    G1250_S_LOAD_B512    48, 16, DSV41_TASK_TOK_INDICES
.bg_ids_issued:

    ; Compute W2 subtile pointers + wave W2S base s[38:39] + LDS bases s88/s89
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
    R4_S_ADD_CO_U32      38, 14, 72                 ; s[38:39] = wave W2S base (256B-aligned, 1280B contiguous)
    R4_S_ADD_CO_CI_U32   39, 15, 73

    R4_S_LSHL_B32        70, 28, R_IMM(4)           ; 16 * w2_row_bytes
    R4_S_MOV_B32         36, 12
    R4_S_MOV_B32         37, 13
    R4_S_ADD_CO_U32      40, 36, 70
    R4_S_ADD_CO_CI_U32   41, 37, R_IMM(0)
    R4_S_ADD_CO_U32      44, 40, 70
    R4_S_ADD_CO_CI_U32   45, 41, R_IMM(0)
    R4_S_ADD_CO_U32      64, 44, 70
    R4_S_ADD_CO_CI_U32   65, 45, R_IMM(0)

    ; Setup TDM 1D descriptor (D0=s[76:79], D1=s[80:87], s88=W2 TDM base, s89=W2S LDS base)
    R4_S_MOV_B32         76, R_IMM(1)
    R4_S_MOV_B32_LIT     80, 0x00020000             ; TDM_DSIZE_B32 << 16
    R4_S_MOV_B32_LIT     81, (DR_SEG_DW << 16)
    R4_S_MOV_B32_LIT     82, 0x00010000             ; dim1 = 1
    R4_S_MOV_B32_LIT     83, (DR_SEG_DW << 16)
    R4_S_MOV_B32         84, R_IMM(1)
    R4_S_MOV_B32_LIT     85, DR_SEG_DW              ; stride = dim0 (NONZERO.)
    R4_S_MOV_B32_LIT     86, 0x00010000             ; dim1_stride << 16 (NONZERO.)
    R4_S_MOV_B32         87, R_IMM(0)

    R4_S_MOV_B32_LIT     72, DR_W2S_B
    R4_S_MUL_I32         89, 3, 72
    R4_S_MOV_B32_LIT     72, L_W2S
    R4_S_ADD_CO_U32      89, 89, 72                 ; s89 = L_W2S + wave * 1280

    R4_S_MOV_B32_LIT     72, DR_RING_B
    R4_S_MUL_I32         88, 3, 72
    R4_S_MOV_B32_LIT     72, L_TDM
    R4_S_ADD_CO_U32      88, 88, 72                 ; s88 = L_TDM + wave * DR_RING_B

%if DR_EARLY_TDM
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

    ; Launch only 3 coalesced wide W2S loads (512 + 512 + 256 = 1,280 B) AFTER MID loads.
    R4_V_LSHLREV_B32_E32 3,  R_IMM(4), 0            ; v3  = lane * 16
    R4_V_LSHLREV_B32_E32 10, R_IMM(3), 0            ; v10 = lane * 8
    DR_LOAD_W128         96,  3,  38, 0             ; W2S [0..511]
    DR_LOAD_W128         100, 3,  38, 512           ; W2S [512..1023]
    DR_LOAD_W64          104, 10, 38, 1024          ; W2S [1024..1279]

    ; Permanent K-loop lane offsets + V_WLDS + V_WSLDS + Acc zeroing (hidden under MID + W2S loads.)
    R4_V_ADD_NC_U32_E32  V_WLDS, 88, 3              ; V_WLDS  = s88 + lane * 16
    R4_V_ADD_NC_U32_E32  11, 89, 3                  ; v11     = s89 + lane * 16 (W2S b128 LDS store addr)
    R4_V_LSHLREV_B32_E32 4,  R_IMM(2), 0            ; v4      = lane * 4
    R4_V_ADD_NC_U32_E32  V_WSLDS, 89, 4             ; V_WSLDS = s89 + lane * 4 (paired 128-B ds_load_b32)
    R4_V_LSHLREV_B32_E32 6,  R_IMM(2), 1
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

    ; FIFO loadcnt: wait <= 3 -> all MID loads done, 3 W2S loads stay in flight across MID stores + barrier.
    R4_S_WAIT_LOADCNT    3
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

    ; Finish W2S preload: wait loadcnt 0, pre-permute all 10 VGPRs once, store to per-wave LDS.
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_NC_U32_E32  10, 89, 10                 ; v10 = s89 + lane * 8 (W2S b64 LDS store addr)
    %assign _r 96
    %rep 10
        R4_V_PERM_B32    _r, R_VSRC(_r), R_VSRC(_r), 32
        %assign _r _r + 1
    %endrep
    G1250_S_WAIT_ALU     0x0F9F                     ; depctr_va_vdst(0) before per-wave W2S ds_stores
    R4_DS_STORE_B128     11, 96,  0
    R4_DS_STORE_B128     11, 100, 512
    R4_DS_STORE_B64      10, 104, 1024

    ; ========================================================================
    ; Stage B: 20 WMMA steps — zero global_load, zero s_wait_loadcnt, zero v_perm_b32.
    ; ========================================================================
    %assign _rt0 (DR_NSEG - 1)
    %if _rt0 > DR_NB - 1
        %assign _rt0 (DR_NB - 1)
    %endif
    G1250_S_WAIT_TENSORCNT _rt0
    R4_S_WAIT_DSCNT      0                          ; W2S per-wave LDS stores 100% committed.
    DR_LOAD_A            0
    DR_LOAD_W_LDS        0
    DR_LOAD_WS_LDS_PAIR  0

    %assign _j 0
    %rep 20
        %assign _seg (_j / DR_S)
        %assign _sub (_j % DR_S)
        %assign _p   (_j / 2)
        %assign _odd (_j & 1)
        R4_S_WAIT_DSCNT      0                      ; A[_j], W[_j], and WS pair[_p] are 100% in VGPRs.
        %if _sub == DR_S - 1 && (_seg + DR_NB < DR_NSEG)
            DR_TDM_SEG       (_seg + DR_NB)         ; slot (_seg % DR_NB) ds_loads done -> refill.
        %endif
        %if _j + 1 < 20
            DR_LOAD_A        (_j + 1)               ; overlap A[_j+1] with WMMA[_j]
            %if _odd == 1
                DR_LOAD_WS_LDS_PAIR (_p + 1)        ; overlap next paired WS into other double-buffer.
            %endif
            %if _sub + 1 < DR_S
                DR_LOAD_W_LDS (_j + 1)              ; seg _seg already in LDS -> overlap W[_j+1] too.
            %endif
        %endif
        %if _odd == 0
            G1250_V_WMMA_SCALE_F32_16X16X128_FP8_FP4 (64 + 8 * (_j / 5)), V_A0, (V_W + 0), (64 + 8 * (_j / 5)), V_SA0, (V_WS + (_p & 1))
        %else
            G1250_V_WMMA_SCALE_F32_16X16X128_FP8_FP4_BROW1 (64 + 8 * (_j / 5)), V_A1, (V_W + 8), (64 + 8 * (_j / 5)), V_SA1, (V_WS + (_p & 1))
        %endif
%if !DR_NOWMMAWAIT
        G1250_WMMA_WAIT_VALU_MIXED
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
    G1250_S_WAIT_TENSORCNT 0

    ; ========================================================================
    ; Stage C: Epilogue — 4 Subtiles (64 Cols / Wave, Mode 0 & Mode 2)
    ; ========================================================================
    R4_S_WAIT_KMCNT      0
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
