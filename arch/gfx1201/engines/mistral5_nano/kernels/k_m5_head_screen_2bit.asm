; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_head_screen_2bit.asm - RDNA4 (gfx1201) 1-Lane/Row
;   SMEM-Broadcast 2-Bit LM Head Screen (B=1..4, K=3072, R=128 rows/WG)
;
; Dedicated B == 1 path (plain decode and MTP=3 drafts) plus double-buffered
; SMEM Bank A/B path for B = 2..4 (MTP=3 verify). Reads 102 MiB/GPU W_2bit.
;
; Kernarg (48B):
;   +0x00: u64 partials_val  (f32[n_tok, n_chunks])
;   +0x08: u64 partials_idx  (u32[n_tok, n_chunks])
;   +0x10: u64 W_2bit        (n_chunks * 104448 bytes)
;   +0x18: u64 x_q8_1_base   (n_tok * 3840 bytes)
;   +0x20: u32 N_loc         (131072 or 262144)
;   +0x24: u32 n_chunks      (1024 or 2048)
;   +0x28: u32 n_tok         (1..4)
;   +0x2C: u32 reserved
; Launch: block_x = 128 (4 Wave32s), grid_x = n_chunks * 128, lds_bytes = 256
; VGPRs: 32 (v0..v31) -> max 16 waves/SIMD occupancy
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"

RDNA4_KERNEL_DESC 256, 48, 256, 32, 0, 0x80
times (256 - 64) db 0

; Unpack 64-bit packed 2-bit codes (v_lo, v_hi) -> v16..v23 (8 x i8x4 in {0..3})
; Uses s19 = 0x03030303
%macro UNPACK_64B_TO_8 2
    R4_V_AND_B32_E32     16, 19, %1
    R4_V_LSHRREV_B32_E32 17, R_IMM(2), %1
    R4_V_LSHRREV_B32_E32 18, R_IMM(4), %1
    R4_V_LSHRREV_B32_E32 19, R_IMM(6), %1
    R4_V_AND_B32_E32     17, 19, 17
    R4_V_AND_B32_E32     18, 19, 18
    R4_V_AND_B32_E32     19, 19, 19

    R4_V_AND_B32_E32     20, 19, %2
    R4_V_LSHRREV_B32_E32 21, R_IMM(2), %2
    R4_V_LSHRREV_B32_E32 22, R_IMM(4), %2
    R4_V_LSHRREV_B32_E32 23, R_IMM(6), %2
    R4_V_AND_B32_E32     21, 19, 21
    R4_V_AND_B32_E32     22, 19, 22
    R4_V_AND_B32_E32     23, 19, 23
%endmacro

%macro SLOAD_X_BLK 4
    R4_S_LOAD_B64        %3, %1, (%2 + 0)
    R4_S_LOAD_B256       %4, %1, (%2 + 8)
%endmacro

%macro Q2_SMEM_1TOK 3               ; v_acc, s_d, s_q
    R4_V_DOT4_I32_I8     24, R_VSRC(16), (%3+0), R_IMM(0)
    R4_V_DOT4_I32_I8     24, R_VSRC(17), (%3+1), R_VSRC(24)
    R4_V_DOT4_I32_I8     24, R_VSRC(18), (%3+2), R_VSRC(24)
    R4_V_DOT4_I32_I8     24, R_VSRC(19), (%3+3), R_VSRC(24)
    R4_V_DOT4_I32_I8     24, R_VSRC(20), (%3+4), R_VSRC(24)
    R4_V_DOT4_I32_I8     24, R_VSRC(21), (%3+5), R_VSRC(24)
    R4_V_DOT4_I32_I8     24, R_VSRC(22), (%3+6), R_VSRC(24)
    R4_V_DOT4_I32_I8     24, R_VSRC(23), (%3+7), R_VSRC(24)
    R4_V_CVT_F32_I32_E32 24, R_VSRC(24)
    R4_V_MUL_F32_E32     24, (%2+0), 24
    R4_V_FMAC_F32_E32    24, (%2+1), 26
    R4_V_FMAC_F32_E32    %1, R_VSRC(3), 24
%endmacro

%macro Q2_SMEM_2TOK 6               ; v_accA, v_accB, s_dA, s_qA, s_dB, s_qB
    R4_V_DOT4_I32_I8     24, R_VSRC(16), (%4+0), R_IMM(0)
    R4_V_DOT4_I32_I8     25, R_VSRC(16), (%6+0), R_IMM(0)
    R4_V_DOT4_I32_I8     24, R_VSRC(17), (%4+1), R_VSRC(24)
    R4_V_DOT4_I32_I8     25, R_VSRC(17), (%6+1), R_VSRC(25)
    R4_V_DOT4_I32_I8     24, R_VSRC(18), (%4+2), R_VSRC(24)
    R4_V_DOT4_I32_I8     25, R_VSRC(18), (%6+2), R_VSRC(25)
    R4_V_DOT4_I32_I8     24, R_VSRC(19), (%4+3), R_VSRC(24)
    R4_V_DOT4_I32_I8     25, R_VSRC(19), (%6+3), R_VSRC(25)
    R4_V_DOT4_I32_I8     24, R_VSRC(20), (%4+4), R_VSRC(24)
    R4_V_DOT4_I32_I8     25, R_VSRC(20), (%6+4), R_VSRC(25)
    R4_V_DOT4_I32_I8     24, R_VSRC(21), (%4+5), R_VSRC(24)
    R4_V_DOT4_I32_I8     25, R_VSRC(21), (%6+5), R_VSRC(25)
    R4_V_DOT4_I32_I8     24, R_VSRC(22), (%4+6), R_VSRC(24)
    R4_V_DOT4_I32_I8     25, R_VSRC(22), (%6+6), R_VSRC(25)
    R4_V_DOT4_I32_I8     24, R_VSRC(23), (%4+7), R_VSRC(24)
    R4_V_DOT4_I32_I8     25, R_VSRC(23), (%6+7), R_VSRC(25)
    R4_V_CVT_F32_I32_E32 24, R_VSRC(24)
    R4_V_CVT_F32_I32_E32 25, R_VSRC(25)
    R4_V_MUL_F32_E32     24, (%3+0), 24
    R4_V_MUL_F32_E32     25, (%5+0), 25
    R4_V_FMAC_F32_E32    24, (%3+1), 26
    R4_V_FMAC_F32_E32    25, (%5+1), 26
    R4_V_FMAC_F32_E32    %1, R_VSRC(3), 24
    R4_V_FMAC_F32_E32    %2, R_VSRC(3), 25
%endmacro

%macro EVAL_4TOK_BLK 1
    SLOAD_X_BLK          20, %1, 40, 44             ; Bank A: tok 0
    SLOAD_X_BLK          22, %1, 52, 56             ; Bank A: tok 1
    R4_S_WAIT_KMCNT      0
    SLOAD_X_BLK          24, %1, 64, 68             ; Bank B: tok 2
    SLOAD_X_BLK          26, %1, 76, 80             ; Bank B: tok 3
    Q2_SMEM_2TOK         8, 9, 40, 44, 52, 56
    R4_S_WAIT_KMCNT      0
    Q2_SMEM_2TOK         10, 11, 64, 68, 76, 80
%endmacro

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = chunk_id
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=p_val, s[6:7]=p_idx, s[8:9]=W_2bit, s[10:11]=x0
    R4_S_LOAD_B128       12, 0, 32                  ; s12=N_loc, s13=n_chunks, s14=n_tok, s15=res
    R4_S_WAIT_KMCNT      0

    R4_S_LSHL_B32        16, 2, R_IMM(7)            ; row_base = chunk_id * 128
    R4_S_CMP_GE_U32      16, 12
    R4_S_CBRANCH_SCC1    .done

    ; W_2bit += chunk_id * 104448 (64-bit safe)
    R4_S_MOV_B32_LIT     17, 104448
    R4_S_MUL_I32         18, 2, 17
    R4_S_MUL_HI_U32      15, 2, 17
    R4_S_ADD_CO_U32      8, 8, 18
    R4_S_ADD_CO_CI_U32   9, 9, 15

    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0             ; v1 = tid * 16
    R4_V_LSHLREV_B32_E32 2, R_IMM(1), 0             ; v2 = tid * 2
    R4_V_MOV_B32_LIT     26, 0xBFC00000             ; v26 = -1.5f
    R4_V_MOV_B32_E32     8, R_IMM(0)
    R4_V_MOV_B32_E32     9, R_IMM(0)
    R4_V_MOV_B32_E32     10, R_IMM(0)
    R4_V_MOV_B32_E32     11, R_IMM(0)

    ; Prefetch group 0
    R4_GLOBAL_LOAD_U16   27, 2, 8, 0
    R4_GLOBAL_LOAD_B128  4,  1, 8, 256
    R4_GLOBAL_LOAD_B128  28, 1, 8, 2304

    R4_S_MOV_B32_LIT     19, 0x03030303
    R4_S_MOV_B32_LIT     36, 4352                   ; group byte stride
    R4_S_MOV_B32_LIT     37, 160                    ; 4 Q8_1 blocks per group (4 * 40B)
    R4_S_MOV_B32         20, 10                     ; tok0 ptr
    R4_S_MOV_B32         21, 11
    R4_S_MOV_B32         38, R_IMM(0)               ; g = 0

    R4_S_CMP_EQ_U32      14, R_IMM(1)
    R4_S_CBRANCH_SCC0    .setup_multi

; ============================================================================
; Fast Path: B == 1 (1 token, zero unused SMEM/DP4A)
; ============================================================================
.g_lp_b1:
    SLOAD_X_BLK          20, 0,   40, 44            ; blk 0 in flight
    R4_S_WAIT_LOADCNT    0
    R4_V_CVT_F32_F16_E32 3, R_VSRC(27)

    UNPACK_64B_TO_8      4, 5
    R4_S_WAIT_KMCNT      0
    SLOAD_X_BLK          20, 40,  52, 56            ; blk 1 in flight (overlaps with blk 0 DP4A)
    Q2_SMEM_1TOK         8, 40, 44

    UNPACK_64B_TO_8      6, 7
    R4_S_WAIT_KMCNT      0
    SLOAD_X_BLK          20, 80,  40, 44            ; blk 2 in flight (overlaps with blk 1 DP4A)
    Q2_SMEM_1TOK         8, 52, 56

    UNPACK_64B_TO_8      28, 29
    R4_S_WAIT_KMCNT      0
    SLOAD_X_BLK          20, 120, 52, 56            ; blk 3 in flight (overlaps with blk 2 DP4A)
    Q2_SMEM_1TOK         8, 40, 44

    UNPACK_64B_TO_8      30, 31
    R4_S_ADD_CO_U32      38, 38, R_IMM(1)
    R4_S_CMP_LT_U32      38, R_IMM(24)
    R4_S_CBRANCH_SCC0    .no_pf_b1
    R4_S_ADD_CO_U32      8, 8, 36
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_GLOBAL_LOAD_U16   27, 2, 8, 0
    R4_GLOBAL_LOAD_B128  4,  1, 8, 256
    R4_GLOBAL_LOAD_B128  28, 1, 8, 2304
.no_pf_b1:
    R4_S_WAIT_KMCNT      0
    Q2_SMEM_1TOK         8, 52, 56

    R4_S_ADD_CO_U32      20, 20, 37
    R4_S_ADD_CO_CI_U32   21, 21, R_IMM(0)
    R4_S_CMP_LT_U32      38, R_IMM(24)
    R4_S_CBRANCH_SCC1    .g_lp_b1
    R4_S_BRANCH          .reduce_start

; ============================================================================
; Multi-Token Path: B = 2..4 (double-buffered SMEM Bank A/B)
; ============================================================================
.setup_multi:
    R4_S_MOV_B32_LIT     39, 3840                   ; x_stride (96 * 40B)
    R4_S_ADD_CO_U32      22, 20, 39
    R4_S_ADD_CO_CI_U32   23, 21, R_IMM(0)
    R4_S_ADD_CO_U32      24, 22, 39
    R4_S_ADD_CO_CI_U32   25, 23, R_IMM(0)
    R4_S_ADD_CO_U32      26, 24, 39
    R4_S_ADD_CO_CI_U32   27, 25, R_IMM(0)

.g_lp_m:
    R4_S_WAIT_LOADCNT    0
    R4_V_CVT_F32_F16_E32 3, R_VSRC(27)

    UNPACK_64B_TO_8      4, 5
    EVAL_4TOK_BLK        0

    UNPACK_64B_TO_8      6, 7
    EVAL_4TOK_BLK        40

    UNPACK_64B_TO_8      28, 29
    EVAL_4TOK_BLK        80

    UNPACK_64B_TO_8      30, 31
    R4_S_ADD_CO_U32      38, 38, R_IMM(1)
    R4_S_CMP_LT_U32      38, R_IMM(24)
    R4_S_CBRANCH_SCC0    .no_pf_m
    R4_S_ADD_CO_U32      8, 8, 36
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_GLOBAL_LOAD_U16   27, 2, 8, 0
    R4_GLOBAL_LOAD_B128  4,  1, 8, 256
    R4_GLOBAL_LOAD_B128  28, 1, 8, 2304
.no_pf_m:
    EVAL_4TOK_BLK        120

    R4_S_ADD_CO_U32      20, 20, 37
    R4_S_ADD_CO_CI_U32   21, 21, R_IMM(0)
    R4_S_ADD_CO_U32      22, 22, 37
    R4_S_ADD_CO_CI_U32   23, 23, R_IMM(0)
    R4_S_ADD_CO_U32      24, 24, 37
    R4_S_ADD_CO_CI_U32   25, 25, R_IMM(0)
    R4_S_ADD_CO_U32      26, 26, 37
    R4_S_ADD_CO_CI_U32   27, 27, R_IMM(0)
    R4_S_CMP_LT_U32      38, R_IMM(24)
    R4_S_CBRANCH_SCC1    .g_lp_m

; ============================================================================
; 1-Barrier Wave32 Argmax across 128 rows for active tokens 0..n_tok-1
; ============================================================================
.reduce_start:
    R4_V_ADD_NC_U32_E32  16, 16, 0                  ; v16 = row_base + tid
    R4_V_MOV_B32_LIT     17, 0xF1000000
    R4_V_CMP_GT_U32_E32  12, 16
    R4_V_CNDMASK_B32_E32 8,  R_VSRC(17), 8
    R4_V_CNDMASK_B32_E32 9,  R_VSRC(17), 9
    R4_V_CNDMASK_B32_E32 10, R_VSRC(17), 10
    R4_V_CNDMASK_B32_E32 11, R_VSRC(17), 11

    R4_V_AND_B32_E32     1, R_IMM(31), 0
    R4_V_LSHRREV_B32_E32 2, R_IMM(5), 0
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 2             ; wave * 4

    R4_V_XOR_B32_E32     24, R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 24, R_IMM(2), 24
    R4_V_XOR_B32_E32     25, R_IMM(8), 1
    R4_V_LSHLREV_B32_E32 25, R_IMM(2), 25
    R4_V_XOR_B32_E32     26, R_IMM(4), 1
    R4_V_LSHLREV_B32_E32 26, R_IMM(2), 26
    R4_V_XOR_B32_E32     27, R_IMM(2), 1
    R4_V_LSHLREV_B32_E32 27, R_IMM(2), 27
    R4_V_XOR_B32_E32     28, R_IMM(1), 1
    R4_V_LSHLREV_B32_E32 28, R_IMM(2), 28

%assign _t 0
%rep 4
%if _t > 0
    R4_S_CMP_LT_U32      R_IMM(_t), 14
    R4_S_CBRANCH_SCC0    .after_wred
%endif
    R4_V_MOV_B32_E32     20, R_VSRC(8 + _t)
    R4_V_MOV_B32_E32     21, R_VSRC(16)
%assign _s 0
%rep 5
    R4_DS_BPERMUTE_B32   22, (24 + _s), 20
    R4_DS_BPERMUTE_B32   23, (24 + _s), 21
    R4_S_WAIT_DSCNT      0
    R4_V_CMP_GT_F32_E32  R_VSRC(22), 20
    R4_V_CNDMASK_B32_E32 20, R_VSRC(20), 22
    R4_V_CNDMASK_B32_E32 21, R_VSRC(21), 23
%assign _s (_s + 1)
%endrep
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 28, S_VCC_LO
    R4_DS_STORE_B32      3, 20, (_t * 16)
    R4_DS_STORE_B32      3, 21, (64 + _t * 16)
    R4_S_MOV_B32         S_EXEC_LO, 28
%assign _t (_t + 1)
%endrep

.after_wred:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Lanes 0..n_tok-1 reduce 4 wave winners and write partials_val/idx[tok, chunk]
    R4_V_CMP_GT_U32_E32  14, 0
    R4_S_AND_SAVEEXEC_B32 28, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done

    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 0
    R4_DS_LOAD_B32       20, 3, 0
    R4_DS_LOAD_B32       21, 3, 64
    R4_DS_LOAD_B32       22, 3, 4
    R4_DS_LOAD_B32       23, 3, 68
    R4_DS_LOAD_B32       24, 3, 8
    R4_DS_LOAD_B32       25, 3, 72
    R4_DS_LOAD_B32       26, 3, 12
    R4_DS_LOAD_B32       27, 3, 76
    R4_S_WAIT_DSCNT      0

    R4_V_CMP_GT_F32_E32  R_VSRC(22), 20
    R4_V_CNDMASK_B32_E32 20, R_VSRC(20), 22
    R4_V_CNDMASK_B32_E32 21, R_VSRC(21), 23

    R4_V_CMP_GT_F32_E32  R_VSRC(26), 24
    R4_V_CNDMASK_B32_E32 24, R_VSRC(24), 26
    R4_V_CNDMASK_B32_E32 25, R_VSRC(25), 27

    R4_V_CMP_GT_F32_E32  R_VSRC(24), 20
    R4_V_CNDMASK_B32_E32 20, R_VSRC(20), 24
    R4_V_CNDMASK_B32_E32 21, R_VSRC(21), 25

    R4_V_MUL_LO_U32      22, R_VSRC(0), 13
    R4_V_ADD_NC_U32_E32  22, 2, 22
    R4_V_LSHLREV_B32_E32 22, R_IMM(2), 22
    R4_GLOBAL_STORE_B32  22, 20, 4, 0
    R4_GLOBAL_STORE_B32  22, 21, 6, 0
    R4_S_WAIT_STORECNT   0

.done:
    R4_S_ENDPGM
