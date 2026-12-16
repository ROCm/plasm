; ============================================================================
; k_rope_kv_chunk.asm - B17 Variable-Row (1..1024) QK GemmaRMSNorm + Partial RoPE + KV Store
;
; Uses per-row RowMeta (16 B/row) and optional paged block_table (128-tok blocks).
; Supports both Attention (v_in != 0: n_q Q + n_kv K + n_kv V waves/row) and
; Indexer (v_in == 0: n_q Q + n_kv K waves/row).
;
; Kernarg (104 B, descriptor 112 B):
;   +0x00: u64 q_io        (bf16[M, n_q, 128], row stride q_stride bytes, in-place)
;   +0x08: u64 k_in        (bf16[M, n_kv, 128], row stride kv_stride bytes)
;   +0x10: u64 v_in        (bf16[M, n_kv, 128], row stride kv_stride bytes; 0 = indexer)
;   +0x18: u64 kv_k        (bf16[max_seq, n_kv, 128] or paged [n_blks, 128, n_kv, 128])
;   +0x20: u64 kv_v        (bf16[max_seq, n_kv, 128]; ignored if v_in == 0)
;   +0x28: u64 q_norm      (bf16[128])
;   +0x30: u64 k_norm      (bf16[128])
;   +0x38: u64 meta        (RowMeta[M], 16 B/row: {pos, seq_slot, score_blocks, n_splits})
;   +0x40: u64 block_table (0 = contiguous; else u32[seq_slot * bt_stride + logical_blk])
;   +0x48: u64 inv_freq    (0 = analytic; else f32[32])
;   +0x50: u32 M           (1..1024)
;   +0x54: u32 n_q         (16 for SPX attn, 1 for SPX indexer)
;   +0x58: u32 n_kv        (1 for SPX)
;   +0x5C: u32 q_stride    (bytes per row of q_io)
;   +0x60: u32 kv_stride   (bytes per row of k_in / v_in)
;   +0x64: u32 bt_stride   (u32 entries per seq_slot in block_table)
;
; Launch: block_x = 32, lds = 0,
;         grid_x = M * W * 32 (W = n_q + 2*n_kv if v_in != 0 else n_q + n_kv)
; ============================================================================
bits 64
%include "b17_common.inc"

GFX1250_KERNEL_DESC 256, 112, 0, 28, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=q_io, s[6:7]=k_in, s[8:9]=v_in, s[10:11]=kv_k
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=kv_v, s[14:15]=q_norm, s[16:17]=k_norm, s[18:19]=meta
    R4_S_LOAD_B256       20, 0, 64                  ; s[20:21]=bt, s[22:23]=inv_freq, s24=M, s25=n_q, s26=n_kv, s27=q_stride
    R4_S_LOAD_B64        28, 0, 96                  ; s28=kv_stride, s29=bt_stride
    R4_S_WAIT_KMCNT      0

    ; waves_per_row (s30) = n_q + n_kv + (v_in != 0 ? n_kv : 0)
    R4_S_ADD_CO_U32      30, 25, 26
    R4_S_OR_B32          31, 8, 9
    R4_S_CMP_EQ_U32      31, R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_v_waves
    R4_S_ADD_CO_U32      30, 30, 26
.no_v_waves:

    ; row (s32) = tgid / waves_per_row, head_w (s33) = tgid % waves_per_row
    B17_UDIV_MOD         2, 30, 32, 33, 34, 2, 3
    R4_S_CMP_LT_U32      32, 24
    R4_S_CBRANCH_SCC1    .row_ok
    R4_S_ENDPGM
.row_ok:

    ; Load RowMeta[row]: s34 = pos, s35 = seq_slot
    R4_S_LSHL_B32        36, 32, R_IMM(4)
    B17_ADD_U64_U32      18, 36
    R4_V_MOV_B32_E32     2, R_IMM(0)
    R4_GLOBAL_LOAD_B64   4, 2, 18, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_READFIRSTLANE_B32 34, 4                    ; s34 = pos (logical)
    R4_V_READFIRSTLANE_B32 35, 5                    ; s35 = seq_slot

    ; Resolve physical KV position: phys_pos (s36)
    ; Note: RoPE angle always uses logical pos (s34); KV writes use phys_pos (s36).
    R4_S_LSHR_B32        37, 34, R_IMM(7)           ; s37 = logical_blk = pos >> 7
    B17_RESOLVE_BLK      36, 37, 35, 20, 29, 38, 40, 2, 3
    R4_S_LSHL_B32        36, 36, R_IMM(7)
    R4_S_MOV_B32_LIT     40, 127
    R4_S_AND_B32         40, 34, 40
    R4_S_OR_B32          36, 36, 40                 ; s36 = phys_pos

    ; Lane byte offset for BF16 single-element load/store: v1 = lane * 2
    R4_V_LSHLREV_B32_E32 1, R_IMM(1), 0

    ; Branch: head_w < n_q -> Q; head_w < n_q + n_kv -> K; else -> V
    R4_S_CMP_LT_U32      33, 25
    R4_S_CBRANCH_SCC1    .do_q

    R4_S_ADD_CO_U32      37, 25, 26                 ; s37 = n_q + n_kv
    R4_S_CMP_LT_U32      33, 37
    R4_S_CBRANCH_SCC1    .do_k

    ; --- V head copy: h = head_w - (n_q + n_kv) ---
    R4_S_SUB_CO_U32      41, 33, 37                 ; s41 = v_h
    R4_S_CMP_LT_U32      41, 26
    R4_S_CBRANCH_SCC1    .v_ok
    R4_S_ENDPGM
.v_ok:
    ; src = v_in + (u64)row * kv_stride + v_h * 256
    B17_ADD_MUL_U64      8, 32, 28, 38, 39
    R4_S_LSHL_B32        40, 41, R_IMM(8)
    B17_ADD_U64_U32      8, 40
    ; dst = kv_v + (u64)(phys_pos * n_kv + v_h) * 256
    R4_S_MUL_I32         40, 36, 26
    R4_S_ADD_CO_U32      40, 40, 41
    R4_S_MOV_B32_LIT     42, 256
    B17_ADD_MUL_U64      12, 40, 42, 38, 39

    ; Exact bit-preserving BF16 copy (4 BF16/lane = 8 B/lane = 256 B/head)
    R4_V_LSHLREV_B32_E32 1, R_IMM(3), 0             ; v1 = lane * 8
    R4_GLOBAL_LOAD_B64   2, 1, 8, 0
    R4_S_WAIT_LOADCNT    0
    R4_GLOBAL_STORE_B32  1, 2, 12, 0
    R4_GLOBAL_STORE_B32  1, 3, 12, 4
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM

.do_q:
    ; src = dst = q_io + (u64)row * q_stride + q_h * 256
    B17_ADD_MUL_U64      4, 32, 27, 38, 39
    R4_S_LSHL_B32        40, 33, R_IMM(8)
    B17_ADD_U64_U32      4, 40
    R4_S_MOV_B32         38, 4                      ; dst_lo
    R4_S_MOV_B32         39, 5                      ; dst_hi
    ; norm_w already in s[14:15], src in s[4:5]
    R4_S_BRANCH          .do_qk_common

.do_k:
    ; k_h = head_w - n_q
    R4_S_SUB_CO_U32      41, 33, 25                 ; s41 = k_h
    ; src = k_in + (u64)row * kv_stride + k_h * 256 -> s[4:5]
    B17_ADD_MUL_U64      6, 32, 28, 38, 39
    R4_S_LSHL_B32        40, 41, R_IMM(8)
    B17_ADD_U64_U32      6, 40
    R4_S_MOV_B32         4, 6
    R4_S_MOV_B32         5, 7
    ; dst = kv_k + (u64)(phys_pos * n_kv + k_h) * 256 -> s[38:39]
    R4_S_MUL_I32         40, 36, 26
    R4_S_ADD_CO_U32      40, 40, 41
    R4_S_MOV_B32_LIT     42, 256
    B17_ADD_MUL_U64      10, 40, 42, 38, 39
    R4_S_MOV_B32         38, 10
    R4_S_MOV_B32         39, 11
    ; norm_w = k_norm -> s[14:15]
    R4_S_MOV_B32         14, 16
    R4_S_MOV_B32         15, 17

.do_qk_common:
    ; Load 4 head dims: head[i], head[i+32], head[i+64], head[i+96]
    BF16_LOAD1           2, 1, 4, 0
    BF16_LOAD1           3, 1, 4, 64
    BF16_LOAD1           4, 1, 4, 128
    BF16_LOAD1           5, 1, 4, 192

    ; Load 4 BF16 norm weights: w[i], w[i+32], w[i+64], w[i+96]
    R4_GLOBAL_LOAD_U16   12, 1, 14, 0
    R4_GLOBAL_LOAD_U16   13, 1, 14, 64
    R4_GLOBAL_LOAD_U16   14, 1, 14, 128
    R4_GLOBAL_LOAD_U16   15, 1, 14, 192
    R4_S_WAIT_LOADCNT    0

    BF16_WIDEN1          2
    BF16_WIDEN1          3
    BF16_WIDEN1          4
    BF16_WIDEN1          5

    ; Per-head GemmaRMSNorm (eps = 1e-6, zero-centered 1 + w)
    R4_V_MUL_F32_E32     7, R_VSRC(2), 2
    R4_V_FMAC_F32_E32    7, R_VSRC(3), 3
    R4_V_FMAC_F32_E32    7, R_VSRC(4), 4
    R4_V_FMAC_F32_E32    7, R_VSRC(5), 5
    R4_WAVE32_SUM_F32    7, 8
    R4_V_READFIRSTLANE_B32 40, 7
    R4_V_MOV_B32_E32     7, 40
    R4_V_MUL_F32_LIT     7, 0x3C000000, 7           ; * (1/128.0f)
    R4_V_ADD_F32_LIT     7, 0x358637BD, 7           ; + 1e-6f
    R4_V_RSQ_F32_E32     7, R_VSRC(7)               ; inv_rms

    BF16_WIDEN1          12
    BF16_WIDEN1          13
    BF16_WIDEN1          14
    BF16_WIDEN1          15
    R4_V_ADD_F32_E32     12, R_F1, 12
    R4_V_ADD_F32_E32     13, R_F1, 13
    R4_V_ADD_F32_E32     14, R_F1, 14
    R4_V_ADD_F32_E32     15, R_F1, 15

    R4_V_MUL_F32_E32     2, R_VSRC(2), 7
    R4_V_MUL_F32_E32     3, R_VSRC(3), 7
    R4_V_MUL_F32_E32     4, R_VSRC(4), 7
    R4_V_MUL_F32_E32     5, R_VSRC(5), 7
    R4_V_MUL_F32_E32     2, R_VSRC(2), 12
    R4_V_MUL_F32_E32     3, R_VSRC(3), 13
    R4_V_MUL_F32_E32     4, R_VSRC(4), 14
    R4_V_MUL_F32_E32     5, R_VSRC(5), 15

    ; Partial NeoX RoPE on dims 0..63; dims 64..127 unchanged (NoPE)
    R4_S_OR_B32          40, 22, 23
    R4_S_CMP_EQ_U32      40, R_IMM(0)
    R4_S_CBRANCH_SCC1    .compute_freq
    R4_V_LSHLREV_B32_E32 8, R_IMM(2), 0
    R4_GLOBAL_LOAD_B32   8, 8, 22, 0
    R4_S_WAIT_LOADCNT    0
    R4_S_BRANCH          .angle
.compute_freq:
    R4_V_CVT_F32_U32_E32 8, R_VSRC(0)
    R4_V_MUL_F32_LIT     8, 0xBF3A0729, 8
    R4_V_EXP_F32_E32     8, R_VSRC(8)

.angle:
    R4_V_CVT_F32_U32_E32 9, 34                      ; (float)logical_pos
    R4_V_MUL_F32_E32     9, R_VSRC(9), 8
    ; Two-FMA Cody-Waite 2*pi range reduction (exact through 1M positions)
    R4_V_MUL_F32_E32     10, R_INV2PI, 9
    R4_V_RNDNE_F32_E32   10, R_VSRC(10)
    R4_S_MOV_B32_LIT     40, 0xC0C90FDB
    R4_S_MOV_B32_LIT     41, 0x343BBD2E
    R4_V_FMA_F32         9, R_VSRC(10), 40, R_VSRC(9)
    R4_V_FMA_F32         9, R_VSRC(10), 41, R_VSRC(9)
    R4_V_MUL_F32_E32     9, R_INV2PI, 9
    R4_V_COS_F32_E32     10, R_VSRC(9)
    R4_V_SIN_F32_E32     11, R_VSRC(9)

    R4_V_MUL_F32_E32     16, R_VSRC(2), 10
    R4_V_MUL_F32_E32     17, R_VSRC(3), 11
    R4_V_SUB_F32_E32     16, R_VSRC(16), 17         ; y[i]    = x0*cos - x1*sin
    R4_V_MUL_F32_E32     17, R_VSRC(2), 11
    R4_V_FMAC_F32_E32    17, R_VSRC(3), 10          ; y[i+32] = x0*sin + x1*cos

    BF16_STORE1          1, 16, 38, 0
    BF16_STORE1          1, 17, 38, 64
    BF16_STORE1          1, 4,  38, 128
    BF16_STORE1          1, 5,  38, 192
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
