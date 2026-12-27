; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/muse_glimmer/kernels/k_gqa_dec_sk_s1_i8_kv8.asm
; Pure-NASM RDNA4 (gfx1201) INT8-WMMA Split-KV GQA Decode Attention, Stage 1
; for HINT8 H_128 KV8 (layout: see k_qk_norm_rope_kv_kv8.asm).
; (32 Q / 2 KV = 16 Q heads per KV head, HD=128, 1 Wave32)
;
; Opt-in --wmma-i8 / PLASM_WMMA_I8=1 path:
;   - 160 VGPRs (down from 192 -> higher wave occupancy on R9700)
;   - Reads 260 B/pos KV8 directly (vs 512 B/pos FP16):
;       * K_i8 prefetched into v[128:143] (8x b64) -> fires 8x I8_I8 WMMA directly
;       * V_i8 prefetched into v[144:159] (8x b64) -> direct byte transpose into
;         2,048 B LDS V_T_i8[128, 16] (no f16 unpack, no amax DPP, no V quant)
;       * K_sc (v124) & V_sc (v126) -> 128 B LDS (16 f32 each, zero biases)
;       * 8x I8_U8 WMMA for O' += P @ V_deq (pure rotated domain)
;   - Exact 80B kernarg ABI, chunk partition, pure H_128 finalize Q8_1 epilogue, and
;     .store_partial accumulator layout for k_gqa_dec_sk_s2_kv8
;   - 64-bit safe slot addressing (supports up to 1M+ context per slot).
;
; Launch: block_x = 32, grid_x = n_splits * (1 << log2_rows) * 2 * 32,
;         lds_bytes = 4096
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "q8_1_inline.inc"

%ifdef MG_SAFE_LOADCNT
%define SAFE_CNT(n) 0
%else
%define SAFE_CNT(n) (n)
%endif

%macro R4_S_MUL_HI_U32 3
    dd (0x96800000 | (((%1) & 0x7F) << 16) | (((%3) & 0xFF) << 8) | ((%2) & 0xFF))
%endmacro

; VOP3P WMMA: signed i8 (A) x signed i8 (B) -> i32 (neg_lo:[1,1,0])
%macro R4_V_WMMA_I32_16X16X16_I8_I8 4
    dd (0xCC444000 | ((%1) & 0xFF))
    dd (0x78000000 | (((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; VOP3P WMMA: signed i8 (A) x unsigned u8 (B) -> i32 (neg_lo:[1,0,0])
%macro R4_V_WMMA_I32_16X16X16_I8_U8 4
    dd (0xCC444000 | ((%1) & 0xFF))
    dd (0x38000000 | (((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

%macro R4_V_CVT_U32_F32_E32 2
    dd (0x7E000E00 | (((%1) & 0xFF) << 17) | ((%2) & 0x1FF))
%endmacro

%macro R4_GLOBAL_STORE_B128 4
    dd (0xEE074000 | ((%3) & 0x7F))
    dd (((%2) & 0xFF) << 23)
    dd ((((%4) & 0xFFFFFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro R4_DS_STORE_B8 3
    dd (0xD8780000 | ((%3) & 0xFFFF))
    dd ((((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro R4_DS_LOAD_B64 3
    dd (0xD9D80000 | ((%3) & 0xFFFF))
    dd ((((%1) & 0xFF) << 24) | ((%2) & 0xFF))
%endmacro

%macro R4_DS_STORE_B128 3
    dd (0xDB7C0000 | ((%3) & 0xFFFF))
    dd ((((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro R4_DS_LOAD_B128 3
    dd (0xDBFC0000 | ((%3) & 0xFFFF))
    dd ((((%1) & 0xFF) << 24) | ((%2) & 0xFF))
%endmacro

%macro R4_V_DUAL_MUL_F32 6
    dd (0xC8C60000 | (((%3) & 0xFF) << 9) | ((%2) & 0x1FF))
    dd ((((%1) & 0xFF) << 24) | ((((%4) >> 1) & 0x7F) << 17) | (((%6) & 0xFF) << 9) | ((%5) & 0x1FF))
%endmacro

%macro R4_V_DUAL_FMAC_F32 6
    dd (0xC8000000 | (((%3) & 0xFF) << 9) | ((%2) & 0x1FF))
    dd ((((%1) & 0xFF) << 24) | ((((%4) >> 1) & 0x7F) << 17) | (((%6) & 0xFF) << 9) | ((%5) & 0x1FF))
%endmacro

%macro R4_V_DUAL_ADD_F32 6
    dd (0xC9080000 | (((%3) & 0xFF) << 9) | ((%2) & 0x1FF))
    dd ((((%1) & 0xFF) << 24) | ((((%4) >> 1) & 0x7F) << 17) | (((%6) & 0xFF) << 9) | ((%5) & 0x1FF))
%endmacro

%macro R4_V_DUAL_FMAAK_F32 7
    dd (0xC8420000 | (((%3) & 0xFF) << 9) | ((%2) & 0x1FF))
    dd ((((%1) & 0xFF) << 24) | ((((%4) >> 1) & 0x7F) << 17) | (((%6) & 0xFF) << 9) | ((%5) & 0x1FF))
    dd (%7)
%endmacro

%macro R4_V_DUAL_MAX_NUM_F32 6
    dd (0xCA940000 | (((%3) & 0xFF) << 9) | ((%2) & 0x1FF))
    dd ((((%1) & 0xFF) << 24) | ((((%4) >> 1) & 0x7F) << 17) | (((%6) & 0xFF) << 9) | ((%5) & 0x1FF))
%endmacro

%macro R4_V_DUAL_SUB_F32 6
    dd (0xC94A0000 | (((%3) & 0xFF) << 9) | ((%2) & 0x1FF))
    dd ((((%1) & 0xFF) << 24) | ((((%4) >> 1) & 0x7F) << 17) | (((%6) & 0xFF) << 9) | ((%5) & 0x1FF))
%endmacro

%macro R4_V_MOV_B32_DPP 3               ; vdst, vsrc, dpp_ctrl16
    dd (0x7E0002FA | (((%1) & 0xFF) << 17))
    dd (0xFF000000 | (((%3) & 0x1FF) << 8) | ((%2) & 0xFF))
%endmacro

%macro R4_V_CVT_PK_U8_F32 4
    dd (0xD6260000 | ((%1) & 0xFF))
    dd ((((%4) & 0x1FF) << 18) | ((R_IMM(%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; Private 4 KiB LDS layout (1 Wave32, 2,176 B used):
%define LDS_VT_I8       0               ; 128 * 16 = 2,048 B
%define LDS_K_SCALE     2048            ; 64 B (16 f32)
%define LDS_V_SCALE     2112            ; 64 B (16 f32)

; Wave32 H_128 macro (see k_gqa_wmma_pf_kv8.asm).
%macro WAVE32_FWHT128_STRIDE32 4            ; x0, x1, x2, x3
    R4_V_XOR_B32_E32     106, R_VSRC(96), %1
    R4_V_ADD_F32_DPP     %1, %1, 106, 0x00B1
    R4_V_XOR_B32_E32     106, R_VSRC(96), %2
    R4_V_ADD_F32_DPP     %2, %2, 106, 0x00B1
    R4_V_XOR_B32_E32     106, R_VSRC(96), %3
    R4_V_ADD_F32_DPP     %3, %3, 106, 0x00B1
    R4_V_XOR_B32_E32     106, R_VSRC(96), %4
    R4_V_ADD_F32_DPP     %4, %4, 106, 0x00B1

    R4_V_XOR_B32_E32     106, R_VSRC(97), %1
    R4_V_ADD_F32_DPP     %1, %1, 106, 0x004E
    R4_V_XOR_B32_E32     106, R_VSRC(97), %2
    R4_V_ADD_F32_DPP     %2, %2, 106, 0x004E
    R4_V_XOR_B32_E32     106, R_VSRC(97), %3
    R4_V_ADD_F32_DPP     %3, %3, 106, 0x004E
    R4_V_XOR_B32_E32     106, R_VSRC(97), %4
    R4_V_ADD_F32_DPP     %4, %4, 106, 0x004E

    R4_V_XOR_B32_E32     106, R_VSRC(98), %1
    R4_V_ADD_F32_DPP     %1, %1, 106, 0x0164
    R4_V_XOR_B32_E32     106, R_VSRC(98), %2
    R4_V_ADD_F32_DPP     %2, %2, 106, 0x0164
    R4_V_XOR_B32_E32     106, R_VSRC(98), %3
    R4_V_ADD_F32_DPP     %3, %3, 106, 0x0164
    R4_V_XOR_B32_E32     106, R_VSRC(98), %4
    R4_V_ADD_F32_DPP     %4, %4, 106, 0x0164

    R4_V_XOR_B32_E32     106, R_VSRC(99), %1
    R4_V_ADD_F32_DPP     %1, %1, 106, 0x0168
    R4_V_XOR_B32_E32     106, R_VSRC(99), %2
    R4_V_ADD_F32_DPP     %2, %2, 106, 0x0168
    R4_V_XOR_B32_E32     106, R_VSRC(99), %3
    R4_V_ADD_F32_DPP     %3, %3, 106, 0x0168
    R4_V_XOR_B32_E32     106, R_VSRC(99), %4
    R4_V_ADD_F32_DPP     %4, %4, 106, 0x0168

    R4_DS_BPERMUTE_B32   106, 4, %1
    R4_DS_BPERMUTE_B32   107, 4, %2
    R4_DS_BPERMUTE_B32   108, 4, %3
    R4_DS_BPERMUTE_B32   109, 4, %4
    R4_S_WAIT_DSCNT      0
    R4_V_XOR_B32_E32     110, R_VSRC(100), %1
    R4_V_ADD_F32_E32     %1, R_VSRC(106), 110
    R4_V_XOR_B32_E32     110, R_VSRC(100), %2
    R4_V_ADD_F32_E32     %2, R_VSRC(107), 110
    R4_V_XOR_B32_E32     110, R_VSRC(100), %3
    R4_V_ADD_F32_E32     %3, R_VSRC(108), 110
    R4_V_XOR_B32_E32     110, R_VSRC(100), %4
    R4_V_ADD_F32_E32     %4, R_VSRC(109), 110

    R4_V_ADD_F32_E32     106, R_VSRC(%1), %2
    R4_V_SUB_F32_E32     107, R_VSRC(%1), %2
    R4_V_ADD_F32_E32     108, R_VSRC(%3), %4
    R4_V_SUB_F32_E32     109, R_VSRC(%3), %4

    R4_V_ADD_F32_E32     %1, R_VSRC(106), 108
    R4_V_ADD_F32_E32     %2, R_VSRC(107), 109
    R4_V_SUB_F32_E32     %3, R_VSRC(106), 108
    R4_V_SUB_F32_E32     %4, R_VSRC(107), 109
%endmacro

%macro QUANT4_I8_PACK 8
    R4_V_MUL_F32_E32     %7, R_VSRC(%2), %6
    R4_V_RNDNE_F32_E32   %7, R_VSRC(%7)
    R4_V_MIN_NUM_F32_E32 %7, 36, %7
    R4_V_MAX_NUM_F32_E32 %7, 37, %7
    R4_V_CVT_I32_F32_E32 %1, R_VSRC(%7)
    R4_V_AND_B32_E32     %1, 25, %1

    R4_V_MUL_F32_E32     %7, R_VSRC(%3), %6
    R4_V_RNDNE_F32_E32   %7, R_VSRC(%7)
    R4_V_MIN_NUM_F32_E32 %7, 36, %7
    R4_V_MAX_NUM_F32_E32 %7, 37, %7
    R4_V_CVT_I32_F32_E32 %8, R_VSRC(%7)
    R4_V_AND_B32_E32     %8, 25, %8
    R4_V_LSHLREV_B32_E32 %8, R_IMM(8), %8
    R4_V_OR_B32_E32      %1, R_VSRC(%1), %8

    R4_V_MUL_F32_E32     %7, R_VSRC(%4), %6
    R4_V_RNDNE_F32_E32   %7, R_VSRC(%7)
    R4_V_MIN_NUM_F32_E32 %7, 36, %7
    R4_V_MAX_NUM_F32_E32 %7, 37, %7
    R4_V_CVT_I32_F32_E32 %8, R_VSRC(%7)
    R4_V_AND_B32_E32     %8, 25, %8
    R4_V_LSHLREV_B32_E32 %8, R_IMM(16), %8
    R4_V_OR_B32_E32      %1, R_VSRC(%1), %8

    R4_V_MUL_F32_E32     %7, R_VSRC(%5), %6
    R4_V_RNDNE_F32_E32   %7, R_VSRC(%7)
    R4_V_MIN_NUM_F32_E32 %7, 36, %7
    R4_V_MAX_NUM_F32_E32 %7, 37, %7
    R4_V_CVT_I32_F32_E32 %8, R_VSRC(%7)
    R4_V_LSHLREV_B32_E32 %8, R_IMM(24), %8
    R4_V_OR_B32_E32      %1, R_VSRC(%1), %8
%endmacro

%macro ONLINE_SOFTMAX_RAW_RESCALE 1
    R4_V_DUAL_MAX_NUM_F32 110, R_VSRC(72), 73, 111, R_VSRC(74), 75
    R4_V_DUAL_MAX_NUM_F32 112, R_VSRC(76), 77, 113, R_VSRC(78), 79
    R4_V_DUAL_MAX_NUM_F32 110, R_VSRC(110), 111, 113, R_VSRC(112), 113
    R4_V_MAX_NUM_F32_E32 110, R_VSRC(110), 113
    R4_DS_BPERMUTE_B32   111, 4, 110
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 110, R_VSRC(110), 111

    R4_V_CMP_LT_F32_E32  R_VSRC(5), 110             ; vcc = (m_old < m_tile)
    R4_S_MOV_B32         31, S_VCC_LO
    R4_V_MAX_NUM_F32_E32 114, R_VSRC(5), 110        ; m_new (even)
    R4_V_SUB_F32_E32     116, R_VSRC(5), 114
    R4_V_EXP_F32_E32     116, R_VSRC(116)
    R4_V_MOV_B32_E32     5, R_VSRC(114)
    R4_V_MOV_B32_E32     115, R_VSRC(114)           ; m_new (odd)

%assign _r 0
%rep 4
    R4_V_DUAL_SUB_F32    (72 + 2*_r), R_VSRC(72 + 2*_r), 114, (73 + 2*_r), R_VSRC(73 + 2*_r), 115
%assign _r (_r + 1)
%endrep
%assign _r 0
%rep 8
    R4_V_EXP_F32_E32     (72 + _r), R_VSRC(72 + _r)
%assign _r (_r + 1)
%endrep

    R4_V_DUAL_ADD_F32    110, R_VSRC(72), 73, 111, R_VSRC(74), 75
    R4_V_DUAL_ADD_F32    112, R_VSRC(76), 77, 113, R_VSRC(78), 79
    R4_V_DUAL_ADD_F32    110, R_VSRC(110), 111, 113, R_VSRC(112), 113
    R4_V_ADD_F32_E32     110, R_VSRC(110), 113
    R4_DS_BPERMUTE_B32   111, 4, 110
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     110, R_VSRC(110), 111
    R4_V_FMAC_F32_E32    110, R_VSRC(6), 116
    R4_V_MOV_B32_E32     6, R_VSRC(110)

    R4_S_CMP_EQ_U32      30, R_IMM(0)
    R4_S_CBRANCH_SCC0    %1
    R4_S_CMP_EQ_U32      31, R_IMM(0)
    R4_S_CBRANCH_SCC1    %1
    R4_V_MOV_B32_E32     117, R_VSRC(116)
%assign _sr 8
%rep 32
    R4_V_DUAL_MUL_F32    _sr, R_VSRC(116), _sr, (_sr + 1), R_VSRC(117), (_sr + 1)
%assign _sr (_sr + 2)
%endrep
%1:
    R4_S_MOV_B32         30, R_IMM(0)
%endmacro

; Single-group 128-dim P preparation using v[124:131] (free before next-tile prefetch)
; Outputs P_u8 in v[102:103], p_scale in v106/v107.
%macro PREP_P_HEAD128_DEC 0
    R4_DS_LOAD_B128      124, 100, (LDS_V_SCALE + 0)
    R4_DS_LOAD_B128      128, 100, (LDS_V_SCALE + 16)
    R4_S_WAIT_DSCNT      0

%assign _r 0
%rep 4
    R4_V_DUAL_MUL_F32    (124 + 2*_r), R_VSRC(72 + 2*_r), (124 + 2*_r), (125 + 2*_r), R_VSRC(73 + 2*_r), (125 + 2*_r)
%assign _r (_r + 1)
%endrep

    R4_V_DUAL_MAX_NUM_F32 72,  R_VSRC(124), 125, 73,  R_VSRC(126), 127
    R4_V_DUAL_MAX_NUM_F32 74,  R_VSRC(128), 129, 75,  R_VSRC(130), 131
    R4_V_DUAL_MAX_NUM_F32 72,  R_VSRC(72),  73,  75,  R_VSRC(74),  75
    R4_V_MAX_NUM_F32_E32 106, R_VSRC(72),  75

    R4_DS_BPERMUTE_B32   107, 4, 106
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 106, R_VSRC(106), 107

    R4_V_RCP_F32_E32     72, R_VSRC(106)
    R4_V_MUL_F32_E32     72, 33, 72
    R4_V_CMP_LT_F32_E32  R_IMM(0), 106
    R4_V_CNDMASK_B32_E32 72, R_IMM(0), 72
    R4_V_MOV_B32_E32     73, R_VSRC(72)
    R4_V_MUL_F32_LIT     106, 0x3B808081, 106
    R4_V_MOV_B32_E32     107, R_VSRC(106)

    R4_V_DUAL_FMAAK_F32  124, R_VSRC(72), 124, 125, R_VSRC(73), 125, 0x3F000000
    R4_V_DUAL_FMAAK_F32  126, R_VSRC(72), 126, 127, R_VSRC(73), 127, 0x3F000000
    R4_V_DUAL_FMAAK_F32  128, R_VSRC(72), 128, 129, R_VSRC(73), 129, 0x3F000000
    R4_V_DUAL_FMAAK_F32  130, R_VSRC(72), 130, 131, R_VSRC(73), 131, 0x3F000000
    R4_V_CVT_PK_U8_F32   102, R_VSRC(124), 0, R_IMM(0)
    R4_V_CVT_PK_U8_F32   102, R_VSRC(125), 1, R_VSRC(102)
    R4_V_CVT_PK_U8_F32   102, R_VSRC(126), 2, R_VSRC(102)
    R4_V_CVT_PK_U8_F32   102, R_VSRC(127), 3, R_VSRC(102)
    R4_V_CVT_PK_U8_F32   103, R_VSRC(128), 0, R_IMM(0)
    R4_V_CVT_PK_U8_F32   103, R_VSRC(129), 1, R_VSRC(103)
    R4_V_CVT_PK_U8_F32   103, R_VSRC(130), 2, R_VSRC(103)
    R4_V_CVT_PK_U8_F32   103, R_VSRC(131), 3, R_VSRC(103)
%endmacro

; Ping-pong 4x V_T_i8 @ P_u8 (uses v[72:79] & v[110:121]; preserves v[124:159])
%macro WMMA_PV_I8_QUAD_16 4             ; db0, v_pu8, v_ps_e, v_ps_o
    R4_DS_LOAD_B64       110, 3, (((%1) + 0) * 256)
    R4_DS_LOAD_B64       112, 3, (((%1) + 1) * 256)
    R4_S_WAIT_DSCNT      1
    R4_V_WMMA_I32_16X16X16_I8_U8 72,  R_VSRC(110), R_VSRC(%2), R_IMM(0)
    R4_S_WAIT_DSCNT      0
    R4_V_WMMA_I32_16X16X16_I8_U8 114, R_VSRC(112), R_VSRC(%2), R_IMM(0)
    R4_DS_LOAD_B64       110, 3, (((%1) + 2) * 256)
    R4_DS_LOAD_B64       112, 3, (((%1) + 3) * 256)

%assign _k 0
%rep 8
    R4_V_CVT_F32_I32_E32 (72 + _k), R_VSRC(72 + _k)
%assign _k (_k + 1)
%endrep
%assign _k 0
%rep 4
    R4_V_DUAL_FMAC_F32   (8 + ((%1) + 0)*8 + 2*_k), R_VSRC(%3), (72 + 2*_k), (8 + ((%1) + 0)*8 + 2*_k + 1), R_VSRC(%4), (73 + 2*_k)
%assign _k (_k + 1)
%endrep

    R4_S_WAIT_DSCNT      1
    R4_V_WMMA_I32_16X16X16_I8_U8 72,  R_VSRC(110), R_VSRC(%2), R_IMM(0)

%assign _k 0
%rep 8
    R4_V_CVT_F32_I32_E32 (114 + _k), R_VSRC(114 + _k)
%assign _k (_k + 1)
%endrep
%assign _k 0
%rep 4
    R4_V_DUAL_FMAC_F32   (8 + ((%1) + 1)*8 + 2*_k), R_VSRC(%3), (114 + 2*_k), (8 + ((%1) + 1)*8 + 2*_k + 1), R_VSRC(%4), (115 + 2*_k)
%assign _k (_k + 1)
%endrep

    R4_S_WAIT_DSCNT      0
    R4_V_WMMA_I32_16X16X16_I8_U8 114, R_VSRC(112), R_VSRC(%2), R_IMM(0)

%assign _k 0
%rep 8
    R4_V_CVT_F32_I32_E32 (72 + _k), R_VSRC(72 + _k)
%assign _k (_k + 1)
%endrep
%assign _k 0
%rep 4
    R4_V_DUAL_FMAC_F32   (8 + ((%1) + 2)*8 + 2*_k), R_VSRC(%3), (72 + 2*_k), (8 + ((%1) + 2)*8 + 2*_k + 1), R_VSRC(%4), (73 + 2*_k)
%assign _k (_k + 1)
%endrep

%assign _k 0
%rep 8
    R4_V_CVT_F32_I32_E32 (114 + _k), R_VSRC(114 + _k)
%assign _k (_k + 1)
%endrep
%assign _k 0
%rep 4
    R4_V_DUAL_FMAC_F32   (8 + ((%1) + 3)*8 + 2*_k), R_VSRC(%3), (114 + 2*_k), (8 + ((%1) + 3)*8 + 2*_k + 1), R_VSRC(%4), (115 + 2*_k)
%assign _k (_k + 1)
%endrep
%endmacro

; 9 K loads (8 K_i8 + 1 K_sc) followed by 9 V loads (8 V_i8 + 1 V_sc)
; Uses v118 = q_vaddr (t_slot*256 + half*8), v119 = sc_vaddr (t_slot*4).
%macro ISSUE_KV8_LOADS 0
%assign _db 0
%rep 8
    R4_GLOBAL_LOAD_B64   (128 + _db * 2), 118, 8, (_db * 16)
%assign _db (_db + 1)
%endrep
    R4_GLOBAL_LOAD_U16   124, 119, 12, 0            ; K_sc (2 B f16)
%assign _db 0
%rep 8
    R4_GLOBAL_LOAD_B64   (144 + _db * 2), 118, 10, (_db * 16)
%assign _db (_db + 1)
%endrep
    R4_GLOBAL_LOAD_U16   126, 119, 42, 0            ; V_sc (2 B f16)
%endmacro

%macro TILE_ADDR_ISSUE 0
    R4_V_ADD_NC_U32_E32  118, 24, 1                 ; t = t_blk + m
    R4_V_CMP_LE_U32_E32  26, 118
    R4_S_MOV_B32         31, S_VCC_LO
    R4_V_CMP_GE_U32_E32  20, 118
    R4_S_AND_B32         28, S_VCC_LO, 31           ; valid_kv_mask
    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    %%nowrap
    R4_V_AND_B32_E32     118, 27, 118
%%nowrap:
    R4_V_LSHLREV_B32_E32 119, R_IMM(2), 118         ; v119 = t_slot * 4 (sc_vaddr)
    R4_V_LSHLREV_B32_E32 118, R_IMM(8), 118
    R4_V_ADD_NC_U32_E32  118, R_VSRC(118), 7        ; v118 = t_slot * 256 + half * 8 (q_vaddr)

    R4_S_MOV_B32         22, R_IMM(1)               ; need_mask = 1
    R4_S_CMP_GE_U32      24, 26
    R4_S_CBRANCH_SCC0    %%partial
    R4_S_ADD_CO_U32      19, 24, R_IMM(15)
    R4_S_CMP_GE_U32      20, 19
    R4_S_CBRANCH_SCC0    %%partial
    R4_S_MOV_B32         22, R_IMM(0)               ; full interior tile
    ISSUE_KV8_LOADS
    R4_S_BRANCH          %%issued
%%partial:
%assign _r 124
%rep 36
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep
    R4_S_AND_SAVEEXEC_B32 31, 28
    ISSUE_KV8_LOADS
    R4_S_MOV_B32         S_EXEC_LO, 31
%%issued:
%endmacro

RDNA4_KERNEL_DESC 256, 80, 4096, 160, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9
    R4_S_LOAD_B256       4,  0, 0
    R4_S_LOAD_B128       12, 0, 32
    R4_S_LOAD_B128       56, 0, 48
    R4_S_LOAD_B32        60, 0, 64
    R4_S_LOAD_B32        41, 0, 68
    R4_S_LOAD_B64        44, 0, 72
    R4_S_WAIT_KMCNT      0

    R4_S_AND_B32         18, 2, R_IMM(1)
    R4_S_LSHR_B32        2, 2, R_IMM(1)
    R4_S_MOV_B32         19, R_IMM(1)
    R4_S_LSHL_B32        19, 19, 60
    R4_S_SUB_CO_U32      19, 19, R_IMM(1)
    R4_S_AND_B32         16, 2, 19
    R4_S_LSHR_B32        61, 2, 60
    R4_S_CMP_LT_U32      16, 56
    R4_S_CBRANCH_SCC1    .row_ok
    R4_S_ENDPGM
.row_ok:

    R4_S_MUL_I32         19, 61, 56
    R4_S_ADD_CO_U32      19, 19, 16
    R4_S_LSHL_B32        32, 19, R_IMM(8)
    R4_S_LSHL_B32        33, 18, R_IMM(7)
    R4_S_ADD_CO_U32      32, 32, 33
    R4_S_ADD_CO_U32      58, 58, 32
    R4_S_ADD_CO_CI_U32   59, 59, R_IMM(0)
    R4_S_LSHL_B32        32, 19, R_IMM(14)
    R4_S_LSHL_B32        33, 18, R_IMM(13)
    R4_S_ADD_CO_U32      32, 32, 33
    R4_S_ADD_CO_U32      4, 4, 32
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)

    R4_S_LSHL_B32        19, 16, R_IMM(3)
    R4_S_ADD_CO_U32      12, 12, 19
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)
    R4_S_LOAD_B64        20, 12, 0
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32         26, R_IMM(0)
    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    .ts_done
    R4_S_MOV_B32_LIT     19, 2048
    R4_S_CMP_GE_U32      20, 19
    R4_S_CBRANCH_SCC0    .ts_done
    R4_S_MOV_B32_LIT     19, 2047
    R4_S_SUB_CO_U32      26, 20, 19
.ts_done:

    R4_S_LSHR_B32        19, 26, 57
    R4_S_ADD_CO_U32      19, 19, 61
    R4_S_LSHL_B32        22, 19, 57
    R4_S_CMP_GE_U32      20, 22
    R4_S_CBRANCH_SCC1    .not_empty

    R4_V_LSHLREV_B32_E32 113, R_IMM(3), 0
    R4_V_MOV_B32_LIT     5, 0xF1000000
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_V_CMP_GT_U32_E32  R_IMM(16), 0
    R4_S_AND_SAVEEXEC_B32 32, S_VCC_LO
    R4_GLOBAL_STORE_B32  113, 5, 58, 0
    R4_GLOBAL_STORE_B32  113, 6, 58, 4
    R4_S_MOV_B32         S_EXEC_LO, 32
    R4_S_ENDPGM

.not_empty:
    R4_S_MOV_B32         19, R_IMM(1)
    R4_S_LSHL_B32        19, 19, 57
    R4_S_ADD_CO_U32      23, 22, 19
    R4_S_SUB_CO_U32      23, 23, R_IMM(1)
    R4_S_CMP_LT_U32      20, 23
    R4_S_CBRANCH_SCC0    .tend_ok
    R4_S_MOV_B32         23, 20
.tend_ok:
    R4_S_MOV_B32         24, 22
    R4_S_CMP_LT_U32      24, 26
    R4_S_CBRANCH_SCC0    .tblk_ok
    R4_S_MOV_B32         24, 26
.tblk_ok:
    R4_S_LSHR_B32        24, 24, R_IMM(4)
    R4_S_LSHL_B32        24, 24, R_IMM(4)

    R4_S_MOV_B32_LIT     19, 34816
    R4_S_MUL_I32         19, 16, 19
    R4_S_LSHL_B32        32, 18, R_IMM(13)
    R4_S_ADD_CO_U32      19, 19, 32
    R4_S_ADD_CO_U32      6, 6, 19
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)

    ; 64-bit slot offset + sc_base (n_pos = slot_bytes / 260)
    R4_S_MUL_I32         19, 21, 15
    R4_S_MUL_HI_U32      32, 21, 15
    R4_S_ADD_CO_U32      8, 8, 19
    R4_S_ADD_CO_CI_U32   9, 9, 32
    R4_S_ADD_CO_U32      10, 10, 19
    R4_S_ADD_CO_CI_U32   11, 11, 32

    R4_COLL_S_MUL_HI_U32_LIT 19, 15, 0x00FC0FC1
    R4_S_LSHL_B32        19, 19, R_IMM(8)

    R4_S_LSHL_B32        32, 18, R_IMM(1)
    R4_S_ADD_CO_U32      19, 19, 32
    R4_S_ADD_CO_U32      12, 8, 19                  ; s[12:13] = K_sc_base
    R4_S_ADD_CO_CI_U32   13, 9, R_IMM(0)
    R4_S_ADD_CO_U32      42, 10, 19                 ; s[42:43] = V_sc_base
    R4_S_ADD_CO_CI_U32   43, 11, R_IMM(0)

    R4_S_LSHL_B32        32, 18, R_IMM(7)
    R4_S_ADD_CO_U32      8, 8, 32                   ; s[8:9] = K_q_base
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 32                 ; s[10:11] = V_q_base
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

    R4_V_AND_B32_E32     1, R_IMM(15), 0            ; v1 = m = col (0..15)
    R4_V_LSHRREV_B32_E32 101, R_IMM(4), 0           ; v101 = half (0 or 1)
    R4_V_XOR_B32_E32     4, R_IMM(16), 0
    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 4             ; v4 = (lane ^ 16) * 4

    R4_S_MOV_B32_LIT     25, 0xFF
    R4_S_MOV_B32_LIT     33, 0x437F0000
    R4_S_MOV_B32_LIT     34, 0x7FFFFFFF
    R4_S_MOV_B32_LIT     35, 0xFFFF
    R4_S_MOV_B32_LIT     36, 0x42FE0000
    R4_S_MOV_B32_LIT     37, 0xC2FE0000

    ; Quantize Q'[16, 128] ONCE per 128-dim head (symmetric, zero q_sum)
    R4_V_LSHLREV_B32_E32 72, R_IMM(9), 1
    R4_V_LSHLREV_B32_E32 75, R_IMM(5), 101
    R4_V_ADD_NC_U32_E32  72, R_VSRC(72), 75

    R4_V_MOV_B32_E32     104, R_IMM(0)
%assign _ldb 0
%rep 8
    R4_GLOBAL_LOAD_B128  108, 72, 6, (_ldb * 64 + 0)
    R4_GLOBAL_LOAD_B128  112, 72, 6, (_ldb * 64 + 16)
    R4_S_WAIT_LOADCNT    0
%assign _j 0
%rep 8
    R4_V_AND_B32_E32     106, 34, (108 + _j)
    R4_V_MAX_NUM_F32_E32 104, R_VSRC(104), 106
%assign _j (_j + 1)
%endrep
%assign _ldb (_ldb + 1)
%endrep
    R4_DS_BPERMUTE_B32   106, 4, 104
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 104, R_VSRC(104), 106
    R4_V_MUL_F32_LIT     96, 0x3A839B24, 104        ; v96 = (amax / 127) * (log2(e) / sqrt(128))

    R4_V_RCP_F32_E32     106, R_VSRC(104)
    R4_V_MUL_F32_E32     106, 36, 106
    R4_V_CMP_LT_F32_E32  R_IMM(0), 104
    R4_V_CNDMASK_B32_E32 106, R_IMM(0), 106

%assign _ldb 0
%rep 8
    R4_GLOBAL_LOAD_B128  108, 72, 6, (_ldb * 64 + 0)
    R4_GLOBAL_LOAD_B128  112, 72, 6, (_ldb * 64 + 16)
    R4_S_WAIT_LOADCNT    0
    QUANT4_I8_PACK       (80 + _ldb * 2 + 0), 108, 109, 110, 111, 106, 104, 105
    QUANT4_I8_PACK       (80 + _ldb * 2 + 1), 112, 113, 114, 115, 106, 104, 105
%assign _ldb (_ldb + 1)
%endrep

    ; Precompute LDS offsets:
    ;   v7   = half * 8
    ;   v2   = half * 128 + d_in_4 * 16 + t_grp * 4  (V_T_i8 4x4 DPP ds_store_b32 base)
    ;   v3   = m * 16 + half * 8                     (V_T_i8 ds_load_b64 base, +256 per db)
    ;   v100 = half * 32                             (scale broadcast read base)
    R4_V_LSHLREV_B32_E32 7, R_IMM(3), 101
    R4_V_AND_B32_E32     110, R_IMM(1), 1           ; q & 1
    R4_V_LSHRREV_B32_E32 111, R_IMM(1), 1
    R4_V_AND_B32_E32     111, R_IMM(1), 111         ; (q >> 1) & 1
    R4_V_LSHLREV_B32_E32 110, R_IMM(1), 110
    R4_V_OR_B32_E32      110, R_VSRC(110), 111      ; d_in_4 = bitrev2(q)
    R4_V_LSHLREV_B32_E32 110, R_IMM(4), 110         ; d_in_4 * 16
    R4_V_AND_B32_E32     111, R_IMM(12), 1          ; t_grp * 4
    R4_V_LSHLREV_B32_E32 2, R_IMM(7), 101           ; half * 128
    R4_V_ADD_NC_U32_E32  2, R_VSRC(2), 110
    R4_V_ADD_NC_U32_E32  2, R_VSRC(2), 111          ; v2
    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 1
    R4_V_ADD_NC_U32_E32  3, R_VSRC(3), 7
    R4_V_LSHLREV_B32_E32 100, R_IMM(5), 101

%assign _r 8
%rep 64
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep
    R4_V_MOV_B32_LIT     5, 0xF1000000
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_S_MOV_B32_LIT     27, 4095
    R4_S_MOV_B32_LIT     29, 0xF1000000
    R4_S_MOV_B32         30, R_IMM(1)

    TILE_ADDR_ISSUE
.tile_loop:
    ; Wait for 9 K loads (K_i8 + K_sc); keep all 9 V loads in flight
    R4_S_WAIT_LOADCNT    SAFE_CNT(9)

    ; 1. Store K_sc (half == 0) to LDS_K_SCALE
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 101
    R4_S_AND_SAVEEXEC_B32 31, S_VCC_LO
    R4_V_LSHLREV_B32_E32 110, R_IMM(2), 1
    R4_V_CVT_F32_F16_E32 111, R_VSRC(124)
    R4_DS_STORE_B32      110, 111, LDS_K_SCALE
    R4_S_MOV_B32         S_EXEC_LO, 31

    ; 2. Fire 8x symmetric I8_I8 WMMA into single accumulator v[72:79] (no bias, no XOR)
    R4_V_WMMA_I32_16X16X16_I8_I8 72, R_VSRC(128), R_VSRC(80), R_IMM(0)
    R4_V_WMMA_I32_16X16X16_I8_I8 72, R_VSRC(130), R_VSRC(82), R_VSRC(72)
    R4_V_WMMA_I32_16X16X16_I8_I8 72, R_VSRC(132), R_VSRC(84), R_VSRC(72)
    R4_V_WMMA_I32_16X16X16_I8_I8 72, R_VSRC(134), R_VSRC(86), R_VSRC(72)
    R4_V_WMMA_I32_16X16X16_I8_I8 72, R_VSRC(136), R_VSRC(88), R_VSRC(72)
    R4_V_WMMA_I32_16X16X16_I8_I8 72, R_VSRC(138), R_VSRC(90), R_VSRC(72)
    R4_S_WAIT_DSCNT      0
    R4_DS_LOAD_B128      112, 100, (LDS_K_SCALE + 0)
    R4_DS_LOAD_B128      116, 100, (LDS_K_SCALE + 16)
    R4_V_WMMA_I32_16X16X16_I8_I8 72, R_VSRC(140), R_VSRC(92), R_VSRC(72)
    R4_V_WMMA_I32_16X16X16_I8_I8 72, R_VSRC(142), R_VSRC(94), R_VSRC(72)

    R4_V_MOV_B32_E32     110, R_VSRC(96)
    R4_V_MOV_B32_E32     111, R_VSRC(96)
%assign _r 0
%rep 8
    R4_V_CVT_F32_I32_E32 (72 + _r), R_VSRC(72 + _r)
%assign _r (_r + 1)
%endrep
%assign _r 0
%rep 4
    R4_V_DUAL_MUL_F32    (72 + 2*_r), R_VSRC(110), (72 + 2*_r), (73 + 2*_r), R_VSRC(111), (73 + 2*_r)
%assign _r (_r + 1)
%endrep
    R4_S_WAIT_DSCNT      0
%assign _r 0
%rep 4
    R4_V_DUAL_MUL_F32    (72 + 2*_r), R_VSRC(112 + 2*_r), (72 + 2*_r), (73 + 2*_r), R_VSRC(113 + 2*_r), (73 + 2*_r)
%assign _r (_r + 1)
%endrep

    R4_S_CMP_EQ_U32      22, R_IMM(0)
    R4_S_CBRANCH_SCC1    .softmax
    R4_V_ADD_NC_U32_E32  118, 24, 7
    R4_V_MOV_B32_E32     117, 29
%assign _r 0
%rep 8
    R4_V_CMP_LE_U32_E32  26, 118
    R4_S_MOV_B32         31, S_VCC_LO
    R4_V_CMP_GE_U32_E32  20, 118
    R4_S_AND_B32         S_VCC_LO, S_VCC_LO, 31
    R4_V_CNDMASK_B32_E32 (72 + _r), R_VSRC(117), (72 + _r)
%if _r < 7
    R4_V_ADD_NC_U32_E32  118, R_IMM(1), 118
%endif
%assign _r (_r + 1)
%endrep

.softmax:
    ONLINE_SOFTMAX_RAW_RESCALE .skip_resc

    ; 3. Wait for V_i8 (v[144:159]) + V_sc (v126)
    R4_S_WAIT_LOADCNT    0

    ; Store V_sc (half == 0) to LDS_V_SCALE
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 101
    R4_S_AND_SAVEEXEC_B32 31, S_VCC_LO
    R4_V_LSHLREV_B32_E32 110, R_IMM(2), 1
    R4_V_CVT_F32_F16_E32 111, R_VSRC(126)
    R4_DS_STORE_B32      110, 111, LDS_V_SCALE
    R4_S_MOV_B32         S_EXEC_LO, 31

    ; Direct 4x4 byte DPP transpose of signed V_i8 + 16x ds_store_b32 (no XOR)
    R4_V_AND_B32_E32     110, R_IMM(1), 1
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 110
    R4_V_MOV_B32_LIT     118, 0x05010400
    R4_V_MOV_B32_LIT     111, 0x03070206
    R4_V_CNDMASK_B32_E32 118, R_VSRC(111), 118      ; v118 = v_sel1
    R4_V_AND_B32_E32     110, R_IMM(2), 1
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 110
    R4_V_MOV_B32_LIT     119, 0x05040100
    R4_V_MOV_B32_LIT     111, 0x03020706
    R4_V_CNDMASK_B32_E32 119, R_VSRC(111), 119      ; v119 = v_sel2

%assign _db 0
%rep 8
    R4_V_MOV_B32_DPP     111, (144 + _db * 2 + 0), 0x00B1
    R4_V_PERM_B32        112, R_VSRC(111), R_VSRC(144 + _db * 2 + 0), R_VSRC(118)
    R4_V_MOV_B32_DPP     113, 112, 0x004E
    R4_V_PERM_B32        110, R_VSRC(113), R_VSRC(112), R_VSRC(119)
    R4_DS_STORE_B32      2, 110, (_db * 256 + 0)

    R4_V_MOV_B32_DPP     111, (144 + _db * 2 + 1), 0x00B1
    R4_V_PERM_B32        112, R_VSRC(111), R_VSRC(144 + _db * 2 + 1), R_VSRC(118)
    R4_V_MOV_B32_DPP     113, 112, 0x004E
    R4_V_PERM_B32        110, R_VSRC(113), R_VSRC(112), R_VSRC(119)
    R4_DS_STORE_B32      2, 110, (_db * 256 + 64)
%assign _db (_db + 1)
%endrep
    R4_S_WAIT_DSCNT      0

    ; Prepare single P_u8 BEFORE prefetching next tile (uses v[124:131])
    PREP_P_HEAD128_DEC

    ; Prefetch NEXT tile's K/V behind this tile's 8x V_T_i8 @ P_u8 WMMA
    R4_S_ADD_CO_U32      24, 24, R_IMM(16)
    R4_S_CMP_GE_U32      23, 24
    R4_S_CBRANCH_SCC0    .no_next
    TILE_ADDR_ISSUE
.no_next:
    WMMA_PV_I8_QUAD_16   0, 102, 106, 107
    WMMA_PV_I8_QUAD_16   4, 102, 106, 107

    R4_S_CMP_GE_U32      23, 24
    R4_S_CBRANCH_SCC1    .tile_loop

    ; Single-split finalize (finalize == 1): normalize + inv_sqrt_128, pure H_128, Gate, Q8_1
    R4_S_CMP_EQ_U32      41, R_IMM(0)
    R4_S_CBRANCH_SCC1    .store_partial

    R4_S_MOV_B32_LIT     19, 5120
    R4_S_MUL_I32         19, 16, 19
    R4_S_ADD_CO_U32      4, 44, 19
    R4_S_ADD_CO_CI_U32   5, 45, R_IMM(0)

    R4_S_MOV_B32_LIT     19, 18432
    R4_S_ADD_CO_U32      24, 6, 19                  ; running Gate_ptr
    R4_S_ADD_CO_CI_U32   25, 7, R_IMM(0)

    R4_V_RCP_F32_E32     116, R_VSRC(6)
    R4_V_MUL_F32_LIT     116, 0x3DB504F3, 116       ; (1/l) * (1/sqrt(128))
    R4_V_MOV_B32_E32     117, R_VSRC(116)
%assign _r 8
%rep 32
    R4_V_DUAL_MUL_F32    _r, R_VSRC(116), _r, (_r + 1), R_VSRC(117), (_r + 1)
%assign _r (_r + 2)
%endrep

    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 0             ; v2 = lane * 4
    R4_V_LSHRREV_B32_E32 74, R_IMM(2), 1            ; v74 = head group = col >> 2 (0..3)

    ; v118 = (col & 3) * 512 + half * 32
    R4_V_AND_B32_E32     118, R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 118, R_IMM(9), 118
    R4_V_LSHLREV_B32_E32 119, R_IMM(5), 101
    R4_V_ADD_NC_U32_E32  118, R_VSRC(118), 119

    ; Precompute H_128 lane butterfly sign masks in v[96:100]
    R4_V_LSHLREV_B32_E32 96, R_IMM(31), 0
    R4_V_AND_B32_E32     97, R_IMM(2), 0
    R4_V_LSHLREV_B32_E32 97, R_IMM(30), 97
    R4_V_AND_B32_E32     98, R_IMM(4), 0
    R4_V_LSHLREV_B32_E32 98, R_IMM(29), 98
    R4_V_AND_B32_E32     99, R_IMM(8), 0
    R4_V_LSHLREV_B32_E32 99, R_IMM(28), 99
    R4_V_AND_B32_E32     100, R_IMM(16), 0
    R4_V_LSHLREV_B32_E32 100, R_IMM(27), 100

    R4_S_MOV_B32_LIT     30, 512
    R4_S_LSHL_B32        19, 18, R_IMM(4)           ; running h_abs = kvh * 16
    R4_S_MOV_B32         26, R_IMM(0)               ; g = 0..3

.epi_g_lp:
    R4_V_CMP_EQ_U32_E32  26, 74
    R4_S_AND_SAVEEXEC_B32 31, S_VCC_LO
%assign _db 0
%rep 8
    R4_DS_STORE_B128     118, (8 + _db * 8 + 0), (_db * 64 + 0)
    R4_DS_STORE_B128     118, (8 + _db * 8 + 4), (_db * 64 + 16)
%assign _db (_db + 1)
%endrep
    R4_S_MOV_B32         S_EXEC_LO, 31
    R4_S_WAIT_DSCNT      0

    R4_V_MOV_B32_E32     7, R_VSRC(2)               ; v7 = lane * 4
    R4_S_MOV_B32         27, R_IMM(0)               ; hh = 0..3

.epi_h_lp:
    R4_DS_LOAD_B32       114, 7, 0
    R4_DS_LOAD_B32       115, 7, 128
    R4_DS_LOAD_B32       116, 7, 256
    R4_DS_LOAD_B32       117, 7, 384
    R4_GLOBAL_LOAD_B32   120, 2, 24, 0
    R4_GLOBAL_LOAD_B32   121, 2, 24, 128
    R4_GLOBAL_LOAD_B32   122, 2, 24, 256
    R4_GLOBAL_LOAD_B32   123, 2, 24, 384
    R4_S_WAIT_DSCNT      0

    ; Pure HINT8 H_128 inverse (NO SplitMix64 sign XOR)
    WAVE32_FWHT128_STRIDE32 114, 115, 116, 117
    R4_S_WAIT_LOADCNT    0

    R4_S_LSHL_B32        29, 19, R_IMM(7)
    R4_V_ADD_NC_U32_E32  6, 29, 0

%macro EP_GATE_Q8 2
    R4_V_MUL_F32_LIT     %2, 0xBFB8AA3B, %2
    R4_V_EXP_F32_E32     %2, R_VSRC(%2)
    R4_V_ADD_F32_E32     %2, R_F1, %2
    R4_V_RCP_F32_E32     %2, R_VSRC(%2)
    R4_V_MUL_F32_E32     %1, R_VSRC(%1), %2
    WAVE32_QUANT_Q8_1    %1, 6, 4, 80, 32
    R4_V_ADD_NC_U32_E32  6, R_IMM(32), 6
%endmacro

    EP_GATE_Q8           114, 120
    EP_GATE_Q8           115, 121
    EP_GATE_Q8           116, 122
    EP_GATE_Q8           117, 123

    R4_V_ADD_NC_U32_E32  7, 30, 7
    R4_S_ADD_CO_U32      24, 24, 30
    R4_S_ADD_CO_CI_U32   25, 25, R_IMM(0)
    R4_S_ADD_CO_U32      19, 19, R_IMM(1)
    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_LT_U32      27, R_IMM(4)
    R4_S_CBRANCH_SCC1    .epi_h_lp

    R4_S_ADD_CO_U32      26, 26, R_IMM(1)
    R4_S_CMP_LT_U32      26, R_IMM(4)
    R4_S_CBRANCH_SCC1    .epi_g_lp
    R4_S_ENDPGM

.store_partial:
    R4_V_MUL_F32_LIT     114, 0x40FAEEC8, 5         ; m_raw = m_log2 / (log2(e)/sqrt(128))
    R4_V_CMP_LT_F32_E32  R_IMM(0), 6
    R4_V_CNDMASK_B32_E32 5, R_VSRC(5), 114
    R4_V_LSHLREV_B32_E32 113, R_IMM(3), 0
    R4_V_CMP_GT_U32_E32  R_IMM(16), 0
    R4_S_AND_SAVEEXEC_B32 32, S_VCC_LO
    R4_GLOBAL_STORE_B32  113, 5, 58, 0
    R4_GLOBAL_STORE_B32  113, 6, 58, 4
    R4_S_MOV_B32         S_EXEC_LO, 32

    R4_V_LSHLREV_B32_E32 113, R_IMM(4), 0
%assign _j 0
%rep 16
    R4_GLOBAL_STORE_B128 113, (8 + _j * 4), 4, (_j * 512)
%assign _j (_j + 1)
%endrep
    R4_S_ENDPGM
