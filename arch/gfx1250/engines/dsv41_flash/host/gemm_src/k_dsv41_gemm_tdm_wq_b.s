// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// WQ_B, 17..96 x 8192 x 1280. Wave32, 32 or 64 clusters, four CTAs per
// cluster, two waves per CTA. Fixed 216-byte GEMM arguments with QRoPE.
// Each wave owns 64 rows of a 32-column quantization block.
// Initial register assignments:
// s[2:9] X, W, X scales, W scales. s10 = M, s11 = wave in CTA.
// s12 = cluster row origin, s13 = global CTA column, s14 = global block.
// s[16:23] Q, Q scales, coefficient table and positions.
// s[32:79] four TDM descriptors, updated twice after the first issue.
// v[16:47] W, v[48:111] X, v[112:116] scales, v[128:191] accumulators.

.text
.p2align 8
.globl k_dsv41_gemm_tdm_wq_b
.type k_dsv41_gemm_tdm_wq_b,@function

// One two-dimensional tile per wave. Scalar operands may name registers
// containing a clamped remaining height. Padding is part of the X LDS layout.
.macro tile d, ptr, r, ld, height, width, base, step, ctrl, rows
    s_mov_b32 s[\d], 1
    s_mul_i32 s[\d+1], s11, \step
    s_add_co_i32 s[\d+1], s[\d+1], \base
    s_mul_i32 s24, \r, \ld
    s_mov_b32 s25, 0
    s_add_nc_u64 s[\d+2:\d+3], s[\ptr:\ptr+1], s[24:25]
    s_bitset1_b32 s[\d+3], 31
    s_mov_b32 s[\d+4], \ctrl
    s_mov_b32 s[\d+5], (\ld << 16)
    s_sub_co_i32 s26, \rows, \r
    s_max_i32 s26, s26, 0
    s_lshl_b32 s[\d+6], s26, 16
    s_mov_b32 s[\d+7], (\width << 16)
    s_mov_b32 s[\d+8], \height
    s_mov_b32 s[\d+9], \ld
    s_mov_b64 s[\d+10:\d+11], 0
    s_wait_tensorcnt 10
    tensor_load_to_lds s[\d:\d+3], s[\d+4:\d+11]
    v_nop
.endm

.macro advance d, pitch, step, remaining
    s_add_co_i32 s[\d+1], s[\d+1], \pitch
    s_add_nc_u64 s[\d+2:\d+3], s[\d+2:\d+3], \step
    s_mov_b32 s[\d+5], (\remaining << 16)
    s_wait_tensorcnt 10
    tensor_load_to_lds s[\d:\d+3], s[\d+4:\d+11]
    v_nop
.endm

// One arrival per CTA. Both waves wait at both barriers. The wait count
// excludes later independent stages. All three stages have distinct storage.
.macro ready outstanding
    // For the last stage, retire both waves' copies before publishing
    // this workgroup's cluster arrival. Every peer can then safely exit.
    .if \outstanding == 0
        s_wait_tensorcnt 0
        s_barrier_signal -1
        s_barrier_wait 0xffff
    .endif
    s_cmp_lg_u32 s11, 0
    s_cbranch_scc1 .Lskip_signal\@
    s_barrier_signal -3
.Lskip_signal\@:
    .if \outstanding != 0
        s_wait_tensorcnt \outstanding
        s_barrier_signal -1
        s_barrier_wait 0xffff
    .endif
    s_barrier_wait 0xfffd
.endm

// One 128-wide K step. Each lane loads its half of four 32-byte planes.
// Packed scale bytes cover the four groups of 32. Each row of weights
// in the 32-column block has the same scale quartet.
.macro dot k, first
    ds_load_b32 v112, v7 offset:(128*\k)
    .irp i,0,1,2,3
        ds_load_b32 v[113+\i], v6 offset:(256*\i+4*\k)
    .endr
    .irp j,0,1
      .irp g,0,1,2,3
        ds_load_b128 v[16+16*\j+4*\g:19+16*\j+4*\g], v5 offset:(8192*\j+2048*\k+512*\g)
      .endr
    .endr
    .irp i,0,1,2,3
      .irp g,0,1,2,3
        ds_load_b128 v[48+16*\i+4*\g:51+16*\i+4*\g], v4 offset:(8448*\i+128*\k+32*\g)
      .endr
    .endr
    .irp i,0,1,2,3
      s_wait_dscnt (12-4*\i)
      .irp j,0,1
        .set acc,128+16*\i+8*\j
        .set w,16+16*\j
        .set x,48+16*\i
        .if \first
          v_wmma_scale_f32_16x16x128_f8f6f4 v[acc:acc+7], v[w:w+15], v[x:x+15], 0, v112, v[113+\i]
        .else
          v_wmma_scale_f32_16x16x128_f8f6f4 v[acc:acc+7], v[w:w+15], v[x:x+15], v[acc:acc+7], v112, v[113+\i]
        .endif
      .endr
    .endr
.endm

.macro bump
    v_add_nc_u32_e32 v4, 33792, v4
    v_add_nc_u32_e32 v5, 32768, v5
    v_add_nc_u32_e32 v6, 1024, v6
    v_add_nc_u32_e32 v7, 1024, v7
.endm

k_dsv41_gemm_tdm_wq_b:
    s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    s_mov_b64 s[24:25], 0
    v_nop
    global_prefetch_b8 v0, s[24:25] scope:SCOPE_SE
    s_getreg_b32 s24, hwreg(HW_REG_IB_STS2, 6, 4)
    s_cmp_eq_u32 s24, 0
    s_cbranch_scc1 .Lend
    s_bfe_u32 s24, ttmp6, 0x4000c
    s_cmp_lg_u32 s24, 3
    s_cbranch_scc1 .Lend
    s_cmp_ge_u32 ttmp9, 64
    s_cbranch_scc1 .Lend
    s_load_b64 s[2:3], s[0:1], 0 nv
    s_load_b64 s[4:5], s[0:1], 16 nv
    s_load_b64 s[6:7], s[0:1], 8 nv
    s_load_b64 s[8:9], s[0:1], 24 nv
    s_load_b32 s10, s[0:1], 40 nv
    s_load_b128 s[16:19], s[0:1], 176 nv
    s_load_b128 s[20:23], s[0:1], 200 nv
    s_bfe_u32 s11, ttmp8, 0x50019
    s_lshr_b32 s12, ttmp9, 5
    s_lshl_b32 s12, s12, 6
    s_and_b32 s13, ttmp9, 31
    s_lshl_b32 s13, s13, 2
    s_and_b32 s14, ttmp6, 3
    s_or_b32 s13, s13, s14
    s_lshl_b32 s14, s13, 1
    s_or_b32 s14, s14, s11
    s_lshl_b32 s27, s11, 5
    s_add_co_i32 s27, s12, s27
    s_lshl_b32 s28, s14, 1
    s_wait_kmcnt 0
    s_cmp_le_u32 s10, 16
    s_cbranch_scc1 .Lend
    s_cmp_gt_u32 s10, 96
    s_cbranch_scc1 .Lend
    s_sub_co_i32 s15, s10, s12
    s_cmp_le_i32 s15, 0
    s_cbranch_scc1 .Lend

    // X is multicast across all 4 CTAs. The final row of each padded
    // allocation has no trailing padding. W is in 16-column planes.
    tile 32,2,s27,1280,32,512,0,16896,0x0790000f,s10
    tile 44,4,s28,20480,2,8192,135152,16384,0,512
    tile 56,6,s27,40,32,16,266224,512,15,s10
    // Weight scales occupy ten consecutive K128 rows per 32 columns.
    // Request four 128-byte rows per stage. The tail has two valid rows.
    s_mul_i32 s29, s14, 10
    s_add_co_i32 s30, s29, 10
    tile 68,8,s29,128,4,128,270320,512,0,s30
    advance 32,33792,512,768
    advance 44,32768,8192,12288
    advance 56,1024,16,24
    s_mov_b32 s74, (6 << 16)
    advance 68,1024,512,128
    advance 32,33792,512,256
    advance 44,32768,8192,4096
    advance 56,1024,16,8
    s_mov_b32 s74, (2 << 16)
    advance 68,1024,512,128

    v_and_b32_e32 v0, 31, v0
    v_and_b32_e32 v1, 15, v0
    v_and_b32_e32 v2, 16, v0
    v_lshlrev_b32_e32 v3, 4, v0
    v_mad_u32_u24 v4, v1, 528, v2
    s_mul_i32 s24, s11, 16384
    s_add_co_i32 s24, s24, 135152
    v_add_nc_u32_e32 v5, s24, v3
    v_lshlrev_b32_e32 v6, 4, v1
    v_add_nc_u32_e32 v6, 266224, v6
    s_mul_i32 s24, s11, 512
    s_add_co_i32 s24, s24, 270320
    v_lshlrev_b32_e32 v7, 2, v0
    v_add_nc_u32_e32 v7, s24, v7
    ready 8
    dot 0,1
    dot 1,0
    dot 2,0
    dot 3,0
    bump
    ready 4
    dot 0,0
    dot 1,0
    dot 2,0
    dot 3,0
    bump
    ready 0
    dot 0,0
    dot 1,0

    // v3 holds the first output column of the lane. Lane r+16 shares
    // the row of lane r. Its columns start eight elements later.
    s_lshl_b32 s25, s14, 5
    v_lshrrev_b32_e32 v3, 1, v2
    v_add_nc_u32_e32 v3, s25, v3
    v_xor_b32_e32 v4, 16, v0
    v_lshlrev_b32_e32 v4, 2, v4
    s_and_b32 s26, s14, 1
    s_lshl_b32 s26, s26, 7
    v_lshlrev_b32_e32 v5, 1, v2
    v_add_nc_u32_e32 v5, s26, v5
    s_and_b32 s27, s14, 14
    s_mov_b32 s31, 0xc3e00000

.macro rounded src
    .irp p,0,2,4,6,8,10,12,14
      v_cvt_pk_bf16_f32 v[64+\p/2], v[\src+\p], v[\src+\p+1]
    .endr
    .irp p,0,2,4,6,8,10,12,14
      v_lshlrev_b32_e32 v[16+\p], 16, v[64+\p/2]
      v_and_b32_e32 v[17+\p], 0xffff0000, v[64+\p/2]
    .endr
.endm

.macro packrow i
    v_add_nc_u32_e32 v8, (16*\i), v1
    v_cmp_gt_i32_e32 vcc_lo, s15, v8
    s_and_saveexec_b32 s30, vcc_lo
    s_cbranch_execz .Lout\@
    v_add_nc_u32_e32 v8, s12, v8
    v_mad_u32_u24 v[80+\i], v8, 8192, v3
    v_lshlrev_b32_e32 v9, 8, v8
    v_add_nc_u32_e32 v[84+\i], s14, v9
    rounded (128+16*\i)
    // The last two blocks of every 512-column head use interleaved
    // (cos,sin). Preserve separate multiplies and sums before rounding.
    s_cmp_lg_u32 s27, 14
    s_cbranch_scc1 .Lquant\@
    v_lshlrev_b32_e32 v10, 2, v8
    global_load_b32 v11, v10, s[22:23]
    s_wait_loadcnt 0
    v_lshlrev_b32_e32 v12, 8, v11
    v_add_nc_u32_e32 v13, v5, v12
    global_load_b128 v[32:35], v13, s[20:21]
    global_load_b128 v[36:39], v13, s[20:21] offset:16
    global_load_b128 v[40:43], v13, s[20:21] offset:64
    global_load_b128 v[44:47], v13, s[20:21] offset:80
    s_wait_loadcnt 0
    .irp p,0,2,4,6,8,10,12,14
      v_mul_f32_e32 v[48+\p], v[16+\p], v[32+\p]
      v_mul_f32_e32 v[49+\p], v[16+\p], v[33+\p]
      v_mul_f32_e32 v[16+\p], v[17+\p], v[33+\p]
      v_mul_f32_e32 v[17+\p], v[17+\p], v[32+\p]
    .endr
    .irp p,0,2,4,6,8,10,12,14
      v_sub_f32_e32 v[48+\p], v[48+\p], v[16+\p]
      v_add_f32_e32 v[49+\p], v[49+\p], v[17+\p]
    .endr
    rounded 48
.Lquant\@:
    v_mov_b32_e32 v42, 0x38d1b717
    .irp p,0,2,4,6,8,10,12,14
      v_max3_num_f32 v42, v42, |v[16+\p]|, |v[17+\p]|
    .endr
    ds_bpermute_b32 v43, v4, v42
    s_wait_dscnt 0
    s_wait_xcnt 0
    v_max_num_f32_e32 v42, v42, v43
    v_mul_f32_e32 v42, 0x3b124925, v42
    v_add_nc_u32_e32 v42, 0x7fffff, v42
    v_lshrrev_b32_e32 v[88+\i], 23, v42
    v_sub_nc_u32_e32 v43, 254, v[88+\i]
    v_lshlrev_b32_e32 v43, 23, v43
    .irp p,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
      v_mul_f32_e32 v[16+\p], v43, v[16+\p]
    .endr
    .irp p,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
      v_med3_num_f32 v[16+\p], v[16+\p], s31, 0x43e00000
    .endr
    .set dst,96+4*\i
    v_cvt_scalef32_pk8_fp8_f32 v[dst:dst+1], v[16:23], 1.0
    v_cvt_scalef32_pk8_fp8_f32 v[dst+2:dst+3], v[24:31], 1.0
    global_store_b64 v[80+\i], v[dst:dst+1], s[16:17]
    global_store_b64 v[80+\i], v[dst+2:dst+3], s[16:17] offset:16
    v_cmp_eq_u32_e32 vcc_lo, 0, v2
    s_wait_xcnt 0
    s_and_b32 exec_lo, exec_lo, vcc_lo
    global_store_b8 v[84+\i], v[88+\i], s[18:19]
.Lout\@:
    s_wait_xcnt 0
    s_mov_b32 exec_lo, s30
.endm
    packrow 0
    packrow 1
    packrow 2
    packrow 3
.Lend:
    s_endpgm
.Lafter:
.size k_dsv41_gemm_tdm_wq_b,.-k_dsv41_gemm_tdm_wq_b
.section .rodata,"a",@progbits
.p2align 6
.amdhsa_kernel k_dsv41_gemm_tdm_wq_b
    .amdhsa_group_segment_fixed_size 274416
    .amdhsa_private_segment_fixed_size 0
    .amdhsa_kernarg_size 216
    .amdhsa_user_sgpr_kernarg_segment_ptr 1
    .amdhsa_wavefront_size32 1
    .amdhsa_system_sgpr_workgroup_id_x 1
    .amdhsa_system_vgpr_workitem_id 0
    .amdhsa_next_free_vgpr 192
    .amdhsa_next_free_sgpr 80
    .amdhsa_reserve_vcc 1
    .amdhsa_float_denorm_mode_32 3
    .amdhsa_float_denorm_mode_16_64 3
    .amdhsa_memory_ordered 1
    .amdhsa_forward_progress 1
    .amdhsa_inst_pref_size instprefsize(.Lafter-k_dsv41_gemm_tdm_wq_b)
.end_amdhsa_kernel
.amdgpu_metadata
---
amdhsa.version: [1, 2]
amdhsa.target: amdgpu12.50-amd-amdhsa-unknown-gfx1250
amdhsa.kernels:
  - .name: k_dsv41_gemm_tdm_wq_b
    .symbol: k_dsv41_gemm_tdm_wq_b.kd
    .args:
      - .offset: 0
        .size: 216
        .value_kind: by_value
    .kernarg_segment_size: 216
    .kernarg_segment_align: 8
    .group_segment_fixed_size: 274416
    .private_segment_fixed_size: 0
    .sgpr_count: 80
    .sgpr_spill_count: 0
    .vgpr_count: 192
    .vgpr_spill_count: 0
    .wavefront_size: 32
    .max_flat_workgroup_size: 64
    .uniform_work_group_size: 1
    .uses_dynamic_stack: false
...
.end_amdgpu_metadata
