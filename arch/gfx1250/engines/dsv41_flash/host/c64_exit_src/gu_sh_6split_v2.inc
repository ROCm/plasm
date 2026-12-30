; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; gu_sh_6split_v2.inc
; Shared 6-Wave Split-K FP8xFP8 Shared-Expert Path for K_MOE_GU_SH v2 (gfx1250)
;
; Grid layout: sh_chunks * (I / 32) shared WGs FIRST [0 .. sh_wgs - 1], then max_tasks * (I / 192) routed WGs.
; Each shared WG (6 Wave32 = 192 threads) owns ONE 32-col MXFP8 group g (0..17 for I=576, 0..71 for I=2304):
;   - Waves 0..3 own 7 K-steps each: k = 0..6, 7..13, 14..20, 21..27
;   - Waves 4..5 own 6 K-steps each: k = 28..33, 34..39
;   - 6 active waves, no X-fill barriers, 13 VMEM loads in flight overlapping each WMMA pair,
;     1 single LDS reduction barrier (20 KiB LDS, 0 bank conflicts, Waves 1..5 exit immediately after store),
;     Wave 0 sums partials in exact left-to-right K order ((((w0+w1)+w2)+w3)+w4)+w5 and jumps to .epilogue.
;
; Caller must define: V_SH_XS (2 VGPRs), V_SH_W (32 VGPRs), V_SH_WS (4 VGPRs), V_SH_B0 (16), V_SH_B1 (17)
; Entry live SGPRs: s2=wg, s3=wave(0..5), s[8:11]=x,xs, s[22:25]=out,out_s, s26=n_tasks, s27=H(5120),
;   s28=I(576/2304), s29=mid_k, s30=mid_s, s33=flags, s60=sh_mult(18/72), s61=sh_div_shift(4/6), s92=sh_M.

%macro SH_LOAD_X_STEP 3 ; vdst_x16, vdst_xs, k_rel (0..6)
    R4_GLOBAL_LOAD_B128  ((%1) + 0),  10, 8,  ((%3) * 128 + 0)
    R4_GLOBAL_LOAD_B128  ((%1) + 4),  10, 8,  ((%3) * 128 + 64)
    R4_GLOBAL_LOAD_B128  ((%1) + 8),  10, 8,  ((%3) * 128 + 32)
    R4_GLOBAL_LOAD_B128  ((%1) + 12), 10, 8,  ((%3) * 128 + 96)
    R4_GLOBAL_LOAD_B32   (%2),        11, 10, ((%3) * 4)
%endmacro

%macro SH_LOAD_W_STEP 4 ; vdst16, vaddr, saddr, k_rel (0..6)
    R4_GLOBAL_LOAD_B128  ((%1) + 0),  %2, %3, ((%4) * 128 + 0)
    R4_GLOBAL_LOAD_B128  ((%1) + 4),  %2, %3, ((%4) * 128 + 64)
    R4_GLOBAL_LOAD_B128  ((%1) + 8),  %2, %3, ((%4) * 128 + 32)
    R4_GLOBAL_LOAD_B128  ((%1) + 12), %2, %3, ((%4) * 128 + 96)
%endmacro

.shared:
    R4_S_LOAD_B256       12, 0, DSV41_GU_SH_W1_PTR  ; s[12:19] = sh_w1, sh_w1s, sh_w3, sh_w3s
    R4_S_MOV_B32_LIT     69, 0xE38E38E4             ; ceil(2^36 / 18)
    G1250_S_MUL_HI_U32   44, 2, 69
    R4_S_LSHR_B32        44, 44, 61                 ; s44 = chunk = wg / (18 or 72)
    R4_S_MUL_I32         68, 44, 60
    R4_S_SUB_CO_U32      46, 2, 68                  ; s46 = g = wg % (18 or 72)

    R4_S_LSHL_B32        75, 44, R_IMM(4)           ; s75 = first_tok = chunk * 16
    R4_S_SUB_CO_U32      36, 92, 75                 ; rem = sh_M - first_tok
    R4_S_CMP_LT_U32      36, R_IMM(16)
    G1250_S_CSELECT_B32  36, 36, R_IMM(16)          ; s36 = n_toks = min(16, rem)
    R4_S_ADD_CO_U32      37, 26, 44                 ; s37 = slot_id = n_tasks + chunk
    R4_S_MOV_B32_LIT     56, DSV41_WMMA_SCALE_PERM

    ; Compute wave's K-split start s40: waves 0..3 -> w*7 (7 steps); waves 4..5 -> 28 + (w-4)*6 (6 steps)
    R4_S_MUL_I32         40, 3, R_IMM(7)
    R4_S_SUB_CO_U32      68, 3, R_IMM(4)
    R4_S_MUL_I32         68, 68, R_IMM(6)
    R4_S_ADD_CO_U32      68, 68, R_IMM(28)
    R4_S_CMP_LT_U32      3, R_IMM(4)
    G1250_S_CSELECT_B32  40, 40, 68                 ; s40 = k_start (0, 7, 14, 21, 28, 34)

    ; Clamped per-lane tok_idx in v7 (OOB-safe), route weight = 1.0f in v8, v6 = (lane&15)*4 (for epilogue pad)
    R4_V_LSHLREV_B32_E32 6, R_IMM(2), 1
    R4_V_ADD_NC_U32_E32  7, 75, 1
    R4_V_MOV_B32_E32     9, 75
    R4_V_CMP_GT_U32_E32  36, 1
    R4_V_CNDMASK_B32_E32 7, R_VSRC(9), 7
    R4_V_MOV_B32_E32     8, R_F1

    ; Per-lane global byte offsets: v10 = X, v11 = XS, v16 = sh_w tile0, v17 = sh_w tile1
    R4_V_LSHLREV_B32_E32 9, R_IMM(4), 2             ; (lane >> 4) * 16
    R4_V_MUL_LO_U32      10, R_VSRC(7), 27          ; valid_tok * 5120
    R4_V_ADD_NC_U32_E32  10, R_VSRC(10), 9
    R4_S_MOV_B32_LIT     68, 160
    R4_V_MUL_LO_U32      11, R_VSRC(7), 68          ; valid_tok * 160
    R4_V_MUL_LO_U32      V_SH_B0, R_VSRC(1), 27     ; (lane & 15) * 5120
    R4_V_ADD_NC_U32_E32  V_SH_B0, R_VSRC(V_SH_B0), 9
    R4_S_MOV_B32_LIT     68, 81920                  ; 16 * 5120
    R4_V_ADD_NC_U32_E32  V_SH_B1, 68, V_SH_B0

    %assign _r 0
    %rep 32
        R4_V_MOV_B32_E32 (V_ACC0_G + _r), R_IMM(0)
        %assign _r _r + 1
    %endrep

    R4_S_WAIT_KMCNT      0                          ; s[12:19] = sh_w1, sh_w1s, sh_w3, sh_w3s ready

    ; Advance x, xs, sh_w1, sh_w3, sh_w1s, sh_w3s to (g, k_start)
    R4_S_LSHL_B32        72, 40, R_IMM(7)           ; s72 = k_start * 128
    R4_S_LSHL_B32        73, 40, R_IMM(2)           ; s73 = k_start * 4
    GR_ADD64             8,  72, R_IMM(0)           ; x += k_start * 128
    GR_ADD64             10, 73, R_IMM(0)           ; xs += k_start * 4

    R4_S_MOV_B32_LIT     68, 163840                 ; 32 * 5120
    R4_S_MUL_I32         70, 46, 68
    G1250_S_MUL_HI_U32   71, 46, 68
    GR_ADD64             70, 72, R_IMM(0)
    GR_ADD64             12, 70, 71                 ; sh_w1 += g*163840 + k_start*128
    GR_ADD64             16, 70, 71                 ; sh_w3 += g*163840 + k_start*128

    R4_S_MOV_B32_LIT     68, 160
    R4_S_MUL_I32         70, 46, 68
    G1250_S_MUL_HI_U32   71, 46, 68
    GR_ADD64             70, 73, R_IMM(0)
    GR_ADD64             14, 70, 71                 ; sh_w1s += g*160 + k_start*4
    GR_ADD64             18, 70, 71                 ; sh_w3s += g*160 + k_start*4

    ; Prefetch all 6 (or 7 if wave < 4) shared scale dwords into s[48:54] (w1s) & s[80:86] (w3s)
    %assign _si 0
    %rep 6
        R4_S_LOAD_B32    (48 + _si), 14, (_si * 4)
        R4_S_LOAD_B32    (80 + _si), 18, (_si * 4)
        %assign _si _si + 1
    %endrep
    R4_S_CMP_LT_U32      3, R_IMM(4)
    R4_S_CBRANCH_SCC0    .sh_sc6_done
    R4_S_LOAD_B32        54, 14, 24
    R4_S_LOAD_B32        86, 18, 24
.sh_sc6_done:

    ; Prime k_rel = 0: 13 VMEM loads in flight (X[4] + XS[1] + W1_t0[4] + W1_t1[4]).
    G1250_S_WAIT_ALU_VA_VDST0
    SH_LOAD_X_STEP       (V_X + 0),    (V_SH_XS + 0), 0
    SH_LOAD_W_STEP       (V_SH_W + 0),  V_SH_B0, 12, 0
    SH_LOAD_W_STEP       (V_SH_W + 16), V_SH_B1, 12, 0

    ; Wait for SMEM scales while k_rel=0 VMEM loads are in flight, unpack k_rel=0 scales
    R4_S_WAIT_KMCNT      0
    R4_V_MOV_B32_E32     (V_SH_WS + 0), 48
    R4_V_PERM_B32        (V_SH_WS + 0), R_VSRC(V_SH_WS + 0), R_VSRC(V_SH_WS + 0), 56
    R4_V_MOV_B32_E32     (V_SH_WS + 1), 80
    R4_V_PERM_B32        (V_SH_WS + 1), R_VSRC(V_SH_WS + 1), R_VSRC(V_SH_WS + 1), 56

    ; Unrolled 6 mandatory K-steps (k_rel = 0..5)
    %assign _wk 0
    %rep 6
        %assign _wx    (V_X + 16 * (_wk & 1))
        %assign _nwx   (V_X + 16 * ((_wk + 1) & 1))
        %assign _wxs   (V_SH_XS + (_wk & 1))
        %assign _nwxs  (V_SH_XS + ((_wk + 1) & 1))
        %assign _ws1   (V_SH_WS + 2 * (_wk & 1))
        %assign _ws3   (_ws1 + 1)
        %assign _nws1  (V_SH_WS + 2 * ((_wk + 1) & 1))
        %assign _nws3  (_nws1 + 1)

        R4_S_WAIT_LOADCNT    4                  ; X(_wk) + XS(_wk) + W1_t0(_wk) landed; W1_t1(_wk) [4] in flight
        R4_V_PERM_B32        _wxs, R_VSRC(_wxs), R_VSRC(_wxs), 56
        G1250_WMMA_F8F8_16x16x128 V_ACC0_G, _wx, (V_SH_W + 0),  V_ACC0_G, _wxs, _ws1
        R4_S_WAIT_LOADCNT    0                  ; W1_t1(_wk) landed
        G1250_WMMA_F8F8_16x16x128 V_ACC1_G, _wx, (V_SH_W + 16), V_ACC1_G, _wxs, _ws1

        %if _wk < 5
            R4_V_MOV_B32_E32 _nws1, (48 + _wk + 1)
            R4_V_PERM_B32    _nws1, R_VSRC(_nws1), R_VSRC(_nws1), 56
            R4_V_NOP
            R4_V_NOP
        %else
            G1250_WMMA_WAIT_VALU_MIXED
        %endif
        G1250_S_WAIT_ALU_VA_VDST0
        SH_LOAD_W_STEP       (V_SH_W + 0),  V_SH_B0, 16, _wk
        SH_LOAD_W_STEP       (V_SH_W + 16), V_SH_B1, 16, _wk
        %if _wk < 5
            SH_LOAD_X_STEP   _nwx, _nwxs, (_wk + 1)     ; 13 loads in flight overlapping W3 WMMAs
            R4_S_WAIT_LOADCNT 9                         ; W3_t0(_wk) landed; W3_t1[4] + X_nxt[5] = 9
        %else
            R4_S_WAIT_LOADCNT 4
        %endif
        G1250_WMMA_F8F8_16x16x128 V_ACC0_U, _wx, (V_SH_W + 0),  V_ACC0_U, _wxs, _ws3
        %if _wk < 5
            R4_S_WAIT_LOADCNT 5                         ; W3_t1(_wk) landed; X_nxt[5] in flight
        %else
            R4_S_WAIT_LOADCNT 0
        %endif
        G1250_WMMA_F8F8_16x16x128 V_ACC1_U, _wx, (V_SH_W + 16), V_ACC1_U, _wxs, _ws3

        %if _wk < 5
            R4_V_MOV_B32_E32 _nws3, (80 + _wk + 1)
            R4_V_PERM_B32    _nws3, R_VSRC(_nws3), R_VSRC(_nws3), 56
            R4_V_NOP
            R4_V_NOP
            G1250_S_WAIT_ALU_VA_VDST0
            SH_LOAD_W_STEP   (V_SH_W + 0),  V_SH_B0, 12, (_wk + 1)
            SH_LOAD_W_STEP   (V_SH_W + 16), V_SH_B1, 12, (_wk + 1)
        %else
            G1250_WMMA_WAIT_VALU_MIXED
            G1250_S_WAIT_ALU_VA_VDST0
        %endif
        %assign _wk _wk + 1
    %endrep

    ; Optional 7th K-step (k_rel = 6) for waves 0..3 only
    R4_S_CMP_LT_U32      3, R_IMM(4)
    R4_S_CBRANCH_SCC0    .sh_reduce

    SH_LOAD_X_STEP       (V_X + 0),     (V_SH_XS + 0), 6
    SH_LOAD_W_STEP       (V_SH_W + 0),  V_SH_B0, 12, 6
    SH_LOAD_W_STEP       (V_SH_W + 16), V_SH_B1, 12, 6
    R4_V_MOV_B32_E32     (V_SH_WS + 0), 54
    R4_V_PERM_B32        (V_SH_WS + 0), R_VSRC(V_SH_WS + 0), R_VSRC(V_SH_WS + 0), 56
    R4_V_MOV_B32_E32     (V_SH_WS + 1), 86
    R4_V_PERM_B32        (V_SH_WS + 1), R_VSRC(V_SH_WS + 1), R_VSRC(V_SH_WS + 1), 56
    R4_S_WAIT_LOADCNT    4
    R4_V_PERM_B32        (V_SH_XS + 0), R_VSRC(V_SH_XS + 0), R_VSRC(V_SH_XS + 0), 56
    G1250_WMMA_F8F8_16x16x128 V_ACC0_G, (V_X + 0), (V_SH_W + 0),  V_ACC0_G, (V_SH_XS + 0), (V_SH_WS + 0)
    R4_S_WAIT_LOADCNT    0
    G1250_WMMA_F8F8_16x16x128 V_ACC1_G, (V_X + 0), (V_SH_W + 16), V_ACC1_G, (V_SH_XS + 0), (V_SH_WS + 0)
    G1250_WMMA_WAIT_VALU_MIXED
    G1250_S_WAIT_ALU_VA_VDST0
    SH_LOAD_W_STEP       (V_SH_W + 0),  V_SH_B0, 16, 6
    SH_LOAD_W_STEP       (V_SH_W + 16), V_SH_B1, 16, 6
    R4_S_WAIT_LOADCNT    4
    G1250_WMMA_F8F8_16x16x128 V_ACC0_U, (V_X + 0), (V_SH_W + 0),  V_ACC0_U, (V_SH_XS + 0), (V_SH_WS + 1)
    R4_S_WAIT_LOADCNT    0
    G1250_WMMA_F8F8_16x16x128 V_ACC1_U, (V_X + 0), (V_SH_W + 16), V_ACC1_U, (V_SH_XS + 0), (V_SH_WS + 1)
    G1250_WMMA_WAIT_VALU_MIXED
    G1250_S_WAIT_ALU_VA_VDST0

    ; ---- Single-Barrier Conflict-Free LDS Reduction (20 KiB = 5 waves x 4096 B) ----
.sh_reduce:
    R4_V_LSHLREV_B32_E32 5, R_IMM(4), 0             ; v5 = lane * 16
    R4_S_CMP_EQ_U32      3, R_IMM(0)
    R4_S_CBRANCH_SCC1    .sh_red_w0

    ; Waves 1..5 store their 32 accumulator VGPRs to LDS [(wave - 1) * 4096 + lane * 16] and exit.
    R4_S_SUB_CO_U32      68, 3, R_IMM(1)
    R4_S_LSHL_B32        68, 68, R_IMM(12)          ; (wave - 1) * 4096
    R4_V_ADD_NC_U32_E32  9, 68, 5
    G1250_S_WAIT_ALU_VA_VDST0
    %assign _si 0
    %rep 8
        R4_DS_STORE_B128 9, (V_ACC0_G + 4 * _si), (_si * 512)
        %assign _si _si + 1
    %endrep
    R4_S_WAIT_DSCNT      0
    GR_BARRIER
    R4_S_BRANCH          .exit

.sh_red_w0:
    GR_BARRIER
    G1250_S_WAIT_ALU_VA_VDST0
    ; Wave 0 accumulates waves 1..5 in exact left-to-right K order: ((((w0 + w1) + w2) + w3) + w4) + w5
    %assign _rw 0
    %rep 5
        %assign _si 0
        %rep 8
            R4_DS_LOAD_B128 (V_X + 4 * _si), 5, (_rw * 4096 + _si * 512)
            %assign _si _si + 1
        %endrep
        R4_S_WAIT_DSCNT  0
        %assign _rr 0
        %rep 32
            R4_V_ADD_F32_E32 (V_ACC0_G + _rr), R_VSRC(V_ACC0_G + _rr), (V_X + _rr)
            %assign _rr _rr + 1
        %endrep
        %if _rw < 4
            G1250_S_WAIT_ALU_VA_VDST0
        %endif
        %assign _rw _rw + 1
    %endrep
    R4_S_BRANCH          .epilogue
