; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; MoE gate/up experts for 17..96 tokens (gfx1250), argument block Dsv41MoeGuSharedArgs (160 B), H = 5120, I_local = 576.
;
; Workgroup = 8 Wave32: wave w owns the K quarter q = w & 3 (10 steps of 128) and the column half h = w >> 2.
;   routed task : 96 columns per workgroup (6 workgroups per task), 48 per wave = 3 tiles of 16 for gate and up
;   shared chunk: 32 columns per workgroup (18 per 16 tokens), 16 per wave; shared chunks come first in the grid
; grid = 18 * ceil(sh_M / 16) + 6 * max_tasks. One X load serves 6 products (3 tiles x gate, up).
; Every WMMA has the operands and the order of the 32-column kernel, and the quarters are added as q0 + q1 + q2 + q3,
; so the output bytes are the same.
; Weight ring: GM_D = 2 steps of 3 tiles are in flight per wave (224 VGPRs, 2 workgroups per compute unit). LDS 49152 B: [q 4][gate, up][block 3][col 32][row 16] f32, row groups swizzled.
%include "dsv41_w4a8_isa.inc"
%include "dsv41_moe_abi.inc"
%define GM_D 2
%define GM_SD  (GM_D + 1)           ; shared path: K-steps in flight
%define GM_LDS 49152
%define GM_VGPRS 224

; VGPRs: 0 lane, 1 row (lane & 15), 2 half (lane >> 4), 3 X offset, 4 X scale offset, 5 W offset, 6 W scale offset,
;        7 token index, 8 route weight of row `lane & 15`, 9 scratch
%define V_ACC 10                    ; [3 tiles][gate, up][8]
%define V_X   58                    ; [GM_D + 1][16]
%define V_W   (V_X + 16 * (GM_D + 1)) ; [3 * GM_D][gate 8, up 8]
%define V_XS  (V_W + 48 * GM_D)
%define V_WS  (V_XS + GM_D + 1)     ; [3 * GM_D][gate, up]
%if V_WS + 6 * GM_D > GM_VGPRS
%error "VGPR budget"
%endif
%define V_SH  26                    ; shared ring [GM_SD][X 16, W1 16, W3 16], then scales [GM_SD][3]
%define V_SHS (V_SH + 48 * GM_SD)
%if V_SHS + 3 * GM_SD > GM_VGPRS
%error "VGPR budget, shared"
%endif

%macro GM_V_READLANE 3              ; sdst, vsrc, ssrc lane
    dd (0xD7600000 | (%1))
    dd (0x02000000 | ((%3) << 9) | (256 + (%2)))
%endmacro
; Weight loads carry no non-temporal hint: with it this kernel was 5 to 10 us slower.
%macro GM_LOAD_W 4                  ; vdst[4], vaddr, saddr, offset
    R4_GLOBAL_LOAD_B128  %1, %2, %3, %4
%endmacro

; Load bookkeeping at assembly time: _iss loads issued so far, _qx_K / _qw_K_T = count right after an item
%assign _iss 0
%macro GM_WAIT 1                    ; wait until the item that ended at count %1 has arrived
    R4_S_WAIT_LOADCNT    (_iss - (%1))
%endmacro
%macro GM_LOAD_X 1                  ; k
    %assign _b (V_X + 16 * ((%1) % (GM_D + 1)))
    R4_GLOBAL_LOAD_B128  (_b + 0),  3, 8, ((%1) * 128 + 0)
    R4_GLOBAL_LOAD_B128  (_b + 4),  3, 8, ((%1) * 128 + 64)
    R4_GLOBAL_LOAD_B128  (_b + 8),  3, 8, ((%1) * 128 + 32)
    R4_GLOBAL_LOAD_B128  (_b + 12), 3, 8, ((%1) * 128 + 96)
    R4_GLOBAL_LOAD_B32   (V_XS + ((%1) % (GM_D + 1))), 4, 10, ((%1) * 4)
    %assign _iss _iss + 5
    %assign _n (%1)
    %assign _qx_%[_n] _iss
%endmacro
%macro GM_LOAD_T 2                  ; k, tile
    %assign _t (3 * ((%1) % GM_D) + (%2))
    %assign _b (V_W + 16 * _t)
    %assign _o ((%2) * 40960 + (%1) * 1024)
    %assign _p ((%2) * 2560 + (%1) * 64)
    GM_LOAD_W            (_b + 0),  5, 12, (_o)
    GM_LOAD_W            (_b + 4),  5, 12, (_o + 512)
    R4_GLOBAL_LOAD_B32   (V_WS + 2 * _t), 6, 14, (_p)
    GM_LOAD_W            (_b + 8),  5, 16, (_o)
    GM_LOAD_W            (_b + 12), 5, 16, (_o + 512)
    R4_GLOBAL_LOAD_B32   (V_WS + 2 * _t + 1), 6, 18, (_p)
    %assign _iss _iss + 6
    %assign _n (%1)
    %assign _m (%2)
    %assign _qw_%[_n]_%[_m] _iss
%endmacro
%macro GM_STEP 1                    ; k: 3 tiles, then refill each bank with step k + GM_D
    %assign _k (%1)
    %assign _x (V_X + 16 * (_k % (GM_D + 1)))
    %assign _xs (V_XS + (_k % (GM_D + 1)))
    %assign _j 0
    %rep 3
    %assign _q _qw_%[_k]_%[_j]
    %if _qx_%[_k] > _q
        %assign _q _qx_%[_k]
    %endif
    GM_WAIT              _q
    %if _j == 0
    R4_V_PERM_B32        _xs, R_VSRC(_xs), R_VSRC(_xs), 64
    %endif
    %assign _u (3 * (_k % GM_D) + _j)
    %assign _w (V_W + 16 * _u)
    %assign _ws (V_WS + 2 * _u)
    %assign _a (V_ACC + 16 * _j)
    R4_V_PERM_B32        (_ws + 0), R_VSRC(_ws + 0), R_VSRC(_ws + 0), 64
    R4_V_PERM_B32        (_ws + 1), R_VSRC(_ws + 1), R_VSRC(_ws + 1), 64
    G1250_V_WMMA_SCALE_F32_16X16X128_FP8_FP4 (_a + 0), _x, (_w + 0), (_a + 0), _xs, (_ws + 0)
    G1250_V_WMMA_SCALE_F32_16X16X128_FP8_FP4 (_a + 8), _x, (_w + 8), (_a + 8), _xs, (_ws + 1)
    %if _k + GM_D <= 9
    G1250_WMMA_WAIT_VALU_MIXED      ; 4 VALUs before a load may overwrite a WMMA source
    %if _j == 0
    GM_LOAD_X            (_k + GM_D)
    %endif
    GM_LOAD_T            (_k + GM_D), _j
    %endif
    %assign _j _j + 1
    %endrep
%endmacro

%macro GM_LOAD_SH4 3                ; vdst[16], saddr, k (row-major FP8)
    GM_LOAD_W            ((%1) + 0),  5, (%2), ((%3) * 128 + 0)
    GM_LOAD_W            ((%1) + 4),  5, (%2), ((%3) * 128 + 64)
    GM_LOAD_W            ((%1) + 8),  5, (%2), ((%3) * 128 + 32)
    GM_LOAD_W            ((%1) + 12), 5, (%2), ((%3) * 128 + 96)
%endmacro
%macro GM_LOAD_SHK 1                ; k: X, W1, W3
    %assign _k (%1)
    %assign _b (V_SH + 48 * (_k % GM_SD))
    R4_GLOBAL_LOAD_B128  (_b + 0),  3, 8, (_k * 128 + 0)
    R4_GLOBAL_LOAD_B128  (_b + 4),  3, 8, (_k * 128 + 64)
    R4_GLOBAL_LOAD_B128  (_b + 8),  3, 8, (_k * 128 + 32)
    R4_GLOBAL_LOAD_B128  (_b + 12), 3, 8, (_k * 128 + 96)
    R4_GLOBAL_LOAD_B32   (V_SHS + 3 * (_k % GM_SD)), 4, 10, (_k * 4)
    GM_LOAD_SH4          (_b + 16), 12, _k
    %assign _iss _iss + 9
    %assign _qx_%[_k] _iss
    GM_LOAD_SH4          (_b + 32), 16, _k
    %assign _iss _iss + 4
    %assign _qw_%[_k]_0 _iss
%endmacro
%macro GM_STEP_SH 1
    %assign _k (%1)
    %assign _b (V_SH + 48 * (_k % GM_SD))
    %assign _s (V_SHS + 3 * (_k % GM_SD))
    GM_WAIT              _qx_%[_k]
    R4_V_MOV_B32_E32     (_s + 1), (40 + _k)
    R4_V_MOV_B32_E32     (_s + 2), (52 + _k)
    R4_V_PERM_B32        (_s + 0), R_VSRC(_s + 0), R_VSRC(_s + 0), 64
    R4_V_PERM_B32        (_s + 1), R_VSRC(_s + 1), R_VSRC(_s + 1), 64
    R4_V_PERM_B32        (_s + 2), R_VSRC(_s + 2), R_VSRC(_s + 2), 64
    G1250_WMMA_F8F8_16x16x128 (V_ACC + 0), _b, (_b + 16), (V_ACC + 0), (_s + 0), (_s + 1)
    GM_WAIT              _qw_%[_k]_0
    G1250_WMMA_F8F8_16x16x128 (V_ACC + 8), _b, (_b + 32), (V_ACC + 8), (_s + 0), (_s + 2)
    %if _k + GM_SD <= 9
    G1250_WMMA_WAIT_VALU_MIXED
    %assign _nk (_k + GM_SD)
    GM_LOAD_SHK          _nk
    %endif
%endmacro
%macro GM_ADD64 3                   ; pointer pair += {%3:%2}
    R4_S_ADD_CO_U32      (%1), (%1), %2
    R4_S_ADD_CO_CI_U32   ((%1) + 1), ((%1) + 1), %3
%endmacro
%macro GM_ZERO_ACC 1                ; count
    %assign _r V_ACC
    %rep (%1)
    R4_V_MOV_B32_E32     _r, R_IMM(0)
    %assign _r _r + 1
    %endrep
%endmacro

DSV41_GFX1250_KDESC DSV41_GU_SH_KERNARG_SIZE, GM_LDS, GM_VGPRS, _gm_start, _gm_end
_gm_start:
    G1250_ENTRY_PREFETCH_SE 80
    R4_S_MOV_B32         2, S_TTMP9
    R4_S_LOAD_B256       8,  0, 0x00                ; x, xs, w1, w1s
    R4_S_LOAD_B256       16, 0, 0x20                ; w3, w3s, tasks, out
    R4_S_LOAD_B256       24, 0, 0x40                ; out_s, n_tasks(26), H(27), I(28), mid_k(29), mid_s(30), exp_w(31)
    R4_S_LOAD_B128       32, 0, 0x60                ; exp_s(32), flags(33), n_tasks_ptr
    R4_S_LOAD_B256       84, 0, DSV41_GU_SH_W1_PTR  ; shared w1, w1s, w3, w3s
    R4_S_LOAD_B32        92, 0, DSV41_GU_SH_M
    G1250_S_WAIT_XCNT    0
    R4_S_WAIT_KMCNT      0
    R4_V_READFIRSTLANE_B32 3, 0
    R4_S_LSHR_B32        3, 3, R_IMM(5)             ; s3 = wave 0..7
    R4_S_AND_B32         4, 3, R_IMM(3)             ; s4 = K quarter
    R4_S_LSHR_B32        5, 3, R_IMM(2)             ; s5 = column half
    R4_V_AND_B32_E32     0, R_IMM(31), 0
    R4_V_AND_B32_E32     1, R_IMM(15), 0
    R4_V_LSHRREV_B32_E32 2, R_IMM(4), 0
    ; This build knows one shape. Anything else writes nothing (the planner check refuses it first).
    R4_S_MOV_B32_LIT     68, 5120
    R4_S_CMP_EQ_U32      27, 68
    R4_S_CBRANCH_SCC0    .exit
    R4_S_MOV_B32_LIT     68, 576
    R4_S_CMP_EQ_U32      28, 68
    R4_S_CBRANCH_SCC0    .exit
    R4_S_MOV_B32_LIT     64, DSV41_WMMA_SCALE_PERM
    G1250_S_CMP_EQ_U64_ZERO 34
    R4_S_CBRANCH_SCC1    .count_known
    G1250_S_LOAD_B32_DEV 26, 34, 0x0                ; the router's count, waited for with the task header
.count_known:
    R4_S_ADD_CO_U32      75, 92, R_IMM(15)
    R4_S_LSHR_B32        75, 75, R_IMM(4)           ; shared chunks
    R4_S_MUL_I32         76, 75, R_IMM(18)
    R4_S_CMP_LT_U32      2, 76
    R4_S_CBRANCH_SCC1    .shared

    ; ---- routed task ----
    R4_S_SUB_CO_U32      68, 2, 76
    R4_S_MOV_B32_LIT     69, 0xAAAAAAAB
    G1250_S_MUL_HI_U32   34, 68, 69
    R4_S_LSHR_B32        34, 34, R_IMM(2)           ; s34 = task
    R4_S_MUL_I32         69, 34, R_IMM(6)
    R4_S_SUB_CO_U32      35, 68, 69                 ; s35 = 96-column block 0..5
    R4_S_MOV_B32_LIT     68, DSV41_TASK_SIZE
    R4_S_MUL_I32         69, 34, 68
    GM_ADD64             20, 69, R_IMM(0)
    ; The grid never exceeds the task buffer, so the header can load before the count is known.
    R4_S_LOAD_B128       68, 20, DSV41_TASK_EXPERT_ID
    R4_V_LSHLREV_B32_E32 9, R_IMM(2), 1
    R4_GLOBAL_LOAD_B32   7, 9, 20, DSV41_TASK_TOK_INDICES
    R4_GLOBAL_LOAD_B32   8, 9, 20, DSV41_TASK_TOK_WEIGHTS
    %assign _iss 2
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_EQ_U32      26, R_NEG(1)               ; router overflow: write nothing
    R4_S_CBRANCH_SCC1    .exit_loads
    R4_S_CMP_LT_U32      34, 26                     ; also covers a count of 0
    R4_S_CBRANCH_SCC0    .exit_loads
    R4_S_MOV_B32         38, 69                     ; tokens of the task
    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC1    .exit_loads
    R4_S_MOV_B32         37, 68                     ; expert
    R4_S_MOV_B32         39, 70                     ; output slot

    ; W1 / W3 base: expert, first row of the wave (96 block + 48 half), K quarter (10 tiles of 1024 B)
    R4_S_MUL_I32         68, 35, R_IMM(2)
    R4_S_ADD_CO_U32      68, 68, 5
    R4_S_MUL_I32         68, 68, R_IMM(48)          ; s68 = first row
    R4_S_MOV_B32_LIT     69, 2560
    R4_S_MUL_I32         69, 68, 69
    R4_S_MOV_B32_LIT     70, 10240
    R4_S_MUL_I32         70, 4, 70
    R4_S_ADD_CO_U32      69, 69, 70                 ; rows and quarter, < 2^21
    R4_S_MUL_I32         71, 37, 31
    G1250_S_MUL_HI_U32   72, 37, 31
    R4_S_ADD_CO_U32      71, 71, 69
    R4_S_ADD_CO_CI_U32   72, 72, R_IMM(0)
    GM_ADD64             12, 71, 72
    GM_ADD64             16, 71, 72
    R4_S_MOV_B32_LIT     69, 160
    R4_S_MUL_I32         69, 68, 69
    R4_S_MOV_B32_LIT     70, 640
    R4_S_MUL_I32         70, 4, 70
    R4_S_ADD_CO_U32      69, 69, 70
    R4_S_MUL_I32         71, 37, 32
    G1250_S_MUL_HI_U32   72, 37, 32
    R4_S_ADD_CO_U32      71, 71, 69
    R4_S_ADD_CO_CI_U32   72, 72, R_IMM(0)
    GM_ADD64             14, 71, 72
    GM_ADD64             18, 71, 72
    R4_S_MOV_B32_LIT     69, 1280
    R4_S_MUL_I32         69, 4, 69
    GM_ADD64             8, 69, R_IMM(0)            ; X, K quarter
    R4_S_MUL_I32         69, 4, R_IMM(40)
    GM_ADD64             10, 69, R_IMM(0)
    R4_V_LSHLREV_B32_E32 5, R_IMM(4), 0             ; 16 x K128 tile: 16 B per lane
    R4_V_LSHLREV_B32_E32 6, R_IMM(2), 1             ; one scale dword per row
    GM_LOAD_T            0, 0
    GM_LOAD_T            0, 1
    GM_LOAD_T            0, 2
    GM_WAIT              2                          ; token rows
    R4_S_MOV_B32_LIT     69, 160
    R4_V_LSHLREV_B32_E32 9, R_IMM(4), 2
    R4_V_MUL_LO_U32      3, R_VSRC(7), 27
    R4_V_ADD_NC_U32_E32  3, R_VSRC(3), 9
    R4_V_MUL_LO_U32      4, R_VSRC(7), 69
    GM_LOAD_X            0
    GM_LOAD_X            1
    GM_LOAD_T            1, 0
    GM_LOAD_T            1, 1
    GM_LOAD_T            1, 2
    GM_ZERO_ACC          48
    %assign _kk 0
    %rep 10
    GM_STEP              _kk
    %assign _kk _kk + 1
    %endrep
    R4_S_MUL_I32         40, 35, R_IMM(3)           ; s40 = first 32-column group
    R4_S_MUL_I32         41, 38, R_IMM(3)           ; s41 = epilogue units (row, group)
    R4_S_MOV_B32         42, R_IMM(3)               ; s42 = groups per row
    R4_S_MOV_B32_LIT     68, 3072
    R4_S_MUL_I32         68, 5, 68                  ; LDS: first tile of the wave
    %assign _tiles 3
    G1250_WMMA_WAIT_VALU_MIXED
    ; LDS address of (row group 2 * half, column lane & 15): 64 B per column, 16 B per row group, swizzled
%macro GM_TO_LDS 1
    R4_S_MOV_B32_LIT     69, 12288
    R4_S_MUL_I32         69, 4, 69
    R4_S_ADD_CO_U32      68, 68, 69
    R4_V_LSHLREV_B32_E32 3, R_IMM(1), 2
    R4_V_AND_B32_E32     4, R_IMM(3), 1
    R4_V_XOR_B32_E32     3, R_VSRC(3), 4
    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 3
    R4_V_LSHLREV_B32_E32 4, R_IMM(6), 1
    R4_V_ADD_NC_U32_E32  3, R_VSRC(3), 4
    R4_V_ADD_NC_U32_E32  3, 68, 3
    R4_V_XOR_B32_E32     4, R_IMM(16), 3
    %assign _j 0
    %rep (%1)
    R4_DS_STORE_B128     3, (V_ACC + 16 * _j + 0),  (_j * 1024)
    R4_DS_STORE_B128     4, (V_ACC + 16 * _j + 4),  (_j * 1024)
    R4_DS_STORE_B128     3, (V_ACC + 16 * _j + 8),  (_j * 1024 + 6144)
    R4_DS_STORE_B128     4, (V_ACC + 16 * _j + 12), (_j * 1024 + 6144)
    %assign _j _j + 1
    %endrep
    R4_S_WAIT_DSCNT      0
    G1250_S_BARRIER_SIGNAL -1
    G1250_S_BARRIER_WAIT   -1
%endmacro
    GM_TO_LDS            3

    ; ---- epilogue: wave w takes the units w, w + 8, ... of n_toks rows x groups ----
.epilogue:
    ; output pointers: slot row 0, first group
    R4_S_LSHL_B32        71, 39, R_IMM(4)
    R4_S_MUL_I32         72, 71, 29
    G1250_S_MUL_HI_U32   73, 71, 29
    GM_ADD64             22, 72, 73
    R4_S_LSHL_B32        72, 40, R_IMM(5)
    GM_ADD64             22, 72, R_IMM(0)
    R4_S_MUL_I32         72, 71, 30
    G1250_S_MUL_HI_U32   73, 71, 30
    GM_ADD64             24, 72, 73
    GM_ADD64             24, 40, R_IMM(0)
    R4_S_MOV_B32_LIT     43, DSV41_F32_POS_10
    R4_S_MOV_B32_LIT     44, DSV41_F32_NEG_10
    R4_S_MOV_B32_LIT     45, DSV41_F32_NEG_LOG2E
    R4_S_MOV_B32_LIT     46, DSV41_BF16_RND_BIAS
    R4_S_MOV_B32_LIT     47, DSV41_BF16_TRUNC_MASK
    R4_S_MOV_B32_LIT     48, DSV41_F32_ABS_MASK
    R4_S_MOV_B32_LIT     49, DSV41_F32_MXFP8_FLOOR
    R4_S_MOV_B32_LIT     50, DSV41_F32_INV_448
    R4_S_MOV_B32_LIT     51, DSV41_F32_MANT_MASK
    R4_S_MOV_B32_LIT     52, 254
    R4_S_MOV_B32_LIT     53, DSV41_F32_POS_448
    R4_S_MOV_B32_LIT     54, DSV41_F32_NEG_448
    R4_V_XOR_B32_E32     40, R_IMM(1), 0
    R4_V_LSHLREV_B32_E32 40, R_IMM(2), 40
    R4_V_XOR_B32_E32     41, R_IMM(2), 0
    R4_V_LSHLREV_B32_E32 41, R_IMM(2), 41
    R4_V_XOR_B32_E32     42, R_IMM(3), 0
    R4_V_LSHLREV_B32_E32 42, R_IMM(2), 42
    R4_V_MOV_B32_E32     43, R_IMM(0)
    R4_V_MOV_B32_LIT     44, 0x00007F7F
    R4_V_LSHLREV_B32_E32 45, R_IMM(2), 0
    R4_V_LSHLREV_B32_E32 46, R_IMM(6), 0            ; column -> 64 B
    R4_V_AND_B32_E32     47, R_IMM(3), 0
.unit:
    R4_S_CMP_LT_U32      3, 41                      ; s3 = unit
    R4_S_CBRANCH_SCC0    .done
    R4_S_MOV_B32         77, 3                      ; row (one group per row)
    R4_S_MOV_B32         78, R_IMM(0)               ; group
    R4_S_CMP_EQ_U32      42, R_IMM(3)
    R4_S_CBRANCH_SCC0    .unit_known
    R4_S_MOV_B32_LIT     68, 0xAAAAAAAB
    G1250_S_MUL_HI_U32   77, 3, 68
    R4_S_LSHR_B32        77, 77, R_IMM(1)
    R4_S_MUL_I32         68, 77, R_IMM(3)
    R4_S_SUB_CO_U32      78, 3, 68
.unit_known:
    R4_S_LSHR_B32        68, 77, R_IMM(2)
    R4_V_XOR_B32_E32     9, 68, 47                  ; row group, swizzled by the column
    R4_V_LSHLREV_B32_E32 9, R_IMM(4), 9
    R4_V_ADD_NC_U32_E32  9, R_VSRC(9), 46
    R4_S_AND_B32         68, 77, R_IMM(3)
    R4_S_LSHL_B32        68, 68, R_IMM(2)
    R4_S_LSHL_B32        69, 78, R_IMM(11)
    R4_S_ADD_CO_U32      68, 68, 69
    R4_V_ADD_NC_U32_E32  9, 68, 9
    %assign _j 0
    %rep 4
    R4_DS_LOAD_B32       (10 + _j), 9, (_j * 12288)
    R4_DS_LOAD_B32       (14 + _j), 9, (_j * 12288 + 6144)
    %assign _j _j + 1
    %endrep
    GM_V_READLANE        70, 8, 77                  ; route weight of the row
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     10, R_VSRC(10), 11         ; ((q0 + q1) + q2) + q3
    R4_V_ADD_F32_E32     10, R_VSRC(10), 12
    R4_V_ADD_F32_E32     10, R_VSRC(10), 13
    R4_V_ADD_F32_E32     14, R_VSRC(14), 15
    R4_V_ADD_F32_E32     14, R_VSRC(14), 16
    R4_V_ADD_F32_E32     14, R_VSRC(14), 17
    R4_V_MOV_B32_E32     18, 70
    DSV41_CLAMPED_SWIGLU_WEIGHT_BF16 10, 14, 18, 19, 43, 44, 45, 46, 47
    R4_V_AND_B32_E32     20, 48, 10
    G1250_WAVE32_MAX_F32 20, 21, 0
    DSV41_MXFP8_QUANT_SCALE 20, 22, 23, 21, 49, 50, 51, 52
    R4_V_MUL_F32_E32     10, R_VSRC(23), 10
    R4_V_MIN_NUM_F32_E32 10, 53, 10
    R4_V_MAX_NUM_F32_E32 10, 54, 10
    R4_DS_BPERMUTE_B32   12, 40, 10
    R4_DS_BPERMUTE_B32   13, 41, 10
    R4_DS_BPERMUTE_B32   14, 42, 10
    R4_S_WAIT_DSCNT      0
    G1250_V_CVT_PK_FP8_F32_LO 15, 10, 12
    G1250_V_CVT_PK_FP8_F32_HI 15, 13, 14

    R4_S_MUL_I32         68, 77, 29
    R4_S_LSHL_B32        69, 78, R_IMM(5)
    R4_S_ADD_CO_U32      68, 68, 69                 ; data offset: row * stride + group * 32
    R4_S_MUL_I32         69, 77, 30
    R4_S_ADD_CO_U32      69, 69, 78                 ; scale offset
    R4_V_ADD_NC_U32_E32  24, 68, 0
    R4_V_MOV_B32_E32     25, 69
    R4_V_ADD_NC_U32_E32  26, 68, 45
    R4_V_AND_B32_E32     21, R_IMM(3), 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 21               ; lanes 0, 4, 8, ...: 4 bytes each
    R4_S_AND_SAVEEXEC_B32 79, S_VCC_LO
    R4_GLOBAL_STORE_B32  24, 15, 22, 0
    G1250_S_WAIT_XCNT    0
    R4_S_MOV_B32         S_EXEC_LO, 79
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0                ; lane 0: the scale byte
    R4_S_AND_SAVEEXEC_B32 79, S_VCC_LO
    G1250_GLOBAL_STORE_B8 25, 22, 24, 0
    G1250_S_WAIT_XCNT    0
    R4_S_MOV_B32         S_EXEC_LO, 79
    ; K = 640 pad after column 575: 64 zero bytes and two neutral scales
    R4_S_AND_B32         68, 33, R_IMM(1)
    R4_S_CMP_EQ_U32      68, R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_pad
    R4_S_ADD_CO_U32      68, 40, 78
    R4_S_CMP_EQ_U32      68, R_IMM(17)
    R4_S_CBRANCH_SCC0    .no_pad
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 2                ; lanes 0..15
    R4_S_AND_SAVEEXEC_B32 79, S_VCC_LO
    R4_GLOBAL_STORE_B32  26, 43, 22, 32
    G1250_S_WAIT_XCNT    0
    R4_S_MOV_B32         S_EXEC_LO, 79
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 79, S_VCC_LO
    G1250_GLOBAL_STORE_B16 25, 44, 24, 1
    G1250_S_WAIT_XCNT    0
    R4_S_MOV_B32         S_EXEC_LO, 79
.no_pad:
    R4_S_ADD_CO_U32      3, 3, R_IMM(8)
    R4_S_BRANCH          .unit
.exit_loads:
    R4_S_WAIT_LOADCNT    0
.done:
    R4_S_WAIT_STORECNT   0
.exit:
    G1250_S_SENDMSG_DEALLOC_VGPRS
    R4_S_ENDPGM

    ; ---- shared expert: FP8 weights, 16 tokens x 32 columns ----
.shared:
    R4_S_MOV_B32_LIT     68, 0xE38E38E4
    G1250_S_MUL_HI_U32   34, 2, 68
    R4_S_LSHR_B32        34, 34, R_IMM(4)           ; chunk
    R4_S_MUL_I32         68, 34, R_IMM(18)
    R4_S_SUB_CO_U32      40, 2, 68                  ; 32-column group
    R4_S_LSHL_B32        75, 34, R_IMM(4)           ; first token
    R4_S_SUB_CO_U32      38, 92, 75
    R4_S_CMP_LT_U32      38, R_IMM(16)
    G1250_S_CSELECT_B32  38, 38, R_IMM(16)
    R4_S_MOV_B32         93, 40                     ; s40..s61 hold the scales during the K loop
    ; W1 / W3: row (group * 32 + half * 16) * 5120 + quarter * 1280
    R4_S_LSHL_B32        68, 40, R_IMM(1)
    R4_S_ADD_CO_U32      68, 68, 5
    R4_S_LSHL_B32        68, 68, R_IMM(4)
    R4_S_MUL_I32         68, 68, 27
    R4_S_MOV_B32_LIT     69, 1280
    R4_S_MUL_I32         69, 4, 69
    GM_ADD64             8, 69, R_IMM(0)
    R4_S_ADD_CO_U32      68, 68, 69
    R4_S_ADD_CO_U32      12, 84, 68
    R4_S_ADD_CO_CI_U32   13, 85, R_IMM(0)
    R4_S_ADD_CO_U32      16, 88, 68
    R4_S_ADD_CO_CI_U32   17, 89, R_IMM(0)
    ; scale rows: one dword per 32 columns x K128, 10 per quarter
    R4_S_MOV_B32_LIT     68, 160
    R4_S_MUL_I32         68, 40, 68
    R4_S_MUL_I32         69, 4, R_IMM(40)
    GM_ADD64             10, 69, R_IMM(0)
    R4_S_ADD_CO_U32      68, 68, 69
    GM_ADD64             86, 68, R_IMM(0)
    GM_ADD64             90, 68, R_IMM(0)
    R4_S_WAIT_KMCNT      0                          ; the count
    R4_S_CMP_EQ_U32      26, R_NEG(1)
    R4_S_CBRANCH_SCC1    .exit
    R4_S_CMP_EQ_U32      26, R_IMM(0)
    R4_S_CBRANCH_SCC1    .exit
    R4_S_ADD_CO_U32      39, 26, 34                 ; slot after the routed tasks
    R4_S_LOAD_B256       40, 86, 0
    R4_S_LOAD_B64        48, 86, 32
    R4_S_LOAD_B256       52, 90, 0
    R4_S_LOAD_B64        60, 90, 32
    R4_V_ADD_NC_U32_E32  7, 75, 1                   ; rows past the chunk read its first token
    R4_V_MOV_B32_E32     9, 75
    R4_V_CMP_GT_U32_E32  38, 1
    R4_V_CNDMASK_B32_E32 7, R_VSRC(9), 7
    R4_V_MOV_B32_E32     8, R_F1                    ; weight 1.0
    R4_S_MOV_B32_LIT     69, 160
    R4_V_LSHLREV_B32_E32 9, R_IMM(4), 2
    R4_V_MUL_LO_U32      3, R_VSRC(7), 27
    R4_V_ADD_NC_U32_E32  3, R_VSRC(3), 9
    R4_V_MUL_LO_U32      4, R_VSRC(7), 69
    R4_V_MUL_LO_U32      5, R_VSRC(1), 27
    R4_V_ADD_NC_U32_E32  5, R_VSRC(5), 9
    %assign _iss 0
    %assign _kk 0
    %rep GM_SD
    GM_LOAD_SHK          _kk
    %assign _kk _kk + 1
    %endrep
    GM_ZERO_ACC          16
    R4_S_WAIT_KMCNT      0
    %assign _kk 0
    %rep 10
    GM_STEP_SH           _kk
    %assign _kk _kk + 1
    %endrep
    R4_S_LSHL_B32        68, 5, R_IMM(10)
    G1250_WMMA_WAIT_VALU_MIXED
    GM_TO_LDS            1
    R4_S_MOV_B32         40, 93
    R4_S_MOV_B32         41, 38
    R4_S_MOV_B32         42, R_IMM(1)
    R4_S_BRANCH          .epilogue
_gm_end:
