; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_pf_bf16_gemm.asm - RDNA4 (gfx1201) Wide-M Native
; BF16 WMMA GEMM (v2: BM=64 x BN=128 x BK=32, 8 Wave32s, 1-Wait Burst Loads)
;
; Shape-tuned for ALL Mistral 5 Nano protected BF16 prefill GEMMs:
;   - w_decay_beta     : [48/96, 3072]
;   - MoE gate         : [512, 3072]
;   - MoE down_proj    : [768, 3072]
;   - MoE up_proj      : [1536/3072, 768] (flags bit 0 = accumulate_into_out)
;   - Indexer wq_b     : [512, 3072]
;   - Indexer wk       : [128, 3072]
;   - Indexer weights  : [4, 3072]
;
; Tile & Geometry:
;   - BM=64 x BN=128 x BK=32, 8 Wave32s/WG (block_x=256), 2x4 wave grid
;   - Each thread loads 1 row of A (8 F32 -> 4 BF16x2) and 2 rows of B (2x b128)
;     in one load burst (single s_wait_loadcnt 0)
;   - Each wave computes 32x32 via 2x2 v_wmma_f32_16x16x16_bf16 (64 VGPRs)
;   - 80B bank-conflict-free LDS row stride (15,360B <= 16 KiB -> 2 WGs/CU)
;
; Kernarg (48B, ABI-matched to k_m5_bf16_gemv.asm):
;   +0x00: u64 y_f32          (f32[M, N], stride y_stride_bytes)
;   +0x08: u64 W_bf16         (bf16[N, K], row-major)
;   +0x10: u64 x_f32          (f32[M, K], stride x_stride_bytes)
;   +0x18: u32 N              (output rows, >= 1)
;   +0x1C: u32 K              (inner dim, multiple of 32)
;   +0x20: u32 y_stride_bytes (e.g. N * 4)
;   +0x24: u32 x_stride_bytes (e.g. K * 4)
;   +0x28: u32 M              (tokens, >= 1)
;   +0x2C: u32 flags          (bit 0: 1 = accumulate_into_out, 0 = overwrite)
;
; Launch:
;   block_x   = 256 (8 Wave32s)
;   grid_x    = ((M + 63) / 64) * ((N + 127) / 128) * 256
;   lds_bytes = 15360
;   VGPRs     = 64 (v0..v63)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"
%include "pf_isa.inc"

RDNA4_KERNEL_DESC 256, 48, 15360, 64, 0, 0x80
times (256 - 64) db 0

%macro PACK_2F32_BF16 3             ; vdst, vlo, vhi
    R4_V_BFE_U32         10, R_VSRC(%2), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32  10, 30, 10
    R4_V_ADD_NC_U32_E32  10, R_VSRC(%2), 10
    R4_V_BFE_U32         11, R_VSRC(%3), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32  11, 30, 11
    R4_V_ADD_NC_U32_E32  11, R_VSRC(%3), 11
    R4_V_PERM_B32        %1, R_VSRC(11), R_VSRC(10), 31
%endmacro

    R4_S_MOV_B32         2,  S_TTMP9
    R4_S_LOAD_B256       4,  0, 0                   ; y, W, x, N, K
    R4_S_LOAD_B128       12, 0, 32                  ; y_stride, x_stride, M, flags
    R4_S_WAIT_KMCNT      0

    ; num_nb = (N + 127) >> 7; tgid_x = m_blk * num_nb + n_blk
    R4_S_MOV_B32_LIT     16, 127
    R4_S_ADD_CO_U32      16, 10, 16
    R4_S_LSHR_B32        16, 16, R_IMM(7)
    R4_S_MOV_B32         17, R_IMM(0)
.div_nb:
    R4_S_CMP_GE_U32      2,  16
    R4_S_CBRANCH_SCC0    .div_nb_done
    R4_S_SUB_CO_U32      2,  2,  16
    R4_S_ADD_CO_U32      17, 17, R_IMM(1)
    R4_S_BRANCH          .div_nb
.div_nb_done:
    R4_S_LSHL_B32        18, 17, R_IMM(6)           ; s18 = m_base = m_blk * 64
    R4_S_LSHL_B32        19, 2,  R_IMM(7)           ; s19 = n_base = n_blk * 128
    R4_S_CMP_LT_U32      18, 14
    R4_S_CBRANCH_SCC0    .done
    R4_S_CMP_LT_U32      19, 10
    R4_S_CBRANCH_SCC0    .done

    ; Wave & lane geometry (8 waves: wy = wave>>2 in 0..1, wx = wave&3 in 0..3)
    R4_V_AND_B32_E32     9,  R_IMM(31), 0           ; v9 = lane
    R4_V_LSHRREV_B32_E32 10, R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 20, 10                   ; s20 = wave (0..7)
    R4_S_LSHR_B32        21, 20, R_IMM(2)           ; s21 = wy (0..1)
    R4_S_AND_B32         22, 20, R_IMM(3)           ; s22 = wx (0..3)

    R4_S_LSHL_B32        23, 11, R_IMM(1)           ; s23 = w_stride = K * 2
    R4_S_LSHR_B32        24, 11, R_IMM(5)           ; s24 = k_iters = K / 32
    R4_S_MOV_B32_LIT     25, 128                    ; x step (32 * 4B)
    R4_S_MOV_B32_LIT     26, 64                     ; W step (32 * 2B)
    R4_S_MOV_B32_LIT     30, 0x00007FFF
    R4_S_MOV_B32_LIT     31, 0x07060302

    ; Cooperative loader (256 threads):
    ;   ld_row0 = tid >> 2 (0..63), ld_c = tid & 3 (0..3 -> 8 elems/chunk)
    ;   A: 1 row/thread (ld_row0 in 0..63)
    ;   B: 2 rows/thread (ld_row0 in 0..63 and ld_row0+64 in 64..127)
    R4_V_LSHRREV_B32_E32 10, R_IMM(2), 0            ; v10 = ld_row0 (0..63)
    R4_V_AND_B32_E32     11, R_IMM(3), 0            ; v11 = ld_c (0..3)

    R4_V_ADD_NC_U32_E32  12, 18, 10                 ; m_base + ld_row0
    R4_V_CMP_GT_U32_E32  14, 12
    R4_S_MOV_B32         40, S_VCC_LO               ; s40 = m_valid

    R4_V_ADD_NC_U32_E32  14, 19, 10                 ; n_base + ld_row0
    R4_V_CMP_GT_U32_E32  10, 14
    R4_S_MOV_B32         42, S_VCC_LO               ; s42 = n0_valid
    R4_V_ADD_NC_U32_E32  15, R_IMM(64), 14          ; n_base + ld_row0 + 64
    R4_V_CMP_GT_U32_E32  10, 15
    R4_S_MOV_B32         43, S_VCC_LO               ; s43 = n1_valid

    ; Global load byte offsets: v2 = x_off, v4 = w0_off, v5 = w1_off
    R4_V_LSHLREV_B32_E32 2,  R_IMM(5), 11
    R4_V_MUL_LO_U32      3,  R_VSRC(12), 13
    R4_V_ADD_NC_U32_E32  2,  R_VSRC(3), 2

    R4_V_LSHLREV_B32_E32 4,  R_IMM(4), 11
    R4_V_MUL_LO_U32      5,  R_VSRC(14), 23
    R4_V_ADD_NC_U32_E32  4,  R_VSRC(5), 4
    R4_V_MUL_LO_U32      5,  R_VSRC(15), 23
    R4_V_LSHLREV_B32_E32 14, R_IMM(4), 11
    R4_V_ADD_NC_U32_E32  5,  R_VSRC(5), 14

    ; LDS store offset: v1 = ld_row0 * 80 + ld_c * 16 (A at +0, B0 at +5120, B1 at +10240)
    R4_S_MOV_B32_LIT     27, 80
    R4_V_MUL_LO_U32      1,  R_VSRC(10), 27
    R4_V_LSHLREV_B32_E32 12, R_IMM(4), 11
    R4_V_ADD_NC_U32_E32  1,  R_VSRC(1), 12

    ; WMMA LDS load offsets:
    R4_V_AND_B32_E32     10, R_IMM(15), 9
    R4_V_LSHRREV_B32_E32 11, R_IMM(4),  9
    R4_V_LSHLREV_B32_E32 11, R_IMM(4),  11

    R4_S_LSHL_B32        28, 21, R_IMM(5)           ; wy * 32
    R4_V_ADD_NC_U32_E32  6,  28, 10
    R4_V_MUL_LO_U32      6,  R_VSRC(6), 27
    R4_V_ADD_NC_U32_E32  6,  R_VSRC(6), 11

    R4_S_LSHL_B32        28, 22, R_IMM(5)           ; wx * 32
    R4_V_ADD_NC_U32_E32  7,  28, 10
    R4_V_MUL_LO_U32      7,  R_VSRC(7), 27
    R4_V_ADD_NC_U32_E32  7,  R_VSRC(7), 11
    R4_V_MOV_B32_LIT     12, 5120
    R4_V_ADD_NC_U32_E32  7,  R_VSRC(12), 7

%assign _r 32
%rep 32
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    R4_S_MOV_B32         29, R_IMM(0)

; ============================================================================
; Main K-Loop (1 Single Burst Wait + 2x2 BF16 WMMA x 2 K-steps)
; ============================================================================
.k_loop:
%assign _r 16
%rep 16
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep
    R4_S_AND_SAVEEXEC_B32 44, 42
    R4_GLOBAL_LOAD_B128  24, 4, 6, 0                ; B0
    R4_S_MOV_B32         S_EXEC_LO, 44
    R4_S_AND_SAVEEXEC_B32 44, 43
    R4_GLOBAL_LOAD_B128  28, 5, 6, 0                ; B1
    R4_S_MOV_B32         S_EXEC_LO, 44
    R4_S_AND_SAVEEXEC_B32 44, 40
    R4_GLOBAL_LOAD_B128  16, 2, 8, 0                ; A lo
    R4_GLOBAL_LOAD_B128  20, 2, 8, 16               ; A hi
    R4_S_MOV_B32         S_EXEC_LO, 44
    R4_S_WAIT_LOADCNT    0

    PF_DS_STORE_B128     1, 24, 5120
    PF_DS_STORE_B128     1, 28, 10240

    PACK_2F32_BF16       12, 16, 17
    PACK_2F32_BF16       13, 18, 19
    PACK_2F32_BF16       14, 20, 21
    PACK_2F32_BF16       15, 22, 23
    PF_DS_STORE_B128     1, 12, 0

    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; K-step 0
    R4_DS_LOAD_B128      16, 6, 0
    R4_DS_LOAD_B128      20, 6, 1280
    R4_DS_LOAD_B128      24, 7, 0
    R4_DS_LOAD_B128      28, 7, 1280
    R4_S_WAIT_DSCNT      0
    PF_V_WMMA_F32_16X16X16_BF16 32, R_VSRC(16), R_VSRC(24), R_VSRC(32)
    PF_V_WMMA_F32_16X16X16_BF16 40, R_VSRC(16), R_VSRC(28), R_VSRC(40)
    PF_V_WMMA_F32_16X16X16_BF16 48, R_VSRC(20), R_VSRC(24), R_VSRC(48)
    PF_V_WMMA_F32_16X16X16_BF16 56, R_VSRC(20), R_VSRC(28), R_VSRC(56)

    ; K-step 1
    R4_DS_LOAD_B128      16, 6, 32
    R4_DS_LOAD_B128      20, 6, 1312
    R4_DS_LOAD_B128      24, 7, 32
    R4_DS_LOAD_B128      28, 7, 1312
    R4_S_WAIT_DSCNT      0
    PF_V_WMMA_F32_16X16X16_BF16 32, R_VSRC(16), R_VSRC(24), R_VSRC(32)
    PF_V_WMMA_F32_16X16X16_BF16 40, R_VSRC(16), R_VSRC(28), R_VSRC(40)
    PF_V_WMMA_F32_16X16X16_BF16 48, R_VSRC(20), R_VSRC(24), R_VSRC(48)
    PF_V_WMMA_F32_16X16X16_BF16 56, R_VSRC(20), R_VSRC(28), R_VSRC(56)

    R4_S_BARRIER
    PF_S_ADD64_U32       6, 26
    PF_S_ADD64_U32       8, 25
    R4_S_ADD_CO_U32      29, 29, R_IMM(1)
    R4_S_CMP_LT_U32      29, 24
    R4_S_CBRANCH_SCC1    .k_loop

; ============================================================================
; Epilogue
; ============================================================================
    R4_V_AND_B32_E32     10, R_IMM(15), 9
    R4_V_LSHRREV_B32_E32 11, R_IMM(4),  9
    R4_V_LSHLREV_B32_E32 11, R_IMM(3),  11

    R4_S_LSHL_B32        28, 21, R_IMM(5)
    R4_S_ADD_CO_U32      28, 18, 28
    R4_V_ADD_NC_U32_E32  12, 28, 11

    R4_S_LSHL_B32        28, 22, R_IMM(5)
    R4_S_ADD_CO_U32      28, 19, 28
    R4_V_ADD_NC_U32_E32  13, 28, 10

    R4_S_AND_B32         15, 15, R_IMM(1)

%macro EP_STORE_TILE 4
    R4_V_ADD_NC_U32_E32  14, R_IMM(%3), 13
    R4_V_CMP_GT_U32_E32  10, 14
    R4_S_AND_SAVEEXEC_B32 45, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .%[%4]_skip
    R4_V_ADD_NC_U32_E32  15, R_IMM(%2), 12
    R4_V_MUL_LO_U32      16, R_VSRC(15), 12
    R4_V_LSHLREV_B32_E32 17, R_IMM(2), 14
    R4_V_ADD_NC_U32_E32  16, R_VSRC(16), 17
%assign _r 0
%rep 8
    R4_V_CMP_GT_U32_E32  14, 15
    R4_S_AND_SAVEEXEC_B32 46, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .%[%4]_r%[_r]_end
    R4_S_CMP_EQ_U32      15, R_IMM(0)
    R4_S_CBRANCH_SCC1    .%[%4]_r%[_r]_st
    R4_GLOBAL_LOAD_B32   18, 16, 4, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     ((%1) + _r), R_VSRC((%1) + _r), 18
.%[%4]_r%[_r]_st:
    R4_GLOBAL_STORE_B32  16, ((%1) + _r), 4, 0
.%[%4]_r%[_r]_end:
    R4_S_MOV_B32         S_EXEC_LO, 46
%if _r < 7
    R4_V_ADD_NC_U32_E32  15, R_IMM(1), 15
    R4_V_ADD_NC_U32_E32  16, 12, 16
%endif
%assign _r (_r + 1)
%endrep
.%[%4]_skip:
    R4_S_MOV_B32         S_EXEC_LO, 45
%endmacro

    EP_STORE_TILE        32, 0,  0,  c00
    EP_STORE_TILE        40, 0,  16, c01
    EP_STORE_TILE        48, 16, 0,  c10
    EP_STORE_TILE        56, 16, 16, c11

.done:
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
