; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; gu_r32.asm: routed MoE gate+up W4A8, one weight tile for up to 16 * GU_RT rows of an expert (gfx1250). Written by gen_gu_r64.py RT=2 NB=4 WTH=16 LOOK=3: change the generator.
; ABI Dsv41MoeGuArgs, grid 3 groups a task, block 192, I = 576 only. Rows, order of the sums and output are those of k_dsv41_moe_gu_w4a8_v4 (0 ULP).
; s36 row tiles nr, s37 valid rows of this wave, s40:41 X of the next slice, s42 slice, s46 g, s48..51 rows and s52..55 slot of each row tile, s61 bit 31,
; s76..87 tensor descriptor, s88 ring base, s90..105 X byte offset of this wave's rows.
; v1 v2 v3 v9 row fill addresses, v4 lane*4, v5 lane*16, v6 row scale address, v7 v8 routing weights, v10..13 row read addresses, v14 ring address.

%ifndef EXIT_ROWS
%define EXIT_ROWS 0
%endif
%if EXIT_ROWS < 0 || EXIT_ROWS > 1
%error "invalid EXIT_ROWS"
%endif

bits 64
%include "dsv41_w4a8_isa.inc"
%include "dsv41_moe_abi.inc"

%macro WAIT_VA_VDST 1
    dd (0xBF880F9F | ((%1) << 12))
%endmacro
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
%macro S_WAIT_ASYNCCNT0 0
    dd 0xBFCA0000
%endmacro
%macro ASYNC_LDS_B128 4 ; LDS address VGPR, global offset VGPR, saddr, offset (moves both addresses)
    dd (0xEE188000 | (%3)), (%1), (((%4) << 8) | (%2))
%endmacro
%macro G1250_V_MOV_B32_DPP 3 ; vdst, vsrc, dpp_ctrl9
    dd (0x7E0002FA | (((%1) & 0xFF) << 17)), (0xFF000000 | (((%3) & 0x1FF) << 8) | ((%2) & 0xFF))
%endmacro
%macro WMMA_FP8_FP4_BROW 7 ; vdst, vsrcA, vsrcB, vsrcC, vscaleA, vscaleB, b_row1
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
%macro SLICE_NEXT 0            ; all reads of this slice are done; its successor's rows are in the other buffer once every wave is here
    S_WAIT_ASYNCCNT0
    GR_BARRIER
    R4_S_MOV_B32_LIT     68, 512
    GR_ADD64             40, 68, R_IMM(0)
    R4_S_MOV_B32_LIT     68, 4096
    GR_ADD64             12, 68, R_IMM(0)
    GR_ADD64             16, 68, R_IMM(0)
    R4_S_MOV_B32_LIT     68, 256
    G1250_S_WAIT_XCNT    0
    GR_ADD64             14, 68, R_IMM(0)
    GR_ADD64             18, 68, R_IMM(0)
    R4_S_ADD_CO_U32      42, 42, R_IMM(1)
    R4_S_MOV_B32_LIT     68, GU_XB
    XOR_BUF
    R4_S_MOV_B32_LIT     68, GU_XSS_STR
    R4_V_ADD_NC_U32_E32  6, 68, 6
    G1250_S_WAIT_ALU_VA_VDST0
%endmacro
%macro XOR_BUF 0
    %assign _i 10
    %rep 4
        R4_V_XOR_B32_E32 _i, 68, _i
        %assign _i _i + 1
    %endrep
    XOR_FILL
%endmacro
%macro XOR_FILL 0
    R4_V_XOR_B32_E32     1, 68, 1
    R4_V_XOR_B32_E32     2, 68, 2
    R4_V_XOR_B32_E32     3, 68, 3
    R4_V_XOR_B32_E32     9, 68, 9
%endmacro

%define GU_RT 2
%define GU_NB 4
%define GU_LDS 87040
%define GU_VG 192
%define GU_KSTR 4096
%define GU_XB 16384
%define GU_L_XS 32768
%define GU_XSS_STR 512
%define GU_L_TDM 37888
%define GU_SLOT 2048
%define GU_V_ACC 16
%define GU_V_X 80
%define GU_V_WN 176

DSV41_GFX1250_KDESC DSV41_GU_KERNARG_SIZE, GU_LDS, GU_VG, _gr_start, _gr_end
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
    G1250_S_WAIT_ALU_VM_VSRC0
    R4_V_AND_B32_E32     0, R_IMM(31), 0        ; v0 = lane
    R4_S_MOV_B32_LIT     68, 5120
    R4_S_CMP_EQ_U32      27, 68
    R4_S_CBRANCH_SCC0    .exit
    R4_S_MOV_B32_LIT     68, 576
    R4_S_CMP_EQ_U32      28, 68
    R4_S_CBRANCH_SCC0    .exit
    G1250_S_CMP_EQ_U64_ZERO 34
    R4_S_CBRANCH_SCC1    .count_known
    G1250_S_LOAD_B32_DEV 26, 34, 0x0
    R4_S_WAIT_KMCNT      0
.count_known:
    R4_S_CMP_EQ_U32      26, R_NEG(1)
    R4_S_CBRANCH_SCC1    .exit
    R4_S_MOV_B32_LIT     69, 0xAAAAAAAB
    G1250_S_MUL_HI_U32   44, 2, 69
    R4_S_LSHR_B32        44, 44, R_IMM(1)       ; s44 = t = group / 3
    R4_S_CMP_LT_U32      44, 26
    R4_S_CBRANCH_SCC0    .exit

    ; One load tells the place in the expert: lane i reads the head (expert, rows, slot) of task t + 3 - i
    R4_S_MOV_B32_LIT     67, DSV41_TASK_SIZE
    R4_S_ADD_CO_U32      69, 44, R_IMM(3)
%macro TASK_WINDOW 0            ; s69 - lane = task; vcc -> s66 = task exists and has this expert (s45); heads in v16..19
    R4_V_SUB_NC_U32_E32  20, 69, 0
    R4_V_CMP_GT_U32_E32  26, 20                 ; negative indices wrap above M as unsigned and are masked out
    R4_S_MOV_B32         66, S_VCC_LO
    R4_V_MOV_B32_E32     21, R_IMM(0)
    R4_V_CNDMASK_B32_E32 20, R_VSRC(21), 20
    R4_V_MUL_LO_U32      20, R_VSRC(20), 67
    G1250_S_WAIT_ALU_VA_VDST0
    R4_GLOBAL_LOAD_B128  16, 20, 20, DSV41_TASK_EXPERT_ID
    R4_S_WAIT_LOADCNT    0
%endmacro
    TASK_WINDOW
    GR_READLANE          45, 16, R_IMM(3)       ; expert_id
    R4_V_CMP_EQ_U32_E32  45, 16
    R4_S_AND_B32         66, 66, S_VCC_LO       ; bit 3 = task t, bits 2 1 0 = t+1 t+2 t+3, bits 4.. = t-1, t-2, ...
    %assign _r 0
    %rep GU_RT
        GR_READLANE      (48 + _r), 17, R_IMM(3 - _r)
        GR_READLANE      (52 + _r), 18, R_IMM(3 - _r)
        %assign _r _r + 1
    %endrep
    R4_S_MOV_B32         72, 66                 ; bits 2 1 0 are used below; the next windows overwrite s66
    R4_S_LSHR_B32        70, 66, R_IMM(4)
    R4_S_MOV_B32_LIT     68, 0xF0000000
    R4_S_OR_B32          70, 70, 68             ; 28 earlier tasks seen; ones above them
    R4_S_SUB_CO_U32      69, 44, R_IMM(29)
.back:                                          ; 28 and 32 are multiples of GU_RT, so a full window does not change the place
    S_NOT                71, 70
    R4_S_CMP_EQ_U32      71, R_IMM(0)
    R4_S_CBRANCH_SCC0    .place
    TASK_WINDOW
    R4_V_CMP_EQ_U32_E32  45, 16
    R4_S_AND_B32         70, 66, S_VCC_LO
    R4_S_SUB_CO_U32      69, 69, R_IMM(32)
    R4_S_BRANCH          .back
.place:
    S_CTZ                71, 71
    R4_S_AND_B32         71, 71, R_IMM(GU_RT - 1)
    R4_S_CMP_EQ_U32      71, R_IMM(0)
    R4_S_CBRANCH_SCC0    .exit                  ; an earlier group computes this task
    R4_S_MOV_B32         36, R_IMM(1)
    R4_S_MOV_B32         69, 48
    %assign _r 1
    %rep GU_RT - 1
        S_BITCMP1        72, (3 - _r)
        R4_S_CBRANCH_SCC0 .tiles
        R4_S_ADD_CO_U32  36, 36, R_IMM(1)
        R4_S_OR_B32      69, 69, (48 + _r)
        %assign _r _r + 1
    %endrep
.tiles:
    R4_S_CMP_EQ_U32      69, R_IMM(0)           ; no rows at all
    R4_S_CBRANCH_SCC1    .exit
    %assign _r 1
    %rep GU_RT - 1                              ; no rows in the tiles that are not ours
        R4_S_CMP_LT_U32  R_IMM(_r), 36
        G1250_S_CSELECT_B32 (48 + _r), (48 + _r), R_IMM(0)
        %assign _r _r + 1
    %endrep

    R4_S_MUL_I32         68, 44, R_IMM(3)
    R4_S_SUB_CO_U32      46, 2, 68
    R4_S_MUL_I32         46, 46, R_IMM(6)
    R4_S_ADD_CO_U32      46, 46, 3              ; s46 = g = blk*6 + wave
    R4_S_LSHL_B32        47, 46, R_IMM(1)       ; tile0 = 2*g
    R4_S_MUL_I32         70, 44, 67
    G1250_S_MUL_HI_U32   71, 44, 67
    GR_ADD64             20, 70, 71

    ; token ids -> v20 (row tiles 0, 1), v21 (2, 3); routing weights -> v7, v8. Lanes of absent tiles read tile 0
    R4_V_AND_B32_E32     22, R_IMM(15), 0
    R4_V_LSHLREV_B32_E32 22, R_IMM(2), 22       ; (lane & 15) * 4
    R4_V_MOV_B32_E32     25, R_IMM(0)
    %assign _h 0
    %rep GU_RT / 2
        R4_V_LSHRREV_B32_E32 (23 + _h), R_IMM(4), 0
        R4_V_ADD_NC_U32_E32  (23 + _h), R_IMM(2 * _h), (23 + _h)
        R4_V_CMP_GT_U32_E32  36, (23 + _h)
        R4_V_CNDMASK_B32_E32 (23 + _h), R_VSRC(25), (23 + _h)
        R4_V_MUL_LO_U32      (23 + _h), R_VSRC(23 + _h), 67
        R4_V_ADD_NC_U32_E32  (23 + _h), R_VSRC(22), (23 + _h)
        %assign _h _h + 1
    %endrep
    G1250_S_WAIT_ALU_VA_VDST0
    %assign _h 0
    %rep GU_RT / 2
        R4_GLOBAL_LOAD_B32   (20 + _h), (23 + _h), 20, DSV41_TASK_TOK_INDICES
        R4_GLOBAL_LOAD_B32   (7 + _h), (23 + _h), 20, DSV41_TASK_TOK_WEIGHTS
        %assign _h _h + 1
    %endrep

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

    ; 2-D TDM descriptor (D0=s[76:79], D1=s[80:87], s88=wave TDM ring base)
    R4_S_MOV_B32         76, R_IMM(1)
    R4_S_MOV_B32_LIT     80, 0x00020000
    R4_S_MOV_B32_LIT     81, (256 << 16)         ; 1 KB of one 16-column tile
    R4_S_MOV_B32_LIT     82, (2 << 16)           ; two tiles
    R4_S_MOV_B32_LIT     83, (256 << 16)
    R4_S_MOV_B32         84, R_IMM(2)
    R4_S_MOV_B32_LIT     85, (40960 / 4)         ; next tile
    R4_S_MOV_B32_LIT     86, 0x00010000
    R4_S_MOV_B32         87, R_IMM(0)

    R4_S_MOV_B32_LIT     68, (GU_NB * GU_SLOT)
    R4_S_MUL_I32         88, 3, 68
    R4_S_MOV_B32_LIT     68, GU_L_TDM
    R4_S_ADD_CO_U32      88, 88, 68             ; s88 = GU_L_TDM + wave * (GU_NB * GU_SLOT)

    R4_S_MOV_B32_LIT     61, 0x80000000
    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 0         ; v4 = lane * 4
    R4_V_LSHLREV_B32_E32 5, R_IMM(4), 0         ; v5 = lane * 16
    R4_V_ADD_NC_U32_E32  14, 88, 5
    G1250_S_WAIT_ALU_VA_VDST0

    R4_S_MOV_B32 77, 88
    R4_S_MOV_B32 78, 12
    R4_S_MOV_B32 79, 13
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    R4_S_MOV_B32_LIT 68, 0x800
    R4_S_ADD_CO_U32 77, 88, 68
    R4_S_MOV_B32 78, 16
    R4_S_MOV_B32 79, 17
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    R4_S_MOV_B32_LIT 68, 0x1000
    R4_S_ADD_CO_U32 77, 88, 68
    R4_S_MOV_B32_LIT 68, 0x400
    R4_S_ADD_CO_U32 78, 12, 68
    R4_S_ADD_CO_CI_U32 79, 13, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    R4_S_MOV_B32_LIT 68, 0x1800
    R4_S_ADD_CO_U32 77, 88, 68
    R4_S_MOV_B32_LIT 68, 0x400
    R4_S_ADD_CO_U32 78, 16, 68
    R4_S_ADD_CO_CI_U32 79, 17, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    R4_GLOBAL_LOAD_B32 176, 4, 14, 0
    R4_GLOBAL_LOAD_B32 177, 4, 14, 2560
    R4_GLOBAL_LOAD_B32 178, 4, 14, 128
    R4_GLOBAL_LOAD_B32 179, 4, 14, 2688
    R4_GLOBAL_LOAD_B32 180, 4, 18, 0
    R4_GLOBAL_LOAD_B32 181, 4, 18, 2560
    R4_GLOBAL_LOAD_B32 182, 4, 18, 128
    R4_GLOBAL_LOAD_B32 183, 4, 18, 2688

    ; Row addresses. Row c = 16 r + cc lies at K step * GU_KSTR + r * 2048 + cc * 128, 16-B chunk h at h ^ z, z = (cc >> 1) ^ ((cc & 1) << 2) (LDS banks).
    ; This wave loads the rows of class z = wave, waves 0 and 1 also z = wave + 6; cc = 2z (b = 0) and 2(z ^ 4) + 1 (b = 1).
    G1250_S_WAIT_XCNT    0                      ; v22..24 were load addresses
    R4_V_AND_B32_E32     22, R_IMM(15), 0       ; row of the lane
    R4_V_LSHRREV_B32_E32 23, R_IMM(4), 0
    R4_V_LSHRREV_B32_E32 24, R_IMM(1), 22
    R4_V_XOR_B32_E32     24, R_VSRC(23), 24
    R4_V_AND_B32_E32     25, R_IMM(1), 22
    R4_V_LSHLREV_B32_E32 25, R_IMM(2), 25
    R4_V_XOR_B32_E32     24, R_VSRC(25), 24
    R4_V_LSHLREV_B32_E32 24, R_IMM(4), 24
    R4_V_LSHLREV_B32_E32 25, R_IMM(7), 22
    R4_V_XOR_B32_E32     10, R_IMM(0), 24
    R4_V_XOR_B32_E32     11, R_IMM(64), 24
    R4_V_XOR_B32_E32     12, R_IMM(32), 24
    R4_S_MOV_B32         68, R_IMM(48)
    R4_S_ADD_CO_U32      68, 68, 68
    R4_V_XOR_B32_E32     13, 68, 24
    %assign _i 10
    %rep 4
        R4_V_ADD_NC_U32_E32 _i, R_VSRC(25), _i
        %assign _i _i + 1
    %endrep
    R4_V_LSHLREV_B32_E32 6, R_IMM(4), 22
    R4_S_MOV_B32_LIT     68, GU_L_XS
    R4_V_ADD_NC_U32_E32  6, 68, 6               ; v6 = row scales of slice 0: GU_L_XS + slice * GU_XSS_STR + r * 256 + row * 16
    R4_V_AND_B32_E32     22, R_IMM(7), 0
    R4_V_LSHLREV_B32_E32 22, R_IMM(4), 22
    R4_V_LSHRREV_B32_E32 23, R_IMM(3), 0
    R4_S_MOV_B32_LIT     68, GU_KSTR
    R4_V_MUL_LO_U32      23, R_VSRC(23), 68
%macro FILL_ADDR 3              ; vdst (b = 0), vdst (b = 1), s_z
    R4_S_LSHL_B32        68, %3, R_IMM(4)
    R4_V_XOR_B32_E32     %1, 68, 22
    R4_V_ADD_NC_U32_E32  %1, R_VSRC(23), %1
    R4_S_XOR_B32         69, %3, R_IMM(4)
    R4_S_LSHL_B32        69, 69, R_IMM(8)
    R4_S_MOV_B32_LIT     68, 128
    R4_S_ADD_CO_U32      69, 69, 68
    R4_V_ADD_NC_U32_E32  %2, 69, %1
    R4_S_LSHL_B32        68, %3, R_IMM(8)
    R4_V_ADD_NC_U32_E32  %1, 68, %1
%endmacro
    R4_S_ADD_CO_U32      58, 3, R_IMM(6)
    FILL_ADDR            1, 2, 3
    FILL_ADDR            3, 9, 58

    ; this wave's rows: s90 + i = token * 5120, bit i of s37, i = class * 8 + b * 4 + r; row scales go to LDS at once (160 B a row, lanes 0..9)
    R4_V_LSHLREV_B32_E32 24, R_IMM(10), 0
%if GU_RT == 2
    R4_V_LSHRREV_B32_E32 24, R_IMM(1), 24
%endif                                          ; lane * GU_XSS_STR
    R4_S_WAIT_LOADCNT    8                      ; token ids and routing weights; the 8 weight scales stay in flight
    R4_S_MOV_B32         37, R_IMM(0)
    R4_S_MOV_B32_LIT     70, 5120
    %assign _cl 0
    %rep 2
        %if _cl == 1
            R4_S_CMP_LT_U32  3, R_IMM(2)
            R4_S_CBRANCH_SCC0 .rows_done
        %endif
        %assign _b 0
        %rep 2
            %if _cl == 0
                %define _sz 3
            %else
                %define _sz 58
            %endif
            %if _b == 0
                R4_S_LSHL_B32    71, _sz, R_IMM(1)
            %else
                R4_S_XOR_B32     71, _sz, R_IMM(4)
                R4_S_LSHL_B32    71, 71, R_IMM(1)
                R4_S_ADD_CO_U32  71, 71, R_IMM(1)
            %endif                              ; s71 = cc
            %assign _r 0
            %rep GU_RT
                %assign _i (_cl * 8 + _b * 4 + _r)
                R4_S_CMP_LT_U32  71, (48 + _r)
                R4_S_CBRANCH_SCC0 .row_%[_i]
                R4_S_ADD_CO_U32  72, 71, R_IMM(16 * (_r & 1))
                GR_READLANE      73, (20 + _r / 2), 72
                R4_S_MUL_I32     (90 + _i), 73, 70
                R4_S_LSHL_B32    68, R_IMM(1), R_IMM(_i)
                R4_S_OR_B32      37, 37, 68
                R4_S_LSHR_B32    68, (90 + _i), R_IMM(5)
                R4_V_ADD_NC_U32_E32 (32 + _i), 68, 5
                R4_S_LSHL_B32    68, 71, R_IMM(4)
                R4_S_MOV_B32_LIT 69, (GU_L_XS + 256 * _r)
                R4_S_ADD_CO_U32  68, 68, 69
                R4_V_ADD_NC_U32_E32 (48 + _i), 68, 24
.row_%[_i]:
                %assign _r _r + 1
            %endrep
            %assign _b _b + 1
        %endrep
        %assign _cl _cl + 1
    %endrep
.rows_done:
    R4_S_MOV_B32         40, 8
    R4_S_MOV_B32         41, 9
    R4_S_MOV_B32         42, R_IMM(0)
    G1250_S_WAIT_ALU_VA_VDST0
    %assign _cl 0
    %rep 2
        %assign _b 0
        %rep 2
            %if _cl == 0
                %assign _pat (1 + _b)
            %else
                %assign _pat (3 + 6 * _b)
            %endif
            %assign _r 0
            %rep GU_RT
                %assign _i (_cl * 8 + _b * 4 + _r)
                S_BITCMP1        37, _i
                R4_S_CBRANCH_SCC0 .first_%[_i]
                G1250_S_WAIT_XCNT 0
                R4_S_MOV_B32_LIT S_EXEC_LO, 0x3FF
                ASYNC_LDS_B128   (48 + _i), (32 + _i), 10, 0
                G1250_S_WAIT_XCNT 0
                R4_S_MOV_B32     S_EXEC_LO, R_NEG(1)
                R4_S_ADD_CO_U32  62, 40, (90 + _i)
                R4_S_ADD_CO_CI_U32 63, 41, R_IMM(0)
                R4_S_MOV_B32_LIT 68, (0x100000000 - 2048 * _r) & 0xFFFFFFFF
                %if _r > 0
                R4_S_ADD_CO_U32  62, 62, 68
                R4_S_ADD_CO_CI_U32 63, 63, R_NEG(1)
                %endif
                ASYNC_LDS_B128   _pat, 5, 62, (2048 * _r)
.first_%[_i]:
                %assign _r _r + 1
            %endrep
            %assign _b _b + 1
        %endrep
        %assign _cl _cl + 1
    %endrep
    G1250_S_WAIT_XCNT    0
    R4_S_MOV_B32_LIT     68, 512
    GR_ADD64             40, 68, R_IMM(0)       ; X of the next slice
    R4_S_WAIT_LOADCNT    0
    %assign _r 0
    %rep 32 * GU_RT
        R4_V_MOV_B32_E32 (GU_V_ACC + _r), R_IMM(0)
        %assign _r _r + 1
    %endrep
    S_WAIT_ASYNCCNT0
    G1250_S_WAIT_ALU_VM_VSRC0
    R4_S_MOV_B32_LIT     68, GU_XB
    XOR_FILL
    G1250_S_WAIT_ALU_VA_VDST0
    GR_BARRIER

    R4_S_CMP_EQ_U32 36, R_IMM(1)
    R4_S_CBRANCH_SCC1 .slice1
    R4_S_BRANCH .slice2

; ======== 1 row tile(s)
.slice1:
    R4_DS_LOAD_B128 112, 6, 0
    G1250_S_WAIT_TENSORCNT 3
    R4_DS_LOAD_B128 120, 14, 0
    R4_DS_LOAD_B128 124, 14, 512
    R4_DS_LOAD_B128 128, 14, 1024
    R4_DS_LOAD_B128 132, 14, 1536
    R4_DS_LOAD_B128 80, 10, 0
    R4_DS_LOAD_B128 84, 11, 0
    R4_DS_LOAD_B128 88, 12, 0
    R4_DS_LOAD_B128 92, 13, 0
    R4_S_WAIT_LOADCNT 0
    R4_V_PERM_B32 168, R_VSRC(176), R_VSRC(176), 56
    R4_V_PERM_B32 169, R_VSRC(177), R_VSRC(177), 56
    R4_V_PERM_B32 170, R_VSRC(178), R_VSRC(178), 56
    R4_V_PERM_B32 171, R_VSRC(179), R_VSRC(179), 56
    R4_V_PERM_B32 172, R_VSRC(180), R_VSRC(180), 56
    R4_V_PERM_B32 173, R_VSRC(181), R_VSRC(181), 56
    R4_V_PERM_B32 174, R_VSRC(182), R_VSRC(182), 56
    R4_V_PERM_B32 175, R_VSRC(183), R_VSRC(183), 56
    WAIT_VA_VDST 0
    R4_GLOBAL_LOAD_B32 176, 4, 14, 256
    R4_GLOBAL_LOAD_B32 177, 4, 14, 2816
    R4_GLOBAL_LOAD_B32 178, 4, 14, 384
    R4_GLOBAL_LOAD_B32 179, 4, 14, 2944
    R4_GLOBAL_LOAD_B32 180, 4, 18, 256
    R4_GLOBAL_LOAD_B32 181, 4, 18, 2816
    R4_GLOBAL_LOAD_B32 182, 4, 18, 384
    R4_GLOBAL_LOAD_B32 183, 4, 18, 2944
    R4_S_WAIT_DSCNT 8
    R4_V_PERM_B32 112, R_VSRC(112), R_VSRC(112), 56
    R4_V_PERM_B32 113, R_VSRC(113), R_VSRC(113), 56
    R4_V_PERM_B32 114, R_VSRC(114), R_VSRC(114), 56
    R4_V_PERM_B32 115, R_VSRC(115), R_VSRC(115), 56
    R4_S_WAIT_DSCNT 0
    R4_S_MOV_B32 77, 88
    R4_S_MOV_B32_LIT 68, 0x800
    R4_S_ADD_CO_U32 78, 12, 68
    R4_S_ADD_CO_CI_U32 79, 13, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    S_BITCMP1 37, 0
    R4_S_CBRANCH_SCC0 .xf1
    G1250_S_WAIT_XCNT 0
    R4_S_ADD_CO_U32 62, 40, 90
    R4_S_ADD_CO_CI_U32 63, 41, R_IMM(0)
    ASYNC_LDS_B128 1, 5, 62, 0
.xf1:
    WMMA_FP8_FP4_BROW 16, 80, 120, 16, 112, 168, 0
    WMMA_FP8_FP4_BROW 24, 80, 128, 24, 112, 169, 0
    G1250_S_WAIT_TENSORCNT 3
    R4_DS_LOAD_B128 136, 14, 2048
    R4_DS_LOAD_B128 140, 14, 2560
    R4_DS_LOAD_B128 144, 14, 3072
    R4_DS_LOAD_B128 148, 14, 3584
    G1250_S_WAIT_TENSORCNT 2
    R4_DS_LOAD_B128 152, 14, 4096
    R4_DS_LOAD_B128 156, 14, 4608
    R4_DS_LOAD_B128 160, 14, 5120
    R4_DS_LOAD_B128 164, 14, 5632
    R4_DS_LOAD_B128 96, 10, 4096
    R4_DS_LOAD_B128 100, 11, 4096
    R4_DS_LOAD_B128 104, 12, 4096
    R4_DS_LOAD_B128 108, 13, 4096
    R4_S_WAIT_DSCNT 8
    R4_S_MOV_B32_LIT 68, 0x800
    R4_S_ADD_CO_U32 77, 88, 68
    R4_S_MOV_B32_LIT 68, 0x800
    R4_S_ADD_CO_U32 78, 16, 68
    R4_S_ADD_CO_CI_U32 79, 17, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    S_BITCMP1 37, 8
    R4_S_CBRANCH_SCC0 .xf2
    G1250_S_WAIT_XCNT 0
    R4_S_ADD_CO_U32 62, 40, 98
    R4_S_ADD_CO_CI_U32 63, 41, R_IMM(0)
    ASYNC_LDS_B128 3, 5, 62, 0
.xf2:
    WMMA_FP8_FP4_BROW 32, 80, 136, 32, 112, 172, 0
    WMMA_FP8_FP4_BROW 40, 80, 144, 40, 112, 173, 0
    WAIT_VA_VDST 2
    G1250_S_WAIT_TENSORCNT 2
    R4_DS_LOAD_B128 120, 14, 6144
    R4_DS_LOAD_B128 124, 14, 6656
    R4_DS_LOAD_B128 128, 14, 7168
    R4_DS_LOAD_B128 132, 14, 7680
    R4_S_WAIT_DSCNT 4
    R4_S_MOV_B32_LIT 68, 0x1000
    R4_S_ADD_CO_U32 77, 88, 68
    R4_S_MOV_B32_LIT 68, 0xc00
    R4_S_ADD_CO_U32 78, 12, 68
    R4_S_ADD_CO_CI_U32 79, 13, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    S_BITCMP1 37, 4
    R4_S_CBRANCH_SCC0 .xf3
    G1250_S_WAIT_XCNT 0
    R4_S_ADD_CO_U32 62, 40, 94
    R4_S_ADD_CO_CI_U32 63, 41, R_IMM(0)
    ASYNC_LDS_B128 2, 5, 62, 0
.xf3:
    WMMA_FP8_FP4_BROW 16, 96, 152, 16, 113, 168, 1
    WMMA_FP8_FP4_BROW 24, 96, 160, 24, 113, 169, 1
    WAIT_VA_VDST 2
    G1250_S_WAIT_TENSORCNT 2
    R4_DS_LOAD_B128 136, 14, 0
    R4_DS_LOAD_B128 140, 14, 512
    R4_DS_LOAD_B128 144, 14, 1024
    R4_DS_LOAD_B128 148, 14, 1536
    WAIT_VA_VDST 2
    R4_DS_LOAD_B128 80, 10, 8192
    R4_DS_LOAD_B128 84, 11, 8192
    R4_DS_LOAD_B128 88, 12, 8192
    R4_DS_LOAD_B128 92, 13, 8192
    R4_S_WAIT_DSCNT 8
    R4_S_MOV_B32_LIT 68, 0x1800
    R4_S_ADD_CO_U32 77, 88, 68
    R4_S_MOV_B32_LIT 68, 0xc00
    R4_S_ADD_CO_U32 78, 16, 68
    R4_S_ADD_CO_CI_U32 79, 17, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    S_BITCMP1 37, 12
    R4_S_CBRANCH_SCC0 .xf4
    G1250_S_WAIT_XCNT 0
    R4_S_ADD_CO_U32 62, 40, 102
    R4_S_ADD_CO_CI_U32 63, 41, R_IMM(0)
    ASYNC_LDS_B128 9, 5, 62, 0
.xf4:
    WMMA_FP8_FP4_BROW 32, 96, 120, 32, 113, 172, 1
    WMMA_FP8_FP4_BROW 40, 96, 128, 40, 113, 173, 1
    WAIT_VA_VDST 2
    G1250_S_WAIT_TENSORCNT 2
    R4_DS_LOAD_B128 152, 14, 2048
    R4_DS_LOAD_B128 156, 14, 2560
    R4_DS_LOAD_B128 160, 14, 3072
    R4_DS_LOAD_B128 164, 14, 3584
    R4_S_WAIT_DSCNT 4
    R4_S_MOV_B32 77, 88
    R4_S_MOV_B32_LIT 68, 0x1000
    R4_S_ADD_CO_U32 78, 12, 68
    R4_S_ADD_CO_CI_U32 79, 13, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    WMMA_FP8_FP4_BROW 16, 80, 136, 16, 114, 170, 0
    WMMA_FP8_FP4_BROW 24, 80, 144, 24, 114, 171, 0
    WAIT_VA_VDST 2
    G1250_S_WAIT_TENSORCNT 2
    R4_DS_LOAD_B128 120, 14, 4096
    R4_DS_LOAD_B128 124, 14, 4608
    R4_DS_LOAD_B128 128, 14, 5120
    R4_DS_LOAD_B128 132, 14, 5632
    WAIT_VA_VDST 2
    R4_DS_LOAD_B128 96, 10, 12288
    R4_DS_LOAD_B128 100, 11, 12288
    R4_DS_LOAD_B128 104, 12, 12288
    R4_DS_LOAD_B128 108, 13, 12288
    R4_S_WAIT_DSCNT 8
    R4_S_MOV_B32_LIT 68, 0x800
    R4_S_ADD_CO_U32 77, 88, 68
    R4_S_MOV_B32_LIT 68, 0x1000
    R4_S_ADD_CO_U32 78, 16, 68
    R4_S_ADD_CO_CI_U32 79, 17, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    WMMA_FP8_FP4_BROW 32, 80, 152, 32, 114, 174, 0
    WMMA_FP8_FP4_BROW 40, 80, 160, 40, 114, 175, 0
    WAIT_VA_VDST 2
    G1250_S_WAIT_TENSORCNT 2
    R4_DS_LOAD_B128 136, 14, 6144
    R4_DS_LOAD_B128 140, 14, 6656
    R4_DS_LOAD_B128 144, 14, 7168
    R4_DS_LOAD_B128 148, 14, 7680
    R4_S_WAIT_DSCNT 4
    R4_S_MOV_B32_LIT 68, 0x1000
    R4_S_ADD_CO_U32 77, 88, 68
    R4_S_MOV_B32_LIT 68, 0x1400
    R4_S_ADD_CO_U32 78, 12, 68
    R4_S_ADD_CO_CI_U32 79, 13, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    WMMA_FP8_FP4_BROW 16, 96, 120, 16, 115, 170, 1
    WMMA_FP8_FP4_BROW 24, 96, 128, 24, 115, 171, 1
    R4_S_WAIT_DSCNT 0
    R4_S_MOV_B32_LIT 68, 0x1800
    R4_S_ADD_CO_U32 77, 88, 68
    R4_S_MOV_B32_LIT 68, 0x1400
    R4_S_ADD_CO_U32 78, 16, 68
    R4_S_ADD_CO_CI_U32 79, 17, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    WMMA_FP8_FP4_BROW 32, 96, 136, 32, 115, 174, 1
    WMMA_FP8_FP4_BROW 40, 96, 144, 40, 115, 175, 1
    R4_S_WAIT_DSCNT 0
    WAIT_VA_VDST 0
    SLICE_NEXT
    R4_S_CMP_LT_U32 42, R_IMM(9)
    R4_S_CBRANCH_SCC1 .slice1
    R4_DS_LOAD_B128 112, 6, 0
    G1250_S_WAIT_TENSORCNT 3
    R4_DS_LOAD_B128 120, 14, 0
    R4_DS_LOAD_B128 124, 14, 512
    R4_DS_LOAD_B128 128, 14, 1024
    R4_DS_LOAD_B128 132, 14, 1536
    R4_DS_LOAD_B128 80, 10, 0
    R4_DS_LOAD_B128 84, 11, 0
    R4_DS_LOAD_B128 88, 12, 0
    R4_DS_LOAD_B128 92, 13, 0
    R4_S_WAIT_LOADCNT 0
    R4_V_PERM_B32 168, R_VSRC(176), R_VSRC(176), 56
    R4_V_PERM_B32 169, R_VSRC(177), R_VSRC(177), 56
    R4_V_PERM_B32 170, R_VSRC(178), R_VSRC(178), 56
    R4_V_PERM_B32 171, R_VSRC(179), R_VSRC(179), 56
    R4_V_PERM_B32 172, R_VSRC(180), R_VSRC(180), 56
    R4_V_PERM_B32 173, R_VSRC(181), R_VSRC(181), 56
    R4_V_PERM_B32 174, R_VSRC(182), R_VSRC(182), 56
    R4_V_PERM_B32 175, R_VSRC(183), R_VSRC(183), 56
    R4_S_WAIT_DSCNT 8
    R4_V_PERM_B32 112, R_VSRC(112), R_VSRC(112), 56
    R4_V_PERM_B32 113, R_VSRC(113), R_VSRC(113), 56
    R4_V_PERM_B32 114, R_VSRC(114), R_VSRC(114), 56
    R4_V_PERM_B32 115, R_VSRC(115), R_VSRC(115), 56
    R4_S_WAIT_DSCNT 0
    R4_S_MOV_B32 77, 88
    R4_S_MOV_B32_LIT 68, 0x800
    R4_S_ADD_CO_U32 78, 12, 68
    R4_S_ADD_CO_CI_U32 79, 13, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    WMMA_FP8_FP4_BROW 16, 80, 120, 16, 112, 168, 0
    WMMA_FP8_FP4_BROW 24, 80, 128, 24, 112, 169, 0
    G1250_S_WAIT_TENSORCNT 3
    R4_DS_LOAD_B128 136, 14, 2048
    R4_DS_LOAD_B128 140, 14, 2560
    R4_DS_LOAD_B128 144, 14, 3072
    R4_DS_LOAD_B128 148, 14, 3584
    G1250_S_WAIT_TENSORCNT 2
    R4_DS_LOAD_B128 152, 14, 4096
    R4_DS_LOAD_B128 156, 14, 4608
    R4_DS_LOAD_B128 160, 14, 5120
    R4_DS_LOAD_B128 164, 14, 5632
    R4_DS_LOAD_B128 96, 10, 4096
    R4_DS_LOAD_B128 100, 11, 4096
    R4_DS_LOAD_B128 104, 12, 4096
    R4_DS_LOAD_B128 108, 13, 4096
    R4_S_WAIT_DSCNT 8
    R4_S_MOV_B32_LIT 68, 0x800
    R4_S_ADD_CO_U32 77, 88, 68
    R4_S_MOV_B32_LIT 68, 0x800
    R4_S_ADD_CO_U32 78, 16, 68
    R4_S_ADD_CO_CI_U32 79, 17, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    WMMA_FP8_FP4_BROW 32, 80, 136, 32, 112, 172, 0
    WMMA_FP8_FP4_BROW 40, 80, 144, 40, 112, 173, 0
    WAIT_VA_VDST 2
    G1250_S_WAIT_TENSORCNT 2
    R4_DS_LOAD_B128 120, 14, 6144
    R4_DS_LOAD_B128 124, 14, 6656
    R4_DS_LOAD_B128 128, 14, 7168
    R4_DS_LOAD_B128 132, 14, 7680
    R4_S_WAIT_DSCNT 4
    R4_S_MOV_B32_LIT 68, 0x1000
    R4_S_ADD_CO_U32 77, 88, 68
    R4_S_MOV_B32_LIT 68, 0xc00
    R4_S_ADD_CO_U32 78, 12, 68
    R4_S_ADD_CO_CI_U32 79, 13, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    WMMA_FP8_FP4_BROW 16, 96, 152, 16, 113, 168, 1
    WMMA_FP8_FP4_BROW 24, 96, 160, 24, 113, 169, 1
    WAIT_VA_VDST 2
    G1250_S_WAIT_TENSORCNT 2
    R4_DS_LOAD_B128 136, 14, 0
    R4_DS_LOAD_B128 140, 14, 512
    R4_DS_LOAD_B128 144, 14, 1024
    R4_DS_LOAD_B128 148, 14, 1536
    WAIT_VA_VDST 2
    R4_DS_LOAD_B128 80, 10, 8192
    R4_DS_LOAD_B128 84, 11, 8192
    R4_DS_LOAD_B128 88, 12, 8192
    R4_DS_LOAD_B128 92, 13, 8192
    R4_S_WAIT_DSCNT 8
    R4_S_MOV_B32_LIT 68, 0x1800
    R4_S_ADD_CO_U32 77, 88, 68
    R4_S_MOV_B32_LIT 68, 0xc00
    R4_S_ADD_CO_U32 78, 16, 68
    R4_S_ADD_CO_CI_U32 79, 17, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    WMMA_FP8_FP4_BROW 32, 96, 120, 32, 113, 172, 1
    WMMA_FP8_FP4_BROW 40, 96, 128, 40, 113, 173, 1
    WAIT_VA_VDST 2
    G1250_S_WAIT_TENSORCNT 2
    R4_DS_LOAD_B128 152, 14, 2048
    R4_DS_LOAD_B128 156, 14, 2560
    R4_DS_LOAD_B128 160, 14, 3072
    R4_DS_LOAD_B128 164, 14, 3584
    R4_S_WAIT_DSCNT 4
    WMMA_FP8_FP4_BROW 16, 80, 136, 16, 114, 170, 0
    WMMA_FP8_FP4_BROW 24, 80, 144, 24, 114, 171, 0
    WAIT_VA_VDST 2
    G1250_S_WAIT_TENSORCNT 1
    R4_DS_LOAD_B128 120, 14, 4096
    R4_DS_LOAD_B128 124, 14, 4608
    R4_DS_LOAD_B128 128, 14, 5120
    R4_DS_LOAD_B128 132, 14, 5632
    WAIT_VA_VDST 2
    R4_DS_LOAD_B128 96, 10, 12288
    R4_DS_LOAD_B128 100, 11, 12288
    R4_DS_LOAD_B128 104, 12, 12288
    R4_DS_LOAD_B128 108, 13, 12288
    R4_S_WAIT_DSCNT 8
    WMMA_FP8_FP4_BROW 32, 80, 152, 32, 114, 174, 0
    WMMA_FP8_FP4_BROW 40, 80, 160, 40, 114, 175, 0
    WAIT_VA_VDST 2
    G1250_S_WAIT_TENSORCNT 0
    R4_DS_LOAD_B128 136, 14, 6144
    R4_DS_LOAD_B128 140, 14, 6656
    R4_DS_LOAD_B128 144, 14, 7168
    R4_DS_LOAD_B128 148, 14, 7680
    R4_S_WAIT_DSCNT 4
    WMMA_FP8_FP4_BROW 16, 96, 120, 16, 115, 170, 1
    WMMA_FP8_FP4_BROW 24, 96, 128, 24, 115, 171, 1
    R4_S_WAIT_DSCNT 0
    WMMA_FP8_FP4_BROW 32, 96, 136, 32, 115, 174, 1
    WMMA_FP8_FP4_BROW 40, 96, 144, 40, 115, 175, 1
    R4_S_WAIT_DSCNT 0
    WAIT_VA_VDST 0
    R4_S_BRANCH .epilogue

; ======== 2 row tile(s)
.slice2:
    R4_DS_LOAD_B128 112, 6, 0
    R4_DS_LOAD_B128 116, 6, 256
    G1250_S_WAIT_TENSORCNT 3
    R4_DS_LOAD_B128 120, 14, 0
    R4_DS_LOAD_B128 124, 14, 512
    R4_DS_LOAD_B128 128, 14, 1024
    R4_DS_LOAD_B128 132, 14, 1536
    R4_DS_LOAD_B128 80, 10, 0
    R4_DS_LOAD_B128 84, 11, 0
    R4_DS_LOAD_B128 88, 12, 0
    R4_DS_LOAD_B128 92, 13, 0
    R4_S_WAIT_LOADCNT 0
    R4_V_PERM_B32 168, R_VSRC(176), R_VSRC(176), 56
    R4_V_PERM_B32 169, R_VSRC(177), R_VSRC(177), 56
    R4_V_PERM_B32 170, R_VSRC(178), R_VSRC(178), 56
    R4_V_PERM_B32 171, R_VSRC(179), R_VSRC(179), 56
    R4_V_PERM_B32 172, R_VSRC(180), R_VSRC(180), 56
    R4_V_PERM_B32 173, R_VSRC(181), R_VSRC(181), 56
    R4_V_PERM_B32 174, R_VSRC(182), R_VSRC(182), 56
    R4_V_PERM_B32 175, R_VSRC(183), R_VSRC(183), 56
    WAIT_VA_VDST 0
    R4_GLOBAL_LOAD_B32 176, 4, 14, 256
    R4_GLOBAL_LOAD_B32 177, 4, 14, 2816
    R4_GLOBAL_LOAD_B32 178, 4, 14, 384
    R4_GLOBAL_LOAD_B32 179, 4, 14, 2944
    R4_GLOBAL_LOAD_B32 180, 4, 18, 256
    R4_GLOBAL_LOAD_B32 181, 4, 18, 2816
    R4_GLOBAL_LOAD_B32 182, 4, 18, 384
    R4_GLOBAL_LOAD_B32 183, 4, 18, 2944
    R4_S_WAIT_DSCNT 8
    R4_V_PERM_B32 112, R_VSRC(112), R_VSRC(112), 56
    R4_V_PERM_B32 113, R_VSRC(113), R_VSRC(113), 56
    R4_V_PERM_B32 114, R_VSRC(114), R_VSRC(114), 56
    R4_V_PERM_B32 115, R_VSRC(115), R_VSRC(115), 56
    R4_V_PERM_B32 116, R_VSRC(116), R_VSRC(116), 56
    R4_V_PERM_B32 117, R_VSRC(117), R_VSRC(117), 56
    R4_V_PERM_B32 118, R_VSRC(118), R_VSRC(118), 56
    R4_V_PERM_B32 119, R_VSRC(119), R_VSRC(119), 56
    R4_S_WAIT_DSCNT 0
    R4_S_MOV_B32 77, 88
    R4_S_MOV_B32_LIT 68, 0x800
    R4_S_ADD_CO_U32 78, 12, 68
    R4_S_ADD_CO_CI_U32 79, 13, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    S_BITCMP1 37, 0
    R4_S_CBRANCH_SCC0 .xf5
    G1250_S_WAIT_XCNT 0
    R4_S_ADD_CO_U32 62, 40, 90
    R4_S_ADD_CO_CI_U32 63, 41, R_IMM(0)
    ASYNC_LDS_B128 1, 5, 62, 0
.xf5:
    WMMA_FP8_FP4_BROW 16, 80, 120, 16, 112, 168, 0
    WMMA_FP8_FP4_BROW 24, 80, 128, 24, 112, 169, 0
    G1250_S_WAIT_TENSORCNT 3
    R4_DS_LOAD_B128 136, 14, 2048
    R4_DS_LOAD_B128 140, 14, 2560
    R4_DS_LOAD_B128 144, 14, 3072
    R4_DS_LOAD_B128 148, 14, 3584
    R4_DS_LOAD_B128 96, 10, 2048
    R4_DS_LOAD_B128 100, 11, 2048
    R4_DS_LOAD_B128 104, 12, 2048
    R4_DS_LOAD_B128 108, 13, 2048
    G1250_S_WAIT_TENSORCNT 2
    R4_DS_LOAD_B128 152, 14, 4096
    R4_DS_LOAD_B128 156, 14, 4608
    R4_DS_LOAD_B128 160, 14, 5120
    R4_DS_LOAD_B128 164, 14, 5632
    R4_S_WAIT_DSCNT 8
    R4_S_MOV_B32_LIT 68, 0x800
    R4_S_ADD_CO_U32 77, 88, 68
    R4_S_MOV_B32_LIT 68, 0x800
    R4_S_ADD_CO_U32 78, 16, 68
    R4_S_ADD_CO_CI_U32 79, 17, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    S_BITCMP1 37, 8
    R4_S_CBRANCH_SCC0 .xf6
    G1250_S_WAIT_XCNT 0
    R4_S_ADD_CO_U32 62, 40, 98
    R4_S_ADD_CO_CI_U32 63, 41, R_IMM(0)
    ASYNC_LDS_B128 3, 5, 62, 0
.xf6:
    WMMA_FP8_FP4_BROW 32, 80, 136, 32, 112, 172, 0
    WMMA_FP8_FP4_BROW 40, 80, 144, 40, 112, 173, 0
    R4_S_WAIT_DSCNT 4
    S_BITCMP1 37, 4
    R4_S_CBRANCH_SCC0 .xf7
    G1250_S_WAIT_XCNT 0
    R4_S_ADD_CO_U32 62, 40, 94
    R4_S_ADD_CO_CI_U32 63, 41, R_IMM(0)
    ASYNC_LDS_B128 2, 5, 62, 0
.xf7:
    WMMA_FP8_FP4_BROW 48, 96, 120, 48, 116, 168, 0
    WMMA_FP8_FP4_BROW 56, 96, 128, 56, 116, 169, 0
    WAIT_VA_VDST 2
    R4_DS_LOAD_B128 80, 10, 4096
    R4_DS_LOAD_B128 84, 11, 4096
    R4_DS_LOAD_B128 88, 12, 4096
    R4_DS_LOAD_B128 92, 13, 4096
    S_BITCMP1 37, 12
    R4_S_CBRANCH_SCC0 .xf8
    G1250_S_WAIT_XCNT 0
    R4_S_ADD_CO_U32 62, 40, 102
    R4_S_ADD_CO_CI_U32 63, 41, R_IMM(0)
    ASYNC_LDS_B128 9, 5, 62, 0
.xf8:
    WMMA_FP8_FP4_BROW 64, 96, 136, 64, 116, 172, 0
    WMMA_FP8_FP4_BROW 72, 96, 144, 72, 116, 173, 0
    WAIT_VA_VDST 2
    G1250_S_WAIT_TENSORCNT 2
    R4_DS_LOAD_B128 120, 14, 6144
    R4_DS_LOAD_B128 124, 14, 6656
    R4_DS_LOAD_B128 128, 14, 7168
    R4_DS_LOAD_B128 132, 14, 7680
    R4_S_WAIT_DSCNT 4
    R4_S_MOV_B32_LIT 68, 0x1000
    R4_S_ADD_CO_U32 77, 88, 68
    R4_S_MOV_B32_LIT 68, 0xc00
    R4_S_ADD_CO_U32 78, 12, 68
    R4_S_ADD_CO_CI_U32 79, 13, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    S_BITCMP1 37, 1
    R4_S_CBRANCH_SCC0 .xf9
    G1250_S_WAIT_XCNT 0
    R4_S_ADD_CO_U32 62, 40, 91
    R4_S_ADD_CO_CI_U32 63, 41, R_IMM(0)
    R4_S_MOV_B32_LIT 68, 0xfffff800
    R4_S_ADD_CO_U32 62, 62, 68
    R4_S_ADD_CO_CI_U32 63, 63, R_NEG(1)
    ASYNC_LDS_B128 1, 5, 62, 2048
.xf9:
    WMMA_FP8_FP4_BROW 16, 80, 152, 16, 113, 168, 1
    WMMA_FP8_FP4_BROW 24, 80, 160, 24, 113, 169, 1
    WAIT_VA_VDST 2
    R4_DS_LOAD_B128 96, 10, 6144
    R4_DS_LOAD_B128 100, 11, 6144
    R4_DS_LOAD_B128 104, 12, 6144
    R4_DS_LOAD_B128 108, 13, 6144
    WAIT_VA_VDST 2
    G1250_S_WAIT_TENSORCNT 2
    R4_DS_LOAD_B128 136, 14, 0
    R4_DS_LOAD_B128 140, 14, 512
    R4_DS_LOAD_B128 144, 14, 1024
    R4_DS_LOAD_B128 148, 14, 1536
    R4_S_WAIT_DSCNT 8
    R4_S_MOV_B32_LIT 68, 0x1800
    R4_S_ADD_CO_U32 77, 88, 68
    R4_S_MOV_B32_LIT 68, 0xc00
    R4_S_ADD_CO_U32 78, 16, 68
    R4_S_ADD_CO_CI_U32 79, 17, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    S_BITCMP1 37, 9
    R4_S_CBRANCH_SCC0 .xf10
    G1250_S_WAIT_XCNT 0
    R4_S_ADD_CO_U32 62, 40, 99
    R4_S_ADD_CO_CI_U32 63, 41, R_IMM(0)
    R4_S_MOV_B32_LIT 68, 0xfffff800
    R4_S_ADD_CO_U32 62, 62, 68
    R4_S_ADD_CO_CI_U32 63, 63, R_NEG(1)
    ASYNC_LDS_B128 3, 5, 62, 2048
.xf10:
    WMMA_FP8_FP4_BROW 32, 80, 120, 32, 113, 172, 1
    WMMA_FP8_FP4_BROW 40, 80, 128, 40, 113, 173, 1
    R4_S_WAIT_DSCNT 4
    S_BITCMP1 37, 5
    R4_S_CBRANCH_SCC0 .xf11
    G1250_S_WAIT_XCNT 0
    R4_S_ADD_CO_U32 62, 40, 95
    R4_S_ADD_CO_CI_U32 63, 41, R_IMM(0)
    R4_S_MOV_B32_LIT 68, 0xfffff800
    R4_S_ADD_CO_U32 62, 62, 68
    R4_S_ADD_CO_CI_U32 63, 63, R_NEG(1)
    ASYNC_LDS_B128 2, 5, 62, 2048
.xf11:
    WMMA_FP8_FP4_BROW 48, 96, 152, 48, 117, 168, 1
    WMMA_FP8_FP4_BROW 56, 96, 160, 56, 117, 169, 1
    WAIT_VA_VDST 2
    R4_DS_LOAD_B128 80, 10, 8192
    R4_DS_LOAD_B128 84, 11, 8192
    R4_DS_LOAD_B128 88, 12, 8192
    R4_DS_LOAD_B128 92, 13, 8192
    S_BITCMP1 37, 13
    R4_S_CBRANCH_SCC0 .xf12
    G1250_S_WAIT_XCNT 0
    R4_S_ADD_CO_U32 62, 40, 103
    R4_S_ADD_CO_CI_U32 63, 41, R_IMM(0)
    R4_S_MOV_B32_LIT 68, 0xfffff800
    R4_S_ADD_CO_U32 62, 62, 68
    R4_S_ADD_CO_CI_U32 63, 63, R_NEG(1)
    ASYNC_LDS_B128 9, 5, 62, 2048
.xf12:
    WMMA_FP8_FP4_BROW 64, 96, 120, 64, 117, 172, 1
    WMMA_FP8_FP4_BROW 72, 96, 128, 72, 117, 173, 1
    WAIT_VA_VDST 2
    G1250_S_WAIT_TENSORCNT 2
    R4_DS_LOAD_B128 152, 14, 2048
    R4_DS_LOAD_B128 156, 14, 2560
    R4_DS_LOAD_B128 160, 14, 3072
    R4_DS_LOAD_B128 164, 14, 3584
    R4_S_WAIT_DSCNT 4
    R4_S_MOV_B32 77, 88
    R4_S_MOV_B32_LIT 68, 0x1000
    R4_S_ADD_CO_U32 78, 12, 68
    R4_S_ADD_CO_CI_U32 79, 13, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    WMMA_FP8_FP4_BROW 16, 80, 136, 16, 114, 170, 0
    WMMA_FP8_FP4_BROW 24, 80, 144, 24, 114, 171, 0
    WAIT_VA_VDST 2
    R4_DS_LOAD_B128 96, 10, 10240
    R4_DS_LOAD_B128 100, 11, 10240
    R4_DS_LOAD_B128 104, 12, 10240
    R4_DS_LOAD_B128 108, 13, 10240
    WAIT_VA_VDST 2
    G1250_S_WAIT_TENSORCNT 2
    R4_DS_LOAD_B128 120, 14, 4096
    R4_DS_LOAD_B128 124, 14, 4608
    R4_DS_LOAD_B128 128, 14, 5120
    R4_DS_LOAD_B128 132, 14, 5632
    R4_S_WAIT_DSCNT 8
    R4_S_MOV_B32_LIT 68, 0x800
    R4_S_ADD_CO_U32 77, 88, 68
    R4_S_MOV_B32_LIT 68, 0x1000
    R4_S_ADD_CO_U32 78, 16, 68
    R4_S_ADD_CO_CI_U32 79, 17, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    WMMA_FP8_FP4_BROW 32, 80, 152, 32, 114, 174, 0
    WMMA_FP8_FP4_BROW 40, 80, 160, 40, 114, 175, 0
    R4_S_WAIT_DSCNT 4
    WMMA_FP8_FP4_BROW 48, 96, 136, 48, 118, 170, 0
    WMMA_FP8_FP4_BROW 56, 96, 144, 56, 118, 171, 0
    WAIT_VA_VDST 2
    R4_DS_LOAD_B128 80, 10, 12288
    R4_DS_LOAD_B128 84, 11, 12288
    R4_DS_LOAD_B128 88, 12, 12288
    R4_DS_LOAD_B128 92, 13, 12288
    WMMA_FP8_FP4_BROW 64, 96, 152, 64, 118, 174, 0
    WMMA_FP8_FP4_BROW 72, 96, 160, 72, 118, 175, 0
    WAIT_VA_VDST 2
    G1250_S_WAIT_TENSORCNT 2
    R4_DS_LOAD_B128 136, 14, 6144
    R4_DS_LOAD_B128 140, 14, 6656
    R4_DS_LOAD_B128 144, 14, 7168
    R4_DS_LOAD_B128 148, 14, 7680
    R4_S_WAIT_DSCNT 4
    R4_S_MOV_B32_LIT 68, 0x1000
    R4_S_ADD_CO_U32 77, 88, 68
    R4_S_MOV_B32_LIT 68, 0x1400
    R4_S_ADD_CO_U32 78, 12, 68
    R4_S_ADD_CO_CI_U32 79, 13, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    WMMA_FP8_FP4_BROW 16, 80, 120, 16, 115, 170, 1
    WMMA_FP8_FP4_BROW 24, 80, 128, 24, 115, 171, 1
    WAIT_VA_VDST 2
    R4_DS_LOAD_B128 96, 10, 14336
    R4_DS_LOAD_B128 100, 11, 14336
    R4_DS_LOAD_B128 104, 12, 14336
    R4_DS_LOAD_B128 108, 13, 14336
    R4_S_WAIT_DSCNT 4
    R4_S_MOV_B32_LIT 68, 0x1800
    R4_S_ADD_CO_U32 77, 88, 68
    R4_S_MOV_B32_LIT 68, 0x1400
    R4_S_ADD_CO_U32 78, 16, 68
    R4_S_ADD_CO_CI_U32 79, 17, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    WMMA_FP8_FP4_BROW 32, 80, 136, 32, 115, 174, 1
    WMMA_FP8_FP4_BROW 40, 80, 144, 40, 115, 175, 1
    R4_S_WAIT_DSCNT 0
    WMMA_FP8_FP4_BROW 48, 96, 120, 48, 119, 170, 1
    WMMA_FP8_FP4_BROW 56, 96, 128, 56, 119, 171, 1
    WMMA_FP8_FP4_BROW 64, 96, 136, 64, 119, 174, 1
    WMMA_FP8_FP4_BROW 72, 96, 144, 72, 119, 175, 1
    R4_S_WAIT_DSCNT 0
    WAIT_VA_VDST 0
    SLICE_NEXT
    R4_S_CMP_LT_U32 42, R_IMM(9)
    R4_S_CBRANCH_SCC1 .slice2
    R4_DS_LOAD_B128 112, 6, 0
    R4_DS_LOAD_B128 116, 6, 256
    G1250_S_WAIT_TENSORCNT 3
    R4_DS_LOAD_B128 120, 14, 0
    R4_DS_LOAD_B128 124, 14, 512
    R4_DS_LOAD_B128 128, 14, 1024
    R4_DS_LOAD_B128 132, 14, 1536
    R4_DS_LOAD_B128 80, 10, 0
    R4_DS_LOAD_B128 84, 11, 0
    R4_DS_LOAD_B128 88, 12, 0
    R4_DS_LOAD_B128 92, 13, 0
    R4_S_WAIT_LOADCNT 0
    R4_V_PERM_B32 168, R_VSRC(176), R_VSRC(176), 56
    R4_V_PERM_B32 169, R_VSRC(177), R_VSRC(177), 56
    R4_V_PERM_B32 170, R_VSRC(178), R_VSRC(178), 56
    R4_V_PERM_B32 171, R_VSRC(179), R_VSRC(179), 56
    R4_V_PERM_B32 172, R_VSRC(180), R_VSRC(180), 56
    R4_V_PERM_B32 173, R_VSRC(181), R_VSRC(181), 56
    R4_V_PERM_B32 174, R_VSRC(182), R_VSRC(182), 56
    R4_V_PERM_B32 175, R_VSRC(183), R_VSRC(183), 56
    R4_S_WAIT_DSCNT 8
    R4_V_PERM_B32 112, R_VSRC(112), R_VSRC(112), 56
    R4_V_PERM_B32 113, R_VSRC(113), R_VSRC(113), 56
    R4_V_PERM_B32 114, R_VSRC(114), R_VSRC(114), 56
    R4_V_PERM_B32 115, R_VSRC(115), R_VSRC(115), 56
    R4_V_PERM_B32 116, R_VSRC(116), R_VSRC(116), 56
    R4_V_PERM_B32 117, R_VSRC(117), R_VSRC(117), 56
    R4_V_PERM_B32 118, R_VSRC(118), R_VSRC(118), 56
    R4_V_PERM_B32 119, R_VSRC(119), R_VSRC(119), 56
    R4_S_WAIT_DSCNT 0
    R4_S_MOV_B32 77, 88
    R4_S_MOV_B32_LIT 68, 0x800
    R4_S_ADD_CO_U32 78, 12, 68
    R4_S_ADD_CO_CI_U32 79, 13, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    WMMA_FP8_FP4_BROW 16, 80, 120, 16, 112, 168, 0
    WMMA_FP8_FP4_BROW 24, 80, 128, 24, 112, 169, 0
    G1250_S_WAIT_TENSORCNT 3
    R4_DS_LOAD_B128 136, 14, 2048
    R4_DS_LOAD_B128 140, 14, 2560
    R4_DS_LOAD_B128 144, 14, 3072
    R4_DS_LOAD_B128 148, 14, 3584
    R4_DS_LOAD_B128 96, 10, 2048
    R4_DS_LOAD_B128 100, 11, 2048
    R4_DS_LOAD_B128 104, 12, 2048
    R4_DS_LOAD_B128 108, 13, 2048
    G1250_S_WAIT_TENSORCNT 2
    R4_DS_LOAD_B128 152, 14, 4096
    R4_DS_LOAD_B128 156, 14, 4608
    R4_DS_LOAD_B128 160, 14, 5120
    R4_DS_LOAD_B128 164, 14, 5632
    R4_S_WAIT_DSCNT 8
    R4_S_MOV_B32_LIT 68, 0x800
    R4_S_ADD_CO_U32 77, 88, 68
    R4_S_MOV_B32_LIT 68, 0x800
    R4_S_ADD_CO_U32 78, 16, 68
    R4_S_ADD_CO_CI_U32 79, 17, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    WMMA_FP8_FP4_BROW 32, 80, 136, 32, 112, 172, 0
    WMMA_FP8_FP4_BROW 40, 80, 144, 40, 112, 173, 0
    R4_S_WAIT_DSCNT 4
    WMMA_FP8_FP4_BROW 48, 96, 120, 48, 116, 168, 0
    WMMA_FP8_FP4_BROW 56, 96, 128, 56, 116, 169, 0
    WAIT_VA_VDST 2
    R4_DS_LOAD_B128 80, 10, 4096
    R4_DS_LOAD_B128 84, 11, 4096
    R4_DS_LOAD_B128 88, 12, 4096
    R4_DS_LOAD_B128 92, 13, 4096
    WMMA_FP8_FP4_BROW 64, 96, 136, 64, 116, 172, 0
    WMMA_FP8_FP4_BROW 72, 96, 144, 72, 116, 173, 0
    WAIT_VA_VDST 2
    G1250_S_WAIT_TENSORCNT 2
    R4_DS_LOAD_B128 120, 14, 6144
    R4_DS_LOAD_B128 124, 14, 6656
    R4_DS_LOAD_B128 128, 14, 7168
    R4_DS_LOAD_B128 132, 14, 7680
    R4_S_WAIT_DSCNT 4
    R4_S_MOV_B32_LIT 68, 0x1000
    R4_S_ADD_CO_U32 77, 88, 68
    R4_S_MOV_B32_LIT 68, 0xc00
    R4_S_ADD_CO_U32 78, 12, 68
    R4_S_ADD_CO_CI_U32 79, 13, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    WMMA_FP8_FP4_BROW 16, 80, 152, 16, 113, 168, 1
    WMMA_FP8_FP4_BROW 24, 80, 160, 24, 113, 169, 1
    WAIT_VA_VDST 2
    R4_DS_LOAD_B128 96, 10, 6144
    R4_DS_LOAD_B128 100, 11, 6144
    R4_DS_LOAD_B128 104, 12, 6144
    R4_DS_LOAD_B128 108, 13, 6144
    WAIT_VA_VDST 2
    G1250_S_WAIT_TENSORCNT 2
    R4_DS_LOAD_B128 136, 14, 0
    R4_DS_LOAD_B128 140, 14, 512
    R4_DS_LOAD_B128 144, 14, 1024
    R4_DS_LOAD_B128 148, 14, 1536
    R4_S_WAIT_DSCNT 8
    R4_S_MOV_B32_LIT 68, 0x1800
    R4_S_ADD_CO_U32 77, 88, 68
    R4_S_MOV_B32_LIT 68, 0xc00
    R4_S_ADD_CO_U32 78, 16, 68
    R4_S_ADD_CO_CI_U32 79, 17, R_IMM(0)
    R4_S_OR_B32 79, 79, 61
    G1250_TENSOR_LOAD_TO_LDS 76, 80, 0x10
    R4_V_NOP
    WMMA_FP8_FP4_BROW 32, 80, 120, 32, 113, 172, 1
    WMMA_FP8_FP4_BROW 40, 80, 128, 40, 113, 173, 1
    R4_S_WAIT_DSCNT 4
    WMMA_FP8_FP4_BROW 48, 96, 152, 48, 117, 168, 1
    WMMA_FP8_FP4_BROW 56, 96, 160, 56, 117, 169, 1
    WAIT_VA_VDST 2
    R4_DS_LOAD_B128 80, 10, 8192
    R4_DS_LOAD_B128 84, 11, 8192
    R4_DS_LOAD_B128 88, 12, 8192
    R4_DS_LOAD_B128 92, 13, 8192
    WMMA_FP8_FP4_BROW 64, 96, 120, 64, 117, 172, 1
    WMMA_FP8_FP4_BROW 72, 96, 128, 72, 117, 173, 1
    WAIT_VA_VDST 2
    G1250_S_WAIT_TENSORCNT 2
    R4_DS_LOAD_B128 152, 14, 2048
    R4_DS_LOAD_B128 156, 14, 2560
    R4_DS_LOAD_B128 160, 14, 3072
    R4_DS_LOAD_B128 164, 14, 3584
    R4_S_WAIT_DSCNT 4
    WMMA_FP8_FP4_BROW 16, 80, 136, 16, 114, 170, 0
    WMMA_FP8_FP4_BROW 24, 80, 144, 24, 114, 171, 0
    WAIT_VA_VDST 2
    R4_DS_LOAD_B128 96, 10, 10240
    R4_DS_LOAD_B128 100, 11, 10240
    R4_DS_LOAD_B128 104, 12, 10240
    R4_DS_LOAD_B128 108, 13, 10240
    WAIT_VA_VDST 2
    G1250_S_WAIT_TENSORCNT 1
    R4_DS_LOAD_B128 120, 14, 4096
    R4_DS_LOAD_B128 124, 14, 4608
    R4_DS_LOAD_B128 128, 14, 5120
    R4_DS_LOAD_B128 132, 14, 5632
    R4_S_WAIT_DSCNT 8
    WMMA_FP8_FP4_BROW 32, 80, 152, 32, 114, 174, 0
    WMMA_FP8_FP4_BROW 40, 80, 160, 40, 114, 175, 0
    R4_S_WAIT_DSCNT 4
    WMMA_FP8_FP4_BROW 48, 96, 136, 48, 118, 170, 0
    WMMA_FP8_FP4_BROW 56, 96, 144, 56, 118, 171, 0
    WAIT_VA_VDST 2
    R4_DS_LOAD_B128 80, 10, 12288
    R4_DS_LOAD_B128 84, 11, 12288
    R4_DS_LOAD_B128 88, 12, 12288
    R4_DS_LOAD_B128 92, 13, 12288
    WMMA_FP8_FP4_BROW 64, 96, 152, 64, 118, 174, 0
    WMMA_FP8_FP4_BROW 72, 96, 160, 72, 118, 175, 0
    WAIT_VA_VDST 2
    G1250_S_WAIT_TENSORCNT 0
    R4_DS_LOAD_B128 136, 14, 6144
    R4_DS_LOAD_B128 140, 14, 6656
    R4_DS_LOAD_B128 144, 14, 7168
    R4_DS_LOAD_B128 148, 14, 7680
    R4_S_WAIT_DSCNT 4
    WMMA_FP8_FP4_BROW 16, 80, 120, 16, 115, 170, 1
    WMMA_FP8_FP4_BROW 24, 80, 128, 24, 115, 171, 1
    WAIT_VA_VDST 2
    R4_DS_LOAD_B128 96, 10, 14336
    R4_DS_LOAD_B128 100, 11, 14336
    R4_DS_LOAD_B128 104, 12, 14336
    R4_DS_LOAD_B128 108, 13, 14336
    R4_S_WAIT_DSCNT 4
    WMMA_FP8_FP4_BROW 32, 80, 136, 32, 115, 174, 1
    WMMA_FP8_FP4_BROW 40, 80, 144, 40, 115, 175, 1
    R4_S_WAIT_DSCNT 0
    WMMA_FP8_FP4_BROW 48, 96, 120, 48, 119, 170, 1
    WMMA_FP8_FP4_BROW 56, 96, 128, 56, 119, 171, 1
    WMMA_FP8_FP4_BROW 64, 96, 136, 64, 119, 174, 1
    WMMA_FP8_FP4_BROW 72, 96, 144, 72, 119, 175, 1
    R4_S_WAIT_DSCNT 0
    WAIT_VA_VDST 0
%define V_ACC0_G GU_V_ACC
%define V_ACC1_G (GU_V_ACC + 8)
%define V_ACC0_U (GU_V_ACC + 16)
%define V_ACC1_U (GU_V_ACC + 24)
%define E            GU_V_X
%define E_B0         (E + 0)
%define E_B1         (E + 8)
%define E_C          (E + 16)
%define E_DA         (E + 24)
%define E_SA         (E + 32)
%define E_T          (E + 40)
%define E_ZERO       (E + 50)
%define E_PADSC      (E + 51)
%define E_PADOFF     (E + 52)
.epilogue:
    G1250_S_WAIT_TENSORCNT 0
    R4_V_AND_B32_E32     1, R_IMM(15), 0        ; v1 = lane & 15
    R4_V_LSHRREV_B32_E32 2, R_IMM(4), 0         ; v2 = lane >> 4
    R4_V_LSHLREV_B32_E32 6, R_IMM(2), 1
    R4_S_MOV_B32         62, R_IMM(0)           ; row tile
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
    R4_S_MOV_B32         59, 48
    R4_S_MOV_B32         60, 52
    R4_S_MOV_B32         58, R_IMM(0)           ; first weight lane
.tile_out:
    R4_S_CMP_EQ_U32      59, R_IMM(0)
    R4_S_CBRANCH_SCC1    .pad_done
    R4_V_LSHLREV_B32_E32 (E_T + 8), R_IMM(3), 2

    %assign _i 0
    %rep 8
        %if EXIT_ROWS == 1 && _i > 0
            R4_S_CMP_LT_U32      R_IMM(_i), 59
            R4_S_CBRANCH_SCC0    .stores
        %endif
        R4_S_ADD_CO_U32      77, 58, R_IMM(_i)
        GR_READLANE          76, 7, 77
        R4_S_ADD_CO_U32      77, 77, R_IMM(8)
        GR_READLANE          77, 7, 77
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
    G1250_S_WAIT_XCNT    0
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
    R4_S_ADD_CO_U32      62, 62, R_IMM(1)
    R4_S_CMP_LT_U32      62, 36
    R4_S_CBRANCH_SCC0    .exit
    G1250_S_WAIT_ALU_VM_VSRC0                   ; the stores have read their VGPRs
    G1250_S_WAIT_XCNT    0
    %assign _r 1
    %rep GU_RT - 1                              ; the next row tile moves down to the place of the first
        R4_S_CMP_EQ_U32  62, R_IMM(_r)
        R4_S_CBRANCH_SCC0 .not_%[_r]
        R4_S_MOV_B32     59, (48 + _r)
        R4_S_MOV_B32     60, (52 + _r)
        R4_S_MOV_B32     58, R_IMM(16 * (_r & 1))
        %if _r == 2
        R4_V_MOV_B32_E32 7, R_VSRC(8)
        %endif
        %assign _i 0
        %rep 32
            R4_V_MOV_B32_E32 (GU_V_ACC + _i), R_VSRC(GU_V_ACC + 32 * _r + _i)
            %assign _i _i + 1
        %endrep
        R4_S_BRANCH      .tile_out
.not_%[_r]:
        %assign _r _r + 1
    %endrep

.exit:
    R4_S_WAIT_STORECNT   0
    G1250_S_SENDMSG_DEALLOC_VGPRS
    R4_S_ENDPGM
_gr_end:
