; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; k_hy41_mla_prep.asm - Hybrid Gated MLA front prep kernels (3 modes, B >= 1):
;   mode 0 (q_a_norm): RMSNorm(q_a[B, 1024], q_a_norm[1024] bf16, 1e-5) -> q_resid[B, 1024] f32
;          grid_x = B * 256, block_x = 256, lds_bytes = 64
;   mode 1 (kv_norm_rope_store): From kv_a[B, 576] f32 at pos = p0 + t:
;          - [0..511]: RMSNorm(..., kv_a_norm[512] bf16, 1e-5) -> bf16 c_kv_cache[slot, 512]
;          - [512..575]: interleaved-pair RoPE(inv_freqs[32], pos) -> bf16 k_pe_cache[slot, 64]
;          slot = (win > 0) ? (pos & (win - 1)) : pos   (win = 512 or 0)
;          grid_x = B * 256, block_x = 256, lds_bytes = 64
;   mode 2 (q_rope): In-place interleaved-pair RoPE on q[B, H, 256] trailing 64 dims [192..255]
;          at pos = p0 + t using inv_freqs[32]. (H = 32 or 64 -> log2_H = 5 or 6).
;          grid_x = B * H * 32, block_x = 32, lds_bytes = 0
;
; Kernarg (64 B):
;   +0x00: u64 ptr0   (m0: q_resid_out, m1: c_kv_cache, m2: q_inout)
;   +0x08: u64 ptr1   (m0: q_a_in,      m1: k_pe_cache, m2: inv_freqs)
;   +0x10: u64 ptr2   (m0: q_a_norm,    m1: kv_a_in,    m2: unused)
;   +0x18: u64 ptr3   (m0: unused,      m1: kv_a_norm,  m2: unused)
;   +0x20: u64 ptr4   (m0: unused,      m1: inv_freqs,  m2: unused)
;   +0x28: u32 B
;   +0x2C: u32 p0     (m1, m2)
;   +0x30: u32 p2     (m1: win [512 or 0], m2: log2_H [5 or 6])
;   +0x34: u32 mode   (0, 1, 2)
;   +0x38: u64 reserved
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "hy41_gpu_isa.inc"

RDNA4_KERNEL_DESC 256, 64, 64, 32, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; wg_id
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=p0, s[6:7]=p1, s[8:9]=p2, s[10:11]=p3
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=p4, s14=B, s15=pos0, s16=param2, s17=mode
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_EQ_U32      17, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m0_qnorm
    R4_S_CMP_EQ_U32      17, R_IMM(1)
    R4_S_CBRANCH_SCC1    .m1_kvstore
    R4_S_CMP_EQ_U32      17, R_IMM(2)
    R4_S_CBRANCH_SCC1    .m2_qrope
    R4_S_ENDPGM

; ============================================================================
; Mode 0: RMSNorm(q_a[t, 1024], q_a_norm[1024] bf16, 1e-5) -> q_resid[t, 1024]
; ============================================================================
.m0_qnorm:
    R4_S_CMP_LT_U32      2, 14
    R4_S_CBRANCH_SCC0    .exit
    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; lane
    R4_V_LSHRREV_B32_E32 2, R_IMM(5),  0            ; wave
    R4_V_READFIRSTLANE_B32 20, 2

    ; Row offset = t * 4096 (1024 * 4)
    R4_S_LSHL_B32        22, 2, R_IMM(12)
    R4_S_LSHR_B32        23, 2, R_IMM(20)
    R4_S_ADD_CO_U32      4, 4, 22
    R4_S_ADD_CO_CI_U32   5, 5, 23
    R4_S_ADD_CO_U32      6, 6, 22
    R4_S_ADD_CO_CI_U32   7, 7, 23

    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 0             ; tid * 16
    R4_GLOBAL_LOAD_B128  8, 3, 6, 0                 ; 4 floats/thread * 256 = 1024
    R4_S_WAIT_LOADCNT    0

    R4_V_MUL_F32_E32     4, R_VSRC(8),  8
    R4_V_FMAC_F32_E32    4, R_VSRC(9),  9
    R4_V_FMAC_F32_E32    4, R_VSRC(10), 10
    R4_V_FMAC_F32_E32    4, R_VSRC(11), 11

    R4_WAVE32_SUM_F32    4, 12
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 24, S_VCC_LO
    R4_S_LSHL_B32        22, 20, R_IMM(2)
    R4_V_MOV_B32_E32     12, 22
    R4_DS_STORE_B32      12, 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 24
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     12, R_IMM(0)
    R4_DS_LOAD_B32       16, 12, 0
    R4_DS_LOAD_B32       17, 12, 4
    R4_DS_LOAD_B32       18, 12, 8
    R4_DS_LOAD_B32       19, 12, 12
    R4_DS_LOAD_B32       20, 12, 16
    R4_DS_LOAD_B32       21, 12, 20
    R4_DS_LOAD_B32       22, 12, 24
    R4_DS_LOAD_B32       23, 12, 28
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     20, R_VSRC(20), 21
    R4_V_ADD_F32_E32     22, R_VSRC(22), 23
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    R4_V_ADD_F32_E32     20, R_VSRC(20), 22
    R4_V_ADD_F32_E32     4,  R_VSRC(16), 20

    R4_V_MUL_F32_LIT     4, HY41_INV_1024_EXACT, 4
    R4_V_ADD_F32_LIT     4, HY41_RMS_EPS_F32, 4
    HY41_RSQ_NR_F32      5, 4, 14, 15               ; inv_rms

    R4_V_LSHLREV_B32_E32 12, R_IMM(3), 0            ; tid * 8
    R4_GLOBAL_LOAD_B64   16, 12, 8, 0               ; 4 bf16 weights
    R4_S_WAIT_LOADCNT    0
    HY41_UNPACK_BF16X2   18, 19, 16
    HY41_UNPACK_BF16X2   20, 21, 17
    R4_V_MUL_F32_E32     8,  R_VSRC(8),  5
    R4_V_MUL_F32_E32     9,  R_VSRC(9),  5
    R4_V_MUL_F32_E32     10, R_VSRC(10), 5
    R4_V_MUL_F32_E32     11, R_VSRC(11), 5
    R4_V_MUL_F32_E32     8,  R_VSRC(8),  18
    R4_V_MUL_F32_E32     9,  R_VSRC(9),  19
    R4_V_MUL_F32_E32     10, R_VSRC(10), 20
    R4_V_MUL_F32_E32     11, R_VSRC(11), 21
    R4_GLOBAL_STORE_B128 3, 8, 4, 0
    R4_S_ENDPGM

; ============================================================================
; Mode 1: kv_a[t, 576] -> c_kv_cache[slot, 512] bf16 & k_pe_cache[slot, 64] bf16
;   s[4:5]=c_kv_cache, s[6:7]=k_pe_cache, s[8:9]=kv_a_in, s[10:11]=kv_a_norm,
;   s[12:13]=inv_freqs, s14=B, s15=p0, s16=win (512 or 0)
; ============================================================================
.m1_kvstore:
    R4_S_CMP_LT_U32      2, 14
    R4_S_CBRANCH_SCC0    .exit
    R4_V_AND_B32_E32     1, R_IMM(31), 0
    R4_V_LSHRREV_B32_E32 2, R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 20, 2

    ; pos = p0 + t; slot = (win > 0) ? (pos & (win - 1)) : pos
    R4_S_ADD_CO_U32      21, 15, 2                  ; s21 = pos
    R4_S_MOV_B32         22, 21                     ; s22 = slot
    R4_S_CMP_EQ_U32      16, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m1_slot_ok
    R4_S_SUB_CO_U32      23, 16, R_IMM(1)
    R4_S_AND_B32         22, 21, 23
.m1_slot_ok:
    ; kv_a_in += t * 2304 (576 * 4)
    R4_S_MOV_B32_LIT     23, 2304
    R4_S_MUL_I32         24, 2, 23
    R4_S_MUL_HI_U32      25, 2, 23
    R4_S_ADD_CO_U32      8, 8, 24
    R4_S_ADD_CO_CI_U32   9, 9, 25

    ; c_kv_cache += slot * 1024 (512 * 2)
    R4_S_LSHL_B32        24, 22, R_IMM(10)
    R4_S_LSHR_B32        25, 22, R_IMM(22)
    R4_S_ADD_CO_U32      4, 4, 24
    R4_S_ADD_CO_CI_U32   5, 5, 25

    ; k_pe_cache += slot * 128 (64 * 2)
    R4_S_LSHL_B32        24, 22, R_IMM(7)
    R4_S_LSHR_B32        25, 22, R_IMM(25)
    R4_S_ADD_CO_U32      6, 6, 24
    R4_S_ADD_CO_CI_U32   7, 7, 25

    ; Part A: c_kv RMSNorm (256 threads * 2 floats = 512)
    R4_V_LSHLREV_B32_E32 3, R_IMM(3), 0             ; tid * 8 (2 floats)
    R4_GLOBAL_LOAD_B64   8, 3, 8, 0                 ; v8, v9 = kv_a[2*tid, 2*tid+1]
    R4_S_WAIT_LOADCNT    0

    R4_V_MUL_F32_E32     4, R_VSRC(8), 8
    R4_V_FMAC_F32_E32    4, R_VSRC(9), 9
    R4_WAVE32_SUM_F32    4, 12
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_S_LSHL_B32        24, 20, R_IMM(2)
    R4_V_MOV_B32_E32     12, 24
    R4_DS_STORE_B32      12, 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 26
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     12, R_IMM(0)
    R4_DS_LOAD_B32       16, 12, 0
    R4_DS_LOAD_B32       17, 12, 4
    R4_DS_LOAD_B32       18, 12, 8
    R4_DS_LOAD_B32       19, 12, 12
    R4_DS_LOAD_B32       20, 12, 16
    R4_DS_LOAD_B32       21, 12, 20
    R4_DS_LOAD_B32       22, 12, 24
    R4_DS_LOAD_B32       23, 12, 28
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     20, R_VSRC(20), 21
    R4_V_ADD_F32_E32     22, R_VSRC(22), 23
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    R4_V_ADD_F32_E32     20, R_VSRC(20), 22
    R4_V_ADD_F32_E32     4,  R_VSRC(16), 20

    R4_V_MUL_F32_LIT     4, HY41_INV_512_EXACT, 4
    R4_V_ADD_F32_LIT     4, HY41_RMS_EPS_F32, 4
    HY41_RSQ_NR_F32      5, 4, 14, 15               ; inv_rms

    R4_V_LSHLREV_B32_E32 12, R_IMM(2), 0            ; tid * 4 (2 bf16 = 4 bytes)
    R4_GLOBAL_LOAD_B32   16, 12, 10, 0
    R4_S_WAIT_LOADCNT    0
    HY41_UNPACK_BF16X2   18, 19, 16
    R4_V_MUL_F32_E32     8, R_VSRC(8), 5
    R4_V_MUL_F32_E32     9, R_VSRC(9), 5
    R4_V_MUL_F32_E32     8, R_VSRC(8), 18
    R4_V_MUL_F32_E32     9, R_VSRC(9), 19
    HY41_PACK_BF16X2     10, 8, 9, 14, 15
    R4_GLOBAL_STORE_B32  12, 10, 4, 0               ; store c_kv_cache[slot, 2*tid..2*tid+1]

    ; Part B: Wave 0 (tid < 32) rotates k_pe (kv_a[512..575], 32 adjacent pairs) -> k_pe_cache[slot, 64] bf16
    R4_V_CMP_GT_U32_E32  R_IMM(32), 0
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .exit
    ; Load pair (kv_a[512 + 2*tid], kv_a[512 + 2*tid + 1]) at byte offset 2048 + tid*8
    R4_GLOBAL_LOAD_B64   8, 3, 8, 2048              ; v8=x0, v9=x1
    R4_GLOBAL_LOAD_B32   16, 12, 12, 0              ; v16 = inv_freqs[tid]
    R4_S_WAIT_LOADCNT    0
    R4_V_CVT_F32_U32_E32 17, 21                     ; float(pos)
    R4_V_MUL_F32_E32     17, R_VSRC(17), 16         ; theta = pos * inv_freq
    HY41_SINCOS_F32      18, 19, 17, 14, 15         ; v18=cos, v19=sin
    ; rx0 = x0*cos - x1*sin, rx1 = x0*sin + x1*cos
    R4_V_MUL_F32_E32     20, R_VSRC(8), 18
    R4_V_MUL_F32_E32     21, R_VSRC(9), 19
    R4_V_SUB_F32_E32     20, R_VSRC(20), 21
    R4_V_MUL_F32_E32     22, R_VSRC(8), 19
    R4_V_FMAC_F32_E32    22, R_VSRC(9), 18
    HY41_PACK_BF16X2     10, 20, 22, 14, 15
    R4_GLOBAL_STORE_B32  12, 10, 6, 0               ; store k_pe_cache[slot, 2*tid..2*tid+1]
    R4_S_MOV_B32         S_EXEC_LO, 26
    R4_S_ENDPGM

; ============================================================================
; Mode 2: In-place interleaved-pair RoPE on q[B, H, 256] dims [192..255]
;   s[4:5]=q_inout, s[6:7]=inv_freqs, s14=B, s15=p0, s16=log2_H (5 or 6)
;   wg_id = t * H + h, block_x = 32 (lane = pair i = 0..31)
; ============================================================================
.m2_qrope:
    R4_S_LSHR_B32        20, 2, 16                  ; s20 = t = wg_id >> log2_H
    R4_S_CMP_LT_U32      20, 14
    R4_S_CBRANCH_SCC0    .exit
    R4_S_ADD_CO_U32      21, 15, 20                 ; s21 = pos = p0 + t

    ; q ptr += wg_id * 1024 (256 * 4) + 768 (192 * 4)
    R4_S_LSHL_B32        22, 2, R_IMM(10)
    R4_S_LSHR_B32        23, 2, R_IMM(22)
    R4_S_ADD_CO_U32      4, 4, 22
    R4_S_ADD_CO_CI_U32   5, 5, 23
    R4_S_ADD_CO_U32_LIT  4, 4, 768
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)

    R4_V_LSHLREV_B32_E32 3, R_IMM(3), 0             ; lane * 8 (2 floats)
    R4_V_LSHLREV_B32_E32 12, R_IMM(2), 0            ; lane * 4
    R4_GLOBAL_LOAD_B64   8, 3, 4, 0                 ; x0, x1
    R4_GLOBAL_LOAD_B32   16, 12, 6, 0               ; inv_freq[lane]
    R4_S_WAIT_LOADCNT    0
    R4_V_CVT_F32_U32_E32 17, 21
    R4_V_MUL_F32_E32     17, R_VSRC(17), 16
    HY41_SINCOS_F32      18, 19, 17, 14, 15
    R4_V_MUL_F32_E32     20, R_VSRC(8), 18
    R4_V_MUL_F32_E32     21, R_VSRC(9), 19
    R4_V_SUB_F32_E32     20, R_VSRC(20), 21
    R4_V_MUL_F32_E32     22, R_VSRC(8), 19
    R4_V_FMAC_F32_E32    22, R_VSRC(9), 18
    R4_V_MOV_B32_E32     21, R_VSRC(22)
    R4_GLOBAL_STORE_B64  3, 20, 4, 0

.exit:
    R4_S_ENDPGM
