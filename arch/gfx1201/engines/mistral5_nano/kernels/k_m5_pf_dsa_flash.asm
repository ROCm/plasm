; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_pf_dsa_flash.asm - RDNA4 (gfx1201) Unified 4-Mode
;   Chunked Prefill DSA Kernel (M = 1..4096, 1K -> 1M Context, NoPE MQA)
;
; Mode 0 (DSA_KV_IDX_WRITE): M-token FP8 E4M3FN KV+Indexer write + q_ln[3072].
;   grid_x = 2*M*256, block_x = 256, LDS = 64B (v_cvt_pk_fp8_f32).
; Mode 1 (DSA_SCORE_TOPK): M-token Lightning Indexer (4x128 FP8) + 2-pass 10-bit
;   LDS Radix Top-2048 (causal_len = pos_start+tok+1; bit2=skip dense emit;
;   bit3=skip Pass 1 FP8 scoring and read pre-scored scores_scratch from Mode 3).
;   grid_x = M*256, block_x = 256, LDS = 6400B (v_cvt_pk_f32_fp8).
; Mode 2 (DSA_FLASH_MQA): BF16 WMMA Flash-MQA sharing K/V loads across 8/16 Q-heads.
;   Q_bf16 & O_f32 stay in VGPRs; supports dense causal and sparse top-2048.
;   grid_x = M*256 (or ((M+1)/2)*256 with flags=6 for 2-tok packed TP2), LDS = 9216B.
; Mode 3 (DSA_IDX_WMMA_SCORE): Tiled BF16 WMMA Lightning Indexer Scoring.
;   1 WG = 32 tokens x 4 heads x p_chunk_size keys (32x K-reuse, 8x WMMA/16 keys).
;   grid_x = n_p_chunks * n_mt * 256 (n_mt=1|2), block_x = 256, LDS = 9216B.
;
; Unified 128B Kernarg (+0x78=pos_start, +0x7C=mode_flags):
;   M0: +0x00..+0x70 same, +0x7C (0 | (q_dim << 16); q_dim=0 -> 3072, Flash uses 5632).
;   M1: +0x00 q_idx, +0x08 w_idx, +0x10 k_idx_cache, +0x18 k_idx_scale, +0x20 scores_scratch,
;       +0x28 topk_indices, +0x30 topk(2048), +0x34 scores_stride_bytes, +0x7C (1|bit2|bit3|bit4=idx8).
;   M2: +0x00 q, +0x08 k_cache, +0x10 k_scale, +0x18 v_cache, +0x20 v_scale, +0x28 topk_idx,
;       +0x30 out, +0x38 n_heads(8|16|32), +0x3C topk(2048), +0x74 M, +0x7C (2=1tok, 6=2tok TP2, 10=split32).
;   M3: +0x00 q_idx, +0x08 w_idx, +0x10 k_idx_cache, +0x18 k_idx_scale, +0x20 scores_scratch,
;       +0x30 tile_m(1..64), +0x34 scores_stride_bytes, +0x38 n_mt(1|2), +0x3C p_chunk_size,
;       +0x78 pos_start, +0x7C (3).
; VGPRs: 64 (v0..v63)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"
%include "pf_isa.inc"

RDNA4_KERNEL_DESC 256, 128, 9216, 64, 0, 0x80
times (256 - 64) db 0

; 256-thread SUM reduction of v%1 -> v%2 (uses v%3, v%4, s50; v3=wave*4)
%macro DSA_SUM_256 4
    R4_V_MOV_B32_E32     %2, R_VSRC(%1)
    R4_WAVE32_SUM_F32    %2, %3
    R4_V_AND_B32_E32     %3, R_IMM(31), 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), %3
    R4_S_AND_SAVEEXEC_B32 50, S_VCC_LO
    R4_DS_STORE_B32      3, %2, 0
    R4_S_MOV_B32         S_EXEC_LO, 50
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
    R4_V_MOV_B32_E32     %3, R_IMM(0)
    R4_DS_LOAD_B32       %2, %3, 0
    R4_DS_LOAD_B32       %4, %3, 4
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 8
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 12
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 16
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 20
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 24
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 28
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     %2, R_VSRC(%2), %4
    R4_S_BARRIER
%endmacro

; 256-thread MAX_NUM reduction of v%1 -> v%2 (uses v%3, v%4, s50; v3=wave*4)
%macro DSA_MAX_256 4
    R4_V_MOV_B32_E32     %2, R_VSRC(%1)
    R4_V_MAX_NUM_F32_DPP %2, %2, %2, 0x00B1
    R4_V_MAX_NUM_F32_DPP %2, %2, %2, 0x004E
    R4_V_MAX_NUM_F32_DPP %2, %2, %2, 0x0164
    R4_V_MAX_NUM_F32_DPP %2, %2, %2, 0x0168
    R4_V_MOV_B32_E32     %3, R_IMM(64)
    R4_DS_BPERMUTE_B32   %3, %3, %2
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 %2, R_VSRC(%2), %3
    R4_V_AND_B32_E32     %3, R_IMM(31), 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), %3
    R4_S_AND_SAVEEXEC_B32 50, S_VCC_LO
    R4_DS_STORE_B32      3, %2, 0
    R4_S_MOV_B32         S_EXEC_LO, 50
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
    R4_V_MOV_B32_E32     %3, R_IMM(0)
    R4_DS_LOAD_B32       %2, %3, 0
    R4_DS_LOAD_B32       %4, %3, 4
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 8
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 12
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 16
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 20
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 24
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 28
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 %2, R_VSRC(%2), %4
    R4_S_BARRIER
%endmacro

; Order-preserving IEEE754 float -> u32 sort key (uses v32, s45=0x80000000)
%macro DSA_FLOAT_KEY 2
    R4_V_ASHRREV_I32_E32 32, R_IMM(31), %1
    R4_V_OR_B32_E32      32, 45, 32
    R4_V_XOR_B32_E32     %2, R_VSRC(32), %1
%endmacro

; Pack 2 F32 (%2=lo, %3=hi) -> 1 BF16x2 in %1 with unbiased RNE
; Uses v62, v63, s56=0x00007FFF, s57=0x07060302
%macro DSA_PACK_2BF16 3
    R4_V_BFE_U32         62, R_VSRC(%2), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32  62, 56, 62
    R4_V_ADD_NC_U32_E32  62, R_VSRC(%2), 62
    R4_V_BFE_U32         63, R_VSRC(%3), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32  63, 56, 63
    R4_V_ADD_NC_U32_E32  63, R_VSRC(%3), 63
    R4_V_PERM_B32        %1, R_VSRC(63), R_VSRC(62), 57
%endmacro

; Pack 2 FP8-decoded F32 (%2=lo, %3=hi) -> 1 BF16x2 in %1 in 1 cycle (exact: low 16 bits are 0)
%macro DSA_PACK_2BF16_EXACT 3
    R4_V_PERM_B32        %1, R_VSRC(%3), R_VSRC(%2), 57
%endmacro

; ============================================================================
; Mode Dispatch (bits[1:0] of kernarg +0x7C)
; ============================================================================
    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid_x
    R4_S_LOAD_B64        40, 0, 0x78                ; s40 = pos_start, s41 = mode_flags
    R4_S_WAIT_KMCNT      0
    R4_S_AND_B32         42, 41, R_IMM(3)           ; s42 = mode (0, 1, 2, or 3)
    R4_S_CMP_EQ_U32      42, R_IMM(1)
    R4_S_CBRANCH_SCC1    .mode1_score_topk
    R4_S_CMP_EQ_U32      42, R_IMM(2)
    R4_S_CBRANCH_SCC1    .mode2_flash_mqa
    R4_S_CMP_EQ_U32      42, R_IMM(3)
    R4_S_CBRANCH_SCC1    .mode3_idx_wmma

; ============================================================================
; MODE 0: Batched M-Token KV + Indexer FP8 Write & q_ln LayerNorm[3072]
;   tgid_x = tok * 2 + is_qln (grid_x = 2 * M * 256)
; ============================================================================
    R4_S_LSHR_B32        3,  2, R_IMM(1)            ; s3 = tok (0..M-1)
    R4_S_AND_B32         19, 2, R_IMM(1)            ; s19 = is_qln (0 or 1)
    R4_S_ADD_CO_U32      16, 40, 3                  ; s16 = pos = pos_start + tok

    R4_V_LSHRREV_B32_E32 3, R_IMM(5), 0
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 3             ; v3 = wave * 4
    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 0             ; v4 = tid * 4
    R4_V_MOV_B32_E32     5, R_IMM(0)                ; v5 = 0

    R4_S_CMP_EQ_U32      19, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m0_q_ln

    ; --- Mode 0A: Quantize K[tok,256], V[tok,256], k_idx[tok,128] -> OCP FP8 E4M3FN ---
    R4_S_MOV_B32_LIT     32, 0x7FFFFFFF
    R4_S_MOV_B32_LIT     33, 0x7F800000
    R4_S_MOV_B32_LIT     42, 0x43E00000             ; 448.0f
    R4_S_MOV_B32_LIT     43, 0xC3E00000             ; -448.0f
    R4_S_MOV_B32_LIT     44, 0x3B124925             ; 1/448.0f
    R4_S_MOV_B32_LIT     45, 0x7FC00000             ; qNaN

    R4_S_LOAD_B128       4,  0, 0x00                ; k_in, v_in
    R4_S_LOAD_B128       8,  0, 0x48                ; k_cache, k_scale
    R4_S_LOAD_B128       12, 0, 0x58                ; v_cache, v_scale
    R4_S_WAIT_KMCNT      0

    R4_S_LSHL_B32        17, 3, R_IMM(10)           ; tok * 1024 (256 * 4)
    PF_S_ADD64_U32       4, 17
    PF_S_ADD64_U32       6, 17
    R4_GLOBAL_LOAD_B32   10, 4, 4, 0                ; k_in[tok, tid]
    R4_GLOBAL_LOAD_B32   11, 4, 6, 0                ; v_in[tok, tid]
    R4_S_WAIT_LOADCNT    0

    ; K -> FP8 via hardware PF_V_CVT_PK_FP8_F32_LO
    R4_V_AND_B32_E32     12, 32, 10
    DSA_MAX_256          12, 13, 14, 15
    R4_V_MUL_F32_E32     14, 44, 13
    R4_V_MOV_B32_E32     15, R_F1
    R4_V_CMP_LT_F32_E32  R_IMM(0), 13
    R4_V_CNDMASK_B32_E32 13, R_VSRC(15), 14         ; ks
    R4_V_RCP_F32_E32     14, R_VSRC(13)
    R4_V_MUL_F32_E32     10, R_VSRC(10), 14
    R4_V_AND_B32_E32     14, 32, 10
    R4_V_MAX_NUM_F32_E32 10, 43, 10
    R4_V_MIN_NUM_F32_E32 10, 42, 10
    R4_V_CMP_LT_U32_E32  33, 14
    R4_V_MOV_B32_E32     14, 45
    R4_V_CNDMASK_B32_E32 10, R_VSRC(10), 14
    PF_V_CVT_PK_FP8_F32_LO 15, R_VSRC(10), R_VSRC(10)

    R4_S_LSHL_B32        17, 16, R_IMM(8)           ; pos * 256
    PF_S_ADD64_U32       8, 17
    PF_GLOBAL_STORE_B8   0, 15, 8, 0
    R4_S_LSHL_B32        18, 16, R_IMM(2)           ; pos * 4
    PF_S_ADD64_U32       10, 18
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 50, S_VCC_LO
    R4_GLOBAL_STORE_B32  5, 13, 10, 0
    R4_S_MOV_B32         S_EXEC_LO, 50

    ; V -> FP8 via hardware PF_V_CVT_PK_FP8_F32_LO
    R4_V_AND_B32_E32     12, 32, 11
    DSA_MAX_256          12, 13, 14, 15
    R4_V_MUL_F32_E32     14, 44, 13
    R4_V_MOV_B32_E32     15, R_F1
    R4_V_CMP_LT_F32_E32  R_IMM(0), 13
    R4_V_CNDMASK_B32_E32 13, R_VSRC(15), 14         ; vs
    R4_V_RCP_F32_E32     14, R_VSRC(13)
    R4_V_MUL_F32_E32     11, R_VSRC(11), 14
    R4_V_AND_B32_E32     14, 32, 11
    R4_V_MAX_NUM_F32_E32 11, 43, 11
    R4_V_MIN_NUM_F32_E32 11, 42, 11
    R4_V_CMP_LT_U32_E32  33, 14
    R4_V_MOV_B32_E32     14, 45
    R4_V_CNDMASK_B32_E32 11, R_VSRC(11), 14
    PF_V_CVT_PK_FP8_F32_LO 15, R_VSRC(11), R_VSRC(11)

    PF_S_ADD64_U32       12, 17
    PF_GLOBAL_STORE_B8   0, 15, 12, 0
    PF_S_ADD64_U32       14, 18
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 50, S_VCC_LO
    R4_GLOBAL_STORE_B32  5, 13, 14, 0
    R4_S_MOV_B32         S_EXEC_LO, 50

    ; Optional k_idx[tok, 128]: LayerNorm(eps=1e-6) -> FP8
    R4_S_LOAD_B64        4,  0, 0x10                ; k_idx_in
    R4_S_LOAD_B64        6,  0, 0x18                ; k_idx_ln_w
    R4_S_LOAD_B64        8,  0, 0x20                ; k_idx_ln_b
    R4_S_LOAD_B64        10, 0, 0x68                ; k_idx_cache
    R4_S_LOAD_B64        12, 0, 0x70                ; k_idx_scale
    R4_S_WAIT_KMCNT      0

    R4_S_OR_B32          19, 4, 5
    R4_S_CMP_EQ_U32      19, R_IMM(0)
    R4_S_CBRANCH_SCC1    .done

    R4_S_LSHL_B32        17, 3, R_IMM(9)            ; tok * 512 (128 * 4)
    PF_S_ADD64_U32       4, 17

    R4_V_MOV_B32_E32     10, R_IMM(0)
    R4_V_MOV_B32_E32     11, R_IMM(0)
    R4_V_MOV_B32_E32     12, R_IMM(0)
    R4_S_MOV_B32_LIT     20, 128
    R4_V_CMP_GT_U32_E32  20, 0
    R4_S_AND_SAVEEXEC_B32 50, S_VCC_LO
    R4_V_LSHLREV_B32_E32 6, R_IMM(1), 0
    R4_GLOBAL_LOAD_B32   10, 4, 4, 0
    R4_GLOBAL_LOAD_U16   11, 6, 6, 0
    R4_GLOBAL_LOAD_U16   12, 6, 8, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 11, R_IMM(16), 11
    R4_V_LSHLREV_B32_E32 12, R_IMM(16), 12
    R4_S_MOV_B32         S_EXEC_LO, 50

    DSA_SUM_256          10, 13, 14, 15
    R4_V_MUL_F32_LIT     13, 0x3C000000, 13         ; mean = sum / 128
    R4_V_SUB_F32_E32     14, R_VSRC(10), 13
    R4_V_MOV_B32_E32     15, R_IMM(0)
    R4_V_CMP_GT_U32_E32  20, 0
    R4_V_CNDMASK_B32_E32 10, R_VSRC(15), 14
    R4_V_MUL_F32_E32     14, R_VSRC(10), 10
    DSA_SUM_256          14, 13, 15, 16
    R4_V_MUL_F32_LIT     13, 0x3C000000, 13
    R4_V_ADD_F32_LIT     13, 0x358637BD, 13         ; + 1e-6f
    R4_V_RSQ_F32_E32     13, R_VSRC(13)
    R4_V_MUL_F32_E32     10, R_VSRC(10), 13
    R4_V_MUL_F32_E32     10, R_VSRC(10), 11
    R4_V_ADD_F32_E32     10, R_VSRC(10), 12

    R4_V_AND_B32_E32     12, 32, 10
    DSA_MAX_256          12, 13, 14, 15
    R4_V_MUL_F32_E32     14, 44, 13
    R4_V_MOV_B32_E32     15, R_F1
    R4_V_CMP_LT_F32_E32  R_IMM(0), 13
    R4_V_CNDMASK_B32_E32 13, R_VSRC(15), 14
    R4_V_RCP_F32_E32     14, R_VSRC(13)
    R4_V_MUL_F32_E32     10, R_VSRC(10), 14
    R4_V_AND_B32_E32     14, 32, 10
    R4_V_MAX_NUM_F32_E32 10, 43, 10
    R4_V_MIN_NUM_F32_E32 10, 42, 10
    R4_V_CMP_LT_U32_E32  33, 14
    R4_V_MOV_B32_E32     14, 45
    R4_V_CNDMASK_B32_E32 10, R_VSRC(10), 14
    PF_V_CVT_PK_FP8_F32_LO 15, R_VSRC(10), R_VSRC(10)

    R4_S_LSHL_B32        17, 16, R_IMM(7)           ; pos * 128
    PF_S_ADD64_U32       10, 17
    R4_V_CMP_GT_U32_E32  20, 0
    R4_S_AND_SAVEEXEC_B32 50, S_VCC_LO
    PF_GLOBAL_STORE_B8   0, 15, 10, 0
    R4_S_MOV_B32         S_EXEC_LO, 50

    PF_S_ADD64_U32       12, 18
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 50, S_VCC_LO
    R4_GLOBAL_STORE_B32  5, 13, 12, 0
    R4_S_MOV_B32         S_EXEC_LO, 50
    R4_S_BRANCH          .done

    ; --- Mode 0B: q_ln LayerNorm[q_dim] for token tok (q_dim = mode_flags>>16, 0 -> 3072) ---
.m0_q_ln:
    R4_S_LOAD_B64        4,  0, 0x28                ; q_in
    R4_S_LOAD_B64        6,  0, 0x30                ; q_ln_w
    R4_S_LOAD_B64        8,  0, 0x38                ; q_ln_b
    R4_S_LOAD_B64        10, 0, 0x40                ; q_ln_out
    R4_S_WAIT_KMCNT      0

    R4_S_OR_B32          12, 4, 5
    R4_S_CMP_EQ_U32      12, R_IMM(0)
    R4_S_CBRANCH_SCC1    .done

    R4_S_MOV_B32_LIT     31, 0xFFFF0000
    R4_S_LSHR_B32        13, 41, R_IMM(16)          ; s13 = q_dim (0 -> 3072)
    R4_S_CMP_EQ_U32      13, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m0_qln_3072
    R4_S_MOV_B32_LIT     12, 3072
    R4_S_CMP_EQ_U32      13, 12
    R4_S_CBRANCH_SCC0    .m0_qln_gen

.m0_qln_3072:
    R4_S_MOV_B32_LIT     17, 12288                  ; 3072 * 4
    R4_S_MUL_I32         17, 3, 17
    PF_S_ADD64_U32       4,  17
    PF_S_ADD64_U32       10, 17

    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0
    R4_V_LSHLREV_B32_E32 2, R_IMM(3), 0

    R4_GLOBAL_LOAD_B128  16, 1, 4, 0
    R4_GLOBAL_LOAD_B128  20, 1, 4, 4096
    R4_GLOBAL_LOAD_B128  24, 1, 4, 8192
    R4_S_WAIT_LOADCNT    0

    R4_V_ADD_F32_E32     28, R_VSRC(16), 17
    R4_V_ADD_F32_E32     29, R_VSRC(18), 19
    R4_V_ADD_F32_E32     28, R_VSRC(28), 29
    R4_V_ADD_F32_E32     29, R_VSRC(20), 21
    R4_V_ADD_F32_E32     28, R_VSRC(28), 29
    R4_V_ADD_F32_E32     29, R_VSRC(22), 23
    R4_V_ADD_F32_E32     28, R_VSRC(28), 29
    R4_V_ADD_F32_E32     29, R_VSRC(24), 25
    R4_V_ADD_F32_E32     28, R_VSRC(28), 29
    R4_V_ADD_F32_E32     29, R_VSRC(26), 27
    R4_V_ADD_F32_E32     28, R_VSRC(28), 29

    DSA_SUM_256          28, 30, 31, 32
    R4_V_MUL_F32_LIT     30, 0x39AAAAAB, 30
    R4_V_MOV_B32_E32     28, R_IMM(0)
%assign _i 0
%rep 12
    R4_V_SUB_F32_E32     (16 + _i), R_VSRC(16 + _i), 30
    R4_V_FMAC_F32_E32    28, R_VSRC(16 + _i), (16 + _i)
%assign _i (_i + 1)
%endrep
    DSA_SUM_256          28, 30, 31, 32
    R4_V_MUL_F32_LIT     30, 0x39AAAAAB, 30
    R4_V_ADD_F32_LIT     30, 0x358637BD, 30
    R4_V_RSQ_F32_E32     30, R_VSRC(30)
%assign _i 0
%rep 12
    R4_V_MUL_F32_E32     (16 + _i), R_VSRC(16 + _i), 30
%assign _i (_i + 1)
%endrep

    R4_GLOBAL_LOAD_B64   6,  2, 6, 0
    R4_GLOBAL_LOAD_B64   8,  2, 6, 2048
    R4_GLOBAL_LOAD_B64   10, 2, 6, 4096
    R4_GLOBAL_LOAD_B64   32, 2, 8, 0
    R4_GLOBAL_LOAD_B64   34, 2, 8, 2048
    R4_GLOBAL_LOAD_B64   36, 2, 8, 4096
    R4_S_WAIT_LOADCNT    0

%macro APPLY_LN4 3                  ; d_base, w_base, b_base
    R4_V_LSHLREV_B32_E32 12, R_IMM(16), (%2)
    R4_V_AND_B32_E32     13, 31, (%2)
    R4_V_LSHLREV_B32_E32 14, R_IMM(16), ((%2) + 1)
    R4_V_AND_B32_E32     15, 31, ((%2) + 1)
    R4_V_MUL_F32_E32     ((%1)+0), R_VSRC((%1)+0), 12
    R4_V_MUL_F32_E32     ((%1)+1), R_VSRC((%1)+1), 13
    R4_V_MUL_F32_E32     ((%1)+2), R_VSRC((%1)+2), 14
    R4_V_MUL_F32_E32     ((%1)+3), R_VSRC((%1)+3), 15
    R4_V_LSHLREV_B32_E32 12, R_IMM(16), (%3)
    R4_V_AND_B32_E32     13, 31, (%3)
    R4_V_LSHLREV_B32_E32 14, R_IMM(16), ((%3) + 1)
    R4_V_AND_B32_E32     15, 31, ((%3) + 1)
    R4_V_ADD_F32_E32     ((%1)+0), R_VSRC((%1)+0), 12
    R4_V_ADD_F32_E32     ((%1)+1), R_VSRC((%1)+1), 13
    R4_V_ADD_F32_E32     ((%1)+2), R_VSRC((%1)+2), 14
    R4_V_ADD_F32_E32     ((%1)+3), R_VSRC((%1)+3), 15
%endmacro
    APPLY_LN4            16, 6,  32
    APPLY_LN4            20, 8,  34
    APPLY_LN4            24, 10, 36

    R4_GLOBAL_STORE_B128 1, 16, 10, 0
    R4_GLOBAL_STORE_B128 1, 20, 10, 4096
    R4_GLOBAL_STORE_B128 1, 24, 10, 8192
    R4_S_BRANCH          .done

    ; --- Mode 0B General q_dim LayerNorm (e.g. 5632 for Flash) ---
.m0_qln_gen:
    R4_S_LSHL_B32        14, 13, R_IMM(2)           ; s14 = q_dim * 4
    R4_S_MUL_I32         17, 3, 14                  ; tok * q_dim * 4
    PF_S_ADD64_U32       4,  17
    PF_S_ADD64_U32       10, 17
    R4_S_MOV_B32_LIT     15, 4096
    R4_V_CVT_F32_U32_E32 27, 13
    R4_V_RCP_F32_E32     27, R_VSRC(27)             ; 1.0f / float(q_dim)

    R4_V_MOV_B32_E32     28, R_IMM(0)
    R4_S_MOV_B32         16, R_IMM(0)
.m0qg_p1:
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0
    R4_V_ADD_NC_U32_E32  1, 16, 1
    R4_V_CMP_GT_U32_E32  14, 1
    R4_S_AND_SAVEEXEC_B32 50, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m0qg_p1_nx
    R4_GLOBAL_LOAD_B128  16, 1, 4, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    R4_V_ADD_F32_E32     28, R_VSRC(28), 16
.m0qg_p1_nx:
    R4_S_MOV_B32         S_EXEC_LO, 50
    R4_S_ADD_CO_U32      16, 16, 15
    R4_S_CMP_LT_U32      16, 14
    R4_S_CBRANCH_SCC1    .m0qg_p1
    DSA_SUM_256          28, 26, 31, 32
    R4_V_MUL_F32_E32     26, R_VSRC(26), 27

    R4_V_MOV_B32_E32     28, R_IMM(0)
    R4_S_MOV_B32         16, R_IMM(0)
.m0qg_p2:
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0
    R4_V_ADD_NC_U32_E32  1, 16, 1
    R4_V_CMP_GT_U32_E32  14, 1
    R4_S_AND_SAVEEXEC_B32 50, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m0qg_p2_nx
    R4_GLOBAL_LOAD_B128  16, 1, 4, 0
    R4_S_WAIT_LOADCNT    0
%assign _i 0
%rep 4
    R4_V_SUB_F32_E32     (16 + _i), R_VSRC(16 + _i), 26
    R4_V_FMAC_F32_E32    28, R_VSRC(16 + _i), (16 + _i)
%assign _i (_i + 1)
%endrep
.m0qg_p2_nx:
    R4_S_MOV_B32         S_EXEC_LO, 50
    R4_S_ADD_CO_U32      16, 16, 15
    R4_S_CMP_LT_U32      16, 14
    R4_S_CBRANCH_SCC1    .m0qg_p2
    DSA_SUM_256          28, 30, 31, 32
    R4_V_MUL_F32_E32     30, R_VSRC(30), 27
    R4_V_ADD_F32_LIT     30, 0x358637BD, 30
    R4_V_RSQ_F32_E32     30, R_VSRC(30)

    R4_S_MOV_B32         16, R_IMM(0)
.m0qg_p3:
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0
    R4_V_ADD_NC_U32_E32  1, 16, 1
    R4_V_CMP_GT_U32_E32  14, 1
    R4_S_AND_SAVEEXEC_B32 50, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m0qg_p3_nx
    R4_V_LSHRREV_B32_E32 2, R_IMM(1), 1
    R4_GLOBAL_LOAD_B128  16, 1, 4, 0
    R4_GLOBAL_LOAD_B64   6,  2, 6, 0
    R4_GLOBAL_LOAD_B64   8,  2, 8, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 12, R_IMM(16), 6
    R4_V_AND_B32_E32     13, 31, 6
    R4_V_LSHLREV_B32_E32 14, R_IMM(16), 7
    R4_V_AND_B32_E32     15, 31, 7
    R4_V_LSHLREV_B32_E32 20, R_IMM(16), 8
    R4_V_AND_B32_E32     21, 31, 8
    R4_V_LSHLREV_B32_E32 22, R_IMM(16), 9
    R4_V_AND_B32_E32     23, 31, 9
%assign _i 0
%rep 4
    R4_V_SUB_F32_E32     (16 + _i), R_VSRC(16 + _i), 26
    R4_V_MUL_F32_E32     (16 + _i), R_VSRC(16 + _i), 30
    R4_V_MUL_F32_E32     (16 + _i), R_VSRC(16 + _i), (12 + _i)
    R4_V_ADD_F32_E32     (16 + _i), R_VSRC(16 + _i), (20 + _i)
%assign _i (_i + 1)
%endrep
    R4_GLOBAL_STORE_B128 1, 16, 10, 0
.m0qg_p3_nx:
    R4_S_MOV_B32         S_EXEC_LO, 50
    R4_S_ADD_CO_U32      16, 16, 15
    R4_S_CMP_LT_U32      16, 14
    R4_S_CBRANCH_SCC1    .m0qg_p3
    R4_S_BRANCH          .done

; ============================================================================
; MODE 1: Batched M-Token Lightning Indexer Scoring (HW FP8) + Radix Top-2048
;   tok = tgid_x, causal_len = pos_start + tok + 1
; ============================================================================
.mode1_score_topk:
    R4_S_LOAD_B256       4,  0, 0                   ; q_idx, w_idx, k_idx_cache, k_idx_scale
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=scores, s[14:15]=topk_idx, s16=topk, s17=scores_stride
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32         18, 17                     ; s18 = scores_stride_bytes
    R4_S_MOV_B32         17, 16                     ; s17 = topk (2048)

    ; Causal seq_len for token tok = pos_start + tok + 1 -> s16
    R4_S_ADD_CO_U32      16, 40, 2
    R4_S_ADD_CO_U32      16, 16, R_IMM(1)

    ; Advance topk_indices by tok * topk * 4
    R4_S_LSHL_B32        19, 17, R_IMM(2)
    R4_S_MUL_I32         19, 2,  19
    PF_S_ADD64_U32       14, 19

    ; Fast path: causal_len <= topk
    R4_S_CMP_LT_U32      17, 16
    R4_S_CBRANCH_SCC1    .m1_sparse

    ; If flags bit 2 set (skip_dense_emit), return immediately
    R4_S_AND_B32         19, 41, R_IMM(4)
    R4_S_CMP_EQ_U32      19, R_IMM(0)
    R4_S_CBRANCH_SCC0    .done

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
    ; Offset q_idx (+tok*2048 or 4096 if idx8), w_idx (+tok*16 or 32), scores (+tok*stride)
    R4_S_AND_B32         54, 41, R_IMM(16)          ; s54 = 16 iff idx8 (8 indexer heads)
    R4_S_LSHL_B32        19, 2, R_IMM(11)
    R4_S_CMP_EQ_U32      54, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m1_qoff_ok
    R4_S_LSHL_B32        19, 2, R_IMM(12)           ; tok * 4096 (8 heads)
.m1_qoff_ok:
    PF_S_ADD64_U32       4, 19
    R4_S_LSHL_B32        19, 2, R_IMM(4)
    R4_S_CMP_EQ_U32      54, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m1_woff_ok
    R4_S_LSHL_B32        19, 2, R_IMM(5)            ; tok * 32 (8 heads)
.m1_woff_ok:
    PF_S_ADD64_U32       6, 19
    R4_S_MUL_I32         19, 2, 18
    PF_S_ADD64_U32       12, 19

    R4_S_MOV_B32_LIT     45, 0x80000000
    R4_S_MOV_B32_LIT     46, 0xF149F2CA             ; -1e30f
    R4_S_MOV_B32_LIT     47, 256
    R4_S_MOV_B32_LIT     48, 1024
    R4_S_MOV_B32_LIT     49, 0xFFFFFC00             ; ~1023
    R4_S_AND_B32         49, 16, 49                 ; s49 = full_end (multiple of 1024)
    R4_V_LSHLREV_B32_E32 2,  R_IMM(2), 0            ; v2 = tid * 4
    R4_V_LSHLREV_B32_E32 14, R_IMM(4), 0            ; v14 = tid * 16

    ; Clear coarse hist LDS[0x0800..0x17FF]
    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_DS_STORE_B32      2, 3, 0x0800
    R4_DS_STORE_B32      2, 3, 0x0C00
    R4_DS_STORE_B32      2, 3, 0x1000
    R4_DS_STORE_B32      2, 3, 0x1400

    ; If bit3 (skip_pass1_score) is set, Mode 3 already populated scores[]
    R4_S_AND_B32         19, 41, R_IMM(8)
    R4_S_CMP_EQ_U32      19, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m1_p1_from_scores

    R4_S_LOAD_B128       20, 6, 0                   ; w_idx[tok, 0..3]
    R4_GLOBAL_LOAD_B32   4, 2, 4, 0
    R4_GLOBAL_LOAD_B32   5, 2, 4, 1024
    R4_S_MOV_B32_LIT     55, 0x3CB504F3             ; 1 / (4 * sqrt(128))
    R4_S_CMP_EQ_U32      54, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m1_wld_wait
    R4_S_MOV_B32_LIT     55, 0x3C3504F3             ; 1 / (8 * sqrt(128))
    R4_S_LOAD_B64        50, 6, 16                  ; w_idx[tok, 4..5]
    R4_S_LOAD_B64        52, 6, 24                  ; w_idx[tok, 6..7]
    R4_GLOBAL_LOAD_B32   6, 2, 4, 2048
    R4_GLOBAL_LOAD_B32   7, 2, 4, 3072
.m1_wld_wait:
    R4_S_WAIT_KMCNT      0
%assign _h 0
%rep 4
    R4_V_MOV_B32_E32     8, (20 + _h)
    R4_V_MUL_F32_E32     8, 55, 8
    R4_V_READFIRSTLANE_B32 (20 + _h), 8
%assign _h (_h + 1)
%endrep
    R4_S_CMP_EQ_U32      54, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m1_qst_wait
%assign _h 0
%rep 4
    R4_V_MOV_B32_E32     8, (50 + _h)
    R4_V_MUL_F32_E32     8, 55, 8
    R4_V_READFIRSTLANE_B32 (50 + _h), 8
%assign _h (_h + 1)
%endrep
.m1_qst_wait:
    R4_S_WAIT_LOADCNT    0
    R4_DS_STORE_B32      2, 4, 0x0000
    R4_DS_STORE_B32      2, 5, 0x0400
    R4_S_CMP_EQ_U32      54, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m1_qst_bar
    R4_DS_STORE_B32      2, 6, 0x1840
    R4_DS_STORE_B32      2, 7, 0x1C40
.m1_qst_bar:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Pass 1A: Score p in [0, seq_len_tok) using 1-cycle HW v_cvt_pk_f32_fp8
    R4_S_MOV_B32         24, R_IMM(0)
.m1_p1_outer:
    R4_V_ADD_NC_U32_E32  1, 24, 0
    R4_V_CMP_GT_U32_E32  16, 1
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_p1_next

    ; Burst-load ALL 128 FP8 bytes (8 x global_load_b128 into v32..v63) alongside ks (v3)
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 1
    R4_GLOBAL_LOAD_B32   3, 10, 10, 0               ; ks = k_idx_scale[p]
    R4_V_LSHLREV_B32_E32 11, R_IMM(7), 1            ; p * 128
%assign _c 0
%rep 8
    R4_GLOBAL_LOAD_B128  (32 + _c * 4), 11, 8, (_c * 16)
%assign _c (_c + 1)
%endrep

    R4_V_MOV_B32_E32     4, R_IMM(0)
    R4_V_MOV_B32_E32     5, R_IMM(0)
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_V_MOV_B32_E32     7, R_IMM(0)

    ; Pipelined unpack + 4-head dot product over all 8 x 16B chunks (zero global stalls)
%assign _c 0
%rep 8
    R4_S_WAIT_LOADCNT    (7 - _c)
%assign _w 0
%rep 4
    R4_V_MOV_B32_LIT     13, ((_c * 16 + _w * 4) * 4)
    R4_DS_LOAD_B128      16, 13, 0x0000
    R4_DS_LOAD_B128      20, 13, 0x0200
    R4_DS_LOAD_B128      24, 13, 0x0400
    R4_DS_LOAD_B128      28, 13, 0x0600
    PF_V_CVT_PK_F32_FP8_LO 8,  R_VSRC(32 + _c * 4 + _w)
    PF_V_CVT_PK_F32_FP8_HI 12, R_VSRC(32 + _c * 4 + _w)
    R4_S_WAIT_DSCNT      0
    R4_V_FMAC_F32_E32    4, R_VSRC(16), 8
    R4_V_FMAC_F32_E32    5, R_VSRC(20), 8
    R4_V_FMAC_F32_E32    6, R_VSRC(24), 8
    R4_V_FMAC_F32_E32    7, R_VSRC(28), 8
    R4_V_FMAC_F32_E32    4, R_VSRC(17), 9
    R4_V_FMAC_F32_E32    5, R_VSRC(21), 9
    R4_V_FMAC_F32_E32    6, R_VSRC(25), 9
    R4_V_FMAC_F32_E32    7, R_VSRC(29), 9
    R4_V_FMAC_F32_E32    4, R_VSRC(18), 12
    R4_V_FMAC_F32_E32    5, R_VSRC(22), 12
    R4_V_FMAC_F32_E32    6, R_VSRC(26), 12
    R4_V_FMAC_F32_E32    7, R_VSRC(30), 12
    R4_V_FMAC_F32_E32    4, R_VSRC(19), 13
    R4_V_FMAC_F32_E32    5, R_VSRC(23), 13
    R4_V_FMAC_F32_E32    6, R_VSRC(27), 13
    R4_V_FMAC_F32_E32    7, R_VSRC(31), 13
%assign _w (_w + 1)
%endrep
%assign _c (_c + 1)
%endrep

    R4_V_MAX_NUM_F32_E32 4, R_IMM(0), 4
    R4_V_MAX_NUM_F32_E32 5, R_IMM(0), 5
    R4_V_MAX_NUM_F32_E32 6, R_IMM(0), 6
    R4_V_MAX_NUM_F32_E32 7, R_IMM(0), 7
    R4_V_MUL_F32_E32     4, 20, 4
    R4_V_FMAC_F32_E32    4, 21, 5
    R4_V_FMAC_F32_E32    4, 22, 6
    R4_V_FMAC_F32_E32    4, 23, 7
    ; Optional heads 4..7 when idx8 (s54 != 0), reusing already-loaded K_fp8 in v32..v63
    R4_S_CMP_EQ_U32      54, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m1_p1_h8_done
    R4_V_MOV_B32_E32     5, R_IMM(0)
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_V_MOV_B32_E32     7, R_IMM(0)
    R4_V_MOV_B32_E32     15, R_IMM(0)
%assign _c 0
%rep 8
%assign _w 0
%rep 4
    R4_V_MOV_B32_LIT     13, ((_c * 16 + _w * 4) * 4)
    R4_DS_LOAD_B128      16, 13, 0x1840
    R4_DS_LOAD_B128      20, 13, 0x1A40
    R4_DS_LOAD_B128      24, 13, 0x1C40
    R4_DS_LOAD_B128      28, 13, 0x1E40
    PF_V_CVT_PK_F32_FP8_LO 8,  R_VSRC(32 + _c * 4 + _w)
    PF_V_CVT_PK_F32_FP8_HI 12, R_VSRC(32 + _c * 4 + _w)
    R4_S_WAIT_DSCNT      0
    R4_V_FMAC_F32_E32    5,  R_VSRC(16), 8
    R4_V_FMAC_F32_E32    6,  R_VSRC(20), 8
    R4_V_FMAC_F32_E32    7,  R_VSRC(24), 8
    R4_V_FMAC_F32_E32    15, R_VSRC(28), 8
    R4_V_FMAC_F32_E32    5,  R_VSRC(17), 9
    R4_V_FMAC_F32_E32    6,  R_VSRC(21), 9
    R4_V_FMAC_F32_E32    7,  R_VSRC(25), 9
    R4_V_FMAC_F32_E32    15, R_VSRC(29), 9
    R4_V_FMAC_F32_E32    5,  R_VSRC(18), 12
    R4_V_FMAC_F32_E32    6,  R_VSRC(22), 12
    R4_V_FMAC_F32_E32    7,  R_VSRC(26), 12
    R4_V_FMAC_F32_E32    15, R_VSRC(30), 12
    R4_V_FMAC_F32_E32    5,  R_VSRC(19), 13
    R4_V_FMAC_F32_E32    6,  R_VSRC(23), 13
    R4_V_FMAC_F32_E32    7,  R_VSRC(27), 13
    R4_V_FMAC_F32_E32    15, R_VSRC(31), 13
%assign _w (_w + 1)
%endrep
%assign _c (_c + 1)
%endrep
    R4_V_MAX_NUM_F32_E32 5,  R_IMM(0), 5
    R4_V_MAX_NUM_F32_E32 6,  R_IMM(0), 6
    R4_V_MAX_NUM_F32_E32 7,  R_IMM(0), 7
    R4_V_MAX_NUM_F32_E32 15, R_IMM(0), 15
    R4_V_FMAC_F32_E32    4, 50, 5
    R4_V_FMAC_F32_E32    4, 51, 6
    R4_V_FMAC_F32_E32    4, 52, 7
    R4_V_FMAC_F32_E32    4, 53, 15
.m1_p1_h8_done:
    R4_V_MUL_F32_E32     4, R_VSRC(4), 3
    PF_V_CMP_NEQ_F32_E32 R_VSRC(4), 4
    R4_V_MOV_B32_E32     5, 46
    R4_V_CNDMASK_B32_E32 4, R_VSRC(4), 5
    R4_GLOBAL_STORE_B32  10, 4, 12, 0
    DSA_FLOAT_KEY        4, 5
    R4_V_LSHRREV_B32_E32 5, R_IMM(22), 5
    R4_V_LSHLREV_B32_E32 5, R_IMM(2), 5
    R4_V_MOV_B32_E32     6, R_IMM(1)
    PF_DS_ADD_U32        5, 6, 0x0800

.m1_p1_next:
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_ADD_CO_U32      24, 24, 47
    R4_S_CMP_LT_U32      24, 16
    R4_S_CBRANCH_SCC1    .m1_p1_outer
    R4_S_WAIT_STORECNT   0
    R4_S_BRANCH          .m1_p1_done

    ; Pass 1B (fast path when Mode 3 pre-scored): 2x-pipelined B128 coarse hist (1024 floats/iter)
.m1_p1_from_scores:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
    R4_S_MOV_B32         24, R_IMM(0)
    R4_S_CMP_LT_U32      24, 49
    R4_S_CBRANCH_SCC0    .m1_p1s_tail
    R4_V_MOV_B32_E32     9, R_IMM(1)
    R4_GLOBAL_LOAD_B128  4, 14, 12, 0               ; prefetch iter 0 -> v[4:7]
.m1_p1s_b128:
    R4_S_ADD_CO_U32      55, 24, 48                 ; next_base = base + 1024
    R4_S_CMP_LT_U32      55, 49
    R4_S_CBRANCH_SCC0    .m1_p1s_last1
    R4_S_LSHL_B32        25, 55, R_IMM(2)
    R4_V_ADD_NC_U32_E32  10, 25, 14
    R4_GLOBAL_LOAD_B128  16, 10, 12, 0              ; prefetch -> v[16:19]
    R4_S_WAIT_LOADCNT    1
    R4_S_BRANCH          .m1_p1s_h1
.m1_p1s_last1:
    R4_S_WAIT_LOADCNT    0
.m1_p1s_h1:
%assign _e 0
%rep 4
    DSA_FLOAT_KEY        (4 + _e), 8
    R4_V_LSHRREV_B32_E32 8, R_IMM(22), 8
    R4_V_LSHLREV_B32_E32 8, R_IMM(2),  8
    PF_DS_ADD_U32        8, 9, 0x0800
%assign _e (_e + 1)
%endrep
    R4_S_MOV_B32         24, 55
    R4_S_CMP_LT_U32      24, 49
    R4_S_CBRANCH_SCC0    .m1_p1s_tail

    R4_S_ADD_CO_U32      55, 24, 48
    R4_S_CMP_LT_U32      55, 49
    R4_S_CBRANCH_SCC0    .m1_p1s_last2
    R4_S_LSHL_B32        25, 55, R_IMM(2)
    R4_V_ADD_NC_U32_E32  10, 25, 14
    R4_GLOBAL_LOAD_B128  4,  10, 12, 0              ; prefetch -> v[4:7]
    R4_S_WAIT_LOADCNT    1
    R4_S_BRANCH          .m1_p1s_h2
.m1_p1s_last2:
    R4_S_WAIT_LOADCNT    0
.m1_p1s_h2:
%assign _e 0
%rep 4
    DSA_FLOAT_KEY        (16 + _e), 8
    R4_V_LSHRREV_B32_E32 8, R_IMM(22), 8
    R4_V_LSHLREV_B32_E32 8, R_IMM(2),  8
    PF_DS_ADD_U32        8, 9, 0x0800
%assign _e (_e + 1)
%endrep
    R4_S_MOV_B32         24, 55
    R4_S_CMP_LT_U32      24, 49
    R4_S_CBRANCH_SCC1    .m1_p1s_b128
.m1_p1s_tail:
    R4_S_CMP_LT_U32      24, 16
    R4_S_CBRANCH_SCC0    .m1_p1_done
    R4_V_ADD_NC_U32_E32  1, 24, 0
    R4_V_CMP_GT_U32_E32  16, 1
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_p1s_tnext
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 1
    R4_GLOBAL_LOAD_B32   4, 10, 12, 0
    R4_S_WAIT_LOADCNT    0
    DSA_FLOAT_KEY        4, 8
    R4_V_LSHRREV_B32_E32 8, R_IMM(22), 8
    R4_V_LSHLREV_B32_E32 8, R_IMM(2),  8
    R4_V_MOV_B32_E32     9, R_IMM(1)
    PF_DS_ADD_U32        8, 9, 0x0800
.m1_p1s_tnext:
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_ADD_CO_U32      24, 24, 47
    R4_S_BRANCH          .m1_p1s_tail

.m1_p1_done:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Scan coarse hist[1023..0]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_after_scan1
    R4_S_MOV_B32_LIT     26, 1023
    R4_S_MOV_B32         27, R_IMM(0)
    R4_S_MOV_B32         28, R_IMM(0)
    R4_S_MOV_B32         29, R_IMM(0)
.m1_s1_lp:
    R4_S_LSHL_B32        30, 26, R_IMM(2)
    R4_V_MOV_B32_E32     1, 30
    R4_DS_LOAD_B32       2, 1, 0x0800
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 31, 2
    R4_S_ADD_CO_U32      32, 27, 31
    R4_S_CMP_GE_U32      32, 17
    R4_S_CBRANCH_SCC1    .m1_s1_found
    R4_S_MOV_B32         27, 32
    R4_S_SUB_CO_U32      26, 26, R_IMM(1)
    PF_S_CMP_GE_I32      26, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m1_s1_lp
    R4_S_BRANCH          .m1_s1_st
.m1_s1_found:
    R4_S_MOV_B32         28, 26
    R4_S_MOV_B32         29, 27
.m1_s1_st:
    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_V_MOV_B32_E32     2, 28
    R4_V_MOV_B32_E32     3, 29
    R4_DS_STORE_B32      1, 2, 0x1800
    R4_DS_STORE_B32      1, 3, 0x1804
.m1_after_scan1:
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 0
    R4_V_LSHLREV_B32_E32 14, R_IMM(4), 0
    R4_DS_STORE_B32      2, 3, 0x0800
    R4_DS_STORE_B32      2, 3, 0x0C00
    R4_DS_STORE_B32      2, 3, 0x1000
    R4_DS_STORE_B32      2, 3, 0x1400
    R4_DS_LOAD_B32       4, 3, 0x1800
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 34, 4
    R4_S_BARRIER

    ; Pass 2: Fine 10-bit histogram on (key >> 22) == c1 using 2x-pipelined B128 (1024 floats/iter)
    R4_S_MOV_B32         24, R_IMM(0)
    R4_S_CMP_LT_U32      24, 49
    R4_S_CBRANCH_SCC0    .m1_p2_tail
    R4_V_MOV_B32_E32     11, R_IMM(1)
    R4_GLOBAL_LOAD_B128  4, 14, 12, 0               ; prefetch iter 0 -> v[4:7]
.m1_p2_b128:
    R4_S_ADD_CO_U32      55, 24, 48
    R4_S_CMP_LT_U32      55, 49
    R4_S_CBRANCH_SCC0    .m1_p2_last1
    R4_S_LSHL_B32        25, 55, R_IMM(2)
    R4_V_ADD_NC_U32_E32  10, 25, 14
    R4_GLOBAL_LOAD_B128  16, 10, 12, 0
    R4_S_WAIT_LOADCNT    1
    R4_S_BRANCH          .m1_p2_h1
.m1_p2_last1:
    R4_S_WAIT_LOADCNT    0
.m1_p2_h1:
%assign _e 0
%rep 4
    DSA_FLOAT_KEY        (4 + _e), 8
    R4_V_LSHRREV_B32_E32 9, R_IMM(22), 8
    R4_V_CMP_EQ_U32_E32  34, 9
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_p2_sk1_%[_e]
    R4_V_BFE_U32         10, R_VSRC(8), R_IMM(12), R_IMM(10)
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 10
    PF_DS_ADD_U32        10, 11, 0x0800
.m1_p2_sk1_%[_e]:
    R4_S_MOV_B32         S_EXEC_LO, 26
%assign _e (_e + 1)
%endrep
    R4_S_MOV_B32         24, 55
    R4_S_CMP_LT_U32      24, 49
    R4_S_CBRANCH_SCC0    .m1_p2_tail

    R4_S_ADD_CO_U32      55, 24, 48
    R4_S_CMP_LT_U32      55, 49
    R4_S_CBRANCH_SCC0    .m1_p2_last2
    R4_S_LSHL_B32        25, 55, R_IMM(2)
    R4_V_ADD_NC_U32_E32  10, 25, 14
    R4_GLOBAL_LOAD_B128  4,  10, 12, 0
    R4_S_WAIT_LOADCNT    1
    R4_S_BRANCH          .m1_p2_h2
.m1_p2_last2:
    R4_S_WAIT_LOADCNT    0
.m1_p2_h2:
%assign _e 0
%rep 4
    DSA_FLOAT_KEY        (16 + _e), 8
    R4_V_LSHRREV_B32_E32 9, R_IMM(22), 8
    R4_V_CMP_EQ_U32_E32  34, 9
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_p2_sk2_%[_e]
    R4_V_BFE_U32         10, R_VSRC(8), R_IMM(12), R_IMM(10)
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 10
    PF_DS_ADD_U32        10, 11, 0x0800
.m1_p2_sk2_%[_e]:
    R4_S_MOV_B32         S_EXEC_LO, 26
%assign _e (_e + 1)
%endrep
    R4_S_MOV_B32         24, 55
    R4_S_CMP_LT_U32      24, 49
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
    DSA_FLOAT_KEY        4, 8
    R4_V_LSHRREV_B32_E32 9, R_IMM(22), 8
    R4_V_CMP_EQ_U32_E32  34, 9
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_p2_tsk
    R4_V_BFE_U32         10, R_VSRC(8), R_IMM(12), R_IMM(10)
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 10
    R4_V_MOV_B32_E32     11, R_IMM(1)
    PF_DS_ADD_U32        10, 11, 0x0800
.m1_p2_tsk:
    R4_S_MOV_B32         S_EXEC_LO, 26
.m1_p2_tnext:
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_ADD_CO_U32      24, 24, 47
    R4_S_BRANCH          .m1_p2_tail
.m1_p2_done:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Scan fine hist[1023..0] -> cutoff20 (0x1808), out_cnt=0 (0x180C), gt20 (0x1810)
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_after_scan2
    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_DS_LOAD_B32       2, 1, 0x1804
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 27, 2
    R4_S_MOV_B32_LIT     26, 1023
    R4_S_MOV_B32         28, R_IMM(0)
.m1_s2_lp:
    R4_S_LSHL_B32        30, 26, R_IMM(2)
    R4_V_MOV_B32_E32     1, 30
    R4_DS_LOAD_B32       2, 1, 0x0800
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 31, 2
    R4_S_ADD_CO_U32      32, 27, 31
    R4_S_CMP_GE_U32      32, 17
    R4_S_CBRANCH_SCC1    .m1_s2_found
    R4_S_MOV_B32         27, 32
    R4_S_SUB_CO_U32      26, 26, R_IMM(1)
    PF_S_CMP_GE_I32      26, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m1_s2_lp
    R4_S_BRANCH          .m1_s2_st
.m1_s2_found:
    R4_S_MOV_B32         28, 26
.m1_s2_st:
    R4_S_LSHL_B32        29, 34, R_IMM(10)
    R4_S_OR_B32          29, 29, 28
    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_V_MOV_B32_E32     2, 29
    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_V_MOV_B32_E32     4, 27                      ; s27 = gt20 (exact count with hi20 > cutoff20)
    R4_DS_STORE_B32      1, 2, 0x1808
    R4_DS_STORE_B32      1, 3, 0x180C
    R4_DS_STORE_B32      1, 4, 0x1810
.m1_after_scan2:
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_DS_LOAD_B32       4, 3, 0x1808
    R4_DS_LOAD_B32       5, 3, 0x1810
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 35, 4                    ; s35 = cutoff20
    R4_V_READFIRSTLANE_B32 39, 5                    ; s39 = gt20

    ; Precompute tid*4 (v2), tid*16 (v14), wave*8 (v22), lane (v23), lane*8 (v24)
    R4_V_LSHLREV_B32_E32 2,  R_IMM(2), 0
    R4_V_LSHLREV_B32_E32 14, R_IMM(4), 0
    R4_V_LSHRREV_B32_E32 22, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 3, 22                    ; s3 = wave (0..7)
    R4_V_LSHLREV_B32_E32 22, R_IMM(3), 22           ; v22 = wave * 8
    R4_V_AND_B32_E32     23, R_IMM(31), 0           ; v23 = lane (0..31)
    R4_V_LSHLREV_B32_E32 24, R_IMM(3), 23           ; v24 = lane * 8

%macro _PF_DPP_ADD4_U32 1
    R4_V_MOV_B32_DPP     30, 26, %1
    R4_V_ADD_NC_U32_E32  26, R_VSRC(26), 30
    R4_V_MOV_B32_DPP     30, 27, %1
    R4_V_ADD_NC_U32_E32  27, R_VSRC(27), 30
    R4_V_MOV_B32_DPP     30, 28, %1
    R4_V_ADD_NC_U32_E32  28, R_VSRC(28), 30
    R4_V_MOV_B32_DPP     30, 29, %1
    R4_V_ADD_NC_U32_E32  29, R_VSRC(29), 30
%endmacro

; Dual-channel scan (same scheme as M2_WAVE_SCAN_8_SINGLE in k_m5_dsa_score_topk.asm) at LDS[0x0800..0x087F].
%macro PF_M1_SCAN8_DUAL 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 23
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_V_ADD_NC_U32_E32  26, 29, 22
    R4_V_MOV_B32_E32     28, 44
    R4_V_MOV_B32_E32     29, 54
    R4_DS_STORE_B64      26, 28, 0x0800
    R4_S_MOV_B32         S_EXEC_LO, 26
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     26, R_IMM(0)
    R4_V_MOV_B32_E32     27, R_IMM(0)
    R4_V_CMP_GT_U32_E32  R_IMM(8), 23
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_V_ADD_NC_U32_E32  28, 29, 24
    R4_DS_LOAD_B64       26, 28, 0x0800
    R4_S_WAIT_DSCNT      0
    R4_S_MOV_B32         S_EXEC_LO, 26

    R4_V_MOV_B32_E32     28, R_IMM(0)
    R4_V_MOV_B32_E32     29, R_IMM(0)
    R4_V_CMP_GT_U32_E32  3, 23
    R4_V_CNDMASK_B32_E32 28, R_VSRC(28), 26
    R4_V_CNDMASK_B32_E32 29, R_VSRC(29), 27

    _PF_DPP_ADD4_U32     0x00B1
    _PF_DPP_ADD4_U32     0x004E
    _PF_DPP_ADD4_U32     0x0164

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

; Fused Pass 3A+3B B128 emitter over v[%1..%1+3] (bit-exact ascending gt in [0..gt20), eq in [gt20..topk))
%macro PF_M1_PROC_B128_FUSED 2                      ; v_base (4|16), lbl
    R4_V_ADD_NC_U32_E32  13, 24, 2                  ; p0 = base_p + tid*4
%assign _e 0
%rep 4
    DSA_FLOAT_KEY        ((%1) + _e), 8
    R4_V_LSHRREV_B32_E32 9, R_IMM(12), 8
    R4_V_CMP_LT_U32_E32  35, 9                      ; hi20 > cutoff20
    R4_S_MOV_B32         (40 + _e), S_VCC_LO
    R4_V_CMP_EQ_U32_E32  35, 9                      ; hi20 == cutoff20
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

    PF_M1_SCAN8_DUAL
    R4_V_ADD_NC_U32_E32  15, 44, 15                 ; gt_slot
    R4_V_ADD_NC_U32_E32  25, 54, 25                 ; eq_slot

%assign _e 0
%rep 4
    R4_S_CMP_EQ_U32      (40 + _e), R_IMM(0)
    R4_S_CBRANCH_SCC1    .%[%2]_gt_sk_%[_e]
    R4_S_AND_SAVEEXEC_B32 26, (40 + _e)
    R4_V_CMP_GT_U32_E32  39, 15                     ; slot < gt20
    R4_S_AND_SAVEEXEC_B32 27, S_VCC_LO
    R4_V_LSHLREV_B32_E32 31, R_IMM(2), 15
%if _e == 0
    R4_GLOBAL_STORE_B32  31, 13, 14, 0
%else
    R4_V_ADD_NC_U32_E32  26, R_IMM(_e), 13
    R4_GLOBAL_STORE_B32  31, 26, 14, 0
%endif
    R4_S_MOV_B32         S_EXEC_LO, 27
    R4_V_ADD_NC_U32_E32  15, R_IMM(1), 15
    R4_S_MOV_B32         S_EXEC_LO, 26
.%[%2]_gt_sk_%[_e]:

    R4_S_CMP_EQ_U32      (50 + _e), R_IMM(0)
    R4_S_CBRANCH_SCC1    .%[%2]_eq_sk_%[_e]
    R4_S_AND_SAVEEXEC_B32 26, (50 + _e)
    R4_V_CMP_GT_U32_E32  17, 25                     ; slot < topk
    R4_S_AND_SAVEEXEC_B32 27, S_VCC_LO
    R4_V_LSHLREV_B32_E32 31, R_IMM(2), 25
%if _e == 0
    R4_GLOBAL_STORE_B32  31, 13, 14, 0
%else
    R4_V_ADD_NC_U32_E32  26, R_IMM(_e), 13
    R4_GLOBAL_STORE_B32  31, 26, 14, 0
%endif
    R4_S_MOV_B32         S_EXEC_LO, 27
    R4_V_ADD_NC_U32_E32  25, R_IMM(1), 25
    R4_S_MOV_B32         S_EXEC_LO, 26
.%[%2]_eq_sk_%[_e]:
%assign _e (_e + 1)
%endrep
%endmacro

    ; Fused Pass 3 (single 2x-pipelined B128 pass with early exit when cur_gt >= gt20 && cur_eq >= topk)
    R4_S_MOV_B32         28, R_IMM(0)               ; cur_gt = 0
    R4_S_MOV_B32         32, 39                     ; cur_eq = gt20
    R4_S_MOV_B32         29, R_IMM(0)               ; LDS double-buf 0 <-> 64
    R4_S_MOV_B32         24, R_IMM(0)
    R4_S_CMP_LT_U32      24, 49
    R4_S_CBRANCH_SCC0    .m1_p3_tail
    R4_GLOBAL_LOAD_B128  4, 14, 12, 0               ; prefetch iter 0 -> v[4:7]

.m1_p3_b128:
    R4_S_ADD_CO_U32      55, 24, 48
    R4_S_CMP_LT_U32      55, 49
    R4_S_CBRANCH_SCC0    .m1_p3_last1
    R4_S_LSHL_B32        25, 55, R_IMM(2)
    R4_V_ADD_NC_U32_E32  10, 25, 14
    R4_GLOBAL_LOAD_B128  16, 10, 12, 0
    R4_S_WAIT_LOADCNT    1
    R4_S_BRANCH          .m1_p3_e1
.m1_p3_last1:
    R4_S_WAIT_LOADCNT    0
.m1_p3_e1:
    PF_M1_PROC_B128_FUSED 4, pf3a
    R4_S_CMP_LT_U32      28, 39
    R4_S_CBRANCH_SCC1    .m1_p3_c1
    R4_S_CMP_LT_U32      32, 17
    R4_S_CBRANCH_SCC0    .done
.m1_p3_c1:
    R4_S_MOV_B32         24, 55
    R4_S_CMP_LT_U32      24, 49
    R4_S_CBRANCH_SCC0    .m1_p3_tail

    R4_S_ADD_CO_U32      55, 24, 48
    R4_S_CMP_LT_U32      55, 49
    R4_S_CBRANCH_SCC0    .m1_p3_last2
    R4_S_LSHL_B32        25, 55, R_IMM(2)
    R4_V_ADD_NC_U32_E32  10, 25, 14
    R4_GLOBAL_LOAD_B128  4,  10, 12, 0
    R4_S_WAIT_LOADCNT    1
    R4_S_BRANCH          .m1_p3_e2
.m1_p3_last2:
    R4_S_WAIT_LOADCNT    0
.m1_p3_e2:
    PF_M1_PROC_B128_FUSED 16, pf3b
    R4_S_CMP_LT_U32      28, 39
    R4_S_CBRANCH_SCC1    .m1_p3_c2
    R4_S_CMP_LT_U32      32, 17
    R4_S_CBRANCH_SCC0    .done
.m1_p3_c2:
    R4_S_MOV_B32         24, 55
    R4_S_CMP_LT_U32      24, 49
    R4_S_CBRANCH_SCC1    .m1_p3_b128

.m1_p3_tail:
    R4_S_CMP_LT_U32      24, 16
    R4_S_CBRANCH_SCC0    .done
    R4_S_CMP_LT_U32      28, 39
    R4_S_CBRANCH_SCC1    .m1_p3t_go
    R4_S_CMP_LT_U32      32, 17
    R4_S_CBRANCH_SCC0    .done
.m1_p3t_go:
    R4_V_ADD_NC_U32_E32  1, 24, 0
    R4_S_MOV_B32         40, R_IMM(0)
    R4_S_MOV_B32         50, R_IMM(0)
    R4_V_CMP_GT_U32_E32  16, 1
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_p3t_ld_dn
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 1
    R4_GLOBAL_LOAD_B32   4, 10, 12, 0
    R4_S_WAIT_LOADCNT    0
    DSA_FLOAT_KEY        4, 8
    R4_V_LSHRREV_B32_E32 9, R_IMM(12), 8
    R4_V_CMP_LT_U32_E32  35, 9
    R4_S_MOV_B32         40, S_VCC_LO
    R4_V_CMP_EQ_U32_E32  35, 9
    R4_S_MOV_B32         50, S_VCC_LO
.m1_p3t_ld_dn:
    R4_S_MOV_B32         S_EXEC_LO, 25
    PF_S_BCNT1_I32_B32   44, 40
    PF_S_BCNT1_I32_B32   54, 50
    PF_V_MBCNT_LO_U32_B32 15, 40, R_IMM(0)
    PF_V_MBCNT_LO_U32_B32 25, 50, R_IMM(0)
    PF_M1_SCAN8_DUAL

    R4_S_CMP_EQ_U32      40, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m1_p3t_eq
    R4_V_ADD_NC_U32_E32  15, 44, 15
    R4_S_AND_SAVEEXEC_B32 26, 40
    R4_V_CMP_GT_U32_E32  39, 15
    R4_S_AND_SAVEEXEC_B32 27, S_VCC_LO
    R4_V_LSHLREV_B32_E32 31, R_IMM(2), 15
    R4_GLOBAL_STORE_B32  31, 1, 14, 0
    R4_S_MOV_B32         S_EXEC_LO, 27
    R4_S_MOV_B32         S_EXEC_LO, 26
.m1_p3t_eq:
    R4_S_CMP_EQ_U32      50, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m1_p3t_nx
    R4_V_ADD_NC_U32_E32  25, 54, 25
    R4_S_AND_SAVEEXEC_B32 26, 50
    R4_V_CMP_GT_U32_E32  17, 25
    R4_S_AND_SAVEEXEC_B32 27, S_VCC_LO
    R4_V_LSHLREV_B32_E32 31, R_IMM(2), 25
    R4_GLOBAL_STORE_B32  31, 1, 14, 0
    R4_S_MOV_B32         S_EXEC_LO, 27
    R4_S_MOV_B32         S_EXEC_LO, 26
.m1_p3t_nx:
    R4_S_ADD_CO_U32      24, 24, 47
    R4_S_BRANCH          .m1_p3_tail

; ============================================================================
; MODE 2: WMMA BF16 Flash-MQA Causal/Sparse Attention (8/16 Q-heads shared)
;   LDS (9216B): 0x0000..0x1FFF K/S/V stage, 0x2000 P_bf16[16,16],
;   0x2200 pos, 0x2240 ks_scaled, 0x2280 vs, 0x22C0 m, 0x2300 l, 0x2340 alpha.
;   V_fp8 prefetched into v58..v61 in Step B while K-decode/QK^T/Softmax run.
; ============================================================================
.mode2_flash_mqa:
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=q, s[6:7]=k_cache, s[8:9]=k_scale, s[10:11]=v_cache
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=v_scale, s[14:15]=topk_idx, s[16:17]=out, s18=n_heads, s19=topk
    R4_S_LOAD_B32        29, 0, 0x74                ; s29 = M (used when mode_flags bit 2 set)
    R4_S_WAIT_KMCNT      0

    ; Check packed 2-token TP2 dense causal mode (mode_flags & 4 != 0, n_heads == 8)
    R4_S_AND_B32         23, 41, R_IMM(4)
    R4_S_CMP_EQ_U32      23, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m2_single_tok

    ; --- Packed 2-Token Mode (rows 0..7 = tok0, rows 8..15 = tok1, contiguous in q & out) ---
    R4_S_LSHL_B32        2,  2,  R_IMM(1)           ; s2 = tok0 = tgid_x * 2
    R4_S_CMP_LT_U32      2,  29                     ; tok0 < M?
    R4_S_CBRANCH_SCC0    .done
    R4_S_ADD_CO_U32      20, 40, 2
    R4_S_ADD_CO_U32      20, 20, R_IMM(1)           ; s20 = causal_len0 = pos_start + tok0 + 1
    R4_S_ADD_CO_U32      23, 2,  R_IMM(1)           ; tok1 = tok0 + 1
    R4_S_MOV_B32         28, 20                     ; default causal_len1 = causal_len0 (odd tail)
    R4_S_CMP_LT_U32      23, 29                     ; tok1 < M?
    R4_S_CBRANCH_SCC0    .m2_pack_odd
    R4_S_ADD_CO_U32      28, 20, R_IMM(1)           ; s28 = causal_len1 = causal_len0 + 1
    R4_S_MOV_B32         18, R_IMM(16)              ; eff_rows = 16 (2 toks x 8 heads)
    R4_S_BRANCH          .m2_pack_ok
.m2_pack_odd:
    R4_S_MOV_B32         18, R_IMM(8)               ; eff_rows = 8 (odd tail tok0 only)
.m2_pack_ok:
    R4_S_MOV_B32         21, 28                     ; num_kv = causal_len1
    R4_S_MOV_B32         22, R_IMM(0)               ; use_topk = 0 (dense causal)
    ; Advance q & out by tok0 * 8 * 1024 = tok0 * 8192
    R4_S_LSHL_B32        23, 2,  R_IMM(13)
    PF_S_ADD64_U32       4,  23
    PF_S_ADD64_U32       16, 23
    R4_S_BRANCH          .m2_ptrs_ok

.m2_single_tok:
    ; Optional split-32-heads mode (mode_flags & 8 != 0): 2 WGs/tok (16 heads each)
    R4_S_MOV_B32         27, R_IMM(0)               ; s27 = h_grp (0 or 1)
    R4_S_AND_B32         23, 41, R_IMM(8)
    R4_S_CMP_EQ_U32      23, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m2_st_ok
    R4_S_AND_B32         27, 2, R_IMM(1)            ; h_grp = tgid_x & 1
    R4_S_LSHR_B32        2,  2, R_IMM(1)            ; tok = tgid_x >> 1
.m2_st_ok:
    ; Causal length for token tok = pos_start + tok + 1 -> s20 (and s28 = max_causal_len = s20)
    R4_S_ADD_CO_U32      20, 40, 2
    R4_S_ADD_CO_U32      20, 20, R_IMM(1)           ; s20 = causal_len
    R4_S_MOV_B32         28, 20                     ; s28 = max_causal_len = causal_len

    ; Determine num_kv (s21) and use_topk (s22)
    R4_S_MOV_B32         21, 20                     ; num_kv = causal_len
    R4_S_MOV_B32         22, R_IMM(0)               ; use_topk = 0
    R4_S_CMP_LT_U32      19, 20                     ; topk < causal_len?
    R4_S_CBRANCH_SCC0    .m2_mode_ok
    R4_S_OR_B32          23, 14, 15
    R4_S_CMP_EQ_U32      23, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m2_mode_ok
    R4_S_MOV_B32         21, 19                     ; num_kv = topk
    R4_S_MOV_B32         22, R_IMM(1)               ; use_topk = 1
    R4_S_LSHL_B32        23, 19, R_IMM(2)
    R4_S_MUL_I32         23, 2,  23
    PF_S_ADD64_U32       14, 23                     ; topk_indices += tok * topk * 4
.m2_mode_ok:

    ; Advance q and out by tok * n_heads * 1024 + h_grp * 16 * 1024
    R4_S_LSHL_B32        23, 18, R_IMM(10)          ; n_heads * 1024
    R4_S_MUL_I32         23, 2,  23
    R4_S_LSHL_B32        24, 27, R_IMM(14)          ; h_grp * 16384
    R4_S_ADD_CO_U32      23, 23, 24
    PF_S_ADD64_U32       4,  23                     ; q_tok
    PF_S_ADD64_U32       16, 23                     ; out_tok
    R4_S_CMP_EQ_U32      23, 23
    R4_S_AND_B32         24, 41, R_IMM(8)
    R4_S_CMP_EQ_U32      24, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m2_ptrs_ok
    R4_S_MOV_B32         18, R_IMM(16)              ; 16 heads per WG in split32 mode

.m2_ptrs_ok:
    R4_S_MOV_B32_LIT     29, 128                    ; s29 = 128 (for packed causal_len0/1 select in Step D)

    ; Wave & lane coords
    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2, R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 3, 2                     ; s3 = wave (0..7)
    R4_V_AND_B32_E32     2, R_IMM(15), 1            ; v2 = lane & 15
    R4_V_LSHRREV_B32_E32 3, R_IMM(4),  1            ; v3 = lane >> 4 (0 or 1)

    ; BF16 packing constants in s56, s57
    R4_S_MOV_B32_LIT     56, 0x00007FFF
    R4_S_MOV_B32_LIT     57, 0x07060302
    R4_S_MOV_B32_LIT     58, 0xF149F2CA             ; -1e30f

    ; Load Q_bf16[0..15, wave*32 + 0..31] ONCE into v16..v23 (0 LDS needed for Q)
    ;   h = lane & 15, d0 = wave*32 + (lane>>4)*8, d1 = d0 + 16
    R4_V_MOV_B32_E32     16, R_IMM(0)
    R4_V_MOV_B32_E32     17, R_IMM(0)
    R4_V_MOV_B32_E32     18, R_IMM(0)
    R4_V_MOV_B32_E32     19, R_IMM(0)
    R4_V_MOV_B32_E32     20, R_IMM(0)
    R4_V_MOV_B32_E32     21, R_IMM(0)
    R4_V_MOV_B32_E32     22, R_IMM(0)
    R4_V_MOV_B32_E32     23, R_IMM(0)

    R4_V_CMP_GT_U32_E32  18, 2                      ; n_heads > (lane & 15)
    R4_S_AND_SAVEEXEC_B32 24, S_VCC_LO
    R4_V_LSHLREV_B32_E32 4, R_IMM(10), 2            ; h * 1024
    R4_S_LSHL_B32        25, 3, R_IMM(7)            ; wave * 128 (32 * 4B)
    R4_V_ADD_NC_U32_E32  4, 25, 4
    R4_V_LSHLREV_B32_E32 5, R_IMM(5), 3             ; (lane>>4) * 32
    R4_V_ADD_NC_U32_E32  4, R_VSRC(4), 5
    R4_GLOBAL_LOAD_B128  48, 4, 4, 0                ; d0 + 0..3
    R4_GLOBAL_LOAD_B128  52, 4, 4, 16               ; d0 + 4..7
    R4_S_WAIT_LOADCNT    0
    DSA_PACK_2BF16       16, 48, 49
    DSA_PACK_2BF16       17, 50, 51
    DSA_PACK_2BF16       18, 52, 53
    DSA_PACK_2BF16       19, 54, 55
    R4_GLOBAL_LOAD_B128  48, 4, 4, 64               ; d1 + 0..3
    R4_GLOBAL_LOAD_B128  52, 4, 4, 80               ; d1 + 4..7
    R4_S_WAIT_LOADCNT    0
    DSA_PACK_2BF16       20, 48, 49
    DSA_PACK_2BF16       21, 50, 51
    DSA_PACK_2BF16       22, 52, 53
    DSA_PACK_2BF16       23, 54, 55
    R4_S_MOV_B32         S_EXEC_LO, 24

    ; Init LDS online softmax state: m[0..15] = -1e30f (0x22C0), l[0..15] = 0.0f (0x2300)
    R4_V_CMP_GT_U32_E32  R_IMM(16), 0
    R4_S_AND_SAVEEXEC_B32 24, S_VCC_LO
    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 0
    R4_V_MOV_B32_E32     5, 58                      ; -1e30f
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_DS_STORE_B32      4, 5, 0x22C0
    R4_DS_STORE_B32      4, 6, 0x2300
    R4_S_MOV_B32         S_EXEC_LO, 24

    ; Precompute permanent LDS offsets for KV loop in v4..v11:
    ;   v4 = K_bf16 WMMA load off: (lane&15)*512 + wave*64 + (lane>>4)*16
    ;   v5 = S_w store off: 0x2000 + wave*1024 + (lane>>4)*512 + (lane&15)*4
    ;   v6 = P_bf16 WMMA load off: 0x4000 + (lane&15)*32 + (lane>>4)*16
    ;   v7 = V_bf16_T WMMA load off: (wave*32 + (lane&15))*32 + (lane>>4)*16
    ;   v8 = alpha/l load off: (lane>>4)*32
    ;   v9 = K_fp8 coop load: row_k = tid>>4 (0..15), col_k = (tid&15)*16 -> LDS st = tid*32
    ;   v10 = V_fp8 coop load: j_pair = tid>>5 (0..7), d_blk = tid&31 -> LDS st base = d_blk*256 + j_pair*4
    R4_V_LSHLREV_B32_E32 4, R_IMM(9), 2             ; (lane&15)*512
    R4_S_LSHL_B32        25, 3, R_IMM(6)            ; wave*64
    R4_V_ADD_NC_U32_E32  4, 25, 4
    R4_V_LSHLREV_B32_E32 12, R_IMM(4), 3            ; (lane>>4)*16
    R4_V_ADD_NC_U32_E32  4, R_VSRC(4), 12

    R4_S_LSHL_B32        25, 3, R_IMM(10)           ; wave*1024
    R4_V_LSHLREV_B32_E32 5, R_IMM(9), 3             ; (lane>>4)*512
    R4_V_ADD_NC_U32_E32  5, 25, 5
    R4_V_LSHLREV_B32_E32 13, R_IMM(2), 2            ; (lane&15)*4
    R4_V_ADD_NC_U32_E32  5, R_VSRC(5), 13

    R4_V_LSHLREV_B32_E32 6, R_IMM(5), 2             ; (lane&15)*32
    R4_V_ADD_NC_U32_E32  6, R_VSRC(6), 12

    R4_S_LSHL_B32        25, 3, R_IMM(5)            ; wave*32
    R4_V_ADD_NC_U32_E32  7, 25, 2                   ; wave*32 + (lane&15)
    R4_V_LSHLREV_B32_E32 7, R_IMM(5), 7             ; * 32
    R4_V_ADD_NC_U32_E32  7, R_VSRC(7), 12

    R4_V_LSHLREV_B32_E32 8, R_IMM(5), 3             ; (lane>>4)*32
    R4_V_LSHLREV_B32_E32 9, R_IMM(5), 0             ; tid * 32 (K_bf16 LDS store)

    ; v10 = (tid&31)*256 + (tid>>5)*4 (V_bf16_T LDS store for d = d_blk*8, j_pair)
    R4_V_LSHLREV_B32_E32 10, R_IMM(8), 1            ; (tid&31)*256
    R4_S_LSHL_B32        25, 3, R_IMM(2)            ; wave*4 = (tid>>5)*4
    R4_V_ADD_NC_U32_E32  10, 25, 10

    ; v11 = tid * 4 (S_w reduction offset)
    R4_V_LSHLREV_B32_E32 11, R_IMM(2), 0

    ; Zero O_acc0 (v32..v39) and O_acc1 (v40..v47)
%assign _r 32
%rep 16
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Main KV Block Loop: s26 = kv_base = 0, 16, 32, ... < num_kv
    R4_S_MOV_B32         26, R_IMM(0)
    R4_S_CMP_LT_U32      26, 21
    R4_S_CBRANCH_SCC0    .m2_epilogue

.m2_kv_lp:
    ; --- Step A: Resolve 16 key positions + k_scale*0.0625 + v_scale (tid 0..15) ---
    R4_V_CMP_GT_U32_E32  R_IMM(16), 0
    R4_S_AND_SAVEEXEC_B32 24, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m2_stepA_done

    R4_V_ADD_NC_U32_E32  12, 26, 0                  ; kv_idx = kv_base + j
    R4_V_MOV_B32_E32     13, R_NEG(1)               ; default pos = 0xFFFFFFFF (invalid)
    R4_V_MOV_B32_E32     14, R_IMM(0)               ; default ks = 0
    R4_V_MOV_B32_E32     15, R_IMM(0)               ; default vs = 0

    R4_V_CMP_GT_U32_E32  21, 12                     ; num_kv > kv_idx
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m2_stepA_st
    R4_S_CMP_EQ_U32      22, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m2_pos_direct
    R4_V_LSHLREV_B32_E32 24, R_IMM(2), 12
    R4_GLOBAL_LOAD_B32   13, 24, 14, 0              ; pos = topk_indices[kv_idx]
    R4_S_WAIT_LOADCNT    0
    R4_S_BRANCH          .m2_pos_chk
.m2_pos_direct:
    R4_V_MOV_B32_E32     13, R_VSRC(12)
.m2_pos_chk:
    ; Check pos < max_causal_len (s28, unsigned check also rejects negative / -1)
    R4_V_CMP_GT_U32_E32  28, 13
    R4_S_AND_SAVEEXEC_B32 27, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m2_pos_inv
    R4_V_LSHLREV_B32_E32 24, R_IMM(2), 13           ; pos * 4
    R4_GLOBAL_LOAD_B32   14, 24, 8,  0              ; k_scale[pos]
    R4_GLOBAL_LOAD_B32   15, 24, 12, 0              ; v_scale[pos]
    R4_S_WAIT_LOADCNT    0
    R4_V_MUL_F32_LIT     14, 0x3D800000, 14         ; ks * 0.0625f
    R4_S_MOV_B32         S_EXEC_LO, 27
    R4_V_CMP_GT_U32_E32  28, 13
    R4_V_MOV_B32_E32     24, R_NEG(1)
    R4_V_CNDMASK_B32_E32 13, R_VSRC(24), 13         ; set pos=-1 if >= max_causal_len
    R4_S_BRANCH          .m2_stepA_st
.m2_pos_inv:
    R4_S_MOV_B32         S_EXEC_LO, 27
    R4_V_MOV_B32_E32     13, R_NEG(1)
.m2_stepA_st:
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_DS_STORE_B32      11, 13, 0x2200             ; LDS_pos[j]
    R4_DS_STORE_B32      11, 14, 0x2240             ; LDS_ks[j]
    R4_DS_STORE_B32      11, 15, 0x2280             ; LDS_vs[j]
.m2_stepA_done:
    R4_S_MOV_B32         S_EXEC_LO, 24
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; --- Step B: Coop Load K_fp8[16, 256] + OVERLAPPED V_fp8 Prefetch into v58..v61 ---
    ; row_k = tid >> 4 (0..15), col_k_bytes = (tid & 15) * 16
    R4_V_LSHRREV_B32_E32 12, R_IMM(4), 0
    R4_V_LSHLREV_B32_E32 12, R_IMM(2), 12           ; row_k * 4
    R4_DS_LOAD_B32       13, 12, 0x2200             ; pos = LDS_pos[row_k]
    R4_S_LSHL_B32        25, 3, R_IMM(3)            ; wave * 8 = j0 * 4
    R4_V_MOV_B32_E32     14, 25
    R4_DS_LOAD_B32       24, 14, 0x2200             ; v_pos0 = LDS_pos[j0]
    R4_DS_LOAD_B32       25, 14, 0x2204             ; v_pos1 = LDS_pos[j1]
    R4_S_WAIT_DSCNT      0

    R4_V_MOV_B32_E32     48, R_IMM(0)
    R4_V_MOV_B32_E32     49, R_IMM(0)
    R4_V_MOV_B32_E32     50, R_IMM(0)
    R4_V_MOV_B32_E32     51, R_IMM(0)
    R4_V_CMP_GT_U32_E32  28, 13                     ; valid pos < max_causal_len
    R4_S_AND_SAVEEXEC_B32 24, S_VCC_LO
    R4_V_LSHLREV_B32_E32 14, R_IMM(8), 13           ; pos * 256
    R4_V_AND_B32_E32     15, R_IMM(15), 0
    R4_V_LSHLREV_B32_E32 15, R_IMM(4), 15           ; (tid & 15) * 16
    R4_V_ADD_NC_U32_E32  14, R_VSRC(14), 15
    R4_GLOBAL_LOAD_B128  48, 14, 6, 0               ; 16 FP8 K bytes
    R4_S_WAIT_LOADCNT    0
    R4_S_MOV_B32         S_EXEC_LO, 24

    ; Launch V_fp8 loads into v58..v61 NOW (overlaps K-decode + QK^T + Softmax)
    R4_V_MOV_B32_E32     58, R_IMM(0)
    R4_V_MOV_B32_E32     59, R_IMM(0)
    R4_V_MOV_B32_E32     60, R_IMM(0)
    R4_V_MOV_B32_E32     61, R_IMM(0)
    R4_V_LSHLREV_B32_E32 15, R_IMM(3), 1            ; lane * 8
    R4_V_CMP_GT_U32_E32  28, 24
    R4_S_AND_SAVEEXEC_B32 24, S_VCC_LO
    R4_V_LSHLREV_B32_E32 14, R_IMM(8), 24
    R4_V_ADD_NC_U32_E32  14, R_VSRC(14), 15
    R4_GLOBAL_LOAD_B64   58, 14, 10, 0              ; V_fp8[pos0, d..d+7] -> v[58:59]
    R4_S_MOV_B32         S_EXEC_LO, 24
    R4_V_CMP_GT_U32_E32  28, 25
    R4_S_AND_SAVEEXEC_B32 24, S_VCC_LO
    R4_V_LSHLREV_B32_E32 14, R_IMM(8), 25
    R4_V_ADD_NC_U32_E32  14, R_VSRC(14), 15
    R4_GLOBAL_LOAD_B64   60, 14, 10, 0              ; V_fp8[pos1, d..d+7] -> v[60:61]
    R4_S_MOV_B32         S_EXEC_LO, 24

    ; Decode 16 FP8 bytes (v48..v51) -> 8 BF16x2 (v24..v31) -> 2x ds_store_b128 (exact: FP8 fits in BF16)
    PF_V_CVT_PK_F32_FP8_LO 52, R_VSRC(48)
    PF_V_CVT_PK_F32_FP8_HI 54, R_VSRC(48)
    DSA_PACK_2BF16_EXACT 24, 52, 53
    DSA_PACK_2BF16_EXACT 25, 54, 55
    PF_V_CVT_PK_F32_FP8_LO 52, R_VSRC(49)
    PF_V_CVT_PK_F32_FP8_HI 54, R_VSRC(49)
    DSA_PACK_2BF16_EXACT 26, 52, 53
    DSA_PACK_2BF16_EXACT 27, 54, 55
    PF_V_CVT_PK_F32_FP8_LO 52, R_VSRC(50)
    PF_V_CVT_PK_F32_FP8_HI 54, R_VSRC(50)
    DSA_PACK_2BF16_EXACT 28, 52, 53
    DSA_PACK_2BF16_EXACT 29, 54, 55
    PF_V_CVT_PK_F32_FP8_LO 52, R_VSRC(51)
    PF_V_CVT_PK_F32_FP8_HI 54, R_VSRC(51)
    DSA_PACK_2BF16_EXACT 30, 52, 53
    DSA_PACK_2BF16_EXACT 31, 54, 55
    PF_DS_STORE_B128     9, 24, 0
    PF_DS_STORE_B128     9, 28, 16
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; --- Step C: S_w = Q_bf16[16, 32] @ K_bf16[16, 32]^T via 2x BF16 WMMA ---
    R4_DS_LOAD_B128      24, 4, 0                   ; K d0..d0+15
    R4_DS_LOAD_B128      28, 4, 32                  ; K d1..d1+15
    R4_S_WAIT_DSCNT      0
    PF_V_WMMA_F32_16X16X16_BF16 48, R_VSRC(16), R_VSRC(24), R_IMM(0)
    PF_V_WMMA_F32_16X16X16_BF16 48, R_VSRC(20), R_VSRC(28), R_VSRC(48)
    R4_S_BARRIER                                    ; all waves done reading K_bf16

    ; Dump S_w[16, 16] -> shared LDS[0x0000 + wave*1024 + h*64 + j*4]
%assign _r 0
%rep 8
    R4_DS_STORE_B32      5, (48 + _r), (_r * 64)
%assign _r (_r + 1)
%endrep
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; --- Step D: 256 Threads = 16 Heads x 16 Keys Online Softmax + P_bf16 ---
    R4_DS_LOAD_B32       48, 11, 0x0000
    R4_DS_LOAD_B32       49, 11, 0x0400
    R4_DS_LOAD_B32       50, 11, 0x0800
    R4_DS_LOAD_B32       51, 11, 0x0C00
    R4_DS_LOAD_B32       52, 11, 0x1000
    R4_DS_LOAD_B32       53, 11, 0x1400
    R4_DS_LOAD_B32       54, 11, 0x1800
    R4_DS_LOAD_B32       55, 11, 0x1C00
    R4_V_AND_B32_E32     12, R_IMM(15), 0
    R4_V_LSHLREV_B32_E32 12, R_IMM(2), 12           ; j * 4
    R4_DS_LOAD_B32       24, 12, 0x2200             ; pos[j]
    R4_DS_LOAD_B32       25, 12, 0x2240             ; ks_scaled[j]
    R4_DS_LOAD_B32       26, 12, 0x2280             ; vs[j]
    R4_V_LSHRREV_B32_E32 13, R_IMM(4), 0
    R4_V_LSHLREV_B32_E32 13, R_IMM(2), 13           ; h * 4
    R4_DS_LOAD_B32       27, 13, 0x22C0             ; m_old[h]
    R4_DS_LOAD_B32       28, 13, 0x2300             ; l_old[h]
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER                                    ; all waves done reading S_w

    R4_V_ADD_F32_E32     48, R_VSRC(48), 49
    R4_V_ADD_F32_E32     50, R_VSRC(50), 51
    R4_V_ADD_F32_E32     52, R_VSRC(52), 53
    R4_V_ADD_F32_E32     54, R_VSRC(54), 55
    R4_V_ADD_F32_E32     48, R_VSRC(48), 50
    R4_V_ADD_F32_E32     52, R_VSRC(52), 54
    R4_V_ADD_F32_E32     48, R_VSRC(48), 52         ; dot
    R4_V_MUL_F32_E32     48, R_VSRC(48), 25         ; score = dot * ks * 0.0625

    ; Per-row causal length v15 = (tid < 128) ? causal_len0 (s20) : causal_len1 (s28)
    R4_V_MOV_B32_E32     15, 20
    R4_V_CMP_GT_U32_E32  29, 0                      ; 128 > tid (rows 0..7)?
    R4_V_CNDMASK_B32_E32 15, 28, 15                 ; v15 = rows 0..7 ? s20 : s28

    ; Mask invalid pos[j] >= row_causal_len to -1e30f
    R4_V_MOV_B32_E32     49, 58                     ; -1e30f
    R4_V_CMP_GT_U32_E32  R_VSRC(15), 24             ; row_causal_len > pos[j]
    R4_V_CNDMASK_B32_E32 48, R_VSRC(49), 48         ; v48 = safe score

    ; 16-lane DPP max across j=0..15 -> v49 = m_blk (0 barrier)
    R4_V_MOV_B32_E32     49, R_VSRC(48)
    R4_V_MAX_NUM_F32_DPP 49, 49, 49, 0x00B1
    R4_V_MAX_NUM_F32_DPP 49, 49, 49, 0x004E
    R4_V_MAX_NUM_F32_DPP 49, 49, 49, 0x0164
    R4_V_MAX_NUM_F32_DPP 49, 49, 49, 0x0168

    R4_V_MAX_NUM_F32_E32 50, R_VSRC(27), 49         ; v50 = m_new = max(m_old, m_blk)
    R4_V_SUB_F32_E32     51, R_VSRC(27), 50         ; m_old - m_new
    R4_V_MUL_F32_LIT     51, 0x3FB8AA3B, 51
    R4_V_EXP_F32_E32     51, R_VSRC(51)             ; v51 = alpha = exp(m_old - m_new)

    R4_V_SUB_F32_E32     52, R_VSRC(48), 50         ; score - m_new
    R4_V_MUL_F32_LIT     52, 0x3FB8AA3B, 52
    R4_V_EXP_F32_E32     52, R_VSRC(52)             ; p = exp(score - m_new)
    R4_V_MOV_B32_E32     53, R_IMM(0)
    R4_V_CMP_GT_U32_E32  R_VSRC(15), 24             ; valid pos for this row?
    R4_V_CNDMASK_B32_E32 52, R_VSRC(53), 52         ; zero out masked keys

    ; 16-lane DPP sum of p across j=0..15 -> v53 = l_blk
    R4_V_MOV_B32_E32     53, R_VSRC(52)
    R4_V_ADD_F32_DPP     53, 53, 53, 0x00B1
    R4_V_ADD_F32_DPP     53, 53, 53, 0x004E
    R4_V_ADD_F32_DPP     53, 53, 53, 0x0164
    R4_V_ADD_F32_DPP     53, 53, 53, 0x0168

    R4_V_MUL_F32_E32     28, R_VSRC(28), 51         ; l_old * alpha
    R4_V_ADD_F32_E32     28, R_VSRC(28), 53         ; l_new

    ; Lane j==0 of each head stores updated m_new, l_new, alpha[h]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 12               ; (j*4) == 0
    R4_S_AND_SAVEEXEC_B32 24, S_VCC_LO
    R4_DS_STORE_B32      13, 50, 0x22C0             ; m_new[h]
    R4_DS_STORE_B32      13, 28, 0x2300             ; l_new[h]
    R4_DS_STORE_B32      13, 51, 0x2340             ; alpha[h]
    R4_S_MOV_B32         S_EXEC_LO, 24

    ; Pack P_bf16[h, j] = bf16_rne(p * vs[j]) -> LDS[0x2000 + h*32 + j*2] (full FP32 exp range)
    R4_V_MUL_F32_E32     52, R_VSRC(52), 26         ; p * vs[j]
    R4_V_MOV_B32_DPP     53, 52, 0x00B1             ; partner p * vs[j^1]
    DSA_PACK_2BF16       54, 52, 53
    R4_V_AND_B32_E32     14, R_IMM(1), 0            ; tid & 1
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 14               ; even j only
    R4_S_AND_SAVEEXEC_B32 24, S_VCC_LO
    R4_V_LSHLREV_B32_E32 14, R_IMM(1), 0            ; tid * 2 = h*32 + j*2
    R4_DS_STORE_B32      14, 54, 0x2000
    R4_S_MOV_B32         S_EXEC_LO, 24

    ; --- Step E: Transposed V_bf16_T[256, 16] from ALREADY-PREFETCHED v58..v61 ---
    R4_S_WAIT_LOADCNT    0

    ; Decode & interleave (V[j0, d+k], V[j1, d+k]) -> 8x ds_store_b32 into V_bf16_T (exact FP8->BF16)
    PF_V_CVT_PK_F32_FP8_LO 52, R_VSRC(58)           ; j0: d+0, d+1
    PF_V_CVT_PK_F32_FP8_LO 54, R_VSRC(60)           ; j1: d+0, d+1
    DSA_PACK_2BF16_EXACT 24, 52, 54
    DSA_PACK_2BF16_EXACT 25, 53, 55
    R4_DS_STORE_B32      10, 24, 0
    R4_DS_STORE_B32      10, 25, 32

    PF_V_CVT_PK_F32_FP8_HI 52, R_VSRC(58)           ; j0: d+2, d+3
    PF_V_CVT_PK_F32_FP8_HI 54, R_VSRC(60)           ; j1: d+2, d+3
    DSA_PACK_2BF16_EXACT 24, 52, 54
    DSA_PACK_2BF16_EXACT 25, 53, 55
    R4_DS_STORE_B32      10, 24, 64
    R4_DS_STORE_B32      10, 25, 96

    PF_V_CVT_PK_F32_FP8_LO 52, R_VSRC(59)           ; j0: d+4, d+5
    PF_V_CVT_PK_F32_FP8_LO 54, R_VSRC(61)           ; j1: d+4, d+5
    DSA_PACK_2BF16_EXACT 24, 52, 54
    DSA_PACK_2BF16_EXACT 25, 53, 55
    R4_DS_STORE_B32      10, 24, 128
    R4_DS_STORE_B32      10, 25, 160

    PF_V_CVT_PK_F32_FP8_HI 52, R_VSRC(59)           ; j0: d+6, d+7
    PF_V_CVT_PK_F32_FP8_HI 54, R_VSRC(61)           ; j1: d+6, d+7
    DSA_PACK_2BF16_EXACT 24, 52, 54
    DSA_PACK_2BF16_EXACT 25, 53, 55
    R4_DS_STORE_B32      10, 24, 192
    R4_DS_STORE_B32      10, 25, 224

    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; --- Step F: Rescale O_acc0, O_acc1 by alpha[h] + 2x BF16 WMMA O += P @ V ---
    R4_DS_LOAD_B128      48, 8, 0x2340              ; alpha[row_half + 0..3]
    R4_DS_LOAD_B128      52, 8, 0x2350              ; alpha[row_half + 4..7]
    R4_DS_LOAD_B128      24, 6, 0x2000              ; P_bf16[16, 16]
    R4_DS_LOAD_B128      28, 7, 0                   ; V_bf16_T[w*32 + 0..15, 0..15]
    R4_S_WAIT_DSCNT      0

%assign _r 0
%rep 8
    R4_V_MUL_F32_E32     (32 + _r), R_VSRC(48 + _r), (32 + _r)
    R4_V_MUL_F32_E32     (40 + _r), R_VSRC(48 + _r), (40 + _r)
%assign _r (_r + 1)
%endrep

    PF_V_WMMA_F32_16X16X16_BF16 32, R_VSRC(24), R_VSRC(28), R_VSRC(32)
    R4_DS_LOAD_B128      28, 7, 512                 ; V_bf16_T[w*32 + 16..31, 0..15]
    R4_S_WAIT_DSCNT      0
    PF_V_WMMA_F32_16X16X16_BF16 40, R_VSRC(24), R_VSRC(28), R_VSRC(40)

    R4_S_BARRIER
    R4_S_ADD_CO_U32      26, 26, R_IMM(16)
    R4_S_CMP_LT_U32      26, 21
    R4_S_CBRANCH_SCC1    .m2_kv_lp

; ============================================================================
; Mode 2 Epilogue: Normalize O_acc0, O_acc1 by 1/l[h] -> Store out[tok, h, d]
; ============================================================================
.m2_epilogue:
    R4_DS_LOAD_B128      48, 8, 0x2300              ; l[row_half + 0..3]
    R4_DS_LOAD_B128      52, 8, 0x2310              ; l[row_half + 4..7]
    R4_S_WAIT_DSCNT      0

    R4_V_MOV_B32_E32     15, R_IMM(0)
%assign _r 0
%rep 8
    R4_V_RCP_F32_E32     14, R_VSRC(48 + _r)
    R4_V_CMP_LT_F32_E32  R_IMM(0), (48 + _r)
    R4_V_CNDMASK_B32_E32 14, R_VSRC(15), 14         ; (l > 0) ? inv_l : 0
    PF_V_CMP_NEQ_F32_E32 R_VSRC(48 + _r), (48 + _r)
    R4_V_CNDMASK_B32_E32 (48 + _r), R_VSRC(14), (48 + _r) ; preserve NaN if l is NaN
    R4_V_MUL_F32_E32     (32 + _r), R_VSRC(48 + _r), (32 + _r)
    R4_V_MUL_F32_E32     (40 + _r), R_VSRC(48 + _r), (40 + _r)
%assign _r (_r + 1)
%endrep

    ; Store out[tok, h = (lane>>4)*8 + r, d0 = wave*32 + (lane&15), d1 = d0 + 16]
    R4_V_LSHLREV_B32_E32 12, R_IMM(3), 3            ; h_base = (lane>>4)*8
    R4_S_LSHL_B32        25, 3, R_IMM(7)            ; wave * 128 (32 * 4B)
    R4_V_LSHLREV_B32_E32 13, R_IMM(2), 2            ; (lane&15) * 4
    R4_V_ADD_NC_U32_E32  13, 25, 13
    R4_V_LSHLREV_B32_E32 14, R_IMM(10), 12          ; h_base * 1024
    R4_V_ADD_NC_U32_E32  13, R_VSRC(13), 14         ; byte offset for r=0, d0

%assign _r 0
%rep 8
    R4_V_ADD_NC_U32_E32  14, R_IMM(_r), 12          ; h = h_base + r
    R4_V_CMP_GT_U32_E32  18, 14                     ; n_heads > h
    R4_S_AND_SAVEEXEC_B32 24, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m2_ep_skip_%[_r]
    R4_GLOBAL_STORE_B32  13, (32 + _r), 16, (_r * 1024)
    R4_GLOBAL_STORE_B32  13, (40 + _r), 16, (_r * 1024 + 64)
.m2_ep_skip_%[_r]:
    R4_S_MOV_B32         S_EXEC_LO, 24
%assign _r (_r + 1)
%endrep

.done:
    R4_S_WAIT_LOADCNT    0
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM

; ============================================================================
; MODE 3: Tiled BF16 WMMA Lightning Indexer Scoring (32 Tokens x 4 Heads / WG)
;   8 waves = (mt in 0..1, h in 0..3). Persistent Q_bf16[16, 128] in v32..v63.
;   Coop-loads K_idx_fp8[16, 128] once per 32 tokens (32x DRAM BW reduction),
;   runs 8x BF16 WMMA per 16-key step, ReLU * w_idx_scaled -> 4-head LDS sum ->
;   scores_scratch[tok, p]. LDS: 0x0000..0x1FFF K_bf16 / S_part, 0x2000 w_idx, 0x2200 ks.
; ============================================================================
; Helper: pack 2 F32 -> 1 BF16x2 using v24, v25 scratch (leaves v32..v63 untouched)
%macro M3_PACK_2BF16 3
    R4_V_BFE_U32         24, R_VSRC(%2), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32  24, 56, 24
    R4_V_ADD_NC_U32_E32  24, R_VSRC(%2), 24
    R4_V_BFE_U32         25, R_VSRC(%3), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32  25, 56, 25
    R4_V_ADD_NC_U32_E32  25, R_VSRC(%3), 25
    R4_V_PERM_B32        %1, R_VSRC(25), R_VSRC(24), 57
%endmacro

.mode3_idx_wmma:
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=q_idx, s[6:7]=w_idx, s[8:9]=k_cache, s[10:11]=k_scale
    R4_S_LOAD_B128       12, 0, 32                  ; s[12:13]=scores
    R4_S_LOAD_B128       16, 0, 48                  ; s16=tile_m, s17=scores_stride, s18=n_mt(1|2), s19=p_chunk_size
    R4_S_WAIT_KMCNT      0

    ; Decode (tile_32, p_chunk) from tgid_x (s2) and n_mt (s18: 1 or 2)
    R4_S_MOV_B32         20, R_IMM(0)               ; s20 = tile_32 (0 or 1)
    R4_S_MOV_B32         21, 2                      ; s21 = p_chunk
    R4_S_CMP_EQ_U32      18, R_IMM(2)
    R4_S_CBRANCH_SCC0    .m3_dec_ok
    R4_S_AND_B32         20, 2, R_IMM(1)            ; tile_32 = tgid_x & 1
    R4_S_LSHR_B32        21, 2, R_IMM(1)            ; p_chunk = tgid_x >> 1
.m3_dec_ok:
    R4_S_LSHL_B32        22, 20, R_IMM(5)           ; s22 = tok_base = tile_32 * 32
    R4_S_CMP_LT_U32      22, 16                     ; tok_base < tile_m?
    R4_S_CBRANCH_SCC0    .done

    ; tile_m_rem = min(32, tile_m - tok_base) -> s23; max_causal = pos_start + tok_base + tile_m_rem -> s24
    R4_S_SUB_CO_U32      23, 16, 22
    R4_S_MOV_B32         24, R_IMM(32)
    R4_S_CMP_LT_U32      24, 23
    R4_S_CBRANCH_SCC0    .m3_rem_ok
    R4_S_MOV_B32         23, 24
.m3_rem_ok:
    R4_S_ADD_CO_U32      24, 40, 22                 ; pos_start + tok_base
    R4_S_MOV_B32         29, 24                     ; s29 = pos_tok_base = pos_start + tok_base
    R4_S_ADD_CO_U32      24, 24, 23                 ; s24 = max_causal_len

    ; p_begin = p_chunk * p_chunk_size -> s25; p_end = min(p_begin + p_chunk_size, max_causal_len) -> s26
    R4_S_MUL_I32         25, 21, 19
    R4_S_CMP_LT_U32      25, 24
    R4_S_CBRANCH_SCC0    .done
    R4_S_ADD_CO_U32      26, 25, 19
    R4_S_CMP_LT_U32      24, 26
    R4_S_CBRANCH_SCC0    .m3_pend_ok
    R4_S_MOV_B32         26, 24
.m3_pend_ok:

    ; Advance q_idx (+tok_base*2048), w_idx (+tok_base*16), scores (+tok_base*scores_stride)
    R4_S_LSHL_B32        27, 22, R_IMM(11)
    PF_S_ADD64_U32       4, 27
    R4_S_LSHL_B32        27, 22, R_IMM(4)
    PF_S_ADD64_U32       6, 27
    R4_S_MUL_I32         27, 22, 17
    PF_S_ADD64_U32       12, 27

    ; Advance k_cache (+p_begin*128) and k_scale (+p_begin*4)
    R4_S_LSHL_B32        27, 25, R_IMM(7)
    PF_S_ADD64_U32       8, 27
    R4_S_LSHL_B32        27, 25, R_IMM(2)
    PF_S_ADD64_U32       10, 27

    ; Wave & lane geometry: wave = s3 (0..7), mt = s27 (0|1), h = s28 (0..3)
    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2, R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 3, 2                     ; s3 = wave (0..7)
    R4_S_LSHR_B32        27, 3, R_IMM(2)            ; s27 = mt (0 or 1)
    R4_S_AND_B32         28, 3, R_IMM(3)            ; s28 = h (0..3)
    R4_V_AND_B32_E32     2, R_IMM(15), 1            ; v2 = lane & 15
    R4_V_LSHRREV_B32_E32 3, R_IMM(4),  1            ; v3 = lane >> 4 (0 or 1)

    ; BF16 packing + NaN constants
    R4_S_MOV_B32_LIT     56, 0x00007FFF
    R4_S_MOV_B32_LIT     57, 0x07060302
    R4_S_MOV_B32_LIT     58, 0xF149F2CA             ; -1e30f

    ; Load w_idx[0..tile_m_rem-1, 0..3] * (1/(4*sqrt(128))) -> LDS[0x2000 + mt*256 + h*64 + r*4]
    ; 128 threads (tid < 128): tok_loc = tid >> 2 (0..31), h_loc = tid & 3 (0..3)
    R4_S_MOV_B32_LIT     30, 128
    R4_V_CMP_GT_U32_E32  30, 0
    R4_S_AND_SAVEEXEC_B32 31, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m3_w_done
    R4_V_LSHRREV_B32_E32 12, R_IMM(2), 0            ; tok_loc (0..31)
    R4_V_AND_B32_E32     13, R_IMM(3), 0            ; h_loc (0..3)
    R4_V_MOV_B32_E32     14, R_IMM(0)               ; default 0.0f
    R4_V_CMP_GT_U32_E32  23, 12                     ; tok_loc < tile_m_rem?
    R4_S_AND_SAVEEXEC_B32 32, S_VCC_LO
    R4_V_LSHLREV_B32_E32 15, R_IMM(2), 0            ; tid * 4 = tok_loc*16 + h_loc*4
    R4_GLOBAL_LOAD_B32   14, 15, 6, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_MUL_F32_LIT     14, 0x3CB504F3, 14         ; * 1/(4*sqrt(128))
    R4_S_MOV_B32         S_EXEC_LO, 32
    ; LDS off = (tok_loc>>4)*256 + h_loc*64 + (tok_loc&15)*4
    R4_V_LSHRREV_B32_E32 15, R_IMM(4), 12
    R4_V_LSHLREV_B32_E32 15, R_IMM(8), 15           ; mt * 256
    R4_V_LSHLREV_B32_E32 16, R_IMM(6), 13           ; h * 64
    R4_V_ADD_NC_U32_E32  15, R_VSRC(15), 16
    R4_V_AND_B32_E32     12, R_IMM(15), 12
    R4_V_LSHLREV_B32_E32 12, R_IMM(2), 12           ; r * 4
    R4_V_ADD_NC_U32_E32  15, R_VSRC(15), 12
    R4_DS_STORE_B32      15, 14, 0x2000
.m3_w_done:
    R4_S_MOV_B32         S_EXEC_LO, 31

    ; Load persistent Q_bf16[16, 128] for this wave's (mt, h) into v32..v63
    ; tok_loc = mt*16 + (lane & 15), d_base = h*128 + (lane>>4)*8
%assign _r 32
%rep 32
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    R4_S_LSHL_B32        30, 27, R_IMM(4)           ; mt * 16
    R4_V_ADD_NC_U32_E32  12, 30, 2                  ; tok_loc = mt*16 + (lane & 15)
    R4_V_CMP_GT_U32_E32  23, 12                     ; tok_loc < tile_m_rem?
    R4_S_AND_SAVEEXEC_B32 31, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m3_q_done
    R4_V_LSHLREV_B32_E32 13, R_IMM(11), 12          ; tok_loc * 2048
    R4_S_LSHL_B32        32, 28, R_IMM(9)           ; h * 512 (128 * 4B)
    R4_V_ADD_NC_U32_E32  13, 32, 13
    R4_V_LSHLREV_B32_E32 14, R_IMM(5), 3            ; (lane>>4) * 32 (8 * 4B)
    R4_V_ADD_NC_U32_E32  13, R_VSRC(13), 14
%assign _kb 0
%rep 8
    R4_GLOBAL_LOAD_B128  16, 13, 4, (_kb * 64 + 0)
    R4_GLOBAL_LOAD_B128  20, 13, 4, (_kb * 64 + 16)
    R4_S_WAIT_LOADCNT    0
    M3_PACK_2BF16        (32 + _kb * 4 + 0), 16, 17
    M3_PACK_2BF16        (32 + _kb * 4 + 1), 18, 19
    M3_PACK_2BF16        (32 + _kb * 4 + 2), 20, 21
    M3_PACK_2BF16        (32 + _kb * 4 + 3), 22, 23
%assign _kb (_kb + 1)
%endrep
.m3_q_done:
    R4_S_MOV_B32         S_EXEC_LO, 31

    ; Precompute permanent Mode 3 offsets in v4..v11:
    ;   v4 = K_bf16 WMMA load off: (lane&15)*256 + (lane>>4)*16
    R4_V_LSHLREV_B32_E32 4,  R_IMM(8), 2
    R4_V_LSHLREV_B32_E32 12, R_IMM(4), 3
    R4_V_ADD_NC_U32_E32  4,  R_VSRC(4), 12
    ;   v5 = S_part LDS store off: mt*4096 + h*1024 + (lane>>4)*512 + (lane&15)*4
    R4_S_LSHL_B32        30, 27, R_IMM(12)          ; mt * 4096
    R4_S_LSHL_B32        32, 28, R_IMM(10)          ; h * 1024
    R4_S_ADD_CO_U32      30, 30, 32
    R4_V_LSHLREV_B32_E32 5,  R_IMM(9), 3            ; (lane>>4) * 512
    R4_V_ADD_NC_U32_E32  5,  30, 5
    R4_V_LSHLREV_B32_E32 12, R_IMM(2), 2            ; (lane&15) * 4
    R4_V_ADD_NC_U32_E32  5,  R_VSRC(5), 12
    ;   v6 = K_fp8 coop load off: (tid>>4)*128 + (tid&15)*8
    R4_V_LSHRREV_B32_E32 6,  R_IMM(4), 0
    R4_V_LSHLREV_B32_E32 6,  R_IMM(7), 6
    R4_V_AND_B32_E32     12, R_IMM(15), 0
    R4_V_LSHLREV_B32_E32 12, R_IMM(3), 12
    R4_V_ADD_NC_U32_E32  6,  R_VSRC(6), 12
    ;   v7 = K_bf16 coop LDS store off: tid * 16
    R4_V_LSHLREV_B32_E32 7,  R_IMM(4), 0
    ;   v8 = w_idx_scaled LDS load off: mt*256 + h*64 + (lane>>4)*32
    R4_S_LSHL_B32        30, 27, R_IMM(8)           ; mt * 256
    R4_S_LSHL_B32        32, 28, R_IMM(6)           ; h * 64
    R4_S_ADD_CO_U32      30, 30, 32
    R4_V_LSHLREV_B32_E32 8,  R_IMM(5), 3            ; (lane>>4) * 32
    R4_V_ADD_NC_U32_E32  8,  30, 8
    ;   v9 = S_part reduction off: tid * 4
    R4_V_LSHLREV_B32_E32 9,  R_IMM(2), 0
    ;   v10 = ks load off: (tid & 15) * 4
    R4_V_AND_B32_E32     10, R_IMM(15), 0
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 10
    ;   v11 = (tid >> 4) * scores_stride_bytes; s34 = 16 * scores_stride_bytes
    R4_V_LSHRREV_B32_E32 12, R_IMM(4), 0            ; row_local (0..15)
    R4_V_MUL_LO_U32      11, 17, R_VSRC(12)
    R4_S_LSHL_B32        34, 17, R_IMM(4)           ; 16 * scores_stride_bytes
    R4_S_MOV_B32_LIT     35, 2048                   ; 16 * 128 B (k_cache stride)

    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Main 16-Key Loop: s25 = p_cur = p_begin, p_begin+16, ... < p_end (s26)
.m3_p_lp:
    ; Step 1: Coop-load K_idx_fp8[16, 128] (8 B/thread) + ks[16] (tid 0..15)
    R4_V_LSHRREV_B32_E32 12, R_IMM(4), 0            ; row_k (0..15)
    R4_V_ADD_NC_U32_E32  12, 25, 12                 ; p_k = p_cur + row_k
    R4_V_MOV_B32_E32     14, R_IMM(0)
    R4_V_MOV_B32_E32     15, R_IMM(0)
    R4_V_CMP_GT_U32_E32  26, 12                     ; p_k < p_end
    R4_S_AND_SAVEEXEC_B32 31, S_VCC_LO
    R4_GLOBAL_LOAD_B64   14, 6, 8, 0                ; 8 FP8 bytes -> v[14:15]
    R4_S_MOV_B32         S_EXEC_LO, 31

    ; Load ks[0..15] on tid 0..15 -> LDS[0x2200 + tid*4]
    R4_V_CMP_GT_U32_E32  R_IMM(16), 0
    R4_S_AND_SAVEEXEC_B32 31, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m3_ks_done
    R4_V_ADD_NC_U32_E32  12, 25, 0                  ; p_cur + tid
    R4_V_MOV_B32_E32     13, R_IMM(0)
    R4_V_CMP_GT_U32_E32  26, 12
    R4_S_AND_SAVEEXEC_B32 32, S_VCC_LO
    R4_GLOBAL_LOAD_B32   13, 9, 10, 0               ; k_scale[p_cur + tid]
    R4_S_WAIT_LOADCNT    0
    R4_S_MOV_B32         S_EXEC_LO, 32
    R4_DS_STORE_B32      9, 13, 0x2200
.m3_ks_done:
    R4_S_MOV_B32         S_EXEC_LO, 31

    ; Wait for K_fp8 -> decode 8 FP8 bytes -> 4 BF16x2 -> ds_store_b128 to LDS[0x0000]
    R4_S_WAIT_LOADCNT    0
    PF_V_CVT_PK_F32_FP8_LO 24, R_VSRC(14)
    PF_V_CVT_PK_F32_FP8_HI 26, R_VSRC(14)
    DSA_PACK_2BF16_EXACT 28, 24, 25
    DSA_PACK_2BF16_EXACT 29, 26, 27
    PF_V_CVT_PK_F32_FP8_LO 24, R_VSRC(15)
    PF_V_CVT_PK_F32_FP8_HI 26, R_VSRC(15)
    DSA_PACK_2BF16_EXACT 30, 24, 25
    DSA_PACK_2BF16_EXACT 31, 26, 27
    PF_DS_STORE_B128     7, 28, 0
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Step 2: 8x BF16 WMMA across d=0..127 (double-buffered K_bf16 in v[24:27] / v[28:31])
    R4_DS_LOAD_B128      24, 4, 0                   ; prefetch kb=0
%assign _kb 0
%rep 8
    %assign _cur (24 + (_kb & 1) * 4)
    %assign _nxt (24 + ((_kb + 1) & 1) * 4)
    %if _kb < 7
        R4_DS_LOAD_B128  _nxt, 4, ((_kb + 1) * 32)
        R4_S_WAIT_DSCNT  1
    %else
        R4_S_WAIT_DSCNT  0
    %endif
    %if _kb == 0
        PF_V_WMMA_F32_16X16X16_BF16 16, R_VSRC(32 + _kb * 4), R_VSRC(_cur), R_IMM(0)
    %else
        PF_V_WMMA_F32_16X16X16_BF16 16, R_VSRC(32 + _kb * 4), R_VSRC(_cur), R_VSRC(16)
    %endif
%assign _kb (_kb + 1)
%endrep

    ; Load w_idx_scaled[mt, h, (lane>>4)*8 + 0..7] -> v[24:31] before barrier
    R4_DS_LOAD_B128      24, 8, 0x2000
    R4_DS_LOAD_B128      28, 8, 0x2010
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER                                    ; all waves done reading K_bf16[0x0000..0x0FFF]

    ; Step 3: NaN-preserving ReLU(dot) * w_idx_scaled -> store S_part[mt, h, row, j] to LDS[0x0000..0x1FFF]
%assign _r 0
%rep 8
    R4_V_MAX_NUM_F32_E32 12, R_IMM(0), (16 + _r)
    PF_V_CMP_NEQ_F32_E32 R_VSRC(16 + _r), (16 + _r)
    R4_V_CNDMASK_B32_E32 (16 + _r), R_VSRC(12), (16 + _r)
    R4_V_MUL_F32_E32     (16 + _r), R_VSRC(24 + _r), (16 + _r)
    R4_DS_STORE_B32      5, (16 + _r), (_r * 64)
%assign _r (_r + 1)
%endrep
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Step 4: 256 threads sum 4 heads for mt=0 & mt=1, multiply ks[j], NaN->-1e30f, store scores[tok, p]
    R4_DS_LOAD_B32       16, 9, 0x0000
    R4_DS_LOAD_B32       17, 9, 0x0400
    R4_DS_LOAD_B32       18, 9, 0x0800
    R4_DS_LOAD_B32       19, 9, 0x0C00
    R4_DS_LOAD_B32       20, 9, 0x1000
    R4_DS_LOAD_B32       21, 9, 0x1400
    R4_DS_LOAD_B32       22, 9, 0x1800
    R4_DS_LOAD_B32       23, 9, 0x1C00
    R4_DS_LOAD_B32       24, 10, 0x2200             ; ks[j]
    R4_S_WAIT_DSCNT      0

    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    R4_V_MUL_F32_E32     16, R_VSRC(16), 24
    PF_V_CMP_NEQ_F32_E32 R_VSRC(16), 16
    R4_V_MOV_B32_E32     25, 58
    R4_V_CNDMASK_B32_E32 16, R_VSRC(16), 25

    R4_V_ADD_F32_E32     20, R_VSRC(20), 21
    R4_V_ADD_F32_E32     22, R_VSRC(22), 23
    R4_V_ADD_F32_E32     20, R_VSRC(20), 22
    R4_V_MUL_F32_E32     20, R_VSRC(20), 24
    PF_V_CMP_NEQ_F32_E32 R_VSRC(20), 20
    R4_V_CNDMASK_B32_E32 20, R_VSRC(20), 25

    ; Compute p = p_cur + j (v12), p*4 (v13), row_local = tid >> 4 (v14)
    R4_V_AND_B32_E32     12, R_IMM(15), 0           ; j = tid & 15
    R4_V_ADD_NC_U32_E32  12, 25, 12                 ; p = p_cur + j
    R4_V_LSHLREV_B32_E32 13, R_IMM(2), 12           ; p * 4
    R4_V_LSHRREV_B32_E32 14, R_IMM(4), 0            ; row_local (0..15)

    ; Store mt=0 if (row_local < tile_m_rem) && (p < pos_tok_base + row_local + 1)
    R4_V_ADD_NC_U32_E32  15, 29, 14                 ; pos_tok_base + row_local
    R4_V_ADD_NC_U32_E32  15, R_IMM(1), 15           ; causal_len0
    R4_V_CMP_GT_U32_E32  23, 14                     ; tile_m_rem > row_local
    R4_S_AND_SAVEEXEC_B32 31, S_VCC_LO
    R4_V_CMP_GT_U32_E32  R_VSRC(15), 12             ; causal_len0 > p
    R4_S_AND_SAVEEXEC_B32 32, S_VCC_LO
    R4_V_ADD_NC_U32_E32  26, R_VSRC(11), 13         ; row_local*stride + p*4
    R4_GLOBAL_STORE_B32  26, 16, 12, 0
    R4_S_MOV_B32         S_EXEC_LO, 32
    R4_S_MOV_B32         S_EXEC_LO, 31

    ; Store mt=1 if (row_local + 16 < tile_m_rem) && (p < pos_tok_base + row_local + 17)
    R4_V_ADD_NC_U32_E32  14, R_IMM(16), 14          ; row_local + 16
    R4_V_ADD_NC_U32_E32  15, R_IMM(16), 15          ; causal_len1
    R4_V_CMP_GT_U32_E32  23, 14                     ; tile_m_rem > row_local + 16
    R4_S_AND_SAVEEXEC_B32 31, S_VCC_LO
    R4_V_CMP_GT_U32_E32  R_VSRC(15), 12             ; causal_len1 > p
    R4_S_AND_SAVEEXEC_B32 32, S_VCC_LO
    R4_V_ADD_NC_U32_E32  26, 34, 11                 ; (row_local + 16)*stride
    R4_V_ADD_NC_U32_E32  26, R_VSRC(26), 13         ; + p*4
    R4_GLOBAL_STORE_B32  26, 20, 12, 0
    R4_S_MOV_B32         S_EXEC_LO, 32
    R4_S_MOV_B32         S_EXEC_LO, 31

    R4_S_BARRIER                                    ; all threads done reading S_part before next K_bf16
    PF_S_ADD64_U32       8, 35                      ; k_cache += 2048
    PF_S_ADD64_U32       10, R_IMM(64)              ; k_scale += 64
    R4_S_ADD_CO_U32      25, 25, R_IMM(16)          ; p_cur += 16
    R4_S_CMP_LT_U32      25, 26
    R4_S_CBRANCH_SCC1    .m3_p_lp
    R4_S_BRANCH          .done
