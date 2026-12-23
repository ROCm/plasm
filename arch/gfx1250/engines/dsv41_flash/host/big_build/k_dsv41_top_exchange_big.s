	.amdgcn_target "amdgcn-amd-amdhsa--gfx1250"
	.amdhsa_code_object_version 6
	.text
	.protected	k_dsv41_top_exchange    ; -- Begin function k_dsv41_top_exchange
	.globl	k_dsv41_top_exchange
	.p2align	8
	.type	k_dsv41_top_exchange,@function
k_dsv41_top_exchange:                   ; @k_dsv41_top_exchange
; %bb.0:
	s_mov_b64 s[64:65], 0
	v_nop
	global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
	s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1 ;  msbs: dst=0 src0=0 src1=0 src2=0
	s_load_b128 s[12:15], s[0:1], 0x38 nv
	s_bfe_u32 s2, ttmp6, 0x4000c
	s_and_b32 s3, ttmp6, 15
	s_add_co_i32 s2, s2, 1
	s_getreg_b32 s4, hwreg(HW_REG_IB_STS2, 6, 4)
	s_mul_i32 s2, ttmp9, s2
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
	s_add_co_i32 s3, s3, s2
	s_cmp_eq_u32 s4, 0
	s_cselect_b32 s2, ttmp9, s3
	s_cmp_lg_u32 s2, 0
	s_cselect_b32 s2, -1, 0
	s_wait_kmcnt 0x0
	s_add_co_i32 s3, s12, 0xfffffbff
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
	s_cmp_lt_u32 s3, 0xfffffc00
	s_cselect_b32 s3, -1, 0
	s_or_b32 s2, s2, s3
	s_cmp_gt_u32 s13, 3
	s_cselect_b32 s3, -1, 0
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
	s_or_b32 s2, s2, s3
	s_cmp_gt_u32 s14, 1
	s_cselect_b32 s3, -1, 0
	s_or_b32 s2, s2, s3
	s_cmp_gt_u32 s15, 5
	s_cselect_b32 s3, -1, 0
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
	s_or_b32 s2, s2, s3
	s_and_b32 vcc_lo, exec_lo, s2
	s_cbranch_vccnz .LBB0_20
; %bb.1:
	s_cmp_lg_u32 s15, 0
	s_cselect_b32 s2, -1, 0
	s_cmp_gt_u32 s12, 0xc0
	s_cselect_b32 s3, -1, 0
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
	s_and_b32 s2, s2, s3
	s_and_b32 vcc_lo, exec_lo, s2
	s_cbranch_vccnz .LBB0_20
; %bb.2:
	v_mov_b32_e32 v1, s12
	s_mov_b32 s3, exec_lo
	v_cmpx_gt_u32_e64 s12, v0
	s_cbranch_execz .LBB0_8
; %bb.3:
	s_clause 0x1
	s_load_b256 s[4:11], s[0:1], 0x0 nv
	s_load_b64 s[16:17], s[0:1], 0x20 nv
	s_mul_i32 s2, s15, 0x600
	v_mov_b32_e32 v1, v0
	s_addk_co_i32 s2, 0x1d00
	s_cmp_eq_u32 s15, 0
	s_movk_i32 s15, 0x400
	s_cselect_b32 s2, 0x300, s2
	s_cselect_b32 s15, s15, 0xc0
	s_lshl2_add_u32 s14, s14, s13
	s_delay_alu instid0(SALU_CYCLE_1)
	s_mul_i32 s15, s15, s14
	s_mov_b32 s14, 0
	s_add_co_i32 s15, s2, s15
	s_branch .LBB0_5
.LBB0_4:                                ;   in Loop: Header=BB0_5 Depth=1
	s_or_b32 exec_lo, exec_lo, s2
	v_add_nc_u32_e32 v4, s15, v1
	v_add_nc_u32_e32 v1, 0x100, v1
	global_store_b64 v4, v[2:3], s[6:7] scale_offset scope:SCOPE_SYS
	s_wait_xcnt 0x0
	global_store_b64 v4, v[2:3], s[8:9] scale_offset scope:SCOPE_SYS
	v_cmp_le_u32_e32 vcc_lo, s12, v1
	s_wait_xcnt 0x0
	global_store_b64 v4, v[2:3], s[10:11] scale_offset scope:SCOPE_SYS
	s_wait_xcnt 0x0
	global_store_b64 v4, v[2:3], s[16:17] scale_offset scope:SCOPE_SYS
	s_or_b32 s14, vcc_lo, s14
	s_wait_xcnt 0x0
	s_and_not1_b32 exec_lo, exec_lo, s14
	s_cbranch_execz .LBB0_7
.LBB0_5:                                ; =>This Inner Loop Header: Depth=1
	s_wait_kmcnt 0x0
	global_load_b64 v[4:5], v1, s[4:5] scale_offset
	s_wait_loadcnt 0x0
	v_add_nc_u32_e32 v2, 0xff800000, v5
	v_cmp_lt_u32_e32 vcc_lo, 0xfffe06ff, v4
	s_delay_alu instid0(VALU_DEP_2)
	v_cmp_gt_u32_e64 s2, 0xff000000, v2
	v_mov_b64_e32 v[2:3], 1
	s_and_b32 s18, vcc_lo, s2
	s_wait_xcnt 0x0
	s_and_saveexec_b32 s2, s18
	s_cbranch_execz .LBB0_4
; %bb.6:                                ;   in Loop: Header=BB0_5 Depth=1
	v_not_b32_e32 v2, v4
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_lshrrev_b32_e32 v2, 6, v2
	v_mul_hi_u32 v2, 0x20718d7, v2
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_lshrrev_b32_e32 v2, 2, v2
	v_cmp_eq_u32_e32 vcc_lo, s13, v2
	v_dual_cndmask_b32 v3, 0, v5 :: v_dual_cndmask_b32 v2, 1, v4
	s_branch .LBB0_4
.LBB0_7:
	s_or_b32 exec_lo, exec_lo, s14
	s_load_b32 s2, s[0:1], 0x38 nv
	s_wait_kmcnt 0x0
	v_mov_b32_e32 v1, s2
.LBB0_8:
	s_or_b32 exec_lo, exec_lo, s3
	s_wait_storecnt 0x0
	global_wb scope:SCOPE_SYS
	s_wait_storecnt 0x0
	s_barrier_signal -1
	s_mov_b32 s11, exec_lo
	s_barrier_wait -1
	v_cmpx_lt_u32_e64 v0, v1
	s_cbranch_execz .LBB0_19
; %bb.9:
	s_clause 0x2
	s_load_b96 s[8:10], s[0:1], 0x3c nv
	s_load_b128 s[4:7], s[0:1], 0x28 nv
	s_load_b64 s[2:3], s[0:1], 0x0 nv
	v_mov_b64_e32 v[4:5], 0
	v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v12, 1
	s_wait_kmcnt 0x0
	s_load_b64 s[12:13], s[0:1], s8 offset:0x8 scale_offset nv
	s_wait_xcnt 0x0
	s_mul_i32 s0, s10, 0x600
	s_mov_b32 s8, 0
	s_addk_co_i32 s0, 0x1d00
	s_cmp_eq_u32 s10, 0
	s_cselect_b32 vcc_lo, -1, 0
	s_delay_alu instid0(SALU_CYCLE_1)
	s_and_b32 s1, vcc_lo, exec_lo
	s_movk_i32 s1, 0x400
	s_cselect_b32 s14, 0x300, s0
	s_cselect_b32 s15, s1, 0xc0
	s_lshl_b32 s9, s9, 2
	s_branch .LBB0_11
.LBB0_10:                               ;   in Loop: Header=BB0_11 Depth=1
	s_or_b32 exec_lo, exec_lo, s0
	v_mad_u32 v2, v0, 6, s10
	v_not_b32_e32 v6, v6
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
	v_cndmask_b32_e64 v6, v6, 0, s16
	v_cndmask_b32_e32 v2, v2, v0, vcc_lo
	v_add_nc_u32_e32 v0, 0x100, v0
	global_store_b32 v2, v6, s[4:5] scale_offset
	v_cmp_ge_u32_e64 s0, v0, v1
	s_or_b32 s8, s0, s8
	s_wait_xcnt 0x0
	s_and_not1_b32 exec_lo, exec_lo, s8
	s_cbranch_execz .LBB0_19
.LBB0_11:                               ; =>This Loop Header: Depth=1
                                        ;     Child Loop BB0_13 Depth 2
                                        ;       Child Loop BB0_14 Depth 3
	v_mov_b64_e32 v[6:7], 0
	v_add_nc_u32_e32 v13, s14, v0
	s_mov_b32 s16, 0
	s_mov_b32 s17, 0
	global_store_b64 v0, v[4:5], s[2:3] scale_offset
	s_branch .LBB0_13
.LBB0_12:                               ;   in Loop: Header=BB0_13 Depth=2
	s_or_b32 exec_lo, exec_lo, s1
	v_max_u64 v[6:7], v[8:9], v[6:7]
	v_cndmask_b32_e64 v8, 0, 1, s16
	s_add_co_i32 s17, s17, 1
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	s_cmp_eq_u32 s17, 4
	v_or_b32_e32 v2, v2, v8
	s_delay_alu instid0(VALU_DEP_1)
	v_cmp_ne_u32_e64 s16, 0, v2
	s_cbranch_scc1 .LBB0_17
.LBB0_13:                               ;   Parent Loop BB0_11 Depth=1
                                        ; =>  This Loop Header: Depth=2
                                        ;       Child Loop BB0_14 Depth 3
	s_add_co_i32 s0, s9, s17
	s_mov_b32 s1, 0
	v_mad_u32 v2, s15, s0, v13
	s_wait_kmcnt 0x0
	s_delay_alu instid0(VALU_DEP_1)
	v_lshl_add_u64 v[10:11], v[2:3], 3, s[12:13]
	v_mov_b32_e32 v2, 0xfffff
.LBB0_14:                               ;   Parent Loop BB0_11 Depth=1
                                        ;     Parent Loop BB0_13 Depth=2
                                        ; =>    This Inner Loop Header: Depth=3
	global_load_b64 v[8:9], v[10:11], off scope:SCOPE_SYS
	v_sub_co_u32 v2, s18, v2, 1
	s_wait_loadcnt 0x0
	v_cmp_ne_u64_e64 s0, 0, v[8:9]
	s_or_b32 s0, s0, s18
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
	s_and_b32 s0, exec_lo, s0
	s_or_b32 s1, s0, s1
	s_wait_xcnt 0x0
	s_and_not1_b32 exec_lo, exec_lo, s1
	s_cbranch_execnz .LBB0_14
; %bb.15:                               ;   in Loop: Header=BB0_13 Depth=2
	s_or_b32 exec_lo, exec_lo, s1
	v_add_nc_u32_e32 v2, 0xff800000, v9
	v_cmp_lt_u32_e64 s0, 0xfffe06ff, v8
	global_store_b64 v[10:11], v[4:5], off scope:SCOPE_SYS
	v_cmp_gt_u32_e64 s1, 0xff000000, v2
	v_mov_b32_e32 v2, 1
	s_and_b32 s0, s0, s1
	s_wait_xcnt 0x0
	s_and_saveexec_b32 s1, s0
	s_cbranch_execz .LBB0_12
; %bb.16:                               ;   in Loop: Header=BB0_13 Depth=2
	v_not_b32_e32 v2, v8
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_lshrrev_b32_e32 v2, 6, v2
	v_mul_hi_u32 v2, 0x20718d7, v2
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_lshrrev_b32_e32 v2, 2, v2
	v_cmp_ne_u32_e64 s0, s17, v2
	s_delay_alu instid0(VALU_DEP_1)
	v_cndmask_b32_e64 v2, 0, 1, s0
	s_branch .LBB0_12
.LBB0_17:                               ;   in Loop: Header=BB0_11 Depth=1
	s_and_saveexec_b32 s0, s16
	s_cbranch_execz .LBB0_10
; %bb.18:                               ;   in Loop: Header=BB0_11 Depth=1
	global_store_b32 v3, v12, s[6:7] scope:SCOPE_SYS
	s_branch .LBB0_10
.LBB0_19:
	s_or_b32 exec_lo, exec_lo, s11
	s_wait_storecnt 0x0
	global_wb scope:SCOPE_SYS
	s_wait_storecnt 0x0
.LBB0_20:
	s_endpgm
.Lfunc_end0:
	.size	k_dsv41_top_exchange, .Lfunc_end0-k_dsv41_top_exchange
	.section	.rodata,"a",@progbits
	.p2align	6, 0x0
	.amdhsa_kernel k_dsv41_top_exchange
		.amdhsa_group_segment_fixed_size 0
		.amdhsa_private_segment_fixed_size 0
		.amdhsa_kernarg_size 72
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
		.amdhsa_next_free_vgpr 14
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
		.amdhsa_inst_pref_size ((instprefsize(.Lfunc_end0-k_dsv41_top_exchange)<<4)&4080)>>4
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
	.set .Lk_dsv41_top_exchange.num_vgpr, 14
	.set .Lk_dsv41_top_exchange.num_agpr, 0
	.set .Lk_dsv41_top_exchange.numbered_sgpr, 66
	.set .Lk_dsv41_top_exchange.num_named_barrier, 0
	.set .Lk_dsv41_top_exchange.private_seg_size, 0
	.set .Lk_dsv41_top_exchange.uses_vcc, 1
	.set .Lk_dsv41_top_exchange.uses_flat_scratch, 0
	.set .Lk_dsv41_top_exchange.has_dyn_sized_stack, 0
	.set .Lk_dsv41_top_exchange.has_recursion, 0
	.set .Lk_dsv41_top_exchange.has_indirect_call, 0
	.section	.AMDGPU.csdata,"",@progbits
; Kernel info:
; codeLenInByte = 1144
; TotalNumSgprs: 68
; NumVgprs: 14
; ScratchSize: 0
; MemoryBound: 0
; FloatMode: 240
; IeeeMode: 1
; LDSByteSize: 0 bytes/workgroup (compile time only)
; SGPRBlocks: 0
; VGPRBlocks: 0
; NumSGPRsForWavesPerEU: 68
; NumVGPRsForWavesPerEU: 14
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
        .size:           72
        .value_kind:     by_value
    .gfx1250_revision: B0
    .group_segment_fixed_size: 0
    .kernarg_segment_align: 8
    .kernarg_segment_size: 72
    .max_flat_workgroup_size: 256
    .name:           k_dsv41_top_exchange
    .private_segment_fixed_size: 0
    .sgpr_count:     68
    .sgpr_spill_count: 0
    .symbol:         k_dsv41_top_exchange.kd
    .uses_dynamic_stack: false
    .vgpr_count:     14
    .vgpr_spill_count: 0
    .wavefront_size: 32
amdhsa.target:   amdgcn-amd-amdhsa--gfx1250
amdhsa.version:
  - 1
  - 2
...

	.end_amdgpu_metadata
