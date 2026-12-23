	.amdgcn_target "amdgcn-amd-amdhsa--gfx1250"
	.amdhsa_code_object_version 6
	.text
	.protected	k_dsv41_markov          ; -- Begin function k_dsv41_markov
	.globl	k_dsv41_markov
	.p2align	8
	.type	k_dsv41_markov,@function
k_dsv41_markov:                         ; @k_dsv41_markov
; %bb.0:
	s_mov_b64 s[64:65], 0
	v_nop
	global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
	s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1 ;  msbs: dst=0 src0=0 src1=0 src2=0
	s_load_b96 s[12:14], s[0:1], 0x28 nv
	s_bfe_u32 s2, ttmp6, 0x4000c
	s_and_b32 s3, ttmp6, 15
	s_add_co_i32 s2, s2, 1
	s_getreg_b32 s4, hwreg(HW_REG_IB_STS2, 6, 4)
	s_mul_i32 s2, ttmp9, s2
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
	s_add_co_i32 s3, s3, s2
	s_cmp_eq_u32 s4, 0
	s_cselect_b32 s3, ttmp9, s3
	s_mul_hi_u32 s2, s3, 0x81848da9
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
	s_lshr_b32 s15, s2, 7
	s_lshl_b32 s2, s15, 4
	s_wait_kmcnt 0x0
	s_cmp_ge_u32 s2, s12
	s_cselect_b32 s4, -1, 0
	s_cmp_gt_u32 s12, 0xc0
	s_cselect_b32 s5, -1, 0
	s_cmp_gt_u32 s13, 4
	s_cselect_b32 s6, -1, 0
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
	s_or_b32 s5, s5, s6
	s_or_b32 s4, s5, s4
	s_cmp_gt_u32 s14, 3
	s_cselect_b32 s5, -1, 0
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
	s_or_b32 s4, s4, s5
	s_and_b32 vcc_lo, exec_lo, s4
	s_cbranch_vccnz .LBB0_10
; %bb.1:
	v_dual_mov_b32 v2, 0 :: v_dual_bitop2_b32 v1, 15, v0 bitop3:0x40
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_or_b32_e32 v15, s2, v1
	v_cmp_gt_u32_e32 vcc_lo, s12, v15
	s_and_saveexec_b32 s4, vcc_lo
	s_cbranch_execz .LBB0_3
; %bb.2:
	s_load_b64 s[6:7], s[0:1], 0x0 nv
	v_mad_u32 v2, v15, 6, s13
	s_wait_kmcnt 0x0
	global_load_b32 v2, v2, s[6:7] scale_offset
.LBB0_3:
	s_wait_xcnt 0x0
	s_or_b32 exec_lo, exec_lo, s4
	s_load_b256 s[4:11], s[0:1], 0x8 nv
	v_dual_lshrrev_b32 v3, 5, v0 :: v_dual_lshrrev_b32 v14, 4, v0
	s_mulk_i32 s15, 0xfd
	v_mov_b64_e32 v[12:13], 0
	s_wait_xcnt 0x0
	s_sub_co_i32 s0, s3, s15
	s_mov_b32 s1, exec_lo
	v_lshl_or_b32 v3, s0, 3, v3
	s_delay_alu instid0(VALU_DEP_1)
	v_cmpx_gt_u32_e32 0x7e4, v3
	s_cbranch_execz .LBB0_7
; %bb.4:
	s_wait_loadcnt 0x0
	v_dual_lshlrev_b32 v16, 4, v3 :: v_dual_lshlrev_b32 v3, 8, v2
	v_cmp_gt_u32_e64 s0, 0x1f900, v2
	v_dual_mov_b32 v11, 0 :: v_dual_bitop2_b32 v17, 1, v14 bitop3:0x40
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_dual_cndmask_b32 v10, 0, v3, s0 :: v_dual_bitop2_b32 v4, v16, v1 bitop3:0x54
	v_mov_b32_e32 v3, v11
	s_and_b32 s0, vcc_lo, s0
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_3)
	v_lshlrev_b32_e32 v2, 9, v4
	s_wait_kmcnt 0x0
	v_lshl_add_u64 v[4:5], v[10:11], 1, s[4:5]
	v_lshlrev_b32_e32 v10, 5, v17
	v_add_nc_u64_e32 v[2:3], s[6:7], v[2:3]
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_add_nc_u64_e32 v[12:13], v[4:5], v[10:11]
	v_add_nc_u64_e32 v[42:43], v[2:3], v[10:11]
	s_clause 0x1
	global_load_b128 v[22:25], v[12:13], off offset:16
	global_load_b128 v[18:21], v[12:13], off
	s_clause 0x1
	global_load_b128 v[30:33], v[42:43], off offset:16
	global_load_b128 v[26:29], v[42:43], off
	s_clause 0x1
	global_load_b128 v[38:41], v[12:13], off offset:80
	global_load_b128 v[34:37], v[12:13], off offset:64
	s_wait_loadcnt 0x2
	v_wmma_f32_16x16x32_bf16 v[2:9], v[26:33], v[18:25], 0
	s_clause 0x1
	global_load_b128 v[22:25], v[42:43], off offset:80
	global_load_b128 v[18:21], v[42:43], off offset:64
	s_clause 0x1
	global_load_b128 v[30:33], v[12:13], off offset:144
	global_load_b128 v[26:29], v[12:13], off offset:128
	s_wait_loadcnt 0x2
	v_wmma_f32_16x16x32_bf16 v[2:9], v[18:25], v[34:41], v[2:9]
	s_clause 0x1
	global_load_b128 v[22:25], v[42:43], off offset:144
	global_load_b128 v[18:21], v[42:43], off offset:128
	s_clause 0x1
	global_load_b128 v[38:41], v[12:13], off offset:208
	global_load_b128 v[34:37], v[12:13], off offset:192
	s_wait_loadcnt 0x2
	v_wmma_f32_16x16x32_bf16 v[2:9], v[18:25], v[26:33], v[2:9]
	s_clause 0x1
	global_load_b128 v[22:25], v[42:43], off offset:208
	global_load_b128 v[18:21], v[42:43], off offset:192
	s_clause 0x1
	global_load_b128 v[30:33], v[12:13], off offset:272
	global_load_b128 v[26:29], v[12:13], off offset:256
	s_wait_loadcnt 0x2
	v_wmma_f32_16x16x32_bf16 v[2:9], v[18:25], v[34:41], v[2:9]
	s_clause 0x1
	global_load_b128 v[22:25], v[42:43], off offset:272
	global_load_b128 v[18:21], v[42:43], off offset:256
	s_clause 0x1
	global_load_b128 v[38:41], v[12:13], off offset:336
	global_load_b128 v[34:37], v[12:13], off offset:320
	s_wait_loadcnt 0x2
	v_wmma_f32_16x16x32_bf16 v[2:9], v[18:25], v[26:33], v[2:9]
	s_clause 0x1
	global_load_b128 v[22:25], v[42:43], off offset:336
	global_load_b128 v[18:21], v[42:43], off offset:320
	s_clause 0x1
	global_load_b128 v[30:33], v[12:13], off offset:400
	global_load_b128 v[26:29], v[12:13], off offset:384
	s_wait_loadcnt 0x2
	v_wmma_f32_16x16x32_bf16 v[2:9], v[18:25], v[34:41], v[2:9]
	s_clause 0x3
	global_load_b128 v[22:25], v[42:43], off offset:400
	global_load_b128 v[18:21], v[42:43], off offset:384
	global_load_b128 v[38:41], v[42:43], off offset:464
	global_load_b128 v[34:37], v[42:43], off offset:448
	s_wait_loadcnt 0x2
	v_wmma_f32_16x16x32_bf16 v[2:9], v[18:25], v[26:33], v[2:9]
	s_clause 0x1
	global_load_b128 v[22:25], v[12:13], off offset:464
	global_load_b128 v[18:21], v[12:13], off offset:448
	s_wait_xcnt 0x0
	v_mov_b64_e32 v[12:13], 0
	s_wait_loadcnt 0x0
	v_wmma_f32_16x16x32_bf16 v[2:9], v[34:41], v[18:25], v[2:9]
	s_and_saveexec_b32 s3, s0
	s_cbranch_execz .LBB0_6
; %bb.5:
	v_mad_u32 v10, v15, 5, s13
	v_nop
	v_nop
	v_nop
	v_lshl_or_b32 v20, v17, 3, v16
	v_mov_b32_e32 v21, v11
	v_mul_lo_u32 v10, 0x7e40, v10
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_lshl_add_u64 v[10:11], v[10:11], 2, s[8:9]
	v_lshl_add_u64 v[22:23], v[20:21], 2, v[10:11]
	s_clause 0x1
	global_load_b128 v[10:13], v[22:23], off
	global_load_b128 v[16:19], v[22:23], off offset:16
	s_wait_loadcnt 0x1
	v_pk_add_f32 v[2:3], v[2:3], v[10:11]
	v_pk_add_f32 v[4:5], v[4:5], v[12:13]
	s_wait_loadcnt 0x0
	v_pk_add_f32 v[6:7], v[6:7], v[16:17]
	v_pk_add_f32 v[8:9], v[8:9], v[18:19]
	s_clause 0x1
	global_store_b128 v[22:23], v[2:5], off
	global_store_b128 v[22:23], v[6:9], off offset:16
	v_cmp_gt_f32_e32 vcc_lo, v3, v2
	v_cndmask_b32_e32 v10, v2, v3, vcc_lo
	v_cndmask_b32_e64 v11, 0, 1, vcc_lo
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, v4, v10
	v_cndmask_b32_e64 v10, v10, v4, s0
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_cndmask_b32_e64 v11, v11, 2, s0
	v_cmp_gt_f32_e32 vcc_lo, v5, v10
	v_cndmask_b32_e32 v10, v10, v5, vcc_lo
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_cndmask_b32_e64 v11, v11, 3, vcc_lo
	v_cmp_gt_f32_e64 s0, v6, v10
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
	v_cndmask_b32_e64 v10, v10, v6, s0
	v_cndmask_b32_e64 v11, v11, 4, s0
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
	v_cmp_gt_f32_e32 vcc_lo, v7, v10
	v_cndmask_b32_e32 v10, v10, v7, vcc_lo
	v_cndmask_b32_e64 v11, v11, 5, vcc_lo
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, v8, v10
	v_cndmask_b32_e64 v10, v10, v8, s0
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_cndmask_b32_e64 v11, v11, 6, s0
	v_cmp_gt_f32_e32 vcc_lo, v9, v10
	v_cndmask_b32_e32 v10, v10, v9, vcc_lo
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_cndmask_b32_e64 v11, v11, 7, vcc_lo
	v_cmp_neq_f32_e64 s0, 0, v10
	s_delay_alu instid0(VALU_DEP_1)
	v_cndmask_b32_e64 v10, 0, v10, s0
	s_mul_i32 s0, s14, 0x7e40
	s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
	v_add3_u32 v11, s0, v20, v11
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
	v_cmp_lt_i32_e32 vcc_lo, -1, v10
	v_cndmask_b32_e64 v12, -1, 0x80000000, vcc_lo
	v_xor_b32_e32 v13, v12, v10
	s_delay_alu instid0(VALU_DEP_4)
	v_not_b32_e32 v12, v11
.LBB0_6:
	s_wait_xcnt 0x0
	s_or_b32 exec_lo, exec_lo, s3
.LBB0_7:
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
	s_or_b32 exec_lo, exec_lo, s1
	v_lshlrev_b32_e32 v1, 3, v1
	v_cmp_gt_u32_e32 vcc_lo, 16, v0
	v_lshl_or_b32 v1, v14, 7, v1
	ds_store_b64 v1, v[12:13]
	s_wait_storecnt 0x0
	s_wait_loadcnt_dscnt 0x0
	s_barrier_signal -1
	v_or_b32_e32 v1, s2, v0
	s_delay_alu instid0(VALU_DEP_1)
	v_cmp_gt_u32_e64 s0, s12, v1
	s_and_b32 s0, vcc_lo, s0
	s_barrier_wait -1
	s_and_saveexec_b32 s1, s0
	s_cbranch_execz .LBB0_10
; %bb.8:
	v_lshlrev_b32_e32 v1, 3, v0
	ds_load_2addr_b64 v[2:5], v1 offset1:16
	s_wait_dscnt 0x0
	v_max_u64 v[6:7], v[4:5], v[2:3]
	ds_load_2addr_b64 v[2:5], v1 offset0:32 offset1:48
	s_wait_dscnt 0x0
	v_max_u64 v[2:3], v[2:3], v[6:7]
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
	v_max_u64 v[6:7], v[4:5], v[2:3]
	ds_load_2addr_b64 v[2:5], v1 offset0:64 offset1:80
	s_wait_dscnt 0x0
	v_max_u64 v[2:3], v[2:3], v[6:7]
	v_max_u64 v[6:7], v[4:5], v[2:3]
	ds_load_2addr_b64 v[2:5], v1 offset0:96 offset1:112
	s_wait_dscnt 0x0
	v_max_u64 v[2:3], v[2:3], v[6:7]
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
	v_max_u64 v[6:7], v[4:5], v[2:3]
	ds_load_2addr_b64 v[2:5], v1 offset0:128 offset1:144
	s_wait_dscnt 0x0
	v_max_u64 v[2:3], v[2:3], v[6:7]
	v_max_u64 v[6:7], v[4:5], v[2:3]
	ds_load_2addr_b64 v[2:5], v1 offset0:160 offset1:176
	s_wait_dscnt 0x0
	v_max_u64 v[2:3], v[2:3], v[6:7]
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
	v_max_u64 v[6:7], v[4:5], v[2:3]
	ds_load_2addr_b64 v[2:5], v1 offset0:192 offset1:208
	s_wait_dscnt 0x0
	v_max_u64 v[2:3], v[2:3], v[6:7]
	v_max_u64 v[6:7], v[4:5], v[2:3]
	ds_load_2addr_b64 v[2:5], v1 offset0:224 offset1:240
	s_wait_dscnt 0x0
	v_max_u64 v[2:3], v[2:3], v[6:7]
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_max_u64 v[2:3], v[4:5], v[2:3]
	v_cmp_ne_u64_e32 vcc_lo, 0, v[2:3]
	s_and_b32 exec_lo, exec_lo, vcc_lo
	s_cbranch_execz .LBB0_10
; %bb.9:
	s_lshl_b32 s0, s2, 3
	s_mov_b32 s1, 0
	s_wait_kmcnt 0x0
	s_add_nc_u64 s[0:1], s[10:11], s[0:1]
	global_atomic_max_u64 v0, v[2:3], s[0:1] scale_offset scope:SCOPE_DEV
.LBB0_10:
	s_endpgm
.Lfunc_end0:
	.size	k_dsv41_markov, .Lfunc_end0-k_dsv41_markov
	.section	.rodata,"a",@progbits
	.p2align	6, 0x0
	.amdhsa_kernel k_dsv41_markov
		.amdhsa_group_segment_fixed_size 2048
		.amdhsa_private_segment_fixed_size 0
		.amdhsa_kernarg_size 56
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
		.amdhsa_next_free_vgpr 44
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
		.amdhsa_inst_pref_size ((instprefsize(.Lfunc_end0-k_dsv41_markov)<<4)&4080)>>4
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
	.set .Lk_dsv41_markov.num_vgpr, 44
	.set .Lk_dsv41_markov.num_agpr, 0
	.set .Lk_dsv41_markov.numbered_sgpr, 66
	.set .Lk_dsv41_markov.num_named_barrier, 0
	.set .Lk_dsv41_markov.private_seg_size, 0
	.set .Lk_dsv41_markov.uses_vcc, 1
	.set .Lk_dsv41_markov.uses_flat_scratch, 0
	.set .Lk_dsv41_markov.has_dyn_sized_stack, 0
	.set .Lk_dsv41_markov.has_recursion, 0
	.set .Lk_dsv41_markov.has_indirect_call, 0
	.section	.AMDGPU.csdata,"",@progbits
; Kernel info:
; codeLenInByte = 1724
; TotalNumSgprs: 68
; NumVgprs: 44
; ScratchSize: 0
; MemoryBound: 1
; FloatMode: 240
; IeeeMode: 1
; LDSByteSize: 2048 bytes/workgroup (compile time only)
; SGPRBlocks: 0
; VGPRBlocks: 2
; NumSGPRsForWavesPerEU: 68
; NumVGPRsForWavesPerEU: 44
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
        .size:           56
        .value_kind:     by_value
    .gfx1250_revision: B0
    .group_segment_fixed_size: 2048
    .kernarg_segment_align: 8
    .kernarg_segment_size: 56
    .max_flat_workgroup_size: 256
    .name:           k_dsv41_markov
    .private_segment_fixed_size: 0
    .sgpr_count:     68
    .sgpr_spill_count: 0
    .symbol:         k_dsv41_markov.kd
    .uses_dynamic_stack: false
    .vgpr_count:     44
    .vgpr_spill_count: 0
    .wavefront_size: 32
amdhsa.target:   amdgcn-amd-amdhsa--gfx1250
amdhsa.version:
  - 1
  - 2
...

	.end_amdgpu_metadata
