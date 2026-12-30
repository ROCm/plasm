; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/qwen4-stq/kernels/k_q4stq_pf_moe_prep.asm
; Builds deduplicated, <=64-token-chunked expert work lists and pointer tables
; for k_stq_pair1_wmma_moe_{gu,dn} across B <= 512 tokens, E = 256, topk = 8.
;
; Single 256-thread workgroup (tid = expert e in 0..255), zero atomics:
;   1. Count appearances of expert e in topk_ids[0..n_pairs-1] -> LDS cnt[e]
;   2. Exclusive prefix sums of cnt[0..255] -> off[e] and
;      n_chunks[e] = (cnt[e] + 63) >> 6 -> chunk_off[e]
;   3. Scatter (tok = i >> 3, slot = i & 7) into tok_list/slot_list
;   4. Zero uniq_cnt/gate_ptrs/dn_ptrs[0..u_max-1], then write each chunk
;      descriptor (at most 64 tokens per chunk) from Q4ExpDesc[e].
;
; Kernarg (160B):
;   +0x00: u64 topk_ids       (u32[B * 8])
;   +0x08: u64 exp_table      (Q4ExpDesc[256], 96 B/entry)
;   +0x10: u64 tok_list       (u32[B * 8])
;   +0x18: u64 slot_list      (u32[B * 8])
;   +0x20: u64 uniq_cnt       (u32[u_max])
;   +0x28: u64 uniq_off       (u32[u_max])
;   +0x30: u64 gate_ptrs      (u64[u_max])
;   +0x38: u64 up_ptrs        (u64[u_max])
;   +0x40: u64 dn_ptrs        (u64[u_max])
;   +0x48: u64 gate_suh_ptrs  (u64[u_max])
;   +0x50: u64 gate_svh_ptrs  (u64[u_max])
;   +0x58: u64 up_suh_ptrs    (u64[u_max])
;   +0x60: u64 up_svh_ptrs    (u64[u_max])
;   +0x68: u64 dn_suh_ptrs    (u64[u_max])
;   +0x70: u64 dn_svh_ptrs    (u64[u_max])
;   +0x78: u64 gate_n         (u32[u_max])
;   +0x80: u64 up_n           (u32[u_max])
;   +0x88: u64 dn_n           (u32[u_max])
;   +0x90: u32 n_pairs        (B * 8)
;   +0x94: u32 u_max          (e.g. 320)
;   +0x98: u64 reserved
;
; Launch: block_x = 256, grid_x = 256, lds_bytes = 4096, VGPRs = 32
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "stq_isa.inc"

RDNA4_KERNEL_DESC 256, 160, 4096, 32, 0, 0x80
times (256 - 64) db 0

; Inclusive Hillis-Steele scan in LDS at byte base %1 (256 u32s, 1024B).
; Input: v_val in %2, v1 = tid*4, s42 = 256. Output: exclusive scan in %2. Uses v24..v26, s40..s41.
%macro LDS_EXSCAN_256 2
    R4_DS_STORE_B32      1, %2, %1
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
    R4_S_MOV_B32         40, R_IMM(1)
%%lp:
    R4_V_CMP_LE_U32_E32  40, 0                      ; tid >= step
    R4_S_AND_SAVEEXEC_B32 41, S_VCC_LO
    R4_V_MOV_B32_E32     24, 40
    R4_V_SUB_NC_U32_E32  24, R_VSRC(0), 24          ; tid - step
    R4_V_LSHLREV_B32_E32 24, R_IMM(2), 24
    R4_DS_LOAD_B32       25, 24, %1
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_NC_U32_E32  %2, R_VSRC(%2), 25
    R4_S_MOV_B32         S_EXEC_LO, 41
    R4_S_BARRIER
    R4_DS_STORE_B32      1, %2, %1
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
    R4_S_LSHL_B32        40, 40, R_IMM(1)
    R4_S_CMP_LT_U32      40, 42                     ; step < 256
    R4_S_CBRANCH_SCC1    %%lp
    ; Shift right by 1 for exclusive scan (lane 0 gets 0)
    R4_V_MOV_B32_E32     %2, R_IMM(0)
    R4_V_CMP_LT_U32_E32  R_IMM(0), 0                ; tid > 0
    R4_S_AND_SAVEEXEC_B32 41, S_VCC_LO
    R4_V_MOV_B32_E32     24, R_IMM(1)
    R4_V_SUB_NC_U32_E32  24, R_VSRC(0), 24          ; tid - 1
    R4_V_LSHLREV_B32_E32 24, R_IMM(2), 24
    R4_DS_LOAD_B32       %2, 24, %1
    R4_S_WAIT_DSCNT      0
    R4_S_MOV_B32         S_EXEC_LO, 41
    R4_S_BARRIER
%endmacro

    ; Load kernargs: keep s[0:1] intact so we can reload ptrs in Phase 4
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=topk_ids, s[6:7]=exp_tbl, s[8:9]=tok_list, s[10:11]=slot_list
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=uniq_cnt, s[14:15]=uniq_off, s[16:17]=g_ptrs, s[18:19]=u_ptrs
    R4_S_LOAD_B64        20, 0, 64                  ; s[20:21]=d_ptrs
    R4_S_LOAD_B64        22, 0, 144                 ; s22=n_pairs, s23=u_max
    R4_S_WAIT_KMCNT      0

    ; v0 = tid = expert e (0..255), v1 = tid * 4, s42 = 256
    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 0
    R4_S_MOV_B32_LIT     42, 256

    ; --- Phase 1: Zero uniq_cnt / gate_ptrs / dn_ptrs[0..u_max-1] ---
    R4_V_MOV_B32_E32     24, R_IMM(0)
    R4_V_MOV_B32_E32     25, R_IMM(0)
    R4_S_MOV_B32         30, R_IMM(0)               ; base = 0
.zero_lp:
    R4_V_ADD_NC_U32_E32  2, 30, 0                   ; u = base + tid
    R4_V_CMP_GT_U32_E32  23, 2                      ; u < u_max
    R4_S_AND_SAVEEXEC_B32 31, S_VCC_LO
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 2             ; u * 4
    R4_V_LSHLREV_B32_E32 4, R_IMM(3), 2             ; u * 8
    R4_GLOBAL_STORE_B32  3, 24, 12, 0               ; uniq_cnt[u] = 0
    R4_GLOBAL_STORE_B64  4, 24, 16, 0               ; gate_ptrs[u] = 0
    R4_GLOBAL_STORE_B64  4, 24, 20, 0               ; dn_ptrs[u] = 0
    R4_S_MOV_B32         S_EXEC_LO, 31
    R4_S_ADD_CO_U32      30, 30, 42
    R4_S_CMP_LT_U32      30, 23
    R4_S_CBRANCH_SCC1    .zero_lp
    R4_S_WAIT_STORECNT   0
    R4_S_BARRIER

    ; --- Phase 2: Count hits per expert e = tid (8-wide batched s_load_b256) ---
    R4_V_MOV_B32_E32     2, R_IMM(0)                ; v2 = cnt[e]
    R4_S_MOV_B32         30, R_IMM(0)               ; i = 0
    R4_S_MOV_B32         34, 4                      ; running ptr lo
    R4_S_MOV_B32         35, 5                      ; running ptr hi
    R4_S_AND_B32         39, 22, R_NEG(8)           ; s39 = n_pairs & ~7 (8-aligned limit)
    R4_S_CMP_LT_U32      30, 39
    R4_S_CBRANCH_SCC0    .cnt_tail
    R4_S_LOAD_B256       48, 34, 0                  ; prefetch first 8 topk_ids
    R4_S_ADD_CO_U32      34, 34, R_IMM(32)
    R4_S_ADD_CO_CI_U32   35, 35, R_IMM(0)
.cnt_lp8:
    R4_S_ADD_CO_U32      37, 30, R_IMM(8)           ; next i
    R4_S_CMP_LT_U32      37, 39
    R4_S_CBRANCH_SCC0    .cnt_last8
    ; Overlap next 8-dword load into s[56:63] while checking s[48:55]
    R4_S_LOAD_B256       56, 34, 0
    R4_S_ADD_CO_U32      34, 34, R_IMM(32)
    R4_S_ADD_CO_CI_U32   35, 35, R_IMM(0)
    R4_S_WAIT_KMCNT      1
%assign _k 0
%rep 8
    R4_V_CMP_EQ_U32_E32  (48 + _k), 0
    R4_V_ADD_NC_U32_E32  3, R_IMM(1), 2
    R4_V_CNDMASK_B32_E32 2, R_VSRC(2), 3
%assign _k (_k + 1)
%endrep
    R4_S_ADD_CO_U32      30, 30, R_IMM(8)
    ; Check if another chunk after s[56:63]
    R4_S_ADD_CO_U32      37, 30, R_IMM(8)
    R4_S_CMP_LT_U32      37, 39
    R4_S_CBRANCH_SCC0    .cnt_last8_hi
    R4_S_LOAD_B256       48, 34, 0
    R4_S_ADD_CO_U32      34, 34, R_IMM(32)
    R4_S_ADD_CO_CI_U32   35, 35, R_IMM(0)
    R4_S_WAIT_KMCNT      1
%assign _k 0
%rep 8
    R4_V_CMP_EQ_U32_E32  (56 + _k), 0
    R4_V_ADD_NC_U32_E32  3, R_IMM(1), 2
    R4_V_CNDMASK_B32_E32 2, R_VSRC(2), 3
%assign _k (_k + 1)
%endrep
    R4_S_ADD_CO_U32      30, 30, R_IMM(8)
    R4_S_BRANCH          .cnt_lp8

.cnt_last8:
    R4_S_WAIT_KMCNT      0
%assign _k 0
%rep 8
    R4_V_CMP_EQ_U32_E32  (48 + _k), 0
    R4_V_ADD_NC_U32_E32  3, R_IMM(1), 2
    R4_V_CNDMASK_B32_E32 2, R_VSRC(2), 3
%assign _k (_k + 1)
%endrep
    R4_S_ADD_CO_U32      30, 30, R_IMM(8)
    R4_S_BRANCH          .cnt_tail

.cnt_last8_hi:
    R4_S_WAIT_KMCNT      0
%assign _k 0
%rep 8
    R4_V_CMP_EQ_U32_E32  (56 + _k), 0
    R4_V_ADD_NC_U32_E32  3, R_IMM(1), 2
    R4_V_CNDMASK_B32_E32 2, R_VSRC(2), 3
%assign _k (_k + 1)
%endrep
    R4_S_ADD_CO_U32      30, 30, R_IMM(8)

.cnt_tail:
    R4_S_CMP_LT_U32      30, 22
    R4_S_CBRANCH_SCC0    .cnt_done
    R4_S_LOAD_B32        36, 34, 0
    R4_S_WAIT_KMCNT      0
    R4_V_CMP_EQ_U32_E32  36, 0
    R4_V_ADD_NC_U32_E32  3, R_IMM(1), 2
    R4_V_CNDMASK_B32_E32 2, R_VSRC(2), 3
    R4_S_ADD_CO_U32      34, 34, R_IMM(4)
    R4_S_ADD_CO_CI_U32   35, 35, R_IMM(0)
    R4_S_ADD_CO_U32      30, 30, R_IMM(1)
    R4_S_BRANCH          .cnt_tail
.cnt_done:

    ; --- Phase 3: Exclusive prefix sums of cnt and n_chunks = (cnt + 63) >> 6 ---
    R4_V_MOV_B32_E32     3, R_VSRC(2)               ; v3 = off[e] (init to cnt)
    LDS_EXSCAN_256       0x000, 3                   ; v3 = off[e]

    R4_V_ADD_NC_U32_E32  4, R_IMM(63), 2
    R4_V_LSHRREV_B32_E32 4, R_IMM(6), 4             ; v4 = n_chunks[e]
    R4_V_MOV_B32_E32     5, R_VSRC(4)               ; v5 = chunk_off[e]
    LDS_EXSCAN_256       0x400, 5                   ; v5 = chunk_off[e]

    ; --- Phase 4: Scatter tok_list and slot_list (8-wide batched s_load_b256 per token) ---
    R4_V_MOV_B32_E32     6, R_VSRC(3)               ; v6 = write cursor
    R4_S_MOV_B32         30, R_IMM(0)               ; i = 0 (always tok * 8)
    R4_S_MOV_B32         34, 4
    R4_S_MOV_B32         35, 5
    R4_S_AND_B32         39, 22, R_NEG(8)
    R4_S_CMP_LT_U32      30, 39
    R4_S_CBRANCH_SCC0    .scat_tail
    R4_S_LOAD_B256       48, 34, 0                  ; prefetch first token's 8 topk_ids
    R4_S_ADD_CO_U32      34, 34, R_IMM(32)
    R4_S_ADD_CO_CI_U32   35, 35, R_IMM(0)

%macro SCAT_8_TOK 2                 ; reg_base (48 or 56), unique_tag
    R4_S_LSHR_B32        37, 30, R_IMM(3)           ; tok = i >> 3 (shared by all 8 slots)
    R4_V_MOV_B32_E32     24, 37
%assign _s 0
%rep 8
    R4_V_CMP_EQ_U32_E32  (%1 + _s), 0
    R4_S_AND_SAVEEXEC_B32 31, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .sc_nx_%2_%[_s]
    R4_V_LSHLREV_B32_E32 7, R_IMM(2), 6
    R4_V_MOV_B32_E32     25, R_IMM(_s)
    R4_GLOBAL_STORE_B32  7, 24, 8,  0
    R4_GLOBAL_STORE_B32  7, 25, 10, 0
    R4_V_ADD_NC_U32_E32  6, R_IMM(1), 6
.sc_nx_%2_%[_s]:
    R4_S_MOV_B32         S_EXEC_LO, 31
%assign _s (_s + 1)
%endrep
%endmacro

.scat_lp8:
    R4_S_ADD_CO_U32      37, 30, R_IMM(8)
    R4_S_CMP_LT_U32      37, 39
    R4_S_CBRANCH_SCC0    .scat_last8
    R4_S_LOAD_B256       56, 34, 0
    R4_S_ADD_CO_U32      34, 34, R_IMM(32)
    R4_S_ADD_CO_CI_U32   35, 35, R_IMM(0)
    R4_S_WAIT_KMCNT      1
    SCAT_8_TOK           48, lo
    R4_S_ADD_CO_U32      30, 30, R_IMM(8)

    R4_S_ADD_CO_U32      37, 30, R_IMM(8)
    R4_S_CMP_LT_U32      37, 39
    R4_S_CBRANCH_SCC0    .scat_last8_hi
    R4_S_LOAD_B256       48, 34, 0
    R4_S_ADD_CO_U32      34, 34, R_IMM(32)
    R4_S_ADD_CO_CI_U32   35, 35, R_IMM(0)
    R4_S_WAIT_KMCNT      1
    SCAT_8_TOK           56, hi
    R4_S_ADD_CO_U32      30, 30, R_IMM(8)
    R4_S_BRANCH          .scat_lp8

.scat_last8:
    R4_S_WAIT_KMCNT      0
    SCAT_8_TOK           48, llo
    R4_S_ADD_CO_U32      30, 30, R_IMM(8)
    R4_S_BRANCH          .scat_tail

.scat_last8_hi:
    R4_S_WAIT_KMCNT      0
    SCAT_8_TOK           56, lhi
    R4_S_ADD_CO_U32      30, 30, R_IMM(8)

.scat_tail:
    R4_S_CMP_LT_U32      30, 22
    R4_S_CBRANCH_SCC0    .scat_done
    R4_S_LOAD_B32        36, 34, 0
    R4_S_WAIT_KMCNT      0
    R4_V_CMP_EQ_U32_E32  36, 0
    R4_S_AND_SAVEEXEC_B32 31, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .scat_next
    R4_V_LSHLREV_B32_E32 7, R_IMM(2), 6
    R4_S_LSHR_B32        37, 30, R_IMM(3)
    R4_S_AND_B32         38, 30, R_IMM(7)
    R4_V_MOV_B32_E32     24, 37
    R4_V_MOV_B32_E32     25, 38
    R4_GLOBAL_STORE_B32  7, 24, 8,  0
    R4_GLOBAL_STORE_B32  7, 25, 10, 0
    R4_V_ADD_NC_U32_E32  6, R_IMM(1), 6
.scat_next:
    R4_S_MOV_B32         S_EXEC_LO, 31
    R4_S_ADD_CO_U32      34, 34, R_IMM(4)
    R4_S_ADD_CO_CI_U32   35, 35, R_IMM(0)
    R4_S_ADD_CO_U32      30, 30, R_IMM(1)
    R4_S_BRANCH          .scat_tail
.scat_done:

    ; --- Phase 5: Emit per-chunk work descriptors from Q4ExpDesc[e] ---
    ; Load remaining output pointer arrays into s[24..47]
    R4_S_LOAD_B256       24, 0, 72                  ; s[24:25]=g_suh, s[26:27]=g_svh, s[28:29]=u_suh, s[30:31]=u_svh
    R4_S_LOAD_B256       32, 0, 104                 ; s[32:33]=d_suh, s[34:35]=d_svh, s[36:37]=g_n, s[38:39]=u_n
    R4_S_LOAD_B64        40, 0, 136                 ; s[40:41]=d_n
    R4_S_WAIT_KMCNT      0

    ; Only experts with cnt[e] > 0 emit chunks
    R4_V_CMP_LT_U32_E32  R_IMM(0), 2                ; cnt[e] > 0
    R4_S_AND_SAVEEXEC_B32 44, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done

    ; Load Q4ExpDesc[e] (e * 96 in v7)
    R4_V_LSHL_ADD_U32    7, R_VSRC(0), R_IMM(1), R_VSRC(0)
    R4_V_LSHLREV_B32_E32 7, R_IMM(5), 7

    R4_GLOBAL_LOAD_B128  8,  7, 6, 0                ; v[8:9]=g_tr, v[10:11]=u_tr
    R4_GLOBAL_LOAD_B128  12, 7, 6, 16               ; v[12:13]=d_tr, v[14:15]=g_suh
    R4_GLOBAL_LOAD_B128  16, 7, 6, 32               ; v[16:17]=g_svh, v[18:19]=u_suh
    R4_GLOBAL_LOAD_B128  20, 7, 6, 48               ; v[20:21]=u_svh, v[22:23]=d_suh
    R4_GLOBAL_LOAD_B128  24, 7, 6, 64               ; v[24:25]=d_svh, v26=g_n, v27=u_n
    R4_GLOBAL_LOAD_B32   28, 7, 6, 80               ; v28=d_n
    R4_S_WAIT_LOADCNT    0

    ; Loop while remaining v2 > 0 (each chunk takes min(64, v2))
.emit_lp:
    R4_V_CMP_LT_U32_E32  R_IMM(0), 2                ; remaining > 0
    R4_S_AND_B32         S_EXEC_LO, S_EXEC_LO, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done

    ; Bounds check u < u_max
    R4_V_CMP_GT_U32_E32  23, 5
    R4_S_AND_B32         S_EXEC_LO, S_EXEC_LO, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done

    ; v29 = take = min(64, v2)
    R4_V_MIN_U32_E32     29, R_IMM(64), 2
    R4_V_LSHLREV_B32_E32 30, R_IMM(2), 5            ; u * 4
    R4_V_LSHLREV_B32_E32 31, R_IMM(3), 5            ; u * 8

    R4_GLOBAL_STORE_B32  30, 29, 12, 0              ; uniq_cnt[u]
    R4_GLOBAL_STORE_B32  30, 3,  14, 0              ; uniq_off[u]
    R4_GLOBAL_STORE_B64  31, 8,  16, 0              ; gate_ptrs[u]
    R4_GLOBAL_STORE_B64  31, 10, 18, 0              ; up_ptrs[u]
    R4_GLOBAL_STORE_B64  31, 12, 20, 0              ; dn_ptrs[u]
    R4_GLOBAL_STORE_B64  31, 14, 24, 0              ; gate_suh_ptrs[u]
    R4_GLOBAL_STORE_B64  31, 16, 26, 0              ; gate_svh_ptrs[u]
    R4_GLOBAL_STORE_B64  31, 18, 28, 0              ; up_suh_ptrs[u]
    R4_GLOBAL_STORE_B64  31, 20, 30, 0              ; up_svh_ptrs[u]
    R4_GLOBAL_STORE_B64  31, 22, 32, 0              ; dn_suh_ptrs[u]
    R4_GLOBAL_STORE_B64  31, 24, 34, 0              ; dn_svh_ptrs[u]
    R4_GLOBAL_STORE_B32  30, 26, 36, 0              ; gate_n[u]
    R4_GLOBAL_STORE_B32  30, 27, 38, 0              ; up_n[u]
    R4_GLOBAL_STORE_B32  30, 28, 40, 0              ; dn_n[u]

    R4_V_SUB_NC_U32_E32  2, R_VSRC(2), 29           ; remaining -= take
    R4_V_ADD_NC_U32_E32  3, R_VSRC(3), 29           ; off += take
    R4_V_ADD_NC_U32_E32  5, R_IMM(1), 5             ; u += 1
    R4_S_BRANCH          .emit_lp

.done:
    R4_S_ENDPGM
