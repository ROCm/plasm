; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_moe_w2_k7.asm - RDNA4 (gfx1201) Single-Read
; Deduplicated MoE w2 Down-Reduce (K=4096 -> N=768, top-10 weighted sum)
; EXL3-INT8 K2=7 (3.5 bpw, 28 u32/tile, 112 B/tile, alternating 4/3 bits/elem,
; s(t) = (((t+1)*7)>>1) - 16 mod 896, mul24 = 0x00DCD12D, INT8 WMMA, Split-U)
;
; Supports:
;   - B = 1..8 tokens, up to 256 local experts (EP2) or 512 (TP1), top-10
;   - Non-power-of-2 N/128 = 6 via exact magic div-by-6 (0x2AAAAAAB) with Split-U
;   - Fused on-the-fly H_128(h * suh) -> INT8 LDS (double-buffered)
;   - Single coalesced 112B global_load_b32 per tile + 3 ds_bpermute_b32 (double-buffered)
;   - Accumulates weighted topk_w[t, slot] * FWHT128(dot) * svh into out_f32[split_id, t, 768]
;
; Kernarg (96B):
;   +0x00: u64 out_f32           (f32[split_u, B, 768], tok stride 3072B, split stride split_out_stride)
;   +0x08: u64 w2_trellis_base   (expert e at + e * stride_trellis; 1,376,256B for K=4096,N=768)
;   +0x10: u64 w2_suh_base       (fp16[n_experts, 4096], expert e at + e * 8192)
;   +0x18: u64 w2_svh_base       (fp16[n_experts, 768], expert e at + e * 1536)
;   +0x20: u64 exp_in_f32        (f32[B, 10, 4096], slot stride 16384B, tok stride 163840B)
;   +0x28: u64 topk_w            (f32[B, 10], tok stride 40B; pre-multiplied by routed_scale=3.16)
;   +0x30: u64 uniq_ids          (u32[max_u], 0xFFFFFFFF terminates)
;   +0x38: u64 uniq_mask         (u32[max_u], 8-bit active token mask)
;   +0x40: u64 uniq_slots        (u32[max_u], 8x 4-bit nibbles, slot in 0..9)
;   +0x48: u32 stride_trellis    (1376256)
;   +0x4C: u32 n_tok             (1..8)
;   +0x50: u32 split_u           (1..16; grid_x = (6 * split_u * (1<<split_k_shift)) * 256)
;   +0x54: u32 max_u             (e.g. 80)
;   +0x58: u32 split_out_stride  (bytes between splits, e.g. n_tok * 3072; 0 if total splits==1)
;   +0x5C: u32 split_k_shift     (0: split_k=1 [32 kb], 1: split_k=2 [16 kb], 2: split_k=4 [8 kb])
;
; Launch: block_x = 256, grid_x = (6 * split_u * (1 << split_k_shift)) * 256, lds_bytes = 4096
; VGPRs: 48 (v0..v47), max Wave32 occupancy on gfx1201
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"

RDNA4_KERNEL_DESC 256, 96, 4096, 48, 0, 0x80
times (256 - 64) db 0

; K2=7 (3.5 bpw) quad0->v24, quad1->(v29,v28,v30,v31); w0..2=v32..34, s_hi=v46
%macro DECODE_K7_HEAD 0
    R4_V_ALIGNBIT_B32    35, R_VSRC(33), R_VSRC(34), R_VSRC(46) ; v35 = u1 (bits 32..63 from p0)
    R4_V_ALIGNBIT_B32    34, R_VSRC(32), R_VSRC(33), R_VSRC(46) ; v34 = u0 (bits 0..31 from p0)
    R4_V_ALIGNBIT_B32    35, R_VSRC(34), R_VSRC(35), R_IMM(23)  ; v35 = u_mid (bits 9..40 from p0)
    ; Quad 0 (j=0..3) from u0 (v34)
    R4_V_LSHRREV_B32_E32 29, R_IMM(16), 34
    R4_V_BFE_U32         28, R_VSRC(34), R_IMM(12), R_IMM(16)
    R4_V_BFE_U32         30, R_VSRC(34), R_IMM(9),  R_IMM(16)
    R4_V_BFE_U32         31, R_VSRC(34), R_IMM(5),  R_IMM(16)
    R4_V_MUL_U32_U24_E32 29, 24, 29
    R4_V_MUL_U32_U24_E32 28, 24, 28
    R4_V_MUL_U32_U24_E32 30, 24, 30
    R4_V_MUL_U32_U24_E32 31, 24, 31
    R4_V_SAD_U8          29, R_VSRC(29), R_IMM(0), 42
    R4_V_SAD_U8          28, R_VSRC(28), R_IMM(0), 42
    R4_V_SAD_U8          30, R_VSRC(30), R_IMM(0), 42
    R4_V_SAD_U8          31, R_VSRC(31), R_IMM(0), 42
    R4_V_LSHRREV_B32_E32 29, R_IMM(2), 29
    R4_V_LSHRREV_B32_E32 28, R_IMM(2), 28
    R4_V_LSHRREV_B32_E32 30, R_IMM(2), 30
    R4_V_LSHRREV_B32_E32 31, R_IMM(2), 31
    R4_V_PERM_B32        28, R_VSRC(28), R_VSRC(29), 46
    R4_V_PERM_B32        30, R_VSRC(31), R_VSRC(30), 46
    R4_V_PERM_B32        24, R_VSRC(30), R_VSRC(28), 47
    ; Extract Quad 1 states (j=4..7)
    R4_V_BFE_U32         29, R_VSRC(34), R_IMM(2), R_IMM(16)
    R4_V_BFE_U32         28, R_VSRC(35), R_IMM(7), R_IMM(16)
    R4_V_BFE_U32         30, R_VSRC(35), R_IMM(4), R_IMM(16)
    R4_V_AND_B32_E32     31, 51, 35
%endmacro

%macro DECODE_K7_TAIL 0
    R4_V_MUL_U32_U24_E32 29, 24, 29
    R4_V_MUL_U32_U24_E32 28, 24, 28
    R4_V_MUL_U32_U24_E32 30, 24, 30
    R4_V_MUL_U32_U24_E32 31, 24, 31
    R4_V_SAD_U8          29, R_VSRC(29), R_IMM(0), 42
    R4_V_SAD_U8          28, R_VSRC(28), R_IMM(0), 42
    R4_V_SAD_U8          30, R_VSRC(30), R_IMM(0), 42
    R4_V_SAD_U8          31, R_VSRC(31), R_IMM(0), 42
    R4_V_LSHRREV_B32_E32 29, R_IMM(2), 29
    R4_V_LSHRREV_B32_E32 28, R_IMM(2), 28
    R4_V_LSHRREV_B32_E32 30, R_IMM(2), 30
    R4_V_LSHRREV_B32_E32 31, R_IMM(2), 31
    R4_V_PERM_B32        28, R_VSRC(28), R_VSRC(29), 46
    R4_V_PERM_B32        30, R_VSRC(31), R_VSRC(30), 46
    R4_V_PERM_B32        25, R_VSRC(30), R_VSRC(28), 47
%endmacro

%macro FWHT_DPP_SCRATCH 2
    R4_V_LSHLREV_B32_E32 34, R_IMM(%2), 1
%if %2 != 31
    R4_V_AND_B32_E32     34, 49, 34
%endif
    R4_V_XOR_B32_E32     28, R_VSRC(34), 24
    R4_V_XOR_B32_E32     29, R_VSRC(34), 25
    R4_V_XOR_B32_E32     30, R_VSRC(34), 26
    R4_V_XOR_B32_E32     31, R_VSRC(34), 27
    R4_V_ADD_F32_DPP     24, 24, 28, %1
    R4_V_ADD_F32_DPP     25, 25, 29, %1
    R4_V_ADD_F32_DPP     26, 26, 30, %1
    R4_V_ADD_F32_DPP     27, 27, 31, %1
%endmacro

%macro FWHT128_V24_27 0
    R4_V_ADD_F32_E32     28, R_VSRC(24), 25
    R4_V_SUB_F32_E32     29, R_VSRC(24), 25
    R4_V_ADD_F32_E32     30, R_VSRC(26), 27
    R4_V_SUB_F32_E32     31, R_VSRC(26), 27
    R4_V_ADD_F32_E32     24, R_VSRC(28), 30
    R4_V_ADD_F32_E32     25, R_VSRC(29), 31
    R4_V_SUB_F32_E32     26, R_VSRC(28), 30
    R4_V_SUB_F32_E32     27, R_VSRC(29), 31
    FWHT_DPP_SCRATCH     0x00B1, 31
    FWHT_DPP_SCRATCH     0x004E, 30
    FWHT_DPP_SCRATCH     0x0164, 29
    FWHT_DPP_SCRATCH     0x0168, 28
    R4_DS_BPERMUTE_B32   28, 42, 24
    R4_DS_BPERMUTE_B32   29, 42, 25
    R4_DS_BPERMUTE_B32   30, 42, 26
    R4_DS_BPERMUTE_B32   31, 42, 27
    R4_V_LSHLREV_B32_E32 34, R_IMM(27), 1
    R4_V_AND_B32_E32     34, 49, 34
    R4_V_XOR_B32_E32     24, R_VSRC(34), 24
    R4_V_XOR_B32_E32     25, R_VSRC(34), 25
    R4_V_XOR_B32_E32     26, R_VSRC(34), 26
    R4_V_XOR_B32_E32     27, R_VSRC(34), 27
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     24, R_VSRC(28), 24
    R4_V_ADD_F32_E32     25, R_VSRC(29), 25
    R4_V_ADD_F32_E32     26, R_VSRC(30), 26
    R4_V_ADD_F32_E32     27, R_VSRC(31), 27
%endmacro

    ; --- Geometry (Split-U x Split-K: tgid_x = s_blk * 6 + nb, nb in 0..5) ---
    R4_S_MOV_B32         21, S_TTMP9                ; s21 = tgid_x
    R4_S_MOV_B32_LIT     25, 0x2AAAAAAB             ; ceil(2^32 / 6)
    R4_S_MUL_HI_U32      41, 21, 25                 ; s41 = s_blk = tgid_x / 6 (out slice idx)
    R4_S_MUL_I32         25, 41, R_IMM(6)
    R4_S_SUB_CO_U32      15, 21, 25                 ; s15 = nb (0..5)

    R4_V_AND_B32_E32     1,  R_IMM(31), 0           ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2,  R_IMM(5),  0           ; v2 = wave (0..7)
    R4_V_READFIRSTLANE_B32 16, 2                    ; s16 = wave (0..7)

    ; Load kernargs +0x30..+0x5F
    R4_S_LOAD_B256       32, 0, 48                  ; s[32:33]=ids, s[34:35]=mask, s[36:37]=slots, s38=stride, s39=n_tok
    R4_S_LOAD_B128       52, 0, 80                  ; s52=split_u, s53=max_u, s54=split_out_stride, s55=split_k_shift
    R4_S_WAIT_KMCNT      0

    ; Decode s_blk = u_split_id * (1 << split_k_shift) + k_split_id
    R4_S_MOV_B32         21, R_IMM(1)
    R4_S_LSHL_B32        21, 21, 55                 ; 1 << split_k_shift
    R4_S_SUB_CO_U32      21, 21, R_IMM(1)           ; k_split_mask
    R4_S_AND_B32         56, 41, 21                 ; s56 = k_split_id
    R4_S_LSHR_B32        57, 41, 55                 ; s57 = u_split_id (starting u)
    R4_S_LSHR_B32        58, R_IMM(32), 55          ; s58 = kb_per_split = 32 >> split_k_shift (32, 16, or 8)
    R4_S_MUL_I32         56, 56, 58                 ; s56 = kb_start = k_split_id * kb_per_split

    ; Precompute K2=7 per-lane addresses:
    ;   v3 = min(lane, 27) * 4 (global_load_b32, 112B tile, zero OOB)
    ;   p0 = (lane == 0) ? 883 : (28 * lane - 13)
    ;   i0 = p0 >> 5, i1 = (i0 == 27) ? 0 : i0 + 1, i2 = (i1 == 27) ? 0 : i1 + 1
    ;   v4 = i0 * 4 (bp0), v2 = i1 * 4 (bp1), v0 = i2 * 4 (bp2)
    ;   v46 = s_hi = 32 - (p0 & 31) in {1,5,9,13,17,21,25,29}
    R4_V_MIN_U32_E32     3, R_IMM(27), 1
    R4_V_LSHLREV_B32_E32 3, R_IMM(2),  3            ; v3 = min(lane, 27) * 4

    R4_V_MUL_LO_U32      28, R_VSRC(1), R_IMM(28)   ; 28 * lane
    R4_V_MOV_B32_E32     29, R_IMM(13)
    R4_V_SUB_NC_U32_E32  28, R_VSRC(28), 29         ; 28 * lane - 13
    R4_V_MOV_B32_LIT     29, 883
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1                ; lane == 0?
    R4_V_CNDMASK_B32_E32 28, R_VSRC(28), 29         ; v28 = p0

    R4_V_AND_B32_E32     29, R_IMM(31), 28          ; rem = p0 & 31
    R4_V_SUB_NC_U32_E32  46, R_IMM(32), 29          ; v46 = s_hi = 32 - rem

    R4_V_LSHRREV_B32_E32 4,  R_IMM(5), 28           ; v4 = i0 (0..27)
    R4_V_MOV_B32_E32     29, R_IMM(0)

    R4_V_ADD_NC_U32_E32  2,  R_IMM(1), 4
    R4_V_CMP_EQ_U32_E32  R_IMM(27), 4
    R4_V_CNDMASK_B32_E32 2,  R_VSRC(2), 29          ; v2 = i1 (0..27)

    R4_V_ADD_NC_U32_E32  0,  R_IMM(1), 2
    R4_V_CMP_EQ_U32_E32  R_IMM(27), 2
    R4_V_CNDMASK_B32_E32 0,  R_VSRC(0), 29          ; v0 = i2 (0..27)

    R4_V_LSHLREV_B32_E32 4,  R_IMM(2), 4            ; v4 = bp0 = i0 * 4
    R4_V_LSHLREV_B32_E32 2,  R_IMM(2), 2            ; v2 = bp1 = i1 * 4
    R4_V_LSHLREV_B32_E32 0,  R_IMM(2), 0            ; v0 = bp2 = i2 * 4

    ; v5 = WMMA A LDS load base: (lane & 7) * 16 + (lane >> 4) * 8
    R4_V_AND_B32_E32     5,  R_IMM(7), 1
    R4_V_LSHLREV_B32_E32 5,  R_IMM(4), 5
    R4_V_LSHRREV_B32_E32 28, R_IMM(4), 1
    R4_V_LSHLREV_B32_E32 28, R_IMM(3), 28
    R4_V_ADD_NC_U32_E32  5,  R_VSRC(5), 28

    R4_V_LSHLREV_B32_E32 6,  R_IMM(3), 1            ; v6 = lane * 8

    ; v7 = LDS qx store addr: (lane >> 2) * 128 + wave * 16 + (lane & 3) * 4
    R4_V_LSHRREV_B32_E32 7,  R_IMM(2), 1
    R4_V_LSHLREV_B32_E32 7,  R_IMM(7), 7
    R4_S_LSHL_B32        21, 16, R_IMM(4)
    R4_V_ADD_NC_U32_E32  7,  21, 7
    R4_V_AND_B32_E32     28, R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 28, R_IMM(2), 28
    R4_V_ADD_NC_U32_E32  7,  R_VSRC(7), 28

    ; v44 = LDS scale store addr: 1024 + wave * 4
    R4_S_LSHL_B32        21, 16, R_IMM(2)
    R4_V_MOV_B32_LIT     28, 1024
    R4_V_ADD_NC_U32_E32  44, 21, 28

    R4_V_LSHLREV_B32_E32 40, R_IMM(4), 1            ; v40 = lane * 16
    R4_V_XOR_B32_E32     42, R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 42, R_IMM(2),  42          ; v42 = (lane ^ 16) * 4
    R4_V_MOV_B32_E32     45, R_IMM(0)               ; v45 = LDS double-buffer base (0 or 2048)

    ; Constants (SGPRs)
    R4_S_MOV_B32_LIT     24, 0x00DCD12D             ; EXL3-INT8 mul24
    R4_S_MOV_B32_LIT     22, 5376                   ; k_stride_bytes = (768/16) * 112 = 48 * 112
    R4_S_MOV_B32_LIT     28, 256                    ; suh kb step
    R4_S_MOV_B32_LIT     29, 512                    ; exp_in_f32 kb step
    R4_S_MOV_B32_LIT     42, 515                    ; 3 + (128 << 2) -> direct i8 in low byte
    R4_S_MOV_B32_LIT     43, 0x7FFFFFFF             ; abs mask
    R4_S_MOV_B32_LIT     44, 0x42FDFF7D             ; 126.999f
    R4_S_MOV_B32_LIT     45, 0x2B8CBCCC             ; 1e-12f
    R4_S_MOV_B32_LIT     46, 0x00000400             ; perm0
    R4_S_MOV_B32_LIT     47, 0x05040100             ; perm1
    R4_S_MOV_B32_LIT     48, 128                    ; LDS kt_sub stride
    R4_S_MOV_B32_LIT     49, 0x80000000             ; FP32 sign bit mask
    R4_S_MOV_B32_LIT     50, 2048                   ; LDS double-buffer flip mask
    R4_S_MOV_B32_LIT     51, 0xFFFF                 ; 16-bit mask for st7

    ; s30 = kb_start * 8 * 5376 + nb * 896 + wave * 112 (constant intra-expert trellis offset)
    R4_S_MOV_B32_LIT     21, 43008                  ; 8 * 5376 bytes per kb
    R4_S_MUL_I32         30, 56, 21                 ; kb_start * 43008
    R4_S_MOV_B32_LIT     21, 896
    R4_S_MUL_I32         25, 15, 21                 ; nb * 896 (8 tiles * 112B)
    R4_S_ADD_CO_U32      30, 30, 25
    R4_S_MOV_B32_LIT     21, 112
    R4_S_MUL_I32         21, 16, 21                 ; wave * 112
    R4_S_ADD_CO_U32      30, 30, 21

    ; Zero final output accumulators v36..v39 (for wave = token t)
    R4_V_MOV_B32_E32     36, R_IMM(0)
    R4_V_MOV_B32_E32     37, R_IMM(0)
    R4_V_MOV_B32_E32     38, R_IMM(0)
    R4_V_MOV_B32_E32     39, R_IMM(0)

    R4_S_MOV_B32         20, 57                     ; s20 = u = u_split_id
    R4_S_CMP_LT_U32      20, 53
    R4_S_CBRANCH_SCC0    .u_done

.u_loop:
    R4_S_LSHL_B32        21, 20, R_IMM(2)
    R4_S_ADD_CO_U32      4,  32, 21
    R4_S_ADD_CO_CI_U32   5,  33, R_IMM(0)
    R4_S_LOAD_B32        12, 4,  0                  ; s12 = e
    R4_S_ADD_CO_U32      4,  34, 21
    R4_S_ADD_CO_CI_U32   5,  35, R_IMM(0)
    R4_S_LOAD_B32        13, 4,  0                  ; s13 = mask
    R4_S_ADD_CO_U32      4,  36, 21
    R4_S_ADD_CO_CI_U32   5,  37, R_IMM(0)
    R4_S_LOAD_B32        14, 4,  0                  ; s14 = slots
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32_LIT     21, 0xFFFFFFFF
    R4_S_CMP_EQ_U32      12, 21
    R4_S_CBRANCH_SCC1    .u_done
    R4_S_CMP_EQ_U32      13, R_IMM(0)
    R4_S_CBRANCH_SCC1    .u_next

    R4_S_LOAD_B64        6,  0, 8                   ; w2_trellis_base
    R4_S_LOAD_B64        8,  0, 16                  ; w2_suh_base
    R4_S_LOAD_B64        10, 0, 32                  ; exp_in_f32
    R4_S_WAIT_KMCNT      0

    ; Resolve expert w2 trellis VA (see M5_STRIDE_PTR_TABLE in m5_consts.inc)
    R4_S_CMP_EQ_U32      38, R_IMM(1)
    R4_S_CBRANCH_SCC0    .w2_tr_contig
    R4_S_LSHL_B32        21, 12, R_IMM(3)
    R4_S_ADD_CO_U32      6,  6,  21
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_S_LOAD_B64        6,  6,  0
    R4_S_WAIT_KMCNT      0
    R4_S_MOV_B32_LIT     21, 1179648                ; M5_EXP_W1_TR_STRIDE
    R4_S_BRANCH          .w2_tr_intra
.w2_tr_contig:
    R4_S_MUL_I32         21, 12, 38
.w2_tr_intra:
    R4_S_ADD_CO_U32      21, 21, 30
    R4_S_ADD_CO_U32      6,  6,  21
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)

    ; suh += e * 8192 + kb_start * 256
    R4_S_LSHL_B32        21, 12, R_IMM(13)
    R4_S_LSHL_B32        25, 56, R_IMM(8)
    R4_S_ADD_CO_U32      21, 21, 25
    R4_S_ADD_CO_U32      8,  8,  21
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)

    ; slot for wave t = (slots >> (wave * 4)) & 15
    R4_S_LSHL_B32        21, 16, R_IMM(2)
    R4_S_LSHR_B32        31, 14, 21
    R4_S_AND_B32         31, 31, R_IMM(15)          ; s31 = slot (0..9)

    ; exp_in += wave * 163840 + slot * 16384 + kb_start * 512
    R4_S_MOV_B32_LIT     21, 163840
    R4_S_MUL_I32         21, 16, 21
    R4_S_LSHL_B32        25, 31, R_IMM(14)
    R4_S_ADD_CO_U32      21, 21, 25
    R4_S_LSHL_B32        25, 56, R_IMM(9)
    R4_S_ADD_CO_U32      21, 21, 25
    R4_S_ADD_CO_U32      10, 10, 21
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

    ; Zero 8 expert outer FP32 accumulators v8..v15
%assign _r 8
%rep 8
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    R4_S_MOV_B32         26, R_IMM(0)               ; kb = 0..31 (K = 4096 = 32 * 128)

.kb_loop:
    R4_S_BITCMP1_B32     13, 16
    R4_S_CBRANCH_SCC0    .skip_rot

    R4_GLOBAL_LOAD_B128  24, 40, 10, 0
    R4_GLOBAL_LOAD_B64   28, 6,  8,  0
    R4_GLOBAL_LOAD_B32   47, 3,  6,  0
    R4_S_ADD_CO_U32      6,  6,  22
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_GLOBAL_LOAD_B32   43, 3,  6,  0
    R4_S_ADD_CO_U32      6,  6,  22
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_S_WAIT_LOADCNT    2

    R4_V_LSHRREV_B32_E32 30, R_IMM(16), 28
    R4_V_LSHRREV_B32_E32 31, R_IMM(16), 29
    R4_V_CVT_F32_F16_E32 28, R_VSRC(28)
    R4_V_CVT_F32_F16_E32 30, R_VSRC(30)
    R4_V_CVT_F32_F16_E32 29, R_VSRC(29)
    R4_V_CVT_F32_F16_E32 31, R_VSRC(31)

    R4_V_MUL_F32_E32     24, R_VSRC(28), 24
    R4_V_MUL_F32_E32     25, R_VSRC(30), 25
    R4_V_MUL_F32_E32     26, R_VSRC(29), 26
    R4_V_MUL_F32_E32     27, R_VSRC(31), 27

    FWHT128_V24_27

    ; Wave-wide amax
    R4_V_AND_B32_E32     28, 43, 24
    R4_V_AND_B32_E32     29, 43, 25
    R4_V_AND_B32_E32     30, 43, 26
    R4_V_AND_B32_E32     31, 43, 27
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 29
    R4_V_MAX_NUM_F32_E32 30, R_VSRC(30), 31
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 30
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x00B1
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x004E
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x0164
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x0168
    R4_DS_BPERMUTE_B32   29, 42, 28
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 29
    R4_V_MAX_NUM_F32_E32 28, 45, 28

    ; Store amax (lane 0 only)
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 23, S_VCC_LO
    R4_DS_STORE_B32      44, 28, 0
    R4_S_MOV_B32         S_EXEC_LO, 23

    ; Quantize -> packed i8x4
    R4_V_RCP_F32_E32     29, R_VSRC(28)
    R4_V_MUL_F32_E32     29, 44, 29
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
    R4_V_PERM_B32        30, R_VSRC(25), R_VSRC(24), 46
    R4_V_PERM_B32        31, R_VSRC(27), R_VSRC(26), 46
    R4_V_PERM_B32        30, R_VSRC(31), R_VSRC(30), 47
    R4_DS_STORE_B32      7,  30, 0
    R4_S_BRANCH          .after_rot

.skip_rot:
    R4_GLOBAL_LOAD_B32   47, 3, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
    R4_GLOBAL_LOAD_B32   43, 3, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
.after_rot:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_S_ADD_CO_U32      8,  8,  28
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 29
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

    ; Zero inner INT32 WMMA accumulators v16..v23
%assign _r 16
%rep 8
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    R4_S_MOV_B32         27, R_IMM(0)               ; kt_pair = 0..3
    R4_V_MOV_B32_E32     41, R_VSRC(5)

.kt_loop:
    ; --- Tile A (v47) ---
    R4_S_WAIT_LOADCNT    1
    R4_DS_BPERMUTE_B32   32, 4, 47                  ; w0 = tw[i0]
    R4_DS_BPERMUTE_B32   33, 2, 47                  ; w1 = tw[i1]
    R4_DS_BPERMUTE_B32   34, 0, 47                  ; w2 = tw[i2]
    R4_DS_LOAD_B64       26, 41, 0
    R4_S_WAIT_DSCNT      1

    DECODE_K7_HEAD

    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC0    .no_tpf_a
    R4_GLOBAL_LOAD_B32   47, 3, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
.no_tpf_a:

    DECODE_K7_TAIL
    R4_S_WAIT_DSCNT      0
    R4_V_WMMA_I32_16X16X16_I8 16, R_VSRC(26), R_VSRC(24), R_VSRC(16)
    R4_V_ADD_NC_U32_E32  41, 48, 41

    ; --- Tile B (v43) ---
    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC0    .wait_b0
    R4_S_WAIT_LOADCNT    1
    R4_S_BRANCH          .wait_b_ok
.wait_b0:
    R4_S_WAIT_LOADCNT    0
.wait_b_ok:
    R4_DS_BPERMUTE_B32   32, 4, 43
    R4_DS_BPERMUTE_B32   33, 2, 43
    R4_DS_BPERMUTE_B32   34, 0, 43
    R4_DS_LOAD_B64       26, 41, 0
    R4_S_WAIT_DSCNT      1

    DECODE_K7_HEAD

    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC0    .no_tpf_b
    R4_GLOBAL_LOAD_B32   43, 3, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
.no_tpf_b:

    DECODE_K7_TAIL
    R4_S_WAIT_DSCNT      0
    R4_V_WMMA_I32_16X16X16_I8 16, R_VSRC(26), R_VSRC(24), R_VSRC(16)
    R4_V_ADD_NC_U32_E32  41, 48, 41

    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_LT_U32      27, R_IMM(4)
    R4_S_CBRANCH_SCC1    .kt_loop

    ; Fold 128-K int32 WMMA sums into FP32 v8..v15 (see k_m5_exl3_k12.asm)
    R4_DS_LOAD_B128      24, 45, 1024
    R4_DS_LOAD_B128      28, 45, 1040
    R4_S_WAIT_DSCNT      0
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (16 + _t), R_VSRC(16 + _t)
    R4_V_FMAC_F32_E32    (8 + _t),  R_VSRC(24 + _t), (16 + _t)
%assign _t (_t + 1)
%endrep
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (20 + _t), R_VSRC(20 + _t)
    R4_V_FMAC_F32_E32    (12 + _t), R_VSRC(28 + _t), (20 + _t)
%assign _t (_t + 1)
%endrep

    R4_V_XOR_B32_E32     5,  50, 5
    R4_V_XOR_B32_E32     7,  50, 7
    R4_V_XOR_B32_E32     44, 50, 44
    R4_V_XOR_B32_E32     45, 50, 45
    R4_S_ADD_CO_U32      26, 26, R_IMM(1)
    R4_S_CMP_LT_U32      26, 58                     ; kb < kb_per_split (32, 16, or 8)
    R4_S_CBRANCH_SCC1    .kb_loop

    R4_S_BARRIER

    ; ========================================================================
    ; Expert Epilogue: Lanes 0..15 hold full K-reduced tok 0..7 -> LDS -> FWHT128
    ; ========================================================================
    R4_V_CMP_GT_U32_E32  R_IMM(16), 1
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .lds_skip

    R4_S_LSHL_B32        21, 16, R_IMM(4)
    R4_V_ADD_NC_U32_E32  29, 21, 1
    R4_V_LSHLREV_B32_E32 29, R_IMM(2), 29

%assign _t 0
%rep 8
    R4_S_BITCMP1_B32     13, R_IMM(_t)
    R4_S_CBRANCH_SCC0    .skip_st_%[_t]
    R4_DS_STORE_B32      29, (8 + _t), (_t * 512)
.skip_st_%[_t]:
%assign _t (_t + 1)
%endrep

.lds_skip:
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_S_BITCMP1_B32     13, 16
    R4_S_CBRANCH_SCC0    .u_barrier

    R4_S_LSHL_B32        21, 16, R_IMM(9)
    R4_V_ADD_NC_U32_E32  29, 21, 40
    R4_DS_LOAD_B128      24, 29, 0

    ; Prefetch w2_svh_base (+ e*1536 + nb*256) & topk_w (+ wave*40 + slot*4) BEFORE FWHT128
    R4_S_LOAD_B64        4,  0, 24                  ; w2_svh_base
    R4_S_LOAD_B64        10, 0, 40                  ; topk_w
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32_LIT     21, 1536                   ; 768 * 2
    R4_S_MUL_I32         21, 12, 21                 ; e * 1536
    R4_S_LSHL_B32        25, 15, R_IMM(8)           ; nb * 256
    R4_S_ADD_CO_U32      21, 21, 25
    R4_S_ADD_CO_U32      4,  4,  21
    R4_S_ADD_CO_CI_U32   5,  5,  R_IMM(0)
    R4_GLOBAL_LOAD_B64   16, 6,  4, 0

    R4_S_MUL_I32         21, 16, R_IMM(40)          ; wave * 40 (10 * 4)
    R4_S_LSHL_B32        25, 31, R_IMM(2)           ; slot * 4
    R4_S_ADD_CO_U32      21, 21, 25
    R4_S_ADD_CO_U32      10, 10, 21
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_LOAD_B32        21, 10, 0                  ; s21 = topk_w[wave, slot]

    R4_S_WAIT_DSCNT      0
    FWHT128_V24_27
    R4_S_WAIT_KMCNT      0
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHRREV_B32_E32 30, R_IMM(16), 16
    R4_V_LSHRREV_B32_E32 31, R_IMM(16), 17
    R4_V_CVT_F32_F16_E32 28, R_VSRC(16)
    R4_V_CVT_F32_F16_E32 30, R_VSRC(30)
    R4_V_CVT_F32_F16_E32 29, R_VSRC(17)
    R4_V_CVT_F32_F16_E32 31, R_VSRC(31)

    ; scale = topk_w * kOutScale (0x35DF7F71) -> v32
    R4_V_MOV_B32_LIT     32, 0x35DF7F71
    R4_V_MUL_F32_E32     32, 21, 32
    R4_V_MUL_F32_E32     28, R_VSRC(32), 28
    R4_V_MUL_F32_E32     30, R_VSRC(32), 30
    R4_V_MUL_F32_E32     29, R_VSRC(32), 29
    R4_V_MUL_F32_E32     31, R_VSRC(32), 31

    R4_V_FMAC_F32_E32    36, R_VSRC(28), 24
    R4_V_FMAC_F32_E32    37, R_VSRC(30), 25
    R4_V_FMAC_F32_E32    38, R_VSRC(29), 26
    R4_V_FMAC_F32_E32    39, R_VSRC(31), 27

.u_barrier:
    R4_S_BARRIER
.u_next:
    R4_S_ADD_CO_U32      20, 20, 52                 ; u += split_u
    R4_S_CMP_LT_U32      20, 53                     ; u < max_u?
    R4_S_CBRANCH_SCC1    .u_loop

.u_done:
    R4_S_CMP_LT_U32      16, 39                     ; wave < n_tok?
    R4_S_CBRANCH_SCC0    .exit

    R4_S_LOAD_B64        4, 0, 0                    ; out_f32
    R4_S_WAIT_KMCNT      0

    ; out_f32 + split_id * split_out_stride + wave * 3072 + nb * 512
    R4_S_MOV_B32_LIT     21, 3072                   ; 768 * 4
    R4_S_MUL_I32         21, 16, 21
    R4_S_LSHL_B32        25, 15, R_IMM(9)           ; nb * 512
    R4_S_ADD_CO_U32      21, 21, 25
    R4_S_MUL_I32         25, 41, 54                 ; split_id * split_out_stride
    R4_S_ADD_CO_U32      21, 21, 25
    R4_S_ADD_CO_U32      4,  4,  21
    R4_S_ADD_CO_CI_U32   5,  5,  R_IMM(0)
    R4_GLOBAL_STORE_B128 40, 36, 4, 0

.exit:
    R4_S_ENDPGM
