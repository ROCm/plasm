; ============================================================================
; k_gqa_chunk.asm - B17 Variable-Row (1..1024) Split-KV Causal/Sparse GQA Kernel
;
; Uses per-row RowMeta (16 B/row) and optional paged block_table (128-tok blocks).
; Dense (score_blocks < 16, pos < 2048): contiguous splits of 32 tokens over [0..pos].
; Sparse (score_blocks >= 16, pos >= 2048): 15 complete blocks (splits 0..59) +
;   1..4 splits of current block (splits 60..63), validated against score_blocks.
; Empty-split guard: split >= n_splits OR t_start >= t_end writes neutral partial
;   (o = 0, m = -1e30f, l = 0) before entering .kv_lp.
; Chunk-size invariance: ns == 1 writes directly to out[row, head]; ns > 1 writes
;   partials[(row * grid_splits + split) * n_q + head] identically for M = 1, 8, 1024.
;
; Shared 96 B Kernarg (identical to k_gqa_merge_chunk.asm):
;   +0x00: u64 out         (bf16[M, n_q, 128], row stride q_stride bytes)
;   +0x08: u64 q           (bf16[M, n_q, 128], row stride q_stride bytes)
;   +0x10: u64 kv_k        (bf16[max_seq, n_kv, 128])
;   +0x18: u64 kv_v        (bf16[max_seq, n_kv, 128])
;   +0x20: u64 partials    ([M, grid_splits, n_q, 528 B])
;   +0x28: u64 blocks      (u32[M, 16], 64 B/row)
;   +0x30: u64 meta        (RowMeta[M], 16 B/row: {pos, seq_slot, score_blocks, n_splits})
;   +0x38: u64 block_table (0 = contiguous; else u32[seq_slot * bt_stride + logical_blk])
;   +0x40: u64 err_flag    (0 = ignore; else u32* set to 1 on invalid block ID)
;   +0x48: u32 M           (1..1024)
;   +0x4C: u32 n_q         (16 for SPX, 8 for DPX)
;   +0x50: u32 n_kv        (1 for SPX)
;   +0x54: u32 grid_splits (1..64)
;   +0x58: u32 q_stride    (bytes per row of out and q)
;   +0x5C: u32 bt_stride   (u32 entries per seq_slot in block_table)
;
; Launch: block_x = 32, lds = 0, grid_x = M * grid_splits * n_q * 32
; ============================================================================
bits 64
%include "b17_common.inc"

GFX1250_KERNEL_DESC 256, 96, 0, 28, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=out, s[6:7]=q, s[8:9]=kv_k, s[10:11]=kv_v
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=partials, s[14:15]=blocks, s[16:17]=meta, s[18:19]=bt
    R4_S_LOAD_B256       20, 0, 64                  ; s[20:21]=err_flag, s22=M, s23=n_q, s24=n_kv, s25=grid_splits, s26=q_stride, s27=bt_stride
    R4_S_WAIT_KMCNT      0

    ; Decompose tgid -> (row, split, head):
    ;   rs = tgid / n_q, head = tgid % n_q
    ;   row = rs / grid_splits, split = rs % grid_splits
    B17_UDIV_MOD         2, 23, 28, 29, 30, 2, 3    ; s28 = rs, s29 = head
    B17_UDIV_MOD         28, 25, 30, 31, 32, 2, 3   ; s30 = row, s31 = split
    R4_S_CMP_LT_U32      30, 22
    R4_S_CBRANCH_SCC1    .row_ok
    R4_S_ENDPGM
.row_ok:

    ; Load RowMeta[row] (16 B): s32=pos, s33=seq_slot, s34=score_blocks, s35=n_splits
    R4_S_LSHL_B32        36, 30, R_IMM(4)
    B17_ADD_U64_U32      16, 36
    R4_V_MOV_B32_E32     2, R_IMM(0)
    R4_GLOBAL_LOAD_B128  4, 2, 16, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_READFIRSTLANE_B32 32, 4                    ; s32 = pos
    R4_V_READFIRSTLANE_B32 33, 5                    ; s33 = seq_slot
    R4_V_READFIRSTLANE_B32 34, 6                    ; s34 = score_blocks (= pos >> 7)
    R4_V_READFIRSTLANE_B32 35, 7                    ; s35 = n_splits (1..64)

    ; Initialize online-softmax state early so .store_neutral can write directly
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_V_MOV_B32_E32     7, R_IMM(0)
    R4_V_MOV_B32_E32     8, R_IMM(0)
    R4_V_MOV_B32_E32     9, R_IMM(0)
    R4_V_MOV_B32_LIT     10, 0xF149F2CA             ; m = -1e30f
    R4_V_MOV_B32_E32     11, R_IMM(0)               ; l = 0.0f

    ; If n_splits == 1: split 0 writes directly to out[row, head]; split > 0 exits!
    R4_S_CMP_EQ_U32      35, R_IMM(1)
    R4_S_CBRANCH_SCC0    .multi_split
    R4_S_CMP_EQ_U32      31, R_IMM(0)
    R4_S_CBRANCH_SCC1    .single_ok
    R4_S_ENDPGM
.single_ok:
    ; out_ptr (s[4:5]) += (u64)row * q_stride + head * 256
    B17_ADD_MUL_U64      4, 30, 26, 36, 37
    R4_S_LSHL_B32        36, 29, R_IMM(8)
    B17_ADD_U64_U32      4, 36
    ; Single split covers [0 .. pos+1) inside logical block 0
    R4_S_MOV_B32         38, R_IMM(0)               ; s38 = log_blk = 0
    R4_S_MOV_B32         39, R_IMM(0)               ; s39 = blk_off = 0
    R4_S_ADD_CO_U32      40, 32, R_IMM(1)           ; s40 = count = pos + 1 (1..32)
    R4_S_BRANCH          .resolve_kv

.multi_split:
    ; Compute partial_ptr into s[4:5]:
    ;   idx = (row * grid_splits + split) * n_q + head = tgid!
    ;   WAIT: tgid == ((row * grid_splits + split) * n_q + head) because
    ;   rs = row * grid_splits + split and tgid = rs * n_q + head!
    R4_S_MOV_B32         4, 12
    R4_S_MOV_B32         5, 13
    R4_S_MOV_B32_LIT     36, 528
    B17_ADD_MUL_U64      4, 2, 36, 38, 39           ; s[4:5] = partials + (u64)tgid * 528

    ; Guard 1: split >= n_splits -> store neutral partial and exit
    R4_S_CMP_LT_U32      31, 35
    R4_S_CBRANCH_SCC0    .store_neutral

    ; Compute t_limit = pos + 1 -> s41
    R4_S_ADD_CO_U32      41, 32, R_IMM(1)

    ; Dense (score_blocks < 16) vs Sparse (score_blocks >= 16)
    R4_S_CMP_LT_U32      34, R_IMM(16)
    R4_S_CBRANCH_SCC0    .sparse

    ; --- Dense split: t_start = split * 32, log_blk = split >> 2, blk_off = (split & 3) * 32 ---
    R4_S_LSHL_B32        42, 31, R_IMM(5)           ; s42 = t_start
    R4_S_CMP_LT_U32      42, 41                     ; Guard 2: t_start < pos + 1
    R4_S_CBRANCH_SCC0    .store_neutral
    R4_S_ADD_CO_U32      43, 42, R_IMM(32)          ; s43 = t_start + 32
    R4_S_CMP_LT_U32      41, 43
    R4_S_CBRANCH_SCC0    .dense_full
    R4_S_MOV_B32         43, 41                     ; t_end = min(t_start + 32, pos + 1)
.dense_full:
    R4_S_SUB_CO_U32      40, 43, 42                 ; s40 = count = t_end - t_start (1..32)
    R4_S_LSHR_B32        38, 31, R_IMM(2)           ; s38 = log_blk = split >> 2
    R4_S_AND_B32         39, 31, R_IMM(3)
    R4_S_LSHL_B32        39, 39, R_IMM(5)           ; s39 = blk_off = (split & 3) * 32
    R4_S_BRANCH          .resolve_kv

.sparse:
    ; --- Sparse split: slot_idx = split >> 2 (0..15), blk_off = (split & 3) * 32 ---
    R4_S_LSHR_B32        44, 31, R_IMM(2)           ; s44 = slot_idx (0..15)
    R4_S_AND_B32         39, 31, R_IMM(3)
    R4_S_LSHL_B32        39, 39, R_IMM(5)           ; s39 = blk_off (0, 32, 64, 96)

    ; Load log_blk = blocks[row * 16 + slot_idx] via VMEM (coherent with topk store)
    R4_S_LSHL_B32        36, 30, R_IMM(6)           ; row * 64
    R4_S_LSHL_B32        37, 44, R_IMM(2)           ; slot_idx * 4
    R4_S_ADD_CO_U32      36, 36, 37
    B17_ADD_U64_U32      14, 36
    R4_V_MOV_B32_E32     2, R_IMM(0)
    R4_GLOBAL_LOAD_B32   3, 2, 14, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_READFIRSTLANE_B32 38, 3                    ; s38 = log_blk

    ; Validate block ID: slots 0..14 must be < score_blocks; slot 15 must == score_blocks
    R4_S_CMP_EQ_U32      44, R_IMM(15)
    R4_S_CBRANCH_SCC1    .chk_cur
    R4_S_CMP_LT_U32      38, 34
    R4_S_CBRANCH_SCC1    .blk_valid
    R4_S_BRANCH          .blk_invalid
.chk_cur:
    R4_S_CMP_EQ_U32      38, 34
    R4_S_CBRANCH_SCC1    .blk_valid
.blk_invalid:
    ; Flag error if err_flag != 0, then clamp log_blk = 0 so queues drain cleanly
    R4_S_OR_B32          36, 20, 21
    R4_S_CMP_EQ_U32      36, R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_err_ptr
    R4_V_MOV_B32_E32     3, R_IMM(1)
    R4_GLOBAL_STORE_B32  2, 3, 20, 0
    R4_S_WAIT_STORECNT   0
.no_err_ptr:
    R4_S_MOV_B32         38, R_IMM(0)
.blk_valid:
    ; Compute causal range inside log_blk:
    ;   t_start = (log_blk << 7) + blk_off
    ;   t_end   = min(t_start + 32, pos + 1)
    R4_S_LSHL_B32        42, 38, R_IMM(7)
    R4_S_ADD_CO_U32      42, 42, 39                 ; s42 = t_start
    R4_S_CMP_LT_U32      42, 41                     ; Guard 2: t_start < pos + 1
    R4_S_CBRANCH_SCC0    .store_neutral
    R4_S_ADD_CO_U32      43, 42, R_IMM(32)
    R4_S_CMP_LT_U32      41, 43
    R4_S_CBRANCH_SCC0    .sparse_full
    R4_S_MOV_B32         43, 41
.sparse_full:
    R4_S_SUB_CO_U32      40, 43, 42                 ; s40 = count (1..32)

.resolve_kv:
    ; Resolve logical block s38 -> physical block s44 (once per split!)
    B17_RESOLVE_BLK      44, 38, 33, 18, 27, 46, 48, 2, 3
    ; phys_t_start (s44) = (phys_blk << 7) + blk_off
    R4_S_LSHL_B32        44, 44, R_IMM(7)
    R4_S_ADD_CO_U32      44, 44, 39

    ; Compute kv_h (0 when n_kv == 1; else head / (n_q / n_kv))
    R4_S_MOV_B32         45, R_IMM(0)
    R4_S_CMP_EQ_U32      24, R_IMM(1)
    R4_S_CBRANCH_SCC1    .kv_h_ok
    B17_UDIV_MOD         23, 24, 46, 47, 48, 2, 3   ; s46 = n_q / n_kv
    B17_UDIV_MOD         29, 46, 45, 47, 48, 2, 3   ; s45 = kv_h
.kv_h_ok:
    ; tok_step_bytes (s49) = n_kv * 256
    R4_S_LSHL_B32        49, 24, R_IMM(8)
    ; kv_offset_heads = phys_t_start * n_kv + kv_h -> bytes = * 256 (64-bit!)
    R4_S_MUL_I32         46, 44, 24
    R4_S_ADD_CO_U32      46, 46, 45
    R4_S_MOV_B32_LIT     47, 256
    B17_ADD_MUL_U64      8,  46, 47, 50, 51         ; kv_k += (u64)(phys_t_start * n_kv + kv_h) * 256
    B17_ADD_MUL_U64      10, 46, 47, 50, 51         ; kv_v += (u64)(phys_t_start * n_kv + kv_h) * 256

    ; Advance Q pointer (s[6:7]) += (u64)row * q_stride + head * 256
    B17_ADD_MUL_U64      6, 30, 26, 50, 51
    R4_S_LSHL_B32        50, 29, R_IMM(8)
    B17_ADD_U64_U32      6, 50

    ; Constants: s50 = log2(e), s51 = 1/sqrt(128)
    R4_S_MOV_B32_LIT     50, 0x3FB8AA3B
    R4_S_MOV_B32_LIT     51, 0x3DB504F3

    ; Load Q[row, head, 4*lane..4*lane+3] -> v[2:5] (FP32)
    R4_V_LSHLREV_B32_E32 1, R_IMM(3), 0             ; v1 = lane * 8 bytes (4 BF16)
    BF16_LOAD4           2, 1, 6, 0
    R4_S_WAIT_LOADCNT    0
    BF16_WIDEN4          2

    ; Online softmax over s40 (count: 1..32) KV positions
.kv_lp:
    BF16_LOAD4           12, 1, 8, 0
    BF16_LOAD4           16, 1, 10, 0
    R4_S_WAIT_LOADCNT    0
    BF16_WIDEN4          12
    BF16_WIDEN4          16

    ; dot(Q, K) * (1 / sqrt(128))
    R4_V_MUL_F32_E32     20, R_VSRC(2), 12
    R4_V_FMAC_F32_E32    20, R_VSRC(3), 13
    R4_V_FMAC_F32_E32    20, R_VSRC(4), 14
    R4_V_FMAC_F32_E32    20, R_VSRC(5), 15
    R4_WAVE32_SUM_F32    20, 21
    R4_V_READFIRSTLANE_B32 52, 20
    R4_V_MOV_B32_E32     20, 52
    R4_V_MUL_F32_E32     20, 51, 20                 ; v20 = score

    ; m_new = max(m, score)
    R4_V_MAX_NUM_F32_E32 21, R_VSRC(10), 20

    ; alpha = exp2((m - m_new) * log2(e))
    R4_V_SUB_F32_E32     22, R_VSRC(10), 21
    R4_V_MUL_F32_E32     22, 50, 22
    R4_V_EXP_F32_E32     22, R_VSRC(22)

    ; p = exp2((score - m_new) * log2(e))
    R4_V_SUB_F32_E32     23, R_VSRC(20), 21
    R4_V_MUL_F32_E32     23, 50, 23
    R4_V_EXP_F32_E32     23, R_VSRC(23)

    ; o = o * alpha + p * V; l = l * alpha + p; m = m_new
    R4_V_MUL_F32_E32     6, R_VSRC(6), 22
    R4_V_MUL_F32_E32     7, R_VSRC(7), 22
    R4_V_MUL_F32_E32     8, R_VSRC(8), 22
    R4_V_MUL_F32_E32     9, R_VSRC(9), 22
    R4_V_FMAC_F32_E32    6, R_VSRC(23), 16
    R4_V_FMAC_F32_E32    7, R_VSRC(23), 17
    R4_V_FMAC_F32_E32    8, R_VSRC(23), 18
    R4_V_FMAC_F32_E32    9, R_VSRC(23), 19

    R4_V_MUL_F32_E32     11, R_VSRC(11), 22
    R4_V_ADD_F32_E32     11, R_VSRC(11), 23
    R4_V_MOV_B32_E32     10, R_VSRC(21)

    ; Advance kv_k, kv_v by tok_step_bytes (s49)
    B17_ADD_U64_U32      8,  49
    B17_ADD_U64_U32      10, 49
    R4_S_SUB_CO_U32      40, 40, R_IMM(1)
    R4_S_CMP_EQ_U32      40, R_IMM(0)
    R4_S_CBRANCH_SCC0    .kv_lp

    ; Direct normalized output if n_splits == 1; else store partial
    R4_S_CMP_EQ_U32      35, R_IMM(1)
    R4_S_CBRANCH_SCC1    .normalize

.store_neutral:
    ; Store partial (o[0..127], m, l) to s[4:5] (528 B stride)
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0             ; lane * 16 bytes
    R4_GLOBAL_STORE_B32  1, 6, 4, 0
    R4_GLOBAL_STORE_B32  1, 7, 4, 4
    R4_GLOBAL_STORE_B32  1, 8, 4, 8
    R4_GLOBAL_STORE_B32  1, 9, 4, 12
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 52, S_VCC_LO
    R4_GLOBAL_STORE_B32  1, 10, 4, 512
    R4_GLOBAL_STORE_B32  1, 11, 4, 516
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM

.normalize:
    R4_V_RCP_F32_E32     11, R_VSRC(11)
    R4_V_MUL_F32_E32     6, R_VSRC(6), 11
    R4_V_MUL_F32_E32     7, R_VSRC(7), 11
    R4_V_MUL_F32_E32     8, R_VSRC(8), 11
    R4_V_MUL_F32_E32     9, R_VSRC(9), 11
    BF16_STORE4          1, 6, 4
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
