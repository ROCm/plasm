; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; muse_glimmer/kernels/k_gqa_dec_sk_s1_kv8.asm
; Split-KV GQA decode attention, stage 1 (32 Q / 2 KV heads, HD=128, FAST8 H_128 8.125-bit KV8)
;
; One Wave32 work-group per (row, kv head, KV chunk). The 16 Q heads that share
; a KV head are the WMMA N dimension against 16-position K tiles:
;   S^T[16 pos, 16 heads] = K_tile[16 pos, 128] x Q^T[128, 16 heads]  (16 WMMA: Q = Q_hi + Q_lo F16)
;   O^T[128, 16 heads]   += V_tile^T[128, 16 pos] x P[16 pos, 16 heads] (16 WMMA: P = P_hi + P_lo F16)
; with the same 16-position tile grid, masking and online softmax as the
; k_gqa_splitkv_s1 per-wave path.
;
; Chunks are fixed (1 << log2_chunk) position ranges on the absolute position
; grid, numbered from the chunk holding the row's first visible position. A
; row's partition therefore depends only on its own position (and is_swa), so
; results are independent of the batch it runs in. Chunks past the row's
; position write l = 0, which k_gqa_dec_sk_s2_kv8 skips exactly.
;
; Kernarg (80B):
;   +0x00: u64 O_part       (per (split, row, kvh): 8 KiB in WMMA accumulator
;                            layout, offset ((split * B + row) * 2 + kvh) * 8192)
;   +0x08: u64 qkvg         (float[B, 8704], Q' at +0, Gate at +18432, stride 34816 B)
;   +0x10: u64 K_cache      (kv8[MAX_SLOTS, slot_bytes], 260 B/pos)
;   +0x18: u64 V_cache      (kv8[MAX_SLOTS, slot_bytes], 260 B/pos)
;   +0x20: u64 row_meta     ({u32 pos, u32 slot}[B])
;   +0x28: u32 is_swa
;   +0x2C: u32 slot_bytes   (n_pos * 260)
;   +0x30: u32 B
;   +0x34: u32 log2_chunk   (positions per split = 1 << log2_chunk, >= 4)
;   +0x38: u64 ml_part      (float2[n_splits, B, 32], split_stride = B * 256 B)
;   +0x40: u32 log2_rows    (row field width: B <= 1 << log2_rows)
;   +0x44: u32 finalize     (1 iff n_splits == 1: H_128 + SplitMix64 + gate + Q8_1 here)
;   +0x48: u64 out_q8       (Q8_1[B, 128], stride 5120 B; read iff finalize)
; Launch: block_x = 32, grid_x = n_splits * (1 << log2_rows) * 2 * 32,
;         lds_bytes = 4096. tgid = (split << (log2_rows + 1)) | (row << 1) | kvh
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "q8_1_inline.inc"

; Conservative build (make KDEFS=-DMG_SAFE_LOADCNT): every partial s_wait_loadcnt becomes 0,
; for use if in-order load completion is ever in doubt. Outputs are identical either way.
%ifdef MG_SAFE_LOADCNT
%define SAFE_CNT(n) 0
%else
%define SAFE_CNT(n) (n)
%endif

%macro R4_S_MUL_HI_U32 3
    dd (0x96800000 | (((%1) & 0x7F) << 16) | (((%3) & 0xFF) << 8) | ((%2) & 0xFF))
%endmacro

%macro R4_V_PK_ADD_F16 3                    ; vdst, src0(9b), src1(9b)
    dd (0xCC0F4000 | ((%1) & 0xFF))
    dd (0x18000000 | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; v_pk_mul_f16 vdst, v_q, v_sc op_sel:[0,0] op_sel_hi:[1,0] (broadcasts lo16(v_sc))
%macro R4_V_PK_MUL_F16_SC 3                 ; vdst, vsrc_q, vsrc_sc
    dd (0xCC104000 | ((%1) & 0xFF))
    dd (0x08000000 | ((R_VSRC(%3) & 0x1FF) << 9) | (R_VSRC(%2) & 0x1FF))
%endmacro

; Packed FP16 dequantize: 8 signed i8s (v_lo, v_hi) + f16 scale in lo16(v_sc) -> 4 f16x2 in vdst..vdst+3.
; Uses s48=0x64006400 (1024.0h), s49=0xE480E480 (-1152.0h), s50=0x05010500, s51=0x05030502, s52=0x80808080.
; Modifies v_lo/v_hi in place (each db block is consumed once).
%macro DEQUANT8_HINT8_PK_F16X2 4            ; vdst4, v_lo, v_hi, v_sc
    R4_V_XOR_B32_E32     %2, 52, %2
    R4_V_XOR_B32_E32     %3, 52, %3
    R4_V_PERM_B32        ((%1) + 3), 48, R_VSRC(%3), 51
    R4_V_PERM_B32        ((%1) + 2), 48, R_VSRC(%3), 50
    R4_V_PERM_B32        ((%1) + 1), 48, R_VSRC(%2), 51
    R4_V_PERM_B32        ((%1) + 0), 48, R_VSRC(%2), 50
    R4_V_PK_ADD_F16      ((%1) + 0), R_VSRC((%1) + 0), 49
    R4_V_PK_ADD_F16      ((%1) + 1), R_VSRC((%1) + 1), 49
    R4_V_PK_ADD_F16      ((%1) + 2), R_VSRC((%1) + 2), 49
    R4_V_PK_ADD_F16      ((%1) + 3), R_VSRC((%1) + 3), 49
    R4_V_PK_MUL_F16_SC   ((%1) + 0), ((%1) + 0), %4
    R4_V_PK_MUL_F16_SC   ((%1) + 1), ((%1) + 1), %4
    R4_V_PK_MUL_F16_SC   ((%1) + 2), ((%1) + 2), %4
    R4_V_PK_MUL_F16_SC   ((%1) + 3), ((%1) + 3), %4
%endmacro

; Wave32 H_128 macro (see k_gqa_wmma_pf_kv8.asm).
%macro WAVE32_FWHT128_STRIDE32 4            ; x0, x1, x2, x3
    ; b0 (stride 1, DPP 0x00B1, sign v96)
    R4_V_XOR_B32_E32     106, R_VSRC(96), %1
    R4_V_ADD_F32_DPP     %1, %1, 106, 0x00B1
    R4_V_XOR_B32_E32     106, R_VSRC(96), %2
    R4_V_ADD_F32_DPP     %2, %2, 106, 0x00B1
    R4_V_XOR_B32_E32     106, R_VSRC(96), %3
    R4_V_ADD_F32_DPP     %3, %3, 106, 0x00B1
    R4_V_XOR_B32_E32     106, R_VSRC(96), %4
    R4_V_ADD_F32_DPP     %4, %4, 106, 0x00B1

    ; b1 (stride 2, DPP 0x004E, sign v97)
    R4_V_XOR_B32_E32     106, R_VSRC(97), %1
    R4_V_ADD_F32_DPP     %1, %1, 106, 0x004E
    R4_V_XOR_B32_E32     106, R_VSRC(97), %2
    R4_V_ADD_F32_DPP     %2, %2, 106, 0x004E
    R4_V_XOR_B32_E32     106, R_VSRC(97), %3
    R4_V_ADD_F32_DPP     %3, %3, 106, 0x004E
    R4_V_XOR_B32_E32     106, R_VSRC(97), %4
    R4_V_ADD_F32_DPP     %4, %4, 106, 0x004E

    ; b2 (stride 4, DPP 0x0164, sign v98)
    R4_V_XOR_B32_E32     106, R_VSRC(98), %1
    R4_V_ADD_F32_DPP     %1, %1, 106, 0x0164
    R4_V_XOR_B32_E32     106, R_VSRC(98), %2
    R4_V_ADD_F32_DPP     %2, %2, 106, 0x0164
    R4_V_XOR_B32_E32     106, R_VSRC(98), %3
    R4_V_ADD_F32_DPP     %3, %3, 106, 0x0164
    R4_V_XOR_B32_E32     106, R_VSRC(98), %4
    R4_V_ADD_F32_DPP     %4, %4, 106, 0x0164

    ; b3 (stride 8, DPP 0x0168, sign v99)
    R4_V_XOR_B32_E32     106, R_VSRC(99), %1
    R4_V_ADD_F32_DPP     %1, %1, 106, 0x0168
    R4_V_XOR_B32_E32     106, R_VSRC(99), %2
    R4_V_ADD_F32_DPP     %2, %2, 106, 0x0168
    R4_V_XOR_B32_E32     106, R_VSRC(99), %3
    R4_V_ADD_F32_DPP     %3, %3, 106, 0x0168
    R4_V_XOR_B32_E32     106, R_VSRC(99), %4
    R4_V_ADD_F32_DPP     %4, %4, 106, 0x0168

    ; b4 (stride 16, ds_bpermute v4, sign v100)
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

    ; b5 (stride 32)
    R4_V_ADD_F32_E32     106, R_VSRC(%1), %2
    R4_V_SUB_F32_E32     107, R_VSRC(%1), %2
    R4_V_ADD_F32_E32     108, R_VSRC(%3), %4
    R4_V_SUB_F32_E32     109, R_VSRC(%3), %4

    ; b6 (stride 64)
    R4_V_ADD_F32_E32     %1, R_VSRC(106), 108
    R4_V_ADD_F32_E32     %2, R_VSRC(107), 109
    R4_V_SUB_F32_E32     %3, R_VSRC(106), 108
    R4_V_SUB_F32_E32     %4, R_VSRC(107), 109
%endmacro

%macro R4_V_WMMA_F32_16X16X16_F16 4         ; vdst(8), src0(4), src1(4), src2(8 or R_IMM(0))
    dd (0xCC404000 | ((%1) & 0xFF))
    dd (0x18000000 | (((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

%macro R4_V_CVT_F16_F32_E32 2
    dd (0x7E001400 | (((%1) & 0xFF) << 17) | ((%2) & 0x1FF))
%endmacro

%macro R4_GLOBAL_STORE_B64 4                ; vaddr, vdata(2), saddr, offset
    dd (0xEE06C000 | ((%3) & 0x7F))
    dd (((%2) & 0xFF) << 23)
    dd ((((%4) & 0xFFFFFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro R4_GLOBAL_STORE_B128 4               ; vaddr, vdata(4), saddr, offset
    dd (0xEE074000 | ((%3) & 0x7F))
    dd (((%2) & 0xFF) << 23)
    dd ((((%4) & 0xFFFFFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro R4_DS_STORE_B128 3
    dd (0xDB7C0000 | ((%3) & 0xFFFF))
    dd ((((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro R4_DS_LOAD_U16 3
    dd (0xD8F00000 | ((%3) & 0xFFFF))
    dd ((((%1) & 0xFF) << 24) | ((%2) & 0xFF))
%endmacro

%macro R4_DS_LOAD_U16_D16_HI 3
    dd (0xDA9C0000 | ((%3) & 0xFFFF))
    dd ((((%1) & 0xFF) << 24) | ((%2) & 0xFF))
%endmacro

%macro R4_V_DUAL_MUL_F32 6
    dd (0xC8C60000 | (((%3) & 0xFF) << 9) | ((%2) & 0x1FF))
    dd ((((%1) & 0xFF) << 24) | ((((%4) >> 1) & 0x7F) << 17) | (((%6) & 0xFF) << 9) | ((%5) & 0x1FF))
%endmacro

%macro PACK_RNE_F16 4
    R4_V_CVT_F16_F32_E32 %1, R_VSRC(%2)
    R4_V_CVT_F16_F32_E32 %4, R_VSRC(%3)
    R4_V_AND_B32_E32     %1, 25, %1
    R4_V_LSHLREV_B32_E32 %4, R_IMM(16), %4
    R4_V_OR_B32_E32      %1, R_VSRC(%1), %4
%endmacro

; Split two F32 values a, b into packed RNE F16 hi = (f16(a), f16(b)) and lo = (f16(a - hi_a), f16(b - hi_b)).
; Clobbers a, b, v73, v75..v77 (callers only use this before the tile loop). hi must be < v128.
%macro PACK_HILO_F16 4                      ; hi, lo, a, b
    R4_V_CVT_F16_F32_E32 73, R_VSRC(%3)
    R4_V_CVT_F32_F16_E32 75, R_VSRC(73)
    R4_V_SUB_F32_E32     %3, R_VSRC(%3), 75
    R4_V_CVT_F16_F32_E32 76, R_VSRC(%4)
    R4_V_CVT_F32_F16_E32 77, R_VSRC(76)
    R4_V_SUB_F32_E32     %4, R_VSRC(%4), 77
    R4_V_AND_B32_E32     %1, 25, 73
    R4_V_LSHLREV_B32_E32 76, R_IMM(16), 76
    R4_V_OR_B32_E32      %1, R_VSRC(%1), 76
    PACK_RNE_F16         73, %3, %4, 76         ; 16-bit VOP1 dsts must be < v128 (bit 7 = .h)
    R4_V_MOV_B32_E32     %2, R_VSRC(73)
%endmacro

; PV for two 16-dim blocks %1, %2: V^T rows from the LDS tile [16 pos][128 dims] (256 B rows)
%macro WMMA_PV_PAIR 2
    %assign _bo0 ((%1) * 32)
    %assign _bo1 ((%2) * 32)
    R4_DS_LOAD_U16        112, 3, (_bo0 + 0 * 256)
    R4_DS_LOAD_U16        113, 3, (_bo0 + 2 * 256)
    R4_DS_LOAD_U16        114, 3, (_bo0 + 4 * 256)
    R4_DS_LOAD_U16        115, 3, (_bo0 + 6 * 256)
    R4_DS_LOAD_U16        116, 3, (_bo1 + 0 * 256)
    R4_DS_LOAD_U16        117, 3, (_bo1 + 2 * 256)
    R4_DS_LOAD_U16        118, 3, (_bo1 + 4 * 256)
    R4_DS_LOAD_U16        119, 3, (_bo1 + 6 * 256)
    R4_S_WAIT_DSCNT       4
    R4_DS_LOAD_U16_D16_HI 112, 3, (_bo0 + 1 * 256)
    R4_DS_LOAD_U16_D16_HI 113, 3, (_bo0 + 3 * 256)
    R4_DS_LOAD_U16_D16_HI 114, 3, (_bo0 + 5 * 256)
    R4_DS_LOAD_U16_D16_HI 115, 3, (_bo0 + 7 * 256)
    R4_S_WAIT_DSCNT       4
    R4_DS_LOAD_U16_D16_HI 116, 3, (_bo1 + 1 * 256)
    R4_DS_LOAD_U16_D16_HI 117, 3, (_bo1 + 3 * 256)
    R4_DS_LOAD_U16_D16_HI 118, 3, (_bo1 + 5 * 256)
    R4_DS_LOAD_U16_D16_HI 119, 3, (_bo1 + 7 * 256)
    R4_S_WAIT_DSCNT       4
    R4_V_WMMA_F32_16X16X16_F16 (8 + (%1) * 8), R_VSRC(112), R_VSRC(72), R_VSRC(8 + (%1) * 8)
    R4_V_WMMA_F32_16X16X16_F16 (8 + (%1) * 8), R_VSRC(112), R_VSRC(76), R_VSRC(8 + (%1) * 8)
    R4_S_WAIT_DSCNT       0
    R4_V_WMMA_F32_16X16X16_F16 (8 + (%2) * 8), R_VSRC(116), R_VSRC(72), R_VSRC(8 + (%2) * 8)
    R4_V_WMMA_F32_16X16X16_F16 (8 + (%2) * 8), R_VSRC(116), R_VSRC(76), R_VSRC(8 + (%2) * 8)
%endmacro

; Identical to k_gqa_splitkv_s1 ONLINE_SOFTMAX_RESCALE
%macro ONLINE_SOFTMAX_RESCALE 1
    R4_V_MAX_NUM_F32_E32 112, R_VSRC(72), 73
    R4_V_MAX_NUM_F32_E32 113, R_VSRC(74), 75
    R4_V_MAX_NUM_F32_E32 114, R_VSRC(76), 77
    R4_V_MAX_NUM_F32_E32 115, R_VSRC(78), 79
    R4_V_MAX_NUM_F32_E32 112, R_VSRC(112), 113
    R4_V_MAX_NUM_F32_E32 114, R_VSRC(114), 115
    R4_V_MAX_NUM_F32_E32 112, R_VSRC(112), 114
    R4_DS_BPERMUTE_B32   113, 4, 112
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 112, R_VSRC(112), 113

    R4_V_CMP_LT_F32_E32  R_VSRC(5), 112
    R4_S_MOV_B32         31, S_VCC_LO
    R4_V_MAX_NUM_F32_E32 117, R_VSRC(5), 112
    R4_V_SUB_F32_E32     116, R_VSRC(5), 117
    R4_V_MUL_F32_LIT     116, 0x3E0295B5, 116
    R4_V_EXP_F32_E32     116, R_VSRC(116)
    R4_V_MOV_B32_E32     5, R_VSRC(117)

%assign _sr 72
%rep 8
    R4_V_SUB_F32_E32     _sr, R_VSRC(_sr), 117
    R4_V_MUL_F32_LIT     _sr, 0x3E0295B5, _sr
    R4_V_EXP_F32_E32     _sr, R_VSRC(_sr)
%assign _sr (_sr + 1)
%endrep

    R4_V_ADD_F32_E32     112, R_VSRC(72), 73
    R4_V_ADD_F32_E32     113, R_VSRC(74), 75
    R4_V_ADD_F32_E32     114, R_VSRC(76), 77
    R4_V_ADD_F32_E32     115, R_VSRC(78), 79
    R4_V_ADD_F32_E32     112, R_VSRC(112), 113
    R4_V_ADD_F32_E32     114, R_VSRC(114), 115
    R4_V_ADD_F32_E32     112, R_VSRC(112), 114
    R4_DS_BPERMUTE_B32   113, 4, 112
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     112, R_VSRC(112), 113

    R4_V_MUL_F32_E32     6, R_VSRC(6), 116
    R4_V_ADD_F32_E32     6, R_VSRC(6), 112

    ; P = P_hi + P_lo in F16 (P_hi -> v72..v75, P_lo -> v76..v79): P x V keeps ~F32 precision
%assign _i 0
%rep 4
    R4_V_CVT_F16_F32_E32 118, R_VSRC(72 + 2 * _i)
    R4_V_CVT_F16_F32_E32 119, R_VSRC(73 + 2 * _i)
    R4_V_CVT_F32_F16_E32 232, R_VSRC(118)
    R4_V_CVT_F32_F16_E32 233, R_VSRC(119)
    R4_V_SUB_F32_E32     (224 + 2 * _i), R_VSRC(72 + 2 * _i), 232
    R4_V_SUB_F32_E32     (225 + 2 * _i), R_VSRC(73 + 2 * _i), 233
    R4_V_AND_B32_E32     118, 25, 118
    R4_V_LSHLREV_B32_E32 119, R_IMM(16), 119
    R4_V_OR_B32_E32      (72 + _i), R_VSRC(118), 119
%assign _i (_i + 1)
%endrep
%assign _i 0
%rep 4
    PACK_RNE_F16         (76 + _i), (224 + 2 * _i), (225 + 2 * _i), 118
%assign _i (_i + 1)
%endrep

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

; Issue 9 K loads (8x b64 K_i8 -> v[128:143], 1x u16 K_sc -> v144)
; and 9 V loads (8x b64 V_i8 -> v[160:175], 1x u16 V_sc -> v176)
%macro ISSUE_KV_LOADS 0
%assign _db 0
%rep 8
    R4_GLOBAL_LOAD_B64   (128 + _db * 2), 124, 8, (_db * 16)
%assign _db (_db + 1)
%endrep
    R4_GLOBAL_LOAD_U16   144, 125, 12, 0
%assign _db 0
%rep 8
    R4_GLOBAL_LOAD_B64   (160 + _db * 2), 124, 10, (_db * 16)
%assign _db (_db + 1)
%endrep
    R4_GLOBAL_LOAD_U16   176, 125, 42, 0
%endmacro

; Address + issue the KV8 loads of the tile at t_blk = s24 (sets s22 = partial, s28 = valid mask)
%macro TILE_ADDR_ISSUE 0
    ; t = t_blk + m ; valid = t_start <= t <= pos -> s28
    R4_V_ADD_NC_U32_E32  124, 24, 1
    R4_V_CMP_LE_U32_E32  26, 124
    R4_S_MOV_B32         31, S_VCC_LO
    R4_V_CMP_GE_U32_E32  20, 124
    R4_S_AND_B32         28, S_VCC_LO, 31
    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    %%nowrap
    R4_V_AND_B32_E32     124, 27, 124
%%nowrap:
    R4_V_LSHLREV_B32_E32 125, R_IMM(2), 124         ; v125 = t_slot * 4 (sc_vaddr)
    R4_V_LSHLREV_B32_E32 124, R_IMM(8), 124
    R4_V_ADD_NC_U32_E32  124, R_VSRC(124), 120      ; v124 = t_slot * 256 + half * 8 (q_vaddr)

    ; Full tile iff t_blk >= t_start and t_blk + 15 <= pos
    R4_S_MOV_B32         22, R_IMM(1)               ; s22 = partial
    R4_S_CMP_GE_U32      24, 26
    R4_S_CBRANCH_SCC0    %%partial
    R4_S_ADD_CO_U32      19, 24, R_IMM(15)
    R4_S_CMP_GE_U32      20, 19
    R4_S_CBRANCH_SCC0    %%partial
    R4_S_MOV_B32         22, R_IMM(0)
    ISSUE_KV_LOADS
    R4_S_BRANCH          %%issued
%%partial:
%assign _r 128
%rep 17
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep
%assign _r 160
%rep 17
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep
    R4_S_AND_SAVEEXEC_B32 31, 28
    ISSUE_KV_LOADS
    R4_S_MOV_B32         S_EXEC_LO, 31
%%issued:
%endmacro

RDNA4_KERNEL_DESC 256, 80, 4096, 240, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=O_part, s[6:7]=qkvg, s[8:9]=Kc, s[10:11]=Vc
    R4_S_LOAD_B128       12, 0, 32                  ; s[12:13]=row_meta, s14=is_swa, s15=slot_bytes
    R4_S_LOAD_B128       56, 0, 48                  ; s56=B, s57=log2_chunk, s[58:59]=ml_part
    R4_S_LOAD_B32        60, 0, 64                  ; s60=log2_rows
    R4_S_LOAD_B32        41, 0, 68                  ; s41=finalize
    R4_S_LOAD_B64        44, 0, 72                  ; s[44:45]=out_q8 (finalize only)
    R4_S_WAIT_KMCNT      0

    ; Decode tgid -> kvh (s18), row (s16), split (s61)
    R4_S_AND_B32         18, 2, R_IMM(1)
    R4_S_LSHR_B32        2, 2, R_IMM(1)
    R4_S_MOV_B32         19, R_IMM(1)
    R4_S_LSHL_B32        19, 19, 60
    R4_S_SUB_CO_U32      19, 19, R_IMM(1)
    R4_S_AND_B32         16, 2, 19                  ; row
    R4_S_LSHR_B32        61, 2, 60                  ; split
    R4_S_CMP_LT_U32      16, 56
    R4_S_CBRANCH_SCC1    .row_ok
    R4_S_ENDPGM
.row_ok:

    ; ml_part += (split * B + row) * 256 + kvh * 128 ; O_part += ((split * B + row) * 2 + kvh) * 8192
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

    ; {cur_pos (s20), slot_id (s21)} = row_meta[row]
    R4_S_LSHL_B32        19, 16, R_IMM(3)
    R4_S_ADD_CO_U32      12, 12, 19
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)
    R4_S_LOAD_B64        20, 12, 0
    R4_S_WAIT_KMCNT      0

    ; Own first visible position t_start -> s26 (SWA: max(0, pos - 2047))
    R4_S_MOV_B32         26, R_IMM(0)
    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    .ts_done
    R4_S_MOV_B32_LIT     19, 2048
    R4_S_CMP_GE_U32      20, 19
    R4_S_CBRANCH_SCC0    .ts_done
    R4_S_MOV_B32_LIT     19, 2047
    R4_S_SUB_CO_U32      26, 20, 19
.ts_done:

    ; Chunk range: lo = ((t_start >> L) + split) << L ; empty if lo > pos
    R4_S_LSHR_B32        19, 26, 57
    R4_S_ADD_CO_U32      19, 19, 61
    R4_S_LSHL_B32        22, 19, 57                 ; s22 = lo
    R4_S_CMP_GE_U32      20, 22
    R4_S_CBRANCH_SCC1    .not_empty

    ; Empty split: m = -2^99, l = 0 for the 16 heads
    R4_V_LSHLREV_B32_E32 113, R_IMM(3), 0           ; lane * 8
    R4_V_MOV_B32_LIT     5, 0xF1000000
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_V_CMP_GT_U32_E32  R_IMM(16), 0
    R4_S_AND_SAVEEXEC_B32 32, S_VCC_LO
    R4_GLOBAL_STORE_B32  113, 5, 58, 0
    R4_GLOBAL_STORE_B32  113, 6, 58, 4
    R4_S_MOV_B32         S_EXEC_LO, 32
    R4_S_ENDPGM

.not_empty:
    ; t_end (s23) = min(pos, lo + chunk - 1); t_blk (s24) = max(lo, t_start) & ~15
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

    ; qkvg += row * 34816 + kvh * 8192 (Q of the 16 heads of this KV head)
    R4_S_MOV_B32_LIT     19, 34816
    R4_S_MUL_I32         19, 16, 19
    R4_S_LSHL_B32        32, 18, R_IMM(13)
    R4_S_ADD_CO_U32      19, 19, 32
    R4_S_ADD_CO_U32      6, 6, 19
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)

    ; 64-bit KV8 slot offset + split-array sc_base (n_pos = slot_bytes / 260)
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

    ; Per-lane constants: v1 = m = lane & 15, v74 = half, v4 = (lane ^ 16) * 4
    R4_V_AND_B32_E32     1, R_IMM(15), 0
    R4_V_LSHRREV_B32_E32 74, R_IMM(4), 0
    R4_V_XOR_B32_E32     4, R_IMM(16), 0
    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 4

    ; Q [16 heads, 128] F32 -> RNE F16 v[80:111] (B-matrix layout: col = head m, k = half*8..+7)
    R4_V_LSHLREV_B32_E32 72, R_IMM(9), 1
    R4_V_LSHLREV_B32_E32 75, R_IMM(5), 74
    R4_V_ADD_NC_U32_E32  72, R_VSRC(72), 75
%assign _db 0
%rep 8
    R4_GLOBAL_LOAD_B128  (112 + _db * 8), 72, 6, (_db * 64 + 0)
    R4_GLOBAL_LOAD_B128  (116 + _db * 8), 72, 6, (_db * 64 + 16)
%assign _db (_db + 1)
%endrep
    R4_S_MOV_B32_LIT     25, 0xFFFF
    R4_S_WAIT_LOADCNT    0
%assign _db 0
%rep 8
%assign _k 0
%rep 4
    PACK_HILO_F16        (80 + _db * 4 + _k), (192 + _db * 4 + _k), (112 + _db * 8 + _k * 2), (112 + _db * 8 + _k * 2 + 1)
%assign _k (_k + 1)
%endrep
%assign _db (_db + 1)
%endrep

    ; LDS V tile [16 pos][128 dims] F16: store addr v2 = m*256 + half*16; PV read base v3 = half*2048 + m*2
    R4_V_LSHLREV_B32_E32 2, R_IMM(8), 1
    R4_V_LSHLREV_B32_E32 113, R_IMM(4), 74
    R4_V_ADD_NC_U32_E32  2, R_VSRC(2), 113
    R4_V_LSHLREV_B32_E32 3, R_IMM(11), 74
    R4_V_LSHLREV_B32_E32 113, R_IMM(1), 1
    R4_V_ADD_NC_U32_E32  3, R_VSRC(3), 113
    ; v7 = half * 8 (row offset of this lane's S rows), v120 = half * 8 (KV8 byte offset)
    R4_V_LSHLREV_B32_E32 7, R_IMM(3), 74
    R4_V_LSHLREV_B32_E32 120, R_IMM(3), 74

    ; State: O = 0 (v8..v71), m = -2^99 (v5), l = 0 (v6)
%assign _r 8
%rep 64
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep
    R4_V_MOV_B32_LIT     5, 0xF1000000
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_S_MOV_B32_LIT     27, 4095
    R4_S_MOV_B32_LIT     29, 0xF1000000
    R4_S_MOV_B32         30, R_IMM(1)               ; first tile flag
    R4_S_MOV_B32_LIT     48, 0x64006400
    R4_S_MOV_B32_LIT     49, 0xE480E480
    R4_S_MOV_B32_LIT     50, 0x05010500
    R4_S_MOV_B32_LIT     51, 0x05030502
    R4_S_MOV_B32_LIT     52, 0x80808080

    TILE_ADDR_ISSUE
.tile_loop:

    ; S^T = K_deq x Q^T (ping-pong v[146:149] and v[150:153] overlapped with FP16 WMMA)
    R4_S_WAIT_LOADCNT    SAFE_CNT(9)
    DEQUANT8_HINT8_PK_F16X2 146, 128, 129, 144
%assign _db 0
%rep 8
    %assign _cur (146 + (_db & 1) * 4)
    %assign _nxt (146 + ((_db + 1) & 1) * 4)
%if _db == 0
    R4_V_WMMA_F32_16X16X16_F16 72, R_VSRC(_cur), R_VSRC(192), R_IMM(0)
    R4_V_WMMA_F32_16X16X16_F16 72, R_VSRC(_cur), R_VSRC(80), R_VSRC(72)
%else
    R4_V_WMMA_F32_16X16X16_F16 72, R_VSRC(_cur), R_VSRC(192 + _db * 4), R_VSRC(72)
    R4_V_WMMA_F32_16X16X16_F16 72, R_VSRC(_cur), R_VSRC(80 + _db * 4), R_VSRC(72)
%endif
%if _db < 7
    DEQUANT8_HINT8_PK_F16X2 _nxt, (128 + (_db + 1) * 2), (128 + (_db + 1) * 2 + 1), 144
%endif
%assign _db (_db + 1)
%endrep

    R4_S_CMP_EQ_U32      22, R_IMM(0)
    R4_S_CBRANCH_SCC1    .softmax
    R4_V_ADD_NC_U32_E32  118, 24, 7                 ; t_blk + half * 8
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
    ONLINE_SOFTMAX_RESCALE .skip_resc

    ; Dequant V_i8 + V_sc -> FP16 LDS (ping-pong v[178:181] and v[182:185])
    R4_S_WAIT_LOADCNT    0
%assign _db 0
%rep 8
    %assign _vd (178 + (_db & 1) * 4)
    DEQUANT8_HINT8_PK_F16X2 _vd, (160 + _db * 2), (160 + _db * 2 + 1), 176
    R4_DS_STORE_B128     2, _vd, (_db * 32)
%assign _db (_db + 1)
%endrep
    R4_S_WAIT_DSCNT      0

    ; Prefetch the next tile's K/V behind this tile's P x V
    R4_S_ADD_CO_U32      24, 24, R_IMM(16)
    R4_S_CMP_GE_U32      23, 24
    R4_S_CBRANCH_SCC0    .no_next
    TILE_ADDR_ISSUE
.no_next:
    WMMA_PV_PAIR         0, 1
    WMMA_PV_PAIR         2, 3
    WMMA_PV_PAIR         4, 5
    WMMA_PV_PAIR         6, 7

    R4_S_CMP_GE_U32      23, 24
    R4_S_CBRANCH_SCC1    .tile_loop

    ; Single-split batch (finalize = 1): normalize + inv_sqrt_128, H_128 + SplitMix64 sign XOR,
    ; sigmoid-gate, inline Q8_1 (matches k_gqa_dec_sk_s2_kv8 with fast8_signs = 1).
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
    R4_V_LSHRREV_B32_E32 73, R_IMM(4), 0            ; v73 = half (0 or 1)
    R4_V_LSHRREV_B32_E32 74, R_IMM(2), 1            ; v74 = head group = col >> 2 (0..3)

    ; v118 = (col & 3) * 512 + half * 32
    R4_V_AND_B32_E32     118, R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 118, R_IMM(9), 118
    R4_V_LSHLREV_B32_E32 119, R_IMM(5), 73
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

    ; Precompute SplitMix64 sign XOR masks in v[102:105] (FAST8 H_128)
    R4_V_MOV_B32_LIT     102, 0xC331F555
    R4_V_LSHRREV_B32_E32 102, R_VSRC(0), 102
    R4_V_LSHLREV_B32_E32 102, R_IMM(31), 102
    R4_V_MOV_B32_LIT     103, 0xD9B5E8FE
    R4_V_LSHRREV_B32_E32 103, R_VSRC(0), 103
    R4_V_LSHLREV_B32_E32 103, R_IMM(31), 103
    R4_V_MOV_B32_LIT     104, 0x7D386C8A
    R4_V_LSHRREV_B32_E32 104, R_VSRC(0), 104
    R4_V_LSHLREV_B32_E32 104, R_IMM(31), 104
    R4_V_MOV_B32_LIT     105, 0xA4A9A903
    R4_V_LSHRREV_B32_E32 105, R_VSRC(0), 105
    R4_V_LSHLREV_B32_E32 105, R_IMM(31), 105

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

    WAVE32_FWHT128_STRIDE32 114, 115, 116, 117
    R4_V_XOR_B32_E32     114, R_VSRC(102), 114
    R4_V_XOR_B32_E32     115, R_VSRC(103), 115
    R4_V_XOR_B32_E32     116, R_VSRC(104), 116
    R4_V_XOR_B32_E32     117, R_VSRC(105), 117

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
    ; Epilogue: m, l for the 16 heads (lanes 0..15) and O^T in accumulator layout
    R4_V_LSHLREV_B32_E32 113, R_IMM(3), 0           ; lane * 8
    R4_V_CMP_GT_U32_E32  R_IMM(16), 0
    R4_S_AND_SAVEEXEC_B32 32, S_VCC_LO
    R4_GLOBAL_STORE_B32  113, 5, 58, 0
    R4_GLOBAL_STORE_B32  113, 6, 58, 4
    R4_S_MOV_B32         S_EXEC_LO, 32

    R4_V_LSHLREV_B32_E32 113, R_IMM(4), 0           ; lane * 16
%assign _j 0
%rep 16
    R4_GLOBAL_STORE_B128 113, (8 + _j * 4), 4, (_j * 512)
%assign _j (_j + 1)
%endrep
    R4_S_ENDPGM
