; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; k_q38_attn_ops.asm - RDNA4 (gfx1201, auto-translates to gfx1151)
; Qwen3.8-Flash-Next Full Attention + QSA Indexer + YaRN RoPE Kernels
;   - 24 Q / 2 KV heads, head_dim=256, rope_dim=64 (YaRN 4x, mscale=1.1386294)
;   - QSA Indexer: 4 idx Q / 1 idx K x 128, ratio=4, budget=2048 (top 512 blocks)
;   - KV cache & pooled idx K stored in lane-strided packed BF16x2
;   - Gated attention output: attn_out = sdpa(Q, K, V) * sigmoid(gate)
;
; Uniform Kernarg (96B):
;   +0x00..0x38: u64 p0..p7
;   +0x40: u32 B, +0x44: u32 pos0, +0x48: u32 max_seq, +0x4C: u32 mode (0..4)
;   +0x50: u32 param0 (score_stride), +0x54: u32 param1 (nv_max), +0x58: u64 p8 (inv_freq_turns[32])
;
; Modes:
;   0: qk_norm_yarn_rope_store (block=32, grid=B*26*32, lds=0)
;      p0=q_out, p1=k_cache, p2=v_cache, p3=q_gate_in, p4=k_in, p5=v_in, p6=q_norm, p7=k_norm, p8=inv_freq
;   1: idx_qk_norm_rope_pool   (block=32, grid=B*5*32, lds=0)
;      p0=idx_q_out, p1=idx_k_raw, p2=idx_k_pooled, p3=idx_qk_in, p4=idx_q_norm, p5=idx_k_norm, p8=inv_freq
;   2: qsa_score_blocks        (block=128, grid=B*ceil(nv_max/128)*128, lds=0)
;      p0=scores, p1=idx_q_out, p2=idx_k_pooled
;   3: qsa_topk512             (block=256, grid=B*256, lds=4096)
;      p0=sel_blocks, p1=scores
;   4: gqa_qsa_attn_gate       (block=256, grid=B*24*256, lds=8704)
;      8-wave Split-KV per (b, qh) with exact LDS online-softmax merge
;      p0=attn_out, p1=q_out, p2=q_gate_in, p3=k_cache, p4=v_cache, p5=sel_blocks
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "stq_isa.inc"

RDNA4_KERNEL_DESC 256, 96, 8704, 48, 0, 0x80
times (256 - 64) db 0

; Wave32 sum butterfly of VGPR %1 using scratch %2, %3, v1=lane
%macro W32_SUM 3
%assign _x 1
%rep 5
    R4_V_XOR_B32_E32     %2, R_IMM(_x), 1
    R4_V_LSHLREV_B32_E32 %2, R_IMM(2), %2
    R4_DS_BPERMUTE_B32   %3, %2, %1
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     %1, R_VSRC(%1), %3
%assign _x (_x * 2)
%endrep
%endmacro

; Pack 2 f32s (%1=lo, %2=hi) -> BF16x2 in %3 (RNE rounding, scratch %4)
%macro PACK_BF16X2 4
    R4_V_LSHRREV_B32_E32 %4, R_IMM(16), %1
    R4_V_AND_B32_E32     %4, R_IMM(1), %4
    R4_V_ADD_NC_U32_E32  %4, 46, %4                 ; + 0x7FFF + lsb
    R4_V_ADD_NC_U32_E32  %3, R_VSRC(%1), %4
    R4_V_LSHRREV_B32_E32 %3, R_IMM(16), %3          ; lo bf16 in bits 0..15

    R4_V_LSHRREV_B32_E32 %4, R_IMM(16), %2
    R4_V_AND_B32_E32     %4, R_IMM(1), %4
    R4_V_ADD_NC_U32_E32  %4, 46, %4
    R4_V_ADD_NC_U32_E32  %4, R_VSRC(%2), %4
    R4_V_AND_B32_E32     %4, 47, %4                 ; hi bf16 in bits 16..31
    R4_V_OR_B32_E32      %3, R_VSRC(%3), %4
%endmacro

; YaRN RoPE rotate (%1=x0, %2=x1) with turns in %3, mscale in s45; scratch %4=cos, %5=sin, %6=tmp
%macro YARN_ROPE_PAIR 6
    R4_V_COS_F32_E32     %4, R_VSRC(%3)
    R4_V_SIN_F32_E32     %5, R_VSRC(%3)
    R4_V_MUL_F32_E32     %4, 45, %4                 ; cos * mscale
    R4_V_MUL_F32_E32     %5, 45, %5                 ; sin * mscale
    R4_V_MUL_F32_E32     %6, R_VSRC(%1), %4         ; x0*c
    R4_V_MUL_F32_E32     %3, R_VSRC(%2), %5         ; x1*s
    R4_V_SUB_F32_E32     %6, R_VSRC(%6), %3         ; new_x0 = x0*c - x1*s
    R4_V_MUL_F32_E32     %1, R_VSRC(%1), %5         ; x0*s
    R4_V_FMAC_F32_E32    %1, R_VSRC(%2), %4         ; new_x1 = x0*s + x1*c
    R4_V_MOV_B32_E32     %2, R_VSRC(%1)
    R4_V_MOV_B32_E32     %1, R_VSRC(%6)
%endmacro

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=p0, s[6:7]=p1, s[8:9]=p2, s[10:11]=p3
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=p4, s[14:15]=p5, s[16:17]=p6, s[18:19]=p7
    R4_S_LOAD_B256       20, 0, 64                  ; s20=B, s21=pos0, s22=max_seq, s23=mode, s24=param0, s25=param1, s[26:27]=p8
    R4_S_WAIT_KMCNT      0

    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; v1 = lane (0..31)
    R4_S_MOV_B32_LIT     45, 0x3F91BE9C             ; mscale = 1.1386294f
    R4_S_MOV_B32_LIT     46, 0x00007FFF             ; BF16 RNE round bias
    R4_S_MOV_B32_LIT     47, 0xFFFF0000             ; BF16 hi mask

    R4_S_CMP_EQ_U32      23, R_IMM(0)
    R4_S_CBRANCH_SCC1    .mode0_qk_rope
    R4_S_CMP_EQ_U32      23, R_IMM(1)
    R4_S_CBRANCH_SCC1    .mode1_idx_pool
    R4_S_CMP_EQ_U32      23, R_IMM(2)
    R4_S_CBRANCH_SCC1    .mode2_qsa_score
    R4_S_CMP_EQ_U32      23, R_IMM(3)
    R4_S_CBRANCH_SCC1    .mode3_qsa_topk
    R4_S_CMP_EQ_U32      23, R_IMM(4)
    R4_S_CBRANCH_SCC1    .mode4_gqa_attn
    R4_S_BRANCH          .done

; ============================================================================
; mode 0: qk_norm_yarn_rope_store (block=32, grid=B*26*32)
; ============================================================================
.mode0_qk_rope:
    ; b = tgid / 26, h_slot = tgid % 26
    R4_S_MOV_B32         28, R_IMM(0)               ; b
    R4_S_MOV_B32         29, 2                      ; h_slot
.m0_div:
    R4_S_CMP_LT_U32      29, R_IMM(26)
    R4_S_CBRANCH_SCC1    .m0_div_done
    R4_S_SUB_CO_U32      29, 29, R_IMM(26)
    R4_S_ADD_CO_U32      28, 28, R_IMM(1)
    R4_S_BRANCH          .m0_div
.m0_div_done:

    R4_S_ADD_CO_U32      30, 21, 28                 ; pos = pos0 + b
    R4_V_CVT_F32_U32_E32 2, 30                      ; v2 = f32(pos)
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 1             ; v3 = lane * 4
    R4_GLOBAL_LOAD_B32   4, 3, 26, 0                ; v4 = inv_freq_turns[lane]
    R4_S_WAIT_LOADCNT    0
    R4_V_MUL_F32_E32     4, R_VSRC(2), 4            ; v4 = turns = pos * inv_freq_turns[lane]

    R4_S_CMP_LT_U32      29, R_IMM(24)
    R4_S_CBRANCH_SCC0    .m0_kv_head

    ; --- Q head (h = s29 in 0..23) ---
    ; src = q_gate_in + b * 49152 + h * 2048  (24 * 512 * 4 = 49152; 512 * 4 = 2048)
    R4_S_MOV_B32_LIT     31, 49152
    R4_S_MUL_I32         32, 28, 31
    R4_S_MUL_HI_U32      33, 28, 31
    R4_S_LSHL_B32        34, 29, R_IMM(11)          ; h * 2048
    R4_S_ADD_CO_U32      32, 32, 34
    R4_S_ADD_CO_CI_U32   33, 33, R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 32
    R4_S_ADD_CO_CI_U32   11, 11, 33                 ; s[10:11] = q_in[b, h]

    ; Load 8 dims: l + k*32 (offsets 0, 128, 256, 384, 512, 640, 768, 896)
    ; and 8 norm weights q_norm_bf16[l + k*32] (u16 offsets 0, 64, 128, 192, 256, 320, 384, 448)
    R4_V_LSHLREV_B32_E32 5, R_IMM(1), 1             ; v5 = lane * 2
%assign _k 0
%rep 8
    R4_GLOBAL_LOAD_B32   (8 + _k),  3, 10, (_k * 128)
    R4_GLOBAL_LOAD_U16   (16 + _k), 5, 16, (_k * 64)
%assign _k (_k + 1)
%endrep
    R4_S_WAIT_LOADCNT    0

    ; Sum of squares -> RMSNorm
    R4_V_MOV_B32_E32     24, R_IMM(0)
%assign _k 0
%rep 8
    R4_V_FMAC_F32_E32    24, R_VSRC(8 + _k), (8 + _k)
%assign _k (_k + 1)
%endrep
    W32_SUM              24, 25, 26
    R4_V_MUL_F32_LIT     24, 0x3B800000, 24         ; * (1/256 = 0.00390625f)
    R4_V_ADD_F32_LIT     24, 0x358637BD, 24         ; + 1e-6f
    R4_V_RSQ_F32_E32     24, R_VSRC(24)
%assign _k 0
%rep 8
    R4_V_LSHLREV_B32_E32 (16 + _k), R_IMM(16), (16 + _k)
    R4_V_MUL_F32_E32     (8 + _k), R_VSRC(8 + _k), 24
    R4_V_MUL_F32_E32     (8 + _k), R_VSRC(8 + _k), (16 + _k)
%assign _k (_k + 1)
%endrep

    ; YaRN RoPE on (v8, v9) = dims (l, l+32) + mscale
    YARN_ROPE_PAIR       8, 9, 4, 25, 26, 27

    ; Store Q_out[b, h, 0..255] in lane-strided layout (exact same offsets 0..896)
    R4_S_MOV_B32_LIT     31, 24576                  ; 24 * 256 * 4
    R4_S_MUL_I32         32, 28, 31
    R4_S_MUL_HI_U32      33, 28, 31
    R4_S_LSHL_B32        34, 29, R_IMM(10)          ; h * 1024
    R4_S_ADD_CO_U32      32, 32, 34
    R4_S_ADD_CO_CI_U32   33, 33, R_IMM(0)
    R4_S_ADD_CO_U32      4, 4, 32
    R4_S_ADD_CO_CI_U32   5, 5, 33
%assign _k 0
%rep 8
    R4_GLOBAL_STORE_B32  3, (8 + _k), 4, (_k * 128)
%assign _k (_k + 1)
%endrep
    R4_S_BRANCH          .done

    ; --- KV head (kh = s29 - 24 in 0..1) ---
.m0_kv_head:
    R4_S_SUB_CO_U32      29, 29, R_IMM(24)          ; kh (0..1)
    ; k_in[b, kh] / v_in[b, kh]: stride = 2 * 256 * 4 = 2048 B/tok, 1024 B/head
    R4_S_LSHL_B32        32, 28, R_IMM(11)          ; b * 2048
    R4_S_LSHL_B32        34, 29, R_IMM(10)          ; kh * 1024
    R4_S_ADD_CO_U32      32, 32, 34
    R4_S_ADD_CO_U32      12, 12, 32
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)           ; k_in[b, kh]
    R4_S_ADD_CO_U32      14, 14, 32
    R4_S_ADD_CO_CI_U32   15, 15, R_IMM(0)           ; v_in[b, kh]

    R4_V_LSHLREV_B32_E32 5, R_IMM(1), 1             ; lane * 2
%assign _k 0
%rep 8
    R4_GLOBAL_LOAD_B32   (8 + _k),  3, 12, (_k * 128)  ; K
    R4_GLOBAL_LOAD_U16   (16 + _k), 5, 18, (_k * 64)   ; k_norm
    R4_GLOBAL_LOAD_B32   (28 + _k), 3, 14, (_k * 128)  ; V
%assign _k (_k + 1)
%endrep
    R4_S_WAIT_LOADCNT    0

    ; K RMSNorm
    R4_V_MOV_B32_E32     24, R_IMM(0)
%assign _k 0
%rep 8
    R4_V_FMAC_F32_E32    24, R_VSRC(8 + _k), (8 + _k)
%assign _k (_k + 1)
%endrep
    W32_SUM              24, 25, 26
    R4_V_MUL_F32_LIT     24, 0x3B800000, 24
    R4_V_ADD_F32_LIT     24, 0x358637BD, 24
    R4_V_RSQ_F32_E32     24, R_VSRC(24)
%assign _k 0
%rep 8
    R4_V_LSHLREV_B32_E32 (16 + _k), R_IMM(16), (16 + _k)
    R4_V_MUL_F32_E32     (8 + _k), R_VSRC(8 + _k), 24
    R4_V_MUL_F32_E32     (8 + _k), R_VSRC(8 + _k), (16 + _k)
%assign _k (_k + 1)
%endrep

    ; YaRN RoPE on K (v8, v9) + mscale
    YARN_ROPE_PAIR       8, 9, 4, 25, 26, 27

    ; Pack K[8] -> 4 BF16x2 in v[16:19], V[8] -> 4 BF16x2 in v[20:23]
    PACK_BF16X2          8,  9,  16, 25
    PACK_BF16X2          10, 11, 17, 25
    PACK_BF16X2          12, 13, 18, 25
    PACK_BF16X2          14, 15, 19, 25
    PACK_BF16X2          28, 29, 20, 25
    PACK_BF16X2          30, 31, 21, 25
    PACK_BF16X2          32, 33, 22, 25
    PACK_BF16X2          34, 35, 23, 25

    ; Store to k_cache[kh, pos] and v_cache[kh, pos]: 512 bytes per (kh, pos)
    ; offset = (kh * max_seq + pos) * 512
    R4_S_MUL_I32         32, 29, 22
    R4_S_ADD_CO_U32      32, 32, 30                 ; kh * max_seq + pos
    R4_S_LSHL_B32        33, 32, R_IMM(9)           ; lo32 * 512
    R4_S_LSHR_B32        34, 32, R_IMM(23)          ; hi32
    R4_S_ADD_CO_U32      6, 6, 33
    R4_S_ADD_CO_CI_U32   7, 7, 34                   ; k_cache[kh, pos]
    R4_S_ADD_CO_U32      8, 8, 33
    R4_S_ADD_CO_CI_U32   9, 9, 34                   ; v_cache[kh, pos]

%assign _k 0
%rep 4
    R4_GLOBAL_STORE_B32  3, (16 + _k), 6, (_k * 128)
    R4_GLOBAL_STORE_B32  3, (20 + _k), 8, (_k * 128)
%assign _k (_k + 1)
%endrep
    R4_S_BRANCH          .done

; ============================================================================
; mode 1: idx_qk_norm_rope_pool (block=32, grid=B*5*32)
;   h_slot 0..3: idx_Q head (128 dims = 4 dims/lane) -> idx_q_norm + YaRN RoPE + mscale
;   h_slot 4   : idx_K (128 dims) -> store idx_k_raw[pos]; if (pos&3)==3 pool 4 rows ->
;                idx_k_norm + YaRN RoPE(blk*4) + mscale -> idx_k_pooled[blk] BF16x2
; ============================================================================
.mode1_idx_pool:
    ; b = tgid / 5, h_slot = tgid % 5
    R4_S_MOV_B32_LIT     31, 0xCCCCCCCD
    R4_S_MUL_HI_U32      28, 2, 31
    R4_S_LSHR_B32        28, 28, R_IMM(2)           ; b = tgid / 5
    R4_S_MUL_I32         29, 28, R_IMM(5)
    R4_S_SUB_CO_U32      29, 2, 29                  ; h_slot (0..4)

    R4_S_ADD_CO_U32      30, 21, 28                 ; pos = pos0 + b
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 1             ; lane * 4
    R4_V_LSHLREV_B32_E32 5, R_IMM(1), 1             ; lane * 2
    R4_GLOBAL_LOAD_B32   4, 3, 26, 0                ; inv_freq_turns[lane]
    R4_S_WAIT_LOADCNT    0

    ; idx_qk_in[b] offset = b * 2560 (640 * 4)
    R4_S_MOV_B32_LIT     31, 2560
    R4_S_MUL_I32         32, 28, 31
    R4_S_MUL_HI_U32      33, 28, 31
    R4_S_ADD_CO_U32      10, 10, 32
    R4_S_ADD_CO_CI_U32   11, 11, 33                 ; s[10:11] = idx_qk_in[b]

    R4_S_CMP_EQ_U32      29, R_IMM(4)
    R4_S_CBRANCH_SCC1    .m1_idx_k

    ; --- idx_Q head ih = s29 (0..3): offset = ih * 512 ---
    R4_S_LSHL_B32        34, 29, R_IMM(9)
    R4_S_ADD_CO_U32      10, 10, 34
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
%assign _k 0
%rep 4
    R4_GLOBAL_LOAD_B32   (8 + _k),  3, 10, (_k * 128)
    R4_GLOBAL_LOAD_U16   (16 + _k), 5, 12, (_k * 64)
%assign _k (_k + 1)
%endrep
    R4_S_WAIT_LOADCNT    0

    R4_V_MOV_B32_E32     24, R_IMM(0)
%assign _k 0
%rep 4
    R4_V_FMAC_F32_E32    24, R_VSRC(8 + _k), (8 + _k)
%assign _k (_k + 1)
%endrep
    W32_SUM              24, 25, 26
    R4_V_MUL_F32_LIT     24, 0x3C000000, 24         ; * (1/128)
    R4_V_ADD_F32_LIT     24, 0x358637BD, 24
    R4_V_RSQ_F32_E32     24, R_VSRC(24)
%assign _k 0
%rep 4
    R4_V_LSHLREV_B32_E32 (16 + _k), R_IMM(16), (16 + _k)
    R4_V_MUL_F32_E32     (8 + _k), R_VSRC(8 + _k), 24
    R4_V_MUL_F32_E32     (8 + _k), R_VSRC(8 + _k), (16 + _k)
%assign _k (_k + 1)
%endrep

    R4_V_CVT_F32_U32_E32 2, 30
    R4_V_MUL_F32_E32     4, R_VSRC(2), 4            ; turns(pos)
    YARN_ROPE_PAIR       8, 9, 4, 25, 26, 27

    ; Store idx_q_out[b, ih] (stride 2048 B/tok, 512 B/head)
    R4_S_LSHL_B32        32, 28, R_IMM(11)
    R4_S_ADD_CO_U32      32, 32, 34
    R4_S_ADD_CO_U32      4, 4, 32
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
%assign _k 0
%rep 4
    R4_GLOBAL_STORE_B32  3, (8 + _k), 4, (_k * 128)
%assign _k (_k + 1)
%endrep
    R4_S_BRANCH          .done

    ; --- idx_K (h_slot == 4, offset +2048 inside idx_qk_in[b]) ---
.m1_idx_k:
    R4_S_MOV_B32_LIT     34, 2048
    R4_S_ADD_CO_U32      10, 10, 34
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)           ; idx_K_in[b]
%assign _k 0
%rep 4
    R4_GLOBAL_LOAD_B32   (8 + _k), 3, 10, (_k * 128)
%assign _k (_k + 1)
%endrep
    R4_S_WAIT_LOADCNT    0

    ; Write raw idx_K into idx_k_raw[pos] (512 bytes/pos)
    R4_S_LSHL_B32        32, 30, R_IMM(9)
    R4_S_LSHR_B32        33, 30, R_IMM(23)
    R4_S_ADD_CO_U32      34, 6, 32
    R4_S_ADD_CO_CI_U32   35, 7, 33
%assign _k 0
%rep 4
    R4_GLOBAL_STORE_B32  3, (8 + _k), 34, (_k * 128)
%assign _k (_k + 1)
%endrep

    ; Check if pos completes a 4-token block: (pos & 3) == 3
    R4_S_AND_B32         36, 30, R_IMM(3)
    R4_S_CMP_EQ_U32      36, R_IMM(3)
    R4_S_CBRANCH_SCC0    .done

    ; Sum the other 3 tokens t_prev = pos-3, pos-2, pos-1 (from idx_qk_in if >= pos0, else idx_k_raw)
    ; Currently v[8:11] holds token pos (= pos-0). Loop d = 1..3:
    R4_S_MOV_B32         37, R_IMM(1)               ; d = 1..3
.m1_pool_lp:
    R4_S_SUB_CO_U32      38, 30, 37                 ; tp = pos - d
    R4_S_CMP_LT_U32      38, 21                     ; tp < pos0?
    R4_S_CBRANCH_SCC1    .m1_from_raw
    ; Read from idx_qk_in[tp - pos0] + 2048 = s[10:11] - d * 2560
    R4_S_MOV_B32_LIT     39, 2560
    R4_S_MUL_I32         40, 37, 39
    R4_S_SUB_CO_U32      34, 10, 40
    R4_S_MOV_B32         35, 11
    R4_S_CMP_LT_U32      10, 40
    R4_S_CBRANCH_SCC0    .m1_ld_tp
    R4_S_SUB_CO_U32      35, 35, R_IMM(1)
    R4_S_BRANCH          .m1_ld_tp
.m1_from_raw:
    R4_S_LSHL_B32        32, 38, R_IMM(9)
    R4_S_LSHR_B32        33, 38, R_IMM(23)
    R4_S_ADD_CO_U32      34, 6, 32
    R4_S_ADD_CO_CI_U32   35, 7, 33
.m1_ld_tp:
%assign _k 0
%rep 4
    R4_GLOBAL_LOAD_B32   (12 + _k), 3, 34, (_k * 128)
%assign _k (_k + 1)
%endrep
    R4_S_WAIT_LOADCNT    0
%assign _k 0
%rep 4
    R4_V_ADD_F32_E32     (8 + _k), R_VSRC(8 + _k), (12 + _k)
%assign _k (_k + 1)
%endrep
    R4_S_ADD_CO_U32      37, 37, R_IMM(1)
    R4_S_CMP_LT_U32      37, R_IMM(4)
    R4_S_CBRANCH_SCC1    .m1_pool_lp

    ; Mean (* 0.25f) -> RMSNorm with idx_k_norm (p5 = s[14:15]) -> YaRN RoPE at blk*4 + mscale
    R4_V_MUL_F32_LIT     8,  0x3E800000, 8
    R4_V_MUL_F32_LIT     9,  0x3E800000, 9
    R4_V_MUL_F32_LIT     10, 0x3E800000, 10
    R4_V_MUL_F32_LIT     11, 0x3E800000, 11
%assign _k 0
%rep 4
    R4_GLOBAL_LOAD_U16   (16 + _k), 5, 14, (_k * 64)
%assign _k (_k + 1)
%endrep
    R4_S_WAIT_LOADCNT    0

    R4_V_MOV_B32_E32     24, R_IMM(0)
%assign _k 0
%rep 4
    R4_V_FMAC_F32_E32    24, R_VSRC(8 + _k), (8 + _k)
%assign _k (_k + 1)
%endrep
    W32_SUM              24, 25, 26
    R4_V_MUL_F32_LIT     24, 0x3C000000, 24
    R4_V_ADD_F32_LIT     24, 0x358637BD, 24
    R4_V_RSQ_F32_E32     24, R_VSRC(24)
%assign _k 0
%rep 4
    R4_V_LSHLREV_B32_E32 (16 + _k), R_IMM(16), (16 + _k)
    R4_V_MUL_F32_E32     (8 + _k), R_VSRC(8 + _k), 24
    R4_V_MUL_F32_E32     (8 + _k), R_VSRC(8 + _k), (16 + _k)
%assign _k (_k + 1)
%endrep

    ; Block start position = pos & ~3 = blk * 4
    R4_S_SUB_CO_U32      38, 30, R_IMM(3)
    R4_V_CVT_F32_U32_E32 2, 38
    R4_V_MUL_F32_E32     4, R_VSRC(2), 4
    YARN_ROPE_PAIR       8, 9, 4, 25, 26, 27

    ; Pack -> 2 BF16x2 dwords and store into idx_k_pooled[blk] (256 bytes/blk)
    PACK_BF16X2          8,  9,  16, 25
    PACK_BF16X2          10, 11, 17, 25
    R4_S_LSHR_B32        38, 30, R_IMM(2)           ; blk = pos >> 2
    R4_S_LSHL_B32        32, 38, R_IMM(8)           ; blk * 256
    R4_S_LSHR_B32        33, 38, R_IMM(24)
    R4_S_ADD_CO_U32      8, 8, 32
    R4_S_ADD_CO_CI_U32   9, 9, 33
    R4_GLOBAL_STORE_B32  3, 16, 8, 0
    R4_GLOBAL_STORE_B32  3, 17, 8, 128
    R4_S_BRANCH          .done

; ============================================================================
; mode 2: qsa_score_blocks (block=128, grid = B * ceil(nv_max/128) * 128)
;   Each thread scores 1 pooled block blk against 4 idx_Q heads of token b.
;   score = sum_{h=0..3} max(dot(idx_q[b,h], pooled[blk]), 0) * (1/sqrt(128))
; ============================================================================
.mode2_qsa_score:
    ; n_wgs_per_tok = (nv_max + 127) >> 7
    R4_S_MOV_B32_LIT     28, 127
    R4_S_ADD_CO_U32      28, 25, 28
    R4_S_LSHR_B32        28, 28, R_IMM(7)
    R4_S_MOV_B32         29, R_IMM(0)               ; b
    R4_S_MOV_B32         30, 2                      ; blk_wg
.m2_div:
    R4_S_CMP_LT_U32      30, 28
    R4_S_CBRANCH_SCC1    .m2_div_done
    R4_S_SUB_CO_U32      30, 30, 28
    R4_S_ADD_CO_U32      29, 29, R_IMM(1)
    R4_S_BRANCH          .m2_div
.m2_div_done:

    R4_S_LSHL_B32        31, 30, R_IMM(7)           ; blk_wg * 128
    R4_V_ADD_NC_U32_E32  2, 31, 0                   ; v2 = blk
    R4_V_CMP_GT_U32_E32  25, 2                      ; nv_max > blk?
    R4_S_AND_SAVEEXEC_B32 32, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done

    ; Valid blocks for token b: nv_b = (pos0 + b + 1) >> 2
    R4_S_ADD_CO_U32      33, 21, 29
    R4_S_ADD_CO_U32      33, 33, R_IMM(1)
    R4_S_LSHR_B32        33, 33, R_IMM(2)           ; s33 = nv_b

    ; Base ptr to idx_q[b] = p1 + b * 2048
    R4_S_LSHL_B32        34, 29, R_IMM(11)
    R4_S_ADD_CO_U32      6, 6, 34
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)

    ; Base ptr to scores[b] = p0 + b * score_stride * 4
    R4_S_MUL_I32         34, 29, 24
    R4_S_LSHL_B32        34, 34, R_IMM(2)
    R4_S_ADD_CO_U32      4, 4, 34
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)

    ; Default score = -inf for blk >= nv_b
    R4_V_MOV_B32_LIT     10, 0xFF800000             ; -inf
    R4_V_CMP_GT_U32_E32  33, 2                      ; nv_b > blk?
    R4_S_AND_SAVEEXEC_B32 35, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m2_store

    ; Compute 4 head dot products over 32 lane-strided groups (each group has 4 dims = 2 BF16x2 dwords)
    ; pooled[blk] is at p2 + blk * 256: dword[0..31] = {l, l+32}, dword[32..63] = {l+64, l+96}
    R4_V_MOV_B32_E32     11, R_IMM(0)               ; h0
    R4_V_MOV_B32_E32     12, R_IMM(0)               ; h1
    R4_V_MOV_B32_E32     13, R_IMM(0)               ; h2
    R4_V_MOV_B32_E32     14, R_IMM(0)               ; h3
    R4_V_LSHLREV_B32_E32 3, R_IMM(8), 2             ; v3 = blk * 256 (byte off in pooled)
    R4_S_MOV_B32         36, R_IMM(0)               ; l = 0..31 (offset = l*4)
    R4_S_MOV_B32_LIT     44, 128                    ; loop bound
.m2_dim_lp:
    R4_GLOBAL_LOAD_B32   16, 3, 8, 0                ; k_pk0 = {l, l+32}
    R4_GLOBAL_LOAD_B32   17, 3, 8, 128              ; k_pk1 = {l+64, l+96}
    ; Scalar load idx_q[b, h, l + k*32] for h=0..3 (uniform across WG, even pair s[38:39])
    R4_S_ADD_CO_U32      38, 6, 36
    R4_S_ADD_CO_CI_U32   39, 7, R_IMM(0)
    R4_S_LOAD_B32        40, 38, 0                  ; h0 l
    R4_S_LOAD_B32        41, 38, 128                ; h0 l+32
    R4_S_LOAD_B32        42, 38, 256                ; h0 l+64
    R4_S_LOAD_B32        43, 38, 384                ; h0 l+96
    R4_S_WAIT_LOADCNT    0
    R4_S_WAIT_KMCNT      0
    ; Unpack k0..k3 in v20..v23
    R4_V_LSHLREV_B32_E32 20, R_IMM(16), 16
    R4_V_AND_B32_E32     21, 47, 16
    R4_V_LSHLREV_B32_E32 22, R_IMM(16), 17
    R4_V_AND_B32_E32     23, 47, 17
    R4_V_FMAC_F32_E32    11, 40, 20
    R4_V_FMAC_F32_E32    11, 41, 21
    R4_V_FMAC_F32_E32    11, 42, 22
    R4_V_FMAC_F32_E32    11, 43, 23

    R4_S_LOAD_B32        40, 38, 512                ; h1
    R4_S_LOAD_B32        41, 38, 640
    R4_S_LOAD_B32        42, 38, 768
    R4_S_LOAD_B32        43, 38, 896
    R4_S_WAIT_KMCNT      0
    R4_V_FMAC_F32_E32    12, 40, 20
    R4_V_FMAC_F32_E32    12, 41, 21
    R4_V_FMAC_F32_E32    12, 42, 22
    R4_V_FMAC_F32_E32    12, 43, 23

    R4_S_LOAD_B32        40, 38, 1024               ; h2
    R4_S_LOAD_B32        41, 38, 1152
    R4_S_LOAD_B32        42, 38, 1280
    R4_S_LOAD_B32        43, 38, 1408
    R4_S_WAIT_KMCNT      0
    R4_V_FMAC_F32_E32    13, 40, 20
    R4_V_FMAC_F32_E32    13, 41, 21
    R4_V_FMAC_F32_E32    13, 42, 22
    R4_V_FMAC_F32_E32    13, 43, 23

    R4_S_LOAD_B32        40, 38, 1536               ; h3
    R4_S_LOAD_B32        41, 38, 1664
    R4_S_LOAD_B32        42, 38, 1792
    R4_S_LOAD_B32        43, 38, 1920
    R4_S_WAIT_KMCNT      0
    R4_V_FMAC_F32_E32    14, 40, 20
    R4_V_FMAC_F32_E32    14, 41, 21
    R4_V_FMAC_F32_E32    14, 42, 22
    R4_V_FMAC_F32_E32    14, 43, 23

    R4_V_ADD_NC_U32_E32  3, R_IMM(4), 3
    R4_S_ADD_CO_U32      36, 36, R_IMM(4)
    R4_S_CMP_LT_U32      36, 44
    R4_S_CBRANCH_SCC1    .m2_dim_lp

    ; ReLU + sum over 4 heads * (1/sqrt(128))
    R4_V_MAX_NUM_F32_E32 11, R_IMM(0), 11
    R4_V_MAX_NUM_F32_E32 12, R_IMM(0), 12
    R4_V_MAX_NUM_F32_E32 13, R_IMM(0), 13
    R4_V_MAX_NUM_F32_E32 14, R_IMM(0), 14
    R4_V_ADD_F32_E32     10, R_VSRC(11), 12
    R4_V_ADD_F32_E32     10, R_VSRC(10), 13
    R4_V_ADD_F32_E32     10, R_VSRC(10), 14
    R4_V_MUL_F32_LIT     10, 0x3DB504F3, 10         ; * 1/sqrt(128)

.m2_store:
    R4_S_MOV_B32         S_EXEC_LO, 35
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 2             ; blk * 4
    R4_GLOBAL_STORE_B32  3, 10, 4, 0
    R4_S_BRANCH          .done

; ============================================================================
; mode 3: qsa_topk512 (block=256, grid=B*256, lds=4096)
;   Exact 4-pass 8-bit MSD radix select on f32 monotone ordinal -> top 512 blocks
;   written ascending to sel_blocks[b, 0..511].
;   LDS layout: +0x000: hist[256] u32 (1024 B), +0x400: scratch[256] u32 (1024 B)
; ============================================================================
.mode3_qsa_topk:
    ; b = tgid (s2), nv_b = (pos0 + b + 1) >> 2
    R4_S_ADD_CO_U32      28, 21, 2
    R4_S_ADD_CO_U32      28, 28, R_IMM(1)
    R4_S_LSHR_B32        28, 28, R_IMM(2)           ; s28 = nv_b

    ; sel_blocks[b] = p0 + b * 2048; scores[b] = p1 + b * score_stride * 4
    R4_S_LSHL_B32        29, 2, R_IMM(11)
    R4_S_ADD_CO_U32      4, 4, 29
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_S_MUL_I32         29, 2, 24
    R4_S_LSHL_B32        29, 29, R_IMM(2)
    R4_S_ADD_CO_U32      6, 6, 29
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)

    R4_S_MOV_B32_LIT     30, 512
    R4_S_CMP_LT_U32      30, 28                     ; 512 < nv_b?
    R4_S_CBRANCH_SCC0    .done                      ; dense path handles nv_b <= 512

    ; 4-pass 8-bit MSD radix select: prefix s31=0, mask s32=0, need s33=512, shift s34=24
    R4_S_MOV_B32         31, R_IMM(0)               ; prefix
    R4_S_MOV_B32         32, R_IMM(0)               ; prefix_mask
    R4_S_MOV_B32_LIT     33, 512                    ; need
    R4_S_MOV_B32         34, R_IMM(24)              ; shift = 24, 16, 8, 0
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 0             ; v2 = tid * 4
    R4_S_MOV_B32_LIT     35, 0x80000000
    R4_S_MOV_B32_LIT     36, 0xFFFFFFFF
    R4_S_MOV_B32_LIT     43, 255                    ; digit mask 0xFF
    R4_S_MOV_B32_LIT     48, 1024                   ; 256 * 4 bytes

.m3_pass:
    ; Parallel 256-thread histogram: thread tid owns digit d=tid, accumulates count in v14
    R4_V_MOV_B32_E32     14, R_IMM(0)               ; hist[tid] = 0
    R4_S_MOV_B32         42, R_IMM(0)               ; base = 0
    R4_S_MOV_B32_LIT     39, 256
.m3_scan:
    R4_V_ADD_NC_U32_E32  4, 42, 0                   ; idx = base + tid
    R4_V_MOV_B32_E32     8, 36                      ; digit = 0xFFFFFFFF (no match)
    R4_V_CMP_GT_U32_E32  28, 4
    R4_S_AND_SAVEEXEC_B32 37, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m3_scan_st
    R4_V_LSHLREV_B32_E32 5, R_IMM(2), 4
    R4_GLOBAL_LOAD_B32   6, 5, 6, 0                 ; f32 bits
    R4_S_WAIT_LOADCNT    0
    ; Monotone ordinal: if sign==1 -> ~bits, else bits ^ 0x80000000
    R4_V_ASHRREV_I32_E32 7, R_IMM(31), 6
    R4_V_OR_B32_E32      7, 35, 7                   ; 0xFFFFFFFF if neg else 0x80000000
    R4_V_XOR_B32_E32     6, R_VSRC(6), 7            ; v6 = ordinal
    ; Check (ordinal & prefix_mask) == prefix
    R4_V_AND_B32_E32     7, 32, 6
    R4_V_LSHRREV_B32_E32 9, 34, 6
    R4_V_AND_B32_E32     9, 43, 9
    R4_V_CMP_EQ_U32_E32  31, 7
    R4_V_CNDMASK_B32_E32 8, R_VSRC(8), 9            ; digit if match else 0xFFFFFFFF
.m3_scan_st:
    R4_S_MOV_B32         S_EXEC_LO, 37
    R4_DS_STORE_B32      2, 8, 0x400
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; All 256 threads count occurrences of their own digit (v0) across 256 LDS entries (4x unrolled broadcast)
    R4_S_MOV_B32         44, R_IMM(0)               ; byte_off = 0..1008 step 16
.m3_hist_lp:
    R4_V_MOV_B32_E32     11, 44
    R4_DS_LOAD_B32       20, 11, 0x400
    R4_DS_LOAD_B32       21, 11, 0x404
    R4_DS_LOAD_B32       22, 11, 0x408
    R4_DS_LOAD_B32       23, 11, 0x40C
    R4_S_WAIT_DSCNT      0
%assign _r 20
%rep 4
    R4_V_ADD_NC_U32_E32  15, R_IMM(1), 14
    R4_V_CMP_EQ_U32_E32  R_VSRC(0), _r
    R4_V_CNDMASK_B32_E32 14, R_VSRC(14), 15
%assign _r (_r + 1)
%endrep
    R4_S_ADD_CO_U32      44, 44, R_IMM(16)
    R4_S_CMP_LT_U32      44, 48
    R4_S_CBRANCH_SCC1    .m3_hist_lp

    R4_S_BARRIER
    R4_S_ADD_CO_U32      42, 42, 39
    R4_S_CMP_LT_U32      42, 28
    R4_S_CBRANCH_SCC1    .m3_scan

    ; Store completed hist[0..255] to LDS[0..1023]
    R4_DS_STORE_B32      2, 14, 0
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Thread 0 walks hist[255..0] to find winning bin d (where cum + hist[d] >= need)
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 37, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m3_bcast_bin
    R4_V_MOV_B32_LIT     10, 255                    ; d = 255
    R4_V_MOV_B32_E32     11, R_IMM(0)               ; cum = 0
    R4_V_MOV_B32_E32     12, 33                     ; need
.m3_walk:
    R4_V_LSHLREV_B32_E32 13, R_IMM(2), 10
    R4_DS_LOAD_B32       14, 13, 0                  ; cnt = hist[d]
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_NC_U32_E32  15, R_VSRC(11), 14         ; next_cum
    R4_V_CMP_GE_U32_E32  R_VSRC(15), 12             ; next_cum >= need?
    R4_S_CBRANCH_VCCNZ   .m3_found
    R4_V_MOV_B32_E32     11, R_VSRC(15)
    R4_V_ADD_NC_U32_E32  10, R_NEG(1), 10
    R4_S_BRANCH          .m3_walk
.m3_found:
    ; Store d -> LDS[0x400], new_need = need - cum -> LDS[0x404]
    R4_V_SUB_NC_U32_E32  12, R_VSRC(12), 11
    R4_V_MOV_B32_E32     13, R_IMM(0)
    R4_DS_STORE_B32      13, 10, 0x400
    R4_DS_STORE_B32      13, 12, 0x404
    R4_S_WAIT_DSCNT      0
.m3_bcast_bin:
    R4_S_MOV_B32         S_EXEC_LO, 37
    R4_S_BARRIER

    R4_V_MOV_B32_E32     13, R_IMM(0)
    R4_DS_LOAD_B32       10, 13, 0x400
    R4_DS_LOAD_B32       12, 13, 0x404
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 38, 10                   ; d
    R4_V_READFIRSTLANE_B32 33, 12                   ; need -= cum
    R4_S_BARRIER                                    ; ensure all waves read LDS[0x400..0x404] before next pass writes LDS[0x400]

    R4_S_LSHL_B32        38, 38, 34
    R4_S_OR_B32          31, 31, 38                 ; prefix |= d << shift
    R4_S_MOV_B32_LIT     39, 0xFF
    R4_S_LSHL_B32        39, 39, 34
    R4_S_OR_B32          32, 32, 39                 ; prefix_mask |= 0xFF << shift

    R4_S_CMP_EQ_U32      34, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m3_compact
    R4_S_SUB_CO_U32      34, 34, R_IMM(8)
    R4_S_BRANCH          .m3_pass

.m3_compact:
    ; Threshold ordinal T = s31, need_eq = s33.
    ; Compact ascending: thread 0 scans nv_b? No, parallel 256-wide chunks with LDS scan
    ; Even simpler & 100% deterministic ascending: 256 threads load chunk of 256 blocks,
    ; write flag (1 if ord>T, 2 if ord==T, 0 else) to LDS[0..255], thread 0 emits chunk
    R4_S_MOV_B32         40, R_IMM(0)               ; out_pos = 0
    R4_S_MOV_B32         41, 33                     ; eq_rem = need_eq
    R4_S_MOV_B32         42, R_IMM(0)               ; base = 0
    R4_S_MOV_B32_LIT     39, 256
.m3_chk:
    R4_V_ADD_NC_U32_E32  4, 42, 0                   ; blk = base + tid
    R4_V_MOV_B32_E32     8, R_IMM(0)                ; flag = 0
    R4_V_CMP_GT_U32_E32  28, 4
    R4_S_AND_SAVEEXEC_B32 37, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m3_chk_st
    R4_V_LSHLREV_B32_E32 5, R_IMM(2), 4
    R4_GLOBAL_LOAD_B32   6, 5, 6, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_ASHRREV_I32_E32 7, R_IMM(31), 6
    R4_V_OR_B32_E32      7, 35, 7
    R4_V_XOR_B32_E32     6, R_VSRC(6), 7            ; ordinal
    R4_V_MOV_B32_E32     9, R_IMM(1)
    R4_V_CMP_LT_U32_E32  31, 6                      ; T < ord -> flag = 1
    R4_V_CNDMASK_B32_E32 8, R_VSRC(8), 9
    R4_V_MOV_B32_E32     9, R_IMM(2)
    R4_V_CMP_EQ_U32_E32  31, 6                      ; T == ord -> flag = 2
    R4_V_CNDMASK_B32_E32 8, R_VSRC(8), 9
.m3_chk_st:
    R4_S_MOV_B32         S_EXEC_LO, 37
    R4_DS_STORE_B32      2, 8, 0
    ; Record per-wave nonzero mask at LDS[0x408 + wave*4] so lane 0 skips empty 32-blk waves
    R4_V_CMP_NE_U32_E32  R_IMM(0), 8
    R4_S_MOV_B32         44, S_VCC_LO
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 37, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m3_wmask_sk
    R4_V_LSHRREV_B32_E32 17, R_IMM(5), 0
    R4_V_LSHLREV_B32_E32 17, R_IMM(2), 17           ; wave * 4
    R4_V_MOV_B32_E32     18, 44
    R4_DS_STORE_B32      17, 18, 0x408
.m3_wmask_sk:
    R4_S_MOV_B32         S_EXEC_LO, 37
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Lane 0 emits matching blocks in ascending order, skipping empty 32-element waves
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 37, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m3_chk_next
    R4_V_MOV_B32_E32     11, 40                     ; out_pos
    R4_V_MOV_B32_E32     12, 41                     ; eq_rem
    R4_S_MOV_B32         44, R_IMM(0)               ; w = 0..7
.m3_emit_wlp:
    R4_V_MOV_B32_E32     17, 44
    R4_V_LSHLREV_B32_E32 17, R_IMM(2), 17
    R4_DS_LOAD_B32       18, 17, 0x408              ; wave_mask
    R4_S_WAIT_DSCNT      0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 18
    R4_S_CBRANCH_VCCNZ   .m3_emit_wnx               ; empty wave -> skip 32 items.
    R4_S_LSHL_B32        49, 44, R_IMM(5)           ; j0 = w * 32
    R4_V_MOV_B32_E32     10, 49                     ; j = j0..j0+31
    R4_S_ADD_CO_U32      49, 49, R_IMM(32)          ; j_end = j0 + 32
.m3_emit_lp:
    R4_V_LSHLREV_B32_E32 13, R_IMM(2), 10
    R4_DS_LOAD_B32       14, 13, 0                  ; flag
    R4_S_WAIT_DSCNT      0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 14
    R4_S_CBRANCH_VCCNZ   .m3_emit_nx
    R4_V_CMP_EQ_U32_E32  R_IMM(2), 14
    R4_S_CBRANCH_VCCZ    .m3_do_emit
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 12               ; eq_rem == 0?
    R4_S_CBRANCH_VCCNZ   .m3_emit_nx
    R4_V_ADD_NC_U32_E32  12, R_NEG(1), 12           ; eq_rem--
.m3_do_emit:
    R4_V_ADD_NC_U32_E32  15, 42, 10                 ; blk = base + j
    R4_V_LSHLREV_B32_E32 16, R_IMM(2), 11           ; out_pos * 4
    R4_GLOBAL_STORE_B32  16, 15, 4, 0
    R4_V_ADD_NC_U32_E32  11, R_IMM(1), 11           ; out_pos++
.m3_emit_nx:
    R4_V_ADD_NC_U32_E32  10, R_IMM(1), 10
    R4_V_CMP_GT_U32_E32  49, 10
    R4_S_CBRANCH_VCCNZ   .m3_emit_lp
.m3_emit_wnx:
    R4_S_ADD_CO_U32      44, 44, R_IMM(1)
    R4_S_CMP_LT_U32      44, R_IMM(8)
    R4_S_CBRANCH_SCC1    .m3_emit_wlp
    R4_V_MOV_B32_E32     13, R_IMM(0)
    R4_DS_STORE_B32      13, 11, 0x400
    R4_DS_STORE_B32      13, 12, 0x404
    R4_S_WAIT_DSCNT      0
.m3_chk_next:
    R4_S_MOV_B32         S_EXEC_LO, 37
    R4_S_BARRIER
    R4_V_MOV_B32_E32     13, R_IMM(0)
    R4_DS_LOAD_B32       11, 13, 0x400
    R4_DS_LOAD_B32       12, 13, 0x404
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 40, 11
    R4_V_READFIRSTLANE_B32 41, 12
    R4_S_ADD_CO_U32      42, 42, 39
    R4_S_CMP_LT_U32      42, 28
    R4_S_CBRANCH_SCC1    .m3_chk
    R4_S_BRANCH          .done

; ============================================================================
; mode 4: gqa_qsa_attn_gate (block=256 = 8 Wave32s, grid=B*24*256, lds=8704)
;   24 Q / 2 KV, head_dim=256 (8 dims/lane), scale=0.0625f, output * sigmoid(gate)
;   8-way Split-KV inside 1 WG: wave w=0..7 processes striped KV tokens/blocks,
;   then merges exact (m, l, acc[0..7]) in LDS before multiplying by sigmoid(gate).
;   LDS layout: +0x000: m[8], +0x020: l[8], +0x040: acc[8][8][32] (8192 B)
; ============================================================================
.mode4_gqa_attn:
    ; s48 = wave (0..7)
    R4_V_LSHRREV_B32_E32 2, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 48, 2

    ; b = tgid / 24, qh = tgid % 24, kh = (qh >= 12) ? 1 : 0
    R4_S_MOV_B32         28, R_IMM(0)               ; b
    R4_S_MOV_B32         29, 2                      ; qh
.m4_div:
    R4_S_CMP_LT_U32      29, R_IMM(24)
    R4_S_CBRANCH_SCC1    .m4_div_done
    R4_S_SUB_CO_U32      29, 29, R_IMM(24)
    R4_S_ADD_CO_U32      28, 28, R_IMM(1)
    R4_S_BRANCH          .m4_div
.m4_div_done:

    R4_S_MOV_B32         30, R_IMM(0)               ; kh = 0
    R4_S_CMP_LT_U32      29, R_IMM(12)
    R4_S_CBRANCH_SCC1    .m4_kh_ok
    R4_S_MOV_B32         30, R_IMM(1)               ; kh = 1
.m4_kh_ok:

    R4_S_ADD_CO_U32      31, 21, 28                 ; pos = pos0 + b
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 1             ; lane * 4

    ; Load Q[b, qh] (8 f32s, lane-strided) * attn_scale (0.0625f) into v[8:15]
    R4_S_MOV_B32_LIT     32, 24576                  ; 24 * 256 * 4
    R4_S_MUL_I32         33, 28, 32
    R4_S_MUL_HI_U32      34, 28, 32
    R4_S_LSHL_B32        35, 29, R_IMM(10)          ; qh * 1024
    R4_S_ADD_CO_U32      33, 33, 35
    R4_S_ADD_CO_CI_U32   34, 34, R_IMM(0)
    R4_S_ADD_CO_U32      6, 6, 33
    R4_S_ADD_CO_CI_U32   7, 7, 34
    R4_S_ADD_CO_U32      4, 4, 33
    R4_S_ADD_CO_CI_U32   5, 5, 34                   ; attn_out[b, qh]
%assign _k 0
%rep 8
    R4_GLOBAL_LOAD_B32   (8 + _k), 3, 6, (_k * 128)
%assign _k (_k + 1)
%endrep
    R4_S_WAIT_LOADCNT    0
%assign _k 0
%rep 8
    R4_V_MUL_F32_LIT     (8 + _k), 0x3D800000, (8 + _k) ; * 1/sqrt(256)
%assign _k (_k + 1)
%endrep

    ; Base pointers for K_cache[kh, 0] and V_cache[kh, 0] (kh * max_seq * 512)
    R4_S_MUL_I32         32, 30, 22
    R4_S_LSHL_B32        33, 32, R_IMM(9)
    R4_S_LSHR_B32        34, 32, R_IMM(23)
    R4_S_ADD_CO_U32      10, 10, 33
    R4_S_ADD_CO_CI_U32   11, 11, 34                 ; k_base
    R4_S_ADD_CO_U32      12, 12, 33
    R4_S_ADD_CO_CI_U32   13, 13, 34                 ; v_base

    ; Init online softmax state: m = -inf (v24), l_sum = 0 (v25), acc v[16:23] = 0
    R4_V_MOV_B32_LIT     24, 0xFF800000
    R4_V_MOV_B32_E32     25, R_IMM(0)
%assign _k 0
%rep 8
    R4_V_MOV_B32_E32     (16 + _k), R_IMM(0)
%assign _k (_k + 1)
%endrep

    ; Check dense (nv <= 512) vs QSA sparse (nv > 512)
    R4_S_ADD_CO_U32      36, 31, R_IMM(1)
    R4_S_LSHR_B32        36, 36, R_IMM(2)           ; nv = (pos + 1) >> 2
    R4_S_MOV_B32_LIT     37, 512
    R4_S_CMP_LT_U32      37, 36                     ; 512 < nv?
    R4_S_CBRANCH_SCC1    .m4_qsa_sparse

    ; --- Dense striped loop: t = wave, wave+8, ... < pos + 1 ---
    R4_S_MOV_B32         38, 48                     ; t = wave (0..7)
    R4_S_ADD_CO_U32      39, 31, R_IMM(1)           ; t_end = pos + 1
    R4_S_CMP_LT_U32      38, 39
    R4_S_CBRANCH_SCC0    .m4_merge_lds
    R4_S_LSHL_B32        33, 38, R_IMM(9)           ; wave * 512
    R4_S_ADD_CO_U32      40, 10, 33
    R4_S_ADD_CO_CI_U32   41, 11, R_IMM(0)           ; k_ptr
    R4_S_ADD_CO_U32      42, 12, 33
    R4_S_ADD_CO_CI_U32   43, 13, R_IMM(0)           ; v_ptr
    R4_S_MOV_B32_LIT     44, 4096                   ; step = 8 * 512 B
    R4_S_MOV_B32         49, R_IMM(8)               ; t_step = 8
.m4_dense_lp:
%assign _k 0
%rep 4
    R4_GLOBAL_LOAD_B32   (26 + _k), 3, 40, (_k * 128)
    R4_GLOBAL_LOAD_B32   (30 + _k), 3, 42, (_k * 128)
%assign _k (_k + 1)
%endrep
    R4_S_WAIT_LOADCNT    0
    R4_V_MOV_B32_E32     34, R_IMM(0)
%assign _k 0
%rep 4
    R4_V_LSHLREV_B32_E32 35, R_IMM(16), (26 + _k)
    R4_V_AND_B32_E32     36, 47, (26 + _k)
    R4_V_FMAC_F32_E32    34, R_VSRC(8 + _k*2), 35
    R4_V_FMAC_F32_E32    34, R_VSRC(9 + _k*2), 36
%assign _k (_k + 1)
%endrep
    W32_SUM              34, 35, 36
    R4_V_MAX_NUM_F32_E32 35, R_VSRC(24), 34
    R4_V_SUB_F32_E32     36, R_VSRC(24), 35
    R4_V_MUL_F32_LIT     36, 0x3FB8AA3B, 36
    R4_V_EXP_F32_E32     36, R_VSRC(36)
    R4_V_SUB_F32_E32     37, R_VSRC(34), 35
    R4_V_MUL_F32_LIT     37, 0x3FB8AA3B, 37
    R4_V_EXP_F32_E32     37, R_VSRC(37)
    R4_V_MOV_B32_E32     24, R_VSRC(35)
    R4_V_MUL_F32_E32     25, R_VSRC(25), 36
    R4_V_ADD_F32_E32     25, R_VSRC(25), 37
%assign _k 0
%rep 4
    R4_V_LSHLREV_B32_E32 35, R_IMM(16), (30 + _k)
    R4_V_AND_B32_E32     38, 47, (30 + _k)
    R4_V_MUL_F32_E32     (16 + _k*2), R_VSRC(16 + _k*2), 36
    R4_V_FMAC_F32_E32    (16 + _k*2), R_VSRC(37), 35
    R4_V_MUL_F32_E32     (17 + _k*2), R_VSRC(17 + _k*2), 36
    R4_V_FMAC_F32_E32    (17 + _k*2), R_VSRC(37), 38
%assign _k (_k + 1)
%endrep
    R4_S_ADD_CO_U32      40, 40, 44
    R4_S_ADD_CO_CI_U32   41, 41, R_IMM(0)
    R4_S_ADD_CO_U32      42, 42, 44
    R4_S_ADD_CO_CI_U32   43, 43, R_IMM(0)
    R4_S_ADD_CO_U32      38, 38, 49
    R4_S_CMP_LT_U32      38, 39
    R4_S_CBRANCH_SCC1    .m4_dense_lp
    R4_S_BRANCH          .m4_merge_lds

    ; --- QSA sparse loop: wave w processes bi = w, w+8, ... < 512; wave 0 handles tail ---
.m4_qsa_sparse:
    R4_S_LSHL_B32        32, 28, R_IMM(11)
    R4_S_ADD_CO_U32      14, 14, 32
    R4_S_ADD_CO_CI_U32   15, 15, R_IMM(0)
    R4_S_MOV_B32         38, 48                     ; bi = wave
    R4_S_MOV_B32_LIT     44, 512
.m4_qsa_blk_lp:
    R4_S_LSHL_B32        32, 38, R_IMM(2)
    R4_S_ADD_CO_U32      32, 14, 32
    R4_S_ADD_CO_CI_U32   33, 15, R_IMM(0)
    R4_S_LOAD_B32        35, 32, 0
    R4_S_WAIT_KMCNT      0
    R4_S_LSHL_B32        35, 35, R_IMM(2)
    R4_S_LSHL_B32        33, 35, R_IMM(9)
    R4_S_LSHR_B32        34, 35, R_IMM(23)
    R4_S_ADD_CO_U32      40, 10, 33
    R4_S_ADD_CO_CI_U32   41, 11, 34
    R4_S_ADD_CO_U32      42, 12, 33
    R4_S_ADD_CO_CI_U32   43, 13, 34

    R4_S_MOV_B32         39, R_IMM(4)
.m4_qsa_t_lp:
%assign _k 0
%rep 4
    R4_GLOBAL_LOAD_B32   (26 + _k), 3, 40, (_k * 128)
    R4_GLOBAL_LOAD_B32   (30 + _k), 3, 42, (_k * 128)
%assign _k (_k + 1)
%endrep
    R4_S_WAIT_LOADCNT    0
    R4_V_MOV_B32_E32     34, R_IMM(0)
%assign _k 0
%rep 4
    R4_V_LSHLREV_B32_E32 35, R_IMM(16), (26 + _k)
    R4_V_AND_B32_E32     36, 47, (26 + _k)
    R4_V_FMAC_F32_E32    34, R_VSRC(8 + _k*2), 35
    R4_V_FMAC_F32_E32    34, R_VSRC(9 + _k*2), 36
%assign _k (_k + 1)
%endrep
    W32_SUM              34, 35, 36
    R4_V_MAX_NUM_F32_E32 35, R_VSRC(24), 34
    R4_V_SUB_F32_E32     36, R_VSRC(24), 35
    R4_V_MUL_F32_LIT     36, 0x3FB8AA3B, 36
    R4_V_EXP_F32_E32     36, R_VSRC(36)
    R4_V_SUB_F32_E32     37, R_VSRC(34), 35
    R4_V_MUL_F32_LIT     37, 0x3FB8AA3B, 37
    R4_V_EXP_F32_E32     37, R_VSRC(37)
    R4_V_MOV_B32_E32     24, R_VSRC(35)
    R4_V_MUL_F32_E32     25, R_VSRC(25), 36
    R4_V_ADD_F32_E32     25, R_VSRC(25), 37
%assign _k 0
%rep 4
    R4_V_LSHLREV_B32_E32 35, R_IMM(16), (30 + _k)
    R4_V_AND_B32_E32     38, 47, (30 + _k)
    R4_V_MUL_F32_E32     (16 + _k*2), R_VSRC(16 + _k*2), 36
    R4_V_FMAC_F32_E32    (16 + _k*2), R_VSRC(37), 35
    R4_V_MUL_F32_E32     (17 + _k*2), R_VSRC(17 + _k*2), 36
    R4_V_FMAC_F32_E32    (17 + _k*2), R_VSRC(37), 38
%assign _k (_k + 1)
%endrep
    R4_S_ADD_CO_U32      40, 40, 44
    R4_S_ADD_CO_CI_U32   41, 41, R_IMM(0)
    R4_S_ADD_CO_U32      42, 42, 44
    R4_S_ADD_CO_CI_U32   43, 43, R_IMM(0)
    R4_S_SUB_CO_U32      39, 39, R_IMM(1)
    R4_S_CMP_EQ_U32      39, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m4_qsa_t_lp

    R4_S_ADD_CO_U32      38, 38, R_IMM(8)
    R4_S_CMP_LT_U32      38, 44
    R4_S_CBRANCH_SCC1    .m4_qsa_blk_lp

    ; Tail loop (wave 0 only): t = nv*4 .. pos (0..3 tokens)
    R4_S_CMP_EQ_U32      48, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m4_merge_lds
    R4_S_LSHL_B32        38, 36, R_IMM(2)
    R4_S_ADD_CO_U32      39, 31, R_IMM(1)
    R4_S_CMP_LT_U32      38, 39
    R4_S_CBRANCH_SCC0    .m4_merge_lds
    R4_S_LSHL_B32        33, 38, R_IMM(9)
    R4_S_LSHR_B32        34, 38, R_IMM(23)
    R4_S_ADD_CO_U32      40, 10, 33
    R4_S_ADD_CO_CI_U32   41, 11, 34
    R4_S_ADD_CO_U32      42, 12, 33
    R4_S_ADD_CO_CI_U32   43, 13, 34
    R4_S_MOV_B32         49, R_IMM(1)               ; t_step = 1, byte step = 512 (s44 already 512.)
    R4_S_BRANCH          .m4_dense_lp

    ; --- Merge 8 waves in LDS -> Wave 0 computes exact global online softmax ---
.m4_merge_lds:
    ; Wave w lane 0 stores m_w @ LDS[w*4] and l_w @ LDS[32 + w*4]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 37, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m4_sk_ml
    R4_V_MOV_B32_E32     35, 48
    R4_V_LSHLREV_B32_E32 35, R_IMM(2), 35           ; w * 4
    R4_DS_STORE_B32      35, 24, 0
    R4_DS_STORE_B32      35, 25, 32
.m4_sk_ml:
    R4_S_MOV_B32         S_EXEC_LO, 37

    ; All 32 lanes of wave w store acc[0..7] @ LDS[64 + w*1024 + k*128 + lane*4]
    R4_S_LSHL_B32        35, 48, R_IMM(10)          ; w * 1024
    R4_V_ADD_NC_U32_E32  35, 35, 3                  ; w * 1024 + lane * 4
%assign _k 0
%rep 8
    R4_DS_STORE_B32      35, (16 + _k), (64 + _k * 128)
%assign _k (_k + 1)
%endrep
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Only wave 0 merges & writes final gated output
    R4_S_CMP_EQ_U32      48, R_IMM(0)
    R4_S_CBRANCH_SCC0    .done

    ; Compute m_global = max(m_0..m_7) in v24 (wave 0 already has m_0 in v24)
    R4_V_MOV_B32_E32     39, R_IMM(0)               ; v39 = 0 for broadcast LDS loads
%assign _w 1
%rep 7
    R4_DS_LOAD_B32       35, 39, (_w * 4)
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 24, R_VSRC(24), 35
%assign _w (_w + 1)
%endrep

    ; Zero global l_sum (v25) and acc_global v[16:23], then accumulate w = 0..7
    R4_V_MOV_B32_E32     25, R_IMM(0)
%assign _k 0
%rep 8
    R4_V_MOV_B32_E32     (16 + _k), R_IMM(0)
%assign _k (_k + 1)
%endrep

    R4_S_MOV_B32         38, R_IMM(0)               ; w = 0..7
    R4_V_MOV_B32_E32     40, R_IMM(0)               ; 0.0f
.m4_mrg_lp:
    R4_V_MOV_B32_E32     35, 38
    R4_V_LSHLREV_B32_E32 35, R_IMM(2), 35
    R4_DS_LOAD_B32       36, 35, 0                  ; m_w
    R4_DS_LOAD_B32       37, 35, 32                 ; l_w
    R4_S_WAIT_DSCNT      0
    ; scale_w = (l_w > 0) ? exp(m_w - m_global) : 0.0f
    R4_V_SUB_F32_E32     36, R_VSRC(36), 24
    R4_V_MUL_F32_LIT     36, 0x3FB8AA3B, 36
    R4_V_EXP_F32_E32     36, R_VSRC(36)
    R4_V_CMP_LT_F32_E32  R_VSRC(40), 37             ; 0.0f < l_w?
    R4_V_CNDMASK_B32_E32 36, R_VSRC(40), 36         ; v36 = scale_w (0 if empty wave)
    R4_V_FMAC_F32_E32    25, R_VSRC(37), 36         ; l_global += l_w * scale_w

    R4_S_LSHL_B32        35, 38, R_IMM(10)          ; w * 1024
    R4_V_ADD_NC_U32_E32  35, 35, 3                  ; w * 1024 + lane * 4
%assign _k 0
%rep 8
    R4_DS_LOAD_B32       (26 + _k), 35, (64 + _k * 128)
%assign _k (_k + 1)
%endrep
    R4_S_WAIT_DSCNT      0
%assign _k 0
%rep 8
    R4_V_FMAC_F32_E32    (16 + _k), R_VSRC(26 + _k), 36
%assign _k (_k + 1)
%endrep
    R4_S_ADD_CO_U32      38, 38, R_IMM(1)
    R4_S_CMP_LT_U32      38, R_IMM(8)
    R4_S_CBRANCH_SCC1    .m4_mrg_lp

    ; --- Finalize: (acc / l_sum) * sigmoid(gate[b, qh, d]) -> attn_out[b, qh, d] ---
.m4_finalize:
    R4_V_RCP_F32_E32     25, R_VSRC(25)             ; inv_l
    ; gate_ptr = q_gate_in + b * 49152 + qh * 2048 + 1024
    R4_S_MOV_B32_LIT     32, 49152
    R4_S_MUL_I32         33, 28, 32
    R4_S_MUL_HI_U32      34, 28, 32
    R4_S_MOV_B32_LIT     36, 1024
    R4_S_LSHL_B32        35, 29, R_IMM(11)
    R4_S_ADD_CO_U32      35, 35, 36
    R4_S_ADD_CO_U32      33, 33, 35
    R4_S_ADD_CO_CI_U32   34, 34, R_IMM(0)
    R4_S_ADD_CO_U32      8, 8, 33
    R4_S_ADD_CO_CI_U32   9, 9, 34

%assign _k 0
%rep 8
    R4_GLOBAL_LOAD_B32   (26 + _k), 3, 8, (_k * 128) ; gate[b, qh, l + k*32]
%assign _k (_k + 1)
%endrep
    R4_S_WAIT_LOADCNT    0

%assign _k 0
%rep 8
    R4_V_MUL_F32_LIT     (26 + _k), 0xBFB8AA3B, (26 + _k)
    R4_V_EXP_F32_E32     (26 + _k), R_VSRC(26 + _k)
    R4_V_ADD_F32_E32     (26 + _k), R_F1, (26 + _k)
    R4_V_RCP_F32_E32     (26 + _k), R_VSRC(26 + _k)  ; sigmoid(gate)
    R4_V_MUL_F32_E32     (16 + _k), R_VSRC(16 + _k), 25
    R4_V_MUL_F32_E32     (16 + _k), R_VSRC(16 + _k), (26 + _k)
    R4_GLOBAL_STORE_B32  3, (16 + _k), 4, (_k * 128)
%assign _k (_k + 1)
%endrep

.done:
    R4_S_ENDPGM
