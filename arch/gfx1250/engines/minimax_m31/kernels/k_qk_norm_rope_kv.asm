; ============================================================================
; minimax_m31/kernels/k_qk_norm_rope_kv.asm - gfx1250 QK GemmaRMSNorm + Partial RoPE + KV Store
;
; Processes MiniMax M3.1 attention heads (head_dim = 128, rotary_dim = 64):
;   - tgid = 0 .. n_q-1:          Q head h = tgid (from q_buf[h, 0..127] in-place)
;   - tgid = n_q .. n_q+n_kv-1:   K head h = tgid - n_q (from k_buf -> kv_cache_k[pos, h])
;   - tgid = n_q+n_kv .. n_q+2*n_kv-1: V head h (copy v_buf -> kv_cache_v[pos, h])
;
; For Q and K heads:
;   1. Per-head Zero-Centered GemmaRMSNorm (head_dim = 128, eps = 1e-6):
;        y[d] = x[d] * rsqrt(sum(x^2)/128 + 1e-6) * (1.0f + w_bf16[d])
;   2. Partial NeoX RoPE on first 64 dims (rotary_dim = 64, theta = 10,000,000):
;        lane i (0..31) owns rotary pair (d0 = i, d1 = i + 32) AND NoPE dims (i + 64, i + 96)!
;        inv_freq[i] = 10000000^(-2*i/64) = 2^(i * -0.72667397f)
;        y[i]    = x[i]*cos - x[i+32]*sin
;        y[i+32] = x[i]*sin + x[i+32]*cos
;        y[i+64], y[i+96] unchanged (NoPE)!
;
; 1 Wave32 (block_x = 32) per head, ZERO LDS!
;
; Kernarg (72B):
;   +0x00: u64 q_io        (f32[n_q, 128], in-place)
;   +0x08: u64 k_in        (f32[n_kv, 128])
;   +0x10: u64 v_in        (f32[n_kv, 128])
;   +0x18: u64 kv_cache_k  (f32[max_seq, n_kv, 128])
;   +0x20: u64 kv_cache_v  (f32[max_seq, n_kv, 128])
;   +0x28: u64 q_norm_w    (bf16[128])
;   +0x30: u64 k_norm_w    (bf16[128])
;   +0x38: u32 pos         (sequence position)
;   +0x3C: u32 n_q         (8 in TP8)
;   +0x40: u32 n_kv        (1 in TP8)
;   +0x44: u32 _pad
; Launch: block_x = 32, grid_x = (n_q + 2*n_kv) * 32, lds_bytes = 0
; ============================================================================
bits 64
%include "gfx1250_strict.inc"

GFX1250_KERNEL_DESC 256, 72, 0, 24, 0, 0x80, kernel_end
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid = head_idx
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=q_io, s[6:7]=k_in, s[8:9]=v_in, s[10:11]=kc_k
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=kc_v, s[14:15]=qn_w, s[16:17]=kn_w, s18=pos, s19=n_q
    R4_S_LOAD_B32        20, 0, 64                  ; s20=n_kv
    R4_S_WAIT_KMCNT      0

    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 0             ; v1 = i * 4 (0..124)

    ; Check if Q head: tgid < n_q
    R4_S_CMP_LT_U32      2, 19
    R4_S_CBRANCH_SCC1    .do_q

    ; Check if K head: tgid < n_q + n_kv
    R4_S_ADD_CO_U32      21, 19, 20                 ; s21 = n_q + n_kv
    R4_S_CMP_LT_U32      2, 21
    R4_S_CBRANCH_SCC1    .do_k

    ; --- V head copy: h = tgid - (n_q + n_kv) ---
    R4_S_SUB_CO_U32      22, 2, 21                  ; s22 = v_h
    R4_S_CMP_LT_U32      22, 20
    R4_S_CBRANCH_SCC1    .v_ok
    R4_S_ENDPGM
.v_ok:
    ; src = v_in + v_h * 512
    R4_S_LSHL_B32        23, 22, R_IMM(9)
    R4_S_ADD_CO_U32      8, 8, 23
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    ; dst = kc_v + (pos * n_kv + v_h) * 512
    R4_S_MUL_I32         24, 18, 20
    R4_S_ADD_CO_U32      24, 24, 22
    R4_S_LSHL_B32        24, 24, R_IMM(9)
    R4_S_ADD_CO_U32      12, 12, 24
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)

    R4_GLOBAL_LOAD_B32   2, 1, 8, 0
    R4_GLOBAL_LOAD_B32   3, 1, 8, 128
    R4_GLOBAL_LOAD_B32   4, 1, 8, 256
    R4_GLOBAL_LOAD_B32   5, 1, 8, 384
    R4_S_WAIT_LOADCNT    0
    R4_GLOBAL_STORE_B32  1, 2, 12, 0
    R4_GLOBAL_STORE_B32  1, 3, 12, 128
    R4_GLOBAL_STORE_B32  1, 4, 12, 256
    R4_GLOBAL_STORE_B32  1, 5, 12, 384
    R4_S_ENDPGM

.do_q:
    ; src = dst = q_io + tgid * 512, norm_w = q_norm_w
    R4_S_LSHL_B32        23, 2, R_IMM(9)
    R4_S_ADD_CO_U32      4, 4, 23
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_S_MOV_B32         22, 4                      ; dst_lo
    R4_S_MOV_B32         23, 5                      ; dst_hi
    ; norm_w in s[14:15], src in s[4:5]
    R4_S_BRANCH          .do_qk_common

.do_k:
    ; k_h = tgid - n_q
    R4_S_SUB_CO_U32      22, 2, 19                  ; s22 = k_h
    ; src = k_in + k_h * 512 -> put into s[4:5]
    R4_S_LSHL_B32        23, 22, R_IMM(9)
    R4_S_ADD_CO_U32      4, 6, 23
    R4_S_ADD_CO_CI_U32   5, 7, R_IMM(0)
    ; dst = kc_k + (pos * n_kv + k_h) * 512 -> put into s[22:23]
    R4_S_MUL_I32         24, 18, 20
    R4_S_ADD_CO_U32      24, 24, 22
    R4_S_LSHL_B32        24, 24, R_IMM(9)
    R4_S_ADD_CO_U32      22, 10, 24
    R4_S_ADD_CO_CI_U32   23, 11, R_IMM(0)
    ; norm_w = k_norm_w -> put into s[14:15]
    R4_S_MOV_B32         14, 16
    R4_S_MOV_B32         15, 17

.do_qk_common:
    ; Load 4 head dims: x0=head[i], x1=head[i+32], x2=head[i+64], x3=head[i+96]
    R4_GLOBAL_LOAD_B32   2, 1, 4, 0
    R4_GLOBAL_LOAD_B32   3, 1, 4, 128
    R4_GLOBAL_LOAD_B32   4, 1, 4, 256
    R4_GLOBAL_LOAD_B32   5, 1, 4, 384

    ; Load 4 BF16 norm weights: w[i], w[i+32], w[i+64], w[i+96]
    R4_V_LSHLREV_B32_E32 6, R_IMM(1), 0             ; v6 = i * 2 (BF16 offset)
    R4_GLOBAL_LOAD_U16   12, 6, 14, 0
    R4_GLOBAL_LOAD_U16   13, 6, 14, 64
    R4_GLOBAL_LOAD_U16   14, 6, 14, 128
    R4_GLOBAL_LOAD_U16   15, 6, 14, 192
    R4_S_WAIT_LOADCNT    0

    ; Per-head sum_sq across all 128 dims
    R4_V_MUL_F32_E32     7, R_VSRC(2), 2
    R4_V_FMAC_F32_E32    7, R_VSRC(3), 3
    R4_V_FMAC_F32_E32    7, R_VSRC(4), 4
    R4_V_FMAC_F32_E32    7, R_VSRC(5), 5
    R4_WAVE32_SUM_F32    7, 8
    R4_V_READFIRSTLANE_B32 25, 7
    R4_V_MOV_B32_E32     7, 25
    R4_V_MUL_F32_LIT     7, 0x3C000000, 7           ; * (1/128.0f = 0.0078125f)
    R4_V_ADD_F32_LIT     7, 0x358637BD, 7           ; + 1e-6f
    R4_V_RSQ_F32_E32     7, R_VSRC(7)               ; v7 = inv_rms

    ; Unpack BF16 weights -> (1.0f + w) and scale x0..x3
    R4_V_LSHLREV_B32_E32 12, R_IMM(16), 12
    R4_V_LSHLREV_B32_E32 13, R_IMM(16), 13
    R4_V_LSHLREV_B32_E32 14, R_IMM(16), 14
    R4_V_LSHLREV_B32_E32 15, R_IMM(16), 15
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

    ; Partial NeoX RoPE on dims 0..63 (v2=x[i], v3=x[i+32]); dims 64..127 (v4, v5) NoPE!
    ; inv_freq = 10000000^(-2*i/64) = 2^(i * -0.72667397f)
    R4_V_CVT_F32_U32_E32 8, R_VSRC(0)
    R4_V_MUL_F32_LIT     8, 0xBF3A0729, 8
    R4_V_EXP_F32_E32     8, R_VSRC(8)               ; v8 = inv_freq

    R4_V_CVT_F32_U32_E32 9, 18                      ; v9 = (float)pos
    R4_V_MUL_F32_E32     9, R_VSRC(9), 8
    R4_V_MUL_F32_E32     9, R_INV2PI, 9
    R4_V_COS_F32_E32     10, R_VSRC(9)              ; cos
    R4_V_SIN_F32_E32     11, R_VSRC(9)              ; sin

    R4_V_MUL_F32_E32     16, R_VSRC(2), 10          ; x0 * cos
    R4_V_MUL_F32_E32     17, R_VSRC(3), 11          ; x1 * sin
    R4_V_SUB_F32_E32     16, R_VSRC(16), 17         ; y0 = x0*cos - x1*sin

    R4_V_MUL_F32_E32     17, R_VSRC(2), 11          ; x0 * sin
    R4_V_FMAC_F32_E32    17, R_VSRC(3), 10          ; y1 = x0*sin + x1*cos

    ; Store all 4 dims to dst (s[22:23])
    R4_GLOBAL_STORE_B32  1, 16, 22, 0
    R4_GLOBAL_STORE_B32  1, 17, 22, 128
    R4_GLOBAL_STORE_B32  1, 4,  22, 256
    R4_GLOBAL_STORE_B32  1, 5,  22, 384
    R4_S_ENDPGM
kernel_end:
