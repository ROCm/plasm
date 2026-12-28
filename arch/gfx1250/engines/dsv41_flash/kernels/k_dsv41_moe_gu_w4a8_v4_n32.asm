; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; MoE gate/up Wave 11 N=32/wave + b128-preloaded LDS scales TDM-ring kernel for M > 96 (gfx1250):
;   - Combines BOTH Wave 10 breakthroughs:
;       1. N=32/wave (T*3 = 1,296 WGs at M=192, I=576; T*12 at I=2304; blk=192):
;          halves X HBM/L2 fill + X-fill barriers, halves X ds_load_b128, zero epilogue GR_BARRIER,
;          zero L_EPI LDS round-trip, 1-cycle register absmax merge + pure v_mov_b32_dpp FP8 pack.
;       2. Coalesced 128-B-aligned global_load_b128 scale preloads into wave-private 7.5 KB L_WS
;          (6 waves x 1,280 B = 7,680 B, 10-K-step chunks, pre-permuted once on store):
;          zero global_load_b32 scale loads, 4-K-step (8-WMMA) latency hiding on every b128 refill,
;          and GR_S=1, GR_NB=2 fits in 74,752 B LDS (<= 81,920 B -> 4 WGs/CU = 24 waves/CU.).
;   - 128 VGPRs (8 waves/SIMD = 32 waves/CU; never limits 2/3/4 WGs/CU occupancy).
;   - Exact 112 B ABI, zero weight layout changes, 0-ULP bit-exact, v_nop after every TDM load.
;
; Build knobs:
;   GR_S          : K-steps per TDM segment (1 or 2; divides 20)
;   GR_NB         : TDM ring buffers per wave (2 or 3; each buffer holds tile0 + tile1)
;   GR_WTH        : W1/W3 TDM cache flag (0x10 = TH_LOAD_NT, 0x40 = TH_LOAD_NT_RT, 0x00 = default)
;   GR_EARLY      : 1 = issue initial GR_NB TDM pairs before GR_FILL
;   GR_NOWMMAWAIT : 1 = omit inner v_nopx4 (keep once after K-loop); 0 = keep inner waits

bits 64
%include "dsv41_w4a8_isa.inc"
%include "dsv41_moe_abi.inc"

%ifndef GR_S
%define GR_S 1
%endif
%ifndef GR_NB
%define GR_NB 2
%endif
%ifndef GR_WTH
%define GR_WTH TDM_FLAG_TH_NT
%endif
%ifndef GR_EARLY
%define GR_EARLY 1
%endif
%ifndef GR_NOWMMAWAIT
%define GR_NOWMMAWAIT 1
%endif

%if (GR_S != 1 && GR_S != 2) || (GR_NB < 2 || GR_NB > 4)
%error "GR_S must be 1 or 2; GR_NB in 2..4"
%endif

%define GR_SEG_B     (GR_S * 1024)
%define GR_SEG_DW    (GR_S * 256)
%define GR_SLOT_B    (2 * GR_SEG_B)             ; tile0 + tile1 per ring slot
%define GR_RING_B    (GR_NB * GR_SLOT_B)
%define GR_NSEG_W    (20 / GR_S)
%define GR_NSEG      (40 / GR_S)
%define GR_DX        2
%define GR_WS_TILE   640                        ; 10 K-steps x 64 B per tile
%define GR_WS_WAVE   1280                       ; tile0 (640 B) + tile1 (640 B) per wave

; ---- LDS Layout (NO L_EPI.):
;   0..40959       : X half (40,960 B)
;   40960..42303   : XS half (1,344 B, pre-permuted)
;   42496..50175   : L_WS wave-private 10-K-step scale ring (6 x 1,280 B = 7,680 B)
;   50176..end     : L_TDM per-wave W1/W3 TDM ring (256B-aligned: 50176 = 196 * 256)
;   Totals: s1nb2=74,752 B (4 WGs/CU.), s1nb3=87,040 B (3), s2nb2=99,328 B (3), s2nb3=123,904 B (2)
%define L_XS         40960
%define L_WS         42496
%define L_TDM        (L_WS + 6 * GR_WS_WAVE)    ; 50,176 B
%define GR_LDS       ((L_TDM + 6 * GR_RING_B + 511) & ~511)
%if GR_LDS > 163840
%error "LDS exceeds 160 KiB"
%endif

; ---- VGPR (128 VGPRs = 8 waves/SIMD = 32 waves/CU.)
; v0..15: lane, lane&15, lane>>4, tmp3, V_WSST(s89+lane*16), lane*16, (lane&15)*4, row_toks, row_wts,
;         min(lane,19)*4, v10..14 X/XS LDS read addrs, v15 (lane>>3)*2048
%define V_WSST       4                          ; s89 + lane * 16 (L_WS b128 store addr)
%define V_WLDS       16                         ; L_TDM + wave * GR_RING_B + lane * 16
%define V_WSLDS      17                         ; L_WS  + wave * 1280 + (lane & 15) * 4
%define V_ACC0_G     18                         ; tile0 gate (v18..25, even-aligned)
%define V_ACC1_G     26                         ; tile1 gate (v26..33, even-aligned)
%define V_ACC0_U     34                         ; tile0 up   (v34..41, even-aligned)
%define V_ACC1_U     42                         ; tile1 up   (v42..49, even-aligned)
%define V_X          50                         ; [2][16] = 32 VGPRs (v50..81, even-aligned)
%define V_XS         82                         ; [2]     =  2 VGPRs (v82..83)
%define V_W          84                         ; [2][16] = 32 VGPRs (v84..115, even-aligned; +0=t0, +8=t1)
%define V_WS         116                        ; [2][2]  =  4 VGPRs (v116..119, double-buffered t0/t1)
%define V_WSB0       120                        ; [4]     =  4 VGPRs (v120..123, b128 preload buf t0)
%define V_WSB1       124                        ; [4]     =  4 VGPRs (v124..127, b128 preload buf t1)
%define GR_VTOP      128
%define GR_VGPRS     ((GR_VTOP + 15) & ~15)     ; 128 VGPRs

; Fill scratch inside V_X + V_XS (v50..83, dead during fill)
%define F_D(i)       (V_X + 4 * (i))            ; v50..65 (16 VGPRs, even-aligned)
%define F_L(i)       (V_X + 16 + (i))           ; v66..69
%define F_G(i)       (V_X + 20 + (i))           ; v70..73
%define F_SD(i)      (V_X + 24 + (i))           ; v74..76
%define F_SL(i)      (V_X + 27 + (i))           ; v77..79
%define F_SG(i)      (V_X + 30 + (i))           ; v80..82

; Epilogue scratch inside v50..127 (V_X, V_XS, V_W, V_WS, V_WSB dead in epilogue)
%define E            V_X
%define E_B0         (E + 0)                    ; v50..57  tile0 FP8 packed dwords
%define E_B1         (E + 8)                    ; v58..65  tile1 FP8 packed dwords
%define E_C          (E + 16)                   ; v66..73  UE8M0 group scales
%define E_DA         (E + 24)                   ; v74..81  data byte offsets
%define E_SA         (E + 32)                   ; v82..89  scale byte offsets
%define E_T          (E + 40)                   ; v90..99  epilogue temps
%define E_ZERO       (E + 50)                   ; v100     0
%define E_PADSC      (E + 51)                   ; v101     0x00007F7F
%define E_PADOFF     (E + 52)                   ; v102     (lane & 15) * 3

; ---- ISA Helpers ----
%macro G1250_V_MOV_B32_DPP 3 ; vdst, vsrc, dpp_ctrl9
    dd (0x7E0002FA | (((%1) & 0xFF) << 17)), (0xFF000000 | (((%3) & 0x1FF) << 8) | ((%2) & 0xFF))
%endmacro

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

; Preload 512 B (k%10 = 0..7) of scale chunk %1 (1=W1[10..19], 2=W3[0..9], 3=W3[10..19]) into V_WSB0/V_WSB1
%macro GR_PRELOAD_WS_LO 1
    %if (%1) < 2
        %assign _wsb 14
        %assign _wbo ((%1) * 640)
    %else
        %assign _wsb 18
        %assign _wbo (((%1) - 2) * 640)
    %endif
    R4_GLOBAL_LOAD_B128  V_WSB0, 5, _wsb, (_wbo + 0)
    R4_GLOBAL_LOAD_B128  V_WSB1, 5, _wsb, (_wbo + 2560)
%endmacro

; Preload 128 B tail (k%10 = 8..9, lane < 8) of scale chunk %1 into V_WSB0/V_WSB1
%macro GR_PRELOAD_WS_HI 1
    %if (%1) < 2
        %assign _wsb 14
        %assign _wbo ((%1) * 640 + 512)
    %else
        %assign _wsb 18
        %assign _wbo (((%1) - 2) * 640 + 512)
    %endif
    R4_V_CMP_GT_U32_E32  R_IMM(8), 0            ; lane < 8 (128 B = 2 K-steps x 64 B)
    G1250_S_WAIT_XCNT    0
    R4_S_AND_SAVEEXEC_B32 75, S_VCC_LO
    R4_GLOBAL_LOAD_B128  V_WSB0, 5, _wsb, (_wbo + 0)
    R4_GLOBAL_LOAD_B128  V_WSB1, 5, _wsb, (_wbo + 2560)
    G1250_S_WAIT_XCNT    0
    R4_S_MOV_B32         S_EXEC_LO, 75
%endmacro

; Commit 512 B lo part (V_WSB0/V_WSB1) -> pre-permute -> store into wave-private L_WS[0..511] & [640..1151]
%macro GR_COMMIT_WS_LO 0
    R4_S_WAIT_LOADCNT    0
    %assign _wr V_WSB0
    %rep 8
        R4_V_PERM_B32    _wr, R_VSRC(_wr), R_VSRC(_wr), 56
        %assign _wr _wr + 1
    %endrep
    R4_DS_STORE_B128     V_WSST, V_WSB0, 0
    R4_DS_STORE_B128     V_WSST, V_WSB1, GR_WS_TILE
%endmacro

; Commit 128 B hi part (V_WSB0/V_WSB1) -> pre-permute -> store into wave-private L_WS[512..639] & [1152..1279]
%macro GR_COMMIT_WS_HI 0
    R4_S_WAIT_LOADCNT    0
    %assign _wr V_WSB0
    %rep 8
        R4_V_PERM_B32    _wr, R_VSRC(_wr), R_VSRC(_wr), 56
        %assign _wr _wr + 1
    %endrep
    R4_V_CMP_GT_U32_E32  R_IMM(8), 0
    R4_S_AND_SAVEEXEC_B32 75, S_VCC_LO
    R4_DS_STORE_B128     V_WSST, V_WSB0, 512
    R4_DS_STORE_B128     V_WSST, V_WSB1, (GR_WS_TILE + 512)
    R4_S_MOV_B32         S_EXEC_LO, 75
%endmacro

; Issue 2x 1D TDM loads (tile0 then tile1) for segment %1 (0..GR_NSEG-1) into ring slot (%1 % GR_NB)
%macro GR_TDM_SEG_PAIR 1
    %assign _slot ((%1) % GR_NB)
    %if (%1) < GR_NSEG_W
        %assign _wb 12
        %assign _off0 ((%1) * GR_SEG_B)
    %else
        %assign _wb 16
        %assign _off0 (((%1) - GR_NSEG_W) * GR_SEG_B)
    %endif
    %assign _off1 (40960 + _off0)
    ; ---- tile0 -> s88 + _slot * GR_SLOT_B ----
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
    ; ---- tile1 -> s88 + _slot * GR_SLOT_B + GR_SEG_B ----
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

; Load tile0 + tile1 W of K-step %1 from TDM LDS ring into V_W[%1 & 1][0..15]
%macro GR_LOAD_W_LDS 1
    %assign _lseg  ((%1) / GR_S)
    %assign _lsub  ((%1) % GR_S)
    %assign _lslot (_lseg % GR_NB)
    %assign _lb0   (_lslot * GR_SLOT_B + _lsub * 1024)
    %assign _lb1   (_lslot * GR_SLOT_B + GR_SEG_B + _lsub * 1024)
    %assign _lwd   (V_W + 16 * ((%1) & 1))
    R4_DS_LOAD_B128      (_lwd + 0),  V_WLDS, (_lb0 + 0)
    R4_DS_LOAD_B128      (_lwd + 4),  V_WLDS, (_lb0 + 512)
    R4_DS_LOAD_B128      (_lwd + 8),  V_WLDS, (_lb1 + 0)
    R4_DS_LOAD_B128      (_lwd + 12), V_WLDS, (_lb1 + 512)
%endmacro

; Load pre-permuted tile0 + tile1 scales of K-step %1 from wave-private L_WS into V_WS[%1 & 1][0..1]
%macro GR_LOAD_WS_LDS 1
    %assign _k10   ((%1) % 10)
    %assign _lwsd  (V_WS + 2 * ((%1) & 1))
    R4_DS_LOAD_B32       (_lwsd + 0), V_WSLDS, (_k10 * 64)
    R4_DS_LOAD_B32       (_lwsd + 1), V_WSLDS, (GR_WS_TILE + _k10 * 64)
%endmacro

; Load X of K-step %1 from LDS into V_X[%1 & 1] and pre-permuted V_XS[%1 & 1]
%macro GR_LOAD_X 1
    %assign _xk ((%1) % 20)
    %assign _xb (V_X + 16 * ((%1) % GR_DX))
    R4_DS_LOAD_B128      (_xb + 0),  10, (_xk * 2048)
    R4_DS_LOAD_B128      (_xb + 4),  11, (_xk * 2048)
    R4_DS_LOAD_B128      (_xb + 8),  12, (_xk * 2048)
    R4_DS_LOAD_B128      (_xb + 12), 13, (_xk * 2048)
    R4_DS_LOAD_B32       (V_XS + ((%1) % GR_DX)), 14, (_xk * 4)
%endmacro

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
    R4_V_PERM_B32        F_SD(%1), R_VSRC(F_SD(%1)), R_VSRC(F_SD(%1)), 56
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
    R4_S_LSHR_B32        3, 3, R_IMM(5)         ; s3 = wave (0..5)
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
    R4_S_SUB_CO_U32      46, 2, 68
    R4_S_MUL_I32         46, 46, R_IMM(6)
    R4_S_ADD_CO_U32      46, 46, 3              ; s46 = g = blk*6 + wave (32-col group)
    R4_S_LSHL_B32        47, 46, R_IMM(1)       ; s47 = tile0 = 2*g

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

    R4_V_LSHLREV_B32_E32 6, R_IMM(2), 1         ; v6 = (lane & 15) * 4
    R4_GLOBAL_LOAD_B32   7, 6, 20, DSV41_TASK_TOK_INDICES
    R4_GLOBAL_LOAD_B32   8, 6, 20, DSV41_TASK_TOK_WEIGHTS

    ; Base pointers for (expert, tile0); tile1 is +40960 (W) / +2560 (WS)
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
    GR_ADD64             14, 70, 71             ; w1s (tile0, 256B-aligned.)
    GR_ADD64             18, 70, 71             ; w3s (tile0, 256B-aligned.)
    R4_S_MOV_B32_LIT     56, DSV41_WMMA_SCALE_PERM

    ; Setup 1D TDM descriptor (D0=s[76:79], D1=s[80:87], s88=W ring base, s89=L_WS base)
    R4_S_MOV_B32         76, R_IMM(1)
    R4_S_MOV_B32_LIT     80, 0x00020000
    R4_S_MOV_B32_LIT     81, (GR_SEG_DW << 16)
    R4_S_MOV_B32_LIT     82, 0x00010000
    R4_S_MOV_B32_LIT     83, (GR_SEG_DW << 16)
    R4_S_MOV_B32         84, R_IMM(1)
    R4_S_MOV_B32_LIT     85, GR_SEG_DW
    R4_S_MOV_B32_LIT     86, 0x00010000
    R4_S_MOV_B32         87, R_IMM(0)

    R4_S_MOV_B32_LIT     68, GR_WS_WAVE
    R4_S_MUL_I32         89, 3, 68
    R4_S_MOV_B32_LIT     68, L_WS
    R4_S_ADD_CO_U32      89, 89, 68             ; s89 = L_WS + wave * 1280

    R4_S_MOV_B32_LIT     68, GR_RING_B
    R4_S_MUL_I32         88, 3, 68
    R4_S_MOV_B32_LIT     68, L_TDM
    R4_S_ADD_CO_U32      88, 88, 68             ; s88 = L_TDM + wave * GR_RING_B

    R4_V_LSHLREV_B32_E32 5, R_IMM(4), 0         ; v5 = lane * 16
    R4_V_ADD_NC_U32_E32  V_WLDS, 88, 5          ; V_WLDS  = s88 + lane * 16
    R4_V_ADD_NC_U32_E32  V_WSLDS, 89, 6         ; V_WSLDS = s89 + (lane & 15) * 4
    R4_V_LSHRREV_B32_E32 15, R_IMM(3), 0
    R4_V_LSHLREV_B32_E32 15, R_IMM(11), 15
    R4_V_MOV_B32_E32     9, R_IMM(19)
    R4_V_CMP_GT_U32_E32  R_IMM(20), 0
    R4_V_CNDMASK_B32_E32 9, R_VSRC(9), 0
    R4_V_LSHLREV_B32_E32 9, R_IMM(2), 9
    %assign _r 0
    %rep 32
        R4_V_MOV_B32_E32 (V_ACC0_G + _r), R_IMM(0)
        %assign _r _r + 1
    %endrep
    R4_S_WAIT_LOADCNT    0                      ; v7, v8 ready
    GR_READ_ADDR         10, 36, 0, L_XS        ; clobbers v3, v4
    R4_V_ADD_NC_U32_E32  V_WSST, 89, 5          ; v4 = s89 + lane * 16 (b128 L_WS store addr.)
    R4_S_MUL_I32         61, 43, R_IMM(5)
    R4_S_MOV_B32         42, R_IMM(0)
    R4_S_MOV_B32         40, R_IMM(0)
    R4_S_MOV_B32         41, R_IMM(0)
    R4_S_MOV_B32         58, R_IMM(1)

; ======================================================================== one half: 20 K-steps x 2 tiles x 2 (W1, W3)
.half:
%if GR_EARLY
    %assign _q 0
    %rep GR_NB
        GR_TDM_SEG_PAIR  _q
        %assign _q _q + 1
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
    R4_S_WAIT_LOADCNT    0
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
        GR_TDM_SEG_PAIR  _q
        %assign _q _q + 1
    %endrep
%endif
    ; Issue chunk 0 (W1S[0..9] for tile0 & tile1 = 4x global_load_b128 into V_W v84..99, dead during fill.)
    R4_GLOBAL_LOAD_B128  84, 5, 14, 0           ; W1S_t0[0..511]
    R4_GLOBAL_LOAD_B128  88, 5, 14, 2560        ; W1S_t1[0..511]
    R4_V_CMP_GT_U32_E32  R_IMM(8), 0            ; lane < 8 (128 B tail)
    G1250_S_WAIT_XCNT    0
    R4_S_AND_SAVEEXEC_B32 75, S_VCC_LO
    R4_GLOBAL_LOAD_B128  92, 5, 14, 512         ; W1S_t0[512..639]
    R4_GLOBAL_LOAD_B128  96, 5, 14, 3072        ; W1S_t1[512..639]
    G1250_S_WAIT_XCNT    0
    R4_S_MOV_B32         S_EXEC_LO, 75

    GR_LDS_FREE
    R4_S_WAIT_LOADCNT    4                      ; X & XS ready; chunk 0's 4 b128 scale loads stay in flight.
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

    ; Commit chunk 0 (W1S[0..9]) into wave-private L_WS (pre-permuted once.)
    R4_S_WAIT_LOADCNT    0
    %assign _wr 84
    %rep 16
        R4_V_PERM_B32    _wr, R_VSRC(_wr), R_VSRC(_wr), 56
        %assign _wr _wr + 1
    %endrep
    R4_DS_STORE_B128     V_WSST, 84, 0
    R4_DS_STORE_B128     V_WSST, 88, GR_WS_TILE
    R4_V_CMP_GT_U32_E32  R_IMM(8), 0
    R4_S_AND_SAVEEXEC_B32 75, S_VCC_LO
    R4_DS_STORE_B128     V_WSST, 92, 512
    R4_DS_STORE_B128     V_WSST, 96, (GR_WS_TILE + 512)
    R4_S_MOV_B32         S_EXEC_LO, 75
    R4_S_WAIT_DSCNT      0

    ; Prime seg 0 (2 TDM ops: tile0 + tile1) + X[0] + W[0] + WS[0] from LDS
    %assign _rt0 (GR_NSEG - 1)
    %if _rt0 > GR_NB - 1
        %assign _rt0 (GR_NB - 1)
    %endif
    G1250_S_WAIT_TENSORCNT (2 * _rt0)
    GR_LOAD_X            0
    GR_LOAD_W_LDS        0
    GR_LOAD_WS_LDS       0

    %assign _j 0
    %rep 40
        %assign _seg (_j / GR_S)
        %assign _sub (_j % GR_S)
        %assign _ws0 (V_WS + 2 * (_j & 1))
        %assign _ws1 (_ws0 + 1)
        %assign _wx  (V_X + 16 * (_j % GR_DX))
        %assign _wxs (V_XS + (_j % GR_DX))
        %assign _ww0 (V_W + 16 * (_j & 1))
        %assign _ww1 (_ww0 + 8)
        %if _j < 20
            %assign _ac0 V_ACC0_G
            %assign _ac1 V_ACC1_G
        %else
            %assign _ac0 V_ACC0_U
            %assign _ac1 V_ACC1_U
        %endif

        R4_S_WAIT_DSCNT      0                  ; X[_j], XS[_j], W0[_j], W1[_j], WS0[_j], WS1[_j] all ready.
        ; Overlapped 10-K-step scale chunk commits into wave-private L_WS (zero WAR, 4-K-step hidden.)
        %if _j == 8 || _j == 18 || _j == 28
            GR_COMMIT_WS_LO
        %elif _j == 13 || _j == 23 || _j == 33
            GR_COMMIT_WS_HI
        %endif
        %if _sub == GR_S - 1 && (_seg + GR_NB < GR_NSEG)
            GR_TDM_SEG_PAIR  (_seg + GR_NB)
        %endif
        %if _j + 1 < 40
            GR_LOAD_X        (_j + 1)
            GR_LOAD_WS_LDS   (_j + 1)
            %if _sub + 1 < GR_S
                GR_LOAD_W_LDS (_j + 1)
            %endif
        %endif

        G1250_V_WMMA_SCALE_F32_16X16X128_FP8_FP4 _ac0, _wx, _ww0, _ac0, _wxs, _ws0
        G1250_V_WMMA_SCALE_F32_16X16X128_FP8_FP4 _ac1, _wx, _ww1, _ac1, _wxs, _ws1
%if !GR_NOWMMAWAIT
        G1250_WMMA_WAIT_VALU_MIXED
%endif
        ; Overlapped b128 scale preloads (issued AFTER WMMAs; 4 K-steps = 8 WMMAs before commit.)
        %if _j == 4 || _j == 14 || _j == 24
            GR_PRELOAD_WS_LO ((_j / 10) + 1)
        %elif _j == 9 || _j == 19 || _j == 29
            GR_PRELOAD_WS_HI ((_j / 10) + 1)
        %endif

        %if _j + 1 < 40 && _sub == GR_S - 1
            %assign _rtn (GR_NSEG - 1 - (_seg + 1))
            %if _rtn > GR_NB - 1
                %assign _rtn (GR_NB - 1)
            %endif
            G1250_S_WAIT_TENSORCNT (2 * _rtn)
            GR_LOAD_W_LDS    (_j + 1)
        %endif
        %assign _j _j + 1
    %endrep

%if GR_NOWMMAWAIT
    G1250_WMMA_WAIT_VALU_MIXED
%endif
    G1250_S_WAIT_TENSORCNT 0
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
    R4_S_MOV_B32         58, R_IMM(0)
    R4_S_BRANCH          .half

; ======================================================================== Zero-Barrier, Zero-LDS Pure-DPP Epilogue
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

    GR_ROWS              0x11111111, R4_GLOBAL_STORE_B32, E_DA, E_B0, 1, 76, 0
    GR_ROWS              0x11111111, R4_GLOBAL_STORE_B32, E_DA, E_B1, 1, 76, 16
    GR_ROWS              0x00010001, G1250_GLOBAL_STORE_B8, E_SA, E_C, 1, 78, 0

    R4_S_CMP_EQ_U32      57, R_IMM(0)
    R4_S_CBRANCH_SCC1    .pad_done
    GR_ROWS              0x00010001, G1250_GLOBAL_STORE_B16, E_SA, E_PADSC, 0, 78, 1
    R4_S_MOV_B32         S_EXEC_LO, R_NEG(1)
    R4_V_SUB_NC_U32_E32  E_PADOFF, R_VSRC(6), 1
    %assign _i 0
    %rep 8
        R4_V_ADD_NC_U32_E32  (E_DA + _i), R_VSRC(E_DA + _i), E_PADOFF
        %assign _i _i + 1
    %endrep
    GR_ROWS              0xFFFFFFFF, R4_GLOBAL_STORE_B32, E_DA, E_ZERO, 0, 76, 32
.pad_done:
    R4_S_MOV_B32         S_EXEC_LO, R_NEG(1)
.exit:
    R4_S_WAIT_STORECNT   0
    G1250_S_SENDMSG_DEALLOC_VGPRS
    R4_S_ENDPGM
_gr_end:
