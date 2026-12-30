; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; k_dsv41_moe_gu_w4a8_w15_s10.asm
; Direct-VGPR-XS 10-Slice Routed MoE Gate+Up (gfx1250)
;
; Omits L_XS from LDS:
;   - Each wave loads all 4 K-steps of XS (16 B = 1x global_load_b128) directly into V_XSS (v82..85)
;     per slice using a masked valid token index (v14 = valid_tok * 160), overlapped with GR_WS_PF=8
;     weight-scale loads (no GR_FILL_XS loads/stores or ds_load_b32 V_XS).
;   - LDS sizes: 81,920 B (S=2, NB=3), 57,344 B (S=2, NB=2), 45,056 B (S=1, NB=3).
;   - 128 VGPRs, 0 B scratch, fused GR_ROWS_PAIR epilogue.
;   - EXIT_ROWS=1 branches to .done once s59 (valid rows) has been written.
;
; Compile-time parameters:
;   GR_S      : 1 or 2  (K-steps per TDM segment; 1=1024B/tile, 2=2048B/tile)
;   GR_NB     : 2 or 3  (TDM ring slots per wave)
;   GR_WTH    : 0 (DEFAULT), 0x10 (TDM_FLAG_TH_NT), 0x40 (TDM_FLAG_TH_NTRT)
;   GR_STH    : 0 (DEFAULT), 1 (NT)

%ifndef EXIT_ROWS
%define EXIT_ROWS 0
%endif
%if EXIT_ROWS < 0 || EXIT_ROWS > 1
%error "invalid EXIT_ROWS"
%endif

bits 64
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
%define GR_STH 0
%endif

%define GR_NSLICE    10
%define GR_KSLICE    4
%define GR_CH_TOK    1                          ; 512 B/tok = 1x 512B chunk/tok (no division)
%define GR_SEG_B     (GR_S * 1024)              ; 1024 B (S=1) or 2048 B (S=2)
%define GR_SEG_DW    (GR_SEG_B / 4)
%define GR_SLOT_B    (2 * GR_SEG_B)             ; tile0 + tile1 per slot
%define GR_RING_B    (GR_NB * GR_SLOT_B)
%define GR_NSEG_W    (GR_KSLICE / GR_S)         ; 2 (S=2) or 4 (S=1)
%define GR_NSEG      (2 * GR_NSEG_W)            ; 4 (S=2) or 8 (S=1)
%define GR_NSTEPS    8                          ; 2 * 4 = 8 steps per slice
%define GR_DX        2
%define GR_WS_SLOTS  8                          ; 8 VGPRs (all 8 scales prefetched before K-loop)
%define GR_WS_PF     8

%define GR_X_SLICE_B   512
%define GR_XS_SLICE_B  16
%define GR_W_SLICE_B   4096
%define GR_WS_SLICE_B  256

; ---- Direct-VGPR-XS LDS Layout: X slice (8,192 B = 32*256) + 6 * GR_RING_B ----
; S=2, NB=3: 8,192 + 6 * 12,288 = 81,920 B (80 KiB LDS)
; S=2, NB=2: 8,192 + 6 *  8,192 = 57,344 B       (56 KiB LDS)
; S=1, NB=3: 8,192 + 6 *  6,144 = 45,056 B       (44 KiB LDS)
%define L_TDM        (16 * GR_X_SLICE_B)        ; 8,192 B (256B-aligned)
%define GR_LDS       ((L_TDM + 6 * GR_RING_B + 511) & ~511)
%if GR_LDS > 81920
%error "W15 LDS exceeds 80 KiB (4 WGs/CU budget)"
%endif

; ---- VGPR (128 VGPRs, 6 waves/WG) ----
; v0..15: lane, lane&15, lane>>4, tmp3, lane*4, lane*16, (lane&15)*4, row_toks, row_wts,
;         xs_gaddr (v9), v10..13 X LDS read addrs, v14 valid_tok*160 (XS base), v15 (lane>>3)*2048
%define V_WLDS       16                         ; L_TDM + wave * GR_RING_B + lane * 16
%define V_ACC0_G     18                         ; tile0 gate (v18..25, even)
%define V_ACC1_G     26                         ; tile1 gate (v26..33, even)
%define V_ACC0_U     34                         ; tile0 up   (v34..41, even)
%define V_ACC1_U     42                         ; tile1 up   (v42..49, even)
%define V_X          50                         ; [2][16] = 32 VGPRs (v50..81, even)
%define V_XSS        82                         ; [4]     =  4 VGPRs (v82..85, even; all 4 K-steps of XS)
%define V_W          86                         ; [2][16] = 32 VGPRs (v86..117, even; +0=t0, +8=t1)
%define V_WS         118                        ; [8]     =  8 VGPRs (v118..125)
%define GR_VTOP      126
%define GR_VGPRS     ((GR_VTOP + 15) & ~15)     ; 128 VGPRs

; Fill scratch inside V_X (v50..73, dead during fill; disjoint from V_XSS)
%define F_D(i)       (V_X + 4 * (i))            ; v50..65 (16 VGPRs, even)
%define F_L(i)       (V_X + 16 + (i))           ; v66..69
%define F_G(i)       (V_X + 20 + (i))           ; v70..73

; Epilogue scratch inside v50..125 (V_X, V_XSS, V_W, V_WS dead in epilogue)
%define E            V_X
%define E_B0         (E + 0)                    ; v50..57
%define E_B1         (E + 8)                    ; v58..65
%define E_C          (E + 16)                   ; v66..73
%define E_DA         (E + 24)                   ; v74..81
%define E_SA         (E + 32)                   ; v82..89
%define E_T          (E + 40)                   ; v90..99
%define E_ZERO       (E + 50)                   ; v100
%define E_PADSC      (E + 51)                   ; v101
%define E_PADOFF     (E + 52)                   ; v102

; ---- ISA Helpers ----
%macro G1250_S_WAIT_ALU_VA_VDST0 0
    dd 0xBF880F9F
%endmacro

%macro G1250_S_WAIT_ALU_VM_VSRC0 0
    dd 0xBF88FF83
%endmacro

%macro G1250_V_MOV_B32_DPP 3 ; vdst, vsrc, dpp_ctrl9
    dd (0x7E0002FA | (((%1) & 0xFF) << 17)), (0xFF000000 | (((%3) & 0x1FF) << 8) | ((%2) & 0xFF))
%endmacro

%macro G1250_WMMA_FP8_FP4_BROW 7 ; vdst, vsrcA, vsrcB, vsrcC, vscaleA, vscaleB, b_row1
    dd 0xCC350000
    dd ((0x02020100 | (((%7) & 1) << 27)) | (((%6) & 0xFF) << 9) | ((%5) & 0xFF))
    dd (0xCC334000 | ((%1) & 0xFF))
    dd (0x04020100 | (((%4) & 0xFF) << 18) | (((%3) & 0xFF) << 9) | ((%2) & 0xFF))
%endmacro

%macro GR_READLANE 3 ; sdst, vsrc, lane_src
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

; 128-B paired K-step scale load (v4 = lane * 4: lanes 0..15 = 2p, 16..31 = 2p+1)
; idx = 0..7: idx = 2*p + t (p < 2 -> W1S, else W3S; t = 0/1 -> tile0/tile1)
%macro GR_LOAD_WS_PAIR 1
    %assign _wsl (%1)
    %assign _wp  ((%1) / 2)
    %assign _wt  ((%1) & 1)
    %if _wp < 2
        %assign _wsb 14
        %assign _wwk _wp
    %else
        %assign _wsb 18
        %assign _wwk (_wp - 2)
    %endif
    %assign _wwoff (_wt * 2560 + _wwk * 128)
    GR_LOAD_W32          (V_WS + _wsl), 4, _wsb, _wwoff
%endmacro

; Issue 2x 1D TDM loads (tile0 then tile1) for segment %1 (0..GR_NSEG-1) into ring slot (%1 % GR_NB)
%macro GR_TDM_SEG_PAIR 1
    %assign _slot ((%1) % GR_NB)
    %if (%1) < GR_NSEG_W
        %assign _wb 12
        %assign _ts_wseg (%1)
    %else
        %assign _wb 16
        %assign _ts_wseg ((%1) - GR_NSEG_W)
    %endif
    %assign _off0 (_ts_wseg * GR_SEG_B)
    %assign _off1 (40960 + _off0)
    %if _slot == 0
        R4_S_MOV_B32     77, 88
    %else
        R4_S_MOV_B32_LIT 68, (_slot * GR_SLOT_B)
        R4_S_ADD_CO_U32  77, 88, 68
    %endif
    %if _off0 == 0
        R4_S_MOV_B32     78, _wb
        R4_S_MOV_B32     79, (_wb + 1)
    %else
        R4_S_MOV_B32_LIT 68, _off0
        R4_S_ADD_CO_U32  78, _wb, 68
        R4_S_ADD_CO_CI_U32 79, (_wb + 1), R_IMM(0)
    %endif
    R4_S_MOV_B32_LIT     68, 0x80000000
    R4_S_OR_B32          79, 79, 68
    G1250_TENSOR_LOAD_TO_LDS 76, 80, GR_WTH
    R4_V_NOP
    R4_S_MOV_B32_LIT     68, (_slot * GR_SLOT_B + GR_SEG_B)
    R4_S_ADD_CO_U32      77, 88, 68
    R4_S_MOV_B32_LIT     68, _off1
    R4_S_ADD_CO_U32      78, _wb, 68
    R4_S_ADD_CO_CI_U32   79, (_wb + 1), R_IMM(0)
    R4_S_MOV_B32_LIT     68, 0x80000000
    R4_S_OR_B32          79, 79, 68
    G1250_TENSOR_LOAD_TO_LDS 76, 80, GR_WTH
    R4_V_NOP
%endmacro

; Load tile0 + tile1 W of step %1 (0..7) from TDM LDS ring into V_W[%1 & 1][0..15]
%macro GR_LOAD_W_LDS 1
    %assign _lmat  ((%1) / 4)
    %assign _lwk   ((%1) % 4)
    %assign _lseg  (_lmat * GR_NSEG_W + (_lwk / GR_S))
    %assign _lsub  (_lwk % GR_S)
    %assign _lslot (_lseg % GR_NB)
    %assign _lb0   (_lslot * GR_SLOT_B + _lsub * 1024)
    %assign _lb1   (_lslot * GR_SLOT_B + GR_SEG_B + _lsub * 1024)
    %assign _lwd   (V_W + 16 * ((%1) & 1))
    R4_DS_LOAD_B128      (_lwd + 0),  V_WLDS, (_lb0 + 0)
    R4_DS_LOAD_B128      (_lwd + 4),  V_WLDS, (_lb0 + 512)
    R4_DS_LOAD_B128      (_lwd + 8),  V_WLDS, (_lb1 + 0)
    R4_DS_LOAD_B128      (_lwd + 12), V_WLDS, (_lb1 + 512)
%endmacro

; Load X of step %1 from LDS into V_X[%1 & 1] (XS is held in V_XSS)
%macro GR_LOAD_X 1
    %assign _xk ((%1) % 4)
    %assign _xb (V_X + 16 * ((%1) % GR_DX))
    R4_DS_LOAD_B128      (_xb + 0),  10, (_xk * 2048)
    R4_DS_LOAD_B128      (_xb + 4),  11, (_xk * 2048)
    R4_DS_LOAD_B128      (_xb + 8),  12, (_xk * 2048)
    R4_DS_LOAD_B128      (_xb + 12), 13, (_xk * 2048)
%endmacro

; X chunk s62 (= tok_idx) into fill slot %1; s62 += 6
%macro GR_FILL 1
    GR_READLANE          73, 7, 62
    R4_S_MUL_I32         73, 73, 27
    R4_S_ADD_CO_U32      73, 73, 40
    R4_V_ADD_NC_U32_E32  F_G(%1), 73, 5
    G1250_S_WAIT_ALU_VA_VDST0
    R4_GLOBAL_LOAD_B128  F_D(%1), F_G(%1), 8, 0
    R4_S_LSHR_B32        72, 62, R_IMM(1)
    R4_S_AND_B32         68, 62, R_IMM(1)
    R4_S_LSHL_B32        68, 68, R_IMM(2)
    R4_S_XOR_B32         72, 72, 68
    R4_S_LSHL_B32        68, 62, R_IMM(7)
    R4_V_AND_B32_E32     F_L(%1), R_IMM(7), 0
    R4_V_XOR_B32_E32     F_L(%1), 72, F_L(%1)
    R4_V_LSHLREV_B32_E32 F_L(%1), R_IMM(4), F_L(%1)
    R4_V_ADD_NC_U32_E32  F_L(%1), R_VSRC(F_L(%1)), 15
    R4_V_ADD_NC_U32_E32  F_L(%1), 68, F_L(%1)
    R4_S_ADD_CO_U32      62, 62, R_IMM(6)
%endmacro

%macro GR_LDS_FREE 0
    R4_S_CMP_EQ_U32      58, R_IMM(0)
    R4_S_CBRANCH_SCC0    %%free
    GR_BARRIER
    R4_S_MOV_B32         58, R_IMM(1)
%%free:
%endmacro

; Compute v10..13 X LDS read addresses (no XS LDS addr)
%macro GR_READ_ADDR_X 2 ; vbase, s_ntoks
    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_V_CMP_GT_U32_E32  %2, 1
    R4_V_CNDMASK_B32_E32 3, R_VSRC(3), 1
    R4_V_LSHRREV_B32_E32 4, R_IMM(1), 3
    R4_V_AND_B32_E32     ((%1) + 0), R_IMM(1), 3
    R4_V_LSHLREV_B32_E32 ((%1) + 0), R_IMM(2), ((%1) + 0)
    R4_V_XOR_B32_E32     4, R_VSRC(4), ((%1) + 0)
    R4_V_XOR_B32_E32     4, R_VSRC(2), 4
    R4_V_LSHLREV_B32_E32 3, R_IMM(7), 3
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
    R4_S_LSHR_B32        3, 3, R_IMM(5)         ; s3 = wave (0..5)
    G1250_S_WAIT_ALU_VM_VSRC0                   ; drain entry global_prefetch_b8 v0
    R4_V_AND_B32_E32     0, R_IMM(31), 0        ; v0 = lane (0..31)
    R4_V_AND_B32_E32     1, R_IMM(15), 0        ; v1 = lane & 15
    R4_V_LSHRREV_B32_E32 2, R_IMM(4), 0         ; v2 = lane >> 4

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

    ; T*3 grid for I=576 (3 WGs/task), T*12 grid for I=2304 (12 WGs/task)
    R4_S_MOV_B32_LIT     69, 0xAAAAAAAB
    G1250_S_MUL_HI_U32   44, 2, 69
    R4_S_MOV_B32_LIT     68, 576
    R4_S_CMP_EQ_U32      28, 68
    R4_S_CBRANCH_SCC0    .not_tp
    R4_S_MOV_B32         57, R_IMM(3)
    R4_S_LSHR_B32        44, 44, R_IMM(1)
    R4_S_BRANCH          .have_task
.not_tp:
    R4_S_MOV_B32_LIT     68, 2304
    R4_S_CMP_EQ_U32      28, 68
    R4_S_CBRANCH_SCC0    .exit
    R4_S_MOV_B32         57, R_IMM(12)
    R4_S_LSHR_B32        44, 44, R_IMM(3)
.have_task:
    R4_S_CMP_LT_U32      44, 26
    R4_S_CBRANCH_SCC0    .exit
    R4_S_MUL_I32         68, 44, 57
    R4_S_SUB_CO_U32      46, 2, 68              ; blk = wg % (3 or 12)
    R4_S_MUL_I32         46, 46, R_IMM(6)
    R4_S_ADD_CO_U32      46, 46, 3              ; s46 = g = blk*6 + wave
    R4_S_LSHL_B32        47, 46, R_IMM(1)       ; s47 = tile0 = 2*g

    R4_S_MOV_B32_LIT     68, DSV41_TASK_SIZE
    R4_S_MUL_I32         70, 44, 68
    G1250_S_MUL_HI_U32   71, 44, 68
    GR_ADD64             20, 70, 71
    R4_S_LOAD_B128       48, 20, DSV41_TASK_EXPERT_ID
    R4_S_WAIT_KMCNT      0
    R4_S_MOV_B32         45, 48                 ; expert_id
    R4_S_MOV_B32         36, 49                 ; n_toks
    R4_S_MOV_B32         37, 50                 ; slot_id
    R4_S_MOV_B32         43, 36
    R4_S_CMP_EQ_U32      43, R_IMM(0)
    R4_S_CBRANCH_SCC1    .exit

    ; Launch v7 (tok_indices) & v8 (tok_weights) loads immediately
    R4_V_LSHLREV_B32_E32 6, R_IMM(2), 1         ; v6 = (lane & 15) * 4
    G1250_S_WAIT_ALU_VA_VDST0
    R4_GLOBAL_LOAD_B32   7, 6, 20, DSV41_TASK_TOK_INDICES
    R4_GLOBAL_LOAD_B32   8, 6, 20, DSV41_TASK_TOK_WEIGHTS

    ; Compute W1/W3/W1S/W3S base pointers while v7/v8 are in flight
    R4_S_MOV_B32_LIT     68, 40960
    R4_S_MUL_I32         68, 47, 68
    R4_S_MUL_I32         70, 45, 31
    G1250_S_MUL_HI_U32   71, 45, 31
    GR_ADD64             70, 68, R_IMM(0)
    GR_ADD64             12, 70, 71             ; w1 (tile0)
    GR_ADD64             16, 70, 71             ; w3 (tile0)
    R4_S_MOV_B32_LIT     68, 2560
    R4_S_MUL_I32         68, 47, 68
    R4_S_MUL_I32         70, 45, 32
    G1250_S_MUL_HI_U32   71, 45, 32
    GR_ADD64             70, 68, R_IMM(0)
    GR_ADD64             14, 70, 71             ; w1s (tile0)
    GR_ADD64             18, 70, 71             ; w3s (tile0)
    R4_S_MOV_B32_LIT     56, DSV41_WMMA_SCALE_PERM

    ; Setup 1D TDM descriptor (D0=s[76:79], D1=s[80:87], s88=wave TDM ring base)
    R4_S_MOV_B32         76, R_IMM(1)
    R4_S_MOV_B32_LIT     80, 0x00020000
    R4_S_MOV_B32_LIT     81, (GR_SEG_DW << 16)
    R4_S_MOV_B32_LIT     82, 0x00010000
    R4_S_MOV_B32_LIT     83, (GR_SEG_DW << 16)
    R4_S_MOV_B32         84, R_IMM(1)
    R4_S_MOV_B32_LIT     85, GR_SEG_DW
    R4_S_MOV_B32_LIT     86, 0x00010000
    R4_S_MOV_B32         87, R_IMM(0)

    R4_S_MOV_B32_LIT     68, GR_RING_B
    R4_S_MUL_I32         88, 3, 68
    R4_S_MOV_B32_LIT     68, L_TDM
    R4_S_ADD_CO_U32      88, 88, 68             ; s88 = L_TDM + wave * GR_RING_B

    ; Early slice-0 TDM weight pairs before v7/v8 wait_loadcnt
    %assign _q 0
    %rep GR_NB
        GR_TDM_SEG_PAIR  _q
        %assign _q _q + 1
    %endrep

    ; Overlap accumulator zeroing & X LDS address setup with BOTH v7/v8 load and slice-0 TDM
    R4_V_LSHLREV_B32_E32 5, R_IMM(4), 0         ; v5 = lane * 16
    R4_V_ADD_NC_U32_E32  V_WLDS, 88, 5          ; V_WLDS = s88 + lane * 16
    R4_V_LSHRREV_B32_E32 15, R_IMM(3), 0
    R4_V_LSHLREV_B32_E32 15, R_IMM(11), 15
    %assign _r 0
    %rep 32
        R4_V_MOV_B32_E32 (V_ACC0_G + _r), R_IMM(0)
        %assign _r _r + 1
    %endrep
    GR_READ_ADDR_X       10, 36                 ; v10..13 (clobbers v3, v4)
    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 0         ; v4 = lane * 4
    G1250_S_WAIT_ALU_VA_VDST0
    R4_S_WAIT_LOADCNT    0                      ; v7, v8 ready

    ; Compute safe per-lane XS base offset: v14 = ((lane & 15) < n_toks ? v7 : tok[0]) * 160
    GR_READLANE          70, 7, R_IMM(0)
    R4_V_CMP_GT_U32_E32  36, 1                  ; VCC = (n_toks > (lane & 15))
    R4_V_CNDMASK_B32_E32 14, 70, 7              ; v14 = valid token index (clamped in-bounds)
    R4_S_MOV_B32_LIT     68, 160
    R4_V_MUL_LO_U32      14, R_VSRC(14), 68     ; v14 = valid_tok * 160

    R4_S_MOV_B32         61, 43                 ; s61 = n_toks (<= 16)
    R4_S_MOV_B32         42, R_IMM(0)           ; slice_idx = 0..9
    R4_S_MOV_B32         40, R_IMM(0)           ; slice_x_off = 0
    R4_S_MOV_B32         41, R_IMM(0)           ; slice_xs_off = 0
    R4_S_MOV_B32         58, R_IMM(1)           ; lds_free = 1
    R4_S_BRANCH          .slice_fill

; ======================================================================== 10-Slice Loop (4 K-steps/slice)
.slice_next:
    %assign _q 0
    %rep GR_NB
        GR_TDM_SEG_PAIR  _q
        %assign _q _q + 1
    %endrep

.slice_fill:
    R4_S_MOV_B32         62, 3                  ; wave 0..5 -> max 3 chunks/wave (16/6 = 2.67)
    R4_S_MOV_B32         63, R_IMM(0)
    %assign _i 0
    %rep 3
        R4_S_CMP_LT_U32      62, 61
        R4_S_CBRANCH_SCC0    .fill_last
        GR_FILL              _i
        R4_S_ADD_CO_U32      63, 63, R_IMM(1)
        %assign _i _i + 1
    %endrep
.fill_last:
    ; Direct-VGPR XS load (1x global_load_b128 for all 4 K-steps) + 8 WS scale loads
    ; In-flight loads after this block: [0..3 X loads], then V_XSS (1 load), then V_WS[0..7] (8 loads).
    ; Waiting s_wait_loadcnt (1 + GR_WS_PF) = 9 drains the X loads while V_XSS + V_WS[0..7] stay in flight.
    R4_V_ADD_NC_U32_E32  9, 41, 14              ; v9 = valid_tok * 160 + slice * 16
    G1250_S_WAIT_ALU_VA_VDST0
    R4_GLOBAL_LOAD_B128  V_XSS, 9, 10, 0
    %assign _wi 0
    %rep GR_WS_PF
        GR_LOAD_WS_PAIR  _wi
        %assign _wi _wi + 1
    %endrep
    GR_LDS_FREE
    R4_S_WAIT_LOADCNT    (1 + GR_WS_PF)         ; drain X fill loads; V_XSS + 8 WS stay in flight
    G1250_S_WAIT_ALU_VA_VDST0
    %assign _i 0
    %rep 3
        R4_S_CMP_LT_U32      R_IMM(_i), 63
        R4_S_CBRANCH_SCC0    .fill_done
        R4_DS_STORE_B128     F_L(_i), F_D(_i), 0
        %assign _i _i + 1
    %endrep
.fill_done:
    R4_S_WAIT_DSCNT      0
    GR_BARRIER

    ; Prime seg 0 + X[0] + W[0] from LDS
    %assign _rt0 (GR_NSEG - 1)
    %if _rt0 > GR_NB - 1
        %assign _rt0 (GR_NB - 1)
    %endif
    G1250_S_WAIT_TENSORCNT (2 * _rt0)
    GR_LOAD_X            0
    GR_LOAD_W_LDS        0

    %assign _j 0
    %rep GR_NSTEPS
        %assign _mat (_j / 4)
        %assign _wk  (_j % 4)
        %assign _wseg (_wk / GR_S)
        %assign _seg (_mat * GR_NSEG_W + _wseg)
        %assign _sub (_wk % GR_S)
        %assign _is_last (_sub == GR_S - 1)
        %assign _p   (_j / 2)
        %assign _odd (_j & 1)
        %assign _ws0 (V_WS + 2 * _p)
        %assign _ws1 (V_WS + 2 * _p + 1)
        %assign _wx  (V_X + 16 * (_j % GR_DX))
        %assign _wxs (V_XSS + _wk)              ; direct VGPR XS (no ds_load_b32)
        %assign _ww0 (V_W + 16 * (_j & 1))
        %assign _ww1 (_ww0 + 8)
        %if _j < 4
            %assign _ac0 V_ACC0_G
            %assign _ac1 V_ACC1_G
        %else
            %assign _ac0 V_ACC0_U
            %assign _ac1 V_ACC1_U
        %endif

        R4_S_WAIT_DSCNT      0
        %if _j > 0
            G1250_S_WAIT_ALU_VA_VDST0
        %endif
        %if _is_last && (_seg + GR_NB < GR_NSEG)
            GR_TDM_SEG_PAIR  (_seg + GR_NB)
        %endif
        %if _j + 1 < GR_NSTEPS
            GR_LOAD_X        (_j + 1)
            %if !_is_last
                GR_LOAD_W_LDS (_j + 1)
            %endif
        %endif
        %if _odd == 0
            %assign _fl (GR_NSTEPS - 2 - 2 * _p)
            R4_S_WAIT_LOADCNT _fl
            %if _j == 0
                ; V_XSS (issued before all 8 WS loads) has landed by _fl=6.
                R4_V_PERM_B32 (V_XSS + 0), R_VSRC(V_XSS + 0), R_VSRC(V_XSS + 0), 56
                R4_V_PERM_B32 (V_XSS + 1), R_VSRC(V_XSS + 1), R_VSRC(V_XSS + 1), 56
                R4_V_PERM_B32 (V_XSS + 2), R_VSRC(V_XSS + 2), R_VSRC(V_XSS + 2), 56
                R4_V_PERM_B32 (V_XSS + 3), R_VSRC(V_XSS + 3), R_VSRC(V_XSS + 3), 56
            %endif
            R4_V_PERM_B32    _ws0, R_VSRC(_ws0), R_VSRC(_ws0), 56
            R4_V_PERM_B32    _ws1, R_VSRC(_ws1), R_VSRC(_ws1), 56
        %endif

        G1250_WMMA_FP8_FP4_BROW _ac0, _wx, _ww0, _ac0, _wxs, _ws0, _odd
        G1250_WMMA_FP8_FP4_BROW _ac1, _wx, _ww1, _ac1, _wxs, _ws1, _odd

        %if _j + 1 < GR_NSTEPS && _is_last
            %assign _rtn (GR_NSEG - 1 - (_seg + 1))
            %if _rtn > GR_NB - 1
                %assign _rtn (GR_NB - 1)
            %endif
            G1250_S_WAIT_TENSORCNT (2 * _rtn)
            GR_LOAD_W_LDS    (_j + 1)
        %endif
        %assign _j _j + 1
    %endrep

    G1250_S_WAIT_ALU_VA_VDST0
    G1250_S_WAIT_TENSORCNT 0
    R4_S_WAIT_DSCNT      0
    R4_S_ADD_CO_U32      42, 42, R_IMM(1)
    R4_S_CMP_LT_U32      42, R_IMM(GR_NSLICE)
    R4_S_CBRANCH_SCC0    .epilogue
    R4_S_MOV_B32_LIT     68, GR_X_SLICE_B
    R4_S_ADD_CO_U32      40, 40, 68
    R4_S_ADD_CO_U32      41, 41, R_IMM(GR_XS_SLICE_B)
    R4_S_MOV_B32_LIT     68, GR_W_SLICE_B
    GR_ADD64             12, 68, R_IMM(0)
    GR_ADD64             16, 68, R_IMM(0)
    R4_S_MOV_B32_LIT     68, GR_WS_SLICE_B
    GR_ADD64             14, 68, R_IMM(0)
    GR_ADD64             18, 68, R_IMM(0)
    R4_S_MOV_B32         58, R_IMM(0)
    R4_S_BRANCH          .slice_next

; ======================================================================== Epilogue (DPP reduction + fused stores)
.epilogue:
    R4_S_MOV_B32         59, 36
    R4_S_MOV_B32         60, 37
    R4_V_MOV_B32_E32     E_ZERO, R_IMM(0)
    R4_V_MOV_B32_LIT     E_PADSC, 0x00007F7F
    R4_S_MOV_B32         57, R_IMM(0)
    R4_S_CMP_EQ_U32      46, R_IMM(17)
    R4_S_CBRANCH_SCC0    .no_pad
    R4_S_MOV_B32_LIT     68, 576
    R4_S_CMP_EQ_U32      28, 68
    R4_S_CBRANCH_SCC0    .no_pad
    R4_S_AND_B32         57, 33, R_IMM(1)
.no_pad:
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
    R4_V_LSHLREV_B32_E32 (E_T + 8), R_IMM(3), 2

    %assign _i 0
    %rep 8
        %if EXIT_ROWS == 1 && _i > 0
            R4_S_CMP_LT_U32      R_IMM(_i), 59
            R4_S_CBRANCH_SCC0    .stores
        %endif
        GR_READLANE          76, 8, R_IMM(_i)
        GR_READLANE          77, 8, R_IMM(_i + 8)
        R4_V_MOV_B32_E32     (E_T + 1), 77
        R4_V_CMP_NE_U32_E32  R_IMM(0), 2
        R4_V_CNDMASK_B32_E32 (E_T + 0), 76, (E_T + 1)
        DSV41_CLAMPED_SWIGLU_WEIGHT_BF16 (V_ACC0_G + _i), (V_ACC0_U + _i), (E_T + 0), (E_T + 1), 64, 65, 66, 67, 68
        DSV41_CLAMPED_SWIGLU_WEIGHT_BF16 (V_ACC1_G + _i), (V_ACC1_U + _i), (E_T + 0), (E_T + 1), 64, 65, 66, 67, 68
        R4_V_AND_B32_E32     (E_T + 1), 69, (V_ACC0_G + _i)
        R4_V_AND_B32_E32     (E_T + 2), 69, (V_ACC1_G + _i)
        R4_V_MAX_NUM_F32_E32 (E_T + 1), R_VSRC(E_T + 1), (E_T + 2)
        G1250_V_MAX_NUM_F32_DPP (E_T + 1), (E_T + 1), (E_T + 1), 0x00B1
        G1250_V_MAX_NUM_F32_DPP (E_T + 1), (E_T + 1), (E_T + 1), 0x004E
        G1250_V_MAX_NUM_F32_DPP (E_T + 1), (E_T + 1), (E_T + 1), 0x0164
        G1250_V_MAX_NUM_F32_DPP (E_T + 1), (E_T + 1), (E_T + 1), 0x0168
        DSV41_MXFP8_QUANT_SCALE (E_T + 1), (E_C + _i), (E_T + 2), (E_T + 3), 70, 71, 72, 73
        R4_V_MUL_F32_E32     (E_T + 3), R_VSRC(E_T + 2), (V_ACC0_G + _i)
        R4_V_MIN_NUM_F32_E32 (E_T + 3), 74, (E_T + 3)
        R4_V_MAX_NUM_F32_E32 (E_T + 3), 75, (E_T + 3)
        G1250_V_MOV_B32_DPP  (E_T + 4), (E_T + 3), 0x0B1
        G1250_V_MOV_B32_DPP  (E_T + 5), (E_T + 3), 0x04E
        G1250_V_MOV_B32_DPP  (E_T + 6), (E_T + 3), 0x01B
        G1250_V_CVT_PK_FP8_F32_LO (E_B0 + _i), (E_T + 3), (E_T + 4)
        G1250_V_CVT_PK_FP8_F32_HI (E_B0 + _i), (E_T + 5), (E_T + 6)
        R4_V_MUL_F32_E32     (E_T + 3), R_VSRC(E_T + 2), (V_ACC1_G + _i)
        R4_V_MIN_NUM_F32_E32 (E_T + 3), 74, (E_T + 3)
        R4_V_MAX_NUM_F32_E32 (E_T + 3), 75, (E_T + 3)
        G1250_V_MOV_B32_DPP  (E_T + 4), (E_T + 3), 0x0B1
        G1250_V_MOV_B32_DPP  (E_T + 5), (E_T + 3), 0x04E
        G1250_V_MOV_B32_DPP  (E_T + 6), (E_T + 3), 0x01B
        G1250_V_CVT_PK_FP8_F32_LO (E_B1 + _i), (E_T + 3), (E_T + 4)
        G1250_V_CVT_PK_FP8_F32_HI (E_B1 + _i), (E_T + 5), (E_T + 6)
        R4_V_ADD_NC_U32_E32  (E_T + 7), R_IMM(_i), (E_T + 8)
        R4_V_MUL_LO_U32      (E_DA + _i), R_VSRC(E_T + 7), 29
        R4_V_ADD_NC_U32_E32  (E_DA + _i), R_VSRC(E_DA + _i), 1
        R4_V_MUL_LO_U32      (E_SA + _i), R_VSRC(E_T + 7), 30
        %assign _i _i + 1
    %endrep

.stores:
    R4_S_LSHL_B32        80, 60, R_IMM(4)
    R4_S_MUL_I32         76, 80, 29
    G1250_S_MUL_HI_U32   77, 80, 29
    R4_S_MUL_I32         78, 80, 30
    G1250_S_MUL_HI_U32   79, 80, 30
    R4_S_LSHL_B32        80, 46, R_IMM(5)
    GR_ADD64             76, 80, R_IMM(0)
    GR_ADD64             76, 22, 23
    GR_ADD64             78, 46, R_IMM(0)
    GR_ADD64             78, 24, 25

    R4_S_CMP_LT_U32      59, R_IMM(8)
    G1250_S_CSELECT_B32  80, 59, R_IMM(8)
    R4_S_SUB_CO_U32      81, 59, R_IMM(8)
    R4_S_CMP_LT_U32      59, R_IMM(8)
    G1250_S_CSELECT_B32  81, R_IMM(0), 81

%macro GR_ROWS_PAIR 0
    R4_S_MOV_B32_LIT     S_EXEC_LO, 0x11111111
    %assign _i 0
    %rep 8
        R4_S_CMP_LT_U32      R_IMM(_i), 80
        R4_S_CBRANCH_SCC0    %%done
        R4_S_CMP_EQ_U32      81, R_IMM(_i)
        R4_S_CBRANCH_SCC0    %%same_%[_i]
        G1250_S_WAIT_XCNT    0
        R4_S_MOV_B32_LIT     S_EXEC_LO, 0x00001111
%%same_%[_i]:
        R4_GLOBAL_STORE_B32  (E_DA + _i), (E_B0 + _i), 76, 0
        R4_GLOBAL_STORE_B32  (E_DA + _i), (E_B1 + _i), 76, 16
        %assign _i _i + 1
    %endrep
%%done:
    G1250_S_WAIT_XCNT    0
%endmacro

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

    G1250_S_WAIT_ALU_VA_VDST0
    GR_ROWS_PAIR
    GR_ROWS              0x00010001, G1250_GLOBAL_STORE_B8, E_SA, E_C, 1, 78, 0

    R4_S_CMP_EQ_U32      57, R_IMM(0)
    R4_S_CBRANCH_SCC1    .pad_done
    GR_ROWS              0x00010001, G1250_GLOBAL_STORE_B16, E_SA, E_PADSC, 0, 78, 1
    R4_S_MOV_B32         S_EXEC_LO, R_NEG(1)
    G1250_S_WAIT_ALU_VM_VSRC0
    R4_V_SUB_NC_U32_E32  E_PADOFF, R_VSRC(6), 1
    %assign _i 0
    %rep 8
        R4_V_ADD_NC_U32_E32  (E_DA + _i), R_VSRC(E_DA + _i), E_PADOFF
        %assign _i _i + 1
    %endrep
    G1250_S_WAIT_ALU_VA_VDST0
    GR_ROWS              0xFFFFFFFF, R4_GLOBAL_STORE_B32, E_DA, E_ZERO, 0, 76, 32
.pad_done:
    R4_S_MOV_B32         S_EXEC_LO, R_NEG(1)

.exit:
    R4_S_WAIT_STORECNT   0
    G1250_S_SENDMSG_DEALLOC_VGPRS
    R4_S_ENDPGM
_gr_end:
