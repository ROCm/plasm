; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; muse_glimmer/kernels/k_gqa_gate_q8_kv8.asm
; Continuous-Batching Multi-Slot GQA SDPA (32 Q / 2 KV, HD=128) reading
; HINT8 / FAST8 H_128 8.125-bit KV8 (260 B/pos, symmetric signed i8 + 1 f16 scale/head)
; + SWA-2048 Ring / Global Full Causal + Inverse H_128 (+ optional SplitMix64 sign XOR)
; + Sigmoid Output Gate + inline Q8_1.
;
; Used on gfx1151 decode/verify path for max_pos < 512 when g_kv8 == 1
; (100% mechanically translatable to gfx1151 via arch/gfx1151/translate/build_kernels.sh).
; Reads 260 B/pos (vs 512 B/pos FP16):
;   - 4x coalesced 32B global_load_i8 for K_i8 and V_i8 (128 B each)
;   - Uniform 4B-aligned s_load_b32 for K_sc and V_sc (hits scalar K$, extracts kvh*16)
;   - 64-bit safe slot addressing (supports up to 16.5M context per slot)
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
;   +0x34: u32 fast8_signs  (1 = FAST8 sm64_fwht128; 0 = HINT8 pure H_128)
; Launch: block_x = 32, grid_x = B * 32 * 32, lds_bytes = 0
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "q8_1_inline.inc"
%include "mg_tp.inc"

%macro R4_S_MUL_HI_U32 3
    dd (0x96800000 | (((%1) & 0x7F) << 16) | (((%3) & 0xFF) << 8) | ((%2) & 0xFF))
%endmacro

RDNA4_KERNEL_DESC 256, 56, 0, 32, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=out_q8, s[6:7]=qkvg, s[8:9]=Kc, s[10:11]=Vc
    R4_S_LOAD_B128       12, 0, 32                  ; s[12:13]=row_meta, s14=is_swa, s15=slot_bytes
    R4_S_LOAD_B32        45, 0, 52                  ; s45 = fast8_signs
    R4_S_WAIT_KMCNT      0

    R4_S_LSHR_B32        16, 2, R_IMM(MG_L_QSH)     ; s16 = row = tgid >> 5
    R4_S_AND_B32         17, 2, R_IMM(MG_LNQ - 1)   ; s17 = h = tgid & 31
    R4_S_LSHR_B32        18, 17, R_IMM(4)           ; s18 = kvh = h >> 4 (0 or 1)

    ; Load {cur_pos (s20), slot_id (s21)} from row_meta + row * 8
    R4_S_LSHL_B32        19, 16, R_IMM(3)
    R4_S_ADD_CO_U32      12, 12, 19
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)
    R4_S_LOAD_B64        20, 12, 0                  ; s20 = cur_pos, s21 = slot_id
    R4_S_WAIT_KMCNT      0

    ; Offset out_q8 += row * 5120
    R4_S_MOV_B32_LIT     19, MG_L_ATTN_Q8_STRIDE
    R4_S_MUL_I32         19, 16, 19
    R4_S_ADD_CO_U32      4, 4, 19
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)

    ; Offset qkvg += row * 34816 + h * 512 -> Q'_ptr in s[6:7], Gate_ptr in s[22:23]
    R4_S_MOV_B32_LIT     19, MG_L_QKVG_STRIDE
    R4_S_MUL_I32         19, 16, 19
    R4_S_LSHL_B32        24, 17, R_IMM(9)
    R4_S_ADD_CO_U32      19, 19, 24
    R4_S_ADD_CO_U32      6, 6, 19
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_MOV_B32_LIT     19, MG_L_G_OFF
    R4_S_ADD_CO_U32      22, 6, 19
    R4_S_ADD_CO_CI_U32   23, 7, R_IMM(0)

    ; 64-bit slot offset: (s19, s26) = u64(slot_id) * u64(slot_bytes)
    R4_S_MUL_I32         19, 21, 15
    R4_S_MUL_HI_U32      26, 21, 15
    R4_S_ADD_CO_U32      8, 8, 19                   ; K_slot_base
    R4_S_ADD_CO_CI_U32   9, 9, 26
    R4_S_ADD_CO_U32      10, 10, 19                 ; V_slot_base
    R4_S_ADD_CO_CI_U32   11, 11, 26

    ; sc_base (s27) = (slot_bytes / 260) * 256 = mul_hi_u32(slot_bytes, 0x00FC0FC1) << 8
    R4_COLL_S_MUL_HI_U32_LIT 27, 15, 0x00FC0FC1
    R4_S_LSHL_B32        27, 27, R_IMM(8)

    ; 4B-aligned K_sc_base in s[32:33], V_sc_base in s[34:35] (shift by kvh*16 in s44)
    R4_S_ADD_CO_U32      32, 8, 27
    R4_S_ADD_CO_CI_U32   33, 9, R_IMM(0)
    R4_S_ADD_CO_U32      34, 10, 27
    R4_S_ADD_CO_CI_U32   35, 11, R_IMM(0)
    R4_S_LSHL_B32        44, 18, R_IMM(4)           ; s44 = kvh * 16 (0 or 16)

    ; K_q_base in s[8:9] += kvh * 128; V_q_base in s[10:11] += kvh * 128
    R4_S_LSHL_B32        26, 18, R_IMM(7)
    R4_S_ADD_CO_U32      8, 8, 26
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 26
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

    ; v1 = lane * 4 (F32 Q'/Gate offset); v0 = lane (i8 KV offset)
    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 0

    ; Load rotated Q'[row, h, l + {0,32,64,96}] -> v10..v13
    R4_GLOBAL_LOAD_B32   10, 1, 6, 0
    R4_GLOBAL_LOAD_B32   11, 1, 6, 128
    R4_GLOBAL_LOAD_B32   12, 1, 6, 256
    R4_GLOBAL_LOAD_B32   13, 1, 6, 384

    ; Compute t_start (s24) and t_end_incl = cur_pos (s20)
    R4_S_MOV_B32         24, R_IMM(0)
    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    .t_init_done
    R4_S_MOV_B32_LIT     19, 2048
    R4_S_CMP_GE_U32      20, 19
    R4_S_CBRANCH_SCC0    .t_init_done
    R4_S_MOV_B32_LIT     19, 2047
    R4_S_SUB_CO_U32      24, 20, 19
.t_init_done:

    R4_V_MOV_B32_E32     14, R_IMM(0)
    R4_V_MOV_B32_E32     15, R_IMM(0)
    R4_V_MOV_B32_E32     16, R_IMM(0)
    R4_V_MOV_B32_E32     17, R_IMM(0)
    R4_V_MOV_B32_LIT     18, 0xF1000000
    R4_V_MOV_B32_E32     19, R_IMM(0)
    R4_S_MOV_B32_LIT     25, 4095
    R4_S_WAIT_LOADCNT    0

.t_loop:
    R4_S_MOV_B32         26, 24
    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_wrap
    R4_S_AND_B32         26, 26, 25
.no_wrap:
    ; q_off = cache_slot << 8; sc_off = cache_slot << 2
    R4_S_LSHL_B32        27, 26, R_IMM(8)
    R4_S_LSHL_B32        26, 26, R_IMM(2)

    R4_S_ADD_CO_U32      28, 8, 27                  ; K_q_ptr
    R4_S_ADD_CO_CI_U32   29, 9, R_IMM(0)
    R4_S_ADD_CO_U32      30, 10, 27                 ; V_q_ptr
    R4_S_ADD_CO_CI_U32   31, 11, R_IMM(0)

    R4_S_ADD_CO_U32      36, 32, 26                 ; K_sc_ptr (4B aligned)
    R4_S_ADD_CO_CI_U32   37, 33, R_IMM(0)
    R4_S_ADD_CO_U32      38, 34, 26                 ; V_sc_ptr (4B aligned)
    R4_S_ADD_CO_CI_U32   39, 35, R_IMM(0)

    ; Uniform K_sc and V_sc scalar loads (4 B each, {kvh0_f16, kvh1_f16})
    R4_S_LOAD_B32        40, 36, 0                  ; s40 = K_sc pair
    R4_S_LOAD_B32        42, 38, 0                  ; s42 = V_sc pair

    ; Coalesced 32B I8 loads of K_i8[0..3] and V_i8[0..3]
    R4_GLOBAL_LOAD_I8    2, 0, 28, 0
    R4_GLOBAL_LOAD_I8    3, 0, 28, 32
    R4_GLOBAL_LOAD_I8    4, 0, 28, 64
    R4_GLOBAL_LOAD_I8    5, 0, 28, 96
    R4_GLOBAL_LOAD_I8    6, 0, 30, 0
    R4_GLOBAL_LOAD_I8    7, 0, 30, 32
    R4_GLOBAL_LOAD_I8    8, 0, 30, 64
    R4_GLOBAL_LOAD_I8    9, 0, 30, 96
    R4_S_WAIT_KMCNT      0
    R4_S_WAIT_LOADCNT    0

    ; Unpack 1 f16 scale for K (s_k -> v24)
    R4_S_LSHR_B32        27, 40, 44
    R4_V_CVT_F32_F16_E32 24, 27

    ; dot = sum(Q' * K_i8) * scale_k * (1/sqrt(128))
    R4_V_CVT_F32_I32_E32 2, R_VSRC(2)
    R4_V_CVT_F32_I32_E32 3, R_VSRC(3)
    R4_V_CVT_F32_I32_E32 4, R_VSRC(4)
    R4_V_CVT_F32_I32_E32 5, R_VSRC(5)
    R4_V_MUL_F32_E32     20, R_VSRC(10), 2
    R4_V_FMAC_F32_E32    20, R_VSRC(11), 3
    R4_V_FMAC_F32_E32    20, R_VSRC(12), 4
    R4_V_FMAC_F32_E32    20, R_VSRC(13), 5
    R4_WAVE32_SUM_F32    20, 21
    R4_V_READFIRSTLANE_B32 27, 20
    R4_V_MOV_B32_E32     20, 27
    R4_V_MUL_F32_E32     20, R_VSRC(20), 24
    R4_V_MUL_F32_LIT     20, 0x3DB504F3, 20

    ; Online softmax
    R4_V_MAX_NUM_F32_E32 21, R_VSRC(18), 20
    R4_V_SUB_F32_E32     22, R_VSRC(18), 21
    R4_V_MUL_F32_LIT     22, 0x3FB8AA3B, 22
    R4_V_EXP_F32_E32     22, R_VSRC(22)             ; alpha
    R4_V_SUB_F32_E32     23, R_VSRC(20), 21
    R4_V_MUL_F32_LIT     23, 0x3FB8AA3B, 23
    R4_V_EXP_F32_E32     23, R_VSRC(23)             ; p
    R4_V_MUL_F32_E32     19, R_VSRC(19), 22
    R4_V_ADD_F32_E32     19, R_VSRC(19), 23
    R4_V_MOV_B32_E32     18, R_VSRC(21)

    ; Unpack 1 f16 scale for V (s_v -> v24); p_eff = p * s_v -> v23
    R4_S_LSHR_B32        27, 42, 44
    R4_V_CVT_F32_F16_E32 24, 27
    R4_V_MUL_F32_E32     23, R_VSRC(23), 24

    ; O'[0..3] = O'[0..3] * alpha + p_eff * V_i8[0..3]
    R4_V_CVT_F32_I32_E32 6, R_VSRC(6)
    R4_V_CVT_F32_I32_E32 7, R_VSRC(7)
    R4_V_CVT_F32_I32_E32 8, R_VSRC(8)
    R4_V_CVT_F32_I32_E32 9, R_VSRC(9)
    R4_V_MUL_F32_E32     14, R_VSRC(14), 22
    R4_V_FMAC_F32_E32    14, R_VSRC(23), 6
    R4_V_MUL_F32_E32     15, R_VSRC(15), 22
    R4_V_FMAC_F32_E32    15, R_VSRC(23), 7
    R4_V_MUL_F32_E32     16, R_VSRC(16), 22
    R4_V_FMAC_F32_E32    16, R_VSRC(23), 8
    R4_V_MUL_F32_E32     17, R_VSRC(17), 22
    R4_V_FMAC_F32_E32    17, R_VSRC(23), 9

    R4_S_ADD_CO_U32      24, 24, R_IMM(1)
    R4_S_CMP_GE_U32      20, 24
    R4_S_CBRANCH_SCC1    .t_loop

    ; Issue Gate loads early to overlap with inverse H_128
    R4_GLOBAL_LOAD_B32   2, 1, 22, 0
    R4_GLOBAL_LOAD_B32   3, 1, 22, 128
    R4_GLOBAL_LOAD_B32   4, 1, 22, 256
    R4_GLOBAL_LOAD_B32   5, 1, 22, 384

    ; Normalize O' by (1 / l) * (1 / sqrt(128))
    R4_V_RCP_F32_E32     19, R_VSRC(19)
    R4_V_MUL_F32_LIT     19, 0x3DB504F3, 19
    R4_V_MUL_F32_E32     14, R_VSRC(14), 19
    R4_V_MUL_F32_E32     15, R_VSRC(15), 19
    R4_V_MUL_F32_E32     16, R_VSRC(16), 19
    R4_V_MUL_F32_E32     17, R_VSRC(17), 19

    ; Inverse H_128 on v14..v17 (d = lane + {0, 32, 64, 96}): b0..b4 in-wave, b5..b6 local
    ; (v10..v13 Q' is dead; use v10..v13, v20..v31 as temps)
    R4_V_LSHLREV_B32_E32 25, R_IMM(31), 0           ; b0 sign
    R4_V_AND_B32_E32     26, R_IMM(2), 0
    R4_V_LSHLREV_B32_E32 26, R_IMM(30), 26          ; b1 sign
    R4_V_AND_B32_E32     27, R_IMM(4), 0
    R4_V_LSHLREV_B32_E32 27, R_IMM(29), 27          ; b2 sign
    R4_V_AND_B32_E32     28, R_IMM(8), 0
    R4_V_LSHLREV_B32_E32 28, R_IMM(28), 28          ; b3 sign
    R4_V_AND_B32_E32     29, R_IMM(16), 0
    R4_V_LSHLREV_B32_E32 29, R_IMM(27), 29          ; b4 sign
    R4_V_XOR_B32_E32     30, R_IMM(16), 0
    R4_V_LSHLREV_B32_E32 30, R_IMM(2), 30           ; (lane ^ 16) * 4

    ; b0 (stride 1, DPP 0x00B1)
    R4_V_XOR_B32_E32     20, R_VSRC(25), 14
    R4_V_ADD_F32_DPP     14, 14, 20, 0x00B1
    R4_V_XOR_B32_E32     20, R_VSRC(25), 15
    R4_V_ADD_F32_DPP     15, 15, 20, 0x00B1
    R4_V_XOR_B32_E32     20, R_VSRC(25), 16
    R4_V_ADD_F32_DPP     16, 16, 20, 0x00B1
    R4_V_XOR_B32_E32     20, R_VSRC(25), 17
    R4_V_ADD_F32_DPP     17, 17, 20, 0x00B1

    ; b1 (stride 2, DPP 0x004E)
    R4_V_XOR_B32_E32     20, R_VSRC(26), 14
    R4_V_ADD_F32_DPP     14, 14, 20, 0x004E
    R4_V_XOR_B32_E32     20, R_VSRC(26), 15
    R4_V_ADD_F32_DPP     15, 15, 20, 0x004E
    R4_V_XOR_B32_E32     20, R_VSRC(26), 16
    R4_V_ADD_F32_DPP     16, 16, 20, 0x004E
    R4_V_XOR_B32_E32     20, R_VSRC(26), 17
    R4_V_ADD_F32_DPP     17, 17, 20, 0x004E

    ; b2 (stride 4, DPP 0x0164)
    R4_V_XOR_B32_E32     20, R_VSRC(27), 14
    R4_V_ADD_F32_DPP     14, 14, 20, 0x0164
    R4_V_XOR_B32_E32     20, R_VSRC(27), 15
    R4_V_ADD_F32_DPP     15, 15, 20, 0x0164
    R4_V_XOR_B32_E32     20, R_VSRC(27), 16
    R4_V_ADD_F32_DPP     16, 16, 20, 0x0164
    R4_V_XOR_B32_E32     20, R_VSRC(27), 17
    R4_V_ADD_F32_DPP     17, 17, 20, 0x0164

    ; b3 (stride 8, DPP 0x0168)
    R4_V_XOR_B32_E32     20, R_VSRC(28), 14
    R4_V_ADD_F32_DPP     14, 14, 20, 0x0168
    R4_V_XOR_B32_E32     20, R_VSRC(28), 15
    R4_V_ADD_F32_DPP     15, 15, 20, 0x0168
    R4_V_XOR_B32_E32     20, R_VSRC(28), 16
    R4_V_ADD_F32_DPP     16, 16, 20, 0x0168
    R4_V_XOR_B32_E32     20, R_VSRC(28), 17
    R4_V_ADD_F32_DPP     17, 17, 20, 0x0168

    ; b4 (stride 16, ds_bpermute v30)
    R4_DS_BPERMUTE_B32   10, 30, 14
    R4_DS_BPERMUTE_B32   11, 30, 15
    R4_DS_BPERMUTE_B32   12, 30, 16
    R4_DS_BPERMUTE_B32   13, 30, 17
    R4_S_WAIT_DSCNT      0
    R4_V_XOR_B32_E32     20, R_VSRC(29), 14
    R4_V_ADD_F32_E32     14, R_VSRC(10), 20
    R4_V_XOR_B32_E32     20, R_VSRC(29), 15
    R4_V_ADD_F32_E32     15, R_VSRC(11), 20
    R4_V_XOR_B32_E32     20, R_VSRC(29), 16
    R4_V_ADD_F32_E32     16, R_VSRC(12), 20
    R4_V_XOR_B32_E32     20, R_VSRC(29), 17
    R4_V_ADD_F32_E32     17, R_VSRC(13), 20

    ; b5 (stride 32, local (14,15) and (16,17))
    R4_V_ADD_F32_E32     10, R_VSRC(14), 15
    R4_V_SUB_F32_E32     11, R_VSRC(14), 15
    R4_V_ADD_F32_E32     12, R_VSRC(16), 17
    R4_V_SUB_F32_E32     13, R_VSRC(16), 17

    ; b6 (stride 64, local (10,12) and (11,13))
    R4_V_ADD_F32_E32     14, R_VSRC(10), 12
    R4_V_ADD_F32_E32     15, R_VSRC(11), 13
    R4_V_SUB_F32_E32     16, R_VSRC(10), 12
    R4_V_SUB_F32_E32     17, R_VSRC(11), 13

    ; Optional SplitMix64 sign XOR (fast8_signs != 0)
    R4_S_CMP_EQ_U32      45, R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_sm64_signs
    R4_V_MOV_B32_LIT     20, 0xC331F555             ; M0
    R4_V_LSHRREV_B32_E32 20, R_VSRC(0), 20
    R4_V_LSHLREV_B32_E32 20, R_IMM(31), 20
    R4_V_XOR_B32_E32     14, R_VSRC(20), 14

    R4_V_MOV_B32_LIT     20, 0xD9B5E8FE             ; M1
    R4_V_LSHRREV_B32_E32 20, R_VSRC(0), 20
    R4_V_LSHLREV_B32_E32 20, R_IMM(31), 20
    R4_V_XOR_B32_E32     15, R_VSRC(20), 15

    R4_V_MOV_B32_LIT     20, 0x7D386C8A             ; M2
    R4_V_LSHRREV_B32_E32 20, R_VSRC(0), 20
    R4_V_LSHLREV_B32_E32 20, R_IMM(31), 20
    R4_V_XOR_B32_E32     16, R_VSRC(20), 16

    R4_V_MOV_B32_LIT     20, 0xA4A9A903             ; M3
    R4_V_LSHRREV_B32_E32 20, R_VSRC(0), 20
    R4_V_LSHLREV_B32_E32 20, R_IMM(31), 20
    R4_V_XOR_B32_E32     17, R_VSRC(20), 17
.no_sm64_signs:

    R4_S_WAIT_LOADCNT    0

    R4_S_LSHL_B32        19, 17, R_IMM(7)           ; h * 128
    R4_V_ADD_NC_U32_E32  6, 19, 0                   ; v6 = gid = h*128 + lane

%macro GATE_QUANT_J 2
    R4_V_MUL_F32_LIT     %2, 0xBFB8AA3B, %2
    R4_V_EXP_F32_E32     %2, R_VSRC(%2)
    R4_V_ADD_F32_E32     %2, R_F1, %2
    R4_V_RCP_F32_E32     %2, R_VSRC(%2)
    R4_V_MUL_F32_E32     %1, R_VSRC(%1), %2
    WAVE32_QUANT_Q8_1    %1, 6, 4, 20, 24
    R4_V_ADD_NC_U32_E32  6, R_IMM(32), 6
%endmacro

    GATE_QUANT_J         14, 2
    GATE_QUANT_J         15, 3
    GATE_QUANT_J         16, 4
    GATE_QUANT_J         17, 5

    R4_S_ENDPGM
