; ============================================================================
; k_index_topk_chunk.asm - Zero-Barrier 1-Wave/Row Streaming Indexer Top-15
;
; One single wave (32 threads, 0 bytes LDS, ZERO barriers) per query row.
; Streams 1024-block slices (up to 32 chunks of 32 coalesced scores per slice),
; dynamically skipping unused 4-chunk groups for short/medium contexts (8K: 4
; slots, 32K: 8 slots, 128K: 32 slots) and seamlessly merging running top-15
; across slices for contexts > 128K (up to 1M+ tokens).
; Strictly lowest block ID wins ties in both intra-lane and cross-lane steps.
; Writes u32 blocks[row, 0..14] = top-15 completed blocks, blocks[row, 15] = sb.
;
; Modes (same assembly, parameterized at assemble time):
;   1. -DMM_TOPK_GQA_ABI (M=1 scalar or -DMM_PREFILL M=8 verify/prefill):
;      Uses the 88-byte GQA kernarg (+32 pos, +56 blocks, +80 scores).
;   2. Default chunk ABI (M=64/256/1024):
;      Uses the 32-byte chunk kernarg (+0 blocks, +8 scores, +16 meta, +24 M,
;      +28 score_stride_bytes).
;
; Launch: block_x = 32, lds = 0, grid_x = M * 32
; ============================================================================
bits 64
%include "kernels/chunk_attention.inc"
%ifdef MM_TOPK_GQA_ABI
%include "prefill_layout.inc"
%define ARG_BYTES 88
%else
%define ARG_BYTES 32
%endif

; Tie-safe max update: replace (v_best_val, v_best_id) with (v_cand_val, v_cand_id)
; iff (cand_val > best_val) || (cand_val == best_val && cand_id < best_id).
%macro TOPK_TAKE_BETTER 6 ; v_best_val, v_best_id, v_cand_val, v_cand_id, s_m0, s_m1
    R4_V_CMP_GT_F32_E32  R_VSRC(%3), %1
    R4_S_MOV_B32         %5, S_VCC_LO
    CHUNK_V_CMP_EQ_F32_E32 R_VSRC(%3), %1
    R4_S_MOV_B32         %6, S_VCC_LO
    R4_V_CMP_LT_U32_E32  R_VSRC(%4), %2
    R4_S_AND_B32         %6, %6, S_VCC_LO
    R4_S_OR_B32          S_VCC_LO, %5, %6
    R4_V_CNDMASK_B32_E32 %1, R_VSRC(%1), %3
    R4_V_CNDMASK_B32_E32 %2, R_VSRC(%2), %4
%endmacro

GFX1250_KERNEL_DESC 256, ARG_BYTES, 0, 68, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = row
%ifdef MM_TOPK_GQA_ABI
    R4_S_LOAD_B32        12, 0, 32                  ; start_pos
    R4_S_LOAD_B64        4,  0, 56                  ; blocks
    R4_S_LOAD_B64        6,  0, 80                  ; scores
    R4_S_WAIT_KMCNT      0
%ifdef MM_PREFILL
    R4_S_ADD_CO_U32      12, 12, 2                  ; start_pos + row
%endif
    R4_S_LSHR_B32        12, 12, R_IMM(7)           ; s12 = score_blocks
    R4_S_CMP_LT_U32      12, R_IMM(16)
    R4_S_CBRANCH_SCC1    .done
    R4_S_MOV_B32_LIT     11, MM_SCORE_BYTES         ; s11 = score_stride_bytes
%else
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=blocks, s[6:7]=scores, s[8:9]=meta, s10=M, s11=score_stride_bytes
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_LT_U32      2, 10
    R4_S_CBRANCH_SCC0    .done
    ; Load seq_slot (+4) and score_blocks (+8) from RowMeta[row]
    R4_S_LSHL_B32        13, 2, R_IMM(4)
    CHUNK_ADD_U64_U32    8, 13
    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_GLOBAL_LOAD_B64   2, 1, 8, 4                 ; v2 = seq_slot, v3 = score_blocks
    R4_S_WAIT_LOADCNT    0
    R4_V_READFIRSTLANE_B32 13, 2                    ; s13 = seq_slot
    R4_S_CMP_EQ_U32      13, R_NEG(1)
    R4_S_CBRANCH_SCC1    .done
    R4_V_READFIRSTLANE_B32 12, 3                    ; s12 = score_blocks
    R4_S_CMP_LT_U32      12, R_IMM(16)
    R4_S_CBRANCH_SCC1    .done
%endif

    ; Advance blocks += row * 64, scores += (u64)row * score_stride_bytes
    R4_S_LSHL_B32        13, 2, R_IMM(6)
    CHUNK_ADD_U64_U32    4, 13
    CHUNK_ADD_MUL_U64    6, 2, 11, 14, 15

    ; Constants & running top-15 state across 1024-block slices:
    ;   v0 = lane (0..31), v1 = lane * 4, v2 = -inf
    ;   v12 = prev_val (lanes 0..14 hold top-15 from prior slices, else -inf)
    ;   v13 = prev_id  (lanes 0..14 hold top-15 block IDs < slice_base)
    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 0
    R4_V_MOV_B32_LIT     2, 0xFF800000
    R4_V_MOV_B32_E32     12, R_VSRC(2)
    R4_V_MOV_B32_E32     13, R_IMM(0)
    R4_S_MOV_B32         16, R_IMM(32)              ; chunk stride = 32 blocks
    R4_S_MOV_B32         17, R_IMM(0)               ; s17 = slice_base

.slice_lp:
    ; n_chunks (s18) = min(32, ceil((score_blocks - slice_base) / 32))
    R4_S_SUB_CO_U32      23, 12, 17
    R4_S_ADD_CO_U32      18, 23, R_IMM(31)
    R4_S_LSHR_B32        18, 18, R_IMM(5)
    R4_S_CMP_LT_U32      R_IMM(32), 18
    R4_S_CBRANCH_SCC0    .nc_ok
    R4_S_MOV_B32         18, R_IMM(32)
.nc_ok:

    ; Coalesced load of up to 32 chunks (4 chunks per group, early exit at n_chunks).
    ; Out-of-range lanes/slots within active 4-chunk groups are cleanly filled with -inf.
    R4_V_ADD_NC_U32_E32  3, 17, 0                   ; v3 = slice_base + lane
    %assign g 0
    %rep 8
        R4_S_CMP_LT_U32  R_IMM(4*g), 18
        R4_S_CBRANCH_SCC0 .loads_done
        %assign j 0
        %rep 4
            %assign idx (4*g + j)
            R4_V_MOV_B32_E32     32+idx, R_VSRC(2)
            R4_V_CMP_GT_U32_E32  12, 3              ; v3 < score_blocks
            R4_S_AND_SAVEEXEC_B32 22, S_VCC_LO
            R4_GLOBAL_LOAD_B32   32+idx, 1, 6, (128*idx)
            R4_S_MOV_B32         S_EXEC_LO, 22
            R4_V_ADD_NC_U32_E32  3, 16, 3
            %assign j j+1
        %endrep
        %assign g g+1
    %endrep
.loads_done:
    R4_S_WAIT_LOADCNT    0

    ; 15 selection rounds (0 barriers, 0 LDS, dynamic 4-chunk early exit)
    R4_V_MOV_B32_E32     14, R_VSRC(2)              ; v14 = next_val
    R4_V_MOV_B32_E32     15, R_IMM(0)               ; v15 = next_id
    R4_S_MOV_B32         19, R_IMM(0)               ; s19 = round (0..14)

.round_lp:
    ; Start from prior-slice top-15 (prev_id < slice_base <= all new ids),
    ; so strict '>' across ascending slice slots preserves lowest-id tie-break!
    R4_V_MOV_B32_E32     7, R_VSRC(12)              ; v7 = best_val
    R4_V_MOV_B32_E32     8, R_VSRC(13)              ; v8 = best_id
    R4_V_ADD_NC_U32_E32  3, 17, 0                   ; v3 = slice_base + lane
    %assign g 0
    %rep 8
        R4_S_CMP_LT_U32  R_IMM(4*g), 18
        R4_S_CBRANCH_SCC0 .scan_done
        %assign j 0
        %rep 4
            %assign idx (4*g + j)
            R4_V_CMP_GT_F32_E32  R_VSRC(32+idx), 7
            R4_V_CNDMASK_B32_E32 8, R_VSRC(8), 3
            R4_V_MAX_NUM_F32_E32 7, R_VSRC(32+idx), 7
            R4_V_ADD_NC_U32_E32  3, 16, 3
            %assign j j+1
        %endrep
        %assign g g+1
    %endrep
.scan_done:

    ; Wave32 XOR butterfly reduction (tie-safe: lowest blk_id wins)
    %assign step 16
    %rep 5
        R4_V_XOR_B32_E32     9, R_IMM(step), 0
        R4_V_LSHLREV_B32_E32 9, R_IMM(2), 9
        R4_DS_BPERMUTE_B32   10, 9, 7
        R4_DS_BPERMUTE_B32   11, 9, 8
        R4_S_WAIT_DSCNT      0
        TOPK_TAKE_BETTER     7, 8, 10, 11, 20, 21
        %assign step step >> 1
    %endrep

    ; Lane (lane == round) captures (win_val=v7, win_id=v8) into (v14, v15)
    R4_V_CMP_EQ_U32_E32  19, 0
    R4_V_CNDMASK_B32_E32 14, R_VSRC(14), 7
    R4_V_CNDMASK_B32_E32 15, R_VSRC(15), 8

    ; Mask out win_id (v8) from prev_val (v12) and active slice slots
    R4_V_CMP_EQ_U32_E32  R_VSRC(8), 13
    R4_V_CNDMASK_B32_E32 12, R_VSRC(12), 2
    R4_V_ADD_NC_U32_E32  3, 17, 0
    %assign g 0
    %rep 8
        R4_S_CMP_LT_U32  R_IMM(4*g), 18
        R4_S_CBRANCH_SCC0 .mask_done
        %assign j 0
        %rep 4
            %assign idx (4*g + j)
            R4_V_CMP_EQ_U32_E32  R_VSRC(8), 3
            R4_V_CNDMASK_B32_E32 32+idx, R_VSRC(32+idx), 2
            R4_V_ADD_NC_U32_E32  3, 16, 3
            %assign j j+1
        %endrep
        %assign g g+1
    %endrep
.mask_done:

    R4_S_ADD_CO_U32      19, 19, R_IMM(1)
    R4_S_CMP_LT_U32      19, R_IMM(15)
    R4_S_CBRANCH_SCC1    .round_lp

    ; Promote this slice's top-15 to (v12, v13) for next slice (or final store)
    R4_V_MOV_B32_E32     12, R_VSRC(14)
    R4_V_MOV_B32_E32     13, R_VSRC(15)

    R4_S_MOV_B32_LIT     23, 1024
    R4_S_ADD_CO_U32      17, 17, 23
    R4_S_MOV_B32_LIT     23, 4096
    CHUNK_ADD_U64_U32    6, 23
    R4_S_CMP_LT_U32      17, 12
    R4_S_CBRANCH_SCC1    .slice_lp

    ; Lane 15 = mandatory current causal block (score_blocks)
    R4_V_MOV_B32_E32     14, 12
    R4_V_CMP_EQ_U32_E32  R_IMM(15), 0
    R4_V_CNDMASK_B32_E32 13, R_VSRC(13), 14

    ; Lanes 0..15 write blocks[row, 0..15]
    R4_V_CMP_GT_U32_E32  R_IMM(16), 0
    R4_S_AND_SAVEEXEC_B32 22, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_GLOBAL_STORE_B32  1, 13, 4, 0
    R4_S_WAIT_STORECNT   0
.done:
    R4_S_ENDPGM
