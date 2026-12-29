; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; k_q38_embed_q8.asm - RDNA4 (gfx1201, auto-translates to gfx1151)
; MLX 8-bit Affine (gs=64) Token Embedding Lookup -> f32[B, hc_out, 2560]
;
; For each token b in 0..B-1, tok = tok_ids[b]:
;   q[i] = byte i of u32 w[tok, i/4]
;   val  = bf16_to_f32(scales[tok, i/64]) * q[i] + bf16_to_f32(biases[tok, i/64])
;   if tile_hc != 0: writes val to out[(b*4 + c)*2560 + i] for c=0..3
;   else:            writes val to out[b*2560 + i]
;
; Kernarg (48B):
;   +0x00: u64 out_f32    (f32[B, 4, 2560] or f32[B, 2560])
;   +0x08: u64 w_u32      (u32[V, 640], 2560 bytes/row)
;   +0x10: u64 sc_bf16    (bf16[V, 40], 80 bytes/row)
;   +0x18: u64 bi_bf16    (bf16[V, 40], 80 bytes/row)
;   +0x20: u64 tok_ids    (u32[B])
;   +0x28: u32 B          (tokens >= 1)
;   +0x2C: u32 tile_hc    (1 = tile to 4 HC streams, 0 = single [B, 2560])
;
; Launch: block_x = 256, grid_x = B * 10 * 256, lds_bytes = 0, VGPRs = 24
;   Each WG processes 1 token b = tgid / 10, 256 output dims = (tgid % 10) * 256
;   (4 groups of 64 dims per WG).
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "stq_isa.inc"

RDNA4_KERNEL_DESC 256, 48, 0, 24, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=out, s[6:7]=w, s[8:9]=sc, s[10:11]=bi
    R4_S_LOAD_B128       12, 0, 32                  ; s[12:13]=tok_ids, s14=B, s15=tile_hc
    R4_S_WAIT_KMCNT      0

    ; b (s16) = tgid / 10, blk (s17) = tgid % 10 (exact multiply-shift or small loop)
    R4_S_MOV_B32_LIT     18, 0xCCCCCCCD
    R4_S_MUL_HI_U32      16, 2, 18
    R4_S_LSHR_B32        16, 16, R_IMM(3)           ; s16 = b = tgid / 10
    R4_S_MUL_I32         17, 16, R_IMM(10)
    R4_S_SUB_CO_U32      17, 2, 17                  ; s17 = blk (0..9)

    R4_S_CMP_LT_U32      16, 14
    R4_S_CBRANCH_SCC0    .done

    ; Load tok = tok_ids[b]
    R4_S_LSHL_B32        18, 16, R_IMM(2)
    R4_S_ADD_CO_U32      12, 12, 18
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)
    R4_S_LOAD_B32        19, 12, 0                  ; s19 = tok
    R4_S_WAIT_KMCNT      0

    ; Element index for thread v0: col = blk * 256 + tid (0..2559)
    R4_S_LSHL_B32        20, 17, R_IMM(8)           ; blk * 256
    R4_V_ADD_NC_U32_E32  1, 20, 0                   ; v1 = col (0..2559)

    ; Weight byte address: w_u32 + tok * 2560 + col
    R4_S_MOV_B32_LIT     21, 2560
    R4_S_MUL_I32         22, 19, 21                 ; lo32(tok * 2560)
    R4_S_MUL_HI_U32      23, 19, 21                 ; hi32(tok * 2560)
    R4_S_ADD_CO_U32      6, 6, 22
    R4_S_ADD_CO_CI_U32   7, 7, 23
    R4_GLOBAL_LOAD_U8    2, 1, 6, 0                 ; v2 = q (0..255)

    ; Scale & bias address: sc_bf16 + tok * 80 + (col >> 6) * 2
    R4_S_MOV_B32_LIT     21, 80
    R4_S_MUL_I32         22, 19, 21
    R4_S_MUL_HI_U32      23, 19, 21
    R4_S_ADD_CO_U32      8, 8, 22
    R4_S_ADD_CO_CI_U32   9, 9, 23
    R4_S_ADD_CO_U32      10, 10, 22
    R4_S_ADD_CO_CI_U32   11, 11, 23

    R4_V_LSHRREV_B32_E32 3, R_IMM(6), 1             ; grp = col / 64 (0..39)
    R4_V_LSHLREV_B32_E32 3, R_IMM(1), 3             ; grp * 2
    R4_GLOBAL_LOAD_U16   4, 3, 8, 0                 ; bf16 scale
    R4_GLOBAL_LOAD_U16   5, 3, 10, 0                ; bf16 bias
    R4_S_WAIT_LOADCNT    0

    ; Convert q -> f32, bf16 -> f32, val = scale * q + bias
    R4_V_CVT_F32_U32_E32 2, R_VSRC(2)
    R4_V_LSHLREV_B32_E32 4, R_IMM(16), 4
    R4_V_LSHLREV_B32_E32 5, R_IMM(16), 5
    R4_V_FMAC_F32_E32    5, R_VSRC(4), 2            ; v5 = val

    ; Output base for token b
    R4_V_LSHLREV_B32_E32 6, R_IMM(2), 1             ; col * 4
    R4_S_CMP_EQ_U32      15, R_IMM(0)
    R4_S_CBRANCH_SCC1    .single_out

    ; Tiled HC output: out[(b*4 + c)*2560 + col] for c=0..3 (stride = 10240 bytes)
    R4_S_MOV_B32_LIT     21, 40960                  ; 4 * 2560 * 4
    R4_S_MUL_I32         22, 16, 21
    R4_S_MUL_HI_U32      23, 16, 21
    R4_S_ADD_CO_U32      4, 4, 22
    R4_S_ADD_CO_CI_U32   5, 5, 23
    R4_S_MOV_B32_LIT     21, 10240                  ; 2560 * 4
    R4_GLOBAL_STORE_B32  6, 5, 4, 0
    R4_S_ADD_CO_U32      4, 4, 21
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_GLOBAL_STORE_B32  6, 5, 4, 0
    R4_S_ADD_CO_U32      4, 4, 21
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_GLOBAL_STORE_B32  6, 5, 4, 0
    R4_S_ADD_CO_U32      4, 4, 21
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_GLOBAL_STORE_B32  6, 5, 4, 0
    R4_S_BRANCH          .done

.single_out:
    R4_S_MOV_B32_LIT     21, 10240                  ; 2560 * 4
    R4_S_MUL_I32         22, 16, 21
    R4_S_MUL_HI_U32      23, 16, 21
    R4_S_ADD_CO_U32      4, 4, 22
    R4_S_ADD_CO_CI_U32   5, 5, 23
    R4_GLOBAL_STORE_B32  6, 5, 4, 0

.done:
    R4_S_ENDPGM
