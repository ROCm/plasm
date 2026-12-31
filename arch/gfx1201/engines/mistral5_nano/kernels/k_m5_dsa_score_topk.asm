; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_dsa_score_topk.asm - RDNA4 (gfx1201) 64-CU Split-S
;   BF16-WMMA / HW-FP8 Lightning Indexer (B = 1..4 Shared K-Read) + Parallel Top-2048
;
; Arena (+0x40): +0x000000 coarse[B,64,1024], +0x100000 fine[B,64,1024], +0x200000 meta[B] (2 KiB/tok).
; Modes (+0x3C): <=8192 uses mode 0 (FP32) + mode 5 (L2-hot select); >8192 uses modes 0..4 (WMMA + 64-CU).
; Kernarg (80B): +0x00 q_idx, +0x08 w_idx, +0x10 k_idx_cache, +0x18 k_idx_scale,
;   +0x20 scores_scratch, +0x28 topk_indices, +0x30 start_pos, +0x34 topk, +0x38 B,
;   +0x3C mode, +0x40 wg_hist, +0x48 scores_stride_bytes, +0x4C n_idx_heads(0|4|8). VGPRs: 96, LDS: 16384B.
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"
%include "pf_isa.inc"

RDNA4_KERNEL_DESC 256, 80, 16384, 96, 0, 0x80
times (256 - 64) db 0

%define SCR_FHIST_OFF       0x100000
%define SCR_META_OFF        0x200000
%define WMMA_SEQ_THRESH     8192

; Order-preserving IEEE754 float -> u32 sort key (uses explicit scratch VGPR %3, s45=0x80000000)
%macro FLOAT_SORT_KEY_R 3
    R4_V_ASHRREV_I32_E32 %3, R_IMM(31), %1
    R4_V_OR_B32_E32      %3, 45, %3
    R4_V_XOR_B32_E32     %2, R_VSRC(%3), %1
%endmacro

%macro FLOAT_SORT_KEY 2
    FLOAT_SORT_KEY_R     %1, %2, 21
%endmacro

; Exact RNE pack 2 F32 (%2=lo, %3=hi) -> 1 BF16x2 in %1 (uses v14, v15; s43=0x7FFF, s44=0x07060302)
%macro M0_PACK_2BF16 3
    R4_V_BFE_U32         14, R_VSRC(%2), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32  14, 43, 14
    R4_V_ADD_NC_U32_E32  14, R_VSRC(%2), 14
    R4_V_BFE_U32         15, R_VSRC(%3), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32  15, 43, 15
    R4_V_ADD_NC_U32_E32  15, R_VSRC(%3), 15
    R4_V_PERM_B32        %1, R_VSRC(15), R_VSRC(14), 44
%endmacro

; 4-head Wave32 sum reduction v12..v15 -> lane 0 (uses v16..v19, v20=64; 1 single wait)
%macro WAVE32_SUM4_F32 0
%assign _h 0
%rep 4
    R4_V_ADD_F32_DPP     (12 + _h), (12 + _h), (12 + _h), 0x00B1
    R4_V_ADD_F32_DPP     (12 + _h), (12 + _h), (12 + _h), 0x004E
    R4_V_ADD_F32_DPP     (12 + _h), (12 + _h), (12 + _h), 0x0164
    R4_V_ADD_F32_DPP     (12 + _h), (12 + _h), (12 + _h), 0x0168
    R4_DS_BPERMUTE_B32   (16 + _h), 20, (12 + _h)
%assign _h (_h + 1)
%endrep
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     12, R_VSRC(12), 16
    R4_V_ADD_F32_E32     13, R_VSRC(13), 17
    R4_V_ADD_F32_E32     14, R_VSRC(14), 18
    R4_V_ADD_F32_E32     15, R_VSRC(15), 19
%endmacro

%macro _DPP_ADD2_U32 1
    R4_V_MOV_B32_DPP     30, 26, %1
    R4_V_ADD_NC_U32_E32  26, R_VSRC(26), 30
    R4_V_MOV_B32_DPP     30, 28, %1
    R4_V_ADD_NC_U32_E32  28, R_VSRC(28), 30
%endmacro

%macro _DPP_ADD4_U32 1
    R4_V_MOV_B32_DPP     30, 26, %1
    R4_V_ADD_NC_U32_E32  26, R_VSRC(26), 30
    R4_V_MOV_B32_DPP     30, 27, %1
    R4_V_ADD_NC_U32_E32  27, R_VSRC(27), 30
    R4_V_MOV_B32_DPP     30, 28, %1
    R4_V_ADD_NC_U32_E32  28, R_VSRC(28), 30
    R4_V_MOV_B32_DPP     30, 29, %1
    R4_V_ADD_NC_U32_E32  29, R_VSRC(29), 30
%endmacro

; 1-barrier double-buffered 8-wave prefix-sum (s44 -> s44, updates s28, flips s29 ^= 32, LDS[0..63]).
%macro M2_WAVE_SCAN_8_SINGLE 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 23
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_V_ADD_NC_U32_E32  26, 29, 22
    R4_V_MOV_B32_E32     28, 44
    R4_DS_STORE_B32      26, 28, 0x0000
    R4_S_MOV_B32         S_EXEC_LO, 26
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     26, R_IMM(0)
    R4_V_CMP_GT_U32_E32  R_IMM(8), 23
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_V_ADD_NC_U32_E32  28, 29, 24
    R4_DS_LOAD_B32       26, 28, 0x0000
    R4_S_WAIT_DSCNT      0
    R4_S_MOV_B32         S_EXEC_LO, 26

    R4_V_MOV_B32_E32     28, R_IMM(0)
    R4_V_CMP_GT_U32_E32  3, 23
    R4_V_CNDMASK_B32_E32 28, R_VSRC(28), 26

    _DPP_ADD2_U32        0x00B1
    _DPP_ADD2_U32        0x004E
    _DPP_ADD2_U32        0x0164

    R4_V_READFIRSTLANE_B32 30, 26
    R4_V_READFIRSTLANE_B32 31, 28
    R4_S_ADD_CO_U32      44, 28, 31
    R4_S_ADD_CO_U32      28, 28, 30
    R4_S_XOR_B32         29, 29, R_IMM(32)
%endmacro

; Dual-channel variant of M2_WAVE_SCAN_8_SINGLE for (s44, s54) -> (s28, s32) using LDS[0..127].
%macro M2_WAVE_SCAN_8_DUAL 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 23
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_V_ADD_NC_U32_E32  26, 29, 22
    R4_V_MOV_B32_E32     28, 44
    R4_V_MOV_B32_E32     29, 54
    R4_DS_STORE_B64      26, 28, 0x0000
    R4_S_MOV_B32         S_EXEC_LO, 26
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     26, R_IMM(0)
    R4_V_MOV_B32_E32     27, R_IMM(0)
    R4_V_CMP_GT_U32_E32  R_IMM(8), 23
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_V_ADD_NC_U32_E32  28, 29, 24
    R4_DS_LOAD_B64       26, 28, 0x0000
    R4_S_WAIT_DSCNT      0
    R4_S_MOV_B32         S_EXEC_LO, 26

    R4_V_MOV_B32_E32     28, R_IMM(0)
    R4_V_MOV_B32_E32     29, R_IMM(0)
    R4_V_CMP_GT_U32_E32  3, 23
    R4_V_CNDMASK_B32_E32 28, R_VSRC(28), 26
    R4_V_CNDMASK_B32_E32 29, R_VSRC(29), 27

    _DPP_ADD4_U32        0x00B1
    _DPP_ADD4_U32        0x004E
    _DPP_ADD4_U32        0x0164

    R4_V_READFIRSTLANE_B32 30, 26
    R4_V_READFIRSTLANE_B32 31, 28
    R4_S_ADD_CO_U32      44, 28, 31
    R4_S_ADD_CO_U32      28, 28, 30

    R4_V_READFIRSTLANE_B32 30, 27
    R4_V_READFIRSTLANE_B32 31, 29
    R4_S_ADD_CO_U32      54, 32, 31
    R4_S_ADD_CO_U32      32, 32, 30

    R4_S_XOR_B32         29, 29, R_IMM(64)
%endmacro

; ============================================================================
; Prologue & 6-Mode Dispatch
; ============================================================================
    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = wg_id
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=q, s[6:7]=w, s[8:9]=k_cache, s[10:11]=k_scale
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=scores, s[14:15]=topk_idx, s16=start_pos, s17=topk, s18=B, s19=mode
    R4_S_LOAD_B128       56, 0, 64                  ; s[56:57]=wg_hist, s58=scores_stride_bytes
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32_LIT     45, 0x80000000
    R4_S_MOV_B32_LIT     46, 0xF149F2CA             ; -1e30f

    R4_S_CMP_EQ_U32      19, R_IMM(1)
    R4_S_CBRANCH_SCC1    .mode1_reduce_coarse
    R4_S_CMP_EQ_U32      19, R_IMM(2)
    R4_S_CBRANCH_SCC1    .mode2_emit_gt1_fhist
    R4_S_CMP_EQ_U32      19, R_IMM(3)
    R4_S_CBRANCH_SCC1    .mode3_reduce_fine
    R4_S_CMP_EQ_U32      19, R_IMM(4)
    R4_S_CBRANCH_SCC1    .mode4_emit_fine
    R4_S_CMP_EQ_U32      19, R_IMM(5)
    R4_S_CBRANCH_SCC1    .mode5_small_topk

; ============================================================================
; MODE 0: Shared-K Scoring + Per-WG Coarse Histogram
;   max_seq_len > 8192  -> BF16-WMMA 16x16x16 fast path (.m0_wmma)
;   max_seq_len <= 8192 -> exact FP32 path (.m0_fp32)
; ============================================================================
    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2, R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 3, 2                     ; s3 = wave (0..7)

    ; Zero LDS coarse hist[0..B-1, 0..1023]
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 0
    R4_V_MOV_B32_E32     5, R_IMM(0)
%assign _b 0
%rep 4
%if _b > 0
    R4_S_CMP_LT_U32      R_IMM(_b), 18
    R4_S_CBRANCH_SCC0    .m0_z_done
%endif
    R4_DS_STORE_B32      2, 5, (_b * 4096 + 0)
    R4_DS_STORE_B32      2, 5, (_b * 4096 + 1024)
    R4_DS_STORE_B32      2, 5, (_b * 4096 + 2048)
    R4_DS_STORE_B32      2, 5, (_b * 4096 + 3072)
%assign _b (_b + 1)
%endrep
.m0_z_done:

    ; Check n_idx_heads (s59, loaded by s_load_b128 at +0x40..0x4C): 8 -> 2-pass FP32 (.m0_h8)
    R4_S_CMP_EQ_U32      59, R_IMM(8)
    R4_S_CBRANCH_SCC1    .m0_h8

    ; Load & scale w_idx[0..B-1, 0..3] * (1/(4*sqrt(128))) -> s64..s79
%assign _b 0
%rep 4
%if _b > 0
    R4_S_CMP_LT_U32      R_IMM(_b), 18
    R4_S_CBRANCH_SCC0    .m0_wld_done
%endif
    R4_S_LOAD_B128       (64 + _b * 4), 6, (_b * 16)
%assign _b (_b + 1)
%endrep
.m0_wld_done:
    R4_S_WAIT_KMCNT      0
%assign _b 0
%rep 4
%if _b > 0
    R4_S_CMP_LT_U32      R_IMM(_b), 18
    R4_S_CBRANCH_SCC0    .m0_wsc_done
%endif
%assign _h 0
%rep 4
    R4_V_MOV_B32_E32     6, (64 + _b * 4 + _h)
    R4_V_MUL_F32_LIT     6, 0x3CB504F3, 6
    R4_V_READFIRSTLANE_B32 (64 + _b * 4 + _h), 6
%assign _h (_h + 1)
%endrep
%assign _b (_b + 1)
%endrep
.m0_wsc_done:

    ; Per-token seq_len_b in s88..s91, max_seq_len in s23
%assign _b 0
%rep 4
    R4_S_ADD_CO_U32      (88 + _b), 16, R_IMM(_b + 1)
%assign _b (_b + 1)
%endrep
    R4_S_ADD_CO_U32      23, 16, 18                 ; s23 = max_seq_len = start_pos + B

    ; Contiguous slice (multiple of 16): slice = ((max_seq_len + 1023) >> 10) << 4
    R4_S_MOV_B32_LIT     48, 1023
    R4_S_ADD_CO_U32      48, 23, 48
    R4_S_LSHR_B32        48, 48, R_IMM(10)
    R4_S_LSHL_B32        48, 48, R_IMM(4)           ; s48 = slice (multiple of 16)
    R4_S_MUL_I32         24, 2, 48                  ; s24 = p_start = wg_id * slice
    R4_S_ADD_CO_U32      52, 24, 48
    PF_S_MIN_U32         52, 52, 23                 ; s52 = p_end = min(p_start + slice, max_seq_len)

    ; Dispatch BF16-WMMA fast path when max_seq_len > 8192
    R4_S_MOV_B32_LIT     25, WMMA_SEQ_THRESH
    R4_S_CMP_LT_U32      25, 23
    R4_S_CBRANCH_SCC1    .m0_wmma

; --- Exact FP32 Mode 0 Path (max_seq_len <= 8192, all 8 waves active) ---
    R4_V_LSHLREV_B32_E32 2, R_IMM(4), 1             ; lane * 16
%assign _b 0
%rep 4
%if _b > 0
    R4_S_CMP_LT_U32      R_IMM(_b), 18
    R4_S_CBRANCH_SCC0    .m0f_q_done
%endif
    R4_GLOBAL_LOAD_B128  (32 + _b * 16 + 0),  2, 4, (_b * 2048 + 0)
    R4_GLOBAL_LOAD_B128  (32 + _b * 16 + 4),  2, 4, (_b * 2048 + 512)
    R4_GLOBAL_LOAD_B128  (32 + _b * 16 + 8),  2, 4, (_b * 2048 + 1024)
    R4_GLOBAL_LOAD_B128  (32 + _b * 16 + 12), 2, 4, (_b * 2048 + 1536)
%assign _b (_b + 1)
%endrep
.m0f_q_done:
    R4_S_MOV_B32         80, 12
    R4_S_MOV_B32         81, 13
%assign _b 1
%rep 3
    R4_S_MOV_B32         (80 + _b * 2), (80 + (_b - 1) * 2)
    R4_S_MOV_B32         (81 + _b * 2), (81 + (_b - 1) * 2)
    PF_S_ADD64_U32       (80 + _b * 2), 58
%assign _b (_b + 1)
%endrep

    R4_S_WAIT_LOADCNT    0
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     20, R_IMM(64)
    R4_V_LSHLREV_B32_E32 22, R_IMM(2), 1
    R4_S_MOV_B32         47, R_IMM(8)
    R4_S_ADD_CO_U32      24, 24, 3                  ; p = p_start + wave
    R4_S_CMP_LT_U32      24, 52
    R4_S_CBRANCH_SCC0    .m0_flush_hist

%macro M0F_SCORE_TOK 1
%if %1 > 0
    R4_S_CMP_LT_U32      R_IMM(%1), 18
    R4_S_CBRANCH_SCC0    .m0f_p_next
%endif
    R4_S_CMP_LT_U32      17, (88 + (%1))
    R4_S_CBRANCH_SCC0    .m0f_sk_%[%1]
    R4_S_CMP_LT_U32      24, (88 + (%1))
    R4_S_CBRANCH_SCC0    .m0f_sk_%[%1]
%assign _h 0
%rep 4
    %assign _qb (32 + (%1) * 16 + _h * 4)
    R4_V_MUL_F32_E32     (12 + _h), R_VSRC(8),  (_qb + 0)
    R4_V_FMAC_F32_E32    (12 + _h), R_VSRC(9),  (_qb + 1)
    R4_V_FMAC_F32_E32    (12 + _h), R_VSRC(10), (_qb + 2)
    R4_V_FMAC_F32_E32    (12 + _h), R_VSRC(11), (_qb + 3)
%assign _h (_h + 1)
%endrep
    WAVE32_SUM4_F32
    R4_S_MOV_B32         S_EXEC_LO, R_IMM(1)
    R4_V_MAX_NUM_F32_E32 12, R_IMM(0), 12
    R4_V_MAX_NUM_F32_E32 13, R_IMM(0), 13
    R4_V_MAX_NUM_F32_E32 14, R_IMM(0), 14
    R4_V_MAX_NUM_F32_E32 15, R_IMM(0), 15
    R4_V_MUL_F32_E32     12, (64 + (%1) * 4 + 0), 12
    R4_V_FMAC_F32_E32    12, (64 + (%1) * 4 + 1), 13
    R4_V_FMAC_F32_E32    12, (64 + (%1) * 4 + 2), 14
    R4_V_FMAC_F32_E32    12, (64 + (%1) * 4 + 3), 15
    R4_V_MUL_F32_E32     12, 25, 12
    PF_V_CMP_NEQ_F32_E32 R_VSRC(12), 12
    R4_V_MOV_B32_E32     13, 46
    R4_V_CNDMASK_B32_E32 12, R_VSRC(12), 13
    R4_GLOBAL_STORE_B32  23, 12, (80 + (%1) * 2), 0
    FLOAT_SORT_KEY       12, 13
    R4_V_LSHRREV_B32_E32 13, R_IMM(22), 13
    R4_V_LSHLREV_B32_E32 13, R_IMM(2),  13
    R4_V_MOV_B32_E32     14, R_IMM(1)
    PF_DS_ADD_U32        13, 14, ((%1) * 4096)
    R4_S_MOV_B32         S_EXEC_LO, R_NEG(1)
.m0f_sk_%[%1]:
%endmacro

    R4_S_LSHL_B32        25, 24, R_IMM(7)
    R4_V_ADD_NC_U32_E32  3,  25, 22
    R4_GLOBAL_LOAD_B32   4,  3,  8, 0
    R4_S_LSHL_B32        27, 24, R_IMM(2)
    R4_S_MOV_B32         28, 10
    R4_S_MOV_B32         29, 11
    PF_S_ADD64_U32       28, 27
    R4_S_LOAD_B32        26, 28, 0

.m0f_p_lp:
    R4_S_LSHL_B32        27, 24, R_IMM(2)
    R4_V_MOV_B32_E32     23, 27
    R4_S_WAIT_LOADCNT    0
    R4_S_WAIT_KMCNT      0
    R4_S_MOV_B32         25, 26
    PF_V_CVT_PK_F32_FP8_LO 8,  R_VSRC(4)
    PF_V_CVT_PK_F32_FP8_HI 10, R_VSRC(4)
    R4_S_ADD_CO_U32      30, 24, 47
    R4_S_CMP_LT_U32      30, 52
    R4_S_CBRANCH_SCC0    .m0f_no_pf
    R4_S_LSHL_B32        27, 30, R_IMM(7)
    R4_V_ADD_NC_U32_E32  3,  27, 22
    R4_GLOBAL_LOAD_B32   4,  3,  8, 0
    R4_S_LSHL_B32        27, 30, R_IMM(2)
    R4_S_MOV_B32         28, 10
    R4_S_MOV_B32         29, 11
    PF_S_ADD64_U32       28, 27
    R4_S_LOAD_B32        26, 28, 0
.m0f_no_pf:
    M0F_SCORE_TOK        0
    M0F_SCORE_TOK        1
    M0F_SCORE_TOK        2
    M0F_SCORE_TOK        3
.m0f_p_next:
    R4_S_MOV_B32         24, 30
    R4_S_CMP_LT_U32      24, 52
    R4_S_CBRANCH_SCC1    .m0f_p_lp
    R4_S_BRANCH          .m0_flush_hist

; --- Exact 8-Head FP32 Mode 0 Path (Flash-422B: n_idx_heads=8, B=1..4, 2 passes of 4 heads) ---
.m0_h8:
%assign _b 0
%rep 4
    R4_S_ADD_CO_U32      (88 + _b), 16, R_IMM(_b + 1)
%assign _b (_b + 1)
%endrep
    R4_S_ADD_CO_U32      23, 16, 18                 ; max_seq_len
    R4_S_MOV_B32_LIT     48, 1023
    R4_S_ADD_CO_U32      48, 23, 48
    R4_S_LSHR_B32        48, 48, R_IMM(10)
    R4_S_LSHL_B32        48, 48, R_IMM(4)
    R4_S_MUL_I32         53, 2, 48                  ; s53 = p_start (preserved across passes)
    R4_S_ADD_CO_U32      52, 53, 48
    PF_S_MIN_U32         52, 52, 23                 ; s52 = p_end

    R4_S_MOV_B32         80, 12
    R4_S_MOV_B32         81, 13
%assign _b 1
%rep 3
    R4_S_MOV_B32         (80 + _b * 2), (80 + (_b - 1) * 2)
    R4_S_MOV_B32         (81 + _b * 2), (81 + (_b - 1) * 2)
    PF_S_ADD64_U32       (80 + _b * 2), 58
%assign _b (_b + 1)
%endrep

    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
    R4_V_MOV_B32_E32     20, R_IMM(64)
    R4_V_LSHLREV_B32_E32 22, R_IMM(2), 1
    R4_S_MOV_B32         47, R_IMM(8)

    R4_S_MOV_B32         54, R_IMM(0)               ; s54 = h_grp (0 then 1)
.m0h8_grp_lp:
    ; Load w_idx[b, h_grp*4..+3] * 1/(8*sqrt(128)) -> s64..s79
    R4_S_LSHL_B32        55, 54, R_IMM(4)           ; h_grp * 16
    R4_S_MOV_B32         28, 6
    R4_S_MOV_B32         29, 7
    PF_S_ADD64_U32       28, 55
%assign _b 0
%rep 4
%if _b > 0
    R4_S_CMP_LT_U32      R_IMM(_b), 18
    R4_S_CBRANCH_SCC0    .m0h8_wld_done
%endif
    R4_S_LOAD_B128       (64 + _b * 4), 28, (_b * 32)
%assign _b (_b + 1)
%endrep
.m0h8_wld_done:
    R4_S_WAIT_KMCNT      0
%assign _b 0
%rep 4
%if _b > 0
    R4_S_CMP_LT_U32      R_IMM(_b), 18
    R4_S_CBRANCH_SCC0    .m0h8_wsc_done
%endif
%assign _h 0
%rep 4
    R4_V_MOV_B32_E32     6, (64 + _b * 4 + _h)
    R4_V_MUL_F32_LIT     6, 0x3C3504F3, 6           ; 1 / (8 * sqrt(128))
    R4_V_READFIRSTLANE_B32 (64 + _b * 4 + _h), 6
%assign _h (_h + 1)
%endrep
%assign _b (_b + 1)
%endrep
.m0h8_wsc_done:

    ; Load q_idx[b, h_grp*4..+3, 0..127] -> v32..v95 (stride 4096B/tok)
    R4_S_LSHL_B32        55, 54, R_IMM(11)          ; h_grp * 2048
    R4_S_MOV_B32         28, 4
    R4_S_MOV_B32         29, 5
    PF_S_ADD64_U32       28, 55
    R4_V_LSHLREV_B32_E32 2, R_IMM(4), 1
%assign _b 0
%rep 4
%if _b > 0
    R4_S_CMP_LT_U32      R_IMM(_b), 18
    R4_S_CBRANCH_SCC0    .m0h8_q_done
%endif
    R4_GLOBAL_LOAD_B128  (32 + _b * 16 + 0),  2, 28, (_b * 4096 + 0)
    R4_GLOBAL_LOAD_B128  (32 + _b * 16 + 4),  2, 28, (_b * 4096 + 512)
    R4_GLOBAL_LOAD_B128  (32 + _b * 16 + 8),  2, 28, (_b * 4096 + 1024)
    R4_GLOBAL_LOAD_B128  (32 + _b * 16 + 12), 2, 28, (_b * 4096 + 1536)
%assign _b (_b + 1)
%endrep
.m0h8_q_done:
    R4_S_WAIT_LOADCNT    0

    R4_S_ADD_CO_U32      24, 53, 3                  ; p = p_start + wave
    R4_S_CMP_LT_U32      24, 52
    R4_S_CBRANCH_SCC0    .m0h8_grp_next

%macro M0H8_SCORE_TOK 1
%if %1 > 0
    R4_S_CMP_LT_U32      R_IMM(%1), 18
    R4_S_CBRANCH_SCC0    .m0h8_p_next
%endif
    R4_S_CMP_LT_U32      17, (88 + (%1))
    R4_S_CBRANCH_SCC0    .m0h8_sk_%[%1]
    R4_S_CMP_LT_U32      24, (88 + (%1))
    R4_S_CBRANCH_SCC0    .m0h8_sk_%[%1]
%assign _h 0
%rep 4
    %assign _qb (32 + (%1) * 16 + _h * 4)
    R4_V_MUL_F32_E32     (12 + _h), R_VSRC(8),  (_qb + 0)
    R4_V_FMAC_F32_E32    (12 + _h), R_VSRC(9),  (_qb + 1)
    R4_V_FMAC_F32_E32    (12 + _h), R_VSRC(10), (_qb + 2)
    R4_V_FMAC_F32_E32    (12 + _h), R_VSRC(11), (_qb + 3)
%assign _h (_h + 1)
%endrep
    WAVE32_SUM4_F32
    R4_S_MOV_B32         S_EXEC_LO, R_IMM(1)
    R4_V_MAX_NUM_F32_E32 12, R_IMM(0), 12
    R4_V_MAX_NUM_F32_E32 13, R_IMM(0), 13
    R4_V_MAX_NUM_F32_E32 14, R_IMM(0), 14
    R4_V_MAX_NUM_F32_E32 15, R_IMM(0), 15
    R4_V_MUL_F32_E32     12, (64 + (%1) * 4 + 0), 12
    R4_V_FMAC_F32_E32    12, (64 + (%1) * 4 + 1), 13
    R4_V_FMAC_F32_E32    12, (64 + (%1) * 4 + 2), 14
    R4_V_FMAC_F32_E32    12, (64 + (%1) * 4 + 3), 15
    R4_S_CMP_EQ_U32      54, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m0h8_fin_%[%1]
    R4_GLOBAL_STORE_B32  23, 12, (80 + (%1) * 2), 0
    R4_S_BRANCH          .m0h8_en_%[%1]
.m0h8_fin_%[%1]:
    R4_GLOBAL_LOAD_B32   13, 23, (80 + (%1) * 2), 0
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     12, R_VSRC(12), 13
    R4_V_MUL_F32_E32     12, 25, 12
    PF_V_CMP_NEQ_F32_E32 R_VSRC(12), 12
    R4_V_MOV_B32_E32     13, 46
    R4_V_CNDMASK_B32_E32 12, R_VSRC(12), 13
    R4_GLOBAL_STORE_B32  23, 12, (80 + (%1) * 2), 0
    FLOAT_SORT_KEY       12, 13
    R4_V_LSHRREV_B32_E32 13, R_IMM(22), 13
    R4_V_LSHLREV_B32_E32 13, R_IMM(2),  13
    R4_V_MOV_B32_E32     14, R_IMM(1)
    PF_DS_ADD_U32        13, 14, ((%1) * 4096)
.m0h8_en_%[%1]:
    R4_S_MOV_B32         S_EXEC_LO, R_NEG(1)
.m0h8_sk_%[%1]:
%endmacro

.m0h8_p_lp:
    R4_S_LSHL_B32        27, 24, R_IMM(2)
    R4_V_MOV_B32_E32     23, 27
    R4_S_LSHL_B32        25, 24, R_IMM(7)
    R4_V_ADD_NC_U32_E32  3,  25, 22
    R4_GLOBAL_LOAD_B32   4,  3,  8, 0
    R4_S_MOV_B32         28, 10
    R4_S_MOV_B32         29, 11
    PF_S_ADD64_U32       28, 27
    R4_S_LOAD_B32        25, 28, 0
    R4_S_WAIT_LOADCNT    0
    R4_S_WAIT_KMCNT      0
    PF_V_CVT_PK_F32_FP8_LO 8,  R_VSRC(4)
    PF_V_CVT_PK_F32_FP8_HI 10, R_VSRC(4)
    M0H8_SCORE_TOK       0
    M0H8_SCORE_TOK       1
    M0H8_SCORE_TOK       2
    M0H8_SCORE_TOK       3
.m0h8_p_next:
    R4_S_ADD_CO_U32      24, 24, 47
    R4_S_CMP_LT_U32      24, 52
    R4_S_CBRANCH_SCC1    .m0h8_p_lp
    R4_S_WAIT_STORECNT   0

.m0h8_grp_next:
    R4_S_ADD_CO_U32      54, 54, R_IMM(1)
    R4_S_CMP_LT_U32      54, R_IMM(2)
    R4_S_CBRANCH_SCC1    .m0h8_grp_lp
    R4_S_BRANCH          .m0_flush_hist

; --- BF16-WMMA 16x16x16 Mode 0 Path (max_seq_len > 8192, B=1..4 in 1 tile) ---
.m0_wmma:
    R4_S_MOV_B32_LIT     43, 0x00007FFF
    R4_S_MOV_B32_LIT     44, 0x07060302
    R4_V_AND_B32_E32     2, R_IMM(15), 1            ; v2 = l15 = lane & 15 (0..15)
    R4_V_LSHRREV_B32_E32 3, R_IMM(4),  1            ; v3 = lhi = lane >> 4 (0 or 1)

    ; Zero Q_bf16[16, 128] in v32..v63, then load valid rows (l15 < 4*B)
%assign _r 32
%rep 32
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep
    R4_S_LSHL_B32        25, 18, R_IMM(2)           ; s25 = 4 * B
    R4_V_CMP_GT_U32_E32  25, 2                      ; l15 < 4*B
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m0w_q_done
    R4_V_LSHLREV_B32_E32 12, R_IMM(9), 2            ; l15 * 512
    R4_V_LSHLREV_B32_E32 13, R_IMM(5), 3            ; lhi * 32
    R4_V_ADD_NC_U32_E32  12, R_VSRC(12), 13
%assign _kb 0
%rep 8
    R4_GLOBAL_LOAD_B128  16, 12, 4, (_kb * 64 + 0)
    R4_GLOBAL_LOAD_B128  20, 12, 4, (_kb * 64 + 16)
    R4_S_WAIT_LOADCNT    0
    M0_PACK_2BF16        (32 + _kb * 4 + 0), 16, 17
    M0_PACK_2BF16        (32 + _kb * 4 + 1), 18, 19
    M0_PACK_2BF16        (32 + _kb * 4 + 2), 20, 21
    M0_PACK_2BF16        (32 + _kb * 4 + 3), 22, 23
%assign _kb (_kb + 1)
%endrep
.m0w_q_done:
    R4_S_MOV_B32         S_EXEC_LO, 26

    ; Build per-half-wave metadata in v80..v95 (lhi==0 -> b_lo=0,b_hi=1; lhi==1 -> b_lo=2,b_hi=3)
    R4_V_CMP_NE_U32_E32  R_IMM(0), 3                ; VCC = (lhi == 1)
%assign _h 0
%rep 4
    R4_V_MOV_B32_E32     14, (72 + _h)
    R4_V_CNDMASK_B32_E32 (80 + _h), (64 + _h), 14   ; w_idx[b_lo, h]
    R4_V_MOV_B32_E32     14, (76 + _h)
    R4_V_CNDMASK_B32_E32 (84 + _h), (68 + _h), 14   ; w_idx[b_hi, h]
%assign _h (_h + 1)
%endrep
    R4_V_MOV_B32_E32     14, R_IMM(2)
    R4_V_CNDMASK_B32_E32 88, R_IMM(0), 14           ; v88 = b_lo (0 or 2)
    R4_V_MOV_B32_E32     14, R_IMM(3)
    R4_V_CNDMASK_B32_E32 89, R_IMM(1), 14           ; v89 = b_hi (1 or 3)
    R4_S_MOV_B32_LIT     25, 8192
    R4_V_MOV_B32_E32     14, 25
    R4_V_CNDMASK_B32_E32 90, R_IMM(0), 14           ; v90 = hist_off_lo (0 or 8192)
    R4_S_MOV_B32_LIT     25, 4096
    R4_S_MOV_B32_LIT     26, 12288
    R4_V_MOV_B32_E32     14, 26
    R4_V_CNDMASK_B32_E32 91, 25, 14                 ; v91 = hist_off_hi (4096 or 12288)
    R4_S_LSHL_B32        25, 58, R_IMM(1)           ; 2 * stride
    R4_S_ADD_CO_U32      26, 25, 58                 ; 3 * stride
    R4_V_MOV_B32_E32     14, 25
    R4_V_CNDMASK_B32_E32 92, R_IMM(0), 14           ; v92 = scores_off_lo (0 or 2*stride)
    R4_V_MOV_B32_E32     14, 26
    R4_V_CNDMASK_B32_E32 93, 58, 14                 ; v93 = scores_off_hi (stride or 3*stride)
    R4_V_MOV_B32_E32     14, 90                     ; seq_len_2
    R4_V_CNDMASK_B32_E32 94, 88, 14                 ; v94 = seq_len_lo
    R4_V_MOV_B32_E32     14, 91                     ; seq_len_3
    R4_V_CNDMASK_B32_E32 95, 89, 14                 ; v95 = seq_len_hi

    ; Permanent K_fp8 (v4 = l15*128 + lhi*8) & k_scale (v5 = l15*4) byte offsets
    R4_V_LSHLREV_B32_E32 4,  R_IMM(7), 2
    R4_V_LSHLREV_B32_E32 14, R_IMM(3), 3
    R4_V_ADD_NC_U32_E32  4,  R_VSRC(4), 14
    R4_V_LSHLREV_B32_E32 5,  R_IMM(2), 2

    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Wave start: p_cur = p_start + wave * 16; advance k_cache & k_scale pointers
    R4_S_LSHL_B32        25, 3, R_IMM(4)
    R4_S_ADD_CO_U32      24, 24, 25                 ; s24 = p_cur
    R4_S_CMP_LT_U32      24, 52
    R4_S_CBRANCH_SCC0    .m0_flush_hist

    R4_S_LSHL_B32        25, 24, R_IMM(7)           ; p_cur * 128
    PF_S_ADD64_U32       8, 25
    R4_S_LSHL_B32        25, 24, R_IMM(2)           ; p_cur * 4
    PF_S_ADD64_U32       10, 25
    R4_S_MOV_B32_LIT     47, 16384                  ; 128 pos * 128B (8 waves * 16 pos)
    R4_S_MOV_B32_LIT     48, 512                    ; 128 pos * 4B
    R4_S_MOV_B32_LIT     49, 128                    ; 8 waves * 16 pos

.m0w_lp:
    R4_S_ADD_CO_U32      25, 24, R_IMM(16)
    R4_S_CMP_LT_U32      52, 25                     ; p_end < p_cur + 16 (tail)?
    R4_S_CBRANCH_SCC1    .m0w_tail_ld

    ; Full 16-position burst load: k_scale (1x B32) + K_fp8[16, 128] (8x B64)
    R4_GLOBAL_LOAD_B32   28, 5, 10, 0
%assign _kb 0
%rep 8
    R4_GLOBAL_LOAD_B64   (64 + _kb * 2), 4, 8, (_kb * 16)
%assign _kb (_kb + 1)
%endrep
    R4_S_BRANCH          .m0w_compute

.m0w_tail_ld:
    R4_V_MOV_B32_E32     28, R_IMM(0)
%assign _r 64
%rep 16
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep
    R4_V_ADD_NC_U32_E32  10, 24, 2                  ; p = p_cur + l15
    R4_V_CMP_GT_U32_E32  52, 10                     ; p < p_end
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_GLOBAL_LOAD_B32   28, 5, 10, 0
%assign _kb 0
%rep 8
    R4_GLOBAL_LOAD_B64   (64 + _kb * 2), 4, 8, (_kb * 16)
%assign _kb (_kb + 1)
%endrep
    R4_S_MOV_B32         S_EXEC_LO, 26

.m0w_compute:
    ; Pipelined FP8 -> BF16x2 (1-cycle exact V_PERM_B32) + 8x BF16 WMMA
%assign _kb 0
%rep 8
    R4_S_WAIT_LOADCNT    (7 - _kb)
    PF_V_CVT_PK_F32_FP8_LO 6, R_VSRC(64 + _kb * 2 + 0)
    PF_V_CVT_PK_F32_FP8_HI 8, R_VSRC(64 + _kb * 2 + 0)
    R4_V_PERM_B32        24, R_VSRC(7), R_VSRC(6), 44
    R4_V_PERM_B32        25, R_VSRC(9), R_VSRC(8), 44
    PF_V_CVT_PK_F32_FP8_LO 6, R_VSRC(64 + _kb * 2 + 1)
    PF_V_CVT_PK_F32_FP8_HI 8, R_VSRC(64 + _kb * 2 + 1)
    R4_V_PERM_B32        26, R_VSRC(7), R_VSRC(6), 44
    R4_V_PERM_B32        27, R_VSRC(9), R_VSRC(8), 44
    %if _kb == 0
        PF_V_WMMA_F32_16X16X16_BF16 16, R_VSRC(32 + _kb * 4), R_VSRC(24), R_IMM(0)
    %else
        PF_V_WMMA_F32_16X16X16_BF16 16, R_VSRC(32 + _kb * 4), R_VSRC(24), R_VSRC(16)
    %endif
%assign _kb (_kb + 1)
%endrep

    ; v10 = p = p_cur + l15, v11 = p * 4, v29 = 1
    R4_V_ADD_NC_U32_E32  10, 24, 2
    R4_V_LSHLREV_B32_E32 11, R_IMM(2), 10
    R4_V_MOV_B32_E32     29, R_IMM(1)

    ; Group LO: b_lo = 0 (lanes 0..15) & b_lo = 2 (lanes 16..31) from v16..v19
%assign _h 0
%rep 4
    R4_V_MAX_NUM_F32_E32 12, R_IMM(0), (16 + _h)
    PF_V_CMP_NEQ_F32_E32 R_VSRC(16 + _h), (16 + _h)
    R4_V_CNDMASK_B32_E32 (16 + _h), R_VSRC(12), (16 + _h)
%assign _h (_h + 1)
%endrep
    R4_V_MUL_F32_E32     16, R_VSRC(80), 16
    R4_V_FMAC_F32_E32    16, R_VSRC(81), 17
    R4_V_FMAC_F32_E32    16, R_VSRC(82), 18
    R4_V_FMAC_F32_E32    16, R_VSRC(83), 19
    R4_V_MUL_F32_E32     16, R_VSRC(16), 28         ; * k_scale
    PF_V_CMP_NEQ_F32_E32 R_VSRC(16), 16
    R4_V_MOV_B32_E32     12, 46
    R4_V_CNDMASK_B32_E32 16, R_VSRC(16), 12

    R4_V_CMP_GT_U32_E32  18, 88                     ; B > b_lo
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_V_CMP_GT_U32_E32  52, 10                     ; p < p_end
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_V_CMP_GT_U32_E32  R_VSRC(94), 10             ; p < seq_len_lo
    R4_S_AND_SAVEEXEC_B32 27, S_VCC_LO
    R4_V_ADD_NC_U32_E32  12, R_VSRC(92), 11         ; b_lo*stride + p*4
    R4_GLOBAL_STORE_B32  12, 16, 12, 0
    FLOAT_SORT_KEY_R     16, 13, 15
    R4_V_LSHRREV_B32_E32 13, R_IMM(22), 13
    R4_V_LSHLREV_B32_E32 13, R_IMM(2),  13
    R4_V_ADD_NC_U32_E32  13, R_VSRC(90), 13
    PF_DS_ADD_U32        13, 29, 0x0000
    R4_S_MOV_B32         S_EXEC_LO, 27
    R4_S_MOV_B32         S_EXEC_LO, 26
    R4_S_MOV_B32         S_EXEC_LO, 25

    ; Group HI: b_hi = 1 (lanes 0..15) & b_hi = 3 (lanes 16..31) from v20..v23 (only if B > 1)
    R4_S_CMP_LT_U32      R_IMM(1), 18
    R4_S_CBRANCH_SCC0    .m0w_next
%assign _h 0
%rep 4
    R4_V_MAX_NUM_F32_E32 12, R_IMM(0), (20 + _h)
    PF_V_CMP_NEQ_F32_E32 R_VSRC(20 + _h), (20 + _h)
    R4_V_CNDMASK_B32_E32 (20 + _h), R_VSRC(12), (20 + _h)
%assign _h (_h + 1)
%endrep
    R4_V_MUL_F32_E32     20, R_VSRC(84), 20
    R4_V_FMAC_F32_E32    20, R_VSRC(85), 21
    R4_V_FMAC_F32_E32    20, R_VSRC(86), 22
    R4_V_FMAC_F32_E32    20, R_VSRC(87), 23
    R4_V_MUL_F32_E32     20, R_VSRC(20), 28
    PF_V_CMP_NEQ_F32_E32 R_VSRC(20), 20
    R4_V_MOV_B32_E32     12, 46
    R4_V_CNDMASK_B32_E32 20, R_VSRC(20), 12

    R4_V_CMP_GT_U32_E32  18, 89                     ; B > b_hi
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_V_CMP_GT_U32_E32  52, 10                     ; p < p_end
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_V_CMP_GT_U32_E32  R_VSRC(95), 10             ; p < seq_len_hi
    R4_S_AND_SAVEEXEC_B32 27, S_VCC_LO
    R4_V_ADD_NC_U32_E32  12, R_VSRC(93), 11
    R4_GLOBAL_STORE_B32  12, 20, 12, 0
    FLOAT_SORT_KEY_R     20, 13, 15
    R4_V_LSHRREV_B32_E32 13, R_IMM(22), 13
    R4_V_LSHLREV_B32_E32 13, R_IMM(2),  13
    R4_V_ADD_NC_U32_E32  13, R_VSRC(91), 13
    PF_DS_ADD_U32        13, 29, 0x0000
    R4_S_MOV_B32         S_EXEC_LO, 27
    R4_S_MOV_B32         S_EXEC_LO, 26
    R4_S_MOV_B32         S_EXEC_LO, 25

.m0w_next:
    PF_S_ADD64_U32       8, 47
    PF_S_ADD64_U32       10, 48
    R4_S_ADD_CO_U32      24, 24, 49
    R4_S_CMP_LT_U32      24, 52
    R4_S_CBRANCH_SCC1    .m0w_lp

.m0_flush_hist:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_S_LSHL_B32        24, 2, R_IMM(12)           ; wg_id * 4096
    PF_S_ADD64_U32       56, 24
    R4_S_MOV_B32_LIT     25, 262144
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 0

%assign _b 0
%rep 4
%if _b > 0
    R4_S_CMP_LT_U32      R_IMM(_b), 18
    R4_S_CBRANCH_SCC0    .done
    PF_S_ADD64_U32       56, 25
%endif
    R4_DS_LOAD_B32       4, 2, (_b * 4096 + 0)
    R4_DS_LOAD_B32       5, 2, (_b * 4096 + 1024)
    R4_DS_LOAD_B32       6, 2, (_b * 4096 + 2048)
    R4_DS_LOAD_B32       7, 2, (_b * 4096 + 3072)
    R4_S_WAIT_DSCNT      0
    R4_GLOBAL_STORE_B32  2, 4, 56, 0
    R4_GLOBAL_STORE_B32  2, 5, 56, 1024
    R4_GLOBAL_STORE_B32  2, 6, 56, 2048
    R4_GLOBAL_STORE_B32  2, 7, 56, 3072
%assign _b (_b + 1)
%endrep
    R4_S_BRANCH          .done

; ============================================================================
; MODE 1: B-WG Coarse Hist Reduce -> c1, gt1, gt1_off[64], wg_c_pack[64]
;   LDS: 0x0000..0x0FFF hist[1024], 0x1000..0x100F c1/gt1,
;        0x1040..0x113F gt1_cnt/off[64], 0x1140..0x123F eq1_cnt/pack[64] (4672B)
; ============================================================================
.mode1_reduce_coarse:
    R4_S_CMP_LT_U32      2, 18
    R4_S_CBRANCH_SCC0    .done

    R4_S_MOV_B32         62, 56
    R4_S_MOV_B32         63, 57
    R4_S_MOV_B32_LIT     24, SCR_META_OFF
    PF_S_ADD64_U32       62, 24
    R4_S_LSHL_B32        24, 2, R_IMM(11)
    PF_S_ADD64_U32       62, 24

    R4_S_ADD_CO_U32      16, 16, 2
    R4_S_ADD_CO_U32      16, 16, R_IMM(1)
    R4_S_LSHL_B32        24, 17, R_IMM(2)
    R4_S_MUL_I32         24, 2, 24
    PF_S_ADD64_U32       14, 24
    R4_S_MOV_B32_LIT     24, 262144
    R4_S_MUL_I32         24, 2, 24
    PF_S_ADD64_U32       56, 24
    R4_S_MOV_B32         64, 56
    R4_S_MOV_B32         65, 57

    R4_S_CMP_LT_U32      17, 16
    R4_S_CBRANCH_SCC1    .m1_sparse

    R4_V_MOV_B32_E32     1, R_VSRC(0)
    R4_S_MOV_B32_LIT     20, 256
    R4_V_MOV_B32_E32     3, R_NEG(1)
.m1_dense_lp:
    R4_V_CMP_GT_U32_E32  17, 1
    R4_S_AND_SAVEEXEC_B32 21, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_dense_done
    R4_V_CMP_GT_U32_E32  16, 1
    R4_V_CNDMASK_B32_E32 2, R_VSRC(3), 1
    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 1
    R4_GLOBAL_STORE_B32  4, 2, 14, 0
    R4_S_MOV_B32         S_EXEC_LO, 21
    R4_V_ADD_NC_U32_E32  1, 20, 1
    R4_S_BRANCH          .m1_dense_lp
.m1_dense_done:
    R4_S_MOV_B32         S_EXEC_LO, 21
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 21, S_VCC_LO
    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_V_MOV_B32_E32     2, R_NEG(1)
    R4_GLOBAL_STORE_B32  1, 2, 62, 0
    R4_S_MOV_B32         S_EXEC_LO, 21
    R4_S_BRANCH          .done

.m1_sparse:
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 0
    R4_V_MOV_B32_E32     4, R_IMM(0)
    R4_V_MOV_B32_E32     5, R_IMM(0)
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_V_MOV_B32_E32     7, R_IMM(0)
    R4_S_MOV_B32         24, R_IMM(0)
    R4_S_MOV_B32_LIT     25, 4096
.m1_red_lp:
    R4_GLOBAL_LOAD_B32   8,  2, 56, 0
    R4_GLOBAL_LOAD_B32   9,  2, 56, 1024
    R4_GLOBAL_LOAD_B32   10, 2, 56, 2048
    R4_GLOBAL_LOAD_B32   11, 2, 56, 3072
    PF_S_ADD64_U32       56, 25
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_NC_U32_E32  4, R_VSRC(4), 8
    R4_V_ADD_NC_U32_E32  5, R_VSRC(5), 9
    R4_V_ADD_NC_U32_E32  6, R_VSRC(6), 10
    R4_V_ADD_NC_U32_E32  7, R_VSRC(7), 11
    R4_S_ADD_CO_U32      24, 24, R_IMM(1)
    R4_S_CMP_LT_U32      24, R_IMM(64)
    R4_S_CBRANCH_SCC1    .m1_red_lp

    R4_DS_STORE_B32      2, 4, 0x0000
    R4_DS_STORE_B32      2, 5, 0x0400
    R4_DS_STORE_B32      2, 6, 0x0800
    R4_DS_STORE_B32      2, 7, 0x0C00
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_after_s1
    R4_S_MOV_B32_LIT     26, 1023
    R4_S_MOV_B32         27, R_IMM(0)
    R4_S_MOV_B32         28, R_IMM(0)
    R4_S_MOV_B32         29, R_IMM(0)
.m1_s1_lp:
    R4_S_LSHL_B32        30, 26, R_IMM(2)
    R4_V_MOV_B32_E32     1, 30
    R4_DS_LOAD_B32       3, 1, 0x0000
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 31, 3
    R4_S_ADD_CO_U32      32, 27, 31
    R4_S_CMP_GE_U32      32, 17
    R4_S_CBRANCH_SCC1    .m1_s1_hit
    R4_S_MOV_B32         27, 32
    R4_S_SUB_CO_U32      26, 26, R_IMM(1)
    PF_S_CMP_GE_I32      26, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m1_s1_lp
    R4_S_BRANCH          .m1_s1_st
.m1_s1_hit:
    R4_S_MOV_B32         28, 26
    R4_S_MOV_B32         29, 27
.m1_s1_st:
    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_V_MOV_B32_E32     3, 28
    R4_V_MOV_B32_E32     4, 29
    R4_DS_STORE_B32      1, 3, 0x1000
    R4_DS_STORE_B32      1, 4, 0x1004
.m1_after_s1:
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_DS_LOAD_B32       4, 3, 0x1000
    R4_DS_LOAD_B32       5, 3, 0x1004
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 34, 4
    R4_V_READFIRSTLANE_B32 39, 5

    R4_V_AND_B32_E32     1, R_IMM(31), 0
    R4_V_LSHRREV_B32_E32 6, R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 3, 6
    R4_V_XOR_B32_E32     20, R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 20, R_IMM(2), 20
    R4_S_MOV_B32_LIT     36, 1024
    R4_S_LSHL_B32        37, 34, R_IMM(2)

    R4_S_MOV_B32         24, R_IMM(0)
.m1_wg_lp:
    R4_S_LSHL_B32        25, 24, R_IMM(3)
    R4_S_ADD_CO_U32      25, 25, 3
    R4_S_LSHL_B32        26, 25, R_IMM(12)
    R4_S_MOV_B32         28, 64
    R4_S_MOV_B32         29, 65
    PF_S_ADD64_U32       28, 26

    R4_S_MOV_B32         30, 28
    R4_S_MOV_B32         31, 29
    PF_S_ADD64_U32       30, 37
    R4_S_LOAD_B32        35, 30, 0

    R4_V_MOV_B32_E32     4, R_IMM(0)
    R4_S_ADD_CO_U32      26, 34, R_IMM(1)
.m1_bin_lp:
    R4_S_CMP_LT_U32      26, 36
    R4_S_CBRANCH_SCC0    .m1_bin_done
    R4_V_ADD_NC_U32_E32  5, 26, 1
    R4_V_CMP_GT_U32_E32  36, 5
    R4_S_AND_SAVEEXEC_B32 27, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_bin_sk
    R4_V_LSHLREV_B32_E32 6, R_IMM(2), 5
    R4_GLOBAL_LOAD_B32   7, 6, 28, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_NC_U32_E32  4, R_VSRC(4), 7
.m1_bin_sk:
    R4_S_MOV_B32         S_EXEC_LO, 27
    R4_S_ADD_CO_U32      26, 26, R_IMM(32)
    R4_S_BRANCH          .m1_bin_lp
.m1_bin_done:
    R4_V_MOV_B32_DPP     5, 4, 0x00B1
    R4_V_ADD_NC_U32_E32  4, R_VSRC(4), 5
    R4_V_MOV_B32_DPP     5, 4, 0x004E
    R4_V_ADD_NC_U32_E32  4, R_VSRC(4), 5
    R4_V_MOV_B32_DPP     5, 4, 0x0164
    R4_V_ADD_NC_U32_E32  4, R_VSRC(4), 5
    R4_V_MOV_B32_DPP     5, 4, 0x0168
    R4_V_ADD_NC_U32_E32  4, R_VSRC(4), 5
    R4_DS_BPERMUTE_B32   5, 20, 4
    R4_S_WAIT_DSCNT      0
    R4_S_WAIT_KMCNT      0
    R4_V_ADD_NC_U32_E32  4, R_VSRC(4), 5

    R4_S_MOV_B32         S_EXEC_LO, R_IMM(1)
    R4_S_LSHL_B32        26, 25, R_IMM(2)
    R4_V_MOV_B32_E32     6, 26
    R4_V_MOV_B32_E32     7, 35
    R4_DS_STORE_B32      6, 4, 0x1040
    R4_DS_STORE_B32      6, 7, 0x1140
    R4_S_MOV_B32         S_EXEC_LO, R_NEG(1)

    R4_S_ADD_CO_U32      24, 24, R_IMM(1)
    R4_S_CMP_LT_U32      24, R_IMM(8)
    R4_S_CBRANCH_SCC1    .m1_wg_lp

    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_after_pfx

    R4_S_MOV_B32         26, R_IMM(0)
    R4_S_MOV_B32         27, R_IMM(0)
.m1_pfx_lp:
    R4_S_LSHL_B32        29, 26, R_IMM(2)
    R4_V_MOV_B32_E32     1, 29
    R4_DS_LOAD_B32       3, 1, 0x1040
    R4_DS_LOAD_B32       4, 1, 0x1140
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 30, 3
    R4_V_READFIRSTLANE_B32 31, 4
    R4_S_LSHL_B32        32, 31, R_IMM(12)
    R4_S_OR_B32          32, 32, 30
    R4_V_MOV_B32_E32     5, 27
    R4_V_MOV_B32_E32     6, 32
    R4_DS_STORE_B32      1, 5, 0x1040
    R4_DS_STORE_B32      1, 6, 0x1140
    R4_S_ADD_CO_U32      27, 27, 30
    R4_S_ADD_CO_U32      26, 26, R_IMM(1)
    R4_S_CMP_LT_U32      26, R_IMM(64)
    R4_S_CBRANCH_SCC1    .m1_pfx_lp

    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_V_MOV_B32_E32     4, 34
    R4_V_MOV_B32_E32     5, 39
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_V_MOV_B32_E32     7, R_IMM(0)
    R4_COLL_GLOBAL_STORE_B128 1, 4, 62, 0
.m1_after_pfx:
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_CMP_GT_U32_E32  R_IMM(64), 0
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_st_done
    R4_DS_LOAD_B32       4, 2, 0x1040
    R4_DS_LOAD_B32       5, 2, 0x1140
    R4_S_WAIT_DSCNT      0
    R4_GLOBAL_STORE_B32  2, 4, 62, 0x010
    R4_GLOBAL_STORE_B32  2, 5, 62, 0x110
.m1_st_done:
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_BRANCH          .done

; ============================================================================
; MODE 2: (64*B)-WG Parallel 1-Pass Direct-Emit (hi10>c1) + Fine Hist (hi10==c1)
; ============================================================================
.mode2_emit_gt1_fhist:
    R4_S_LSHR_B32        20, 2, R_IMM(6)
    R4_S_AND_B32         21, 2, R_IMM(63)
    R4_S_CMP_LT_U32      20, 18
    R4_S_CBRANCH_SCC0    .done

    R4_S_MOV_B32         62, 56
    R4_S_MOV_B32         63, 57
    R4_S_MOV_B32_LIT     24, SCR_META_OFF
    PF_S_ADD64_U32       62, 24
    R4_S_LSHL_B32        24, 20, R_IMM(11)
    PF_S_ADD64_U32       62, 24

    R4_S_LOAD_B128       68, 62, 0
    R4_S_LSHL_B32        24, 21, R_IMM(2)
    R4_S_MOV_B32         60, 62
    R4_S_MOV_B32         61, 63
    PF_S_ADD64_U32       60, 24
    R4_S_LOAD_B32        28, 60, 0x010
    R4_S_LOAD_B32        38, 60, 0x110
    R4_S_WAIT_KMCNT      0
    R4_S_MOV_B32         34, 68
    R4_S_MOV_B32         35, 69

    R4_S_CMP_EQ_U32      34, R_NEG(1)
    R4_S_CBRANCH_SCC1    .done
    R4_S_MOV_B32_LIT     24, 0xFFF
    R4_S_AND_B32         37, 38, 24
    R4_S_LSHR_B32        38, 38, R_IMM(12)
    R4_S_CMP_LT_U32      35, 17
    R4_S_CBRANCH_SCC1    .m2_need_f
    R4_S_MOV_B32         38, R_IMM(0)
.m2_need_f:
    R4_S_OR_B32          24, 37, 38
    R4_S_CMP_EQ_U32      24, R_IMM(0)
    R4_S_CBRANCH_SCC1    .done

    ; Contiguous slice (multiple of 16) matching Mode 0
    R4_S_ADD_CO_U32      23, 16, 18
    R4_S_MOV_B32_LIT     48, 1023
    R4_S_ADD_CO_U32      48, 23, 48
    R4_S_LSHR_B32        48, 48, R_IMM(10)
    R4_S_LSHL_B32        48, 48, R_IMM(4)
    R4_S_ADD_CO_U32      16, 16, 20
    R4_S_ADD_CO_U32      16, 16, R_IMM(1)
    R4_S_MUL_I32         24, 21, 48
    R4_S_ADD_CO_U32      49, 24, 48
    PF_S_MIN_U32         49, 49, 16
    R4_S_CMP_LT_U32      24, 49
    R4_S_CBRANCH_SCC0    .done

    R4_S_MUL_I32         25, 20, 58
    PF_S_ADD64_U32       12, 25
    R4_S_LSHL_B32        25, 17, R_IMM(2)
    R4_S_MUL_I32         25, 20, 25
    PF_S_ADD64_U32       14, 25

    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m2_z_skip
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 0
    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_DS_STORE_B32      2, 3, 0x0080
    R4_DS_STORE_B32      2, 3, 0x0480
    R4_DS_STORE_B32      2, 3, 0x0880
    R4_DS_STORE_B32      2, 3, 0x0C80
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
.m2_z_skip:

    R4_V_LSHRREV_B32_E32 22, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 3, 22
    R4_V_LSHLREV_B32_E32 22, R_IMM(2), 22
    R4_V_AND_B32_E32     23, R_IMM(31), 0
    R4_V_LSHLREV_B32_E32 24, R_IMM(2), 23
    R4_V_LSHLREV_B32_E32 12, R_IMM(2), 0
    R4_V_LSHLREV_B32_E32 13, R_IMM(4), 0
    R4_S_MOV_B32         29, R_IMM(0)
    R4_S_MOV_B32_LIT     47, 1024
    R4_S_MOV_B32_LIT     48, 256

    R4_S_SUB_CO_U32      36, 49, 24
    R4_S_MOV_B32_LIT     25, 0xFFFFFC00
    R4_S_AND_B32         36, 36, 25
    R4_S_ADD_CO_U32      36, 24, 36

%macro M2_PROC_B128 2
    R4_V_ADD_NC_U32_E32  14, 24, 12
%assign _e 0
%rep 4
    FLOAT_SORT_KEY       ((%1) + _e), (8 + _e)
    R4_V_LSHRREV_B32_E32 1, R_IMM(22), (8 + _e)
    R4_V_CMP_LT_U32_E32  34, 1
    R4_S_MOV_B32         (40 + _e), S_VCC_LO
    R4_V_CMP_EQ_U32_E32  34, 1
    R4_S_MOV_B32         (50 + _e), S_VCC_LO
%assign _e (_e + 1)
%endrep

    R4_S_CMP_EQ_U32      37, R_IMM(0)
    R4_S_CBRANCH_SCC1    .%[%2]_skip_gt
    PF_S_BCNT1_I32_B32   44, 40
    PF_S_BCNT1_I32_B32   30, 41
    R4_S_ADD_CO_U32      44, 44, 30
    PF_S_BCNT1_I32_B32   30, 42
    R4_S_ADD_CO_U32      44, 44, 30
    PF_S_BCNT1_I32_B32   30, 43
    R4_S_ADD_CO_U32      44, 44, 30

    PF_V_MBCNT_LO_U32_B32 15, 40, R_IMM(0)
    PF_V_MBCNT_LO_U32_B32 15, 41, R_VSRC(15)
    PF_V_MBCNT_LO_U32_B32 15, 42, R_VSRC(15)
    PF_V_MBCNT_LO_U32_B32 15, 43, R_VSRC(15)

    M2_WAVE_SCAN_8_SINGLE
    R4_V_ADD_NC_U32_E32  15, 44, 15
%assign _e 0
%rep 4
    R4_S_CMP_EQ_U32      (40 + _e), R_IMM(0)
    R4_S_CBRANCH_SCC1    .%[%2]_gt_sk_%[_e]
    R4_S_AND_SAVEEXEC_B32 26, (40 + _e)
    R4_V_CMP_GT_U32_E32  17, 15
    R4_S_AND_SAVEEXEC_B32 27, S_VCC_LO
    R4_V_LSHLREV_B32_E32 26, R_IMM(2), 15
%if _e == 0
    R4_GLOBAL_STORE_B32  26, 14, 14, 0
%else
    R4_V_ADD_NC_U32_E32  27, R_IMM(_e), 14
    R4_GLOBAL_STORE_B32  26, 27, 14, 0
%endif
    R4_S_MOV_B32         S_EXEC_LO, 27
    R4_V_ADD_NC_U32_E32  15, R_IMM(1), 15
    R4_S_MOV_B32         S_EXEC_LO, 26
.%[%2]_gt_sk_%[_e]:
%assign _e (_e + 1)
%endrep
.%[%2]_skip_gt:

    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC1    .%[%2]_skip_eq
    R4_V_MOV_B32_E32     25, R_IMM(1)
%assign _e 0
%rep 4
    R4_S_CMP_EQ_U32      (50 + _e), R_IMM(0)
    R4_S_CBRANCH_SCC1    .%[%2]_eq_sk_%[_e]
    R4_S_AND_SAVEEXEC_B32 26, (50 + _e)
    R4_V_BFE_U32         26, R_VSRC(8 + _e), R_IMM(12), R_IMM(10)
    R4_V_LSHLREV_B32_E32 26, R_IMM(2), 26
    PF_DS_ADD_U32        26, 25, 0x0080
    R4_S_MOV_B32         S_EXEC_LO, 26
.%[%2]_eq_sk_%[_e]:
%assign _e (_e + 1)
%endrep
.%[%2]_skip_eq:
%endmacro

    R4_S_CMP_LT_U32      24, 36
    R4_S_CBRANCH_SCC0    .m2_tail
    R4_S_LSHL_B32        25, 24, R_IMM(2)
    R4_V_ADD_NC_U32_E32  10, 25, 13
    R4_GLOBAL_LOAD_B128  4,  10, 12, 0

.m2_b128_lp:
    R4_S_ADD_CO_U32      55, 24, 47
    R4_S_CMP_LT_U32      55, 36
    R4_S_CBRANCH_SCC0    .m2_last1
    R4_S_LSHL_B32        25, 55, R_IMM(2)
    R4_V_ADD_NC_U32_E32  10, 25, 13
    R4_GLOBAL_LOAD_B128  16, 10, 12, 0
    R4_S_WAIT_LOADCNT    1
    R4_S_BRANCH          .m2_p1
.m2_last1:
    R4_S_WAIT_LOADCNT    0
.m2_p1:
    M2_PROC_B128         4, m2a
    R4_S_MOV_B32         24, 55
    R4_S_CMP_LT_U32      24, 36
    R4_S_CBRANCH_SCC0    .m2_tail

    R4_S_ADD_CO_U32      55, 24, 47
    R4_S_CMP_LT_U32      55, 36
    R4_S_CBRANCH_SCC0    .m2_last2
    R4_S_LSHL_B32        25, 55, R_IMM(2)
    R4_V_ADD_NC_U32_E32  10, 25, 13
    R4_GLOBAL_LOAD_B128  4,  10, 12, 0
    R4_S_WAIT_LOADCNT    1
    R4_S_BRANCH          .m2_p2
.m2_last2:
    R4_S_WAIT_LOADCNT    0
.m2_p2:
    M2_PROC_B128         16, m2b
    R4_S_MOV_B32         24, 55
    R4_S_CMP_LT_U32      24, 36
    R4_S_CBRANCH_SCC1    .m2_b128_lp

.m2_tail:
    R4_S_CMP_LT_U32      24, 49
    R4_S_CBRANCH_SCC0    .m2_flush_fh
    R4_V_ADD_NC_U32_E32  14, 24, 0
    R4_S_MOV_B32         40, R_IMM(0)
    R4_S_MOV_B32         50, R_IMM(0)
    R4_V_CMP_GT_U32_E32  49, 14
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m2_t_ld_dn
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 14
    R4_GLOBAL_LOAD_B32   4,  10, 12, 0
    R4_S_WAIT_LOADCNT    0
    FLOAT_SORT_KEY       4,  8
    R4_V_LSHRREV_B32_E32 1,  R_IMM(22), 8
    R4_V_CMP_LT_U32_E32  34, 1
    R4_S_MOV_B32         40, S_VCC_LO
    R4_V_CMP_EQ_U32_E32  34, 1
    R4_S_MOV_B32         50, S_VCC_LO
.m2_t_ld_dn:
    R4_S_MOV_B32         S_EXEC_LO, 25

    R4_S_CMP_EQ_U32      37, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m2_t_eq
    PF_S_BCNT1_I32_B32   44, 40
    PF_V_MBCNT_LO_U32_B32 15, 40, R_IMM(0)
    M2_WAVE_SCAN_8_SINGLE
    R4_S_CMP_EQ_U32      40, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m2_t_eq
    R4_V_ADD_NC_U32_E32  15, 44, 15
    R4_S_AND_SAVEEXEC_B32 26, 40
    R4_V_CMP_GT_U32_E32  17, 15
    R4_S_AND_SAVEEXEC_B32 27, S_VCC_LO
    R4_V_LSHLREV_B32_E32 26, R_IMM(2), 15
    R4_GLOBAL_STORE_B32  26, 14, 14, 0
    R4_S_MOV_B32         S_EXEC_LO, 27
    R4_S_MOV_B32         S_EXEC_LO, 26
.m2_t_eq:
    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m2_t_nx
    R4_S_CMP_EQ_U32      50, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m2_t_nx
    R4_S_AND_SAVEEXEC_B32 26, 50
    R4_V_BFE_U32         26, R_VSRC(8), R_IMM(12), R_IMM(10)
    R4_V_LSHLREV_B32_E32 26, R_IMM(2), 26
    R4_V_MOV_B32_E32     25, R_IMM(1)
    PF_DS_ADD_U32        26, 25, 0x0080
    R4_S_MOV_B32         S_EXEC_LO, 26
.m2_t_nx:
    R4_S_ADD_CO_U32      24, 24, 48
    R4_S_BRANCH          .m2_tail

.m2_flush_fh:
    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC1    .done
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
    R4_S_MOV_B32_LIT     25, SCR_FHIST_OFF
    PF_S_ADD64_U32       56, 25
    R4_S_MOV_B32_LIT     25, 262144
    R4_S_MUL_I32         25, 20, 25
    PF_S_ADD64_U32       56, 25
    R4_S_LSHL_B32        25, 21, R_IMM(12)
    PF_S_ADD64_U32       56, 25
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 0
    R4_DS_LOAD_B32       4, 2, 0x0080
    R4_DS_LOAD_B32       5, 2, 0x0480
    R4_DS_LOAD_B32       6, 2, 0x0880
    R4_DS_LOAD_B32       7, 2, 0x0C80
    R4_S_WAIT_DSCNT      0
    R4_GLOBAL_STORE_B32  2, 4, 56, 0
    R4_GLOBAL_STORE_B32  2, 5, 56, 1024
    R4_GLOBAL_STORE_B32  2, 6, 56, 2048
    R4_GLOBAL_STORE_B32  2, 7, 56, 3072
    R4_S_BRANCH          .done

; ============================================================================
; MODE 3: B-WG Fine Hist Reduce -> c2, gt20, gt2_off[64], eq2_off[64], wg_f_pack[64]
; ============================================================================
.mode3_reduce_fine:
    R4_S_CMP_LT_U32      2, 18
    R4_S_CBRANCH_SCC0    .done

    R4_S_MOV_B32         62, 56
    R4_S_MOV_B32         63, 57
    R4_S_MOV_B32_LIT     24, SCR_META_OFF
    PF_S_ADD64_U32       62, 24
    R4_S_LSHL_B32        24, 2, R_IMM(11)
    PF_S_ADD64_U32       62, 24

    R4_S_LOAD_B128       68, 62, 0
    R4_S_WAIT_KMCNT      0
    R4_S_MOV_B32         34, 68
    R4_S_MOV_B32         35, 69
    R4_S_CMP_EQ_U32      34, R_NEG(1)
    R4_S_CBRANCH_SCC1    .done
    R4_S_CMP_LT_U32      35, 17
    R4_S_CBRANCH_SCC0    .done

    R4_S_MOV_B32         64, 56
    R4_S_MOV_B32         65, 57
    R4_S_MOV_B32_LIT     24, SCR_FHIST_OFF
    PF_S_ADD64_U32       64, 24
    R4_S_MOV_B32_LIT     24, 262144
    R4_S_MUL_I32         24, 2, 24
    PF_S_ADD64_U32       64, 24

    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 0
    R4_V_MOV_B32_E32     4, R_IMM(0)
    R4_V_MOV_B32_E32     5, R_IMM(0)
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_V_MOV_B32_E32     7, R_IMM(0)
    R4_S_MOV_B32         56, 64
    R4_S_MOV_B32         57, 65
    R4_S_MOV_B32         24, R_IMM(0)
    R4_S_MOV_B32_LIT     25, 4096
.m3_red_lp:
    R4_S_LSHL_B32        26, 24, R_IMM(2)
    R4_S_MOV_B32         60, 62
    R4_S_MOV_B32         61, 63
    PF_S_ADD64_U32       60, 26
    R4_S_LOAD_B32        27, 60, 0x110
    R4_S_WAIT_KMCNT      0
    R4_S_LSHR_B32        27, 27, R_IMM(12)
    R4_S_CMP_EQ_U32      27, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m3_red_sk
    R4_GLOBAL_LOAD_B32   8,  2, 56, 0
    R4_GLOBAL_LOAD_B32   9,  2, 56, 1024
    R4_GLOBAL_LOAD_B32   10, 2, 56, 2048
    R4_GLOBAL_LOAD_B32   11, 2, 56, 3072
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_NC_U32_E32  4, R_VSRC(4), 8
    R4_V_ADD_NC_U32_E32  5, R_VSRC(5), 9
    R4_V_ADD_NC_U32_E32  6, R_VSRC(6), 10
    R4_V_ADD_NC_U32_E32  7, R_VSRC(7), 11
.m3_red_sk:
    PF_S_ADD64_U32       56, 25
    R4_S_ADD_CO_U32      24, 24, R_IMM(1)
    R4_S_CMP_LT_U32      24, R_IMM(64)
    R4_S_CBRANCH_SCC1    .m3_red_lp

    R4_DS_STORE_B32      2, 4, 0x0000
    R4_DS_STORE_B32      2, 5, 0x0400
    R4_DS_STORE_B32      2, 6, 0x0800
    R4_DS_STORE_B32      2, 7, 0x0C00
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m3_after_s2
    R4_S_MOV_B32         27, 35
    R4_S_MOV_B32_LIT     26, 1023
    R4_S_MOV_B32         28, R_IMM(0)
.m3_s2_lp:
    R4_S_LSHL_B32        30, 26, R_IMM(2)
    R4_V_MOV_B32_E32     1, 30
    R4_DS_LOAD_B32       3, 1, 0x0000
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 31, 3
    R4_S_ADD_CO_U32      32, 27, 31
    R4_S_CMP_GE_U32      32, 17
    R4_S_CBRANCH_SCC1    .m3_s2_hit
    R4_S_MOV_B32         27, 32
    R4_S_SUB_CO_U32      26, 26, R_IMM(1)
    PF_S_CMP_GE_I32      26, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m3_s2_lp
    R4_S_BRANCH          .m3_s2_st
.m3_s2_hit:
    R4_S_MOV_B32         28, 26
.m3_s2_st:
    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_V_MOV_B32_E32     3, 28
    R4_V_MOV_B32_E32     4, 27
    R4_DS_STORE_B32      1, 3, 0x1000
    R4_DS_STORE_B32      1, 4, 0x1004
.m3_after_s2:
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_DS_LOAD_B32       4, 3, 0x1000
    R4_DS_LOAD_B32       5, 3, 0x1004
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 38, 4
    R4_V_READFIRSTLANE_B32 39, 5

    R4_V_AND_B32_E32     1, R_IMM(31), 0
    R4_V_LSHRREV_B32_E32 6, R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 3, 6
    R4_V_XOR_B32_E32     20, R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 20, R_IMM(2), 20
    R4_S_MOV_B32_LIT     36, 1024
    R4_S_LSHL_B32        37, 38, R_IMM(2)

    R4_S_MOV_B32         24, R_IMM(0)
.m3_wg_lp:
    R4_S_LSHL_B32        25, 24, R_IMM(3)
    R4_S_ADD_CO_U32      25, 25, 3
    R4_S_LSHL_B32        26, 25, R_IMM(2)
    R4_S_MOV_B32         60, 62
    R4_S_MOV_B32         61, 63
    PF_S_ADD64_U32       60, 26
    R4_S_LOAD_B32        27, 60, 0x110
    R4_S_WAIT_KMCNT      0
    R4_S_LSHR_B32        27, 27, R_IMM(12)
    R4_S_CMP_EQ_U32      27, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m3_wg_nz
    R4_V_MOV_B32_E32     4, R_IMM(0)
    R4_S_MOV_B32         33, R_IMM(0)
    R4_S_BRANCH          .m3_wg_st
.m3_wg_nz:
    R4_S_LSHL_B32        26, 25, R_IMM(12)
    R4_S_MOV_B32         28, 64
    R4_S_MOV_B32         29, 65
    PF_S_ADD64_U32       28, 26

    R4_S_MOV_B32         30, 28
    R4_S_MOV_B32         31, 29
    PF_S_ADD64_U32       30, 37
    R4_S_LOAD_B32        33, 30, 0

    R4_V_MOV_B32_E32     4, R_IMM(0)
    R4_S_ADD_CO_U32      26, 38, R_IMM(1)
.m3_bin_lp:
    R4_S_CMP_LT_U32      26, 36
    R4_S_CBRANCH_SCC0    .m3_bin_dn
    R4_V_ADD_NC_U32_E32  5, 26, 1
    R4_V_CMP_GT_U32_E32  36, 5
    R4_S_AND_SAVEEXEC_B32 27, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m3_bin_sk
    R4_V_LSHLREV_B32_E32 6, R_IMM(2), 5
    R4_GLOBAL_LOAD_B32   7, 6, 28, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_NC_U32_E32  4, R_VSRC(4), 7
.m3_bin_sk:
    R4_S_MOV_B32         S_EXEC_LO, 27
    R4_S_ADD_CO_U32      26, 26, R_IMM(32)
    R4_S_BRANCH          .m3_bin_lp
.m3_bin_dn:
    R4_V_MOV_B32_DPP     5, 4, 0x00B1
    R4_V_ADD_NC_U32_E32  4, R_VSRC(4), 5
    R4_V_MOV_B32_DPP     5, 4, 0x004E
    R4_V_ADD_NC_U32_E32  4, R_VSRC(4), 5
    R4_V_MOV_B32_DPP     5, 4, 0x0164
    R4_V_ADD_NC_U32_E32  4, R_VSRC(4), 5
    R4_V_MOV_B32_DPP     5, 4, 0x0168
    R4_V_ADD_NC_U32_E32  4, R_VSRC(4), 5
    R4_DS_BPERMUTE_B32   5, 20, 4
    R4_S_WAIT_DSCNT      0
    R4_S_WAIT_KMCNT      0
    R4_V_ADD_NC_U32_E32  4, R_VSRC(4), 5
.m3_wg_st:
    R4_S_MOV_B32         S_EXEC_LO, R_IMM(1)
    R4_S_LSHL_B32        26, 25, R_IMM(2)
    R4_V_MOV_B32_E32     6, 26
    R4_V_MOV_B32_E32     7, 33
    R4_DS_STORE_B32      6, 4, 0x1040
    R4_DS_STORE_B32      6, 7, 0x1140
    R4_S_MOV_B32         S_EXEC_LO, R_NEG(1)

    R4_S_ADD_CO_U32      24, 24, R_IMM(1)
    R4_S_CMP_LT_U32      24, R_IMM(8)
    R4_S_CBRANCH_SCC1    .m3_wg_lp

    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m3_after_pfx

    R4_S_MOV_B32         26, R_IMM(0)
    R4_S_MOV_B32         27, 35
    R4_S_MOV_B32         28, 39
.m3_pfx_lp:
    R4_S_LSHL_B32        29, 26, R_IMM(2)
    R4_V_MOV_B32_E32     1, 29
    R4_DS_LOAD_B32       3, 1, 0x1040
    R4_DS_LOAD_B32       4, 1, 0x1140
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 30, 3
    R4_V_READFIRSTLANE_B32 31, 4
    R4_S_MOV_B32         32, R_IMM(0)
    R4_S_CMP_LT_U32      28, 17
    R4_S_CBRANCH_SCC0    .m3_eq_zero
    R4_S_SUB_CO_U32      32, 17, 28
    PF_S_MIN_U32         32, 32, 31
.m3_eq_zero:
    R4_S_LSHL_B32        33, 32, R_IMM(12)
    R4_S_OR_B32          33, 33, 30
    R4_V_MOV_B32_E32     5, 27
    R4_V_MOV_B32_E32     6, 28
    R4_V_MOV_B32_E32     7, 33
    R4_DS_STORE_B32      1, 5, 0x1040
    R4_DS_STORE_B32      1, 6, 0x1140
    R4_DS_STORE_B32      1, 7, 0x0000
    R4_S_ADD_CO_U32      27, 27, 30
    R4_S_ADD_CO_U32      28, 28, 31
    R4_S_ADD_CO_U32      26, 26, R_IMM(1)
    R4_S_CMP_LT_U32      26, R_IMM(64)
    R4_S_CBRANCH_SCC1    .m3_pfx_lp

    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_V_MOV_B32_E32     4, 38
    R4_V_MOV_B32_E32     5, 39
    R4_GLOBAL_STORE_B64  1, 4, 62, 0x008
.m3_after_pfx:
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_CMP_GT_U32_E32  R_IMM(64), 0
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m3_st_dn
    R4_DS_LOAD_B32       4, 2, 0x1040
    R4_DS_LOAD_B32       5, 2, 0x1140
    R4_DS_LOAD_B32       6, 2, 0x0000
    R4_S_WAIT_DSCNT      0
    R4_GLOBAL_STORE_B32  2, 4, 62, 0x210
    R4_GLOBAL_STORE_B32  2, 5, 62, 0x310
    R4_GLOBAL_STORE_B32  2, 6, 62, 0x410
.m3_st_dn:
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_BRANCH          .done

; ============================================================================
; MODE 4: (64*B)-WG Parallel Fine Emit (hi10==c1 && mid10>=c2) with Early Exit
; ============================================================================
.mode4_emit_fine:
    R4_S_LSHR_B32        20, 2, R_IMM(6)
    R4_S_AND_B32         21, 2, R_IMM(63)
    R4_S_CMP_LT_U32      20, 18
    R4_S_CBRANCH_SCC0    .done

    R4_S_MOV_B32         62, 56
    R4_S_MOV_B32         63, 57
    R4_S_MOV_B32_LIT     24, SCR_META_OFF
    PF_S_ADD64_U32       62, 24
    R4_S_LSHL_B32        24, 20, R_IMM(11)
    PF_S_ADD64_U32       62, 24

    R4_S_LOAD_B128       68, 62, 0
    R4_S_LSHL_B32        24, 21, R_IMM(2)
    R4_S_MOV_B32         60, 62
    R4_S_MOV_B32         61, 63
    PF_S_ADD64_U32       60, 24
    R4_S_LOAD_B32        28, 60, 0x210
    R4_S_LOAD_B32        32, 60, 0x310
    R4_S_LOAD_B32        38, 60, 0x410
    R4_S_WAIT_KMCNT      0
    R4_S_MOV_B32         34, 68
    R4_S_MOV_B32         35, 69
    R4_S_MOV_B32         36, 70

    R4_S_CMP_EQ_U32      34, R_NEG(1)
    R4_S_CBRANCH_SCC1    .done
    R4_S_CMP_LT_U32      35, 17
    R4_S_CBRANCH_SCC0    .done
    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC1    .done

    R4_S_MOV_B32_LIT     24, 0xFFF
    R4_S_AND_B32         25, 38, 24
    R4_S_ADD_CO_U32      72, 28, 25
    R4_S_LSHR_B32        25, 38, R_IMM(12)
    R4_S_ADD_CO_U32      73, 32, 25

    R4_S_LSHL_B32        39, 34, R_IMM(10)
    R4_S_OR_B32          39, 39, 36
    R4_S_ADD_CO_U32      66, 39, R_IMM(1)
    R4_S_SUB_CO_U32      66, R_IMM(0), 66
    R4_S_MOV_B32_LIT     67, 1023
    R4_S_SUB_CO_U32      67, 67, 36

    ; Contiguous slice (multiple of 16) matching Mode 0
    R4_S_ADD_CO_U32      23, 16, 18
    R4_S_MOV_B32_LIT     48, 1023
    R4_S_ADD_CO_U32      48, 23, 48
    R4_S_LSHR_B32        48, 48, R_IMM(10)
    R4_S_LSHL_B32        48, 48, R_IMM(4)
    R4_S_ADD_CO_U32      16, 16, 20
    R4_S_ADD_CO_U32      16, 16, R_IMM(1)
    R4_S_MUL_I32         24, 21, 48
    R4_S_ADD_CO_U32      49, 24, 48
    PF_S_MIN_U32         49, 49, 16
    R4_S_CMP_LT_U32      24, 49
    R4_S_CBRANCH_SCC0    .done

    R4_S_MUL_I32         25, 20, 58
    PF_S_ADD64_U32       12, 25
    R4_S_LSHL_B32        25, 17, R_IMM(2)
    R4_S_MUL_I32         25, 20, 25
    PF_S_ADD64_U32       14, 25

    R4_V_LSHRREV_B32_E32 22, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 3, 22
    R4_V_LSHLREV_B32_E32 22, R_IMM(3), 22
    R4_V_AND_B32_E32     23, R_IMM(31), 0
    R4_V_LSHLREV_B32_E32 24, R_IMM(3), 23
    R4_V_LSHLREV_B32_E32 12, R_IMM(2), 0
    R4_V_LSHLREV_B32_E32 13, R_IMM(4), 0
    R4_S_MOV_B32         29, R_IMM(0)
    R4_S_MOV_B32_LIT     47, 1024
    R4_S_MOV_B32_LIT     48, 256

    R4_S_SUB_CO_U32      36, 49, 24
    R4_S_MOV_B32_LIT     25, 0xFFFFFC00
    R4_S_AND_B32         36, 36, 25
    R4_S_ADD_CO_U32      36, 24, 36

%macro M4_PROC_B128 2
    R4_V_ADD_NC_U32_E32  14, 24, 12
%assign _e 0
%rep 4
    FLOAT_SORT_KEY       ((%1) + _e), 8
    R4_V_LSHRREV_B32_E32 1, R_IMM(12), 8
    R4_V_ADD_NC_U32_E32  9, 66, 1
    R4_V_CMP_GT_U32_E32  67, 9
    R4_S_MOV_B32         (40 + _e), S_VCC_LO
    R4_V_CMP_EQ_U32_E32  39, 1
    R4_S_MOV_B32         (50 + _e), S_VCC_LO
%assign _e (_e + 1)
%endrep

    PF_S_BCNT1_I32_B32   44, 40
    PF_S_BCNT1_I32_B32   30, 41
    R4_S_ADD_CO_U32      44, 44, 30
    PF_S_BCNT1_I32_B32   30, 42
    R4_S_ADD_CO_U32      44, 44, 30
    PF_S_BCNT1_I32_B32   30, 43
    R4_S_ADD_CO_U32      44, 44, 30

    PF_S_BCNT1_I32_B32   54, 50
    PF_S_BCNT1_I32_B32   30, 51
    R4_S_ADD_CO_U32      54, 54, 30
    PF_S_BCNT1_I32_B32   30, 52
    R4_S_ADD_CO_U32      54, 54, 30
    PF_S_BCNT1_I32_B32   30, 53
    R4_S_ADD_CO_U32      54, 54, 30

    PF_V_MBCNT_LO_U32_B32 15, 40, R_IMM(0)
    PF_V_MBCNT_LO_U32_B32 15, 41, R_VSRC(15)
    PF_V_MBCNT_LO_U32_B32 15, 42, R_VSRC(15)
    PF_V_MBCNT_LO_U32_B32 15, 43, R_VSRC(15)

    PF_V_MBCNT_LO_U32_B32 25, 50, R_IMM(0)
    PF_V_MBCNT_LO_U32_B32 25, 51, R_VSRC(25)
    PF_V_MBCNT_LO_U32_B32 25, 52, R_VSRC(25)
    PF_V_MBCNT_LO_U32_B32 25, 53, R_VSRC(25)

    M2_WAVE_SCAN_8_DUAL
    R4_V_ADD_NC_U32_E32  15, 44, 15
    R4_V_ADD_NC_U32_E32  25, 54, 25

%assign _e 0
%rep 4
    R4_S_CMP_EQ_U32      (40 + _e), R_IMM(0)
    R4_S_CBRANCH_SCC1    .%[%2]_gt_sk_%[_e]
    R4_S_AND_SAVEEXEC_B32 26, (40 + _e)
    R4_V_CMP_GT_U32_E32  72, 15
    R4_S_AND_SAVEEXEC_B32 27, S_VCC_LO
    R4_V_LSHLREV_B32_E32 26, R_IMM(2), 15
%if _e == 0
    R4_GLOBAL_STORE_B32  26, 14, 14, 0
%else
    R4_V_ADD_NC_U32_E32  27, R_IMM(_e), 14
    R4_GLOBAL_STORE_B32  26, 27, 14, 0
%endif
    R4_S_MOV_B32         S_EXEC_LO, 27
    R4_V_ADD_NC_U32_E32  15, R_IMM(1), 15
    R4_S_MOV_B32         S_EXEC_LO, 26
.%[%2]_gt_sk_%[_e]:

    R4_S_CMP_EQ_U32      (50 + _e), R_IMM(0)
    R4_S_CBRANCH_SCC1    .%[%2]_eq_sk_%[_e]
    R4_S_AND_SAVEEXEC_B32 26, (50 + _e)
    R4_V_CMP_GT_U32_E32  73, 25
    R4_S_AND_SAVEEXEC_B32 27, S_VCC_LO
    R4_V_LSHLREV_B32_E32 26, R_IMM(2), 25
%if _e == 0
    R4_GLOBAL_STORE_B32  26, 14, 14, 0
%else
    R4_V_ADD_NC_U32_E32  27, R_IMM(_e), 14
    R4_GLOBAL_STORE_B32  26, 27, 14, 0
%endif
    R4_S_MOV_B32         S_EXEC_LO, 27
    R4_V_ADD_NC_U32_E32  25, R_IMM(1), 25
    R4_S_MOV_B32         S_EXEC_LO, 26
.%[%2]_eq_sk_%[_e]:
%assign _e (_e + 1)
%endrep
%endmacro

    R4_S_CMP_LT_U32      24, 36
    R4_S_CBRANCH_SCC0    .m4_tail
    R4_S_LSHL_B32        25, 24, R_IMM(2)
    R4_V_ADD_NC_U32_E32  10, 25, 13
    R4_GLOBAL_LOAD_B128  4,  10, 12, 0

.m4_b128_lp:
    R4_S_ADD_CO_U32      55, 24, 47
    R4_S_CMP_LT_U32      55, 36
    R4_S_CBRANCH_SCC0    .m4_last1
    R4_S_LSHL_B32        25, 55, R_IMM(2)
    R4_V_ADD_NC_U32_E32  10, 25, 13
    R4_GLOBAL_LOAD_B128  16, 10, 12, 0
    R4_S_WAIT_LOADCNT    1
    R4_S_BRANCH          .m4_p1
.m4_last1:
    R4_S_WAIT_LOADCNT    0
.m4_p1:
    M4_PROC_B128         4, m4a
    R4_S_CMP_LT_U32      28, 72
    R4_S_CBRANCH_SCC1    .m4_c1
    R4_S_CMP_LT_U32      32, 73
    R4_S_CBRANCH_SCC0    .done
.m4_c1:
    R4_S_MOV_B32         24, 55
    R4_S_CMP_LT_U32      24, 36
    R4_S_CBRANCH_SCC0    .m4_tail

    R4_S_ADD_CO_U32      55, 24, 47
    R4_S_CMP_LT_U32      55, 36
    R4_S_CBRANCH_SCC0    .m4_last2
    R4_S_LSHL_B32        25, 55, R_IMM(2)
    R4_V_ADD_NC_U32_E32  10, 25, 13
    R4_GLOBAL_LOAD_B128  4,  10, 12, 0
    R4_S_WAIT_LOADCNT    1
    R4_S_BRANCH          .m4_p2
.m4_last2:
    R4_S_WAIT_LOADCNT    0
.m4_p2:
    M4_PROC_B128         16, m4b
    R4_S_CMP_LT_U32      28, 72
    R4_S_CBRANCH_SCC1    .m4_c2
    R4_S_CMP_LT_U32      32, 73
    R4_S_CBRANCH_SCC0    .done
.m4_c2:
    R4_S_MOV_B32         24, 55
    R4_S_CMP_LT_U32      24, 36
    R4_S_CBRANCH_SCC1    .m4_b128_lp

.m4_tail:
    R4_S_CMP_LT_U32      24, 49
    R4_S_CBRANCH_SCC0    .done
    R4_S_CMP_LT_U32      28, 72
    R4_S_CBRANCH_SCC1    .m4_t_go
    R4_S_CMP_LT_U32      32, 73
    R4_S_CBRANCH_SCC0    .done
.m4_t_go:
    R4_V_ADD_NC_U32_E32  14, 24, 0
    R4_S_MOV_B32         40, R_IMM(0)
    R4_S_MOV_B32         50, R_IMM(0)
    R4_V_CMP_GT_U32_E32  49, 14
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m4_t_ld_dn
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 14
    R4_GLOBAL_LOAD_B32   4,  10, 12, 0
    R4_S_WAIT_LOADCNT    0
    FLOAT_SORT_KEY       4,  8
    R4_V_LSHRREV_B32_E32 1,  R_IMM(12), 8
    R4_V_ADD_NC_U32_E32  9,  66, 1
    R4_V_CMP_GT_U32_E32  67, 9
    R4_S_MOV_B32         40, S_VCC_LO
    R4_V_CMP_EQ_U32_E32  39, 1
    R4_S_MOV_B32         50, S_VCC_LO
.m4_t_ld_dn:
    R4_S_MOV_B32         S_EXEC_LO, 25
    PF_S_BCNT1_I32_B32   44, 40
    PF_S_BCNT1_I32_B32   54, 50
    PF_V_MBCNT_LO_U32_B32 15, 40, R_IMM(0)
    PF_V_MBCNT_LO_U32_B32 25, 50, R_IMM(0)
    M2_WAVE_SCAN_8_DUAL

    R4_S_CMP_EQ_U32      40, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m4_t_eq
    R4_V_ADD_NC_U32_E32  15, 44, 15
    R4_S_AND_SAVEEXEC_B32 26, 40
    R4_V_CMP_GT_U32_E32  72, 15
    R4_S_AND_SAVEEXEC_B32 27, S_VCC_LO
    R4_V_LSHLREV_B32_E32 26, R_IMM(2), 15
    R4_GLOBAL_STORE_B32  26, 14, 14, 0
    R4_S_MOV_B32         S_EXEC_LO, 27
    R4_S_MOV_B32         S_EXEC_LO, 26
.m4_t_eq:
    R4_S_CMP_EQ_U32      50, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m4_t_nx
    R4_V_ADD_NC_U32_E32  25, 54, 25
    R4_S_AND_SAVEEXEC_B32 26, 50
    R4_V_CMP_GT_U32_E32  73, 25
    R4_S_AND_SAVEEXEC_B32 27, S_VCC_LO
    R4_V_LSHLREV_B32_E32 26, R_IMM(2), 25
    R4_GLOBAL_STORE_B32  26, 14, 14, 0
    R4_S_MOV_B32         S_EXEC_LO, 27
    R4_S_MOV_B32         S_EXEC_LO, 26
.m4_t_nx:
    R4_S_ADD_CO_U32      24, 24, 48
    R4_S_BRANCH          .m4_tail

; ============================================================================
; MODE 5: B-WG 1-Dispatch L2-Hot Top-2048 (Fast 2-Pass Path for max_seq <= 8192)
;   LDS: 0x0000..0x0FFF hist[1024] (then 0..127 dual wave scan), 0x1000..0x100F meta
; ============================================================================
.mode5_small_topk:
    R4_S_CMP_LT_U32      2, 18
    R4_S_CBRANCH_SCC0    .done

    R4_S_ADD_CO_U32      16, 16, 2
    R4_S_ADD_CO_U32      16, 16, R_IMM(1)           ; seq_len_b
    R4_S_MUL_I32         24, 2, 58
    PF_S_ADD64_U32       12, 24
    R4_S_LSHL_B32        24, 17, R_IMM(2)
    R4_S_MUL_I32         24, 2, 24
    PF_S_ADD64_U32       14, 24
    R4_S_MOV_B32_LIT     24, 262144
    R4_S_MUL_I32         24, 2, 24
    PF_S_ADD64_U32       56, 24

    R4_S_CMP_LT_U32      17, 16
    R4_S_CBRANCH_SCC1    .m5_sparse

    R4_V_MOV_B32_E32     1, R_VSRC(0)
    R4_S_MOV_B32_LIT     20, 256
    R4_V_MOV_B32_E32     3, R_NEG(1)
.m5_dense_lp:
    R4_V_CMP_GT_U32_E32  17, 1
    R4_S_AND_SAVEEXEC_B32 21, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m5_dense_dn
    R4_V_CMP_GT_U32_E32  16, 1
    R4_V_CNDMASK_B32_E32 2, R_VSRC(3), 1
    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 1
    R4_GLOBAL_STORE_B32  4, 2, 14, 0
    R4_S_MOV_B32         S_EXEC_LO, 21
    R4_V_ADD_NC_U32_E32  1, 20, 1
    R4_S_BRANCH          .m5_dense_lp
.m5_dense_dn:
    R4_S_MOV_B32         S_EXEC_LO, 21
    R4_S_BRANCH          .done

.m5_sparse:
    ; 1. Reduce wg_coarse_hist[b, 0..63, 0..1023] -> LDS[0..0xFFF]
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 0
    R4_V_MOV_B32_E32     4, R_IMM(0)
    R4_V_MOV_B32_E32     5, R_IMM(0)
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_V_MOV_B32_E32     7, R_IMM(0)
    R4_S_MOV_B32         24, R_IMM(0)
    R4_S_MOV_B32_LIT     25, 4096
.m5_red_lp:
    R4_GLOBAL_LOAD_B32   8,  2, 56, 0
    R4_GLOBAL_LOAD_B32   9,  2, 56, 1024
    R4_GLOBAL_LOAD_B32   10, 2, 56, 2048
    R4_GLOBAL_LOAD_B32   11, 2, 56, 3072
    PF_S_ADD64_U32       56, 25
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_NC_U32_E32  4, R_VSRC(4), 8
    R4_V_ADD_NC_U32_E32  5, R_VSRC(5), 9
    R4_V_ADD_NC_U32_E32  6, R_VSRC(6), 10
    R4_V_ADD_NC_U32_E32  7, R_VSRC(7), 11
    R4_S_ADD_CO_U32      24, 24, R_IMM(1)
    R4_S_CMP_LT_U32      24, R_IMM(64)
    R4_S_CBRANCH_SCC1    .m5_red_lp

    R4_DS_STORE_B32      2, 4, 0x0000
    R4_DS_STORE_B32      2, 5, 0x0400
    R4_DS_STORE_B32      2, 6, 0x0800
    R4_DS_STORE_B32      2, 7, 0x0C00
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Scan coarse hist -> c1 (0x1000), gt1 (0x1004)
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m5_after_s1
    R4_S_MOV_B32_LIT     26, 1023
    R4_S_MOV_B32         27, R_IMM(0)
    R4_S_MOV_B32         28, R_IMM(0)
    R4_S_MOV_B32         29, R_IMM(0)
.m5_s1_lp:
    R4_S_LSHL_B32        30, 26, R_IMM(2)
    R4_V_MOV_B32_E32     1, 30
    R4_DS_LOAD_B32       3, 1, 0x0000
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 31, 3
    R4_S_ADD_CO_U32      32, 27, 31
    R4_S_CMP_GE_U32      32, 17
    R4_S_CBRANCH_SCC1    .m5_s1_hit
    R4_S_MOV_B32         27, 32
    R4_S_SUB_CO_U32      26, 26, R_IMM(1)
    PF_S_CMP_GE_I32      26, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m5_s1_lp
    R4_S_BRANCH          .m5_s1_st
.m5_s1_hit:
    R4_S_MOV_B32         28, 26
    R4_S_MOV_B32         29, 27
.m5_s1_st:
    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_V_MOV_B32_E32     3, 28
    R4_V_MOV_B32_E32     4, 29
    R4_DS_STORE_B32      1, 3, 0x1000
    R4_DS_STORE_B32      1, 4, 0x1004
.m5_after_s1:
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_DS_STORE_B32      2, 3, 0x0000
    R4_DS_STORE_B32      2, 3, 0x0400
    R4_DS_STORE_B32      2, 3, 0x0800
    R4_DS_STORE_B32      2, 3, 0x0C00
    R4_DS_LOAD_B32       4, 3, 0x1000
    R4_DS_LOAD_B32       5, 3, 0x1004
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 34, 4                    ; c1
    R4_V_READFIRSTLANE_B32 35, 5                    ; gt1
    R4_S_BARRIER

    ; 2. Fine 10-bit hist over scores[0..seq_len-1] via B128
    R4_V_LSHLREV_B32_E32 13, R_IMM(4), 0
    R4_S_MOV_B32_LIT     47, 1024
    R4_S_MOV_B32_LIT     48, 256
    R4_S_MOV_B32_LIT     36, 0xFFFFFC00
    R4_S_AND_B32         36, 16, 36                 ; full_end
    R4_S_MOV_B32         24, R_IMM(0)
    R4_S_CMP_LT_U32      24, 36
    R4_S_CBRANCH_SCC0    .m5_p2_tail
.m5_p2_b128:
    R4_S_LSHL_B32        25, 24, R_IMM(2)
    R4_V_ADD_NC_U32_E32  10, 25, 13
    R4_GLOBAL_LOAD_B128  4,  10, 12, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_MOV_B32_E32     11, R_IMM(1)
%assign _e 0
%rep 4
    FLOAT_SORT_KEY       (4 + _e), 8
    R4_V_LSHRREV_B32_E32 9, R_IMM(22), 8
    R4_V_CMP_EQ_U32_E32  34, 9
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m5_p2_sk_%[_e]
    R4_V_BFE_U32         10, R_VSRC(8), R_IMM(12), R_IMM(10)
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 10
    PF_DS_ADD_U32        10, 11, 0x0000
.m5_p2_sk_%[_e]:
    R4_S_MOV_B32         S_EXEC_LO, 26
%assign _e (_e + 1)
%endrep
    R4_S_ADD_CO_U32      24, 24, 47
    R4_S_CMP_LT_U32      24, 36
    R4_S_CBRANCH_SCC1    .m5_p2_b128

.m5_p2_tail:
    R4_S_CMP_LT_U32      24, 16
    R4_S_CBRANCH_SCC0    .m5_p2_dn
    R4_V_ADD_NC_U32_E32  1, 24, 0
    R4_V_CMP_GT_U32_E32  16, 1
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m5_p2_tnx
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 1
    R4_GLOBAL_LOAD_B32   4, 10, 12, 0
    R4_S_WAIT_LOADCNT    0
    FLOAT_SORT_KEY       4, 8
    R4_V_LSHRREV_B32_E32 9, R_IMM(22), 8
    R4_V_CMP_EQ_U32_E32  34, 9
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m5_p2_tsk
    R4_V_BFE_U32         10, R_VSRC(8), R_IMM(12), R_IMM(10)
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 10
    R4_V_MOV_B32_E32     11, R_IMM(1)
    PF_DS_ADD_U32        10, 11, 0x0000
.m5_p2_tsk:
    R4_S_MOV_B32         S_EXEC_LO, 26
.m5_p2_tnx:
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_ADD_CO_U32      24, 24, 48
    R4_S_BRANCH          .m5_p2_tail
.m5_p2_dn:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Scan fine hist -> cutoff20 (s39), gt20 (s72)
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m5_after_s2
    R4_S_MOV_B32         27, 35
    R4_S_MOV_B32_LIT     26, 1023
    R4_S_MOV_B32         28, R_IMM(0)
.m5_s2_lp:
    R4_S_LSHL_B32        30, 26, R_IMM(2)
    R4_V_MOV_B32_E32     1, 30
    R4_DS_LOAD_B32       3, 1, 0x0000
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 31, 3
    R4_S_ADD_CO_U32      32, 27, 31
    R4_S_CMP_GE_U32      32, 17
    R4_S_CBRANCH_SCC1    .m5_s2_hit
    R4_S_MOV_B32         27, 32
    R4_S_SUB_CO_U32      26, 26, R_IMM(1)
    PF_S_CMP_GE_I32      26, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m5_s2_lp
    R4_S_BRANCH          .m5_s2_st
.m5_s2_hit:
    R4_S_MOV_B32         28, 26
.m5_s2_st:
    R4_S_LSHL_B32        29, 34, R_IMM(10)
    R4_S_OR_B32          29, 29, 28
    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_V_MOV_B32_E32     3, 29
    R4_V_MOV_B32_E32     4, 27
    R4_DS_STORE_B32      1, 3, 0x1000
    R4_DS_STORE_B32      1, 4, 0x1004
.m5_after_s2:
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_DS_LOAD_B32       4, 3, 0x1000
    R4_DS_LOAD_B32       5, 3, 0x1004
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 39, 4                    ; s39 = cutoff20
    R4_V_READFIRSTLANE_B32 72, 5                    ; s72 = gt20
    R4_S_BARRIER

    ; 3. Single fused B128 pass over scores[0..seq_len-1]: hi20 > cutoff20 & hi20 == cutoff20
    R4_V_LSHRREV_B32_E32 22, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 3, 22
    R4_V_LSHLREV_B32_E32 22, R_IMM(3), 22
    R4_V_AND_B32_E32     23, R_IMM(31), 0
    R4_V_LSHLREV_B32_E32 24, R_IMM(3), 23
    R4_V_LSHLREV_B32_E32 12, R_IMM(2), 0
    R4_S_MOV_B32         28, R_IMM(0)               ; cur_gt = 0
    R4_S_MOV_B32         32, 72                     ; cur_eq = gt20
    R4_S_MOV_B32         73, 17                     ; eq_end = topk
    R4_S_MOV_B32         29, R_IMM(0)
    R4_S_MOV_B32         24, R_IMM(0)
    ; Reuse M4_PROC_B128 with s66 = -(cutoff20+1), s67 = 0xFFFFF - cutoff20 (all hi20 > cutoff20).
    R4_S_ADD_CO_U32      66, 39, R_IMM(1)
    R4_S_SUB_CO_U32      66, R_IMM(0), 66
    R4_S_MOV_B32_LIT     67, 0x000FFFFF
    R4_S_SUB_CO_U32      67, 67, 39
    R4_S_MOV_B32         49, 16                     ; p_end = seq_len_b
    R4_S_CMP_LT_U32      24, 36
    R4_S_CBRANCH_SCC0    .m4_tail
    R4_S_LSHL_B32        25, 24, R_IMM(2)
    R4_V_ADD_NC_U32_E32  10, 25, 13
    R4_GLOBAL_LOAD_B128  4,  10, 12, 0
    R4_S_BRANCH          .m4_b128_lp

.done:
    R4_S_WAIT_LOADCNT    0
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
