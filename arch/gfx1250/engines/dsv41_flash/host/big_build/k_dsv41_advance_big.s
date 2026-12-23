	.amdgcn_target "amdgcn-amd-amdhsa--gfx1250"
	.amdhsa_code_object_version 6
	.text
	.protected	k_dsv41_advance         ; -- Begin function k_dsv41_advance
	.globl	k_dsv41_advance
	.p2align	8
	.type	k_dsv41_advance,@function
k_dsv41_advance:                        ; @k_dsv41_advance
; %bb.0:
	s_mov_b64 s[64:65], 0
	v_nop
	global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
	s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1 ;  msbs: dst=0 src0=0 src1=0 src2=0
	s_load_b64 s[4:5], s[0:1], 0x68 nv
	s_bfe_u32 s2, ttmp6, 0x4000c
	s_and_b32 s3, ttmp6, 15
	s_add_co_i32 s2, s2, 1
	s_getreg_b32 s6, hwreg(HW_REG_IB_STS2, 6, 4)
	s_mul_i32 s2, ttmp9, s2
	s_delay_alu instid0(SALU_CYCLE_1)
	s_add_co_i32 s3, s3, s2
	s_cmp_eq_u32 s6, 0
	s_cselect_b32 s2, ttmp9, s3
	s_wait_kmcnt 0x0
	s_cmp_ge_u32 s2, s4
	s_cselect_b32 s3, -1, 0
	s_cmp_gt_u32 s4, 0xc0
	s_cselect_b32 s4, -1, 0
	s_addk_co_i32 s5, 0xfbff
	s_or_b32 s3, s3, s4
	s_cmp_lt_u32 s5, 0xfffffc00
	s_cselect_b32 s4, -1, 0
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
	s_or_b32 s3, s3, s4
	s_and_b32 vcc_lo, exec_lo, s3
	s_cbranch_vccnz .LBB0_42
; %bb.1:
	s_clause 0x2
	s_load_b512 s[4:19], s[0:1], 0x0 nv
	s_load_b64 s[28:29], s[0:1], 0x60 nv
	s_load_b256 s[20:27], s[0:1], 0x40 nv
	v_mov_b32_e32 v1, 0
	s_wait_xcnt 0x0
	s_mov_b32 s0, exec_lo
	v_cmpx_ge_u32_e64 s2, v0
	s_cbranch_execz .LBB0_23
; %bb.2:
	v_lshlrev_b32_e32 v4, 4, v0
	s_mov_b32 s1, exec_lo
	s_wait_kmcnt 0x0
	s_clause 0x1
	global_load_b32 v5, v4, s[4:5] offset:12
	global_load_b64 v[2:3], v4, s[4:5]
	s_wait_loadcnt 0x1
	s_wait_xcnt 0x0
	v_cmpx_eq_u32_e32 0, v5
	s_cbranch_execz .LBB0_22
; %bb.3:
	v_mov_b32_e32 v5, 0
	s_mov_b32 s3, exec_lo
	s_delay_alu instid0(VALU_DEP_1)
	v_add_nc_u64_e32 v[4:5], s[4:5], v[4:5]
	global_load_b32 v1, v[4:5], off offset:8
	s_wait_xcnt 0x0
	v_mov_b32_e32 v5, 1
	s_wait_loadcnt 0x0
	v_cmpx_lt_u32_e32 1, v1
	s_cbranch_execz .LBB0_21
; %bb.4:
	v_dual_mov_b32 v5, 1 :: v_dual_add_nc_u32 v6, 1, v2
	s_mov_b32 s30, exec_lo
	global_load_b32 v4, v6, s[6:7] scale_offset
	global_load_b32 v7, v2, s[8:9] scale_offset
	s_wait_loadcnt 0x0
	v_cmpx_eq_u32_e64 v4, v7
	s_cbranch_execz .LBB0_20
; %bb.5:
	v_mov_b32_e32 v5, 2
	s_mov_b32 s31, exec_lo
	v_cmpx_ne_u32_e32 2, v1
	s_cbranch_execz .LBB0_19
; %bb.6:
	v_dual_mov_b32 v7, 0 :: v_dual_add_nc_u32 v4, 2, v2
	v_mov_b32_e32 v5, 2
	s_mov_b32 s33, exec_lo
	s_delay_alu instid0(VALU_DEP_2)
	v_lshl_add_u64 v[6:7], v[6:7], 2, s[8:9]
	global_load_b32 v8, v4, s[6:7] scale_offset
	global_load_b32 v9, v[6:7], off
	s_wait_loadcnt 0x0
	v_cmpx_eq_u32_e64 v8, v9
	s_cbranch_execz .LBB0_18
; %bb.7:
	v_mov_b32_e32 v5, 3
	s_mov_b32 s34, exec_lo
	v_cmpx_ne_u32_e32 3, v1
	s_cbranch_execz .LBB0_17
; %bb.8:
	v_dual_mov_b32 v5, 0 :: v_dual_add_nc_u32 v6, 3, v2
	s_mov_b32 s35, exec_lo
	s_delay_alu instid0(VALU_DEP_1)
	v_lshl_add_u64 v[4:5], v[4:5], 2, s[8:9]
	global_load_b32 v7, v6, s[6:7] scale_offset
	global_load_b32 v8, v[4:5], off
	s_wait_xcnt 0x0
	v_mov_b32_e32 v5, 3
	s_wait_loadcnt 0x0
	v_cmpx_eq_u32_e64 v7, v8
	s_cbranch_execz .LBB0_16
; %bb.9:
	v_mov_b32_e32 v5, 4
	s_mov_b32 s36, exec_lo
	v_cmpx_ne_u32_e32 4, v1
	s_cbranch_execz .LBB0_15
; %bb.10:
	v_dual_mov_b32 v7, 0 :: v_dual_add_nc_u32 v4, 4, v2
	v_mov_b32_e32 v5, 4
	s_mov_b32 s37, exec_lo
	s_delay_alu instid0(VALU_DEP_2)
	v_lshl_add_u64 v[6:7], v[6:7], 2, s[8:9]
	global_load_b32 v8, v4, s[6:7] scale_offset
	global_load_b32 v9, v[6:7], off
	s_wait_loadcnt 0x0
	v_cmpx_eq_u32_e64 v8, v9
	s_cbranch_execz .LBB0_14
; %bb.11:
	v_mov_b32_e32 v5, 5
	s_mov_b32 s38, exec_lo
	v_cmpx_ne_u32_e32 5, v1
	s_cbranch_execz .LBB0_13
; %bb.12:
	v_dual_mov_b32 v5, 0 :: v_dual_add_nc_u32 v2, 5, v2
	v_min_u32_e32 v1, 6, v1
	s_delay_alu instid0(VALU_DEP_2)
	v_lshl_add_u64 v[4:5], v[4:5], 2, s[8:9]
	global_load_b32 v6, v2, s[6:7] scale_offset
	global_load_b32 v7, v[4:5], off
	s_wait_loadcnt 0x0
	v_cmp_eq_u32_e32 vcc_lo, v6, v7
	v_cndmask_b32_e32 v5, 5, v1, vcc_lo
.LBB0_13:
	s_or_b32 exec_lo, exec_lo, s38
.LBB0_14:
	s_delay_alu instid0(SALU_CYCLE_1)
	s_or_b32 exec_lo, exec_lo, s37
.LBB0_15:
	s_delay_alu instid0(SALU_CYCLE_1)
	s_or_b32 exec_lo, exec_lo, s36
.LBB0_16:
	s_delay_alu instid0(SALU_CYCLE_1)
	s_or_b32 exec_lo, exec_lo, s35
.LBB0_17:
	s_delay_alu instid0(SALU_CYCLE_1)
	s_or_b32 exec_lo, exec_lo, s34
.LBB0_18:
	s_delay_alu instid0(SALU_CYCLE_1)
	s_or_b32 exec_lo, exec_lo, s33
.LBB0_19:
	s_delay_alu instid0(SALU_CYCLE_1)
	s_or_b32 exec_lo, exec_lo, s31
.LBB0_20:
	s_delay_alu instid0(SALU_CYCLE_1)
	s_or_b32 exec_lo, exec_lo, s30
.LBB0_21:
	s_delay_alu instid0(SALU_CYCLE_1)
	s_or_b32 exec_lo, exec_lo, s3
.LBB0_22:
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
	s_or_b32 exec_lo, exec_lo, s1
	s_wait_loadcnt 0x0
	v_dual_add_nc_u32 v1, v5, v3 :: v_dual_lshlrev_b32 v2, 16, v5
	v_cmp_eq_u32_e32 vcc_lo, s2, v0
	v_min_u32_e32 v1, 0x80, v1
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e32 v1, v1, v2, vcc_lo
	v_cvt_f32_u32_e32 v1, v1
.LBB0_23:
	s_or_b32 exec_lo, exec_lo, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v2, v1 row_xmask:1 row_mask:0xf bank_mask:0xf
	s_mov_b32 s3, 0
	s_mov_b32 s0, exec_lo
	v_dual_add_f32 v1, v1, v2 :: v_dual_bitop2_b32 v3, 31, v0 bitop3:0x40
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_lshlrev_b32_e32 v4, 2, v3
	v_mov_b32_dpp v2, v1 row_xmask:2 row_mask:0xf bank_mask:0xf
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_add_f32_e32 v1, v1, v2
	v_mov_b32_dpp v2, v1 row_xmask:4 row_mask:0xf bank_mask:0xf
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_add_f32_e32 v1, v1, v2
	v_mov_b32_dpp v2, v1 row_xmask:8 row_mask:0xf bank_mask:0xf
	s_delay_alu instid0(VALU_DEP_1)
	v_dual_add_f32 v1, v1, v2 :: v_dual_bitop2_b32 v2, 64, v4 bitop3:0x14
	ds_bpermute_b32 v2, v2, v1
	v_cmpx_eq_u32_e32 0, v3
	s_cbranch_execz .LBB0_25
; %bb.24:
	s_wait_dscnt 0x0
	v_dual_add_f32 v1, v1, v2 :: v_dual_lshrrev_b32 v2, 3, v0
	ds_store_b32 v2, v1
.LBB0_25:
	s_or_b32 exec_lo, exec_lo, s0
	s_wait_dscnt 0x0
	s_barrier_signal -1
	v_mov_b32_e32 v1, 0
	s_lshl_b64 s[0:1], s[2:3], 4
	v_cmp_eq_u32_e32 vcc_lo, 0, v0
	s_wait_kmcnt 0x0
	s_add_nc_u64 s[0:1], s[4:5], s[0:1]
	s_barrier_wait -1
	ds_load_b128 v[2:5], v1
	ds_load_b128 v[6:9], v1 offset:16
	s_load_b96 s[4:6], s[0:1], 0x0
	s_wait_dscnt 0x1
	v_dual_add_f32 v2, v2, v3 :: v_dual_add_f32 v3, v4, v5
	s_wait_dscnt 0x0
	v_dual_add_f32 v4, v6, v7 :: v_dual_add_f32 v5, v8, v9
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_dual_add_f32 v2, v2, v3 :: v_dual_add_f32 v3, v4, v5
	v_add_f32_e32 v2, v2, v3
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cvt_u32_f32_e32 v2, v2
	v_lshrrev_b32_e32 v3, 16, v2
	s_wait_xcnt 0x0
	s_and_saveexec_b32 s0, vcc_lo
	s_cbranch_execz .LBB0_28
; %bb.26:
	s_lshl_b64 s[30:31], s[2:3], 2
	s_cmp_lg_u32 s2, 0
	s_add_nc_u64 s[14:15], s[14:15], s[30:31]
	global_store_b32 v1, v3, s[14:15]
	s_cbranch_scc1 .LBB0_28
; %bb.27:
	v_mov_b32_e32 v1, 0
	s_clause 0x1
	global_store_b32 v1, v1, s[22:23]
	global_store_b32 v1, v1, s[26:27]
.LBB0_28:
	s_wait_xcnt 0x0
	s_or_b32 exec_lo, exec_lo, s0
	s_wait_kmcnt 0x0
	v_add_nc_u32_e32 v1, s4, v3
	s_mov_b32 s1, exec_lo
	s_delay_alu instid0(VALU_DEP_1)
	v_add_nc_u32_e32 v1, -1, v1
	v_cmpx_gt_u32_e32 6, v0
	s_cbranch_execz .LBB0_32
; %bb.29:
	v_mov_b32_e32 v4, 0x1f71f
	s_and_saveexec_b32 s0, vcc_lo
	s_cbranch_execz .LBB0_31
; %bb.30:
	global_load_b32 v4, v1, s[8:9] scale_offset
.LBB0_31:
	s_wait_xcnt 0x0
	s_or_b32 exec_lo, exec_lo, s0
	v_mad_u32 v5, s2, 6, v0
	s_wait_loadcnt 0x0
	global_store_b32 v5, v4, s[16:17] scale_offset
.LBB0_32:
	s_wait_xcnt 0x0
	s_or_b32 exec_lo, exec_lo, s1
	s_delay_alu instid0(SALU_CYCLE_1)
	s_mov_b32 s0, exec_lo
	v_cmpx_gt_u32_e64 s6, v0
	s_cbranch_execz .LBB0_36
; %bb.33:
	v_dual_mov_b32 v5, -1 :: v_dual_add_nc_u32 v4, s4, v0
	s_mov_b32 s1, exec_lo
	v_cmpx_lt_u32_e64 v0, v3
	s_cbranch_execz .LBB0_35
; %bb.34:
	s_delay_alu instid0(VALU_DEP_2)
	v_add_nc_u32_e32 v5, 1, v4
	global_load_b32 v5, v5, s[10:11] scale_offset
	s_wait_loadcnt 0x0
	global_load_b32 v5, v5, s[12:13] offset:-4 scale_offset
.LBB0_35:
	s_wait_xcnt 0x0
	s_or_b32 exec_lo, exec_lo, s1
	s_wait_loadcnt 0x0
	global_store_b32 v4, v5, s[18:19] scale_offset
.LBB0_36:
	s_wait_xcnt 0x0
	s_or_b32 exec_lo, exec_lo, s0
	v_and_b32_e32 v2, 0xffff, v2
	v_add_nc_u32_e32 v4, s5, v3
	s_mul_i32 s0, s2, 5
	s_mov_b32 s1, exec_lo
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_mul_lo_u32 v3, v2, 5
	v_min_u32_e32 v2, 0x80, v4
	v_cmpx_gt_u32_e32 5, v0
	s_cbranch_execz .LBB0_38
; %bb.37:
	v_dual_add_nc_u32 v5, s0, v0 :: v_dual_add_nc_u32 v6, 1, v0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_dual_add_nc_u32 v4, v4, v0 :: v_dual_add_nc_u32 v7, 1, v5
	v_mad_u32_u24 v6, v2, v6, v3
	s_delay_alu instid0(VALU_DEP_2)
	v_lshl_add_u32 v8, v7, 2, v7
	global_store_b32 v5, v4, s[20:21] scale_offset
	s_clause 0x1
	global_store_b32 v7, v6, s[22:23] scale_offset
	global_store_b32 v7, v8, s[26:27] scale_offset
.LBB0_38:
	s_wait_xcnt 0x0
	s_or_b32 exec_lo, exec_lo, s1
	s_delay_alu instid0(SALU_CYCLE_1)
	s_mov_b32 s1, exec_lo
	v_cmpx_gt_u32_e32 25, v0
	s_cbranch_execz .LBB0_40
; %bb.39:
	v_mul_lo_u16 v4.l, 0xcd, v0.l
	v_mad_u32 v5, s2, 25, v0
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_lshrrev_b16 v4.l, 10, v4.l
	v_mul_lo_u16 v4.l, v4.l, 5
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_sub_nc_u16 v4.l, v0.l, v4.l
	v_and_b32_e32 v4, 0xff, v4
	s_delay_alu instid0(VALU_DEP_1)
	v_add_nc_u32_e32 v4, s0, v4
	global_store_b32 v5, v4, s[28:29] scale_offset
.LBB0_40:
	s_wait_xcnt 0x0
	s_or_b32 exec_lo, exec_lo, s1
	s_delay_alu instid0(SALU_CYCLE_1)
	s_mov_b32 s0, exec_lo
	v_cmpx_lt_u32_e64 v0, v2
	s_cbranch_execz .LBB0_42
; %bb.41:
	global_load_b32 v1, v1, s[10:11] scale_offset
	s_wait_loadcnt 0x0
	s_wait_xcnt 0x0
	v_dual_add_nc_u32 v3, v3, v0 :: v_dual_add_nc_u32 v1, v1, v0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
	v_lshlrev_b32_e32 v0, 2, v3
	global_load_b32 v8, v1, s[12:13] scale_offset
	s_wait_xcnt 0x0
	v_mov_b32_e32 v1, 0
	v_add_nc_u64_e32 v[4:5], s[24:25], v[0:1]
	v_dual_lshlrev_b32 v0, 2, v2 :: v_dual_add_nc_u32 v2, v2, v2
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_add_nc_u64_e32 v[4:5], v[4:5], v[0:1]
	v_add3_u32 v2, v2, v2, v3
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_add_nc_u64_e32 v[6:7], v[4:5], v[0:1]
	v_add_nc_u64_e32 v[0:1], v[6:7], v[0:1]
	s_wait_loadcnt 0x0
	s_clause 0x4
	global_store_b32 v3, v8, s[24:25] scale_offset
	global_store_b32 v[4:5], v8, off
	global_store_b32 v[6:7], v8, off
	global_store_b32 v[0:1], v8, off
	global_store_b32 v2, v8, s[24:25] scale_offset
.LBB0_42:
	s_endpgm
.Lfunc_end0:
	.size	k_dsv41_advance, .Lfunc_end0-k_dsv41_advance
	.section	.rodata,"a",@progbits
	.p2align	6, 0x0
	.amdhsa_kernel k_dsv41_advance
		.amdhsa_group_segment_fixed_size 64
		.amdhsa_private_segment_fixed_size 0
		.amdhsa_kernarg_size 112
		.amdhsa_user_sgpr_count 2
		.amdhsa_user_sgpr_dispatch_ptr 0
		.amdhsa_user_sgpr_queue_ptr 0
		.amdhsa_user_sgpr_kernarg_segment_ptr 1
		.amdhsa_user_sgpr_dispatch_id 0
		.amdhsa_user_sgpr_kernarg_preload_length 0
		.amdhsa_user_sgpr_kernarg_preload_offset 0
		.amdhsa_user_sgpr_private_segment_size 0
		.amdhsa_wavefront_size32 1
		.amdhsa_uses_dynamic_stack 0
		.amdhsa_enable_private_segment 0
		.amdhsa_system_sgpr_workgroup_id_x 1
		.amdhsa_system_sgpr_workgroup_id_y 0
		.amdhsa_system_sgpr_workgroup_id_z 0
		.amdhsa_system_sgpr_workgroup_info 0
		.amdhsa_system_vgpr_workitem_id 0
		.amdhsa_next_free_vgpr 10
		.amdhsa_next_free_sgpr 66
		.amdhsa_named_barrier_count 0
		.amdhsa_reserve_vcc 1
		.amdhsa_float_round_mode_32 0
		.amdhsa_float_round_mode_16_64 0
		.amdhsa_float_denorm_mode_32 3
		.amdhsa_float_denorm_mode_16_64 3
		.amdhsa_fp16_overflow 0
		.amdhsa_memory_ordered 1
		.amdhsa_forward_progress 1
		.amdhsa_inst_pref_size ((instprefsize(.Lfunc_end0-k_dsv41_advance)<<4)&4080)>>4
		.amdhsa_round_robin_scheduling 0
		.amdhsa_exception_fp_ieee_invalid_op 0
		.amdhsa_exception_fp_denorm_src 0
		.amdhsa_exception_fp_ieee_div_zero 0
		.amdhsa_exception_fp_ieee_overflow 0
		.amdhsa_exception_fp_ieee_underflow 0
		.amdhsa_exception_fp_ieee_inexact 0
		.amdhsa_exception_int_div_zero 0
	.end_amdhsa_kernel
	.text
                                        ; -- End function
	.set .Lk_dsv41_advance.num_vgpr, 10
	.set .Lk_dsv41_advance.num_agpr, 0
	.set .Lk_dsv41_advance.numbered_sgpr, 66
	.set .Lk_dsv41_advance.num_named_barrier, 0
	.set .Lk_dsv41_advance.private_seg_size, 0
	.set .Lk_dsv41_advance.uses_vcc, 1
	.set .Lk_dsv41_advance.uses_flat_scratch, 0
	.set .Lk_dsv41_advance.has_dyn_sized_stack, 0
	.set .Lk_dsv41_advance.has_recursion, 0
	.set .Lk_dsv41_advance.has_indirect_call, 0
	.section	.AMDGPU.csdata,"",@progbits
; Kernel info:
; codeLenInByte = 1772
; TotalNumSgprs: 68
; NumVgprs: 10
; ScratchSize: 0
; MemoryBound: 0
; FloatMode: 240
; IeeeMode: 1
; LDSByteSize: 64 bytes/workgroup (compile time only)
; SGPRBlocks: 0
; VGPRBlocks: 0
; NumSGPRsForWavesPerEU: 68
; NumVGPRsForWavesPerEU: 10
; NamedBarCnt: 0
; Occupancy: 16
; WaveLimiterHint : 1
; COMPUTE_PGM_RSRC2:SCRATCH_EN: 0
; COMPUTE_PGM_RSRC2:USER_SGPR: 2
; COMPUTE_PGM_RSRC2:TRAP_HANDLER: 0
; COMPUTE_PGM_RSRC2:TGID_X_EN: 1
; COMPUTE_PGM_RSRC2:TGID_Y_EN: 0
; COMPUTE_PGM_RSRC2:TGID_Z_EN: 0
; COMPUTE_PGM_RSRC2:TIDIG_COMP_CNT: 0
	.text
	.p2alignl 7, 3214868480
	.fill 96, 4, 3214868480
	.section	.AMDGPU.gpr_maximums,"",@progbits
	.set amdgpu.max_num_vgpr, 0
	.set amdgpu.max_num_agpr, 0
	.set amdgpu.max_num_sgpr, 0
	.set amdgpu.max_num_named_barrier, 0
	.text
	.ident	"AMD clang version 23.0.0git (https://github.com/ROCm/llvm-project.git d177931e65e6057dca59f1c5b95e643d29876db3)"
	.section	".note.GNU-stack","",@progbits
	.addrsig
	.amdgpu_metadata
---
amdhsa.kernels:
  - .args:
      - .offset:         0
        .size:           112
        .value_kind:     by_value
    .gfx1250_revision: B0
    .group_segment_fixed_size: 64
    .kernarg_segment_align: 8
    .kernarg_segment_size: 112
    .max_flat_workgroup_size: 256
    .name:           k_dsv41_advance
    .private_segment_fixed_size: 0
    .sgpr_count:     68
    .sgpr_spill_count: 0
    .symbol:         k_dsv41_advance.kd
    .uses_dynamic_stack: false
    .vgpr_count:     10
    .vgpr_spill_count: 0
    .wavefront_size: 32
amdhsa.target:   amdgcn-amd-amdhsa--gfx1250
amdhsa.version:
  - 1
  - 2
...

	.end_amdgpu_metadata
