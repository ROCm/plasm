; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; k_q38_gdn_ops.asm - RDNA4 (gfx1201, auto-translates to gfx1151)
; Qwen3.8-Flash-Next Gated DeltaNet Kernels (Hk=16, Hv=48, Dk=Dv=128, C=10240)
;   - hk = hv / 3 (contiguous repeat_interleave=3, HuggingFace/Sushi layout)
;   - output_gate_type = "sigmoid": rms_norm(y, norm_w) * sigmoid(z) (NOT silu)
;   - VGPR-resident S[0..127, j] in v[64..191]: loads S ONCE before token loop
;     and stores ONCE after (eliminates 4*B global passes -> VGPR-resident state across chunk prefill,
;     fewer global passes decode).
;   - Optional ring-slot mode (+0x50 ring_base != 0) writes each token's post
;     state into ring_base + ((slot0 + tok) % ring_n) * ring_stride for O(1)
;     zero-copy MTP speculative commit/rollback.
;
; Uniform Kernarg (96B):
;   +0x00: u64 p0          (mode0: qkv_out[B,10240]  | mode1: gdn_out[B,6144])
;   +0x08: u64 p1          (mode0: qkv_in[B,10240]   | mode1: qkv_conv[B,10240])
;   +0x10: u64 p2          (mode0: conv_state[3,10240]| mode1: z_in[B,6144])
;   +0x18: u64 p3          (mode0: conv_w_bf16[10240,4]| mode1: a_in[B,48])
;   +0x20: u64 p4          (mode1: b_in[B,48])
;   +0x28: u64 p5          (mode1: ssm_state_src[48,128,128] f32)
;   +0x30: u64 p6          (mode1: neg_exp_a[48] f32 = -exp(A_log))
;   +0x38: u64 p7          (mode1: dt_bias[48] bf16)
;   +0x40: u64 p8          (mode1: norm_w[128] bf16)
;   +0x48: u32 B           (tokens >= 1)
;   +0x4C: u32 mode        (0 = conv4_silu, 1 = delta128_sigmoid)
;   +0x50: u64 ring_base   (0 = in-place p2/p5; !=0 = write per-tok post state to ring)
;   +0x58: u32 ring_stride (bytes per ring slot)
;   +0x5C: u32 ring_packed (lo16 = slot0, hi16 = ring_n)
;
; Launch:
;   mode 0: block_x = 256, grid_x = 40 * 256, lds_bytes = 0
;   mode 1: block_x = 128, grid_x = 48 * 128, lds_bytes = 2048
;     LDS+0x000: q_norm[128], LDS+0x200: k_norm[128], LDS+0x400: wave_red[4]
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "stq_isa.inc"

RDNA4_KERNEL_DESC 256, 96, 2048, 192, 0, 0x80
times (256 - 64) db 0

; 1-barrier 128-thread sum reduction of VGPR %1 -> result in %2
; Uses v4=lane (0..31), v21..v23 scratch, v24=0, s30 scratch
%macro LDS_SUM_128 2
    R4_V_MOV_B32_E32     22, R_VSRC(%1)
%assign _rx 1
%rep 5
    R4_V_XOR_B32_E32     21, R_IMM(_rx), 4
    R4_V_LSHLREV_B32_E32 21, R_IMM(2), 21
    R4_DS_BPERMUTE_B32   23, 21, 22
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     22, R_VSRC(22), 23
%assign _rx (_rx * 2)
%endrep
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 4
    R4_S_AND_SAVEEXEC_B32 30, S_VCC_LO
    R4_S_CBRANCH_EXECZ   %%sk_st
    R4_V_LSHRREV_B32_E32 21, R_IMM(5), 0            ; wave (0..3)
    R4_V_LSHLREV_B32_E32 21, R_IMM(2), 21           ; wave * 4
    R4_DS_STORE_B32      21, 22, 0x400
    R4_S_WAIT_DSCNT      0
%%sk_st:
    R4_S_MOV_B32         S_EXEC_LO, 30
    R4_S_BARRIER
    R4_DS_LOAD_B32       21, 24, 0x400
    R4_DS_LOAD_B32       22, 24, 0x404
    R4_DS_LOAD_B32       23, 24, 0x408
    R4_DS_LOAD_B32       %2, 24, 0x40C
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     21, R_VSRC(21), 22
    R4_V_ADD_F32_E32     23, R_VSRC(23), %2
    R4_V_ADD_F32_E32     %2, R_VSRC(21), 23
%endmacro

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=p0, s[6:7]=p1, s[8:9]=p2, s[10:11]=p3
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=p4, s[14:15]=p5, s[16:17]=p6, s[18:19]=p7
    R4_S_LOAD_B128       20, 0, 64                  ; s[20:21]=p8, s22=B, s23=mode
    R4_S_LOAD_B128       48, 0, 80                  ; s[48:49]=ring_base, s50=ring_stride, s51=ring_packed
    R4_S_WAIT_KMCNT      0

    ; Unpack ring_slot0 (s52) and ring_n (s53), ring_active flag (s54 = ring_base_lo | ring_base_hi)
    R4_S_OR_B32          54, 48, 49
    R4_S_MOV_B32_LIT     55, 0xFFFF
    R4_S_AND_B32         52, 51, 55                 ; s52 = ring_slot0
    R4_S_LSHR_B32        53, 51, R_IMM(16)          ; s53 = ring_n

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

    ; Optional per-token ring store
    R4_S_CMP_EQ_U32      54, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m0_skip_ring
    R4_S_MUL_I32         30, 52, 50
    R4_S_MUL_HI_U32      31, 52, 50
    R4_S_ADD_CO_U32      26, 48, 30
    R4_S_ADD_CO_CI_U32   27, 49, 31
    R4_GLOBAL_STORE_B32  2, 4, 26, 0
    R4_S_ADD_CO_U32      26, 26, 25
    R4_S_ADD_CO_CI_U32   27, 27, R_IMM(0)
    R4_GLOBAL_STORE_B32  2, 5, 26, 0
    R4_S_ADD_CO_U32      26, 26, 25
    R4_S_ADD_CO_CI_U32   27, 27, R_IMM(0)
    R4_GLOBAL_STORE_B32  2, 6, 26, 0
    R4_S_ADD_CO_U32      52, 52, R_IMM(1)
    R4_S_CMP_LT_U32      52, 53
    R4_S_CBRANCH_SCC1    .m0_skip_ring
    R4_S_SUB_CO_U32      52, 52, 53
.m0_skip_ring:

    R4_S_ADD_CO_U32      4, 4, 25
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_S_ADD_CO_U32      6, 6, 25
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_ADD_CO_U32      29, 29, R_IMM(1)
    R4_S_CMP_LT_U32      29, 22
    R4_S_CBRANCH_SCC1    .m0_tok

    ; Store final conv_state in-place when ring_base == 0
    R4_S_CMP_EQ_U32      54, R_IMM(0)
    R4_S_CBRANCH_SCC0    .done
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
; mode 1: VGPR-Resident GDN Delta128 Recurrence (48 WGs, 128 threads/WG)
;   S[0..127, j] stays in v[64..191] across all B tokens (0 global S traffic
;   inside token loop; 1 load before + 1 store after, or 1 store/tok to ring).
; ============================================================================
.mode1_delta128:
    ; s2 = hv (0..47), hk (s24) = hv / 3
    R4_S_MOV_B32_LIT     25, 0xAAAAAAAB
    R4_S_MUL_HI_U32      24, 2, 25
    R4_S_LSHR_B32        24, 24, R_IMM(1)           ; s24 = hk (0..15)

    R4_V_AND_B32_E32     4, R_IMM(31), 0            ; v4 = lane (0..31)
    R4_V_LSHLREV_B32_E32 20, R_IMM(2), 0            ; v20 = j * 4 (j = 0..127)
    R4_V_MOV_B32_E32     24, R_IMM(0)               ; v24 = 0 (for broadcast LDS loads)

    ; Load per-head static weights: neg_exp_a, dt_bias, norm_w[j]
    R4_S_LSHL_B32        25, 2, R_IMM(2)
    R4_S_ADD_CO_U32      16, 16, 25
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_S_LOAD_B32        26, 16, 0                  ; s26 = neg_exp_a[hv] f32

    R4_S_LSHL_B32        25, 2, R_IMM(1)
    R4_S_ADD_CO_U32      18, 18, 25
    R4_S_ADD_CO_CI_U32   19, 19, R_IMM(0)
    R4_V_MOV_B32_E32     25, R_IMM(0)
    R4_GLOBAL_LOAD_U16   26, 25, 18, 0              ; v26 = dt_bias[hv] bf16
    R4_V_LSHLREV_B32_E32 25, R_IMM(1), 0            ; j * 2
    R4_GLOBAL_LOAD_U16   27, 25, 20, 0              ; v27 = norm_w[j] bf16

    ; State base for head hv: s[14:15] += hv * 65536
    R4_S_LSHL_B32        25, 2, R_IMM(16)
    R4_S_ADD_CO_U32      14, 14, 25
    R4_S_ADD_CO_CI_U32   15, 15, R_IMM(0)

    ; Also pre-offset ring_base by hv * 65536 (if ring_base != 0)
    R4_S_CMP_EQ_U32      54, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m1_no_rboff
    R4_S_ADD_CO_U32      48, 48, 25
    R4_S_ADD_CO_CI_U32   49, 49, R_IMM(0)
.m1_no_rboff:

    ; Load S[0..127, j] into v[64..191] ONCE (16 bursts of 8 rows, 4096 B/burst)
    R4_S_MOV_B32         40, 14
    R4_S_MOV_B32         41, 15
    R4_S_MOV_B32_LIT     42, 4096
%assign _blk 0
%rep 16
%assign _r 0
%rep 8
    R4_GLOBAL_LOAD_B32   (64 + _blk * 8 + _r), 20, 40, (_r * 512)
%assign _r (_r + 1)
%endrep
%if _blk < 15
    R4_S_ADD_CO_U32      40, 40, 42
    R4_S_ADD_CO_CI_U32   41, 41, R_IMM(0)
%endif
%assign _blk (_blk + 1)
%endrep

    ; Pre-offset per-head I/O pointers while S loads are in flight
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

    R4_S_LSHL_B32        25, 24, R_IMM(9)           ; hk * 512
    R4_S_ADD_CO_U32      32, 6, 25
    R4_S_ADD_CO_CI_U32   33, 7, R_IMM(0)            ; q_ptr
    R4_S_MOV_B32_LIT     25, 8192
    R4_S_ADD_CO_U32      46, 32, 25
    R4_S_ADD_CO_CI_U32   47, 33, R_IMM(0)           ; k_ptr
    R4_S_MOV_B32_LIT     25, 16384
    R4_S_LSHL_B32        27, 2, R_IMM(9)
    R4_S_ADD_CO_U32      25, 25, 27
    R4_S_ADD_CO_U32      34, 6, 25
    R4_S_ADD_CO_CI_U32   35, 7, R_IMM(0)            ; v_ptr

    R4_S_WAIT_KMCNT      0
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 26, R_IMM(16), 26          ; v26 = dt_bias f32
    R4_V_LSHLREV_B32_E32 27, R_IMM(16), 27          ; v27 = norm_w[j] f32

    R4_S_MOV_B32         36, R_IMM(0)               ; tok = 0
.m1_tok:
    ; 1. Load q[hk,j], k[hk,j], v[hv,j], z[hv,j], a[hv], b[hv]
    R4_GLOBAL_LOAD_B32   1, 20, 32, 0               ; q[j]
    R4_GLOBAL_LOAD_B32   2, 20, 46, 0               ; k[j]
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
    R4_V_MUL_F32_LIT     18, 0x3DB504F3, 18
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
    R4_V_ADD_F32_E32     5, 37, 26                  ; x = a + dt_bias
    R4_V_MUL_F32_LIT     6, 0x3FB8AA3B, 5
    R4_V_EXP_F32_E32     6, R_VSRC(6)
    R4_V_ADD_F32_E32     6, R_F1, 6
    R4_V_LOG_F32_E32     6, R_VSRC(6)
    R4_V_MUL_F32_LIT     6, 0x3F317218, 6
    R4_S_MOV_B32_LIT     39, 0x41A00000             ; 20.0f
    R4_V_CMP_LT_F32_E32  39, 5
    R4_V_CNDMASK_B32_E32 6, R_VSRC(6), 5            ; softplus(a + dt_bias)
    R4_V_MUL_F32_E32     5, 26, 6                   ; neg_exp_a * softplus
    R4_V_MUL_F32_LIT     5, 0x3FB8AA3B, 5
    R4_V_EXP_F32_E32     5, R_VSRC(5)               ; v5 = g

    R4_V_MOV_B32_E32     6, 38
    R4_V_MUL_F32_LIT     6, 0xBFB8AA3B, 6
    R4_V_EXP_F32_E32     6, R_VSRC(6)
    R4_V_ADD_F32_E32     6, R_F1, 6
    R4_V_RCP_F32_E32     6, R_VSRC(6)               ; v6 = beta

    ; 3. Pass 1 (100% in VGPRs.): S[i,j] *= g; kv_mem = sum_i S[i,j] * k[i]
    R4_V_MOV_B32_E32     7, R_IMM(0)                ; kv_mem
%assign _i 0
%rep 32
    R4_DS_LOAD_B32       8,  24, (0x200 + (_i + 0) * 4)
    R4_DS_LOAD_B32       9,  24, (0x200 + (_i + 1) * 4)
    R4_DS_LOAD_B32       10, 24, (0x200 + (_i + 2) * 4)
    R4_DS_LOAD_B32       11, 24, (0x200 + (_i + 3) * 4)
    R4_S_WAIT_DSCNT      0
    R4_V_MUL_F32_E32     (64 + _i + 0), R_VSRC(64 + _i + 0), 5
    R4_V_MUL_F32_E32     (64 + _i + 1), R_VSRC(64 + _i + 1), 5
    R4_V_MUL_F32_E32     (64 + _i + 2), R_VSRC(64 + _i + 2), 5
    R4_V_MUL_F32_E32     (64 + _i + 3), R_VSRC(64 + _i + 3), 5
    R4_V_FMAC_F32_E32    7, R_VSRC(64 + _i + 0), 8
    R4_V_FMAC_F32_E32    7, R_VSRC(64 + _i + 1), 9
    R4_V_FMAC_F32_E32    7, R_VSRC(64 + _i + 2), 10
    R4_V_FMAC_F32_E32    7, R_VSRC(64 + _i + 3), 11
%assign _i (_i + 4)
%endrep

    ; delta = (v[j] - kv_mem) * beta
    R4_V_SUB_F32_E32     7, R_VSRC(3), 7
    R4_V_MUL_F32_E32     7, R_VSRC(7), 6            ; v7 = delta

    ; 4. Pass 2 (100% in VGPRs.): S[i,j] += k[i] * delta; out[j] = sum_i S[i,j] * q[i]
    R4_V_MOV_B32_E32     19, R_IMM(0)               ; out[j]
%assign _i 0
%rep 32
    R4_DS_LOAD_B32       8,  24, (0x200 + (_i + 0) * 4)
    R4_DS_LOAD_B32       9,  24, (0x200 + (_i + 1) * 4)
    R4_DS_LOAD_B32       10, 24, (0x200 + (_i + 2) * 4)
    R4_DS_LOAD_B32       11, 24, (0x200 + (_i + 3) * 4)
    R4_DS_LOAD_B32       12, 24, (0x000 + (_i + 0) * 4)
    R4_DS_LOAD_B32       13, 24, (0x000 + (_i + 1) * 4)
    R4_DS_LOAD_B32       14, 24, (0x000 + (_i + 2) * 4)
    R4_DS_LOAD_B32       15, 24, (0x000 + (_i + 3) * 4)
    R4_S_WAIT_DSCNT      0
    R4_V_FMAC_F32_E32    (64 + _i + 0), R_VSRC(8),  7
    R4_V_FMAC_F32_E32    (64 + _i + 1), R_VSRC(9),  7
    R4_V_FMAC_F32_E32    (64 + _i + 2), R_VSRC(10), 7
    R4_V_FMAC_F32_E32    (64 + _i + 3), R_VSRC(11), 7
    R4_V_FMAC_F32_E32    19, R_VSRC(64 + _i + 0), 12
    R4_V_FMAC_F32_E32    19, R_VSRC(64 + _i + 1), 13
    R4_V_FMAC_F32_E32    19, R_VSRC(64 + _i + 2), 14
    R4_V_FMAC_F32_E32    19, R_VSRC(64 + _i + 3), 15
%assign _i (_i + 4)
%endrep

    ; 5. RMSNorm(out, norm_w, eps=1e-6) * SIGMOID(z) [PLAIN SIGMOID for qwen4_exp]
    R4_V_MUL_F32_E32     17, R_VSRC(19), 19
    LDS_SUM_128          17, 18
    R4_V_MUL_F32_LIT     18, 0x3C000000, 18         ; * (1/128)
    R4_V_ADD_F32_LIT     18, 0x358637BD, 18         ; + 1e-6f
    R4_V_RSQ_F32_E32     18, R_VSRC(18)
    R4_V_MUL_F32_E32     19, R_VSRC(19), 18
    R4_V_MUL_F32_E32     19, R_VSRC(19), 27         ; * norm_w[j]

    R4_V_MUL_F32_LIT     16, 0xBFB8AA3B, 16
    R4_V_EXP_F32_E32     16, R_VSRC(16)
    R4_V_ADD_F32_E32     16, R_F1, 16
    R4_V_RCP_F32_E32     16, R_VSRC(16)
    R4_V_MUL_F32_E32     19, R_VSRC(19), 16
    R4_GLOBAL_STORE_B32  20, 19, 4, 0               ; gdn_out[tok, hv, j]

    ; Optional per-token ring store (MTP verify B = 2..4)
    R4_S_CMP_EQ_U32      54, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m1_skip_ring
    R4_S_MUL_I32         40, 52, 50
    R4_S_MUL_HI_U32      41, 52, 50
    R4_S_ADD_CO_U32      40, 48, 40
    R4_S_ADD_CO_CI_U32   41, 49, 41
    R4_S_MOV_B32_LIT     42, 4096
%assign _blk 0
%rep 16
%assign _r 0
%rep 8
    R4_GLOBAL_STORE_B32  20, (64 + _blk * 8 + _r), 40, (_r * 512)
%assign _r (_r + 1)
%endrep
%if _blk < 15
    R4_S_ADD_CO_U32      40, 40, 42
    R4_S_ADD_CO_CI_U32   41, 41, R_IMM(0)
%endif
%assign _blk (_blk + 1)
%endrep
    R4_S_ADD_CO_U32      52, 52, R_IMM(1)
    R4_S_CMP_LT_U32      52, 53
    R4_S_CBRANCH_SCC1    .m1_skip_ring
    R4_S_SUB_CO_U32      52, 52, 53
.m1_skip_ring:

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

    ; Store final S[0..127, j] ONCE back to s[14:15] when ring_base == 0
    R4_S_CMP_EQ_U32      54, R_IMM(0)
    R4_S_CBRANCH_SCC0    .done
    R4_S_MOV_B32         40, 14
    R4_S_MOV_B32         41, 15
    R4_S_MOV_B32_LIT     42, 4096
%assign _blk 0
%rep 16
%assign _r 0
%rep 8
    R4_GLOBAL_STORE_B32  20, (64 + _blk * 8 + _r), 40, (_r * 512)
%assign _r (_r + 1)
%endrep
%if _blk < 15
    R4_S_ADD_CO_U32      40, 40, 42
    R4_S_ADD_CO_CI_U32   41, 41, R_IMM(0)
%endif
%assign _blk (_blk + 1)
%endrep

.done:
    R4_S_ENDPGM
