; ============================================================================
; k_index_score_wmma.asm - B17 BF16 WMMA Tiled Lightning Indexer Score Kernel
;
; Reads each 128-token index key block ONCE from HBM per 64 queries (4 waves x 16 Q).
; Streams 8 tiles of [16 keys x 128 BF16] (4096 B) through LDS and executes
; v_wmma_f32_16x16x32_bf16 with A = 16 keys, B = 16 queries (K = 128 = 4 x 32).
; Because each lane owns one query (lane & 15) across 8 keys (l_half*8 + 0..7),
; the max reduction needs zero LDS transpose and only one ds_bpermute (lane ^ 16).
;
; Chunk-size invariance:
;   Every valid query row computes the exact same 4x WMMA reduction over the
;   exact same 8 key tiles regardless of M (1, 8, 1024).
;
; Kernarg (64 B):
;   +0x00: u64 iq                 (bf16[M, 128], row stride iq_stride bytes)
;   +0x08: u64 index_cache        (bf16[max_seq, 128], 32768 B per 128-tok block)
;   +0x10: u64 scores             (f32[M, score_stride_bytes / 4])
;   +0x18: u64 meta               (RowMeta[M], 16 B/row)
;   +0x20: u64 block_table        (0 = contiguous; else u32[seq_slot * bt_stride + blk])
;   +0x28: u32 M                  (1..1024)
;   +0x2C: u32 iq_stride          (bytes per row of iq)
;   +0x30: u32 score_stride_bytes (bytes per row of scores)
;   +0x34: u32 max_blocks         (>= 1)
;   +0x38: u32 bt_stride          (u32 entries per seq_slot)
;   +0x3C: u32 _pad
;
; Launch: block_x = 128, lds = 4096, grid_x = ceil(M / 64) * max_blocks * 128
;   (tgid = blk * ceil(M / 64) + q_tile for L2 key-block locality)
; ============================================================================
bits 64
%include "b17_common.inc"

GFX1250_KERNEL_DESC 256, 64, 4096, 76, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=iq, s[6:7]=ik_cache, s[8:9]=scores, s[10:11]=meta
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=bt, s14=M, s15=iq_stride, s16=score_stride_b, s17=max_blocks, s18=bt_stride, s19=pad
    R4_S_WAIT_KMCNT      0

    ; n_qtiles (s20) = (M + 63) >> 6
    R4_S_ADD_CO_U32      20, 14, R_IMM(63)
    R4_S_LSHR_B32        20, 20, R_IMM(6)

    ; blk (s21) = tgid / n_qtiles, q_tile (s22) = tgid % n_qtiles
    B17_UDIV_MOD         2, 20, 21, 22, 23, 2, 3
    R4_S_CMP_LT_U32      21, 17
    R4_S_CBRANCH_SCC1    .blk_ok
    R4_S_ENDPGM
.blk_ok:

    ; Thread coordinates:
    ;   v0 = tid (0..127), v1 = wave (0..3), s24 = wave (0..3)
    ;   v2 = lane (0..31), v3 = l_col (0..15), v4 = l_half (0..1)
    R4_V_LSHRREV_B32_E32 1, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 24, 1                    ; s24 = wave (0..3)
    R4_V_AND_B32_E32     2, R_IMM(31), 0            ; v2 = lane
    R4_V_AND_B32_E32     3, R_IMM(15), 2            ; v3 = l_col (0..15)
    R4_V_LSHRREV_B32_E32 4, R_IMM(4), 2             ; v4 = l_half (0 or 1)

    ; q_tile_base (s25) = q_tile * 64
    ; q_wave_base (s26) = q_tile_base + wave * 16
    ; v5 = q_row = q_wave_base + l_col
    ; v6 = q_in_tile = wave * 16 + l_col (0..63)
    R4_S_LSHL_B32        25, 22, R_IMM(6)
    R4_S_LSHL_B32        26, 24, R_IMM(4)
    R4_V_ADD_NC_U32_E32  6, 26, 3                   ; v6 = q_in_tile (0..63)
    R4_S_ADD_CO_U32      26, 25, 26                 ; s26 = q_wave_base
    R4_V_ADD_NC_U32_E32  5, 26, 3                   ; v5 = q_row

    ; Check per-row score_blocks for this wave's 16 rows:
    ; v7 = need (1 iff q_row < M && score_blocks >= 16 && blk < score_blocks)
    R4_V_MOV_B32_E32     7, R_IMM(0)
    R4_V_MOV_B32_E32     8, R_IMM(0)                ; v8 = sb
    R4_V_MOV_B32_E32     9, R_IMM(0)                ; v9 = seq_slot
    R4_V_CMP_GT_U32_E32  14, 5                      ; VCC = (M > q_row)
    R4_S_AND_SAVEEXEC_B32 27, S_VCC_LO
    R4_V_LSHLREV_B32_E32 10, R_IMM(4), 5            ; v10 = q_row * 16
    R4_GLOBAL_LOAD_B32   9, 10, 10, 4               ; seq_slot (+4)
    R4_GLOBAL_LOAD_B32   8, 10, 10, 8               ; score_blocks (+8)
    R4_S_WAIT_LOADCNT    0
    R4_S_MOV_B32         S_EXEC_LO, 27

    ; v7 = 1 iff (q_row < M) && (sb >= 16) && (blk < sb)
    R4_V_CMP_GT_U32_E32  14, 5                      ; VCC = (M > q_row)
    R4_S_MOV_B32         27, S_VCC_LO
    R4_V_CMP_LE_U32_E32  R_IMM(16), 8               ; VCC = (16 <= sb)
    R4_S_AND_B32         27, 27, S_VCC_LO
    B17_V_CMP_LT_U32_E32 21, 8                      ; VCC = (blk < sb)
    R4_S_AND_B32         27, 27, S_VCC_LO           ; s27 = wave need mask
    R4_S_MOV_B32         S_VCC_LO, 27
    R4_V_MOV_B32_E32     10, R_IMM(1)
    R4_V_CNDMASK_B32_E32 7, R_IMM(0), 10            ; v7 = need (0 or 1)

    ; Publish each wave's need mask to LDS[wave * 4], and wave0 lane0 publishes seq_slot to LDS[16]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 2
    R4_S_AND_SAVEEXEC_B32 28, S_VCC_LO
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 1            ; wave * 4
    R4_V_MOV_B32_E32     11, 27                     ; s27 = wave need mask
    R4_DS_STORE_B32      10, 11, 0
    R4_S_CMP_EQ_U32      24, R_IMM(0)
    R4_S_CBRANCH_SCC0    .not_w0
    R4_DS_STORE_B32      10, 9, 16                  ; LDS[16] = seq_slot of row q_tile_base
.not_w0:
    R4_S_WAIT_DSCNT      0
    R4_S_MOV_B32         S_EXEC_LO, 28
    R4_S_BARRIER

    ; All waves read LDS[0..16] to compute tile_need and seq_slot
    R4_V_MOV_B32_E32     10, R_IMM(0)
    R4_DS_LOAD_B32       11, 10, 0
    R4_DS_LOAD_B32       12, 10, 4
    R4_DS_LOAD_B32       13, 10, 8
    R4_DS_LOAD_B32       14, 10, 12
    R4_DS_LOAD_B32       15, 10, 16
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_OR_B32_E32      11, R_VSRC(11), 12
    R4_V_OR_B32_E32      13, R_VSRC(13), 14
    R4_V_OR_B32_E32      11, R_VSRC(11), 13
    R4_V_READFIRSTLANE_B32 28, 11                   ; s28 = tile_need (nonzero if any row needs blk)
    R4_V_READFIRSTLANE_B32 29, 15                   ; s29 = seq_slot of tile
    R4_S_CMP_EQ_U32      28, R_IMM(0)
    R4_S_CBRANCH_SCC1    .done

    ; Resolve physical block ID for logical block blk (s21) -> s30
    B17_RESOLVE_BLK      30, 21, 29, 12, 18, 32, 34, 10, 11

    ; Advance index_cache base (s[6:7]) += (u64)phys_blk * 32768 (128 keys * 128 BF16 * 2 B)
    R4_S_LSHL_B32        32, 30, R_IMM(15)
    R4_S_LSHR_B32        33, 30, R_IMM(17)
    R4_S_ADD_CO_U32      6, 6, 32
    R4_S_ADD_CO_CI_U32   7, 7, 33

    ; Advance iq base (s[4:5]) += (u64)q_tile_base * iq_stride
    B17_ADD_MUL_U64      4, 25, 15, 32, 33

    ; Load this wave's 16 query rows (all 128 BF16 dims) into v[16:47] ONCE.
    ; Zero-initialize first so out-of-range tail rows (q_row >= M) are clean zeros.
    %assign i 0
    %rep 32
        R4_V_MOV_B32_E32 16+i, R_IMM(0)
        %assign i i+1
    %endrep

    ; v10 = q_in_tile * iq_stride + l_half * 32
    R4_V_MUL_LO_U32      10, R_VSRC(6), 15
    R4_V_LSHLREV_B32_E32 11, R_IMM(5), 4
    R4_V_ADD_NC_U32_E32  10, R_VSRC(11), 10

    R4_V_CMP_GT_U32_E32  14, 5                      ; VCC = (M > q_row)
    R4_S_AND_SAVEEXEC_B32 34, S_VCC_LO
    %assign ks 0
    %rep 4
        R4_GLOBAL_LOAD_B128 (16 + 8*ks),     10, 4, (64*ks)
        R4_GLOBAL_LOAD_B128 (16 + 8*ks + 4), 10, 4, (64*ks + 16)
        %assign ks ks+1
    %endrep
    R4_S_WAIT_LOADCNT    0
    R4_S_MOV_B32         S_EXEC_LO, 34

    ; Prepare key-tile streaming addresses:
    ;   v12 = tid * 32 (cooperative global load & LDS store offset: 128 threads x 32 B = 4096 B)
    ;   v13 = l_col * 256 + l_half * 32 (LDS read offset for WMMA A = 16 keys x 32 dims)
    ;   v15 = running max score per query (initialized to -inf)
    R4_V_LSHLREV_B32_E32 12, R_IMM(5), 0
    R4_V_LSHLREV_B32_E32 13, R_IMM(8), 3
    R4_V_LSHLREV_B32_E32 11, R_IMM(5), 4
    R4_V_ADD_NC_U32_E32  13, R_VSRC(11), 13
    R4_V_MOV_B32_LIT     15, 0xFF800000

    R4_S_MOV_B32_LIT     35, 4096                   ; bytes per 16-key tile
    R4_S_MOV_B32         36, R_IMM(8)               ; 8 tiles x 16 keys = 128 keys

.key_tile_lp:
    ; Cooperatively load 16 keys x 128 BF16 = 4096 B into LDS
    R4_GLOBAL_LOAD_B128  64, 12, 6, 0
    R4_GLOBAL_LOAD_B128  68, 12, 6, 16
    R4_S_WAIT_LOADCNT    0
    R4_DS_STORE_B128     12, 64, 0
    R4_DS_STORE_B128     12, 68, 16
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Zero WMMA accumulator v[56:63]
    %assign i 0
    %rep 8
        R4_V_MOV_B32_E32 56+i, R_IMM(0)
        %assign i i+1
    %endrep

    ; 4 x WMMA (K = 128 = 4 * 32): double-buffer A (v[48:55] even ks, v[64:71] odd ks)
    ; so ds_load_b128 never races with the prior WMMA's source reads.
    %assign ks 0
    %rep 4
        %assign abase (48 + (ks & 1) * 16)
        R4_DS_LOAD_B128  abase,     13, (64*ks)
        R4_DS_LOAD_B128  (abase+4), 13, (64*ks + 16)
        R4_S_WAIT_DSCNT  0
        G1250_V_WMMA_F32_16X16X32_BF16 56, abase, (16 + 8*ks), 56
        %assign ks ks+1
    %endrep
    ; Wait 4 VALU cycles (v_nop) for BF16 WMMA -> dependent VALU read of v[56:63]
    ; (SPG 4.6.12.1 / LLVM GCNHazardRecognizer.cpp Category 0 latency-8 rule).
    G1250_WMMA_WAIT_VALU_BF16

    ; Update per-query running max over this lane's 8 keys
    %assign i 0
    %rep 8
        R4_V_MAX_NUM_F32_E32 15, R_VSRC(56+i), 15
        %assign i i+1
    %endrep

    B17_ADD_U64_U32      6, 35
    R4_S_BARRIER
    R4_S_SUB_CO_U32      36, 36, R_IMM(1)
    R4_S_CMP_EQ_U32      36, R_IMM(0)
    R4_S_CBRANCH_SCC0    .key_tile_lp

    ; Combine l_half=0 (keys 0..7, 16..23, ...) and l_half=1 (keys 8..15, 24..31, ...)
    R4_V_XOR_B32_E32     10, R_IMM(16), 2
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 10
    R4_DS_BPERMUTE_B32   11, 10, 15
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 15, R_VSRC(11), 15

    ; Advance scores base (s[8:9]) += (u64)q_tile_base * score_stride_bytes + blk * 4
    B17_ADD_MUL_U64      8, 25, 16, 32, 33
    R4_S_LSHL_B32        32, 21, R_IMM(2)
    B17_ADD_U64_U32      8, 32

    ; Store scores[q_row, blk] ONLY for lanes 0..15 with need != 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 4                ; VCC = (l_half == 0)
    R4_S_MOV_B32         34, S_VCC_LO
    R4_V_CMP_EQ_U32_E32  R_IMM(1), 7                ; VCC = (need == 1)
    R4_S_AND_B32         34, 34, S_VCC_LO
    R4_S_AND_SAVEEXEC_B32 35, 34
    R4_S_CBRANCH_EXECZ   .done
    R4_V_MUL_LO_U32      10, R_VSRC(6), 16          ; q_in_tile * score_stride_bytes
    R4_GLOBAL_STORE_B32  10, 15, 8, 0
    R4_S_WAIT_STORECNT   0
.done:
    R4_S_ENDPGM
