// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
//
// Copy kernel of the one-launch decode step for gfx1250: rows of the window rings and compressor state to the engine's pages.
// Code 1,076 B, 191 instructions. Kernel arguments 8 B, LDS 0 B, scratch 0 B a lane.
// Launch: 46 groups x 64 threads. Groups 0 to 42: one window layer each. Groups 43 to 45: one compressor owner each.
// Assemble: make -C ..
// Labels are the code offsets of the first build.
//
// Arguments:
//   +0   desc   address of a Step1WtDesc (step1_wt_kernel.h)

    .amdgcn_target "amdgcn-amd-amdhsa--gfx1250"
    .amdhsa_code_object_version 6
    .text
    .globl step1_wt_copy_kernel
    .protected step1_wt_copy_kernel
    .p2align 8
    .type step1_wt_copy_kernel,@function
step1_wt_copy_kernel:
    .cfi_startproc
    s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    s_mov_b64 s[64:65], 0
    v_nop
    global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    .cfi_escape 0x0f, 0x04, 0x30, 0x36, 0xe9, 0x02
    .cfi_undefined 16
    s_load_b64 s[0:1], s[0:1], 0x0 nv
    v_mov_b32_e32 v1, 0
    s_wait_kmcnt 0x0
    s_load_b64 s[2:3], s[0:1], 0x5c0
    s_wait_kmcnt 0x0
    flat_load_b32 v10, v1, s[2:3]
    s_wait_xcnt 0x0
    s_mov_b32 s2, exec_lo
    s_wait_loadcnt_dscnt 0x0
    v_cmpx_gt_u32_e32 6, v10
    s_cbranch_execz .L_00430
    s_bfe_u32 s2, ttmp6, 0x4000c
    s_and_b32 s3, ttmp6, 15
    s_add_co_i32 s2, s2, 1
    s_getreg_b32 s4, hwreg(HW_REG_IB_STS2, 6, 4)
    s_mul_i32 s2, ttmp9, s2
    s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    s_add_co_i32 s3, s3, s2
    s_cmp_eq_u32 s4, 0
    s_mov_b32 s2, -1
    s_cselect_b32 s4, ttmp9, s3
    s_cmp_gt_u32 s4, 42
    s_cbranch_scc0 .L_00284
    s_sub_co_i32 s3, s4, 43
    s_delay_alu instid0(SALU_CYCLE_1)
    s_cmp_gt_u32 s3, 2
    s_cbranch_scc1 .L_00280
    s_load_b32 s6, s[0:1], 0x5c8
    s_mov_b32 s5, exec_lo
    s_wait_kmcnt 0x0
    v_subrev_nc_u32_e32 v1, s6, v10
    s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    v_and_b32_e32 v1, 1, v1
    v_cmpx_eq_u32_e32 0, v1
    s_cbranch_execz .L_00278
    s_clause 0x1
    s_load_b32 s2, s[0:1], 0x5d0
    s_load_b32 s7, s[0:1], 0x5e4
    s_wait_kmcnt 0x0
    s_cmp_ge_u32 s2, s7
    s_cbranch_scc1 .L_00278
    v_add_nc_u32_e32 v1, s6, v10
    s_clause 0x2
    s_load_b32 s8, s[0:1], 0x5cc
    s_load_b32 s9, s[0:1], 0x5d4
    s_load_b64 s[6:7], s[0:1], s3 offset:0x560 scale_offset
    v_mul_hi_u32 v2, v1, 0x24924925
    s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    v_sub_nc_u32_e32 v3, v1, v2
    v_lshrrev_b32_e32 v3, 1, v3
    s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    v_dual_mov_b32 v3, 0 :: v_dual_add_nc_u32 v2, v3, v2
    v_lshrrev_b32_e32 v2, 2, v2
    s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    v_mul_lo_u32 v2, v2, 7
    v_sub_nc_u32_e32 v1, v1, v2
    s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    v_lshlrev_b32_e32 v2, 11, v1
    s_wait_kmcnt 0x0
    v_mad_nc_u64_u32 v[4:5], s9, s8, v[2:3]
    v_lshlrev_b32_e32 v2, 3, v0
    s_clause 0x2
    s_load_b64 s[8:9], s[0:1], s3 offset:0x578 scale_offset
    s_load_b64 s[10:11], s[0:1], s3 offset:0x590 scale_offset
    s_load_b64 s[12:13], s[0:1], s3 offset:0x5a8 scale_offset
    s_wait_xcnt 0x0
    s_mov_b32 s3, 0
    s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    s_lshl_b64 s[2:3], s[2:3], 11
    v_add_nc_u64_e32 v[6:7], s[6:7], v[4:5]
    v_add_nc_u64_e32 v[6:7], v[6:7], v[2:3]
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[4:5], s[8:9], v[4:5]
    flat_load_b64 v[8:9], v[6:7]
    s_add_nc_u64 s[6:7], s[10:11], s[2:3]
    s_add_nc_u64 s[2:3], s[12:13], s[2:3]
    v_add_nc_u64_e32 v[2:3], v[4:5], v[2:3]
    s_wait_loadcnt_dscnt 0x0
    flat_store_b64 v0, v[8:9], s[6:7] scale_offset
    flat_load_b64 v[4:5], v[2:3]
    s_wait_loadcnt_dscnt 0x0
    flat_store_b64 v0, v[4:5], s[2:3] scale_offset
    flat_load_b64 v[4:5], v[6:7] offset:512
    s_wait_loadcnt_dscnt 0x0
    flat_store_b64 v0, v[4:5], s[6:7] offset:512 scale_offset
    flat_load_b64 v[4:5], v[2:3] offset:512
    s_wait_loadcnt_dscnt 0x0
    flat_store_b64 v0, v[4:5], s[2:3] offset:512 scale_offset
    flat_load_b64 v[4:5], v[6:7] offset:1024
    s_wait_loadcnt_dscnt 0x0
    flat_store_b64 v0, v[4:5], s[6:7] offset:1024 scale_offset
    flat_load_b64 v[4:5], v[2:3] offset:1024
    s_wait_loadcnt_dscnt 0x0
    flat_store_b64 v0, v[4:5], s[2:3] offset:1024 scale_offset
    flat_load_b64 v[4:5], v[6:7] offset:1536
    s_wait_loadcnt_dscnt 0x0
    flat_store_b64 v0, v[4:5], s[6:7] offset:1536 scale_offset
    flat_load_b64 v[2:3], v[2:3] offset:1536
    s_wait_loadcnt_dscnt 0x0
    flat_store_b64 v0, v[2:3], s[2:3] offset:1536 scale_offset
.L_00278:
    s_wait_xcnt 0x0
    s_or_b32 exec_lo, exec_lo, s5
.L_00280:
    s_mov_b32 s2, 0
.L_00284:
    s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    s_and_b32 s2, s2, exec_lo
    s_cselect_b32 s2, 1, 0
    s_cmp_lg_u32 s2, 1
    s_cbranch_scc1 .L_00430
    s_clause 0x1
    s_load_b32 s3, s[0:1], 0x5d8
    s_load_b32 s2, s[0:1], 0x5e0
    s_wait_kmcnt 0x0
    s_cmp_ge_u32 s3, s2
    s_cbranch_scc1 .L_00430
    s_load_b32 s3, s[0:1], 0x5dc
    s_wait_kmcnt 0x0
    s_cmp_ge_u32 s3, s2
    s_cbranch_scc1 .L_00430
    s_clause 0x4
    s_load_b64 s[2:3], s[0:1], 0x5c8
    s_load_b64 s[8:9], s[0:1], s4 offset:0x0 scale_offset
    s_load_b64 s[10:11], s[0:1], s4 offset:0x2b0 scale_offset
    s_load_b64 s[12:13], s[0:1], s4 offset:0x158 scale_offset
    s_load_b64 s[14:15], s[0:1], s4 offset:0x408 scale_offset
    v_dual_mov_b32 v1, 0 :: v_dual_lshlrev_b32 v4, 3, v0
    s_wait_xcnt 0x0
    s_add_nc_u64 s[4:5], s[0:1], 0x5d8
    s_add_nc_u64 s[6:7], s[0:1], 0x5dc
    s_mov_b32 s1, 0
    v_mov_b32_e32 v5, v1
    v_cmp_gt_u32_e32 vcc_lo, 16, v0
    s_wait_kmcnt 0x0
    s_mulk_i32 s3, 0x85
    s_delay_alu instid0(VALU_DEP_2)
    v_add_nc_u64_e32 v[2:3], s[8:9], v[4:5]
    v_add_nc_u64_e32 v[4:5], s[10:11], v[4:5]
    v_add_nc_u64_e32 v[6:7], s[12:13], v[0:1]
    v_add_nc_u64_e32 v[8:9], s[14:15], v[0:1]
    s_mov_b32 s10, 0
    s_mov_b32 s11, 0
    s_branch .L_00368
.L_00348:
    s_or_b32 exec_lo, exec_lo, s12
    v_cmp_eq_u32_e64 s0, s11, v10
    s_add_co_i32 s11, s11, 1
    s_or_b32 s10, s0, s10
    s_delay_alu instid0(SALU_CYCLE_1)
    s_and_not1_b32 exec_lo, exec_lo, s10
    s_cbranch_execz .L_00430
.L_00368:
    s_add_co_i32 s14, s11, s2
    s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    s_xor_b32 s0, s14, s2
    s_cmp_lt_u32 s0, 16
    s_mul_hi_u32 s0, s14, 0xf6603d99
    s_cselect_b32 s9, s5, s7
    s_cselect_b32 s8, s4, s6
    s_lshr_b32 s0, s0, 7
    s_load_b32 s8, s[8:9], 0x0
    s_mulk_i32 s0, 0x85
    s_wait_xcnt 0x0
    s_and_b32 s9, s14, 15
    s_sub_co_i32 s0, s14, s0
    s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    s_add_co_i32 s0, s0, s3
    s_lshl_b64 s[12:13], s[0:1], 9
    s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    v_add_nc_u64_e32 v[0:1], s[12:13], v[2:3]
    flat_load_b64 v[0:1], v[0:1]
    s_wait_kmcnt 0x0
    s_lshl_b32 s8, s8, 4
    s_or_b32 s8, s8, s9
    s_mov_b32 s9, s1
    s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    s_lshl_b64 s[12:13], s[8:9], 9
    v_add_nc_u64_e32 v[12:13], s[12:13], v[4:5]
    s_wait_loadcnt_dscnt 0x0
    flat_store_b64 v[12:13], v[0:1]
    s_wait_xcnt 0x0
    s_and_saveexec_b32 s12, vcc_lo
    s_cbranch_execz .L_00348
    v_lshl_add_u64 v[0:1], s[0:1], 4, v[6:7]
    flat_load_u8 v11, v[0:1]
    s_wait_xcnt 0x0
    v_lshl_add_u64 v[0:1], s[8:9], 4, v[8:9]
    s_wait_loadcnt_dscnt 0x0
    flat_store_b8 v[0:1], v11
    s_branch .L_00348
.L_00430:
    s_endpgm
.L_end:
    .size step1_wt_copy_kernel, .L_end-step1_wt_copy_kernel
    .cfi_endproc
// padding behind the code, so that the instruction fetch never leaves the image
    .fill 115, 4, 0xbf9f0000    // s_code_end

    .rodata
    .p2align 6
    .amdhsa_kernel step1_wt_copy_kernel
    .amdhsa_group_segment_fixed_size 0
    .amdhsa_private_segment_fixed_size 0
    .amdhsa_kernarg_size 8
    .amdhsa_inst_pref_size 9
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

    // One byte of .bss and the unwind information above keep the layout of the loaded image (descriptor at 0x580).
    .type __hip_cuid_22422c7cd46e4030,@object
    .section .bss,"aw",@nobits
    .globl __hip_cuid_22422c7cd46e4030
__hip_cuid_22422c7cd46e4030:
    .byte 0
    .size __hip_cuid_22422c7cd46e4030, 1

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
    .language:       OpenCL C
    .language_version:
      - 2
      - 0
    .max_flat_workgroup_size: 64
    .name:           step1_wt_copy_kernel
    .private_segment_fixed_size: 0
    .sgpr_count:     68
    .sgpr_spill_count: 0
    .symbol:         step1_wt_copy_kernel.kd
    .uniform_work_group_size: 1
    .uses_dynamic_stack: false
    .vgpr_count:     14
    .vgpr_spill_count: 0
    .wavefront_size: 32
amdhsa.target:   amdgpu12.50-amd-amdhsa-unknown-gfx1250
amdhsa.version:
  - 1
  - 2
...
    .end_amdgpu_metadata
