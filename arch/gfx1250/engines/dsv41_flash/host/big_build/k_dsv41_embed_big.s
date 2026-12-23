	.amdgcn_target "amdgcn-amd-amdhsa--gfx1250"
	.amdhsa_code_object_version 6
	.text
	.protected	k_dsv41_embed           ; -- Begin function k_dsv41_embed
	.globl	k_dsv41_embed
	.p2align	8
	.type	k_dsv41_embed,@function
k_dsv41_embed:                          ; @k_dsv41_embed
; %bb.0:
	s_mov_b64 s[64:65], 0
	v_nop
	global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
	s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1 ;  msbs: dst=0 src0=0 src1=0 src2=0
	s_load_b64 s[8:9], s[0:1], 0x18 nv
	s_bfe_u32 s2, ttmp6, 0x4000c
	s_and_b32 s3, ttmp6, 15
	s_add_co_i32 s2, s2, 1
	s_getreg_b32 s4, hwreg(HW_REG_IB_STS2, 6, 4)
	s_mul_i32 s2, ttmp9, s2
	s_mov_b32 s11, 0
	s_add_co_i32 s3, s3, s2
	s_cmp_eq_u32 s4, 0
	s_cselect_b32 s10, ttmp9, s3
	s_wait_kmcnt 0x0
	s_cmp_ge_u32 s10, s8
	s_cselect_b32 s2, -1, 0
	s_cmp_gt_u32 s8, 0x1000
	s_cselect_b32 s3, -1, 0
	s_cmp_gt_u32 s9, 7
	s_cselect_b32 s4, -1, 0
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
	s_or_b32 s3, s3, s4
	s_or_b32 s2, s3, s2
	s_delay_alu instid0(SALU_CYCLE_1)
	s_and_b32 vcc_lo, exec_lo, s2
	s_cbranch_vccnz .LBB0_4
; %bb.1:
	s_clause 0x1
	s_load_b128 s[4:7], s[0:1], 0x0 nv
	s_load_b64 s[2:3], s[0:1], 0x10 nv
	s_wait_xcnt 0x0
	s_mov_b32 s1, -1
	s_cmp_lt_u32 s9, 4
	s_mov_b32 s0, s10
	s_cbranch_scc0 .LBB0_5
; %bb.2:
	s_and_b32 vcc_lo, exec_lo, s1
	s_mov_b32 s8, 0x1f71f
	s_cbranch_vccnz .LBB0_10
.LBB0_3:
	s_and_not1_b32 vcc_lo, exec_lo, s11
	s_cbranch_vccz .LBB0_11
.LBB0_4:
	s_endpgm
.LBB0_5:
	s_mul_i32 s0, s8, 0xcccd
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
	s_and_b32 s0, s0, 0xffff
	s_cmp_lt_u32 s0, 0x3334
	s_cselect_b32 s0, -1, 0
	s_cmp_lt_u32 s8, 0x3c1
	s_cselect_b32 s1, -1, 0
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
	s_and_b32 s0, s1, s0
	s_and_b32 vcc_lo, exec_lo, s0
	s_cbranch_vccz .LBB0_8
; %bb.6:
	s_mul_hi_u32 s0, s10, 0xcccccccd
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
	s_lshr_b32 s0, s0, 2
	s_mul_i32 s1, s0, 5
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
	s_sub_co_i32 s1, s10, s1
	s_cmp_eq_u32 s1, 0
	s_cbranch_scc1 .LBB0_9
; %bb.7:
	s_mov_b32 s11, -1
                                        ; implicit-def: $sgpr0
	s_mov_b32 s8, 0x1f71f
	s_branch .LBB0_3
.LBB0_8:
                                        ; implicit-def: $sgpr0
	s_mov_b32 s8, 0x1f71f
	s_branch .LBB0_3
.LBB0_9:
	s_mul_i32 s0, s0, 6
	s_mov_b32 s8, 0x1f71f
	s_cbranch_execz .LBB0_3
.LBB0_10:
	s_wait_kmcnt 0x0
	s_load_b32 s8, s[4:5], s0 offset:0x0 scale_offset
.LBB0_11:
	s_and_b32 s0, s9, 3
	s_mov_b32 s1, 0
	s_mulk_i32 s0, 0x81c0
	v_dual_mov_b32 v11, 0 :: v_dual_mov_b32 v2, 0
	s_wait_kmcnt 0x0
	s_add_co_i32 s9, s8, s0
	v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v4, 0
	s_cmp_lt_u32 s9, 0x7e40
	s_mul_i32 s0, s9, 0x1400
	v_mov_b32_e32 v5, 0
	s_cselect_b32 s8, -1, 0
	s_lshl_b64 s[4:5], s[0:1], 1
	s_cmp_gt_u32 s9, 0x7e3f
	s_add_nc_u64 s[4:5], s[6:7], s[4:5]
	s_cbranch_scc1 .LBB0_13
; %bb.12:
	global_load_b64 v[4:5], v0, s[4:5] scale_offset
	s_wait_loadcnt 0x0
	v_mov_b16_e32 v1.l, v4.l
	v_mov_b16_e32 v6.l, v5.l
	v_and_b32_e32 v3, 0xffff0000, v4
	v_and_b32_e32 v5, 0xffff0000, v5
	s_delay_alu instid0(VALU_DEP_3)
	v_dual_lshlrev_b32 v2, 16, v1 :: v_dual_lshlrev_b32 v4, 16, v6
.LBB0_13:
	s_mul_i32 s0, s10, 0x1400
	v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v10, 4, v0
	v_cndmask_b32_e64 v1, 0, 1, s8
	s_lshl_b64 s[0:1], s[0:1], 2
	v_dual_mov_b32 v8, 0 :: v_dual_mov_b32 v9, 0
	s_add_nc_u64 s[2:3], s[2:3], s[0:1]
	s_delay_alu instid0(VALU_DEP_2)
	v_cmp_ne_u32_e64 s0, 1, v1
	v_add_nc_u64_e32 v[14:15], s[2:3], v[10:11]
	s_and_not1_b32 vcc_lo, exec_lo, s8
	global_store_b128 v0, v[2:5], s[2:3] scale_offset
	s_cbranch_vccnz .LBB0_15
; %bb.14:
	global_load_b64 v[2:3], v0, s[4:5] offset:2048 scale_offset
	s_wait_loadcnt 0x0
	v_mov_b16_e32 v1.l, v2.l
	v_mov_b16_e32 v4.l, v3.l
	v_and_b32_e32 v7, 0xffff0000, v2
	v_and_b32_e32 v9, 0xffff0000, v3
	s_delay_alu instid0(VALU_DEP_3)
	v_dual_lshlrev_b32 v11, 16, v1 :: v_dual_lshlrev_b32 v8, 16, v4
.LBB0_15:
	s_delay_alu instid0(VALU_DEP_1)
	v_dual_mov_b32 v6, v11 :: v_dual_mov_b32 v2, 0
	v_dual_mov_b32 v10, 0 :: v_dual_mov_b32 v11, 0
	v_dual_mov_b32 v12, 0 :: v_dual_mov_b32 v13, 0
	s_and_b32 vcc_lo, exec_lo, s0
	global_store_b128 v[14:15], v[6:9], off offset:4096
	s_cbranch_vccnz .LBB0_17
; %bb.16:
	global_load_b64 v[4:5], v0, s[4:5] offset:4096 scale_offset
	s_wait_loadcnt 0x0
	v_mov_b16_e32 v1.l, v4.l
	v_mov_b16_e32 v3.l, v5.l
	v_and_b32_e32 v11, 0xffff0000, v4
	v_and_b32_e32 v13, 0xffff0000, v5
	s_delay_alu instid0(VALU_DEP_3)
	v_dual_lshlrev_b32 v10, 16, v1 :: v_dual_lshlrev_b32 v12, 16, v3
.LBB0_17:
	v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v4, 0
	v_mov_b32_e32 v5, 0
	s_and_b32 vcc_lo, exec_lo, s0
	global_store_b128 v[14:15], v[10:13], off offset:8192
	s_cbranch_vccnz .LBB0_19
; %bb.18:
	global_load_b64 v[4:5], v0, s[4:5] offset:6144 scale_offset
	s_wait_loadcnt 0x0
	v_mov_b16_e32 v1.l, v4.l
	v_mov_b16_e32 v6.l, v5.l
	v_and_b32_e32 v3, 0xffff0000, v4
	v_and_b32_e32 v5, 0xffff0000, v5
	s_delay_alu instid0(VALU_DEP_3)
	v_dual_lshlrev_b32 v2, 16, v1 :: v_dual_lshlrev_b32 v4, 16, v6
.LBB0_19:
	v_dual_mov_b32 v6, 0 :: v_dual_mov_b32 v7, 0
	v_dual_mov_b32 v8, 0 :: v_dual_mov_b32 v9, 0
	s_and_b32 vcc_lo, exec_lo, s0
	global_store_b128 v[14:15], v[2:5], off offset:12288
	s_cbranch_vccnz .LBB0_21
; %bb.20:
	global_load_b64 v[0:1], v0, s[4:5] offset:8192 scale_offset
	s_wait_loadcnt 0x0
	v_mov_b16_e32 v2.l, v0.l
	v_mov_b16_e32 v3.l, v1.l
	v_and_b32_e32 v7, 0xffff0000, v0
	v_and_b32_e32 v9, 0xffff0000, v1
	s_delay_alu instid0(VALU_DEP_3)
	v_dual_lshlrev_b32 v6, 16, v2 :: v_dual_lshlrev_b32 v8, 16, v3
.LBB0_21:
	global_store_b128 v[14:15], v[6:9], off offset:16384
	s_endpgm
.Lfunc_end0:
	.size	k_dsv41_embed, .Lfunc_end0-k_dsv41_embed
	.section	.rodata,"a",@progbits
	.p2align	6, 0x0
	.amdhsa_kernel k_dsv41_embed
		.amdhsa_group_segment_fixed_size 0
		.amdhsa_private_segment_fixed_size 0
		.amdhsa_kernarg_size 32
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
		.amdhsa_inst_pref_size ((instprefsize(.Lfunc_end0-k_dsv41_embed)<<4)&4080)>>4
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
	.set .Lk_dsv41_embed.num_vgpr, 16
	.set .Lk_dsv41_embed.num_agpr, 0
	.set .Lk_dsv41_embed.numbered_sgpr, 66
	.set .Lk_dsv41_embed.num_named_barrier, 0
	.set .Lk_dsv41_embed.private_seg_size, 0
	.set .Lk_dsv41_embed.uses_vcc, 1
	.set .Lk_dsv41_embed.uses_flat_scratch, 0
	.set .Lk_dsv41_embed.has_dyn_sized_stack, 0
	.set .Lk_dsv41_embed.has_recursion, 0
	.set .Lk_dsv41_embed.has_indirect_call, 0
	.section	.AMDGPU.csdata,"",@progbits
; Kernel info:
; codeLenInByte = 924
; TotalNumSgprs: 68
; NumVgprs: 16
; ScratchSize: 0
; MemoryBound: 0
; FloatMode: 240
; IeeeMode: 1
; LDSByteSize: 0 bytes/workgroup (compile time only)
; SGPRBlocks: 0
; VGPRBlocks: 0
; NumSGPRsForWavesPerEU: 68
; NumVGPRsForWavesPerEU: 16
; NamedBarCnt: 0
; Occupancy: 16
; WaveLimiterHint : 0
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
        .size:           32
        .value_kind:     by_value
    .gfx1250_revision: B0
    .group_segment_fixed_size: 0
    .kernarg_segment_align: 8
    .kernarg_segment_size: 32
    .max_flat_workgroup_size: 256
    .name:           k_dsv41_embed
    .private_segment_fixed_size: 0
    .sgpr_count:     68
    .sgpr_spill_count: 0
    .symbol:         k_dsv41_embed.kd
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
