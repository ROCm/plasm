; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_router_top10.asm - RDNA4 (gfx1201) Fused B=1..8
;   Mistral 5 Nano MoE Router (router_bias_space="score", Top-10 of 512,
;   exact smaller-e tie-breaking, routed_scale=3.16) + EP1/EP2 Local Filter
;   (e % tp == rank, le = e / tp) + Vectorized 32-Wide VGPR Deduplicator +
;   Deterministic 128-Element Wave32 Bitonic Sort (Ascending)
;
; 1 workgroup of 256 threads (8 Wave32s = up to 8 tokens), 320B LDS, 56 VGPRs:
;   - Phase 1: Active Wave32s (tok < n_tok) compute s[e] = sigmoid(logits[e]),
;              key[e] = s[e] + router_biases[e] for all 512 experts (16/lane),
;              select top-10 with EXACT smaller-e tie-breaking across lanes,
;              normalize w_j = 3.16 * s[e_j] / sum(s), write topk_ids & topk_w
;              to global AND topk_ids[tok, 0..9] to LDS (320B).
;   - 1 s_barrier
;   - Phase 2: Wave 0 filters local experts (e % tp == rank -> le = e / tp),
;              runs 32-wide vectorized VGPR dedup over up to 8*10 = 80 slots
;              into 4 banks x 32 lanes = 128 entries (v16..v19 ids, v20..v23
;              mask, v24..v27 slots), then runs a 28-step 128-element Wave32
;              VGPR bitonic sort (0 extra LDS, 0 loops) so uniq_ids[0..u_cnt-1]
;              are strictly ascending local expert IDs (0xFFFFFFFF at u_cnt..127)
;
; Kernarg (80B):
;   +0x00: u64 topk_ids       (u32[n_tok, 10], global expert IDs 0..511)
;   +0x08: u64 topk_w         (f32[n_tok, 10])
;   +0x10: u64 logits         (f32[n_tok, 512])
;   +0x18: u64 router_biases  (f32[512] or 0)
;   +0x20: u64 uniq_ids       (u32[128], ascending local expert IDs e/tp, unused=0xFFFFFFFF)
;   +0x28: u64 uniq_mask      (u32[128], bit tok set)
;   +0x30: u64 uniq_slots     (u32[128], nibble tok*4 = slot 0..9)
;   +0x38: u32 n_tok          (1..8)
;   +0x3C: u32 tp             (1 or 2)
;   +0x40: u32 rank           (0..tp-1)
;   +0x44: u32 bias_on_logits (0 = score space [Nano], 1 = logit space [Flash])
;   +0x48: u64 reserved2      (0)
; Launch: block_x = 256, grid_x = 256, lds_bytes = 320
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"

RDNA4_KERNEL_DESC 256, 80, 320, 56, 0, 0x80
times (256 - 64) db 0

; Local verified GFX12 VOPC float equality (v_cmp_eq_f32_e32 vcc_lo, src0, vsrc1)
%macro M5_V_CMP_EQ_F32_E32 2
    dd (0x7C240000 | (((%2) & 0xFF) << 9) | ((%1) & 0x1FF))
%endmacro

; Helper: dedup one local expert `le` (in SGPR %2) for slot_imm %1 (0..9)
; Table across 4 banks of 32 lanes:
;   ids:   v16, v17, v18, v19
;   mask:  v20, v21, v22, v23
;   slots: v24, v25, v26, v27
; Uses s13=u_cnt, s22=1<<tok, s23=tok*4, s21=slot<<(tok*4), s17=tmp, v8=tmp, v0=lane
%macro DEDUP_ONE_SLOT_4B 2          ; slot_imm (0..9), le_sgpr
    ; Skip if le_sgpr == 0xFFFFFFFF (filtered non-local expert)
    R4_S_CMP_EQ_U32      %2, R_NEG(1)
    R4_S_CBRANCH_SCC1    %%done_slot

    R4_S_LSHL_B32        21, R_IMM(%1), 23          ; s21 = slot << (tok * 4)

%assign _b 0
%rep 4
    R4_V_CMP_EQ_U32_E32  %2, (16 + _b)
    R4_S_CMP_EQ_U32      S_VCC_LO, R_IMM(0)
    R4_S_CBRANCH_SCC1    %%chk_next_%[_b]
    R4_V_OR_B32_E32      8, 22, (20 + _b)
    R4_V_CNDMASK_B32_E32 (20 + _b), R_VSRC(20 + _b), 8
    R4_V_OR_B32_E32      8, 21, (24 + _b)
    R4_V_CNDMASK_B32_E32 (24 + _b), R_VSRC(24 + _b), 8
    R4_S_BRANCH          %%done_slot
%%chk_next_%[_b]:
%assign _b (_b + 1)
%endrep

    ; Not found: insert at bank = u_cnt >> 5, lane = u_cnt & 31
    R4_S_LSHR_B32        18, 13, R_IMM(5)           ; bank (0..3)
    R4_S_AND_B32         17, 13, R_IMM(31)          ; lane_idx
    R4_V_CMP_EQ_U32_E32  17, 0                      ; vcc_lo = (lane == lane_idx)
%assign _b 0
%rep 4
    R4_S_CMP_EQ_U32      18, R_IMM(_b)
    R4_S_CBRANCH_SCC0    %%ins_next_%[_b]
    R4_V_MOV_B32_E32     8, %2
    R4_V_CNDMASK_B32_E32 (16 + _b), R_VSRC(16 + _b), 8
    R4_V_MOV_B32_E32     8, 22
    R4_V_CNDMASK_B32_E32 (20 + _b), R_VSRC(20 + _b), 8
    R4_V_MOV_B32_E32     8, 21
    R4_V_CNDMASK_B32_E32 (24 + _b), R_VSRC(24 + _b), 8
    R4_S_BRANCH          %%ins_inc
%%ins_next_%[_b]:
%assign _b (_b + 1)
%endrep
%%ins_inc:
    R4_S_ADD_CO_U32      13, 13, R_IMM(1)
%%done_slot:
%endmacro

; Intra-bank Wave32 bitonic compare-exchange for NB banks (0..NB-1):
;   %1 = j (1, 2, 4, 8, 16)
;   %2 = m_asc (32-bit lane mask where ascending bank wants min)
;   %3 = flip_mask (4-bit mask: bit b = 1 means bank b is descending, i.e. uses ~m_asc)
;   %4 = NB (1, 2, or 4 active banks)
; Uses DPP for j=1,2,4,8 and ds_bpermute for j=16
%macro BITONIC_INTRA_NB 4
%if (%1) == 16
    R4_V_XOR_B32_E32     14, R_IMM(16), 0           ; partner = lane ^ 16
    R4_V_LSHLREV_B32_E32 14, R_IMM(2), 14           ; partner * 4
%endif
    R4_S_MOV_B32_LIT     17, (%2)
    R4_S_MOV_B32_LIT     18, ((~(%2)) & 0xFFFFFFFF)
%assign _b 0
%rep (%4)
%if (%1) == 1
    R4_V_MOV_B32_DPP     8,  (16 + _b), 0x00B1
    R4_V_MOV_B32_DPP     9,  (20 + _b), 0x00B1
    R4_V_MOV_B32_DPP     10, (24 + _b), 0x00B1
%elif (%1) == 2
    R4_V_MOV_B32_DPP     8,  (16 + _b), 0x004E
    R4_V_MOV_B32_DPP     9,  (20 + _b), 0x004E
    R4_V_MOV_B32_DPP     10, (24 + _b), 0x004E
%elif (%1) == 4
    R4_V_MOV_B32_DPP     8,  (16 + _b), 0x0164
    R4_V_MOV_B32_DPP     9,  (20 + _b), 0x0164
    R4_V_MOV_B32_DPP     10, (24 + _b), 0x0164
%elif (%1) == 8
    R4_V_MOV_B32_DPP     8,  (16 + _b), 0x0168
    R4_V_MOV_B32_DPP     9,  (20 + _b), 0x0168
    R4_V_MOV_B32_DPP     10, (24 + _b), 0x0168
%else
    R4_DS_BPERMUTE_B32   8,  14, (16 + _b)
    R4_DS_BPERMUTE_B32   9,  14, (20 + _b)
    R4_DS_BPERMUTE_B32   10, 14, (24 + _b)
    R4_S_WAIT_DSCNT      0
%endif
    R4_V_CMP_LT_U32_E32  R_VSRC(8), (16 + _b)
    R4_S_MOV_B32         15, S_VCC_LO
    R4_V_CMP_GT_U32_E32  R_VSRC(8), (16 + _b)
    R4_S_MOV_B32         16, S_VCC_LO
%if (((%3) >> _b) & 1) == 0
    R4_S_AND_B32         15, 15, 17
    R4_S_AND_B32         16, 16, 18
%else
    R4_S_AND_B32         15, 15, 18
    R4_S_AND_B32         16, 16, 17
%endif
    R4_S_OR_B32          S_VCC_LO, 15, 16
    R4_V_CNDMASK_B32_E32 (16 + _b), R_VSRC(16 + _b), 8
    R4_V_CNDMASK_B32_E32 (20 + _b), R_VSRC(20 + _b), 9
    R4_V_CNDMASK_B32_E32 (24 + _b), R_VSRC(24 + _b), 10
%assign _b (_b + 1)
%endrep
%endmacro

; Cross-bank compare-exchange between bank %1 (lo) and bank %2 (hi):
;   %3 = 0 => ascending (lo = min, hi = max); %3 = 1 => descending (lo = max, hi = min)
%macro BITONIC_CROSS_2B 3
%if (%3) == 0
    R4_V_CMP_LT_U32_E32  R_VSRC(16 + %2), (16 + %1) ; vcc = (hi < lo)
%else
    R4_V_CMP_GT_U32_E32  R_VSRC(16 + %2), (16 + %1) ; vcc = (hi > lo)
%endif
    R4_V_CNDMASK_B32_E32 8, R_VSRC(16 + %1), (16 + %2)
    R4_V_CNDMASK_B32_E32 (16 + %2), R_VSRC(16 + %2), (16 + %1)
    R4_V_MOV_B32_E32     (16 + %1), R_VSRC(8)
    R4_V_CNDMASK_B32_E32 8, R_VSRC(20 + %1), (20 + %2)
    R4_V_CNDMASK_B32_E32 (20 + %2), R_VSRC(20 + %2), (20 + %1)
    R4_V_MOV_B32_E32     (20 + %1), R_VSRC(8)
    R4_V_CNDMASK_B32_E32 8, R_VSRC(24 + %1), (24 + %2)
    R4_V_CNDMASK_B32_E32 (24 + %2), R_VSRC(24 + %2), (24 + %1)
    R4_V_MOV_B32_E32     (24 + %1), R_VSRC(8)
%endmacro

; ============================================================================
; Prologue
; ============================================================================
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=topk_ids, s[6:7]=topk_w, s[8:9]=logits, s[10:11]=biases
    R4_S_LOAD_B256       24, 0, 32                  ; s[24:25]=u_ids, s[26:27]=u_mask, s[28:29]=u_slots, s30=n_tok, s31=tp
    R4_S_LOAD_B64        44, 0, 64                  ; s44 = rank, s45 = bias_on_logits
    R4_S_WAIT_KMCNT      0

    ; wave_id = tok (0..7) in s2, lane = tid & 31 in v15, lane*4 in v1
    R4_V_LSHRREV_B32_E32 1, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 2, 1                     ; s2 = tok (0..7)
    R4_V_AND_B32_E32     15, R_IMM(31), 0           ; v15 = lane (0..31)
    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 15            ; v1 = lane * 4

    ; Inactive waves (tok >= n_tok) skip directly to barrier
    R4_S_CMP_LT_U32      2, 30
    R4_S_CBRANCH_SCC0    .after_p1

    ; Offset topk_ids & topk_w by tok * 40, logits by tok * 2048
    R4_S_MUL_I32         12, 2, R_IMM(40)           ; s12 = tok * 40 (also LDS base)
    R4_S_ADD_CO_U32      4, 4, 12
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_S_ADD_CO_U32      6, 6, 12
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_LSHL_B32        13, 2, R_IMM(11)           ; tok * 2048 (512 * 4)
    R4_S_ADD_CO_U32      8, 8, 13
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)

    ; Load 512 logits (16 per lane) -> v32..v47
%assign _k 0
%rep 16
    R4_GLOBAL_LOAD_B32   (32 + _k), 1, 8, (_k * 128)
%assign _k (_k + 1)
%endrep

    ; Load 512 router_biases (if non-null) -> v16..v31, else 0.0f
    R4_S_OR_B32          13, 10, 11
    R4_S_CMP_EQ_U32      13, R_IMM(0)
    R4_S_CBRANCH_SCC1    .zero_bias
%assign _k 0
%rep 16
    R4_GLOBAL_LOAD_B32   (16 + _k), 1, 10, (_k * 128)
%assign _k (_k + 1)
%endrep
    R4_S_BRANCH          .wait_loads
.zero_bias:
%assign _k 0
%rep 16
    R4_V_MOV_B32_E32     (16 + _k), R_IMM(0)
%assign _k (_k + 1)
%endrep
.wait_loads:
    R4_S_WAIT_LOADCNT    0

    ; Compute s[k] = sigmoid(logits[k]) in v32..v47, key[k] in v16..v31
    ; bias_on_logits == 0 (Nano): key = s + bias; == 1 (Flash): key = logit + bias
    R4_S_CMP_EQ_U32      45, R_IMM(0)
    R4_S_CBRANCH_SCC1    .key_score_space
%assign _k 0
%rep 16
    R4_V_ADD_F32_E32     (16 + _k), R_VSRC(32 + _k), (16 + _k)
    R4_V_MUL_F32_LIT     (32 + _k), 0xBFB8AA3B, (32 + _k)
    R4_V_EXP_F32_E32     (32 + _k), R_VSRC(32 + _k)
    R4_V_ADD_F32_E32     (32 + _k), R_F1, (32 + _k)
    R4_V_RCP_F32_E32     (32 + _k), R_VSRC(32 + _k)
%assign _k (_k + 1)
%endrep
    R4_S_BRANCH          .key_done
.key_score_space:
%assign _k 0
%rep 16
    R4_V_MUL_F32_LIT     (32 + _k), 0xBFB8AA3B, (32 + _k)
    R4_V_EXP_F32_E32     (32 + _k), R_VSRC(32 + _k)
    R4_V_ADD_F32_E32     (32 + _k), R_F1, (32 + _k)
    R4_V_RCP_F32_E32     (32 + _k), R_VSRC(32 + _k)
    R4_V_ADD_F32_E32     (16 + _k), R_VSRC(32 + _k), (16 + _k)
%assign _k (_k + 1)
%endrep
.key_done:

    ; Iteratively select top-10 (j = 0..9) with EXACT smaller-e tie-breaking
    R4_V_MOV_B32_E32     48, R_IMM(0)               ; v48 = s_sum = 0.0f
    R4_S_MOV_B32_LIT     19, 0xFF800000             ; -inf
    R4_V_MOV_B32_E32     49, 19                     ; v49 = -inf
    R4_S_MOV_B32         14, R_IMM(0)               ; s14 = j = 0..9

.topk_lp:
    ; Intra-lane ascending scan k = 0..15 (strict > keeps smaller e on tie)
    R4_V_MOV_B32_E32     2, R_VSRC(16)              ; v2 = best_key
    R4_V_MOV_B32_E32     3, R_VSRC(15)              ; v3 = best_id = lane
    R4_V_MOV_B32_E32     4, R_VSRC(32)              ; v4 = best_s
    R4_V_MOV_B32_E32     5, R_VSRC(15)              ; v5 = cur_id
%assign _k 1
%rep 15
    R4_V_ADD_NC_U32_E32  5, R_IMM(32), 5
    R4_V_CMP_GT_F32_E32  R_VSRC(16 + _k), 2         ; key[k] > best_key
    R4_V_CNDMASK_B32_E32 2, R_VSRC(2), (16 + _k)
    R4_V_CNDMASK_B32_E32 3, R_VSRC(3), 5
    R4_V_CNDMASK_B32_E32 4, R_VSRC(4), (32 + _k)
%assign _k (_k + 1)
%endrep

    ; Cross-lane Wave32 reduction with exact tie-break (4x 1-cycle DPP + 1x ds_bpermute for st=16):
    ;   take partner iff (p_key > best_key) || (p_key == best_key && p_id < best_id)
%assign _st 16
%rep 5
%if _st == 16
    R4_V_XOR_B32_E32     6, R_IMM(16), 15
    R4_V_LSHLREV_B32_E32 6, R_IMM(2), 6
    R4_DS_BPERMUTE_B32   7, 6, 2                    ; p_key
    R4_DS_BPERMUTE_B32   8, 6, 3                    ; p_id
    R4_DS_BPERMUTE_B32   9, 6, 4                    ; p_s
    R4_S_WAIT_DSCNT      0
%elif _st == 8
    R4_V_MOV_B32_DPP     7, 2, 0x0168
    R4_V_MOV_B32_DPP     8, 3, 0x0168
    R4_V_MOV_B32_DPP     9, 4, 0x0168
%elif _st == 4
    R4_V_MOV_B32_DPP     7, 2, 0x0164
    R4_V_MOV_B32_DPP     8, 3, 0x0164
    R4_V_MOV_B32_DPP     9, 4, 0x0164
%elif _st == 2
    R4_V_MOV_B32_DPP     7, 2, 0x004E
    R4_V_MOV_B32_DPP     8, 3, 0x004E
    R4_V_MOV_B32_DPP     9, 4, 0x004E
%else
    R4_V_MOV_B32_DPP     7, 2, 0x00B1
    R4_V_MOV_B32_DPP     8, 3, 0x00B1
    R4_V_MOV_B32_DPP     9, 4, 0x00B1
%endif
    R4_V_CMP_GT_F32_E32  R_VSRC(7), 2               ; p_key > best_key
    R4_S_MOV_B32         15, S_VCC_LO
    M5_V_CMP_EQ_F32_E32  R_VSRC(7), 2               ; p_key == best_key
    R4_S_MOV_B32         16, S_VCC_LO
    R4_V_CMP_LT_U32_E32  R_VSRC(8), 3               ; p_id < best_id
    R4_S_AND_B32         16, 16, S_VCC_LO
    R4_S_OR_B32          S_VCC_LO, 15, 16
    R4_V_CNDMASK_B32_E32 2, R_VSRC(2), 7
    R4_V_CNDMASK_B32_E32 3, R_VSRC(3), 8
    R4_V_CNDMASK_B32_E32 4, R_VSRC(4), 9
%assign _st (_st >> 1)
%endrep

    ; Broadcast canonical winner id -> s16; lane 0 stores global + LDS + adds s_sum
    R4_V_READFIRSTLANE_B32 16, 3
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 15
    R4_S_AND_SAVEEXEC_B32 13, S_VCC_LO
    R4_S_LSHL_B32        15, 14, R_IMM(2)           ; j * 4
    R4_V_MOV_B32_E32     10, 15
    R4_GLOBAL_STORE_B32  10, 3, 4, 0                ; topk_ids[tok, j] = global e
    R4_GLOBAL_STORE_B32  10, 4, 6, 0                ; topk_w[tok, j] = raw s[e]
    R4_S_ADD_CO_U32      15, 12, 15                 ; tok*40 + j*4
    R4_V_MOV_B32_E32     10, 15
    R4_DS_STORE_B32      10, 3, 0                   ; LDS[tok*40 + j*4] = global e
    R4_V_ADD_F32_E32     48, R_VSRC(48), 4          ; s_sum += win_s
    R4_S_MOV_B32         S_EXEC_LO, 13

    ; Mask winning expert s16 -> -inf in key[0..15]
    R4_V_MOV_B32_E32     5, R_VSRC(15)
%assign _k 0
%rep 16
    R4_V_CMP_EQ_U32_E32  16, 5
    R4_V_CNDMASK_B32_E32 (16 + _k), R_VSRC(16 + _k), 49
%if _k < 15
    R4_V_ADD_NC_U32_E32  5, R_IMM(32), 5
%endif
%assign _k (_k + 1)
%endrep

    R4_S_ADD_CO_U32      14, 14, R_IMM(1)
    R4_S_CMP_LT_U32      14, R_IMM(10)
    R4_S_CBRANCH_SCC1    .topk_lp

    ; Normalize topk_w[tok, 0..9] *= (s_sum > 0) ? (3.16f / s_sum) : 0.0f
    R4_V_READFIRSTLANE_B32 16, 48                   ; s16 = s_sum
    R4_S_WAIT_STORECNT   0
    R4_V_CMP_GT_U32_E32  R_IMM(10), 15              ; lanes 0..9
    R4_S_AND_SAVEEXEC_B32 13, S_VCC_LO
    R4_GLOBAL_LOAD_B32   11, 1, 6, 0                ; raw s[e_j]
    R4_V_MOV_B32_E32     10, 16                     ; s_sum
    R4_V_RCP_F32_E32     12, R_VSRC(10)
    R4_V_MUL_F32_LIT     12, 0x404A3D71, 12         ; 3.16f / s_sum
    R4_V_MOV_B32_E32     13, R_IMM(0)
    R4_V_CMP_LT_F32_E32  R_IMM(0), 10               ; s_sum > 0
    R4_V_CNDMASK_B32_E32 12, R_VSRC(13), 12
    R4_S_WAIT_LOADCNT    0
    R4_V_MUL_F32_E32     11, R_VSRC(11), 12
    R4_GLOBAL_STORE_B32  1, 11, 6, 0
    R4_S_MOV_B32         S_EXEC_LO, 13

.after_p1:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

; ============================================================================
; Phase 2: Wave 0 filters local experts (e % tp == rank -> le = e / tp) &
;   runs 32-wide vectorized VGPR dedup into 128-entry table (4 banks x 32)
; ============================================================================
    R4_S_CMP_EQ_U32      2, R_IMM(0)
    R4_S_CBRANCH_SCC0    .done

    ; Init 4 banks: ids=0xFFFFFFFF (v16..v19), mask=0 (v20..v23), slots=0 (v24..v27)
%assign _b 0
%rep 4
    R4_V_MOV_B32_E32     (16 + _b), R_NEG(1)
    R4_V_MOV_B32_E32     (20 + _b), R_IMM(0)
    R4_V_MOV_B32_E32     (24 + _b), R_IMM(0)
%assign _b (_b + 1)
%endrep

    R4_S_MOV_B32         13, R_IMM(0)               ; s13 = u_cnt = 0
    R4_S_MOV_B32         14, R_IMM(0)               ; s14 = tok = 0..n_tok-1

.dedup_tok_lp:
    R4_S_MUL_I32         15, 14, R_IMM(40)          ; tok * 40
    R4_V_MOV_B32_E32     12, 15
%assign _s 0
%rep 10
    R4_DS_LOAD_B32       (2 + _s), 12, (_s * 4)
%assign _s (_s + 1)
%endrep
    R4_S_LSHL_B32        22, R_IMM(1), 14           ; s22 = 1 << tok
    R4_S_LSHL_B32        23, 14, R_IMM(2)           ; s23 = tok * 4
    R4_S_WAIT_DSCNT      0

    ; Extract all 10 expert IDs -> s32..s41 & apply EP local filter (e % tp == rank -> le = e / tp)
%assign _s 0
%rep 10
    R4_V_READFIRSTLANE_B32 (32 + _s), (2 + _s)
    R4_S_CMP_EQ_U32      31, R_IMM(1)               ; tp == 1?
    R4_S_CBRANCH_SCC1    .loc_ok_%[_s]
    ; tp == 2: check (e & 1) == rank; le = e >> 1 else 0xFFFFFFFF
    R4_S_AND_B32         19, (32 + _s), R_IMM(1)
    R4_S_CMP_EQ_U32      19, 44
    R4_S_CBRANCH_SCC1    .loc_div2_%[_s]
    R4_S_MOV_B32         (32 + _s), R_NEG(1)        ; skip non-local
    R4_S_BRANCH          .loc_ok_%[_s]
.loc_div2_%[_s]:
    R4_S_LSHR_B32        (32 + _s), (32 + _s), R_IMM(1)
.loc_ok_%[_s]:
%assign _s (_s + 1)
%endrep

    DEDUP_ONE_SLOT_4B    0, 32
    DEDUP_ONE_SLOT_4B    1, 33
    DEDUP_ONE_SLOT_4B    2, 34
    DEDUP_ONE_SLOT_4B    3, 35
    DEDUP_ONE_SLOT_4B    4, 36
    DEDUP_ONE_SLOT_4B    5, 37
    DEDUP_ONE_SLOT_4B    6, 38
    DEDUP_ONE_SLOT_4B    7, 39
    DEDUP_ONE_SLOT_4B    8, 40
    DEDUP_ONE_SLOT_4B    9, 41

    R4_S_ADD_CO_U32      14, 14, R_IMM(1)
    R4_S_CMP_LT_U32      14, 30
    R4_S_CBRANCH_SCC1    .dedup_tok_lp

; ============================================================================
; Phase 3: Adaptive Deterministic Bitonic Sort (1-Bank / 2-Bank / 4-Bank)
;   Dispatches on u_cnt (s13): <=32 sorts 1 bank, <=64 sorts 2 banks, >64 sorts 4 banks.
;   Unused banks stay 0xFFFFFFFF sentinels at [u_cnt..127].
; ============================================================================
    R4_S_CMP_GE_U32      R_IMM(32), 13
    R4_S_CBRANCH_SCC1    .sort_1b
    R4_S_CMP_GE_U32      R_IMM(64), 13
    R4_S_CBRANCH_SCC1    .sort_2b

    ; --- 4-Bank (128-element) Bitonic Sort ---
    BITONIC_INTRA_NB     1,  0x99999999, 0x0, 4
    BITONIC_INTRA_NB     2,  0xC3C3C3C3, 0x0, 4
    BITONIC_INTRA_NB     1,  0xA5A5A5A5, 0x0, 4
    BITONIC_INTRA_NB     4,  0xF00FF00F, 0x0, 4
    BITONIC_INTRA_NB     2,  0xCC33CC33, 0x0, 4
    BITONIC_INTRA_NB     1,  0xAA55AA55, 0x0, 4
    BITONIC_INTRA_NB     8,  0xFF0000FF, 0x0, 4
    BITONIC_INTRA_NB     4,  0xF0F00F0F, 0x0, 4
    BITONIC_INTRA_NB     2,  0xCCCC3333, 0x0, 4
    BITONIC_INTRA_NB     1,  0xAAAA5555, 0x0, 4
    BITONIC_INTRA_NB     16, 0x0000FFFF, 0xA, 4
    BITONIC_INTRA_NB     8,  0x00FF00FF, 0xA, 4
    BITONIC_INTRA_NB     4,  0x0F0F0F0F, 0xA, 4
    BITONIC_INTRA_NB     2,  0x33333333, 0xA, 4
    BITONIC_INTRA_NB     1,  0x55555555, 0xA, 4
    BITONIC_CROSS_2B     0, 1, 0
    BITONIC_CROSS_2B     2, 3, 1
    BITONIC_INTRA_NB     16, 0x0000FFFF, 0xC, 4
    BITONIC_INTRA_NB     8,  0x00FF00FF, 0xC, 4
    BITONIC_INTRA_NB     4,  0x0F0F0F0F, 0xC, 4
    BITONIC_INTRA_NB     2,  0x33333333, 0xC, 4
    BITONIC_INTRA_NB     1,  0x55555555, 0xC, 4
    BITONIC_CROSS_2B     0, 2, 0
    BITONIC_CROSS_2B     1, 3, 0
    BITONIC_CROSS_2B     0, 1, 0
    BITONIC_CROSS_2B     2, 3, 0
    BITONIC_INTRA_NB     16, 0x0000FFFF, 0x0, 4
    BITONIC_INTRA_NB     8,  0x00FF00FF, 0x0, 4
    BITONIC_INTRA_NB     4,  0x0F0F0F0F, 0x0, 4
    BITONIC_INTRA_NB     2,  0x33333333, 0x0, 4
    BITONIC_INTRA_NB     1,  0x55555555, 0x0, 4
    R4_S_BRANCH          .sort_done

.sort_2b:
    ; --- 2-Bank (64-element) Bitonic Sort (b2, b3 already all 0xFFFFFFFF) ---
    BITONIC_INTRA_NB     1,  0x99999999, 0x0, 2
    BITONIC_INTRA_NB     2,  0xC3C3C3C3, 0x0, 2
    BITONIC_INTRA_NB     1,  0xA5A5A5A5, 0x0, 2
    BITONIC_INTRA_NB     4,  0xF00FF00F, 0x0, 2
    BITONIC_INTRA_NB     2,  0xCC33CC33, 0x0, 2
    BITONIC_INTRA_NB     1,  0xAA55AA55, 0x0, 2
    BITONIC_INTRA_NB     8,  0xFF0000FF, 0x0, 2
    BITONIC_INTRA_NB     4,  0xF0F00F0F, 0x0, 2
    BITONIC_INTRA_NB     2,  0xCCCC3333, 0x0, 2
    BITONIC_INTRA_NB     1,  0xAAAA5555, 0x0, 2
    BITONIC_INTRA_NB     16, 0x0000FFFF, 0x2, 2
    BITONIC_INTRA_NB     8,  0x00FF00FF, 0x2, 2
    BITONIC_INTRA_NB     4,  0x0F0F0F0F, 0x2, 2
    BITONIC_INTRA_NB     2,  0x33333333, 0x2, 2
    BITONIC_INTRA_NB     1,  0x55555555, 0x2, 2
    BITONIC_CROSS_2B     0, 1, 0
    BITONIC_INTRA_NB     16, 0x0000FFFF, 0x0, 2
    BITONIC_INTRA_NB     8,  0x00FF00FF, 0x0, 2
    BITONIC_INTRA_NB     4,  0x0F0F0F0F, 0x0, 2
    BITONIC_INTRA_NB     2,  0x33333333, 0x0, 2
    BITONIC_INTRA_NB     1,  0x55555555, 0x0, 2
    R4_S_BRANCH          .sort_done

.sort_1b:
    ; --- 1-Bank (32-element) Bitonic Sort (b1..b3 already all 0xFFFFFFFF) ---
    BITONIC_INTRA_NB     1,  0x99999999, 0x0, 1
    BITONIC_INTRA_NB     2,  0xC3C3C3C3, 0x0, 1
    BITONIC_INTRA_NB     1,  0xA5A5A5A5, 0x0, 1
    BITONIC_INTRA_NB     4,  0xF00FF00F, 0x0, 1
    BITONIC_INTRA_NB     2,  0xCC33CC33, 0x0, 1
    BITONIC_INTRA_NB     1,  0xAA55AA55, 0x0, 1
    BITONIC_INTRA_NB     8,  0xFF0000FF, 0x0, 1
    BITONIC_INTRA_NB     4,  0xF0F00F0F, 0x0, 1
    BITONIC_INTRA_NB     2,  0xCCCC3333, 0x0, 1
    BITONIC_INTRA_NB     1,  0xAAAA5555, 0x0, 1
    BITONIC_INTRA_NB     16, 0x0000FFFF, 0x0, 1
    BITONIC_INTRA_NB     8,  0x00FF00FF, 0x0, 1
    BITONIC_INTRA_NB     4,  0x0F0F0F0F, 0x0, 1
    BITONIC_INTRA_NB     2,  0x33333333, 0x0, 1
    BITONIC_INTRA_NB     1,  0x55555555, 0x0, 1

.sort_done:

    ; Store sorted 128-entry dedup tables (u_ids=s[24:25], u_mask=s[26:27], u_slots=s[28:29])
%assign _b 0
%rep 4
    R4_GLOBAL_STORE_B32  1, (16 + _b), 24, (_b * 128)
    R4_GLOBAL_STORE_B32  1, (20 + _b), 26, (_b * 128)
    R4_GLOBAL_STORE_B32  1, (24 + _b), 28, (_b * 128)
%assign _b (_b + 1)
%endrep

    ; Optional weight-streaming log mirror (+0x48: u64 ws_log_ptr, u32[128] coherent GTT)
    R4_S_LOAD_B64        40, 0, 72
    R4_S_WAIT_KMCNT      0
    R4_S_OR_B32          42, 40, 41
    R4_S_CMP_EQ_U32      42, R_IMM(0)
    R4_S_CBRANCH_SCC1    .done
%assign _b 0
%rep 4
    R4_GLOBAL_STORE_B32  1, (16 + _b), 40, (_b * 128)
%assign _b (_b + 1)
%endrep
    R4_S_WAIT_STORECNT   0
    ; Lane 0 publishes completion tag (0x7FFF0000 | u_cnt) at ws_log_ptr[127]
    R4_S_MOV_B32_LIT     42, 0x7FFF0000
    R4_S_OR_B32          42, 42, 13
    R4_V_MOV_B32_E32     8, 42
    R4_S_MOV_B32         S_EXEC_LO, R_IMM(1)
    R4_GLOBAL_STORE_B32  1, 8, 40, 508

.done:
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
