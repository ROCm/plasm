; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; muse_glimmer/kernels/k_qk_norm_rope_kv_kv8.asm
; Per-head QK-RMSNorm (HD=128, eps=1e-5) + conditional NORM RoPE (SWA only)
; + HINT8 / FAST8 H_128 8.125-bit KV8 Transform & Multi-Slot Store.
;
; HINT8 / FAST8 H_128 8.125-bit KV8 layout (slot_bytes = n_pos * 260, 2 KV heads):
;   q_i8  [0 .. n_pos*256-1]: 256 B/pos, 128 B/head, signed int8 [-127, 127]
;   sc_f16 [n_pos*256 .. n_pos*260-1]: 4 B/pos, 2 B/head, 1 f16 scale/head
; Transform & quant per 128-dim head (Q, K, V rotated; Gate untouched):
;   fast8_signs != 0 (FP16 WMMA): XOR SplitMix64 seed=0 signs before H_128
;     (M0=0xC331F555, M1=0xD9B5E8FE, M2=0x7D386C8A, M3=0xA4A9A903)
;   fast8_signs == 0 (--wmma-i8): pure normalized H_128 (inv_sqrt_128 = 0x3DB504F3)
;   scale_f16 = f16(max|x'| / 127.0f), q_i8 = clamp(rndne(x' / f32(scale_f16)), -127, 127)
;
; 1 Wave32 (32 lanes, 0 LDS, 0 barriers) per (row, h):
;   - 64-bit safe slot addressing (supports up to 16.5M context per slot)
;   - 100% batch-invariant & 100% mechanically translatable to gfx1151.
;
; Kernarg (68B):
;   +0x00: u64 qkvg         (float[B, 8704], stride 34816 B)
;   +0x08: u64 K_cache      (kv8[MAX_SLOTS, slot_bytes])
;   +0x10: u64 V_cache      (kv8[MAX_SLOTS, slot_bytes])
;   +0x18: u64 q_norm       (float[128])
;   +0x20: u64 k_norm       (float[128])
;   +0x28: u64 rope_freq    (float[64] = 500000^(-2i/128) / (2*pi))
;   +0x30: u64 row_meta     ({u32 pos, u32 slot}[B])
;   +0x38: u32 is_swa       (1 = RoPE & cache_slot = pos & 4095; 0 = NoPE & linear)
;   +0x3C: u32 slot_bytes   (n_pos * 260: MG_SWA_SLOT_BYTES_KV8 or MG_FULL_SLOT_BYTES_KV8)
;   +0x40: u32 fast8_signs  (1 = FAST8 sm64_fwht128 for FP16 WMMA; 0 = HINT8 pure H_128 for INT8 WMMA)
; Launch: block_x = 32, grid_x = B * 64 * 32, lds_bytes = 0
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "mg_tp.inc"

%macro R4_S_MUL_HI_U32 3
    dd (0x96800000 | (((%1) & 0x7F) << 16) | (((%3) & 0xFF) << 8) | ((%2) & 0xFF))
%endmacro

%macro R4_V_CVT_F16_F32_E32 2
    dd (0x7E001400 | (((%1) & 0xFF) << 17) | ((%2) & 0x1FF))
%endmacro

%macro R4_V_MAX_NUM_F32_DPP 4
    dd (0x2C0000FA | (((%1) & 0xFF) << 17) | (((%3) & 0xFF) << 9))
    dd (0xFF000000 | (((%4) & 0xFFFF) << 8) | ((%2) & 0xFF))
%endmacro

%macro R4_GLOBAL_STORE_B16 4        ; vaddr, vdata, saddr, offset
    dd (0xEE064000 | ((%3) & 0x7F))
    dd (((%2) & 0xFF) << 23)
    dd ((((%4) & 0xFFFFFF) << 8) | ((%1) & 0xFF))
%endmacro

; Apply SplitMix64 seed=0 sign XOR on (xa, xb, xc, xd) where:
;   xa = d=2*lane, xb = d=2*lane+1, xc = d=2*lane+64, xd = d=2*lane+65.
; Clobbers v16..v20.
%macro SM64_SIGN_XOR_PAIR4 4        ; xa, xb, xc, xd
    R4_V_AND_B32_E32     16, R_IMM(15), 0           ; lane & 15
    R4_V_LSHLREV_B32_E32 16, R_IMM(1), 16           ; v16 = bit = (lane & 15) * 2
    R4_V_CMP_GT_U32_E32  R_IMM(16), 0               ; vcc = (lane < 16)

    ; M0 (lanes 0..15) / M1 (lanes 16..31) for d=0..63
    R4_V_MOV_B32_LIT     17, 0xC331F555             ; M0
    R4_V_MOV_B32_LIT     18, 0xD9B5E8FE             ; M1
    R4_V_CNDMASK_B32_E32 17, R_VSRC(18), 17         ; v17 = M01
    R4_V_LSHRREV_B32_E32 18, R_VSRC(16), 17         ; M01 >> bit
    R4_V_LSHLREV_B32_E32 19, R_IMM(31), 18          ; sign(xa)
    R4_V_XOR_B32_E32     %1, R_VSRC(19), %1
    R4_V_LSHRREV_B32_E32 18, R_IMM(1), 18
    R4_V_LSHLREV_B32_E32 19, R_IMM(31), 18          ; sign(xb)
    R4_V_XOR_B32_E32     %2, R_VSRC(19), %2

    ; M2 (lanes 0..15) / M3 (lanes 16..31) for d=64..127
    R4_V_MOV_B32_LIT     17, 0x7D386C8A             ; M2
    R4_V_MOV_B32_LIT     18, 0xA4A9A903             ; M3
    R4_V_CNDMASK_B32_E32 17, R_VSRC(18), 17         ; v17 = M23
    R4_V_LSHRREV_B32_E32 18, R_VSRC(16), 17         ; M23 >> bit
    R4_V_LSHLREV_B32_E32 19, R_IMM(31), 18          ; sign(xc)
    R4_V_XOR_B32_E32     %3, R_VSRC(19), %3
    R4_V_LSHRREV_B32_E32 18, R_IMM(1), 18
    R4_V_LSHLREV_B32_E32 19, R_IMM(31), 18          ; sign(xd)
    R4_V_XOR_B32_E32     %4, R_VSRC(19), %4
%endmacro

; Register-only Wave32 normalized H_128 on (xa, xb, xc, xd):
;   xa = d=2*lane, xb = d=2*lane+1, xc = d=2*lane+64, xd = d=2*lane+65.
; Uses v3=(lane^16)*4 and butterfly sign masks v24..v28 (l0..l4). Clobbers v16..v20.
%macro WAVE32_FWHT128_PAIR4 4       ; xa, xb, xc, xd
    ; Stage b0 (stride 1): local (xa, xb) and (xc, xd)
    R4_V_ADD_F32_E32     16, R_VSRC(%1), %2
    R4_V_SUB_F32_E32     17, R_VSRC(%1), %2
    R4_V_MOV_B32_E32     %1, R_VSRC(16)
    R4_V_MOV_B32_E32     %2, R_VSRC(17)
    R4_V_ADD_F32_E32     16, R_VSRC(%3), %4
    R4_V_SUB_F32_E32     17, R_VSRC(%3), %4
    R4_V_MOV_B32_E32     %3, R_VSRC(16)
    R4_V_MOV_B32_E32     %4, R_VSRC(17)

    ; Stage b6 (stride 64): local (xa, xc) and (xb, xd)
    R4_V_ADD_F32_E32     16, R_VSRC(%1), %3
    R4_V_SUB_F32_E32     17, R_VSRC(%1), %3
    R4_V_MOV_B32_E32     %1, R_VSRC(16)
    R4_V_MOV_B32_E32     %3, R_VSRC(17)
    R4_V_ADD_F32_E32     16, R_VSRC(%2), %4
    R4_V_SUB_F32_E32     17, R_VSRC(%2), %4
    R4_V_MOV_B32_E32     %2, R_VSRC(16)
    R4_V_MOV_B32_E32     %4, R_VSRC(17)

    ; Stage b1 (stride 2 = l0, DPP 0x00B1, sign v24)
    R4_V_XOR_B32_E32     16, R_VSRC(24), %1
    R4_V_ADD_F32_DPP     %1, %1, 16, 0x00B1
    R4_V_XOR_B32_E32     16, R_VSRC(24), %2
    R4_V_ADD_F32_DPP     %2, %2, 16, 0x00B1
    R4_V_XOR_B32_E32     16, R_VSRC(24), %3
    R4_V_ADD_F32_DPP     %3, %3, 16, 0x00B1
    R4_V_XOR_B32_E32     16, R_VSRC(24), %4
    R4_V_ADD_F32_DPP     %4, %4, 16, 0x00B1

    ; Stage b2 (stride 4 = l1, DPP 0x004E, sign v25)
    R4_V_XOR_B32_E32     16, R_VSRC(25), %1
    R4_V_ADD_F32_DPP     %1, %1, 16, 0x004E
    R4_V_XOR_B32_E32     16, R_VSRC(25), %2
    R4_V_ADD_F32_DPP     %2, %2, 16, 0x004E
    R4_V_XOR_B32_E32     16, R_VSRC(25), %3
    R4_V_ADD_F32_DPP     %3, %3, 16, 0x004E
    R4_V_XOR_B32_E32     16, R_VSRC(25), %4
    R4_V_ADD_F32_DPP     %4, %4, 16, 0x004E

    ; Stage b3 (stride 8 = l2, DPP 0x0164, sign v26)
    R4_V_XOR_B32_E32     16, R_VSRC(26), %1
    R4_V_ADD_F32_DPP     %1, %1, 16, 0x0164
    R4_V_XOR_B32_E32     16, R_VSRC(26), %2
    R4_V_ADD_F32_DPP     %2, %2, 16, 0x0164
    R4_V_XOR_B32_E32     16, R_VSRC(26), %3
    R4_V_ADD_F32_DPP     %3, %3, 16, 0x0164
    R4_V_XOR_B32_E32     16, R_VSRC(26), %4
    R4_V_ADD_F32_DPP     %4, %4, 16, 0x0164

    ; Stage b4 (stride 16 = l3, DPP 0x0168, sign v27)
    R4_V_XOR_B32_E32     16, R_VSRC(27), %1
    R4_V_ADD_F32_DPP     %1, %1, 16, 0x0168
    R4_V_XOR_B32_E32     16, R_VSRC(27), %2
    R4_V_ADD_F32_DPP     %2, %2, 16, 0x0168
    R4_V_XOR_B32_E32     16, R_VSRC(27), %3
    R4_V_ADD_F32_DPP     %3, %3, 16, 0x0168
    R4_V_XOR_B32_E32     16, R_VSRC(27), %4
    R4_V_ADD_F32_DPP     %4, %4, 16, 0x0168

    ; Stage b5 (stride 32 = l4, ds_bpermute v3, sign v28)
    R4_DS_BPERMUTE_B32   16, 3, %1
    R4_DS_BPERMUTE_B32   17, 3, %2
    R4_DS_BPERMUTE_B32   18, 3, %3
    R4_DS_BPERMUTE_B32   19, 3, %4
    R4_S_WAIT_DSCNT      0
    R4_V_XOR_B32_E32     20, R_VSRC(28), %1
    R4_V_ADD_F32_E32     %1, R_VSRC(16), 20
    R4_V_XOR_B32_E32     20, R_VSRC(28), %2
    R4_V_ADD_F32_E32     %2, R_VSRC(17), 20
    R4_V_XOR_B32_E32     20, R_VSRC(28), %3
    R4_V_ADD_F32_E32     %3, R_VSRC(18), 20
    R4_V_XOR_B32_E32     20, R_VSRC(28), %4
    R4_V_ADD_F32_E32     %4, R_VSRC(19), 20

    ; Normalize by 1/sqrt(128) = 0x3DB504F3
    R4_V_MUL_F32_LIT     %1, 0x3DB504F3, %1
    R4_V_MUL_F32_LIT     %2, 0x3DB504F3, %2
    R4_V_MUL_F32_LIT     %3, 0x3DB504F3, %3
    R4_V_MUL_F32_LIT     %4, 0x3DB504F3, %4
%endmacro

; Symmetric int8 [-127, 127] quantization of a 128-dim head (xa, xb, xc, xd) ->
;   v_dw0_out (lanes 0..15) = q_i8[0..63]
;   v_dw1_out (lanes 0..15) = q_i8[64..127]
;   v_sc_out  (all lanes, lo16) = f16(amax / 127.0f)
; Uses v3=(lane^16)*4, s41=0x7FFFFFFF, s42=+127.0f, s43=-127.0f, s44=0xFF.
; Clobbers v16..v23.
%macro QUANT_HEAD128_HINT8 7        ; xa, xb, xc, xd, v_dw0_out, v_dw1_out, v_sc_out
    R4_V_AND_B32_E32     16, 41, %1
    R4_V_AND_B32_E32     17, 41, %2
    R4_V_MAX_NUM_F32_E32 16, R_VSRC(16), 17
    R4_V_AND_B32_E32     17, 41, %3
    R4_V_MAX_NUM_F32_E32 16, R_VSRC(16), 17
    R4_V_AND_B32_E32     17, 41, %4
    R4_V_MAX_NUM_F32_E32 16, R_VSRC(16), 17

    R4_V_MAX_NUM_F32_DPP 16, 16, 16, 0x00B1
    R4_V_MAX_NUM_F32_DPP 16, 16, 16, 0x004E
    R4_V_MAX_NUM_F32_DPP 16, 16, 16, 0x0164
    R4_V_MAX_NUM_F32_DPP 16, 16, 16, 0x0168
    R4_DS_BPERMUTE_B32   17, 3, 16
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 16, R_VSRC(16), 17         ; v16 = amax

    ; scale_f16 = f16(amax / 127.0f); s_q = f32(scale_f16); inv_s = (s_q > 0) ? 1/s_q : 0
    R4_V_MUL_F32_LIT     17, 0x3C010204, 16         ; amax / 127.0f
    R4_V_CVT_F16_F32_E32 %7, R_VSRC(17)             ; scale_f16 (lo16)
    R4_V_CVT_F32_F16_E32 17, R_VSRC(%7)             ; s_q = f32(scale_f16)
    R4_V_RCP_F32_E32     18, R_VSRC(17)
    R4_V_CMP_LT_F32_E32  R_IMM(0), 17
    R4_V_CNDMASK_B32_E32 18, R_IMM(0), 18           ; v18 = inv_s

    ; Quantize (xa, xb) -> u16 pair in v20
    R4_V_MUL_F32_E32     19, R_VSRC(%1), 18
    R4_V_RNDNE_F32_E32   19, R_VSRC(19)
    R4_V_MIN_NUM_F32_E32 19, 42, 19
    R4_V_MAX_NUM_F32_E32 19, 43, 19
    R4_V_CVT_I32_F32_E32 20, R_VSRC(19)
    R4_V_AND_B32_E32     20, 44, 20

    R4_V_MUL_F32_E32     19, R_VSRC(%2), 18
    R4_V_RNDNE_F32_E32   19, R_VSRC(19)
    R4_V_MIN_NUM_F32_E32 19, 42, 19
    R4_V_MAX_NUM_F32_E32 19, 43, 19
    R4_V_CVT_I32_F32_E32 21, R_VSRC(19)
    R4_V_AND_B32_E32     21, 44, 21
    R4_V_LSHLREV_B32_E32 21, R_IMM(8), 21
    R4_V_OR_B32_E32      20, R_VSRC(20), 21

    ; Quantize (xc, xd) -> u16 pair in v21
    R4_V_MUL_F32_E32     19, R_VSRC(%3), 18
    R4_V_RNDNE_F32_E32   19, R_VSRC(19)
    R4_V_MIN_NUM_F32_E32 19, 42, 19
    R4_V_MAX_NUM_F32_E32 19, 43, 19
    R4_V_CVT_I32_F32_E32 21, R_VSRC(19)
    R4_V_AND_B32_E32     21, 44, 21

    R4_V_MUL_F32_E32     19, R_VSRC(%4), 18
    R4_V_RNDNE_F32_E32   19, R_VSRC(19)
    R4_V_MIN_NUM_F32_E32 19, 42, 19
    R4_V_MAX_NUM_F32_E32 19, 43, 19
    R4_V_CVT_I32_F32_E32 17, R_VSRC(19)
    R4_V_AND_B32_E32     17, 44, 17
    R4_V_LSHLREV_B32_E32 17, R_IMM(8), 17
    R4_V_OR_B32_E32      21, R_VSRC(21), 17

    ; Pack lanes 2*l and 2*l+1 into 32-bit dwords in lanes 0..15
    R4_V_AND_B32_E32     22, R_IMM(15), 0
    R4_V_LSHLREV_B32_E32 22, R_IMM(3), 22           ; (lane & 15) * 8
    R4_V_ADD_NC_U32_E32  23, R_IMM(4), 22           ; (lane & 15) * 8 + 4
    R4_DS_BPERMUTE_B32   16, 22, 20
    R4_DS_BPERMUTE_B32   17, 23, 20
    R4_DS_BPERMUTE_B32   18, 22, 21
    R4_DS_BPERMUTE_B32   19, 23, 21
    R4_S_WAIT_DSCNT      0
    R4_V_LSHLREV_B32_E32 17, R_IMM(16), 17
    R4_V_OR_B32_E32      %5, R_VSRC(16), 17
    R4_V_LSHLREV_B32_E32 19, R_IMM(16), 19
    R4_V_OR_B32_E32      %6, R_VSRC(18), 19
%endmacro

RDNA4_KERNEL_DESC 256, 68, 0, 32, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid
    R4_S_LSHR_B32        24, 2, R_IMM(MG_L_QKR_SH)  ; s24 = row = tgid >> 6
    R4_S_AND_B32         2, 2, R_IMM((1 << MG_L_QKR_SH) - 1) ; s2 = h = tgid & 63
    R4_S_CMP_LT_U32      2, R_IMM(MG_LNQ + MG_LNKV)
    R4_S_CBRANCH_SCC1    .h_ok
    R4_S_ENDPGM
.h_ok:
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=qkvg, s[6:7]=Kc, s[8:9]=Vc, s[10:11]=q_norm
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=k_norm, s[14:15]=rope_freq, s[16:17]=row_meta, s18=is_swa, s19=slot_bytes
    R4_S_LOAD_B32        40, 0, 64                  ; s40 = fast8_signs
    R4_S_WAIT_KMCNT      0

    ; Load {cur_pos (s20), slot_id (s21)} from row_meta + row * 8
    R4_S_LSHL_B32        25, 24, R_IMM(3)
    R4_S_ADD_CO_U32      16, 16, 25
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_S_LOAD_B64        20, 16, 0                  ; s20 = cur_pos, s21 = slot_id
    R4_S_WAIT_KMCNT      0

    ; qkvg += row * 34816
    R4_S_MOV_B32_LIT     25, MG_L_QKVG_STRIDE
    R4_S_MUL_I32         25, 24, 25
    R4_S_ADD_CO_U32      4, 4, 25
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)

    ; Precompute lane offsets & Wave32 H_128 butterfly masks (shared by Q, K, V)
    R4_V_LSHLREV_B32_E32 1, R_IMM(3), 0             ; v1 = lane * 8
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 0             ; v2 = lane * 4
    R4_V_XOR_B32_E32     3, R_IMM(16), 0
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 3             ; v3 = (lane ^ 16) * 4

    R4_V_LSHLREV_B32_E32 24, R_IMM(31), 0           ; v24 = (lane & 1) << 31
    R4_V_AND_B32_E32     25, R_IMM(2), 0
    R4_V_LSHLREV_B32_E32 25, R_IMM(30), 25          ; v25 = (lane & 2) << 30
    R4_V_AND_B32_E32     26, R_IMM(4), 0
    R4_V_LSHLREV_B32_E32 26, R_IMM(29), 26          ; v26 = (lane & 4) << 29
    R4_V_AND_B32_E32     27, R_IMM(8), 0
    R4_V_LSHLREV_B32_E32 27, R_IMM(28), 27          ; v27 = (lane & 8) << 28
    R4_V_AND_B32_E32     28, R_IMM(16), 0
    R4_V_LSHLREV_B32_E32 28, R_IMM(27), 28          ; v28 = (lane & 16) << 27

    ; Branch: h < 32 => Q head, else KV head
    R4_S_CMP_LT_U32      2, R_IMM(MG_LNQ)
    R4_S_CBRANCH_SCC0    .kv_head

    ; --- Q head h (0..31) ---
    R4_S_LSHL_B32        25, 2, R_IMM(9)            ; h * 512
    R4_S_ADD_CO_U32      22, 4, 25                  ; s[22:23] = dst_ptr (Q)
    R4_S_ADD_CO_CI_U32   23, 5, R_IMM(0)
    R4_GLOBAL_LOAD_B64   4, 1, 22, 0
    R4_GLOBAL_LOAD_B64   6, 1, 22, 256
    R4_GLOBAL_LOAD_B64   8, 1, 10, 0
    R4_GLOBAL_LOAD_B64   10, 1, 10, 256
    R4_S_WAIT_LOADCNT    0
    R4_S_MOV_B32         29, R_IMM(0)               ; s29 = 0 => Q store (rotated F32)
    R4_S_BRANCH          .do_norm

.kv_head:
    ; --- KV head kvh = h - 32 (0 or 1) ---
    R4_S_SUB_CO_U32      25, 2, R_IMM(MG_LNQ)       ; s25 = kvh
    R4_S_LSHL_B32        26, 25, R_IMM(9)           ; kvh * 512 (F32 input stride)

    ; K_in = qkvg + 16384 + kvh*512; V_in = K_in + 1024
    R4_S_MOV_B32_LIT     27, MG_L_K_OFF
    R4_S_ADD_CO_U32      27, 27, 26
    R4_S_ADD_CO_U32      22, 4, 27
    R4_S_ADD_CO_CI_U32   23, 5, R_IMM(0)            ; s[22:23] = K_in
    R4_S_MOV_B32_LIT     27, MG_L_V_REL
    R4_S_ADD_CO_U32      26, 22, 27
    R4_S_ADD_CO_CI_U32   27, 23, R_IMM(0)           ; s[26:27] = V_in

    ; 64-bit slot offset: (s29, s30) = u64(slot_id) * u64(slot_bytes)
    R4_S_MUL_I32         29, 21, 19
    R4_S_MUL_HI_U32      30, 21, 19
    R4_S_ADD_CO_U32      6, 6, 29                   ; s[6:7] = K_slot_base
    R4_S_ADD_CO_CI_U32   7, 7, 30
    R4_S_ADD_CO_U32      8, 8, 29                   ; s[8:9] = V_slot_base
    R4_S_ADD_CO_CI_U32   9, 9, 30

    ; sc_base = (slot_bytes / 260) * 256 = mul_hi_u32(slot_bytes, 0x00FC0FC1) << 8
    R4_COLL_S_MUL_HI_U32_LIT 31, 19, 0x00FC0FC1
    R4_S_LSHL_B32        31, 31, R_IMM(8)           ; s31 = sc_base (n_pos * 256)

    ; cache_slot = is_swa ? (cur_pos & 4095) : cur_pos
    R4_S_MOV_B32         28, 20
    R4_S_CMP_EQ_U32      18, R_IMM(0)
    R4_S_CBRANCH_SCC1    .slot_ready
    R4_S_MOV_B32_LIT     29, 4095
    R4_S_AND_B32         28, 28, 29
.slot_ready:
    ; q_off  (s29) = (cache_slot << 8) + (kvh << 7)
    ; sc_off (s30) = sc_base + (cache_slot << 2) + (kvh << 1)
    R4_S_LSHL_B32        29, 28, R_IMM(8)
    R4_S_LSHL_B32        30, 25, R_IMM(7)
    R4_S_ADD_CO_U32      29, 29, 30

    R4_S_LSHL_B32        30, 28, R_IMM(2)
    R4_S_LSHL_B32        28, 25, R_IMM(1)
    R4_S_ADD_CO_U32      30, 30, 28
    R4_S_ADD_CO_U32      30, 30, 31

    ; Compute final K_q, K_sc, V_q, V_sc pointers
    R4_S_ADD_CO_U32      32, 6, 29                  ; s[32:33] = K_q_ptr
    R4_S_ADD_CO_CI_U32   33, 7, R_IMM(0)
    R4_S_ADD_CO_U32      34, 6, 30                  ; s[34:35] = K_sc_ptr
    R4_S_ADD_CO_CI_U32   35, 7, R_IMM(0)
    R4_S_ADD_CO_U32      36, 8, 29                  ; s[36:37] = V_q_ptr
    R4_S_ADD_CO_CI_U32   37, 9, R_IMM(0)
    R4_S_ADD_CO_U32      38, 8, 30                  ; s[38:39] = V_sc_ptr
    R4_S_ADD_CO_CI_U32   39, 9, R_IMM(0)

    ; Load K (v4..v7), V (v12..v15), k_norm (v8..v11)
    R4_GLOBAL_LOAD_B64   4, 1, 22, 0
    R4_GLOBAL_LOAD_B64   6, 1, 22, 256
    R4_GLOBAL_LOAD_B64   12, 1, 26, 0               ; V lo (v12, v13)
    R4_GLOBAL_LOAD_B64   14, 1, 26, 256             ; V hi (v14, v15)
    R4_GLOBAL_LOAD_B64   8, 1, 12, 0
    R4_GLOBAL_LOAD_B64   10, 1, 12, 256
    R4_S_WAIT_LOADCNT    0

    ; Rotate V (optional SplitMix64 sign XOR + normalized H_128), quantize & store to V_q / V_sc
    R4_S_CMP_EQ_U32      40, R_IMM(0)
    R4_S_CBRANCH_SCC1    .v_no_signs
    SM64_SIGN_XOR_PAIR4  12, 13, 14, 15
.v_no_signs:
    WAVE32_FWHT128_PAIR4 12, 13, 14, 15

    R4_S_MOV_B32_LIT     41, 0x7FFFFFFF
    R4_S_MOV_B32_LIT     42, 0x42FE0000             ; +127.0f
    R4_S_MOV_B32_LIT     43, 0xC2FE0000             ; -127.0f
    R4_S_MOV_B32_LIT     44, 0xFF
    QUANT_HEAD128_HINT8  12, 13, 14, 15, 29, 30, 31

    R4_V_CMP_GT_U32_E32  R_IMM(16), 0
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_GLOBAL_STORE_B32  2, 29, 36, 0               ; V_q[0..63] (64 B)
    R4_GLOBAL_STORE_B32  2, 30, 36, 64              ; V_q[64..127] (64 B)
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_GLOBAL_STORE_B16  2, 31, 38, 0               ; V_sc (2 B f16)
    R4_S_MOV_B32         S_EXEC_LO, 25

    ; Mark KV8 store path for K after RMSNorm + RoPE + H_128
    R4_S_MOV_B32         29, R_IMM(1)

.do_norm:
    ; Wave32 RMSNorm over 128 elements (4 per lane), eps = 1e-5f
    R4_V_MUL_F32_E32     12, R_VSRC(4), 4
    R4_V_FMAC_F32_E32    12, R_VSRC(5), 5
    R4_V_FMAC_F32_E32    12, R_VSRC(6), 6
    R4_V_FMAC_F32_E32    12, R_VSRC(7), 7
    R4_WAVE32_SUM_F32    12, 13
    R4_V_READFIRSTLANE_B32 25, 12
    R4_V_MOV_B32_E32     12, 25
    R4_V_MUL_F32_LIT     12, 0x3C000000, 12         ; / 128.0f
    R4_V_ADD_F32_LIT     12, 0x3727C5AC, 12         ; + 1e-5f
    R4_V_RSQ_F32_E32     12, R_VSRC(12)

    R4_V_MUL_F32_E32     4, R_VSRC(4), 12
    R4_V_MUL_F32_E32     4, R_VSRC(4), 8
    R4_V_MUL_F32_E32     5, R_VSRC(5), 12
    R4_V_MUL_F32_E32     5, R_VSRC(5), 9
    R4_V_MUL_F32_E32     6, R_VSRC(6), 12
    R4_V_MUL_F32_E32     6, R_VSRC(6), 10
    R4_V_MUL_F32_E32     7, R_VSRC(7), 12
    R4_V_MUL_F32_E32     7, R_VSRC(7), 11

    ; Apply NORM RoPE when is_swa != 0
    R4_S_CMP_EQ_U32      18, R_IMM(0)
    R4_S_CBRANCH_SCC1    .do_fwht

    R4_GLOBAL_LOAD_B32   13, 2, 14, 0
    R4_GLOBAL_LOAD_B32   14, 2, 14, 128
    R4_S_WAIT_LOADCNT    0

    R4_V_CVT_F32_U32_E32 15, 20                     ; float(cur_pos)

    ; Pair 0: (x0, x1)
    R4_V_MUL_F32_E32     13, R_VSRC(13), 15
    R4_V_RNDNE_F32_E32   16, R_VSRC(13)
    R4_V_SUB_F32_E32     13, R_VSRC(13), 16
    R4_V_COS_F32_E32     16, R_VSRC(13)
    R4_V_SIN_F32_E32     17, R_VSRC(13)
    R4_V_MUL_F32_E32     18, R_VSRC(4), 16
    R4_V_MUL_F32_E32     19, R_VSRC(5), 17
    R4_V_SUB_F32_E32     18, R_VSRC(18), 19
    R4_V_MUL_F32_E32     19, R_VSRC(4), 17
    R4_V_FMAC_F32_E32    19, R_VSRC(5), 16
    R4_V_MOV_B32_E32     4, R_VSRC(18)
    R4_V_MOV_B32_E32     5, R_VSRC(19)

    ; Pair 1: (x2, x3)
    R4_V_MUL_F32_E32     14, R_VSRC(14), 15
    R4_V_RNDNE_F32_E32   16, R_VSRC(14)
    R4_V_SUB_F32_E32     14, R_VSRC(14), 16
    R4_V_COS_F32_E32     16, R_VSRC(14)
    R4_V_SIN_F32_E32     17, R_VSRC(14)
    R4_V_MUL_F32_E32     18, R_VSRC(6), 16
    R4_V_MUL_F32_E32     19, R_VSRC(7), 17
    R4_V_SUB_F32_E32     18, R_VSRC(18), 19
    R4_V_MUL_F32_E32     19, R_VSRC(6), 17
    R4_V_FMAC_F32_E32    19, R_VSRC(7), 16
    R4_V_MOV_B32_E32     6, R_VSRC(18)
    R4_V_MOV_B32_E32     7, R_VSRC(19)

.do_fwht:
    ; Forward HINT8 / FAST8 H_128 transform on Q (s29==0) or K (s29==1)
    R4_S_CMP_EQ_U32      40, R_IMM(0)
    R4_S_CBRANCH_SCC1    .qk_no_signs
    SM64_SIGN_XOR_PAIR4  4, 5, 6, 7
.qk_no_signs:
    WAVE32_FWHT128_PAIR4 4, 5, 6, 7

    R4_S_CMP_EQ_U32      29, R_IMM(0)
    R4_S_CBRANCH_SCC0    .store_kv8

    ; Q' store (F32, rotated domain)
    R4_GLOBAL_STORE_B32  1, 4, 22, 0
    R4_GLOBAL_STORE_B32  1, 5, 22, 4
    R4_GLOBAL_STORE_B32  1, 6, 22, 256
    R4_GLOBAL_STORE_B32  1, 7, 22, 260
    R4_S_ENDPGM

.store_kv8:
    ; Quantize rotated K' -> K_q (128 B signed i8) + K_sc (2 B f16)
    QUANT_HEAD128_HINT8  4, 5, 6, 7, 29, 30, 31

    R4_V_CMP_GT_U32_E32  R_IMM(16), 0
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_GLOBAL_STORE_B32  2, 29, 32, 0               ; K_q[0..63] (64 B)
    R4_GLOBAL_STORE_B32  2, 30, 32, 64              ; K_q[64..127] (64 B)
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_GLOBAL_STORE_B16  2, 31, 34, 0               ; K_sc (2 B f16)
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_ENDPGM
