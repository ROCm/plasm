; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; k_hy41_ihc_pre.asm - 4-stream iHC pre/post mix + collapse + RMSNorm.
; Handles sublayer mix (is_head=0, M=8 rows in hc_fn) and final readout
; hc_head (is_head=1, M=4 rows in hc_head_fn). Supports B >= 1.
;
; Math (D = 3072, HC = 4, flat = reshape(h[t], [12288])):
;   rsq  = rsqrt(mean(flat^2) + 1e-5)
;   m[r] = dot(flat, hc_fn[r]) * rsq
;   pre[0..3]  = sigmoid(m[0..3] * scale[0] + base[0..3]) + 1e-6
;   post[0..3] = 2.0 * sigmoid(m[4..7] * scale[1] + base[4..7]) + 1e-6 (if .is_head)
;   x[d]       = sum_{c=0..3} pre[c] * h[t, c, d]
;   x_norm[d]  = x[d] * rsqrt(mean(x^2) + 1e-5) * bf16_to_f32(norm_w[d])
;
; Kernarg (64 B):
;   +0x00: u64 x_norm_out ([B, 3072] f32; or part_buf[36] f32 in mode=1)
;   +0x08: u64 post_out   ([B, 4] f32; unused if is_head=1 or mode=1)
;   +0x10: u64 h_in       ([B, 4, 3072] f32)
;   +0x18: u64 hc_fn      ([8 or 4, 12288] f32; or part_buf[36] f32 in mode=2)
;   +0x20: u64 hc_base    ([8 or 4] f32)
;   +0x28: u64 hc_scale   ([2 or 1] f32)
;   +0x30: u64 norm_w     ([3072] bf16)
;   +0x38: u32 B
;   +0x3C: u32 flags      (bit0: is_head; bits2:1: 0=single-pass, 1=B1-pass1, 2=B1-pass2)
;
; Launch:
;   mode=0: block_x = 256, grid_x = B * 256, lds_bytes = 512
;   mode=1: block_x = 256, grid_x = (is_head ? 16 : 32) * 256, lds_bytes = 512
;   mode=2: block_x = 256, grid_x = 256, lds_bytes = 512
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "hy41_gpu_isa.inc"

RDNA4_KERNEL_DESC 256, 64, 512, 48, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = wg_id
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=x_out/part, s[6:7]=post_out, s[8:9]=h_in, s[10:11]=hc_fn/part
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=base, s[14:15]=scale, s[16:17]=norm_w, s18=B, s19=flags
    R4_S_WAIT_KMCNT      0

    R4_S_LSHR_B32        31, 19, R_IMM(1)           ; s31 = mode (0, 1, 2)
    R4_S_AND_B32         19, 19, R_IMM(1)           ; s19 = is_head (0 or 1)
    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2, R_IMM(5),  0            ; v2 = wave (0..7)
    R4_V_READFIRSTLANE_B32 20, 2                    ; s20 = wave

    R4_S_CMP_EQ_U32      31, R_IMM(1)
    R4_S_CBRANCH_SCC1    .b1_pass1
    R4_S_CMP_EQ_U32      31, R_IMM(2)
    R4_S_CBRANCH_SCC1    .b1_pass2

    R4_S_CMP_LT_U32      2, 18
    R4_S_CBRANCH_SCC0    .exit

    ; Advance h_in by t * 49152 (12288 * 4)
    R4_S_MOV_B32_LIT     21, 49152
    R4_S_MUL_I32         22, 2, 21
    R4_S_MUL_HI_U32      23, 2, 21
    R4_S_ADD_CO_U32      8, 8, 22
    R4_S_ADD_CO_CI_U32   9, 9, 23

    ; Advance x_norm_out by t * 12288 (3072 * 4)
    R4_S_MOV_B32_LIT     24, 12288
    R4_S_MUL_I32         22, 2, 24
    R4_S_MUL_HI_U32      23, 2, 24
    R4_S_ADD_CO_U32      4, 4, 22
    R4_S_ADD_CO_CI_U32   5, 5, 23

    ; Advance post_out by t * 16
    R4_S_LSHL_B32        22, 2, R_IMM(4)
    R4_S_LSHR_B32        23, 2, R_IMM(28)
    R4_S_ADD_CO_U32      6, 6, 22
    R4_S_ADD_CO_CI_U32   7, 7, 23

    ; Zero accumulators: v4=sq_flat, v8..v15=dot[0..7]
    R4_V_MOV_B32_E32     4, R_IMM(0)
%assign _r 0
%rep 8
    R4_V_MOV_B32_E32     (8 + _r), R_IMM(0)
%assign _r (_r + 1)
%endrep

    ; Row stride in hc_fn = 49152 bytes. Precompute 8 row base ptrs?
    ; Better: keep base s[10:11], use s[28:29] running ptr inside 12-iter loop (48 floats/thread).
    ; 12288 / (256 * 4) = 12 iterations of b128 per thread.
    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 0             ; v3 = tid * 16 (byte off within 4096B chunk)
    R4_S_MOV_B32         25, R_IMM(0)               ; iter = 0..11
    R4_S_MOV_B32_LIT     26, 4096                   ; chunk stride = 256 * 16 B

.pass1_lp:
    ; Load h_flat[chunk + tid*4 .. +3] -> v[16:19]
    R4_GLOBAL_LOAD_B128  16, 3, 8, 0
    R4_S_WAIT_LOADCNT    0
    ; Accumulate sq_flat
    R4_V_FMAC_F32_E32    4, R_VSRC(16), 16
    R4_V_FMAC_F32_E32    4, R_VSRC(17), 17
    R4_V_FMAC_F32_E32    4, R_VSRC(18), 18
    R4_V_FMAC_F32_E32    4, R_VSRC(19), 19

    ; Dot with hc_fn rows 0..3 (always) and 4..7 (if is_head == 0)
    R4_S_MOV_B32         28, 10
    R4_S_MOV_B32         29, 11
%assign _r 0
%rep 4
    R4_GLOBAL_LOAD_B128  20, 3, 28, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_FMAC_F32_E32    (8 + _r), R_VSRC(16), 20
    R4_V_FMAC_F32_E32    (8 + _r), R_VSRC(17), 21
    R4_V_FMAC_F32_E32    (8 + _r), R_VSRC(18), 22
    R4_V_FMAC_F32_E32    (8 + _r), R_VSRC(19), 23
    R4_S_ADD_CO_U32      28, 28, 21                 ; +49152
    R4_S_ADD_CO_CI_U32   29, 29, R_IMM(0)
%assign _r (_r + 1)
%endrep

    R4_S_CMP_EQ_U32      19, R_IMM(0)               ; is_head == 0?
    R4_S_CBRANCH_SCC0    .pass1_next
%assign _r 4
%rep 4
    R4_GLOBAL_LOAD_B128  20, 3, 28, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_FMAC_F32_E32    (8 + _r), R_VSRC(16), 20
    R4_V_FMAC_F32_E32    (8 + _r), R_VSRC(17), 21
    R4_V_FMAC_F32_E32    (8 + _r), R_VSRC(18), 22
    R4_V_FMAC_F32_E32    (8 + _r), R_VSRC(19), 23
    R4_S_ADD_CO_U32      28, 28, 21
    R4_S_ADD_CO_CI_U32   29, 29, R_IMM(0)
%assign _r (_r + 1)
%endrep

.pass1_next:
    R4_V_ADD_NC_U32_E32  3, 26, 3                   ; v3 += 4096
    R4_S_ADD_CO_U32      25, 25, R_IMM(1)
    R4_S_CMP_LT_U32      25, R_IMM(12)
    R4_S_CBRANCH_SCC1    .pass1_lp

    ; Reduce sq_flat (v4) and dot[0..7] (v8..v15) across 8 waves via LDS
    ; LDS layout: slot k in [0..8], 8 wave partials at offset (k*32 + wave*4)
    R4_WAVE32_SUM_F32    4, 24
%assign _r 0
%rep 8
    R4_WAVE32_SUM_F32    (8 + _r), 24
%assign _r (_r + 1)
%endrep

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1                ; lane == 0
    R4_S_AND_SAVEEXEC_B32 30, S_VCC_LO
    R4_S_LSHL_B32        22, 20, R_IMM(2)           ; wave * 4
    R4_V_MOV_B32_E32     25, 22
    R4_DS_STORE_B32      25, 4, 0                   ; sq_flat at [0..31]
%assign _r 0
%rep 8
    R4_DS_STORE_B32      25, (8 + _r), (32 + _r * 32)
%assign _r (_r + 1)
%endrep
    R4_S_MOV_B32         S_EXEC_LO, 30
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Wave 0 lane 0 computes rsq, pre[0..3], post[0..3], stores pre[0..3] to LDS[320..335]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 30, S_VCC_LO
    R4_V_MOV_B32_E32     25, R_IMM(0)
    ; Sum 8 waves for sq_flat -> v4
    R4_DS_LOAD_B32       16, 25, 0
    R4_DS_LOAD_B32       17, 25, 4
    R4_DS_LOAD_B32       18, 25, 8
    R4_DS_LOAD_B32       19, 25, 12
    R4_DS_LOAD_B32       20, 25, 16
    R4_DS_LOAD_B32       21, 25, 20
    R4_DS_LOAD_B32       22, 25, 24
    R4_DS_LOAD_B32       23, 25, 28
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     20, R_VSRC(20), 21
    R4_V_ADD_F32_E32     22, R_VSRC(22), 23
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    R4_V_ADD_F32_E32     20, R_VSRC(20), 22
    R4_V_ADD_F32_E32     4,  R_VSRC(16), 20         ; v4 = sum(flat^2)

    ; rsq = rsqrt(v4 / 12288.0 + 1e-5) -> v5
    R4_V_MUL_F32_LIT     4, HY41_INV_12288_EXACT, 4
    R4_V_ADD_F32_LIT     4, HY41_RMS_EPS_F32, 4
    HY41_RSQ_NR_F32      5, 4, 26, 27               ; v5 = rsq

    ; Load hc_scale[0] -> v6, hc_scale[1] -> v7 (if .is_head)
    R4_GLOBAL_LOAD_B32   6, 25, 14, 0
    R4_S_CMP_EQ_U32      19, R_IMM(0)
    R4_S_CBRANCH_SCC0    .ld_s0_only
    R4_GLOBAL_LOAD_B32   7, 25, 14, 4
.ld_s0_only:
    R4_S_WAIT_LOADCNT    0

    ; Compute pre[0..3] and store at LDS[320..335]
%assign _r 0
%rep 4
    R4_DS_LOAD_B32       16, 25, (32 + _r * 32 + 0)
    R4_DS_LOAD_B32       17, 25, (32 + _r * 32 + 4)
    R4_DS_LOAD_B32       18, 25, (32 + _r * 32 + 8)
    R4_DS_LOAD_B32       19, 25, (32 + _r * 32 + 12)
    R4_DS_LOAD_B32       20, 25, (32 + _r * 32 + 16)
    R4_DS_LOAD_B32       21, 25, (32 + _r * 32 + 20)
    R4_DS_LOAD_B32       22, 25, (32 + _r * 32 + 24)
    R4_DS_LOAD_B32       23, 25, (32 + _r * 32 + 28)
    R4_GLOBAL_LOAD_B32   24, 25, 12, (_r * 4)       ; base[_r]
    R4_S_WAIT_LOADCNT_DSCNT 0
    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     20, R_VSRC(20), 21
    R4_V_ADD_F32_E32     22, R_VSRC(22), 23
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    R4_V_ADD_F32_E32     20, R_VSRC(20), 22
    R4_V_ADD_F32_E32     16, R_VSRC(16), 20         ; dot[_r]
    R4_V_MUL_F32_E32     16, R_VSRC(16), 5          ; m[_r] = dot * rsq
    R4_V_FMA_F32         16, R_VSRC(16), R_VSRC(6), R_VSRC(24) ; m*scale[0] + base[_r]
    HY41_SIGMOID_F32     16, 16, 26
    R4_V_ADD_F32_LIT     16, HY41_HC_EPS_F32, 16    ; + hc_eps
    R4_DS_STORE_B32      25, 16, (320 + _r * 4)
%assign _r (_r + 1)
%endrep

    ; If .is_head, compute post[0..3] and write to global post_out[t, 0..3]
    R4_S_CMP_EQ_U32      19, R_IMM(0)
    R4_S_CBRANCH_SCC0    .post_done
%assign _r 0
%rep 4
    R4_DS_LOAD_B32       16, 25, (32 + (4 + _r) * 32 + 0)
    R4_DS_LOAD_B32       17, 25, (32 + (4 + _r) * 32 + 4)
    R4_DS_LOAD_B32       18, 25, (32 + (4 + _r) * 32 + 8)
    R4_DS_LOAD_B32       19, 25, (32 + (4 + _r) * 32 + 12)
    R4_DS_LOAD_B32       20, 25, (32 + (4 + _r) * 32 + 16)
    R4_DS_LOAD_B32       21, 25, (32 + (4 + _r) * 32 + 20)
    R4_DS_LOAD_B32       22, 25, (32 + (4 + _r) * 32 + 24)
    R4_DS_LOAD_B32       23, 25, (32 + (4 + _r) * 32 + 28)
    R4_GLOBAL_LOAD_B32   24, 25, 12, ((4 + _r) * 4) ; base[4+_r]
    R4_S_WAIT_LOADCNT_DSCNT 0
    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     20, R_VSRC(20), 21
    R4_V_ADD_F32_E32     22, R_VSRC(22), 23
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    R4_V_ADD_F32_E32     20, R_VSRC(20), 22
    R4_V_ADD_F32_E32     16, R_VSRC(16), 20
    R4_V_MUL_F32_E32     16, R_VSRC(16), 5
    R4_V_FMA_F32         16, R_VSRC(16), R_VSRC(7), R_VSRC(24) ; m*scale[1] + base[4+_r]
    HY41_SIGMOID_F32     16, 16, 26
    R4_V_MUL_F32_E32     16, R_F2, 16               ; * hc_magnitude (2.0)
    R4_V_ADD_F32_LIT     16, HY41_HC_EPS_F32, 16    ; + hc_eps
    R4_GLOBAL_STORE_B32  25, 16, 6, (_r * 4)
%assign _r (_r + 1)
%endrep
.post_done:
    R4_S_MOV_B32         S_EXEC_LO, 30
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Pass 2: Collapse x[d] = sum_c pre[c] * h[t, c, d] (12 floats/thread -> v[32:43])
.do_collapse:
    ; Load pre[0..3] from LDS[320..335] into v[8:11]
    R4_V_MOV_B32_E32     25, R_IMM(0)
    R4_DS_LOAD_B32       8,  25, 320
    R4_DS_LOAD_B32       9,  25, 324
    R4_DS_LOAD_B32       10, 25, 328
    R4_DS_LOAD_B32       11, 25, 332
    R4_S_WAIT_DSCNT      0

    ; 3 iterations of 4 floats/thread (1024 floats/iter across 256 threads, 3 * 1024 = 3072)
    ; Stream stride in h_in = 12288 bytes (s24)
    R4_V_MOV_B32_E32     4, R_IMM(0)                ; v4 = sum(x^2)
    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 0             ; v3 = tid * 16 (0..4080)
%assign _it 0
%rep 3
    ; Stream 0
    R4_GLOBAL_LOAD_B128  16, 3, 8, (_it * 4096)
    ; Stream 1 (+12288)
    R4_GLOBAL_LOAD_B128  20, 3, 8, (12288 + _it * 4096)
    ; Stream 2 (+24576)
    R4_GLOBAL_LOAD_B128  24, 3, 8, (24576 + _it * 4096)
    ; Stream 3 (+36864)
    R4_GLOBAL_LOAD_B128  28, 3, 8, (36864 + _it * 4096)
    R4_S_WAIT_LOADCNT    0
%assign _k 0
%rep 4
    R4_V_MUL_F32_E32     (32 + _it * 4 + _k), R_VSRC(8),  (16 + _k)
    R4_V_FMAC_F32_E32    (32 + _it * 4 + _k), R_VSRC(9),  (20 + _k)
    R4_V_FMAC_F32_E32    (32 + _it * 4 + _k), R_VSRC(10), (24 + _k)
    R4_V_FMAC_F32_E32    (32 + _it * 4 + _k), R_VSRC(11), (28 + _k)
    R4_V_FMAC_F32_E32    4, R_VSRC(32 + _it * 4 + _k), (32 + _it * 4 + _k)
%assign _k (_k + 1)
%endrep
%assign _it (_it + 1)
%endrep

    ; Reduce sum(x^2) across 256 threads
    R4_WAVE32_SUM_F32    4, 16
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 30, S_VCC_LO
    R4_S_LSHL_B32        22, 20, R_IMM(2)
    R4_V_MOV_B32_E32     25, 22
    R4_DS_STORE_B32      25, 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 30
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     25, R_IMM(0)
    R4_DS_LOAD_B32       16, 25, 0
    R4_DS_LOAD_B32       17, 25, 4
    R4_DS_LOAD_B32       18, 25, 8
    R4_DS_LOAD_B32       19, 25, 12
    R4_DS_LOAD_B32       20, 25, 16
    R4_DS_LOAD_B32       21, 25, 20
    R4_DS_LOAD_B32       22, 25, 24
    R4_DS_LOAD_B32       23, 25, 28
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     20, R_VSRC(20), 21
    R4_V_ADD_F32_E32     22, R_VSRC(22), 23
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    R4_V_ADD_F32_E32     20, R_VSRC(20), 22
    R4_V_ADD_F32_E32     4,  R_VSRC(16), 20         ; sum(x^2)

    R4_V_MUL_F32_LIT     4, HY41_INV_3072_EXACT, 4
    R4_V_ADD_F32_LIT     4, HY41_RMS_EPS_F32, 4
    HY41_RSQ_NR_F32      5, 4, 26, 27               ; v5 = inv_x

    ; Multiply by norm_w (BF16) and store x_norm_out[t, d]
    R4_V_LSHLREV_B32_E32 12, R_IMM(3), 0            ; v12 = tid * 8 (bf16 byte off)
%assign _it 0
%rep 3
    R4_GLOBAL_LOAD_B64   16, 12, 16, (_it * 2048)   ; 4 bf16 norm weights
    R4_S_WAIT_LOADCNT    0
    HY41_UNPACK_BF16X2   18, 19, 16
    HY41_UNPACK_BF16X2   20, 21, 17
    R4_V_MUL_F32_E32     (32 + _it * 4 + 0), R_VSRC(32 + _it * 4 + 0), 5
    R4_V_MUL_F32_E32     (32 + _it * 4 + 1), R_VSRC(32 + _it * 4 + 1), 5
    R4_V_MUL_F32_E32     (32 + _it * 4 + 2), R_VSRC(32 + _it * 4 + 2), 5
    R4_V_MUL_F32_E32     (32 + _it * 4 + 3), R_VSRC(32 + _it * 4 + 3), 5
    R4_V_MUL_F32_E32     (32 + _it * 4 + 0), R_VSRC(32 + _it * 4 + 0), 18
    R4_V_MUL_F32_E32     (32 + _it * 4 + 1), R_VSRC(32 + _it * 4 + 1), 19
    R4_V_MUL_F32_E32     (32 + _it * 4 + 2), R_VSRC(32 + _it * 4 + 2), 20
    R4_V_MUL_F32_E32     (32 + _it * 4 + 3), R_VSRC(32 + _it * 4 + 3), 21
    R4_GLOBAL_STORE_B128 3, (32 + _it * 4), 4, (_it * 4096)
%assign _it (_it + 1)
%endrep

.exit:
    R4_S_ENDPGM

; ============================================================================
; Mode 1 (B=1 Parallel Pass 1): 32 WGs (is_head=0) or 16 WGs (is_head=1).
; wg_id = r * 4 + sp (r=0..7 or 0..3, sp=0..3 -> 3072 floats = 12288 B / WG).
; Writes dot_part[r*4+sp] to part_buf[r*4+sp], and if r==0 sq_part[sp] to part_buf[32+sp].
; ============================================================================
.b1_pass1:
    R4_S_LSHR_B32        21, 2, R_IMM(2)            ; s21 = r (0..7)
    R4_S_AND_B32         22, 2, R_IMM(3)            ; s22 = sp (0..3)
    ; h_in += sp * 12288; hc_fn += r * 49152 + sp * 12288
    R4_S_MOV_B32_LIT     23, 12288
    R4_S_MUL_I32         24, 22, 23                 ; sp * 12288
    R4_S_ADD_CO_U32      8, 8, 24
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_MOV_B32_LIT     25, 49152
    R4_S_MUL_I32         26, 21, 25                 ; r * 49152
    R4_S_ADD_CO_U32      26, 26, 24                 ; r*49152 + sp*12288
    R4_S_ADD_CO_U32      10, 10, 26
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

    R4_V_MOV_B32_E32     4, R_IMM(0)                ; sq_acc
    R4_V_MOV_B32_E32     8, R_IMM(0)                ; dot_acc
    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 0             ; tid * 16 (0..4080)
%assign _it 0
%rep 3
    R4_GLOBAL_LOAD_B128  16, 3, 8,  (_it * 4096)
    R4_GLOBAL_LOAD_B128  20, 3, 10, (_it * 4096)
    R4_S_WAIT_LOADCNT    0
    R4_V_FMAC_F32_E32    8, R_VSRC(16), 20
    R4_V_FMAC_F32_E32    8, R_VSRC(17), 21
    R4_V_FMAC_F32_E32    8, R_VSRC(18), 22
    R4_V_FMAC_F32_E32    8, R_VSRC(19), 23
    R4_V_FMAC_F32_E32    4, R_VSRC(16), 16
    R4_V_FMAC_F32_E32    4, R_VSRC(17), 17
    R4_V_FMAC_F32_E32    4, R_VSRC(18), 18
    R4_V_FMAC_F32_E32    4, R_VSRC(19), 19
%assign _it (_it + 1)
%endrep

    R4_WAVE32_SUM_F32    8, 24
    R4_WAVE32_SUM_F32    4, 24
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 30, S_VCC_LO
    R4_S_LSHL_B32        23, 20, R_IMM(2)
    R4_V_MOV_B32_E32     25, 23
    R4_DS_STORE_B32      25, 8, 0
    R4_DS_STORE_B32      25, 4, 32
    R4_S_MOV_B32         S_EXEC_LO, 30
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 30, S_VCC_LO
    R4_V_MOV_B32_E32     25, R_IMM(0)
    R4_DS_LOAD_B32       16, 25, 0
    R4_DS_LOAD_B32       17, 25, 4
    R4_DS_LOAD_B32       18, 25, 8
    R4_DS_LOAD_B32       19, 25, 12
    R4_DS_LOAD_B32       20, 25, 16
    R4_DS_LOAD_B32       21, 25, 20
    R4_DS_LOAD_B32       22, 25, 24
    R4_DS_LOAD_B32       23, 25, 28
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     20, R_VSRC(20), 21
    R4_V_ADD_F32_E32     22, R_VSRC(22), 23
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    R4_V_ADD_F32_E32     20, R_VSRC(20), 22
    R4_V_ADD_F32_E32     8,  R_VSRC(16), 20         ; dot_part[wg_id]
    R4_S_LSHL_B32        23, 2, R_IMM(2)
    R4_V_MOV_B32_E32     26, 23
    R4_GLOBAL_STORE_B32  26, 8, 4, 0

    R4_S_CMP_EQ_U32      21, R_IMM(0)               ; r == 0 -> also store sq_part[sp]
    R4_S_CBRANCH_SCC0    .p1_done
    R4_DS_LOAD_B32       16, 25, 32
    R4_DS_LOAD_B32       17, 25, 36
    R4_DS_LOAD_B32       18, 25, 40
    R4_DS_LOAD_B32       19, 25, 44
    R4_DS_LOAD_B32       20, 25, 48
    R4_DS_LOAD_B32       21, 25, 52
    R4_DS_LOAD_B32       22, 25, 56
    R4_DS_LOAD_B32       23, 25, 60
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     20, R_VSRC(20), 21
    R4_V_ADD_F32_E32     22, R_VSRC(22), 23
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    R4_V_ADD_F32_E32     20, R_VSRC(20), 22
    R4_V_ADD_F32_E32     4,  R_VSRC(16), 20
    R4_S_ADD_CO_U32      23, 22, R_IMM(32)          ; 32 + sp
    R4_S_LSHL_B32        23, 23, R_IMM(2)
    R4_V_MOV_B32_E32     26, 23
    R4_GLOBAL_STORE_B32  26, 4, 4, 0
.p1_done:
    R4_S_MOV_B32         S_EXEC_LO, 30
    R4_S_ENDPGM

; ============================================================================
; Mode 2 (B=1 Pass 2): 1 WG sums 4 partials from s[10:11] (part_buf[36]),
; computes pre[0..3] -> LDS[320..335] and post[0..3] -> post_out, then jumps
; straight to .do_collapse.
; ============================================================================
.b1_pass2:
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 30, S_VCC_LO
    R4_V_MOV_B32_E32     25, R_IMM(0)
    R4_GLOBAL_LOAD_B128  16, 25, 10, 128            ; sq_part[0..3]
    R4_GLOBAL_LOAD_B32   6,  25, 14, 0              ; scale[0]
    R4_S_CMP_EQ_U32      19, R_IMM(0)
    R4_S_CBRANCH_SCC0    .p2_s0
    R4_GLOBAL_LOAD_B32   7,  25, 14, 4              ; scale[1]
.p2_s0:
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     4,  R_VSRC(16), 18         ; sum(flat^2)
    R4_V_MUL_F32_LIT     4, HY41_INV_12288_EXACT, 4
    R4_V_ADD_F32_LIT     4, HY41_RMS_EPS_F32, 4
    HY41_RSQ_NR_F32      5, 4, 26, 27               ; v5 = rsq

%assign _r 0
%rep 4
    R4_GLOBAL_LOAD_B128  16, 25, 10, (_r * 16)
    R4_GLOBAL_LOAD_B32   24, 25, 12, (_r * 4)
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    R4_V_MUL_F32_E32     16, R_VSRC(16), 5
    R4_V_FMA_F32         16, R_VSRC(16), R_VSRC(6), R_VSRC(24)
    HY41_SIGMOID_F32     16, 16, 26
    R4_V_ADD_F32_LIT     16, HY41_HC_EPS_F32, 16
    R4_DS_STORE_B32      25, 16, (320 + _r * 4)
%assign _r (_r + 1)
%endrep

    R4_S_CMP_EQ_U32      19, R_IMM(0)
    R4_S_CBRANCH_SCC0    .p2_post_done
%assign _r 0
%rep 4
    R4_GLOBAL_LOAD_B128  16, 25, 10, ((4 + _r) * 16)
    R4_GLOBAL_LOAD_B32   24, 25, 12, ((4 + _r) * 4)
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    R4_V_MUL_F32_E32     16, R_VSRC(16), 5
    R4_V_FMA_F32         16, R_VSRC(16), R_VSRC(7), R_VSRC(24)
    HY41_SIGMOID_F32     16, 16, 26
    R4_V_MUL_F32_E32     16, R_F2, 16
    R4_V_ADD_F32_LIT     16, HY41_HC_EPS_F32, 16
    R4_GLOBAL_STORE_B32  25, 16, 6, (_r * 4)
%assign _r (_r + 1)
%endrep
.p2_post_done:
    R4_S_MOV_B32         S_EXEC_LO, 30
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
    R4_S_BRANCH          .do_collapse
