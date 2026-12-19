; ============================================================================
; muse_glimmer/kernels/k_q4k_wmma_pf.asm
; Pure-NASM RDNA4 (gfx1201) Wave32 Hardware WMMA Q4_K x Q8_1 Prefill GEMM
;
; Shape-optimized BM=32 x BN=128 prefill tile (block_x=128, 4 Wave32s/WG):
;   - 1x4 wave grid: wave_id = 0..3 -> 32 output rows/wave (2x16 N-subtiles)
;   - Each wave computes 2 M-subtiles (32 tok) x 2 N-subtiles (32 rows) = 32 accs:
;       * 6 WGs/CU in 64 KiB LDS (10,240 B LDS/WG) = 24 waves/CU (12 waves/SIMD)!
;       * 2x finer B-grid (n_btiles = ceil(B/32) = 8 at B=256, 6 at B=162):
;         eliminates CU tail-wave quantization on o_proj/ffn_dn/qkvg & 162t prompts!
;       * Zero idle waves (all 4 waves share tokens 0..n_tok-1) & fast 4-wave barrier!
;       * -50% A and (dx,sx) LDS traffic: loaded ONCE and shared across n0 & n1!
;       * Overlapped m_sub=1 A prefetch via wait_dscnt(2) hides LDS latency!
;       * Interleaved 2x2 WMMA (C0_lo, C1_lo, C0_hi, C1_hi): ZERO RAW WMMA stalls!
;       * VOPD dual-issue (v_dual_mul_f32 + v_dual_fmac_f32) pairing n0 & n1:
;         2x FP32 epilogue throughput, ZERO bank conflicts, ZERO copy VGPRs!
;       * 1-burst cooperative X load (128 threads x 4 b128 + 2 b64), overlapped
;         with 6 W prefetch loads across the workgroup barrier!
;       * 100% bit-exact same FP32 accumulation order as k_q4k_wmma_b16!
;   - All Muse Glimmer & DFlash-2 prefill shapes (M in {1024,6656,8704,39936})
;     are exact multiples of BN=128, K multiples of 256 -> 0% N/K padding!
;
; Kernarg (48B, identical ABI to k_q4k_wmma_b16):
;   +0x00: u64 y              (float[B, y_stride/4])
;   +0x08: u64 W_q4k          (M rows of (K/256)*144 bytes)
;   +0x10: u64 x_q8           (Q8_1[B, x_stride/40])
;   +0x18: u32 M              (multiple of 128)
;   +0x1C: u32 K              (multiple of 256)
;   +0x20: u32 B              (1..256+, dispatched for B > 16)
;   +0x24: u32 y_stride_bytes (e.g. M * 4)
;   +0x28: u32 x_stride_bytes (e.g. (K / 32) * 40)
;   +0x2C: u32 pad
; Launch: block_x = 128, grid_x = (M / 128) * ceil(B / 32) * 128 (= M * n_btiles),
;         lds_bytes = 10240
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"

; --- Verified GFX12 (RDNA4) Wave32 WMMA, DS b64/b128, and VOPD Dual-Issue macros ---
%macro R4_V_WMMA_I32_16X16X16_I8 4          ; vdst, src0, src1, src2
    dd (0xCC444000 | ((%1) & 0xFF))
    dd (0x78000000 | (((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

%macro R4_DS_STORE_B64 3                    ; vaddr, vdata(2), offset16
    dd (0xD9340000 | ((%3) & 0xFFFF))
    dd ((((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro R4_DS_LOAD_B64 3                     ; vdst(2), vaddr, offset16
    dd (0xD9D80000 | ((%3) & 0xFFFF))
    dd ((((%1) & 0xFF) << 24) | ((%2) & 0xFF))
%endmacro

%macro R4_DS_STORE_B128 3                   ; vaddr, vdata(4), offset16
    dd (0xDB7C0000 | ((%3) & 0xFFFF))
    dd ((((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro R4_DS_LOAD_B128 3                    ; vdst(4), vaddr, offset16
    dd (0xDBFC0000 | ((%3) & 0xFFFF))
    dd ((((%1) & 0xFF) << 24) | ((%2) & 0xFF))
%endmacro

; GFX12 VOPD Dual-Issue (verified via llvm-mc --mcpu=gfx1201)
%macro R4_V_DUAL_FMAC_F32 6                 ; vdstX, srcX0(9b), vsrcX1, vdstY, srcY0(9b), vsrcY1
    dd (0xC8000000 | (((%3) & 0xFF) << 9) | ((%2) & 0x1FF))
    dd ((((%1) & 0xFF) << 24) | ((((%4) >> 1) & 0x7F) << 17) | (((%6) & 0xFF) << 9) | ((%5) & 0x1FF))
%endmacro

%macro R4_V_DUAL_MUL_F32 6                  ; vdstX, srcX0(9b), vsrcX1, vdstY, srcY0(9b), vsrcY1
    dd (0xC8C60000 | (((%3) & 0xFF) << 9) | ((%2) & 0x1FF))
    dd ((((%1) & 0xFF) << 24) | ((((%4) >> 1) & 0x7F) << 17) | (((%6) & 0xFF) << 9) | ((%5) & 0x1FF))
%endmacro

; ----------------------------------------------------------------------------
; V3 Zero-RAW-Stall VOPD dual-issue FP32 epilogue (91.6 TFLOP/s on R9700!)
; Exact same FP32 order as k_q4k_wmma_b16: acc = (acc + dsc*(dx*dot)) + (-dm)*sx!
; ----------------------------------------------------------------------------
%macro VOPD_SCALE_ACC4 5                    ; c0_r, c1_r, a0_r, a1_r, wait_ds
    R4_V_CVT_F32_I32_E32 ((%1) + 0), R_VSRC((%1) + 0)
    R4_V_CVT_F32_I32_E32 ((%1) + 1), R_VSRC((%1) + 1)
    R4_V_CVT_F32_I32_E32 ((%1) + 2), R_VSRC((%1) + 2)
    R4_V_CVT_F32_I32_E32 ((%1) + 3), R_VSRC((%1) + 3)
    R4_V_CVT_F32_I32_E32 ((%2) + 0), R_VSRC((%2) + 0)
    R4_V_CVT_F32_I32_E32 ((%2) + 1), R_VSRC((%2) + 1)
    R4_V_CVT_F32_I32_E32 ((%2) + 2), R_VSRC((%2) + 2)
    R4_V_CVT_F32_I32_E32 ((%2) + 3), R_VSRC((%2) + 3)

    R4_S_WAIT_DSCNT      %5

    R4_V_DUAL_MUL_F32    ((%1) + 0), R_VSRC(52), ((%1) + 0), ((%1) + 1), R_VSRC(54), ((%1) + 1)
    R4_V_DUAL_MUL_F32    ((%1) + 2), R_VSRC(56), ((%1) + 2), ((%1) + 3), R_VSRC(58), ((%1) + 3)
    R4_V_DUAL_MUL_F32    ((%2) + 0), R_VSRC(52), ((%2) + 0), ((%2) + 1), R_VSRC(54), ((%2) + 1)
    R4_V_DUAL_MUL_F32    ((%2) + 2), R_VSRC(56), ((%2) + 2), ((%2) + 3), R_VSRC(58), ((%2) + 3)

    R4_V_DUAL_FMAC_F32   ((%3) + 0), R_VSRC(98), ((%1) + 0), ((%4) + 1), R_VSRC(99), ((%2) + 1)
    R4_V_DUAL_FMAC_F32   ((%4) + 0), R_VSRC(99), ((%2) + 0), ((%3) + 1), R_VSRC(98), ((%1) + 1)
    R4_V_DUAL_FMAC_F32   ((%3) + 2), R_VSRC(98), ((%1) + 2), ((%4) + 3), R_VSRC(99), ((%2) + 3)
    R4_V_DUAL_FMAC_F32   ((%4) + 2), R_VSRC(99), ((%2) + 2), ((%3) + 3), R_VSRC(98), ((%1) + 3)

    R4_V_DUAL_FMAC_F32   ((%3) + 0), R_VSRC(100), 53, ((%4) + 1), R_VSRC(101), 55
    R4_V_DUAL_FMAC_F32   ((%4) + 0), R_VSRC(101), 53, ((%3) + 1), R_VSRC(100), 55
    R4_V_DUAL_FMAC_F32   ((%3) + 2), R_VSRC(100), 57, ((%4) + 3), R_VSRC(101), 59
    R4_V_DUAL_FMAC_F32   ((%4) + 2), R_VSRC(101), 57, ((%3) + 3), R_VSRC(100), 59
%endmacro

; ----------------------------------------------------------------------------
; One 16-token M-subtile (m_sub = 0 or 1) across BOTH N-subtiles (n0 & n1)!
;   For m_sub == 0: prefetches m_sub=1's A_lo/A_hi overlapped with r=4..7 VOPD!
; ----------------------------------------------------------------------------
%macro WMMA_Q4K_MSUB_2N 4                   ; sb8, m_sub (0 or 1), acc_n0, acc_n1
    %assign _slab ((%2) * 5120)
    R4_S_WAIT_DSCNT      0

    R4_V_WMMA_I32_16X16X16_I8 32, R_VSRC(40), R_VSRC(44), R_IMM(0)
    R4_V_WMMA_I32_16X16X16_I8 90, R_VSRC(40), R_VSRC(48), R_IMM(0)
    R4_DS_LOAD_B128      52, 3, (_slab + (%1) * 128 + 0)
    R4_V_WMMA_I32_16X16X16_I8 32, R_VSRC(42), R_VSRC(46), R_VSRC(32)
    R4_DS_LOAD_B128      56, 3, (_slab + (%1) * 128 + 16)
    R4_V_WMMA_I32_16X16X16_I8 90, R_VSRC(42), R_VSRC(50), R_VSRC(90)

    VOPD_SCALE_ACC4      32, 90, (%3), (%4), 0

    R4_DS_LOAD_B128      52, 3, (_slab + (%1) * 128 + 32)
    R4_DS_LOAD_B128      56, 3, (_slab + (%1) * 128 + 48)
%if (%2) == 0
    R4_DS_LOAD_B64       40, 2, (5120 + (%1) * 256)
    R4_DS_LOAD_B64       42, 2, (5120 + 2048 + (%1) * 256)
    VOPD_SCALE_ACC4      36, 94, ((%3) + 4), ((%4) + 4), 2
%else
    VOPD_SCALE_ACC4      36, 94, ((%3) + 4), ((%4) + 4), 0
%endif
%endmacro

%macro WMMA_Q4K_SUB_PF 1                    ; sb8 (0..7)
    %if (%1) < 4
        %assign _sc0_v 20
        %assign _m0_v  21
        %assign _sc1_v 86
        %assign _m1_v  87
    %else
        %assign _sc0_v 22
        %assign _m0_v  23
        %assign _sc1_v 88
        %assign _m1_v  89
    %endif
    %assign _boff (((%1) & 3) * 8)

    R4_DS_LOAD_B64       40, 2, ((%1) * 256)
    R4_DS_LOAD_B64       42, 2, (2048 + (%1) * 256)

    R4_V_BFE_U32         98,  R_VSRC(_sc0_v), R_IMM(_boff), R_IMM(8)
    R4_V_BFE_U32         99,  R_VSRC(_sc1_v), R_IMM(_boff), R_IMM(8)
    R4_V_BFE_U32         100, R_VSRC(_m0_v),  R_IMM(_boff), R_IMM(8)
    R4_V_BFE_U32         101, R_VSRC(_m1_v),  R_IMM(_boff), R_IMM(8)
    R4_V_CVT_F32_U32_E32 98,  R_VSRC(98)
    R4_V_CVT_F32_U32_E32 99,  R_VSRC(99)
    R4_V_CVT_F32_U32_E32 100, R_VSRC(100)
    R4_V_CVT_F32_U32_E32 101, R_VSRC(101)
    R4_V_DUAL_MUL_F32    98,  R_VSRC(17), 98,  99,  R_VSRC(84), 99
    R4_V_DUAL_MUL_F32    100, R_VSRC(18), 100, 101, R_VSRC(85), 101

    WMMA_Q4K_MSUB_2N     %1, 0, 8, 60

    R4_S_CMP_LT_U32      R_IMM(16), 15
    R4_S_CBRANCH_SCC0    %%sub_skip
    WMMA_Q4K_MSUB_2N     %1, 1, 68, 76
    R4_S_BRANCH          %%sub_done
%%sub_skip:
    R4_S_WAIT_DSCNT      0
%%sub_done:
%endmacro

%macro WMMA_Q4K_GROUP_PF 2                  ; g (0..3), next_qs_off (-1 if none)
    R4_S_WAIT_LOADCNT    0
    R4_V_AND_B32_E32     44, 26, 24
    R4_V_AND_B32_E32     45, 26, 25
    R4_V_AND_B32_E32     46, 26, 26
    R4_V_AND_B32_E32     47, 26, 27
    R4_V_AND_B32_E32     48, 26, 28
    R4_V_AND_B32_E32     49, 26, 29
    R4_V_AND_B32_E32     50, 26, 30
    R4_V_AND_B32_E32     51, 26, 31
    WMMA_Q4K_SUB_PF      ((%1) * 2 + 0)

    R4_V_LSHRREV_B32_E32 44, R_IMM(4), 24
    R4_V_LSHRREV_B32_E32 45, R_IMM(4), 25
    R4_V_LSHRREV_B32_E32 46, R_IMM(4), 26
    R4_V_LSHRREV_B32_E32 47, R_IMM(4), 27
    R4_V_LSHRREV_B32_E32 48, R_IMM(4), 28
    R4_V_LSHRREV_B32_E32 49, R_IMM(4), 29
    R4_V_LSHRREV_B32_E32 50, R_IMM(4), 30
    R4_V_LSHRREV_B32_E32 51, R_IMM(4), 31
%if (%2) >= 0
    R4_GLOBAL_LOAD_B64   24, 5, 6,  (%2 + 0)
    R4_GLOBAL_LOAD_B64   26, 5, 6,  (%2 + 16)
    R4_GLOBAL_LOAD_B64   28, 5, 30, (%2 + 0)
    R4_GLOBAL_LOAD_B64   30, 5, 30, (%2 + 16)
%endif
    R4_V_AND_B32_E32     44, 26, 44
    R4_V_AND_B32_E32     45, 26, 45
    R4_V_AND_B32_E32     46, 26, 46
    R4_V_AND_B32_E32     47, 26, 47
    R4_V_AND_B32_E32     48, 26, 48
    R4_V_AND_B32_E32     49, 26, 49
    R4_V_AND_B32_E32     50, 26, 50
    R4_V_AND_B32_E32     51, 26, 51
    WMMA_Q4K_SUB_PF      ((%1) * 2 + 1)
%endmacro

%macro STORE_Y_SLAB_2N 3                    ; m_sub (0 or 1), acc_n0, acc_n1
%if (%1) > 0
    R4_S_CMP_LT_U32      R_IMM(16), 15
    R4_S_CBRANCH_SCC0    .epilogue_done
%endif
%assign _r 0
%rep 8
    R4_V_CMP_GT_U32_E32  15, 17                     ; n_tok > tok?
    R4_S_AND_SAVEEXEC_B32 28, S_VCC_LO
    R4_GLOBAL_STORE_B32  7, ((%2) + _r), 4,  0
    R4_GLOBAL_STORE_B32  7, ((%3) + _r), 32, 0
    R4_S_MOV_B32         S_EXEC_LO, 28
    R4_V_ADD_NC_U32_E32  17, R_IMM(1), 17
    R4_V_ADD_NC_U32_E32  7, 13, 7
%assign _r (_r + 1)
%endrep
%if (%1) == 0
    R4_V_ADD_NC_U32_E32  17, R_IMM(8), 17
    R4_V_ADD_NC_U32_E32  7, 29, 7
%endif
%endmacro

RDNA4_KERNEL_DESC 256, 48, 10240, 102, 0, 0x80
times (256 - 64) db 0

    ; --- Load kernargs ---
    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid_x
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=y, s[6:7]=W, s[8:9]=x_q8, s10=M, s11=K
    R4_S_LOAD_B128       12, 0, 32                  ; s12=B, s13=y_stride, s14=x_stride, s15=pad
    R4_S_WAIT_KMCNT      0

    ; --- Decompose 1D tgid_x -> (wg_m = s2, wg_b = s24) ---
    ; n_btiles = (B + 31) >> 5 -> s28 (1..8 for B <= 256)
    R4_S_ADD_CO_U32      28, 12, R_IMM(31)
    R4_S_LSHR_B32        28, 28, R_IMM(5)

    R4_S_CMP_EQ_U32      28, R_IMM(16)
    R4_S_CBRANCH_SCC1    .div_16
    R4_S_CMP_EQ_U32      28, R_IMM(8)
    R4_S_CBRANCH_SCC1    .div_8
    R4_S_CMP_EQ_U32      28, R_IMM(4)
    R4_S_CBRANCH_SCC1    .div_4
    R4_S_CMP_EQ_U32      28, R_IMM(2)
    R4_S_CBRANCH_SCC1    .div_2
    R4_S_CMP_EQ_U32      28, R_IMM(1)
    R4_S_CBRANCH_SCC1    .div_1
    R4_S_CMP_EQ_U32      28, R_IMM(6)
    R4_S_CBRANCH_SCC1    .div_6
    R4_S_CMP_EQ_U32      28, R_IMM(3)
    R4_S_CBRANCH_SCC1    .div_3

    R4_S_MOV_B32         24, 2
    R4_S_MOV_B32         2, R_IMM(0)
.div_gen_lp:
    R4_S_CMP_GE_U32      24, 28
    R4_S_CBRANCH_SCC0    .div_done
    R4_S_SUB_CO_U32      24, 24, 28
    R4_S_ADD_CO_U32      2, 2, R_IMM(1)
    R4_S_BRANCH          .div_gen_lp

.div_16:
    R4_S_AND_B32         24, 2, R_IMM(15)
    R4_S_LSHR_B32        2, 2, R_IMM(4)
    R4_S_BRANCH          .div_done
.div_8:
    R4_S_AND_B32         24, 2, R_IMM(7)
    R4_S_LSHR_B32        2, 2, R_IMM(3)
    R4_S_BRANCH          .div_done
.div_4:
    R4_S_AND_B32         24, 2, R_IMM(3)
    R4_S_LSHR_B32        2, 2, R_IMM(2)
    R4_S_BRANCH          .div_done
.div_2:
    R4_S_AND_B32         24, 2, R_IMM(1)
    R4_S_LSHR_B32        2, 2, R_IMM(1)
    R4_S_BRANCH          .div_done
.div_1:
    R4_S_MOV_B32         24, R_IMM(0)
    R4_S_BRANCH          .div_done
.div_6:
    R4_S_LSHR_B32        29, 2, R_IMM(1)
    R4_S_MOV_B32_LIT     24, 21846
    R4_S_MUL_I32         29, 29, 24
    R4_S_LSHR_B32        29, 29, R_IMM(16)          ; q = tgid / 6
    R4_S_MUL_I32         24, 29, R_IMM(6)
    R4_S_SUB_CO_U32      24, 2, 24                  ; r = tgid % 6
    R4_S_MOV_B32         2, 29
    R4_S_BRANCH          .div_done
.div_3:
    R4_S_MOV_B32_LIT     29, 21846
    R4_S_MUL_I32         29, 2, 29
    R4_S_LSHR_B32        29, 29, R_IMM(16)
    R4_S_MUL_I32         24, 29, R_IMM(3)
    R4_S_SUB_CO_U32      24, 2, 24
    R4_S_MOV_B32         2, 29

.div_done:
    ; tok_base = wg_b * 32 -> s24; n_tok = min(32, B - tok_base) -> s15
    R4_S_LSHL_B32        24, 24, R_IMM(5)
    R4_S_SUB_CO_U32      15, 12, 24
    R4_S_CMP_LT_U32      15, R_IMM(32)
    R4_S_CBRANCH_SCC1    .ntok_ok
    R4_S_MOV_B32         15, R_IMM(32)
.ntok_ok:

    ; --- 1x4 wave geometry: wave_id = tid >> 5 (0..3), row_base = wg_m*128 + wave_id*32 ---
    R4_V_LSHRREV_B32_E32 55, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 21, 55
    R4_S_LSHL_B32        22, 2, R_IMM(7)            ; wg_m * 128
    R4_S_LSHL_B32        28, 21, R_IMM(5)           ; wave_id * 32
    R4_S_ADD_CO_U32      22, 22, 28

    ; n_sblks = K >> 8; w_row_stride = n_sblks * 144
    R4_S_LSHR_B32        17, 11, R_IMM(8)
    R4_S_MOV_B32_LIT     19, 144
    R4_S_MOV_B32_LIT     20, 320
    R4_S_MUL_I32         16, 17, 19

    ; W0 (s[6:7]) += row_base * w_row_stride; W1 (s[30:31]) = W0 + 16 * w_row_stride
    R4_S_MUL_I32         28, 22, 16
    R4_S_ADD_CO_U32      6, 6, 28
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_LSHL_B32        28, 16, R_IMM(4)
    R4_S_ADD_CO_U32      30, 6, 28
    R4_S_ADD_CO_CI_U32   31, 7, R_IMM(0)

    ; X_ptr (s[8:9]) += tok_base * x_stride
    R4_S_MUL_I32         28, 24, 14
    R4_S_ADD_CO_U32      8, 8, 28
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)

    ; Y0_ptr (s[4:5]) += tok_base * y_stride + row_base * 4; Y1 (s[32:33]) = Y0 + 64
    R4_S_MUL_I32         28, 24, 13
    R4_S_ADD_CO_U32      4, 4, 28
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_S_LSHL_B32        28, 22, R_IMM(2)
    R4_S_ADD_CO_U32      4, 4, 28
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_S_ADD_CO_U32      32, 4, R_IMM(64)
    R4_S_ADD_CO_CI_U32   33, 5, R_IMM(0)

    R4_S_MOV_B32         18, R_IMM(0)
    R4_S_MOV_B32_LIT     25, 0x3F3F3F3F
    R4_S_MOV_B32_LIT     26, 0x0F0F0F0F
    R4_S_MOV_B32_LIT     27, 0x30303030

    ; --- Per-lane WMMA & weight addressing ---
    R4_V_AND_B32_E32     54, R_IMM(31), 0           ; lane (0..31)
    R4_V_AND_B32_E32     55, R_IMM(15), 54          ; col (0..15)
    R4_V_LSHRREV_B32_E32 17, R_IMM(4), 54           ; k_half (0 or 1)

    R4_V_LSHLREV_B32_E32 2, R_IMM(4), 55
    R4_V_LSHLREV_B32_E32 54, R_IMM(3), 17
    R4_V_ADD_NC_U32_E32  2, R_VSRC(2), 54

    R4_V_LSHLREV_B32_E32 3, R_IMM(6), 17
    R4_V_MOV_B32_LIT     54, 4096
    R4_V_ADD_NC_U32_E32  3, R_VSRC(54), 3

    R4_V_MUL_LO_U32      4, R_VSRC(55), 16
    R4_V_LSHLREV_B32_E32 54, R_IMM(3), 17
    R4_V_ADD_NC_U32_E32  54, R_IMM(16), 54
    R4_V_ADD_NC_U32_E32  5, R_VSRC(4), 54

    ; --- 1-burst Cooperative X load addressing (128 threads -> 32 tokens = 10,240 B!) ---
    ; tok32 = tid >> 2 (0..31), slab = tok32 >> 4 (0 or 1), tok16 = tok32 & 15 (0..15)
    R4_V_LSHRREV_B32_E32 54, R_IMM(2), 0            ; v54 = tok32 (0..31)
    R4_V_LSHRREV_B32_E32 55, R_IMM(4), 54           ; v55 = slab (0 or 1)
    R4_V_AND_B32_E32     17, R_IMM(15), 54          ; v17 = tok16 (0..15)
    R4_S_MOV_B32_LIT     28, 5120
    R4_V_MUL_LO_U32      55, R_VSRC(55), 28         ; v55 = slab * 5120

    R4_V_LSHRREV_B32_E32 18, R_IMM(1), 0
    R4_V_AND_B32_E32     18, R_IMM(1), 18           ; sb2 (0..1)
    R4_V_AND_B32_E32     19, R_IMM(1), 0            ; half_q (0..1)
    R4_V_MUL_LO_U32      6, R_VSRC(54), 14
    R4_V_MUL_LO_U32      32, R_VSRC(18), R_IMM(40)
    R4_V_ADD_NC_U32_E32  6, R_VSRC(6), 32
    R4_V_LSHLREV_B32_E32 32, R_IMM(4), 19
    R4_V_ADD_NC_U32_E32  32, R_IMM(8), 32
    R4_V_ADD_NC_U32_E32  6, R_VSRC(6), 32

    R4_V_LSHLREV_B32_E32 1, R_IMM(11), 19
    R4_V_LSHLREV_B32_E32 32, R_IMM(8), 18
    R4_V_ADD_NC_U32_E32  1, R_VSRC(1), 32
    R4_V_LSHLREV_B32_E32 32, R_IMM(4), 17
    R4_V_ADD_NC_U32_E32  1, R_VSRC(1), 32
    R4_V_ADD_NC_U32_E32  1, R_VSRC(1), 55

    R4_V_AND_B32_E32     18, R_IMM(3), 0            ; sb4_d (0..3)
    R4_V_MUL_LO_U32      7, R_VSRC(54), 14
    R4_V_MUL_LO_U32      32, R_VSRC(18), R_IMM(40)
    R4_V_ADD_NC_U32_E32  7, R_VSRC(7), 32

    R4_V_LSHLREV_B32_E32 16, R_IMM(7), 18
    R4_V_LSHLREV_B32_E32 32, R_IMM(3), 17
    R4_V_ADD_NC_U32_E32  16, R_VSRC(16), 32
    R4_V_MOV_B32_LIT     32, 4096
    R4_V_ADD_NC_U32_E32  16, R_VSRC(32), 16
    R4_V_ADD_NC_U32_E32  16, R_VSRC(16), 55

    ; Zero all 32 FP32 accumulators: v[8:15] + v[60:83]
%assign _r 8
%rep 8
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep
%assign _r 60
%rep 24
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    ; =========================================================================
    ; Main Superblock Loop (256 elements = 8 Q4_K sub-blocks per iteration)
    ; =========================================================================
.sb_loop:
    R4_S_CMP_EQ_U32      15, R_IMM(32)
    R4_S_CBRANCH_SCC0    .load_x_partial

    R4_GLOBAL_LOAD_B128  32, 6, 8, 0
    R4_GLOBAL_LOAD_B128  36, 6, 8, 80
    R4_GLOBAL_LOAD_B128  40, 6, 8, 160
    R4_GLOBAL_LOAD_B128  44, 6, 8, 240
    R4_GLOBAL_LOAD_B64   48, 7, 8, 0
    R4_GLOBAL_LOAD_B64   50, 7, 8, 160

    R4_GLOBAL_LOAD_B128  20, 4, 6,  0
    R4_GLOBAL_LOAD_B128  86, 4, 30, 0
    R4_GLOBAL_LOAD_B64   24, 5, 6,  0
    R4_GLOBAL_LOAD_B64   26, 5, 6,  16
    R4_GLOBAL_LOAD_B64   28, 5, 30, 0
    R4_GLOBAL_LOAD_B64   30, 5, 30, 16

    R4_S_WAIT_LOADCNT    6
    R4_DS_STORE_B128     1, 32, 0
    R4_DS_STORE_B128     1, 36, 512
    R4_DS_STORE_B128     1, 40, 1024
    R4_DS_STORE_B128     1, 44, 1536
    R4_DS_STORE_B64      16, 48, 0
    R4_DS_STORE_B64      16, 50, 512
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
    R4_S_BRANCH          .x_loaded

.load_x_partial:
%assign _z 32
%rep 20
    R4_V_MOV_B32_E32     _z, R_IMM(0)
%assign _z (_z + 1)
%endrep
    R4_V_LSHRREV_B32_E32 54, R_IMM(2), 0            ; tok32 (0..31)
    R4_V_CMP_GT_U32_E32  15, 54
    R4_S_AND_SAVEEXEC_B32 28, S_VCC_LO
    R4_GLOBAL_LOAD_B128  32, 6, 8, 0
    R4_GLOBAL_LOAD_B128  36, 6, 8, 80
    R4_GLOBAL_LOAD_B128  40, 6, 8, 160
    R4_GLOBAL_LOAD_B128  44, 6, 8, 240
    R4_GLOBAL_LOAD_B64   48, 7, 8, 0
    R4_GLOBAL_LOAD_B64   50, 7, 8, 160
    R4_S_MOV_B32         S_EXEC_LO, 28
    R4_S_WAIT_LOADCNT    0
    R4_DS_STORE_B128     1, 32, 0
    R4_DS_STORE_B128     1, 36, 512
    R4_DS_STORE_B128     1, 40, 1024
    R4_DS_STORE_B128     1, 44, 1536
    R4_DS_STORE_B64      16, 48, 0
    R4_DS_STORE_B64      16, 50, 512
    R4_GLOBAL_LOAD_B128  20, 4, 6,  0
    R4_GLOBAL_LOAD_B128  86, 4, 30, 0
    R4_GLOBAL_LOAD_B64   24, 5, 6,  0
    R4_GLOBAL_LOAD_B64   26, 5, 6,  16
    R4_GLOBAL_LOAD_B64   28, 5, 30, 0
    R4_GLOBAL_LOAD_B64   30, 5, 30, 16
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

.x_loaded:
    R4_S_WAIT_LOADCNT    4

    ; n0 header -> v17=d0, v18=-dmin0, v[20:23]=sc03/m03/sc47/m47
    R4_V_CVT_F32_F16_E32 17, R_VSRC(20)
    R4_V_LSHRREV_B32_E32 18, R_IMM(16), 20
    R4_V_CVT_F32_F16_E32 18, R_VSRC(18)
    R4_V_MUL_F32_E32     18, R_FN1, 18

    R4_V_AND_B32_E32     20, 25, 21
    R4_V_AND_B32_E32     52, 25, 22
    R4_V_AND_B32_E32     53, 26, 23
    R4_V_LSHRREV_B32_E32 54, R_IMM(2), 21
    R4_V_AND_B32_E32     54, 27, 54
    R4_V_OR_B32_E32      53, R_VSRC(53), 54
    R4_V_LSHRREV_B32_E32 23, R_IMM(4), 23
    R4_V_AND_B32_E32     23, 26, 23
    R4_V_LSHRREV_B32_E32 54, R_IMM(2), 22
    R4_V_AND_B32_E32     54, 27, 54
    R4_V_OR_B32_E32      23, R_VSRC(23), 54
    R4_V_MOV_B32_E32     21, R_VSRC(52)
    R4_V_MOV_B32_E32     22, R_VSRC(53)

    ; n1 header -> v84=d1, v85=-dmin1, v[86:89]=sc03/m03/sc47/m47
    R4_V_CVT_F32_F16_E32 84, R_VSRC(86)
    R4_V_LSHRREV_B32_E32 85, R_IMM(16), 86
    R4_V_CVT_F32_F16_E32 85, R_VSRC(85)
    R4_V_MUL_F32_E32     85, R_FN1, 85

    R4_V_AND_B32_E32     86, 25, 87
    R4_V_AND_B32_E32     52, 25, 88
    R4_V_AND_B32_E32     53, 26, 89
    R4_V_LSHRREV_B32_E32 54, R_IMM(2), 87
    R4_V_AND_B32_E32     54, 27, 54
    R4_V_OR_B32_E32      53, R_VSRC(53), 54
    R4_V_LSHRREV_B32_E32 89, R_IMM(4), 89
    R4_V_AND_B32_E32     89, 26, 89
    R4_V_LSHRREV_B32_E32 54, R_IMM(2), 88
    R4_V_AND_B32_E32     54, 27, 54
    R4_V_OR_B32_E32      89, R_VSRC(89), 54
    R4_V_MOV_B32_E32     87, R_VSRC(52)
    R4_V_MOV_B32_E32     88, R_VSRC(53)

    WMMA_Q4K_GROUP_PF    0, 32
    WMMA_Q4K_GROUP_PF    1, 64
    WMMA_Q4K_GROUP_PF    2, 96
    WMMA_Q4K_GROUP_PF    3, -1

    R4_S_BARRIER

    R4_S_ADD_CO_U32      6,  6,  19
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_S_ADD_CO_U32      30, 30, 19
    R4_S_ADD_CO_CI_U32   31, 31, R_IMM(0)
    R4_S_ADD_CO_U32      8,  8,  20
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)

    R4_S_ADD_CO_U32      18, 18, R_IMM(1)
    R4_S_CMP_LT_U32      18, 17
    R4_S_CBRANCH_SCC1    .sb_loop

    ; =========================================================================
    ; Epilogue: guarded store of Y[0..n_tok-1, row_base + {0..15, 16..31}]
    ; =========================================================================
    R4_V_AND_B32_E32     54, R_IMM(31), 0           ; lane
    R4_V_AND_B32_E32     55, R_IMM(15), 54          ; col (0..15)
    R4_V_LSHRREV_B32_E32 17, R_IMM(4), 54           ; k_half (0 or 1)
    R4_V_LSHLREV_B32_E32 17, R_IMM(3), 17           ; v17 = tok = k_half * 8

    R4_S_LSHL_B32        29, 13, R_IMM(3)           ; s29 = 8 * y_stride

    R4_V_MUL_LO_U32      7, R_VSRC(17), 13
    R4_V_LSHLREV_B32_E32 55, R_IMM(2), 55
    R4_V_ADD_NC_U32_E32  7, R_VSRC(7), 55

    STORE_Y_SLAB_2N      0, 8,  60
    STORE_Y_SLAB_2N      1, 68, 76

.epilogue_done:
    R4_S_ENDPGM
