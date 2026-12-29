; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; k_dsv41_moe_dn_w4a8_v4r1_sh.asm
; Item B-DN: DeepSeek-V4.1-Flash TP4 Routed MoE Stage-2 (v4r1_s2nb3, M = 97..384+)
; with Fused Shared-Expert FP8xFP8 WGs at Front of Grid (gfx1250).
;
;   - Zero LDS increase over v4r1_s2nb3: LDS = 71,680 B (4 WGs/CU = 32 waves/CU).
;   - Zero VGPR increase over v4r1_s2nb3: VGPR = 112 (block = 256, 8 waves/WG).
;   - Exact 224-byte Dsv41MoeDnSharedBArgs ABI:
;       * +0x00..+0xAF: exact Dsv41MoeDnArgs (routed v4r1_s2nb3 path 100% unchanged.)
;       * +0xB0: sh_w2_ptr    [5120, 640] u8 E4M3FN row-major (W_SH8_DN)
;       * +0xB8: sh_w2s_ptr   [160, 20]   u8 UE8M0 32x32 scales (cols 18..19 = 127)
;       * +0xC0: sh_M         0 = routed-only; 1..1024 = active shared rows
;       * +0xC4: sh_flags     reserved (must be 0)
;       * +0xC8: sh_mid_fp8   optional [sh_M, 640] u8 E4M3FN (B_SH_ACT); 0 = base.mid_fp8[n_tasks+c]
;       * +0xD0: sh_mid_scale optional [sh_M, 20]  u8 UE8M0  (B_SH_ACT); 0 = base.mid_scale[n_tasks+c]
;   - Grid: (n_sh_groups + n_tasks_bound) * (H >> 9) WGs, where
;       n_sh_groups = ceil(sh_M / (16 * SH_NR)).
;     Shared WGs occupy wg_id < n_sh_groups * (H >> 9) at the FRONT of the grid so
;     they complete in wave 0 with zero tail latency, while each shared WG reuses
;     W_SH8_DN across SH_NR chunks (16, 32, or 64 rows) with double-buffered FP8
;     weight prefetch in VGPRs (v32..47 / v48..63) and 10 pre-permuted scales in v96..105.
;   - Mandatory v_nop immediately after EVERY tensor_load_to_lds.
;   - Zero VALU/VMEM/LDS/WMMA hazards (g1250_alu_hazards.py clean).
;
; Build knobs:
;   SH_NR         : 16-row shared chunks per shared WG (1, 2, or 4; default 4 = 64 rows/WG)
;   SH_WTH        : shared W2 global_load_b128 TH hint (0=RT/L2 cached, 1=NT; default 0)
;   DR_S          : routed K-steps per TDM segment (default 2)
;   DR_NB         : routed TDM ring buffers per wave (default 3)
;   DR_WTH        : routed W2 TDM cache flag (default TDM_FLAG_TH_NT = 0x10)
;   DR_STH        : routed W2S global_load TH hint (default 4 = NT_RT)

bits 64
%include "dsv41_w4a8_isa.inc"
%include "dsv41_moe_abi.inc"

%ifndef SH_NR
%define SH_NR 4
%endif
%ifndef SH_WTH
%define SH_WTH 0
%endif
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
%define DR_NOWMMAWAIT 0
%endif

%if SH_NR != 1 && SH_NR != 2 && SH_NR != 4
%error "SH_NR must be 1, 2, or 4"
%endif
%if SH_NR == 1
%define SH_NR_LOG2 0
%define SH_GRP_ROWS 16
%define SH_GRP_SHIFT 4
%elif SH_NR == 2
%define SH_NR_LOG2 1
%define SH_GRP_ROWS 32
%define SH_GRP_SHIFT 5
%else
%define SH_NR_LOG2 2
%define SH_GRP_ROWS 64
%define SH_GRP_SHIFT 6
%endif

%if (DR_S != 2 && DR_S != 4 && DR_S != 5) || (DR_NB < 2 || DR_NB > 3)
%error "DR_S must be 2, 4, or 5; DR_NB in 2..3"
%endif

%define DSV41_DN_SHB_KERNARG_SIZE   224
%define DSV41_DN_SHB_W2_PTR         0xB0
%define DSV41_DN_SHB_W2S_PTR        0xB8
%define DSV41_DN_SHB_M              0xC0
%define DSV41_DN_SHB_FLAGS          0xC4
%define DSV41_DN_SHB_MID_FP8        0xC8
%define DSV41_DN_SHB_MID_SCALE      0xD0

%define DR_SEG_B                (DR_S * 1024)
%define DR_SEG_DW               (DR_S * 256)
%define DR_RING_B               (DR_NB * DR_SEG_B)
%define DR_NSEG                 (20 / DR_S)
%define DR_W2S_B                1280

; ---- LDS Layout (EXACT v4r1_s2nb3 = 71,680 B; shared path reuses 0..SH_NR*12288-1) ----
%define DN_BIG_ROW_STRIDE       144
%define DN_BIG_STEP_BYTES       2304
%define DN_BIG_SCALE_LDS_BASE   11520
%define DR_MID_STRIDE           12288
%define L_W2S                   DR_MID_STRIDE
%define L_TDM                   (L_W2S + 8 * DR_W2S_B)
%define DN_BIG_LDS_BYTES        ((L_TDM + 8 * DR_RING_B + 511) & ~511)
%if (SH_NR * DR_MID_STRIDE) > DN_BIG_LDS_BYTES
%error "Shared MID LDS exceeds routed LDS budget"
%endif
%if DN_BIG_LDS_BYTES > 327680
%error "LDS exceeds 320 KiB"
%endif

; ---- VGPR Layout (106 -> 112 VGPRs = 4 WGs/CU) ----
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

%macro G1250_V_WMMA_SCALE_F32_16X16X128_FP8_FP4_BROW1 6
    dd 0xCC350000
    dd (0x0A020100 | (((%6) & 0xFF) << 9) | ((%5) & 0xFF))
    dd (0xCC334000 | ((%1) & 0xFF))
    dd (0x04020100 | (((%4) & 0xFF) << 18) | (((%3) & 0xFF) << 9) | ((%2) & 0xFF))
%endmacro

%macro R4_DS_STORE_B64 3
    dd (0xD9340000 | ((%3) & 0xFFFF))
    dd ((((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro DR_LOAD_W64 4
%if DR_STH == 0
    R4_GLOBAL_LOAD_B64   %1, %2, %3, %4
%else
    dd (0xEE054000 | ((%3) & 0x7F))
    dd (((DR_STH) << 20) | ((%1) & 0xFF))
    dd ((((%4) & 0xFFFFFF) << 8) | ((%2) & 0xFF))
%endif
%endmacro

%macro DR_LOAD_W128 4
%if DR_STH == 0
    R4_GLOBAL_LOAD_B128  %1, %2, %3, %4
%else
    dd (0xEE05C000 | ((%3) & 0x7F))
    dd (((DR_STH) << 20) | ((%1) & 0xFF))
    dd ((((%4) & 0xFFFFFF) << 8) | ((%2) & 0xFF))
%endif
%endmacro

%macro SH_LOAD_W128 4
%if SH_WTH == 0
    R4_GLOBAL_LOAD_B128  %1, %2, %3, %4
%else
    dd (0xEE05C000 | ((%3) & 0x7F))
    dd (((SH_WTH) << 20) | ((%1) & 0xFF))
    dd ((((%4) & 0xFFFFFF) << 8) | ((%2) & 0xFF))
%endif
%endmacro

; Issue 1D TDM load for routed W2 segment %1 (0..DR_NSEG-1) into ring slot (%1 % DR_NB)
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

%macro DR_LOAD_W_LDS 1
    %assign _lw_seg  ((%1) / DR_S)
    %assign _lw_sub  ((%1) % DR_S)
    %assign _lw_slot (_lw_seg % DR_NB)
    %assign _lw_boff ((_lw_slot * DR_S + _lw_sub) * 1024)
    %assign _lw_vd   (V_W + 8 * ((%1) & 1))
    R4_DS_LOAD_B128      (_lw_vd + 0), V_WLDS, (_lw_boff + 0)
    R4_DS_LOAD_B128      (_lw_vd + 4), V_WLDS, (_lw_boff + 512)
%endmacro

%macro DR_LOAD_WS_LDS_PAIR 1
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

%macro DR_LOAD_A_NR1 1
    %if ((%1) & 1) == 0
        DR_LOAD_A_TASK   0, ((%1) % 5), V_A0, V_SA0
    %else
        DR_LOAD_A_TASK   0, ((%1) % 5), V_A1, V_SA1
    %endif
%endmacro

; Cooperative 8-wave load of chunk %1 MID FP8 + scale into v[%2..%2+11], v[%3]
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
    R4_V_CMP_LT_U32_E32  72, 28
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
    R4_V_ADD_NC_U32_E32  15, R_VSRC(15), 31         ; v31 = min(scale_k, 4) * 4
    G1250_S_WAIT_ALU_VA_VDST0
    R4_GLOBAL_LOAD_B32   (%3), 15, 0, 0
%%skip_load:
%endmacro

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

; Load one FP8 [16x128] shared W2 tile for step %1 (0..19) into V_W0 (v32..47) or V_W1 (v48..63)
; Order: [G0 (+0), G2 (+64), G1 (+32), G3 (+96)]. Uses permanent v8 = lane_row*640 + lane_half*16.
%macro SH_LOAD_W_STEP 1 ; step 0..19
    %assign _sh_t   ((%1) / 5)
    %assign _sh_k   ((%1) % 5)
    %assign _sh_vd  (32 + 16 * ((%1) & 1))
    %assign _sh_off (_sh_k * 128)
    %if _sh_t == 0
        %assign _sh_tb 36
    %elif _sh_t == 1
        %assign _sh_tb 40
    %elif _sh_t == 2
        %assign _sh_tb 44
    %else
        %assign _sh_tb 64
    %endif
    SH_LOAD_W128         (_sh_vd + 0),  8, _sh_tb, (_sh_off + 0)
    SH_LOAD_W128         (_sh_vd + 4),  8, _sh_tb, (_sh_off + 64)
    SH_LOAD_W128         (_sh_vd + 8),  8, _sh_tb, (_sh_off + 32)
    SH_LOAD_W128         (_sh_vd + 12), 8, _sh_tb, (_sh_off + 96)
%endmacro

; Flush 1 output tile (16 cols at byte_off %3) for shared chunk %1 (0..SH_NR-1) from acc_v %2
; Uses contiguous rows: tok_row = s100 + r*16 + v11 (lane_half*8) + _i.
; Always exits with S_EXEC_LO == 0xFFFFFFFF.
%macro SH_FLUSH_TILE_CHUNK 3 ; r, acc_v, byte_off
    R4_S_CMP_EQ_U32      (90 + (%1)), R_IMM(0)
    R4_S_CBRANCH_SCC1    %%sh_ft_done
    %if (%1) == 0
        R4_S_MOV_B32     71, 100
    %else
        R4_S_ADD_CO_U32  71, 100, R_IMM((%1) * 16)
    %endif
    R4_V_ADD_NC_U32_E32  15, 71, 11                 ; v15 = tok_base_r + lane_half * 8
    R4_S_CMP_LT_U32      (90 + (%1)), R_IMM(8)
    G1250_S_CSELECT_B32  68, (90 + (%1)), R_IMM(8)  ; nrows_lo = min(n_toks, 8)
    R4_S_SUB_CO_U32      70, (90 + (%1)), R_IMM(8)
    R4_S_CMP_LT_U32      (90 + (%1)), R_IMM(8)
    G1250_S_CSELECT_B32  70, R_IMM(0), 70           ; nrows_hi = max(n_toks - 8, 0)
    %assign _i 0
    %rep 8
        %if _i > 0
            R4_S_CMP_LT_U32      R_IMM(_i), 68
            R4_S_CBRANCH_SCC0    %%sh_ft_restore
        %endif
        R4_S_CMP_EQ_U32      70, R_IMM(_i)
        R4_S_CBRANCH_SCC0    %%sh_ft_same_%[_i]
        %if _i > 0
            G1250_S_WAIT_XCNT    0
        %endif
        R4_S_MOV_B32_LIT     S_EXEC_LO, 0x0000FFFF
%%sh_ft_same_%[_i]:
        %if _i == 0
            R4_V_MUL_LO_U32      (16 + _i), R_VSRC(15), 21
        %else
            R4_V_ADD_NC_U32_E32  (16 + _i), R_IMM(_i), 15
            R4_V_MUL_LO_U32      (16 + _i), R_VSRC(16 + _i), 21
        %endif
        R4_V_ADD_NC_U32_E32  (16 + _i), R_VSRC(16 + _i), 12
        R4_V_LSHLREV_B32_E32 (16 + _i), R_IMM(2), (16 + _i)
        G1250_S_WAIT_ALU_VA_VDST0
        G1250_GLOBAL_ATOMIC_ADD_F32_DEV (16 + _i), ((%2) + _i), 18, (%3)
        %assign _i _i + 1
    %endrep
%%sh_ft_restore:
    R4_S_CMP_LT_U32      (90 + (%1)), R_IMM(16)
    R4_S_CBRANCH_SCC0    %%sh_ft_done
    G1250_S_WAIT_XCNT    0
    R4_S_MOV_B32_LIT     S_EXEC_LO, 0xFFFFFFFF
%%sh_ft_done:
%endmacro

; Full 4-tile epilogue for SH_NR == 1 (all 4 tiles in v64..95)
%macro SH_EP_ALL4_NR1 0
    R4_V_ADD_NC_U32_E32  15, 100, 11                ; v15 = tok_base + lane_half * 8
    R4_S_CMP_LT_U32      90, R_IMM(8)
    G1250_S_CSELECT_B32  68, 90, R_IMM(8)
    R4_S_SUB_CO_U32      70, 90, R_IMM(8)
    R4_S_CMP_LT_U32      90, R_IMM(8)
    G1250_S_CSELECT_B32  70, R_IMM(0), 70
    %assign _i 0
    %rep 8
        %if _i > 0
            R4_S_CMP_LT_U32      R_IMM(_i), 68
            R4_S_CBRANCH_SCC0    .dn_done
        %endif
        R4_S_CMP_EQ_U32      70, R_IMM(_i)
        R4_S_CBRANCH_SCC0    %%sh1_same_%[_i]
        %if _i > 0
            G1250_S_WAIT_XCNT    0
        %endif
        R4_S_MOV_B32_LIT     S_EXEC_LO, 0x0000FFFF
%%sh1_same_%[_i]:
        %if _i == 0
            R4_V_MUL_LO_U32      (16 + _i), R_VSRC(15), 21
        %else
            R4_V_ADD_NC_U32_E32  (16 + _i), R_IMM(_i), 15
            R4_V_MUL_LO_U32      (16 + _i), R_VSRC(16 + _i), 21
        %endif
        R4_V_ADD_NC_U32_E32  (16 + _i), R_VSRC(16 + _i), 12
        R4_V_LSHLREV_B32_E32 (16 + _i), R_IMM(2), (16 + _i)
        G1250_S_WAIT_ALU_VA_VDST0
        G1250_GLOBAL_ATOMIC_ADD_F32_DEV (16 + _i), (64 + _i), 18, 0
        G1250_GLOBAL_ATOMIC_ADD_F32_DEV (16 + _i), (72 + _i), 18, 64
        G1250_GLOBAL_ATOMIC_ADD_F32_DEV (16 + _i), (80 + _i), 18, 128
        G1250_GLOBAL_ATOMIC_ADD_F32_DEV (16 + _i), (88 + _i), 18, 192
        %assign _i _i + 1
    %endrep
%endmacro

; Full 4-tile epilogue for routed nr == 1 path (exact v4r1_s2nb3)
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

DSV41_GFX1250_KDESC DSV41_DN_SHB_KERNARG_SIZE, DN_BIG_LDS_BYTES, DN_BIG_VGPR_COUNT, _dn_v4r_sh_start, _dn_v4r_sh_end

_dn_v4r_sh_start:
    G1250_ENTRY_PREFETCH_SE 80
    R4_S_MOV_B32         2, S_TTMP9

    R4_S_LOAD_B256       8,  0, 0x00                ; mid_fp8, mid_scale, w2_fp4, w2_scale
    R4_S_LOAD_B256       16, 0, 0x20                ; task_list, out_ptr, n_tasks, H, I_local, mid_k_stride
    R4_S_LOAD_B128       24, 0, 0x40                ; mid_s_stride, exp_w_stride, exp_s_stride, out_mode
    R4_S_LOAD_B128       28, 0, 0x50                ; w2_row_bytes, w2_s_row_bytes, n_tasks_ptr
    R4_S_LOAD_B64        34, 0, DSV41_DN_SHB_M      ; s34 = sh_M, s35 = sh_flags
    G1250_S_WAIT_XCNT    0
    R4_S_WAIT_KMCNT      0

    R4_V_READFIRSTLANE_B32 3, 0
    R4_S_LSHR_B32        3, 3, R_IMM(5)             ; s3 = wave_id (0..7)
    G1250_S_WAIT_ALU_VM_VSRC0
    R4_V_AND_B32_E32     0, R_IMM(31), 0            ; v0 = lane_id (0..31)

    ; Stride & flags guards
    R4_S_CMP_EQ_U32      35, R_IMM(0)               ; sh_flags must be 0
    R4_S_CBRANCH_SCC0    .early_exit
    R4_S_CMP_EQ_U32      29, R_IMM(20)
    R4_S_CBRANCH_SCC0    .early_exit
%if DR_S == 2 || DR_S == 4
    R4_S_MOV_B32_LIT     72, 320
    R4_S_CMP_EQ_U32      28, 72
    R4_S_CBRANCH_SCC0    .early_exit
%endif

    ; out_mode guard (0 or 2; shared requires mode 2)
    R4_S_CMP_EQ_U32      27, R_IMM(DSV41_MOE_DN_OUT_ATOMIC_F32)
    R4_S_CBRANCH_SCC1    .mode_ok
    R4_S_CMP_EQ_U32      27, R_IMM(DSV41_MOE_DN_OUT_PICK_F32)
    R4_S_CBRANCH_SCC0    .early_exit
    R4_S_CMP_EQ_U32      34, R_IMM(0)               ; PICK_F32 forbids sh_M != 0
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

    ; Front-of-grid split: group_id < n_sh_groups -> shared FP8xFP8; else routed t0 = group_id - n_sh_groups
    R4_S_ADD_CO_U32      68, 34, R_IMM(SH_GRP_ROWS - 1)
    R4_S_LSHR_B32        68, 68, R_IMM(SH_GRP_SHIFT) ; s68 = n_sh_groups = ceil(sh_M / (16 * SH_NR))
    R4_S_CMP_LT_U32      30, 68
    R4_S_CBRANCH_SCC1    .shared_entry
    R4_S_SUB_CO_U32      30, 30, 68                 ; t0 = group_id - n_sh_groups

    R4_S_CMP_LT_U32      30, 20                     ; t0 < n_tasks
    R4_S_CBRANCH_SCC0    .early_exit

    ; ========================================================================
    ; Routed Path (100% EXACT v4r1_s2nb3: DR_RT=1, DR_S=2, DR_NB=3)
    ; ========================================================================
    R4_S_MOV_B32_LIT     67, DSV41_TASK_SIZE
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

    R4_S_CMP_EQ_U32      27, R_IMM(DSV41_MOE_DN_OUT_ATOMIC_F32)
    R4_S_CBRANCH_SCC1    .load_tok0_bg
    G1250_S_LOAD_B512    48, 100, DSV41_TASK_PICK_INDICES
    R4_S_BRANCH          .bg_ids_issued
.load_tok0_bg:
    G1250_S_LOAD_B512    48, 100, DSV41_TASK_TOK_INDICES
.bg_ids_issued:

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
    R4_S_ADD_CO_U32      38, 14, 72
    R4_S_ADD_CO_CI_U32   39, 15, 73

    R4_S_LSHL_B32        70, 28, R_IMM(4)
    R4_S_MOV_B32         36, 12
    R4_S_MOV_B32         37, 13
    R4_S_ADD_CO_U32      40, 36, 70
    R4_S_ADD_CO_CI_U32   41, 37, R_IMM(0)
    R4_S_ADD_CO_U32      44, 40, 70
    R4_S_ADD_CO_CI_U32   45, 41, R_IMM(0)
    R4_S_ADD_CO_U32      64, 44, 70
    R4_S_ADD_CO_CI_U32   65, 45, R_IMM(0)

    R4_S_MOV_B32         76, R_IMM(1)
    R4_S_MOV_B32_LIT     80, 0x00020000
    R4_S_MOV_B32_LIT     81, (DR_SEG_DW << 16)
    R4_S_MOV_B32_LIT     82, 0x00010000
    R4_S_MOV_B32_LIT     83, (DR_SEG_DW << 16)
    R4_S_MOV_B32         84, R_IMM(1)
    R4_S_MOV_B32_LIT     85, DR_SEG_DW
    R4_S_MOV_B32_LIT     86, 0x00010000
    R4_S_MOV_B32         87, R_IMM(0)

    R4_S_MOV_B32_LIT     72, DR_W2S_B
    R4_S_MUL_I32         89, 3, 72
    R4_S_MOV_B32_LIT     72, L_W2S
    R4_S_ADD_CO_U32      89, 89, 72

    R4_S_MOV_B32_LIT     72, DR_RING_B
    R4_S_MUL_I32         88, 3, 72
    R4_S_MOV_B32_LIT     72, L_TDM
    R4_S_ADD_CO_U32      88, 88, 72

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

    R4_V_AND_B32_E32     1, R_IMM(15), 0
    R4_V_LSHRREV_B32_E32 2, R_IMM(4), 0
    R4_S_AND_B32         4, 3, R_IMM(3)
    R4_S_LSHR_B32        5, 3, R_IMM(2)

    R4_S_LSHL_B32        73, 4, R_IMM(2)
    R4_V_LSHRREV_B32_E32 28, R_IMM(3), 0
    R4_V_ADD_NC_U32_E32  28, 73, 28
    R4_V_AND_B32_E32     30, R_IMM(7), 0
    R4_V_LSHLREV_B32_E32 30, R_IMM(4), 30

    R4_S_MOV_B32_LIT     74, DN_BIG_ROW_STRIDE
    R4_V_MUL_LO_U32      14, R_VSRC(28), 74
    R4_V_ADD_NC_U32_E32  14, R_VSRC(14), 30
    R4_S_MOV_B32_LIT     75, DN_BIG_STEP_BYTES
    R4_S_MUL_I32         75, 5, 75
    R4_V_ADD_NC_U32_E32  14, 75, 14

    R4_S_LSHL_B32        73, 4, R_IMM(1)
    R4_V_ADD_NC_U32_E32  15, 73, 2
    R4_V_MOV_B32_E32     31, R_IMM(4)
    R4_V_CMP_LT_U32_E32  R_IMM(4), 15
    R4_V_CNDMASK_B32_E32 31, R_VSRC(15), 31
    R4_V_LSHLREV_B32_E32 31, R_IMM(2), 31
    R4_V_LSHLREV_B32_E32 7,  R_IMM(6), 15
    R4_V_LSHLREV_B32_E32 29, R_IMM(2), 1
    R4_V_ADD_NC_U32_E32  7,  R_VSRC(7), 29
    R4_S_MOV_B32_LIT     32, DSV41_WMMA_SCALE_PERM

    DR_ISSUE_MID_LOAD    0, 16, 12

    R4_V_LSHLREV_B32_E32 3,  R_IMM(4), 0
    R4_V_LSHLREV_B32_E32 10, R_IMM(3), 0
    G1250_S_WAIT_ALU_VA_VDST0
    DR_LOAD_W128         96,  3,  38, 0
    DR_LOAD_W128         100, 3,  38, 512
    DR_LOAD_W64          104, 10, 38, 1024

    R4_V_ADD_NC_U32_E32  V_WLDS, 88, 3
    R4_V_ADD_NC_U32_E32  11, 89, 3
    R4_V_LSHLREV_B32_E32 4,  R_IMM(2), 0
    R4_V_ADD_NC_U32_E32  V_WSLDS, 89, 4
    R4_V_LSHLREV_B32_E32 6,  R_IMM(2), 1
    R4_S_MOV_B32_LIT     74, DN_BIG_ROW_STRIDE
    R4_V_MUL_LO_U32      5, R_VSRC(1), 74
    R4_V_LSHLREV_B32_E32 28, R_IMM(4), 2
    R4_V_ADD_NC_U32_E32  5, R_VSRC(5), 28

    %assign _r 64
    %rep 32
        R4_V_MOV_B32_E32 _r, R_IMM(0)
        %assign _r _r + 1
    %endrep

    R4_S_WAIT_LOADCNT    3
    DR_STORE_MID_LDS     0, 16, 12

    R4_S_WAIT_DSCNT      0
    G1250_S_BARRIER_SIGNAL -1
    G1250_S_BARRIER_WAIT   -1

    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_NC_U32_E32  10, 89, 10
    %assign _r 96
    %rep 10
        R4_V_PERM_B32    _r, R_VSRC(_r), R_VSRC(_r), 32
        %assign _r _r + 1
    %endrep
    G1250_S_WAIT_ALU_VA_VDST0
    R4_DS_STORE_B128     11, 96,  0
    R4_DS_STORE_B128     11, 100, 512
    R4_DS_STORE_B64      10, 104, 1024

    %assign _rt0 (DR_NSEG - 1)
    %if _rt0 > DR_NB - 1
        %assign _rt0 (DR_NB - 1)
    %endif
    G1250_S_WAIT_TENSORCNT _rt0
    R4_S_WAIT_DSCNT      0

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
    R4_V_ADD_NC_U32_E32  12, 69, 1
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

    ; ========================================================================
    ; Shared FP8xFP8 Path (wg_id < n_sh_groups * (H >> 9); SH_NR chunks/WG)
    ; ========================================================================
.shared_entry:
    R4_S_LOAD_B128       12, 0, DSV41_DN_SHB_W2_PTR ; s[12:13] = sh_w2_ptr, s[14:15] = sh_w2s_ptr
    R4_S_LOAD_B128       36, 0, DSV41_DN_SHB_MID_FP8; s[36:37] = sh_mid_fp8, s[38:39] = sh_mid_scale
    R4_S_WAIT_KMCNT      0

    G1250_S_CMP_EQ_U64_ZERO 12
    R4_S_CBRANCH_SCC1    .early_exit
    G1250_S_CMP_EQ_U64_ZERO 14
    R4_S_CBRANCH_SCC1    .early_exit

    ; Select shared activation source: sh_mid_fp8 != 0 -> B_SH_ACT (contiguous [sh_M, 640]);
    ; else -> base.mid_fp8 / base.mid_scale at slot_id = n_tasks + sh_group*SH_NR + r.
    R4_S_LSHL_B32        66, 30, R_IMM(SH_NR_LOG2)  ; sh_group * SH_NR
    G1250_S_CMP_EQ_U64_ZERO 36
    R4_S_CBRANCH_SCC1    .sh_use_moe_act
    G1250_S_CMP_EQ_U64_ZERO 38                      ; require sh_mid_scale != 0 when sh_mid_fp8 != 0
    R4_S_CBRANCH_SCC1    .early_exit
    R4_S_MOV_B32         8,  36
    R4_S_MOV_B32         9,  37
    R4_S_MOV_B32         10, 38
    R4_S_MOV_B32         11, 39
    R4_S_BRANCH          .sh_src_ready
.sh_use_moe_act:
    R4_S_ADD_CO_U32      66, 66, 20                 ; n_tasks + sh_group * SH_NR
.sh_src_ready:

    ; Compute s100 = group_tok_base = sh_group * SH_NR * 16, and s[90+r] = n_toks[r], s[94+r] = slot_id[r]
    R4_S_LSHL_B32        100, 30, R_IMM(SH_GRP_SHIFT)
    %assign _r 0
    %rep SH_NR
        %if _r == 0
            R4_S_MOV_B32     72, 100
            R4_S_MOV_B32     (94 + _r), 66
        %else
            R4_S_ADD_CO_U32  72, 100, R_IMM(_r * 16)
            R4_S_ADD_CO_U32  (94 + _r), 66, R_IMM(_r)
        %endif
        R4_S_SUB_CO_U32      73, 34, 72             ; sh_M - tok_base_r
        R4_S_CMP_LT_U32      72, 34                 ; tok_base_r < sh_M ?
        G1250_S_CSELECT_B32  73, 73, R_IMM(0)
        R4_S_CMP_LT_U32      73, R_IMM(16)
        G1250_S_CSELECT_B32  (90 + _r), 73, R_IMM(16)
        %assign _r _r + 1
    %endrep

    ; Compute wave column base s69 = n_blk * 512 + wave_id * 64
    R4_S_LSHL_B32        69, 31, R_IMM(9)
    R4_S_LSHL_B32        72, 3,  R_IMM(6)
    R4_S_ADD_CO_U32      69, 69, 72                 ; s69 = n_base (PERMANENT)

    ; sh_w2_ptr += n_base * 640 (64-bit)
    R4_S_MOV_B32_LIT     70, 640
    R4_S_MUL_I32         72, 69, 70
    G1250_S_MUL_HI_U32   73, 69, 70
    R4_S_ADD_CO_U32      12, 12, 72
    R4_S_ADD_CO_CI_U32   13, 13, 73

    ; sh_w2s_ptr += (n_base >> 5) * 20 (64-bit)
    R4_S_LSHR_B32        72, 69, R_IMM(5)
    R4_S_MUL_I32         73, 72, R_IMM(20)
    R4_S_ADD_CO_U32      14, 14, 73
    R4_S_ADD_CO_CI_U32   15, 15, R_IMM(0)

    ; Preload ALL 10 UE8M0 scale dwords for this wave's 64 cols (tiles 0+1 at +0..+16, tiles 2+3 at +20..+36)
    %assign _si 0
    %rep 10
        R4_S_LOAD_B32    (48 + _si), 14, (_si * 4)
        %assign _si _si + 1
    %endrep

    ; 4 tile base pointers: +0, +10240, +20480, +30720 (16 * 640 = 10240)
    R4_S_MOV_B32_LIT     70, 10240
    R4_S_MOV_B32         36, 12
    R4_S_MOV_B32         37, 13
    R4_S_ADD_CO_U32      40, 36, 70
    R4_S_ADD_CO_CI_U32   41, 37, R_IMM(0)
    R4_S_ADD_CO_U32      44, 40, 70
    R4_S_ADD_CO_CI_U32   45, 41, R_IMM(0)
    R4_S_ADD_CO_U32      64, 44, 70
    R4_S_ADD_CO_CI_U32   65, 45, R_IMM(0)

    ; ---- Stage A: Cooperative 8-Wave Load of Shared MID[0..SH_NR-1] into LDS ----
    R4_V_AND_B32_E32     1, R_IMM(15), 0            ; v1 = lane_row (0..15)
    R4_V_LSHRREV_B32_E32 2, R_IMM(4), 0             ; v2 = lane_half (0..1)
    R4_S_AND_B32         4, 3, R_IMM(3)             ; s4 = wave & 3
    R4_S_LSHR_B32        5, 3, R_IMM(2)             ; s5 = wave >> 2

    R4_S_LSHL_B32        73, 4, R_IMM(2)
    R4_V_LSHRREV_B32_E32 28, R_IMM(3), 0
    R4_V_ADD_NC_U32_E32  28, 73, 28
    R4_V_AND_B32_E32     30, R_IMM(7), 0
    R4_V_LSHLREV_B32_E32 30, R_IMM(4), 30

    R4_S_MOV_B32_LIT     74, DN_BIG_ROW_STRIDE
    R4_V_MUL_LO_U32      14, R_VSRC(28), 74
    R4_V_ADD_NC_U32_E32  14, R_VSRC(14), 30
    R4_S_MOV_B32_LIT     75, DN_BIG_STEP_BYTES
    R4_S_MUL_I32         75, 5, 75
    R4_V_ADD_NC_U32_E32  14, 75, 14

    R4_S_LSHL_B32        73, 4, R_IMM(1)
    R4_V_ADD_NC_U32_E32  15, 73, 2
    R4_V_MOV_B32_E32     31, R_IMM(4)
    R4_V_CMP_LT_U32_E32  R_IMM(4), 15
    R4_V_CNDMASK_B32_E32 31, R_VSRC(15), 31
    R4_V_LSHLREV_B32_E32 31, R_IMM(2), 31
    R4_V_LSHLREV_B32_E32 7,  R_IMM(6), 15
    R4_V_LSHLREV_B32_E32 29, R_IMM(2), 1
    R4_V_ADD_NC_U32_E32  7,  R_VSRC(7), 29
    R4_S_MOV_B32_LIT     32, DSV41_WMMA_SCALE_PERM

%if SH_NR == 1
    DR_ISSUE_MID_LOAD    0, 16, 12
    R4_S_WAIT_LOADCNT    0
    DR_STORE_MID_LDS     0, 16, 12
%elif SH_NR == 2
    DR_ISSUE_MID_LOAD    0, 16, 12
    G1250_S_WAIT_XCNT    0
    G1250_S_WAIT_ALU_VM_VSRC0
    DR_ISSUE_MID_LOAD    1, 48, 60
    R4_S_WAIT_LOADCNT    0
    DR_STORE_MID_LDS     0, 16, 12
    DR_STORE_MID_LDS     1, 48, 60
%else
    ; SH_NR == 4: load+store r=0,1 then r=2,3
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
    G1250_S_WAIT_XCNT    0
    G1250_S_WAIT_ALU_VM_VSRC0
    DR_ISSUE_MID_LOAD    3, 48, 60
    R4_S_WAIT_LOADCNT    0
    DR_STORE_MID_LDS     2, 16, 12
    DR_STORE_MID_LDS     3, 48, 60
%endif

    R4_S_WAIT_DSCNT      0
    G1250_S_BARRIER_SIGNAL -1
    G1250_S_BARRIER_WAIT   -1

    ; Precompute permanent K-loop & epilogue offsets
    ;   v5  = lane_row * 144 + lane_half * 16 (A LDS addr)
    ;   v6  = lane_row * 4                    (sA LDS addr)
    ;   v8  = lane_row * 640 + lane_half * 16 (W_SH8_DN per-lane byte offset)
    ;   v11 = lane_half * 8                   (epilogue row half offset)
    ;   v12 = n_base + lane_row               (epilogue output col)
    R4_V_LSHLREV_B32_E32 6,  R_IMM(2), 1
    R4_V_LSHLREV_B32_E32 11, R_IMM(3), 2
    R4_V_ADD_NC_U32_E32  12, 69, 1
    R4_V_LSHLREV_B32_E32 28, R_IMM(4), 2
    R4_S_MOV_B32_LIT     74, DN_BIG_ROW_STRIDE
    R4_V_MUL_LO_U32      5, R_VSRC(1), 74
    R4_V_ADD_NC_U32_E32  5, R_VSRC(5), 28
    R4_S_MOV_B32_LIT     74, 640
    R4_V_MUL_LO_U32      8, R_VSRC(1), 74
    R4_V_ADD_NC_U32_E32  8, R_VSRC(8), 28
    G1250_S_WAIT_ALU_VA_VDST0

    ; Prefetch step 0 W_SH8_DN (tile 0, k=0 -> V_W0 = v32..47)
    SH_LOAD_W_STEP       0

    ; Pre-permute all 10 shared W2 scales ONCE into v96..105 (hidden under step 0 W load.)
    R4_S_WAIT_KMCNT      0
    %assign _si 0
    %rep 10
        R4_V_MOV_B32_E32 (96 + _si), (48 + _si)
        R4_V_PERM_B32    (96 + _si), R_VSRC(96 + _si), R_VSRC(96 + _si), 32
        %assign _si _si + 1
    %endrep

    ; Zero accumulators v64..95
    %assign _z 64
    %rep 32
        R4_V_MOV_B32_E32 _z, R_IMM(0)
        %assign _z _z + 1
    %endrep

    ; ---- Stage B: Double-Buffered FP8xFP8 Compute Loop (20 steps = 4 tiles x 5 K-steps) ----
%if SH_NR == 1
    %assign _j 0
    %rep 20
        %assign _t   (_j / 5)
        %assign _k   (_j % 5)
        %assign _wc  (32 + 16 * (_j & 1))
        %assign _ws  (96 + (_t / 2) * 5 + _k)
        R4_S_WAIT_LOADCNT    0
        G1250_S_WAIT_ALU_VA_VDST0
        %if _j + 1 < 20
            SH_LOAD_W_STEP   (_j + 1)
        %endif
        DR_LOAD_A_TASK       0, _k, V_A0, V_SA0
        R4_S_WAIT_DSCNT      0
        G1250_WMMA_F8F8_16x16x128 (64 + 8 * _t), V_A0, _wc, (64 + 8 * _t), V_SA0, _ws
        G1250_WMMA_WAIT_VALU_MIXED
        %assign _j _j + 1
    %endrep
    SH_EP_ALL4_NR1
    R4_S_BRANCH          .dn_done
%else
    %assign _j 0
    %rep 20
        %assign _t   (_j / 5)
        %assign _k   (_j % 5)
        %assign _wc  (32 + 16 * (_j & 1))
        %assign _ws  (96 + (_t / 2) * 5 + _k)
        R4_S_WAIT_LOADCNT    0
        G1250_S_WAIT_ALU_VA_VDST0
        %if _j + 1 < 20
            SH_LOAD_W_STEP   (_j + 1)
        %endif
        %assign _r 0
        %rep SH_NR
            %if _r > 0
                R4_S_CMP_EQ_U32      (90 + _r), R_IMM(0)
                R4_S_CBRANCH_SCC1    .sh_r_done_%[_j]
                G1250_S_WAIT_ALU_VA_VDST0
            %endif
            DR_LOAD_A_TASK       _r, _k, V_A0, V_SA0
            R4_S_WAIT_DSCNT      0
            G1250_WMMA_F8F8_16x16x128 (64 + 8 * _r), V_A0, _wc, (64 + 8 * _r), V_SA0, _ws
            G1250_WMMA_WAIT_VALU_MIXED
            %assign _r _r + 1
        %endrep
.sh_r_done_%[_j]:
        %if _k == 4
            ; Flush tile _t across all active chunks r = 0..SH_NR-1 (uses v16..23; preserves v32..63.)
            %assign _r 0
            %rep SH_NR
                SH_FLUSH_TILE_CHUNK _r, (64 + 8 * _r), (_t * 64)
                %if _r + 1 < SH_NR
                    G1250_S_WAIT_XCNT    0
                    G1250_S_WAIT_ALU_VM_VSRC0
                %endif
                %assign _r _r + 1
            %endrep
            %if _t < 3
                G1250_S_WAIT_XCNT    0
                G1250_S_WAIT_ALU_VM_VSRC0
                %assign _z 64
                %rep (8 * SH_NR)
                    R4_V_MOV_B32_E32 _z, R_IMM(0)
                    %assign _z _z + 1
                %endrep
            %endif
        %endif
        %assign _j _j + 1
    %endrep
    R4_S_BRANCH          .dn_done
%endif

.dn_done:
    R4_S_WAIT_STORECNT   0
.early_exit:
    G1250_S_SENDMSG_DEALLOC_VGPRS
    R4_S_ENDPGM
_dn_v4r_sh_end:
