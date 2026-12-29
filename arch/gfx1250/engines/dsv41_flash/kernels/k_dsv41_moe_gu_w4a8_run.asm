; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; MoE gate/up sweep kernel for M > 96 (gfx1250): extended weight-run depth,
; configurable weight temporal hints (cached / TH_LOAD_NT / TH_LOAD_NT_RT),
; and optional barrier/wait-schedule tuning. Exact same 112 B ABI, gu_pack_tp4
; weight layout, grid (n_tasks * I_local / 96, block = 192), and output bytes
; as k_dsv41_moe_gu_w4a8_run.asm / k_dsv41_moe_gu_w4a8_big_tile.
;
; Build knobs:
;   GR_P    : tasks per workgroup (1 or 2, default 1)
;   GR_DW   : weight K-steps in flight (2..18 for GR_P=1, fits VGPR<=256 & LOADCNT<=63)
;   GR_WTH  : weight load TH hint (0=RT cached, 1=TH_LOAD_NT, 4=TH_LOAD_NT_RT)
;   GR_OPT  : 0=baseline schedule, 1=skip redundant half-0 barrier + early W issue + DS wait first
%include "dsv41_w4a8_isa.inc"
%include "dsv41_moe_abi.inc"
%ifndef GR_P
%define GR_P 1
%endif
%ifndef GR_DW
%define GR_DW 10
%endif
%ifndef GR_WTH
%define GR_WTH 0
%endif
%ifndef GR_OPT
%define GR_OPT 0
%endif
%define GR_DX 2
%if (GR_P != 1 && GR_P != 2) || GR_DW < 2 || GR_DW > 20 || (GR_DW & 1)
%error "GR_P 1 or 2, GR_DW even in 2..20 (keeps V_X even-aligned for b128/WMMA)"
%endif
%if (4 + 3 * GR_P + 3 * GR_DW) > 63
%error "LOADCNT overflow: 4 + 3*GR_P + 3*GR_DW must be <= 63"
%endif
%if GR_WTH != 0 && GR_WTH != 1 && GR_WTH != 4
%error "GR_WTH must be 0 (RT), 1 (TH_LOAD_NT), or 4 (TH_LOAD_NT_RT)"
%endif

; ---- LDS: GR_P x X half (20 x 16 x 128), GR_P x XS half (16 rows x 21 dwords), GR_P x 384 B row maxima
%define L_XS    (40960 * GR_P)
%define L_EPI   (L_XS + 1344 * GR_P)
%define GR_LDS  ((L_EPI + 384 * GR_P + 511) & ~511)

; ---- VGPR
;  v0 lane, v1 lane & 15, v2 lane >> 4, v3 v4 temp, v5 lane * 16, v6 (lane & 15) * 4
;  v7 row tokens (lanes 16..31: second task), v8 row weights, v9 min(lane, 19) * 4, v10..v14 LDS read addresses
;  v15 (lane >> 3) * 2048
%define V_ACC   16                              ; [task][gate 8, up 8]
%define V_W     (16 + 16 * GR_P)                ; [GR_DW][8]
%define V_WS    (V_W + 8 * GR_DW)               ; [GR_DW]
%define V_X     (V_WS + GR_DW)                  ; [GR_DX][task][16]
%define V_XS    (V_X + 16 * GR_DX * GR_P)       ; [GR_DX][task]
%define V_RD1   (V_XS + GR_DX * GR_P)           ; second task: 5 LDS read addresses, row weights
%if GR_P == 2
%define GR_VTOP (V_RD1 + 6)
%else
%define GR_VTOP V_RD1
%endif
%if GR_VTOP > 256
%error "VGPR overflow: GR_VTOP > 256"
%endif
%define GR_VGPRS ((GR_VTOP + 15) & ~15)
; fill scratch inside the X ring
%define F_D(i)  (V_X + 4 * (i))
%define F_L(i)  (V_X + 16 + (i))
%define F_G(i)  (V_X + 20 + (i))
%define F_SD(i) (V_X + 24 + (i))
%define F_SL(i) (V_X + 24 + 3 * GR_P + (i))
%define F_SG(i) (V_X + 24 + 6 * GR_P + (i))
; epilogue scratch (weight and X rings are dead)
%define E       V_W

; ---- SGPR: s2 wg, s3 wave, s8..s35 kernel arguments
;  s36 rows of task 0, s37 slot 0, s38 rows of task 1 (0: none), s39 slot 1, s40 / s41 X / XS byte offset of the half
;  s42 half, s43 all rows, s44 task, s45 expert, s46 blk, s47 tile, s48..s55 task headers, s56 scale permute
;  s57 blocks per task, s58 LDS free, s59 rows of the epilogue task, s60 its slot, s61 5 * rows, s62 item, s63 chunks waiting

%macro GR_READLANE 3
    dd (0xD7600000 | (%1))
    dd (0x02000000 | ((%3) << 9) | (256 + (%2)))
%endmacro
%macro GR_ADD64 3
    R4_S_ADD_CO_U32      (%1), (%1), %2
    R4_S_ADD_CO_CI_U32   ((%1) + 1), ((%1) + 1), %3
%endmacro
%macro GR_LOAD_W128 4 ; vdst(4), vaddr, saddr, offset
    dd (0xEE05C000 | ((%3) & 0x7F))
    dd (((GR_WTH) << 20) | ((%1) & 0xFF))
    dd ((((%4) & 0xFFFFFF) << 8) | ((%2) & 0xFF))
%endmacro
%macro GR_LOAD_W32 4 ; vdst, vaddr, saddr, offset
    dd (0xEE050000 | ((%3) & 0x7F))
    dd (((GR_WTH) << 20) | ((%1) & 0xFF))
    dd ((((%4) & 0xFFFFFF) << 8) | ((%2) & 0xFF))
%endmacro
%macro GR_BARRIER 0
    G1250_S_BARRIER_SIGNAL -1
    G1250_S_BARRIER_WAIT   -1
%endmacro

; weight step j of a half: 0..19 = W1, 20..39 = W3
%macro GR_LOAD_W 1
    %assign _sl ((%1) % GR_DW)
    %if (%1) < 20
        %assign _wb 12
    %else
        %assign _wb 16
    %endif
    %assign _wk ((%1) % 20)
    GR_LOAD_W128         (V_W + 8 * _sl),     5, _wb, (_wk * 1024)
    GR_LOAD_W128         (V_W + 8 * _sl + 4), 5, _wb, (_wk * 1024 + 512)
    GR_LOAD_W32          (V_WS + _sl),        6, (_wb + 2), (_wk * 64)
%endmacro
; X step j of a half for task q
%macro GR_LOAD_X 2
    %if (%2) == 0
        %assign _ra 10
    %else
        %assign _ra V_RD1
    %endif
    %assign _xk ((%1) % 20)
    %assign _xb (V_X + 16 * (((%1) % GR_DX) * GR_P + (%2)))
    R4_DS_LOAD_B128      (_xb + 0),  (_ra + 0), (_xk * 2048)
    R4_DS_LOAD_B128      (_xb + 4),  (_ra + 1), (_xk * 2048)
    R4_DS_LOAD_B128      (_xb + 8),  (_ra + 2), (_xk * 2048)
    R4_DS_LOAD_B128      (_xb + 12), (_ra + 3), (_xk * 2048)
    R4_DS_LOAD_B32       (V_XS + ((%1) % GR_DX) * GR_P + (%2)), (_ra + 4), (_xk * 4)
%endmacro
; body of step j for GR tasks %2 (1 or 2)
%macro GR_PRODUCT 2
    %assign _left 39 - (%1)
    %if _left > GR_DX - 1
        %assign _left GR_DX - 1
    %endif
    R4_S_WAIT_DSCNT      (5 * (%2) * _left)
    %assign _q 0
    %rep %2
        R4_V_PERM_B32    (V_XS + ((%1) % GR_DX) * GR_P + _q), R_VSRC(V_XS + ((%1) % GR_DX) * GR_P + _q), R_VSRC(V_XS + ((%1) % GR_DX) * GR_P + _q), 56
        %assign _q _q + 1
    %endrep
    %assign _q 0
    %rep %2
        %assign _ac (V_ACC + 16 * _q + 8 * ((%1) / 20))
        G1250_V_WMMA_SCALE_F32_16X16X128_FP8_FP4 _ac, (V_X + 16 * (((%1) % GR_DX) * GR_P + _q)), (V_W + 8 * ((%1) % GR_DW)), _ac, (V_XS + ((%1) % GR_DX) * GR_P + _q), (V_WS + ((%1) % GR_DW))
        %assign _q _q + 1
    %endrep
    G1250_WMMA_WAIT_VALU_MIXED                  ; sources may be loaded again
    %if (%1) + GR_DX < 40
        %assign _qq 0
        %rep %2
            GR_LOAD_X    ((%1) + GR_DX), _qq
            %assign _qq _qq + 1
        %endrep
    %endif
%endmacro

; X chunk s62 (row = s62 / 5, 512 B part = s62 % 5) into fill slot %1; s62 += 6
%macro GR_FILL 1
    R4_S_MOV_B32_LIT     68, 0xCCCCCCCD
    G1250_S_MUL_HI_U32   70, 62, 68
    R4_S_LSHR_B32        70, 70, R_IMM(2)       ; row over both tasks
    R4_S_MUL_I32         68, 70, R_IMM(5)
    R4_S_SUB_CO_U32      71, 62, 68             ; 512 B part
    R4_S_MOV_B32         69, R_IMM(0)           ; LDS base of the task
%if GR_P == 2
    R4_S_MOV_B32         72, 70                 ; lane of v7
    R4_S_CMP_LT_U32      70, 36
    R4_S_CBRANCH_SCC1    %%first
    R4_S_SUB_CO_U32      70, 70, 36
    R4_S_ADD_CO_U32      72, 70, R_IMM(16)
    R4_S_MOV_B32_LIT     69, 40960
%%first:
    GR_READLANE          73, 7, 72
%else
    GR_READLANE          73, 7, 70
%endif
    R4_S_MUL_I32         73, 73, 27             ; token * 5120
    R4_S_LSHL_B32        68, 71, R_IMM(9)
    R4_S_ADD_CO_U32      73, 73, 68
    R4_S_ADD_CO_U32      73, 73, 40
    R4_V_ADD_NC_U32_E32  F_G(%1), 73, 5
    R4_GLOBAL_LOAD_B128  F_D(%1), F_G(%1), 8, 0
    R4_S_LSHR_B32        72, 70, R_IMM(1)       ; bank swizzle (row >> 1) ^ ((row & 1) << 2)
    R4_S_AND_B32         68, 70, R_IMM(1)
    R4_S_LSHL_B32        68, 68, R_IMM(2)
    R4_S_XOR_B32         72, 72, 68
    R4_S_LSHL_B32        73, 71, R_IMM(13)
    R4_S_LSHL_B32        68, 70, R_IMM(7)
    R4_S_ADD_CO_U32      73, 73, 68
    R4_S_ADD_CO_U32      73, 73, 69
    R4_V_AND_B32_E32     F_L(%1), R_IMM(7), 0
    R4_V_XOR_B32_E32     F_L(%1), 72, F_L(%1)
    R4_V_LSHLREV_B32_E32 F_L(%1), R_IMM(4), F_L(%1)
    R4_V_ADD_NC_U32_E32  F_L(%1), R_VSRC(F_L(%1)), 15
    R4_V_ADD_NC_U32_E32  F_L(%1), 73, F_L(%1)
    R4_S_ADD_CO_U32      62, 62, R_IMM(6)
%endmacro
; scales of row (wave + 6 * %1): lanes 19..31 all carry step 19
%macro GR_FILL_XS 1
    R4_S_ADD_CO_U32      70, 3, R_IMM(6 * (%1))
    R4_S_CMP_LT_U32      70, 43
    R4_S_CBRANCH_SCC0    %%skip
    R4_S_MOV_B32_LIT     69, L_XS
%if GR_P == 2
    R4_S_MOV_B32         72, 70
    R4_S_CMP_LT_U32      70, 36
    R4_S_CBRANCH_SCC1    %%first
    R4_S_SUB_CO_U32      70, 70, 36
    R4_S_ADD_CO_U32      72, 70, R_IMM(16)
    R4_S_MOV_B32_LIT     69, (L_XS + 1344)
%%first:
    GR_READLANE          73, 7, 72
%else
    GR_READLANE          73, 7, 70
%endif
    R4_S_MOV_B32_LIT     68, 160
    R4_S_MUL_I32         73, 73, 68
    R4_S_ADD_CO_U32      73, 73, 41
    R4_V_ADD_NC_U32_E32  F_SG(%1), 73, 9
    R4_GLOBAL_LOAD_B32   F_SD(%1), F_SG(%1), 10, 0
    R4_S_MOV_B32_LIT     68, 84
    R4_S_MUL_I32         73, 70, 68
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
; the previous half must be read by all waves before LDS is written: once on half 1 (or both halves if GR_OPT=0)
%macro GR_LDS_FREE 0
    R4_S_CMP_EQ_U32      58, R_IMM(0)
    R4_S_CBRANCH_SCC0    %%free
    GR_BARRIER
    R4_S_MOV_B32         58, R_IMM(1)
%%free:
%endmacro
; LDS read addresses of a task: first VGPR (5), rows SGPR, X base, XS base. Rows past the end read row 0.
%macro GR_READ_ADDR 4
    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_V_CMP_GT_U32_E32  %2, 1
    R4_V_CNDMASK_B32_E32 3, R_VSRC(3), 1        ; row
    R4_S_MOV_B32_LIT     68, 84
    R4_V_MUL_LO_U32      ((%1) + 4), R_VSRC(3), 68
    R4_S_MOV_B32_LIT     68, %4
    R4_V_ADD_NC_U32_E32  ((%1) + 4), 68, ((%1) + 4)
    R4_V_LSHRREV_B32_E32 4, R_IMM(1), 3
    R4_V_AND_B32_E32     ((%1) + 0), R_IMM(1), 3
    R4_V_LSHLREV_B32_E32 ((%1) + 0), R_IMM(2), ((%1) + 0)
    R4_V_XOR_B32_E32     4, R_VSRC(4), ((%1) + 0)
    R4_V_XOR_B32_E32     4, R_VSRC(2), 4        ; swizzle ^ half
    R4_V_LSHLREV_B32_E32 3, R_IMM(7), 3
    R4_S_MOV_B32_LIT     68, %3
    R4_V_ADD_NC_U32_E32  3, 68, 3               ; row * 128 + base
    %assign _c 0
    %rep 4                                      ; chunk order 0, 4, 2, 6 (+0, +64, +32, +96)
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
    R4_S_CMP_EQ_U32      26, R_NEG(1)           ; router overflow
    R4_S_CBRANCH_SCC1    .exit

    ; workgroup -> task, 96-column block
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
%if GR_P == 2
    R4_S_MOV_B32         4, 20                  ; task list
    R4_S_MOV_B32         5, 21
%endif
    GR_ADD64             20, 70, 71             ; this task
    R4_S_LOAD_B128       48, 20, DSV41_TASK_EXPERT_ID
%if GR_P == 2
    R4_S_ADD_CO_U32      72, 44, R_IMM(1)
    R4_S_CMP_LT_U32      72, 26
    G1250_S_CSELECT_B32  73, R_IMM(1), R_IMM(0) ; a next task exists
    R4_S_CMP_EQ_U32      73, R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_next
    R4_S_LOAD_B128       52, 20, DSV41_TASK_SIZE
.no_next:
    ; position in the expert run: compare the tasks before this one, four per round trip
    R4_S_MOV_B32         74, R_IMM(0)           ; equal tasks so far
.look_back:
    %assign _i 0
    %rep 4
        R4_S_ADD_CO_U32      75, 74, R_IMM(_i + 1)
        R4_S_CMP_LT_U32      44, 75             ; before the list: read task 0, ignored below
        G1250_S_CSELECT_B32  75, 44, 75
        R4_S_SUB_CO_U32      75, 44, 75
        R4_S_MUL_I32         76, 75, 68
        G1250_S_MUL_HI_U32   77, 75, 68
        R4_S_ADD_CO_U32      (84 + 2 * _i), 4, 76
        R4_S_ADD_CO_CI_U32   (85 + 2 * _i), 5, 77
        R4_S_LOAD_B32        (92 + _i), (84 + 2 * _i), DSV41_TASK_EXPERT_ID
        %assign _i _i + 1
    %endrep
    R4_S_WAIT_KMCNT      0
    %assign _i 0
    %rep 4
        R4_S_CMP_LT_U32      74, 44             ; a task at this distance exists
        R4_S_CBRANCH_SCC0    .look_done
        R4_S_CMP_EQ_U32      (92 + _i), 48
        R4_S_CBRANCH_SCC0    .look_done
        R4_S_ADD_CO_U32      74, 74, R_IMM(1)
        %assign _i _i + 1
    %endrep
    R4_S_BRANCH          .look_back
.look_done:
    R4_S_AND_B32         74, 74, R_IMM(1)
    R4_S_CMP_EQ_U32      74, R_IMM(0)
    R4_S_CBRANCH_SCC0    .exit                  ; the task before takes this one along
    R4_S_MOV_B32         38, R_IMM(0)
    R4_S_MOV_B32         39, R_IMM(0)
    R4_S_CMP_EQ_U32      73, R_IMM(0)
    R4_S_CBRANCH_SCC1    .alone
    R4_S_CMP_EQ_U32      52, 48
    R4_S_CBRANCH_SCC0    .alone
    R4_S_MOV_B32         38, 53
    R4_S_MOV_B32         39, 54
.alone:
%else
    R4_S_WAIT_KMCNT      0
    R4_S_MOV_B32         38, R_IMM(0)
%endif
    R4_S_MOV_B32         45, 48
    R4_S_MOV_B32         36, 49
    R4_S_MOV_B32         37, 50
    R4_S_ADD_CO_U32      43, 36, 38
    R4_S_CMP_EQ_U32      43, R_IMM(0)
    R4_S_CBRANCH_SCC1    .exit

    ; row tokens and weights
    R4_V_LSHLREV_B32_E32 6, R_IMM(2), 1
%if GR_P == 2
    R4_S_MOV_B32_LIT     68, DSV41_TASK_SIZE
    R4_S_CMP_EQ_U32      38, R_IMM(0)
    G1250_S_CSELECT_B32  68, R_IMM(0), 68
    R4_V_MUL_LO_U32      3, R_VSRC(2), 68
    R4_V_ADD_NC_U32_E32  3, R_VSRC(3), 6
    R4_V_ADD_NC_U32_E32  4, 68, 6
    R4_GLOBAL_LOAD_B32   7, 3, 20, DSV41_TASK_TOK_INDICES
    R4_GLOBAL_LOAD_B32   (V_RD1 + 5), 4, 20, DSV41_TASK_TOK_WEIGHTS
%else
    R4_GLOBAL_LOAD_B32   7, 6, 20, DSV41_TASK_TOK_INDICES
%endif
    R4_GLOBAL_LOAD_B32   8, 6, 20, DSV41_TASK_TOK_WEIGHTS

    ; weights of (expert, tile)
    R4_S_MOV_B32_LIT     68, 40960
    R4_S_MUL_I32         68, 47, 68
    R4_S_MUL_I32         70, 45, 31
    G1250_S_MUL_HI_U32   71, 45, 31
    GR_ADD64             70, 68, R_IMM(0)
    GR_ADD64             12, 70, 71
    GR_ADD64             16, 70, 71
    R4_S_MOV_B32_LIT     68, 2560
    R4_S_MUL_I32         68, 47, 68
    R4_S_MUL_I32         70, 45, 32
    G1250_S_MUL_HI_U32   71, 45, 32
    GR_ADD64             70, 68, R_IMM(0)
    GR_ADD64             14, 70, 71
    GR_ADD64             18, 70, 71
    R4_S_MOV_B32_LIT     56, DSV41_WMMA_SCALE_PERM

    R4_V_LSHLREV_B32_E32 5, R_IMM(4), 0
    R4_V_LSHRREV_B32_E32 15, R_IMM(3), 0
    R4_V_LSHLREV_B32_E32 15, R_IMM(11), 15
    R4_V_MOV_B32_E32     9, R_IMM(19)
    R4_V_CMP_GT_U32_E32  R_IMM(20), 0
    R4_V_CNDMASK_B32_E32 9, R_VSRC(9), 0
    R4_V_LSHLREV_B32_E32 9, R_IMM(2), 9
    %assign _r 0
    %rep 16 * GR_P
        R4_V_MOV_B32_E32 (V_ACC + _r), R_IMM(0)
        %assign _r _r + 1
    %endrep
    R4_S_WAIT_LOADCNT    0                      ; v7, v8 (v3, v4 are free after this)
    GR_READ_ADDR         10, 36, 0, L_XS
%if GR_P == 2
    GR_READ_ADDR         V_RD1, 38, 40960, (L_XS + 1344)
%endif
    R4_S_MUL_I32         61, 43, R_IMM(5)
    R4_S_MOV_B32         42, R_IMM(0)
    R4_S_MOV_B32         40, R_IMM(0)
    R4_S_MOV_B32         41, R_IMM(0)
%if GR_OPT
    R4_S_MOV_B32         58, R_IMM(1)           ; half 0: LDS untouched, no pre-fill barrier needed
%endif

; ======================================================================== one half: 20 K-steps
.half:
%if !GR_OPT
    R4_S_MOV_B32         58, R_IMM(0)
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
    %rep 3 * GR_P
        GR_FILL_XS           _i
        %assign _i _i + 1
    %endrep
    %assign _j 0
    %rep GR_DW
        GR_LOAD_W            _j
        %assign _j _j + 1
    %endrep
    GR_LDS_FREE
    R4_S_WAIT_LOADCNT    (3 * GR_DW)            ; X and XS are here, the weights stay in flight
    %assign _i 0
    %rep 4
        R4_S_CMP_LT_U32      R_IMM(_i), 63
        R4_S_CBRANCH_SCC0    .fill_xs
        R4_DS_STORE_B128     F_L(_i), F_D(_i), 0
        %assign _i _i + 1
    %endrep
.fill_xs:
    %assign _i 0
    %rep 3 * GR_P
        GR_STORE_XS          _i
        %assign _i _i + 1
    %endrep
    R4_S_WAIT_DSCNT      0
    GR_BARRIER

%if GR_P == 2
    ; SCC = second task present. Nothing below writes SCC until the end of the half.
    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC1    .x_one
    GR_LOAD_X            0, 0
    GR_LOAD_X            0, 1
    GR_LOAD_X            1, 0
    GR_LOAD_X            1, 1
    R4_S_BRANCH          .x_done
.x_one:
    GR_LOAD_X            0, 0
    GR_LOAD_X            1, 0
.x_done:
%else
    GR_LOAD_X            0, 0
    GR_LOAD_X            1, 0
%endif
    %assign _j 0
    %rep 40
        %assign _fl 39 - _j
        %if _fl > GR_DW - 1
            %assign _fl GR_DW - 1
        %endif
%if GR_OPT && GR_P == 1
        %assign _left 39 - _j
        %if _left > GR_DX - 1
            %assign _left GR_DX - 1
        %endif
        R4_S_WAIT_DSCNT      (5 * _left)
        R4_V_PERM_B32        (V_XS + (_j % GR_DX)), R_VSRC(V_XS + (_j % GR_DX)), R_VSRC(V_XS + (_j % GR_DX)), 56
        R4_S_WAIT_LOADCNT    (3 * _fl)
        R4_V_PERM_B32        (V_WS + (_j % GR_DW)), R_VSRC(V_WS + (_j % GR_DW)), R_VSRC(V_WS + (_j % GR_DW)), 56
        %assign _ac (V_ACC + 8 * (_j / 20))
        G1250_V_WMMA_SCALE_F32_16X16X128_FP8_FP4 _ac, (V_X + 16 * (_j % GR_DX)), (V_W + 8 * (_j % GR_DW)), _ac, (V_XS + (_j % GR_DX)), (V_WS + (_j % GR_DW))
        G1250_WMMA_WAIT_VALU_MIXED
        %if _j + GR_DW < 40
            %assign _jn _j + GR_DW
            GR_LOAD_W        _jn
        %endif
        %if _j + GR_DX < 40
            %assign _jn _j + GR_DX
            GR_LOAD_X        _jn, 0
        %endif
%else
        R4_S_WAIT_LOADCNT    (3 * _fl)
        R4_V_PERM_B32        (V_WS + (_j % GR_DW)), R_VSRC(V_WS + (_j % GR_DW)), R_VSRC(V_WS + (_j % GR_DW)), 56
%if GR_P == 2
        R4_S_CBRANCH_SCC1    .one_%[_j]
        GR_PRODUCT           _j, 2
        R4_S_BRANCH          .next_%[_j]
.one_%[_j]:
        GR_PRODUCT           _j, 1
.next_%[_j]:
%else
        GR_PRODUCT           _j, 1
%endif
        %if _j + GR_DW < 40
            %assign _jn _j + GR_DW
            GR_LOAD_W        _jn
        %endif
%endif
        %assign _j _j + 1
    %endrep

    R4_S_CMP_EQ_U32      42, R_IMM(0)
    R4_S_CBRANCH_SCC0    .epilogue
    R4_S_MOV_B32         42, R_IMM(1)
    R4_S_MOV_B32_LIT     40, 2560
    R4_S_MOV_B32_LIT     41, 80
    R4_S_MOV_B32_LIT     68, 20480
    GR_ADD64             12, 68, R_IMM(0)       ; no load is in flight here
    GR_ADD64             16, 68, R_IMM(0)
    R4_S_MOV_B32_LIT     68, 1280
    GR_ADD64             14, 68, R_IMM(0)
    GR_ADD64             18, 68, R_IMM(0)
%if GR_OPT
    R4_S_MOV_B32         58, R_IMM(0)           ; half 1: sync before overwriting half-0 LDS
%endif
    R4_S_BRANCH          .half

; ======================================================================== SwiGLU, BF16, MXFP8, stores
.epilogue:
    R4_S_MOV_B32         59, 36
    R4_S_MOV_B32         60, 37
    R4_S_MOV_B32         43, R_IMM(0)           ; LDS offset of the task's maxima
    ; per-lane constants of the epilogue
%define E_A   (E + 0)                           ; 8: row maxima
%define E_B   (E + 8)                           ; 8: partner maxima, then packed bytes
%define E_C   (E + 16)                          ; 8: scale codes
%define E_DA  (E + 24)                          ; 8: data addresses
%define E_SA  (E + 32)                          ; 8: scale addresses
%define E_T   (E + 40)                          ; temps
%define E_K   (E + 50)                          ; bpermute lanes 1..3, pad zero, pad scales, pad column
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
    R4_S_LSHR_B32        46, 47, R_IMM(1)       ; 32-column group
    R4_S_AND_B32         47, 47, R_IMM(1)       ; its half
    ; the last tile of a 576-column expert also writes the K = 640 pad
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
    ; maxima over 32 columns: exchange with the partner wave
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

    ; output base of (slot, tile): s76:77 data, s78:79 scales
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
    R4_V_LSHLREV_B32_E32 (E_T + 8), R_IMM(3), 2 ; first row of this half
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

    ; Rows of a register: i (lanes 0..15) and 8 + i (lanes 16..31). EXEC changes at most once per store group:
    ; both rows while i < s81 = max(rows - 8, 0), then the low row while i < s80 = min(rows, 8).
    R4_S_CMP_LT_U32      59, R_IMM(8)
    G1250_S_CSELECT_B32  80, 59, R_IMM(8)
    R4_S_SUB_CO_U32      81, 59, R_IMM(8)
    R4_S_CMP_LT_U32      59, R_IMM(8)
    G1250_S_CSELECT_B32  81, R_IMM(0), 81
%macro GR_ROWS 7 ; lanes, store macro, address, data (first VGPR), data step, base, offset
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
        R4_V_ADD_NC_U32_E32  (E_DA + _i), R_VSRC(E_DA + _i), (E_K + 5) ; row + 4 * column
        %assign _i _i + 1
    %endrep
    GR_ROWS              0xFFFFFFFF, R4_GLOBAL_STORE_B32, E_DA, (E_K + 3), 0, 76, 16
.pad_done:
    R4_S_MOV_B32         S_EXEC_LO, R_NEG(1)
%if GR_P == 2
    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC1    .exit
    R4_S_MOV_B32         59, 38
    R4_S_MOV_B32         60, 39
    R4_S_MOV_B32         38, R_IMM(0)
    R4_S_MOV_B32_LIT     43, 384
    %assign _r 0
    %rep 16
        R4_V_MOV_B32_E32 (V_ACC + _r), R_VSRC(V_ACC + 16 + _r)
        %assign _r _r + 1
    %endrep
    R4_V_MOV_B32_E32     8, R_VSRC(V_RD1 + 5)
    R4_S_BRANCH          .task_out
%endif
.exit:
    R4_S_WAIT_STORECNT   0
    G1250_S_SENDMSG_DEALLOC_VGPRS
    R4_S_ENDPGM
_gr_end:
