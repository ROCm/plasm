; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; k_hy41_engram.asm - Hy4.1-Flash Engram dequant, head norms & 4-stream gate:
;   mode 0 (dequant_head_norm):
;     Input: raw_u8[B, 16, 98] (sym_i8_row: 96 signed i8 + 2-byte LE f16 scale),
;            head_norms[16, 96] bf16.
;     Output: u[B, 1536] f32.
;     For each (t, h): x[i] = float(i8(raw[t,h,i])) * float(f16(raw[t,h,96..97])),
;     u[t, h*96 + i] = RMSNorm(x, head_norms[h], engram_eps=1.1920929e-7).
;     grid_x = B * 16 * 32, block_x = 32 (3 elements/lane -> 96 dims), lds_bytes = 0
;   mode 1 (gate_apply):
;     Input: h[B, 4, 3072] f32 (updated in-place!), v[B, 3072] f32,
;            keys[4, B, 3072] f32 (stream c at keys + c*B*3072*4 + t*3072*4),
;            gamma[3072] bf16, norm_k[4, 3072] bf16, norm_q[4, 3072] bf16,
;            scales[4, 3072] bf16, live[B] f32.
;     Math per token t:
;       y = RMSNorm(v[t], gamma, engram_eps)
;       For c = 0..3:
;         kc = RMSNorm(keys[c, t], norm_k[c], engram_eps)
;         qc = RMSNorm(h[t, c],    norm_q[c], engram_eps)
;         d  = dot(kc, qc) / sqrt(3072.0)
;         g  = sigmoid(sign(d) * sqrt(max(|d|, 1e-6)))
;         h[t, c, j] += live[t] * (g + scales[c, j]) * y[j]
;     grid_x = B * 256, block_x = 256 (12 elements/thread -> 3072 dims), lds_bytes = 64
;
; Kernarg (96 B):
;   +0x00: u64 p0   (m0: u_out,        m1: h_inout)
;   +0x08: u64 p1   (m0: raw_u8,       m1: v_in)
;   +0x10: u64 p2   (m0: head_norms,   m1: keys_in [4, B, 3072])
;   +0x18: u64 p3   (m1: gamma)
;   +0x20: u64 p4   (m1: norm_k [4, 3072])
;   +0x28: u64 p5   (m1: norm_q [4, 3072])
;   +0x30: u64 p6   (m1: scales [4, 3072])
;   +0x38: u64 p7   (m1: live [B] f32)
;   +0x40: u32 B
;   +0x44: u32 mode (0 or 1)
;   +0x48: u64 reserved
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "hy41_gpu_isa.inc"

RDNA4_KERNEL_DESC 256, 96, 64, 56, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; wg_id
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=p0, s[6:7]=p1, s[8:9]=p2, s[10:11]=p3
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=p4, s[14:15]=p5, s[16:17]=p6, s[18:19]=p7
    R4_S_LOAD_B64        20, 0, 64                  ; s20=B, s21=mode
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_EQ_U32      21, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m0_deq
    R4_S_CMP_EQ_U32      21, R_IMM(1)
    R4_S_CBRANCH_SCC1    .m1_gate
    R4_S_ENDPGM

; ============================================================================
; Mode 0: sym_i8_row dequant + per-head RMSNorm (block_x=32, wg_id = t*16 + h)
; ============================================================================
.m0_deq:
    R4_S_LSHR_B32        22, 2, R_IMM(4)            ; t = wg_id >> 4
    R4_S_CMP_LT_U32      22, 20
    R4_S_CBRANCH_SCC0    .exit
    R4_S_AND_B32         23, 2, R_IMM(15)           ; h = wg_id & 15

    ; raw_u8 += wg_id * 98
    R4_S_MOV_B32_LIT     24, 98
    R4_S_MUL_I32         25, 2, 24
    R4_S_MUL_HI_U32      26, 2, 24
    R4_S_ADD_CO_U32      6, 6, 25
    R4_S_ADD_CO_CI_U32   7, 7, 26

    ; head_norms += h * 192 (96 bf16)
    R4_S_MOV_B32_LIT     24, 192
    R4_S_MUL_I32         25, 23, 24
    R4_S_ADD_CO_U32      8, 8, 25
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)

    ; u_out += wg_id * 384 (96 * 4)
    R4_S_MOV_B32_LIT     24, 384
    R4_S_MUL_I32         25, 2, 24
    R4_S_MUL_HI_U32      26, 2, 24
    R4_S_ADD_CO_U32      4, 4, 25
    R4_S_ADD_CO_CI_U32   5, 5, 26

    ; Load row scale f16 at raw_u8[96..97] (uniform across lane 0..31)
    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_GLOBAL_LOAD_U16   12, 3, 6, 96               ; raw u16 f16 bits
    ; Load 3 signed i8 values at indices lane, lane+32, lane+64
    R4_GLOBAL_LOAD_I8    8,  0, 6, 0
    R4_GLOBAL_LOAD_I8    9,  0, 6, 32
    R4_GLOBAL_LOAD_I8    10, 0, 6, 64
    ; Load 3 bf16 head_norms at lane*2, (lane+32)*2, (lane+64)*2
    R4_V_LSHLREV_B32_E32 4, R_IMM(1), 0             ; lane * 2
    R4_GLOBAL_LOAD_U16   13, 4, 8, 0
    R4_GLOBAL_LOAD_U16   14, 4, 8, 64
    R4_GLOBAL_LOAD_U16   15, 4, 8, 128
    R4_S_WAIT_LOADCNT    0

    R4_V_CVT_F32_F16_E32 12, R_VSRC(12)             ; v12 = f32 scale
    R4_V_CVT_F32_I32_E32 8,  R_VSRC(8)
    R4_V_CVT_F32_I32_E32 9,  R_VSRC(9)
    R4_V_CVT_F32_I32_E32 10, R_VSRC(10)
    R4_V_MUL_F32_E32     8,  R_VSRC(8),  12
    R4_V_MUL_F32_E32     9,  R_VSRC(9),  12
    R4_V_MUL_F32_E32     10, R_VSRC(10), 12

    ; Sum of squares across 96 elements (32 lanes * 3)
    R4_V_MUL_F32_E32     5, R_VSRC(8),  8
    R4_V_FMAC_F32_E32    5, R_VSRC(9),  9
    R4_V_FMAC_F32_E32    5, R_VSRC(10), 10
    R4_WAVE32_SUM_F32    5, 16
    R4_V_READFIRSTLANE_B32 27, 5
    R4_V_MOV_B32_E32     5, 27
    R4_V_MUL_F32_LIT     5, HY41_INV_96_EXACT, 5
    R4_V_ADD_F32_LIT     5, HY41_ENGRAM_EPS_F32, 5
    HY41_RSQ_NR_F32      6, 5, 16, 17               ; inv_rms

    R4_V_LSHLREV_B32_E32 13, R_IMM(16), 13
    R4_V_LSHLREV_B32_E32 14, R_IMM(16), 14
    R4_V_LSHLREV_B32_E32 15, R_IMM(16), 15
    R4_V_MUL_F32_E32     8,  R_VSRC(8),  6
    R4_V_MUL_F32_E32     9,  R_VSRC(9),  6
    R4_V_MUL_F32_E32     10, R_VSRC(10), 6
    R4_V_MUL_F32_E32     8,  R_VSRC(8),  13
    R4_V_MUL_F32_E32     9,  R_VSRC(9),  14
    R4_V_MUL_F32_E32     10, R_VSRC(10), 15

    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 0             ; lane * 4
    R4_GLOBAL_STORE_B32  3, 8,  4, 0
    R4_GLOBAL_STORE_B32  3, 9,  4, 128
    R4_GLOBAL_STORE_B32  3, 10, 4, 256
    R4_S_ENDPGM

; ============================================================================
; Mode 1: 4-stream Engram gate (block_x=256, wg_id = t, 12 dims/thread = 3072)
; ============================================================================
.m1_gate:
    R4_S_CMP_LT_U32      2, 20
    R4_S_CBRANCH_SCC0    .exit

    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; lane
    R4_V_LSHRREV_B32_E32 2, R_IMM(5),  0            ; wave
    R4_V_READFIRSTLANE_B32 22, 2                    ; s22 = wave

    ; Load live[t] -> s23 (uniform f32). If live[t] == 0.0f -> early exit!
    R4_S_LSHL_B32        24, 2, R_IMM(2)
    R4_S_ADD_CO_U32      18, 18, 24
    R4_S_ADD_CO_CI_U32   19, 19, R_IMM(0)
    R4_S_LOAD_B32        23, 18, 0
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_EQ_U32      23, R_IMM(0)
    R4_S_CBRANCH_SCC1    .exit

    ; Advance h by t * 49152, v by t * 12288, keys by t * 12288
    ; Stream stride in keys[4, B, 3072] is B * 12288 -> s[24:25]
    R4_S_MOV_B32_LIT     26, 49152
    R4_S_MUL_I32         28, 2, 26
    R4_S_MUL_HI_U32      29, 2, 26
    R4_S_ADD_CO_U32      4, 4, 28
    R4_S_ADD_CO_CI_U32   5, 5, 29

    R4_S_MOV_B32_LIT     27, 12288
    R4_S_MUL_I32         28, 2, 27
    R4_S_MUL_HI_U32      29, 2, 27
    R4_S_ADD_CO_U32      6, 6, 28                   ; v[t]
    R4_S_ADD_CO_CI_U32   7, 7, 29
    R4_S_ADD_CO_U32      8, 8, 28                   ; keys[0, t]
    R4_S_ADD_CO_CI_U32   9, 9, 29

    R4_S_MUL_I32         24, 20, 27                 ; keys_stream_stride lo
    R4_S_MUL_HI_U32      25, 20, 27                 ; keys_stream_stride hi

    ; Step 1: Load v[t] (12 floats/thread -> v[32:43]), RMSNorm with gamma (engram_eps) -> y in v[32:43]
    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 0             ; v3 = tid * 16
    R4_V_LSHLREV_B32_E32 4, R_IMM(3), 0             ; v4 = tid * 8 (4 bf16)
    R4_GLOBAL_LOAD_B128  32, 3, 6, 0
    R4_GLOBAL_LOAD_B128  36, 3, 6, 4096
    R4_GLOBAL_LOAD_B128  40, 3, 6, 8192
    R4_S_WAIT_LOADCNT    0

    R4_V_MOV_B32_E32     5, R_IMM(0)
%assign _k 0
%rep 12
    R4_V_FMAC_F32_E32    5, R_VSRC(32 + _k), (32 + _k)
%assign _k (_k + 1)
%endrep
    R4_WAVE32_SUM_F32    5, 6
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 30, S_VCC_LO
    R4_S_LSHL_B32        28, 22, R_IMM(2)
    R4_V_MOV_B32_E32     6, 28
    R4_DS_STORE_B32      6, 5, 0
    R4_S_MOV_B32         S_EXEC_LO, 30
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_DS_LOAD_B32       16, 6, 0
    R4_DS_LOAD_B32       17, 6, 4
    R4_DS_LOAD_B32       18, 6, 8
    R4_DS_LOAD_B32       19, 6, 12
    R4_DS_LOAD_B32       20, 6, 16
    R4_DS_LOAD_B32       21, 6, 20
    R4_DS_LOAD_B32       22, 6, 24
    R4_DS_LOAD_B32       23, 6, 28
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     20, R_VSRC(20), 21
    R4_V_ADD_F32_E32     22, R_VSRC(22), 23
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    R4_V_ADD_F32_E32     20, R_VSRC(20), 22
    R4_V_ADD_F32_E32     5,  R_VSRC(16), 20

    R4_V_MUL_F32_LIT     5, HY41_INV_3072_EXACT, 5
    R4_V_ADD_F32_LIT     5, HY41_ENGRAM_EPS_F32, 5
    HY41_RSQ_NR_F32      6, 5, 24, 25               ; inv_v
    R4_V_MUL_F32_E32     6, 23, 6                   ; pre-multiply live[t] * inv_v!

%assign _it 0
%rep 3
    R4_GLOBAL_LOAD_B64   16, 4, 10, (_it * 2048)    ; gamma bf16
    R4_S_WAIT_LOADCNT    0
    HY41_UNPACK_BF16X2   18, 19, 16
    HY41_UNPACK_BF16X2   20, 21, 17
    R4_V_MUL_F32_E32     (32 + _it * 4 + 0), R_VSRC(32 + _it * 4 + 0), 6
    R4_V_MUL_F32_E32     (32 + _it * 4 + 1), R_VSRC(32 + _it * 4 + 1), 6
    R4_V_MUL_F32_E32     (32 + _it * 4 + 2), R_VSRC(32 + _it * 4 + 2), 6
    R4_V_MUL_F32_E32     (32 + _it * 4 + 3), R_VSRC(32 + _it * 4 + 3), 6
    R4_V_MUL_F32_E32     (32 + _it * 4 + 0), R_VSRC(32 + _it * 4 + 0), 18
    R4_V_MUL_F32_E32     (32 + _it * 4 + 1), R_VSRC(32 + _it * 4 + 1), 19
    R4_V_MUL_F32_E32     (32 + _it * 4 + 2), R_VSRC(32 + _it * 4 + 2), 20
    R4_V_MUL_F32_E32     (32 + _it * 4 + 3), R_VSRC(32 + _it * 4 + 3), 21
%assign _it (_it + 1)
%endrep
    ; Now v[32:43] holds live[t] * y[d] !

    ; Step 2: Loop over 4 iHC streams c = 0..3
    R4_S_MOV_B32         31, R_IMM(0)               ; s31 = c = 0..3
    R4_S_MOV_B32_LIT     32, 6144                   ; 3072 * 2 B (bf16 norm/scale stride)

.stream_lp:
    ; Accumulate sq_k (v5), sq_q (v6), raw_dot = sum(k * q * nk * nq) (v7) in ONE pass!
    ; Notice: dot(RMS(k)*nk, RMS(q)*nq) = inv_k * inv_q * sum(k * q * nk * nq)!
    R4_V_MOV_B32_E32     5, R_IMM(0)                ; sq_k
    R4_V_MOV_B32_E32     6, R_IMM(0)                ; sq_q
    R4_V_MOV_B32_E32     7, R_IMM(0)                ; sum(k * q * nk * nq)

%assign _it 0
%rep 3
    R4_GLOBAL_LOAD_B128  8,  3, 8,  (_it * 4096)    ; k[0..3]
    R4_GLOBAL_LOAD_B128  16, 3, 4,  (_it * 4096)    ; q = h[t,c][0..3]
    R4_GLOBAL_LOAD_B64   24, 4, 12, (_it * 2048)    ; norm_k bf16
    R4_GLOBAL_LOAD_B64   26, 4, 14, (_it * 2048)    ; norm_q bf16
    R4_S_WAIT_LOADCNT    0
    HY41_UNPACK_BF16X2   28, 29, 24
    HY41_UNPACK_BF16X2   30, 31, 25
    HY41_UNPACK_BF16X2   44, 45, 26
    HY41_UNPACK_BF16X2   46, 47, 27
%assign _k 0
%rep 4
    R4_V_FMAC_F32_E32    5, R_VSRC(8 + _k),  (8 + _k)
    R4_V_FMAC_F32_E32    6, R_VSRC(16 + _k), (16 + _k)
    R4_V_MUL_F32_E32     48, R_VSRC(8 + _k), (28 + _k)
    R4_V_MUL_F32_E32     49, R_VSRC(16 + _k), (44 + _k)
    R4_V_FMAC_F32_E32    7, R_VSRC(48), 49
%assign _k (_k + 1)
%endrep
%assign _it (_it + 1)
%endrep

    ; Reduce sq_k (v5), sq_q (v6), raw_dot (v7) across 8 waves via LDS
    R4_WAVE32_SUM_F32    5, 48
    R4_WAVE32_SUM_F32    6, 48
    R4_WAVE32_SUM_F32    7, 48
    R4_S_BARRIER
    ; Wait: LDS has 64 bytes — reuse 3 consecutive reductions or bump LDS to 128 B!
    ; Bump LDS to 128 B? Let's reduce sequentially (only 3 scalars, 32 B each -> 0..31, 32..63? Wait 64B holds 2!)
    ; Even cleaner: reduce v5 & v6 at LDS[0..31] and LDS[32..63], read them, barrier, then v7 at LDS[0..31]!
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 30, S_VCC_LO
    R4_S_LSHL_B32        28, 22, R_IMM(2)
    R4_V_MOV_B32_E32     48, 28
    R4_DS_STORE_B32      48, 5, 0
    R4_DS_STORE_B32      48, 6, 32
    R4_S_MOV_B32         S_EXEC_LO, 30
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     48, R_IMM(0)
    R4_DS_LOAD_B32       16, 48, 0
    R4_DS_LOAD_B32       17, 48, 4
    R4_DS_LOAD_B32       18, 48, 8
    R4_DS_LOAD_B32       19, 48, 12
    R4_DS_LOAD_B32       20, 48, 16
    R4_DS_LOAD_B32       21, 48, 20
    R4_DS_LOAD_B32       22, 48, 24
    R4_DS_LOAD_B32       23, 48, 28
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     20, R_VSRC(20), 21
    R4_V_ADD_F32_E32     22, R_VSRC(22), 23
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    R4_V_ADD_F32_E32     20, R_VSRC(20), 22
    R4_V_ADD_F32_E32     5,  R_VSRC(16), 20         ; total sq_k

    R4_DS_LOAD_B32       16, 48, 32
    R4_DS_LOAD_B32       17, 48, 36
    R4_DS_LOAD_B32       18, 48, 40
    R4_DS_LOAD_B32       19, 48, 44
    R4_DS_LOAD_B32       20, 48, 48
    R4_DS_LOAD_B32       21, 48, 52
    R4_DS_LOAD_B32       22, 48, 56
    R4_DS_LOAD_B32       23, 48, 60
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     20, R_VSRC(20), 21
    R4_V_ADD_F32_E32     22, R_VSRC(22), 23
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    R4_V_ADD_F32_E32     20, R_VSRC(20), 22
    R4_V_ADD_F32_E32     6,  R_VSRC(16), 20         ; total sq_q
    R4_S_BARRIER

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 30, S_VCC_LO
    R4_S_LSHL_B32        28, 22, R_IMM(2)
    R4_V_MOV_B32_E32     48, 28
    R4_DS_STORE_B32      48, 7, 0
    R4_S_MOV_B32         S_EXEC_LO, 30
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     48, R_IMM(0)
    R4_DS_LOAD_B32       16, 48, 0
    R4_DS_LOAD_B32       17, 48, 4
    R4_DS_LOAD_B32       18, 48, 8
    R4_DS_LOAD_B32       19, 48, 12
    R4_DS_LOAD_B32       20, 48, 16
    R4_DS_LOAD_B32       21, 48, 20
    R4_DS_LOAD_B32       22, 48, 24
    R4_DS_LOAD_B32       23, 48, 28
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     20, R_VSRC(20), 21
    R4_V_ADD_F32_E32     22, R_VSRC(22), 23
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    R4_V_ADD_F32_E32     20, R_VSRC(20), 22
    R4_V_ADD_F32_E32     7,  R_VSRC(16), 20         ; total raw_dot

    ; inv_k, inv_q, d = raw_dot * inv_k * inv_q / sqrt(3072)
    R4_V_MUL_F32_LIT     5, HY41_INV_3072_EXACT, 5
    R4_V_ADD_F32_LIT     5, HY41_ENGRAM_EPS_F32, 5
    HY41_RSQ_NR_F32      50, 5, 48, 49              ; inv_k (dst != src)
    R4_V_MUL_F32_LIT     6, HY41_INV_3072_EXACT, 6
    R4_V_ADD_F32_LIT     6, HY41_ENGRAM_EPS_F32, 6
    HY41_RSQ_NR_F32      51, 6, 48, 49              ; inv_q (dst != src)
    R4_V_MUL_F32_E32     7, R_VSRC(7), 50
    R4_V_MUL_F32_E32     7, R_VSRC(7), 51
    R4_V_MUL_F32_LIT     7, HY41_INV_SQRT_3072, 7   ; v7 = d_c

    ; g_c = sigmoid(sign(d_c) * sqrt(max(|d_c|, 1e-6)))
    R4_V_AND_B32_LIT     48, 0x7FFFFFFF, 7          ; |d_c|
    R4_V_AND_B32_LIT     49, 0x80000000, 7          ; sign bit of d_c
    R4_V_MAX_NUM_F32_LIT 48, HY41_HC_EPS_F32, 48    ; max(|d_c|, 1e-6)
    R4_V_SQRT_F32_E32    48, R_VSRC(48)             ; sqrt(...)
    ; If d_c == 0.0f -> sign(0) = 0.0f! Check d_c == 0:
    R4_V_OR_B32_E32      48, R_VSRC(48), 49         ; apply sign bit
    R4_V_MOV_B32_E32     50, R_IMM(0)
    R4_V_CMP_EQ_F32_E32  R_IMM(0), 7                ; d_c == 0.0f
    R4_V_CNDMASK_B32_E32 48, R_VSRC(48), 50         ; 0.0f if d_c == 0
    HY41_SIGMOID_F32     50, 48, 51                 ; v50 = g_c

    ; Update h[t, c, j] += (g_c + scales[c, j]) * (live[t] * y[j])
%assign _it 0
%rep 3
    R4_GLOBAL_LOAD_B128  16, 3, 4,  (_it * 4096)    ; h[t, c]
    R4_GLOBAL_LOAD_B64   24, 4, 16, (_it * 2048)    ; scales[c] bf16
    R4_S_WAIT_LOADCNT    0
    HY41_UNPACK_BF16X2   28, 29, 24
    HY41_UNPACK_BF16X2   30, 31, 25
%assign _k 0
%rep 4
    R4_V_ADD_F32_E32     (28 + _k), R_VSRC(50), (28 + _k) ; g_c + scale
    R4_V_FMAC_F32_E32    (16 + _k), R_VSRC(28 + _k), (32 + _it * 4 + _k)
%assign _k (_k + 1)
%endrep
    R4_GLOBAL_STORE_B128 3, 16, 4, (_it * 4096)
%assign _it (_it + 1)
%endrep

    ; Advance pointers for next stream c+1
    R4_S_ADD_CO_U32      4, 4, 27                   ; h += 12288
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_S_ADD_CO_U32      8, 8, 24                   ; keys += B * 12288
    R4_S_ADD_CO_CI_U32   9, 9, 25
    R4_S_ADD_CO_U32      12, 12, 32                 ; norm_k += 6144
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)
    R4_S_ADD_CO_U32      14, 14, 32                 ; norm_q += 6144
    R4_S_ADD_CO_CI_U32   15, 15, R_IMM(0)
    R4_S_ADD_CO_U32      16, 16, 32                 ; scales += 6144
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)

    R4_S_ADD_CO_U32      31, 31, R_IMM(1)
    R4_S_CMP_LT_U32      31, R_IMM(4)
    R4_S_CBRANCH_SCC1    .stream_lp

.exit:
    R4_S_ENDPGM
