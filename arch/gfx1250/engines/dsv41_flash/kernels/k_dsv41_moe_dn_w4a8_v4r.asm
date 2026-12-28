; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; k_dsv41_moe_dn_w4a8_v4r.asm
; DeepSeek-V4.1-Flash TP4 Routed MoE Stage-2 (W4A8 Big-M, M = 385..1024, gfx1250)
;   - 24-32 waves/CU (block = 256, 8 waves/WG, VGPR = 112) multi-task W2-reusing TDM kernel.
;   - Exact 176-byte Dsv41MoeDnArgs ABI & exact dn_pack_tp4 W2/W2S layout (out_mode 0 & 2).
;   - Same grid as v4_b128 (n_tasks_bound * (H/512) * 256).
;   - Claims up to DR_RT (1, 2, or 4) consecutive same-expert tasks via 1-load TASK_WINDOW
;     look-back; non-leader WGs exit uniformly before touching LDS or weights.
;   - Single-task WGs (nr == 1) execute the exact v4_b128 4-tile single-pass path with zero
;     extra overhead. Multi-task WGs (nr >= 2) load W2 (TDM) and W2S (3 coalesced global loads
;     -> per-wave LDS) ONCE and reuse across all nr tasks, flushing each 16-col output tile
;     as its 5 K-steps finish so VGPR count stays <= 112 (24-32 waves/CU).
;   - Mandatory v_nop emitted immediately after EVERY tensor_load_to_lds.
;   - Zero VALU/VMEM/LDS/WMMA hazards (g1250_alu_hazards.py clean).
;
; Build knobs:
;   DR_RT         : max consecutive same-expert tasks per WG (1, 2, or 4; default 2)
;   DR_S          : K-steps per TDM segment (2, 4, or 5; divides 20; default 2)
;   DR_NB         : TDM ring buffers per wave (2 or 3; default 2)
;   DR_WTH        : W2 TDM cache flag (0x10 = TH_LOAD_NT, 0x00 = default RT)
;   DR_STH        : W2S scale global_load TH hint (0=RT, 1=NT, 4=NT_RT; default 4)
;   DR_EARLY_TDM  : 1 = launch initial W2 TDM BEFORE MID loads (default 1)
;   DR_NOWMMAWAIT : 1 = omit inner v_nopx4 (default 0)

bits 64
%include "dsv41_w4a8_isa.inc"
%include "dsv41_moe_abi.inc"

%ifndef DR_RT
%define DR_RT 2
%endif
%ifndef DR_S
%define DR_S 2
%endif
%ifndef DR_NB
%define DR_NB 2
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
%define DR_NOWMMAWAIT 0
%endif

%if DR_RT != 1 && DR_RT != 2 && DR_RT != 4
%error "DR_RT must be 1, 2, or 4"
%endif
%if (DR_S != 2 && DR_S != 4 && DR_S != 5) || (DR_NB < 2 || DR_NB > 3)
%error "DR_S must be 2, 4, or 5; DR_NB in 2..3"
%endif

%define DR_SEG_B                (DR_S * 1024)
%define DR_SEG_DW               (DR_S * 256)
%define DR_RING_B               (DR_NB * DR_SEG_B)
%define DR_NSEG                 (20 / DR_S)
%define DR_W2S_B                1280

; ---- LDS Layout ----
;   r * 12288 + 0..11519       : MID[r] FP8 (5 K-steps x 2304 B, 0 bank conflicts)
;   r * 12288 + 11520..11839   : MID[r] scales (5 K-steps x 64 B, pre-permuted)
;   L_W2S .. L_W2S + 10239     : W2S per-wave (8 waves x 1280 B, 256B-aligned)
;   L_TDM .. end               : W2 per-wave TDM ring (8 waves x DR_NB x DR_S x 1024 B)
%define DN_BIG_ROW_STRIDE       144
%define DN_BIG_STEP_BYTES       2304
%define DN_BIG_SCALE_LDS_BASE   11520
%define DR_MID_STRIDE           12288
%define L_W2S                   (DR_RT * DR_MID_STRIDE)
%define L_TDM                   (L_W2S + 8 * DR_W2S_B)
%define DN_BIG_LDS_BYTES        ((L_TDM + 8 * DR_RING_B + 511) & ~511)
%if DN_BIG_LDS_BYTES > 327680
%error "LDS exceeds 320 KiB"
%endif

; ---- VGPRs, 106 of 112 ----
;   v0..3 : lane, lane_row, lane_half, lane*16 | v4 : V_WSLDS (s89 + lane * 4) | v5..6 : LDS A read addr, LDS sA read addr
;   v7 : V_SA0 (and temp v_sc_lds during MID fill) | v8 : V_WLDS (s88 + lane * 16) | v9 : V_SA1 | v10 : lane * 8 (W2S b64 global / LDS addr)
;   v11 : s89 + lane * 16 (W2S b128 LDS addr) | v12..15: temporary
;   v16..31: V_A0 (also MID0 load / epilogue addr r0+r1) | v32..47: V_W[0..1] (2 x 8)
;   v48..63: V_A1 (also MID1 load)
;   v64..95: Acc (32 F32 VGPRs: 4 tiles for nr==1; double-buffered 2x2 for nr==2; 4 tasks for nr==3..4)
;   v96..105: W2S preload buffer (2x b128 + 1x b64); v96..97 reused as V_WS[0..1]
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

; ---- Extra gfx1250 ISA helpers (verified against llvm-mc -mcpu=gfx1250) ----
%macro G1250_S_WAIT_ALU_VA_VDST0 0
    dd 0xBF880F9F
%endmacro

%macro G1250_S_WAIT_ALU_VM_VSRC0 0
    dd 0xBF88FF83
%endmacro

%macro S_BITCMP1 2 ; ssrc, bit
    dd (0xBF0D0000 | ((R_IMM(%2)) << 8) | (%1))
%endmacro

%macro S_NOT 2
    dd (0xBE801E00 | ((%1) << 16) | (%2))
%endmacro

%macro S_CTZ 2
    dd (0xBE800800 | ((%1) << 16) | (%2))
%endmacro

%macro GR_READLANE 3 ; sdst, vsrc, lane_src
    dd (0xD7600000 | (%1))
    dd (0x02000000 | ((%3) << 9) | (256 + (%2)))
%endmacro

%macro G1250_V_WMMA_SCALE_F32_16X16X128_FP8_FP4_BROW1 6 ; vdst, vsrcA(16), vsrcB(8), vsrcC, vscaleA, vscaleB
    dd 0xCC350000
    dd (0x0A020100 | (((%6) & 0xFF) << 9) | ((%5) & 0xFF))
    dd (0xCC334000 | ((%1) & 0xFF))
    dd (0x04020100 | (((%4) & 0xFF) << 18) | (((%3) & 0xFF) << 9) | ((%2) & 0xFF))
%endmacro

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
%if DR_S == 5
    %assign _ts_wt (((%1) * DR_S) / 5)
    %assign _ts_wk (((%1) * DR_S) % 5)
    %if _ts_wt == 3
        %assign _ts_wb 64
    %else
        %assign _ts_wb (36 + 4 * _ts_wt)
    %endif
    %assign _ts_off (_ts_wk * 1024)
%else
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

%macro DR_LOAD_WS_LDS_PAIR 1 ; pair 0..9
    R4_DS_LOAD_B32       (V_WS + ((%1) & 1)), V_WSLDS, ((%1) * 128)
%endmacro

%macro DR_LOAD_A_TASK 4 ; task_r (0..3), k_step (0..4), v_dst(16), v_sc
    %assign _lat_base ((%1) * DR_MID_STRIDE)
    DS_LOAD_B128         ((%3) + 0),  5, (_lat_base + (%2) * DN_BIG_STEP_BYTES + 0)
    DS_LOAD_B128         ((%3) + 4),  5, (_lat_base + (%2) * DN_BIG_STEP_BYTES + 64)
    DS_LOAD_B128         ((%3) + 8),  5, (_lat_base + (%2) * DN_BIG_STEP_BYTES + 32)
    DS_LOAD_B128         ((%3) + 12), 5, (_lat_base + (%2) * DN_BIG_STEP_BYTES + 96)
    R4_DS_LOAD_B32       (%4), 6, (_lat_base + DN_BIG_SCALE_LDS_BASE + (%2) * 64)
%endmacro

%macro DR_LOAD_A_NR1 1 ; step 0..19 -> A[(%1)&1] (task 0)
    %if ((%1) & 1) == 0
        DR_LOAD_A_TASK   0, ((%1) % 5), V_A0, V_SA0
    %else
        DR_LOAD_A_TASK   0, ((%1) % 5), V_A1, V_SA1
    %endif
%endmacro

%macro DR_WMMA_STEP 6 ; odd(0/1), acc, vA, vW, vSA, vWS
    %if (%1) == 0
        G1250_V_WMMA_SCALE_F32_16X16X128_FP8_FP4       %2, %3, %4, %2, %5, %6
    %else
        G1250_V_WMMA_SCALE_F32_16X16X128_FP8_FP4_BROW1 %2, %3, %4, %2, %5, %6
    %endif
%endmacro

%if DR_RT > 1
; One-load 32-task window: s69 - lane = task; s66 = valid mask; v16..19 = head
%macro TASK_WINDOW 0
    R4_V_SUB_NC_U32_E32  20, 69, 0
    R4_V_CMP_GT_U32_E32  20, 20                 ; vcc = (n_tasks > task_idx) -> catches < 0 too
    R4_S_MOV_B32         66, S_VCC_LO
    R4_V_MOV_B32_E32     21, R_IMM(0)
    R4_V_CNDMASK_B32_E32 20, R_VSRC(21), 20
    R4_V_MUL_LO_U32      20, R_VSRC(20), 67
    G1250_S_WAIT_ALU_VA_VDST0
    R4_GLOBAL_LOAD_B128  16, 20, 16, DSV41_TASK_EXPERT_ID
    R4_S_WAIT_LOADCNT    0
%endmacro
%endif

; Cooperative 8-wave load of task %1 (0..DR_RT-1) MID FP8 + scale into v[%2..%2+11], v[%3]
; Expects: v1=lane_row, v2=lane_half, v28=base_row, v30=(lane&7)*16, s3=wave, s4=wave&3, s5=wave>>2,
;          s[8:9]=mid_fp8 base, s[10:11]=mid_scale base, s23=mid_k_stride, s24=mid_s_stride,
;          s[90+%1]=n_toks, s[94+%1]=slot_id. Uses temp s[6:7], s[0:1], s72..75, v13, v15, v29, v31.
%macro DR_ISSUE_MID_LOAD 3 ; r, v_fp8_base, v_sc
    R4_S_CMP_EQ_U32      (90 + (%1)), R_IMM(0)
    R4_S_CBRANCH_SCC1    %%skip_load
    R4_S_LSHL_B32        72, (94 + (%1)), R_IMM(4)  ; slot_id * 16
    R4_S_MUL_I32         73, 72, 23
    G1250_S_MUL_HI_U32   74, 72, 23
    R4_S_ADD_CO_U32      6,  8,  73
    R4_S_ADD_CO_CI_U32   7,  9,  74                 ; s[6:7] = mid_fp8_r
    R4_S_MUL_I32         73, 72, 24
    G1250_S_MUL_HI_U32   74, 72, 24
    R4_S_ADD_CO_U32      0,  10, 73
    R4_S_ADD_CO_CI_U32   1,  11, 74                 ; s[0:1] = mid_scale_r

    R4_S_SUB_CO_U32      72, (90 + (%1)), R_IMM(1)  ; n_toks - 1
    R4_V_MOV_B32_E32     29, 72
    R4_V_CMP_LT_U32_E32  72, 28                     ; vcc = (n_toks-1 < row)
    R4_V_CNDMASK_B32_E32 29, R_VSRC(28), 29         ; clamped row
    R4_S_LSHL_B32        74, 5, R_IMM(7)            ; (wave >> 2) * 128
    R4_V_MUL_LO_U32      13, R_VSRC(29), 23
    R4_V_ADD_NC_U32_E32  13, R_VSRC(13), 30
    R4_V_ADD_NC_U32_E32  13, 74, 13
    G1250_S_WAIT_ALU_VA_VDST0

    R4_GLOBAL_LOAD_B128  ((%2) + 0), 13, 6, 0
    R4_GLOBAL_LOAD_B128  ((%2) + 4), 13, 6, 256
    R4_S_CMP_LT_U32      3, R_IMM(4)
    R4_S_CBRANCH_SCC0    %%load_sc
    R4_GLOBAL_LOAD_B128  ((%2) + 8), 13, 6, 512
    R4_S_BRANCH          %%skip_load
%%load_sc:
    R4_S_CMP_LT_U32      3, R_IMM(7)
    R4_S_CBRANCH_SCC0    %%skip_load
    R4_V_MOV_B32_E32     29, 72
    R4_V_CMP_LT_U32_E32  72, 1
    R4_V_CNDMASK_B32_E32 29, R_VSRC(1), 29
    R4_V_MUL_LO_U32      15, R_VSRC(29), 24
    R4_V_ADD_NC_U32_E32  15, R_VSRC(15), 31         ; v31 = min(scale_k, 4) * 4 (precomputed once.)
    G1250_S_WAIT_ALU_VA_VDST0
    R4_GLOBAL_LOAD_B32   (%3), 15, 0, 0
%%skip_load:
%endmacro

; Store task %1 MID FP8 + pre-permuted scale from v[%2..%2+11], v[%3] to LDS slot %1
%macro DR_STORE_MID_LDS 3 ; r, v_fp8_base, v_sc
    %assign _sml_base ((%1) * DR_MID_STRIDE)
    R4_S_CMP_EQ_U32      (90 + (%1)), R_IMM(0)
    R4_S_CBRANCH_SCC1    %%skip_store
    G1250_S_WAIT_ALU_VA_VDST0
    DS_STORE_B128        14, ((%2) + 0), (_sml_base + 0)
    DS_STORE_B128        14, ((%2) + 4), (_sml_base + 2 * DN_BIG_STEP_BYTES)
    R4_S_CMP_LT_U32      3, R_IMM(4)
    R4_S_CBRANCH_SCC0    %%store_sc
    DS_STORE_B128        14, ((%2) + 8), (_sml_base + 4 * DN_BIG_STEP_BYTES)
    R4_S_BRANCH          %%skip_store
%%store_sc:
    R4_S_CMP_LT_U32      3, R_IMM(7)
    R4_S_CBRANCH_SCC0    %%skip_store
    R4_V_PERM_B32        (%3), R_VSRC(%3), R_VSRC(%3), 32
    G1250_S_WAIT_ALU_VA_VDST0
    R4_DS_STORE_B32      7, (%3), (_sml_base + DN_BIG_SCALE_LDS_BASE)
%%skip_store:
%endmacro

; Flush 1 output tile (16 cols at byte offset %5) for 1 task:
;   %1 = n_toks SGPR (s90..93)
;   %2 = tok_idx base SGPR (48 or 0; 16 consecutive SGPRs)
;   %3 = acc base VGPR (8 VGPRs)
;   %4 = addr scratch base VGPR (8 VGPRs, e.g. 16 or 24)
;   %5 = tile byte offset (0, 64, 128, or 192)
; Expects: v12 = n_base + lane_row, vcc = (lane_half == 0), s[18:19] = out_ptr, s21 = H, s27 = out_mode.
; Always exits with S_EXEC_LO == 0xFFFFFFFF and vcc == (lane_half == 0).
%macro DR_FLUSH_TILE_TASK_OP 6 ; n_toks_s, tok_base_s, acc_v, addr_v, byte_off, store_op
    R4_S_CMP_EQ_U32      (%1), R_IMM(0)
    R4_S_CBRANCH_SCC1    %%done_no_restore
    R4_S_CMP_LT_U32      (%1), R_IMM(8)
    G1250_S_CSELECT_B32  68, (%1), R_IMM(8)         ; nrows_lo = min(n_toks, 8)
    R4_S_SUB_CO_U32      70, (%1), R_IMM(8)
    R4_S_CMP_LT_U32      (%1), R_IMM(8)
    G1250_S_CSELECT_B32  70, R_IMM(0), 70           ; nrows_hi = max(n_toks - 8, 0)
    %assign _i 0
    %rep 8
        %if _i > 0
            R4_S_CMP_LT_U32      R_IMM(_i), 68
            R4_S_CBRANCH_SCC0    %%maybe_restore
        %endif
        R4_S_CMP_EQ_U32      70, R_IMM(_i)
        R4_S_CBRANCH_SCC0    %%same_%[_i]
        %if _i > 0
            G1250_S_WAIT_XCNT    0
        %endif
        R4_S_MOV_B32_LIT     S_EXEC_LO, 0x0000FFFF
%%same_%[_i]:
        R4_V_MOV_B32_E32     15, ((%2) + _i)
        R4_V_CNDMASK_B32_E32 15, ((%2) + 8 + _i), 15
        R4_V_MUL_LO_U32      ((%4) + _i), R_VSRC(15), 21
        R4_V_ADD_NC_U32_E32  ((%4) + _i), R_VSRC((%4) + _i), 12
        R4_V_LSHLREV_B32_E32 ((%4) + _i), R_IMM(2), ((%4) + _i)
        G1250_S_WAIT_ALU_VA_VDST0
        %6                   ((%4) + _i), ((%3) + _i), 18, (%5)
        %assign _i _i + 1
    %endrep
%%maybe_restore:
    R4_S_CMP_LT_U32      (%1), R_IMM(16)
    R4_S_CBRANCH_SCC0    %%done_no_restore
    G1250_S_WAIT_XCNT    0
    R4_S_MOV_B32_LIT     S_EXEC_LO, 0xFFFFFFFF
%%done_no_restore:
%endmacro

%macro DR_FLUSH_TILE_TASK 5 ; n_toks_s, tok_base_s, acc_v, addr_v, byte_off
    R4_S_CMP_EQ_U32      27, R_IMM(DSV41_MOE_DN_OUT_ATOMIC_F32)
    R4_S_CBRANCH_SCC1    %%atomic_path
    DR_FLUSH_TILE_TASK_OP %1, %2, %3, %4, %5, R4_GLOBAL_STORE_B32
    R4_S_BRANCH          %%ft_done
%%atomic_path:
    DR_FLUSH_TILE_TASK_OP %1, %2, %3, %4, %5, G1250_GLOBAL_ATOMIC_ADD_F32_DEV
%%ft_done:
%endmacro

; Full 4-tile epilogue for nr == 1 path (exact v4_b128)
%macro DR_EP_ROWS_NR1 1 ; store_op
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
        G1250_S_WAIT_ALU_VA_VDST0
        %1                   (16 + _i), (64 + _i), 18, 0
        %1                   (16 + _i), (72 + _i), 18, 64
        %1                   (16 + _i), (80 + _i), 18, 128
        %1                   (16 + _i), (88 + _i), 18, 192
        %assign _i _i + 1
    %endrep
%endmacro

DSV41_GFX1250_KDESC DSV41_DN_KERNARG_SIZE, DN_BIG_LDS_BYTES, DN_BIG_VGPR_COUNT, _dn_v4r_start, _dn_v4r_end

_dn_v4r_start:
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
    G1250_S_WAIT_ALU_VM_VSRC0
    R4_V_AND_B32_E32     0, R_IMM(31), 0            ; v0 = lane_id (0..31)

    ; Stride guards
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
    R4_S_MOV_B32         66, 20                     ; save n_tasks_bound
    G1250_S_CMP_EQ_U64_ZERO 30
    R4_S_CBRANCH_SCC1    .ntasks_ready
    G1250_S_LOAD_B32_DEV 20, 30, 0x0
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_LT_U32      66, 20                     ; reject *n_tasks_ptr > a.n_tasks
    R4_S_CBRANCH_SCC1    .early_exit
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

    R4_S_CMP_LT_U32      30, 20                     ; t0 < n_tasks
    R4_S_CBRANCH_SCC0    .early_exit

    ; ========================================================================
    ; Leader Election & Contiguous Same-Expert Run Discovery (DR_RT = 1, 2, 4)
    ; Outputs: s33 = expert_id, s98 = nr (1..DR_RT),
    ;          s[90..90+DR_RT-1] = n_toks[0..DR_RT-1],
    ;          s[94..94+DR_RT-1] = slot_id[0..DR_RT-1],
    ;          s[100:101] = task_list + t0 * DSV41_TASK_SIZE
    ; ========================================================================
    R4_S_MOV_B32_LIT     67, DSV41_TASK_SIZE
%if DR_RT == 1
    R4_S_MUL_I32         73, 30, 67
    G1250_S_MUL_HI_U32   74, 30, 67
    R4_S_ADD_CO_U32      100, 16, 73
    R4_S_ADD_CO_CI_U32   101, 17, 74
    R4_S_LOAD_B128       72, 100, DSV41_TASK_EXPERT_ID
    R4_S_WAIT_KMCNT      0
    R4_S_MOV_B32         33, 72                     ; expert_id
    R4_S_MOV_B32         90, 73                     ; n_toks[0]
    R4_S_MOV_B32         94, 74                     ; slot_id[0]
    R4_S_CMP_EQ_U32      90, R_IMM(0)
    R4_S_CBRANCH_SCC1    .early_exit
    R4_S_MOV_B32         98, R_IMM(1)               ; nr = 1
%else
    R4_S_ADD_CO_U32      69, 30, R_IMM(3)
    TASK_WINDOW
    GR_READLANE          33, 16, R_IMM(3)           ; expert_id of t0
    R4_V_CMP_EQ_U32_E32  33, 16
    R4_S_AND_B32         66, 66, S_VCC_LO
    %assign _r 0
    %rep DR_RT
        GR_READLANE      (90 + _r), 17, R_IMM(3 - _r)
        GR_READLANE      (94 + _r), 18, R_IMM(3 - _r)
        %assign _r _r + 1
    %endrep
    R4_S_MOV_B32         72, 66                     ; bits 2,1,0 = t0+1, t0+2, t0+3 match
    R4_S_LSHR_B32        70, 66, R_IMM(4)
    R4_S_MOV_B32_LIT     68, 0xF0000000
    R4_S_OR_B32          70, 70, 68                 ; 28 earlier tasks seen (28 % DR_RT == 0)
    R4_S_SUB_CO_U32      69, 30, R_IMM(29)
.back:
    S_NOT                71, 70
    R4_S_CMP_EQ_U32      71, R_IMM(0)
    R4_S_CBRANCH_SCC0    .place
    TASK_WINDOW
    R4_V_CMP_EQ_U32_E32  33, 16
    R4_S_AND_B32         70, 66, S_VCC_LO
    R4_S_SUB_CO_U32      69, 69, R_IMM(32)
    R4_S_BRANCH          .back
.place:
    S_CTZ                71, 71
    R4_S_AND_B32         71, 71, R_IMM(DR_RT - 1)
    R4_S_CMP_EQ_U32      71, R_IMM(0)
    R4_S_CBRANCH_SCC0    .early_exit                ; non-leader WG in same-expert run

    R4_S_MOV_B32         98, R_IMM(1)               ; nr = 1
    R4_S_MOV_B32         69, 90                     ; any_toks = n_toks[0]
    %assign _r 1
    %rep DR_RT - 1
        S_BITCMP1        72, (3 - _r)
        R4_S_CBRANCH_SCC0 .tiles_done
        R4_S_ADD_CO_U32  98, 98, R_IMM(1)
        R4_S_OR_B32      69, 69, (90 + _r)
        %assign _r _r + 1
    %endrep
.tiles_done:
    R4_S_CMP_EQ_U32      69, R_IMM(0)               ; all tasks in run have 0 tokens
    R4_S_CBRANCH_SCC1    .early_exit
    %assign _r 1
    %rep DR_RT - 1
        R4_S_CMP_LT_U32  R_IMM(_r), 98
        G1250_S_CSELECT_B32 (90 + _r), (90 + _r), R_IMM(0)
        %assign _r _r + 1
    %endrep

    R4_S_MUL_I32         73, 30, 67
    G1250_S_MUL_HI_U32   74, 30, 67
    R4_S_ADD_CO_U32      100, 16, 73
    R4_S_ADD_CO_CI_U32   101, 17, 74
%endif

    ; task 0: rows to write -> s[48:63]
    R4_S_CMP_EQ_U32      27, R_IMM(DSV41_MOE_DN_OUT_ATOMIC_F32)
    R4_S_CBRANCH_SCC1    .load_tok0_bg
    G1250_S_LOAD_B512    48, 100, DSV41_TASK_PICK_INDICES
    R4_S_BRANCH          .bg_ids_issued
.load_tok0_bg:
    G1250_S_LOAD_B512    48, 100, DSV41_TASK_TOK_INDICES
.bg_ids_issued:

    ; Compute W2 subtile pointers + wave W2S base s[38:39] + LDS bases s88/s89
    R4_S_LSHL_B32        69, 31, R_IMM(9)
    R4_S_LSHL_B32        72, 3,  R_IMM(6)
    R4_S_ADD_CO_U32      69, 69, 72                 ; s69 = n_base (PERMANENT)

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
    R4_S_MOV_B32_LIT     85, DR_SEG_DW
    R4_S_MOV_B32_LIT     86, 0x00010000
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
    ; Stage A: Cooperative 8-Wave Load of MID[0..nr-1] + W2S Preload
    ; ========================================================================
    R4_V_AND_B32_E32     1, R_IMM(15), 0            ; v1 = lane_row (0..15)
    R4_V_LSHRREV_B32_E32 2, R_IMM(4), 0             ; v2 = lane_half (0..1)
    R4_S_AND_B32         4, 3, R_IMM(3)             ; s4 = wave & 3
    R4_S_LSHR_B32        5, 3, R_IMM(2)             ; s5 = wave >> 2

    ; Precompute task-invariant LDS store addresses v14 (FP8) and v7 (scale), plus v28, v30, v31
    R4_S_LSHL_B32        73, 4, R_IMM(2)
    R4_V_LSHRREV_B32_E32 28, R_IMM(3), 0
    R4_V_ADD_NC_U32_E32  28, 73, 28                 ; v28 = (wave&3)*4 + (lane>>3)
    R4_V_AND_B32_E32     30, R_IMM(7), 0
    R4_V_LSHLREV_B32_E32 30, R_IMM(4), 30           ; v30 = (lane&7)*16

    R4_S_MOV_B32_LIT     74, DN_BIG_ROW_STRIDE
    R4_V_MUL_LO_U32      14, R_VSRC(28), 74
    R4_V_ADD_NC_U32_E32  14, R_VSRC(14), 30
    R4_S_MOV_B32_LIT     75, DN_BIG_STEP_BYTES
    R4_S_MUL_I32         75, 5, 75
    R4_V_ADD_NC_U32_E32  14, 75, 14                 ; v14 = MID FP8 LDS store addr

    ; Scale LDS store addr v7 & clamped scale_k*4 in v31 (for waves 4..6)
    R4_S_LSHL_B32        73, 4, R_IMM(1)
    R4_V_ADD_NC_U32_E32  15, 73, 2                  ; scale_k = (wave&3)*2 + lane_half
    R4_V_MOV_B32_E32     31, R_IMM(4)
    R4_V_CMP_LT_U32_E32  R_IMM(4), 15
    R4_V_CNDMASK_B32_E32 31, R_VSRC(15), 31
    R4_V_LSHLREV_B32_E32 31, R_IMM(2), 31           ; v31 = min(scale_k, 4) * 4
    R4_V_LSHLREV_B32_E32 7,  R_IMM(6), 15
    R4_V_LSHLREV_B32_E32 29, R_IMM(2), 1
    R4_V_ADD_NC_U32_E32  7,  R_VSRC(7), 29          ; v7 = MID scale LDS store addr
    R4_S_MOV_B32_LIT     32, DSV41_WMMA_SCALE_PERM

%if DR_RT == 1
    DR_ISSUE_MID_LOAD    0, 16, 12
%elif DR_RT == 2
    DR_ISSUE_MID_LOAD    0, 16, 12
    R4_S_CMP_EQ_U32      98, R_IMM(2)
    R4_S_CBRANCH_SCC0    .mid_loads_issued
    G1250_S_WAIT_XCNT    0
    G1250_S_WAIT_ALU_VM_VSRC0
    DR_ISSUE_MID_LOAD    1, 48, 60
%else
    ; DR_RT == 4: if nr >= 3, load+store r=0,1 first, then overlap r=2,(3) with W2S.
    R4_S_CMP_LT_U32      98, R_IMM(3)
    R4_S_CBRANCH_SCC1    .rt4_le2
    DR_ISSUE_MID_LOAD    0, 16, 12
    G1250_S_WAIT_XCNT    0
    G1250_S_WAIT_ALU_VM_VSRC0
    DR_ISSUE_MID_LOAD    1, 48, 60
    R4_S_WAIT_LOADCNT    0
    DR_STORE_MID_LDS     0, 16, 12
    DR_STORE_MID_LDS     1, 48, 60
    R4_S_WAIT_DSCNT      0
    G1250_S_WAIT_ALU_VM_VSRC0
    DR_ISSUE_MID_LOAD    2, 16, 12
    R4_S_CMP_EQ_U32      98, R_IMM(4)
    R4_S_CBRANCH_SCC0    .mid_loads_issued
    G1250_S_WAIT_XCNT    0
    G1250_S_WAIT_ALU_VM_VSRC0
    DR_ISSUE_MID_LOAD    3, 48, 60
    R4_S_BRANCH          .mid_loads_issued
.rt4_le2:
    DR_ISSUE_MID_LOAD    0, 16, 12
    R4_S_CMP_EQ_U32      98, R_IMM(2)
    R4_S_CBRANCH_SCC0    .mid_loads_issued
    G1250_S_WAIT_XCNT    0
    G1250_S_WAIT_ALU_VM_VSRC0
    DR_ISSUE_MID_LOAD    1, 48, 60
%endif
.mid_loads_issued:

    ; Launch only 3 coalesced wide W2S loads (512 + 512 + 256 = 1,280 B) AFTER final MID loads
    R4_V_LSHLREV_B32_E32 3,  R_IMM(4), 0            ; v3  = lane * 16
    R4_V_LSHLREV_B32_E32 10, R_IMM(3), 0            ; v10 = lane * 8
    G1250_S_WAIT_ALU_VA_VDST0
    DR_LOAD_W128         96,  3,  38, 0             ; W2S [0..511]
    DR_LOAD_W128         100, 3,  38, 512           ; W2S [512..1023]
    DR_LOAD_W64          104, 10, 38, 1024          ; W2S [1024..1279]

    ; kept for the whole K loop
    R4_V_ADD_NC_U32_E32  V_WLDS, 88, 3              ; V_WLDS  = s88 + lane * 16
    R4_V_ADD_NC_U32_E32  11, 89, 3                  ; v11     = s89 + lane * 16
    R4_V_LSHLREV_B32_E32 4,  R_IMM(2), 0            ; v4      = lane * 4
    R4_V_ADD_NC_U32_E32  V_WSLDS, 89, 4             ; V_WSLDS = s89 + lane * 4
    R4_V_LSHLREV_B32_E32 6,  R_IMM(2), 1            ; v6 = lane_row * 4 (sA LDS addr)
    R4_S_MOV_B32_LIT     74, DN_BIG_ROW_STRIDE
    R4_V_MUL_LO_U32      5, R_VSRC(1), 74
    R4_V_LSHLREV_B32_E32 28, R_IMM(4), 2
    R4_V_ADD_NC_U32_E32  5, R_VSRC(5), 28           ; v5 = A LDS addr

    %assign _r 64
    %rep 32
        R4_V_MOV_B32_E32 _r, R_IMM(0)
        %assign _r _r + 1
    %endrep

    ; Wait <= 3: all final MID loads done, 3 W2S loads remain in flight across MID stores + barrier.
    R4_S_WAIT_LOADCNT    3
%if DR_RT == 1
    DR_STORE_MID_LDS     0, 16, 12
%elif DR_RT == 2
    DR_STORE_MID_LDS     0, 16, 12
    R4_S_CMP_EQ_U32      98, R_IMM(2)
    R4_S_CBRANCH_SCC0    .mid_stored
    DR_STORE_MID_LDS     1, 48, 60
%else
    R4_S_CMP_LT_U32      98, R_IMM(3)
    R4_S_CBRANCH_SCC1    .rt4_store_le2
    DR_STORE_MID_LDS     2, 16, 12
    R4_S_CMP_EQ_U32      98, R_IMM(4)
    R4_S_CBRANCH_SCC0    .mid_stored
    DR_STORE_MID_LDS     3, 48, 60
    R4_S_BRANCH          .mid_stored
.rt4_store_le2:
    DR_STORE_MID_LDS     0, 16, 12
    R4_S_CMP_EQ_U32      98, R_IMM(2)
    R4_S_CBRANCH_SCC0    .mid_stored
    DR_STORE_MID_LDS     1, 48, 60
%endif
.mid_stored:

%if DR_RT > 1
    ; s[0:15] are 100% dead now. Preload task 1 output row indices -> s[0:15] before barrier.
    R4_S_CMP_LT_U32      98, R_IMM(2)
    R4_S_CBRANCH_SCC1    .tok1_skip
    R4_S_CMP_EQ_U32      27, R_IMM(DSV41_MOE_DN_OUT_ATOMIC_F32)
    R4_S_CBRANCH_SCC1    .load_tok1_at
    G1250_S_LOAD_B512    0, 100, (DSV41_TASK_SIZE + DSV41_TASK_PICK_INDICES)
    R4_S_BRANCH          .tok1_skip
.load_tok1_at:
    G1250_S_LOAD_B512    0, 100, (DSV41_TASK_SIZE + DSV41_TASK_TOK_INDICES)
.tok1_skip:
%endif

    R4_S_WAIT_DSCNT      0
    G1250_S_BARRIER_SIGNAL -1
    G1250_S_BARRIER_WAIT   -1

    ; Finish W2S preload: wait loadcnt 0, pre-permute 10 VGPRs once, store to per-wave LDS
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_NC_U32_E32  10, 89, 10                 ; v10 = s89 + lane * 8
    %assign _r 96
    %rep 10
        R4_V_PERM_B32    _r, R_VSRC(_r), R_VSRC(_r), 32
        %assign _r _r + 1
    %endrep
    G1250_S_WAIT_ALU_VA_VDST0
    R4_DS_STORE_B128     11, 96,  0
    R4_DS_STORE_B128     11, 100, 512
    R4_DS_STORE_B64      10, 104, 1024

    ; Prepare initial TDM wait & W2S LDS commit
    %assign _rt0 (DR_NSEG - 1)
    %if _rt0 > DR_NB - 1
        %assign _rt0 (DR_NB - 1)
    %endif
    G1250_S_WAIT_TENSORCNT _rt0
    R4_S_WAIT_DSCNT      0

%if DR_RT > 1
    R4_S_CMP_EQ_U32      98, R_IMM(1)
    R4_S_CBRANCH_SCC0    .path_multi
%endif

    ; ========================================================================
    ; Fast Path (nr == 1): Exact v4_b128 20-Step Single-Task Loop & Epilogue
    ; ========================================================================
    DR_LOAD_A_NR1        0
    DR_LOAD_W_LDS        0
    DR_LOAD_WS_LDS_PAIR  0

    %assign _j 0
    %rep 20
        %assign _seg (_j / DR_S)
        %assign _sub (_j % DR_S)
        %assign _p   (_j / 2)
        %assign _odd (_j & 1)
        R4_S_WAIT_DSCNT      0
        %if _sub == DR_S - 1 && (_seg + DR_NB < DR_NSEG)
            DR_TDM_SEG       (_seg + DR_NB)
        %endif
        %if _j + 1 < 20
            G1250_S_WAIT_ALU_VA_VDST0
            DR_LOAD_A_NR1    (_j + 1)
            %if _odd == 1
                DR_LOAD_WS_LDS_PAIR (_p + 1)
            %endif
            %if _sub + 1 < DR_S
                DR_LOAD_W_LDS (_j + 1)
            %endif
        %endif
        %if _odd == 0
            G1250_V_WMMA_SCALE_F32_16X16X128_FP8_FP4       (64 + 8 * (_j / 5)), V_A0, (V_W + 0), (64 + 8 * (_j / 5)), V_SA0, (V_WS + (_p & 1))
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
            G1250_S_WAIT_ALU_VA_VDST0
            DR_LOAD_W_LDS    (_j + 1)
        %endif
        %assign _j _j + 1
    %endrep

%if DR_NOWMMAWAIT
    G1250_WMMA_WAIT_VALU_MIXED
%endif
    G1250_S_WAIT_TENSORCNT 0

    R4_S_WAIT_KMCNT      0
    R4_V_ADD_NC_U32_E32  12, 69, 1                  ; v12 = n_base + lane_row
    R4_S_CMP_LT_U32      90, R_IMM(8)
    G1250_S_CSELECT_B32  68, 90, R_IMM(8)
    R4_S_SUB_CO_U32      70, 90, R_IMM(8)
    R4_S_CMP_LT_U32      90, R_IMM(8)
    G1250_S_CSELECT_B32  70, R_IMM(0), 70
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 2

    R4_S_CMP_EQ_U32      27, R_IMM(DSV41_MOE_DN_OUT_ATOMIC_F32)
    R4_S_CBRANCH_SCC1    .ep_nr1_atomic
    DR_EP_ROWS_NR1       R4_GLOBAL_STORE_B32
    R4_S_BRANCH          .dn_done
.ep_nr1_atomic:
    DR_EP_ROWS_NR1       G1250_GLOBAL_ATOMIC_ADD_F32_DEV
    R4_S_BRANCH          .dn_done

%if DR_RT > 1
    ; ========================================================================
    ; Multi-Task Path (nr >= 2): W2 & W2S loaded ONCE, reused across all nr tasks.
    ; ========================================================================
.path_multi:
    R4_V_ADD_NC_U32_E32  12, 69, 1                  ; v12 = n_base + lane_row (PERMANENT)
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 2                ; vcc = (lane_half == 0) (PERMANENT)

%if DR_RT == 4
    R4_S_CMP_LT_U32      R_IMM(2), 98
    R4_S_CBRANCH_SCC1    .path_nr34
%endif

    ; ---- nr == 2 Unrolled Path (Double-Buffered AccA=v64..79 / AccB=v80..95) ----
    ; Tile t in {0,1,2,3}: Acc_r0 = 64 + 16*(t&1), Acc_r1 = 72 + 16*(t&1)
    DR_LOAD_A_TASK       0, 0, V_A0, V_SA0
    DR_LOAD_W_LDS        0
    DR_LOAD_WS_LDS_PAIR  0

    %assign _j 0
    %rep 20
        %assign _t   (_j / 5)
        %assign _k   (_j % 5)
        %assign _seg (_j / DR_S)
        %assign _sub (_j % DR_S)
        %assign _p   (_j / 2)
        %assign _odd (_j & 1)
        %assign _a0  (64 + 16 * (_t & 1))
        %assign _a1  (72 + 16 * (_t & 1))

        R4_S_WAIT_DSCNT      0
        G1250_S_WAIT_ALU_VA_VDST0
        DR_LOAD_A_TASK       1, _k, V_A1, V_SA1     ; overlap task 1 A with task 0 WMMA
        DR_WMMA_STEP         _odd, _a0, V_A0, (V_W + 8 * _odd), V_SA0, (V_WS + (_p & 1))

        R4_S_WAIT_DSCNT      0
        %if _sub == DR_S - 1 && (_seg + DR_NB < DR_NSEG)
            DR_TDM_SEG       (_seg + DR_NB)
        %endif

        %if _k < 4
            G1250_S_WAIT_ALU_VA_VDST0
            DR_LOAD_A_TASK   0, (_k + 1), V_A0, V_SA0
            %if _odd == 1
                DR_LOAD_WS_LDS_PAIR (_p + 1)
            %endif
            %if _sub + 1 < DR_S
                DR_LOAD_W_LDS (_j + 1)
            %endif
            DR_WMMA_STEP     _odd, _a1, V_A1, (V_W + 8 * _odd), V_SA1, (V_WS + (_p & 1))
%if !DR_NOWMMAWAIT
            G1250_WMMA_WAIT_VALU_MIXED
%endif
            %if _sub == DR_S - 1
                %assign _rtn (DR_NSEG - 1 - (_seg + 1))
                %if _rtn > DR_NB - 1
                    %assign _rtn (DR_NB - 1)
                %endif
                G1250_S_WAIT_TENSORCNT _rtn
                G1250_S_WAIT_ALU_VA_VDST0
                DR_LOAD_W_LDS (_j + 1)
            %endif
        %else
            ; End of tile _t: finish WMMA(r=1), flush tile _t for tasks 0 & 1.
            DR_WMMA_STEP     _odd, _a1, V_A1, (V_W + 8 * _odd), V_SA1, (V_WS + (_p & 1))
            G1250_WMMA_WAIT_VALU_MIXED
            %if _t == 0
                R4_S_WAIT_KMCNT 0                   ; s[48:63] (tok0) & s[0:15] (tok1) ready
            %endif
            DR_FLUSH_TILE_TASK 90, 48, _a0, 16, (_t * 64)
            DR_FLUSH_TILE_TASK 91, 0,  _a1, 24, (_t * 64)
            %if _t < 3
                G1250_S_WAIT_XCNT 0                 ; safe to reuse v16..31 and previous Acc bank
                G1250_S_WAIT_ALU_VM_VSRC0
                %if _t >= 1
                    %assign _zbase (64 + 16 * ((_t + 1) & 1))
                    %assign _z _zbase
                    %rep 16
                        R4_V_MOV_B32_E32 _z, R_IMM(0)
                        %assign _z _z + 1
                    %endrep
                %endif
                %if _odd == 1
                    DR_LOAD_WS_LDS_PAIR (_p + 1)
                %endif
                %if _sub == DR_S - 1
                    %assign _rtn (DR_NSEG - 1 - (_seg + 1))
                    %if _rtn > DR_NB - 1
                        %assign _rtn (DR_NB - 1)
                    %endif
                    G1250_S_WAIT_TENSORCNT _rtn
                %endif
                G1250_S_WAIT_ALU_VA_VDST0
                DR_LOAD_W_LDS    (_j + 1)
                DR_LOAD_A_TASK   0, 0, V_A0, V_SA0
            %endif
        %endif
        %assign _j _j + 1
    %endrep

    G1250_S_WAIT_TENSORCNT 0
    R4_S_BRANCH          .dn_done

%if DR_RT == 4
    ; ---- nr == 3 or 4 Path (Acc[0..3] = v64..71, v72..79, v80..87, v88..95) ----
.path_nr34:
    DR_LOAD_A_TASK       0, 0, V_A0, V_SA0
    DR_LOAD_W_LDS        0
    DR_LOAD_WS_LDS_PAIR  0

    %assign _j 0
    %rep 20
        %assign _t   (_j / 5)
        %assign _k   (_j % 5)
        %assign _seg (_j / DR_S)
        %assign _sub (_j % DR_S)
        %assign _p   (_j / 2)
        %assign _odd (_j & 1)

        ; r = 0
        R4_S_WAIT_DSCNT      0
        G1250_S_WAIT_ALU_VA_VDST0
        DR_LOAD_A_TASK       1, _k, V_A1, V_SA1
        DR_WMMA_STEP         _odd, 64, V_A0, (V_W + 8 * _odd), V_SA0, (V_WS + (_p & 1))

        ; r = 1
        R4_S_WAIT_DSCNT      0
        G1250_S_WAIT_ALU_VA_VDST0
        DR_LOAD_A_TASK       2, _k, V_A0, V_SA0
        DR_WMMA_STEP         _odd, 72, V_A1, (V_W + 8 * _odd), V_SA1, (V_WS + (_p & 1))

        ; r = 2 (and optional r = 3)
        R4_S_WAIT_DSCNT      0
        R4_S_CMP_EQ_U32      98, R_IMM(4)
        R4_S_CBRANCH_SCC0    .nr34_no_r3_%[_j]
        G1250_S_WAIT_ALU_VA_VDST0
        DR_LOAD_A_TASK       3, _k, V_A1, V_SA1
        DR_WMMA_STEP         _odd, 80, V_A0, (V_W + 8 * _odd), V_SA0, (V_WS + (_p & 1))
        R4_S_WAIT_DSCNT      0
        %if _sub == DR_S - 1 && (_seg + DR_NB < DR_NSEG)
            DR_TDM_SEG       (_seg + DR_NB)
        %endif
        %if _k < 4
            G1250_S_WAIT_ALU_VA_VDST0
            DR_LOAD_A_TASK   0, (_k + 1), V_A0, V_SA0
            %if _odd == 1
                DR_LOAD_WS_LDS_PAIR (_p + 1)
            %endif
            %if _sub + 1 < DR_S
                DR_LOAD_W_LDS (_j + 1)
            %endif
        %endif
        DR_WMMA_STEP         _odd, 88, V_A1, (V_W + 8 * _odd), V_SA1, (V_WS + (_p & 1))
        R4_S_BRANCH          .nr34_step_done_%[_j]

.nr34_no_r3_%[_j]:
        %if _sub == DR_S - 1 && (_seg + DR_NB < DR_NSEG)
            DR_TDM_SEG       (_seg + DR_NB)
        %endif
        DR_WMMA_STEP         _odd, 80, V_A0, (V_W + 8 * _odd), V_SA0, (V_WS + (_p & 1))
        %if _k < 4
            %if _odd == 1
                DR_LOAD_WS_LDS_PAIR (_p + 1)
            %endif
            %if _sub + 1 < DR_S
                DR_LOAD_W_LDS (_j + 1)
            %endif
            G1250_WMMA_WAIT_VALU_MIXED
            G1250_S_WAIT_ALU_VA_VDST0
            DR_LOAD_A_TASK   0, (_k + 1), V_A0, V_SA0
        %endif

.nr34_step_done_%[_j]:
        %if _k < 4
%if !DR_NOWMMAWAIT
            G1250_WMMA_WAIT_VALU_MIXED
%endif
            %if _sub == DR_S - 1
                %assign _rtn (DR_NSEG - 1 - (_seg + 1))
                %if _rtn > DR_NB - 1
                    %assign _rtn (DR_NB - 1)
                %endif
                G1250_S_WAIT_TENSORCNT _rtn
                G1250_S_WAIT_ALU_VA_VDST0
                DR_LOAD_W_LDS (_j + 1)
            %endif
        %else
            ; End of tile _t: flush tasks 0, 1, 2 (, 3).
            G1250_WMMA_WAIT_VALU_MIXED
            R4_S_WAIT_KMCNT  0
            DR_FLUSH_TILE_TASK 90, 48, 64, 16, (_t * 64)
            DR_FLUSH_TILE_TASK 91, 0,  72, 24, (_t * 64)
            G1250_S_WAIT_XCNT 0
            G1250_S_WAIT_ALU_VM_VSRC0

            ; Load tok_idx[2] -> s[48:63] and (if nr==4) tok_idx[3] -> s[0:15]
            R4_S_CMP_EQ_U32  27, R_IMM(DSV41_MOE_DN_OUT_ATOMIC_F32)
            R4_S_CBRANCH_SCC1 .nr34_ld23_at_%[_t]
            G1250_S_LOAD_B512 48, 100, (2 * DSV41_TASK_SIZE + DSV41_TASK_PICK_INDICES)
            R4_S_CMP_EQ_U32  98, R_IMM(4)
            R4_S_CBRANCH_SCC0 .nr34_ld23_go_%[_t]
            G1250_S_LOAD_B512 0,  100, (3 * DSV41_TASK_SIZE + DSV41_TASK_PICK_INDICES)
            R4_S_BRANCH      .nr34_ld23_go_%[_t]
.nr34_ld23_at_%[_t]:
            G1250_S_LOAD_B512 48, 100, (2 * DSV41_TASK_SIZE + DSV41_TASK_TOK_INDICES)
            R4_S_CMP_EQ_U32  98, R_IMM(4)
            R4_S_CBRANCH_SCC0 .nr34_ld23_go_%[_t]
            G1250_S_LOAD_B512 0,  100, (3 * DSV41_TASK_SIZE + DSV41_TASK_TOK_INDICES)
.nr34_ld23_go_%[_t]:
            R4_S_WAIT_KMCNT  0
            DR_FLUSH_TILE_TASK 92, 48, 80, 16, (_t * 64)
            DR_FLUSH_TILE_TASK 93, 0,  88, 24, (_t * 64)

            %if _t < 3
                ; Reload tok_idx[0] -> s[48:63] and tok_idx[1] -> s[0:15] (hidden under next tile.)
                R4_S_CMP_EQ_U32  27, R_IMM(DSV41_MOE_DN_OUT_ATOMIC_F32)
                R4_S_CBRANCH_SCC1 .nr34_ld01_at_%[_t]
                G1250_S_LOAD_B512 48, 100, (0 * DSV41_TASK_SIZE + DSV41_TASK_PICK_INDICES)
                G1250_S_LOAD_B512 0,  100, (1 * DSV41_TASK_SIZE + DSV41_TASK_PICK_INDICES)
                R4_S_BRANCH      .nr34_ld01_go_%[_t]
.nr34_ld01_at_%[_t]:
                G1250_S_LOAD_B512 48, 100, (0 * DSV41_TASK_SIZE + DSV41_TASK_TOK_INDICES)
                G1250_S_LOAD_B512 0,  100, (1 * DSV41_TASK_SIZE + DSV41_TASK_TOK_INDICES)
.nr34_ld01_go_%[_t]:
                G1250_S_WAIT_XCNT 0
                G1250_S_WAIT_ALU_VM_VSRC0
                %assign _z 64
                %rep 32
                    R4_V_MOV_B32_E32 _z, R_IMM(0)
                    %assign _z _z + 1
                %endrep
                %if _odd == 1
                    DR_LOAD_WS_LDS_PAIR (_p + 1)
                %endif
                %if _sub == DR_S - 1
                    %assign _rtn (DR_NSEG - 1 - (_seg + 1))
                    %if _rtn > DR_NB - 1
                        %assign _rtn (DR_NB - 1)
                    %endif
                    G1250_S_WAIT_TENSORCNT _rtn
                %endif
                G1250_S_WAIT_ALU_VA_VDST0
                DR_LOAD_W_LDS    (_j + 1)
                DR_LOAD_A_TASK   0, 0, V_A0, V_SA0
            %endif
        %endif
        %assign _j _j + 1
    %endrep

    G1250_S_WAIT_TENSORCNT 0
%endif ; DR_RT == 4
%endif ; DR_RT > 1

.dn_done:
    R4_S_WAIT_STORECNT   0
.early_exit:
    G1250_S_SENDMSG_DEALLOC_VGPRS
    R4_S_ENDPGM
_dn_v4r_end:
