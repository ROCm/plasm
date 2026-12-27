; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/inkling2/kernels/k_attn_dec_s2_kv8.asm
; RDNA4 (gfx1201) Split-KV Decode Attention Stage 2 for FAST8/HINT8 H_128 KV8.
; Identical to k_attn_dec_s2.asm, except applies inverse normalized H_128
; (plus SplitMix64 signs when flags bit 0 = 1) in-place in 512 B LDS before
; * sigmoid(Gate) and Q8_1 quantization.
;
; Kernarg (56B):
;   +0x00 u64 out_q8     (Q8_1[B, 96], stride 3840 B)
;   +0x08 u64 O_part     (F32[B, 24, n_chunks, 128])
;   +0x10 u64 ML_part    (F32[B, 24, n_chunks, 2])
;   +0x18 u64 qrgkv_f32  (F32[B, 8576], Gate at +3456*4 = +13824)
;   +0x20 u64 sinks_f32  (F32[B, 24])
;   +0x28 u32 B
;   +0x2C u32 n_chunks
;   +0x30 u32 flags      (bit 0 = fast8_signs: 1=FAST8 H_128, 0=HINT8 H_128)
; Launch: block_x = 128, grid_x = B * 24 * 128, lds_bytes = 512
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"

%define F32_INV_SQRT_128    0x3DB504F3
%define FAST8_MASK_0        0xC331F555
%define FAST8_MASK_1        0xD9B5E8FE
%define FAST8_MASK_2        0x7D386C8A
%define FAST8_MASK_3        0xA4A9A903

RDNA4_KERNEL_DESC 256, 56, 512, 32, 0, 0x80
times (256 - 64) db 0

%macro R4_S_MUL_HI_U32 3
    dd (0x96800000 | (((%1) & 0x7F) << 16) | (((%3) & 0xFF) << 8) | ((%2) & 0xFF))
%endmacro

; Apply deterministic SplitMix64 per-dim +/-1 signs when (s_flags & 1) != 0.
%macro FAST8_APPLY_SIGNS 5      ; v_x, v_wave, s_flags, v_tmp, s_tmp_base(2)
    %assign _x  (%1)
    %assign _w  (%2)
    %assign _fl (%3)
    %assign _vt (%4)
    %assign _st (%5)

    R4_S_AND_B32         (_st+0), _fl, R_IMM(1)
    R4_S_CMP_EQ_U32      (_st+0), R_IMM(0)
    R4_S_CBRANCH_SCC1    %%done
    R4_V_READFIRSTLANE_B32 (_st+0), _w
    R4_S_MOV_B32_LIT     (_st+1), FAST8_MASK_0
    R4_S_CMP_EQ_U32      (_st+0), R_IMM(0)
    R4_S_CBRANCH_SCC1    %%have_mask
    R4_S_MOV_B32_LIT     (_st+1), FAST8_MASK_1
    R4_S_CMP_EQ_U32      (_st+0), R_IMM(1)
    R4_S_CBRANCH_SCC1    %%have_mask
    R4_S_MOV_B32_LIT     (_st+1), FAST8_MASK_2
    R4_S_CMP_EQ_U32      (_st+0), R_IMM(2)
    R4_S_CBRANCH_SCC1    %%have_mask
    R4_S_MOV_B32_LIT     (_st+1), FAST8_MASK_3
%%have_mask:
    R4_S_MOV_B32_LIT     (_st+0), 0x80000000
    R4_V_XOR_B32_E32     _vt, (_st+0), _x
    R4_S_MOV_B32         S_VCC_LO, (_st+1)
    R4_V_CNDMASK_B32_E32 _x, R_VSRC(_x), _vt
%%done:
%endmacro

; Normalized Walsh-Hadamard transform H_128 / sqrt(128) in-place on v_x across 128 lanes.
; Uses 512 B LDS [0..511]. Preserves v0, v1 (tid*4), v_wave, v_lane, and in-flight v5 (Gate).
%macro H128_NORM 5              ; v_x, v_wave, v_lane, v_tmp_base(4), s_tmp_base(2)
    %assign _x  (%1)
    %assign _w  (%2)
    %assign _l  (%3)
    %assign _vt (%4)
    %assign _st (%5)

    R4_S_MOV_B32_LIT     (_st+0), 0x80000000

    ; Stage 0: xor 1 (0x00B1)
    R4_V_XOR_B32_E32     (_vt+0), (_st+0), _x
    R4_S_MOV_B32_LIT     (_st+1), 0xAAAAAAAA
    R4_S_MOV_B32         S_VCC_LO, (_st+1)
    R4_V_CNDMASK_B32_E32 (_vt+1), R_VSRC(_x), (_vt+0)
    R4_V_ADD_F32_DPP     _x, _x, (_vt+1), 0x00B1

    ; Stage 1: xor 2 (0x004E)
    R4_V_XOR_B32_E32     (_vt+0), (_st+0), _x
    R4_S_MOV_B32_LIT     (_st+1), 0xCCCCCCCC
    R4_S_MOV_B32         S_VCC_LO, (_st+1)
    R4_V_CNDMASK_B32_E32 (_vt+1), R_VSRC(_x), (_vt+0)
    R4_V_ADD_F32_DPP     _x, _x, (_vt+1), 0x004E

    ; Stage 2: xor 4 (0x0164)
    R4_V_XOR_B32_E32     (_vt+0), (_st+0), _x
    R4_S_MOV_B32_LIT     (_st+1), 0xF0F0F0F0
    R4_S_MOV_B32         S_VCC_LO, (_st+1)
    R4_V_CNDMASK_B32_E32 (_vt+1), R_VSRC(_x), (_vt+0)
    R4_V_ADD_F32_DPP     _x, _x, (_vt+1), 0x0164

    ; Stage 3: xor 8 (0x0168)
    R4_V_XOR_B32_E32     (_vt+0), (_st+0), _x
    R4_S_MOV_B32_LIT     (_st+1), 0xFF00FF00
    R4_S_MOV_B32         S_VCC_LO, (_st+1)
    R4_V_CNDMASK_B32_E32 (_vt+1), R_VSRC(_x), (_vt+0)
    R4_V_ADD_F32_DPP     _x, _x, (_vt+1), 0x0168

    ; Stage 4: xor 16 (bpermute)
    R4_V_XOR_B32_E32     (_vt+2), R_IMM(16), _l
    R4_V_LSHLREV_B32_E32 (_vt+2), R_IMM(2), (_vt+2)
    R4_DS_BPERMUTE_B32   (_vt+3), (_vt+2), _x
    R4_V_XOR_B32_E32     (_vt+0), (_st+0), _x
    R4_S_MOV_B32_LIT     (_st+1), 0xFFFF0000
    R4_S_MOV_B32         S_VCC_LO, (_st+1)
    R4_V_CNDMASK_B32_E32 (_vt+1), R_VSRC(_x), (_vt+0)
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     _x, R_VSRC(_vt+3), (_vt+1)

    ; Stages 5 & 6: H_4 across 4 waves via 512 B LDS [0..511]
    R4_DS_STORE_B32      1, _x, 0
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_LSHLREV_B32_E32 (_vt+0), R_IMM(2), _l
    R4_DS_LOAD_B32       _x,      (_vt+0), 0
    R4_DS_LOAD_B32       (_vt+1), (_vt+0), 128
    R4_DS_LOAD_B32       (_vt+2), (_vt+0), 256
    R4_DS_LOAD_B32       (_vt+3), (_vt+0), 384
    R4_V_READFIRSTLANE_B32 (_st+0), _w
    R4_S_LSHL_B32        (_st+1), (_st+0), R_IMM(31)
    R4_S_LSHR_B32        (_st+0), (_st+0), R_IMM(1)
    R4_S_LSHL_B32        (_st+0), (_st+0), R_IMM(31)
    R4_S_WAIT_DSCNT      0

    R4_V_XOR_B32_E32     (_vt+1), (_st+1), (_vt+1)
    R4_V_XOR_B32_E32     (_vt+3), (_st+1), (_vt+3)
    R4_V_ADD_F32_E32     _x,      R_VSRC(_x),      (_vt+1)
    R4_V_ADD_F32_E32     (_vt+2), R_VSRC(_vt+2),   (_vt+3)
    R4_V_XOR_B32_E32     (_vt+2), (_st+0), (_vt+2)
    R4_V_ADD_F32_E32     _x,      R_VSRC(_x),      (_vt+2)
    R4_V_MUL_F32_LIT     _x,      F32_INV_SQRT_128, _x
%endmacro

; Inline Wave32 FP32 -> Q8_1 quantizer (40 B/block at out_sbase + (gid >> 5) * 40).
%macro WAVE32_QUANT_Q8_1 5          ; val_v, gid_v, out_sbase, v_tmp_base(12), s_tmp_base(6, even)
    %assign _val  (%1)
    %assign _gid  (%2)
    %assign _sbas (%3)
    %assign _vt   (%4)
    %assign _st   (%5)

    R4_V_AND_B32_E32     (_vt+0), R_IMM(31), 0
    R4_V_LSHRREV_B32_E32 (_vt+1), R_IMM(5), _gid
    R4_V_READFIRSTLANE_B32 (_st+2), (_vt+1)
    R4_S_MUL_I32         (_st+2), (_st+2), R_IMM(40)
    R4_S_ADD_CO_U32      (_st+0), (_sbas+0), (_st+2)
    R4_S_ADD_CO_CI_U32   (_st+1), (_sbas+1), R_IMM(0)

    R4_S_MOV_B32_LIT     (_st+2), 0x7FFFFFFF
    R4_V_AND_B32_E32     (_vt+1), (_st+2), _val
    R4_COLL_V_MAX_NUM_F32_DPP (_vt+1), (_vt+1), (_vt+1), 0x00B1
    R4_COLL_V_MAX_NUM_F32_DPP (_vt+1), (_vt+1), (_vt+1), 0x004E
    R4_COLL_V_MAX_NUM_F32_DPP (_vt+1), (_vt+1), (_vt+1), 0x0164
    R4_COLL_V_MAX_NUM_F32_DPP (_vt+1), (_vt+1), (_vt+1), 0x0168
    R4_V_XOR_B32_E32     (_vt+2), R_IMM(16), (_vt+0)
    R4_V_LSHLREV_B32_E32 (_vt+2), R_IMM(2), (_vt+2)
    R4_DS_BPERMUTE_B32   (_vt+3), (_vt+2), (_vt+1)
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 (_vt+1), R_VSRC(_vt+1), (_vt+3)

    R4_V_MUL_F32_LIT     (_vt+4), 0x3C010204, (_vt+1)
    R4_V_RCP_F32_E32     (_vt+2), R_VSRC(_vt+1)
    R4_V_MUL_F32_LIT     (_vt+2), 0x42FE0000, (_vt+2)
    R4_V_CMP_LT_F32_E32  R_IMM(0), (_vt+1)
    R4_V_CNDMASK_B32_E32 (_vt+2), R_IMM(0), (_vt+2)

    R4_V_MUL_F32_E32     (_vt+3), R_VSRC(_val), (_vt+2)
    R4_V_RNDNE_F32_E32   (_vt+3), R_VSRC(_vt+3)
    R4_V_CMP_EQ_F32_E32  R_VSRC(_vt+3), (_vt+3)
    R4_V_CNDMASK_B32_E32 (_vt+3), R_IMM(0), (_vt+3)
    R4_S_MOV_B32_LIT     (_st+2), 0x42FE0000
    R4_S_MOV_B32_LIT     (_st+3), 0xC2FE0000
    R4_V_MIN_NUM_F32_E32 (_vt+3), (_st+2), (_vt+3)
    R4_V_MAX_NUM_F32_E32 (_vt+3), (_st+3), (_vt+3)
    R4_V_CVT_I32_F32_E32 (_vt+5), R_VSRC(_vt+3)

    R4_V_MOV_B32_E32     (_vt+6), R_VSRC(_vt+3)
    R4_V_ADD_F32_DPP     (_vt+6), (_vt+6), (_vt+6), 0x00B1
    R4_V_ADD_F32_DPP     (_vt+6), (_vt+6), (_vt+6), 0x004E
    R4_V_ADD_F32_DPP     (_vt+6), (_vt+6), (_vt+6), 0x0164
    R4_V_ADD_F32_DPP     (_vt+6), (_vt+6), (_vt+6), 0x0168
    R4_V_XOR_B32_E32     (_vt+2), R_IMM(16), (_vt+0)
    R4_V_LSHLREV_B32_E32 (_vt+2), R_IMM(2), (_vt+2)
    R4_DS_BPERMUTE_B32   (_vt+7), (_vt+2), (_vt+6)
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     (_vt+6), R_VSRC(_vt+6), (_vt+7)
    R4_V_MUL_F32_E32     (_vt+6), R_VSRC(_vt+4), (_vt+6)

    R4_S_MOV_B32_LIT     (_st+2), 0xFF
    R4_V_AND_B32_E32     (_vt+5), (_st+2), (_vt+5)
    R4_V_LSHLREV_B32_E32 (_vt+2), R_IMM(4), (_vt+0)
    R4_V_ADD_NC_U32_E32  (_vt+3), R_IMM(4), (_vt+2)
    R4_V_ADD_NC_U32_E32  (_vt+7), R_IMM(8), (_vt+2)
    R4_V_ADD_NC_U32_E32  (_vt+1), R_IMM(12), (_vt+2)
    R4_DS_BPERMUTE_B32   (_vt+8), (_vt+2), (_vt+5)
    R4_DS_BPERMUTE_B32   (_vt+9), (_vt+3), (_vt+5)
    R4_DS_BPERMUTE_B32   (_vt+10), (_vt+7), (_vt+5)
    R4_DS_BPERMUTE_B32   (_vt+11), (_vt+1), (_vt+5)
    R4_S_WAIT_DSCNT      0

    R4_V_LSHLREV_B32_E32 (_vt+9), R_IMM(8), (_vt+9)
    R4_V_OR_B32_E32      (_vt+8), R_VSRC(_vt+8), (_vt+9)
    R4_V_LSHLREV_B32_E32 (_vt+10), R_IMM(16), (_vt+10)
    R4_V_OR_B32_E32      (_vt+8), R_VSRC(_vt+8), (_vt+10)
    R4_V_LSHLREV_B32_E32 (_vt+11), R_IMM(24), (_vt+11)
    R4_V_OR_B32_E32      (_vt+8), R_VSRC(_vt+8), (_vt+11)

    R4_V_LSHLREV_B32_E32 (_vt+2), R_IMM(2), (_vt+0)
    R4_V_CMP_GT_U32_E32  R_IMM(8), (_vt+0)
    R4_S_AND_SAVEEXEC_B32 (_st+4), S_VCC_LO
    R4_GLOBAL_STORE_B32  (_vt+2), (_vt+8), (_st+0), 8

    R4_V_CMP_EQ_U32_E32  R_IMM(0), (_vt+0)
    R4_S_AND_SAVEEXEC_B32 (_st+5), S_VCC_LO
    R4_GLOBAL_STORE_B32  (_vt+2), (_vt+4), (_st+0), 0
    R4_GLOBAL_STORE_B32  (_vt+2), (_vt+6), (_st+0), 4
    R4_S_MOV_B32         S_EXEC_LO, (_st+4)
%endmacro

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid = tok * 24 + h
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=out_q8, s[6:7]=O_p, s[8:9]=ML_p, s[10:11]=qrgkv
    R4_S_LOAD_B128       12, 0, 32                  ; s[12:13]=sinks, s14=B, s15=n_chunks
    R4_S_LOAD_B32        30, 0, 48                  ; s30 = flags (bit 0 = fast8_signs)
    R4_S_WAIT_KMCNT      0

    ; Exact integer divmod by 24: s16 = tok, s17 = h (0..23)
    R4_S_MOV_B32         18, R_IMM(24)
    R4_V_CVT_F32_U32_E32 1, 18
    R4_V_RCP_F32_E32     1, R_VSRC(1)
    R4_V_CVT_F32_U32_E32 2, 2
    R4_V_MUL_F32_E32     1, R_VSRC(2), 1
    R4_V_CVT_I32_F32_E32 1, R_VSRC(1)
    R4_V_READFIRSTLANE_B32 16, 1
    R4_S_MUL_I32         19, 16, R_IMM(24)
.div_hi:
    R4_S_CMP_GE_U32      2, 19
    R4_S_CBRANCH_SCC1    .div_hi_ok
    R4_S_SUB_CO_U32      16, 16, R_IMM(1)
    R4_S_SUB_CO_U32      19, 19, R_IMM(24)
    R4_S_BRANCH          .div_hi
.div_hi_ok:
    R4_S_SUB_CO_U32      17, 2, 19
.div_lo:
    R4_S_CMP_LT_U32      17, R_IMM(24)
    R4_S_CBRANCH_SCC1    .div_done
    R4_S_ADD_CO_U32      16, 16, R_IMM(1)
    R4_S_SUB_CO_U32      17, 17, R_IMM(24)
    R4_S_BRANCH          .div_lo
.div_done:

    R4_S_CMP_LT_U32      16, 14
    R4_S_CBRANCH_SCC0    .done

    ; Load sink[tok, h] = sinks_f32[tgid] -> s18
    R4_S_LSHL_B32        19, 2, R_IMM(2)
    R4_S_ADD_CO_U32      12, 12, 19
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)
    R4_S_LOAD_B32        18, 12, 0
    R4_S_WAIT_KMCNT      0

    ; out_q8 += tok * 3840
    R4_S_MOV_B32_LIT     19, 3840
    R4_S_MUL_I32         20, 16, 19
    R4_S_ADD_CO_U32      4, 4, 20
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)

    ; Gate ptr = qrgkv_f32 + tok * 34304 + 13824 + h * 512
    R4_S_MOV_B32_LIT     19, 34304
    R4_S_MUL_I32         20, 16, 19
    R4_S_MUL_HI_U32      21, 16, 19
    R4_S_MOV_B32_LIT     19, 13824
    R4_S_LSHL_B32        22, 17, R_IMM(9)
    R4_S_ADD_CO_U32      19, 19, 22
    R4_S_ADD_CO_U32      20, 20, 19
    R4_S_ADD_CO_CI_U32   21, 21, R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 20
    R4_S_ADD_CO_CI_U32   11, 11, 21

    ; O_part += (tgid * n_chunks) * 512; ML_part += (tgid * n_chunks) * 8
    R4_S_MUL_I32         19, 2, 15
    R4_S_LSHL_B32        20, 19, R_IMM(9)
    R4_S_LSHR_B32        21, 19, R_IMM(23)
    R4_S_ADD_CO_U32      6, 6, 20
    R4_S_ADD_CO_CI_U32   7, 7, 21

    R4_S_LSHL_B32        20, 19, R_IMM(3)
    R4_S_LSHR_B32        21, 19, R_IMM(29)
    R4_S_ADD_CO_U32      8, 8, 20
    R4_S_ADD_CO_CI_U32   9, 9, 21

    ; Initialize online merge with sink: m = sink[tok, h], l = 1.0f, O' = 0.0f
    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 0             ; v1 = d * 4
    R4_V_MOV_B32_E32     2, 18                      ; v2 = m_tot = sink
    R4_V_MOV_B32_E32     3, R_F1                    ; v3 = l_tot = 1.0f
    R4_V_MOV_B32_E32     4, R_IMM(0)                ; v4 = o_tot' = 0.0f
    R4_S_MOV_B32_LIT     22, 512
    R4_S_MOV_B32         23, R_IMM(0)               ; s23 = chunk = 0..n_chunks-1

    R4_S_CMP_EQ_U32      15, R_IMM(0)
    R4_S_CBRANCH_SCC1    .merge_done

.merge_lp:
    R4_S_LOAD_B64        20, 8, 0                   ; s20 = m_c, s21 = l_c
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_EQ_U32      21, R_IMM(0)               ; skip empty chunk (l_c == 0)
    R4_S_CBRANCH_SCC1    .merge_next

    R4_GLOBAL_LOAD_B32   5, 1, 6, 0                 ; v5 = O_part'[c, d]
    R4_V_MAX_NUM_F32_E32 6, 20, 2                   ; m_new = max(m_tot, m_c)
    R4_V_SUB_F32_E32     7, R_VSRC(2), 6
    R4_V_MUL_F32_LIT     7, 0x3FB8AA3B, 7           ; (m_tot - m_new) * log2(e)
    R4_V_EXP_F32_E32     7, R_VSRC(7)               ; scale_old
    R4_V_SUB_F32_E32     8, 20, 6
    R4_V_MUL_F32_LIT     8, 0x3FB8AA3B, 8           ; (m_c - m_new) * log2(e)
    R4_V_EXP_F32_E32     8, R_VSRC(8)               ; scale_c
    R4_V_MUL_F32_E32     3, R_VSRC(3), 7
    R4_V_FMAC_F32_E32    3, 21, 8
    R4_V_MOV_B32_E32     2, R_VSRC(6)

    R4_S_WAIT_LOADCNT    0
    R4_V_MUL_F32_E32     4, R_VSRC(4), 7
    R4_V_FMAC_F32_E32    4, R_VSRC(5), 8

.merge_next:
    R4_S_ADD_CO_U32      6, 6, 22
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_ADD_CO_U32      8, 8, R_IMM(8)
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_ADD_CO_U32      23, 23, R_IMM(1)
    R4_S_CMP_LT_U32      23, 15
    R4_S_CBRANCH_SCC1    .merge_lp

.merge_done:
    ; Issue Gate load early (overlapped with O'/l + H_128 inverse transform)
    R4_GLOBAL_LOAD_B32   5, 1, 10, 0                ; v5 = Gate
    R4_V_RCP_F32_E32     3, R_VSRC(3)
    R4_V_MUL_F32_E32     4, R_VSRC(4), 3            ; v4 = O_acc' / l

    ; Inverse normalized H_128 (+ SplitMix64 signs if FAST8 mode): O = D * H_128(O') / sqrt(128)
    R4_V_LSHRREV_B32_E32 2, R_IMM(5), 0             ; v2 = wave (0..3)
    R4_V_AND_B32_E32     3, R_IMM(31), 0            ; v3 = lane (0..31)
    H128_NORM            4, 2, 3, 6, 24
    FAST8_APPLY_SIGNS    4, 2, 30, 6, 24

    ; Multiply by sigmoid(Gate[tok, h, d])
    R4_S_WAIT_LOADCNT    0
    R4_V_MUL_F32_LIT     5, 0xBFB8AA3B, 5
    R4_V_EXP_F32_E32     5, R_VSRC(5)
    R4_V_ADD_F32_E32     5, R_F1, 5
    R4_V_RCP_F32_E32     5, R_VSRC(5)
    R4_V_MUL_F32_E32     4, R_VSRC(4), 5

    ; gid = h * 128 + d -> v6; quantize 4 Q8_1 blocks to out_q8[tok, h*4 + 0..3]
    R4_S_LSHL_B32        19, 17, R_IMM(7)
    R4_V_ADD_NC_U32_E32  6, 19, 0
    WAVE32_QUANT_Q8_1    4, 6, 4, 8, 24

.done:
    R4_S_ENDPGM
