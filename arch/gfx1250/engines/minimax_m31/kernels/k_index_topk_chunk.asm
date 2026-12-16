; ============================================================================
; k_index_topk_chunk.asm - Variable-Row (1..1024) Lightning Indexer Top-15 + Current
;
; One 256-thread workgroup per row (tgid = row).
; Reads per-row score_blocks = RowMeta[row].score_blocks (= pos >> 7).
; Exits immediately if score_blocks < 16 (dense regime).
; Bounds-checks every global load against score_blocks (safe when score_stride < 32768 B).
; Strictly lowest block ID wins ties in both intra-thread and cross-lane reductions.
; Writes u32 blocks[row, 0..14] = top-15 completed blocks, blocks[row, 15] = score_blocks.
;
; Kernarg (32 B):
;   +0x00: u64 blocks             (u32[M, 16], 64 B/row)
;   +0x08: u64 scores             (f32[M, score_stride_bytes / 4])
;   +0x10: u64 meta               (RowMeta[M], 16 B/row)
;   +0x18: u32 M                  (1..1024)
;   +0x1C: u32 score_stride_bytes (bytes per row of scores)
;
; Launch: block_x = 256, lds = 64, grid_x = M * 256
; ============================================================================
bits 64
%include "kernels/chunk_attention.inc"

; Tie-safe max update: replace (v_best_val, v_best_id) with (v_cand_val, v_cand_id)
; iff (cand_val > best_val) || (cand_val == best_val && cand_id < best_id).
; Clobbers s_m0, s_m1, VCC.
%macro TOPK_TAKE_BETTER 6 ; v_best_val, v_best_id, v_cand_val, v_cand_id, s_m0, s_m1
    R4_V_CMP_GT_F32_E32  R_VSRC(%3), %1             ; VCC = (cand_val > best_val)
    R4_S_MOV_B32         %5, S_VCC_LO
    CHUNK_V_CMP_EQ_F32_E32 R_VSRC(%3), %1             ; VCC = (cand_val == best_val)
    R4_S_MOV_B32         %6, S_VCC_LO
    R4_V_CMP_LT_U32_E32 R_VSRC(%4), %2             ; VCC = (cand_id < best_id)
    R4_S_AND_B32         %6, %6, S_VCC_LO           ; tie_win = (eq && cand_id < best_id)
    R4_S_OR_B32          S_VCC_LO, %5, %6           ; take = gt || tie_win
    R4_V_CNDMASK_B32_E32 %1, R_VSRC(%1), %3
    R4_V_CNDMASK_B32_E32 %2, R_VSRC(%2), %4
%endmacro

GFX1250_KERNEL_DESC 256, 32, 64, 68, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = row
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=blocks, s[6:7]=scores, s[8:9]=meta, s10=M, s11=score_stride_bytes
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      2, 10
    R4_S_CBRANCH_SCC1    .row_ok
    R4_S_ENDPGM
.row_ok:

    ; Load score_blocks = RowMeta[row].score_blocks (offset +8)
    R4_S_LSHL_B32        12, 2, R_IMM(4)
    CHUNK_ADD_U64_U32      8, 12
    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_GLOBAL_LOAD_B32   2, 1, 8, 8
    R4_S_WAIT_LOADCNT    0
    R4_V_READFIRSTLANE_B32 12, 2                    ; s12 = score_blocks

    R4_S_CMP_LT_U32      12, R_IMM(16)
    R4_S_CBRANCH_SCC1    .done

    ; Advance blocks += row * 64, scores += (u64)row * score_stride_bytes
    R4_S_LSHL_B32        13, 2, R_IMM(6)
    CHUNK_ADD_U64_U32      4, 13
    CHUNK_ADD_MUL_U64      6, 2, 11, 14, 15

    ; Load up to 32 chunks of 256 scores (max 8192 blocks = 1M context).
    ; Only issue global loads for blocks < score_blocks; fill out-of-range with -inf.
    R4_S_MOV_B32_LIT     16, 256
    R4_S_MOV_B32         17, R_IMM(0)               ; s17 = 256 * i
    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 0             ; v1 = tid * 4
    R4_V_MOV_B32_LIT     2, 0xFF800000              ; v2 = -inf
    R4_V_MOV_B32_E32     3, R_VSRC(0)               ; v3 = tid + 256*i

    %assign i 0
    %rep 32
        R4_V_MOV_B32_E32     32+i, R_VSRC(2)
        R4_S_CMP_LT_U32      17, 12
        R4_S_CBRANCH_SCC0    .skip_ld_%+i
        R4_V_CMP_GT_U32_E32  12, 3                  ; VCC = (score_blocks > v3)
        R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
        R4_GLOBAL_LOAD_B32   32+i, 1, 6, 1024*i
        R4_S_MOV_B32         S_EXEC_LO, 18
.skip_ld_%+i:
        R4_S_ADD_CO_U32      17, 17, 16
        R4_V_ADD_NC_U32_E32  3, 16, 3
        %assign i i+1
    %endrep
    R4_S_WAIT_LOADCNT    0

    ; Lane / wave coordinates
    R4_V_AND_B32_E32     4, R_IMM(31), 0            ; v4 = lane (0..31)
    R4_V_LSHRREV_B32_E32 5, R_IMM(5), 0             ; v5 = wave (0..7)
    R4_V_LSHLREV_B32_E32 5, R_IMM(3), 5             ; v5 = wave * 8 (LDS byte offset)
    R4_V_MOV_B32_E32     6, R_IMM(0)                ; v6 = 0 (LDS base for broadcast)
    R4_S_MOV_B32         19, R_IMM(0)               ; s19 = round (0..14)

.round:
    ; Thread-local argmax across 32 slots in ascending blk_id order (tid + 256*i).
    ; Strict '>' guarantees lowest blk_id wins ties without needing tie compare here.
    R4_V_MOV_B32_E32     7, R_VSRC(32)              ; v7 = best_val = slot 0
    R4_V_MOV_B32_E32     8, R_VSRC(0)               ; v8 = best_id  = tid
    R4_V_ADD_NC_U32_E32  3, 16, 0                   ; v3 = tid + 256
    %assign i 1
    %rep 31
        R4_V_CMP_GT_F32_E32  R_VSRC(32+i), 7
        R4_V_CNDMASK_B32_E32 8, R_VSRC(8), 3
        R4_V_MAX_NUM_F32_E32 7, R_VSRC(32+i), 7
        R4_V_ADD_NC_U32_E32  3, 16, 3
        %assign i i+1
    %endrep

    ; Wave32 XOR butterfly reduction (tie-safe: lowest blk_id wins!)
    %assign step 16
    %rep 5
        R4_V_XOR_B32_E32     9, R_IMM(step), 4
        R4_V_LSHLREV_B32_E32 9, R_IMM(2), 9
        R4_DS_BPERMUTE_B32   10, 9, 7
        R4_DS_BPERMUTE_B32   11, 9, 8
        R4_S_WAIT_DSCNT      0
        TOPK_TAKE_BETTER     7, 8, 10, 11, 20, 21
        %assign step step >> 1
    %endrep

    ; Wave leaders publish (best_val, best_id) to LDS (8 waves x 8 B = 64 B)
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 4
    R4_S_AND_SAVEEXEC_B32 22, S_VCC_LO
    R4_DS_STORE_B32      5, 7, 0
    R4_DS_STORE_B32      5, 8, 4
    R4_S_WAIT_DSCNT      0
    R4_S_MOV_B32         S_EXEC_LO, 22
    R4_S_BARRIER

    ; All threads load all 8 wave winners from LDS and pick the global winner
    %assign i 0
    %rep 16
        R4_DS_LOAD_B32   16+i, 6, 4*i
        %assign i i+1
    %endrep
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
    %assign i 1
    %rep 7
        TOPK_TAKE_BETTER 16, 17, 16+2*i, 17+2*i, 20, 21
        %assign i i+1
    %endrep

    ; Thread tid == round captures the winning block ID (v17) into v13
    R4_V_CMP_EQ_U32_E32  19, 0
    R4_V_CNDMASK_B32_E32 13, R_VSRC(13), 17

    ; Mask out the winning block ID from every thread's 32 local slots
    R4_V_MOV_B32_E32     3, R_VSRC(0)
    %assign i 0
    %rep 32
        R4_V_CMP_EQ_U32_E32  R_VSRC(17), 3
        R4_V_CNDMASK_B32_E32 32+i, R_VSRC(32+i), 2
        R4_V_ADD_NC_U32_E32  3, 16, 3
        %assign i i+1
    %endrep

    R4_S_ADD_CO_U32      19, 19, R_IMM(1)
    R4_S_CMP_LT_U32      19, R_IMM(15)
    R4_S_CBRANCH_SCC1    .round

    ; Slot 15 = mandatory current causal block (score_blocks)
    R4_V_MOV_B32_E32     14, 12
    R4_V_CMP_EQ_U32_E32  R_IMM(15), 0
    R4_V_CNDMASK_B32_E32 13, R_VSRC(13), 14

    ; Threads 0..15 write blocks[row, 0..15]
    R4_V_CMP_GT_U32_E32  R_IMM(16), 0
    R4_S_AND_SAVEEXEC_B32 22, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_GLOBAL_STORE_B32  1, 13, 4, 0
    R4_S_WAIT_STORECNT   0
.done:
    R4_S_ENDPGM
