; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_dsa_score_topk.asm - RDNA4 (gfx1201) 64-CU Split-S
;   Hardware-FP8 Lightning Indexer (B = 1..4 Shared K-Read) + B128 Radix Top-2048
;
; Mode 0 (Pass 0 — Score + Per-WG Coarse Histogram):
;   - 64 WGs x 256 threads (8 Wave32s/WG); 1 Wave32 = 1 KV pos p = wg*8 + wave, stride 512.
;   - 4 contiguous FP8 bytes/lane decoded via v_cvt_pk_f32_fp8_lo/hi; q_idx in v32..v95.
;   - Shared k_idx_cache read scores B=1..4 tokens with causal bound p < start_pos + b + 1.
;   - Writes scores[b, p] and wg_hist[b, wg_id, 0..1023]. Launch: 64*256, 256, 16384B LDS.
; Mode 1 (Pass 1 — Parallel B-WG Hist Reduce + B128 Fine Hist + Emit Top-2048):
;   - B WGs x 256 threads; reduces wg_hist -> coarse c1, gt1; 4x b128 scans -> fine top-2048.
;   - Launch: B*256, 256, 4160B LDS.
;
; Kernarg (80B): +0x00 q_idx(f32[B,4,128]), +0x08 w_idx(f32[B,4]),
;   +0x10 k_idx_cache(u8[max_seq,128]), +0x18 k_idx_scale(f32[max_seq]),
;   +0x20 scores_scratch, +0x28 topk_indices(i32[B,topk]), +0x30 start_pos,
;   +0x34 topk(2048), +0x38 B(1..4), +0x3C mode(0/1), +0x40 wg_hist(u32[B,64,1024]),
;   +0x48 scores_stride_bytes, +0x4C reserved(0). VGPRs: 96, SGPRs: 0x80, LDS: 16384B.
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"
%include "pf_isa.inc"

RDNA4_KERNEL_DESC 256, 80, 16384, 96, 0, 0x80
times (256 - 64) db 0

; Order-preserving IEEE754 float -> u32 sort key (uses v21, s45=0x80000000)
%macro FLOAT_SORT_KEY 2
    R4_V_ASHRREV_I32_E32 21, R_IMM(31), %1
    R4_V_OR_B32_E32      21, 45, 21
    R4_V_XOR_B32_E32     %2, R_VSRC(21), %1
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

; ============================================================================
; Prologue & Mode Dispatch
; ============================================================================
    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = wg_id
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=q, s[6:7]=w, s[8:9]=k_cache, s[10:11]=k_scale
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=scores, s[14:15]=topk_idx, s16=start_pos, s17=topk, s18=B, s19=mode
    R4_S_LOAD_B128       56, 0, 64                  ; s[56:57]=wg_hist, s58=scores_stride_bytes
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32_LIT     45, 0x80000000
    R4_S_MOV_B32_LIT     46, 0xF149F2CA             ; -1e30f

    R4_S_CMP_EQ_U32      19, R_IMM(1)
    R4_S_CBRANCH_SCC1    .mode1_reduce_emit

; ============================================================================
; MODE 0: 64-WG Coalesced HW-FP8 Scoring + Per-WG Coarse Histogram
; ============================================================================
    ; Wave & lane geometry
    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2, R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 3, 2                     ; s3 = wave (0..7)

    ; Zero LDS hist[0..B-1, 0..1023] (4096B per b at LDS + b*4096)
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 0             ; tid * 4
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

    ; Load w_idx[0..B-1, 0..3] * (1/(4*sqrt(128))) into SGPRs s64..s79
    ; Load q_idx[0..B-1, 0..3, lane*4..+3] into VGPRs v32..v95
    R4_V_LSHLREV_B32_E32 2, R_IMM(4), 1             ; v2 = lane * 16 (F32 B128 offset in 128-dim head)
%assign _b 0
%rep 4
%if _b > 0
    R4_S_CMP_LT_U32      R_IMM(_b), 18
    R4_S_CBRANCH_SCC0    .m0_qw_done
%endif
    R4_S_LOAD_B128       (64 + _b * 4), 6, (_b * 16)
    R4_GLOBAL_LOAD_B128  (32 + _b * 16 + 0),  2, 4, (_b * 2048 + 0)
    R4_GLOBAL_LOAD_B128  (32 + _b * 16 + 4),  2, 4, (_b * 2048 + 512)
    R4_GLOBAL_LOAD_B128  (32 + _b * 16 + 8),  2, 4, (_b * 2048 + 1024)
    R4_GLOBAL_LOAD_B128  (32 + _b * 16 + 12), 2, 4, (_b * 2048 + 1536)
%assign _b (_b + 1)
%endrep
.m0_qw_done:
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

    ; Precompute per-token score base pointers s[80:81], s[82:83], s[84:85], s[86:87]
    R4_S_MOV_B32         80, 12
    R4_S_MOV_B32         81, 13
%assign _b 1
%rep 3
    R4_S_MOV_B32         (80 + _b * 2), (80 + (_b - 1) * 2)
    R4_S_MOV_B32         (81 + _b * 2), (81 + (_b - 1) * 2)
    PF_S_ADD64_U32       (80 + _b * 2), 58
%assign _b (_b + 1)
%endrep

    ; Precompute per-token seq_len_b = start_pos + b + 1 in s88..s91
%assign _b 0
%rep 4
    R4_S_ADD_CO_U32      (88 + _b), 16, R_IMM(_b + 1)
%assign _b (_b + 1)
%endrep

    R4_S_WAIT_LOADCNT    0
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Loop constants: v20 = 64 (bpermute lane 16), v22 = lane * 4 (k_idx byte offset), s47 = 512 (p stride)
    R4_V_MOV_B32_E32     20, R_IMM(64)
    R4_V_LSHLREV_B32_E32 22, R_IMM(2), 1            ; lane * 4
    R4_S_MOV_B32_LIT     47, 512

    ; max_seq_len = start_pos + B -> s23; p = wg_id * 8 + wave -> s24
    R4_S_ADD_CO_U32      23, 16, 18
    R4_S_LSHL_B32        24, 2, R_IMM(3)
    R4_S_ADD_CO_U32      24, 24, 3
    R4_S_CMP_LT_U32      24, 23
    R4_S_CBRANCH_SCC0    .m0_flush_hist

; Macro: score one token b (0..3) using dequantized K in v8..v11 and ks in s25
%macro M0_SCORE_TOK 1
%if %1 > 0
    R4_S_CMP_LT_U32      R_IMM(%1), 18              ; b < B?
    R4_S_CBRANCH_SCC0    .m0_p_next
%endif
    ; Skip if seq_len_b <= topk OR p >= seq_len_b
    R4_S_CMP_LT_U32      17, (88 + (%1))            ; topk < seq_len_b?
    R4_S_CBRANCH_SCC0    .m0_skip_t%[%1]
    R4_S_CMP_LT_U32      24, (88 + (%1))            ; p < seq_len_b?
    R4_S_CBRANCH_SCC0    .m0_skip_t%[%1]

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

    ; Lane 0 computes ReLU weighted sum * ks, stores scores[b, p], increments hist_lds[b, bin]
    R4_S_MOV_B32         S_EXEC_LO, R_IMM(1)
    R4_V_MAX_NUM_F32_E32 12, R_IMM(0), 12
    R4_V_MAX_NUM_F32_E32 13, R_IMM(0), 13
    R4_V_MAX_NUM_F32_E32 14, R_IMM(0), 14
    R4_V_MAX_NUM_F32_E32 15, R_IMM(0), 15
    R4_V_MUL_F32_E32     12, (64 + (%1) * 4 + 0), 12
    R4_V_FMAC_F32_E32    12, (64 + (%1) * 4 + 1), 13
    R4_V_FMAC_F32_E32    12, (64 + (%1) * 4 + 2), 14
    R4_V_FMAC_F32_E32    12, (64 + (%1) * 4 + 3), 15
    R4_V_MUL_F32_E32     12, 25, 12                 ; *= cur_ks
    PF_V_CMP_NEQ_F32_E32 R_VSRC(12), 12
    R4_V_MOV_B32_E32     13, 46
    R4_V_CNDMASK_B32_E32 12, R_VSRC(12), 13         ; NaN -> -1e30f
    R4_GLOBAL_STORE_B32  23, 12, (80 + (%1) * 2), 0 ; scores[b, p]
    FLOAT_SORT_KEY       12, 13
    R4_V_LSHRREV_B32_E32 13, R_IMM(22), 13
    R4_V_LSHLREV_B32_E32 13, R_IMM(2),  13
    R4_V_MOV_B32_E32     14, R_IMM(1)
    PF_DS_ADD_U32        13, 14, ((%1) * 4096)
    R4_S_MOV_B32         S_EXEC_LO, R_NEG(1)
.m0_skip_t%[%1]:
%endmacro

    ; Software-pipelined prologue: prefetch first key p into v4 (FP8) and s26 (ks)
    R4_S_LSHL_B32        25, 24, R_IMM(7)           ; p * 128
    R4_V_ADD_NC_U32_E32  3,  25, 22                 ; p*128 + lane*4
    R4_GLOBAL_LOAD_B32   4,  3,  8, 0               ; 4 FP8 bytes/lane = 128B/wave
    R4_S_LSHL_B32        27, 24, R_IMM(2)           ; p * 4
    R4_S_MOV_B32         28, 10
    R4_S_MOV_B32         29, 11
    PF_S_ADD64_U32       28, 27
    R4_S_LOAD_B32        26, 28, 0                  ; s26 = ks[p]

.m0_p_lp:
    R4_S_LSHL_B32        27, 24, R_IMM(2)
    R4_V_MOV_B32_E32     23, 27                     ; v23 = p * 4 (score store offset)

    R4_S_WAIT_LOADCNT    0
    R4_S_WAIT_KMCNT      0

    ; Capture current ks -> s25 and decode current FP8 -> v8..v11
    R4_S_MOV_B32         25, 26
    PF_V_CVT_PK_F32_FP8_LO 8,  R_VSRC(4)            ; v8, v9
    PF_V_CVT_PK_F32_FP8_HI 10, R_VSRC(4)            ; v10, v11

    ; Prefetch NEXT key (next_p = p + 512) into v4 & s26 while scoring current key p!
    R4_S_ADD_CO_U32      30, 24, 47                 ; s30 = next_p = p + 512
    R4_S_CMP_LT_U32      30, 23
    R4_S_CBRANCH_SCC0    .m0_no_pf
    R4_S_LSHL_B32        27, 30, R_IMM(7)           ; next_p * 128
    R4_V_ADD_NC_U32_E32  3,  27, 22
    R4_GLOBAL_LOAD_B32   4,  3,  8, 0
    R4_S_LSHL_B32        27, 30, R_IMM(2)           ; next_p * 4
    R4_S_MOV_B32         28, 10
    R4_S_MOV_B32         29, 11
    PF_S_ADD64_U32       28, 27
    R4_S_LOAD_B32        26, 28, 0
.m0_no_pf:

    M0_SCORE_TOK         0
    M0_SCORE_TOK         1
    M0_SCORE_TOK         2
    M0_SCORE_TOK         3

.m0_p_next:
    R4_S_MOV_B32         24, 30                     ; p = next_p
    R4_S_CMP_LT_U32      24, 23
    R4_S_CBRANCH_SCC1    .m0_p_lp

.m0_flush_hist:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Store hist_lds[b, 0..1023] -> wg_hist[b * 262144 + wg_id * 4096]
    R4_S_LSHL_B32        24, 2, R_IMM(12)           ; wg_id * 4096
    PF_S_ADD64_U32       56, 24
    R4_S_MOV_B32_LIT     25, 262144                 ; 64 * 4096
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 0             ; tid * 4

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
; MODE 1: Parallel B-WG Histogram Reduce + 4x-B128 Fine Hist + Exact Top-2048 Emit
;   s2 = b (0..B-1), LDS[0x0000..0x0FFF] = hist[1024], LDS[0x1000..0x100F] = meta
; ============================================================================
.mode1_reduce_emit:
    R4_S_CMP_LT_U32      2, 18
    R4_S_CBRANCH_SCC0    .done

    ; seq_len = start_pos + b + 1 -> s16
    R4_S_ADD_CO_U32      16, 16, 2
    R4_S_ADD_CO_U32      16, 16, R_IMM(1)

    ; Advance scores += b * scores_stride_bytes, topk_idx += b * topk * 4, wg_hist += b * 262144
    R4_S_MUL_I32         24, 2, 58
    PF_S_ADD64_U32       12, 24
    R4_S_LSHL_B32        24, 17, R_IMM(2)
    R4_S_MUL_I32         24, 2, 24
    PF_S_ADD64_U32       14, 24
    R4_S_MOV_B32_LIT     24, 262144
    R4_S_MUL_I32         24, 2, 24
    PF_S_ADD64_U32       56, 24

    ; Fast dense path: seq_len <= topk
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
    R4_S_BRANCH          .done

.m1_sparse:
    ; 1. Reduce wg_hist[0..63, 0..1023] -> LDS hist[0..1023] (4 bins/thread, 64 iters)
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 0             ; tid * 4
    R4_V_MOV_B32_E32     4, R_IMM(0)
    R4_V_MOV_B32_E32     5, R_IMM(0)
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_V_MOV_B32_E32     7, R_IMM(0)
    R4_S_MOV_B32         24, R_IMM(0)               ; w = 0..63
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

    ; 2. Thread 0 scans coarse hist[1023..0] -> c1, gt1
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_after_s1

    R4_S_MOV_B32_LIT     26, 1023
    R4_S_MOV_B32         27, R_IMM(0)               ; cum
    R4_S_MOV_B32         28, R_IMM(0)               ; c1
    R4_S_MOV_B32         29, R_IMM(0)               ; gt1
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
    R4_DS_STORE_B32      1, 3, 0x1000               ; s_c1
    R4_DS_STORE_B32      1, 4, 0x1004               ; s_gt1
.m1_after_s1:
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Clear LDS hist[0..1023] & read c1 -> s34
    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_DS_STORE_B32      2, 3, 0x0000
    R4_DS_STORE_B32      2, 3, 0x0400
    R4_DS_STORE_B32      2, 3, 0x0800
    R4_DS_STORE_B32      2, 3, 0x0C00
    R4_DS_LOAD_B32       4, 3, 0x1000
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 34, 4                    ; s34 = c1
    R4_S_BARRIER

    ; 3. Fine 10-bit Histogram using 2x-pipelined 4x-B128 loads (2048 floats/iter)
    ;    full_end = seq_len & ~1023 -> s36; v12 = tid * 4, v13 = tid * 16
    R4_S_MOV_B32_LIT     36, 0xFFFFFC00             ; ~1023
    R4_S_AND_B32         36, 16, 36                 ; s36 = full_end (multiple of 1024)
    R4_S_MOV_B32_LIT     47, 1024
    R4_S_MOV_B32_LIT     48, 256
    R4_V_LSHLREV_B32_E32 12, R_IMM(2), 0            ; tid * 4
    R4_V_LSHLREV_B32_E32 13, R_IMM(4), 0            ; tid * 16

    R4_S_MOV_B32         24, R_IMM(0)               ; base_p = 0, 1024, ...
    R4_S_CMP_LT_U32      24, 36
    R4_S_CBRANCH_SCC0    .m1_p2_tail
    ; Prefetch first 1024-float block into v[4:7]
    R4_GLOBAL_LOAD_B128  4,  13, 12, 0
.m1_p2_b128:
    R4_S_ADD_CO_U32      25, 24, 47                 ; next_base = base_p + 1024
    R4_S_CMP_LT_U32      25, 36
    R4_S_CBRANCH_SCC0    .m1_p2_last
    R4_S_LSHL_B32        27, 25, R_IMM(2)
    R4_V_ADD_NC_U32_E32  10, 27, 13
    R4_GLOBAL_LOAD_B128  16, 10, 12, 0              ; prefetch next 1024 floats -> v[16:19]
    R4_S_WAIT_LOADCNT    1                          ; wait only for current v[4:7]!
    R4_S_BRANCH          .m1_p2_proc
.m1_p2_last:
    R4_S_WAIT_LOADCNT    0
.m1_p2_proc:
%assign _e 0
%rep 4
    FLOAT_SORT_KEY       (4 + _e), 8
    R4_V_LSHRREV_B32_E32 9, R_IMM(22), 8
    R4_V_CMP_EQ_U32_E32  34, 9
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_p2_sk_%[_e]
    R4_V_BFE_U32         10, R_VSRC(8), R_IMM(12), R_IMM(10)
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 10
    R4_V_MOV_B32_E32     11, R_IMM(1)
    PF_DS_ADD_U32        10, 11, 0x0000
.m1_p2_sk_%[_e]:
    R4_S_MOV_B32         S_EXEC_LO, 26
%assign _e (_e + 1)
%endrep
    R4_S_MOV_B32         24, 25
    R4_S_CMP_LT_U32      24, 36
    R4_S_CBRANCH_SCC0    .m1_p2_tail
    ; Move prefetched v[16:19] -> v[4:7] (next iter issues load before waitcnt(1))
    R4_S_ADD_CO_U32      25, 24, 47
    R4_S_CMP_LT_U32      25, 36
    R4_S_CBRANCH_SCC0    .m1_p2_last2
    R4_S_LSHL_B32        27, 25, R_IMM(2)
    R4_V_ADD_NC_U32_E32  10, 27, 13
    R4_GLOBAL_LOAD_B128  4,  10, 12, 0              ; prefetch next -> v[4:7]
    R4_S_WAIT_LOADCNT    1                          ; wait only for v[16:19]!
    R4_S_BRANCH          .m1_p2_proc2
.m1_p2_last2:
    R4_S_WAIT_LOADCNT    0
.m1_p2_proc2:
%assign _e 0
%rep 4
    FLOAT_SORT_KEY       (16 + _e), 8
    R4_V_LSHRREV_B32_E32 9, R_IMM(22), 8
    R4_V_CMP_EQ_U32_E32  34, 9
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_p2_sk2_%[_e]
    R4_V_BFE_U32         10, R_VSRC(8), R_IMM(12), R_IMM(10)
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 10
    R4_V_MOV_B32_E32     11, R_IMM(1)
    PF_DS_ADD_U32        10, 11, 0x0000
.m1_p2_sk2_%[_e]:
    R4_S_MOV_B32         S_EXEC_LO, 26
%assign _e (_e + 1)
%endrep
    R4_S_MOV_B32         24, 25
    R4_S_CMP_LT_U32      24, 36
    R4_S_CBRANCH_SCC1    .m1_p2_b128

.m1_p2_tail:
    R4_S_CMP_LT_U32      24, 16
    R4_S_CBRANCH_SCC0    .m1_p2_done
    R4_V_ADD_NC_U32_E32  1, 24, 0
    R4_V_CMP_GT_U32_E32  16, 1
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_p2_tnext
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 1
    R4_GLOBAL_LOAD_B32   4, 10, 12, 0
    R4_S_WAIT_LOADCNT    0
    FLOAT_SORT_KEY       4, 8
    R4_V_LSHRREV_B32_E32 9, R_IMM(22), 8
    R4_V_CMP_EQ_U32_E32  34, 9
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_p2_tsk
    R4_V_BFE_U32         10, R_VSRC(8), R_IMM(12), R_IMM(10)
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 10
    R4_V_MOV_B32_E32     11, R_IMM(1)
    PF_DS_ADD_U32        10, 11, 0x0000
.m1_p2_tsk:
    R4_S_MOV_B32         S_EXEC_LO, 26
.m1_p2_tnext:
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_ADD_CO_U32      24, 24, 48
    R4_S_BRANCH          .m1_p2_tail

.m1_p2_done:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; 4. Thread 0 scans fine hist[1023..0] -> cutoff20, out_cnt = 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_after_s2

    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_DS_LOAD_B32       3, 1, 0x1004               ; s_gt1
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 27, 3
    R4_S_MOV_B32_LIT     26, 1023
    R4_S_MOV_B32         28, R_IMM(0)
.m1_s2_lp:
    R4_S_LSHL_B32        30, 26, R_IMM(2)
    R4_V_MOV_B32_E32     1, 30
    R4_DS_LOAD_B32       3, 1, 0x0000
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 31, 3
    R4_S_ADD_CO_U32      32, 27, 31
    R4_S_CMP_GE_U32      32, 17
    R4_S_CBRANCH_SCC1    .m1_s2_hit
    R4_S_MOV_B32         27, 32
    R4_S_SUB_CO_U32      26, 26, R_IMM(1)
    PF_S_CMP_GE_I32      26, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m1_s2_lp
    R4_S_BRANCH          .m1_s2_st
.m1_s2_hit:
    R4_S_MOV_B32         28, 26
.m1_s2_st:
    R4_S_LSHL_B32        29, 34, R_IMM(10)
    R4_S_OR_B32          29, 29, 28
    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_V_MOV_B32_E32     3, 29
    R4_V_MOV_B32_E32     4, 27                      ; s27 = gt20 (exact count with hi20 > cutoff20)
    R4_DS_STORE_B32      1, 3, 0x1008               ; s_cutoff20
    R4_DS_STORE_B32      1, 4, 0x100C               ; s_gt20
.m1_after_s2:
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_DS_LOAD_B32       4, 3, 0x1008
    R4_DS_LOAD_B32       5, 3, 0x100C
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 35, 4                    ; s35 = cutoff20
    R4_V_READFIRSTLANE_B32 39, 5                    ; s39 = gt20

    ; Precompute wave ID (s3), wave*4 (v22), lane (v23), lane*4 (v24) for 1-barrier DPP wave scan
    R4_V_LSHRREV_B32_E32 22, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 3, 22                    ; s3 = wave (0..7)
    R4_V_LSHLREV_B32_E32 22, R_IMM(2), 22           ; v22 = wave * 4
    R4_V_AND_B32_E32     23, R_IMM(31), 0           ; v23 = lane (0..31)
    R4_V_LSHLREV_B32_E32 24, R_IMM(2), 23           ; v24 = lane * 4
    R4_S_MOV_B32         28, R_IMM(0)               ; s28 = cur_out_cnt (SGPR, uniform across all 8 waves)
    R4_S_MOV_B32         29, R_IMM(0)               ; s29 = LDS double-buffer offset (0 <-> 32)

; Macro: 1-barrier double-buffered DPP 8-wave prefix-sum over s44 (wave_cnt) -> s44 (wave_base)
; Updates s28 (cur_out_cnt) in SGPR across all 8 waves with 0 Thread-0 serialization & 1 barrier!
%macro M1_WAVE_SCAN_8 1
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 23               ; lane == 0
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_V_ADD_NC_U32_E32  10, 29, 22                 ; s29 + wave*4
    R4_V_MOV_B32_E32     11, 44
    R4_DS_STORE_B32      10, 11, 0x0000             ; wave_cnt[wave] = s44
    R4_S_MOV_B32         S_EXEC_LO, 26
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     10, R_IMM(0)
    R4_V_CMP_GT_U32_E32  R_IMM(8), 23               ; lane < 8
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_V_ADD_NC_U32_E32  11, 29, 24                 ; s29 + lane*4
    R4_DS_LOAD_B32       10, 11, 0x0000
    R4_S_WAIT_DSCNT      0
    R4_S_MOV_B32         S_EXEC_LO, 26

    R4_V_MOV_B32_E32     11, R_IMM(0)
    R4_V_CMP_GT_U32_E32  3, 23                      ; s3 (wave) > v23 (lane)
    R4_V_CNDMASK_B32_E32 11, R_VSRC(11), 10         ; v11 = (lane < wave) ? cnt[lane] : 0
    R4_V_MOV_B32_DPP     20, 10, 0x00B1
    R4_V_ADD_NC_U32_E32  10, R_VSRC(10), 20
    R4_V_MOV_B32_DPP     20, 11, 0x00B1
    R4_V_ADD_NC_U32_E32  11, R_VSRC(11), 20
    R4_V_MOV_B32_DPP     20, 10, 0x004E
    R4_V_ADD_NC_U32_E32  10, R_VSRC(10), 20
    R4_V_MOV_B32_DPP     20, 11, 0x004E
    R4_V_ADD_NC_U32_E32  11, R_VSRC(11), 20
    R4_V_MOV_B32_DPP     20, 10, 0x0164
    R4_V_ADD_NC_U32_E32  10, R_VSRC(10), 20
    R4_V_MOV_B32_DPP     20, 11, 0x0164
    R4_V_ADD_NC_U32_E32  11, R_VSRC(11), 20

    R4_V_READFIRSTLANE_B32 30, 10                   ; s30 = total_cnt
    R4_V_READFIRSTLANE_B32 31, 11                   ; s31 = wave_delta
    R4_S_ADD_CO_U32      44, 28, 31                 ; s44 = wave_base = cur_out_cnt + wave_delta
    R4_S_ADD_CO_U32      28, 28, 30                 ; s28 = cur_out_cnt += total_cnt
    R4_S_XOR_B32         29, 29, R_IMM(32)          ; flip LDS double-buffer 0 <-> 32
%endmacro

; Macro: deterministic B128 emit in strict ascending p order (cmp_eq=0: hi20>cutoff20; cmp_eq=1: hi20==cutoff20)
%macro M1_EMIT_B128_DET 2                           ; cmp_eq (0|1), lbl
    R4_S_LSHL_B32        25, 24, R_IMM(2)
    R4_V_ADD_NC_U32_E32  10, 25, 13
    R4_GLOBAL_LOAD_B128  4,  10, 12, 0
    R4_V_ADD_NC_U32_E32  14, 24, 12                 ; p0 = base_p + tid*4
    R4_S_WAIT_LOADCNT    0
%assign _e 0
%rep 4
    FLOAT_SORT_KEY       (4 + _e), 8
    R4_V_LSHRREV_B32_E32 9, R_IMM(12), 8
%if %1 == 0
    R4_V_CMP_LT_U32_E32  35, 9
%else
    R4_V_CMP_EQ_U32_E32  35, 9
%endif
    R4_S_MOV_B32         (40 + _e), S_VCC_LO
%assign _e (_e + 1)
%endrep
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

    M1_WAVE_SCAN_8       %2
    R4_V_ADD_NC_U32_E32  15, 44, 15                 ; slot = wave_base + lane_off

%assign _e 0
%rep 4
    R4_S_CMP_EQ_U32      (40 + _e), R_IMM(0)
    R4_S_CBRANCH_SCC1    .%[%2]_sk_%[_e]
    R4_S_AND_SAVEEXEC_B32 26, (40 + _e)
    R4_V_CMP_GT_U32_E32  17, 15                     ; slot < topk
    R4_S_AND_SAVEEXEC_B32 27, S_VCC_LO
    R4_V_LSHLREV_B32_E32 16, R_IMM(2), 15
%if _e == 0
    R4_GLOBAL_STORE_B32  16, 14, 14, 0
%else
    R4_V_ADD_NC_U32_E32  18, R_IMM(_e), 14
    R4_GLOBAL_STORE_B32  16, 18, 14, 0
%endif
    R4_S_MOV_B32         S_EXEC_LO, 27
    R4_V_ADD_NC_U32_E32  15, R_IMM(1), 15
    R4_S_MOV_B32         S_EXEC_LO, 26
.%[%2]_sk_%[_e]:
%assign _e (_e + 1)
%endrep
%endmacro

; Macro: deterministic 256-elem tail emit in strict ascending p order
%macro M1_EMIT_TAIL_DET 2                           ; cmp_eq (0|1), lbl
    R4_V_ADD_NC_U32_E32  1, 24, 0
    R4_S_MOV_B32         40, R_IMM(0)               ; default match mask = 0
    R4_V_CMP_GT_U32_E32  16, 1
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .%[%2]_ld_done
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 1
    R4_GLOBAL_LOAD_B32   4, 10, 12, 0
    R4_S_WAIT_LOADCNT    0
    FLOAT_SORT_KEY       4, 8
    R4_V_LSHRREV_B32_E32 9, R_IMM(12), 8
%if %1 == 0
    R4_V_CMP_LT_U32_E32  35, 9
%else
    R4_V_CMP_EQ_U32_E32  35, 9
%endif
    R4_S_MOV_B32         40, S_VCC_LO
.%[%2]_ld_done:
    R4_S_MOV_B32         S_EXEC_LO, 25
    PF_S_BCNT1_I32_B32   44, 40
    PF_V_MBCNT_LO_U32_B32 15, 40, R_IMM(0)
    M1_WAVE_SCAN_8       %2
    R4_S_CMP_EQ_U32      40, R_IMM(0)
    R4_S_CBRANCH_SCC1    .%[%2]_st_done
    R4_V_ADD_NC_U32_E32  15, 44, 15
    R4_S_AND_SAVEEXEC_B32 26, 40
    R4_V_CMP_GT_U32_E32  17, 15
    R4_S_AND_SAVEEXEC_B32 27, S_VCC_LO
    R4_V_LSHLREV_B32_E32 16, R_IMM(2), 15
    R4_GLOBAL_STORE_B32  16, 1, 14, 0
    R4_S_MOV_B32         S_EXEC_LO, 27
    R4_S_MOV_B32         S_EXEC_LO, 26
.%[%2]_st_done:
%endmacro

    ; 5. Pass 3A: Emit hi20 > cutoff20 in strict ascending p order (early exit when s28 >= gt20)
    R4_S_CMP_EQ_U32      39, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m1_p3a_done
    R4_S_MOV_B32         24, R_IMM(0)
    R4_S_CMP_LT_U32      24, 36
    R4_S_CBRANCH_SCC0    .m1_p3a_tail
.m1_p3a_b128:
    R4_S_CMP_GE_U32      28, 39
    R4_S_CBRANCH_SCC1    .m1_p3a_done
    M1_EMIT_B128_DET     0, p3ab
    R4_S_ADD_CO_U32      24, 24, 47
    R4_S_CMP_LT_U32      24, 36
    R4_S_CBRANCH_SCC1    .m1_p3a_b128

.m1_p3a_tail:
    R4_S_CMP_LT_U32      24, 16
    R4_S_CBRANCH_SCC0    .m1_p3a_done
    R4_S_CMP_GE_U32      28, 39
    R4_S_CBRANCH_SCC1    .m1_p3a_done
    M1_EMIT_TAIL_DET     0, p3at
    R4_S_ADD_CO_U32      24, 24, 48
    R4_S_BRANCH          .m1_p3a_tail

.m1_p3a_done:
    ; 6. Pass 3B: Emit ties hi20 == cutoff20 in strict ascending p order until s28 >= topk
    R4_S_MOV_B32         24, R_IMM(0)
    R4_S_CMP_LT_U32      24, 36
    R4_S_CBRANCH_SCC0    .m1_p3b_tail
.m1_p3b_b128:
    R4_S_CMP_GE_U32      28, 17
    R4_S_CBRANCH_SCC1    .done

    M1_EMIT_B128_DET     1, p3bb
    R4_S_ADD_CO_U32      24, 24, 47
    R4_S_CMP_LT_U32      24, 36
    R4_S_CBRANCH_SCC1    .m1_p3b_b128

.m1_p3b_tail:
    R4_S_CMP_LT_U32      24, 16
    R4_S_CBRANCH_SCC0    .done
    R4_S_CMP_GE_U32      28, 17
    R4_S_CBRANCH_SCC1    .done

    M1_EMIT_TAIL_DET     1, p3bt
    R4_S_ADD_CO_U32      24, 24, 48
    R4_S_BRANCH          .m1_p3b_tail

.done:
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
