; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_pf_embed.asm - RDNA4 (gfx1201) Batched M-Token
;   Int8W32 Token Embedding (+ Fused Wide-Residual 3-Stream Broadcast)
;
; Zero host copy: reads u32 tok_ids[0..M-1] directly from GTT/VRAM, dequantizes
; tok_embeddings[tok_id] (int8_w32: 96 groups x 32 elems, fp16 scale/group),
; and writes:
;   - streams[tok_idx, 0..2, 0..3071] (if streams != 0)
;   - out_f32[tok_idx, 0..3071]       (if out_f32 != 0, stride out_stride)
;
; Kernarg (48 bytes):
;   +0x00: u64 streams        (f32[M, 3, 3072] or 0)
;   +0x08: u64 out_f32        (f32[M, 3072] or 0)
;   +0x10: u64 tok_i8         (int8[262144, 3072] in local VRAM)
;   +0x18: u64 tok_scales     (fp16[262144, 96] in local VRAM)
;   +0x20: u64 tok_ids        (u32[M] in coherent GTT or VRAM)
;   +0x28: u32 M              (number of tokens >= 1)
;   +0x2C: u32 out_stride     (bytes/row for out_f32; 0 => 12288)
;
; Launch: block_x = 256 (8 Wave32s), grid_x = M * 256, lds_bytes = 0
; VGPRs: 16 (v0..v15)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"
%include "pf_isa.inc"

RDNA4_KERNEL_DESC 256, 48, 0, 16, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32                2, S_TTMP9          ; s2 = tok_idx (0..M-1)
    R4_S_LOAD_B256              4, 0, 0             ; s[4:5]=streams, s[6:7]=out_f32, s[8:9]=tok_i8, s[10:11]=tok_scales
    R4_S_LOAD_B128              12, 0, 32           ; s[12:13]=tok_ids, s14=M, s15=out_stride
    R4_S_WAIT_KMCNT             0

    R4_S_CMP_LT_U32             2, 14
    R4_S_CBRANCH_SCC0           .done

    ; Default out_stride = 12288 if 0
    R4_S_CMP_EQ_U32             15, R_IMM(0)
    R4_S_CBRANCH_SCC0           .str_ok
    R4_S_MOV_B32_LIT            15, 12288
.str_ok:

    ; Load tok_id = tok_ids[tok_idx] via SYS_BYPASS (lane 0 -> scalar s19)
    R4_S_LSHL_B32               16, 2, R_IMM(2)
    PF_S_ADD64_U32              12, 16
    R4_V_MOV_B32_E32            1, R_IMM(0)
    R4_S_MOV_B32                S_EXEC_LO, R_IMM(1)
    R4_COLL_GLOBAL_LOAD_B32_SYS 5, 1, 12, 0
    R4_S_WAIT_LOADCNT           0
    R4_V_READFIRSTLANE_B32      19, 5               ; s19 = tok_id
    R4_S_MOV_B32                S_EXEC_LO, R_NEG(1)

    ; Advance tok_i8 += tok_id * 3072, tok_scales += tok_id * 192
    R4_S_MOV_B32_LIT            20, 3072
    R4_S_MUL_I32                21, 19, 20
    PF_S_ADD64_U32              8, 21
    R4_S_MOV_B32_LIT            20, 192
    R4_S_MUL_I32                21, 19, 20
    PF_S_ADD64_U32              10, 21

    ; Advance streams += tok_idx * 36864 (if non-null), s20 = streams_valid
    R4_S_OR_B32                 20, 4, 5
    R4_S_CMP_EQ_U32             20, R_IMM(0)
    R4_S_CBRANCH_SCC1           .no_str_adv
    R4_S_MOV_B32_LIT            22, 36864
    R4_S_MUL_I32                22, 2, 22
    PF_S_ADD64_U32              4, 22
.no_str_adv:

    ; Advance out_f32 += tok_idx * out_stride (if non-null), s21 = out_valid
    R4_S_OR_B32                 21, 6, 7
    R4_S_CMP_EQ_U32             21, R_IMM(0)
    R4_S_CBRANCH_SCC1           .no_out_adv
    R4_S_MUL_I32                22, 2, 15
    PF_S_ADD64_U32              6, 22
.no_out_adv:

    ; Wave & lane geometry
    R4_V_AND_B32_E32            2, R_IMM(31), 0     ; v2 = lane (0..31)
    R4_V_LSHRREV_B32_E32        3, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32      16, 3               ; s16 = wave (0..7)
    R4_V_AND_B32_E32            4, R_IMM(3), 2
    R4_V_LSHLREV_B32_E32        4, R_IMM(3), 4      ; v4 = (lane & 3) * 8
    R4_V_AND_B32_E32            5, R_IMM(28), 2     ; v5 = lane & ~3 (0,4,...,28)

    ; Loop 12 iterations of 8 groups = 96 groups (3072 elements)
    R4_S_MOV_B32                17, R_IMM(0)        ; s17 = g_base (0, 8, ..., 88)
    R4_S_MOV_B32_LIT            24, 96
.g_lp:
    R4_S_ADD_CO_U32             18, 17, 16          ; s18 = g = g_base + wave
    R4_S_LSHL_B32               22, 18, R_IMM(5)    ; s22 = g * 32
    R4_S_LSHL_B32               23, 18, R_IMM(1)    ; s23 = g * 2
    R4_V_ADD_NC_U32_E32         6, 22, 5            ; v6 = g*32 + (lane & ~3)
    R4_V_MOV_B32_E32            7, 23               ; v7 = g*2

    R4_GLOBAL_LOAD_B32          8, 6, 8, 0          ; 4 x int8
    R4_GLOBAL_LOAD_U16          9, 7, 10, 0         ; fp16 scale
    R4_S_WAIT_LOADCNT           0

    R4_V_BFE_I32                8, R_VSRC(8), R_VSRC(4), R_IMM(8)
    R4_V_CVT_F32_I32_E32        8, R_VSRC(8)
    R4_V_CVT_F32_F16_E32        9, R_VSRC(9)
    R4_V_MUL_F32_E32            8, R_VSRC(8), 9     ; v8 = emb[g*32 + lane]

    R4_V_ADD_NC_U32_E32         10, 22, 2
    R4_V_LSHLREV_B32_E32        10, R_IMM(2), 10    ; v10 = (g*32 + lane) * 4

    R4_S_CMP_EQ_U32             20, R_IMM(0)
    R4_S_CBRANCH_SCC1           .chk_out
    R4_GLOBAL_STORE_B32         10, 8, 4, 0
    R4_GLOBAL_STORE_B32         10, 8, 4, 12288
    R4_GLOBAL_STORE_B32         10, 8, 4, 24576
.chk_out:
    R4_S_CMP_EQ_U32             21, R_IMM(0)
    R4_S_CBRANCH_SCC1           .g_next
    R4_GLOBAL_STORE_B32         10, 8, 6, 0
.g_next:
    R4_S_ADD_CO_U32             17, 17, R_IMM(8)
    R4_S_CMP_LT_U32             17, 24
    R4_S_CBRANCH_SCC1           .g_lp

.done:
    R4_S_WAIT_STORECNT          0
    R4_S_ENDPGM
