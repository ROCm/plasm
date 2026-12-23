	.amdgcn_target "amdgcn-amd-amdhsa--gfx1250"
	.amdhsa_code_object_version 6
	.text
	.protected	k_dsv41_draft_norm      ; -- Begin function k_dsv41_draft_norm
	.globl	k_dsv41_draft_norm
	.p2align	8
	.type	k_dsv41_draft_norm,@function
k_dsv41_draft_norm:                     ; @k_dsv41_draft_norm
; %bb.0:
	s_mov_b64 s[64:65], 0
	v_nop
	global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
	s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1 ;  msbs: dst=0 src0=0 src1=0 src2=0
	s_load_b32 s2, s[0:1], 0x20 nv
	s_bfe_u32 s3, ttmp6, 0x4000c
	s_and_b32 s4, ttmp6, 15
	s_add_co_i32 s3, s3, 1
	s_getreg_b32 s5, hwreg(HW_REG_IB_STS2, 6, 4)
	s_mul_i32 s3, ttmp9, s3
	s_delay_alu instid0(SALU_CYCLE_1)
	s_add_co_i32 s4, s4, s3
	s_cmp_eq_u32 s5, 0
	s_cselect_b32 s10, ttmp9, s4
	s_wait_kmcnt 0x0
	s_cmp_ge_u32 s10, s2
	s_cselect_b32 s3, -1, 0
	s_cmp_gt_u32 s2, 0x1000
	s_cselect_b32 s2, -1, 0
	s_delay_alu instid0(SALU_CYCLE_1)
	s_or_b32 s2, s3, s2
	s_mov_b32 s3, 0
	s_and_b32 vcc_lo, exec_lo, s2
	s_cbranch_vccnz .LBB0_43
; %bb.1:
	s_clause 0x1
	s_load_b64 s[4:5], s[0:1], 0x0 nv
	s_load_b32 s8, s[0:1], 0x24 nv
	s_mul_i32 s2, s10, 0x1400
	v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 3, v0
	s_lshl_b64 s[6:7], s[2:3], 2
	s_wait_kmcnt 0x0
	s_add_nc_u64 s[6:7], s[4:5], s[6:7]
	s_cmp_lg_u32 s8, 0
	global_load_b64 v[8:9], v0, s[6:7] scale_offset
	v_add_nc_u64_e32 v[22:23], s[6:7], v[2:3]
	s_cselect_b32 s4, -1, 0
	s_delay_alu instid0(SALU_CYCLE_1)
	s_and_b32 vcc_lo, exec_lo, s4
	s_cbranch_vccz .LBB0_3
; %bb.2:
	v_mov_b64_e32 v[2:3], 0
	global_store_b64 v[22:23], v[2:3], off
.LBB0_3:
	global_load_b64 v[20:21], v[22:23], off offset:2048
	v_cndmask_b32_e64 v1, 0, 1, s4
	s_and_not1_b32 vcc_lo, exec_lo, s4
	s_cbranch_vccnz .LBB0_5
; %bb.4:
	v_mov_b64_e32 v[2:3], 0
	global_store_b64 v[22:23], v[2:3], off offset:2048
.LBB0_5:
	global_load_b64 v[18:19], v[22:23], off offset:4096
	v_cmp_ne_u32_e32 vcc_lo, 1, v1
	s_cbranch_vccnz .LBB0_7
; %bb.6:
	v_mov_b64_e32 v[2:3], 0
	global_store_b64 v[22:23], v[2:3], off offset:4096
.LBB0_7:
	global_load_b64 v[16:17], v[22:23], off offset:6144
	v_cmp_ne_u32_e32 vcc_lo, 1, v1
	s_cbranch_vccnz .LBB0_9
; %bb.8:
	v_mov_b64_e32 v[2:3], 0
	global_store_b64 v[22:23], v[2:3], off offset:6144
.LBB0_9:
	global_load_b64 v[14:15], v[22:23], off offset:8192
	v_cmp_ne_u32_e32 vcc_lo, 1, v1
	s_cbranch_vccnz .LBB0_11
; %bb.10:
	v_mov_b64_e32 v[2:3], 0
	global_store_b64 v[22:23], v[2:3], off offset:8192
.LBB0_11:
	global_load_b64 v[10:11], v[22:23], off offset:10240
	v_cmp_ne_u32_e32 vcc_lo, 1, v1
	s_cbranch_vccnz .LBB0_13
; %bb.12:
	v_mov_b64_e32 v[2:3], 0
	global_store_b64 v[22:23], v[2:3], off offset:10240
.LBB0_13:
	global_load_b64 v[12:13], v[22:23], off offset:12288
	v_cmp_ne_u32_e32 vcc_lo, 1, v1
	s_cbranch_vccnz .LBB0_15
; %bb.14:
	v_mov_b64_e32 v[2:3], 0
	global_store_b64 v[22:23], v[2:3], off offset:12288
.LBB0_15:
	global_load_b64 v[4:5], v[22:23], off offset:14336
	v_cmp_ne_u32_e32 vcc_lo, 1, v1
	s_cbranch_vccnz .LBB0_17
; %bb.16:
	v_mov_b64_e32 v[2:3], 0
	global_store_b64 v[22:23], v[2:3], off offset:14336
.LBB0_17:
	global_load_b64 v[2:3], v[22:23], off offset:16384
	s_clause 0x1
	s_load_b128 s[4:7], s[0:1], 0x8 nv
	s_load_b64 s[8:9], s[0:1], 0x18 nv
	v_cmp_ne_u32_e32 vcc_lo, 1, v1
	s_cbranch_vccnz .LBB0_19
; %bb.18:
	v_mov_b64_e32 v[6:7], 0
	global_store_b64 v[22:23], v[6:7], off offset:16384
.LBB0_19:
	global_load_b64 v[6:7], v[22:23], off offset:18432
	v_cmp_ne_u32_e32 vcc_lo, 1, v1
	s_cbranch_vccnz .LBB0_21
; %bb.20:
	v_mov_b64_e32 v[24:25], 0
	global_store_b64 v[22:23], v[24:25], off offset:18432
.LBB0_21:
	v_mov_b16_e32 v1.h, 0
	s_wait_loadcnt 0x9
	v_mov_b16_e32 v1.l, v9.h
	s_wait_loadcnt 0x8
	s_wait_xcnt 0x0
	v_mov_b16_e32 v23.l, v20.h
	v_mov_b16_e32 v22.l, v8.h
	s_wait_loadcnt 0x7
	v_mov_b16_e32 v26.l, v18.h
	v_mov_b16_e32 v23.h, v1.h
	v_and_b32_e32 v24, 1, v1
	v_mov_b16_e32 v1.l, v21.h
	v_mov_b16_e32 v22.h, v1.h
	v_mov_b16_e32 v26.h, v1.h
	v_and_b32_e32 v23, 1, v23
	v_add3_u32 v9, v9, v24, 0x7fff
	v_and_b32_e32 v25, 1, v1
	v_mov_b16_e32 v1.l, v19.h
	s_wait_loadcnt 0x2
	v_mov_b16_e32 v34.l, v4.h
	v_add3_u32 v20, v20, v23, 0x7fff
	v_and_b32_e32 v9, 0xffff0000, v9
	v_add3_u32 v21, v21, v25, 0x7fff
	v_mov_b16_e32 v34.h, v1.h
	s_mov_b32 s1, 0
	v_and_b32_e32 v24, 0xffff0000, v20
	v_and_b32_e32 v20, 1, v1
	v_and_b32_e32 v25, 0xffff0000, v21
	v_and_b32_e32 v21, 1, v26
	v_mov_b16_e32 v1.l, v17.h
	v_and_b32_e32 v34, 1, v34
	v_add3_u32 v19, v19, v20, 0x7fff
	v_pk_mul_f32 v[28:29], v[24:25], v[24:25]
	v_and_b32_e32 v22, 1, v22
	v_add3_u32 v18, v18, v21, 0x7fff
	v_mov_b16_e32 v20.l, v16.h
	v_and_b32_e32 v23, 0xffff0000, v19
	v_add_f32_e32 v28, v28, v29
	v_add3_u32 v8, v8, v22, 0x7fff
	v_and_b32_e32 v22, 0xffff0000, v18
	v_mov_b16_e32 v20.h, v1.h
	v_and_b32_e32 v21, 1, v1
	v_mov_b16_e32 v1.l, v15.h
	v_and_b32_e32 v8, 0xffff0000, v8
	v_pk_mul_f32 v[30:31], v[22:23], v[22:23]
	v_mov_b16_e32 v19.l, v14.h
	v_add3_u32 v17, v17, v21, 0x7fff
	v_mov_b16_e32 v19.h, v1.h
	v_pk_mul_f32 v[26:27], v[8:9], v[8:9]
	v_add3_u32 v4, v4, v34, 0x7fff
	s_mov_b32 s0, exec_lo
	v_and_b32_e32 v21, 0xffff0000, v17
	v_and_b32_e32 v17, 1, v19
	v_add_f32_e32 v29, v26, v27
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_add3_u32 v14, v14, v17, 0x7fff
	v_dual_add_f32 v28, v29, v28 :: v_dual_add_f32 v29, v30, v31
	v_mov_b16_e32 v17.l, v12.h
	v_mov_b16_e32 v17.h, v1.h
	s_wait_loadcnt 0x1
	v_mov_b16_e32 v30.l, v2.h
	v_mov_b16_e32 v30.h, v1.h
	v_dual_add_f32 v28, v28, v29 :: v_dual_bitop2_b32 v18, 1, v20 bitop3:0x40
	v_and_b32_e32 v20, 1, v1
	v_mov_b16_e32 v1.l, v11.h
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
	v_add3_u32 v16, v16, v18, 0x7fff
	v_add3_u32 v15, v15, v20, 0x7fff
	v_mov_b16_e32 v18.l, v10.h
	v_mov_b16_e32 v18.h, v1.h
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
	v_and_b32_e32 v20, 0xffff0000, v16
	v_and_b32_e32 v19, 0xffff0000, v15
	v_and_b32_e32 v15, 1, v1
	v_mov_b16_e32 v1.l, v13.h
	v_and_b32_e32 v16, 1, v18
	v_and_b32_e32 v18, 0xffff0000, v14
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
	v_add3_u32 v11, v11, v15, 0x7fff
	v_and_b32_e32 v14, 1, v1
	v_and_b32_e32 v15, 1, v17
	v_mov_b16_e32 v1.l, v5.h
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
	v_and_b32_e32 v17, 0xffff0000, v11
	v_add3_u32 v13, v13, v14, 0x7fff
	s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
	v_add3_u32 v12, v12, v15, 0x7fff
	v_pk_mul_f32 v[14:15], v[18:19], v[18:19]
	v_and_b32_e32 v13, 0xffff0000, v13
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
	v_and_b32_e32 v12, 0xffff0000, v12
	v_add_f32_e32 v14, v14, v15
	s_wait_loadcnt 0x0
	v_mov_b16_e32 v15.l, v6.h
	v_mov_b16_e32 v15.h, v1.h
	v_pk_mul_f32 v[26:27], v[12:13], v[12:13]
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_and_b32_e32 v15, 1, v15
	v_add_f32_e32 v26, v26, v27
	v_add3_u32 v10, v10, v16, 0x7fff
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_add3_u32 v15, v6, v15, 0x7fff
	v_and_b32_e32 v16, 0xffff0000, v10
	v_pk_mul_f32 v[10:11], v[20:21], v[20:21]
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_pk_mul_f32 v[32:33], v[16:17], v[16:17]
	v_add_f32_e32 v29, v10, v11
	v_and_b32_e32 v10, 0xffff0000, v4
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
	v_add_f32_e32 v4, v28, v29
	v_add_f32_e32 v28, v32, v33
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_add_f32_e32 v14, v4, v14
	v_add_f32_e32 v14, v14, v28
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
	v_dual_add_f32 v14, v14, v26 :: v_dual_bitop2_b32 v35, 1, v1 bitop3:0x40
	v_mov_b16_e32 v1.l, v3.h
	v_add3_u32 v5, v5, v35, 0x7fff
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
	v_and_b32_e32 v31, 1, v1
	v_mov_b16_e32 v1.l, v7.h
	v_and_b32_e32 v11, 0xffff0000, v5
	v_and_b32_e32 v5, 1, v30
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
	v_add3_u32 v3, v3, v31, 0x7fff
	v_and_b32_e32 v29, 1, v1
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
	v_add3_u32 v2, v2, v5, 0x7fff
	v_and_b32_e32 v5, 0xffff0000, v3
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
	v_add3_u32 v27, v7, v29, 0x7fff
	v_and_b32_e32 v4, 0xffff0000, v2
	v_pk_mul_f32 v[2:3], v[10:11], v[10:11]
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_pk_mul_f32 v[6:7], v[4:5], v[4:5]
	v_add_f32_e32 v26, v2, v3
	v_and_b32_e32 v3, 0xffff0000, v27
	v_and_b32_e32 v2, 0xffff0000, v15
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
	v_add_f32_e32 v15, v6, v7
	v_add_f32_e32 v14, v14, v26
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_pk_mul_f32 v[6:7], v[2:3], v[2:3]
	v_add_f32_e32 v14, v14, v15
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_add_f32_e32 v6, v6, v7
	v_dual_add_f32 v6, v14, v6 :: v_dual_bitop2_b32 v14, 31, v0 bitop3:0x40
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v7, v6 row_xmask:1 row_mask:0xf bank_mask:0xf
	v_dual_add_f32 v6, v6, v7 :: v_dual_lshlrev_b32 v15, 2, v14
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v7, v6 row_xmask:2 row_mask:0xf bank_mask:0xf
	v_add_f32_e32 v6, v6, v7
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v7, v6 row_xmask:4 row_mask:0xf bank_mask:0xf
	v_add_f32_e32 v6, v6, v7
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v7, v6 row_xmask:8 row_mask:0xf bank_mask:0xf
	v_add_f32_e32 v6, v6, v7
	v_xor_b32_e32 v7, 64, v15
	ds_bpermute_b32 v7, v7, v6
	v_cmpx_eq_u32_e32 0, v14
	s_xor_b32 s0, exec_lo, s0
	s_cbranch_execz .LBB0_23
; %bb.22:
	s_wait_dscnt 0x0
	v_dual_add_f32 v6, v6, v7 :: v_dual_lshrrev_b32 v7, 3, v0
	ds_store_b32 v7, v6
.LBB0_23:
	s_or_b32 exec_lo, exec_lo, s0
	s_wait_storecnt_dscnt 0x0
	s_barrier_signal -1
	v_mov_b32_e32 v27, 0
	s_barrier_wait -1
	s_wait_kmcnt 0x0
	global_load_b32 v26, v0, s[4:5] scale_offset
	ds_load_b128 v[28:31], v27
	ds_load_b128 v[32:35], v27 offset:16
	s_wait_dscnt 0x0
	v_dual_mov_b32 v6, v28 :: v_dual_mov_b32 v7, v32
	v_dual_mov_b32 v32, v29 :: v_dual_mov_b32 v14, v30
	v_dual_mov_b32 v15, v34 :: v_dual_mov_b32 v34, v31
	v_mov_b16_e32 v30.l, v27.l
	s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_1)
	v_pk_add_f32 v[6:7], v[6:7], v[32:33]
	v_mov_b16_e32 v30.h, v27.l
	v_and_b32_e32 v29, 15, v0
	v_pk_add_f32 v[14:15], v[14:15], v[34:35]
	v_pk_add_f32 v[6:7], v[6:7], v[14:15]
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_add_f32_e32 v6, v6, v7
	v_mul_f32_e32 v6, 0x394ccccd, v6
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_add_f32_e32 v6, 0x1e3ce508, v6
	v_rsq_f32_e32 v6, v6
	s_wait_loadcnt 0x0
	v_mov_b16_e32 v14.l, v26.l
	s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
	v_mov_b32_e32 v7, v6
	v_and_b32_e32 v15, 0xffff0000, v26
	v_dual_lshlrev_b32 v26, 2, v0 :: v_dual_lshlrev_b32 v14, 16, v14
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_pk_mul_f32 v[8:9], v[6:7], v[8:9] op_sel_hi:[0,1]
	v_pk_mul_f32 v[8:9], v[8:9], v[14:15]
	v_mov_b16_e32 v14.h, v1.h
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
	v_mov_b16_e32 v1.l, v9.h
	v_mov_b16_e32 v14.l, v8.h
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_and_b32_e32 v1, 1, v1
	v_and_b32_e32 v14, 1, v14
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_add3_u32 v1, v9, v1, 0x7fff
	v_add3_u32 v8, v8, v14, 0x7fff
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_and_b32_e32 v1, 0xffff0000, v1
	v_and_b32_e32 v8, 0xffff0000, v8
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, |v8|, |v1|
	v_cndmask_b32_e64 v9, |v1|, |v8|, s0
	s_mul_i32 s0, s10, 0xa0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v14, v9 row_xmask:1 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e32 vcc_lo, v9, v14
	v_cndmask_b32_e32 v9, v14, v9, vcc_lo
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v14, v9 row_xmask:2 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e32 vcc_lo, v9, v14
	v_cndmask_b32_e32 v9, v14, v9, vcc_lo
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v14, v9 row_xmask:4 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e32 vcc_lo, v9, v14
	v_cndmask_b32_e32 v9, v14, v9, vcc_lo
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v14, v9 row_xmask:8 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e32 vcc_lo, v9, v14
	v_cndmask_b32_e32 v9, v14, v9, vcc_lo
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_max_num_f32_e32 v9, v9, v9
	v_max_num_f32_e32 v9, 0x38d1b717, v9
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mul_f32_e32 v9, 0x3b124925, v9
	v_and_b32_e32 v14, 0x7fffff, v9
	v_lshrrev_b32_e32 v9, 23, v9
	s_delay_alu instid0(VALU_DEP_2)
	v_cmp_ne_u32_e32 vcc_lo, 0, v14
	v_add_nc_u64_e32 v[14:15], s[4:5], v[26:27]
	v_lshlrev_b32_e32 v26, 1, v0
	s_add_nc_u64 s[4:5], s[6:7], s[2:3]
	s_add_nc_u64 s[2:3], s[8:9], s[0:1]
	v_add_co_ci_u32_e64 v28, null, 0, v9, vcc_lo
	v_cmp_eq_u32_e32 vcc_lo, 0, v29
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_lshlrev_b32_e32 v9, 23, v28
	v_sub_nc_u32_e32 v9, 0x7f000000, v9
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_dual_mul_f32 v8, v8, v9 :: v_dual_mul_f32 v1, v1, v9
	v_cvt_pk_fp8_f32 v30.l, v8, v1
	v_add_nc_u64_e32 v[8:9], s[4:5], v[26:27]
	v_lshrrev_b32_e32 v1, 4, v0
	global_store_b16 v0, v30, s[4:5] scale_offset
	s_wait_xcnt 0x0
	s_and_saveexec_b32 s0, vcc_lo
	s_cbranch_execz .LBB0_25
; %bb.24:
	global_store_b8 v1, v28, s[2:3]
.LBB0_25:
	s_wait_xcnt 0x0
	s_or_b32 exec_lo, exec_lo, s0
	global_load_b32 v26, v[14:15], off offset:1024
	v_pk_mul_f32 v[28:29], v[6:7], v[24:25]
	v_mov_b16_e32 v24.h, 0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
	v_mov_b16_e32 v25.h, v24.h
	s_wait_loadcnt 0x0
	v_mov_b16_e32 v30.l, v26.l
	v_and_b32_e32 v31, 0xffff0000, v26
	v_lshlrev_b32_e32 v30, 16, v30
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
	v_pk_mul_f32 v[28:29], v[28:29], v[30:31]
	v_mov_b16_e32 v30.l, v27.l
	v_mov_b16_e32 v30.h, v27.l
	v_mov_b16_e32 v24.l, v29.h
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_mov_b16_e32 v25.l, v28.h
	v_and_b32_e32 v26, 1, v24
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_and_b32_e32 v25, 1, v25
	v_add3_u32 v26, v29, v26, 0x7fff
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_add3_u32 v25, v28, v25, 0x7fff
	v_and_b32_e32 v26, 0xffff0000, v26
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_and_b32_e32 v28, 0xffff0000, v25
	v_cmp_gt_f32_e64 s0, |v28|, |v26|
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v25, |v26|, |v28|, s0
	v_mov_b32_dpp v29, v25 row_xmask:1 row_mask:0xf bank_mask:0xf
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, v25, v29
	v_cndmask_b32_e64 v25, v29, v25, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v29, v25 row_xmask:2 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e64 s0, v25, v29
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v25, v29, v25, s0
	v_mov_b32_dpp v29, v25 row_xmask:4 row_mask:0xf bank_mask:0xf
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, v25, v29
	v_cndmask_b32_e64 v25, v29, v25, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v29, v25 row_xmask:8 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e64 s0, v25, v29
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v25, v29, v25, s0
	v_max_num_f32_e32 v25, v25, v25
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_max_num_f32_e32 v25, 0x38d1b717, v25
	v_mul_f32_e32 v25, 0x3b124925, v25
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
	v_and_b32_e32 v29, 0x7fffff, v25
	v_lshrrev_b32_e32 v25, 23, v25
	v_cmp_ne_u32_e64 s0, 0, v29
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_add_co_ci_u32_e64 v25, null, 0, v25, s0
	v_lshlrev_b32_e32 v29, 23, v25
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_sub_nc_u32_e32 v29, 0x7f000000, v29
	v_dual_mul_f32 v28, v28, v29 :: v_dual_mul_f32 v26, v26, v29
	s_delay_alu instid0(VALU_DEP_1)
	v_cvt_pk_fp8_f32 v30.l, v28, v26
	global_store_b16 v[8:9], v30, off offset:512
	s_wait_xcnt 0x0
	s_and_saveexec_b32 s0, vcc_lo
	s_cbranch_execz .LBB0_27
; %bb.26:
	v_or_b32_e32 v26, 16, v1
	global_store_b8 v26, v25, s[2:3]
.LBB0_27:
	s_wait_xcnt 0x0
	s_or_b32 exec_lo, exec_lo, s0
	global_load_b32 v25, v[14:15], off offset:2048
	v_pk_mul_f32 v[22:23], v[6:7], v[22:23]
	s_wait_loadcnt 0x0
	v_mov_b16_e32 v26.l, v25.l
	v_and_b32_e32 v27, 0xffff0000, v25
	v_mov_b16_e32 v25.h, v24.h
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_lshlrev_b32_e32 v26, 16, v26
	v_pk_mul_f32 v[22:23], v[22:23], v[26:27]
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_mov_b16_e32 v24.l, v23.h
	v_mov_b16_e32 v25.l, v22.h
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_and_b32_e32 v24, 1, v24
	v_and_b32_e32 v25, 1, v25
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_add3_u32 v23, v23, v24, 0x7fff
	v_add3_u32 v22, v22, v25, 0x7fff
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_and_b32_e32 v24, 0xffff0000, v23
	v_and_b32_e32 v25, 0xffff0000, v22
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, |v25|, |v24|
	v_cndmask_b32_e64 v22, |v24|, |v25|, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v23, v22 row_xmask:1 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e64 s0, v22, v23
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v22, v23, v22, s0
	v_mov_b32_dpp v23, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, v22, v23
	v_cndmask_b32_e64 v22, v23, v22, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v23, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e64 s0, v22, v23
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v22, v23, v22, s0
	v_mov_b32_dpp v23, v22 row_xmask:8 row_mask:0xf bank_mask:0xf
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, v22, v23
	v_cndmask_b32_e64 v22, v23, v22, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_max_num_f32_e32 v22, v22, v22
	v_max_num_f32_e32 v22, 0x38d1b717, v22
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mul_f32_e32 v22, 0x3b124925, v22
	v_and_b32_e32 v23, 0x7fffff, v22
	v_lshrrev_b32_e32 v22, 23, v22
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_ne_u32_e64 s0, 0, v23
	v_add_co_ci_u32_e64 v23, null, 0, v22, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_lshlrev_b32_e32 v26, 23, v23
	v_sub_nc_u32_e32 v26, 0x7f000000, v26
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_dual_mov_b32 v22, 0 :: v_dual_mul_f32 v25, v25, v26
	v_mov_b16_e32 v27.l, v22.l
	v_mul_f32_e32 v24, v24, v26
	v_mov_b16_e32 v27.h, v22.l
	s_delay_alu instid0(VALU_DEP_2)
	v_cvt_pk_fp8_f32 v27.l, v25, v24
	global_store_b16 v[8:9], v27, off offset:1024
	s_wait_xcnt 0x0
	s_and_saveexec_b32 s0, vcc_lo
	s_cbranch_execz .LBB0_29
; %bb.28:
	v_or_b32_e32 v24, 32, v1
	global_store_b8 v24, v23, s[2:3]
.LBB0_29:
	s_wait_xcnt 0x0
	s_or_b32 exec_lo, exec_lo, s0
	global_load_b32 v23, v[14:15], off offset:3072
	v_pk_mul_f32 v[24:25], v[6:7], v[20:21]
	v_mov_b16_e32 v20.h, 0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
	v_mov_b16_e32 v21.h, v20.h
	s_wait_loadcnt 0x0
	v_mov_b16_e32 v26.l, v23.l
	v_and_b32_e32 v27, 0xffff0000, v23
	v_lshlrev_b32_e32 v26, 16, v26
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
	v_pk_mul_f32 v[24:25], v[24:25], v[26:27]
	v_mov_b16_e32 v26.l, v22.l
	v_mov_b16_e32 v26.h, v22.l
	v_mov_b16_e32 v20.l, v25.h
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_mov_b16_e32 v21.l, v24.h
	v_and_b32_e32 v23, 1, v20
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_and_b32_e32 v21, 1, v21
	v_add3_u32 v23, v25, v23, 0x7fff
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_add3_u32 v21, v24, v21, 0x7fff
	v_and_b32_e32 v23, 0xffff0000, v23
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_and_b32_e32 v24, 0xffff0000, v21
	v_cmp_gt_f32_e64 s0, |v24|, |v23|
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v21, |v23|, |v24|, s0
	v_mov_b32_dpp v25, v21 row_xmask:1 row_mask:0xf bank_mask:0xf
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, v21, v25
	v_cndmask_b32_e64 v21, v25, v21, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v25, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e64 s0, v21, v25
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v21, v25, v21, s0
	v_mov_b32_dpp v25, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, v21, v25
	v_cndmask_b32_e64 v21, v25, v21, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v25, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e64 s0, v21, v25
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v21, v25, v21, s0
	v_max_num_f32_e32 v21, v21, v21
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_max_num_f32_e32 v21, 0x38d1b717, v21
	v_mul_f32_e32 v21, 0x3b124925, v21
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
	v_and_b32_e32 v25, 0x7fffff, v21
	v_lshrrev_b32_e32 v21, 23, v21
	v_cmp_ne_u32_e64 s0, 0, v25
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_add_co_ci_u32_e64 v21, null, 0, v21, s0
	v_lshlrev_b32_e32 v25, 23, v21
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_sub_nc_u32_e32 v25, 0x7f000000, v25
	v_dual_mul_f32 v24, v24, v25 :: v_dual_mul_f32 v23, v23, v25
	s_delay_alu instid0(VALU_DEP_1)
	v_cvt_pk_fp8_f32 v26.l, v24, v23
	global_store_b16 v[8:9], v26, off offset:1536
	s_wait_xcnt 0x0
	s_and_saveexec_b32 s0, vcc_lo
	s_cbranch_execz .LBB0_31
; %bb.30:
	v_or_b32_e32 v22, 48, v1
	global_store_b8 v22, v21, s[2:3]
.LBB0_31:
	s_wait_xcnt 0x0
	s_or_b32 exec_lo, exec_lo, s0
	global_load_b32 v21, v[14:15], off offset:4096
	v_pk_mul_f32 v[18:19], v[6:7], v[18:19]
	s_wait_loadcnt 0x0
	v_mov_b16_e32 v22.l, v21.l
	v_and_b32_e32 v23, 0xffff0000, v21
	v_mov_b16_e32 v21.h, v20.h
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_lshlrev_b32_e32 v22, 16, v22
	v_pk_mul_f32 v[18:19], v[18:19], v[22:23]
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_mov_b16_e32 v20.l, v19.h
	v_mov_b16_e32 v21.l, v18.h
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_and_b32_e32 v20, 1, v20
	v_and_b32_e32 v21, 1, v21
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_add3_u32 v19, v19, v20, 0x7fff
	v_add3_u32 v18, v18, v21, 0x7fff
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_and_b32_e32 v20, 0xffff0000, v19
	v_and_b32_e32 v21, 0xffff0000, v18
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, |v21|, |v20|
	v_cndmask_b32_e64 v18, |v20|, |v21|, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v19, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e64 s0, v18, v19
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v18, v19, v18, s0
	v_mov_b32_dpp v19, v18 row_xmask:2 row_mask:0xf bank_mask:0xf
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, v18, v19
	v_cndmask_b32_e64 v18, v19, v18, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v19, v18 row_xmask:4 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e64 s0, v18, v19
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v18, v19, v18, s0
	v_mov_b32_dpp v19, v18 row_xmask:8 row_mask:0xf bank_mask:0xf
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, v18, v19
	v_cndmask_b32_e64 v18, v19, v18, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_max_num_f32_e32 v18, v18, v18
	v_max_num_f32_e32 v18, 0x38d1b717, v18
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mul_f32_e32 v18, 0x3b124925, v18
	v_and_b32_e32 v19, 0x7fffff, v18
	v_lshrrev_b32_e32 v18, 23, v18
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_ne_u32_e64 s0, 0, v19
	v_add_co_ci_u32_e64 v19, null, 0, v18, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_lshlrev_b32_e32 v22, 23, v19
	v_sub_nc_u32_e32 v22, 0x7f000000, v22
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_dual_mov_b32 v18, 0 :: v_dual_mul_f32 v21, v21, v22
	v_mov_b16_e32 v23.l, v18.l
	v_mul_f32_e32 v20, v20, v22
	v_mov_b16_e32 v23.h, v18.l
	s_delay_alu instid0(VALU_DEP_2)
	v_cvt_pk_fp8_f32 v23.l, v21, v20
	global_store_b16 v[8:9], v23, off offset:2048
	s_wait_xcnt 0x0
	s_and_saveexec_b32 s0, vcc_lo
	s_cbranch_execz .LBB0_33
; %bb.32:
	v_or_b32_e32 v20, 0x400, v0
	s_delay_alu instid0(VALU_DEP_1)
	v_lshrrev_b32_e32 v20, 4, v20
	global_store_b8 v20, v19, s[2:3]
.LBB0_33:
	s_wait_xcnt 0x0
	s_or_b32 exec_lo, exec_lo, s0
	global_load_b32 v19, v[14:15], off offset:5120
	v_pk_mul_f32 v[20:21], v[6:7], v[16:17]
	v_mov_b16_e32 v16.h, 0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
	v_mov_b16_e32 v17.h, v16.h
	s_wait_loadcnt 0x0
	v_mov_b16_e32 v22.l, v19.l
	v_and_b32_e32 v23, 0xffff0000, v19
	v_lshlrev_b32_e32 v22, 16, v22
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
	v_pk_mul_f32 v[20:21], v[20:21], v[22:23]
	v_mov_b16_e32 v22.l, v18.l
	v_mov_b16_e32 v22.h, v18.l
	v_mov_b16_e32 v16.l, v21.h
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_mov_b16_e32 v17.l, v20.h
	v_and_b32_e32 v19, 1, v16
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_and_b32_e32 v17, 1, v17
	v_add3_u32 v19, v21, v19, 0x7fff
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_add3_u32 v17, v20, v17, 0x7fff
	v_and_b32_e32 v19, 0xffff0000, v19
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_and_b32_e32 v20, 0xffff0000, v17
	v_cmp_gt_f32_e64 s0, |v20|, |v19|
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v17, |v19|, |v20|, s0
	v_mov_b32_dpp v21, v17 row_xmask:1 row_mask:0xf bank_mask:0xf
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, v17, v21
	v_cndmask_b32_e64 v17, v21, v17, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v21, v17 row_xmask:2 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e64 s0, v17, v21
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v17, v21, v17, s0
	v_mov_b32_dpp v21, v17 row_xmask:4 row_mask:0xf bank_mask:0xf
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, v17, v21
	v_cndmask_b32_e64 v17, v21, v17, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v21, v17 row_xmask:8 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e64 s0, v17, v21
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v17, v21, v17, s0
	v_max_num_f32_e32 v17, v17, v17
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_max_num_f32_e32 v17, 0x38d1b717, v17
	v_mul_f32_e32 v17, 0x3b124925, v17
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
	v_and_b32_e32 v21, 0x7fffff, v17
	v_lshrrev_b32_e32 v17, 23, v17
	v_cmp_ne_u32_e64 s0, 0, v21
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_add_co_ci_u32_e64 v17, null, 0, v17, s0
	v_lshlrev_b32_e32 v21, 23, v17
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_sub_nc_u32_e32 v21, 0x7f000000, v21
	v_dual_mul_f32 v20, v20, v21 :: v_dual_mul_f32 v19, v19, v21
	s_delay_alu instid0(VALU_DEP_1)
	v_cvt_pk_fp8_f32 v22.l, v20, v19
	global_store_b16 v[8:9], v22, off offset:2560
	s_wait_xcnt 0x0
	s_and_saveexec_b32 s0, vcc_lo
	s_cbranch_execz .LBB0_35
; %bb.34:
	v_or_b32_e32 v18, 0x50, v1
	global_store_b8 v18, v17, s[2:3]
.LBB0_35:
	s_wait_xcnt 0x0
	s_or_b32 exec_lo, exec_lo, s0
	global_load_b32 v17, v[14:15], off offset:6144
	v_pk_mul_f32 v[12:13], v[6:7], v[12:13]
	s_wait_loadcnt 0x0
	v_mov_b16_e32 v18.l, v17.l
	v_and_b32_e32 v19, 0xffff0000, v17
	v_mov_b16_e32 v17.h, v16.h
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_lshlrev_b32_e32 v18, 16, v18
	v_pk_mul_f32 v[12:13], v[12:13], v[18:19]
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_mov_b16_e32 v16.l, v13.h
	v_mov_b16_e32 v17.l, v12.h
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_and_b32_e32 v16, 1, v16
	v_and_b32_e32 v17, 1, v17
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_add3_u32 v13, v13, v16, 0x7fff
	v_add3_u32 v12, v12, v17, 0x7fff
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_and_b32_e32 v16, 0xffff0000, v13
	v_and_b32_e32 v17, 0xffff0000, v12
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, |v17|, |v16|
	v_cndmask_b32_e64 v12, |v16|, |v17|, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v13, v12 row_xmask:1 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e64 s0, v12, v13
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v12, v13, v12, s0
	v_mov_b32_dpp v13, v12 row_xmask:2 row_mask:0xf bank_mask:0xf
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, v12, v13
	v_cndmask_b32_e64 v12, v13, v12, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v13, v12 row_xmask:4 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e64 s0, v12, v13
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v12, v13, v12, s0
	v_mov_b32_dpp v13, v12 row_xmask:8 row_mask:0xf bank_mask:0xf
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, v12, v13
	v_cndmask_b32_e64 v12, v13, v12, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_max_num_f32_e32 v12, v12, v12
	v_max_num_f32_e32 v12, 0x38d1b717, v12
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mul_f32_e32 v12, 0x3b124925, v12
	v_and_b32_e32 v13, 0x7fffff, v12
	v_lshrrev_b32_e32 v12, 23, v12
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_ne_u32_e64 s0, 0, v13
	v_add_co_ci_u32_e64 v13, null, 0, v12, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_dual_mov_b32 v12, 0 :: v_dual_lshlrev_b32 v18, 23, v13
	v_mov_b16_e32 v19.l, v12.l
	v_mov_b16_e32 v19.h, v12.l
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_sub_nc_u32_e32 v18, 0x7f000000, v18
	v_dual_mul_f32 v17, v17, v18 :: v_dual_mul_f32 v16, v16, v18
	s_delay_alu instid0(VALU_DEP_1)
	v_cvt_pk_fp8_f32 v19.l, v17, v16
	global_store_b16 v[8:9], v19, off offset:3072
	s_wait_xcnt 0x0
	s_and_saveexec_b32 s0, vcc_lo
	s_cbranch_execz .LBB0_37
; %bb.36:
	v_or_b32_e32 v16, 0x60, v1
	global_store_b8 v16, v13, s[2:3]
.LBB0_37:
	s_wait_xcnt 0x0
	s_or_b32 exec_lo, exec_lo, s0
	global_load_b32 v13, v[14:15], off offset:7168
	v_pk_mul_f32 v[16:17], v[6:7], v[10:11]
	v_mov_b16_e32 v10.h, 0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
	v_mov_b16_e32 v11.h, v10.h
	s_wait_loadcnt 0x0
	v_mov_b16_e32 v18.l, v13.l
	v_and_b32_e32 v19, 0xffff0000, v13
	v_lshlrev_b32_e32 v18, 16, v18
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
	v_pk_mul_f32 v[16:17], v[16:17], v[18:19]
	v_mov_b16_e32 v18.l, v12.l
	v_mov_b16_e32 v18.h, v12.l
	v_mov_b16_e32 v10.l, v17.h
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_mov_b16_e32 v11.l, v16.h
	v_and_b32_e32 v13, 1, v10
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_and_b32_e32 v11, 1, v11
	v_add3_u32 v13, v17, v13, 0x7fff
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_add3_u32 v11, v16, v11, 0x7fff
	v_and_b32_e32 v13, 0xffff0000, v13
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_and_b32_e32 v16, 0xffff0000, v11
	v_cmp_gt_f32_e64 s0, |v16|, |v13|
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v11, |v13|, |v16|, s0
	v_mov_b32_dpp v17, v11 row_xmask:1 row_mask:0xf bank_mask:0xf
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, v11, v17
	v_cndmask_b32_e64 v11, v17, v11, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v17, v11 row_xmask:2 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e64 s0, v11, v17
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v11, v17, v11, s0
	v_mov_b32_dpp v17, v11 row_xmask:4 row_mask:0xf bank_mask:0xf
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, v11, v17
	v_cndmask_b32_e64 v11, v17, v11, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v17, v11 row_xmask:8 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e64 s0, v11, v17
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v11, v17, v11, s0
	v_max_num_f32_e32 v11, v11, v11
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_max_num_f32_e32 v11, 0x38d1b717, v11
	v_mul_f32_e32 v11, 0x3b124925, v11
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
	v_and_b32_e32 v17, 0x7fffff, v11
	v_lshrrev_b32_e32 v11, 23, v11
	v_cmp_ne_u32_e64 s0, 0, v17
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_add_co_ci_u32_e64 v11, null, 0, v11, s0
	v_lshlrev_b32_e32 v17, 23, v11
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_sub_nc_u32_e32 v17, 0x7f000000, v17
	v_dual_mul_f32 v16, v16, v17 :: v_dual_mul_f32 v13, v13, v17
	s_delay_alu instid0(VALU_DEP_1)
	v_cvt_pk_fp8_f32 v18.l, v16, v13
	global_store_b16 v[8:9], v18, off offset:3584
	s_wait_xcnt 0x0
	s_and_saveexec_b32 s0, vcc_lo
	s_cbranch_execz .LBB0_39
; %bb.38:
	v_or_b32_e32 v12, 0x70, v1
	global_store_b8 v12, v11, s[2:3]
.LBB0_39:
	s_wait_xcnt 0x0
	s_or_b32 exec_lo, exec_lo, s0
	global_load_b32 v11, v[14:15], off offset:8192
	v_pk_mul_f32 v[4:5], v[6:7], v[4:5]
	s_wait_loadcnt 0x0
	v_mov_b16_e32 v12.l, v11.l
	v_and_b32_e32 v13, 0xffff0000, v11
	v_mov_b16_e32 v11.h, v10.h
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_lshlrev_b32_e32 v12, 16, v12
	v_pk_mul_f32 v[4:5], v[4:5], v[12:13]
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_mov_b16_e32 v10.l, v5.h
	v_mov_b16_e32 v11.l, v4.h
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_and_b32_e32 v10, 1, v10
	v_and_b32_e32 v11, 1, v11
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_add3_u32 v5, v5, v10, 0x7fff
	v_add3_u32 v4, v4, v11, 0x7fff
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_and_b32_e32 v10, 0xffff0000, v5
	v_and_b32_e32 v11, 0xffff0000, v4
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, |v11|, |v10|
	v_cndmask_b32_e64 v4, |v10|, |v11|, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v5, v4 row_xmask:1 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e64 s0, v4, v5
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v4, v5, v4, s0
	v_mov_b32_dpp v5, v4 row_xmask:2 row_mask:0xf bank_mask:0xf
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, v4, v5
	v_cndmask_b32_e64 v4, v5, v4, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v5, v4 row_xmask:4 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e64 s0, v4, v5
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v4, v5, v4, s0
	v_mov_b32_dpp v5, v4 row_xmask:8 row_mask:0xf bank_mask:0xf
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, v4, v5
	v_cndmask_b32_e64 v4, v5, v4, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_max_num_f32_e32 v4, v4, v4
	v_max_num_f32_e32 v4, 0x38d1b717, v4
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mul_f32_e32 v4, 0x3b124925, v4
	v_and_b32_e32 v5, 0x7fffff, v4
	v_lshrrev_b32_e32 v4, 23, v4
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_ne_u32_e64 s0, 0, v5
	v_add_co_ci_u32_e64 v5, null, 0, v4, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_lshlrev_b32_e32 v12, 23, v5
	v_sub_nc_u32_e32 v12, 0x7f000000, v12
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_dual_mov_b32 v4, 0 :: v_dual_mul_f32 v11, v11, v12
	v_mov_b16_e32 v13.l, v4.l
	v_mul_f32_e32 v10, v10, v12
	v_mov_b16_e32 v13.h, v4.l
	s_delay_alu instid0(VALU_DEP_2)
	v_cvt_pk_fp8_f32 v13.l, v11, v10
	global_store_b16 v[8:9], v13, off offset:4096
	s_wait_xcnt 0x0
	s_and_saveexec_b32 s0, vcc_lo
	s_cbranch_execz .LBB0_41
; %bb.40:
	v_or_b32_e32 v0, 0x800, v0
	s_delay_alu instid0(VALU_DEP_1)
	v_lshrrev_b32_e32 v0, 4, v0
	global_store_b8 v0, v5, s[2:3]
.LBB0_41:
	s_wait_xcnt 0x0
	s_or_b32 exec_lo, exec_lo, s0
	global_load_b32 v0, v[14:15], off offset:9216
	v_pk_mul_f32 v[2:3], v[6:7], v[2:3]
	s_wait_loadcnt 0x0
	v_mov_b16_e32 v5.l, v0.l
	v_and_b32_e32 v7, 0xffff0000, v0
	v_mov_b16_e32 v0.h, 0
	s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_lshlrev_b32_e32 v6, 16, v5
	v_mov_b16_e32 v5.h, v0.h
	s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3)
	v_pk_mul_f32 v[2:3], v[2:3], v[6:7]
	v_mov_b16_e32 v6.l, v4.l
	v_mov_b16_e32 v6.h, v4.l
	v_mov_b16_e32 v0.l, v3.h
	s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_mov_b16_e32 v5.l, v2.h
	v_and_b32_e32 v0, 1, v0
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_and_b32_e32 v5, 1, v5
	v_add3_u32 v0, v3, v0, 0x7fff
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
	v_add3_u32 v2, v2, v5, 0x7fff
	v_and_b32_e32 v3, 0xffff0000, v0
	s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_and_b32_e32 v2, 0xffff0000, v2
	v_cmp_gt_f32_e64 s0, |v2|, |v3|
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v0, |v3|, |v2|, s0
	v_mov_b32_dpp v5, v0 row_xmask:1 row_mask:0xf bank_mask:0xf
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, v0, v5
	v_cndmask_b32_e64 v0, v5, v0, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v5, v0 row_xmask:2 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e64 s0, v0, v5
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v0, v5, v0, s0
	v_mov_b32_dpp v5, v0 row_xmask:4 row_mask:0xf bank_mask:0xf
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cmp_gt_f32_e64 s0, v0, v5
	v_cndmask_b32_e64 v0, v5, v0, s0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_mov_b32_dpp v5, v0 row_xmask:8 row_mask:0xf bank_mask:0xf
	v_cmp_gt_f32_e64 s0, v0, v5
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_cndmask_b32_e64 v0, v5, v0, s0
	v_max_num_f32_e32 v0, v0, v0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_max_num_f32_e32 v0, 0x38d1b717, v0
	v_mul_f32_e32 v0, 0x3b124925, v0
	s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
	v_and_b32_e32 v5, 0x7fffff, v0
	v_lshrrev_b32_e32 v0, 23, v0
	v_cmp_ne_u32_e64 s0, 0, v5
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_add_co_ci_u32_e64 v0, null, 0, v0, s0
	v_lshlrev_b32_e32 v5, 23, v0
	s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
	v_sub_nc_u32_e32 v5, 0x7f000000, v5
	v_dual_mul_f32 v2, v2, v5 :: v_dual_mul_f32 v3, v3, v5
	s_delay_alu instid0(VALU_DEP_1)
	v_cvt_pk_fp8_f32 v6.l, v2, v3
	global_store_b16 v[8:9], v6, off offset:4608
	s_wait_xcnt 0x0
	s_and_saveexec_b32 s0, vcc_lo
	s_cbranch_execz .LBB0_43
; %bb.42:
	v_or_b32_e32 v1, 0x90, v1
	global_store_b8 v1, v0, s[2:3]
.LBB0_43:
	s_endpgm
.Lfunc_end0:
	.size	k_dsv41_draft_norm, .Lfunc_end0-k_dsv41_draft_norm
	.section	.rodata,"a",@progbits
	.p2align	6, 0x0
	.amdhsa_kernel k_dsv41_draft_norm
		.amdhsa_group_segment_fixed_size 32
		.amdhsa_private_segment_fixed_size 0
		.amdhsa_kernarg_size 40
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
		.amdhsa_next_free_vgpr 36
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
		.amdhsa_inst_pref_size ((instprefsize(.Lfunc_end0-k_dsv41_draft_norm)<<4)&4080)>>4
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
	.set .Lk_dsv41_draft_norm.num_vgpr, 36
	.set .Lk_dsv41_draft_norm.num_agpr, 0
	.set .Lk_dsv41_draft_norm.numbered_sgpr, 66
	.set .Lk_dsv41_draft_norm.num_named_barrier, 0
	.set .Lk_dsv41_draft_norm.private_seg_size, 0
	.set .Lk_dsv41_draft_norm.uses_vcc, 1
	.set .Lk_dsv41_draft_norm.uses_flat_scratch, 0
	.set .Lk_dsv41_draft_norm.has_dyn_sized_stack, 0
	.set .Lk_dsv41_draft_norm.has_recursion, 0
	.set .Lk_dsv41_draft_norm.has_indirect_call, 0
	.section	.AMDGPU.csdata,"",@progbits
; Kernel info:
; codeLenInByte = 6036
; TotalNumSgprs: 68
; NumVgprs: 36
; ScratchSize: 0
; MemoryBound: 0
; FloatMode: 240
; IeeeMode: 1
; LDSByteSize: 32 bytes/workgroup (compile time only)
; SGPRBlocks: 0
; VGPRBlocks: 2
; NumSGPRsForWavesPerEU: 68
; NumVGPRsForWavesPerEU: 36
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
        .size:           40
        .value_kind:     by_value
    .gfx1250_revision: B0
    .group_segment_fixed_size: 32
    .kernarg_segment_align: 8
    .kernarg_segment_size: 40
    .max_flat_workgroup_size: 256
    .name:           k_dsv41_draft_norm
    .private_segment_fixed_size: 0
    .sgpr_count:     68
    .sgpr_spill_count: 0
    .symbol:         k_dsv41_draft_norm.kd
    .uses_dynamic_stack: false
    .vgpr_count:     36
    .vgpr_spill_count: 0
    .wavefront_size: 32
amdhsa.target:   amdgcn-amd-amdhsa--gfx1250
amdhsa.version:
  - 1
  - 2
...

	.end_amdgpu_metadata
