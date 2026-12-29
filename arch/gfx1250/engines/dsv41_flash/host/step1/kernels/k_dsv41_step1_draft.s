// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
//
// Decode step (draft part) for gfx1250, 4 ranks, rank RANK (0 to 3), 6 rows, FP4 KV cache
// Kernel arguments 76 B, fixed LDS 0 B, scratch 0 B a lane.
// Launch: 256 groups x 512 threads, clusters of 16 groups, 315,920 B of dynamic LDS.
// Assemble: make -C .. (one object per rank, -Wa,-defsym,RANK=0 to 3)
// A section mark without `entry:` or `tail:` is inside the layer loop; (2/7) is part 2 of 7.
// Labels are the code offsets of the first build. The offsets of s_prefetch_inst_pc_rel are plain distances: after a change of
// the code size, check that the farthest prefetch still ends inside the loaded image.
//
// Arguments:
//   +0   recv0  receive buffer of rank 0
//   +8   recv1
//   +16  recv2
//   +24  recv3
//   +32  cnt    step counters, zero before every launch
//   +40  scale  attention scale (float)
//   +48  fp     table of pointers
//   +56  tp     table of the head / sampling part
//   +64  lo     first layer
//   +68  hi     end layer
//   +72  rot    rotation of the group numbers

    .amdgcn_target "amdgcn-amd-amdhsa--gfx1250"
    .globl step1_weights_16x16
    .hidden step1_weights_16x16
    .set step1_weights_16x16, 1
    .amdhsa_code_object_version 6
    .text
    .globl body_0
    .p2align 8
    .type body_0,@function
body_0:

// ==== draft context: projection, norm and KV rows ====
    s_mov_b64 s[64:65], 0
    v_nop
    global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    v_lshrrev_b32_e32 v199, 5, v0
    v_readfirstlane_b32 s101, v199
    s_cmp_lg_u32 s101, 0
    s_cbranch_scc1 .L_00070
    v_mov_b32_e32 v1, 0
    v_mov_b32_e32 v2, 0x4d200
    s_mov_b32 m0, 0x80002
    v_mov_b32_e32 v3, 0x4d204
    v_mov_b32_e32 v4, 0x451e0
    s_barrier_init m0
    s_mov_b32 m0, 0x90001
    s_barrier_init m0
    ds_store_b32 v2, v1
    ds_store_b32 v3, v1
    ds_store_b32 v4, v1
.L_00070:
    s_load_b128 s[36:39], s[0:1], 0x30 nv
    s_wait_dscnt 0x0
    s_barrier_signal -1
    s_cmp_gt_i32 s101, 7
    v_mov_b32_e32 v1, 0
    s_cselect_b32 s8, -1, 0
    s_cmp_lt_i32 s101, 8
    s_getreg_b32 s5, hwreg(HW_REG_IB_STS2, 6, 4)
    s_cselect_b32 s2, -1, 0
    v_writelane_b32 v255, s2, 0
    s_and_b32 s2, s2, exec_lo
    s_cselect_b32 m0, 2, 1
    s_and_b32 s4, ttmp6, 15
    s_barrier_wait 0xffff
    s_barrier_join m0
    s_wait_kmcnt 0x0
    s_load_b64 s[2:3], s[36:37], 0x1d0 nv
    s_wait_kmcnt 0x0
    v_writelane_b32 v255, s2, 1
    global_load_b32 v2, v1, s[2:3] scope:SCOPE_DEV
    v_mov_b32_e32 v1, v0
    v_cmp_gt_i32_e32 vcc_lo, 0x100, v1
    v_writelane_b32 v255, s3, 2
    s_clause 0x2
    s_load_b32 s2, s[0:1], 0x48 nv
    s_load_b64 s[62:63], s[0:1], 0x20 nv
    s_load_b256 s[24:31], s[0:1], 0x0 nv
    s_bfe_u32 s3, ttmp6, 0x4000c
    s_add_co_i32 s3, s3, 1
    s_mul_i32 s3, ttmp9, s3
    s_add_co_i32 s4, s4, s3
    s_wait_loadcnt 0x0
    v_readfirstlane_b32 s98, v2
    s_add_co_i32 s3, s98, 1
    s_cmp_eq_u32 s5, 0
    v_writelane_b32 v255, s3, 3
    s_cselect_b32 s3, ttmp9, s4
    s_wait_kmcnt 0x0
    s_lshl4_add_u32 s2, s2, s3
    s_and_b32 s3, s3, 15
    s_and_b32 s2, s2, 0xf0
    s_or_b32 s69, s2, s3
    s_and_b32 s2, s98, 0xffffe
    s_cselect_b32 s3, 0, -1
    s_mov_b32 s2, s69
    s_and_b32 s3, s3, vcc_lo
    s_and_saveexec_b32 s9, s3
    s_cbranch_execz .L_00380
    v_lshl_add_u32 v1, s2, 8, v1
    v_readlane_b32 s2, v255, 3
    s_mov_b32 s5, 0
    s_mov_b32 s6, s5
    v_add_nc_u32_e32 v2, 0x10000, v1
    v_min_i32_e32 v6, 0xbffff, v1
    s_bitcmp1_b32 s2, 0
    v_add_nc_u32_e32 v10, 0x20000, v1
    v_add_nc_u32_e32 v11, 0x30000, v1
    v_min_i32_e32 v8, 0xbffff, v2
    v_ashrrev_i32_e32 v7, 31, v6
    s_cselect_b32 s4, 0xc00000, 0
    v_add_nc_u32_e32 v13, 0x40000, v1
    v_add_nc_u32_e32 v15, 0x50000, v1
    v_ashrrev_i32_e32 v9, 31, v8
.if RANK == 0
    s_add_nc_u64 s[2:3], s[4:5], s[24:25]
.endif
.if RANK == 1
    s_add_nc_u64 s[2:3], s[4:5], s[26:27]
.endif
.if RANK == 2
    s_add_nc_u64 s[2:3], s[4:5], s[28:29]
.endif
.if RANK == 3
    s_add_nc_u64 s[2:3], s[4:5], s[30:31]
.endif
    v_add_nc_u32_e32 v16, 0x60000, v1
    s_mov_b32 s7, s5
    s_mov_b32 s4, s5
    v_min_i32_e32 v10, 0xbffff, v10
    v_lshl_add_u64 v[6:7], v[6:7], 4, s[2:3]
    v_min_i32_e32 v12, 0xbffff, v11
    v_mov_b64_e32 v[2:3], s[4:5]
    v_mov_b64_e32 v[4:5], s[6:7]
    v_min_i32_e32 v14, 0xbffff, v13
    global_store_b128 v[6:7], v[2:5], off scope:SCOPE_SYS
    v_min_i32_e32 v6, 0xbffff, v15
    v_lshl_add_u64 v[8:9], v[8:9], 4, s[2:3]
    global_store_b128 v[8:9], v[2:5], off scope:SCOPE_SYS
    v_min_i32_e32 v8, 0xbffff, v16
    v_ashrrev_i32_e32 v11, 31, v10
    v_ashrrev_i32_e32 v13, 31, v12
    v_ashrrev_i32_e32 v15, 31, v14
    v_ashrrev_i32_e32 v7, 31, v6
    v_ashrrev_i32_e32 v9, 31, v8
    v_lshl_add_u64 v[10:11], v[10:11], 4, s[2:3]
    global_store_b128 v[10:11], v[2:5], off scope:SCOPE_SYS
    v_lshl_add_u64 v[12:13], v[12:13], 4, s[2:3]
    global_store_b128 v[12:13], v[2:5], off scope:SCOPE_SYS
    v_lshl_add_u64 v[14:15], v[14:15], 4, s[2:3]
    v_lshl_add_u64 v[6:7], v[6:7], 4, s[2:3]
    global_store_b128 v[14:15], v[2:5], off scope:SCOPE_SYS
    global_store_b128 v[6:7], v[2:5], off scope:SCOPE_SYS
    v_add_nc_u32_e32 v6, 0x70000, v1
    v_lshl_add_u64 v[8:9], v[8:9], 4, s[2:3]
    v_add_nc_u32_e32 v7, 0x80000, v1
    global_store_b128 v[8:9], v[2:5], off scope:SCOPE_SYS
    v_add_nc_u32_e32 v9, 0x90000, v1
    v_add_nc_u32_e32 v11, 0xa0000, v1
    v_add_nc_u32_e32 v1, 0xb0000, v1
    v_min_i32_e32 v6, 0xbffff, v6
    v_min_i32_e32 v8, 0xbffff, v7
    v_min_i32_e32 v10, 0xbffff, v9
    v_min_i32_e32 v12, 0xbffff, v11
    v_min_i32_e32 v14, 0xbffff, v1
    v_ashrrev_i32_e32 v7, 31, v6
    v_ashrrev_i32_e32 v9, 31, v8
    v_ashrrev_i32_e32 v11, 31, v10
    v_ashrrev_i32_e32 v13, 31, v12
    v_ashrrev_i32_e32 v15, 31, v14
    v_lshl_add_u64 v[6:7], v[6:7], 4, s[2:3]
    global_store_b128 v[6:7], v[2:5], off scope:SCOPE_SYS
    v_lshl_add_u64 v[8:9], v[8:9], 4, s[2:3]
    global_store_b128 v[8:9], v[2:5], off scope:SCOPE_SYS
    v_lshl_add_u64 v[10:11], v[10:11], 4, s[2:3]
    global_store_b128 v[10:11], v[2:5], off scope:SCOPE_SYS
    v_lshl_add_u64 v[12:13], v[12:13], 4, s[2:3]
    global_store_b128 v[12:13], v[2:5], off scope:SCOPE_SYS
    v_lshl_add_u64 v[14:15], v[14:15], 4, s[2:3]
    global_store_b128 v[14:15], v[2:5], off scope:SCOPE_SYS
    s_wait_storecnt 0x0
.L_00380:
    s_or_b32 exec_lo, exec_lo, s9
    s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 24, 1), 1
    s_and_b32 s2, s8, exec_lo
    s_cselect_b32 s2, 1, 0
    s_cmp_lg_u32 s2, 1
    s_add_nc_u64 s[2:3], s[36:37], 0x138
    v_writelane_b32 v255, s2, 4
    v_writelane_b32 v255, s3, 5
    s_cbranch_scc1 .L_003bc
    s_mov_b32 s2, 0
    s_branch .L_003c0
.L_003bc:
    s_mov_b32 s2, -1
.L_003c0:
    s_and_b32 s2, s2, exec_lo
    s_cselect_b32 s2, 1, 0
    s_cmp_lg_u32 s2, 1
    s_cbranch_scc1 .L_01190
    v_mov_b32_e32 v6, v0
    s_mov_b32 s8, s69
    s_load_b64 s[4:5], s[36:37], 0x138 nv
    v_mov_b32_e32 v1, 0
    s_get_pc_i64 s[2:3]
    s_mov_b32 s7, 0
    s_mov_b64 s[10:11], 0xffffffffffffff80
    v_ashrrev_i32_e32 v7, 31, v6
    s_wait_kmcnt 0x0
    global_load_b64 v[2:3], v1, s[4:5] offset:131032
    s_wait_loadcnt 0x0
    v_readfirstlane_b32 s4, v2
    v_readfirstlane_b32 s5, v3
    s_sub_nc_u64 s[4:5], s[4:5], s[2:3]
    s_ashr_i32 s6, s5, 31
    s_lshr_b32 s6, s6, 25
    s_add_nc_u64 s[6:7], s[4:5], s[6:7]
    s_and_b64 s[10:11], s[6:7], s[10:11]
    s_ashr_i64 s[6:7], s[6:7], 7
    s_cmp_lg_u64 s[4:5], s[10:11]
    s_cselect_b32 s4, -1, 0
    s_cmp_lt_i32 s5, 0
    s_cselect_b32 s5, -1, 0
    s_and_b32 s4, s5, s4
    s_and_b32 s4, s4, exec_lo
    s_cselect_b64 s[4:5], 1, 0
    s_ashr_i32 s9, s8, 31
    s_sub_nc_u64 s[4:5], s[6:7], s[4:5]
    v_max_i64 v[2:3], s[4:5], 0
    s_lshl_b64 s[4:5], s[8:9], 8
    v_min_i64 v[4:5], 0x400, v[2:3]
    v_add_nc_u64_e32 v[2:3], s[4:5], v[6:7]
    s_mov_b32 s4, exec_lo
    v_cmpx_lt_i64_e32 v[2:3], v[4:5]
    s_cbranch_execz .L_00490
    v_lshlrev_b64_e32 v[2:3], 7, v[2:3]
    v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    global_prefetch_b8 v[2:3], off
.L_00490:
    s_or_b32 exec_lo, exec_lo, s4
    s_cmp_lg_u32 s8, 0xa0
    s_cbranch_scc1 .L_0090c
    v_mov_b32_e32 v1, 0
    s_mov_b32 s14, exec_lo
    global_load_b64 v[2:3], v1, s[38:39] offset:80
    s_wait_loadcnt 0x0
    v_readfirstlane_b32 s5, v3
    v_readfirstlane_b32 s4, v2
    v_cmpx_gt_i32_e32 5, v6
    s_cbranch_execz .L_008b4
    v_mul_hi_i32 v2, 0x66666667, v6
    v_cmp_gt_i32_e32 vcc_lo, 0, v6
    v_lshrrev_b32_e32 v3, 31, v2
    v_ashrrev_i32_e32 v2, 1, v2
    v_add_nc_u32_e32 v2, v2, v3
    v_lshl_add_u32 v10, v2, 2, v2
    v_cmp_ne_u32_e64 s2, v6, v10
    v_sub_nc_u32_e32 v10, v6, v10
    s_and_b32 vcc_lo, vcc_lo, s2
    v_add_nc_u32_e32 v10, 1, v10
    v_subrev_co_ci_u32_e64 v11, null, 0, v2, vcc_lo
    global_load_b32 v2, v11, s[4:5] scale_offset
    s_clause 0x1
    s_load_b64 s[2:3], s[36:37], 0x240 nv
    s_load_b128 s[4:7], s[36:37], 0x170 nv
    v_mul_lo_u32 v12, v11, 6
    s_wait_loadcnt 0x0
    v_add_nc_u32_e32 v8, v2, v12
    s_wait_kmcnt 0x0
    global_load_b128 v[2:5], v1, s[2:3]
    global_load_b64 v[8:9], v8, s[6:7] scale_offset
    global_load_b32 v1, v11, s[2:3] offset:32 scale_offset
    global_load_b32 v14, v12, s[4:5] scale_offset
    s_clause 0x1
    s_load_b64 s[2:3], s[36:37], 0x1e8 nv
    s_load_b128 s[4:7], s[36:37], 0x1d8 nv
    v_ashrrev_i32_e32 v11, 31, v10
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[12:13], v[6:7], 3, s[2:3]
    s_mov_b32 s3, 0
    s_mov_b32 s2, exec_lo
    s_wait_loadcnt 0x3
    v_readfirstlane_b32 s10, v4
    s_wait_loadcnt 0x2
    v_add_nc_u64_e32 v[10:11], v[8:9], v[10:11]
    s_ashr_i32 s11, s10, 31
    v_or_b32_e32 v4, s11, v11
    global_store_b64 v[12:13], v[10:11], off
    v_cmpx_ne_u32_e32 0, v4
    s_xor_b32 s15, exec_lo, s2
    s_cbranch_execz .L_007d4
    s_ashr_i32 s12, s11, 31
    s_mov_b64 s[46:47], s[30:31]
    s_mov_b32 s13, s12
    s_mov_b64 s[44:45], s[28:29]
    s_add_nc_u64 s[16:17], s[10:11], s[12:13]
    s_mov_b64 s[42:43], s[26:27]
    s_xor_b64 s[12:13], s[16:17], s[12:13]
    s_mov_b64 s[40:41], s[24:25]
    s_cvt_f32_u32 s2, s12
    s_cvt_f32_u32 s11, s13
    s_sub_nc_u64 s[18:19], 0, s[12:13]
    v_ashrrev_i32_e32 v12, 31, v11
    v_mov_b32_e32 v17, 0
    s_fmac_f32 s2, s11, 0x4f800000
    s_mov_b64 s[26:27], s[42:43]
    s_mov_b64 s[28:29], s[44:45]
    v_mov_b32_e32 v13, v12
    v_s_rcp_f32 s2, s2
    v_mov_b32_e32 v19, v17
    v_mov_b32_e32 v25, v17
    s_mov_b64 s[30:31], s[46:47]
    v_add_nc_u64_e32 v[10:11], v[10:11], v[12:13]
    s_mul_f32 s2, s2, 0x5f7ffffc
    v_xor_b32_e32 v18, v10, v12
    v_xor_b32_e32 v16, v11, v12
    s_mul_f32 s11, s2, 0x2f800000
    s_trunc_f32 s11, s11
    s_fmac_f32 s2, s11, 0xcf800000
    s_cvt_u32_f32 s17, s11
    s_cvt_u32_f32 s16, s2
    s_mul_u64 s[20:21], s[18:19], s[16:17]
    s_mul_hi_u32 s23, s16, s21
    s_mul_i32 s22, s16, s21
    s_mul_hi_u32 s2, s16, s20
    s_mul_i32 s24, s17, s20
    s_add_nc_u64 s[22:23], s[2:3], s[22:23]
    s_mul_hi_u32 s11, s17, s20
    s_mul_hi_u32 s25, s17, s21
    s_add_co_u32 s2, s22, s24
    s_add_co_ci_u32 s2, s23, s11
    s_mul_i32 s20, s17, s21
    s_add_co_ci_u32 s21, s25, 0
    s_mov_b64 s[24:25], s[40:41]
    s_add_nc_u64 s[20:21], s[2:3], s[20:21]
    s_add_co_u32 s16, s16, s20
    s_add_co_ci_u32 s17, s17, s21
    s_mul_u64 s[18:19], s[18:19], s[16:17]
    s_mul_hi_u32 s21, s16, s19
    s_mul_i32 s20, s16, s19
    s_mul_hi_u32 s2, s16, s18
    s_mul_i32 s22, s17, s18
    s_add_nc_u64 s[20:21], s[2:3], s[20:21]
    s_mul_hi_u32 s11, s17, s18
    s_mul_hi_u32 s23, s17, s19
    s_add_co_u32 s2, s20, s22
    s_add_co_ci_u32 s2, s21, s11
    s_mul_i32 s18, s17, s19
    s_add_co_ci_u32 s19, s23, 0
    s_add_nc_u64 s[18:19], s[2:3], s[18:19]
    s_add_co_u32 s16, s16, s18
    s_add_co_ci_u32 s17, s17, s19
    s_mov_b64 s[18:19], lit64(0xffffffff)
    s_mov_b32 s2, s17
    s_and_b64 s[18:19], s[16:17], s[18:19]
    v_mul_u64_e32 v[10:11], s[2:3], v[18:19]
    v_mul_u64_e32 v[20:21], s[18:19], v[16:17]
    v_mul_u64_e32 v[22:23], s[2:3], v[16:17]
    v_mul_hi_u32 v24, v18, s16
    v_add_nc_u64_e32 v[10:11], v[24:25], v[10:11]
    v_add_co_u32 v4, vcc_lo, v10, v20
    v_add_co_ci_u32_e32 v24, vcc_lo, v11, v21, vcc_lo
    v_add_co_ci_u32_e64 v23, null, 0, v23, vcc_lo
    v_add_nc_u64_e32 v[10:11], v[24:25], v[22:23]
    v_mul_u64_e32 v[10:11], s[12:13], v[10:11]
    v_sub_nc_u32_e32 v4, v16, v11
    v_sub_co_u32 v10, vcc_lo, v18, v10
    v_sub_co_ci_u32_e64 v11, null, v16, v11, vcc_lo
    v_subrev_co_ci_u32_e64 v4, null, s13, v4, vcc_lo
    v_sub_co_u32 v15, vcc_lo, v10, s12
    v_cmp_le_u32_e64 s2, s12, v10
    v_subrev_co_ci_u32_e64 v16, null, 0, v4, vcc_lo
    v_subrev_co_ci_u32_e64 v4, null, s13, v4, vcc_lo
    v_cndmask_b32_e64 v17, 0, -1, s2
    v_cmp_le_u32_e64 s2, s12, v15
    v_cmp_le_u32_e32 vcc_lo, s13, v11
    v_cndmask_b32_e64 v18, 0, -1, s2
    v_cmp_le_u32_e64 s2, s13, v16
    v_cndmask_b32_e64 v20, 0, -1, vcc_lo
    v_cmp_eq_u32_e32 vcc_lo, s13, v16
    v_cndmask_b32_e64 v19, 0, -1, s2
    v_cmp_eq_u32_e64 s2, s13, v11
    v_cndmask_b32_e32 v18, v19, v18, vcc_lo
    v_sub_co_u32 v19, vcc_lo, v15, s12
    v_subrev_co_ci_u32_e64 v4, null, 0, v4, vcc_lo
    v_cmp_ne_u32_e32 vcc_lo, 0, v18
    v_cndmask_b32_e64 v17, v20, v17, s2
    v_cndmask_b32_e32 v4, v16, v4, vcc_lo
    v_cndmask_b32_e32 v15, v15, v19, vcc_lo
    v_cmp_ne_u32_e32 vcc_lo, 0, v17
    v_cndmask_b32_e32 v4, v11, v4, vcc_lo
    v_cndmask_b32_e32 v10, v10, v15, vcc_lo
    v_xor_b32_e32 v11, v4, v12
    v_xor_b32_e32 v10, v10, v12
    v_sub_nc_u64_e32 v[12:13], v[10:11], v[12:13]
.L_007d4:
    s_and_not1_saveexec_b32 s2, s15
    s_cbranch_execz .L_00838
    v_cvt_f32_u32_e32 v4, s10
    s_sub_co_i32 s3, 0, s10
    v_rcp_iflag_f32_e32 v4, v4
    v_nop
    v_mul_f32_e32 v4, 0x4f7ffffe, v4
    v_cvt_u32_f32_e32 v4, v4
    v_mul_lo_u32 v11, s3, v4
    v_mul_hi_u32 v11, v4, v11
    v_add_nc_u32_e32 v4, v4, v11
    v_mul_hi_u32 v4, v10, v4
    v_mul_lo_u32 v4, v4, s10
    v_sub_nc_u32_e32 v4, v10, v4
    v_subrev_nc_u32_e32 v10, s10, v4
    v_cmp_le_u32_e32 vcc_lo, s10, v4
    v_cndmask_b32_e32 v4, v4, v10, vcc_lo
    v_subrev_nc_u32_e32 v10, s10, v4
    v_cmp_le_u32_e32 vcc_lo, s10, v4
    v_cndmask_b32_e32 v12, v4, v10, vcc_lo
.L_00838:
    s_or_b32 exec_lo, exec_lo, s2
    s_wait_loadcnt 0x0
    v_or_b32_e32 v4, v14, v1
    v_cmp_lt_i32_e32 vcc_lo, v1, v5
    v_lshl_add_u64 v[10:11], v[6:7], 4, s[4:5]
    v_cmp_lt_i32_e64 s2, -1, v4
    v_mov_b32_e32 v4, 0
    s_and_b32 vcc_lo, vcc_lo, s2
    v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    v_mul_lo_u32 v5, v1, v3
    v_ashrrev_i32_e32 v3, 31, v2
    v_sub_nc_u64_e32 v[2:3], v[8:9], v[2:3]
    v_add_nc_u64_e32 v[2:3], 1, v[2:3]
    v_max_i64 v[2:3], v[2:3], 0
    v_add_nc_u32_e32 v3, v5, v12
    v_cndmask_b32_e32 v12, -1, v3, vcc_lo
    v_sub_nc_u32_e32 v1, v8, v2
    v_lshl_add_u64 v[8:9], v[6:7], 2, s[6:7]
    v_add_nc_u32_e32 v1, 6, v1
    v_cndmask_b32_e32 v3, 0, v1, vcc_lo
    global_store_b32 v[8:9], v12, off
    global_store_b128 v[10:11], v[2:5], off
.L_008b4:
    s_or_b32 exec_lo, exec_lo, s14
    s_wait_storecnt 0x0
    s_wait_storecnt 0x0
    s_barrier_signal 2
    s_mov_b32 s2, exec_lo
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 0, v6
    s_cbranch_execz .L_00908
    s_mov_b32 s3, exec_lo
    v_mbcnt_lo_u32_b32 v1, s3, 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v1
    s_and_b32 s4, exec_lo, vcc_lo
    s_mov_b32 exec_lo, s4
    s_cbranch_execz .L_00908
    s_bcnt1_i32_b32 s3, s3
    v_mov_b32_e32 v1, 0
    v_mov_b32_e32 v2, s3
    global_atomic_add_u32 v1, v2, s[62:63] offset:22432 scope:SCOPE_DEV
.L_00908:
    s_or_b32 exec_lo, exec_lo, s2
.L_0090c:
    s_cmp_gt_i32 s8, 0x9f
    s_cbranch_scc1 .L_010b0
    v_mov_b32_e32 v2, 0
    v_mov_b32_e32 v1, v0
    v_ashrrev_i32_e32 v4, 31, v1
    v_cmp_gt_i32_e32 vcc_lo, 0, v1
    global_load_b64 v[2:3], v2, s[38:39] offset:88
    s_load_b128 s[4:7], s[36:37], 0x218 nv
    s_lshl_b32 s11, s8, 5
    v_lshrrev_b32_e32 v4, 27, v4
    s_mov_b32 s10, exec_lo
    v_add_nc_u32_e32 v4, v1, v4
    v_and_b32_e32 v5, 0xffffffe0, v4
    v_ashrrev_i32_e32 v4, 5, v4
    v_cmp_ne_u32_e64 s2, v1, v5
    v_sub_nc_u32_e32 v5, v1, v5
    s_and_b32 vcc_lo, vcc_lo, s2
    v_subrev_co_ci_u32_e64 v4, null, 0, v4, vcc_lo
    v_min_i32_e32 v7, 4, v4
    v_cmp_gt_i32_e32 vcc_lo, 0, v4
    v_mul_hi_i32 v8, 0x66666667, v7
    v_lshrrev_b32_e32 v9, 31, v8
    v_ashrrev_i32_e32 v8, 1, v8
    v_add_nc_u32_e32 v8, v8, v9
    v_lshl_add_u32 v9, v8, 2, v8
    v_cmp_ne_u32_e64 s2, v7, v9
    v_sub_nc_u32_e32 v10, v7, v9
    s_and_b32 vcc_lo, vcc_lo, s2
    v_subrev_co_ci_u32_e64 v8, null, 0, v8, vcc_lo
    v_cmp_eq_u32_e32 vcc_lo, 0, v10
    s_wait_loadcnt 0x0
    v_readfirstlane_b32 s3, v3
    v_readfirstlane_b32 s2, v2
    v_add_nc_u32_e32 v2, s11, v5
    global_load_b32 v3, v8, s[2:3] scale_offset
    s_load_b64 s[2:3], s[36:37], 0x6be0 nv
    s_wait_loadcnt 0x0
    s_wait_kmcnt 0x0
    v_mad_nc_i64_i32 v[8:9], 0x2800, v3, s[4:5]
    v_ashrrev_i32_e32 v3, 31, v2
    s_load_b64 s[4:5], s[36:37], 0x88 nv
    v_lshlrev_b64_e32 v[10:11], 1, v[2:3]
    v_cndmask_b32_e32 v9, s7, v9, vcc_lo
    v_cndmask_b32_e32 v8, s6, v8, vcc_lo
    v_add_nc_u64_e32 v[8:9], v[8:9], v[10:11]
    global_load_u16 v3, v[8:9], off
    global_load_u16 v9, v2, s[2:3] scale_offset
    s_mov_b32 s2, 0x76543210
    s_wait_loadcnt 0x1
    v_fma_mix_f32_bf16 v8, v3, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    v_fma_mix_f32_bf16 v10, v3, 0, 0 op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v8, v3, 0, v8 op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v11, v3, 0, v10 op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v10, v3, 1.0, v10 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    v_fma_mix_f32_bf16 v8, v3, 0, v8 op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v12, v3, 0, v11 op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v10, v3, 0, v10 op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v11, v3, 1.0, v11 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    v_fma_mixlo_bf16 v15, v3, 0, v8 op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v8, v3, 1.0, v12 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    v_fma_mixlo_bf16 v14, v3, 0, v10 op_sel_hi:[1,0,0]
    v_fma_mixlo_bf16 v3, v3, 0, v11 op_sel_hi:[1,0,0]
    v_cvt_pk_bf16_f32 v13, v8, s0
    v_fma_mix_f32_bf16 v8, v14, 0, v15 op_sel_hi:[1,0,1]
    v_mov_b16_e32 v10.l, v13.l
    v_fma_mix_f32_bf16 v8, v3, 0, v8 op_sel_hi:[1,0,0]
    v_fma_mixlo_bf16 v8, v10, 0, v8 op_sel_hi:[1,0,0]
    s_wait_loadcnt 0x0
    v_pk_mul_bf16 v9, v9, v8
    v_lshlrev_b32_e32 v9, 16, v9
    v_and_b32_e32 v10, 0x7fffffff, v9
    v_mov_b32_dpp v11, v9 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v12, v9 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_permlanex16_b32 v10, v10, s2, 0xfedcba98
    v_maximum_f32 v10, |v9|, v10
    v_maximum_f32_e64_dpp v10, v10, v10 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_maximum_f32_e64_dpp v10, v10, v10 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_maximum_f32_e64_dpp v16, v10, v10 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v10, v9 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v17, v16 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_cmpx_gt_i32_e32 0xa0, v1
    s_cbranch_execz .L_00e40
    v_bfe_i32 v18, v5, 0, 8
    v_maximum3_f32 v20, v16, v17, 0x2edbe6ff
    v_mov_b16_e32 v22.l, v3.l
    v_lshl_add_u32 v24, v7, 7, v5
    v_mov_b16_e32 v17.l, v15.l
    v_lshrrev_b16 v3.h, 12, v18.l op_sel:[0,0,1]
    v_div_scale_f32 v21, null, 0x43e00000, 0x43e00000, v20
    v_mov_b16_e32 v18.l, v14.l
    v_div_scale_f32 v27, s2, v20, 0x43e00000, v20
    v_cmp_gt_i32_e32 vcc_lo, 0, v5
    v_and_b16 v3.h, v3.h, 7 op_sel:[1,0,1]
    v_rcp_f32_e32 v23, v21
    v_lshlrev_b32_e32 v17, 16, v17
    s_clause 0x1
    s_load_b64 s[6:7], s[36:37], 0x290 nv
    s_load_b64 s[12:13], s[36:37], 0x108 nv
    v_mad_u32 v2, 0x1400, v7, v2
    v_add_nc_u16 v19.l, v5.l, v3.h op_sel:[0,1,0]
    v_mov_b16_e32 v3.h, v13.l
    v_lshlrev_b32_e32 v13, 16, v13
    v_fma_f32 v26, -v21, v23, 1.0
    v_bfe_i32 v16, v19, 0, 8
    v_and_b16 v8.h, 0xf8, v19.l op_sel:[0,0,1]
    v_fmac_f32_e32 v23, v26, v23
    v_ashrrev_i16 v25.l, 3, v16.l
    v_lshlrev_b32_e32 v16, 16, v18
    v_lshlrev_b32_e32 v18, 16, v22
    v_lshlrev_b32_e32 v22, 2, v24
    v_mul_f32_e32 v19, v27, v23
    v_bfe_i32 v25, v25, 0, 16
    v_lshl_add_u32 v24, v24, 1, 0x24400
    v_add3_u32 v22, 0, v22, 0x232e0
    ds_store_b16 v24, v15
    ds_store_b32 v22, v17
    v_lshlrev_b32_e32 v26, 3, v25
    v_sub_nc_u16 v15.l, v5.l, v8.h op_sel:[0,1,0]
    ds_store_b16 v24, v14 offset:64
    ds_store_b32 v22, v16 offset:128
    ds_store_b16 v24, v3 offset:128
    ds_store_b32 v22, v18 offset:256
    ds_store_b16_d16_hi v24, v3 offset:192
    v_cmp_ne_u32_e64 s3, v5, v26
    v_fma_f32 v26, -v21, v19, v27
    v_bfe_i32 v14, v15, 0, 8
    ds_store_b32 v22, v13 offset:384
    s_wait_dscnt 0x0
    s_and_b32 vcc_lo, vcc_lo, s3
    v_fmac_f32_e32 v19, v26, v23
    v_subrev_co_ci_u32_e64 v25, null, 0, v25, vcc_lo
    s_mov_b32 vcc_lo, s2
    v_and_b32_e32 v24, 3, v1
    v_fma_f32 v21, -v21, v19, v27
    v_lshl_add_u32 v15, v7, 2, v25
    v_lshlrev_b32_e32 v25, 3, v14
    v_lshl_add_u32 v14, v14, 2, s11
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[2:3], s[4:5], 0xc0000
    v_div_fmas_f32 v3, v21, v23, v19
    v_lshlrev_b32_e32 v26, 6, v15
    v_mad_u32 v14, 0x1400, v15, v14
    v_div_fixup_f32 v3, v3, 0x43e00000, v20
    v_add3_u32 v19, 0x24400, v25, v26
    v_ashrrev_i32_e32 v15, 31, v14
    ds_load_b64 v[20:21], v19
    v_and_b32_e32 v19, 0x7fffff, v3
    v_bfe_u32 v3, v3, 23, 8
    v_lshl_add_u64 v[22:23], v[14:15], 1, s[12:13]
    s_wait_dscnt 0x0
    global_store_b64 v[22:23], v[20:21], off scope:SCOPE_DEV
    global_store_b16 v2, v8, s[2:3] scale_offset scope:SCOPE_DEV
    v_cmp_ne_u32_e32 vcc_lo, 0, v19
    s_mov_b32 s2, exec_lo
    v_add_co_ci_u32_e64 v3, null, 0, v3, vcc_lo
    v_med3_u32 v14, v3, 1, 0xfe
    v_cmpx_eq_u32_e32 0, v24
    s_cbranch_execz .L_00de0
    s_load_b64 s[12:13], s[36:37], 0x288 nv
    v_lshlrev_b32_e32 v3, 23, v14
    v_mov_b16_e32 v19.h, 0
    s_mov_b32 s3, 0xc3e00000
    v_sub_nc_u32_e32 v15, 0x7f000000, v3
    v_ashrrev_i32_e32 v3, 31, v2
    v_mov_b16_e32 v19.l, v19.h
    v_mul_f32_e32 v9, v9, v15
    v_mul_f32_e32 v10, v10, v15
    v_mul_f32_e32 v11, v11, v15
    v_mul_f32_e32 v12, v12, v15
    v_maximumminimum_f32 v9, v9, s3, 0x43e00000
    v_maximumminimum_f32 v10, v10, s3, 0x43e00000
    v_maximumminimum_f32 v11, v11, s3, 0x43e00000
    v_maximumminimum_f32 v12, v12, s3, 0x43e00000
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[2:3], s[12:13], v[2:3]
    v_cvt_pk_fp8_f32 v19.l, v9, v10
    v_cvt_pk_fp8_f32 v19.h, v11, v12 op_sel:[0,0,1]
    global_store_b32 v[2:3], v19, off scope:SCOPE_DEV
.L_00de0:
    s_or_b32 exec_lo, exec_lo, s2
    s_mov_b32 s2, exec_lo
    v_cmpx_eq_u32_e32 0, v5
    s_cbranch_execz .L_00e08
    v_mad_u32 v2, 0xa0, v7, s8
    global_store_b32 v2, v14, s[6:7] scale_offset scope:SCOPE_DEV
.L_00e08:
    s_or_b32 exec_lo, exec_lo, s2
    v_fma_f32 v2, v17, v17, 0
    v_lshl_add_u32 v3, v1, 3, 0
    v_fma_mix_f32_bf16 v7, v8, v8, neg(0) op_sel_hi:[1,1,0]
    v_fmac_f32_e32 v2, v16, v16
    v_add_nc_u32_e32 v3, 0x2000, v3
    v_fmac_f32_e32 v2, v18, v18
    v_fmac_f32_e32 v2, v13, v13
    ds_store_2addr_b32 v3, v2, v7 offset1:1
.L_00e40:
    s_or_b32 exec_lo, exec_lo, s10
    v_cmp_gt_i32_e32 vcc_lo, 5, v4
    v_cmp_eq_u32_e64 s2, 0, v5
    s_wait_dscnt 0x0
    s_and_b32 s3, s2, vcc_lo
    s_and_saveexec_b32 s2, s3
    s_cbranch_execz .L_01060
    v_lshl_add_u32 v2, v4, 8, 0
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[6:7], s[4:5], 0x80000
    ds_load_b128 v[8:11], v2 offset:8192
    ds_load_b128 v[12:15], v2 offset:8208
    ds_load_b128 v[16:19], v2 offset:8224
    ds_load_b128 v[20:23], v2 offset:8240
    ds_load_b128 v[24:27], v2 offset:8256
    ds_load_b128 v[28:31], v2 offset:8272
    ds_load_b128 v[32:35], v2 offset:8288
    ds_load_b128 v[36:39], v2 offset:8304
    ds_load_b128 v[40:43], v2 offset:8320
    ds_load_b128 v[44:47], v2 offset:8336
    ds_load_b128 v[48:51], v2 offset:8352
    ds_load_b128 v[52:55], v2 offset:8368
    ds_load_b128 v[56:59], v2 offset:8384
    ds_load_b128 v[60:63], v2 offset:8400
    ds_load_b128 v[64:67], v2 offset:8416
    ds_load_b128 v[68:71], v2 offset:8432
    s_wait_dscnt 0xf
    v_pk_add_f32 v[2:3], v[8:9], 0 op_sel_hi:[1,0]
    s_lshl_b32 s3, s8, 8
    v_lshl_add_u32 v4, v4, 5, s3
    v_pk_add_f32 v[2:3], v[10:11], v[2:3]
    v_or_b32_e32 v4, 24, v4
    s_wait_dscnt 0xe
    v_pk_add_f32 v[2:3], v[12:13], v[2:3]
    v_pk_add_f32 v[2:3], v[14:15], v[2:3]
    s_wait_dscnt 0xd
    v_pk_add_f32 v[2:3], v[16:17], v[2:3]
    v_pk_add_f32 v[2:3], v[18:19], v[2:3]
    s_wait_dscnt 0xc
    v_pk_add_f32 v[2:3], v[20:21], v[2:3]
    v_pk_add_f32 v[2:3], v[22:23], v[2:3]
    s_wait_dscnt 0xb
    v_pk_add_f32 v[2:3], v[24:25], v[2:3]
    v_pk_add_f32 v[2:3], v[26:27], v[2:3]
    s_wait_dscnt 0xa
    v_pk_add_f32 v[2:3], v[28:29], v[2:3]
    v_pk_add_f32 v[2:3], v[30:31], v[2:3]
    s_wait_dscnt 0x9
    v_pk_add_f32 v[2:3], v[32:33], v[2:3]
    v_pk_add_f32 v[2:3], v[34:35], v[2:3]
    s_wait_dscnt 0x8
    v_pk_add_f32 v[2:3], v[36:37], v[2:3]
    v_pk_add_f32 v[2:3], v[38:39], v[2:3]
    s_wait_dscnt 0x7
    v_pk_add_f32 v[2:3], v[40:41], v[2:3]
    v_pk_add_f32 v[2:3], v[42:43], v[2:3]
    s_wait_dscnt 0x6
    v_pk_add_f32 v[2:3], v[44:45], v[2:3]
    v_pk_add_f32 v[2:3], v[46:47], v[2:3]
    s_wait_dscnt 0x5
    v_pk_add_f32 v[2:3], v[48:49], v[2:3]
    v_pk_add_f32 v[2:3], v[50:51], v[2:3]
    s_wait_dscnt 0x4
    v_pk_add_f32 v[2:3], v[52:53], v[2:3]
    v_pk_add_f32 v[2:3], v[54:55], v[2:3]
    s_wait_dscnt 0x3
    v_pk_add_f32 v[2:3], v[56:57], v[2:3]
    v_pk_add_f32 v[2:3], v[58:59], v[2:3]
    s_wait_dscnt 0x2
    v_pk_add_f32 v[2:3], v[60:61], v[2:3]
    v_pk_add_f32 v[2:3], v[62:63], v[2:3]
    s_wait_dscnt 0x1
    v_pk_add_f32 v[2:3], v[64:65], v[2:3]
    v_pk_add_f32 v[2:3], v[66:67], v[2:3]
    s_wait_dscnt 0x0
    v_pk_add_f32 v[2:3], v[68:69], v[2:3]
    v_pk_add_f32 v[2:3], v[70:71], v[2:3]
    s_clause 0x1
    global_store_b32 v4, v2, s[6:7] scale_offset scope:SCOPE_DEV
    global_store_b32 v4, v3, s[6:7] offset:4 scale_offset scope:SCOPE_DEV
.L_01060:
    s_or_b32 exec_lo, exec_lo, s2
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_mov_b32 s2, exec_lo
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 0, v1
    s_cbranch_execz .L_010ac
    s_lshl_b32 s3, s98, 10
    v_mov_b32_e32 v2, 0
    s_or_b32 s3, s3, 0x800002cb
    s_lshl_b64 s[6:7], s[8:9], 3
    v_mov_b32_e32 v3, s3
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[4:5], s[4:5], s[6:7]
    global_store_b64 v2, v[2:3], s[4:5] offset:974848 scope:SCOPE_SYS
.L_010ac:
    s_or_b32 exec_lo, exec_lo, s2
.L_010b0:
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    s_prefetch_inst_pc_rel 0x4000, null, 31
    s_prefetch_inst_pc_rel 0x5000, null, 31
    s_prefetch_inst_pc_rel 0x6000, null, 31
    s_prefetch_inst_pc_rel 0x7000, null, 31
    s_wait_storecnt 0x0
    s_wait_storecnt_dscnt 0x0
    s_barrier_signal 2
    s_wait_kmcnt 0x0
    s_mov_b32 s4, exec_lo
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 0, v6
    s_cbranch_execz .L_01184
    v_mov_b32_e32 v1, 0
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    global_load_b32 v2, v1, s[62:63] offset:22432 scope:SCOPE_DEV
    s_wait_loadcnt 0x0
    v_cmp_lt_i32_e32 vcc_lo, 0, v2
    s_cbranch_vccnz .L_01174
    s_mov_b64 s[2:3], 0
.L_01140:
    s_sleep 1
    global_load_b32 v2, v1, s[62:63] offset:22432 scope:SCOPE_DEV
    v_cmp_gt_u64_e64 s5, 0x8f0d17f, s[2:3]
    s_add_nc_u64 s[2:3], s[2:3], 1
    s_wait_loadcnt 0x0
    v_cmp_gt_i32_e32 vcc_lo, 1, v2
    s_and_b32 s5, s5, vcc_lo
    s_and_b32 vcc_lo, exec_lo, s5
    s_cbranch_vccnz .L_01140
.L_01174:
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
.L_01184:
    s_or_b32 exec_lo, exec_lo, s4
    s_barrier_signal 2
    s_barrier_wait 1
.L_01190:
    v_writelane_b32 v255, s24, 6
    s_load_b32 s66, s[0:1], 0x28 nv
    s_bitcmp1_b32 s98, 0
    v_mov_b32_e32 v195, 0
    s_cselect_b32 s64, 0xc00000, 0
    v_writelane_b32 v255, s25, 7
    s_lshl_b32 s100, s98, 10
    v_mov_b32_e32 v211, 1
    s_or_b32 s0, s100, 0x80000007
    v_mov_b32_e32 v212, 0x451e0
    v_writelane_b32 v255, s26, 8
    v_mov_b32_e32 v213, 0x4d204
    v_mov_b32_e32 v214, 0x4d200
    v_mov_b32_e32 v215, 0x121a0
    v_mov_b32_e32 v216, 0x3e760
    v_writelane_b32 v255, s27, 9
    v_mov_b32_e32 v217, 0x329cc
    v_mov_b32_e32 v218, 0x317f8
    v_mov_b32_e32 v219, 0x317fc
    v_mov_b32_e32 v220, 0x31800
    v_writelane_b32 v255, s28, 10
    s_barrier_signal -1
    s_mov_b32 s41, 0
    s_mov_b32 s70, 40
    v_writelane_b32 v255, s29, 11
    s_mov_b32 s104, 0xc3e00000
    s_mov_b32 vcc_hi, 0x76543210
    s_mov_b32 s68, 0xbfb8aa3b
    s_mov_b32 s60, 0x8080
    v_writelane_b32 v255, s30, 12
    s_mov_b32 s61, 0xc1200000
    s_mov_b32 s65, s41
    s_or_b32 s33, s100, 0x8000000b
    s_wait_kmcnt 0x0
    s_mov_b32 s67, s66
    v_writelane_b32 v255, s31, 13
    s_barrier_wait 0xffff
    v_writelane_b32 v255, s0, 14
    s_branch .L_012c8
.L_01298:
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
.L_012a8:
    s_or_b32 exec_lo, exec_lo, s2
    s_wait_storecnt 0x0
    s_barrier_signal 2
    s_mov_b32 s46, 43
    s_barrier_wait 1
.L_012bc:
    s_cmp_lg_u32 s46, 43
    s_mov_b32 s70, s46
    s_cbranch_scc0 .L_18778
.L_012c8:
    global_load_b64 v[2:3], v195, s[38:39] offset:96
    v_readfirstlane_b32 s35, v199
    s_mov_b32 s0, -1
    s_cmp_gt_i32 s35, 7
    s_cselect_b32 s34, -1, 0
    s_and_b32 vcc_lo, exec_lo, s34
    s_wait_loadcnt 0x0
    v_readfirstlane_b32 s73, v3
    v_readfirstlane_b32 s72, v2
    s_cbranch_vccz .L_01c0c
    s_cmp_lg_u32 s35, 8
    s_mov_b32 s0, s69
    s_cselect_b32 s1, -1, 0
    s_cmp_gt_i32 s0, 0x4f
    s_cselect_b32 s2, -1, 0
    s_ashr_i32 s3, s0, 31
    s_lshr_b32 s3, s3, 28
    s_add_co_i32 s3, s0, s3
    s_and_b32 s3, s3, -16
    s_sub_co_i32 s0, s0, s3
    s_cmp_gt_i32 s0, 3
    s_cselect_b32 s0, -1, 0
    s_or_b32 s0, s2, s0
    s_or_b32 s0, s0, s1
    s_and_b32 vcc_lo, exec_lo, s0
    s_cbranch_vccz .L_1655c
.L_0133c:
    s_mov_b32 s0, s69
    s_cmp_lt_i32 s0, 0xe0
    s_cselect_b32 s1, -1, 0
    s_lshl2_add_u32 s0, s0, 0xfffffc80
    s_cmp_gt_i32 s0, 4
    s_cselect_b32 s0, -1, 0
    s_or_b32 s0, s1, s0
    s_and_b32 vcc_lo, exec_lo, s0
    s_cbranch_vccnz .L_01b8c
    s_mov_b32 s71, s41
    v_mov_b32_e32 v1, v0
    s_mul_u64 s[0:1], s[70:71], 0x268
    s_mov_b32 s9, s69
    v_mov_b32_e32 v2, v0
    s_add_nc_u64 s[4:5], s[36:37], s[0:1]
    s_load_b64 s[2:3], s[36:37], 0x88 nv
    s_load_b64 s[6:7], s[4:5], 0x4b8 nv
    v_add_nc_u32_e32 v21, 0xffffff00, v2
    v_ashrrev_i32_e32 v3, 31, v2
    s_lshl_b32 s0, s70, 12
    s_lshl_b32 s8, s70, 4
    s_wait_kmcnt 0x0
    s_add_co_i32 s7, s9, 0xffffff20
    v_ashrrev_i32_e32 v1, 31, v21
    v_lshrrev_b32_e32 v3, 27, v3
    s_and_b32 s40, s0, 0x1000
    s_or_b32 s8, s8, s100
    s_cmp_gt_i32 s7, -1
    v_lshrrev_b32_e32 v1, 26, v1
    v_add_nc_u32_e32 v3, v2, v3
    v_cmp_gt_i32_e32 vcc_lo, 0, v21
    s_cselect_b32 s1, -1, 0
    s_lshl_b32 s11, s7, 2
    v_add_nc_u32_e32 v1, v21, v1
    v_and_b32_e32 v3, 0xffffffe0, v3
    s_cmp_lt_i32 s11, 5
    v_readfirstlane_b32 s9, v199
    s_cselect_b32 s10, -1, 0
    v_and_b32_e32 v4, 0xffffffc0, v1
    v_ashrrev_i32_e32 v5, 6, v1
    v_sub_nc_u32_e32 v1, v2, v3
    s_and_b32 s10, s1, s10
    v_cmp_ne_u32_e64 s0, v21, v4
    v_sub_nc_u32_e32 v18, v21, v4
    s_and_b32 vcc_lo, vcc_lo, s0
    v_lshlrev_b32_e32 v10, 3, v18
    v_subrev_co_ci_u32_e64 v2, null, 0, v5, vcc_lo
    s_and_b32 s0, s10, exec_lo
    s_cselect_b32 s0, 1, 0
    v_add_nc_u32_e32 v20, s11, v2
    s_cmp_lg_u32 s0, 1
    s_cbranch_scc1 .L_01574
    s_load_b128 s[12:15], s[36:37], 0x1e0 nv
    v_min_i32_e32 v4, 4, v20
    v_ashrrev_i32_e32 v5, 1, v10
    s_clause 0x1
    s_load_b64 s[0:1], s[4:5], 0x400 nv
    s_load_b128 s[16:19], s[4:5], 0x490 nv
    v_ashrrev_i32_e32 v11, 31, v10
    s_or_b32 s11, s8, 0x80000006
    v_add_nc_u32_e32 v5, 0xffffff20, v5
    v_max_i32_e32 v5, 0, v5
    v_lshlrev_b32_e32 v194, 1, v5
    s_wait_kmcnt 0x0
    s_clause 0x1
    global_load_b64 v[2:3], v4, s[14:15] scale_offset
    global_load_b32 v19, v4, s[12:13] scale_offset
    v_min_i32_e32 v4, 15, v1
    v_lshl_add_u64 v[6:7], v[10:11], 2, s[0:1]
    s_add_nc_u64 s[0:1], s[2:3], s[40:41]
    s_mov_b32 s12, exec_lo
    s_wait_loadcnt 0x1
    v_lshlrev_b64_e32 v[2:3], 6, v[2:3]
    v_add_nc_u64_e32 v[2:3], v[2:3], v[194:195]
    v_add_nc_u32_e32 v194, 40, v4
    v_add_nc_u64_e32 v[12:13], s[16:17], v[2:3]
    v_add_nc_u64_e32 v[14:15], s[18:19], v[2:3]
    s_clause 0x1
    global_load_b128 v[2:5], v[6:7], off
    global_load_b128 v[6:9], v[6:7], off offset:16
    global_load_b64 v[12:13], v[12:13], off
    global_load_b64 v[14:15], v[14:15], off
    global_load_b64 v[16:17], v194, s[0:1] offset:933888 scale_offset scope:SCOPE_SYS
    s_wait_loadcnt 0x0
    v_cmpx_ne_u32_e32 s11, v17
    s_cbranch_execz .L_0156c
    v_lshl_add_u64 v[16:17], v[194:195], 3, s[0:1]
    s_mov_b32 s1, 0
    s_mov_b32 s0, 0
    v_add_nc_u64_e32 v[16:17], 0xe4000, v[16:17]
.L_0152c:
    s_sleep 1
    global_load_b64 v[22:23], v[16:17], off scope:SCOPE_SYS
    s_add_co_i32 s13, s1, 1
    s_cmp_gt_u32 s1, 0x1fffffe
    s_cselect_b32 s1, -1, 0
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s11, v23
    s_or_b32 s1, s1, vcc_lo
    s_and_b32 s1, exec_lo, s1
    s_or_b32 s0, s1, s0
    s_mov_b32 s1, s13
    s_and_not1_b32 exec_lo, exec_lo, s0
    s_cbranch_execnz .L_0152c
.L_0156c:
    s_or_b32 exec_lo, exec_lo, s12
    s_branch .L_015a8
.L_01574:
    v_mov_b32_e32 v14, 0
    v_mov_b32_e32 v2, 0
    v_mov_b32_e32 v19, -1
    v_mov_b32_e32 v15, v14
    v_mov_b32_e32 v12, v14
    v_mov_b32_e32 v13, v14
    v_mov_b32_e32 v3, v2
    v_mov_b32_e32 v4, v2
    v_mov_b32_e32 v5, v2
    v_mov_b32_e32 v6, v2
    v_mov_b32_e32 v7, v2
    v_mov_b32_e32 v8, v2
    v_mov_b32_e32 v9, v2
.L_015a8:
    s_and_b32 s0, s10, exec_lo
    s_cselect_b32 s0, 1, 0
    s_wait_dscnt 0x0
    s_cmp_lg_u32 s0, 1
    s_cbranch_scc1 .L_01b8c
    v_cmp_gt_i32_e32 vcc_lo, 0x100, v21
    v_cmp_gt_i32_e64 s0, 5, v20
    s_and_b32 s0, vcc_lo, s0
    s_and_saveexec_b32 s10, s0
    s_cbranch_execz .L_01ab4
    s_clause 0x1
    s_load_b128 s[12:15], s[36:37], 0x318 nv
    s_load_b64 s[0:1], s[36:37], 0x338 nv
    v_mul_lo_u32 v11, 0x700, v20
    s_mul_u64 s[16:17], s[70:71], 0x180
    v_mov_b32_e32 v28, v6
    v_and_b32_e32 v27, 0xffff0000, v12
    v_lshlrev_b32_e32 v26, 16, v12
    v_mov_b32_e32 v29, v8
    v_mov_b32_e32 v8, v7
    v_and_b32_e32 v7, 0xffff0000, v15
    v_add3_u32 v16, v10, v11, 0x500
    v_cmp_lt_i32_e32 vcc_lo, 55, v18
    v_ashrrev_i32_e32 v17, 31, v16
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[14:15], s[14:15], s[16:17]
    v_lshl_add_u64 v[16:17], v[16:17], 1, s[12:13]
    global_load_b32 v11, v20, s[14:15] offset:192 scale_offset
    global_load_b128 v[22:25], v[16:17], off
    v_mov_b32_e32 v16, v2
    v_mov_b32_e32 v17, v4
    v_mov_b32_e32 v4, v3
    v_and_b32_e32 v3, 0xffff0000, v14
    v_lshlrev_b32_e32 v2, 16, v14
    s_wait_loadcnt 0x1
    v_mul_f32_e32 v11, 0x3b000000, v11
    s_wait_loadcnt 0x0
    v_lshlrev_b32_e32 v31, 16, v23
    v_add_f32_e32 v6, 0x1e3ce508, v11
    v_lshlrev_b32_e32 v30, 16, v22
    v_and_b32_e32 v23, 0xffff0000, v23
    v_and_b32_e32 v22, 0xffff0000, v22
    v_lshlrev_b32_e32 v33, 16, v25
    v_rsq_f32_e32 v12, v6
    v_lshlrev_b32_e32 v32, 16, v24
    v_and_b32_e32 v25, 0xffff0000, v25
    v_and_b32_e32 v24, 0xffff0000, v24
    v_lshlrev_b32_e32 v6, 16, v15
    v_pk_mul_f32 v[30:31], v[12:13], v[30:31] op_sel_hi:[0,1]
    v_pk_mul_f32 v[22:23], v[12:13], v[22:23] op_sel_hi:[0,1]
    v_pk_mul_f32 v[14:15], v[12:13], v[32:33] op_sel_hi:[0,1]
    v_pk_mul_f32 v[24:25], v[12:13], v[24:25] op_sel_hi:[0,1]
    v_pk_mul_f32 v[16:17], v[16:17], v[30:31]
    v_pk_mul_f32 v[4:5], v[4:5], v[22:23]
    v_pk_mul_f32 v[14:15], v[28:29], v[14:15]
    v_pk_mul_f32 v[8:9], v[8:9], v[24:25]
    v_and_b32_e32 v23, 0xffff0000, v13
    v_cvt_pk_bf16_f32 v11, v16, v17
    v_cvt_pk_bf16_f32 v30, v4, v5
    v_cvt_pk_bf16_f32 v31, v14, v15
    v_cvt_pk_bf16_f32 v32, v8, v9
    v_lshlrev_b32_e32 v22, 16, v13
    v_and_b32_e32 v5, 0xffff0000, v11
    v_lshlrev_b32_e32 v4, 16, v11
    v_and_b32_e32 v9, 0xffff0000, v30
    v_lshlrev_b32_e32 v8, 16, v30
    v_and_b32_e32 v13, 0xffff0000, v31
    v_lshlrev_b32_e32 v12, 16, v31
    v_and_b32_e32 v15, 0xffff0000, v32
    v_lshlrev_b32_e32 v14, 16, v32
    v_pk_mul_f32 v[24:25], v[26:27], v[4:5]
    v_pk_mul_f32 v[28:29], v[2:3], v[8:9] neg_lo:[0,1] neg_hi:[0,1]
    v_pk_mul_f32 v[2:3], v[2:3], v[4:5]
    v_pk_mul_f32 v[4:5], v[26:27], v[8:9]
    v_pk_mul_f32 v[8:9], v[22:23], v[12:13]
    v_pk_mul_f32 v[26:27], v[6:7], v[14:15] neg_lo:[0,1] neg_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[6:7], v[12:13]
    v_pk_mul_f32 v[12:13], v[22:23], v[14:15]
    v_pk_add_f32 v[14:15], v[24:25], v[28:29]
    v_pk_add_f32 v[2:3], v[2:3], v[4:5]
    v_pk_add_f32 v[4:5], v[8:9], v[26:27]
    v_lshrrev_b32_e32 v17, 16, v11
    v_pk_add_f32 v[6:7], v[6:7], v[12:13]
    v_cvt_pk_bf16_f32 v8, v14, v15
    v_cvt_pk_bf16_f32 v3, v2, v3
    v_cvt_pk_bf16_f32 v4, v4, v5
    v_lshrrev_b32_e32 v33, 16, v30
    v_cvt_pk_bf16_f32 v5, v6, v7
    v_lshrrev_b32_e32 v6, 16, v8
    v_lshrrev_b32_e32 v21, 16, v31
    v_cndmask_b16 v2.l, v11.l, v8.l, vcc_lo
    v_lshrrev_b32_e32 v7, 16, v3
    v_cndmask_b16 v3.l, v30.l, v3.l, vcc_lo
    v_lshrrev_b32_e32 v8, 16, v4
    v_cndmask_b16 v4.l, v31.l, v4.l, vcc_lo
    v_cndmask_b16 v6.l, v17.l, v6.l, vcc_lo
    v_lshrrev_b32_e32 v24, 16, v32
    v_lshrrev_b32_e32 v12, 16, v5
    v_cndmask_b16 v5.l, v32.l, v5.l, vcc_lo
    v_cndmask_b16 v7.l, v33.l, v7.l, vcc_lo
    v_cndmask_b16 v9.l, v21.l, v8.l, vcc_lo
    v_mov_b16_e32 v8.l, v4.l
    v_lshlrev_b32_e32 v2, 16, v2
    v_mov_b16_e32 v13.l, v6.l
    v_lshlrev_b32_e32 v4, 16, v3
    v_cndmask_b16 v6.l, v24.l, v12.l, vcc_lo
    v_mov_b16_e32 v12.l, v5.l
    v_lshlrev_b32_e32 v5, 16, v7
    v_lshlrev_b32_e32 v3, 16, v13
    v_maximum_f32 v7, |v2|, |v4|
    v_lshlrev_b32_e32 v8, 16, v8
    v_lshlrev_b32_e32 v12, 16, v12
    v_lshlrev_b32_e32 v9, 16, v9
    v_lshlrev_b32_e32 v13, 16, v6
    v_maximum3_f32 v7, v7, |v3|, |v5|
    v_mov_b16_e32 v17.h, v33.l
    v_mov_b16_e32 v21.h, v24.l
    v_maximum3_f32 v6, v7, |v8|, |v12|
    v_maximum3_f32 v6, v6, |v9|, |v13|
    v_maximum_f32_e64_dpp v6, v6, v6 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v7, v6 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_maximum3_f32 v7, v6, v7, 0x2edbe6ff
    v_div_scale_f32 v6, null, 0x43e00000, 0x43e00000, v7
    v_div_scale_f32 v16, vcc_lo, v7, 0x43e00000, v7
    v_rcp_f32_e32 v14, v6
    v_nop
    v_fma_f32 v15, -v6, v14, 1.0
    v_fmac_f32_e32 v14, v15, v14
    v_mul_f32_e32 v15, v16, v14
    v_fma_f32 v22, -v6, v15, v16
    v_fmac_f32_e32 v15, v22, v14
    v_fma_f32 v6, -v6, v15, v16
    v_div_fmas_f32 v15, v6, v14, v15
    v_lshl_add_u32 v14, v20, 9, v10
    v_add_nc_u32_e32 v6, s6, v19
    v_div_fixup_f32 v16, v15, 0x43e00000, v7
    v_ashrrev_i32_e32 v15, 31, v14
    v_ashrrev_i32_e32 v7, 31, v6
    v_and_b32_e32 v20, 0x7fffff, v16
    v_lshl_add_u64 v[22:23], v[14:15], 1, s[0:1]
    v_bfe_u32 v14, v16, 23, 8
    v_mov_b16_e32 v16.l, v11.l
    v_mov_b16_e32 v16.h, v30.l
    v_cmp_ne_u32_e32 vcc_lo, 0, v20
    v_mov_b16_e32 v20.l, v31.l
    v_mov_b16_e32 v20.h, v32.l
    s_clause 0x1
    global_store_b64 v[22:23], v[16:17], off scope:SCOPE_DEV
    global_store_b64 v[22:23], v[20:21], off offset:8 scope:SCOPE_DEV
    v_add_co_ci_u32_e64 v11, null, 0, v14, vcc_lo
    v_cmp_lt_i32_e32 vcc_lo, -1, v19
    v_med3_u32 v14, v11, 1, 0xfe
    s_and_saveexec_b32 s0, vcc_lo
    s_cbranch_execz .L_01a6c
    s_load_b64 s[12:13], s[4:5], 0x5f8 nv
    v_lshlrev_b32_e32 v11, 23, v14
    v_mov_b16_e32 v16.h, 0
    v_sub_nc_u32_e32 v20, 0x7f000000, v11
    v_ashrrev_i32_e32 v11, 31, v10
    v_mov_b16_e32 v16.l, v16.h
    v_mov_b16_e32 v17.l, v16.h
    v_mov_b16_e32 v17.h, v16.h
    v_pk_mul_f32 v[8:9], v[20:21], v[8:9] op_sel_hi:[0,1]
    v_pk_mul_f32 v[2:3], v[20:21], v[2:3] op_sel_hi:[0,1]
    v_pk_mul_f32 v[4:5], v[20:21], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[12:13], v[20:21], v[12:13] op_sel_hi:[0,1]
    v_maximumminimum_f32 v15, v9, s104, 0x43e00000
    v_maximumminimum_f32 v19, v8, s104, 0x43e00000
    v_lshlrev_b64_e32 v[8:9], 9, v[6:7]
    v_maximumminimum_f32 v2, v2, s104, 0x43e00000
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[10:11], s[12:13], v[10:11]
    v_maximumminimum_f32 v4, v4, s104, 0x43e00000
    v_maximumminimum_f32 v13, v13, s104, 0x43e00000
    v_maximumminimum_f32 v12, v12, s104, 0x43e00000
    v_maximumminimum_f32 v20, v3, s104, 0x43e00000
    v_maximumminimum_f32 v5, v5, s104, 0x43e00000
    v_cvt_pk_fp8_f32 v16.l, v2, v4
    v_add_nc_u64_e32 v[2:3], v[10:11], v[8:9]
    v_cvt_pk_fp8_f32 v17.l, v19, v12
    v_cvt_pk_fp8_f32 v17.h, v15, v13 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v16.h, v20, v5 op_sel:[0,0,1]
    global_store_b64 v[2:3], v[16:17], off scope:SCOPE_DEV
.L_01a6c:
    s_or_b32 exec_lo, exec_lo, s0
    v_and_b32_e32 v2, 3, v18
    v_cmp_eq_u32_e64 s0, 0, v2
    s_and_b32 s0, s0, vcc_lo
    s_and_b32 exec_lo, exec_lo, s0
    s_cbranch_execz .L_01ab4
    s_load_b64 s[0:1], s[4:5], 0x600 nv
    v_ashrrev_i32_e32 v2, 2, v18
    v_ashrrev_i32_e32 v3, 31, v2
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[2:3], s[0:1], v[2:3]
    v_lshl_add_u64 v[2:3], v[6:7], 4, v[2:3]
    global_store_b8 v[2:3], v14, off scope:SCOPE_DEV
.L_01ab4:
    s_or_b32 exec_lo, exec_lo, s10
    v_cmp_eq_u32_e32 vcc_lo, 0, v1
    s_wait_storecnt 0x0
    s_wait_storecnt 0x0
    s_and_saveexec_b32 s1, vcc_lo
    s_cbranch_execz .L_01af8
    s_mov_b32 s4, exec_lo
    v_mbcnt_lo_u32_b32 v1, s4, 0
    v_cmp_eq_u32_e64 s0, 0, v1
    s_and_b32 s0, exec_lo, s0
    s_mov_b32 exec_lo, s0
    s_bcnt1_i32_b32 s0, s4
    v_mov_b32_e32 v1, s0
    ds_add_u32 v213, v1
.L_01af8:
    s_or_b32 exec_lo, exec_lo, s1
    s_cmp_eq_u32 s9, 8
    s_cselect_b32 s0, -1, 0
    s_and_b32 s1, s0, vcc_lo
    s_and_saveexec_b32 s0, s1
    s_cbranch_execz .L_01b88
    ds_load_b32 v1, v213
    s_lshl3_add_u32 s1, s70, 0xfffffec8
    s_wait_dscnt 0x0
    v_cmp_le_i32_e32 vcc_lo, s1, v1
    s_cbranch_vccnz .L_01b64
    s_mov_b32 s4, 0
.L_01b30:
    s_sleep 1
    ds_load_b32 v1, v213
    s_add_co_i32 s5, s4, 1
    s_cmp_lt_u32 s4, 0x1ffffff
    s_cselect_b32 s4, -1, 0
    s_wait_dscnt 0x0
    v_cmp_gt_i32_e32 vcc_lo, s1, v1
    s_and_b32 s4, s4, vcc_lo
    s_and_b32 vcc_lo, exec_lo, s4
    s_mov_b32 s4, s5
    s_cbranch_vccnz .L_01b30
.L_01b64:
    s_or_b32 s1, s8, 0x80000008
    v_mov_b32_e32 v2, v195
    v_mov_b32_e32 v3, s1
    v_mov_b32_e32 v1, s7
    s_add_nc_u64 s[2:3], s[2:3], s[40:41]
    global_store_b64 v1, v[2:3], s[2:3] offset:950272 scale_offset scope:SCOPE_SYS
.L_01b88:
    s_or_b32 exec_lo, exec_lo, s0
.L_01b8c:
    ds_load_b32 v1, v214
    s_sub_co_i32 s0, s70, 39
    s_wait_dscnt 0x0
    v_cmp_le_i32_e32 vcc_lo, s0, v1
    s_cbranch_vccnz .L_01bdc
    s_mov_b32 s1, 0
.L_01ba8:
    s_sleep 1
    ds_load_b32 v1, v214
    s_add_co_i32 s2, s1, 1
    s_cmp_lt_u32 s1, 0x3fffffff
    s_cselect_b32 s1, -1, 0
    s_wait_dscnt 0x0
    v_cmp_gt_i32_e32 vcc_lo, s0, v1
    s_and_b32 s1, s1, vcc_lo
    s_and_b32 vcc_lo, exec_lo, s1
    s_mov_b32 s1, s2
    s_cbranch_vccnz .L_01ba8
.L_01bdc:
    s_and_b32 s40, s70, 1
    s_mov_b32 s71, s41
    s_mov_b32 s5, s41
    s_mul_i32 s4, s40, 0xa000
    s_lshl_b32 s99, s70, 4
    s_mul_u64 s[76:77], s[70:71], 0x268
    s_mov_b32 s0, 0
    s_mov_b32 s74, s40
    s_mov_b64 s[30:31], s[40:41]
    s_wait_storecnt 0x0
.L_01c0c:
    s_and_b32 vcc_lo, exec_lo, s0
    s_cbranch_vccz .L_13288
    s_mov_b32 s71, s41
    v_mov_b32_e32 v198, v0
    s_mul_u64 s[76:77], s[70:71], 0x268
    s_mov_b32 s78, s69
    s_add_nc_u64 s[80:81], s[36:37], s[76:77]
    s_clause 0x1
    s_load_b64 s[82:83], s[36:37], 0x88 nv
    s_load_b64 s[24:25], s[36:37], 0x1e8 nv
    s_load_b64 s[10:11], s[80:81], 0x4b8 nv
    v_cmp_eq_u32_e64 s0, 0, v198
    s_and_saveexec_b32 s1, s0
    s_cbranch_execz .L_01cb4
    s_ashr_i32 s2, s78, 31
    s_lshr_b32 s2, s2, 30
    s_add_co_i32 s4, s78, s2
    s_load_b64 s[2:3], s[80:81], 0x3f8 nv
    s_and_b32 s5, s4, -4
    s_ashr_i32 s4, s4, 2
    s_cmp_lg_u32 s78, s5
    s_cselect_b32 s5, -1, 0
    s_cmp_lt_i32 s78, 0
    s_cselect_b32 s6, -1, 0
    s_and_b32 s5, s6, s5
    s_sub_co_ci_u32 s4, s4, 0
    s_lshl_b32 s4, s4, 5
    s_min_i32 s4, s4, 0x4e0
    s_ashr_i32 s5, s4, 31
    s_lshl_b64 s[4:5], s[4:5], 2
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[2:3], s[2:3], s[4:5]
    global_prefetch_b8 v195, s[2:3]
.L_01cb4:
    s_or_b32 exec_lo, exec_lo, s1
    s_cmp_eq_u32 s70, 40
    v_bfe_u32 v1, v198, 5, 4
    v_and_b32_e32 v221, 31, v198
    s_cselect_b32 s19, -1, 0
    s_cmp_lt_i32 s78, 0xe0
    s_cselect_b32 s18, -1, 0
    s_cmp_gt_i32 s78, 0xdf
    v_cmp_gt_u32_e32 vcc_lo, 5, v1
    s_cbranch_scc1 .L_02458
    s_lshr_b32 s1, s78, 31
    s_add_co_i32 s1, s78, s1
    s_and_b32 s3, s1, -2
    s_ashr_i32 s1, s1, 1
    s_cmp_lg_u32 s78, s3
    s_cselect_b32 s2, -1, 0
    s_cmp_lt_i32 s78, 0
    s_cselect_b32 s4, -1, 0
    s_and_b32 s2, s4, s2
    s_sub_co_ci_u32 s2, s1, 0
    s_sub_co_i32 s8, s78, s3
    s_lshl_b32 s1, s2, 4
    s_and_saveexec_b32 s9, vcc_lo
    s_cbranch_execz .L_0227c
    v_lshlrev_b32_e32 v2, 2, v1
    v_and_b32_e32 v69, 15, v198
    s_and_b32 s3, s19, exec_lo
    s_mul_i32 s2, s2, 40
    s_cselect_b32 s3, 44, s70
    v_mad_u32 v68, s8, 20, v2
    v_or_b32_e32 v18, s1, v69
    s_wait_kmcnt 0x0
    s_ashr_i32 s11, s1, 31
    v_lshlrev_b32_e32 v21, 4, v1
    s_load_b128 s[4:7], s[80:81], 0x3b8 nv
    v_min_u32_e32 v22, 15, v221
    v_lshlrev_b32_e32 v3, 4, v221
    v_mad_u32 v34, 0x50, s8, v21
    v_add_lshl_u32 v4, s2, v68, 11
    s_lshr_b32 s2, s11, 27
    s_lshl_b32 s11, s3, 12
    v_add_nc_u32_e32 v19, s2, v18
    s_lshl_b32 s2, s3, 4
    s_and_b32 s3, s11, 0x1000
    s_or_b32 s11, s2, s33
    s_cmp_lt_i32 s1, 0
    v_and_b32_e32 v20, 0xffffffe0, v19
    v_ashrrev_i32_e32 v26, 5, v19
    s_cselect_b32 s12, -1, 0
    v_lshlrev_b32_e32 v70, 2, v68
    v_lshlrev_b32_e32 v194, 3, v22
    v_cmp_ne_u32_e32 vcc_lo, v18, v20
    s_or_b32 s40, s3, 0xee000
    v_and_b32_e32 v2, 0x100, v3
    s_add_nc_u64 s[2:3], s[82:83], s[40:41]
    v_lshlrev_b32_e32 v3, 4, v69
    s_and_b32 vcc_lo, s12, vcc_lo
    v_add_nc_u64_e32 v[36:37], s[2:3], v[194:195]
    v_subrev_co_ci_u32_e64 v38, null, 0, v26, vcc_lo
    v_ashrrev_i32_e32 v35, 31, v34
    v_or3_b32 v46, v4, v2, v3
    s_wait_kmcnt 0x0
    s_clause 0x3
    global_load_b128 v[2:5], v46, s[4:5] th:TH_LOAD_NT
    global_load_b128 v[6:9], v46, s[4:5] offset:512 th:TH_LOAD_NT
    global_load_b128 v[10:13], v46, s[4:5] offset:1024 th:TH_LOAD_NT
    global_load_b128 v[14:17], v46, s[4:5] offset:1536 th:TH_LOAD_NT
    v_mad_u32 v71, 0xa0, v38, v70
    v_lshl_add_u64 v[66:67], v[34:35], 3, v[36:37]
    s_clause 0xb
    global_load_b128 v[50:53], v46, s[4:5] offset:4096 th:TH_LOAD_NT
    global_load_b128 v[54:57], v46, s[4:5] offset:4608 th:TH_LOAD_NT
    global_load_b128 v[58:61], v46, s[4:5] offset:5120 th:TH_LOAD_NT
    global_load_b128 v[62:65], v46, s[4:5] offset:5632 th:TH_LOAD_NT
    global_load_b128 v[18:21], v46, s[4:5] offset:2048 th:TH_LOAD_NT
    global_load_b128 v[22:25], v46, s[4:5] offset:2560 th:TH_LOAD_NT
    global_load_b128 v[26:29], v46, s[4:5] offset:3072 th:TH_LOAD_NT
    global_load_b128 v[30:33], v46, s[4:5] offset:3584 th:TH_LOAD_NT
    global_load_b128 v[34:37], v46, s[4:5] offset:6144 th:TH_LOAD_NT
    global_load_b128 v[38:41], v46, s[4:5] offset:6656 th:TH_LOAD_NT
    global_load_b128 v[42:45], v46, s[4:5] offset:7168 th:TH_LOAD_NT
    global_load_b128 v[46:49], v46, s[4:5] offset:7680 th:TH_LOAD_NT
    s_load_b64 s[2:3], s[36:37], 0x288 nv
    v_or_b32_e32 v72, 4, v71
    global_load_b32 v130, v71, s[6:7] th:TH_LOAD_NT
    global_load_b96 v[132:134], v72, s[6:7] th:TH_LOAD_NT
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    global_load_b64 v[72:73], v[66:67], off scope:SCOPE_SYS
    s_mov_b32 s6, exec_lo
    s_wait_loadcnt 0x0
    v_cmpx_ne_u32_e32 s11, v73
    s_cbranch_execz .L_01f90
    s_mov_b64 s[4:5], 0
    s_mov_b32 s7, 0
.L_01f28:
    v_cmp_gt_u64_e64 s12, 0x1388, s[4:5]
    s_sleep 1
    s_and_b32 vcc_lo, exec_lo, s12
    s_cbranch_vccz .L_01f7c
.L_01f40:
    global_load_b64 v[72:73], v[66:67], off scope:SCOPE_SYS
    v_cmp_lt_u64_e64 s12, 0x16e35e, s[4:5]
    s_add_nc_u64 s[4:5], s[4:5], 1
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s11, v73
    s_or_b32 s12, s12, vcc_lo
    s_and_b32 s12, exec_lo, s12
    s_or_b32 s7, s12, s7
    s_and_not1_b32 exec_lo, exec_lo, s7
    s_cbranch_execnz .L_01f28
    s_branch .L_01f90
.L_01f7c:
    s_sleep 0x7f
    s_sleep 0x7f
    s_sleep 0x7f
    s_sleep 0x7f
    s_branch .L_01f40
.L_01f90:
    s_or_b32 exec_lo, exec_lo, s6
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
    s_load_b64 s[4:5], s[36:37], 0x290 nv
    v_min_u32_e32 v67, 4, v69
    v_lshlrev_b32_e32 v72, 7, v68
    v_and_b32_e32 v76, 16, v198
    v_mad_u32_u24 v66, 0xa0, v67, v70
    v_mul_u32_u24_e32 v194, 0x1400, v67
    v_ashrrev_i32_e32 v71, 31, v72
    v_or_b32_e32 v70, v72, v76
    v_or_b32_e32 v74, 0x80, v72
    v_ashrrev_i32_e32 v67, 31, v66
    v_add_nc_u32_e32 v68, 4, v66
    v_or_b32_e32 v77, 0x100, v72
    v_or_b32_e32 v78, 0x180, v72
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[72:73], s[2:3], v[194:195]
    v_ashrrev_i32_e32 v75, 31, v74
    v_ashrrev_i32_e32 v69, 31, v68
    v_or_b32_e32 v74, v74, v76
    v_lshl_add_u64 v[66:67], v[66:67], 2, s[4:5]
    v_lshl_add_u64 v[68:69], v[68:69], 2, s[4:5]
    v_add_nc_u64_e32 v[94:95], v[74:75], v[72:73]
    global_load_b128 v[136:139], v[66:67], off
    v_ashrrev_i32_e32 v67, 31, v77
    v_or_b32_e32 v66, v77, v76
    v_ashrrev_i32_e32 v77, 31, v78
    v_or_b32_e32 v76, v78, v76
    v_add_nc_u64_e32 v[78:79], v[70:71], v[72:73]
    s_clause 0x1
    global_load_b128 v[140:143], v[68:69], off
    global_load_b128 v[144:147], v[68:69], off offset:16
    v_add_nc_u64_e32 v[98:99], v[66:67], v[72:73]
    v_add_nc_u64_e32 v[110:111], v[76:77], v[72:73]
    global_load_b128 v[148:151], v[68:69], off offset:32
    s_clause 0x3
    global_load_b128 v[66:69], v[78:79], off
    global_load_b128 v[70:73], v[78:79], off offset:32
    global_load_b128 v[74:77], v[78:79], off offset:64
    global_load_b128 v[78:81], v[78:79], off offset:96
    s_clause 0x3
    global_load_b128 v[82:85], v[94:95], off
    global_load_b128 v[86:89], v[94:95], off offset:32
    global_load_b128 v[90:93], v[94:95], off offset:64
    global_load_b128 v[94:97], v[94:95], off offset:96
    s_clause 0x3
    global_load_b128 v[114:117], v[98:99], off
    global_load_b128 v[118:121], v[98:99], off offset:32
    global_load_b128 v[122:125], v[98:99], off offset:64
    global_load_b128 v[126:129], v[98:99], off offset:96
    s_clause 0x3
    global_load_b128 v[98:101], v[110:111], off
    global_load_b128 v[102:105], v[110:111], off offset:32
    global_load_b128 v[106:109], v[110:111], off offset:64
    global_load_b128 v[110:113], v[110:111], off offset:96
    s_wait_loadcnt 0x13
    v_lshlrev_b32_e32 v131, 8, v137
    v_lshlrev_b32_e32 v135, 16, v138
    v_perm_b32 v136, v139, v136, 0x40c0c00
    v_and_b32_e32 v131, 0xff00, v131
    s_wait_loadcnt 0x12
    v_lshlrev_b32_e32 v137, 8, v141
    v_lshlrev_b32_e32 v138, 16, v142
    v_perm_b32 v139, v143, v140, 0x40c0c00
    s_wait_loadcnt 0x11
    v_lshlrev_b32_e32 v140, 8, v145
    v_lshlrev_b32_e32 v141, 16, v146
    v_perm_b32 v142, v147, v144, 0x40c0c00
    s_wait_loadcnt 0x10
    v_lshlrev_b32_e32 v143, 8, v149
    v_lshlrev_b32_e32 v144, 16, v150
    v_perm_b32 v145, v151, v148, 0x40c0c00
    v_and_b32_e32 v135, 0xff0000, v135
    v_and_b32_e32 v137, 0xff00, v137
    v_and_b32_e32 v138, 0xff0000, v138
    v_and_b32_e32 v140, 0xff00, v140
    v_and_b32_e32 v141, 0xff0000, v141
    v_and_b32_e32 v143, 0xff00, v143
    v_and_b32_e32 v146, 0xff0000, v144
    v_or3_b32 v131, v136, v131, v135
    v_or3_b32 v135, v139, v137, v138
    v_or3_b32 v144, v142, v140, v141
    v_or3_b32 v145, v145, v143, v146
    s_wait_loadcnt 0xc
    v_wmma_scale_f32_16x16x128_f8f6f4 v[136:143], v[66:81], v[2:17], 0, v131, v130
    v_nop
    v_nop
    v_nop
    v_nop
    v_lshlrev_b32_e32 v2, 5, v198
    s_wait_loadcnt 0x8
    v_wmma_scale_f32_16x16x128_f8f6f4 v[136:143], v[82:97], v[18:33], v[136:143], v135, v132
    v_and_b32_e32 v2, 0x3fe0, v2
    v_add_nc_u32_e32 v2, 0, v2
    s_wait_loadcnt 0x4
    v_wmma_scale_f32_16x16x128_f8f6f4 v[136:143], v[114:129], v[50:65], v[136:143], v144, v133
    s_wait_loadcnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[136:143], v[98:113], v[34:49], v[136:143], v145, v134
    ds_store_b128 v2, v[140:143] offset:16
    ds_store_b128 v2, v[136:139]
.L_0227c:
    s_or_b32 exec_lo, exec_lo, s9
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_mov_b32 s2, exec_lo
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 0, v1
    s_cbranch_execz .L_02454
    v_lshlrev_b32_e32 v10, 5, v221
    v_lshrrev_b32_e32 v6, 1, v198
    s_mul_i32 s8, s8, 48
    v_nop
    v_and_b32_e32 v42, 15, v198
    s_add_co_i32 s3, s1, 0x700
    v_add_nc_u32_e32 v38, 0, v10
    ds_load_b128 v[2:5], v10
    v_and_or_b32 v18, v6, 8, s8
    v_or_b32_e32 v35, s3, v42
    ds_load_b128 v[10:13], v10 offset:16
    ds_load_b128 v[14:17], v38 offset:1040
    ds_load_b128 v[6:9], v38 offset:1024
    ds_load_b128 v[22:25], v38 offset:2064
    ds_load_b128 v[26:29], v38 offset:3072
    ds_load_b128 v[30:33], v38 offset:3088
    v_mul_lo_u32 v34, 0x700, v18
    ds_load_b128 v[18:21], v38 offset:2048
    s_load_b64 s[4:5], s[36:37], 0x310 nv
    v_add_nc_u32_e32 v43, s1, v34
    v_add_nc_u32_e32 v44, v35, v34
    ds_load_b128 v[34:37], v38 offset:4112
    ds_load_b128 v[38:41], v38 offset:4096
    v_or_b32_e32 v42, v43, v42
    v_add_nc_u32_e32 v43, 0x700, v44
    v_add_nc_u32_e32 v45, 0xe00, v44
    v_add_nc_u32_e32 v46, 0x1500, v44
    s_wait_dscnt 0x6
    v_pk_add_f32 v[2:3], v[2:3], v[6:7]
    v_pk_add_f32 v[4:5], v[4:5], v[8:9]
    v_pk_add_f32 v[6:7], v[10:11], v[14:15]
    v_pk_add_f32 v[8:9], v[12:13], v[16:17]
    v_add_nc_u32_e32 v10, 0x1c00, v44
    s_wait_dscnt 0x2
    v_pk_add_f32 v[2:3], v[2:3], v[18:19]
    v_pk_add_f32 v[4:5], v[4:5], v[20:21]
    v_pk_add_f32 v[6:7], v[6:7], v[22:23]
    v_pk_add_f32 v[8:9], v[8:9], v[24:25]
    v_add_nc_u32_e32 v11, 0x2300, v44
    v_pk_add_f32 v[2:3], v[2:3], v[26:27]
    v_pk_add_f32 v[4:5], v[4:5], v[28:29]
    v_pk_add_f32 v[6:7], v[6:7], v[30:31]
    v_pk_add_f32 v[8:9], v[8:9], v[32:33]
    v_add_nc_u32_e32 v12, 0x2a00, v44
    s_wait_dscnt 0x0
    v_pk_add_f32 v[2:3], v[2:3], v[38:39]
    v_pk_add_f32 v[4:5], v[4:5], v[40:41]
    v_pk_add_f32 v[6:7], v[6:7], v[34:35]
    v_pk_add_f32 v[8:9], v[8:9], v[36:37]
    s_wait_kmcnt 0x0
    global_store_b32 v42, v2, s[4:5] scale_offset
    global_store_b32 v44, v3, s[4:5] scale_offset
    global_store_b32 v43, v4, s[4:5] scale_offset
    global_store_b32 v45, v5, s[4:5] scale_offset
    global_store_b32 v46, v6, s[4:5] scale_offset
    global_store_b32 v10, v7, s[4:5] scale_offset
    global_store_b32 v11, v8, s[4:5] scale_offset
    global_store_b32 v12, v9, s[4:5] scale_offset
.L_02454:
    s_or_b32 exec_lo, exec_lo, s2
.L_02458:
    s_wait_storecnt_dscnt 0x0
    s_barrier_signal 2
    v_readfirstlane_b32 s1, v199
    s_cmp_lg_u32 s1, 0
    s_barrier_wait 1
    s_cbranch_scc1 .L_02474
    s_barrier_signal -3
.L_02474:
    s_lshl_b32 s99, s70, 4
    s_and_b32 s74, s70, 1
    s_or_b32 s17, s99, s100
    s_lshl_b32 s40, s74, 12
    s_or_b32 s8, s17, 0x80000006
    s_and_b32 s16, s78, 3
    s_cselect_b32 s1, -1, 0
    s_xor_b32 s2, s18, -1
    v_ashrrev_i32_e32 v68, 31, v198
    s_or_b32 s1, s2, s1
    v_lshlrev_b32_e32 v223, 2, v221
    s_and_b32 vcc_lo, exec_lo, s1
    v_cmp_gt_i32_e64 s1, 0, v198
    v_lshlrev_b32_e32 v222, 2, v198
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[48:49], s[82:83], s[40:41]
    s_barrier_wait 0xfffd
    global_inv scope:SCOPE_SE
    s_cbranch_vccnz .L_02ab8
    v_lshrrev_b32_e32 v2, 30, v68
    s_load_b64 s[2:3], s[36:37], 0x310 nv
    v_and_b32_e32 v36, 0x70, v223
    v_add_nc_u32_e32 v2, v198, v2
    v_and_b32_e32 v3, -4, v2
    v_ashrrev_i32_e32 v2, 2, v2
    v_cmp_ne_u32_e32 vcc_lo, v198, v3
    v_sub_nc_u32_e32 v17, v198, v3
    s_and_b32 vcc_lo, s1, vcc_lo
    v_add_lshl_u32 v26, s78, v17, 3
    v_subrev_co_ci_u32_e64 v2, null, 0, v2, vcc_lo
    v_cmp_gt_i32_e64 s1, 20, v198
    v_min_i32_e32 v16, 4, v2
    v_mad_u32 v10, 0x700, v16, v26
    v_add_nc_u32_e32 v2, 0x15000, v10
    v_ashrrev_i32_e32 v11, 31, v10
    v_ashrrev_i32_e32 v3, 31, v2
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[12:13], v[10:11], 2, s[2:3]
    v_lshl_add_u64 v[14:15], v[2:3], 2, s[2:3]
    s_load_b64 s[2:3], s[80:81], 0x3f8 nv
    global_load_b128 v[2:5], v[12:13], off
    global_load_b128 v[6:9], v[14:15], off
    global_load_b128 v[18:21], v[12:13], off offset:16
    global_load_b128 v[22:25], v[14:15], off offset:16
    v_min_i32_e32 v12, 0x4f8, v26
    v_ashrrev_i32_e32 v13, 31, v12
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[12:13], v[12:13], 2, s[2:3]
    s_lshl_b32 s2, s78, 3
    s_clause 0x1
    global_load_b128 v[26:29], v[12:13], off
    global_load_b128 v[30:33], v[12:13], off offset:16
    s_cmp_lt_i32 s2, 0x500
    s_cselect_b32 vcc_lo, -1, 0
    s_cmp_gt_i32 s2, 0x4ff
    s_cselect_b32 s2, -1, 0
    s_and_b32 s4, s1, s2
    s_wait_loadcnt 0x4
    v_pk_add_f32 v[2:3], v[2:3], v[6:7]
    s_wait_loadcnt 0x2
    v_pk_add_f32 v[20:21], v[20:21], v[24:25]
    v_cvt_pk_bf16_f32 v12, v2, v3
    v_pk_add_f32 v[2:3], v[4:5], v[8:9]
    v_pk_add_f32 v[4:5], v[18:19], v[22:23]
    v_cvt_pk_bf16_f32 v15, v20, v21
    v_and_b32_e32 v9, 0xffff0000, v12
    v_lshlrev_b32_e32 v8, 16, v12
    v_cvt_pk_bf16_f32 v13, v2, v3
    v_cvt_pk_bf16_f32 v14, v4, v5
    v_and_b32_e32 v23, 0xffff0000, v15
    v_lshlrev_b32_e32 v22, 16, v15
    v_pk_mul_f32 v[2:3], v[8:9], v[8:9]
    v_and_b32_e32 v19, 0xffff0000, v13
    v_lshlrev_b32_e32 v18, 16, v13
    v_and_b32_e32 v21, 0xffff0000, v14
    v_lshlrev_b32_e32 v20, 16, v14
    v_mov_b32_e32 v6, v3
    v_pk_mul_f32 v[4:5], v[18:19], v[18:19]
    v_pk_mul_f32 v[24:25], v[20:21], v[20:21]
    v_pk_add_f32 v[2:3], v[2:3], v[6:7]
    v_mov_b32_e32 v6, v5
    v_pk_add_f32 v[2:3], v[4:5], v[2:3]
    s_wait_loadcnt 0x0
    v_pk_mul_f32 v[4:5], v[30:31], v[20:21]
    v_pk_add_f32 v[34:35], v[6:7], v[2:3]
    v_pk_mul_f32 v[6:7], v[26:27], v[8:9]
    v_mov_b32_e32 v26, v25
    v_pk_mul_f32 v[2:3], v[28:29], v[18:19]
    v_pk_mul_f32 v[28:29], v[22:23], v[22:23]
    v_pk_add_f32 v[24:25], v[24:25], v[34:35]
    v_cndmask_b32_e32 v27, v8, v6, vcc_lo
    v_cndmask_b32_e32 v30, v9, v7, vcc_lo
    v_cndmask_b32_e32 v19, v19, v3, vcc_lo
    v_cndmask_b32_e32 v20, v20, v4, vcc_lo
    v_cndmask_b32_e32 v21, v21, v5, vcc_lo
    v_pk_add_f32 v[8:9], v[26:27], v[24:25]
    v_cndmask_b32_e32 v26, v18, v2, vcc_lo
    v_mov_b32_e32 v18, v29
    v_maximum3_f32 v27, |v27|, 0, |v30|
    v_pk_add_f32 v[24:25], v[28:29], v[8:9]
    v_pk_mul_f32 v[8:9], v[32:33], v[22:23]
    v_maximum3_f32 v26, v27, |v26|, |v19|
    v_pk_add_f32 v[18:19], v[18:19], v[24:25]
    v_and_b32_e32 v24, 0x70, v222
    v_cndmask_b32_e32 v25, v22, v8, vcc_lo
    v_cndmask_b32_e32 v23, v23, v9, vcc_lo
    v_maximum3_f32 v26, v26, |v20|, |v21|
    ds_bpermute_b32 v19, v36, v18
    ds_bpermute_b32 v20, v24, v18 offset:4
    ds_bpermute_b32 v21, v24, v18 offset:8
    ds_bpermute_b32 v22, v24, v18 offset:12
    v_maximum3_f32 v18, v26, |v25|, |v23|
    v_maximum_f32_e64_dpp v18, v18, v18 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v23, v18 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    s_and_saveexec_b32 s3, s4
    s_cbranch_execz .L_0278c
    s_load_b64 s[4:5], s[36:37], 0x318 nv
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[10:11], v[10:11], 1, s[4:5]
    s_clause 0x1
    global_store_b64 v[10:11], v[12:13], off scope:SCOPE_DEV
    global_store_b64 v[10:11], v[14:15], off offset:8 scope:SCOPE_DEV
.L_0278c:
    s_or_b32 exec_lo, exec_lo, s3
    s_wait_dscnt 0x2
    v_add_f32_e32 v10, v19, v20
    s_ashr_i32 s3, s78, 2
    s_and_b32 s5, s1, vcc_lo
    s_wait_dscnt 0x1
    v_add_f32_e32 v10, v10, v21
    s_wait_dscnt 0x0
    v_add_f32_e32 v10, v10, v22
    s_and_saveexec_b32 s4, s5
    s_cbranch_execz .L_02a34
    v_maximum3_f32 v11, v18, v23, 0x2edbe6ff
    v_lshlrev_b32_e32 v24, 4, v17
    s_load_b64 s[6:7], s[36:37], 0x328 nv
    v_mov_b16_e64 v21.h, v195.h op_sel:[1,1]
    v_mov_b16_e64 v22.h, v195.h op_sel:[1,1]
    v_div_scale_f32 v12, null, 0x43e00000, 0x43e00000, v11
    v_div_scale_f32 v15, vcc_lo, v11, 0x43e00000, v11
    v_ashrrev_i32_e32 v25, v24, v10
    v_mov_b16_e64 v19.h, v195.h op_sel:[1,1]
    v_mov_b16_e64 v20.h, v195.h op_sel:[1,1]
    v_rcp_f32_e32 v13, v12
    v_add3_u32 v23, s3, s78, v16
    v_lshrrev_b32_e32 v26, 8, v25
    s_and_b32 s5, s8, 0xfffff6
    v_fma_f32 v14, -v12, v13, 1.0
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[6:7], s[6:7], 0x6000
    v_fmac_f32_e32 v13, v14, v13
    v_mul_f32_e32 v14, v15, v13
    v_fma_f32 v18, -v12, v14, v15
    v_fmac_f32_e32 v14, v18, v13
    v_mov_b16_e64 v18.h, v195.h op_sel:[1,1]

// ==== seam (1/2) ====
    v_fma_f32 v12, -v12, v14, v15
    v_mov_b16_e64 v15.h, v195.h op_sel:[1,1]
    v_div_fmas_f32 v12, v12, v13, v14
    v_mov_b16_e32 v13.l, 0
    v_mov_b16_e64 v13.h, v195.h op_sel:[1,1]
    v_mov_b16_e64 v14.h, v195.h op_sel:[1,1]
    v_div_fixup_f32 v11, v12, 0x43e00000, v11
    v_mov_b16_e32 v15.l, v13.l
    v_mov_b16_e32 v18.l, v13.l
    v_mov_b16_e32 v21.l, v13.l
    v_mov_b16_e32 v22.l, v13.l
    v_and_b32_e32 v12, 0x7fffff, v11
    v_bfe_u32 v11, v11, 23, 8
    v_mov_b16_e32 v14.l, v13.l
    v_mov_b16_e32 v19.l, v13.l
    v_mov_b16_e32 v20.l, v13.l
    v_cmp_ne_u32_e32 vcc_lo, 0, v12
    v_add_co_ci_u32_e64 v11, null, 0, v11, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 2, v17
    v_med3_u32 v11, v11, 1, 0xfe
    v_lshlrev_b32_e32 v12, 23, v11
    v_cndmask_b32_e32 v25, v11, v25, vcc_lo
    v_cndmask_b32_e32 v11, v11, v26, vcc_lo
    v_sub_nc_u32_e32 v12, 0x7f000000, v12
    v_pk_mul_f32 v[6:7], v[6:7], v[12:13] op_sel_hi:[1,0]
    v_pk_mul_f32 v[2:3], v[2:3], v[12:13] op_sel_hi:[1,0]
    v_pk_mul_f32 v[4:5], v[4:5], v[12:13] op_sel_hi:[1,0]
    v_pk_mul_f32 v[8:9], v[8:9], v[12:13] op_sel_hi:[1,0]
    v_lshl_add_u32 v12, v23, 6, v24
    v_maximumminimum_f32 v7, v7, s104, 0x43e00000
    v_maximumminimum_f32 v2, v2, s104, 0x43e00000
    v_maximumminimum_f32 v5, v5, s104, 0x43e00000
    v_maximumminimum_f32 v8, v8, s104, 0x43e00000
    v_maximumminimum_f32 v6, v6, s104, 0x43e00000
    v_maximumminimum_f32 v3, v3, s104, 0x43e00000
    v_cvt_pk_fp8_f32 v15.l, v7, 0
    v_cvt_pk_fp8_f32 v18.l, v2, 0
    v_maximumminimum_f32 v4, v4, s104, 0x43e00000
    v_maximumminimum_f32 v9, v9, s104, 0x43e00000
    v_cvt_pk_fp8_f32 v21.l, v5, 0
    v_cvt_pk_fp8_f32 v22.l, v8, 0
    v_cvt_pk_fp8_f32 v14.l, v6, 0
    v_cvt_pk_fp8_f32 v19.l, v3, 0
    v_lshlrev_b32_e32 v2, 8, v15
    v_lshlrev_b32_e32 v3, 16, v18
    v_cvt_pk_fp8_f32 v20.l, v4, 0
    v_cvt_pk_fp8_f32 v13.l, v9, 0
    v_lshlrev_b32_e32 v5, 8, v21
    v_lshlrev_b32_e32 v6, 16, v22
    v_perm_b32 v4, v19, v14, 0x40c0c00
    v_and_b32_e32 v2, 0xff00, v2
    v_and_b32_e32 v8, 0xff0000, v3
    v_perm_b32 v7, v13, v20, 0x40c0c00
    v_and_b32_e32 v9, 0xff00, v5
    v_and_b32_e32 v6, 0xff0000, v6
    v_lshl_or_b32 v3, v25, 24, s5
    v_or3_b32 v2, v4, v2, v8
    v_lshl_or_b32 v5, v11, 24, s5
    v_or3_b32 v4, v7, v9, v6
    s_clause 0x1
    global_store_b64 v12, v[2:3], s[6:7] scope:SCOPE_SYS
    global_store_b64 v12, v[4:5], s[6:7] offset:8 scope:SCOPE_SYS
.L_02a34:
    s_or_b32 exec_lo, exec_lo, s4
    v_cmp_eq_u32_e32 vcc_lo, 0, v17
    s_and_b32 s1, s1, vcc_lo
    s_and_b32 s4, s1, s2
    s_and_saveexec_b32 s1, s4
    s_cbranch_execz .L_02a70
    s_load_b64 s[4:5], s[36:37], 0x320 nv
    s_mul_u64 s[6:7], s[70:71], 0x180
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[4:5], s[4:5], s[6:7]
    global_atomic_add_f32 v16, v10, s[4:5] offset:192 scale_offset scope:SCOPE_DEV
.L_02a70:
    s_or_b32 exec_lo, exec_lo, s1
    s_and_b32 s1, s2, exec_lo
    s_cselect_b32 s1, 1, 0
    s_cmp_lg_u32 s1, 1
    s_cbranch_scc1 .L_02ab8
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s1, s0
    s_cbranch_execz .L_02ab4
    v_mov_b32_e32 v3, s8
    v_mov_b32_e32 v2, v195
    v_mov_b32_e32 v4, s3
    global_store_b64 v4, v[2:3], s[48:49] offset:933888 scale_offset scope:SCOPE_SYS
.L_02ab4:
    s_or_b32 exec_lo, exec_lo, s1
.L_02ab8:
    v_min_i32_e32 v238, 0x9f, v198
    s_load_b128 s[4:7], s[80:81], 0x3c8 nv
    v_cmp_gt_i32_e64 s1, 0, v198
    s_add_co_i32 s2, s78, 0x100
    v_lshrrev_b32_e32 v241, 4, v221
    v_mul_hi_i32 v2, 0x66666667, v238
    s_lshl_b32 s9, s78, 4
    v_lshrrev_b32_e32 v234, 2, v1
    v_and_b32_e32 v224, 15, v198
    v_lshlrev_b32_e32 v101, 3, v241
    v_lshlrev_b32_e32 v209, 8, v241
    v_bfe_u32 v231, v198, 5, 2
    v_lshlrev_b32_e32 v102, 3, v198
    v_lshrrev_b32_e32 v3, 31, v2
    v_ashrrev_i32_e32 v2, 2, v2
    v_lshlrev_b32_e32 v239, 4, v224
    v_lshlrev_b32_e32 v194, 11, v231
    v_lshlrev_b32_e32 v240, 2, v231
    v_ashrrev_i32_e32 v103, 31, v102
    v_add_nc_u32_e32 v6, v2, v3
    v_mul_lo_u32 v4, v6, 10
    v_sub_nc_u32_e32 v2, v238, v4
    v_cmp_ne_u32_e32 vcc_lo, v238, v4
    v_ashrrev_i32_e32 v3, 31, v2
    s_and_b32 vcc_lo, s1, vcc_lo
    v_subrev_co_ci_u32_e64 v6, null, 0, v6, vcc_lo
    v_lshlrev_b64_e32 v[2:3], 7, v[2:3]
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[2:3], s[4:5], v[2:3]
    v_mad_nc_i64_i32 v[4:5], 0x5000, s78, v[2:3]
    v_mad_nc_i64_i32 v[2:3], 0x5000, s2, v[2:3]
    v_mad_nc_i64_i32 v[4:5], 0x500, v6, v[4:5]
    v_mad_nc_i64_i32 v[6:7], 0x500, v6, v[2:3]
    v_mov_b32_e32 v2, v1
    global_prefetch_b8 v[4:5], off
    global_prefetch_b8 v[6:7], off
    v_ashrrev_i32_e32 v3, 31, v2
    v_cmp_gt_i32_e32 vcc_lo, 0, v2
    s_load_b128 s[12:15], s[80:81], 0x490 nv
    v_lshrrev_b32_e32 v3, 30, v3
    v_add_nc_u32_e32 v3, v2, v3
    v_and_b32_e32 v4, -4, v3
    v_sub_nc_u32_e32 v5, v2, v4
    v_cmp_ne_u32_e64 s2, v2, v4
    v_ashrrev_i32_e32 v2, 2, v3
    v_lshl_add_u32 v4, v234, 12, s9
    v_lshl_add_u32 v5, v5, 1, v101
    s_and_b32 vcc_lo, vcc_lo, s2
    s_clause 0x1
    global_load_b64 v[18:19], v5, s[24:25] scale_offset
    global_load_b64 v[20:21], v5, s[24:25] offset:8 scale_offset
    v_subrev_co_ci_u32_e64 v2, null, 0, v2, vcc_lo
    v_ashrrev_i32_e32 v5, 31, v4
    v_lshrrev_b32_e32 v6, 4, v4
    v_or_b32_e32 v7, v4, v224
    v_lshl_add_u32 v2, v2, 12, s9
    v_cmp_gt_i32_e32 vcc_lo, 0, v4
    v_ashrrev_i32_e32 v3, 31, v2
    v_lshrrev_b32_e32 v3, 23, v3
    v_add_nc_u32_e32 v3, v2, v3
    v_and_b32_e32 v3, 0xfffffe00, v3
    v_sub_nc_u32_e32 v2, v2, v3
    v_lshrrev_b32_e32 v3, 27, v5
    v_mul_lo_u32 v5, 0x5000, v6
    v_or_b32_e32 v6, v2, v224
    v_add_nc_u32_e32 v3, v7, v3
    v_add_nc_u32_e32 v8, 0xfffffe40, v6
    v_and_b32_e32 v9, 0xffffffe0, v3
    v_or3_b32 v2, v5, v209, v239
    v_ashrrev_i32_e32 v5, 5, v3
    v_lshrrev_b32_e32 v4, 31, v8
    v_cmp_ne_u32_e64 s2, v7, v9
    v_ashrrev_i32_e32 v3, 31, v2
    v_or_b32_e32 v7, 8, v231
    v_add_nc_u32_e32 v4, v8, v4
    s_and_b32 vcc_lo, vcc_lo, s2
    v_add_nc_u64_e32 v[2:3], s[4:5], v[2:3]
    v_subrev_co_ci_u32_e64 v5, null, 0, v5, vcc_lo
    v_and_b32_e32 v9, -2, v4
    v_cmp_gt_i32_e32 vcc_lo, 0x1c0, v6
    v_ashrrev_i32_e32 v4, 1, v4
    v_min_u32_e32 v69, 9, v7
    v_add_nc_u64_e32 v[30:31], v[2:3], v[194:195]
    v_cmp_ne_u32_e64 s2, v8, v9
    v_mul_lo_u32 v5, v5, 40
    s_mov_b32 s4, exec_lo
    v_lshlrev_b32_e32 v194, 11, v69
    s_and_b32 vcc_lo, vcc_lo, s2
    v_subrev_co_ci_u32_e64 v4, null, 0, v4, vcc_lo
    v_add_nc_u64_e32 v[46:47], v[2:3], v[194:195]
    v_add_nc_u32_e32 v22, v5, v240
    v_lshl_add_u32 v58, v69, 2, v5
    v_max_i32_e32 v23, 0, v4
    s_clause 0x3
    global_load_b128 v[2:5], v[30:31], off th:TH_LOAD_NT
    global_load_b128 v[6:9], v[30:31], off offset:512 th:TH_LOAD_NT
    global_load_b128 v[10:13], v[30:31], off offset:1024 th:TH_LOAD_NT
    global_load_b128 v[14:17], v[30:31], off offset:1536 th:TH_LOAD_NT
    v_add_nc_u32_e32 v36, 16, v22
    global_load_b32 v98, v22, s[6:7] th:TH_LOAD_NT
    v_lshlrev_b32_e32 v194, 1, v23
    s_wait_loadcnt 0x6
    v_lshlrev_b64_e32 v[26:27], 6, v[18:19]
    s_wait_loadcnt 0x5
    v_lshlrev_b64_e32 v[34:35], 6, v[20:21]
    s_clause 0x1
    global_load_b128 v[18:21], v[30:31], off offset:8192 th:TH_LOAD_NT
    global_load_b128 v[22:25], v[30:31], off offset:8704 th:TH_LOAD_NT
    v_add_nc_u64_e32 v[42:43], v[26:27], v[194:195]
    v_add_nc_u64_e32 v[44:45], v[34:35], v[194:195]
    s_clause 0x1
    global_load_b128 v[26:29], v[30:31], off offset:9216 th:TH_LOAD_NT
    global_load_b128 v[30:33], v[30:31], off offset:9728 th:TH_LOAD_NT
    global_load_b32 v99, v36, s[6:7] th:TH_LOAD_NT
    s_clause 0x1
    global_load_b128 v[34:37], v[46:47], off th:TH_LOAD_NT
    global_load_b128 v[38:41], v[46:47], off offset:512 th:TH_LOAD_NT
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[50:51], s[12:13], v[42:43]
    v_add_nc_u64_e32 v[52:53], s[14:15], v[42:43]
    v_add_nc_u64_e32 v[54:55], s[12:13], v[44:45]
    v_add_nc_u64_e32 v[56:57], s[14:15], v[44:45]
    s_clause 0x1
    global_load_b128 v[42:45], v[46:47], off offset:1024 th:TH_LOAD_NT
    global_load_b128 v[46:49], v[46:47], off offset:1536 th:TH_LOAD_NT
    global_load_b32 v100, v58, s[6:7] th:TH_LOAD_NT
    global_load_u16 v106, v[50:51], off
    global_load_u16 v107, v[52:53], off

// ==== attention: first product, query and value side (A) ====
    global_load_u16 v104, v[54:55], off
    global_load_u16 v105, v[56:57], off
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    s_load_b64 s[2:3], s[36:37], 0x328 nv
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[2:3], s[2:3], 0x6000
    global_load_b64 v[50:51], v198, s[2:3] scale_offset scope:SCOPE_SYS
    v_add_nc_u64_e32 v[64:65], s[2:3], v[102:103]
    s_wait_loadcnt 0x0
    v_bitop3_b32 v50, s8, 0xffffff, v51 bitop3:0x48
    v_cmpx_ne_u32_e32 0, v50
    s_cbranch_execz .L_02eb8
    s_mov_b32 s6, 0
    s_mov_b32 s5, 0
.L_02e6c:
    s_sleep 1
    global_load_b64 v[50:51], v[64:65], off scope:SCOPE_SYS
    s_add_co_i32 s7, s6, 1
    s_cmp_gt_u32 s6, 0x1fffffe
    s_cselect_b32 s6, -1, 0
    s_wait_loadcnt 0x0
    v_bitop3_b32 v50, s8, 0xffffff, v51 bitop3:0x48
    v_cmp_eq_u32_e32 vcc_lo, 0, v50
    s_or_b32 s6, s6, vcc_lo
    s_and_b32 s6, exec_lo, s6
    s_or_b32 s5, s6, s5
    s_mov_b32 s6, s7
    s_and_not1_b32 exec_lo, exec_lo, s5
    s_cbranch_execnz .L_02e6c
.L_02eb8:
    s_or_b32 exec_lo, exec_lo, s4
    v_add_nc_u32_e32 v235, 0x600, v198
    s_clause 0x5
    global_load_b64 v[62:63], v[64:65], off scope:SCOPE_SYS
    global_load_b64 v[60:61], v[64:65], off offset:2048 scope:SCOPE_SYS
    global_load_b64 v[58:59], v[64:65], off offset:4096 scope:SCOPE_SYS
    global_load_b64 v[56:57], v[64:65], off offset:6144 scope:SCOPE_SYS
    global_load_b64 v[54:55], v[64:65], off offset:8192 scope:SCOPE_SYS
    global_load_b64 v[50:51], v[64:65], off offset:10240 scope:SCOPE_SYS
    v_lshrrev_b32_e32 v232, 5, v198
    s_ashr_i32 s79, s78, 31
    s_mov_b32 s75, s41
    v_cmp_gt_i32_e32 vcc_lo, 0x640, v235
    s_mov_b32 s4, exec_lo
    v_cndmask_b32_e32 v70, v198, v235, vcc_lo
    global_load_b64 v[52:53], v70, s[2:3] scale_offset scope:SCOPE_SYS
    s_wait_loadcnt 0x5
    v_bitop3_b32 v66, s8, v63, v61 bitop3:0x7e
    s_wait_loadcnt 0x4
    v_xor_b32_e32 v67, s8, v59
    s_wait_loadcnt 0x3
    v_xor_b32_e32 v71, s8, v57
    s_wait_loadcnt 0x2
    v_xor_b32_e32 v72, s8, v55
    s_wait_loadcnt 0x1
    v_xor_b32_e32 v73, s8, v51
    v_or3_b32 v66, v66, v67, v71
    v_or3_b32 v66, v66, v72, v73
    s_wait_loadcnt 0x0
    v_xor_b32_e32 v67, s8, v53
    v_bitop3_b32 v66, v66, 0xffffff, v67 bitop3:0xc8
    v_cmpx_ne_u32_e32 0, v66
    s_cbranch_execz .L_0307c
    v_lshlrev_b32_e32 v50, 3, v70
    s_mov_b32 s5, 0
    v_ashrrev_i32_e32 v51, 31, v50
    v_add_nc_u64_e32 v[66:67], s[2:3], v[50:51]
    s_mov_b64 s[2:3], 0
.L_02fa4:
    s_sleep 1
    s_clause 0x5
    global_load_b64 v[62:63], v[64:65], off scope:SCOPE_SYS
    global_load_b64 v[60:61], v[64:65], off offset:2048 scope:SCOPE_SYS
    global_load_b64 v[58:59], v[64:65], off offset:4096 scope:SCOPE_SYS
    global_load_b64 v[56:57], v[64:65], off offset:6144 scope:SCOPE_SYS
    global_load_b64 v[54:55], v[64:65], off offset:8192 scope:SCOPE_SYS
    global_load_b64 v[50:51], v[64:65], off offset:10240 scope:SCOPE_SYS
    global_load_b64 v[52:53], v[66:67], off scope:SCOPE_SYS
    v_cmp_lt_u64_e64 s6, 0x8f0d17e, s[2:3]
    s_add_nc_u64 s[2:3], s[2:3], 1
    s_wait_loadcnt 0x5
    v_bitop3_b32 v71, s8, v63, v61 bitop3:0x7e
    s_wait_loadcnt 0x4
    v_xor_b32_e32 v72, s8, v59
    s_wait_loadcnt 0x3
    v_xor_b32_e32 v73, s8, v57
    s_wait_loadcnt 0x2
    v_xor_b32_e32 v74, s8, v55
    s_wait_loadcnt 0x1
    v_xor_b32_e32 v75, s8, v51
    v_or3_b32 v71, v71, v72, v73
    s_wait_loadcnt 0x0
    v_xor_b32_e32 v72, s8, v53
    v_or3_b32 v71, v71, v74, v75
    v_bitop3_b32 v71, v71, 0xffffff, v72 bitop3:0xc8
    v_cmp_eq_u32_e32 vcc_lo, 0, v71
    s_or_b32 s6, s6, vcc_lo
    s_and_b32 s6, exec_lo, s6
    s_or_b32 s5, s6, s5
    s_and_not1_b32 exec_lo, exec_lo, s5
    s_cbranch_execnz .L_02fa4
    s_or_b32 exec_lo, exec_lo, s5
.L_0307c:
    s_or_b32 exec_lo, exec_lo, s4
    v_lshrrev_b32_e32 v64, 29, v68
    v_add_nc_u32_e32 v230, 0x100, v198
    v_add_nc_u32_e32 v229, 0x200, v198
    s_movk_i32 s2, 0xf0
    v_add_nc_u32_e32 v228, 0x300, v198
    v_add_nc_u32_e32 v64, v198, v64
    v_ashrrev_i32_e32 v65, 31, v230
    v_ashrrev_i32_e32 v68, 31, v229
    v_cmp_gt_i32_e64 s4, 0, v230
    v_add_nc_u32_e32 v237, 0x400, v198
    v_and_b32_e32 v66, -8, v64
    v_lshrrev_b32_e32 v65, 29, v65
    v_lshrrev_b32_e32 v68, 29, v68
    v_ashrrev_i32_e32 v64, 3, v64
    v_add_nc_u32_e32 v67, 0x4040, v222
    v_cmp_ne_u32_e32 vcc_lo, v198, v66
    v_add_nc_u32_e32 v65, v230, v65
    v_sub_nc_u32_e32 v66, v198, v66
    v_add_nc_u32_e32 v68, v229, v68
    v_lshrrev_b32_e32 v63, 24, v63
    s_and_b32 s3, s1, vcc_lo
    v_and_b32_e32 v72, -8, v65
    v_cndmask_b32_e64 v71, 0, 1, s3
    v_mad_u32 v73, v66, s2, 0x5a80
    v_add_nc_u32_e32 v74, 0x6200, v66
    v_ashrrev_i32_e32 v65, 3, v65
    v_cmp_ne_u32_e32 vcc_lo, v230, v72
    v_sub_nc_u32_e32 v64, v64, v71
    v_and_b32_e32 v72, -8, v68
    v_cmp_gt_i32_e64 s3, 0, v229
    v_ashrrev_i32_e32 v68, 3, v68
    s_and_b32 vcc_lo, s4, vcc_lo
    v_lshl_add_u32 v71, v64, 2, v74
    v_add_nc_u32_e32 v64, v73, v64
    v_subrev_co_ci_u32_e64 v65, null, 0, v65, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 4, v66
    v_cmp_ne_u32_e64 s2, v229, v72
    v_ashrrev_i32_e32 v66, 31, v228
    v_lshrrev_b32_e32 v61, 24, v61
    v_add_nc_u32_e32 v236, 0x500, v198
    v_cndmask_b32_e32 v64, v64, v71, vcc_lo
    v_lshl_add_u32 v71, v65, 2, v74
    v_add_nc_u32_e32 v65, v73, v65
    s_and_b32 s2, s3, s2
    v_lshrrev_b32_e32 v66, 29, v66
    v_subrev_co_ci_u32_e64 v68, null, 0, v68, s2
    v_cndmask_b32_e32 v65, v65, v71, vcc_lo
    v_add_nc_u32_e32 v64, 0, v64
    ds_store_b32 v67, v62
    ds_store_b8 v64, v63
    v_add_nc_u32_e32 v63, 0, v65
    v_lshl_add_u32 v64, v68, 2, v74
    v_add_nc_u32_e32 v65, v73, v68
    v_ashrrev_i32_e32 v68, 31, v237
    v_add_nc_u32_e32 v62, v228, v66
    ds_store_b32 v67, v60 offset:1024
    ds_store_b8 v63, v61
    v_cndmask_b32_e32 v60, v65, v64, vcc_lo
    v_lshrrev_b32_e32 v61, 29, v68
    v_and_b32_e32 v66, -8, v62
    v_cmp_gt_i32_e64 s2, 0, v228
    v_lshrrev_b32_e32 v59, 24, v59
    v_add_nc_u32_e32 v60, 0, v60
    v_add_nc_u32_e32 v61, v237, v61
    v_cmp_ne_u32_e64 s5, v228, v66
    v_ashrrev_i32_e32 v62, 3, v62
    ds_store_b32 v67, v58 offset:2048
    ds_store_b8 v60, v59
    v_and_b32_e32 v58, -8, v61
    s_and_b32 s5, s2, s5
    v_ashrrev_i32_e32 v59, 31, v236
    v_subrev_co_ci_u32_e64 v62, null, 0, v62, s5
    v_cmp_ne_u32_e64 s5, v237, v58
    v_ashrrev_i32_e32 v58, 31, v70
    v_lshrrev_b32_e32 v59, 29, v59
    v_cmp_gt_i32_e64 s6, 0, v237
    v_ashrrev_i32_e32 v61, 3, v61
    ds_store_b32 v67, v56 offset:3072
    v_lshrrev_b32_e32 v58, 29, v58
    v_add_nc_u32_e32 v59, v236, v59
    s_and_b32 s5, s6, s5
    v_cmp_gt_i32_e64 s6, 0, v236
    v_subrev_co_ci_u32_e64 v61, null, 0, v61, s5
    v_add_nc_u32_e32 v58, v70, v58
    v_and_b32_e32 v56, -8, v59
    v_cmp_gt_i32_e64 s8, 0, v70
    v_lshl_add_u32 v60, v62, 2, v74
    v_add_nc_u32_e32 v62, v73, v62
    v_and_b32_e32 v63, -8, v58
    v_cmp_ne_u32_e64 s5, v236, v56
    v_ashrrev_i32_e32 v56, 3, v59
    v_ashrrev_i32_e32 v58, 3, v58
    v_cndmask_b32_e32 v60, v62, v60, vcc_lo
    v_cmp_ne_u32_e64 s7, v70, v63
    s_and_b32 s5, s6, s5
    v_lshl_add_u32 v62, v61, 2, v74
    v_subrev_co_ci_u32_e64 v56, null, 0, v56, s5
    s_and_b32 s5, s8, s7
    v_add_nc_u32_e32 v61, v73, v61
    v_subrev_co_ci_u32_e64 v58, null, 0, v58, s5
    v_lshl_add_u32 v59, v56, 2, v74
    v_add_nc_u32_e32 v56, v73, v56
    v_add_nc_u32_e32 v60, 0, v60
    v_lshrrev_b32_e32 v57, 24, v57
    v_cndmask_b32_e32 v61, v61, v62, vcc_lo
    v_lshl_add_u32 v62, v58, 2, v74
    v_add_nc_u32_e32 v58, v73, v58
    v_cndmask_b32_e32 v56, v56, v59, vcc_lo
    ds_store_b8 v60, v57
    ds_store_b32 v67, v54 offset:4096
    v_add_nc_u32_e32 v54, 0, v61
    v_cndmask_b32_e32 v57, v58, v62, vcc_lo
    v_lshrrev_b32_e32 v55, 24, v55
    v_add_nc_u32_e32 v56, 0, v56
    v_lshrrev_b32_e32 v51, 24, v51
    v_lshl_add_u32 v58, v70, 2, 0x4040
    v_add_nc_u32_e32 v57, 0, v57
    v_lshrrev_b32_e32 v53, 24, v53
    ds_store_b8 v54, v55
    ds_store_b32 v67, v50 offset:5120
    ds_store_b8 v56, v51
    ds_store_b32 v58, v52
    ds_store_b8 v57, v53
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_min_i32_e32 v226, 7, v221
    s_mov_b32 s5, exec_lo
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 4, v1
    s_cbranch_execz .L_03518
    v_mad_u32_u24 v54, v226, 20, 0
    v_mad_u32_u24 v58, v221, 20, 0
    v_cmp_gt_u32_e32 vcc_lo, 8, v221
    v_add_nc_u32_e32 v52, 0x6400, v54
    v_add_nc_u32_e32 v56, 0x6000, v58
    ds_load_2addr_b32 v[50:51], v52 offset0:32 offset1:33
    ds_load_2addr_b32 v[52:53], v52 offset0:34 offset1:35
    ds_load_b32 v59, v54 offset:25744
    ds_load_2addr_b32 v[54:55], v56 offset0:128 offset1:129
    ds_load_2addr_b32 v[56:57], v56 offset0:130 offset1:131
    ds_load_b32 v58, v58 offset:25104
    s_wait_dscnt 0x5
    v_cndmask_b32_e32 v50, 0, v50, vcc_lo
    v_cndmask_b32_e32 v51, 0, v51, vcc_lo
    s_wait_dscnt 0x4
    v_cndmask_b32_e32 v52, 0, v52, vcc_lo
    v_cndmask_b32_e32 v53, 0, v53, vcc_lo
    s_wait_dscnt 0x3
    v_cndmask_b32_e32 v59, 0, v59, vcc_lo
    s_wait_dscnt 0x2
    v_add_f32_e32 v50, v54, v50
    v_add_f32_e32 v51, v55, v51
    s_wait_dscnt 0x1
    v_add_f32_e32 v52, v56, v52
    v_add_f32_e32 v53, v57, v53
    s_wait_dscnt 0x0
    v_add_f32_e32 v54, v58, v59
    v_permlanex16_b32 v55, v50, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v56, v51, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v57, v52, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v58, v53, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v59, v54, vcc_hi, 0xfedcba98
    v_add_f32_e32 v50, v50, v55
    v_add_f32_e32 v51, v51, v56
    v_add_f32_e32 v52, v52, v57
    v_add_f32_e32 v53, v53, v58
    v_add_f32_e32 v54, v54, v59
    v_add_f32_dpp v50, v50, v50 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v51, v51, v51 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v52, v52, v52 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v53, v53, v53 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v54, v54, v54 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v50, v50, v50 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v51, v51, v51 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v55, v52, v52 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v53, v53, v53 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v56, v54, v54 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v50, v50, v50 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v52, v51, v51 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v51, v55, v55 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v54, v53, v53 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v53, v56, v56 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v55, v50 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v57, v52 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v56, v51 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v59, v54 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v58, v53 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_cmp_eq_u32_e32 vcc_lo, 0, v221
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_03518
    v_add_f32_e32 v52, v52, v57
    v_add_f32_e32 v50, v50, v55
    v_add_nc_u32_e64 v55, 0x4000, 0
    v_add_f32_e32 v54, v54, v59
    v_add_f32_e32 v51, v51, v56
    v_add_f32_e32 v53, v53, v58
    ds_store_2addr_b32 v55, v50, v52 offset1:1
    ds_store_2addr_b32 v55, v51, v54 offset0:2 offset1:3
    ds_store_2addr_b32 v55, v53, v195 offset0:4 offset1:5
.L_03518:
    s_or_b32 exec_lo, exec_lo, s5
    v_mul_u32_u24_e32 v50, 20, v231
    v_min_u32_e32 v227, 4, v224
    .p2align 8
    v_and_b32_e32 v208, 16, v198
    v_cmp_gt_u32_e32 vcc_lo, 2, v231
    v_or_b32_e32 v50, 0x5e40, v50
    v_mad_u32_u24 v52, v69, 20, v227
    v_mad_u32_u24 v51, v231, 20, v227
    v_or_b32_e32 v53, 0x5e40, v227
    v_add_nc_u32_e32 v50, v50, v227
    v_lshl_add_u32 v52, v52, 5, 0x4040
    v_lshl_add_u32 v51, v51, 5, 0x4040
    ds_load_u8 v58, v50
    ds_load_u8 v59, v50 offset:5
    ds_load_u8 v60, v50 offset:10
    ds_load_u8 v61, v50 offset:15
    ds_load_u8 v66, v50 offset:85
    ds_load_u8 v67, v50 offset:95
    ds_load_u8 v68, v50 offset:90
    ds_load_u8 v70, v50 offset:80
    v_or_b32_e32 v71, v52, v208
    v_mad_u32_u24 v50, v69, 20, v53
    v_or_b32_e32 v62, v51, v208
    v_add_nc_u32_e32 v78, v51, v208
    ds_load_b128 v[82:85], v71
    ds_load_u8 v108, v50
    ds_load_u8 v109, v50 offset:5
    ds_load_u8 v110, v50 offset:10
    ds_load_u8 v111, v50 offset:15
    ds_load_b128 v[50:53], v62
    ds_load_b128 v[54:57], v62 offset:160
    ds_load_b128 v[86:89], v71 offset:160
    ds_load_b128 v[90:93], v71 offset:320
    s_wait_dscnt 0xf
    v_perm_b32 v69, v58, v59, 0xc0c0004
    s_wait_dscnt 0xd
    v_perm_b32 v72, v60, v61, 0xc0c0004
    ds_load_b128 v[58:61], v62 offset:320
    ds_load_b128 v[62:65], v62 offset:480
    ds_load_b128 v[94:97], v71 offset:480
    s_wait_dscnt 0xb
    v_cndmask_b32_e32 v82, 0, v82, vcc_lo
    v_perm_b32 v113, v68, v67, 0xc0c0004
    v_perm_b32 v112, v70, v66, 0xc0c0004
    v_lshl_or_b32 v103, v72, 16, v69
    ds_load_b128 v[66:69], v78 offset:2560
    ds_load_b128 v[70:73], v78 offset:2720
    ds_load_b128 v[74:77], v78 offset:2880
    ds_load_b128 v[78:81], v78 offset:3040
    s_wait_dscnt 0xd
    v_perm_b32 v108, v108, v109, 0xc0c0004
    s_wait_dscnt 0xb
    v_perm_b32 v109, v110, v111, 0xc0c0004
    v_lshl_or_b32 v116, v113, 16, v112
    v_cndmask_b32_e32 v83, 0, v83, vcc_lo
    v_cndmask_b32_e32 v84, 0, v84, vcc_lo
    v_cndmask_b32_e32 v85, 0, v85, vcc_lo
    s_wait_dscnt 0x8
    v_cndmask_b32_e32 v86, 0, v86, vcc_lo
    v_cndmask_b32_e32 v87, 0, v87, vcc_lo
    v_cndmask_b32_e32 v88, 0, v88, vcc_lo
    v_cndmask_b32_e32 v89, 0, v89, vcc_lo
    s_wait_dscnt 0x7
    v_cndmask_b32_e32 v90, 0, v90, vcc_lo
    v_cndmask_b32_e32 v91, 0, v91, vcc_lo
    v_cndmask_b32_e32 v92, 0, v92, vcc_lo
    v_cndmask_b32_e32 v93, 0, v93, vcc_lo
    s_wait_dscnt 0x4
    v_cndmask_b32_e32 v94, 0, v94, vcc_lo
    v_cndmask_b32_e32 v95, 0, v95, vcc_lo
    v_cndmask_b32_e32 v96, 0, v96, vcc_lo
    v_cndmask_b32_e32 v97, 0, v97, vcc_lo
    v_lshl_or_b32 v117, v109, 16, v108
    v_wmma_scale_f32_16x16x128_f8f6f4 v[108:115], v[50:65], v[2:17], 0, v103, v98
    s_mov_b32 s7, 2
    v_and_b32_e32 v233, 0x1ff, v198
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[108:115], v[66:81], v[18:33], v[108:115], v116, v99
    v_nop
    v_nop
    v_lshlrev_b32_e32 v2, 5, v233
    v_add_nc_u32_e32 v225, 0, v2
    v_wmma_scale_f32_16x16x128_f8f6f4 v[108:115], v[82:97], v[34:49], v[108:115], v117, v100
    ds_store_b128 v225, v[112:115] offset:16
    ds_store_b128 v225, v[108:111]
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_mov_b32_e32 v2, v1
    s_barrier_wait 1
    v_ashrrev_i32_e32 v3, 31, v2
    v_lshrrev_b32_e32 v3, 30, v3
    v_add_nc_u32_e32 v7, v2, v3
    v_and_b32_e32 v3, 0x7ffffffc, v7
    v_sub_nc_u32_e32 v3, v2, v3
    v_lshlrev_b32_e32 v6, 1, v3
    v_add_nc_u32_e32 v3, v6, v101
    v_or_b32_e32 v4, 1, v3
    v_min_i32_e32 v5, 5, v3
    v_min_i32_e32 v4, 5, v4
    v_lshl_add_u32 v5, v5, 2, 0x4000
    v_lshl_add_u32 v4, v4, 2, 0x4000
    ds_load_b32 v5, v5
    ds_load_b32 v4, v4
    s_cmp_lt_i32 s7, 1
    s_cbranch_scc1 .L_03c58
    v_ashrrev_i32_e32 v7, 2, v7
    s_wait_dscnt 0x1
    v_div_scale_f32 v10, null, 0x44a00000, 0x44a00000, v5
    v_cmp_gt_i32_e32 vcc_lo, 0, v2
    v_lshlrev_b32_e32 v8, 2, v7
    v_rcp_f32_e32 v11, v10
    v_cmp_ne_u32_e64 s5, v2, v8
    v_lshlrev_b32_e32 v2, 3, v221
    s_and_b32 vcc_lo, vcc_lo, s5
    s_cmp_eq_u32 s7, 1
    v_subrev_co_ci_u32_e64 v12, null, 0, v7, vcc_lo
    v_fma_f32 v7, -v10, v11, 1.0
    v_div_scale_f32 v13, vcc_lo, v5, 0x44a00000, v5
    v_lshl_or_b32 v2, v12, 10, v2
    v_fmac_f32_e32 v11, v7, v11
    v_add_nc_u32_e32 v2, v6, v2
    v_mul_f32_e32 v14, v13, v11
    v_lshl_add_u32 v8, v2, 2, 0
    v_fma_f32 v9, -v10, v14, v13
    ds_load_2addr_stride64_b32 v[6:7], v8 offset1:4
    v_fmac_f32_e32 v14, v9, v11
    ds_load_2addr_stride64_b32 v[8:9], v8 offset0:8 offset1:12
    v_fma_f32 v10, -v10, v14, v13
    v_div_fmas_f32 v10, v10, v11, v14
    v_div_fixup_f32 v5, v10, 0x44a00000, v5
    s_wait_dscnt 0x1
    v_add_f32_e32 v6, v6, v7
    v_lshl_add_u32 v7, v12, 12, s9
    v_add_f32_e32 v5, 0x1e3ce508, v5
    s_load_b64 s[8:9], s[36:37], 0x340 nv
    s_wait_dscnt 0x0
    v_add_f32_e32 v6, v6, v8
    v_rsq_f32_e32 v5, v5
    v_add_f32_e32 v6, v6, v9
    v_ashrrev_i32_e32 v9, 31, v7
    v_mul_f32_e32 v8, v5, v6
    v_lshrrev_b32_e32 v9, 23, v9
    v_fma_mixlo_bf16 v5, v5, v6, neg(0)
    v_and_b32_e32 v6, 1, v198
    v_cvt_pk_bf16_f32_e64_dpp v10, v8, s0 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_nc_u32_e32 v9, v7, v9
    v_fma_mix_f32_bf16 v5, v106, v5, neg(0) op_sel_hi:[1,1,0]
    v_cmp_eq_u32_e64 s5, 0, v6
    v_fma_mix_f32_bf16 v10, v107, v10, neg(0) op_sel_hi:[1,1,0]
    v_and_b32_e32 v9, 0xfffffe00, v9
    v_cndmask_b32_e64 v6, v10, -v10, s5
    v_sub_nc_u32_e32 v9, v7, v9
    v_add_f32_e32 v5, v5, v6
    v_cmp_lt_i32_e64 s6, 0x1bf, v9
    v_or_b32_e32 v6, v7, v224
    v_cndmask_b32_e64 v5, v8, v5, s6
    v_lshl_add_u32 v3, v3, 13, v6
    v_cvt_pk_bf16_f32 v5, v5, s0
    s_wait_kmcnt 0x0
    global_store_b16 v3, v5, s[8:9] scale_offset scope:SCOPE_DEV
    s_cbranch_scc1 .L_03c58
    v_div_scale_f32 v5, null, 0x44a00000, 0x44a00000, v4
    s_cmp_eq_u32 s7, 2
    v_rcp_f32_e32 v6, v5
    v_nop
    v_fma_f32 v7, -v5, v6, 1.0
    v_fmac_f32_e32 v6, v7, v6
    v_div_scale_f32 v7, vcc_lo, v4, 0x44a00000, v4
    v_mul_f32_e32 v8, v7, v6
    v_fma_f32 v9, -v5, v8, v7
    v_fmac_f32_e32 v8, v9, v6
    v_fma_f32 v5, -v5, v8, v7
    v_mov_b16_e32 v7.l, v105.l
    v_div_fmas_f32 v5, v5, v6, v8
    v_mov_b16_e32 v6.l, v104.l
    v_div_fixup_f32 v4, v5, 0x44a00000, v4
    v_add_f32_e32 v4, 0x1e3ce508, v4
    v_rsq_f32_e32 v5, v4
    v_nop
    v_lshlrev_b32_e32 v4, 16, v6
    v_lshlrev_b32_e32 v6, 16, v7
    s_cbranch_scc1 .L_03bc8
    s_add_co_i32 s11, s7, -1
    s_mov_b32 s20, 0
    s_and_b32 s21, s11, -2
    s_mov_b32 s7, 1
.L_03a9c:
    v_add_nc_u32_e32 v7, s7, v2
    v_lshl_add_u32 v13, s7, 13, v3
    s_add_co_i32 s20, s20, 2
    s_add_co_i32 s7, s7, 2
    s_cmp_lg_u32 s20, s21
    v_lshl_add_u32 v12, v7, 2, 0
    ds_load_2addr_stride64_b32 v[8:9], v12 offset1:4
    ds_load_2addr_stride64_b32 v[10:11], v12 offset0:8 offset1:12
    s_wait_dscnt 0x1
    v_add_f32_e32 v7, v8, v9
    s_wait_dscnt 0x0
    v_add_f32_e32 v7, v7, v10
    v_add_nc_u32_e32 v10, 4, v12
    v_add_f32_e32 v7, v7, v11
    v_mul_f32_e32 v8, v5, v7
    v_fma_mixlo_bf16 v7, v5, v7, neg(0)
    v_cvt_pk_bf16_f32_e64_dpp v9, v8, s0 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_fma_mix_f32_bf16 v7, v7, v4, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v9, v9, v6, neg(0) op_sel_hi:[1,0,0]
    v_cndmask_b32_e64 v9, v9, -v9, s5
    v_add_f32_e32 v7, v7, v9
    v_cndmask_b32_e64 v7, v8, v7, s6
    v_cvt_pk_bf16_f32 v7, v7, s0
    global_store_b16 v13, v7, s[8:9] scale_offset scope:SCOPE_DEV
    ds_load_2addr_stride64_b32 v[8:9], v10 offset1:4
    ds_load_2addr_stride64_b32 v[10:11], v10 offset0:8 offset1:12
    s_wait_dscnt 0x1
    v_add_f32_e32 v7, v8, v9
    s_wait_dscnt 0x0
    v_add_f32_e32 v7, v7, v10
    v_add_f32_e32 v7, v7, v11
    v_mul_f32_e32 v8, v5, v7
    v_fma_mixlo_bf16 v7, v5, v7, neg(0)
    v_cvt_pk_bf16_f32_e64_dpp v9, v8, s0 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_fma_mix_f32_bf16 v7, v7, v4, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v9, v9, v6, neg(0) op_sel_hi:[1,0,0]
    v_cndmask_b32_e64 v9, v9, -v9, s5

// ==== attention: query rows (C) (1/2) ====
    v_add_f32_e32 v7, v7, v9
    v_cndmask_b32_e64 v7, v8, v7, s6
    v_add_nc_u32_e32 v8, 0x2000, v13
    v_cvt_pk_bf16_f32 v7, v7, s0
    global_store_b16 v8, v7, s[8:9] scale_offset scope:SCOPE_DEV
    s_cbranch_scc1 .L_03a9c
    s_bitcmp1_b32 s11, 0
    s_cselect_b32 s11, -1, 0
    s_and_b32 vcc_lo, exec_lo, s11
    s_cbranch_vccnz .L_03bd0
    s_branch .L_03c58
.L_03bc8:
    s_mov_b32 s7, 1
    s_cbranch_execz .L_03c58
.L_03bd0:
    v_add_nc_u32_e32 v2, s7, v2
    v_lshl_add_u32 v3, s7, 13, v3
    v_lshl_add_u32 v2, v2, 2, 0
    ds_load_2addr_stride64_b32 v[8:9], v2 offset1:4
    ds_load_2addr_stride64_b32 v[10:11], v2 offset0:8 offset1:12
    s_wait_dscnt 0x1
    v_add_f32_e32 v2, v8, v9
    s_wait_dscnt 0x0
    v_add_f32_e32 v2, v2, v10
    v_add_f32_e32 v2, v2, v11
    v_mul_f32_e32 v7, v5, v2
    v_fma_mixlo_bf16 v2, v5, v2, neg(0)
    v_cvt_pk_bf16_f32_e64_dpp v8, v7, s0 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_fma_mix_f32_bf16 v2, v2, v4, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v5, v8, v6, neg(0) op_sel_hi:[1,0,0]
    v_cndmask_b32_e64 v4, v5, -v5, s5
    v_add_f32_e32 v2, v2, v4
    v_cndmask_b32_e64 v2, v7, v2, s6
    v_cvt_pk_bf16_f32 v2, v2, s0
    global_store_b16 v3, v2, s[8:9] scale_offset scope:SCOPE_DEV
.L_03c58:
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_or_b32 s44, s17, 0x80000007
    s_barrier_wait 1
    s_and_saveexec_b32 s5, s0
    s_cbranch_execz .L_03c94
    v_mov_b32_e32 v3, s44
    v_mov_b32_e32 v2, v195
    s_lshl_b64 s[6:7], s[78:79], 3
    s_add_nc_u64 s[6:7], s[48:49], s[6:7]
    global_store_b64 v195, v[2:3], s[6:7] offset:942080 scope:SCOPE_SYS
.L_03c94:
    s_or_b32 exec_lo, exec_lo, s5
    s_lshr_b32 s5, s79, 28
    s_or_b32 s20, s17, 0x80000004
    s_add_co_i32 s5, s78, s5
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_and_b32 s6, s5, -16
    s_ashr_i32 s5, s5, 4
    s_cmp_lg_u32 s78, s6
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_cselect_b32 s7, -1, 0
    s_cmp_lt_i32 s78, 0
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_cselect_b32 s8, -1, 0
    s_and_b32 s7, s8, s7
    s_sub_co_ci_u32 s22, s5, 0
    s_sub_co_i32 s21, s78, s6
    s_cmp_gt_i32 s22, 4
    s_cbranch_scc1 .L_05d14
    s_load_b64 s[6:7], s[80:81], 0x408 nv
    v_bfe_u32 v31, v198, 5, 3
    v_mov_b32_e32 v2, s22
    v_lshlrev_b32_e32 v35, 1, v31
    v_cmp_eq_u32_e32 vcc_lo, 0, v31
    v_or_b32_e32 v36, v35, v241
    global_load_b64 v[2:3], v2, s[24:25] scale_offset
    s_wait_kmcnt 0x0
    global_load_b32 v34, v36, s[6:7] scale_offset
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    s_and_saveexec_b32 s8, vcc_lo
    s_cbranch_execz .L_03dd8
    s_wait_dscnt 0x0
    v_min_i32_e32 v4, 1, v221
    s_or_b32 s9, s17, 0x80000008
    global_load_b64 v[6:7], v4, s[48:49] offset:950272 scale_offset scope:SCOPE_SYS
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e64 s5, s9, v7
    s_and_b32 exec_lo, exec_lo, s5
    s_cbranch_execz .L_03dd8
    v_lshlrev_b32_e32 v194, 3, v4
    s_mov_b64 s[6:7], 0
    s_mov_b32 s11, 0
    v_add_nc_u64_e32 v[4:5], s[48:49], v[194:195]
    v_add_nc_u64_e32 v[4:5], 0xe8000, v[4:5]
.L_03d98:
    s_sleep 1
    global_load_b64 v[6:7], v[4:5], off scope:SCOPE_SYS
    v_cmp_lt_u64_e64 s23, 0x8f0d17e, s[6:7]
    s_add_nc_u64 s[6:7], s[6:7], 1
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e64 s5, s9, v7
    s_or_b32 s5, s23, s5
    s_and_b32 s5, exec_lo, s5
    s_or_b32 s11, s5, s11
    s_and_not1_b32 exec_lo, exec_lo, s11
    s_cbranch_execnz .L_03d98
.L_03dd8:
    s_or_b32 exec_lo, exec_lo, s8
    s_lshl_b32 s23, s21, 5
    s_wait_loadcnt 0x1
    v_lshlrev_b64_e32 v[2:3], 6, v[2:3]
    s_max_i32 s5, s23, 0x1c0
    s_wait_dscnt 0x0
    s_addk_co_i32 s5, 0xfe40
    s_barrier_signal 2
    v_and_or_b32 v194, v222, 28, s5
    v_and_b32_e32 v37, 0xff, v198
    s_cmp_gt_i32 s21, 3
    v_add_nc_u64_e32 v[2:3], v[2:3], v[194:195]
    s_wait_dscnt 0x0
    v_add_nc_u64_e32 v[4:5], s[12:13], v[2:3]
    v_add_nc_u64_e32 v[2:3], s[14:15], v[2:3]
    s_barrier_wait 1
    global_load_b32 v32, v[4:5], off
    global_load_b32 v33, v[2:3], off
    s_cbranch_scc1 .L_0581c
    s_mov_b32 s6, exec_lo
    v_cmpx_gt_u32_e32 40, v37
    s_cbranch_execz .L_03f20
    s_load_b64 s[8:9], s[36:37], 0x1d8 nv
    s_lshl_b32 s5, s22, 2
    v_mad_u32 v5, s21, 40, v37
    v_mov_b32_e32 v3, s5
    s_wait_kmcnt 0x0
    s_clause 0x2
    global_load_b32 v2, v3, s[8:9] offset:4 scale_offset
    global_load_b32 v4, v3, s[8:9] offset:12 scale_offset
    global_load_b32 v3, v3, s[8:9] scale_offset
    s_wait_loadcnt 0x2
    v_add_nc_u32_e32 v6, -1, v2
    v_cmp_lt_i32_e64 s5, 0, v2
    v_minmax_i32 v5, v5, v6, 0
    s_wait_loadcnt 0x0
    v_add_nc_u32_e32 v3, v5, v3
    v_mul_hi_i32 v5, 0xf6603d99, v3
    v_add_nc_u32_e32 v5, v5, v3
    v_lshrrev_b32_e32 v6, 31, v5
    v_ashrrev_i32_e32 v5, 7, v5
    v_add_nc_u32_e32 v5, v5, v6
    v_mul_lo_u32 v5, 0x85, v5
    v_sub_nc_u32_e32 v3, v3, v5
    v_add3_u32 v3, v4, s10, v3
    v_lshlrev_b32_e32 v4, 2, v37
    v_lshl_or_b32 v3, v3, 1, 1
    v_add3_u32 v4, 0, v4, 0x12100
    v_cndmask_b32_e64 v3, 1, v3, s5
    v_cmp_eq_u32_e64 s5, 0, v37
    ds_store_b32 v4, v3
    s_and_b32 exec_lo, exec_lo, s5
    ds_store_b32 v215, v2

// ==== attention: window KV rows ====
.L_03f20:
    s_or_b32 exec_lo, exec_lo, s6
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_lshlrev_b32_e32 v38, 2, v31
    v_lshlrev_b32_e32 v194, 4, v221
    v_mov_b32_e32 v7, v195
    v_and_b32_e32 v10, 28, v198
    v_mov_b32_e32 v11, v195
    v_or_b32_e32 v2, 0x12100, v38
    v_or_b32_e32 v4, 64, v2
    v_or_b32_e32 v3, 32, v2
    v_or_b32_e32 v6, 0x60, v2
    s_barrier_wait 1
    ds_load_b32 v5, v2
    v_or_b32_e32 v2, 0x80, v2
    ds_load_b32 v4, v4
    ds_load_b32 v9, v6
    ds_load_b32 v39, v2
    ds_load_b32 v8, v3
    s_load_b256 s[24:31], s[80:81], 0x5f8 nv
    v_lshlrev_b32_e32 v2, 3, v221
    v_mov_b32_e32 v3, v195
    v_lshrrev_b32_e32 v6, 1, v198
    v_and_b32_e32 v6, 12, v6
    s_wait_dscnt 0x4
    v_ashrrev_i32_e32 v14, 1, v5
    v_and_b32_e32 v30, 1, v5
    s_wait_dscnt 0x3
    v_ashrrev_i32_e32 v18, 1, v4
    s_wait_dscnt 0x2
    v_ashrrev_i32_e32 v20, 1, v9
    v_and_b32_e32 v53, 1, v4
    s_wait_dscnt 0x0
    v_ashrrev_i32_e32 v16, 1, v8
    v_ashrrev_i32_e32 v15, 31, v14
    v_ashrrev_i32_e32 v19, 31, v18
    v_ashrrev_i32_e32 v21, 31, v20
    v_and_b32_e32 v52, 1, v8
    v_ashrrev_i32_e32 v17, 31, v16
    v_and_b32_e32 v54, 1, v9
    v_ashrrev_i32_e32 v24, 1, v39
    v_lshlrev_b64_e32 v[40:41], 9, v[20:21]
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[22:23], s[28:29], v[2:3]
    v_lshlrev_b64_e32 v[4:5], 8, v[14:15]
    v_lshlrev_b64_e32 v[8:9], 9, v[16:17]
    v_lshlrev_b64_e32 v[26:27], 9, v[18:19]
    v_lshlrev_b64_e32 v[42:43], 8, v[20:21]
    v_add_nc_u64_e32 v[40:41], s[24:25], v[40:41]
    v_ashrrev_i32_e32 v25, 31, v24
    v_lshlrev_b64_e32 v[2:3], 9, v[14:15]
    v_add_nc_u64_e32 v[44:45], v[22:23], v[4:5]
    v_add_nc_u64_e32 v[4:5], s[24:25], v[8:9]
    v_add_nc_u64_e32 v[26:27], s[24:25], v[26:27]
    v_lshlrev_b64_e32 v[12:13], 8, v[16:17]
    v_lshlrev_b64_e32 v[28:29], 8, v[18:19]
    v_add_nc_u64_e32 v[48:49], s[26:27], v[6:7]
    v_add_nc_u64_e32 v[6:7], v[40:41], v[194:195]
    v_add_nc_u64_e32 v[40:41], v[22:23], v[42:43]
    v_lshlrev_b64_e32 v[42:43], 8, v[24:25]
    v_add_nc_u64_e32 v[2:3], s[24:25], v[2:3]
    v_add_nc_u64_e32 v[8:9], v[4:5], v[194:195]
    v_add_nc_u64_e32 v[4:5], v[26:27], v[194:195]
    v_lshlrev_b64_e32 v[26:27], 5, v[14:15]
    v_add_nc_u64_e32 v[10:11], s[30:31], v[10:11]
    v_add_nc_u64_e32 v[46:47], v[22:23], v[12:13]
    v_add_nc_u64_e32 v[28:29], v[22:23], v[28:29]
    v_add_nc_u64_e32 v[42:43], v[22:23], v[42:43]
    v_lshlrev_b64_e32 v[22:23], 5, v[16:17]
    v_add_nc_u64_e32 v[12:13], v[2:3], v[194:195]
    v_cmp_eq_u32_e64 s9, 1, v30
    v_add_nc_u64_e32 v[26:27], v[10:11], v[26:27]
    v_lshl_add_u64 v[14:15], v[14:15], 4, v[48:49]
    v_cmp_eq_u32_e64 s5, 0, v52
    v_add_nc_u64_e32 v[22:23], v[10:11], v[22:23]
    v_lshlrev_b64_e32 v[50:51], 5, v[18:19]
    v_cndmask_b32_e64 v45, v45, v13, s9
    v_cndmask_b32_e64 v44, v44, v12, s9
    v_lshl_add_u64 v[16:17], v[16:17], 4, v[48:49]
    v_cndmask_b32_e64 v15, v27, v15, s9
    v_cndmask_b32_e64 v14, v26, v14, s9
    v_lshlrev_b64_e32 v[2:3], 9, v[24:25]
    v_cndmask_b32_e64 v47, v9, v47, s5
    v_cndmask_b32_e64 v46, v8, v46, s5
    v_cmp_eq_u32_e64 s6, 0, v53
    global_load_b64 v[26:27], v[44:45], off
    global_load_b32 v45, v[14:15], off
    v_cndmask_b32_e64 v15, v17, v23, s5
    v_cndmask_b32_e64 v14, v16, v22, s5
    v_add_nc_u64_e32 v[16:17], v[10:11], v[50:51]
    v_lshl_add_u64 v[18:19], v[18:19], 4, v[48:49]
    global_load_b64 v[22:23], v[46:47], off
    v_lshlrev_b64_e32 v[46:47], 5, v[20:21]
    v_add_nc_u64_e32 v[2:3], s[24:25], v[2:3]
    v_cndmask_b32_e64 v29, v5, v29, s6
    v_cndmask_b32_e64 v28, v4, v28, s6
    global_load_b32 v44, v[14:15], off
    v_cndmask_b32_e64 v15, v19, v17, s6
    v_cndmask_b32_e64 v14, v18, v16, s6
    v_lshlrev_b64_e32 v[16:17], 5, v[24:25]
    v_and_b32_e32 v55, 1, v39
    v_cmp_eq_u32_e64 s7, 0, v54
    global_load_b64 v[18:19], v[28:29], off
    v_add_nc_u64_e32 v[28:29], v[10:11], v[46:47]
    v_add_nc_u64_e32 v[2:3], v[2:3], v[194:195]
    v_lshl_add_u64 v[20:21], v[20:21], 4, v[48:49]
    v_cmp_eq_u32_e64 s8, 0, v55
    v_add_nc_u64_e32 v[10:11], v[10:11], v[16:17]
    v_lshl_add_u64 v[16:17], v[24:25], 4, v[48:49]
    v_cndmask_b32_e64 v41, v7, v41, s7
    v_cndmask_b32_e64 v40, v6, v40, s7
    v_cndmask_b32_e64 v21, v21, v29, s7
    v_cndmask_b32_e64 v20, v20, v28, s7
    v_cndmask_b32_e64 v25, v3, v43, s8
    v_cndmask_b32_e64 v24, v2, v42, s8
    v_cndmask_b32_e64 v17, v17, v11, s8
    v_cndmask_b32_e64 v16, v16, v10, s8
    global_load_b32 v43, v[14:15], off
    global_load_b64 v[14:15], v[40:41], off
    global_load_b32 v40, v[20:21], off
    global_load_b64 v[10:11], v[24:25], off
    global_load_b32 v39, v[16:17], off
    v_cmp_eq_u32_e64 s8, 1, v52
    v_mov_b32_e32 v24, 0
    v_cmp_eq_u32_e64 s7, 1, v53
    v_cmp_eq_u32_e64 s6, 1, v54
    v_cmp_eq_u32_e64 s5, 1, v55
    v_mov_b32_e32 v28, 0
    v_mov_b32_e32 v29, 0
    s_and_saveexec_b32 s10, s9
    s_cbranch_execz .L_04234
    global_load_b64 v[28:29], v[12:13], off offset:8
.L_04234:
    s_or_b32 exec_lo, exec_lo, s10
    v_mov_b32_e32 v25, 0
    s_and_saveexec_b32 s9, s8
    s_cbranch_execz .L_04250
    global_load_b64 v[24:25], v[8:9], off offset:8
.L_04250:
    s_or_b32 exec_lo, exec_lo, s9
    v_mov_b32_e32 v16, 0
    v_mov_b32_e32 v20, 0
    v_mov_b32_e32 v21, 0
    s_and_saveexec_b32 s9, s7
    s_cbranch_execz .L_04274
    global_load_b64 v[20:21], v[4:5], off offset:8
.L_04274:
    s_or_b32 exec_lo, exec_lo, s9
    v_mov_b32_e32 v17, 0
    s_and_saveexec_b32 s9, s6
    s_cbranch_execz .L_04290
    global_load_b64 v[16:17], v[6:7], off offset:8
.L_04290:
    s_or_b32 exec_lo, exec_lo, s9
    v_mov_b32_e32 v12, 0
    v_mov_b32_e32 v13, 0
    s_and_saveexec_b32 s9, s5
    s_cbranch_execz .L_042b0
    global_load_b64 v[12:13], v[2:3], off offset:8
.L_042b0:
    s_or_b32 exec_lo, exec_lo, s9
    v_lshrrev_b32_e32 v2, 6, v37
    v_and_b32_e32 v4, 0x1f8, v102
    s_mov_b32 s40, s41
    s_mov_b32 s42, s41
    s_mov_b32 s43, s41
    v_mul_u32_u24_e32 v3, 0x208, v2
    v_mov_b64_e32 v[6:7], s[40:41]
    v_mov_b64_e32 v[8:9], s[42:43]
    v_add_lshl_u32 v3, v3, v4, 1
    v_add_nc_u32_e32 v5, 0, v3
    ds_store_b128 v5, v[6:9] offset:41600
    ds_store_b128 v5, v[6:9] offset:45760
    s_and_saveexec_b32 s9, vcc_lo
    s_cbranch_execz .L_04348
    ds_load_b32 v5, v212
    s_wait_dscnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s44, v5
    s_cbranch_vccnz .L_04348
    s_mov_b64 s[10:11], 0
.L_04318:
    s_sleep 1
    ds_load_b32 v5, v212
    v_cmp_gt_u64_e64 s12, 0x8f0d17f, s[10:11]
    s_add_nc_u64 s[10:11], s[10:11], 1
    s_wait_dscnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s44, v5
    s_and_b32 s12, s12, vcc_lo
    s_and_b32 vcc_lo, exec_lo, s12
    s_cbranch_vccnz .L_04318
.L_04348:
    s_or_b32 exec_lo, exec_lo, s9
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_lshl_or_b32 v4, s22, 13, v4
    v_add3_u32 v41, 0xc300, 0, v3
    v_cmp_eq_u32_e32 vcc_lo, 1, v30
    v_lshl_or_b32 v2, v2, 9, v4
    v_add_nc_u32_e32 v42, 0x1040, v41
    v_add_nc_u32_e32 v46, 0x2080, v41
    v_add_nc_u32_e32 v47, 0x30c0, v41
    v_or_b32_e32 v4, 0x800, v2
    v_or_b32_e32 v6, 0x1000, v2
    v_or_b32_e32 v8, 0x1800, v2
    v_ashrrev_i32_e32 v3, 31, v2
    s_barrier_wait 1
    s_load_b64 s[10:11], s[36:37], 0x340 nv
    v_ashrrev_i32_e32 v5, 31, v4
    v_ashrrev_i32_e32 v7, 31, v6
    v_ashrrev_i32_e32 v9, 31, v8
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[2:3], v[2:3], 1, s[10:11]

// ==== attention: query rows (C) (2/2) ====
    v_lshl_add_u64 v[4:5], v[4:5], 1, s[10:11]
    v_lshl_add_u64 v[6:7], v[6:7], 1, s[10:11]
    v_lshl_add_u64 v[8:9], v[8:9], 1, s[10:11]
    global_load_async_to_lds_b128 v41, v[2:3], off
    global_load_async_to_lds_b128 v42, v[4:5], off
    global_load_async_to_lds_b128 v46, v[6:7], off
    global_load_async_to_lds_b128 v47, v[8:9], off
    v_mad_u32_u24 v42, 0x208, v31, v194
    v_and_b32_e32 v41, 24, v222
    v_lshlrev_b32_e32 v2, 1, v42
    v_add_nc_u32_e32 v46, 0, v2
    s_and_saveexec_b32 s9, vcc_lo
    s_xor_b32 s9, exec_lo, s9
    s_cbranch_execz .L_044cc
    s_wait_loadcnt 0x8
    v_ashrrev_i32_e32 v2, v41, v45
    v_and_b32_e32 v30, 0xff, v2
    v_lshlrev_b32_e32 v2, 23, v30
    v_cmp_ne_u32_e32 vcc_lo, 0xff, v30
    v_cndmask_b32_e32 v45, 0x7fc00000, v2, vcc_lo
    v_cmp_ne_u32_e32 vcc_lo, 0, v30
    v_cvt_scale_pk8_f32_fp8 v[2:9], v[26:27], 0x7f7f7f7f
    v_cndmask_b32_e32 v30, 0x400000, v45, vcc_lo
    v_mul_f32_e32 v2, v30, v2
    v_pk_mul_f32 v[4:5], v[30:31], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[30:31], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[30:31], v[8:9] op_sel_hi:[0,1]
    v_mul_f32_e32 v3, v30, v3
    v_cvt_pk_bf16_f32 v49, v4, v5
    v_cvt_pk_bf16_f32 v50, v6, v7
    v_cvt_pk_bf16_f32 v51, v8, v9
    v_cvt_pk_bf16_f32 v48, v2, v3
    s_wait_loadcnt 0x0
    v_cvt_scale_pk8_f32_fp8 v[2:9], v[28:29], 0x7f7f7f7f
    ds_store_b128 v46, v[48:51]
.L_044cc:
    s_or_saveexec_b32 s9, s9
    s_wait_loadcnt 0x0
    v_and_b32_e32 v28, 24, v102
    s_xor_b32 exec_lo, exec_lo, s9
    s_cbranch_execz .L_04594
    v_ashrrev_i32_e32 v2, v28, v45
    v_and_b32_e32 v3, 7, v2
    v_and_b32_e32 v4, 0x80, v2
    v_bfe_u32 v29, v2, 3, 4
    v_cvt_f32_ubyte0_e32 v2, v3
    v_lshlrev_b32_e32 v5, 24, v4
    v_lshlrev_b32_e32 v6, 23, v29
    v_lshlrev_b32_e32 v3, 20, v3
    v_cmp_eq_u32_e32 vcc_lo, 0, v4
    v_mul_f32_e32 v2, 0x3b000000, v2
    v_or3_b32 v3, v6, v5, v3
    v_sub_f32_e32 v5, 0, v2
    v_add_nc_u32_e32 v30, 0x3c000000, v3
    v_cndmask_b32_e32 v45, v5, v2, vcc_lo
    v_cmp_eq_u32_e32 vcc_lo, 0, v29
    v_cvt_scale_pk8_f32_fp4 v[2:9], v26, 0x7f7f7f7f
    v_cndmask_b32_e32 v30, v30, v45, vcc_lo
    v_mul_f32_e32 v2, v30, v2
    v_pk_mul_f32 v[4:5], v[30:31], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[30:31], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[30:31], v[8:9] op_sel_hi:[0,1]
    v_mul_f32_e32 v3, v30, v3
    v_cvt_pk_bf16_f32 v49, v4, v5
    v_cvt_pk_bf16_f32 v50, v6, v7
    v_cvt_pk_bf16_f32 v51, v8, v9
    v_cvt_pk_bf16_f32 v48, v2, v3
    v_cvt_scale_pk8_f32_fp4 v[2:9], v27, 0x7f7f7f7f
    ds_store_b128 v46, v[48:51]
.L_04594:
    s_or_b32 exec_lo, exec_lo, s9
    v_mul_f32_e32 v2, v30, v2
    v_pk_mul_f32 v[4:5], v[30:31], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[30:31], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[30:31], v[8:9] op_sel_hi:[0,1]
    v_mul_f32_e32 v26, v30, v3
    v_lshl_add_u32 v27, v42, 1, 0x2080
    v_cvt_pk_bf16_f32 v3, v4, v5
    v_cvt_pk_bf16_f32 v4, v6, v7
    v_cvt_pk_bf16_f32 v5, v8, v9
    v_cvt_pk_bf16_f32 v2, v2, v26
    v_add_nc_u32_e32 v27, 0, v27
    ds_store_b128 v46, v[2:5] offset:16
    s_and_saveexec_b32 s9, s8
    s_xor_b32 s8, exec_lo, s9
    s_cbranch_execz .L_04688
    v_ashrrev_i32_e32 v2, v41, v44
    v_and_b32_e32 v26, 0xff, v2
    v_lshlrev_b32_e32 v2, 23, v26
    v_cmp_ne_u32_e32 vcc_lo, 0xff, v26
    v_cndmask_b32_e32 v29, 0x7fc00000, v2, vcc_lo
    v_cmp_ne_u32_e32 vcc_lo, 0, v26
    v_cvt_scale_pk8_f32_fp8 v[2:9], v[22:23], 0x7f7f7f7f
    v_cndmask_b32_e32 v26, 0x400000, v29, vcc_lo
    v_mul_f32_e32 v2, v26, v2
    v_pk_mul_f32 v[4:5], v[26:27], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[26:27], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[26:27], v[8:9] op_sel_hi:[0,1]
    v_mul_f32_e32 v3, v26, v3
    v_cvt_pk_bf16_f32 v45, v4, v5
    v_cvt_pk_bf16_f32 v46, v6, v7
    v_cvt_pk_bf16_f32 v47, v8, v9
    v_cvt_pk_bf16_f32 v44, v2, v3
    v_cvt_scale_pk8_f32_fp8 v[2:9], v[24:25], 0x7f7f7f7f
    ds_store_b128 v27, v[44:47]
.L_04688:
    s_and_not1_saveexec_b32 s8, s8
    s_cbranch_execz .L_04744
    v_ashrrev_i32_e32 v2, v28, v44
    v_and_b32_e32 v3, 7, v2
    v_and_b32_e32 v4, 0x80, v2
    v_bfe_u32 v24, v2, 3, 4
    v_cvt_f32_ubyte0_e32 v2, v3
    v_lshlrev_b32_e32 v5, 24, v4
    v_lshlrev_b32_e32 v6, 23, v24
    v_lshlrev_b32_e32 v3, 20, v3
    v_cmp_eq_u32_e32 vcc_lo, 0, v4
    v_mul_f32_e32 v2, 0x3b000000, v2
    v_or3_b32 v3, v6, v5, v3
    v_sub_f32_e32 v5, 0, v2
    v_add_nc_u32_e32 v25, 0x3c000000, v3
    v_cndmask_b32_e32 v26, v5, v2, vcc_lo
    v_cmp_eq_u32_e32 vcc_lo, 0, v24
    v_cvt_scale_pk8_f32_fp4 v[2:9], v22, 0x7f7f7f7f
    v_cndmask_b32_e32 v26, v25, v26, vcc_lo
    v_mul_f32_e32 v2, v26, v2
    v_pk_mul_f32 v[4:5], v[26:27], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[26:27], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[26:27], v[8:9] op_sel_hi:[0,1]
    v_mul_f32_e32 v3, v26, v3
    v_cvt_pk_bf16_f32 v45, v4, v5
    v_cvt_pk_bf16_f32 v46, v6, v7
    v_cvt_pk_bf16_f32 v47, v8, v9
    v_cvt_pk_bf16_f32 v44, v2, v3
    v_cvt_scale_pk8_f32_fp4 v[2:9], v23, 0x7f7f7f7f
    ds_store_b128 v27, v[44:47]
.L_04744:
    s_or_b32 exec_lo, exec_lo, s8
    v_mul_f32_e32 v2, v26, v2
    v_pk_mul_f32 v[4:5], v[26:27], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[26:27], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[26:27], v[8:9] op_sel_hi:[0,1]
    v_mul_f32_e32 v22, v26, v3
    v_lshl_add_u32 v23, v42, 1, 0x4100
    v_cvt_pk_bf16_f32 v3, v4, v5
    v_cvt_pk_bf16_f32 v4, v6, v7
    v_cvt_pk_bf16_f32 v5, v8, v9
    v_cvt_pk_bf16_f32 v2, v2, v22
    v_add_nc_u32_e32 v23, 0, v23
    ds_store_b128 v27, v[2:5] offset:16
    s_and_saveexec_b32 s8, s7
    s_xor_b32 s7, exec_lo, s8
    s_cbranch_execz .L_04838
    v_ashrrev_i32_e32 v2, v41, v43
    v_and_b32_e32 v22, 0xff, v2
    v_lshlrev_b32_e32 v2, 23, v22
    v_cmp_ne_u32_e32 vcc_lo, 0xff, v22
    v_cndmask_b32_e32 v24, 0x7fc00000, v2, vcc_lo
    v_cmp_ne_u32_e32 vcc_lo, 0, v22
    v_cvt_scale_pk8_f32_fp8 v[2:9], v[18:19], 0x7f7f7f7f
    v_cndmask_b32_e32 v22, 0x400000, v24, vcc_lo
    v_mul_f32_e32 v2, v22, v2
    v_pk_mul_f32 v[4:5], v[22:23], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[22:23], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[22:23], v[8:9] op_sel_hi:[0,1]
    v_mul_f32_e32 v3, v22, v3
    v_cvt_pk_bf16_f32 v25, v4, v5
    v_cvt_pk_bf16_f32 v26, v6, v7
    v_cvt_pk_bf16_f32 v27, v8, v9
    v_cvt_pk_bf16_f32 v24, v2, v3
    v_cvt_scale_pk8_f32_fp8 v[2:9], v[20:21], 0x7f7f7f7f
    ds_store_b128 v23, v[24:27]
.L_04838:
    s_and_not1_saveexec_b32 s7, s7
    s_cbranch_execz .L_048f4
    v_ashrrev_i32_e32 v2, v28, v43
    v_and_b32_e32 v3, 7, v2
    v_and_b32_e32 v4, 0x80, v2
    v_bfe_u32 v20, v2, 3, 4
    v_cvt_f32_ubyte0_e32 v2, v3
    v_lshlrev_b32_e32 v5, 24, v4
    v_lshlrev_b32_e32 v6, 23, v20
    v_lshlrev_b32_e32 v3, 20, v3
    v_cmp_eq_u32_e32 vcc_lo, 0, v4
    v_mul_f32_e32 v2, 0x3b000000, v2
    v_or3_b32 v3, v6, v5, v3
    v_sub_f32_e32 v5, 0, v2
    v_add_nc_u32_e32 v21, 0x3c000000, v3
    v_cndmask_b32_e32 v22, v5, v2, vcc_lo
    v_cmp_eq_u32_e32 vcc_lo, 0, v20
    v_cvt_scale_pk8_f32_fp4 v[2:9], v18, 0x7f7f7f7f
    v_cndmask_b32_e32 v22, v21, v22, vcc_lo
    v_mul_f32_e32 v2, v22, v2
    v_pk_mul_f32 v[4:5], v[22:23], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[22:23], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[22:23], v[8:9] op_sel_hi:[0,1]
    v_mul_f32_e32 v3, v22, v3
    v_cvt_pk_bf16_f32 v25, v4, v5
    v_cvt_pk_bf16_f32 v26, v6, v7
    v_cvt_pk_bf16_f32 v27, v8, v9
    v_cvt_pk_bf16_f32 v24, v2, v3
    v_cvt_scale_pk8_f32_fp4 v[2:9], v19, 0x7f7f7f7f
    ds_store_b128 v23, v[24:27]
.L_048f4:
    s_or_b32 exec_lo, exec_lo, s7
    v_mul_f32_e32 v2, v22, v2
    v_pk_mul_f32 v[4:5], v[22:23], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[22:23], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[22:23], v[8:9] op_sel_hi:[0,1]
    v_mul_f32_e32 v18, v22, v3
    v_lshl_add_u32 v19, v42, 1, 0x6180
    v_cvt_pk_bf16_f32 v3, v4, v5
    v_cvt_pk_bf16_f32 v4, v6, v7
    v_cvt_pk_bf16_f32 v5, v8, v9
    v_cvt_pk_bf16_f32 v2, v2, v18
    v_add_nc_u32_e32 v19, 0, v19
    ds_store_b128 v23, v[2:5] offset:16
    s_and_saveexec_b32 s7, s6
    s_xor_b32 s6, exec_lo, s7
    s_cbranch_execz .L_049e8
    v_ashrrev_i32_e32 v2, v41, v40
    v_and_b32_e32 v18, 0xff, v2
    v_lshlrev_b32_e32 v2, 23, v18
    v_cmp_ne_u32_e32 vcc_lo, 0xff, v18
    v_cndmask_b32_e32 v20, 0x7fc00000, v2, vcc_lo
    v_cmp_ne_u32_e32 vcc_lo, 0, v18
    v_cvt_scale_pk8_f32_fp8 v[2:9], v[14:15], 0x7f7f7f7f
    v_cndmask_b32_e32 v18, 0x400000, v20, vcc_lo
    v_mul_f32_e32 v2, v18, v2
    v_pk_mul_f32 v[4:5], v[18:19], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[18:19], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[18:19], v[8:9] op_sel_hi:[0,1]
    v_mul_f32_e32 v3, v18, v3
    v_cvt_pk_bf16_f32 v21, v4, v5
    v_cvt_pk_bf16_f32 v22, v6, v7
    v_cvt_pk_bf16_f32 v23, v8, v9
    v_cvt_pk_bf16_f32 v20, v2, v3
    v_cvt_scale_pk8_f32_fp8 v[2:9], v[16:17], 0x7f7f7f7f
    ds_store_b128 v19, v[20:23]
.L_049e8:
    s_and_not1_saveexec_b32 s6, s6
    s_cbranch_execz .L_04aa4
    v_ashrrev_i32_e32 v2, v28, v40
    v_and_b32_e32 v3, 7, v2
    v_and_b32_e32 v4, 0x80, v2
    v_bfe_u32 v16, v2, 3, 4
    v_cvt_f32_ubyte0_e32 v2, v3
    v_lshlrev_b32_e32 v5, 24, v4
    v_lshlrev_b32_e32 v6, 23, v16
    v_lshlrev_b32_e32 v3, 20, v3
    v_cmp_eq_u32_e32 vcc_lo, 0, v4
    v_mul_f32_e32 v2, 0x3b000000, v2
    v_or3_b32 v3, v6, v5, v3
    v_sub_f32_e32 v5, 0, v2
    v_add_nc_u32_e32 v17, 0x3c000000, v3
    v_cndmask_b32_e32 v18, v5, v2, vcc_lo
    v_cmp_eq_u32_e32 vcc_lo, 0, v16
    v_cvt_scale_pk8_f32_fp4 v[2:9], v14, 0x7f7f7f7f
    v_cndmask_b32_e32 v18, v17, v18, vcc_lo
    v_mul_f32_e32 v2, v18, v2
    v_pk_mul_f32 v[4:5], v[18:19], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[18:19], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[18:19], v[8:9] op_sel_hi:[0,1]
    v_mul_f32_e32 v3, v18, v3
    v_cvt_pk_bf16_f32 v21, v4, v5
    v_cvt_pk_bf16_f32 v22, v6, v7
    v_cvt_pk_bf16_f32 v23, v8, v9
    v_cvt_pk_bf16_f32 v20, v2, v3
    v_cvt_scale_pk8_f32_fp4 v[2:9], v15, 0x7f7f7f7f
    ds_store_b128 v19, v[20:23]
.L_04aa4:
    s_or_b32 exec_lo, exec_lo, s6
    v_mul_f32_e32 v2, v18, v2
    v_pk_mul_f32 v[4:5], v[18:19], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[18:19], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[18:19], v[8:9] op_sel_hi:[0,1]
    v_mul_f32_e32 v14, v18, v3
    v_lshl_add_u32 v15, v42, 1, 0x8200
    v_cvt_pk_bf16_f32 v3, v4, v5
    v_cvt_pk_bf16_f32 v4, v6, v7
    v_cvt_pk_bf16_f32 v5, v8, v9
    v_cvt_pk_bf16_f32 v2, v2, v14
    v_add_nc_u32_e32 v15, 0, v15
    ds_store_b128 v19, v[2:5] offset:16
    s_and_saveexec_b32 s6, s5
    s_xor_b32 s5, exec_lo, s6
    s_cbranch_execz .L_04b98
    v_ashrrev_i32_e32 v2, v41, v39
    v_and_b32_e32 v14, 0xff, v2
    v_lshlrev_b32_e32 v2, 23, v14
    v_cmp_ne_u32_e32 vcc_lo, 0xff, v14
    v_cndmask_b32_e32 v16, 0x7fc00000, v2, vcc_lo
    v_cmp_ne_u32_e32 vcc_lo, 0, v14
    v_cvt_scale_pk8_f32_fp8 v[2:9], v[10:11], 0x7f7f7f7f
    v_cndmask_b32_e32 v14, 0x400000, v16, vcc_lo
    v_mul_f32_e32 v2, v14, v2
    v_pk_mul_f32 v[4:5], v[14:15], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[14:15], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[14:15], v[8:9] op_sel_hi:[0,1]
    v_mul_f32_e32 v3, v14, v3
    v_cvt_pk_bf16_f32 v17, v4, v5
    v_cvt_pk_bf16_f32 v18, v6, v7
    v_cvt_pk_bf16_f32 v19, v8, v9
    v_cvt_pk_bf16_f32 v16, v2, v3
    v_cvt_scale_pk8_f32_fp8 v[2:9], v[12:13], 0x7f7f7f7f
    ds_store_b128 v15, v[16:19]
.L_04b98:
    s_and_not1_saveexec_b32 s5, s5
    s_cbranch_execz .L_04c54
    v_ashrrev_i32_e32 v2, v28, v39
    v_and_b32_e32 v3, 7, v2
    v_and_b32_e32 v4, 0x80, v2
    v_bfe_u32 v12, v2, 3, 4
    v_cvt_f32_ubyte0_e32 v2, v3
    v_lshlrev_b32_e32 v5, 24, v4
    v_lshlrev_b32_e32 v6, 23, v12
    v_lshlrev_b32_e32 v3, 20, v3
    v_cmp_eq_u32_e32 vcc_lo, 0, v4
    v_mul_f32_e32 v2, 0x3b000000, v2
    v_or3_b32 v3, v6, v5, v3
    v_sub_f32_e32 v5, 0, v2
    v_add_nc_u32_e32 v13, 0x3c000000, v3
    v_cndmask_b32_e32 v14, v5, v2, vcc_lo
    v_cmp_eq_u32_e32 vcc_lo, 0, v12
    v_cvt_scale_pk8_f32_fp4 v[2:9], v10, 0x7f7f7f7f
    v_cndmask_b32_e32 v14, v13, v14, vcc_lo
    v_mul_f32_e32 v2, v14, v2
    v_pk_mul_f32 v[4:5], v[14:15], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[14:15], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[14:15], v[8:9] op_sel_hi:[0,1]
    v_mul_f32_e32 v3, v14, v3
    v_cvt_pk_bf16_f32 v17, v4, v5
    v_cvt_pk_bf16_f32 v18, v6, v7
    v_cvt_pk_bf16_f32 v19, v8, v9
    v_cvt_pk_bf16_f32 v16, v2, v3
    v_cvt_scale_pk8_f32_fp4 v[2:9], v11, 0x7f7f7f7f
    ds_store_b128 v15, v[16:19]
.L_04c54:
    s_or_b32 exec_lo, exec_lo, s5
    v_mul_f32_e32 v2, v14, v2
    v_pk_mul_f32 v[4:5], v[14:15], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[14:15], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[14:15], v[8:9] op_sel_hi:[0,1]
    v_mul_f32_e32 v10, v14, v3
    s_mov_b32 s5, exec_lo
    v_cvt_pk_bf16_f32 v3, v4, v5
    v_cvt_pk_bf16_f32 v4, v6, v7
    v_cvt_pk_bf16_f32 v5, v8, v9
    v_cvt_pk_bf16_f32 v2, v2, v10
    ds_store_b128 v15, v[2:5] offset:16
    s_wait_asynccnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    v_cmpx_gt_u32_e32 0x60, v37
    s_cbranch_execz .L_0502c
    v_lshl_or_b32 v26, v31, 4, v224
    v_mad_u32_u24 v2, 0x208, v224, v208
    v_mad_u32_u24 v3, 0x208, v26, v208
    v_lshl_add_u32 v27, v2, 1, 0
    v_lshl_add_u32 v28, v3, 1, 0
    ds_load_b128 v[10:13], v27 offset:49920
    ds_load_b128 v[14:17], v27 offset:49936
    ds_load_b128 v[18:21], v28
    ds_load_b128 v[22:25], v28 offset:16
    ds_load_b128 v[44:47], v27 offset:50000
    ds_load_b128 v[40:43], v27 offset:49984
    ds_load_b128 v[52:55], v28 offset:80
    ds_load_b128 v[48:51], v28 offset:64
    ds_load_b128 v[60:63], v27 offset:50064
    ds_load_b128 v[56:59], v27 offset:50048
    s_wait_dscnt 0x6
    v_wmma_f32_16x16x32_bf16 v[2:9], v[10:17], v[18:25], 0
    ds_load_b128 v[14:17], v28 offset:144
    ds_load_b128 v[10:13], v28 offset:128
    ds_load_b128 v[22:25], v27 offset:50128
    ds_load_b128 v[18:21], v27 offset:50112
    s_wait_dscnt 0x6
    v_wmma_f32_16x16x32_bf16 v[2:9], v[40:47], v[48:55], v[2:9]
    ds_load_b128 v[44:47], v28 offset:208
    ds_load_b128 v[40:43], v28 offset:192
    ds_load_b128 v[52:55], v27 offset:50192
    ds_load_b128 v[48:51], v27 offset:50176
    s_wait_dscnt 0x6
    v_wmma_f32_16x16x32_bf16 v[2:9], v[56:63], v[10:17], v[2:9]
    ds_load_b128 v[14:17], v28 offset:272
    ds_load_b128 v[10:13], v28 offset:256
    ds_load_b128 v[60:63], v27 offset:50256
    ds_load_b128 v[56:59], v27 offset:50240
    s_wait_dscnt 0x6
    v_wmma_f32_16x16x32_bf16 v[2:9], v[18:25], v[40:47], v[2:9]
    ds_load_b128 v[22:25], v28 offset:336
    ds_load_b128 v[18:21], v28 offset:320
    ds_load_b128 v[44:47], v27 offset:50320
    ds_load_b128 v[40:43], v27 offset:50304
    s_wait_dscnt 0x6
    v_wmma_f32_16x16x32_bf16 v[2:9], v[48:55], v[10:17], v[2:9]
    ds_load_b128 v[14:17], v28 offset:400
    ds_load_b128 v[10:13], v28 offset:384
    ds_load_b128 v[52:55], v27 offset:50384
    ds_load_b128 v[48:51], v27 offset:50368
    s_wait_dscnt 0x6
    v_wmma_f32_16x16x32_bf16 v[2:9], v[56:63], v[18:25], v[2:9]
    ds_load_b128 v[22:25], v28 offset:464
    ds_load_b128 v[18:21], v28 offset:448
    ds_load_b128 v[60:63], v27 offset:50448
    ds_load_b128 v[56:59], v27 offset:50432
    s_wait_dscnt 0x6
    v_wmma_f32_16x16x32_bf16 v[2:9], v[40:47], v[10:17], v[2:9]
    ds_load_b128 v[14:17], v28 offset:528
    ds_load_b128 v[10:13], v28 offset:512
    ds_load_b128 v[44:47], v27 offset:50512
    ds_load_b128 v[40:43], v27 offset:50496
    s_wait_dscnt 0x6
    v_wmma_f32_16x16x32_bf16 v[2:9], v[48:55], v[18:25], v[2:9]
    ds_load_b128 v[22:25], v28 offset:592
    ds_load_b128 v[18:21], v28 offset:576
    ds_load_b128 v[52:55], v27 offset:50576
    ds_load_b128 v[48:51], v27 offset:50560
    s_wait_dscnt 0x6
    v_wmma_f32_16x16x32_bf16 v[2:9], v[56:63], v[10:17], v[2:9]
    ds_load_b128 v[14:17], v28 offset:656
    ds_load_b128 v[10:13], v28 offset:640
    ds_load_b128 v[60:63], v27 offset:50640
    ds_load_b128 v[56:59], v27 offset:50624
    s_wait_dscnt 0x6
    v_wmma_f32_16x16x32_bf16 v[2:9], v[40:47], v[18:25], v[2:9]
    ds_load_b128 v[22:25], v28 offset:720
    ds_load_b128 v[18:21], v28 offset:704
    ds_load_b128 v[44:47], v27 offset:50704
    ds_load_b128 v[40:43], v27 offset:50688
    s_wait_dscnt 0x6
    v_wmma_f32_16x16x32_bf16 v[2:9], v[48:55], v[10:17], v[2:9]
    ds_load_b128 v[14:17], v28 offset:784
    ds_load_b128 v[10:13], v28 offset:768
    ds_load_b128 v[52:55], v27 offset:50768
    ds_load_b128 v[48:51], v27 offset:50752
    s_wait_dscnt 0x6
    v_wmma_f32_16x16x32_bf16 v[2:9], v[56:63], v[18:25], v[2:9]
    ds_load_b128 v[22:25], v28 offset:848
    ds_load_b128 v[18:21], v28 offset:832
    ds_load_b128 v[60:63], v27 offset:50832
    ds_load_b128 v[56:59], v27 offset:50816
    s_wait_dscnt 0x6
    v_wmma_f32_16x16x32_bf16 v[2:9], v[40:47], v[10:17], v[2:9]
    ds_load_b128 v[14:17], v28 offset:912
    ds_load_b128 v[10:13], v28 offset:896
    ds_load_b128 v[44:47], v27 offset:50896
    ds_load_b128 v[40:43], v27 offset:50880
    v_mul_u32_u24_e32 v27, 0x180, v241
    s_wait_dscnt 0x6
    v_wmma_f32_16x16x32_bf16 v[2:9], v[48:55], v[18:25], v[2:9]
    ds_load_b128 v[22:25], v28 offset:976
    ds_load_b128 v[18:21], v28 offset:960
    s_wait_dscnt 0x4
    v_wmma_f32_16x16x32_bf16 v[2:9], v[56:63], v[10:17], v[2:9]
    v_nop
    v_nop
    v_nop
    v_nop
    v_or_b32_e32 v10, v26, v27
    v_lshlrev_b32_e32 v12, 2, v10
    s_wait_dscnt 0x0
    v_wmma_f32_16x16x32_bf16 v[2:9], v[40:47], v[18:25], v[2:9]
    v_mov_b64_e32 v[10:11], s[66:67]
    v_add3_u32 v12, 0, v12, 0x10400
    v_add_nc_u32_e32 v13, 0x400, v12
    v_nop
    v_pk_mul_f32 v[2:3], v[10:11], v[2:3]
    v_pk_mul_f32 v[4:5], v[10:11], v[4:5]
    v_pk_mul_f32 v[6:7], v[10:11], v[6:7]
    v_pk_mul_f32 v[8:9], v[10:11], v[8:9]
    ds_store_2addr_b32 v12, v2, v3 offset1:48
    ds_store_2addr_b32 v12, v4, v5 offset0:96 offset1:144
    ds_store_2addr_b32 v12, v6, v7 offset0:192 offset1:240
    ds_store_2addr_b32 v13, v8, v9 offset0:32 offset1:80
.L_0502c:
    s_or_b32 exec_lo, exec_lo, s5
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_mul_u32_u24_e32 v2, 48, v36
    v_lshlrev_b32_e32 v6, 3, v227
    v_cmp_gt_u32_e64 s12, 5, v224
    v_add_lshl_u32 v2, v2, v6, 2
    v_mad_u32 v11, s21, 40, v6
    v_add3_u32 v7, 0, v2, 0x10400
    v_or_b32_e32 v12, 1, v11
    s_barrier_wait 1
    ds_load_b32 v10, v215
    ds_load_b128 v[2:5], v7
    ds_load_b128 v[6:9], v7 offset:16
    v_or_b32_e32 v13, 2, v11
    v_or_b32_e32 v14, 3, v11
    v_or_b32_e32 v15, 4, v11
    v_or_b32_e32 v16, 5, v11
    v_or_b32_e32 v17, 6, v11
    v_or_b32_e32 v18, 7, v11
    s_wait_dscnt 0x2
    v_cmp_lt_i32_e32 vcc_lo, v11, v10
    v_cmp_lt_i32_e64 s5, v12, v10
    v_cmp_lt_i32_e64 s6, v13, v10
    v_cmp_lt_i32_e64 s7, v14, v10
    v_cmp_lt_i32_e64 s8, v15, v10
    s_wait_dscnt 0x1
    v_cndmask_b32_e32 v2, 0xf149f2ca, v2, vcc_lo
    v_cndmask_b32_e64 v3, 0xf149f2ca, v3, s5
    v_cndmask_b32_e64 v4, 0xf149f2ca, v4, s6
    v_cndmask_b32_e64 v5, 0xf149f2ca, v5, s7
    v_cmp_lt_i32_e64 s9, v16, v10
    s_wait_dscnt 0x0
    v_cndmask_b32_e64 v12, 0xf149f2ca, v6, s8
    v_maximum_f32 v11, v2, v3

// ==== attention: keys, scores and values (D) ====
    v_cmp_lt_i32_e64 s10, v17, v10
    v_cmp_lt_i32_e64 s11, v18, v10
    v_cndmask_b32_e64 v13, 0xf149f2ca, v7, s9
    v_lshlrev_b32_e32 v7, 6, v241
    v_maximum3_f32 v6, v11, v4, v5
    v_cndmask_b32_e64 v11, 0xf149f2ca, v8, s10
    v_cndmask_b32_e64 v9, 0xf149f2ca, v9, s11
    v_lshlrev_b32_e32 v8, 2, v208
    v_maximum3_f32 v6, v6, v12, v13
    v_maximum3_f32 v6, v6, v11, v9
    ds_bpermute_b32 v10, v7, v6
    ds_bpermute_b32 v14, v8, v6 offset:4
    ds_bpermute_b32 v15, v8, v6 offset:8
    ds_bpermute_b32 v16, v8, v6 offset:12
    ds_bpermute_b32 v6, v8, v6 offset:16
    s_wait_dscnt 0x2
    v_maximum3_f32 v10, v10, v14, v15
    s_wait_dscnt 0x0
    v_maximum3_f32 v6, v10, v16, v6
    v_sub_f32_e32 v10, v12, v6
    v_sub_f32_e32 v12, v13, v6
    v_sub_f32_e32 v11, v11, v6
    v_sub_f32_e32 v2, v2, v6
    v_sub_f32_e32 v3, v3, v6
    v_sub_f32_e32 v4, v4, v6
    v_sub_f32_e32 v5, v5, v6
    v_sub_f32_e32 v9, v9, v6
    v_mul_f32_e32 v10, 0x3fb8aa3b, v10
    v_mul_f32_e32 v12, 0x3fb8aa3b, v12
    v_mul_f32_e32 v11, 0x3fb8aa3b, v11
    v_mul_f32_e32 v2, 0x3fb8aa3b, v2
    v_mul_f32_e32 v3, 0x3fb8aa3b, v3
    v_mul_f32_e32 v4, 0x3fb8aa3b, v4
    v_mul_f32_e32 v5, 0x3fb8aa3b, v5
    v_mul_f32_e32 v9, 0x3fb8aa3b, v9
    v_exp_f32_e32 v10, v10
    v_nop
    v_cvt_pk_bf16_f32 v10, v10, s0
    v_exp_f32_e32 v12, v12
    v_nop
    v_cvt_pk_bf16_f32 v12, v12, s0
    v_exp_f32_e32 v11, v11
    v_nop
    v_cvt_pk_bf16_f32 v11, v11, s0
    v_exp_f32_e32 v2, v2
    v_mov_b16_e32 v13.l, v11.l
    v_exp_f32_e32 v3, v3
    v_cvt_pk_bf16_f32 v2, v2, s0
    v_exp_f32_e32 v4, v4
    v_cvt_pk_bf16_f32 v3, v3, s0
    v_exp_f32_e32 v5, v5
    v_cndmask_b16 v2.l, 0, v2.l, vcc_lo
    v_exp_f32_e32 v9, v9
    v_cvt_pk_bf16_f32 v4, v4, s0
    v_cvt_pk_bf16_f32 v5, v5, s0
    v_cvt_pk_bf16_f32 v14, v9, s0
    v_mov_b16_e32 v9.l, v10.l
    v_mov_b16_e32 v10.l, v12.l
    v_cndmask_b16 v12.l, 0, v3.l, s5
    v_cndmask_b16 v3.l, 0, v4.l, s6
    v_cndmask_b16 v11.l, 0, v5.l, s7
    v_cndmask_b16 v4.l, 0, v9.l, s8
    v_cndmask_b16 v10.l, 0, v10.l, s9
    v_cndmask_b16 v5.l, 0, v13.l, s10
    v_cndmask_b16 v9.l, 0, v14.l, s11
    s_and_saveexec_b32 s5, s12
    s_cbranch_execz .L_052f4
    v_or_b32_e32 v13, 0x11000, v239
    v_mov_b16_e32 v5.h, v9.l
    v_mov_b16_e32 v4.h, v10.l
    v_mov_b16_e32 v3.h, v11.l
    v_mov_b16_e32 v2.h, v12.l
    v_mad_u32_u24 v13, 0x90, v36, v13
    ds_store_b128 v13, v[2:5]
.L_052f4:
    s_or_b32 exec_lo, exec_lo, s5
    v_fma_mix_f32_bf16 v2, v2, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    s_mov_b32 s5, exec_lo
    v_fma_mix_f32_bf16 v2, v12, 1.0, v2 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    v_fma_mix_f32_bf16 v2, v3, 1.0, v2 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    v_or_b32_e32 v3, 4, v8
    v_fma_mix_f32_bf16 v2, v11, 1.0, v2 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    v_fma_mix_f32_bf16 v2, v4, 1.0, v2 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    v_or_b32_e32 v4, 8, v8
    v_fma_mix_f32_bf16 v2, v10, 1.0, v2 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    v_fma_mix_f32_bf16 v2, v5, 1.0, v2 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    v_fma_mix_f32_bf16 v2, v9, 1.0, v2 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    v_or_b32_e32 v9, 12, v8
    v_or_b32_e32 v8, 16, v8
    ds_bpermute_b32 v7, v7, v2
    ds_bpermute_b32 v5, v3, v2
    ds_bpermute_b32 v4, v4, v2
    ds_bpermute_b32 v3, v9, v2
    ds_bpermute_b32 v2, v8, v2
    v_cmpx_eq_u32_e32 0, v224
    s_cbranch_execz .L_05428
    s_wait_dscnt 0x4
    v_add_f32_e32 v7, 0, v7
    s_load_b64 s[6:7], s[36:37], 0x350 nv
    s_mov_b32 s40, s41
    s_mov_b32 s42, s41
    s_mov_b32 s43, s41
    s_wait_dscnt 0x3
    v_add_f32_e32 v5, v7, v5
    v_mad_u32_u24 v7, 0x90, v36, 0
    s_lshl_b32 s8, s78, 5
    v_mov_b64_e32 v[8:9], s[40:41]
    v_mov_b64_e32 v[10:11], s[42:43]
    s_wait_dscnt 0x2
    v_add_f32_e32 v4, v5, v4
    v_add_nc_u32_e32 v5, 0x11050, v7
    v_lshl_or_b32 v12, v36, 1, s8
    s_wait_dscnt 0x1
    v_add_f32_e32 v3, v4, v3
    v_add_nc_u32_e32 v4, 0x11060, v7
    v_add_nc_u32_e32 v7, 0x11070, v7
    ds_store_b128 v5, v[8:11]
    ds_store_b128 v4, v[8:11]
    ds_store_b128 v7, v[8:11]
    s_wait_dscnt 0x3
    v_add_f32_e32 v2, v3, v2
    s_wait_kmcnt 0x0
    s_clause 0x1
    global_store_b32 v12, v6, s[6:7] scale_offset
    global_store_b32 v12, v2, s[6:7] offset:4 scale_offset
.L_05428:
    s_or_b32 exec_lo, exec_lo, s5
    s_wait_dscnt 0x0
    v_and_or_b32 v2, v198, 7, v101
    v_and_b32_e32 v3, 8, v198
    v_lshlrev_b32_e32 v22, 6, v31
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_mul_u32_u24_e32 v4, 0x48, v224
    v_mad_u32_u24 v30, 0x208, v2, v3
    v_or_b32_e32 v23, 16, v22
    v_add_lshl_u32 v2, v101, v4, 1
    v_add_nc_u32_e32 v68, 0x2080, v30
    v_add_nc_u32_e32 v69, 0x4100, v30
    v_add_nc_u32_e32 v3, v30, v22
    v_add_nc_u32_e32 v25, v30, v23
    v_add3_u32 v6, 0, v2, 0x11000
    v_add_nc_u32_e32 v24, v68, v22
    v_add_nc_u32_e32 v22, v69, v22
    v_add_nc_u32_e32 v26, v68, v23
    v_add_nc_u32_e32 v23, v69, v23
    v_lshl_add_u32 v28, v25, 1, 0
    v_lshl_add_u32 v24, v24, 1, 0
    v_lshl_add_u32 v27, v22, 1, 0
    v_lshl_add_u32 v26, v26, 1, 0
    v_lshl_add_u32 v18, v3, 1, 0
    s_barrier_wait 1
    v_lshl_add_u32 v29, v23, 1, 0
    ds_load_b128 v[10:13], v6
    ds_load_b128 v[14:17], v6 offset:32
    ds_load_b128 v[2:5], v6 offset:64
    ds_load_b128 v[6:9], v6 offset:96
    ds_load_tr16_b128 v[18:21], v18
    ds_load_tr16_b128 v[22:25], v24
    ds_load_tr16_b128 v[190:193], v27
    ds_load_tr16_b128 v[40:43], v28
    ds_load_tr16_b128 v[44:47], v26
    ds_load_tr16_b128 v[48:51], v29
    v_lshlrev_b32_e32 v26, 12, v31
    v_lshlrev_b32_e32 v70, 10, v241
    s_lshl_b32 s5, s22, 15
    s_wait_dscnt 0x4
    v_wmma_f32_16x16x32_bf16 v[54:61], v[10:17], v[18:25], 0
    s_load_b64 s[6:7], s[36:37], 0x348 nv
    v_mov_b32_e32 v194, v195
    v_or3_b32 v26, s5, v26, v70
    v_mov_b32_e32 v196, v195
    v_mov_b32_e32 v197, v195
    s_wait_dscnt 0x3
    v_wmma_f32_16x16x32_bf16 v[54:61], v[2:9], v[190:197], v[54:61]
    v_add_nc_u32_e32 v71, s23, v26
    v_lshl_or_b32 v18, v38, 4, 32
    v_or_b32_e32 v72, 3, v38
    v_add_nc_u32_e32 v73, 0x200, v71
    v_add_nc_u32_e32 v19, v30, v18
    v_add_nc_u32_e32 v21, v68, v18
    v_add_nc_u32_e32 v22, v69, v18
    v_or_b32_e32 v18, v71, v224
    v_or_b32_e32 v20, v73, v224
    v_lshl_add_u32 v23, v19, 1, 0
    v_lshl_add_u32 v24, v21, 1, 0
    v_or_b32_e32 v75, 16, v224
    v_lshlrev_b32_e32 v18, 2, v18
    v_lshlrev_b32_e32 v20, 2, v20
    v_cvt_pk_bf16_f32 v27, v56, v57
    v_cvt_pk_bf16_f32 v26, v54, v55
    v_lshl_add_u32 v62, v22, 1, 0
    v_ashrrev_i32_e32 v19, 31, v18
    v_ashrrev_i32_e32 v21, 31, v20
    v_cvt_pk_bf16_f32 v29, v60, v61
    v_cvt_pk_bf16_f32 v28, v58, v59
    v_lshlrev_b32_e32 v74, 4, v72
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[38:39], v[18:19], 1, s[6:7]
    v_lshl_add_u64 v[54:55], v[20:21], 1, s[6:7]
    ds_load_tr16_b128 v[18:21], v23
    ds_load_tr16_b128 v[22:25], v24
    ds_load_tr16_b128 v[56:59], v62
    s_wait_dscnt 0x4
    v_wmma_f32_16x16x32_bf16 v[60:67], v[10:17], v[40:47], 0
    global_store_b64 v[38:39], v[26:27], off
    global_store_b64 v[54:55], v[28:29], off
    v_or_b32_e32 v26, v71, v75
    v_mov_b32_e32 v52, v195
    v_mov_b32_e32 v53, v195
    v_mov_b32_e32 v54, v195
    v_mov_b32_e32 v55, v195
    v_add_nc_u32_e32 v27, v30, v74
    v_add_nc_u32_e32 v28, v68, v74
    v_lshlrev_b32_e32 v26, 2, v26
    v_or_b32_e32 v30, v73, v75
    s_wait_dscnt 0x3
    v_wmma_f32_16x16x32_bf16 v[60:67], v[2:9], v[48:55], v[60:67]
    v_add_nc_u32_e32 v29, v69, v74
    v_lshl_add_u32 v38, v27, 1, 0
    v_lshl_add_u32 v42, v28, 1, 0
    v_ashrrev_i32_e32 v27, 31, v26
    v_lshlrev_b32_e32 v28, 2, v30
    v_lshl_add_u32 v68, v29, 1, 0
    v_cvt_pk_bf16_f32 v47, v62, v63
    v_lshl_add_u64 v[26:27], v[26:27], 1, s[6:7]
    v_cvt_pk_bf16_f32 v46, v60, v61
    v_ashrrev_i32_e32 v29, 31, v28
    ds_load_tr16_b128 v[38:41], v38
    ds_load_tr16_b128 v[42:45], v42
    ds_load_tr16_b128 v[190:193], v68
    v_add_lshl_u32 v30, v71, v224, 2
    v_mov_b32_e32 v60, v195
    global_store_b64 v[26:27], v[46:47], off
    v_lshl_add_u64 v[26:27], v[28:29], 1, s[6:7]
    v_lshlrev_b32_e32 v28, 10, v72
    s_wait_dscnt 0x4
    v_wmma_f32_16x16x32_bf16 v[46:53], v[10:17], v[18:25], 0
    v_mov_b32_e32 v61, v195
    v_mov_b32_e32 v62, v195
    v_mov_b32_e32 v63, v195
    v_cvt_pk_bf16_f32 v29, v66, v67
    s_wait_dscnt 0x3
    v_wmma_f32_16x16x32_bf16 v[46:53], v[2:9], v[56:63], v[46:53]
    v_and_b32_e32 v21, 0x7800, v28
    v_add_nc_u32_e32 v18, 0x2000, v30
    v_add_nc_u32_e32 v20, 0x2800, v30
    v_or3_b32 v22, s5, v21, v70
    v_ashrrev_i32_e32 v19, 31, v18
    v_cvt_pk_bf16_f32 v49, v48, v49
    v_ashrrev_i32_e32 v21, 31, v20
    v_add_nc_u32_e32 v22, s23, v22
    v_cvt_pk_bf16_f32 v48, v46, v47
    v_lshl_add_u64 v[54:55], v[18:19], 1, s[6:7]
    v_cvt_pk_bf16_f32 v28, v64, v65
    v_lshl_add_u64 v[46:47], v[20:21], 1, s[6:7]
    v_or_b32_e32 v30, v22, v75
    v_add_nc_u32_e32 v56, v22, v75
    s_wait_dscnt 0x1
    v_wmma_f32_16x16x32_bf16 v[18:25], v[10:17], v[38:45], 0
    v_nop
    v_nop
    v_nop
    v_nop
    v_lshlrev_b32_e32 v10, 2, v30
    v_lshl_add_u32 v12, v56, 2, 0x800
    s_wait_dscnt 0x0
    v_wmma_f32_16x16x32_bf16 v[18:25], v[2:9], v[190:197], v[18:25]
    v_cvt_pk_bf16_f32 v15, v52, v53
    v_ashrrev_i32_e32 v11, 31, v10
    v_ashrrev_i32_e32 v13, 31, v12
    v_cvt_pk_bf16_f32 v14, v50, v51
    v_lshl_add_u64 v[2:3], v[10:11], 1, s[6:7]
    v_cvt_pk_bf16_f32 v5, v20, v21
    v_cvt_pk_bf16_f32 v4, v18, v19
    v_lshl_add_u64 v[6:7], v[12:13], 1, s[6:7]
    v_cvt_pk_bf16_f32 v9, v24, v25
    v_cvt_pk_bf16_f32 v8, v22, v23
    global_store_b64 v[26:27], v[28:29], off
    global_store_b64 v[54:55], v[48:49], off
    global_store_b64 v[46:47], v[14:15], off
    global_store_b64 v[2:3], v[4:5], off
    global_store_b64 v[6:7], v[8:9], off
.L_0581c:
    s_load_b128 s[8:11], s[36:37], 0x348 nv
    v_readfirstlane_b32 s5, v199
    s_cmp_lg_u32 s5, 0
    s_wait_loadcnt 0x0
    s_wait_storecnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_cbranch_scc1 .L_05844
    s_barrier_signal -3
.L_05844:
    v_min_u32_e32 v2, 3, v224
    s_lshl_b32 s6, s22, 11
    s_barrier_wait 0xfffd
    s_ashr_i32 s7, s6, 31
    global_inv scope:SCOPE_SE
    v_lshlrev_b32_e32 v2, 7, v2
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[6:7], s[10:11], s[6:7]
    v_lshlrev_b32_e32 v4, 3, v37
    s_lshl_b32 s5, s22, 15
    v_and_b32_e32 v5, 2, v35
    v_lshl_or_b32 v2, v36, 3, v2
    v_and_b32_e32 v4, 0x600, v4
    global_load_b64 v[2:3], v2, s[6:7]
    s_lshl_b32 s6, s21, 11
    s_add_co_i32 s5, s5, s6
    s_cmp_gt_i32 s21, 13
    v_or3_b32 v4, v4, s5, v221
    v_lshl_or_b32 v4, v4, 2, v5
    v_ashrrev_i32_e32 v5, 31, v4
    v_lshl_add_u64 v[4:5], v[4:5], 1, s[8:9]
    s_clause 0x3
    global_load_b32 v6, v[4:5], off
    global_load_b32 v7, v[4:5], off offset:256
    global_load_b32 v8, v[4:5], off offset:512
    global_load_b32 v4, v[4:5], off offset:768
    s_wait_loadcnt 0x4
    v_maximum_f32 v5, v34, v2
    v_maximum_f32_e64_dpp v5, v5, v5 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_maximum_f32_e64_dpp v5, v5, v5 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_sub_f32_e32 v2, v2, v5
    v_sub_f32_e32 v5, v34, v5
    v_mul_f32_e32 v2, 0x3fb8aa3b, v2
    v_mul_f32_e32 v5, 0x3fb8aa3b, v5
    v_exp_f32_e32 v2, v2
    v_nop
    v_mul_f32_e32 v3, v3, v2
    v_exp_f32_e32 v5, v5
    v_readlane_b32 s10, v2, 16
    v_readlane_b32 s6, v2, 0
    v_readlane_b32 s7, v2, 1
    v_mov_b32_e32 v9, v3
    v_mov_b32_e32 v10, v3
    v_mov_b32_e32 v11, v3
    v_mov_b32_dpp v3, v3 row_share:3 row_mask:0xf bank_mask:0xf
    v_readlane_b32 s8, v2, 2
    v_mov_b32_dpp v9, v9 row_share:0 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v10, v10 row_share:1 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v11, v11 row_share:2 row_mask:0xf bank_mask:0xf
    v_readlane_b32 s9, v2, 3
    v_readlane_b32 s11, v2, 17
    v_add_f32_e32 v5, v5, v9
    v_readlane_b32 s12, v2, 18
    v_readlane_b32 s13, v2, 19
    s_wait_loadcnt 0x3
    v_fma_mix_f32_bf16 v2, v6, s10, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v6, v6, s6, neg(0) op_sel_hi:[1,0,0]
    v_add_f32_e32 v5, v5, v10
    v_add_f32_e32 v2, 0, v2
    v_add_f32_e32 v6, 0, v6
    v_add_f32_e32 v5, v5, v11
    v_add_f32_e32 v3, v5, v3
    v_div_scale_f32 v5, null, v3, v3, 1.0
    v_div_scale_f32 v11, vcc_lo, 1.0, v3, 1.0
    v_rcp_f32_e32 v9, v5
    v_nop
    v_fma_f32 v10, -v5, v9, 1.0
    v_fmac_f32_e32 v9, v10, v9
    v_mul_f32_e32 v10, v11, v9
    v_fma_f32 v12, -v5, v10, v11
    v_fmac_f32_e32 v10, v12, v9
    s_wait_loadcnt 0x2
    v_fma_mix_f32_bf16 v12, v7, s7, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v7, v7, s11, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_fma_f32 v5, -v5, v10, v11
    v_add_f32_e32 v2, v2, v7
    v_lshlrev_b32_e32 v7, 4, v198
    v_div_fmas_f32 v5, v5, v9, v10
    s_wait_loadcnt 0x1
    v_fma_mix_f32_bf16 v9, v8, s8, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v8, v8, s12, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_div_fixup_f32 v3, v5, v3, 1.0
    v_add_f32_e32 v5, v6, v12
    s_wait_loadcnt 0x0
    v_fma_mix_f32_bf16 v6, v4, s9, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v4, v4, s13, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_add_f32_e32 v2, v2, v8
    v_readlane_b32 s6, v3, 16
    v_add_f32_e32 v5, v5, v9
    v_readlane_b32 s7, v3, 0
    v_add_f32_e32 v2, v2, v4
    v_mov_b32_e32 v3, s6
    v_fma_mixlo_bf16 v2, v2, v3, neg(0)
    v_add_f32_e32 v4, v5, v6
    v_mov_b32_e32 v5, s7
    v_lshlrev_b32_e32 v3, 16, v2
    v_fma_mixlo_bf16 v2, v4, v5, neg(0)
    v_and_b32_e32 v6, 0x70, v7
    v_lshlrev_b32_e32 v2, 16, v2
    s_mov_b32 s6, exec_lo
    ds_bpermute_b32 v4, v6, v3
    ds_bpermute_b32 v5, v6, v3 offset:8
    ds_bpermute_b32 v7, v6, v2 offset:8
    ds_bpermute_b32 v8, v6, v2
    ds_bpermute_b32 v10, v6, v3 offset:4
    ds_bpermute_b32 v9, v6, v3 offset:12
    ds_bpermute_b32 v11, v6, v2 offset:12
    ds_bpermute_b32 v12, v6, v2 offset:4
    v_and_b32_e32 v2, 24, v198
    v_and_b32_e32 v3, 0xffff0000, v33
    v_lshlrev_b32_e32 v6, 16, v32
    v_cmp_eq_u32_e32 vcc_lo, 0, v2
    v_lshlrev_b32_e32 v2, 16, v33
    s_wait_dscnt 0x5
    v_cndmask_b32_e32 v5, v5, v7, vcc_lo
    s_wait_dscnt 0x4
    v_cndmask_b32_e32 v4, v4, v8, vcc_lo
    v_and_b32_e32 v7, 0xffff0000, v32
    s_wait_dscnt 0x1
    v_cndmask_b32_e32 v9, v9, v11, vcc_lo
    s_wait_dscnt 0x0
    v_cndmask_b32_e32 v8, v10, v12, vcc_lo
    v_pk_mul_f32 v[10:11], v[2:3], v[4:5] neg_lo:[0,1] neg_hi:[0,1]
    v_pk_mul_f32 v[12:13], v[6:7], v[4:5]
    s_cselect_b32 vcc_lo, -1, 0
    v_pk_mul_f32 v[2:3], v[2:3], v[8:9]
    v_pk_add_f32 v[10:11], v[10:11], 0 op_sel_hi:[1,0]
    v_pk_mul_f32 v[6:7], v[6:7], v[8:9]
    v_pk_add_f32 v[2:3], v[12:13], v[2:3]
    v_pk_add_f32 v[6:7], v[10:11], v[6:7]
    v_cvt_pk_bf16_f32 v2, v2, v3
    v_cvt_pk_bf16_f32 v3, v6, v7
    v_and_b32_e32 v6, 0xffff0000, v2
    v_lshlrev_b32_e32 v7, 16, v2
    v_lshlrev_b32_e32 v10, 16, v3
    v_and_b32_e32 v11, 0xffff0000, v3
    v_cndmask_b32_e32 v2, v5, v6, vcc_lo
    v_cndmask_b32_e32 v3, v4, v7, vcc_lo
    v_cndmask_b32_e32 v5, v8, v10, vcc_lo
    v_cndmask_b32_e32 v4, v9, v11, vcc_lo
    v_maximum3_f32 v6, |v3|, |v5|, |v2|
    v_maximum_f32 v6, v6, |v4|
    v_maximum_f32_e64_dpp v6, v6, v6 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_maximum_f32_e64_dpp v6, v6, v6 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v7, v6 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_cmpx_gt_u32_e32 16, v221
    s_cbranch_execz .L_05d10
    v_maximum3_f32 v6, v6, v7, 0x2edbe6ff
    s_load_b64 s[8:9], s[36:37], 0x378 nv
    v_lshlrev_b32_e32 v194, 3, v221
    v_div_scale_f32 v7, null, 0x43e00000, 0x43e00000, v6
    v_div_scale_f32 v10, vcc_lo, v6, 0x43e00000, v6
    v_rcp_f32_e32 v8, v7
    v_nop
    v_fma_f32 v9, -v7, v8, 1.0
    v_fmac_f32_e32 v8, v9, v8
    v_mul_f32_e32 v9, v10, v8
    v_fma_f32 v11, -v7, v9, v10
    v_fmac_f32_e32 v9, v11, v8
    v_fma_f32 v7, -v7, v9, v10
    v_div_fmas_f32 v7, v7, v8, v9
    v_lshl_or_b32 v8, v31, 8, s5
    s_and_b32 s5, s20, 0xfffff4
    v_div_fixup_f32 v6, v7, 0x43e00000, v6
    v_and_b32_e32 v7, 0x7fffff, v6
    v_bfe_u32 v6, v6, 23, 8
    v_cmp_ne_u32_e32 vcc_lo, 0, v7
    v_add_co_ci_u32_e64 v6, null, 0, v6, vcc_lo
    v_med3_u32 v7, v6, 1, 0xfe
    v_mov_b16_e32 v6.h, 0
    v_lshlrev_b32_e32 v9, 23, v7
    v_mov_b16_e32 v6.l, v6.h
    v_lshl_or_b32 v7, v7, 24, s5
    v_sub_nc_u32_e32 v10, 0x7f000000, v9
    v_ashrrev_i32_e32 v9, 31, v8
    v_mul_f32_e32 v11, v2, v10
    v_mul_f32_e32 v12, v3, v10
    v_mul_f32_e32 v5, v5, v10
    v_mul_f32_e32 v4, v4, v10
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[2:3], s[8:9], v[194:195]
    v_maximumminimum_f32 v10, v11, s104, 0x43e00000
    v_maximumminimum_f32 v11, v12, s104, 0x43e00000
    v_maximumminimum_f32 v5, v5, s104, 0x43e00000
    v_maximumminimum_f32 v4, v4, s104, 0x43e00000
    v_add_nc_u64_e32 v[2:3], v[2:3], v[8:9]
    v_cvt_pk_fp8_f32 v6.l, v11, v5
    v_cvt_pk_fp8_f32 v6.h, v10, v4 op_sel:[0,0,1]
    global_store_b64 v[2:3], v[6:7], off scope:SCOPE_SYS
.L_05d10:
    s_or_b32 exec_lo, exec_lo, s6
.L_05d14:
    s_lshl_b64 s[6:7], s[70:71], 9
    s_cmp_lt_i32 s78, 0x50
    s_add_nc_u64 s[42:43], s[6:7], s[62:63]
    s_cbranch_scc1 .L_072c4
    s_add_co_i32 s5, s70, -1
    s_and_b32 s6, s19, exec_lo
    s_cselect_b32 s8, 43, s5
    s_cmp_gt_u32 s78, 0xef
    v_mov_b32_e32 v2, v0
    s_cbranch_scc1 .L_0681c
    s_mov_b32 s9, exec_lo
    v_cmpx_gt_i32_e32 0x60, v2
    s_cbranch_execz .L_067c8
    v_ashrrev_i32_e32 v3, 31, v2
    v_cmp_gt_i32_e32 vcc_lo, 0, v2
    s_load_b64 s[6:7], s[36:37], 0x108 nv
    s_add_co_i32 s10, s78, 0xffffffb0
    s_mul_i32 s12, s8, 0x4d
    v_lshrrev_b32_e32 v3, 30, v3
    s_lshl_b32 s11, s10, 5
    s_ashr_i32 s13, s12, 31
    s_lshl_b64 s[12:13], s[12:13], 3
    s_wait_dscnt 0x1
    v_add_nc_u32_e32 v5, v2, v3
    s_add_nc_u64 s[12:13], s[36:37], s[12:13]
    s_load_b128 s[12:15], s[12:13], 0x448 nv
    v_and_b32_e32 v8, -4, v5
    v_ashrrev_i32_e32 v5, 2, v5
    v_cmp_ne_u32_e64 s5, v2, v8
    v_sub_nc_u32_e32 v3, v2, v8
    s_and_b32 vcc_lo, vcc_lo, s5
    s_wait_dscnt 0x0
    v_mad_u32 v4, 0x1400, v3, s11
    v_subrev_co_ci_u32_e64 v106, null, 0, v5, vcc_lo
    v_cmp_eq_u32_e32 vcc_lo, 0, v3
    v_lshl_add_u32 v5, v106, 2, v3
    v_add_nc_u32_e32 v194, 0x5000, v4
    v_mad_u32 v8, 0x1400, v5, s11
    v_ashrrev_i32_e32 v5, 31, v4
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[6:7], v[194:195], 1, s[6:7]
    v_add_nc_u32_e32 v194, 0xa000, v4
    s_clause 0x2
    global_load_b128 v[84:87], v[6:7], off
    global_load_b128 v[80:83], v[6:7], off offset:16
    global_load_b128 v[76:79], v[6:7], off offset:32
    v_ashrrev_i32_e32 v9, 31, v8
    global_load_b128 v[72:75], v[6:7], off offset:48
    v_lshl_add_u64 v[6:7], v[194:195], 1, s[6:7]
    v_add_nc_u32_e32 v194, 0xf000, v4
    s_clause 0x2
    global_load_b128 v[68:71], v[6:7], off
    global_load_b128 v[64:67], v[6:7], off offset:16
    global_load_b128 v[48:51], v[6:7], off offset:32
    v_lshlrev_b64_e32 v[8:9], 1, v[8:9]
    global_load_b128 v[56:59], v[6:7], off offset:48
    v_lshl_add_u64 v[6:7], v[194:195], 1, s[6:7]
    v_add_nc_u32_e32 v194, 0x14000, v4
    v_lshl_add_u64 v[104:105], v[4:5], 1, s[6:7]
    v_add_nc_u64_e32 v[90:91], s[12:13], v[8:9]
    v_add_nc_u64_e32 v[88:89], s[14:15], v[8:9]
    v_lshl_add_u64 v[96:97], v[194:195], 1, s[6:7]
    s_clause 0x3
    global_load_b128 v[60:63], v[6:7], off
    global_load_b128 v[52:55], v[6:7], off offset:16
    global_load_b128 v[44:47], v[6:7], off offset:32
    global_load_b128 v[40:43], v[6:7], off offset:48
    global_load_b128 v[32:35], v[90:91], off
    global_load_b128 v[36:39], v[88:89], off
    global_load_b128 v[28:31], v[96:97], off
    global_load_b128 v[24:27], v[104:105], off
    global_load_b128 v[12:15], v[90:91], off offset:16
    global_load_b128 v[20:23], v[88:89], off offset:16
    global_load_b128 v[16:19], v[96:97], off offset:16
    global_load_b128 v[8:11], v[104:105], off offset:16
    global_load_b128 v[4:7], v[90:91], off offset:32
    global_load_b128 v[108:111], v[88:89], off offset:32
    global_load_b128 v[112:115], v[96:97], off offset:32
    global_load_b128 v[116:119], v[104:105], off offset:32
    global_load_b128 v[92:95], v[90:91], off offset:48
    global_load_b128 v[100:103], v[88:89], off offset:48
    global_load_b128 v[96:99], v[96:97], off offset:48
    global_load_b128 v[88:91], v[104:105], off offset:48
    s_wait_loadcnt 0x1b
    v_lshlrev_b32_e32 v105, 16, v84
    v_and_b32_e32 v121, 0xffff0000, v84
    s_wait_loadcnt 0x19
    v_lshlrev_b32_e32 v143, 16, v76
    v_and_b32_e32 v145, 0xffff0000, v76
    v_lshlrev_b32_e32 v149, 16, v78
    v_and_b32_e32 v151, 0xffff0000, v78
    v_lshlrev_b32_e32 v123, 16, v85
    s_wait_loadcnt 0x18
    v_lshlrev_b32_e32 v155, 16, v72
    s_wait_loadcnt 0x17
    v_lshlrev_b32_e32 v104, 16, v68
    v_and_b32_e32 v120, 0xffff0000, v68
    s_wait_loadcnt 0x15
    v_lshlrev_b32_e32 v142, 16, v48
    v_and_b32_e32 v144, 0xffff0000, v48
    v_lshlrev_b32_e32 v146, 16, v49
    v_and_b32_e32 v76, 0xffff0000, v49
    v_lshlrev_b32_e32 v148, 16, v50
    v_and_b32_e32 v150, 0xffff0000, v50
    v_lshlrev_b32_e32 v152, 16, v51
    v_and_b32_e32 v78, 0xffff0000, v51
    v_and_b32_e32 v157, 0xffff0000, v72
    v_lshlrev_b32_e32 v122, 16, v69
    s_wait_loadcnt 0x13
    v_lshlrev_b32_e32 v49, 16, v60
    v_and_b32_e32 v51, 0xffff0000, v60
    v_lshlrev_b32_e32 v154, 16, v56
    s_wait_loadcnt 0x10
    v_lshlrev_b32_e32 v187, 16, v40
    v_and_b32_e32 v189, 0xffff0000, v40
    s_wait_loadcnt 0xe
    v_fma_mix_f32_bf16 v40, v32, 1.0, v36 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    s_wait_loadcnt 0xd
    v_lshlrev_b32_e32 v48, 16, v28
    v_lshlrev_b32_e32 v191, 16, v41
    v_and_b32_e32 v41, 0xffff0000, v41
    v_fma_mix_f32_bf16 v32, v36, 1.0, v32 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_pk_fma_f32 v[104:105], v[40:41], v[104:105], 0 op_sel_hi:[0,1,0]
    v_and_b32_e32 v50, 0xffff0000, v28
    v_pk_fma_f32 v[48:49], v[40:41], v[48:49], 0 op_sel_hi:[0,1,0]
    v_and_b32_e32 v156, 0xffff0000, v56
    v_lshlrev_b32_e32 v158, 16, v57
    v_and_b32_e32 v72, 0xffff0000, v57
    v_lshlrev_b32_e32 v57, 16, v61
    v_fma_mix_f32_bf16 v28, v37, 1.0, v33 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    s_wait_loadcnt 0xc
    v_fma_mix_f32_bf16 v40, v40, v24, 0 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[104:105], v[32:33], v[120:121], v[104:105] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v56, 16, v29
    v_pk_fma_f32 v[48:49], v[32:33], v[50:51], v[48:49] op_sel_hi:[0,1,1]
    v_and_b32_e32 v85, 0xffff0000, v85
    v_lshlrev_b32_e32 v161, 16, v74
    v_and_b32_e32 v163, 0xffff0000, v74
    v_and_b32_e32 v84, 0xffff0000, v69
    v_lshlrev_b32_e32 v160, 16, v58
    v_and_b32_e32 v162, 0xffff0000, v58
    v_lshlrev_b32_e32 v164, 16, v59
    v_and_b32_e32 v74, 0xffff0000, v59
    v_and_b32_e32 v59, 0xffff0000, v61
    v_fma_mix_f32_bf16 v36, v37, 1.0, v33 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v37, v32, v24, v40 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[32:33], v[28:29], v[122:123], v[104:105] op_sel_hi:[0,1,1]
    v_and_b32_e32 v58, 0xffff0000, v29
    v_pk_fma_f32 v[48:49], v[28:29], v[56:57], v[48:49] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v125, 16, v86
    v_lshlrev_b32_e32 v124, 16, v70
    v_lshlrev_b32_e32 v61, 16, v62
    v_fma_mix_f32_bf16 v24, v34, 1.0, v38 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v37, v28, v25, v37 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[28:29], v[36:37], v[84:85], v[32:33] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v60, 16, v30
    v_pk_fma_f32 v[32:33], v[36:37], v[58:59], v[48:49] op_sel_hi:[0,1,1]
    v_and_b32_e32 v127, 0xffff0000, v86
    v_lshlrev_b32_e32 v131, 16, v80
    v_and_b32_e32 v133, 0xffff0000, v80
    v_and_b32_e32 v126, 0xffff0000, v70
    v_lshlrev_b32_e32 v130, 16, v64
    v_and_b32_e32 v132, 0xffff0000, v64
    v_lshlrev_b32_e32 v134, 16, v65
    v_and_b32_e32 v80, 0xffff0000, v65
    v_and_b32_e32 v65, 0xffff0000, v62
    v_fma_mix_f32_bf16 v34, v38, 1.0, v34 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v25, v36, v25, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[28:29], v[24:25], v[124:125], v[28:29] op_sel_hi:[0,1,1]
    v_and_b32_e32 v64, 0xffff0000, v30
    v_pk_fma_f32 v[32:33], v[24:25], v[60:61], v[32:33] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v129, 16, v87
    v_lshlrev_b32_e32 v137, 16, v82
    v_and_b32_e32 v139, 0xffff0000, v82
    v_lshlrev_b32_e32 v128, 16, v71
    v_lshlrev_b32_e32 v136, 16, v66
    v_and_b32_e32 v138, 0xffff0000, v66
    v_lshlrev_b32_e32 v140, 16, v67
    v_and_b32_e32 v82, 0xffff0000, v67
    v_lshlrev_b32_e32 v67, 16, v63
    v_fma_mix_f32_bf16 v30, v39, 1.0, v35 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v36, v24, v26, v25 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[24:25], v[34:35], v[126:127], v[28:29] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v66, 16, v31
    v_pk_fma_f32 v[28:29], v[34:35], v[64:65], v[32:33] op_sel_hi:[0,1,1]
    v_and_b32_e32 v87, 0xffff0000, v87
    v_and_b32_e32 v86, 0xffff0000, v71
    v_and_b32_e32 v63, 0xffff0000, v63
    v_fma_mix_f32_bf16 v32, v39, 1.0, v35 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v33, v34, v26, v36 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[24:25], v[30:31], v[128:129], v[24:25] op_sel_hi:[0,1,1]
    v_and_b32_e32 v62, 0xffff0000, v31
    v_pk_fma_f32 v[28:29], v[30:31], v[66:67], v[28:29] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v69, 16, v52
    s_wait_loadcnt 0xa
    v_fma_mix_f32_bf16 v26, v12, 1.0, v20 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v30, v30, v27, v33 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[24:25], v[32:33], v[86:87], v[24:25] op_sel_hi:[0,1,1]
    s_wait_loadcnt 0x9
    v_lshlrev_b32_e32 v68, 16, v16
    v_pk_fma_f32 v[28:29], v[32:33], v[62:63], v[28:29] op_sel_hi:[0,1,1]
    v_and_b32_e32 v71, 0xffff0000, v52
    v_fma_mix_f32_bf16 v12, v20, 1.0, v12 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v20, v32, v27, v30 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[24:25], v[26:27], v[130:131], v[24:25] op_sel_hi:[0,1,1]
    v_and_b32_e32 v70, 0xffff0000, v16
    v_pk_fma_f32 v[28:29], v[26:27], v[68:69], v[28:29] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v135, 16, v81
    v_lshlrev_b32_e32 v167, 16, v53
    v_fma_mix_f32_bf16 v16, v21, 1.0, v13 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    s_wait_loadcnt 0x8
    v_fma_mix_f32_bf16 v30, v26, v8, v20 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[24:25], v[12:13], v[132:133], v[24:25] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v166, 16, v17
    v_pk_fma_f32 v[26:27], v[12:13], v[70:71], v[28:29] op_sel_hi:[0,1,1]
    v_and_b32_e32 v81, 0xffff0000, v81
    v_and_b32_e32 v53, 0xffff0000, v53
    v_fma_mix_f32_bf16 v20, v21, 1.0, v13 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v21, v12, v8, v30 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[12:13], v[16:17], v[134:135], v[24:25] op_sel_hi:[0,1,1]
    v_and_b32_e32 v52, 0xffff0000, v17
    v_pk_fma_f32 v[24:25], v[16:17], v[166:167], v[26:27] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v169, 16, v54
    v_fma_mix_f32_bf16 v8, v14, 1.0, v22 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v21, v16, v9, v21 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[12:13], v[20:21], v[80:81], v[12:13] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v168, 16, v18
    v_pk_fma_f32 v[16:17], v[20:21], v[52:53], v[24:25] op_sel_hi:[0,1,1]
    v_and_b32_e32 v171, 0xffff0000, v54
    v_fma_mix_f32_bf16 v14, v22, 1.0, v14 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v9, v20, v9, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[12:13], v[8:9], v[136:137], v[12:13] op_sel_hi:[0,1,1]
    v_and_b32_e32 v170, 0xffff0000, v18
    v_pk_fma_f32 v[16:17], v[8:9], v[168:169], v[16:17] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v141, 16, v83
    v_lshlrev_b32_e32 v173, 16, v55
    v_fma_mix_f32_bf16 v18, v23, 1.0, v15 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v20, v8, v10, v9 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[8:9], v[14:15], v[138:139], v[12:13] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v172, 16, v19
    v_pk_fma_f32 v[12:13], v[14:15], v[170:171], v[16:17] op_sel_hi:[0,1,1]
    v_and_b32_e32 v83, 0xffff0000, v83
    v_and_b32_e32 v55, 0xffff0000, v55
    v_fma_mix_f32_bf16 v16, v23, 1.0, v15 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v14, v14, v10, v20 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[8:9], v[18:19], v[140:141], v[8:9] op_sel_hi:[0,1,1]
    v_and_b32_e32 v54, 0xffff0000, v19
    v_pk_fma_f32 v[12:13], v[18:19], v[172:173], v[12:13] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v175, 16, v44
    s_wait_loadcnt 0x6
    v_fma_mix_f32_bf16 v10, v4, 1.0, v108 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v14, v18, v11, v14 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[8:9], v[16:17], v[82:83], v[8:9] op_sel_hi:[0,1,1]
    s_wait_loadcnt 0x5
    v_lshlrev_b32_e32 v174, 16, v112
    v_pk_fma_f32 v[12:13], v[16:17], v[54:55], v[12:13] op_sel_hi:[0,1,1]
    v_and_b32_e32 v177, 0xffff0000, v44
    v_fma_mix_f32_bf16 v4, v108, 1.0, v4 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v11, v16, v11, v14 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[8:9], v[10:11], v[142:143], v[8:9] op_sel_hi:[0,1,1]
    v_and_b32_e32 v176, 0xffff0000, v112
    v_pk_fma_f32 v[12:13], v[10:11], v[174:175], v[12:13] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v147, 16, v77
    v_lshlrev_b32_e32 v179, 16, v45
    v_fma_mix_f32_bf16 v14, v109, 1.0, v5 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    s_wait_loadcnt 0x4
    v_fma_mix_f32_bf16 v15, v10, v116, v11 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[8:9], v[4:5], v[144:145], v[8:9] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v178, 16, v113
    v_pk_fma_f32 v[10:11], v[4:5], v[176:177], v[12:13] op_sel_hi:[0,1,1]
    v_and_b32_e32 v77, 0xffff0000, v77
    v_and_b32_e32 v45, 0xffff0000, v45
    v_fma_mix_f32_bf16 v12, v109, 1.0, v5 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v13, v4, v116, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[4:5], v[14:15], v[146:147], v[8:9] op_sel_hi:[0,1,1]
    v_and_b32_e32 v44, 0xffff0000, v113
    v_pk_fma_f32 v[8:9], v[14:15], v[178:179], v[10:11] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v181, 16, v46
    v_fma_mix_f32_bf16 v10, v6, 1.0, v110 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v11, v14, v117, v13 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[4:5], v[12:13], v[76:77], v[4:5] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v180, 16, v114
    v_pk_fma_f32 v[8:9], v[12:13], v[44:45], v[8:9] op_sel_hi:[0,1,1]
    v_and_b32_e32 v183, 0xffff0000, v46
    v_fma_mix_f32_bf16 v6, v110, 1.0, v6 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v11, v12, v117, v11 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[4:5], v[10:11], v[148:149], v[4:5] op_sel_hi:[0,1,1]
    v_and_b32_e32 v182, 0xffff0000, v114
    v_pk_fma_f32 v[8:9], v[10:11], v[180:181], v[8:9] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v153, 16, v79
    v_lshlrev_b32_e32 v185, 16, v47
    v_fma_mix_f32_bf16 v12, v111, 1.0, v7 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v11, v10, v118, v11 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[4:5], v[6:7], v[150:151], v[4:5] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v184, 16, v115
    v_pk_fma_f32 v[8:9], v[6:7], v[182:183], v[8:9] op_sel_hi:[0,1,1]
    v_and_b32_e32 v79, 0xffff0000, v79
    v_and_b32_e32 v47, 0xffff0000, v47
    v_fma_mix_f32_bf16 v10, v111, 1.0, v7 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v11, v6, v118, v11 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[4:5], v[12:13], v[152:153], v[4:5] op_sel_hi:[0,1,1]
    v_and_b32_e32 v46, 0xffff0000, v115
    v_pk_fma_f32 v[6:7], v[12:13], v[184:185], v[8:9] op_sel_hi:[0,1,1]
    s_wait_loadcnt 0x2
    v_fma_mix_f32_bf16 v8, v92, 1.0, v100 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v9, v12, v119, v11 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[4:5], v[10:11], v[78:79], v[4:5] op_sel_hi:[0,1,1]
    s_wait_loadcnt 0x1
    v_lshlrev_b32_e32 v186, 16, v96
    v_pk_fma_f32 v[6:7], v[10:11], v[46:47], v[6:7] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v12, v100, 1.0, v92 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v9, v10, v119, v9 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[4:5], v[8:9], v[154:155], v[4:5] op_sel_hi:[0,1,1]
    v_and_b32_e32 v188, 0xffff0000, v96
    v_pk_fma_f32 v[6:7], v[8:9], v[186:187], v[6:7] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v159, 16, v73
    v_fma_mix_f32_bf16 v10, v101, 1.0, v93 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    s_wait_loadcnt 0x0
    v_fma_mix_f32_bf16 v9, v8, v88, v9 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[4:5], v[12:13], v[156:157], v[4:5] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v190, 16, v97
    v_pk_fma_f32 v[6:7], v[12:13], v[188:189], v[6:7] op_sel_hi:[0,1,1]
    v_and_b32_e32 v73, 0xffff0000, v73
    v_fma_mix_f32_bf16 v8, v101, 1.0, v93 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v9, v12, v88, v9 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[4:5], v[10:11], v[158:159], v[4:5] op_sel_hi:[0,1,1]
    v_and_b32_e32 v40, 0xffff0000, v97
    v_pk_fma_f32 v[6:7], v[10:11], v[190:191], v[6:7] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v193, 16, v42
    v_fma_mix_f32_bf16 v12, v94, 1.0, v102 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v9, v10, v89, v9 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[4:5], v[8:9], v[72:73], v[4:5] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v192, 16, v98
    v_pk_fma_f32 v[6:7], v[8:9], v[40:41], v[6:7] op_sel_hi:[0,1,1]
    v_and_b32_e32 v197, 0xffff0000, v42
    v_fma_mix_f32_bf16 v10, v102, 1.0, v94 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v9, v8, v89, v9 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[4:5], v[12:13], v[160:161], v[4:5] op_sel_hi:[0,1,1]
    v_and_b32_e32 v196, 0xffff0000, v98
    v_pk_fma_f32 v[6:7], v[12:13], v[192:193], v[6:7] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v165, 16, v75
    v_lshlrev_b32_e32 v201, 16, v43
    v_fma_mix_f32_bf16 v8, v103, 1.0, v95 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v9, v12, v90, v9 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[4:5], v[10:11], v[162:163], v[4:5] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v200, 16, v99
    v_pk_fma_f32 v[6:7], v[10:11], v[196:197], v[6:7] op_sel_hi:[0,1,1]
    v_and_b32_e32 v75, 0xffff0000, v75
    v_and_b32_e32 v43, 0xffff0000, v43
    v_fma_mix_f32_bf16 v12, v103, 1.0, v95 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v9, v10, v90, v9 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[4:5], v[8:9], v[164:165], v[4:5] op_sel_hi:[0,1,1]
    v_and_b32_e32 v42, 0xffff0000, v99
    v_pk_fma_f32 v[6:7], v[8:9], v[200:201], v[6:7] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v8, v8, v91, v9 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[4:5], v[12:13], v[74:75], v[4:5] op_sel_hi:[0,1,1]
    v_pk_fma_f32 v[6:7], v[12:13], v[42:43], v[6:7] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v12, v12, v91, v8 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_mov_b32_dpp v9, v5 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v8, v4 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v11, v7 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v10, v6 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v12, v12, v12 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_pk_add_f32 v[4:5], v[4:5], v[8:9]
    v_pk_add_f32 v[6:7], v[6:7], v[10:11]
    v_mov_b32_dpp v13, v12 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v9, v5 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v8, v4 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v11, v7 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v10, v6 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_067c8
    v_lshl_add_u32 v3, s10, 8, v106
    v_pk_add_f32 v[4:5], v[4:5], v[8:9]
    v_add_f32_e32 v8, v12, v13
    v_pk_add_f32 v[6:7], v[6:7], v[10:11]
    s_add_nc_u64 s[6:7], s[82:83], 0x80000
    v_add_nc_u32_e32 v9, 32, v3
    v_add_nc_u32_e32 v10, 64, v3
    v_add_nc_u32_e32 v11, 0x60, v3
    v_add_nc_u32_e32 v12, 0x80, v3
    global_store_b32 v3, v8, s[6:7] scale_offset scope:SCOPE_DEV
    global_store_b32 v9, v5, s[6:7] scale_offset scope:SCOPE_DEV
    global_store_b32 v10, v4, s[6:7] scale_offset scope:SCOPE_DEV
    global_store_b32 v11, v7, s[6:7] scale_offset scope:SCOPE_DEV
    global_store_b32 v12, v6, s[6:7] scale_offset scope:SCOPE_DEV
.L_067c8:
    s_or_b32 exec_lo, exec_lo, s9
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_mov_b32 s5, exec_lo
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 0, v2
    s_cbranch_execz .L_06818
    s_mov_b32 s6, exec_lo
    v_mbcnt_lo_u32_b32 v3, s6, 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v3
    s_and_b32 s7, exec_lo, vcc_lo
    s_mov_b32 exec_lo, s7
    s_cbranch_execz .L_06818
    s_bcnt1_i32_b32 s6, s6
    v_mov_b32_e32 v3, s6
    global_atomic_add_u32 v195, v3, s[42:43] offset:444 scope:SCOPE_DEV
.L_06818:
    s_or_b32 exec_lo, exec_lo, s5
.L_0681c:
    s_add_co_i32 s9, s78, 0xffffff46
    s_cmp_gt_u32 s9, 5
    s_cbranch_scc1 .L_072c4
    v_cmp_eq_u32_e64 s5, 0, v2
    s_and_saveexec_b32 s10, s5
    s_cbranch_execz .L_068b4
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    global_load_b32 v3, v195, s[42:43] offset:444 scope:SCOPE_DEV
    s_wait_loadcnt 0x0
    v_cmp_lt_i32_e32 vcc_lo, 0x9f, v3
    s_cbranch_vccnz .L_068a4
    s_mov_b64 s[6:7], 0
.L_0686c:
    s_sleep 1
    global_load_b32 v3, v195, s[42:43] offset:444 scope:SCOPE_DEV
    v_cmp_gt_u64_e64 s11, 0x8f0d17f, s[6:7]
    s_add_nc_u64 s[6:7], s[6:7], 1
    s_wait_loadcnt 0x0
    v_cmp_gt_i32_e32 vcc_lo, 0xa0, v3
    s_and_b32 s11, s11, vcc_lo
    s_and_b32 vcc_lo, exec_lo, s11
    s_cbranch_vccnz .L_0686c
.L_068a4:
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
.L_068b4:
    s_or_b32 exec_lo, exec_lo, s10
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_add_nc_u64 s[26:27], s[82:83], 0xd0000
    s_mov_b32 s7, exec_lo
    s_barrier_wait 1
    v_cmpx_gt_i32_e32 0xc8, v2
    s_cbranch_execz .L_06c44
    v_mul_hi_i32 v3, 0x51eb851f, v2
    v_cmp_gt_i32_e32 vcc_lo, 0, v2
    s_add_nc_u64 s[10:11], s[82:83], 0x80000
    s_wait_dscnt 0x0
    v_lshrrev_b32_e32 v4, 31, v3
    v_ashrrev_i32_e32 v3, 3, v3
    v_add_nc_u32_e32 v3, v3, v4
    v_mul_lo_u32 v4, v3, 25
    v_cmp_ne_u32_e64 s6, v2, v4
    v_sub_nc_u32_e32 v4, v2, v4
    s_and_b32 vcc_lo, vcc_lo, s6
    s_mul_i32 s6, s9, 0x1b00
    v_subrev_co_ci_u32_e64 v3, null, 0, v3, vcc_lo
    v_lshl_add_u32 v3, v3, 5, v4
    v_add_nc_u32_e32 v4, s6, v3
    v_add3_u32 v5, 0x100, s6, v3
    s_mul_i32 s6, s9, 27
    global_load_b32 v6, v4, s[10:11] scale_offset
    global_load_b32 v7, v5, s[10:11] scale_offset
    v_add_nc_u32_e32 v8, 0x100, v5
    v_add_nc_u32_e32 v9, 0x200, v5
    v_add_nc_u32_e32 v10, 0x300, v5
    v_add_nc_u32_e32 v11, 0x400, v5
    v_add_nc_u32_e32 v12, 0x500, v5
    global_load_b32 v8, v8, s[10:11] scale_offset
    global_load_b32 v9, v9, s[10:11] scale_offset
    global_load_b32 v10, v10, s[10:11] scale_offset
    global_load_b32 v11, v11, s[10:11] scale_offset
    v_add_nc_u32_e32 v13, 0x600, v5
    global_load_b32 v12, v12, s[10:11] scale_offset
    v_add_nc_u32_e32 v14, 0x700, v5
    v_add_nc_u32_e32 v15, 0x800, v5
    v_add_nc_u32_e32 v16, 0x900, v5
    global_load_b32 v13, v13, s[10:11] scale_offset
    v_add_nc_u32_e32 v17, 0xa00, v5
    global_load_b32 v14, v14, s[10:11] scale_offset
    global_load_b32 v15, v15, s[10:11] scale_offset
    global_load_b32 v16, v16, s[10:11] scale_offset
    v_add_nc_u32_e32 v18, 0xb00, v5
    global_load_b32 v17, v17, s[10:11] scale_offset
    v_add_nc_u32_e32 v19, 0xc00, v5
    v_add_nc_u32_e32 v20, 0xd00, v5
    v_add_nc_u32_e32 v21, 0xe00, v5
    global_load_b32 v18, v18, s[10:11] scale_offset
    v_add_nc_u32_e32 v22, 0xf00, v5
    global_load_b32 v19, v19, s[10:11] scale_offset
    global_load_b32 v20, v20, s[10:11] scale_offset
    global_load_b32 v21, v21, s[10:11] scale_offset
    v_add_nc_u32_e32 v23, 0x1000, v5
    global_load_b32 v22, v22, s[10:11] scale_offset
    v_add_nc_u32_e32 v24, 0x1100, v5
    v_add_nc_u32_e32 v25, 0x1200, v5
    v_add_nc_u32_e32 v26, 0x1300, v5
    global_load_b32 v23, v23, s[10:11] scale_offset
    v_add_nc_u32_e32 v27, 0x1400, v5
    global_load_b32 v24, v24, s[10:11] scale_offset
    global_load_b32 v25, v25, s[10:11] scale_offset
    global_load_b32 v26, v26, s[10:11] scale_offset
    v_add_nc_u32_e32 v28, 0x1500, v5
    global_load_b32 v27, v27, s[10:11] scale_offset
    v_add_nc_u32_e32 v29, 0x1600, v5
    s_min_u32 s12, s6, 0x86
    v_add_nc_u32_e32 v5, 0x1700, v5
    global_load_b32 v28, v28, s[10:11] scale_offset
    s_lshl_b32 s12, s12, 8
    global_load_b32 v29, v29, s[10:11] scale_offset
    v_add3_u32 v30, v3, s12, 0x1900
    s_min_u32 s6, s6, 0x85
    global_load_b32 v30, v30, s[10:11] scale_offset
    global_load_b32 v5, v5, s[10:11] scale_offset
    s_lshl_b32 s6, s6, 8
    s_cmp_eq_u32 s9, 5
    v_add3_u32 v3, v3, s6, 0x1a00
    s_cselect_b32 s6, -1, 0
    v_mad_u32 v4, 0xffffe600, s9, v4
    global_load_b32 v3, v3, s[10:11] scale_offset
    s_wait_loadcnt 0x1a
    v_add_f32_e32 v6, 0, v6
    s_wait_loadcnt 0x19
    v_add_f32_e32 v6, v6, v7
    s_wait_loadcnt 0x18
    v_add_f32_e32 v6, v6, v8
    s_wait_loadcnt 0x17
    v_add_f32_e32 v6, v6, v9
    s_wait_loadcnt 0x16
    v_add_f32_e32 v6, v6, v10
    s_wait_loadcnt 0x15
    v_add_f32_e32 v6, v6, v11
    s_wait_loadcnt 0x14
    v_add_f32_e32 v6, v6, v12
    s_wait_loadcnt 0x13
    v_add_f32_e32 v6, v6, v13
    s_wait_loadcnt 0x12
    v_add_f32_e32 v6, v6, v14
    s_wait_loadcnt 0x11
    v_add_f32_e32 v6, v6, v15
    s_wait_loadcnt 0x10
    v_add_f32_e32 v6, v6, v16
    s_wait_loadcnt 0x2
    v_cndmask_b32_e64 v7, v30, 0, s6

// ==== attention: merge of the key parts (end of D) ====
    v_add_f32_e32 v6, v6, v17
    v_add_f32_e32 v6, v6, v18
    s_wait_loadcnt 0x0
    v_cndmask_b32_e64 v3, v3, 0, s6
    v_add_f32_e32 v6, v6, v19
    v_add_f32_e32 v6, v6, v20
    v_add_f32_e32 v6, v6, v21
    v_add_f32_e32 v6, v6, v22
    v_add_f32_e32 v6, v6, v23
    v_add_f32_e32 v6, v6, v24
    v_add_f32_e32 v6, v6, v25
    v_add_f32_e32 v6, v6, v26
    v_add_f32_e32 v6, v6, v27
    v_add_f32_e32 v6, v6, v28
    v_add_f32_e32 v6, v6, v29
    v_add_f32_e32 v5, v6, v5
    v_add_f32_e32 v5, v5, v7
    v_add_f32_e32 v3, v5, v3
    global_store_b32 v4, v3, s[26:27] scale_offset scope:SCOPE_DEV
.L_06c44:
    s_or_b32 exec_lo, exec_lo, s7
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s6, s5
    s_cbranch_execz .L_06c90
    s_mov_b32 s7, exec_lo
    v_mbcnt_lo_u32_b32 v3, s7, 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v3
    s_and_b32 s9, exec_lo, vcc_lo
    s_mov_b32 exec_lo, s9
    s_cbranch_execz .L_06c90
    s_bcnt1_i32_b32 s7, s7
    v_mov_b32_e32 v3, s7
    global_atomic_add_u32 v195, v3, s[42:43] offset:448 scope:SCOPE_DEV
.L_06c90:
    s_or_b32 exec_lo, exec_lo, s6
    s_cmp_lg_u32 s78, 0xbf
    s_cbranch_scc1 .L_072c4
    s_mul_i32 s6, s8, 0x4d
    s_ashr_i32 s7, s6, 31
    s_lshl_b64 s[6:7], s[6:7], 3
    s_add_nc_u64 s[6:7], s[36:37], s[6:7]
    s_load_b128 s[12:15], s[6:7], 0x458 nv
    s_clause 0x1
    s_load_b128 s[8:11], s[36:37], 0x118 nv
    s_load_b64 s[24:25], s[36:37], 0x128 nv
    s_and_saveexec_b32 s22, s5
    s_cbranch_execz .L_06d48
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    global_load_b32 v3, v195, s[42:43] offset:448 scope:SCOPE_DEV
    s_wait_loadcnt 0x0
    v_cmp_lt_i32_e32 vcc_lo, 5, v3
    s_cbranch_vccnz .L_06d38
    s_mov_b64 s[6:7], 0
.L_06d04:
    s_sleep 1
    global_load_b32 v3, v195, s[42:43] offset:448 scope:SCOPE_DEV
    v_cmp_gt_u64_e64 s23, 0x8f0d17f, s[6:7]
    s_add_nc_u64 s[6:7], s[6:7], 1
    s_wait_loadcnt 0x0
    v_cmp_gt_i32_e32 vcc_lo, 6, v3
    s_and_b32 s23, s23, vcc_lo
    s_and_b32 vcc_lo, exec_lo, s23
    s_cbranch_vccnz .L_06d04
.L_06d38:
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
.L_06d48:
    s_or_b32 exec_lo, exec_lo, s22
    v_ashrrev_i32_e32 v3, 31, v2
    v_cmp_gt_i32_e32 vcc_lo, 0, v2
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_lshrrev_b32_e32 v3, 27, v3
    v_add_nc_u32_e32 v3, v2, v3
    s_wait_dscnt 0x0
    v_and_b32_e32 v4, 0xffffffe0, v3
    v_ashrrev_i32_e32 v3, 5, v3
    s_barrier_wait 1
    v_cmp_ne_u32_e64 s6, v2, v4
    v_sub_nc_u32_e32 v2, v2, v4
    s_and_b32 vcc_lo, vcc_lo, s6
    s_mov_b32 s6, exec_lo
    v_subrev_co_ci_u32_e64 v3, null, 0, v3, vcc_lo
    v_lshlrev_b32_e32 v6, 7, v3
    v_add3_u32 v5, 0x36280, 0, v6
    v_cmpx_gt_i32_e32 25, v2
    s_cbranch_execz .L_06e9c
    v_mul_lo_u16 v4.l, v2.l, 41
    v_lshrrev_b16 v4.h, 15, v4.l op_sel:[0,0,1]
    v_ashrrev_i16 v4.l, 10, v4.l
    v_add_nc_u16 v4.l, v4.l, v4.h op_sel:[0,1,0]
    v_mul_lo_u16 v4.l, v4.l, 25
    v_sub_nc_u16 v4.l, v2.l, v4.l
    v_bfe_i32 v4, v4, 0, 8
    v_lshl_add_u32 v4, v3, 5, v4
    global_load_b32 v7, v4, s[26:27] scale_offset
    v_add_nc_u32_e32 v8, 0x100, v4
    v_add_nc_u32_e32 v9, 0x200, v4
    v_add_nc_u32_e32 v10, 0x300, v4
    v_add_nc_u32_e32 v11, 0x400, v4
    v_add_nc_u32_e32 v4, 0x500, v4
    global_load_b32 v8, v8, s[26:27] scale_offset
    global_load_b32 v9, v9, s[26:27] scale_offset
    global_load_b32 v10, v10, s[26:27] scale_offset
    global_load_b32 v11, v11, s[26:27] scale_offset
    global_load_b32 v4, v4, s[26:27] scale_offset
    s_wait_loadcnt 0x5
    v_add_f32_e32 v7, 0, v7
    s_wait_loadcnt 0x4
    v_add_f32_e32 v7, v7, v8
    s_wait_loadcnt 0x3
    v_add_f32_e32 v7, v7, v9
    s_wait_loadcnt 0x2
    v_add_f32_e32 v7, v7, v10
    s_wait_loadcnt 0x1
    v_add_f32_e32 v7, v7, v11
    s_wait_loadcnt 0x0
    v_add_f32_e32 v4, v7, v4
    v_lshl_add_u32 v7, v2, 2, v5
    ds_store_b32 v7, v4
.L_06e9c:
    s_or_b32 exec_lo, exec_lo, s6
    v_bfe_i32 v4, v2, 0, 8
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_add3_u32 v6, 0, v6, 0x362e0
    s_mov_b32 s6, exec_lo
    v_lshrrev_b16 v4.l, 11, v4.l
    v_and_b16 v4.l, v4.l, 15
    v_add_nc_u16 v4.l, v2.l, v4.l
    s_barrier_wait 1
    v_and_b16 v4.l, 0xf0, v4.l
    ds_load_b32 v10, v6
    v_sub_nc_u16 v4.l, v2.l, v4.l
    v_bfe_i32 v4, v4, 0, 8
    v_add_nc_u32_e32 v9, 8, v4
    s_wait_kmcnt 0x0
    global_load_b32 v8, v195, s[12:13] offset:8
    global_load_b32 v7, v9, s[14:15] scale_offset
    v_lshl_add_u32 v6, v9, 2, v5
    s_wait_dscnt 0x0
    v_mul_f32_e32 v9, 0x384ccccd, v10
    ds_load_b32 v6, v6
    v_add_f32_e32 v9, 0x1e3ce508, v9
    v_rsq_f32_e32 v9, v9
    v_cmpx_gt_i32_e32 4, v2
    s_cbranch_execz .L_07074
    v_bfe_i32 v10, v2, 0, 8
    global_load_b64 v[12:13], v195, s[12:13]
    v_lshrrev_b16 v10.l, 13, v10.l
    v_and_b16 v10.l, v10.l, 3
    v_add_nc_u16 v10.l, v2.l, v10.l
    v_and_b16 v10.l, v10.l, -4
    v_sub_nc_u16 v10.l, v2.l, v10.l
    v_bfe_i32 v14, v10, 0, 8
    v_bfe_i32 v10, v10, 0, 8
    v_add_nc_u32_e32 v15, 4, v14
    v_ashrrev_i32_e32 v11, 31, v10
    v_lshl_add_u32 v5, v15, 2, v5
    v_lshl_add_u64 v[10:11], v[10:11], 2, s[14:15]
    global_load_b32 v10, v[10:11], off
    global_load_b32 v11, v15, s[14:15] scale_offset
    v_add_nc_u32_e32 v15, -16, v5
    ds_load_b32 v15, v15
    ds_load_b32 v5, v5
    s_wait_dscnt 0x1
    v_mul_f32_e32 v15, v9, v15
    s_wait_dscnt 0x0
    v_mul_f32_e32 v5, v9, v5
    s_wait_loadcnt 0x2
    v_mul_f32_e32 v12, v12, v15
    v_mul_f32_e32 v5, v13, v5
    s_wait_loadcnt 0x1
    v_add_f32_e32 v10, v10, v12
    s_wait_loadcnt 0x0
    v_add_f32_e32 v5, v11, v5
    v_lshl_add_u32 v11, v3, 2, v14
    v_mul_f32_e32 v10, 0xbfb8aa3b, v10
    v_mul_f32_e32 v5, 0xbfb8aa3b, v5
    v_exp_f32_e32 v10, v10
    v_nop
    v_add_f32_e32 v10, 1.0, v10
    v_exp_f32_e32 v5, v5
    v_nop
    v_add_f32_e32 v5, 1.0, v5
    v_rcp_f32_e32 v10, v10
    v_nop
    v_add_f32_e32 v10, 0x358637bd, v10
    v_rcp_f32_e32 v5, v5
    v_nop
    v_add_f32_e32 v5, v5, v5
    s_clause 0x1
    global_store_b32 v11, v10, s[8:9] scale_offset scope:SCOPE_DEV
    global_store_b32 v11, v5, s[10:11] scale_offset scope:SCOPE_DEV
.L_07074:
    s_or_b32 exec_lo, exec_lo, s6
    s_wait_dscnt 0x0
    v_mul_f32_e32 v5, v6, v9
    s_mov_b32 s6, 16
    s_wait_loadcnt 0x1
    v_mul_f32_e32 v5, v8, v5
    s_wait_loadcnt 0x0
    v_add_f32_e32 v5, v7, v5
    v_maximum_f32_e64_dpp v6, v5, v5 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_maximum_f32_e64_dpp v6, v6, v6 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_sub_f32_e32 v5, v5, v6
    v_mul_f32_e32 v5, 0x3fb8aa3b, v5
    v_exp_f32_e32 v5, v5
    v_nop
    v_add_f32_dpp v6, v5, v5 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v6, v6, v6 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_rcp_f32_e32 v6, v6
    v_nop
    v_mul_f32_e32 v5, v5, v6
    v_add_f32_e32 v5, 0x358637bd, v5
    v_add_f32_dpp v6, v5, v5 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v6, v6, v6 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_e32 v6, 0x358637bd, v6
    v_rcp_f32_e32 v6, v6
    v_nop
    v_mul_f32_e32 v6, v5, v6
    s_branch .L_0716c
.L_0710c:
    v_add_f32_dpp v6, v5, v5 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    s_add_co_i32 s6, s6, -4
    s_mov_b32 s7, 0
    v_add_f32_dpp v6, v6, v6 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_e32 v6, 0x358637bd, v6
    v_rcp_f32_e32 v6, v6
    v_nop
    v_mul_f32_e32 v6, v5, v6
    v_add_f32_dpp v7, v6, v6 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v7, v7, v7 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_e32 v7, 0x358637bd, v7
    v_rcp_f32_e32 v7, v7
    v_nop
    v_mul_f32_e32 v6, v6, v7
.L_0715c:
    s_and_b32 s7, s7, exec_lo
    s_cselect_b32 s7, 1, 0
    s_cmp_lg_u32 s7, 1
    s_cbranch_scc0 .L_07254
.L_0716c:
    v_add_f32_dpp v5, v6, v6 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    s_cmp_eq_u32 s6, 0
    v_add_f32_dpp v5, v5, v5 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_e32 v5, 0x358637bd, v5
    v_rcp_f32_e32 v5, v5
    v_nop
    v_mul_f32_e32 v5, v6, v5
    v_add_f32_dpp v6, v5, v5 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v6, v6, v6 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_e32 v6, 0x358637bd, v6
    v_rcp_f32_e32 v6, v6
    v_nop
    v_mul_f32_e32 v5, v5, v6
    v_add_f32_dpp v6, v5, v5 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v6, v6, v6 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_e32 v6, 0x358637bd, v6
    v_rcp_f32_e32 v6, v6
    v_nop
    v_mul_f32_e32 v5, v5, v6
    v_add_f32_dpp v6, v5, v5 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v6, v6, v6 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_e32 v6, 0x358637bd, v6
    v_rcp_f32_e32 v6, v6
    v_nop
    v_mul_f32_e32 v5, v5, v6
    v_add_f32_dpp v6, v5, v5 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v6, v6, v6 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_e32 v6, 0x358637bd, v6
    v_rcp_f32_e32 v6, v6
    v_nop
    v_mul_f32_e32 v5, v5, v6
    v_add_f32_dpp v6, v5, v5 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v6, v6, v6 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_e32 v6, 0x358637bd, v6
    v_rcp_f32_e32 v6, v6
    v_nop
    v_mul_f32_e32 v5, v5, v6
    s_cbranch_scc0 .L_0710c
    s_mov_b32 s7, -1
    s_branch .L_0715c
.L_07254:
    s_mov_b32 s6, exec_lo
    v_cmpx_gt_i32_e32 16, v2
    s_cbranch_execz .L_07274
    v_lshl_add_u32 v2, v3, 4, v4
    global_store_b32 v2, v5, s[24:25] scale_offset scope:SCOPE_DEV
.L_07274:
    s_or_b32 exec_lo, exec_lo, s6
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s6, s5
    s_cbranch_execz .L_072c0
    s_mov_b32 s5, exec_lo
    v_mbcnt_lo_u32_b32 v2, s5, 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v2
    s_and_b32 s7, exec_lo, vcc_lo
    s_mov_b32 exec_lo, s7
    s_cbranch_execz .L_072c0
    s_bcnt1_i32_b32 s5, s5
    v_mov_b32_e32 v2, s5
    global_atomic_add_u32 v195, v2, s[42:43] offset:452 scope:SCOPE_DEV
.L_072c0:
    s_or_b32 exec_lo, exec_lo, s6
.L_072c4:
    s_cmp_lg_u32 s21, 0
    s_cselect_b32 s5, -1, 0
    s_xor_b32 s6, s19, -1
    s_or_b32 s5, s6, s5
    s_get_pc_i64 s[6:7]
    s_and_b32 vcc_lo, exec_lo, s5
    s_cbranch_vccz .L_1682c
.L_072e0:
    s_or_b32 s12, s17, 0x80000005
    s_cmp_lt_i32 s78, 0x80
    s_cselect_b32 s5, -1, 0
    s_bitcmp1_b32 s78, 3
    s_cselect_b32 s6, -1, 0
    s_or_b32 s5, s5, s6
    s_add_nc_u64 s[6:7], s[48:49], 0xe2000
    s_and_b32 vcc_lo, exec_lo, s5
    s_cbranch_vccnz .L_08558
    s_add_co_i32 s5, s78, 0xffffff80
    s_and_b32 s8, s78, 7
    s_ashr_i32 s9, s5, 1
    s_ashr_i32 s5, s5, 31
    s_and_b32 s10, s9, -8
    s_lshr_b32 s5, s5, 27
    s_or_b32 s13, s10, s8
    v_lshlrev_b32_e32 v3, 14, v231
    s_add_co_i32 s5, s13, s5
    s_load_b64 s[22:23], s[36:37], 0x378 nv
    s_and_b32 s15, s5, 0xffffffe0
    s_ashr_i32 s5, s5, 5
    s_cmp_lg_u32 s13, s15
    v_lshlrev_b32_e32 v174, 8, v231
    s_cselect_b32 s8, -1, 0
    s_cmp_lt_i32 s9, 0
    v_mul_u32_u24_e32 v173, 40, v234
    s_cselect_b32 s9, -1, 0
    v_lshlrev_b32_e32 v194, 3, v224
    s_and_b32 s8, s9, s8
    s_sub_co_ci_u32 s14, s5, 0
    s_sub_co_i32 s15, s13, s15
    s_lshl_b32 s19, s14, 10
    s_load_b128 s[8:11], s[80:81], 0x3d8 nv
    v_lshl_or_b32 v2, v234, 4, s19
    v_lshlrev_b32_e32 v83, 5, v231
    v_or_b32_e32 v172, v173, v241
    v_or3_b32 v90, v194, s19, v174
    v_lshl_add_u32 v58, s15, 5, v2
    v_lshl_add_u32 v130, v172, 11, v90
    v_lshl_or_b32 v2, v58, 12, v3
    v_ashrrev_i32_e32 v3, 31, v58
    v_or_b32_e32 v59, v58, v224
    v_cmp_gt_i32_e64 s5, 0, v58
    v_or3_b32 v94, v2, v209, v239
    v_lshrrev_b32_e32 v26, 27, v3
    s_wait_kmcnt 0x0
    s_clause 0xb
    global_load_b128 v[114:117], v94, s[8:9] th:TH_LOAD_NT
    global_load_b128 v[118:121], v94, s[8:9] offset:512 th:TH_LOAD_NT
    global_load_b128 v[122:125], v94, s[8:9] offset:1024 th:TH_LOAD_NT
    global_load_b128 v[126:129], v94, s[8:9] offset:1536 th:TH_LOAD_NT
    global_load_b128 v[98:101], v94, s[8:9] offset:2048 th:TH_LOAD_NT
    global_load_b128 v[102:105], v94, s[8:9] offset:2560 th:TH_LOAD_NT
    global_load_b128 v[106:109], v94, s[8:9] offset:3072 th:TH_LOAD_NT
    global_load_b128 v[110:113], v94, s[8:9] offset:3584 th:TH_LOAD_NT
    global_load_b128 v[66:69], v94, s[8:9] offset:4096 th:TH_LOAD_NT
    global_load_b128 v[70:73], v94, s[8:9] offset:4608 th:TH_LOAD_NT
    global_load_b128 v[74:77], v94, s[8:9] offset:5120 th:TH_LOAD_NT

// ==== seam: mixing weights and Sinkhorn (1/3) ====
    global_load_b128 v[78:81], v94, s[8:9] offset:5632 th:TH_LOAD_NT
    s_wait_dscnt 0x0
    s_clause 0x5
    global_load_b128 v[2:5], v94, s[8:9] offset:6144 th:TH_LOAD_NT
    global_load_b128 v[6:9], v94, s[8:9] offset:6656 th:TH_LOAD_NT
    global_load_b128 v[10:13], v94, s[8:9] offset:7168 th:TH_LOAD_NT
    global_load_b128 v[14:17], v94, s[8:9] offset:7680 th:TH_LOAD_NT
    global_load_b128 v[18:21], v94, s[8:9] offset:8192 th:TH_LOAD_NT
    global_load_b128 v[22:25], v94, s[8:9] offset:8704 th:TH_LOAD_NT
    v_add_nc_u32_e32 v60, v59, v26
    s_clause 0x7
    global_load_b128 v[26:29], v94, s[8:9] offset:9216 th:TH_LOAD_NT
    global_load_b128 v[30:33], v94, s[8:9] offset:9728 th:TH_LOAD_NT
    global_load_b128 v[34:37], v94, s[8:9] offset:10240 th:TH_LOAD_NT
    global_load_b128 v[38:41], v94, s[8:9] offset:10752 th:TH_LOAD_NT
    global_load_b128 v[42:45], v94, s[8:9] offset:11264 th:TH_LOAD_NT
    global_load_b128 v[46:49], v94, s[8:9] offset:11776 th:TH_LOAD_NT
    global_load_b128 v[50:53], v94, s[8:9] offset:12288 th:TH_LOAD_NT
    global_load_b128 v[54:57], v94, s[8:9] offset:12800 th:TH_LOAD_NT
    v_and_b32_e32 v61, 0xffffffe0, v60
    v_ashrrev_i32_e32 v60, 5, v60
    v_cmp_ne_u32_e32 vcc_lo, v59, v61
    s_and_b32 vcc_lo, s5, vcc_lo
    s_mov_b32 s5, exec_lo
    v_subrev_co_ci_u32_e64 v82, null, 0, v60, vcc_lo
    s_clause 0x1
    global_load_b128 v[58:61], v94, s[8:9] offset:13312 th:TH_LOAD_NT
    global_load_b128 v[62:65], v94, s[8:9] offset:13824 th:TH_LOAD_NT
    v_lshl_or_b32 v131, v82, 7, v83
    s_clause 0x3
    global_load_b128 v[82:85], v94, s[8:9] offset:14336 th:TH_LOAD_NT
    global_load_b128 v[86:89], v94, s[8:9] offset:14848 th:TH_LOAD_NT
    global_load_b128 v[90:93], v94, s[8:9] offset:15360 th:TH_LOAD_NT
    global_load_b128 v[94:97], v94, s[8:9] offset:15872 th:TH_LOAD_NT
    s_clause 0x1
    global_load_b128 v[204:207], v131, s[10:11] th:TH_LOAD_NT
    global_load_b128 v[200:203], v131, s[10:11] offset:16 th:TH_LOAD_NT
    global_load_b64 v[132:133], v130, s[22:23] scope:SCOPE_SYS
    v_ashrrev_i32_e32 v131, 31, v130
    v_add_nc_u64_e32 v[170:171], s[22:23], v[130:131]
    s_wait_loadcnt 0x0
    v_bitop3_b32 v132, s20, 0xffffff, v133 bitop3:0x48
    v_cmpx_ne_u32_e32 0, v132
    s_cbranch_execz .L_07630
    s_mov_b32 s9, 0
    s_mov_b32 s8, 0
.L_075e4:
    s_sleep 1
    global_load_b64 v[130:131], v[170:171], off scope:SCOPE_SYS
    s_add_co_i32 s10, s9, 1
    s_cmp_gt_u32 s9, 0x1fffffe
    s_cselect_b32 s9, -1, 0
    s_wait_loadcnt 0x0
    v_bitop3_b32 v130, s20, 0xffffff, v131 bitop3:0x48
    v_cmp_eq_u32_e32 vcc_lo, 0, v130
    s_or_b32 s9, s9, vcc_lo
    s_and_b32 s9, exec_lo, s9
    s_or_b32 s8, s9, s8
    s_mov_b32 s9, s10
    s_and_not1_b32 exec_lo, exec_lo, s8
    s_cbranch_execnz .L_075e4
.L_07630:
    s_or_b32 exec_lo, exec_lo, s5
    s_clause 0x13
    global_load_b64 v[164:165], v[170:171], off scope:SCOPE_SYS
    global_load_b64 v[168:169], v[170:171], off offset:4096 scope:SCOPE_SYS
    global_load_b64 v[156:157], v[170:171], off offset:8192 scope:SCOPE_SYS
    global_load_b64 v[160:161], v[170:171], off offset:12288 scope:SCOPE_SYS
    global_load_b64 v[150:151], v[170:171], off offset:16384 scope:SCOPE_SYS
    global_load_b64 v[162:163], v[170:171], off offset:20480 scope:SCOPE_SYS
    global_load_b64 v[158:159], v[170:171], off offset:24576 scope:SCOPE_SYS
    global_load_b64 v[166:167], v[170:171], off offset:28672 scope:SCOPE_SYS
    global_load_b64 v[142:143], v[170:171], off offset:32768 scope:SCOPE_SYS
    global_load_b64 v[152:153], v[170:171], off offset:36864 scope:SCOPE_SYS
    global_load_b64 v[148:149], v[170:171], off offset:40960 scope:SCOPE_SYS
    global_load_b64 v[154:155], v[170:171], off offset:45056 scope:SCOPE_SYS
    global_load_b64 v[130:131], v[170:171], off offset:49152 scope:SCOPE_SYS
    global_load_b64 v[144:145], v[170:171], off offset:53248 scope:SCOPE_SYS
    global_load_b64 v[140:141], v[170:171], off offset:57344 scope:SCOPE_SYS
    global_load_b64 v[146:147], v[170:171], off offset:61440 scope:SCOPE_SYS
    global_load_b64 v[132:133], v[170:171], off offset:65536 scope:SCOPE_SYS
    global_load_b64 v[136:137], v[170:171], off offset:69632 scope:SCOPE_SYS
    global_load_b64 v[134:135], v[170:171], off offset:73728 scope:SCOPE_SYS
    global_load_b64 v[138:139], v[170:171], off offset:77824 scope:SCOPE_SYS
    s_mov_b32 s5, exec_lo
    s_wait_loadcnt 0x13
    v_xor_b32_e32 v175, s20, v165
    s_wait_loadcnt 0x12
    v_xor_b32_e32 v176, s20, v169
    s_wait_loadcnt 0x11
    v_xor_b32_e32 v177, s20, v157
    s_wait_loadcnt 0x10
    v_xor_b32_e32 v178, s20, v161
    s_wait_loadcnt 0xf
    v_xor_b32_e32 v179, s20, v151
    v_or3_b32 v175, v176, v175, v177
    s_wait_loadcnt 0xe
    v_xor_b32_e32 v176, s20, v163
    s_wait_loadcnt 0xd
    v_xor_b32_e32 v177, s20, v159
    v_or3_b32 v175, v175, v178, v179
    s_wait_loadcnt 0xc
    v_xor_b32_e32 v178, s20, v167
    s_wait_loadcnt 0xb
    v_xor_b32_e32 v179, s20, v143
    v_or3_b32 v175, v175, v176, v177
    s_wait_loadcnt 0xa
    v_xor_b32_e32 v176, s20, v153
    s_wait_loadcnt 0x9
    v_xor_b32_e32 v177, s20, v149
    v_or3_b32 v175, v175, v178, v179
    s_wait_loadcnt 0x8
    v_xor_b32_e32 v178, s20, v155
    s_wait_loadcnt 0x7
    v_xor_b32_e32 v179, s20, v131
    v_or3_b32 v175, v175, v176, v177
    s_wait_loadcnt 0x6
    v_xor_b32_e32 v176, s20, v145
    s_wait_loadcnt 0x5
    v_xor_b32_e32 v177, s20, v141
    v_or3_b32 v175, v175, v178, v179
    s_wait_loadcnt 0x4
    v_xor_b32_e32 v178, s20, v147
    s_wait_loadcnt 0x3
    v_xor_b32_e32 v179, s20, v133
    v_or3_b32 v175, v175, v176, v177
    s_wait_loadcnt 0x2
    v_xor_b32_e32 v176, s20, v137
    s_wait_loadcnt 0x1
    v_xor_b32_e32 v177, s20, v135
    v_or3_b32 v175, v175, v178, v179
    v_or3_b32 v175, v175, v176, v177
    s_wait_loadcnt 0x0
    v_xor_b32_e32 v176, s20, v139
    v_bitop3_b32 v175, v175, 0xffffff, v176 bitop3:0xc8
    v_cmpx_ne_u32_e32 0, v175
    s_cbranch_execz .L_07a48
    s_mov_b64 s[8:9], 0
    s_mov_b32 s10, 0
.L_07830:
    s_sleep 1
    s_clause 0x13
    global_load_b64 v[164:165], v[170:171], off scope:SCOPE_SYS
    global_load_b64 v[168:169], v[170:171], off offset:4096 scope:SCOPE_SYS
    global_load_b64 v[156:157], v[170:171], off offset:8192 scope:SCOPE_SYS
    global_load_b64 v[160:161], v[170:171], off offset:12288 scope:SCOPE_SYS
    global_load_b64 v[150:151], v[170:171], off offset:16384 scope:SCOPE_SYS
    global_load_b64 v[162:163], v[170:171], off offset:20480 scope:SCOPE_SYS
    global_load_b64 v[158:159], v[170:171], off offset:24576 scope:SCOPE_SYS
    global_load_b64 v[166:167], v[170:171], off offset:28672 scope:SCOPE_SYS
    global_load_b64 v[142:143], v[170:171], off offset:32768 scope:SCOPE_SYS
    global_load_b64 v[152:153], v[170:171], off offset:36864 scope:SCOPE_SYS
    global_load_b64 v[148:149], v[170:171], off offset:40960 scope:SCOPE_SYS
    global_load_b64 v[154:155], v[170:171], off offset:45056 scope:SCOPE_SYS
    global_load_b64 v[130:131], v[170:171], off offset:49152 scope:SCOPE_SYS
    global_load_b64 v[144:145], v[170:171], off offset:53248 scope:SCOPE_SYS
    global_load_b64 v[140:141], v[170:171], off offset:57344 scope:SCOPE_SYS
    global_load_b64 v[146:147], v[170:171], off offset:61440 scope:SCOPE_SYS
    global_load_b64 v[132:133], v[170:171], off offset:65536 scope:SCOPE_SYS
    global_load_b64 v[136:137], v[170:171], off offset:69632 scope:SCOPE_SYS
    global_load_b64 v[134:135], v[170:171], off offset:73728 scope:SCOPE_SYS
    global_load_b64 v[138:139], v[170:171], off offset:77824 scope:SCOPE_SYS
    v_cmp_lt_u64_e64 s11, 0x8f0d17e, s[8:9]
    s_add_nc_u64 s[8:9], s[8:9], 1
    s_wait_loadcnt 0x13
    v_xor_b32_e32 v175, s20, v165
    s_wait_loadcnt 0x12
    v_xor_b32_e32 v176, s20, v169
    s_wait_loadcnt 0x11
    v_xor_b32_e32 v177, s20, v157
    s_wait_loadcnt 0x10
    v_xor_b32_e32 v178, s20, v161
    s_wait_loadcnt 0xf
    v_xor_b32_e32 v179, s20, v151
    v_or3_b32 v175, v176, v175, v177
    s_wait_loadcnt 0xe
    v_xor_b32_e32 v176, s20, v163
    s_wait_loadcnt 0xd
    v_xor_b32_e32 v177, s20, v159
    v_or3_b32 v175, v175, v178, v179
    s_wait_loadcnt 0xc
    v_xor_b32_e32 v178, s20, v167
    s_wait_loadcnt 0xb
    v_xor_b32_e32 v179, s20, v143
    v_or3_b32 v175, v175, v176, v177
    s_wait_loadcnt 0xa
    v_xor_b32_e32 v176, s20, v153
    s_wait_loadcnt 0x9
    v_xor_b32_e32 v177, s20, v149
    v_or3_b32 v175, v175, v178, v179
    s_wait_loadcnt 0x8
    v_xor_b32_e32 v178, s20, v155
    s_wait_loadcnt 0x7
    v_xor_b32_e32 v179, s20, v131
    v_or3_b32 v175, v175, v176, v177
    s_wait_loadcnt 0x6
    v_xor_b32_e32 v176, s20, v145
    s_wait_loadcnt 0x5
    v_xor_b32_e32 v177, s20, v141
    v_or3_b32 v175, v175, v178, v179
    s_wait_loadcnt 0x4
    v_xor_b32_e32 v178, s20, v147
    s_wait_loadcnt 0x3
    v_xor_b32_e32 v179, s20, v133
    v_or3_b32 v175, v175, v176, v177
    s_wait_loadcnt 0x2
    v_xor_b32_e32 v176, s20, v137
    s_wait_loadcnt 0x1
    v_xor_b32_e32 v177, s20, v135
    v_or3_b32 v175, v175, v178, v179
    s_wait_loadcnt 0x0
    v_xor_b32_e32 v178, s20, v139
    v_or3_b32 v175, v175, v176, v177
    v_bitop3_b32 v175, v175, 0xffffff, v178 bitop3:0xc8
    v_cmp_eq_u32_e32 vcc_lo, 0, v175
    s_or_b32 s11, s11, vcc_lo
    s_and_b32 s11, exec_lo, s11
    s_or_b32 s10, s11, s10
    s_and_not1_b32 exec_lo, exec_lo, s10
    s_cbranch_execnz .L_07830
    s_or_b32 exec_lo, exec_lo, s10
.L_07a48:
    s_or_b32 exec_lo, exec_lo, s5
    v_lshlrev_b32_e32 v170, 1, v172
    v_lshrrev_b32_e32 v175, 3, v224
    v_lshrrev_b32_e32 v176, 3, v173
    v_bfe_u32 v177, v198, 2, 1
    s_movk_i32 s5, 0x1800
    v_and_b32_e32 v179, 12, v222
    v_mad_u32_u24 v171, v231, s5, 0x4000
    v_and_or_b32 v178, v170, 18, v175
    v_and_or_b32 v170, v176, 14, v177
    v_add_nc_u32_e32 v184, 10, v172
    v_add_nc_u32_e32 v185, 12, v172
    v_or_b32_e32 v182, v179, v171
    v_mad_u32_u24 v180, 0xc0, v178, v171
    v_lshlrev_b32_e32 v181, 4, v170
    v_or_b32_e32 v170, 0x2000, v174
    v_add_nc_u32_e32 v174, 8, v172
    v_mul_u32_u24_e32 v196, 0x1800, v231
    s_mov_b32 s5, exec_lo
    v_add_nc_u32_e32 v183, v180, v181
    v_or_b32_e32 v181, v182, v181
    v_lshlrev_b32_e32 v186, 1, v174
    v_lshrrev_b32_e32 v174, 3, v174
    v_or_b32_e32 v183, v183, v179
    v_mad_u32_u24 v178, 0xc0, v178, v181
    v_lshlrev_b32_e32 v181, 1, v184
    ds_store_b32 v183, v164
    ds_store_2addr_stride64_b32 v178, v168, v156 offset0:3 offset1:6
    v_lshlrev_b32_e32 v168, 1, v185
    v_and_or_b32 v186, v186, 18, v175
    v_and_or_b32 v156, v174, 30, v177
    v_lshrrev_b32_e32 v164, 3, v184
    v_and_or_b32 v174, v181, 22, v175
    v_lshrrev_b32_e32 v183, 3, v185
    v_and_or_b32 v168, v168, 26, v175
    v_mad_u32_u24 v181, 0xc0, v186, v182
    v_and_or_b32 v164, v164, 30, v177
    v_mad_u32_u24 v174, 0xc0, v174, v182
    v_and_or_b32 v183, v183, 30, v177
    v_add_nc_u32_e32 v184, 14, v172
    v_mad_u32_u24 v168, 0xc0, v168, v182
    v_lshl_add_u32 v156, v156, 4, v181
    v_lshl_add_u32 v164, v164, 4, v174
    ds_store_b32 v178, v160 offset:2304
    ds_store_b32 v156, v150
    v_lshlrev_b32_e32 v150, 1, v184
    v_lshl_add_u32 v156, v183, 4, v168
    ds_store_b32 v164, v162
    v_lshrrev_b32_e32 v160, 3, v184
    v_add_nc_u32_e32 v162, 18, v172
    v_and_or_b32 v150, v150, 30, v175
    ds_store_b32 v156, v158
    v_add_nc_u32_e32 v156, 2, v176
    v_add_nc_u32_e32 v164, 20, v172
    v_and_or_b32 v158, v160, 30, v177
    v_lshlrev_b32_e32 v160, 1, v162
    v_mad_u32_u24 v150, 0xc0, v150, v182
    v_and_or_b32 v156, v156, 30, v177
    v_lshlrev_b32_e32 v176, 1, v164
    v_lshrrev_b32_e32 v162, 3, v162
    v_and_or_b32 v160, v160, 22, v175
    v_lshl_add_u32 v158, v158, 4, v150
    v_lshl_add_u32 v156, v156, 4, v180
    v_lshrrev_b32_e32 v164, 3, v164
    v_and_or_b32 v176, v176, 26, v175
    v_add_nc_u32_e32 v178, 22, v172
    v_and_or_b32 v162, v162, 30, v177
    v_mad_u32_u24 v160, 0xc0, v160, v182
    v_or_b32_e32 v156, v156, v179
    v_and_or_b32 v164, v164, 30, v177
    v_mad_u32_u24 v176, 0xc0, v176, v182
    ds_store_b32 v158, v166
    v_lshlrev_b32_e32 v158, 1, v178
    v_lshl_add_u32 v162, v162, 4, v160
    ds_store_b32 v156, v142
    ds_store_b32 v162, v152
    v_lshl_add_u32 v142, v164, 4, v176
    v_lshrrev_b32_e32 v152, 3, v178
    v_and_or_b32 v156, v158, 30, v175
    v_add_nc_u32_e32 v158, 24, v172
    v_add_nc_u32_e32 v162, 26, v172
    v_add_nc_u32_e32 v164, 28, v172
    v_and_or_b32 v152, v152, 30, v177
    v_mad_u32_u24 v156, 0xc0, v156, v182
    v_lshrrev_b32_e32 v158, 3, v158
    v_lshrrev_b32_e32 v162, 3, v162
    v_lshrrev_b32_e32 v164, 3, v164
    ds_store_b32 v142, v148
    v_lshl_add_u32 v142, v152, 4, v156
    v_and_or_b32 v148, v158, 30, v177
    v_and_or_b32 v152, v162, 30, v177
    v_and_or_b32 v158, v164, 30, v177
    v_add_nc_u32_e32 v162, 30, v172
    ds_store_b32 v142, v154
    v_lshl_add_u32 v142, v148, 4, v181
    v_lshl_add_u32 v148, v152, 4, v174
    v_lshl_add_u32 v152, v158, 4, v168
    v_lshrrev_b32_e32 v154, 3, v162
    v_add_nc_u32_e32 v158, 32, v173
    ds_store_b32 v142, v130
    ds_store_b32 v148, v144
    ds_store_b32 v152, v140
    v_add_nc_u32_e32 v142, 34, v172
    v_add_nc_u32_e32 v144, 36, v172
    v_and_or_b32 v130, v154, 30, v177
    v_lshrrev_b32_e32 v140, 3, v158
    v_add_nc_u32_e32 v148, 38, v172
    v_lshrrev_b32_e32 v142, 3, v142
    v_lshrrev_b32_e32 v144, 3, v144
    v_lshl_add_u32 v130, v130, 4, v150
    v_and_or_b32 v140, v140, 30, v177
    v_lshrrev_b32_e32 v148, 3, v148
    ds_store_b32 v130, v146
    v_lshl_add_u32 v130, v140, 4, v180
    v_and_or_b32 v140, v142, 30, v177
    v_and_or_b32 v142, v144, 30, v177
    v_and_or_b32 v144, v148, 30, v177
    v_and_b32_e32 v146, 7, v198
    v_or_b32_e32 v130, v130, v179
    v_lshl_add_u32 v140, v140, 4, v160
    v_lshl_add_u32 v142, v142, 4, v176
    v_lshl_add_u32 v144, v144, 4, v156
    ds_store_b32 v130, v132
    ds_store_b32 v140, v136
    ds_store_b32 v142, v134
    ds_store_b32 v144, v138
    v_cmpx_eq_u32_e32 0, v146
    s_cbranch_execz .L_07f04
    v_lshrrev_b32_e32 v130, 24, v169
    v_lshlrev_b32_e32 v132, 7, v175
    v_lshrrev_b32_e32 v136, 24, v167
    v_lshrrev_b32_e32 v138, 24, v163
    v_perm_b32 v140, v157, v161, 0xc0c0307
    v_lshlrev_b16 v130.l, 8, v130.l
    v_lshrrev_b32_e32 v134, 24, v165
    v_or3_b32 v132, v170, v132, v172
    v_lshlrev_b16 v136.l, 8, v136.l
    v_lshlrev_b16 v138.l, 8, v138.l
    v_lshrrev_b32_e32 v130, 8, v130
    v_lshrrev_b32_e32 v148, 24, v153
    v_lshrrev_b32_e32 v142, 8, v140
    v_lshrrev_b32_e32 v150, 24, v155
    v_lshrrev_b32_e32 v146, 24, v151
    v_lshrrev_b32_e32 v144, 24, v159
    v_lshrrev_b32_e32 v138, 8, v138
    v_lshrrev_b32_e32 v136, 8, v136
    ds_store_b8 v132, v134
    ds_store_b8 v132, v130 offset:2
    ds_store_b8 v132, v140 offset:4
    ds_store_b8 v132, v142 offset:6
    ds_store_b8 v132, v146 offset:8
    ds_store_b8 v132, v138 offset:10
    ds_store_b8 v132, v144 offset:12
    ds_store_b8 v132, v136 offset:14
    v_lshrrev_b32_e32 v140, 24, v145
    v_lshrrev_b32_e32 v142, 24, v147
    v_lshrrev_b32_e32 v137, 24, v137
    v_lshrrev_b32_e32 v139, 24, v139
    v_lshlrev_b16 v130.l, 8, v148.l
    v_lshlrev_b16 v134.l, 8, v150.l
    v_lshrrev_b32_e32 v138, 24, v143
    v_lshlrev_b16 v140.l, 8, v140.l
    v_lshlrev_b16 v142.l, 8, v142.l
    v_lshlrev_b16 v137.l, 8, v137.l
    v_lshlrev_b16 v139.l, 8, v139.l
    v_lshrrev_b32_e32 v130, 8, v130
    v_lshrrev_b32_e32 v136, 24, v149
    v_lshrrev_b32_e32 v134, 8, v134
    v_lshrrev_b32_e32 v131, 24, v131
    v_lshrrev_b32_e32 v141, 24, v141
    v_lshrrev_b32_e32 v140, 8, v140
    v_lshrrev_b32_e32 v142, 8, v142
    v_lshrrev_b32_e32 v135, 24, v135
    v_lshrrev_b32_e32 v133, 24, v133
    v_lshrrev_b32_e32 v137, 8, v137
    v_lshrrev_b32_e32 v139, 8, v139
    ds_store_b8 v132, v138 offset:16
    ds_store_b8 v132, v130 offset:18
    ds_store_b8 v132, v136 offset:20
    ds_store_b8 v132, v134 offset:22
    ds_store_b8 v132, v131 offset:24
    ds_store_b8 v132, v140 offset:26
    ds_store_b8 v132, v141 offset:28
    ds_store_b8 v132, v142 offset:30
    ds_store_b8 v132, v133 offset:32
    ds_store_b8 v132, v137 offset:34
    ds_store_b8 v132, v135 offset:36
    ds_store_b8 v132, v139 offset:38
.L_07f04:
    s_or_b32 exec_lo, exec_lo, s5
    v_cmp_gt_u32_e32 vcc_lo, 11, v224
    v_mad_u32_u24 v131, v241, 10, v224
    v_lshl_or_b32 v132, v224, 1, v241
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_cndmask_b32_e64 v130, -11, 4, vcc_lo
    v_cmp_ne_u32_e32 vcc_lo, 0, v241
    v_add_nc_u32_e32 v133, 6, v131
    v_subrev_nc_u32_e32 v131, 26, v131
    v_cndmask_b32_e32 v130, -6, v130, vcc_lo
    v_cmp_gt_u32_e32 vcc_lo, 6, v224
    v_add_nc_u32_e32 v130, v130, v224
    v_cndmask_b32_e32 v133, v133, v132, vcc_lo
    v_cndmask_b32_e32 v131, v131, v132, vcc_lo
    s_barrier_wait 1
    v_cmp_lt_i32_e64 s5, 2, v130
    v_lshlrev_b32_e32 v197, 4, v133
    v_lshlrev_b32_e32 v254, 4, v131
    v_cndmask_b32_e64 v132, 0, 1, s5
    v_cmp_lt_i32_e64 s5, 8, v130
    v_add_nc_u32_e32 v131, v197, v171
    v_add3_u32 v133, 0x4480, v196, v254
    v_add3_u32 v135, 0x4a80, v196, v254
    v_add3_u32 v138, 0x5500, v196, v197
    v_cndmask_b32_e64 v134, 0, 1, s5
    v_cmp_lt_i32_e64 s5, 5, v130
    ds_load_b128 v[178:181], v131
    v_add3_u32 v131, 0x4d80, v196, v197
    v_add3_u32 v142, 0x5680, v196, v254
    v_add_co_ci_u32_e64 v132, null, v130, v132, s5
    v_cmp_lt_i32_e64 s5, 11, v130
    v_add_co_ci_u32_e64 v130, null, v132, v134, s5
    v_add3_u32 v132, 0x4180, v196, v197
    v_add3_u32 v134, 0x4780, v196, v197
    ds_load_b128 v[182:185], v132
    ds_load_b128 v[186:189], v132 offset:384
    ds_load_b128 v[190:193], v133
    ds_load_b128 v[166:169], v134
    v_lshl_add_u32 v130, v130, 2, 4
    v_add3_u32 v133, 0x4f00, v196, v197
    v_add3_u32 v134, 0x5380, v196, v197
    v_cndmask_b32_e32 v130, v130, v239, vcc_lo
    v_add_nc_u32_e32 v210, v130, v170
    v_add3_u32 v130, 0x4c00, v196, v197
    ds_load_b128 v[162:165], v132 offset:1152
    ds_load_b128 v[170:173], v132 offset:1920
    ds_load_b128 v[174:177], v135
    ds_load_b128 v[146:149], v130
    ds_load_b128 v[150:153], v131
    ds_load_b128 v[154:157], v133
    v_add3_u32 v130, 0x5080, v196, v254
    v_add3_u32 v131, 0x5200, v196, v197
    ds_load_b128 v[158:161], v130
    ds_load_b128 v[130:133], v131
    ds_load_b128 v[134:137], v134
    ds_load_b128 v[138:141], v138
    ds_load_b128 v[142:145], v142
    ds_load_2addr_b32 v[250:251], v210 offset1:1
    ds_load_2addr_b32 v[252:253], v210 offset0:2 offset1:3
    s_wait_dscnt 0x1
    v_wmma_scale_f32_16x16x128_f8f6f4 v[242:249], v[178:193], v[114:129], 0, v250, v204
    v_nop
    v_nop
    v_nop
    v_nop
    v_add3_u32 v126, 0x4540, v196, v254
    ds_load_b128 v[126:129], v126
    ds_load_b32 v178, v210 offset:128
    v_add3_u32 v114, 0x40c0, v196, v197
    v_add3_u32 v118, 0x4240, v196, v197
    v_add3_u32 v122, 0x43c0, v196, v197
    ds_load_b128 v[114:117], v114
    ds_load_b128 v[118:121], v118
    ds_load_b128 v[122:125], v122
    v_wmma_scale_f32_16x16x128_f8f6f4 v[242:249], v[162:177], v[98:113], v[242:249], v251, v205
    v_nop
    v_nop
    v_nop
    v_nop
    v_add3_u32 v110, 0x4b40, v196, v254
    ds_load_b128 v[110:113], v110
    ds_load_b32 v179, v210 offset:132
    v_add3_u32 v98, 0x46c0, v196, v197
    v_add3_u32 v102, 0x4840, v196, v197
    v_add3_u32 v106, 0x49c0, v196, v197
    ds_load_b128 v[98:101], v98
    ds_load_b128 v[102:105], v102
    ds_load_b128 v[106:109], v106
    v_add3_u32 v162, 0x4cc0, v196, v197
    v_add3_u32 v166, 0x4e40, v196, v197
    v_add3_u32 v170, 0x4fc0, v196, v197
    v_add3_u32 v174, 0x5140, v196, v254
    s_wait_dscnt 0xa
    v_wmma_scale_f32_16x16x128_f8f6f4 v[242:249], v[146:161], v[66:81], v[242:249], v252, v206
    ds_load_b128 v[162:165], v162
    ds_load_b128 v[166:169], v166
    ds_load_b128 v[170:173], v170
    ds_load_b128 v[174:177], v174
    ds_load_b32 v180, v210 offset:136
    v_nop
    v_nop
    v_nop
    v_nop
    v_add3_u32 v66, 0x52c0, v196, v197
    v_add3_u32 v70, 0x5440, v196, v197
    v_add3_u32 v74, 0x55c0, v196, v197
    v_add3_u32 v78, 0x5740, v196, v254
    v_wmma_scale_f32_16x16x128_f8f6f4 v[242:249], v[130:145], v[2:17], v[242:249], v253, v207
    ds_load_b128 v[66:69], v66
    ds_load_b128 v[70:73], v70
    ds_load_b128 v[74:77], v74
    ds_load_b128 v[78:81], v78
    ds_load_b32 v146, v210 offset:140
    s_wait_dscnt 0xf
    v_wmma_scale_f32_16x16x128_f8f6f4 v[242:249], v[114:129], v[18:33], v[242:249], v178, v200
    s_mov_b32 s5, exec_lo
    s_wait_dscnt 0xa
    v_wmma_scale_f32_16x16x128_f8f6f4 v[242:249], v[98:113], v[34:49], v[242:249], v179, v201
    s_wait_dscnt 0x5
    v_wmma_scale_f32_16x16x128_f8f6f4 v[242:249], v[162:177], v[50:65], v[242:249], v180, v202
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[242:249], v[66:81], v[82:97], v[242:249], v146, v203
    ds_store_b128 v225, v[246:249] offset:16
    ds_store_b128 v225, v[242:245]
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    v_cmpx_gt_u32_e32 5, v1
    s_cbranch_execz .L_08520
    v_lshlrev_b32_e32 v2, 10, v241
    s_lshl_b32 s8, s14, 5
    s_mov_b32 s9, exec_lo
    s_add_co_i32 s8, s8, s15
    v_or3_b32 v2, v2, v194, v1
    v_lshl_add_u32 v4, v2, 2, 0
    ds_load_2addr_stride64_b32 v[2:3], v4 offset1:4
    ds_load_2addr_stride64_b32 v[4:5], v4 offset0:8 offset1:12
    s_wait_dscnt 0x1
    v_add_f32_e32 v2, v2, v3
    s_wait_dscnt 0x0
    v_add_f32_e32 v3, v4, v5
    v_add_f32_e32 v2, v2, v3
    v_cvt_pk_bf16_f32 v3, v2, s0
    v_lshlrev_b32_e32 v2, 16, v3
    v_and_b32_e32 v2, 0x7fffffff, v2
    v_mov_b32_e32 v4, v2
    v_mov_b32_dpp v4, v4 row_xmask:8 row_mask:0xf bank_mask:0xf
    v_max_i32_e32 v2, v4, v2
    v_mov_b32_e32 v4, v2
    v_mov_b32_dpp v4, v4 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_max_i32_e32 v2, v4, v2
    v_mov_b32_e32 v4, v2
    v_mov_b32_dpp v4, v4 row_xmask:2 row_mask:0xf bank_mask:0xf
    v_max_i32_e32 v2, v4, v2
    v_mov_b32_e32 v4, v2
    v_mov_b32_dpp v4, v4 row_xmask:1 row_mask:0xf bank_mask:0xf
    v_max_i32_e32 v2, v4, v2
    v_permlanex16_b32 v4, v2, vcc_hi, 0xfedcba98
    v_max_i32_e32 v2, v4, v2
    v_maximum_f32 v2, 0x2edbe6ff, v2
    v_div_scale_f32 v4, null, 0x43e00000, 0x43e00000, v2
    v_div_scale_f32 v7, vcc_lo, v2, 0x43e00000, v2
    v_rcp_f32_e32 v5, v4
    v_nop
    v_fma_f32 v6, -v4, v5, 1.0
    v_fmac_f32_e32 v5, v6, v5
    v_mul_f32_e32 v6, v7, v5
    v_fma_f32 v8, -v4, v6, v7
    v_fmac_f32_e32 v6, v8, v5
    v_fma_f32 v4, -v4, v6, v7
    v_and_b32_e32 v7, 3, v198
    v_div_fmas_f32 v4, v4, v5, v6
    v_div_fixup_f32 v2, v4, 0x43e00000, v2
    v_and_b32_e32 v4, 0x7fffff, v2
    v_bfe_u32 v2, v2, 23, 8
    v_cmp_ne_u32_e32 vcc_lo, 0, v4
    v_add_co_ci_u32_e64 v2, null, 0, v2, vcc_lo
    v_med3_u32 v2, v2, 1, 0xfe
    v_lshlrev_b32_e32 v4, 23, v2
    v_sub_nc_u32_e32 v4, 0x7f000000, v4
    v_fma_mix_f32_bf16 v3, v3, v4, neg(0) op_sel_hi:[1,0,0]
    v_mov_b16_e32 v4.l, 0
    v_mov_b16_e64 v4.h, v195.h op_sel:[1,1]
    v_maximumminimum_f32 v3, v3, s104, 0x43e00000
    v_cvt_pk_fp8_f32 v4.l, v3, v3
    v_and_b32_e32 v3, 0xff, v4
    v_mov_b32_dpp v6, v3 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v4, v3 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v5, v3 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_cmpx_eq_u32_e32 0, v7
    s_cbranch_execz .L_084f0
    s_load_b64 s[10:11], s[36:37], 0x368 nv
    v_lshlrev_b32_e32 v7, 11, v1
    v_lshlrev_b32_e32 v6, 8, v6
    v_lshlrev_b32_e32 v5, 24, v5
    v_lshl_add_u32 v7, s8, 5, v7
    v_lshl_or_b32 v4, v4, 16, v6
    v_or_b32_e32 v6, v7, v221
    v_or3_b32 v3, v4, v5, v3
    s_wait_kmcnt 0x0
    global_store_b32 v6, v3, s[10:11] scope:SCOPE_DEV
.L_084f0:
    s_or_b32 exec_lo, exec_lo, s9
    v_cmp_eq_u32_e32 vcc_lo, 0, v221
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_08520
    s_load_b64 s[10:11], s[36:37], 0x370 nv
    v_lshl_add_u32 v3, v1, 6, s8
    s_wait_kmcnt 0x0
    global_store_b8 v3, v2, s[10:11] scope:SCOPE_DEV
.L_08520:
    s_or_b32 exec_lo, exec_lo, s5
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s5, s0
    s_cbranch_execz .L_08554
    v_mov_b32_e32 v3, s12
    v_mov_b32_e32 v2, v195
    v_mov_b32_e32 v4, s13
    global_store_b64 v4, v[2:3], s[6:7] scale_offset scope:SCOPE_SYS
.L_08554:
    s_or_b32 exec_lo, exec_lo, s5
.L_08558:
    s_cmp_lt_i32 s78, 0xa0
    s_cselect_b32 s21, -1, 0
    s_cmp_gt_i32 s78, 0x9f
    s_cselect_b32 s13, -1, 0
    s_and_b32 vcc_lo, exec_lo, s13
    s_cbranch_vccnz .L_08900
    s_lshl_b32 s5, s78, 5
    s_load_b128 s[8:11], s[80:81], 0x3e8 nv
    s_wait_dscnt 0x0
    v_lshl_add_u32 v4, v234, 4, s5
    v_lshlrev_b32_e32 v194, 7, v231
    v_min_i32_e32 v5, 15, v221
    v_lshlrev_b32_e32 v68, 4, v231
    v_ashrrev_i32_e32 v2, 31, v4
    v_or_b32_e32 v18, v4, v224
    v_or_b32_e32 v3, v4, v240
    v_cmp_gt_i32_e32 vcc_lo, 0, v4
    v_lshrrev_b32_e32 v6, 27, v2
    v_lshlrev_b32_e32 v7, 11, v3
    v_add_nc_u64_e32 v[2:3], s[6:7], v[194:195]
    v_lshlrev_b32_e32 v194, 3, v5
    v_add_nc_u32_e32 v26, v18, v6
    v_or3_b32 v62, v7, v209, v239
    v_add_nc_u64_e32 v[66:67], v[2:3], v[194:195]
    v_and_b32_e32 v19, 0xffffffe0, v26
    v_ashrrev_i32_e32 v34, 5, v26
    s_wait_kmcnt 0x0
    s_clause 0x5
    global_load_b128 v[2:5], v62, s[8:9] th:TH_LOAD_NT
    global_load_b128 v[6:9], v62, s[8:9] offset:512 th:TH_LOAD_NT
    global_load_b128 v[10:13], v62, s[8:9] offset:1024 th:TH_LOAD_NT
    global_load_b128 v[14:17], v62, s[8:9] offset:1536 th:TH_LOAD_NT
    global_load_b128 v[26:29], v62, s[8:9] offset:3072 th:TH_LOAD_NT
    global_load_b128 v[30:33], v62, s[8:9] offset:3584 th:TH_LOAD_NT
    v_cmp_ne_u32_e64 s5, v18, v19
    s_clause 0x1
    global_load_b128 v[18:21], v62, s[8:9] offset:2048 th:TH_LOAD_NT
    global_load_b128 v[22:25], v62, s[8:9] offset:2560 th:TH_LOAD_NT
    s_and_b32 vcc_lo, vcc_lo, s5
    s_mov_b32 s5, exec_lo
    v_subrev_co_ci_u32_e64 v50, null, 0, v34, vcc_lo
    s_clause 0x3
    global_load_b128 v[34:37], v62, s[8:9] offset:4096 th:TH_LOAD_NT
    global_load_b128 v[38:41], v62, s[8:9] offset:4608 th:TH_LOAD_NT
    global_load_b128 v[42:45], v62, s[8:9] offset:5120 th:TH_LOAD_NT
    global_load_b128 v[46:49], v62, s[8:9] offset:5632 th:TH_LOAD_NT
    v_lshl_or_b32 v69, v50, 6, v68
    s_clause 0x3
    global_load_b128 v[50:53], v62, s[8:9] offset:6144 th:TH_LOAD_NT
    global_load_b128 v[54:57], v62, s[8:9] offset:6656 th:TH_LOAD_NT
    global_load_b128 v[58:61], v62, s[8:9] offset:7168 th:TH_LOAD_NT
    global_load_b128 v[62:65], v62, s[8:9] offset:7680 th:TH_LOAD_NT
    global_load_b128 v[138:141], v69, s[10:11] th:TH_LOAD_NT
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    global_load_b64 v[70:71], v[66:67], off scope:SCOPE_SYS
    s_wait_loadcnt 0x0
    v_cmpx_ne_u32_e32 s12, v71
    s_cbranch_execz .L_08754
    s_mov_b64 s[6:7], 0
    s_mov_b32 s8, 0
.L_08718:
    s_sleep 1
    global_load_b64 v[70:71], v[66:67], off scope:SCOPE_SYS
    v_cmp_lt_u64_e64 s9, 0x8f0d17e, s[6:7]
    s_add_nc_u64 s[6:7], s[6:7], 1
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s12, v71
    s_or_b32 s9, s9, vcc_lo
    s_and_b32 s9, exec_lo, s9
    s_or_b32 s8, s9, s8
    s_and_not1_b32 exec_lo, exec_lo, s8
    s_cbranch_execnz .L_08718
.L_08754:
    s_or_b32 exec_lo, exec_lo, s5
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
    s_load_b128 s[8:11], s[36:37], 0x368 nv
    v_lshlrev_b32_e32 v66, 9, v231
    v_mov_b32_e32 v209, v195
    v_lshl_or_b32 v68, v227, 6, v68
    v_lshl_or_b32 v194, v227, 11, v66
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[66:67], s[8:9], v[194:195]
    v_add_nc_u64_e32 v[126:127], v[66:67], v[208:209]
    global_load_b128 v[142:145], v68, s[10:11]
    s_clause 0xf
    global_load_b128 v[66:69], v[126:127], off
    global_load_b128 v[70:73], v[126:127], off offset:32
    global_load_b128 v[74:77], v[126:127], off offset:64
    global_load_b128 v[78:81], v[126:127], off offset:96
    global_load_b128 v[82:85], v[126:127], off offset:128
    global_load_b128 v[86:89], v[126:127], off offset:160
    global_load_b128 v[90:93], v[126:127], off offset:192
    global_load_b128 v[94:97], v[126:127], off offset:224
    global_load_b128 v[98:101], v[126:127], off offset:256
    global_load_b128 v[102:105], v[126:127], off offset:288
    global_load_b128 v[106:109], v[126:127], off offset:320
    global_load_b128 v[110:113], v[126:127], off offset:352
    global_load_b128 v[114:117], v[126:127], off offset:384
    global_load_b128 v[118:121], v[126:127], off offset:416
    global_load_b128 v[122:125], v[126:127], off offset:448
    global_load_b128 v[126:129], v[126:127], off offset:480
    s_wait_loadcnt 0xc
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[66:81], v[2:17], 0, v142, v138
    s_mov_b32 s5, exec_lo
    s_wait_loadcnt 0x8
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[82:97], v[18:33], v[130:137], v143, v139
    s_wait_loadcnt 0x4
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[98:113], v[34:49], v[130:137], v144, v140
    s_wait_loadcnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[114:129], v[50:65], v[130:137], v145, v141
    v_cmpx_gt_u32_e32 16, v221
    s_cbranch_execz .L_088f0
    v_lshl_or_b32 v2, v1, 4, v221
    v_mad_u32_u24 v3, v2, 20, 0
    v_mad_u32_u24 v2, v2, 20, 4
    ds_store_2addr_b32 v3, v130, v131 offset1:1
    ds_store_2addr_b32 v3, v132, v133 offset0:2 offset1:3
    ds_store_b32 v2, v134 offset:12
.L_088f0:
    s_or_b32 exec_lo, exec_lo, s5
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
.L_08900:
    v_lshlrev_b32_e32 v35, 1, v198
    v_bfe_i32 v41, v198, 30, 1
    s_or_b32 s19, s17, 0x80000000
    v_min_i32_e32 v2, 0x4f, v35
    v_or_b32_e32 v40, 1, v35
    v_cmp_gt_i32_e64 s6, 0, v35
    v_ashrrev_i32_e32 v3, 31, v2
    s_wait_dscnt 0x0
    v_min_i32_e32 v4, 0x4f, v40
    v_lshrrev_b32_e32 v3, 28, v3
    v_ashrrev_i32_e32 v5, 31, v4
    v_add_nc_u32_e32 v3, v2, v3
    v_lshrrev_b32_e32 v5, 28, v5
    v_and_b32_e32 v6, -16, v3
    v_add_nc_u32_e32 v5, v4, v5
    v_ashrrev_i32_e32 v3, 4, v3
    v_cmp_ne_u32_e32 vcc_lo, v2, v6
    v_sub_nc_u32_e32 v6, v2, v6
    v_ashrrev_i32_e32 v7, 4, v5
    v_and_b32_e32 v2, -16, v5
    s_and_b32 vcc_lo, s6, vcc_lo
    v_lshlrev_b32_e32 v8, 1, v6
    v_subrev_co_ci_u32_e64 v5, null, 0, v3, vcc_lo
    v_bfe_i32 v3, v6, 0, 8
    v_bfe_i32 v9, v6, 30, 1
    v_sub_nc_u32_e32 v11, v4, v2
    v_or_b32_e32 v12, 1, v8
    v_cmp_gt_i32_e32 vcc_lo, 0, v6
    v_mov_b16_e32 v2.l, v3.l
    v_lshrrev_b32_e32 v4, 28, v9
    v_bfe_i32 v13, v11, 0, 8
    v_bfe_i32 v3, v8, 0, 8
    v_lshlrev_b32_e32 v9, 1, v11
    v_lshrrev_b16 v2.l, 12, v2.l
    v_add_nc_u32_e32 v16, v12, v4
    v_mov_b16_e32 v4.l, v13.l
    v_lshrrev_b16 v2.h, 11, v3.l op_sel:[0,0,1]
    v_bfe_i32 v13, v9, 0, 8
    v_and_b16 v2.l, v2.l, 7
    v_ashrrev_i32_e32 v10, 31, v6
    v_lshrrev_b16 v3.l, 12, v4.l
    v_ashrrev_i32_e32 v14, 31, v11
    v_bfe_i32 v15, v11, 30, 1
    v_add_nc_u16 v4.l, v6.l, v2.l
    v_mov_b16_e32 v2.l, v13.l
    v_and_b16 v3.l, v3.l, 7
    v_lshrrev_b32_e32 v6, 4, v16
    v_or_b32_e32 v17, 1, v9
    v_bfe_i32 v4, v4, 0, 8
    v_lshrrev_b16 v2.l, 11, v2.l
    v_add_nc_u16 v11.l, v11.l, v3.l
    v_lshrrev_b32_e32 v15, 28, v15
    v_and_b16 v2.h, v2.h, 15 op_sel:[1,0,1]
    v_mov_b16_e32 v3.l, v4.l
    v_add_nc_u32_e32 v4, v6, v10
    v_and_b16 v2.l, v2.l, 15
    v_bfe_i32 v10, v11, 0, 8

// ==== attention: output product A ====
    v_and_b32_e32 v16, 0x3ffffff0, v16
    v_ashrrev_i16 v11.l, 3, v3.l
    v_add_nc_u32_e32 v13, v17, v15
    v_add_nc_u16 v2.l, v9.l, v2.l
    v_mov_b16_e32 v3.l, v10.l
    v_add_nc_u16 v2.h, v8.l, v2.h op_sel:[0,1,1]
    v_bfe_i32 v10, v11, 0, 16
    v_sub_nc_u32_e32 v6, v12, v16
    v_lshrrev_b32_e32 v12, 4, v13
    v_and_b32_e32 v11, 0x3ffffff0, v13
    v_and_b16 v2.l, 0xf0, v2.l
    v_ashrrev_i16 v3.l, 3, v3.l
    v_lshlrev_b32_e32 v13, 4, v10
    v_and_b16 v2.h, 0xf0, v2.h op_sel:[0,1,1]
    v_add_nc_u32_e32 v12, v12, v14
    v_sub_nc_u16 v2.l, v9.l, v2.l
    v_bfe_i32 v3, v3, 0, 16
    v_cmp_ne_u32_e64 s5, v8, v13
    v_sub_nc_u16 v15.l, v8.l, v2.h op_sel:[0,1,0]
    v_sub_nc_u32_e32 v8, v17, v11
    v_bfe_i32 v2, v2, 0, 8
    v_add_nc_u32_e32 v3, v14, v3
    s_and_b32 vcc_lo, vcc_lo, s5
    v_bfe_i32 v9, v15, 0, 8
    v_subrev_co_ci_u32_e64 v10, null, 0, v10, vcc_lo
    v_add_nc_u32_e32 v7, v7, v41
    v_lshl_add_u32 v2, v3, 6, v2
    v_lshl_add_u32 v4, v4, 6, v6
    v_lshl_add_u32 v3, v12, 6, v8
    v_lshl_add_u32 v6, v10, 6, v9
    v_cmp_gt_i32_e64 s5, 40, v198
    v_mad_i32_i24 v2, v2, 5, v7
    v_mad_u32 v4, v4, 5, v5
    v_mad_u32 v3, v3, 5, v7
    v_mad_i32_i24 v5, v6, 5, v5
    s_and_b32 s12, s5, s21
    v_lshl_add_u32 v6, v2, 2, 0
    v_lshl_add_u32 v8, v5, 2, 0
    v_lshl_add_u32 v12, v4, 2, 0
    v_lshl_add_u32 v16, v3, 2, 0
    ds_load_2addr_b32 v[2:3], v6 offset1:80
    ds_load_2addr_b32 v[4:5], v6 offset0:160 offset1:240
    ds_load_2addr_b32 v[6:7], v8 offset1:80
    ds_load_2addr_b32 v[8:9], v8 offset0:160 offset1:240
    ds_load_2addr_b32 v[10:11], v12 offset1:80
    ds_load_2addr_b32 v[12:13], v12 offset0:160 offset1:240
    ds_load_2addr_b32 v[14:15], v16 offset1:80
    ds_load_2addr_b32 v[16:17], v16 offset0:160 offset1:240
    s_wait_dscnt 0x7
    v_add_f32_e32 v2, v2, v3
    s_wait_dscnt 0x6
    v_add_f32_e32 v3, v4, v5
    s_wait_dscnt 0x5
    v_add_f32_e32 v4, v6, v7
    s_wait_dscnt 0x4
    v_add_f32_e32 v5, v8, v9
    s_wait_dscnt 0x3
    v_add_f32_e32 v6, v10, v11
    s_wait_dscnt 0x2
    v_add_f32_e32 v7, v12, v13
    s_wait_dscnt 0x1
    v_add_f32_e32 v8, v14, v15
    v_add_f32_e32 v2, v2, v3
    v_add_f32_e32 v3, v4, v5
    s_wait_dscnt 0x0
    v_add_f32_e32 v4, v16, v17
    v_add_f32_e32 v5, v6, v7
    v_cvt_pk_bf16_f32 v2, v2, s0
    v_cvt_pk_bf16_f32 v3, v3, s0
    v_add_f32_e32 v4, v8, v4
    v_cvt_pk_bf16_f32 v5, v5, s0
    v_cvt_u32_u16_e32 v36, v2.l
    v_cvt_u32_u16_e32 v38, v3.l
    v_cvt_pk_bf16_f32 v4, v4, s0
    v_lshlrev_b32_e32 v39, 16, v5
    v_lshlrev_b32_e32 v37, 16, v4
    s_and_saveexec_b32 s7, s12
    s_cbranch_execz .L_08ca0
    v_mad_u32 v2, s78, 40, v198
    s_clause 0x1
.if RANK == 0
    s_load_b128 s[8:11], s[36:37], 0x3a0 nv
    s_load_b64 s[14:15], s[36:37], 0x3b0 nv
    s_mul_i32 s40, s74, 0x50000
.endif
.if RANK == 1
    s_load_b64 s[14:15], s[36:37], 0x398 nv
    s_load_b128 s[8:11], s[36:37], 0x3a8 nv
    s_mul_i32 s20, s74, 0x50000
.endif
.if RANK == 2
    s_load_b128 s[8:11], s[36:37], 0x398 nv
    s_load_b64 s[14:15], s[36:37], 0x3b0 nv
    s_mul_i32 s20, s74, 0x50000
.endif
.if RANK == 3
    s_load_b128 s[8:11], s[36:37], 0x398 nv
    s_load_b64 s[14:15], s[36:37], 0x3a8 nv
    s_mul_i32 s20, s74, 0x50000
.endif
    v_or_b32_e32 v4, v37, v36
.if RANK == 1
    s_or_b32 s40, s20, 0xa000
.endif
.if RANK == 2
    s_add_co_i32 s40, s20, 0x14000
.endif
.if RANK == 3
    s_add_co_i32 s40, s20, 0x1e000
.endif
    v_mov_b32_e32 v5, s19
    v_ashrrev_i32_e32 v3, 31, v2
    v_add_nc_u64_e32 v[2:3], s[40:41], v[2:3]
    v_lshl_add_u64 v[6:7], v[2:3], 4, s[64:65]
    v_or_b32_e32 v2, v39, v38
    v_mov_b32_e32 v3, s19
    s_wait_kmcnt 0x0
.if RANK == 0 || RANK == 2 || RANK == 3
    v_add_nc_u64_e32 v[8:9], s[8:9], v[6:7]
.endif
.if RANK == 1
    v_add_nc_u64_e32 v[8:9], s[14:15], v[6:7]
.endif
    global_store_b128 v[8:9], v[2:5], off scope:SCOPE_SYS
.if RANK == 0 || RANK == 2 || RANK == 3
    v_add_nc_u64_e32 v[10:11], s[10:11], v[6:7]
.endif
.if RANK == 1
    v_add_nc_u64_e32 v[10:11], s[8:9], v[6:7]
.endif
    global_store_b128 v[10:11], v[2:5], off scope:SCOPE_SYS
.if RANK == 0 || RANK == 2 || RANK == 3
    v_add_nc_u64_e32 v[6:7], s[14:15], v[6:7]
.endif
.if RANK == 1
    v_add_nc_u64_e32 v[6:7], s[10:11], v[6:7]
.endif
    global_store_b128 v[6:7], v[2:5], off scope:SCOPE_SYS
.L_08ca0:
    s_or_b32 exec_lo, exec_lo, s7
    s_add_nc_u64 s[88:89], s[48:49], 0xea000
    s_or_b32 s87, s17, 0x80000009
    s_and_b32 vcc_lo, exec_lo, s13
    s_add_nc_u64 s[84:85], s[82:83], 0x50000
    s_add_nc_u64 s[14:15], s[82:83], 0x10000
    v_mov_b32_e32 v34, v0
    .p2align 8
    s_cbranch_vccz .L_09054
    s_mov_b32 s13, 0
    s_and_b32 vcc_lo, exec_lo, s18
    s_mov_b32 s18, 0
    s_cbranch_vccz .L_0905c
    v_add_nc_u32_e32 v3, 0x200, v34
    s_load_b64 s[8:9], s[80:81], 0x618 nv
    v_lshlrev_b32_e32 v2, 3, v34
    s_lshl1_add_u32 s20, s78, 0xfffffec0
    s_mul_i32 s7, s20, 0x1400
    v_cmp_gt_i32_e32 vcc_lo, 0x280, v3
    v_add_nc_u32_e32 v6, s7, v2
    v_cndmask_b32_e32 v5, v34, v3, vcc_lo
    v_add_nc_u32_e32 v8, 0x800, v6
    v_add_nc_u32_e32 v10, 0x1400, v6
    v_add_nc_u32_e32 v14, 0x1c00, v6
    v_ashrrev_i32_e32 v7, 31, v6
    v_lshlrev_b32_e32 v4, 3, v5
    v_ashrrev_i32_e32 v9, 31, v8
    v_ashrrev_i32_e32 v11, 31, v10
    v_ashrrev_i32_e32 v15, 31, v14
    v_add_nc_u32_e32 v3, 0x100, v34
    v_add_nc_u32_e32 v12, s7, v4
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[6:7], v[6:7], 1, s[8:9]
    v_lshl_add_u64 v[18:19], v[8:9], 1, s[8:9]
    v_lshl_add_u64 v[10:11], v[10:11], 1, s[8:9]
    v_lshl_add_u64 v[14:15], v[14:15], 1, s[8:9]
    v_add_nc_u32_e32 v16, 0x1400, v12
    v_ashrrev_i32_e32 v13, 31, v12
    global_load_b128 v[6:9], v[6:7], off th:TH_LOAD_NT
    v_cmp_gt_i32_e64 s7, 0, v34
    v_cmp_gt_i32_e32 vcc_lo, 0, v3
    v_ashrrev_i32_e32 v17, 31, v16
    v_lshl_add_u64 v[12:13], v[12:13], 1, s[8:9]
    v_lshl_add_u64 v[32:33], v[16:17], 1, s[8:9]
    global_load_b128 v[16:19], v[18:19], off th:TH_LOAD_NT
    global_load_b128 v[20:23], v[12:13], off th:TH_LOAD_NT
    global_load_b128 v[24:27], v[10:11], off th:TH_LOAD_NT
    global_load_b128 v[28:31], v[14:15], off th:TH_LOAD_NT
    global_load_b128 v[42:45], v[32:33], off th:TH_LOAD_NT
    v_ashrrev_i32_e32 v14, 31, v34
    v_ashrrev_i32_e32 v11, 31, v3
    v_ashrrev_i32_e32 v33, 31, v5
    v_lshlrev_b32_e32 v12, 4, v34
    v_lshlrev_b32_e32 v13, 4, v5
    v_lshrrev_b32_e32 v10, 30, v14
    v_lshrrev_b32_e32 v11, 30, v11
    v_lshrrev_b32_e32 v33, 30, v33
    v_add_nc_u32_e32 v15, 0x3000, v12
    v_add_nc_u32_e32 v47, 0x3000, v13
    v_add_nc_u32_e32 v10, v34, v10
    v_add_nc_u32_e32 v11, v3, v11
    v_add_nc_u32_e32 v33, v5, v33
    v_add_nc_u32_e32 v32, 0x5810, v12
    v_add_nc_u32_e32 v48, 0x5810, v13
    v_and_b32_e32 v46, -4, v10
    v_cmp_gt_i32_e64 s8, 0, v5
    s_wait_loadcnt 0x5
    ds_store_b128 v15, v[6:9]
    s_wait_loadcnt 0x4
    ds_store_b128 v15, v[16:19] offset:4096
    s_wait_loadcnt 0x3
    ds_store_b128 v47, v[20:23]
    s_wait_loadcnt 0x2
    ds_store_b128 v32, v[24:27]
    s_wait_loadcnt 0x1
    ds_store_b128 v32, v[28:31] offset:4096
    s_wait_loadcnt 0x0
    ds_store_b128 v48, v[42:45]
    v_cmp_ne_u32_e64 s9, v34, v46
    v_and_b32_e32 v46, -4, v11
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_ashrrev_i32_e32 v6, 2, v10
    v_and_b32_e32 v8, -4, v33
    v_cmp_ne_u32_e64 s10, v3, v46
    s_and_b32 s9, s7, s9
    v_ashrrev_i32_e32 v7, 2, v11
    v_subrev_co_ci_u32_e64 v6, null, 0, v6, s9
    v_cmp_ne_u32_e64 s9, v5, v8
    v_ashrrev_i32_e32 v5, 2, v33
    s_and_b32 vcc_lo, vcc_lo, s10
    v_subrev_co_ci_u32_e64 v8, null, 0, v7, vcc_lo
    s_and_b32 vcc_lo, s8, s9
    v_subrev_co_ci_u32_e64 v10, null, 0, v5, vcc_lo
    s_barrier_wait 1
    global_load_b64 v[16:17], v6, s[88:89] scale_offset scope:SCOPE_SYS
    global_load_b64 v[18:19], v8, s[88:89] scale_offset scope:SCOPE_SYS
    global_load_b64 v[20:21], v10, s[88:89] scale_offset scope:SCOPE_SYS
    s_wait_loadcnt 0x2
    v_cmp_ne_u32_e32 vcc_lo, s87, v17
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e64 s8, s87, v19
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e64 s9, s87, v21
    s_or_b32 s8, vcc_lo, s8
    s_or_b32 s8, s8, s9
    s_and_saveexec_b32 s18, s8
    s_cbranch_execz .L_09ae4
    v_ashrrev_i32_e32 v7, 31, v6
    v_ashrrev_i32_e32 v9, 31, v8
    v_ashrrev_i32_e32 v11, 31, v10
    s_mov_b64 s[10:11], 0
    s_mov_b32 s22, 0
    v_lshl_add_u64 v[6:7], v[6:7], 3, s[88:89]
    v_lshl_add_u64 v[8:9], v[8:9], 3, s[88:89]
    v_lshl_add_u64 v[10:11], v[10:11], 3, s[88:89]
.L_08fb4:
    v_cmp_gt_u64_e64 s8, 0x1388, s[10:11]
    s_sleep 1
    s_and_b32 vcc_lo, exec_lo, s8
    s_cbranch_vccz .L_09040
.L_08fcc:
    global_load_b64 v[16:17], v[6:7], off scope:SCOPE_SYS
    global_load_b64 v[18:19], v[8:9], off scope:SCOPE_SYS
    global_load_b64 v[20:21], v[10:11], off scope:SCOPE_SYS
    v_cmp_lt_u64_e64 s23, 0x8f0d17e, s[10:11]
    s_add_nc_u64 s[10:11], s[10:11], 1
    s_wait_loadcnt 0x2
    v_cmp_eq_u32_e32 vcc_lo, s87, v17
    s_wait_loadcnt 0x1
    v_cmp_eq_u32_e64 s8, s87, v19
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e64 s9, s87, v21
    s_and_b32 s8, vcc_lo, s8
    s_and_b32 s8, s8, s9
    s_or_b32 s8, s23, s8
    s_and_b32 s8, exec_lo, s8
    s_or_b32 s22, s8, s22
    s_and_not1_b32 exec_lo, exec_lo, s22
    s_cbranch_execnz .L_08fb4
    s_branch .L_09ae4
.L_09040:
    s_sleep 0x7f
    s_sleep 0x7f
    s_sleep 0x7f
    s_sleep 0x7f
    s_branch .L_08fcc
.L_09054:
    s_mov_b32 s13, -1
    s_mov_b32 s18, 0
.L_0905c:
    s_and_b32 vcc_lo, exec_lo, s13
    s_cbranch_vccz .L_0a9dc
.L_09064:
    s_mov_b32 s7, exec_lo
    v_cmpx_eq_u32_e32 64, v34
    s_cbranch_execz .L_090e0
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    global_load_b32 v2, v195, s[42:43] offset:452 scope:SCOPE_DEV
    s_wait_loadcnt 0x0
    v_cmp_lt_i32_e32 vcc_lo, 0, v2
    s_cbranch_vccnz .L_090d0
    s_mov_b64 s[8:9], 0
.L_0909c:
    s_sleep 1
    global_load_b32 v2, v195, s[42:43] offset:452 scope:SCOPE_DEV
    v_cmp_gt_u64_e64 s10, 0x8f0d17f, s[8:9]
    s_add_nc_u64 s[8:9], s[8:9], 1
    s_wait_loadcnt 0x0
    v_cmp_gt_i32_e32 vcc_lo, 1, v2
    s_and_b32 s10, s10, vcc_lo
    s_and_b32 vcc_lo, exec_lo, s10
    s_cbranch_vccnz .L_0909c
.L_090d0:
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
.L_090e0:
    s_or_b32 exec_lo, exec_lo, s7
    v_ashrrev_i32_e32 v2, 31, v34
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_cmp_gt_i32_e32 vcc_lo, 0, v34
    v_lshrrev_b32_e32 v2, 27, v2
    v_add_nc_u32_e32 v2, v34, v2
    v_and_b32_e32 v3, 0xffffffe0, v2
    v_ashrrev_i32_e32 v2, 5, v2
    s_barrier_wait 1
    v_cmp_ne_u32_e64 s7, v34, v3
    s_clause 0x1
    s_load_b128 s[8:11], s[36:37], 0x10 nv
    s_load_b64 s[22:23], s[36:37], 0x20 nv
    v_sub_nc_u32_e32 v43, v34, v3
    s_load_b64 s[24:25], s[36:37], 0x108 nv
    s_and_b32 s7, vcc_lo, s7
    v_subrev_co_ci_u32_e64 v42, null, 0, v2, s7
    v_lshl_add_u32 v2, s78, 5, v43
    s_wait_loadcnt 0x4
    v_min_i32_e32 v44, 4, v42
    v_mad_u32 v14, 0x5000, v44, v2
    v_lshlrev_b32_e32 v2, 4, v44
    v_lshlrev_b32_e32 v3, 2, v44
    s_wait_loadcnt 0x0
    s_wait_kmcnt 0x0
    s_clause 0x7
    global_load_b32 v48, v3, s[8:9] scale_offset
    global_load_b32 v47, v3, s[8:9] offset:4 scale_offset
    global_load_b32 v46, v3, s[8:9] offset:8 scale_offset
    global_load_b32 v45, v3, s[8:9] offset:12 scale_offset
    global_load_b32 v58, v3, s[10:11] offset:12 scale_offset
    global_load_b32 v63, v3, s[10:11] offset:8 scale_offset
    global_load_b32 v65, v3, s[10:11] offset:4 scale_offset
    global_load_b32 v67, v3, s[10:11] scale_offset
    v_add_nc_u32_e32 v18, 0x1400, v14
    v_add_nc_u32_e32 v20, 0x2800, v14
    v_add_nc_u32_e32 v16, 0x3c00, v14
    s_clause 0x7
    global_load_b32 v70, v2, s[22:23] scale_offset
    global_load_b32 v68, v2, s[22:23] offset:4 scale_offset
    global_load_b32 v66, v2, s[22:23] offset:8 scale_offset
    global_load_b32 v52, v2, s[22:23] offset:12 scale_offset
    global_load_b32 v71, v2, s[22:23] offset:16 scale_offset
    global_load_b32 v69, v2, s[22:23] offset:20 scale_offset
    global_load_b32 v54, v2, s[22:23] offset:24 scale_offset
    global_load_b32 v53, v2, s[22:23] offset:28 scale_offset
    global_load_u16 v57, v14, s[24:25] scale_offset
    global_load_u16 v55, v18, s[24:25] scale_offset
    global_load_u16 v51, v20, s[24:25] scale_offset
    global_load_u16 v49, v16, s[24:25] scale_offset
    s_clause 0x7
    global_load_b32 v72, v2, s[22:23] offset:32 scale_offset
    global_load_b32 v61, v2, s[22:23] offset:36 scale_offset
    global_load_b32 v59, v2, s[22:23] offset:40 scale_offset
    global_load_b32 v56, v2, s[22:23] offset:44 scale_offset
    global_load_b32 v64, v2, s[22:23] offset:48 scale_offset
    global_load_b32 v62, v2, s[22:23] offset:52 scale_offset
    global_load_b32 v60, v2, s[22:23] offset:56 scale_offset
    global_load_b32 v50, v2, s[22:23] offset:60 scale_offset
    s_and_saveexec_b32 s20, s12
    s_cbranch_execz .L_0a594
.if RANK == 0
    s_load_b64 s[24:25], s[36:37], 0x398 nv
.endif
.if RANK == 1
    s_load_b64 s[24:25], s[36:37], 0x3a0 nv
.endif
.if RANK == 2
    s_load_b64 s[24:25], s[36:37], 0x3a8 nv
.endif
.if RANK == 3
    s_load_b64 s[24:25], s[36:37], 0x3b0 nv
.endif
    v_mad_u32 v2, s78, 40, v198
    s_mul_i32 s40, s74, 0x50000
    v_ashrrev_i32_e32 v3, 31, v2
    v_add_nc_u64_e32 v[2:3], s[40:41], v[2:3]
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[8:9], s[24:25], s[64:65]
.if RANK == 0
    v_lshl_add_u64 v[2:3], v[2:3], 4, s[8:9]
    v_add_nc_u64_e32 v[22:23], 0xa0000, v[2:3]
.endif
.if RANK == 1 || RANK == 2 || RANK == 3
    v_lshl_add_u64 v[22:23], v[2:3], 4, s[8:9]
.endif
    global_load_b128 v[6:9], v[22:23], off scope:SCOPE_SYS
.if RANK == 0
    v_add_nc_u64_e32 v[24:25], 0x140000, v[2:3]
.endif
.if RANK == 1
    v_add_nc_u64_e32 v[24:25], 0x140000, v[22:23]
.endif
.if RANK == 2 || RANK == 3
    v_add_nc_u64_e32 v[24:25], 0xa0000, v[22:23]
.endif
    global_load_b128 v[10:13], v[24:25], off scope:SCOPE_SYS
.if RANK == 0
    v_add_nc_u64_e32 v[26:27], 0x1e0000, v[2:3]
.endif
.if RANK == 1 || RANK == 2
    v_add_nc_u64_e32 v[26:27], 0x1e0000, v[22:23]
.endif
.if RANK == 3
    v_add_nc_u64_e32 v[26:27], 0x140000, v[22:23]
.endif
    global_load_b128 v[2:5], v[26:27], off scope:SCOPE_SYS
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e64 s7, s19, v7
    v_cmp_ne_u32_e64 s8, s19, v9
    v_cmp_ne_u32_e64 s9, s19, v11
    v_cmp_ne_u32_e64 s10, s19, v13
    s_or_b32 s8, s7, s8
    v_cmp_ne_u32_e64 s7, s19, v3
    s_or_b32 s9, s8, s9
    v_cmp_ne_u32_e64 s8, s19, v5
    s_or_b32 s9, s10, s9
    s_or_b32 s7, s7, s9
    s_or_b32 s22, s8, s7
    s_and_saveexec_b32 s23, s22
    s_cbranch_execz .L_09998
    v_min_i32_e32 v11, 0x131, v34
    v_add_nc_u32_e32 v9, 40, v34
    v_add_nc_u32_e32 v7, 0x50, v34
    v_add_nc_u32_e32 v3, 0x78, v34
    s_load_b64 s[26:27], s[80:81], 0x4a0 nv
    v_mul_hi_i32 v5, 0x78787879, v11
    v_min_i32_e32 v13, 0x131, v9
    v_min_i32_e32 v21, 0x131, v7
    v_min_i32_e32 v73, 0x131, v3
    s_mul_i32 s8, s78, 18
    v_cmp_gt_i32_e64 s7, 0, v7
    v_mul_hi_i32 v15, 0x78787879, v13
    v_mul_hi_i32 v29, 0x78787879, v21
    v_lshrrev_b32_e32 v17, 31, v5
    v_ashrrev_i32_e32 v19, 3, v5
    v_mul_hi_i32 v31, 0x78787879, v73
    s_ashr_i32 s9, s8, 31
    v_add_nc_u32_e32 v5, 0xa0, v34
    s_mul_u64 s[10:11], s[8:9], 0x880
    v_add_nc_u32_e32 v17, v19, v17
    v_lshrrev_b32_e32 v19, 31, v15
    v_ashrrev_i32_e32 v15, 3, v15
    v_lshrrev_b32_e32 v74, 31, v29
    v_ashrrev_i32_e32 v75, 3, v29
    v_lshl_add_u32 v32, v17, 4, v17
    v_lshrrev_b32_e32 v76, 31, v31
    v_add_nc_u32_e32 v15, v15, v19
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[28:29], s[26:27], s[10:11]
    v_add_nc_u32_e32 v77, v75, v74
    v_sub_nc_u32_e32 v28, v11, v32
    v_cmp_ne_u32_e64 s9, v11, v32
    v_lshl_add_u32 v33, v15, 4, v15
    v_ashrrev_i32_e32 v11, 3, v31
    v_min_i32_e32 v19, 0x131, v5
    v_ashrrev_i32_e32 v29, 31, v28
    s_and_b32 s9, vcc_lo, s9
    v_sub_nc_u32_e32 v30, v13, v33
    v_cndmask_b32_e64 v32, 0, 1, s9
    v_add_nc_u32_e32 v11, v11, v76
    v_lshlrev_b64_e32 v[28:29], 7, v[28:29]
    v_cmp_gt_i32_e64 s8, 0, v9
    v_ashrrev_i32_e32 v31, 31, v30
    v_sub_nc_u32_e32 v17, v17, v32
    v_cmp_ne_u32_e64 s9, v13, v33
    v_lshl_add_u32 v13, v77, 4, v77
    v_add_nc_u64_e32 v[28:29], s[28:29], v[28:29]
    v_lshlrev_b64_e32 v[30:31], 7, v[30:31]
    v_lshl_add_u32 v76, v11, 4, v11
    s_and_b32 s9, s8, s9
    v_sub_nc_u32_e32 v32, v21, v13
    v_subrev_co_ci_u32_e64 v15, null, 0, v15, s9
    v_mad_nc_i64_i32 v[28:29], 0x880, v17, v[28:29]
    v_mul_hi_i32 v17, 0x78787879, v19
    v_sub_nc_u32_e32 v74, v73, v76
    v_add_nc_u64_e32 v[30:31], s[28:29], v[30:31]
    v_cmp_ne_u32_e64 s9, v21, v13
    v_ashrrev_i32_e32 v33, 31, v32
    v_cmp_ne_u32_e64 s10, v73, v76
    v_ashrrev_i32_e32 v75, 31, v74
    global_prefetch_b8 v[28:29], off
    v_mad_nc_i64_i32 v[30:31], 0x880, v15, v[30:31]
    v_lshrrev_b32_e32 v13, 31, v17
    v_ashrrev_i32_e32 v15, 3, v17
    s_and_b32 s9, s7, s9
    v_lshlrev_b64_e32 v[28:29], 7, v[32:33]
    v_subrev_co_ci_u32_e64 v17, null, 0, v77, s9
    v_lshlrev_b64_e32 v[32:33], 7, v[74:75]
    v_cmp_gt_i32_e64 s9, 0, v3
    v_add_nc_u32_e32 v13, v15, v13
    v_add_nc_u32_e32 v15, 0xc8, v34
    global_prefetch_b8 v[30:31], off
    v_add_nc_u64_e32 v[28:29], s[28:29], v[28:29]
    s_and_b32 s10, s9, s10
    v_add_nc_u64_e32 v[32:33], s[28:29], v[32:33]
    v_min_i32_e32 v73, 0x131, v15
    v_subrev_co_ci_u32_e64 v11, null, 0, v11, s10
    v_lshl_add_u32 v21, v13, 4, v13
    v_mad_nc_i64_i32 v[28:29], 0x880, v17, v[28:29]
    v_mul_hi_i32 v74, 0x78787879, v73
    v_mad_nc_i64_i32 v[32:33], 0x880, v11, v[32:33]
    v_add_nc_u32_e32 v11, 0xf0, v34
    v_sub_nc_u32_e32 v30, v19, v21
    v_cmp_ne_u32_e64 s11, v19, v21
    v_add_nc_u32_e32 v17, 0x118, v34
    v_cmp_gt_i32_e64 s10, 0, v5
    v_min_i32_e32 v21, 0x131, v11
    v_ashrrev_i32_e32 v31, 31, v30
    v_lshrrev_b32_e32 v19, 31, v74
    v_ashrrev_i32_e32 v74, 3, v74
    v_min_i32_e32 v75, 0x131, v17
    v_mul_hi_i32 v76, 0x78787879, v21
    v_lshlrev_b64_e32 v[30:31], 7, v[30:31]
    s_and_b32 s11, s10, s11
    v_add_nc_u32_e32 v19, v74, v19
    v_mul_hi_i32 v74, 0x78787879, v75
    v_subrev_co_ci_u32_e64 v13, null, 0, v13, s11
    v_add_nc_u64_e32 v[30:31], s[28:29], v[30:31]
    v_lshl_add_u32 v77, v19, 4, v19
    v_lshrrev_b32_e32 v78, 31, v76
    v_ashrrev_i32_e32 v76, 3, v76
    global_prefetch_b8 v[28:29], off
    v_cmp_gt_i32_e64 s12, 0, v15
    v_mad_nc_i64_i32 v[28:29], 0x880, v13, v[30:31]
    v_sub_nc_u32_e32 v30, v73, v77
    v_add_nc_u32_e32 v13, v76, v78
    v_cmp_ne_u32_e64 s11, v73, v77
    v_lshrrev_b32_e32 v79, 31, v74
    v_ashrrev_i32_e32 v74, 3, v74
    global_prefetch_b8 v[32:33], off
    v_ashrrev_i32_e32 v31, 31, v30
    v_lshl_add_u32 v33, v13, 4, v13
    s_and_b32 s11, s12, s11
    v_add_nc_u32_e32 v74, v74, v79
    v_subrev_co_ci_u32_e64 v15, null, 0, v19, s11
    v_min_i32_e32 v19, 0xa9, v34
    global_prefetch_b8 v[28:29], off
    v_lshlrev_b64_e32 v[28:29], 7, v[30:31]
    v_sub_nc_u32_e32 v30, v21, v33
    v_lshl_add_u32 v73, v74, 4, v74
    v_cmp_gt_i32_e64 s12, 0, v11
    v_mul_hi_i32 v11, 0x78787879, v19
    v_cmp_ne_u32_e64 s11, v21, v33
    v_ashrrev_i32_e32 v31, 31, v30
    v_add_nc_u64_e32 v[28:29], s[28:29], v[28:29]
    v_sub_nc_u32_e32 v32, v75, v73
    v_min_i32_e32 v9, 0xa9, v9
    s_and_b32 s11, s12, s11
    v_lshlrev_b64_e32 v[30:31], 7, v[30:31]
    v_subrev_co_ci_u32_e64 v13, null, 0, v13, s11
    v_mad_nc_i64_i32 v[28:29], 0x880, v15, v[28:29]
    v_lshrrev_b32_e32 v15, 31, v11
    v_ashrrev_i32_e32 v11, 3, v11
    v_ashrrev_i32_e32 v33, 31, v32
    v_add_nc_u64_e32 v[30:31], s[28:29], v[30:31]
    v_cmp_ne_u32_e64 s11, v75, v73
    v_cmp_gt_i32_e64 s12, 0, v17
    v_add_nc_u32_e32 v11, v11, v15
    v_lshlrev_b64_e32 v[32:33], 7, v[32:33]
    v_mul_hi_i32 v21, 0x78787879, v9
    v_mad_nc_i64_i32 v[30:31], 0x880, v13, v[30:31]
    v_min_i32_e32 v7, 0xa9, v7
    v_lshl_add_u32 v13, v11, 4, v11
    s_and_b32 s11, s12, s11
    v_add_nc_u64_e32 v[32:33], s[28:29], v[32:33]
    v_subrev_co_ci_u32_e64 v17, null, 0, v74, s11
    v_cmp_ne_u32_e64 s11, v19, v13
    v_sub_nc_u32_e32 v74, v19, v13
    v_mul_hi_i32 v13, 0x78787879, v7
    v_min_i32_e32 v3, 0xa9, v3
    v_min_i32_e32 v5, 0xa9, v5
    v_mad_nc_i64_i32 v[32:33], 0x880, v17, v[32:33]
    v_lshrrev_b32_e32 v15, 31, v21
    v_ashrrev_i32_e32 v17, 3, v21
    v_mul_hi_i32 v73, 0x78787879, v3
    s_and_b32 s11, vcc_lo, s11
    v_mul_hi_i32 v77, 0x78787879, v5
    v_lshrrev_b32_e32 v21, 31, v13
    v_add_nc_u32_e32 v15, v17, v15
    v_cndmask_b32_e64 v17, 0, 1, s11
    v_ashrrev_i32_e32 v13, 3, v13
    v_ashrrev_i32_e32 v75, 31, v74
    s_mul_i32 s12, s78, 10
    v_lshl_add_u32 v19, v15, 4, v15
    v_sub_nc_u32_e32 v11, v11, v17
    v_add_nc_u32_e32 v13, v13, v21
    v_lshrrev_b32_e32 v17, 31, v73
    v_ashrrev_i32_e32 v21, 3, v73
    v_lshrrev_b32_e32 v73, 31, v77
    v_ashrrev_i32_e32 v78, 3, v77
    v_lshl_add_u32 v81, v13, 4, v13
    v_sub_nc_u32_e32 v76, v9, v19
    v_add_nc_u32_e32 v17, v21, v17
    v_cmp_ne_u32_e32 vcc_lo, v9, v19
    v_add_nc_u32_e32 v21, v78, v73
    v_sub_nc_u32_e32 v78, v7, v81
    v_ashrrev_i32_e32 v77, 31, v76
    v_lshl_add_u32 v9, v17, 4, v17
    s_and_b32 vcc_lo, s8, vcc_lo
    v_lshl_add_u32 v19, v21, 4, v21
    v_subrev_co_ci_u32_e64 v15, null, 0, v15, vcc_lo
    v_sub_nc_u32_e32 v80, v3, v9
    v_cmp_ne_u32_e32 vcc_lo, v7, v81
    v_sub_nc_u32_e32 v82, v5, v19
    v_ashrrev_i32_e32 v79, 31, v78
    s_ashr_i32 s13, s12, 31
    v_ashrrev_i32_e32 v81, 31, v80
    s_mul_u64 s[12:13], s[12:13], 0x880
    v_ashrrev_i32_e32 v83, 31, v82
    v_lshlrev_b64_e32 v[74:75], 7, v[74:75]
    s_and_b32 vcc_lo, s7, vcc_lo
    v_lshlrev_b64_e32 v[76:77], 7, v[76:77]
    s_add_nc_u64 s[12:13], s[12:13], s[26:27]
    v_lshlrev_b64_e32 v[78:79], 7, v[78:79]
    v_subrev_co_ci_u32_e64 v7, null, 0, v13, vcc_lo
    v_cmp_ne_u32_e32 vcc_lo, v3, v9
    v_lshlrev_b64_e32 v[80:81], 7, v[80:81]
    s_add_nc_u64 s[12:13], s[12:13], 0x5fa000
    v_lshlrev_b64_e32 v[82:83], 7, v[82:83]
    v_cmp_ne_u32_e64 s7, v5, v19
    v_add_nc_u64_e32 v[74:75], s[12:13], v[74:75]
    v_add_nc_u64_e32 v[76:77], s[12:13], v[76:77]
    s_and_b32 vcc_lo, s9, vcc_lo
    v_add_nc_u64_e32 v[78:79], s[12:13], v[78:79]
    v_subrev_co_ci_u32_e64 v3, null, 0, v17, vcc_lo
    v_add_nc_u64_e32 v[80:81], s[12:13], v[80:81]
    s_and_b32 vcc_lo, s10, s7
    v_add_nc_u64_e32 v[82:83], s[12:13], v[82:83]
    v_subrev_co_ci_u32_e64 v5, null, 0, v21, vcc_lo
    v_mad_nc_i64_i32 v[74:75], 0x880, v11, v[74:75]
    v_mad_nc_i64_i32 v[76:77], 0x880, v15, v[76:77]
    v_mad_nc_i64_i32 v[78:79], 0x880, v7, v[78:79]
    v_mad_nc_i64_i32 v[80:81], 0x880, v3, v[80:81]
    v_mad_nc_i64_i32 v[82:83], 0x880, v5, v[82:83]
    global_prefetch_b8 v[28:29], off
    global_prefetch_b8 v[30:31], off
    global_prefetch_b8 v[32:33], off
    global_prefetch_b8 v[74:75], off
    global_prefetch_b8 v[76:77], off
    global_prefetch_b8 v[78:79], off
    global_prefetch_b8 v[80:81], off
    global_prefetch_b8 v[82:83], off
    v_cmp_eq_u32_e32 vcc_lo, 0, v34
    s_cmp_lt_i32 s78, 0x50
    s_cselect_b32 s7, -1, 0
    s_and_b32 s7, s7, vcc_lo
    s_and_b32 exec_lo, exec_lo, s7
    s_cbranch_execz .L_09998
    s_load_b64 s[8:9], s[80:81], 0x430 nv
    s_lshl_b64 s[10:11], s[78:79], 7
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[8:9], s[8:9], s[10:11]
    global_prefetch_b8 v195, s[8:9]
.L_09998:
    s_or_b32 exec_lo, exec_lo, s23
    v_mov_b32_e32 v3, v10
    s_mov_b32 s7, 0
    s_and_saveexec_b32 s23, s22
    s_cbranch_execz .L_0a44c
    s_add_nc_u64 s[10:11], s[24:25], 0x1800000
    s_mov_b64 s[26:27], 0
    s_mov_b64 s[12:13], 1
    s_mov_b32 s22, 0
    s_mov_b64 s[28:29], 0
.L_099c4:
    s_and_b64 s[8:9], s[12:13], 0xff
    s_sleep 0
    s_wait_kmcnt 0x0
    s_or_b64 s[44:45], s[8:9], s[28:29]
    s_cbranch_scc0 .L_09aa8
    s_cmp_lg_u64 s[8:9], 0
    s_cbranch_scc0 .L_09ab4
.L_099e4:
    v_cmp_gt_i64_e64 s7, 0x3e9, s[12:13]
    s_mov_b32 s40, -1
    s_and_b32 vcc_lo, exec_lo, s7
    s_cbranch_vccz .L_09ac4
.L_099fc:
    global_load_b128 v[6:9], v[22:23], off scope:SCOPE_SYS
    global_load_b128 v[10:13], v[24:25], off scope:SCOPE_SYS
    global_load_b128 v[2:5], v[26:27], off scope:SCOPE_SYS
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s19, v7
    v_cmp_ne_u32_e64 s7, s19, v9
    v_cmp_ne_u32_e64 s8, s19, v11
    v_cmp_ne_u32_e64 s9, s19, v13
    s_or_b32 s7, vcc_lo, s7
    v_cmp_ne_u32_e32 vcc_lo, s19, v3
    s_or_b32 s7, s7, s8
    s_add_nc_u64 s[12:13], s[12:13], 1
    s_or_b32 s8, s9, s7
    v_cmp_ne_u32_e64 s7, s19, v5
    v_cmp_gt_i64_e64 s9, 0x77359400, s[26:27]
    s_or_b32 s8, vcc_lo, s8
    s_or_b32 s7, s7, s8
    s_and_b32 s8, s9, s7
    s_and_b32 s8, s40, s8
    s_xor_b32 s8, s8, -1
    s_and_b32 s8, exec_lo, s8
    s_or_b32 s22, s8, s22
    s_and_not1_b32 s8, s31, exec_lo
    s_and_b32 s9, s40, exec_lo
    s_and_not1_b32 s30, s30, exec_lo
    s_and_b32 s7, s7, exec_lo
    s_or_b32 s31, s8, s9
    s_or_b32 s30, s30, s7
    s_and_not1_b32 exec_lo, exec_lo, s22
    s_cbranch_execnz .L_099c4
    s_branch .L_0a43c
.L_09aa8:
    s_sendmsg_rtn_b64 s[28:29], sendmsg(MSG_RTN_GET_REALTIME)
    s_cmp_lg_u64 s[8:9], 0
    s_cbranch_scc1 .L_099e4
.L_09ab4:
    s_sendmsg_rtn_b64 s[8:9], sendmsg(MSG_RTN_GET_REALTIME)
    s_wait_kmcnt 0x0
    s_sub_nc_u64 s[26:27], s[8:9], s[28:29]
    s_branch .L_099e4
.L_09ac4:
    global_load_b32 v2, v195, s[10:11] scope:SCOPE_SYS
    s_wait_loadcnt 0x0
    v_readfirstlane_b32 s7, v2
    s_cmp_eq_u32 s7, 0
    s_cselect_b32 s40, -1, 0
    s_branch .L_099fc
.L_09ae4:
    s_or_b32 exec_lo, exec_lo, s18
    v_lshlrev_b32_e32 v6, 3, v3
    v_add_nc_u32_e32 v8, 0x1400, v2
    v_add_nc_u32_e32 v10, 0x1c00, v2
    v_ashrrev_i32_e32 v3, 31, v2
    v_ashrrev_i32_e32 v5, 31, v4
    v_ashrrev_i32_e32 v7, 31, v6
    v_ashrrev_i32_e32 v9, 31, v8
    v_ashrrev_i32_e32 v11, 31, v10
    v_lshl_add_u64 v[16:17], v[2:3], 1, s[84:85]
    v_lshl_add_u64 v[20:21], v[4:5], 1, s[84:85]
    v_lshl_add_u64 v[18:19], v[6:7], 1, s[84:85]
    v_lshl_add_u64 v[24:25], v[8:9], 1, s[84:85]
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
    v_lshl_add_u64 v[10:11], v[10:11], 1, s[84:85]
    global_load_b128 v[6:9], v[16:17], off
    global_load_b128 v[16:19], v[18:19], off
    global_load_b128 v[20:23], v[20:21], off
    global_load_b128 v[24:27], v[24:25], off
    global_load_b128 v[28:31], v[10:11], off
    v_add_nc_u32_e32 v10, 0x1400, v4
    v_add_nc_u32_e32 v32, 0x2800, v2
    v_add_nc_u32_e32 v42, 0x3000, v2
    v_add_nc_u32_e32 v44, 0x2800, v4
    v_add_nc_u32_e32 v46, 0x3c00, v2
    v_ashrrev_i32_e32 v11, 31, v10
    v_ashrrev_i32_e32 v33, 31, v32
    v_ashrrev_i32_e32 v43, 31, v42
    v_ashrrev_i32_e32 v45, 31, v44
    v_ashrrev_i32_e32 v47, 31, v46
    v_lshl_add_u64 v[10:11], v[10:11], 1, s[84:85]
    v_lshl_add_u64 v[32:33], v[32:33], 1, s[84:85]
    v_lshl_add_u64 v[42:43], v[42:43], 1, s[84:85]
    v_lshl_add_u64 v[56:57], v[44:45], 1, s[84:85]
    v_lshl_add_u64 v[60:61], v[46:47], 1, s[84:85]
    global_load_b128 v[44:47], v[10:11], off
    global_load_b128 v[48:51], v[32:33], off
    global_load_b128 v[52:55], v[42:43], off
    global_load_b128 v[56:59], v[56:57], off
    global_load_b128 v[60:63], v[60:61], off
    v_add_nc_u32_e32 v10, 0x4400, v2
    v_add_nc_u32_e32 v32, 0x3c00, v4
    v_add_nc_u32_e32 v42, 0x5000, v2
    v_add_nc_u32_e32 v2, 0x5800, v2
    v_add_nc_u32_e32 v4, 0x5000, v4
    v_ashrrev_i32_e32 v11, 31, v10
    v_ashrrev_i32_e32 v33, 31, v32
    v_ashrrev_i32_e32 v43, 31, v42
    v_ashrrev_i32_e32 v3, 31, v2
    v_ashrrev_i32_e32 v5, 31, v4
    v_lshl_add_u64 v[10:11], v[10:11], 1, s[84:85]
    v_lshl_add_u64 v[32:33], v[32:33], 1, s[84:85]
    v_lshl_add_u64 v[42:43], v[42:43], 1, s[84:85]
    v_lshl_add_u64 v[72:73], v[2:3], 1, s[84:85]
    v_lshl_add_u64 v[76:77], v[4:5], 1, s[84:85]
    global_load_b128 v[2:5], v[10:11], off
    global_load_b128 v[64:67], v[32:33], off
    global_load_b128 v[68:71], v[42:43], off
    global_load_b128 v[72:75], v[72:73], off
    global_load_b128 v[76:79], v[76:77], off
    v_lshrrev_b32_e32 v10, 27, v14
    v_add_nc_u32_e32 v81, 0xd040, v12
    v_add_nc_u32_e32 v82, 0xd040, v13
    v_add_nc_u32_e32 v83, 0xf850, v12
    v_add_nc_u32_e32 v84, 0x12060, v12
    v_add_nc_u32_e32 v11, v34, v10
    v_add_nc_u32_e32 v87, 0x12060, v13
    v_add_nc_u32_e32 v88, 0x14870, v12
    v_add_nc_u32_e32 v89, 0x14870, v13
    v_add_nc_u32_e32 v12, 0x17080, v12
    v_and_b32_e32 v14, 0xffffffe0, v11
    v_ashrrev_i32_e32 v11, 5, v11
    s_add_nc_u64 s[10:11], s[82:83], 0x10000
    v_sub_nc_u32_e32 v42, v34, v14
    v_cmp_ne_u32_e32 vcc_lo, v34, v14
    v_add_nc_u32_e32 v14, 0xf850, v13
    v_add_nc_u32_e32 v13, 0x17080, v13
    v_ashrrev_i32_e32 v15, 31, v42
    s_and_b32 s8, s7, vcc_lo
    v_cmp_gt_i32_e64 s9, 0, v42
    v_cndmask_b32_e64 v85, 0, 1, s8
    s_wait_loadcnt 0xe
    ds_store_b128 v81, v[6:9]
    s_wait_loadcnt 0xd
    ds_store_b128 v81, v[16:19] offset:4096
    s_wait_loadcnt 0xc
    ds_store_b128 v82, v[20:23]
    s_wait_loadcnt 0xb
    ds_store_b128 v83, v[24:27]
    s_wait_loadcnt 0xa
    ds_store_b128 v83, v[28:31] offset:4096
    s_wait_loadcnt 0x9
    ds_store_b128 v14, v[44:47]
    s_wait_loadcnt 0x8
    ds_store_b128 v84, v[48:51]
    s_wait_loadcnt 0x7
    ds_store_b128 v84, v[52:55] offset:4096
    s_wait_loadcnt 0x6
    ds_store_b128 v87, v[56:59]
    s_wait_loadcnt 0x5
    ds_store_b128 v88, v[60:63]
    s_wait_loadcnt 0x4
    ds_store_b128 v88, v[2:5] offset:4096
    s_wait_loadcnt 0x3
    ds_store_b128 v89, v[64:67]
    s_wait_loadcnt 0x2
    ds_store_b128 v12, v[68:71]
    s_wait_loadcnt 0x1
    ds_store_b128 v12, v[72:75] offset:4096
    s_wait_loadcnt 0x0
    ds_store_b128 v13, v[76:79]
    v_lshrrev_b32_e32 v10, 28, v15
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_add_nc_u32_e32 v32, v42, v10
    v_and_b32_e32 v33, -16, v32
    v_sub_nc_u32_e32 v80, v42, v33
    s_barrier_wait 1
    v_bfe_i32 v10, v80, 0, 8
    v_cmp_gt_i32_e32 vcc_lo, 0, v80
    v_lshrrev_b16 v10.l, 7, v10.l
    v_and_b16 v10.l, 0xff, v10.l
    v_lshrrev_b16 v10.h, 6, v10.l op_sel:[0,0,1]
    v_add_nc_u16 v43.l, v80.l, v10.h op_sel:[0,1,0]
    v_bfe_i32 v86, v43, 0, 8
    v_sub_nc_u32_e32 v43, v11, v85
    v_lshlrev_b32_e32 v85, 8, v42
    v_mov_b16_e32 v11.l, v86.l
    v_min_i32_e32 v86, 4, v43
    v_ashrrev_i16 v11.l, 2, v11.l
    v_lshl_add_u32 v2, v86, 5, v85
    v_bfe_i32 v3, v11, 0, 16
    v_or_b32_e32 v4, 25, v2
    v_add_nc_u32_e32 v5, 0x2019, v2
    v_add_nc_u32_e32 v6, 0x4019, v2
    v_add_nc_u32_e32 v7, 0x6019, v2
    v_add_nc_u32_e32 v2, 0x8019, v2
    global_load_b32 v44, v4, s[10:11] scale_offset
    global_load_b32 v45, v5, s[10:11] scale_offset
    global_load_b32 v46, v6, s[10:11] scale_offset
    global_load_b32 v47, v7, s[10:11] scale_offset
    global_load_b32 v48, v2, s[10:11] scale_offset
    v_lshlrev_b32_e32 v3, 2, v3
    v_lshrrev_b16 v2.l, 5, v10.l
    v_lshrrev_b32_e32 v5, 30, v15
    v_lshrrev_b32_e32 v6, 29, v15
    v_cmp_ne_u32_e64 s8, v80, v3
    v_add_nc_u16 v4.l, v80.l, v2.l
    v_add_nc_u32_e32 v5, v42, v5
    v_add_nc_u32_e32 v6, v42, v6
    s_and_b32 s8, vcc_lo, s8
    v_cndmask_b32_e64 v3, 0, 1, s8
    v_cmp_ne_u32_e64 s8, v42, v33
    v_and_b32_e32 v5, -4, v5
    v_and_b32_e32 v6, -8, v6
    v_sub_nc_u16 v2.l, v11.l, v3.l
    v_bfe_i32 v3, v4, 0, 8
    v_ashrrev_i32_e32 v4, 4, v32
    s_and_b32 s8, s9, s8
    v_sub_nc_u32_e32 v5, v42, v5
    v_lshrrev_b16 v2.h, 15, v2.l op_sel:[0,0,1]
    v_ashrrev_i16 v3.l, 3, v3.l
    v_subrev_co_ci_u32_e64 v4, null, 0, v4, s8
    v_sub_nc_u32_e32 v6, v42, v6
    v_add_nc_u16 v2.h, v2.l, v2.h op_sel:[0,1,1]
    v_bfe_i32 v3, v3, 0, 16
    v_lshlrev_b32_e32 v4, 4, v4
    v_min_i32_e32 v5, 1, v5
    v_min_i32_e32 v6, 4, v6
    v_and_b16 v2.h, 0xfe, v2.h op_sel:[0,1,1]
    v_lshlrev_b32_e32 v7, 3, v3
    v_mad_u32 v4, 0x280, v43, v4
    s_movk_i32 s9, 0x2810
    v_sub_nc_u16 v2.l, v2.l, v2.h op_sel:[0,1,0]
    v_cmp_ne_u32_e64 s8, v80, v7
    v_mad_u32 v5, v5, s9, 0x3000
    v_mad_u32 v6, v6, s9, 0xd040
    v_bfe_i32 v2, v2, 0, 8
    s_and_b32 vcc_lo, vcc_lo, s8
    s_mov_b32 s8, exec_lo
    v_subrev_co_ci_u32_e64 v3, null, 0, v3, vcc_lo
    v_mad_i32_i24 v2, 0x140, v2, v4
    v_mad_i32_i24 v3, 0x140, v3, v4
    v_lshl_add_u32 v49, v2, 1, v5
    v_lshl_add_u32 v74, v3, 1, v6
    ds_load_b128 v[10:13], v49
    ds_load_b128 v[14:17], v49 offset:16
    ds_load_b128 v[18:21], v74
    ds_load_b128 v[22:25], v74 offset:16
    s_wait_dscnt 0x0
    v_wmma_f32_16x16x32_bf16 v[2:9], v[10:17], v[18:25], 0
    ds_load_b128 v[22:25], v49 offset:80
    ds_load_b128 v[18:21], v49 offset:64
    ds_load_b128 v[30:33], v74 offset:80
    ds_load_b128 v[26:29], v74 offset:64
    s_wait_dscnt 0x0
    v_wmma_f32_16x16x32_bf16 v[10:17], v[18:25], v[26:33], 0
    ds_load_b128 v[30:33], v49 offset:144
    ds_load_b128 v[26:29], v49 offset:128
    ds_load_b128 v[54:57], v74 offset:144
    ds_load_b128 v[50:53], v74 offset:128
    s_wait_dscnt 0x0
    v_wmma_f32_16x16x32_bf16 v[18:25], v[26:33], v[50:57], 0
    ds_load_b128 v[54:57], v49 offset:208
    ds_load_b128 v[50:53], v49 offset:192
    ds_load_b128 v[62:65], v74 offset:208
    ds_load_b128 v[58:61], v74 offset:192
    s_wait_dscnt 0x0
    v_wmma_f32_16x16x32_bf16 v[26:33], v[50:57], v[58:65], 0
    ds_load_b128 v[54:57], v49 offset:272
    ds_load_b128 v[50:53], v49 offset:256
    ds_load_b128 v[62:65], v74 offset:272
    ds_load_b128 v[58:61], v74 offset:256
    s_wait_dscnt 0x0
    v_wmma_f32_16x16x32_bf16 v[2:9], v[50:57], v[58:65], v[2:9]
    ds_load_b128 v[54:57], v49 offset:336
    ds_load_b128 v[50:53], v49 offset:320
    ds_load_b128 v[62:65], v74 offset:336
    ds_load_b128 v[58:61], v74 offset:320
    s_wait_dscnt 0x0
    v_wmma_f32_16x16x32_bf16 v[10:17], v[50:57], v[58:65], v[10:17]
    ds_load_b128 v[54:57], v49 offset:400
    ds_load_b128 v[50:53], v49 offset:384
    ds_load_b128 v[62:65], v74 offset:400
    ds_load_b128 v[58:61], v74 offset:384
    s_wait_dscnt 0x0
    v_wmma_f32_16x16x32_bf16 v[18:25], v[50:57], v[58:65], v[18:25]
    ds_load_b128 v[54:57], v49 offset:528
    ds_load_b128 v[50:53], v49 offset:512
    ds_load_b128 v[62:65], v74 offset:528
    ds_load_b128 v[58:61], v74 offset:512
    s_wait_dscnt 0x0
    v_wmma_f32_16x16x32_bf16 v[2:9], v[50:57], v[58:65], v[2:9]
    ds_load_b128 v[54:57], v49 offset:592
    ds_load_b128 v[50:53], v49 offset:576
    ds_load_b128 v[62:65], v74 offset:592
    ds_load_b128 v[58:61], v74 offset:576
    ds_load_b128 v[70:73], v49 offset:464
    ds_load_b128 v[66:69], v49 offset:448
    s_wait_dscnt 0x2
    v_wmma_f32_16x16x32_bf16 v[10:17], v[50:57], v[58:65], v[10:17]
    ds_load_b128 v[54:57], v74 offset:464
    ds_load_b128 v[50:53], v74 offset:448
    v_nop
    v_nop
    v_nop
    v_nop
    v_pk_add_f32 v[4:5], v[6:7], v[14:15]
    s_wait_dscnt 0x0
    v_wmma_f32_16x16x32_bf16 v[26:33], v[66:73], v[50:57], v[26:33]
    v_pk_add_f32 v[4:5], v[22:23], v[4:5]
    v_nop
    v_nop
    v_nop
    v_pk_add_f32 v[4:5], v[30:31], v[4:5]
    v_mov_b32_dpp v4, v4 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v5, v5 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_cmpx_gt_i32_e32 5, v42
    s_cbranch_execz .L_0a258
    v_pk_add_f32 v[2:3], v[2:3], v[10:11]
    v_lshlrev_b32_e32 v6, 6, v43
    v_lshlrev_b32_e32 v7, 2, v42
    v_pk_add_f32 v[2:3], v[18:19], v[2:3]
    v_add3_u32 v8, 0x1000, v7, v6
    v_pk_add_f32 v[2:3], v[26:27], v[2:3]
    v_pk_add_f32 v[2:3], v[2:3], v[4:5]
    v_add3_u32 v4, v7, v6, 0x1000
    ds_store_b32 v8, v2
    ds_store_b32 v4, v3 offset:32
.L_0a258:
    s_or_b32 exec_lo, exec_lo, s8
    s_mov_b32 s8, exec_lo
    v_cmpx_gt_i32_e32 5, v43
    s_cbranch_execz .L_0a2f4
    s_wait_loadcnt 0x4
    v_add_f32_e32 v2, 0, v44
    v_cmp_eq_u32_e32 vcc_lo, 0, v42
    s_wait_loadcnt 0x3
    v_add_f32_e32 v2, v2, v45
    s_wait_loadcnt 0x2
    v_add_f32_e32 v2, v2, v46
    s_wait_loadcnt 0x1
    v_add_f32_e32 v2, v2, v47
    s_wait_loadcnt 0x0
    v_add_f32_e32 v2, v2, v48
    v_permlanex16_b32 v3, v2, vcc_hi, 0xfedcba98
    v_add_f32_e32 v2, v2, v3
    v_add_f32_dpp v2, v2, v2 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v2, v2, v2 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v2, v2, v2 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v3, v2 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_0a2f4
    v_add_f32_e32 v2, v2, v3
    v_lshl_add_u32 v3, v43, 2, 0
    v_mul_f32_e32 v2, 0x394ccccd, v2
    v_add_f32_e32 v2, 0x1e3ce508, v2
    v_rsq_f32_e32 v2, v2
    ds_store_b32 v3, v2 offset:6144
.L_0a2f4:
    s_or_b32 exec_lo, exec_lo, s8
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_mov_b32 s18, 0
    s_mov_b32 s8, exec_lo
    s_barrier_wait 1
    v_cmpx_gt_i32_e32 10, v34
    s_xor_b32 s8, exec_lo, s8
    s_cbranch_execz .L_0a42c
    v_lshrrev_b32_e32 v2, 31, v34
    s_mov_b32 s18, exec_lo
    v_add_nc_u32_e32 v2, v34, v2
    v_and_b32_e32 v3, -2, v2
    v_ashrrev_i32_e32 v2, 1, v2
    v_cmp_ne_u32_e32 vcc_lo, v34, v3
    v_sub_nc_u32_e32 v8, v34, v3
    s_and_b32 s7, s7, vcc_lo
    v_cndmask_b32_e64 v4, 0, 1, s7
    s_mov_b32 s7, 0x3fb8aa3b
    v_sub_nc_u32_e32 v9, v2, v4
    v_lshlrev_b32_e32 v2, 5, v8
    v_lshlrev_b32_e32 v10, 2, v9
    v_add3_u32 v2, v2, v10, 0
    v_add_nc_u32_e32 v11, 0x1000, v2
    ds_load_2addr_b32 v[2:3], v11 offset1:16
    ds_load_2addr_b32 v[4:5], v11 offset0:32 offset1:48
    ds_load_2addr_b32 v[6:7], v11 offset0:64 offset1:80
    s_wait_dscnt 0x2
    v_add_f32_e32 v2, 0, v2
    v_add_f32_e32 v2, v2, v3
    s_wait_dscnt 0x1
    v_add_f32_e32 v4, v2, v4
    ds_load_2addr_b32 v[2:3], v11 offset0:96 offset1:112
    v_add_f32_e32 v4, v4, v5
    v_add_nc_u32_e32 v5, 0, v10
    s_wait_dscnt 0x1
    v_add_f32_e32 v4, v4, v6
    ds_load_b32 v5, v5 offset:6144
    v_lshlrev_b32_e32 v6, 7, v9
    v_add_f32_e32 v4, v4, v7
    s_wait_dscnt 0x1
    v_add_f32_e32 v2, v4, v2
    v_add_f32_e32 v2, v2, v3
    s_wait_dscnt 0x0
    v_fma_mixlo_bf16 v3, v2, v5, neg(0)
    v_mul_f32_e32 v2, v2, v5
    v_fma_mix_f32_bf16 v4, v3, s7, neg(0) op_sel_hi:[1,0,0]
    v_lshlrev_b32_e32 v3, 16, v3
    v_cmp_lt_f32_e32 vcc_lo, 0x41a08000, v2
    s_or_b32 s7, s17, 0x80000001
    v_exp_f32_e32 v4, v4
    v_nop
    v_add_f32_e32 v4, 1.0, v4
    v_log_f32_e32 v4, v4
    v_nop
    v_mul_f32_e32 v5, 0x3f317218, v4
    v_add3_u32 v4, v8, s20, v6
    v_cndmask_b32_e32 v2, v5, v3, vcc_lo
    v_ashrrev_i32_e32 v5, 31, v4
    v_mov_b32_e32 v3, s7
    v_sqrt_f32_e32 v2, v2
    v_lshl_add_u64 v[4:5], v[4:5], 3, s[82:83]

// ==== attention: output product B ====
.L_0a42c:
    s_or_b32 exec_lo, exec_lo, s8
    s_and_b32 vcc_lo, exec_lo, s13
    s_cbranch_vccnz .L_09064
    s_branch .L_0a9dc
.L_0a43c:
    s_or_b32 exec_lo, exec_lo, s22
    v_mov_b32_e32 v3, v10
    s_and_b32 s7, s31, s30
    s_and_b32 s7, s7, exec_lo
.L_0a44c:
    s_or_b32 exec_lo, exec_lo, s23
    s_and_saveexec_b32 s8, s7
    s_cbranch_execnz .L_17400
.L_0a458:
    s_or_b32 exec_lo, exec_lo, s8
    s_mov_b32 s7, exec_lo
    v_cmpx_gt_i32_e32 0x50, v35
    s_cbranch_execz .L_0a4fc
    v_ashrrev_i32_e32 v5, 31, v35
    v_lshlrev_b32_e32 v38, 16, v38
    v_lshlrev_b32_e32 v10, 16, v6
    v_and_b32_e32 v11, 0xffff0000, v6
    v_lshlrev_b32_e32 v6, 16, v3
    v_lshrrev_b32_e32 v5, 28, v5
    v_and_b32_e32 v7, 0xffff0000, v3
    v_lshlrev_b32_e32 v22, 16, v2
    v_pk_add_f32 v[10:11], v[38:39], v[10:11]
    v_and_b32_e32 v23, 0xffff0000, v2
    v_add_nc_u32_e32 v5, v35, v5
    v_pk_add_f32 v[2:3], v[10:11], v[6:7]

// ==== sum over the ranks behind the attention (1/2) ====
    v_and_b32_e32 v9, -16, v5
    v_lshrrev_b32_e32 v5, 4, v5
    v_pk_add_f32 v[2:3], v[2:3], v[22:23]
    v_cmp_ne_u32_e32 vcc_lo, v35, v9
    v_sub_nc_u32_e32 v6, v35, v9
    v_cvt_pk_bf16_f32 v2, v2, v3
    s_and_b32 s6, s6, vcc_lo
    v_lshlrev_b32_e32 v6, 2, v6
    v_cndmask_b32_e64 v13, 0, 1, s6
    v_sub_nc_u32_e32 v5, v5, v13
    v_lshlrev_b32_e32 v5, 6, v5
    v_add3_u32 v3, 0x2c00, v6, v5
    ds_store_b32 v3, v2
.L_0a4fc:
    s_or_b32 exec_lo, exec_lo, s7
    v_cmp_gt_i32_e32 vcc_lo, 0x50, v40
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_0a594
    v_ashrrev_i32_e32 v2, 31, v40
    v_lshlrev_b32_e32 v36, 16, v36
    v_and_b32_e32 v3, 0xffff0000, v8
    v_lshlrev_b32_e32 v6, 16, v12
    v_and_b32_e32 v7, 0xffff0000, v12
    v_lshrrev_b32_e32 v5, 28, v2
    v_lshlrev_b32_e32 v2, 16, v8
    v_lshlrev_b32_e32 v8, 16, v4
    v_and_b32_e32 v9, 0xffff0000, v4
    v_add_nc_u32_e32 v5, v40, v5
    v_pk_add_f32 v[2:3], v[36:37], v[2:3]
    v_and_b32_e32 v10, 0x3ffffff0, v5
    v_pk_add_f32 v[2:3], v[2:3], v[6:7]
    v_lshrrev_b32_e32 v4, 4, v5
    v_sub_nc_u32_e32 v5, v40, v10
    v_pk_add_f32 v[2:3], v[2:3], v[8:9]
    v_add_lshl_u32 v4, v4, v41, 6
    v_lshlrev_b32_e32 v5, 2, v5
    v_cvt_pk_bf16_f32 v2, v2, v3
    v_add3_u32 v3, 0x2c00, v5, v4
    ds_store_b32 v3, v2
.L_0a594:
    s_or_b32 exec_lo, exec_lo, s20
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_ashrrev_i32_e32 v15, 31, v14
    v_ashrrev_i32_e32 v19, 31, v18
    v_ashrrev_i32_e32 v21, 31, v20
    v_ashrrev_i32_e32 v17, 31, v16
    s_mov_b32 s6, exec_lo
    v_lshlrev_b64_e32 v[4:5], 1, v[14:15]
    v_lshlrev_b64_e32 v[6:7], 1, v[18:19]
    v_lshlrev_b64_e32 v[2:3], 1, v[20:21]
    v_lshlrev_b64_e32 v[8:9], 1, v[16:17]
    s_barrier_wait 1
    v_cmpx_gt_i32_e32 0xa0, v34
    s_cbranch_execz .L_0a780
    v_lshlrev_b32_e32 v10, 6, v44
    v_lshlrev_b32_e32 v11, 1, v43
    s_load_b64 s[8:9], s[36:37], 0x60 nv
    v_lshl_add_u32 v17, v34, 3, 0
    v_mad_u32 v14, 0xffffc400, v44, v14
    v_add3_u32 v10, 0x2c00, v11, v10
    ds_load_u16 v10, v10
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[4:5], s[8:9], v[4:5]
    v_add_nc_u64_e32 v[6:7], s[8:9], v[6:7]
    v_add_nc_u64_e32 v[2:3], s[8:9], v[2:3]
    v_add_nc_u64_e32 v[8:9], s[8:9], v[8:9]
    s_wait_loadcnt_dscnt 0x1400
    v_fma_mix_f32_bf16 v11, v10, v67, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v12, v10, v65, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v13, v10, v63, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v10, v10, v58, neg(0) op_sel_hi:[1,0,0]
    s_wait_loadcnt 0xb
    v_fma_mix_f32_bf16 v11, v70, v57, v11 op_sel_hi:[0,1,0]
    v_fma_mix_f32_bf16 v12, v68, v57, v12 op_sel_hi:[0,1,0]
    v_fma_mix_f32_bf16 v13, v66, v57, v13 op_sel_hi:[0,1,0]
    v_fma_mix_f32_bf16 v10, v52, v57, v10 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0xa
    v_fma_mix_f32_bf16 v11, v71, v55, v11 op_sel_hi:[0,1,0]
    v_fma_mix_f32_bf16 v12, v69, v55, v12 op_sel_hi:[0,1,0]
    v_fma_mix_f32_bf16 v13, v54, v55, v13 op_sel_hi:[0,1,0]
    v_fma_mix_f32_bf16 v10, v53, v55, v10 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x7
    v_fma_mix_f32_bf16 v11, v72, v51, v11 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x6
    v_fma_mix_f32_bf16 v12, v61, v51, v12 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x5
    v_fma_mix_f32_bf16 v13, v59, v51, v13 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x4
    v_fma_mix_f32_bf16 v10, v56, v51, v10 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x3
    v_fma_mixlo_bf16 v11, v64, v49, v11 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x2
    v_fma_mixlo_bf16 v12, v62, v49, v12 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x1
    v_fma_mixlo_bf16 v13, v60, v49, v13 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x0
    v_fma_mixlo_bf16 v10, v50, v49, v10 op_sel_hi:[0,1,0]
    v_fma_mix_f32_bf16 v15, v11, v48, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v16, v11, v11, 0 op_sel_hi:[1,1,0]
    global_store_b16 v[4:5], v11, off scope:SCOPE_DEV
    v_add_nc_u32_e32 v11, 0x2000, v17
    v_fma_mix_f32_bf16 v15, v47, v12, v15 op_sel_hi:[0,1,0]
    v_fma_mix_f32_bf16 v16, v12, v12, v16 op_sel_hi:[1,1,0]
    v_fma_mix_f32_bf16 v15, v46, v13, v15 op_sel_hi:[0,1,0]
    v_fma_mix_f32_bf16 v16, v13, v13, v16 op_sel_hi:[1,1,0]
    v_fma_mixlo_bf16 v15, v45, v10, v15 op_sel_hi:[0,1,0]
    v_fma_mix_f32_bf16 v4, v10, v10, v16 op_sel_hi:[1,1,0]
    global_store_b16 v[6:7], v12, off scope:SCOPE_DEV
    global_store_b16 v[2:3], v13, off scope:SCOPE_DEV
    global_store_b16 v[8:9], v10, off scope:SCOPE_DEV
    global_store_b16 v14, v15, s[84:85] scale_offset scope:SCOPE_DEV
    v_fma_mix_f32_bf16 v5, v15, v15, neg(0) op_sel_hi:[1,1,0]
    ds_store_2addr_b32 v11, v4, v5 offset1:1
.L_0a780:
    s_or_b32 exec_lo, exec_lo, s6
    v_cmp_gt_i32_e32 vcc_lo, 5, v42
    v_cmp_eq_u32_e64 s6, 0, v43
    s_wait_dscnt 0x0
    s_and_b32 s7, s6, vcc_lo
    s_and_saveexec_b32 s6, s7
    s_cbranch_execz .L_0a9a4
    v_lshl_add_u32 v35, v42, 8, 0
    s_add_nc_u64 s[8:9], s[82:83], 0x10000
    ds_load_b128 v[2:5], v35 offset:8192
    ds_load_b128 v[6:9], v35 offset:8208
    ds_load_b128 v[10:13], v35 offset:8224
    ds_load_b128 v[14:17], v35 offset:8240
    ds_load_b128 v[18:21], v35 offset:8256
    ds_load_b128 v[22:25], v35 offset:8272
    ds_load_b128 v[26:29], v35 offset:8288
    ds_load_b128 v[30:33], v35 offset:8304
    ds_load_b128 v[36:39], v35 offset:8320
    s_wait_loadcnt 0x18
    ds_load_b128 v[44:47], v35 offset:8336
    s_wait_loadcnt 0x0
    ds_load_b128 v[48:51], v35 offset:8352
    ds_load_b128 v[52:55], v35 offset:8368
    ds_load_b128 v[56:59], v35 offset:8384
    ds_load_b128 v[60:63], v35 offset:8400
    ds_load_b128 v[64:67], v35 offset:8416
    ds_load_b128 v[68:71], v35 offset:8432
    s_wait_dscnt 0xf
    v_pk_add_f32 v[2:3], v[2:3], 0 op_sel_hi:[1,0]
    s_lshl_b32 s7, s78, 8
    v_pk_add_f32 v[2:3], v[4:5], v[2:3]
    v_lshl_add_u32 v4, v42, 5, s7
    s_wait_dscnt 0xe
    v_pk_add_f32 v[2:3], v[6:7], v[2:3]

// ==== router ====
    v_or_b32_e32 v4, 24, v4
    v_pk_add_f32 v[2:3], v[8:9], v[2:3]
    s_wait_dscnt 0xd
    v_pk_add_f32 v[2:3], v[10:11], v[2:3]
    v_pk_add_f32 v[2:3], v[12:13], v[2:3]
    s_wait_dscnt 0xc
    v_pk_add_f32 v[2:3], v[14:15], v[2:3]
    v_pk_add_f32 v[2:3], v[16:17], v[2:3]
    s_wait_dscnt 0xb
    v_pk_add_f32 v[2:3], v[18:19], v[2:3]
    v_pk_add_f32 v[2:3], v[20:21], v[2:3]
    s_wait_dscnt 0xa
    v_pk_add_f32 v[2:3], v[22:23], v[2:3]
    v_pk_add_f32 v[2:3], v[24:25], v[2:3]
    s_wait_dscnt 0x9
    v_pk_add_f32 v[2:3], v[26:27], v[2:3]
    v_pk_add_f32 v[2:3], v[28:29], v[2:3]
    s_wait_dscnt 0x8
    v_pk_add_f32 v[2:3], v[30:31], v[2:3]
    v_pk_add_f32 v[2:3], v[32:33], v[2:3]
    s_wait_dscnt 0x7
    v_pk_add_f32 v[2:3], v[36:37], v[2:3]
    v_pk_add_f32 v[2:3], v[38:39], v[2:3]
    s_wait_dscnt 0x6
    v_pk_add_f32 v[2:3], v[44:45], v[2:3]
    v_pk_add_f32 v[2:3], v[46:47], v[2:3]
    s_wait_dscnt 0x5
    v_pk_add_f32 v[2:3], v[48:49], v[2:3]
    v_pk_add_f32 v[2:3], v[50:51], v[2:3]
    s_wait_dscnt 0x4
    v_pk_add_f32 v[2:3], v[52:53], v[2:3]
    v_pk_add_f32 v[2:3], v[54:55], v[2:3]
    s_wait_dscnt 0x3
    v_pk_add_f32 v[2:3], v[56:57], v[2:3]
    v_pk_add_f32 v[2:3], v[58:59], v[2:3]
    s_wait_dscnt 0x2
    v_pk_add_f32 v[2:3], v[60:61], v[2:3]
    v_pk_add_f32 v[2:3], v[62:63], v[2:3]
    s_wait_dscnt 0x1
    v_pk_add_f32 v[2:3], v[64:65], v[2:3]
    v_pk_add_f32 v[2:3], v[66:67], v[2:3]
    s_wait_dscnt 0x0
    v_pk_add_f32 v[2:3], v[68:69], v[2:3]
    v_pk_add_f32 v[2:3], v[70:71], v[2:3]
    s_clause 0x1
    global_store_b32 v4, v2, s[8:9] scale_offset scope:SCOPE_DEV
    global_store_b32 v4, v3, s[8:9] offset:4 scale_offset scope:SCOPE_DEV
.L_0a9a4:
    s_or_b32 exec_lo, exec_lo, s6
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_mov_b32 s8, exec_lo
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 0, v34
    s_lshl_b64 s[6:7], s[78:79], 3
    s_mov_b32 s86, s41
    s_add_nc_u64 s[6:7], s[88:89], s[6:7]
    s_or_b32 s18, s18, exec_lo
    s_or_b32 exec_lo, exec_lo, s8
    v_mov_b64_e32 v[2:3], s[86:87]
    v_mov_b64_e32 v[4:5], s[6:7]
.L_0a9dc:
    s_and_saveexec_b32 s6, s18
    s_cbranch_execz .L_0a9f0
    global_store_b64 v[4:5], v[2:3], off scope:SCOPE_SYS
.L_0a9f0:
    s_or_b32 exec_lo, exec_lo, s6
    s_add_co_i32 s6, s78, 0xffffff60
    s_cmp_lt_i32 s78, 0x90
    s_mul_i32 s8, s78, 0xcccccccd
    s_cselect_b32 s7, -1, 0
    s_add_co_i32 s8, s8, 0x19999998
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_mov_b32 s9, s8
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_lshr_b64 s[8:9], s[8:9], 3
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_cmp_gt_u32 s8, 0x6666666
    s_prefetch_inst_pc_rel 0x3000, null, 31
    s_cselect_b32 s8, -1, 0
    s_cmp_lg_u32 s78, 0x7c
    s_prefetch_inst_pc_rel 0x4000, null, 31
    s_cselect_b32 s23, -1, 0
    s_prefetch_inst_pc_rel 0x5000, null, 31
    s_and_b32 s8, s8, s23
    s_prefetch_inst_pc_rel 0x6000, null, 31
    s_and_b32 s8, s8, s7
    s_cmp_lt_u32 s6, 21
    s_cselect_b32 s20, -1, 0
    s_or_b32 s9, s20, s8
    s_and_b32 vcc_lo, exec_lo, s9
    s_mov_b32 s9, -1
    s_cbranch_vccnz .L_0aa9c
    s_add_nc_u64 s[90:91], s[82:83], 0x10000
    s_mov_b32 s9, 0
.L_0aa9c:
    s_and_b32 s9, s9, exec_lo
    s_cselect_b32 s9, 1, 0
    s_cmp_lg_u32 s9, 1
    s_cbranch_scc1 .L_0b5d8
    s_mov_b32 s9, exec_lo
    v_mov_b32_e32 v2, v0
    v_cmpx_gt_i32_e32 32, v2
    s_cbranch_execz .L_0aacc
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
.L_0aacc:
    s_or_b32 exec_lo, exec_lo, s9
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_mov_b32 s10, exec_lo
    s_barrier_wait 1
    v_cmpx_gt_i32_e32 0x60, v2
    s_cbranch_execz .L_0b570
    v_ashrrev_i32_e32 v3, 31, v2
    s_sub_co_i32 s9, s78, 20
    s_cmp_lt_i32 s6, 20
    s_mul_i32 s11, s6, 40
    s_cselect_b32 s9, s9, 0x7c
    v_lshrrev_b32_e32 v3, 30, v3
    s_cmp_lt_i32 s6, 4
    v_cmp_gt_i32_e32 vcc_lo, 0, v2
    s_cselect_b32 s6, s11, s9
    s_and_b32 s8, s8, exec_lo
    v_add_nc_u32_e32 v5, v2, v3
    s_cselect_b32 s11, s78, s6
    s_load_b64 s[8:9], s[36:37], 0x60 nv
    s_lshl_b32 s12, s11, 5
    s_load_b128 s[24:27], s[80:81], 0x410 nv
    v_and_b32_e32 v10, -4, v5
    v_ashrrev_i32_e32 v5, 2, v5
    v_sub_nc_u32_e32 v3, v2, v10
    v_cmp_ne_u32_e64 s6, v2, v10
    v_mad_u32 v4, 0x1400, v3, s12
    s_and_b32 vcc_lo, vcc_lo, s6
    v_subrev_co_ci_u32_e64 v116, null, 0, v5, vcc_lo
    v_cmp_eq_u32_e32 vcc_lo, 0, v3
    v_lshl_add_u32 v5, v116, 2, v3
    v_add_nc_u32_e32 v6, 0x5000, v4
    v_add_nc_u32_e32 v8, 0xa000, v4
    v_add_nc_u32_e32 v10, 0xf000, v4
    v_add_nc_u32_e32 v12, 0x14000, v4
    v_ashrrev_i32_e32 v7, 31, v6
    v_ashrrev_i32_e32 v9, 31, v8
    v_ashrrev_i32_e32 v11, 31, v10
    v_ashrrev_i32_e32 v13, 31, v12
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[6:7], v[6:7], 1, s[8:9]
    v_lshl_add_u64 v[8:9], v[8:9], 1, s[8:9]
    global_load_b128 v[108:111], v[6:7], off
    global_load_b128 v[112:115], v[8:9], off
    global_load_b128 v[92:95], v[6:7], off offset:16
    global_load_b128 v[104:107], v[8:9], off offset:16
    global_load_b128 v[84:87], v[6:7], off offset:32
    global_load_b128 v[88:91], v[8:9], off offset:32
    global_load_b128 v[96:99], v[6:7], off offset:48
    global_load_b128 v[100:103], v[8:9], off offset:48
    v_lshl_add_u64 v[6:7], v[10:11], 1, s[8:9]
    v_mad_u32 v10, 0x1400, v5, s12
    v_lshl_add_u64 v[8:9], v[12:13], 1, s[8:9]
    global_load_b128 v[76:79], v[6:7], off
    global_load_b128 v[80:83], v[8:9], off
    s_wait_loadcnt 0x18
    global_load_b128 v[68:71], v[6:7], off offset:16
    s_wait_loadcnt 0x12
    global_load_b128 v[72:75], v[8:9], off offset:16
    v_ashrrev_i32_e32 v5, 31, v4
    v_ashrrev_i32_e32 v11, 31, v10
    v_lshl_add_u64 v[4:5], v[4:5], 1, s[8:9]
    v_lshlrev_b64_e32 v[10:11], 1, v[10:11]
    v_add_nc_u64_e32 v[16:17], s[24:25], v[10:11]
    v_add_nc_u64_e32 v[20:21], s[26:27], v[10:11]
    s_wait_loadcnt 0xd
    global_load_b128 v[60:63], v[16:17], off
    global_load_b128 v[64:67], v[20:21], off
    global_load_b128 v[44:47], v[6:7], off offset:32
    global_load_b128 v[40:43], v[8:9], off offset:32
    global_load_b128 v[56:59], v[4:5], off
    s_wait_loadcnt 0x11
    global_load_b128 v[48:51], v[16:17], off offset:16
    global_load_b128 v[52:55], v[20:21], off offset:16
    global_load_b128 v[36:39], v[4:5], off offset:16
    global_load_b128 v[28:31], v[16:17], off offset:32
    global_load_b128 v[32:35], v[20:21], off offset:32
    global_load_b128 v[12:15], v[6:7], off offset:48
    global_load_b128 v[8:11], v[8:9], off offset:48
    global_load_b128 v[24:27], v[4:5], off offset:32
    global_load_b128 v[16:19], v[16:17], off offset:48
    global_load_b128 v[20:23], v[20:21], off offset:48
    global_load_b128 v[4:7], v[4:5], off offset:48
    s_wait_loadcnt 0x1b
    v_lshlrev_b32_e32 v119, 16, v108
    s_wait_loadcnt 0x1a
    v_lshlrev_b32_e32 v118, 16, v112
    v_and_b32_e32 v120, 0xffff0000, v112
    v_lshlrev_b32_e32 v123, 16, v109
    v_and_b32_e32 v125, 0xffff0000, v109
    v_lshlrev_b32_e32 v112, 16, v114
    v_and_b32_e32 v126, 0xffff0000, v114
    s_wait_loadcnt 0x18
    v_lshlrev_b32_e32 v114, 16, v104
    v_and_b32_e32 v130, 0xffff0000, v104
    v_lshlrev_b32_e32 v133, 16, v93
    v_lshlrev_b32_e32 v132, 16, v105
    v_and_b32_e32 v135, 0xffff0000, v93
    v_and_b32_e32 v134, 0xffff0000, v105
    v_lshlrev_b32_e32 v136, 16, v106
    v_and_b32_e32 v138, 0xffff0000, v106
    v_lshlrev_b32_e32 v141, 16, v95
    v_lshlrev_b32_e32 v140, 16, v107
    v_and_b32_e32 v143, 0xffff0000, v95
    v_and_b32_e32 v142, 0xffff0000, v107
    s_wait_loadcnt 0x17
    v_lshlrev_b32_e32 v145, 16, v84
    v_and_b32_e32 v147, 0xffff0000, v84
    v_lshlrev_b32_e32 v149, 16, v85
    v_and_b32_e32 v151, 0xffff0000, v85
    v_lshlrev_b32_e32 v153, 16, v86
    v_and_b32_e32 v155, 0xffff0000, v86
    v_lshlrev_b32_e32 v157, 16, v87
    v_and_b32_e32 v109, 0xffff0000, v87
    s_wait_loadcnt 0x15
    v_lshlrev_b32_e32 v107, 16, v96
    s_wait_loadcnt 0x14
    v_lshlrev_b32_e32 v106, 16, v100
    v_and_b32_e32 v105, 0xffff0000, v96
    v_and_b32_e32 v104, 0xffff0000, v100
    v_lshlrev_b32_e32 v95, 16, v97
    v_and_b32_e32 v93, 0xffff0000, v97
    v_lshlrev_b32_e32 v87, 16, v99
    v_lshlrev_b32_e32 v86, 16, v103
    v_and_b32_e32 v85, 0xffff0000, v99
    v_and_b32_e32 v84, 0xffff0000, v103
    s_wait_loadcnt 0x13
    v_lshlrev_b32_e32 v97, 16, v76
    s_wait_loadcnt 0x12
    v_lshlrev_b32_e32 v96, 16, v80
    v_and_b32_e32 v99, 0xffff0000, v76
    v_lshlrev_b32_e32 v100, 16, v81
    v_and_b32_e32 v76, 0xffff0000, v81
    v_lshlrev_b32_e32 v81, 16, v78
    v_and_b32_e32 v103, 0xffff0000, v78
    v_lshlrev_b32_e32 v158, 16, v83
    v_and_b32_e32 v78, 0xffff0000, v83
    s_wait_loadcnt 0x11
    v_lshlrev_b32_e32 v83, 16, v68
    v_and_b32_e32 v161, 0xffff0000, v68
    s_wait_loadcnt 0x10
    v_lshlrev_b32_e32 v162, 16, v73
    v_and_b32_e32 v68, 0xffff0000, v73
    v_lshlrev_b32_e32 v73, 16, v70
    v_and_b32_e32 v165, 0xffff0000, v70
    s_wait_loadcnt 0xe
    v_fma_mix_f32_bf16 v70, v60, 1.0, v64 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_and_b32_e32 v121, 0xffff0000, v108
    v_lshlrev_b32_e32 v148, 16, v89
    v_and_b32_e32 v150, 0xffff0000, v89
    v_lshlrev_b32_e32 v156, 16, v91
    v_and_b32_e32 v108, 0xffff0000, v91
    v_lshlrev_b32_e32 v91, 16, v98
    v_and_b32_e32 v89, 0xffff0000, v98
    v_and_b32_e32 v98, 0xffff0000, v80
    v_fma_mix_f32_bf16 v60, v64, 1.0, v60 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_pk_fma_f32 v[118:119], v[70:71], v[118:119], 0 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[96:97], v[70:71], v[96:97], 0 op_sel_hi:[0,1,0]
    v_lshlrev_b32_e32 v122, 16, v113
    v_and_b32_e32 v124, 0xffff0000, v113
    v_lshlrev_b32_e32 v113, 16, v110
    v_and_b32_e32 v127, 0xffff0000, v110
    v_lshlrev_b32_e32 v128, 16, v115
    v_and_b32_e32 v110, 0xffff0000, v115
    v_lshlrev_b32_e32 v115, 16, v92
    v_and_b32_e32 v131, 0xffff0000, v92
    v_lshlrev_b32_e32 v137, 16, v94
    v_and_b32_e32 v139, 0xffff0000, v94
    v_lshlrev_b32_e32 v94, 16, v101
    v_and_b32_e32 v92, 0xffff0000, v101
    v_lshlrev_b32_e32 v101, 16, v77
    v_lshlrev_b32_e32 v167, 16, v71
    v_and_b32_e32 v169, 0xffff0000, v71
    v_fma_mix_f32_bf16 v64, v65, 1.0, v61 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    s_wait_loadcnt 0xb
    v_fma_mix_f32_bf16 v117, v70, v56, 0 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[70:71], v[60:61], v[120:121], v[118:119] op_sel_hi:[0,1,1]
    v_pk_fma_f32 v[96:97], v[60:61], v[98:99], v[96:97] op_sel_hi:[0,1,1]
    v_and_b32_e32 v77, 0xffff0000, v77
    v_lshlrev_b32_e32 v166, 16, v75
    v_and_b32_e32 v168, 0xffff0000, v75
    v_lshlrev_b32_e32 v75, 16, v44
    v_and_b32_e32 v119, 0xffff0000, v44
    v_fma_mix_f32_bf16 v44, v65, 1.0, v61 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v56, v60, v56, v117 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[60:61], v[64:65], v[122:123], v[70:71] op_sel_hi:[0,1,1]
    v_pk_fma_f32 v[70:71], v[64:65], v[100:101], v[96:97] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v144, 16, v88
    v_and_b32_e32 v146, 0xffff0000, v88
    v_lshlrev_b32_e32 v152, 16, v90
    v_and_b32_e32 v154, 0xffff0000, v90
    v_lshlrev_b32_e32 v90, 16, v102
    v_and_b32_e32 v88, 0xffff0000, v102
    v_lshlrev_b32_e32 v80, 16, v82
    v_and_b32_e32 v102, 0xffff0000, v82
    v_lshlrev_b32_e32 v82, 16, v72
    v_and_b32_e32 v160, 0xffff0000, v72
    v_lshlrev_b32_e32 v72, 16, v74
    v_and_b32_e32 v164, 0xffff0000, v74
    v_lshlrev_b32_e32 v74, 16, v40
    v_and_b32_e32 v118, 0xffff0000, v40
    v_fma_mix_f32_bf16 v40, v62, 1.0, v66 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v64, v64, v57, v56 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[60:61], v[44:45], v[124:125], v[60:61] op_sel_hi:[0,1,1]
    v_pk_fma_f32 v[70:71], v[44:45], v[76:77], v[70:71] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v56, v66, 1.0, v62 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_lshlrev_b32_e32 v129, 16, v111
    v_fma_mix_f32_bf16 v57, v44, v57, v64 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[60:61], v[40:41], v[112:113], v[60:61] op_sel_hi:[0,1,1]
    v_pk_fma_f32 v[70:71], v[40:41], v[80:81], v[70:71] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v159, 16, v79
    v_fma_mix_f32_bf16 v44, v67, 1.0, v63 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v62, v40, v58, v57 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[60:61], v[56:57], v[126:127], v[60:61] op_sel_hi:[0,1,1]
    v_and_b32_e32 v57, 0xffff0000, v45
    v_pk_fma_f32 v[70:71], v[56:57], v[102:103], v[70:71] op_sel_hi:[0,1,1]
    v_and_b32_e32 v111, 0xffff0000, v111
    v_and_b32_e32 v79, 0xffff0000, v79
    v_lshlrev_b32_e32 v65, 16, v45
    v_fma_mix_f32_bf16 v40, v67, 1.0, v63 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v45, v56, v58, v62 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[60:61], v[44:45], v[128:129], v[60:61] op_sel_hi:[0,1,1]
    v_pk_fma_f32 v[62:63], v[44:45], v[158:159], v[70:71] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v64, 16, v41
    v_and_b32_e32 v56, 0xffff0000, v41
    s_wait_loadcnt 0x9
    v_fma_mix_f32_bf16 v58, v48, 1.0, v52 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v66, v44, v59, v45 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[44:45], v[40:41], v[110:111], v[60:61] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v41, 16, v46
    v_pk_fma_f32 v[60:61], v[40:41], v[78:79], v[62:63] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v48, v52, 1.0, v48 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v59, v40, v59, v66 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[44:45], v[58:59], v[114:115], v[44:45] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v163, 16, v69
    v_pk_fma_f32 v[60:61], v[58:59], v[82:83], v[60:61] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v52, v53, 1.0, v49 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    s_wait_loadcnt 0x8
    v_fma_mix_f32_bf16 v58, v58, v36, v59 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[44:45], v[48:49], v[130:131], v[44:45] op_sel_hi:[0,1,1]
    v_and_b32_e32 v69, 0xffff0000, v69
    v_pk_fma_f32 v[60:61], v[48:49], v[160:161], v[60:61] op_sel_hi:[0,1,1]
    v_and_b32_e32 v59, 0xffff0000, v46
    v_fma_mix_f32_bf16 v46, v53, 1.0, v49 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v53, v48, v36, v58 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[44:45], v[52:53], v[132:133], v[44:45] op_sel_hi:[0,1,1]
    v_pk_fma_f32 v[48:49], v[52:53], v[162:163], v[60:61] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v36, v50, 1.0, v54 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_lshlrev_b32_e32 v40, 16, v42
    v_fma_mix_f32_bf16 v52, v52, v37, v53 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[44:45], v[46:47], v[134:135], v[44:45] op_sel_hi:[0,1,1]
    v_pk_fma_f32 v[48:49], v[46:47], v[68:69], v[48:49] op_sel_hi:[0,1,1]
    v_and_b32_e32 v58, 0xffff0000, v42
    v_fma_mix_f32_bf16 v42, v54, 1.0, v50 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v37, v46, v37, v52 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[44:45], v[36:37], v[136:137], v[44:45] op_sel_hi:[0,1,1]
    v_pk_fma_f32 v[48:49], v[36:37], v[72:73], v[48:49] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v46, v55, 1.0, v51 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_lshlrev_b32_e32 v53, 16, v47
    v_fma_mix_f32_bf16 v54, v36, v38, v37 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[36:37], v[42:43], v[138:139], v[44:45] op_sel_hi:[0,1,1]
    v_pk_fma_f32 v[48:49], v[42:43], v[164:165], v[48:49] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v52, 16, v43
    v_and_b32_e32 v45, 0xffff0000, v47
    v_fma_mix_f32_bf16 v50, v55, 1.0, v51 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v47, v42, v38, v54 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[36:37], v[46:47], v[140:141], v[36:37] op_sel_hi:[0,1,1]
    v_and_b32_e32 v44, 0xffff0000, v43
    v_pk_fma_f32 v[42:43], v[46:47], v[166:167], v[48:49] op_sel_hi:[0,1,1]
    s_wait_loadcnt 0x6
    v_fma_mix_f32_bf16 v38, v28, 1.0, v32 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v46, v46, v39, v47 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[36:37], v[50:51], v[142:143], v[36:37] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v28, v32, 1.0, v28 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_pk_fma_f32 v[42:43], v[50:51], v[168:169], v[42:43] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v32, v33, 1.0, v29 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v39, v50, v39, v46 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[36:37], v[38:39], v[144:145], v[36:37] op_sel_hi:[0,1,1]
    s_wait_loadcnt 0x5
    v_lshlrev_b32_e32 v47, 16, v12
    v_pk_fma_f32 v[42:43], v[38:39], v[74:75], v[42:43] op_sel_hi:[0,1,1]
    s_wait_loadcnt 0x4
    v_lshlrev_b32_e32 v46, 16, v8
    s_wait_loadcnt 0x3
    v_fma_mix_f32_bf16 v38, v38, v24, v39 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[36:37], v[28:29], v[146:147], v[36:37] op_sel_hi:[0,1,1]
    v_and_b32_e32 v39, 0xffff0000, v12
    v_pk_fma_f32 v[42:43], v[28:29], v[118:119], v[42:43] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v12, v33, 1.0, v29 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v24, v28, v24, v38 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[28:29], v[32:33], v[148:149], v[36:37] op_sel_hi:[0,1,1]
    v_and_b32_e32 v38, 0xffff0000, v8
    v_pk_fma_f32 v[36:37], v[32:33], v[64:65], v[42:43] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v8, v30, 1.0, v34 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v32, v32, v25, v24 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[28:29], v[12:13], v[150:151], v[28:29] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v24, v34, 1.0, v30 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_pk_fma_f32 v[36:37], v[12:13], v[56:57], v[36:37] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v33, 16, v13
    v_fma_mix_f32_bf16 v25, v12, v25, v32 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[28:29], v[8:9], v[152:153], v[28:29] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v12, v35, 1.0, v31 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_pk_fma_f32 v[36:37], v[8:9], v[40:41], v[36:37] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v32, 16, v9
    v_fma_mix_f32_bf16 v30, v8, v26, v25 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[28:29], v[24:25], v[154:155], v[28:29] op_sel_hi:[0,1,1]
    v_and_b32_e32 v25, 0xffff0000, v13
    v_pk_fma_f32 v[36:37], v[24:25], v[58:59], v[36:37] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v8, v35, 1.0, v31 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v13, v24, v26, v30 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[28:29], v[12:13], v[156:157], v[28:29] op_sel_hi:[0,1,1]
    v_and_b32_e32 v24, 0xffff0000, v9
    v_pk_fma_f32 v[30:31], v[12:13], v[52:53], v[36:37] op_sel_hi:[0,1,1]
    s_wait_loadcnt 0x1
    v_fma_mix_f32_bf16 v26, v16, 1.0, v20 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v34, v12, v27, v13 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[12:13], v[8:9], v[108:109], v[28:29] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v9, 16, v14
    v_pk_fma_f32 v[28:29], v[8:9], v[44:45], v[30:31] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v16, v20, 1.0, v16 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v27, v8, v27, v34 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[12:13], v[26:27], v[106:107], v[12:13] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v20, v21, 1.0, v17 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_pk_fma_f32 v[28:29], v[26:27], v[46:47], v[28:29] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v8, 16, v10
    s_wait_loadcnt 0x0
    v_fma_mix_f32_bf16 v26, v26, v4, v27 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[12:13], v[16:17], v[104:105], v[12:13] op_sel_hi:[0,1,1]
    v_and_b32_e32 v27, 0xffff0000, v14
    v_pk_fma_f32 v[28:29], v[16:17], v[38:39], v[28:29] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v14, v21, 1.0, v17 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v21, v16, v4, v26 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[12:13], v[20:21], v[94:95], v[12:13] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v4, v18, 1.0, v22 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_pk_fma_f32 v[16:17], v[20:21], v[32:33], v[28:29] op_sel_hi:[0,1,1]
    v_and_b32_e32 v26, 0xffff0000, v10
    v_fma_mix_f32_bf16 v20, v20, v5, v21 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[12:13], v[14:15], v[92:93], v[12:13] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v10, v22, 1.0, v18 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_pk_fma_f32 v[16:17], v[14:15], v[24:25], v[16:17] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v21, 16, v15
    v_fma_mix_f32_bf16 v5, v14, v5, v20 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[12:13], v[4:5], v[90:91], v[12:13] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v20, 16, v11
    v_pk_fma_f32 v[8:9], v[4:5], v[8:9], v[16:17] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v14, v23, 1.0, v19 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v17, v4, v6, v5 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[4:5], v[10:11], v[88:89], v[12:13] op_sel_hi:[0,1,1]
    v_and_b32_e32 v13, 0xffff0000, v15
    v_pk_fma_f32 v[8:9], v[10:11], v[26:27], v[8:9] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v16, v23, 1.0, v19 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v6, v10, v6, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[4:5], v[14:15], v[86:87], v[4:5] op_sel_hi:[0,1,1]
    v_and_b32_e32 v12, 0xffff0000, v11
    v_pk_fma_f32 v[8:9], v[14:15], v[20:21], v[8:9] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v6, v14, v7, v6 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[4:5], v[16:17], v[84:85], v[4:5] op_sel_hi:[0,1,1]
    v_pk_fma_f32 v[8:9], v[16:17], v[12:13], v[8:9] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v12, v16, v7, v6 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_mov_b32_dpp v7, v5 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v6, v4 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v11, v9 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v10, v8 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v12, v12, v12 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_pk_add_f32 v[4:5], v[4:5], v[6:7]
    v_pk_add_f32 v[6:7], v[8:9], v[10:11]
    v_mov_b32_dpp v13, v12 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v9, v5 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v8, v4 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v11, v7 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v10, v6 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_0b570
    v_lshl_add_u32 v3, s11, 8, v116
    v_pk_add_f32 v[4:5], v[4:5], v[8:9]
    v_add_f32_e32 v8, v12, v13
    v_pk_add_f32 v[6:7], v[6:7], v[10:11]
    v_add_nc_u32_e32 v9, 32, v3
    v_add_nc_u32_e32 v10, 64, v3
    v_add_nc_u32_e32 v11, 0x60, v3
    v_add_nc_u32_e32 v12, 0x80, v3
    global_store_b32 v3, v8, s[14:15] scale_offset scope:SCOPE_DEV
    global_store_b32 v9, v5, s[14:15] scale_offset scope:SCOPE_DEV
    global_store_b32 v10, v4, s[14:15] scale_offset scope:SCOPE_DEV
    global_store_b32 v11, v7, s[14:15] scale_offset scope:SCOPE_DEV
    global_store_b32 v12, v6, s[14:15] scale_offset scope:SCOPE_DEV
.L_0b570:
    s_or_b32 exec_lo, exec_lo, s10
    s_and_b32 s6, s21, exec_lo
    s_cselect_b32 s6, 1, 0
    s_cmp_lg_u32 s6, 1
    s_cbranch_scc1 .L_0b5d4
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_mov_b32 s6, exec_lo
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 0, v2
    s_cbranch_execz .L_0b5d0
    s_mov_b32 s8, exec_lo
    v_mbcnt_lo_u32_b32 v2, s8, 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v2
    s_and_b32 s9, exec_lo, vcc_lo
    s_mov_b32 exec_lo, s9
    s_cbranch_execz .L_0b5d0
    s_bcnt1_i32_b32 s8, s8
    v_mov_b32_e32 v2, s8
    global_atomic_add_u32 v195, v2, s[42:43] offset:424 scope:SCOPE_DEV
.L_0b5d0:
    s_or_b32 exec_lo, exec_lo, s6
.L_0b5d4:
    s_mov_b64 s[90:91], s[14:15]
.L_0b5d8:
    s_clause 0x1
    s_load_b64 s[94:95], s[80:81], 0x4a0 nv
    s_load_b64 s[96:97], s[80:81], 0x430 nv
    s_mul_i32 s40, s74, 0xa000
    s_mov_b32 s9, s41
    s_add_co_i32 s8, s40, 0xf8000
    s_and_b32 s6, s78, -16
    s_or_b32 s18, s17, 0x8000000e
    s_add_nc_u64 s[92:93], s[8:9], s[82:83]
    s_cmp_lg_u32 s6, 0x90
    s_mov_b32 s6, -1
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    s_cbranch_scc0 .L_0f59c

// ==== sum over the ranks behind the attention (2/2) ====
    s_or_b32 s15, s17, 0x8000000a
    s_add_co_i32 s6, s78, -16
    s_and_b32 s7, s7, exec_lo
    s_cselect_b32 s6, s78, s6
    s_load_b128 s[44:47], s[36:37], 0x70 nv
    s_mul_hi_i32 s7, s6, 0x66666667
    s_lshr_b32 s8, s7, 31
    s_ashr_i32 s7, s7, 4
    s_add_co_i32 s7, s7, s8
    s_mul_i32 s8, s7, 40
    s_cmp_lg_u32 s6, s8
    s_cselect_b32 s9, -1, 0
    s_cmp_lt_i32 s6, 0
    s_cselect_b32 s10, -1, 0
    s_and_b32 s9, s10, s9
    s_sub_co_ci_u32 s14, s7, 0
    s_sub_co_i32 s19, s6, s8
    s_cmp_lt_i32 s14, 5
    s_add_nc_u64 s[10:11], s[48:49], 0xec000
    s_cselect_b32 s22, -1, 0
    s_cmp_gt_i32 s14, 4
    s_cbranch_scc1 .L_0c834
    s_cmp_eq_u32 s19, 0
    s_cselect_b32 s24, -1, 0
    s_cmp_eq_u32 s19, 1
    s_cselect_b32 s6, -1, 0
    s_cmp_lt_i32 s14, 1
    s_cselect_b32 s7, -1, 0
    s_and_b32 s6, s6, s7
    s_or_b32 s6, s24, s6
    s_and_b32 s6, s21, s6
    s_and_b32 s6, s6, exec_lo
    s_cselect_b32 s6, 1, 0
    s_cmp_lg_u32 s6, 1
    s_cbranch_scc1 .L_0c3a8
    v_lshlrev_b32_e32 v2, 5, v238
    v_cmp_eq_u32_e64 s6, 0, v1
    v_ashrrev_i32_e32 v3, 31, v2
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[6:7], v[2:3], 1, s[96:97]
    s_clause 0x3
    global_load_b128 v[2:5], v[6:7], off
    global_load_b128 v[18:21], v[6:7], off offset:16
    global_load_b128 v[10:13], v[6:7], off offset:32
    global_load_b128 v[6:9], v[6:7], off offset:48
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    s_and_saveexec_b32 s21, s6
    s_cbranch_execz .L_0b8dc
    s_clause 0x4
    global_load_b64 v[14:15], v221, s[88:89] scale_offset scope:SCOPE_SYS
    global_load_b64 v[16:17], v221, s[88:89] offset:256 scale_offset scope:SCOPE_SYS
    global_load_b64 v[22:23], v221, s[88:89] offset:512 scale_offset scope:SCOPE_SYS
    global_load_b64 v[24:25], v221, s[88:89] offset:768 scale_offset scope:SCOPE_SYS
    global_load_b64 v[26:27], v221, s[88:89] offset:1024 scale_offset scope:SCOPE_SYS
    s_wait_loadcnt 0x4
    v_cmp_ne_u32_e32 vcc_lo, s87, v15
    s_wait_loadcnt 0x3
    v_cmp_ne_u32_e64 s7, s87, v17
    s_wait_loadcnt 0x2
    v_cmp_ne_u32_e64 s8, s87, v23
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e64 s9, s87, v25
    s_or_b32 s7, vcc_lo, s7
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s87, v27
    s_or_b32 s7, s7, s8
    s_or_b32 s7, s7, s9
    s_or_b32 s7, s7, vcc_lo
    s_and_saveexec_b32 s25, s7
    s_cbranch_execz .L_0b8c8
    v_lshlrev_b32_e32 v194, 3, v221
    s_mov_b64 s[12:13], 0
    s_mov_b32 s26, 0
    v_add_nc_u64_e32 v[14:15], s[88:89], v[194:195]
.L_0b7f0:
    v_cmp_gt_u64_e64 s7, 0x1388, s[12:13]
    s_sleep 1
    s_and_b32 vcc_lo, exec_lo, s7
    s_cbranch_vccz .L_0b8b4
.L_0b808:
    s_clause 0x4
    global_load_b64 v[16:17], v[14:15], off scope:SCOPE_SYS
    global_load_b64 v[22:23], v[14:15], off offset:256 scope:SCOPE_SYS
    global_load_b64 v[24:25], v[14:15], off offset:512 scope:SCOPE_SYS
    global_load_b64 v[26:27], v[14:15], off offset:768 scope:SCOPE_SYS
    global_load_b64 v[28:29], v[14:15], off offset:1024 scope:SCOPE_SYS
    s_wait_loadcnt 0x4
    v_cmp_eq_u32_e32 vcc_lo, s87, v17
    s_wait_loadcnt 0x3
    v_cmp_eq_u32_e64 s7, s87, v23
    s_wait_loadcnt 0x2
    v_cmp_eq_u32_e64 s8, s87, v25
    s_wait_loadcnt 0x1
    v_cmp_eq_u32_e64 s9, s87, v27
    s_and_b32 s7, vcc_lo, s7
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s87, v29
    s_and_b32 s7, s7, s8
    v_cmp_lt_u64_e64 s8, 0x16e35e, s[12:13]
    s_and_b32 s7, s7, s9
    s_add_nc_u64 s[12:13], s[12:13], 1
    s_and_b32 s7, s7, vcc_lo
    s_or_b32 s7, s8, s7
    s_and_b32 s7, exec_lo, s7
    s_or_b32 s26, s7, s26
    s_and_not1_b32 exec_lo, exec_lo, s26
    s_cbranch_execnz .L_0b7f0
    s_branch .L_0b8c8
.L_0b8b4:
    s_sleep 0x7f
    s_sleep 0x7f
    s_sleep 0x7f
    s_sleep 0x7f
    s_branch .L_0b808
.L_0b8c8:
    s_or_b32 exec_lo, exec_lo, s25
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
.L_0b8dc:
    s_or_b32 exec_lo, exec_lo, s21
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_add_co_i32 s7, s14, 4
    s_and_b32 s8, s24, exec_lo
    s_cselect_b32 s7, s14, s7
    s_barrier_wait 1
    s_and_saveexec_b32 s8, s6
    s_cbranch_execz .L_0ba00
    v_lshlrev_b32_e32 v14, 8, v221
    v_lshlrev_b32_e32 v15, 3, v221
    s_add_co_i32 s6, s7, 0x100
    v_cmp_eq_u32_e32 vcc_lo, 0, v221
    v_lshl_add_u32 v14, s7, 5, v14
    v_add_lshl_u32 v15, s6, v15, 5
    v_or_b32_e32 v14, 25, v14
    v_or_b32_e32 v16, 25, v15
    v_add_nc_u32_e32 v17, 0x2019, v15
    v_add_nc_u32_e32 v22, 0x4019, v15
    v_add_nc_u32_e32 v15, 0x6019, v15
    global_load_b32 v14, v14, s[90:91] scale_offset
    global_load_b32 v16, v16, s[90:91] scale_offset
    global_load_b32 v17, v17, s[90:91] scale_offset
    global_load_b32 v22, v22, s[90:91] scale_offset
    global_load_b32 v15, v15, s[90:91] scale_offset
    s_wait_loadcnt 0x4
    v_add_f32_e32 v14, 0, v14
    s_wait_loadcnt 0x3
    v_add_f32_e32 v14, v14, v16
    s_wait_loadcnt 0x2
    v_add_f32_e32 v14, v14, v17
    s_wait_loadcnt 0x1
    v_add_f32_e32 v14, v14, v22
    s_wait_loadcnt 0x0
    v_add_f32_e32 v14, v14, v15
    v_permlanex16_b32 v15, v14, vcc_hi, 0xfedcba98
    v_add_f32_e32 v14, v14, v15
    v_add_f32_dpp v14, v14, v14 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v14, v14, v14 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v14, v14, v14 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v15, v14 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_0ba00
    v_add_f32_e32 v14, v14, v15
    v_mul_f32_e32 v14, 0x394ccccd, v14
    v_add_f32_e32 v14, 0x1e3ce508, v14
    v_rsq_f32_e32 v14, v14
    ds_store_b32 v216, v14
.L_0ba00:
    s_or_b32 exec_lo, exec_lo, s8
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_nop
    v_lshlrev_b32_e32 v14, 5, v198
    v_cmp_gt_i32_e64 s6, 0xa0, v198
    v_mad_u32 v34, 0x1400, s7, v14
    s_wait_loadcnt 0x15
    v_add_nc_u32_e32 v66, 0, v14
    s_barrier_wait 1
    s_and_saveexec_b32 s8, s6
    s_cbranch_execz .L_0c2ac
    v_ashrrev_i32_e32 v35, 31, v34
    ds_load_b32 v38, v216
    s_wait_loadcnt 0x3
    v_and_b32_e32 v41, 0xffff0000, v3
    v_lshlrev_b32_e32 v40, 16, v3
    v_and_b32_e32 v43, 0xffff0000, v4
    v_lshl_add_u64 v[22:23], v[34:35], 1, s[84:85]
    v_lshlrev_b32_e32 v42, 16, v4
    v_and_b32_e32 v45, 0xffff0000, v5
    v_lshlrev_b32_e32 v44, 16, v5
    s_wait_loadcnt 0x2
    v_and_b32_e32 v5, 0xffff0000, v18
    s_clause 0x3
    global_load_b128 v[26:29], v[22:23], off
    global_load_b128 v[14:17], v[22:23], off offset:48
    global_load_b128 v[30:33], v[22:23], off offset:16
    global_load_b128 v[22:25], v[22:23], off offset:32
    v_lshlrev_b32_e32 v4, 16, v18
    v_and_b32_e32 v47, 0xffff0000, v20
    v_lshlrev_b32_e32 v46, 16, v20
    v_and_b32_e32 v49, 0xffff0000, v19
    v_lshlrev_b32_e32 v48, 16, v19
    v_and_b32_e32 v19, 0xffff0000, v21
    v_lshlrev_b32_e32 v18, 16, v21
    s_wait_loadcnt 0x5
    v_and_b32_e32 v21, 0xffff0000, v10
    v_lshlrev_b32_e32 v20, 16, v10
    v_and_b32_e32 v51, 0xffff0000, v12
    v_lshlrev_b32_e32 v50, 16, v12
    v_and_b32_e32 v53, 0xffff0000, v11
    v_lshlrev_b32_e32 v52, 16, v11
    v_and_b32_e32 v11, 0xffff0000, v13
    v_lshlrev_b32_e32 v10, 16, v13
    s_wait_loadcnt 0x4
    v_and_b32_e32 v13, 0xffff0000, v6
    v_lshlrev_b32_e32 v12, 16, v6
    v_and_b32_e32 v55, 0xffff0000, v7
    v_lshlrev_b32_e32 v54, 16, v7
    v_lshlrev_b32_e32 v36, 16, v9
    v_and_b32_e32 v37, 0xffff0000, v9
    v_and_b32_e32 v9, 0xffff0000, v8
    v_lshlrev_b32_e32 v8, 16, v8
    s_wait_loadcnt_dscnt 0x300
    v_fma_mix_f32_bf16 v3, v26, v38, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v39, v26, v38, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_and_b32_e32 v57, 0xffff0000, v28
    v_lshlrev_b32_e32 v56, 16, v28
    v_and_b32_e32 v59, 0xffff0000, v27
    v_lshlrev_b32_e32 v58, 16, v27
    s_wait_loadcnt 0x1
    v_and_b32_e32 v27, 0xffff0000, v30
    v_lshlrev_b32_e32 v26, 16, v30
    v_and_b32_e32 v61, 0xffff0000, v29
    v_lshlrev_b32_e32 v60, 16, v29
    v_and_b32_e32 v63, 0xffff0000, v32
    v_lshlrev_b32_e32 v62, 16, v32
    v_lshlrev_b32_e32 v6, 16, v17
    v_and_b32_e32 v7, 0xffff0000, v17
    v_and_b32_e32 v29, 0xffff0000, v31
    v_lshlrev_b32_e32 v28, 16, v31
    s_wait_loadcnt 0x0
    v_and_b32_e32 v65, 0xffff0000, v22
    v_lshlrev_b32_e32 v64, 16, v22
    v_and_b32_e32 v69, 0xffff0000, v33
    v_lshlrev_b32_e32 v68, 16, v33
    v_and_b32_e32 v71, 0xffff0000, v23
    v_lshlrev_b32_e32 v70, 16, v23
    v_and_b32_e32 v73, 0xffff0000, v24
    v_lshlrev_b32_e32 v72, 16, v24
    v_and_b32_e32 v75, 0xffff0000, v14
    v_lshlrev_b32_e32 v74, 16, v14
    v_and_b32_e32 v77, 0xffff0000, v25
    v_lshlrev_b32_e32 v76, 16, v25
    v_and_b32_e32 v79, 0xffff0000, v15
    v_lshlrev_b32_e32 v78, 16, v15
    v_and_b32_e32 v81, 0xffff0000, v16
    v_lshlrev_b32_e32 v80, 16, v16
    v_fma_mixlo_bf16 v35, v3, v2, neg(0) op_sel_hi:[0,1,0]
    v_fma_mixlo_bf16 v67, v39, v2, neg(0) op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_mul_f32 v[2:3], v[38:39], v[58:59] op_sel_hi:[0,1]
    v_pk_mul_f32 v[30:31], v[38:39], v[56:57] op_sel_hi:[0,1]
    v_pk_mul_f32 v[14:15], v[38:39], v[60:61] op_sel_hi:[0,1]
    v_pk_mul_f32 v[32:33], v[38:39], v[26:27] op_sel_hi:[0,1]
    v_pk_mul_f32 v[16:17], v[38:39], v[62:63] op_sel_hi:[0,1]
    v_pk_mul_f32 v[56:57], v[38:39], v[28:29] op_sel_hi:[0,1]
    v_pk_mul_f32 v[22:23], v[38:39], v[68:69] op_sel_hi:[0,1]
    v_pk_mul_f32 v[58:59], v[38:39], v[64:65] op_sel_hi:[0,1]

// ==== seam (2/2) ====
    v_pk_mul_f32 v[24:25], v[38:39], v[72:73] op_sel_hi:[0,1]
    v_pk_mul_f32 v[60:61], v[38:39], v[70:71] op_sel_hi:[0,1]
    v_pk_mul_f32 v[26:27], v[38:39], v[76:77] op_sel_hi:[0,1]
    v_pk_mul_f32 v[62:63], v[38:39], v[74:75] op_sel_hi:[0,1]
    v_pk_mul_f32 v[28:29], v[38:39], v[80:81] op_sel_hi:[0,1]
    v_pk_mul_f32 v[64:65], v[38:39], v[78:79] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[38:39], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[30:31], v[30:31], v[42:43]
    v_pk_mul_f32 v[38:39], v[2:3], v[40:41]
    v_pk_mul_f32 v[4:5], v[32:33], v[4:5]
    v_pk_mul_f32 v[14:15], v[14:15], v[44:45]
    v_pk_mul_f32 v[16:17], v[16:17], v[46:47]
    v_pk_mul_f32 v[32:33], v[56:57], v[48:49]
    v_pk_mul_f32 v[20:21], v[58:59], v[20:21]
    v_pk_mul_f32 v[18:19], v[22:23], v[18:19]
    v_pk_mul_f32 v[24:25], v[24:25], v[50:51]
    v_pk_mul_f32 v[12:13], v[62:63], v[12:13]
    v_pk_mul_f32 v[10:11], v[26:27], v[10:11]
    v_pk_mul_f32 v[8:9], v[28:29], v[8:9]
    v_pk_mul_f32 v[2:3], v[6:7], v[36:37]
    v_cvt_pk_bf16_f32 v6, v38, s0
    v_cvt_pk_bf16_f32 v7, v39, s0
    v_cvt_pk_bf16_f32 v28, v30, s0
    v_cvt_pk_bf16_f32 v29, v31, s0
    v_cvt_pk_bf16_f32 v30, v14, s0
    v_cvt_pk_bf16_f32 v14, v15, s0
    v_cvt_pk_bf16_f32 v4, v4, s0
    v_cvt_pk_bf16_f32 v5, v5, s0
    v_cvt_pk_bf16_f32 v31, v16, s0
    v_cvt_pk_bf16_f32 v36, v17, s0
    v_pk_mul_f32 v[22:23], v[60:61], v[52:53]
    v_pk_mul_f32 v[26:27], v[64:65], v[54:55]
    v_cvt_pk_bf16_f32 v33, v33, s0
    v_cvt_pk_bf16_f32 v32, v32, s0
    v_cvt_pk_bf16_f32 v37, v19, s0
    v_cvt_pk_bf16_f32 v38, v18, s0
    v_cvt_pk_bf16_f32 v39, v21, s0
    v_cvt_pk_bf16_f32 v40, v20, s0
    v_cvt_pk_bf16_f32 v41, v25, s0
    v_cvt_pk_bf16_f32 v42, v24, s0
    v_cvt_pk_bf16_f32 v45, v10, s0
    v_cvt_pk_bf16_f32 v46, v11, s0
    v_cvt_pk_bf16_f32 v47, v12, s0
    v_cvt_pk_bf16_f32 v48, v13, s0
    v_lshlrev_b32_e32 v11, 16, v29
    v_lshlrev_b32_e32 v13, 16, v28
    v_lshlrev_b32_e32 v10, 16, v7
    v_lshlrev_b32_e32 v12, 16, v6
    v_lshlrev_b32_e32 v15, 16, v5
    v_lshlrev_b32_e32 v17, 16, v4
    v_lshlrev_b32_e32 v14, 16, v14
    v_lshlrev_b32_e32 v16, 16, v30
    v_lshlrev_b32_e32 v21, 16, v36
    v_lshlrev_b32_e32 v19, 16, v31
    v_cvt_pk_bf16_f32 v43, v22, s0
    v_cvt_pk_bf16_f32 v44, v23, s0
    v_cvt_pk_bf16_f32 v8, v8, s0
    v_cvt_pk_bf16_f32 v9, v9, s0
    v_cvt_pk_bf16_f32 v49, v27, s0
    v_lshlrev_b32_e32 v18, 16, v32
    v_lshlrev_b32_e32 v20, 16, v33
    v_lshlrev_b32_e32 v23, 16, v40
    v_lshlrev_b32_e32 v25, 16, v39
    v_lshlrev_b32_e32 v22, 16, v38
    v_lshlrev_b32_e32 v24, 16, v37
    v_lshlrev_b32_e32 v29, 16, v42
    v_lshlrev_b32_e32 v27, 16, v41
    v_maximum_f32 v4, |v12|, |v16|
    v_maximum_f32 v5, |v10|, |v14|
    v_maximum3_f32 v6, |v11|, |v15|, |v21|
    v_maximum3_f32 v7, |v13|, |v17|, |v19|
    v_cvt_pk_bf16_f32 v50, v26, s0
    v_lshlrev_b32_e32 v26, 16, v44
    v_lshlrev_b32_e32 v28, 16, v43
    v_lshlrev_b32_e32 v31, 16, v48
    v_lshlrev_b32_e32 v33, 16, v47
    v_lshlrev_b32_e32 v30, 16, v46
    v_lshlrev_b32_e32 v32, 16, v45
    v_lshlrev_b32_e32 v39, 16, v9
    v_lshlrev_b32_e32 v37, 16, v8
    v_maximum3_f32 v4, v4, |v18|, |v22|
    v_maximum3_f32 v5, v5, |v20|, |v24|
    v_maximum3_f32 v6, v6, |v25|, |v27|
    v_maximum3_f32 v7, v7, |v23|, |v29|
    v_lshlrev_b32_e32 v36, 16, v50
    v_lshlrev_b32_e32 v38, 16, v49
    v_maximum3_f32 v4, v4, |v28|, |v32|
    v_maximum3_f32 v5, v5, |v26|, |v30|
    v_maximum3_f32 v6, v6, |v31|, |v39|
    v_maximum3_f32 v7, v7, |v33|, |v37|
    v_mov_b16_e32 v8.l, v35.l
    v_mov_b16_e32 v9.l, v67.l
    v_cvt_pk_bf16_f32 v2, v2, v3
    v_maximum3_f32 v3, v5, |v38|, v6
    v_maximum3_f32 v4, v4, |v36|, v7
    v_lshlrev_b32_e32 v5, 16, v8
    v_lshlrev_b32_e32 v6, 16, v9
    v_lshlrev_b32_e32 v40, 16, v2
    v_and_b32_e32 v41, 0xffff0000, v2
    v_maximum_f32 v3, v4, v3
    v_add_nc_u32_e32 v43, 0x36b60, v66
    v_add_nc_u32_e32 v44, 0x36b70, v66
    v_maximum_f32 v2, |v6|, |v40|
    v_maximum3_f32 v3, v3, 0x2edbe6ff, |v5|
    v_maximum3_f32 v2, v3, v2, |v41|
    v_div_scale_f32 v3, null, 0x43e00000, 0x43e00000, v2
    v_div_scale_f32 v6, vcc_lo, v2, 0x43e00000, v2
    v_rcp_f32_e32 v4, v3
    v_nop
    v_fma_f32 v5, -v3, v4, 1.0
    v_fmac_f32_e32 v4, v5, v4
    v_mul_f32_e32 v5, v6, v4
    v_fma_f32 v7, -v3, v5, v6
    v_fmac_f32_e32 v5, v7, v4
    v_fma_f32 v3, -v3, v5, v6
    v_div_fmas_f32 v3, v3, v4, v5
    v_mov_b16_e32 v5.h, 0
    v_div_fixup_f32 v2, v3, 0x43e00000, v2
    v_mov_b16_e32 v6.l, v5.h
    v_mov_b16_e32 v6.h, v5.h
    v_mov_b16_e32 v7.l, v5.h
    v_mov_b16_e32 v7.h, v5.h
    v_and_b32_e32 v3, 0x7fffff, v2
    v_bfe_u32 v2, v2, 23, 8
    v_mov_b16_e32 v8.l, v5.h
    v_mov_b16_e32 v8.h, v5.h
    v_mov_b16_e32 v9.l, v5.h
    v_cmp_ne_u32_e32 vcc_lo, 0, v3
    v_mov_b16_e32 v9.h, v5.h
    v_mov_b16_e32 v3.l, v5.h
    v_mov_b16_e32 v3.h, v5.h
    v_mov_b16_e32 v5.l, v5.h
    v_add_co_ci_u32_e64 v2, null, 0, v2, vcc_lo
    v_med3_u32 v45, v2, 1, 0xfe
    v_mov_b16_e32 v2.l, v5.h
    v_mov_b16_e32 v2.h, v5.h
    v_lshlrev_b32_e32 v4, 23, v45
    v_sub_nc_u32_e32 v42, 0x7f000000, v4
    v_mov_b16_e32 v4.l, v5.h
    v_mov_b16_e32 v4.h, v5.h
    v_fma_mix_f32_bf16 v35, v35, v42, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v46, v67, v42, neg(0) op_sel_hi:[1,0,0]
    v_pk_mul_f32 v[12:13], v[12:13], v[42:43] op_sel_hi:[1,0]
    v_pk_mul_f32 v[10:11], v[10:11], v[42:43] op_sel_hi:[1,0]
    v_pk_mul_f32 v[16:17], v[16:17], v[42:43] op_sel_hi:[1,0]
    v_pk_mul_f32 v[14:15], v[14:15], v[42:43] op_sel_hi:[1,0]
    v_pk_mul_f32 v[18:19], v[18:19], v[42:43] op_sel_hi:[1,0]
    v_pk_mul_f32 v[20:21], v[20:21], v[42:43] op_sel_hi:[1,0]
    v_pk_mul_f32 v[22:23], v[22:23], v[42:43] op_sel_hi:[1,0]
    v_pk_mul_f32 v[24:25], v[24:25], v[42:43] op_sel_hi:[1,0]
    v_pk_mul_f32 v[28:29], v[28:29], v[42:43] op_sel_hi:[1,0]

// ==== seam: mixing weights and Sinkhorn (2/3) ====
    v_pk_mul_f32 v[26:27], v[26:27], v[42:43] op_sel_hi:[1,0]
    v_pk_mul_f32 v[32:33], v[32:33], v[42:43] op_sel_hi:[1,0]
    v_pk_mul_f32 v[30:31], v[30:31], v[42:43] op_sel_hi:[1,0]
    v_pk_mul_f32 v[36:37], v[36:37], v[42:43] op_sel_hi:[1,0]
    v_pk_mul_f32 v[38:39], v[38:39], v[42:43] op_sel_hi:[1,0]
    v_pk_mul_f32 v[40:41], v[42:43], v[40:41] op_sel_hi:[0,1]
    v_maximumminimum_f32 v35, v35, s104, 0x43e00000
    v_maximumminimum_f32 v42, v46, s104, 0x43e00000
    v_maximumminimum_f32 v13, v13, s104, 0x43e00000
    v_maximumminimum_f32 v12, v12, s104, 0x43e00000
    v_maximumminimum_f32 v11, v11, s104, 0x43e00000
    v_maximumminimum_f32 v10, v10, s104, 0x43e00000
    v_maximumminimum_f32 v17, v17, s104, 0x43e00000
    v_maximumminimum_f32 v16, v16, s104, 0x43e00000
    v_maximumminimum_f32 v15, v15, s104, 0x43e00000
    v_maximumminimum_f32 v14, v14, s104, 0x43e00000
    v_maximumminimum_f32 v19, v19, s104, 0x43e00000
    v_maximumminimum_f32 v18, v18, s104, 0x43e00000
    v_maximumminimum_f32 v21, v21, s104, 0x43e00000
    v_maximumminimum_f32 v20, v20, s104, 0x43e00000
    v_maximumminimum_f32 v22, v22, s104, 0x43e00000
    v_maximumminimum_f32 v24, v24, s104, 0x43e00000
    v_maximumminimum_f32 v23, v23, s104, 0x43e00000
    v_maximumminimum_f32 v25, v25, s104, 0x43e00000
    v_maximumminimum_f32 v29, v29, s104, 0x43e00000
    v_maximumminimum_f32 v28, v28, s104, 0x43e00000
    v_maximumminimum_f32 v27, v27, s104, 0x43e00000
    v_maximumminimum_f32 v26, v26, s104, 0x43e00000
    v_maximumminimum_f32 v33, v33, s104, 0x43e00000
    v_maximumminimum_f32 v32, v32, s104, 0x43e00000
    v_maximumminimum_f32 v31, v31, s104, 0x43e00000
    v_maximumminimum_f32 v30, v30, s104, 0x43e00000
    v_maximumminimum_f32 v37, v37, s104, 0x43e00000
    v_maximumminimum_f32 v36, v36, s104, 0x43e00000
    v_maximumminimum_f32 v39, v39, s104, 0x43e00000
    v_maximumminimum_f32 v38, v38, s104, 0x43e00000
    v_maximumminimum_f32 v40, v40, s104, 0x43e00000
    v_maximumminimum_f32 v41, v41, s104, 0x43e00000
    v_cvt_pk_fp8_f32 v6.l, v35, v42
    v_cvt_pk_fp8_f32 v6.h, v12, v10 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v7.l, v13, v11
    v_cvt_pk_fp8_f32 v7.h, v16, v14 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v8.l, v17, v15
    v_cvt_pk_fp8_f32 v8.h, v18, v20 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v9.l, v19, v21
    v_cvt_pk_fp8_f32 v9.h, v22, v24 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v2.l, v23, v25
    v_cvt_pk_fp8_f32 v2.h, v28, v26 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v3.l, v29, v27
    v_cvt_pk_fp8_f32 v3.h, v32, v30 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v4.l, v33, v31
    v_cvt_pk_fp8_f32 v4.h, v36, v38 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v5.l, v37, v39
    v_cvt_pk_fp8_f32 v5.h, v40, v41 op_sel:[0,0,1]
    v_add3_u32 v10, 0, v198, 0x3e360
    ds_store_b128 v43, v[6:9]
    ds_store_b128 v44, v[2:5]
    ds_store_b8 v10, v45
.L_0c2ac:
    s_or_b32 exec_lo, exec_lo, s8
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s8, s6
    s_cbranch_execz .L_0c32c
    s_wait_loadcnt 0x3
    v_add_nc_u32_e32 v2, 0x36b60, v66
    s_wait_loadcnt 0x0
    v_add_nc_u32_e32 v6, 0x36b70, v66
    ds_load_b128 v[2:5], v2
    ds_load_b128 v[6:9], v6
    s_wait_dscnt 0x1
    s_clause 0x1
    global_store_b64 v34, v[2:3], s[44:45] scope:SCOPE_DEV
    global_store_b64 v34, v[4:5], s[44:45] offset:8 scope:SCOPE_DEV
    s_wait_dscnt 0x0
    s_clause 0x1
    global_store_b64 v34, v[6:7], s[44:45] offset:16 scope:SCOPE_DEV
    global_store_b64 v34, v[8:9], s[44:45] offset:24 scope:SCOPE_DEV
.L_0c32c:
    s_or_b32 exec_lo, exec_lo, s8
    s_and_saveexec_b32 s6, s5
    s_cbranch_execz .L_0c36c
    s_wait_loadcnt 0x3
    v_add3_u32 v2, 0, v222, 0x3e360
    v_mad_u32 v3, 0xa0, s7, v222
    ds_load_b32 v2, v2
    s_wait_dscnt 0x0
    global_store_b32 v3, v2, s[46:47] scope:SCOPE_DEV
.L_0c36c:
    s_or_b32 exec_lo, exec_lo, s6
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s5, s0
    s_cbranch_execz .L_0c3a4
    s_wait_loadcnt 0x3
    v_mov_b32_e32 v3, s15
    v_mov_b32_e32 v2, v195
    v_mov_b32_e32 v4, s7
    global_store_b64 v4, v[2:3], s[10:11] scale_offset scope:SCOPE_SYS
.L_0c3a4:
    s_or_b32 exec_lo, exec_lo, s5
.L_0c3a8:
    s_and_b32 s5, s23, exec_lo
    s_cselect_b32 s5, 1, 0
    s_cmp_lg_u32 s5, 1
    s_cbranch_scc1 .L_0c834
    s_mul_i32 s5, s19, 0x15400
    s_mov_b32 s7, s41
    s_add_co_i32 s6, s5, 0x5fa000
    s_mov_b32 s5, exec_lo
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[6:7], s[94:95], s[6:7]
    v_cmpx_gt_i32_e32 0x1540, v198
    s_cbranch_execz .L_0c400
    s_wait_loadcnt 0x3
    v_lshl_add_u32 v2, v198, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v198, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c400:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v230
    s_cbranch_execz .L_0c430
    s_wait_loadcnt 0x3
    v_lshl_add_u32 v2, v230, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v230, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c430:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v229
    s_cbranch_execz .L_0c460
    s_wait_loadcnt 0x3
    v_lshl_add_u32 v2, v229, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v229, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c460:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v228
    s_cbranch_execz .L_0c490
    s_wait_loadcnt 0x3
    v_lshl_add_u32 v2, v228, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v228, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c490:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v237
    s_cbranch_execz .L_0c4c0
    s_wait_loadcnt 0x3
    v_lshl_add_u32 v2, v237, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v237, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c4c0:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v236
    s_cbranch_execz .L_0c4f0
    s_wait_loadcnt 0x3
    v_lshl_add_u32 v2, v236, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v236, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c4f0:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v235
    s_cbranch_execz .L_0c520
    s_wait_loadcnt 0x3
    v_lshl_add_u32 v2, v235, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v235, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c520:
    s_or_b32 exec_lo, exec_lo, s5
    s_wait_loadcnt 0x3
    v_add_nc_u32_e32 v2, 0x700, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c558
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c558:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x800, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c58c
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c58c:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x900, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c5c0
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c5c0:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xa00, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c5f4
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c5f4:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xb00, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c628
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c628:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xc00, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c65c
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c65c:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xd00, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c690
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c690:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xe00, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c6c4
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c6c4:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xf00, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c6f8
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c6f8:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1000, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c72c
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c72c:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1100, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c760
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c760:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1200, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c794
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c794:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1300, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c7c8
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c7c8:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1400, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c7fc
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c7fc:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1500, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c830
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c830:
    s_or_b32 exec_lo, exec_lo, s5
.L_0c834:
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_mov_b32 s5, exec_lo
    s_barrier_wait 1
    v_cmpx_gt_i32_e32 0x180, v198
    s_cbranch_execz .L_0c860
    s_wait_loadcnt 0x3
    v_add_nc_u32_e32 v2, 0, v222
    ds_store_b32 v2, v195 offset:4096
.L_0c860:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x180, v230
    s_cbranch_execz .L_0c888
    s_wait_loadcnt 0x3
    v_lshl_add_u32 v2, v230, 2, 0
    ds_store_b32 v2, v195 offset:4096
.L_0c888:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 8, v198
    s_cbranch_execz .L_0c8b0
    s_wait_loadcnt 0x3
    v_add3_u32 v2, 0x329c0, 0, v222
    ds_store_b32 v2, v195
.L_0c8b0:
    s_or_b32 exec_lo, exec_lo, s5
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_mul_i32 s6, s74, 0x1400
    s_mov_b32 s7, s41
    s_addk_co_i32 s6, 0x6800
    s_mov_b32 s5, -1
    s_cmp_lg_u32 s78, 0x7c
    s_add_nc_u64 s[8:9], s[6:7], s[82:83]
    s_barrier_wait 1
    s_cbranch_scc0 .L_0ca38
    s_mov_b32 s12, exec_lo
    v_cmpx_eq_u32_e32 0, v1
    s_cbranch_execz .L_0ca30
    s_lshr_b32 s5, s79, 29
    s_wait_loadcnt 0x3
    v_min_i32_e32 v2, 14, v221
    s_add_co_i32 s5, s78, s5
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_and_b32 s5, s5, 0x1fffff8
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_sub_co_i32 s5, s78, s5
    v_lshlrev_b32_e32 v194, 4, v2
    s_mul_i32 s6, s5, 0x280
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_ashr_i32 s7, s6, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    s_add_nc_u64 s[6:7], s[8:9], s[6:7]
    s_or_b32 s21, s17, 0x80000001
    s_clause 0x1
    global_load_b64 v[2:3], v194, s[6:7] scope:SCOPE_SYS
    global_load_b64 v[4:5], v194, s[6:7] offset:8 scope:SCOPE_SYS
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e32 vcc_lo, s21, v3
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e64 s5, s21, v5
    s_or_b32 s5, vcc_lo, s5
    s_and_saveexec_b32 s13, s5
    s_cbranch_execz .L_0c9f0
    v_add_nc_u64_e32 v[6:7], s[6:7], v[194:195]
    s_mov_b64 s[6:7], 0
    s_mov_b32 s23, 0
.L_0c990:
    s_sleep 1
    s_clause 0x1
    global_load_b64 v[2:3], v[6:7], off scope:SCOPE_SYS
    global_load_b64 v[4:5], v[6:7], off offset:8 scope:SCOPE_SYS
    v_cmp_lt_u64_e64 s24, 0x8f0d17e, s[6:7]
    s_add_nc_u64 s[6:7], s[6:7], 1
    s_wait_loadcnt 0x1
    v_cmp_eq_u32_e32 vcc_lo, s21, v3
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e64 s5, s21, v5
    s_and_b32 s5, vcc_lo, s5
    s_or_b32 s5, s24, s5
    s_and_b32 s5, exec_lo, s5
    s_or_b32 s23, s5, s23
    s_and_not1_b32 exec_lo, exec_lo, s23
    s_cbranch_execnz .L_0c990
    s_or_b32 exec_lo, exec_lo, s23
.L_0c9f0:
    s_or_b32 exec_lo, exec_lo, s13
    v_cmp_gt_u32_e32 vcc_lo, 15, v221
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_0ca30
    v_lshl_add_u32 v3, v221, 2, 0
    v_lshl_add_u32 v6, v2, 2, 0
    v_add_nc_u32_e32 v5, 0x101f0, v3
    ds_store_b32 v3, v2 offset:5712
    ds_store_b32 v5, v4
    ds_add_u32 v6, v211 offset:4096
.L_0ca30:
    s_or_b32 exec_lo, exec_lo, s12
    s_mov_b32 s5, 0
.L_0ca38:
    s_and_b32 s5, s5, exec_lo
    s_cselect_b32 s5, 1, 0
    s_cmp_lg_u32 s5, 1
    s_cbranch_scc1 .L_0d660
    s_mov_b32 s21, exec_lo
    v_cmpx_gt_u32_e32 5, v1
    s_cbranch_execz .L_0d1d0
    s_load_b64 s[6:7], s[80:81], 0x440 nv
    s_wait_loadcnt 0x3
    v_lshlrev_b32_e32 v2, 3, v221
    s_or_b32 s17, s17, 0x80000001
    s_wait_kmcnt 0x0
    s_clause 0x1
    global_load_b32 v15, v221, s[6:7] scale_offset
    global_load_b32 v14, v221, s[6:7] offset:128 scale_offset
    s_wait_loadcnt 0x3
    s_clause 0x1
    global_load_b32 v13, v221, s[6:7] offset:256 scale_offset
    global_load_b32 v12, v221, s[6:7] offset:384 scale_offset
    v_lshl_or_b32 v194, v1, 10, v2
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    s_wait_loadcnt 0x4
    s_clause 0x3
    global_load_b64 v[6:7], v194, s[82:83] scope:SCOPE_SYS
    global_load_b64 v[8:9], v194, s[82:83] offset:256 scope:SCOPE_SYS
    global_load_b64 v[2:3], v194, s[82:83] offset:512 scope:SCOPE_SYS
    global_load_b64 v[4:5], v194, s[82:83] offset:768 scope:SCOPE_SYS
    s_wait_loadcnt 0x3
    v_cmp_ne_u32_e32 vcc_lo, s17, v7
    s_wait_loadcnt 0x2
    v_cmp_ne_u32_e64 s5, s17, v9
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e64 s6, s17, v3
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e64 s7, s17, v5
    s_or_b32 s5, vcc_lo, s5
    s_or_b32 s5, s5, s6
    s_or_b32 s5, s5, s7
    s_and_saveexec_b32 s23, s5
    s_cbranch_execz .L_0cbf0
    v_add_nc_u64_e32 v[10:11], s[82:83], v[194:195]
    s_mov_b64 s[12:13], 0
    s_mov_b32 s24, 0
.L_0cb58:
    s_sleep 1
    s_clause 0x3
    global_load_b64 v[6:7], v[10:11], off scope:SCOPE_SYS
    global_load_b64 v[8:9], v[10:11], off offset:256 scope:SCOPE_SYS
    global_load_b64 v[2:3], v[10:11], off offset:512 scope:SCOPE_SYS
    global_load_b64 v[4:5], v[10:11], off offset:768 scope:SCOPE_SYS
    v_cmp_lt_u64_e64 s25, 0x8f0d17e, s[12:13]
    s_add_nc_u64 s[12:13], s[12:13], 1
    s_wait_loadcnt 0x3
    v_cmp_eq_u32_e32 vcc_lo, s17, v7
    s_wait_loadcnt 0x2
    v_cmp_eq_u32_e64 s5, s17, v9
    s_wait_loadcnt 0x1
    v_cmp_eq_u32_e64 s6, s17, v3
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e64 s7, s17, v5
    s_and_b32 s5, vcc_lo, s5
    s_and_b32 s5, s5, s6
    s_and_b32 s5, s5, s7
    s_or_b32 s5, s25, s5
    s_and_b32 s5, exec_lo, s5
    s_or_b32 s24, s5, s24
    s_and_not1_b32 exec_lo, exec_lo, s24
    s_cbranch_execnz .L_0cb58
    s_or_b32 exec_lo, exec_lo, s24
.L_0cbf0:
    s_or_b32 exec_lo, exec_lo, s23
    v_add_f32_e32 v3, v15, v6
    v_add_f32_e32 v7, v14, v8
    v_add_f32_e32 v10, v13, v2
    v_add_f32_e32 v12, v12, v4
    v_cmp_eq_u32_e64 s5, 0, v221
    v_xor_b32_e32 v5, 0x7fffffff, v3
    v_cmp_gt_i32_e32 vcc_lo, 0, v3
    v_xor_b32_e32 v9, 0x7fffffff, v7
    v_xor_b32_e32 v11, 0x7fffffff, v10
    v_xor_b32_e32 v13, 0x7fffffff, v12
    v_cndmask_b32_e32 v3, v3, v5, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v7
    v_xor_b32_e32 v5, 0x7f, v221
    v_cndmask_b32_e32 v7, v7, v9, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v10
    v_xor_b32_e32 v9, 0x5f, v221
    v_cndmask_b32_e32 v10, v10, v11, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v12
    v_xor_b32_e32 v11, 63, v221
    v_cndmask_b32_e32 v12, v12, v13, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, v7, v3
    v_xor_b32_e32 v13, 31, v221
    v_cndmask_b32_e32 v14, v3, v7, vcc_lo
    v_cndmask_b32_e32 v15, v5, v9, vcc_lo
    v_cndmask_b32_e32 v16, v6, v8, vcc_lo
    v_cndmask_b32_e32 v7, v7, v3, vcc_lo
    v_cndmask_b32_e32 v9, v9, v5, vcc_lo
    v_cndmask_b32_e32 v8, v8, v6, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, v12, v10
    v_cndmask_b32_e32 v5, v10, v12, vcc_lo
    v_cndmask_b32_e32 v6, v11, v13, vcc_lo
    v_cndmask_b32_e32 v17, v2, v4, vcc_lo
    v_cndmask_b32_e32 v10, v12, v10, vcc_lo
    v_cndmask_b32_e32 v11, v13, v11, vcc_lo
    v_cndmask_b32_e32 v12, v4, v2, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, v5, v14
    v_cndmask_b32_e32 v3, v14, v5, vcc_lo
    v_cndmask_b32_e32 v2, v15, v6, vcc_lo
    v_cndmask_b32_e32 v13, v16, v17, vcc_lo
    v_cndmask_b32_e32 v5, v5, v14, vcc_lo
    v_cndmask_b32_e32 v4, v6, v15, vcc_lo
    v_cndmask_b32_e32 v14, v17, v16, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, v10, v7
    v_cndmask_b32_e32 v7, v7, v10, vcc_lo
    v_cndmask_b32_e32 v6, v9, v11, vcc_lo
    v_cndmask_b32_e32 v8, v8, v12, vcc_lo
    v_cmp_gt_i64_e32 vcc_lo, v[4:5], v[6:7]
    v_cndmask_b32_e32 v9, v7, v5, vcc_lo

// ==== experts: input rows to MXFP8 (1/2) ====
    v_cndmask_b32_e32 v10, v6, v4, vcc_lo
    v_cndmask_b32_e32 v12, v5, v7, vcc_lo
    v_cndmask_b32_e32 v15, v4, v6, vcc_lo
    v_mov_b32_e32 v5, v3
    v_mov_b32_e32 v4, v2
    v_cndmask_b32_e32 v11, v8, v14, vcc_lo
    v_cndmask_b32_e32 v8, v14, v8, vcc_lo
    v_mov_b32_e32 v6, v13
    v_mov_b32_dpp v5, v5 row_xmask:8 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v4, v4 row_xmask:8 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v6, v6 row_xmask:8 row_mask:0xf bank_mask:0xf
    v_cmp_gt_i64_e32 vcc_lo, v[4:5], v[2:3]
    v_cndmask_b32_e32 v5, v3, v5, vcc_lo
    v_cndmask_b32_e32 v4, v2, v4, vcc_lo
    v_cndmask_b32_e32 v14, v13, v6, vcc_lo
    v_mov_b32_e32 v7, v5
    v_mov_b32_e32 v6, v4
    v_mov_b32_e32 v16, v14
    v_mov_b32_dpp v7, v7 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v6, v6 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v16, v16 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_cmp_gt_i64_e32 vcc_lo, v[6:7], v[4:5]
    v_cndmask_b32_e32 v5, v5, v7, vcc_lo
    v_cndmask_b32_e32 v4, v4, v6, vcc_lo
    v_cndmask_b32_e32 v14, v14, v16, vcc_lo
    v_mov_b32_e32 v7, v5
    v_mov_b32_e32 v6, v4
    v_mov_b32_e32 v16, v14
    v_mov_b32_dpp v7, v7 row_xmask:2 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v6, v6 row_xmask:2 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v16, v16 row_xmask:2 row_mask:0xf bank_mask:0xf
    v_cmp_gt_i64_e32 vcc_lo, v[6:7], v[4:5]
    v_cndmask_b32_e32 v5, v5, v7, vcc_lo
    v_cndmask_b32_e32 v4, v4, v6, vcc_lo
    v_cndmask_b32_e32 v14, v14, v16, vcc_lo
    v_mov_b32_e32 v7, v5
    v_mov_b32_e32 v6, v4
    v_mov_b32_e32 v16, v14
    v_mov_b32_dpp v7, v7 row_xmask:1 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v6, v6 row_xmask:1 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v16, v16 row_xmask:1 row_mask:0xf bank_mask:0xf
    v_cmp_gt_i64_e32 vcc_lo, v[6:7], v[4:5]
    v_cndmask_b32_e32 v5, v5, v7, vcc_lo
    v_cndmask_b32_e32 v4, v4, v6, vcc_lo
    v_cndmask_b32_e32 v14, v14, v16, vcc_lo
    v_permlanex16_b32 v7, v5, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v6, v4, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v16, v14, vcc_hi, 0xfedcba98
    v_cmp_gt_i64_e32 vcc_lo, v[6:7], v[4:5]
    v_cndmask_b32_e32 v5, v5, v7, vcc_lo
    v_cndmask_b32_e32 v4, v4, v6, vcc_lo
    v_cndmask_b32_e32 v6, v14, v16, vcc_lo
    v_cmp_eq_u64_e32 vcc_lo, v[2:3], v[4:5]
    v_add_f32_e32 v5, 0, v13
    v_sub_nc_u32_e32 v4, 0x7f, v4
    v_cndmask_b32_e64 v17, 0, v6, s5
    v_cndmask_b32_e32 v3, v3, v9, vcc_lo
    v_cndmask_b32_e32 v2, v2, v10, vcc_lo
    v_cndmask_b32_e32 v14, 0, v5, vcc_lo
    v_cndmask_b32_e64 v16, 0, v4, s5
    v_cndmask_b32_e32 v13, v13, v11, vcc_lo
    v_mov_b32_e32 v5, v3
    v_mov_b32_e32 v4, v2
    v_cndmask_b32_e32 v9, v9, v12, vcc_lo
    v_cndmask_b32_e32 v10, v10, v15, vcc_lo
    v_cndmask_b32_e32 v8, v11, v8, vcc_lo
    v_mov_b32_dpp v5, v5 row_xmask:8 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v4, v4 row_xmask:8 row_mask:0xf bank_mask:0xf
    v_mov_b32_e32 v6, v13
    v_cmp_eq_u32_e64 s5, 1, v221
    v_cmp_gt_i64_e32 vcc_lo, v[4:5], v[2:3]
    v_mov_b32_dpp v6, v6 row_xmask:8 row_mask:0xf bank_mask:0xf
    v_cndmask_b32_e32 v5, v3, v5, vcc_lo
    v_cndmask_b32_e32 v4, v2, v4, vcc_lo
    v_cndmask_b32_e32 v11, v13, v6, vcc_lo
    v_mov_b32_e32 v7, v5
    v_mov_b32_e32 v6, v4
    v_mov_b32_e32 v12, v11
    v_mov_b32_dpp v7, v7 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v6, v6 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v12, v12 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_cmp_gt_i64_e32 vcc_lo, v[6:7], v[4:5]
    v_cndmask_b32_e32 v5, v5, v7, vcc_lo
    v_cndmask_b32_e32 v4, v4, v6, vcc_lo
    v_cndmask_b32_e32 v11, v11, v12, vcc_lo
    v_mov_b32_e32 v7, v5
    v_mov_b32_e32 v6, v4
    v_mov_b32_e32 v12, v11
    v_mov_b32_dpp v7, v7 row_xmask:2 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v6, v6 row_xmask:2 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v12, v12 row_xmask:2 row_mask:0xf bank_mask:0xf
    v_cmp_gt_i64_e32 vcc_lo, v[6:7], v[4:5]
    v_cndmask_b32_e32 v5, v5, v7, vcc_lo
    v_cndmask_b32_e32 v4, v4, v6, vcc_lo
    v_cndmask_b32_e32 v11, v11, v12, vcc_lo
    v_mov_b32_e32 v7, v5
    v_mov_b32_e32 v6, v4
    v_mov_b32_e32 v12, v11
    v_mov_b32_dpp v7, v7 row_xmask:1 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v6, v6 row_xmask:1 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v12, v12 row_xmask:1 row_mask:0xf bank_mask:0xf
    v_cmp_gt_i64_e32 vcc_lo, v[6:7], v[4:5]
    v_cndmask_b32_e32 v5, v5, v7, vcc_lo
    v_cndmask_b32_e32 v4, v4, v6, vcc_lo
    v_cndmask_b32_e32 v11, v11, v12, vcc_lo
    v_permlanex16_b32 v7, v5, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v6, v4, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v12, v11, vcc_hi, 0xfedcba98
    v_cmp_gt_i64_e32 vcc_lo, v[6:7], v[4:5]
    v_cndmask_b32_e32 v5, v5, v7, vcc_lo
    v_cndmask_b32_e32 v4, v4, v6, vcc_lo
    v_cndmask_b32_e32 v6, v11, v12, vcc_lo
    v_cmp_eq_u64_e32 vcc_lo, v[2:3], v[4:5]
    v_sub_nc_u32_e32 v4, 0x7f, v4
    v_cndmask_b32_e32 v5, 0, v13, vcc_lo
    v_cndmask_b32_e32 v3, v3, v9, vcc_lo
    v_cndmask_b32_e32 v2, v2, v10, vcc_lo
    v_cndmask_b32_e64 v12, v16, v4, s5
    v_cndmask_b32_e32 v8, v13, v8, vcc_lo
    v_add_f32_e32 v11, v14, v5
    v_mov_b32_e32 v5, v3
    v_mov_b32_e32 v4, v2
    v_cndmask_b32_e64 v14, v17, v6, s5
    v_mov_b32_e32 v6, v8
    s_mov_b32 s5, exec_lo
    v_mov_b32_dpp v5, v5 row_xmask:8 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v4, v4 row_xmask:8 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v6, v6 row_xmask:8 row_mask:0xf bank_mask:0xf
    v_cmp_gt_i64_e32 vcc_lo, v[4:5], v[2:3]
    v_cndmask_b32_e32 v5, v3, v5, vcc_lo
    v_cndmask_b32_e32 v4, v2, v4, vcc_lo
    v_cndmask_b32_e32 v9, v8, v6, vcc_lo
    v_mov_b32_e32 v7, v5
    v_mov_b32_e32 v6, v4
    v_mov_b32_e32 v10, v9
    v_mov_b32_dpp v7, v7 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v6, v6 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v10, v10 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_cmp_gt_i64_e32 vcc_lo, v[6:7], v[4:5]
    v_cndmask_b32_e32 v5, v5, v7, vcc_lo
    v_cndmask_b32_e32 v4, v4, v6, vcc_lo
    v_cndmask_b32_e32 v9, v9, v10, vcc_lo
    v_mov_b32_e32 v7, v5
    v_mov_b32_e32 v6, v4
    v_mov_b32_e32 v10, v9
    v_mov_b32_dpp v7, v7 row_xmask:2 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v6, v6 row_xmask:2 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v10, v10 row_xmask:2 row_mask:0xf bank_mask:0xf
    v_cmp_gt_i64_e32 vcc_lo, v[6:7], v[4:5]
    v_cndmask_b32_e32 v5, v5, v7, vcc_lo
    v_cndmask_b32_e32 v4, v4, v6, vcc_lo
    v_cndmask_b32_e32 v9, v9, v10, vcc_lo
    v_mov_b32_e32 v7, v5
    v_mov_b32_e32 v6, v4
    v_mov_b32_e32 v10, v9
    v_mov_b32_dpp v7, v7 row_xmask:1 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v6, v6 row_xmask:1 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v10, v10 row_xmask:1 row_mask:0xf bank_mask:0xf
    v_cmp_gt_i64_e32 vcc_lo, v[6:7], v[4:5]
    v_cndmask_b32_e32 v5, v5, v7, vcc_lo
    v_cndmask_b32_e32 v4, v4, v6, vcc_lo
    v_cndmask_b32_e32 v9, v9, v10, vcc_lo
    v_permlanex16_b32 v7, v5, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v6, v4, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v10, v9, vcc_hi, 0xfedcba98
    v_cmp_gt_i64_e32 vcc_lo, v[6:7], v[4:5]
    v_cndmask_b32_e32 v5, v5, v7, vcc_lo
    v_cndmask_b32_e32 v4, v4, v6, vcc_lo
    v_cndmask_b32_e32 v7, v9, v10, vcc_lo
    v_cmp_eq_u64_e32 vcc_lo, v[2:3], v[4:5]
    v_sub_nc_u32_e32 v3, 0x7f, v4
    v_cndmask_b32_e32 v2, 0, v8, vcc_lo
    v_cmp_eq_u32_e32 vcc_lo, 2, v221
    v_add_f32_e32 v2, v11, v2
    v_cndmask_b32_e32 v6, v12, v3, vcc_lo
    v_cndmask_b32_e32 v3, v14, v7, vcc_lo
    v_mov_b32_e32 v4, v2
    v_mov_b32_dpp v4, v4 row_xmask:8 row_mask:0xf bank_mask:0xf
    v_add_f32_e32 v2, v2, v4
    v_mov_b32_e32 v4, v2
    v_mov_b32_dpp v4, v4 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_add_f32_e32 v2, v2, v4
    v_mov_b32_e32 v4, v2
    v_mov_b32_dpp v4, v4 row_xmask:2 row_mask:0xf bank_mask:0xf
    v_add_f32_e32 v2, v2, v4
    v_mov_b32_e32 v4, v2
    v_mov_b32_dpp v4, v4 row_xmask:1 row_mask:0xf bank_mask:0xf
    v_add_f32_e32 v2, v2, v4
    v_permlanex16_b32 v4, v2, vcc_hi, 0xfedcba98
    v_add_f32_e32 v2, v2, v4
    v_maximum_f32 v2, 0x1e3ce508, v2
    v_rcp_f32_e32 v2, v2
    v_nop
    v_mul_f32_e32 v2, v3, v2
    v_and_b32_e32 v3, 7, v198
    v_mul_f32_e32 v7, 0x3fc00000, v2
    v_lshlrev_b32_e32 v4, 2, v3
    ds_bpermute_b32 v2, v4, v6
    ds_bpermute_b32 v4, v4, v7
    v_cmpx_gt_u32_e32 3, v3
    s_cbranch_execz .L_0d180
    v_mul_u32_u24_e32 v5, 3, v1
    v_lshrrev_b32_e32 v8, 3, v221
    v_add_lshl_u32 v3, v5, v3, 4
    v_mov_b32_e32 v5, s17
    v_mad_u32_u24 v8, 0x280, v8, v3
    v_mov_b32_e32 v3, s17
    v_add_nc_u32_e32 v9, 0xa00, v8
    s_wait_dscnt 0x1
    global_store_b64 v8, v[2:3], s[8:9] scope:SCOPE_DEV
    s_wait_dscnt 0x0
    global_store_b64 v8, v[4:5], s[8:9] offset:8 scope:SCOPE_DEV
    s_clause 0x1
    global_store_b64 v9, v[2:3], s[8:9] scope:SCOPE_DEV
    global_store_b64 v9, v[4:5], s[8:9] offset:8 scope:SCOPE_DEV
.L_0d180:
    s_or_b32 exec_lo, exec_lo, s5
    v_cmp_gt_u32_e32 vcc_lo, 3, v221
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_0d1d0
    s_wait_dscnt 0x1
    v_mad_u32_u24 v2, v1, 3, v221
    s_wait_dscnt 0x0
    v_lshl_add_u32 v4, v6, 2, 0
    v_lshl_add_u32 v2, v2, 2, 0
    v_add_nc_u32_e32 v3, 0x101f0, v2
    ds_store_b32 v3, v7
    ds_store_b32 v2, v6 offset:5712
    ds_add_u32 v4, v211 offset:4096
.L_0d1d0:
    s_or_b32 exec_lo, exec_lo, s21
    s_and_b32 s5, s22, exec_lo
    s_cselect_b32 s5, 1, 0
    s_cmp_lg_u32 s5, 1
    s_cbranch_scc1 .L_0d660
    s_mul_i32 s5, s19, 0x15400
    s_mov_b32 s7, s41
    s_add_co_i32 s6, s5, 0x5fa000
    s_mov_b32 s5, exec_lo
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[6:7], s[94:95], s[6:7]
    v_cmpx_gt_i32_e32 0x1540, v198
    s_cbranch_execz .L_0d22c
    s_wait_loadcnt_dscnt 0x301
    v_lshl_add_u32 v2, v198, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v198, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d22c:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v230
    s_cbranch_execz .L_0d25c
    s_wait_loadcnt_dscnt 0x301
    v_lshl_add_u32 v2, v230, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v230, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d25c:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v229
    s_cbranch_execz .L_0d28c
    s_wait_loadcnt_dscnt 0x301
    v_lshl_add_u32 v2, v229, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v229, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d28c:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v228
    s_cbranch_execz .L_0d2bc
    s_wait_loadcnt_dscnt 0x301
    v_lshl_add_u32 v2, v228, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v228, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d2bc:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v237
    s_cbranch_execz .L_0d2ec
    s_wait_loadcnt_dscnt 0x301
    v_lshl_add_u32 v2, v237, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v237, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d2ec:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v236
    s_cbranch_execz .L_0d31c
    s_wait_loadcnt_dscnt 0x301
    v_lshl_add_u32 v2, v236, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v236, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d31c:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v235
    s_cbranch_execz .L_0d34c
    s_wait_loadcnt_dscnt 0x301
    v_lshl_add_u32 v2, v235, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v235, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d34c:
    s_or_b32 exec_lo, exec_lo, s5
    s_wait_loadcnt_dscnt 0x301
    v_add_nc_u32_e32 v2, 0x700, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d384
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d384:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x800, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d3b8
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d3b8:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x900, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d3ec
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d3ec:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xa00, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d420
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d420:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xb00, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d454
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d454:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xc00, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d488
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d488:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xd00, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d4bc
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d4bc:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xe00, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d4f0
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d4f0:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xf00, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d524
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d524:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1000, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d558
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d558:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1100, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d58c
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d58c:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1200, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d5c0
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d5c0:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1300, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d5f4
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d5f4:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1400, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d628
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d628:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1500, v198
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d65c
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d65c:
    s_or_b32 exec_lo, exec_lo, s5
.L_0d660:
    s_mov_b32 s5, exec_lo
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    v_cmpx_eq_u32_e32 7, v1
    s_cbranch_execz .L_0d700
    s_wait_loadcnt_dscnt 0x301
    v_min_i32_e32 v2, 4, v221
    s_wait_dscnt 0x0
    global_load_b64 v[4:5], v2, s[10:11] scale_offset scope:SCOPE_SYS
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s15, v5
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_0d700
    v_lshlrev_b32_e32 v194, 3, v2
    s_mov_b64 s[6:7], 0
    s_mov_b32 s8, 0
    v_add_nc_u64_e32 v[2:3], s[10:11], v[194:195]
.L_0d6c4:
    s_sleep 1
    global_load_b64 v[4:5], v[2:3], off scope:SCOPE_SYS
    v_cmp_lt_u64_e64 s9, 0x8f0d17e, s[6:7]
    s_add_nc_u64 s[6:7], s[6:7], 1
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s15, v5
    s_or_b32 s9, s9, vcc_lo
    s_and_b32 s9, exec_lo, s9
    s_or_b32 s8, s9, s8
    s_and_not1_b32 exec_lo, exec_lo, s8
    s_cbranch_execnz .L_0d6c4
.L_0d700:
    s_or_b32 exec_lo, exec_lo, s5
    s_and_b32 s5, s20, exec_lo
    s_cselect_b32 s5, 1, 0
    s_cmp_lg_u32 s5, 1
    s_cbranch_scc1 .L_0d718
    s_wait_storecnt 0x0
.L_0d718:
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_and_b32 s6, s0, s20
    s_barrier_wait 1
    s_and_saveexec_b32 s5, s6
    s_cbranch_execz .L_0d764
    s_mov_b32 s6, exec_lo
    s_wait_loadcnt_dscnt 0x301
    v_mbcnt_lo_u32_b32 v2, s6, 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v2
    s_and_b32 s7, exec_lo, vcc_lo
    s_mov_b32 exec_lo, s7
    s_cbranch_execz .L_0d764
    s_bcnt1_i32_b32 s6, s6
    v_mov_b32_e32 v2, s6
    global_atomic_add_u32 v195, v2, s[42:43] offset:424 scope:SCOPE_DEV
.L_0d764:
    s_or_b32 exec_lo, exec_lo, s5
    s_wait_loadcnt_dscnt 0x301
    v_add_nc_u32_e32 v2, 0, v223
    s_mul_i32 s17, s14, 40
    s_add_co_i32 s17, s17, s19
    s_wait_dscnt 0x0
    v_add_nc_u32_e32 v4, 0x1000, v2
    ds_load_2addr_b32 v[2:3], v4 offset1:32
    ds_load_2addr_b32 v[4:5], v4 offset0:64 offset1:96
    s_wait_dscnt 0x1
    v_cmp_lt_i32_e32 vcc_lo, 0, v2
    v_cmp_lt_i32_e64 s5, 0, v3
    s_wait_dscnt 0x0
    v_cmp_lt_i32_e64 s6, 0, v4
    v_cmp_lt_i32_e64 s7, 0, v5
    v_min_i32_e32 v2, 14, v221
    s_bcnt1_i32_b32 s11, vcc_lo
    s_bcnt1_i32_b32 s8, s5
    s_bcnt1_i32_b32 s9, s6
    s_add_co_i32 s12, s8, s11
    s_bcnt1_i32_b32 s8, s7
    s_add_co_i32 s13, s12, s9
    v_lshl_add_u32 v2, v2, 2, 0
    s_add_co_i32 s8, s13, s8
    s_mul_i32 s9, s8, 18
    s_mul_i32 s10, s9, s17
    s_min_i32 s20, s17, s9
    s_mul_hi_i32 s14, s10, 0x88888889
    ds_load_b32 v2, v2 offset:5712
    s_add_co_i32 s14, s14, s10
    s_lshr_b32 s15, s14, 31
    s_ashr_i32 s14, s14, 7
    s_add_co_i32 s14, s14, s15
    s_mul_i32 s15, s14, 0xf0
    s_cmp_lg_u32 s10, s15
    s_cselect_b32 s15, -1, 0
    s_cmp_lt_i32 s10, 0
    s_cselect_b32 s10, -1, 0
    s_and_b32 s10, s10, s15
    s_sub_co_ci_u32 s10, s14, 0
    s_add_co_i32 s14, s17, 1
    s_mul_i32 s15, s9, s14
    s_min_i32 s9, s14, s9
    s_mul_hi_i32 s21, s15, 0x88888889
    s_add_co_i32 s21, s21, s15
    s_lshr_b32 s22, s21, 31
    s_ashr_i32 s21, s21, 7
    s_add_co_i32 s21, s21, s22
    s_mul_i32 s22, s21, 0xf0
    s_cmp_lg_u32 s15, s22
    v_readfirstlane_b32 s22, v234
    s_cselect_b32 s14, -1, 0
    s_cmp_lt_i32 s15, 0
    s_cselect_b32 s15, -1, 0
    s_and_b32 s14, s15, s14
    s_sub_co_ci_u32 s14, s21, 0
    s_cmp_lt_u32 s8, 14
    s_cselect_b32 s8, s9, s14
    s_cselect_b32 s9, s20, s10
    s_add_co_i32 s10, s8, -1
    s_add_co_i32 s14, s9, s22
    s_min_i32 s14, s14, s10
    s_max_i32 s14, s14, 0
    s_mul_hi_u32 s14, s14, 0x38e38e39
    s_lshr_b32 s14, s14, 2
    s_cmp_lt_u32 s14, s11
    s_cselect_b32 s5, vcc_lo, s5
    s_cselect_b32 s11, 0, s11
    s_cselect_b32 s15, 0, 32
    s_cmp_lt_u32 s14, s12
    s_cselect_b32 s5, s5, s6
    s_cselect_b32 s6, s11, s12
    s_cselect_b32 s11, s15, 64
    s_cmp_lt_u32 s14, s13
    s_cselect_b32 s5, s5, s7
    s_cselect_b32 s6, s6, s13
    v_lshrrev_b32_e64 v3, v221, s5
    v_mbcnt_lo_u32_b32 v4, s5, 0
    s_cselect_b32 s11, s11, 0x60
    s_sub_co_i32 s5, s14, s6
    v_and_b32_e32 v3, 1, v3
    v_cmp_eq_u32_e32 vcc_lo, s5, v4
    v_cmp_eq_u32_e64 s5, 1, v3
    s_and_b32 s5, vcc_lo, s5
    v_cmp_gt_u32_e32 vcc_lo, 15, v221
    v_cndmask_b32_e64 v3, 0, 1, s5
    v_cmp_ne_u32_e64 s5, 0, v3
    s_add_co_i32 s5, s5, -1
    s_bcnt1_i32_b32 s5, s5
    s_add_co_i32 s11, s11, s5
    s_wait_dscnt 0x0
    v_cmp_eq_u32_e64 s5, s11, v2
    s_and_b32 s6, vcc_lo, s5
    v_cndmask_b32_e64 v2, 0, 1, s6
    v_cmp_ne_u32_e32 vcc_lo, 0, v2
    v_lshl_add_u32 v2, v1, 7, 0x11800
    v_mbcnt_lo_u32_b32 v3, vcc_lo, 0
    v_cmp_gt_u32_e64 s5, 16, v3
    s_and_b32 s6, s5, s6
    s_and_saveexec_b32 s5, s6
    v_lshl_or_b32 v3, v3, 2, v2
    ds_store_b32 v3, v221
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v3, s9, v234
    s_bcnt1_i32_b32 s20, vcc_lo
    v_mov_b32_e32 v137, 0
    v_mov_b32_e32 v136, 0
    v_mov_b32_e32 v135, 0
    v_minmax_i32 v160, v3, s10, 0
    v_mov_b32_e32 v134, 0
    v_mov_b32_e32 v133, 0
    v_mov_b32_e32 v132, 0
    v_mov_b32_e32 v131, 0
    v_mul_hi_u32 v4, 0x38e38e39, v160
    v_cmp_gt_i32_e32 vcc_lo, s8, v3
    v_mov_b32_e32 v130, 0
    s_wait_dscnt 0x0
    v_lshrrev_b32_e32 v154, 2, v4
    v_mul_lo_u32 v4, v154, 18
    v_sub_nc_u32_e32 v170, v160, v4
    s_and_saveexec_b32 s21, vcc_lo
    s_cbranch_execz .L_0e4f8
    v_lshlrev_b32_e32 v3, 2, v224
    v_cmp_gt_u32_e64 s5, s20, v224
    v_lshrrev_b32_e32 v5, 1, v231
    s_wait_loadcnt 0x0
    v_lshlrev_b32_e32 v6, 6, v232
    s_load_b128 s[48:51], s[80:81], 0x470 nv
    v_lshlrev_b32_e32 v4, 1, v224
    v_cndmask_b32_e64 v3, 0, v3, s5
    v_mul_u32_u24_e32 v5, 0x1400, v5
    v_cmp_gt_u32_e64 s5, 8, v224
    s_mul_i32 s6, s11, 0x320000
    v_add_nc_u32_e32 v8, -15, v4
    v_or_b32_e32 v2, v3, v2
    v_and_or_b32 v130, v6, 64, v5
    s_mov_b32 s7, s41
    v_mul_u32_u24_e32 v194, 0xa000, v231
    v_cndmask_b32_e64 v166, v8, v4, s5
    ds_load_b32 v7, v2
    s_wait_kmcnt 0x0
    v_readfirstlane_b32 s29, v199
    s_mul_i32 s22, s11, 0x32000
    s_mov_b32 s23, s41
    v_mov_b32_e32 v131, v195
    v_lshlrev_b32_e32 v132, 2, v166
    v_mov_b32_e32 v209, v195
    s_mov_b32 s8, 0x20000
    s_add_nc_u64 s[56:57], s[6:7], s[48:49]
    s_mul_i32 s7, s29, 0x3000
    v_add_nc_u64_e32 v[2:3], s[56:57], v[194:195]
    s_add_nc_u64 s[58:59], s[22:23], s[50:51]
    s_or_b32 s22, s7, 0xb00
    v_add_nc_u64_e32 v[4:5], s[58:59], v[130:131]
    v_ashrrev_i32_e32 v133, 31, v132

// ==== shared expert: gate/up (1/5) ====
    s_brev_b32 s9, 32
    v_mad_nc_u64_u32 v[2:3], 0x28000, v170, v[2:3]
    s_mov_b32 s10, 0x10000
    s_brev_b32 s11, 32
    v_mad_nc_u64_u32 v[156:157], 0x2800, v170, v[4:5]
    s_wait_dscnt 0x0
    v_mul_hi_i32 v9, 0x55555556, v7
    v_cmp_gt_i32_e64 s5, 0, v7
    s_mov_b32 s12, 1
    s_movk_i32 s13, 0x400
    s_mov_b32 s14, 0x10000
    s_mov_b32 s15, 0
    s_mov_b32 s24, 0x20000
    s_mov_b32 s25, 0x100000
    v_lshrrev_b32_e32 v6, 31, v9
    s_mov_b32 s26, 0x10000
    s_mov_b32 s27, 0x100000
    s_mov_b32 s28, 1
    s_mov_b32 s30, 0x10000
    v_add_nc_u32_e32 v6, v9, v6
    s_mov_b32 s31, 0
    s_mov_b32 s52, 1
    s_mov_b32 s48, 1
    v_lshl_add_u32 v8, v6, 1, v6
    v_cmp_ne_u32_e64 s6, v7, v8
    v_add_nc_u32_e32 v8, -15, v7
    s_and_b32 s5, s5, s6
    s_cmp_lt_u32 s29, 5
    v_subrev_co_ci_u32_e64 v6, null, 0, v6, s5
    v_cmp_lt_i32_e64 s5, 14, v7
    s_cselect_b32 s6, s60, 0x22c00
    s_add_co_i32 s6, s6, s7
    s_cmp_lt_i32 s29, 3
    v_cndmask_b32_e64 v167, v6, v8, s5
    s_cselect_b32 s22, s22, s6
    v_readfirstlane_b32 s7, v3
    v_readfirstlane_b32 s6, v2
    s_mov_b32 s29, 16
    v_mad_nc_i64_i32 v[2:3], 0x1400, v167, s[44:45]
    v_mad_nc_i64_i32 v[134:135], 0xa0, v167, s[46:47]
    s_add_nc_u64 s[50:51], s[6:7], 0x1000
    s_bitset1_b32 s51, 31
    v_add_nc_u64_e32 v[158:159], v[2:3], v[208:209]
    s_add_co_i32 s53, s22, 0x1000
    s_or_b32 s55, s7, 0x80000000
    s_mov_b32 s54, s6
    s_wait_tensorcnt 0xa
    tensor_load_to_lds s[52:55], s[8:15] th:TH_LOAD_NT
    v_nop
    s_add_co_i32 s49, s22, 0x2000
    s_wait_tensorcnt 0xa
    tensor_load_to_lds s[48:51], s[8:15] th:TH_LOAD_NT
    v_nop
    s_add_nc_u64 s[50:51], s[6:7], 0x2000
    s_mov_b32 s48, 1
    v_add_nc_u64_e32 v[136:137], v[156:157], v[132:133]
    s_add_co_i32 s49, s22, 0x3000
    s_bitset1_b32 s51, 31
    s_wait_tensorcnt 0xa
    tensor_load_to_lds s[48:51], s[8:15] th:TH_LOAD_NT
    v_nop
    s_clause 0x3
    global_load_b128 v[114:117], v[158:159], off
    global_load_b128 v[118:121], v[158:159], off offset:32
    global_load_b128 v[122:125], v[158:159], off offset:64
    global_load_b128 v[126:129], v[158:159], off offset:96
    global_load_b32 v152, v[134:135], off
    global_load_b32 v153, v[136:137], off th:TH_LOAD_NT
    s_clause 0x3
    global_load_b128 v[98:101], v[158:159], off offset:128
    global_load_b128 v[102:105], v[158:159], off offset:160
    global_load_b128 v[106:109], v[158:159], off offset:192
    global_load_b128 v[110:113], v[158:159], off offset:224
    global_load_b32 v150, v[134:135], off offset:4
    global_load_b32 v151, v[136:137], off offset:128 th:TH_LOAD_NT
    s_clause 0x3
    global_load_b128 v[82:85], v[158:159], off offset:256
    global_load_b128 v[86:89], v[158:159], off offset:288
    global_load_b128 v[90:93], v[158:159], off offset:320
    global_load_b128 v[94:97], v[158:159], off offset:352
    global_load_b32 v148, v[134:135], off offset:8
    global_load_b32 v149, v[136:137], off offset:256 th:TH_LOAD_NT
    s_clause 0x3
    global_load_b128 v[66:69], v[158:159], off offset:384
    global_load_b128 v[70:73], v[158:159], off offset:416
    global_load_b128 v[74:77], v[158:159], off offset:448
    global_load_b128 v[78:81], v[158:159], off offset:480
    global_load_b32 v146, v[134:135], off offset:12
    global_load_b32 v147, v[136:137], off offset:384 th:TH_LOAD_NT
    s_clause 0x3
    global_load_b128 v[50:53], v[158:159], off offset:512
    global_load_b128 v[54:57], v[158:159], off offset:544
    global_load_b128 v[58:61], v[158:159], off offset:576
    global_load_b128 v[62:65], v[158:159], off offset:608
    global_load_b32 v144, v[134:135], off offset:16
    global_load_b32 v145, v[136:137], off offset:512 th:TH_LOAD_NT
    s_clause 0x3
    global_load_b128 v[34:37], v[158:159], off offset:640
    global_load_b128 v[38:41], v[158:159], off offset:672
    global_load_b128 v[42:45], v[158:159], off offset:704
    global_load_b128 v[46:49], v[158:159], off offset:736
    global_load_b32 v142, v[134:135], off offset:20
    global_load_b32 v143, v[136:137], off offset:640 th:TH_LOAD_NT
    s_clause 0x3
    global_load_b128 v[18:21], v[158:159], off offset:768
    global_load_b128 v[22:25], v[158:159], off offset:800
    global_load_b128 v[26:29], v[158:159], off offset:832
    global_load_b128 v[30:33], v[158:159], off offset:864
    global_load_b32 v140, v[134:135], off offset:24
    global_load_b32 v141, v[136:137], off offset:768 th:TH_LOAD_NT
    s_clause 0x3
    global_load_b128 v[2:5], v[158:159], off offset:896
    global_load_b128 v[6:9], v[158:159], off offset:928
    global_load_b128 v[10:13], v[158:159], off offset:960
    global_load_b128 v[14:17], v[158:159], off offset:992
    global_load_b32 v138, v[134:135], off offset:28
    global_load_b32 v139, v[136:137], off offset:896 th:TH_LOAD_NT
    v_mov_b32_e32 v155, v195
    v_mad_nc_u64_u32 v[162:163], 0x2800, v160, s[58:59]
    s_add_nc_u64 s[6:7], s[56:57], 0x4000
    v_mad_nc_u64_u32 v[160:161], 0x28000, v160, s[6:7]
    v_mul_u64_e32 v[134:135], 0x2d000, v[154:155]
    v_mul_u64_e32 v[136:137], 0x2d0000, v[154:155]
    s_add_nc_u64 s[6:7], s[46:47], 60
    v_add_lshl_u32 v155, v166, v208, 4
    v_add_nc_u64_e32 v[132:133], v[162:163], v[132:133]
    s_mov_b32 s5, 0
    v_add_nc_u64_e32 v[164:165], v[160:161], v[194:195]
    v_mad_nc_i64_i32 v[160:161], 0xa0, v167, s[6:7]
    s_mov_b64 s[6:7], 0
    v_add_nc_u64_e32 v[132:133], v[132:133], v[130:131]
    v_mov_b32_e32 v130, 0
    v_mov_b32_e32 v131, v130
    v_sub_nc_u64_e32 v[162:163], v[132:133], v[134:135]
    v_sub_nc_u64_e32 v[164:165], v[164:165], v[136:137]
    v_mov_b32_e32 v132, v130
    v_mov_b32_e32 v133, v130
    v_mov_b32_e32 v134, v130
    v_mov_b32_e32 v135, v130
    v_mov_b32_e32 v136, v130
    v_mov_b32_e32 v137, v130
    s_branch .L_0df18
.L_0def4:
    v_add_nc_u64_e32 v[160:161], 32, v[160:161]
    v_add_nc_u64_e32 v[164:165], 0x2000, v[164:165]
    s_add_nc_u64 s[6:7], s[6:7], 0x400
    s_add_co_i32 s5, s5, 2
    s_cmp_lg_u32 s6, 0x1000
    s_cbranch_scc0 .L_0e3c4
.L_0df18:
    s_mul_i32 s23, s5, 0xab

// ==== expert choice (top-k of the router scores) ====
    s_wait_tensorcnt 0x2
    s_bfe_u32 s48, s23, 0x70009
    s_mul_i32 s48, s48, 3
    s_sub_co_i32 s48, s5, s48
    s_and_b32 s48, s48, 0xff
    s_lshl_b32 s48, s48, 12
    s_add_co_i32 s57, s48, s53
    v_add_nc_u32_e32 v171, s57, v155
    ds_load_b128 v[172:175], v171
    ds_load_b128 v[176:179], v171 offset:512
    ds_load_b128 v[180:183], v171 offset:1024
    ds_load_b128 v[184:187], v171 offset:1536
    v_add_nc_u64_e32 v[166:167], s[6:7], v[158:159]
    v_add_nc_u64_e32 v[168:169], s[6:7], v[162:163]
    s_wait_loadcnt_dscnt 0x2a02
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[172:179], v[114:129], v[130:137], v153, v152 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x3
    global_load_b128 v[114:117], v[166:167], off offset:1024
    global_load_b128 v[118:121], v[166:167], off offset:1056
    global_load_b128 v[122:125], v[166:167], off offset:1088
    global_load_b128 v[126:129], v[166:167], off offset:1120
    global_load_b32 v152, v[160:161], off offset:-28
    global_load_b32 v153, v[168:169], off offset:1024 th:TH_LOAD_NT
    ds_load_b128 v[172:175], v171 offset:2048
    ds_load_b128 v[176:179], v171 offset:2560
    s_wait_loadcnt_dscnt 0x2a02
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[180:187], v[98:113], v[130:137], v151, v150 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x3
    global_load_b128 v[98:101], v[166:167], off offset:1152
    global_load_b128 v[102:105], v[166:167], off offset:1184
    global_load_b128 v[106:109], v[166:167], off offset:1216
    global_load_b128 v[110:113], v[166:167], off offset:1248
    global_load_b32 v150, v[160:161], off offset:-24
    global_load_b32 v151, v[168:169], off offset:1152 th:TH_LOAD_NT
    ds_load_b128 v[180:183], v171 offset:3072
    ds_load_b128 v[184:187], v171 offset:3584
    s_wait_loadcnt_dscnt 0x2a02
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[172:179], v[82:97], v[130:137], v149, v148 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x3
    global_load_b128 v[82:85], v[166:167], off offset:1280
    global_load_b128 v[86:89], v[166:167], off offset:1312
    global_load_b128 v[90:93], v[166:167], off offset:1344
    global_load_b128 v[94:97], v[166:167], off offset:1376
    global_load_b32 v148, v[160:161], off offset:-20
    global_load_b32 v149, v[168:169], off offset:1280 th:TH_LOAD_NT
    s_wait_loadcnt_dscnt 0x2a00
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[180:187], v[66:81], v[130:137], v147, v146 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x3
    global_load_b128 v[66:69], v[166:167], off offset:1408
    global_load_b128 v[70:73], v[166:167], off offset:1440
    global_load_b128 v[74:77], v[166:167], off offset:1472
    global_load_b128 v[78:81], v[166:167], off offset:1504
    global_load_b32 v146, v[160:161], off offset:-16
    global_load_b32 v147, v[168:169], off offset:1408 th:TH_LOAD_NT
    s_addk_co_i32 s23, 0xab
    s_mov_b64 s[50:51], 0xfffffffffffff000
    s_bfe_u32 s23, s23, 0x70009
    v_nop
    v_nop
    v_nop
    v_add_nc_u64_e32 v[172:173], s[50:51], v[164:165]
    s_mul_i32 s23, s23, 3
    s_mov_b32 s56, 1
    s_sub_co_i32 s23, s5, s23
    s_wait_dscnt 0x0
    s_add_co_i32 s23, s23, 1
    v_readfirstlane_b32 s48, v173
    s_and_b32 s23, s23, 0xff
    s_lshl_b32 s23, s23, 12
    v_readfirstlane_b32 s58, v172
    s_or_b32 s59, s48, 0x80000000
    s_wait_tensorcnt 0xa
    tensor_load_to_lds s[56:59], s[8:15] th:TH_LOAD_NT
    v_nop
    s_add_co_i32 s57, s23, s53
    s_wait_tensorcnt 0x2
    v_add_nc_u32_e32 v171, s57, v155
    ds_load_b128 v[172:175], v171
    ds_load_b128 v[176:179], v171 offset:512
    ds_load_b128 v[180:183], v171 offset:1024
    ds_load_b128 v[184:187], v171 offset:1536
    s_wait_loadcnt_dscnt 0x2a02
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[172:179], v[50:65], v[130:137], v145, v144 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x3
    global_load_b128 v[50:53], v[166:167], off offset:1536
    global_load_b128 v[54:57], v[166:167], off offset:1568
    global_load_b128 v[58:61], v[166:167], off offset:1600
    global_load_b128 v[62:65], v[166:167], off offset:1632
    global_load_b32 v144, v[160:161], off offset:-12
    global_load_b32 v145, v[168:169], off offset:1536 th:TH_LOAD_NT
    ds_load_b128 v[172:175], v171 offset:2048
    ds_load_b128 v[176:179], v171 offset:2560
    s_wait_loadcnt_dscnt 0x2a02
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[180:187], v[34:49], v[130:137], v143, v142 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x3
    global_load_b128 v[34:37], v[166:167], off offset:1664
    global_load_b128 v[38:41], v[166:167], off offset:1696
    global_load_b128 v[42:45], v[166:167], off offset:1728
    global_load_b128 v[46:49], v[166:167], off offset:1760
    global_load_b32 v142, v[160:161], off offset:-8
    global_load_b32 v143, v[168:169], off offset:1664 th:TH_LOAD_NT
    ds_load_b128 v[180:183], v171 offset:3072
    ds_load_b128 v[184:187], v171 offset:3584
    s_wait_loadcnt_dscnt 0x2a02
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[172:179], v[18:33], v[130:137], v141, v140 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x3
    global_load_b128 v[18:21], v[166:167], off offset:1792
    global_load_b128 v[22:25], v[166:167], off offset:1824
    global_load_b128 v[26:29], v[166:167], off offset:1856
    global_load_b128 v[30:33], v[166:167], off offset:1888
    global_load_b32 v140, v[160:161], off offset:-4
    global_load_b32 v141, v[168:169], off offset:1792 th:TH_LOAD_NT
    s_wait_loadcnt_dscnt 0x2a00
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[180:187], v[2:17], v[130:137], v139, v138 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x3
    global_load_b128 v[2:5], v[166:167], off offset:1920
    global_load_b128 v[6:9], v[166:167], off offset:1952
    global_load_b128 v[10:13], v[166:167], off offset:1984
    global_load_b128 v[14:17], v[166:167], off offset:2016
    global_load_b32 v138, v[160:161], off
    global_load_b32 v139, v[168:169], off offset:1920 th:TH_LOAD_NT
    s_wait_dscnt 0x0
    s_mov_b32 s23, -1
    s_cmp_eq_u32 s6, 0xc00
    s_cbranch_scc1 .L_0e388
    v_readfirstlane_b32 s23, v165
    s_mov_b32 s56, 1
    v_readfirstlane_b32 s58, v164
    s_or_b32 s59, s23, 0x80000000
    s_mov_b32 s23, 0
    s_wait_tensorcnt 0xa
    tensor_load_to_lds s[56:59], s[8:15] th:TH_LOAD_NT
    v_nop
.L_0e388:
    s_and_b32 s23, s23, exec_lo
    s_cselect_b32 s23, 1, 0
    s_cmp_lg_u32 s23, 1
    s_cbranch_scc1 .L_0def4
    v_readfirstlane_b32 s23, v157
    s_mov_b32 s56, 1
    v_readfirstlane_b32 s58, v156
    s_or_b32 s59, s23, 0x80000000
    s_wait_tensorcnt 0xa
    tensor_load_to_lds s[56:59], s[24:31] th:TH_LOAD_NT
    v_nop
    s_branch .L_0def4
.L_0e3c4:
    v_add_nc_u32_e32 v160, s49, v155
    v_add3_u32 v155, 0, s22, v155
    s_wait_tensorcnt 0x2
    ds_load_b128 v[156:159], v160
    ds_load_b128 v[160:163], v160 offset:512
    ds_load_b128 v[172:175], v155 offset:13312
    ds_load_b128 v[176:179], v155 offset:13824
    s_wait_loadcnt_dscnt 0x2a02
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[156:163], v[114:129], v[130:137], v153, v152 matrix_a_fmt:MATRIX_FMT_FP4
    ds_load_b128 v[114:117], v155 offset:14336
    ds_load_b128 v[118:121], v155 offset:14848
    s_wait_loadcnt_dscnt 0x2402
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[172:179], v[98:113], v[130:137], v151, v150 matrix_a_fmt:MATRIX_FMT_FP4
    ds_load_b128 v[98:101], v155 offset:15360
    ds_load_b128 v[102:105], v155 offset:15872
    s_wait_loadcnt_dscnt 0x1e02
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[114:121], v[82:97], v[130:137], v149, v148 matrix_a_fmt:MATRIX_FMT_FP4
    s_wait_loadcnt_dscnt 0x1800
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[98:105], v[66:81], v[130:137], v147, v146 matrix_a_fmt:MATRIX_FMT_FP4
    s_wait_tensorcnt 0x0
    ds_load_b128 v[66:69], v155 offset:4096
    ds_load_b128 v[70:73], v155 offset:4608
    ds_load_b128 v[74:77], v155 offset:5120
    ds_load_b128 v[78:81], v155 offset:5632
    s_wait_loadcnt_dscnt 0x1202
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[66:73], v[50:65], v[130:137], v145, v144 matrix_a_fmt:MATRIX_FMT_FP4
    ds_load_b128 v[50:53], v155 offset:6144
    ds_load_b128 v[54:57], v155 offset:6656
    s_wait_loadcnt_dscnt 0xc02
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[74:81], v[34:49], v[130:137], v143, v142 matrix_a_fmt:MATRIX_FMT_FP4
    ds_load_b128 v[34:37], v155 offset:7168
    ds_load_b128 v[38:41], v155 offset:7680
    s_wait_loadcnt_dscnt 0x602
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[50:57], v[18:33], v[130:137], v141, v140 matrix_a_fmt:MATRIX_FMT_FP4
    s_wait_loadcnt_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[34:41], v[2:17], v[130:137], v139, v138 matrix_a_fmt:MATRIX_FMT_FP4
.L_0e4f8:
    s_or_b32 exec_lo, exec_lo, s21
    v_nop
    v_nop
    v_nop
    v_nop
    v_minimum_f32 v3, 0x41200000, v132
    v_minimum_f32 v2, 0x41200000, v130
    v_minimum_f32 v5, 0x41200000, v133
    v_minimum_f32 v4, 0x41200000, v131
    v_permlanex16_b32 v14, v130, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v15, v132, vcc_hi, 0xfedcba98
    s_wait_loadcnt 0x0
    v_pk_mul_f32 v[6:7], v[2:3], s[68:69] op_sel_hi:[1,0]
    v_permlanex16_b32 v18, v131, vcc_hi, 0xfedcba98
    v_pk_mul_f32 v[8:9], v[4:5], s[68:69] op_sel_hi:[1,0]
    v_permlanex16_b32 v19, v133, vcc_hi, 0xfedcba98
    v_minimummaximum_f32 v15, v15, 0x41200000, s61
    v_exp_f32_e32 v10, v6
    v_nop
    v_minimum_f32 v6, 0x41200000, v134
    v_exp_f32_e32 v11, v7
    v_nop
    v_minimum_f32 v7, 0x41200000, v136
    v_exp_f32_e32 v12, v8
    v_nop
    v_minimum_f32 v8, 0x41200000, v135
    v_exp_f32_e32 v13, v9
    v_nop
    v_minimum_f32 v9, 0x41200000, v137
    v_add_f32_e32 v10, 1.0, v10
    v_minimummaximum_f32 v14, v14, 0x41200000, s61
    v_add_f32_e32 v11, 1.0, v11
    v_minimummaximum_f32 v19, v19, 0x41200000, s61
    v_add_f32_e32 v16, 1.0, v12
    v_rcp_f32_e32 v10, v10
    v_add_f32_e32 v17, 1.0, v13
    v_rcp_f32_e32 v11, v11
    v_pk_mul_f32 v[12:13], v[6:7], s[68:69] op_sel_hi:[1,0]
    v_rcp_f32_e32 v16, v16
    v_minimummaximum_f32 v18, v18, 0x41200000, s61
    v_rcp_f32_e32 v17, v17
    s_min_u32 s5, s20, 16
    v_exp_f32_e32 v12, v12
    v_cmp_gt_u32_e64 s5, s5, v221
    v_pk_mul_f32 v[2:3], v[2:3], v[10:11]
    v_pk_mul_f32 v[10:11], v[8:9], s[68:69] op_sel_hi:[1,0]
    v_exp_f32_e32 v13, v13
    v_pk_mul_f32 v[4:5], v[4:5], v[16:17]
    v_pk_mul_f32 v[2:3], v[14:15], v[2:3]
    v_exp_f32_e32 v10, v10
    v_add_f32_e32 v12, 1.0, v12
    v_exp_f32_e32 v11, v11
    v_permlanex16_b32 v16, v137, vcc_hi, 0xfedcba98
    v_add_f32_e32 v13, 1.0, v13
    v_cvt_pk_bf16_f32 v14, v2, v3
    v_pk_mul_f32 v[2:3], v[18:19], v[4:5]
    v_rcp_f32_e32 v4, v12
    v_add_f32_e32 v10, 1.0, v10
    v_rcp_f32_e32 v5, v13
    v_add_f32_e32 v11, 1.0, v11
    v_cvt_pk_bf16_f32 v15, v2, v3
    v_permlanex16_b32 v12, v134, vcc_hi, 0xfedcba98
    v_rcp_f32_e32 v2, v10
    v_permlanex16_b32 v13, v136, vcc_hi, 0xfedcba98
    v_rcp_f32_e32 v3, v11
    v_permlanex16_b32 v17, v135, vcc_hi, 0xfedcba98
    v_pk_mul_f32 v[6:7], v[6:7], v[4:5]
    v_minimummaximum_f32 v10, v12, 0x41200000, s61
    v_minimummaximum_f32 v11, v13, 0x41200000, s61
    v_minimummaximum_f32 v13, v16, 0x41200000, s61
    v_minimummaximum_f32 v12, v17, 0x41200000, s61
    v_lshlrev_b32_e32 v4, 16, v14
    v_pk_mul_f32 v[8:9], v[8:9], v[2:3]
    v_lshlrev_b32_e32 v2, 16, v15
    v_pk_mul_f32 v[6:7], v[6:7], v[10:11]
    v_and_b32_e32 v5, 0xffff0000, v14
    v_and_b32_e32 v3, 0xffff0000, v15
    v_pk_mul_f32 v[8:9], v[8:9], v[12:13]
    v_maximum3_f32 v10, |v4|, 0, |v2|
    v_cvt_pk_bf16_f32 v7, v6, v7
    v_lshlrev_b32_e32 v11, 2, v233
    s_and_b32 s6, vcc_lo, s5
    v_cvt_pk_bf16_f32 v9, v8, v9
    v_maximum3_f32 v10, v10, |v5|, |v3|
    v_lshlrev_b32_e32 v6, 16, v7
    v_and_b32_e32 v7, 0xffff0000, v7
    v_add3_u32 v11, 0, v11, 0x11800
    v_lshlrev_b32_e32 v8, 16, v9
    v_and_b32_e32 v9, 0xffff0000, v9
    v_maximum3_f32 v10, v10, |v6|, |v8|
    v_maximum3_f32 v10, v10, |v7|, |v9|
    ds_store_b32 v11, v10
    s_wait_asynccnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s5, s6
    s_cbranch_execz .L_0e9d4
    v_lshlrev_b32_e32 v10, 7, v232
    s_load_b64 s[6:7], s[36:37], 0xd0 nv
    v_mul_lo_u32 v194, 0x48, v170
    v_mad_u32 v19, v154, 5, v221
    v_and_or_b32 v10, 0x600, v10, v223
    v_add_nc_u32_e32 v10, 0, v10
    v_add_nc_u32_e32 v11, 0x11800, v10
    v_add_nc_u32_e32 v12, 0x11880, v10
    v_add_nc_u32_e32 v13, 0x11900, v10
    v_add_nc_u32_e32 v10, 0x11980, v10
    ds_load_b32 v11, v11
    ds_load_b32 v12, v12
    ds_load_b32 v13, v13
    ds_load_b32 v10, v10
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[16:17], s[6:7], v[194:195]
    v_lshlrev_b32_e32 v194, 4, v231
    s_wait_dscnt 0x1
    v_maximum3_f32 v11, v11, v12, v13
    s_wait_dscnt 0x0
    v_maximum3_f32 v10, v11, v10, 0x2edbe6ff
    v_div_scale_f32 v11, null, 0x43e00000, 0x43e00000, v10
    v_div_scale_f32 v14, vcc_lo, v10, 0x43e00000, v10
    v_rcp_f32_e32 v12, v11
    v_nop
    v_fma_f32 v13, -v11, v12, 1.0
    v_fmac_f32_e32 v12, v13, v12
    v_mul_f32_e32 v13, v14, v12
    v_fma_f32 v15, -v11, v13, v14
    v_fmac_f32_e32 v13, v15, v12
    v_mov_b32_e32 v15, s18
    v_fma_f32 v11, -v11, v13, v14
    v_div_fmas_f32 v11, v11, v12, v13
    v_mov_b16_e32 v12.h, 0
    v_mov_b32_e32 v13, s18
    v_div_fixup_f32 v10, v11, 0x43e00000, v10
    v_mov_b16_e32 v14.l, v12.h
    v_mov_b16_e32 v14.h, v12.h

// ==== shared expert: gate/up (2/5) ====
    v_mov_b16_e32 v12.l, v12.h
    v_and_b32_e32 v11, 0x7fffff, v10
    v_bfe_u32 v10, v10, 23, 8
    v_cmp_ne_u32_e32 vcc_lo, 0, v11
    v_add_co_ci_u32_e64 v10, null, 0, v10, vcc_lo
    v_cmp_eq_u32_e32 vcc_lo, 0, v231
    v_med3_u32 v10, v10, 1, 0xfe
    v_lshlrev_b32_e32 v11, 23, v10
    v_sub_nc_u32_e32 v18, 0x7f000000, v11
    v_pk_mul_f32 v[20:21], v[18:19], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[2:3], v[18:19], v[2:3] op_sel_hi:[0,1]
    v_mad_nc_u64_u32 v[4:5], 0x510, v19, v[16:17]
    v_pk_mul_f32 v[6:7], v[18:19], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[18:19], v[8:9] op_sel_hi:[0,1]
    v_maximumminimum_f32 v11, v21, s104, 0x43e00000
    v_maximumminimum_f32 v16, v20, s104, 0x43e00000
    v_maximumminimum_f32 v17, v3, s104, 0x43e00000
    v_maximumminimum_f32 v18, v2, s104, 0x43e00000
    v_maximumminimum_f32 v7, v7, s104, 0x43e00000
    v_maximumminimum_f32 v6, v6, s104, 0x43e00000
    v_maximumminimum_f32 v8, v8, s104, 0x43e00000
    v_maximumminimum_f32 v9, v9, s104, 0x43e00000
    v_add_nc_u64_e32 v[2:3], v[4:5], v[194:195]
    v_cvt_pk_fp8_f32 v14.l, v16, v18
    v_cvt_pk_fp8_f32 v14.h, v11, v17 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v12.l, v6, v8
    v_cvt_pk_fp8_f32 v12.h, v7, v9 op_sel:[0,0,1]
    s_clause 0x1
    global_store_b64 v[2:3], v[14:15], off scope:SCOPE_SYS
    global_store_b64 v[2:3], v[12:13], off offset:8 scope:SCOPE_SYS
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_0e9d4
    v_mov_b32_e32 v11, s18
    global_store_b64 v[4:5], v[10:11], off offset:64 scope:SCOPE_SYS
.L_0e9d4:
    s_or_b32 exec_lo, exec_lo, s5
    s_cmp_lt_i32 s17, 0xb8
    s_cbranch_scc1 .L_0f598
    v_readfirstlane_b32 s5, v199
    s_addk_co_i32 s17, 0xff58
    v_mul_u32_u24_e32 v18, 20, v1
    s_lshr_b32 s6, s17, 2
    v_mul_u32_u24_e32 v2, 5, v1
    s_mulk_i32 s6, 0xa0
    s_mul_i32 s8, s5, 0x3000
    s_ashr_i32 s7, s6, 31
    s_or_b32 s9, s8, 0xb00
    s_cmp_lt_u32 s5, 5
    s_mul_u64 s[6:7], s[6:7], 0x880
    s_cselect_b32 s10, s60, 0x22c00
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[6:7], s[94:95], s[6:7]
    s_add_co_i32 s10, s10, s8
    s_cmp_lt_i32 s5, 3
    v_mov_b32_e32 v3, v195
    s_cselect_b32 s5, s9, s10
    s_and_b32 s8, s19, 3
    v_mov_b32_e32 v5, v195
    v_or_b32_e32 v4, s8, v18
    v_lshl_or_b32 v19, v2, 2, s8
    v_lshlrev_b32_e32 v20, 4, v226
    v_mov_b32_e32 v11, v195
    v_mov_b32_e32 v9, v195
    v_mul_u32_u24_e32 v194, 0x880, v4
    v_add_nc_u32_e32 v2, 4, v19
    s_add_co_i32 s9, s5, 0x1800
    s_add_co_i32 s10, s5, 0x2100
    v_or_b32_e32 v25, s9, v20
    v_add_nc_u64_e32 v[6:7], s[6:7], v[194:195]
    v_lshlrev_b32_e32 v194, 4, v221
    v_mul_u32_u24_e32 v10, 0x880, v2
    s_add_co_i32 s11, s5, 0x2a00
    s_add_co_i32 s8, s5, 0x3300
    v_mov_b32_e32 v209, v195
    v_or_b32_e32 v2, 0x200, v194
    v_add_nc_u32_e32 v22, s5, v194
    v_or_b32_e32 v4, 0x400, v194
    v_add_nc_u64_e32 v[12:13], v[6:7], v[194:195]
    v_add3_u32 v21, 0x1000, s5, v194
    v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    v_add3_u32 v23, 0x1200, 0, v22
    v_add_nc_u64_e32 v[16:17], v[4:5], v[6:7]
    v_add3_u32 v24, 0x1400, 0, v22
    v_or_b32_e32 v8, 0x600, v194
    global_load_async_to_lds_b128 v21, v[12:13], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v23, v[14:15], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v24, v[16:17], off th:TH_LOAD_NT
    v_or_b32_e32 v12, 0x800, v20
    v_mov_b32_e32 v13, v195
    v_add_nc_u64_e32 v[10:11], s[6:7], v[10:11]
    v_add_nc_u64_e32 v[14:15], v[8:9], v[6:7]
    v_add3_u32 v24, 0x1600, 0, v22
    v_add3_u32 v26, 0x1900, 0, v22
    v_add_nc_u64_e32 v[6:7], v[6:7], v[12:13]
    v_add3_u32 v58, 0x2200, 0, v22
    v_add_nc_u64_e32 v[16:17], v[10:11], v[194:195]
    global_load_async_to_lds_b128 v24, v[14:15], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v25, v[6:7], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v26, v[16:17], off th:TH_LOAD_NT
    v_add_nc_u32_e32 v16, 8, v19
    v_add_nc_u64_e32 v[6:7], v[2:3], v[10:11]
    v_add3_u32 v24, 0x1b00, 0, v22
    v_add_nc_u64_e32 v[14:15], v[4:5], v[10:11]
    v_mov_b32_e32 v17, v195
    v_mul_u32_u24_e32 v16, 0x880, v16
    v_add3_u32 v25, 0x1d00, 0, v22
    global_load_async_to_lds_b128 v24, v[6:7], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v25, v[14:15], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[6:7], s[6:7], v[16:17]
    v_add_nc_u64_e32 v[14:15], v[8:9], v[10:11]
    v_add3_u32 v24, 0x1f00, 0, v22
    v_add_nc_u64_e32 v[10:11], v[10:11], v[12:13]
    v_or_b32_e32 v25, s10, v20
    v_add3_u32 v98, 0x2b00, 0, v22
    v_add_nc_u64_e32 v[16:17], v[6:7], v[194:195]
    global_load_async_to_lds_b128 v24, v[14:15], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v25, v[10:11], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v58, v[16:17], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[10:11], v[2:3], v[6:7]
    v_add3_u32 v16, 0x2400, 0, v22
    v_add_nc_u32_e32 v17, 12, v19
    v_add_nc_u64_e32 v[14:15], v[4:5], v[6:7]
    v_add3_u32 v24, 0x2600, 0, v22
    v_or_b32_e32 v25, s8, v20
    global_load_async_to_lds_b128 v16, v[10:11], off th:TH_LOAD_NT
    v_mul_u32_u24_e32 v10, 0x880, v17
    v_mov_b32_e32 v11, v195
    global_load_async_to_lds_b128 v24, v[14:15], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[14:15], v[8:9], v[6:7]
    v_add_nc_u32_e32 v16, 0x1600, v23
    v_add_nc_u64_e32 v[10:11], s[6:7], v[10:11]
    v_add_nc_u64_e32 v[6:7], v[6:7], v[12:13]
    v_or_b32_e32 v17, s11, v20
    v_add3_u32 v24, 0x3100, 0, v22
    global_load_async_to_lds_b128 v16, v[14:15], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[14:15], v[10:11], v[194:195]
    global_load_async_to_lds_b128 v17, v[6:7], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[6:7], v[2:3], v[10:11]
    v_add3_u32 v16, 0x2d00, 0, v22
    v_add_nc_u32_e32 v17, 16, v19
    global_load_async_to_lds_b128 v98, v[14:15], off th:TH_LOAD_NT
    v_add3_u32 v19, 0x2f00, 0, v22
    global_load_async_to_lds_b128 v16, v[6:7], off th:TH_LOAD_NT
    v_mul_u32_u24_e32 v16, 0x880, v17
    v_mov_b32_e32 v17, v195
    v_add_nc_u64_e32 v[6:7], v[4:5], v[10:11]
    v_add_nc_u64_e32 v[14:15], v[8:9], v[10:11]
    v_add_nc_u64_e32 v[10:11], v[10:11], v[12:13]
    global_load_async_to_lds_b128 v19, v[6:7], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v24, v[14:15], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v25, v[10:11], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[16:17], s[6:7], v[16:17]
    v_add3_u32 v99, 0x3400, 0, v22
    v_add_nc_u32_e32 v10, 0x2400, v23
    v_add_nc_u32_e32 v11, 0x2600, v23
    s_addk_co_i32 s5, 0x3c00
    v_mad_u32_u24 v14, v221, 48, v21
    v_add_nc_u64_e32 v[6:7], v[16:17], v[194:195]
    v_add_nc_u64_e32 v[2:3], v[2:3], v[16:17]
    v_add_nc_u64_e32 v[4:5], v[4:5], v[16:17]

// ==== experts: gate/up (1/2) ====
    global_load_async_to_lds_b128 v99, v[6:7], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v10, v[2:3], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v11, v[4:5], off th:TH_LOAD_NT
    v_mad_co_u64_u32 v[6:7], null, 0x1400, v227, s[44:45]
    v_add_nc_u64_e32 v[2:3], v[8:9], v[16:17]
    v_or_b32_e32 v9, s5, v20
    v_mad_co_u64_u32 v[20:21], null, 0xa0, v227, s[46:47]
    v_mul_u32_u24_e32 v194, 0x280, v1
    v_add_nc_u32_e32 v8, 0x2800, v23
    v_add_nc_u64_e32 v[4:5], v[16:17], v[12:13]
    v_mov_b32_e32 v19, v195
    v_add_nc_u64_e32 v[10:11], v[6:7], v[208:209]
    v_or_b32_e32 v22, s9, v223
    global_load_async_to_lds_b128 v8, v[2:3], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[132:133], v[20:21], v[18:19]
    global_load_async_to_lds_b128 v9, v[4:5], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[130:131], v[10:11], v[194:195]
    s_wait_asynccnt 0x14
    ds_load_b128 v[2:5], v14
    ds_load_b128 v[6:9], v14 offset:16
    ds_load_b128 v[10:13], v14 offset:32
    ds_load_b128 v[14:17], v14 offset:48
    ds_load_b32 v122, v22
    s_wait_dscnt 0x0
    s_clause 0x1
    global_load_b128 v[18:21], v[130:131], off
    global_load_b128 v[22:25], v[130:131], off offset:32
    v_mad_u32_u24 v46, v221, 48, v26
    s_clause 0x1
    global_load_b128 v[26:29], v[130:131], off offset:64
    global_load_b128 v[30:33], v[130:131], off offset:96
    global_load_b32 v123, v[132:133], off
    s_wait_asynccnt 0xf
    v_or_b32_e32 v50, s10, v223
    ds_load_b128 v[34:37], v46
    ds_load_b128 v[38:41], v46 offset:16
    ds_load_b128 v[42:45], v46 offset:32
    ds_load_b128 v[46:49], v46 offset:48
    ds_load_b32 v124, v50
    s_wait_dscnt 0x0
    s_clause 0x1
    global_load_b128 v[50:53], v[130:131], off offset:128
    global_load_b128 v[54:57], v[130:131], off offset:160
    v_mad_u32_u24 v78, v221, 48, v58
    s_clause 0x1
    global_load_b128 v[58:61], v[130:131], off offset:192
    global_load_b128 v[62:65], v[130:131], off offset:224
    global_load_b32 v125, v[132:133], off offset:4
    s_wait_asynccnt 0xa
    v_or_b32_e32 v82, s11, v223
    ds_load_b128 v[66:69], v78
    ds_load_b128 v[70:73], v78 offset:16
    ds_load_b128 v[74:77], v78 offset:32
    ds_load_b128 v[78:81], v78 offset:48
    ds_load_b32 v126, v82
    s_wait_dscnt 0x0
    s_clause 0x3
    global_load_b128 v[82:85], v[130:131], off offset:256
    global_load_b128 v[86:89], v[130:131], off offset:288
    global_load_b128 v[90:93], v[130:131], off offset:320
    global_load_b128 v[94:97], v[130:131], off offset:352
    global_load_b32 v127, v[132:133], off offset:8
    v_mad_u32_u24 v110, v221, 48, v98
    v_or_b32_e32 v114, s8, v223
    s_wait_asynccnt 0x5
    v_mad_u32_u24 v134, v221, 48, v99
    ds_load_b128 v[98:101], v110
    ds_load_b128 v[102:105], v110 offset:16
    ds_load_b128 v[106:109], v110 offset:32
    ds_load_b128 v[110:113], v110 offset:48
    ds_load_b32 v128, v114
    s_wait_dscnt 0x0
    v_or_b32_e32 v129, s5, v223
    s_mov_b32 s5, exec_lo
    s_wait_loadcnt_dscnt 0xa0f
    v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[2:17], v[18:33], 0, v122, v123
    s_clause 0x3
    global_load_b128 v[18:21], v[130:131], off offset:384
    global_load_b128 v[22:25], v[130:131], off offset:416
    global_load_b128 v[26:29], v[130:131], off offset:448
    global_load_b128 v[30:33], v[130:131], off offset:480
    global_load_b32 v122, v[132:133], off offset:12
    s_wait_asynccnt 0x0
    ds_load_b128 v[2:5], v134
    ds_load_b128 v[6:9], v134 offset:16
    s_wait_loadcnt_dscnt 0xa0c
    v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[34:49], v[50:65], v[114:121], v124, v125
    ds_load_b128 v[10:13], v134 offset:32
    ds_load_b128 v[14:17], v134 offset:48
    ds_load_b32 v50, v129
    s_wait_dscnt 0x0
    s_clause 0x3
    global_load_b128 v[34:37], v[130:131], off offset:512
    global_load_b128 v[38:41], v[130:131], off offset:544
    global_load_b128 v[42:45], v[130:131], off offset:576
    global_load_b128 v[46:49], v[130:131], off offset:608
    global_load_b32 v51, v[132:133], off offset:16
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_wait_loadcnt_dscnt 0xa0a
    v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[66:81], v[82:97], v[114:121], v126, v127
    s_wait_loadcnt_dscnt 0x505
    v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[98:113], v[18:33], v[114:121], v128, v122
    v_nop
    v_nop
    v_nop
    v_nop
    v_add_nc_u32_e32 v18, 0x11800, v225
    s_wait_loadcnt_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[2:17], v[34:49], v[114:121], v50, v51
    v_add_nc_u32_e32 v19, 0x11810, v225
    ds_store_b128 v18, v[114:117]
    ds_store_b128 v19, v[118:121]
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 0, v1
    s_cbranch_execz .L_0f594
    v_nop
    v_nop
    v_lshlrev_b32_e32 v2, 5, v221
    v_cmp_gt_u32_e32 vcc_lo, 5, v221
    v_or_b32_e32 v3, 0x11800, v2
    v_or_b32_e32 v6, 0x11810, v2
    v_or_b32_e32 v10, 0x400, v2
    ds_load_b128 v[2:5], v3
    ds_load_b128 v[6:9], v6
    v_add_nc_u32_e32 v56, 0x11800, v10
    v_add_nc_u32_e32 v57, 0x11810, v10
    ds_load_b128 v[10:13], v56
    ds_load_b128 v[14:17], v57
    ds_load_b128 v[18:21], v56 offset:1024
    ds_load_b128 v[22:25], v57 offset:1024
    ds_load_b128 v[26:29], v56 offset:2048
    ds_load_b128 v[30:33], v56 offset:3072
    ds_load_b128 v[34:37], v57 offset:2048
    ds_load_b128 v[38:41], v57 offset:3072
    ds_load_b128 v[42:45], v56 offset:4096
    ds_load_b128 v[46:49], v56 offset:5120
    s_wait_dscnt 0xb
    v_pk_add_f32 v[2:3], v[2:3], 0 op_sel_hi:[1,0]
    v_pk_add_f32 v[50:51], v[4:5], 0 op_sel_hi:[1,0]
    s_wait_dscnt 0xa
    v_pk_add_f32 v[52:53], v[6:7], 0 op_sel_hi:[1,0]
    v_pk_add_f32 v[54:55], v[8:9], 0 op_sel_hi:[1,0]
    s_wait_dscnt 0x9
    v_pk_add_f32 v[10:11], v[2:3], v[10:11]
    v_pk_add_f32 v[50:51], v[50:51], v[12:13]
    s_wait_dscnt 0x8
    v_pk_add_f32 v[14:15], v[52:53], v[14:15]
    v_pk_add_f32 v[16:17], v[54:55], v[16:17]
    ds_load_b128 v[2:5], v57 offset:4096
    ds_load_b128 v[6:9], v57 offset:5120
    s_wait_dscnt 0x9
    v_pk_add_f32 v[18:19], v[10:11], v[18:19]
    v_pk_add_f32 v[20:21], v[50:51], v[20:21]
    s_wait_dscnt 0x8
    v_pk_add_f32 v[22:23], v[14:15], v[22:23]
    v_pk_add_f32 v[24:25], v[16:17], v[24:25]
    ds_load_b128 v[10:13], v56 offset:6144
    s_wait_dscnt 0x8
    v_pk_add_f32 v[18:19], v[18:19], v[26:27]
    ds_load_b128 v[14:17], v57 offset:6144
    v_pk_add_f32 v[20:21], v[20:21], v[28:29]
    s_wait_dscnt 0x7
    v_pk_add_f32 v[22:23], v[22:23], v[34:35]
    v_pk_add_f32 v[24:25], v[24:25], v[36:37]
    v_pk_add_f32 v[18:19], v[18:19], v[30:31]
    v_pk_add_f32 v[20:21], v[20:21], v[32:33]
    s_wait_dscnt 0x6
    v_pk_add_f32 v[22:23], v[22:23], v[38:39]
    v_pk_add_f32 v[24:25], v[24:25], v[40:41]
    s_wait_dscnt 0x5
    v_pk_add_f32 v[18:19], v[18:19], v[42:43]
    v_pk_add_f32 v[20:21], v[20:21], v[44:45]
    s_wait_dscnt 0x3
    v_pk_add_f32 v[2:3], v[22:23], v[2:3]
    v_pk_add_f32 v[4:5], v[24:25], v[4:5]
    v_pk_add_f32 v[18:19], v[18:19], v[46:47]
    v_pk_add_f32 v[20:21], v[20:21], v[48:49]
    s_wait_dscnt 0x2
    v_pk_add_f32 v[6:7], v[2:3], v[6:7]
    v_pk_add_f32 v[8:9], v[4:5], v[8:9]
    s_wait_dscnt 0x1
    v_pk_add_f32 v[2:3], v[18:19], v[10:11]
    v_pk_add_f32 v[4:5], v[20:21], v[12:13]
    s_wait_dscnt 0x0
    v_pk_add_f32 v[6:7], v[6:7], v[14:15]
    v_pk_add_f32 v[8:9], v[8:9], v[16:17]
    v_permlanex16_b32 v10, v2, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v12, v3, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v14, v4, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v15, v5, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v11, v6, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v13, v7, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v16, v8, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v17, v9, vcc_hi, 0xfedcba98
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_0f594
    v_minimum_f32 v9, 0x41200000, v9
    v_minimum_f32 v8, 0x41200000, v8
    v_minimum_f32 v7, 0x41200000, v7
    v_minimum_f32 v6, 0x41200000, v6
    v_minimum_f32 v5, 0x41200000, v5
    v_minimum_f32 v4, 0x41200000, v4
    v_pk_mul_f32 v[18:19], v[8:9], s[68:69] op_sel_hi:[1,0]
    v_minimum_f32 v3, 0x41200000, v3
    v_minimum_f32 v2, 0x41200000, v2
    v_pk_mul_f32 v[20:21], v[6:7], s[68:69] op_sel_hi:[1,0]
    v_minimummaximum_f32 v17, v17, 0x41200000, s61
    v_exp_f32_e32 v24, v19
    v_minimummaximum_f32 v16, v16, 0x41200000, s61
    v_exp_f32_e32 v25, v18
    v_nop
    v_pk_mul_f32 v[18:19], v[4:5], s[68:69] op_sel_hi:[1,0]
    v_pk_mul_f32 v[22:23], v[2:3], s[68:69] op_sel_hi:[1,0]
    v_exp_f32_e32 v21, v21
    v_minimummaximum_f32 v15, v15, 0x41200000, s61
    v_exp_f32_e32 v20, v20
    v_minimummaximum_f32 v14, v14, 0x41200000, s61
    v_exp_f32_e32 v26, v19
    v_nop
    v_add_f32_e32 v19, 1.0, v24
    v_add_f32_e32 v24, 1.0, v25
    v_exp_f32_e32 v25, v18
    v_minimummaximum_f32 v13, v13, 0x41200000, s61
    v_exp_f32_e32 v23, v23
    s_lshl_b32 s6, s17, 2
    v_exp_f32_e32 v22, v22
    v_add_f32_e32 v25, 1.0, v25
    v_rcp_f32_e32 v19, v19
    v_add_f32_e32 v23, 1.0, v23
    v_rcp_f32_e32 v18, v24
    v_nop
    v_add_f32_e32 v24, 1.0, v21
    v_add_f32_e32 v21, 1.0, v26
    v_add_f32_e32 v22, 1.0, v22
    v_pk_mul_f32 v[8:9], v[8:9], v[18:19]
    v_rcp_f32_e32 v19, v21
    v_pk_mul_f32 v[8:9], v[8:9], v[16:17]
    v_rcp_f32_e32 v18, v25
    v_nop
    v_add_f32_e32 v25, 1.0, v20
    v_rcp_f32_e32 v21, v23
    v_minimummaximum_f32 v17, v12, 0x41200000, s61
    v_rcp_f32_e32 v20, v22
    v_minimummaximum_f32 v16, v10, 0x41200000, s61
    v_rcp_f32_e32 v23, v24
    v_minimummaximum_f32 v12, v11, 0x41200000, s61
    v_rcp_f32_e32 v22, v25
    v_pk_mul_f32 v[4:5], v[4:5], v[18:19]
    v_cvt_pk_bf16_f32 v8, v8, v9
    v_pk_mul_f32 v[2:3], v[2:3], v[20:21]
    v_pk_mul_f32 v[4:5], v[4:5], v[14:15]
    v_pk_mul_f32 v[6:7], v[6:7], v[22:23]
    v_pk_mul_f32 v[2:3], v[2:3], v[16:17]
    v_cvt_pk_bf16_f32 v10, v4, v5
    v_pk_mul_f32 v[4:5], v[6:7], v[12:13]
    v_cvt_pk_bf16_f32 v2, v2, v3
    v_and_b32_e32 v3, 0xffff0000, v10
    v_and_b32_e32 v6, 0xffff, v10
    v_cvt_pk_bf16_f32 v4, v4, v5
    v_and_b32_e32 v5, 0xffff0000, v2
    v_and_b32_e32 v7, 0xffff, v2
    v_mad_u32_u24 v10, 0x120, v221, s6
    v_or_b32_e32 v2, v3, v6
    v_and_b32_e32 v6, 0xffff0000, v8
    v_and_b32_e32 v9, 0xffff0000, v4
    v_and_b32_e32 v8, 0xffff, v8
    v_and_b32_e32 v11, 0xffff, v4
    v_or_b32_e32 v4, v5, v7
    v_mov_b32_e32 v5, s18
    v_mov_b32_e32 v3, s18
    v_or_b32_e32 v6, v6, v8
    v_or_b32_e32 v8, v9, v11
    v_mov_b32_e32 v9, s18
    v_mov_b32_e32 v7, s18
    s_clause 0x3
    global_store_b64 v10, v[4:5], s[92:93] scale_offset scope:SCOPE_SYS
    global_store_b64 v10, v[2:3], s[92:93] offset:8 scale_offset scope:SCOPE_SYS
    global_store_b64 v10, v[8:9], s[92:93] offset:16 scale_offset scope:SCOPE_SYS
    global_store_b64 v10, v[6:7], s[92:93] offset:24 scale_offset scope:SCOPE_SYS
.L_0f594:
    s_or_b32 exec_lo, exec_lo, s5
.L_0f598:
    s_mov_b32 s6, 0
.L_0f59c:
    s_and_b32 vcc_lo, exec_lo, s6
    s_cbranch_vccz .L_13254
    v_cmp_eq_u32_e64 s5, 0, v1
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    s_and_saveexec_b32 s9, s5
    s_cbranch_execz .L_0f748
    s_clause 0x4
    global_load_b64 v[2:3], v221, s[88:89] scale_offset scope:SCOPE_SYS
    global_load_b64 v[4:5], v221, s[88:89] offset:256 scale_offset scope:SCOPE_SYS
    global_load_b64 v[6:7], v221, s[88:89] offset:512 scale_offset scope:SCOPE_SYS
    global_load_b64 v[8:9], v221, s[88:89] offset:768 scale_offset scope:SCOPE_SYS
    global_load_b64 v[10:11], v221, s[88:89] offset:1024 scale_offset scope:SCOPE_SYS
    s_wait_loadcnt 0x4
    v_cmp_ne_u32_e32 vcc_lo, s87, v3
    s_wait_loadcnt 0x3
    v_cmp_ne_u32_e64 s6, s87, v5
    s_wait_loadcnt 0x2
    v_cmp_ne_u32_e64 s7, s87, v7
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e64 s8, s87, v9
    s_or_b32 s6, vcc_lo, s6
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s87, v11
    s_or_b32 s6, s6, s7
    s_or_b32 s6, s6, s8
    s_or_b32 s6, s6, vcc_lo
    s_and_b32 exec_lo, exec_lo, s6
    s_cbranch_execz .L_0f748
    v_lshlrev_b32_e32 v194, 3, v221
    s_mov_b64 s[10:11], 0
    s_mov_b32 s12, 0
    v_add_nc_u64_e32 v[2:3], s[88:89], v[194:195]
.L_0f670:
    v_cmp_gt_u64_e64 s6, 0x1388, s[10:11]
    s_sleep 1
    s_and_b32 vcc_lo, exec_lo, s6
    s_cbranch_vccz .L_0f734
.L_0f688:
    s_clause 0x4
    global_load_b64 v[4:5], v[2:3], off scope:SCOPE_SYS
    global_load_b64 v[6:7], v[2:3], off offset:256 scope:SCOPE_SYS
    global_load_b64 v[8:9], v[2:3], off offset:512 scope:SCOPE_SYS
    global_load_b64 v[10:11], v[2:3], off offset:768 scope:SCOPE_SYS
    global_load_b64 v[12:13], v[2:3], off offset:1024 scope:SCOPE_SYS
    s_wait_loadcnt 0x4
    v_cmp_eq_u32_e32 vcc_lo, s87, v5
    s_wait_loadcnt 0x3
    v_cmp_eq_u32_e64 s6, s87, v7
    s_wait_loadcnt 0x2
    v_cmp_eq_u32_e64 s7, s87, v9
    s_wait_loadcnt 0x1
    v_cmp_eq_u32_e64 s8, s87, v11
    s_and_b32 s6, vcc_lo, s6
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s87, v13
    s_and_b32 s6, s6, s7
    v_cmp_lt_u64_e64 s7, 0x16e35e, s[10:11]
    s_and_b32 s6, s6, s8
    s_add_nc_u64 s[10:11], s[10:11], 1
    s_and_b32 s6, s6, vcc_lo
    s_or_b32 s6, s7, s6
    s_and_b32 s6, exec_lo, s6
    s_or_b32 s12, s6, s12
    s_and_not1_b32 exec_lo, exec_lo, s12
    s_cbranch_execnz .L_0f670
    s_branch .L_0f748
.L_0f734:
    s_sleep 0x7f
    s_sleep 0x7f
    s_sleep 0x7f
    s_sleep 0x7f
    s_branch .L_0f688
.L_0f748:
    s_or_b32 exec_lo, exec_lo, s9
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_mov_b32 s6, exec_lo
    s_barrier_wait 1
    v_cmpx_gt_u32_e32 5, v1
    s_cbranch_execz .L_0f868
    v_lshlrev_b32_e32 v2, 10, v221
    v_cmp_eq_u32_e32 vcc_lo, 0, v221
    v_lshl_or_b32 v2, v1, 7, v2
    v_or_b32_e32 v3, 0x64, v2
    v_or_b32_e32 v4, 0x8064, v2
    v_or_b32_e32 v5, 0x10064, v2
    v_or_b32_e32 v6, 0x18064, v2
    v_or_b32_e32 v2, 0x20064, v2
    global_load_b32 v3, v3, s[90:91]
    global_load_b32 v4, v4, s[90:91]
    global_load_b32 v5, v5, s[90:91]
    global_load_b32 v6, v6, s[90:91]
    global_load_b32 v2, v2, s[90:91]
    s_wait_loadcnt 0x4
    v_add_f32_e32 v3, 0, v3
    s_wait_loadcnt 0x3
    v_add_f32_e32 v3, v4, v3
    s_wait_loadcnt 0x2
    v_add_f32_e32 v3, v5, v3
    s_wait_loadcnt 0x1
    v_add_f32_e32 v3, v6, v3
    s_wait_loadcnt 0x0
    v_add_f32_e32 v2, v2, v3
    v_permlanex16_b32 v3, v2, vcc_hi, 0xfedcba98
    v_add_f32_e32 v2, v2, v3
    v_add_f32_dpp v2, v2, v2 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v2, v2, v2 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v2, v2, v2 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v3, v2 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_0f868
    v_add_f32_e32 v2, v2, v3
    v_lshlrev_b32_e32 v3, 2, v1
    v_mul_f32_e32 v2, 0x394ccccd, v2
    v_add3_u32 v3, 0, v3, 0x3e760
    v_add_f32_e32 v2, 0x1e3ce508, v2
    v_rsq_f32_e32 v2, v2
    ds_store_b32 v3, v2
.L_0f868:
    s_or_b32 exec_lo, exec_lo, s6
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_mov_b32 s6, exec_lo
    s_barrier_wait 1
    v_cmpx_gt_i32_e32 0x320, v198
    s_cbranch_execz .L_101a4
    v_mul_hi_i32 v2, 0x66666667, v198
    v_lshrrev_b32_e32 v3, 31, v2
    v_ashrrev_i32_e32 v2, 6, v2
    v_add_nc_u32_e32 v6, v2, v3
    v_mul_lo_u32 v8, 0xa0, v6
    v_sub_nc_u32_e32 v7, v198, v8
    v_cmp_ne_u32_e32 vcc_lo, v198, v8
    v_lshlrev_b32_e32 v2, 5, v7
    s_and_b32 s7, s1, vcc_lo
    v_ashrrev_i32_e32 v3, 31, v2
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[4:5], v[2:3], 1, s[96:97]
    v_cndmask_b32_e64 v3, 0, 1, s7
    s_clause 0x1
    global_load_b128 v[16:19], v[4:5], off offset:48
    global_load_b128 v[28:31], v[4:5], off offset:32
    v_sub_nc_u32_e32 v14, v6, v3
    s_clause 0x1
    global_load_b128 v[20:23], v[4:5], off
    global_load_b128 v[24:27], v[4:5], off offset:16
    v_mad_u32 v2, 0x1400, v14, v2
    v_ashrrev_i32_e32 v3, 31, v2
    v_lshl_add_u64 v[4:5], v[2:3], 1, s[84:85]
    v_lshlrev_b32_e32 v3, 2, v14
    s_clause 0x2
    global_load_b128 v[32:35], v[4:5], off
    global_load_b128 v[36:39], v[4:5], off offset:48
    global_load_b128 v[40:43], v[4:5], off offset:16
    s_wait_loadcnt 0x8
    global_load_b128 v[44:47], v[4:5], off offset:32
    v_add3_u32 v3, 0, v3, 0x3e760
    ds_load_b32 v6, v3
    s_wait_loadcnt 0x7
    v_and_b32_e32 v57, 0xffff0000, v17
    s_wait_loadcnt 0x6
    v_and_b32_e32 v53, 0xffff0000, v30
    v_lshlrev_b32_e32 v52, 16, v30
    s_wait_loadcnt 0x5
    v_and_b32_e32 v9, 0xffff0000, v21
    v_lshlrev_b32_e32 v8, 16, v21
    v_and_b32_e32 v11, 0xffff0000, v22
    v_lshlrev_b32_e32 v10, 16, v22
    v_and_b32_e32 v13, 0xffff0000, v23
    v_lshlrev_b32_e32 v12, 16, v23
    s_wait_loadcnt 0x4
    v_and_b32_e32 v23, 0xffff0000, v24
    v_lshlrev_b32_e32 v22, 16, v24
    v_and_b32_e32 v49, 0xffff0000, v26
    v_lshlrev_b32_e32 v48, 16, v26
    v_and_b32_e32 v51, 0xffff0000, v25
    v_lshlrev_b32_e32 v50, 16, v25
    v_and_b32_e32 v25, 0xffff0000, v27
    v_lshlrev_b32_e32 v24, 16, v27
    v_and_b32_e32 v27, 0xffff0000, v28
    v_lshlrev_b32_e32 v26, 16, v28
    v_and_b32_e32 v55, 0xffff0000, v29
    v_lshlrev_b32_e32 v54, 16, v29
    v_and_b32_e32 v29, 0xffff0000, v31
    s_wait_loadcnt_dscnt 0x300
    v_fma_mix_f32_bf16 v3, v32, v6, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v15, v32, v6, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_and_b32_e32 v59, 0xffff0000, v34
    v_lshlrev_b32_e32 v58, 16, v34
    v_and_b32_e32 v61, 0xffff0000, v33
    v_lshlrev_b32_e32 v60, 16, v33
    s_wait_loadcnt 0x1
    v_and_b32_e32 v33, 0xffff0000, v40
    v_lshlrev_b32_e32 v32, 16, v40
    v_and_b32_e32 v63, 0xffff0000, v35
    v_lshlrev_b32_e32 v62, 16, v35
    v_and_b32_e32 v35, 0xffff0000, v41
    v_lshlrev_b32_e32 v34, 16, v41
    v_and_b32_e32 v41, 0xffff0000, v42
    v_lshlrev_b32_e32 v40, 16, v42
    v_lshlrev_b32_e32 v28, 16, v31
    v_and_b32_e32 v31, 0xffff0000, v16
    v_lshlrev_b32_e32 v30, 16, v16
    v_lshlrev_b32_e32 v56, 16, v17
    v_lshlrev_b32_e32 v16, 16, v39
    v_and_b32_e32 v17, 0xffff0000, v39
    s_wait_loadcnt 0x0
    v_and_b32_e32 v65, 0xffff0000, v44
    v_lshlrev_b32_e32 v64, 16, v44
    v_and_b32_e32 v67, 0xffff0000, v43
    v_lshlrev_b32_e32 v66, 16, v43
    v_and_b32_e32 v43, 0xffff0000, v45
    v_lshlrev_b32_e32 v42, 16, v45
    v_and_b32_e32 v45, 0xffff0000, v46
    v_lshlrev_b32_e32 v44, 16, v46
    v_and_b32_e32 v69, 0xffff0000, v36
    v_lshlrev_b32_e32 v68, 16, v36
    v_and_b32_e32 v71, 0xffff0000, v47
    v_lshlrev_b32_e32 v70, 16, v47
    v_and_b32_e32 v47, 0xffff0000, v37
    v_lshlrev_b32_e32 v46, 16, v37
    v_and_b32_e32 v37, 0xffff0000, v38
    v_lshlrev_b32_e32 v36, 16, v38
    v_fma_mixlo_bf16 v3, v3, v20, neg(0) op_sel_hi:[0,1,0]
    v_fma_mixlo_bf16 v15, v15, v20, neg(0) op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_mul_f32 v[20:21], v[6:7], v[60:61] op_sel_hi:[0,1]
    v_pk_mul_f32 v[38:39], v[6:7], v[58:59] op_sel_hi:[0,1]
    v_pk_mul_f32 v[58:59], v[6:7], v[62:63] op_sel_hi:[0,1]
    v_pk_mul_f32 v[32:33], v[6:7], v[32:33] op_sel_hi:[0,1]
    v_pk_mul_f32 v[40:41], v[6:7], v[40:41] op_sel_hi:[0,1]
    v_lshlrev_b32_e32 v4, 16, v19
    v_and_b32_e32 v5, 0xffff0000, v19
    v_and_b32_e32 v19, 0xffff0000, v18
    v_lshlrev_b32_e32 v18, 16, v18
    v_pk_mul_f32 v[34:35], v[6:7], v[34:35] op_sel_hi:[0,1]
    v_pk_mul_f32 v[60:61], v[6:7], v[66:67] op_sel_hi:[0,1]
    v_pk_mul_f32 v[62:63], v[6:7], v[64:65] op_sel_hi:[0,1]
    v_pk_mul_f32 v[44:45], v[6:7], v[44:45] op_sel_hi:[0,1]
    v_pk_mul_f32 v[64:65], v[6:7], v[70:71] op_sel_hi:[0,1]
    v_pk_mul_f32 v[36:37], v[6:7], v[36:37] op_sel_hi:[0,1]
    v_pk_mul_f32 v[16:17], v[6:7], v[16:17] op_sel_hi:[0,1]
    v_pk_mul_f32 v[10:11], v[38:39], v[10:11]
    v_pk_mul_f32 v[8:9], v[20:21], v[8:9]
    v_pk_mul_f32 v[20:21], v[32:33], v[22:23]
    v_pk_mul_f32 v[12:13], v[58:59], v[12:13]
    v_pk_mul_f32 v[32:33], v[40:41], v[48:49]
    v_pk_mul_f32 v[42:43], v[6:7], v[42:43] op_sel_hi:[0,1]
    v_pk_mul_f32 v[66:67], v[6:7], v[68:69] op_sel_hi:[0,1]
    v_pk_mul_f32 v[46:47], v[6:7], v[46:47] op_sel_hi:[0,1]
    v_pk_mul_f32 v[22:23], v[34:35], v[50:51]
    v_pk_mul_f32 v[26:27], v[62:63], v[26:27]
    v_pk_mul_f32 v[24:25], v[60:61], v[24:25]
    v_pk_mul_f32 v[38:39], v[44:45], v[52:53]
    v_pk_mul_f32 v[28:29], v[64:65], v[28:29]
    v_pk_mul_f32 v[18:19], v[36:37], v[18:19]
    v_pk_mul_f32 v[4:5], v[16:17], v[4:5]
    v_cvt_pk_bf16_f32 v6, v8, s0
    v_cvt_pk_bf16_f32 v8, v9, s0
    v_cvt_pk_bf16_f32 v9, v10, s0
    v_cvt_pk_bf16_f32 v10, v11, s0
    v_cvt_pk_bf16_f32 v11, v12, s0
    v_cvt_pk_bf16_f32 v16, v13, s0
    v_cvt_pk_bf16_f32 v17, v20, s0
    v_cvt_pk_bf16_f32 v36, v21, s0
    v_cvt_pk_bf16_f32 v32, v32, s0
    v_cvt_pk_bf16_f32 v33, v33, s0
    v_pk_mul_f32 v[34:35], v[42:43], v[54:55]
    v_pk_mul_f32 v[30:31], v[66:67], v[30:31]
    v_pk_mul_f32 v[40:41], v[46:47], v[56:57]
    v_cvt_pk_bf16_f32 v37, v23, s0
    v_cvt_pk_bf16_f32 v42, v22, s0
    v_cvt_pk_bf16_f32 v43, v25, s0
    v_cvt_pk_bf16_f32 v44, v24, s0
    v_cvt_pk_bf16_f32 v45, v27, s0
    v_cvt_pk_bf16_f32 v46, v26, s0
    v_cvt_pk_bf16_f32 v39, v39, s0
    v_cvt_pk_bf16_f32 v38, v38, s0
    v_cvt_pk_bf16_f32 v49, v29, s0
    v_lshlrev_b32_e32 v13, 16, v10
    v_lshlrev_b32_e32 v21, 16, v9
    v_lshlrev_b32_e32 v12, 16, v8
    v_lshlrev_b32_e32 v20, 16, v6
    v_lshlrev_b32_e32 v23, 16, v36
    v_lshlrev_b32_e32 v25, 16, v17
    v_lshlrev_b32_e32 v22, 16, v16
    v_lshlrev_b32_e32 v24, 16, v11
    v_lshlrev_b32_e32 v29, 16, v33
    v_lshlrev_b32_e32 v27, 16, v32
    v_cvt_pk_bf16_f32 v47, v34, s0
    v_cvt_pk_bf16_f32 v34, v35, s0
    v_cvt_pk_bf16_f32 v48, v28, s0
    v_cvt_pk_bf16_f32 v50, v30, s0
    v_cvt_pk_bf16_f32 v51, v31, s0
    v_cvt_pk_bf16_f32 v18, v18, s0
    v_cvt_pk_bf16_f32 v19, v19, s0
    v_lshlrev_b32_e32 v26, 16, v42
    v_lshlrev_b32_e32 v28, 16, v37
    v_lshlrev_b32_e32 v31, 16, v46
    v_lshlrev_b32_e32 v33, 16, v45
    v_lshlrev_b32_e32 v30, 16, v44
    v_lshlrev_b32_e32 v32, 16, v43
    v_lshlrev_b32_e32 v37, 16, v38
    v_lshlrev_b32_e32 v35, 16, v39
    v_maximum_f32 v6, |v20|, |v24|
    v_maximum_f32 v8, |v12|, |v22|
    v_maximum3_f32 v9, |v13|, |v23|, |v29|
    v_maximum3_f32 v10, |v21|, |v25|, |v27|
    v_cvt_pk_bf16_f32 v52, v41, s0
    v_cvt_pk_bf16_f32 v53, v40, s0
    v_lshlrev_b32_e32 v34, 16, v34
    v_lshlrev_b32_e32 v36, 16, v47
    v_lshlrev_b32_e32 v39, 16, v51
    v_lshlrev_b32_e32 v41, 16, v50
    v_lshlrev_b32_e32 v38, 16, v49
    v_lshlrev_b32_e32 v40, 16, v48
    v_lshlrev_b32_e32 v45, 16, v19
    v_lshlrev_b32_e32 v43, 16, v18
    v_maximum3_f32 v6, v6, |v26|, |v30|
    v_maximum3_f32 v8, v8, |v28|, |v32|
    v_maximum3_f32 v9, v9, |v33|, |v35|
    v_maximum3_f32 v10, v10, |v31|, |v37|
    v_lshlrev_b32_e32 v42, 16, v53
    v_lshlrev_b32_e32 v44, 16, v52
    v_maximum3_f32 v6, v6, |v36|, |v40|
    v_maximum3_f32 v8, v8, |v34|, |v38|
    v_maximum3_f32 v9, v9, |v39|, |v45|
    v_maximum3_f32 v10, v10, |v41|, |v43|
    v_mov_b16_e32 v11.l, v3.l
    v_mov_b16_e32 v16.l, v15.l
    v_cvt_pk_bf16_f32 v5, v4, v5
    v_maximum3_f32 v8, v8, |v44|, v9
    v_maximum3_f32 v6, v6, |v42|, v10
    v_lshlrev_b32_e32 v9, 16, v11
    v_lshlrev_b32_e32 v10, 16, v16
    v_lshlrev_b32_e32 v4, 16, v5
    v_and_b32_e32 v5, 0xffff0000, v5
    v_maximum_f32 v6, v6, v8
    v_add3_u32 v7, 0x3e360, 0, v7
    v_add3_u32 v47, 0, v2, 0x36b60
    v_maximum_f32 v8, |v10|, |v4|
    v_maximum3_f32 v6, v6, 0x2edbe6ff, |v9|
    v_mad_u32 v7, 0xa0, v14, v7
    v_maximum3_f32 v6, v6, v8, |v5|
    v_div_scale_f32 v8, null, 0x43e00000, 0x43e00000, v6
    v_div_scale_f32 v11, vcc_lo, v6, 0x43e00000, v6
    v_rcp_f32_e32 v9, v8
    v_nop
    v_fma_f32 v10, -v8, v9, 1.0
    v_fmac_f32_e32 v9, v10, v9
    v_mul_f32_e32 v10, v11, v9
    v_fma_f32 v16, -v8, v10, v11
    v_fmac_f32_e32 v10, v16, v9
    v_fma_f32 v8, -v8, v10, v11
    v_mov_b16_e32 v11.h, 0
    v_div_fmas_f32 v8, v8, v9, v10
    v_mov_b16_e32 v16.l, v11.h
    v_mov_b16_e32 v16.h, v11.h
    v_mov_b16_e32 v17.l, v11.h
    v_mov_b16_e32 v17.h, v11.h
    v_div_fixup_f32 v6, v8, 0x43e00000, v6
    v_mov_b16_e32 v18.l, v11.h
    v_mov_b16_e32 v18.h, v11.h
    v_mov_b16_e32 v19.l, v11.h
    v_mov_b16_e32 v19.h, v11.h
    v_and_b32_e32 v8, 0x7fffff, v6
    v_bfe_u32 v6, v6, 23, 8
    v_mov_b16_e32 v9.l, v11.h
    v_mov_b16_e32 v9.h, v11.h
    v_mov_b16_e32 v10.l, v11.h
    v_cmp_ne_u32_e32 vcc_lo, 0, v8
    v_mov_b16_e32 v8.l, v11.h
    v_mov_b16_e32 v8.h, v11.h
    v_mov_b16_e32 v10.h, v11.h
    v_mov_b16_e32 v11.l, v11.h
    v_add_co_ci_u32_e64 v6, null, 0, v6, vcc_lo
    v_med3_u32 v46, v6, 1, 0xfe
    v_lshlrev_b32_e32 v6, 23, v46
    v_sub_nc_u32_e32 v6, 0x7f000000, v6
    v_fma_mix_f32_bf16 v48, v3, v6, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v49, v15, v6, neg(0) op_sel_hi:[1,0,0]
    v_pk_mul_f32 v[2:3], v[20:21], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[12:13], v[12:13], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[14:15], v[24:25], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[20:21], v[22:23], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[22:23], v[26:27], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[24:25], v[28:29], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[26:27], v[30:31], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[28:29], v[32:33], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[30:31], v[36:37], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[32:33], v[34:35], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[34:35], v[40:41], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[36:37], v[38:39], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[38:39], v[42:43], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[40:41], v[44:45], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[4:5], v[6:7], v[4:5] op_sel_hi:[0,1]
    v_maximumminimum_f32 v6, v48, s104, 0x43e00000
    v_maximumminimum_f32 v42, v49, s104, 0x43e00000
    v_maximumminimum_f32 v3, v3, s104, 0x43e00000
    v_maximumminimum_f32 v2, v2, s104, 0x43e00000
    v_maximumminimum_f32 v13, v13, s104, 0x43e00000
    v_maximumminimum_f32 v12, v12, s104, 0x43e00000
    v_maximumminimum_f32 v15, v15, s104, 0x43e00000
    v_maximumminimum_f32 v14, v14, s104, 0x43e00000
    v_maximumminimum_f32 v21, v21, s104, 0x43e00000
    v_maximumminimum_f32 v20, v20, s104, 0x43e00000
    v_maximumminimum_f32 v23, v23, s104, 0x43e00000
    v_maximumminimum_f32 v22, v22, s104, 0x43e00000
    v_maximumminimum_f32 v25, v25, s104, 0x43e00000
    v_maximumminimum_f32 v24, v24, s104, 0x43e00000
    v_maximumminimum_f32 v26, v26, s104, 0x43e00000
    v_maximumminimum_f32 v28, v28, s104, 0x43e00000
    v_maximumminimum_f32 v27, v27, s104, 0x43e00000
    v_maximumminimum_f32 v29, v29, s104, 0x43e00000
    v_maximumminimum_f32 v31, v31, s104, 0x43e00000
    v_maximumminimum_f32 v30, v30, s104, 0x43e00000
    v_maximumminimum_f32 v33, v33, s104, 0x43e00000
    v_maximumminimum_f32 v32, v32, s104, 0x43e00000
    v_maximumminimum_f32 v35, v35, s104, 0x43e00000
    v_maximumminimum_f32 v34, v34, s104, 0x43e00000
    v_maximumminimum_f32 v37, v37, s104, 0x43e00000
    v_maximumminimum_f32 v36, v36, s104, 0x43e00000
    v_maximumminimum_f32 v39, v39, s104, 0x43e00000

// ==== shared expert: gate/up (3/5) ====
    v_maximumminimum_f32 v38, v38, s104, 0x43e00000
    v_maximumminimum_f32 v41, v41, s104, 0x43e00000
    v_maximumminimum_f32 v40, v40, s104, 0x43e00000
    v_maximumminimum_f32 v4, v4, s104, 0x43e00000
    v_maximumminimum_f32 v5, v5, s104, 0x43e00000
    v_cvt_pk_fp8_f32 v16.l, v6, v42
    v_cvt_pk_fp8_f32 v16.h, v2, v12 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v17.l, v3, v13
    v_cvt_pk_fp8_f32 v17.h, v14, v20 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v18.l, v15, v21
    v_cvt_pk_fp8_f32 v18.h, v22, v24 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v19.l, v23, v25
    v_cvt_pk_fp8_f32 v19.h, v26, v28 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v8.l, v27, v29
    v_cvt_pk_fp8_f32 v8.h, v30, v32 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v9.l, v31, v33
    v_cvt_pk_fp8_f32 v9.h, v34, v36 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v10.l, v35, v37
    v_cvt_pk_fp8_f32 v10.h, v38, v40 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v11.l, v39, v41
    v_cvt_pk_fp8_f32 v11.h, v4, v5 op_sel:[0,0,1]
    ds_store_b128 v47, v[16:19]
    ds_store_b128 v47, v[8:11] offset:16
    ds_store_b8 v7, v46
.L_101a4:
    s_or_b32 exec_lo, exec_lo, s6
    s_mov_b32 s6, exec_lo
    v_cmpx_gt_i32_e32 0x320, v230
    s_cbranch_execz .L_10ad4
    v_mul_hi_i32 v2, 0x66666667, v230
    v_lshrrev_b32_e32 v3, 31, v2
    v_ashrrev_i32_e32 v2, 6, v2
    v_add_nc_u32_e32 v6, v2, v3
    v_mul_lo_u32 v8, 0xa0, v6
    v_sub_nc_u32_e32 v7, v230, v8
    v_cmp_ne_u32_e32 vcc_lo, v230, v8
    v_lshlrev_b32_e32 v2, 5, v7
    s_and_b32 s4, s4, vcc_lo
    v_ashrrev_i32_e32 v3, 31, v2
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[4:5], v[2:3], 1, s[96:97]
    v_cndmask_b32_e64 v3, 0, 1, s4
    s_clause 0x1
    global_load_b128 v[16:19], v[4:5], off offset:48
    global_load_b128 v[28:31], v[4:5], off offset:32
    v_sub_nc_u32_e32 v14, v6, v3
    s_clause 0x1
    global_load_b128 v[20:23], v[4:5], off
    global_load_b128 v[24:27], v[4:5], off offset:16
    v_mad_u32 v2, 0x1400, v14, v2
    v_ashrrev_i32_e32 v3, 31, v2
    v_lshl_add_u64 v[4:5], v[2:3], 1, s[84:85]
    v_lshlrev_b32_e32 v3, 2, v14
    s_clause 0x2
    global_load_b128 v[32:35], v[4:5], off
    global_load_b128 v[36:39], v[4:5], off offset:48
    global_load_b128 v[40:43], v[4:5], off offset:16
    s_wait_loadcnt 0x8
    global_load_b128 v[44:47], v[4:5], off offset:32
    v_add3_u32 v3, 0, v3, 0x3e760
    ds_load_b32 v6, v3
    s_wait_loadcnt 0x7
    v_and_b32_e32 v57, 0xffff0000, v17
    s_wait_loadcnt 0x6
    v_and_b32_e32 v53, 0xffff0000, v30
    v_lshlrev_b32_e32 v52, 16, v30
    s_wait_loadcnt 0x5
    v_and_b32_e32 v9, 0xffff0000, v21
    v_lshlrev_b32_e32 v8, 16, v21
    v_and_b32_e32 v11, 0xffff0000, v22
    v_lshlrev_b32_e32 v10, 16, v22
    v_and_b32_e32 v13, 0xffff0000, v23
    v_lshlrev_b32_e32 v12, 16, v23
    s_wait_loadcnt 0x4
    v_and_b32_e32 v23, 0xffff0000, v24
    v_lshlrev_b32_e32 v22, 16, v24
    v_and_b32_e32 v49, 0xffff0000, v26
    v_lshlrev_b32_e32 v48, 16, v26
    v_and_b32_e32 v51, 0xffff0000, v25
    v_lshlrev_b32_e32 v50, 16, v25
    v_and_b32_e32 v25, 0xffff0000, v27
    v_lshlrev_b32_e32 v24, 16, v27
    v_and_b32_e32 v27, 0xffff0000, v28
    v_lshlrev_b32_e32 v26, 16, v28
    v_and_b32_e32 v55, 0xffff0000, v29
    v_lshlrev_b32_e32 v54, 16, v29
    v_and_b32_e32 v29, 0xffff0000, v31
    s_wait_loadcnt_dscnt 0x300
    v_fma_mix_f32_bf16 v3, v32, v6, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v15, v32, v6, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_and_b32_e32 v59, 0xffff0000, v34
    v_lshlrev_b32_e32 v58, 16, v34
    v_and_b32_e32 v61, 0xffff0000, v33
    v_lshlrev_b32_e32 v60, 16, v33
    s_wait_loadcnt 0x1
    v_and_b32_e32 v33, 0xffff0000, v40
    v_lshlrev_b32_e32 v32, 16, v40
    v_and_b32_e32 v63, 0xffff0000, v35
    v_lshlrev_b32_e32 v62, 16, v35
    v_and_b32_e32 v35, 0xffff0000, v41
    v_lshlrev_b32_e32 v34, 16, v41
    v_and_b32_e32 v41, 0xffff0000, v42
    v_lshlrev_b32_e32 v40, 16, v42
    v_lshlrev_b32_e32 v28, 16, v31
    v_and_b32_e32 v31, 0xffff0000, v16
    v_lshlrev_b32_e32 v30, 16, v16
    v_lshlrev_b32_e32 v56, 16, v17
    v_lshlrev_b32_e32 v16, 16, v39
    v_and_b32_e32 v17, 0xffff0000, v39
    s_wait_loadcnt 0x0
    v_and_b32_e32 v65, 0xffff0000, v44
    v_lshlrev_b32_e32 v64, 16, v44
    v_and_b32_e32 v67, 0xffff0000, v43
    v_lshlrev_b32_e32 v66, 16, v43
    v_and_b32_e32 v43, 0xffff0000, v45
    v_lshlrev_b32_e32 v42, 16, v45
    v_and_b32_e32 v45, 0xffff0000, v46
    v_lshlrev_b32_e32 v44, 16, v46
    v_and_b32_e32 v69, 0xffff0000, v36
    v_lshlrev_b32_e32 v68, 16, v36
    v_and_b32_e32 v71, 0xffff0000, v47
    v_lshlrev_b32_e32 v70, 16, v47
    v_and_b32_e32 v47, 0xffff0000, v37
    v_lshlrev_b32_e32 v46, 16, v37
    v_and_b32_e32 v37, 0xffff0000, v38
    v_lshlrev_b32_e32 v36, 16, v38
    v_fma_mixlo_bf16 v3, v3, v20, neg(0) op_sel_hi:[0,1,0]
    v_fma_mixlo_bf16 v15, v15, v20, neg(0) op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_mul_f32 v[20:21], v[6:7], v[60:61] op_sel_hi:[0,1]
    v_pk_mul_f32 v[38:39], v[6:7], v[58:59] op_sel_hi:[0,1]
    v_pk_mul_f32 v[58:59], v[6:7], v[62:63] op_sel_hi:[0,1]
    v_pk_mul_f32 v[32:33], v[6:7], v[32:33] op_sel_hi:[0,1]
    v_pk_mul_f32 v[40:41], v[6:7], v[40:41] op_sel_hi:[0,1]
    v_lshlrev_b32_e32 v4, 16, v19
    v_and_b32_e32 v5, 0xffff0000, v19
    v_and_b32_e32 v19, 0xffff0000, v18
    v_lshlrev_b32_e32 v18, 16, v18
    v_pk_mul_f32 v[34:35], v[6:7], v[34:35] op_sel_hi:[0,1]
    v_pk_mul_f32 v[60:61], v[6:7], v[66:67] op_sel_hi:[0,1]
    v_pk_mul_f32 v[62:63], v[6:7], v[64:65] op_sel_hi:[0,1]
    v_pk_mul_f32 v[44:45], v[6:7], v[44:45] op_sel_hi:[0,1]
    v_pk_mul_f32 v[64:65], v[6:7], v[70:71] op_sel_hi:[0,1]
    v_pk_mul_f32 v[36:37], v[6:7], v[36:37] op_sel_hi:[0,1]
    v_pk_mul_f32 v[16:17], v[6:7], v[16:17] op_sel_hi:[0,1]
    v_pk_mul_f32 v[10:11], v[38:39], v[10:11]
    v_pk_mul_f32 v[8:9], v[20:21], v[8:9]
    v_pk_mul_f32 v[20:21], v[32:33], v[22:23]
    v_pk_mul_f32 v[12:13], v[58:59], v[12:13]
    v_pk_mul_f32 v[32:33], v[40:41], v[48:49]
    v_pk_mul_f32 v[42:43], v[6:7], v[42:43] op_sel_hi:[0,1]
    v_pk_mul_f32 v[66:67], v[6:7], v[68:69] op_sel_hi:[0,1]
    v_pk_mul_f32 v[46:47], v[6:7], v[46:47] op_sel_hi:[0,1]
    v_pk_mul_f32 v[22:23], v[34:35], v[50:51]
    v_pk_mul_f32 v[26:27], v[62:63], v[26:27]
    v_pk_mul_f32 v[24:25], v[60:61], v[24:25]
    v_pk_mul_f32 v[38:39], v[44:45], v[52:53]
    v_pk_mul_f32 v[28:29], v[64:65], v[28:29]
    v_pk_mul_f32 v[18:19], v[36:37], v[18:19]
    v_pk_mul_f32 v[4:5], v[16:17], v[4:5]
    v_cvt_pk_bf16_f32 v6, v8, s0
    v_cvt_pk_bf16_f32 v8, v9, s0
    v_cvt_pk_bf16_f32 v9, v10, s0
    v_cvt_pk_bf16_f32 v10, v11, s0
    v_cvt_pk_bf16_f32 v11, v12, s0
    v_cvt_pk_bf16_f32 v16, v13, s0
    v_cvt_pk_bf16_f32 v17, v20, s0
    v_cvt_pk_bf16_f32 v36, v21, s0
    v_cvt_pk_bf16_f32 v32, v32, s0
    v_cvt_pk_bf16_f32 v33, v33, s0
    v_pk_mul_f32 v[34:35], v[42:43], v[54:55]
    v_pk_mul_f32 v[30:31], v[66:67], v[30:31]
    v_pk_mul_f32 v[40:41], v[46:47], v[56:57]
    v_cvt_pk_bf16_f32 v37, v23, s0
    v_cvt_pk_bf16_f32 v42, v22, s0
    v_cvt_pk_bf16_f32 v43, v25, s0
    v_cvt_pk_bf16_f32 v44, v24, s0
    v_cvt_pk_bf16_f32 v45, v27, s0
    v_cvt_pk_bf16_f32 v46, v26, s0
    v_cvt_pk_bf16_f32 v39, v39, s0
    v_cvt_pk_bf16_f32 v38, v38, s0
    v_cvt_pk_bf16_f32 v49, v29, s0
    v_lshlrev_b32_e32 v13, 16, v10
    v_lshlrev_b32_e32 v21, 16, v9
    v_lshlrev_b32_e32 v12, 16, v8
    v_lshlrev_b32_e32 v20, 16, v6
    v_lshlrev_b32_e32 v23, 16, v36
    v_lshlrev_b32_e32 v25, 16, v17
    v_lshlrev_b32_e32 v22, 16, v16
    v_lshlrev_b32_e32 v24, 16, v11
    v_lshlrev_b32_e32 v29, 16, v33
    v_lshlrev_b32_e32 v27, 16, v32
    v_cvt_pk_bf16_f32 v47, v34, s0
    v_cvt_pk_bf16_f32 v34, v35, s0
    v_cvt_pk_bf16_f32 v48, v28, s0
    v_cvt_pk_bf16_f32 v50, v30, s0
    v_cvt_pk_bf16_f32 v51, v31, s0
    v_cvt_pk_bf16_f32 v18, v18, s0
    v_cvt_pk_bf16_f32 v19, v19, s0
    v_lshlrev_b32_e32 v26, 16, v42
    v_lshlrev_b32_e32 v28, 16, v37
    v_lshlrev_b32_e32 v31, 16, v46
    v_lshlrev_b32_e32 v33, 16, v45
    v_lshlrev_b32_e32 v30, 16, v44
    v_lshlrev_b32_e32 v32, 16, v43
    v_lshlrev_b32_e32 v37, 16, v38
    v_lshlrev_b32_e32 v35, 16, v39
    v_maximum_f32 v6, |v20|, |v24|
    v_maximum_f32 v8, |v12|, |v22|
    v_maximum3_f32 v9, |v13|, |v23|, |v29|
    v_maximum3_f32 v10, |v21|, |v25|, |v27|
    v_cvt_pk_bf16_f32 v52, v41, s0
    v_cvt_pk_bf16_f32 v53, v40, s0
    v_lshlrev_b32_e32 v34, 16, v34
    v_lshlrev_b32_e32 v36, 16, v47
    v_lshlrev_b32_e32 v39, 16, v51
    v_lshlrev_b32_e32 v41, 16, v50
    v_lshlrev_b32_e32 v38, 16, v49
    v_lshlrev_b32_e32 v40, 16, v48
    v_lshlrev_b32_e32 v45, 16, v19
    v_lshlrev_b32_e32 v43, 16, v18
    v_maximum3_f32 v6, v6, |v26|, |v30|
    v_maximum3_f32 v8, v8, |v28|, |v32|
    v_maximum3_f32 v9, v9, |v33|, |v35|
    v_maximum3_f32 v10, v10, |v31|, |v37|
    v_lshlrev_b32_e32 v42, 16, v53
    v_lshlrev_b32_e32 v44, 16, v52
    v_maximum3_f32 v6, v6, |v36|, |v40|
    v_maximum3_f32 v8, v8, |v34|, |v38|
    v_maximum3_f32 v9, v9, |v39|, |v45|
    v_maximum3_f32 v10, v10, |v41|, |v43|
    v_mov_b16_e32 v11.l, v3.l
    v_mov_b16_e32 v16.l, v15.l
    v_cvt_pk_bf16_f32 v5, v4, v5
    v_maximum3_f32 v8, v8, |v44|, v9
    v_maximum3_f32 v6, v6, |v42|, v10
    v_lshlrev_b32_e32 v9, 16, v11
    v_lshlrev_b32_e32 v10, 16, v16
    v_lshlrev_b32_e32 v4, 16, v5
    v_and_b32_e32 v5, 0xffff0000, v5
    v_maximum_f32 v6, v6, v8
    v_add3_u32 v7, 0x3e360, 0, v7
    v_add3_u32 v47, 0, v2, 0x36b60
    v_maximum_f32 v8, |v10|, |v4|
    v_maximum3_f32 v6, v6, 0x2edbe6ff, |v9|
    v_mad_u32 v7, 0xa0, v14, v7
    v_maximum3_f32 v6, v6, v8, |v5|
    v_div_scale_f32 v8, null, 0x43e00000, 0x43e00000, v6
    v_div_scale_f32 v11, vcc_lo, v6, 0x43e00000, v6
    v_rcp_f32_e32 v9, v8
    v_nop
    v_fma_f32 v10, -v8, v9, 1.0
    v_fmac_f32_e32 v9, v10, v9
    v_mul_f32_e32 v10, v11, v9
    v_fma_f32 v16, -v8, v10, v11
    v_fmac_f32_e32 v10, v16, v9
    v_fma_f32 v8, -v8, v10, v11
    v_mov_b16_e32 v11.h, 0
    v_div_fmas_f32 v8, v8, v9, v10
    v_mov_b16_e32 v16.l, v11.h
    v_mov_b16_e32 v16.h, v11.h
    v_mov_b16_e32 v17.l, v11.h
    v_mov_b16_e32 v17.h, v11.h
    v_div_fixup_f32 v6, v8, 0x43e00000, v6
    v_mov_b16_e32 v18.l, v11.h
    v_mov_b16_e32 v18.h, v11.h
    v_mov_b16_e32 v19.l, v11.h
    v_mov_b16_e32 v19.h, v11.h
    v_and_b32_e32 v8, 0x7fffff, v6
    v_bfe_u32 v6, v6, 23, 8
    v_mov_b16_e32 v9.l, v11.h
    v_mov_b16_e32 v9.h, v11.h
    v_mov_b16_e32 v10.l, v11.h
    v_cmp_ne_u32_e32 vcc_lo, 0, v8
    v_mov_b16_e32 v8.l, v11.h
    v_mov_b16_e32 v8.h, v11.h
    v_mov_b16_e32 v10.h, v11.h
    v_mov_b16_e32 v11.l, v11.h
    v_add_co_ci_u32_e64 v6, null, 0, v6, vcc_lo
    v_med3_u32 v46, v6, 1, 0xfe
    v_lshlrev_b32_e32 v6, 23, v46
    v_sub_nc_u32_e32 v6, 0x7f000000, v6
    v_fma_mix_f32_bf16 v48, v3, v6, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v49, v15, v6, neg(0) op_sel_hi:[1,0,0]
    v_pk_mul_f32 v[2:3], v[20:21], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[12:13], v[12:13], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[14:15], v[24:25], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[20:21], v[22:23], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[22:23], v[26:27], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[24:25], v[28:29], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[26:27], v[30:31], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[28:29], v[32:33], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[30:31], v[36:37], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[32:33], v[34:35], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[34:35], v[40:41], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[36:37], v[38:39], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[38:39], v[42:43], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[40:41], v[44:45], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[4:5], v[6:7], v[4:5] op_sel_hi:[0,1]
    v_maximumminimum_f32 v6, v48, s104, 0x43e00000
    v_maximumminimum_f32 v42, v49, s104, 0x43e00000
    v_maximumminimum_f32 v3, v3, s104, 0x43e00000
    v_maximumminimum_f32 v2, v2, s104, 0x43e00000
    v_maximumminimum_f32 v13, v13, s104, 0x43e00000
    v_maximumminimum_f32 v12, v12, s104, 0x43e00000
    v_maximumminimum_f32 v15, v15, s104, 0x43e00000
    v_maximumminimum_f32 v14, v14, s104, 0x43e00000
    v_maximumminimum_f32 v21, v21, s104, 0x43e00000
    v_maximumminimum_f32 v20, v20, s104, 0x43e00000
    v_maximumminimum_f32 v23, v23, s104, 0x43e00000
    v_maximumminimum_f32 v22, v22, s104, 0x43e00000
    v_maximumminimum_f32 v25, v25, s104, 0x43e00000
    v_maximumminimum_f32 v24, v24, s104, 0x43e00000
    v_maximumminimum_f32 v26, v26, s104, 0x43e00000
    v_maximumminimum_f32 v28, v28, s104, 0x43e00000
    v_maximumminimum_f32 v27, v27, s104, 0x43e00000
    v_maximumminimum_f32 v29, v29, s104, 0x43e00000
    v_maximumminimum_f32 v31, v31, s104, 0x43e00000
    v_maximumminimum_f32 v30, v30, s104, 0x43e00000
    v_maximumminimum_f32 v33, v33, s104, 0x43e00000
    v_maximumminimum_f32 v32, v32, s104, 0x43e00000
    v_maximumminimum_f32 v35, v35, s104, 0x43e00000
    v_maximumminimum_f32 v34, v34, s104, 0x43e00000
    v_maximumminimum_f32 v37, v37, s104, 0x43e00000
    v_maximumminimum_f32 v36, v36, s104, 0x43e00000
    v_maximumminimum_f32 v39, v39, s104, 0x43e00000
    v_maximumminimum_f32 v38, v38, s104, 0x43e00000
    v_maximumminimum_f32 v41, v41, s104, 0x43e00000
    v_maximumminimum_f32 v40, v40, s104, 0x43e00000
    v_maximumminimum_f32 v4, v4, s104, 0x43e00000
    v_maximumminimum_f32 v5, v5, s104, 0x43e00000
    v_cvt_pk_fp8_f32 v16.l, v6, v42
    v_cvt_pk_fp8_f32 v16.h, v2, v12 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v17.l, v3, v13
    v_cvt_pk_fp8_f32 v17.h, v14, v20 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v18.l, v15, v21
    v_cvt_pk_fp8_f32 v18.h, v22, v24 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v19.l, v23, v25
    v_cvt_pk_fp8_f32 v19.h, v26, v28 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v8.l, v27, v29
    v_cvt_pk_fp8_f32 v8.h, v30, v32 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v9.l, v31, v33
    v_cvt_pk_fp8_f32 v9.h, v34, v36 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v10.l, v35, v37
    v_cvt_pk_fp8_f32 v10.h, v38, v40 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v11.l, v39, v41
    v_cvt_pk_fp8_f32 v11.h, v4, v5 op_sel:[0,0,1]
    ds_store_b128 v47, v[16:19]
    ds_store_b128 v47, v[8:11] offset:16
    ds_store_b8 v7, v46
.L_10ad4:
    s_or_b32 exec_lo, exec_lo, s6
    s_mov_b32 s4, exec_lo
    v_cmpx_gt_i32_e32 0x320, v229
    s_cbranch_execz .L_11404
    v_mul_hi_i32 v2, 0x66666667, v229
    v_lshrrev_b32_e32 v3, 31, v2
    v_ashrrev_i32_e32 v2, 6, v2
    v_add_nc_u32_e32 v6, v2, v3
    v_mul_lo_u32 v8, 0xa0, v6
    v_sub_nc_u32_e32 v7, v229, v8
    v_cmp_ne_u32_e32 vcc_lo, v229, v8
    v_lshlrev_b32_e32 v2, 5, v7
    s_and_b32 s3, s3, vcc_lo
    v_ashrrev_i32_e32 v3, 31, v2
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[4:5], v[2:3], 1, s[96:97]
    v_cndmask_b32_e64 v3, 0, 1, s3
    s_clause 0x1
    global_load_b128 v[16:19], v[4:5], off offset:48
    global_load_b128 v[28:31], v[4:5], off offset:32
    v_sub_nc_u32_e32 v14, v6, v3
    s_clause 0x1
    global_load_b128 v[20:23], v[4:5], off
    global_load_b128 v[24:27], v[4:5], off offset:16
    v_mad_u32 v2, 0x1400, v14, v2
    v_ashrrev_i32_e32 v3, 31, v2
    v_lshl_add_u64 v[4:5], v[2:3], 1, s[84:85]
    v_lshlrev_b32_e32 v3, 2, v14
    s_clause 0x2
    global_load_b128 v[32:35], v[4:5], off
    global_load_b128 v[36:39], v[4:5], off offset:48
    global_load_b128 v[40:43], v[4:5], off offset:16
    s_wait_loadcnt 0x8
    global_load_b128 v[44:47], v[4:5], off offset:32
    v_add3_u32 v3, 0, v3, 0x3e760
    ds_load_b32 v6, v3
    s_wait_loadcnt 0x7
    v_and_b32_e32 v57, 0xffff0000, v17
    s_wait_loadcnt 0x6
    v_and_b32_e32 v53, 0xffff0000, v30
    v_lshlrev_b32_e32 v52, 16, v30
    s_wait_loadcnt 0x5
    v_and_b32_e32 v9, 0xffff0000, v21
    v_lshlrev_b32_e32 v8, 16, v21
    v_and_b32_e32 v11, 0xffff0000, v22
    v_lshlrev_b32_e32 v10, 16, v22
    v_and_b32_e32 v13, 0xffff0000, v23
    v_lshlrev_b32_e32 v12, 16, v23
    s_wait_loadcnt 0x4
    v_and_b32_e32 v23, 0xffff0000, v24
    v_lshlrev_b32_e32 v22, 16, v24
    v_and_b32_e32 v49, 0xffff0000, v26
    v_lshlrev_b32_e32 v48, 16, v26
    v_and_b32_e32 v51, 0xffff0000, v25
    v_lshlrev_b32_e32 v50, 16, v25
    v_and_b32_e32 v25, 0xffff0000, v27
    v_lshlrev_b32_e32 v24, 16, v27
    v_and_b32_e32 v27, 0xffff0000, v28
    v_lshlrev_b32_e32 v26, 16, v28
    v_and_b32_e32 v55, 0xffff0000, v29
    v_lshlrev_b32_e32 v54, 16, v29
    v_and_b32_e32 v29, 0xffff0000, v31
    s_wait_loadcnt_dscnt 0x300
    v_fma_mix_f32_bf16 v3, v32, v6, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v15, v32, v6, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]

// ==== experts: input rows to MXFP8 (2/2) ====
    v_and_b32_e32 v59, 0xffff0000, v34
    v_lshlrev_b32_e32 v58, 16, v34
    v_and_b32_e32 v61, 0xffff0000, v33
    v_lshlrev_b32_e32 v60, 16, v33
    s_wait_loadcnt 0x1
    v_and_b32_e32 v33, 0xffff0000, v40
    v_lshlrev_b32_e32 v32, 16, v40
    v_and_b32_e32 v63, 0xffff0000, v35
    v_lshlrev_b32_e32 v62, 16, v35
    v_and_b32_e32 v35, 0xffff0000, v41
    v_lshlrev_b32_e32 v34, 16, v41
    v_and_b32_e32 v41, 0xffff0000, v42
    v_lshlrev_b32_e32 v40, 16, v42
    v_lshlrev_b32_e32 v28, 16, v31
    v_and_b32_e32 v31, 0xffff0000, v16
    v_lshlrev_b32_e32 v30, 16, v16
    v_lshlrev_b32_e32 v56, 16, v17
    v_lshlrev_b32_e32 v16, 16, v39
    v_and_b32_e32 v17, 0xffff0000, v39
    s_wait_loadcnt 0x0
    v_and_b32_e32 v65, 0xffff0000, v44
    v_lshlrev_b32_e32 v64, 16, v44
    v_and_b32_e32 v67, 0xffff0000, v43
    v_lshlrev_b32_e32 v66, 16, v43
    v_and_b32_e32 v43, 0xffff0000, v45
    v_lshlrev_b32_e32 v42, 16, v45
    v_and_b32_e32 v45, 0xffff0000, v46
    v_lshlrev_b32_e32 v44, 16, v46
    v_and_b32_e32 v69, 0xffff0000, v36
    v_lshlrev_b32_e32 v68, 16, v36
    v_and_b32_e32 v71, 0xffff0000, v47
    v_lshlrev_b32_e32 v70, 16, v47
    v_and_b32_e32 v47, 0xffff0000, v37
    v_lshlrev_b32_e32 v46, 16, v37
    v_and_b32_e32 v37, 0xffff0000, v38
    v_lshlrev_b32_e32 v36, 16, v38
    v_fma_mixlo_bf16 v3, v3, v20, neg(0) op_sel_hi:[0,1,0]
    v_fma_mixlo_bf16 v15, v15, v20, neg(0) op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_mul_f32 v[20:21], v[6:7], v[60:61] op_sel_hi:[0,1]
    v_pk_mul_f32 v[38:39], v[6:7], v[58:59] op_sel_hi:[0,1]
    v_pk_mul_f32 v[58:59], v[6:7], v[62:63] op_sel_hi:[0,1]
    v_pk_mul_f32 v[32:33], v[6:7], v[32:33] op_sel_hi:[0,1]
    v_pk_mul_f32 v[40:41], v[6:7], v[40:41] op_sel_hi:[0,1]
    v_lshlrev_b32_e32 v4, 16, v19
    v_and_b32_e32 v5, 0xffff0000, v19
    v_and_b32_e32 v19, 0xffff0000, v18
    v_lshlrev_b32_e32 v18, 16, v18
    v_pk_mul_f32 v[34:35], v[6:7], v[34:35] op_sel_hi:[0,1]
    v_pk_mul_f32 v[60:61], v[6:7], v[66:67] op_sel_hi:[0,1]
    v_pk_mul_f32 v[62:63], v[6:7], v[64:65] op_sel_hi:[0,1]
    v_pk_mul_f32 v[44:45], v[6:7], v[44:45] op_sel_hi:[0,1]
    v_pk_mul_f32 v[64:65], v[6:7], v[70:71] op_sel_hi:[0,1]
    v_pk_mul_f32 v[36:37], v[6:7], v[36:37] op_sel_hi:[0,1]
    v_pk_mul_f32 v[16:17], v[6:7], v[16:17] op_sel_hi:[0,1]
    v_pk_mul_f32 v[10:11], v[38:39], v[10:11]
    v_pk_mul_f32 v[8:9], v[20:21], v[8:9]
    v_pk_mul_f32 v[20:21], v[32:33], v[22:23]
    v_pk_mul_f32 v[12:13], v[58:59], v[12:13]
    v_pk_mul_f32 v[32:33], v[40:41], v[48:49]
    v_pk_mul_f32 v[42:43], v[6:7], v[42:43] op_sel_hi:[0,1]
    v_pk_mul_f32 v[66:67], v[6:7], v[68:69] op_sel_hi:[0,1]
    v_pk_mul_f32 v[46:47], v[6:7], v[46:47] op_sel_hi:[0,1]
    v_pk_mul_f32 v[22:23], v[34:35], v[50:51]
    v_pk_mul_f32 v[26:27], v[62:63], v[26:27]
    v_pk_mul_f32 v[24:25], v[60:61], v[24:25]
    v_pk_mul_f32 v[38:39], v[44:45], v[52:53]
    v_pk_mul_f32 v[28:29], v[64:65], v[28:29]
    v_pk_mul_f32 v[18:19], v[36:37], v[18:19]
    v_pk_mul_f32 v[4:5], v[16:17], v[4:5]
    v_cvt_pk_bf16_f32 v6, v8, s0
    v_cvt_pk_bf16_f32 v8, v9, s0
    v_cvt_pk_bf16_f32 v9, v10, s0
    v_cvt_pk_bf16_f32 v10, v11, s0
    v_cvt_pk_bf16_f32 v11, v12, s0
    v_cvt_pk_bf16_f32 v16, v13, s0
    v_cvt_pk_bf16_f32 v17, v20, s0
    v_cvt_pk_bf16_f32 v36, v21, s0
    v_cvt_pk_bf16_f32 v32, v32, s0
    v_cvt_pk_bf16_f32 v33, v33, s0
    v_pk_mul_f32 v[34:35], v[42:43], v[54:55]
    v_pk_mul_f32 v[30:31], v[66:67], v[30:31]
    v_pk_mul_f32 v[40:41], v[46:47], v[56:57]
    v_cvt_pk_bf16_f32 v37, v23, s0
    v_cvt_pk_bf16_f32 v42, v22, s0
    v_cvt_pk_bf16_f32 v43, v25, s0
    v_cvt_pk_bf16_f32 v44, v24, s0
    v_cvt_pk_bf16_f32 v45, v27, s0
    v_cvt_pk_bf16_f32 v46, v26, s0
    v_cvt_pk_bf16_f32 v39, v39, s0
    v_cvt_pk_bf16_f32 v38, v38, s0
    v_cvt_pk_bf16_f32 v49, v29, s0
    v_lshlrev_b32_e32 v13, 16, v10
    v_lshlrev_b32_e32 v21, 16, v9
    v_lshlrev_b32_e32 v12, 16, v8
    v_lshlrev_b32_e32 v20, 16, v6
    v_lshlrev_b32_e32 v23, 16, v36
    v_lshlrev_b32_e32 v25, 16, v17
    v_lshlrev_b32_e32 v22, 16, v16
    v_lshlrev_b32_e32 v24, 16, v11
    v_lshlrev_b32_e32 v29, 16, v33
    v_lshlrev_b32_e32 v27, 16, v32
    v_cvt_pk_bf16_f32 v47, v34, s0
    v_cvt_pk_bf16_f32 v34, v35, s0
    v_cvt_pk_bf16_f32 v48, v28, s0
    v_cvt_pk_bf16_f32 v50, v30, s0
    v_cvt_pk_bf16_f32 v51, v31, s0
    v_cvt_pk_bf16_f32 v18, v18, s0
    v_cvt_pk_bf16_f32 v19, v19, s0
    v_lshlrev_b32_e32 v26, 16, v42
    v_lshlrev_b32_e32 v28, 16, v37
    v_lshlrev_b32_e32 v31, 16, v46
    v_lshlrev_b32_e32 v33, 16, v45
    v_lshlrev_b32_e32 v30, 16, v44
    v_lshlrev_b32_e32 v32, 16, v43
    v_lshlrev_b32_e32 v37, 16, v38
    v_lshlrev_b32_e32 v35, 16, v39
    v_maximum_f32 v6, |v20|, |v24|
    v_maximum_f32 v8, |v12|, |v22|
    v_maximum3_f32 v9, |v13|, |v23|, |v29|
    v_maximum3_f32 v10, |v21|, |v25|, |v27|
    v_cvt_pk_bf16_f32 v52, v41, s0
    v_cvt_pk_bf16_f32 v53, v40, s0
    v_lshlrev_b32_e32 v34, 16, v34
    v_lshlrev_b32_e32 v36, 16, v47
    v_lshlrev_b32_e32 v39, 16, v51
    v_lshlrev_b32_e32 v41, 16, v50
    v_lshlrev_b32_e32 v38, 16, v49
    v_lshlrev_b32_e32 v40, 16, v48
    v_lshlrev_b32_e32 v45, 16, v19
    v_lshlrev_b32_e32 v43, 16, v18
    v_maximum3_f32 v6, v6, |v26|, |v30|
    v_maximum3_f32 v8, v8, |v28|, |v32|
    v_maximum3_f32 v9, v9, |v33|, |v35|
    v_maximum3_f32 v10, v10, |v31|, |v37|
    v_lshlrev_b32_e32 v42, 16, v53
    v_lshlrev_b32_e32 v44, 16, v52
    v_maximum3_f32 v6, v6, |v36|, |v40|
    v_maximum3_f32 v8, v8, |v34|, |v38|
    v_maximum3_f32 v9, v9, |v39|, |v45|
    v_maximum3_f32 v10, v10, |v41|, |v43|
    v_mov_b16_e32 v11.l, v3.l
    v_mov_b16_e32 v16.l, v15.l
    v_cvt_pk_bf16_f32 v5, v4, v5
    v_maximum3_f32 v8, v8, |v44|, v9
    v_maximum3_f32 v6, v6, |v42|, v10
    v_lshlrev_b32_e32 v9, 16, v11
    v_lshlrev_b32_e32 v10, 16, v16
    v_lshlrev_b32_e32 v4, 16, v5
    v_and_b32_e32 v5, 0xffff0000, v5
    v_maximum_f32 v6, v6, v8
    v_add3_u32 v7, 0x3e360, 0, v7
    v_add3_u32 v47, 0, v2, 0x36b60
    v_maximum_f32 v8, |v10|, |v4|
    v_maximum3_f32 v6, v6, 0x2edbe6ff, |v9|
    v_mad_u32 v7, 0xa0, v14, v7
    v_maximum3_f32 v6, v6, v8, |v5|
    v_div_scale_f32 v8, null, 0x43e00000, 0x43e00000, v6
    v_div_scale_f32 v11, vcc_lo, v6, 0x43e00000, v6
    v_rcp_f32_e32 v9, v8
    v_nop
    v_fma_f32 v10, -v8, v9, 1.0
    v_fmac_f32_e32 v9, v10, v9
    v_mul_f32_e32 v10, v11, v9
    v_fma_f32 v16, -v8, v10, v11
    v_fmac_f32_e32 v10, v16, v9
    v_fma_f32 v8, -v8, v10, v11
    v_mov_b16_e32 v11.h, 0
    v_div_fmas_f32 v8, v8, v9, v10
    v_mov_b16_e32 v16.l, v11.h
    v_mov_b16_e32 v16.h, v11.h
    v_mov_b16_e32 v17.l, v11.h
    v_mov_b16_e32 v17.h, v11.h
    v_div_fixup_f32 v6, v8, 0x43e00000, v6
    v_mov_b16_e32 v18.l, v11.h
    v_mov_b16_e32 v18.h, v11.h
    v_mov_b16_e32 v19.l, v11.h
    v_mov_b16_e32 v19.h, v11.h
    v_and_b32_e32 v8, 0x7fffff, v6
    v_bfe_u32 v6, v6, 23, 8
    v_mov_b16_e32 v9.l, v11.h
    v_mov_b16_e32 v9.h, v11.h
    v_mov_b16_e32 v10.l, v11.h
    v_cmp_ne_u32_e32 vcc_lo, 0, v8
    v_mov_b16_e32 v8.l, v11.h
    v_mov_b16_e32 v8.h, v11.h
    v_mov_b16_e32 v10.h, v11.h
    v_mov_b16_e32 v11.l, v11.h
    v_add_co_ci_u32_e64 v6, null, 0, v6, vcc_lo
    v_med3_u32 v46, v6, 1, 0xfe
    v_lshlrev_b32_e32 v6, 23, v46
    v_sub_nc_u32_e32 v6, 0x7f000000, v6
    v_fma_mix_f32_bf16 v48, v3, v6, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v49, v15, v6, neg(0) op_sel_hi:[1,0,0]
    v_pk_mul_f32 v[2:3], v[20:21], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[12:13], v[12:13], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[14:15], v[24:25], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[20:21], v[22:23], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[22:23], v[26:27], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[24:25], v[28:29], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[26:27], v[30:31], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[28:29], v[32:33], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[30:31], v[36:37], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[32:33], v[34:35], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[34:35], v[40:41], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[36:37], v[38:39], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[38:39], v[42:43], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[40:41], v[44:45], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[4:5], v[6:7], v[4:5] op_sel_hi:[0,1]
    v_maximumminimum_f32 v6, v48, s104, 0x43e00000
    v_maximumminimum_f32 v42, v49, s104, 0x43e00000
    v_maximumminimum_f32 v3, v3, s104, 0x43e00000
    v_maximumminimum_f32 v2, v2, s104, 0x43e00000
    v_maximumminimum_f32 v13, v13, s104, 0x43e00000
    v_maximumminimum_f32 v12, v12, s104, 0x43e00000
    v_maximumminimum_f32 v15, v15, s104, 0x43e00000
    v_maximumminimum_f32 v14, v14, s104, 0x43e00000
    v_maximumminimum_f32 v21, v21, s104, 0x43e00000
    v_maximumminimum_f32 v20, v20, s104, 0x43e00000
    v_maximumminimum_f32 v23, v23, s104, 0x43e00000
    v_maximumminimum_f32 v22, v22, s104, 0x43e00000
    v_maximumminimum_f32 v25, v25, s104, 0x43e00000
    v_maximumminimum_f32 v24, v24, s104, 0x43e00000
    v_maximumminimum_f32 v26, v26, s104, 0x43e00000
    v_maximumminimum_f32 v28, v28, s104, 0x43e00000
    v_maximumminimum_f32 v27, v27, s104, 0x43e00000
    v_maximumminimum_f32 v29, v29, s104, 0x43e00000
    v_maximumminimum_f32 v31, v31, s104, 0x43e00000
    v_maximumminimum_f32 v30, v30, s104, 0x43e00000
    v_maximumminimum_f32 v33, v33, s104, 0x43e00000
    v_maximumminimum_f32 v32, v32, s104, 0x43e00000
    v_maximumminimum_f32 v35, v35, s104, 0x43e00000
    v_maximumminimum_f32 v34, v34, s104, 0x43e00000
    v_maximumminimum_f32 v37, v37, s104, 0x43e00000
    v_maximumminimum_f32 v36, v36, s104, 0x43e00000
    v_maximumminimum_f32 v39, v39, s104, 0x43e00000
    v_maximumminimum_f32 v38, v38, s104, 0x43e00000
    v_maximumminimum_f32 v41, v41, s104, 0x43e00000
    v_maximumminimum_f32 v40, v40, s104, 0x43e00000
    v_maximumminimum_f32 v4, v4, s104, 0x43e00000
    v_maximumminimum_f32 v5, v5, s104, 0x43e00000
    v_cvt_pk_fp8_f32 v16.l, v6, v42
    v_cvt_pk_fp8_f32 v16.h, v2, v12 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v17.l, v3, v13
    v_cvt_pk_fp8_f32 v17.h, v14, v20 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v18.l, v15, v21
    v_cvt_pk_fp8_f32 v18.h, v22, v24 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v19.l, v23, v25
    v_cvt_pk_fp8_f32 v19.h, v26, v28 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v8.l, v27, v29
    v_cvt_pk_fp8_f32 v8.h, v30, v32 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v9.l, v31, v33
    v_cvt_pk_fp8_f32 v9.h, v34, v36 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v10.l, v35, v37
    v_cvt_pk_fp8_f32 v10.h, v38, v40 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v11.l, v39, v41
    v_cvt_pk_fp8_f32 v11.h, v4, v5 op_sel:[0,0,1]
    ds_store_b128 v47, v[16:19]
    ds_store_b128 v47, v[8:11] offset:16
    ds_store_b8 v7, v46
.L_11404:
    s_or_b32 exec_lo, exec_lo, s4
    s_mov_b32 s3, exec_lo
    v_cmpx_gt_i32_e32 0x320, v228
    s_cbranch_execz .L_11d34
    v_mul_hi_i32 v2, 0x66666667, v228
    v_lshrrev_b32_e32 v3, 31, v2
    v_ashrrev_i32_e32 v2, 6, v2
    v_add_nc_u32_e32 v6, v2, v3
    v_mul_lo_u32 v8, 0xa0, v6
    v_sub_nc_u32_e32 v7, v228, v8
    v_cmp_ne_u32_e32 vcc_lo, v228, v8
    v_lshlrev_b32_e32 v2, 5, v7
    s_and_b32 s2, s2, vcc_lo
    v_ashrrev_i32_e32 v3, 31, v2
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[4:5], v[2:3], 1, s[96:97]
    v_cndmask_b32_e64 v3, 0, 1, s2
    s_clause 0x1
    global_load_b128 v[16:19], v[4:5], off offset:48
    global_load_b128 v[28:31], v[4:5], off offset:32
    v_sub_nc_u32_e32 v14, v6, v3
    s_clause 0x1
    global_load_b128 v[20:23], v[4:5], off
    global_load_b128 v[24:27], v[4:5], off offset:16
    v_mad_u32 v2, 0x1400, v14, v2
    v_ashrrev_i32_e32 v3, 31, v2
    v_lshl_add_u64 v[4:5], v[2:3], 1, s[84:85]
    v_lshlrev_b32_e32 v3, 2, v14
    s_clause 0x2
    global_load_b128 v[32:35], v[4:5], off
    global_load_b128 v[36:39], v[4:5], off offset:48
    global_load_b128 v[40:43], v[4:5], off offset:16
    s_wait_loadcnt 0x8
    global_load_b128 v[44:47], v[4:5], off offset:32
    v_add3_u32 v3, 0, v3, 0x3e760
    ds_load_b32 v6, v3
    s_wait_loadcnt 0x7
    v_and_b32_e32 v57, 0xffff0000, v17
    s_wait_loadcnt 0x6
    v_and_b32_e32 v53, 0xffff0000, v30
    v_lshlrev_b32_e32 v52, 16, v30
    s_wait_loadcnt 0x5
    v_and_b32_e32 v9, 0xffff0000, v21
    v_lshlrev_b32_e32 v8, 16, v21
    v_and_b32_e32 v11, 0xffff0000, v22
    v_lshlrev_b32_e32 v10, 16, v22
    v_and_b32_e32 v13, 0xffff0000, v23
    v_lshlrev_b32_e32 v12, 16, v23
    s_wait_loadcnt 0x4
    v_and_b32_e32 v23, 0xffff0000, v24
    v_lshlrev_b32_e32 v22, 16, v24
    v_and_b32_e32 v49, 0xffff0000, v26
    v_lshlrev_b32_e32 v48, 16, v26
    v_and_b32_e32 v51, 0xffff0000, v25
    v_lshlrev_b32_e32 v50, 16, v25
    v_and_b32_e32 v25, 0xffff0000, v27
    v_lshlrev_b32_e32 v24, 16, v27
    v_and_b32_e32 v27, 0xffff0000, v28
    v_lshlrev_b32_e32 v26, 16, v28
    v_and_b32_e32 v55, 0xffff0000, v29
    v_lshlrev_b32_e32 v54, 16, v29
    v_and_b32_e32 v29, 0xffff0000, v31
    s_wait_loadcnt_dscnt 0x300
    v_fma_mix_f32_bf16 v3, v32, v6, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v15, v32, v6, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_and_b32_e32 v59, 0xffff0000, v34
    v_lshlrev_b32_e32 v58, 16, v34
    v_and_b32_e32 v61, 0xffff0000, v33
    v_lshlrev_b32_e32 v60, 16, v33
    s_wait_loadcnt 0x1
    v_and_b32_e32 v33, 0xffff0000, v40
    v_lshlrev_b32_e32 v32, 16, v40
    v_and_b32_e32 v63, 0xffff0000, v35
    v_lshlrev_b32_e32 v62, 16, v35
    v_and_b32_e32 v35, 0xffff0000, v41
    v_lshlrev_b32_e32 v34, 16, v41
    v_and_b32_e32 v41, 0xffff0000, v42
    v_lshlrev_b32_e32 v40, 16, v42
    v_lshlrev_b32_e32 v28, 16, v31
    v_and_b32_e32 v31, 0xffff0000, v16
    v_lshlrev_b32_e32 v30, 16, v16
    v_lshlrev_b32_e32 v56, 16, v17
    v_lshlrev_b32_e32 v16, 16, v39
    v_and_b32_e32 v17, 0xffff0000, v39
    s_wait_loadcnt 0x0
    v_and_b32_e32 v65, 0xffff0000, v44
    v_lshlrev_b32_e32 v64, 16, v44
    v_and_b32_e32 v67, 0xffff0000, v43
    v_lshlrev_b32_e32 v66, 16, v43
    v_and_b32_e32 v43, 0xffff0000, v45
    v_lshlrev_b32_e32 v42, 16, v45
    v_and_b32_e32 v45, 0xffff0000, v46
    v_lshlrev_b32_e32 v44, 16, v46
    v_and_b32_e32 v69, 0xffff0000, v36
    v_lshlrev_b32_e32 v68, 16, v36
    v_and_b32_e32 v71, 0xffff0000, v47
    v_lshlrev_b32_e32 v70, 16, v47
    v_and_b32_e32 v47, 0xffff0000, v37
    v_lshlrev_b32_e32 v46, 16, v37
    v_and_b32_e32 v37, 0xffff0000, v38
    v_lshlrev_b32_e32 v36, 16, v38
    v_fma_mixlo_bf16 v3, v3, v20, neg(0) op_sel_hi:[0,1,0]
    v_fma_mixlo_bf16 v15, v15, v20, neg(0) op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_mul_f32 v[20:21], v[6:7], v[60:61] op_sel_hi:[0,1]
    v_pk_mul_f32 v[38:39], v[6:7], v[58:59] op_sel_hi:[0,1]
    v_pk_mul_f32 v[58:59], v[6:7], v[62:63] op_sel_hi:[0,1]
    v_pk_mul_f32 v[32:33], v[6:7], v[32:33] op_sel_hi:[0,1]
    v_pk_mul_f32 v[40:41], v[6:7], v[40:41] op_sel_hi:[0,1]
    v_lshlrev_b32_e32 v4, 16, v19
    v_and_b32_e32 v5, 0xffff0000, v19
    v_and_b32_e32 v19, 0xffff0000, v18
    v_lshlrev_b32_e32 v18, 16, v18
    v_pk_mul_f32 v[34:35], v[6:7], v[34:35] op_sel_hi:[0,1]
    v_pk_mul_f32 v[60:61], v[6:7], v[66:67] op_sel_hi:[0,1]
    v_pk_mul_f32 v[62:63], v[6:7], v[64:65] op_sel_hi:[0,1]
    v_pk_mul_f32 v[44:45], v[6:7], v[44:45] op_sel_hi:[0,1]
    v_pk_mul_f32 v[64:65], v[6:7], v[70:71] op_sel_hi:[0,1]
    v_pk_mul_f32 v[36:37], v[6:7], v[36:37] op_sel_hi:[0,1]
    v_pk_mul_f32 v[16:17], v[6:7], v[16:17] op_sel_hi:[0,1]
    v_pk_mul_f32 v[10:11], v[38:39], v[10:11]
    v_pk_mul_f32 v[8:9], v[20:21], v[8:9]
    v_pk_mul_f32 v[20:21], v[32:33], v[22:23]
    v_pk_mul_f32 v[12:13], v[58:59], v[12:13]
    v_pk_mul_f32 v[32:33], v[40:41], v[48:49]
    v_pk_mul_f32 v[42:43], v[6:7], v[42:43] op_sel_hi:[0,1]
    v_pk_mul_f32 v[66:67], v[6:7], v[68:69] op_sel_hi:[0,1]
    v_pk_mul_f32 v[46:47], v[6:7], v[46:47] op_sel_hi:[0,1]
    v_pk_mul_f32 v[22:23], v[34:35], v[50:51]
    v_pk_mul_f32 v[26:27], v[62:63], v[26:27]
    v_pk_mul_f32 v[24:25], v[60:61], v[24:25]
    v_pk_mul_f32 v[38:39], v[44:45], v[52:53]
    v_pk_mul_f32 v[28:29], v[64:65], v[28:29]
    v_pk_mul_f32 v[18:19], v[36:37], v[18:19]
    v_pk_mul_f32 v[4:5], v[16:17], v[4:5]
    v_cvt_pk_bf16_f32 v6, v8, s0
    v_cvt_pk_bf16_f32 v8, v9, s0
    v_cvt_pk_bf16_f32 v9, v10, s0
    v_cvt_pk_bf16_f32 v10, v11, s0
    v_cvt_pk_bf16_f32 v11, v12, s0
    v_cvt_pk_bf16_f32 v16, v13, s0
    v_cvt_pk_bf16_f32 v17, v20, s0
    v_cvt_pk_bf16_f32 v36, v21, s0
    v_cvt_pk_bf16_f32 v32, v32, s0
    v_cvt_pk_bf16_f32 v33, v33, s0
    v_pk_mul_f32 v[34:35], v[42:43], v[54:55]
    v_pk_mul_f32 v[30:31], v[66:67], v[30:31]
    v_pk_mul_f32 v[40:41], v[46:47], v[56:57]
    v_cvt_pk_bf16_f32 v37, v23, s0
    v_cvt_pk_bf16_f32 v42, v22, s0
    v_cvt_pk_bf16_f32 v43, v25, s0
    v_cvt_pk_bf16_f32 v44, v24, s0
    v_cvt_pk_bf16_f32 v45, v27, s0
    v_cvt_pk_bf16_f32 v46, v26, s0
    v_cvt_pk_bf16_f32 v39, v39, s0
    v_cvt_pk_bf16_f32 v38, v38, s0
    v_cvt_pk_bf16_f32 v49, v29, s0
    v_lshlrev_b32_e32 v13, 16, v10
    v_lshlrev_b32_e32 v21, 16, v9
    v_lshlrev_b32_e32 v12, 16, v8
    v_lshlrev_b32_e32 v20, 16, v6
    v_lshlrev_b32_e32 v23, 16, v36
    v_lshlrev_b32_e32 v25, 16, v17
    v_lshlrev_b32_e32 v22, 16, v16
    v_lshlrev_b32_e32 v24, 16, v11
    v_lshlrev_b32_e32 v29, 16, v33
    v_lshlrev_b32_e32 v27, 16, v32
    v_cvt_pk_bf16_f32 v47, v34, s0
    v_cvt_pk_bf16_f32 v34, v35, s0
    v_cvt_pk_bf16_f32 v48, v28, s0
    v_cvt_pk_bf16_f32 v50, v30, s0
    v_cvt_pk_bf16_f32 v51, v31, s0
    v_cvt_pk_bf16_f32 v18, v18, s0
    v_cvt_pk_bf16_f32 v19, v19, s0
    v_lshlrev_b32_e32 v26, 16, v42
    v_lshlrev_b32_e32 v28, 16, v37
    v_lshlrev_b32_e32 v31, 16, v46
    v_lshlrev_b32_e32 v33, 16, v45
    v_lshlrev_b32_e32 v30, 16, v44
    v_lshlrev_b32_e32 v32, 16, v43
    v_lshlrev_b32_e32 v37, 16, v38
    v_lshlrev_b32_e32 v35, 16, v39
    v_maximum_f32 v6, |v20|, |v24|
    v_maximum_f32 v8, |v12|, |v22|
    v_maximum3_f32 v9, |v13|, |v23|, |v29|
    v_maximum3_f32 v10, |v21|, |v25|, |v27|
    v_cvt_pk_bf16_f32 v52, v41, s0
    v_cvt_pk_bf16_f32 v53, v40, s0
    v_lshlrev_b32_e32 v34, 16, v34
    v_lshlrev_b32_e32 v36, 16, v47
    v_lshlrev_b32_e32 v39, 16, v51
    v_lshlrev_b32_e32 v41, 16, v50
    v_lshlrev_b32_e32 v38, 16, v49
    v_lshlrev_b32_e32 v40, 16, v48
    v_lshlrev_b32_e32 v45, 16, v19
    v_lshlrev_b32_e32 v43, 16, v18
    v_maximum3_f32 v6, v6, |v26|, |v30|
    v_maximum3_f32 v8, v8, |v28|, |v32|
    v_maximum3_f32 v9, v9, |v33|, |v35|
    v_maximum3_f32 v10, v10, |v31|, |v37|
    v_lshlrev_b32_e32 v42, 16, v53
    v_lshlrev_b32_e32 v44, 16, v52
    v_maximum3_f32 v6, v6, |v36|, |v40|
    v_maximum3_f32 v8, v8, |v34|, |v38|
    v_maximum3_f32 v9, v9, |v39|, |v45|
    v_maximum3_f32 v10, v10, |v41|, |v43|
    v_mov_b16_e32 v11.l, v3.l
    v_mov_b16_e32 v16.l, v15.l
    v_cvt_pk_bf16_f32 v5, v4, v5
    v_maximum3_f32 v8, v8, |v44|, v9
    v_maximum3_f32 v6, v6, |v42|, v10
    v_lshlrev_b32_e32 v9, 16, v11
    v_lshlrev_b32_e32 v10, 16, v16
    v_lshlrev_b32_e32 v4, 16, v5
    v_and_b32_e32 v5, 0xffff0000, v5
    v_maximum_f32 v6, v6, v8
    v_add3_u32 v7, 0x3e360, 0, v7
    v_add3_u32 v47, 0, v2, 0x36b60
    v_maximum_f32 v8, |v10|, |v4|
    v_maximum3_f32 v6, v6, 0x2edbe6ff, |v9|
    v_mad_u32 v7, 0xa0, v14, v7
    v_maximum3_f32 v6, v6, v8, |v5|
    v_div_scale_f32 v8, null, 0x43e00000, 0x43e00000, v6
    v_div_scale_f32 v11, vcc_lo, v6, 0x43e00000, v6
    v_rcp_f32_e32 v9, v8
    v_nop
    v_fma_f32 v10, -v8, v9, 1.0
    v_fmac_f32_e32 v9, v10, v9
    v_mul_f32_e32 v10, v11, v9
    v_fma_f32 v16, -v8, v10, v11
    v_fmac_f32_e32 v10, v16, v9
    v_fma_f32 v8, -v8, v10, v11
    v_mov_b16_e32 v11.h, 0
    v_div_fmas_f32 v8, v8, v9, v10
    v_mov_b16_e32 v16.l, v11.h
    v_mov_b16_e32 v16.h, v11.h
    v_mov_b16_e32 v17.l, v11.h
    v_mov_b16_e32 v17.h, v11.h
    v_div_fixup_f32 v6, v8, 0x43e00000, v6
    v_mov_b16_e32 v18.l, v11.h
    v_mov_b16_e32 v18.h, v11.h
    v_mov_b16_e32 v19.l, v11.h
    v_mov_b16_e32 v19.h, v11.h
    v_and_b32_e32 v8, 0x7fffff, v6
    v_bfe_u32 v6, v6, 23, 8
    v_mov_b16_e32 v9.l, v11.h
    v_mov_b16_e32 v9.h, v11.h
    v_mov_b16_e32 v10.l, v11.h
    v_cmp_ne_u32_e32 vcc_lo, 0, v8
    v_mov_b16_e32 v8.l, v11.h
    v_mov_b16_e32 v8.h, v11.h
    v_mov_b16_e32 v10.h, v11.h
    v_mov_b16_e32 v11.l, v11.h
    v_add_co_ci_u32_e64 v6, null, 0, v6, vcc_lo
    v_med3_u32 v46, v6, 1, 0xfe
    v_lshlrev_b32_e32 v6, 23, v46
    v_sub_nc_u32_e32 v6, 0x7f000000, v6
    v_fma_mix_f32_bf16 v48, v3, v6, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v49, v15, v6, neg(0) op_sel_hi:[1,0,0]
    v_pk_mul_f32 v[2:3], v[20:21], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[12:13], v[12:13], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[14:15], v[24:25], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[20:21], v[22:23], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[22:23], v[26:27], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[24:25], v[28:29], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[26:27], v[30:31], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[28:29], v[32:33], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[30:31], v[36:37], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[32:33], v[34:35], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[34:35], v[40:41], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[36:37], v[38:39], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[38:39], v[42:43], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[40:41], v[44:45], v[6:7] op_sel_hi:[1,0]
    v_pk_mul_f32 v[4:5], v[6:7], v[4:5] op_sel_hi:[0,1]
    v_maximumminimum_f32 v6, v48, s104, 0x43e00000
    v_maximumminimum_f32 v42, v49, s104, 0x43e00000
    v_maximumminimum_f32 v3, v3, s104, 0x43e00000
    v_maximumminimum_f32 v2, v2, s104, 0x43e00000
    v_maximumminimum_f32 v13, v13, s104, 0x43e00000
    v_maximumminimum_f32 v12, v12, s104, 0x43e00000
    v_maximumminimum_f32 v15, v15, s104, 0x43e00000
    v_maximumminimum_f32 v14, v14, s104, 0x43e00000
    v_maximumminimum_f32 v21, v21, s104, 0x43e00000
    v_maximumminimum_f32 v20, v20, s104, 0x43e00000
    v_maximumminimum_f32 v23, v23, s104, 0x43e00000
    v_maximumminimum_f32 v22, v22, s104, 0x43e00000
    v_maximumminimum_f32 v25, v25, s104, 0x43e00000
    v_maximumminimum_f32 v24, v24, s104, 0x43e00000
    v_maximumminimum_f32 v26, v26, s104, 0x43e00000
    v_maximumminimum_f32 v28, v28, s104, 0x43e00000
    v_maximumminimum_f32 v27, v27, s104, 0x43e00000
    v_maximumminimum_f32 v29, v29, s104, 0x43e00000
    v_maximumminimum_f32 v31, v31, s104, 0x43e00000
    v_maximumminimum_f32 v30, v30, s104, 0x43e00000
    v_maximumminimum_f32 v33, v33, s104, 0x43e00000
    v_maximumminimum_f32 v32, v32, s104, 0x43e00000
    v_maximumminimum_f32 v35, v35, s104, 0x43e00000
    v_maximumminimum_f32 v34, v34, s104, 0x43e00000
    v_maximumminimum_f32 v37, v37, s104, 0x43e00000
    v_maximumminimum_f32 v36, v36, s104, 0x43e00000
    v_maximumminimum_f32 v39, v39, s104, 0x43e00000
    v_maximumminimum_f32 v38, v38, s104, 0x43e00000
    v_maximumminimum_f32 v41, v41, s104, 0x43e00000
    v_maximumminimum_f32 v40, v40, s104, 0x43e00000
    v_maximumminimum_f32 v4, v4, s104, 0x43e00000
    v_maximumminimum_f32 v5, v5, s104, 0x43e00000
    v_cvt_pk_fp8_f32 v16.l, v6, v42
    v_cvt_pk_fp8_f32 v16.h, v2, v12 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v17.l, v3, v13
    v_cvt_pk_fp8_f32 v17.h, v14, v20 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v18.l, v15, v21
    v_cvt_pk_fp8_f32 v18.h, v22, v24 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v19.l, v23, v25
    v_cvt_pk_fp8_f32 v19.h, v26, v28 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v8.l, v27, v29
    v_cvt_pk_fp8_f32 v8.h, v30, v32 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v9.l, v31, v33
    v_cvt_pk_fp8_f32 v9.h, v34, v36 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v10.l, v35, v37
    v_cvt_pk_fp8_f32 v10.h, v38, v40 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v11.l, v39, v41
    v_cvt_pk_fp8_f32 v11.h, v4, v5 op_sel:[0,0,1]
    ds_store_b128 v47, v[16:19]
    ds_store_b128 v47, v[8:11] offset:16
    ds_store_b8 v7, v46
.L_11d34:
    s_or_b32 exec_lo, exec_lo, s3
    v_mul_u32_u24_e32 v2, 20, v1
    s_add_co_i32 s4, s78, 0xffffff70
    s_mov_b32 s3, s41
    s_lshr_b32 s2, s4, 2
    s_wait_dscnt 0x0
    v_or_b32_e32 v2, s16, v2
    s_mul_i32 s2, s2, 0x55000
    s_barrier_signal 2
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[2:3], s[94:95], s[2:3]
    s_movk_i32 s6, 0x2000
    v_mul_u32_u24_e32 v194, 0x880, v2
    v_mad_u32_u24 v19, 0x4800, v1, s6
    s_movk_i32 s6, 0x2200
    v_mul_u32_u24_e32 v6, 5, v1
    v_mov_b32_e32 v3, v195
    v_add_nc_u64_e32 v[4:5], s[2:3], v[194:195]
    v_lshlrev_b32_e32 v194, 4, v221
    v_mad_u32_u24 v20, 0x4800, v1, s6
    s_movk_i32 s6, 0x2400
    v_mov_b32_e32 v7, v195
    v_lshl_or_b32 v21, v6, 2, s16
    v_or_b32_e32 v2, 0x200, v194
    v_add_nc_u64_e32 v[8:9], v[4:5], v[194:195]
    v_or_b32_e32 v13, v19, v194
    v_or_b32_e32 v6, 0x400, v194
    v_mad_u32_u24 v12, 0x4800, v1, s6
    v_add_nc_u64_e32 v[10:11], v[2:3], v[4:5]
    v_or_b32_e32 v14, v20, v194
    s_barrier_wait 1
    global_load_async_to_lds_b128 v13, v[8:9], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v14, v[10:11], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[8:9], v[6:7], v[4:5]
    v_or_b32_e32 v12, v12, v194
    v_add_nc_u32_e32 v13, 4, v21
    s_movk_i32 s6, 0x2600
    v_or_b32_e32 v10, 0x600, v194
    v_mov_b32_e32 v11, v195
    global_load_async_to_lds_b128 v12, v[8:9], off th:TH_LOAD_NT
    v_mad_u32_u24 v14, 0x4800, v1, s6
    v_lshlrev_b32_e32 v22, 4, v226
    v_mul_u32_u24_e32 v12, 0x880, v13
    v_mov_b32_e32 v13, v195
    v_add_nc_u64_e32 v[8:9], v[10:11], v[4:5]
    v_or_b32_e32 v16, v14, v194
    v_or_b32_e32 v14, 0x800, v22
    v_mov_b32_e32 v15, v195
    s_movk_i32 s6, 0x2900
    v_add_nc_u64_e32 v[12:13], s[2:3], v[12:13]
    v_add_nc_u32_e32 v23, 0x600, v20
    v_mul_u32_u24_e32 v18, 0x4800, v1
    v_mad_u32_u24 v17, 0x4800, v1, s6
    v_add_nc_u64_e32 v[4:5], v[4:5], v[14:15]
    global_load_async_to_lds_b128 v16, v[8:9], off th:TH_LOAD_NT
    v_or_b32_e32 v16, v23, v22
    v_add_nc_u64_e32 v[8:9], v[12:13], v[194:195]
    v_add_nc_u32_e32 v36, v17, v194
    v_or_b32_e32 v24, v18, v194
    global_load_async_to_lds_b128 v16, v[4:5], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v36, v[8:9], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[4:5], v[2:3], v[12:13]
    v_add3_u32 v16, 0x2b00, 0, v24
    v_add_nc_u32_e32 v25, 8, v21
    v_add_nc_u64_e32 v[8:9], v[6:7], v[12:13]
    v_add3_u32 v26, 0x2d00, 0, v24
    v_add_nc_u32_e32 v37, 0x800, v17
    global_load_async_to_lds_b128 v16, v[4:5], off th:TH_LOAD_NT
    v_mul_u32_u24_e32 v4, 0x880, v25
    v_mov_b32_e32 v5, v195
    global_load_async_to_lds_b128 v26, v[8:9], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[8:9], v[10:11], v[12:13]
    v_add3_u32 v16, 0x2f00, 0, v24
    v_add_nc_u64_e32 v[4:5], s[2:3], v[4:5]
    v_add_nc_u64_e32 v[12:13], v[12:13], v[14:15]
    v_add_nc_u32_e32 v38, 0x1000, v20
    v_or_b32_e32 v17, v37, v22
    global_load_async_to_lds_b128 v16, v[8:9], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[8:9], v[4:5], v[194:195]
    v_or_b32_e32 v16, v38, v194
    global_load_async_to_lds_b128 v17, v[12:13], off th:TH_LOAD_NT
    v_add_nc_u32_e32 v25, v20, v194
    v_add_nc_u32_e32 v17, 12, v21
    global_load_async_to_lds_b128 v16, v[8:9], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[8:9], v[2:3], v[4:5]
    v_add_nc_u32_e32 v26, 0x1200, v25
    v_mul_u32_u24_e32 v16, 0x880, v17
    v_mov_b32_e32 v17, v195
    v_add_nc_u64_e32 v[12:13], v[6:7], v[4:5]
    v_add_nc_u32_e32 v27, 0x1400, v25
    global_load_async_to_lds_b128 v26, v[8:9], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[8:9], s[2:3], v[16:17]
    v_add_nc_u32_e32 v39, 0x1800, v20
    global_load_async_to_lds_b128 v27, v[12:13], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[12:13], v[10:11], v[4:5]
    v_add_nc_u32_e32 v26, 0x1600, v25
    v_add_nc_u64_e32 v[4:5], v[4:5], v[14:15]
    v_or_b32_e32 v27, v39, v22
    v_add_nc_u64_e32 v[16:17], v[8:9], v[194:195]
    v_add3_u32 v40, 0x3b00, v18, v194
    global_load_async_to_lds_b128 v26, v[12:13], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v27, v[4:5], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v40, v[16:17], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[4:5], v[2:3], v[8:9]
    v_add3_u32 v16, 0x3d00, 0, v24
    v_add_nc_u64_e32 v[12:13], v[6:7], v[8:9]
    v_add_nc_u32_e32 v18, 16, v21
    v_add3_u32 v17, 0x3f00, 0, v24
    global_load_async_to_lds_b128 v16, v[4:5], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v17, v[12:13], off th:TH_LOAD_NT
    v_mul_u32_u24_e32 v4, 0x880, v18
    v_mov_b32_e32 v5, v195
    v_add_nc_u32_e32 v41, 0x2100, v20
    v_add_nc_u64_e32 v[12:13], v[10:11], v[8:9]
    s_movk_i32 s6, 0x4400
    v_add3_u32 v16, 0x4100, 0, v24
    v_add_nc_u64_e32 v[4:5], s[2:3], v[4:5]
    v_add_nc_u64_e32 v[8:9], v[8:9], v[14:15]
    v_or_b32_e32 v17, v41, v22
    v_mad_u32_u24 v42, 0x4800, v1, s6
    global_load_async_to_lds_b128 v16, v[12:13], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v17, v[8:9], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[8:9], v[4:5], v[194:195]
    v_or_b32_e32 v12, v42, v194
    v_mad_u32_u24 v13, 0x4800, v1, 0x4800
    v_add_nc_u64_e32 v[2:3], v[2:3], v[4:5]
    v_add_nc_u32_e32 v16, 0x2400, v25
    v_add_nc_u64_e32 v[6:7], v[6:7], v[4:5]
    global_load_async_to_lds_b128 v12, v[8:9], off th:TH_LOAD_NT
    v_or_b32_e32 v8, v13, v194
    s_movk_i32 s2, 0x4a00
    global_load_async_to_lds_b128 v16, v[2:3], off th:TH_LOAD_NT
    v_mad_u32_u24 v9, 0x4800, v1, s2
    s_mov_b32 s2, 0x36b60
    global_load_async_to_lds_b128 v8, v[6:7], off th:TH_LOAD_NT
    v_mad_u32_u24 v8, 0x1400, v227, s2
    v_add_nc_u32_e32 v43, 0x2a00, v20
    s_wait_loadcnt 0x4
    v_lshlrev_b32_e32 v44, 6, v221
    v_add_nc_u64_e32 v[2:3], v[10:11], v[4:5]
    v_or_b32_e32 v6, v9, v194
    s_wait_loadcnt 0x3
    v_mad_u32_u24 v45, 0x280, v1, v8
    v_add_nc_u64_e32 v[4:5], v[4:5], v[14:15]
    v_or_b32_e32 v7, v43, v22
    s_mov_b32 s2, 0x3e360
    v_add_nc_u32_e32 v14, v19, v44
    v_mad_u32_u24 v19, 0xa0, v227, s2
    v_or_b32_e32 v30, v45, v208
    global_load_async_to_lds_b128 v6, v[2:3], off th:TH_LOAD_NT
    v_or_b32_e32 v18, v23, v223
    global_load_async_to_lds_b128 v7, v[4:5], off th:TH_LOAD_NT
    s_wait_asynccnt 0x14
    ds_load_b128 v[2:5], v14
    ds_load_b128 v[6:9], v14 offset:16
    ds_load_b128 v[10:13], v14 offset:32
    ds_load_b128 v[14:17], v14 offset:48
    ds_load_b32 v34, v18
    s_wait_dscnt 0x0
    v_mad_u32_u24 v77, v1, 20, v19
    ds_load_b128 v[18:21], v30
    ds_load_b128 v[22:25], v30 offset:32
    ds_load_b128 v[26:29], v30 offset:64
    ds_load_b128 v[30:33], v30 offset:96
    ds_load_b32 v35, v77
    v_add_nc_u32_e32 v45, 0x80, v45
    v_mad_u32_u24 v36, v221, 48, v36
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[2:17], v[18:33], 0, v34, v35
    s_wait_asynccnt 0xf
    ds_load_b128 v[2:5], v36
    ds_load_b128 v[6:9], v36 offset:16
    s_wait_loadcnt 0x2
    v_add_nc_u32_e32 v62, v45, v208
    v_add_nc_u32_e32 v46, v42, v44
    s_wait_loadcnt 0x0
    v_or_b32_e32 v50, v43, v223
    v_nop
    v_or_b32_e32 v30, v45, v208
    v_or_b32_e32 v18, v37, v223
    ds_load_b128 v[10:13], v36 offset:32
    ds_load_b128 v[14:17], v36 offset:48
    ds_load_b32 v34, v18
    s_wait_dscnt 0x0
    ds_load_b128 v[18:21], v30
    ds_load_b128 v[22:25], v30 offset:32
    ds_load_b128 v[26:29], v30 offset:64
    ds_load_b128 v[30:33], v30 offset:96
    ds_load_b32 v35, v77 offset:4
    v_add_nc_u32_e32 v36, v38, v44
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[2:17], v[18:33], v[66:73], v34, v35
    s_wait_asynccnt 0xa
    ds_load_b128 v[2:5], v36
    ds_load_b128 v[6:9], v36 offset:16
    v_nop
    v_nop
    v_nop
    v_nop
    v_or_b32_e32 v18, v39, v223
    ds_load_b128 v[10:13], v36 offset:32
    ds_load_b128 v[14:17], v36 offset:48
    ds_load_b32 v34, v18
    s_wait_dscnt 0x0
    ds_load_b128 v[18:21], v62 offset:128
    ds_load_b128 v[22:25], v62 offset:160
    ds_load_b128 v[26:29], v62 offset:192
    ds_load_b128 v[30:33], v62 offset:224
    ds_load_b32 v35, v77 offset:8
    v_mad_u32_u24 v36, v221, 48, v40
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[2:17], v[18:33], v[66:73], v34, v35
    s_wait_asynccnt 0x5
    v_nop
    v_nop
    v_nop
    v_nop
    v_or_b32_e32 v18, v41, v223
    ds_load_b128 v[2:5], v36
    ds_load_b128 v[6:9], v36 offset:16
    ds_load_b128 v[10:13], v36 offset:32
    ds_load_b128 v[14:17], v36 offset:48
    ds_load_b32 v74, v18
    s_wait_dscnt 0x0
    ds_load_b128 v[18:21], v62 offset:256
    ds_load_b128 v[22:25], v62 offset:288
    ds_load_b128 v[26:29], v62 offset:320
    ds_load_b128 v[30:33], v62 offset:352
    ds_load_b32 v75, v77 offset:12
    s_wait_asynccnt 0x0
    ds_load_b128 v[34:37], v46
    ds_load_b128 v[38:41], v46 offset:16
    ds_load_b128 v[42:45], v46 offset:32
    ds_load_b128 v[46:49], v46 offset:48
    ds_load_b32 v76, v50
    s_wait_dscnt 0x0
    ds_load_b128 v[50:53], v62 offset:384
    ds_load_b128 v[54:57], v62 offset:416
    ds_load_b128 v[58:61], v62 offset:448
    ds_load_b128 v[62:65], v62 offset:480
    ds_load_b32 v77, v77 offset:16
    s_wait_dscnt 0xa
    v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[2:17], v[18:33], v[66:73], v74, v75
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[34:49], v[50:65], v[66:73], v76, v77
    v_nop
    v_nop
    v_nop
    v_add_nc_u32_e32 v2, 0x11800, v225
    v_add_nc_u32_e32 v3, 0x11810, v225
    ds_store_b128 v2, v[66:69]
    ds_store_b128 v3, v[70:73]
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s2, s5
    s_cbranch_execz .L_128c8
    v_lshlrev_b32_e32 v2, 5, v221
    v_cmp_gt_u32_e32 vcc_lo, 5, v221
    v_or_b32_e32 v3, 0x11800, v2
    v_or_b32_e32 v6, 0x11810, v2
    v_or_b32_e32 v10, 0x400, v2
    ds_load_b128 v[2:5], v3
    ds_load_b128 v[6:9], v6
    v_add_nc_u32_e32 v56, 0x11800, v10
    v_add_nc_u32_e32 v57, 0x11810, v10
    ds_load_b128 v[10:13], v56
    ds_load_b128 v[14:17], v57
    ds_load_b128 v[18:21], v56 offset:1024
    ds_load_b128 v[22:25], v57 offset:1024
    ds_load_b128 v[26:29], v56 offset:2048
    ds_load_b128 v[30:33], v56 offset:3072
    ds_load_b128 v[34:37], v57 offset:2048
    ds_load_b128 v[38:41], v57 offset:3072
    ds_load_b128 v[42:45], v56 offset:4096
    ds_load_b128 v[46:49], v56 offset:5120
    s_wait_dscnt 0xb
    v_pk_add_f32 v[2:3], v[2:3], 0 op_sel_hi:[1,0]
    v_pk_add_f32 v[50:51], v[4:5], 0 op_sel_hi:[1,0]
    s_wait_dscnt 0xa
    v_pk_add_f32 v[52:53], v[6:7], 0 op_sel_hi:[1,0]
    v_pk_add_f32 v[54:55], v[8:9], 0 op_sel_hi:[1,0]
    s_wait_dscnt 0x9
    v_pk_add_f32 v[10:11], v[2:3], v[10:11]
    v_pk_add_f32 v[50:51], v[50:51], v[12:13]
    s_wait_dscnt 0x8
    v_pk_add_f32 v[14:15], v[52:53], v[14:15]
    v_pk_add_f32 v[16:17], v[54:55], v[16:17]
    ds_load_b128 v[2:5], v57 offset:4096
    ds_load_b128 v[6:9], v57 offset:5120
    s_wait_dscnt 0x9
    v_pk_add_f32 v[18:19], v[10:11], v[18:19]
    v_pk_add_f32 v[20:21], v[50:51], v[20:21]
    s_wait_dscnt 0x8
    v_pk_add_f32 v[22:23], v[14:15], v[22:23]
    v_pk_add_f32 v[24:25], v[16:17], v[24:25]
    ds_load_b128 v[10:13], v56 offset:6144
    s_wait_dscnt 0x8
    v_pk_add_f32 v[18:19], v[18:19], v[26:27]
    ds_load_b128 v[14:17], v57 offset:6144
    v_pk_add_f32 v[20:21], v[20:21], v[28:29]
    s_wait_dscnt 0x7
    v_pk_add_f32 v[22:23], v[22:23], v[34:35]
    v_pk_add_f32 v[24:25], v[24:25], v[36:37]
    v_pk_add_f32 v[18:19], v[18:19], v[30:31]
    v_pk_add_f32 v[20:21], v[20:21], v[32:33]
    s_wait_dscnt 0x6
    v_pk_add_f32 v[22:23], v[22:23], v[38:39]
    v_pk_add_f32 v[24:25], v[24:25], v[40:41]
    s_wait_dscnt 0x5
    v_pk_add_f32 v[18:19], v[18:19], v[42:43]
    v_pk_add_f32 v[20:21], v[20:21], v[44:45]
    s_wait_dscnt 0x3
    v_pk_add_f32 v[2:3], v[22:23], v[2:3]
    v_pk_add_f32 v[4:5], v[24:25], v[4:5]
    v_pk_add_f32 v[18:19], v[18:19], v[46:47]
    v_pk_add_f32 v[20:21], v[20:21], v[48:49]
    s_wait_dscnt 0x2
    v_pk_add_f32 v[6:7], v[2:3], v[6:7]
    v_pk_add_f32 v[8:9], v[4:5], v[8:9]
    s_wait_dscnt 0x1
    v_pk_add_f32 v[2:3], v[18:19], v[10:11]
    v_pk_add_f32 v[4:5], v[20:21], v[12:13]
    s_wait_dscnt 0x0
    v_pk_add_f32 v[6:7], v[6:7], v[14:15]
    v_pk_add_f32 v[8:9], v[8:9], v[16:17]
    v_permlanex16_b32 v10, v2, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v12, v3, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v14, v4, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v15, v5, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v11, v6, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v13, v7, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v16, v8, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v17, v9, vcc_hi, 0xfedcba98
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_128c8
    v_minimum_f32 v9, 0x41200000, v9
    v_minimum_f32 v8, 0x41200000, v8
    v_minimum_f32 v7, 0x41200000, v7
    v_minimum_f32 v6, 0x41200000, v6
    v_minimum_f32 v5, 0x41200000, v5
    v_minimum_f32 v4, 0x41200000, v4
    v_pk_mul_f32 v[18:19], v[8:9], s[68:69] op_sel_hi:[1,0]
    v_minimum_f32 v3, 0x41200000, v3
    v_minimum_f32 v2, 0x41200000, v2
    v_pk_mul_f32 v[20:21], v[6:7], s[68:69] op_sel_hi:[1,0]
    v_minimummaximum_f32 v17, v17, 0x41200000, s61
    v_exp_f32_e32 v24, v19
    v_minimummaximum_f32 v16, v16, 0x41200000, s61
    v_exp_f32_e32 v25, v18
    v_nop
    v_pk_mul_f32 v[18:19], v[4:5], s[68:69] op_sel_hi:[1,0]
    v_pk_mul_f32 v[22:23], v[2:3], s[68:69] op_sel_hi:[1,0]
    v_exp_f32_e32 v21, v21
    v_minimummaximum_f32 v15, v15, 0x41200000, s61
    v_exp_f32_e32 v20, v20
    v_minimummaximum_f32 v14, v14, 0x41200000, s61
    v_exp_f32_e32 v26, v19
    v_nop
    v_add_f32_e32 v19, 1.0, v24
    v_add_f32_e32 v24, 1.0, v25
    v_exp_f32_e32 v25, v18
    v_minimummaximum_f32 v13, v13, 0x41200000, s61
    v_exp_f32_e32 v23, v23
    s_lshl_b32 s3, s4, 5
    v_exp_f32_e32 v22, v22
    v_add_f32_e32 v25, 1.0, v25
    v_rcp_f32_e32 v19, v19
    v_add_f32_e32 v23, 1.0, v23
    v_rcp_f32_e32 v18, v24
    v_nop
    v_add_f32_e32 v24, 1.0, v21
    v_add_f32_e32 v21, 1.0, v26
    v_add_f32_e32 v22, 1.0, v22
    v_pk_mul_f32 v[8:9], v[8:9], v[18:19]
    v_rcp_f32_e32 v19, v21
    v_pk_mul_f32 v[8:9], v[8:9], v[16:17]
    v_rcp_f32_e32 v18, v25
    v_nop
    v_add_f32_e32 v25, 1.0, v20
    v_rcp_f32_e32 v21, v23
    v_minimummaximum_f32 v17, v12, 0x41200000, s61
    v_rcp_f32_e32 v20, v22
    v_minimummaximum_f32 v16, v10, 0x41200000, s61
    v_rcp_f32_e32 v23, v24
    v_minimummaximum_f32 v12, v11, 0x41200000, s61
    v_rcp_f32_e32 v22, v25
    v_pk_mul_f32 v[4:5], v[4:5], v[18:19]
    v_cvt_pk_bf16_f32 v8, v8, v9
    v_pk_mul_f32 v[2:3], v[2:3], v[20:21]
    v_pk_mul_f32 v[4:5], v[4:5], v[14:15]
    v_pk_mul_f32 v[6:7], v[6:7], v[22:23]
    v_pk_mul_f32 v[2:3], v[2:3], v[16:17]
    v_cvt_pk_bf16_f32 v10, v4, v5
    v_pk_mul_f32 v[4:5], v[6:7], v[12:13]
    v_cvt_pk_bf16_f32 v2, v2, v3
    v_and_b32_e32 v3, 0xffff0000, v10
    v_and_b32_e32 v6, 0xffff, v10
    v_cvt_pk_bf16_f32 v4, v4, v5
    v_and_b32_e32 v5, 0xffff0000, v2
    v_and_b32_e32 v7, 0xffff, v2
    v_mad_u32_u24 v10, 0x900, v221, s3
    v_or_b32_e32 v2, v3, v6
    v_and_b32_e32 v6, 0xffff0000, v8
    v_and_b32_e32 v9, 0xffff0000, v4
    v_and_b32_e32 v8, 0xffff, v8
    v_and_b32_e32 v11, 0xffff, v4
    v_or_b32_e32 v4, v5, v7
    v_mov_b32_e32 v5, s18
    v_mov_b32_e32 v3, s18
    v_or_b32_e32 v6, v6, v8
    v_or_b32_e32 v8, v9, v11
    v_mov_b32_e32 v9, s18
    v_mov_b32_e32 v7, s18
    s_clause 0x3
    global_store_b64 v10, v[4:5], s[92:93] scope:SCOPE_SYS
    global_store_b64 v10, v[2:3], s[92:93] offset:8 scope:SCOPE_SYS
    global_store_b64 v10, v[8:9], s[92:93] offset:16 scope:SCOPE_SYS
    global_store_b64 v10, v[6:7], s[92:93] offset:24 scope:SCOPE_SYS
.L_128c8:
    s_or_b32 exec_lo, exec_lo, s2
    s_add_co_i32 s4, s78, 0xffffff6a
    s_cmp_gt_u32 s4, 5
    s_cbranch_scc1 .L_13254
    s_and_saveexec_b32 s5, s0
    s_cbranch_execz .L_1295c
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    global_load_b32 v2, v195, s[42:43] offset:424 scope:SCOPE_DEV
    s_wait_loadcnt 0x0
    v_cmp_lt_i32_e32 vcc_lo, 0x9f, v2
    s_cbranch_vccnz .L_1294c
    s_mov_b64 s[2:3], 0
.L_12914:
    s_sleep 1
    global_load_b32 v2, v195, s[42:43] offset:424 scope:SCOPE_DEV
    v_cmp_gt_u64_e64 s6, 0x8f0d17f, s[2:3]
    s_add_nc_u64 s[2:3], s[2:3], 1
    s_wait_loadcnt 0x0
    v_cmp_gt_i32_e32 vcc_lo, 0xa0, v2
    s_and_b32 s6, s6, vcc_lo
    s_and_b32 vcc_lo, exec_lo, s6
    s_cbranch_vccnz .L_12914
.L_1294c:
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
.L_1295c:
    s_or_b32 exec_lo, exec_lo, s5
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_add_nc_u64 s[12:13], s[82:83], 0x70000
    s_mov_b32 s2, exec_lo
    s_barrier_wait 1
    v_cmpx_gt_i32_e32 0xc8, v198
    s_cbranch_execz .L_12cdc
    v_mul_hi_i32 v2, 0x51eb851f, v198
    v_lshrrev_b32_e32 v3, 31, v2
    v_ashrrev_i32_e32 v2, 3, v2
    v_add_nc_u32_e32 v2, v2, v3
    v_mul_lo_u32 v3, v2, 25
    v_cmp_ne_u32_e32 vcc_lo, v198, v3
    v_sub_nc_u32_e32 v3, v198, v3
    s_and_b32 s1, s1, vcc_lo
    v_cndmask_b32_e64 v4, 0, 1, s1
    s_mul_i32 s1, s4, 0x1b00
    v_sub_nc_u32_e32 v2, v2, v4
    v_lshl_add_u32 v2, v2, 5, v3
    v_add_nc_u32_e32 v3, s1, v2
    v_add3_u32 v4, 0x100, s1, v2
    s_mul_i32 s1, s4, 27
    global_load_b32 v5, v3, s[90:91] scale_offset
    global_load_b32 v6, v4, s[90:91] scale_offset
    v_add_nc_u32_e32 v7, 0x100, v4
    v_add_nc_u32_e32 v8, 0x200, v4
    v_add_nc_u32_e32 v9, 0x300, v4
    v_add_nc_u32_e32 v10, 0x400, v4
    v_add_nc_u32_e32 v11, 0x500, v4
    global_load_b32 v7, v7, s[90:91] scale_offset
    global_load_b32 v8, v8, s[90:91] scale_offset
    global_load_b32 v9, v9, s[90:91] scale_offset
    global_load_b32 v10, v10, s[90:91] scale_offset
    v_add_nc_u32_e32 v12, 0x600, v4
    global_load_b32 v11, v11, s[90:91] scale_offset
    v_add_nc_u32_e32 v13, 0x700, v4
    v_add_nc_u32_e32 v14, 0x800, v4
    v_add_nc_u32_e32 v15, 0x900, v4
    global_load_b32 v12, v12, s[90:91] scale_offset
    v_add_nc_u32_e32 v16, 0xa00, v4
    global_load_b32 v13, v13, s[90:91] scale_offset
    global_load_b32 v14, v14, s[90:91] scale_offset
    global_load_b32 v15, v15, s[90:91] scale_offset
    v_add_nc_u32_e32 v17, 0xb00, v4
    global_load_b32 v16, v16, s[90:91] scale_offset
    v_add_nc_u32_e32 v18, 0xc00, v4
    v_add_nc_u32_e32 v19, 0xd00, v4
    v_add_nc_u32_e32 v20, 0xe00, v4
    global_load_b32 v17, v17, s[90:91] scale_offset
    v_add_nc_u32_e32 v21, 0xf00, v4
    global_load_b32 v18, v18, s[90:91] scale_offset
    global_load_b32 v19, v19, s[90:91] scale_offset
    global_load_b32 v20, v20, s[90:91] scale_offset
    v_add_nc_u32_e32 v22, 0x1000, v4
    global_load_b32 v21, v21, s[90:91] scale_offset
    v_add_nc_u32_e32 v23, 0x1100, v4
    v_add_nc_u32_e32 v24, 0x1200, v4
    v_add_nc_u32_e32 v25, 0x1300, v4
    global_load_b32 v22, v22, s[90:91] scale_offset
    v_add_nc_u32_e32 v26, 0x1400, v4
    global_load_b32 v23, v23, s[90:91] scale_offset
    global_load_b32 v24, v24, s[90:91] scale_offset
    global_load_b32 v25, v25, s[90:91] scale_offset
    v_add_nc_u32_e32 v27, 0x1500, v4
    global_load_b32 v26, v26, s[90:91] scale_offset
    v_add_nc_u32_e32 v28, 0x1600, v4
    s_min_u32 s3, s1, 0x86
    v_add_nc_u32_e32 v4, 0x1700, v4
    global_load_b32 v27, v27, s[90:91] scale_offset
    s_lshl_b32 s3, s3, 8
    global_load_b32 v28, v28, s[90:91] scale_offset
    v_add3_u32 v29, v2, s3, 0x1900
    s_min_u32 s1, s1, 0x85
    global_load_b32 v29, v29, s[90:91] scale_offset
    global_load_b32 v4, v4, s[90:91] scale_offset
    s_lshl_b32 s1, s1, 8
    s_cmp_eq_u32 s4, 5
    v_add3_u32 v2, v2, s1, 0x1a00
    s_cselect_b32 s1, -1, 0
    v_mad_u32 v3, 0xffffe600, s4, v3
    global_load_b32 v2, v2, s[90:91] scale_offset
    s_wait_loadcnt 0x1a
    v_add_f32_e32 v5, 0, v5
    s_wait_loadcnt 0x19
    v_add_f32_e32 v5, v5, v6
    s_wait_loadcnt 0x18
    v_add_f32_e32 v5, v5, v7
    s_wait_loadcnt 0x17
    v_add_f32_e32 v5, v5, v8
    s_wait_loadcnt 0x16
    v_add_f32_e32 v5, v5, v9
    s_wait_loadcnt 0x15
    v_add_f32_e32 v5, v5, v10
    s_wait_loadcnt 0x14
    v_add_f32_e32 v5, v5, v11
    s_wait_loadcnt 0x13
    v_add_f32_e32 v5, v5, v12
    s_wait_loadcnt 0x12
    v_add_f32_e32 v5, v5, v13
    s_wait_loadcnt 0x11
    v_add_f32_e32 v5, v5, v14
    s_wait_loadcnt 0x10
    v_add_f32_e32 v5, v5, v15
    s_wait_loadcnt 0x2
    v_cndmask_b32_e64 v6, v29, 0, s1
    v_add_f32_e32 v5, v5, v16
    v_add_f32_e32 v5, v5, v17
    s_wait_loadcnt 0x0
    v_cndmask_b32_e64 v2, v2, 0, s1
    v_add_f32_e32 v5, v5, v18
    v_add_f32_e32 v5, v5, v19
    v_add_f32_e32 v5, v5, v20
    v_add_f32_e32 v5, v5, v21
    v_add_f32_e32 v5, v5, v22
    v_add_f32_e32 v5, v5, v23
    v_add_f32_e32 v5, v5, v24
    v_add_f32_e32 v5, v5, v25
    v_add_f32_e32 v5, v5, v26
    v_add_f32_e32 v5, v5, v27
    v_add_f32_e32 v5, v5, v28
    v_add_f32_e32 v4, v5, v4
    v_add_f32_e32 v4, v4, v6
    v_add_f32_e32 v2, v4, v2
    global_store_b32 v3, v2, s[12:13] scale_offset scope:SCOPE_DEV
.L_12cdc:
    s_or_b32 exec_lo, exec_lo, s2
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s1, s0
    s_cbranch_execz .L_12d28
    s_mov_b32 s2, exec_lo
    v_mbcnt_lo_u32_b32 v2, s2, 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v2
    s_and_b32 s3, exec_lo, vcc_lo
    s_mov_b32 exec_lo, s3
    s_cbranch_execz .L_12d28
    s_bcnt1_i32_b32 s2, s2
    v_mov_b32_e32 v2, s2
    global_atomic_add_u32 v195, v2, s[42:43] offset:432 scope:SCOPE_DEV
.L_12d28:
    s_or_b32 exec_lo, exec_lo, s1
    s_cmp_lg_u32 s78, 0x9b
    s_cbranch_scc1 .L_13254
    s_load_b128 s[8:11], s[80:81], 0x420 nv
    s_clause 0x1
    s_load_b128 s[4:7], s[36:37], 0xa0 nv
    s_load_b64 s[2:3], s[36:37], 0xb0 nv
    s_and_saveexec_b32 s1, s0
    s_cbranch_execz .L_12dcc
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    global_load_b32 v2, v195, s[42:43] offset:432 scope:SCOPE_DEV
    s_wait_loadcnt 0x0
    v_cmp_lt_i32_e32 vcc_lo, 5, v2
    s_cbranch_vccnz .L_12dbc
    s_mov_b64 s[14:15], 0
.L_12d88:
    s_sleep 1
    global_load_b32 v2, v195, s[42:43] offset:432 scope:SCOPE_DEV
    v_cmp_gt_u64_e64 s16, 0x8f0d17f, s[14:15]
    s_add_nc_u64 s[14:15], s[14:15], 1
    s_wait_loadcnt 0x0
    v_cmp_gt_i32_e32 vcc_lo, 6, v2
    s_and_b32 s16, s16, vcc_lo
    s_and_b32 vcc_lo, exec_lo, s16
    s_cbranch_vccnz .L_12d88
.L_12dbc:
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
.L_12dcc:
    s_or_b32 exec_lo, exec_lo, s1
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_lshlrev_b32_e32 v4, 7, v1
    s_mov_b32 s1, exec_lo
    v_add3_u32 v3, 0x36280, 0, v4
    s_barrier_wait 1
    v_cmpx_gt_u32_e32 25, v221
    s_cbranch_execz .L_12eb0
    v_or_b32_e32 v2, v4, v223
    v_lshl_or_b32 v5, v1, 7, v223
    global_load_b32 v6, v2, s[12:13]
    v_add_nc_u32_e32 v7, 0x400, v5
    v_or_b32_e32 v8, 0x800, v2
    v_add_nc_u32_e32 v9, 0xc00, v5
    v_or_b32_e32 v2, 0x1000, v2
    v_add_nc_u32_e32 v5, 0x1400, v5
    global_load_b32 v7, v7, s[12:13]
    global_load_b32 v8, v8, s[12:13]
    global_load_b32 v9, v9, s[12:13]
    global_load_b32 v2, v2, s[12:13]
    global_load_b32 v5, v5, s[12:13]
    s_wait_loadcnt 0x5
    v_add_f32_e32 v6, 0, v6
    s_wait_loadcnt 0x4
    v_add_f32_e32 v6, v6, v7
    s_wait_loadcnt 0x3
    v_add_f32_e32 v6, v6, v8
    s_wait_loadcnt 0x2
    v_add_f32_e32 v6, v6, v9
    s_wait_loadcnt 0x1
    v_add_f32_e32 v2, v6, v2
    s_wait_loadcnt 0x0
    v_add_f32_e32 v2, v2, v5
    v_or_b32_e32 v5, v3, v223
    ds_store_b32 v5, v2
.L_12eb0:
    s_or_b32 exec_lo, exec_lo, s1
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_lshlrev_b32_e32 v2, 2, v224
    v_add3_u32 v4, 0, v4, 0x362e0
    s_mov_b32 s1, exec_lo
    v_add_nc_u32_e32 v7, 32, v2
    s_barrier_wait 1
    s_wait_kmcnt 0x0
    global_load_b32 v6, v195, s[8:9] offset:8
    global_load_b32 v5, v7, s[10:11]
    ds_load_b32 v8, v4
    v_or_b32_e32 v4, v3, v7
    ds_load_b32 v4, v4
    s_wait_dscnt 0x1
    v_mul_f32_e32 v7, 0x384ccccd, v8
    v_add_f32_e32 v7, 0x1e3ce508, v7
    v_rsq_f32_e32 v7, v7
    v_cmpx_gt_u32_e32 4, v221
    s_cbranch_execz .L_13004
    v_and_b32_e32 v10, 12, v222
    global_load_b64 v[8:9], v195, s[8:9]
    v_or_b32_e32 v11, 16, v10
    v_or_b32_e32 v14, v3, v10
    s_clause 0x1
    global_load_b32 v12, v11, s[10:11] offset:-16
    global_load_b32 v13, v11, s[10:11]
    v_or_b32_e32 v3, v3, v11
    ds_load_b32 v11, v14
    ds_load_b32 v3, v3
    s_wait_dscnt 0x1
    v_mul_f32_e32 v11, v7, v11
    s_wait_dscnt 0x0
    v_mul_f32_e32 v3, v7, v3
    s_wait_loadcnt 0x2
    v_mul_f32_e32 v8, v8, v11
    v_mul_f32_e32 v3, v9, v3
    v_lshl_or_b32 v9, v1, 4, v10
    s_wait_loadcnt 0x1
    v_add_f32_e32 v8, v12, v8
    s_wait_loadcnt 0x0
    v_add_f32_e32 v3, v13, v3
    v_mul_f32_e32 v8, 0xbfb8aa3b, v8
    v_mul_f32_e32 v3, 0xbfb8aa3b, v3
    v_exp_f32_e32 v8, v8
    v_nop
    v_add_f32_e32 v8, 1.0, v8
    v_exp_f32_e32 v3, v3
    v_nop
    v_add_f32_e32 v3, 1.0, v3
    v_rcp_f32_e32 v8, v8
    v_nop
    v_add_f32_e32 v8, 0x358637bd, v8
    v_rcp_f32_e32 v3, v3
    v_nop
    v_add_f32_e32 v3, v3, v3
    s_clause 0x1
    global_store_b32 v9, v8, s[4:5] scope:SCOPE_DEV
    global_store_b32 v9, v3, s[6:7] scope:SCOPE_DEV
.L_13004:
    s_or_b32 exec_lo, exec_lo, s1
    s_wait_dscnt 0x0
    v_mul_f32_e32 v3, v4, v7
    s_mov_b32 s1, 16
    s_wait_loadcnt 0x1
    v_mul_f32_e32 v3, v6, v3
    s_wait_loadcnt 0x0
    v_add_f32_e32 v3, v5, v3
    v_maximum_f32_e64_dpp v4, v3, v3 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_maximum_f32_e64_dpp v4, v4, v4 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_sub_f32_e32 v3, v3, v4
    v_mul_f32_e32 v3, 0x3fb8aa3b, v3
    v_exp_f32_e32 v3, v3
    v_nop
    v_add_f32_dpp v4, v3, v3 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v4, v4, v4 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_rcp_f32_e32 v4, v4
    v_nop
    v_mul_f32_e32 v3, v3, v4
    v_add_f32_e32 v3, 0x358637bd, v3
    v_add_f32_dpp v4, v3, v3 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v4, v4, v4 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_e32 v4, 0x358637bd, v4
    v_rcp_f32_e32 v4, v4
    v_nop
    v_mul_f32_e32 v4, v3, v4
    s_branch .L_130fc
.L_1309c:
    v_add_f32_dpp v4, v3, v3 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    s_add_co_i32 s1, s1, -4
    s_mov_b32 s4, 0
    v_add_f32_dpp v4, v4, v4 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_e32 v4, 0x358637bd, v4
    v_rcp_f32_e32 v4, v4
    v_nop
    v_mul_f32_e32 v4, v3, v4
    v_add_f32_dpp v5, v4, v4 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v5, v5, v5 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_e32 v5, 0x358637bd, v5
    v_rcp_f32_e32 v5, v5
    v_nop
    v_mul_f32_e32 v4, v4, v5
.L_130ec:
    s_and_b32 s4, s4, exec_lo
    s_cselect_b32 s4, 1, 0
    s_cmp_lg_u32 s4, 1
    s_cbranch_scc0 .L_131e4
.L_130fc:
    v_add_f32_dpp v3, v4, v4 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    s_cmp_eq_u32 s1, 0
    v_add_f32_dpp v3, v3, v3 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_e32 v3, 0x358637bd, v3
    v_rcp_f32_e32 v3, v3
    v_nop
    v_mul_f32_e32 v3, v4, v3
    v_add_f32_dpp v4, v3, v3 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v4, v4, v4 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_e32 v4, 0x358637bd, v4
    v_rcp_f32_e32 v4, v4
    v_nop
    v_mul_f32_e32 v3, v3, v4
    v_add_f32_dpp v4, v3, v3 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v4, v4, v4 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_e32 v4, 0x358637bd, v4
    v_rcp_f32_e32 v4, v4
    v_nop
    v_mul_f32_e32 v3, v3, v4
    v_add_f32_dpp v4, v3, v3 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v4, v4, v4 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_e32 v4, 0x358637bd, v4
    v_rcp_f32_e32 v4, v4
    v_nop
    v_mul_f32_e32 v3, v3, v4
    v_add_f32_dpp v4, v3, v3 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v4, v4, v4 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_e32 v4, 0x358637bd, v4
    v_rcp_f32_e32 v4, v4
    v_nop
    v_mul_f32_e32 v3, v3, v4
    v_add_f32_dpp v4, v3, v3 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v4, v4, v4 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_e32 v4, 0x358637bd, v4
    v_rcp_f32_e32 v4, v4
    v_nop
    v_mul_f32_e32 v3, v3, v4
    s_cbranch_scc0 .L_1309c
    s_mov_b32 s4, -1
    s_branch .L_130ec
.L_131e4:
    s_mov_b32 s1, exec_lo
    v_cmpx_gt_u32_e32 16, v221
    s_cbranch_execz .L_13204
    v_lshl_or_b32 v1, v1, 6, v2
    global_store_b32 v1, v3, s[2:3] scope:SCOPE_DEV
.L_13204:
    s_or_b32 exec_lo, exec_lo, s1
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s1, s0
    s_cbranch_execz .L_13250
    s_mov_b32 s0, exec_lo
    v_mbcnt_lo_u32_b32 v1, s0, 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v1
    s_and_b32 s2, exec_lo, vcc_lo
    s_mov_b32 exec_lo, s2
    s_cbranch_execz .L_13250
    s_bcnt1_i32_b32 s0, s0
    v_mov_b32_e32 v1, s0
    global_atomic_add_u32 v195, v1, s[42:43] offset:428 scope:SCOPE_DEV
.L_13250:
    s_or_b32 exec_lo, exec_lo, s1
.L_13254:
    s_cmp_lg_u32 s35, 0
    s_cbranch_scc0 .L_13268
    s_mov_b64 s[30:31], s[74:75]
    s_mov_b64 s[4:5], s[40:41]
    s_branch .L_13288
.L_13268:
    s_sub_co_i32 s0, s70, 39
    s_mov_b64 s[30:31], s[74:75]
    v_mov_b32_e32 v1, s0
    s_mov_b64 s[4:5], s[40:41]
    s_wait_storecnt 0x0
    s_wait_loadcnt_dscnt 0x0
    ds_store_b32 v214, v1

// ==== shared expert: gate/up (4/5) ====
.L_13288:
    v_mov_b32_e32 v1, v0
    s_mov_b32 s3, s69
    s_add_co_i32 s0, s3, -16
    s_cmp_lt_i32 s3, 0x90
    s_wait_kmcnt 0x0
    s_load_b64 s[28:29], s[36:37], 0x88 nv
    s_cselect_b32 s0, s3, s0
    s_mul_hi_i32 s1, s0, 0x66666667
    s_lshr_b32 s2, s1, 31
    s_ashr_i32 s1, s1, 4
    s_add_co_i32 s2, s1, s2
    s_mul_i32 s1, s2, 40
    s_cmp_lg_u32 s0, s1
    s_cselect_b32 s6, -1, 0
    s_cmp_lt_i32 s0, 0
    s_cselect_b32 s7, -1, 0
    s_and_b32 s6, s7, s6
    s_sub_co_ci_u32 s2, s2, 0
    s_addk_co_i32 s3, 0xff60
    s_add_co_i32 s16, s99, s100
    s_cmp_gt_u32 s3, 0xffffffef
    s_cselect_b32 s3, -1, 0
    s_cmp_gt_i32 s2, 4
    s_cselect_b32 s6, -1, 0
    s_or_b32 s3, s3, s6
    s_and_b32 vcc_lo, exec_lo, s3
    s_cbranch_vccnz .L_14e1c
    v_bfe_u32 v172, v1, 7, 2
    v_bfe_u32 v174, v1, 5, 2
    v_and_b32_e32 v150, 31, v1
    v_and_b32_e32 v173, 15, v1
    v_readfirstlane_b32 s10, v199
    v_lshlrev_b32_e32 v142, 1, v172
    s_min_i32 s9, s2, 4
    s_or_b32 s8, s16, 0x8000000e
    s_mov_b32 s3, 0
    s_mov_b32 s2, exec_lo
    v_cmpx_ne_u32_e32 3, v174
    s_xor_b32 s11, exec_lo, s2
    s_cbranch_execz .L_13e58
    v_mad_u32 v20, s9, 3, v174
    s_sub_co_i32 s6, s0, s1
    s_add_nc_u64 s[0:1], s[36:37], s[76:77]
    v_lshl_or_b32 v3, s6, 3, v142
    s_load_b128 s[0:3], s[0:1], 0x480 nv
    s_ashr_i32 s6, s6, 31
    v_lshlrev_b32_e32 v23, 4, v1
    v_mov_b32_e32 v7, v195
    v_lshlrev_b32_e32 v21, 2, v20
    v_or_b32_e32 v2, 1, v3
    v_lshrrev_b32_e32 v4, 31, v3
    v_lshrrev_b32_e32 v9, 1, v3
    v_and_b32_e32 v194, 0x1f0, v23
    v_add_nc_u32_e32 v5, 0x1650, v21
    v_add_nc_u32_e32 v4, v2, v4
    v_mul_lo_u32 v10, 0x280, v9
    ds_load_b32 v22, v5
    v_lshrrev_b32_e32 v5, 1, v4
    v_and_b32_e32 v6, -2, v4
    v_mul_lo_u32 v4, 0x1400, v3
    v_ashrrev_i32_e32 v11, 31, v10
    v_add_nc_u32_e32 v5, s6, v5
    v_sub_nc_u32_e32 v2, v2, v6
    v_lshlrev_b32_e32 v6, 2, v173
    v_mul_lo_u32 v8, 0x280, v5
    v_ashrrev_i32_e32 v3, 31, v2
    v_ashrrev_i32_e32 v5, 31, v4
    v_add_nc_u32_e32 v12, 0x1400, v4
    v_lshlrev_b64_e32 v[16:17], 6, v[2:3]
    v_add3_u32 v3, 0, v21, 0x101f0
    s_wait_dscnt 0x0
    s_wait_kmcnt 0x0
    v_mad_nc_i64_i32 v[14:15], 0x190000, v22, s[0:1]
    v_ashrrev_i32_e32 v9, 31, v8
    v_mad_nc_i64_i32 v[18:19], 0x19000, v22, s[2:3]
    v_ashrrev_i32_e32 v13, 31, v12
    v_mov_b32_e32 v2, v0
    ds_load_b32 v175, v3
    v_add_nc_u64_e32 v[8:9], v[16:17], v[8:9]
    v_add_nc_u64_e32 v[4:5], v[14:15], v[4:5]
    v_add_nc_u64_e32 v[12:13], v[14:15], v[12:13]
    v_add_nc_u64_e32 v[10:11], v[18:19], v[10:11]
    v_ashrrev_i32_e32 v3, 31, v2
    v_add_nc_u64_e32 v[8:9], v[8:9], v[18:19]
    v_add_nc_u64_e32 v[4:5], v[4:5], v[194:195]
    v_add_nc_u64_e32 v[14:15], v[10:11], v[6:7]
    v_add_nc_u64_e32 v[10:11], v[12:13], v[194:195]
    v_add_nc_u64_e32 v[12:13], v[8:9], v[6:7]
    v_lshrrev_b32_e32 v3, 27, v3
    s_clause 0x7
    global_load_b128 v[122:125], v[4:5], off th:TH_LOAD_NT
    global_load_b128 v[126:129], v[4:5], off offset:512 th:TH_LOAD_NT
    global_load_b128 v[114:117], v[4:5], off offset:1024 th:TH_LOAD_NT
    global_load_b128 v[118:121], v[4:5], off offset:1536 th:TH_LOAD_NT
    global_load_b128 v[106:109], v[4:5], off offset:2048 th:TH_LOAD_NT
    global_load_b128 v[110:113], v[4:5], off offset:2560 th:TH_LOAD_NT
    global_load_b128 v[98:101], v[4:5], off offset:3072 th:TH_LOAD_NT
    global_load_b128 v[102:105], v[4:5], off offset:3584 th:TH_LOAD_NT
    s_clause 0x4
    global_load_b32 v164, v[14:15], off th:TH_LOAD_NT
    global_load_b32 v163, v[14:15], off offset:128 th:TH_LOAD_NT
    global_load_b32 v162, v[14:15], off offset:256 th:TH_LOAD_NT
    global_load_b32 v161, v[14:15], off offset:384 th:TH_LOAD_NT
    global_load_b32 v160, v[14:15], off offset:512 th:TH_LOAD_NT
    global_load_b128 v[190:193], v[4:5], off offset:4096 th:TH_LOAD_NT
    s_clause 0x3
    global_load_b128 v[90:93], v[10:11], off th:TH_LOAD_NT
    global_load_b128 v[94:97], v[10:11], off offset:512 th:TH_LOAD_NT
    global_load_b128 v[82:85], v[10:11], off offset:1024 th:TH_LOAD_NT
    global_load_b128 v[86:89], v[10:11], off offset:1536 th:TH_LOAD_NT
    s_clause 0x1
    global_load_b32 v159, v[12:13], off th:TH_LOAD_NT
    global_load_b32 v158, v[12:13], off offset:128 th:TH_LOAD_NT
    v_add_nc_u32_e32 v3, v2, v3
    v_and_b32_e32 v3, 0xffffffe0, v3
    v_sub_nc_u32_e32 v6, v2, v3
    v_lshl_add_u32 v2, v6, 2, 0
    v_min_i32_e32 v7, 14, v6
    v_cmp_lt_i32_e64 s0, v6, v22
    v_add_nc_u32_e32 v8, 32, v6
    v_add_nc_u32_e32 v4, 0x1000, v2
    v_cmp_lt_i32_e64 s1, v8, v22
    ds_load_2addr_b32 v[2:3], v4 offset1:32
    ds_load_2addr_b32 v[4:5], v4 offset0:64 offset1:96
    s_wait_dscnt 0x1
    v_cmp_lt_i32_e32 vcc_lo, 0, v2
    v_lshl_add_u32 v2, v7, 2, 0x1650
    s_and_b32 s0, vcc_lo, s0
    ds_load_b32 v2, v2
    v_cndmask_b32_e64 v7, 0, 1, s0
    v_cmp_lt_i32_e64 s0, 0, v3
    v_add_nc_u32_e32 v3, 64, v6
    v_cmp_ne_u32_e32 vcc_lo, 0, v7
    s_and_b32 s0, s1, s0
    v_cmp_lt_i32_e64 s2, v3, v22
    v_cndmask_b32_e64 v3, 0, 1, s0
    s_wait_dscnt 0x1
    v_cmp_lt_i32_e64 s0, 0, v5
    s_bcnt1_i32_b32 s6, vcc_lo
    v_cmp_lt_i32_e32 vcc_lo, 0, v4
    v_add_nc_u32_e32 v4, 0x60, v6
    v_cmp_ne_u32_e64 s3, 0, v3
    s_and_b32 s2, s2, vcc_lo
    v_cmp_lt_i32_e64 s1, v4, v22
    v_cndmask_b32_e64 v4, 0, 1, s2
    s_wait_dscnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, v2, v22
    v_cmp_lt_i32_e64 s2, v6, v20
    s_and_b32 s0, s1, s0
    v_cndmask_b32_e64 v2, 0, 1, s0
    s_and_b32 s1, s2, vcc_lo
    v_cmp_ne_u32_e64 s0, 0, v4
    v_cndmask_b32_e64 v3, 0, 1, s1
    s_bcnt1_i32_b32 s1, s3
    v_cmp_ne_u32_e32 vcc_lo, 0, v2
    s_add_co_i32 s1, s1, s6
    s_bcnt1_i32_b32 s2, s0
    v_cmp_ne_u32_e64 s0, 0, v3
    s_add_co_i32 s1, s1, s2
    s_bcnt1_i32_b32 s2, vcc_lo
    s_add_co_i32 s1, s1, s2
    s_bcnt1_i32_b32 s0, s0
    s_cmp_gt_i32 s10, 3
    s_mov_b32 s2, -1
    s_cbranch_scc0 .L_13704
    v_lshlrev_b32_e32 v2, 2, v174
    s_mov_b32 s2, exec_lo
    v_add3_u32 v2, 0, v2, 0x329c0
    ds_load_b32 v3, v2
    s_wait_dscnt 0x0
    v_cmpx_ne_u32_e32 s8, v3
    s_cbranch_execz .L_136f4
    s_mov_b32 s6, 0
    s_mov_b32 s3, 0
.L_136b8:
    s_sleep 1
    ds_load_b32 v3, v2
    s_add_co_i32 s7, s6, 1
    s_cmp_gt_u32 s6, 0xffffe
    s_cselect_b32 s6, -1, 0
    s_wait_dscnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s8, v3
    s_or_b32 s6, s6, vcc_lo
    s_and_b32 s6, exec_lo, s6
    s_or_b32 s3, s6, s3
    s_mov_b32 s6, s7
    s_and_not1_b32 exec_lo, exec_lo, s3
    s_cbranch_execnz .L_136b8
.L_136f4:
    s_or_b32 exec_lo, exec_lo, s2
    s_mov_b32 s2, 0
    s_wait_loadcnt 0x0
    s_wait_storecnt 0x0
.L_13704:
    s_mov_b32 s3, 0x31a00
    v_mul_u32_u24_e32 v26, 0x2a0, v174
    v_mad_u32_u24 v27, 0x2a0, v174, s3
    s_and_b32 vcc_lo, exec_lo, s2
    s_cbranch_vccz .L_13a54
    s_mov_b32 s3, exec_lo
    v_cmpx_gt_u32_e32 18, v150
    s_cbranch_execz .L_139c8
    s_load_b64 s[6:7], s[36:37], 0xd0 nv
    s_mul_i32 s12, s1, 5
    s_ashr_i32 s1, s0, 31
    s_ashr_i32 s13, s12, 31
    v_mul_u32_u24_e32 v194, 0x48, v150
    s_add_nc_u64 s[0:1], s[12:13], s[0:1]
    s_mul_u64 s[0:1], s[0:1], 0x510
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[6:7], s[0:1], s[6:7]
    s_clause 0x8
    global_load_b64 v[2:3], v194, s[6:7] scope:SCOPE_SYS
    global_load_b64 v[14:15], v194, s[6:7] offset:8 scope:SCOPE_SYS
    global_load_b64 v[4:5], v194, s[6:7] offset:16 scope:SCOPE_SYS
    global_load_b64 v[16:17], v194, s[6:7] offset:24 scope:SCOPE_SYS
    global_load_b64 v[6:7], v194, s[6:7] offset:32 scope:SCOPE_SYS
    global_load_b64 v[18:19], v194, s[6:7] offset:40 scope:SCOPE_SYS
    global_load_b64 v[8:9], v194, s[6:7] offset:48 scope:SCOPE_SYS
    global_load_b64 v[22:23], v194, s[6:7] offset:56 scope:SCOPE_SYS
    global_load_b64 v[20:21], v194, s[6:7] offset:64 scope:SCOPE_SYS
    s_wait_loadcnt 0x8
    v_cmp_ne_u32_e32 vcc_lo, s8, v3
    s_wait_loadcnt 0x7
    v_cmp_ne_u32_e64 s0, s8, v15
    s_wait_loadcnt 0x6
    v_cmp_ne_u32_e64 s1, s8, v5
    s_wait_loadcnt 0x5
    v_cmp_ne_u32_e64 s2, s8, v17
    s_or_b32 s0, vcc_lo, s0
    s_wait_loadcnt 0x4
    v_cmp_ne_u32_e32 vcc_lo, s8, v7
    s_or_b32 s1, s0, s1
    s_wait_loadcnt 0x3
    v_cmp_ne_u32_e64 s0, s8, v19
    s_or_b32 s2, s1, s2
    s_wait_loadcnt 0x2
    v_cmp_ne_u32_e64 s1, s8, v9
    s_or_b32 s2, s2, vcc_lo
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e32 vcc_lo, s8, v23
    s_or_b32 s2, s2, s0
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e64 s0, s8, v21
    s_or_b32 s1, s2, s1
    s_or_b32 s1, s1, vcc_lo
    s_or_b32 s0, s1, s0
    s_and_saveexec_b32 s12, s0
    s_cbranch_execz .L_13984
    v_add_nc_u64_e32 v[24:25], s[6:7], v[194:195]
    s_mov_b64 s[6:7], 0
    s_mov_b32 s13, 0
.L_13868:
    s_sleep 1
    s_clause 0x8
    global_load_b64 v[2:3], v[24:25], off scope:SCOPE_SYS
    global_load_b64 v[14:15], v[24:25], off offset:8 scope:SCOPE_SYS
    global_load_b64 v[4:5], v[24:25], off offset:16 scope:SCOPE_SYS
    global_load_b64 v[16:17], v[24:25], off offset:24 scope:SCOPE_SYS
    global_load_b64 v[6:7], v[24:25], off offset:32 scope:SCOPE_SYS
    global_load_b64 v[18:19], v[24:25], off offset:40 scope:SCOPE_SYS
    global_load_b64 v[8:9], v[24:25], off offset:48 scope:SCOPE_SYS
    global_load_b64 v[22:23], v[24:25], off offset:56 scope:SCOPE_SYS
    global_load_b64 v[20:21], v[24:25], off offset:64 scope:SCOPE_SYS
    v_cmp_lt_u64_e64 s14, 0x8f0d17e, s[6:7]
    s_add_nc_u64 s[6:7], s[6:7], 1
    s_wait_loadcnt 0x8
    v_cmp_eq_u32_e32 vcc_lo, s8, v3
    s_wait_loadcnt 0x7
    v_cmp_eq_u32_e64 s0, s8, v15
    s_wait_loadcnt 0x6
    v_cmp_eq_u32_e64 s1, s8, v5
    s_wait_loadcnt 0x5
    v_cmp_eq_u32_e64 s2, s8, v17
    s_and_b32 s0, vcc_lo, s0
    s_wait_loadcnt 0x4
    v_cmp_eq_u32_e32 vcc_lo, s8, v7
    s_and_b32 s1, s0, s1
    s_wait_loadcnt 0x3
    v_cmp_eq_u32_e64 s0, s8, v19
    s_and_b32 s2, s1, s2
    s_wait_loadcnt 0x2
    v_cmp_eq_u32_e64 s1, s8, v9
    s_and_b32 s2, s2, vcc_lo
    s_wait_loadcnt 0x1
    v_cmp_eq_u32_e32 vcc_lo, s8, v23
    s_and_b32 s2, s2, s0
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e64 s0, s8, v21
    s_and_b32 s1, s2, s1
    s_and_b32 s1, s1, vcc_lo
    s_and_b32 s0, s1, s0
    s_or_b32 s0, s14, s0
    s_and_b32 s0, exec_lo, s0
    s_or_b32 s13, s0, s13
    s_and_not1_b32 exec_lo, exec_lo, s13
    s_cbranch_execnz .L_13868
    s_or_b32 exec_lo, exec_lo, s13
.L_13984:
    s_or_b32 exec_lo, exec_lo, s12
    v_add3_u32 v17, 0x31c80, 0, v26
    v_lshl_add_u32 v15, v150, 5, v27
    v_mov_b32_e32 v3, v14
    v_mov_b32_e32 v5, v16
    v_mov_b32_e32 v7, v18
    v_mov_b32_e32 v9, v22
    v_or_b32_e32 v14, v17, v150
    ds_store_b128 v15, v[2:5]
    ds_store_b128 v15, v[6:9] offset:16
    ds_store_b8 v14, v20
.L_139c8:
    s_or_b32 exec_lo, exec_lo, s3
    v_and_b32_e32 v2, 30, v1
    s_mov_b32 s0, exec_lo
    v_cmpx_eq_u32_e32 18, v2
    s_cbranch_execz .L_13a24
    v_add3_u32 v6, 0x31c80, 0, v26
    s_mov_b32 s40, s41
    s_mov_b32 s42, s41
    s_mov_b32 s43, s41
    v_mov_b64_e32 v[2:3], s[40:41]
    v_mov_b64_e32 v[4:5], s[42:43]
    v_lshl_add_u32 v7, v150, 5, v27
    v_or_b32_e32 v8, v6, v150
    v_mov_b16_e32 v6.l, 1
    ds_store_b128 v7, v[2:5]
    ds_store_b128 v7, v[2:5] offset:16
    ds_store_b8 v8, v6
.L_13a24:
    s_or_b32 exec_lo, exec_lo, s0
    s_mov_b32 s0, exec_lo
    s_wait_storecnt 0x0
    s_wait_loadcnt_dscnt 0x0
    v_cmpx_eq_u32_e32 0, v150
    v_lshl_or_b32 v2, v174, 2, 0x329c0
    v_mov_b32_e32 v3, s8
    ds_store_b32 v2, v3
    s_or_b32 exec_lo, exec_lo, s0
.L_13a54:
    s_clause 0x3
    global_load_b128 v[142:145], v[10:11], off offset:2048 th:TH_LOAD_NT
    global_load_b128 v[146:149], v[10:11], off offset:2560 th:TH_LOAD_NT
    global_load_b128 v[134:137], v[10:11], off offset:3072 th:TH_LOAD_NT
    global_load_b128 v[138:141], v[10:11], off offset:3584 th:TH_LOAD_NT
    s_clause 0x2
    global_load_b32 v167, v[12:13], off offset:256 th:TH_LOAD_NT
    global_load_b32 v166, v[12:13], off offset:384 th:TH_LOAD_NT
    global_load_b32 v165, v[12:13], off offset:512 th:TH_LOAD_NT
    global_load_b128 v[130:133], v[10:11], off offset:4096 th:TH_LOAD_NT
    v_and_b32_e32 v1, 16, v1
    v_add_nc_u32_e32 v3, 0, v26
    v_add3_u32 v4, 0x31a80, 0, v26
    v_lshrrev_b32_e32 v176, 4, v150
    v_or_b32_e32 v2, v27, v1
    v_add_nc_u32_e32 v5, 0x31c80, v3
    v_or_b32_e32 v4, v4, v1
    v_add_nc_u32_e32 v151, 0x31c90, v3
    s_wait_loadcnt 0x2a
    ds_load_b128 v[66:69], v2
    s_wait_loadcnt 0x23
    ds_load_b128 v[70:73], v2 offset:32
    ds_load_b128 v[74:77], v2 offset:64
    ds_load_b128 v[78:81], v2 offset:96
    v_add3_u32 v2, 0x31b00, 0, v26
    ds_load_b32 v171, v5
    s_wait_loadcnt 0x1c
    ds_load_b128 v[50:53], v4
    ds_load_b128 v[54:57], v4 offset:32
    v_add_nc_u32_e32 v5, 0x31c84, v3
    ds_load_b128 v[58:61], v4 offset:64
    ds_load_b128 v[62:65], v4 offset:96
    v_add3_u32 v4, 0x31b80, 0, v26
    v_or_b32_e32 v2, v2, v1
    ds_load_b32 v170, v5
    ds_load_b128 v[34:37], v2
    ds_load_b128 v[38:41], v2 offset:32
    ds_load_b128 v[42:45], v2 offset:64
    ds_load_b128 v[46:49], v2 offset:96
    v_add3_u32 v2, 0x31c00, 0, v26
    v_add_nc_u32_e32 v5, 0x31c88, v3
    v_or_b32_e32 v4, v4, v1
    ds_load_b128 v[18:21], v4
    ds_load_b128 v[22:25], v4 offset:32
    v_or_b32_e32 v1, v2, v1
    ds_load_b32 v169, v5
    v_add_nc_u32_e32 v5, 0x31c8c, v3
    ds_load_b128 v[26:29], v4 offset:64
    ds_load_b128 v[30:33], v4 offset:96
    ds_load_b32 v168, v5
    ds_load_b128 v[2:5], v1
    ds_load_b128 v[6:9], v1 offset:32
    ds_load_b128 v[10:13], v1 offset:64
    ds_load_b128 v[14:17], v1 offset:96
    ds_load_b32 v1, v151
    s_wait_loadcnt_dscnt 0x1314
    v_wmma_scale_f32_16x16x128_f8f6f4 v[150:157], v[122:129], v[66:81], 0, v164, v171 matrix_a_fmt:MATRIX_FMT_FP4

// ==== seam: mixing weights and Sinkhorn (3/3) ====
    v_mov_b32_e32 v194, v195
    v_mov_b32_e32 v196, v195
    v_mov_b32_e32 v197, v195
    s_wait_loadcnt_dscnt 0x120f
    v_wmma_scale_f32_16x16x128_f8f6f4 v[150:157], v[114:121], v[50:65], v[150:157], v163, v170 matrix_a_fmt:MATRIX_FMT_FP4
    s_wait_loadcnt_dscnt 0x1108
    v_wmma_scale_f32_16x16x128_f8f6f4 v[150:157], v[106:113], v[34:49], v[150:157], v162, v169 matrix_a_fmt:MATRIX_FMT_FP4
    s_wait_loadcnt_dscnt 0x1005
    v_wmma_scale_f32_16x16x128_f8f6f4 v[150:157], v[98:105], v[18:33], v[150:157], v161, v168 matrix_a_fmt:MATRIX_FMT_FP4
    s_wait_loadcnt_dscnt 0xe00
    v_wmma_scale_f32_16x16x128_f8f6f4 v[150:157], v[190:197], v[2:17], v[150:157], v160, v1 matrix_a_fmt:MATRIX_FMT_FP4
    v_cmp_eq_u32_e32 vcc_lo, 0, v173
    s_and_saveexec_b32 s0, vcc_lo
    s_cbranch_execz .L_13d28
    v_nop
    v_nop
    v_lshl_add_u32 v101, v176, 5, 0x3f030
    v_fma_mixlo_bf16 v102, v175, v155, neg(0)
    v_fma_mixlo_bf16 v103, v175, v156, neg(0)
    v_fma_mixlo_bf16 v104, v175, v157, neg(0)
    v_fma_mixlo_bf16 v105, v175, v153, neg(0)
    v_lshl_or_b32 v101, v172, 7, v101
    v_mov_b16_e32 v107.l, v102.l
    v_mov_b16_e32 v108.l, v103.l
    v_mov_b16_e32 v109.l, v104.l
    v_fma_mixlo_bf16 v98, v175, v150, neg(0)
    v_lshl_add_u32 v106, v174, 9, v101
    v_fma_mixlo_bf16 v101, v175, v154, neg(0)
    v_fma_mixlo_bf16 v99, v175, v151, neg(0)
    v_fma_mixlo_bf16 v100, v175, v152, neg(0)
    v_mov_b16_e32 v110.l, v105.l
    v_lshlrev_b32_e32 v103, 16, v107
    v_lshlrev_b32_e32 v102, 16, v101
    v_lshlrev_b32_e32 v104, 16, v108
    v_lshlrev_b32_e32 v105, 16, v109
    v_lshlrev_b32_e32 v98, 16, v98
    v_lshlrev_b32_e32 v99, 16, v99
    v_lshlrev_b32_e32 v100, 16, v100
    v_lshlrev_b32_e32 v101, 16, v110
    ds_store_b128 v106, v[102:105] offset:16
    ds_store_b128 v106, v[98:101]
.L_13d28:
    s_or_b32 exec_lo, exec_lo, s0
    s_wait_loadcnt 0x9
    v_wmma_scale_f32_16x16x128_f8f6f4 v[98:105], v[90:97], v[66:81], 0, v159, v171 matrix_a_fmt:MATRIX_FMT_FP4
    s_wait_loadcnt 0x8
    v_wmma_scale_f32_16x16x128_f8f6f4 v[98:105], v[82:89], v[50:65], v[98:105], v158, v170 matrix_a_fmt:MATRIX_FMT_FP4
    s_wait_loadcnt 0x3
    v_wmma_scale_f32_16x16x128_f8f6f4 v[98:105], v[142:149], v[34:49], v[98:105], v167, v169 matrix_a_fmt:MATRIX_FMT_FP4
    s_wait_loadcnt 0x2
    v_wmma_scale_f32_16x16x128_f8f6f4 v[98:105], v[134:141], v[18:33], v[98:105], v166, v168 matrix_a_fmt:MATRIX_FMT_FP4
    v_nop
    v_nop
    v_nop
    v_nop
    v_mov_b32_e32 v134, v195
    v_mov_b32_e32 v135, v195
    v_mov_b32_e32 v136, v195
    v_mov_b32_e32 v137, v195
    s_wait_loadcnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[98:105], v[130:137], v[2:17], v[98:105], v165, v1 matrix_a_fmt:MATRIX_FMT_FP4
    s_mov_b32 s0, 0
    s_and_saveexec_b32 s1, vcc_lo
    s_cbranch_execz .L_13e50
    v_nop
    v_nop
    v_nop
    v_nop
    v_lshlrev_b32_e32 v4, 9, v174
    v_fma_mixlo_bf16 v1, v175, v98, neg(0)
    v_fma_mixlo_bf16 v2, v175, v99, neg(0)
    v_fma_mixlo_bf16 v3, v175, v100, neg(0)
    v_lshlrev_b32_e32 v5, 7, v172
    v_lshl_add_u32 v6, v176, 5, 0x3f070
    v_lshlrev_b32_e32 v130, 16, v1
    v_mov_b16_e32 v7.l, v2.l
    v_lshlrev_b32_e32 v132, 16, v3
    v_fma_mixlo_bf16 v1, v175, v101, neg(0)
    v_add3_u32 v2, v6, v5, v4
    v_fma_mixlo_bf16 v3, v175, v102, neg(0)
    v_fma_mixlo_bf16 v4, v175, v103, neg(0)
    v_fma_mixlo_bf16 v5, v175, v104, neg(0)
    v_fma_mixlo_bf16 v6, v175, v105, neg(0)
    v_lshlrev_b32_e32 v131, 16, v7
    v_lshlrev_b32_e32 v133, 16, v1
    v_lshlrev_b32_e32 v134, 16, v3
    v_lshlrev_b32_e32 v135, 16, v4
    v_lshlrev_b32_e32 v136, 16, v5
    v_lshlrev_b32_e32 v137, 16, v6
    s_mov_b32 s0, exec_lo
.L_13e50:
    s_or_b32 exec_lo, exec_lo, s1
    s_and_b32 s3, s0, exec_lo
.L_13e58:
    s_and_not1_saveexec_b32 s6, s11
    s_cbranch_execz .L_14dec
    s_cmp_lt_i32 s10, 4
    s_mov_b32 s0, -1
    s_cbranch_scc1 .L_13ec4
    ds_load_b32 v2, v217
    s_wait_dscnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s8, v2
    s_cbranch_vccnz .L_13eb8
    s_mov_b32 s0, 0
.L_13e84:
    s_sleep 1
    ds_load_b32 v2, v217
    s_add_co_i32 s1, s0, 1
    s_cmp_lt_u32 s0, 0xfffff
    s_cselect_b32 s0, -1, 0
    s_wait_dscnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s8, v2
    s_and_b32 s0, s0, vcc_lo
    s_and_b32 vcc_lo, exec_lo, s0
    s_mov_b32 s0, s1
    s_cbranch_vccnz .L_13e84
.L_13eb8:
    s_mov_b32 s0, 0
    s_wait_loadcnt 0x0
    s_wait_storecnt 0x0
.L_13ec4:
    s_and_b32 vcc_lo, exec_lo, s0
    s_cbranch_vccz .L_1485c
    s_mov_b32 s7, exec_lo
    v_cmpx_gt_u32_e32 18, v150
    s_cbranch_execz .L_147c4
    v_nop
    v_nop
    v_nop
    v_lshlrev_b32_e32 v2, 4, v150
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[4:5], s[4:5], s[28:29]
    v_mad_u32 v34, 0x120, s9, v2
    s_clause 0xf
    global_load_b64 v[32:33], v34, s[4:5] offset:1015808 scale_offset scope:SCOPE_SYS
    global_load_b64 v[30:31], v34, s[4:5] offset:1015816 scale_offset scope:SCOPE_SYS
    global_load_b64 v[28:29], v34, s[4:5] offset:1015824 scale_offset scope:SCOPE_SYS
    global_load_b64 v[26:27], v34, s[4:5] offset:1015832 scale_offset scope:SCOPE_SYS
    global_load_b64 v[24:25], v34, s[4:5] offset:1015840 scale_offset scope:SCOPE_SYS
    global_load_b64 v[22:23], v34, s[4:5] offset:1015848 scale_offset scope:SCOPE_SYS
    global_load_b64 v[20:21], v34, s[4:5] offset:1015856 scale_offset scope:SCOPE_SYS
    global_load_b64 v[18:19], v34, s[4:5] offset:1015864 scale_offset scope:SCOPE_SYS
    global_load_b64 v[16:17], v34, s[4:5] offset:1015872 scale_offset scope:SCOPE_SYS
    global_load_b64 v[14:15], v34, s[4:5] offset:1015880 scale_offset scope:SCOPE_SYS
    global_load_b64 v[12:13], v34, s[4:5] offset:1015888 scale_offset scope:SCOPE_SYS
    global_load_b64 v[10:11], v34, s[4:5] offset:1015896 scale_offset scope:SCOPE_SYS
    global_load_b64 v[8:9], v34, s[4:5] offset:1015904 scale_offset scope:SCOPE_SYS
    global_load_b64 v[6:7], v34, s[4:5] offset:1015912 scale_offset scope:SCOPE_SYS
    global_load_b64 v[4:5], v34, s[4:5] offset:1015920 scale_offset scope:SCOPE_SYS
    global_load_b64 v[2:3], v34, s[4:5] offset:1015928 scale_offset scope:SCOPE_SYS
    s_wait_loadcnt 0xf
    v_cmp_ne_u32_e32 vcc_lo, s8, v33
    s_wait_loadcnt 0xe
    v_cmp_ne_u32_e64 s0, s8, v31
    s_wait_loadcnt 0xd
    v_cmp_ne_u32_e64 s1, s8, v29
    s_wait_loadcnt 0xc
    v_cmp_ne_u32_e64 s2, s8, v27
    s_or_b32 s0, vcc_lo, s0
    s_wait_loadcnt 0xb
    v_cmp_ne_u32_e32 vcc_lo, s8, v25
    s_or_b32 s1, s0, s1
    s_wait_loadcnt 0xa
    v_cmp_ne_u32_e64 s0, s8, v23
    s_or_b32 s2, s1, s2
    s_wait_loadcnt 0x9
    v_cmp_ne_u32_e64 s1, s8, v21
    s_or_b32 s2, s2, vcc_lo
    s_wait_loadcnt 0x8
    v_cmp_ne_u32_e32 vcc_lo, s8, v19
    s_or_b32 s2, s2, s0
    s_wait_loadcnt 0x7
    v_cmp_ne_u32_e64 s0, s8, v17
    s_or_b32 s2, s2, s1
    s_wait_loadcnt 0x6
    v_cmp_ne_u32_e64 s1, s8, v15
    s_or_b32 s2, s2, vcc_lo
    s_wait_loadcnt 0x5
    v_cmp_ne_u32_e32 vcc_lo, s8, v13
    s_or_b32 s2, s2, s0
    s_wait_loadcnt 0x4
    v_cmp_ne_u32_e64 s0, s8, v11
    s_or_b32 s2, s2, s1
    s_wait_loadcnt 0x3
    v_cmp_ne_u32_e64 s1, s8, v9
    s_or_b32 s2, s2, vcc_lo
    s_wait_loadcnt 0x2
    v_cmp_ne_u32_e32 vcc_lo, s8, v7
    s_or_b32 s2, s2, s0
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e64 s0, s8, v5
    s_or_b32 s2, s2, s1
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e64 s1, s8, v3
    s_or_b32 s2, s2, vcc_lo
    s_or_b32 s0, s2, s0
    s_or_b32 s0, s0, s1
    s_and_saveexec_b32 s9, s0
    s_cbranch_execz .L_142a4
    v_ashrrev_i32_e32 v35, 31, v34
    s_mov_b32 s10, 0
    v_lshl_add_u64 v[2:3], v[34:35], 3, s[4:5]
    s_mov_b64 s[4:5], 0
    v_add_nc_u64_e32 v[34:35], 0xf8000, v[2:3]
.L_140cc:
    s_sleep 1
    s_clause 0xf
    global_load_b64 v[32:33], v[34:35], off scope:SCOPE_SYS
    global_load_b64 v[30:31], v[34:35], off offset:8 scope:SCOPE_SYS
    global_load_b64 v[28:29], v[34:35], off offset:16 scope:SCOPE_SYS
    global_load_b64 v[26:27], v[34:35], off offset:24 scope:SCOPE_SYS
    global_load_b64 v[24:25], v[34:35], off offset:32 scope:SCOPE_SYS
    global_load_b64 v[22:23], v[34:35], off offset:40 scope:SCOPE_SYS
    global_load_b64 v[20:21], v[34:35], off offset:48 scope:SCOPE_SYS
    global_load_b64 v[18:19], v[34:35], off offset:56 scope:SCOPE_SYS
    global_load_b64 v[16:17], v[34:35], off offset:64 scope:SCOPE_SYS
    global_load_b64 v[14:15], v[34:35], off offset:72 scope:SCOPE_SYS
    global_load_b64 v[12:13], v[34:35], off offset:80 scope:SCOPE_SYS
    global_load_b64 v[10:11], v[34:35], off offset:88 scope:SCOPE_SYS
    global_load_b64 v[8:9], v[34:35], off offset:96 scope:SCOPE_SYS
    global_load_b64 v[6:7], v[34:35], off offset:104 scope:SCOPE_SYS
    global_load_b64 v[4:5], v[34:35], off offset:112 scope:SCOPE_SYS
    global_load_b64 v[2:3], v[34:35], off offset:120 scope:SCOPE_SYS
    v_cmp_lt_u64_e64 s11, 0x8f0d17e, s[4:5]
    s_add_nc_u64 s[4:5], s[4:5], 1
    s_wait_loadcnt 0xf
    v_cmp_eq_u32_e32 vcc_lo, s8, v33
    s_wait_loadcnt 0xe
    v_cmp_eq_u32_e64 s0, s8, v31
    s_wait_loadcnt 0xd
    v_cmp_eq_u32_e64 s1, s8, v29
    s_wait_loadcnt 0xc
    v_cmp_eq_u32_e64 s2, s8, v27
    s_and_b32 s0, vcc_lo, s0
    s_wait_loadcnt 0xb
    v_cmp_eq_u32_e32 vcc_lo, s8, v25
    s_and_b32 s1, s0, s1
    s_wait_loadcnt 0xa
    v_cmp_eq_u32_e64 s0, s8, v23
    s_and_b32 s2, s1, s2
    s_wait_loadcnt 0x9
    v_cmp_eq_u32_e64 s1, s8, v21
    s_and_b32 s2, s2, vcc_lo
    s_wait_loadcnt 0x8
    v_cmp_eq_u32_e32 vcc_lo, s8, v19
    s_and_b32 s2, s2, s0
    s_wait_loadcnt 0x7
    v_cmp_eq_u32_e64 s0, s8, v17
    s_and_b32 s2, s2, s1
    s_wait_loadcnt 0x6
    v_cmp_eq_u32_e64 s1, s8, v15
    s_and_b32 s2, s2, vcc_lo
    s_wait_loadcnt 0x5
    v_cmp_eq_u32_e32 vcc_lo, s8, v13
    s_and_b32 s2, s2, s0
    s_wait_loadcnt 0x4
    v_cmp_eq_u32_e64 s0, s8, v11
    s_and_b32 s2, s2, s1
    s_wait_loadcnt 0x3
    v_cmp_eq_u32_e64 s1, s8, v9
    s_and_b32 s2, s2, vcc_lo
    s_wait_loadcnt 0x2
    v_cmp_eq_u32_e32 vcc_lo, s8, v7
    s_and_b32 s2, s2, s0
    s_wait_loadcnt 0x1
    v_cmp_eq_u32_e64 s0, s8, v5
    s_and_b32 s2, s2, s1
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e64 s1, s8, v3
    s_and_b32 s2, s2, vcc_lo
    s_and_b32 s0, s2, s0
    s_and_b32 s0, s0, s1
    s_or_b32 s0, s11, s0
    s_and_b32 s0, exec_lo, s0
    s_or_b32 s10, s0, s10
    s_and_not1_b32 exec_lo, exec_lo, s10
    s_cbranch_execnz .L_140cc
    s_or_b32 exec_lo, exec_lo, s10
.L_142a4:
    s_or_b32 exec_lo, exec_lo, s9
    v_and_b32_e32 v3, 0xffff0000, v26
    v_lshlrev_b32_e32 v5, 16, v24
    v_and_b32_e32 v9, 0xffff0000, v24
    v_and_b32_e32 v19, 0xffff0000, v30
    v_lshlrev_b32_e32 v23, 16, v28
    v_and_b32_e32 v25, 0xffff0000, v28
    v_lshlrev_b32_e32 v7, 16, v32
    v_and_b32_e32 v11, 0xffff0000, v32
    v_and_b32_e32 v17, 0xffff0000, v22
    v_lshlrev_b32_e32 v21, 16, v20
    v_and_b32_e32 v27, 0xffff0000, v20
    v_maximum3_f32 v3, |v3|, |v5|, |v9|
    v_maximum3_f32 v5, |v19|, |v23|, |v25|
    v_and_b32_e32 v23, 0xffff0000, v10
    v_and_b32_e32 v31, 0xffff0000, v18
    v_lshlrev_b32_e32 v33, 16, v8
    v_lshlrev_b32_e32 v34, 16, v16
    v_and_b32_e32 v35, 0xffff0000, v8
    v_and_b32_e32 v36, 0xffff0000, v16
    v_and_b32_e32 v38, 0xffff0000, v6
    v_and_b32_e32 v39, 0xffff0000, v14
    v_lshlrev_b32_e32 v40, 16, v4
    v_lshlrev_b32_e32 v41, 16, v12
    v_and_b32_e32 v42, 0xffff0000, v4
    v_and_b32_e32 v43, 0xffff0000, v12
    v_lshlrev_b32_e32 v13, 16, v30
    v_lshlrev_b32_e32 v15, 16, v22
    v_maximum3_f32 v7, |v7|, 0x2edbe6ff, |v11|

// ==== experts: gate/up (2/2) ====
    v_maximum3_f32 v21, |v17|, |v21|, |v27|
    v_lshlrev_b32_e32 v37, 16, v14
    v_lshlrev_b32_e32 v44, 16, v6
    v_maximum3_f32 v34, |v31|, |v34|, |v36|
    v_maximum3_f32 v33, |v23|, |v33|, |v35|
    v_maximum3_f32 v40, |v38|, |v40|, |v42|
    v_maximum3_f32 v41, |v39|, |v41|, |v43|
    v_lshlrev_b32_e32 v29, 16, v26
    v_maximum3_f32 v3, v3, |v15|, v21
    v_maximum3_f32 v5, v7, |v13|, v5
    v_lshlrev_b32_e32 v7, 16, v10
    v_maximum3_f32 v13, v33, |v44|, v40
    v_maximum3_f32 v15, v34, |v37|, v41
    v_lshlrev_b32_e32 v21, 16, v18
    v_lshlrev_b32_e32 v33, 16, v2
    v_maximum3_f32 v3, v5, |v29|, v3
    v_maximum3_f32 v5, v15, |v7|, v13
    v_and_b32_e32 v7, 0xffff0000, v2
    v_maximum_f32 v3, v3, |v21|
    v_maximum_f32 v5, v5, |v33|
    v_maximum3_f32 v3, v3, v5, |v7|
    v_div_scale_f32 v5, null, 0x43e00000, 0x43e00000, v3
    v_rcp_f32_e32 v7, v5
    v_nop
    v_fma_f32 v13, -v5, v7, 1.0
    v_fmac_f32_e32 v7, v13, v7
    v_div_scale_f32 v13, vcc_lo, v3, 0x43e00000, v3
    v_mul_f32_e32 v15, v13, v7
    v_fma_f32 v21, -v5, v15, v13
    v_fmac_f32_e32 v15, v21, v7
    v_fma_f32 v5, -v5, v15, v13
    v_div_fmas_f32 v5, v5, v7, v15
    v_div_fixup_f32 v3, v5, 0x43e00000, v3
    v_and_b32_e32 v5, 0x7fffff, v3
    v_bfe_u32 v3, v3, 23, 8
    v_cmp_ne_u32_e32 vcc_lo, 0, v5
    v_add_co_ci_u32_e64 v3, null, 0, v3, vcc_lo
    v_med3_u32 v13, v3, 1, 0xfe
    v_lshlrev_b32_e32 v3, 23, v13
    v_sub_nc_u32_e32 v3, 0x7f000000, v3
    v_fma_mix_f32_bf16 v5, v32, v3, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v8, v8, v3, neg(0) op_sel_hi:[1,0,0]
    v_mul_f32_e32 v7, v11, v3
    v_fma_mix_f32_bf16 v24, v24, v3, neg(0) op_sel_hi:[1,0,0]
    v_mul_f32_e32 v9, v9, v3
    v_maximumminimum_f32 v32, v5, s104, 0x43e00000
    v_mul_f32_e32 v5, v23, v3
    v_fma_mix_f32_bf16 v10, v10, v3, neg(0) op_sel_hi:[1,0,0]
    v_mul_f32_e32 v23, v35, v3
    v_fma_mix_f32_bf16 v6, v6, v3, neg(0) op_sel_hi:[1,0,0]
    v_maximumminimum_f32 v35, v8, s104, 0x43e00000
    v_maximumminimum_f32 v34, v5, s104, 0x43e00000
    v_mov_b16_e32 v5.h, 0
    v_mul_f32_e32 v8, v42, v3
    v_fma_mix_f32_bf16 v11, v30, v3, neg(0) op_sel_hi:[1,0,0]
    v_mul_f32_e32 v15, v19, v3
    v_fma_mix_f32_bf16 v19, v28, v3, neg(0) op_sel_hi:[1,0,0]
    v_mul_f32_e32 v21, v25, v3
    v_fma_mix_f32_bf16 v25, v26, v3, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v26, v26, v3, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v22, v22, v3, neg(0) op_sel_hi:[1,0,0]
    v_mul_f32_e32 v17, v17, v3
    v_fma_mix_f32_bf16 v20, v20, v3, neg(0) op_sel_hi:[1,0,0]
    v_mul_f32_e32 v27, v27, v3
    v_fma_mix_f32_bf16 v18, v18, v3, neg(0) op_sel_hi:[1,0,0]
    v_mul_f32_e32 v28, v31, v3
    v_fma_mix_f32_bf16 v16, v16, v3, neg(0) op_sel_hi:[1,0,0]
    v_mul_f32_e32 v29, v36, v3
    v_fma_mix_f32_bf16 v14, v14, v3, neg(0) op_sel_hi:[1,0,0]
    v_mul_f32_e32 v30, v39, v3
    v_fma_mix_f32_bf16 v12, v12, v3, neg(0) op_sel_hi:[1,0,0]
    v_mul_f32_e32 v31, v43, v3
    v_maximumminimum_f32 v7, v7, s104, 0x43e00000
    v_maximumminimum_f32 v24, v24, s104, 0x43e00000
    v_maximumminimum_f32 v9, v9, s104, 0x43e00000
    v_maximumminimum_f32 v10, v10, s104, 0x43e00000
    v_mul_f32_e32 v33, v38, v3
    v_maximumminimum_f32 v36, v6, s104, 0x43e00000
    v_fma_mix_f32_bf16 v4, v4, v3, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v37, v2, v3, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v2, v2, v3, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_mov_b16_e32 v6.l, v5.h
    v_maximumminimum_f32 v39, v8, s104, 0x43e00000
    v_mov_b16_e32 v8.l, v5.h
    v_mov_b16_e32 v3.h, v5.h

// ==== experts: down (1/2) ====
    v_maximumminimum_f32 v11, v11, s104, 0x43e00000
    v_maximumminimum_f32 v15, v15, s104, 0x43e00000
    v_maximumminimum_f32 v19, v19, s104, 0x43e00000
    v_maximumminimum_f32 v21, v21, s104, 0x43e00000
    v_maximumminimum_f32 v25, v25, s104, 0x43e00000
    v_maximumminimum_f32 v26, v26, s104, 0x43e00000
    v_maximumminimum_f32 v22, v22, s104, 0x43e00000
    v_maximumminimum_f32 v17, v17, s104, 0x43e00000
    v_maximumminimum_f32 v20, v20, s104, 0x43e00000
    v_maximumminimum_f32 v27, v27, s104, 0x43e00000
    v_maximumminimum_f32 v18, v18, s104, 0x43e00000
    v_maximumminimum_f32 v28, v28, s104, 0x43e00000
    v_mov_b16_e32 v6.h, v5.h
    v_cvt_pk_fp8_f32 v6.l, v32, v7
    v_mov_b16_e32 v7.l, v5.h
    v_mov_b16_e32 v7.h, v5.h
    v_mov_b16_e32 v8.h, v5.h
    v_cvt_pk_fp8_f32 v8.l, v24, v9
    v_mov_b16_e32 v9.l, v5.h
    v_mov_b16_e32 v9.h, v5.h
    v_cvt_pk_fp8_f32 v3.h, v10, v34 op_sel:[0,0,1]
    v_lshl_add_u32 v10, v150, 5, 0
    v_maximumminimum_f32 v16, v16, s104, 0x43e00000
    v_maximumminimum_f32 v29, v29, s104, 0x43e00000
    v_maximumminimum_f32 v14, v14, s104, 0x43e00000
    v_maximumminimum_f32 v30, v30, s104, 0x43e00000
    v_maximumminimum_f32 v12, v12, s104, 0x43e00000
    v_maximumminimum_f32 v31, v31, s104, 0x43e00000
    v_maximumminimum_f32 v23, v23, s104, 0x43e00000
    v_maximumminimum_f32 v33, v33, s104, 0x43e00000
    v_maximumminimum_f32 v38, v4, s104, 0x43e00000
    v_maximumminimum_f32 v37, v37, s104, 0x43e00000
    v_maximumminimum_f32 v40, v2, s104, 0x43e00000
    v_mov_b16_e32 v2.l, v5.h
    v_mov_b16_e32 v2.h, v5.h
    v_mov_b16_e32 v3.l, v5.h
    v_mov_b16_e32 v4.l, v5.h
    v_mov_b16_e32 v4.h, v5.h
    v_mov_b16_e32 v5.l, v5.h
    v_cvt_pk_fp8_f32 v6.h, v11, v15 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v7.l, v19, v21
    v_cvt_pk_fp8_f32 v7.h, v25, v26 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v8.h, v22, v17 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v9.l, v20, v27
    v_cvt_pk_fp8_f32 v9.h, v18, v28 op_sel:[0,0,1]
    v_add_nc_u32_e32 v11, 0x31570, v10
    v_cvt_pk_fp8_f32 v2.l, v16, v29
    v_cvt_pk_fp8_f32 v2.h, v14, v30 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v3.l, v12, v31
    v_cvt_pk_fp8_f32 v4.l, v35, v23
    v_cvt_pk_fp8_f32 v4.h, v36, v33 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v5.l, v38, v39
    v_cvt_pk_fp8_f32 v5.h, v37, v40 op_sel:[0,0,1]
    v_add_nc_u32_e32 v10, 0x31580, v10
    v_add3_u32 v12, 0, v150, 0x317f0
    ds_store_b128 v11, v[6:9]
    ds_store_b128 v10, v[2:5]
    ds_store_b8 v12, v13
.L_147c4:
    s_or_b32 exec_lo, exec_lo, s7
    v_nop
    v_nop
    v_nop
    v_and_b32_e32 v2, 30, v1
    s_mov_b32 s0, exec_lo
    v_cmpx_eq_u32_e32 18, v2
    s_cbranch_execz .L_14838
    v_lshl_add_u32 v6, v150, 5, 0
    s_mov_b32 s40, s41
    s_mov_b32 s42, s41
    s_mov_b32 s43, s41
    v_mov_b64_e32 v[2:3], s[40:41]
    v_mov_b64_e32 v[4:5], s[42:43]
    v_add_nc_u32_e32 v8, 0x31570, v6
    v_add_nc_u32_e32 v9, 0x31580, v6
    v_add3_u32 v7, 0, v150, 0x317f0
    v_mov_b16_e32 v6.l, 1
    ds_store_b128 v8, v[2:5]
    ds_store_b128 v9, v[2:5]
    ds_store_b8 v7, v6
.L_14838:
    s_or_b32 exec_lo, exec_lo, s0
    s_mov_b32 s0, exec_lo
    s_wait_storecnt 0x0
    s_wait_loadcnt_dscnt 0x0
    v_cmpx_eq_u32_e32 0, v150
    v_mov_b32_e32 v2, s8
    ds_store_b32 v217, v2
    s_or_b32 exec_lo, exec_lo, s0
.L_1485c:
    s_wait_loadcnt 0x13
    v_lshlrev_b32_e32 v70, 6, v150
    v_lshlrev_b32_e32 v149, 2, v150
    v_and_b32_e32 v1, 16, v1
    v_nop
    v_mov_b32_e32 v2, 0x317f0
    v_mov_b32_e32 v18, 0x317f4
    v_add3_u32 v136, 0x1bdb0, 0, v70
    v_add3_u32 v135, 0x1c5b0, 0, v149
    v_add_nc_u32_e32 v74, 0, v1
    ds_load_b32 v1, v2
    v_add3_u32 v147, 0x1c630, 0, v70
    s_wait_loadcnt 0x11
    v_mad_u32_u24 v66, 0x5500, v172, v136
    v_mad_u32_u24 v67, 0x5500, v172, v135
    v_add_nc_u32_e32 v2, 0x31570, v74
    v_add_nc_u32_e32 v3, 0x315b0, v74
    v_add_nc_u32_e32 v4, 0x315d0, v74
    v_add3_u32 v137, 0x1ce30, 0, v149
    ds_load_b128 v[110:113], v66
    ds_load_b128 v[114:117], v66 offset:16
    ds_load_b128 v[118:121], v66 offset:32
    ds_load_b128 v[122:125], v66 offset:48
    ds_load_b32 v66, v67
    v_add_nc_u32_e32 v68, 0x31590, v74
    v_add_nc_u32_e32 v6, 0x31610, v74
    v_add_nc_u32_e32 v10, 0x31630, v74
    s_wait_loadcnt 0x0
    ds_load_b128 v[50:53], v2
    ds_load_b128 v[58:61], v3
    ds_load_b128 v[62:65], v4
    ds_load_b128 v[54:57], v68
    ds_load_b128 v[2:5], v68 offset:96
    ds_load_b128 v[6:9], v6
    ds_load_b128 v[10:13], v10
    v_mad_u32_u24 v69, 0x5500, v172, v147
    v_mad_u32_u24 v67, 0x5500, v172, v137
    v_add3_u32 v134, 0x1ceb0, 0, v70
    v_add3_u32 v146, 0x1d6b0, 0, v149
    ds_load_b128 v[94:97], v69
    ds_load_b128 v[98:101], v69 offset:16
    ds_load_b128 v[102:105], v69 offset:32
    ds_load_b128 v[106:109], v69 offset:48
    ds_load_b32 v67, v67
    v_add_nc_u32_e32 v14, 0x31650, v74
    v_add_nc_u32_e32 v19, 0x31690, v74
    v_mad_u32_u24 v71, 0x5500, v172, v134
    v_add_nc_u32_e32 v20, 0x316b0, v74
    v_mad_u32_u24 v69, 0x5500, v172, v146
    v_add_nc_u32_e32 v21, 0x316d0, v74
    ds_load_b128 v[14:17], v14
    ds_load_b32 v138, v18
    ds_load_b128 v[38:41], v19
    ds_load_b128 v[42:45], v20
    ds_load_b128 v[46:49], v21
    ds_load_b32 v139, v218
    ds_load_b128 v[34:37], v68 offset:224
    ds_load_b128 v[18:21], v68 offset:352
    ds_load_b128 v[78:81], v71
    ds_load_b128 v[82:85], v71 offset:16
    ds_load_b128 v[86:89], v71 offset:32
    ds_load_b128 v[90:93], v71 offset:48
    ds_load_b32 v141, v69
    ds_load_b32 v140, v219
    v_add3_u32 v145, 0x1d730, 0, v70
    s_wait_dscnt 0x16
    v_wmma_scale_f32_16x16x128_f8f6f4 v[126:133], v[110:125], v[50:65], 0, v66, v1
    v_add3_u32 v143, 0x1df30, 0, v149
    v_add_nc_u32_e32 v22, 0x31710, v74
    v_mad_u32_u24 v71, 0x5500, v172, v145
    s_wait_dscnt 0xc
    v_wmma_scale_f32_16x16x128_f8f6f4 v[126:133], v[94:109], v[2:17], v[126:133], v67, v138
    v_add_nc_u32_e32 v26, 0x31730, v74
    v_add_nc_u32_e32 v30, 0x31750, v74
    v_add3_u32 v148, 0x1dfb0, 0, v70
    ds_load_b128 v[22:25], v22
    ds_load_b128 v[26:29], v26
    ds_load_b128 v[30:33], v30
    v_add3_u32 v149, 0x1e7b0, 0, v149
    v_mad_u32_u24 v69, 0x5500, v172, v143
    ds_load_b128 v[110:113], v71
    ds_load_b128 v[114:117], v71 offset:16
    ds_load_b128 v[118:121], v71 offset:32
    ds_load_b128 v[122:125], v71 offset:48
    ds_load_b32 v144, v69
    v_add_nc_u32_e32 v71, 0x31790, v74
    v_add_nc_u32_e32 v75, 0x317b0, v74
    v_add_nc_u32_e32 v94, 0x317d0, v74
    v_mad_u32_u24 v95, 0x5500, v172, v148
    v_mad_u32_u24 v98, 0x5500, v172, v149
    ds_load_b128 v[66:69], v68 offset:480
    ds_load_b128 v[70:73], v71
    ds_load_b128 v[74:77], v75
    s_wait_dscnt 0xc
    v_wmma_scale_f32_16x16x128_f8f6f4 v[126:133], v[78:93], v[34:49], v[126:133], v141, v139
    ds_load_b128 v[78:81], v94
    ds_load_b32 v141, v220
    ds_load_b128 v[82:85], v95
    ds_load_b128 v[86:89], v95 offset:16
    ds_load_b128 v[90:93], v95 offset:32
    ds_load_b128 v[94:97], v95 offset:48
    ds_load_b32 v98, v98
    v_cmp_eq_u32_e32 vcc_lo, 0, v173
    s_wait_dscnt 0xa
    v_wmma_scale_f32_16x16x128_f8f6f4 v[126:133], v[110:125], v[18:33], v[126:133], v144, v140
    v_lshl_add_u32 v144, v150, 1, 0x3f630
    v_mul_u32_u24_e32 v150, 0x5500, v172
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[126:133], v[82:97], v[66:81], v[126:133], v98, v141
    s_and_saveexec_b32 s0, vcc_lo
    s_cbranch_execz .L_14c38
    v_nop
    v_nop
    v_nop
    v_nop
    v_lshl_or_b32 v82, v172, 7, v144
    ds_store_b128 v82, v[130:133] offset:16
    ds_store_b128 v82, v[126:129]
.L_14c38:
    s_or_b32 exec_lo, exec_lo, s0
    v_nop
    v_nop
    v_nop
    v_nop
    v_add_nc_u32_e32 v82, v150, v136
    v_add_nc_u32_e32 v83, v150, v135
    v_add_nc_u32_e32 v94, v150, v134
    v_add_nc_u32_e32 v146, v150, v146
    v_add_nc_u32_e32 v145, v150, v145
    ds_load_b128 v[114:117], v82 offset:10880
    ds_load_b128 v[118:121], v82 offset:10896
    ds_load_b128 v[122:125], v82 offset:10912
    ds_load_b128 v[126:129], v82 offset:10928
    ds_load_b32 v151, v83 offset:10880
    v_add_nc_u32_e32 v82, v150, v147
    v_add_nc_u32_e32 v83, v150, v137
    s_mov_b32 s0, s3
    ds_load_b128 v[98:101], v82 offset:10880
    ds_load_b128 v[102:105], v82 offset:10896
    ds_load_b128 v[106:109], v82 offset:10912
    ds_load_b128 v[110:113], v82 offset:10928
    ds_load_b32 v147, v83 offset:10880
    ds_load_b128 v[82:85], v94 offset:10880
    ds_load_b128 v[86:89], v94 offset:10896
    ds_load_b128 v[90:93], v94 offset:10912
    ds_load_b128 v[94:97], v94 offset:10928
    s_wait_dscnt 0x9
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[114:129], v[50:65], 0, v151, v1
    ds_load_b32 v1, v146 offset:10880
    ds_load_b128 v[50:53], v145 offset:10880
    ds_load_b128 v[54:57], v145 offset:10896
    ds_load_b128 v[58:61], v145 offset:10912
    ds_load_b128 v[62:65], v145 offset:10928
    v_nop
    v_nop
    v_nop
    v_nop
    v_add_nc_u32_e32 v114, v150, v143
    s_wait_dscnt 0x9
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[98:113], v[2:17], v[130:137], v147, v138
    ds_load_b32 v98, v114 offset:10880
    s_wait_dscnt 0x5
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[82:97], v[34:49], v[130:137], v1, v139
    v_add_nc_u32_e32 v1, v150, v148
    ds_load_b128 v[2:5], v1 offset:10880
    ds_load_b128 v[6:9], v1 offset:10896
    ds_load_b128 v[10:13], v1 offset:10912
    ds_load_b128 v[14:17], v1 offset:10928
    s_wait_dscnt 0x4
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[50:65], v[18:33], v[130:137], v98, v140
    v_nop
    v_nop
    v_add_nc_u32_e32 v34, v150, v149
    ds_load_b32 v1, v34 offset:10880
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[2:17], v[66:81], v[130:137], v1, v141
    s_and_saveexec_b32 s1, vcc_lo
    v_lshlrev_b32_e32 v1, 6, v142
    s_or_b32 s0, s3, exec_lo
    v_nop
    v_nop
    v_nop
    v_add3_u32 v2, v144, v1, 64
    s_or_b32 exec_lo, exec_lo, s1
    s_and_not1_b32 s1, s3, exec_lo
    s_and_b32 s0, s0, exec_lo
    s_or_b32 s3, s1, s0
.L_14dec:
    s_or_b32 exec_lo, exec_lo, s6
    s_and_saveexec_b32 s0, s3
    s_cbranch_execz .L_14e08
    ds_store_b128 v2, v[134:137] offset:16
    ds_store_b128 v2, v[130:133]
.L_14e08:
    s_or_b32 exec_lo, exec_lo, s0
    s_wait_storecnt 0x0
    s_wait_loadcnt_dscnt 0x0
    s_barrier_signal -1
    s_barrier_wait 0xffff
.L_14e1c:
    s_and_b32 s0, exec_lo, s34
    s_cselect_b32 s0, 1, 0
    s_cmp_lg_u32 s0, 1
    s_mov_b32 s0, -1
    s_cbranch_scc1 .L_14e38
    s_add_co_i32 s46, s70, 1
    s_mov_b32 s0, 0
.L_14e38:
    s_and_b32 s0, s0, exec_lo
    s_cselect_b32 s0, 1, 0
    s_cmp_lg_u32 s0, 1
    s_cbranch_scc1 .L_012bc
    v_mov_b32_e32 v1, v0
    s_mov_b32 s42, s69
    s_add_co_i32 s0, s42, -16
    s_cmp_lt_i32 s42, 0x90
    s_load_b256 s[8:15], s[36:37], 0x398 nv
    s_cselect_b32 s2, s42, s0
    v_cmp_gt_i32_e32 vcc_lo, 32, v1
    s_mul_hi_i32 s0, s2, 0x66666667
    s_lshr_b32 s1, s0, 31
    s_ashr_i32 s0, s0, 4
    s_add_co_i32 s0, s0, s1
    s_mul_i32 s3, s0, 40
    s_cmp_lg_u32 s2, s3
    s_cselect_b32 s1, -1, 0
    s_cmp_lt_i32 s2, 0
    s_cselect_b32 s4, -1, 0
    s_and_b32 s1, s4, s1
    s_sub_co_ci_u32 s1, s0, 0
    s_add_co_i32 s0, s42, 0xffffff60
    s_wait_kmcnt 0x0
.if RANK == 0
    s_add_nc_u64 s[56:57], s[8:9], s[64:65]
.endif
.if RANK == 1
    s_add_nc_u64 s[56:57], s[10:11], s[64:65]
.endif
.if RANK == 2
    s_add_nc_u64 s[56:57], s[12:13], s[64:65]
.endif
.if RANK == 3
    s_add_nc_u64 s[56:57], s[14:15], s[64:65]
.endif
    s_cmp_lt_u32 s0, -16
    s_cselect_b32 s0, -1, 0
    s_cmp_lt_i32 s1, 5
    s_cselect_b32 s4, -1, 0
    s_and_b32 s0, s0, s4
    s_and_b32 s4, s0, vcc_lo
    s_and_saveexec_b32 s0, s4
    s_cbranch_execz .L_15024
    v_nop
    v_nop
    v_lshl_add_u32 v10, v1, 4, 0
    s_sub_co_i32 s2, s2, s3
    s_mul_i32 s1, s1, 40
.if RANK == 0
    s_add_nc_u64 s[6:7], s[10:11], s[64:65]
.endif
.if RANK == 1
    s_add_nc_u64 s[4:5], s[12:13], s[64:65]
.endif
.if RANK == 2 || RANK == 3
    s_add_nc_u64 s[6:7], s[8:9], s[64:65]
.endif
    s_add_co_i32 s1, s1, s2
    v_add_nc_u32_e32 v2, 0x3f030, v10
    v_add_nc_u32_e32 v6, 0x3f230, v10
    v_add_nc_u32_e32 v11, 0x3f430, v10
    v_add_nc_u32_e32 v14, 0x3f630, v10
.if RANK == 0
    s_add_nc_u64 s[4:5], s[12:13], s[64:65]
.endif
.if RANK == 1 || RANK == 2
    s_add_nc_u64 s[2:3], s[14:15], s[64:65]
.endif
.if RANK == 3
    s_add_nc_u64 s[4:5], s[10:11], s[64:65]
.endif
    ds_load_b128 v[2:5], v2
    ds_load_b128 v[6:9], v6
    ds_load_b128 v[10:13], v11
    ds_load_b128 v[14:17], v14
.if RANK == 0
    s_add_nc_u64 s[2:3], s[14:15], s[64:65]
.endif
.if RANK == 1
    s_add_nc_u64 s[6:7], s[8:9], s[64:65]
.endif
.if RANK == 2
    s_add_nc_u64 s[4:5], s[10:11], s[64:65]
.endif
.if RANK == 3
    s_add_nc_u64 s[2:3], s[12:13], s[64:65]
.endif
    s_wait_dscnt 0x2
    v_pk_add_f32 v[4:5], v[4:5], v[8:9]
    v_pk_add_f32 v[2:3], v[2:3], v[6:7]
    v_lshl_add_u32 v6, s1, 5, v1
    s_mul_i32 s1, s74, 0x50000
.if RANK == 0
    s_add_co_i32 s40, s1, 0x28000
.endif
.if RANK == 1
    s_add_co_i32 s40, s1, 0x32000
.endif
.if RANK == 2
    s_add_co_i32 s40, s1, 0x3c000
.endif
.if RANK == 3
    s_add_co_i32 s40, s1, 0x46000
.endif
    s_wait_dscnt 0x1
    v_pk_add_f32 v[4:5], v[4:5], v[12:13]
    v_pk_add_f32 v[2:3], v[2:3], v[10:11]
    v_ashrrev_i32_e32 v7, 31, v6
    s_or_b32 s1, s16, 0x80000000
    s_wait_dscnt 0x0
    v_pk_add_f32 v[4:5], v[4:5], v[16:17]
    v_pk_add_f32 v[2:3], v[2:3], v[14:15]
    v_add_nc_u64_e32 v[6:7], s[40:41], v[6:7]
    v_cvt_pk_bf16_f32 v4, v4, s0
    v_cvt_pk_bf16_f32 v8, v2, s0
    v_cvt_pk_bf16_f32 v5, v5, s0
    v_cvt_pk_bf16_f32 v9, v3, s0
    v_lshlrev_b64_e32 v[6:7], 4, v[6:7]
    v_mov_b16_e32 v2.l, v4.l
    v_mov_b16_e32 v3.l, v8.l
    v_lshlrev_b32_e32 v4, 16, v5
    v_lshlrev_b32_e32 v10, 16, v9
    v_mov_b32_e32 v5, s1
    v_cvt_u32_u16_e32 v2, v2.l
    v_cvt_u32_u16_e32 v11, v3.l
    v_mov_b32_e32 v3, s1
.if RANK == 0 || RANK == 3
    v_add_nc_u64_e32 v[8:9], s[6:7], v[6:7]
    v_add_nc_u64_e32 v[12:13], s[2:3], v[6:7]
.endif
.if RANK == 1
    v_add_nc_u64_e32 v[8:9], s[4:5], v[6:7]
    v_add_nc_u64_e32 v[12:13], s[6:7], v[6:7]
.endif
.if RANK == 2
    v_add_nc_u64_e32 v[8:9], s[2:3], v[6:7]
    v_add_nc_u64_e32 v[12:13], s[4:5], v[6:7]
.endif
    v_or_b32_e32 v4, v4, v2
    v_or_b32_e32 v2, v10, v11
    global_store_b128 v[8:9], v[2:5], off scope:SCOPE_SYS
.if RANK == 0 || RANK == 3
    v_add_nc_u64_e32 v[10:11], s[4:5], v[6:7]
.endif
.if RANK == 1
    v_add_nc_u64_e32 v[10:11], s[2:3], v[6:7]
.endif
.if RANK == 2
    v_add_nc_u64_e32 v[10:11], s[6:7], v[6:7]
.endif
    global_store_b128 v[10:11], v[2:5], off scope:SCOPE_SYS
    global_store_b128 v[12:13], v[2:5], off scope:SCOPE_SYS
    v_add_nc_u64_e32 v[6:7], s[56:57], v[6:7]
    global_store_b128 v[6:7], v[2:5], off scope:SCOPE_DEV
.L_15024:
    s_or_b32 exec_lo, exec_lo, s0
    s_and_b32 s2, s42, 15
    s_lshl_b64 s[4:5], s[70:71], 9
    v_nop
    v_nop
    v_mov_b32_e32 v2, v0
    s_cmp_gt_u32 s2, 9
    v_cmp_eq_u32_e64 s0, 0, v2
    s_cselect_b32 s18, -1, 0
    s_cmp_lt_u32 s2, 10
    s_add_nc_u64 s[44:45], s[4:5], s[62:63]
    s_cselect_b32 s20, -1, 0
    s_and_b32 vcc_lo, exec_lo, s18
    s_cbranch_vccnz .L_150e8
    s_and_saveexec_b32 s3, s0
    s_cbranch_execz .L_150d8
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    global_load_b32 v3, v195, s[44:45] offset:428 scope:SCOPE_DEV
    s_wait_loadcnt 0x0
    v_cmp_lt_i32_e32 vcc_lo, 0, v3
    s_cbranch_vccnz .L_150c8
    s_mov_b64 s[0:1], 0
.L_15094:
    s_sleep 1
    global_load_b32 v3, v195, s[44:45] offset:428 scope:SCOPE_DEV
    v_cmp_gt_u64_e64 s4, 0x8f0d17f, s[0:1]
    s_add_nc_u64 s[0:1], s[0:1], 1
    s_wait_loadcnt 0x0
    v_cmp_gt_i32_e32 vcc_lo, 1, v3
    s_and_b32 s4, s4, vcc_lo
    s_and_b32 vcc_lo, exec_lo, s4
    s_cbranch_vccnz .L_15094
.L_150c8:
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
.L_150d8:
    s_or_b32 exec_lo, exec_lo, s3
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
.L_150e8:
    v_ashrrev_i32_e32 v3, 31, v2
    s_ashr_i32 s0, s42, 4
    s_load_b128 s[4:7], s[36:37], 0xa0 nv
    s_mul_i32 s0, s0, 10
    s_load_b64 s[24:25], s[36:37], 0xb0 nv
    v_lshrrev_b32_e32 v3, 27, v3
    s_add_co_i32 s50, s0, s2
    v_cmp_gt_i32_e64 s0, 0, v2
    s_cmp_eq_u32 s70, 42
    s_add_nc_u64 s[48:49], s[36:37], s[76:77]
    v_add_nc_u32_e32 v3, v2, v3
    s_cselect_b32 s17, -1, 0
    s_cmp_lg_u32 s70, 42
    s_cselect_b32 s23, -1, 0
    v_and_b32_e32 v4, 0xffffffe0, v3
    v_ashrrev_i32_e32 v3, 5, v3
    s_min_i32 s1, s50, 0x9f
    s_add_co_i32 s46, s70, 1
    s_lshl_b32 s1, s1, 5
    v_cmp_ne_u32_e32 vcc_lo, v2, v4
    s_wait_loadcnt 0x3
    v_sub_nc_u32_e32 v64, v2, v4
    s_and_b32 vcc_lo, s0, vcc_lo
    s_and_b32 s2, exec_lo, s18
    v_subrev_co_ci_u32_e64 v66, null, 0, v3, vcc_lo
    s_cselect_b32 s1, 0x13e0, s1
    s_load_b64 s[2:3], s[36:37], 0x60 nv
    v_add_nc_u32_e32 v3, s1, v64
    v_min_i32_e32 v67, 4, v66
    s_and_b32 s1, s20, exec_lo
    s_cselect_b32 s1, 1, 0
    s_cmp_lg_u32 s1, 1
    v_mad_u32 v3, 0x5000, v67, v3
    v_lshlrev_b32_e32 v68, 2, v67
    v_lshlrev_b32_e32 v73, 4, v67
    v_add_nc_u32_e32 v4, 0x1400, v3
    v_add_nc_u32_e32 v5, 0x2800, v3
    v_add_nc_u32_e32 v6, 0x3c00, v3
    s_wait_kmcnt 0x0
    s_clause 0x4
    global_load_b32 v72, v68, s[4:5] scale_offset
    global_load_b32 v71, v68, s[4:5] offset:4 scale_offset
    global_load_b32 v69, v68, s[4:5] offset:8 scale_offset
    global_load_b32 v70, v68, s[4:5] offset:12 scale_offset
    global_load_b32 v31, v68, s[6:7] offset:12 scale_offset
    s_wait_loadcnt 0x7
    s_clause 0x1
    global_load_b32 v46, v68, s[6:7] offset:8 scale_offset
    global_load_b32 v49, v68, s[6:7] offset:4 scale_offset
    s_wait_loadcnt 0x7
    global_load_b32 v50, v68, s[6:7] scale_offset
    global_load_u16 v32, v3, s[2:3] scale_offset
    global_load_u16 v30, v4, s[2:3] scale_offset
    global_load_u16 v29, v5, s[2:3] scale_offset
    global_load_u16 v28, v6, s[2:3] scale_offset
    s_clause 0xf
    global_load_b32 v51, v73, s[24:25] scale_offset
    global_load_b32 v40, v73, s[24:25] offset:4 scale_offset
    global_load_b32 v41, v73, s[24:25] offset:8 scale_offset
    global_load_b32 v42, v73, s[24:25] offset:12 scale_offset
    global_load_b32 v47, v73, s[24:25] offset:16 scale_offset
    global_load_b32 v43, v73, s[24:25] offset:20 scale_offset
    global_load_b32 v44, v73, s[24:25] offset:24 scale_offset
    global_load_b32 v45, v73, s[24:25] offset:28 scale_offset
    global_load_b32 v48, v73, s[24:25] offset:32 scale_offset
    global_load_b32 v33, v73, s[24:25] offset:36 scale_offset
    global_load_b32 v34, v73, s[24:25] offset:40 scale_offset
    global_load_b32 v35, v73, s[24:25] offset:44 scale_offset

// ==== shared expert: gate/up (5/5) ====
    global_load_b32 v36, v73, s[24:25] offset:48 scale_offset
    global_load_b32 v37, v73, s[24:25] offset:52 scale_offset
    global_load_b32 v38, v73, s[24:25] offset:56 scale_offset
    global_load_b32 v39, v73, s[24:25] offset:60 scale_offset
    s_cbranch_scc1 .L_159a4
    s_and_b32 s1, s23, exec_lo
    s_cselect_b32 s1, 1, 0
    s_cmp_lg_u32 s1, 1
    s_cbranch_scc1 .L_153b0
    s_lshr_b32 s1, s50, 31
    s_mov_b32 s47, s41
    s_add_co_i32 s1, s50, s1
    s_mul_u64 s[2:3], s[46:47], 0x268
    s_and_b32 s4, s1, -2
    s_ashr_i32 s1, s1, 1
    s_add_nc_u64 s[2:3], s[36:37], s[2:3]
    s_cmp_lg_u32 s50, s4
    s_load_b128 s[4:7], s[2:3], 0x410 nv
    s_cselect_b32 s19, -1, 0
    s_cmp_lt_i32 s50, 0
    v_min_i32_e32 v3, 0x5f, v1
    s_cselect_b32 s2, -1, 0
    s_and_b32 s2, s2, s19
    s_sub_co_ci_u32 s1, s1, 0
    s_lshl_b32 s2, s1, 7
    s_ashr_i32 s3, s2, 31
    v_mad_nc_i64_i32 v[4:5], 0x2800, v3, s[2:3]
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[6:7], s[4:5], v[4:5]
    v_add_nc_u64_e32 v[4:5], s[6:7], v[4:5]
    global_prefetch_b8 v[6:7], off
    global_prefetch_b8 v[4:5], off
.L_153b0:
    v_mov_b32_e32 v3, 0
    s_mov_b32 s19, -1
    s_mov_b32 s21, exec_lo
    v_cmpx_gt_i32_e32 0xa0, v1
    s_cbranch_execz .L_15ab8
    v_ashrrev_i32_e32 v3, 31, v1
    v_cmp_gt_i32_e64 s2, 0, v1
    s_ashr_i32 s51, s50, 31
    s_or_b32 s19, s16, 0x80000000
    s_lshr_b32 s1, s51, 30
    v_lshrrev_b32_e32 v3, 27, v3
    s_add_co_i32 s4, s50, s1
    s_ashr_i32 s5, s4, 2
    s_and_b32 s4, s4, -4
    v_add_nc_u32_e32 v4, v1, v3
    v_and_b32_e32 v5, 0xffffffe0, v4
    v_ashrrev_i32_e32 v4, 5, v4
    v_sub_nc_u32_e32 v8, v1, v5
    v_cmp_ne_u32_e32 vcc_lo, v1, v5
    v_bfe_i32 v3, v8, 0, 8
    v_cmp_gt_i32_e64 s1, 0, v8
    s_and_b32 vcc_lo, s2, vcc_lo
    v_subrev_co_ci_u32_e64 v4, null, 0, v4, vcc_lo
    v_lshrrev_b16 v3.l, 13, v3.l
    v_mul_lo_u32 v4, v4, 40
    v_and_b16 v3.l, v3.l, 3
    v_add_nc_u16 v7.l, v8.l, v3.l
    v_bfe_i32 v3, v7, 0, 8
    v_ashrrev_i16 v3.l, 2, v3.l
    v_bfe_i32 v3, v3, 0, 16
    v_lshlrev_b32_e32 v6, 2, v3
    v_cmp_ne_u32_e64 s3, v8, v6
    s_and_b32 vcc_lo, s1, s3
    s_cmp_lg_u32 s50, s4
    v_subrev_co_ci_u32_e64 v52, null, 0, v3, vcc_lo
    s_cselect_b32 s1, -1, 0
    s_cmp_lt_i32 s50, 0
    s_cselect_b32 s3, -1, 0
    s_and_b32 s1, s3, s1
    s_sub_co_ci_u32 s1, s5, 0
    v_add_lshl_u32 v3, s1, v4, 5
    s_sub_co_i32 s1, s50, s4
    v_mov_b32_e32 v4, 0
    s_lshl_b32 s1, s1, 3
    v_add3_u32 v6, v52, s1, v3
    v_and_b16 v3.l, v7.l, -4
    s_mul_i32 s1, s74, 0x50000
    v_mov_b32_e32 v10, v4
    s_add_co_i32 s40, s1, 0x28000
    v_ashrrev_i32_e32 v7, 31, v6
    v_sub_nc_u16 v3.l, v8.l, v3.l
    v_mov_b32_e32 v8, v4
    v_mov_b32_e32 v14, v4
    v_mov_b32_e32 v16, v4
    v_add_nc_u64_e32 v[12:13], s[40:41], v[6:7]
    v_and_b16 v3.h, 0xff, v3.l op_sel:[0,0,1]
    v_mov_b32_e32 v6, v4
    v_mov_b32_e32 v18, v4
    v_mov_b32_e32 v5, v4
    v_lshl_add_u64 v[20:21], v[12:13], 4, s[56:57]
    v_mov_b32_e32 v12, v4
    v_cmp_eq_u16_e64 s1, 0, v3.h op_sel:[0,1,0]
    v_add_nc_u64_e32 v[22:23], 0xa0000, v[20:21]
    v_add_nc_u64_e32 v[24:25], 0x140000, v[20:21]
    v_add_nc_u64_e32 v[26:27], 0x1e0000, v[20:21]
    s_and_saveexec_b32 s6, s1
    s_cbranch_execz .L_155c0
.if RANK == 0
    global_load_b128 v[4:7], v[20:21], off scope:SCOPE_DEV
    global_load_b128 v[8:11], v[22:23], off scope:SCOPE_SYS
    global_load_b128 v[12:15], v[24:25], off scope:SCOPE_SYS
    global_load_b128 v[16:19], v[26:27], off scope:SCOPE_SYS
.endif
.if RANK == 1
    global_load_b128 v[4:7], v[20:21], off scope:SCOPE_SYS
    global_load_b128 v[8:11], v[22:23], off scope:SCOPE_DEV
    global_load_b128 v[12:15], v[24:25], off scope:SCOPE_SYS
    global_load_b128 v[16:19], v[26:27], off scope:SCOPE_SYS
.endif
.if RANK == 2
    global_load_b128 v[4:7], v[20:21], off scope:SCOPE_SYS
    global_load_b128 v[8:11], v[22:23], off scope:SCOPE_SYS
    global_load_b128 v[12:15], v[24:25], off scope:SCOPE_DEV
    global_load_b128 v[16:19], v[26:27], off scope:SCOPE_SYS
.endif
.if RANK == 3
    global_load_b128 v[4:7], v[20:21], off scope:SCOPE_SYS
    global_load_b128 v[8:11], v[22:23], off scope:SCOPE_SYS
    global_load_b128 v[12:15], v[24:25], off scope:SCOPE_SYS
    global_load_b128 v[16:19], v[26:27], off scope:SCOPE_DEV
.endif
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s19, v5
    v_cmp_ne_u32_e64 s3, s19, v7
    v_cmp_ne_u32_e64 s4, s19, v9
    v_cmp_ne_u32_e64 s5, s19, v11
    s_or_b32 s7, vcc_lo, s3
    v_cmp_ne_u32_e32 vcc_lo, s19, v13
    v_cmp_ne_u32_e64 s3, s19, v15
    s_or_b32 s22, s4, s5
    v_cmp_ne_u32_e64 s4, s19, v17
    v_cmp_ne_u32_e64 s5, s19, v19
    s_or_b32 s7, s7, s22
    s_or_b32 s3, vcc_lo, s3
    s_or_b32 s3, s7, s3
    s_or_b32 s4, s4, s5
    s_or_b32 s3, s3, s4
    v_cndmask_b32_e64 v5, 0, 1, s3
.L_155c0:
    s_or_b32 exec_lo, exec_lo, s6
    v_lshlrev_b32_e32 v52, 4, v52
    ds_bpermute_b32 v5, v52, v5
    s_wait_dscnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, 0, v5
    s_cmp_eq_u32 vcc_lo, 0
    s_cselect_b32 s22, -1, 0
    s_cbranch_vccz .L_1580c
    s_and_b32 s3, s23, exec_lo
    s_cselect_b32 s3, 1, 0
    s_cmp_lg_u32 s3, 1
    s_cbranch_scc1 .L_157cc
    v_mul_hi_i32 v7, 0x66666667, v1
    s_mov_b32 s47, s41
    s_cmp_gt_i32 s42, 0xdf
    s_mul_u64 s[4:5], s[46:47], 0x268
    s_add_nc_u64 s[4:5], s[4:5], s[36:37]
    v_lshrrev_b32_e32 v9, 31, v7
    s_cbranch_scc1 .L_1573c
    v_add_nc_u32_e32 v11, 0xa0, v1
    v_ashrrev_i32_e32 v15, 3, v7
    s_lshr_b32 s3, s42, 31
    s_load_b64 s[6:7], s[4:5], 0x3b8 nv
    s_add_co_i32 s3, s42, s3
    v_mul_hi_i32 v13, 0x66666667, v11
    v_add_nc_u32_e32 v15, v15, v9
    s_and_b32 s23, s3, -2
    v_cmp_gt_i32_e32 vcc_lo, 0xffffff60, v1
    s_cmp_lg_u32 s42, s23
    s_cselect_b32 s24, -1, 0
    s_cmp_lt_i32 s42, 0
    v_lshrrev_b32_e32 v17, 31, v13
    v_ashrrev_i32_e32 v13, 3, v13
    s_cselect_b32 s25, -1, 0
    s_ashr_i32 s3, s3, 1
    s_and_b32 s24, s25, s24
    v_add_nc_u32_e32 v13, v13, v17
    v_mul_lo_u32 v17, v15, 20
    s_cmp_lg_u32 s24, 0
    s_sub_co_ci_u32 s3, s3, 0
    v_mul_lo_u32 v19, v13, 20
    s_lshl_b32 s24, s3, 4
    s_sub_co_i32 s23, s42, s23
    s_ashr_i32 s25, s24, 31
    v_sub_nc_u32_e32 v54, v1, v17
    v_cmp_ne_u32_e64 s3, v1, v17
    s_mul_i32 s26, s23, 0xa00
    s_mul_u64 s[24:25], s[24:25], 0x1400
    v_sub_nc_u32_e32 v56, v11, v19
    v_ashrrev_i32_e32 v55, 31, v54
    s_and_b32 s3, s2, s3
    s_ashr_i32 s27, s26, 31
    v_cndmask_b32_e64 v17, 0, 1, s3
    v_ashrrev_i32_e32 v57, 31, v56
    v_lshlrev_b64_e32 v[54:55], 7, v[54:55]
    v_cmp_ne_u32_e64 s3, v11, v19
    s_add_nc_u64 s[24:25], s[24:25], s[26:27]
    v_sub_nc_u32_e32 v11, v15, v17
    v_lshlrev_b64_e32 v[56:57], 7, v[56:57]
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[6:7], s[24:25], s[6:7]
    s_and_b32 vcc_lo, vcc_lo, s3
    v_add_nc_u64_e32 v[54:55], s[6:7], v[54:55]
    v_subrev_co_ci_u32_e64 v13, null, 0, v13, vcc_lo
    v_add_nc_u64_e32 v[56:57], s[6:7], v[56:57]
    v_mad_nc_i64_i32 v[54:55], 0x1400, v11, v[54:55]
    v_mad_nc_i64_i32 v[56:57], 0x1400, v13, v[56:57]
    global_prefetch_b8 v[54:55], off
    global_prefetch_b8 v[56:57], off
.L_1573c:
    v_ashrrev_i32_e32 v7, 2, v7
    s_load_b64 s[4:5], s[4:5], 0x3c8 nv
    v_add_nc_u32_e32 v7, v7, v9
    v_mul_lo_u32 v9, v7, 10
    v_sub_nc_u32_e32 v54, v1, v9
    v_cmp_ne_u32_e32 vcc_lo, v1, v9
    v_ashrrev_i32_e32 v55, 31, v54
    s_and_b32 s2, s2, vcc_lo
    v_cndmask_b32_e64 v9, 0, 1, s2
    s_add_co_i32 s2, s42, 0x100
    v_lshlrev_b64_e32 v[54:55], 7, v[54:55]
    v_sub_nc_u32_e32 v7, v7, v9
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[54:55], s[4:5], v[54:55]
    v_mad_nc_i64_i32 v[56:57], 0x5000, s42, v[54:55]
    v_mad_nc_i64_i32 v[54:55], 0x5000, s2, v[54:55]
    v_mad_nc_i64_i32 v[56:57], 0x500, v7, v[56:57]
    v_mad_nc_i64_i32 v[54:55], 0x500, v7, v[54:55]
    global_prefetch_b8 v[56:57], off
    global_prefetch_b8 v[54:55], off
.L_157cc:
    v_cmp_eq_u32_e32 vcc_lo, 0, v1
    s_cmp_lt_i32 s50, 0x50
    s_cselect_b32 s2, -1, 0
    s_and_b32 s3, vcc_lo, s2
    s_and_saveexec_b32 s2, s3
    s_cbranch_execz .L_15808
    s_load_b64 s[4:5], s[48:49], 0x468 nv
    s_lshl_b64 s[6:7], s[50:51], 7
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[4:5], s[4:5], s[6:7]
    global_prefetch_b8 v195, s[4:5]
.L_15808:
    s_or_b32 exec_lo, exec_lo, s2
.L_1580c:
    s_mov_b32 s2, 0
    s_mov_b32 s5, exec_lo
    v_cmpx_ne_u32_e32 0, v5
    s_cbranch_execz .L_159bc
.if RANK == 0
    s_add_nc_u64 s[6:7], s[8:9], 0x1800000
.endif
.if RANK == 1
    s_add_nc_u64 s[6:7], s[10:11], 0x1800000
.endif
.if RANK == 2
    s_add_nc_u64 s[6:7], s[12:13], 0x1800000
.endif
.if RANK == 3
    s_add_nc_u64 s[6:7], s[14:15], 0x1800000
.endif
    s_mov_b64 s[26:27], 0
    s_mov_b64 s[24:25], 1
    s_mov_b32 s23, 0
    s_mov_b64 s[52:53], 0
    s_branch .L_15890
.L_15838:
    s_or_b32 exec_lo, exec_lo, s43
    ds_bpermute_b32 v5, v52, v5
    v_cmp_gt_i64_e64 s2, 0x77359400, s[26:27]
    s_add_nc_u64 s[24:25], s[24:25], 1
    s_wait_dscnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, 0, v5
    s_and_b32 s2, s2, vcc_lo
    s_and_b32 s2, s40, s2
    s_xor_b32 s2, s2, -1
    s_and_b32 s2, exec_lo, s2
    s_or_b32 s23, s2, s23
    s_and_not1_b32 s2, s35, exec_lo
    s_and_b32 s3, vcc_lo, exec_lo
    s_and_not1_b32 s4, s34, exec_lo
    s_and_b32 s34, s40, exec_lo
    s_or_b32 s35, s2, s3
    s_or_b32 s34, s4, s34
    s_and_not1_b32 exec_lo, exec_lo, s23
    s_cbranch_execz .L_159b0
.L_15890:
    s_and_b64 s[2:3], s[24:25], 0xff
    s_sleep 0
    s_wait_kmcnt 0x0
    s_or_b64 s[54:55], s[2:3], s[52:53]
    s_cbranch_scc0 .L_15968
    s_cmp_lg_u64 s[2:3], 0
    s_cbranch_scc0 .L_15974
.L_158b0:
    v_cmp_gt_i64_e64 s2, 0x3e9, s[24:25]
    s_mov_b32 s40, -1
    s_and_b32 vcc_lo, exec_lo, s2
    s_cbranch_vccz .L_15984
.L_158c8:
    v_mov_b32_e32 v5, 0
    s_and_saveexec_b32 s43, s1
    s_cbranch_execz .L_15838
.if RANK == 0
    global_load_b128 v[4:7], v[20:21], off scope:SCOPE_DEV
    global_load_b128 v[8:11], v[22:23], off scope:SCOPE_SYS
    global_load_b128 v[12:15], v[24:25], off scope:SCOPE_SYS
    global_load_b128 v[16:19], v[26:27], off scope:SCOPE_SYS
.endif
.if RANK == 1
    global_load_b128 v[4:7], v[20:21], off scope:SCOPE_SYS
    global_load_b128 v[8:11], v[22:23], off scope:SCOPE_DEV
    global_load_b128 v[12:15], v[24:25], off scope:SCOPE_SYS
    global_load_b128 v[16:19], v[26:27], off scope:SCOPE_SYS
.endif
.if RANK == 2
    global_load_b128 v[4:7], v[20:21], off scope:SCOPE_SYS
    global_load_b128 v[8:11], v[22:23], off scope:SCOPE_SYS
    global_load_b128 v[12:15], v[24:25], off scope:SCOPE_DEV
    global_load_b128 v[16:19], v[26:27], off scope:SCOPE_SYS
.endif
.if RANK == 3
    global_load_b128 v[4:7], v[20:21], off scope:SCOPE_SYS
    global_load_b128 v[8:11], v[22:23], off scope:SCOPE_SYS
    global_load_b128 v[12:15], v[24:25], off scope:SCOPE_SYS
    global_load_b128 v[16:19], v[26:27], off scope:SCOPE_DEV
.endif
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s19, v5
    v_cmp_ne_u32_e64 s2, s19, v7
    v_cmp_ne_u32_e64 s3, s19, v9
    v_cmp_ne_u32_e64 s4, s19, v11
    s_or_b32 s47, vcc_lo, s2
    v_cmp_ne_u32_e32 vcc_lo, s19, v13
    v_cmp_ne_u32_e64 s2, s19, v15
    s_or_b32 s51, s3, s4
    v_cmp_ne_u32_e64 s3, s19, v17
    v_cmp_ne_u32_e64 s4, s19, v19
    s_or_b32 s47, s47, s51
    s_or_b32 s2, vcc_lo, s2
    s_or_b32 s2, s47, s2
    s_or_b32 s3, s3, s4
    s_or_b32 s2, s2, s3
    v_cndmask_b32_e64 v5, 0, 1, s2
    s_branch .L_15838
.L_15968:
    s_sendmsg_rtn_b64 s[52:53], sendmsg(MSG_RTN_GET_REALTIME)
    s_cmp_lg_u64 s[2:3], 0
    s_cbranch_scc1 .L_158b0
.L_15974:
    s_sendmsg_rtn_b64 s[2:3], sendmsg(MSG_RTN_GET_REALTIME)
    s_wait_kmcnt 0x0
    s_sub_nc_u64 s[26:27], s[2:3], s[52:53]
    s_branch .L_158b0
.L_15984:
    global_load_b32 v5, v195, s[6:7] scope:SCOPE_SYS
    s_wait_loadcnt 0x0
    v_readfirstlane_b32 s2, v5
    s_cmp_eq_u32 s2, 0
    s_cselect_b32 s40, -1, 0
    s_branch .L_158c8
.L_159a4:
    v_mov_b32_e32 v3, 0
    s_mov_b32 s19, -1
    s_branch .L_15abc
.L_159b0:
    s_or_b32 exec_lo, exec_lo, s23
    s_and_b32 s1, s34, s35
    s_and_b32 s2, s1, exec_lo
.L_159bc:
    s_or_b32 exec_lo, exec_lo, s5
    v_bfe_i32 v3, v3, 0, 8
    s_and_saveexec_b32 s1, s2
    s_cbranch_execnz .L_17464
.L_159d0:
    s_or_b32 exec_lo, exec_lo, s1
    ds_bpermute_b32 v4, v52, v4
    ds_bpermute_b32 v6, v52, v6
    ds_bpermute_b32 v5, v52, v16
    ds_bpermute_b32 v7, v52, v18
    ds_bpermute_b32 v8, v52, v8
    ds_bpermute_b32 v9, v52, v10
    ds_bpermute_b32 v10, v52, v12
    ds_bpermute_b32 v11, v52, v14
    v_cmp_gt_i16_e32 vcc_lo, 2, v3.l
    v_and_b16 v3.l, v3.l, 1
    s_or_not1_b32 s19, s22, exec_lo
    v_cmp_eq_u16_e64 s1, 0, v3.l
    s_wait_dscnt 0x6
    v_cndmask_b32_e32 v4, v6, v4, vcc_lo
    s_wait_dscnt 0x4
    v_cndmask_b32_e32 v5, v7, v5, vcc_lo
    s_wait_dscnt 0x2
    v_cndmask_b32_e32 v6, v9, v8, vcc_lo
    v_lshlrev_b32_e32 v3, 16, v4
    v_and_b32_e32 v4, 0xffff0000, v4
    v_lshlrev_b32_e32 v7, 16, v5
    v_and_b32_e32 v5, 0xffff0000, v5
    s_wait_dscnt 0x0
    v_cndmask_b32_e32 v8, v11, v10, vcc_lo
    v_lshlrev_b32_e32 v9, 16, v6
    v_and_b32_e32 v6, 0xffff0000, v6
    v_cndmask_b32_e64 v3, v4, v3, s1
    v_cndmask_b32_e64 v5, v5, v7, s1
    v_lshlrev_b32_e32 v4, 16, v8
    v_and_b32_e32 v7, 0xffff0000, v8
    v_cndmask_b32_e64 v6, v6, v9, s1
    v_add_f32_e32 v3, 0, v3
    v_cndmask_b32_e64 v4, v7, v4, s1
    v_add_f32_e32 v3, v3, v6
    v_add_f32_e32 v3, v3, v4
    v_add_f32_e32 v3, v3, v5
    v_cvt_pk_bf16_f32 v3, v3, s0
    v_lshlrev_b32_e32 v3, 16, v3
.L_15ab8:
    s_or_b32 exec_lo, exec_lo, s21
.L_15abc:
    s_and_b32 s1, exec_lo, s18
    s_cselect_b32 s1, 1, 0
    s_cmp_lg_u32 s1, 1
    s_cbranch_scc1 .L_15ad8
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
.L_15ad8:
    s_and_b32 s1, s20, exec_lo
    s_cselect_b32 s1, 1, 0
    s_cmp_lg_u32 s1, 1
    s_cbranch_scc1 .L_162d0
    s_load_b64 s[2:3], s[48:49], 0x4c0 nv
    s_wait_kmcnt 0x0
    s_load_b64 s[52:53], s[48:49], 0x468 nv
    s_wait_loadcnt 0x14
    v_mul_f32_e32 v4, v50, v3
    v_mul_f32_e32 v5, v49, v3
    v_mul_f32_e32 v6, v46, v3
    v_mul_f32_e32 v3, v31, v3
    s_clause 0x1
    s_load_b64 s[54:55], s[36:37], 0x108 nv
    s_load_b128 s[24:27], s[36:37], 0x288 nv
    s_wait_loadcnt 0xf
    v_fma_mix_f32_bf16 v4, v51, v32, v4 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0xe
    v_fma_mix_f32_bf16 v5, v40, v32, v5 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0xd
    v_fma_mix_f32_bf16 v6, v41, v32, v6 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0xc
    v_fma_mix_f32_bf16 v3, v42, v32, v3 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0xb
    v_fma_mix_f32_bf16 v4, v47, v30, v4 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0xa
    v_fma_mix_f32_bf16 v5, v43, v30, v5 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x9
    v_fma_mix_f32_bf16 v6, v44, v30, v6 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x8
    v_fma_mix_f32_bf16 v3, v45, v30, v3 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x7
    v_fma_mix_f32_bf16 v4, v48, v29, v4 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x6
    v_fma_mix_f32_bf16 v5, v33, v29, v5 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x5
    v_fma_mix_f32_bf16 v6, v34, v29, v6 op_sel_hi:[0,1,0]
    s_and_b64 s[4:5], s[2:3], 0x80
    s_wait_loadcnt 0x4
    v_fma_mix_f32_bf16 v7, v35, v29, v3 op_sel_hi:[0,1,0]
    s_cmp_eq_u64 s[4:5], 0
    s_wait_loadcnt 0x3
    v_fma_mixlo_bf16 v3, v36, v28, v4 op_sel_hi:[0,1,0]
    s_cselect_b32 s1, -1, 0
    s_lshl_b32 s20, s50, 5
    s_wait_loadcnt 0x2
    v_fma_mixlo_bf16 v4, v37, v28, v5 op_sel_hi:[0,1,0]
    v_add_nc_u32_e32 v24, s20, v64
    s_wait_loadcnt 0x1
    v_fma_mixlo_bf16 v5, v38, v28, v6 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x0
    v_fma_mixlo_bf16 v6, v39, v28, v7 op_sel_hi:[0,1,0]
    v_lshlrev_b32_e32 v77, 16, v3
    v_lshlrev_b32_e32 v78, 16, v4
    s_wait_kmcnt 0x0
    global_load_u16 v74, v24, s[52:53] scale_offset
    v_mad_u32 v3, 0x6400, v67, v24
    v_lshlrev_b32_e32 v76, 16, v5
    v_lshlrev_b32_e32 v75, 16, v6
    s_cmp_lg_u64 s[4:5], 0
    s_mov_b32 s3, -1
    s_cbranch_scc1 .L_16958
    s_and_b32 vcc_lo, exec_lo, s3
    s_cbranch_vccz .L_15c48
    v_lshl_add_u32 v4, v2, 1, 0x2880
.L_15c48:
    v_add_nc_u32_e32 v5, 0, v73
    s_add_nc_u64 s[6:7], s[28:29], 0xc0000
    s_mov_b32 s3, exec_lo
    v_add_nc_u32_e32 v6, 0x2800, v5
    ds_load_u16 v8, v4
    ds_load_2addr_b32 v[4:5], v6 offset1:1
    ds_load_2addr_b32 v[6:7], v6 offset0:2 offset1:3
    s_wait_dscnt 0x1
    v_fma_mix_f32_bf16 v4, v8, v4, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v5, v8, v5, neg(0) op_sel_hi:[1,0,0]
    s_wait_dscnt 0x0
    v_fma_mix_f32_bf16 v6, v8, v6, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v7, v8, v7, neg(0) op_sel_hi:[1,0,0]
    v_add_f32_e32 v4, v4, v77
    v_add_f32_e32 v5, v5, v78
    v_add_f32_e32 v6, v6, v76
    v_add_f32_e32 v7, v7, v75
    v_cvt_pk_bf16_f32 v4, v4, s0
    v_cvt_pk_bf16_f32 v5, v5, s0
    v_cvt_pk_bf16_f32 v8, v6, s0
    v_lshlrev_b32_e32 v4, 16, v4
    v_lshlrev_b32_e32 v5, 16, v5
    v_lshlrev_b32_e32 v8, 16, v8
    v_cndmask_b32_e64 v6, v4, v77, s1
    v_cvt_pk_bf16_f32 v4, v7, s0
    v_cndmask_b32_e64 v7, v5, v78, s1
    v_cndmask_b32_e64 v9, v8, v76, s1
    v_mul_f32_e32 v5, v72, v6
    v_lshlrev_b32_e32 v4, 16, v4
    v_fmac_f32_e32 v5, v71, v7
    v_cndmask_b32_e64 v8, v4, v75, s1
    v_fmac_f32_e32 v5, v69, v9
    v_fma_mixlo_bf16 v10, v70, v8, v5
    s_wait_loadcnt 0x0
    v_pk_mul_bf16 v4, v74, v10
    v_lshlrev_b32_e32 v11, 16, v4
    v_and_b32_e32 v4, 0x7fffffff, v11
    v_mov_b32_dpp v12, v11 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v13, v11 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v14, v11 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_permlanex16_b32 v4, v4, vcc_hi, 0xfedcba98
    v_maximum_f32 v4, |v11|, v4
    v_maximum_f32_e64_dpp v4, v4, v4 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_maximum_f32_e64_dpp v4, v4, v4 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_maximum_f32_e64_dpp v4, v4, v4 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v5, v4 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_cmpx_gt_i32_e32 0xa0, v2
    s_cbranch_execz .L_16034
    v_maximum3_f32 v18, v4, v5, 0x2edbe6ff
    v_ashrrev_i32_e32 v4, 31, v64
    v_lshl_add_u32 v5, v67, 7, v64
    v_cvt_pk_bf16_f32 v15, v6, s0
    v_cvt_pk_bf16_f32 v20, v9, s0
    v_div_scale_f32 v17, null, 0x43e00000, 0x43e00000, v18
    v_lshrrev_b32_e32 v4, 29, v4
    v_div_scale_f32 v23, s1, v18, 0x43e00000, v18
    v_cvt_pk_bf16_f32 v16, v7, s0
    v_cvt_pk_bf16_f32 v21, v8, s0
    v_rcp_f32_e32 v19, v17
    v_add_nc_u32_e32 v22, v64, v4
    v_lshlrev_b32_e32 v27, 2, v5
    v_cmp_gt_i32_e32 vcc_lo, 0, v64
    v_lshl_add_u32 v24, v5, 1, 0x24400
    v_mov_b16_e32 v4.l, v15.l
    v_and_b32_e32 v26, -8, v22
    v_mov_b16_e32 v15.l, v20.l
    v_fma_f32 v25, -v17, v19, 1.0
    v_ashrrev_i32_e32 v20, 3, v22
    v_mov_b16_e32 v5.l, v16.l
    v_cmp_ne_u32_e64 s2, v64, v26
    v_mov_b16_e32 v16.l, v21.l
    v_fmac_f32_e32 v19, v25, v19
    v_add3_u32 v21, 0, v27, 0x232e0
    ds_store_b16 v24, v4
    ds_store_b32 v21, v6
    v_mul_f32_e32 v22, v23, v19
    s_and_b32 vcc_lo, vcc_lo, s2
    v_sub_nc_u32_e32 v25, v64, v26
    v_subrev_co_ci_u32_e64 v20, null, 0, v20, vcc_lo
    v_fma_f32 v4, -v17, v22, v23
    ds_store_b16 v24, v5 offset:64
    ds_store_b32 v21, v7 offset:128
    ds_store_b16 v24, v15 offset:128
    ds_store_b32 v21, v9 offset:256
    v_add_nc_u32_e32 v20, v20, v68
    s_mov_b32 vcc_lo, s1
    v_fmac_f32_e32 v22, v4, v19
    v_lshlrev_b32_e32 v4, 3, v25
    ds_store_b16 v24, v16 offset:192
    v_lshlrev_b32_e32 v5, 6, v20
    ds_store_b32 v21, v8 offset:384
    v_fma_f32 v15, -v17, v22, v23
    s_wait_dscnt 0x0
    s_mov_b32 s1, exec_lo
    v_add3_u32 v4, 0x24400, v4, v5
    v_div_fmas_f32 v5, v15, v19, v22
    v_lshl_add_u32 v15, v25, 2, s20
    ds_load_b64 v[16:17], v4
    v_div_fixup_f32 v4, v5, 0x43e00000, v18
    v_mad_u32 v18, 0x1400, v20, v15
    v_and_b32_e32 v15, 3, v2
    v_and_b32_e32 v5, 0x7fffff, v4
    v_bfe_u32 v4, v4, 23, 8
    v_ashrrev_i32_e32 v19, 31, v18
    v_cmp_ne_u32_e32 vcc_lo, 0, v5
    v_lshl_add_u64 v[18:19], v[18:19], 1, s[54:55]
    v_add_co_ci_u32_e64 v5, null, 0, v4, vcc_lo

// ==== experts: down (2/2) ====
    v_mad_u32 v4, 0xffffb000, v67, v3
    s_wait_dscnt 0x0
    global_store_b64 v[18:19], v[16:17], off scope:SCOPE_DEV
    global_store_b16 v4, v10, s[6:7] scale_offset scope:SCOPE_DEV
    v_med3_u32 v3, v5, 1, 0xfe
    v_cmpx_eq_u32_e32 0, v15
    s_cbranch_execz .L_15fd4
    v_lshlrev_b32_e32 v5, 23, v3
    v_mov_b16_e32 v16.h, 0
    v_sub_nc_u32_e32 v15, 0x7f000000, v5
    v_ashrrev_i32_e32 v5, 31, v4
    v_mov_b16_e32 v16.l, v16.h
    v_mul_f32_e32 v11, v11, v15
    v_mul_f32_e32 v12, v12, v15
    v_mul_f32_e32 v13, v13, v15
    v_mul_f32_e32 v14, v14, v15
    v_add_nc_u64_e32 v[4:5], s[24:25], v[4:5]
    v_maximumminimum_f32 v11, v11, s104, 0x43e00000
    v_maximumminimum_f32 v12, v12, s104, 0x43e00000
    v_maximumminimum_f32 v13, v13, s104, 0x43e00000
    v_maximumminimum_f32 v14, v14, s104, 0x43e00000
    v_cvt_pk_fp8_f32 v16.l, v11, v12
    v_cvt_pk_fp8_f32 v16.h, v13, v14 op_sel:[0,0,1]
    global_store_b32 v[4:5], v16, off scope:SCOPE_DEV
.L_15fd4:
    s_or_b32 exec_lo, exec_lo, s1
    s_mov_b32 s1, exec_lo
    v_cmpx_eq_u32_e32 0, v64
    s_cbranch_execz .L_15ffc
    v_mad_u32 v4, 0xa0, v67, s50
    global_store_b32 v4, v3, s[26:27] scale_offset scope:SCOPE_DEV
.L_15ffc:
    s_or_b32 exec_lo, exec_lo, s1
    v_fma_f32 v3, v6, v6, 0
    v_lshl_add_u32 v4, v2, 3, 0
    v_fma_mix_f32_bf16 v5, v10, v10, neg(0) op_sel_hi:[1,1,0]
    v_fmac_f32_e32 v3, v7, v7
    v_add_nc_u32_e32 v4, 0x2000, v4
    v_fmac_f32_e32 v3, v9, v9
    v_fmac_f32_e32 v3, v8, v8
    ds_store_2addr_b32 v4, v3, v5 offset1:1
.L_16034:
    s_or_b32 exec_lo, exec_lo, s3
    v_cmp_gt_i32_e64 s2, 5, v66
    v_cmp_eq_u32_e64 s1, 0, v64
    s_wait_dscnt 0x0
    s_add_nc_u64 s[8:9], s[28:29], 0x80000
    s_and_b32 s4, s1, s2
    s_and_saveexec_b32 s3, s4
    s_cbranch_execz .L_16254
    v_lshl_add_u32 v3, v66, 8, 0
    ds_load_b128 v[4:7], v3 offset:8192
    ds_load_b128 v[8:11], v3 offset:8208
    ds_load_b128 v[12:15], v3 offset:8224
    ds_load_b128 v[16:19], v3 offset:8240
    ds_load_b128 v[20:23], v3 offset:8256
    ds_load_b128 v[24:27], v3 offset:8272
    ds_load_b128 v[28:31], v3 offset:8288
    ds_load_b128 v[32:35], v3 offset:8304
    ds_load_b128 v[36:39], v3 offset:8320
    ds_load_b128 v[40:43], v3 offset:8336
    ds_load_b128 v[44:47], v3 offset:8352
    ds_load_b128 v[48:51], v3 offset:8368
    ds_load_b128 v[52:55], v3 offset:8384
    ds_load_b128 v[56:59], v3 offset:8400
    ds_load_b128 v[60:63], v3 offset:8416
    ds_load_b128 v[68:71], v3 offset:8432
    s_wait_dscnt 0xf
    v_pk_add_f32 v[4:5], v[4:5], 0 op_sel_hi:[1,0]
    s_lshl_b32 s4, s50, 8
    v_lshl_add_u32 v3, v66, 5, s4
    v_pk_add_f32 v[4:5], v[6:7], v[4:5]
    v_or_b32_e32 v3, 24, v3
    s_wait_dscnt 0xe
    v_pk_add_f32 v[4:5], v[8:9], v[4:5]
    v_pk_add_f32 v[4:5], v[10:11], v[4:5]
    s_wait_dscnt 0xd
    v_pk_add_f32 v[4:5], v[12:13], v[4:5]
    v_pk_add_f32 v[4:5], v[14:15], v[4:5]
    s_wait_dscnt 0xc
    v_pk_add_f32 v[4:5], v[16:17], v[4:5]
    v_pk_add_f32 v[4:5], v[18:19], v[4:5]
    s_wait_dscnt 0xb
    v_pk_add_f32 v[4:5], v[20:21], v[4:5]
    v_pk_add_f32 v[4:5], v[22:23], v[4:5]
    s_wait_dscnt 0xa
    v_pk_add_f32 v[4:5], v[24:25], v[4:5]
    v_pk_add_f32 v[4:5], v[26:27], v[4:5]
    s_wait_dscnt 0x9
    v_pk_add_f32 v[4:5], v[28:29], v[4:5]
    v_pk_add_f32 v[4:5], v[30:31], v[4:5]
    s_wait_dscnt 0x8
    v_pk_add_f32 v[4:5], v[32:33], v[4:5]
    v_pk_add_f32 v[4:5], v[34:35], v[4:5]
    s_wait_dscnt 0x7
    v_pk_add_f32 v[4:5], v[36:37], v[4:5]
    v_pk_add_f32 v[4:5], v[38:39], v[4:5]
    s_wait_dscnt 0x6
    v_pk_add_f32 v[4:5], v[40:41], v[4:5]
    v_pk_add_f32 v[4:5], v[42:43], v[4:5]
    s_wait_dscnt 0x5
    v_pk_add_f32 v[4:5], v[44:45], v[4:5]
    v_pk_add_f32 v[4:5], v[46:47], v[4:5]
    s_wait_dscnt 0x4
    v_pk_add_f32 v[4:5], v[48:49], v[4:5]
    v_pk_add_f32 v[4:5], v[50:51], v[4:5]
    s_wait_dscnt 0x3
    v_pk_add_f32 v[4:5], v[52:53], v[4:5]
    v_pk_add_f32 v[4:5], v[54:55], v[4:5]
    s_wait_dscnt 0x2
    v_pk_add_f32 v[4:5], v[56:57], v[4:5]
    v_pk_add_f32 v[4:5], v[58:59], v[4:5]
    s_wait_dscnt 0x1
    v_pk_add_f32 v[4:5], v[60:61], v[4:5]
    v_pk_add_f32 v[4:5], v[62:63], v[4:5]
    s_wait_dscnt 0x0
    v_pk_add_f32 v[4:5], v[68:69], v[4:5]
    v_pk_add_f32 v[4:5], v[70:71], v[4:5]
    s_clause 0x1
    global_store_b32 v3, v4, s[8:9] scale_offset scope:SCOPE_DEV
    global_store_b32 v3, v5, s[8:9] offset:4 scale_offset scope:SCOPE_DEV
.L_16254:
    s_or_b32 exec_lo, exec_lo, s3
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_lshl_b32 s3, s46, 12
    s_add_co_i32 s16, s16, 16
    s_and_b32 s3, s3, 0x1000
    s_or_b32 s12, s16, 0x8000000b
    s_or_b32 s40, s3, 0xee000
    s_mov_b32 s3, exec_lo
    s_add_nc_u64 s[10:11], s[28:29], s[40:41]
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 0, v2
    s_cbranch_execz .L_162b0
    v_mov_b32_e32 v5, s12
    v_mov_b32_e32 v4, v195
    v_mov_b32_e32 v3, s50
    global_store_b64 v3, v[4:5], s[10:11] scale_offset scope:SCOPE_SYS
.L_162b0:
    s_or_b32 exec_lo, exec_lo, s3
    s_cmp_gt_i32 s50, 0x9f
    s_cselect_b32 s3, -1, 0
    s_xor_b32 s4, s17, -1
    s_or_b32 s3, s4, s3
    s_and_b32 vcc_lo, exec_lo, s3
    s_cbranch_vccz .L_16d78
.L_162d0:
    s_or_b32 s0, s18, s19
    s_cmp_lt_i32 s42, 0xe0
    s_cselect_b32 s1, -1, 0
    s_and_b32 s0, s1, s0
    s_cmp_lg_u32 s70, 42
    s_cselect_b32 s1, -1, 0
    s_and_b32 s0, s1, s0
    s_and_saveexec_b32 s3, s0
    s_cbranch_execz .L_16440
    v_add_nc_u32_e32 v2, 0x100, v1
    v_min_i32_e32 v6, 0x13f, v1
    s_mov_b32 s47, s41
    s_lshr_b32 s2, s42, 31
    s_mul_u64 s[0:1], s[46:47], 0x268
    v_min_i32_e32 v7, 0x13f, v2
    v_mul_hi_i32 v3, 0x66666667, v6
    s_add_nc_u64 s[0:1], s[0:1], s[36:37]
    s_add_co_i32 s2, s42, s2
    s_load_b64 s[4:5], s[0:1], 0x3b8 nv
    v_mul_hi_i32 v4, 0x66666667, v7
    s_ashr_i32 s6, s2, 1
    s_and_b32 s2, s2, -2
    v_cmp_gt_i32_e64 s0, 0, v2
    v_lshrrev_b32_e32 v5, 31, v3
    v_ashrrev_i32_e32 v3, 3, v3
    s_cmp_lg_u32 s42, s2
    v_cmp_gt_i32_e32 vcc_lo, 0, v1
    v_lshrrev_b32_e32 v8, 31, v4
    v_ashrrev_i32_e32 v4, 3, v4
    v_add_nc_u32_e32 v9, v3, v5
    s_cselect_b32 s1, -1, 0
    s_cmp_lt_i32 s42, 0
    v_add_nc_u32_e32 v8, v4, v8
    v_mul_lo_u32 v10, v9, 20
    s_cselect_b32 s7, -1, 0
    s_and_b32 s1, s7, s1
    v_mul_lo_u32 v11, v8, 20
    s_sub_co_ci_u32 s1, s6, 0
    s_sub_co_i32 s2, s42, s2
    s_lshl_b32 s6, s1, 4
    v_sub_nc_u32_e32 v2, v6, v10
    s_mul_i32 s8, s2, 0xa00
    s_ashr_i32 s7, s6, 31
    v_cmp_ne_u32_e64 s1, v6, v10
    v_sub_nc_u32_e32 v4, v7, v11
    v_ashrrev_i32_e32 v3, 31, v2
    s_ashr_i32 s9, s8, 31
    s_mul_u64 s[6:7], s[6:7], 0x1400
    v_cmp_ne_u32_e64 s2, v7, v11
    v_ashrrev_i32_e32 v5, 31, v4
    v_lshlrev_b64_e32 v[2:3], 7, v[2:3]
    s_add_nc_u64 s[6:7], s[6:7], s[8:9]
    s_and_b32 vcc_lo, vcc_lo, s1
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[4:5], s[6:7], s[4:5]
    v_lshlrev_b64_e32 v[4:5], 7, v[4:5]
    v_subrev_co_ci_u32_e64 v6, null, 0, v9, vcc_lo
    v_add_nc_u64_e32 v[2:3], s[4:5], v[2:3]
    s_and_b32 vcc_lo, s0, s2
    v_add_nc_u64_e32 v[4:5], s[4:5], v[4:5]
    v_subrev_co_ci_u32_e64 v7, null, 0, v8, vcc_lo
    v_mad_nc_i64_i32 v[2:3], 0x1400, v6, v[2:3]
    v_mad_nc_i64_i32 v[4:5], 0x1400, v7, v[4:5]
    global_prefetch_b8 v[2:3], off
    global_prefetch_b8 v[4:5], off
.L_16440:
    s_or_b32 exec_lo, exec_lo, s3
    s_cmp_lt_i32 s42, 0x50
    s_cselect_b32 s0, -1, 0
    s_and_b32 s1, s0, s19
    s_and_saveexec_b32 s0, s1
    s_cbranch_execz .L_1648c
    v_min_i32_e32 v2, 0, v1
    s_load_b64 s[2:3], s[48:49], 0x468 nv
    s_ashr_i32 s43, s42, 31
    v_ashrrev_i32_e32 v3, 31, v2
    v_add_nc_u64_e32 v[2:3], s[42:43], v[2:3]
    v_lshlrev_b64_e32 v[2:3], 7, v[2:3]
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    global_prefetch_b8 v[2:3], off
.L_1648c:
    s_or_b32 exec_lo, exec_lo, s0
    s_and_b32 s0, s17, exec_lo
    s_cselect_b32 s0, 1, 0
    s_cmp_lg_u32 s0, 1
    s_cbranch_scc1 .L_012bc
    s_wait_storecnt 0x0
    s_wait_storecnt 0x0
    s_wait_loadcnt_dscnt 0x0
    s_barrier_signal 2
    s_mov_b32 s2, exec_lo
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 0, v1
    s_cbranch_execz .L_012a8
    s_mov_b32 s1, exec_lo
    s_mov_b32 s0, exec_lo
    v_mbcnt_lo_u32_b32 v1, s1, 0
    v_cmpx_eq_u32_e32 0, v1
    s_cbranch_execz .L_164ec
    s_bcnt1_i32_b32 s1, s1
    v_mov_b32_e32 v1, s1
    global_atomic_add_u32 v195, v1, s[44:45] offset:28 scope:SCOPE_DEV
.L_164ec:
    s_or_b32 exec_lo, exec_lo, s0
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    global_load_b32 v1, v195, s[44:45] offset:28 scope:SCOPE_DEV
    s_wait_loadcnt 0x0
    v_cmp_lt_i32_e32 vcc_lo, 0xff, v1
    s_cbranch_vccnz .L_01298
    s_mov_b64 s[0:1], 0
.L_16520:
    s_sleep 1
    global_load_b32 v1, v195, s[44:45] offset:28 scope:SCOPE_DEV
    v_cmp_gt_u64_e64 s3, 0x8f0d17f, s[0:1]
    s_add_nc_u64 s[0:1], s[0:1], 1
    s_wait_loadcnt 0x0
    v_cmp_gt_i32_e32 vcc_lo, 0x100, v1
    s_and_b32 s3, s3, vcc_lo
    s_and_b32 vcc_lo, exec_lo, s3
    s_cbranch_vccnz .L_16520
    s_branch .L_01298

// ==== tail: experts: down ====
.L_1655c:
    v_mov_b32_e32 v1, v0
    v_ashrrev_i32_e32 v2, 31, v1
    s_load_b64 s[0:1], s[36:37], 0x88 nv
    s_lshl_b32 s2, s70, 12
    s_and_b32 s2, s2, 0x1000
    v_lshrrev_b32_e32 v2, 27, v2
    s_or_b32 s40, s2, 0xe6000
    v_add_nc_u32_e32 v2, v1, v2
    v_and_b32_e32 v2, 0xffffffe0, v2
    v_sub_nc_u32_e32 v2, v1, v2
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[4:5], s[0:1], s[40:41]
    v_readlane_b32 s1, v255, 14
    s_lshl_b32 s0, s70, 4
    v_add_nc_u32_e32 v194, 32, v2
    v_add_nc_u32_e32 v14, 64, v2
    v_add_nc_u32_e32 v4, 0x60, v2
    global_load_b64 v[6:7], v2, s[4:5] scale_offset scope:SCOPE_SYS
    global_load_b64 v[8:9], v194, s[4:5] scale_offset scope:SCOPE_SYS
    s_wait_loadcnt 0x0
    v_add_nc_u32_e32 v8, 0x80, v2
    global_load_b64 v[10:11], v14, s[4:5] scale_offset scope:SCOPE_SYS
    global_load_b64 v[16:17], v4, s[4:5] scale_offset scope:SCOPE_SYS
    v_add_nc_u32_e32 v12, 0xa0, v2
    s_wait_loadcnt 0x0
    v_add_nc_u32_e32 v16, 0xc0, v2
    global_load_b64 v[18:19], v8, s[4:5] scale_offset scope:SCOPE_SYS
    s_wait_loadcnt 0x0
    v_add_nc_u32_e32 v18, 0xe0, v2
    s_or_b32 s3, s0, s1
    global_load_b64 v[20:21], v12, s[4:5] scale_offset scope:SCOPE_SYS
    global_load_b64 v[22:23], v16, s[4:5] scale_offset scope:SCOPE_SYS
    global_load_b64 v[24:25], v18, s[4:5] scale_offset scope:SCOPE_SYS
    v_cmp_ne_u32_e32 vcc_lo, s3, v7
    v_cmp_ne_u32_e64 s0, s3, v9
    v_cmp_ne_u32_e64 s1, s3, v11
    v_cmp_ne_u32_e64 s2, s3, v17
    s_or_b32 s0, vcc_lo, s0
    v_cmp_ne_u32_e32 vcc_lo, s3, v19
    s_or_b32 s1, s0, s1
    s_wait_loadcnt 0x2
    v_cmp_ne_u32_e64 s0, s3, v21
    s_or_b32 s2, s1, s2
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e64 s1, s3, v23
    s_or_b32 s2, s2, vcc_lo
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s3, v25
    s_or_b32 s0, s2, s0
    s_or_b32 s0, s0, s1
    s_or_b32 s0, s0, vcc_lo
    s_and_saveexec_b32 s6, s0
    s_cbranch_execz .L_1680c
    v_ashrrev_i32_e32 v3, 31, v2
    v_mov_b32_e32 v15, v195
    v_mov_b32_e32 v5, v195
    v_mov_b32_e32 v9, v195
    v_mov_b32_e32 v13, v195
    v_mov_b32_e32 v17, v195
    v_mov_b32_e32 v19, v195
    v_lshl_add_u64 v[6:7], v[194:195], 3, s[4:5]
    v_lshl_add_u64 v[10:11], v[2:3], 3, s[4:5]
    v_lshl_add_u64 v[14:15], v[14:15], 3, s[4:5]
    v_lshl_add_u64 v[4:5], v[4:5], 3, s[4:5]
    v_lshl_add_u64 v[8:9], v[8:9], 3, s[4:5]
    v_lshl_add_u64 v[12:13], v[12:13], 3, s[4:5]
    v_lshl_add_u64 v[16:17], v[16:17], 3, s[4:5]
    v_lshl_add_u64 v[18:19], v[18:19], 3, s[4:5]
    s_mov_b32 s5, 0
    s_mov_b32 s4, 0
.L_16710:
    s_sleep 1
    global_load_b64 v[20:21], v[10:11], off scope:SCOPE_SYS
    global_load_b64 v[22:23], v[6:7], off scope:SCOPE_SYS
    global_load_b64 v[24:25], v[14:15], off scope:SCOPE_SYS
    global_load_b64 v[26:27], v[4:5], off scope:SCOPE_SYS
    global_load_b64 v[28:29], v[8:9], off scope:SCOPE_SYS
    global_load_b64 v[30:31], v[12:13], off scope:SCOPE_SYS
    global_load_b64 v[32:33], v[16:17], off scope:SCOPE_SYS
    global_load_b64 v[34:35], v[18:19], off scope:SCOPE_SYS
    s_wait_loadcnt 0x7
    v_cmp_eq_u32_e32 vcc_lo, s3, v21
    s_wait_loadcnt 0x6
    v_cmp_eq_u32_e64 s0, s3, v23
    s_wait_loadcnt 0x5
    v_cmp_eq_u32_e64 s1, s3, v25
    s_wait_loadcnt 0x4
    v_cmp_eq_u32_e64 s2, s3, v27
    s_and_b32 s0, vcc_lo, s0
    s_wait_loadcnt 0x3
    v_cmp_eq_u32_e32 vcc_lo, s3, v29
    s_and_b32 s1, s0, s1
    s_wait_loadcnt 0x2
    v_cmp_eq_u32_e64 s0, s3, v31
    s_and_b32 s2, s1, s2
    s_wait_loadcnt 0x1
    v_cmp_eq_u32_e64 s1, s3, v33
    s_and_b32 s2, s2, vcc_lo
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s3, v35
    s_and_b32 s0, s2, s0
    s_and_b32 s0, s0, s1
    s_add_co_i32 s1, s5, 1
    s_and_b32 s0, s0, vcc_lo
    s_cmp_gt_u32 s5, 0x1fffffe
    s_mov_b32 s5, s1
    s_cselect_b32 s2, -1, 0
    s_or_b32 s0, s0, s2
    s_and_b32 s0, exec_lo, s0
    s_or_b32 s4, s0, s4
    s_and_not1_b32 exec_lo, exec_lo, s4
    s_cbranch_execnz .L_16710
.L_1680c:
    s_or_b32 exec_lo, exec_lo, s6
    s_mov_b32 s0, exec_lo
    v_cmpx_eq_u32_e32 0, v2
    v_mov_b32_e32 v1, s3
    ds_store_b32 v212, v1
    s_or_b32 exec_lo, exec_lo, s0
    s_branch .L_0133c
.L_1682c:
    v_readlane_b32 s8, v255, 4
    v_readlane_b32 s9, v255, 5
    v_mov_b32_e32 v2, v0
    v_ashrrev_i32_e32 v3, 31, v2
    s_load_b64 s[8:9], s[8:9], 0x0 nv
    s_wait_dscnt 0x0
    s_wait_kmcnt 0x0
    global_load_b64 v[4:5], v195, s[8:9] offset:131032
    s_wait_loadcnt 0x0
    v_readfirstlane_b32 s8, v4
    v_readfirstlane_b32 s9, v5
    v_cmp_lt_i64_e32 vcc_lo, s[6:7], v[4:5]
    s_sub_nc_u64 s[8:9], s[8:9], s[6:7]
    s_ashr_i32 s10, s9, 31
    v_cmp_gt_i64_e64 s5, 0x80000, s[8:9]
    s_lshr_b32 s40, s10, 25
    s_mov_b64 s[10:11], 0xffffffffffffff80
    s_add_nc_u64 s[12:13], s[8:9], s[40:41]
    s_and_b64 s[10:11], s[12:13], s[10:11]
    s_and_b32 vcc_lo, vcc_lo, s5
    s_ashr_i64 s[12:13], s[12:13], 7
    s_cmp_lg_u64 s[8:9], s[10:11]
    s_cselect_b32 s5, -1, 0
    s_cmp_lt_i32 s9, 0
    s_cselect_b32 s8, -1, 0
    s_and_b32 s5, s8, s5
    s_and_b32 s5, s5, exec_lo
    s_cselect_b64 s[8:9], 1, 0
    s_mov_b32 s5, exec_lo
    s_sub_nc_u64 s[8:9], s[12:13], s[8:9]
    v_min_i64 v[4:5], 0x300, s[8:9]
    v_cndmask_b32_e32 v5, 0, v5, vcc_lo
    v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    v_cmpx_gt_i64_e32 v[4:5], v[2:3]
    s_cbranch_execz .L_168f8
    v_lshlrev_b64_e32 v[6:7], 7, v[2:3]
    v_add_nc_u64_e32 v[6:7], s[6:7], v[6:7]
    global_prefetch_b8 v[6:7], off
.L_168f8:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u64_e32 v[6:7], 0x100, v[2:3]
    s_mov_b32 s5, exec_lo
    v_cmpx_lt_i64_e32 v[6:7], v[4:5]
    s_cbranch_execz .L_16924
    v_lshlrev_b64_e32 v[6:7], 7, v[6:7]
    v_add_nc_u64_e32 v[6:7], s[6:7], v[6:7]
    global_prefetch_b8 v[6:7], off
.L_16924:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u64_e32 v[2:3], 0x200, v[2:3]
    s_mov_b32 s5, exec_lo
    v_cmpx_lt_i64_e32 v[2:3], v[4:5]
    s_cbranch_execz .L_16950
    v_lshlrev_b64_e32 v[2:3], 7, v[2:3]
    v_add_nc_u64_e32 v[2:3], s[6:7], v[2:3]
    global_prefetch_b8 v[2:3], off
.L_16950:
    s_or_b32 exec_lo, exec_lo, s5
    s_branch .L_072e0

// ==== tail: sum over the ranks behind the experts and seam ====
.L_16958:
    s_load_b64 s[4:5], s[36:37], 0x260 nv
    s_bfe_i32 s2, s2, 0x10009
    v_ashrrev_i32_e32 v4, 31, v67
    s_mov_b32 s3, s2
    s_or_b32 s7, s16, 0x80000003
    s_and_b64 s[2:3], s[2:3], 0x258000
    v_ashrrev_i32_e32 v9, 31, v24
    v_lshrrev_b32_e32 v4, 29, v4
    v_ashrrev_i32_e32 v25, 31, v24
    v_lshrrev_b32_e32 v9, 28, v9
    v_add_nc_u32_e32 v5, v67, v4
    v_add_nc_u32_e32 v9, v24, v9
    v_and_b32_e32 v6, -8, v5
    v_ashrrev_i32_e32 v5, 3, v5
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[2:3], s[2:3], s[4:5]
    s_clause 0x4
    global_load_u16 v38, v3, s[2:3] scale_offset
    global_load_u16 v39, v3, s[2:3] offset:10240 scale_offset
    global_load_u16 v40, v3, s[2:3] offset:20480 scale_offset
    global_load_u16 v41, v3, s[2:3] offset:30720 scale_offset
    global_load_u16 v36, v3, s[2:3] offset:40960 scale_offset
    s_mul_hi_i32 s2, s50, 0x66666667
    v_sub_nc_u32_e32 v37, v67, v6
    s_lshr_b32 s3, s2, 31
    s_ashr_i32 s2, s2, 4
    s_add_co_i32 s2, s2, s3
    s_mul_i32 s3, s74, 0x500000
    s_mul_i32 s4, s2, 40
    s_or_b32 s40, s3, 0x6e000
    s_cmp_lg_u32 s50, s4
    v_bfe_i32 v4, v37, 0, 8
    s_cselect_b32 s3, -1, 0
    s_cmp_lt_i32 s50, 0
    s_cselect_b32 s4, -1, 0
    v_lshrrev_b16 v4.l, 13, v4.l
    s_and_b32 s3, s4, s3
    s_sub_co_ci_u32 s4, s2, 0
    v_mad_u32 v7, 0xfffffb00, s4, v24
    v_and_b16 v4.l, v4.l, 3
.if RANK == 0
    s_cmp_lg_u32 s4, 0
.endif
.if RANK == 1
    s_cmp_lg_u32 s4, 1
.endif
.if RANK == 2
    s_cmp_lg_u32 s4, 2
.endif
.if RANK == 3
    s_cmp_lg_u32 s4, 3
.endif
    s_mul_i32 s4, s4, 0xa000
    s_cselect_b32 s2, -1, 0
    v_add_nc_u16 v4.l, v37.l, v4.l
    v_ashrrev_i32_e32 v8, 31, v7
    v_cmp_gt_i32_e64 s3, 0, v7
    v_bfe_i32 v4, v4, 0, 8
    v_lshrrev_b32_e32 v8, 28, v8
    v_ashrrev_i16 v4.l, 2, v4.l
    v_add_nc_u32_e32 v8, v7, v8
    v_bfe_i32 v4, v4, 0, 16
    v_and_b32_e32 v10, -16, v8
    v_cmp_ne_u32_e32 vcc_lo, v7, v10
    v_ashrrev_i32_e32 v7, 4, v8
    v_and_b32_e32 v8, 0x7ffffff0, v9
    s_and_b32 vcc_lo, s3, vcc_lo
    v_cmp_gt_i32_e64 s3, 0, v66
    v_subrev_co_ci_u32_e64 v7, null, 0, v7, vcc_lo
    v_cmp_ne_u32_e32 vcc_lo, v67, v6
    v_sub_nc_u32_e32 v6, v24, v8
    v_lshlrev_b32_e32 v8, 2, v4
    s_and_b32 vcc_lo, s3, vcc_lo
    v_lshlrev_b32_e32 v6, 1, v6
    v_subrev_co_ci_u32_e64 v5, null, 0, v5, vcc_lo
    v_cmp_ne_u32_e32 vcc_lo, v37, v8
    v_cmp_gt_i32_e64 s3, 0, v37
    v_add3_u32 v4, v6, s4, v4
    v_mad_u32 v5, 0x190, v5, v7
    s_add_nc_u64 s[4:5], s[56:57], s[40:41]
    s_load_b64 s[56:57], s[48:49], 0x5e0 nv
    s_and_b32 vcc_lo, s3, vcc_lo
    v_subrev_co_ci_u32_e64 v4, null, 0, v4, vcc_lo
    v_lshl_add_u32 v4, v5, 5, v4
    v_ashrrev_i32_e32 v5, 31, v4
    v_lshl_add_u64 v[26:27], v[4:5], 4, s[4:5]
    global_load_b128 v[12:15], v[26:27], off scope:SCOPE_SYS
    v_add_nc_u64_e32 v[28:29], 0xa000, v[26:27]
    global_load_b128 v[8:11], v[28:29], off scope:SCOPE_SYS
    v_add_nc_u64_e32 v[30:31], 0x14000, v[26:27]
    global_load_b128 v[20:23], v[30:31], off scope:SCOPE_SYS
    v_add_nc_u64_e32 v[32:33], 0x1e000, v[26:27]
    global_load_b128 v[16:19], v[32:33], off scope:SCOPE_SYS
    v_add_nc_u64_e32 v[34:35], 0x28000, v[26:27]
    global_load_b128 v[4:7], v[34:35], off scope:SCOPE_SYS
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s7, v13
    v_cmp_ne_u32_e64 s4, s7, v15
    v_cmp_ne_u32_e64 s5, s7, v9
    v_cmp_ne_u32_e64 s6, s7, v11
    s_or_b32 s21, vcc_lo, s4
    v_cmp_ne_u32_e32 vcc_lo, s7, v21
    v_cmp_ne_u32_e64 s4, s7, v23

// ==== tail: experts: list of the chosen experts ====
    s_or_b32 s5, s5, s6
    s_or_b32 s21, s21, s5
    v_cmp_ne_u32_e64 s5, s7, v17
    v_cmp_ne_u32_e64 s6, s7, v19
    s_or_b32 s22, vcc_lo, s4
    v_cmp_ne_u32_e32 vcc_lo, s7, v5
    v_cmp_ne_u32_e64 s4, s7, v7
    s_or_b32 s21, s21, s22
    s_or_b32 s5, s5, s6
    s_or_b32 s5, s21, s5
    s_or_b32 s4, vcc_lo, s4
    s_or_b32 s4, s5, s4
    s_and_b32 s5, s2, s4
    s_mov_b32 s4, 0
    s_and_saveexec_b32 s21, s5
    s_cbranch_execz .L_174bc
.if RANK == 0
    s_add_nc_u64 s[58:59], s[8:9], 0x1800000
.endif
.if RANK == 1
    s_add_nc_u64 s[58:59], s[10:11], 0x1800000
.endif
.if RANK == 2
    s_add_nc_u64 s[58:59], s[12:13], 0x1800000
.endif
.if RANK == 3
    s_add_nc_u64 s[58:59], s[14:15], 0x1800000
.endif
    s_mov_b64 s[76:77], 0
    s_mov_b64 s[74:75], 1
    s_mov_b32 s22, 0
    s_mov_b64 s[78:79], 0
.L_16c14:
    s_and_b64 s[4:5], s[74:75], 0xff
    s_sleep 0
    s_wait_kmcnt 0x0
    s_or_b64 s[80:81], s[4:5], s[78:79]
    s_cbranch_scc0 .L_16d3c
    s_cmp_lg_u64 s[4:5], 0
    s_cbranch_scc0 .L_16d48
.L_16c34:
    v_cmp_gt_i64_e64 s4, 0x3e9, s[74:75]
    s_mov_b32 s35, -1
    s_and_b32 vcc_lo, exec_lo, s4
    s_cbranch_vccz .L_16d58
.L_16c4c:
    global_load_b128 v[12:15], v[26:27], off scope:SCOPE_SYS
    global_load_b128 v[8:11], v[28:29], off scope:SCOPE_SYS
    global_load_b128 v[20:23], v[30:31], off scope:SCOPE_SYS
    global_load_b128 v[16:19], v[32:33], off scope:SCOPE_SYS
    global_load_b128 v[4:7], v[34:35], off scope:SCOPE_SYS
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s7, v13
    v_cmp_ne_u32_e64 s4, s7, v15
    v_cmp_ne_u32_e64 s5, s7, v9
    v_cmp_ne_u32_e64 s6, s7, v11
    s_or_b32 s40, vcc_lo, s4
    v_cmp_ne_u32_e32 vcc_lo, s7, v21
    v_cmp_ne_u32_e64 s4, s7, v23
    s_or_b32 s5, s5, s6
    s_or_b32 s40, s40, s5
    v_cmp_ne_u32_e64 s5, s7, v17
    v_cmp_ne_u32_e64 s6, s7, v19
    s_or_b32 s43, vcc_lo, s4
    v_cmp_ne_u32_e32 vcc_lo, s7, v5
    v_cmp_ne_u32_e64 s4, s7, v7
    s_or_b32 s40, s40, s43
    s_or_b32 s5, s5, s6
    v_cmp_gt_i64_e64 s6, 0x77359400, s[76:77]
    s_or_b32 s5, s40, s5
    s_or_b32 s4, vcc_lo, s4
    s_add_nc_u64 s[74:75], s[74:75], 1
    s_or_b32 s4, s5, s4
    s_and_b32 s5, s6, s4
    s_and_b32 s5, s35, s5
    s_xor_b32 s5, s5, -1
    s_and_b32 s5, exec_lo, s5
    s_or_b32 s22, s5, s22
    s_and_not1_b32 s5, s34, exec_lo
    s_and_b32 s6, s35, exec_lo
    s_and_not1_b32 s23, s23, exec_lo
    s_and_b32 s4, s4, exec_lo
    s_or_b32 s34, s5, s6
    s_or_b32 s23, s23, s4
    s_and_not1_b32 exec_lo, exec_lo, s22
    s_cbranch_execnz .L_16c14
    s_branch .L_174b0
.L_16d3c:
    s_sendmsg_rtn_b64 s[78:79], sendmsg(MSG_RTN_GET_REALTIME)
    s_cmp_lg_u64 s[4:5], 0
    s_cbranch_scc1 .L_16c34
.L_16d48:
    s_sendmsg_rtn_b64 s[4:5], sendmsg(MSG_RTN_GET_REALTIME)
    s_wait_kmcnt 0x0
    s_sub_nc_u64 s[76:77], s[4:5], s[78:79]
    s_branch .L_16c34
.L_16d58:
    global_load_b32 v4, v195, s[58:59] scope:SCOPE_SYS
    s_wait_loadcnt 0x0
    v_readfirstlane_b32 s4, v4
    s_cmp_eq_u32 s4, 0
    s_cselect_b32 s35, -1, 0
    s_branch .L_16c4c
.L_16d78:
    s_mov_b32 s13, exec_lo
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    v_cmpx_eq_u32_e32 0, v66
    s_cbranch_execz .L_16f58
    v_add_nc_u32_e32 v194, 32, v64
    v_add_nc_u32_e32 v8, 64, v64
    v_add_nc_u32_e32 v10, 0x60, v64
    v_add_nc_u32_e32 v12, 0x80, v64
    global_load_b64 v[4:5], v64, s[10:11] scale_offset scope:SCOPE_SYS
    global_load_b64 v[6:7], v194, s[10:11] scale_offset scope:SCOPE_SYS
    global_load_b64 v[14:15], v8, s[10:11] scale_offset scope:SCOPE_SYS
    global_load_b64 v[16:17], v10, s[10:11] scale_offset scope:SCOPE_SYS
    global_load_b64 v[18:19], v12, s[10:11] scale_offset scope:SCOPE_SYS
    s_wait_loadcnt 0x4
    v_cmp_ne_u32_e32 vcc_lo, s12, v5
    s_wait_loadcnt 0x3
    v_cmp_ne_u32_e64 s3, s12, v7
    s_wait_loadcnt 0x2
    v_cmp_ne_u32_e64 s4, s12, v15
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e64 s5, s12, v17
    s_or_b32 s3, vcc_lo, s3
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s12, v19
    s_or_b32 s3, s3, s4
    s_or_b32 s3, s3, s5
    s_or_b32 s3, s3, vcc_lo
    s_and_b32 exec_lo, exec_lo, s3
    s_cbranch_execz .L_16f58
    v_ashrrev_i32_e32 v65, 31, v64
    v_mov_b32_e32 v9, v195
    v_mov_b32_e32 v11, v195
    v_mov_b32_e32 v13, v195
    v_lshl_add_u64 v[4:5], v[194:195], 3, s[10:11]
    v_lshl_add_u64 v[6:7], v[64:65], 3, s[10:11]
    v_lshl_add_u64 v[8:9], v[8:9], 3, s[10:11]
    v_lshl_add_u64 v[10:11], v[10:11], 3, s[10:11]
    v_lshl_add_u64 v[12:13], v[12:13], 3, s[10:11]
    s_mov_b64 s[10:11], 0
    s_mov_b32 s14, 0
.L_16e84:
    v_cmp_gt_u64_e64 s3, 0x1388, s[10:11]
    s_sleep 1
    s_and_b32 vcc_lo, exec_lo, s3
    s_cbranch_vccz .L_16f44
.L_16e9c:
    global_load_b64 v[14:15], v[6:7], off scope:SCOPE_SYS
    global_load_b64 v[16:17], v[4:5], off scope:SCOPE_SYS
    global_load_b64 v[18:19], v[8:9], off scope:SCOPE_SYS
    global_load_b64 v[20:21], v[10:11], off scope:SCOPE_SYS
    global_load_b64 v[22:23], v[12:13], off scope:SCOPE_SYS
    s_wait_loadcnt 0x4
    v_cmp_eq_u32_e32 vcc_lo, s12, v15
    s_wait_loadcnt 0x3
    v_cmp_eq_u32_e64 s3, s12, v17
    s_wait_loadcnt 0x2
    v_cmp_eq_u32_e64 s4, s12, v19
    s_wait_loadcnt 0x1
    v_cmp_eq_u32_e64 s5, s12, v21
    s_and_b32 s3, vcc_lo, s3
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s12, v23
    s_and_b32 s3, s3, s4
    v_cmp_lt_u64_e64 s4, 0x16e35e, s[10:11]
    s_and_b32 s3, s3, s5
    s_add_nc_u64 s[10:11], s[10:11], 1
    s_and_b32 s3, s3, vcc_lo
    s_or_b32 s3, s4, s3
    s_and_b32 s3, exec_lo, s3
    s_or_b32 s14, s3, s14
    s_and_not1_b32 exec_lo, exec_lo, s14
    s_cbranch_execnz .L_16e84
    s_branch .L_16f58
.L_16f44:
    s_sleep 0x7f
    s_sleep 0x7f
    s_sleep 0x7f
    s_sleep 0x7f
    s_branch .L_16e9c
.L_16f58:
    s_or_b32 exec_lo, exec_lo, s13
    s_wait_storecnt_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s3, s2
    s_cbranch_execz .L_17070
    v_lshlrev_b32_e32 v3, 8, v64
    v_lshlrev_b32_e32 v4, 3, v64
    v_lshl_add_u32 v3, v67, 5, v3
    v_add_lshl_u32 v4, v4, v67, 5
    v_or_b32_e32 v3, 25, v3
    v_add_nc_u32_e32 v5, 0x2019, v4
    v_add_nc_u32_e32 v6, 0x4019, v4

// ==== tail: experts: gate/up ====
    v_add_nc_u32_e32 v7, 0x6019, v4
    v_add_nc_u32_e32 v4, 0x8019, v4
    global_load_b32 v3, v3, s[8:9] scale_offset
    global_load_b32 v5, v5, s[8:9] scale_offset
    global_load_b32 v6, v6, s[8:9] scale_offset
    global_load_b32 v7, v7, s[8:9] scale_offset
    global_load_b32 v4, v4, s[8:9] scale_offset
    s_wait_loadcnt 0x4
    v_add_f32_e32 v3, 0, v3
    s_wait_loadcnt 0x3
    v_add_f32_e32 v3, v5, v3
    s_wait_loadcnt 0x2
    v_add_f32_e32 v3, v6, v3
    s_wait_loadcnt 0x1
    v_add_f32_e32 v3, v7, v3
    s_wait_loadcnt 0x0
    v_add_f32_e32 v3, v4, v3
    v_permlanex16_b32 v4, v3, vcc_hi, 0xfedcba98
    v_add_f32_e32 v3, v3, v4
    v_add_f32_dpp v3, v3, v3 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v3, v3, v3 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v3, v3, v3 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v4, v3 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    s_and_b32 exec_lo, exec_lo, s1
    s_cbranch_execz .L_17070
    v_add_f32_e32 v3, v3, v4
    v_lshl_add_u32 v4, v66, 2, 0
    v_mul_f32_e32 v3, 0x394ccccd, v3
    v_add_f32_e32 v3, 0x1e3ce508, v3
    v_rsq_f32_e32 v3, v3
    ds_store_b32 v4, v3 offset:10240
.L_17070:
    s_or_b32 exec_lo, exec_lo, s3
    v_nop
    v_min_i32_e32 v3, 19, v2
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_ashrrev_i32_e32 v4, 31, v3
    v_lshrrev_b32_e32 v4, 30, v4
    v_add_nc_u32_e32 v4, v3, v4
    s_barrier_wait 1
    v_and_b32_e32 v5, -4, v4
    v_ashrrev_i32_e32 v4, 2, v4
    v_cmp_ne_u32_e32 vcc_lo, v3, v5
    v_sub_nc_u32_e32 v16, v3, v5
    s_and_b32 s0, s0, vcc_lo
    v_lshl_add_u32 v8, v16, 3, s20
    v_cndmask_b32_e64 v3, 0, 1, s0
    s_mov_b32 s0, exec_lo
    v_ashrrev_i32_e32 v9, 31, v8
    v_sub_nc_u32_e32 v3, v4, v3
    v_mad_u32 v4, 0x1400, v3, v8
    v_lshl_add_u64 v[8:9], v[8:9], 1, s[52:53]
    v_lshl_add_u32 v17, v3, 2, 0
    ds_load_b32 v18, v17 offset:10240
    v_ashrrev_i32_e32 v5, 31, v4
    v_lshlrev_b64_e32 v[6:7], 1, v[4:5]
    v_add_nc_u64_e32 v[12:13], s[6:7], v[6:7]
    global_load_b128 v[8:11], v[8:9], off
    global_load_b128 v[12:15], v[12:13], off
    s_wait_loadcnt 0x1
    v_and_b32_e32 v21, 0xffff0000, v8
    v_lshlrev_b32_e32 v20, 16, v8
    v_and_b32_e32 v23, 0xffff0000, v9
    v_lshlrev_b32_e32 v22, 16, v9
    s_wait_loadcnt 0x0
    v_and_b32_e32 v9, 0xffff0000, v12
    v_lshlrev_b32_e32 v8, 16, v12
    v_and_b32_e32 v27, 0xffff0000, v13
    v_lshlrev_b32_e32 v26, 16, v13
    v_and_b32_e32 v13, 0xffff0000, v14
    v_lshlrev_b32_e32 v12, 16, v14
    s_wait_dscnt 0x0
    v_pk_mul_f32 v[8:9], v[18:19], v[8:9] op_sel_hi:[0,1]
    v_and_b32_e32 v25, 0xffff0000, v10
    v_pk_mul_f32 v[26:27], v[18:19], v[26:27] op_sel_hi:[0,1]
    v_lshlrev_b32_e32 v24, 16, v10
    v_pk_mul_f32 v[12:13], v[18:19], v[12:13] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[8:9], v[20:21]
    v_and_b32_e32 v21, 0xffff0000, v15
    v_lshlrev_b32_e32 v20, 16, v15
    v_pk_mul_f32 v[14:15], v[26:27], v[22:23]
    v_and_b32_e32 v29, 0xffff0000, v11
    v_cvt_pk_bf16_f32 v8, v8, v9
    v_lshlrev_b32_e32 v28, 16, v11
    v_pk_mul_f32 v[10:11], v[18:19], v[20:21] op_sel_hi:[0,1]
    v_pk_mul_f32 v[18:19], v[12:13], v[24:25]
    v_cvt_pk_bf16_f32 v9, v14, v15
    v_lshlrev_b32_e32 v17, 16, v8
    v_and_b32_e32 v13, 0xffff0000, v8
    v_pk_mul_f32 v[14:15], v[10:11], v[28:29]
    v_cvt_pk_bf16_f32 v10, v18, v19
    v_lshlrev_b32_e32 v18, 16, v9
    v_and_b32_e32 v12, 0xffff0000, v9
    v_maximum3_f32 v20, |v17|, 0, |v13|
    v_cvt_pk_bf16_f32 v11, v14, v15
    v_lshlrev_b32_e32 v19, 16, v10
    v_and_b32_e32 v15, 0xffff0000, v10
    v_maximum3_f32 v21, v20, |v18|, |v12|
    v_lshlrev_b32_e32 v20, 16, v11
    v_and_b32_e32 v14, 0xffff0000, v11
    v_maximum3_f32 v21, v21, |v19|, |v15|
    v_maximum3_f32 v21, v21, |v20|, |v14|
    v_maximum_f32_e64_dpp v21, v21, v21 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v22, v21 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_cmpx_gt_i32_e32 20, v2
    s_cbranch_execz .L_173f4
    v_maximum3_f32 v2, v21, v22, 0x2edbe6ff
    v_add_nc_u64_e32 v[6:7], s[72:73], v[6:7]
    s_add_nc_u64 s[2:3], s[72:73], 0x28000
    v_add_nc_u64_e32 v[4:5], s[2:3], v[4:5]
    v_div_scale_f32 v21, null, 0x43e00000, 0x43e00000, v2
    v_div_scale_f32 v24, vcc_lo, v2, 0x43e00000, v2
    v_rcp_f32_e32 v22, v21
    v_nop
    v_fma_f32 v23, -v21, v22, 1.0
    v_fmac_f32_e32 v22, v23, v22
    v_mul_f32_e32 v23, v24, v22
    v_fma_f32 v25, -v21, v23, v24
    v_fmac_f32_e32 v23, v25, v22
    v_fma_f32 v21, -v21, v23, v24
    v_div_fmas_f32 v21, v21, v22, v23
    v_mov_b16_e32 v22.h, 0
    v_div_fixup_f32 v2, v21, 0x43e00000, v2
    v_mov_b16_e32 v23.l, v22.h
    v_mov_b16_e32 v23.h, v22.h
    v_mov_b16_e32 v22.l, v22.h
    v_and_b32_e32 v21, 0x7fffff, v2
    v_bfe_u32 v2, v2, 23, 8
    v_cmp_ne_u32_e32 vcc_lo, 0, v21
    v_add_co_ci_u32_e64 v2, null, 0, v2, vcc_lo
    v_cmp_eq_u32_e32 vcc_lo, 0, v16
    v_med3_u32 v2, v2, 1, 0xfe
    v_lshlrev_b32_e32 v21, 23, v2
    v_sub_nc_u32_e32 v24, 0x7f000000, v21
    v_mul_f32_e32 v20, v20, v24
    v_mul_f32_e32 v19, v19, v24
    v_pk_mul_f32 v[14:15], v[24:25], v[14:15] op_sel_hi:[0,1]
    v_mul_f32_e32 v18, v18, v24
    v_mul_f32_e32 v17, v17, v24
    v_pk_mul_f32 v[12:13], v[24:25], v[12:13] op_sel_hi:[0,1]
    v_maximumminimum_f32 v20, v20, s104, 0x43e00000
    v_maximumminimum_f32 v19, v19, s104, 0x43e00000
    v_maximumminimum_f32 v14, v14, s104, 0x43e00000
    v_maximumminimum_f32 v15, v15, s104, 0x43e00000
    v_maximumminimum_f32 v18, v18, s104, 0x43e00000
    v_maximumminimum_f32 v17, v17, s104, 0x43e00000
    v_maximumminimum_f32 v13, v13, s104, 0x43e00000
    v_maximumminimum_f32 v12, v12, s104, 0x43e00000
    v_cvt_pk_fp8_f32 v23.l, v19, v15
    v_cvt_pk_fp8_f32 v23.h, v20, v14 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v22.l, v17, v13
    v_cvt_pk_fp8_f32 v22.h, v18, v12 op_sel:[0,0,1]
    s_clause 0x1
    global_store_b64 v[6:7], v[8:9], off scope:SCOPE_DEV
    global_store_b64 v[6:7], v[10:11], off offset:8 scope:SCOPE_DEV
    global_store_b64 v[4:5], v[22:23], off scope:SCOPE_DEV
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_173f4
    s_ashr_i32 s1, s20, 5
    s_add_nc_u64 s[2:3], s[72:73], 0x3c000
    v_mad_u32 v3, 0xa0, v3, s1
    global_store_b8 v3, v2, s[2:3] scope:SCOPE_DEV
.L_173f4:
    s_or_b32 exec_lo, exec_lo, s0
    s_wait_storecnt 0x0
    s_branch .L_162d0
.L_17400:
    v_mov_b32_e32 v5, s98
.if RANK == 1
    s_load_b64 s[10:11], s[36:37], 0x398 nv
    s_wait_kmcnt 0x0
    s_load_b128 s[28:31], s[36:37], 0x3a8 nv
.endif
.if RANK == 2
    s_wait_kmcnt 0x0
    s_clause 0x1
    s_load_b128 s[28:31], s[36:37], 0x398 nv
    s_load_b64 s[10:11], s[36:37], 0x3b0 nv
.endif
.if RANK == 3
    s_wait_kmcnt 0x0
    s_clause 0x1
    s_load_b128 s[28:31], s[36:37], 0x398 nv
    s_load_b64 s[10:11], s[36:37], 0x3a8 nv
.endif
    v_or_b32_e32 v5, 0x80000000, v5
    v_mov_b32_e32 v7, 0x1800000
.if RANK == 1
    s_clause 0x1
    global_store_b32 v7, v5, s[10:11] scope:SCOPE_SYS
.endif
.if RANK == 2
    s_wait_kmcnt 0x0
    s_clause 0x3
    global_store_b32 v7, v5, s[28:29] scope:SCOPE_SYS
    global_store_b32 v7, v5, s[30:31] scope:SCOPE_SYS
.endif
.if RANK == 3
    s_wait_kmcnt 0x0
    s_clause 0x3
    global_store_b32 v7, v5, s[28:29] scope:SCOPE_SYS
    global_store_b32 v7, v5, s[30:31] scope:SCOPE_SYS
    global_store_b32 v7, v5, s[10:11] scope:SCOPE_SYS
.endif
    global_store_b32 v7, v5, s[24:25] scope:SCOPE_SYS
.if RANK == 0
    s_clause 0x1
    s_load_b128 s[24:27], s[36:37], 0x3a0 nv
    s_load_b64 s[10:11], s[36:37], 0x3b0 nv
    s_wait_kmcnt 0x0
    s_clause 0x2
    global_store_b32 v7, v5, s[24:25] scope:SCOPE_SYS
    global_store_b32 v7, v5, s[26:27] scope:SCOPE_SYS
    global_store_b32 v7, v5, s[10:11] scope:SCOPE_SYS
.endif
.if RANK == 1
    s_wait_kmcnt 0x0
    s_clause 0x1
    global_store_b32 v7, v5, s[28:29] scope:SCOPE_SYS
    global_store_b32 v7, v5, s[30:31] scope:SCOPE_SYS
.endif
.if RANK == 2
    global_store_b32 v7, v5, s[10:11] scope:SCOPE_SYS
.endif
    s_branch .L_0a458
.L_17464:
    v_mov_b32_e32 v5, s98
    v_or_b32_e32 v5, 0x80000000, v5
    v_mov_b32_e32 v7, 0x1800000
    s_clause 0x3
    global_store_b32 v7, v5, s[8:9] scope:SCOPE_SYS
    global_store_b32 v7, v5, s[10:11] scope:SCOPE_SYS
    global_store_b32 v7, v5, s[12:13] scope:SCOPE_SYS
    global_store_b32 v7, v5, s[14:15] scope:SCOPE_SYS
    s_branch .L_159d0
.L_174b0:
    s_or_b32 exec_lo, exec_lo, s22
    s_and_b32 s4, s34, s23
    s_and_b32 s4, s4, exec_lo
.L_174bc:
    s_or_b32 exec_lo, exec_lo, s21
    s_and_saveexec_b32 s5, s4
    s_cbranch_execnz .L_1872c
.L_174c8:
    s_or_b32 exec_lo, exec_lo, s5
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[26:27], v[24:25], 2, s[56:57]
    v_add_nc_u32_e32 v5, 0x1400, v24
    v_add_nc_u32_e32 v7, 0x2800, v24
    v_add_nc_u32_e32 v9, 0x3c00, v24
    v_lshrrev_b32_e32 v13, 31, v37
    global_load_b32 v19, v[26:27], off
    global_load_b32 v21, v5, s[56:57] scale_offset
    global_load_b32 v23, v7, s[56:57] scale_offset
    global_load_b32 v24, v9, s[56:57] scale_offset
    s_wait_loadcnt 0x8
    v_mov_b16_e32 v5.l, v38.l
    s_wait_loadcnt 0x5
    v_mov_b16_e32 v11.l, v41.l
    v_mov_b16_e32 v7.l, v39.l
    v_mul_f32_e32 v15, v77, v77
    v_mul_f32_e32 v26, v76, v76
    v_lshlrev_b32_e32 v28, 16, v5
    v_add_nc_u32_e32 v5, v37, v13
    v_lshlrev_b32_e32 v31, 16, v11
    v_lshlrev_b32_e32 v29, 16, v7
    v_permlanex16_b32 v7, v15, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v13, v26, vcc_hi, 0xfedcba98
    v_and_b32_e32 v11, -2, v5
    v_ashrrev_i32_e32 v5, 1, v5
    v_and_b32_e32 v25, 0x80000001, v67
    v_add_f32_e32 v7, v15, v7
    v_mov_b16_e32 v9.l, v40.l
    v_cmp_ne_u32_e64 s5, v37, v11
    v_add_f32_e32 v11, v26, v13
    v_mul_f32_e32 v27, v75, v75
    v_mul_f32_e32 v17, v78, v78
    v_lshlrev_b32_e32 v30, 16, v9
    s_and_b32 s3, s3, s5
    v_cmp_eq_u32_e64 s5, 1, v25
    v_cndmask_b32_e64 v15, 0, 1, s3
    v_permlanex16_b32 v32, v27, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v9, v17, vcc_hi, 0xfedcba98
    v_add_f32_dpp v7, v7, v7 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v11, v11, v11 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_sub_nc_u32_e32 v5, v5, v15
    v_add_f32_e32 v13, v27, v32
    v_add_f32_e32 v9, v17, v9
    v_add_f32_dpp v7, v7, v7 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v15, v11, v11 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_and_b32_e32 v26, 0x80000001, v5
    v_add_f32_dpp v13, v13, v13 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v9, v9, v9 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v7, v7, v7 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v5, v15, v15 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_cmp_eq_u32_e64 s3, 1, v26
    v_add_f32_dpp v13, v13, v13 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v9, v9, v9 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_cmp_gt_i32_e64 s4, 5, v66
    v_cmp_eq_u32_e32 vcc_lo, 0, v64
    v_cndmask_b32_e64 v8, v8, v10, s3
    v_cndmask_b32_e64 v10, v20, v22, s3
    v_cndmask_b32_e64 v16, v16, v18, s3
    v_cndmask_b32_e64 v14, v12, v14, s3
    v_cndmask_b32_e64 v4, v4, v6, s3
    v_and_b32_e32 v18, 0xffff0000, v8
    v_lshlrev_b32_e32 v8, 16, v8
    v_and_b32_e32 v22, 0xffff0000, v10
    v_lshlrev_b32_e32 v10, 16, v10
    v_and_b32_e32 v25, 0xffff0000, v16
    v_lshlrev_b32_e32 v16, 16, v16
    v_cndmask_b32_e64 v6, v8, v18, s5
    v_and_b32_e32 v20, 0xffff0000, v14
    v_cndmask_b32_e64 v8, v10, v22, s5
    v_lshlrev_b32_e32 v14, 16, v14
    v_cndmask_b32_e64 v10, v16, v25, s5
    v_cndmask_b32_e64 v18, v29, v6, s2
    v_and_b32_e32 v16, 0xffff0000, v4
    v_cndmask_b32_e64 v8, v30, v8, s2
    v_cndmask_b32_e64 v14, v14, v20, s5
    v_cndmask_b32_e64 v10, v31, v10, s2
    v_lshlrev_b32_e32 v4, 16, v4
    v_mul_f32_e32 v20, v18, v18
    v_mul_f32_e32 v22, v8, v8
    v_cndmask_b32_e64 v14, v28, v14, s2
    v_mul_f32_e32 v25, v10, v10
    v_cndmask_b32_e64 v4, v4, v16, s5
    v_permlanex16_b32 v16, v20, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v27, v22, vcc_hi, 0xfedcba98
    v_mul_f32_e32 v6, v14, v14
    v_permlanex16_b32 v28, v25, vcc_hi, 0xfedcba98
    v_cvt_pk_bf16_f32 v4, v4, s0
    v_add_f32_e32 v16, v20, v16
    v_add_f32_e32 v20, v22, v27
    v_permlanex16_b32 v26, v6, vcc_hi, 0xfedcba98
    v_add_f32_e32 v22, v25, v28
    s_wait_loadcnt 0x4
    v_cndmask_b16 v28.l, v36.l, v4.l, s2
    v_add_f32_dpp v16, v16, v16 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v20, v20, v20 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_e32 v6, v6, v26
    v_add_f32_dpp v22, v22, v22 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v11, v9, v9 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v4, v16, v16 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v16, v20, v20 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v6, v6, v6 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v20, v22, v22 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v17, v13, v13 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v4, v4, v4 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_lshl_add_u32 v79, v2, 1, 0
    v_add_f32_dpp v6, v6, v6 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v13, v7 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v15, v11 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v9, v5 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v12, v17 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v6, v6, v6 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    s_add_nc_u64 s[8:9], s[28:29], 0x108000
    s_and_b32 s3, vcc_lo, s4
    ds_store_b16 v79, v28 offset:10368
    s_wait_loadcnt 0x3
    v_mul_f32_e32 v19, v19, v77
    s_wait_loadcnt 0x2
    v_mul_f32_e32 v21, v21, v78
    s_wait_loadcnt 0x1
    v_mul_f32_e32 v22, v23, v76
    s_wait_loadcnt 0x0
    v_mul_f32_e32 v23, v24, v75
    v_mul_f32_e32 v14, v14, v19
    v_mul_f32_e32 v18, v18, v21
    v_mul_f32_e32 v19, v8, v22
    v_mul_f32_e32 v10, v10, v23
    v_add_f32_dpp v8, v16, v16 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_permlanex16_b32 v21, v14, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v22, v18, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v23, v19, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v24, v10, vcc_hi, 0xfedcba98
    v_add_f32_dpp v16, v20, v20 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_e32 v20, v14, v21
    v_add_f32_e32 v18, v18, v22
    v_add_f32_e32 v19, v19, v23
    v_add_f32_e32 v10, v10, v24
    v_mov_b32_dpp v14, v6 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v20, v20, v20 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v18, v18, v18 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v19, v19, v19 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v21, v10, v10 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v10, v4 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v20, v20, v20 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v18, v18, v18 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v24, v19, v19 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v21, v21, v21 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v23, v8 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v19, v20, v20 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v22, v18, v18 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v18, v24, v24 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v25, v21, v21 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v26, v16 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v21, v19 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v24, v22 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v20, v18 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v27, v25 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    s_and_saveexec_b32 s2, s3
    s_cbranch_execz .L_179a4
    s_lshl_b32 s3, s50, 7
    v_add_f32_e32 v31, v6, v14
    v_lshl_add_u32 v28, v66, 4, s3
    v_add_f32_e32 v30, v7, v13
    v_add_f32_e32 v15, v11, v15
    v_add_f32_e32 v14, v19, v21
    v_add_f32_e32 v27, v25, v27
    v_ashrrev_i32_e32 v29, 31, v28
    v_add_f32_e32 v25, v22, v24
    v_add_f32_e32 v24, v4, v10
    v_add_f32_e32 v23, v8, v23
    v_add_f32_e32 v22, v5, v9
    v_lshl_add_u64 v[6:7], v[28:29], 2, s[8:9]
    v_add_f32_e32 v26, v16, v26
    v_add_f32_e32 v17, v17, v12
    v_add_f32_e32 v16, v18, v20
    s_clause 0x5
    global_store_b64 v[6:7], v[30:31], off scope:SCOPE_DEV
    global_store_b64 v[6:7], v[14:15], off offset:8 scope:SCOPE_DEV
    global_store_b64 v[6:7], v[24:25], off offset:16 scope:SCOPE_DEV
    global_store_b64 v[6:7], v[22:23], off offset:24 scope:SCOPE_DEV
    global_store_b64 v[6:7], v[16:17], off offset:32 scope:SCOPE_DEV
    global_store_b64 v[6:7], v[26:27], off offset:40 scope:SCOPE_DEV
.L_179a4:
    s_or_b32 exec_lo, exec_lo, s2
    s_wait_storecnt 0x0
    s_wait_storecnt_dscnt 0x0
    s_barrier_signal 2
    s_lshl_b64 s[6:7], s[30:31], 12
    s_mov_b32 s3, exec_lo
    s_add_nc_u64 s[10:11], s[28:29], s[6:7]
    s_or_b32 s7, s16, 0x8000000d
    s_add_nc_u64 s[10:11], s[10:11], 0xf2000
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 0, v2
    s_cbranch_execz .L_179f4
    v_mov_b32_e32 v5, s7
    v_mov_b32_e32 v4, v195
    v_mov_b32_e32 v6, s50
    global_store_b64 v6, v[4:5], s[10:11] scale_offset scope:SCOPE_SYS
.L_179f4:
    s_or_b32 exec_lo, exec_lo, s3
    s_mov_b32 s12, exec_lo
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    v_cmpx_eq_u32_e32 0, v66
    s_cbranch_execz .L_17bbc
    v_add_nc_u32_e32 v194, 32, v64
    v_add_nc_u32_e32 v6, 64, v64
    v_add_nc_u32_e32 v8, 0x60, v64
    v_add_nc_u32_e32 v12, 0x80, v64
    global_load_b64 v[4:5], v64, s[10:11] scale_offset scope:SCOPE_SYS
    global_load_b64 v[10:11], v194, s[10:11] scale_offset scope:SCOPE_SYS
    global_load_b64 v[14:15], v6, s[10:11] scale_offset scope:SCOPE_SYS
    global_load_b64 v[16:17], v8, s[10:11] scale_offset scope:SCOPE_SYS
    global_load_b64 v[18:19], v12, s[10:11] scale_offset scope:SCOPE_SYS
    s_wait_loadcnt 0x4
    v_cmp_ne_u32_e64 s2, s7, v5
    s_wait_loadcnt 0x3
    v_cmp_ne_u32_e64 s3, s7, v11
    s_wait_loadcnt 0x2
    v_cmp_ne_u32_e64 s5, s7, v15
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e64 s6, s7, v17
    s_or_b32 s3, s2, s3
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e64 s2, s7, v19
    s_or_b32 s3, s3, s5
    s_or_b32 s3, s3, s6
    s_or_b32 s2, s3, s2
    s_and_b32 exec_lo, exec_lo, s2
    s_cbranch_execz .L_17bbc
    v_ashrrev_i32_e32 v65, 31, v64
    v_mov_b32_e32 v7, v195
    v_mov_b32_e32 v9, v195
    v_mov_b32_e32 v13, v195
    v_lshl_add_u64 v[4:5], v[194:195], 3, s[10:11]
    v_lshl_add_u64 v[10:11], v[64:65], 3, s[10:11]
    v_lshl_add_u64 v[6:7], v[6:7], 3, s[10:11]
    v_lshl_add_u64 v[8:9], v[8:9], 3, s[10:11]
    v_lshl_add_u64 v[12:13], v[12:13], 3, s[10:11]
    s_mov_b64 s[10:11], 0
    s_mov_b32 s13, 0
.L_17b0c:
    s_sleep 1
    global_load_b64 v[14:15], v[10:11], off scope:SCOPE_SYS
    global_load_b64 v[16:17], v[4:5], off scope:SCOPE_SYS
    global_load_b64 v[18:19], v[6:7], off scope:SCOPE_SYS
    global_load_b64 v[20:21], v[8:9], off scope:SCOPE_SYS
    global_load_b64 v[22:23], v[12:13], off scope:SCOPE_SYS
    v_cmp_lt_u64_e64 s14, 0x8f0d17e, s[10:11]
    s_add_nc_u64 s[10:11], s[10:11], 1
    s_wait_loadcnt 0x4
    v_cmp_eq_u32_e64 s2, s7, v15
    s_wait_loadcnt 0x3
    v_cmp_eq_u32_e64 s3, s7, v17
    s_wait_loadcnt 0x2
    v_cmp_eq_u32_e64 s5, s7, v19
    s_wait_loadcnt 0x1
    v_cmp_eq_u32_e64 s6, s7, v21
    s_and_b32 s3, s2, s3
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e64 s2, s7, v23
    s_and_b32 s3, s3, s5
    s_and_b32 s3, s3, s6
    s_and_b32 s2, s3, s2
    s_or_b32 s2, s2, s14
    s_and_b32 s2, exec_lo, s2
    s_or_b32 s13, s2, s13
    s_and_not1_b32 exec_lo, exec_lo, s13
    s_cbranch_execnz .L_17b0c
.L_17bbc:
    s_or_b32 exec_lo, exec_lo, s12
    s_wait_storecnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s7, s4
    s_cbranch_execz .L_18710
    v_lshlrev_b32_e32 v65, 4, v66
    v_lshlrev_b32_e32 v5, 3, v64
    v_cmp_gt_i32_e64 s2, 4, v64
    v_lshl_add_u32 v4, v64, 7, v65
    v_add_lshl_u32 v9, v5, v66, 4
    v_ashrrev_i32_e32 v5, 31, v4
    v_add_nc_u32_e32 v6, 0x1000, v9
    v_add_nc_u32_e32 v8, 0x2000, v9
    v_add_nc_u32_e32 v12, 0x4000, v9
    v_add_nc_u32_e32 v10, 0x3000, v9
    v_lshl_add_u64 v[4:5], v[4:5], 2, s[8:9]
    v_ashrrev_i32_e32 v7, 31, v6
    v_ashrrev_i32_e32 v9, 31, v8
    v_ashrrev_i32_e32 v13, 31, v12
    v_ashrrev_i32_e32 v11, 31, v10
    s_clause 0x2
    global_load_b128 v[32:35], v[4:5], off
    global_load_b128 v[28:31], v[4:5], off offset:16
    global_load_b128 v[60:63], v[4:5], off offset:32
    v_lshl_add_u64 v[36:37], v[6:7], 2, s[8:9]
    v_lshl_add_u64 v[38:39], v[8:9], 2, s[8:9]
    v_lshl_add_u64 v[42:43], v[12:13], 2, s[8:9]
    v_lshl_add_u64 v[40:41], v[10:11], 2, s[8:9]
    s_clause 0x1
    global_load_b128 v[56:59], v[36:37], off
    global_load_b128 v[52:55], v[36:37], off offset:16
    s_clause 0x1
    global_load_b128 v[24:27], v[38:39], off
    global_load_b128 v[20:23], v[38:39], off offset:16
    s_clause 0x1
    global_load_b128 v[16:19], v[40:41], off
    global_load_b128 v[8:11], v[40:41], off offset:16
    s_clause 0x1
    global_load_b128 v[4:7], v[42:43], off
    global_load_b128 v[12:15], v[42:43], off offset:16
    global_load_b128 v[48:51], v[36:37], off offset:32
    global_load_b128 v[44:47], v[38:39], off offset:32
    global_load_b128 v[36:39], v[40:41], off offset:32
    global_load_b128 v[40:43], v[42:43], off offset:32
    s_wait_loadcnt 0xe
    v_mov_b32_e32 v80, v34
    s_wait_loadcnt 0xd
    v_mov_b32_e32 v81, v29
    v_pk_add_f32 v[32:33], v[32:33], 0 op_sel_hi:[1,0]
    v_mov_b32_e32 v34, v35
    v_mov_b32_e32 v35, v28
    v_pk_add_f32 v[28:29], v[30:31], 0 op_sel_hi:[1,0]
    s_wait_loadcnt 0xc
    v_mov_b32_e32 v30, v61
    v_mov_b32_e32 v31, v62
    v_mov_b32_e32 v62, v63
    v_mov_b32_e32 v63, v60
    v_pk_add_f32 v[60:61], v[80:81], 0 op_sel_hi:[1,0]
    s_wait_loadcnt 0xb
    v_mov_b32_e32 v80, v58
    s_wait_loadcnt 0xa
    v_mov_b32_e32 v81, v53
    s_wait_loadcnt 0x9
    v_mov_b32_e32 v82, v26
    s_wait_loadcnt 0x8
    v_mov_b32_e32 v83, v21
    s_wait_loadcnt 0x7
    v_mov_b32_e32 v84, v18
    s_wait_loadcnt 0x6
    v_mov_b32_e32 v85, v9
    v_pk_add_f32 v[32:33], v[32:33], v[56:57]
    v_pk_add_f32 v[34:35], v[34:35], 0 op_sel_hi:[1,0]
    v_mov_b32_e32 v56, v59
    v_mov_b32_e32 v57, v52
    v_mov_b32_e32 v26, v27
    v_mov_b32_e32 v27, v20
    v_mov_b32_e32 v18, v19
    v_mov_b32_e32 v19, v8
    s_wait_loadcnt 0x5
    v_mov_b32_e32 v8, v7
    s_wait_loadcnt 0x4
    v_mov_b32_e32 v9, v12
    v_mov_b32_e32 v7, v13
    v_pk_add_f32 v[12:13], v[28:29], v[54:55]
    v_pk_add_f32 v[20:21], v[30:31], 0 op_sel_hi:[1,0]
    s_wait_loadcnt 0x3
    v_mov_b32_e32 v28, v49
    v_mov_b32_e32 v29, v50
    v_pk_add_f32 v[58:59], v[62:63], 0 op_sel_hi:[1,0]
    v_mov_b32_e32 v50, v51
    v_mov_b32_e32 v51, v48
    s_wait_loadcnt 0x2
    v_mov_b32_e32 v30, v45
    v_mov_b32_e32 v31, v46
    s_wait_loadcnt 0x1
    v_mov_b32_e32 v52, v37
    s_wait_loadcnt 0x0
    v_mov_b32_e32 v54, v41
    v_mov_b32_e32 v46, v47
    v_mov_b32_e32 v47, v44
    v_mov_b32_e32 v37, v40
    v_pk_add_f32 v[40:41], v[60:61], v[80:81]
    v_pk_add_f32 v[24:25], v[32:33], v[24:25]
    v_pk_add_f32 v[32:33], v[34:35], v[56:57]
    v_pk_add_f32 v[12:13], v[12:13], v[22:23]
    v_pk_add_f32 v[20:21], v[20:21], v[28:29]
    v_pk_add_f32 v[22:23], v[58:59], v[50:51]
    v_mov_b32_e32 v53, v38
    v_mov_b32_e32 v38, v39
    v_mov_b32_e32 v39, v36
    v_pk_add_f32 v[28:29], v[40:41], v[82:83]
    v_pk_add_f32 v[16:17], v[24:25], v[16:17]
    v_pk_add_f32 v[24:25], v[32:33], v[26:27]
    v_pk_add_f32 v[10:11], v[12:13], v[10:11]
    v_pk_add_f32 v[12:13], v[20:21], v[30:31]
    v_pk_add_f32 v[20:21], v[22:23], v[46:47]
    v_mov_b32_e32 v55, v42
    v_mov_b32_e32 v36, v43
    v_pk_add_f32 v[22:23], v[28:29], v[84:85]
    v_pk_add_f32 v[4:5], v[16:17], v[4:5]
    v_pk_add_f32 v[16:17], v[24:25], v[18:19]
    v_pk_add_f32 v[10:11], v[10:11], v[14:15]
    v_pk_add_f32 v[12:13], v[12:13], v[52:53]
    v_pk_add_f32 v[14:15], v[20:21], v[38:39]
    v_permlanex16_b32 v18, v4, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v19, v5, vcc_hi, 0xfedcba98
    v_pk_add_f32 v[8:9], v[16:17], v[8:9]
    v_pk_add_f32 v[6:7], v[22:23], v[6:7]
    v_permlanex16_b32 v16, v10, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v17, v11, vcc_hi, 0xfedcba98
    v_pk_add_f32 v[12:13], v[12:13], v[54:55]
    v_pk_add_f32 v[14:15], v[14:15], v[36:37]
    v_pk_add_f32 v[4:5], v[4:5], v[18:19]
    v_permlanex16_b32 v18, v8, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v19, v9, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v20, v6, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v21, v7, vcc_hi, 0xfedcba98
    v_pk_add_f32 v[10:11], v[10:11], v[16:17]
    v_permlanex16_b32 v16, v12, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v17, v13, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v23, v15, vcc_hi, 0xfedcba98
    v_permlanex16_b32 v22, v14, vcc_hi, 0xfedcba98
    v_mov_b32_dpp v24, v4 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v25, v5 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1

// ==== tail: Engram: key/value rows of the layer ====
    v_pk_add_f32 v[8:9], v[8:9], v[18:19]
    v_pk_add_f32 v[6:7], v[6:7], v[20:21]
    v_mov_b32_dpp v18, v10 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v19, v11 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_pk_add_f32 v[12:13], v[12:13], v[16:17]
    v_pk_add_f32 v[14:15], v[14:15], v[22:23]
    v_pk_add_f32 v[4:5], v[4:5], v[24:25]
    v_mov_b32_dpp v16, v8 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v17, v9 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v20, v6 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v21, v7 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_pk_add_f32 v[10:11], v[10:11], v[18:19]
    v_mov_b32_dpp v18, v12 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v19, v13 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v23, v15 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v22, v14 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v24, v4 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v25, v5 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_pk_add_f32 v[8:9], v[8:9], v[16:17]
    v_pk_add_f32 v[6:7], v[6:7], v[20:21]
    v_mov_b32_dpp v16, v10 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v17, v11 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_pk_add_f32 v[12:13], v[12:13], v[18:19]
    v_pk_add_f32 v[14:15], v[14:15], v[22:23]
    v_pk_add_f32 v[4:5], v[4:5], v[24:25]
    v_mov_b32_dpp v18, v8 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v19, v9 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v20, v6 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v21, v7 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_pk_add_f32 v[10:11], v[10:11], v[16:17]
    v_mov_b32_dpp v16, v12 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v17, v13 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v23, v15 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v22, v14 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v24, v4 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v25, v5 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_pk_add_f32 v[8:9], v[8:9], v[18:19]
    v_pk_add_f32 v[6:7], v[6:7], v[20:21]
    v_pk_add_f32 v[12:13], v[12:13], v[16:17]
    v_pk_add_f32 v[16:17], v[14:15], v[22:23]
    v_mov_b32_dpp v18, v10 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v19, v11 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_pk_add_f32 v[20:21], v[4:5], v[24:25]
    v_mov_b32_dpp v4, v8 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v5, v9 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v24, v6 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v25, v7 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v26, v12 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v27, v13 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v29, v17 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v28, v16 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_pk_add_f32 v[14:15], v[10:11], v[18:19]
    v_pk_add_f32 v[22:23], v[8:9], v[4:5]
    v_pk_add_f32 v[4:5], v[6:7], v[24:25]
    v_pk_add_f32 v[12:13], v[12:13], v[26:27]
    v_pk_add_f32 v[6:7], v[16:17], v[28:29]
    v_mov_b32_dpp v26, v20 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v27, v21 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v16, v14 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v17, v15 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v8, v4 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v24, v22 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v25, v23 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v9, v5 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v11, v7 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v18, v12 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v19, v13 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v10, v6 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    s_and_b32 exec_lo, exec_lo, s2
    s_cbranch_execz .L_18710
    v_pk_add_f32 v[20:21], v[20:21], v[26:27]
    v_pk_add_f32 v[22:23], v[22:23], v[24:25]
    v_pk_add_f32 v[14:15], v[14:15], v[16:17]
    v_pk_add_f32 v[12:13], v[12:13], v[18:19]
    v_pk_add_f32 v[4:5], v[4:5], v[8:9]
    v_pk_mul_f32 v[16:17], 0x394ccccd, v[20:21] op_sel_hi:[0,1]
    v_pk_mul_f32 v[18:19], 0x394ccccd, v[22:23] op_sel_hi:[0,1]
    v_pk_mul_f32 v[14:15], 0x394ccccd, v[14:15] op_sel_hi:[0,1]
    v_pk_mul_f32 v[12:13], 0x394ccccd, v[12:13] op_sel_hi:[0,1]
    v_pk_add_f32 v[6:7], v[6:7], v[10:11]
    v_pk_add_f32 v[16:17], 0x1e3ce508, v[16:17] op_sel_hi:[0,1]
    v_pk_add_f32 v[18:19], 0x1e3ce508, v[18:19] op_sel_hi:[0,1]
    v_pk_add_f32 v[14:15], 0x1e3ce508, v[14:15] op_sel_hi:[0,1]
    v_pk_add_f32 v[12:13], 0x1e3ce508, v[12:13] op_sel_hi:[0,1]
    v_rsq_f32_e32 v16, v16
    v_rsq_f32_e32 v20, v17
    v_rsq_f32_e32 v17, v18
    v_rsq_f32_e32 v21, v19
    v_nop
    v_pk_mul_f32 v[8:9], v[16:17], v[20:21]
    v_rsq_f32_e32 v19, v14
    v_pk_mul_f32 v[4:5], v[4:5], v[8:9]
    v_rsq_f32_e32 v15, v15
    v_pk_mul_f32 v[4:5], 0x3c64f92e, v[4:5] op_sel_hi:[0,1]
    v_rsq_f32_e32 v18, v12
    v_maximum_f32 v8, 0x358637bd, |v5|
    v_rsq_f32_e32 v14, v13
    v_maximum_f32 v9, 0x358637bd, |v4|
    v_mul_f32_e32 v12, 0x4f800000, v8
    v_cmp_gt_f32_e64 s2, 0xf800000, v8
    v_mul_f32_e32 v13, 0x4f800000, v9
    v_cmp_gt_f32_e64 s3, 0xf800000, v9
    v_pk_mul_f32 v[10:11], v[18:19], v[14:15]
    v_cndmask_b32_e64 v8, v8, v12, s2
    v_cndmask_b32_e64 v12, v9, v13, s3
    v_pk_mul_f32 v[6:7], v[6:7], v[10:11]
    v_sqrt_f32_e32 v9, v8
    v_pk_mul_f32 v[6:7], 0x3c64f92e, v[6:7] op_sel_hi:[0,1]
    v_maximum_f32 v10, 0x358637bd, |v7|
    v_maximum_f32 v11, 0x358637bd, |v6|
    v_add_nc_u32_e32 v16, -1, v9
    v_add_nc_u32_e32 v17, 1, v9
    v_mul_f32_e32 v14, 0x4f800000, v10
    v_mul_f32_e32 v15, 0x4f800000, v11
    v_cmp_gt_f32_e64 s4, 0xf800000, v10
    v_cmp_gt_f32_e64 s5, 0xf800000, v11
    v_fma_f32 v24, -v16, v9, v8
    v_fma_f32 v25, -v17, v9, v8
    v_cndmask_b32_e64 v10, v10, v14, s4
    v_cndmask_b32_e64 v13, v11, v15, s5
    v_sqrt_f32_e32 v11, v12
    v_cmp_ge_f32_e64 s6, 0, v24
    v_sqrt_f32_e32 v14, v10
    v_cndmask_b32_e64 v9, v9, v16, s6
    v_sqrt_f32_e32 v15, v13
    v_add_nc_u32_e32 v18, -1, v11
    v_add_nc_u32_e32 v19, 1, v11
    v_add_nc_u32_e32 v20, -1, v14
    v_add_nc_u32_e32 v21, 1, v14
    v_fma_f32 v26, -v18, v11, v12
    v_fma_f32 v27, -v19, v11, v12
    v_add_nc_u32_e32 v22, -1, v15
    v_fma_f32 v28, -v20, v14, v10
    v_add_nc_u32_e32 v23, 1, v15
    v_cmp_ge_f32_e64 s6, 0, v26
    v_fma_f32 v29, -v21, v14, v10
    v_fma_f32 v30, -v22, v15, v13
    v_fma_f32 v31, -v23, v15, v13
    v_cndmask_b32_e64 v11, v11, v18, s6
    v_cmp_ge_f32_e64 s6, 0, v28
    v_cndmask_b32_e64 v14, v14, v20, s6
    v_cmp_ge_f32_e64 s6, 0, v30
    v_cndmask_b32_e64 v15, v15, v22, s6
    v_cmp_lt_f32_e64 s6, 0, v25
    v_cndmask_b32_e64 v9, v9, v17, s6
    v_cmp_lt_f32_e64 s6, 0, v27
    v_mul_f32_e32 v16, 0x37800000, v9
    v_cndmask_b32_e64 v11, v11, v19, s6
    v_cmp_lt_f32_e64 s6, 0, v29
    v_cndmask_b32_e64 v9, v9, v16, s2
    v_mul_f32_e32 v17, 0x37800000, v11
    v_cndmask_b32_e64 v14, v14, v21, s6
    v_cmp_lt_f32_e64 s6, 0, v31
    v_cmp_class_f32_e64 s2, v8, 0x260
    v_cndmask_b32_e64 v11, v11, v17, s3
    v_mul_f32_e32 v18, 0x37800000, v14
    v_cndmask_b32_e64 v15, v15, v23, s6

// ==== tail: head input ====
    v_cndmask_b32_e64 v9, v9, v8, s2
    v_cmp_class_f32_e64 s2, v12, 0x260
    v_cndmask_b32_e64 v14, v14, v18, s4
    v_mul_f32_e32 v19, 0x37800000, v15
    v_cndmask_b32_e64 v8, v11, v12, s2
    v_cmp_class_f32_e64 s2, v10, 0x260
    v_cndmask_b32_e64 v15, v15, v19, s5
    v_cndmask_b32_e64 v11, v14, v10, s2
    v_cmp_class_f32_e64 s2, v13, 0x260
    v_cndmask_b32_e64 v10, v15, v13, s2
    v_pk_add_f32 v[12:13], v[8:9], 0 op_sel_hi:[1,0] neg_lo:[1,0] neg_hi:[1,0]
    v_cmp_gt_f32_e64 s2, 0, v5
    v_pk_add_f32 v[14:15], v[10:11], 0 op_sel_hi:[1,0] neg_lo:[1,0] neg_hi:[1,0]
    v_cndmask_b32_e64 v5, v9, v13, s2
    v_cmp_gt_f32_e64 s2, 0, v4
    v_cndmask_b32_e64 v4, v8, v12, s2
    v_cmp_gt_f32_e64 s2, 0, v7
    v_pk_add_f32 v[4:5], v[4:5], 0 op_sel_hi:[1,0] neg_lo:[1,0] neg_hi:[1,0]
    v_cndmask_b32_e64 v7, v11, v15, s2
    v_cmp_gt_f32_e64 s2, 0, v6
    v_mul_f32_e32 v8, 0x3fb8aa3b, v5
    v_mul_f32_e32 v9, 0x3fb8aa3b, v4
    v_cndmask_b32_e64 v6, v10, v14, s2
    v_cmp_ngt_f32_e64 s2, 0xc2ce8ed0, v5
    v_fma_f32 v12, 0x3fb8aa3b, v5, -v8
    v_rndne_f32_e32 v13, v8
    v_fma_f32 v14, 0x3fb8aa3b, v4, -v9
    v_rndne_f32_e32 v15, v9
    v_pk_add_f32 v[6:7], v[6:7], 0 op_sel_hi:[1,0] neg_lo:[1,0] neg_hi:[1,0]
    v_fmac_f32_e32 v12, 0x32a5705f, v5
    v_sub_f32_e32 v8, v8, v13
    v_fmac_f32_e32 v14, 0x32a5705f, v4
    v_sub_f32_e32 v9, v9, v15
    v_mul_f32_e32 v10, 0x3fb8aa3b, v7
    v_mul_f32_e32 v11, 0x3fb8aa3b, v6
    v_add_f32_e32 v8, v8, v12
    v_cvt_i32_f32_e32 v12, v13
    v_add_f32_e32 v9, v9, v14
    v_fma_f32 v16, 0x3fb8aa3b, v7, -v10
    v_rndne_f32_e32 v17, v10
    v_exp_f32_e32 v8, v8
    v_cvt_i32_f32_e32 v13, v15
    v_exp_f32_e32 v9, v9
    v_fma_f32 v18, 0x3fb8aa3b, v6, -v11
    v_rndne_f32_e32 v19, v11
    v_fmac_f32_e32 v16, 0x32a5705f, v7
    v_sub_f32_e32 v10, v10, v17
    v_cvt_i32_f32_e32 v14, v17
    v_ldexp_f32 v8, v8, v12
    v_fmac_f32_e32 v18, 0x32a5705f, v6
    v_ldexp_f32 v9, v9, v13
    v_sub_f32_e32 v11, v11, v19
    v_add_f32_e32 v10, v10, v16
    v_cndmask_b32_e64 v8, 0, v8, s2
    v_cmp_ngt_f32_e64 s2, 0xc2ce8ed0, v4
    v_cvt_i32_f32_e32 v12, v19
    v_add_f32_e32 v11, v11, v18
    v_exp_f32_e32 v10, v10
    v_cndmask_b32_e64 v9, 0, v9, s2
    v_cmp_nlt_f32_e64 s2, 0x42b17218, v5
    v_exp_f32_e32 v11, v11
    v_cndmask_b32_e64 v5, 0x7f800000, v8, s2
    v_cmp_nlt_f32_e64 s2, 0x42b17218, v4
    v_ldexp_f32 v10, v10, v14
    v_ldexp_f32 v11, v11, v12
    v_cndmask_b32_e64 v4, 0x7f800000, v9, s2
    v_cmp_ngt_f32_e64 s2, 0xc2ce8ed0, v7
    v_pk_add_f32 v[4:5], v[4:5], 1.0 op_sel_hi:[1,0]
    v_cndmask_b32_e64 v8, 0, v10, s2
    v_cmp_ngt_f32_e64 s2, 0xc2ce8ed0, v6
    v_rcp_f32_e32 v4, v4
    v_cndmask_b32_e64 v9, 0, v11, s2
    v_cmp_nlt_f32_e64 s2, 0x42b17218, v7
    v_rcp_f32_e32 v5, v5
    v_cndmask_b32_e64 v7, 0x7f800000, v8, s2
    v_cmp_nlt_f32_e64 s2, 0x42b17218, v6
    v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    v_cmp_eq_u32_e32 vcc_lo, 1, v64
    v_cndmask_b32_e64 v6, 0x7f800000, v9, s2
    v_cndmask_b32_e32 v4, v4, v5, vcc_lo
    v_cmp_eq_u32_e32 vcc_lo, 2, v64
    v_pk_add_f32 v[6:7], v[6:7], 1.0 op_sel_hi:[1,0]
    v_rcp_f32_e32 v7, v7
    v_nop
    v_cndmask_b32_e32 v4, v4, v7, vcc_lo
    v_rcp_f32_e32 v5, v6
    v_nop
    v_lshlrev_b32_e32 v6, 2, v64
    v_cmp_eq_u32_e32 vcc_lo, 3, v64
    v_cndmask_b32_e32 v4, v4, v5, vcc_lo
    v_add3_u32 v5, 0x2800, v6, v65
    ds_store_b32 v5, v4
.L_18710:
    s_or_b32 exec_lo, exec_lo, s7
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_add_nc_u32_e32 v4, 0x2880, v79
    s_barrier_wait 1
    s_branch .L_15c48
.L_1872c:
    v_mov_b32_e32 v5, s98
    v_or_b32_e32 v5, 0x80000000, v5
    v_mov_b32_e32 v7, 0x1800000
    s_clause 0x3
    global_store_b32 v7, v5, s[8:9] scope:SCOPE_SYS
    global_store_b32 v7, v5, s[10:11] scope:SCOPE_SYS
    global_store_b32 v7, v5, s[12:13] scope:SCOPE_SYS
    global_store_b32 v7, v5, s[14:15] scope:SCOPE_SYS
    s_branch .L_174c8
.L_18778:
    s_wait_loadcnt 0x5
    v_mov_b32_e32 v34, 0
    v_mov_b32_e32 v1, v0
    s_mov_b32 s17, s69
    global_load_b64 v[2:3], v34, s[38:39] offset:8
    s_wait_loadcnt 0x4
    global_load_b128 v[42:45], v34, s[38:39] offset:88
    s_wait_loadcnt 0x2
    s_clause 0x2
    global_load_b128 v[46:49], v34, s[38:39] offset:104
    global_load_b128 v[54:57], v34, s[38:39] offset:120
    global_load_b128 v[50:53], v34, s[38:39] offset:136
    v_nop
    v_nop
    v_ashrrev_i32_e32 v5, 31, v1
    v_mov_b32_e32 v58, v1
    v_mov_b32_e32 v4, s101
    s_mov_b32 s2, s17
    s_mov_b32 s18, 0x14100
    v_lshrrev_b32_e32 v5, 27, v5
    v_mov_b32_e32 v35, v34
    v_mov_b32_e32 v36, v34
    v_mov_b32_e32 v37, v34
    v_mov_b32_e32 v38, v34
    v_add_nc_u32_e32 v5, v1, v5
    v_mov_b32_e32 v39, v34
    v_mov_b32_e32 v40, v34
    v_mov_b32_e32 v41, v34
    v_and_b32_e32 v5, 0xffffffe0, v5
    s_wait_loadcnt 0x4
    v_readfirstlane_b32 s12, v2
    s_wait_loadcnt 0x3
    v_readfirstlane_b32 s0, v44
    v_sub_nc_u32_e32 v44, v1, v5
    v_readfirstlane_b32 s1, v45
    v_readfirstlane_b32 s13, v3
    s_add_nc_u64 s[14:15], s[0:1], 0x28000
    s_wait_storecnt 0x0
    s_wait_loadcnt_dscnt 0x0
    s_barrier_signal -1
    s_barrier_wait 0xffff
    v_min_i32_e32 v5, 0x671, v58
    v_lshrrev_b32_e32 v2, 31, v4
    v_add_nc_u32_e32 v15, 0x200, v58
    v_lshlrev_b32_e32 v60, 4, v44
    v_ashrrev_i32_e32 v7, 31, v44
    v_add_nc_u32_e32 v16, 0x400, v58
    v_add_nc_u32_e32 v17, 0x600, v58
    v_mul_lo_u32 v6, 0x2200, v4
    v_mul_hi_i32 v9, 0x66666667, v5
    v_add_nc_u32_e32 v14, v4, v2
    v_add_nc_u32_e32 v10, 0xfffff9c0, v5
    v_min_i32_e32 v11, 0x671, v15
    v_add3_u32 v18, 0x14d00, 0, v60
    v_add3_u32 v19, 0x14f00, 0, v60
    v_add3_u32 v20, 0x15100, 0, v60
    v_add3_u32 v21, 0x15580, 0, v60
    v_add3_u32 v22, 0x15780, 0, v60
    v_add3_u32 v23, 0x15980, 0, v60
    v_add3_u32 v24, 0x15e00, 0, v60
    v_add3_u32 v25, 0x16000, 0, v60
    v_add3_u32 v26, 0x16200, 0, v60
    v_add3_u32 v27, 0x16680, 0, v60
    v_add3_u32 v28, 0x16880, 0, v60
    v_add3_u32 v29, 0x16a80, 0, v60
    v_lshrrev_b32_e32 v7, 28, v7
    v_min_i32_e32 v12, 0x671, v16
    v_min_i32_e32 v13, 0x671, v17
    v_mul_lo_u32 v8, v44, 48
    v_ashrrev_i32_e32 v59, 1, v14
    v_and_b32_e32 v14, -2, v14
    v_mul_hi_i32 v30, 0x66666667, v10
    v_mul_hi_i32 v31, 0x66666667, v11
    v_add3_u32 v90, 0x14b00, v6, v60
    v_add3_u32 v91, 0x15300, 0, v6
    v_add3_u32 v95, 0x15380, v6, v60
    v_add3_u32 v96, 0x15b80, 0, v6
    v_add3_u32 v97, 0x15c00, v6, v60
    v_add3_u32 v98, 0x16400, 0, v6
    v_add3_u32 v99, 0x16480, v6, v60
    v_add3_u32 v100, 0x16c80, 0, v6
    v_add_nc_u32_e32 v101, v18, v6
    v_add_nc_u32_e32 v102, v19, v6
    v_add_nc_u32_e32 v103, v20, v6
    v_add_nc_u32_e32 v104, v21, v6
    v_add_nc_u32_e32 v105, v22, v6
    v_add_nc_u32_e32 v106, v23, v6
    v_add_nc_u32_e32 v107, v24, v6
    v_add_nc_u32_e32 v108, v25, v6
    v_add_nc_u32_e32 v109, v26, v6
    v_add_nc_u32_e32 v112, v27, v6
    v_add_nc_u32_e32 v113, v28, v6
    v_add_nc_u32_e32 v115, v29, v6
    v_add_nc_u32_e32 v6, v44, v7
    v_lshrrev_b32_e32 v7, 31, v9
    v_ashrrev_i32_e32 v9, 7, v9
    v_add_nc_u32_e32 v32, 0xfffff9c0, v11
    v_mul_hi_i32 v33, 0x66666667, v12
    v_mul_hi_i32 v45, 0x66666667, v13
    v_cmp_gt_i32_e64 s1, 0, v4
    v_add_nc_u32_e32 v76, 0xfffff9c0, v12
    v_cmp_ne_u32_e64 s9, v4, v14
    v_ashrrev_i32_e32 v120, 4, v6
    v_and_b32_e32 v6, -16, v6
    v_add_nc_u32_e32 v7, v9, v7
    v_add_nc_u32_e32 v89, v90, v8
    v_add_nc_u32_e32 v84, v95, v8
    v_add_nc_u32_e32 v81, v97, v8
    v_add_nc_u32_e32 v80, v99, v8
    v_mul_hi_i32 v8, 0x66666667, v32
    v_sub_nc_u32_e32 v79, v4, v14
    v_lshrrev_b32_e32 v9, 31, v30
    v_ashrrev_i32_e32 v14, 2, v30
    v_lshrrev_b32_e32 v20, 31, v31
    v_ashrrev_i32_e32 v21, 7, v31
    v_add_nc_u32_e32 v77, 0xfffff9c0, v13
    v_mul_hi_i32 v18, 0x66666667, v76
    s_and_b32 s1, s1, s9
    v_lshrrev_b32_e32 v22, 31, v33
    v_ashrrev_i32_e32 v23, 7, v33
    v_lshrrev_b32_e32 v24, 31, v45
    v_ashrrev_i32_e32 v25, 7, v45
    v_subrev_co_ci_u32_e64 v59, null, 0, v59, s1
    v_sub_nc_u32_e32 v45, v44, v6
    v_cmp_ne_u32_e64 s1, v44, v6
    v_mul_i32_i24_e32 v6, 0x140, v7
    v_add_nc_u32_e32 v9, v14, v9
    v_add_nc_u32_e32 v14, v21, v20
    v_mul_hi_i32 v19, 0x66666667, v77
    v_lshrrev_b32_e32 v20, 31, v8
    v_ashrrev_i32_e32 v8, 2, v8
    v_add_nc_u32_e32 v21, v23, v22
    v_cmp_gt_i32_e32 vcc_lo, 0, v58
    v_mul_lo_u32 v4, 0xa500, v79
    v_cmp_ne_u32_e64 s9, v5, v6
    v_lshrrev_b32_e32 v22, 31, v18
    v_ashrrev_i32_e32 v18, 2, v18
    v_add_nc_u32_e32 v23, v25, v24
    v_mul_i32_i24_e32 v33, 0x140, v14
    v_add_nc_u32_e32 v8, v8, v20
    v_mul_i32_i24_e32 v20, 0x140, v21
    s_lshl_b32 s16, s2, 3
    v_mul_lo_u32 v25, v9, 10
    s_and_b32 s9, vcc_lo, s9
    v_lshrrev_b32_e32 v24, 31, v19
    v_ashrrev_i32_e32 v19, 2, v19
    v_sub_nc_u32_e32 v6, v5, v6
    v_add_nc_u32_e32 v18, v18, v22
    v_mul_i32_i24_e32 v22, 0x140, v23
    v_cmp_gt_i32_e64 s2, 0, v15
    v_add_nc_u32_e32 v78, s16, v59
    v_subrev_co_ci_u32_e64 v7, null, 0, v7, s9
    v_cmp_ne_u32_e64 s9, v11, v33
    v_ashrrev_i32_e32 v5, 31, v4
    v_cmp_gt_i32_e64 s3, 0, v16
    v_cmp_ne_u32_e64 s10, v12, v20
    v_cmp_gt_i32_e64 s4, 0, v17
    v_add_nc_u32_e32 v19, v19, v24
    v_lshlrev_b32_e32 v6, 4, v6
    v_sub_nc_u32_e32 v11, v11, v33
    v_cmp_ne_u32_e64 s11, v13, v22
    v_mul_hi_i32 v24, 0x81c635bd, v78
    v_mul_lo_u32 v33, v8, 10
    s_and_b32 s2, s2, s9
    v_cmp_gt_i32_e64 s5, 0, v10
    v_add_nc_u64_e32 v[4:5], s[12:13], v[4:5]
    v_cmp_ne_u32_e64 s12, v10, v25
    v_sub_nc_u32_e32 v12, v12, v20
    v_mul_lo_u32 v20, v18, 10
    v_subrev_co_ci_u32_e64 v14, null, 0, v14, s2
    s_and_b32 s2, s3, s10
    v_sub_nc_u32_e32 v13, v13, v22
    v_mul_lo_u32 v22, v19, 10
    v_sub_nc_u32_e32 v10, v10, v25

// ==== tail: seam ====
    v_mad_u32 v25, 0x1400, v7, v6
    v_lshlrev_b32_e32 v6, 4, v11
    v_subrev_co_ci_u32_e64 v11, null, 0, v21, s2
    s_and_b32 s2, s4, s11
    v_cmp_gt_i32_e64 s6, 0, v32
    v_subrev_co_ci_u32_e64 v21, null, 0, v23, s2
    s_and_b32 s2, s5, s12
    v_lshlrev_b32_e32 v12, 4, v12
    v_lshlrev_b32_e32 v13, 4, v13
    v_add_nc_u32_e32 v23, v24, v78
    v_subrev_co_ci_u32_e64 v9, null, 0, v9, s2
    v_cmp_ne_u32_e64 s2, v32, v33
    v_cmp_gt_i32_e64 s7, 0, v76
    v_cmp_ne_u32_e64 s3, v76, v20
    v_cmp_gt_i32_e64 s8, 0, v77
    v_lshlrev_b32_e32 v10, 4, v10
    v_cmp_ne_u32_e64 s4, v77, v22
    v_sub_nc_u32_e32 v24, v32, v33
    v_sub_nc_u32_e32 v20, v76, v20
    v_mad_u32 v33, 0x1400, v11, v12
    v_mad_u32 v76, 0x1400, v21, v13
    v_lshrrev_b32_e32 v12, 31, v23
    v_ashrrev_i32_e32 v13, 10, v23
    s_and_b32 s2, s6, s2
    v_sub_nc_u32_e32 v22, v77, v22
    v_lshl_add_u32 v77, v7, 4, v25
    v_subrev_co_ci_u32_e64 v7, null, 0, v8, s2
    s_and_b32 s2, s7, s3
    v_mad_u32 v32, 0x1400, v14, v6
    v_mad_u32 v6, 0xa0, v9, v10
    v_subrev_co_ci_u32_e64 v9, null, 0, v18, s2
    s_and_b32 s2, s8, s4
    v_lshlrev_b32_e32 v10, 4, v20
    v_add_nc_u32_e32 v13, v13, v12
    v_subrev_co_ci_u32_e64 v18, null, 0, v19, s2
    v_lshlrev_b32_e32 v19, 4, v22
    v_lshlrev_b32_e32 v8, 4, v24
    v_mad_u32 v10, 0xa0, v9, v10
    v_mul_i32_i24_e32 v9, 0x7e4, v13
    v_lshl_add_u32 v22, v14, 4, v32
    v_mad_u32 v12, 0xa0, v18, v19
    v_mad_u32 v8, 0xa0, v7, v8
    v_ashrrev_i32_e32 v7, 31, v6
    v_sub_nc_u32_e32 v14, v78, v9
    v_min_i32_e32 v3, 3, v44
    v_lshl_add_u32 v19, v21, 4, v76
    v_add_nc_u32_e32 v21, 0x14100, v6
    v_add_nc_u64_e32 v[6:7], 0x14000, v[6:7]
    v_ashrrev_i32_e32 v13, 31, v12
    v_ashrrev_i32_e32 v23, 31, v25
    v_cmp_lt_i32_e64 s2, 0x63f, v58
    v_ashrrev_i32_e32 v9, 31, v8
    v_mul_i32_i24_e32 v14, 0x14a00, v14
    v_lshl_add_u32 v121, v11, 4, v33
    v_ashrrev_i32_e32 v11, 31, v10
    v_lshlrev_b32_e32 v2, 4, v3
    v_add_nc_u32_e32 v124, 0x14100, v12
    v_add_nc_u64_e32 v[12:13], 0x14000, v[12:13]
    v_add_nc_u32_e32 v122, 0x14100, v8
    v_add_nc_u64_e32 v[8:9], 0x14000, v[8:9]
    v_cmp_lt_i32_e64 s3, 0x63f, v15
    v_cmp_lt_i32_e64 s4, 0x63f, v16
    v_cndmask_b32_e64 v7, v23, v7, s2
    v_cndmask_b32_e64 v6, v25, v6, s2
    v_cndmask_b32_e64 v16, v77, v21, s2
    v_cmp_lt_i32_e64 s2, 0x63f, v17
    v_ashrrev_i32_e32 v15, 31, v14
    v_ashrrev_i32_e32 v61, 31, v60
    v_ashrrev_i32_e32 v20, 31, v32
    v_add_nc_u32_e32 v123, 0x14100, v10
    v_add_nc_u64_e32 v[10:11], 0x14000, v[10:11]
    v_ashrrev_i32_e32 v24, 31, v33
    v_ashrrev_i32_e32 v18, 31, v76
    v_ashrrev_i32_e32 v3, 31, v2
    v_add_nc_u64_e32 v[6:7], s[14:15], v[6:7]
    v_cndmask_b32_e64 v12, v76, v12, s2
    v_add_nc_u64_e32 v[76:77], v[4:5], v[14:15]
    v_add_nc_u64_e32 v[62:63], 0x200, v[60:61]
    v_add_nc_u32_e32 v16, 0, v16
    v_cndmask_b32_e64 v9, v20, v9, s3
    v_cndmask_b32_e64 v8, v32, v8, s3
    v_add_nc_u64_e32 v[64:65], 0x400, v[60:61]
    v_cndmask_b32_e64 v17, v22, v122, s3
    v_cndmask_b32_e64 v11, v24, v11, s4
    v_cndmask_b32_e64 v10, v33, v10, s4
    v_cndmask_b32_e64 v13, v18, v13, s2
    v_add_nc_u64_e32 v[66:67], 0x600, v[60:61]
    v_cndmask_b32_e64 v20, v121, v123, s4
    v_add_nc_u64_e32 v[74:75], 0x800, v[2:3]
    v_cndmask_b32_e64 v18, v19, v124, s2
    v_add_nc_u64_e32 v[68:69], 0x840, v[60:61]
    v_add_nc_u64_e32 v[4:5], s[14:15], v[8:9]
    global_load_async_to_lds_b128 v16, v[6:7], off
    v_add_nc_u64_e32 v[6:7], v[76:77], v[60:61]
    v_add_nc_u64_e32 v[70:71], 0x1080, v[60:61]
    v_add_nc_u64_e32 v[72:73], 0x18c0, v[60:61]
    v_add_nc_u32_e32 v116, v91, v2
    v_add_nc_u32_e32 v117, v96, v2
    v_add_nc_u32_e32 v118, v98, v2
    v_add_nc_u32_e32 v119, v100, v2
    v_add_nc_u32_e32 v32, 0, v17
    v_add_nc_u64_e32 v[8:9], s[14:15], v[10:11]
    v_add_nc_u64_e32 v[10:11], s[14:15], v[12:13]
    v_add_nc_u64_e32 v[12:13], v[62:63], v[76:77]
    v_add_nc_u64_e32 v[2:3], v[2:3], v[76:77]
    v_cmp_gt_i32_e64 s0, 0, v44
    v_add_nc_u32_e32 v33, 0, v20
    v_add_nc_u64_e32 v[14:15], v[64:65], v[76:77]
    v_add_nc_u32_e32 v121, 0, v18
    v_add_nc_u64_e32 v[16:17], v[66:67], v[76:77]
    v_add_nc_u64_e32 v[18:19], v[74:75], v[76:77]
    v_add_nc_u64_e32 v[20:21], v[68:69], v[76:77]
    global_load_async_to_lds_b128 v32, v[4:5], off
    global_load_async_to_lds_b128 v33, v[8:9], off
    global_load_async_to_lds_b128 v121, v[10:11], off
    global_load_async_to_lds_b128 v90, v[6:7], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[4:5], 0xa40, v[6:7]
    v_add_nc_u32_e32 v26, 0xfffffe00, v105
    v_add_nc_u32_e32 v27, 0xfffffc00, v106
    v_add_nc_u32_e32 v28, 0xfffff7c0, v107
    v_add_nc_u32_e32 v29, 0xfffff5c0, v108
    v_add_nc_u32_e32 v85, 0xfffff3c0, v109
    v_add_nc_u32_e32 v110, 0xffffef80, v112
    v_add_nc_u32_e32 v111, 0xffffed80, v113
    v_add_nc_u32_e32 v114, 0xffffeb80, v115
    v_add_nc_u32_e32 v30, 0xfffff7c0, v118
    v_add_nc_u32_e32 v31, 0xffffef80, v119
    v_add_nc_u64_e32 v[22:23], v[70:71], v[76:77]
    v_add_nc_u64_e32 v[24:25], v[72:73], v[76:77]
    v_add_nc_u64_e32 v[2:3], 0x1040, v[2:3]
    global_load_async_to_lds_b128 v101, v[12:13], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v102, v[14:15], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v103, v[16:17], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v116, v[18:19], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v95, v[20:21], off th:TH_LOAD_NT
    s_clause 0x2
    global_load_async_to_lds_b128 v104, v[4:5], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v26, v[4:5], off offset:512 th:TH_LOAD_NT
    global_load_async_to_lds_b128 v27, v[4:5], off offset:1024 th:TH_LOAD_NT
    global_load_async_to_lds_b128 v117, v[2:3], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v97, v[22:23], off th:TH_LOAD_NT
    s_clause 0x2
    global_load_async_to_lds_b128 v28, v[4:5], off offset:2112 th:TH_LOAD_NT
    global_load_async_to_lds_b128 v29, v[4:5], off offset:2624 th:TH_LOAD_NT
    global_load_async_to_lds_b128 v85, v[4:5], off offset:3136 th:TH_LOAD_NT
    global_load_async_to_lds_b128 v30, v[2:3], off offset:2112 th:TH_LOAD_NT
    global_load_async_to_lds_b128 v99, v[24:25], off th:TH_LOAD_NT
    s_clause 0x2
    global_load_async_to_lds_b128 v110, v[4:5], off offset:4224 th:TH_LOAD_NT
    global_load_async_to_lds_b128 v111, v[4:5], off offset:4736 th:TH_LOAD_NT
    global_load_async_to_lds_b128 v114, v[4:5], off offset:5248 th:TH_LOAD_NT
    global_load_async_to_lds_b128 v31, v[2:3], off offset:4224 th:TH_LOAD_NT
    s_and_b32 s0, s0, s1
    s_wait_asynccnt 0x14
    s_barrier_signal -1
    v_subrev_co_ci_u32_e64 v85, null, 0, v120, s0
    v_mul_lo_u32 v2, 0x1410, v45
    v_mul_lo_u32 v122, v79, 20
    v_mad_u32 v121, 0xa0, v45, s18
    v_lshlrev_b32_e32 v3, 4, v85
    v_or_b32_e32 v92, 16, v89
    v_or_b32_e32 v93, 32, v89
    v_or_b32_e32 v94, 48, v89
    v_or_b32_e32 v86, 16, v84
    v_or_b32_e32 v87, 32, v84
    v_or_b32_e32 v88, 48, v84
    v_or_b32_e32 v82, 16, v81
    v_or_b32_e32 v83, 32, v81
    v_or_b32_e32 v120, 48, v81
    v_or_b32_e32 v110, 16, v80
    v_or_b32_e32 v111, 32, v80
    v_or_b32_e32 v114, 48, v80
    v_lshlrev_b32_e32 v124, 2, v45
    v_add3_u32 v123, v2, 0, v3
    s_mov_b32 s1, 0
    s_mov_b32 s2, 0
    s_barrier_wait 0xffff
.L_190d0:
    s_mul_i32 s4, s2, 0x840
    v_nop
    v_nop
    v_nop
    v_nop
    v_add_nc_u32_e32 v2, s2, v122
    s_add_co_i32 s0, s4, 0x2100
    v_add_nc_u32_e32 v125, v91, v124
    v_add_nc_u64_e32 v[130:131], s[0:1], v[76:77]
    s_add_co_i32 s3, s2, 4
    v_lshl_add_u32 v140, v2, 7, v123
    v_lshl_add_u32 v141, v2, 2, v121
    ds_load_b128 v[2:5], v140
    ds_load_b128 v[6:9], v140 offset:32
    ds_load_b128 v[10:13], v140 offset:64
    ds_load_b128 v[14:17], v140 offset:96
    ds_load_b32 v126, v141
    v_add_nc_u64_e32 v[128:129], v[130:131], v[60:61]
    v_add_nc_u64_e32 v[132:133], v[62:63], v[130:131]
    s_wait_asynccnt 0xf
    ds_load_b128 v[18:21], v89
    ds_load_b128 v[22:25], v92
    ds_load_b128 v[26:29], v93
    ds_load_b128 v[30:33], v94
    ds_load_b32 v127, v125
    s_wait_dscnt 0x0
    global_load_async_to_lds_b128 v90, v[128:129], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[128:129], v[64:65], v[130:131]
    v_add_nc_u64_e32 v[134:135], v[66:67], v[130:131]
    global_load_async_to_lds_b128 v101, v[132:133], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[132:133], v[74:75], v[130:131]
    global_load_async_to_lds_b128 v102, v[128:129], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v103, v[134:135], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v116, v[132:133], off th:TH_LOAD_NT
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[18:33], v[2:17], v[34:41], v127, v126
    s_add_co_i32 s0, s4, 0x2940
    v_add_nc_u64_e32 v[134:135], v[68:69], v[130:131]
    v_add_nc_u64_e32 v[132:133], s[0:1], v[76:77]
    v_add_nc_u32_e32 v126, v124, v96
    ds_load_b128 v[2:5], v140 offset:128
    ds_load_b128 v[6:9], v140 offset:160
    ds_load_b128 v[10:13], v140 offset:192
    ds_load_b128 v[14:17], v140 offset:224
    ds_load_b32 v127, v141 offset:4
    s_wait_asynccnt 0xf
    ds_load_b128 v[18:21], v84
    ds_load_b128 v[22:25], v86
    ds_load_b128 v[26:29], v87
    ds_load_b128 v[30:33], v88
    ds_load_b32 v128, v126
    s_wait_dscnt 0x0
    v_add_nc_u64_e32 v[136:137], v[62:63], v[132:133]
    global_load_async_to_lds_b128 v95, v[134:135], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[134:135], v[64:65], v[132:133]
    v_add_nc_u64_e32 v[138:139], v[66:67], v[132:133]
    v_add_nc_u64_e32 v[132:133], v[74:75], v[132:133]
    global_load_async_to_lds_b128 v104, v[136:137], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v105, v[134:135], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v106, v[138:139], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v117, v[132:133], off th:TH_LOAD_NT
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[18:33], v[2:17], v[34:41], v128, v127
    s_add_co_i32 s0, s4, 0x3180
    v_add_nc_u64_e32 v[134:135], v[70:71], v[130:131]
    v_add_nc_u64_e32 v[132:133], s[0:1], v[76:77]
    v_add_nc_u32_e32 v127, v124, v98
    ds_load_b128 v[2:5], v140 offset:256
    ds_load_b128 v[6:9], v140 offset:288
    ds_load_b128 v[10:13], v140 offset:320
    ds_load_b128 v[14:17], v140 offset:352
    ds_load_b32 v128, v141 offset:8
    s_wait_asynccnt 0xf
    ds_load_b128 v[18:21], v81
    ds_load_b128 v[22:25], v82
    ds_load_b128 v[26:29], v83
    ds_load_b128 v[30:33], v120
    ds_load_b32 v129, v127
    s_wait_dscnt 0x0
    v_add_nc_u64_e32 v[136:137], v[62:63], v[132:133]
    global_load_async_to_lds_b128 v97, v[134:135], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[134:135], v[64:65], v[132:133]
    v_add_nc_u64_e32 v[138:139], v[66:67], v[132:133]
    v_add_nc_u64_e32 v[132:133], v[74:75], v[132:133]
    global_load_async_to_lds_b128 v107, v[136:137], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v108, v[134:135], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v109, v[138:139], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v118, v[132:133], off th:TH_LOAD_NT
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[18:33], v[2:17], v[34:41], v129, v128
    s_add_co_i32 s0, s4, 0x39c0
    v_add_nc_u64_e32 v[134:135], v[72:73], v[130:131]
    v_add_nc_u64_e32 v[132:133], s[0:1], v[76:77]
    v_add_nc_u32_e32 v128, v124, v100
    ds_load_b128 v[2:5], v140 offset:384
    ds_load_b128 v[6:9], v140 offset:416
    ds_load_b128 v[10:13], v140 offset:448
    ds_load_b128 v[14:17], v140 offset:480
    ds_load_b32 v129, v141 offset:12
    s_wait_asynccnt 0xf
    ds_load_b128 v[18:21], v80
    ds_load_b128 v[22:25], v110
    ds_load_b128 v[26:29], v111
    ds_load_b128 v[30:33], v114
    ds_load_b32 v130, v128
    s_wait_dscnt 0x0
    v_add_nc_u64_e32 v[136:137], v[62:63], v[132:133]
    global_load_async_to_lds_b128 v99, v[134:135], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[134:135], v[64:65], v[132:133]
    v_add_nc_u64_e32 v[138:139], v[66:67], v[132:133]
    v_add_nc_u64_e32 v[132:133], v[74:75], v[132:133]
    global_load_async_to_lds_b128 v112, v[136:137], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v113, v[134:135], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v115, v[138:139], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v119, v[132:133], off th:TH_LOAD_NT
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[18:33], v[2:17], v[34:41], v130, v129
    s_cmp_lt_u32 s2, 12
    s_mov_b32 s2, s3
    s_cbranch_scc1 .L_190d0
    v_nop
    v_nop
    v_nop
    v_nop
    v_ashrrev_i32_e32 v2, 31, v58
    v_readfirstlane_b32 s3, v55
    v_readfirstlane_b32 s2, v54
    v_readfirstlane_b32 s5, v43
    v_readfirstlane_b32 s4, v42
    v_lshrrev_b32_e32 v2, 26, v2
    v_readfirstlane_b32 s9, v47
    v_readfirstlane_b32 s8, v46
    v_readfirstlane_b32 s7, v49
    v_readfirstlane_b32 s6, v48
    v_add_nc_u32_e32 v2, v58, v2
    v_readfirstlane_b32 s13, v57
    v_readfirstlane_b32 s12, v56
    v_readfirstlane_b32 s15, v51
    v_readfirstlane_b32 s14, v50
    v_and_b32_e32 v4, 0xffffffc0, v2
    v_ashrrev_i32_e32 v2, 6, v2
    v_readfirstlane_b32 s25, v53
    v_readfirstlane_b32 s24, v52
    v_cmp_ne_u32_e64 s0, v58, v4
    v_add_nc_u32_e32 v2, s16, v2
    v_sub_nc_u32_e32 v4, v58, v4
    s_and_b32 s0, vcc_lo, s0
    v_lshlrev_b32_e32 v4, 7, v4
    v_cndmask_b32_e64 v3, 0, 1, s0
    v_ashrrev_i32_e32 v5, 31, v4
    v_sub_nc_u32_e32 v2, v2, v3
    v_min_i32_e32 v2, 0x7e3, v2
    v_ashrrev_i32_e32 v3, 31, v2
    v_lshlrev_b64_e32 v[2:3], 13, v[2:3]
    v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    v_add_nc_u64_e32 v[2:3], v[2:3], v[4:5]
    global_prefetch_b8 v[2:3], off
    v_add_nc_u32_e32 v2, 16, v122
    v_lshl_add_u32 v58, v2, 7, v123
    v_lshl_add_u32 v60, v2, 2, v121
    ds_load_b128 v[2:5], v58
    ds_load_b128 v[6:9], v58 offset:32
    ds_load_b128 v[10:13], v58 offset:64
    ds_load_b128 v[14:17], v58 offset:96
    ds_load_b32 v54, v60
    s_wait_asynccnt 0xf
    ds_load_b128 v[18:21], v89
    ds_load_b128 v[22:25], v92
    ds_load_b128 v[26:29], v93
    ds_load_b128 v[30:33], v94
    ds_load_b32 v55, v125
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[18:33], v[2:17], v[34:41], v55, v54
    ds_load_b128 v[2:5], v58 offset:128
    ds_load_b128 v[6:9], v58 offset:160
    ds_load_b128 v[10:13], v58 offset:192
    ds_load_b128 v[14:17], v58 offset:224
    ds_load_b32 v42, v60 offset:4
    s_wait_asynccnt 0xa
    ds_load_b128 v[18:21], v84
    ds_load_b128 v[22:25], v86
    ds_load_b128 v[26:29], v87
    ds_load_b128 v[30:33], v88
    ds_load_b32 v43, v126
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[18:33], v[2:17], v[34:41], v43, v42
    ds_load_b128 v[2:5], v58 offset:256
    ds_load_b128 v[6:9], v58 offset:288
    ds_load_b128 v[10:13], v58 offset:320
    ds_load_b128 v[14:17], v58 offset:352
    ds_load_b32 v42, v60 offset:8
    s_wait_asynccnt 0x5
    ds_load_b128 v[18:21], v81
    ds_load_b128 v[22:25], v82
    ds_load_b128 v[26:29], v83
    ds_load_b128 v[30:33], v120
    ds_load_b32 v43, v127
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[18:33], v[2:17], v[34:41], v43, v42
    ds_load_b128 v[2:5], v58 offset:384
    ds_load_b128 v[6:9], v58 offset:416
    ds_load_b128 v[10:13], v58 offset:448
    ds_load_b128 v[14:17], v58 offset:480
    ds_load_b32 v42, v60 offset:12
    s_wait_asynccnt 0x0
    ds_load_b128 v[18:21], v80
    ds_load_b128 v[22:25], v110
    ds_load_b128 v[26:29], v111
    ds_load_b128 v[30:33], v114
    ds_load_b32 v43, v128
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[18:33], v[2:17], v[34:41], v43, v42
    s_barrier_signal -1
    v_nop
    v_nop
    v_nop
    v_nop
    v_lshlrev_b32_e32 v2, 11, v59
    v_lshlrev_b32_e32 v3, 5, v44
    v_cmp_gt_i32_e32 vcc_lo, 0x7e4, v78
    v_cmp_gt_i32_e64 s0, 5, v45
    v_cmp_eq_u32_e64 s1, 0, v79
    v_add3_u32 v2, v2, 0, v3
    s_and_b32 s0, vcc_lo, s0
    s_and_b32 s1, s0, s1
    v_lshl_add_u32 v3, v79, 10, v2
    s_barrier_wait 0xffff
    ds_store_b128 v3, v[38:41] offset:16
    ds_store_b128 v3, v[34:37]
    s_wait_dscnt 0x0
    s_barrier_signal -1
    s_barrier_wait 0xffff
    s_and_saveexec_b32 s0, s1
    s_cbranch_execz .L_197c8
    v_lshlrev_b32_e32 v3, 3, v85
    ds_load_b128 v[4:7], v2 offset:1040
    ds_load_b128 v[8:11], v2 offset:1024
    ds_load_b128 v[12:15], v2
    ds_load_b128 v[16:19], v2 offset:16
    v_mul_lo_u32 v2, 0x7e40, v45
    v_lshlrev_b32_e32 v22, 5, v85
    v_lshlrev_b32_e32 v23, 6, v59
    v_lshl_add_u32 v20, v78, 4, v3
    v_lshl_add_u32 v22, v45, 9, v22
    v_ashrrev_i32_e32 v3, 31, v2
    v_ashrrev_i32_e32 v21, 31, v20
    v_add_nc_u64_e32 v[2:3], v[20:21], v[2:3]
    v_add3_u32 v20, v23, v22, 0
    s_wait_dscnt 0x1
    v_pk_add_f32 v[10:11], v[14:15], v[10:11]
    s_wait_dscnt 0x0
    v_pk_add_f32 v[6:7], v[18:19], v[6:7]
    v_pk_add_f32 v[4:5], v[16:17], v[4:5]
    v_pk_add_f32 v[8:9], v[12:13], v[8:9]
    v_lshl_add_u64 v[2:3], v[2:3], 2, s[8:9]
    ds_store_b128 v20, v[4:7] offset:16400
    ds_store_b128 v20, v[8:11] offset:16384
    s_clause 0x1
    global_store_b128 v[2:3], v[8:11], off
    global_store_b128 v[2:3], v[4:7], off offset:16
.L_197c8:
    s_or_b32 exec_lo, exec_lo, s0
    s_wait_storecnt_dscnt 0x0
    s_barrier_signal -1
    v_readlane_b32 s0, v255, 0
    s_and_b32 s0, s0, exec_lo
    s_cselect_b32 s0, 1, 0
    s_cmp_lg_u32 s0, 1
    s_barrier_wait 0xffff
    s_cbranch_scc1 .L_1ab84
    v_mov_b32_e32 v2, 0
    s_clause 0x1
    global_load_b128 v[6:9], v2, s[38:39] offset:152
    global_load_b128 v[10:13], v2, s[38:39] offset:176
    v_ashrrev_i32_e32 v3, 31, v1
    v_cmp_gt_i32_e32 vcc_lo, 0, v1
    v_mov_b32_e32 v5, v2
    v_lshrrev_b32_e32 v3, 27, v3
    v_add_nc_u32_e32 v3, v1, v3
    v_and_b32_e32 v4, 0xffffffe0, v3
    v_ashrrev_i32_e32 v3, 5, v3
    v_sub_nc_u32_e32 v108, v1, v4
    v_cmp_ne_u32_e64 s0, v1, v4
    v_mov_b32_e32 v4, v2
    v_lshlrev_b32_e32 v109, 4, v108
    s_and_b32 vcc_lo, vcc_lo, s0
    s_mov_b32 s0, exec_lo
    v_subrev_co_ci_u32_e64 v66, null, 0, v3, vcc_lo
    v_add3_u32 v14, 0x1080, 0, v109
    v_mov_b32_e32 v3, v2
    v_mad_u32 v14, 0x210, v66, v14
    ds_store_b128 v14, v[2:5]
    s_wait_loadcnt 0x1
    v_readfirstlane_b32 s9, v7
    v_readfirstlane_b32 s8, v6
    v_readfirstlane_b32 s27, v9
    v_readfirstlane_b32 s26, v8
    s_wait_loadcnt 0x0
    s_wait_kmcnt 0x0
    v_readfirstlane_b32 s29, v11
    v_readfirstlane_b32 s28, v10
    v_readfirstlane_b32 s31, v13
    v_readfirstlane_b32 s30, v12
    v_cmpx_gt_i32_e32 32, v1
    s_cbranch_execz .L_198f8
    global_load_b32 v2, v2, s[4:5]
    v_lshlrev_b32_e32 v4, 3, v1
    v_lshl_add_u32 v6, v1, 4, 0
    v_ashrrev_i32_e32 v5, 31, v4
    s_wait_loadcnt 0x0
    v_ashrrev_i32_e32 v3, 31, v2
    v_lshlrev_b64_e32 v[2:3], 9, v[2:3]
    v_add_nc_u64_e32 v[2:3], s[6:7], v[2:3]
    v_lshl_add_u64 v[2:3], v[4:5], 1, v[2:3]
    global_load_b128 v[2:5], v[2:3], off
    s_wait_loadcnt 0x0
    ds_store_b128 v6, v[2:5]
.L_198f8:
    s_or_b32 exec_lo, exec_lo, s0
    s_mov_b32 s0, exec_lo
    v_cmpx_eq_u32_e32 0, v1
    v_mov_b64_e32 v[2:3], 0x8000000000000000
    v_mov_b32_e32 v1, 0
    ds_store_b64 v1, v[2:3] offset:8512
    s_or_b32 exec_lo, exec_lo, s0
    v_bfe_i32 v1, v108, 0, 8
    v_lshl_add_u32 v67, s17, 3, v66
    v_cmp_gt_i32_e32 vcc_lo, 0, v108
    v_lshlrev_b32_e32 v76, 3, v108
    v_readlane_b32 s40, v255, 6
    v_lshrrev_b16 v1.l, 11, v1.l
    v_readlane_b32 s42, v255, 8
    v_readlane_b32 s43, v255, 9
    v_ashrrev_i32_e32 v77, 31, v76
    v_or_b32_e32 v80, s17, v108
    v_and_b16 v1.l, v1.l, 15
    v_cmp_eq_u32_e64 s1, 0, v66
.if RANK == 0
    s_add_nc_u64 s[20:21], s[42:43], s[64:65]
.endif
.if RANK == 1
    v_readlane_b32 s41, v255, 7
.endif
.if RANK == 2 || RANK == 3
    s_add_nc_u64 s[22:23], s[42:43], s[64:65]
.endif
    v_lshlrev_b64_e32 v[68:69], 1, v[76:77]
.if RANK == 0 || RANK == 2 || RANK == 3
    s_add_nc_u64 s[42:43], s[14:15], 0x800
.endif
.if RANK == 1
    v_cmp_eq_u32_e64 s5, 0, v80
.endif
    v_add_nc_u16 v2.l, v108.l, v1.l
.if RANK == 0 || RANK == 2 || RANK == 3
    v_cmp_eq_u32_e64 s5, 0, v80
    v_readlane_b32 s41, v255, 7
.endif
    v_readlane_b32 s44, v255, 10
.if RANK == 1
    v_readlane_b32 s45, v255, 11
    v_readlane_b32 s46, v255, 12
.endif
    v_add_nc_u64_e32 v[80:81], s[6:7], v[68:69]
    v_bfe_i32 v1, v2, 0, 8
.if RANK == 0 || RANK == 2 || RANK == 3
    v_add_nc_u64_e32 v[82:83], s[42:43], v[68:69]
    v_readlane_b32 s45, v255, 11
    v_readlane_b32 s46, v255, 12
.endif
    v_readlane_b32 s47, v255, 13
.if RANK == 1
    v_mov_b64_e32 v[78:79], 0x8000000000000000
    v_cmp_ne_u32_e64 s4, 1, v108
    v_mov_b32_e32 v110, 0x1800000
.endif
    v_ashrrev_i16 v3.l, 4, v1.l
    v_and_b16 v1.l, v2.l, -16
.if RANK == 0
    v_mov_b64_e32 v[78:79], 0x8000000000000000
    v_cmp_ne_u32_e64 s4, 0, v108
    v_mov_b32_e32 v110, 0x1800000
.endif
.if RANK == 1
    s_add_nc_u64 s[20:21], s[40:41], s[64:65]
    s_add_nc_u64 s[22:23], s[44:45], s[64:65]
    s_add_nc_u64 s[40:41], s[46:47], s[64:65]
.endif
.if RANK == 2
    v_mov_b64_e32 v[78:79], 0x8000000000000000
    v_cmp_ne_u32_e64 s4, 2, v108
    v_mov_b32_e32 v110, 0x1800000
.endif
.if RANK == 3
    v_mov_b64_e32 v[78:79], 0x8000000000000000
    v_cmp_ne_u32_e64 s4, 3, v108
    v_mov_b32_e32 v110, 0x1800000
.endif
    v_bfe_i32 v2, v3, 0, 16
    v_sub_nc_u16 v70.l, v108.l, v1.l
    v_min_i32_e32 v3, 0x7e3, v67
.if RANK == 0
    s_add_nc_u64 s[22:23], s[44:45], s[64:65]
    s_add_nc_u64 s[38:39], s[62:63], 0x56c0
.endif
.if RANK == 1
    s_add_nc_u64 s[38:39], s[62:63], 0x56c0
    s_mov_b32 s11, 0
.endif
.if RANK == 2
    s_add_nc_u64 s[20:21], s[40:41], s[64:65]
    s_add_nc_u64 s[40:41], s[46:47], s[64:65]
.endif
.if RANK == 3
    s_add_nc_u64 s[20:21], s[40:41], s[64:65]
    s_add_nc_u64 s[40:41], s[44:45], s[64:65]
.endif
    v_lshlrev_b32_e32 v1, 4, v2
    v_bfe_i32 v71, v70, 0, 8
    v_lshlrev_b32_e32 v72, 4, v3
    v_bfe_i32 v70, v70, 0, 8
.if RANK == 0
    s_mov_b32 s11, 0
.endif
.if RANK == 1
    s_mov_b32 s16, 0xbf317218
.endif
.if RANK == 2 || RANK == 3
    s_add_nc_u64 s[38:39], s[62:63], 0x56c0
.endif
    v_cmp_ne_u32_e64 s0, v108, v1
    v_min_i32_e32 v73, 0, v71
    v_add_nc_u32_e32 v4, v72, v71
    v_mov_b32_e32 v1, 0
.if RANK == 0 || RANK == 2 || RANK == 3
    v_mad_i32_i24 v68, 0x210, v71, 0
.endif
.if RANK == 1
    s_mov_b32 s33, 0x76543210
.endif
    s_and_b32 vcc_lo, vcc_lo, s0
    v_cmp_eq_u32_e64 s0, 0, v108
    v_subrev_co_ci_u32_e64 v85, null, 0, v2, vcc_lo
    v_ashrrev_i32_e32 v5, 31, v4
    v_mul_i32_i24_e32 v2, 6, v73
    v_cmp_gt_i32_e32 vcc_lo, 0x7e4, v67
    v_lshlrev_b32_e32 v6, 4, v85
    v_lshl_add_u32 v84, v85, 3, v72
    v_lshlrev_b64_e32 v[4:5], 9, v[4:5]
    v_ashrrev_i32_e32 v3, 31, v2
    v_mov_b16_e32 v67.l, v70.l
    v_ashrrev_i32_e32 v7, 31, v6
    v_lshl_add_u32 v112, v66, 1, v85
    v_mul_lo_u32 v66, 0x9e3779b1, v84
    v_lshlrev_b64_e32 v[2:3], 5, v[2:3]
    v_cmp_gt_i16_e64 s6, 1, v67.l
    v_lshl_add_u64 v[6:7], v[6:7], 1, s[2:3]
    v_lshlrev_b32_e32 v67, 5, v85
    v_mul_i32_i24_e32 v111, 5, v73
    v_cmp_gt_i32_e64 s2, 8, v108
    v_add_nc_u64_e32 v[2:3], s[8:9], v[2:3]
    v_add_nc_u64_e32 v[14:15], v[6:7], v[4:5]
.if RANK == 0
    v_add_nc_u32_e32 v113, v67, v68
    v_add_nc_u32_e32 v67, 0x9e3779b1, v66
.endif
.if RANK == 1
    v_add_nc_u32_e32 v70, 0xb669f753, v66
    v_add_nc_u32_e32 v72, 0xf2d8eab5, v66
.endif
.if RANK == 2
    v_add_nc_u32_e32 v113, v67, v68
    v_add_nc_u32_e32 v67, 0xb7871480, v66
.endif
.if RANK == 3
    v_add_nc_u32_e32 v113, v67, v68
    v_add_nc_u32_e32 v67, 0x934a9ec0, v66
.endif
    global_load_b32 v87, v1, s[8:9] offset:12
    s_clause 0x1
    global_load_b64 v[74:75], v[2:3], off offset:12
    global_load_b32 v89, v[2:3], off offset:28
    s_clause 0x1
    global_load_b128 v[6:9], v[14:15], off offset:16
    global_load_b128 v[2:5], v[14:15], off
.if RANK == 0
    v_add_nc_u32_e32 v68, 0x3c6ef362, v66
.endif
.if RANK == 1
    s_add_nc_u64 s[8:9], s[42:43], s[64:65]
.endif
.if RANK == 2
    v_add_nc_u32_e32 v68, 0x55be8e31, v66
.endif
.if RANK == 3
    v_add_nc_u32_e32 v68, 0x31821871, v66
.endif
    v_add_nc_u64_e32 v[16:17], 64, v[14:15]
    v_add_nc_u64_e32 v[22:23], 0x80, v[14:15]
    v_add_nc_u64_e32 v[30:31], 0xc0, v[14:15]
    v_add_nc_u64_e32 v[38:39], 0x100, v[14:15]
    v_add_nc_u64_e32 v[46:47], 0x140, v[14:15]
    v_add_nc_u64_e32 v[54:55], 0x180, v[14:15]
    v_add_nc_u64_e32 v[62:63], 0x1c0, v[14:15]
    s_clause 0x6
    global_load_b128 v[10:13], v[14:15], off offset:64
    global_load_b128 v[18:21], v[14:15], off offset:128
    global_load_b128 v[26:29], v[14:15], off offset:192
    global_load_b128 v[34:37], v[14:15], off offset:256
    global_load_b128 v[42:45], v[14:15], off offset:320
    global_load_b128 v[50:53], v[14:15], off offset:384
    global_load_b128 v[58:61], v[14:15], off offset:448
    global_load_b128 v[14:17], v[16:17], off offset:16
    global_load_b128 v[22:25], v[22:23], off offset:16
    global_load_b128 v[30:33], v[30:31], off offset:16

// ==== tail: head: logits ====
    global_load_b128 v[38:41], v[38:39], off offset:16
    global_load_b128 v[46:49], v[46:47], off offset:16
    global_load_b128 v[54:57], v[54:55], off offset:16
    global_load_b128 v[62:65], v[62:63], off offset:16
.if RANK == 0
    v_add_nc_u32_e32 v69, 0xdaa66d13, v66
    v_add_nc_u32_e32 v70, 0x78dde6c4, v66
    v_add_nc_u32_e32 v71, 0x17156075, v66
    v_add_nc_u32_e32 v72, 0xb54cda26, v66
    v_add_nc_u32_e32 v73, 0x538453d7, v66
.endif
.if RANK == 1
    s_add_nc_u64 s[42:43], s[14:15], 0x800
    v_add_nc_u32_e32 v73, 0x91106466, v66
    v_add_nc_u64_e32 v[82:83], s[42:43], v[68:69]
    v_mad_i32_i24 v68, 0x210, v71, 0
    v_add_nc_u32_e32 v69, 0x18327da2, v66
    v_add_nc_u32_e32 v71, 0x54a17104, v66
.endif
.if RANK == 2
    v_add_nc_u32_e32 v69, 0xf3f607e2, v66
    v_add_nc_u32_e32 v70, 0x922d8193, v66
    v_add_nc_u32_e32 v71, 0x3064fb44, v66
    v_add_nc_u32_e32 v72, 0xce9c74f5, v66
    v_add_nc_u32_e32 v73, 0x6cd3eea6, v66
    v_add_nc_u32_e32 v66, 0xb0b6857, v66
.endif
.if RANK == 3
    v_add_nc_u32_e32 v69, 0xcfb99222, v66
    v_add_nc_u32_e32 v70, 0x6df10bd3, v66
    v_add_nc_u32_e32 v71, 0xc288584, v66
    v_add_nc_u32_e32 v72, 0xaa5fff35, v66
    v_add_nc_u32_e32 v73, 0x489778e6, v66
    v_add_nc_u32_e32 v66, 0xe6cef297, v66
.endif
    v_cmp_gt_i32_e64 s3, 4, v108
.if RANK == 0
    v_xor_b32_e32 v86, -4, v84
    v_xor_b32_e32 v88, -3, v84
    v_xor_b32_e32 v90, -2, v84
    v_not_b32_e32 v92, v84
    v_xor_b32_e32 v94, -8, v84
    v_xor_b32_e32 v96, -7, v84
    v_xor_b32_e32 v98, -6, v84
    v_xor_b32_e32 v100, -5, v84
.endif
.if RANK == 1
    v_sub_nc_u32_e32 v86, 0xffff81bc, v84
    v_add_nc_u32_e32 v113, v67, v68
    v_add_nc_u32_e32 v67, 0xdbc38a40, v66
    v_add_nc_u32_e32 v68, 0x79fb03f1, v66
    v_add_nc_u32_e32 v66, 0x2f47de17, v66
    v_sub_nc_u32_e32 v88, 0xffff81bd, v84
    v_sub_nc_u32_e32 v90, 0xffff81be, v84
    v_sub_nc_u32_e32 v92, 0xffff81bf, v84
    v_sub_nc_u32_e32 v94, 0xffff81b8, v84
    v_sub_nc_u32_e32 v96, 0xffff81b9, v84
    v_sub_nc_u32_e32 v98, 0xffff81ba, v84
    v_sub_nc_u32_e32 v100, 0xffff81bb, v84
.endif
.if RANK == 2
    v_sub_nc_u32_e32 v86, 0xffff037c, v84
    v_sub_nc_u32_e32 v88, 0xffff037d, v84
    v_sub_nc_u32_e32 v90, 0xffff037e, v84
    v_sub_nc_u32_e32 v92, 0xffff037f, v84
    v_sub_nc_u32_e32 v94, 0xffff0378, v84
    v_sub_nc_u32_e32 v96, 0xffff0379, v84
    v_sub_nc_u32_e32 v98, 0xffff037a, v84
    v_sub_nc_u32_e32 v100, 0xffff037b, v84
.endif
.if RANK == 3
    v_sub_nc_u32_e32 v86, 0xfffe853c, v84
    v_sub_nc_u32_e32 v88, 0xfffe853d, v84
    v_sub_nc_u32_e32 v90, 0xfffe853e, v84
    v_sub_nc_u32_e32 v92, 0xfffe853f, v84
    v_sub_nc_u32_e32 v94, 0xfffe8538, v84
    v_sub_nc_u32_e32 v96, 0xfffe8539, v84
    v_sub_nc_u32_e32 v98, 0xfffe853a, v84
    v_sub_nc_u32_e32 v100, 0xfffe853b, v84
.endif
    v_ashrrev_i32_e32 v85, 31, v84
.if RANK == 0
    s_add_nc_u64 s[8:9], s[40:41], s[64:65]
    s_add_nc_u64 s[40:41], s[46:47], s[64:65]
    s_mov_b32 s16, 0xbf317218
    s_mov_b32 s33, 0x76543210
.endif
.if RANK == 2
    s_add_nc_u64 s[8:9], s[44:45], s[64:65]
    s_mov_b32 s11, 0
    s_mov_b32 s16, 0xbf317218
    s_mov_b32 s33, 0x76543210
.endif
.if RANK == 3
    s_add_nc_u64 s[8:9], s[46:47], s[64:65]
    s_mov_b32 s11, 0
    s_mov_b32 s16, 0xbf317218
    s_mov_b32 s33, 0x76543210
.endif
    s_mov_b32 s34, 0
    s_add_nc_u64 s[18:19], s[8:9], 0xb20000
    s_add_nc_u64 s[20:21], s[20:21], 0xb20000
    s_add_nc_u64 s[22:23], s[22:23], 0xb20000
    s_add_nc_u64 s[40:41], s[40:41], 0xb20000
    s_wait_loadcnt 0x12
    v_readfirstlane_b32 s7, v87
    s_wait_loadcnt 0x11
    v_mov_b32_e32 v102, v75
    s_wait_loadcnt 0x10
    v_xor_b32_e32 v87, 0x68e31da4, v89
    v_mov_b32_e32 v103, v75
    s_cmp_eq_u32 s7, 0
    s_cselect_b32 s35, -1, 0
    s_and_b32 s6, s6, vcc_lo
    s_lshr_b32 s7, s17, 1
    s_and_b32 s48, s0, vcc_lo
    s_and_b32 s49, s6, s35
    s_and_b32 s50, s7, 56
    v_cmp_eq_u32_e64 s6, 0, v74
    v_mov_b32_e32 v74, v75
.if RANK == 0
    v_xor_b32_e32 v114, v87, v66
    v_xor_b32_e32 v115, v87, v67
    v_xor_b32_e32 v116, v87, v68
    v_xor_b32_e32 v117, v87, v69
    v_xor_b32_e32 v118, v87, v70
    v_xor_b32_e32 v119, v87, v71
    v_xor_b32_e32 v120, v87, v72
    v_xor_b32_e32 v121, v87, v73
.endif
.if RANK == 1 || RANK == 2 || RANK == 3
    v_xor_b32_e32 v114, v87, v67
    v_xor_b32_e32 v115, v87, v68
    v_xor_b32_e32 v116, v87, v69
    v_xor_b32_e32 v117, v87, v70
    v_xor_b32_e32 v118, v87, v71
    v_xor_b32_e32 v119, v87, v72
    v_xor_b32_e32 v120, v87, v73
    v_xor_b32_e32 v121, v87, v66
.endif
    s_wait_loadcnt_dscnt 0x0
    s_barrier_signal 2
    s_cmp_eq_u32 s17, 0
    s_cselect_b32 s17, -1, 0
    s_or_b32 s51, s100, 0x800003d0
    s_barrier_wait 1
    s_branch .L_19d30
.L_19d24:
    s_add_co_i32 s34, s34, 1
    s_cmp_lg_u32 s34, 5
    s_cbranch_scc0 .L_1ab84
.L_19d30:
    ds_load_b128 v[66:69], v113
    ds_load_b128 v[70:73], v113 offset:16
    ds_load_b128 v[126:129], v113 offset:80
    ds_load_b128 v[122:125], v113 offset:64
    s_lshl_b32 s42, s34, 4
    s_and_b32 s7, s35, exec_lo
    v_add_nc_u32_e32 v87, s42, v112
    s_cselect_b32 s7, 1, 0
    s_wait_dscnt 0x2
    v_wmma_f32_16x16x32_bf16 v[130:137], v[2:9], v[66:73], 0
    ds_load_b128 v[70:73], v113 offset:144
    ds_load_b128 v[66:69], v113 offset:128
    v_lshl_add_u32 v87, v87, 5, 0
    s_cmp_lg_u32 s7, 1
    s_wait_dscnt 0x2
    v_wmma_f32_16x16x32_bf16 v[130:137], v[10:17], v[122:129], v[130:137]
    ds_load_b128 v[126:129], v113 offset:208
    ds_load_b128 v[122:125], v113 offset:192
    s_wait_dscnt 0x2
    v_wmma_f32_16x16x32_bf16 v[130:137], v[18:25], v[66:73], v[130:137]
    ds_load_b128 v[70:73], v113 offset:272
    ds_load_b128 v[66:69], v113 offset:256
    s_wait_dscnt 0x2
    v_wmma_f32_16x16x32_bf16 v[130:137], v[26:33], v[122:129], v[130:137]
    ds_load_b128 v[126:129], v113 offset:336
    ds_load_b128 v[122:125], v113 offset:320
    s_wait_dscnt 0x2
    v_wmma_f32_16x16x32_bf16 v[130:137], v[34:41], v[66:73], v[130:137]
    ds_load_b128 v[70:73], v113 offset:400
    ds_load_b128 v[66:69], v113 offset:384
    s_wait_dscnt 0x2
    v_wmma_f32_16x16x32_bf16 v[130:137], v[42:49], v[122:129], v[130:137]
    ds_load_b128 v[126:129], v113 offset:464
    ds_load_b128 v[122:125], v113 offset:448
    s_wait_dscnt 0x2
    v_wmma_f32_16x16x32_bf16 v[130:137], v[50:57], v[66:73], v[130:137]
    ds_load_b128 v[66:69], v87 offset:16384
    ds_load_b128 v[70:73], v87 offset:16400
    s_wait_dscnt 0x2
    v_wmma_f32_16x16x32_bf16 v[130:137], v[58:65], v[122:129], v[130:137]
    s_wait_dscnt 0x1
    v_nop
    v_nop
    v_nop
    v_nop
    v_pk_add_f32 v[66:67], v[130:131], v[66:67]
    v_pk_add_f32 v[68:69], v[132:133], v[68:69]
    s_wait_dscnt 0x0
    v_pk_add_f32 v[70:71], v[134:135], v[70:71]
    v_pk_add_f32 v[72:73], v[136:137], v[72:73]
    v_xor_b32_e32 v87, 0x7fffffff, v66
    v_cmp_gt_i32_e32 vcc_lo, 0, v66
    v_xor_b32_e32 v89, 0x7fffffff, v67
    v_cndmask_b32_e32 v93, v66, v87, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v67
    v_xor_b32_e32 v87, 0x7fffffff, v68
    v_cndmask_b32_e32 v91, v67, v89, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v68
    v_max_i64 v[104:105], v[92:93], v[90:91]
    v_cndmask_b32_e32 v89, v68, v87, vcc_lo
    v_xor_b32_e32 v87, 0x7fffffff, v69
    v_cmp_gt_i32_e32 vcc_lo, 0, v69
    v_cndmask_b32_e32 v87, v69, v87, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v70
    v_max_i64 v[104:105], v[104:105], v[88:89]
    v_max_i64 v[104:105], v[104:105], v[86:87]
    v_xor_b32_e32 v87, 0x7fffffff, v70
    v_cndmask_b32_e32 v101, v70, v87, vcc_lo
    v_xor_b32_e32 v87, 0x7fffffff, v71
    v_cmp_gt_i32_e32 vcc_lo, 0, v71
    v_cndmask_b32_e32 v99, v71, v87, vcc_lo
    v_xor_b32_e32 v87, 0x7fffffff, v72
    v_cmp_gt_i32_e32 vcc_lo, 0, v72
    v_cndmask_b32_e32 v97, v72, v87, vcc_lo
    v_xor_b32_e32 v87, 0x7fffffff, v73
    v_cmp_gt_i32_e32 vcc_lo, 0, v73
    v_cndmask_b32_e32 v95, v73, v87, vcc_lo
    v_max_i64 v[104:105], v[104:105], v[100:101]
    v_max_i64 v[104:105], v[104:105], v[98:99]
    v_max_i64 v[104:105], v[104:105], v[96:97]
    v_max_i64 v[104:105], v[104:105], v[94:95]
    s_cbranch_scc1 .L_1a5ac
    v_add_nc_u32_e32 v87, s34, v111
    v_pk_mul_f32 v[130:131], v[74:75], v[66:67]
    v_mul_lo_u32 v87, 0x85ebca77, v87
    v_xor_b32_e32 v93, v116, v87
    v_xor_b32_e32 v95, v117, v87
    v_xor_b32_e32 v89, v114, v87
    v_xor_b32_e32 v91, v115, v87
    v_xor_b32_e32 v99, v119, v87
    v_lshrrev_b32_e32 v107, 16, v93
    v_lshrrev_b32_e32 v106, 16, v95
    v_lshrrev_b32_e32 v122, 16, v89
    v_lshrrev_b32_e32 v123, 16, v91
    v_xor_b32_e32 v101, v120, v87
    v_xor_b32_e32 v93, v107, v93
    v_xor_b32_e32 v95, v106, v95
    v_lshrrev_b32_e32 v106, 16, v99
    v_xor_b32_e32 v91, v123, v91
    v_xor_b32_e32 v89, v122, v89
    v_mul_lo_u32 v93, 0x7feb352d, v93
    v_mul_lo_u32 v95, 0x7feb352d, v95
    v_xor_b32_e32 v99, v106, v99
    v_mul_lo_u32 v91, 0x7feb352d, v91
    v_mul_lo_u32 v89, 0x7feb352d, v89
    v_lshrrev_b32_e32 v107, 16, v101
    v_xor_b32_e32 v97, v118, v87
    v_xor_b32_e32 v87, v121, v87
    v_lshrrev_b32_e32 v123, 15, v93
    v_lshrrev_b32_e32 v106, 15, v95
    v_xor_b32_e32 v101, v107, v101
    v_lshrrev_b32_e32 v107, 15, v91
    v_lshrrev_b32_e32 v124, 16, v97
    v_xor_b32_e32 v93, v123, v93
    v_xor_b32_e32 v95, v106, v95
    v_lshrrev_b32_e32 v106, 15, v89
    v_xor_b32_e32 v91, v107, v91
    v_xor_b32_e32 v97, v124, v97
    v_mul_lo_u32 v93, 0x846ca68b, v93
    v_mul_lo_u32 v95, 0x846ca68b, v95
    v_xor_b32_e32 v89, v106, v89
    v_mul_lo_u32 v91, 0x846ca68b, v91
    v_mul_lo_u32 v97, 0x7feb352d, v97
    v_mul_lo_u32 v99, 0x7feb352d, v99
    v_lshrrev_b32_e32 v122, 16, v87
    v_mul_lo_u32 v89, 0x846ca68b, v89
    v_lshrrev_b32_e32 v107, 25, v93
    v_lshrrev_b32_e32 v106, 25, v95
    v_lshrrev_b32_e32 v95, 9, v95
    v_lshrrev_b32_e32 v93, 9, v93
    v_lshrrev_b32_e32 v124, 25, v91
    v_lshrrev_b32_e32 v91, 9, v91
    v_xor_b32_e32 v87, v122, v87
    v_xor_b32_e32 v95, v106, v95
    v_xor_b32_e32 v93, v107, v93
    v_lshrrev_b32_e32 v125, 25, v89
    v_lshrrev_b32_e32 v89, 9, v89
    v_lshrrev_b32_e32 v122, 15, v97
    v_cvt_f32_u32_e32 v107, v95
    v_cvt_f32_u32_e32 v106, v93
    v_lshrrev_b32_e32 v123, 15, v99
    v_xor_b32_e32 v91, v124, v91
    v_xor_b32_e32 v89, v125, v89
    v_mul_lo_u32 v101, 0x7feb352d, v101
    v_pk_add_f32 v[106:107], v[106:107], 0.5 op_sel_hi:[1,0]
    v_mul_lo_u32 v87, 0x7feb352d, v87
    v_xor_b32_e32 v97, v122, v97
    v_xor_b32_e32 v99, v123, v99
    v_cvt_f32_u32_e32 v123, v91
    v_cvt_f32_u32_e32 v122, v89
    v_pk_mul_f32 v[106:107], 0x34000000, v[106:107] op_sel_hi:[0,1]
    v_lshrrev_b32_e32 v93, 15, v101
    v_mul_lo_u32 v91, 0x846ca68b, v97
    v_lshrrev_b32_e32 v95, 15, v87
    v_pk_add_f32 v[122:123], v[122:123], 0.5 op_sel_hi:[1,0]
    v_cmp_gt_f32_e32 vcc_lo, 0x800000, v107
    v_cmp_gt_f32_e64 s7, 0x800000, v106
    v_xor_b32_e32 v89, v93, v101
    v_xor_b32_e32 v87, v95, v87
    v_pk_mul_f32 v[122:123], 0x34000000, v[122:123] op_sel_hi:[0,1]
    v_cndmask_b32_e64 v93, 0, 32, vcc_lo
    v_cndmask_b32_e64 v95, 0, 32, s7
    v_mul_lo_u32 v97, 0x846ca68b, v99
    v_mul_lo_u32 v89, 0x846ca68b, v89
    v_cmp_gt_f32_e64 s8, 0x800000, v123
    v_cmp_gt_f32_e64 s9, 0x800000, v122
    v_ldexp_f32 v93, v107, v93
    v_ldexp_f32 v95, v106, v95
    v_cndmask_b32_e64 v106, 0, 0x42000000, vcc_lo
    v_cndmask_b32_e64 v99, 0, 32, s8
    v_cndmask_b32_e64 v101, 0, 32, s9
    v_log_f32_e32 v93, v93
    v_mul_lo_u32 v87, 0x846ca68b, v87
    v_log_f32_e32 v95, v95
    v_ldexp_f32 v99, v123, v99
    v_cndmask_b32_e64 v123, 0, 0x42000000, s7
    v_ldexp_f32 v101, v122, v101
    v_cndmask_b32_e64 v122, 0, 0x42000000, s9
    v_lshrrev_b32_e32 v124, 25, v91
    v_log_f32_e32 v99, v99
    v_sub_f32_e32 v107, v93, v106
    v_sub_f32_e32 v106, v95, v123
    v_log_f32_e32 v93, v101
    v_nop
    v_cndmask_b32_e64 v101, 0, 0x42000000, s8
    v_lshrrev_b32_e32 v125, 25, v87
    v_lshrrev_b32_e32 v87, 9, v87
    v_pk_mul_f32 v[106:107], v[106:107], s[16:17] op_sel_hi:[1,0]
    v_lshrrev_b32_e32 v95, 25, v97
    v_sub_f32_e32 v123, v99, v101
    v_lshrrev_b32_e32 v99, 25, v89
    v_sub_f32_e32 v122, v93, v122
    v_cmp_gt_f32_e32 vcc_lo, 0x800000, v107
    v_cmp_gt_f32_e64 s7, 0x800000, v106
    v_lshrrev_b32_e32 v89, 9, v89
    v_lshrrev_b32_e32 v97, 9, v97
    v_pk_mul_f32 v[122:123], v[122:123], s[16:17] op_sel_hi:[1,0]
    v_cndmask_b32_e64 v93, 0, 32, vcc_lo
    v_lshrrev_b32_e32 v91, 9, v91
    v_cndmask_b32_e64 v101, 0, 32, s7
    v_xor_b32_e32 v87, v125, v87
    v_cmp_gt_f32_e64 s8, 0x800000, v123
    v_xor_b32_e32 v89, v99, v89
    v_ldexp_f32 v93, v107, v93
    v_ldexp_f32 v101, v106, v101
    v_cndmask_b32_e64 v106, 0, 0x42000000, vcc_lo
    v_cndmask_b32_e64 v107, 0, 32, s8
    v_xor_b32_e32 v91, v124, v91
    v_xor_b32_e32 v95, v95, v97
    v_cvt_f32_u32_e32 v125, v87
    v_cvt_f32_u32_e32 v124, v89
    v_cmp_gt_f32_e32 vcc_lo, 0x800000, v122
    v_log_f32_e32 v93, v93
    v_ldexp_f32 v123, v123, v107
    v_cvt_f32_u32_e32 v127, v95
    v_cvt_f32_u32_e32 v126, v91
    v_cndmask_b32_e64 v87, 0, 32, vcc_lo
    v_pk_add_f32 v[124:125], v[124:125], 0.5 op_sel_hi:[1,0]
    v_log_f32_e32 v101, v101
    v_cndmask_b32_e64 v89, 0, 0x42000000, s7
    v_sub_f32_e32 v107, v93, v106
    v_log_f32_e32 v93, v123
    v_ldexp_f32 v87, v122, v87
    v_pk_add_f32 v[122:123], v[126:127], 0.5 op_sel_hi:[1,0]
    v_pk_mul_f32 v[124:125], 0x34000000, v[124:125] op_sel_hi:[0,1]
    v_cndmask_b32_e64 v91, 0, 0x42000000, s8
    v_sub_f32_e32 v106, v101, v89
    v_log_f32_e32 v87, v87
    v_pk_mul_f32 v[122:123], 0x34000000, v[122:123] op_sel_hi:[0,1]
    v_cmp_gt_f32_e64 s7, 0x800000, v125
    v_cmp_gt_f32_e64 s8, 0x800000, v124
    v_sub_f32_e32 v127, v93, v91
    v_cndmask_b32_e64 v97, 0, 0x42000000, vcc_lo
    v_cmp_gt_f32_e64 s9, 0x800000, v123
    v_cndmask_b32_e64 v89, 0, 32, s7
    v_cndmask_b32_e64 v91, 0, 32, s8
    v_cmp_gt_f32_e64 s10, 0x800000, v122
    v_cndmask_b32_e64 v99, 0, 0x42000000, s7
    v_cndmask_b32_e64 v93, 0, 32, s9
    v_ldexp_f32 v89, v125, v89
    v_ldexp_f32 v91, v124, v91
    v_cndmask_b32_e64 v95, 0, 32, s10
    v_cndmask_b32_e64 v101, 0, 0x42000000, s8
    v_ldexp_f32 v93, v123, v93
    v_log_f32_e32 v89, v89
    v_cndmask_b32_e64 v126, 0, 0x42000000, s9
    v_ldexp_f32 v95, v122, v95
    v_log_f32_e32 v91, v91
    v_cndmask_b32_e64 v128, 0, 0x42000000, s10
    v_log_f32_e32 v93, v93
    v_pk_mul_f32 v[122:123], v[102:103], v[68:69]
    v_log_f32_e32 v95, v95
    v_sub_f32_e32 v125, v89, v99
    v_pk_mul_f32 v[106:107], v[106:107], s[16:17] op_sel_hi:[1,0]
    v_sub_f32_e32 v124, v91, v101
    v_sub_f32_e32 v129, v93, v126
    v_sub_f32_e32 v126, v87, v97
    v_sub_f32_e32 v128, v95, v128
    v_pk_mul_f32 v[124:125], v[124:125], s[16:17] op_sel_hi:[1,0]
    v_pk_add_f32 v[106:107], v[122:123], v[106:107]
    v_pk_mul_f32 v[122:123], v[126:127], s[16:17] op_sel_hi:[1,0]
    v_pk_mul_f32 v[128:129], v[128:129], s[16:17] op_sel_hi:[1,0]
    v_cmp_gt_f32_e32 vcc_lo, 0x800000, v125
    v_cmp_gt_f32_e64 s9, 0x800000, v124
    v_xor_b32_e32 v101, 0x7fffffff, v107
    v_pk_add_f32 v[122:123], v[130:131], v[122:123]
    v_cmp_gt_f32_e64 s7, 0x800000, v129
    v_cndmask_b32_e64 v87, 0, 32, vcc_lo
    v_cmp_gt_f32_e64 s8, 0x800000, v128
    v_cndmask_b32_e64 v93, 0, 32, s9
    v_cndmask_b32_e64 v126, 0, 0x42000000, vcc_lo
    v_cndmask_b32_e64 v89, 0, 32, s7
    v_ldexp_f32 v87, v125, v87
    v_cndmask_b32_e64 v91, 0, 32, s8
    v_ldexp_f32 v93, v124, v93
    v_cndmask_b32_e64 v97, 0, 0x42000000, s7
    v_ldexp_f32 v89, v129, v89
    v_log_f32_e32 v87, v87
    v_ldexp_f32 v91, v128, v91
    v_log_f32_e32 v93, v93
    v_cndmask_b32_e64 v99, 0, 0x42000000, s8
    v_log_f32_e32 v89, v89
    v_cndmask_b32_e64 v128, 0, 0x42000000, s9
    v_log_f32_e32 v91, v91
    v_cmp_gt_i32_e32 vcc_lo, 0, v106
    v_sub_f32_e32 v127, v87, v126
    v_xor_b32_e32 v87, 0x7fffffff, v106
    v_sub_f32_e32 v126, v93, v128
    v_pk_mul_f32 v[130:131], v[102:103], v[72:73]
    v_sub_f32_e32 v125, v89, v97
    v_xor_b32_e32 v95, 0x7fffffff, v123
    v_sub_f32_e32 v124, v91, v99
    v_xor_b32_e32 v91, 0x7fffffff, v122
    v_cndmask_b32_e32 v89, v106, v87, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v122
    v_pk_mul_f32 v[126:127], v[126:127], s[16:17] op_sel_hi:[1,0]
    v_pk_mul_f32 v[124:125], v[124:125], s[16:17] op_sel_hi:[1,0]
    v_pk_mul_f32 v[128:129], v[74:75], v[70:71]
    v_cndmask_b32_e32 v93, v122, v91, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v107
    v_pk_add_f32 v[126:127], v[130:131], v[126:127]
    v_pk_add_f32 v[124:125], v[128:129], v[124:125]
    v_cndmask_b32_e32 v87, v107, v101, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v123
    v_xor_b32_e32 v101, 0x7fffffff, v127
    v_xor_b32_e32 v99, 0x7fffffff, v125
    v_xor_b32_e32 v106, 0x7fffffff, v124
    v_cndmask_b32_e32 v91, v123, v95, vcc_lo
    v_xor_b32_e32 v95, 0x7fffffff, v126
    v_cmp_gt_i32_e32 vcc_lo, 0, v126
    v_cndmask_b32_e32 v97, v126, v95, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v127
    v_cndmask_b32_e32 v95, v127, v101, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v125
    v_max_i64 v[122:123], v[86:87], v[94:95]
    v_cndmask_b32_e32 v99, v125, v99, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v124
    v_cndmask_b32_e32 v101, v124, v106, vcc_lo
    v_max_i64 v[106:107], v[88:89], v[96:97]
    v_max_i64 v[124:125], v[90:91], v[98:99]
    v_max_i64 v[126:127], v[92:93], v[100:101]
    v_max_i64 v[122:123], v[124:125], v[122:123]
    v_max_i64 v[106:107], v[126:127], v[106:107]
    v_max_i64 v[106:107], v[106:107], v[122:123]
    v_cndmask_b32_e64 v105, v105, v107, s6
    v_cndmask_b32_e64 v104, v104, v106, s6
.L_1a5ac:
    v_permlanex16_b32 v107, v105, s33, 0xfedcba98
    v_permlanex16_b32 v106, v104, s33, 0xfedcba98
    s_and_saveexec_b32 s7, s48
    s_cbranch_execz .L_1a62c
    v_max_i64 v[106:107], v[104:105], v[106:107]
    v_mov_b64_e32 v[104:105], 0x8000000000000000
    s_mov_b32 s8, exec_lo
.L_1a5e4:
    s_ctz_i32_b32 s9, s8
    s_wait_kmcnt 0x0
    v_readlane_b32 s45, v107, s9
    v_readlane_b32 s44, v106, s9
    s_lshl_b32 s9, 1, s9
    s_and_not1_b32 s8, s8, s9
    v_max_i64 v[104:105], v[104:105], s[44:45]
    s_cbranch_scc1 .L_1a5e4
    v_mbcnt_lo_u32_b32 v87, exec_lo, 0
    s_mov_b32 s8, exec_lo
    v_cmpx_eq_u32_e32 0, v87
    s_xor_b32 s8, exec_lo, s8
    ds_max_i64 v1, v[104:105] offset:8512
.L_1a62c:
    s_or_b32 exec_lo, exec_lo, s7
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s7, s49
    s_cbranch_execz .L_1a678
    v_add_nc_u32_e32 v87, s34, v111
    v_mad_nc_i64_i32 v[104:105], 0x7e40, v87, v[84:85]
    v_lshl_add_u64 v[104:105], v[104:105], 2, s[26:27]
    s_clause 0x1
    global_store_b128 v[104:105], v[66:69], off
    global_store_b128 v[104:105], v[70:73], off offset:16
.L_1a678:
    s_or_b32 exec_lo, exec_lo, s7
    s_and_saveexec_b32 s52, s1
    s_cbranch_execz .L_1aaf0
    s_and_saveexec_b32 s7, s0
    s_cbranch_execz .L_1a6c4
    v_mbcnt_lo_u32_b32 v66, exec_lo, 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v66
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_1a6c4
    ds_load_b64 v[66:67], v1 offset:8512
    s_lshl_b32 s8, s34, 6
    s_or_b32 s8, s8, s50
    v_mov_b32_e32 v68, s8
    s_wait_dscnt 0x0
    global_atomic_max_i64 v68, v[66:67], s[24:25] scope:SCOPE_DEV
.L_1a6c4:
    s_or_b32 exec_lo, exec_lo, s7
    v_mov_b32_e32 v66, 0
    s_wait_storecnt 0x0
    s_and_saveexec_b32 s7, s0
    s_cbranch_execz .L_1a728
    s_mov_b32 s9, exec_lo
    s_mov_b32 s8, exec_lo
    v_mbcnt_lo_u32_b32 v66, s9, 0
    v_cmpx_eq_u32_e32 0, v66
    s_cbranch_execz .L_1a708
    s_bcnt1_i32_b32 s9, s9
    v_mov_b32_e32 v67, s42
    v_mov_b32_e32 v68, s9
    global_atomic_add_u32 v67, v67, v68, s[38:39] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
.L_1a708:
    s_or_b32 exec_lo, exec_lo, s8
    s_wait_loadcnt 0x0
    v_readfirstlane_b32 s8, v67
    v_add_nc_u32_e32 v66, s8, v66
    v_cmp_eq_u32_e32 vcc_lo, 0xff, v66
    v_cndmask_b32_e64 v66, 0, 1, vcc_lo
.L_1a728:
    s_or_b32 exec_lo, exec_lo, s7
    v_readfirstlane_b32 s7, v66
    v_mov_b64_e32 v[66:67], 0x8000000000000000
    s_cmp_lg_u32 s7, 0
    s_cselect_b32 s8, -1, 0
    s_or_b32 s53, s34, s51
    s_and_b32 s9, s2, s8
    s_and_saveexec_b32 s8, s9
    s_cbranch_execz .L_1a838
    v_lshl_add_u32 v66, s34, 3, v108
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
    global_load_b64 v[66:67], v66, s[24:25] scale_offset scope:SCOPE_DEV
    s_wait_loadcnt 0x0
    v_mov_b32_dpp v69, v67 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v68, v66 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_max_i64 v[66:67], v[66:67], v[68:69]
    v_mov_b32_dpp v69, v67 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v68, v66 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_max_i64 v[66:67], v[66:67], v[68:69]
    v_mov_b32_dpp v69, v67 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v68, v66 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_max_i64 v[66:67], v[66:67], v[68:69]
    s_and_saveexec_b32 s9, s0
    s_cbranch_execz .L_1a834
    s_lshl_b32 s10, s34, 6
    v_mov_b32_e32 v68, v66
.if RANK == 0
    s_add_nc_u64 s[42:43], s[18:19], s[10:11]
.endif
.if RANK == 1
    s_or_b32 s10, s10, 16
    v_mov_b32_e32 v69, s53
    s_add_nc_u64 s[42:43], s[20:21], s[10:11]
.endif
.if RANK == 2
    s_or_b32 s10, s10, 32
    v_mov_b32_e32 v69, s53
    s_add_nc_u64 s[42:43], s[20:21], s[10:11]
.endif
.if RANK == 3
    s_or_b32 s10, s10, 48
    v_mov_b32_e32 v69, s53
    s_add_nc_u64 s[42:43], s[20:21], s[10:11]
.endif
    s_wait_kmcnt 0x0
.if RANK == 0
    s_add_nc_u64 s[44:45], s[20:21], s[10:11]
    v_mov_b32_e32 v69, s53
.endif
.if RANK == 1
    s_add_nc_u64 s[44:45], s[18:19], s[10:11]
.endif
.if RANK == 2 || RANK == 3
    s_add_nc_u64 s[44:45], s[22:23], s[10:11]
.endif
    v_mov_b32_e32 v70, v67
    v_mov_b32_e32 v71, s53
    v_mov_b64_e32 v[72:73], s[42:43]
.if RANK == 0 || RANK == 1
    s_add_nc_u64 s[42:43], s[22:23], s[10:11]
.endif
.if RANK == 2
    s_add_nc_u64 s[42:43], s[18:19], s[10:11]
.endif
.if RANK == 3
    s_add_nc_u64 s[42:43], s[40:41], s[10:11]
.endif
    global_store_b128 v[72:73], v[68:71], off scope:SCOPE_SYS
    v_mov_b64_e32 v[104:105], s[44:45]
.if RANK == 0 || RANK == 1 || RANK == 2
    s_add_nc_u64 s[44:45], s[40:41], s[10:11]
.endif
.if RANK == 3
    s_add_nc_u64 s[44:45], s[18:19], s[10:11]
.endif
    global_store_b128 v[104:105], v[68:71], off scope:SCOPE_SYS
    v_mov_b64_e32 v[106:107], s[42:43]
    global_store_b128 v[106:107], v[68:71], off scope:SCOPE_SYS
    v_mov_b64_e32 v[122:123], s[44:45]
    global_store_b128 v[122:123], v[68:71], off scope:SCOPE_SYS
.L_1a834:
    s_or_b32 exec_lo, exec_lo, s9
.L_1a838:
    s_or_b32 exec_lo, exec_lo, s8
    s_cmp_eq_u32 s7, 0
    s_cselect_b32 s7, -1, 0
    s_or_b32 s7, s4, s7
    s_and_b32 s7, s3, s7
    s_and_saveexec_b32 s10, s7
    s_cbranch_execz .L_1a9d8
    v_lshl_add_u32 v66, s34, 2, v108
    v_ashrrev_i32_e32 v67, 31, v66
    v_lshl_add_u64 v[68:69], v[66:67], 4, s[18:19]
    s_clause 0x1
    global_load_b64 v[66:67], v[68:69], off scope:SCOPE_SYS
    global_load_b64 v[70:71], v[68:69], off offset:8 scope:SCOPE_SYS
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e64 s7, s53, v67
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s53, v71
    s_or_b32 s8, vcc_lo, s7
    s_mov_b32 s7, 0
    s_and_saveexec_b32 s54, s8
    s_cbranch_execz .L_1a9c4
    s_mov_b64 s[42:43], 0
    s_mov_b64 s[8:9], 1
    s_mov_b32 s55, 0
    s_wait_kmcnt 0x0
    s_mov_b64 s[44:45], 0
.L_1a8bc:
    s_and_b64 s[46:47], s[8:9], 0xff
    s_sleep 0
    s_wait_kmcnt 0x0
    s_or_b64 s[58:59], s[46:47], s[44:45]
    s_cbranch_scc0 .L_1a970
    s_cmp_lg_u64 s[46:47], 0
    s_cbranch_scc0 .L_1a97c
.L_1a8dc:
    v_cmp_gt_i64_e64 s7, 0x3e9, s[8:9]
    s_mov_b32 s46, -1
    s_and_b32 vcc_lo, exec_lo, s7
    s_cbranch_vccz .L_1a98c
.L_1a8f4:
    s_clause 0x1
    global_load_b64 v[66:67], v[68:69], off scope:SCOPE_SYS
    global_load_b64 v[70:71], v[68:69], off offset:8 scope:SCOPE_SYS
    v_cmp_gt_i64_e64 s47, 0x77359400, s[42:43]
    s_add_nc_u64 s[8:9], s[8:9], 1
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e64 s7, s53, v67
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s53, v71
    s_or_b32 s7, vcc_lo, s7
    s_and_b32 s47, s47, s7
    s_and_b32 s47, s46, s47
    s_xor_b32 s47, s47, -1
    s_and_b32 s47, exec_lo, s47
    s_or_b32 s55, s47, s55
    s_and_not1_b32 s47, s57, exec_lo
    s_and_b32 s46, s46, exec_lo
    s_and_not1_b32 s56, s56, exec_lo
    s_and_b32 s7, s7, exec_lo
    s_or_b32 s57, s47, s46
    s_or_b32 s56, s56, s7
    s_and_not1_b32 exec_lo, exec_lo, s55
    s_cbranch_execnz .L_1a8bc
    s_branch .L_1a9b8
.L_1a970:
    s_sendmsg_rtn_b64 s[44:45], sendmsg(MSG_RTN_GET_REALTIME)
    s_cmp_lg_u64 s[46:47], 0
    s_cbranch_scc1 .L_1a8dc
.L_1a97c:
    s_sendmsg_rtn_b64 s[42:43], sendmsg(MSG_RTN_GET_REALTIME)
    s_wait_kmcnt 0x0
    s_sub_nc_u64 s[42:43], s[42:43], s[44:45]
    s_branch .L_1a8dc
.L_1a98c:
.if RANK == 0
    s_load_b64 s[46:47], s[36:37], 0x398 nv
.endif
.if RANK == 1
    s_load_b64 s[46:47], s[36:37], 0x3a0 nv
.endif
.if RANK == 2
    s_load_b64 s[46:47], s[36:37], 0x3a8 nv
.endif
.if RANK == 3
    s_load_b64 s[46:47], s[36:37], 0x3b0 nv
.endif
    s_wait_kmcnt 0x0
    global_load_b32 v66, v110, s[46:47] scope:SCOPE_SYS
    s_wait_loadcnt 0x0
    v_readfirstlane_b32 s7, v66
    s_cmp_eq_u32 s7, 0
    s_cselect_b32 s46, -1, 0
    s_branch .L_1a8f4
.L_1a9b8:
    s_or_b32 exec_lo, exec_lo, s55
    s_and_b32 s7, s57, s56
    s_and_b32 s7, s7, exec_lo
.L_1a9c4:
    s_or_b32 exec_lo, exec_lo, s54
    s_and_saveexec_b32 s8, s7
    s_cbranch_execnz .L_1ab34
.L_1a9d0:
    s_or_b32 exec_lo, exec_lo, s8
    v_mov_b32_e32 v67, v70
.L_1a9d8:
    s_or_b32 exec_lo, exec_lo, s10
    v_mov_b32_dpp v69, v67 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v68, v66 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_max_i64 v[66:67], v[66:67], v[68:69]
    v_mov_b32_dpp v69, v67 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v68, v66 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_max_i64 v[66:67], v[66:67], v[68:69]
    v_readfirstlane_b32 s7, v66
    s_not_b32 s8, s7
    s_and_saveexec_b32 s7, s5
    s_cbranch_execz .L_1aa54
    s_ashr_i32 s9, s8, 31
    v_mov_b32_e32 v68, s34
    v_mov_b32_e32 v66, s8
    v_mov_b32_e32 v67, s9
    s_clause 0x2
    global_store_b32 v68, v66, s[12:13] scale_offset
    global_store_b64 v68, v[66:67], s[30:31] scale_offset
    global_store_b32 v68, v66, s[28:29] scale_offset
.L_1aa54:
    s_or_b32 exec_lo, exec_lo, s7
    s_cmp_eq_u32 s34, 4
    s_mov_b32 s7, -1
    s_cbranch_scc1 .L_1aab0
    s_ashr_i32 s9, s8, 31
    v_add_nc_u32_e32 v70, 0, v109
    s_lshl_b64 s[42:43], s[8:9], 9
    s_and_b32 s7, s17, exec_lo
    v_add_nc_u64_e32 v[66:67], s[42:43], v[80:81]
    s_cselect_b32 s7, 1, 0
    s_cmp_lg_u32 s7, 1
    global_load_b128 v[66:69], v[66:67], off
    s_wait_loadcnt 0x0
    ds_store_b128 v70, v[66:69]
    s_cbranch_scc0 .L_1ab0c
    s_and_saveexec_b32 s7, s0
.L_1aaa0:
    ds_store_b64 v1, v[78:79] offset:8512
.L_1aaa8:
    s_or_b32 exec_lo, exec_lo, s7
    s_mov_b32 s7, 0
.L_1aab0:
    s_and_b32 vcc_lo, exec_lo, s7
    s_cbranch_vccz .L_1aaf0
    s_and_b32 s7, s17, exec_lo
    s_cselect_b32 s7, 1, 0
    s_cmp_lg_u32 s7, 1
    s_cbranch_scc1 .L_1aaf0
    s_ashr_i32 s9, s8, 31
    s_lshl_b64 s[8:9], s[8:9], 9
    v_add_nc_u64_e32 v[66:67], s[8:9], v[80:81]
    global_load_b128 v[66:69], v[66:67], off
    s_wait_loadcnt 0x0
    global_store_b128 v[82:83], v[66:69], off
.L_1aaf0:
    s_or_b32 exec_lo, exec_lo, s52
    s_cmp_eq_u32 s34, 4
    s_cbranch_scc1 .L_19d24
    s_wait_storecnt_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_branch .L_19d24
.L_1ab0c:
    s_lshl_b32 s10, s34, 8
    v_add_nc_u64_e32 v[70:71], s[10:11], v[76:77]
    v_lshl_add_u64 v[70:71], v[70:71], 1, s[14:15]
    global_store_b128 v[70:71], v[66:69], off
    s_and_saveexec_b32 s7, s0
    s_cbranch_execnz .L_1aaa0
    s_branch .L_1aaa8
.L_1ab34:
    v_mov_b32_e32 v67, s98
    s_load_b256 s[56:63], s[36:37], 0x398 nv
    v_or_b32_e32 v67, 0x80000000, v67
    s_wait_kmcnt 0x0
    s_clause 0x3
    global_store_b32 v110, v67, s[56:57] scope:SCOPE_SYS
    global_store_b32 v110, v67, s[58:59] scope:SCOPE_SYS
    global_store_b32 v110, v67, s[60:61] scope:SCOPE_SYS
    global_store_b32 v110, v67, s[62:63] scope:SCOPE_SYS
    s_branch .L_1a9d0
.L_1ab84:
    v_mov_b32_e32 v1, v0
    s_mov_b32 s0, s69
    v_or_b32_e32 v1, s0, v1
    s_mov_b32 s0, exec_lo
    v_cmpx_eq_u32_e32 0, v1
    s_cbranch_execz .L_1abc8
    v_readlane_b32 s1, v255, 3
    v_readlane_b32 s2, v255, 1
    v_mov_b32_e32 v1, 0
    v_readlane_b32 s3, v255, 2
    v_mov_b32_e32 v2, s1
    global_store_b32 v1, v2, s[2:3]
.L_1abc8:
    s_or_b32 exec_lo, exec_lo, s0
    v_or_b32_e32 v0, s69, v0
    s_mov_b32 s0, exec_lo
    v_cmpx_eq_u32_e32 0, v0
    s_cbranch_execz .L_1ac10
    v_readlane_b32 s0, v255, 4
    v_readlane_b32 s1, v255, 5
    v_mov_b32_e32 v2, 0
    s_load_b64 s[0:1], s[0:1], 0x0 nv
    s_get_pc_i64 s[2:3]
    v_mov_b64_e32 v[0:1], s[2:3]
    s_wait_kmcnt 0x0
    global_store_b64 v2, v[0:1], s[0:1] offset:131032
.L_1ac10:
    s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    s_endpgm
.L_end:
    .size body_0, .L_end-body_0
// padding behind the code, so that the instruction fetch never leaves the image
.if RANK == 0
    .fill 122, 4, 0xbf9f0000
.endif
.if RANK == 1 || RANK == 2 || RANK == 3
    .fill 112, 4, 0xbf9f0000
.endif

    .rodata
    .p2align 6
    .amdhsa_kernel body_0
    .amdhsa_group_segment_fixed_size 0
    .amdhsa_private_segment_fixed_size 0
    .amdhsa_kernarg_size 76
    .amdhsa_inst_pref_size 255
    .amdhsa_named_barrier_count 1
    .amdhsa_next_free_vgpr 256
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
    .protected body_0

    .amdgpu_metadata
---
amdhsa.kernels:
  - .args:
      - .offset:         0
        .size:           8
        .value_kind:     by_value
      - .offset:         8
        .size:           8
        .value_kind:     by_value
      - .offset:         16
        .size:           8
        .value_kind:     by_value
      - .offset:         24
        .size:           8
        .value_kind:     by_value
      - .offset:         32
        .size:           8
        .value_kind:     by_value
      - .offset:         40
        .size:           4
        .value_kind:     by_value
      - .offset:         48
        .size:           8
        .value_kind:     by_value
      - .offset:         56
        .size:           8
        .value_kind:     by_value
      - .offset:         64
        .size:           4
        .value_kind:     by_value
      - .offset:         68
        .size:           4
        .value_kind:     by_value
      - .offset:         72
        .size:           4
        .value_kind:     by_value
    .group_segment_fixed_size: 0
    .kernarg_segment_align: 8
    .kernarg_segment_size: 76
    .max_flat_workgroup_size: 512
    .name:           body_0
    .private_segment_fixed_size: 0
    .reqd_workgroup_size:
      - 512
      - 1
      - 1
    .sgpr_count:     107
    .sgpr_spill_count: 15
    .symbol:         body_0.kd
    .uniform_work_group_size: 1
    .uses_dynamic_stack: false
    .vgpr_count:     256
    .vgpr_spill_count: 0
    .wavefront_size: 32
amdhsa.target:   amdgcn-amd-amdhsa-unknown-gfx1250
amdhsa.version:
  - 1
  - 2
...
    .end_amdgpu_metadata
