; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; muse_glimmer/kernels/k_gqa_wmma_pf_kv8.asm
; Pure-NASM RDNA4 (gfx1201) 8-Wave Cooperative FP16-WMMA Flash-GQA Prefill SDPA
; reading FAST8 H_128 8.125-bit KV8 Cache (260 B/pos, symmetric i8 + 1 f16 scale/head)
; (32 Q / 2 KV = 16 Q heads per KV head, HD=128)
; + SWA-2048 Ring / Global Full Causal + Inverse H_128 + SplitMix64 Sign XOR
; + Sigmoid Output Gate + inline Q8_1
;
; Kernarg (56B):
;   +0x00: u64 out_q8       (Q8_1[B, 128], stride 5120 B)
;   +0x08: u64 qkvg         (float[B, 8704], Q' at +0, Gate at +18432, stride 34816 B)
;   +0x10: u64 K_cache      (kv8[MAX_SLOTS, slot_bytes])
;   +0x18: u64 V_cache      (kv8[MAX_SLOTS, slot_bytes])
;   +0x20: u64 row_meta     ({u32 pos, u32 slot}[B])
;   +0x28: u32 is_swa
;   +0x2C: u32 slot_bytes   (n_pos * 260)
;   +0x30: u32 B
;   +0x34: u32 pad
; Launch: block_x = 256, grid_x = ((B + 7) >> 3) * 2 * 256, lds_bytes = 16384
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "q8_1_inline.inc"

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

; Dequantize 8 signed i8s (v_lo, v_hi) + 1 f16 scale in lo16(v_sc) -> 4 packed f16x2 (vdst..vdst+3).
; Uses s44=0x64006400 (1024.0h), s45=0xE480E480 (-1152.0h), s46=0x05010500, s47=0x05030502,
; s48=0x80808080. Safe in-place when vdst == v_lo and v_sc == vdst + 2 (saves v_sc -> v_save first).
%macro DEQUANT8_HINT8_TO_F16X2 5            ; vdst4, v_lo, v_hi, v_sc, v_save
    R4_V_MOV_B32_E32     %5, R_VSRC(%4)
    R4_V_XOR_B32_E32     %2, 48, %2
    R4_V_XOR_B32_E32     %3, 48, %3
    R4_V_PERM_B32        ((%1) + 3), 44, R_VSRC(%3), 47
    R4_V_PERM_B32        ((%1) + 2), 44, R_VSRC(%3), 46
    R4_V_PERM_B32        ((%1) + 1), 44, R_VSRC(%2), 47
    R4_V_PERM_B32        ((%1) + 0), 44, R_VSRC(%2), 46
    R4_V_PK_ADD_F16      ((%1) + 0), R_VSRC((%1) + 0), 45
    R4_V_PK_ADD_F16      ((%1) + 1), R_VSRC((%1) + 1), 45
    R4_V_PK_ADD_F16      ((%1) + 2), R_VSRC((%1) + 2), 45
    R4_V_PK_ADD_F16      ((%1) + 3), R_VSRC((%1) + 3), 45
    R4_V_PK_MUL_F16_SC   ((%1) + 0), ((%1) + 0), %5
    R4_V_PK_MUL_F16_SC   ((%1) + 1), ((%1) + 1), %5
    R4_V_PK_MUL_F16_SC   ((%1) + 2), ((%1) + 2), %5
    R4_V_PK_MUL_F16_SC   ((%1) + 3), ((%1) + 3), %5
%endmacro

%macro R4_V_WMMA_F32_16X16X16_F16 4         ; vdst(8), src0(4), src1(4), src2(8 or R_IMM(0))
    dd (0xCC404000 | ((%1) & 0xFF))
    dd (0x18000000 | (((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

%macro R4_V_CVT_F16_F32_E32 2
    dd (0x7E001400 | (((%1) & 0xFF) << 17) | ((%2) & 0x1FF))
%endmacro

%macro R4_DS_STORE_B128 3
    dd (0xDB7C0000 | ((%3) & 0xFFFF))
    dd ((((%2) & 0xFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro R4_DS_LOAD_B128 3
    dd (0xDBFC0000 | ((%3) & 0xFFFF))
    dd ((((%1) & 0xFF) << 24) | ((%2) & 0xFF))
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

%macro WMMA_PV_PAIR_256 2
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
    R4_S_WAIT_DSCNT       0
    R4_V_WMMA_F32_16X16X16_F16 (8 + (%2) * 8), R_VSRC(116), R_VSRC(72), R_VSRC(8 + (%2) * 8)
%endmacro

%macro WMMA_PV_PAIR_128 3
    %assign _bo0 ((%3) * 32)
    %assign _bo1 (((%3) + 1) * 32)
    R4_DS_LOAD_U16        112, 3, (_bo0 + 0 * 128)
    R4_DS_LOAD_U16        113, 3, (_bo0 + 2 * 128)
    R4_DS_LOAD_U16        114, 3, (_bo0 + 4 * 128)
    R4_DS_LOAD_U16        115, 3, (_bo0 + 6 * 128)
    R4_DS_LOAD_U16        116, 3, (_bo1 + 0 * 128)
    R4_DS_LOAD_U16        117, 3, (_bo1 + 2 * 128)
    R4_DS_LOAD_U16        118, 3, (_bo1 + 4 * 128)
    R4_DS_LOAD_U16        119, 3, (_bo1 + 6 * 128)
    R4_S_WAIT_DSCNT       4
    R4_DS_LOAD_U16_D16_HI 112, 3, (_bo0 + 1 * 128)
    R4_DS_LOAD_U16_D16_HI 113, 3, (_bo0 + 3 * 128)
    R4_DS_LOAD_U16_D16_HI 114, 3, (_bo0 + 5 * 128)
    R4_DS_LOAD_U16_D16_HI 115, 3, (_bo0 + 7 * 128)
    R4_S_WAIT_DSCNT       4
    R4_DS_LOAD_U16_D16_HI 116, 3, (_bo1 + 1 * 128)
    R4_DS_LOAD_U16_D16_HI 117, 3, (_bo1 + 3 * 128)
    R4_DS_LOAD_U16_D16_HI 118, 3, (_bo1 + 5 * 128)
    R4_DS_LOAD_U16_D16_HI 119, 3, (_bo1 + 7 * 128)
    R4_S_WAIT_DSCNT       4
    R4_V_WMMA_F32_16X16X16_F16 (8 + (%1) * 8), R_VSRC(112), R_VSRC(72), R_VSRC(8 + (%1) * 8)
    R4_S_WAIT_DSCNT       0
    R4_V_WMMA_F32_16X16X16_F16 (8 + (%2) * 8), R_VSRC(116), R_VSRC(72), R_VSRC(8 + (%2) * 8)
%endmacro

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

%assign _sr 0
%rep 8
    R4_V_SUB_F32_E32     (72 + _sr), R_VSRC(72 + _sr), 117
    R4_V_MUL_F32_LIT     (72 + _sr), 0x3E0295B5, (72 + _sr)
    R4_V_EXP_F32_E32     (72 + _sr), R_VSRC(72 + _sr)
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

    PACK_RNE_F16         72, 72, 73, 118
    PACK_RNE_F16         73, 74, 75, 118
    PACK_RNE_F16         74, 76, 77, 118
    PACK_RNE_F16         75, 78, 79, 118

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

; Unnormalized Wave32 H_128 (inv_sqrt_128 already folded into 1/l) on (x0, x1, x2, x3)
; where d = lane + {0, 32, 64, 96}. Uses sign masks v96..v100, v4=(lane^16)*4. Clobbers v106..v110.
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

RDNA4_KERNEL_DESC 256, 56, 16384, 128, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid (0 .. n_rtiles*2 - 1)
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=out_q8, s[6:7]=qkvg, s[8:9]=Kc, s[10:11]=Vc
    R4_S_LOAD_B128       12, 0, 32                  ; s[12:13]=row_meta, s14=is_swa, s15=slot_bytes
    R4_S_LOAD_B32        38, 0, 48                  ; s38 = B
    R4_S_WAIT_KMCNT      0

    R4_S_LSHR_B32        39, 2, R_IMM(1)            ; row_blk = tgid >> 1
    R4_S_LSHL_B32        39, 39, R_IMM(3)           ; s39 = r0 = row_blk * 8 (BQ=8)
    R4_S_AND_B32         18, 2, R_IMM(1)            ; s18 = kvh (0 or 1)

    ; wave_id = tid >> 5 -> s17 (0..7); row = r0 + wave_id -> s16
    R4_V_LSHRREV_B32_E32 112, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 17, 112
    R4_S_ADD_CO_U32      16, 39, 17                 ; s16 = row

    ; Cooperative eligibility: (r0 + 7 < B) && same slot_id && 0 <= pos7-pos0 <= 15 && monotone
    R4_S_MOV_B32         40, R_IMM(0)
    R4_S_ADD_CO_U32      19, 39, R_IMM(7)
    R4_S_CMP_LT_U32      19, 38
    R4_S_CBRANCH_SCC0    .coop_chk_done

    R4_S_LSHL_B32        19, 39, R_IMM(3)
    R4_S_ADD_CO_U32      32, 12, 19
    R4_S_ADD_CO_CI_U32   33, 13, R_IMM(0)
    R4_S_LOAD_B256       40, 32, 0
    R4_S_LOAD_B256       48, 32, 32
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_EQ_U32      41, 43
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_EQ_U32      41, 45
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_EQ_U32      41, 47
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_EQ_U32      41, 49
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_EQ_U32      41, 51
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_EQ_U32      41, 53
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_EQ_U32      41, 55
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_GE_U32      42, 40
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_GE_U32      44, 42
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_GE_U32      46, 44
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_GE_U32      48, 46
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_GE_U32      50, 48
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_GE_U32      52, 50
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_CMP_GE_U32      54, 52
    R4_S_CBRANCH_SCC0    .not_coop
    R4_S_SUB_CO_U32      19, 54, 40
    R4_S_CMP_LT_U32      19, R_IMM(16)
    R4_S_CBRANCH_SCC0    .not_coop

    R4_S_MOV_B32         28, 54                     ; s28 = pos_max_wg = p7
    R4_S_MOV_B32         24, 40                     ; s24 = p0
    R4_S_MOV_B32         40, R_IMM(1)               ; s40 = is_coop = 1
    R4_S_BRANCH          .coop_chk_done
.not_coop:
    R4_S_MOV_B32         40, R_IMM(0)
.coop_chk_done:

    R4_S_CMP_LT_U32      16, 38
    R4_S_CBRANCH_SCC1    .row_in_bounds
    R4_S_ENDPGM
.row_in_bounds:

    ; Load own {cur_pos (s20), slot_id (s21)}
    R4_S_LSHL_B32        19, 16, R_IMM(3)
    R4_S_ADD_CO_U32      12, 12, 19
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)
    R4_S_LOAD_B64        20, 12, 0
    R4_S_WAIT_KMCNT      0

    ; Offset out_q8 += row * 5120
    R4_S_MOV_B32_LIT     19, 5120
    R4_S_MUL_I32         19, 16, 19
    R4_S_ADD_CO_U32      4, 4, 19
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)

    ; Offset qkvg += row * 34816 + kvh * 8192; Gate = Q' + 18432
    R4_S_MOV_B32_LIT     19, 34816
    R4_S_MUL_I32         19, 16, 19
    R4_S_LSHL_B32        32, 18, R_IMM(13)
    R4_S_ADD_CO_U32      19, 19, 32
    R4_S_ADD_CO_U32      6, 6, 19
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_MOV_B32_LIT     19, 18432
    R4_S_ADD_CO_U32      22, 6, 19
    R4_S_ADD_CO_CI_U32   23, 7, R_IMM(0)

    ; 64-bit KV8 slot offset + split-array sc_base = mul_hi_u32(slot_bytes, 0x00FC0FC1) << 8
    R4_S_MUL_I32         19, 21, 15
    R4_S_MUL_HI_U32      32, 21, 15
    R4_S_ADD_CO_U32      8, 8, 19
    R4_S_ADD_CO_CI_U32   9, 9, 32
    R4_S_ADD_CO_U32      10, 10, 19
    R4_S_ADD_CO_CI_U32   11, 11, 32

    R4_COLL_S_MUL_HI_U32_LIT 19, 15, 0x00FC0FC1
    R4_S_LSHL_B32        19, 19, R_IMM(8)

    R4_S_LSHL_B32        32, 18, R_IMM(1)           ; kvh * 2
    R4_S_ADD_CO_U32      19, 19, 32
    R4_S_ADD_CO_U32      12, 8, 19                  ; s[12:13] = K_sc_base
    R4_S_ADD_CO_CI_U32   13, 9, R_IMM(0)
    R4_S_ADD_CO_U32      42, 10, 19                 ; s[42:43] = V_sc_base
    R4_S_ADD_CO_CI_U32   43, 11, R_IMM(0)

    R4_S_LSHL_B32        32, 18, R_IMM(7)           ; kvh * 128
    R4_S_ADD_CO_U32      8, 8, 32                   ; s[8:9] = K_q_base
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 32                 ; s[10:11] = V_q_base
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

    ; Per-lane constants: lane = v0 & 31, m = col = lane & 15 -> v1, half = lane >> 4 -> v74
    R4_V_AND_B32_E32     112, R_IMM(31), 0
    R4_V_AND_B32_E32     1, R_IMM(15), 112
    R4_V_LSHRREV_B32_E32 74, R_IMM(4), 112

    ; v4 = (lane ^ 16) * 4
    R4_V_XOR_B32_E32     4, R_IMM(16), 112
    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 4

    ; Load rotated Q' [16 Q heads, 128 F32] ONCE -> pack RNE FP16 into v[80:111]
    R4_V_LSHLREV_B32_E32 72, R_IMM(9), 1
    R4_V_LSHLREV_B32_E32 75, R_IMM(5), 74
    R4_V_ADD_NC_U32_E32  72, R_VSRC(72), 75

    R4_S_MOV_B32_LIT     25, 0xFFFF
%assign _db 0
%rep 8
    R4_GLOBAL_LOAD_B128  112, 72, 6, (_db * 64 + 0)
    R4_GLOBAL_LOAD_B128  116, 72, 6, (_db * 64 + 16)
    R4_S_WAIT_LOADCNT    0
    PACK_RNE_F16         (80 + _db * 4 + 0), 112, 113, 73
    PACK_RNE_F16         (80 + _db * 4 + 1), 114, 115, 73
    PACK_RNE_F16         (80 + _db * 4 + 2), 116, 117, 73
    PACK_RNE_F16         (80 + _db * 4 + 3), 118, 119, 73
%assign _db (_db + 1)
%endrep

    ; Compute own t_start -> s26
    R4_S_MOV_B32         26, R_IMM(0)
    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    .own_ts_done
    R4_S_MOV_B32_LIT     19, 2048
    R4_S_CMP_GE_U32      20, 19
    R4_S_CBRANCH_SCC0    .own_ts_done
    R4_S_MOV_B32_LIT     19, 2047
    R4_S_SUB_CO_U32      26, 20, 19
.own_ts_done:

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
    R4_S_MOV_B32_LIT     44, 0x64006400             ; {1024.0h, 1024.0h}
    R4_S_MOV_B32_LIT     45, 0xE480E480             ; {-1152.0h, -1152.0h}
    R4_S_MOV_B32_LIT     46, 0x05010500
    R4_S_MOV_B32_LIT     47, 0x05030502
    R4_S_MOV_B32_LIT     48, 0x80808080             ; i8 -> u8 (q + 128)

    R4_S_CMP_EQ_U32      40, R_IMM(0)
    R4_S_CBRANCH_SCC1    .fallback_path

    ; =========================================================================
    ; FAST 8-WAVE COOPERATIVE PATH
    ; =========================================================================
    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    .wg_ts_zero
    R4_S_MOV_B32_LIT     19, 2048
    R4_S_CMP_GE_U32      24, 19
    R4_S_CBRANCH_SCC0    .wg_ts_zero
    R4_S_MOV_B32_LIT     19, 2047
    R4_S_SUB_CO_U32      24, 24, 19
    R4_S_LSHR_B32        24, 24, R_IMM(4)
    R4_S_LSHL_B32        24, 24, R_IMM(4)
    R4_S_BRANCH          .wg_ts_done
.wg_ts_zero:
    R4_S_MOV_B32         24, R_IMM(0)
.wg_ts_done:

    R4_V_AND_B32_E32     112, R_IMM(16), 0
    R4_V_LSHRREV_B32_E32 112, R_IMM(4), 112
    R4_V_AND_B32_E32     113, R_IMM(7), 1
    R4_V_LSHLREV_B32_E32 114, R_IMM(8), 1

    R4_V_XOR_B32_E32     2, R_VSRC(112), 113
    R4_V_LSHLREV_B32_E32 2, R_IMM(4), 2
    R4_V_ADD_NC_U32_E32  2, R_VSRC(114), 2

    R4_V_OR_B32_E32      124, R_IMM(2), 112
    R4_V_XOR_B32_E32     124, R_VSRC(124), 113
    R4_V_LSHLREV_B32_E32 124, R_IMM(4), 124
    R4_V_ADD_NC_U32_E32  124, R_VSRC(114), 124

    R4_V_OR_B32_E32      125, R_IMM(4), 112
    R4_V_XOR_B32_E32     125, R_VSRC(125), 113
    R4_V_LSHLREV_B32_E32 125, R_IMM(4), 125
    R4_V_ADD_NC_U32_E32  125, R_VSRC(114), 125

    R4_V_OR_B32_E32      126, R_IMM(6), 112
    R4_V_XOR_B32_E32     126, R_VSRC(126), 113
    R4_V_LSHLREV_B32_E32 126, R_IMM(4), 126
    R4_V_ADD_NC_U32_E32  126, R_VSRC(114), 126

    R4_V_LSHLREV_B32_E32 3, R_IMM(11), 112
    R4_V_LSHLREV_B32_E32 113, R_IMM(1), 1
    R4_V_ADD_NC_U32_E32  3, R_VSRC(3), 113
    R4_V_MOV_B32_LIT     113, 4096
    R4_V_ADD_NC_U32_E32  3, R_VSRC(3), 113

    R4_V_LSHRREV_B32_E32 113, R_IMM(4), 0
    R4_V_AND_B32_E32     114, R_IMM(15), 0
    R4_V_LSHLREV_B32_E32 7, R_IMM(8), 113
    R4_V_LSHLREV_B32_E32 115, R_IMM(4), 114
    R4_V_ADD_NC_U32_E32  127, R_VSRC(7), 115
    R4_V_MOV_B32_LIT     115, 4096
    R4_V_ADD_NC_U32_E32  127, R_VSRC(127), 115
    R4_V_AND_B32_E32     113, R_IMM(7), 113
    R4_V_XOR_B32_E32     114, R_VSRC(114), 113
    R4_V_LSHLREV_B32_E32 114, R_IMM(4), 114
    R4_V_ADD_NC_U32_E32  7, R_VSRC(7), 114

.coop_loop:
    ; 1. ALL 256 threads load KV8 K_i8 (b64) + K_sc (u16) + overlapped V_i8 (b64) + V_sc (u16)
    R4_V_LSHRREV_B32_E32 112, R_IMM(4), 0
    R4_V_ADD_NC_U32_E32  112, 24, 112
    R4_V_CMP_GE_U32_E32  28, 112
    R4_S_MOV_B32         31, S_VCC_LO

    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    .coop_nowrap
    R4_V_AND_B32_E32     112, 27, 112
.coop_nowrap:
    R4_V_AND_B32_E32     113, R_IMM(15), 0
    R4_V_LSHLREV_B32_E32 117, R_IMM(2), 112         ; v117 = sc_vaddr (t_slot * 4)

    R4_V_LSHLREV_B32_E32 112, R_IMM(8), 112         ; t_slot * 256
    R4_V_LSHLREV_B32_E32 113, R_IMM(3), 113         ; col_t * 8
    R4_V_ADD_NC_U32_E32  116, R_VSRC(112), 113      ; v116 = q_vaddr

    R4_S_ADD_CO_U32      19, 24, R_IMM(15)
    R4_S_CMP_GE_U32      28, 19
    R4_S_CBRANCH_SCC0    .coop_load_part

    R4_GLOBAL_LOAD_B64   112, 116, 8,  0            ; K_i8 (8 B)
    R4_GLOBAL_LOAD_U16   114, 117, 12, 0            ; K_sc (2 B f16)
    R4_GLOBAL_LOAD_B64   120, 116, 10, 0            ; V_i8 (8 B, overlapped)
    R4_GLOBAL_LOAD_U16   122, 117, 42, 0            ; V_sc (2 B f16, overlapped)
    R4_S_BRANCH          .coop_k_store

.coop_load_part:
    R4_V_MOV_B32_E32     112, R_IMM(0)
    R4_V_MOV_B32_E32     113, R_IMM(0)
    R4_V_MOV_B32_E32     114, R_IMM(0)
    R4_V_MOV_B32_E32     120, R_IMM(0)
    R4_V_MOV_B32_E32     121, R_IMM(0)
    R4_V_MOV_B32_E32     122, R_IMM(0)
    R4_S_AND_SAVEEXEC_B32 32, 31
    R4_GLOBAL_LOAD_B64   112, 116, 8,  0
    R4_GLOBAL_LOAD_U16   114, 117, 12, 0
    R4_GLOBAL_LOAD_B64   120, 116, 10, 0
    R4_GLOBAL_LOAD_U16   122, 117, 42, 0
    R4_S_MOV_B32         S_EXEC_LO, 32

.coop_k_store:
    R4_S_WAIT_LOADCNT    2
    DEQUANT8_HINT8_TO_F16X2 112, 112, 113, 114, 78
    R4_DS_STORE_B128     7, 112, 0
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_S_CMP_GE_U32      20, 24
    R4_S_CBRANCH_SCC0    .coop_v_store
    R4_S_ADD_CO_U32      19, 24, R_IMM(15)
    R4_S_CMP_GE_U32      19, 26
    R4_S_CBRANCH_SCC0    .coop_v_store

    R4_DS_LOAD_B128      112, 2,   0
    R4_DS_LOAD_B128      116, 124, 0
    R4_S_WAIT_DSCNT      1
    R4_V_WMMA_F32_16X16X16_F16 72, R_VSRC(112), R_VSRC(80), R_IMM(0)
    R4_S_WAIT_DSCNT      0
    R4_V_WMMA_F32_16X16X16_F16 72, R_VSRC(116), R_VSRC(84), R_VSRC(72)

    R4_DS_LOAD_B128      112, 125, 0
    R4_DS_LOAD_B128      116, 126, 0
    R4_S_WAIT_DSCNT      1
    R4_V_WMMA_F32_16X16X16_F16 72, R_VSRC(112), R_VSRC(88), R_VSRC(72)
    R4_S_WAIT_DSCNT      0
    R4_V_WMMA_F32_16X16X16_F16 72, R_VSRC(116), R_VSRC(92), R_VSRC(72)

    R4_DS_LOAD_B128      112, 2,   128
    R4_DS_LOAD_B128      116, 124, 128
    R4_S_WAIT_DSCNT      1
    R4_V_WMMA_F32_16X16X16_F16 72, R_VSRC(112), R_VSRC(96), R_VSRC(72)
    R4_S_WAIT_DSCNT      0
    R4_V_WMMA_F32_16X16X16_F16 72, R_VSRC(116), R_VSRC(100), R_VSRC(72)

    R4_DS_LOAD_B128      112, 125, 128
    R4_DS_LOAD_B128      116, 126, 128
    R4_S_WAIT_DSCNT      1
    R4_V_WMMA_F32_16X16X16_F16 72, R_VSRC(112), R_VSRC(104), R_VSRC(72)
    R4_S_WAIT_DSCNT      0
    R4_V_WMMA_F32_16X16X16_F16 72, R_VSRC(116), R_VSRC(108), R_VSRC(72)

    R4_S_CMP_GE_U32      24, 26
    R4_S_CBRANCH_SCC0    .coop_mask
    R4_S_ADD_CO_U32      19, 24, R_IMM(15)
    R4_S_CMP_GE_U32      20, 19
    R4_S_CBRANCH_SCC1    .coop_softmax

.coop_mask:
    R4_V_AND_B32_E32     118, R_IMM(16), 0
    R4_V_LSHRREV_B32_E32 118, R_IMM(1), 118
    R4_V_ADD_NC_U32_E32  118, 24, 118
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

.coop_softmax:
    ONLINE_SOFTMAX_RESCALE .coop_skip_resc

.coop_v_store:
    R4_S_WAIT_LOADCNT    0
    DEQUANT8_HINT8_TO_F16X2 120, 120, 121, 122, 118
    R4_DS_STORE_B128     127, 120, 0
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_S_CMP_GE_U32      20, 24
    R4_S_CBRANCH_SCC0    .coop_next_blk
    R4_S_ADD_CO_U32      19, 24, R_IMM(15)
    R4_S_CMP_GE_U32      19, 26
    R4_S_CBRANCH_SCC0    .coop_next_blk

    WMMA_PV_PAIR_256     0, 1
    WMMA_PV_PAIR_256     2, 3
    WMMA_PV_PAIR_256     4, 5
    WMMA_PV_PAIR_256     6, 7

.coop_next_blk:
    R4_S_ADD_CO_U32      24, 24, R_IMM(16)
    R4_S_CMP_GE_U32      28, 24
    R4_S_CBRANCH_SCC1    .coop_loop

    R4_S_BARRIER
    R4_S_BRANCH          .epilogue

    ; =========================================================================
    ; BARRIER-FREE FALLBACK PATH
    ; =========================================================================
.fallback_path:
    R4_S_LSHR_B32        24, 26, R_IMM(4)
    R4_S_LSHL_B32        24, 24, R_IMM(4)
    R4_S_LSHL_B32        32, 17, R_IMM(11)
    R4_V_AND_B32_E32     112, R_IMM(16), 0
    R4_V_LSHRREV_B32_E32 112, R_IMM(4), 112

    R4_V_LSHLREV_B32_E32 2, R_IMM(7), 1
    R4_V_LSHLREV_B32_E32 113, R_IMM(4), 112
    R4_V_ADD_NC_U32_E32  2, R_VSRC(2), 113
    R4_V_ADD_NC_U32_E32  2, 32, 2

    R4_V_LSHLREV_B32_E32 3, R_IMM(10), 112
    R4_V_LSHLREV_B32_E32 113, R_IMM(1), 1
    R4_V_ADD_NC_U32_E32  3, R_VSRC(3), 113
    R4_V_ADD_NC_U32_E32  3, 32, 3

    R4_V_LSHLREV_B32_E32 7, R_IMM(3), 112

.fb_loop:
    R4_V_ADD_NC_U32_E32  124, 24, 1
    R4_V_CMP_LE_U32_E32  26, 124
    R4_S_MOV_B32         31, S_VCC_LO
    R4_V_CMP_GE_U32_E32  20, 124
    R4_S_AND_B32         28, S_VCC_LO, 31
    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    .fb_nowrap
    R4_V_AND_B32_E32     124, 27, 124
.fb_nowrap:
    R4_V_LSHLREV_B32_E32 125, R_IMM(2), 124         ; v125 = t_slot * 4 (sc_vaddr)
    R4_V_LSHLREV_B32_E32 124, R_IMM(8), 124
    R4_V_ADD_NC_U32_E32  124, R_VSRC(124), 7        ; v124 = t_slot * 256 + half * 8

    R4_V_MOV_B32_E32     126, R_IMM(0)
    R4_S_AND_SAVEEXEC_B32 31, 28
    R4_GLOBAL_LOAD_U16   126, 125, 12, 0            ; K_sc (2 B f16)
    R4_S_MOV_B32         S_EXEC_LO, 31
    R4_S_WAIT_LOADCNT    0

%assign _db 0
%rep 8
    R4_V_MOV_B32_E32     112, R_IMM(0)
    R4_V_MOV_B32_E32     113, R_IMM(0)
    R4_S_AND_SAVEEXEC_B32 31, 28
    R4_GLOBAL_LOAD_B64   112, 124, 8, (_db * 16)
    R4_S_MOV_B32         S_EXEC_LO, 31
    R4_S_WAIT_LOADCNT    0
    DEQUANT8_HINT8_TO_F16X2 112, 112, 113, 126, 122
%if _db == 0
    R4_V_WMMA_F32_16X16X16_F16 72, R_VSRC(112), R_VSRC(80 + _db * 4), R_IMM(0)
%else
    R4_V_WMMA_F32_16X16X16_F16 72, R_VSRC(112), R_VSRC(80 + _db * 4), R_VSRC(72)
%endif
%assign _db (_db + 1)
%endrep

    R4_S_CMP_GE_U32      24, 26
    R4_S_CBRANCH_SCC0    .fb_mask
    R4_S_ADD_CO_U32      19, 24, R_IMM(15)
    R4_S_CMP_GE_U32      20, 19
    R4_S_CBRANCH_SCC1    .fb_softmax
.fb_mask:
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

.fb_softmax:
    ONLINE_SOFTMAX_RESCALE .fb_skip_resc

    R4_V_MOV_B32_E32     126, R_IMM(0)
    R4_S_AND_SAVEEXEC_B32 31, 28
    R4_GLOBAL_LOAD_U16   126, 125, 42, 0            ; V_sc (2 B f16)
    R4_S_MOV_B32         S_EXEC_LO, 31
    R4_S_WAIT_LOADCNT    0

%assign _db 0
%rep 4
    R4_V_MOV_B32_E32     112, R_IMM(0)
    R4_V_MOV_B32_E32     113, R_IMM(0)
    R4_S_AND_SAVEEXEC_B32 31, 28
    R4_GLOBAL_LOAD_B64   112, 124, 10, (_db * 16)
    R4_S_MOV_B32         S_EXEC_LO, 31
    R4_S_WAIT_LOADCNT    0
    DEQUANT8_HINT8_TO_F16X2 112, 112, 113, 126, 122
    R4_DS_STORE_B128     2, 112, (_db * 32)
%assign _db (_db + 1)
%endrep
    R4_S_WAIT_DSCNT      0
    WMMA_PV_PAIR_128     0, 1, 0
    WMMA_PV_PAIR_128     2, 3, 2

%assign _db 0
%rep 4
    R4_V_MOV_B32_E32     112, R_IMM(0)
    R4_V_MOV_B32_E32     113, R_IMM(0)
    R4_S_AND_SAVEEXEC_B32 31, 28
    R4_GLOBAL_LOAD_B64   112, 124, 10, (64 + _db * 16)
    R4_S_MOV_B32         S_EXEC_LO, 31
    R4_S_WAIT_LOADCNT    0
    DEQUANT8_HINT8_TO_F16X2 112, 112, 113, 126, 122
    R4_DS_STORE_B128     2, 112, (_db * 32)
%assign _db (_db + 1)
%endrep
    R4_S_WAIT_DSCNT      0
    WMMA_PV_PAIR_128     4, 5, 0
    WMMA_PV_PAIR_128     6, 7, 2

    R4_S_ADD_CO_U32      24, 24, R_IMM(16)
    R4_S_CMP_GE_U32      20, 24
    R4_S_CBRANCH_SCC1    .fb_loop

    ; =========================================================================
    ; PARALLEL 8-WAVE EPILOGUE (4-head groups in private 2 KiB LDS/wave)
    ; Normalize O'/l * inv_sqrt_128 -> H_128 -> SplitMix64 sign XOR -> Gate -> Q8_1
    ; =========================================================================
.epilogue:
    R4_V_RCP_F32_E32     116, R_VSRC(6)
    R4_V_MUL_F32_LIT     116, 0x3DB504F3, 116       ; (1/l_run) * (1/sqrt(128))
    R4_V_MOV_B32_E32     117, R_VSRC(116)

%assign _r 8
%rep 32
    R4_V_DUAL_MUL_F32    _r, R_VSRC(116), _r, (_r + 1), R_VSRC(117), (_r + 1)
%assign _r (_r + 2)
%endrep

    R4_S_LSHL_B32        28, 17, R_IMM(11)          ; s28 = wave_id * 2048
    R4_V_AND_B32_E32     72, R_IMM(31), 0           ; v72 = lane (0..31)
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 72            ; v2  = lane * 4
    R4_V_LSHRREV_B32_E32 73, R_IMM(4), 72           ; v73 = half (0 or 1)
    R4_V_LSHRREV_B32_E32 74, R_IMM(2), 1            ; v74 = head group = col >> 2 (0..3)

    ; v118 = wave_id*2048 + (col & 3)*512 + half*32
    R4_V_AND_B32_E32     118, R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 118, R_IMM(9), 118
    R4_V_LSHLREV_B32_E32 119, R_IMM(5), 73
    R4_V_ADD_NC_U32_E32  118, R_VSRC(118), 119
    R4_V_ADD_NC_U32_E32  118, 28, 118

    ; Precompute H_128 lane butterfly sign masks in v[96:100] (Q in v[80:111] is dead)
    R4_V_LSHLREV_B32_E32 96, R_IMM(31), 72
    R4_V_AND_B32_E32     97, R_IMM(2), 72
    R4_V_LSHLREV_B32_E32 97, R_IMM(30), 97
    R4_V_AND_B32_E32     98, R_IMM(4), 72
    R4_V_LSHLREV_B32_E32 98, R_IMM(29), 98
    R4_V_AND_B32_E32     99, R_IMM(8), 72
    R4_V_LSHLREV_B32_E32 99, R_IMM(28), 99
    R4_V_AND_B32_E32     100, R_IMM(16), 72
    R4_V_LSHLREV_B32_E32 100, R_IMM(27), 100

    ; Precompute SplitMix64 sign XOR masks in v[102:105] (FAST8 H_128)
    R4_V_MOV_B32_LIT     102, 0xC331F555
    R4_V_LSHRREV_B32_E32 102, R_VSRC(72), 102
    R4_V_LSHLREV_B32_E32 102, R_IMM(31), 102
    R4_V_MOV_B32_LIT     103, 0xD9B5E8FE
    R4_V_LSHRREV_B32_E32 103, R_VSRC(72), 103
    R4_V_LSHLREV_B32_E32 103, R_IMM(31), 103
    R4_V_MOV_B32_LIT     104, 0x7D386C8A
    R4_V_LSHRREV_B32_E32 104, R_VSRC(72), 104
    R4_V_LSHLREV_B32_E32 104, R_IMM(31), 104
    R4_V_MOV_B32_LIT     105, 0xA4A9A903
    R4_V_LSHRREV_B32_E32 105, R_VSRC(72), 105
    R4_V_LSHLREV_B32_E32 105, R_IMM(31), 105

    R4_S_MOV_B32_LIT     30, 512
    R4_S_MOV_B32         24, 22                     ; running Gate_ptr
    R4_S_MOV_B32         25, 23
    R4_S_LSHL_B32        19, 18, R_IMM(4)           ; running h_abs = kvh * 16
    R4_S_MOV_B32         26, R_IMM(0)               ; g = 0..3 (4 head groups)

.epi_g_lp:
    ; Dump 4 full heads (4 x 512 B = 2048 B) into wave's private LDS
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

    R4_V_ADD_NC_U32_E32  7, 28, 2                   ; v7 = wave_id*2048 + lane*4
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

    R4_S_LSHL_B32        29, 19, R_IMM(7)           ; h_abs * 128
    R4_V_ADD_NC_U32_E32  6, 29, 72                  ; v6 = gid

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

    R4_V_ADD_NC_U32_E32  7, 30, 7                   ; LDS += 512
    R4_S_ADD_CO_U32      24, 24, 30                 ; Gate += 512
    R4_S_ADD_CO_CI_U32   25, 25, R_IMM(0)
    R4_S_ADD_CO_U32      19, 19, R_IMM(1)
    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_LT_U32      27, R_IMM(4)
    R4_S_CBRANCH_SCC1    .epi_h_lp

    R4_S_ADD_CO_U32      26, 26, R_IMM(1)
    R4_S_CMP_LT_U32      26, R_IMM(4)
    R4_S_CBRANCH_SCC1    .epi_g_lp

    R4_S_ENDPGM
