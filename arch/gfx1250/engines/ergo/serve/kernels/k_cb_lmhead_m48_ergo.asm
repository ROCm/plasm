; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; LM head for up to BM rows: C[M, 65536] = A[M, 8192] * B[65536, 8192]^T, BF16 inputs, F32 result.
; The products are added in K order in blocks of 32, like k_cb_gemm_bf16_m64_n64_ab.
;
; Kernarg (32 B), the start of k_cb_gemm_bf16_m64_n64_ab's:
;   +0x00 u64 C   f32[M, 65536]
;   +0x08 u64 A   bf16[M, 8192]
;   +0x10 u64 B   bf16[65536, 8192]
;   +0x18 u32 M   1..BM
; Launch: block 64, grid 512 workgroups, LDS_BYTES of LDS, 232 VGPRs (BM 48)
;
; Two waves with 64 columns each share the rows of A. TDM loads fill a ring of NST LDS stages of 64 K
; elements: BM rows of A (each wave loads half of the M rows), then the 64 rows of B of either wave,
; each row 128 B with 16 B of padding. A stage is read as two blocks of 32 K elements into two register
; sets, the next block while the matrix instructions work on the current one. One barrier a stage: both
; waves have read the stage that is refilled next, and all rows of the following one are there.
; Operand layout: lane 16 h + r holds bytes 32h .. 32h+31 of row r's block. Result: lane 16 h + n,
; register i = row 8h + i, column n.
bits 64
%include "gfx1250_ext.inc"

%ifndef BM
%define BM              48
%endif
%ifndef NST
%define NST             5
%endif
%define NK              128                         ; stages in K = 8192
%define BMT             (BM / 16)
%define A_BYTES         (BM * 144)
%define B_BYTES         (64 * 144)
%define STAGE_BYTES     (A_BYTES + 2 * B_BYTES)
%define LDS_BYTES       (NST * STAGE_BYTES)
%define NFRAG           (BMT + 4)                   ; 16-row fragments of a block
%define SET_REGS        (8 * NFRAG)
%define ROW_LOG2        18                          ; bytes of a C row
%if LDS_BYTES * 2 > 327680
%error "two workgroups must fit in the LDS of a CU"
%endif

%define WAIT_VA         G1250_S_WAIT_ALU 0x019f     ; va_vdst(0) va_sdst(0)

%define V_ADDR          4                           ; [A, B][NST] LDS address of the lane in each stage
%define V_T             (V_ADDR + 2 * NST)
%define V_H8            (V_T + 1)                   ; 8 h
%define V_LOFF          (V_T + 2)                   ; 8 h rows + column n
%define V_SET           24                          ; [2 sets][NFRAG][8]
%define V_ACC           (V_SET + 2 * SET_REGS)      ; [BMT][4 column fragments][8]
%define N_VGPR          (V_ACC + 32 * BMT)
%if N_VGPR > 256
%error "BM too large for two register sets"
%endif

%define S_LA            12                          ; LDS address of the wave's rows of A in stage 0
%define S_LB            13                          ; ... of its rows of B
%define S_NA            14                          ; rows of A the wave loads
%define S_WAVE          15
%define S_DA            32                          ; TDM descriptors: s32:35 / s40:47 for A,
%define S_DB            36                          ; s36:39 / s64:71 for B
%define S_ROWP          24                          ; [8 * BMT] pairs: C row pointers (after the K loop)
%define S_MASK          72                          ; [8 * BMT] lanes whose row is < M

%macro DESC 4 ; pointer descriptor, shape descriptor, pointer, SGPR with the number of rows
    R4_S_MOV_B32         %1, R_IMM(1)
    R4_S_MOV_B32         (%1 + 2), %3
    R4_S_AND_B32         (%1 + 3), (%3 + 1), 51
    R4_S_OR_B32          (%1 + 3), (%1 + 3), 52
    R4_S_MOV_B32_LIT     %2, 0x07100000
    R4_S_MOV_B32_LIT     (%2 + 1), (128 << 16)
    R4_S_LSHL_B32        (%2 + 2), %4, R_IMM(16)
    R4_S_MOV_B32_LIT     (%2 + 3), (128 << 16)
    R4_S_MOV_B32         (%2 + 4), %4
    R4_S_MOV_B32_LIT     (%2 + 5), 16384
    R4_S_MOV_B32         (%2 + 6), R_IMM(0)
    R4_S_MOV_B32         (%2 + 7), R_IMM(0)
%endmacro

%macro FILL 1 ; stage of the ring: the next 64 K elements of both operands
    R4_S_MOV_B32_LIT     20, (%1) * STAGE_BYTES
    R4_S_ADD_CO_U32      S_DA + 1, S_LA, 20
    R4_S_ADD_CO_U32      S_DB + 1, S_LB, 20
    G1250_TENSOR_LOAD_TO_LDS S_DA, 40
    G1250_TENSOR_LOAD_TO_LDS S_DB, 64
    R4_S_ADD_CO_U32      S_DA + 2, S_DA + 2, 51
    R4_S_ADD_CO_CI_U32   S_DA + 3, S_DA + 3, R_IMM(0)
    R4_S_ADD_CO_U32      S_DB + 2, S_DB + 2, 51
    R4_S_ADD_CO_CI_U32   S_DB + 3, S_DB + 3, R_IMM(0)
%endmacro

%macro READ 3 ; register set, stage of the ring, block of the stage
    %assign _f 0
    %rep NFRAG
    %assign _b (_f >= BMT)                          ; fragments of A, then of B
    %assign _o 2304 * (_f - _b * BMT) + 64 * (%3)
    R4_DS_LOAD_B128      V_SET + (%1) * SET_REGS + 8 * _f, V_ADDR + _b * NST + (%2), _o
    R4_DS_LOAD_B128      V_SET + (%1) * SET_REGS + 8 * _f + 4, V_ADDR + _b * NST + (%2), _o + 16
    %assign _f _f + 1
    %endrep
%endmacro

%macro DOT 1 ; register set
    %assign _c 0
    %rep 4
    %assign _r 0
    %rep BMT
    %assign _d V_ACC + 8 * (4 * _r + _c)
    G1250_V_WMMA_F32_16X16X32_BF16 _d, V_SET + (%1) * SET_REGS + 8 * _r, V_SET + (%1) * SET_REGS + 8 * (BMT + _c), _d
    %assign _r _r + 1
    %endrep
    %assign _c _c + 1
    %endrep
%endmacro

; One stage; block 0 is in set 0 or on its way. %1 = its place in the ring, %2 = TDM loads that may be
; outstanding once the next stage is complete (-1: this is the last stage), %3 = refill the stage.
%macro STAGE 3
    WAIT_VA
    READ                 1, %1, 1
    R4_S_WAIT_DSCNT      2 * NFRAG
    DOT                  0
    R4_S_WAIT_DSCNT      0
%if %2 >= 0
    G1250_S_WAIT_TENSORCNT %2
    R4_S_BARRIER
%if %3
    FILL                 %1
%endif
    WAIT_VA
    READ                 0, ((%1) + 1) % NST, 0
%endif
    DOT                  1
%endmacro

GFX1250_KERNEL_DESC 256, 32, LDS_BYTES, N_VGPR, 0, 0x80
times (256 - 64) db 0

    R4_S_LOAD_B256       4, 0, 0                    ; s4:5 C, s6:7 A, s8:9 B, s10 M
    R4_S_MOV_B32_LIT     3, 0x3FF
    R4_V_AND_B32_E32     0, 3, 0
    R4_V_LSHRREV_B32_E32 V_T, R_IMM(5), 0
    G1250_V_READFIRSTLANE_B32 S_WAVE, R_VSRC(V_T)
    R4_V_AND_B32_E32     0, R_IMM(31), 0
    R4_V_LSHRREV_B32_E32 2, R_IMM(4), 0             ; h
    R4_V_AND_B32_E32     1, R_IMM(15), 0            ; r
    R4_S_MOV_B32_LIT     20, 144
    R4_V_MUL_LO_U32      1, R_VSRC(1), 20
    R4_V_LSHLREV_B32_E32 3, R_IMM(5), 2
    R4_V_ADD_NC_U32_E32  V_ADDR, R_VSRC(1), 3       ; 144 r + 32 h
    WAIT_VA
    R4_S_LSHL_B32        2, S_TTMP9, R_IMM(1)
    R4_S_ADD_CO_U32      2, 2, S_WAVE               ; column tile
    R4_S_MOV_B32_LIT     S_LB, B_BYTES
    R4_S_MUL_I32         S_LB, S_LB, S_WAVE
    R4_S_MOV_B32_LIT     20, A_BYTES
    R4_S_ADD_CO_U32      S_LB, S_LB, 20
    R4_V_ADD_NC_U32_E32  V_ADDR + NST, S_LB, V_ADDR
    %assign _s 1
    %rep NST - 1
    R4_S_MOV_B32_LIT     20, _s * STAGE_BYTES
    R4_V_ADD_NC_U32_E32  V_ADDR + _s, 20, V_ADDR
    R4_V_ADD_NC_U32_E32  V_ADDR + NST + _s, 20, V_ADDR + NST
    %assign _s _s + 1
    %endrep
    R4_S_WAIT_KMCNT      0

    ; wave 0 loads the first S_NA rows of A, wave 1 the last: for an odd M both load the middle one
    R4_S_ADD_CO_U32      S_NA, 10, R_IMM(1)
    R4_S_LSHR_B32        S_NA, S_NA, R_IMM(1)
    R4_S_SUB_CO_U32      20, 10, S_NA
    R4_S_MUL_I32         20, 20, S_WAVE             ; first row
    R4_S_MOV_B32_LIT     21, 144
    R4_S_MUL_I32         S_LA, 20, 21
    R4_S_LSHL_B32        20, 20, R_IMM(14)
    R4_S_ADD_CO_U32      6, 6, 20
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_LSHL_B32        20, 2, R_IMM(20)           ; 64 rows of 16384 B, low half
    R4_S_LSHR_B32        21, 2, R_IMM(12)
    R4_S_ADD_CO_U32      8, 8, 20
    R4_S_ADD_CO_CI_U32   9, 9, 21
    R4_S_MOV_B32_LIT     51, 0x01FFFFFF
    R4_S_MOV_B32_LIT     52, 0x80000000
    R4_S_MOV_B32         22, R_IMM(64)
    DESC                 S_DA, 40, 6, S_NA
    DESC                 S_DB, 64, 8, 22
    R4_S_MOV_B32_LIT     51, 128
    %assign _s 0
    %rep NST
    FILL                 _s
    %assign _s _s + 1
    %endrep
    %assign _i 0
    %rep 32 * BMT
    R4_V_MOV_B32_E32     V_ACC + _i, R_IMM(0)
    %assign _i _i + 1
    %endrep
    G1250_S_WAIT_TENSORCNT 2 * (NST - 1)
    R4_S_BARRIER
    WAIT_VA
    READ                 0, 0, 0

    ; NK - NST stages refill their place in the ring, the last NST do not
    R4_S_MOV_B32         23, R_IMM((NK - NST) / NST)
.loop:
    %assign _s 0
    %rep NST
    STAGE                _s, 2 * (NST - 2), 1
    %assign _s _s + 1
    %endrep
    R4_S_SUB_CO_U32      23, 23, R_IMM(1)
    R4_S_CMP_EQ_U32      23, R_IMM(0)
    R4_S_CBRANCH_SCC0    .loop
    %assign _s 0
    %rep (NK - NST) % NST
    STAGE                _s, 2 * (NST - 2), 1
    %assign _s _s + 1
    %endrep
    %assign _i 0
    %rep NST - 1
    STAGE                _s % NST, 2 * (NST - 2 - _i), 0
    %assign _s _s + 1
    %assign _i _i + 1
    %endrep
    STAGE                _s % NST, -1, 0

    ; store the rows < M
    R4_V_LSHLREV_B32_E32 V_H8, R_IMM(3), 2
    R4_V_LSHLREV_B32_E32 V_LOFF, R_IMM(ROW_LOG2), V_H8
    R4_V_AND_B32_E32     V_T, R_IMM(15), 0
    R4_V_LSHLREV_B32_E32 V_T, R_IMM(2), V_T
    R4_V_ADD_NC_U32_E32  V_LOFF, R_VSRC(V_LOFF), V_T
    R4_S_LSHL_B32        20, 2, R_IMM(8)            ; 64 columns
    R4_S_ADD_CO_U32      4, 4, 20
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    %assign _i 0
    %rep 8 * BMT
    %assign _row 16 * (_i / 8) + _i % 8
    R4_S_MOV_B32_LIT     20, _row << ROW_LOG2
    R4_S_ADD_CO_U32      S_ROWP + 2 * _i, 4, 20
    R4_S_ADD_CO_CI_U32   S_ROWP + 2 * _i + 1, 5, R_IMM(0)
    R4_V_ADD_NC_U32_E32  V_T, R_IMM(_row), V_H8
    G1250_V_CMP_GT_U32_E64 S_MASK + _i, 10, R_VSRC(V_T)
    %assign _i _i + 1
    %endrep
    WAIT_VA
    %assign _i 0
    %rep 8 * BMT
    R4_S_MOV_B32         S_EXEC_LO, S_MASK + _i
    %assign _c 0
    %rep 4
    R4_GLOBAL_STORE_B32  V_LOFF, V_ACC + 8 * (4 * (_i / 8) + _c) + _i % 8, S_ROWP + 2 * _i, 64 * _c
    %assign _c _c + 1
    %endrep
    %assign _i _i + 1
    %endrep
    R4_S_ENDPGM

    ; instruction prefetch reads past s_endpgm
    times 4096 dd 0xBF800000
