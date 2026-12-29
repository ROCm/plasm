// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
//
// Copy kernel of the one-launch decode step for gfx1250: the last 128 window rows and the compressor state of a request from
// the engine's pages to the rings of the step, when the step takes a request over.
// Kernel arguments 8 B, LDS 0 B, scratch 0 B a lane.
// Launch: 175 groups x 64 threads. Groups 0 to 171: 43 window layers, 32 rows each. Groups 172 to 174: one compressor owner each.
// Assemble: make -C ..
// Labels are the code offsets of the first build.
//
// Arguments:
//   +0   desc   address of a Step1HiDesc (step1_hi_kernel.h)

    .amdgcn_target "amdgcn-amd-amdhsa--gfx1250"
    .amdhsa_code_object_version 6
    .text
    .globl step1_hi_copy_kernel
    .protected step1_hi_copy_kernel
    .p2align 8
    .type step1_hi_copy_kernel,@function
step1_hi_copy_kernel:
    s_mov_b64 s[24:25], 0
    v_nop
    global_prefetch_b8 v0, s[24:25] scope:SCOPE_SE
    s_load_b64 s[0:1], s[0:1], 0x0
    s_mov_b32 s2, ttmp9
    s_wait_xcnt 0x0
    s_wait_kmcnt 0x0
    s_cmp_ge_u32 s2, 0xaf
    s_cbranch_scc1 .L_0036c
    s_or_b32 s4, s0, s1
    s_cbranch_scc0 .L_0036c
    v_cmpx_gt_u32_e32 64, v0
    s_cbranch_execz .L_0036c
    v_lshlrev_b32_e32 v1, 3, v0
    s_cmp_ge_u32 s2, 0xac
    s_cbranch_scc1 .L_001c0
    s_lshr_b32 s9, s2, 2
    s_and_b32 s8, s2, 3
    s_lshl_b32 s9, s9, 3
    s_load_b64 s[4:5], s[0:1], 0x5c0
    s_load_b32 s7, s[0:1], 0x5d0
    s_load_b64 s[10:11], s[0:1], s9 offset:0x0
    s_load_b64 s[12:13], s[0:1], s9 offset:0x158
    s_load_b64 s[14:15], s[0:1], s9 offset:0x2b0
    s_load_b64 s[16:17], s[0:1], s9 offset:0x408
    v_cmp_gt_u32_e32 vcc_lo, 16, v0
    s_wait_kmcnt 0x0
    s_sub_co_u32 s6, s4, 0x80
    s_cmp_gt_u32 s4, 0x80
    s_cselect_b32 s3, 0x80, s4
    s_cselect_b32 s4, s6, 0
    s_cmp_lt_u32 s8, s3
    s_cbranch_scc0 .L_0036c
    s_or_b32 s6, s10, s11
    s_cbranch_scc0 .L_0036c
    s_or_b32 s6, s12, s13
    s_cbranch_scc0 .L_0036c
    s_or_b32 s6, s14, s15
    s_cbranch_scc0 .L_0036c
    s_or_b32 s6, s16, s17
    s_cbranch_scc0 .L_0036c
    s_lshr_b32 s6, s4, 4
    s_mul_i32 s5, s5, 0x85
.L_000e8:
    s_add_co_u32 s9, s4, s8
    s_lshr_b32 s20, s9, 4
    s_sub_co_u32 s20, s20, s6
    s_cmp_ge_u32 s20, 9
    s_cbranch_scc1 .L_00368
    s_lshl_b32 s20, s20, 2
    s_load_b32 s20, s[0:1], s20 offset:0x5d8
    s_mul_hi_u32 s18, s9, 0xf6603d99
    s_lshr_b32 s18, s18, 7
    s_mul_i32 s18, s18, 0x85
    s_sub_co_u32 s18, s9, s18
    s_add_co_u32 s18, s18, s5
    s_mov_b32 s19, 0
    s_wait_kmcnt 0x0
    s_cmp_ge_u32 s20, s7
    s_cbranch_scc1 .L_00368
    s_lshl_b32 s20, s20, 4
    s_and_b32 s21, s9, 15
    s_or_b32 s20, s20, s21
    s_mov_b32 s21, 0
    s_lshl_b64 s[24:25], s[20:21], 9
    s_add_nc_u64 s[24:25], s[14:15], s[24:25]
    s_lshl_b64 s[22:23], s[18:19], 9
    s_add_nc_u64 s[22:23], s[10:11], s[22:23]
    global_load_b64 v[2:3], v1, s[24:25]
    s_wait_loadcnt 0x0
    global_store_b64 v1, v[2:3], s[22:23]
    s_wait_xcnt 0x0
    s_and_saveexec_b32 s2, vcc_lo
    s_cbranch_execz .L_001ac
    s_lshl_b64 s[24:25], s[20:21], 4
    s_add_nc_u64 s[24:25], s[16:17], s[24:25]
    s_lshl_b64 s[22:23], s[18:19], 4
    s_add_nc_u64 s[22:23], s[12:13], s[22:23]
    global_load_u8 v4, v0, s[24:25]
    s_wait_loadcnt 0x0
    global_store_b8 v0, v4, s[22:23]
    s_wait_xcnt 0x0
.L_001ac:
    s_mov_b32 exec_lo, s2
    s_add_co_u32 s8, s8, 4
    s_cmp_lt_u32 s8, s3
    s_cbranch_scc1 .L_000e8
    s_branch .L_00368
.L_001c0:
    s_sub_co_u32 s2, s2, 0xac
    s_load_b64 s[4:5], s[0:1], 0x5c0
    s_load_b64 s[6:7], s[0:1], 0x5c8
    s_load_b32 s8, s[0:1], 0x5d4
    s_wait_kmcnt 0x0
    s_and_b32 s10, s4, 1
    s_cbranch_scc0 .L_0036c
    s_cmp_ge_u32 s6, s8
    s_cbranch_scc1 .L_0036c
    s_cmp_lt_u32 s7, 0x3800
    s_cbranch_scc1 .L_0036c
    s_sub_co_u32 s9, s4, 1
    s_mul_hi_u32 s10, s9, 0x24924925
    s_sub_co_u32 s11, s9, s10
    s_lshr_b32 s11, s11, 1
    s_add_co_u32 s11, s11, s10
    s_lshr_b32 s11, s11, 2
    s_mul_i32 s11, s11, 7
    s_sub_co_u32 s9, s9, s11
    s_lshl_b32 s2, s2, 3
    s_load_b64 s[14:15], s[0:1], s2 offset:0x560
    s_load_b64 s[16:17], s[0:1], s2 offset:0x578
    s_load_b64 s[18:19], s[0:1], s2 offset:0x590
    s_load_b64 s[20:21], s[0:1], s2 offset:0x5a8
    s_mul_i32 s10, s5, s7
    s_mul_hi_u32 s11, s5, s7
    s_lshl_b32 s12, s9, 11
    s_mov_b32 s13, 0
    s_add_nc_u64 s[10:11], s[10:11], s[12:13]
    s_mov_b32 s12, s6
    s_mov_b32 s13, 0
    s_lshl_b64 s[12:13], s[12:13], 11
    s_wait_kmcnt 0x0
    s_or_b32 s22, s14, s15
    s_cbranch_scc0 .L_0036c
    s_or_b32 s22, s16, s17
    s_cbranch_scc0 .L_0036c
    s_or_b32 s22, s18, s19
    s_cbranch_scc0 .L_0036c
    s_or_b32 s22, s20, s21
    s_cbranch_scc0 .L_0036c
    s_add_nc_u64 s[14:15], s[14:15], s[10:11]
    s_add_nc_u64 s[16:17], s[16:17], s[10:11]
    s_add_nc_u64 s[18:19], s[18:19], s[12:13]
    s_add_nc_u64 s[20:21], s[20:21], s[12:13]
    global_load_b64 v[2:3], v1, s[18:19]
    global_load_b64 v[4:5], v1, s[18:19] offset:512
    global_load_b64 v[6:7], v1, s[18:19] offset:1024
    global_load_b64 v[8:9], v1, s[18:19] offset:1536
    s_wait_loadcnt 0x0
    global_store_b64 v1, v[2:3], s[14:15]
    global_store_b64 v1, v[4:5], s[14:15] offset:512
    global_store_b64 v1, v[6:7], s[14:15] offset:1024
    global_store_b64 v1, v[8:9], s[14:15] offset:1536
    s_wait_xcnt 0x0
    global_load_b64 v[2:3], v1, s[20:21]
    global_load_b64 v[4:5], v1, s[20:21] offset:512
    global_load_b64 v[6:7], v1, s[20:21] offset:1024
    global_load_b64 v[8:9], v1, s[20:21] offset:1536
    s_wait_loadcnt 0x0
    global_store_b64 v1, v[2:3], s[16:17]
    global_store_b64 v1, v[4:5], s[16:17] offset:512
    global_store_b64 v1, v[6:7], s[16:17] offset:1024
    global_store_b64 v1, v[8:9], s[16:17] offset:1536
.L_00368:
    s_wait_storecnt 0x0
.L_0036c:
    s_endpgm
.L_end:
    .size step1_hi_copy_kernel, .L_end-step1_hi_copy_kernel
// padding for the instruction fetch
    .fill 100, 4, 0xbf9f0000    // s_code_end

    .rodata
    .p2align 6
    .amdhsa_kernel step1_hi_copy_kernel
    .amdhsa_group_segment_fixed_size 0
    .amdhsa_private_segment_fixed_size 0
    .amdhsa_kernarg_size 8
    .amdhsa_inst_pref_size 7
    .amdhsa_named_barrier_count 0
    .amdhsa_next_free_vgpr 16
    .amdhsa_reserve_vcc 0
    .amdhsa_reserve_xnack_mask 1
    .amdhsa_next_free_sgpr 8
    .amdhsa_float_round_mode_32 0
    .amdhsa_float_round_mode_16_64 0
    .amdhsa_float_denorm_mode_32 3
    .amdhsa_float_denorm_mode_16_64 3
    .amdhsa_fp16_overflow 0
    .amdhsa_memory_ordered 1
    .amdhsa_forward_progress 1
    .amdhsa_round_robin_scheduling 0
    .amdhsa_enable_private_segment 0
    .amdhsa_system_sgpr_workgroup_id_x 1
    .amdhsa_system_sgpr_workgroup_id_y 0
    .amdhsa_system_sgpr_workgroup_id_z 0
    .amdhsa_system_sgpr_workgroup_info 0
    .amdhsa_system_vgpr_workitem_id 0
    .amdhsa_exception_fp_ieee_invalid_op 0
    .amdhsa_exception_fp_denorm_src 0
    .amdhsa_exception_fp_ieee_div_zero 0
    .amdhsa_exception_fp_ieee_overflow 0
    .amdhsa_exception_fp_ieee_underflow 0
    .amdhsa_exception_fp_ieee_inexact 0
    .amdhsa_exception_int_div_zero 0
    .amdhsa_user_sgpr_dispatch_ptr 0
    .amdhsa_user_sgpr_queue_ptr 0
    .amdhsa_user_sgpr_kernarg_segment_ptr 1
    .amdhsa_user_sgpr_dispatch_id 0
    .amdhsa_user_sgpr_private_segment_size 0
    .amdhsa_wavefront_size32 1
    .amdhsa_uses_dynamic_stack 0
    .end_amdhsa_kernel
    .amdgpu_metadata
---
amdhsa.kernels:
  - .args:
      - .actual_access:  read_only
        .address_space:  global
        .offset:         0
        .size:           8
        .value_kind:     global_buffer
    .group_segment_fixed_size: 0
    .kernarg_segment_align: 8
    .kernarg_segment_size: 8
    .max_flat_workgroup_size: 64
    .name:           step1_hi_copy_kernel
    .private_segment_fixed_size: 0
    .sgpr_count:     28
    .sgpr_spill_count: 0
    .symbol:         step1_hi_copy_kernel.kd
    .uniform_work_group_size: 1
    .uses_dynamic_stack: false
    .vgpr_count:     10
    .vgpr_spill_count: 0
    .wavefront_size: 32
amdhsa.target:   amdgpu12.50-amd-amdhsa-unknown-gfx1250
amdhsa.version:
  - 1
  - 2
...
    .end_amdgpu_metadata
