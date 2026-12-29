; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Expert down projection (W4A8, more than 96 rows), 256 threads a group, n_tasks * (H / 512) groups, LDS 12,288 B.
; ABI: 176-byte Dsv41MoeDnArgs, weights in the 16xK128 tiles of dn_pack_tp4. out_mode 0: one f32 row per pick.
; out_mode 2: device-coherent f32 atomic add into the token row. Any other mode leaves before it reads anything.
; The eight waves load the whole MID task once into LDS, padded to 144 B a row so that the store and the WMMA loads
; have no bank conflict. Each wave then owns 64 output columns. The weights of a wave come in one 20 KiB run;
; DR_DW, DR_WTH, DR_EARLY_W, DR_OPT and DR_COMPACT128 set how the run is split.

bits 64
%ifndef DSV41_MOE_CACHED
%define DSV41_MOE_CACHED 1
%endif
%include "dsv41_w4a8_isa.inc"
%include "dsv41_moe_abi.inc"

%define DN_BIG_LDS_BYTES        12288       ; 5*2304 (11520) FP8 + 6*64 (384) scale + 384 pad
%define DN_BIG_VGPR_COUNT       ((DR_VTOP + 15) & ~15)
%define DN_BIG_ROW_STRIDE       144         ; 128 B + 16 B bank-conflict-free pad
%define DN_BIG_STEP_BYTES       2304        ; 16 * 144 B per K-step in LDS
%define DN_BIG_SCALE_LDS_BASE   11520       ; 5 * 2304 B

%ifndef DR_DW
%define DR_DW 8
%endif
%ifndef DR_WTH
%define DR_WTH 0
%endif
%ifndef DR_EARLY_W
%define DR_EARLY_W 0
%endif
%ifndef DR_OPT
%define DR_OPT 0
%endif
%ifndef DR_COMPACT128
%define DR_COMPACT128 0
%endif
%if DR_DW < 4 || DR_DW > 20
%error "DR_DW must be in 4..20"
%endif
%if DR_COMPACT128 && DR_DW > 6
%error "DR_COMPACT128 requires DR_DW <= 6"
%endif
%if DR_WTH != 0 && DR_WTH != 1 && DR_WTH != 4
%error "DR_WTH must be 0 (RT), 1 (TH_LOAD_NT), or 4 (TH_LOAD_NT_RT)"
%endif
%if DR_EARLY_W && DR_DW > 16
%error "DR_EARLY_W requires DR_DW <= 16 (keeps v12..v15 free during Stage A)"
%endif
%if DR_EARLY_W && (3 + 3 * DR_DW) > 63
%error "LOADCNT overflow: 3 + 3*DR_DW must be <= 63"
%endif
%if (3 * DR_DW) > 63
%error "LOADCNT overflow: 3*DR_DW must be <= 63"
%endif

; Weight ring register mapping (all b128 / WMMA operands strictly even-aligned.):
;   DR_COMPACT128=1 (DR_DW<=6):
;       slots 0..3 = v[32..63] + v[8..11]; slot 4 = v[112..119] + v0; slot 5 = v[120..127] + v6
;       A slot 0 = v[16..31] + v7; A slot 1 = v[96..111] + v13 (dead after MID wait); LDS sA uses v4 (== v6)
;       Total: 128 VGPRs (8 waves/SIMD = 4 WGs/CU), 100% disjoint from MID loads (safe with DR_EARLY_W=1).
;   DR_COMPACT128=0, DR_DW <= 16:
;       slots 0..3 = v[32..63] + v[8..11]; slots 4.. = v[114..], scales after them (v12..v15 free.)
;   DR_COMPACT128=0, DR_DW >  16:
;       slots 0..3 = v[32..63] + v[8..11]; slots 4.. = v[114..] (even-aligned.);
;       scale 4 = v113, scales 5..8 = v[12..15] (dead after Stage A.), scales 9.. = v[114 + 8*(DR_DW-4) + (sl-9)]
%if DR_COMPACT128
%define DR_VTOP (112 + 8 * (DR_DW - 4))
%elif DR_DW <= 16
%define DR_VTOP (114 + 9 * (DR_DW - 4))
%else
%define DR_VTOP (114 + 8 * (DR_DW - 4) + (DR_DW - 9))
%endif
%if DR_VTOP > 256
%error "VGPR overflow: DR_VTOP > 256"
%endif

%macro DR_SLOT 1                                ; step -> _wv (data), _wc (scale)
    %assign _sl ((%1) % DR_DW)
    %if _sl < 4
        %assign _wv (32 + 8 * _sl)
        %assign _wc (8 + _sl)
    %elif DR_COMPACT128
        %assign _wv (112 + 8 * (_sl - 4))
        %if _sl == 4
            %assign _wc 0
        %else
            %assign _wc 6
        %endif
    %elif DR_DW <= 16
        %assign _wv (114 + 8 * (_sl - 4))
        %assign _wc (114 + 8 * (DR_DW - 4) + (_sl - 4))
    %else
        %assign _wv (114 + 8 * (_sl - 4))
        %if _sl == 4
            %assign _wc 113
        %elif _sl < 9
            %assign _wc (12 + (_sl - 5))
        %else
            %assign _wc (114 + 8 * (DR_DW - 4) + (_sl - 9))
        %endif
    %endif
%endmacro

%macro DR_LOAD_W128 4 ; vdst(4), vaddr, saddr, offset
    dd (0xEE05C000 | ((%3) & 0x7F))
    dd (((DR_WTH) << 20) | ((%1) & 0xFF))
    dd ((((%4) & 0xFFFFFF) << 8) | ((%2) & 0xFF))
%endmacro
%macro DR_LOAD_W32 4 ; vdst, vaddr, saddr, offset
    dd (0xEE050000 | ((%3) & 0x7F))
    dd (((DR_WTH) << 20) | ((%1) & 0xFF))
    dd ((((%4) & 0xFFFFFF) << 8) | ((%2) & 0xFF))
%endmacro

%macro DR_LOAD_W 1                              ; step 0..19: tile = step / 5, K-step = step % 5
    DR_SLOT %1
    %assign _wt ((%1) / 5)
    %assign _wk ((%1) % 5)
    %if _wt == 3
        %assign _wb 64
    %else
        %assign _wb (36 + 4 * _wt)
    %endif
    DR_LOAD_W128 _wv, 3, _wb, (_wk * 1024)
    DR_LOAD_W128 (_wv + 4), 3, _wb, (_wk * 1024 + 512)
    DR_LOAD_W32  _wc, 4, (_wb + 2), (_wk * 64)
%endmacro

%macro DR_ASLOT 1
    %if ((%1) & 1) == 0
        %assign _av 16
        %assign _ac 7
    %else
        %assign _av 96
        %if DR_COMPACT128
            %assign _ac 13
        %else
            %assign _ac 112
        %endif
    %endif
%endmacro

%macro DR_LOAD_A 1
    DR_ASLOT %1
    %assign _ak ((%1) % 5)
    DS_LOAD_B128         _av,        5, (_ak * DN_BIG_STEP_BYTES + 0)
    DS_LOAD_B128         (_av + 4),  5, (_ak * DN_BIG_STEP_BYTES + 64)
    DS_LOAD_B128         (_av + 8),  5, (_ak * DN_BIG_STEP_BYTES + 32)
    DS_LOAD_B128         (_av + 12), 5, (_ak * DN_BIG_STEP_BYTES + 96)
    %if DR_COMPACT128
        R4_DS_LOAD_B32   _ac, 4, (DN_BIG_SCALE_LDS_BASE + _ak * 64)
    %else
        R4_DS_LOAD_B32   _ac, 6, (DN_BIG_SCALE_LDS_BASE + _ak * 64)
    %endif
%endmacro

; ============================================================================
; 256-Byte AMDHSA Kernel Descriptor
; ============================================================================
DSV41_GFX1250_KDESC DSV41_DN_KERNARG_SIZE, DN_BIG_LDS_BYTES, DN_BIG_VGPR_COUNT, _dn_big_code_start, _dn_big_code_end

_dn_big_code_start:
    ; LLVM 24 gfx1250 HSA kernel entry sequence (dedicated scratch pair s[80:81])
    G1250_ENTRY_PREFETCH_SE 80

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid = task_id * n_wgs_per_task + n_grp

    ; Load base 96-byte Dsv41MoeDnArgs from s[0:1]
    R4_S_LOAD_B256       8,  0, 0x00                ; s[8:15]  = mid_fp8, mid_scale, w2_fp4, w2_scale
    R4_S_LOAD_B256       16, 0, 0x20                ; s[16:23] = task_list, out_ptr, n_tasks, H, I_local, mid_k_stride
    R4_S_LOAD_B128       24, 0, 0x40                ; s[24:27] = mid_s_stride, exp_w_stride, exp_s_stride, out_mode
    R4_S_LOAD_B128       28, 0, 0x50                ; s[28:31] = w2_row_bytes, w2_s_row_bytes, n_tasks_ptr (u64)
    G1250_S_WAIT_XCNT    0                          ; drain entry prefetch XCNT under SMEM latency
    R4_S_WAIT_KMCNT      0

    ; 8-Wave WG (block_x = 256): extract wave_id s3 = v0 >> 5 (0..7) & lane_id v0 = v0 & 31
    R4_V_READFIRSTLANE_B32 3, 0                     ; s3 = lane0's v0 (0, 32, ..., 224)
    R4_S_LSHR_B32        3, 3, R_IMM(5)             ; s3 = wave_id (0..7)
    R4_V_AND_B32_E32     0, R_IMM(31), 0            ; v0 = lane_id (0..31)

    ; WG-uniform out_mode guard: only Mode 0 (PICK_F32) or Mode 2 (ATOMIC_F32) allowed.
    R4_S_CMP_EQ_U32      27, R_IMM(DSV41_MOE_DN_OUT_PICK_F32)
    R4_S_CBRANCH_SCC1    .mode_ok
    R4_S_CMP_EQ_U32      27, R_IMM(DSV41_MOE_DN_OUT_ATOMIC_F32)
    R4_S_CBRANCH_SCC0    .early_exit
.mode_ok:

    ; Zero-host-sync device n_tasks override: if n_tasks_ptr != 0, load *n_tasks_ptr (SCOPE_DEV)
    G1250_S_CMP_EQ_U64_ZERO 30
    R4_S_CBRANCH_SCC1    .ntasks_ready
    G1250_S_LOAD_B32_DEV 20, 30, 0x0                ; s20 = *n_tasks_ptr (device-coherent L2)
    R4_S_WAIT_KMCNT      0
.ntasks_ready:
    ; Router overflow sentinel (0xFFFFFFFF) or zero tasks -> WG-uniform clean exit
    R4_S_CMP_EQ_U32      20, R_NEG(1)
    R4_S_CBRANCH_SCC1    .early_exit
    R4_S_CMP_EQ_U32      20, R_IMM(0)
    R4_S_CBRANCH_SCC1    .early_exit

    ; n_wgs_per_task = H >> 9 (10 for H = 5120)
    R4_S_LSHR_B32        32, 21, R_IMM(9)
    R4_S_CMP_EQ_U32      32, R_IMM(0)
    R4_S_CBRANCH_SCC1    .early_exit

    ; Decompose tgid (s2) -> (task_id = s30, n_grp = s31): fast exact reciprocal for divisor 10
    R4_S_CMP_EQ_U32      32, R_IMM(10)
    R4_S_CBRANCH_SCC0    .div_general
    R4_S_MOV_B32_LIT     72, 0xCCCCCCCD             ; ceil(2^35 / 10): exact for all u32.
    G1250_S_MUL_HI_U32   30, 2, 72
    R4_S_LSHR_B32        30, 30, R_IMM(3)           ; s30 = tgid / 10
    R4_S_MUL_I32         72, 30, 32
    R4_S_SUB_CO_U32      31, 2, 72                  ; s31 = tgid % 10 (0..9)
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

    ; WG-uniform bounds check: task_id < actual_n_tasks (BEFORE any LDS/global access.)
    R4_S_CMP_LT_U32      30, 20
    R4_S_CBRANCH_SCC0    .early_exit

    ; Advance task_list ptr s[16:17] to &task_list[task_id] (stride = 208 B)
    R4_S_MOV_B32_LIT     72, DSV41_TASK_SIZE
    R4_S_MUL_I32         73, 30, 72
    G1250_S_MUL_HI_U32   74, 30, 72
    R4_S_ADD_CO_U32      16, 16, 73
    R4_S_ADD_CO_CI_U32   17, 17, 74

    ; Load task header into s[72:75] (expert_id, n_toks, slot_id, flags)
    R4_S_LOAD_B128       72, 16, DSV41_TASK_EXPERT_ID
%if !DR_OPT
    ; Load 16 output row indices into s[48:63]:
    ;   out_mode == 2 -> tok_indices (+0x10); out_mode == 0 -> pick_indices (+0x90)
    R4_S_CMP_EQ_U32      27, R_IMM(DSV41_MOE_DN_OUT_ATOMIC_F32)
    R4_S_CBRANCH_SCC1    .load_tok_ids
    G1250_S_LOAD_B512    48, 16, DSV41_TASK_PICK_INDICES
    R4_S_BRANCH          .hdr_wait
.load_tok_ids:
    G1250_S_LOAD_B512    48, 16, DSV41_TASK_TOK_INDICES
.hdr_wait:
%endif
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32         33, 72                     ; s33 = expert_id
    R4_S_MOV_B32         34, 73                     ; s34 = n_toks (0..16)
    R4_S_MOV_B32         35, 74                     ; s35 = slot_id

    ; WG-uniform empty-task exit BEFORE any LDS/barrier
    R4_S_CMP_EQ_U32      34, R_IMM(0)
    R4_S_CBRANCH_SCC1    .early_exit

    ; ========================================================================
    ; Stage A: Cooperative 8-Wave Load of ALL 16x640 MID + 16x20 MID_scale
    ; ========================================================================
%if DR_OPT
    ; Issue 64-byte row-index SMEM load now; hidden behind Stage A + Stage B!
    R4_S_CMP_EQ_U32      27, R_IMM(DSV41_MOE_DN_OUT_ATOMIC_F32)
    R4_S_CBRANCH_SCC1    .load_tok_ids_bg
    G1250_S_LOAD_B512    48, 16, DSV41_TASK_PICK_INDICES
    R4_S_BRANCH          .bg_ids_issued
.load_tok_ids_bg:
    G1250_S_LOAD_B512    48, 16, DSV41_TASK_TOK_INDICES
.bg_ids_issued:
%endif
    ; Lane decomposition: v1 = lane_row (0..15), v2 = lane_half (0..1)
    R4_V_AND_B32_E32     1, R_IMM(15), 0
    R4_V_LSHRREV_B32_E32 2, R_IMM(4), 0

    ; Wave decomposition: s4 = sub_w = wave_id & 3 (0..3), s5 = k_half = wave_id >> 2 (0..1)
    R4_S_AND_B32         4, 3, R_IMM(3)
    R4_S_LSHR_B32        5, 3, R_IMM(2)

    ; Advance mid_fp8 (s[8:9]) and mid_scale (s[10:11]) to slot_id * 16 row 0
    R4_S_LSHL_B32        72, 35, R_IMM(4)           ; slot_id * 16
    R4_S_MUL_I32         73, 72, 23                 ; (slot_id * 16) * mid_k_stride
    G1250_S_MUL_HI_U32   74, 72, 23
    R4_S_ADD_CO_U32      8,  8,  73
    R4_S_ADD_CO_CI_U32   9,  9,  74

    R4_S_MUL_I32         73, 72, 24                 ; (slot_id * 16) * mid_s_stride
    G1250_S_MUL_HI_U32   74, 72, 24
    R4_S_ADD_CO_U32      10, 10, 73
    R4_S_ADD_CO_CI_U32   11, 11, 74

    ; Cooperative MID_fp8 addressing (all 8 waves):
    ;   load_row = sub_w * 4 + (lane_id >> 3)   (0..15)
    ;   col16    = (lane_id & 7) << 4           (0, 16, ..., 112)
    R4_S_SUB_CO_U32      72, 34, R_IMM(1)           ; s72 = n_toks - 1 (0..15)
    R4_S_LSHL_B32        73, 4,  R_IMM(2)           ; sub_w * 4
    R4_V_LSHRREV_B32_E32 28, R_IMM(3), 0            ; lane_id >> 3 (0..3)
    R4_V_ADD_NC_U32_E32  28, 73, 28                 ; v28 = load_row (0..15)
    ; Clamp row for safe in-bounds global load: v29 = min(load_row, n_toks - 1)
    R4_V_MOV_B32_E32     29, 72
    R4_V_CMP_LT_U32_E32  72, 28                     ; vcc = (n_toks - 1 < load_row)
    R4_V_CNDMASK_B32_E32 29, R_VSRC(28), 29         ; v29 = row_clamped
    R4_V_AND_B32_E32     30, R_IMM(7), 0            ; lane_id & 7
    R4_V_LSHLREV_B32_E32 30, R_IMM(4), 30           ; v30 = col16 (0..112)

    ; v13 = v_mid_g = row_clamped * mid_k_stride + k_half * 128 + col16
    R4_S_LSHL_B32        74, 5, R_IMM(7)            ; k_half * 128 (0 or 128)
    R4_V_MUL_LO_U32      13, R_VSRC(29), 23
    R4_V_ADD_NC_U32_E32  13, R_VSRC(13), 30
    R4_V_ADD_NC_U32_E32  13, 74, 13

    ; v14 = v_lds_st = k_half * 2304 + load_row * 144 + col16
    R4_S_MOV_B32_LIT     74, DN_BIG_ROW_STRIDE      ; 144
    R4_V_MUL_LO_U32      14, R_VSRC(28), 74
    R4_V_ADD_NC_U32_E32  14, R_VSRC(14), 30
    R4_S_MOV_B32_LIT     75, DN_BIG_STEP_BYTES      ; 2304
    R4_S_MUL_I32         75, 5, 75                  ; k_half * 2304 (0 or 2304)
    R4_V_ADD_NC_U32_E32  14, 75, 14

    ; Issue Rounds 0 & 1 of MID_fp8 global loads on ALL 8 waves:
    ;   Waves 0..3: ks=0 (off=0) & ks=2 (off=256)
    ;   Waves 4..7: ks=1 (off=0) & ks=3 (off=256)
    R4_GLOBAL_LOAD_B128  16, 13, 8, 0
    R4_GLOBAL_LOAD_B128  20, 13, 8, 256

    ; Round 2: Waves 0..3 load ks=4 FP8 (off=512); Waves 4..6 load all 80 scale dwords.
    R4_S_CMP_LT_U32      3, R_IMM(4)
    R4_S_CBRANCH_SCC0    .mid_load_scales
    R4_GLOBAL_LOAD_B128  24, 13, 8, 512
    R4_S_BRANCH          .mid_loads_issued
.mid_load_scales:
    R4_S_CMP_LT_U32      3, R_IMM(7)
    R4_S_CBRANCH_SCC0    .mid_loads_issued          ; Wave 7 needs no Round 2 load.
    ; Waves 4..6: ks_raw = (wave_id - 4) * 2 + lane_half (0..5), row = lane_row (0..15)
    R4_V_MOV_B32_E32     29, 72                     ; n_toks - 1
    R4_V_CMP_LT_U32_E32  72, 1                      ; vcc = (n_toks - 1 < lane_row)
    R4_V_CNDMASK_B32_E32 29, R_VSRC(1), 29          ; v29 = min(lane_row, n_toks - 1)
    R4_S_LSHL_B32        73, 4, R_IMM(1)            ; (wave_id - 4) * 2 == sub_w * 2 (0, 2, 4)
    R4_V_ADD_NC_U32_E32  30, 73, 2                  ; v30 = ks_raw (0..5)
    R4_V_MOV_B32_E32     31, R_IMM(4)
    R4_V_CMP_LT_U32_E32  R_IMM(4), 30               ; vcc = (4 < ks_raw)
    R4_V_CNDMASK_B32_E32 31, R_VSRC(30), 31         ; v31 = ks_clamped = min(ks_raw, 4)
    R4_V_LSHLREV_B32_E32 31, R_IMM(2), 31           ; ks_clamped * 4
    R4_V_MUL_LO_U32      15, R_VSRC(29), 24         ; row_clamped * mid_s_stride
    R4_V_ADD_NC_U32_E32  15, R_VSRC(15), 31         ; v15 = v_sc_g
    ; v7 = v_sc_lds = ks_raw * 64 + lane_row * 4 (0/32 bank conflicts across all 32 lanes.)
    R4_V_LSHLREV_B32_E32 7,  R_IMM(6), 30           ; ks_raw * 64
    R4_V_LSHLREV_B32_E32 31, R_IMM(2), 1            ; lane_row * 4
    R4_V_ADD_NC_U32_E32  7,  R_VSRC(7), 31
    R4_GLOBAL_LOAD_B32   12, 15, 10, 0
.mid_loads_issued:

    ; --- Hide W2 pointer setup, LDS read offsets, & Acc zeroing under MID load latency. ---
    ; n_base (s69) = n_grp * 512 + wave_id * 64
    R4_S_LSHL_B32        69, 31, R_IMM(9)
    R4_S_LSHL_B32        72, 3,  R_IMM(6)
    R4_S_ADD_CO_U32      69, 69, 72

    ; w2_fp4 (s[12:13]) += expert_id * exp_w_stride + n_base * w2_row_bytes
    R4_S_MUL_I32         72, 33, 25
    G1250_S_MUL_HI_U32   73, 33, 25
    R4_S_MUL_I32         74, 69, 28
    R4_S_ADD_CO_U32      72, 72, 74
    R4_S_ADD_CO_CI_U32   73, 73, R_IMM(0)
    R4_S_ADD_CO_U32      12, 12, 72
    R4_S_ADD_CO_CI_U32   13, 13, 73

    ; w2_scale (s[14:15]) += expert_id * exp_s_stride + n_base * w2_s_row_bytes
    R4_S_MUL_I32         72, 33, 26
    G1250_S_MUL_HI_U32   73, 33, 26
    R4_S_MUL_I32         74, 69, 29
    R4_S_ADD_CO_U32      72, 72, 74
    R4_S_ADD_CO_CI_U32   73, 73, R_IMM(0)
    R4_S_ADD_CO_U32      14, 14, 72
    R4_S_ADD_CO_CI_U32   15, 15, 73

    ; Precompute all 4 subtile W2 base pointers:
    ;   sub0 = s[36:37]/s[38:39], sub1 = s[40:41]/s[42:43],
    ;   sub2 = s[44:45]/s[46:47], sub3 = s[64:65]/s[66:67]
    R4_S_LSHL_B32        70, 28, R_IMM(4)           ; s70 = 16 * w2_row_bytes (5120)
    R4_S_LSHL_B32        71, 29, R_IMM(4)           ; s71 = 16 * w2_s_row_bytes (320)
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

    ; Permanent K-loop lane offsets:
    ;   v3 = lane_id * 16 (tiled W2 FP4), v4 = lane_row * 4 (tiled W2 scale)
    ;   v5 = lane_row * 144 + lane_half * 16 (LDS A read), v6 = lane_row * 4 (LDS sA read)
    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 0
    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 1
%if !DR_COMPACT128
    R4_V_LSHLREV_B32_E32 6, R_IMM(2), 1
%endif
    R4_S_MOV_B32_LIT     74, DN_BIG_ROW_STRIDE      ; 144
    R4_V_MUL_LO_U32      5, R_VSRC(1), 74
    R4_V_LSHLREV_B32_E32 28, R_IMM(4), 2            ; lane_half * 16
    R4_V_ADD_NC_U32_E32  5, R_VSRC(5), 28

    ; Scale-swap constant (reuses s32 after grid div)
    R4_S_MOV_B32_LIT     32, DSV41_WMMA_SCALE_PERM  ; 0x03010200

    ; Zero all 32 F32 accumulators (Acc0..Acc3 = v[64..95])
    %assign _r 64
    %rep 32
    R4_V_MOV_B32_E32     _r, R_IMM(0)
    %assign _r _r + 1
    %endrep

%if DR_EARLY_W
    ; Issue first DR_DW W2 weight steps BEFORE waiting on MID loads (FIFO loadcnt).
    %assign _j 0
    %rep DR_DW
        DR_LOAD_W        _j
        %assign _j _j + 1
    %endrep
    R4_S_WAIT_LOADCNT    (3 * DR_DW)
%else
    ; Wait for cooperative MID global loads & write ALL 5 K-steps + scales to LDS
    R4_S_WAIT_LOADCNT    0
%endif
    DS_STORE_B128        14, 16, 0
    DS_STORE_B128        14, 20, (2 * DN_BIG_STEP_BYTES)
    R4_S_CMP_LT_U32      3, R_IMM(4)
    R4_S_CBRANCH_SCC0    .mid_store_scales
    DS_STORE_B128        14, 24, (4 * DN_BIG_STEP_BYTES)
    R4_S_BRANCH          .mid_stored
.mid_store_scales:
    R4_S_CMP_LT_U32      3, R_IMM(7)
    R4_S_CBRANCH_SCC0    .mid_stored
    R4_V_PERM_B32        12, R_VSRC(12), R_VSRC(12), 32 ; pre-permute sA ONCE in LDS.
    R4_DS_STORE_B32      7, 12, DN_BIG_SCALE_LDS_BASE
.mid_stored:

%if !DR_EARLY_W
    ; the first DR_DW weight steps start before the barrier
    %assign _j 0
    %rep DR_DW
        DR_LOAD_W        _j
        %assign _j _j + 1
    %endrep
%endif

    ; Drain LDS writes & synchronize all 8 waves ONCE
    R4_S_WAIT_DSCNT      0
    G1250_S_BARRIER_SIGNAL -1
    G1250_S_BARRIER_WAIT   -1

    ; ========================================================================
    ; Stage B: 4 tiles x 5 K-steps, one after the other
    ; ========================================================================
    DR_LOAD_A            0
    DR_LOAD_A            1
    %assign _j 0
    %rep 20
        %assign _fl 19 - _j
        %if _fl > DR_DW - 1
            %assign _fl DR_DW - 1
        %endif
        R4_S_WAIT_LOADCNT    (3 * _fl)
        %if _j < 19
            R4_S_WAIT_DSCNT  5
        %else
            R4_S_WAIT_DSCNT  0
        %endif
        DR_SLOT              _j
        DR_ASLOT             _j
        R4_V_PERM_B32        _wc, R_VSRC(_wc), R_VSRC(_wc), 32
        G1250_V_WMMA_SCALE_F32_16X16X128_FP8_FP4 (64 + 8 * (_j / 5)), _av, _wv, (64 + 8 * (_j / 5)), _ac, _wc
        G1250_WMMA_WAIT_VALU_MIXED              ; sources may be loaded again, accumulators may be read
%if DR_OPT
        %if _j + DR_DW < 20
            %assign _jn _j + DR_DW
            DR_LOAD_W        _jn
        %endif
        %if _j + 2 < 20
            %assign _jn _j + 2
            DR_LOAD_A        _jn
        %endif
%else
        %if _j + 2 < 20
            %assign _jn _j + 2
            DR_LOAD_A        _jn
        %endif
        %if _j + DR_DW < 20
            %assign _jn _j + DR_DW
            DR_LOAD_W        _jn
        %endif
%endif
        %assign _j _j + 1
    %endrep

    ; ========================================================================
    ; Stage C: Epilogue — 4 Subtiles (64 Cols / Wave)
    ;   out_mode == 0: direct global_store_b32 to out_ptr[pick_indices[r]*H + col]
    ;   out_mode == 2: global_atomic_add_f32 (SCOPE_DEV) to out_ptr[tok_indices[r]*H + col]
    ; ========================================================================
%if DR_OPT
    R4_S_WAIT_KMCNT      0                          ; s[48:63] row indices ready (hidden behind Stage A+B)
    R4_V_ADD_NC_U32_E32  12, 69, 1                  ; v12 = col0 = n_base + lane_row
    ; s68 = min(n_toks, 8), s70 = max(n_toks - 8, 0)
    R4_S_CMP_LT_U32      34, R_IMM(8)
    G1250_S_CSELECT_B32  68, 34, R_IMM(8)
    R4_S_SUB_CO_U32      70, 34, R_IMM(8)
    R4_S_CMP_LT_U32      34, R_IMM(8)
    G1250_S_CSELECT_B32  70, R_IMM(0), 70
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 2                ; vcc = (lane_half == 0)

%macro DR_EP_ROWS 1 ; store or atomic macro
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
%else
    R4_V_ADD_NC_U32_E32  12, 69, 1                  ; v12 = col0 = n_base + lane_row
    R4_V_LSHLREV_B32_E32 13, R_IMM(3), 2            ; v13 = tok0 = 8 * lane_half

    R4_S_CMP_EQ_U32      27, R_IMM(DSV41_MOE_DN_OUT_ATOMIC_F32)
    R4_S_CBRANCH_SCC1    .ep_mode2

    ; --- Mode 0: Deterministic per-pick F32 store ---
    R4_S_CMP_GE_U32      34, R_IMM(16)
    R4_S_CBRANCH_SCC0    .ep_m0_partial
    ; Mode 0 fast path (n_toks == 16): all 32 lanes active, 8 disjoint vaddrs, 0 XCNT stalls.
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 2                ; vcc = (lane_half == 0)
    %assign _i 0
    %rep 8
    R4_V_MOV_B32_E32     15, (48 + _i)              ; pick[_i]
    R4_V_CNDMASK_B32_E32 15, (56 + _i), 15          ; pick[8+_i] if lh==1
    R4_V_MUL_LO_U32      (16 + _i), R_VSRC(15), 21  ; pick * H
    R4_V_ADD_NC_U32_E32  (16 + _i), R_VSRC(16 + _i), 12
    R4_V_LSHLREV_B32_E32 (16 + _i), R_IMM(2), (16 + _i)
    R4_GLOBAL_STORE_B32  (16 + _i), (64 + _i), 18, 0
    R4_GLOBAL_STORE_B32  (16 + _i), (72 + _i), 18, 64
    R4_GLOBAL_STORE_B32  (16 + _i), (80 + _i), 18, 128
    R4_GLOBAL_STORE_B32  (16 + _i), (88 + _i), 18, 192
    %assign _i _i + 1
    %endrep
    R4_S_BRANCH          .dn_done

.ep_m0_partial:
    ; Mode 0 partial path (1 <= n_toks <= 15)
    %assign _i 0
    %rep 8
    %if _i > 0
    R4_S_CMP_LT_U32      R_IMM(_i), 34              ; _i < n_toks?
    R4_S_CBRANCH_SCC0    .dn_done
    %endif
    R4_V_ADD_NC_U32_E32  14, R_IMM(_i), 13          ; tok = 8*lh + _i
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 2
    R4_V_MOV_B32_E32     15, (48 + _i)
    R4_V_CNDMASK_B32_E32 15, (56 + _i), 15
    R4_V_CMP_GT_U32_E32  34, 14                     ; vcc = (n_toks > tok)
    R4_S_AND_SAVEEXEC_B32 68, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m0_skip_%[_i]
    R4_V_MUL_LO_U32      16, R_VSRC(15), 21
    R4_V_ADD_NC_U32_E32  16, R_VSRC(16), 12
    R4_V_LSHLREV_B32_E32 16, R_IMM(2), 16
    R4_GLOBAL_STORE_B32  16, (64 + _i), 18, 0
    R4_GLOBAL_STORE_B32  16, (72 + _i), 18, 64
    R4_GLOBAL_STORE_B32  16, (80 + _i), 18, 128
    R4_GLOBAL_STORE_B32  16, (88 + _i), 18, 192
    G1250_S_WAIT_XCNT    0                          ; VMEM WAR: v16/vdata/EXEC consumed
.m0_skip_%[_i]:
    R4_S_MOV_B32         S_EXEC_LO, 68
    %assign _i _i + 1
    %endrep
    R4_S_BRANCH          .dn_done

.ep_mode2:
    ; --- Mode 2: Device-coherent Atomic F32 scatter into out_ptr[tok * H + col] ---
    R4_S_CMP_GE_U32      34, R_IMM(16)
    R4_S_CBRANCH_SCC0    .ep_m2_partial
    ; Mode 2 fast path (n_toks == 16): all 32 lanes active, 8 disjoint vaddrs, 0 XCNT stalls.
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 2                ; vcc = (lane_half == 0)
    %assign _i 0
    %rep 8
    R4_V_MOV_B32_E32     15, (48 + _i)              ; tok_indices[_i]
    R4_V_CNDMASK_B32_E32 15, (56 + _i), 15          ; tok_indices[8+_i] if lh==1
    R4_V_MUL_LO_U32      (16 + _i), R_VSRC(15), 21  ; tok * H
    R4_V_ADD_NC_U32_E32  (16 + _i), R_VSRC(16 + _i), 12
    R4_V_LSHLREV_B32_E32 (16 + _i), R_IMM(2), (16 + _i)
    G1250_GLOBAL_ATOMIC_ADD_F32_DEV (16 + _i), (64 + _i), 18, 0
    G1250_GLOBAL_ATOMIC_ADD_F32_DEV (16 + _i), (72 + _i), 18, 64
    G1250_GLOBAL_ATOMIC_ADD_F32_DEV (16 + _i), (80 + _i), 18, 128
    G1250_GLOBAL_ATOMIC_ADD_F32_DEV (16 + _i), (88 + _i), 18, 192
    %assign _i _i + 1
    %endrep
    R4_S_BRANCH          .dn_done

.ep_m2_partial:
    ; Mode 2 partial path (1 <= n_toks <= 15)
    %assign _i 0
    %rep 8
    %if _i > 0
    R4_S_CMP_LT_U32      R_IMM(_i), 34              ; _i < n_toks?
    R4_S_CBRANCH_SCC0    .dn_done
    %endif
    R4_V_ADD_NC_U32_E32  14, R_IMM(_i), 13          ; tok = 8*lh + _i
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 2
    R4_V_MOV_B32_E32     15, (48 + _i)
    R4_V_CNDMASK_B32_E32 15, (56 + _i), 15
    R4_V_CMP_GT_U32_E32  34, 14                     ; vcc = (n_toks > tok)
    R4_S_AND_SAVEEXEC_B32 68, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m2_skip_%[_i]
    R4_V_MUL_LO_U32      16, R_VSRC(15), 21
    R4_V_ADD_NC_U32_E32  16, R_VSRC(16), 12
    R4_V_LSHLREV_B32_E32 16, R_IMM(2), 16
    G1250_GLOBAL_ATOMIC_ADD_F32_DEV 16, (64 + _i), 18, 0
    G1250_GLOBAL_ATOMIC_ADD_F32_DEV 16, (72 + _i), 18, 64
    G1250_GLOBAL_ATOMIC_ADD_F32_DEV 16, (80 + _i), 18, 128
    G1250_GLOBAL_ATOMIC_ADD_F32_DEV 16, (88 + _i), 18, 192
    G1250_S_WAIT_XCNT    0                          ; VMEM WAR: v16/vdata/EXEC consumed
.m2_skip_%[_i]:
    R4_S_MOV_B32         S_EXEC_LO, 68
    %assign _i _i + 1
    %endrep

%endif
.dn_done:
    R4_S_WAIT_STORECNT   0
.early_exit:
    G1250_S_SENDMSG_DEALLOC_VGPRS
    R4_S_ENDPGM

_dn_big_code_end:
