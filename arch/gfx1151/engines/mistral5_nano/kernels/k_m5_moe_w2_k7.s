// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

// ============================================================================
// arch/gfx1151/engines/mistral5_nano/kernels/k_m5_moe_w2_k7.s
// Native RDNA 3.5 (gfx1151) Single-Read Deduplicated MoE w2 Down-Reduce
// (K=4096 -> N=768, top-10 weighted sum, Split-U x Split-K)
// EXL3-INT8 K2=7 (3.5 bpw, 28 u32/tile, 112 B/tile) using 4-VGPR
// v_wmma_i32_16x16x16_iu8.
//
// Exact kernarg ABI & math parity with arch/gfx1201/engines/mistral5_nano/kernels/k_m5_moe_w2_k7.asm:
//   +0x00: u64 out_f32           (f32[split_u*split_k, B, 768])
//   +0x08: u64 w2_trellis_base   (expert e at + e * stride_trellis; 1,376,256B)
//   +0x10: u64 w2_suh_base       (fp16[n_experts, 4096])
//   +0x18: u64 w2_svh_base       (fp16[n_experts, 768])
//   +0x20: u64 exp_in_f32        (f32[B, 10, 4096])
//   +0x28: u64 topk_w            (f32[B, 10])
//   +0x30: u64 uniq_ids          (u32[max_u], 0xFFFFFFFF terminates)
//   +0x38: u64 uniq_mask         (u32[max_u], 8-bit active token mask)
//   +0x40: u64 uniq_slots        (u32[max_u], 8x 4-bit nibbles, slot in 0..9)
//   +0x48: u32 stride_trellis    (1376256)
//   +0x4C: u32 n_tok             (1..8)
//   +0x50: u32 split_u           (1..16)
//   +0x54: u32 max_u             (e.g. 80)
//   +0x58: u32 split_out_stride  (bytes between splits)
//   +0x5C: u32 split_k_shift     (0: split_k=1, 1: split_k=2, 2: split_k=4)
//
// Launch: block_x = 256, grid_x = (6 * split_u * (1 << split_k_shift)) * 256, lds_bytes = 4096
// VGPRs: 53 (v0..v52 -> 56 alloc), SGPRs: 60 (s0..s59)
// ============================================================================
.amdgcn_target "amdgcn-amd-amdhsa--gfx1151"
.text
.globl k_m5_moe_w2_k7
.p2align 8
.type k_m5_moe_w2_k7,@function
k_m5_moe_w2_k7:

.macro DECODE_K7_HEAD
    v_alignbit_b32      v35, v33, v34, v46
    v_alignbit_b32      v34, v32, v33, v46
    v_alignbit_b32      v35, v34, v35, 23
    // Quad 0 (j=0..3) from u0 (v34)
    v_lshrrev_b32_e32   v29, 16, v34
    v_bfe_u32           v28, v34, 12, 16
    v_bfe_u32           v30, v34, 9,  16
    v_bfe_u32           v31, v34, 5,  16
    v_mul_u32_u24_e32   v29, s24, v29
    v_mul_u32_u24_e32   v28, s24, v28
    v_mul_u32_u24_e32   v30, s24, v30
    v_mul_u32_u24_e32   v31, s24, v31
    v_sad_u8            v29, v29, 0, s42
    v_sad_u8            v28, v28, 0, s42
    v_sad_u8            v30, v30, 0, s42
    v_sad_u8            v31, v31, 0, s42
    v_lshrrev_b32_e32   v29, 2, v29
    v_lshrrev_b32_e32   v28, 2, v28
    v_lshrrev_b32_e32   v30, 2, v30
    v_lshrrev_b32_e32   v31, 2, v31
    v_perm_b32          v28, v28, v29, s46
    v_perm_b32          v30, v31, v30, s46
    v_perm_b32          v24, v30, v28, s47
    // Extract Quad 1 states (j=4..7)
    v_bfe_u32           v29, v34, 2, 16
    v_bfe_u32           v28, v35, 7, 16
    v_bfe_u32           v30, v35, 4, 16
    v_and_b32_e32       v31, s51, v35
.endm

.macro DECODE_K7_TAIL
    v_mul_u32_u24_e32   v29, s24, v29
    v_mul_u32_u24_e32   v28, s24, v28
    v_mul_u32_u24_e32   v30, s24, v30
    v_mul_u32_u24_e32   v31, s24, v31
    v_sad_u8            v29, v29, 0, s42
    v_sad_u8            v28, v28, 0, s42
    v_sad_u8            v30, v30, 0, s42
    v_sad_u8            v31, v31, 0, s42
    v_lshrrev_b32_e32   v29, 2, v29
    v_lshrrev_b32_e32   v28, 2, v28
    v_lshrrev_b32_e32   v30, 2, v30
    v_lshrrev_b32_e32   v31, 2, v31
    v_perm_b32          v28, v28, v29, s46
    v_perm_b32          v30, v31, v30, s46
    v_perm_b32          v25, v30, v28, s47
.endm

.macro FWHT_DPP_SCRATCH sh, dpp_mod:vararg
    v_lshlrev_b32_e32   v34, \sh, v1
  .if \sh != 31
    v_and_b32_e32       v34, s49, v34
  .endif
    v_xor_b32_e32       v28, v34, v24
    v_xor_b32_e32       v29, v34, v25
    v_xor_b32_e32       v30, v34, v26
    v_xor_b32_e32       v31, v34, v27
    v_add_f32_dpp       v24, v24, v28 \dpp_mod row_mask:0xf bank_mask:0xf
    v_add_f32_dpp       v25, v25, v29 \dpp_mod row_mask:0xf bank_mask:0xf
    v_add_f32_dpp       v26, v26, v30 \dpp_mod row_mask:0xf bank_mask:0xf
    v_add_f32_dpp       v27, v27, v31 \dpp_mod row_mask:0xf bank_mask:0xf
.endm

.macro FWHT128_V24_27
    v_add_f32_e32       v28, v24, v25
    v_sub_f32_e32       v29, v24, v25
    v_add_f32_e32       v30, v26, v27
    v_sub_f32_e32       v31, v26, v27
    v_add_f32_e32       v24, v28, v30
    v_add_f32_e32       v25, v29, v31
    v_sub_f32_e32       v26, v28, v30
    v_sub_f32_e32       v27, v29, v31
    FWHT_DPP_SCRATCH    31, quad_perm:[1,0,3,2]
    FWHT_DPP_SCRATCH    30, quad_perm:[2,3,0,1]
    FWHT_DPP_SCRATCH    29, row_xmask:4
    FWHT_DPP_SCRATCH    28, row_xmask:8
    ds_bpermute_b32     v28, v42, v24
    ds_bpermute_b32     v29, v42, v25
    ds_bpermute_b32     v30, v42, v26
    ds_bpermute_b32     v31, v42, v27
    v_lshlrev_b32_e32   v34, 27, v1
    v_and_b32_e32       v34, s49, v34
    v_xor_b32_e32       v24, v34, v24
    v_xor_b32_e32       v25, v34, v25
    v_xor_b32_e32       v26, v34, v26
    v_xor_b32_e32       v27, v34, v27
    s_waitcnt           lgkmcnt(0)
    v_add_f32_e32       v24, v28, v24
    v_add_f32_e32       v25, v29, v25
    v_add_f32_e32       v26, v30, v26
    v_add_f32_e32       v27, v31, v27
.endm

    // --- Geometry (s2 = tgid_x on gfx1151): tgid_x = s_blk * 6 + nb ---
    s_mov_b32           s21, s2
    s_mov_b32           s25, 0x2AAAAAAB             // ceil(2^32 / 6)
    s_mul_hi_u32        s41, s21, s25               // s41 = s_blk = tgid_x / 6
    s_mul_i32           s25, s41, 6
    s_sub_u32           s15, s21, s25               // s15 = nb (0..5)

    v_and_b32_e32       v1, 31, v0                  // v1 = lane (0..31)
    v_lshrrev_b32_e32   v2, 5, v0                   // v2 = wave (0..7)
    v_readfirstlane_b32 s16, v2                     // s16 = wave (0..7)

    // Load kernargs +0x30..+0x5F
    s_load_b256         s[32:39], s[0:1], 0x30      // ids, mask, slots, stride, n_tok
    s_load_b128         s[52:55], s[0:1], 0x50      // split_u, max_u, split_out_stride, split_k_shift
    s_waitcnt           lgkmcnt(0)

    // Decode s_blk = u_split_id * (1 << split_k_shift) + k_split_id
    s_lshl_b32          s21, 1, s55
    s_sub_u32           s21, s21, 1                 // k_split_mask
    s_and_b32           s56, s41, s21               // k_split_id
    s_lshr_b32          s57, s41, s55               // u_split_id
    s_lshr_b32          s58, 32, s55                // kb_per_split = 32 >> split_k_shift
    s_mul_i32           s56, s56, s58               // kb_start

    // Precompute K2=7 per-lane addresses
    v_min_u32_e32       v3, 27, v1
    v_lshlrev_b32_e32   v3, 2, v3                   // v3 = min(lane, 27) * 4

    v_mul_lo_u32        v28, v1, 28
    v_mov_b32_e32       v29, 13
    v_sub_nc_u32_e32    v28, v28, v29
    v_mov_b32_e32       v29, 883
    v_cmp_eq_u32_e32    vcc_lo, 0, v1
    v_cndmask_b32_e32   v28, v28, v29, vcc_lo       // p0

    v_and_b32_e32       v29, 31, v28                // rem = p0 & 31
    v_sub_nc_u32_e32    v46, 32, v29                // s_hi = 32 - rem

    v_lshrrev_b32_e32   v4, 5, v28                  // i0
    v_mov_b32_e32       v29, 0

    v_add_nc_u32_e32    v2, 1, v4
    v_cmp_eq_u32_e32    vcc_lo, 27, v4
    v_cndmask_b32_e32   v2, v2, v29, vcc_lo         // i1

    v_add_nc_u32_e32    v0, 1, v2
    v_cmp_eq_u32_e32    vcc_lo, 27, v2
    v_cndmask_b32_e32   v0, v0, v29, vcc_lo         // i2

    v_lshlrev_b32_e32   v4, 2, v4                   // bp0 = i0 * 4
    v_lshlrev_b32_e32   v2, 2, v2                   // bp1 = i1 * 4
    v_lshlrev_b32_e32   v0, 2, v0                   // bp2 = i2 * 4

    // v5 = gfx1151 WMMA A LDS load base: (lane & 7) * 16 (16B aligned)
    v_and_b32_e32       v5, 7, v1
    v_lshlrev_b32_e32   v5, 4, v5

    // v52 = gfx1151 LDS scale load base: (lane >> 4) * 4
    v_lshrrev_b32_e32   v52, 4, v1
    v_lshlrev_b32_e32   v52, 2, v52

    v_lshlrev_b32_e32   v6, 3, v1                   // v6 = lane * 8

    // v7 = LDS qx store addr: (lane >> 2) * 128 + wave * 16 + (lane & 3) * 4
    v_lshrrev_b32_e32   v7, 2, v1
    v_lshlrev_b32_e32   v7, 7, v7
    s_lshl_b32          s21, s16, 4
    v_add_nc_u32_e32    v7, s21, v7
    v_and_b32_e32       v28, 3, v1
    v_lshlrev_b32_e32   v28, 2, v28
    v_add_nc_u32_e32    v7, v7, v28

    // v44 = LDS scale store addr: 1024 + wave * 4
    s_lshl_b32          s21, s16, 2
    v_mov_b32_e32       v28, 1024
    v_add_nc_u32_e32    v44, s21, v28

    v_lshlrev_b32_e32   v40, 4, v1                  // v40 = lane * 16
    v_xor_b32_e32       v42, 16, v1
    v_lshlrev_b32_e32   v42, 2, v42                 // v42 = (lane ^ 16) * 4

    // Constants
    s_mov_b32           s24, 0x00DCD12D
    s_mov_b32           s22, 5376                   // (768/16) * 112
    s_mov_b32           s28, 256
    s_mov_b32           s29, 512
    s_mov_b32           s42, 515
    s_mov_b32           s43, 0x7FFFFFFF
    s_mov_b32           s44, 0x42FDFF7D
    s_mov_b32           s45, 0x2B8CBCCC
    s_mov_b32           s46, 0x00000400
    s_mov_b32           s47, 0x05040100
    s_mov_b32           s48, 128
    s_mov_b32           s49, 0x80000000
    s_mov_b32           s50, 2048
    s_mov_b32           s51, 0xFFFF
    s_mov_b32           s59, 0xFFFF0000             // hi-16 lane mask for gfx1151 WMMA B

    // s30 = kb_start * 43008 + nb * 896 + wave * 112
    s_mul_i32           s30, s56, 43008
    s_mul_i32           s25, s15, 896
    s_add_u32           s30, s30, s25
    s_mul_i32           s21, s16, 112
    s_add_u32           s30, s30, s21

    // Zero final output accumulators v36..v39 (for wave = token t)
    v_mov_b32_e32       v36, 0
    v_mov_b32_e32       v37, 0
    v_mov_b32_e32       v38, 0
    v_mov_b32_e32       v39, 0

    s_mov_b32           s20, s57                    // u = u_split_id
    s_cmp_lt_u32        s20, s53
    s_cbranch_scc0      .Lu_done

.Lu_loop:
    s_lshl_b32          s21, s20, 2
    s_add_u32           s4, s32, s21
    s_addc_u32          s5, s33, 0
    s_load_b32          s12, s[4:5], 0              // s12 = e
    s_add_u32           s4, s34, s21
    s_addc_u32          s5, s35, 0
    s_load_b32          s13, s[4:5], 0              // s13 = mask
    s_add_u32           s4, s36, s21
    s_addc_u32          s5, s37, 0
    s_load_b32          s14, s[4:5], 0              // s14 = slots
    s_waitcnt           lgkmcnt(0)

    s_cmp_eq_u32        s12, -1
    s_cbranch_scc1      .Lu_done
    s_cmp_eq_u32        s13, 0
    s_cbranch_scc1      .Lu_next

    s_load_b64          s[6:7],   s[0:1], 0x08      // w2_trellis_base
    s_load_b64          s[8:9],   s[0:1], 0x10      // w2_suh_base
    s_load_b64          s[10:11], s[0:1], 0x20      // exp_in_f32
    s_waitcnt           lgkmcnt(0)

    // trellis += e * stride_trellis + s30
    s_mul_i32           s21, s12, s38
    s_add_u32           s21, s21, s30
    s_add_u32           s6, s6, s21
    s_addc_u32          s7, s7, 0

    // suh += e * 8192 + kb_start * 256
    s_lshl_b32          s21, s12, 13
    s_lshl_b32          s25, s56, 8
    s_add_u32           s21, s21, s25
    s_add_u32           s8, s8, s21
    s_addc_u32          s9, s9, 0

    // slot for wave t = (slots >> (wave * 4)) & 15
    s_lshl_b32          s21, s16, 2
    s_lshr_b32          s31, s14, s21
    s_and_b32           s31, s31, 15                // s31 = slot (0..9)

    // exp_in += wave * 163840 + slot * 16384 + kb_start * 512
    s_mul_i32           s21, s16, 163840
    s_lshl_b32          s25, s31, 14
    s_add_u32           s21, s21, s25
    s_lshl_b32          s25, s56, 9
    s_add_u32           s21, s21, s25
    s_add_u32           s10, s10, s21
    s_addc_u32          s11, s11, 0

    // Zero 4 expert outer FP32 accumulators: v8..v11
    v_mov_b32_e32       v8,  0
    v_mov_b32_e32       v9,  0
    v_mov_b32_e32       v10, 0
    v_mov_b32_e32       v11, 0

    s_mov_b32           s26, 0

.Lkb_loop:
    s_bitcmp1_b32       s13, s16
    s_cbranch_scc0      .Lskip_rot

    global_load_b128    v[24:27], v40, s[10:11]
    global_load_b64     v[28:29], v6,  s[8:9]
    global_load_b32     v47, v3, s[6:7]
    s_add_u32           s6, s6, s22
    s_addc_u32          s7, s7, 0
    global_load_b32     v43, v3, s[6:7]
    s_add_u32           s6, s6, s22
    s_addc_u32          s7, s7, 0
    s_waitcnt           vmcnt(2)

    v_lshrrev_b32_e32   v30, 16, v28
    v_lshrrev_b32_e32   v31, 16, v29
    v_cvt_f32_f16_e32   v28, v28.l
    v_cvt_f32_f16_e32   v30, v30.l
    v_cvt_f32_f16_e32   v29, v29.l
    v_cvt_f32_f16_e32   v31, v31.l

    v_mul_f32_e32       v24, v28, v24
    v_mul_f32_e32       v25, v30, v25
    v_mul_f32_e32       v26, v29, v26
    v_mul_f32_e32       v27, v31, v27

    FWHT128_V24_27

    // Wave-wide amax
    v_and_b32_e32       v28, s43, v24
    v_and_b32_e32       v29, s43, v25
    v_and_b32_e32       v30, s43, v26
    v_and_b32_e32       v31, s43, v27
    v_max_f32_e32       v28, v28, v29
    v_max_f32_e32       v30, v30, v31
    v_max_f32_e32       v28, v28, v30
    v_max_f32_dpp       v28, v28, v28 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    v_max_f32_dpp       v28, v28, v28 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    v_max_f32_dpp       v28, v28, v28 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_max_f32_dpp       v28, v28, v28 row_xmask:8 row_mask:0xf bank_mask:0xf
    ds_bpermute_b32     v29, v42, v28
    s_waitcnt           lgkmcnt(0)
    v_max_f32_e32       v28, v28, v29
    v_max_f32_e32       v28, s45, v28

    // Store amax (lane 0 only)
    v_cmp_eq_u32_e32    vcc_lo, 0, v1
    s_and_saveexec_b32  s23, vcc_lo
    ds_store_b32        v44, v28
    s_mov_b32           exec_lo, s23

    // Quantize -> packed i8x4
    v_rcp_f32_e32       v29, v28
    v_mul_f32_e32       v29, s44, v29
    v_mul_f32_e32       v24, v29, v24
    v_mul_f32_e32       v25, v29, v25
    v_mul_f32_e32       v26, v29, v26
    v_mul_f32_e32       v27, v29, v27
    v_rndne_f32_e32     v24, v24
    v_rndne_f32_e32     v25, v25
    v_rndne_f32_e32     v26, v26
    v_rndne_f32_e32     v27, v27
    v_cvt_i32_f32_e32   v24, v24
    v_cvt_i32_f32_e32   v25, v25
    v_cvt_i32_f32_e32   v26, v26
    v_cvt_i32_f32_e32   v27, v27
    v_perm_b32          v30, v25, v24, s46
    v_perm_b32          v31, v27, v26, s46
    v_perm_b32          v30, v31, v30, s47
    ds_store_b32        v7,  v30
    s_branch            .Lafter_rot

.Lskip_rot:
    global_load_b32     v47, v3, s[6:7]
    s_add_u32           s6, s6, s22
    s_addc_u32          s7, s7, 0
    global_load_b32     v43, v3, s[6:7]
    s_add_u32           s6, s6, s22
    s_addc_u32          s7, s7, 0
.Lafter_rot:
    s_waitcnt           lgkmcnt(0)
    s_barrier

    s_add_u32           s8, s8, s28
    s_addc_u32          s9, s9, 0
    s_add_u32           s10, s10, s29
    s_addc_u32          s11, s11, 0

    // Zero inner INT32 WMMA accumulators v[16:23]
    v_mov_b32_e32       v16, 0
    v_mov_b32_e32       v17, 0
    v_mov_b32_e32       v18, 0
    v_mov_b32_e32       v19, 0
    v_mov_b32_e32       v20, 0
    v_mov_b32_e32       v21, 0
    v_mov_b32_e32       v22, 0
    v_mov_b32_e32       v23, 0

    s_mov_b32           s27, 0                      // kt_pair = 0..3
    v_mov_b32_e32       v41, v5

.Lkt_loop:
    // --- Tile A (v47) ---
    s_waitcnt           vmcnt(1)
    ds_bpermute_b32     v32, v4, v47
    ds_bpermute_b32     v33, v2, v47
    ds_bpermute_b32     v34, v0, v47
    ds_load_b128        v[48:51], v41
    s_waitcnt           lgkmcnt(1)

    DECODE_K7_HEAD

    s_cmp_lt_u32        s27, 3
    s_cbranch_scc0      .Lno_tpf_a
    global_load_b32     v47, v3, s[6:7]
    s_add_u32           s6, s6, s22
    s_addc_u32          s7, s7, 0
.Lno_tpf_a:

    DECODE_K7_TAIL
    ds_bpermute_b32     v28, v42, v24
    ds_bpermute_b32     v29, v42, v25
    s_waitcnt           lgkmcnt(0)
    v_cndmask_b32_e64   v12, v24, v28, s59
    v_cndmask_b32_e64   v13, v25, v29, s59
    v_cndmask_b32_e64   v14, v28, v24, s59
    v_cndmask_b32_e64   v15, v29, v25, s59
    v_wmma_i32_16x16x16_iu8 v[16:23], v[48:51], v[12:15], v[16:23] neg_lo:[1,1,0]
    v_add_nc_u32_e32    v41, s48, v41

    // --- Tile B (v43) ---
    s_cmp_lt_u32        s27, 3
    s_cbranch_scc0      .Lwait_b0
    s_waitcnt           vmcnt(1)
    s_branch            .Lwait_b_ok
.Lwait_b0:
    s_waitcnt           vmcnt(0)
.Lwait_b_ok:
    ds_bpermute_b32     v32, v4, v43
    ds_bpermute_b32     v33, v2, v43
    ds_bpermute_b32     v34, v0, v43
    ds_load_b128        v[48:51], v41
    s_waitcnt           lgkmcnt(1)

    DECODE_K7_HEAD

    s_cmp_lt_u32        s27, 3
    s_cbranch_scc0      .Lno_tpf_b
    global_load_b32     v43, v3, s[6:7]
    s_add_u32           s6, s6, s22
    s_addc_u32          s7, s7, 0
.Lno_tpf_b:

    DECODE_K7_TAIL
    ds_bpermute_b32     v28, v42, v24
    ds_bpermute_b32     v29, v42, v25
    s_waitcnt           lgkmcnt(0)
    v_cndmask_b32_e64   v12, v24, v28, s59
    v_cndmask_b32_e64   v13, v25, v29, s59
    v_cndmask_b32_e64   v14, v28, v24, s59
    v_cndmask_b32_e64   v15, v29, v25, s59
    v_wmma_i32_16x16x16_iu8 v[16:23], v[48:51], v[12:15], v[16:23] neg_lo:[1,1,0]
    v_add_nc_u32_e32    v41, s48, v41

    s_add_u32           s27, s27, 1
    s_cmp_lt_u32        s27, 4
    s_cbranch_scc1      .Lkt_loop

    // Dequantize & accumulate 4 tokens per lane into v8..v11
    ds_load_b32         v24, v52 offset:1024
    ds_load_b32         v25, v52 offset:1032
    ds_load_b32         v26, v52 offset:1040
    ds_load_b32         v27, v52 offset:1048
    s_waitcnt           lgkmcnt(0)
    v_cvt_f32_i32_e32   v16, v16
    v_fmac_f32_e32      v8,  v24, v16
    v_cvt_f32_i32_e32   v17, v17
    v_fmac_f32_e32      v9,  v25, v17
    v_cvt_f32_i32_e32   v18, v18
    v_fmac_f32_e32      v10, v26, v18
    v_cvt_f32_i32_e32   v19, v19
    v_fmac_f32_e32      v11, v27, v19

    v_xor_b32_e32       v5,  s50, v5
    v_xor_b32_e32       v7,  s50, v7
    v_xor_b32_e32       v44, s50, v44
    v_xor_b32_e32       v52, s50, v52
    s_add_u32           s26, s26, 1
    s_cmp_lt_u32        s26, s58                    // kb < kb_per_split
    s_cbranch_scc1      .Lkb_loop

    s_barrier

    // Expert epilogue -> FWHT128 (layout per k_m5_exl3_k12.s)
    v_and_b32_e32       v28, 15, v1
    s_lshl_b32          s21, s16, 4
    v_add_nc_u32_e32    v29, s21, v28
    v_lshlrev_b32_e32   v29, 2, v29
    v_lshrrev_b32_e32   v28, 4, v1
    v_lshlrev_b32_e32   v28, 9, v28
    v_add_nc_u32_e32    v29, v28, v29
    ds_store_b32        v29, v8
    ds_store_b32        v29, v9  offset:1024
    ds_store_b32        v29, v10 offset:2048
    ds_store_b32        v29, v11 offset:3072
    s_waitcnt           lgkmcnt(0)
    s_barrier

    s_bitcmp1_b32       s13, s16
    s_cbranch_scc0      .Lu_barrier

    s_lshl_b32          s21, s16, 9
    v_add_nc_u32_e32    v29, s21, v40
    ds_load_b128        v[24:27], v29

    // Prefetch w2_svh_base (+ e*1536 + nb*256) & topk_w (+ wave*40 + slot*4) BEFORE FWHT128
    s_load_b64          s[4:5],   s[0:1], 0x18      // w2_svh_base
    s_load_b64          s[10:11], s[0:1], 0x28      // topk_w
    s_waitcnt           lgkmcnt(0)                  // waits for ds_load_b128 & both s_load_b64

    s_mul_i32           s21, s12, 1536
    s_lshl_b32          s25, s15, 8
    s_add_u32           s21, s21, s25
    s_add_u32           s4, s4, s21
    s_addc_u32          s5, s5, 0
    global_load_b64     v[16:17], v6, s[4:5]

    s_mul_i32           s21, s16, 40
    s_lshl_b32          s25, s31, 2
    s_add_u32           s21, s21, s25
    s_add_u32           s10, s10, s21
    s_addc_u32          s11, s11, 0
    s_load_b32          s21, s[10:11], 0            // topk_w[wave, slot]

    FWHT128_V24_27
    s_waitcnt           lgkmcnt(0)                  // topk_w
    s_waitcnt           vmcnt(0)                    // svh

    v_lshrrev_b32_e32   v30, 16, v16
    v_lshrrev_b32_e32   v31, 16, v17
    v_cvt_f32_f16_e32   v28, v16.l
    v_cvt_f32_f16_e32   v30, v30.l
    v_cvt_f32_f16_e32   v29, v17.l
    v_cvt_f32_f16_e32   v31, v31.l

    v_mov_b32_e32       v32, 0x35DF7F71
    v_mul_f32_e32       v32, s21, v32
    v_mul_f32_e32       v28, v32, v28
    v_mul_f32_e32       v30, v32, v30
    v_mul_f32_e32       v29, v32, v29
    v_mul_f32_e32       v31, v32, v31

    v_fmac_f32_e32      v36, v28, v24
    v_fmac_f32_e32      v37, v30, v25
    v_fmac_f32_e32      v38, v29, v26
    v_fmac_f32_e32      v39, v31, v27

.Lu_barrier:
    s_barrier
.Lu_next:
    s_add_u32           s20, s20, s52               // u += split_u
    s_cmp_lt_u32        s20, s53
    s_cbranch_scc1      .Lu_loop

.Lu_done:
    s_cmp_lt_u32        s16, s39                    // wave < n_tok?
    s_cbranch_scc0      .Lexit

    s_load_b64          s[4:5], s[0:1], 0x00        // out_f32
    s_waitcnt           lgkmcnt(0)

    s_mul_i32           s21, s16, 3072
    s_lshl_b32          s25, s15, 9
    s_add_u32           s21, s21, s25
    s_mul_i32           s25, s41, s54
    s_add_u32           s21, s21, s25
    s_add_u32           s4, s4, s21
    s_addc_u32          s5, s5, 0
    global_store_b128   v40, v[36:39], s[4:5]

.Lexit:
    s_endpgm
.Lk_end:
.size k_m5_moe_w2_k7, .Lk_end-k_m5_moe_w2_k7

.rodata
.p2align 6
.amdhsa_kernel k_m5_moe_w2_k7
    .amdhsa_user_sgpr_kernarg_segment_ptr 1
    .amdhsa_system_sgpr_workgroup_id_x 1
    .amdhsa_kernarg_size 96
    .amdhsa_group_segment_fixed_size 4096
    .amdhsa_wavefront_size32 1
    .amdhsa_ieee_mode 0
    .amdhsa_dx10_clamp 0
    .amdhsa_float_denorm_mode_32 3
    .amdhsa_float_denorm_mode_16_64 3
    .amdhsa_next_free_vgpr 53
    .amdhsa_next_free_sgpr 60
.end_amdhsa_kernel
