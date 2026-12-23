	.amdgcn_target "amdgcn-amd-amdhsa--gfx1250"
	.amdhsa_code_object_version 6
	.text
	.protected	k_dsv41_draft_kv        ; -- Begin function k_dsv41_draft_kv
	.globl	k_dsv41_draft_kv
	.p2align	8
	.type	k_dsv41_draft_kv,@function
k_dsv41_draft_kv:                       ; @k_dsv41_draft_kv
; %bb.0:
	s_mov_b64 s[64:65], 0
	v_nop
	global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
	s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1 ;  msbs: dst=0 src0=0 src1=0 src2=0
	s_load_b32 s2, s[0:1], 0x50 nv
	s_bfe_u32 s3, ttmp6, 0x4000c
	s_and_b32 s4, ttmp6, 15
	s_add_co_i32 s3, s3, 1
	s_getreg_b32 s5, hwreg(HW_REG_IB_STS2, 6, 4)
	s_mul_i32 s3, ttmp9, s3
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
	s_add_co_i32 s4, s4, s3
	s_cmp_eq_u32 s5, 0
	s_mov_b32 s5, 0
	s_cselect_b32 s7, ttmp9, s4
	s_mul_hi_u32 s3, s7, 0xaaaaaaab
	s_delay_alu instid0(SALU_CYCLE_1)
	s_lshr_b32 s6, s3, 1
	s_wait_kmcnt 0x0
	s_cmp_ge_u32 s6, s2
	s_cselect_b32 s3, -1, 0
	s_cmp_gt_u32 s2, 0x1000
	s_cselect_b32 s2, -1, 0
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
	s_or_b32 s2, s3, s2
	s_and_b32 vcc_lo, exec_lo, s2
	s_cbranch_vccnz .LBB0_13
; %bb.1:
	s_clause 0x2
	s_load_b64 s[2:3], s[0:1], 0x18 nv
	s_load_b64 s[8:9], s[0:1], 0x0 nv
	s_load_b32 s10, s[0:1], 0x54 nv
	s_lshl_b32 s4, s7, 9
	v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 3, v0
	s_lshl_b64 s[4:5], s[4:5], 2
	s_wait_kmcnt 0x0
	s_load_b32 s2, s[2:3], s6 offset:0x0 scale_offset
	s_add_nc_u64 s[4:5], s[8:9], s[4:5]
	s_wait_xcnt 0x0
	s_mov_b32 s3, -1
	v_add_nc_u64_e32 v[2:3], s[4:5], v[2:3]
	s_wait_kmcnt 0x0
	s_cmp_lt_u32 s2, s10
	s_cbranch_scc1 .LBB0_4
; %bb.2:
	s_load_b32 s3, s[0:1], 0x58 nv
	s_wait_kmcnt 0x0
	s_cmp_eq_u32 s3, 0
	s_mov_b32 s3, 0
	s_cbranch_scc1 .LBB0_4
; %bb.3:
	v_mov_b64_e32 v[4:5], 0
	global_store_b64 v[2:3], v[4:5], off
.LBB0_4:
	s_and_not1_b32 vcc_lo, exec_lo, s3
	s_cbranch_vccnz .LBB0_13
; %bb.5:
	global_load_b64 v[4:5], v[2:3], off
	s_load_b32 s3, s[0:1], 0x58 nv
	s_wait_kmcnt 0x0
	s_cmp_eq_u32 s3, 0
	s_cbranch_scc1 .LBB0_7
; %bb.6:
	v_mov_b64_e32 v[6:7], 0
	global_store_b64 v[2:3], v[6:7], off
.LBB0_7:
	s_wait_xcnt 0x0
	v_mov_b16_e32 v6.h, 0
	s_wait_loadcnt 0x0
	v_mov_b16_e32 v6.l, v5.h
	v_mov_b16_e32 v1.l, v4.h
	s_mov_b32 s3, exec_lo
	v_mov_b16_e32 v1.h, v6.h
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_and_b32_e32 v2, 1, v6
	v_and_b32_e32 v1, 1, v1
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_add3_u32 v2, v5, v2, 0x7fff
	v_add3_u32 v1, v4, v1, 0x7fff
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_and_b32_e32 v3, 0xffff0000, v2
	v_and_b32_e32 v2, 0xffff0000, v1
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_pk_mul_f32 v[4:5], v[2:3], v[2:3]
	v_dual_add_f32 v1, v4, v5 :: v_dual_bitop2_b32 v5, 31, v0 bitop3:0x40
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v4, v1 row_xmask:1 row_mask:0xf bank_mask:0xf
	v_dual_lshlrev_b32 v7, 2, v5 :: v_dual_add_f32 v1, v1, v4
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v4, v1 row_xmask:2 row_mask:0xf bank_mask:0xf
	v_add_f32_e32 v1, v1, v4
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v4, v1 row_xmask:4 row_mask:0xf bank_mask:0xf
	v_add_f32_e32 v1, v1, v4
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v4, v1 row_xmask:8 row_mask:0xf bank_mask:0xf
	v_dual_add_f32 v1, v1, v4 :: v_dual_bitop2_b32 v4, 64, v7 bitop3:0x14
	ds_bpermute_b32 v4, v4, v1
	v_cmpx_eq_u32_e32 0, v5
	s_cbranch_execz .LBB0_9
; %bb.8:
	s_wait_dscnt 0x0
	v_add_f32_e32 v1, v1, v4
	v_lshrrev_b32_e32 v4, 3, v0
	ds_store_b32 v4, v1
.LBB0_9:
	s_or_b32 exec_lo, exec_lo, s3
	s_load_b64 s[8:9], s[0:1], 0x8 nv
	s_wait_storecnt_dscnt 0x0
	s_barrier_signal -1
	s_mul_i32 s4, s6, 3
	s_mov_b32 s3, 0
	s_sub_co_i32 s4, s7, s4
	s_mov_b32 s11, s3
	s_lshl_b32 s10, s4, 10
	v_mov_b32_e32 v1, 0
	s_mov_b32 s5, exec_lo
	s_barrier_wait -1
	s_wait_kmcnt 0x0
	s_add_nc_u64 s[8:9], s[8:9], s[10:11]
	ds_load_b128 v[8:11], v1
	ds_load_b128 v[12:15], v1 offset:16
	global_load_b32 v7, v0, s[8:9] scale_offset
	s_wait_dscnt 0x1
	v_dual_mov_b32 v4, v9 :: v_dual_mov_b32 v5, v10
	s_wait_dscnt 0x0
	v_dual_mov_b32 v9, v11 :: v_dual_mov_b32 v10, v13
	v_mov_b32_e32 v11, v14
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
	v_pk_add_f32 v[4:5], v[4:5], v[8:9]
	v_mov_b32_e32 v13, v15
	v_pk_add_f32 v[8:9], v[10:11], v[12:13]
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
	v_dual_mov_b32 v10, v4 :: v_dual_mov_b32 v11, v8
	v_mov_b32_e32 v8, v5
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_pk_add_f32 v[4:5], v[10:11], v[8:9]
	v_add_f32_e32 v4, v4, v5
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mul_f32_e32 v4, 0x3b000000, v4
	v_add_f32_e32 v4, 0x1e3ce508, v4
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
	v_rsq_f32_e32 v4, v4
	v_nop
	v_pk_mul_f32 v[2:3], v[4:5], v[2:3] op_sel_hi:[0,1]
	s_wait_loadcnt 0x0
	v_mov_b16_e32 v8.l, v7.l
	v_and_b32_e32 v5, 0xffff0000, v7
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_lshlrev_b32_e32 v4, 16, v8
	v_pk_mul_f32 v[2:3], v[2:3], v[4:5]
	v_mov_b16_e32 v4.h, v6.h
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
	v_mov_b16_e32 v6.l, v3.h
	v_mov_b16_e32 v4.l, v2.h
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_and_b32_e32 v5, 1, v6
	v_and_b32_e32 v4, 1, v4
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_add3_u32 v3, v3, v5, 0x7fff
	v_add3_u32 v2, v2, v4, 0x7fff
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_and_b32_e32 v3, 0xffff0000, v3
	v_and_b32_e32 v2, 0xffff0000, v2
	v_cmpx_lt_u32_e32 0xdf, v0
	s_cbranch_execz .LBB0_11
; %bb.10:
	s_load_b64 s[8:9], s[0:1], 0x10 nv
	s_lshl_b32 s6, s6, 6
	s_mov_b32 s7, s3
	v_mov_b16_e32 v8.h, 0
	s_lshl_b64 s[6:7], s[6:7], 2
	s_wait_kmcnt 0x0
	s_add_nc_u64 s[6:7], s[8:9], s[6:7]
	global_load_b64 v[4:5], v0, s[6:7] offset:-1792 scale_offset
	s_wait_loadcnt 0x0
	v_pk_mul_f32 v[6:7], v[4:5], v[2:3] op_sel_hi:[1,0]
	v_pk_mul_f32 v[2:3], v[4:5], v[2:3] op_sel:[1,1] op_sel_hi:[0,1]
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
	v_pk_add_f32 v[4:5], v[6:7], v[2:3]
	v_pk_add_f32 v[2:3], v[6:7], v[2:3] neg_lo:[0,1] neg_hi:[0,1]
	v_mov_b16_e32 v3.h, v8.h
	v_mov_b16_e32 v8.l, v5.h
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_mov_b16_e32 v3.l, v2.h
	v_and_b32_e32 v4, 1, v8
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_and_b32_e32 v3, 1, v3
	v_add3_u32 v4, v5, v4, 0x7fff
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_add3_u32 v2, v2, v3, 0x7fff
	v_and_b32_e32 v3, 0xffff0000, v4
	s_delay_alu instid0(VALU_DEP_2)
	v_and_b32_e32 v2, 0xffff0000, v2
.LBB0_11:
	s_or_b32 exec_lo, exec_lo, s5
	s_delay_alu instid0(VALU_DEP_1)
	v_cmp_gt_f32_e64 s5, |v2|, |v3|
	s_load_b64 s[6:7], s[0:1], s4 offset:0x20 scale_offset nv
	v_mov_b16_e32 v6.l, v1.l
	v_mov_b16_e32 v6.h, v1.l
	s_lshl_b64 s[8:9], s[2:3], 9
	v_cndmask_b32_e64 v4, |v3|, |v2|, s5
	s_mov_b32 s5, exec_lo
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v5, v4 row_xmask:1 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e32 vcc_lo, v4, v5
	v_cndmask_b32_e32 v4, v5, v4, vcc_lo
	s_wait_kmcnt 0x0
	s_add_nc_u64 s[6:7], s[6:7], s[8:9]
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v5, v4 row_xmask:2 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e32 vcc_lo, v4, v5
	v_cndmask_b32_e32 v4, v5, v4, vcc_lo
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v5, v4 row_xmask:4 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e32 vcc_lo, v4, v5
	v_cndmask_b32_e32 v4, v5, v4, vcc_lo
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v5, v4 row_xmask:8 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e32 vcc_lo, v4, v5
	v_cndmask_b32_e32 v4, v5, v4, vcc_lo
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_max_num_f32_e32 v4, v4, v4
	v_max_num_f32_e32 v4, 0x38d1b717, v4
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mul_f32_e32 v4, 0x3b124925, v4
	v_and_b32_e32 v5, 0x7fffff, v4
	v_lshrrev_b32_e32 v4, 23, v4
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_cmp_ne_u32_e32 vcc_lo, 0, v5
	v_add_co_ci_u32_e64 v4, null, 0, v4, vcc_lo
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_lshlrev_b32_e32 v5, 23, v4
	v_sub_nc_u32_e32 v5, 0x7f000000, v5
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
	v_dual_mul_f32 v2, v2, v5 :: v_dual_mul_f32 v3, v3, v5
	v_and_b32_e32 v5, 15, v0
	v_cvt_pk_fp8_f32 v6.l, v2, v3
	global_store_b16 v0, v6, s[6:7] scale_offset
	s_wait_xcnt 0x0
	v_cmpx_eq_u32_e32 0, v5
	s_cbranch_execz .LBB0_13
; %bb.12:
	s_mov_b32 s5, s3
	v_lshrrev_b32_e32 v0, 4, v0
	s_lshl_b64 s[4:5], s[4:5], 3
	s_lshl_b64 s[2:3], s[2:3], 4
	s_add_nc_u64 s[0:1], s[0:1], s[4:5]
	s_load_b64 s[0:1], s[0:1], 0x38 nv
	s_wait_kmcnt 0x0
	s_add_nc_u64 s[0:1], s[0:1], s[2:3]
	global_store_b8 v0, v4, s[0:1]
.LBB0_13:
	s_endpgm
.Lfunc_end0:
	.size	k_dsv41_draft_kv, .Lfunc_end0-k_dsv41_draft_kv
	.section	.rodata,"a",@progbits
	.p2align	6, 0x0
	.amdhsa_kernel k_dsv41_draft_kv
		.amdhsa_group_segment_fixed_size 32
		.amdhsa_private_segment_fixed_size 0
		.amdhsa_kernarg_size 96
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
		.amdhsa_next_free_vgpr 16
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
		.amdhsa_inst_pref_size ((instprefsize(.Lfunc_end0-k_dsv41_draft_kv)<<4)&4080)>>4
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
	.set .Lk_dsv41_draft_kv.num_vgpr, 16
	.set .Lk_dsv41_draft_kv.num_agpr, 0
	.set .Lk_dsv41_draft_kv.numbered_sgpr, 66
	.set .Lk_dsv41_draft_kv.num_named_barrier, 0
	.set .Lk_dsv41_draft_kv.private_seg_size, 0
	.set .Lk_dsv41_draft_kv.uses_vcc, 1
	.set .Lk_dsv41_draft_kv.uses_flat_scratch, 0
	.set .Lk_dsv41_draft_kv.has_dyn_sized_stack, 0
	.set .Lk_dsv41_draft_kv.has_recursion, 0
	.set .Lk_dsv41_draft_kv.has_indirect_call, 0
	.section	.AMDGPU.csdata,"",@progbits
; Kernel info:
; codeLenInByte = 1344
; TotalNumSgprs: 68
; NumVgprs: 16
; ScratchSize: 0
; MemoryBound: 0
; FloatMode: 240
; IeeeMode: 1
; LDSByteSize: 32 bytes/workgroup (compile time only)
; SGPRBlocks: 0
; VGPRBlocks: 0
; NumSGPRsForWavesPerEU: 68
; NumVGPRsForWavesPerEU: 16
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
        .size:           96
        .value_kind:     by_value
    .gfx1250_revision: B0
    .group_segment_fixed_size: 32
    .kernarg_segment_align: 8
    .kernarg_segment_size: 96
    .max_flat_workgroup_size: 256
    .name:           k_dsv41_draft_kv
    .private_segment_fixed_size: 0
    .sgpr_count:     68
    .sgpr_spill_count: 0
    .symbol:         k_dsv41_draft_kv.kd
    .uses_dynamic_stack: false
    .vgpr_count:     16
    .vgpr_spill_count: 0
    .wavefront_size: 32
amdhsa.target:   amdgcn-amd-amdhsa--gfx1250
amdhsa.version:
  - 1
  - 2
...

	.end_amdgpu_metadata
