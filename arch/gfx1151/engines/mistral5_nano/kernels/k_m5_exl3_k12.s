// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

// ============================================================================
// arch/gfx1151/engines/mistral5_nano/kernels/k_m5_exl3_k12.s
// Native RDNA 3.5 (gfx1151) Fused EXL3-INT8 K2=12 (6.0 bpw, 48 u32/tile, 192 B/tile)
// Dense Trellis Matvec/Matmul using 4-VGPR v_wmma_i32_16x16x16_iu8.
//
// Exact kernarg ABI & math parity with arch/gfx1201/engines/mistral5_nano/kernels/k_m5_exl3_k12.asm:
//   +0x00: u64 y_f32            (f32[split_k, B, N], stride y_stride_bytes per tok)
//   +0x08: u64 trellis          (u16[K/16, N/16, 96], EXL3-INT8 K2=12, 192B/tile)
//   +0x10: u64 x_f32            (f32[B, K], unrotated, stride K*4 bytes)
//   +0x18: u64 svh_fp16         (fp16[N])
//   +0x20: u32 N                (any multiple of 128)
//   +0x24: u32 K                (any multiple of 128)
//   +0x28: u32 y_stride_bytes   (e.g. N*4)
//   +0x2C: u32 n_tok            (1..8)
//   +0x30: u32 reserved0
//   +0x34: u32 reserved1
//   +0x38: u32 kb_per_split
//   +0x3C: u32 split_out_stride
//   +0x40: u64 suh_fp16         (fp16[K])
//   +0x48: u64 reserved2
//
// Define --defsym FUSE_CRELU2=1 (and symbol k_m5_exl3_k12_crelu2) for fused
// clamped_relu2 epilogue.
//
// gfx1151 Wave32 WMMA layout (v_wmma_i32_16x16x16_iu8 D[8], A[4], B[4], C[8] neg_lo:[1,1,0]):
//   - A (v[48:51]): replicated across half-waves; lane l%16 holds row l%16, k=0..15 (ds_load_b128)
//   - B (v[12:15]): replicated across half-waves; lane l%16 holds col l%16, k=0..15
//                   (built from half-wave decoded v24..v25 via 2x ds_bpermute_b32 + 4x v_cndmask)
//   - D (v[16:23]): VGPR r (0..7), lane l holds row = 2*r + (l>>4), col = l&15.
//                   For B <= 8: r=0..3 hold even tokens {0,2,4,6} on lanes 0..15 and
//                   odd tokens {1,3,5,7} on lanes 16..31 Outer FP32 accs: v8..v11 only
//
// Launch: block_x = 256, grid_x = (N / 128) * split_k * 256, lds_bytes = 4096
// VGPRs: 53 (v0..v52 -> 56 alloc), SGPRs: 47 (s0..s46)
// ============================================================================
.amdgcn_target "amdgcn-amd-amdhsa--gfx1151"
.text

.ifdef FUSE_CRELU2
.globl k_m5_exl3_k12_crelu2
.p2align 8
.type k_m5_exl3_k12_crelu2,@function
k_m5_exl3_k12_crelu2:
.else
.globl k_m5_exl3_k12
.p2align 8
.type k_m5_exl3_k12,@function
k_m5_exl3_k12:
.endif

// Decode 4 pre-extracted 16-bit states (v29, v28, v30, v31) -> signed i8x4 in \vdst
.macro DECODE_QUAD_I8 vdst
    v_mul_u32_u24_e32   v29, s24, v29
    v_mul_u32_u24_e32   v28, s24, v28
    v_mul_u32_u24_e32   v30, s24, v30
    v_mul_u32_u24_e32   v31, s24, v31
    v_sad_u8            v29, v29, 0, s25
    v_sad_u8            v28, v28, 0, s25
    v_sad_u8            v30, v30, 0, s25
    v_sad_u8            v31, v31, 0, s25
    v_lshrrev_b32_e32   v29, 2, v29
    v_lshrrev_b32_e32   v28, 2, v28
    v_lshrrev_b32_e32   v30, 2, v30
    v_lshrrev_b32_e32   v31, 2, v31
    v_perm_b32          v28, v28, v29, s41
    v_perm_b32          v30, v31, v30, s41
    v_perm_b32          \vdst, v30, v28, s42
.endm

.macro FWHT_DPP_SCRATCH sh, dpp_mod:vararg
    v_lshlrev_b32_e32   v34, \sh, v1
  .if \sh != 31
    v_and_b32_e32       v34, s44, v34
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
    ds_bpermute_b32     v28, v39, v24
    ds_bpermute_b32     v29, v39, v25
    ds_bpermute_b32     v30, v39, v26
    ds_bpermute_b32     v31, v39, v27
    v_lshlrev_b32_e32   v34, 27, v1
    v_and_b32_e32       v34, s44, v34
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

    // --- Load kernargs (s2 = tgid_x on gfx1151) ---
    s_load_b256         s[4:11],  s[0:1], 0x00      // s[4:5]=y, s[6:7]=trellis, s[8:9]=x, s[10:11]=svh
    s_load_b128         s[12:15], s[0:1], 0x20      // s12=N, s13=K, s14=y_stride, s15=n_tok
    s_load_b128         s[32:35], s[0:1], 0x30      // s32=res0, s33=res1, s34=kb_per_split, s35=split_out_stride
    s_load_b64          s[38:39], s[0:1], 0x40      // s[38:39]=suh_fp16
    s_waitcnt           lgkmcnt(0)

    // Decompose tgid_x = split_id * (N/128) + nb
    s_lshr_b32          s32, s12, 7                 // s32 = num_nb = N / 128
    s_mov_b32           s36, 0                      // s36 = split_id
.Ldiv_nb:
    s_cmp_ge_u32        s2, s32
    s_cbranch_scc0      .Ldiv_nb_done
    s_sub_u32           s2, s2, s32
    s_add_u32           s36, s36, 1
    s_branch            .Ldiv_nb
.Ldiv_nb_done:

    // Compute kb_start and clamped kb_cnt
    s_mul_i32           s37, s36, s34               // s37 = kb_start
    s_lshr_b32          s33, s13, 7                 // s33 = total_kb = K / 128
    s_cmp_lt_u32        s37, s33
    s_cbranch_scc0      .Ldone
    s_sub_u32           s17, s33, s37               // remaining_kb
    s_cmp_lt_u32        s34, s17
    s_cbranch_scc0      .Lkb_cnt_ok
    s_mov_b32           s17, s34                    // s17 = kb_cnt
.Lkb_cnt_ok:

    // --- Lane & wave geometry ---
    v_and_b32_e32       v1, 31, v0                  // v1 = lane (0..31)
    v_lshrrev_b32_e32   v2, 5, v0                   // v2 = wave (0..7)
    v_readfirstlane_b32 s16, v2                     // s16 = wave (0..7)

    // Trellis ptr: + kb_start*8*(N*12) + nb*1536 + wave*192
    s_mul_i32           s22, s12, 12                // s22 = N * 12 (k_stride_bytes)
    s_lshl_b32          s18, s37, 3                 // kb_start * 8
    s_mul_i32           s18, s18, s22
    s_mul_i32           s19, s2, 1536               // nb * 1536
    s_add_u32           s18, s18, s19
    s_mul_i32           s19, s16, 192               // wave * 192
    s_add_u32           s18, s18, s19
    s_add_u32           s6, s6, s18
    s_addc_u32          s7, s7, 0

    // x_f32 ptr: + wave*(K*4) + kb_start*512
    s_lshl_b32          s20, s13, 2
    s_mul_i32           s21, s16, s20
    s_lshl_b32          s18, s37, 9
    s_add_u32           s21, s21, s18
    s_add_u32           s8, s8, s21
    s_addc_u32          s9, s9, 0

    // suh_fp16 ptr: + kb_start*256
    s_lshl_b32          s18, s37, 8
    s_add_u32           s38, s38, s18
    s_addc_u32          s39, s39, 0

    // Constants (SGPRs)
    s_mov_b32           s24, 0x00DCD12D             // EXL3-INT8 mul24
    s_mov_b32           s25, 515                    // 3 + (128 << 2)
    s_mov_b32           s28, 512                    // x_f32 kb step
    s_mov_b32           s29, 256                    // suh_fp16 kb step
    s_mov_b32           s30, 0x7FFFFFFF             // abs mask
    s_mov_b32           s31, 0x42FDFF7D             // 126.999f
    s_mov_b32           s40, 0x2B8CBCCC             // 1e-12f amax clamp
    s_mov_b32           s41, 0x00000400             // perm0
    s_mov_b32           s42, 0x05040100             // perm1
    s_mov_b32           s43, 128                    // LDS kt_sub stride
    s_mov_b32           s44, 0x80000000             // FP32 sign bit mask
    s_mov_b32           s45, 2048                   // LDS double-buffer flip mask
    s_mov_b32           s46, 0xFFFF0000             // hi-16 lane mask for gfx1151 WMMA B

    // Precompute K2=12 per-lane word offsets v3=i0*4, v4=i1*4, v6=i2*4 and shift v7=sh (10/26)
    v_lshrrev_b32_e32   v28, 1, v1                  // m = lane >> 1
    v_lshlrev_b32_e32   v29, 1, v28                 // 2m
    v_add_nc_u32_e32    v28, v28, v29               // 3m
    v_add_nc_u32_e32    v29, 1, v28                 // 3m + 1 (odd i0)
    v_mov_b32_e32       v31, 1
    v_sub_nc_u32_e32    v30, v28, v31               // 3m - 1 (even i0 for lane > 0)
    v_cmp_eq_u32_e32    vcc_lo, 0, v1
    v_mov_b32_e32       v31, 47
    v_cndmask_b32_e32   v30, v30, v31, vcc_lo
    v_and_b32_e32       v32, 1, v1
    v_cmp_ne_u32_e32    vcc_lo, 0, v32
    v_cndmask_b32_e32   v3, v30, v29, vcc_lo        // v3 = i0 (0..47)
    v_mov_b32_e32       v30, 10
    v_mov_b32_e32       v31, 26
    v_cndmask_b32_e32   v7, v30, v31, vcc_lo        // v7 = sh (10 even, 26 odd)

    v_add_nc_u32_e32    v4, 1, v3
    v_cmp_eq_u32_e32    vcc_lo, 47, v3
    v_mov_b32_e32       v30, 0
    v_cndmask_b32_e32   v4, v4, v30, vcc_lo         // v4 = i1 (0..47)

    v_add_nc_u32_e32    v6, 1, v4
    v_cmp_eq_u32_e32    vcc_lo, 47, v4
    v_cndmask_b32_e32   v6, v6, v30, vcc_lo         // v6 = i2 (0..47)

    v_lshlrev_b32_e32   v3, 2, v3                   // v3 = i0 * 4
    v_lshlrev_b32_e32   v4, 2, v4                   // v4 = i1 * 4
    v_lshlrev_b32_e32   v6, 2, v6                   // v6 = i2 * 4

    // v5 = gfx1151 WMMA A LDS load base: (lane & 7) * 16 (16B aligned for ds_load_b128)
    v_and_b32_e32       v5, 7, v1
    v_lshlrev_b32_e32   v5, 4, v5

    // v52 = gfx1151 LDS scale load base: (lane >> 4) * 4 (0 for even toks, 4 for odd toks)
    v_lshrrev_b32_e32   v52, 4, v1
    v_lshlrev_b32_e32   v52, 2, v52

    // v42 = LDS qx store addr: (lane >> 2) * 128 + wave * 16 + (lane & 3) * 4
    v_lshrrev_b32_e32   v42, 2, v1
    v_lshlrev_b32_e32   v42, 7, v42
    s_lshl_b32          s23, s16, 4
    v_add_nc_u32_e32    v42, s23, v42
    v_and_b32_e32       v28, 3, v1
    v_lshlrev_b32_e32   v28, 2, v28
    v_add_nc_u32_e32    v42, v42, v28

    // v44 = LDS scale store addr: 1024 + wave * 4
    s_lshl_b32          s23, s16, 2
    v_mov_b32_e32       v28, 1024
    v_add_nc_u32_e32    v44, s23, v28

    v_lshlrev_b32_e32   v43, 3, v1                  // v43 = lane * 8 (suh/svh b64 off)
    v_xor_b32_e32       v39, 16, v1
    v_lshlrev_b32_e32   v39, 2, v39                 // v39 = (lane ^ 16) * 4
    v_lshlrev_b32_e32   v40, 4, v1                  // v40 = lane * 16

    // Zero 4 outer FP32 accumulators: v8..v11 (lanes 0..15: t=0,2,4,6; lanes 16..31: t=1,3,5,7)
    v_mov_b32_e32       v8,  0
    v_mov_b32_e32       v9,  0
    v_mov_b32_e32       v10, 0
    v_mov_b32_e32       v11, 0

    s_mov_b32           s26, 0

.Lkb_loop:
    s_cmp_lt_u32        s16, s15
    s_cbranch_scc0      .Lskip_xh_ld
    global_load_b128    v[24:27], v40, s[8:9]
    global_load_b64     v[28:29], v43, s[38:39]
    global_load_b32     v38, v3, s[6:7]
    global_load_b32     v46, v4, s[6:7]
    global_load_b32     v47, v6, s[6:7]
    s_waitcnt           vmcnt(3)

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
    v_and_b32_e32       v28, s30, v24
    v_and_b32_e32       v29, s30, v25
    v_and_b32_e32       v30, s30, v26
    v_and_b32_e32       v31, s30, v27
    v_max_f32_e32       v28, v28, v29
    v_max_f32_e32       v30, v30, v31
    v_max_f32_e32       v28, v28, v30
    v_max_f32_dpp       v28, v28, v28 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    v_max_f32_dpp       v28, v28, v28 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    v_max_f32_dpp       v28, v28, v28 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_max_f32_dpp       v28, v28, v28 row_xmask:8 row_mask:0xf bank_mask:0xf
    ds_bpermute_b32     v29, v39, v28
    s_waitcnt           lgkmcnt(0)
    v_max_f32_e32       v28, v28, v29
    v_max_f32_e32       v28, s40, v28

    // Store amax (lane 0 only)
    v_cmp_eq_u32_e32    vcc_lo, 0, v1
    s_and_saveexec_b32  s23, vcc_lo
    ds_store_b32        v44, v28
    s_mov_b32           exec_lo, s23

    // Quantize -> packed i8x4
    v_rcp_f32_e32       v29, v28
    v_mul_f32_e32       v29, s31, v29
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
    v_perm_b32          v30, v25, v24, s41
    v_perm_b32          v31, v27, v26, s41
    v_perm_b32          v30, v31, v30, s42
    ds_store_b32        v42, v30
    s_branch            .Lafter_xh_ld
.Lskip_xh_ld:
    global_load_b32     v38, v3, s[6:7]
    global_load_b32     v46, v4, s[6:7]
    global_load_b32     v47, v6, s[6:7]
.Lafter_xh_ld:
    s_waitcnt           lgkmcnt(0)
    s_barrier

    s_add_u32           s8, s8, s28
    s_addc_u32          s9, s9, 0
    s_add_u32           s38, s38, s29
    s_addc_u32          s39, s39, 0

    // Zero inner INT32 WMMA accumulators v[16:23]
    v_mov_b32_e32       v16, 0
    v_mov_b32_e32       v17, 0
    v_mov_b32_e32       v18, 0
    v_mov_b32_e32       v19, 0
    v_mov_b32_e32       v20, 0
    v_mov_b32_e32       v21, 0
    v_mov_b32_e32       v22, 0
    v_mov_b32_e32       v23, 0

    s_mov_b32           s27, 0
    v_mov_b32_e32       v41, v5

.Lkt_loop:
    ds_load_b128        v[48:51], v41               // load full 16B WMMA A fragment
    s_waitcnt           vmcnt(0)

    // Form aligned bit windows
    v_alignbit_b32      v34, v38, v46, v7
    v_alignbit_b32      v35, v46, v47, v7
    v_alignbit_b32      v36, v34, v35, 14

    // Advance T_ptr & prefetch next tile
    s_add_u32           s6, s6, s22
    s_addc_u32          s7, s7, 0
    s_add_u32           s27, s27, 1
    s_cmp_lt_u32        s27, 8
    s_cbranch_scc0      .Lno_tpf
    global_load_b32     v38, v3, s[6:7]
    global_load_b32     v46, v4, s[6:7]
    global_load_b32     v47, v6, s[6:7]
.Lno_tpf:

    // Quad 0 (j=0..3) -> v24
    v_lshrrev_b32_e32   v29, 16, v34
    v_bfe_u32           v28, v34, 10, 16
    v_bfe_u32           v30, v34, 4,  16
    v_lshrrev_b32_e32   v31, 16, v36
    DECODE_QUAD_I8      v24

    // Quad 1 (j=4..7) -> v25
    v_bfe_u32           v29, v36, 10, 16
    v_bfe_u32           v28, v36, 4,  16
    v_bfe_u32           v30, v35, 12, 16
    v_bfe_u32           v31, v35, 6,  16
    DECODE_QUAD_I8      v25

    // Replicate B across half-waves for gfx1151 4-VGPR WMMA B -> v[12:15]
    ds_bpermute_b32     v28, v39, v24               // lane 0..15 gets hi0; lane 16..31 gets lo0
    ds_bpermute_b32     v29, v39, v25               // lane 0..15 gets hi1; lane 16..31 gets lo1
    s_waitcnt           lgkmcnt(0)                  // waits for ds_load_b128(A) + both bpermutes
    v_cndmask_b32_e64   v12, v24, v28, s46          // B[0] = lo0
    v_cndmask_b32_e64   v13, v25, v29, s46          // B[1] = lo1
    v_cndmask_b32_e64   v14, v28, v24, s46          // B[2] = hi0
    v_cndmask_b32_e64   v15, v29, v25, s46          // B[3] = hi1

    v_wmma_i32_16x16x16_iu8 v[16:23], v[48:51], v[12:15], v[16:23] neg_lo:[1,1,0]

    v_add_nc_u32_e32    v41, s43, v41
    s_cmp_lt_u32        s27, 8
    s_cbranch_scc1      .Lkt_loop

    // Dequantize & accumulate 4 tokens per lane (even on lanes 0..15, odd on lanes 16..31)
    ds_load_b32         v24, v52 offset:1024        // sc[0] / sc[1]
    ds_load_b32         v25, v52 offset:1032        // sc[2] / sc[3]
    ds_load_b32         v26, v52 offset:1040        // sc[4] / sc[5]
    ds_load_b32         v27, v52 offset:1048        // sc[6] / sc[7]
    s_waitcnt           lgkmcnt(0)
    v_cvt_f32_i32_e32   v16, v16
    v_fmac_f32_e32      v8,  v24, v16
    v_cvt_f32_i32_e32   v17, v17
    v_fmac_f32_e32      v9,  v25, v17
    v_cvt_f32_i32_e32   v18, v18
    v_fmac_f32_e32      v10, v26, v18
    v_cvt_f32_i32_e32   v19, v19
    v_fmac_f32_e32      v11, v27, v19

    // Flip double-buffer (0 <-> 2048)
    v_xor_b32_e32       v5,  s45, v5
    v_xor_b32_e32       v42, s45, v42
    v_xor_b32_e32       v44, s45, v44
    v_xor_b32_e32       v52, s45, v52
    s_add_u32           s26, s26, 1
    s_cmp_lt_u32        s26, s17
    s_cbranch_scc1      .Lkb_loop

    s_barrier

    // ========================================================================
    // Epilogue 1: All 32 lanes store tokens 0..7 into 4 KiB LDS [tok][128]
    //   lanes 0..15  -> even toks 0,2,4,6 at +0, +1024, +2048, +3072
    //   lanes 16..31 -> odd  toks 1,3,5,7 at +512, +1536, +2560, +3584
    // ========================================================================
    v_and_b32_e32       v28, 15, v1                 // col = lane & 15
    s_lshl_b32          s23, s16, 4                 // wave * 16
    v_add_nc_u32_e32    v29, s23, v28               // wave * 16 + col
    v_lshlrev_b32_e32   v29, 2, v29                 // (wave * 16 + col) * 4
    v_lshrrev_b32_e32   v28, 4, v1                  // parity = lane >> 4 (0 or 1)
    v_lshlrev_b32_e32   v28, 9, v28                 // parity * 512
    v_add_nc_u32_e32    v29, v28, v29
    ds_store_b32        v29, v8
    ds_store_b32        v29, v9  offset:1024
    ds_store_b32        v29, v10 offset:2048
    ds_store_b32        v29, v11 offset:3072
    s_waitcnt           lgkmcnt(0)
    s_barrier

    // ========================================================================
    // Epilogue 2: wave (0..n_tok-1) -> FWHT128 + kOutScale * svh [+ crelu2] -> y[t]
    // ========================================================================
    s_cmp_lt_u32        s16, s15
    s_cbranch_scc0      .Ldone

    s_lshl_b32          s23, s16, 9
    v_add_nc_u32_e32    v29, s23, v40
    ds_load_b128        v[24:27], v29

    // Prefetch svh_fp16 BEFORE FWHT128
    s_lshl_b32          s23, s2, 8
    s_add_u32           s10, s10, s23
    s_addc_u32          s11, s11, 0
    global_load_b64     v[16:17], v43, s[10:11]

    s_waitcnt           lgkmcnt(0)
    FWHT128_V24_27
    s_waitcnt           vmcnt(0)

    v_lshrrev_b32_e32   v18, 16, v16
    v_lshrrev_b32_e32   v19, 16, v17
    v_cvt_f32_f16_e32   v16, v16.l
    v_cvt_f32_f16_e32   v18, v18.l
    v_cvt_f32_f16_e32   v17, v17.l
    v_cvt_f32_f16_e32   v19, v19.l

    // kOutScale = ((1/128) * (4 * 887 / 131072)) / 126.999 = 0x35DF7F71
    s_mov_b32           s30, 0x35DF7F71
    v_mul_f32_e32       v24, s30, v24
    v_mul_f32_e32       v25, s30, v25
    v_mul_f32_e32       v26, s30, v26
    v_mul_f32_e32       v27, s30, v27
    v_mul_f32_e32       v24, v16, v24
    v_mul_f32_e32       v25, v18, v25
    v_mul_f32_e32       v26, v17, v26
    v_mul_f32_e32       v27, v19, v27

.ifdef FUSE_CRELU2
    s_mov_b32           s18, 0xBE38AA3B             // -log2(e)/8
    s_mov_b32           s19, 0x41800000             // 16.0f
    s_mov_b32           s20, 0x3D800000             // 0.0625f
    s_mov_b32           s21, 0x00007FFF             // bf16 RNE bias
    s_mov_b32           s22, 0xFFFF0000             // bf16 mask
    M5_CLAMPED_RELU2_F32 v24, v30, v31, s18, s19, s20, s21, s22
    M5_CLAMPED_RELU2_F32 v25, v30, v31, s18, s19, s20, s21, s22
    M5_CLAMPED_RELU2_F32 v26, v30, v31, s18, s19, s20, s21, s22
    M5_CLAMPED_RELU2_F32 v27, v30, v31, s18, s19, s20, s21, s22
.endif

    s_mul_i32           s25, s16, s14
    s_lshl_b32          s23, s2, 9
    s_add_u32           s25, s25, s23
    s_mul_i32           s23, s36, s35
    s_add_u32           s25, s25, s23
    s_add_u32           s4, s4, s25
    s_addc_u32          s5, s5, 0
    global_store_b128   v40, v[24:27], s[4:5]

.Ldone:
    s_endpgm

.macro EMIT_K12_DESC sym
.Lk_end:
.size \sym, .Lk_end-\sym
.rodata
.p2align 6
.amdhsa_kernel \sym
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
    .amdhsa_next_free_sgpr 47
.end_amdhsa_kernel
.endm

.ifdef FUSE_CRELU2
EMIT_K12_DESC k_m5_exl3_k12_crelu2
.else
EMIT_K12_DESC k_m5_exl3_k12
.endif
