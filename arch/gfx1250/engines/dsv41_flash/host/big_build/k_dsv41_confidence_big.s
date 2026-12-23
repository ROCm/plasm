	.amdgcn_target "amdgcn-amd-amdhsa--gfx1250"
	.amdhsa_code_object_version 6
	.text
	.protected	k_dsv41_confidence      ; -- Begin function k_dsv41_confidence
	.globl	k_dsv41_confidence
	.p2align	8
	.type	k_dsv41_confidence,@function
k_dsv41_confidence:                     ; @k_dsv41_confidence
; %bb.0:
	s_mov_b64 s[64:65], 0
	v_nop
	global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
	s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1 ;  msbs: dst=0 src0=0 src1=0 src2=0
	s_load_b32 s2, s[0:1], 0x28 nv
	s_bfe_u32 s3, ttmp6, 0x4000c
	s_and_b32 s4, ttmp6, 15
	s_add_co_i32 s3, s3, 1
	s_getreg_b32 s5, hwreg(HW_REG_IB_STS2, 6, 4)
	s_mul_i32 s3, ttmp9, s3
	s_delay_alu instid0(SALU_CYCLE_1)
	s_add_co_i32 s4, s4, s3
	s_cmp_eq_u32 s5, 0
	s_cselect_b32 s8, ttmp9, s4
	s_wait_kmcnt 0x0
	s_cmp_lt_u32 s2, 0xc1
	s_mul_i32 s2, s2, 5
	s_cselect_b32 s3, -1, 0
	s_cmp_lt_u32 s8, s2
	s_cselect_b32 s2, -1, 0
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
	s_and_b32 s2, s3, s2
	s_and_not1_b32 vcc_lo, exec_lo, s2
	s_cbranch_vccnz .LBB0_6
; %bb.1:
	s_load_b64 s[2:3], s[0:1], 0x18 nv
	s_mul_hi_u32 s4, s8, 0xcccccccd
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
	s_lshr_b32 s4, s4, 2
	s_add_co_i32 s4, s4, s8
	s_wait_kmcnt 0x0
	s_load_b32 s9, s[2:3], s4 offset:0x0 scale_offset
	s_wait_kmcnt 0x0
	s_cmp_gt_u32 s9, 0x1f8ff
	s_cbranch_scc1 .LBB0_6
; %bb.2:
	s_clause 0x1
	s_load_b128 s[4:7], s[0:1], 0x0 nv
	s_load_b64 s[2:3], s[0:1], 0x10 nv
	v_lshlrev_b32_e32 v1, 1, v0
	s_mul_i32 s10, s8, 0x1400
	s_mov_b32 s11, 0
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	s_lshl_b64 s[10:11], s[10:11], 1
	v_lshl_or_b32 v1, s9, 9, v1
	s_wait_kmcnt 0x0
	s_add_nc_u64 s[4:5], s[4:5], s[10:11]
	global_load_u16 v2, v1, s[6:7]
	s_clause 0x28
	global_load_u16 v3, v0, s[2:3] offset:10240 scale_offset
	global_load_u16 v4, v0, s[4:5] scale_offset
	global_load_u16 v5, v0, s[2:3] scale_offset
	global_load_u16 v6, v0, s[2:3] offset:512 scale_offset
	global_load_u16 v7, v0, s[4:5] offset:512 scale_offset
	global_load_u16 v8, v0, s[4:5] offset:1024 scale_offset
	global_load_u16 v9, v0, s[2:3] offset:1024 scale_offset
	global_load_u16 v10, v0, s[2:3] offset:1536 scale_offset
	global_load_u16 v11, v0, s[4:5] offset:1536 scale_offset
	global_load_u16 v12, v0, s[4:5] offset:2048 scale_offset
	global_load_u16 v13, v0, s[2:3] offset:2048 scale_offset
	global_load_u16 v14, v0, s[2:3] offset:2560 scale_offset
	global_load_u16 v15, v0, s[4:5] offset:2560 scale_offset
	global_load_u16 v16, v0, s[4:5] offset:3072 scale_offset
	; meta instruction
	; meta instruction
	global_load_u16 v1, v0, s[2:3] offset:3072 scale_offset
	global_load_u16 v17, v0, s[2:3] offset:3584 scale_offset
	global_load_u16 v18, v0, s[4:5] offset:3584 scale_offset
	global_load_u16 v19, v0, s[4:5] offset:4096 scale_offset
	global_load_u16 v20, v0, s[2:3] offset:4096 scale_offset
	global_load_u16 v21, v0, s[2:3] offset:4608 scale_offset
	global_load_u16 v22, v0, s[2:3] offset:5120 scale_offset
	global_load_u16 v23, v0, s[2:3] offset:7168 scale_offset
	global_load_u16 v24, v0, s[2:3] offset:5632 scale_offset
	global_load_u16 v25, v0, s[2:3] offset:6144 scale_offset
	global_load_u16 v26, v0, s[4:5] offset:4608 scale_offset
	global_load_u16 v27, v0, s[4:5] offset:5120 scale_offset
	global_load_u16 v28, v0, s[4:5] offset:9216 scale_offset
	global_load_u16 v29, v0, s[4:5] offset:8192 scale_offset
	global_load_u16 v30, v0, s[4:5] offset:7168 scale_offset
	global_load_u16 v31, v0, s[4:5] offset:6144 scale_offset
	global_load_u16 v32, v0, s[4:5] offset:5632 scale_offset
	global_load_u16 v33, v0, s[2:3] offset:6656 scale_offset
	global_load_u16 v34, v0, s[4:5] offset:6656 scale_offset
	global_load_u16 v35, v0, s[4:5] offset:7680 scale_offset
	global_load_u16 v36, v0, s[2:3] offset:7680 scale_offset
	global_load_u16 v37, v0, s[2:3] offset:9216 scale_offset
	global_load_u16 v38, v0, s[2:3] offset:9728 scale_offset
	global_load_u16 v39, v0, s[2:3] offset:8192 scale_offset
	global_load_u16 v40, v0, s[2:3] offset:8704 scale_offset
	global_load_u16 v41, v0, s[4:5] offset:8704 scale_offset
	global_load_u16 v42, v0, s[4:5] offset:9728 scale_offset
	s_wait_xcnt 0x2
	s_mov_b32 s2, exec_lo
	s_wait_loadcnt 0x28
	v_fma_mix_f32_bf16 v2, v2, v3, neg(0) op_sel_hi:[1,1,0]
	s_wait_loadcnt 0x26
	v_fma_mix_f32_bf16 v3, v4, v5, neg(0) op_sel_hi:[1,1,0]
	s_wait_loadcnt 0x24
	v_fma_mix_f32_bf16 v4, v7, v6, neg(0) op_sel_hi:[1,1,0]
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
	v_add_f32_e32 v2, v2, v3
	s_wait_loadcnt 0x22
	v_fma_mix_f32_bf16 v3, v8, v9, neg(0) op_sel_hi:[1,1,0]
	v_add_f32_e32 v2, v2, v4
	s_wait_loadcnt 0x20
	v_fma_mix_f32_bf16 v4, v11, v10, neg(0) op_sel_hi:[1,1,0]
	s_wait_loadcnt 0x1a
	v_fma_mix_f32_bf16 v1, v16, v1, neg(0) op_sel_hi:[1,1,0]
	v_add_f32_e32 v2, v2, v3
	v_fma_mix_f32_bf16 v3, v12, v13, neg(0) op_sel_hi:[1,1,0]
	s_delay_alu instid0(VALU_DEP_2)
	v_add_f32_e32 v2, v2, v4
	v_fma_mix_f32_bf16 v4, v15, v14, neg(0) op_sel_hi:[1,1,0]
	s_wait_loadcnt 0x10
	v_fma_mix_f32_bf16 v6, v26, v21, neg(0) op_sel_hi:[1,1,0]
	s_wait_loadcnt 0xf
	v_fma_mix_f32_bf16 v7, v27, v22, neg(0) op_sel_hi:[1,1,0]
	s_wait_loadcnt 0xb
	v_lshlrev_b32_e32 v5, 16, v31
	v_add_f32_e32 v2, v2, v3
	v_fma_mix_f32_bf16 v3, v18, v17, neg(0) op_sel_hi:[1,1,0]
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
	v_add_f32_e32 v2, v2, v4
	s_wait_loadcnt 0xa
	v_dual_add_f32 v1, v2, v1 :: v_dual_lshlrev_b32 v4, 16, v32
	v_fma_mix_f32_bf16 v2, v19, v20, neg(0) op_sel_hi:[1,1,0]
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_dual_add_f32 v1, v1, v3 :: v_dual_lshlrev_b32 v3, 16, v25
	v_dual_add_f32 v1, v1, v2 :: v_dual_lshlrev_b32 v2, 16, v24
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_pk_mul_f32 v[2:3], v[4:5], v[2:3]
	v_dual_lshlrev_b32 v5, 16, v23 :: v_dual_add_f32 v1, v1, v6
	s_wait_loadcnt 0x8
	v_dual_lshlrev_b32 v4, 16, v33 :: v_dual_lshlrev_b32 v6, 16, v34
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_add_f32_e32 v1, v1, v7
	v_add_f32_e32 v1, v1, v2
	s_wait_loadcnt 0x6
	v_dual_lshlrev_b32 v7, 16, v30 :: v_dual_lshlrev_b32 v2, 16, v36
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_add_f32_e32 v1, v1, v3
	v_pk_mul_f32 v[4:5], v[6:7], v[4:5]
	v_dual_lshlrev_b32 v7, 16, v29 :: v_dual_lshlrev_b32 v6, 16, v35
	s_wait_loadcnt 0x3
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
	v_dual_add_f32 v1, v1, v4 :: v_dual_lshlrev_b32 v3, 16, v39
	s_wait_loadcnt 0x2
	v_dual_add_f32 v1, v1, v5 :: v_dual_lshlrev_b32 v4, 16, v40
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
	v_pk_mul_f32 v[2:3], v[6:7], v[2:3]
	v_dual_lshlrev_b32 v5, 16, v37 :: v_dual_lshlrev_b32 v7, 16, v28
	s_wait_loadcnt 0x1
	v_dual_add_f32 v1, v1, v2 :: v_dual_lshlrev_b32 v6, 16, v41
	s_wait_loadcnt 0x0
	v_fma_mix_f32_bf16 v2, v42, v38, neg(0) op_sel_hi:[1,1,0]
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
	v_pk_mul_f32 v[4:5], v[6:7], v[4:5]
	v_dual_add_f32 v1, v1, v3 :: v_dual_bitop2_b32 v3, 31, v0 bitop3:0x40
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_dual_add_f32 v1, v1, v4 :: v_dual_lshlrev_b32 v4, 2, v3
	v_add_f32_e32 v1, v1, v5
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_add_f32_e32 v1, v1, v2
	v_mov_b32_dpp v2, v1 row_xmask:1 row_mask:0xf bank_mask:0xf
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_add_f32_e32 v1, v1, v2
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
	s_cbranch_execz .LBB0_4
; %bb.3:
	s_wait_dscnt 0x0
	v_dual_add_f32 v1, v1, v2 :: v_dual_lshrrev_b32 v2, 3, v0
	ds_store_b32 v2, v1
.LBB0_4:
	s_or_b32 exec_lo, exec_lo, s2
	s_wait_dscnt 0x0
	s_barrier_signal -1
	s_mov_b32 s2, exec_lo
	s_barrier_wait -1
	v_cmpx_eq_u32_e32 0, v0
	s_cbranch_execz .LBB0_6
; %bb.5:
	v_mov_b32_e32 v4, 0
	s_load_b64 s[0:1], s[0:1], 0x20 nv
	ds_load_b128 v[0:3], v4
	ds_load_b128 v[4:7], v4 offset:16
	s_wait_dscnt 0x0
	v_dual_mov_b32 v9, v2 :: v_dual_mov_b32 v10, v5
	v_dual_mov_b32 v11, v6 :: v_dual_mov_b32 v5, v7
	v_dual_mov_b32 v8, v1 :: v_dual_mov_b32 v1, v3
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_pk_add_f32 v[2:3], v[10:11], v[4:5]
	v_add_f32_e32 v2, v2, v3
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_pk_add_f32 v[0:1], v[8:9], v[0:1]
	v_dual_add_f32 v0, v0, v1 :: v_dual_mov_b32 v1, s8
	s_delay_alu instid0(VALU_DEP_1)
	v_add_f32_e32 v0, v0, v2
	s_wait_kmcnt 0x0
	global_store_b32 v1, v0, s[0:1] scale_offset
.LBB0_6:
	s_endpgm
.Lfunc_end0:
	.size	k_dsv41_confidence, .Lfunc_end0-k_dsv41_confidence
	.section	.rodata,"a",@progbits
	.p2align	6, 0x0
	.amdhsa_kernel k_dsv41_confidence
		.amdhsa_group_segment_fixed_size 32
		.amdhsa_private_segment_fixed_size 0
		.amdhsa_kernarg_size 48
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
		.amdhsa_next_free_vgpr 43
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
		.amdhsa_inst_pref_size ((instprefsize(.Lfunc_end0-k_dsv41_confidence)<<4)&4080)>>4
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
	.set .Lk_dsv41_confidence.num_vgpr, 43
	.set .Lk_dsv41_confidence.num_agpr, 0
	.set .Lk_dsv41_confidence.numbered_sgpr, 66
	.set .Lk_dsv41_confidence.num_named_barrier, 0
	.set .Lk_dsv41_confidence.private_seg_size, 0
	.set .Lk_dsv41_confidence.uses_vcc, 1
	.set .Lk_dsv41_confidence.uses_flat_scratch, 0
	.set .Lk_dsv41_confidence.has_dyn_sized_stack, 0
	.set .Lk_dsv41_confidence.has_recursion, 0
	.set .Lk_dsv41_confidence.has_indirect_call, 0
	.section	.AMDGPU.csdata,"",@progbits
; Kernel info:
; codeLenInByte = 1444
; TotalNumSgprs: 68
; NumVgprs: 43
; ScratchSize: 0
; MemoryBound: 0
; FloatMode: 240
; IeeeMode: 1
; LDSByteSize: 32 bytes/workgroup (compile time only)
; SGPRBlocks: 0
; VGPRBlocks: 2
; NumSGPRsForWavesPerEU: 68
; NumVGPRsForWavesPerEU: 43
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
        .size:           48
        .value_kind:     by_value
    .gfx1250_revision: B0
    .group_segment_fixed_size: 32
    .kernarg_segment_align: 8
    .kernarg_segment_size: 48
    .max_flat_workgroup_size: 256
    .name:           k_dsv41_confidence
    .private_segment_fixed_size: 0
    .sgpr_count:     68
    .sgpr_spill_count: 0
    .symbol:         k_dsv41_confidence.kd
    .uses_dynamic_stack: false
    .vgpr_count:     43
    .vgpr_spill_count: 0
    .wavefront_size: 32
amdhsa.target:   amdgcn-amd-amdhsa--gfx1250
amdhsa.version:
  - 1
  - 2
...

	.end_amdgpu_metadata
