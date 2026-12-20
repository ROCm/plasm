// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

// ============================================================================
// arch/gfx1151/engines/mistral5_nano/kernels/k_m5_moe_w1_k6.s
// Native RDNA 3.5 (gfx1151) Single-Read Deduplicated MoE w1 (K=768 -> N=4096)
// + Fused clamped_relu2 Epilogue, EXL3-INT8 K2=6 (3.0 bpw, 24 u32/tile, 96 B/tile)
// using 4-VGPR v_wmma_i32_16x16x16_iu8.
//
// Exact kernarg ABI & math parity with arch/gfx1201/engines/mistral5_nano/kernels/k_m5_moe_w1_k6.asm:
//   +0x00: u64 out_f32           (f32[B, 10, 4096], slot stride 16384B, tok stride out_tok_stride)
//   +0x08: u64 w1_trellis_base   (expert e at + e * stride_trellis; 1,179,648B)
//   +0x10: u64 w1_suh_base       (fp16[n_experts, K])
//   +0x18: u64 w1_svh_base       (fp16[n_experts, 4096])
//   +0x20: u64 x_f32_base        (f32[B, K], unrotated z_in)
//   +0x28: u64 uniq_ids          (u32[U_max], 0xFFFFFFFF unused)
//   +0x30: u64 uniq_mask         (u32[U_max], 8-bit active token mask)
//   +0x38: u64 uniq_slots        (u32[U_max], 8x 4-bit nibbles, slot in 0..9)
//   +0x40: u32 stride_trellis
//   +0x44: u32 K                 (768, multiple of 128)
//   +0x48: u32 out_tok_stride    (10 * 4096 * 4 = 163840)
//   +0x4C: u32 reserved
//
// Launch: block_x = 256, grid_x = (U_max * 32) * 256, lds_bytes = 4096
// VGPRs: 53 (v0..v52 -> 56 alloc), SGPRs: 51 (s0..s50)
// ============================================================================
.amdgcn_target "amdgcn-amd-amdhsa--gfx1151"
.text
.globl k_m5_moe_w1_k6
.p2align 8
.type k_m5_moe_w1_k6,@function
k_m5_moe_w1_k6:

.macro DECODE_K6_HEAD
    v_alignbit_b32      v34, v32, v33, v36
    v_alignbit_b32      v35, v32, v33, v37
    // Quad 0 (j=0..3)
    v_lshrrev_b32_e32   v29, 16, v34
    v_bfe_u32           v28, v34, 13, 16
    v_bfe_u32           v30, v34, 10, 16
    v_bfe_u32           v31, v34, 7,  16
    v_mul_u32_u24_e32   v29, s24, v29
    v_mul_u32_u24_e32   v28, s24, v28
    v_mul_u32_u24_e32   v30, s24, v30
    v_mul_u32_u24_e32   v31, s24, v31
    v_sad_u8            v29, v29, 0, s40
    v_sad_u8            v28, v28, 0, s40
    v_sad_u8            v30, v30, 0, s40
    v_sad_u8            v31, v31, 0, s40
    v_lshrrev_b32_e32   v29, 2, v29
    v_lshrrev_b32_e32   v28, 2, v28
    v_lshrrev_b32_e32   v30, 2, v30
    v_lshrrev_b32_e32   v31, 2, v31
    v_perm_b32          v28, v28, v29, s44
    v_perm_b32          v30, v31, v30, s44
    v_perm_b32          v24, v30, v28, s45
    // Extract Quad 1 states (j=4..7)
    v_bfe_u32           v29, v34, 4, 16
    v_bfe_u32           v28, v34, 1, 16
    v_bfe_u32           v30, v35, 3, 16
    v_and_b32_e32       v31, s49, v35
.endm

.macro DECODE_K6_TAIL
    v_mul_u32_u24_e32   v29, s24, v29
    v_mul_u32_u24_e32   v28, s24, v28
    v_mul_u32_u24_e32   v30, s24, v30
    v_mul_u32_u24_e32   v31, s24, v31
    v_sad_u8            v29, v29, 0, s40
    v_sad_u8            v28, v28, 0, s40
    v_sad_u8            v30, v30, 0, s40
    v_sad_u8            v31, v31, 0, s40
    v_lshrrev_b32_e32   v29, 2, v29
    v_lshrrev_b32_e32   v28, 2, v28
    v_lshrrev_b32_e32   v30, 2, v30
    v_lshrrev_b32_e32   v31, 2, v31
    v_perm_b32          v28, v28, v29, s44
    v_perm_b32          v30, v31, v30, s44
    v_perm_b32          v25, v30, v28, s45
.endm

.macro FWHT_DPP_SCRATCH sh, dpp_mod:vararg
    v_lshlrev_b32_e32   v34, \sh, v1
  .if \sh != 31
    v_and_b32_e32       v34, s47, v34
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
    v_and_b32_e32       v34, s47, v34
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

.macro M5_CLAMPED_RELU2_F32 vx, vt0, vt1, s_nlog, s_16, s_th, s_bias, s_mask
    v_max_f32_e32       \vx, 0, \vx
    v_mul_f32_e32       \vt0, \s_nlog, \vx
    v_exp_f32_e32       \vt0, \vt0
    v_sub_f32_e32       \vt1, 1.0, \vt0
    v_add_f32_e32       \vt0, 1.0, \vt0
    v_rcp_f32_e32       \vt0, \vt0
    v_mul_f32_e32       \vt1, \vt1, \vt0
    v_mul_f32_e32       \vt1, \s_16, \vt1
    v_cmp_lt_f32_e32    vcc_lo, \s_th, \vx
    v_cndmask_b32_e32   \vx, \vx, \vt1, vcc_lo
    v_bfe_u32           \vt0, \vx, 16, 1
    v_add_nc_u32_e32    \vt0, \s_bias, \vt0
    v_add_nc_u32_e32    \vx, \vx, \vt0
    v_and_b32_e32       \vx, \s_mask, \vx
    v_mul_f32_e32       \vx, \vx, \vx
    v_bfe_u32           \vt0, \vx, 16, 1
    v_add_nc_u32_e32    \vt0, \s_bias, \vt0
    v_add_nc_u32_e32    \vx, \vx, \vt0
    v_and_b32_e32       \vx, \s_mask, \vx
.endm

    // --- Decode workgroup ID (s2 = tgid_x on gfx1151): u = tgid >> 5, nb = tgid & 31 ---
    s_lshr_b32          s3,  s2, 5                  // s3 = u
    s_and_b32           s15, s2, 31                 // s15 = nb (0..31)

    s_load_b64          s[32:33], s[0:1], 0x28      // uniq_ids
    s_load_b64          s[34:35], s[0:1], 0x30      // uniq_mask
    s_load_b64          s[36:37], s[0:1], 0x38      // uniq_slots
    s_load_b128         s[40:43], s[0:1], 0x40      // stride_trellis, K, out_tok_stride, res
    s_waitcnt           lgkmcnt(0)

    s_lshl_b32          s21, s3, 2
    s_add_u32           s32, s32, s21
    s_addc_u32          s33, s33, 0
    s_add_u32           s34, s34, s21
    s_addc_u32          s35, s35, 0
    s_add_u32           s36, s36, s21
    s_addc_u32          s37, s37, 0
    s_load_b32          s12, s[32:33], 0            // s12 = e
    s_load_b32          s13, s[34:35], 0            // s13 = mask
    s_load_b32          s14, s[36:37], 0            // s14 = slots
    s_waitcnt           lgkmcnt(0)

    s_cmp_eq_u32        s12, -1
    s_cbranch_scc1      .Lexit
    s_cmp_eq_u32        s13, 0
    s_cbranch_scc1      .Lexit

    s_lshr_b32          s17, s41, 7                 // s17 = K / 128 (= 6)
    s_mov_b32           s18, s40                    // s18 = stride_trellis
    s_mov_b32           s19, s41                    // s19 = K
    s_mov_b32           s20, s42                    // s20 = out_tok_stride

    // --- Lane & wave geometry ---
    v_and_b32_e32       v1, 31, v0                  // v1 = lane (0..31)
    v_lshrrev_b32_e32   v2, 5, v0                   // v2 = wave (0..7)
    v_readfirstlane_b32 s16, v2                     // s16 = wave (0..7)

    // Precompute K2=6 per-lane addresses
    v_min_u32_e32       v3, 23, v1
    v_lshlrev_b32_e32   v3, 2, v3                   // v3 = min(lane, 23) * 4

    v_mul_lo_u32        v28, v1, 24
    v_mov_b32_e32       v29, 13
    v_sub_nc_u32_e32    v28, v28, v29
    v_mov_b32_e32       v29, 755
    v_cmp_eq_u32_e32    vcc_lo, 0, v1
    v_cndmask_b32_e32   v28, v28, v29, vcc_lo       // p0
    v_lshrrev_b32_e32   v4, 5, v28                  // i0

    v_add_nc_u32_e32    v2, 1, v4
    v_mov_b32_e32       v29, 0
    v_cmp_eq_u32_e32    vcc_lo, 23, v4
    v_cndmask_b32_e32   v2, v2, v29, vcc_lo         // i1

    v_lshlrev_b32_e32   v4, 2, v4                   // v4 = i0 * 4
    v_lshlrev_b32_e32   v2, 2, v2                   // v2 = i1 * 4

    v_and_b32_e32       v36, 3, v1
    v_lshlrev_b32_e32   v36, 3, v36
    v_add_nc_u32_e32    v36, 13, v36
    v_and_b32_e32       v36, 31, v36                // s_hi in {5, 13, 21, 29}
    v_mov_b32_e32       v29, 5
    v_sub_nc_u32_e32    v37, v36, v29               // s_lo in {0, 8, 16, 24}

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

    // Load weight & activation base pointers
    s_load_b64          s[6:7],   s[0:1], 0x08      // w1_trellis_base
    s_load_b64          s[8:9],   s[0:1], 0x10      // w1_suh_base
    s_load_b64          s[10:11], s[0:1], 0x20      // x_f32_base
    s_waitcnt           lgkmcnt(0)

    // Advance trellis ptr: + e*stride_trellis + nb*768 + wave*96
    s_mul_i32           s21, s12, s18
    s_mul_i32           s25, s15, 768
    s_add_u32           s21, s21, s25
    s_mul_i32           s25, s16, 96
    s_add_u32           s21, s21, s25
    s_add_u32           s6, s6, s21
    s_addc_u32          s7, s7, 0

    // Advance suh ptr: + e*K*2
    s_lshl_b32          s21, s19, 1
    s_mul_i32           s21, s12, s21
    s_add_u32           s8, s8, s21
    s_addc_u32          s9, s9, 0

    // Advance x ptr: + wave*K*4
    s_lshl_b32          s21, s19, 2
    s_mul_i32           s21, s16, s21
    s_add_u32           s10, s10, s21
    s_addc_u32          s11, s11, 0

    // Constants
    s_mov_b32           s24, 0x00DCD12D
    s_mov_b32           s22, 24576                  // (4096/16) * 96
    s_mov_b32           s28, 256                    // suh kb step
    s_mov_b32           s29, 512                    // x_f32 kb step
    s_mov_b32           s40, 515
    s_mov_b32           s41, 0x7FFFFFFF
    s_mov_b32           s42, 0x42FDFF7D
    s_mov_b32           s43, 0x2B8CBCCC
    s_mov_b32           s44, 0x00000400
    s_mov_b32           s45, 0x05040100
    s_mov_b32           s46, 128
    s_mov_b32           s47, 0x80000000
    s_mov_b32           s48, 2048
    s_mov_b32           s49, 0xFFFF
    s_mov_b32           s50, 0xFFFF0000             // hi-16 lane mask for gfx1151 WMMA B

    // Zero 4 outer FP32 accumulators: v8..v11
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
    v_and_b32_e32       v28, s41, v24
    v_and_b32_e32       v29, s41, v25
    v_and_b32_e32       v30, s41, v26
    v_and_b32_e32       v31, s41, v27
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
    v_max_f32_e32       v28, s43, v28

    // Store amax (lane 0 only)
    v_cmp_eq_u32_e32    vcc_lo, 0, v1
    s_and_saveexec_b32  s23, vcc_lo
    ds_store_b32        v44, v28
    s_mov_b32           exec_lo, s23

    // Quantize -> packed i8x4
    v_rcp_f32_e32       v29, v28
    v_mul_f32_e32       v29, s42, v29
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
    v_perm_b32          v30, v25, v24, s44
    v_perm_b32          v31, v27, v26, s44
    v_perm_b32          v30, v31, v30, s45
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
    ds_load_b128        v[48:51], v41
    s_waitcnt           lgkmcnt(1)                  // wait for bpermutes; A overlaps decode

    DECODE_K6_HEAD

    s_cmp_lt_u32        s27, 3
    s_cbranch_scc0      .Lno_tpf_a
    global_load_b32     v47, v3, s[6:7]
    s_add_u32           s6, s6, s22
    s_addc_u32          s7, s7, 0
.Lno_tpf_a:

    DECODE_K6_TAIL
    ds_bpermute_b32     v28, v42, v24
    ds_bpermute_b32     v29, v42, v25
    s_waitcnt           lgkmcnt(0)
    v_cndmask_b32_e64   v12, v24, v28, s50
    v_cndmask_b32_e64   v13, v25, v29, s50
    v_cndmask_b32_e64   v14, v28, v24, s50
    v_cndmask_b32_e64   v15, v29, v25, s50
    v_wmma_i32_16x16x16_iu8 v[16:23], v[48:51], v[12:15], v[16:23] neg_lo:[1,1,0]
    v_add_nc_u32_e32    v41, s46, v41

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
    ds_load_b128        v[48:51], v41
    s_waitcnt           lgkmcnt(1)

    DECODE_K6_HEAD

    s_cmp_lt_u32        s27, 3
    s_cbranch_scc0      .Lno_tpf_b
    global_load_b32     v43, v3, s[6:7]
    s_add_u32           s6, s6, s22
    s_addc_u32          s7, s7, 0
.Lno_tpf_b:

    DECODE_K6_TAIL
    ds_bpermute_b32     v28, v42, v24
    ds_bpermute_b32     v29, v42, v25
    s_waitcnt           lgkmcnt(0)
    v_cndmask_b32_e64   v12, v24, v28, s50
    v_cndmask_b32_e64   v13, v25, v29, s50
    v_cndmask_b32_e64   v14, v28, v24, s50
    v_cndmask_b32_e64   v15, v29, v25, s50
    v_wmma_i32_16x16x16_iu8 v[16:23], v[48:51], v[12:15], v[16:23] neg_lo:[1,1,0]
    v_add_nc_u32_e32    v41, s46, v41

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

    v_xor_b32_e32       v5,  s48, v5
    v_xor_b32_e32       v7,  s48, v7
    v_xor_b32_e32       v44, s48, v44
    v_xor_b32_e32       v52, s48, v52
    s_add_u32           s26, s26, 1
    s_cmp_lt_u32        s26, s17
    s_cbranch_scc1      .Lkb_loop

    s_barrier

    // Epilogue 1 (same 4 KiB LDS layout as k_m5_exl3_k12.s)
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

    // ========================================================================
    // Epilogue 2: active wave t -> FWHT128 + kOutScale * svh + clamped_relu2 -> out[t, slot, nb]
    // ========================================================================
    s_bitcmp1_b32       s13, s16
    s_cbranch_scc0      .Lexit

    s_lshl_b32          s21, s16, 9
    v_add_nc_u32_e32    v29, s21, v40
    ds_load_b128        v[24:27], v29

    // Prefetch w1_svh_base + e*8192 + nb*256 BEFORE FWHT128
    s_load_b64          s[4:5], s[0:1], 0x18        // w1_svh_base
    s_waitcnt           lgkmcnt(0)                  // waits for both ds_load_b128 & s_load_b64
    s_lshl_b32          s21, s12, 13
    s_lshl_b32          s25, s15, 8
    s_add_u32           s21, s21, s25
    s_add_u32           s4, s4, s21
    s_addc_u32          s5, s5, 0
    global_load_b64     v[16:17], v6, s[4:5]

    FWHT128_V24_27
    s_waitcnt           vmcnt(0)

    v_lshrrev_b32_e32   v30, 16, v16
    v_lshrrev_b32_e32   v31, 16, v17
    v_cvt_f32_f16_e32   v28, v16.l
    v_cvt_f32_f16_e32   v30, v30.l
    v_cvt_f32_f16_e32   v29, v17.l
    v_cvt_f32_f16_e32   v31, v31.l

    s_mov_b32           s21, 0x35DF7F71
    v_mul_f32_e32       v24, s21, v24
    v_mul_f32_e32       v25, s21, v25
    v_mul_f32_e32       v26, s21, v26
    v_mul_f32_e32       v27, s21, v27
    v_mul_f32_e32       v24, v28, v24
    v_mul_f32_e32       v25, v30, v25
    v_mul_f32_e32       v26, v29, v26
    v_mul_f32_e32       v27, v31, v27

.ifndef NO_CRELU2
    s_mov_b32           s30, 0xBE38AA3B             // -log2(e)/8
    s_mov_b32           s31, 0x41800000             // 16.0f
    s_mov_b32           s32, 0x3D800000             // 0.0625f
    s_mov_b32           s33, 0x00007FFF             // bf16 RNE bias
    s_mov_b32           s34, 0xFFFF0000             // bf16 mask
    M5_CLAMPED_RELU2_F32 v24, v30, v31, s30, s31, s32, s33, s34
    M5_CLAMPED_RELU2_F32 v25, v30, v31, s30, s31, s32, s33, s34
    M5_CLAMPED_RELU2_F32 v26, v30, v31, s30, s31, s32, s33, s34
    M5_CLAMPED_RELU2_F32 v27, v30, v31, s30, s31, s32, s33, s34
.endif

    // Store to out_f32 + wave*out_tok_stride + slot*16384 + nb*512
    s_load_b64          s[4:5], s[0:1], 0x00        // out_f32
    s_waitcnt           lgkmcnt(0)

    s_lshl_b32          s21, s16, 2
    s_lshr_b32          s21, s14, s21
    s_and_b32           s21, s21, 15                // slot in 0..9
    s_lshl_b32          s21, s21, 14                // slot * 16384
    s_mul_i32           s25, s16, s20               // wave * out_tok_stride
    s_add_u32           s21, s21, s25
    s_lshl_b32          s25, s15, 9                 // nb * 512
    s_add_u32           s21, s21, s25
    s_add_u32           s4, s4, s21
    s_addc_u32          s5, s5, 0

    global_store_b128   v40, v[24:27], s[4:5]

.Lexit:
    s_endpgm
.Lk_end:
.size k_m5_moe_w1_k6, .Lk_end-k_m5_moe_w1_k6

.rodata
.p2align 6
.amdhsa_kernel k_m5_moe_w1_k6
    .amdhsa_user_sgpr_kernarg_segment_ptr 1
    .amdhsa_system_sgpr_workgroup_id_x 1
    .amdhsa_kernarg_size 80
    .amdhsa_group_segment_fixed_size 4096
    .amdhsa_wavefront_size32 1
    .amdhsa_ieee_mode 0
    .amdhsa_dx10_clamp 0
    .amdhsa_float_denorm_mode_32 3
    .amdhsa_float_denorm_mode_16_64 3
    .amdhsa_next_free_vgpr 53
    .amdhsa_next_free_sgpr 51
.end_amdhsa_kernel
