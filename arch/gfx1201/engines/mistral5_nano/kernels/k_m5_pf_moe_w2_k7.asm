; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_pf_moe_w2_k7.asm - RDNA4 (gfx1201) Grouped Wide-M
;   Prefill MoE w2 (K=4096 -> N=768) Deterministic Per-Slot Partial Store
;   EXL3-INT8 K2=7 (3.5 bpw, 112B/tile, BM=32 = 2x16 INT8 WMMA per weight read)
;
; Consumes contiguous CSR exp_mid_f32[P, 4096] + BM=32 tiles from k_m5_pf_router_sort:
;   - Each WG handles 1 active tile (le, off, cnt in 1..32) x 128 N-cols (nb=0..5)
;   - Decodes each K2=7 trellis tile ONCE for all 1..32 tokens routed to expert le
;   - Dynamically skips 2nd M-tile WMMA when cnt <= 16
;   - Multiplies by sorted_w[off+r] and writes coalesced B128 directly into
;     out_partial[(sorted_tok[off+r] * 10 + sorted_slot[off+r]), 768] for
;     deterministic slot=0..9 reduction (zero float atomics).
;
; Kernarg (112B):
;   +0x00: u64 out_partial      (f32[M, 10, 768], stride 3072B per (tok,slot))
;   +0x08: u64 w2_trellis_base  (expert le at + le * stride_trellis; 1,376,256B)
;   +0x10: u64 w2_suh_base      (fp16[n_loc, 4096], expert le at + le * 8192)
;   +0x18: u64 w2_svh_base      (fp16[n_loc, 768], expert le at + le * 1536)
;   +0x20: u64 exp_mid_f32      (f32[P, 4096] if flags==0; or exp_mid_q8[(ti*32+kb)*4224] if flags==1)
;   +0x28: u64 sorted_tok       (u32[P], token index in 0..M-1)
;   +0x30: u64 sorted_w         (f32[P], topk_w[tok, slot])
;   +0x38: u64 tile_exp         (u32[max_tiles], local expert le)
;   +0x40: u64 tile_off         (u32[max_tiles], CSR start offset)
;   +0x48: u64 tile_cnt         (u32[max_tiles], count 1..32)
;   +0x50: u64 meta             (u32[4]: meta[0] = n_tiles)
;   +0x58: u32 stride_trellis   (1376256)
;   +0x5C: u32 flags            (0 = FP32 exp_mid + on-the-fly FWHT128; 1 = fused exp_mid_q8, zero FWHT)
;   +0x60: u64 sorted_slot      (u32[P], router slot in 0..9)
;   +0x68: u64 reserved
;
; Launch:
;   block_x   = 256 (8 Wave32s)
;   grid_x    = (max_tiles * 6) * 256
;   lds_bytes = 8192
;   VGPRs     = 64 (v0..v63)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"
%include "pf_isa.inc"

RDNA4_KERNEL_DESC 256, 112, 8192, 64, 0, 0x80
times (256 - 64) db 0

; K2=7 prefill quad0->v18, quad1->(v29,v28,v30,v31); w0..2=v24..26, s_hi=v13
%macro PF_DECODE_K7_HEAD 0
    R4_V_ALIGNBIT_B32    27, R_VSRC(25), R_VSRC(26), R_VSRC(13) ; u1 (bits 32..63)
    R4_V_ALIGNBIT_B32    26, R_VSRC(24), R_VSRC(25), R_VSRC(13) ; u0 (bits 0..31)
    R4_V_ALIGNBIT_B32    27, R_VSRC(26), R_VSRC(27), R_IMM(23)  ; u_mid (bits 9..40)
    R4_V_LSHRREV_B32_E32 29, R_IMM(16), 26
    R4_V_BFE_U32         28, R_VSRC(26), R_IMM(12), R_IMM(16)
    R4_V_BFE_U32         30, R_VSRC(26), R_IMM(9),  R_IMM(16)
    R4_V_BFE_U32         31, R_VSRC(26), R_IMM(5),  R_IMM(16)
    R4_V_MUL_U32_U24_E32 29, 24, 29
    R4_V_MUL_U32_U24_E32 28, 24, 28
    R4_V_MUL_U32_U24_E32 30, 24, 30
    R4_V_MUL_U32_U24_E32 31, 24, 31
    R4_V_SAD_U8          29, R_VSRC(29), R_IMM(0), 40
    R4_V_SAD_U8          28, R_VSRC(28), R_IMM(0), 40
    R4_V_SAD_U8          30, R_VSRC(30), R_IMM(0), 40
    R4_V_SAD_U8          31, R_VSRC(31), R_IMM(0), 40
    R4_V_LSHRREV_B32_E32 29, R_IMM(2), 29
    R4_V_LSHRREV_B32_E32 28, R_IMM(2), 28
    R4_V_LSHRREV_B32_E32 30, R_IMM(2), 30
    R4_V_LSHRREV_B32_E32 31, R_IMM(2), 31
    R4_V_PERM_B32        28, R_VSRC(28), R_VSRC(29), 44
    R4_V_PERM_B32        30, R_VSRC(31), R_VSRC(30), 44
    R4_V_PERM_B32        18, R_VSRC(30), R_VSRC(28), 45
    R4_V_BFE_U32         29, R_VSRC(26), R_IMM(2), R_IMM(16)
    R4_V_BFE_U32         28, R_VSRC(27), R_IMM(7), R_IMM(16)
    R4_V_BFE_U32         30, R_VSRC(27), R_IMM(4), R_IMM(16)
    R4_V_AND_B32_E32     31, 49, 27
%endmacro

%macro PF_DECODE_K7_TAIL 0
    R4_V_MUL_U32_U24_E32 29, 24, 29
    R4_V_MUL_U32_U24_E32 28, 24, 28
    R4_V_MUL_U32_U24_E32 30, 24, 30
    R4_V_MUL_U32_U24_E32 31, 24, 31
    R4_V_SAD_U8          29, R_VSRC(29), R_IMM(0), 40
    R4_V_SAD_U8          28, R_VSRC(28), R_IMM(0), 40
    R4_V_SAD_U8          30, R_VSRC(30), R_IMM(0), 40
    R4_V_SAD_U8          31, R_VSRC(31), R_IMM(0), 40
    R4_V_LSHRREV_B32_E32 29, R_IMM(2), 29
    R4_V_LSHRREV_B32_E32 28, R_IMM(2), 28
    R4_V_LSHRREV_B32_E32 30, R_IMM(2), 30
    R4_V_LSHRREV_B32_E32 31, R_IMM(2), 31
    R4_V_PERM_B32        28, R_VSRC(28), R_VSRC(29), 44
    R4_V_PERM_B32        30, R_VSRC(31), R_VSRC(30), 44
    R4_V_PERM_B32        19, R_VSRC(30), R_VSRC(28), 45
%endmacro

; Uses v17 (sign bit scratch), v28..v31, v11 ((lane^16)*4), s47 (0x80000000)
%macro PF_FWHT_DPP_W2 2
    R4_V_LSHLREV_B32_E32 17, R_IMM(%2), 1
%if %2 != 31
    R4_V_AND_B32_E32     17, 47, 17
%endif
    R4_V_XOR_B32_E32     28, R_VSRC(17), 24
    R4_V_XOR_B32_E32     29, R_VSRC(17), 25
    R4_V_XOR_B32_E32     30, R_VSRC(17), 26
    R4_V_XOR_B32_E32     31, R_VSRC(17), 27
    R4_V_ADD_F32_DPP     24, 24, 28, %1
    R4_V_ADD_F32_DPP     25, 25, 29, %1
    R4_V_ADD_F32_DPP     26, 26, 30, %1
    R4_V_ADD_F32_DPP     27, 27, 31, %1
%endmacro

%macro PF_FWHT128_W2 0
    R4_V_ADD_F32_E32     28, R_VSRC(24), 25
    R4_V_SUB_F32_E32     29, R_VSRC(24), 25
    R4_V_ADD_F32_E32     30, R_VSRC(26), 27
    R4_V_SUB_F32_E32     31, R_VSRC(26), 27
    R4_V_ADD_F32_E32     24, R_VSRC(28), 30
    R4_V_ADD_F32_E32     25, R_VSRC(29), 31
    R4_V_SUB_F32_E32     26, R_VSRC(28), 30
    R4_V_SUB_F32_E32     27, R_VSRC(29), 31
    PF_FWHT_DPP_W2       0x00B1, 31
    PF_FWHT_DPP_W2       0x004E, 30
    PF_FWHT_DPP_W2       0x0164, 29
    PF_FWHT_DPP_W2       0x0168, 28
    R4_DS_BPERMUTE_B32   28, 11, 24
    R4_DS_BPERMUTE_B32   29, 11, 25
    R4_DS_BPERMUTE_B32   30, 11, 26
    R4_DS_BPERMUTE_B32   31, 11, 27
    R4_V_LSHLREV_B32_E32 17, R_IMM(27), 1
    R4_V_AND_B32_E32     17, 47, 17
    R4_V_XOR_B32_E32     24, R_VSRC(17), 24
    R4_V_XOR_B32_E32     25, R_VSRC(17), 25
    R4_V_XOR_B32_E32     26, R_VSRC(17), 26
    R4_V_XOR_B32_E32     27, R_VSRC(17), 27
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     24, R_VSRC(28), 24
    R4_V_ADD_F32_E32     25, R_VSRC(29), 25
    R4_V_ADD_F32_E32     26, R_VSRC(30), 26
    R4_V_ADD_F32_E32     27, R_VSRC(31), 27
%endmacro

; ============================================================================
; Prologue & Active Tile Check (tgid_x = ti * 6 + nb, nb in 0..5)
; ============================================================================
    R4_S_MOV_B32         21, S_TTMP9
    R4_S_MOV_B32_LIT     25, 0x2AAAAAAB
    R4_S_MUL_HI_U32      3,  21, 25                 ; s3 = ti = tgid_x / 6
    R4_S_MUL_I32         25, 3,  R_IMM(6)
    R4_S_SUB_CO_U32      15, 21, 25                 ; s15 = nb (0..5)

    R4_S_LOAD_B64        30, 0, 80                  ; s[30:31] = meta
    R4_S_LOAD_B64        32, 0, 56                  ; s[32:33] = tile_exp
    R4_S_LOAD_B64        34, 0, 64                  ; s[34:35] = tile_off
    R4_S_LOAD_B64        36, 0, 72                  ; s[36:37] = tile_cnt
    R4_S_LOAD_B32        18, 0, 88                  ; s18 = stride_trellis
    R4_S_WAIT_KMCNT      0

    R4_S_LOAD_B32        21, 30, 0                  ; s21 = n_tiles
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_LT_U32      3,  21
    R4_S_CBRANCH_SCC0    .exit

    R4_S_LSHL_B32        21, 3, R_IMM(2)
    PF_S_ADD64_U32       32, 21
    PF_S_ADD64_U32       34, 21
    PF_S_ADD64_U32       36, 21
    R4_S_LOAD_B32        12, 32, 0                  ; s12 = le
    R4_S_LOAD_B32        13, 34, 0                  ; s13 = off
    R4_S_LOAD_B32        14, 36, 0                  ; s14 = cnt (1..32)
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    .exit

    ; Lane & wave geometry (save lane in v1 BEFORE overwriting v0 with bp2)
    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2, R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 16, 2                    ; s16 = wave (0..7)

    ; Precompute K2=7 per-lane addresses: v3=load, v4=bp0, v2=bp1, v0=bp2, v13=s_hi
    R4_V_MIN_U32_E32     3, R_IMM(27), 1
    R4_V_LSHLREV_B32_E32 3, R_IMM(2),  3            ; v3 = min(lane, 27) * 4

    R4_V_MUL_LO_U32      28, R_VSRC(1), R_IMM(28)
    R4_V_MOV_B32_E32     29, R_IMM(13)
    R4_V_SUB_NC_U32_E32  28, R_VSRC(28), 29
    R4_V_MOV_B32_LIT     29, 883
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_V_CNDMASK_B32_E32 28, R_VSRC(28), 29         ; v28 = p0

    R4_V_AND_B32_E32     29, R_IMM(31), 28
    R4_V_SUB_NC_U32_E32  13, R_IMM(32), 29          ; v13 = s_hi

    R4_V_LSHRREV_B32_E32 4,  R_IMM(5), 28           ; v4 = i0
    R4_V_MOV_B32_E32     29, R_IMM(0)
    R4_V_ADD_NC_U32_E32  2,  R_IMM(1), 4
    R4_V_CMP_EQ_U32_E32  R_IMM(27), 4
    R4_V_CNDMASK_B32_E32 2,  R_VSRC(2), 29          ; v2 = i1
    R4_V_ADD_NC_U32_E32  0,  R_IMM(1), 2
    R4_V_CMP_EQ_U32_E32  R_IMM(27), 2
    R4_V_CNDMASK_B32_E32 0,  R_VSRC(0), 29          ; v0 = i2
    R4_V_LSHLREV_B32_E32 4,  R_IMM(2), 4            ; bp0
    R4_V_LSHLREV_B32_E32 2,  R_IMM(2), 2            ; bp1
    R4_V_LSHLREV_B32_E32 0,  R_IMM(2), 0            ; bp2

    ; v5 = WMMA A LDS load base: (lane & 15) * 16 + (lane >> 4) * 8
    R4_V_AND_B32_E32     5,  R_IMM(15), 1
    R4_V_LSHLREV_B32_E32 5,  R_IMM(4), 5
    R4_V_LSHRREV_B32_E32 28, R_IMM(4), 1
    R4_V_LSHLREV_B32_E32 29, R_IMM(3), 28
    R4_V_ADD_NC_U32_E32  5,  R_VSRC(5), 29

    ; v9 = LDS amax load addr: 4096 + (lane >> 4) * 32
    R4_V_LSHLREV_B32_E32 9,  R_IMM(5), 28
    R4_V_MOV_B32_LIT     29, 4096
    R4_V_ADD_NC_U32_E32  9,  R_VSRC(29), 9

    ; v7 = LDS qx store addr: (lane >> 2) * 512 + wave * 16 + (lane & 3) * 4
    R4_V_LSHRREV_B32_E32 7,  R_IMM(2), 1
    R4_V_LSHLREV_B32_E32 7,  R_IMM(9), 7
    R4_S_LSHL_B32        21, 16, R_IMM(4)
    R4_V_ADD_NC_U32_E32  7,  21, 7
    R4_V_AND_B32_E32     28, R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 28, R_IMM(2), 28
    R4_V_ADD_NC_U32_E32  7,  R_VSRC(7), 28

    ; v8 = LDS amax store addr: 4096 + wave * 4
    R4_S_LSHL_B32        21, 16, R_IMM(2)
    R4_V_MOV_B32_LIT     28, 4096
    R4_V_ADD_NC_U32_E32  8,  21, 28

    R4_V_LSHLREV_B32_E32 6,  R_IMM(3), 1            ; v6 = lane * 8
    R4_V_LSHLREV_B32_E32 10, R_IMM(4), 1            ; v10 = lane * 16
    R4_V_XOR_B32_E32     11, R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 11, R_IMM(2), 11           ; v11 = (lane ^ 16) * 4

    ; Load base pointers: trellis, suh, exp_mid_f32
    R4_S_LOAD_B64        6,  0, 8                   ; w2_trellis_base
    R4_S_LOAD_B64        8,  0, 16                  ; w2_suh_base
    R4_S_LOAD_B64        10, 0, 32                  ; exp_mid_f32
    R4_S_WAIT_KMCNT      0

    ; Resolve expert w2 trellis VA (see M5_STRIDE_PTR_TABLE in m5_consts.inc)
    R4_S_CMP_EQ_U32      18, R_IMM(1)
    R4_S_CBRANCH_SCC0    .pf_w2_tr_contig
    R4_S_LSHL_B32        21, 12, R_IMM(3)
    PF_S_ADD64_U32       6,  21
    R4_S_LOAD_B64        6,  6,  0
    R4_S_WAIT_KMCNT      0
    R4_S_MOV_B32_LIT     21, 1179648                ; M5_EXP_W1_TR_STRIDE
    R4_S_BRANCH          .pf_w2_tr_intra
.pf_w2_tr_contig:
    R4_S_MUL_I32         21, 12, 18
.pf_w2_tr_intra:
    R4_S_MOV_B32_LIT     25, 896
    R4_S_MUL_I32         25, 15, 25
    R4_S_ADD_CO_U32      21, 21, 25
    R4_S_MOV_B32_LIT     25, 112
    R4_S_MUL_I32         25, 16, 25
    R4_S_ADD_CO_U32      21, 21, 25
    PF_S_ADD64_U32       6,  21

    ; suh += le * 8192
    R4_S_LSHL_B32        21, 12, R_IMM(13)
    PF_S_ADD64_U32       8,  21

    ; exp_mid_f32 += (off + wave) * 16384
    R4_S_ADD_CO_U32      21, 13, 16
    R4_S_LSHL_B32        21, 21, R_IMM(14)
    PF_S_ADD64_U32       10, 21

    ; Constants (SGPRs)
    R4_S_MOV_B32_LIT     24, 0x00DCD12D
    R4_S_MOV_B32_LIT     22, 5376                   ; (768/16) * 112
    R4_S_MOV_B32_LIT     28, 256                    ; suh kb step
    R4_S_MOV_B32_LIT     29, 512                    ; exp_mid kb step
    R4_S_MOV_B32_LIT     20, 131072                 ; 8 * 16384 (step between wave's 4 tokens)
    R4_S_MOV_B32_LIT     40, 515
    R4_S_MOV_B32_LIT     41, 0x7FFFFFFF
    R4_S_MOV_B32_LIT     42, 0x42FDFF7D             ; 126.999f
    R4_S_MOV_B32_LIT     43, 0x2B8CBCCC             ; 1e-12f
    R4_S_MOV_B32_LIT     44, 0x00000400
    R4_S_MOV_B32_LIT     45, 0x05040100
    R4_S_MOV_B32_LIT     46, 512                    ; LDS kt_sub stride
    R4_S_MOV_B32_LIT     47, 0x80000000
    R4_S_MOV_B32_LIT     48, 4096                   ; LDS qx flip mask
    R4_S_MOV_B32_LIT     49, 0xFFFF
    R4_S_MOV_B32_LIT     50, 128                    ; LDS amax flip mask

    ; Zero 16 outer FP32 accumulators v32..v47
%assign _r 32
%rep 16
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    ; Check flags (+0x5C): if flags == 1 -> zero-FWHT, zero-BARRIER exp_mid_q8 path
    R4_S_LOAD_B32        21, 0, 92
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_EQ_U32      21, R_IMM(1)
    R4_S_CBRANCH_SCC1    .w2_preq_in

    R4_S_MOV_B32         26, R_IMM(0)               ; s26 = kb = 0..31 (K = 4096)

; ============================================================================
; Main K-Block Loop (32 iters x BK=128 = 4096)
; ============================================================================
.kb_loop:
    ; Burst-prefetch suh + ALL up to 4 tokens (into free v48..v63) + first 2 K2=7 tiles
    R4_GLOBAL_LOAD_B64   18, 6, 8, 0                ; suh_fp16 ONCE
    R4_S_MOV_B32         32, 10
    R4_S_MOV_B32         33, 11
%assign _i 0
%rep 4
    R4_S_ADD_CO_U32      21, 16, R_IMM(_i * 8)
    R4_S_CMP_LT_U32      21, 14
    R4_S_CBRANCH_SCC0    .w2_burst_done
    R4_GLOBAL_LOAD_B128  (48 + _i * 4), 10, 32, 0
    PF_S_ADD64_U32       32, 20                     ; +8 * 16384B
%assign _i (_i + 1)
%endrep
.w2_burst_done:
    R4_GLOBAL_LOAD_B32   15, 3, 6, 0                ; Tile A
    PF_S_ADD64_U32       6,  22
    R4_GLOBAL_LOAD_B32   16, 3, 6, 0                ; Tile B
    PF_S_ADD64_U32       6,  22
    R4_S_WAIT_LOADCNT    2                          ; suh + ALL tokens ready, 2 trellis tiles in flight

    R4_V_LSHRREV_B32_E32 20, R_IMM(16), 18
    R4_V_LSHRREV_B32_E32 21, R_IMM(16), 19
    R4_V_CVT_F32_F16_E32 18, R_VSRC(18)
    R4_V_CVT_F32_F16_E32 20, R_VSRC(20)
    R4_V_CVT_F32_F16_E32 19, R_VSRC(19)
    R4_V_CVT_F32_F16_E32 21, R_VSRC(21)

%macro X_ROT_QUANT_W2 1
    R4_S_ADD_CO_U32      21, 16, R_IMM((%1) * 8)
    R4_S_CMP_LT_U32      21, 14
    R4_S_CBRANCH_SCC0    .x_rot_done
    R4_V_MUL_F32_E32     24, R_VSRC(18), (48 + (%1)*4 + 0)
    R4_V_MUL_F32_E32     25, R_VSRC(20), (48 + (%1)*4 + 1)
    R4_V_MUL_F32_E32     26, R_VSRC(19), (48 + (%1)*4 + 2)
    R4_V_MUL_F32_E32     27, R_VSRC(21), (48 + (%1)*4 + 3)
    PF_FWHT128_W2
    R4_V_AND_B32_E32     28, 41, 24
    R4_V_AND_B32_E32     29, 41, 25
    R4_V_AND_B32_E32     30, 41, 26
    R4_V_AND_B32_E32     31, 41, 27
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 29
    R4_V_MAX_NUM_F32_E32 30, R_VSRC(30), 31
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 30
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x00B1
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x004E
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x0164
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x0168
    R4_DS_BPERMUTE_B32   29, 11, 28
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 29
    R4_V_MAX_NUM_F32_E32 28, 43, 28
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 23, S_VCC_LO
    R4_DS_STORE_B32      8,  28, ((%1) * 32)
    R4_S_MOV_B32         S_EXEC_LO, 23
    R4_V_RCP_F32_E32     29, R_VSRC(28)
    R4_V_MUL_F32_E32     29, 42, 29
    R4_V_MUL_F32_E32     24, R_VSRC(29), 24
    R4_V_MUL_F32_E32     25, R_VSRC(29), 25
    R4_V_MUL_F32_E32     26, R_VSRC(29), 26
    R4_V_MUL_F32_E32     27, R_VSRC(29), 27
    R4_V_RNDNE_F32_E32   24, R_VSRC(24)
    R4_V_RNDNE_F32_E32   25, R_VSRC(25)
    R4_V_RNDNE_F32_E32   26, R_VSRC(26)
    R4_V_RNDNE_F32_E32   27, R_VSRC(27)
    R4_V_CVT_I32_F32_E32 24, R_VSRC(24)
    R4_V_CVT_I32_F32_E32 25, R_VSRC(25)
    R4_V_CVT_I32_F32_E32 26, R_VSRC(26)
    R4_V_CVT_I32_F32_E32 27, R_VSRC(27)
    R4_V_PERM_B32        30, R_VSRC(25), R_VSRC(24), 44
    R4_V_PERM_B32        31, R_VSRC(27), R_VSRC(26), 44
    R4_V_PERM_B32        30, R_VSRC(31), R_VSRC(30), 45
    R4_DS_STORE_B32      7,  30, ((%1) * 128)
%endmacro

    X_ROT_QUANT_W2       0
    X_ROT_QUANT_W2       1
    X_ROT_QUANT_W2       2
    X_ROT_QUANT_W2       3
.x_rot_done:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    PF_S_ADD64_U32       8,  28
    PF_S_ADD64_U32       10, 29

%assign _r 48
%rep 16
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    R4_S_MOV_B32         27, R_IMM(0)
    R4_V_MOV_B32_E32     12, R_VSRC(5)

; ============================================================================
; Inner kt_pair = 0..3 Loop: Decode K2=7 ONCE -> 1 or 2 WMMA (up to 32 toks)
; ============================================================================
.kt_loop:
    ; --- Tile A (v15) ---
    R4_S_WAIT_LOADCNT    1
    R4_DS_BPERMUTE_B32   24, 4, 15
    R4_DS_BPERMUTE_B32   25, 2, 15
    R4_DS_BPERMUTE_B32   26, 0, 15
    R4_DS_LOAD_B64       20, 12, 0
    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .no_a1_a
    R4_DS_LOAD_B64       22, 12, 256
    R4_S_WAIT_DSCNT      2
    R4_S_BRANCH          .dec_a
.no_a1_a:
    R4_S_WAIT_DSCNT      1
.dec_a:
    PF_DECODE_K7_HEAD

    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC0    .no_tpf_a
    R4_GLOBAL_LOAD_B32   15, 3, 6, 0
    PF_S_ADD64_U32       6,  22
.no_tpf_a:

    PF_DECODE_K7_TAIL
    R4_S_WAIT_DSCNT      0
    R4_V_WMMA_I32_16X16X16_I8 48, R_VSRC(20), R_VSRC(18), R_VSRC(48)
    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .after_wmma_a
    R4_V_WMMA_I32_16X16X16_I8 56, R_VSRC(22), R_VSRC(18), R_VSRC(56)
.after_wmma_a:
    R4_V_ADD_NC_U32_E32  12, 46, 12

    ; --- Tile B (v16) ---
    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC0    .wait_b0
    R4_S_WAIT_LOADCNT    1
    R4_S_BRANCH          .wait_b_ok
.wait_b0:
    R4_S_WAIT_LOADCNT    0
.wait_b_ok:
    R4_DS_BPERMUTE_B32   24, 4, 16
    R4_DS_BPERMUTE_B32   25, 2, 16
    R4_DS_BPERMUTE_B32   26, 0, 16
    R4_DS_LOAD_B64       20, 12, 0
    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .no_a1_b
    R4_DS_LOAD_B64       22, 12, 256
    R4_S_WAIT_DSCNT      2
    R4_S_BRANCH          .dec_b
.no_a1_b:
    R4_S_WAIT_DSCNT      1
.dec_b:
    PF_DECODE_K7_HEAD

    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC0    .no_tpf_b
    R4_GLOBAL_LOAD_B32   16, 3, 6, 0
    PF_S_ADD64_U32       6,  22
.no_tpf_b:

    PF_DECODE_K7_TAIL
    R4_S_WAIT_DSCNT      0
    R4_V_WMMA_I32_16X16X16_I8 48, R_VSRC(20), R_VSRC(18), R_VSRC(48)
    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .after_wmma_b
    R4_V_WMMA_I32_16X16X16_I8 56, R_VSRC(22), R_VSRC(18), R_VSRC(56)
.after_wmma_b:
    R4_V_ADD_NC_U32_E32  12, 46, 12

    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_LT_U32      27, R_IMM(4)
    R4_S_CBRANCH_SCC1    .kt_loop

    ; Dequantize & accumulate into outer FP32 v32..v47
    R4_DS_LOAD_B128      24, 9, 0
    R4_DS_LOAD_B128      28, 9, 16
    R4_S_WAIT_DSCNT      0
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (48 + _t), R_VSRC(48 + _t)
    R4_V_FMAC_F32_E32    (32 + _t), R_VSRC(24 + _t), (48 + _t)
%assign _t (_t + 1)
%endrep
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (52 + _t), R_VSRC(52 + _t)
    R4_V_FMAC_F32_E32    (36 + _t), R_VSRC(28 + _t), (52 + _t)
%assign _t (_t + 1)
%endrep

    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .acc_done
    R4_DS_LOAD_B128      24, 9, 64
    R4_DS_LOAD_B128      28, 9, 80
    R4_S_WAIT_DSCNT      0
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (56 + _t), R_VSRC(56 + _t)
    R4_V_FMAC_F32_E32    (40 + _t), R_VSRC(24 + _t), (56 + _t)
%assign _t (_t + 1)
%endrep
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (60 + _t), R_VSRC(60 + _t)
    R4_V_FMAC_F32_E32    (44 + _t), R_VSRC(28 + _t), (60 + _t)
%assign _t (_t + 1)
%endrep
.acc_done:
    R4_S_BARRIER
    R4_S_ADD_CO_U32      26, 26, R_IMM(1)
    R4_S_CMP_LT_U32      26, R_IMM(32)
    R4_S_CBRANCH_SCC1    .kb_loop

; W2 epilogue (2x 8 KiB LDS passes, see k_m5_pf_exl3_k12.asm; Pass 1 skipped if cnt<=16):
;   FWHT128 + svh*kOutScale*w -> coalesced B128 store into out_partial[tok*10 + slot, 768]
.w2_epilogue:
    ; Load epilogue pointers: out_partial (+0x00), w2_svh (+0x18), sorted_tok (+0x28), sorted_w (+0x30), sorted_slot (+0x60)
    R4_S_LOAD_B64        4,  0, 0                   ; s[4:5] = out_partial
    R4_S_LOAD_B64        6,  0, 24                  ; s[6:7] = w2_svh_base
    R4_S_LOAD_B64        8,  0, 40                  ; s[8:9] = sorted_tok
    R4_S_LOAD_B64        10, 0, 48                  ; s[10:11] = sorted_w
    R4_S_LOAD_B64        36, 0, 96                  ; s[36:37] = sorted_slot
    R4_S_WAIT_KMCNT      0

    ; Prefetch w2_svh_base + le*1536 + nb*256 -> v[18:19]
    R4_S_MOV_B32_LIT     21, 1536
    R4_S_MUL_I32         21, 12, 21
    R4_S_LSHL_B32        25, 15, R_IMM(8)
    R4_S_ADD_CO_U32      21, 21, 25
    PF_S_ADD64_U32       6,  21
    R4_GLOBAL_LOAD_B64   18, 6, 6, 0

    ; Advance out_partial += nb * 512
    R4_S_LSHL_B32        25, 15, R_IMM(9)
    PF_S_ADD64_U32       4,  25

    ; Advance sorted_tok, sorted_w, sorted_slot += (off + wave) * 4
    R4_S_ADD_CO_U32      21, 13, 16
    R4_S_LSHL_B32        21, 21, R_IMM(2)
    PF_S_ADD64_U32       8,  21
    PF_S_ADD64_U32       10, 21
    PF_S_ADD64_U32       36, 21

    ; v22 = LDS epilogue store addr, v12 = LDS epilogue load addr
    R4_V_AND_B32_E32     28, R_IMM(15), 1
    R4_S_LSHL_B32        21, 16, R_IMM(4)
    R4_V_ADD_NC_U32_E32  22, 21, 28
    R4_V_LSHLREV_B32_E32 22, R_IMM(2), 22
    R4_V_LSHRREV_B32_E32 28, R_IMM(4), 1
    R4_V_LSHLREV_B32_E32 28, R_IMM(12), 28
    R4_V_ADD_NC_U32_E32  22, R_VSRC(22), 28

    R4_S_LSHL_B32        21, 16, R_IMM(9)
    R4_V_ADD_NC_U32_E32  12, 21, 10

    R4_S_WAIT_LOADCNT    0
    R4_V_LSHRREV_B32_E32 20, R_IMM(16), 18
    R4_V_LSHRREV_B32_E32 21, R_IMM(16), 19
    R4_V_CVT_F32_F16_E32 18, R_VSRC(18)
    R4_V_CVT_F32_F16_E32 20, R_VSRC(20)
    R4_V_CVT_F32_F16_E32 19, R_VSRC(19)
    R4_V_CVT_F32_F16_E32 21, R_VSRC(21)
    R4_S_MOV_B32_LIT     21, 0x35DF7F71             ; kOutScale
    R4_V_MUL_F32_E32     18, 21, 18
    R4_V_MUL_F32_E32     20, 21, 20
    R4_V_MUL_F32_E32     19, 21, 19
    R4_V_MUL_F32_E32     21, 21, 21

    R4_S_MOV_B32_LIT     25, 3072                   ; 768 * 4B per token in out_f32

%macro W2_EP_PASS16 4               ; acc_base, tok_off, p_base, lbl
%if %2 > 0
    R4_S_CMP_LT_U32      R_IMM(%2), 14
    R4_S_CBRANCH_SCC0    .exit
    R4_S_BARRIER
%endif
%assign _t 0
%rep 8
    R4_DS_STORE_B32      22, ((%1) + _t), (_t * 512)
%assign _t (_t + 1)
%endrep
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
%assign _p 0
%rep 2
    R4_S_ADD_CO_U32      21, 16, R_IMM((%2) + _p * 8)
    R4_S_CMP_LT_U32      21, 14
    R4_S_CBRANCH_SCC0    .%[%4]_done
    R4_S_LOAD_B32        32, 8,  (((%3) + _p) * 32) ; s32 = tok
    R4_S_LOAD_B32        33, 10, (((%3) + _p) * 32) ; s33 = w
    R4_S_LOAD_B32        35, 36, (((%3) + _p) * 32) ; s35 = slot (0..9)
    R4_DS_LOAD_B128      24, 12, (_p * 4096)
    R4_S_WAIT_DSCNT      0
    PF_FWHT128_W2
    R4_S_WAIT_KMCNT      0
    R4_V_MUL_F32_E32     24, R_VSRC(18), 24
    R4_V_MUL_F32_E32     25, R_VSRC(20), 25
    R4_V_MUL_F32_E32     26, R_VSRC(19), 26
    R4_V_MUL_F32_E32     27, R_VSRC(21), 27
    R4_V_MUL_F32_E32     24, 33, 24
    R4_V_MUL_F32_E32     25, 33, 25
    R4_V_MUL_F32_E32     26, 33, 26
    R4_V_MUL_F32_E32     27, 33, 27

    R4_S_MUL_I32         34, 32, R_IMM(10)          ; tok * 10
    R4_S_ADD_CO_U32      34, 34, 35                 ; tok * 10 + slot
    R4_S_MUL_I32         34, 34, 25                 ; (tok * 10 + slot) * 3072
    R4_S_ADD_CO_U32      30, 4,  34
    R4_S_ADD_CO_CI_U32   31, 5,  R_IMM(0)
    R4_GLOBAL_STORE_B128 10, 24, 30, 0
%assign _p (_p + 1)
%endrep
.%[%4]_done:
%endmacro

    W2_EP_PASS16         32, 0,  0, ep0
    W2_EP_PASS16         40, 16, 2, ep1
    R4_S_BRANCH          .exit

; ============================================================================
; Pre-Quantized Input Path (flags == 1): zero FWHT128, zero Inner Barriers
;   Reads exp_mid_q8[(ti * 32 + kb) * 4224] directly from L2/Infinity Cache
; ============================================================================
.w2_preq_in:
    ; Reload raw exp_mid_q8 (+0x20) and advance += ti * 135168 (32 * 4224)
    R4_S_LOAD_B64        10, 0, 32
    R4_S_WAIT_KMCNT      0
    R4_S_MOV_B32_LIT     25, 135168
    R4_S_MUL_I32         21, 3,  25
    PF_S_ADD64_U32       10, 21
    ; v9 = (lane >> 4) * 32 (amax offset inside +4096..+4223)
    R4_V_LSHRREV_B32_E32 28, R_IMM(4), 1
    R4_V_LSHLREV_B32_E32 9,  R_IMM(5), 28

    ; Prime first 2 K2=7 trellis tiles
    R4_GLOBAL_LOAD_B32   15, 3, 6, 0
    PF_S_ADD64_U32       6,  22
    R4_GLOBAL_LOAD_B32   16, 3, 6, 0
    PF_S_ADD64_U32       6,  22

    R4_S_MOV_B32         26, R_IMM(0)               ; kb = 0..31
.w2p_kb_lp:
%assign _r 48
%rep 16
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep
    R4_S_MOV_B32         27, R_IMM(0)               ; kt_pair = 0..3
    R4_S_MOV_B32         32, 10                     ; qx cursor
    R4_S_MOV_B32         33, 11

.w2p_kt_lp:
    ; --- Tile A (v15) ---
    R4_GLOBAL_LOAD_B64   20, 5, 32, 0
    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .w2p_no_a1a
    R4_GLOBAL_LOAD_B64   22, 5, 32, 256
    R4_S_WAIT_LOADCNT    3
    R4_S_BRANCH          .w2p_deca
.w2p_no_a1a:
    R4_S_WAIT_LOADCNT    2
.w2p_deca:
    PF_S_ADD64_U32       32, 46                     ; +512
    R4_DS_BPERMUTE_B32   24, 4, 15
    R4_DS_BPERMUTE_B32   25, 2, 15
    R4_DS_BPERMUTE_B32   26, 0, 15
    R4_S_WAIT_DSCNT      0
    PF_DECODE_K7_HEAD

    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC1    .w2p_tpfa
    R4_S_CMP_LT_U32      26, R_IMM(31)
    R4_S_CBRANCH_SCC0    .w2p_no_tpfa
.w2p_tpfa:
    R4_GLOBAL_LOAD_B32   15, 3, 6, 0
    PF_S_ADD64_U32       6,  22
    PF_DECODE_K7_TAIL
    R4_S_WAIT_LOADCNT    1
    R4_S_BRANCH          .w2p_wmmaa
.w2p_no_tpfa:
    PF_DECODE_K7_TAIL
    R4_S_WAIT_LOADCNT    0
.w2p_wmmaa:
    R4_V_WMMA_I32_16X16X16_I8 48, R_VSRC(20), R_VSRC(18), R_VSRC(48)
    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .w2p_tile_b
    R4_V_WMMA_I32_16X16X16_I8 56, R_VSRC(22), R_VSRC(18), R_VSRC(56)

    ; --- Tile B (v16) ---
.w2p_tile_b:
    R4_GLOBAL_LOAD_B64   20, 5, 32, 0
    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .w2p_no_a1b
    R4_GLOBAL_LOAD_B64   22, 5, 32, 256
.w2p_no_a1b:
    PF_S_ADD64_U32       32, 46
    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC1    .w2p_has_v15
    R4_S_CMP_LT_U32      26, R_IMM(31)
    R4_S_CBRANCH_SCC0    .w2p_no_v15
.w2p_has_v15:
    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .w2p_wb2
    R4_S_WAIT_LOADCNT    3
    R4_S_BRANCH          .w2p_decb
.w2p_wb2:
    R4_S_WAIT_LOADCNT    2
    R4_S_BRANCH          .w2p_decb
.w2p_no_v15:
    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .w2p_wb1
    R4_S_WAIT_LOADCNT    2
    R4_S_BRANCH          .w2p_decb
.w2p_wb1:
    R4_S_WAIT_LOADCNT    1
.w2p_decb:
    R4_DS_BPERMUTE_B32   24, 4, 16
    R4_DS_BPERMUTE_B32   25, 2, 16
    R4_DS_BPERMUTE_B32   26, 0, 16
    R4_S_WAIT_DSCNT      0
    PF_DECODE_K7_HEAD

    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC1    .w2p_tpfb
    R4_S_CMP_LT_U32      26, R_IMM(31)
    R4_S_CBRANCH_SCC0    .w2p_no_tpfb
.w2p_tpfb:
    R4_GLOBAL_LOAD_B32   16, 3, 6, 0
    PF_S_ADD64_U32       6,  22
    PF_DECODE_K7_TAIL
    R4_S_WAIT_LOADCNT    1
    R4_S_BRANCH          .w2p_wmmab
.w2p_no_tpfb:
    PF_DECODE_K7_TAIL
    R4_S_WAIT_LOADCNT    0
.w2p_wmmab:
    R4_V_WMMA_I32_16X16X16_I8 48, R_VSRC(20), R_VSRC(18), R_VSRC(48)
    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .w2p_kt_next
    R4_V_WMMA_I32_16X16X16_I8 56, R_VSRC(22), R_VSRC(18), R_VSRC(56)
.w2p_kt_next:
    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_LT_U32      27, R_IMM(4)
    R4_S_CBRANCH_SCC1    .w2p_kt_lp

    ; Dequantize & accumulate from exp_mid_q8 amax at s[32:33] (+4096)
    R4_GLOBAL_LOAD_B128  24, 9, 32, 0
    R4_GLOBAL_LOAD_B128  28, 9, 32, 16
    R4_S_WAIT_LOADCNT    0
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (48 + _t), R_VSRC(48 + _t)
    R4_V_FMAC_F32_E32    (32 + _t), R_VSRC(24 + _t), (48 + _t)
%assign _t (_t + 1)
%endrep
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (52 + _t), R_VSRC(52 + _t)
    R4_V_FMAC_F32_E32    (36 + _t), R_VSRC(28 + _t), (52 + _t)
%assign _t (_t + 1)
%endrep

    R4_S_CMP_LT_U32      R_IMM(16), 14
    R4_S_CBRANCH_SCC0    .w2p_acc_done
    R4_GLOBAL_LOAD_B128  24, 9, 32, 64
    R4_GLOBAL_LOAD_B128  28, 9, 32, 80
    R4_S_WAIT_LOADCNT    0
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (56 + _t), R_VSRC(56 + _t)
    R4_V_FMAC_F32_E32    (40 + _t), R_VSRC(24 + _t), (56 + _t)
%assign _t (_t + 1)
%endrep
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (60 + _t), R_VSRC(60 + _t)
    R4_V_FMAC_F32_E32    (44 + _t), R_VSRC(28 + _t), (60 + _t)
%assign _t (_t + 1)
%endrep
.w2p_acc_done:
    R4_S_MOV_B32_LIT     25, 4224
    PF_S_ADD64_U32       10, 25
    R4_S_ADD_CO_U32      26, 26, R_IMM(1)
    R4_S_CMP_LT_U32      26, R_IMM(32)
    R4_S_CBRANCH_SCC1    .w2p_kb_lp
    R4_S_BRANCH          .w2_epilogue

.exit:
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
