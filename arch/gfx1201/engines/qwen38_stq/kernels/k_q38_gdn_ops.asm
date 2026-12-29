; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; k_q38_gdn_ops.asm - RDNA4 (gfx1201, auto-translates to gfx1151)
; Qwen3.8-Flash-Next Gated DeltaNet Kernels (Hk=16, Hv=48, Dk=Dv=128, C=10240)
;   - hk = hv / 3 (contiguous repeat_interleave=3, HuggingFace/Sushi layout)
;   - output_gate_type = "sigmoid": rms_norm(y, norm_w) * sigmoid(z) (NOT silu)
;   - Both decode (B=1) and chunked prefill (B>1) via sequential token loop
;
; Uniform Kernarg (80B):
;   +0x00: u64 p0  (mode0: qkv_out[B,10240]  | mode1: gdn_out[B,6144])
;   +0x08: u64 p1  (mode0: qkv_in[B,10240]   | mode1: qkv_conv[B,10240])
;   +0x10: u64 p2  (mode0: conv_state[3,10240]| mode1: z_in[B,6144])
;   +0x18: u64 p3  (mode0: conv_w_bf16[10240,4]| mode1: a_in[B,48])
;   +0x20: u64 p4  (mode1: b_in[B,48])
;   +0x28: u64 p5  (mode1: ssm_state[48,128,128] f32)
;   +0x30: u64 p6  (mode1: neg_exp_a[48] f32 = -exp(A_log))
;   +0x38: u64 p7  (mode1: dt_bias[48] bf16)
;   +0x40: u64 p8  (mode1: norm_w[128] bf16)
;   +0x48: u32 B   (tokens >= 1)
;   +0x4C: u32 mode (0 = conv4_silu, 1 = delta128_sigmoid)
;
; Launch:
;   mode 0: block_x = 256, grid_x = 40 * 256, lds_bytes = 0
;   mode 1: block_x = 128, grid_x = 48 * 128, lds_bytes = 2048
;     LDS+0x000: q_norm[128], LDS+0x200: k_norm[128], LDS+0x400: red[128]
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "stq_isa.inc"

RDNA4_KERNEL_DESC 256, 80, 2048, 40, 0, 0x80
times (256 - 64) db 0

; 128-thread LDS sum reduction of VGPR %1 -> result in %2 (uses v20=j*4, v21..v23, s30, s31)
%macro LDS_SUM_128 2
    R4_V_MOV_B32_E32     22, R_VSRC(%1)
    R4_DS_STORE_B32      20, 22, 0x400
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
    R4_S_MOV_B32         30, R_IMM(64)
%%rlp:
    R4_V_CMP_GT_U32_E32  30, 0
    R4_S_AND_SAVEEXEC_B32 31, S_VCC_LO
    R4_S_CBRANCH_EXECZ   %%rskip
    R4_V_ADD_NC_U32_E32  21, 30, 0
    R4_V_LSHLREV_B32_E32 21, R_IMM(2), 21
    R4_DS_LOAD_B32       23, 21, 0x400
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     22, R_VSRC(22), 23
    R4_DS_STORE_B32      20, 22, 0x400
    R4_S_WAIT_DSCNT      0
%%rskip:
    R4_S_MOV_B32         S_EXEC_LO, 31
    R4_S_BARRIER
    R4_S_LSHR_B32        30, 30, R_IMM(1)
    R4_S_CMP_EQ_U32      30, R_IMM(0)
    R4_S_CBRANCH_SCC0    %%rlp
    R4_V_MOV_B32_E32     21, R_IMM(0)
    R4_DS_LOAD_B32       %2, 21, 0x400
    R4_S_WAIT_DSCNT      0
%endmacro

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=p0, s[6:7]=p1, s[8:9]=p2, s[10:11]=p3
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=p4, s[14:15]=p5, s[16:17]=p6, s[18:19]=p7
    R4_S_LOAD_B128       20, 0, 64                  ; s[20:21]=p8, s22=B, s23=mode
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_EQ_U32      23, R_IMM(0)
    R4_S_CBRANCH_SCC1    .mode0_conv4
    R4_S_BRANCH          .mode1_delta128

; ============================================================================
; mode 0: GDN Causal Conv1d (K=4, C=10240) + SiLU, B >= 1
; ============================================================================
.mode0_conv4:
    R4_S_LSHL_B32        24, 2, R_IMM(8)            ; tgid * 256
    R4_V_ADD_NC_U32_E32  1, 24, 0                   ; v1 = ch (0..10239)
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 1             ; v2 = ch * 4

    ; Load conv_w[ch, 0..3] (bf16[10240, 4] -> ch * 8 bytes)
    R4_V_LSHLREV_B32_E32 3, R_IMM(3), 1
    R4_GLOBAL_LOAD_B64   8, 3, 10, 0                ; v8={w0,w1}, v9={w2,w3}
    ; Load 3 state slots conv_state[0..2, ch] (row stride = 40960 bytes)
    R4_S_MOV_B32_LIT     25, 40960
    R4_S_MOV_B32         26, 8
    R4_S_MOV_B32         27, 9
    R4_GLOBAL_LOAD_B32   4, 2, 26, 0                ; s0
    R4_S_ADD_CO_U32      26, 26, 25
    R4_S_ADD_CO_CI_U32   27, 27, R_IMM(0)
    R4_GLOBAL_LOAD_B32   5, 2, 26, 0                ; s1
    R4_S_ADD_CO_U32      26, 26, 25
    R4_S_ADD_CO_CI_U32   27, 27, R_IMM(0)
    R4_GLOBAL_LOAD_B32   6, 2, 26, 0                ; s2
    R4_S_WAIT_LOADCNT    0

    ; Unpack w0..w3 -> f32 v10..v13
    R4_S_MOV_B32_LIT     28, 0xFFFF0000
    R4_V_LSHLREV_B32_E32 10, R_IMM(16), 8           ; w0
    R4_V_AND_B32_E32     11, 28, 8                  ; w1
    R4_V_LSHLREV_B32_E32 12, R_IMM(16), 9           ; w2
    R4_V_AND_B32_E32     13, 28, 9                  ; w3

    R4_S_MOV_B32         29, R_IMM(0)               ; tok b = 0
.m0_tok:
    R4_GLOBAL_LOAD_B32   7, 2, 6, 0                 ; v7 = qkv_in[b, ch]
    R4_S_WAIT_LOADCNT    0
    R4_V_MUL_F32_E32     14, R_VSRC(10), 4          ; w0 * s0
    R4_V_FMAC_F32_E32    14, R_VSRC(11), 5          ; + w1 * s1
    R4_V_FMAC_F32_E32    14, R_VSRC(12), 6          ; + w2 * s2
    R4_V_FMAC_F32_E32    14, R_VSRC(13), 7          ; + w3 * x
    ; SiLU(v14)
    R4_V_MUL_F32_LIT     15, 0xBFB8AA3B, 14
    R4_V_EXP_F32_E32     15, R_VSRC(15)
    R4_V_ADD_F32_E32     15, R_F1, 15
    R4_V_RCP_F32_E32     15, R_VSRC(15)
    R4_V_MUL_F32_E32     14, R_VSRC(14), 15
    R4_GLOBAL_STORE_B32  2, 14, 4, 0

    ; Shift state: s0=s1, s1=s2, s2=x
    R4_V_MOV_B32_E32     4, R_VSRC(5)
    R4_V_MOV_B32_E32     5, R_VSRC(6)
    R4_V_MOV_B32_E32     6, R_VSRC(7)

    R4_S_ADD_CO_U32      4, 4, 25
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_S_ADD_CO_U32      6, 6, 25
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_ADD_CO_U32      29, 29, R_IMM(1)
    R4_S_CMP_LT_U32      29, 22
    R4_S_CBRANCH_SCC1    .m0_tok

    ; Store updated conv_state[0..2, ch]
    R4_S_MOV_B32         26, 8
    R4_S_MOV_B32         27, 9
    R4_GLOBAL_STORE_B32  2, 4, 26, 0
    R4_S_ADD_CO_U32      26, 26, 25
    R4_S_ADD_CO_CI_U32   27, 27, R_IMM(0)
    R4_GLOBAL_STORE_B32  2, 5, 26, 0
    R4_S_ADD_CO_U32      26, 26, 25
    R4_S_ADD_CO_CI_U32   27, 27, R_IMM(0)
    R4_GLOBAL_STORE_B32  2, 6, 26, 0
    R4_S_BRANCH          .done

; ============================================================================
; mode 1: GDN Delta128 Recurrence (48 WGs, 128 threads/WG, hk = hv / 3)
;   Output gate: rms_norm(y, norm_w) * sigmoid(z)   [PLAIN SIGMOID]
; ============================================================================
.mode1_delta128:
    ; s2 = hv (0..47), compute hk (s24) = hv / 3 (exact: (hv * 0xAAAAAAAB) >> 33)
    R4_S_MOV_B32_LIT     25, 0xAAAAAAAB
    R4_S_MUL_HI_U32      24, 2, 25
    R4_S_LSHR_B32        24, 24, R_IMM(1)           ; s24 = hk (0..15)

    R4_V_LSHLREV_B32_E32 20, R_IMM(2), 0            ; v20 = j * 4 (j = 0..127)

    ; Load per-head static weights:
    ;   neg_exp_a = p6[hv] (f32), dt_bias = bf16_to_f32(p7[hv]), norm_w[j] = bf16_to_f32(p8[j])
    R4_S_LSHL_B32        25, 2, R_IMM(2)            ; hv * 4
    R4_S_ADD_CO_U32      16, 16, 25
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_S_LOAD_B32        26, 16, 0                  ; s26 = neg_exp_a[hv] f32

    R4_S_LSHL_B32        25, 2, R_IMM(1)            ; hv * 2
    R4_S_ADD_CO_U32      18, 18, 25
    R4_S_ADD_CO_CI_U32   19, 19, R_IMM(0)
    R4_V_MOV_B32_E32     25, R_IMM(0)
    R4_GLOBAL_LOAD_U16   26, 25, 18, 0              ; v26 = dt_bias[hv] bf16
    R4_V_LSHLREV_B32_E32 25, R_IMM(1), 0            ; j * 2
    R4_GLOBAL_LOAD_U16   27, 25, 20, 0              ; v27 = norm_w[j] bf16
    R4_S_WAIT_KMCNT      0
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 26, R_IMM(16), 26          ; v26 = dt_bias f32
    R4_V_LSHLREV_B32_E32 27, R_IMM(16), 27          ; v27 = norm_w[j] f32

    ; State base for head hv: s[14:15] += hv * 65536 (128 * 128 * 4)
    R4_S_LSHL_B32        25, 2, R_IMM(16)
    R4_S_ADD_CO_U32      14, 14, 25
    R4_S_ADD_CO_CI_U32   15, 15, R_IMM(0)

    ; Pre-offset per-head pointers (then advance by per-token strides each iter):
    ;   gdn_out += hv * 512 (token stride = 24576)
    ;   qkv_conv Q[hk] at +hk*512, K[hk] at +8192+hk*512, V[hv] at +16384+hv*512 (token stride = 40960)
    ;   z_in += hv * 512 (token stride = 24576)
    ;   a_in += hv * 4, b_in += hv * 4 (token stride = 192)
    R4_S_LSHL_B32        25, 2, R_IMM(9)            ; hv * 512
    R4_S_ADD_CO_U32      4, 4, 25
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)             ; gdn_out[0, hv]
    R4_S_ADD_CO_U32      8, 8, 25
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)             ; z_in[0, hv]
    R4_S_LSHL_B32        25, 2, R_IMM(2)            ; hv * 4
    R4_S_ADD_CO_U32      10, 10, 25
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)           ; a_in[0, hv]
    R4_S_ADD_CO_U32      12, 12, 25
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)           ; b_in[0, hv]

    ; s[32:33] = q_ptr = qkv_conv + hk * 512; s[46:47] = k_ptr = q_ptr + 8192
    ; s[34:35] = v_ptr = qkv_conv + 16384 + hv * 512
    R4_S_LSHL_B32        25, 24, R_IMM(9)           ; hk * 512
    R4_S_ADD_CO_U32      32, 6, 25
    R4_S_ADD_CO_CI_U32   33, 7, R_IMM(0)
    R4_S_MOV_B32_LIT     25, 8192
    R4_S_ADD_CO_U32      46, 32, 25
    R4_S_ADD_CO_CI_U32   47, 33, R_IMM(0)
    R4_S_MOV_B32_LIT     25, 16384
    R4_S_LSHL_B32        27, 2, R_IMM(9)
    R4_S_ADD_CO_U32      25, 25, 27
    R4_S_ADD_CO_U32      34, 6, 25
    R4_S_ADD_CO_CI_U32   35, 7, R_IMM(0)

    R4_S_MOV_B32         36, R_IMM(0)               ; tok = 0
.m1_tok:
    ; 1. Load q[hk,j], k[hk,j], v[hv,j], z[hv,j], a[hv], b[hv]
    R4_GLOBAL_LOAD_B32   1, 20, 32, 0               ; q[j]
    R4_GLOBAL_LOAD_B32   2, 20, 46, 0               ; k[j] (K starts at +2048*4 = +8192)
    R4_GLOBAL_LOAD_B32   3, 20, 34, 0               ; v[j]
    R4_GLOBAL_LOAD_B32   16, 20, 8, 0               ; z[j]
    R4_S_LOAD_B32        37, 10, 0                  ; s37 = a[hv]
    R4_S_LOAD_B32        38, 12, 0                  ; s38 = b[hv]
    R4_S_WAIT_LOADCNT    0
    R4_S_WAIT_KMCNT      0

    ; L2-norm q * (1/sqrt(128)) -> LDS[0x000]
    R4_V_MUL_F32_E32     17, R_VSRC(1), 1
    LDS_SUM_128          17, 18
    R4_V_ADD_F32_LIT     18, 0x358637BD, 18
    R4_V_RSQ_F32_E32     18, R_VSRC(18)
    R4_V_MUL_F32_LIT     18, 0x3DB504F3, 18         ; * 1/sqrt(128)
    R4_V_MUL_F32_E32     1, R_VSRC(1), 18
    R4_DS_STORE_B32      20, 1, 0x000

    ; L2-norm k -> LDS[0x200]
    R4_V_MUL_F32_E32     17, R_VSRC(2), 2
    LDS_SUM_128          17, 18
    R4_V_ADD_F32_LIT     18, 0x358637BD, 18
    R4_V_RSQ_F32_E32     18, R_VSRC(18)
    R4_V_MUL_F32_E32     2, R_VSRC(2), 18
    R4_DS_STORE_B32      20, 2, 0x200
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; 2. Decay g = exp(neg_exp_a * softplus(a + dt_bias)), beta = sigmoid(b)
    ; softplus(x) = (x > 20) ? x : log(1 + exp(x))
    R4_V_ADD_F32_E32     5, 37, 26                  ; x = a + dt_bias
    R4_V_MUL_F32_LIT     6, 0x3FB8AA3B, 5           ; x * log2(e)
    R4_V_EXP_F32_E32     6, R_VSRC(6)               ; exp(x)
    R4_V_ADD_F32_E32     6, R_F1, 6                 ; 1 + exp(x)
    R4_V_LOG_F32_E32     6, R_VSRC(6)               ; log2(1 + exp(x))
    R4_V_MUL_F32_LIT     6, 0x3F317218, 6           ; ln(2) * log2 = ln(1+exp(x))
    R4_S_MOV_B32_LIT     39, 0x41A00000             ; 20.0f
    R4_V_CMP_LT_F32_E32  39, 5                      ; 20 < x ?
    R4_V_CNDMASK_B32_E32 6, R_VSRC(6), 5            ; v6 = softplus(a + dt_bias)
    R4_V_MUL_F32_E32     5, 26, 6                   ; neg_exp_a * softplus
    R4_V_MUL_F32_LIT     5, 0x3FB8AA3B, 5           ; * log2(e)
    R4_V_EXP_F32_E32     5, R_VSRC(5)               ; v5 = g = exp(...)

    ; beta = sigmoid(b)
    R4_V_MOV_B32_E32     6, 38
    R4_V_MUL_F32_LIT     6, 0xBFB8AA3B, 6
    R4_V_EXP_F32_E32     6, R_VSRC(6)
    R4_V_ADD_F32_E32     6, R_F1, 6
    R4_V_RCP_F32_E32     6, R_VSRC(6)               ; v6 = beta

    ; 3. Pass 1: S[i,j] *= g; kv_mem = sum_i S[i,j] * k[i] (128 rows, stride 512 bytes)
    R4_V_MOV_B32_E32     7, R_IMM(0)                ; kv_mem
    R4_S_MOV_B32         40, 14
    R4_S_MOV_B32         41, 15
    R4_S_MOV_B32_LIT     42, 512
    R4_S_MOV_B32_LIT     43, 0                      ; i_off = 0..508 step 4
    R4_S_MOV_B32_LIT     44, 512
.m1_p1:
    R4_GLOBAL_LOAD_B32   8, 20, 40, 0               ; S[i,j]
    R4_V_MOV_B32_E32     9, 43
    R4_DS_LOAD_B32       10, 9, 0x200               ; k_norm[i]
    R4_S_WAIT_LOADCNT    0
    R4_S_WAIT_DSCNT      0
    R4_V_MUL_F32_E32     8, R_VSRC(8), 5            ; S *= g
    R4_V_FMAC_F32_E32    7, R_VSRC(8), 10           ; kv_mem += S * k[i]
    R4_GLOBAL_STORE_B32  20, 8, 40, 0
    R4_S_ADD_CO_U32      40, 40, 42
    R4_S_ADD_CO_CI_U32   41, 41, R_IMM(0)
    R4_S_ADD_CO_U32      43, 43, R_IMM(4)
    R4_S_CMP_LT_U32      43, 44
    R4_S_CBRANCH_SCC1    .m1_p1

    ; delta = (v[j] - kv_mem) * beta
    R4_V_SUB_F32_E32     7, R_VSRC(3), 7
    R4_V_MUL_F32_E32     7, R_VSRC(7), 6            ; v7 = delta

    ; 4. Pass 2: S[i,j] += k[i] * delta; out[j] = sum_i S[i,j] * q[i]
    R4_V_MOV_B32_E32     11, R_IMM(0)               ; out[j]
    R4_S_MOV_B32         40, 14
    R4_S_MOV_B32         41, 15
    R4_S_MOV_B32_LIT     43, 0
.m1_p2:
    R4_GLOBAL_LOAD_B32   8, 20, 40, 0               ; S[i,j]
    R4_V_MOV_B32_E32     9, 43
    R4_DS_LOAD_B32       10, 9, 0x200               ; k_norm[i]
    R4_DS_LOAD_B32       12, 9, 0x000               ; q_norm[i]
    R4_S_WAIT_LOADCNT    0
    R4_S_WAIT_DSCNT      0
    R4_V_FMAC_F32_E32    8, R_VSRC(10), 7           ; S += k[i] * delta
    R4_V_FMAC_F32_E32    11, R_VSRC(8), 12          ; out += S * q[i]
    R4_GLOBAL_STORE_B32  20, 8, 40, 0
    R4_S_ADD_CO_U32      40, 40, 42
    R4_S_ADD_CO_CI_U32   41, 41, R_IMM(0)
    R4_S_ADD_CO_U32      43, 43, R_IMM(4)
    R4_S_CMP_LT_U32      43, 44
    R4_S_CBRANCH_SCC1    .m1_p2

    ; 5. RMSNorm(out, norm_w, eps=1e-6) * SIGMOID(z) [PLAIN SIGMOID for qwen4_exp]
    R4_V_MUL_F32_E32     17, R_VSRC(11), 11
    LDS_SUM_128          17, 18
    R4_V_MUL_F32_LIT     18, 0x3C000000, 18         ; * (1/128 = 0.0078125f)
    R4_V_ADD_F32_LIT     18, 0x358637BD, 18         ; + 1e-6f
    R4_V_RSQ_F32_E32     18, R_VSRC(18)
    R4_V_MUL_F32_E32     11, R_VSRC(11), 18
    R4_V_MUL_F32_E32     11, R_VSRC(11), 27         ; * norm_w[j]

    ; plain sigmoid(z[j])
    R4_V_MUL_F32_LIT     16, 0xBFB8AA3B, 16
    R4_V_EXP_F32_E32     16, R_VSRC(16)
    R4_V_ADD_F32_E32     16, R_F1, 16
    R4_V_RCP_F32_E32     16, R_VSRC(16)             ; sigmoid(z)
    R4_V_MUL_F32_E32     11, R_VSRC(11), 16
    R4_GLOBAL_STORE_B32  20, 11, 4, 0               ; gdn_out[tok, hv, j]

    ; Advance per-token pointers
    R4_S_MOV_B32_LIT     45, 24576                  ; 6144 * 4
    R4_S_ADD_CO_U32      4, 4, 45
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_S_ADD_CO_U32      8, 8, 45
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_MOV_B32_LIT     45, 40960                  ; 10240 * 4
    R4_S_ADD_CO_U32      32, 32, 45
    R4_S_ADD_CO_CI_U32   33, 33, R_IMM(0)
    R4_S_ADD_CO_U32      46, 46, 45
    R4_S_ADD_CO_CI_U32   47, 47, R_IMM(0)
    R4_S_ADD_CO_U32      34, 34, 45
    R4_S_ADD_CO_CI_U32   35, 35, R_IMM(0)
    R4_S_MOV_B32_LIT     45, 192                    ; 48 * 4
    R4_S_ADD_CO_U32      10, 10, 45
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_ADD_CO_U32      12, 12, 45
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)

    R4_S_ADD_CO_U32      36, 36, R_IMM(1)
    R4_S_CMP_LT_U32      36, 22
    R4_S_CBRANCH_SCC1    .m1_tok

.done:
    R4_S_ENDPGM
