; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_pf_exl3_k12.asm - RDNA4 (gfx1201) Wide-M WMMA
; Prefill EXL3-INT8 K2=12 (6.0 bpw, 192B/tile) Dense GEMM (v2 Optimized)
;
; Shape-optimized for Mistral 5 Nano prefill (M = 64..1024+, arbitrary tail):
;   - Tile: BM=64 x BN=128 x BK=128 (8 Wave32s, 1 wave = 16 N-cols x 64 M-toks)
;   - Compact 8,448B LDS (single-buffered qx[8192B] + amax[256B], 4x 16-tok
;     epilogue passes) -> 3 WGs/CU occupancy (3x vs 16.5 KiB)
;   - Burst-prefetches ALL 8 tokens/wave into free INT32 acc regs v64..v95 in
;     parallel with first K2=12 trellis tile (eliminates 8 serial GDDR6 waits)
;   - Each 16x16 K2=12 weight tile is decoded ONCE -> 4x INT8 WMMA (64 toks)
;   - Dynamic M-tile skip when tail m_rem <= 16 / 32 / 48 (zero OOB reads/writes)
;   - Compile with -DFUSE_CRELU2 for Dense FFN w1 & Shared Expert w1
;
; Kernarg (64B, FP32 I/O):
;   +0x00: u64 y_f32            (f32[M, N], stride y_stride_bytes)
;   +0x08: u64 trellis          (u16[K/16, N/16, 96], EXL3-INT8 K2=12, 192B/tile)
;   +0x10: u64 x_f32            (f32[M, K], unrotated, stride x_stride_bytes)
;   +0x18: u64 svh_fp16         (fp16[N])
;   +0x20: u64 suh_fp16         (fp16[K])
;   +0x28: u32 M                (>= 1, arbitrary non-multiple-of-16 tail safe)
;   +0x2C: u32 N                (any multiple of 128, non-pow2 safe)
;   +0x30: u32 K                (any multiple of 128)
;   +0x34: u32 y_stride_bytes   (e.g. N * 4)
;   +0x38: u32 x_stride_bytes   (e.g. K * 4)
;   +0x3C: u32 mode             (0=fused FWHT, 1=pre-quantize x->(qx,amax), 2=pre-quantized GEMM)
;
; Launch:
;   mode 0 (BM=64):  block_x=256, grid_x=((M+63)/64)*(N/128)*256,  lds_bytes=8448
;   mode 1 (preq):   block_x=256, grid_x=((M+63)/64)*(K/128)*256,  lds_bytes=0
;                    writes BM=128 layout: qx_i8[((M+127)/128)*(K/128)*16384B],
;                    x_amax[((M+127)/128)*(K/128)*512B]
;   mode 2 (BM=128): block_x=256, grid_x=((M+127)/128)*(N/128)*256, lds_bytes=8192
;                    8x INT8 WMMA reuse per K2=12 decode
;   VGPRs = 160 (v0..v159)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"
%include "pf_isa.inc"

RDNA4_KERNEL_DESC 256, 64, 16384, 160, 0, 0x80
times (256 - 64) db 0

%macro PF_DECODE_QUAD_I8 1
    R4_V_MUL_U32_U24_E32 29, 24, 29
    R4_V_MUL_U32_U24_E32 28, 24, 28
    R4_V_MUL_U32_U24_E32 30, 24, 30
    R4_V_MUL_U32_U24_E32 31, 24, 31
    R4_V_SAD_U8          29, R_VSRC(29), R_IMM(0), 25
    R4_V_SAD_U8          28, R_VSRC(28), R_IMM(0), 25
    R4_V_SAD_U8          30, R_VSRC(30), R_IMM(0), 25
    R4_V_SAD_U8          31, R_VSRC(31), R_IMM(0), 25
    R4_V_LSHRREV_B32_E32 29, R_IMM(2), 29
    R4_V_LSHRREV_B32_E32 28, R_IMM(2), 28
    R4_V_LSHRREV_B32_E32 30, R_IMM(2), 30
    R4_V_LSHRREV_B32_E32 31, R_IMM(2), 31
    R4_V_PERM_B32        28, R_VSRC(28), R_VSRC(29), 41
    R4_V_PERM_B32        30, R_VSRC(31), R_VSRC(30), 41
    R4_V_PERM_B32        %1, R_VSRC(30), R_VSRC(28), 42
%endmacro

%macro PF_FWHT_DPP_SCRATCH 2
    R4_V_LSHLREV_B32_E32 17, R_IMM(%2), 1
%if %2 != 31
    R4_V_AND_B32_E32     17, 44, 17
%endif
    R4_V_XOR_B32_E32     28, R_VSRC(17), 24
    R4_V_XOR_B32_E32     29, R_VSRC(17), 25
    R4_V_XOR_B32_E32     30, R_VSRC(17), 26
    R4_V_XOR_B32_E32     31, R_VSRC(17), 27
    R4_V_ADD_F32_DPP     24, 24, 28, %1
    R4_V_ADD_F32_DPP     25, 25, 29, %1
    R4_V_ADD_F32_DPP     26, 26, 30, %1
    R4_V_ADD_F32_DPP     27, 27, 31, %1
%endmacro

%macro PF_FWHT128_V24_27 0
    R4_V_ADD_F32_E32     28, R_VSRC(24), 25
    R4_V_SUB_F32_E32     29, R_VSRC(24), 25
    R4_V_ADD_F32_E32     30, R_VSRC(26), 27
    R4_V_SUB_F32_E32     31, R_VSRC(26), 27
    R4_V_ADD_F32_E32     24, R_VSRC(28), 30
    R4_V_ADD_F32_E32     25, R_VSRC(29), 31
    R4_V_SUB_F32_E32     26, R_VSRC(28), 30
    R4_V_SUB_F32_E32     27, R_VSRC(29), 31
    PF_FWHT_DPP_SCRATCH  0x00B1, 31
    PF_FWHT_DPP_SCRATCH  0x004E, 30
    PF_FWHT_DPP_SCRATCH  0x0164, 29
    PF_FWHT_DPP_SCRATCH  0x0168, 28
    R4_DS_BPERMUTE_B32   28, 12, 24
    R4_DS_BPERMUTE_B32   29, 12, 25
    R4_DS_BPERMUTE_B32   30, 12, 26
    R4_DS_BPERMUTE_B32   31, 12, 27
    R4_V_LSHLREV_B32_E32 17, R_IMM(27), 1
    R4_V_AND_B32_E32     17, 44, 17
    R4_V_XOR_B32_E32     24, R_VSRC(17), 24
    R4_V_XOR_B32_E32     25, R_VSRC(17), 25
    R4_V_XOR_B32_E32     26, R_VSRC(17), 26
    R4_V_XOR_B32_E32     27, R_VSRC(17), 27
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     24, R_VSRC(28), 24
    R4_V_ADD_F32_E32     25, R_VSRC(29), 25
    R4_V_ADD_F32_E32     26, R_VSRC(30), 26
    R4_V_ADD_F32_E32     27, R_VSRC(31), 27
%endmacro

; ============================================================================
; Prologue & Grid Decomposition
; ============================================================================
    R4_S_MOV_B32         2,  S_TTMP9
    R4_S_LOAD_B256       4,  0, 0
    R4_S_LOAD_B256       32, 0, 32
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_EQ_U32      39, R_IMM(1)
    R4_S_CBRANCH_SCC1    .mode1_prequant

    R4_S_LSHR_B32        12, 35, R_IMM(7)
    R4_S_MOV_B32         13, R_IMM(0)
.div_nb:
    R4_S_CMP_GE_U32      2,  12
    R4_S_CBRANCH_SCC0    .div_nb_done
    R4_S_SUB_CO_U32      2,  2,  12
    R4_S_ADD_CO_U32      13, 13, R_IMM(1)
    R4_S_BRANCH          .div_nb
.div_nb_done:

    ; Compute m_base (s14) and m_rem (s15): BM=128 for mode=2, BM=64 for mode=0
    R4_S_CMP_EQ_U32      39, R_IMM(2)
    R4_S_CBRANCH_SCC1    .bm128_m
    R4_S_LSHL_B32        14, 13, R_IMM(6)
    R4_S_CMP_LT_U32      14, 34
    R4_S_CBRANCH_SCC0    .done
    R4_S_SUB_CO_U32      15, 34, 14
    R4_S_MOV_B32         18, R_IMM(64)
    PF_S_MIN_U32         15, 15, 18                 ; s15 = m_rem (1..64)
    R4_S_BRANCH          .m_rem_ok
.bm128_m:
    R4_S_LSHL_B32        14, 13, R_IMM(7)           ; mt128 * 128
    R4_S_CMP_LT_U32      14, 34
    R4_S_CBRANCH_SCC0    .done
    R4_S_SUB_CO_U32      15, 34, 14
    R4_S_MOV_B32_LIT     18, 128
    PF_S_MIN_U32         15, 15, 18                 ; s15 = m_rem (1..128)
.m_rem_ok:

    R4_V_AND_B32_E32     1, R_IMM(31), 0
    R4_V_LSHRREV_B32_E32 17, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 16, 17                   ; s16 = wave (0..7)
    R4_S_LSHR_B32        17, 36, R_IMM(7)           ; s17 = total_kb

    ; Trellis ptr
    R4_S_MOV_B32         22, R_IMM(12)
    R4_S_MUL_I32         22, 35, 22                 ; s22 = N * 12
    R4_S_MOV_B32_LIT     18, 1536
    R4_S_MUL_I32         18, 2,  18
    R4_S_MOV_B32_LIT     19, 192
    R4_S_MUL_I32         19, 16, 19
    R4_S_ADD_CO_U32      18, 18, 19
    PF_S_ADD64_U32       6,  18

    ; Constants
    R4_S_MOV_B32_LIT     24, 0x00DCD12D
    R4_S_MOV_B32_LIT     25, 515
    R4_S_MOV_B32_LIT     28, 512
    R4_S_MOV_B32_LIT     29, 256
    R4_S_MOV_B32_LIT     30, 0x7FFFFFFF
    R4_S_MOV_B32_LIT     31, 0x42FDFF7D
    R4_S_MOV_B32_LIT     40, 0x2B8CBCCC
    R4_S_MOV_B32_LIT     41, 0x00000400
    R4_S_MOV_B32_LIT     42, 0x05040100
    R4_S_MOV_B32_LIT     43, 1024
    R4_S_MOV_B32_LIT     44, 0x80000000

    ; K2=12 per-lane addresses
    R4_V_LSHRREV_B32_E32 28, R_IMM(1), 1
    R4_V_LSHLREV_B32_E32 29, R_IMM(1), 28
    R4_V_ADD_NC_U32_E32  28, R_VSRC(28), 29
    R4_V_ADD_NC_U32_E32  29, R_IMM(1), 28
    R4_V_MOV_B32_E32     31, R_IMM(1)
    R4_V_SUB_NC_U32_E32  30, R_VSRC(28), 31
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_V_MOV_B32_E32     31, R_IMM(47)
    R4_V_CNDMASK_B32_E32 30, R_VSRC(30), 31
    R4_V_AND_B32_E32     17, R_IMM(1), 1
    R4_V_CMP_NE_U32_E32  R_IMM(0), 17
    R4_V_CNDMASK_B32_E32 2,  R_VSRC(30), 29
    R4_V_MOV_B32_E32     30, R_IMM(10)
    R4_V_MOV_B32_E32     31, R_IMM(26)
    R4_V_CNDMASK_B32_E32 5,  R_VSRC(30), 31
    R4_V_ADD_NC_U32_E32  3,  R_IMM(1), 2
    R4_V_CMP_EQ_U32_E32  R_IMM(47), 2
    R4_V_MOV_B32_E32     30, R_IMM(0)
    R4_V_CNDMASK_B32_E32 3,  R_VSRC(3), 30
    R4_V_ADD_NC_U32_E32  4,  R_IMM(1), 3
    R4_V_CMP_EQ_U32_E32  R_IMM(47), 3
    R4_V_CNDMASK_B32_E32 4,  R_VSRC(4), 30
    R4_V_LSHLREV_B32_E32 2,  R_IMM(2), 2
    R4_V_LSHLREV_B32_E32 3,  R_IMM(2), 3
    R4_V_LSHLREV_B32_E32 4,  R_IMM(2), 4

    ; WMMA A load offset (shared by mode 0 LDS and mode 2 global qx_i8)
    R4_V_AND_B32_E32     6,  R_IMM(15), 1
    R4_V_LSHLREV_B32_E32 6,  R_IMM(4), 6
    R4_V_LSHRREV_B32_E32 28, R_IMM(4), 1
    R4_V_LSHLREV_B32_E32 29, R_IMM(3), 28
    R4_V_ADD_NC_U32_E32  6,  R_VSRC(6), 29          ; v6 = WMMA A offset

    ; Zero 32 outer FP32 accumulators v32..v63
%assign _r 32
%rep 32
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    ; Branch to mode 2 (zero-FWHT, zero-BARRIER pre-quantized GEMM) if mode == 2
    R4_S_CMP_EQ_U32      39, R_IMM(2)
    R4_S_CBRANCH_SCC1    .mode2_preq_gemm

    ; --- Mode 0 setup: x_f32 ptr + 8,448B LDS addresses ---
    R4_S_ADD_CO_U32      18, 14, 16
    R4_S_MUL_I32         18, 18, 38
    PF_S_ADD64_U32       8,  18
    R4_S_LSHL_B32        20, 38, R_IMM(3)           ; s20 = 8 * x_stride_bytes

    R4_V_LSHLREV_B32_E32 9,  R_IMM(5), 28
    R4_V_MOV_B32_LIT     29, 8192
    R4_V_ADD_NC_U32_E32  9,  R_VSRC(29), 9          ; v9 = amax load base (8192 + half*32)

    R4_V_LSHRREV_B32_E32 7,  R_IMM(2), 1
    R4_V_LSHLREV_B32_E32 7,  R_IMM(10), 7
    R4_S_LSHL_B32        23, 16, R_IMM(4)
    R4_V_ADD_NC_U32_E32  7,  23, 7
    R4_V_AND_B32_E32     28, R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 28, R_IMM(2), 28
    R4_V_ADD_NC_U32_E32  7,  R_VSRC(7), 28          ; v7 = qx store base

    R4_S_LSHL_B32        23, 16, R_IMM(2)
    R4_V_MOV_B32_LIT     28, 8192
    R4_V_ADD_NC_U32_E32  8,  23, 28                 ; v8 = amax store base (8192 + wave*4)

    R4_V_LSHLREV_B32_E32 10, R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 11, R_IMM(4), 1
    R4_V_XOR_B32_E32     12, R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 12, R_IMM(2), 12

    R4_S_MOV_B32         26, R_IMM(0)

; ============================================================================
; Main K-Block Loop (Burst-Prefetch ALL 8 Tokens into v64..v95)
; ============================================================================
.kb_loop:
    ; Issue suh + ALL valid token loads (into v64..v95) + first trellis tile IN ONE BURST
    R4_GLOBAL_LOAD_B64   18, 10, 32, 0
    R4_S_MOV_B32         48, 8
    R4_S_MOV_B32         49, 9
%assign _i 0
%rep 8
    R4_S_ADD_CO_U32      50, 16, R_IMM(_i * 8)
    R4_S_CMP_LT_U32      50, 15
    R4_S_CBRANCH_SCC0    .burst_done
    R4_GLOBAL_LOAD_B128  (64 + _i * 4), 11, 48, 0
    PF_S_ADD64_U32       48, 20
%assign _i (_i + 1)
%endrep
.burst_done:
    R4_GLOBAL_LOAD_B32   14, 2, 6, 0
    R4_GLOBAL_LOAD_B32   15, 3, 6, 0
    R4_GLOBAL_LOAD_B32   16, 4, 6, 0
    R4_S_WAIT_LOADCNT    3                          ; suh + ALL 8 tokens ready; 3 trellis loads stay in flight

    ; Unpack suh -> v18, v20, v19, v21
    R4_V_LSHRREV_B32_E32 20, R_IMM(16), 18
    R4_V_LSHRREV_B32_E32 21, R_IMM(16), 19
    R4_V_CVT_F32_F16_E32 18, R_VSRC(18)
    R4_V_CVT_F32_F16_E32 20, R_VSRC(20)
    R4_V_CVT_F32_F16_E32 19, R_VSRC(19)
    R4_V_CVT_F32_F16_E32 21, R_VSRC(21)

    ; Rotate & quantize all burst-loaded tokens (zero global memory waits)
%macro ROT_QUANT_BURST 1
    R4_S_ADD_CO_U32      50, 16, R_IMM((%1) * 8)
    R4_S_CMP_LT_U32      50, 15
    R4_S_CBRANCH_SCC0    .x_rot_done
    R4_V_MUL_F32_E32     24, R_VSRC(18), (64 + (%1)*4 + 0)
    R4_V_MUL_F32_E32     25, R_VSRC(20), (64 + (%1)*4 + 1)
    R4_V_MUL_F32_E32     26, R_VSRC(19), (64 + (%1)*4 + 2)
    R4_V_MUL_F32_E32     27, R_VSRC(21), (64 + (%1)*4 + 3)
    PF_FWHT128_V24_27
    R4_V_AND_B32_E32     28, 30, 24
    R4_V_AND_B32_E32     29, 30, 25
    R4_V_AND_B32_E32     30, 30, 26
    R4_V_AND_B32_E32     31, 30, 27
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 29
    R4_V_MAX_NUM_F32_E32 30, R_VSRC(30), 31
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 30
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x00B1
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x004E
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x0164
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x0168
    R4_DS_BPERMUTE_B32   29, 12, 28
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 29
    R4_V_MAX_NUM_F32_E32 28, 40, 28
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 23, S_VCC_LO
    R4_DS_STORE_B32      8,  28, ((%1) * 32)
    R4_S_MOV_B32         S_EXEC_LO, 23
    R4_V_RCP_F32_E32     29, R_VSRC(28)
    R4_V_MUL_F32_E32     29, 31, 29
    R4_V_MUL_F32_E32     24, R_VSRC(29), 24
    R4_V_MUL_F32_E32     25, R_VSRC(29), 25
    R4_V_MUL_F32_E32     26, R_VSRC(29), 26
    R4_V_MUL_F32_E32     27, R_VSRC(29), 27
    R4_V_RNDNE_F32_E32   24, R_VSRC(24)
    R4_V_RNDNE_F32_E32   25, R_VSRC(25)
    R4_V_RNDNE_F32_E32   26, R_VSRC(26)
    R4_V_RNDNE_F32_E32   27, R_VSRC(27)
    R4_V_CVT_I32_F32_E32 24, R_VSRC(24)
    R4_V_CVT_I32_F32_E32 25, R_VSRC(25)
    R4_V_CVT_I32_F32_E32 26, R_VSRC(26)
    R4_V_CVT_I32_F32_E32 27, R_VSRC(27)
    R4_V_PERM_B32        30, R_VSRC(25), R_VSRC(24), 41
    R4_V_PERM_B32        31, R_VSRC(27), R_VSRC(26), 41
    R4_V_PERM_B32        30, R_VSRC(31), R_VSRC(30), 42
    R4_DS_STORE_B32      7,  30, ((%1) * 128)
%endmacro

    ROT_QUANT_BURST      0
    ROT_QUANT_BURST      1
    ROT_QUANT_BURST      2
    ROT_QUANT_BURST      3
    ROT_QUANT_BURST      4
    ROT_QUANT_BURST      5
    ROT_QUANT_BURST      6
    ROT_QUANT_BURST      7
.x_rot_done:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    PF_S_ADD64_U32       8,  28
    PF_S_ADD64_U32       32, 29

%assign _r 64
%rep 32
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    R4_S_MOV_B32         27, R_IMM(0)
    R4_V_MOV_B32_E32     13, R_VSRC(6)

.kt_loop:
    R4_DS_LOAD_B64       20, 13, 0
    R4_S_CMP_LT_U32      R_IMM(16), 15
    R4_S_CBRANCH_SCC0    .no_a1_pf
    R4_DS_LOAD_B64       22, 13, 256
.no_a1_pf:
    R4_S_WAIT_LOADCNT    0

    R4_V_ALIGNBIT_B32    24, R_VSRC(14), R_VSRC(15), R_VSRC(5)
    R4_V_ALIGNBIT_B32    25, R_VSRC(15), R_VSRC(16), R_VSRC(5)
    R4_V_ALIGNBIT_B32    26, R_VSRC(24), R_VSRC(25), R_IMM(14)

    PF_S_ADD64_U32       6,  22
    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_LT_U32      27, R_IMM(8)
    R4_S_CBRANCH_SCC0    .no_tpf
    R4_GLOBAL_LOAD_B32   14, 2, 6, 0
    R4_GLOBAL_LOAD_B32   15, 3, 6, 0
    R4_GLOBAL_LOAD_B32   16, 4, 6, 0
.no_tpf:

    R4_V_LSHRREV_B32_E32 29, R_IMM(16), 24
    R4_V_BFE_U32         28, R_VSRC(24), R_IMM(10), R_IMM(16)
    R4_V_BFE_U32         30, R_VSRC(24), R_IMM(4),  R_IMM(16)
    R4_V_LSHRREV_B32_E32 31, R_IMM(16), 26
    PF_DECODE_QUAD_I8    18

    R4_V_BFE_U32         29, R_VSRC(26), R_IMM(10), R_IMM(16)
    R4_V_BFE_U32         28, R_VSRC(26), R_IMM(4),  R_IMM(16)
    R4_V_BFE_U32         30, R_VSRC(25), R_IMM(12), R_IMM(16)
    R4_V_BFE_U32         31, R_VSRC(25), R_IMM(6),  R_IMM(16)
    PF_DECODE_QUAD_I8    19

    R4_S_WAIT_DSCNT      0
    R4_V_WMMA_I32_16X16X16_I8 64, R_VSRC(20), R_VSRC(18), R_VSRC(64)

    R4_S_CMP_LT_U32      R_IMM(16), 15
    R4_S_CBRANCH_SCC0    .kt_next
    R4_S_CMP_LT_U32      R_IMM(32), 15
    R4_S_CBRANCH_SCC0    .wmma_m1_only
    R4_DS_LOAD_B64       20, 13, 512
    R4_V_WMMA_I32_16X16X16_I8 72, R_VSRC(22), R_VSRC(18), R_VSRC(72)
    R4_S_CMP_LT_U32      R_IMM(48), 15
    R4_S_CBRANCH_SCC0    .wmma_m2_only
    R4_DS_LOAD_B64       22, 13, 768
    R4_S_WAIT_DSCNT      1
    R4_V_WMMA_I32_16X16X16_I8 80, R_VSRC(20), R_VSRC(18), R_VSRC(80)
    R4_S_WAIT_DSCNT      0
    R4_V_WMMA_I32_16X16X16_I8 88, R_VSRC(22), R_VSRC(18), R_VSRC(88)
    R4_S_BRANCH          .kt_next
.wmma_m1_only:
    R4_V_WMMA_I32_16X16X16_I8 72, R_VSRC(22), R_VSRC(18), R_VSRC(72)
    R4_S_BRANCH          .kt_next
.wmma_m2_only:
    R4_S_WAIT_DSCNT      0
    R4_V_WMMA_I32_16X16X16_I8 80, R_VSRC(20), R_VSRC(18), R_VSRC(80)
.kt_next:
    R4_V_ADD_NC_U32_E32  13, 43, 13
    R4_S_CMP_LT_U32      27, R_IMM(8)
    R4_S_CBRANCH_SCC1    .kt_loop

%macro ACC_MTILE 2
%if %1 > 0
    R4_S_CMP_LT_U32      R_IMM((%1) * 16), 15
    R4_S_CBRANCH_SCC0    %2
%endif
    R4_DS_LOAD_B128      24, 9, ((%1) * 64 + 0)
    R4_DS_LOAD_B128      28, 9, ((%1) * 64 + 16)
    R4_S_WAIT_DSCNT      0
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (64 + (%1)*8 + _t), R_VSRC(64 + (%1)*8 + _t)
    R4_V_FMAC_F32_E32    (32 + (%1)*8 + _t), R_VSRC(24 + _t), (64 + (%1)*8 + _t)
%assign _t (_t + 1)
%endrep
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (68 + (%1)*8 + _t), R_VSRC(68 + (%1)*8 + _t)
    R4_V_FMAC_F32_E32    (36 + (%1)*8 + _t), R_VSRC(28 + _t), (68 + (%1)*8 + _t)
%assign _t (_t + 1)
%endrep
%endmacro

    ACC_MTILE            0, .acc_done
    ACC_MTILE            1, .acc_done
    ACC_MTILE            2, .acc_done
    ACC_MTILE            3, .acc_done
.acc_done:
    R4_S_BARRIER
    R4_S_ADD_CO_U32      26, 26, R_IMM(1)
    R4_S_CMP_LT_U32      26, 17
    R4_S_CBRANCH_SCC1    .kb_loop

; ============================================================================
; Epilogue: 4 Compact 8 KiB Passes (16 Tokens Each) -> svh * kOutScale [+ crelu2]
; ============================================================================
.epilogue:
    R4_S_LSHL_B32        23, 2, R_IMM(8)
    PF_S_ADD64_U32       10, 23
    R4_GLOBAL_LOAD_B64   18, 10, 10, 0

    R4_S_ADD_CO_U32      23, 14, 16
    R4_S_MUL_I32         23, 23, 37
    R4_S_LSHL_B32        25, 2, R_IMM(9)
    R4_S_ADD_CO_U32      23, 23, 25
    PF_S_ADD64_U32       4,  23
    R4_S_LSHL_B32        20, 37, R_IMM(3)           ; 8 * y_stride_bytes

    R4_V_AND_B32_E32     28, R_IMM(15), 1
    R4_S_LSHL_B32        23, 16, R_IMM(4)
    R4_V_ADD_NC_U32_E32  22, 23, 28
    R4_V_LSHLREV_B32_E32 22, R_IMM(2), 22
    R4_V_LSHRREV_B32_E32 28, R_IMM(4), 1
    R4_V_LSHLREV_B32_E32 28, R_IMM(12), 28
    R4_V_ADD_NC_U32_E32  22, R_VSRC(22), 28

    R4_S_LSHL_B32        23, 16, R_IMM(9)
    R4_V_ADD_NC_U32_E32  13, 23, 11

    R4_S_WAIT_LOADCNT    0
    R4_V_LSHRREV_B32_E32 20, R_IMM(16), 18
    R4_V_LSHRREV_B32_E32 21, R_IMM(16), 19
    R4_V_CVT_F32_F16_E32 18, R_VSRC(18)
    R4_V_CVT_F32_F16_E32 20, R_VSRC(20)
    R4_V_CVT_F32_F16_E32 19, R_VSRC(19)
    R4_V_CVT_F32_F16_E32 21, R_VSRC(21)
    R4_S_MOV_B32_LIT     30, 0x35DF7F71
    R4_V_MUL_F32_E32     18, 30, 18
    R4_V_MUL_F32_E32     20, 30, 20
    R4_V_MUL_F32_E32     19, 30, 19
    R4_V_MUL_F32_E32     21, 30, 21

%ifdef FUSE_CRELU2
    R4_S_MOV_B32_LIT     50, 0xBE38AA3B
    R4_S_MOV_B32_LIT     51, 0x41800000
    R4_S_MOV_B32_LIT     52, 0x3D800000
    R4_S_MOV_B32_LIT     53, 0x00007FFF
    R4_S_MOV_B32_LIT     54, 0xFFFF0000
%endif

%macro EPILOGUE_PASS16 3            ; acc_base, pass_idx (0..7), lbl
%if %2 > 0
    R4_S_CMP_LT_U32      21, 15                     ; tok_base < m_rem?
    R4_S_CBRANCH_SCC0    .done
    R4_S_BARRIER
%endif
%assign _t 0
%rep 8
    R4_DS_STORE_B32      22, ((%1) + _t), (_t * 512)
%assign _t (_t + 1)
%endrep
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

%assign _p 0
%rep 2
    R4_S_ADD_CO_U32      23, 21, 16                 ; tok_base + wave
%if _p > 0
    R4_S_ADD_CO_U32      23, 23, R_IMM(8)
%endif
    R4_S_CMP_LT_U32      23, 15
    R4_S_CBRANCH_SCC0    .%[%3]_done
    R4_DS_LOAD_B128      24, 13, (_p * 4096)
    R4_S_WAIT_DSCNT      0
    PF_FWHT128_V24_27
    R4_V_MUL_F32_E32     24, R_VSRC(18), 24
    R4_V_MUL_F32_E32     25, R_VSRC(20), 25
    R4_V_MUL_F32_E32     26, R_VSRC(19), 26
    R4_V_MUL_F32_E32     27, R_VSRC(21), 27
%ifdef FUSE_CRELU2
    M5_CLAMPED_RELU2_F32 24, 30, 31, 50, 51, 52, 53, 54
    M5_CLAMPED_RELU2_F32 25, 30, 31, 50, 51, 52, 53, 54
    M5_CLAMPED_RELU2_F32 26, 30, 31, 50, 51, 52, 53, 54
    M5_CLAMPED_RELU2_F32 27, 30, 31, 50, 51, 52, 53, 54
%endif
    R4_GLOBAL_STORE_B128 11, 24, 4, 0
    PF_S_ADD64_U32       4,  20
%assign _p (_p + 1)
%endrep
.%[%3]_done:
    R4_S_ADD_CO_U32      21, 21, R_IMM(16)          ; tok_base += 16
%endmacro

    R4_S_MOV_B32         21, R_IMM(0)               ; s21 = tok_base = 0, 16, ..., 112
    EPILOGUE_PASS16      32, 0, ep0
    EPILOGUE_PASS16      40, 1, ep1
    EPILOGUE_PASS16      48, 2, ep2
    EPILOGUE_PASS16      56, 3, ep3
    EPILOGUE_PASS16      64, 4, ep4
    EPILOGUE_PASS16      72, 5, ep5
    EPILOGUE_PASS16      80, 6, ep6
    EPILOGUE_PASS16      88, 7, ep7
    R4_S_BRANCH          .done

; ============================================================================
; MODE 1: Batched Pre-Quantize FWHT128(x_f32 * suh) -> BM=128 (qx_i8, x_amax)
;   tgid_x = mt64 * (K/128) + kb; grid_x = ((M+63)/64) * (K/128) * 256, LDS = 0
;   Writes into BM=128 block (mt128=mt64>>1, half=mt64&1):
;     qx_i8  at (mt128*total_kb + kb)*16384 + half*1024 + kt*2048 + r*16 + b
;     x_amax at (mt128*total_kb + kb)*512   + half*256  + r*4
; ============================================================================
.mode1_prequant:
    R4_S_LSHR_B32        17, 36, R_IMM(7)           ; s17 = total_kb = K/128
    R4_S_MOV_B32         13, R_IMM(0)
.m1_div_kb:
    R4_S_CMP_GE_U32      2,  17
    R4_S_CBRANCH_SCC0    .m1_div_done
    R4_S_SUB_CO_U32      2,  2,  17
    R4_S_ADD_CO_U32      13, 13, R_IMM(1)
    R4_S_BRANCH          .m1_div_kb
.m1_div_done:                                       ; s13 = mt64, s2 = kb
    R4_S_LSHL_B32        14, 13, R_IMM(6)
    R4_S_CMP_LT_U32      14, 34
    R4_S_CBRANCH_SCC0    .done
    R4_S_SUB_CO_U32      15, 34, 14
    R4_S_MOV_B32         18, R_IMM(64)
    PF_S_MIN_U32         15, 15, 18                 ; s15 = m_rem (1..64)

    R4_V_AND_B32_E32     1, R_IMM(31), 0
    R4_V_LSHRREV_B32_E32 17, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 16, 17                   ; s16 = wave (0..7)

    ; x_f32 += (m_base + wave) * x_stride + kb * 512
    R4_S_ADD_CO_U32      18, 14, 16
    R4_S_MUL_I32         18, 18, 38
    R4_S_LSHL_B32        19, 2,  R_IMM(9)
    R4_S_ADD_CO_U32      18, 18, 19
    PF_S_ADD64_U32       8,  18
    R4_S_LSHL_B32        20, 38, R_IMM(3)           ; 8 * x_stride

    ; suh_fp16 += kb * 256
    R4_S_LSHL_B32        19, 2, R_IMM(8)
    PF_S_ADD64_U32       32, 19

    ; blk_idx = (mt64 >> 1) * total_kb + kb -> s21; half = mt64 & 1 -> s22
    R4_S_LSHR_B32        21, 13, R_IMM(1)           ; mt128
    R4_S_MUL_I32         21, 21, 17
    R4_S_ADD_CO_U32      21, 21, 2                  ; blk_idx
    R4_S_AND_B32         22, 13, R_IMM(1)           ; half (0 or 1)

    ; qx_i8_out (+0x00, s[4:5]) += blk_idx * 16384 + half * 1024
    R4_S_LSHL_B32        19, 21, R_IMM(14)
    R4_S_LSHL_B32        23, 22, R_IMM(10)
    R4_S_ADD_CO_U32      19, 19, 23
    PF_S_ADD64_U32       4,  19

    ; x_amax_out (+0x18, s[10:11]) += blk_idx * 512 + half * 256 + wave * 4
    R4_S_LSHL_B32        19, 21, R_IMM(9)
    R4_S_LSHL_B32        23, 22, R_IMM(8)
    R4_S_ADD_CO_U32      19, 19, 23
    R4_S_LSHL_B32        23, 16, R_IMM(2)
    R4_S_ADD_CO_U32      19, 19, 23
    PF_S_ADD64_U32       10, 19

    R4_S_MOV_B32_LIT     30, 0x7FFFFFFF
    R4_S_MOV_B32_LIT     31, 0x42FDFF7D
    R4_S_MOV_B32_LIT     40, 0x2B8CBCCC
    R4_S_MOV_B32_LIT     41, 0x00000400
    R4_S_MOV_B32_LIT     42, 0x05040100
    R4_S_MOV_B32_LIT     44, 0x80000000

    R4_V_LSHLREV_B32_E32 10, R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 11, R_IMM(4), 1
    R4_V_XOR_B32_E32     12, R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 12, R_IMM(2), 12

    ; v7 = qx_i8 byte offset inside 16384B block: (lane>>2)*2048 + wave*16 + (lane&3)*4
    R4_V_LSHRREV_B32_E32 7,  R_IMM(2), 1
    R4_V_LSHLREV_B32_E32 7,  R_IMM(11), 7           ; * 2048
    R4_S_LSHL_B32        23, 16, R_IMM(4)
    R4_V_ADD_NC_U32_E32  7,  23, 7
    R4_V_AND_B32_E32     28, R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 28, R_IMM(2), 28
    R4_V_ADD_NC_U32_E32  7,  R_VSRC(7), 28
    R4_V_MOV_B32_E32     8,  R_IMM(0)

    ; Burst-load suh + all up to 8 tokens into v64..v95
    R4_GLOBAL_LOAD_B64   18, 10, 32, 0
    R4_S_MOV_B32         48, 8
    R4_S_MOV_B32         49, 9
%assign _i 0
%rep 8
    R4_S_ADD_CO_U32      50, 16, R_IMM(_i * 8)
    R4_S_CMP_LT_U32      50, 15
    R4_S_CBRANCH_SCC0    .m1_burst_done
    R4_GLOBAL_LOAD_B128  (64 + _i * 4), 11, 48, 0
    PF_S_ADD64_U32       48, 20
%assign _i (_i + 1)
%endrep
.m1_burst_done:
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHRREV_B32_E32 20, R_IMM(16), 18
    R4_V_LSHRREV_B32_E32 21, R_IMM(16), 19
    R4_V_CVT_F32_F16_E32 18, R_VSRC(18)
    R4_V_CVT_F32_F16_E32 20, R_VSRC(20)
    R4_V_CVT_F32_F16_E32 19, R_VSRC(19)
    R4_V_CVT_F32_F16_E32 21, R_VSRC(21)

%macro M1_PREQUANT_TOK 1
    R4_S_ADD_CO_U32      50, 16, R_IMM((%1) * 8)
    R4_S_CMP_LT_U32      50, 15
    R4_S_CBRANCH_SCC0    .done
    R4_V_MUL_F32_E32     24, R_VSRC(18), (64 + (%1)*4 + 0)
    R4_V_MUL_F32_E32     25, R_VSRC(20), (64 + (%1)*4 + 1)
    R4_V_MUL_F32_E32     26, R_VSRC(19), (64 + (%1)*4 + 2)
    R4_V_MUL_F32_E32     27, R_VSRC(21), (64 + (%1)*4 + 3)
    PF_FWHT128_V24_27
    R4_V_AND_B32_E32     28, 30, 24
    R4_V_AND_B32_E32     29, 30, 25
    R4_V_AND_B32_E32     30, 30, 26
    R4_V_AND_B32_E32     31, 30, 27
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 29
    R4_V_MAX_NUM_F32_E32 30, R_VSRC(30), 31
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 30
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x00B1
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x004E
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x0164
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x0168
    R4_DS_BPERMUTE_B32   29, 12, 28
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 29
    R4_V_MAX_NUM_F32_E32 28, 40, 28
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 23, S_VCC_LO
    R4_GLOBAL_STORE_B32  8,  28, 10, ((%1) * 32)
    R4_S_MOV_B32         S_EXEC_LO, 23
    R4_V_RCP_F32_E32     29, R_VSRC(28)
    R4_V_MUL_F32_E32     29, 31, 29
    R4_V_MUL_F32_E32     24, R_VSRC(29), 24
    R4_V_MUL_F32_E32     25, R_VSRC(29), 25
    R4_V_MUL_F32_E32     26, R_VSRC(29), 26
    R4_V_MUL_F32_E32     27, R_VSRC(29), 27
    R4_V_RNDNE_F32_E32   24, R_VSRC(24)
    R4_V_RNDNE_F32_E32   25, R_VSRC(25)
    R4_V_RNDNE_F32_E32   26, R_VSRC(26)
    R4_V_RNDNE_F32_E32   27, R_VSRC(27)
    R4_V_CVT_I32_F32_E32 24, R_VSRC(24)
    R4_V_CVT_I32_F32_E32 25, R_VSRC(25)
    R4_V_CVT_I32_F32_E32 26, R_VSRC(26)
    R4_V_CVT_I32_F32_E32 27, R_VSRC(27)
    R4_V_PERM_B32        30, R_VSRC(25), R_VSRC(24), 41
    R4_V_PERM_B32        31, R_VSRC(27), R_VSRC(26), 41
    R4_V_PERM_B32        30, R_VSRC(31), R_VSRC(30), 42
    R4_GLOBAL_STORE_B32  7,  30, 4, ((%1) * 128)
%endmacro

    M1_PREQUANT_TOK      0
    M1_PREQUANT_TOK      1
    M1_PREQUANT_TOK      2
    M1_PREQUANT_TOK      3
    M1_PREQUANT_TOK      4
    M1_PREQUANT_TOK      5
    M1_PREQUANT_TOK      6
    M1_PREQUANT_TOK      7
    R4_S_BRANCH          .done

; ============================================================================
; MODE 2: BM=128 x BN=128 zero-FWHT, zero-BARRIER Pre-Quantized K2=12 GEMM
;   8x INT8 WMMA per K2=12 decode
;   Outer FP32 accs: v32..v95 (64 VGPRs); Inner INT32 accs: v96..v159 (64 VGPRs)
;   Hot path pipeline: A0..A3 hidden by K2=12 decode; A4..A7 hidden by WMMA 0..3;
;   next trellis tile hidden by WMMA 4..7
; ============================================================================
.mode2_preq_gemm:
    ; Zero upper 32 outer FP32 accumulators v64..v95 (v32..v63 already zeroed)
%assign _r 64
%rep 32
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    ; Advance qx_i8 (s[8:9]) += mt128 * total_kb * 16384
    R4_S_MUL_I32         18, 13, 17                 ; mt128 * total_kb
    R4_S_LSHL_B32        19, 18, R_IMM(14)          ; * 16384
    PF_S_ADD64_U32       8,  19
    ; Advance x_amax (s[32:33]) += mt128 * total_kb * 512
    R4_S_LSHL_B32        19, 18, R_IMM(9)           ; * 512
    PF_S_ADD64_U32       32, 19

    ; v7 = (lane >> 4) * 32 (amax load offset); v22 = tid * 16 (16 KiB coop LDS copy)
    R4_V_LSHLREV_B32_E32 7,  R_IMM(5), 28
    R4_V_LSHLREV_B32_E32 22, R_IMM(4), 0

    ; Mode 2 constants: s43 = 2048 (LDS kt step), s49 = 16384 (qx_i8 kb step), s55..s58
    R4_S_MOV_B32_LIT     43, 2048
    R4_S_MOV_B32_LIT     49, 16384
    R4_S_MOV_B32_LIT     55, 80
    R4_S_MOV_B32_LIT     56, 96
    R4_S_MOV_B32_LIT     57, 112
    R4_S_MOV_B32_LIT     58, 128

    ; Continuous cross-kb trellis prefetch: prime VERY FIRST tile
    R4_GLOBAL_LOAD_B32   14, 2, 6, 0
    R4_GLOBAL_LOAD_B32   15, 3, 6, 0
    R4_GLOBAL_LOAD_B32   16, 4, 6, 0
    R4_S_LSHL_B32        48, 17, R_IMM(3)           ; s48 = rem_tiles = total_kb * 8
    R4_S_MOV_B32         26, R_IMM(0)               ; kb = 0..total_kb-1

.m2_kb_loop:
    ; Cooperatively stage 16 KiB qx_i8 (ALL 8 kts x 128 tokens) into LDS 0x0000..0x3FFF ONCE per kb
    ; Cuts VMEM qx_i8 traffic by 8x (4 coalesced b128 loads/wave per 8 kts -> 0 VMEM A-loads in inner loop)
    R4_GLOBAL_LOAD_B128  24, 22, 8, 0
    R4_GLOBAL_LOAD_B128  28, 22, 8, 4096
    R4_GLOBAL_LOAD_B128  8,  22, 8, 8192
    R4_GLOBAL_LOAD_B128  18, 22, 8, 12288
    PF_S_ADD64_U32       8,  49                     ; qx_ptr += 16384

    ; Zero 64 inner INT32 WMMA accs v96..v159 while qx_i8 loads fly
%assign _r 96
%rep 64
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    R4_S_WAIT_LOADCNT    0                          ; trellis[0] + all 16 KiB qx_i8 ready
    PF_DS_STORE_B128     22, 24, 0
    PF_DS_STORE_B128     22, 28, 4096
    PF_DS_STORE_B128     22, 8,  8192
    PF_DS_STORE_B128     22, 18, 12288
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     23, R_VSRC(6)              ; v23 = LDS A base = kt*2048 + v6
    R4_S_MOV_B32         27, R_IMM(0)               ; kt = 0..7
    R4_S_CMP_EQ_U32      15, 58                     ; m_rem == 128?
    R4_S_CBRANCH_SCC0    .m2_kt_tail

    ; --- HOT PATH: Branchless m_rem == 128 (8x INT8 WMMA per K2=12 decode, 100% LDS A-loads) ---
.m2_kt_full:
    R4_DS_LOAD_B64       8,  23, 0                  ; A0 (m=0..15, LDS)
    R4_DS_LOAD_B64       10, 23, 256                ; A1 (m=16..31)
    R4_DS_LOAD_B64       12, 23, 512                ; A2 (m=32..47)
    R4_DS_LOAD_B64       18, 23, 768                ; A3 (m=48..63)
    R4_S_WAIT_LOADCNT    0                          ; trellis ready (hidden by prev 8 WMMAs)

    R4_V_ALIGNBIT_B32    24, R_VSRC(14), R_VSRC(15), R_VSRC(5)
    R4_V_ALIGNBIT_B32    25, R_VSRC(15), R_VSRC(16), R_VSRC(5)
    R4_V_ALIGNBIT_B32    26, R_VSRC(24), R_VSRC(25), R_IMM(14)

    R4_V_LSHRREV_B32_E32 29, R_IMM(16), 24
    R4_V_BFE_U32         28, R_VSRC(24), R_IMM(10), R_IMM(16)
    R4_V_BFE_U32         30, R_VSRC(24), R_IMM(4),  R_IMM(16)
    R4_V_LSHRREV_B32_E32 31, R_IMM(16), 26
    PF_DECODE_QUAD_I8    20

    R4_V_BFE_U32         29, R_VSRC(26), R_IMM(10), R_IMM(16)
    R4_V_BFE_U32         28, R_VSRC(26), R_IMM(4),  R_IMM(16)
    R4_V_BFE_U32         30, R_VSRC(25), R_IMM(12), R_IMM(16)
    R4_V_BFE_U32         31, R_VSRC(25), R_IMM(6),  R_IMM(16)
    PF_DECODE_QUAD_I8    21

    ; Prefetch NEXT K2=12 trellis BEFORE ALL 8 WMMAs (100% hidden behind 128+ WMMA cycles)
    PF_S_ADD64_U32       6,  22
    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_SUB_CO_U32      48, 48, R_IMM(1)
    R4_S_CMP_EQ_U32      48, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m2_no_tpf_full
    R4_GLOBAL_LOAD_B32   14, 2, 6, 0
    R4_GLOBAL_LOAD_B32   15, 3, 6, 0
    R4_GLOBAL_LOAD_B32   16, 4, 6, 0
.m2_no_tpf_full:

    R4_S_WAIT_DSCNT      0                          ; A0..A3 ready
    R4_DS_LOAD_B64       24, 23, 1024               ; A4 (m=64..79, LDS)
    R4_DS_LOAD_B64       26, 23, 1280               ; A5 (m=80..95)
    R4_DS_LOAD_B64       28, 23, 1536               ; A6 (m=96..111)
    R4_DS_LOAD_B64       30, 23, 1792               ; A7 (m=112..127)
    R4_V_ADD_NC_U32_E32  23, 43, 23                 ; v23 += 2048

    ; Fire WMMA 0..3 (hides A4..A7 LDS latency)
    R4_V_WMMA_I32_16X16X16_I8 96,  R_VSRC(8),  R_VSRC(20), R_VSRC(96)
    R4_V_WMMA_I32_16X16X16_I8 104, R_VSRC(10), R_VSRC(20), R_VSRC(104)
    R4_V_WMMA_I32_16X16X16_I8 112, R_VSRC(12), R_VSRC(20), R_VSRC(112)
    R4_V_WMMA_I32_16X16X16_I8 120, R_VSRC(18), R_VSRC(20), R_VSRC(120)

    R4_S_WAIT_DSCNT      0                          ; A4..A7 ready
    ; Fire WMMA 4..7
    R4_V_WMMA_I32_16X16X16_I8 128, R_VSRC(24), R_VSRC(20), R_VSRC(128)
    R4_V_WMMA_I32_16X16X16_I8 136, R_VSRC(26), R_VSRC(20), R_VSRC(136)
    R4_V_WMMA_I32_16X16X16_I8 144, R_VSRC(28), R_VSRC(20), R_VSRC(144)
    R4_V_WMMA_I32_16X16X16_I8 152, R_VSRC(30), R_VSRC(20), R_VSRC(152)

    R4_S_CMP_LT_U32      27, R_IMM(8)
    R4_S_CBRANCH_SCC1    .m2_kt_full
    R4_S_BRANCH          .m2_acc

    ; --- TAIL PATH: m_rem < 128 (1..8 active M-tiles, 100% LDS A-loads) ---
.m2_kt_tail:
    R4_S_WAIT_LOADCNT    0
    R4_V_ALIGNBIT_B32    24, R_VSRC(14), R_VSRC(15), R_VSRC(5)
    R4_V_ALIGNBIT_B32    25, R_VSRC(15), R_VSRC(16), R_VSRC(5)
    R4_V_ALIGNBIT_B32    26, R_VSRC(24), R_VSRC(25), R_IMM(14)

    R4_V_LSHRREV_B32_E32 29, R_IMM(16), 24
    R4_V_BFE_U32         28, R_VSRC(24), R_IMM(10), R_IMM(16)
    R4_V_BFE_U32         30, R_VSRC(24), R_IMM(4),  R_IMM(16)
    R4_V_LSHRREV_B32_E32 31, R_IMM(16), 26
    PF_DECODE_QUAD_I8    20
    R4_V_BFE_U32         29, R_VSRC(26), R_IMM(10), R_IMM(16)
    R4_V_BFE_U32         28, R_VSRC(26), R_IMM(4),  R_IMM(16)
    R4_V_BFE_U32         30, R_VSRC(25), R_IMM(12), R_IMM(16)
    R4_V_BFE_U32         31, R_VSRC(25), R_IMM(6),  R_IMM(16)
    PF_DECODE_QUAD_I8    21

    R4_DS_LOAD_B64       8,  23, 0
    R4_DS_LOAD_B64       10, 23, 256
    R4_DS_LOAD_B64       12, 23, 512
    R4_DS_LOAD_B64       18, 23, 768
    R4_S_WAIT_DSCNT      0
    R4_V_WMMA_I32_16X16X16_I8 96, R_VSRC(8), R_VSRC(20), R_VSRC(96)
    R4_S_CMP_LT_U32      R_IMM(16), 15
    R4_S_CBRANCH_SCC0    .m2_tl_hi
    R4_V_WMMA_I32_16X16X16_I8 104, R_VSRC(10), R_VSRC(20), R_VSRC(104)
    R4_S_CMP_LT_U32      R_IMM(32), 15
    R4_S_CBRANCH_SCC0    .m2_tl_hi
    R4_V_WMMA_I32_16X16X16_I8 112, R_VSRC(12), R_VSRC(20), R_VSRC(112)
    R4_S_CMP_LT_U32      R_IMM(48), 15
    R4_S_CBRANCH_SCC0    .m2_tl_hi
    R4_V_WMMA_I32_16X16X16_I8 120, R_VSRC(18), R_VSRC(20), R_VSRC(120)

.m2_tl_hi:
    R4_S_CMP_LT_U32      R_IMM(64), 15
    R4_S_CBRANCH_SCC0    .m2_tl_next
    R4_DS_LOAD_B64       8,  23, 1024
    R4_DS_LOAD_B64       10, 23, 1280
    R4_DS_LOAD_B64       12, 23, 1536
    R4_DS_LOAD_B64       18, 23, 1792
    R4_S_WAIT_DSCNT      0
    R4_V_WMMA_I32_16X16X16_I8 128, R_VSRC(8), R_VSRC(20), R_VSRC(128)
    R4_S_CMP_LT_U32      55, 15
    R4_S_CBRANCH_SCC0    .m2_tl_next
    R4_V_WMMA_I32_16X16X16_I8 136, R_VSRC(10), R_VSRC(20), R_VSRC(136)
    R4_S_CMP_LT_U32      56, 15
    R4_S_CBRANCH_SCC0    .m2_tl_next
    R4_V_WMMA_I32_16X16X16_I8 144, R_VSRC(12), R_VSRC(20), R_VSRC(144)
    R4_S_CMP_LT_U32      57, 15
    R4_S_CBRANCH_SCC0    .m2_tl_next
    R4_V_WMMA_I32_16X16X16_I8 152, R_VSRC(18), R_VSRC(20), R_VSRC(152)

.m2_tl_next:
    R4_V_ADD_NC_U32_E32  23, 43, 23                 ; v23 += 2048
    PF_S_ADD64_U32       6,  22
    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_SUB_CO_U32      48, 48, R_IMM(1)
    R4_S_CMP_EQ_U32      48, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m2_no_tpf_tail
    R4_GLOBAL_LOAD_B32   14, 2, 6, 0
    R4_GLOBAL_LOAD_B32   15, 3, 6, 0
    R4_GLOBAL_LOAD_B32   16, 4, 6, 0
.m2_no_tpf_tail:
    R4_S_CMP_LT_U32      27, R_IMM(8)
    R4_S_CBRANCH_SCC1    .m2_kt_tail

.m2_acc:
    ; Dequantize & accumulate v96..v159 -> outer FP32 v32..v95 using x_amax (s[32:33])
%macro M2_ACC_MTILE128 3            ; tile_idx (0..7), cmp_op, done_lbl
%if %1 > 0
    R4_S_CMP_LT_U32      %2, 15
    R4_S_CBRANCH_SCC0    %3
%endif
    R4_GLOBAL_LOAD_B128  24, 7, 32, ((%1) * 64 + 0)
    R4_GLOBAL_LOAD_B128  28, 7, 32, ((%1) * 64 + 16)
    R4_S_WAIT_LOADCNT    0
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (96 + (%1)*8 + _t), R_VSRC(96 + (%1)*8 + _t)
    R4_V_FMAC_F32_E32    (32 + (%1)*8 + _t), R_VSRC(24 + _t), (96 + (%1)*8 + _t)
%assign _t (_t + 1)
%endrep
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (100 + (%1)*8 + _t), R_VSRC(100 + (%1)*8 + _t)
    R4_V_FMAC_F32_E32    (36 + (%1)*8 + _t), R_VSRC(28 + _t), (100 + (%1)*8 + _t)
%assign _t (_t + 1)
%endrep
%endmacro

    M2_ACC_MTILE128      0, R_IMM(0),  .m2_acc_done
    M2_ACC_MTILE128      1, R_IMM(16), .m2_acc_done
    M2_ACC_MTILE128      2, R_IMM(32), .m2_acc_done
    M2_ACC_MTILE128      3, R_IMM(48), .m2_acc_done
    M2_ACC_MTILE128      4, R_IMM(64), .m2_acc_done
    M2_ACC_MTILE128      5, 55,        .m2_acc_done
    M2_ACC_MTILE128      6, 56,        .m2_acc_done
    M2_ACC_MTILE128      7, 57,        .m2_acc_done
.m2_acc_done:
    R4_S_BARRIER                                    ; ensure LDS 0x0000..0x3FFF free before next kb / epilogue
    PF_S_ADD64_U32       32, 28                     ; amax_ptr += 512 (s28=512)
    R4_S_ADD_CO_U32      26, 26, R_IMM(1)
    R4_S_CMP_LT_U32      26, 17
    R4_S_CBRANCH_SCC1    .m2_kb_loop

    ; Recompute epilogue lane offsets v10=lane*8, v11=lane*16, v12=(lane^16)*4 and jump to shared epilogue
    R4_V_LSHLREV_B32_E32 10, R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 11, R_IMM(4), 1
    R4_V_XOR_B32_E32     12, R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 12, R_IMM(2), 12
    R4_S_BRANCH          .epilogue

.done:
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
