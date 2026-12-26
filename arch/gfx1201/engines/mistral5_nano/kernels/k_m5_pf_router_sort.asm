; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_pf_router_sort.asm - RDNA4 (gfx1201) Prefill
;   MoE Router (Top-10 of 512, router_bias_space="score", exact smaller-e
;   tie-breaking, routed_scale=3.16) + EP1/EP2 Local CSR Bucketing +
;   BM=32 Active Expert Tile Builder + Optional Zeroing of moe_out[M, 768]
;
; Single self-contained kernel launch (1 WG of 256 threads = 8 Wave32s) for
; ANY chunk size M (1..4096):
;   - Phase 0: Zero LDS exp_counts[512] + optional global moe_out_zero[M, 768]
;   - Phase 1: Load router_biases[512] ONCE into VGPRs; stride 8 tokens/iter
;              over M tokens -> exact top-10 + weights -> topk_ids/topk_w +
;              LDS atomic histogram exp_counts[le] for local experts (e%tp==rank)
;   - Phase 2: Exclusive prefix sum of exp_counts[0..n_loc-1] -> exp_offsets &
;              BM=32 tile descriptors (tile_exp, tile_off, tile_cnt, meta[0..1])
;   - Phase 3: Parallel scatter of (tok, w) into CSR arrays sorted_tok, sorted_w
;
; Kernarg (112B):
;   +0x00: u64 topk_ids       (u32[M, 10], global expert IDs 0..511)
;   +0x08: u64 topk_w         (f32[M, 10])
;   +0x10: u64 logits         (f32[M, 512])
;   +0x18: u64 router_biases  (f32[512] or 0)
;   +0x20: u64 sorted_tok     (u32[M * 10])
;   +0x28: u64 sorted_w       (f32[M * 10])
;   +0x30: u64 tile_exp       (u32[max_tiles])
;   +0x38: u64 tile_off       (u32[max_tiles])
;   +0x40: u64 tile_cnt       (u32[max_tiles])
;   +0x48: u64 meta           (u32[4]: [0]=n_tiles, [1]=total_local_pairs)
;   +0x50: u64 moe_out        (mode 0/1: f32[M, 768] to zero or 0; mode 3: f32[M, 768] output)
;   +0x58: u32 M              (tokens >= 1)
;   +0x5C: u32 tp_rank        (bits[1:0]=tp in {1,2}, bits[17:16]=rank, bits[25:24]=mode:
;                              0=all-in-one 1 WG; 1=parallel multi-WG Top-10 (grid=((M+7)/8)*256);
;                              2=1-WG histogram+scan+tiles+deterministic scatter;
;                              3=deterministic slot 0..9 reduce moe_partial[M,10,768]->moe_out[M,768],
;                                grid=M*256, lds=0)
;   +0x60: u64 sorted_slot_or_partial (mode 0/2: u32[M*10] sorted_slot or 0; mode 3: f32[M,10,768] partial)
;   +0x68: u64 reserved
;
; Launch: block_x = 256, grid_x = 256 (or ((M+7)/8)*256 mode 1, M*256 mode 3), lds_bytes = 6656 (0 mode 3)
;   LDS+0x0000..0x07FF: exp_counts[512]   (2048B)
;   LDS+0x0800..0x0FFF: exp_cursors[512]  (2048B)
;   LDS+0x1000..0x17FF: tile_offsets[512] (2048B)
;   LDS+0x1800..0x19FF: wave raw top10 s  (512B, 64B/wave)
; VGPRs: 64 (v0..v63)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"
%include "pf_isa.inc"

RDNA4_KERNEL_DESC 256, 112, 6656, 64, 0, 0x80
times (256 - 64) db 0

; ============================================================================
; Prologue & Phase 0 (Zero LDS counts + optional moe_out_zero[M, 768])
; ============================================================================
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=topk_ids, s[6:7]=topk_w, s[8:9]=logits, s[10:11]=biases
    R4_S_LOAD_B128       32, 0, 80                  ; s[32:33]=moe_out_zero, s34=M, s35=tp_rank
    R4_S_WAIT_KMCNT      0

    R4_S_AND_B32         36, 35, R_IMM(3)           ; s36 = tp (1 or 2)
    R4_S_LSHR_B32        37, 35, R_IMM(16)
    R4_S_AND_B32         37, 37, R_IMM(3)           ; s37 = rank (0 or 1)
    R4_S_LSHR_B32        39, 35, R_IMM(24)
    R4_S_AND_B32         39, 39, R_IMM(3)           ; s39 = mode (0=all, 1=par-top10, 2=sort)
    R4_S_MOV_B32_LIT     38, 512
    R4_S_CMP_EQ_U32      36, R_IMM(1)
    R4_S_CBRANCH_SCC1    .nloc_ok
    R4_S_MOV_B32_LIT     38, 256
.nloc_ok:                                           ; s38 = n_loc (256 or 512)

    ; Wave & lane coords
    R4_V_LSHRREV_B32_E32 10, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 2, 10                    ; s2 = wave (0..7)
    R4_V_AND_B32_E32     15, R_IMM(31), 0           ; v15 = lane (0..31)
    R4_V_LSHLREV_B32_E32 1,  R_IMM(2), 15           ; v1  = lane * 4

    ; Mode 3: deterministic slot 0..9 partial reduction -> moe_out[M, 768]
    R4_S_CMP_EQ_U32      39, R_IMM(3)
    R4_S_CBRANCH_SCC1    .mode3_reduce

    ; Mode 2: skip Top-10, build LDS histogram from topk_ids -> Phase 2/2B/3
    R4_S_CMP_EQ_U32      39, R_IMM(2)
    R4_S_CBRANCH_SCC1    .mode2_hist

    ; Mode 1: parallel multi-WG Top-10 (1 token/wave) + parallel moe_out_zero
    R4_S_CMP_EQ_U32      39, R_IMM(1)
    R4_S_CBRANCH_SCC0    .mode0_init
    R4_S_MOV_B32         3, S_TTMP9
    R4_S_LSHL_B32        3, 3, R_IMM(3)
    R4_S_ADD_CO_U32      3, 3, 2                    ; s3 = tok = wg*8 + wave
    R4_S_CMP_LT_U32      3, 34                      ; tok < M?
    R4_S_CBRANCH_SCC0    .done_exit
    ; Parallel per-token zero of moe_out_zero[tok, 768] (3072B = 6 x 512B per wave)
    R4_S_OR_B32          12, 32, 33
    R4_S_CMP_EQ_U32      12, R_IMM(0)
    R4_S_CBRANCH_SCC1    .load_biases
    R4_S_MOV_B32_LIT     12, 3072
    R4_S_MUL_I32         12, 3, 12
    PF_S_ADD64_U32       32, 12
    R4_V_MOV_B32_E32     16, R_IMM(0)
    R4_V_MOV_B32_E32     17, R_IMM(0)
    R4_V_MOV_B32_E32     18, R_IMM(0)
    R4_V_MOV_B32_E32     19, R_IMM(0)
    R4_V_LSHLREV_B32_E32 20, R_IMM(4), 15           ; lane * 16
%assign _z 0
%rep 6
    R4_GLOBAL_STORE_B128 20, 16, 32, (_z * 512)
%assign _z (_z + 1)
%endrep
    R4_S_BRANCH          .load_biases

.mode0_init:
    ; Zero LDS exp_counts[0..511] (2 dwords per thread)
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 0            ; tid * 4
    R4_V_MOV_B32_E32     11, R_IMM(0)
    R4_DS_STORE_B32      10, 11, 0x0000
    R4_DS_STORE_B32      10, 11, 0x0400

    ; Optional zero of moe_out_zero[M, 768] (3072B/tok = 192 x B128 per tok; 256 threads = 4096B/iter)
    R4_S_OR_B32          12, 32, 33
    R4_S_CMP_EQ_U32      12, R_IMM(0)
    R4_S_CBRANCH_SCC1    .after_zero
    R4_S_MOV_B32_LIT     12, 3072
    R4_S_MUL_I32         12, 34, 12                 ; total_bytes = M * 3072
    R4_V_MOV_B32_E32     16, R_IMM(0)
    R4_V_MOV_B32_E32     17, R_IMM(0)
    R4_V_MOV_B32_E32     18, R_IMM(0)
    R4_V_MOV_B32_E32     19, R_IMM(0)
    R4_V_LSHLREV_B32_E32 20, R_IMM(4), 0            ; v20 = tid * 16
    R4_S_MOV_B32_LIT     13, 4096
.zero_lp:
    R4_V_CMP_GT_U32_E32  12, 20                     ; total_bytes > off
    R4_S_AND_SAVEEXEC_B32 14, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .zero_done
    R4_GLOBAL_STORE_B128 20, 16, 32, 0
    R4_S_MOV_B32         S_EXEC_LO, 14
    R4_V_ADD_NC_U32_E32  20, 13, 20
    R4_S_BRANCH          .zero_lp
.zero_done:
    R4_S_MOV_B32         S_EXEC_LO, 14
.after_zero:
    R4_S_MOV_B32         3,  2                      ; s3 = tok = wave (mode 0)

.load_biases:
    ; Load router_biases[0..511] ONCE into v48..v63
    R4_S_OR_B32          12, 10, 11
    R4_S_CMP_EQ_U32      12, R_IMM(0)
    R4_S_CBRANCH_SCC1    .zero_bias
%assign _k 0
%rep 16
    R4_GLOBAL_LOAD_B32   (48 + _k), 1, 10, (_k * 128)
%assign _k (_k + 1)
%endrep
    R4_S_WAIT_LOADCNT    0
    R4_S_BRANCH          .bias_ready
.zero_bias:
%assign _k 0
%rep 16
    R4_V_MOV_B32_E32     (48 + _k), R_IMM(0)
%assign _k (_k + 1)
%endrep
.bias_ready:
    R4_S_CMP_EQ_U32      39, R_IMM(1)
    R4_S_CBRANCH_SCC1    .p1_start
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

; ============================================================================
; Phase 1: Stride Over M Tokens (Mode 0: 8/iter; Mode 1: 1 tok/wave) -> Top-10
; ============================================================================
.p1_start:
    R4_S_MOV_B32_LIT     19, 0xFF800000             ; -inf
    R4_V_MOV_B32_E32     14, 19                     ; v14 = -inf

.tok_lp:
    R4_S_CMP_LT_U32      3, 34                      ; tok < M?
    R4_S_CBRANCH_SCC0    .p1_done

    ; Compute per-token pointers:
    ;   s[20:21] = topk_ids + tok * 40
    ;   s[22:23] = topk_w   + tok * 40
    ;   s[24:25] = logits   + tok * 2048
    R4_S_MUL_I32         12, 3, R_IMM(40)
    R4_S_ADD_CO_U32      20, 4, 12
    R4_S_ADD_CO_CI_U32   21, 5, R_IMM(0)
    R4_S_ADD_CO_U32      22, 6, 12
    R4_S_ADD_CO_CI_U32   23, 7, R_IMM(0)
    R4_S_LSHL_B32        12, 3, R_IMM(11)
    R4_S_ADD_CO_U32      24, 8, 12
    R4_S_ADD_CO_CI_U32   25, 9, R_IMM(0)

    ; Load 512 logits (16 per lane) -> v32..v47
%assign _k 0
%rep 16
    R4_GLOBAL_LOAD_B32   (32 + _k), 1, 24, (_k * 128)
%assign _k (_k + 1)
%endrep
    R4_S_WAIT_LOADCNT    0

    ; s[k] = sigmoid(logits[k]) in v32..v47, key[k] = s[k] + bias[k] in v16..v31
%assign _k 0
%rep 16
    R4_V_MUL_F32_LIT     (32 + _k), 0xBFB8AA3B, (32 + _k)
    R4_V_EXP_F32_E32     (32 + _k), R_VSRC(32 + _k)
    R4_V_ADD_F32_E32     (32 + _k), R_F1, (32 + _k)
    R4_V_RCP_F32_E32     (32 + _k), R_VSRC(32 + _k)
    R4_V_ADD_F32_E32     (16 + _k), R_VSRC(32 + _k), (48 + _k)
%assign _k (_k + 1)
%endrep

    R4_V_MOV_B32_E32     13, R_IMM(0)               ; v13 = s_sum = 0.0f
    R4_S_MOV_B32         14, R_IMM(0)               ; s14 = j = 0..9

.topk_lp:
    ; Intra-lane ascending scan k = 0..15 (strict > preserves smaller e on tie)
    R4_V_MOV_B32_E32     2, R_VSRC(16)
    R4_V_MOV_B32_E32     3, R_VSRC(15)
    R4_V_MOV_B32_E32     4, R_VSRC(32)
    R4_V_MOV_B32_E32     5, R_VSRC(15)
%assign _k 1
%rep 15
    R4_V_ADD_NC_U32_E32  5, R_IMM(32), 5
    R4_V_CMP_GT_F32_E32  R_VSRC(16 + _k), 2
    R4_V_CNDMASK_B32_E32 2, R_VSRC(2), (16 + _k)
    R4_V_CNDMASK_B32_E32 3, R_VSRC(3), 5
    R4_V_CNDMASK_B32_E32 4, R_VSRC(4), (32 + _k)
%assign _k (_k + 1)
%endrep

    ; Cross-lane Wave32 reduction with exact smaller-e tie-break
%assign _st 16
%rep 5
    R4_V_XOR_B32_E32     6, R_IMM(_st), 15
    R4_V_LSHLREV_B32_E32 6, R_IMM(2), 6
    R4_DS_BPERMUTE_B32   7, 6, 2
    R4_DS_BPERMUTE_B32   8, 6, 3
    R4_DS_BPERMUTE_B32   9, 6, 4
    R4_S_WAIT_DSCNT      0
    R4_V_CMP_GT_F32_E32  R_VSRC(7), 2
    R4_S_MOV_B32         15, S_VCC_LO
    PF_V_CMP_EQ_F32_E32  R_VSRC(7), 2
    R4_S_MOV_B32         16, S_VCC_LO
    R4_V_CMP_LT_U32_E32  R_VSRC(8), 3
    R4_S_AND_B32         16, 16, S_VCC_LO
    R4_S_OR_B32          S_VCC_LO, 15, 16
    R4_V_CNDMASK_B32_E32 2, R_VSRC(2), 7
    R4_V_CNDMASK_B32_E32 3, R_VSRC(3), 8
    R4_V_CNDMASK_B32_E32 4, R_VSRC(4), 9
%assign _st (_st >> 1)
%endrep

    ; Broadcast winner e -> s16; lane 0 writes topk_ids, stashes raw s[e] in LDS, adds s_sum, & bumps LDS hist
    R4_V_READFIRSTLANE_B32 16, 3
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 15
    R4_S_AND_SAVEEXEC_B32 13, S_VCC_LO
    R4_S_LSHL_B32        15, 14, R_IMM(2)           ; j * 4
    R4_V_MOV_B32_E32     10, 15
    R4_GLOBAL_STORE_B32  10, 3, 20, 0               ; topk_ids[tok, j] = e
    R4_S_LSHL_B32        17, 2,  R_IMM(6)           ; wave * 64
    R4_S_ADD_CO_U32      17, 17, 15                 ; wave * 64 + j * 4
    R4_V_MOV_B32_E32     10, 17
    R4_DS_STORE_B32      10, 4, 0x1800              ; stash raw s[e] in LDS (0 global roundtrip)
    R4_V_ADD_F32_E32     13, R_VSRC(13), 4          ; s_sum += win_s

    ; Local EP check (mode 0 only — mode 1 skips LDS hist)
    R4_S_CMP_EQ_U32      39, R_IMM(1)
    R4_S_CBRANCH_SCC1    .skip_bump
    R4_S_CMP_EQ_U32      36, R_IMM(1)
    R4_S_CBRANCH_SCC1    .bump_cnt_tp1
    R4_S_AND_B32         17, 16, R_IMM(1)
    R4_S_CMP_EQ_U32      17, 37
    R4_S_CBRANCH_SCC0    .skip_bump
    R4_S_LSHR_B32        17, 16, R_IMM(1)
    R4_S_BRANCH          .do_bump
.bump_cnt_tp1:
    R4_S_MOV_B32         17, 16
.do_bump:
    R4_S_LSHL_B32        17, 17, R_IMM(2)
    R4_V_MOV_B32_E32     10, 17
    R4_V_MOV_B32_E32     11, R_IMM(1)
    PF_DS_ADD_U32        10, 11, 0x0000
.skip_bump:
    R4_S_MOV_B32         S_EXEC_LO, 13

    ; Mask winner s16 -> -inf in key[0..15]
    R4_V_MOV_B32_E32     5, R_VSRC(15)
%assign _k 0
%rep 16
    R4_V_CMP_EQ_U32_E32  16, 5
    R4_V_CNDMASK_B32_E32 (16 + _k), R_VSRC(16 + _k), 14
%if _k < 15
    R4_V_ADD_NC_U32_E32  5, R_IMM(32), 5
%endif
%assign _k (_k + 1)
%endrep

    R4_S_ADD_CO_U32      14, 14, R_IMM(1)
    R4_S_CMP_LT_U32      14, R_IMM(10)
    R4_S_CBRANCH_SCC1    .topk_lp

    ; Normalize stashed LDS s[0..9] *= (s_sum > 0) ? (3.16f / s_sum) : 0.0f -> store topk_w ONCE
    R4_V_READFIRSTLANE_B32 16, 13
    R4_S_WAIT_DSCNT      0
    R4_V_CMP_GT_U32_E32  R_IMM(10), 15
    R4_S_AND_SAVEEXEC_B32 13, S_VCC_LO
    R4_S_LSHL_B32        17, 2, R_IMM(6)            ; wave * 64
    R4_V_ADD_NC_U32_E32  10, 17, 1                  ; wave * 64 + lane * 4
    R4_DS_LOAD_B32       11, 10, 0x1800
    R4_V_MOV_B32_E32     10, 16
    R4_V_RCP_F32_E32     12, R_VSRC(10)
    R4_V_MUL_F32_LIT     12, 0x404A3D71, 12         ; 3.16f / s_sum
    R4_V_MOV_B32_E32     10, R_IMM(0)
    R4_V_MOV_B32_E32     2,  16
    R4_V_CMP_LT_F32_E32  R_IMM(0), 2
    R4_V_CNDMASK_B32_E32 12, R_VSRC(10), 12
    R4_S_WAIT_DSCNT      0
    R4_V_MUL_F32_E32     11, R_VSRC(11), 12
    R4_GLOBAL_STORE_B32  1, 11, 22, 0
    R4_S_MOV_B32         S_EXEC_LO, 13

    ; Mode 1 finishes after 1 token/wave
    R4_S_CMP_EQ_U32      39, R_IMM(1)
    R4_S_CBRANCH_SCC1    .done_exit

    R4_S_ADD_CO_U32      3, 3, R_IMM(8)
    R4_S_BRANCH          .tok_lp

; ============================================================================
; MODE 2: Fast Parallel LDS Histogram from topk_ids[M, 10] -> Phase 2/2B/3
; ============================================================================
.mode2_hist:
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 0
    R4_V_MOV_B32_E32     11, R_IMM(0)
    R4_DS_STORE_B32      10, 11, 0x0000
    R4_DS_STORE_B32      10, 11, 0x0400
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_S_MOV_B32         14, R_IMM(0)               ; base_t = 0, 256, ...
.m2h_outer:
    R4_V_ADD_NC_U32_E32  2, 14, 0
    R4_V_CMP_GT_U32_E32  34, 2
    R4_S_AND_SAVEEXEC_B32 13, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m2h_next
    R4_V_MUL_LO_U32      3, R_VSRC(2), R_IMM(40)
%assign _sl 0
%rep 10
    R4_GLOBAL_LOAD_B32   (16 + _sl), 3, 4, (_sl * 4)
%assign _sl (_sl + 1)
%endrep
    R4_S_WAIT_LOADCNT    0
    R4_V_MOV_B32_E32     7, R_IMM(1)
%assign _sl 0
%rep 10
    R4_S_CMP_EQ_U32      36, R_IMM(1)
    R4_S_CBRANCH_SCC1    .m2h_tp1_%[_sl]
    R4_V_AND_B32_E32     6, R_IMM(1), (16 + _sl)
    R4_V_CMP_EQ_U32_E32  37, 6
    R4_S_AND_SAVEEXEC_B32 16, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m2h_end_%[_sl]
    R4_V_LSHRREV_B32_E32 6, R_IMM(1), (16 + _sl)
    R4_V_LSHLREV_B32_E32 6, R_IMM(2), 6
    PF_DS_ADD_U32        6, 7, 0x0000
.m2h_end_%[_sl]:
    R4_S_MOV_B32         S_EXEC_LO, 16
    R4_S_BRANCH          .m2h_nxt_%[_sl]
.m2h_tp1_%[_sl]:
    R4_V_LSHLREV_B32_E32 6, R_IMM(2), (16 + _sl)
    PF_DS_ADD_U32        6, 7, 0x0000
.m2h_nxt_%[_sl]:
%assign _sl (_sl + 1)
%endrep
.m2h_next:
    R4_S_MOV_B32         S_EXEC_LO, 13
    R4_S_MOV_B32_LIT     16, 256
    R4_S_ADD_CO_U32      14, 14, 16
    R4_S_CMP_LT_U32      14, 34
    R4_S_CBRANCH_SCC1    .m2h_outer

.p1_done:
    R4_S_WAIT_STORECNT   0
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

; ============================================================================
; Phase 2: Thread 0 Scans exp_counts[0..n_loc-1] -> exp_cursors, tile_offsets, meta
; ============================================================================
    R4_S_LOAD_B256       20, 0, 32                  ; s[20:21]=sorted_tok, s[22:23]=sorted_w, s[24:25]=tile_exp, s[26:27]=tile_off
    R4_S_LOAD_B128       28, 0, 64                  ; s[28:29]=tile_cnt, s[30:31]=meta
    R4_S_WAIT_KMCNT      0

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 13, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .after_scan

    R4_S_MOV_B32         14, R_IMM(0)               ; s14 = le = 0..n_loc-1
    R4_S_MOV_B32         15, R_IMM(0)               ; s15 = off_sum
    R4_S_MOV_B32         16, R_IMM(0)               ; s16 = tile_sum
.scan_lp:
    R4_S_LSHL_B32        17, 14, R_IMM(2)
    R4_V_MOV_B32_E32     2,  17
    R4_DS_LOAD_B32       3,  2, 0x0000              ; c = exp_counts[le]
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 18, 3                    ; s18 = c
    R4_V_MOV_B32_E32     4,  15
    R4_V_MOV_B32_E32     5,  16
    R4_DS_STORE_B32      2,  4, 0x0800              ; exp_cursors[le] = off_sum
    R4_DS_STORE_B32      2,  5, 0x1000              ; tile_offsets[le] = tile_sum
    R4_S_ADD_CO_U32      15, 15, 18                 ; off_sum += c
    R4_S_ADD_CO_U32      18, 18, R_IMM(31)
    R4_S_LSHR_B32        18, 18, R_IMM(5)           ; nt = (c + 31) >> 5
    R4_S_ADD_CO_U32      16, 16, 18                 ; tile_sum += nt
    R4_S_ADD_CO_U32      14, 14, R_IMM(1)
    R4_S_CMP_LT_U32      14, 38
    R4_S_CBRANCH_SCC1    .scan_lp

    ; Store meta[0] = n_tiles (s16), meta[1] = total_local_pairs (s15)
    R4_V_MOV_B32_E32     2,  R_IMM(0)
    R4_V_MOV_B32_E32     3,  16
    R4_V_MOV_B32_E32     4,  15
    R4_GLOBAL_STORE_B32  2,  3, 30, 0
    R4_GLOBAL_STORE_B32  2,  4, 30, 4
.after_scan:
    R4_S_MOV_B32         S_EXEC_LO, 13
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

; ============================================================================
; Phase 2B: Parallel Emit BM=32 Tile Descriptors (tile_exp, tile_off, tile_cnt)
;   Optional +0x68 u64 ws_hist_ptr: stores per-expert token counts exp_counts[0..n_loc-1]
; ============================================================================
    R4_S_LOAD_B64        42, 0, 104                 ; s[42:43] = ws_hist_ptr (or 0)
    R4_S_WAIT_KMCNT      0
    R4_S_OR_B32          44, 42, 43                 ; s44 != 0 iff ws_hist_ptr non-null

    R4_S_MOV_B32         14, R_IMM(0)               ; base_le = 0 (and 256 if n_loc==512)
.emit_tiles_pass:
    R4_V_ADD_NC_U32_E32  2,  14, 0                  ; v2 = le = base_le + tid
    R4_V_CMP_GT_U32_E32  38, 2                      ; n_loc > le
    R4_S_AND_SAVEEXEC_B32 13, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .emit_tiles_next

    R4_V_LSHLREV_B32_E32 3,  R_IMM(2), 2
    R4_DS_LOAD_B32       4,  3, 0x0000              ; v4 = rem = exp_counts[le]
    R4_DS_LOAD_B32       5,  3, 0x0800              ; v5 = cur_off = exp_offsets[le]
    R4_DS_LOAD_B32       6,  3, 0x1000              ; v6 = cur_ti = tile_offsets[le]
    R4_S_WAIT_DSCNT      0

    R4_S_CMP_EQ_U32      44, R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_ws_hist
    R4_GLOBAL_STORE_B32  3,  4, 42, 0               ; ws_hist_ptr[le] = exp_counts[le]
.no_ws_hist:

    R4_S_MOV_B32         15, S_EXEC_LO              ; save pre-loop EXEC once
.emit_tile_lp:
    R4_V_CMP_LT_U32_E32  R_IMM(0), 4                ; 0 < rem
    R4_S_AND_B32         S_EXEC_LO, S_EXEC_LO, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .emit_tile_done
    R4_V_MIN_U32_E32     7,  R_IMM(32), 4           ; v7 = cnt = min(32, rem)
    R4_V_LSHLREV_B32_E32 8,  R_IMM(2), 6            ; ti * 4
    R4_GLOBAL_STORE_B32  8,  2, 24, 0               ; tile_exp[ti] = le
    R4_GLOBAL_STORE_B32  8,  5, 26, 0               ; tile_off[ti] = cur_off
    R4_GLOBAL_STORE_B32  8,  7, 28, 0               ; tile_cnt[ti] = cnt
    R4_V_ADD_NC_U32_E32  5,  R_IMM(32), 5           ; cur_off += 32
    R4_V_ADD_NC_U32_E32  6,  R_IMM(1),  6           ; cur_ti += 1
    R4_V_SUB_NC_U32_E32  4,  R_VSRC(4), 7           ; rem -= cnt
    R4_S_BRANCH          .emit_tile_lp
.emit_tile_done:
    R4_S_MOV_B32         S_EXEC_LO, 15
.emit_tiles_next:
    R4_S_MOV_B32         S_EXEC_LO, 13
    R4_S_MOV_B32_LIT     16, 256
    R4_S_ADD_CO_U32      14, 14, 16
    R4_S_CMP_LT_U32      14, 38
    R4_S_CBRANCH_SCC1    .emit_tiles_pass

    R4_S_BARRIER                                    ; wait for all waves to finish reading LDS+0x0800 before Phase 3 mutates cursors

; ============================================================================
; Phase 3: Deterministic Wave-Ordered Scatter -> sorted_tok, sorted_w, sorted_slot
; ============================================================================
    R4_S_LOAD_B64        40, 0, 96                  ; s[40:41] = sorted_slot (optional u32[M*10])
    R4_S_WAIT_KMCNT      0
    R4_S_OR_B32          42, 40, 41                 ; s42 != 0 iff sorted_slot non-null

    R4_S_MOV_B32         14, R_IMM(0)               ; base_t = 0, 256, ...
.scat_outer:
    R4_V_ADD_NC_U32_E32  2,  14, 0                  ; v2 = t = base_t + tid
    R4_V_CMP_GT_U32_E32  34, 2                      ; M > t
    R4_S_AND_SAVEEXEC_B32 13, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .scat_wave_init

    R4_V_MUL_LO_U32      3,  R_VSRC(2), R_IMM(40)   ; t * 40
    ; Burst-load ALL 10 (e, w) pairs in parallel across all 8 waves
%assign _sl 0
%rep 10
    R4_GLOBAL_LOAD_B32   (16 + _sl), 3, 4, (_sl * 4)
    R4_GLOBAL_LOAD_B32   (32 + _sl), 3, 6, (_sl * 4)
%assign _sl (_sl + 1)
%endrep
    R4_S_WAIT_LOADCNT    0

.scat_wave_init:
    ; Serialize cursor bump across waves 0..7 so CSR ordering is deterministic
    R4_S_MOV_B32         17, R_IMM(0)               ; s17 = active_wave = 0..7
.scat_w_lp:
    R4_S_CMP_EQ_U32      2,  17
    R4_S_CBRANCH_SCC0    .scat_w_bar
    R4_S_CBRANCH_EXECZ   .scat_w_bar

%macro SCAT_ONE_SLOT 1
    ; Filter local expert for slot %1: e in v(16+%1), w in v(32+%1)
    R4_S_CMP_EQ_U32      36, R_IMM(1)
    R4_S_CBRANCH_SCC1    .scat_tp1_%[%1]
    R4_V_AND_B32_E32     6,  R_IMM(1), (16 + (%1))
    R4_V_CMP_EQ_U32_E32  37, 6
    R4_S_AND_SAVEEXEC_B32 16, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .scat_end_%[%1]
    R4_V_LSHRREV_B32_E32 6,  R_IMM(1), (16 + (%1))
    R4_V_LSHLREV_B32_E32 6,  R_IMM(2), 6
    R4_V_MOV_B32_E32     7,  R_IMM(1)
    PF_DS_ADD_RTN_U32    8,  6, 7, 0x0800
    R4_S_WAIT_DSCNT      0
    R4_V_LSHLREV_B32_E32 8,  R_IMM(2), 8
    R4_GLOBAL_STORE_B32  8,  2, 20, 0
    R4_GLOBAL_STORE_B32  8,  (32 + (%1)), 22, 0
    R4_S_CMP_EQ_U32      42, R_IMM(0)
    R4_S_CBRANCH_SCC1    .scat_end_%[%1]
    R4_V_MOV_B32_E32     9,  R_IMM(%1)
    R4_GLOBAL_STORE_B32  8,  9, 40, 0
.scat_end_%[%1]:
    R4_S_MOV_B32         S_EXEC_LO, 16
    R4_S_BRANCH          .scat_nxt_%[%1]
.scat_tp1_%[%1]:
    R4_V_LSHLREV_B32_E32 6,  R_IMM(2), (16 + (%1))
    R4_V_MOV_B32_E32     7,  R_IMM(1)
    PF_DS_ADD_RTN_U32    8,  6, 7, 0x0800
    R4_S_WAIT_DSCNT      0
    R4_V_LSHLREV_B32_E32 8,  R_IMM(2), 8
    R4_GLOBAL_STORE_B32  8,  2, 20, 0
    R4_GLOBAL_STORE_B32  8,  (32 + (%1)), 22, 0
    R4_S_CMP_EQ_U32      42, R_IMM(0)
    R4_S_CBRANCH_SCC1    .scat_nxt_%[%1]
    R4_V_MOV_B32_E32     9,  R_IMM(%1)
    R4_GLOBAL_STORE_B32  8,  9, 40, 0
.scat_nxt_%[%1]:
%endmacro

%assign _sl 0
%rep 10
    SCAT_ONE_SLOT        _sl
%assign _sl (_sl + 1)
%endrep

.scat_w_bar:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
    R4_S_ADD_CO_U32      17, 17, R_IMM(1)
    R4_S_CMP_LT_U32      17, R_IMM(8)
    R4_S_CBRANCH_SCC1    .scat_w_lp

.scat_next:
    R4_S_MOV_B32         S_EXEC_LO, 13
    R4_S_MOV_B32_LIT     16, 256
    R4_S_ADD_CO_U32      14, 14, 16
    R4_S_CMP_LT_U32      14, 34
    R4_S_CBRANCH_SCC1    .scat_outer
    R4_S_BRANCH          .done_exit

; ============================================================================
; MODE 3: Deterministic Fixed-Order Slot Reduction (slot = 0..9)
;   grid_x = M * 256, block_x = 256, lds = 0; waves 0..5 = 192 lanes x 4 f32 = 768 f32
; ============================================================================
.mode3_reduce:
    R4_S_MOV_B32         3, S_TTMP9                 ; s3 = tok (0..M-1)
    R4_S_CMP_LT_U32      3, 34
    R4_S_CBRANCH_SCC0    .done_exit
    R4_S_CMP_LT_U32      2, R_IMM(6)                ; waves 0..5 cover 768 floats (192 * B128)
    R4_S_CBRANCH_SCC0    .done_exit

    R4_S_LOAD_B64        20, 0, 96                  ; s[20:21] = moe_partial (f32[M, 10, 768])
    R4_S_WAIT_KMCNT      0

    ; Load topk_ids[tok, 0..9] into s40..s49 (scalar broadcast)
    R4_S_MUL_I32         12, 3, R_IMM(40)
    PF_S_ADD64_U32       4, 12
    R4_S_LOAD_B256       40, 4, 0                   ; s40..s47 = slots 0..7
    R4_S_LOAD_B64        48, 4, 32                  ; s48..s49 = slots 8..9

    ; partial += tok * 30720 (10 * 3072), moe_out += tok * 3072
    R4_S_MOV_B32_LIT     22, 3072
    R4_S_MUL_I32         12, 3, 22                  ; tok * 3072
    PF_S_ADD64_U32       32, 12                     ; moe_out[tok, 0]
    R4_S_MUL_I32         12, 12, R_IMM(10)          ; tok * 30720 (<= 31,457,280)
    PF_S_ADD64_U32       20, 12                     ; partial[tok, 0, 0]

    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0             ; v1 = tid * 16 (0..3056)
    R4_V_MOV_B32_E32     16, R_IMM(0)
    R4_V_MOV_B32_E32     17, R_IMM(0)
    R4_V_MOV_B32_E32     18, R_IMM(0)
    R4_V_MOV_B32_E32     19, R_IMM(0)
    R4_S_WAIT_KMCNT      0

%assign _s 0
%rep 10
    R4_S_CMP_EQ_U32      36, R_IMM(1)
    R4_S_CBRANCH_SCC1    .m3_add_%[_s]
    R4_S_AND_B32         12, (40 + _s), R_IMM(1)
    R4_S_CMP_EQ_U32      12, 37
    R4_S_CBRANCH_SCC0    .m3_nxt_%[_s]
.m3_add_%[_s]:
    R4_GLOBAL_LOAD_B128  20, 1, 20, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     16, R_VSRC(16), 20
    R4_V_ADD_F32_E32     17, R_VSRC(17), 21
    R4_V_ADD_F32_E32     18, R_VSRC(18), 22
    R4_V_ADD_F32_E32     19, R_VSRC(19), 23
.m3_nxt_%[_s]:
%if _s < 9
    PF_S_ADD64_U32       20, 22                     ; partial += 3072 (next slot)
%endif
%assign _s (_s + 1)
%endrep

    R4_GLOBAL_STORE_B128 1, 16, 32, 0

.done_exit:
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
