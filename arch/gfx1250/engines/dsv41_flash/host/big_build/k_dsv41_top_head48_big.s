	.amdgcn_target "amdgcn-amd-amdhsa--gfx1250"
	.amdhsa_code_object_version 6
	.text
	.protected	k_dsv41_top_head48      ; -- Begin function k_dsv41_top_head48
	.globl	k_dsv41_top_head48
	.p2align	8
	.type	k_dsv41_top_head48,@function
k_dsv41_top_head48:                     ; @k_dsv41_top_head48
; %bb.0:
	s_mov_b64 s[64:65], 0
	v_nop
	global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
	s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1 ;  msbs: dst=0 src0=0 src1=0 src2=0
	s_load_b64 s[8:9], s[0:1], 0x18 nv
	s_wait_kmcnt 0x0
	s_cmp_gt_u32 s9, 3
	s_cbranch_scc1 .LBB0_13
; %bb.1:
	s_bfe_u32 s2, ttmp6, 0x4000c
	s_and_b32 s3, ttmp6, 15
	s_add_co_i32 s2, s2, 1
	s_getreg_b32 s4, hwreg(HW_REG_IB_STS2, 6, 4)
	s_mul_i32 s2, ttmp9, s2
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
	s_add_co_i32 s3, s3, s2
	s_cmp_eq_u32 s4, 0
	s_cselect_b32 s11, ttmp9, s3
	s_add_co_i32 s13, s8, -1
	s_lshr_b32 s2, s11, 2
	s_mul_hi_u32 s2, s2, 0x40e31adf
	s_delay_alu instid0(SALU_CYCLE_1)
	s_lshr_b32 s12, s2, 7
	s_cmp_lt_u32 s13, 0x1000
	s_mul_i32 s10, s12, 48
	s_cselect_b32 s2, -1, 0
	s_cmp_lt_u32 s10, s8
	s_cselect_b32 s3, -1, 0
	s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
	s_and_b32 s2, s2, s3
	s_and_not1_b32 vcc_lo, exec_lo, s2
	s_cbranch_vccnz .LBB0_13
; %bb.2:
	v_dual_lshlrev_b32 v19, 1, v0 :: v_dual_bitop2_b32 v34, 15, v0 bitop3:0x40
	s_clause 0x1
	s_load_b128 s[4:7], s[0:1], 0x0 nv
	s_load_b64 s[2:3], s[0:1], 0x10 nv
	s_wait_xcnt 0x0
	s_mul_i32 s0, s12, 0x7e40
	v_dual_mov_b32 v3, 0 :: v_dual_bitop2_b32 v1, s10, v34 bitop3:0x54
	v_and_b32_e32 v35, 16, v0
	v_lshl_or_b32 v2, s11, 4, v34
	v_and_b32_e32 v26, 0x1c0, v19
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
	v_dual_mov_b32 v5, v3 :: v_dual_mov_b32 v6, v3
	v_add_nc_u32_e32 v4, 32, v1
	v_subrev_nc_u32_e32 v2, s0, v2
	v_dual_mov_b32 v12, v3 :: v_dual_mov_b32 v13, v3
	v_dual_mov_b32 v15, v3 :: v_dual_mov_b32 v16, v3
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
	v_cmp_gt_u32_e32 vcc_lo, s8, v4
	v_mul_lo_u32 v2, 0x1400, v2
	v_dual_mov_b32 v17, v3 :: v_dual_mov_b32 v18, v3
	s_mov_b64 s[0:1], 0
	v_cndmask_b32_e32 v4, s13, v4, vcc_lo
	v_cmp_gt_u32_e32 vcc_lo, s8, v1
	v_dual_mov_b32 v11, v3 :: v_dual_mov_b32 v14, v3
	v_lshlrev_b64_e32 v[20:21], 1, v[2:3]
	v_dual_cndmask_b32 v7, s13, v1, vcc_lo :: v_dual_add_nc_u32 v1, 16, v1
	v_mul_lo_u32 v8, 0x1400, v4
	v_mov_b32_e32 v4, v3
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
	v_and_or_b32 v20, 0x1e0, v19, v20
	v_mul_lo_u32 v10, 0x1400, v7
	v_cmp_gt_u32_e32 vcc_lo, s8, v1
	v_dual_mov_b32 v9, v3 :: v_dual_mov_b32 v7, v3
	v_dual_cndmask_b32 v1, s13, v1, vcc_lo :: v_dual_bitop2_b32 v2, v8, v35 bitop3:0x54
	v_mov_b32_e32 v8, v3
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
	v_lshlrev_b64_e32 v[22:23], 1, v[2:3]
	v_mul_lo_u32 v1, 0x1400, v1
	v_dual_mov_b32 v19, v3 :: v_dual_bitop2_b32 v2, v10, v35 bitop3:0x54
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_dual_mov_b32 v10, v3 :: v_dual_bitop2_b32 v22, v22, v26 bitop3:0x54
	v_lshlrev_b64_e32 v[24:25], 1, v[2:3]
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
	v_or_b32_e32 v2, v1, v35
	s_wait_kmcnt 0x0
	v_add_nc_u64_e32 v[28:29], s[4:5], v[22:23]
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
	v_dual_mov_b32 v23, v3 :: v_dual_bitop2_b32 v24, v24, v26 bitop3:0x54
	v_lshlrev_b64_e32 v[32:33], 1, v[2:3]
	v_dual_mov_b32 v2, v3 :: v_dual_mov_b32 v22, v3
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
	v_add_nc_u64_e32 v[30:31], s[4:5], v[24:25]
	v_dual_mov_b32 v24, v3 :: v_dual_bitop2_b32 v32, v32, v26 bitop3:0x54
	v_add_nc_u64_e32 v[26:27], s[6:7], v[20:21]
	v_dual_mov_b32 v20, v3 :: v_dual_mov_b32 v21, v3
	v_mov_b32_e32 v25, v3
	s_delay_alu instid0(VALU_DEP_4)
	v_add_nc_u64_e32 v[32:33], s[4:5], v[32:33]
.LBB0_3:                                ; =>This Inner Loop Header: Depth=1
	v_nop
	v_nop
	v_nop
	v_nop
	v_add_nc_u64_e32 v[56:57], s[0:1], v[26:27]
	v_add_nc_u64_e32 v[58:59], s[0:1], v[30:31]
	v_add_nc_u64_e32 v[60:61], s[0:1], v[32:33]
	v_add_nc_u64_e32 v[62:63], s[0:1], v[28:29]
	s_add_nc_u64 s[0:1], s[0:1], 0x800
	s_clause 0x1
	global_load_b128 v[40:43], v[56:57], off offset:16 th:TH_LOAD_NT
	global_load_b128 v[36:39], v[56:57], off th:TH_LOAD_NT
	s_clause 0x1
	global_load_b128 v[48:51], v[58:59], off offset:16
	global_load_b128 v[44:47], v[58:59], off
	s_cmp_eq_u32 s0, 0x2800
	s_wait_loadcnt 0x0
	v_wmma_f32_16x16x32_bf16 v[2:9], v[44:51], v[36:43], v[2:9]
	s_clause 0x1
	global_load_b128 v[48:51], v[60:61], off offset:16
	global_load_b128 v[44:47], v[60:61], off
	s_wait_loadcnt 0x0
	v_wmma_f32_16x16x32_bf16 v[10:17], v[44:51], v[36:43], v[10:17]
	s_clause 0x1
	global_load_b128 v[48:51], v[62:63], off offset:16
	global_load_b128 v[44:47], v[62:63], off
	s_wait_loadcnt 0x0
	v_wmma_f32_16x16x32_bf16 v[18:25], v[44:51], v[36:43], v[18:25]
	s_clause 0x1
	global_load_b128 v[40:43], v[56:57], off offset:528 th:TH_LOAD_NT
	global_load_b128 v[36:39], v[56:57], off offset:512 th:TH_LOAD_NT
	s_clause 0x1
	global_load_b128 v[48:51], v[58:59], off offset:528
	global_load_b128 v[44:47], v[58:59], off offset:512
	s_wait_loadcnt 0x0
	v_wmma_f32_16x16x32_bf16 v[2:9], v[44:51], v[36:43], v[2:9]
	s_clause 0x1
	global_load_b128 v[48:51], v[60:61], off offset:528
	global_load_b128 v[44:47], v[60:61], off offset:512
	s_wait_loadcnt 0x0
	v_wmma_f32_16x16x32_bf16 v[10:17], v[44:51], v[36:43], v[10:17]
	s_clause 0x1
	global_load_b128 v[48:51], v[62:63], off offset:528
	global_load_b128 v[44:47], v[62:63], off offset:512
	s_wait_loadcnt 0x0
	v_wmma_f32_16x16x32_bf16 v[18:25], v[44:51], v[36:43], v[18:25]
	s_clause 0x1
	global_load_b128 v[40:43], v[56:57], off offset:1040 th:TH_LOAD_NT
	global_load_b128 v[36:39], v[56:57], off offset:1024 th:TH_LOAD_NT
	s_clause 0x1
	global_load_b128 v[48:51], v[58:59], off offset:1040
	global_load_b128 v[44:47], v[58:59], off offset:1024
	s_wait_loadcnt 0x0
	v_wmma_f32_16x16x32_bf16 v[2:9], v[44:51], v[36:43], v[2:9]
	s_clause 0x1
	global_load_b128 v[48:51], v[60:61], off offset:1040
	global_load_b128 v[44:47], v[60:61], off offset:1024
	s_wait_loadcnt 0x0
	v_wmma_f32_16x16x32_bf16 v[10:17], v[44:51], v[36:43], v[10:17]
	s_clause 0x1
	global_load_b128 v[48:51], v[62:63], off offset:1040
	global_load_b128 v[44:47], v[62:63], off offset:1024
	s_wait_loadcnt 0x0
	v_wmma_f32_16x16x32_bf16 v[18:25], v[44:51], v[36:43], v[18:25]
	s_clause 0x1
	global_load_b128 v[40:43], v[56:57], off offset:1552 th:TH_LOAD_NT
	global_load_b128 v[36:39], v[56:57], off offset:1536 th:TH_LOAD_NT
	s_clause 0x2
	global_load_b128 v[48:51], v[58:59], off offset:1552
	global_load_b128 v[44:47], v[58:59], off offset:1536
	global_load_b128 v[52:55], v[60:61], off offset:1552
	s_wait_loadcnt 0x1
	v_wmma_f32_16x16x32_bf16 v[2:9], v[44:51], v[36:43], v[2:9]
	s_clause 0x1
	global_load_b128 v[48:51], v[60:61], off offset:1536
	global_load_b128 v[56:59], v[62:63], off offset:1552
	s_wait_loadcnt 0x1
	v_wmma_f32_16x16x32_bf16 v[10:17], v[48:55], v[36:43], v[10:17]
	global_load_b128 v[52:55], v[62:63], off offset:1536
	s_wait_loadcnt 0x0
	v_wmma_f32_16x16x32_bf16 v[18:25], v[52:59], v[36:43], v[18:25]
	s_cbranch_scc0 .LBB0_3
; %bb.4:
	v_dual_lshrrev_b32 v1, 5, v0 :: v_dual_bitop2_b32 v26, 31, v0 bitop3:0x40
	s_mulk_i32 s12, 0x7e4
	v_lshrrev_b32_e32 v0, 1, v0
	s_sub_co_i32 s0, s11, s12
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
	v_mul_u32_u24_e32 v27, 0xc00, v1
	s_mov_b32 s1, exec_lo
	v_and_b32_e32 v0, 8, v0
	s_delay_alu instid0(VALU_DEP_2)
	v_lshl_or_b32 v26, v26, 2, v27
	v_lshl_or_b32 v27, s0, 4, v34
	ds_store_2addr_b32 v26, v4, v5 offset0:64 offset1:96
	ds_store_2addr_b32 v26, v6, v7 offset0:128 offset1:160
	ds_store_2addr_b32 v26, v8, v9 offset0:192 offset1:224
	ds_store_2addr_b32 v26, v2, v3 offset1:32
	v_add_nc_u32_e32 v2, 0x400, v26
	v_add_nc_u32_e32 v3, 0x800, v26
	v_mad_u32 v4, 0x7e40, s9, v27
	ds_store_2addr_b32 v2, v10, v11 offset1:32
	ds_store_2addr_b32 v2, v12, v13 offset0:64 offset1:96
	ds_store_2addr_b32 v2, v14, v15 offset0:128 offset1:160
	ds_store_2addr_b32 v2, v16, v17 offset0:192 offset1:224
	ds_store_2addr_b32 v3, v18, v19 offset1:32
	ds_store_2addr_b32 v3, v20, v21 offset0:64 offset1:96
	ds_store_2addr_b32 v3, v22, v23 offset0:128 offset1:160
	ds_store_2addr_b32 v3, v24, v25 offset0:192 offset1:224
	s_wait_dscnt 0x0
	s_barrier_signal -1
	v_add3_u32 v2, s10, v1, v0
	v_mad_i32_i24 v3, 0xfffff480, v1, v26
	v_not_b32_e32 v0, v4
	s_barrier_wait -1
	s_delay_alu instid0(VALU_DEP_3)
	v_cmpx_gt_u32_e64 s8, v2
	s_cbranch_execz .LBB0_7
; %bb.5:
	ds_load_2addr_stride64_b32 v[4:5], v3 offset1:12
	ds_load_2addr_stride64_b32 v[6:7], v3 offset0:24 offset1:36
	ds_load_2addr_stride64_b32 v[8:9], v3 offset0:48 offset1:60
	s_wait_dscnt 0x2
	v_add_f32_e32 v1, 0, v4
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
	v_add_f32_e32 v1, v1, v5
	ds_load_2addr_stride64_b32 v[4:5], v3 offset0:72 offset1:84
	s_wait_dscnt 0x2
	v_add_f32_e32 v1, v1, v6
	v_add_f32_e32 v1, v1, v7
	s_wait_dscnt 0x1
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_add_f32_e32 v1, v1, v8
	v_add_f32_e32 v1, v1, v9
	s_wait_dscnt 0x0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_add_f32_e32 v1, v1, v4
	v_add_f32_e32 v1, v1, v5
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v4, v1 row_xmask:1 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e32 vcc_lo, v1, v4
	v_cndmask_b32_e32 v4, v4, v1, vcc_lo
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
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
	v_cmp_eq_f32_e32 vcc_lo, v1, v4
	v_lshrrev_b32_e64 v4, v35, vcc_lo
	v_ctz_i32_b32_e32 v5, v4
	v_cmp_ne_u32_e32 vcc_lo, 0, v4
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
	v_cmp_eq_u32_e64 s0, v5, v34
	s_and_b32 s0, vcc_lo, s0
	s_and_b32 exec_lo, exec_lo, s0
	s_cbranch_execz .LBB0_7
; %bb.6:
	v_cmp_neq_f32_e32 vcc_lo, 0, v1
	v_cndmask_b32_e32 v1, 0, v1, vcc_lo
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
	v_cmp_lt_i32_e32 vcc_lo, -1, v1
	v_cndmask_b32_e64 v4, -1, 0x80000000, vcc_lo
	v_xor_b32_e32 v1, v4, v1
	global_atomic_max_u64 v2, v[0:1], s[2:3] scale_offset scope:SCOPE_DEV
.LBB0_7:
	s_wait_xcnt 0x0
	s_or_b32 exec_lo, exec_lo, s1
	v_add_nc_u32_e32 v1, 16, v2
	s_mov_b32 s1, exec_lo
	s_delay_alu instid0(VALU_DEP_1)
	v_cmpx_gt_u32_e64 s8, v1
	s_cbranch_execz .LBB0_10
; %bb.8:
	ds_load_2addr_stride64_b32 v[4:5], v3 offset0:4 offset1:16
	ds_load_2addr_stride64_b32 v[6:7], v3 offset0:28 offset1:40
	ds_load_2addr_stride64_b32 v[8:9], v3 offset0:52 offset1:64
	s_wait_dscnt 0x2
	v_add_f32_e32 v1, 0, v4
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
	v_add_f32_e32 v1, v1, v5
	ds_load_2addr_stride64_b32 v[4:5], v3 offset0:76 offset1:88
	s_wait_dscnt 0x2
	v_add_f32_e32 v1, v1, v6
	v_add_f32_e32 v1, v1, v7
	s_wait_dscnt 0x1
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_add_f32_e32 v1, v1, v8
	v_add_f32_e32 v1, v1, v9
	s_wait_dscnt 0x0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_add_f32_e32 v1, v1, v4
	v_add_f32_e32 v1, v1, v5
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v4, v1 row_xmask:1 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e32 vcc_lo, v1, v4
	v_cndmask_b32_e32 v4, v4, v1, vcc_lo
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
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
	v_cmp_eq_f32_e32 vcc_lo, v1, v4
	v_lshrrev_b32_e64 v4, v35, vcc_lo
	v_ctz_i32_b32_e32 v5, v4
	v_cmp_ne_u32_e32 vcc_lo, 0, v4
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
	v_cmp_eq_u32_e64 s0, v5, v34
	s_and_b32 s0, vcc_lo, s0
	s_and_b32 exec_lo, exec_lo, s0
	s_cbranch_execz .LBB0_10
; %bb.9:
	v_cmp_neq_f32_e32 vcc_lo, 0, v1
	v_cndmask_b32_e32 v1, 0, v1, vcc_lo
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
	v_cmp_lt_i32_e32 vcc_lo, -1, v1
	v_cndmask_b32_e64 v4, -1, 0x80000000, vcc_lo
	v_xor_b32_e32 v1, v4, v1
	global_atomic_max_u64 v2, v[0:1], s[2:3] offset:128 scale_offset scope:SCOPE_DEV
.LBB0_10:
	s_wait_xcnt 0x0
	s_or_b32 exec_lo, exec_lo, s1
	v_add_nc_u32_e32 v1, 32, v2
	s_mov_b32 s0, exec_lo
	s_delay_alu instid0(VALU_DEP_1)
	v_cmpx_gt_u32_e64 s8, v1
	s_cbranch_execz .LBB0_13
; %bb.11:
	ds_load_2addr_stride64_b32 v[4:5], v3 offset0:8 offset1:20
	ds_load_2addr_stride64_b32 v[6:7], v3 offset0:32 offset1:44
	ds_load_2addr_stride64_b32 v[8:9], v3 offset0:56 offset1:68
	s_wait_dscnt 0x2
	v_add_f32_e32 v1, 0, v4
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
	v_add_f32_e32 v1, v1, v5
	ds_load_2addr_stride64_b32 v[4:5], v3 offset0:80 offset1:92
	s_wait_dscnt 0x2
	v_add_f32_e32 v1, v1, v6
	v_add_f32_e32 v1, v1, v7
	s_wait_dscnt 0x1
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_add_f32_e32 v1, v1, v8
	v_add_f32_e32 v1, v1, v9
	s_wait_dscnt 0x0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_add_f32_e32 v1, v1, v4
	v_add_f32_e32 v1, v1, v5
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v3, v1 row_xmask:1 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e32 vcc_lo, v1, v3
	v_cndmask_b32_e32 v3, v3, v1, vcc_lo
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v4, v3 row_xmask:2 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e32 vcc_lo, v3, v4
	v_cndmask_b32_e32 v3, v4, v3, vcc_lo
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v4, v3 row_xmask:4 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e32 vcc_lo, v3, v4
	v_cndmask_b32_e32 v3, v4, v3, vcc_lo
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v4, v3 row_xmask:8 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e32 vcc_lo, v3, v4
	v_cndmask_b32_e32 v3, v4, v3, vcc_lo
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
	v_cmp_eq_f32_e32 vcc_lo, v1, v3
	v_lshrrev_b32_e64 v3, v35, vcc_lo
	v_ctz_i32_b32_e32 v4, v3
	v_cmp_ne_u32_e32 vcc_lo, 0, v3
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
	v_cmp_eq_u32_e64 s0, v4, v34
	s_and_b32 s0, vcc_lo, s0
	s_and_b32 exec_lo, exec_lo, s0
	s_cbranch_execz .LBB0_13
; %bb.12:
	v_cmp_neq_f32_e32 vcc_lo, 0, v1
	v_cndmask_b32_e32 v1, 0, v1, vcc_lo
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
	v_cmp_lt_i32_e32 vcc_lo, -1, v1
	v_cndmask_b32_e64 v3, -1, 0x80000000, vcc_lo
	v_xor_b32_e32 v1, v3, v1
	global_atomic_max_u64 v2, v[0:1], s[2:3] offset:256 scale_offset scope:SCOPE_DEV
.LBB0_13:
	s_endpgm
.Lfunc_end0:
	.size	k_dsv41_top_head48, .Lfunc_end0-k_dsv41_top_head48
	.section	.rodata,"a",@progbits
	.p2align	6, 0x0
	.amdhsa_kernel k_dsv41_top_head48
		.amdhsa_group_segment_fixed_size 24576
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
		.amdhsa_next_free_vgpr 64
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
		.amdhsa_inst_pref_size ((instprefsize(.Lfunc_end0-k_dsv41_top_head48)<<4)&4080)>>4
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
	.set .Lk_dsv41_top_head48.num_vgpr, 64
	.set .Lk_dsv41_top_head48.num_agpr, 0
	.set .Lk_dsv41_top_head48.numbered_sgpr, 66
	.set .Lk_dsv41_top_head48.num_named_barrier, 0
	.set .Lk_dsv41_top_head48.private_seg_size, 0
	.set .Lk_dsv41_top_head48.uses_vcc, 1
	.set .Lk_dsv41_top_head48.uses_flat_scratch, 0
	.set .Lk_dsv41_top_head48.has_dyn_sized_stack, 0
	.set .Lk_dsv41_top_head48.has_recursion, 0
	.set .Lk_dsv41_top_head48.has_indirect_call, 0
	.section	.AMDGPU.csdata,"",@progbits
; Kernel info:
; codeLenInByte = 2288
; TotalNumSgprs: 68
; NumVgprs: 64
; ScratchSize: 0
; MemoryBound: 1
; FloatMode: 240
; IeeeMode: 1
; LDSByteSize: 24576 bytes/workgroup (compile time only)
; SGPRBlocks: 0
; VGPRBlocks: 3
; NumSGPRsForWavesPerEU: 68
; NumVGPRsForWavesPerEU: 64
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
    .group_segment_fixed_size: 24576
    .kernarg_segment_align: 8
    .kernarg_segment_size: 32
    .max_flat_workgroup_size: 256
    .name:           k_dsv41_top_head48
    .private_segment_fixed_size: 0
    .sgpr_count:     68
    .sgpr_spill_count: 0
    .symbol:         k_dsv41_top_head48.kd
    .uses_dynamic_stack: false
    .vgpr_count:     64
    .vgpr_spill_count: 0
    .wavefront_size: 32
amdhsa.target:   amdgcn-amd-amdhsa--gfx1250
amdhsa.version:
  - 1
  - 2
...

	.end_amdgpu_metadata
