; ============================================================================
; k_dspark_attn_4096.asm - B20 DSpark Non-Causal 4096-Window GQA Attention
;
; Computes exact non-causal sliding-window (W = 4096) GQA attention for M (7)
; draft query rows attending to:
;   1. Context KV ring buffer: positions kp in [max(0, q_pos - W + 1), ctx_len),
;      stored at slot = kp & ring_mask in k_ring / v_ring ([ring_size, n_kv, 128] BF16).
;   2. All M query KV rows: q_idx in [0, M) in k_q / v_q ([M, n_kv, 128] BF16),
;      bidirectional (no causal mask within the M-token draft block).
;
; Matches dspark_reference.py:
;   dist = q_pos - kp; valid iff dist < window (4096) and kp in ctx U query.
;   scale = 1 / sqrt(128) = 0x3DB504F3, online softmax in FP32, BF16 output.
;
; Kernarg (96 B):
;   +0x00: u64 out_ptr        (BF16 [M, n_q, 128])
;   +0x08: u64 q_ptr          (BF16 [M, n_q, 128])
;   +0x10: u64 k_ring_ptr     (BF16 [ring_size, n_kv, 128])
;   +0x18: u64 v_ring_ptr     (BF16 [ring_size, n_kv, 128])
;   +0x20: u64 k_q_ptr        (BF16 [M, n_kv, 128])
;   +0x28: u64 v_q_ptr        (BF16 [M, n_kv, 128])
;   +0x30: u32 M              (query block size, e.g. 7)
;   +0x34: u32 n_q            (Q heads/rank, e.g. 16)
;   +0x38: u32 n_kv           (KV heads/rank, e.g. 1)
;   +0x3C: u32 ctx_len        (accepted context length, >= 0)
;   +0x40: u32 query_start_pos(position of query row 0, typically ctx_len)
;   +0x44: u32 window         (sliding window size, 4096)
;   +0x48: u32 ring_mask      (ring_size - 1, 4095)
;   +0x4C: u32 reserved
;   +0x50: u64 reserved2
;
; Launch: block_x = 32 (1 wave = 32 lanes x 4 dims = 128 dims/head),
;   grid_x = M * n_q * 32, lds_bytes = 0, vgprs = 44
; ============================================================================
bits 64
%include "b17_common.inc"

%macro BF16_WIDEN4_INTO 2 ; dst_base (4 FP32), src_base (2 packed BF16)
    %assign %%i 3
    %rep 4
        dd 0x7e00e500 | (((%1)+%%i) << 17) | ((%%i & 1) << 7) | ((%2)+%%i/2)
        %assign %%i %%i-1
    %endrep
%endmacro

; Online-softmax update for one KV token (K in v[12:15], V in v[16:19])
; State: Q in v[2:5], O in v[6:9], m in v10, l in v11, scale in s51, log2e in s50
%macro DSPARK_GQA_STEP 0
    R4_V_MUL_F32_E32     20, R_VSRC(2), 12
    R4_V_FMAC_F32_E32    20, R_VSRC(3), 13
    R4_V_FMAC_F32_E32    20, R_VSRC(4), 14
    R4_V_FMAC_F32_E32    20, R_VSRC(5), 15
    R4_WAVE32_SUM_F32    20, 21
    R4_V_READFIRSTLANE_B32 52, 20
    R4_V_MOV_B32_E32     20, 52
    R4_V_MUL_F32_E32     20, 51, 20                 ; score = dot * (1/sqrt(128))
    R4_V_MAX_NUM_F32_E32 21, R_VSRC(10), 20         ; m_new = max(m, score)
    R4_V_SUB_F32_E32     22, R_VSRC(10), 21
    R4_V_MUL_F32_E32     22, 50, 22
    R4_V_EXP_F32_E32     22, R_VSRC(22)             ; alpha = exp(m - m_new)
    R4_V_SUB_F32_E32     23, R_VSRC(20), 21
    R4_V_MUL_F32_E32     23, 50, 23
    R4_V_EXP_F32_E32     23, R_VSRC(23)             ; p = exp(score - m_new)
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
%endmacro

GFX1250_KERNEL_DESC 256, 96, 0, 44, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid

    ; Load kernargs:
    ;   s[4:5]=out, s[6:7]=q, s[8:9]=k_ring, s[10:11]=v_ring
    ;   s[12:13]=k_q, s[14:15]=v_q
    ;   s16=M, s17=n_q, s18=n_kv, s19=ctx_len, s20=query_start_pos, s21=window, s22=ring_mask
    R4_S_LOAD_B256       4,  0, 0
    R4_S_LOAD_B256       12, 0, 32
    R4_S_LOAD_B256       20, 0, 64
    R4_S_WAIT_KMCNT      0

    ; tgid -> s24 = row (0..M-1), s25 = q_head (0..n_q-1)
    B17_UDIV_MOD         2, 17, 24, 25, 26, 2, 3
    R4_S_CMP_LT_U32      24, 16
    R4_S_CBRANCH_SCC1    .row_ok
    R4_S_ENDPGM
.row_ok:

    ; kv_head (s26) = (q_head * n_kv) / n_q  (exact for GQA group = n_q / n_kv)
    R4_S_MUL_I32         27, 25, 18
    B17_UDIV_MOD         27, 17, 26, 28, 29, 2, 3   ; s26 = kv_head

    ; Lane byte offset for 4 contiguous BF16 elements (8 bytes per lane, 32 lanes = 256 B)
    R4_V_LSHLREV_B32_E32 1, R_IMM(3), 0             ; v1 = lane * 8 B

    ; Load Q[row, q_head] -> v[2:5] (FP32)
    R4_S_MUL_I32         27, 24, 17
    R4_S_ADD_CO_U32      27, 27, 25                 ; linear q head idx
    R4_S_MOV_B32_LIT     28, 256
    B17_ADD_MUL_U64      6, 27, 28, 29, 30
    B17_ADD_MUL_U64      4, 27, 28, 29, 30          ; advance out ptr too
    BF16_LOAD4           2, 1, 6, 0
    R4_S_WAIT_LOADCNT    0
    BF16_WIDEN4          2

    ; Advance k_ring, v_ring, k_q, v_q base pointers by kv_head * 256
    R4_S_LSHL_B32        29, 26, R_IMM(8)           ; kv_head * 256 B
    B17_ADD_U64_U32      8,  29
    B17_ADD_U64_U32      10, 29
    B17_ADD_U64_U32      12, 29
    B17_ADD_U64_U32      14, 29

    ; Token stride in bytes: s30 = n_kv * 256
    R4_S_LSHL_B32        30, 18, R_IMM(8)

    ; Online softmax state init: O=0 (v[6:9]), m=-1e30 (v10), l=0 (v11)
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_V_MOV_B32_E32     7, R_IMM(0)
    R4_V_MOV_B32_E32     8, R_IMM(0)
    R4_V_MOV_B32_E32     9, R_IMM(0)
    R4_V_MOV_B32_LIT     10, 0xF149F2CA             ; -1e30f
    R4_V_MOV_B32_E32     11, R_IMM(0)
    R4_S_MOV_B32_LIT     50, 0x3FB8AA3B             ; log2(e)
    R4_S_MOV_B32_LIT     51, 0x3DB504F3             ; 1 / sqrt(128)

    ; Compute context range [ctx_start, ctx_len):
    ;   q_pos = query_start_pos + row
    ;   ctx_start = (q_pos >= window) ? (q_pos - window + 1) : 0
    R4_S_ADD_CO_U32      31, 20, 24                 ; s31 = q_pos
    R4_S_MOV_B32         32, R_IMM(0)               ; s32 = ctx_start = 0
    R4_S_CMP_GE_U32      31, 21
    R4_S_CBRANCH_SCC0    .ctx_start_ok
    R4_S_SUB_CO_U32      32, 31, 21
    R4_S_ADD_CO_U32      32, 32, R_IMM(1)           ; q_pos - window + 1
.ctx_start_ok:

    ; Phase 1: Context ring tokens kp in [s32 .. s19)
    ; Process in 4-token pipelined batches (8 global_load_b64 -> v[24:39]) then 1-token tail
.ctx_batch4:
    R4_S_ADD_CO_U32      33, 32, R_IMM(4)
    R4_S_CMP_GE_U32      19, 33
    R4_S_CBRANCH_SCC0    .ctx_tail

    ; Issue 4 K/V loads from ring slots (s32+t) & ring_mask
    %assign t 0
    %rep 4
        R4_S_ADD_CO_U32  34, 32, R_IMM(t)
        R4_S_AND_B32     34, 34, 22                 ; slot = (kp + t) & ring_mask
        R4_S_MUL_I32     35, 34, 30                 ; slot * n_kv * 256
        R4_V_ADD_NC_U32_E32 40, 35, 1
        BF16_LOAD4       (24 + 4*t), 40, 8,  0      ; K_t -> v[24+4t : 25+4t]
        BF16_LOAD4       (26 + 4*t), 40, 10, 0      ; V_t -> v[26+4t : 27+4t]
        %assign t t+1
    %endrep

    %assign t 0
    %rep 4
        R4_S_WAIT_LOADCNT (6 - 2*t)
        BF16_WIDEN4_INTO 12, (24 + 4*t)
        BF16_WIDEN4_INTO 16, (26 + 4*t)
        DSPARK_GQA_STEP
        %assign t t+1
    %endrep

    R4_S_ADD_CO_U32      32, 32, R_IMM(4)
    R4_S_BRANCH          .ctx_batch4

.ctx_tail:
    R4_S_CMP_LT_U32      32, 19
    R4_S_CBRANCH_SCC0    .phase_query
    R4_S_AND_B32         34, 32, 22
    R4_S_MUL_I32         35, 34, 30
    R4_V_ADD_NC_U32_E32  40, 35, 1
    BF16_LOAD4           12, 40, 8,  0
    BF16_LOAD4           16, 40, 10, 0
    R4_S_WAIT_LOADCNT    0
    BF16_WIDEN4          12
    BF16_WIDEN4          16
    DSPARK_GQA_STEP
    R4_S_ADD_CO_U32      32, 32, R_IMM(1)
    R4_S_BRANCH          .ctx_tail

.phase_query:
    ; Phase 2: Bidirectional query KV tokens q_idx in [0 .. M)
    R4_S_MOV_B32         32, R_IMM(0)
.q_lp:
    R4_S_CMP_LT_U32      32, 16
    R4_S_CBRANCH_SCC0    .done_attn
    R4_S_MUL_I32         35, 32, 30
    R4_V_ADD_NC_U32_E32  40, 35, 1
    BF16_LOAD4           12, 40, 12, 0
    BF16_LOAD4           16, 40, 14, 0
    R4_S_WAIT_LOADCNT    0
    BF16_WIDEN4          12
    BF16_WIDEN4          16
    DSPARK_GQA_STEP
    R4_S_ADD_CO_U32      32, 32, R_IMM(1)
    R4_S_BRANCH          .q_lp

.done_attn:
    ; Normalize O /= l and store 4 BF16 per lane -> out[row, q_head]
    R4_V_RCP_F32_E32     11, R_VSRC(11)
    R4_V_MUL_F32_E32     6, R_VSRC(6), 11
    R4_V_MUL_F32_E32     7, R_VSRC(7), 11
    R4_V_MUL_F32_E32     8, R_VSRC(8), 11
    R4_V_MUL_F32_E32     9, R_VSRC(9), 11
    BF16_STORE4          1, 6, 4
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
