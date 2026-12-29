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
    v_lshrrev_b32_e32 v240, 5, v0
    v_readfirstlane_b32 s2, v240
    s_cmp_lg_u32 s2, 0
    s_cbranch_scc1 .L_00060
    v_mov_b32_e32 v1, 0
    v_mov_b32_e32 v2, 0x4d200
    s_mov_b32 m0, 0x80002
    v_mov_b32_e32 v3, 0x4d204
    s_barrier_init m0
    s_mov_b32 m0, 0x90001
    s_barrier_init m0
    ds_store_b32 v2, v1
    ds_store_b32 v3, v1
.L_00060:
    s_load_b128 s[36:39], s[0:1], 0x30 nv
    s_wait_dscnt 0x0
    s_barrier_signal -1
    s_cmp_gt_i32 s2, 7
    v_mov_b32_e32 v1, 0
    s_cselect_b32 s4, -1, 0
    s_cmp_lt_i32 s2, 8
    s_getreg_b32 s6, hwreg(HW_REG_IB_STS2, 6, 4)
    s_cselect_b32 s2, -1, 0
    v_writelane_b32 v255, s2, 0
    s_and_b32 s2, s2, exec_lo
    s_cselect_b32 m0, 2, 1
    s_and_b32 s5, ttmp6, 15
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
    s_load_b256 s[40:47], s[0:1], 0x0 nv
    s_bfe_u32 s3, ttmp6, 0x4000c
    s_add_co_i32 s3, s3, 1
    s_mul_i32 s3, ttmp9, s3
    s_add_co_i32 s5, s5, s3
    s_wait_loadcnt 0x0
    v_readfirstlane_b32 s104, v2
    s_add_co_i32 s3, s104, 1
    s_cmp_eq_u32 s6, 0
    v_writelane_b32 v255, s3, 3
    s_cselect_b32 s3, ttmp9, s5
    s_wait_kmcnt 0x0
    s_lshl4_add_u32 s2, s2, s3
    s_and_b32 s3, s3, 15
    s_and_b32 s2, s2, 0xf0
    s_or_b32 s69, s2, s3
    s_and_b32 s2, s104, 0xffffe
    s_cselect_b32 s3, 0, -1
    s_mov_b32 s2, s69
    s_and_b32 s3, s3, vcc_lo
    s_and_saveexec_b32 s5, s3
    s_cbranch_execz .L_0040c
    v_lshl_add_u32 v1, s2, 8, v1
    v_readlane_b32 s2, v255, 3
    s_mov_b32 s3, 0
    v_mov_b64_e32 v[2:3], 0
    v_add_nc_u32_e32 v5, 0x10000, v1
    v_min_i32_e32 v4, 0xbffff, v1
    v_add_nc_u32_e32 v7, 0x20000, v1
    s_bitcmp1_b32 s2, 0
    v_add_nc_u32_e32 v9, 0x30000, v1
    v_min_i32_e32 v6, 0xbffff, v5
    v_ashrrev_i32_e32 v5, 31, v4
    v_min_i32_e32 v8, 0xbffff, v7
    s_cselect_b32 s2, 0xc00000, 0
    v_min_i32_e32 v10, 0xbffff, v9
    v_ashrrev_i32_e32 v7, 31, v6
.if RANK == 0
    s_add_nc_u64 s[2:3], s[2:3], s[40:41]
.endif
.if RANK == 1
    s_add_nc_u64 s[2:3], s[2:3], s[42:43]
.endif
.if RANK == 2
    s_add_nc_u64 s[2:3], s[2:3], s[44:45]
.endif
.if RANK == 3
    s_add_nc_u64 s[2:3], s[2:3], s[46:47]
.endif
    v_add_nc_u32_e32 v12, 0x40000, v1
    v_lshl_add_u64 v[4:5], v[4:5], 4, s[2:3]
    v_ashrrev_i32_e32 v9, 31, v8
    v_lshl_add_u64 v[6:7], v[6:7], 4, s[2:3]
    v_add_nc_u32_e32 v13, 0x50000, v1
    v_ashrrev_i32_e32 v11, 31, v10
    global_store_b64 v[4:5], v[2:3], off scope:SCOPE_SYS
    v_lshl_add_u64 v[8:9], v[8:9], 4, s[2:3]
    global_store_b64 v[4:5], v[2:3], off offset:8 scope:SCOPE_SYS
    s_clause 0x1
    global_store_b64 v[6:7], v[2:3], off scope:SCOPE_SYS
    global_store_b64 v[6:7], v[2:3], off offset:8 scope:SCOPE_SYS
    v_min_i32_e32 v4, 0xbffff, v12
    v_add_nc_u32_e32 v12, 0x60000, v1
    v_lshl_add_u64 v[6:7], v[10:11], 4, s[2:3]
    v_min_i32_e32 v10, 0xbffff, v13
    global_store_b64 v[8:9], v[2:3], off scope:SCOPE_SYS
    v_ashrrev_i32_e32 v5, 31, v4
    global_store_b64 v[8:9], v[2:3], off offset:8 scope:SCOPE_SYS
    v_min_i32_e32 v8, 0xbffff, v12
    v_ashrrev_i32_e32 v11, 31, v10
    v_add_nc_u32_e32 v12, 0x70000, v1
    v_lshl_add_u64 v[4:5], v[4:5], 4, s[2:3]
    global_store_b64 v[6:7], v[2:3], off scope:SCOPE_SYS
    v_ashrrev_i32_e32 v9, 31, v8
    global_store_b64 v[6:7], v[2:3], off offset:8 scope:SCOPE_SYS
    v_lshl_add_u64 v[6:7], v[10:11], 4, s[2:3]
    s_clause 0x1
    global_store_b64 v[4:5], v[2:3], off scope:SCOPE_SYS
    global_store_b64 v[4:5], v[2:3], off offset:8 scope:SCOPE_SYS
    s_clause 0x1
    global_store_b64 v[6:7], v[2:3], off scope:SCOPE_SYS
    global_store_b64 v[6:7], v[2:3], off offset:8 scope:SCOPE_SYS
    v_lshl_add_u64 v[4:5], v[8:9], 4, s[2:3]
    v_min_i32_e32 v8, 0xbffff, v12
    v_add_nc_u32_e32 v6, 0x80000, v1
    v_add_nc_u32_e32 v10, 0xa0000, v1
    global_store_b64 v[4:5], v[2:3], off scope:SCOPE_SYS
    v_ashrrev_i32_e32 v9, 31, v8
    global_store_b64 v[4:5], v[2:3], off offset:8 scope:SCOPE_SYS
    v_add_nc_u32_e32 v5, 0x90000, v1
    v_min_i32_e32 v4, 0xbffff, v6
    v_add_nc_u32_e32 v1, 0xb0000, v1
    v_lshl_add_u64 v[6:7], v[8:9], 4, s[2:3]
    v_min_i32_e32 v10, 0xbffff, v10
    v_min_i32_e32 v8, 0xbffff, v5
    v_ashrrev_i32_e32 v5, 31, v4
    v_min_i32_e32 v12, 0xbffff, v1
    global_store_b64 v[6:7], v[2:3], off scope:SCOPE_SYS
    v_ashrrev_i32_e32 v11, 31, v10
    v_ashrrev_i32_e32 v9, 31, v8
    v_lshl_add_u64 v[4:5], v[4:5], 4, s[2:3]
    v_ashrrev_i32_e32 v13, 31, v12
    global_store_b64 v[6:7], v[2:3], off offset:8 scope:SCOPE_SYS
    v_lshl_add_u64 v[6:7], v[8:9], 4, s[2:3]
    v_lshl_add_u64 v[8:9], v[10:11], 4, s[2:3]
    s_clause 0x1
    global_store_b64 v[4:5], v[2:3], off scope:SCOPE_SYS
    global_store_b64 v[4:5], v[2:3], off offset:8 scope:SCOPE_SYS
    v_lshl_add_u64 v[4:5], v[12:13], 4, s[2:3]
    s_clause 0x1
    global_store_b64 v[6:7], v[2:3], off scope:SCOPE_SYS
    global_store_b64 v[6:7], v[2:3], off offset:8 scope:SCOPE_SYS
    s_clause 0x1
    global_store_b64 v[8:9], v[2:3], off scope:SCOPE_SYS
    global_store_b64 v[8:9], v[2:3], off offset:8 scope:SCOPE_SYS
    s_clause 0x1
    global_store_b64 v[4:5], v[2:3], off scope:SCOPE_SYS
    global_store_b64 v[4:5], v[2:3], off offset:8 scope:SCOPE_SYS
    s_wait_storecnt 0x0
.L_0040c:
    s_or_b32 exec_lo, exec_lo, s5
    s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 24, 1), 1
    s_and_b32 s2, s4, exec_lo
    s_cselect_b32 s2, 1, 0
    s_cmp_lg_u32 s2, 1
    s_add_nc_u64 s[2:3], s[36:37], 0x138
    v_writelane_b32 v255, s2, 4
    v_writelane_b32 v255, s3, 5
    s_cbranch_scc1 .L_00448
    s_mov_b32 s2, 0
    s_branch .L_0044c
.L_00448:
    s_mov_b32 s2, -1
.L_0044c:
    s_and_b32 s2, s2, exec_lo
    s_cselect_b32 s2, 1, 0
    s_cmp_lg_u32 s2, 1
    s_cbranch_scc1 .L_01208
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
    v_min_i64 v[4:5], 0x2000, v[2:3]
    v_add_nc_u64_e32 v[2:3], s[4:5], v[6:7]
    s_mov_b32 s4, exec_lo
    v_cmpx_lt_i64_e32 v[2:3], v[4:5]
    s_cbranch_execz .L_0051c
    v_lshlrev_b64_e32 v[2:3], 7, v[2:3]
    v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    global_prefetch_b8 v[2:3], off
.L_0051c:
    s_or_b32 exec_lo, exec_lo, s4
    s_cmp_lg_u32 s8, 0
    s_cbranch_scc0 .L_00538
    s_cmp_gt_i32 s8, 0x9f
    s_cbranch_scc0 .L_00990
    s_branch .L_01128
.L_00538:
    v_mov_b32_e32 v1, 0
    s_mov_b32 s14, exec_lo
    global_load_b64 v[2:3], v1, s[38:39] offset:80
    s_wait_loadcnt 0x0
    v_readfirstlane_b32 s5, v3
    v_readfirstlane_b32 s4, v2
    v_cmpx_gt_i32_e32 5, v6
    s_cbranch_execz .L_0092c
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
    s_cbranch_execz .L_0084c
    s_ashr_i32 s12, s11, 31
    v_ashrrev_i32_e32 v12, 31, v11
    s_mov_b32 s13, s12
    v_mov_b32_e32 v17, 0
    s_add_nc_u64 s[16:17], s[10:11], s[12:13]
    v_mov_b32_e32 v13, v12
    s_xor_b64 s[12:13], s[16:17], s[12:13]
    v_mov_b32_e32 v19, v17
    s_cvt_f32_u32 s2, s12
    s_cvt_f32_u32 s11, s13
    s_sub_nc_u64 s[18:19], 0, s[12:13]
    v_add_nc_u64_e32 v[10:11], v[10:11], v[12:13]
    v_mov_b32_e32 v25, v17
    s_fmac_f32 s2, s11, 0x4f800000
    v_s_rcp_f32 s2, s2
    v_xor_b32_e32 v18, v10, v12
    v_xor_b32_e32 v16, v11, v12
    s_mul_f32 s2, s2, 0x5f7ffffc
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
.L_0084c:
    s_and_not1_saveexec_b32 s2, s15
    s_cbranch_execz .L_008b0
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
.L_008b0:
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
.L_0092c:
    s_or_b32 exec_lo, exec_lo, s14
    s_wait_storecnt 0x0
    s_wait_storecnt 0x0
    s_barrier_signal 2
    s_mov_b32 s2, exec_lo
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 0, v6
    s_cbranch_execz .L_00980
    s_mov_b32 s3, exec_lo
    v_mbcnt_lo_u32_b32 v1, s3, 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v1
    s_and_b32 s4, exec_lo, vcc_lo
    s_mov_b32 exec_lo, s4
    s_cbranch_execz .L_00980
    s_bcnt1_i32_b32 s3, s3
    v_mov_b32_e32 v1, 0
    v_mov_b32_e32 v2, s3
    global_atomic_add_u32 v1, v2, s[62:63] offset:22432 scope:SCOPE_DEV
.L_00980:
    s_or_b32 exec_lo, exec_lo, s2
    s_cmp_gt_i32 s8, 0x9f
    s_cbranch_scc1 .L_01128
.L_00990:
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
    s_cbranch_execz .L_00eb8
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
    s_cbranch_execz .L_00e58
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
.L_00e58:
    s_or_b32 exec_lo, exec_lo, s2
    s_mov_b32 s2, exec_lo
    v_cmpx_eq_u32_e32 0, v5
    s_cbranch_execz .L_00e80
    v_mad_u32 v2, 0xa0, v7, s8
    global_store_b32 v2, v14, s[6:7] scale_offset scope:SCOPE_DEV
.L_00e80:
    s_or_b32 exec_lo, exec_lo, s2
    v_fma_f32 v2, v17, v17, 0
    v_lshl_add_u32 v3, v1, 3, 0
    v_fma_mix_f32_bf16 v7, v8, v8, neg(0) op_sel_hi:[1,1,0]
    v_fmac_f32_e32 v2, v16, v16
    v_add_nc_u32_e32 v3, 0x2000, v3
    v_fmac_f32_e32 v2, v18, v18
    v_fmac_f32_e32 v2, v13, v13
    ds_store_2addr_b32 v3, v2, v7 offset1:1
.L_00eb8:
    s_or_b32 exec_lo, exec_lo, s10
    v_cmp_gt_i32_e32 vcc_lo, 5, v4
    v_cmp_eq_u32_e64 s2, 0, v5
    s_wait_dscnt 0x0
    s_and_b32 s3, s2, vcc_lo
    s_and_saveexec_b32 s2, s3
    s_cbranch_execz .L_010d8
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
.L_010d8:
    s_or_b32 exec_lo, exec_lo, s2
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_mov_b32 s2, exec_lo
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 0, v1
    s_cbranch_execz .L_01124
    s_lshl_b32 s3, s104, 10
    v_mov_b32_e32 v2, 0
    s_or_b32 s3, s3, 0x800002cb
    s_lshl_b64 s[6:7], s[8:9], 3
    v_mov_b32_e32 v3, s3
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[4:5], s[4:5], s[6:7]
    global_store_b64 v2, v[2:3], s[4:5] offset:974848 scope:SCOPE_SYS
.L_01124:
    s_or_b32 exec_lo, exec_lo, s2
.L_01128:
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
    s_cbranch_execz .L_011fc
    v_mov_b32_e32 v1, 0
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    global_load_b32 v2, v1, s[62:63] offset:22432 scope:SCOPE_DEV
    s_wait_loadcnt 0x0
    v_cmp_lt_i32_e32 vcc_lo, 0, v2
    s_cbranch_vccnz .L_011ec
    s_mov_b64 s[2:3], 0
.L_011b8:
    s_sleep 1
    global_load_b32 v2, v1, s[62:63] offset:22432 scope:SCOPE_DEV
    v_cmp_gt_u64_e64 s5, 0x8f0d17f, s[2:3]
    s_add_nc_u64 s[2:3], s[2:3], 1
    s_wait_loadcnt 0x0
    v_cmp_gt_i32_e32 vcc_lo, 1, v2
    s_and_b32 s5, s5, vcc_lo
    s_and_b32 vcc_lo, exec_lo, s5
    s_cbranch_vccnz .L_011b8
.L_011ec:
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
.L_011fc:
    s_or_b32 exec_lo, exec_lo, s4
    s_barrier_signal 2
    s_barrier_wait 1
.L_01208:
    v_writelane_b32 v255, s40, 6
    s_load_b32 s66, s[0:1], 0x28 nv
    v_mov_b32_e32 v195, 0
    v_mov_b32_e32 v243, 0x4d200
    v_mov_b32_e32 v244, 0x121a0
    v_writelane_b32 v255, s41, 7
    v_mov_b32_e32 v246, 0x329cc
    v_mov_b32_e32 v242, 0x317f4
    v_mov_b32_e32 v247, 0x317f8
    v_mov_b32_e32 v250, 0x317fc
    v_writelane_b32 v255, s42, 8
    v_mov_b32_e32 v251, 0x31800
    s_bitcmp1_b32 s104, 0
    s_mov_b32 s74, 40
    s_mov_b32 s61, 0xc3e00000
    v_writelane_b32 v255, s43, 9
    s_movk_i32 s33, 0xf0
    s_mov_b32 s34, 0x76543210
    s_mov_b32 s68, 0xbfb8aa3b
    s_movk_i32 s60, 0x2810
    v_writelane_b32 v255, s44, 10
    s_cselect_b32 s64, 0xc00000, 0
    s_lshl_b32 vcc_hi, s104, 10
    s_wait_kmcnt 0x0
    s_mov_b32 s67, s66
    s_mov_b64 s[72:73], 0xfffffffffffff000
    v_writelane_b32 v255, s45, 11
    s_mov_b32 s17, 0xc1200000
    v_writelane_b32 v255, s46, 12
    v_writelane_b32 v255, s47, 13
    s_mov_b32 s41, 0
    s_mov_b32 s65, s41
    s_branch .L_01318
.L_012e8:
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
.L_012f8:
    s_or_b32 exec_lo, exec_lo, s2
    s_wait_storecnt 0x0
    s_barrier_signal 2
    s_mov_b32 s54, 43
    s_barrier_wait 1
.L_0130c:
    s_cmp_lg_u32 s54, 43
    s_mov_b32 s74, s54
    s_cbranch_scc0 .L_19bac
.L_01318:
    global_load_b64 v[2:3], v195, s[38:39] offset:96
    v_readfirstlane_b32 s22, v240
    s_mov_b32 s0, -1
    s_cmp_gt_i32 s22, 7
    s_cselect_b32 s21, -1, 0
    s_and_b32 vcc_lo, exec_lo, s21
    s_wait_loadcnt 0x0
    v_readfirstlane_b32 s77, v3
    v_readfirstlane_b32 s76, v2
    s_cbranch_vccz .L_013d0
    ds_load_b32 v1, v243
    s_sub_co_i32 s0, s74, 39
    s_wait_dscnt 0x0
    v_cmp_le_i32_e32 vcc_lo, s0, v1
    s_cbranch_vccnz .L_01398
    s_mov_b32 s1, 0
.L_01364:
    s_sleep 1
    ds_load_b32 v1, v243
    s_add_co_i32 s2, s1, 1
    s_cmp_lt_u32 s1, 0x3fffffff
    s_cselect_b32 s1, -1, 0
    s_wait_dscnt 0x0
    v_cmp_gt_i32_e32 vcc_lo, s0, v1
    s_and_b32 s1, s1, vcc_lo
    s_and_b32 vcc_lo, exec_lo, s1
    s_mov_b32 s1, s2
    s_cbranch_vccnz .L_01364
.L_01398:
    s_and_b32 s40, s74, 1
    s_lshl4_add_u32 s20, s74, vcc_hi
    s_mov_b32 s75, s41
    s_mov_b32 s25, s41
    s_mul_i32 s24, s40, 0xa000
    s_or_b32 s96, s20, 0x8000000e
    s_mul_u64 s[80:81], s[74:75], 0x268
    s_mov_b32 s0, 0
    s_mov_b32 s78, s40
    s_mov_b64 s[52:53], s[40:41]
    s_wait_storecnt 0x0
.L_013d0:
    s_and_b32 vcc_lo, exec_lo, s0
    s_cbranch_vccz .L_13144
    s_mov_b32 s75, s41
    v_mov_b32_e32 v196, v0
    s_mul_u64 s[80:81], s[74:75], 0x268
    s_mov_b32 s82, s69
    s_add_nc_u64 s[84:85], s[36:37], s[80:81]
    s_clause 0x1
    s_load_b64 s[86:87], s[36:37], 0x88 nv
    s_load_b64 s[24:25], s[36:37], 0x1e8 nv
    s_wait_kmcnt 0x0
    s_load_b64 s[10:11], s[84:85], 0x4b8 nv
    v_cmp_eq_u32_e64 s0, 0, v196
    s_and_saveexec_b32 s1, s0
    s_cbranch_execz .L_0147c
    s_ashr_i32 s2, s82, 31
    s_lshr_b32 s2, s2, 30
    s_add_co_i32 s4, s82, s2
    s_load_b64 s[2:3], s[84:85], 0x3f8 nv
    s_and_b32 s5, s4, -4
    s_ashr_i32 s4, s4, 2
    s_cmp_lg_u32 s82, s5
    s_cselect_b32 s5, -1, 0
    s_cmp_lt_i32 s82, 0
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
.L_0147c:
    s_or_b32 exec_lo, exec_lo, s1
    s_cmp_eq_u32 s74, 40
    v_bfe_u32 v1, v196, 5, 4
    v_and_b32_e32 v197, 31, v196
    s_cselect_b32 s48, -1, 0
    s_cmp_lt_i32 s82, 0xe0
    s_cselect_b32 s1, -1, 0
    s_cmp_gt_i32 s82, 0xdf
    v_cmp_gt_u32_e32 vcc_lo, 5, v1
    s_cbranch_scc1 .L_01c20
    s_lshr_b32 s2, s82, 31
    s_add_co_i32 s2, s82, s2
    s_and_b32 s3, s2, -2
    s_ashr_i32 s2, s2, 1
    s_cmp_lg_u32 s82, s3
    s_cselect_b32 s4, -1, 0
    s_cmp_lt_i32 s82, 0
    s_cselect_b32 s5, -1, 0
    s_and_b32 s4, s5, s4
    s_sub_co_ci_u32 s2, s2, 0
    s_sub_co_i32 s9, s82, s3
    s_lshl_b32 s8, s2, 4
    s_wait_kmcnt 0x0
    s_and_saveexec_b32 s11, vcc_lo
    s_cbranch_execz .L_01a40
    s_load_b128 s[4:7], s[84:85], 0x3b8 nv
    v_and_b32_e32 v76, 15, v196
    s_and_b32 s2, s48, exec_lo
    s_cselect_b32 s2, 44, s74
    s_ashr_i32 s3, s8, 31
    v_lshlrev_b32_e32 v2, 2, v1
    v_or_b32_e32 v4, s8, v76
    s_lshr_b32 s3, s3, 27
    v_lshlrev_b32_e32 v35, 4, v1
    s_lshl_b32 s12, s2, 12
    v_mad_u32 v34, s9, 20, v2
    v_add_nc_u32_e32 v36, s3, v4
    s_lshl4_add_u32 s2, s2, vcc_hi
    v_mad_u32 v50, 0x50, s9, v35
    v_and_b32_e32 v194, 16, v196
    v_min_u32_e32 v52, 15, v197
    v_and_b32_e32 v5, 0xffffffe0, v36
    v_ashrrev_i32_e32 v36, 5, v36
    v_lshlrev_b32_e32 v72, 7, v34
    v_lshlrev_b32_e32 v77, 2, v34
    s_wait_kmcnt 0x0
    v_mad_nc_i64_i32 v[2:3], 0x1400, v4, s[4:5]
    s_and_b32 s4, s12, 0x1000
    s_or_b32 s12, s2, 0x8000000b
    v_cmp_ne_u32_e32 vcc_lo, v4, v5
    s_cmp_lt_i32 s8, 0
    v_or_b32_e32 v66, 0x80, v72
    s_cselect_b32 s2, -1, 0
    v_ashrrev_i32_e32 v73, 31, v72
    s_and_b32 vcc_lo, s2, vcc_lo
    v_add_nc_u64_e32 v[2:3], v[2:3], v[194:195]
    v_subrev_co_ci_u32_e64 v42, null, 0, v36, vcc_lo
    v_or_b32_e32 v68, 0x100, v72
    v_or_b32_e32 v70, 0x180, v72
    v_ashrrev_i32_e32 v51, 31, v50
    s_or_b32 s40, s4, 0xee000
    v_ashrrev_i32_e32 v67, 31, v66
    s_add_nc_u64 s[2:3], s[86:87], s[40:41]
    v_add_nc_u64_e32 v[14:15], v[2:3], v[72:73]
    v_mad_u32 v80, 0xa0, v42, v77
    v_ashrrev_i32_e32 v69, 31, v68
    v_ashrrev_i32_e32 v71, 31, v70
    v_lshlrev_b32_e32 v74, 3, v52
    v_mov_b32_e32 v75, v195
    v_lshl_add_u64 v[78:79], v[50:51], 3, s[2:3]
    v_add_nc_u64_e32 v[30:31], v[2:3], v[66:67]
    v_add_nc_u64_e32 v[46:47], v[2:3], v[68:69]
    v_add_nc_u64_e32 v[62:63], v[2:3], v[70:71]
    s_clause 0x3
    global_load_b128 v[2:5], v[14:15], off
    global_load_b128 v[6:9], v[14:15], off offset:32
    global_load_b128 v[10:13], v[14:15], off offset:64
    global_load_b128 v[14:17], v[14:15], off offset:96
    s_clause 0x3
    global_load_b128 v[18:21], v[30:31], off
    global_load_b128 v[22:25], v[30:31], off offset:32
    global_load_b128 v[26:29], v[30:31], off offset:64
    global_load_b128 v[30:33], v[30:31], off offset:96
    v_add_nc_u64_e32 v[74:75], v[78:79], v[74:75]
    v_or_b32_e32 v81, 4, v80
    s_clause 0x3
    global_load_b128 v[34:37], v[46:47], off
    global_load_b128 v[38:41], v[46:47], off offset:32
    global_load_b128 v[42:45], v[46:47], off offset:64
    global_load_b128 v[46:49], v[46:47], off offset:96
    s_clause 0x3
    global_load_b128 v[50:53], v[62:63], off
    global_load_b128 v[54:57], v[62:63], off offset:32
    global_load_b128 v[58:61], v[62:63], off offset:64
    global_load_b128 v[62:65], v[62:63], off offset:96
    s_load_b64 s[2:3], s[36:37], 0x288 nv
    global_load_b32 v130, v80, s[6:7]
    global_load_b96 v[132:134], v81, s[6:7]
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    global_load_b64 v[78:79], v[74:75], off scope:SCOPE_SYS
    s_mov_b32 s6, exec_lo
    s_wait_loadcnt 0x0
    v_cmpx_ne_u32_e32 s12, v79
    s_cbranch_execz .L_01794
    s_mov_b64 s[4:5], 0
    s_mov_b32 s7, 0
.L_0172c:
    v_cmp_gt_u64_e64 s13, 0x1388, s[4:5]
    s_sleep 1
    s_and_b32 vcc_lo, exec_lo, s13
    s_cbranch_vccz .L_01780
.L_01744:
    global_load_b64 v[78:79], v[74:75], off scope:SCOPE_SYS
    v_cmp_lt_u64_e64 s13, 0x16e35e, s[4:5]
    s_add_nc_u64 s[4:5], s[4:5], 1
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s12, v79
    s_or_b32 s13, s13, vcc_lo
    s_and_b32 s13, exec_lo, s13
    s_or_b32 s7, s13, s7
    s_and_not1_b32 exec_lo, exec_lo, s7
    s_cbranch_execnz .L_0172c
    s_branch .L_01794
.L_01780:
    s_sleep 0x7f
    s_sleep 0x7f
    s_sleep 0x7f
    s_sleep 0x7f
    s_branch .L_01744
.L_01794:
    s_or_b32 exec_lo, exec_lo, s6
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
    s_load_b64 s[4:5], s[36:37], 0x290 nv
    v_min_u32_e32 v78, 4, v76
    v_mov_b32_e32 v79, v195
    v_mad_u32_u24 v74, 0xa0, v78, v77
    v_mul_u32_u24_e32 v78, 0x1400, v78
    v_ashrrev_i32_e32 v75, 31, v74
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[78:79], s[2:3], v[78:79]
    v_add_nc_u32_e32 v76, 4, v74
    v_ashrrev_i32_e32 v77, 31, v76
    v_lshl_add_u64 v[74:75], v[74:75], 2, s[4:5]
    v_lshl_add_u64 v[76:77], v[76:77], 2, s[4:5]
    s_clause 0x1
    global_load_b128 v[140:143], v[76:77], off
    global_load_b128 v[144:147], v[76:77], off offset:16
    global_load_b128 v[136:139], v[74:75], off
    v_add_nc_u64_e32 v[74:75], v[78:79], v[194:195]
    global_load_b128 v[148:151], v[76:77], off offset:32
    v_add_nc_u64_e32 v[78:79], v[74:75], v[72:73]
    v_add_nc_u64_e32 v[94:95], v[74:75], v[66:67]
    v_add_nc_u64_e32 v[98:99], v[74:75], v[68:69]
    v_add_nc_u64_e32 v[110:111], v[74:75], v[70:71]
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
    s_wait_loadcnt 0x11
    v_lshlrev_b32_e32 v131, 8, v137
    v_lshlrev_b32_e32 v135, 16, v138
    v_perm_b32 v136, v139, v136, 0x40c0c00
    v_lshlrev_b32_e32 v137, 8, v141
    v_lshlrev_b32_e32 v138, 16, v142
    v_perm_b32 v139, v143, v140, 0x40c0c00
    v_lshlrev_b32_e32 v140, 8, v145
    v_lshlrev_b32_e32 v141, 16, v146
    v_perm_b32 v142, v147, v144, 0x40c0c00
    s_wait_loadcnt 0x10
    v_lshlrev_b32_e32 v143, 8, v149
    v_lshlrev_b32_e32 v144, 16, v150
    v_perm_b32 v145, v151, v148, 0x40c0c00
    v_and_b32_e32 v131, 0xff00, v131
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
    v_lshlrev_b32_e32 v2, 5, v196
    s_wait_loadcnt 0x8
    v_wmma_scale_f32_16x16x128_f8f6f4 v[136:143], v[82:97], v[18:33], v[136:143], v135, v132
    v_and_b32_e32 v2, 0x3fe0, v2
    v_add_nc_u32_e32 v2, 0, v2
    s_wait_loadcnt 0x4
    v_wmma_scale_f32_16x16x128_f8f6f4 v[136:143], v[114:129], v[34:49], v[136:143], v144, v133
    s_wait_loadcnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[136:143], v[98:113], v[50:65], v[136:143], v145, v134
    ds_store_b128 v2, v[140:143] offset:16
    ds_store_b128 v2, v[136:139]
.L_01a40:
    s_or_b32 exec_lo, exec_lo, s11
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_mov_b32 s2, exec_lo
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 0, v1
    s_cbranch_execz .L_01c1c
    v_lshlrev_b32_e32 v10, 5, v197
    v_lshrrev_b32_e32 v6, 1, v196
    s_mul_i32 s9, s9, 48
    v_and_b32_e32 v42, 15, v196
    s_add_co_i32 s3, s8, 0x700
    v_add_nc_u32_e32 v38, 0, v10
    ds_load_b128 v[2:5], v10
    v_and_or_b32 v18, v6, 8, s9
    v_or_b32_e32 v35, s3, v42
    ds_load_b128 v[10:13], v10 offset:16
    ds_load_b128 v[14:17], v38 offset:1040
    ds_load_b128 v[6:9], v38 offset:1024
    ds_load_b128 v[22:25], v38 offset:2064
    v_mul_lo_u32 v34, 0x700, v18
    ds_load_b128 v[18:21], v38 offset:2048
    ds_load_b128 v[26:29], v38 offset:3072
    ds_load_b128 v[30:33], v38 offset:3088
    s_load_b64 s[4:5], s[36:37], 0x310 nv
    v_add_nc_u32_e32 v43, s8, v34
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
    s_wait_dscnt 0x4
    v_pk_add_f32 v[2:3], v[2:3], v[18:19]
    v_pk_add_f32 v[4:5], v[4:5], v[20:21]
    v_pk_add_f32 v[6:7], v[6:7], v[22:23]
    v_pk_add_f32 v[8:9], v[8:9], v[24:25]
    v_add_nc_u32_e32 v11, 0x2300, v44
    s_wait_dscnt 0x3
    v_pk_add_f32 v[2:3], v[2:3], v[26:27]
    v_pk_add_f32 v[4:5], v[4:5], v[28:29]
    s_wait_dscnt 0x2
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
.L_01c1c:
    s_or_b32 exec_lo, exec_lo, s2
.L_01c20:
    s_wait_storecnt_dscnt 0x0
    s_barrier_signal 2
    v_readfirstlane_b32 s2, v240
    s_cmp_lg_u32 s2, 0
    s_barrier_wait 1
    s_cbranch_scc1 .L_01c3c
    s_barrier_signal -3
.L_01c3c:
    s_and_b32 s78, s74, 1
    s_lshl4_add_u32 s20, s74, vcc_hi
    s_lshl_b32 s40, s78, 12
    s_or_b32 s18, s20, 0x80000006
    s_and_b32 s23, s82, 3
    s_cselect_b32 s2, -1, 0
    s_xor_b32 s1, s1, -1
    v_ashrrev_i32_e32 v69, 31, v196
    s_or_b32 s1, s1, s2
    v_lshlrev_b32_e32 v211, 2, v197
    s_and_b32 vcc_lo, exec_lo, s1
    v_cmp_gt_i32_e64 s1, 0, v196
    v_lshlrev_b32_e32 v210, 2, v196
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[52:53], s[86:87], s[40:41]
    s_mul_u64 s[8:9], s[74:75], 0x180
    s_add_nc_u64 s[26:27], s[52:53], 0xe4000
    s_barrier_wait 0xfffd
    global_inv scope:SCOPE_SE
    s_cbranch_vccnz .L_02284
    v_lshrrev_b32_e32 v2, 30, v69
    s_load_b64 s[2:3], s[36:37], 0x310 nv
    v_and_b32_e32 v36, 0x70, v211
    v_add_nc_u32_e32 v2, v196, v2
    v_and_b32_e32 v3, -4, v2
    v_ashrrev_i32_e32 v2, 2, v2
    v_cmp_ne_u32_e32 vcc_lo, v196, v3
    v_sub_nc_u32_e32 v17, v196, v3
    s_and_b32 vcc_lo, s1, vcc_lo
    v_add_lshl_u32 v26, s82, v17, 3
    v_subrev_co_ci_u32_e64 v2, null, 0, v2, vcc_lo
    v_cmp_gt_i32_e64 s1, 20, v196
    v_min_i32_e32 v16, 4, v2
    v_mad_u32 v10, 0x700, v16, v26
    v_add_nc_u32_e32 v2, 0x15000, v10
    v_ashrrev_i32_e32 v11, 31, v10
    v_ashrrev_i32_e32 v3, 31, v2
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[12:13], v[10:11], 2, s[2:3]
    v_lshl_add_u64 v[14:15], v[2:3], 2, s[2:3]
    s_load_b64 s[2:3], s[84:85], 0x3f8 nv
    global_load_b128 v[2:5], v[12:13], off
    global_load_b128 v[6:9], v[14:15], off
    global_load_b128 v[18:21], v[12:13], off offset:16
    global_load_b128 v[22:25], v[14:15], off offset:16
    v_min_i32_e32 v12, 0x4f8, v26
    v_ashrrev_i32_e32 v13, 31, v12
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[12:13], v[12:13], 2, s[2:3]
    s_lshl_b32 s2, s82, 3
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
    v_and_b32_e32 v24, 0x70, v210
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
    s_cbranch_execz .L_01f60
    s_load_b64 s[4:5], s[36:37], 0x318 nv
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[10:11], v[10:11], 1, s[4:5]
    s_clause 0x1
    global_store_b64 v[10:11], v[12:13], off scope:SCOPE_DEV
    global_store_b64 v[10:11], v[14:15], off offset:8 scope:SCOPE_DEV
.L_01f60:
    s_or_b32 exec_lo, exec_lo, s3
    s_wait_dscnt 0x2
    v_add_f32_e32 v10, v19, v20
    s_ashr_i32 s3, s82, 2
    s_and_b32 s5, s1, vcc_lo
    s_wait_dscnt 0x1
    v_add_f32_e32 v10, v10, v21
    s_wait_dscnt 0x0
    v_add_f32_e32 v10, v10, v22
    s_and_saveexec_b32 s4, s5
    s_cbranch_execz .L_02208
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
    v_add3_u32 v23, s3, s82, v16
    v_lshrrev_b32_e32 v26, 8, v25
    s_and_b32 s5, s18, 0xfffff6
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
    v_maximumminimum_f32 v7, v7, s61, 0x43e00000
    v_maximumminimum_f32 v2, v2, s61, 0x43e00000
    v_maximumminimum_f32 v5, v5, s61, 0x43e00000
    v_maximumminimum_f32 v8, v8, s61, 0x43e00000
    v_maximumminimum_f32 v6, v6, s61, 0x43e00000
    v_maximumminimum_f32 v3, v3, s61, 0x43e00000
    v_cvt_pk_fp8_f32 v15.l, v7, 0
    v_cvt_pk_fp8_f32 v18.l, v2, 0
    v_maximumminimum_f32 v4, v4, s61, 0x43e00000
    v_maximumminimum_f32 v9, v9, s61, 0x43e00000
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
.L_02208:
    s_or_b32 exec_lo, exec_lo, s4
    v_cmp_eq_u32_e32 vcc_lo, 0, v17
    s_and_b32 s1, s1, vcc_lo
    s_and_b32 s4, s1, s2
    s_and_saveexec_b32 s1, s4
    s_cbranch_execz .L_0223c
    s_load_b64 s[4:5], s[36:37], 0x320 nv
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[4:5], s[4:5], s[8:9]
    global_atomic_add_f32 v16, v10, s[4:5] offset:192 scale_offset scope:SCOPE_DEV
.L_0223c:
    s_or_b32 exec_lo, exec_lo, s1
    s_and_b32 s1, s2, exec_lo
    s_cselect_b32 s1, 1, 0
    s_cmp_lg_u32 s1, 1
    s_cbranch_scc1 .L_02284
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s1, s0
    s_cbranch_execz .L_02280
    v_mov_b32_e32 v3, s18
    v_mov_b32_e32 v2, v195
    v_mov_b32_e32 v4, s3
    global_store_b64 v4, v[2:3], s[26:27] scale_offset scope:SCOPE_SYS
.L_02280:
    s_or_b32 exec_lo, exec_lo, s1
.L_02284:
    v_min_i32_e32 v226, 0x9f, v196
    s_load_b128 s[4:7], s[84:85], 0x3c8 nv
    v_cmp_gt_i32_e64 s1, 0, v196
    s_add_co_i32 s2, s82, 0x100
    v_lshrrev_b32_e32 v227, 4, v197
    v_mul_hi_i32 v2, 0x66666667, v226
    s_lshl_b32 s16, s82, 4
    v_lshrrev_b32_e32 v222, 2, v1
    v_and_b32_e32 v212, 15, v196
    v_lshlrev_b32_e32 v101, 3, v227
    v_bfe_u32 v219, v196, 5, 2
    v_and_b32_e32 v206, 16, v196
    v_mov_b32_e32 v207, v195
    v_lshrrev_b32_e32 v3, 31, v2
    v_ashrrev_i32_e32 v2, 2, v2
    v_or_b32_e32 v8, 8, v219
    v_mov_b32_e32 v209, v195
    v_lshlrev_b32_e32 v208, 7, v219
    v_add_nc_u32_e32 v6, v2, v3
    v_min_u32_e32 v68, 9, v8
    v_mul_lo_u32 v4, v6, 10
    v_lshlrev_b32_e32 v194, 7, v68
    v_sub_nc_u32_e32 v2, v226, v4
    v_cmp_ne_u32_e32 vcc_lo, v226, v4
    v_ashrrev_i32_e32 v3, 31, v2
    s_and_b32 vcc_lo, s1, vcc_lo
    v_subrev_co_ci_u32_e64 v6, null, 0, v6, vcc_lo
    v_lshlrev_b64_e32 v[2:3], 7, v[2:3]
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[2:3], s[4:5], v[2:3]
    v_mad_nc_i64_i32 v[4:5], 0x5000, s82, v[2:3]
    v_mad_nc_i64_i32 v[2:3], 0x5000, s2, v[2:3]
    v_mad_nc_i64_i32 v[4:5], 0x500, v6, v[4:5]
    v_mad_nc_i64_i32 v[6:7], 0x500, v6, v[2:3]
    v_mov_b32_e32 v2, v1
    global_prefetch_b8 v[4:5], off
    global_prefetch_b8 v[6:7], off
    v_ashrrev_i32_e32 v3, 31, v2
    v_cmp_gt_i32_e32 vcc_lo, 0, v2
    s_load_b128 s[12:15], s[84:85], 0x490 nv
    v_lshrrev_b32_e32 v3, 30, v3
    v_add_nc_u32_e32 v3, v2, v3
    v_and_b32_e32 v4, -4, v3
    v_sub_nc_u32_e32 v5, v2, v4
    v_cmp_ne_u32_e64 s2, v2, v4
    v_ashrrev_i32_e32 v2, 2, v3
    v_lshl_add_u32 v4, v222, 12, s16
    v_lshl_add_u32 v5, v5, 1, v101
    s_and_b32 vcc_lo, vcc_lo, s2
    s_clause 0x1
    global_load_b64 v[18:19], v5, s[24:25] scale_offset
    global_load_b64 v[20:21], v5, s[24:25] offset:8 scale_offset
    v_subrev_co_ci_u32_e64 v2, null, 0, v2, vcc_lo
    v_ashrrev_i32_e32 v5, 31, v4
    v_or_b32_e32 v6, v4, v212
    v_cmp_gt_i32_e32 vcc_lo, 0, v4
    v_lshl_add_u32 v2, v2, 12, s16
    v_ashrrev_i32_e32 v3, 31, v2
    v_lshrrev_b32_e32 v3, 23, v3
    v_add_nc_u32_e32 v3, v2, v3
    v_and_b32_e32 v3, 0xfffffe00, v3
    v_sub_nc_u32_e32 v2, v2, v3
    v_lshrrev_b32_e32 v3, 27, v5
    v_or_b32_e32 v5, v2, v212
    v_add_nc_u32_e32 v2, v6, v3
    v_add_nc_u32_e32 v7, 0xfffffe40, v5
    v_and_b32_e32 v3, 0xffffffe0, v2
    v_ashrrev_i32_e32 v9, 5, v2
    v_lshrrev_b32_e32 v4, 31, v7
    v_cmp_ne_u32_e64 s2, v6, v3
    v_mad_nc_i64_i32 v[2:3], 0x500, v6, s[4:5]
    s_add_co_i32 s4, s82, 0xffffff20
    v_add_nc_u32_e32 v4, v7, v4
    s_and_b32 vcc_lo, vcc_lo, s2
    v_subrev_co_ci_u32_e64 v6, null, 0, v9, vcc_lo
    v_and_b32_e32 v8, -2, v4
    v_cmp_gt_i32_e32 vcc_lo, 0x1c0, v5
    v_ashrrev_i32_e32 v4, 1, v4
    v_add_nc_u64_e32 v[2:3], v[2:3], v[206:207]
    v_mul_lo_u32 v6, v6, 40
    v_cmp_ne_u32_e64 s2, v7, v8
    v_add_nc_u64_e32 v[46:47], v[2:3], v[194:195]
    s_and_b32 vcc_lo, vcc_lo, s2
    v_add_nc_u64_e32 v[30:31], v[2:3], v[208:209]
    v_subrev_co_ci_u32_e64 v4, null, 0, v4, vcc_lo
    v_lshl_add_u32 v22, v219, 2, v6
    v_lshl_add_u32 v58, v68, 2, v6
    s_cmp_gt_i32 s4, -1
    v_max_i32_e32 v23, 0, v4
    s_clause 0x3
    global_load_b128 v[2:5], v[30:31], off
    global_load_b128 v[6:9], v[30:31], off offset:32
    global_load_b128 v[10:13], v[30:31], off offset:64
    global_load_b128 v[14:17], v[30:31], off offset:96
    v_add_nc_u32_e32 v36, 16, v22
    global_load_b32 v98, v22, s[6:7]
    s_cselect_b32 s2, -1, 0
    v_lshlrev_b32_e32 v194, 1, v23
    s_lshl_b32 s3, s4, 2
    s_cmp_lt_i32 s3, 5
    s_cselect_b32 s5, -1, 0
    s_and_b32 s5, s2, s5
    s_wait_loadcnt 0x6
    v_lshlrev_b64_e32 v[26:27], 6, v[18:19]
    s_wait_loadcnt 0x5
    v_lshlrev_b64_e32 v[34:35], 6, v[20:21]
    s_clause 0x1
    global_load_b128 v[18:21], v[30:31], off offset:512
    global_load_b128 v[22:25], v[30:31], off offset:544
    v_add_nc_u64_e32 v[42:43], v[26:27], v[194:195]
    v_add_nc_u64_e32 v[44:45], v[34:35], v[194:195]
    global_load_b32 v99, v36, s[6:7]
    s_clause 0x1
    global_load_b128 v[34:37], v[46:47], off
    global_load_b128 v[38:41], v[46:47], off offset:32
    s_clause 0x1
    global_load_b128 v[26:29], v[30:31], off offset:576
    global_load_b128 v[30:33], v[30:31], off offset:608
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[50:51], s[12:13], v[42:43]
    v_add_nc_u64_e32 v[52:53], s[14:15], v[42:43]
    v_add_nc_u64_e32 v[54:55], s[12:13], v[44:45]
    v_add_nc_u64_e32 v[56:57], s[14:15], v[44:45]
    s_clause 0x1
    global_load_b128 v[42:45], v[46:47], off offset:64
    global_load_b128 v[46:49], v[46:47], off offset:96
    global_load_b32 v100, v58, s[6:7]
    global_load_u16 v106, v[50:51], off
    global_load_u16 v107, v[52:53], off
    global_load_u16 v104, v[54:55], off
    global_load_u16 v105, v[56:57], off
    v_lshrrev_b32_e32 v50, 26, v69
    v_add_nc_u32_e32 v50, v196, v50
    v_and_b32_e32 v51, 0xffffffc0, v50
    v_ashrrev_i32_e32 v50, 6, v50
    v_cmp_ne_u32_e32 vcc_lo, v196, v51
    v_sub_nc_u32_e32 v66, v196, v51
    s_and_b32 vcc_lo, s1, vcc_lo
    v_lshlrev_b32_e32 v58, 3, v66
    v_subrev_co_ci_u32_e64 v50, null, 0, v50, vcc_lo
    s_and_b32 s2, s5, exec_lo
    s_cselect_b32 s2, 1, 0
    v_add_nc_u32_e32 v67, s3, v50
    s_cmp_lg_u32 s2, 1
    s_cbranch_scc1 .L_026d8
    v_min_i32_e32 v52, 4, v67
    s_load_b64 s[2:3], s[36:37], 0x1e0 nv
    s_load_b64 s[6:7], s[84:85], 0x400 nv
    v_ashrrev_i32_e32 v53, 1, v58
    v_ashrrev_i32_e32 v59, 31, v58
    global_load_b64 v[50:51], v52, s[24:25] scale_offset
    v_add_nc_u32_e32 v53, 0xffffff20, v53
    v_max_i32_e32 v53, 0, v53
    v_lshlrev_b32_e32 v194, 1, v53
    s_wait_kmcnt 0x0
    global_load_b32 v70, v52, s[2:3] scale_offset
    v_lshl_add_u64 v[54:55], v[58:59], 2, s[6:7]
    s_wait_loadcnt 0x1
    v_lshlrev_b64_e32 v[50:51], 6, v[50:51]
    v_add_nc_u64_e32 v[60:61], v[50:51], v[194:195]
    s_clause 0x1
    global_load_b128 v[50:53], v[54:55], off
    global_load_b128 v[54:57], v[54:55], off offset:16
    v_add_nc_u64_e32 v[62:63], s[12:13], v[60:61]
    v_add_nc_u64_e32 v[64:65], s[14:15], v[60:61]
    global_load_b64 v[60:61], v[62:63], off
    global_load_b64 v[62:63], v[64:65], off
    s_wait_loadcnt 0x3
    v_mov_b32_e32 v64, v51
    v_mov_b32_e32 v51, v52
    v_mov_b32_e32 v65, v53
    s_wait_loadcnt 0x2
    v_mov_b32_e32 v52, v55
    v_mov_b32_e32 v55, v56
    v_mov_b32_e32 v53, v57
    s_branch .L_0270c
.L_026d8:
    v_mov_b32_e32 v50, 0
    v_mov_b32_e32 v62, 0
    v_mov_b32_e32 v70, -1
    v_mov_b32_e32 v63, 0
    v_mov_b32_e32 v60, 0
    v_mov_b32_e32 v61, 0
    v_mov_b32_e32 v64, 0
    v_mov_b32_e32 v51, v50
    v_mov_b32_e32 v65, v50
    v_mov_b32_e32 v54, v50
    v_mov_b32_e32 v52, v50
    v_mov_b32_e32 v55, v50
    v_mov_b32_e32 v53, v50
.L_0270c:
    v_cmp_gt_i32_e32 vcc_lo, 32, v196
    s_and_b32 s2, vcc_lo, s5
    s_and_saveexec_b32 s6, s2
    s_cbranch_execz .L_02794
    v_min_i32_e32 v56, 15, v196
    global_load_b64 v[72:73], v56, s[26:27] offset:320 scale_offset scope:SCOPE_SYS
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s18, v73
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_02794
    v_ashrrev_i32_e32 v57, 31, v56
    s_mov_b64 s[2:3], 0
    s_mov_b32 s7, 0
    v_lshl_add_u64 v[56:57], v[56:57], 3, s[26:27]
    v_add_nc_u64_e32 v[56:57], 0x140, v[56:57]
.L_02758:
    s_sleep 1
    global_load_b64 v[72:73], v[56:57], off scope:SCOPE_SYS
    v_cmp_lt_u64_e64 s11, 0x8f0d17e, s[2:3]
    s_add_nc_u64 s[2:3], s[2:3], 1
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s18, v73
    s_or_b32 s11, s11, vcc_lo
    s_and_b32 s11, exec_lo, s11
    s_or_b32 s7, s11, s7
    s_and_not1_b32 exec_lo, exec_lo, s7
    s_cbranch_execnz .L_02758
.L_02794:
    s_or_b32 exec_lo, exec_lo, s6
    s_wait_loadcnt 0x0
    s_wait_storecnt 0x0
    s_barrier_signal 2
    s_or_b32 s11, s20, 0x80000008
    s_and_b32 s2, s5, exec_lo
    s_cselect_b32 s2, 1, 0
    s_add_nc_u64 s[26:27], s[52:53], 0xe8000
    s_cmp_lg_u32 s2, 1
    s_barrier_wait 1
    s_cbranch_scc1 .L_02cd8
    v_cmp_gt_i32_e32 vcc_lo, 0x100, v196
    v_cmp_gt_i32_e64 s2, 5, v67
    s_and_b32 s2, vcc_lo, s2
    s_and_saveexec_b32 s5, s2
    s_cbranch_execz .L_02ca0
    s_clause 0x1
    s_load_b128 s[28:31], s[36:37], 0x318 nv
    s_load_b64 s[2:3], s[36:37], 0x338 nv
    v_mul_lo_u32 v56, 0x700, v67
    v_and_b32_e32 v77, 0xffff0000, v60
    v_lshlrev_b32_e32 v76, 16, v60
    v_and_b32_e32 v79, 0xffff0000, v63
    v_lshlrev_b32_e32 v78, 16, v63

// ==== attention: first product, query and value side (A) ====
    v_cmp_lt_i32_e32 vcc_lo, 55, v66
    v_add3_u32 v56, v58, v56, 0x500
    v_ashrrev_i32_e32 v57, 31, v56
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[6:7], s[30:31], s[8:9]
    v_lshl_add_u64 v[56:57], v[56:57], 1, s[28:29]
    global_load_b32 v59, v67, s[6:7] offset:192 scale_offset
    global_load_b128 v[72:75], v[56:57], off
    v_and_b32_e32 v57, 0xffff0000, v62
    v_lshlrev_b32_e32 v56, 16, v62
    s_wait_loadcnt 0x1
    v_mul_f32_e32 v59, 0x3b000000, v59
    s_wait_loadcnt 0x0
    v_lshlrev_b32_e32 v81, 16, v73
    v_add_f32_e32 v59, 0x1e3ce508, v59
    v_lshlrev_b32_e32 v80, 16, v72
    v_and_b32_e32 v73, 0xffff0000, v73
    v_and_b32_e32 v72, 0xffff0000, v72
    v_lshlrev_b32_e32 v83, 16, v75
    v_rsq_f32_e32 v60, v59
    v_lshlrev_b32_e32 v82, 16, v74
    v_and_b32_e32 v75, 0xffff0000, v75
    v_and_b32_e32 v74, 0xffff0000, v74
    v_pk_mul_f32 v[80:81], v[60:61], v[80:81] op_sel_hi:[0,1]
    v_pk_mul_f32 v[72:73], v[60:61], v[72:73] op_sel_hi:[0,1]
    v_pk_mul_f32 v[62:63], v[60:61], v[82:83] op_sel_hi:[0,1]
    v_pk_mul_f32 v[74:75], v[60:61], v[74:75] op_sel_hi:[0,1]
    v_pk_mul_f32 v[50:51], v[50:51], v[80:81]
    v_pk_mul_f32 v[64:65], v[64:65], v[72:73]
    v_pk_mul_f32 v[54:55], v[54:55], v[62:63]
    v_pk_mul_f32 v[52:53], v[52:53], v[74:75]
    v_and_b32_e32 v73, 0xffff0000, v61
    v_cvt_pk_bf16_f32 v59, v50, v51
    v_cvt_pk_bf16_f32 v71, v64, v65
    v_cvt_pk_bf16_f32 v80, v54, v55
    v_cvt_pk_bf16_f32 v81, v52, v53
    v_lshlrev_b32_e32 v72, 16, v61
    v_and_b32_e32 v51, 0xffff0000, v59
    v_lshlrev_b32_e32 v50, 16, v59
    v_and_b32_e32 v53, 0xffff0000, v71
    v_lshlrev_b32_e32 v52, 16, v71
    v_and_b32_e32 v55, 0xffff0000, v80
    v_lshlrev_b32_e32 v54, 16, v80
    v_and_b32_e32 v61, 0xffff0000, v81
    v_lshlrev_b32_e32 v60, 16, v81
    v_pk_mul_f32 v[62:63], v[76:77], v[50:51]
    v_pk_mul_f32 v[74:75], v[56:57], v[52:53] neg_lo:[0,1] neg_hi:[0,1]
    v_pk_mul_f32 v[50:51], v[56:57], v[50:51]
    v_pk_mul_f32 v[52:53], v[76:77], v[52:53]
    v_pk_mul_f32 v[56:57], v[72:73], v[54:55]
    v_pk_mul_f32 v[76:77], v[78:79], v[60:61] neg_lo:[0,1] neg_hi:[0,1]
    v_pk_mul_f32 v[54:55], v[78:79], v[54:55]
    v_pk_mul_f32 v[60:61], v[72:73], v[60:61]
    v_pk_add_f32 v[62:63], v[62:63], v[74:75]
    v_pk_add_f32 v[50:51], v[50:51], v[52:53]
    v_pk_add_f32 v[52:53], v[56:57], v[76:77]
    v_lshrrev_b32_e32 v65, 16, v59
    v_pk_add_f32 v[54:55], v[54:55], v[60:61]
    v_cvt_pk_bf16_f32 v56, v62, v63
    v_cvt_pk_bf16_f32 v51, v50, v51
    v_cvt_pk_bf16_f32 v52, v52, v53
    v_lshrrev_b32_e32 v82, 16, v71
    v_cvt_pk_bf16_f32 v53, v54, v55
    v_lshrrev_b32_e32 v54, 16, v56
    v_lshrrev_b32_e32 v73, 16, v80
    v_cndmask_b16 v50.l, v59.l, v56.l, vcc_lo
    v_lshrrev_b32_e32 v55, 16, v51
    v_cndmask_b16 v51.l, v71.l, v51.l, vcc_lo
    v_lshrrev_b32_e32 v56, 16, v52
    v_cndmask_b16 v52.l, v80.l, v52.l, vcc_lo
    v_cndmask_b16 v54.l, v65.l, v54.l, vcc_lo
    v_lshrrev_b32_e32 v76, 16, v81
    v_lshrrev_b32_e32 v60, 16, v53
    v_cndmask_b16 v53.l, v81.l, v53.l, vcc_lo
    v_cndmask_b16 v55.l, v82.l, v55.l, vcc_lo
    v_cndmask_b16 v57.l, v73.l, v56.l, vcc_lo
    v_mov_b16_e32 v56.l, v52.l
    v_lshlrev_b32_e32 v50, 16, v50
    v_mov_b16_e32 v61.l, v54.l
    v_lshlrev_b32_e32 v52, 16, v51
    v_cndmask_b16 v54.l, v76.l, v60.l, vcc_lo
    v_mov_b16_e32 v60.l, v53.l
    v_lshlrev_b32_e32 v53, 16, v55
    v_lshlrev_b32_e32 v51, 16, v61
    v_maximum_f32 v55, |v50|, |v52|
    v_lshlrev_b32_e32 v56, 16, v56
    v_lshlrev_b32_e32 v60, 16, v60
    v_lshlrev_b32_e32 v57, 16, v57
    v_lshlrev_b32_e32 v61, 16, v54
    v_maximum3_f32 v55, v55, |v51|, |v53|
    v_mov_b16_e32 v65.h, v82.l
    v_mov_b16_e32 v73.h, v76.l
    v_maximum3_f32 v54, v55, |v56|, |v60|
    v_maximum3_f32 v54, v54, |v57|, |v61|
    v_maximum_f32_e64_dpp v54, v54, v54 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v55, v54 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_maximum3_f32 v55, v54, v55, 0x2edbe6ff
    v_div_scale_f32 v54, null, 0x43e00000, 0x43e00000, v55
    v_div_scale_f32 v64, vcc_lo, v55, 0x43e00000, v55
    v_rcp_f32_e32 v62, v54
    v_nop
    v_fma_f32 v63, -v54, v62, 1.0
    v_fmac_f32_e32 v62, v63, v62
    v_mul_f32_e32 v63, v64, v62
    v_fma_f32 v72, -v54, v63, v64
    v_fmac_f32_e32 v63, v72, v62
    v_mov_b16_e32 v72.l, v80.l
    v_mov_b16_e32 v72.h, v81.l
    v_fma_f32 v54, -v54, v63, v64
    v_div_fmas_f32 v63, v54, v62, v63
    v_lshl_add_u32 v62, v67, 9, v58
    v_add_nc_u32_e32 v54, s10, v70
    v_div_fixup_f32 v64, v63, 0x43e00000, v55
    v_ashrrev_i32_e32 v63, 31, v62
    v_ashrrev_i32_e32 v55, 31, v54
    v_and_b32_e32 v67, 0x7fffff, v64
    v_lshl_add_u64 v[74:75], v[62:63], 1, s[2:3]
    v_bfe_u32 v62, v64, 23, 8
    v_mov_b16_e32 v64.l, v59.l
    v_mov_b16_e32 v64.h, v71.l
    v_cmp_ne_u32_e32 vcc_lo, 0, v67
    s_clause 0x1
    global_store_b64 v[74:75], v[64:65], off scope:SCOPE_DEV
    global_store_b64 v[74:75], v[72:73], off offset:8 scope:SCOPE_DEV
    v_add_co_ci_u32_e64 v59, null, 0, v62, vcc_lo
    v_cmp_lt_i32_e32 vcc_lo, -1, v70
    v_med3_u32 v62, v59, 1, 0xfe
    s_and_saveexec_b32 s2, vcc_lo
    s_cbranch_execz .L_02c58
    s_load_b64 s[6:7], s[84:85], 0x5f8 nv
    v_lshlrev_b32_e32 v59, 23, v62
    v_mov_b16_e32 v64.h, 0
    v_sub_nc_u32_e32 v70, 0x7f000000, v59
    v_ashrrev_i32_e32 v59, 31, v58
    v_mov_b16_e32 v64.l, v64.h
    v_mov_b16_e32 v65.l, v64.h
    v_mov_b16_e32 v65.h, v64.h
    v_pk_mul_f32 v[56:57], v[70:71], v[56:57] op_sel_hi:[0,1]
    v_pk_mul_f32 v[50:51], v[70:71], v[50:51] op_sel_hi:[0,1]
    v_pk_mul_f32 v[52:53], v[70:71], v[52:53] op_sel_hi:[0,1]
    v_pk_mul_f32 v[60:61], v[70:71], v[60:61] op_sel_hi:[0,1]
    v_maximumminimum_f32 v63, v57, s61, 0x43e00000
    v_maximumminimum_f32 v67, v56, s61, 0x43e00000
    v_lshlrev_b64_e32 v[56:57], 9, v[54:55]
    v_maximumminimum_f32 v50, v50, s61, 0x43e00000
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[58:59], s[6:7], v[58:59]
    v_maximumminimum_f32 v52, v52, s61, 0x43e00000
    v_maximumminimum_f32 v61, v61, s61, 0x43e00000
    v_maximumminimum_f32 v60, v60, s61, 0x43e00000
    v_maximumminimum_f32 v70, v51, s61, 0x43e00000
    v_maximumminimum_f32 v53, v53, s61, 0x43e00000
    v_cvt_pk_fp8_f32 v64.l, v50, v52
    v_add_nc_u64_e32 v[50:51], v[58:59], v[56:57]
    v_cvt_pk_fp8_f32 v65.l, v67, v60
    v_cvt_pk_fp8_f32 v65.h, v63, v61 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v64.h, v70, v53 op_sel:[0,0,1]
    global_store_b64 v[50:51], v[64:65], off scope:SCOPE_DEV
.L_02c58:
    s_or_b32 exec_lo, exec_lo, s2
    v_and_b32_e32 v50, 3, v66
    v_cmp_eq_u32_e64 s2, 0, v50
    s_and_b32 s2, s2, vcc_lo
    s_and_b32 exec_lo, exec_lo, s2
    s_cbranch_execz .L_02ca0
    s_load_b64 s[2:3], s[84:85], 0x600 nv
    v_ashrrev_i32_e32 v50, 2, v66
    v_ashrrev_i32_e32 v51, 31, v50
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[50:51], s[2:3], v[50:51]
    v_lshl_add_u64 v[50:51], v[54:55], 4, v[50:51]
    global_store_b8 v[50:51], v62, off scope:SCOPE_DEV
.L_02ca0:
    s_or_b32 exec_lo, exec_lo, s5
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s2, s0
    s_cbranch_execz .L_02cd4
    v_mov_b32_e32 v51, s11
    v_mov_b32_e32 v50, v195
    v_mov_b32_e32 v52, s4
    global_store_b64 v52, v[50:51], s[26:27] scale_offset scope:SCOPE_SYS
.L_02cd4:
    s_or_b32 exec_lo, exec_lo, s2
.L_02cd8:
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    s_load_b64 s[2:3], s[36:37], 0x328 nv
    v_lshlrev_b32_e32 v102, 3, v196
    s_mov_b32 s4, exec_lo
    v_ashrrev_i32_e32 v103, 31, v102
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[2:3], s[2:3], 0x6000
    global_load_b64 v[50:51], v196, s[2:3] scale_offset scope:SCOPE_SYS
    v_add_nc_u64_e32 v[64:65], s[2:3], v[102:103]
    s_wait_loadcnt 0x0
    v_bitop3_b32 v50, s18, 0xffffff, v51 bitop3:0x48
    v_cmpx_ne_u32_e32 0, v50
    s_cbranch_execz .L_02d94
    s_mov_b32 s6, 0
    s_mov_b32 s5, 0
.L_02d48:
    s_sleep 1
    global_load_b64 v[50:51], v[64:65], off scope:SCOPE_SYS
    s_add_co_i32 s7, s6, 1
    s_cmp_gt_u32 s6, 0x1fffffe
    s_cselect_b32 s6, -1, 0
    s_wait_loadcnt 0x0
    v_bitop3_b32 v50, s18, 0xffffff, v51 bitop3:0x48
    v_cmp_eq_u32_e32 vcc_lo, 0, v50
    s_or_b32 s6, s6, vcc_lo
    s_and_b32 s6, exec_lo, s6
    s_or_b32 s5, s6, s5
    s_mov_b32 s6, s7
    s_and_not1_b32 exec_lo, exec_lo, s5
    s_cbranch_execnz .L_02d48
.L_02d94:
    s_or_b32 exec_lo, exec_lo, s4
    v_add_nc_u32_e32 v223, 0x600, v196
    s_clause 0x5
    global_load_b64 v[62:63], v[64:65], off scope:SCOPE_SYS
    global_load_b64 v[60:61], v[64:65], off offset:2048 scope:SCOPE_SYS
    global_load_b64 v[58:59], v[64:65], off offset:4096 scope:SCOPE_SYS
    global_load_b64 v[56:57], v[64:65], off offset:6144 scope:SCOPE_SYS
    global_load_b64 v[54:55], v[64:65], off offset:8192 scope:SCOPE_SYS
    global_load_b64 v[50:51], v[64:65], off offset:10240 scope:SCOPE_SYS
    v_lshrrev_b32_e32 v220, 5, v196
    s_ashr_i32 s83, s82, 31
    s_mov_b32 s79, s41
    v_cmp_gt_i32_e32 vcc_lo, 0x640, v223
    s_mov_b32 s4, exec_lo
    v_cndmask_b32_e32 v70, v196, v223, vcc_lo
    global_load_b64 v[52:53], v70, s[2:3] scale_offset scope:SCOPE_SYS
    s_wait_loadcnt 0x5
    v_bitop3_b32 v66, s18, v63, v61 bitop3:0x7e
    s_wait_loadcnt 0x4
    v_xor_b32_e32 v67, s18, v59
    s_wait_loadcnt 0x3
    v_xor_b32_e32 v71, s18, v57
    s_wait_loadcnt 0x2
    v_xor_b32_e32 v72, s18, v55
    s_wait_loadcnt 0x1
    v_xor_b32_e32 v73, s18, v51
    v_or3_b32 v66, v66, v67, v71
    v_or3_b32 v66, v66, v72, v73
    s_wait_loadcnt 0x0
    v_xor_b32_e32 v67, s18, v53
    v_bitop3_b32 v66, v66, 0xffffff, v67 bitop3:0xc8
    v_cmpx_ne_u32_e32 0, v66
    s_cbranch_execz .L_02f58
    v_lshlrev_b32_e32 v50, 3, v70
    s_mov_b32 s5, 0
    v_ashrrev_i32_e32 v51, 31, v50
    v_add_nc_u64_e32 v[66:67], s[2:3], v[50:51]
    s_mov_b64 s[2:3], 0
.L_02e80:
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
    v_bitop3_b32 v71, s18, v63, v61 bitop3:0x7e
    s_wait_loadcnt 0x4
    v_xor_b32_e32 v72, s18, v59
    s_wait_loadcnt 0x3
    v_xor_b32_e32 v73, s18, v57
    s_wait_loadcnt 0x2
    v_xor_b32_e32 v74, s18, v55
    s_wait_loadcnt 0x1
    v_xor_b32_e32 v75, s18, v51
    v_or3_b32 v71, v71, v72, v73
    s_wait_loadcnt 0x0
    v_xor_b32_e32 v72, s18, v53
    v_or3_b32 v71, v71, v74, v75
    v_bitop3_b32 v71, v71, 0xffffff, v72 bitop3:0xc8
    v_cmp_eq_u32_e32 vcc_lo, 0, v71
    s_or_b32 s6, s6, vcc_lo
    s_and_b32 s6, exec_lo, s6
    s_or_b32 s5, s6, s5
    s_and_not1_b32 exec_lo, exec_lo, s5
    s_cbranch_execnz .L_02e80
    s_or_b32 exec_lo, exec_lo, s5
.L_02f58:
    s_or_b32 exec_lo, exec_lo, s4
    v_lshrrev_b32_e32 v64, 29, v69
    v_add_nc_u32_e32 v218, 0x100, v196
    v_add_nc_u32_e32 v217, 0x200, v196
    v_add_nc_u32_e32 v216, 0x300, v196
    v_add_nc_u32_e32 v225, 0x400, v196
    v_add_nc_u32_e32 v64, v196, v64
    v_ashrrev_i32_e32 v65, 31, v218
    v_ashrrev_i32_e32 v69, 31, v217
    v_cmp_gt_i32_e64 s4, 0, v218
    v_cmp_gt_i32_e64 s3, 0, v217
    v_and_b32_e32 v66, -8, v64
    v_lshrrev_b32_e32 v65, 29, v65
    v_lshrrev_b32_e32 v69, 29, v69
    v_ashrrev_i32_e32 v64, 3, v64
    v_add_nc_u32_e32 v67, 0x4040, v210
    v_cmp_ne_u32_e32 vcc_lo, v196, v66
    v_add_nc_u32_e32 v65, v218, v65
    v_sub_nc_u32_e32 v66, v196, v66
    v_add_nc_u32_e32 v69, v217, v69
    v_lshrrev_b32_e32 v63, 24, v63
    s_and_b32 s2, s1, vcc_lo
    v_and_b32_e32 v72, -8, v65
    v_cndmask_b32_e64 v71, 0, 1, s2
    v_mad_u32 v73, v66, s33, 0x5a80
    v_add_nc_u32_e32 v74, 0x6200, v66
    v_ashrrev_i32_e32 v65, 3, v65
    v_cmp_ne_u32_e32 vcc_lo, v218, v72
    v_sub_nc_u32_e32 v64, v64, v71
    v_and_b32_e32 v72, -8, v69
    v_ashrrev_i32_e32 v69, 3, v69
    v_lshrrev_b32_e32 v61, 24, v61
    s_and_b32 vcc_lo, s4, vcc_lo
    v_lshl_add_u32 v71, v64, 2, v74
    v_add_nc_u32_e32 v64, v73, v64
    v_subrev_co_ci_u32_e64 v65, null, 0, v65, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 4, v66
    v_cmp_ne_u32_e64 s2, v217, v72
    v_ashrrev_i32_e32 v66, 31, v216
    v_add_nc_u32_e32 v224, 0x500, v196
    v_lshrrev_b32_e32 v59, 24, v59
    v_cndmask_b32_e32 v64, v64, v71, vcc_lo
    v_lshl_add_u32 v71, v65, 2, v74
    v_add_nc_u32_e32 v65, v73, v65
    s_and_b32 s2, s3, s2
    v_lshrrev_b32_e32 v66, 29, v66
    v_subrev_co_ci_u32_e64 v69, null, 0, v69, s2
    v_cndmask_b32_e32 v65, v65, v71, vcc_lo
    v_add_nc_u32_e32 v64, 0, v64
    ds_store_b32 v67, v62
    ds_store_b8 v64, v63
    v_add_nc_u32_e32 v63, 0, v65
    v_lshl_add_u32 v64, v69, 2, v74
    v_add_nc_u32_e32 v65, v73, v69
    v_ashrrev_i32_e32 v69, 31, v225
    v_add_nc_u32_e32 v62, v216, v66
    ds_store_b32 v67, v60 offset:1024
    ds_store_b8 v63, v61
    v_cndmask_b32_e32 v60, v65, v64, vcc_lo
    v_lshrrev_b32_e32 v61, 29, v69
    v_and_b32_e32 v66, -8, v62
    v_cmp_gt_i32_e64 s2, 0, v216
    v_ashrrev_i32_e32 v62, 3, v62
    v_add_nc_u32_e32 v60, 0, v60
    v_add_nc_u32_e32 v61, v225, v61
    v_cmp_ne_u32_e64 s5, v216, v66
    ds_store_b32 v67, v58 offset:2048
    v_cmp_gt_i32_e64 s6, 0, v225
    ds_store_b8 v60, v59
    v_and_b32_e32 v58, -8, v61
    s_and_b32 s5, s2, s5
    v_ashrrev_i32_e32 v59, 31, v224
    v_subrev_co_ci_u32_e64 v62, null, 0, v62, s5
    v_cmp_ne_u32_e64 s5, v225, v58
    v_ashrrev_i32_e32 v58, 31, v70
    v_lshrrev_b32_e32 v59, 29, v59
    v_ashrrev_i32_e32 v61, 3, v61
    ds_store_b32 v67, v56 offset:3072
    s_and_b32 s5, s6, s5
    v_lshrrev_b32_e32 v58, 29, v58
    v_add_nc_u32_e32 v59, v224, v59
    v_subrev_co_ci_u32_e64 v61, null, 0, v61, s5
    v_cmp_gt_i32_e64 s6, 0, v224
    v_add_nc_u32_e32 v58, v70, v58
    v_and_b32_e32 v56, -8, v59
    v_cmp_gt_i32_e64 s8, 0, v70
    v_lshl_add_u32 v60, v62, 2, v74
    v_add_nc_u32_e32 v62, v73, v62
    v_and_b32_e32 v63, -8, v58
    v_cmp_ne_u32_e64 s5, v224, v56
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
    v_min_i32_e32 v214, 7, v197
    s_mov_b32 s5, exec_lo
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 4, v1
    s_cbranch_execz .L_033f0
    v_mad_u32_u24 v54, v214, 20, 0
    v_mad_u32_u24 v58, v197, 20, 0
    v_cmp_gt_u32_e32 vcc_lo, 8, v197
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
    v_permlanex16_b32 v55, v50, s34, 0xfedcba98
    v_permlanex16_b32 v56, v51, s34, 0xfedcba98
    v_permlanex16_b32 v57, v52, s34, 0xfedcba98
    v_permlanex16_b32 v58, v53, s34, 0xfedcba98
    v_permlanex16_b32 v59, v54, s34, 0xfedcba98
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
    v_cmp_eq_u32_e32 vcc_lo, 0, v197
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_033f0
    v_add_f32_e32 v52, v52, v57
    v_add_f32_e32 v50, v50, v55
    v_add_nc_u32_e64 v55, 0x4000, 0
    v_add_f32_e32 v54, v54, v59
    v_add_f32_e32 v51, v51, v56
    v_add_f32_e32 v53, v53, v58
    ds_store_2addr_b32 v55, v50, v52 offset1:1
    ds_store_2addr_b32 v55, v51, v54 offset0:2 offset1:3
    ds_store_2addr_b32 v55, v53, v195 offset0:4 offset1:5
.L_033f0:
    s_or_b32 exec_lo, exec_lo, s5
    v_mul_u32_u24_e32 v50, 20, v219
    v_min_u32_e32 v215, 4, v212
    .p2align 8
    v_cmp_gt_u32_e32 vcc_lo, 2, v219
    v_or_b32_e32 v50, 0x5e40, v50
    v_or_b32_e32 v53, 0x5e40, v215
    v_mad_u32_u24 v52, v68, 20, v215
    v_mad_u32_u24 v51, v219, 20, v215
    v_add_nc_u32_e32 v50, v50, v215
    v_mad_u32_u24 v53, v68, 20, v53
    v_lshl_add_u32 v52, v52, 5, 0x4040
    v_lshl_add_u32 v51, v51, 5, 0x4040
    ds_load_u8 v66, v50
    ds_load_u8 v67, v50 offset:5
    ds_load_u8 v68, v50 offset:10
    ds_load_u8 v69, v50 offset:15
    ds_load_u8 v75, v50 offset:85
    ds_load_u8 v76, v50 offset:90
    ds_load_u8 v77, v50 offset:80
    ds_load_u8 v78, v50 offset:95
    v_or_b32_e32 v74, v52, v206
    v_add_nc_u32_e32 v79, v51, v206
    v_or_b32_e32 v62, v51, v206
    ds_load_b128 v[82:85], v74
    ds_load_u8 v108, v53
    ds_load_u8 v109, v53 offset:5
    ds_load_u8 v110, v53 offset:10
    ds_load_u8 v111, v53 offset:15
    ds_load_b128 v[50:53], v62
    ds_load_b128 v[54:57], v62 offset:160
    ds_load_b128 v[86:89], v74 offset:160
    ds_load_b128 v[58:61], v62 offset:320
    ds_load_b128 v[62:65], v62 offset:480
    ds_load_b128 v[90:93], v74 offset:320
    s_wait_dscnt 0xa
    v_cndmask_b32_e32 v82, 0, v82, vcc_lo
    v_perm_b32 v80, v66, v67, 0xc0c0004
    s_wait_dscnt 0x8
    v_perm_b32 v108, v108, v109, 0xc0c0004
    v_perm_b32 v81, v68, v69, 0xc0c0004
    ds_load_b128 v[66:69], v79 offset:2560
    ds_load_b128 v[70:73], v79 offset:2720
    ds_load_b128 v[94:97], v74 offset:480
    v_perm_b32 v112, v77, v75, 0xc0c0004
    v_perm_b32 v113, v76, v78, 0xc0c0004
    s_wait_dscnt 0x9
    v_perm_b32 v109, v110, v111, 0xc0c0004
    v_lshl_or_b32 v103, v81, 16, v80
    ds_load_b128 v[74:77], v79 offset:2880
    ds_load_b128 v[78:81], v79 offset:3040
    v_cndmask_b32_e32 v83, 0, v83, vcc_lo
    v_lshl_or_b32 v116, v113, 16, v112
    v_cndmask_b32_e32 v84, 0, v84, vcc_lo
    v_cndmask_b32_e32 v85, 0, v85, vcc_lo
    s_wait_dscnt 0x8
    v_cndmask_b32_e32 v86, 0, v86, vcc_lo
    v_cndmask_b32_e32 v87, 0, v87, vcc_lo
    v_cndmask_b32_e32 v88, 0, v88, vcc_lo
    v_cndmask_b32_e32 v89, 0, v89, vcc_lo
    s_wait_dscnt 0x5
    v_cndmask_b32_e32 v90, 0, v90, vcc_lo
    v_cndmask_b32_e32 v91, 0, v91, vcc_lo
    v_cndmask_b32_e32 v92, 0, v92, vcc_lo
    v_cndmask_b32_e32 v93, 0, v93, vcc_lo
    v_lshl_or_b32 v117, v109, 16, v108
    s_wait_dscnt 0x2
    v_cndmask_b32_e32 v94, 0, v94, vcc_lo
    v_cndmask_b32_e32 v95, 0, v95, vcc_lo
    v_cndmask_b32_e32 v96, 0, v96, vcc_lo
    v_cndmask_b32_e32 v97, 0, v97, vcc_lo
    v_wmma_scale_f32_16x16x128_f8f6f4 v[108:115], v[50:65], v[2:17], 0, v103, v98
    s_mov_b32 s7, 2
    v_and_b32_e32 v221, 0x1ff, v196
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[108:115], v[66:81], v[18:33], v[108:115], v116, v99
    v_nop
    v_nop
    v_lshlrev_b32_e32 v2, 5, v221
    v_add_nc_u32_e32 v213, 0, v2
    v_wmma_scale_f32_16x16x128_f8f6f4 v[108:115], v[82:97], v[34:49], v[108:115], v117, v100
    ds_store_b128 v213, v[112:115] offset:16
    ds_store_b128 v213, v[108:111]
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
    s_cbranch_scc1 .L_03a4c
    v_ashrrev_i32_e32 v7, 2, v7
    s_wait_dscnt 0x1
    v_div_scale_f32 v10, null, 0x44a00000, 0x44a00000, v5
    v_cmp_gt_i32_e32 vcc_lo, 0, v2
    s_load_b64 s[8:9], s[36:37], 0x340 nv
    v_lshlrev_b32_e32 v8, 2, v7
    v_rcp_f32_e32 v11, v10
    v_cmp_ne_u32_e64 s5, v2, v8
    v_lshlrev_b32_e32 v2, 3, v197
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
    v_lshl_add_u32 v7, v12, 12, s16
    v_add_f32_e32 v5, 0x1e3ce508, v5
    s_wait_dscnt 0x0
    v_add_f32_e32 v6, v6, v8
    v_rsq_f32_e32 v5, v5
    v_add_f32_e32 v6, v6, v9
    v_ashrrev_i32_e32 v9, 31, v7
    v_mul_f32_e32 v8, v5, v6
    v_lshrrev_b32_e32 v9, 23, v9
    v_fma_mixlo_bf16 v5, v5, v6, neg(0)
    v_and_b32_e32 v6, 1, v196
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
    v_or_b32_e32 v6, v7, v212
    v_cndmask_b32_e64 v5, v8, v5, s6
    v_lshl_add_u32 v3, v3, 13, v6
    v_cvt_pk_bf16_f32 v5, v5, s0
    s_wait_kmcnt 0x0
    global_store_b16 v3, v5, s[8:9] scale_offset scope:SCOPE_DEV
    s_cbranch_scc1 .L_03a4c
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
    s_cbranch_scc1 .L_039bc
    s_add_co_i32 s16, s7, -1
    s_mov_b32 s18, 0
    s_and_b32 s19, s16, -2
    s_mov_b32 s7, 1
.L_03890:
    v_add_nc_u32_e32 v7, s7, v2
    v_lshl_add_u32 v13, s7, 13, v3
    s_add_co_i32 s18, s18, 2
    s_add_co_i32 s7, s7, 2
    s_cmp_lg_u32 s18, s19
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
    s_cbranch_scc1 .L_03890
    s_bitcmp1_b32 s16, 0
    s_cselect_b32 s16, -1, 0
    s_and_b32 vcc_lo, exec_lo, s16
    s_cbranch_vccnz .L_039c4
    s_branch .L_03a4c
.L_039bc:
    s_mov_b32 s7, 1
    s_cbranch_execz .L_03a4c
.L_039c4:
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
.L_03a4c:
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_add_nc_u64 s[46:47], s[52:53], 0xe6000
    s_or_b32 s16, s20, 0x80000007
    s_barrier_wait 1
    s_and_saveexec_b32 s5, s0
    s_cbranch_execz .L_03a90
    v_mov_b32_e32 v3, s16
    v_mov_b32_e32 v2, v195
    s_lshl_b64 s[6:7], s[82:83], 3
    s_add_nc_u64 s[6:7], s[46:47], s[6:7]
    global_store_b64 v195, v[2:3], s[6:7] scope:SCOPE_SYS
.L_03a90:
    s_or_b32 exec_lo, exec_lo, s5
    s_lshr_b32 s5, s83, 28
    s_or_b32 s35, s20, 0x80000004
    s_add_co_i32 s5, s82, s5
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_and_b32 s6, s5, -16
    s_ashr_i32 s5, s5, 4
    s_cmp_lg_u32 s82, s6
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_cselect_b32 s7, -1, 0
    s_cmp_lt_i32 s82, 0
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_cselect_b32 s8, -1, 0
    s_and_b32 s7, s8, s7
    s_sub_co_ci_u32 s44, s5, 0
    s_sub_co_i32 s49, s82, s6
    s_cmp_gt_i32 s44, 4
    s_cbranch_scc1 .L_060d8
    s_load_b64 s[6:7], s[84:85], 0x408 nv
    v_bfe_u32 v31, v196, 5, 3
    v_mov_b32_e32 v2, s44
    v_lshlrev_b32_e32 v36, 1, v31
    v_or_b32_e32 v37, v36, v227
    global_load_b64 v[2:3], v2, s[24:25] scale_offset
    s_wait_kmcnt 0x0
    global_load_b32 v35, v37, s[6:7] scale_offset
    v_cmp_eq_u32_e64 s7, 0, v31
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    s_and_saveexec_b32 s5, s7
    s_cbranch_execz .L_03bc0
    s_wait_dscnt 0x0
    v_min_i32_e32 v4, 1, v197
    global_load_b64 v[6:7], v4, s[26:27] scale_offset scope:SCOPE_SYS
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s11, v7
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_03bc0
    v_lshlrev_b32_e32 v194, 3, v4
    s_mov_b64 s[8:9], 0
    s_mov_b32 s6, 0
    v_add_nc_u64_e32 v[4:5], s[26:27], v[194:195]
.L_03b84:
    s_sleep 1
    global_load_b64 v[6:7], v[4:5], off scope:SCOPE_SYS
    v_cmp_lt_u64_e64 s18, 0x8f0d17e, s[8:9]
    s_add_nc_u64 s[8:9], s[8:9], 1
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s11, v7
    s_or_b32 s18, s18, vcc_lo
    s_and_b32 s18, exec_lo, s18
    s_or_b32 s6, s18, s6
    s_and_not1_b32 exec_lo, exec_lo, s6
    s_cbranch_execnz .L_03b84
.L_03bc0:
    s_or_b32 exec_lo, exec_lo, s5
    s_lshl_b32 s50, s49, 5
    s_wait_loadcnt 0x1
    v_lshlrev_b64_e32 v[2:3], 6, v[2:3]
    s_max_i32 s5, s50, 0x1c0
    s_wait_dscnt 0x0
    s_addk_co_i32 s5, 0xfe40
    s_barrier_signal 2
    v_and_or_b32 v194, v210, 28, s5
    v_and_b32_e32 v38, 0xff, v196
    s_mov_b32 s5, exec_lo
    v_add_nc_u64_e32 v[2:3], v[2:3], v[194:195]
    s_wait_dscnt 0x0
    v_add_nc_u64_e32 v[4:5], s[12:13], v[2:3]
    v_add_nc_u64_e32 v[2:3], s[14:15], v[2:3]
    s_barrier_wait 1
    global_load_b32 v32, v[4:5], off
    global_load_b32 v33, v[2:3], off
    v_cmpx_gt_u32_e32 40, v38
    s_cbranch_execz .L_03d60
    s_load_b128 s[12:15], s[84:85], 0x4a8 nv
    s_load_b64 s[8:9], s[36:37], 0x1d8 nv
    s_ashr_i32 s45, s44, 31
    s_lshl_b32 s6, s44, 2
    s_lshl_b64 s[18:19], s[44:45], 2
    v_mov_b32_e32 v2, s6
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[14:15], s[14:15], s[18:19]
    global_load_b32 v7, v2, s[8:9] offset:12 scale_offset
    global_load_b32 v3, v195, s[14:15]
    s_clause 0x1
    global_load_b32 v4, v2, s[8:9] offset:4 scale_offset
    global_load_b32 v6, v2, s[8:9] scale_offset

// ==== attention: window KV rows ====
    s_wait_loadcnt 0x2
    v_med3_i32 v3, v3, 0, 0x200
    s_wait_loadcnt 0x1
    v_add_nc_u32_e32 v2, v3, v4
    v_mad_u32 v4, s49, 40, v38
    v_add_nc_u32_e32 v5, -1, v2
    v_min_i32_e32 v8, v4, v5
    v_min_i32_e32 v4, 0x1ff, v8
    v_cmp_lt_i32_e32 vcc_lo, v8, v3
    v_lshl_add_u32 v4, s44, 9, v4
    v_ashrrev_i32_e32 v5, 31, v4
    v_lshl_add_u64 v[4:5], v[4:5], 4, s[12:13]
    global_load_b32 v4, v[4:5], off offset:8
    s_wait_loadcnt 0x1
    v_sub_nc_u32_e32 v5, v6, v3
    v_add_nc_u32_e32 v5, v5, v8
    v_mul_hi_i32 v6, 0xf6603d99, v5
    v_add_nc_u32_e32 v6, v6, v5
    v_lshrrev_b32_e32 v9, 31, v6
    v_ashrrev_i32_e32 v6, 7, v6
    v_add_nc_u32_e32 v6, v6, v9
    v_mul_lo_u32 v6, 0x85, v6
    v_sub_nc_u32_e32 v5, v5, v6
    v_lshlrev_b32_e32 v6, 2, v38
    v_add3_u32 v5, v7, s10, v5
    v_lshl_or_b32 v5, v5, 1, 1
    s_wait_loadcnt 0x0
    v_lshlrev_b32_e32 v4, 1, v4
    v_cndmask_b32_e32 v3, v5, v4, vcc_lo
    v_cmp_lt_i32_e32 vcc_lo, 0, v2
    v_add3_u32 v4, 0, v6, 0x12100
    v_cndmask_b32_e32 v3, 1, v3, vcc_lo
    v_cmp_eq_u32_e32 vcc_lo, 0, v38
    ds_store_b32 v4, v3
    s_and_b32 exec_lo, exec_lo, vcc_lo
    ds_store_b32 v244, v2
.L_03d60:
    s_or_b32 exec_lo, exec_lo, s5
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_lshlrev_b32_e32 v39, 2, v31
    v_lshlrev_b32_e32 v194, 3, v197
    v_lshrrev_b32_e32 v34, 3, v197
    v_and_b32_e32 v8, 28, v196
    v_mov_b32_e32 v9, v195
    v_or_b32_e32 v2, 0x12100, v39
    v_or_b32_e32 v4, 64, v2
    v_or_b32_e32 v5, 0x60, v2
    v_or_b32_e32 v3, 32, v2
    s_barrier_wait 1
    ds_load_b32 v6, v2
    v_or_b32_e32 v2, 0x80, v2
    ds_load_b32 v11, v4
    ds_load_b32 v12, v5
    ds_load_b32 v52, v2
    ds_load_b32 v7, v3
    s_load_b256 s[24:31], s[84:85], 0x5f8 nv
    v_lshlrev_b32_e32 v2, 4, v197
    v_mov_b32_e32 v3, v195
    v_mov_b32_e32 v5, v195
    v_lshlrev_b32_e32 v4, 2, v34
    s_wait_dscnt 0x4
    v_ashrrev_i32_e32 v10, 1, v6
    v_and_b32_e32 v30, 1, v6
    s_wait_dscnt 0x3
    v_ashrrev_i32_e32 v18, 1, v11
    v_and_b32_e32 v57, 1, v11
    s_wait_dscnt 0x2
    v_ashrrev_i32_e32 v20, 1, v12
    v_ashrrev_i32_e32 v11, 31, v10
    s_wait_dscnt 0x0
    v_ashrrev_i32_e32 v14, 1, v7
    v_ashrrev_i32_e32 v19, 31, v18
    v_and_b32_e32 v56, 1, v7
    v_ashrrev_i32_e32 v21, 31, v20
    v_lshlrev_b64_e32 v[6:7], 9, v[10:11]
    v_ashrrev_i32_e32 v15, 31, v14
    v_lshlrev_b64_e32 v[28:29], 9, v[18:19]
    v_ashrrev_i32_e32 v24, 1, v52
    v_and_b32_e32 v58, 1, v12
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[22:23], s[28:29], v[194:195]
    v_lshlrev_b64_e32 v[12:13], 8, v[10:11]
    v_lshlrev_b64_e32 v[16:17], 9, v[14:15]
    v_lshlrev_b64_e32 v[42:43], 9, v[20:21]
    v_add_nc_u64_e32 v[6:7], s[24:25], v[6:7]
    v_add_nc_u64_e32 v[28:29], s[24:25], v[28:29]
    v_ashrrev_i32_e32 v25, 31, v24
    v_lshlrev_b64_e32 v[44:45], 8, v[20:21]
    v_add_nc_u64_e32 v[46:47], v[22:23], v[12:13]
    v_add_nc_u64_e32 v[12:13], s[24:25], v[16:17]
    v_add_nc_u64_e32 v[42:43], s[24:25], v[42:43]
    v_add_nc_u64_e32 v[16:17], v[6:7], v[2:3]
    v_add_nc_u64_e32 v[6:7], v[28:29], v[2:3]
    v_lshlrev_b64_e32 v[28:29], 9, v[24:25]
    v_lshlrev_b64_e32 v[26:27], 8, v[14:15]
    v_lshlrev_b64_e32 v[40:41], 8, v[18:19]
    v_add_nc_u64_e32 v[48:49], s[26:27], v[4:5]
    v_lshlrev_b64_e32 v[4:5], 5, v[10:11]
    v_add_nc_u64_e32 v[50:51], s[30:31], v[8:9]
    v_add_nc_u64_e32 v[8:9], v[42:43], v[2:3]
    v_add_nc_u64_e32 v[42:43], v[22:23], v[44:45]
    v_add_nc_u64_e32 v[28:29], s[24:25], v[28:29]
    v_lshlrev_b64_e32 v[44:45], 8, v[24:25]
    v_add_nc_u64_e32 v[26:27], v[22:23], v[26:27]
    v_add_nc_u64_e32 v[40:41], v[22:23], v[40:41]
    v_and_b32_e32 v59, 1, v52
    v_add_nc_u64_e32 v[52:53], v[50:51], v[4:5]
    v_add_nc_u64_e32 v[4:5], v[28:29], v[2:3]
    v_add_nc_u64_e32 v[28:29], v[22:23], v[44:45]
    v_lshlrev_b64_e32 v[22:23], 5, v[14:15]
    v_cmp_eq_u32_e64 s9, 1, v30
    v_lshl_add_u64 v[10:11], v[10:11], 4, v[48:49]
    v_add_nc_u64_e32 v[12:13], v[12:13], v[2:3]
    v_cmp_eq_u32_e32 vcc_lo, 0, v56
    v_lshlrev_b64_e32 v[54:55], 5, v[18:19]
    v_add_nc_u64_e32 v[22:23], v[50:51], v[22:23]
    v_cndmask_b32_e64 v45, v47, v17, s9
    v_cndmask_b32_e64 v44, v46, v16, s9
    v_lshl_add_u64 v[14:15], v[14:15], 4, v[48:49]
    v_cndmask_b32_e64 v11, v53, v11, s9
    v_cndmask_b32_e64 v10, v52, v10, s9
    v_cndmask_b32_e32 v53, v13, v27, vcc_lo
    v_cndmask_b32_e32 v52, v12, v26, vcc_lo
    v_cmp_eq_u32_e64 s5, 0, v57
    global_load_b64 v[26:27], v[44:45], off
    global_load_b32 v46, v[10:11], off
    v_cndmask_b32_e32 v11, v15, v23, vcc_lo
    v_cndmask_b32_e32 v10, v14, v22, vcc_lo
    v_add_nc_u64_e32 v[14:15], v[50:51], v[54:55]
    v_lshl_add_u64 v[18:19], v[18:19], 4, v[48:49]
    global_load_b64 v[22:23], v[52:53], off
    v_lshlrev_b64_e32 v[52:53], 5, v[20:21]
    v_cndmask_b32_e64 v41, v7, v41, s5
    v_cndmask_b32_e64 v40, v6, v40, s5
    global_load_b32 v45, v[10:11], off
    v_cndmask_b32_e64 v11, v19, v15, s5
    v_cndmask_b32_e64 v10, v18, v14, s5
    v_lshlrev_b64_e32 v[14:15], 5, v[24:25]
    v_cmp_eq_u32_e64 s6, 0, v58
    global_load_b64 v[18:19], v[40:41], off
    v_add_nc_u64_e32 v[40:41], v[50:51], v[52:53]
    v_lshl_add_u64 v[20:21], v[20:21], 4, v[48:49]
    v_cmp_eq_u32_e64 s8, 0, v59
    v_add_nc_u64_e32 v[14:15], v[50:51], v[14:15]
    v_lshl_add_u64 v[24:25], v[24:25], 4, v[48:49]
    v_cndmask_b32_e64 v43, v9, v43, s6
    v_cndmask_b32_e64 v42, v8, v42, s6
    v_cndmask_b32_e64 v21, v21, v41, s6
    v_cndmask_b32_e64 v20, v20, v40, s6
    v_cndmask_b32_e64 v29, v5, v29, s8
    v_cndmask_b32_e64 v28, v4, v28, s8
    v_cndmask_b32_e64 v25, v25, v15, s8
    v_cndmask_b32_e64 v24, v24, v14, s8
    global_load_b32 v44, v[10:11], off
    global_load_b64 v[14:15], v[42:43], off
    global_load_b32 v41, v[20:21], off
    global_load_b64 v[10:11], v[28:29], off
    global_load_b32 v40, v[24:25], off
    v_cmp_eq_u32_e64 s8, 1, v56
    v_mov_b32_e32 v24, 0
    v_cmp_eq_u32_e64 s6, 1, v57
    v_cmp_eq_u32_e64 s5, 1, v58
    v_mov_b32_e32 v28, 0
    v_mov_b32_e32 v29, 0
    v_cmp_eq_u32_e32 vcc_lo, 1, v59
    s_and_saveexec_b32 s10, s9
    s_cbranch_execz .L_0405c
    global_load_b64 v[28:29], v[16:17], off offset:8
.L_0405c:
    s_or_b32 exec_lo, exec_lo, s10
    v_mov_b32_e32 v25, 0
    s_and_saveexec_b32 s9, s8
    s_cbranch_execz .L_04078
    global_load_b64 v[24:25], v[12:13], off offset:8
.L_04078:
    s_or_b32 exec_lo, exec_lo, s9
    v_mov_b32_e32 v16, 0
    v_mov_b32_e32 v20, 0
    v_mov_b32_e32 v21, 0
    s_and_saveexec_b32 s9, s6
    s_cbranch_execz .L_0409c
    global_load_b64 v[20:21], v[6:7], off offset:8
.L_0409c:
    s_or_b32 exec_lo, exec_lo, s9
    v_mov_b32_e32 v17, 0
    s_and_saveexec_b32 s9, s5
    s_cbranch_execz .L_040b8
    global_load_b64 v[16:17], v[8:9], off offset:8
.L_040b8:
    s_or_b32 exec_lo, exec_lo, s9
    v_mov_b32_e32 v12, 0
    v_mov_b32_e32 v13, 0
    s_and_saveexec_b32 s9, vcc_lo
    s_cbranch_execz .L_040d8
    global_load_b64 v[12:13], v[4:5], off offset:8
.L_040d8:
    s_or_b32 exec_lo, exec_lo, s9
    v_lshrrev_b32_e32 v3, 6, v38
    v_and_b32_e32 v7, 0x1f8, v102
    s_mov_b32 s40, s41
    s_mov_b32 s42, s41
    s_mov_b32 s43, s41
    v_mul_u32_u24_e32 v4, 0x208, v3
    v_mov_b64_e32 v[50:51], s[42:43]
    v_mov_b64_e32 v[48:49], s[40:41]
    v_add_lshl_u32 v6, v4, v7, 1
    v_add_nc_u32_e32 v4, 0, v6
    ds_store_b128 v4, v[48:51] offset:41600
    ds_store_b128 v4, v[48:51] offset:45760
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    s_and_saveexec_b32 s14, s7
    s_cbranch_execz .L_04344
    v_add_nc_u64_e32 v[4:5], s[46:47], v[194:195]
    s_clause 0x7
    global_load_b64 v[8:9], v[4:5], off scope:SCOPE_SYS
    global_load_b64 v[42:43], v[4:5], off offset:256 scope:SCOPE_SYS
    global_load_b64 v[48:49], v[4:5], off offset:512 scope:SCOPE_SYS
    global_load_b64 v[50:51], v[4:5], off offset:768 scope:SCOPE_SYS
    global_load_b64 v[52:53], v[4:5], off offset:1024 scope:SCOPE_SYS
    global_load_b64 v[54:55], v[4:5], off offset:1280 scope:SCOPE_SYS
    global_load_b64 v[56:57], v[4:5], off offset:1536 scope:SCOPE_SYS
    global_load_b64 v[58:59], v[4:5], off offset:1792 scope:SCOPE_SYS
    s_wait_loadcnt 0x7
    v_cmp_ne_u32_e64 s7, s16, v9
    s_wait_loadcnt 0x6
    v_cmp_ne_u32_e64 s9, s16, v43
    s_wait_loadcnt 0x5
    v_cmp_ne_u32_e64 s10, s16, v49
    s_wait_loadcnt 0x4
    v_cmp_ne_u32_e64 s11, s16, v51
    s_or_b32 s9, s7, s9
    s_wait_loadcnt 0x3
    v_cmp_ne_u32_e64 s7, s16, v53
    s_or_b32 s10, s9, s10
    s_wait_loadcnt 0x2
    v_cmp_ne_u32_e64 s9, s16, v55
    s_or_b32 s11, s10, s11
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e64 s10, s16, v57
    s_or_b32 s11, s11, s7
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e64 s7, s16, v59
    s_or_b32 s9, s11, s9
    s_or_b32 s9, s9, s10
    s_or_b32 s7, s9, s7
    s_and_b32 exec_lo, exec_lo, s7
    s_cbranch_execz .L_04344
    s_mov_b64 s[12:13], 0
    s_mov_b32 s15, 0
.L_0423c:
    s_sleep 1
    s_clause 0x7
    global_load_b64 v[8:9], v[4:5], off scope:SCOPE_SYS
    global_load_b64 v[42:43], v[4:5], off offset:256 scope:SCOPE_SYS
    global_load_b64 v[48:49], v[4:5], off offset:512 scope:SCOPE_SYS
    global_load_b64 v[50:51], v[4:5], off offset:768 scope:SCOPE_SYS
    global_load_b64 v[52:53], v[4:5], off offset:1024 scope:SCOPE_SYS
    global_load_b64 v[54:55], v[4:5], off offset:1280 scope:SCOPE_SYS
    global_load_b64 v[56:57], v[4:5], off offset:1536 scope:SCOPE_SYS
    global_load_b64 v[58:59], v[4:5], off offset:1792 scope:SCOPE_SYS
    v_cmp_lt_u64_e64 s18, 0x8f0d17e, s[12:13]
    s_add_nc_u64 s[12:13], s[12:13], 1
    s_wait_loadcnt 0x7
    v_cmp_eq_u32_e64 s7, s16, v9
    s_wait_loadcnt 0x6
    v_cmp_eq_u32_e64 s9, s16, v43
    s_wait_loadcnt 0x5
    v_cmp_eq_u32_e64 s10, s16, v49
    s_wait_loadcnt 0x4
    v_cmp_eq_u32_e64 s11, s16, v51
    s_and_b32 s9, s7, s9
    s_wait_loadcnt 0x3
    v_cmp_eq_u32_e64 s7, s16, v53
    s_and_b32 s10, s9, s10
    s_wait_loadcnt 0x2
    v_cmp_eq_u32_e64 s9, s16, v55
    s_and_b32 s11, s10, s11
    s_wait_loadcnt 0x1
    v_cmp_eq_u32_e64 s10, s16, v57
    s_and_b32 s11, s11, s7
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e64 s7, s16, v59
    s_and_b32 s9, s11, s9
    s_and_b32 s9, s9, s10
    s_and_b32 s7, s9, s7
    s_or_b32 s7, s7, s18
    s_and_b32 s7, exec_lo, s7
    s_or_b32 s15, s7, s15
    s_and_not1_b32 exec_lo, exec_lo, s15
    s_cbranch_execnz .L_0423c
.L_04344:
    s_or_b32 exec_lo, exec_lo, s14
    s_wait_storecnt 0x0
    s_wait_loadcnt_dscnt 0x0
    s_barrier_signal 2
    v_lshl_or_b32 v4, s44, 13, v7
    v_add3_u32 v47, 0xc300, 0, v6
    v_cmp_eq_u32_e64 s7, 1, v30
    v_lshl_or_b32 v4, v3, 9, v4
    v_add_nc_u32_e32 v3, 0x1040, v47
    v_add_nc_u32_e32 v48, 0x2080, v47
    v_add_nc_u32_e32 v49, 0x30c0, v47
    v_or_b32_e32 v6, 0x800, v4
    v_or_b32_e32 v8, 0x1000, v4
    v_or_b32_e32 v42, 0x1800, v4
    v_ashrrev_i32_e32 v5, 31, v4
    s_barrier_wait 1
    s_load_b64 s[10:11], s[36:37], 0x340 nv
    v_ashrrev_i32_e32 v7, 31, v6
    v_ashrrev_i32_e32 v9, 31, v8
    v_ashrrev_i32_e32 v43, 31, v42
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[4:5], v[4:5], 1, s[10:11]

// ==== attention: query rows (C) (2/2) ====
    v_lshl_add_u64 v[6:7], v[6:7], 1, s[10:11]
    v_lshl_add_u64 v[8:9], v[8:9], 1, s[10:11]
    v_lshl_add_u64 v[42:43], v[42:43], 1, s[10:11]
    global_load_async_to_lds_b128 v47, v[4:5], off
    global_load_async_to_lds_b128 v3, v[6:7], off
    global_load_async_to_lds_b128 v48, v[8:9], off
    global_load_async_to_lds_b128 v49, v[42:43], off
    v_mad_u32_u24 v43, 0x208, v31, v2
    v_and_b32_e32 v42, 24, v210
    v_lshlrev_b32_e32 v2, 1, v43
    v_add_nc_u32_e32 v47, 0, v2
    s_and_saveexec_b32 s9, s7
    s_xor_b32 s9, exec_lo, s9
    s_cbranch_execz .L_044d8
    v_ashrrev_i32_e32 v2, v42, v46
    v_and_b32_e32 v30, 0xff, v2
    v_lshlrev_b32_e32 v2, 23, v30
    v_cmp_ne_u32_e64 s7, 0xff, v30
    v_cndmask_b32_e64 v46, 0x7fc00000, v2, s7
    v_cmp_ne_u32_e64 s7, 0, v30
    v_cvt_scale_pk8_f32_fp8 v[2:9], v[26:27], 0x7f7f7f7f
    v_cndmask_b32_e64 v30, 0x400000, v46, s7
    v_mul_f32_e32 v2, v30, v2
    v_pk_mul_f32 v[4:5], v[30:31], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[30:31], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[30:31], v[8:9] op_sel_hi:[0,1]
    v_mul_f32_e32 v3, v30, v3
    v_cvt_pk_bf16_f32 v49, v4, v5
    v_cvt_pk_bf16_f32 v50, v6, v7
    v_cvt_pk_bf16_f32 v51, v8, v9
    v_cvt_pk_bf16_f32 v48, v2, v3
    v_cvt_scale_pk8_f32_fp8 v[2:9], v[28:29], 0x7f7f7f7f
    ds_store_b128 v47, v[48:51]
.L_044d8:
    s_or_saveexec_b32 s9, s9
    v_and_b32_e32 v28, 24, v102
    s_xor_b32 exec_lo, exec_lo, s9
    s_cbranch_execz .L_045ac
    v_ashrrev_i32_e32 v2, v28, v46
    v_and_b32_e32 v3, 7, v2
    v_and_b32_e32 v4, 0x80, v2
    v_bfe_u32 v29, v2, 3, 4
    v_cvt_f32_ubyte0_e32 v2, v3
    v_lshlrev_b32_e32 v5, 24, v4
    v_lshlrev_b32_e32 v6, 23, v29
    v_lshlrev_b32_e32 v3, 20, v3
    v_cmp_eq_u32_e64 s7, 0, v4
    v_mul_f32_e32 v2, 0x3b000000, v2
    v_or3_b32 v3, v6, v5, v3
    v_sub_f32_e32 v5, 0, v2
    v_add_nc_u32_e32 v30, 0x3c000000, v3
    v_cndmask_b32_e64 v46, v5, v2, s7
    v_cmp_eq_u32_e64 s7, 0, v29
    v_cvt_scale_pk8_f32_fp4 v[2:9], v26, 0x7f7f7f7f
    v_cndmask_b32_e64 v30, v30, v46, s7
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
    ds_store_b128 v47, v[48:51]
.L_045ac:
    s_or_b32 exec_lo, exec_lo, s9
    v_mul_f32_e32 v2, v30, v2
    v_pk_mul_f32 v[4:5], v[30:31], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[30:31], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[30:31], v[8:9] op_sel_hi:[0,1]
    v_mul_f32_e32 v26, v30, v3
    v_lshl_add_u32 v27, v43, 1, 0x2080
    v_cvt_pk_bf16_f32 v3, v4, v5
    v_cvt_pk_bf16_f32 v4, v6, v7
    v_cvt_pk_bf16_f32 v5, v8, v9
    v_cvt_pk_bf16_f32 v2, v2, v26
    v_add_nc_u32_e32 v27, 0, v27
    ds_store_b128 v47, v[2:5] offset:16
    s_and_saveexec_b32 s7, s8
    s_xor_b32 s8, exec_lo, s7
    s_cbranch_execz .L_046b0
    v_ashrrev_i32_e32 v2, v42, v45
    v_and_b32_e32 v26, 0xff, v2
    v_lshlrev_b32_e32 v2, 23, v26
    v_cmp_ne_u32_e64 s7, 0xff, v26
    v_cndmask_b32_e64 v29, 0x7fc00000, v2, s7
    v_cmp_ne_u32_e64 s7, 0, v26
    v_cvt_scale_pk8_f32_fp8 v[2:9], v[22:23], 0x7f7f7f7f
    v_cndmask_b32_e64 v26, 0x400000, v29, s7
    v_mul_f32_e32 v2, v26, v2
    v_pk_mul_f32 v[4:5], v[26:27], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[26:27], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[26:27], v[8:9] op_sel_hi:[0,1]
    v_mul_f32_e32 v3, v26, v3
    v_cvt_pk_bf16_f32 v47, v4, v5
    v_cvt_pk_bf16_f32 v48, v6, v7
    v_cvt_pk_bf16_f32 v49, v8, v9
    v_cvt_pk_bf16_f32 v46, v2, v3
    v_cvt_scale_pk8_f32_fp8 v[2:9], v[24:25], 0x7f7f7f7f
    ds_store_b128 v27, v[46:49]
.L_046b0:
    s_and_not1_saveexec_b32 s8, s8
    s_cbranch_execz .L_0477c
    v_ashrrev_i32_e32 v2, v28, v45
    v_and_b32_e32 v3, 7, v2
    v_and_b32_e32 v4, 0x80, v2
    v_bfe_u32 v24, v2, 3, 4
    v_cvt_f32_ubyte0_e32 v2, v3
    v_lshlrev_b32_e32 v5, 24, v4
    v_lshlrev_b32_e32 v6, 23, v24
    v_lshlrev_b32_e32 v3, 20, v3
    v_cmp_eq_u32_e64 s7, 0, v4
    v_mul_f32_e32 v2, 0x3b000000, v2
    v_or3_b32 v3, v6, v5, v3
    v_sub_f32_e32 v5, 0, v2
    v_add_nc_u32_e32 v25, 0x3c000000, v3
    v_cndmask_b32_e64 v26, v5, v2, s7
    v_cmp_eq_u32_e64 s7, 0, v24
    v_cvt_scale_pk8_f32_fp4 v[2:9], v22, 0x7f7f7f7f
    v_cndmask_b32_e64 v26, v25, v26, s7
    v_mul_f32_e32 v2, v26, v2
    v_pk_mul_f32 v[4:5], v[26:27], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[26:27], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[26:27], v[8:9] op_sel_hi:[0,1]
    v_mul_f32_e32 v3, v26, v3
    v_cvt_pk_bf16_f32 v47, v4, v5
    v_cvt_pk_bf16_f32 v48, v6, v7
    v_cvt_pk_bf16_f32 v49, v8, v9
    v_cvt_pk_bf16_f32 v46, v2, v3
    v_cvt_scale_pk8_f32_fp4 v[2:9], v23, 0x7f7f7f7f
    ds_store_b128 v27, v[46:49]
.L_0477c:
    s_or_b32 exec_lo, exec_lo, s8
    v_mul_f32_e32 v2, v26, v2
    v_pk_mul_f32 v[4:5], v[26:27], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[26:27], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[26:27], v[8:9] op_sel_hi:[0,1]
    v_mul_f32_e32 v22, v26, v3
    v_lshl_add_u32 v23, v43, 1, 0x4100
    v_cvt_pk_bf16_f32 v3, v4, v5
    v_cvt_pk_bf16_f32 v4, v6, v7
    v_cvt_pk_bf16_f32 v5, v8, v9
    v_cvt_pk_bf16_f32 v2, v2, v22
    v_add_nc_u32_e32 v23, 0, v23
    ds_store_b128 v27, v[2:5] offset:16
    s_and_saveexec_b32 s7, s6
    s_xor_b32 s7, exec_lo, s7
    s_cbranch_execz .L_04880
    v_ashrrev_i32_e32 v2, v42, v44
    v_and_b32_e32 v22, 0xff, v2
    v_lshlrev_b32_e32 v2, 23, v22
    v_cmp_ne_u32_e64 s6, 0xff, v22
    v_cndmask_b32_e64 v24, 0x7fc00000, v2, s6
    v_cmp_ne_u32_e64 s6, 0, v22
    v_cvt_scale_pk8_f32_fp8 v[2:9], v[18:19], 0x7f7f7f7f
    v_cndmask_b32_e64 v22, 0x400000, v24, s6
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
.L_04880:
    s_and_not1_saveexec_b32 s7, s7
    s_cbranch_execz .L_0494c
    v_ashrrev_i32_e32 v2, v28, v44
    v_and_b32_e32 v3, 7, v2
    v_and_b32_e32 v4, 0x80, v2
    v_bfe_u32 v20, v2, 3, 4
    v_cvt_f32_ubyte0_e32 v2, v3
    v_lshlrev_b32_e32 v5, 24, v4
    v_lshlrev_b32_e32 v6, 23, v20
    v_lshlrev_b32_e32 v3, 20, v3
    v_cmp_eq_u32_e64 s6, 0, v4
    v_mul_f32_e32 v2, 0x3b000000, v2
    v_or3_b32 v3, v6, v5, v3
    v_sub_f32_e32 v5, 0, v2
    v_add_nc_u32_e32 v21, 0x3c000000, v3
    v_cndmask_b32_e64 v22, v5, v2, s6
    v_cmp_eq_u32_e64 s6, 0, v20
    v_cvt_scale_pk8_f32_fp4 v[2:9], v18, 0x7f7f7f7f
    v_cndmask_b32_e64 v22, v21, v22, s6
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
.L_0494c:
    s_or_b32 exec_lo, exec_lo, s7
    v_mul_f32_e32 v2, v22, v2
    v_pk_mul_f32 v[4:5], v[22:23], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[22:23], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[22:23], v[8:9] op_sel_hi:[0,1]
    v_mul_f32_e32 v18, v22, v3
    v_lshl_add_u32 v19, v43, 1, 0x6180
    v_cvt_pk_bf16_f32 v3, v4, v5
    v_cvt_pk_bf16_f32 v4, v6, v7
    v_cvt_pk_bf16_f32 v5, v8, v9
    v_cvt_pk_bf16_f32 v2, v2, v18
    v_add_nc_u32_e32 v19, 0, v19
    ds_store_b128 v23, v[2:5] offset:16
    s_and_saveexec_b32 s6, s5
    s_xor_b32 s6, exec_lo, s6
    s_cbranch_execz .L_04a50
    v_ashrrev_i32_e32 v2, v42, v41
    v_and_b32_e32 v18, 0xff, v2
    v_lshlrev_b32_e32 v2, 23, v18
    v_cmp_ne_u32_e64 s5, 0xff, v18
    v_cndmask_b32_e64 v20, 0x7fc00000, v2, s5
    v_cmp_ne_u32_e64 s5, 0, v18
    v_cvt_scale_pk8_f32_fp8 v[2:9], v[14:15], 0x7f7f7f7f
    v_cndmask_b32_e64 v18, 0x400000, v20, s5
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
.L_04a50:
    s_and_not1_saveexec_b32 s6, s6
    s_cbranch_execz .L_04b1c
    v_ashrrev_i32_e32 v2, v28, v41
    v_and_b32_e32 v3, 7, v2
    v_and_b32_e32 v4, 0x80, v2
    v_bfe_u32 v16, v2, 3, 4
    v_cvt_f32_ubyte0_e32 v2, v3
    v_lshlrev_b32_e32 v5, 24, v4
    v_lshlrev_b32_e32 v6, 23, v16
    v_lshlrev_b32_e32 v3, 20, v3
    v_cmp_eq_u32_e64 s5, 0, v4
    v_mul_f32_e32 v2, 0x3b000000, v2
    v_or3_b32 v3, v6, v5, v3
    v_sub_f32_e32 v5, 0, v2
    v_add_nc_u32_e32 v17, 0x3c000000, v3
    v_cndmask_b32_e64 v18, v5, v2, s5
    v_cmp_eq_u32_e64 s5, 0, v16
    v_cvt_scale_pk8_f32_fp4 v[2:9], v14, 0x7f7f7f7f
    v_cndmask_b32_e64 v18, v17, v18, s5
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
.L_04b1c:
    s_or_b32 exec_lo, exec_lo, s6
    v_mul_f32_e32 v2, v18, v2
    v_pk_mul_f32 v[4:5], v[18:19], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[18:19], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[18:19], v[8:9] op_sel_hi:[0,1]
    v_mul_f32_e32 v14, v18, v3
    v_lshl_add_u32 v15, v43, 1, 0x8200
    v_cvt_pk_bf16_f32 v3, v4, v5
    v_cvt_pk_bf16_f32 v4, v6, v7
    v_cvt_pk_bf16_f32 v5, v8, v9
    v_cvt_pk_bf16_f32 v2, v2, v14
    v_add_nc_u32_e32 v15, 0, v15
    ds_store_b128 v19, v[2:5] offset:16
    s_and_saveexec_b32 s5, vcc_lo
    s_xor_b32 s5, exec_lo, s5
    s_cbranch_execz .L_04c10
    v_ashrrev_i32_e32 v2, v42, v40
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
.L_04c10:
    s_and_not1_saveexec_b32 s5, s5
    s_cbranch_execz .L_04ccc
    v_ashrrev_i32_e32 v2, v28, v40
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
.L_04ccc:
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
    v_cmpx_gt_u32_e32 0x60, v38
    s_cbranch_execz .L_050a4
    v_lshl_or_b32 v26, v31, 4, v212
    v_mad_u32_u24 v2, 0x208, v212, v206
    v_mad_u32_u24 v3, 0x208, v26, v206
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
    v_mul_u32_u24_e32 v27, 0x180, v227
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
.L_050a4:
    s_or_b32 exec_lo, exec_lo, s5
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_mul_u32_u24_e32 v2, 48, v37
    v_lshlrev_b32_e32 v6, 3, v215
    v_cmp_gt_u32_e64 s12, 5, v212
    v_add_lshl_u32 v2, v2, v6, 2
    v_mad_u32 v11, s49, 40, v6
    v_add3_u32 v7, 0, v2, 0x10400
    v_or_b32_e32 v12, 1, v11
    s_barrier_wait 1
    ds_load_b32 v10, v244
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
    v_lshlrev_b32_e32 v7, 6, v227
    v_maximum3_f32 v6, v11, v4, v5
    v_cndmask_b32_e64 v11, 0xf149f2ca, v8, s10
    v_cndmask_b32_e64 v9, 0xf149f2ca, v9, s11
    v_lshlrev_b32_e32 v8, 2, v206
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
    s_cbranch_execz .L_05370
    v_lshl_or_b32 v13, v212, 4, 0x11000
    v_mov_b16_e32 v5.h, v9.l
    v_mov_b16_e32 v4.h, v10.l
    v_mov_b16_e32 v3.h, v11.l
    v_mov_b16_e32 v2.h, v12.l
    v_mad_u32_u24 v13, 0x90, v37, v13
    ds_store_b128 v13, v[2:5]
.L_05370:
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
    v_cmpx_eq_u32_e32 0, v212
    s_cbranch_execz .L_054a4
    s_wait_dscnt 0x4
    v_add_f32_e32 v7, 0, v7
    s_load_b64 s[6:7], s[36:37], 0x350 nv
    s_mov_b32 s40, s41
    s_mov_b32 s42, s41
    s_mov_b32 s43, s41
    s_wait_dscnt 0x3
    v_add_f32_e32 v5, v7, v5
    v_mad_u32_u24 v7, 0x90, v37, 0
    s_lshl_b32 s8, s82, 5
    v_mov_b64_e32 v[8:9], s[40:41]
    v_mov_b64_e32 v[10:11], s[42:43]
    s_wait_dscnt 0x2
    v_add_f32_e32 v4, v5, v4
    v_add_nc_u32_e32 v5, 0x11050, v7
    v_lshl_or_b32 v12, v37, 1, s8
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
.L_054a4:
    s_or_b32 exec_lo, exec_lo, s5
    v_and_b32_e32 v18, 7, v196
    s_wait_dscnt 0x1
    v_and_b32_e32 v3, 8, v196
    s_wait_dscnt 0x0
    v_mul_u32_u24_e32 v2, 0x48, v212
    v_lshlrev_b32_e32 v19, 6, v31
    s_wait_dscnt 0x0
    v_or_b32_e32 v4, v101, v18
    s_barrier_signal 2
    v_add_lshl_u32 v2, v101, v2, 1
    v_or_b32_e32 v24, 16, v19
    v_mad_u32_u24 v30, 0x208, v4, v3
    v_add3_u32 v6, 0, v2, 0x11000
    v_add_nc_u32_e32 v72, 0x2080, v30
    v_add_nc_u32_e32 v73, 0x4100, v30
    v_add_nc_u32_e32 v2, v30, v19
    v_add_nc_u32_e32 v25, v30, v24
    v_add_nc_u32_e32 v26, v72, v19
    v_add_nc_u32_e32 v19, v73, v19
    v_add_nc_u32_e32 v27, v72, v24
    v_add_nc_u32_e32 v24, v73, v24
    v_lshl_add_u32 v28, v25, 1, 0
    v_lshl_add_u32 v26, v26, 1, 0
    v_lshl_add_u32 v19, v19, 1, 0
    v_lshl_add_u32 v29, v27, 1, 0
    s_barrier_wait 1
    v_lshl_add_u32 v20, v2, 1, 0
    v_lshl_add_u32 v44, v24, 1, 0
    ds_load_tr16_b128 v[24:27], v26
    ds_load_tr16_b128 v[40:43], v19
    ds_load_tr16_b128 v[48:51], v28
    ds_load_tr16_b128 v[52:55], v29
    ds_load_tr16_b128 v[56:59], v44
    ds_load_b128 v[10:13], v6
    ds_load_b128 v[14:17], v6 offset:32
    ds_load_b128 v[2:5], v6 offset:64
    ds_load_b128 v[6:9], v6 offset:96
    ds_load_tr16_b128 v[20:23], v20
    v_lshlrev_b32_e32 v19, 12, v31
    v_lshlrev_b32_e32 v74, 10, v227
    s_lshl_b32 s5, s44, 15
    s_wait_dscnt 0x0
    v_wmma_f32_16x16x32_bf16 v[62:69], v[10:17], v[20:27], 0
    s_load_b128 s[8:11], s[36:37], 0x348 nv
    v_mov_b32_e32 v44, v195
    v_or3_b32 v19, s5, v19, v74
    s_lshl_b32 s5, s44, 4
    v_mov_b32_e32 v45, v195
    v_mov_b32_e32 v46, v195
    v_add_nc_u32_e32 v19, s50, v19
    v_lshl_or_b32 v20, v39, 4, 32
    v_mov_b32_e32 v47, v195
    v_wmma_f32_16x16x32_bf16 v[62:69], v[2:9], v[40:47], v[62:69]
    v_add_nc_u32_e32 v75, 0x200, v19
    v_add_nc_u32_e32 v21, v30, v20
    v_add_nc_u32_e32 v23, v72, v20
    v_add_nc_u32_e32 v24, v73, v20
    v_or_b32_e32 v20, v19, v212
    v_or_b32_e32 v22, v75, v212
    v_lshl_add_u32 v25, v21, 1, 0
    v_lshl_add_u32 v26, v23, 1, 0
    v_or_b32_e32 v39, 3, v39
    v_lshlrev_b32_e32 v20, 2, v20
    v_lshlrev_b32_e32 v22, 2, v22
    v_cvt_pk_bf16_f32 v29, v64, v65
    v_cvt_pk_bf16_f32 v28, v62, v63
    v_cvt_pk_bf16_f32 v45, v68, v69
    v_ashrrev_i32_e32 v21, 31, v20
    v_ashrrev_i32_e32 v23, 31, v22
    v_cvt_pk_bf16_f32 v44, v66, v67
    v_lshl_add_u32 v40, v24, 1, 0
    v_or_b32_e32 v76, 16, v212
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[46:47], v[20:21], 1, s[8:9]
    v_lshl_add_u64 v[62:63], v[22:23], 1, s[8:9]
    global_store_b64 v[46:47], v[28:29], off
    global_store_b64 v[62:63], v[44:45], off
    v_lshlrev_b32_e32 v28, 4, v39
    ds_load_tr16_b128 v[20:23], v25
    ds_load_tr16_b128 v[24:27], v26
    ds_load_tr16_b128 v[40:43], v40
    v_wmma_f32_16x16x32_bf16 v[64:71], v[10:17], v[48:55], 0
    v_or_b32_e32 v29, v19, v76
    v_add_nc_u32_e32 v30, v30, v28
    v_mov_b32_e32 v60, v195
    v_mov_b32_e32 v61, v195
    v_mov_b32_e32 v62, v195
    v_mov_b32_e32 v63, v195
    v_add_nc_u32_e32 v44, v72, v28
    v_add_nc_u32_e32 v45, v73, v28
    v_lshlrev_b32_e32 v28, 2, v29
    v_or_b32_e32 v46, v75, v76
    v_lshl_add_u32 v30, v30, 1, 0
    v_lshl_add_u32 v52, v44, 1, 0
    v_wmma_f32_16x16x32_bf16 v[64:71], v[2:9], v[56:63], v[64:71]
    v_lshl_add_u32 v72, v45, 1, 0
    v_ashrrev_i32_e32 v29, 31, v28
    ds_load_tr16_b128 v[48:51], v30
    ds_load_tr16_b128 v[52:55], v52
    ds_load_tr16_b128 v[56:59], v72
    v_lshlrev_b32_e32 v44, 2, v46
    v_lshrrev_b32_e32 v30, 1, v39
    v_lshl_add_u64 v[28:29], v[28:29], 1, s[8:9]
    v_cvt_pk_bf16_f32 v47, v66, v67
    v_cvt_pk_bf16_f32 v46, v64, v65
    v_ashrrev_i32_e32 v45, 31, v44
    v_add_lshl_u32 v19, v19, v212, 2
    s_wait_dscnt 0x4
    v_wmma_f32_16x16x32_bf16 v[60:67], v[10:17], v[20:27], 0
    global_store_b64 v[28:29], v[46:47], off
    v_lshl_add_u64 v[28:29], v[44:45], 1, s[8:9]
    v_mov_b32_e32 v44, v195
    v_mov_b32_e32 v45, v195
    v_mov_b32_e32 v46, v195
    v_or_b32_e32 v23, s5, v30
    v_add_nc_u32_e32 v20, 0x2000, v19
    v_mov_b32_e32 v47, v195
    v_add_nc_u32_e32 v22, 0x2800, v19
    s_wait_dscnt 0x3
    v_wmma_f32_16x16x32_bf16 v[60:67], v[2:9], v[40:47], v[60:67]
    v_lshl_or_b32 v19, v23, 11, v74
    v_ashrrev_i32_e32 v21, 31, v20
    v_ashrrev_i32_e32 v23, 31, v22
    v_add_nc_u32_e32 v19, s50, v19
    v_lshl_add_u64 v[40:41], v[20:21], 1, s[8:9]
    v_cvt_pk_bf16_f32 v43, v62, v63
    v_lshl_add_u64 v[44:45], v[22:23], 1, s[8:9]
    s_wait_dscnt 0x1
    v_wmma_f32_16x16x32_bf16 v[20:27], v[10:17], v[48:55], 0
    v_or_b32_e32 v30, v19, v76
    v_add_nc_u32_e32 v19, v19, v76
    v_cvt_pk_bf16_f32 v42, v60, v61
    v_mov_b32_e32 v60, v195
    v_mov_b32_e32 v61, v195
    v_mov_b32_e32 v62, v195
    v_mov_b32_e32 v63, v195
    v_lshlrev_b32_e32 v10, 2, v30
    v_lshl_add_u32 v12, v19, 2, 0x800
    s_wait_dscnt 0x0
    v_wmma_f32_16x16x32_bf16 v[20:27], v[2:9], v[56:63], v[20:27]
    v_ashrrev_i32_e32 v11, 31, v10
    v_ashrrev_i32_e32 v13, 31, v12
    v_cvt_pk_bf16_f32 v71, v70, v71
    v_cvt_pk_bf16_f32 v70, v68, v69
    v_cvt_pk_bf16_f32 v15, v66, v67
    v_cvt_pk_bf16_f32 v14, v64, v65
    v_lshl_add_u64 v[2:3], v[10:11], 1, s[8:9]
    v_cvt_pk_bf16_f32 v5, v22, v23
    v_cvt_pk_bf16_f32 v4, v20, v21
    v_lshl_add_u64 v[6:7], v[12:13], 1, s[8:9]
    v_cvt_pk_bf16_f32 v9, v26, v27
    v_cvt_pk_bf16_f32 v8, v24, v25
    global_store_b64 v[28:29], v[70:71], off
    global_store_b64 v[40:41], v[42:43], off
    global_store_b64 v[44:45], v[14:15], off
    global_store_b64 v[2:3], v[4:5], off
    global_store_b64 v[6:7], v[8:9], off
    s_wait_storecnt 0x0
    s_barrier_signal 2
    v_readfirstlane_b32 s6, v240
    s_cmp_lg_u32 s6, 0
    s_barrier_wait 1
    s_cbranch_scc1 .L_058b0
    s_barrier_signal -3
.L_058b0:
    v_lshlrev_b32_e32 v2, 7, v212
    s_lshl_b32 s6, s44, 11
    s_barrier_wait 0xfffd
    s_ashr_i32 s7, s6, 31
    global_inv scope:SCOPE_SE
    v_lshl_or_b32 v2, v37, 3, v2
    s_add_nc_u64 s[6:7], s[10:11], s[6:7]
    v_lshlrev_b32_e32 v4, 3, v38
    s_add_co_i32 s5, s5, s49
    v_and_b32_e32 v5, 2, v36
    global_load_b64 v[2:3], v2, s[6:7]
    s_lshl_b32 s5, s5, 11
    v_and_b32_e32 v4, 0x600, v4
    s_cmp_gt_i32 s49, 13
    v_or3_b32 v4, v4, s5, v197
    v_lshl_or_b32 v4, v4, 2, v5
    v_ashrrev_i32_e32 v5, 31, v4
    v_lshl_add_u64 v[4:5], v[4:5], 1, s[8:9]
    s_clause 0xf
    global_load_b32 v6, v[4:5], off
    global_load_b32 v7, v[4:5], off offset:256
    global_load_b32 v8, v[4:5], off offset:512
    global_load_b32 v9, v[4:5], off offset:768
    global_load_b32 v10, v[4:5], off offset:1024
    global_load_b32 v11, v[4:5], off offset:1280
    global_load_b32 v12, v[4:5], off offset:1536
    global_load_b32 v13, v[4:5], off offset:1792
    global_load_b32 v14, v[4:5], off offset:2048
    global_load_b32 v15, v[4:5], off offset:2304
    global_load_b32 v16, v[4:5], off offset:2560
    global_load_b32 v17, v[4:5], off offset:2816
    global_load_b32 v19, v[4:5], off offset:3072
    global_load_b32 v20, v[4:5], off offset:3328
    global_load_b32 v21, v[4:5], off offset:3584
    global_load_b32 v4, v[4:5], off offset:3840
    s_wait_loadcnt 0x10
    v_maximum_f32 v5, v35, v2
    v_maximum_f32_e64_dpp v5, v5, v5 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_maximum_f32_e64_dpp v5, v5, v5 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_maximum_f32_e64_dpp v5, v5, v5 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_maximum_f32_e64_dpp v5, v5, v5 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_sub_f32_e32 v2, v2, v5
    v_sub_f32_e32 v5, v35, v5
    v_mul_f32_e32 v2, 0x3fb8aa3b, v2
    v_mul_f32_e32 v5, 0x3fb8aa3b, v5
    v_exp_f32_e32 v2, v2
    v_nop
    v_mul_f32_e32 v3, v3, v2
    v_exp_f32_e32 v5, v5
    v_readlane_b32 s6, v2, 0
    v_readlane_b32 s7, v2, 1
    v_readlane_b32 s8, v2, 2
    v_mov_b32_e32 v22, v3
    v_mov_b32_e32 v23, v3
    v_mov_b32_e32 v24, v3
    v_readlane_b32 s9, v2, 3
    v_readlane_b32 s10, v2, 4
    v_mov_b32_dpp v22, v22 row_share:0 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v23, v23 row_share:1 row_mask:0xf bank_mask:0xf
    v_mov_b32_dpp v24, v24 row_share:2 row_mask:0xf bank_mask:0xf
    v_readlane_b32 s11, v2, 5
    v_readlane_b32 s12, v2, 6
    v_add_f32_e32 v5, v5, v22
    v_mov_b32_e32 v22, v3
    v_readlane_b32 s13, v2, 7
    v_readlane_b32 s14, v2, 8
    v_readlane_b32 s15, v2, 9
    v_add_f32_e32 v5, v5, v23
    v_mov_b32_e32 v23, v3
    v_mov_b32_dpp v22, v22 row_share:3 row_mask:0xf bank_mask:0xf
    v_readlane_b32 s16, v2, 10
    v_readlane_b32 s18, v2, 11
    v_add_f32_e32 v5, v5, v24
    v_mov_b32_e32 v24, v3
    v_mov_b32_dpp v23, v23 row_share:4 row_mask:0xf bank_mask:0xf
    v_readlane_b32 s19, v2, 12
    v_readlane_b32 s24, v2, 13
    v_add_f32_e32 v5, v5, v22
    v_mov_b32_e32 v22, v3
    v_mov_b32_dpp v24, v24 row_share:5 row_mask:0xf bank_mask:0xf
    v_readlane_b32 s25, v2, 14
    v_readlane_b32 s26, v2, 15
    v_add_f32_e32 v5, v5, v23
    v_mov_b32_e32 v23, v3
    v_mov_b32_dpp v22, v22 row_share:6 row_mask:0xf bank_mask:0xf
    v_readlane_b32 s27, v2, 16
    v_readlane_b32 s28, v2, 17
    v_add_f32_e32 v5, v5, v24
    v_mov_b32_e32 v24, v3
    v_mov_b32_dpp v23, v23 row_share:7 row_mask:0xf bank_mask:0xf
    v_readlane_b32 s29, v2, 18
    v_readlane_b32 s30, v2, 19
    v_add_f32_e32 v5, v5, v22
    v_mov_b32_e32 v22, v3
    v_mov_b32_dpp v24, v24 row_share:8 row_mask:0xf bank_mask:0xf
    v_readlane_b32 s31, v2, 20
    v_readlane_b32 s40, v2, 21
    v_add_f32_e32 v5, v5, v23
    v_mov_b32_e32 v23, v3
    v_mov_b32_dpp v22, v22 row_share:9 row_mask:0xf bank_mask:0xf
    v_readlane_b32 s42, v2, 22
    v_readlane_b32 s43, v2, 23
    v_add_f32_e32 v5, v5, v24
    v_readlane_b32 s44, v2, 24
    v_readlane_b32 s45, v2, 25
    v_readlane_b32 s46, v2, 26
    v_readlane_b32 s47, v2, 27
    v_readlane_b32 s50, v2, 28
    v_readlane_b32 s51, v2, 29
    v_readlane_b32 s54, v2, 30
    v_readlane_b32 s55, v2, 31
    v_mov_b32_e32 v2, v3
    v_mov_b32_dpp v23, v23 row_share:10 row_mask:0xf bank_mask:0xf
    v_add_f32_e32 v5, v5, v22
    v_mov_b32_e32 v24, v3
    v_mov_b32_e32 v22, v3
    v_mov_b32_dpp v2, v2 row_share:11 row_mask:0xf bank_mask:0xf
    v_mov_b32_e32 v25, v3
    v_add_f32_e32 v5, v5, v23
    v_mov_b32_dpp v24, v24 row_share:12 row_mask:0xf bank_mask:0xf
    s_wait_loadcnt 0xf
    v_fma_mix_f32_bf16 v23, v6, s6, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v6, v6, s27, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_mov_b32_dpp v22, v22 row_share:13 row_mask:0xf bank_mask:0xf
    v_add_f32_e32 v2, v5, v2
    s_wait_loadcnt 0xe
    v_fma_mix_f32_bf16 v26, v7, s7, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v7, v7, s28, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_add_f32_e32 v6, 0, v6
    v_add_f32_e32 v23, 0, v23
    v_add_f32_e32 v2, v2, v24
    v_mov_b32_dpp v25, v25 row_share:14 row_mask:0xf bank_mask:0xf
    s_wait_loadcnt 0xd
    v_fma_mix_f32_bf16 v5, v8, s8, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v8, v8, s29, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_add_f32_e32 v6, v6, v7
    v_add_f32_e32 v2, v2, v22
    v_add_f32_e32 v22, v23, v26
    v_mov_b32_dpp v3, v3 row_share:15 row_mask:0xf bank_mask:0xf
    s_wait_loadcnt 0xc
    v_fma_mix_f32_bf16 v7, v9, s9, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v9, v9, s30, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_add_f32_e32 v2, v2, v25
    v_add_f32_e32 v6, v6, v8
    v_add_f32_e32 v5, v22, v5
    s_wait_loadcnt 0xb
    v_fma_mix_f32_bf16 v8, v10, s10, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v10, v10, s31, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_add_f32_e32 v2, v2, v3
    v_add_f32_e32 v6, v6, v9
    v_add_f32_e32 v5, v5, v7
    s_wait_loadcnt 0xa
    v_fma_mix_f32_bf16 v9, v11, s40, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v3, v11, s11, neg(0) op_sel_hi:[1,0,0]
    v_div_scale_f32 v7, null, v2, v2, 1.0
    v_add_f32_e32 v6, v6, v10
    v_add_f32_e32 v5, v5, v8
    s_wait_loadcnt 0x9
    v_fma_mix_f32_bf16 v11, v12, s42, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v10, v12, s12, neg(0) op_sel_hi:[1,0,0]
    v_rcp_f32_e32 v8, v7
    v_add_f32_e32 v6, v6, v9
    v_add_f32_e32 v3, v5, v3
    s_wait_loadcnt 0x8
    v_fma_mix_f32_bf16 v9, v13, s13, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v13, v13, s43, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    s_wait_loadcnt 0x7
    v_fma_mix_f32_bf16 v12, v14, s14, neg(0) op_sel_hi:[1,0,0]
    v_add_f32_e32 v5, v6, v11
    v_fma_mix_f32_bf16 v11, v14, s44, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_fma_f32 v14, -v7, v8, 1.0
    v_add_f32_e32 v3, v3, v10
    s_wait_loadcnt 0x6
    v_fma_mix_f32_bf16 v10, v15, s45, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_add_f32_e32 v5, v5, v13
    v_div_scale_f32 v13, vcc_lo, 1.0, v2, 1.0
    v_fmac_f32_e32 v8, v14, v8
    v_add_f32_e32 v3, v3, v9
    v_fma_mix_f32_bf16 v6, v15, s15, neg(0) op_sel_hi:[1,0,0]
    v_add_f32_e32 v5, v5, v11
    s_wait_loadcnt 0x5
    v_fma_mix_f32_bf16 v11, v16, s46, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_mul_f32_e32 v14, v13, v8
    v_add_f32_e32 v3, v3, v12
    v_fma_mix_f32_bf16 v9, v16, s16, neg(0) op_sel_hi:[1,0,0]
    v_add_f32_e32 v5, v5, v10
    s_wait_loadcnt 0x4
    v_fma_mix_f32_bf16 v12, v17, s47, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_fma_f32 v15, -v7, v14, v13
    v_add_f32_e32 v3, v3, v6
    v_fma_mix_f32_bf16 v10, v17, s18, neg(0) op_sel_hi:[1,0,0]
    v_add_f32_e32 v5, v5, v11
    s_wait_loadcnt 0x3
    v_fma_mix_f32_bf16 v11, v19, s50, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_fmac_f32_e32 v14, v15, v8
    v_add_f32_e32 v3, v3, v9
    v_fma_mix_f32_bf16 v6, v19, s19, neg(0) op_sel_hi:[1,0,0]
    v_add_f32_e32 v5, v5, v12
    s_wait_loadcnt 0x2
    v_fma_mix_f32_bf16 v12, v20, s51, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_fma_f32 v7, -v7, v14, v13
    v_add_f32_e32 v3, v3, v10
    v_fma_mix_f32_bf16 v9, v20, s24, neg(0) op_sel_hi:[1,0,0]
    v_add_f32_e32 v5, v5, v11
    v_div_fmas_f32 v7, v7, v8, v14
    v_add_f32_e32 v3, v3, v6
    s_wait_loadcnt 0x1
    v_fma_mix_f32_bf16 v8, v21, s54, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_add_f32_e32 v5, v5, v12
    v_fma_mix_f32_bf16 v6, v21, s25, neg(0) op_sel_hi:[1,0,0]
    v_div_fixup_f32 v2, v7, v2, 1.0
    v_add_f32_e32 v3, v3, v9
    s_wait_loadcnt 0x0
    v_fma_mix_f32_bf16 v7, v4, s26, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v4, v4, s55, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_add_f32_e32 v5, v5, v8
    v_readlane_b32 s6, v2, 16
    v_add_f32_e32 v6, v3, v6
    v_readlane_b32 s7, v2, 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v34
    v_add_f32_e32 v2, v5, v4
    v_mov_b32_e32 v3, s6
    v_fma_mixlo_bf16 v2, v2, v3, neg(0)
    v_add_f32_e32 v4, v6, v7
    v_mov_b32_e32 v5, s7
    v_lshlrev_b32_e32 v3, 16, v2
    v_fma_mixlo_bf16 v2, v4, v5, neg(0)
    v_lshlrev_b32_e32 v6, 4, v18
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
    v_and_b32_e32 v3, 0xffff0000, v33
    v_lshlrev_b32_e32 v2, 16, v33
    v_lshlrev_b32_e32 v6, 16, v32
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
    v_cmpx_gt_u32_e32 16, v197
    s_cbranch_execz .L_060d4
    v_maximum3_f32 v6, v6, v7, 0x2edbe6ff
    s_load_b64 s[8:9], s[36:37], 0x378 nv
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
    s_and_b32 s5, s35, 0xfffff4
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
    v_maximumminimum_f32 v10, v11, s61, 0x43e00000
    v_maximumminimum_f32 v11, v12, s61, 0x43e00000
    v_maximumminimum_f32 v5, v5, s61, 0x43e00000
    v_maximumminimum_f32 v4, v4, s61, 0x43e00000
    v_add_nc_u64_e32 v[2:3], v[2:3], v[8:9]
    v_cvt_pk_fp8_f32 v6.l, v11, v5
    v_cvt_pk_fp8_f32 v6.h, v10, v4 op_sel:[0,0,1]
    global_store_b64 v[2:3], v[6:7], off scope:SCOPE_SYS
.L_060d4:
    s_or_b32 exec_lo, exec_lo, s6
.L_060d8:
    s_lshl_b64 s[6:7], s[74:75], 9
    s_cmp_lt_i32 s82, 0x50
    s_add_nc_u64 s[42:43], s[6:7], s[62:63]
    s_cbranch_scc1 .L_07688
    s_add_co_i32 s5, s74, -1
    s_and_b32 s6, s48, exec_lo
    s_cselect_b32 s8, 43, s5
    s_cmp_gt_u32 s82, 0xef
    v_mov_b32_e32 v2, v0
    s_cbranch_scc1 .L_06be0
    s_mov_b32 s9, exec_lo
    v_cmpx_gt_i32_e32 0x60, v2
    s_cbranch_execz .L_06b8c
    v_ashrrev_i32_e32 v3, 31, v2
    v_cmp_gt_i32_e32 vcc_lo, 0, v2
    s_load_b64 s[6:7], s[36:37], 0x108 nv
    s_add_co_i32 s10, s82, 0xffffffb0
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
    v_subrev_co_ci_u32_e64 v116, null, 0, v5, vcc_lo
    v_cmp_eq_u32_e32 vcc_lo, 0, v3
    v_lshl_add_u32 v5, v116, 2, v3
    v_add_nc_u32_e32 v194, 0x5000, v4
    v_mad_u32 v8, 0x1400, v5, s11
    v_ashrrev_i32_e32 v5, 31, v4
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[6:7], v[194:195], 1, s[6:7]
    v_add_nc_u32_e32 v194, 0xa000, v4
    s_clause 0x2
    global_load_b128 v[112:115], v[6:7], off
    global_load_b128 v[108:111], v[6:7], off offset:16
    global_load_b128 v[104:107], v[6:7], off offset:32
    v_ashrrev_i32_e32 v9, 31, v8
    global_load_b128 v[100:103], v[6:7], off offset:48
    v_lshl_add_u64 v[6:7], v[194:195], 1, s[6:7]
    v_add_nc_u32_e32 v194, 0xf000, v4
    s_clause 0x2
    global_load_b128 v[96:99], v[6:7], off
    global_load_b128 v[92:95], v[6:7], off offset:16
    global_load_b128 v[76:79], v[6:7], off offset:32
    v_lshlrev_b64_e32 v[8:9], 1, v[8:9]
    global_load_b128 v[84:87], v[6:7], off offset:48
    v_lshl_add_u64 v[6:7], v[194:195], 1, s[6:7]
    v_add_nc_u32_e32 v194, 0x14000, v4
    v_lshl_add_u64 v[4:5], v[4:5], 1, s[6:7]
    s_clause 0x3
    global_load_b128 v[88:91], v[6:7], off
    global_load_b128 v[80:83], v[6:7], off offset:16
    global_load_b128 v[72:75], v[6:7], off offset:32
    global_load_b128 v[68:71], v[6:7], off offset:48
    v_add_nc_u64_e32 v[6:7], s[12:13], v[8:9]
    v_add_nc_u64_e32 v[8:9], s[14:15], v[8:9]
    v_lshl_add_u64 v[10:11], v[194:195], 1, s[6:7]
    global_load_b128 v[60:63], v[6:7], off
    global_load_b128 v[64:67], v[8:9], off
    global_load_b128 v[56:59], v[10:11], off
    global_load_b128 v[52:55], v[4:5], off
    global_load_b128 v[40:43], v[6:7], off offset:16
    global_load_b128 v[48:51], v[8:9], off offset:16
    global_load_b128 v[36:39], v[10:11], off offset:16
    global_load_b128 v[44:47], v[4:5], off offset:16
    global_load_b128 v[28:31], v[6:7], off offset:32
    global_load_b128 v[32:35], v[8:9], off offset:32
    global_load_b128 v[24:27], v[10:11], off offset:32
    global_load_b128 v[20:23], v[4:5], off offset:32
    global_load_b128 v[12:15], v[6:7], off offset:48
    global_load_b128 v[16:19], v[8:9], off offset:48
    global_load_b128 v[8:11], v[10:11], off offset:48
    global_load_b128 v[4:7], v[4:5], off offset:48
    s_wait_loadcnt 0x1b
    v_lshlrev_b32_e32 v119, 16, v112
    v_and_b32_e32 v121, 0xffff0000, v112
    s_wait_loadcnt 0x19
    v_lshlrev_b32_e32 v143, 16, v104
    v_and_b32_e32 v145, 0xffff0000, v104
    v_lshlrev_b32_e32 v149, 16, v106
    v_and_b32_e32 v151, 0xffff0000, v106
    v_lshlrev_b32_e32 v123, 16, v113
    s_wait_loadcnt 0x18
    v_lshlrev_b32_e32 v155, 16, v100
    s_wait_loadcnt 0x17
    v_lshlrev_b32_e32 v118, 16, v96
    v_and_b32_e32 v120, 0xffff0000, v96
    s_wait_loadcnt 0x15
    v_lshlrev_b32_e32 v142, 16, v76
    v_and_b32_e32 v144, 0xffff0000, v76
    v_lshlrev_b32_e32 v146, 16, v77
    v_and_b32_e32 v104, 0xffff0000, v77
    v_lshlrev_b32_e32 v148, 16, v78
    v_and_b32_e32 v150, 0xffff0000, v78
    v_lshlrev_b32_e32 v152, 16, v79
    v_and_b32_e32 v106, 0xffff0000, v79
    s_wait_loadcnt 0x13
    v_lshlrev_b32_e32 v77, 16, v88
    v_and_b32_e32 v79, 0xffff0000, v88
    v_and_b32_e32 v157, 0xffff0000, v100
    s_wait_loadcnt 0x10
    v_lshlrev_b32_e32 v187, 16, v68
    v_and_b32_e32 v189, 0xffff0000, v68
    v_lshlrev_b32_e32 v191, 16, v69
    v_and_b32_e32 v69, 0xffff0000, v69
    v_lshlrev_b32_e32 v122, 16, v97
    v_lshlrev_b32_e32 v154, 16, v84
    s_wait_loadcnt 0xe
    v_fma_mix_f32_bf16 v68, v60, 1.0, v64 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    s_wait_loadcnt 0xd
    v_lshlrev_b32_e32 v76, 16, v56
    v_fma_mix_f32_bf16 v60, v64, 1.0, v60 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_and_b32_e32 v78, 0xffff0000, v56
    v_and_b32_e32 v156, 0xffff0000, v84
    v_pk_fma_f32 v[118:119], v[68:69], v[118:119], 0 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[76:77], v[68:69], v[76:77], 0 op_sel_hi:[0,1,0]
    v_lshlrev_b32_e32 v158, 16, v85
    v_and_b32_e32 v100, 0xffff0000, v85
    v_lshlrev_b32_e32 v85, 16, v89
    v_fma_mix_f32_bf16 v56, v65, 1.0, v61 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    s_wait_loadcnt 0xc
    v_fma_mix_f32_bf16 v68, v68, v52, 0 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[118:119], v[60:61], v[120:121], v[118:119] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v84, 16, v57
    v_pk_fma_f32 v[76:77], v[60:61], v[78:79], v[76:77] op_sel_hi:[0,1,1]
    v_and_b32_e32 v113, 0xffff0000, v113
    v_lshlrev_b32_e32 v161, 16, v102
    v_and_b32_e32 v163, 0xffff0000, v102
    v_and_b32_e32 v112, 0xffff0000, v97
    v_lshlrev_b32_e32 v160, 16, v86
    v_and_b32_e32 v162, 0xffff0000, v86
    v_lshlrev_b32_e32 v164, 16, v87
    v_and_b32_e32 v102, 0xffff0000, v87
    v_and_b32_e32 v87, 0xffff0000, v89
    v_fma_mix_f32_bf16 v64, v65, 1.0, v61 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v65, v60, v52, v68 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[60:61], v[56:57], v[122:123], v[118:119] op_sel_hi:[0,1,1]
    v_and_b32_e32 v86, 0xffff0000, v57
    v_pk_fma_f32 v[76:77], v[56:57], v[84:85], v[76:77] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v125, 16, v114
    v_lshlrev_b32_e32 v124, 16, v98
    v_lshlrev_b32_e32 v89, 16, v90
    v_fma_mix_f32_bf16 v52, v62, 1.0, v66 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v65, v56, v53, v65 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[56:57], v[64:65], v[112:113], v[60:61] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v88, 16, v58
    v_pk_fma_f32 v[60:61], v[64:65], v[86:87], v[76:77] op_sel_hi:[0,1,1]
    v_and_b32_e32 v127, 0xffff0000, v114
    v_lshlrev_b32_e32 v131, 16, v108
    v_and_b32_e32 v133, 0xffff0000, v108
    v_and_b32_e32 v126, 0xffff0000, v98
    v_lshlrev_b32_e32 v130, 16, v92
    v_and_b32_e32 v132, 0xffff0000, v92
    v_lshlrev_b32_e32 v134, 16, v93
    v_and_b32_e32 v108, 0xffff0000, v93
    v_and_b32_e32 v93, 0xffff0000, v90
    v_fma_mix_f32_bf16 v62, v66, 1.0, v62 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v53, v64, v53, v65 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[56:57], v[52:53], v[124:125], v[56:57] op_sel_hi:[0,1,1]
    v_and_b32_e32 v92, 0xffff0000, v58
    v_pk_fma_f32 v[60:61], v[52:53], v[88:89], v[60:61] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v129, 16, v115
    v_lshlrev_b32_e32 v137, 16, v110
    v_and_b32_e32 v139, 0xffff0000, v110
    v_lshlrev_b32_e32 v128, 16, v99
    v_lshlrev_b32_e32 v136, 16, v94
    v_and_b32_e32 v138, 0xffff0000, v94
    v_lshlrev_b32_e32 v140, 16, v95
    v_and_b32_e32 v110, 0xffff0000, v95
    v_lshlrev_b32_e32 v95, 16, v91
    v_fma_mix_f32_bf16 v58, v67, 1.0, v63 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v64, v52, v54, v53 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[52:53], v[62:63], v[126:127], v[56:57] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v94, 16, v59
    v_pk_fma_f32 v[56:57], v[62:63], v[92:93], v[60:61] op_sel_hi:[0,1,1]
    v_and_b32_e32 v115, 0xffff0000, v115
    v_and_b32_e32 v114, 0xffff0000, v99
    v_and_b32_e32 v91, 0xffff0000, v91
    v_fma_mix_f32_bf16 v60, v67, 1.0, v63 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v61, v62, v54, v64 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[52:53], v[58:59], v[128:129], v[52:53] op_sel_hi:[0,1,1]
    v_and_b32_e32 v90, 0xffff0000, v59
    v_pk_fma_f32 v[56:57], v[58:59], v[94:95], v[56:57] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v97, 16, v80
    s_wait_loadcnt 0xa
    v_fma_mix_f32_bf16 v54, v40, 1.0, v48 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v58, v58, v55, v61 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[52:53], v[60:61], v[114:115], v[52:53] op_sel_hi:[0,1,1]
    s_wait_loadcnt 0x9
    v_lshlrev_b32_e32 v96, 16, v36
    v_pk_fma_f32 v[56:57], v[60:61], v[90:91], v[56:57] op_sel_hi:[0,1,1]
    v_and_b32_e32 v99, 0xffff0000, v80
    v_fma_mix_f32_bf16 v40, v48, 1.0, v40 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v48, v60, v55, v58 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[52:53], v[54:55], v[130:131], v[52:53] op_sel_hi:[0,1,1]
    v_and_b32_e32 v98, 0xffff0000, v36
    v_pk_fma_f32 v[56:57], v[54:55], v[96:97], v[56:57] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v135, 16, v109
    v_lshlrev_b32_e32 v167, 16, v81
    v_fma_mix_f32_bf16 v36, v49, 1.0, v41 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    s_wait_loadcnt 0x8
    v_fma_mix_f32_bf16 v58, v54, v44, v48 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[52:53], v[40:41], v[132:133], v[52:53] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v166, 16, v37
    v_pk_fma_f32 v[54:55], v[40:41], v[98:99], v[56:57] op_sel_hi:[0,1,1]
    v_and_b32_e32 v109, 0xffff0000, v109
    v_and_b32_e32 v81, 0xffff0000, v81
    v_fma_mix_f32_bf16 v48, v49, 1.0, v41 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v49, v40, v44, v58 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[40:41], v[36:37], v[134:135], v[52:53] op_sel_hi:[0,1,1]
    v_and_b32_e32 v80, 0xffff0000, v37
    v_pk_fma_f32 v[52:53], v[36:37], v[166:167], v[54:55] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v169, 16, v82
    v_fma_mix_f32_bf16 v44, v42, 1.0, v50 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v49, v36, v45, v49 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[36:37], v[48:49], v[108:109], v[40:41] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v168, 16, v38
    v_pk_fma_f32 v[40:41], v[48:49], v[80:81], v[52:53] op_sel_hi:[0,1,1]
    v_and_b32_e32 v171, 0xffff0000, v82
    v_fma_mix_f32_bf16 v42, v50, 1.0, v42 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v45, v48, v45, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[36:37], v[44:45], v[136:137], v[36:37] op_sel_hi:[0,1,1]
    v_and_b32_e32 v170, 0xffff0000, v38
    v_pk_fma_f32 v[40:41], v[44:45], v[168:169], v[40:41] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v141, 16, v111
    v_lshlrev_b32_e32 v173, 16, v83
    v_fma_mix_f32_bf16 v38, v51, 1.0, v43 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v45, v44, v46, v45 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[36:37], v[42:43], v[138:139], v[36:37] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v172, 16, v39
    v_pk_fma_f32 v[40:41], v[42:43], v[170:171], v[40:41] op_sel_hi:[0,1,1]
    v_and_b32_e32 v111, 0xffff0000, v111
    v_and_b32_e32 v83, 0xffff0000, v83
    v_fma_mix_f32_bf16 v44, v51, 1.0, v43 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v43, v42, v46, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[36:37], v[38:39], v[140:141], v[36:37] op_sel_hi:[0,1,1]
    v_and_b32_e32 v82, 0xffff0000, v39
    v_pk_fma_f32 v[40:41], v[38:39], v[172:173], v[40:41] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v175, 16, v72
    s_wait_loadcnt 0x6
    v_fma_mix_f32_bf16 v42, v28, 1.0, v32 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v43, v38, v47, v43 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[36:37], v[44:45], v[110:111], v[36:37] op_sel_hi:[0,1,1]
    s_wait_loadcnt 0x5
    v_lshlrev_b32_e32 v174, 16, v24
    v_pk_fma_f32 v[38:39], v[44:45], v[82:83], v[40:41] op_sel_hi:[0,1,1]
    v_and_b32_e32 v177, 0xffff0000, v72
    v_fma_mix_f32_bf16 v28, v32, 1.0, v28 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v32, v44, v47, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[36:37], v[42:43], v[142:143], v[36:37] op_sel_hi:[0,1,1]
    v_and_b32_e32 v176, 0xffff0000, v24
    v_pk_fma_f32 v[38:39], v[42:43], v[174:175], v[38:39] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v147, 16, v105
    v_lshlrev_b32_e32 v179, 16, v73
    v_fma_mix_f32_bf16 v24, v33, 1.0, v29 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    s_wait_loadcnt 0x4
    v_fma_mix_f32_bf16 v40, v42, v20, v32 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[36:37], v[28:29], v[144:145], v[36:37] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v178, 16, v25
    v_pk_fma_f32 v[38:39], v[28:29], v[176:177], v[38:39] op_sel_hi:[0,1,1]
    v_and_b32_e32 v105, 0xffff0000, v105
    v_and_b32_e32 v73, 0xffff0000, v73
    v_fma_mix_f32_bf16 v32, v33, 1.0, v29 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v33, v28, v20, v40 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[28:29], v[24:25], v[146:147], v[36:37] op_sel_hi:[0,1,1]
    v_and_b32_e32 v72, 0xffff0000, v25
    v_pk_fma_f32 v[36:37], v[24:25], v[178:179], v[38:39] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v181, 16, v74
    v_fma_mix_f32_bf16 v20, v30, 1.0, v34 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v33, v24, v21, v33 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[24:25], v[32:33], v[104:105], v[28:29] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v180, 16, v26
    v_pk_fma_f32 v[28:29], v[32:33], v[72:73], v[36:37] op_sel_hi:[0,1,1]
    v_and_b32_e32 v183, 0xffff0000, v74
    v_fma_mix_f32_bf16 v30, v34, 1.0, v30 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v21, v32, v21, v33 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[24:25], v[20:21], v[148:149], v[24:25] op_sel_hi:[0,1,1]
    v_and_b32_e32 v182, 0xffff0000, v26
    v_pk_fma_f32 v[28:29], v[20:21], v[180:181], v[28:29] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v153, 16, v107
    v_lshlrev_b32_e32 v185, 16, v75
    v_fma_mix_f32_bf16 v26, v35, 1.0, v31 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v32, v20, v22, v21 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[20:21], v[30:31], v[150:151], v[24:25] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v184, 16, v27
    v_pk_fma_f32 v[24:25], v[30:31], v[182:183], v[28:29] op_sel_hi:[0,1,1]
    v_and_b32_e32 v107, 0xffff0000, v107
    v_and_b32_e32 v75, 0xffff0000, v75
    v_fma_mix_f32_bf16 v28, v35, 1.0, v31 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v29, v30, v22, v32 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[20:21], v[26:27], v[152:153], v[20:21] op_sel_hi:[0,1,1]
    v_and_b32_e32 v74, 0xffff0000, v27
    v_pk_fma_f32 v[24:25], v[26:27], v[184:185], v[24:25] op_sel_hi:[0,1,1]
    s_wait_loadcnt 0x2
    v_fma_mix_f32_bf16 v22, v12, 1.0, v16 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v26, v26, v23, v29 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[20:21], v[28:29], v[106:107], v[20:21] op_sel_hi:[0,1,1]
    s_wait_loadcnt 0x1
    v_lshlrev_b32_e32 v186, 16, v8
    v_pk_fma_f32 v[24:25], v[28:29], v[74:75], v[24:25] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v12, v16, 1.0, v12 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v16, v28, v23, v26 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[20:21], v[22:23], v[154:155], v[20:21] op_sel_hi:[0,1,1]
    v_and_b32_e32 v188, 0xffff0000, v8
    v_pk_fma_f32 v[24:25], v[22:23], v[186:187], v[24:25] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v159, 16, v101
    v_fma_mix_f32_bf16 v8, v17, 1.0, v13 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    s_wait_loadcnt 0x0
    v_fma_mix_f32_bf16 v26, v22, v4, v16 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[20:21], v[12:13], v[156:157], v[20:21] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v190, 16, v9
    v_pk_fma_f32 v[22:23], v[12:13], v[188:189], v[24:25] op_sel_hi:[0,1,1]
    v_and_b32_e32 v101, 0xffff0000, v101
    v_fma_mix_f32_bf16 v16, v17, 1.0, v13 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v17, v12, v4, v26 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[12:13], v[8:9], v[158:159], v[20:21] op_sel_hi:[0,1,1]
    v_and_b32_e32 v68, 0xffff0000, v9
    v_pk_fma_f32 v[20:21], v[8:9], v[190:191], v[22:23] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v193, 16, v70
    v_fma_mix_f32_bf16 v4, v14, 1.0, v18 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v17, v8, v5, v17 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[8:9], v[16:17], v[100:101], v[12:13] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v192, 16, v10
    v_pk_fma_f32 v[12:13], v[16:17], v[68:69], v[20:21] op_sel_hi:[0,1,1]
    v_and_b32_e32 v199, 0xffff0000, v70
    v_fma_mix_f32_bf16 v14, v18, 1.0, v14 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v5, v16, v5, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[8:9], v[4:5], v[160:161], v[8:9] op_sel_hi:[0,1,1]
    v_and_b32_e32 v198, 0xffff0000, v10
    v_pk_fma_f32 v[12:13], v[4:5], v[192:193], v[12:13] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v165, 16, v103
    v_lshlrev_b32_e32 v201, 16, v71
    v_fma_mix_f32_bf16 v10, v19, 1.0, v15 op_sel:[0,1,0] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v16, v4, v6, v5 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[4:5], v[14:15], v[162:163], v[8:9] op_sel_hi:[0,1,1]
    v_lshlrev_b32_e32 v200, 16, v11
    v_pk_fma_f32 v[8:9], v[14:15], v[198:199], v[12:13] op_sel_hi:[0,1,1]
    v_and_b32_e32 v103, 0xffff0000, v103
    v_and_b32_e32 v71, 0xffff0000, v71
    v_fma_mix_f32_bf16 v12, v19, 1.0, v15 op_sel:[1,1,1] op_sel_hi:[1,1,1]
    v_fma_mix_f32_bf16 v6, v14, v6, v16 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[4:5], v[10:11], v[164:165], v[4:5] op_sel_hi:[0,1,1]
    v_and_b32_e32 v70, 0xffff0000, v11
    v_pk_fma_f32 v[8:9], v[10:11], v[200:201], v[8:9] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v6, v10, v7, v6 op_sel_hi:[0,1,0]
    v_pk_fma_f32 v[4:5], v[12:13], v[102:103], v[4:5] op_sel_hi:[0,1,1]
    v_pk_fma_f32 v[8:9], v[12:13], v[70:71], v[8:9] op_sel_hi:[0,1,1]
    v_fma_mix_f32_bf16 v12, v12, v7, v6 op_sel:[0,1,0] op_sel_hi:[0,1,0]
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
    s_cbranch_execz .L_06b8c
    v_lshl_add_u32 v3, s10, 8, v116
    v_pk_add_f32 v[4:5], v[4:5], v[8:9]
    v_add_f32_e32 v8, v12, v13
    v_pk_add_f32 v[6:7], v[6:7], v[10:11]
    s_add_nc_u64 s[6:7], s[86:87], 0x80000
    v_add_nc_u32_e32 v9, 32, v3
    v_add_nc_u32_e32 v10, 64, v3
    v_add_nc_u32_e32 v11, 0x60, v3
    v_add_nc_u32_e32 v12, 0x80, v3
    global_store_b32 v3, v8, s[6:7] scale_offset scope:SCOPE_DEV
    global_store_b32 v9, v5, s[6:7] scale_offset scope:SCOPE_DEV
    global_store_b32 v10, v4, s[6:7] scale_offset scope:SCOPE_DEV
    global_store_b32 v11, v7, s[6:7] scale_offset scope:SCOPE_DEV
    global_store_b32 v12, v6, s[6:7] scale_offset scope:SCOPE_DEV
.L_06b8c:
    s_or_b32 exec_lo, exec_lo, s9
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_mov_b32 s5, exec_lo
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 0, v2
    s_cbranch_execz .L_06bdc
    s_mov_b32 s6, exec_lo
    v_mbcnt_lo_u32_b32 v3, s6, 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v3
    s_and_b32 s7, exec_lo, vcc_lo
    s_mov_b32 exec_lo, s7
    s_cbranch_execz .L_06bdc
    s_bcnt1_i32_b32 s6, s6
    v_mov_b32_e32 v3, s6
    global_atomic_add_u32 v195, v3, s[42:43] offset:444 scope:SCOPE_DEV
.L_06bdc:
    s_or_b32 exec_lo, exec_lo, s5
.L_06be0:
    s_add_co_i32 s9, s82, 0xffffff46
    s_cmp_gt_u32 s9, 5
    s_cbranch_scc1 .L_07688
    v_cmp_eq_u32_e64 s5, 0, v2
    s_and_saveexec_b32 s10, s5
    s_cbranch_execz .L_06c78
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    global_load_b32 v3, v195, s[42:43] offset:444 scope:SCOPE_DEV
    s_wait_loadcnt 0x0
    v_cmp_lt_i32_e32 vcc_lo, 0x9f, v3
    s_cbranch_vccnz .L_06c68
    s_mov_b64 s[6:7], 0
.L_06c30:
    s_sleep 1
    global_load_b32 v3, v195, s[42:43] offset:444 scope:SCOPE_DEV
    v_cmp_gt_u64_e64 s11, 0x8f0d17f, s[6:7]
    s_add_nc_u64 s[6:7], s[6:7], 1
    s_wait_loadcnt 0x0
    v_cmp_gt_i32_e32 vcc_lo, 0xa0, v3
    s_and_b32 s11, s11, vcc_lo
    s_and_b32 vcc_lo, exec_lo, s11
    s_cbranch_vccnz .L_06c30
.L_06c68:
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
.L_06c78:
    s_or_b32 exec_lo, exec_lo, s10
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_add_nc_u64 s[26:27], s[86:87], 0xd0000
    s_mov_b32 s7, exec_lo
    s_barrier_wait 1
    v_cmpx_gt_i32_e32 0xc8, v2
    s_cbranch_execz .L_07008
    v_mul_hi_i32 v3, 0x51eb851f, v2
    v_cmp_gt_i32_e32 vcc_lo, 0, v2
    s_add_nc_u64 s[10:11], s[86:87], 0x80000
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
.L_07008:
    s_or_b32 exec_lo, exec_lo, s7
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s6, s5
    s_cbranch_execz .L_07054
    s_mov_b32 s7, exec_lo
    v_mbcnt_lo_u32_b32 v3, s7, 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v3
    s_and_b32 s9, exec_lo, vcc_lo
    s_mov_b32 exec_lo, s9
    s_cbranch_execz .L_07054
    s_bcnt1_i32_b32 s7, s7
    v_mov_b32_e32 v3, s7
    global_atomic_add_u32 v195, v3, s[42:43] offset:448 scope:SCOPE_DEV
.L_07054:
    s_or_b32 exec_lo, exec_lo, s6
    s_cmp_lg_u32 s82, 0xbf
    s_cbranch_scc1 .L_07688
    s_mul_i32 s6, s8, 0x4d
    s_ashr_i32 s7, s6, 31
    s_lshl_b64 s[6:7], s[6:7], 3
    s_add_nc_u64 s[6:7], s[36:37], s[6:7]
    s_load_b128 s[12:15], s[6:7], 0x458 nv
    s_clause 0x1
    s_load_b128 s[8:11], s[36:37], 0x118 nv
    s_load_b64 s[24:25], s[36:37], 0x128 nv
    s_and_saveexec_b32 s16, s5
    s_cbranch_execz .L_0710c
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    global_load_b32 v3, v195, s[42:43] offset:448 scope:SCOPE_DEV
    s_wait_loadcnt 0x0
    v_cmp_lt_i32_e32 vcc_lo, 5, v3
    s_cbranch_vccnz .L_070fc
    s_mov_b64 s[6:7], 0
.L_070c8:
    s_sleep 1
    global_load_b32 v3, v195, s[42:43] offset:448 scope:SCOPE_DEV
    v_cmp_gt_u64_e64 s18, 0x8f0d17f, s[6:7]
    s_add_nc_u64 s[6:7], s[6:7], 1
    s_wait_loadcnt 0x0
    v_cmp_gt_i32_e32 vcc_lo, 6, v3
    s_and_b32 s18, s18, vcc_lo
    s_and_b32 vcc_lo, exec_lo, s18
    s_cbranch_vccnz .L_070c8
.L_070fc:
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
.L_0710c:
    s_or_b32 exec_lo, exec_lo, s16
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
    s_cbranch_execz .L_07260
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
.L_07260:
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
    s_cbranch_execz .L_07438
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
.L_07438:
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
    s_branch .L_07530
.L_074d0:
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
.L_07520:
    s_and_b32 s7, s7, exec_lo
    s_cselect_b32 s7, 1, 0
    s_cmp_lg_u32 s7, 1
    s_cbranch_scc0 .L_07618
.L_07530:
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
    s_cbranch_scc0 .L_074d0
    s_mov_b32 s7, -1
    s_branch .L_07520
.L_07618:
    s_mov_b32 s6, exec_lo
    v_cmpx_gt_i32_e32 16, v2
    s_cbranch_execz .L_07638
    v_lshl_add_u32 v2, v3, 4, v4
    global_store_b32 v2, v5, s[24:25] scale_offset scope:SCOPE_DEV
.L_07638:
    s_or_b32 exec_lo, exec_lo, s6
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s6, s5
    s_cbranch_execz .L_07684
    s_mov_b32 s5, exec_lo
    v_mbcnt_lo_u32_b32 v2, s5, 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v2
    s_and_b32 s7, exec_lo, vcc_lo
    s_mov_b32 exec_lo, s7
    s_cbranch_execz .L_07684
    s_bcnt1_i32_b32 s5, s5
    v_mov_b32_e32 v2, s5
    global_atomic_add_u32 v195, v2, s[42:43] offset:452 scope:SCOPE_DEV
.L_07684:
    s_or_b32 exec_lo, exec_lo, s6
.L_07688:
    s_cmp_lg_u32 s49, 0
    s_cselect_b32 s5, -1, 0
    s_xor_b32 s6, s48, -1
    s_or_b32 s5, s6, s5
    s_get_pc_i64 s[6:7]
    s_and_b32 vcc_lo, exec_lo, s5
    s_cbranch_vccz .L_169e0
.L_076a4:
    s_add_co_i32 s13, s82, 0xffffff40
    s_or_b32 s12, s20, 0x80000005
    s_cmp_gt_u32 s13, 63
    s_add_nc_u64 s[6:7], s[52:53], 0xe2000
    s_cbranch_scc1 .L_088a0
    s_lshr_b32 s5, s13, 5
    s_lshl_b32 s14, s82, 5
    s_load_b128 s[8:11], s[84:85], 0x3d8 nv
    s_lshl_b32 s15, s5, 10
    s_and_b32 s14, s14, 0x3e0
    v_lshlrev_b32_e32 v2, 10, v219
    s_or_b32 s15, s15, s14
    v_mul_u32_u24_e32 v173, 40, v222
    v_lshl_add_u32 v58, v222, 4, s15
    s_lshl_b32 s5, s5, 2
    v_lshlrev_b32_e32 v67, 5, v219
    v_lshlrev_b32_e32 v228, 3, v212
    v_or_b32_e32 v172, v173, v227
    v_or_b32_e32 v3, v58, v212
    v_lshlrev_b32_e32 v66, 2, v58
    v_lshlrev_b32_e32 v59, 3, v172
    v_lshl_or_b32 v194, v3, 12, v2
    v_and_or_b32 v130, 0x7fffff80, v66, v67
    v_or3_b32 v74, v59, s5, v219
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[2:3], s[8:9], v[194:195]
    s_load_b64 s[8:9], s[36:37], 0x378 nv
    s_mov_b32 s5, exec_lo
    v_lshl_or_b32 v194, v74, 8, v228
    v_add_nc_u64_e32 v[78:79], v[2:3], v[206:207]
    s_clause 0xb
    global_load_b128 v[114:117], v[78:79], off th:TH_LOAD_NT
    global_load_b128 v[118:121], v[78:79], off offset:32 th:TH_LOAD_NT
    global_load_b128 v[122:125], v[78:79], off offset:64 th:TH_LOAD_NT
    global_load_b128 v[126:129], v[78:79], off offset:96 th:TH_LOAD_NT
    global_load_b128 v[98:101], v[78:79], off offset:128 th:TH_LOAD_NT
    global_load_b128 v[102:105], v[78:79], off offset:160 th:TH_LOAD_NT
    global_load_b128 v[106:109], v[78:79], off offset:192 th:TH_LOAD_NT
    global_load_b128 v[110:113], v[78:79], off offset:224 th:TH_LOAD_NT
    global_load_b128 v[82:85], v[78:79], off offset:256 th:TH_LOAD_NT
    global_load_b128 v[86:89], v[78:79], off offset:288 th:TH_LOAD_NT
    global_load_b128 v[90:93], v[78:79], off offset:320 th:TH_LOAD_NT

// ==== seam: mixing weights and Sinkhorn (1/3) ====
    global_load_b128 v[94:97], v[78:79], off offset:352 th:TH_LOAD_NT
    s_wait_dscnt 0x0
    s_clause 0x13
    global_load_b128 v[2:5], v[78:79], off offset:384 th:TH_LOAD_NT
    global_load_b128 v[6:9], v[78:79], off offset:416 th:TH_LOAD_NT
    global_load_b128 v[10:13], v[78:79], off offset:448 th:TH_LOAD_NT
    global_load_b128 v[14:17], v[78:79], off offset:480 th:TH_LOAD_NT
    global_load_b128 v[18:21], v[78:79], off offset:512 th:TH_LOAD_NT
    global_load_b128 v[22:25], v[78:79], off offset:544 th:TH_LOAD_NT
    global_load_b128 v[26:29], v[78:79], off offset:576 th:TH_LOAD_NT
    global_load_b128 v[30:33], v[78:79], off offset:608 th:TH_LOAD_NT
    global_load_b128 v[34:37], v[78:79], off offset:640 th:TH_LOAD_NT
    global_load_b128 v[38:41], v[78:79], off offset:672 th:TH_LOAD_NT
    global_load_b128 v[42:45], v[78:79], off offset:704 th:TH_LOAD_NT
    global_load_b128 v[46:49], v[78:79], off offset:736 th:TH_LOAD_NT
    global_load_b128 v[50:53], v[78:79], off offset:768 th:TH_LOAD_NT
    global_load_b128 v[54:57], v[78:79], off offset:800 th:TH_LOAD_NT
    global_load_b128 v[58:61], v[78:79], off offset:832 th:TH_LOAD_NT
    global_load_b128 v[62:65], v[78:79], off offset:864 th:TH_LOAD_NT
    global_load_b128 v[66:69], v[78:79], off offset:896 th:TH_LOAD_NT
    global_load_b128 v[70:73], v[78:79], off offset:928 th:TH_LOAD_NT
    global_load_b128 v[74:77], v[78:79], off offset:960 th:TH_LOAD_NT
    global_load_b128 v[78:81], v[78:79], off offset:992 th:TH_LOAD_NT
    s_clause 0x1
    global_load_b128 v[202:205], v130, s[10:11]
    global_load_b128 v[198:201], v130, s[10:11] offset:16
    s_wait_kmcnt 0x0
    global_load_b64 v[130:131], v194, s[8:9] scope:SCOPE_SYS
    v_add_nc_u64_e32 v[170:171], s[8:9], v[194:195]
    s_wait_loadcnt 0x0
    v_bitop3_b32 v130, s35, 0xffffff, v131 bitop3:0x48
    v_cmpx_ne_u32_e32 0, v130
    s_cbranch_execz .L_07974
    s_mov_b32 s9, 0
    s_mov_b32 s8, 0
.L_07928:
    s_sleep 1
    global_load_b64 v[130:131], v[170:171], off scope:SCOPE_SYS
    s_add_co_i32 s10, s9, 1
    s_cmp_gt_u32 s9, 0x1fffffe
    s_cselect_b32 s9, -1, 0
    s_wait_loadcnt 0x0
    v_bitop3_b32 v130, s35, 0xffffff, v131 bitop3:0x48
    v_cmp_eq_u32_e32 vcc_lo, 0, v130
    s_or_b32 s9, s9, vcc_lo
    s_and_b32 s9, exec_lo, s9
    s_or_b32 s8, s9, s8
    s_mov_b32 s9, s10
    s_and_not1_b32 exec_lo, exec_lo, s8
    s_cbranch_execnz .L_07928
.L_07974:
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
    v_xor_b32_e32 v174, s35, v165
    s_wait_loadcnt 0x12
    v_xor_b32_e32 v175, s35, v169
    s_wait_loadcnt 0x11
    v_xor_b32_e32 v176, s35, v157
    s_wait_loadcnt 0x10
    v_xor_b32_e32 v177, s35, v161
    s_wait_loadcnt 0xf
    v_xor_b32_e32 v178, s35, v151
    v_or3_b32 v174, v175, v174, v176
    s_wait_loadcnt 0xe
    v_xor_b32_e32 v175, s35, v163
    s_wait_loadcnt 0xd
    v_xor_b32_e32 v176, s35, v159
    v_or3_b32 v174, v174, v177, v178
    s_wait_loadcnt 0xc
    v_xor_b32_e32 v177, s35, v167
    s_wait_loadcnt 0xb
    v_xor_b32_e32 v178, s35, v143
    v_or3_b32 v174, v174, v175, v176
    s_wait_loadcnt 0xa
    v_xor_b32_e32 v175, s35, v153
    s_wait_loadcnt 0x9
    v_xor_b32_e32 v176, s35, v149
    v_or3_b32 v174, v174, v177, v178
    s_wait_loadcnt 0x8
    v_xor_b32_e32 v177, s35, v155
    s_wait_loadcnt 0x7
    v_xor_b32_e32 v178, s35, v131
    v_or3_b32 v174, v174, v175, v176
    s_wait_loadcnt 0x6
    v_xor_b32_e32 v175, s35, v145
    s_wait_loadcnt 0x5
    v_xor_b32_e32 v176, s35, v141
    v_or3_b32 v174, v174, v177, v178
    s_wait_loadcnt 0x4
    v_xor_b32_e32 v177, s35, v147
    s_wait_loadcnt 0x3
    v_xor_b32_e32 v178, s35, v133
    v_or3_b32 v174, v174, v175, v176
    s_wait_loadcnt 0x2
    v_xor_b32_e32 v175, s35, v137
    s_wait_loadcnt 0x1
    v_xor_b32_e32 v176, s35, v135
    v_or3_b32 v174, v174, v177, v178
    v_or3_b32 v174, v174, v175, v176
    s_wait_loadcnt 0x0
    v_xor_b32_e32 v175, s35, v139
    v_bitop3_b32 v174, v174, 0xffffff, v175 bitop3:0xc8
    v_cmpx_ne_u32_e32 0, v174
    s_cbranch_execz .L_07d8c
    s_mov_b64 s[8:9], 0
    s_mov_b32 s10, 0
.L_07b74:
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
    v_xor_b32_e32 v174, s35, v165
    s_wait_loadcnt 0x12
    v_xor_b32_e32 v175, s35, v169
    s_wait_loadcnt 0x11
    v_xor_b32_e32 v176, s35, v157
    s_wait_loadcnt 0x10
    v_xor_b32_e32 v177, s35, v161
    s_wait_loadcnt 0xf
    v_xor_b32_e32 v178, s35, v151
    v_or3_b32 v174, v175, v174, v176
    s_wait_loadcnt 0xe
    v_xor_b32_e32 v175, s35, v163
    s_wait_loadcnt 0xd
    v_xor_b32_e32 v176, s35, v159
    v_or3_b32 v174, v174, v177, v178
    s_wait_loadcnt 0xc
    v_xor_b32_e32 v177, s35, v167
    s_wait_loadcnt 0xb
    v_xor_b32_e32 v178, s35, v143
    v_or3_b32 v174, v174, v175, v176
    s_wait_loadcnt 0xa
    v_xor_b32_e32 v175, s35, v153
    s_wait_loadcnt 0x9
    v_xor_b32_e32 v176, s35, v149
    v_or3_b32 v174, v174, v177, v178
    s_wait_loadcnt 0x8
    v_xor_b32_e32 v177, s35, v155
    s_wait_loadcnt 0x7
    v_xor_b32_e32 v178, s35, v131
    v_or3_b32 v174, v174, v175, v176
    s_wait_loadcnt 0x6
    v_xor_b32_e32 v175, s35, v145
    s_wait_loadcnt 0x5
    v_xor_b32_e32 v176, s35, v141
    v_or3_b32 v174, v174, v177, v178
    s_wait_loadcnt 0x4
    v_xor_b32_e32 v177, s35, v147
    s_wait_loadcnt 0x3
    v_xor_b32_e32 v178, s35, v133
    v_or3_b32 v174, v174, v175, v176
    s_wait_loadcnt 0x2
    v_xor_b32_e32 v175, s35, v137
    s_wait_loadcnt 0x1
    v_xor_b32_e32 v176, s35, v135
    v_or3_b32 v174, v174, v177, v178
    s_wait_loadcnt 0x0
    v_xor_b32_e32 v177, s35, v139
    v_or3_b32 v174, v174, v175, v176
    v_bitop3_b32 v174, v174, 0xffffff, v177 bitop3:0xc8
    v_cmp_eq_u32_e32 vcc_lo, 0, v174
    s_or_b32 s11, s11, vcc_lo
    s_and_b32 s11, exec_lo, s11
    s_or_b32 s10, s11, s10
    s_and_not1_b32 exec_lo, exec_lo, s10
    s_cbranch_execnz .L_07b74
    s_or_b32 exec_lo, exec_lo, s10
.L_07d8c:
    s_or_b32 exec_lo, exec_lo, s5
    v_lshlrev_b32_e32 v170, 1, v172
    v_lshrrev_b32_e32 v174, 3, v212
    v_lshrrev_b32_e32 v175, 3, v173
    v_bfe_u32 v176, v196, 2, 1
    s_movk_i32 s5, 0x1800
    v_and_b32_e32 v178, 12, v210
    v_mad_u32_u24 v171, v219, s5, 0x4000
    v_and_or_b32 v177, v170, 18, v174
    v_and_or_b32 v170, v175, 14, v176
    v_add_nc_u32_e32 v182, 8, v172
    v_add_nc_u32_e32 v184, 10, v172
    v_or_b32_e32 v181, v178, v171
    v_mad_u32_u24 v179, 0xc0, v177, v171
    v_lshlrev_b32_e32 v180, 4, v170
    v_add_nc_u32_e32 v185, 12, v172
    v_lshlrev_b32_e32 v186, 1, v182
    v_lshl_or_b32 v170, v219, 8, 0x2000
    v_mul_u32_u24_e32 v194, 0x1800, v219
    v_add_nc_u32_e32 v183, v179, v180
    v_or_b32_e32 v180, v181, v180
    v_and_or_b32 v186, v186, 18, v174
    s_mov_b32 s5, exec_lo
    v_or_b32_e32 v183, v183, v178
    v_mad_u32_u24 v177, 0xc0, v177, v180
    v_lshrrev_b32_e32 v180, 3, v182
    v_lshlrev_b32_e32 v182, 1, v184
    ds_store_b32 v183, v164
    ds_store_2addr_stride64_b32 v177, v168, v156 offset0:3 offset1:6
    v_lshlrev_b32_e32 v168, 1, v185
    v_and_or_b32 v156, v180, 30, v176
    v_lshrrev_b32_e32 v164, 3, v184
    v_and_or_b32 v180, v182, 22, v174
    v_lshrrev_b32_e32 v183, 3, v185
    v_and_or_b32 v168, v168, 26, v174
    v_mad_u32_u24 v182, 0xc0, v186, v181
    v_and_or_b32 v164, v164, 30, v176
    v_mad_u32_u24 v180, 0xc0, v180, v181
    v_and_or_b32 v183, v183, 30, v176
    v_add_nc_u32_e32 v184, 14, v172
    v_mad_u32_u24 v168, 0xc0, v168, v181
    v_lshl_add_u32 v156, v156, 4, v182
    v_lshl_add_u32 v164, v164, 4, v180
    ds_store_b32 v177, v160 offset:2304
    ds_store_b32 v156, v150
    v_lshlrev_b32_e32 v150, 1, v184
    v_lshl_add_u32 v156, v183, 4, v168
    ds_store_b32 v164, v162
    v_lshrrev_b32_e32 v160, 3, v184
    v_add_nc_u32_e32 v162, 18, v172
    v_and_or_b32 v150, v150, 30, v174
    ds_store_b32 v156, v158
    v_add_nc_u32_e32 v156, 2, v175
    v_add_nc_u32_e32 v164, 20, v172
    v_and_or_b32 v158, v160, 30, v176
    v_lshlrev_b32_e32 v160, 1, v162
    v_mad_u32_u24 v150, 0xc0, v150, v181
    v_and_or_b32 v156, v156, 30, v176
    v_lshlrev_b32_e32 v175, 1, v164
    v_lshrrev_b32_e32 v162, 3, v162
    v_and_or_b32 v160, v160, 22, v174
    v_lshl_add_u32 v158, v158, 4, v150
    v_lshl_add_u32 v156, v156, 4, v179
    v_lshrrev_b32_e32 v164, 3, v164
    v_and_or_b32 v175, v175, 26, v174
    v_add_nc_u32_e32 v177, 22, v172
    v_and_or_b32 v162, v162, 30, v176
    v_mad_u32_u24 v160, 0xc0, v160, v181
    v_or_b32_e32 v156, v156, v178
    v_and_or_b32 v164, v164, 30, v176
    v_mad_u32_u24 v175, 0xc0, v175, v181
    ds_store_b32 v158, v166
    v_lshlrev_b32_e32 v158, 1, v177
    v_lshl_add_u32 v162, v162, 4, v160
    ds_store_b32 v156, v142
    ds_store_b32 v162, v152
    v_lshl_add_u32 v142, v164, 4, v175
    v_lshrrev_b32_e32 v152, 3, v177
    v_and_or_b32 v156, v158, 30, v174
    v_add_nc_u32_e32 v158, 24, v172
    v_add_nc_u32_e32 v162, 26, v172
    v_add_nc_u32_e32 v164, 28, v172
    v_and_or_b32 v152, v152, 30, v176
    v_mad_u32_u24 v156, 0xc0, v156, v181
    v_lshrrev_b32_e32 v158, 3, v158
    v_lshrrev_b32_e32 v162, 3, v162
    v_lshrrev_b32_e32 v164, 3, v164
    ds_store_b32 v142, v148
    v_lshl_add_u32 v142, v152, 4, v156
    v_and_or_b32 v148, v158, 30, v176
    v_and_or_b32 v152, v162, 30, v176
    v_and_or_b32 v158, v164, 30, v176
    v_add_nc_u32_e32 v162, 30, v172
    ds_store_b32 v142, v154
    v_lshl_add_u32 v142, v148, 4, v182
    v_lshl_add_u32 v148, v152, 4, v180
    v_lshl_add_u32 v152, v158, 4, v168
    v_lshrrev_b32_e32 v154, 3, v162
    v_add_nc_u32_e32 v158, 32, v173
    ds_store_b32 v142, v130
    ds_store_b32 v148, v144
    ds_store_b32 v152, v140
    v_add_nc_u32_e32 v142, 34, v172
    v_add_nc_u32_e32 v144, 36, v172
    v_and_or_b32 v130, v154, 30, v176
    v_lshrrev_b32_e32 v140, 3, v158
    v_add_nc_u32_e32 v148, 38, v172
    v_lshrrev_b32_e32 v142, 3, v142
    v_lshrrev_b32_e32 v144, 3, v144
    v_lshl_add_u32 v130, v130, 4, v150
    v_and_or_b32 v140, v140, 30, v176
    v_lshrrev_b32_e32 v148, 3, v148
    ds_store_b32 v130, v146
    v_lshl_add_u32 v130, v140, 4, v179
    v_and_or_b32 v140, v142, 30, v176
    v_and_or_b32 v142, v144, 30, v176
    v_and_or_b32 v144, v148, 30, v176
    v_and_b32_e32 v146, 7, v196
    v_or_b32_e32 v130, v130, v178
    v_lshl_add_u32 v140, v140, 4, v160
    v_lshl_add_u32 v142, v142, 4, v175
    v_lshl_add_u32 v144, v144, 4, v156
    ds_store_b32 v130, v132
    ds_store_b32 v140, v136
    ds_store_b32 v142, v134
    ds_store_b32 v144, v138
    v_cmpx_eq_u32_e32 0, v146
    s_cbranch_execz .L_0824c
    v_lshrrev_b32_e32 v130, 24, v169
    v_lshlrev_b32_e32 v132, 7, v174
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
.L_0824c:
    s_or_b32 exec_lo, exec_lo, s5
    v_cmp_gt_u32_e32 vcc_lo, 11, v212
    v_mad_u32_u24 v131, v227, 10, v212
    v_lshl_or_b32 v132, v212, 1, v227
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_cndmask_b32_e64 v130, -11, 4, vcc_lo
    v_cmp_ne_u32_e32 vcc_lo, 0, v227
    v_add_nc_u32_e32 v133, 6, v131
    v_subrev_nc_u32_e32 v131, 26, v131
    v_lshlrev_b32_e32 v134, 4, v212
    v_cndmask_b32_e32 v130, -6, v130, vcc_lo
    v_cmp_gt_u32_e32 vcc_lo, 6, v212
    v_add_nc_u32_e32 v130, v130, v212
    v_cndmask_b32_e32 v133, v133, v132, vcc_lo
    v_cndmask_b32_e32 v131, v131, v132, vcc_lo
    s_barrier_wait 1
    v_cmp_lt_i32_e64 s5, 2, v130
    v_lshlrev_b32_e32 v241, 4, v133
    v_lshlrev_b32_e32 v245, 4, v131
    v_cndmask_b32_e64 v135, 0, 1, s5
    v_cmp_lt_i32_e64 s5, 8, v130
    v_add_nc_u32_e32 v131, v241, v171
    v_add3_u32 v132, 0x4180, v194, v241
    v_add3_u32 v133, 0x4480, v194, v245
    v_add3_u32 v138, 0x5500, v194, v241
    v_cndmask_b32_e64 v136, 0, 1, s5
    v_cmp_lt_i32_e64 s5, 5, v130
    ds_load_b128 v[178:181], v131
    v_add3_u32 v131, 0x4c00, v194, v241
    v_add3_u32 v142, 0x5680, v194, v245
    v_add_co_ci_u32_e64 v135, null, v130, v135, s5
    v_cmp_lt_i32_e64 s5, 11, v130
    v_add_co_ci_u32_e64 v130, null, v135, v136, s5
    v_add3_u32 v135, 0x4780, v194, v241
    ds_load_b128 v[182:185], v132
    ds_load_b128 v[186:189], v132 offset:384
    ds_load_b128 v[190:193], v133
    ds_load_b128 v[166:169], v135
    v_lshl_add_u32 v130, v130, 2, 4
    v_add3_u32 v133, 0x4d80, v194, v241
    v_cndmask_b32_e32 v130, v130, v134, vcc_lo
    v_add3_u32 v134, 0x4f00, v194, v241
    v_add_nc_u32_e32 v248, v130, v170
    v_add3_u32 v130, 0x4a80, v194, v245
    ds_load_b128 v[162:165], v132 offset:1152
    ds_load_b128 v[170:173], v132 offset:1920
    ds_load_b128 v[174:177], v130
    ds_load_b128 v[146:149], v131
    ds_load_b128 v[150:153], v133
    ds_load_b128 v[154:157], v134
    v_add3_u32 v130, 0x5080, v194, v245
    v_add3_u32 v131, 0x5200, v194, v241
    v_add3_u32 v134, 0x5380, v194, v241
    ds_load_b128 v[158:161], v130
    ds_load_b128 v[130:133], v131
    ds_load_b128 v[134:137], v134
    ds_load_b128 v[138:141], v138
    ds_load_b128 v[142:145], v142
    ds_load_2addr_b32 v[238:239], v248 offset1:1
    ds_load_2addr_b32 v[252:253], v248 offset0:2 offset1:3
    s_wait_dscnt 0x1
    v_wmma_scale_f32_16x16x128_f8f6f4 v[230:237], v[178:193], v[114:129], 0, v238, v202
    v_nop
    v_nop
    v_nop
    v_nop
    v_add3_u32 v126, 0x4540, v194, v245
    ds_load_b128 v[126:129], v126
    ds_load_b32 v202, v248 offset:128
    v_add3_u32 v114, 0x40c0, v194, v241
    v_add3_u32 v118, 0x4240, v194, v241
    v_add3_u32 v122, 0x43c0, v194, v241
    ds_load_b128 v[114:117], v114
    ds_load_b128 v[118:121], v118
    ds_load_b128 v[122:125], v122
    v_add3_u32 v178, 0x46c0, v194, v241
    v_add3_u32 v182, 0x4840, v194, v241
    v_add3_u32 v186, 0x49c0, v194, v241
    v_add3_u32 v190, 0x4b40, v194, v245
    v_wmma_scale_f32_16x16x128_f8f6f4 v[230:237], v[162:177], v[98:113], v[230:237], v239, v203
    ds_load_b128 v[178:181], v178
    ds_load_b128 v[182:185], v182
    ds_load_b128 v[186:189], v186
    ds_load_b128 v[190:193], v190
    ds_load_b32 v229, v248 offset:132
    v_nop
    v_nop
    v_nop
    v_nop
    v_add3_u32 v98, 0x4cc0, v194, v241
    v_add3_u32 v102, 0x4e40, v194, v241
    v_add3_u32 v106, 0x4fc0, v194, v241
    v_add3_u32 v110, 0x5140, v194, v245
    s_wait_dscnt 0xa
    v_wmma_scale_f32_16x16x128_f8f6f4 v[230:237], v[146:161], v[82:97], v[230:237], v252, v204
    ds_load_b128 v[98:101], v98
    ds_load_b128 v[102:105], v102
    ds_load_b128 v[106:109], v106
    ds_load_b128 v[110:113], v110
    ds_load_b32 v162, v248 offset:136
    v_nop
    v_nop
    v_nop
    v_nop
    v_add3_u32 v82, 0x52c0, v194, v241
    v_add3_u32 v86, 0x5440, v194, v241
    v_add3_u32 v90, 0x55c0, v194, v241
    v_add3_u32 v94, 0x5740, v194, v245
    v_wmma_scale_f32_16x16x128_f8f6f4 v[230:237], v[130:145], v[2:17], v[230:237], v253, v205
    ds_load_b128 v[82:85], v82
    ds_load_b128 v[86:89], v86
    ds_load_b128 v[90:93], v90
    ds_load_b128 v[94:97], v94
    ds_load_b32 v146, v248 offset:140
    s_wait_dscnt 0xf
    v_wmma_scale_f32_16x16x128_f8f6f4 v[230:237], v[114:129], v[18:33], v[230:237], v202, v198
    s_mov_b32 s5, exec_lo
    s_wait_dscnt 0xa
    v_wmma_scale_f32_16x16x128_f8f6f4 v[230:237], v[178:193], v[34:49], v[230:237], v229, v199
    s_wait_dscnt 0x5
    v_wmma_scale_f32_16x16x128_f8f6f4 v[230:237], v[98:113], v[50:65], v[230:237], v162, v200
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[230:237], v[82:97], v[66:81], v[230:237], v146, v201
    ds_store_b128 v213, v[234:237] offset:16
    ds_store_b128 v213, v[230:233]
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    v_cmpx_gt_u32_e32 5, v1
    s_cbranch_execz .L_08868
    v_lshlrev_b32_e32 v2, 10, v227
    s_and_b32 s8, s82, 63
    s_mov_b32 s9, exec_lo
    v_or3_b32 v2, v2, v228, v1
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
    v_permlanex16_b32 v4, v2, s34, 0xfedcba98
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
    v_and_b32_e32 v7, 3, v196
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
    v_maximumminimum_f32 v3, v3, s61, 0x43e00000
    v_cvt_pk_fp8_f32 v4.l, v3, v3
    v_and_b32_e32 v3, 0xff, v4
    v_mov_b32_dpp v6, v3 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v4, v3 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v5, v3 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_cmpx_eq_u32_e32 0, v7
    s_cbranch_execz .L_08838
    s_load_b64 s[10:11], s[36:37], 0x368 nv
    v_lshlrev_b32_e32 v6, 8, v6
    v_lshlrev_b32_e32 v7, 11, v1
    v_lshlrev_b32_e32 v5, 24, v5
    s_lshl_b32 s14, s8, 5
    v_lshl_or_b32 v4, v4, 16, v6
    v_or3_b32 v6, v7, s14, v197
    v_or3_b32 v3, v4, v5, v3
    s_wait_kmcnt 0x0
    global_store_b32 v6, v3, s[10:11] scope:SCOPE_DEV
.L_08838:
    s_or_b32 exec_lo, exec_lo, s9
    v_cmp_eq_u32_e32 vcc_lo, 0, v197
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_08868
    s_load_b64 s[10:11], s[36:37], 0x370 nv
    v_lshl_or_b32 v3, v1, 6, s8
    s_wait_kmcnt 0x0
    global_store_b8 v3, v2, s[10:11] scope:SCOPE_DEV
.L_08868:
    s_or_b32 exec_lo, exec_lo, s5
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s5, s0
    s_cbranch_execz .L_0889c
    v_mov_b32_e32 v3, s12
    v_mov_b32_e32 v2, v195
    v_mov_b32_e32 v4, s13
    global_store_b64 v4, v[2:3], s[6:7] scale_offset scope:SCOPE_SYS
.L_0889c:
    s_or_b32 exec_lo, exec_lo, s5
.L_088a0:
    s_cmp_lt_i32 s82, 0xa0
    s_cselect_b32 s30, -1, 0
    s_cmp_gt_i32 s82, 0x9f
    s_cselect_b32 s13, -1, 0
    s_and_b32 vcc_lo, exec_lo, s13
    s_cbranch_vccnz .L_08c3c
    s_lshl_b32 s5, s82, 5
    s_load_b128 s[8:11], s[84:85], 0x3e8 nv
    v_lshl_add_u32 v6, v222, 4, s5
    v_lshlrev_b32_e32 v68, 9, v219
    v_min_i32_e32 v9, 15, v197
    s_wait_dscnt 0x0
    v_add_nc_u64_e32 v[4:5], s[6:7], v[208:209]
    v_lshlrev_b32_e32 v69, 4, v219
    v_ashrrev_i32_e32 v2, 31, v6
    v_or_b32_e32 v7, v6, v212
    v_cmp_gt_i32_e32 vcc_lo, 0, v6
    v_lshlrev_b32_e32 v194, 3, v9
    v_lshrrev_b32_e32 v3, 27, v2
    v_lshl_or_b32 v2, v7, 11, v68
    v_add_nc_u64_e32 v[66:67], v[4:5], v[194:195]
    v_add_nc_u32_e32 v8, v7, v3
    v_ashrrev_i32_e32 v3, 31, v2
    v_and_b32_e32 v10, 0xffffffe0, v8
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[2:3], s[8:9], v[2:3]
    v_ashrrev_i32_e32 v6, 5, v8
    v_cmp_ne_u32_e64 s5, v7, v10
    v_add_nc_u64_e32 v[62:63], v[2:3], v[206:207]
    s_and_b32 vcc_lo, vcc_lo, s5
    s_mov_b32 s5, exec_lo
    v_subrev_co_ci_u32_e64 v50, null, 0, v6, vcc_lo
    s_clause 0xb
    global_load_b128 v[2:5], v[62:63], off th:TH_LOAD_NT
    global_load_b128 v[6:9], v[62:63], off offset:32 th:TH_LOAD_NT
    global_load_b128 v[10:13], v[62:63], off offset:64 th:TH_LOAD_NT
    global_load_b128 v[14:17], v[62:63], off offset:96 th:TH_LOAD_NT
    global_load_b128 v[18:21], v[62:63], off offset:128 th:TH_LOAD_NT
    global_load_b128 v[22:25], v[62:63], off offset:160 th:TH_LOAD_NT
    global_load_b128 v[26:29], v[62:63], off offset:192 th:TH_LOAD_NT
    global_load_b128 v[30:33], v[62:63], off offset:224 th:TH_LOAD_NT
    global_load_b128 v[34:37], v[62:63], off offset:256 th:TH_LOAD_NT
    global_load_b128 v[38:41], v[62:63], off offset:288 th:TH_LOAD_NT
    global_load_b128 v[42:45], v[62:63], off offset:320 th:TH_LOAD_NT
    global_load_b128 v[46:49], v[62:63], off offset:352 th:TH_LOAD_NT
    v_lshl_or_b32 v70, v50, 6, v69
    s_clause 0x3
    global_load_b128 v[50:53], v[62:63], off offset:384 th:TH_LOAD_NT
    global_load_b128 v[54:57], v[62:63], off offset:416 th:TH_LOAD_NT
    global_load_b128 v[58:61], v[62:63], off offset:448 th:TH_LOAD_NT
    global_load_b128 v[62:65], v[62:63], off offset:480 th:TH_LOAD_NT
    global_load_b128 v[138:141], v70, s[10:11]
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    global_load_b64 v[70:71], v[66:67], off scope:SCOPE_SYS
    s_wait_loadcnt 0x0
    v_cmpx_ne_u32_e32 s12, v71
    s_cbranch_execz .L_08a98
    s_mov_b64 s[6:7], 0
    s_mov_b32 s8, 0
.L_08a5c:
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
    s_cbranch_execnz .L_08a5c
.L_08a98:
    s_or_b32 exec_lo, exec_lo, s5
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
    s_load_b128 s[8:11], s[36:37], 0x368 nv
    v_lshl_or_b32 v194, v215, 11, v68
    v_lshl_or_b32 v68, v215, 6, v69
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[66:67], s[8:9], v[194:195]
    v_add_nc_u64_e32 v[126:127], v[66:67], v[206:207]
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
    v_cmpx_gt_u32_e32 16, v197
    s_cbranch_execz .L_08c2c
    v_lshl_or_b32 v2, v1, 4, v197
    v_mad_u32_u24 v3, v2, 20, 0
    v_mad_u32_u24 v2, v2, 20, 4
    ds_store_2addr_b32 v3, v130, v131 offset1:1
    ds_store_2addr_b32 v3, v132, v133 offset0:2 offset1:3
    ds_store_b32 v2, v134 offset:12
.L_08c2c:
    s_or_b32 exec_lo, exec_lo, s5
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
.L_08c3c:
    v_lshlrev_b32_e32 v35, 1, v196
    v_bfe_i32 v41, v196, 30, 1
    s_or_b32 s16, s20, 0x80000000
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
    v_cmp_gt_i32_e64 s5, 40, v196
    v_mad_i32_i24 v2, v2, 5, v7
    v_mad_u32 v4, v4, 5, v5
    v_mad_u32 v3, v3, 5, v7
    v_mad_i32_i24 v5, v6, 5, v5
    s_and_b32 s14, s5, s30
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
    s_and_saveexec_b32 s7, s14
    s_cbranch_execz .L_0900c
    v_mad_u32 v2, s82, 40, v196
    s_clause 0x1
.if RANK == 0
    s_load_b128 s[8:11], s[36:37], 0x3a0 nv
    s_load_b64 s[18:19], s[36:37], 0x3b0 nv
    s_mul_i32 s40, s78, 0x50000
.endif
.if RANK == 1
    s_load_b64 s[18:19], s[36:37], 0x398 nv
    s_load_b128 s[8:11], s[36:37], 0x3a8 nv
    s_mul_i32 s12, s78, 0x50000
.endif
.if RANK == 2
    s_load_b128 s[8:11], s[36:37], 0x398 nv
    s_load_b64 s[18:19], s[36:37], 0x3b0 nv
    s_mul_i32 s12, s78, 0x50000
.endif
.if RANK == 3
    s_load_b128 s[8:11], s[36:37], 0x398 nv
    s_load_b64 s[18:19], s[36:37], 0x3a8 nv
    s_mul_i32 s12, s78, 0x50000
.endif
    v_or_b32_e32 v6, v39, v38
.if RANK == 1
    s_or_b32 s40, s12, 0xa000
.endif
.if RANK == 2
    s_add_co_i32 s40, s12, 0x14000
.endif
.if RANK == 3
    s_add_co_i32 s40, s12, 0x1e000
.endif
    v_mov_b32_e32 v7, s16
    v_or_b32_e32 v4, v37, v36
    v_mov_b32_e32 v5, s16
    v_ashrrev_i32_e32 v3, 31, v2
    v_add_nc_u64_e32 v[2:3], s[40:41], v[2:3]
    v_lshl_add_u64 v[2:3], v[2:3], 4, s[64:65]
    s_wait_kmcnt 0x0
.if RANK == 0 || RANK == 2 || RANK == 3
    v_add_nc_u64_e32 v[8:9], s[8:9], v[2:3]
    v_add_nc_u64_e32 v[10:11], s[10:11], v[2:3]
    v_add_nc_u64_e32 v[2:3], s[18:19], v[2:3]
.endif
.if RANK == 1
    v_add_nc_u64_e32 v[8:9], s[18:19], v[2:3]
    v_add_nc_u64_e32 v[10:11], s[8:9], v[2:3]
    v_add_nc_u64_e32 v[2:3], s[10:11], v[2:3]
.endif
    s_clause 0x1
    global_store_b64 v[8:9], v[6:7], off scope:SCOPE_SYS
    global_store_b64 v[8:9], v[4:5], off offset:8 scope:SCOPE_SYS
    s_clause 0x1
    global_store_b64 v[10:11], v[6:7], off scope:SCOPE_SYS
    global_store_b64 v[10:11], v[4:5], off offset:8 scope:SCOPE_SYS
    s_clause 0x1
    global_store_b64 v[2:3], v[6:7], off scope:SCOPE_SYS
    global_store_b64 v[2:3], v[4:5], off offset:8 scope:SCOPE_SYS
.L_0900c:
    s_or_b32 exec_lo, exec_lo, s7
    v_mov_b32_e32 v34, v0
    .p2align 8
    v_cmp_gt_i32_e64 s7, 0, v34
    v_ashrrev_i32_e32 v42, 31, v34
    s_add_nc_u64 s[98:99], s[52:53], 0xea000
    s_or_b32 s97, s20, 0x80000009
    s_and_b32 vcc_lo, exec_lo, s13
    s_add_nc_u64 s[88:89], s[86:87], 0x50000
    s_add_nc_u64 s[12:13], s[86:87], 0x10000
    s_cbranch_vccz .L_09478
    v_add_nc_u32_e32 v2, 0x200, v34
    s_lshl_b32 s10, s82, 1
    s_load_b64 s[8:9], s[84:85], 0x618 nv
    s_add_co_i32 s15, s10, 0xfffffec0
    s_addk_co_i32 s10, 0xfec1
    v_cmp_gt_i32_e32 vcc_lo, 0x280, v2
    s_min_i32 s11, s15, 0x7f
    s_min_i32 s10, s10, 0x7f
    s_mulk_i32 s11, 0x1400
    s_mulk_i32 s10, 0x1400
    v_cndmask_b32_e32 v5, v34, v2, vcc_lo
    v_lshlrev_b32_e32 v2, 3, v34
    v_add_nc_u32_e32 v3, 0x100, v34
    v_lshlrev_b32_e32 v4, 3, v5
    v_add_nc_u32_e32 v6, s11, v2
    v_add_nc_u32_e32 v10, s10, v2
    v_ashrrev_i32_e32 v45, 31, v5
    v_cmp_gt_i32_e32 vcc_lo, 0, v3
    v_add_nc_u32_e32 v14, s11, v4
    v_add_nc_u32_e32 v12, 0x800, v6
    v_add_nc_u32_e32 v16, 0x800, v10
    v_add_nc_u32_e32 v18, s10, v4
    v_ashrrev_i32_e32 v7, 31, v6
    v_ashrrev_i32_e32 v15, 31, v14
    v_ashrrev_i32_e32 v13, 31, v12
    v_ashrrev_i32_e32 v11, 31, v10
    v_ashrrev_i32_e32 v17, 31, v16
    v_ashrrev_i32_e32 v19, 31, v18
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[6:7], v[6:7], 1, s[8:9]
    v_lshl_add_u64 v[12:13], v[12:13], 1, s[8:9]
    v_lshl_add_u64 v[20:21], v[14:15], 1, s[8:9]
    v_lshl_add_u64 v[10:11], v[10:11], 1, s[8:9]
    v_lshl_add_u64 v[26:27], v[16:17], 1, s[8:9]
    v_lshl_add_u64 v[30:31], v[18:19], 1, s[8:9]
    global_load_b128 v[6:9], v[6:7], off th:TH_LOAD_NT
    global_load_b128 v[14:17], v[12:13], off th:TH_LOAD_NT
    global_load_b128 v[18:21], v[20:21], off th:TH_LOAD_NT
    global_load_b128 v[22:25], v[10:11], off th:TH_LOAD_NT
    global_load_b128 v[26:29], v[26:27], off th:TH_LOAD_NT
    global_load_b128 v[30:33], v[30:31], off th:TH_LOAD_NT
    v_lshrrev_b32_e32 v10, 30, v42
    v_ashrrev_i32_e32 v11, 31, v3
    v_lshlrev_b32_e32 v12, 4, v34
    v_lshlrev_b32_e32 v13, 4, v5
    v_lshrrev_b32_e32 v45, 30, v45
    v_add_nc_u32_e32 v10, v34, v10
    v_lshrrev_b32_e32 v11, 30, v11
    v_add_nc_u32_e32 v43, 0x3000, v12
    v_add_nc_u32_e32 v47, 0x3000, v13
    v_add_nc_u32_e32 v45, v5, v45
    v_ashrrev_i32_e32 v46, 2, v10
    v_and_b32_e32 v10, -4, v10
    v_add_nc_u32_e32 v11, v3, v11
    v_add_nc_u32_e32 v44, 0x5810, v12
    v_add_nc_u32_e32 v48, 0x5810, v13
    v_cmp_gt_i32_e64 s9, 0, v5
    v_cmp_ne_u32_e64 s8, v34, v10
    v_and_b32_e32 v10, -4, v11
    s_wait_loadcnt 0x5
    ds_store_b128 v43, v[6:9]
    s_wait_loadcnt 0x4
    ds_store_b128 v43, v[14:17] offset:4096
    s_wait_loadcnt 0x3
    ds_store_b128 v47, v[18:21]
    s_wait_loadcnt 0x2
    ds_store_b128 v44, v[22:25]
    s_wait_loadcnt 0x1
    ds_store_b128 v44, v[26:29] offset:4096
    s_wait_loadcnt 0x0
    ds_store_b128 v48, v[30:33]
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_and_b32_e32 v7, -4, v45
    v_cmp_ne_u32_e64 s10, v3, v10
    s_and_b32 s8, s7, s8
    v_ashrrev_i32_e32 v8, 2, v11
    v_subrev_co_ci_u32_e64 v6, null, 0, v46, s8
    v_cmp_ne_u32_e64 s8, v5, v7
    v_ashrrev_i32_e32 v5, 2, v45
    s_and_b32 vcc_lo, vcc_lo, s10
    v_subrev_co_ci_u32_e64 v8, null, 0, v8, vcc_lo
    s_and_b32 vcc_lo, s9, s8
    v_subrev_co_ci_u32_e64 v10, null, 0, v5, vcc_lo
    s_barrier_wait 1
    global_load_b64 v[14:15], v6, s[98:99] scale_offset scope:SCOPE_SYS
    global_load_b64 v[16:17], v8, s[98:99] scale_offset scope:SCOPE_SYS
    global_load_b64 v[18:19], v10, s[98:99] scale_offset scope:SCOPE_SYS
    s_wait_loadcnt 0x2
    v_cmp_ne_u32_e32 vcc_lo, s97, v15
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e64 s8, s97, v17
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e64 s9, s97, v19
    s_or_b32 s8, vcc_lo, s8
    s_or_b32 s8, s8, s9
    s_and_saveexec_b32 s18, s8
    s_cbranch_execz .L_09484
    v_ashrrev_i32_e32 v7, 31, v6
    v_ashrrev_i32_e32 v9, 31, v8
    v_ashrrev_i32_e32 v11, 31, v10
    s_mov_b64 s[10:11], 0
    s_mov_b32 s19, 0
    v_lshl_add_u64 v[6:7], v[6:7], 3, s[98:99]
    v_lshl_add_u64 v[8:9], v[8:9], 3, s[98:99]
    v_lshl_add_u64 v[10:11], v[10:11], 3, s[98:99]
.L_093d8:
    v_cmp_gt_u64_e64 s8, 0x1388, s[10:11]
    s_sleep 1
    s_and_b32 vcc_lo, exec_lo, s8
    s_cbranch_vccz .L_09464
.L_093f0:
    global_load_b64 v[14:15], v[6:7], off scope:SCOPE_SYS
    global_load_b64 v[16:17], v[8:9], off scope:SCOPE_SYS
    global_load_b64 v[18:19], v[10:11], off scope:SCOPE_SYS
    v_cmp_lt_u64_e64 s24, 0x8f0d17e, s[10:11]
    s_add_nc_u64 s[10:11], s[10:11], 1
    s_wait_loadcnt 0x2
    v_cmp_eq_u32_e32 vcc_lo, s97, v15
    s_wait_loadcnt 0x1
    v_cmp_eq_u32_e64 s8, s97, v17
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e64 s9, s97, v19
    s_and_b32 s8, vcc_lo, s8
    s_and_b32 s8, s8, s9
    s_or_b32 s8, s24, s8
    s_and_b32 s8, exec_lo, s8
    s_or_b32 s19, s8, s19
    s_and_not1_b32 exec_lo, exec_lo, s19
    s_cbranch_execnz .L_093d8
    s_branch .L_09484
.L_09464:
    s_sleep 0x7f
    s_sleep 0x7f
    s_sleep 0x7f
    s_sleep 0x7f
    s_branch .L_093f0
.L_09478:
    s_mov_b32 s18, 0
    s_cbranch_execnz .L_09df8
    s_branch .L_0a880
.L_09484:
    s_or_b32 exec_lo, exec_lo, s18
    v_lshlrev_b32_e32 v6, 3, v3
    v_add_nc_u32_e32 v8, 0x1400, v2
    v_add_nc_u32_e32 v10, 0x1c00, v2
    v_ashrrev_i32_e32 v3, 31, v2
    v_ashrrev_i32_e32 v5, 31, v4
    v_ashrrev_i32_e32 v7, 31, v6
    v_ashrrev_i32_e32 v9, 31, v8
    v_ashrrev_i32_e32 v11, 31, v10
    v_lshl_add_u64 v[14:15], v[2:3], 1, s[88:89]
    v_lshl_add_u64 v[18:19], v[4:5], 1, s[88:89]
    v_lshl_add_u64 v[16:17], v[6:7], 1, s[88:89]
    v_lshl_add_u64 v[22:23], v[8:9], 1, s[88:89]
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
    v_lshl_add_u64 v[10:11], v[10:11], 1, s[88:89]
    global_load_b128 v[6:9], v[14:15], off
    global_load_b128 v[14:17], v[16:17], off
    global_load_b128 v[18:21], v[18:19], off
    global_load_b128 v[22:25], v[22:23], off
    global_load_b128 v[26:29], v[10:11], off
    v_add_nc_u32_e32 v10, 0x1400, v4
    v_add_nc_u32_e32 v30, 0x2800, v2
    v_add_nc_u32_e32 v32, 0x3000, v2
    v_add_nc_u32_e32 v44, 0x2800, v4
    v_add_nc_u32_e32 v46, 0x3c00, v2
    v_ashrrev_i32_e32 v11, 31, v10
    v_ashrrev_i32_e32 v31, 31, v30
    v_ashrrev_i32_e32 v33, 31, v32
    v_ashrrev_i32_e32 v45, 31, v44
    v_ashrrev_i32_e32 v47, 31, v46
    v_lshl_add_u64 v[10:11], v[10:11], 1, s[88:89]
    v_lshl_add_u64 v[48:49], v[30:31], 1, s[88:89]
    v_lshl_add_u64 v[50:51], v[32:33], 1, s[88:89]
    v_lshl_add_u64 v[44:45], v[44:45], 1, s[88:89]
    v_lshl_add_u64 v[58:59], v[46:47], 1, s[88:89]
    global_load_b128 v[30:33], v[10:11], off
    global_load_b128 v[46:49], v[48:49], off
    global_load_b128 v[50:53], v[50:51], off
    global_load_b128 v[54:57], v[44:45], off
    global_load_b128 v[58:61], v[58:59], off
    v_add_nc_u32_e32 v10, 0x4400, v2
    v_add_nc_u32_e32 v44, 0x3c00, v4
    v_add_nc_u32_e32 v62, 0x5000, v2
    v_add_nc_u32_e32 v2, 0x5800, v2
    v_add_nc_u32_e32 v4, 0x5000, v4
    v_ashrrev_i32_e32 v11, 31, v10
    v_ashrrev_i32_e32 v45, 31, v44
    v_ashrrev_i32_e32 v63, 31, v62
    v_ashrrev_i32_e32 v3, 31, v2
    v_ashrrev_i32_e32 v5, 31, v4
    v_lshl_add_u64 v[10:11], v[10:11], 1, s[88:89]
    v_lshl_add_u64 v[44:45], v[44:45], 1, s[88:89]
    v_lshl_add_u64 v[66:67], v[62:63], 1, s[88:89]
    v_lshl_add_u64 v[70:71], v[2:3], 1, s[88:89]
    v_lshl_add_u64 v[74:75], v[4:5], 1, s[88:89]
    global_load_b128 v[2:5], v[10:11], off
    global_load_b128 v[62:65], v[44:45], off
    global_load_b128 v[66:69], v[66:67], off
    global_load_b128 v[70:73], v[70:71], off
    global_load_b128 v[74:77], v[74:75], off
    v_lshrrev_b32_e32 v10, 27, v42
    v_add_nc_u32_e32 v45, 0xd040, v12
    v_add_nc_u32_e32 v82, 0xd040, v13
    v_add_nc_u32_e32 v83, 0xf850, v12
    v_add_nc_u32_e32 v84, 0xf850, v13
    v_add_nc_u32_e32 v11, v34, v10
    v_add_nc_u32_e32 v85, 0x12060, v12
    v_add_nc_u32_e32 v88, 0x12060, v13
    v_add_nc_u32_e32 v89, 0x14870, v12
    v_add_nc_u32_e32 v90, 0x14870, v13
    v_and_b32_e32 v44, 0xffffffe0, v11
    v_ashrrev_i32_e32 v11, 5, v11
    v_add_nc_u32_e32 v12, 0x17080, v12
    v_add_nc_u32_e32 v13, 0x17080, v13
    s_add_nc_u64 s[10:11], s[86:87], 0x10000
    v_sub_nc_u32_e32 v43, v34, v44
    v_cmp_ne_u32_e32 vcc_lo, v34, v44
    v_ashrrev_i32_e32 v78, 31, v43
    s_and_b32 s8, s7, vcc_lo
    v_cmp_gt_i32_e64 s9, 0, v43
    v_cndmask_b32_e64 v86, 0, 1, s8
    s_wait_loadcnt 0xe
    ds_store_b128 v45, v[6:9]
    s_wait_loadcnt 0xd
    ds_store_b128 v45, v[14:17] offset:4096
    s_wait_loadcnt 0xc
    ds_store_b128 v82, v[18:21]
    s_wait_loadcnt 0xb
    ds_store_b128 v83, v[22:25]
    s_wait_loadcnt 0xa
    ds_store_b128 v83, v[26:29] offset:4096
    s_wait_loadcnt 0x9
    ds_store_b128 v84, v[30:33]
    s_wait_loadcnt 0x8
    ds_store_b128 v85, v[46:49]
    s_wait_loadcnt 0x7
    ds_store_b128 v85, v[50:53] offset:4096
    s_wait_loadcnt 0x6
    ds_store_b128 v88, v[54:57]
    s_wait_loadcnt 0x5
    ds_store_b128 v89, v[58:61]
    s_wait_loadcnt 0x4
    ds_store_b128 v89, v[2:5] offset:4096
    s_wait_loadcnt 0x3
    ds_store_b128 v90, v[62:65]
    s_wait_loadcnt 0x2
    ds_store_b128 v12, v[66:69]
    s_wait_loadcnt 0x1
    ds_store_b128 v12, v[70:73] offset:4096
    s_wait_loadcnt 0x0
    ds_store_b128 v13, v[74:77]
    v_lshrrev_b32_e32 v10, 28, v78
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_add_nc_u32_e32 v79, v43, v10
    v_and_b32_e32 v80, -16, v79
    v_sub_nc_u32_e32 v81, v43, v80
    s_barrier_wait 1
    v_bfe_i32 v10, v81, 0, 8
    v_cmp_gt_i32_e32 vcc_lo, 0, v81
    v_lshrrev_b16 v10.l, 7, v10.l
    v_and_b16 v10.l, 0xff, v10.l
    v_lshrrev_b16 v10.h, 6, v10.l op_sel:[0,0,1]
    v_add_nc_u16 v44.l, v81.l, v10.h op_sel:[0,1,0]
    v_bfe_i32 v87, v44, 0, 8
    v_sub_nc_u32_e32 v44, v11, v86
    v_lshlrev_b32_e32 v86, 8, v43
    v_mov_b16_e32 v11.l, v87.l
    v_min_i32_e32 v87, 4, v44
    v_ashrrev_i16 v11.l, 2, v11.l
    v_lshl_add_u32 v2, v87, 5, v86
    v_bfe_i32 v3, v11, 0, 16
    v_or_b32_e32 v4, 25, v2
    v_add_nc_u32_e32 v5, 0x2019, v2
    v_add_nc_u32_e32 v6, 0x4019, v2
    v_add_nc_u32_e32 v7, 0x6019, v2
    v_add_nc_u32_e32 v2, 0x8019, v2
    global_load_b32 v45, v4, s[10:11] scale_offset
    global_load_b32 v46, v5, s[10:11] scale_offset
    global_load_b32 v47, v6, s[10:11] scale_offset
    global_load_b32 v48, v7, s[10:11] scale_offset
    global_load_b32 v49, v2, s[10:11] scale_offset
    v_lshlrev_b32_e32 v3, 2, v3
    v_lshrrev_b16 v2.l, 5, v10.l
    v_lshrrev_b32_e32 v5, 30, v78
    v_lshrrev_b32_e32 v6, 29, v78
    v_cmp_ne_u32_e64 s8, v81, v3
    v_add_nc_u16 v4.l, v81.l, v2.l
    v_add_nc_u32_e32 v5, v43, v5
    v_add_nc_u32_e32 v6, v43, v6
    s_and_b32 s8, vcc_lo, s8
    v_cndmask_b32_e64 v3, 0, 1, s8
    v_cmp_ne_u32_e64 s8, v43, v80
    v_and_b32_e32 v5, -4, v5
    v_and_b32_e32 v6, -8, v6
    v_sub_nc_u16 v2.l, v11.l, v3.l
    v_bfe_i32 v3, v4, 0, 8
    v_ashrrev_i32_e32 v4, 4, v79
    s_and_b32 s8, s9, s8
    v_sub_nc_u32_e32 v5, v43, v5
    v_lshrrev_b16 v2.h, 15, v2.l op_sel:[0,0,1]
    v_ashrrev_i16 v3.l, 3, v3.l
    v_subrev_co_ci_u32_e64 v4, null, 0, v4, s8
    v_sub_nc_u32_e32 v6, v43, v6
    v_add_nc_u16 v2.h, v2.l, v2.h op_sel:[0,1,1]
    v_bfe_i32 v3, v3, 0, 16
    v_lshlrev_b32_e32 v4, 4, v4
    v_min_i32_e32 v5, 1, v5
    v_min_i32_e32 v6, 4, v6
    v_and_b16 v2.h, 0xfe, v2.h op_sel:[0,1,1]
    v_lshlrev_b32_e32 v7, 3, v3
    v_mad_u32 v4, 0x280, v44, v4
    v_mad_u32 v5, v5, s60, 0x3000
    v_mad_u32 v6, v6, s60, 0xd040
    v_sub_nc_u16 v2.l, v2.l, v2.h op_sel:[0,1,0]
    v_cmp_ne_u32_e64 s8, v81, v7
    v_bfe_i32 v2, v2, 0, 8
    s_and_b32 vcc_lo, vcc_lo, s8
    s_mov_b32 s8, exec_lo
    v_subrev_co_ci_u32_e64 v3, null, 0, v3, vcc_lo
    v_mad_i32_i24 v2, 0x140, v2, v4
    v_mad_i32_i24 v3, 0x140, v3, v4
    v_lshl_add_u32 v66, v2, 1, v5
    v_lshl_add_u32 v74, v3, 1, v6
    ds_load_b128 v[10:13], v66
    ds_load_b128 v[14:17], v66 offset:16
    ds_load_b128 v[18:21], v74
    ds_load_b128 v[22:25], v74 offset:16
    s_wait_dscnt 0x0
    v_wmma_f32_16x16x32_bf16 v[2:9], v[10:17], v[18:25], 0
    ds_load_b128 v[22:25], v66 offset:80
    ds_load_b128 v[18:21], v66 offset:64
    ds_load_b128 v[30:33], v74 offset:80
    ds_load_b128 v[26:29], v74 offset:64
    s_wait_dscnt 0x0
    v_wmma_f32_16x16x32_bf16 v[10:17], v[18:25], v[26:33], 0
    ds_load_b128 v[30:33], v66 offset:144
    ds_load_b128 v[26:29], v66 offset:128
    ds_load_b128 v[54:57], v74 offset:144
    ds_load_b128 v[50:53], v74 offset:128
    s_wait_dscnt 0x0
    v_wmma_f32_16x16x32_bf16 v[18:25], v[26:33], v[50:57], 0
    ds_load_b128 v[54:57], v66 offset:208
    ds_load_b128 v[50:53], v66 offset:192
    ds_load_b128 v[62:65], v74 offset:208
    ds_load_b128 v[58:61], v74 offset:192
    s_wait_dscnt 0x0
    v_wmma_f32_16x16x32_bf16 v[26:33], v[50:57], v[58:65], 0
    ds_load_b128 v[54:57], v66 offset:272
    ds_load_b128 v[50:53], v66 offset:256
    ds_load_b128 v[62:65], v74 offset:272
    ds_load_b128 v[58:61], v74 offset:256
    s_wait_dscnt 0x0
    v_wmma_f32_16x16x32_bf16 v[2:9], v[50:57], v[58:65], v[2:9]
    ds_load_b128 v[54:57], v66 offset:336
    ds_load_b128 v[50:53], v66 offset:320
    ds_load_b128 v[62:65], v74 offset:336
    ds_load_b128 v[58:61], v74 offset:320
    s_wait_dscnt 0x0
    v_wmma_f32_16x16x32_bf16 v[10:17], v[50:57], v[58:65], v[10:17]
    ds_load_b128 v[54:57], v66 offset:400
    ds_load_b128 v[50:53], v66 offset:384
    ds_load_b128 v[62:65], v74 offset:400
    ds_load_b128 v[58:61], v74 offset:384
    s_wait_dscnt 0x0
    v_wmma_f32_16x16x32_bf16 v[18:25], v[50:57], v[58:65], v[18:25]
    ds_load_b128 v[54:57], v66 offset:528
    ds_load_b128 v[50:53], v66 offset:512
    ds_load_b128 v[62:65], v74 offset:528
    ds_load_b128 v[58:61], v74 offset:512
    s_wait_dscnt 0x0
    v_wmma_f32_16x16x32_bf16 v[2:9], v[50:57], v[58:65], v[2:9]
    ds_load_b128 v[54:57], v66 offset:592
    ds_load_b128 v[50:53], v66 offset:576
    ds_load_b128 v[62:65], v74 offset:592
    ds_load_b128 v[58:61], v74 offset:576
    ds_load_b128 v[70:73], v66 offset:464
    ds_load_b128 v[66:69], v66 offset:448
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
    v_cmpx_gt_i32_e32 5, v43
    s_cbranch_execz .L_09bf4
    v_pk_add_f32 v[2:3], v[2:3], v[10:11]
    v_lshlrev_b32_e32 v6, 6, v44
    v_lshlrev_b32_e32 v7, 2, v43
    v_pk_add_f32 v[2:3], v[18:19], v[2:3]
    v_add3_u32 v8, 0x1000, v7, v6
    v_pk_add_f32 v[2:3], v[26:27], v[2:3]
    v_pk_add_f32 v[2:3], v[2:3], v[4:5]
    v_add3_u32 v4, v7, v6, 0x1000
    ds_store_b32 v8, v2
    ds_store_b32 v4, v3 offset:32
.L_09bf4:
    s_or_b32 exec_lo, exec_lo, s8
    s_mov_b32 s8, exec_lo
    v_cmpx_gt_i32_e32 5, v44
    s_cbranch_execz .L_09c90
    s_wait_loadcnt 0x4
    v_add_f32_e32 v2, 0, v45
    v_cmp_eq_u32_e32 vcc_lo, 0, v43
    s_wait_loadcnt 0x3
    v_add_f32_e32 v2, v2, v46
    s_wait_loadcnt 0x2
    v_add_f32_e32 v2, v2, v47
    s_wait_loadcnt 0x1
    v_add_f32_e32 v2, v2, v48
    s_wait_loadcnt 0x0
    v_add_f32_e32 v2, v2, v49
    v_permlanex16_b32 v3, v2, s34, 0xfedcba98
    v_add_f32_e32 v2, v2, v3
    v_add_f32_dpp v2, v2, v2 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v2, v2, v2 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v2, v2, v2 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v3, v2 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_09c90
    v_add_f32_e32 v2, v2, v3
    v_lshl_add_u32 v3, v44, 2, 0
    v_mul_f32_e32 v2, 0x394ccccd, v2
    v_add_f32_e32 v2, 0x1e3ce508, v2
    v_rsq_f32_e32 v2, v2
    ds_store_b32 v3, v2 offset:6144
.L_09c90:
    s_or_b32 exec_lo, exec_lo, s8
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_mov_b32 s8, 0
    s_mov_b32 s18, 0
    s_mov_b32 s9, exec_lo
    s_barrier_wait 1
    v_cmpx_gt_i32_e32 10, v34
    s_cbranch_execz .L_09dec
    v_lshrrev_b32_e32 v2, 31, v34
    s_mov_b32 s10, 0
    s_mov_b32 s11, exec_lo
    v_add_nc_u32_e32 v8, v34, v2
    v_and_b32_e32 v2, -2, v8
    v_sub_nc_u32_e32 v7, v34, v2
    v_add_nc_u32_e32 v6, s15, v7
    v_cmpx_gt_i32_e32 0x80, v6
    s_xor_b32 s11, exec_lo, s11
    s_cbranch_execz .L_09de4
    v_ashrrev_i32_e32 v2, 1, v8
    s_mov_b32 s10, exec_lo
    v_lshlrev_b32_e32 v3, 1, v2
    v_cmp_ne_u32_e32 vcc_lo, v34, v3
    s_and_b32 s7, s7, vcc_lo
    v_cndmask_b32_e64 v3, 0, 1, s7
    s_mov_b32 s7, 0x3fb8aa3b
    v_sub_nc_u32_e32 v10, v2, v3
    v_lshlrev_b32_e32 v2, 5, v7
    v_lshlrev_b32_e32 v7, 2, v10
    v_add3_u32 v2, v2, v7, 0
    v_add_nc_u32_e32 v11, 0x1000, v2
    ds_load_2addr_b32 v[2:3], v11 offset1:16
    ds_load_2addr_b32 v[4:5], v11 offset0:32 offset1:48
    ds_load_2addr_b32 v[8:9], v11 offset0:64 offset1:80
    s_wait_dscnt 0x2
    v_add_f32_e32 v2, 0, v2
    v_add_f32_e32 v2, v2, v3
    s_wait_dscnt 0x1
    v_add_f32_e32 v4, v2, v4
    ds_load_2addr_b32 v[2:3], v11 offset0:96 offset1:112
    v_add_f32_e32 v4, v4, v5
    v_add_nc_u32_e32 v5, 0, v7
    s_wait_dscnt 0x1
    v_add_f32_e32 v4, v4, v8
    ds_load_b32 v5, v5 offset:6144
    v_add_f32_e32 v4, v4, v9
    s_wait_dscnt 0x1
    v_add_f32_e32 v2, v4, v2
    v_add_f32_e32 v2, v2, v3
    s_wait_dscnt 0x0
    v_fma_mixlo_bf16 v3, v2, v5, neg(0)
    v_mul_f32_e32 v2, v2, v5
    v_fma_mix_f32_bf16 v4, v3, s7, neg(0) op_sel_hi:[1,0,0]
    v_lshlrev_b32_e32 v3, 16, v3
    v_cmp_lt_f32_e32 vcc_lo, 0x41a08000, v2
    s_or_b32 s7, s20, 0x80000001
    v_exp_f32_e32 v4, v4
    v_nop
    v_add_f32_e32 v4, 1.0, v4
    v_log_f32_e32 v4, v4
    v_nop
    v_mul_f32_e32 v5, 0x3f317218, v4
    v_lshl_add_u32 v4, v10, 7, v6
    v_cndmask_b32_e32 v2, v5, v3, vcc_lo
    v_ashrrev_i32_e32 v5, 31, v4
    v_mov_b32_e32 v3, s7
    v_sqrt_f32_e32 v2, v2
    v_lshl_add_u64 v[4:5], v[4:5], 3, s[86:87]
.L_09de4:
    s_or_b32 exec_lo, exec_lo, s11
    s_and_b32 s18, s10, exec_lo
.L_09dec:
    s_or_b32 exec_lo, exec_lo, s9
    s_and_b32 vcc_lo, exec_lo, s8
    s_cbranch_vccz .L_0a880
.L_09df8:
    s_mov_b32 s7, exec_lo
    v_cmpx_eq_u32_e32 64, v34
    s_cbranch_execz .L_09e74
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    global_load_b32 v2, v195, s[42:43] offset:452 scope:SCOPE_DEV
    s_wait_loadcnt 0x0
    v_cmp_lt_i32_e32 vcc_lo, 0, v2
    s_cbranch_vccnz .L_09e64
    s_mov_b64 s[8:9], 0
.L_09e30:
    s_sleep 1
    global_load_b32 v2, v195, s[42:43] offset:452 scope:SCOPE_DEV
    v_cmp_gt_u64_e64 s10, 0x8f0d17f, s[8:9]
    s_add_nc_u64 s[8:9], s[8:9], 1
    s_wait_loadcnt 0x0
    v_cmp_gt_i32_e32 vcc_lo, 1, v2
    s_and_b32 s10, s10, vcc_lo
    s_and_b32 vcc_lo, exec_lo, s10
    s_cbranch_vccnz .L_09e30
.L_09e64:
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
.L_09e74:
    s_or_b32 exec_lo, exec_lo, s7
    v_lshrrev_b32_e32 v2, 27, v42
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_cmp_gt_i32_e32 vcc_lo, 0, v34
    v_add_nc_u32_e32 v2, v34, v2
    v_and_b32_e32 v3, 0xffffffe0, v2
    v_ashrrev_i32_e32 v2, 5, v2
    v_cmp_ne_u32_e64 s7, v34, v3
    v_sub_nc_u32_e32 v25, v34, v3
    s_barrier_wait 1
    s_and_b32 vcc_lo, vcc_lo, s7
    s_clause 0x1
    s_load_b128 s[8:11], s[36:37], 0x10 nv
    s_load_b64 s[26:27], s[36:37], 0x20 nv
    v_subrev_co_ci_u32_e64 v24, null, 0, v2, vcc_lo
    v_lshl_add_u32 v2, s82, 5, v25
    s_load_b64 s[24:25], s[36:37], 0x108 nv
    v_min_i32_e32 v26, 4, v24
    v_mad_u32 v2, 0x5000, v26, v2
    v_lshlrev_b32_e32 v3, 2, v26
    v_lshlrev_b32_e32 v5, 4, v26
    v_add_nc_u32_e32 v6, 0x1400, v2
    v_add_nc_u32_e32 v8, 0x2800, v2
    v_add_nc_u32_e32 v4, 0x3c00, v2
    s_wait_kmcnt 0x0
    s_clause 0x7
    global_load_b32 v31, v3, s[8:9] scale_offset
    global_load_b32 v29, v3, s[8:9] offset:4 scale_offset
    global_load_b32 v28, v3, s[8:9] offset:8 scale_offset
    global_load_b32 v27, v3, s[8:9] offset:12 scale_offset
    global_load_b32 v52, v3, s[10:11] offset:12 scale_offset
    global_load_b32 v54, v3, s[10:11] offset:8 scale_offset
    global_load_b32 v55, v3, s[10:11] offset:4 scale_offset
    global_load_b32 v56, v3, s[10:11] scale_offset
    global_load_u16 v43, v2, s[24:25] scale_offset
    global_load_u16 v33, v6, s[24:25] scale_offset

// ==== attention: output product B ====
    global_load_u16 v32, v8, s[24:25] scale_offset
    global_load_u16 v30, v4, s[24:25] scale_offset
    s_clause 0x5
    global_load_b32 v60, v5, s[26:27] scale_offset
    global_load_b32 v58, v5, s[26:27] offset:4 scale_offset
    global_load_b32 v57, v5, s[26:27] offset:8 scale_offset
    global_load_b32 v44, v5, s[26:27] offset:12 scale_offset
    global_load_b32 v61, v5, s[26:27] offset:16 scale_offset
    global_load_b32 v59, v5, s[26:27] offset:20 scale_offset
    s_wait_loadcnt 0x14
    s_clause 0x3
    global_load_b32 v47, v5, s[26:27] offset:24 scale_offset
    global_load_b32 v45, v5, s[26:27] offset:28 scale_offset
    global_load_b32 v62, v5, s[26:27] offset:32 scale_offset
    global_load_b32 v50, v5, s[26:27] offset:36 scale_offset
    s_wait_loadcnt 0x17
    s_clause 0x3
    global_load_b32 v48, v5, s[26:27] offset:40 scale_offset
    global_load_b32 v46, v5, s[26:27] offset:44 scale_offset
    global_load_b32 v53, v5, s[26:27] offset:48 scale_offset
    global_load_b32 v51, v5, s[26:27] offset:52 scale_offset
    s_wait_loadcnt 0x1a
    s_clause 0x1
    global_load_b32 v49, v5, s[26:27] offset:56 scale_offset
    global_load_b32 v42, v5, s[26:27] offset:60 scale_offset
    s_and_saveexec_b32 s19, s14
    s_cbranch_execz .L_0a424
.if RANK == 0
    s_load_b64 s[10:11], s[36:37], 0x398 nv
.endif
.if RANK == 1
    s_load_b64 s[10:11], s[36:37], 0x3a0 nv
.endif
.if RANK == 2
    s_load_b64 s[10:11], s[36:37], 0x3a8 nv
.endif
.if RANK == 3
    s_load_b64 s[10:11], s[36:37], 0x3b0 nv
.endif
    v_mad_u32 v10, s82, 40, v196
    s_mul_i32 s40, s78, 0x50000
    v_ashrrev_i32_e32 v11, 31, v10
    v_add_nc_u64_e32 v[10:11], s[40:41], v[10:11]
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[8:9], s[10:11], s[64:65]
    v_lshl_add_u64 v[22:23], v[10:11], 4, s[8:9]
    s_clause 0x5
.if RANK == 0
    global_load_b64 v[18:19], v[22:23], off offset:655360 scope:SCOPE_SYS
    global_load_b64 v[12:13], v[22:23], off offset:655368 scope:SCOPE_SYS
    global_load_b64 v[20:21], v[22:23], off offset:1310720 scope:SCOPE_SYS
    global_load_b64 v[14:15], v[22:23], off offset:1310728 scope:SCOPE_SYS
    global_load_b64 v[16:17], v[22:23], off offset:1966080 scope:SCOPE_SYS
    global_load_b64 v[10:11], v[22:23], off offset:1966088 scope:SCOPE_SYS
.endif
.if RANK == 1
    global_load_b64 v[18:19], v[22:23], off scope:SCOPE_SYS
    global_load_b64 v[12:13], v[22:23], off offset:8 scope:SCOPE_SYS
    global_load_b64 v[20:21], v[22:23], off offset:1310720 scope:SCOPE_SYS
    global_load_b64 v[14:15], v[22:23], off offset:1310728 scope:SCOPE_SYS
    global_load_b64 v[16:17], v[22:23], off offset:1966080 scope:SCOPE_SYS
    global_load_b64 v[10:11], v[22:23], off offset:1966088 scope:SCOPE_SYS
.endif
.if RANK == 2
    global_load_b64 v[18:19], v[22:23], off scope:SCOPE_SYS
    global_load_b64 v[12:13], v[22:23], off offset:8 scope:SCOPE_SYS
    global_load_b64 v[20:21], v[22:23], off offset:655360 scope:SCOPE_SYS
    global_load_b64 v[14:15], v[22:23], off offset:655368 scope:SCOPE_SYS
    global_load_b64 v[16:17], v[22:23], off offset:1966080 scope:SCOPE_SYS
    global_load_b64 v[10:11], v[22:23], off offset:1966088 scope:SCOPE_SYS
.endif
.if RANK == 3
    global_load_b64 v[18:19], v[22:23], off scope:SCOPE_SYS
    global_load_b64 v[12:13], v[22:23], off offset:8 scope:SCOPE_SYS
    global_load_b64 v[20:21], v[22:23], off offset:655360 scope:SCOPE_SYS
    global_load_b64 v[14:15], v[22:23], off offset:655368 scope:SCOPE_SYS
    global_load_b64 v[16:17], v[22:23], off offset:1310720 scope:SCOPE_SYS
    global_load_b64 v[10:11], v[22:23], off offset:1310728 scope:SCOPE_SYS
.endif
    s_wait_loadcnt 0x5
    v_cmp_ne_u32_e32 vcc_lo, s16, v19
    s_wait_loadcnt 0x4
    v_cmp_ne_u32_e64 s7, s16, v13
    s_wait_loadcnt 0x3
    v_cmp_ne_u32_e64 s8, s16, v21
    s_wait_loadcnt 0x2
    v_cmp_ne_u32_e64 s9, s16, v15
    s_or_b32 s7, vcc_lo, s7
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e32 vcc_lo, s16, v17
    s_or_b32 s8, s7, s8
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e64 s7, s16, v11
    s_or_b32 s8, s8, s9
    s_or_b32 s8, s8, vcc_lo
    s_or_b32 s8, s8, s7
    s_mov_b32 s7, 0
    s_and_saveexec_b32 s31, s8
    s_cbranch_execz .L_0a2dc
.if RANK == 0
    v_add_nc_u64_e32 v[22:23], 0xa0000, v[22:23]
.endif
    s_add_nc_u64 s[8:9], s[10:11], 0x1800000
    s_mov_b64 s[24:25], 0
    s_mov_b64 s[14:15], 1
    s_mov_b32 s35, 0
    s_mov_b64 s[26:27], 0
.L_0a180:
    s_and_b64 s[28:29], s[14:15], 0xff
    s_sleep 0
    s_wait_kmcnt 0x0
    s_or_b64 s[46:47], s[28:29], s[26:27]
    s_cbranch_scc0 .L_0a294
    s_cmp_lg_u64 s[28:29], 0
    s_cbranch_scc0 .L_0a2a0
.L_0a1a0:
    v_cmp_gt_i64_e64 s7, 0x3e9, s[14:15]
    s_mov_b32 s28, -1
    s_and_b32 vcc_lo, exec_lo, s7
    s_cbranch_vccz .L_0a2b0
.L_0a1b8:
    s_clause 0x5
    global_load_b64 v[18:19], v[22:23], off scope:SCOPE_SYS
    global_load_b64 v[12:13], v[22:23], off offset:8 scope:SCOPE_SYS
.if RANK == 0 || RANK == 3
    global_load_b64 v[20:21], v[22:23], off offset:655360 scope:SCOPE_SYS
    global_load_b64 v[14:15], v[22:23], off offset:655368 scope:SCOPE_SYS
    global_load_b64 v[16:17], v[22:23], off offset:1310720 scope:SCOPE_SYS
    global_load_b64 v[10:11], v[22:23], off offset:1310728 scope:SCOPE_SYS
.endif
.if RANK == 1
    global_load_b64 v[20:21], v[22:23], off offset:1310720 scope:SCOPE_SYS
    global_load_b64 v[14:15], v[22:23], off offset:1310728 scope:SCOPE_SYS
    global_load_b64 v[16:17], v[22:23], off offset:1966080 scope:SCOPE_SYS
    global_load_b64 v[10:11], v[22:23], off offset:1966088 scope:SCOPE_SYS
.endif
.if RANK == 2
    global_load_b64 v[20:21], v[22:23], off offset:655360 scope:SCOPE_SYS
    global_load_b64 v[14:15], v[22:23], off offset:655368 scope:SCOPE_SYS
    global_load_b64 v[16:17], v[22:23], off offset:1966080 scope:SCOPE_SYS
    global_load_b64 v[10:11], v[22:23], off offset:1966088 scope:SCOPE_SYS
.endif
    v_cmp_gt_i64_e64 s29, 0x77359400, s[24:25]
    s_add_nc_u64 s[14:15], s[14:15], 1
    s_wait_loadcnt 0x5
    v_cmp_ne_u32_e32 vcc_lo, s16, v19
    s_wait_loadcnt 0x4
    v_cmp_ne_u32_e64 s7, s16, v13
    s_or_b32 s7, vcc_lo, s7
    s_wait_loadcnt 0x3
    v_cmp_ne_u32_e32 vcc_lo, s16, v21
    s_or_b32 s7, s7, vcc_lo
    s_wait_loadcnt 0x2
    v_cmp_ne_u32_e32 vcc_lo, s16, v15
    s_or_b32 s7, s7, vcc_lo
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e32 vcc_lo, s16, v17
    s_or_b32 s7, s7, vcc_lo
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s16, v11
    s_or_b32 s7, s7, vcc_lo
    s_and_b32 s29, s29, s7
    s_and_b32 s29, s28, s29
    s_xor_b32 s29, s29, -1
    s_and_b32 s29, exec_lo, s29
    s_or_b32 s35, s29, s35
    s_and_not1_b32 s29, s40, exec_lo
    s_and_b32 s28, s28, exec_lo
    s_and_b32 s7, s7, exec_lo
    s_or_b32 s40, s29, s28
    s_and_not1_b32 s28, s44, exec_lo
    s_or_b32 s44, s28, s7
    s_and_not1_b32 exec_lo, exec_lo, s35
    s_cbranch_execnz .L_0a180
    s_branch .L_0a2d0
.L_0a294:
    s_sendmsg_rtn_b64 s[26:27], sendmsg(MSG_RTN_GET_REALTIME)
    s_cmp_lg_u64 s[28:29], 0
    s_cbranch_scc1 .L_0a1a0
.L_0a2a0:
    s_sendmsg_rtn_b64 s[24:25], sendmsg(MSG_RTN_GET_REALTIME)
    s_wait_kmcnt 0x0
    s_sub_nc_u64 s[24:25], s[24:25], s[26:27]
    s_branch .L_0a1a0
.L_0a2b0:
    global_load_b32 v3, v195, s[8:9] scope:SCOPE_SYS
    s_wait_loadcnt 0x0
    v_readfirstlane_b32 s7, v3
    s_cmp_eq_u32 s7, 0
    s_cselect_b32 s28, -1, 0
    s_branch .L_0a1b8
.L_0a2d0:
    s_or_b32 exec_lo, exec_lo, s35
    s_and_b32 s7, s40, s44
    s_and_b32 s7, s7, exec_lo
.L_0a2dc:
    s_or_b32 exec_lo, exec_lo, s31
    s_and_saveexec_b32 s8, s7
    s_cbranch_execnz .L_1883c
.L_0a2e8:
    s_or_b32 exec_lo, exec_lo, s8
    s_mov_b32 s7, exec_lo
    v_cmpx_gt_i32_e32 0x50, v35
    s_cbranch_execz .L_0a38c
    v_ashrrev_i32_e32 v3, 31, v35
    v_lshlrev_b32_e32 v38, 16, v38
    v_lshlrev_b32_e32 v22, 16, v18
    v_and_b32_e32 v23, 0xffff0000, v18
    v_lshlrev_b32_e32 v18, 16, v20
    v_lshrrev_b32_e32 v3, 28, v3
    v_and_b32_e32 v19, 0xffff0000, v20
    v_pk_add_f32 v[20:21], v[38:39], v[22:23]
    v_lshlrev_b32_e32 v22, 16, v16
    v_add_nc_u32_e32 v3, v35, v3
    v_and_b32_e32 v23, 0xffff0000, v16
    v_pk_add_f32 v[16:17], v[20:21], v[18:19]

// ==== sum over the ranks behind the attention (1/2) ====
    v_and_b32_e32 v5, -16, v3
    v_lshrrev_b32_e32 v3, 4, v3
    v_pk_add_f32 v[16:17], v[16:17], v[22:23]
    v_cmp_ne_u32_e32 vcc_lo, v35, v5
    v_sub_nc_u32_e32 v5, v35, v5
    s_and_b32 s6, s6, vcc_lo
    v_lshlrev_b32_e32 v5, 2, v5
    v_cndmask_b32_e64 v7, 0, 1, s6
    v_sub_nc_u32_e32 v3, v3, v7
    v_cvt_pk_bf16_f32 v7, v16, v17
    v_lshlrev_b32_e32 v3, 6, v3
    v_add3_u32 v3, 0x2c00, v5, v3
    ds_store_b32 v3, v7
.L_0a38c:
    s_or_b32 exec_lo, exec_lo, s7
    v_cmp_gt_i32_e32 vcc_lo, 0x50, v40
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_0a424
    v_ashrrev_i32_e32 v3, 31, v40
    v_lshlrev_b32_e32 v36, 16, v36
    v_lshlrev_b32_e32 v16, 16, v12
    v_and_b32_e32 v17, 0xffff0000, v12
    v_lshlrev_b32_e32 v12, 16, v14
    v_lshrrev_b32_e32 v3, 28, v3
    v_and_b32_e32 v13, 0xffff0000, v14
    v_pk_add_f32 v[14:15], v[36:37], v[16:17]
    v_lshlrev_b32_e32 v16, 16, v10
    v_add_nc_u32_e32 v3, v40, v3
    v_and_b32_e32 v17, 0xffff0000, v10
    v_pk_add_f32 v[10:11], v[14:15], v[12:13]
    v_and_b32_e32 v5, 0x3ffffff0, v3
    v_lshrrev_b32_e32 v3, 4, v3
    v_pk_add_f32 v[10:11], v[10:11], v[16:17]
    v_sub_nc_u32_e32 v5, v40, v5
    v_add_lshl_u32 v3, v3, v41, 6
    v_cvt_pk_bf16_f32 v7, v10, v11
    v_lshlrev_b32_e32 v5, 2, v5
    v_add3_u32 v3, 0x2c00, v5, v3
    ds_store_b32 v3, v7
.L_0a424:
    s_or_b32 exec_lo, exec_lo, s19
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_ashrrev_i32_e32 v3, 31, v2
    v_ashrrev_i32_e32 v7, 31, v6
    v_ashrrev_i32_e32 v9, 31, v8
    v_ashrrev_i32_e32 v5, 31, v4
    s_mov_b32 s6, exec_lo
    v_lshlrev_b64_e32 v[10:11], 1, v[2:3]
    v_lshlrev_b64_e32 v[12:13], 1, v[6:7]
    v_lshlrev_b64_e32 v[6:7], 1, v[8:9]
    v_lshlrev_b64_e32 v[4:5], 1, v[4:5]
    s_barrier_wait 1
    v_cmpx_gt_i32_e32 0xa0, v34
    s_cbranch_execz .L_0a620
    v_lshlrev_b32_e32 v3, 6, v26
    v_lshlrev_b32_e32 v8, 1, v25
    s_load_b64 s[8:9], s[36:37], 0x60 nv
    v_mad_u32 v17, 0xffffc400, v26, v2
    v_lshl_add_u32 v21, v34, 3, 0
    v_add3_u32 v3, 0x2c00, v8, v3
    ds_load_u16 v3, v3
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[6:7], s[8:9], v[6:7]
    v_add_nc_u64_e32 v[4:5], s[8:9], v[4:5]
    s_wait_loadcnt_dscnt 0x1400
    v_fma_mix_f32_bf16 v8, v3, v56, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v9, v3, v55, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v14, v3, v54, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v3, v3, v52, neg(0) op_sel_hi:[1,0,0]
    s_wait_loadcnt 0xf
    v_fma_mix_f32_bf16 v8, v60, v43, v8 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0xe
    v_fma_mix_f32_bf16 v9, v58, v43, v9 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0xd
    v_fma_mix_f32_bf16 v14, v57, v43, v14 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0xc
    v_fma_mix_f32_bf16 v3, v44, v43, v3 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0xb
    v_fma_mix_f32_bf16 v8, v61, v33, v8 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0xa
    v_fma_mix_f32_bf16 v9, v59, v33, v9 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x9
    v_fma_mix_f32_bf16 v14, v47, v33, v14 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x8
    v_fma_mix_f32_bf16 v3, v45, v33, v3 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x7
    v_fma_mix_f32_bf16 v8, v62, v32, v8 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x6
    v_fma_mix_f32_bf16 v9, v50, v32, v9 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x4
    v_fma_mix_f32_bf16 v3, v46, v32, v3 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x3
    v_fma_mixlo_bf16 v15, v53, v30, v8 op_sel_hi:[0,1,0]
    v_fma_mix_f32_bf16 v8, v48, v32, v14 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x2
    v_fma_mixlo_bf16 v14, v51, v30, v9 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x0
    v_fma_mixlo_bf16 v18, v42, v30, v3 op_sel_hi:[0,1,0]
    v_add_nc_u64_e32 v[2:3], s[8:9], v[10:11]
    v_fma_mix_f32_bf16 v9, v15, v31, neg(0) op_sel_hi:[1,0,0]
    v_fma_mixlo_bf16 v16, v49, v30, v8 op_sel_hi:[0,1,0]
    v_fma_mix_f32_bf16 v8, v15, v15, 0 op_sel_hi:[1,1,0]
    global_store_b16 v[2:3], v15, off scope:SCOPE_DEV
    v_fma_mix_f32_bf16 v9, v29, v14, v9 op_sel_hi:[0,1,0]
    v_fma_mix_f32_bf16 v19, v14, v14, v8 op_sel_hi:[1,1,0]
    v_fma_mix_f32_bf16 v20, v28, v16, v9 op_sel_hi:[0,1,0]
    v_fma_mix_f32_bf16 v10, v16, v16, v19 op_sel_hi:[1,1,0]
    v_add_nc_u64_e32 v[8:9], s[8:9], v[12:13]
    v_fma_mixlo_bf16 v11, v27, v18, v20 op_sel_hi:[0,1,0]
    v_fma_mix_f32_bf16 v2, v18, v18, v10 op_sel_hi:[1,1,0]
    v_add_nc_u32_e32 v10, 0x2000, v21
    global_store_b16 v[8:9], v14, off scope:SCOPE_DEV
    global_store_b16 v[6:7], v16, off scope:SCOPE_DEV
    global_store_b16 v[4:5], v18, off scope:SCOPE_DEV
    global_store_b16 v17, v11, s[88:89] scale_offset scope:SCOPE_DEV
    v_fma_mix_f32_bf16 v3, v11, v11, neg(0) op_sel_hi:[1,1,0]
    ds_store_2addr_b32 v10, v2, v3 offset1:1
.L_0a620:
    s_or_b32 exec_lo, exec_lo, s6
    v_cmp_gt_i32_e32 vcc_lo, 5, v24
    v_cmp_eq_u32_e64 s6, 0, v25
    s_wait_dscnt 0x0
    s_and_b32 s7, s6, vcc_lo
    s_and_saveexec_b32 s6, s7
    s_cbranch_execz .L_0a848
    v_lshl_add_u32 v22, v24, 8, 0
    s_add_nc_u64 s[8:9], s[86:87], 0x10000
    ds_load_b128 v[2:5], v22 offset:8192
    ds_load_b128 v[6:9], v22 offset:8208
    ds_load_b128 v[10:13], v22 offset:8224
    ds_load_b128 v[14:17], v22 offset:8240
    ds_load_b128 v[18:21], v22 offset:8256
    s_wait_loadcnt 0x18
    ds_load_b128 v[26:29], v22 offset:8272
    s_wait_loadcnt 0x10
    ds_load_b128 v[30:33], v22 offset:8288
    ds_load_b128 v[36:39], v22 offset:8304
    s_wait_loadcnt 0x0
    ds_load_b128 v[40:43], v22 offset:8320
    ds_load_b128 v[44:47], v22 offset:8336
    ds_load_b128 v[48:51], v22 offset:8352
    ds_load_b128 v[52:55], v22 offset:8368
    ds_load_b128 v[56:59], v22 offset:8384
    ds_load_b128 v[60:63], v22 offset:8400
    ds_load_b128 v[64:67], v22 offset:8416
    ds_load_b128 v[68:71], v22 offset:8432
    s_wait_dscnt 0xf
    v_pk_add_f32 v[2:3], v[2:3], 0 op_sel_hi:[1,0]
    s_lshl_b32 s7, s82, 8
    v_pk_add_f32 v[2:3], v[4:5], v[2:3]
    v_lshl_add_u32 v4, v24, 5, s7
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
    v_pk_add_f32 v[2:3], v[26:27], v[2:3]
    v_pk_add_f32 v[2:3], v[28:29], v[2:3]
    s_wait_dscnt 0x9
    v_pk_add_f32 v[2:3], v[30:31], v[2:3]
    v_pk_add_f32 v[2:3], v[32:33], v[2:3]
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
    global_store_b32 v4, v2, s[8:9] scale_offset scope:SCOPE_DEV
    global_store_b32 v4, v3, s[8:9] offset:4 scale_offset scope:SCOPE_DEV
.L_0a848:
    s_or_b32 exec_lo, exec_lo, s6
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_mov_b32 s8, exec_lo
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 0, v34
    s_lshl_b64 s[6:7], s[82:83], 3
    s_mov_b32 s96, s41
    s_add_nc_u64 s[6:7], s[98:99], s[6:7]
    s_or_b32 s18, s18, exec_lo
    s_or_b32 exec_lo, exec_lo, s8
    v_mov_b64_e32 v[2:3], s[96:97]
    v_mov_b64_e32 v[4:5], s[6:7]
.L_0a880:
    s_and_saveexec_b32 s6, s18
    s_cbranch_execz .L_0a894
    global_store_b64 v[4:5], v[2:3], off scope:SCOPE_SYS
.L_0a894:
    s_or_b32 exec_lo, exec_lo, s6
    s_add_co_i32 s6, s82, 0xffffff60
    s_cmp_lt_i32 s82, 0x90
    s_mul_i32 s8, s82, 0xcccccccd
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
    s_cmp_lg_u32 s82, 0x7c
    s_prefetch_inst_pc_rel 0x4000, null, 31
    s_cselect_b32 s24, -1, 0
    s_prefetch_inst_pc_rel 0x5000, null, 31
    s_and_b32 s8, s8, s24
    s_prefetch_inst_pc_rel 0x6000, null, 31
    s_and_b32 s8, s8, s7
    s_cmp_lt_u32 s6, 21
    s_cselect_b32 s14, -1, 0
    s_or_b32 s9, s14, s8
    s_and_b32 vcc_lo, exec_lo, s9
    s_mov_b32 s9, -1
    s_cbranch_vccnz .L_0a940
    s_add_nc_u64 s[90:91], s[86:87], 0x10000
    s_mov_b32 s9, 0
.L_0a940:
    s_and_b32 s9, s9, exec_lo
    s_cselect_b32 s9, 1, 0
    s_cmp_lg_u32 s9, 1
    s_cbranch_scc1 .L_0b478
    s_mov_b32 s9, exec_lo
    v_mov_b32_e32 v2, v0
    v_cmpx_gt_i32_e32 32, v2
    s_cbranch_execz .L_0a970
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
.L_0a970:
    s_or_b32 exec_lo, exec_lo, s9
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_mov_b32 s10, exec_lo
    s_barrier_wait 1
    v_cmpx_gt_i32_e32 0x60, v2
    s_cbranch_execz .L_0b410
    v_ashrrev_i32_e32 v3, 31, v2
    s_sub_co_i32 s9, s82, 20
    s_cmp_lt_i32 s6, 20
    s_mul_i32 s11, s6, 40
    s_cselect_b32 s9, s9, 0x7c
    v_lshrrev_b32_e32 v3, 30, v3
    s_cmp_lt_i32 s6, 4
    v_cmp_gt_i32_e32 vcc_lo, 0, v2
    s_cselect_b32 s6, s11, s9
    s_and_b32 s8, s8, exec_lo
    v_add_nc_u32_e32 v5, v2, v3
    s_cselect_b32 s11, s82, s6
    s_load_b64 s[8:9], s[36:37], 0x60 nv
    s_lshl_b32 s15, s11, 5
    s_load_b128 s[44:47], s[84:85], 0x410 nv
    v_and_b32_e32 v10, -4, v5
    v_ashrrev_i32_e32 v5, 2, v5
    v_sub_nc_u32_e32 v3, v2, v10
    v_cmp_ne_u32_e64 s6, v2, v10
    v_mad_u32 v4, 0x1400, v3, s15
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
    v_mad_u32 v10, 0x1400, v5, s15
    v_lshl_add_u64 v[8:9], v[12:13], 1, s[8:9]
    global_load_b128 v[76:79], v[6:7], off
    global_load_b128 v[80:83], v[8:9], off
    global_load_b128 v[68:71], v[6:7], off offset:16
    global_load_b128 v[72:75], v[8:9], off offset:16
    v_ashrrev_i32_e32 v5, 31, v4
    v_ashrrev_i32_e32 v11, 31, v10
    v_lshl_add_u64 v[4:5], v[4:5], 1, s[8:9]
    v_lshlrev_b64_e32 v[10:11], 1, v[10:11]
    v_add_nc_u64_e32 v[16:17], s[44:45], v[10:11]
    v_add_nc_u64_e32 v[20:21], s[46:47], v[10:11]
    s_wait_loadcnt 0x13
    global_load_b128 v[60:63], v[16:17], off
    global_load_b128 v[64:67], v[20:21], off
    s_wait_loadcnt 0x10
    global_load_b128 v[44:47], v[6:7], off offset:32
    s_wait_loadcnt 0xf
    global_load_b128 v[40:43], v[8:9], off offset:32
    global_load_b128 v[56:59], v[4:5], off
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
    s_cbranch_execz .L_0b410
    v_lshl_add_u32 v3, s11, 8, v116
    v_pk_add_f32 v[4:5], v[4:5], v[8:9]
    v_add_f32_e32 v8, v12, v13
    v_pk_add_f32 v[6:7], v[6:7], v[10:11]
    v_add_nc_u32_e32 v9, 32, v3
    v_add_nc_u32_e32 v10, 64, v3
    v_add_nc_u32_e32 v11, 0x60, v3
    v_add_nc_u32_e32 v12, 0x80, v3
    global_store_b32 v3, v8, s[12:13] scale_offset scope:SCOPE_DEV
    global_store_b32 v9, v5, s[12:13] scale_offset scope:SCOPE_DEV
    global_store_b32 v10, v4, s[12:13] scale_offset scope:SCOPE_DEV
    global_store_b32 v11, v7, s[12:13] scale_offset scope:SCOPE_DEV
    global_store_b32 v12, v6, s[12:13] scale_offset scope:SCOPE_DEV
.L_0b410:
    s_or_b32 exec_lo, exec_lo, s10
    s_and_b32 s6, s30, exec_lo
    s_cselect_b32 s6, 1, 0
    s_cmp_lg_u32 s6, 1
    s_cbranch_scc1 .L_0b474
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_mov_b32 s6, exec_lo
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 0, v2
    s_cbranch_execz .L_0b470
    s_mov_b32 s8, exec_lo
    v_mbcnt_lo_u32_b32 v2, s8, 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v2
    s_and_b32 s9, exec_lo, vcc_lo
    s_mov_b32 exec_lo, s9
    s_cbranch_execz .L_0b470
    s_bcnt1_i32_b32 s8, s8
    v_mov_b32_e32 v2, s8
    global_atomic_add_u32 v195, v2, s[42:43] offset:424 scope:SCOPE_DEV
.L_0b470:
    s_or_b32 exec_lo, exec_lo, s6
.L_0b474:
    s_mov_b64 s[90:91], s[12:13]
.L_0b478:
    s_clause 0x1
    s_load_b64 s[94:95], s[84:85], 0x4a0 nv
    s_load_b64 s[100:101], s[84:85], 0x430 nv
    s_mul_i32 s40, s78, 0xa000
    s_mov_b32 s9, s41
    s_add_co_i32 s8, s40, 0xf8000
    s_and_b32 s6, s82, -16
    s_or_b32 s96, s20, 0x8000000e
    s_add_nc_u64 s[92:93], s[8:9], s[86:87]
    s_cmp_lg_u32 s6, 0x90
    s_mov_b32 s6, -1
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    s_cbranch_scc0 .L_0f430

// ==== sum over the ranks behind the attention (2/2) ====
    s_or_b32 s13, s20, 0x8000000a
    s_add_co_i32 s6, s82, -16
    s_and_b32 s7, s7, exec_lo
    s_cselect_b32 s6, s82, s6
    s_load_b128 s[48:51], s[84:85], 0x470 nv
    s_mul_hi_i32 s7, s6, 0x66666667
    s_clause 0x1
    s_load_b64 s[70:71], s[36:37], 0xd0 nv
    s_load_b128 s[44:47], s[36:37], 0x70 nv
    s_lshr_b32 s8, s7, 31
    s_ashr_i32 s7, s7, 4
    s_add_co_i32 s7, s7, s8
    s_mul_i32 s8, s7, 40
    s_cmp_lg_u32 s6, s8
    s_cselect_b32 s9, -1, 0
    s_cmp_lt_i32 s6, 0
    s_cselect_b32 s10, -1, 0
    s_and_b32 s9, s10, s9
    s_sub_co_ci_u32 s12, s7, 0
    s_sub_co_i32 s35, s6, s8
    s_cmp_lt_i32 s12, 5
    s_add_nc_u64 s[8:9], s[52:53], 0xec000
    s_cselect_b32 s15, -1, 0
    s_cmp_gt_i32 s12, 4
    s_cbranch_scc1 .L_0c6dc
    s_cmp_eq_u32 s35, 0
    s_cselect_b32 s16, -1, 0
    s_cmp_eq_u32 s35, 1
    s_cselect_b32 s6, -1, 0
    s_cmp_lt_i32 s12, 1
    s_cselect_b32 s7, -1, 0
    s_and_b32 s6, s6, s7
    s_or_b32 s6, s16, s6
    s_and_b32 s6, s30, s6
    s_and_b32 s6, s6, exec_lo
    s_cselect_b32 s6, 1, 0
    s_cmp_lg_u32 s6, 1
    s_cbranch_scc1 .L_0c250
    v_lshlrev_b32_e32 v2, 5, v226
    v_cmp_eq_u32_e64 s6, 0, v1
    v_ashrrev_i32_e32 v3, 31, v2
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[2:3], v[2:3], 1, s[100:101]
    s_clause 0x3
    global_load_b128 v[18:21], v[2:3], off
    global_load_b128 v[10:13], v[2:3], off offset:16
    global_load_b128 v[6:9], v[2:3], off offset:32
    global_load_b128 v[2:5], v[2:3], off offset:48
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    s_and_saveexec_b32 s18, s6
    s_cbranch_execz .L_0b784
    s_clause 0x3
    global_load_b64 v[14:15], v197, s[98:99] scale_offset scope:SCOPE_SYS
    global_load_b64 v[16:17], v197, s[98:99] offset:256 scale_offset scope:SCOPE_SYS
    global_load_b64 v[22:23], v197, s[98:99] offset:512 scale_offset scope:SCOPE_SYS
    global_load_b64 v[24:25], v197, s[98:99] offset:768 scale_offset scope:SCOPE_SYS
    s_wait_loadcnt 0x20
    global_load_b64 v[26:27], v197, s[98:99] offset:1024 scale_offset scope:SCOPE_SYS
    s_wait_loadcnt 0x4
    v_cmp_ne_u32_e32 vcc_lo, s97, v15
    s_wait_loadcnt 0x3
    v_cmp_ne_u32_e64 s7, s97, v17
    s_or_b32 s7, vcc_lo, s7
    s_wait_loadcnt 0x2
    v_cmp_ne_u32_e32 vcc_lo, s97, v23
    s_or_b32 s7, s7, vcc_lo
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e32 vcc_lo, s97, v25
    s_or_b32 s7, s7, vcc_lo
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s97, v27
    s_or_b32 s7, s7, vcc_lo
    s_and_saveexec_b32 s19, s7
    s_cbranch_execz .L_0b770
    v_lshlrev_b32_e32 v194, 3, v197
    s_mov_b64 s[10:11], 0
    s_mov_b32 s25, 0
    v_add_nc_u64_e32 v[14:15], s[98:99], v[194:195]
.L_0b6a0:
    v_cmp_gt_u64_e64 s7, 0x1388, s[10:11]
    s_sleep 1
    s_and_b32 vcc_lo, exec_lo, s7
    s_cbranch_vccz .L_0b75c
.L_0b6b8:
    s_clause 0x4
    global_load_b64 v[16:17], v[14:15], off scope:SCOPE_SYS
    global_load_b64 v[22:23], v[14:15], off offset:256 scope:SCOPE_SYS
    global_load_b64 v[24:25], v[14:15], off offset:512 scope:SCOPE_SYS
    global_load_b64 v[26:27], v[14:15], off offset:768 scope:SCOPE_SYS
    global_load_b64 v[28:29], v[14:15], off offset:1024 scope:SCOPE_SYS
    v_cmp_lt_u64_e64 s26, 0x16e35e, s[10:11]
    s_add_nc_u64 s[10:11], s[10:11], 1
    s_wait_loadcnt 0x4
    v_cmp_eq_u32_e32 vcc_lo, s97, v17
    s_wait_loadcnt 0x3
    v_cmp_eq_u32_e64 s7, s97, v23
    s_and_b32 s7, vcc_lo, s7
    s_wait_loadcnt 0x2
    v_cmp_eq_u32_e32 vcc_lo, s97, v25
    s_and_b32 s7, s7, vcc_lo
    s_wait_loadcnt 0x1
    v_cmp_eq_u32_e32 vcc_lo, s97, v27
    s_and_b32 s7, s7, vcc_lo
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s97, v29
    s_and_b32 s7, s7, vcc_lo
    s_or_b32 s7, s26, s7
    s_and_b32 s7, exec_lo, s7
    s_or_b32 s25, s7, s25
    s_and_not1_b32 exec_lo, exec_lo, s25
    s_cbranch_execnz .L_0b6a0
    s_branch .L_0b770
.L_0b75c:
    s_sleep 0x7f
    s_sleep 0x7f
    s_sleep 0x7f
    s_sleep 0x7f
    s_branch .L_0b6b8
.L_0b770:
    s_or_b32 exec_lo, exec_lo, s19
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
.L_0b784:
    s_or_b32 exec_lo, exec_lo, s18
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_add_co_i32 s7, s12, 4
    s_and_b32 s10, s16, exec_lo
    s_cselect_b32 s7, s12, s7
    s_barrier_wait 1
    s_and_saveexec_b32 s10, s6
    s_cbranch_execz .L_0b8b0
    v_lshlrev_b32_e32 v14, 8, v197
    v_lshlrev_b32_e32 v15, 3, v197
    s_add_co_i32 s6, s7, 0x100
    v_cmp_eq_u32_e32 vcc_lo, 0, v197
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
    v_permlanex16_b32 v15, v14, s34, 0xfedcba98
    v_add_f32_e32 v14, v14, v15
    v_add_f32_dpp v14, v14, v14 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v14, v14, v14 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v14, v14, v14 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v15, v14 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_0b8b0
    v_add_f32_e32 v14, v14, v15
    v_mov_b32_e32 v15, 0x3e760
    v_mul_f32_e32 v14, 0x394ccccd, v14
    v_add_f32_e32 v14, 0x1e3ce508, v14
    v_rsq_f32_e32 v14, v14
    ds_store_b32 v15, v14
.L_0b8b0:
    s_or_b32 exec_lo, exec_lo, s10
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_nop
    v_lshlrev_b32_e32 v14, 5, v196
    v_cmp_gt_i32_e64 s6, 0xa0, v196
    s_wait_loadcnt 0x14
    v_mad_u32 v30, 0x1400, s7, v14
    v_add_nc_u32_e32 v37, 0, v14
    s_barrier_wait 1
    s_and_saveexec_b32 s10, s6
    s_cbranch_execz .L_0c158
    v_mov_b32_e32 v14, 0x3e760
    v_ashrrev_i32_e32 v31, 31, v30
    s_wait_loadcnt 0x2
    v_and_b32_e32 v51, 0xffff0000, v11
    v_lshlrev_b32_e32 v50, 16, v11
    s_wait_loadcnt 0x0
    v_and_b32_e32 v39, 0xffff0000, v5
    ds_load_b32 v36, v14
    v_lshl_add_u64 v[14:15], v[30:31], 1, s[88:89]
    s_clause 0x3
    global_load_b128 v[32:35], v[14:15], off
    global_load_b128 v[26:29], v[14:15], off offset:16
    global_load_b128 v[22:25], v[14:15], off offset:32
    global_load_b128 v[14:17], v[14:15], off offset:48
    s_wait_loadcnt_dscnt 0x300
    v_fma_mix_f32_bf16 v31, v32, v36, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v32, v32, v36, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_and_b32_e32 v47, 0xffff0000, v34
    v_lshlrev_b32_e32 v46, 16, v34
    v_and_b32_e32 v49, 0xffff0000, v33
    v_fma_mixlo_bf16 v31, v31, v18, neg(0) op_sel_hi:[0,1,0]
    v_fma_mixlo_bf16 v42, v32, v18, neg(0) op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_lshlrev_b32_e32 v48, 16, v33
    v_pk_mul_f32 v[46:47], v[36:37], v[46:47] op_sel_hi:[0,1]
    s_wait_loadcnt 0x0
    v_lshlrev_b32_e32 v40, 16, v17
    v_and_b32_e32 v41, 0xffff0000, v17
    v_mov_b16_e32 v18.l, v42.l
    v_pk_mul_f32 v[32:33], v[36:37], v[48:49] op_sel_hi:[0,1]
    v_and_b32_e32 v49, 0xffff0000, v19
    v_lshlrev_b32_e32 v48, 16, v19
    v_and_b32_e32 v19, 0xffff0000, v20
    v_lshlrev_b32_e32 v43, 16, v18
    v_lshlrev_b32_e32 v18, 16, v20
    v_lshlrev_b32_e32 v20, 16, v10
    v_pk_mul_f32 v[32:33], v[32:33], v[48:49]
    v_and_b32_e32 v49, 0xffff0000, v35
    v_lshlrev_b32_e32 v48, 16, v35
    v_pk_mul_f32 v[18:19], v[46:47], v[18:19]
    v_and_b32_e32 v47, 0xffff0000, v26
    v_lshlrev_b32_e32 v46, 16, v26
    v_cvt_pk_bf16_f32 v17, v33, s0
    v_pk_mul_f32 v[34:35], v[36:37], v[48:49] op_sel_hi:[0,1]
    v_and_b32_e32 v49, 0xffff0000, v21
    v_lshlrev_b32_e32 v48, 16, v21
    v_pk_mul_f32 v[46:47], v[36:37], v[46:47] op_sel_hi:[0,1]
    v_and_b32_e32 v21, 0xffff0000, v10
    v_cvt_pk_bf16_f32 v18, v18, s0
    v_lshlrev_b32_e32 v26, 16, v28
    v_pk_mul_f32 v[34:35], v[34:35], v[48:49]
    v_mov_b16_e32 v38.l, v31.l
    v_pk_mul_f32 v[20:21], v[46:47], v[20:21]
    v_and_b32_e32 v47, 0xffff0000, v27
    v_lshlrev_b32_e32 v46, 16, v27
    v_and_b32_e32 v27, 0xffff0000, v28
    v_lshlrev_b32_e32 v33, 16, v18
    v_lshlrev_b32_e32 v18, 16, v17
    v_cvt_pk_bf16_f32 v10, v35, s0
    v_cvt_pk_bf16_f32 v17, v20, s0
    v_cvt_pk_bf16_f32 v20, v21, s0
    v_pk_mul_f32 v[26:27], v[36:37], v[26:27] op_sel_hi:[0,1]
    v_pk_mul_f32 v[46:47], v[36:37], v[46:47] op_sel_hi:[0,1]
    v_and_b32_e32 v49, 0xffff0000, v12
    v_lshlrev_b32_e32 v48, 16, v12
    v_lshlrev_b32_e32 v44, 16, v38
    v_lshlrev_b32_e32 v38, 16, v5
    v_cvt_pk_bf16_f32 v5, v32, s0
    v_lshlrev_b32_e32 v21, 16, v20
    v_lshlrev_b32_e32 v20, 16, v10
    v_pk_mul_f32 v[10:11], v[46:47], v[50:51]
    v_pk_mul_f32 v[26:27], v[26:27], v[48:49]
    v_lshlrev_b32_e32 v32, 16, v5
    v_cvt_pk_bf16_f32 v5, v34, s0
    v_and_b32_e32 v47, 0xffff0000, v22
    v_cvt_pk_bf16_f32 v11, v11, s0
    v_cvt_pk_bf16_f32 v12, v27, s0
    v_cvt_pk_bf16_f32 v10, v10, s0
    v_lshlrev_b32_e32 v46, 16, v22
    v_and_b32_e32 v49, 0xffff0000, v29
    v_lshlrev_b32_e32 v48, 16, v29
    v_lshlrev_b32_e32 v34, 16, v5
    v_cvt_pk_bf16_f32 v5, v26, s0
    v_lshlrev_b32_e32 v26, 16, v10
    v_lshlrev_b32_e32 v10, 16, v11
    v_lshlrev_b32_e32 v11, 16, v12
    v_pk_mul_f32 v[28:29], v[36:37], v[48:49] op_sel_hi:[0,1]

// ==== seam (2/2) ====
    v_pk_mul_f32 v[46:47], v[36:37], v[46:47] op_sel_hi:[0,1]
    v_and_b32_e32 v49, 0xffff0000, v13
    v_lshlrev_b32_e32 v48, 16, v13
    v_and_b32_e32 v13, 0xffff0000, v6
    v_lshlrev_b32_e32 v12, 16, v6
    v_lshlrev_b32_e32 v22, 16, v24
    v_and_b32_e32 v51, 0xffff0000, v7
    v_pk_mul_f32 v[28:29], v[28:29], v[48:49]
    v_and_b32_e32 v49, 0xffff0000, v8
    v_pk_mul_f32 v[12:13], v[46:47], v[12:13]
    v_and_b32_e32 v47, 0xffff0000, v23
    v_lshlrev_b32_e32 v46, 16, v23
    v_and_b32_e32 v23, 0xffff0000, v24
    v_lshlrev_b32_e32 v48, 16, v8
    v_cvt_pk_bf16_f32 v6, v28, s0
    v_lshlrev_b32_e32 v50, 16, v7
    v_pk_mul_f32 v[46:47], v[36:37], v[46:47] op_sel_hi:[0,1]
    v_pk_mul_f32 v[22:23], v[36:37], v[22:23] op_sel_hi:[0,1]
    v_lshlrev_b32_e32 v27, 16, v5
    v_cvt_pk_bf16_f32 v5, v29, s0
    v_cvt_pk_bf16_f32 v12, v12, s0
    v_lshlrev_b32_e32 v28, 16, v6
    v_pk_mul_f32 v[22:23], v[22:23], v[48:49]
    v_pk_mul_f32 v[6:7], v[46:47], v[50:51]
    v_and_b32_e32 v47, 0xffff0000, v14
    v_lshlrev_b32_e32 v46, 16, v14
    v_and_b32_e32 v49, 0xffff0000, v25
    v_cvt_pk_bf16_f32 v8, v22, s0
    v_lshlrev_b32_e32 v48, 16, v25
    v_lshlrev_b32_e32 v29, 16, v12
    v_lshlrev_b32_e32 v12, 16, v5
    v_cvt_pk_bf16_f32 v5, v23, s0
    v_lshlrev_b32_e32 v23, 16, v8
    v_pk_mul_f32 v[24:25], v[36:37], v[48:49] op_sel_hi:[0,1]
    v_pk_mul_f32 v[46:47], v[36:37], v[46:47] op_sel_hi:[0,1]
    v_and_b32_e32 v49, 0xffff0000, v9
    v_lshlrev_b32_e32 v48, 16, v9
    v_and_b32_e32 v9, 0xffff0000, v2
    v_lshlrev_b32_e32 v8, 16, v2
    v_lshlrev_b32_e32 v35, 16, v17
    v_cvt_pk_bf16_f32 v17, v6, s0
    v_pk_mul_f32 v[24:25], v[24:25], v[48:49]
    v_cvt_pk_bf16_f32 v6, v7, s0
    v_pk_mul_f32 v[8:9], v[46:47], v[8:9]
    v_lshlrev_b32_e32 v7, 16, v5
    v_and_b32_e32 v47, 0xffff0000, v15
    v_cvt_pk_bf16_f32 v5, v25, s0
    v_lshlrev_b32_e32 v46, 16, v15
    v_cvt_pk_bf16_f32 v8, v8, s0
    v_and_b32_e32 v15, 0xffff0000, v16
    v_lshlrev_b32_e32 v14, 16, v16
    v_lshlrev_b32_e32 v22, 16, v17
    v_cvt_pk_bf16_f32 v2, v24, s0
    v_lshlrev_b32_e32 v25, 16, v8
    v_lshlrev_b32_e32 v8, 16, v5
    v_pk_mul_f32 v[14:15], v[36:37], v[14:15] op_sel_hi:[0,1]
    v_pk_mul_f32 v[16:17], v[36:37], v[46:47] op_sel_hi:[0,1]
    v_and_b32_e32 v5, 0xffff0000, v4
    v_lshlrev_b32_e32 v4, 16, v4
    v_and_b32_e32 v47, 0xffff0000, v3
    v_lshlrev_b32_e32 v46, 16, v3
    v_cvt_pk_bf16_f32 v19, v19, s0
    v_lshlrev_b32_e32 v24, 16, v2
    v_pk_mul_f32 v[4:5], v[14:15], v[4:5]
    v_cvt_pk_bf16_f32 v13, v13, s0
    v_pk_mul_f32 v[2:3], v[16:17], v[46:47]
    v_lshlrev_b32_e32 v19, 16, v19
    v_cvt_pk_bf16_f32 v9, v9, s0
    v_cvt_pk_bf16_f32 v14, v4, s0
    v_cvt_pk_bf16_f32 v5, v5, s0
    v_cvt_pk_bf16_f32 v3, v3, s0
    v_cvt_pk_bf16_f32 v2, v2, s0
    v_lshlrev_b32_e32 v13, 16, v13
    v_maximum_f32 v15, |v18|, |v20|
    v_maximum3_f32 v16, |v33|, |v35|, |v27|
    v_maximum3_f32 v17, |v19|, |v21|, |v11|
    v_lshlrev_b32_e32 v4, 16, v2
    v_lshlrev_b32_e32 v2, 16, v3
    v_lshlrev_b32_e32 v3, 16, v5
    v_lshlrev_b32_e32 v5, 16, v14
    v_maximum_f32 v14, |v32|, |v34|
    v_lshlrev_b32_e32 v6, 16, v6
    v_lshlrev_b32_e32 v9, 16, v9
    v_maximum3_f32 v15, v15, |v10|, |v12|
    v_maximum3_f32 v17, v17, |v13|, |v7|
    v_maximum3_f32 v14, v14, |v26|, |v28|
    v_maximum3_f32 v16, v16, |v29|, |v23|
    v_maximum3_f32 v15, v15, |v6|, |v8|
    v_maximum3_f32 v17, v17, |v9|, |v3|
    v_maximum3_f32 v14, v14, |v22|, |v24|
    v_maximum3_f32 v16, v16, |v25|, |v5|
    v_maximum3_f32 v15, v15, |v2|, v17
    v_maximum3_f32 v14, v14, |v4|, v16
    v_pk_mul_f32 v[16:17], v[36:37], v[40:41] op_sel_hi:[0,1]
    v_maximum_f32 v14, v14, v15
    v_pk_mul_f32 v[16:17], v[16:17], v[38:39]
    v_maximum3_f32 v14, v14, 0x2edbe6ff, |v44|
    v_cvt_pk_bf16_f32 v15, v16, v17
    v_lshlrev_b32_e32 v16, 16, v15
    v_and_b32_e32 v17, 0xffff0000, v15
    v_maximum_f32 v15, |v43|, |v16|
    v_maximum3_f32 v14, v14, v15, |v17|
    v_div_scale_f32 v15, null, 0x43e00000, 0x43e00000, v14
    v_rcp_f32_e32 v36, v15
    v_nop
    v_fma_f32 v38, -v15, v36, 1.0
    v_fmac_f32_e32 v36, v38, v36
    v_div_scale_f32 v38, vcc_lo, v14, 0x43e00000, v14
    v_mul_f32_e32 v39, v38, v36
    v_fma_f32 v40, -v15, v39, v38
    v_fmac_f32_e32 v39, v40, v36
    v_fma_f32 v15, -v15, v39, v38
    v_div_fmas_f32 v15, v15, v36, v39
    v_div_fixup_f32 v14, v15, 0x43e00000, v14
    v_bfe_u32 v15, v14, 23, 8
    v_and_b32_e32 v14, 0x7fffff, v14
    v_cmp_ne_u32_e32 vcc_lo, 0, v14
    v_add_co_ci_u32_e64 v14, null, 0, v15, vcc_lo
    v_med3_u32 v14, v14, 1, 0xfe
    v_lshlrev_b32_e32 v15, 23, v14
    v_sub_nc_u32_e32 v36, 0x7f000000, v15
    v_pk_mul_f32 v[18:19], v[18:19], v[36:37] op_sel_hi:[1,0]
    v_pk_mul_f32 v[10:11], v[10:11], v[36:37] op_sel_hi:[1,0]
    v_pk_mul_f32 v[6:7], v[6:7], v[36:37] op_sel_hi:[1,0]
    v_pk_mul_f32 v[4:5], v[4:5], v[36:37] op_sel_hi:[1,0]
    v_pk_mul_f32 v[2:3], v[2:3], v[36:37] op_sel_hi:[1,0]
    v_maximumminimum_f32 v38, v19, s61, 0x43e00000
    v_maximumminimum_f32 v39, v18, s61, 0x43e00000
    v_pk_mul_f32 v[18:19], v[34:35], v[36:37] op_sel_hi:[1,0]
    v_fma_mix_f32_bf16 v15, v31, v36, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v31, v42, v36, neg(0) op_sel_hi:[1,0,0]
    v_pk_mul_f32 v[32:33], v[32:33], v[36:37] op_sel_hi:[1,0]
    v_maximumminimum_f32 v42, v5, s61, 0x43e00000
    v_maximumminimum_f32 v34, v19, s61, 0x43e00000
    v_maximumminimum_f32 v35, v18, s61, 0x43e00000
    v_pk_mul_f32 v[18:19], v[20:21], v[36:37] op_sel_hi:[1,0]
    v_maximumminimum_f32 v44, v3, s61, 0x43e00000
    v_maximumminimum_f32 v45, v2, s61, 0x43e00000
    v_pk_mul_f32 v[2:3], v[36:37], v[16:17] op_sel_hi:[0,1]
    v_mov_b16_e32 v5.h, 0
    v_maximumminimum_f32 v20, v19, s61, 0x43e00000
    v_maximumminimum_f32 v21, v18, s61, 0x43e00000
    v_pk_mul_f32 v[18:19], v[26:27], v[36:37] op_sel_hi:[1,0]
    v_maximumminimum_f32 v26, v11, s61, 0x43e00000
    v_maximumminimum_f32 v27, v10, s61, 0x43e00000
    v_pk_mul_f32 v[10:11], v[28:29], v[36:37] op_sel_hi:[1,0]
    v_maximumminimum_f32 v15, v15, s61, 0x43e00000
    v_maximumminimum_f32 v31, v31, s61, 0x43e00000
    v_maximumminimum_f32 v33, v33, s61, 0x43e00000
    v_maximumminimum_f32 v32, v32, s61, 0x43e00000

// ==== seam: mixing weights and Sinkhorn (2/3) ====
    v_maximumminimum_f32 v28, v11, s61, 0x43e00000
    v_maximumminimum_f32 v29, v10, s61, 0x43e00000
    v_pk_mul_f32 v[10:11], v[12:13], v[36:37] op_sel_hi:[1,0]
    v_maximumminimum_f32 v19, v19, s61, 0x43e00000
    v_maximumminimum_f32 v18, v18, s61, 0x43e00000
    v_maximumminimum_f32 v16, v2, s61, 0x43e00000
    v_mov_b16_e32 v2.h, v5.h
    v_maximumminimum_f32 v12, v11, s61, 0x43e00000
    v_maximumminimum_f32 v13, v10, s61, 0x43e00000
    v_pk_mul_f32 v[10:11], v[22:23], v[36:37] op_sel_hi:[1,0]
    v_maximumminimum_f32 v22, v7, s61, 0x43e00000
    v_maximumminimum_f32 v23, v6, s61, 0x43e00000
    v_pk_mul_f32 v[6:7], v[24:25], v[36:37] op_sel_hi:[1,0]
    v_maximumminimum_f32 v43, v4, s61, 0x43e00000
    v_maximumminimum_f32 v10, v10, s61, 0x43e00000
    v_maximumminimum_f32 v11, v11, s61, 0x43e00000
    v_maximumminimum_f32 v17, v3, s61, 0x43e00000
    v_maximumminimum_f32 v24, v7, s61, 0x43e00000
    v_maximumminimum_f32 v25, v6, s61, 0x43e00000
    v_pk_mul_f32 v[6:7], v[8:9], v[36:37] op_sel_hi:[1,0]
    v_mov_b16_e32 v8.l, v5.h
    v_mov_b16_e32 v8.h, v5.h
    v_mov_b16_e32 v9.l, v5.h
    v_mov_b16_e32 v9.h, v5.h
    v_maximumminimum_f32 v40, v7, s61, 0x43e00000
    v_maximumminimum_f32 v41, v6, s61, 0x43e00000
    v_mov_b16_e32 v6.l, v5.h
    v_mov_b16_e32 v6.h, v5.h
    v_mov_b16_e32 v7.l, v5.h
    v_mov_b16_e32 v7.h, v5.h
    v_cvt_pk_fp8_f32 v8.l, v34, v20
    v_cvt_pk_fp8_f32 v6.l, v15, v31
    v_cvt_pk_fp8_f32 v6.h, v32, v39 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v7.l, v33, v38
    v_cvt_pk_fp8_f32 v7.h, v35, v21 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v8.h, v18, v27 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v9.l, v19, v26
    v_cvt_pk_fp8_f32 v9.h, v29, v13 op_sel:[0,0,1]
    v_mov_b16_e32 v2.l, v5.h
    v_cvt_pk_fp8_f32 v2.h, v10, v23 op_sel:[0,0,1]
    v_mov_b16_e32 v3.l, v5.h
    v_mov_b16_e32 v3.h, v5.h
    v_mov_b16_e32 v4.l, v5.h
    v_mov_b16_e32 v4.h, v5.h
    v_mov_b16_e32 v5.l, v5.h
    v_add_nc_u32_e32 v10, 0x36b60, v37
    v_cvt_pk_fp8_f32 v2.l, v28, v12
    v_cvt_pk_fp8_f32 v3.l, v11, v22
    v_cvt_pk_fp8_f32 v3.h, v25, v41 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v4.l, v24, v40
    v_cvt_pk_fp8_f32 v4.h, v43, v45 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v5.l, v42, v44
    v_cvt_pk_fp8_f32 v5.h, v16, v17 op_sel:[0,0,1]
    ds_store_b128 v10, v[6:9]
    v_add_nc_u32_e32 v6, 0x36b70, v37
    ds_store_b128 v6, v[2:5]
    v_add3_u32 v2, 0, v196, 0x3e360
    ds_store_b8 v2, v14
.L_0c158:
    s_or_b32 exec_lo, exec_lo, s10
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s10, s6
    s_cbranch_execz .L_0c1d4
    s_wait_loadcnt 0x0
    v_add_nc_u32_e32 v2, 0x36b60, v37
    v_add_nc_u32_e32 v6, 0x36b70, v37
    ds_load_b128 v[2:5], v2
    ds_load_b128 v[6:9], v6
    s_wait_dscnt 0x1
    s_clause 0x1
    global_store_b64 v30, v[2:3], s[44:45] scope:SCOPE_DEV
    global_store_b64 v30, v[4:5], s[44:45] offset:8 scope:SCOPE_DEV
    s_wait_dscnt 0x0
    s_clause 0x1
    global_store_b64 v30, v[6:7], s[44:45] offset:16 scope:SCOPE_DEV
    global_store_b64 v30, v[8:9], s[44:45] offset:24 scope:SCOPE_DEV
.L_0c1d4:
    s_or_b32 exec_lo, exec_lo, s10
    s_and_saveexec_b32 s6, s5
    s_cbranch_execz .L_0c214
    s_wait_loadcnt 0x0
    v_add3_u32 v2, 0, v210, 0x3e360
    v_mad_u32 v3, 0xa0, s7, v210
    ds_load_b32 v2, v2
    s_wait_dscnt 0x0
    global_store_b32 v3, v2, s[46:47] scope:SCOPE_DEV
.L_0c214:
    s_or_b32 exec_lo, exec_lo, s6
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s5, s0
    s_cbranch_execz .L_0c24c
    s_wait_loadcnt 0x0
    v_mov_b32_e32 v3, s13
    v_mov_b32_e32 v2, v195
    v_mov_b32_e32 v4, s7
    global_store_b64 v4, v[2:3], s[8:9] scale_offset scope:SCOPE_SYS
.L_0c24c:
    s_or_b32 exec_lo, exec_lo, s5
.L_0c250:
    s_and_b32 s5, s24, exec_lo
    s_cselect_b32 s5, 1, 0
    s_cmp_lg_u32 s5, 1
    s_cbranch_scc1 .L_0c6dc
    s_mul_i32 s5, s35, 0x15400
    s_mov_b32 s7, s41
    s_add_co_i32 s6, s5, 0x5fa000
    s_mov_b32 s5, exec_lo
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[6:7], s[94:95], s[6:7]
    v_cmpx_gt_i32_e32 0x1540, v196
    s_cbranch_execz .L_0c2a8
    s_wait_loadcnt 0x0
    v_lshl_add_u32 v2, v196, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v196, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c2a8:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v218
    s_cbranch_execz .L_0c2d8
    s_wait_loadcnt 0x0
    v_lshl_add_u32 v2, v218, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v218, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c2d8:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v217
    s_cbranch_execz .L_0c308
    s_wait_loadcnt 0x0
    v_lshl_add_u32 v2, v217, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v217, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c308:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v216
    s_cbranch_execz .L_0c338
    s_wait_loadcnt 0x0
    v_lshl_add_u32 v2, v216, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v216, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c338:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v225
    s_cbranch_execz .L_0c368
    s_wait_loadcnt 0x0
    v_lshl_add_u32 v2, v225, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v225, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c368:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v224
    s_cbranch_execz .L_0c398
    s_wait_loadcnt 0x0
    v_lshl_add_u32 v2, v224, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v224, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c398:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v223
    s_cbranch_execz .L_0c3c8
    s_wait_loadcnt 0x0
    v_lshl_add_u32 v2, v223, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v223, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c3c8:
    s_or_b32 exec_lo, exec_lo, s5
    s_wait_loadcnt 0x0
    v_add_nc_u32_e32 v2, 0x700, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c400
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c400:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x800, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c434
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c434:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x900, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c468
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c468:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xa00, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c49c
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c49c:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xb00, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c4d0
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c4d0:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xc00, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c504
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c504:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xd00, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c538
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c538:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xe00, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c56c
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c56c:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xf00, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c5a0
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c5a0:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1000, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c5d4
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c5d4:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1100, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c608
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c608:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1200, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c63c
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c63c:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1300, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c670
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c670:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1400, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c6a4
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c6a4:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1500, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0c6d8
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0c6d8:
    s_or_b32 exec_lo, exec_lo, s5
.L_0c6dc:
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_mov_b32 s5, exec_lo
    s_barrier_wait 1
    v_cmpx_gt_i32_e32 0x180, v196
    s_cbranch_execz .L_0c708
    s_wait_loadcnt 0x0
    v_add_nc_u32_e32 v2, 0, v210
    ds_store_b32 v2, v195 offset:4096
.L_0c708:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x180, v218
    s_cbranch_execz .L_0c730
    s_wait_loadcnt 0x0
    v_lshl_add_u32 v2, v218, 2, 0
    ds_store_b32 v2, v195 offset:4096
.L_0c730:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 8, v196
    s_cbranch_execz .L_0c758
    s_wait_loadcnt 0x0
    v_add3_u32 v2, 0x329c0, 0, v210
    ds_store_b32 v2, v195
.L_0c758:
    s_or_b32 exec_lo, exec_lo, s5
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_mul_i32 s5, s78, 0x1400
    s_mov_b32 s7, s41
    s_add_co_i32 s6, s5, 0x6800
    s_mov_b32 s5, -1
    s_add_nc_u64 s[6:7], s[6:7], s[86:87]
    s_cmp_lg_u32 s82, 0x7c
    s_barrier_wait 1
    s_cbranch_scc0 .L_0c8e8
    s_mov_b32 s16, exec_lo
    v_cmpx_eq_u32_e32 0, v1
    s_cbranch_execz .L_0c8e0
    s_lshr_b32 s5, s83, 29
    s_wait_loadcnt 0x0
    v_min_i32_e32 v2, 14, v197
    s_add_co_i32 s5, s82, s5
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_and_b32 s5, s5, 0x1fffff8
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_sub_co_i32 s5, s82, s5
    v_lshlrev_b32_e32 v194, 4, v2
    s_mul_i32 s10, s5, 0x280
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_ashr_i32 s11, s10, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    s_add_nc_u64 s[10:11], s[6:7], s[10:11]
    s_or_b32 s19, s20, 0x80000001
    s_clause 0x1
    global_load_b64 v[2:3], v194, s[10:11] scope:SCOPE_SYS
    global_load_b64 v[4:5], v194, s[10:11] offset:8 scope:SCOPE_SYS
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e32 vcc_lo, s19, v3
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e64 s5, s19, v5
    s_or_b32 s5, vcc_lo, s5
    s_and_saveexec_b32 s18, s5
    s_cbranch_execz .L_0c89c
    v_add_nc_u64_e32 v[6:7], s[10:11], v[194:195]
    s_mov_b64 s[10:11], 0
    s_mov_b32 s24, 0
.L_0c83c:
    s_sleep 1
    s_clause 0x1
    global_load_b64 v[2:3], v[6:7], off scope:SCOPE_SYS
    global_load_b64 v[4:5], v[6:7], off offset:8 scope:SCOPE_SYS
    v_cmp_lt_u64_e64 s25, 0x8f0d17e, s[10:11]
    s_add_nc_u64 s[10:11], s[10:11], 1
    s_wait_loadcnt 0x1
    v_cmp_eq_u32_e32 vcc_lo, s19, v3
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e64 s5, s19, v5
    s_and_b32 s5, vcc_lo, s5
    s_or_b32 s5, s25, s5
    s_and_b32 s5, exec_lo, s5
    s_or_b32 s24, s5, s24
    s_and_not1_b32 exec_lo, exec_lo, s24
    s_cbranch_execnz .L_0c83c
    s_or_b32 exec_lo, exec_lo, s24
.L_0c89c:
    s_or_b32 exec_lo, exec_lo, s18
    v_cmp_gt_u32_e32 vcc_lo, 15, v197
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_0c8e0
    v_lshl_add_u32 v3, v197, 2, 0
    v_lshl_add_u32 v6, v2, 2, 0
    v_add_nc_u32_e32 v5, 0x101f0, v3
    ds_store_b32 v3, v2 offset:5712
    ds_store_b32 v5, v4
    v_mov_b32_e32 v2, 1
    ds_add_u32 v6, v2 offset:4096
.L_0c8e0:
    s_or_b32 exec_lo, exec_lo, s16
    s_mov_b32 s5, 0
.L_0c8e8:
    s_and_b32 s5, s5, exec_lo
    s_cselect_b32 s5, 1, 0
    s_cmp_lg_u32 s5, 1
    s_cbranch_scc1 .L_0d4f8
    s_mov_b32 s16, exec_lo
    v_cmpx_gt_u32_e32 5, v1
    s_cbranch_execz .L_0d068
    s_load_b64 s[10:11], s[84:85], 0x440 nv
    s_wait_loadcnt 0x0
    v_lshlrev_b32_e32 v2, 3, v197
    s_or_b32 s18, s20, 0x80000001
    s_wait_kmcnt 0x0
    s_clause 0x3
    global_load_b32 v15, v197, s[10:11] scale_offset
    global_load_b32 v14, v197, s[10:11] offset:128 scale_offset
    global_load_b32 v13, v197, s[10:11] offset:256 scale_offset
    global_load_b32 v12, v197, s[10:11] offset:384 scale_offset
    v_lshl_or_b32 v194, v1, 10, v2
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    s_clause 0x3
    global_load_b64 v[6:7], v194, s[86:87] scope:SCOPE_SYS
    global_load_b64 v[8:9], v194, s[86:87] offset:256 scope:SCOPE_SYS
    global_load_b64 v[2:3], v194, s[86:87] offset:512 scope:SCOPE_SYS
    global_load_b64 v[4:5], v194, s[86:87] offset:768 scope:SCOPE_SYS
    s_wait_loadcnt 0x3
    v_cmp_ne_u32_e32 vcc_lo, s18, v7
    s_wait_loadcnt 0x2
    v_cmp_ne_u32_e64 s5, s18, v9
    s_or_b32 s5, vcc_lo, s5
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e32 vcc_lo, s18, v3
    s_or_b32 s5, s5, vcc_lo
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s18, v5
    s_or_b32 s5, s5, vcc_lo
    s_and_saveexec_b32 s19, s5
    s_cbranch_execz .L_0ca88
    v_add_nc_u64_e32 v[10:11], s[86:87], v[194:195]
    s_mov_b64 s[10:11], 0
    s_mov_b32 s24, 0
.L_0c9f4:
    s_sleep 1
    s_clause 0x3
    global_load_b64 v[6:7], v[10:11], off scope:SCOPE_SYS
    global_load_b64 v[8:9], v[10:11], off offset:256 scope:SCOPE_SYS
    global_load_b64 v[2:3], v[10:11], off offset:512 scope:SCOPE_SYS
    global_load_b64 v[4:5], v[10:11], off offset:768 scope:SCOPE_SYS
    s_add_nc_u64 s[26:27], s[10:11], 1
    v_cmp_lt_u64_e64 s10, 0x8f0d17e, s[10:11]
    s_wait_loadcnt 0x3
    v_cmp_eq_u32_e32 vcc_lo, s18, v7
    s_wait_loadcnt 0x2
    v_cmp_eq_u32_e64 s5, s18, v9
    s_and_b32 s5, vcc_lo, s5
    s_wait_loadcnt 0x1
    v_cmp_eq_u32_e32 vcc_lo, s18, v3
    s_and_b32 s5, s5, vcc_lo
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s18, v5
    s_and_b32 s5, s5, vcc_lo
    s_or_b32 s5, s10, s5
    s_mov_b64 s[10:11], s[26:27]
    s_and_b32 s5, exec_lo, s5
    s_or_b32 s24, s5, s24
    s_and_not1_b32 exec_lo, exec_lo, s24
    s_cbranch_execnz .L_0c9f4
    s_or_b32 exec_lo, exec_lo, s24
.L_0ca88:
    s_or_b32 exec_lo, exec_lo, s19
    v_add_f32_e32 v3, v15, v6
    v_add_f32_e32 v7, v14, v8
    v_add_f32_e32 v10, v13, v2
    v_add_f32_e32 v12, v12, v4
    v_cmp_eq_u32_e64 s5, 0, v197
    v_xor_b32_e32 v5, 0x7fffffff, v3
    v_cmp_gt_i32_e32 vcc_lo, 0, v3
    v_xor_b32_e32 v9, 0x7fffffff, v7
    v_xor_b32_e32 v11, 0x7fffffff, v10
    v_xor_b32_e32 v13, 0x7fffffff, v12
    v_cndmask_b32_e32 v3, v3, v5, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v7
    v_xor_b32_e32 v5, 0x7f, v197
    v_cndmask_b32_e32 v7, v7, v9, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v10
    v_xor_b32_e32 v9, 0x5f, v197
    v_cndmask_b32_e32 v10, v10, v11, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v12
    v_xor_b32_e32 v11, 63, v197
    v_cndmask_b32_e32 v12, v12, v13, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, v7, v3
    v_xor_b32_e32 v13, 31, v197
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
    v_permlanex16_b32 v7, v5, s34, 0xfedcba98
    v_permlanex16_b32 v6, v4, s34, 0xfedcba98
    v_permlanex16_b32 v16, v14, s34, 0xfedcba98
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
    v_cmp_eq_u32_e64 s5, 1, v197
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
    v_permlanex16_b32 v7, v5, s34, 0xfedcba98
    v_permlanex16_b32 v6, v4, s34, 0xfedcba98
    v_permlanex16_b32 v12, v11, s34, 0xfedcba98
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
    v_permlanex16_b32 v7, v5, s34, 0xfedcba98
    v_permlanex16_b32 v6, v4, s34, 0xfedcba98
    v_permlanex16_b32 v10, v9, s34, 0xfedcba98
    v_cmp_gt_i64_e32 vcc_lo, v[6:7], v[4:5]
    v_cndmask_b32_e32 v5, v5, v7, vcc_lo
    v_cndmask_b32_e32 v4, v4, v6, vcc_lo
    v_cndmask_b32_e32 v7, v9, v10, vcc_lo
    v_cmp_eq_u64_e32 vcc_lo, v[2:3], v[4:5]
    v_sub_nc_u32_e32 v3, 0x7f, v4
    v_cndmask_b32_e32 v2, 0, v8, vcc_lo
    v_cmp_eq_u32_e32 vcc_lo, 2, v197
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
    v_permlanex16_b32 v4, v2, s34, 0xfedcba98
    v_add_f32_e32 v2, v2, v4
    v_maximum_f32 v2, 0x1e3ce508, v2
    v_rcp_f32_e32 v2, v2
    v_nop
    v_mul_f32_e32 v2, v3, v2
    v_and_b32_e32 v3, 7, v196
    v_mul_f32_e32 v7, 0x3fc00000, v2
    v_lshlrev_b32_e32 v4, 2, v3
    ds_bpermute_b32 v2, v4, v6
    ds_bpermute_b32 v4, v4, v7
    v_cmpx_gt_u32_e32 3, v3
    s_cbranch_execz .L_0d018
    v_mul_u32_u24_e32 v5, 3, v1
    v_lshrrev_b32_e32 v8, 3, v197
    v_add_lshl_u32 v3, v5, v3, 4
    v_mov_b32_e32 v5, s18
    v_mad_u32_u24 v8, 0x280, v8, v3
    v_mov_b32_e32 v3, s18
    v_add_nc_u32_e32 v9, 0xa00, v8
    s_wait_dscnt 0x1
    global_store_b64 v8, v[2:3], s[6:7] scope:SCOPE_DEV
    s_wait_dscnt 0x0
    global_store_b64 v8, v[4:5], s[6:7] offset:8 scope:SCOPE_DEV
    s_clause 0x1
    global_store_b64 v9, v[2:3], s[6:7] scope:SCOPE_DEV
    global_store_b64 v9, v[4:5], s[6:7] offset:8 scope:SCOPE_DEV
.L_0d018:
    s_or_b32 exec_lo, exec_lo, s5
    v_cmp_gt_u32_e32 vcc_lo, 3, v197
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_0d068
    s_wait_dscnt 0x1
    v_mad_u32_u24 v2, v1, 3, v197
    v_lshl_add_u32 v2, v2, 2, 0
    v_add_nc_u32_e32 v3, 0x101f0, v2
    ds_store_b32 v3, v7
    ds_store_b32 v2, v6 offset:5712
    v_lshl_add_u32 v2, v6, 2, 0
    v_mov_b32_e32 v3, 1
    ds_add_u32 v2, v3 offset:4096
.L_0d068:
    s_or_b32 exec_lo, exec_lo, s16
    s_and_b32 s5, s15, exec_lo
    s_cselect_b32 s5, 1, 0
    s_cmp_lg_u32 s5, 1
    s_cbranch_scc1 .L_0d4f8
    s_mul_i32 s5, s35, 0x15400
    s_mov_b32 s7, s41
    s_add_co_i32 s6, s5, 0x5fa000
    s_mov_b32 s5, exec_lo
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[6:7], s[94:95], s[6:7]
    v_cmpx_gt_i32_e32 0x1540, v196
    s_cbranch_execz .L_0d0c4
    s_wait_loadcnt_dscnt 0x1
    v_lshl_add_u32 v2, v196, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v196, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d0c4:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v218
    s_cbranch_execz .L_0d0f4
    s_wait_loadcnt_dscnt 0x1
    v_lshl_add_u32 v2, v218, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v218, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d0f4:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v217
    s_cbranch_execz .L_0d124
    s_wait_loadcnt_dscnt 0x1
    v_lshl_add_u32 v2, v217, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v217, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d124:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v216
    s_cbranch_execz .L_0d154
    s_wait_loadcnt_dscnt 0x1
    v_lshl_add_u32 v2, v216, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v216, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d154:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v225
    s_cbranch_execz .L_0d184
    s_wait_loadcnt_dscnt 0x1
    v_lshl_add_u32 v2, v225, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v225, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d184:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v224
    s_cbranch_execz .L_0d1b4
    s_wait_loadcnt_dscnt 0x1
    v_lshl_add_u32 v2, v224, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v224, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d1b4:
    s_or_b32 exec_lo, exec_lo, s5
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v223
    s_cbranch_execz .L_0d1e4
    s_wait_loadcnt_dscnt 0x1
    v_lshl_add_u32 v2, v223, 4, 0x1bdb0
    global_load_async_to_lds_b128 v2, v223, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d1e4:
    s_or_b32 exec_lo, exec_lo, s5
    s_wait_loadcnt_dscnt 0x1
    v_add_nc_u32_e32 v2, 0x700, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d21c
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d21c:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x800, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d250
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d250:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x900, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d284
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d284:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xa00, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d2b8
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d2b8:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xb00, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d2ec
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d2ec:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xc00, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d320
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d320:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xd00, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d354
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d354:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xe00, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d388
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d388:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0xf00, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d3bc
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d3bc:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1000, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d3f0
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d3f0:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1100, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d424
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d424:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1200, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d458
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d458:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1300, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d48c
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d48c:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1400, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d4c0
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d4c0:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v2, 0x1500, v196
    s_mov_b32 s5, exec_lo
    v_cmpx_gt_i32_e32 0x1540, v2
    s_cbranch_execz .L_0d4f4
    v_lshl_add_u32 v3, v2, 4, 0x1bdb0
    global_load_async_to_lds_b128 v3, v2, s[6:7] scale_offset th:TH_LOAD_NT
.L_0d4f4:
    s_or_b32 exec_lo, exec_lo, s5
.L_0d4f8:
    s_mov_b32 s5, exec_lo
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    v_cmpx_eq_u32_e32 7, v1
    s_cbranch_execz .L_0d598
    s_wait_loadcnt_dscnt 0x1
    v_min_i32_e32 v2, 4, v197
    s_wait_dscnt 0x0
    global_load_b64 v[4:5], v2, s[8:9] scale_offset scope:SCOPE_SYS
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s13, v5
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_0d598
    v_lshlrev_b32_e32 v194, 3, v2
    s_mov_b64 s[6:7], 0
    v_add_nc_u64_e32 v[2:3], s[8:9], v[194:195]
    s_mov_b32 s8, 0
.L_0d55c:
    s_sleep 1
    global_load_b64 v[4:5], v[2:3], off scope:SCOPE_SYS
    v_cmp_lt_u64_e64 s9, 0x8f0d17e, s[6:7]
    s_add_nc_u64 s[6:7], s[6:7], 1
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s13, v5
    s_or_b32 s9, s9, vcc_lo
    s_and_b32 s9, exec_lo, s9
    s_or_b32 s8, s9, s8
    s_and_not1_b32 exec_lo, exec_lo, s8
    s_cbranch_execnz .L_0d55c
.L_0d598:
    s_or_b32 exec_lo, exec_lo, s5
    s_and_b32 s5, s14, exec_lo
    s_cselect_b32 s5, 1, 0
    s_cmp_lg_u32 s5, 1
    s_cbranch_scc1 .L_0d5b0
    s_wait_storecnt 0x0
.L_0d5b0:
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_and_b32 s6, s0, s14
    s_barrier_wait 1
    s_and_saveexec_b32 s5, s6
    s_cbranch_execz .L_0d5fc
    s_mov_b32 s6, exec_lo
    s_wait_loadcnt_dscnt 0x1
    v_mbcnt_lo_u32_b32 v2, s6, 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v2
    s_and_b32 s7, exec_lo, vcc_lo
    s_mov_b32 exec_lo, s7
    s_cbranch_execz .L_0d5fc
    s_bcnt1_i32_b32 s6, s6
    v_mov_b32_e32 v2, s6
    global_atomic_add_u32 v195, v2, s[42:43] offset:424 scope:SCOPE_DEV
.L_0d5fc:
    s_or_b32 exec_lo, exec_lo, s5
    v_readfirstlane_b32 s5, v240
    s_cmp_lg_u32 s5, 0
    s_cbranch_scc1 .L_0d624
    s_sub_co_i32 s5, s74, 39
    s_wait_storecnt 0x0
    s_wait_loadcnt_dscnt 0x0
    v_mov_b32_e32 v2, s5
    ds_store_b32 v243, v2
.L_0d624:
    s_wait_loadcnt_dscnt 0x1
    v_add_nc_u32_e32 v2, 0, v211
    s_mul_i32 s83, s12, 40
    s_add_co_i32 s83, s83, s35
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
    v_min_i32_e32 v2, 14, v197
    s_bcnt1_i32_b32 s11, vcc_lo
    s_bcnt1_i32_b32 s8, s5
    s_bcnt1_i32_b32 s9, s6
    s_add_co_i32 s12, s8, s11
    s_bcnt1_i32_b32 s10, s7
    s_add_co_i32 s13, s12, s9
    v_lshl_add_u32 v2, v2, 2, 0
    s_add_co_i32 s8, s13, s10
    s_mul_i32 s9, s8, 18
    s_mul_i32 s14, s9, s83
    s_min_i32 s10, s83, s9
    s_mul_hi_i32 s15, s14, 0x88888889
    ds_load_b32 v3, v2 offset:5712
    s_add_co_i32 s15, s15, s14
    s_lshr_b32 s16, s15, 31
    s_ashr_i32 s15, s15, 7
    s_add_co_i32 s15, s15, s16
    s_mul_i32 s16, s15, 0xf0
    s_cmp_lg_u32 s14, s16
    s_cselect_b32 s16, -1, 0
    s_cmp_lt_i32 s14, 0
    s_cselect_b32 s14, -1, 0
    s_and_b32 s14, s14, s16
    s_sub_co_ci_u32 s14, s15, 0
    s_add_co_i32 s15, s83, 1
    s_min_i32 s16, s15, s9
    s_mul_i32 s9, s9, s15
    s_mul_hi_i32 s15, s9, 0x88888889
    s_add_co_i32 s15, s15, s9
    s_lshr_b32 s18, s15, 31
    s_ashr_i32 s15, s15, 7
    s_add_co_i32 s15, s15, s18
    s_mul_i32 s18, s15, 0xf0
    s_cmp_lg_u32 s9, s18
    s_cselect_b32 s18, -1, 0
    s_cmp_lt_i32 s9, 0
    s_cselect_b32 s9, -1, 0
    s_and_b32 s9, s9, s18
    s_sub_co_ci_u32 s15, s15, 0
    s_cmp_lt_u32 s8, 14
    s_cselect_b32 s9, s10, s14
    v_readfirstlane_b32 s14, v222
    s_cselect_b32 s8, s16, s15
    s_add_co_i32 s10, s8, -1
    s_add_co_i32 s14, s9, s14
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
    v_lshrrev_b32_e64 v2, v197, s5
    s_cselect_b32 s11, s11, 0x60
    v_and_b32_e32 v2, 1, v2
    v_cmp_eq_u32_e32 vcc_lo, 1, v2
    v_mbcnt_lo_u32_b32 v2, s5, 0
    s_sub_co_i32 s5, s14, s6
    v_cmp_eq_u32_e64 s5, s5, v2
    s_and_b32 s5, s5, vcc_lo
    v_cndmask_b32_e64 v2, 0, 1, s5
    v_cmp_ne_u32_e64 s5, 0, v2
    v_lshl_add_u32 v2, v1, 7, 0x11800
    s_add_co_i32 s5, s5, -1
    s_bcnt1_i32_b32 s5, s5
    s_add_co_i32 s11, s11, s5
    v_cmp_gt_u32_e64 s5, 15, v197
    s_wait_dscnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s11, v3
    s_and_b32 s6, s5, vcc_lo
    v_cndmask_b32_e64 v3, 0, 1, s6
    v_cmp_ne_u32_e32 vcc_lo, 0, v3
    v_mbcnt_lo_u32_b32 v3, vcc_lo, 0
    v_cmp_gt_u32_e64 s5, 16, v3
    s_and_b32 s6, s5, s6
    s_and_saveexec_b32 s5, s6
    v_lshl_or_b32 v3, v3, 2, v2
    ds_store_b32 v3, v197
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u32_e32 v3, s9, v222
    s_bcnt1_i32_b32 s16, vcc_lo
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
    v_sub_nc_u32_e32 v168, v160, v4
    s_and_saveexec_b32 s18, vcc_lo
    s_cbranch_execz .L_0e3a0
    v_lshlrev_b32_e32 v3, 2, v212
    v_cmp_gt_u32_e64 s5, s16, v212
    v_lshlrev_b32_e32 v4, 1, v212
    v_lshlrev_b32_e32 v5, 6, v220
    s_mul_i32 s6, s11, 0x320000
    s_mov_b32 s7, s41
    v_cndmask_b32_e64 v3, 0, v3, s5
    v_add_nc_u32_e32 v7, -15, v4
    v_cmp_gt_u32_e64 s5, 8, v212
    v_mul_u32_u24_e32 v194, 0xa000, v219
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[56:57], s[6:7], s[48:49]
    v_or_b32_e32 v2, v3, v2
    v_lshrrev_b32_e32 v3, 1, v219
    v_cndmask_b32_e64 v166, v7, v4, s5
    v_readfirstlane_b32 s19, v240
    s_mul_i32 s30, s11, 0x32000
    ds_load_b32 v6, v2
    v_mul_u32_u24_e32 v8, 0x1400, v3
    v_add_nc_u64_e32 v[2:3], s[56:57], v[194:195]
    s_mov_b32 s31, s41
    s_mul_i32 s7, s19, 0x3000
    s_add_nc_u64 s[58:59], s[30:31], s[50:51]
    v_and_or_b32 v130, v5, 64, v8
    s_or_b32 s30, s7, 0xb00
    v_mad_nc_u64_u32 v[2:3], 0x28000, v168, v[2:3]
    v_mov_b32_e32 v131, v195
    v_lshlrev_b32_e32 v132, 2, v166
    s_mov_b32 s8, 0x20000
    s_brev_b32 s9, 32
    s_mov_b32 s10, 0x10000
    v_add_nc_u64_e32 v[4:5], s[58:59], v[130:131]

// ==== shared expert: gate/up (1/5) ====
    v_ashrrev_i32_e32 v133, 31, v132
    s_brev_b32 s11, 32
    s_mov_b32 s12, 1
    s_movk_i32 s13, 0x400
    s_mov_b32 s14, 0x10000
    s_wait_dscnt 0x0
    v_mul_hi_i32 v9, 0x55555556, v6
    v_cmp_gt_i32_e64 s5, 0, v6
    v_mad_nc_u64_u32 v[156:157], 0x2800, v168, v[4:5]
    s_mov_b32 s15, 0
    s_mov_b32 s24, 0x20000
    s_mov_b32 s25, 0x100000
    s_mov_b32 s26, 0x10000
    s_mov_b32 s27, 0x100000
    v_lshrrev_b32_e32 v7, 31, v9
    s_mov_b32 s28, 1
    s_mov_b32 s29, 16
    s_mov_b32 s31, 0
    s_mov_b32 s52, 1
    v_add_nc_u32_e32 v7, v9, v7
    s_mov_b32 s48, 1
    v_lshl_add_u32 v8, v7, 1, v7
    v_cmp_ne_u32_e64 s6, v6, v8
    v_add_nc_u32_e32 v8, -15, v6
    s_and_b32 s5, s5, s6
    s_cmp_lt_u32 s19, 5
    v_subrev_co_ci_u32_e64 v7, null, 0, v7, s5
    v_cmp_lt_i32_e64 s5, 14, v6
    s_mov_b32 s6, 0x8080
    s_cselect_b32 s6, s6, 0x22c00
    v_cndmask_b32_e64 v167, v7, v8, s5
    s_add_co_i32 s6, s6, s7
    s_cmp_lt_i32 s19, 3
    v_readfirstlane_b32 s7, v3
    s_cselect_b32 s19, s30, s6
    v_readfirstlane_b32 s6, v2
    v_mad_nc_i64_i32 v[2:3], 0x1400, v167, s[44:45]
    v_mad_nc_i64_i32 v[134:135], 0xa0, v167, s[46:47]
    s_mov_b32 s30, 0x10000
    s_add_co_i32 s53, s19, 0x1000
    s_add_nc_u64 s[50:51], s[6:7], 0x1000
    s_bitset1_b32 s51, 31
    v_add_nc_u64_e32 v[158:159], v[2:3], v[206:207]
    s_or_b32 s55, s7, 0x80000000
    s_mov_b32 s54, s6
    s_wait_tensorcnt 0xa
    tensor_load_to_lds s[52:55], s[8:15] th:TH_LOAD_NT
    v_nop
    s_add_co_i32 s49, s19, 0x2000
    s_wait_tensorcnt 0xa
    tensor_load_to_lds s[48:51], s[8:15] th:TH_LOAD_NT
    v_nop
    s_add_nc_u64 s[50:51], s[6:7], 0x2000
    s_mov_b32 s48, 1
    v_add_nc_u64_e32 v[136:137], v[156:157], v[132:133]
    s_add_co_i32 s49, s19, 0x3000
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
    v_add_lshl_u32 v155, v166, v206, 4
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
    s_branch .L_0ddcc
.L_0dda8:
    v_add_nc_u64_e32 v[160:161], 32, v[160:161]
    v_add_nc_u64_e32 v[164:165], 0x2000, v[164:165]
    s_add_nc_u64 s[6:7], s[6:7], 0x400
    s_add_co_i32 s5, s5, 2
    s_cmp_lg_u32 s6, 0x1000
    s_cbranch_scc0 .L_0e26c
.L_0ddcc:
    s_mul_i32 s48, s5, 0xab

// ==== expert choice (top-k of the router scores) ====
    s_wait_tensorcnt 0x2
    s_bfe_u32 s50, s48, 0x70009
    s_mul_i32 s50, s50, 3
    s_sub_co_i32 s50, s5, s50
    s_and_b32 s50, s50, 0xff
    s_lshl_b32 s50, s50, 12
    s_add_co_i32 s57, s50, s53
    v_add_nc_u32_e32 v169, s57, v155
    ds_load_b128 v[170:173], v169
    ds_load_b128 v[174:177], v169 offset:512
    ds_load_b128 v[178:181], v169 offset:1024
    ds_load_b128 v[182:185], v169 offset:1536
    v_add_nc_u64_e32 v[166:167], s[6:7], v[158:159]
    v_add_nc_u64_e32 v[186:187], s[6:7], v[162:163]
    s_wait_loadcnt_dscnt 0x2a02
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[170:177], v[114:129], v[130:137], v153, v152 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x3
    global_load_b128 v[114:117], v[166:167], off offset:1024
    global_load_b128 v[118:121], v[166:167], off offset:1056
    global_load_b128 v[122:125], v[166:167], off offset:1088
    global_load_b128 v[126:129], v[166:167], off offset:1120
    global_load_b32 v152, v[160:161], off offset:-28
    global_load_b32 v153, v[186:187], off offset:1024 th:TH_LOAD_NT
    ds_load_b128 v[170:173], v169 offset:2048
    ds_load_b128 v[174:177], v169 offset:2560
    s_wait_loadcnt_dscnt 0x2a02
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[178:185], v[98:113], v[130:137], v151, v150 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x3
    global_load_b128 v[98:101], v[166:167], off offset:1152
    global_load_b128 v[102:105], v[166:167], off offset:1184
    global_load_b128 v[106:109], v[166:167], off offset:1216
    global_load_b128 v[110:113], v[166:167], off offset:1248
    global_load_b32 v150, v[160:161], off offset:-24
    global_load_b32 v151, v[186:187], off offset:1152 th:TH_LOAD_NT
    ds_load_b128 v[178:181], v169 offset:3072
    ds_load_b128 v[182:185], v169 offset:3584
    s_wait_loadcnt_dscnt 0x2a02
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[170:177], v[82:97], v[130:137], v149, v148 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x3
    global_load_b128 v[82:85], v[166:167], off offset:1280
    global_load_b128 v[86:89], v[166:167], off offset:1312
    global_load_b128 v[90:93], v[166:167], off offset:1344
    global_load_b128 v[94:97], v[166:167], off offset:1376
    global_load_b32 v148, v[160:161], off offset:-20
    global_load_b32 v149, v[186:187], off offset:1280 th:TH_LOAD_NT
    s_wait_loadcnt_dscnt 0x2a00
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[178:185], v[66:81], v[130:137], v147, v146 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x3
    global_load_b128 v[66:69], v[166:167], off offset:1408
    global_load_b128 v[70:73], v[166:167], off offset:1440
    global_load_b128 v[74:77], v[166:167], off offset:1472
    global_load_b128 v[78:81], v[166:167], off offset:1504
    global_load_b32 v146, v[160:161], off offset:-16
    global_load_b32 v147, v[186:187], off offset:1408 th:TH_LOAD_NT
    s_addk_co_i32 s48, 0xab
    v_nop
    v_nop
    v_nop
    v_add_nc_u64_e32 v[170:171], s[72:73], v[164:165]
    s_bfe_u32 s48, s48, 0x70009
    s_mov_b32 s56, 1
    s_mul_i32 s48, s48, 3
    s_wait_dscnt 0x0
    s_sub_co_i32 s48, s5, s48
    v_readfirstlane_b32 s50, v171
    s_add_co_i32 s48, s48, 1
    s_and_b32 s48, s48, 0xff
    v_readfirstlane_b32 s58, v170
    s_lshl_b32 s48, s48, 12
    s_or_b32 s59, s50, 0x80000000
    s_wait_tensorcnt 0xa
    tensor_load_to_lds s[56:59], s[8:15] th:TH_LOAD_NT
    v_nop
    s_add_co_i32 s57, s48, s53
    s_wait_tensorcnt 0x2
    v_add_nc_u32_e32 v169, s57, v155
    ds_load_b128 v[170:173], v169
    ds_load_b128 v[174:177], v169 offset:512
    ds_load_b128 v[178:181], v169 offset:1024
    ds_load_b128 v[182:185], v169 offset:1536
    s_wait_loadcnt_dscnt 0x2a02
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[170:177], v[50:65], v[130:137], v145, v144 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x3
    global_load_b128 v[50:53], v[166:167], off offset:1536
    global_load_b128 v[54:57], v[166:167], off offset:1568
    global_load_b128 v[58:61], v[166:167], off offset:1600
    global_load_b128 v[62:65], v[166:167], off offset:1632
    global_load_b32 v144, v[160:161], off offset:-12
    global_load_b32 v145, v[186:187], off offset:1536 th:TH_LOAD_NT
    ds_load_b128 v[170:173], v169 offset:2048
    ds_load_b128 v[174:177], v169 offset:2560
    s_wait_loadcnt_dscnt 0x2a02
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[178:185], v[34:49], v[130:137], v143, v142 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x3
    global_load_b128 v[34:37], v[166:167], off offset:1664
    global_load_b128 v[38:41], v[166:167], off offset:1696
    global_load_b128 v[42:45], v[166:167], off offset:1728
    global_load_b128 v[46:49], v[166:167], off offset:1760
    global_load_b32 v142, v[160:161], off offset:-8
    global_load_b32 v143, v[186:187], off offset:1664 th:TH_LOAD_NT
    ds_load_b128 v[178:181], v169 offset:3072
    ds_load_b128 v[182:185], v169 offset:3584
    s_wait_loadcnt_dscnt 0x2a02
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[170:177], v[18:33], v[130:137], v141, v140 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x3
    global_load_b128 v[18:21], v[166:167], off offset:1792
    global_load_b128 v[22:25], v[166:167], off offset:1824
    global_load_b128 v[26:29], v[166:167], off offset:1856
    global_load_b128 v[30:33], v[166:167], off offset:1888
    global_load_b32 v140, v[160:161], off offset:-4
    global_load_b32 v141, v[186:187], off offset:1792 th:TH_LOAD_NT
    s_wait_loadcnt_dscnt 0x2a00
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[178:185], v[2:17], v[130:137], v139, v138 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x3
    global_load_b128 v[2:5], v[166:167], off offset:1920
    global_load_b128 v[6:9], v[166:167], off offset:1952
    global_load_b128 v[10:13], v[166:167], off offset:1984
    global_load_b128 v[14:17], v[166:167], off offset:2016
    global_load_b32 v138, v[160:161], off
    global_load_b32 v139, v[186:187], off offset:1920 th:TH_LOAD_NT
    s_wait_dscnt 0x0
    s_mov_b32 s48, -1
    s_cmp_eq_u32 s6, 0xc00
    s_cbranch_scc1 .L_0e230
    v_readfirstlane_b32 s48, v165
    s_mov_b32 s56, 1
    v_readfirstlane_b32 s58, v164
    s_or_b32 s59, s48, 0x80000000
    s_mov_b32 s48, 0
    s_wait_tensorcnt 0xa
    tensor_load_to_lds s[56:59], s[8:15] th:TH_LOAD_NT
    v_nop
.L_0e230:
    s_and_b32 s48, s48, exec_lo
    s_cselect_b32 s48, 1, 0
    s_cmp_lg_u32 s48, 1
    s_cbranch_scc1 .L_0dda8
    v_readfirstlane_b32 s48, v157
    s_mov_b32 s56, 1
    v_readfirstlane_b32 s58, v156
    s_or_b32 s59, s48, 0x80000000
    s_wait_tensorcnt 0xa
    tensor_load_to_lds s[56:59], s[24:31] th:TH_LOAD_NT
    v_nop
    s_branch .L_0dda8
.L_0e26c:
    v_add_nc_u32_e32 v160, s49, v155
    v_add3_u32 v155, 0, s19, v155
    s_wait_tensorcnt 0x2
    ds_load_b128 v[156:159], v160
    ds_load_b128 v[160:163], v160 offset:512
    ds_load_b128 v[170:173], v155 offset:13312
    ds_load_b128 v[174:177], v155 offset:13824
    s_wait_loadcnt_dscnt 0x2a02
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[156:163], v[114:129], v[130:137], v153, v152 matrix_a_fmt:MATRIX_FMT_FP4
    ds_load_b128 v[114:117], v155 offset:14336
    ds_load_b128 v[118:121], v155 offset:14848
    s_wait_loadcnt_dscnt 0x2402
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[170:177], v[98:113], v[130:137], v151, v150 matrix_a_fmt:MATRIX_FMT_FP4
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
.L_0e3a0:
    s_or_b32 exec_lo, exec_lo, s18
    v_nop
    v_nop
    v_nop
    v_nop
    v_minimum_f32 v3, 0x41200000, v132
    v_minimum_f32 v2, 0x41200000, v130
    v_minimum_f32 v5, 0x41200000, v133
    v_minimum_f32 v4, 0x41200000, v131
    v_permlanex16_b32 v14, v130, s34, 0xfedcba98
    v_permlanex16_b32 v15, v132, s34, 0xfedcba98
    v_pk_mul_f32 v[6:7], v[2:3], s[68:69] op_sel_hi:[1,0]
    v_permlanex16_b32 v18, v131, s34, 0xfedcba98
    v_pk_mul_f32 v[8:9], v[4:5], s[68:69] op_sel_hi:[1,0]
    v_permlanex16_b32 v19, v133, s34, 0xfedcba98
    v_minimummaximum_f32 v15, v15, 0x41200000, s17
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
    v_minimummaximum_f32 v14, v14, 0x41200000, s17
    v_add_f32_e32 v11, 1.0, v11
    v_minimummaximum_f32 v19, v19, 0x41200000, s17
    v_add_f32_e32 v16, 1.0, v12
    v_rcp_f32_e32 v10, v10
    v_add_f32_e32 v17, 1.0, v13
    v_rcp_f32_e32 v11, v11
    v_pk_mul_f32 v[12:13], v[6:7], s[68:69] op_sel_hi:[1,0]
    v_rcp_f32_e32 v16, v16
    v_minimummaximum_f32 v18, v18, 0x41200000, s17
    v_rcp_f32_e32 v17, v17
    s_min_u32 s5, s16, 16
    v_exp_f32_e32 v12, v12
    v_cmp_gt_u32_e64 s5, s5, v197
    v_pk_mul_f32 v[2:3], v[2:3], v[10:11]
    v_pk_mul_f32 v[10:11], v[8:9], s[68:69] op_sel_hi:[1,0]
    v_exp_f32_e32 v13, v13
    v_pk_mul_f32 v[4:5], v[4:5], v[16:17]
    v_pk_mul_f32 v[2:3], v[14:15], v[2:3]
    v_exp_f32_e32 v10, v10
    v_add_f32_e32 v12, 1.0, v12
    v_exp_f32_e32 v11, v11
    v_permlanex16_b32 v16, v137, s34, 0xfedcba98
    v_add_f32_e32 v13, 1.0, v13
    v_cvt_pk_bf16_f32 v14, v2, v3
    v_pk_mul_f32 v[2:3], v[18:19], v[4:5]
    v_rcp_f32_e32 v4, v12
    v_add_f32_e32 v10, 1.0, v10
    v_rcp_f32_e32 v5, v13
    v_add_f32_e32 v11, 1.0, v11
    v_cvt_pk_bf16_f32 v15, v2, v3
    v_permlanex16_b32 v12, v134, s34, 0xfedcba98
    v_rcp_f32_e32 v2, v10
    v_permlanex16_b32 v13, v136, s34, 0xfedcba98
    v_rcp_f32_e32 v3, v11
    v_permlanex16_b32 v17, v135, s34, 0xfedcba98
    v_pk_mul_f32 v[6:7], v[6:7], v[4:5]
    v_minimummaximum_f32 v10, v12, 0x41200000, s17
    v_minimummaximum_f32 v11, v13, 0x41200000, s17
    v_minimummaximum_f32 v13, v16, 0x41200000, s17
    v_minimummaximum_f32 v12, v17, 0x41200000, s17
    v_lshlrev_b32_e32 v4, 16, v14
    v_pk_mul_f32 v[8:9], v[8:9], v[2:3]
    v_lshlrev_b32_e32 v2, 16, v15
    v_pk_mul_f32 v[6:7], v[6:7], v[10:11]
    v_and_b32_e32 v5, 0xffff0000, v14
    v_and_b32_e32 v3, 0xffff0000, v15
    v_pk_mul_f32 v[8:9], v[8:9], v[12:13]
    v_maximum3_f32 v10, |v4|, 0, |v2|
    v_cvt_pk_bf16_f32 v7, v6, v7
    v_lshlrev_b32_e32 v11, 2, v221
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
    s_cbranch_execz .L_0e870
    v_lshlrev_b32_e32 v10, 7, v220
    v_mul_lo_u32 v194, 0x48, v168
    v_mad_u32 v19, v154, 5, v197
    v_and_or_b32 v10, 0x600, v10, v211
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[16:17], s[70:71], v[194:195]
    v_add_nc_u32_e32 v10, 0, v10
    v_lshlrev_b32_e32 v194, 4, v219
    v_add_nc_u32_e32 v11, 0x11800, v10
    v_add_nc_u32_e32 v12, 0x11880, v10
    v_add_nc_u32_e32 v13, 0x11900, v10
    v_add_nc_u32_e32 v10, 0x11980, v10
    ds_load_b32 v11, v11
    ds_load_b32 v12, v12
    ds_load_b32 v13, v13
    ds_load_b32 v10, v10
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
    v_mov_b32_e32 v15, s96
    v_fma_f32 v11, -v11, v13, v14
    v_div_fmas_f32 v11, v11, v12, v13
    v_mov_b16_e32 v12.h, 0
    v_mov_b32_e32 v13, s96
    v_div_fixup_f32 v10, v11, 0x43e00000, v10
    v_mov_b16_e32 v14.l, v12.h
    v_mov_b16_e32 v14.h, v12.h

// ==== shared expert: gate/up (2/5) ====
    v_mov_b16_e32 v12.l, v12.h
    v_and_b32_e32 v11, 0x7fffff, v10
    v_bfe_u32 v10, v10, 23, 8
    v_cmp_ne_u32_e32 vcc_lo, 0, v11
    v_add_co_ci_u32_e64 v10, null, 0, v10, vcc_lo
    v_cmp_eq_u32_e32 vcc_lo, 0, v219
    v_med3_u32 v10, v10, 1, 0xfe
    v_lshlrev_b32_e32 v11, 23, v10
    v_sub_nc_u32_e32 v18, 0x7f000000, v11
    v_pk_mul_f32 v[20:21], v[18:19], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[2:3], v[18:19], v[2:3] op_sel_hi:[0,1]
    v_mad_nc_u64_u32 v[4:5], 0x510, v19, v[16:17]
    v_pk_mul_f32 v[6:7], v[18:19], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[18:19], v[8:9] op_sel_hi:[0,1]
    v_maximumminimum_f32 v11, v21, s61, 0x43e00000
    v_maximumminimum_f32 v16, v20, s61, 0x43e00000
    v_maximumminimum_f32 v17, v3, s61, 0x43e00000
    v_maximumminimum_f32 v18, v2, s61, 0x43e00000
    v_maximumminimum_f32 v7, v7, s61, 0x43e00000
    v_maximumminimum_f32 v6, v6, s61, 0x43e00000
    v_maximumminimum_f32 v8, v8, s61, 0x43e00000
    v_maximumminimum_f32 v9, v9, s61, 0x43e00000
    v_add_nc_u64_e32 v[2:3], v[4:5], v[194:195]
    v_cvt_pk_fp8_f32 v14.l, v16, v18
    v_cvt_pk_fp8_f32 v14.h, v11, v17 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v12.l, v6, v8
    v_cvt_pk_fp8_f32 v12.h, v7, v9 op_sel:[0,0,1]
    s_clause 0x1
    global_store_b64 v[2:3], v[14:15], off scope:SCOPE_SYS
    global_store_b64 v[2:3], v[12:13], off offset:8 scope:SCOPE_SYS
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_0e870
    v_mov_b32_e32 v11, s96
    global_store_b64 v[4:5], v[10:11], off offset:64 scope:SCOPE_SYS
.L_0e870:
    s_or_b32 exec_lo, exec_lo, s5
    s_cmp_lt_i32 s83, 0xb8
    s_cbranch_scc1 .L_0f42c
    v_readfirstlane_b32 s5, v240
    s_addk_co_i32 s83, 0xff58
    s_mov_b32 s10, 0x8080
    s_lshr_b32 s6, s83, 2
    v_mul_u32_u24_e32 v18, 20, v1
    s_mulk_i32 s6, 0xa0
    s_mul_i32 s8, s5, 0x3000
    s_ashr_i32 s7, s6, 31
    s_or_b32 s9, s8, 0xb00
    s_cmp_lt_u32 s5, 5
    v_mul_u32_u24_e32 v2, 5, v1
    s_cselect_b32 s10, s10, 0x22c00
    s_mul_u64 s[6:7], s[6:7], 0x880
    s_add_co_i32 s10, s10, s8
    s_cmp_lt_i32 s5, 3
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[6:7], s[94:95], s[6:7]
    s_cselect_b32 s5, s9, s10
    s_and_b32 s8, s35, 3
    v_mov_b32_e32 v3, v195
    v_or_b32_e32 v4, s8, v18
    v_lshl_or_b32 v19, v2, 2, s8
    v_mov_b32_e32 v5, v195
    v_lshlrev_b32_e32 v20, 4, v214
    v_mov_b32_e32 v11, v195
    v_mul_u32_u24_e32 v194, 0x880, v4
    v_add_nc_u32_e32 v2, 4, v19
    v_mov_b32_e32 v9, v195
    s_add_co_i32 s9, s5, 0x1800
    s_add_co_i32 s10, s5, 0x2100
    v_add_nc_u64_e32 v[6:7], s[6:7], v[194:195]
    v_lshlrev_b32_e32 v194, 4, v197
    v_mul_u32_u24_e32 v10, 0x880, v2
    v_or_b32_e32 v25, s9, v20
    s_add_co_i32 s11, s5, 0x2a00
    s_add_co_i32 s8, s5, 0x3300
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
    s_addk_co_i32 s5, 0x3c00
    global_load_async_to_lds_b128 v16, v[10:11], off th:TH_LOAD_NT
    v_mul_u32_u24_e32 v10, 0x880, v17
    v_mov_b32_e32 v11, v195
    global_load_async_to_lds_b128 v24, v[14:15], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[14:15], v[8:9], v[6:7]
    v_add_nc_u32_e32 v16, 0x1600, v23
    v_add_nc_u64_e32 v[10:11], s[6:7], v[10:11]
    v_add_nc_u64_e32 v[6:7], v[6:7], v[12:13]
    v_or_b32_e32 v17, s11, v20
    v_or_b32_e32 v24, s8, v20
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
    v_add3_u32 v22, 0x3100, 0, v22
    v_add_nc_u64_e32 v[10:11], v[10:11], v[12:13]
    v_add_nc_u64_e32 v[16:17], s[6:7], v[16:17]
    global_load_async_to_lds_b128 v19, v[6:7], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v22, v[14:15], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v24, v[10:11], off th:TH_LOAD_NT
    v_add_nc_u32_e32 v10, 0x1200, v58
    v_add_nc_u32_e32 v11, 0x2400, v23
    v_add_nc_u64_e32 v[6:7], v[16:17], v[194:195]
    v_add_nc_u64_e32 v[2:3], v[2:3], v[16:17]
    v_add_nc_u64_e32 v[4:5], v[4:5], v[16:17]
    v_add_nc_u32_e32 v14, 0x2600, v23
    global_load_async_to_lds_b128 v10, v[6:7], off th:TH_LOAD_NT

// ==== experts: gate/up (1/2) ====
    global_load_async_to_lds_b128 v11, v[2:3], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v14, v[4:5], off th:TH_LOAD_NT
    v_mad_co_u64_u32 v[6:7], null, 0x1400, v215, s[44:45]
    v_add_nc_u64_e32 v[2:3], v[8:9], v[16:17]
    v_or_b32_e32 v9, s5, v20
    v_mad_u32_u24 v14, v197, 48, v21
    v_mad_co_u64_u32 v[20:21], null, 0xa0, v215, s[46:47]
    v_mul_u32_u24_e32 v194, 0x280, v1
    v_add_nc_u32_e32 v8, 0x2800, v23
    v_add_nc_u64_e32 v[4:5], v[16:17], v[12:13]
    v_add_nc_u64_e32 v[10:11], v[6:7], v[206:207]
    v_mov_b32_e32 v19, v195
    v_or_b32_e32 v22, s9, v211
    global_load_async_to_lds_b128 v8, v[2:3], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v9, v[4:5], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[130:131], v[10:11], v[194:195]
    v_add_nc_u64_e32 v[132:133], v[20:21], v[18:19]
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
    v_mad_u32_u24 v46, v197, 48, v26
    s_clause 0x1
    global_load_b128 v[26:29], v[130:131], off offset:64
    global_load_b128 v[30:33], v[130:131], off offset:96
    global_load_b32 v123, v[132:133], off
    s_wait_asynccnt 0xf
    v_or_b32_e32 v50, s10, v211
    ds_load_b128 v[34:37], v46
    ds_load_b128 v[38:41], v46 offset:16
    ds_load_b128 v[42:45], v46 offset:32
    ds_load_b128 v[46:49], v46 offset:48
    ds_load_b32 v124, v50
    s_wait_dscnt 0x0
    s_clause 0x1
    global_load_b128 v[50:53], v[130:131], off offset:128
    global_load_b128 v[54:57], v[130:131], off offset:160
    v_mad_u32_u24 v129, v197, 48, v58
    s_clause 0x1
    global_load_b128 v[58:61], v[130:131], off offset:192
    global_load_b128 v[62:65], v[130:131], off offset:224
    global_load_b32 v125, v[132:133], off offset:4
    s_wait_asynccnt 0xa
    v_or_b32_e32 v82, s11, v211
    ds_load_b128 v[66:69], v129
    ds_load_b128 v[70:73], v129 offset:16
    ds_load_b128 v[74:77], v129 offset:32
    ds_load_b128 v[78:81], v129 offset:48
    ds_load_b32 v126, v82
    s_wait_dscnt 0x0
    s_clause 0x3
    global_load_b128 v[82:85], v[130:131], off offset:256
    global_load_b128 v[86:89], v[130:131], off offset:288
    global_load_b128 v[90:93], v[130:131], off offset:320
    global_load_b128 v[94:97], v[130:131], off offset:352
    global_load_b32 v127, v[132:133], off offset:8
    v_mad_u32_u24 v110, v197, 48, v98
    v_or_b32_e32 v114, s8, v211
    s_wait_asynccnt 0x5
    ds_load_b128 v[98:101], v110
    ds_load_b128 v[102:105], v110 offset:16
    ds_load_b128 v[106:109], v110 offset:32
    ds_load_b128 v[110:113], v110 offset:48
    ds_load_b32 v128, v114
    s_wait_dscnt 0x0
    v_or_b32_e32 v134, s5, v211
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
    ds_load_b128 v[2:5], v129 offset:4608
    ds_load_b128 v[6:9], v129 offset:4624
    s_wait_loadcnt_dscnt 0xa0c
    v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[34:49], v[50:65], v[114:121], v124, v125
    ds_load_b128 v[10:13], v129 offset:4640
    ds_load_b128 v[14:17], v129 offset:4656
    ds_load_b32 v50, v134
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
    v_add_nc_u32_e32 v18, 0x11800, v213
    s_wait_loadcnt_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[2:17], v[34:49], v[114:121], v50, v51
    v_add_nc_u32_e32 v19, 0x11810, v213
    ds_store_b128 v18, v[114:117]
    ds_store_b128 v19, v[118:121]
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 0, v1
    s_cbranch_execz .L_0f428
    v_nop
    v_nop
    v_lshlrev_b32_e32 v2, 5, v197
    v_cmp_gt_u32_e32 vcc_lo, 5, v197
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
    v_permlanex16_b32 v10, v2, s34, 0xfedcba98
    v_permlanex16_b32 v12, v3, s34, 0xfedcba98
    v_permlanex16_b32 v14, v4, s34, 0xfedcba98
    v_permlanex16_b32 v15, v5, s34, 0xfedcba98
    v_permlanex16_b32 v11, v6, s34, 0xfedcba98
    v_permlanex16_b32 v13, v7, s34, 0xfedcba98
    v_permlanex16_b32 v16, v8, s34, 0xfedcba98
    v_permlanex16_b32 v17, v9, s34, 0xfedcba98
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_0f428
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
    v_minimummaximum_f32 v17, v17, 0x41200000, s17
    v_exp_f32_e32 v24, v19
    v_minimummaximum_f32 v16, v16, 0x41200000, s17
    v_exp_f32_e32 v25, v18
    v_nop
    v_pk_mul_f32 v[18:19], v[4:5], s[68:69] op_sel_hi:[1,0]
    v_pk_mul_f32 v[22:23], v[2:3], s[68:69] op_sel_hi:[1,0]
    v_exp_f32_e32 v21, v21
    v_minimummaximum_f32 v15, v15, 0x41200000, s17
    v_exp_f32_e32 v20, v20
    v_minimummaximum_f32 v14, v14, 0x41200000, s17
    v_exp_f32_e32 v26, v19
    v_nop
    v_add_f32_e32 v19, 1.0, v24
    v_add_f32_e32 v24, 1.0, v25
    v_exp_f32_e32 v25, v18
    v_minimummaximum_f32 v13, v13, 0x41200000, s17
    v_exp_f32_e32 v23, v23
    s_lshl_b32 s6, s83, 2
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
    v_minimummaximum_f32 v17, v12, 0x41200000, s17
    v_rcp_f32_e32 v20, v22
    v_minimummaximum_f32 v16, v10, 0x41200000, s17
    v_rcp_f32_e32 v23, v24
    v_minimummaximum_f32 v12, v11, 0x41200000, s17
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
    v_mad_u32_u24 v10, 0x120, v197, s6
    v_or_b32_e32 v2, v3, v6
    v_and_b32_e32 v6, 0xffff0000, v8
    v_and_b32_e32 v9, 0xffff0000, v4
    v_and_b32_e32 v8, 0xffff, v8
    v_and_b32_e32 v11, 0xffff, v4
    v_or_b32_e32 v4, v5, v7
    v_mov_b32_e32 v5, s96
    v_mov_b32_e32 v3, s96
    v_or_b32_e32 v6, v6, v8
    v_or_b32_e32 v8, v9, v11
    v_mov_b32_e32 v9, s96
    v_mov_b32_e32 v7, s96
    s_clause 0x3
    global_store_b64 v10, v[4:5], s[92:93] scale_offset scope:SCOPE_SYS
    global_store_b64 v10, v[2:3], s[92:93] offset:8 scale_offset scope:SCOPE_SYS
    global_store_b64 v10, v[8:9], s[92:93] offset:16 scale_offset scope:SCOPE_SYS
    global_store_b64 v10, v[6:7], s[92:93] offset:24 scale_offset scope:SCOPE_SYS
.L_0f428:
    s_or_b32 exec_lo, exec_lo, s5
.L_0f42c:
    s_mov_b32 s6, 0
.L_0f430:
    s_and_b32 vcc_lo, exec_lo, s6
    s_cbranch_vccz .L_130f0
    v_cmp_eq_u32_e64 s5, 0, v1
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    s_and_saveexec_b32 s9, s5
    s_cbranch_execz .L_0f5dc
    s_clause 0x4
    global_load_b64 v[2:3], v197, s[98:99] scale_offset scope:SCOPE_SYS
    global_load_b64 v[4:5], v197, s[98:99] offset:256 scale_offset scope:SCOPE_SYS
    global_load_b64 v[6:7], v197, s[98:99] offset:512 scale_offset scope:SCOPE_SYS
    global_load_b64 v[8:9], v197, s[98:99] offset:768 scale_offset scope:SCOPE_SYS
    global_load_b64 v[10:11], v197, s[98:99] offset:1024 scale_offset scope:SCOPE_SYS
    s_wait_loadcnt 0x4
    v_cmp_ne_u32_e32 vcc_lo, s97, v3
    s_wait_loadcnt 0x3
    v_cmp_ne_u32_e64 s6, s97, v5
    s_wait_loadcnt 0x2
    v_cmp_ne_u32_e64 s7, s97, v7
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e64 s8, s97, v9
    s_or_b32 s6, vcc_lo, s6
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s97, v11
    s_or_b32 s6, s6, s7
    s_or_b32 s6, s6, s8
    s_or_b32 s6, s6, vcc_lo
    s_and_b32 exec_lo, exec_lo, s6
    s_cbranch_execz .L_0f5dc
    v_lshlrev_b32_e32 v194, 3, v197
    s_mov_b64 s[10:11], 0
    s_mov_b32 s12, 0
    v_add_nc_u64_e32 v[2:3], s[98:99], v[194:195]
.L_0f504:
    v_cmp_gt_u64_e64 s6, 0x1388, s[10:11]
    s_sleep 1
    s_and_b32 vcc_lo, exec_lo, s6
    s_cbranch_vccz .L_0f5c8
.L_0f51c:
    s_clause 0x4
    global_load_b64 v[4:5], v[2:3], off scope:SCOPE_SYS
    global_load_b64 v[6:7], v[2:3], off offset:256 scope:SCOPE_SYS
    global_load_b64 v[8:9], v[2:3], off offset:512 scope:SCOPE_SYS
    global_load_b64 v[10:11], v[2:3], off offset:768 scope:SCOPE_SYS
    global_load_b64 v[12:13], v[2:3], off offset:1024 scope:SCOPE_SYS
    s_wait_loadcnt 0x4
    v_cmp_eq_u32_e32 vcc_lo, s97, v5
    s_wait_loadcnt 0x3
    v_cmp_eq_u32_e64 s6, s97, v7
    s_wait_loadcnt 0x2
    v_cmp_eq_u32_e64 s7, s97, v9
    s_wait_loadcnt 0x1
    v_cmp_eq_u32_e64 s8, s97, v11
    s_and_b32 s6, vcc_lo, s6
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s97, v13
    s_and_b32 s6, s6, s7
    v_cmp_lt_u64_e64 s7, 0x16e35e, s[10:11]
    s_and_b32 s6, s6, s8
    s_add_nc_u64 s[10:11], s[10:11], 1
    s_and_b32 s6, s6, vcc_lo
    s_or_b32 s6, s7, s6
    s_and_b32 s6, exec_lo, s6
    s_or_b32 s12, s6, s12
    s_and_not1_b32 exec_lo, exec_lo, s12
    s_cbranch_execnz .L_0f504
    s_branch .L_0f5dc
.L_0f5c8:
    s_sleep 0x7f
    s_sleep 0x7f
    s_sleep 0x7f
    s_sleep 0x7f
    s_branch .L_0f51c
.L_0f5dc:
    s_or_b32 exec_lo, exec_lo, s9
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_mov_b32 s6, exec_lo
    s_barrier_wait 1
    v_cmpx_gt_u32_e32 5, v1
    s_cbranch_execz .L_0f6fc
    v_lshlrev_b32_e32 v2, 10, v197
    v_cmp_eq_u32_e32 vcc_lo, 0, v197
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
    v_permlanex16_b32 v3, v2, s34, 0xfedcba98
    v_add_f32_e32 v2, v2, v3
    v_add_f32_dpp v2, v2, v2 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v2, v2, v2 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v2, v2, v2 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v3, v2 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_0f6fc
    v_add_f32_e32 v2, v2, v3
    v_lshlrev_b32_e32 v3, 2, v1
    v_mul_f32_e32 v2, 0x394ccccd, v2
    v_add3_u32 v3, 0, v3, 0x3e760
    v_add_f32_e32 v2, 0x1e3ce508, v2
    v_rsq_f32_e32 v2, v2
    ds_store_b32 v3, v2
.L_0f6fc:
    s_or_b32 exec_lo, exec_lo, s6
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_mov_b32 s6, exec_lo
    s_barrier_wait 1
    v_cmpx_gt_i32_e32 0x320, v196
    s_cbranch_execz .L_1003c
    v_mul_hi_i32 v2, 0x66666667, v196
    v_lshrrev_b32_e32 v3, 31, v2
    v_ashrrev_i32_e32 v2, 6, v2
    v_add_nc_u32_e32 v6, v2, v3
    v_mul_lo_u32 v8, 0xa0, v6
    v_sub_nc_u32_e32 v7, v196, v8
    v_cmp_ne_u32_e32 vcc_lo, v196, v8
    v_lshlrev_b32_e32 v2, 5, v7
    s_and_b32 s7, s1, vcc_lo
    v_ashrrev_i32_e32 v3, 31, v2
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[4:5], v[2:3], 1, s[100:101]
    v_cndmask_b32_e64 v3, 0, 1, s7
    global_load_b128 v[16:19], v[4:5], off offset:48
    s_wait_loadcnt 0x11
    global_load_b128 v[28:31], v[4:5], off offset:32
    v_sub_nc_u32_e32 v14, v6, v3
    s_clause 0x1
    global_load_b128 v[20:23], v[4:5], off
    global_load_b128 v[24:27], v[4:5], off offset:16
    v_mad_u32 v2, 0x1400, v14, v2
    v_ashrrev_i32_e32 v3, 31, v2
    v_lshl_add_u64 v[4:5], v[2:3], 1, s[88:89]
    v_lshlrev_b32_e32 v3, 2, v14
    s_clause 0x1
    global_load_b128 v[32:35], v[4:5], off
    global_load_b128 v[36:39], v[4:5], off offset:48
    s_wait_loadcnt 0x6
    s_clause 0x1
    global_load_b128 v[40:43], v[4:5], off offset:16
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
    v_maximumminimum_f32 v6, v48, s61, 0x43e00000
    v_maximumminimum_f32 v42, v49, s61, 0x43e00000
    v_maximumminimum_f32 v3, v3, s61, 0x43e00000
    v_maximumminimum_f32 v2, v2, s61, 0x43e00000
    v_maximumminimum_f32 v13, v13, s61, 0x43e00000
    v_maximumminimum_f32 v12, v12, s61, 0x43e00000
    v_maximumminimum_f32 v15, v15, s61, 0x43e00000
    v_maximumminimum_f32 v14, v14, s61, 0x43e00000
    v_maximumminimum_f32 v21, v21, s61, 0x43e00000
    v_maximumminimum_f32 v20, v20, s61, 0x43e00000
    v_maximumminimum_f32 v23, v23, s61, 0x43e00000
    v_maximumminimum_f32 v22, v22, s61, 0x43e00000
    v_maximumminimum_f32 v25, v25, s61, 0x43e00000
    v_maximumminimum_f32 v24, v24, s61, 0x43e00000
    v_maximumminimum_f32 v26, v26, s61, 0x43e00000
    v_maximumminimum_f32 v28, v28, s61, 0x43e00000
    v_maximumminimum_f32 v27, v27, s61, 0x43e00000
    v_maximumminimum_f32 v29, v29, s61, 0x43e00000
    v_maximumminimum_f32 v31, v31, s61, 0x43e00000
    v_maximumminimum_f32 v30, v30, s61, 0x43e00000
    v_maximumminimum_f32 v33, v33, s61, 0x43e00000
    v_maximumminimum_f32 v32, v32, s61, 0x43e00000
    v_maximumminimum_f32 v35, v35, s61, 0x43e00000
    v_maximumminimum_f32 v34, v34, s61, 0x43e00000
    v_maximumminimum_f32 v37, v37, s61, 0x43e00000
    v_maximumminimum_f32 v36, v36, s61, 0x43e00000
    v_maximumminimum_f32 v39, v39, s61, 0x43e00000

// ==== shared expert: gate/up (3/5) ====
    v_maximumminimum_f32 v38, v38, s61, 0x43e00000
    v_maximumminimum_f32 v41, v41, s61, 0x43e00000
    v_maximumminimum_f32 v40, v40, s61, 0x43e00000
    v_maximumminimum_f32 v4, v4, s61, 0x43e00000
    v_maximumminimum_f32 v5, v5, s61, 0x43e00000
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
.L_1003c:
    s_or_b32 exec_lo, exec_lo, s6
    s_mov_b32 s6, exec_lo
    v_cmpx_gt_i32_e32 0x320, v218
    s_cbranch_execz .L_10970
    v_mul_hi_i32 v2, 0x66666667, v218
    v_lshrrev_b32_e32 v3, 31, v2
    v_ashrrev_i32_e32 v2, 6, v2
    v_add_nc_u32_e32 v6, v2, v3
    v_mul_lo_u32 v8, 0xa0, v6
    v_sub_nc_u32_e32 v7, v218, v8
    v_cmp_ne_u32_e32 vcc_lo, v218, v8
    v_lshlrev_b32_e32 v2, 5, v7
    s_and_b32 s4, s4, vcc_lo
    v_ashrrev_i32_e32 v3, 31, v2
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[4:5], v[2:3], 1, s[100:101]
    v_cndmask_b32_e64 v3, 0, 1, s4
    global_load_b128 v[16:19], v[4:5], off offset:48
    s_wait_loadcnt 0x11
    global_load_b128 v[28:31], v[4:5], off offset:32
    v_sub_nc_u32_e32 v14, v6, v3
    s_clause 0x1
    global_load_b128 v[20:23], v[4:5], off
    global_load_b128 v[24:27], v[4:5], off offset:16
    v_mad_u32 v2, 0x1400, v14, v2
    v_ashrrev_i32_e32 v3, 31, v2
    v_lshl_add_u64 v[4:5], v[2:3], 1, s[88:89]
    v_lshlrev_b32_e32 v3, 2, v14
    s_clause 0x1
    global_load_b128 v[32:35], v[4:5], off
    global_load_b128 v[36:39], v[4:5], off offset:48
    s_wait_loadcnt 0x6
    s_clause 0x1
    global_load_b128 v[40:43], v[4:5], off offset:16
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
    v_maximumminimum_f32 v6, v48, s61, 0x43e00000
    v_maximumminimum_f32 v42, v49, s61, 0x43e00000
    v_maximumminimum_f32 v3, v3, s61, 0x43e00000
    v_maximumminimum_f32 v2, v2, s61, 0x43e00000
    v_maximumminimum_f32 v13, v13, s61, 0x43e00000
    v_maximumminimum_f32 v12, v12, s61, 0x43e00000
    v_maximumminimum_f32 v15, v15, s61, 0x43e00000
    v_maximumminimum_f32 v14, v14, s61, 0x43e00000
    v_maximumminimum_f32 v21, v21, s61, 0x43e00000
    v_maximumminimum_f32 v20, v20, s61, 0x43e00000
    v_maximumminimum_f32 v23, v23, s61, 0x43e00000
    v_maximumminimum_f32 v22, v22, s61, 0x43e00000
    v_maximumminimum_f32 v25, v25, s61, 0x43e00000
    v_maximumminimum_f32 v24, v24, s61, 0x43e00000
    v_maximumminimum_f32 v26, v26, s61, 0x43e00000
    v_maximumminimum_f32 v28, v28, s61, 0x43e00000
    v_maximumminimum_f32 v27, v27, s61, 0x43e00000
    v_maximumminimum_f32 v29, v29, s61, 0x43e00000
    v_maximumminimum_f32 v31, v31, s61, 0x43e00000
    v_maximumminimum_f32 v30, v30, s61, 0x43e00000
    v_maximumminimum_f32 v33, v33, s61, 0x43e00000
    v_maximumminimum_f32 v32, v32, s61, 0x43e00000
    v_maximumminimum_f32 v35, v35, s61, 0x43e00000
    v_maximumminimum_f32 v34, v34, s61, 0x43e00000
    v_maximumminimum_f32 v37, v37, s61, 0x43e00000
    v_maximumminimum_f32 v36, v36, s61, 0x43e00000
    v_maximumminimum_f32 v39, v39, s61, 0x43e00000
    v_maximumminimum_f32 v38, v38, s61, 0x43e00000
    v_maximumminimum_f32 v41, v41, s61, 0x43e00000
    v_maximumminimum_f32 v40, v40, s61, 0x43e00000
    v_maximumminimum_f32 v4, v4, s61, 0x43e00000
    v_maximumminimum_f32 v5, v5, s61, 0x43e00000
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
.L_10970:
    s_or_b32 exec_lo, exec_lo, s6
    s_mov_b32 s4, exec_lo
    v_cmpx_gt_i32_e32 0x320, v217
    s_cbranch_execz .L_112a4
    v_mul_hi_i32 v2, 0x66666667, v217
    v_lshrrev_b32_e32 v3, 31, v2
    v_ashrrev_i32_e32 v2, 6, v2
    v_add_nc_u32_e32 v6, v2, v3
    v_mul_lo_u32 v8, 0xa0, v6
    v_sub_nc_u32_e32 v7, v217, v8
    v_cmp_ne_u32_e32 vcc_lo, v217, v8
    v_lshlrev_b32_e32 v2, 5, v7
    s_and_b32 s3, s3, vcc_lo
    v_ashrrev_i32_e32 v3, 31, v2
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[4:5], v[2:3], 1, s[100:101]
    v_cndmask_b32_e64 v3, 0, 1, s3
    global_load_b128 v[16:19], v[4:5], off offset:48
    s_wait_loadcnt 0x11
    global_load_b128 v[28:31], v[4:5], off offset:32
    v_sub_nc_u32_e32 v14, v6, v3
    s_clause 0x1
    global_load_b128 v[20:23], v[4:5], off
    global_load_b128 v[24:27], v[4:5], off offset:16
    v_mad_u32 v2, 0x1400, v14, v2
    v_ashrrev_i32_e32 v3, 31, v2
    v_lshl_add_u64 v[4:5], v[2:3], 1, s[88:89]
    v_lshlrev_b32_e32 v3, 2, v14
    s_clause 0x1
    global_load_b128 v[32:35], v[4:5], off
    global_load_b128 v[36:39], v[4:5], off offset:48
    s_wait_loadcnt 0x6
    s_clause 0x1
    global_load_b128 v[40:43], v[4:5], off offset:16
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
    v_maximumminimum_f32 v6, v48, s61, 0x43e00000
    v_maximumminimum_f32 v42, v49, s61, 0x43e00000
    v_maximumminimum_f32 v3, v3, s61, 0x43e00000
    v_maximumminimum_f32 v2, v2, s61, 0x43e00000
    v_maximumminimum_f32 v13, v13, s61, 0x43e00000
    v_maximumminimum_f32 v12, v12, s61, 0x43e00000
    v_maximumminimum_f32 v15, v15, s61, 0x43e00000
    v_maximumminimum_f32 v14, v14, s61, 0x43e00000
    v_maximumminimum_f32 v21, v21, s61, 0x43e00000
    v_maximumminimum_f32 v20, v20, s61, 0x43e00000
    v_maximumminimum_f32 v23, v23, s61, 0x43e00000
    v_maximumminimum_f32 v22, v22, s61, 0x43e00000
    v_maximumminimum_f32 v25, v25, s61, 0x43e00000
    v_maximumminimum_f32 v24, v24, s61, 0x43e00000
    v_maximumminimum_f32 v26, v26, s61, 0x43e00000
    v_maximumminimum_f32 v28, v28, s61, 0x43e00000
    v_maximumminimum_f32 v27, v27, s61, 0x43e00000
    v_maximumminimum_f32 v29, v29, s61, 0x43e00000
    v_maximumminimum_f32 v31, v31, s61, 0x43e00000
    v_maximumminimum_f32 v30, v30, s61, 0x43e00000
    v_maximumminimum_f32 v33, v33, s61, 0x43e00000
    v_maximumminimum_f32 v32, v32, s61, 0x43e00000
    v_maximumminimum_f32 v35, v35, s61, 0x43e00000
    v_maximumminimum_f32 v34, v34, s61, 0x43e00000
    v_maximumminimum_f32 v37, v37, s61, 0x43e00000
    v_maximumminimum_f32 v36, v36, s61, 0x43e00000
    v_maximumminimum_f32 v39, v39, s61, 0x43e00000
    v_maximumminimum_f32 v38, v38, s61, 0x43e00000
    v_maximumminimum_f32 v41, v41, s61, 0x43e00000
    v_maximumminimum_f32 v40, v40, s61, 0x43e00000
    v_maximumminimum_f32 v4, v4, s61, 0x43e00000
    v_maximumminimum_f32 v5, v5, s61, 0x43e00000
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
.L_112a4:
    s_or_b32 exec_lo, exec_lo, s4
    s_mov_b32 s3, exec_lo
    v_cmpx_gt_i32_e32 0x320, v216
    s_cbranch_execz .L_11bd8
    v_mul_hi_i32 v2, 0x66666667, v216
    v_lshrrev_b32_e32 v3, 31, v2
    v_ashrrev_i32_e32 v2, 6, v2
    v_add_nc_u32_e32 v6, v2, v3
    v_mul_lo_u32 v8, 0xa0, v6
    v_sub_nc_u32_e32 v7, v216, v8
    v_cmp_ne_u32_e32 vcc_lo, v216, v8
    v_lshlrev_b32_e32 v2, 5, v7
    s_and_b32 s2, s2, vcc_lo
    v_ashrrev_i32_e32 v3, 31, v2
    s_wait_kmcnt 0x0
    v_lshl_add_u64 v[4:5], v[2:3], 1, s[100:101]
    v_cndmask_b32_e64 v3, 0, 1, s2
    global_load_b128 v[16:19], v[4:5], off offset:48
    s_wait_loadcnt 0x11
    global_load_b128 v[28:31], v[4:5], off offset:32
    v_sub_nc_u32_e32 v14, v6, v3
    s_clause 0x1
    global_load_b128 v[20:23], v[4:5], off
    global_load_b128 v[24:27], v[4:5], off offset:16
    v_mad_u32 v2, 0x1400, v14, v2
    v_ashrrev_i32_e32 v3, 31, v2
    v_lshl_add_u64 v[4:5], v[2:3], 1, s[88:89]
    v_lshlrev_b32_e32 v3, 2, v14
    s_clause 0x1
    global_load_b128 v[32:35], v[4:5], off
    global_load_b128 v[36:39], v[4:5], off offset:48
    s_wait_loadcnt 0x6
    s_clause 0x1
    global_load_b128 v[40:43], v[4:5], off offset:16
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
    v_maximumminimum_f32 v6, v48, s61, 0x43e00000
    v_maximumminimum_f32 v42, v49, s61, 0x43e00000
    v_maximumminimum_f32 v3, v3, s61, 0x43e00000
    v_maximumminimum_f32 v2, v2, s61, 0x43e00000
    v_maximumminimum_f32 v13, v13, s61, 0x43e00000
    v_maximumminimum_f32 v12, v12, s61, 0x43e00000
    v_maximumminimum_f32 v15, v15, s61, 0x43e00000
    v_maximumminimum_f32 v14, v14, s61, 0x43e00000
    v_maximumminimum_f32 v21, v21, s61, 0x43e00000
    v_maximumminimum_f32 v20, v20, s61, 0x43e00000
    v_maximumminimum_f32 v23, v23, s61, 0x43e00000
    v_maximumminimum_f32 v22, v22, s61, 0x43e00000
    v_maximumminimum_f32 v25, v25, s61, 0x43e00000
    v_maximumminimum_f32 v24, v24, s61, 0x43e00000
    v_maximumminimum_f32 v26, v26, s61, 0x43e00000
    v_maximumminimum_f32 v28, v28, s61, 0x43e00000
    v_maximumminimum_f32 v27, v27, s61, 0x43e00000
    v_maximumminimum_f32 v29, v29, s61, 0x43e00000
    v_maximumminimum_f32 v31, v31, s61, 0x43e00000
    v_maximumminimum_f32 v30, v30, s61, 0x43e00000
    v_maximumminimum_f32 v33, v33, s61, 0x43e00000
    v_maximumminimum_f32 v32, v32, s61, 0x43e00000
    v_maximumminimum_f32 v35, v35, s61, 0x43e00000
    v_maximumminimum_f32 v34, v34, s61, 0x43e00000
    v_maximumminimum_f32 v37, v37, s61, 0x43e00000
    v_maximumminimum_f32 v36, v36, s61, 0x43e00000
    v_maximumminimum_f32 v39, v39, s61, 0x43e00000
    v_maximumminimum_f32 v38, v38, s61, 0x43e00000
    v_maximumminimum_f32 v41, v41, s61, 0x43e00000
    v_maximumminimum_f32 v40, v40, s61, 0x43e00000
    v_maximumminimum_f32 v4, v4, s61, 0x43e00000
    v_maximumminimum_f32 v5, v5, s61, 0x43e00000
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
.L_11bd8:
    s_or_b32 exec_lo, exec_lo, s3
    v_mul_u32_u24_e32 v2, 20, v1
    s_add_co_i32 s4, s82, 0xffffff70
    s_mov_b32 s3, s41
    s_lshr_b32 s2, s4, 2
    s_wait_dscnt 0x0
    v_or_b32_e32 v2, s23, v2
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
    v_lshlrev_b32_e32 v194, 4, v197
    v_mad_u32_u24 v16, 0x4800, v1, s6
    s_movk_i32 s6, 0x2400
    v_mov_b32_e32 v7, v195
    v_lshl_or_b32 v21, v6, 2, s23
    v_or_b32_e32 v2, 0x200, v194
    v_add_nc_u64_e32 v[8:9], v[4:5], v[194:195]
    v_or_b32_e32 v12, v19, v194
    v_or_b32_e32 v6, 0x400, v194
    v_mad_u32_u24 v20, 0x4800, v1, s6
    v_add_nc_u64_e32 v[10:11], v[2:3], v[4:5]
    v_or_b32_e32 v13, v16, v194
    s_barrier_wait 1
    global_load_async_to_lds_b128 v12, v[8:9], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v13, v[10:11], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[8:9], v[6:7], v[4:5]
    v_or_b32_e32 v12, v20, v194
    v_add_nc_u32_e32 v13, 4, v21
    s_movk_i32 s6, 0x2600
    v_or_b32_e32 v10, 0x600, v194
    v_mov_b32_e32 v11, v195
    global_load_async_to_lds_b128 v12, v[8:9], off th:TH_LOAD_NT
    v_mad_u32_u24 v14, 0x4800, v1, s6
    v_lshlrev_b32_e32 v22, 4, v214
    v_mul_u32_u24_e32 v12, 0x880, v13
    v_mov_b32_e32 v13, v195
    v_add_nc_u64_e32 v[8:9], v[10:11], v[4:5]
    v_or_b32_e32 v17, v14, v194
    v_or_b32_e32 v14, 0x800, v22
    v_mov_b32_e32 v15, v195
    v_add_nc_u64_e32 v[12:13], s[2:3], v[12:13]
    s_movk_i32 s6, 0x2900
    v_add_nc_u32_e32 v23, 0x600, v16
    v_mul_u32_u24_e32 v18, 0x4800, v1
    v_mad_u32_u24 v16, 0x4800, v1, s6
    v_add_nc_u64_e32 v[4:5], v[4:5], v[14:15]
    global_load_async_to_lds_b128 v17, v[8:9], off th:TH_LOAD_NT
    v_or_b32_e32 v17, v23, v22
    v_add_nc_u64_e32 v[8:9], v[12:13], v[194:195]
    v_add_nc_u32_e32 v36, v16, v194
    v_or_b32_e32 v24, v18, v194
    global_load_async_to_lds_b128 v17, v[4:5], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v36, v[8:9], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[4:5], v[2:3], v[12:13]
    v_add3_u32 v17, 0x2b00, 0, v24
    v_add_nc_u32_e32 v25, 8, v21
    v_add_nc_u64_e32 v[8:9], v[6:7], v[12:13]
    v_add3_u32 v26, 0x2d00, 0, v24
    v_add_nc_u32_e32 v37, 0x800, v16
    global_load_async_to_lds_b128 v17, v[4:5], off th:TH_LOAD_NT
    v_mul_u32_u24_e32 v4, 0x880, v25
    v_mov_b32_e32 v5, v195
    global_load_async_to_lds_b128 v26, v[8:9], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[8:9], v[10:11], v[12:13]
    v_add3_u32 v16, 0x2f00, 0, v24
    v_add_nc_u64_e32 v[4:5], s[2:3], v[4:5]
    v_add_nc_u64_e32 v[12:13], v[12:13], v[14:15]
    v_add_nc_u32_e32 v38, 0xe00, v20
    v_or_b32_e32 v17, v37, v22
    global_load_async_to_lds_b128 v16, v[8:9], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[8:9], v[4:5], v[194:195]
    v_or_b32_e32 v16, v38, v194
    global_load_async_to_lds_b128 v17, v[12:13], off th:TH_LOAD_NT
    v_add_nc_u32_e32 v25, v20, v194
    v_add_nc_u32_e32 v17, 12, v21
    global_load_async_to_lds_b128 v16, v[8:9], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[8:9], v[2:3], v[4:5]
    v_add_nc_u32_e32 v26, 0x1000, v25
    v_mul_u32_u24_e32 v16, 0x880, v17
    v_mov_b32_e32 v17, v195
    v_add_nc_u64_e32 v[12:13], v[6:7], v[4:5]
    s_wait_loadcnt 0x18
    v_add_nc_u32_e32 v27, 0x1200, v25
    global_load_async_to_lds_b128 v26, v[8:9], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[8:9], s[2:3], v[16:17]
    v_add_nc_u32_e32 v39, 0x1600, v20
    global_load_async_to_lds_b128 v27, v[12:13], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[12:13], v[10:11], v[4:5]
    v_add_nc_u32_e32 v26, 0x1400, v25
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
    v_add_nc_u32_e32 v41, 0x1f00, v20
    v_add_nc_u64_e32 v[12:13], v[10:11], v[8:9]
    v_add3_u32 v16, 0x4100, 0, v24
    v_add_nc_u64_e32 v[8:9], v[8:9], v[14:15]
    v_add_nc_u64_e32 v[4:5], s[2:3], v[4:5]
    s_movk_i32 s2, 0x4400
    v_or_b32_e32 v17, v41, v22
    s_wait_loadcnt 0x0
    v_mad_u32_u24 v42, 0x4800, v1, s2
    global_load_async_to_lds_b128 v16, v[12:13], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v17, v[8:9], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[8:9], v[4:5], v[194:195]
    v_or_b32_e32 v12, v42, v194
    v_mad_u32_u24 v13, 0x4800, v1, 0x4800
    v_add_nc_u64_e32 v[2:3], v[2:3], v[4:5]
    v_add_nc_u32_e32 v16, 0x2200, v25
    v_add_nc_u64_e32 v[6:7], v[6:7], v[4:5]
    global_load_async_to_lds_b128 v12, v[8:9], off th:TH_LOAD_NT
    v_or_b32_e32 v8, v13, v194
    s_movk_i32 s2, 0x4a00
    global_load_async_to_lds_b128 v16, v[2:3], off th:TH_LOAD_NT
    v_mad_u32_u24 v9, 0x4800, v1, s2
    s_mov_b32 s2, 0x36b60
    global_load_async_to_lds_b128 v8, v[6:7], off th:TH_LOAD_NT
    v_mad_u32_u24 v8, 0x1400, v215, s2
    v_add_nc_u32_e32 v43, 0x2800, v20
    v_lshlrev_b32_e32 v44, 6, v197
    v_add_nc_u64_e32 v[2:3], v[10:11], v[4:5]
    v_or_b32_e32 v6, v9, v194
    v_mad_u32_u24 v45, 0x280, v1, v8
    v_add_nc_u64_e32 v[4:5], v[4:5], v[14:15]
    v_or_b32_e32 v7, v43, v22
    s_mov_b32 s2, 0x3e360
    v_add_nc_u32_e32 v14, v19, v44
    v_mad_u32_u24 v19, 0xa0, v215, s2
    v_or_b32_e32 v30, v45, v206
    global_load_async_to_lds_b128 v6, v[2:3], off th:TH_LOAD_NT
    v_or_b32_e32 v18, v23, v211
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
    v_mad_u32_u24 v36, v197, 48, v36
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[2:17], v[18:33], 0, v34, v35
    s_wait_asynccnt 0xf
    ds_load_b128 v[2:5], v36
    ds_load_b128 v[6:9], v36 offset:16
    v_add_nc_u32_e32 v62, v45, v206
    v_add_nc_u32_e32 v46, v42, v44
    v_or_b32_e32 v50, v43, v211
    v_nop
    v_or_b32_e32 v30, v45, v206
    v_or_b32_e32 v18, v37, v211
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
    v_or_b32_e32 v18, v39, v211
    ds_load_b128 v[10:13], v36 offset:32
    ds_load_b128 v[14:17], v36 offset:48
    ds_load_b32 v34, v18
    s_wait_dscnt 0x0
    ds_load_b128 v[18:21], v62 offset:128
    ds_load_b128 v[22:25], v62 offset:160
    ds_load_b128 v[26:29], v62 offset:192
    ds_load_b128 v[30:33], v62 offset:224
    ds_load_b32 v35, v77 offset:8
    v_mad_u32_u24 v36, v197, 48, v40
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[2:17], v[18:33], v[66:73], v34, v35
    s_wait_asynccnt 0x5
    v_nop
    v_nop
    v_nop
    v_nop
    v_or_b32_e32 v18, v41, v211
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
    v_add_nc_u32_e32 v2, 0x11800, v213
    v_add_nc_u32_e32 v3, 0x11810, v213
    ds_store_b128 v2, v[66:69]
    ds_store_b128 v3, v[70:73]
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s2, s5
    s_cbranch_execz .L_12764
    v_lshlrev_b32_e32 v2, 5, v197
    v_cmp_gt_u32_e32 vcc_lo, 5, v197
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
    v_permlanex16_b32 v10, v2, s34, 0xfedcba98
    v_permlanex16_b32 v12, v3, s34, 0xfedcba98
    v_permlanex16_b32 v14, v4, s34, 0xfedcba98
    v_permlanex16_b32 v15, v5, s34, 0xfedcba98
    v_permlanex16_b32 v11, v6, s34, 0xfedcba98
    v_permlanex16_b32 v13, v7, s34, 0xfedcba98
    v_permlanex16_b32 v16, v8, s34, 0xfedcba98
    v_permlanex16_b32 v17, v9, s34, 0xfedcba98
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_12764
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
    v_minimummaximum_f32 v17, v17, 0x41200000, s17
    v_exp_f32_e32 v24, v19
    v_minimummaximum_f32 v16, v16, 0x41200000, s17
    v_exp_f32_e32 v25, v18
    v_nop
    v_pk_mul_f32 v[18:19], v[4:5], s[68:69] op_sel_hi:[1,0]
    v_pk_mul_f32 v[22:23], v[2:3], s[68:69] op_sel_hi:[1,0]
    v_exp_f32_e32 v21, v21
    v_minimummaximum_f32 v15, v15, 0x41200000, s17
    v_exp_f32_e32 v20, v20
    v_minimummaximum_f32 v14, v14, 0x41200000, s17
    v_exp_f32_e32 v26, v19
    v_nop
    v_add_f32_e32 v19, 1.0, v24
    v_add_f32_e32 v24, 1.0, v25
    v_exp_f32_e32 v25, v18
    v_minimummaximum_f32 v13, v13, 0x41200000, s17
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
    v_minimummaximum_f32 v17, v12, 0x41200000, s17
    v_rcp_f32_e32 v20, v22
    v_minimummaximum_f32 v16, v10, 0x41200000, s17
    v_rcp_f32_e32 v23, v24
    v_minimummaximum_f32 v12, v11, 0x41200000, s17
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
    v_mad_u32_u24 v10, 0x900, v197, s3
    v_or_b32_e32 v2, v3, v6
    v_and_b32_e32 v6, 0xffff0000, v8
    v_and_b32_e32 v9, 0xffff0000, v4
    v_and_b32_e32 v8, 0xffff, v8
    v_and_b32_e32 v11, 0xffff, v4
    v_or_b32_e32 v4, v5, v7
    v_mov_b32_e32 v5, s96
    v_mov_b32_e32 v3, s96
    v_or_b32_e32 v6, v6, v8
    v_or_b32_e32 v8, v9, v11
    v_mov_b32_e32 v9, s96
    v_mov_b32_e32 v7, s96
    s_clause 0x3
    global_store_b64 v10, v[4:5], s[92:93] scope:SCOPE_SYS
    global_store_b64 v10, v[2:3], s[92:93] offset:8 scope:SCOPE_SYS
    global_store_b64 v10, v[8:9], s[92:93] offset:16 scope:SCOPE_SYS
    global_store_b64 v10, v[6:7], s[92:93] offset:24 scope:SCOPE_SYS
.L_12764:
    s_or_b32 exec_lo, exec_lo, s2
    s_add_co_i32 s4, s82, 0xffffff6a
    s_cmp_gt_u32 s4, 5
    s_cbranch_scc1 .L_130f0
    s_and_saveexec_b32 s5, s0
    s_cbranch_execz .L_127f8
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    global_load_b32 v2, v195, s[42:43] offset:424 scope:SCOPE_DEV
    s_wait_loadcnt 0x0
    v_cmp_lt_i32_e32 vcc_lo, 0x9f, v2
    s_cbranch_vccnz .L_127e8
    s_mov_b64 s[2:3], 0
.L_127b0:
    s_sleep 1
    global_load_b32 v2, v195, s[42:43] offset:424 scope:SCOPE_DEV
    v_cmp_gt_u64_e64 s6, 0x8f0d17f, s[2:3]
    s_add_nc_u64 s[2:3], s[2:3], 1
    s_wait_loadcnt 0x0
    v_cmp_gt_i32_e32 vcc_lo, 0xa0, v2
    s_and_b32 s6, s6, vcc_lo
    s_and_b32 vcc_lo, exec_lo, s6
    s_cbranch_vccnz .L_127b0
.L_127e8:
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
.L_127f8:
    s_or_b32 exec_lo, exec_lo, s5
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_add_nc_u64 s[12:13], s[86:87], 0x70000
    s_mov_b32 s2, exec_lo
    s_barrier_wait 1
    v_cmpx_gt_i32_e32 0xc8, v196
    s_cbranch_execz .L_12b78
    v_mul_hi_i32 v2, 0x51eb851f, v196
    v_lshrrev_b32_e32 v3, 31, v2
    v_ashrrev_i32_e32 v2, 3, v2
    v_add_nc_u32_e32 v2, v2, v3
    v_mul_lo_u32 v3, v2, 25
    v_cmp_ne_u32_e32 vcc_lo, v196, v3
    v_sub_nc_u32_e32 v3, v196, v3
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
.L_12b78:
    s_or_b32 exec_lo, exec_lo, s2
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s1, s0
    s_cbranch_execz .L_12bc4
    s_mov_b32 s2, exec_lo
    v_mbcnt_lo_u32_b32 v2, s2, 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v2
    s_and_b32 s3, exec_lo, vcc_lo
    s_mov_b32 exec_lo, s3
    s_cbranch_execz .L_12bc4
    s_bcnt1_i32_b32 s2, s2
    v_mov_b32_e32 v2, s2
    global_atomic_add_u32 v195, v2, s[42:43] offset:432 scope:SCOPE_DEV
.L_12bc4:
    s_or_b32 exec_lo, exec_lo, s1
    s_cmp_lg_u32 s82, 0x9b
    s_cbranch_scc1 .L_130f0
    s_load_b128 s[8:11], s[84:85], 0x420 nv
    s_clause 0x1
    s_load_b128 s[4:7], s[36:37], 0xa0 nv
    s_load_b64 s[2:3], s[36:37], 0xb0 nv
    s_and_saveexec_b32 s1, s0
    s_cbranch_execz .L_12c68
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    global_load_b32 v2, v195, s[42:43] offset:432 scope:SCOPE_DEV
    s_wait_loadcnt 0x0
    v_cmp_lt_i32_e32 vcc_lo, 5, v2
    s_cbranch_vccnz .L_12c58
    s_mov_b64 s[14:15], 0
.L_12c24:
    s_sleep 1
    global_load_b32 v2, v195, s[42:43] offset:432 scope:SCOPE_DEV
    v_cmp_gt_u64_e64 s16, 0x8f0d17f, s[14:15]
    s_add_nc_u64 s[14:15], s[14:15], 1
    s_wait_loadcnt 0x0
    v_cmp_gt_i32_e32 vcc_lo, 6, v2
    s_and_b32 s16, s16, vcc_lo
    s_and_b32 vcc_lo, exec_lo, s16
    s_cbranch_vccnz .L_12c24
.L_12c58:
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
.L_12c68:
    s_or_b32 exec_lo, exec_lo, s1
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_lshlrev_b32_e32 v4, 7, v1
    s_mov_b32 s1, exec_lo
    v_add3_u32 v3, 0x36280, 0, v4
    s_barrier_wait 1
    v_cmpx_gt_u32_e32 25, v197
    s_cbranch_execz .L_12d4c
    v_or_b32_e32 v2, v4, v211
    v_lshl_or_b32 v5, v1, 7, v211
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
    v_or_b32_e32 v5, v3, v211
    ds_store_b32 v5, v2
.L_12d4c:
    s_or_b32 exec_lo, exec_lo, s1
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_lshlrev_b32_e32 v2, 2, v212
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
    v_cmpx_gt_u32_e32 4, v197
    s_cbranch_execz .L_12ea0
    v_and_b32_e32 v10, 12, v210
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
.L_12ea0:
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
    s_branch .L_12f98
.L_12f38:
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
.L_12f88:
    s_and_b32 s4, s4, exec_lo
    s_cselect_b32 s4, 1, 0
    s_cmp_lg_u32 s4, 1
    s_cbranch_scc0 .L_13080
.L_12f98:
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
    s_cbranch_scc0 .L_12f38
    s_mov_b32 s4, -1
    s_branch .L_12f88
.L_13080:
    s_mov_b32 s1, exec_lo
    v_cmpx_gt_u32_e32 16, v197
    s_cbranch_execz .L_130a0
    v_lshl_or_b32 v1, v1, 6, v2
    global_store_b32 v1, v3, s[2:3] scope:SCOPE_DEV
.L_130a0:
    s_or_b32 exec_lo, exec_lo, s1
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s1, s0
    s_cbranch_execz .L_130ec
    s_mov_b32 s0, exec_lo
    v_mbcnt_lo_u32_b32 v1, s0, 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v1
    s_and_b32 s2, exec_lo, vcc_lo
    s_mov_b32 exec_lo, s2
    s_cbranch_execz .L_130ec
    s_bcnt1_i32_b32 s0, s0
    v_mov_b32_e32 v1, s0
    global_atomic_add_u32 v195, v1, s[42:43] offset:428 scope:SCOPE_DEV
.L_130ec:
    s_or_b32 exec_lo, exec_lo, s1
.L_130f0:
    s_mov_b32 s0, s69
    s_cmp_lg_u32 s22, 0
    s_cselect_b32 s1, -1, 0
    s_and_b32 s0, s0, -16
    s_cmp_lg_u32 s0, 0x90
    s_cselect_b32 s0, -1, 0
    s_or_b32 s0, s1, s0
    s_and_b32 vcc_lo, exec_lo, s0
    s_cbranch_vccnz .L_1313c
    s_sub_co_i32 s0, s74, 39
    s_mov_b64 s[52:53], s[78:79]
    v_mov_b32_e32 v1, s0
    s_mov_b64 s[24:25], s[40:41]
    s_wait_storecnt 0x0
    s_wait_loadcnt_dscnt 0x0
    ds_store_b32 v243, v1
    s_branch .L_13144
.L_1313c:
    s_mov_b64 s[52:53], s[78:79]
    s_mov_b64 s[24:25], s[40:41]
.L_13144:
    v_mov_b32_e32 v1, v0
    s_mov_b32 s0, s69
    s_add_co_i32 s1, s0, -16
    s_cmp_lt_i32 s0, 0x90
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[48:49], s[36:37], s[80:81]
    s_cselect_b32 s1, s0, s1
    s_load_b128 s[8:11], s[48:49], 0x480 nv
    s_mul_hi_i32 s2, s1, 0x66666667
    s_clause 0x1
    s_load_b64 s[50:51], s[36:37], 0x88 nv
    s_load_b64 s[26:27], s[36:37], 0xd0 nv
    s_lshr_b32 s3, s2, 31
    s_ashr_i32 s2, s2, 4
    v_bfe_u32 v232, v1, 5, 4
    s_add_co_i32 s2, s2, s3
    v_and_b32_e32 v238, 31, v1
    s_mul_i32 s3, s2, 40
    s_cmp_lg_u32 s1, s3
    s_cselect_b32 s4, -1, 0
    s_cmp_lt_i32 s1, 0
    s_cselect_b32 s5, -1, 0
    s_and_b32 s4, s5, s4
    s_sub_co_ci_u32 s23, s2, 0
    s_addk_co_i32 s0, 0xff60
    s_sub_co_i32 s22, s1, s3
    v_readfirstlane_b32 s1, v240
    s_cmp_lt_u32 s0, -16
    s_cselect_b32 s28, -1, 0
    s_cmp_gt_u32 s0, 0xffffffef
    s_cselect_b32 s0, -1, 0
    s_cmp_lt_i32 s1, 8
    s_cselect_b32 s1, -1, 0
    s_or_b32 s0, s0, s1
    s_and_b32 vcc_lo, exec_lo, s0
    s_cbranch_vccnz .L_1335c
    v_lshlrev_b32_e32 v236, 2, v238
    s_mul_i32 s3, s23, 40
    v_sub_co_u32 v234, s4, v232, 8
    s_add_co_i32 s3, s3, s22
    v_add_nc_u32_e32 v2, 0, v236
    s_mov_b32 s29, exec_lo
    v_add_nc_u32_e32 v4, 0x1000, v2
    ds_load_2addr_b32 v[2:3], v4 offset1:32
    ds_load_2addr_b32 v[4:5], v4 offset0:64 offset1:96
    s_wait_dscnt 0x1
    v_cmp_lt_i32_e64 s1, 0, v2
    v_cmp_lt_i32_e64 s0, 0, v3
    s_wait_dscnt 0x0
    v_cmp_lt_i32_e32 vcc_lo, 0, v4
    v_cmp_lt_i32_e64 s2, 0, v5
    v_bfe_i32 v2, v234, 0, 8
    s_bcnt1_i32_b32 s7, s1
    s_bcnt1_i32_b32 s6, s0
    s_bcnt1_i32_b32 s5, vcc_lo
    s_add_co_i32 s6, s6, s7
    s_bcnt1_i32_b32 s12, s2
    s_add_co_i32 s5, s6, s5
    v_lshrrev_b16 v2.l, 13, v2.l
    s_add_co_i32 s12, s5, s12
    s_mul_i32 s13, s12, 18
    s_mul_i32 s14, s13, s3
    s_min_i32 s18, s3, s13
    s_mul_hi_i32 s15, s14, 0x88888889
    v_and_b16 v2.l, v2.l, 3
    s_add_co_i32 s15, s15, s14
    s_lshr_b32 s16, s15, 31
    s_ashr_i32 s15, s15, 7
    v_add_nc_u16 v2.l, v234.l, v2.l
    s_add_co_i32 s15, s15, s16
    s_mul_i32 s16, s15, 0xf0
    s_cmp_lg_u32 s14, s16
    v_bfe_i32 v2, v2, 0, 8
    s_cselect_b32 s16, -1, 0
    s_cmp_lt_i32 s14, 0
    s_cselect_b32 s14, -1, 0
    v_ashrrev_i16 v2.l, 2, v2.l
    s_and_b32 s14, s14, s16

// ==== shared expert: gate/up (4/5) ====
    s_sub_co_ci_u32 s14, s15, 0
    s_add_co_i32 s3, s3, 1
    s_mul_i32 s15, s13, s3
    s_min_i32 s13, s3, s13
    s_mul_hi_i32 s16, s15, 0x88888889
    v_bfe_i32 v2, v2, 0, 16
    s_add_co_i32 s16, s16, s15
    s_lshr_b32 s19, s16, 31
    s_ashr_i32 s16, s16, 7
    v_lshlrev_b32_e32 v3, 2, v2
    s_add_co_i32 s16, s16, s19
    s_mul_i32 s19, s16, 0xf0
    s_cmp_lg_u32 s15, s19
    s_cselect_b32 s3, -1, 0
    s_cmp_lt_i32 s15, 0
    s_cselect_b32 s15, -1, 0
    s_and_b32 s3, s15, s3
    s_sub_co_ci_u32 s15, s16, 0
    s_cmp_lt_u32 s12, 14
    v_cmp_ne_u32_e64 s3, v234, v3
    s_cselect_b32 s12, s18, s14
    v_add3_u32 v2, s12, 2, v2
    s_cselect_b32 s12, s13, s15
    s_and_b32 s3, s4, s3
    v_subrev_co_ci_u32_e64 v2, null, 0, v2, s3
    v_cmpx_gt_i32_e32 s12, v2
    s_cbranch_execnz .L_16b0c
.L_13358:
    s_or_b32 exec_lo, exec_lo, s29
.L_1335c:
    s_cmp_gt_i32 s23, 4
    s_cselect_b32 s0, -1, 0
    s_xor_b32 s1, s28, -1
    s_or_b32 s0, s1, s0
    s_and_b32 vcc_lo, exec_lo, s0
    s_cbranch_vccnz .L_1552c
    v_lshrrev_b32_e32 v252, 3, v232
    v_bfe_u32 v254, v1, 5, 3
    v_and_b32_e32 v253, 15, v1
    v_readfirstlane_b32 s7, v240
    s_min_i32 s6, s23, 4
    v_lshlrev_b32_e32 v239, 2, v252
    s_mov_b32 s12, exec_lo
    v_cmpx_gt_u32_e32 3, v254
    s_cbranch_execz .L_142d4
    v_mad_u32 v16, s6, 3, v254
    v_lshl_or_b32 v201, s22, 3, v239
    v_lshlrev_b32_e32 v6, 4, v1
    s_ashr_i32 s13, s22, 31
    v_lshlrev_b32_e32 v202, 2, v253
    v_mov_b32_e32 v203, v195
    v_or_b32_e32 v5, 1, v201
    v_lshrrev_b32_e32 v210, 31, v201
    v_lshlrev_b32_e32 v3, 2, v16
    v_lshrrev_b32_e32 v9, 1, v201
    v_and_b32_e32 v194, 0x1f0, v6
    v_mul_lo_u32 v4, 0x1400, v201
    v_add_nc_u32_e32 v7, v5, v210
    v_add_nc_u32_e32 v2, 0x1650, v3
    v_or_b32_e32 v10, 2, v201
    v_add3_u32 v3, 0, v3, 0x101f0
    v_and_b32_e32 v8, -2, v7
    ds_load_b32 v17, v2
    v_lshrrev_b32_e32 v12, 1, v10
    v_add_nc_u32_e32 v10, 0x1400, v4
    v_add_nc_u32_e32 v208, 0x2800, v4
    v_sub_nc_u32_e32 v6, v5, v8
    v_mul_lo_u32 v8, 0x280, v9
    v_ashrrev_i32_e32 v9, 1, v7
    v_ashrrev_i32_e32 v5, 31, v4
    v_ashrrev_i32_e32 v11, 31, v10
    v_ashrrev_i32_e32 v7, 31, v6
    v_mul_lo_u32 v12, 0x280, v12
    v_add_nc_u32_e32 v13, s13, v9
    v_ashrrev_i32_e32 v209, 31, v208
    v_ashrrev_i32_e32 v9, 31, v8
    v_lshlrev_b64_e32 v[6:7], 6, v[6:7]
    v_mov_b32_e32 v2, v0
    ds_load_b32 v241, v3
    v_ashrrev_i32_e32 v3, 31, v2
    v_mad_nc_i64_i32 v[6:7], 0x280, v13, v[6:7]
    s_wait_dscnt 0x1
    s_wait_kmcnt 0x0
    v_mad_nc_i64_i32 v[204:205], 0x190000, v17, s[8:9]
    v_mad_nc_i64_i32 v[206:207], 0x19000, v17, s[10:11]
    v_ashrrev_i32_e32 v13, 31, v12
    v_lshrrev_b32_e32 v3, 27, v3
    v_add_nc_u32_e32 v3, v2, v3
    v_add_nc_u64_e32 v[4:5], v[204:205], v[4:5]
    v_add_nc_u64_e32 v[8:9], v[206:207], v[8:9]
    v_add_nc_u64_e32 v[10:11], v[204:205], v[10:11]
    v_add_nc_u64_e32 v[6:7], v[6:7], v[206:207]
    v_and_b32_e32 v3, 0xffffffe0, v3
    v_add_nc_u64_e32 v[4:5], v[4:5], v[194:195]
    v_add_nc_u64_e32 v[8:9], v[8:9], v[202:203]
    v_add_nc_u64_e32 v[14:15], v[10:11], v[194:195]
    s_clause 0x7
    global_load_b128 v[158:161], v[4:5], off th:TH_LOAD_NT
    global_load_b128 v[162:165], v[4:5], off offset:512 th:TH_LOAD_NT
    global_load_b128 v[150:153], v[4:5], off offset:1024 th:TH_LOAD_NT
    global_load_b128 v[154:157], v[4:5], off offset:1536 th:TH_LOAD_NT
    global_load_b128 v[142:145], v[4:5], off offset:2048 th:TH_LOAD_NT
    global_load_b128 v[146:149], v[4:5], off offset:2560 th:TH_LOAD_NT
    global_load_b128 v[130:133], v[4:5], off offset:3072 th:TH_LOAD_NT
    global_load_b128 v[134:137], v[4:5], off offset:3584 th:TH_LOAD_NT
    s_clause 0x4
    global_load_b32 v200, v[8:9], off th:TH_LOAD_NT
    global_load_b32 v199, v[8:9], off offset:128 th:TH_LOAD_NT
    global_load_b32 v198, v[8:9], off offset:256 th:TH_LOAD_NT
    global_load_b32 v224, v[8:9], off offset:384 th:TH_LOAD_NT
    global_load_b32 v223, v[8:9], off offset:512 th:TH_LOAD_NT
    global_load_b128 v[138:141], v[4:5], off offset:4096 th:TH_LOAD_NT
    s_clause 0x1
    global_load_b128 v[122:125], v[14:15], off th:TH_LOAD_NT
    global_load_b128 v[126:129], v[14:15], off offset:512 th:TH_LOAD_NT
    v_add_nc_u64_e32 v[4:5], v[6:7], v[202:203]
    v_add_nc_u64_e32 v[6:7], v[204:205], v[208:209]
    v_add_nc_u64_e32 v[8:9], v[206:207], v[12:13]
    s_clause 0x4
    global_load_b32 v222, v[4:5], off th:TH_LOAD_NT
    global_load_b32 v197, v[4:5], off offset:128 th:TH_LOAD_NT
    global_load_b32 v196, v[4:5], off offset:256 th:TH_LOAD_NT
    global_load_b32 v189, v[4:5], off offset:384 th:TH_LOAD_NT
    global_load_b32 v188, v[4:5], off offset:512 th:TH_LOAD_NT
    v_add_nc_u64_e32 v[10:11], v[6:7], v[194:195]
    v_add_nc_u64_e32 v[12:13], v[8:9], v[202:203]
    global_load_b128 v[190:193], v[14:15], off offset:4096 th:TH_LOAD_NT
    s_clause 0x3
    global_load_b128 v[90:93], v[10:11], off th:TH_LOAD_NT
    global_load_b128 v[94:97], v[10:11], off offset:512 th:TH_LOAD_NT
    global_load_b128 v[82:85], v[10:11], off offset:1024 th:TH_LOAD_NT
    global_load_b128 v[86:89], v[10:11], off offset:1536 th:TH_LOAD_NT
    s_clause 0x1
    global_load_b32 v187, v[12:13], off th:TH_LOAD_NT
    global_load_b32 v186, v[12:13], off offset:128 th:TH_LOAD_NT
    s_clause 0x5
    global_load_b128 v[106:109], v[14:15], off offset:2048 th:TH_LOAD_NT
    global_load_b128 v[110:113], v[14:15], off offset:2560 th:TH_LOAD_NT
    global_load_b128 v[98:101], v[14:15], off offset:3072 th:TH_LOAD_NT
    global_load_b128 v[102:105], v[14:15], off offset:3584 th:TH_LOAD_NT
    global_load_b128 v[114:117], v[14:15], off offset:1024 th:TH_LOAD_NT
    global_load_b128 v[118:121], v[14:15], off offset:1536 th:TH_LOAD_NT
    v_sub_nc_u32_e32 v6, v2, v3
    v_lshl_add_u32 v2, v6, 2, 0
    v_min_i32_e32 v7, 14, v6
    v_cmp_lt_i32_e64 s0, v6, v17
    v_add_nc_u32_e32 v8, 32, v6
    v_add_nc_u32_e32 v4, 0x1000, v2
    v_cmp_lt_i32_e64 s1, v8, v17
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
    v_cmp_lt_i32_e64 s2, v3, v17
    v_cndmask_b32_e64 v3, 0, 1, s0
    s_wait_dscnt 0x1
    v_cmp_lt_i32_e64 s0, 0, v5
    s_bcnt1_i32_b32 s4, vcc_lo
    v_cmp_lt_i32_e32 vcc_lo, 0, v4
    v_add_nc_u32_e32 v4, 0x60, v6
    v_cmp_ne_u32_e64 s3, 0, v3
    s_and_b32 s2, s2, vcc_lo
    v_cmp_lt_i32_e64 s1, v4, v17
    v_cndmask_b32_e64 v4, 0, 1, s2
    s_wait_dscnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, v2, v17
    v_cmp_lt_i32_e64 s2, v6, v16
    s_and_b32 s0, s1, s0
    v_cndmask_b32_e64 v2, 0, 1, s0
    s_and_b32 s1, s2, vcc_lo
    v_cmp_ne_u32_e64 s0, 0, v4
    v_cndmask_b32_e64 v3, 0, 1, s1
    s_bcnt1_i32_b32 s1, s3
    v_cmp_ne_u32_e32 vcc_lo, 0, v2
    s_add_co_i32 s1, s1, s4
    s_bcnt1_i32_b32 s2, s0
    v_cmp_ne_u32_e64 s0, 0, v3
    s_add_co_i32 s1, s1, s2
    s_bcnt1_i32_b32 s2, vcc_lo
    s_add_co_i32 s1, s1, s2
    s_bcnt1_i32_b32 s0, s0
    s_cmp_gt_i32 s7, 7
    s_mov_b32 s2, -1
    s_cbranch_scc0 .L_1382c
    v_lshlrev_b32_e32 v2, 2, v254
    s_mov_b32 s2, exec_lo
    v_add3_u32 v2, 0, v2, 0x329c0
    ds_load_b32 v3, v2
    s_wait_dscnt 0x0
    v_cmpx_ne_u32_e32 s96, v3
    s_cbranch_execz .L_1381c
    s_mov_b32 s4, 0
    s_mov_b32 s3, 0
.L_137e0:
    s_sleep 1
    ds_load_b32 v3, v2
    s_add_co_i32 s5, s4, 1
    s_cmp_gt_u32 s4, 0xffffe
    s_cselect_b32 s4, -1, 0
    s_wait_dscnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s96, v3
    s_or_b32 s4, s4, vcc_lo
    s_and_b32 s4, exec_lo, s4
    s_or_b32 s3, s4, s3
    s_mov_b32 s4, s5
    s_and_not1_b32 exec_lo, exec_lo, s3
    s_cbranch_execnz .L_137e0
.L_1381c:
    s_or_b32 exec_lo, exec_lo, s2
    s_mov_b32 s2, 0
    s_wait_loadcnt 0x0
    s_wait_storecnt 0x0
.L_1382c:
    s_mov_b32 s3, 0x31a00
    v_mul_u32_u24_e32 v26, 0x2a0, v254
    s_wait_loadcnt 0x3a
    v_mad_u32_u24 v27, 0x2a0, v254, s3
    s_and_b32 vcc_lo, exec_lo, s2
    s_cbranch_vccz .L_13b78
    s_mov_b32 s3, exec_lo
    v_cmpx_gt_u32_e32 18, v238
    s_cbranch_execz .L_13aec
    s_mul_i32 s4, s1, 5
    s_ashr_i32 s1, s0, 31
    s_ashr_i32 s5, s4, 31
    v_mul_u32_u24_e32 v24, 0x48, v238
    s_add_nc_u64 s[0:1], s[4:5], s[0:1]
    s_mul_u64 s[0:1], s[0:1], 0x510
    s_add_nc_u64 s[4:5], s[0:1], s[26:27]
    s_clause 0x8
    global_load_b64 v[2:3], v24, s[4:5] scope:SCOPE_SYS
    global_load_b64 v[14:15], v24, s[4:5] offset:8 scope:SCOPE_SYS
    global_load_b64 v[4:5], v24, s[4:5] offset:16 scope:SCOPE_SYS
    global_load_b64 v[16:17], v24, s[4:5] offset:24 scope:SCOPE_SYS
    global_load_b64 v[6:7], v24, s[4:5] offset:32 scope:SCOPE_SYS
    global_load_b64 v[18:19], v24, s[4:5] offset:40 scope:SCOPE_SYS
    global_load_b64 v[8:9], v24, s[4:5] offset:48 scope:SCOPE_SYS
    global_load_b64 v[22:23], v24, s[4:5] offset:56 scope:SCOPE_SYS
    global_load_b64 v[20:21], v24, s[4:5] offset:64 scope:SCOPE_SYS
    s_wait_loadcnt 0x8
    v_cmp_ne_u32_e32 vcc_lo, s96, v3
    s_wait_loadcnt 0x7
    v_cmp_ne_u32_e64 s0, s96, v15
    s_wait_loadcnt 0x6
    v_cmp_ne_u32_e64 s1, s96, v5
    s_wait_loadcnt 0x5
    v_cmp_ne_u32_e64 s2, s96, v17
    s_or_b32 s0, vcc_lo, s0
    s_wait_loadcnt 0x4
    v_cmp_ne_u32_e32 vcc_lo, s96, v7
    s_or_b32 s1, s0, s1
    s_wait_loadcnt 0x3
    v_cmp_ne_u32_e64 s0, s96, v19
    s_or_b32 s2, s1, s2
    s_wait_loadcnt 0x2
    v_cmp_ne_u32_e64 s1, s96, v9
    s_or_b32 s2, s2, vcc_lo
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e32 vcc_lo, s96, v23
    s_or_b32 s2, s2, s0
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e64 s0, s96, v21
    s_or_b32 s1, s2, s1
    s_or_b32 s1, s1, vcc_lo
    s_or_b32 s0, s1, s0
    s_and_saveexec_b32 s8, s0
    s_cbranch_execz .L_13aa8
    v_mov_b32_e32 v25, v195
    s_mov_b32 s9, 0
    v_add_nc_u64_e32 v[24:25], s[4:5], v[24:25]
    s_mov_b64 s[4:5], 0
.L_1398c:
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
    v_cmp_lt_u64_e64 s10, 0x8f0d17e, s[4:5]
    s_add_nc_u64 s[4:5], s[4:5], 1
    s_wait_loadcnt 0x8
    v_cmp_eq_u32_e32 vcc_lo, s96, v3
    s_wait_loadcnt 0x7
    v_cmp_eq_u32_e64 s0, s96, v15
    s_wait_loadcnt 0x6
    v_cmp_eq_u32_e64 s1, s96, v5
    s_wait_loadcnt 0x5
    v_cmp_eq_u32_e64 s2, s96, v17
    s_and_b32 s0, vcc_lo, s0
    s_wait_loadcnt 0x4
    v_cmp_eq_u32_e32 vcc_lo, s96, v7
    s_and_b32 s1, s0, s1
    s_wait_loadcnt 0x3
    v_cmp_eq_u32_e64 s0, s96, v19
    s_and_b32 s2, s1, s2
    s_wait_loadcnt 0x2
    v_cmp_eq_u32_e64 s1, s96, v9
    s_and_b32 s2, s2, vcc_lo
    s_wait_loadcnt 0x1
    v_cmp_eq_u32_e32 vcc_lo, s96, v23
    s_and_b32 s2, s2, s0
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e64 s0, s96, v21
    s_and_b32 s1, s2, s1
    s_and_b32 s1, s1, vcc_lo
    s_and_b32 s0, s1, s0
    s_or_b32 s0, s10, s0
    s_and_b32 s0, exec_lo, s0
    s_or_b32 s9, s0, s9
    s_and_not1_b32 exec_lo, exec_lo, s9
    s_cbranch_execnz .L_1398c
    s_or_b32 exec_lo, exec_lo, s9
.L_13aa8:
    s_or_b32 exec_lo, exec_lo, s8
    v_add3_u32 v17, 0x31c80, 0, v26
    v_lshl_add_u32 v15, v238, 5, v27
    v_mov_b32_e32 v3, v14
    v_mov_b32_e32 v5, v16
    v_mov_b32_e32 v7, v18
    v_mov_b32_e32 v9, v22
    v_or_b32_e32 v14, v17, v238
    ds_store_b128 v15, v[2:5]
    ds_store_b128 v15, v[6:9] offset:16
    ds_store_b8 v14, v20
.L_13aec:
    s_or_b32 exec_lo, exec_lo, s3
    v_and_b32_e32 v2, 30, v1
    s_mov_b32 s0, exec_lo
    v_cmpx_eq_u32_e32 18, v2
    s_cbranch_execz .L_13b48
    v_add3_u32 v6, 0x31c80, 0, v26
    s_mov_b32 s40, s41
    s_mov_b32 s42, s41
    s_mov_b32 s43, s41
    v_mov_b64_e32 v[2:3], s[40:41]
    v_mov_b64_e32 v[4:5], s[42:43]
    v_lshl_add_u32 v7, v238, 5, v27
    v_or_b32_e32 v8, v6, v238
    v_mov_b16_e32 v6.l, 1
    ds_store_b128 v7, v[2:5]
    ds_store_b128 v7, v[2:5] offset:16
    ds_store_b8 v8, v6
.L_13b48:
    s_or_b32 exec_lo, exec_lo, s0
    s_mov_b32 s0, exec_lo
    s_wait_storecnt 0x0
    s_wait_loadcnt_dscnt 0x0
    v_cmpx_eq_u32_e32 0, v238
    v_lshl_or_b32 v2, v254, 2, 0x329c0
    v_mov_b32_e32 v3, s96
    ds_store_b32 v2, v3
    s_or_b32 exec_lo, exec_lo, s0
.L_13b78:
    s_clause 0x3
    global_load_b128 v[178:181], v[10:11], off offset:2048 th:TH_LOAD_NT
    global_load_b128 v[182:185], v[10:11], off offset:2560 th:TH_LOAD_NT
    global_load_b128 v[170:173], v[10:11], off offset:3072 th:TH_LOAD_NT
    global_load_b128 v[174:177], v[10:11], off offset:3584 th:TH_LOAD_NT
    s_clause 0x2
    global_load_b32 v232, v[12:13], off offset:256 th:TH_LOAD_NT
    global_load_b32 v231, v[12:13], off offset:384 th:TH_LOAD_NT
    global_load_b32 v230, v[12:13], off offset:512 th:TH_LOAD_NT
    global_load_b128 v[166:169], v[10:11], off offset:4096 th:TH_LOAD_NT
    v_and_b32_e32 v2, 16, v1
    v_add_nc_u32_e32 v4, 0, v26
    v_add3_u32 v5, 0x31a80, 0, v26
    v_lshrrev_b32_e32 v245, 4, v238
    v_or_b32_e32 v3, v27, v2
    v_add_nc_u32_e32 v6, 0x31c80, v4
    v_or_b32_e32 v5, v5, v2
    v_add_nc_u32_e32 v209, 0x31c90, v4
    ds_load_b128 v[66:69], v3
    ds_load_b128 v[70:73], v3 offset:32
    ds_load_b128 v[74:77], v3 offset:64
    ds_load_b128 v[78:81], v3 offset:96
    v_add3_u32 v3, 0x31b00, 0, v26
    ds_load_b32 v229, v6
    s_wait_loadcnt 0x2c
    ds_load_b128 v[50:53], v5
    ds_load_b128 v[54:57], v5 offset:32
    v_add_nc_u32_e32 v6, 0x31c84, v4
    ds_load_b128 v[58:61], v5 offset:64
    ds_load_b128 v[62:65], v5 offset:96
    v_add3_u32 v5, 0x31b80, 0, v26
    v_or_b32_e32 v3, v3, v2
    ds_load_b32 v228, v6
    ds_load_b128 v[34:37], v3
    ds_load_b128 v[38:41], v3 offset:32
    s_wait_loadcnt 0x2a
    ds_load_b128 v[42:45], v3 offset:64
    ds_load_b128 v[46:49], v3 offset:96
    v_add3_u32 v3, 0x31c00, 0, v26
    v_add_nc_u32_e32 v6, 0x31c88, v4
    v_or_b32_e32 v5, v5, v2
    ds_load_b128 v[18:21], v5
    ds_load_b128 v[22:25], v5 offset:32
    v_or_b32_e32 v14, v3, v2
    ds_load_b32 v227, v6
    v_add_nc_u32_e32 v6, 0x31c8c, v4
    ds_load_b128 v[26:29], v5 offset:64
    ds_load_b128 v[30:33], v5 offset:96
    ds_load_b32 v226, v6
    ds_load_b128 v[2:5], v14
    ds_load_b128 v[6:9], v14 offset:32
    ds_load_b128 v[10:13], v14 offset:64
    ds_load_b128 v[14:17], v14 offset:96
    ds_load_b32 v225, v209
    v_or_b32_e32 v201, 3, v201
    s_wait_loadcnt_dscnt 0x2114
    v_wmma_scale_f32_16x16x128_f8f6f4 v[214:221], v[158:165], v[66:81], 0, v200, v229 matrix_a_fmt:MATRIX_FMT_FP4
    v_add_nc_u32_e32 v209, v201, v210
    v_and_b32_e32 v210, -2, v209
    v_nop
    v_nop
    v_ashrrev_i32_e32 v162, 1, v209
    v_add_nc_u32_e32 v158, 0x1400, v208
    s_wait_loadcnt_dscnt 0x200f
    v_wmma_scale_f32_16x16x128_f8f6f4 v[214:221], v[150:157], v[50:65], v[214:221], v199, v228 matrix_a_fmt:MATRIX_FMT_FP4
    v_sub_nc_u32_e32 v210, v201, v210
    v_add_nc_u32_e32 v162, s13, v162
    v_ashrrev_i32_e32 v159, 31, v158
    s_wait_loadcnt_dscnt 0x1f08
    v_wmma_scale_f32_16x16x128_f8f6f4 v[214:221], v[142:149], v[34:49], v[214:221], v198, v227 matrix_a_fmt:MATRIX_FMT_FP4
    v_ashrrev_i32_e32 v211, 31, v210
    v_add_nc_u64_e32 v[150:151], v[204:205], v[158:159]
    v_lshlrev_b64_e32 v[160:161], 6, v[210:211]
    s_wait_loadcnt_dscnt 0x1e05
    v_wmma_scale_f32_16x16x128_f8f6f4 v[214:221], v[130:137], v[18:33], v[214:221], v224, v226 matrix_a_fmt:MATRIX_FMT_FP4
    v_add_nc_u64_e32 v[248:249], v[150:151], v[194:195]
    v_mad_nc_i64_i32 v[152:153], 0x280, v162, v[160:161]
    v_mov_b32_e32 v144, v195
    v_mov_b32_e32 v145, v195
    v_add_nc_u64_e32 v[150:151], v[152:153], v[206:207]
    s_clause 0x1
    global_load_b128 v[206:209], v[248:249], off th:TH_LOAD_NT
    global_load_b128 v[210:213], v[248:249], off offset:512 th:TH_LOAD_NT
    v_add_nc_u64_e32 v[142:143], v[150:151], v[202:203]
    s_clause 0x5
    global_load_b128 v[198:201], v[248:249], off offset:1024 th:TH_LOAD_NT
    global_load_b128 v[202:205], v[248:249], off offset:1536 th:TH_LOAD_NT

// ==== seam: mixing weights and Sinkhorn (3/3) ====
    global_load_b128 v[158:161], v[248:249], off offset:2048 th:TH_LOAD_NT
    global_load_b128 v[162:165], v[248:249], off offset:2560 th:TH_LOAD_NT
    global_load_b128 v[150:153], v[248:249], off offset:3072 th:TH_LOAD_NT
    global_load_b128 v[154:157], v[248:249], off offset:3584 th:TH_LOAD_NT
    s_clause 0x4
    global_load_b32 v237, v[142:143], off th:TH_LOAD_NT
    global_load_b32 v236, v[142:143], off offset:128 th:TH_LOAD_NT
    global_load_b32 v235, v[142:143], off offset:256 th:TH_LOAD_NT
    global_load_b32 v234, v[142:143], off offset:384 th:TH_LOAD_NT
    global_load_b32 v233, v[142:143], off offset:512 th:TH_LOAD_NT
    global_load_b128 v[146:149], v[248:249], off offset:4096 th:TH_LOAD_NT
    v_mov_b32_e32 v142, v195
    v_mov_b32_e32 v143, v195
    s_wait_loadcnt_dscnt 0x2a00
    v_wmma_scale_f32_16x16x128_f8f6f4 v[214:221], v[138:145], v[2:17], v[214:221], v223, v225 matrix_a_fmt:MATRIX_FMT_FP4
    v_cmp_eq_u32_e32 vcc_lo, 0, v253
    v_nop
    v_nop
    v_nop
    v_lshlrev_b32_e32 v138, 9, v254
    v_lshlrev_b32_e32 v139, 5, v245
    s_and_saveexec_b32 s0, vcc_lo
    s_cbranch_execz .L_13f64
    v_add3_u32 v133, 0x3f030, v139, v138
    v_fma_mixlo_bf16 v134, v241, v219, neg(0)
    v_fma_mixlo_bf16 v135, v241, v220, neg(0)
    v_fma_mixlo_bf16 v136, v241, v221, neg(0)
    v_fma_mixlo_bf16 v137, v241, v217, neg(0)
    v_lshl_or_b32 v140, v252, 8, v133
    v_fma_mixlo_bf16 v133, v241, v218, neg(0)
    v_mov_b16_e64 v141.l, v134.l
    v_mov_b16_e64 v142.l, v135.l
    v_mov_b16_e64 v143.l, v136.l
    v_fma_mixlo_bf16 v130, v241, v214, neg(0)
    v_fma_mixlo_bf16 v131, v241, v215, neg(0)
    v_fma_mixlo_bf16 v132, v241, v216, neg(0)
    v_mov_b16_e64 v144.l, v137.l
    v_lshlrev_b32_e32 v134, 16, v133
    v_lshlrev_b32_e32 v135, 16, v141
    v_lshlrev_b32_e32 v136, 16, v142
    v_lshlrev_b32_e32 v137, 16, v143
    v_lshlrev_b32_e32 v130, 16, v130
    v_lshlrev_b32_e32 v131, 16, v131
    v_lshlrev_b32_e32 v132, 16, v132
    v_lshlrev_b32_e32 v133, 16, v144
    ds_store_b128 v140, v[134:137] offset:16
    ds_store_b128 v140, v[130:133]
.L_13f64:
    s_or_b32 exec_lo, exec_lo, s0
    s_wait_loadcnt 0x27
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[122:129], v[66:81], 0, v222, v229 matrix_a_fmt:MATRIX_FMT_FP4
    v_mov_b32_e32 v194, v195
    s_wait_loadcnt 0x16
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[114:121], v[50:65], v[130:137], v197, v228 matrix_a_fmt:MATRIX_FMT_FP4
    v_mov_b32_e32 v197, v195
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[106:113], v[34:49], v[130:137], v196, v227 matrix_a_fmt:MATRIX_FMT_FP4
    v_mov_b32_e32 v196, v195
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[98:105], v[18:33], v[130:137], v189, v226 matrix_a_fmt:MATRIX_FMT_FP4
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[190:197], v[2:17], v[130:137], v188, v225 matrix_a_fmt:MATRIX_FMT_FP4
    s_and_saveexec_b32 s0, vcc_lo
    s_cbranch_execz .L_14074
    v_nop
    v_nop
    v_nop
    v_add3_u32 v101, 0x3f070, v139, v138
    v_fma_mixlo_bf16 v102, v241, v135, neg(0)
    v_fma_mixlo_bf16 v103, v241, v136, neg(0)
    v_fma_mixlo_bf16 v104, v241, v137, neg(0)
    v_fma_mixlo_bf16 v105, v241, v133, neg(0)
    v_lshl_or_b32 v106, v252, 8, v101
    v_fma_mixlo_bf16 v101, v241, v134, neg(0)
    v_mov_b16_e32 v107.l, v102.l
    v_mov_b16_e32 v108.l, v103.l
    v_mov_b16_e32 v109.l, v104.l
    v_fma_mixlo_bf16 v98, v241, v130, neg(0)
    v_fma_mixlo_bf16 v99, v241, v131, neg(0)
    v_fma_mixlo_bf16 v100, v241, v132, neg(0)
    v_mov_b16_e32 v110.l, v105.l
    v_lshlrev_b32_e32 v102, 16, v101
    v_lshlrev_b32_e32 v103, 16, v107
    v_lshlrev_b32_e32 v104, 16, v108
    v_lshlrev_b32_e32 v105, 16, v109
    v_lshlrev_b32_e32 v98, 16, v98
    v_lshlrev_b32_e32 v99, 16, v99
    v_lshlrev_b32_e32 v100, 16, v100
    v_lshlrev_b32_e32 v101, 16, v110
    ds_store_b128 v106, v[102:105] offset:16
    ds_store_b128 v106, v[98:101]
.L_14074:
    s_or_b32 exec_lo, exec_lo, s0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[98:105], v[90:97], v[66:81], 0, v187, v229 matrix_a_fmt:MATRIX_FMT_FP4
    v_wmma_scale_f32_16x16x128_f8f6f4 v[98:105], v[82:89], v[50:65], v[98:105], v186, v228 matrix_a_fmt:MATRIX_FMT_FP4
    s_wait_loadcnt 0x11
    v_wmma_scale_f32_16x16x128_f8f6f4 v[98:105], v[178:185], v[34:49], v[98:105], v232, v227 matrix_a_fmt:MATRIX_FMT_FP4
    s_wait_loadcnt 0x10
    v_wmma_scale_f32_16x16x128_f8f6f4 v[98:105], v[170:177], v[18:33], v[98:105], v231, v226 matrix_a_fmt:MATRIX_FMT_FP4
    v_nop
    v_nop
    v_nop
    v_nop
    v_mov_b32_e32 v170, v195
    v_mov_b32_e32 v171, v195
    v_mov_b32_e32 v172, v195
    v_mov_b32_e32 v173, v195
    s_wait_loadcnt 0xe
    v_wmma_scale_f32_16x16x128_f8f6f4 v[98:105], v[166:173], v[2:17], v[98:105], v230, v225 matrix_a_fmt:MATRIX_FMT_FP4
    s_and_saveexec_b32 s0, vcc_lo
    s_cbranch_execz .L_1419c
    v_add3_u32 v85, 0x3f0b0, v139, v138
    v_nop
    v_nop
    v_nop
    v_fma_mixlo_bf16 v86, v241, v103, neg(0)
    v_fma_mixlo_bf16 v87, v241, v104, neg(0)
    v_fma_mixlo_bf16 v88, v241, v105, neg(0)
    v_fma_mixlo_bf16 v89, v241, v101, neg(0)
    v_lshl_or_b32 v90, v252, 8, v85
    v_fma_mixlo_bf16 v85, v241, v102, neg(0)
    v_mov_b16_e32 v91.l, v86.l
    v_mov_b16_e32 v92.l, v87.l
    v_mov_b16_e32 v93.l, v88.l
    v_fma_mixlo_bf16 v82, v241, v98, neg(0)
    v_fma_mixlo_bf16 v83, v241, v99, neg(0)
    v_fma_mixlo_bf16 v84, v241, v100, neg(0)
    v_mov_b16_e32 v94.l, v89.l
    v_lshlrev_b32_e32 v86, 16, v85
    v_lshlrev_b32_e32 v87, 16, v91
    v_lshlrev_b32_e32 v88, 16, v92
    v_lshlrev_b32_e32 v89, 16, v93
    v_lshlrev_b32_e32 v82, 16, v82
    v_lshlrev_b32_e32 v83, 16, v83
    v_lshlrev_b32_e32 v84, 16, v84
    v_lshlrev_b32_e32 v85, 16, v94
    ds_store_b128 v90, v[86:89] offset:16
    ds_store_b128 v90, v[82:85]
.L_1419c:
    s_or_b32 exec_lo, exec_lo, s0
    s_wait_loadcnt 0x5
    v_wmma_scale_f32_16x16x128_f8f6f4 v[82:89], v[206:213], v[66:81], 0, v237, v229 matrix_a_fmt:MATRIX_FMT_FP4
    s_wait_loadcnt 0x4
    v_wmma_scale_f32_16x16x128_f8f6f4 v[82:89], v[198:205], v[50:65], v[82:89], v236, v228 matrix_a_fmt:MATRIX_FMT_FP4
    s_wait_loadcnt 0x3
    v_wmma_scale_f32_16x16x128_f8f6f4 v[82:89], v[158:165], v[34:49], v[82:89], v235, v227 matrix_a_fmt:MATRIX_FMT_FP4
    s_wait_loadcnt 0x2
    v_wmma_scale_f32_16x16x128_f8f6f4 v[82:89], v[150:157], v[18:33], v[82:89], v234, v226 matrix_a_fmt:MATRIX_FMT_FP4
    v_nop
    v_nop
    v_nop
    v_nop
    v_mov_b32_e32 v150, v195
    v_mov_b32_e32 v151, v195
    v_mov_b32_e32 v152, v195
    v_mov_b32_e32 v153, v195
    s_wait_loadcnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[82:89], v[146:153], v[2:17], v[82:89], v233, v225 matrix_a_fmt:MATRIX_FMT_FP4
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_142d4
    v_nop
    v_nop
    v_nop
    v_nop
    v_lshlrev_b32_e32 v5, 8, v252
    v_lshl_add_u32 v6, v245, 5, 0x3f0f0
    v_fma_mixlo_bf16 v7, v241, v88, neg(0)
    v_fma_mixlo_bf16 v8, v241, v89, neg(0)
    v_fma_mixlo_bf16 v9, v241, v85, neg(0)
    v_fma_mixlo_bf16 v2, v241, v82, neg(0)
    v_add3_u32 v10, v6, v138, v5
    v_fma_mixlo_bf16 v6, v241, v87, neg(0)
    v_fma_mixlo_bf16 v5, v241, v86, neg(0)
    v_mov_b16_e32 v12.l, v7.l
    v_mov_b16_e32 v13.l, v8.l
    v_fma_mixlo_bf16 v3, v241, v83, neg(0)
    v_mov_b16_e32 v11.l, v6.l
    v_fma_mixlo_bf16 v4, v241, v84, neg(0)
    v_mov_b16_e32 v14.l, v9.l
    v_lshlrev_b32_e32 v6, 16, v5
    v_lshlrev_b32_e32 v8, 16, v12
    v_lshlrev_b32_e32 v7, 16, v11
    v_lshlrev_b32_e32 v9, 16, v13
    v_lshlrev_b32_e32 v2, 16, v2
    v_lshlrev_b32_e32 v3, 16, v3
    v_lshlrev_b32_e32 v4, 16, v4
    v_lshlrev_b32_e32 v5, 16, v14
    ds_store_b128 v10, v[6:9] offset:16
    ds_store_b128 v10, v[2:5]
.L_142d4:
    s_or_b32 exec_lo, exec_lo, s12
    s_mov_b32 s3, exec_lo
    v_cmpx_eq_u32_e32 3, v254
    s_cbranch_execz .L_15518
    s_cmp_lt_i32 s7, 8
    s_mov_b32 s0, -1
    s_cbranch_scc1 .L_14348
    ds_load_b32 v2, v246
    s_wait_dscnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s96, v2
    s_cbranch_vccnz .L_1433c
    s_mov_b32 s0, 0
.L_14308:
    s_sleep 1
    ds_load_b32 v2, v246
    s_add_co_i32 s1, s0, 1
    s_cmp_lt_u32 s0, 0xfffff
    s_cselect_b32 s0, -1, 0
    s_wait_dscnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s96, v2
    s_and_b32 s0, s0, vcc_lo
    s_and_b32 vcc_lo, exec_lo, s0
    s_mov_b32 s0, s1
    s_cbranch_vccnz .L_14308
.L_1433c:
    s_mov_b32 s0, 0
    s_wait_loadcnt 0x0
    s_wait_storecnt 0x0
.L_14348:
    s_and_b32 vcc_lo, exec_lo, s0
    s_cbranch_vccz .L_14ce0
    s_mov_b32 s7, exec_lo
    v_cmpx_gt_u32_e32 18, v238
    s_cbranch_execz .L_14c4c
    v_nop
    v_nop
    v_lshlrev_b32_e32 v2, 4, v238
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[4:5], s[24:25], s[50:51]
    v_mad_u32 v34, 0x120, s6, v2
    s_wait_loadcnt 0x11
    global_load_b64 v[32:33], v34, s[4:5] offset:1015808 scale_offset scope:SCOPE_SYS
    s_wait_loadcnt 0x11
    s_clause 0xe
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
    v_cmp_ne_u32_e32 vcc_lo, s96, v33
    s_wait_loadcnt 0xe
    v_cmp_ne_u32_e64 s0, s96, v31
    s_wait_loadcnt 0xd
    v_cmp_ne_u32_e64 s1, s96, v29
    s_wait_loadcnt 0xc
    v_cmp_ne_u32_e64 s2, s96, v27
    s_or_b32 s0, vcc_lo, s0
    s_wait_loadcnt 0xb
    v_cmp_ne_u32_e32 vcc_lo, s96, v25
    s_or_b32 s1, s0, s1
    s_wait_loadcnt 0xa
    v_cmp_ne_u32_e64 s0, s96, v23
    s_or_b32 s2, s1, s2
    s_wait_loadcnt 0x9
    v_cmp_ne_u32_e64 s1, s96, v21
    s_or_b32 s2, s2, vcc_lo
    s_wait_loadcnt 0x8
    v_cmp_ne_u32_e32 vcc_lo, s96, v19
    s_or_b32 s2, s2, s0
    s_wait_loadcnt 0x7
    v_cmp_ne_u32_e64 s0, s96, v17
    s_or_b32 s2, s2, s1
    s_wait_loadcnt 0x6
    v_cmp_ne_u32_e64 s1, s96, v15
    s_or_b32 s2, s2, vcc_lo
    s_wait_loadcnt 0x5
    v_cmp_ne_u32_e32 vcc_lo, s96, v13
    s_or_b32 s2, s2, s0
    s_wait_loadcnt 0x4
    v_cmp_ne_u32_e64 s0, s96, v11
    s_or_b32 s2, s2, s1
    s_wait_loadcnt 0x3
    v_cmp_ne_u32_e64 s1, s96, v9
    s_or_b32 s2, s2, vcc_lo
    s_wait_loadcnt 0x2
    v_cmp_ne_u32_e32 vcc_lo, s96, v7
    s_or_b32 s2, s2, s0
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e64 s0, s96, v5
    s_or_b32 s2, s2, s1
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e64 s1, s96, v3
    s_or_b32 s2, s2, vcc_lo
    s_or_b32 s0, s2, s0
    s_or_b32 s0, s0, s1
    s_and_saveexec_b32 s6, s0
    s_cbranch_execz .L_1472c
    v_ashrrev_i32_e32 v35, 31, v34
    s_mov_b32 s8, 0
    v_lshl_add_u64 v[2:3], v[34:35], 3, s[4:5]
    s_mov_b64 s[4:5], 0
    v_add_nc_u64_e32 v[34:35], 0xf8000, v[2:3]
.L_14554:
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
    v_cmp_lt_u64_e64 s9, 0x8f0d17e, s[4:5]
    s_add_nc_u64 s[4:5], s[4:5], 1
    s_wait_loadcnt 0xf
    v_cmp_eq_u32_e32 vcc_lo, s96, v33
    s_wait_loadcnt 0xe
    v_cmp_eq_u32_e64 s0, s96, v31
    s_wait_loadcnt 0xd
    v_cmp_eq_u32_e64 s1, s96, v29
    s_wait_loadcnt 0xc
    v_cmp_eq_u32_e64 s2, s96, v27
    s_and_b32 s0, vcc_lo, s0
    s_wait_loadcnt 0xb
    v_cmp_eq_u32_e32 vcc_lo, s96, v25
    s_and_b32 s1, s0, s1
    s_wait_loadcnt 0xa
    v_cmp_eq_u32_e64 s0, s96, v23
    s_and_b32 s2, s1, s2
    s_wait_loadcnt 0x9
    v_cmp_eq_u32_e64 s1, s96, v21
    s_and_b32 s2, s2, vcc_lo
    s_wait_loadcnt 0x8
    v_cmp_eq_u32_e32 vcc_lo, s96, v19
    s_and_b32 s2, s2, s0
    s_wait_loadcnt 0x7
    v_cmp_eq_u32_e64 s0, s96, v17
    s_and_b32 s2, s2, s1
    s_wait_loadcnt 0x6
    v_cmp_eq_u32_e64 s1, s96, v15
    s_and_b32 s2, s2, vcc_lo
    s_wait_loadcnt 0x5
    v_cmp_eq_u32_e32 vcc_lo, s96, v13
    s_and_b32 s2, s2, s0
    s_wait_loadcnt 0x4
    v_cmp_eq_u32_e64 s0, s96, v11
    s_and_b32 s2, s2, s1
    s_wait_loadcnt 0x3
    v_cmp_eq_u32_e64 s1, s96, v9
    s_and_b32 s2, s2, vcc_lo
    s_wait_loadcnt 0x2
    v_cmp_eq_u32_e32 vcc_lo, s96, v7
    s_and_b32 s2, s2, s0
    s_wait_loadcnt 0x1
    v_cmp_eq_u32_e64 s0, s96, v5
    s_and_b32 s2, s2, s1
    s_wait_loadcnt 0x0
    v_cmp_eq_u32_e64 s1, s96, v3
    s_and_b32 s2, s2, vcc_lo
    s_and_b32 s0, s2, s0
    s_and_b32 s0, s0, s1
    s_or_b32 s0, s9, s0
    s_and_b32 s0, exec_lo, s0
    s_or_b32 s8, s0, s8
    s_and_not1_b32 exec_lo, exec_lo, s8
    s_cbranch_execnz .L_14554
    s_or_b32 exec_lo, exec_lo, s8
.L_1472c:
    s_or_b32 exec_lo, exec_lo, s6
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
    v_maximumminimum_f32 v32, v5, s61, 0x43e00000
    v_mul_f32_e32 v5, v23, v3
    v_fma_mix_f32_bf16 v10, v10, v3, neg(0) op_sel_hi:[1,0,0]
    v_mul_f32_e32 v23, v35, v3
    v_fma_mix_f32_bf16 v6, v6, v3, neg(0) op_sel_hi:[1,0,0]
    v_maximumminimum_f32 v35, v8, s61, 0x43e00000
    v_maximumminimum_f32 v34, v5, s61, 0x43e00000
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
    v_maximumminimum_f32 v7, v7, s61, 0x43e00000
    v_maximumminimum_f32 v24, v24, s61, 0x43e00000
    v_maximumminimum_f32 v9, v9, s61, 0x43e00000
    v_maximumminimum_f32 v10, v10, s61, 0x43e00000
    v_mul_f32_e32 v33, v38, v3
    v_maximumminimum_f32 v36, v6, s61, 0x43e00000
    v_fma_mix_f32_bf16 v4, v4, v3, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v37, v2, v3, neg(0) op_sel_hi:[1,0,0]
    v_fma_mix_f32_bf16 v2, v2, v3, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    v_mov_b16_e32 v6.l, v5.h
    v_maximumminimum_f32 v39, v8, s61, 0x43e00000
    v_mov_b16_e32 v8.l, v5.h
    v_mov_b16_e32 v3.h, v5.h

// ==== experts: down (1/2) ====
    v_maximumminimum_f32 v11, v11, s61, 0x43e00000
    v_maximumminimum_f32 v15, v15, s61, 0x43e00000
    v_maximumminimum_f32 v19, v19, s61, 0x43e00000
    v_maximumminimum_f32 v21, v21, s61, 0x43e00000
    v_maximumminimum_f32 v25, v25, s61, 0x43e00000
    v_maximumminimum_f32 v26, v26, s61, 0x43e00000
    v_maximumminimum_f32 v22, v22, s61, 0x43e00000
    v_maximumminimum_f32 v17, v17, s61, 0x43e00000
    v_maximumminimum_f32 v20, v20, s61, 0x43e00000
    v_maximumminimum_f32 v27, v27, s61, 0x43e00000
    v_maximumminimum_f32 v18, v18, s61, 0x43e00000
    v_maximumminimum_f32 v28, v28, s61, 0x43e00000
    v_mov_b16_e32 v6.h, v5.h
    v_cvt_pk_fp8_f32 v6.l, v32, v7
    v_mov_b16_e32 v7.l, v5.h
    v_mov_b16_e32 v7.h, v5.h
    v_mov_b16_e32 v8.h, v5.h
    v_cvt_pk_fp8_f32 v8.l, v24, v9
    v_mov_b16_e32 v9.l, v5.h
    v_mov_b16_e32 v9.h, v5.h
    v_cvt_pk_fp8_f32 v3.h, v10, v34 op_sel:[0,0,1]
    v_lshl_add_u32 v10, v238, 5, 0
    v_maximumminimum_f32 v16, v16, s61, 0x43e00000
    v_maximumminimum_f32 v29, v29, s61, 0x43e00000
    v_maximumminimum_f32 v14, v14, s61, 0x43e00000
    v_maximumminimum_f32 v30, v30, s61, 0x43e00000
    v_maximumminimum_f32 v12, v12, s61, 0x43e00000
    v_maximumminimum_f32 v31, v31, s61, 0x43e00000
    v_maximumminimum_f32 v23, v23, s61, 0x43e00000
    v_maximumminimum_f32 v33, v33, s61, 0x43e00000
    v_maximumminimum_f32 v38, v4, s61, 0x43e00000
    v_maximumminimum_f32 v37, v37, s61, 0x43e00000
    v_maximumminimum_f32 v40, v2, s61, 0x43e00000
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
    v_add3_u32 v12, 0, v238, 0x317f0
    ds_store_b128 v11, v[6:9]
    ds_store_b128 v10, v[2:5]
    ds_store_b8 v12, v13
.L_14c4c:
    s_or_b32 exec_lo, exec_lo, s7
    v_nop
    v_nop
    v_and_b32_e32 v2, 30, v1
    s_mov_b32 s0, exec_lo
    v_cmpx_eq_u32_e32 18, v2
    s_cbranch_execz .L_14cbc
    v_lshl_add_u32 v6, v238, 5, 0
    s_mov_b32 s40, s41
    s_mov_b32 s42, s41
    s_mov_b32 s43, s41
    v_mov_b64_e32 v[2:3], s[40:41]
    v_mov_b64_e32 v[4:5], s[42:43]
    v_add_nc_u32_e32 v8, 0x31570, v6
    v_add_nc_u32_e32 v9, 0x31580, v6
    v_add3_u32 v7, 0, v238, 0x317f0
    v_mov_b16_e32 v6.l, 1
    ds_store_b128 v8, v[2:5]
    ds_store_b128 v9, v[2:5]
    ds_store_b8 v7, v6
.L_14cbc:
    s_or_b32 exec_lo, exec_lo, s0
    s_mov_b32 s0, exec_lo
    s_wait_storecnt 0x0
    s_wait_loadcnt_dscnt 0x0
    v_cmpx_eq_u32_e32 0, v238
    v_mov_b32_e32 v2, s96
    ds_store_b32 v246, v2
    s_or_b32 exec_lo, exec_lo, s0
.L_14ce0:
    v_lshlrev_b32_e32 v70, 6, v238
    v_nop
    v_nop
    v_lshlrev_b32_e32 v146, 2, v238
    v_and_b32_e32 v1, 16, v1
    v_cmp_eq_u32_e32 vcc_lo, 0, v253
    v_mul_u32_u24_e32 v154, 0xaa00, v252
    v_add3_u32 v136, 0x1bdb0, 0, v70
    v_add3_u32 v135, 0x1c5b0, 0, v146
    v_add_nc_u32_e32 v74, 0, v1
    v_mov_b32_e32 v1, 0x317f0
    v_add3_u32 v145, 0x1c630, 0, v70
    v_mad_u32_u24 v66, 0xaa00, v252, v136
    v_mad_u32_u24 v67, 0xaa00, v252, v135
    v_add_nc_u32_e32 v2, 0x31570, v74
    v_add_nc_u32_e32 v3, 0x315b0, v74
    ds_load_b32 v1, v1
    v_add_nc_u32_e32 v4, 0x315d0, v74
    v_add3_u32 v137, 0x1ce30, 0, v146
    ds_load_b128 v[110:113], v66
    ds_load_b128 v[114:117], v66 offset:16
    ds_load_b128 v[118:121], v66 offset:32
    ds_load_b128 v[122:125], v66 offset:48
    ds_load_b32 v66, v67
    v_add_nc_u32_e32 v68, 0x31590, v74
    v_add_nc_u32_e32 v6, 0x31610, v74
    v_add_nc_u32_e32 v10, 0x31630, v74
    s_wait_loadcnt 0x2
    ds_load_b128 v[50:53], v2
    ds_load_b128 v[58:61], v3
    ds_load_b128 v[62:65], v4
    ds_load_b128 v[54:57], v68
    ds_load_b128 v[2:5], v68 offset:96
    ds_load_b128 v[6:9], v6
    ds_load_b128 v[10:13], v10
    v_mad_u32_u24 v69, 0xaa00, v252, v145
    v_mad_u32_u24 v67, 0xaa00, v252, v137
    v_add3_u32 v134, 0x1ceb0, 0, v70
    v_add3_u32 v144, 0x1d6b0, 0, v146
    ds_load_b128 v[94:97], v69
    ds_load_b128 v[98:101], v69 offset:16
    ds_load_b128 v[102:105], v69 offset:32
    ds_load_b128 v[106:109], v69 offset:48
    ds_load_b32 v67, v67
    v_add_nc_u32_e32 v14, 0x31650, v74
    v_add_nc_u32_e32 v18, 0x31690, v74
    v_mad_u32_u24 v71, 0xaa00, v252, v134
    v_add_nc_u32_e32 v19, 0x316b0, v74
    v_mad_u32_u24 v69, 0xaa00, v252, v144
    v_add_nc_u32_e32 v20, 0x316d0, v74
    ds_load_b128 v[14:17], v14
    ds_load_b32 v139, v242
    ds_load_b128 v[38:41], v18
    s_wait_loadcnt 0x0
    ds_load_b128 v[42:45], v19
    ds_load_b128 v[46:49], v20
    ds_load_b32 v138, v247
    ds_load_b128 v[34:37], v68 offset:224
    ds_load_b128 v[18:21], v68 offset:352
    ds_load_b128 v[78:81], v71
    ds_load_b128 v[82:85], v71 offset:16
    ds_load_b128 v[86:89], v71 offset:32
    ds_load_b128 v[90:93], v71 offset:48
    ds_load_b32 v141, v69
    ds_load_b32 v140, v250
    v_add3_u32 v143, 0x1d730, 0, v70
    s_wait_dscnt 0x16
    v_wmma_scale_f32_16x16x128_f8f6f4 v[126:133], v[110:125], v[50:65], 0, v66, v1
    v_add3_u32 v147, 0x1df30, 0, v146
    v_add_nc_u32_e32 v22, 0x31710, v74
    v_mad_u32_u24 v71, 0xaa00, v252, v143
    s_wait_dscnt 0xc
    v_wmma_scale_f32_16x16x128_f8f6f4 v[126:133], v[94:109], v[2:17], v[126:133], v67, v139
    v_add_nc_u32_e32 v26, 0x31730, v74
    v_add_nc_u32_e32 v30, 0x31750, v74
    v_add3_u32 v149, 0x1dfb0, 0, v70
    ds_load_b128 v[22:25], v22
    ds_load_b128 v[26:29], v26
    ds_load_b128 v[30:33], v30
    v_add3_u32 v153, 0x1e7b0, 0, v146
    v_mad_u32_u24 v69, 0xaa00, v252, v147
    ds_load_b128 v[110:113], v71
    ds_load_b128 v[114:117], v71 offset:16
    ds_load_b128 v[118:121], v71 offset:32
    ds_load_b128 v[122:125], v71 offset:48
    ds_load_b32 v142, v69
    v_add_nc_u32_e32 v71, 0x31790, v74
    v_add_nc_u32_e32 v75, 0x317b0, v74
    v_add_nc_u32_e32 v94, 0x317d0, v74
    v_mad_u32_u24 v95, 0xaa00, v252, v149
    v_mad_u32_u24 v98, 0xaa00, v252, v153
    ds_load_b128 v[66:69], v68 offset:480
    ds_load_b128 v[70:73], v71
    ds_load_b128 v[74:77], v75
    s_wait_dscnt 0xc
    v_wmma_scale_f32_16x16x128_f8f6f4 v[126:133], v[78:93], v[34:49], v[126:133], v141, v138
    ds_load_b128 v[78:81], v94
    ds_load_b32 v141, v251
    ds_load_b128 v[82:85], v95
    ds_load_b128 v[86:89], v95 offset:16
    ds_load_b128 v[90:93], v95 offset:32
    ds_load_b128 v[94:97], v95 offset:48
    ds_load_b32 v98, v98
    s_wait_dscnt 0xa
    v_wmma_scale_f32_16x16x128_f8f6f4 v[126:133], v[110:125], v[18:33], v[126:133], v142, v140
    v_lshlrev_b32_e32 v142, 1, v238
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[126:133], v[82:97], v[66:81], v[126:133], v98, v141
    s_and_saveexec_b32 s0, vcc_lo
    s_cbranch_execz .L_150b8
    v_nop
    v_nop
    v_nop
    v_nop
    v_lshl_or_b32 v82, v252, 8, v142
    v_add3_u32 v82, 0, v82, 0x3f630
    ds_store_b128 v82, v[130:133] offset:16
    ds_store_b128 v82, v[126:129]
.L_150b8:
    s_or_b32 exec_lo, exec_lo, s0
    v_add_nc_u32_e32 v148, v154, v136
    v_add_nc_u32_e32 v150, v154, v135
    v_add_nc_u32_e32 v151, v154, v145
    v_add_nc_u32_e32 v145, v154, v137
    v_add_nc_u32_e32 v146, v154, v134
    ds_load_b128 v[114:117], v148 offset:10880
    ds_load_b128 v[118:121], v148 offset:10896
    ds_load_b128 v[122:125], v148 offset:10912
    ds_load_b128 v[126:129], v148 offset:10928
    ds_load_b32 v152, v150 offset:10880
    ds_load_b128 v[98:101], v151 offset:10880
    ds_load_b128 v[102:105], v151 offset:10896
    ds_load_b128 v[106:109], v151 offset:10912
    ds_load_b128 v[110:113], v151 offset:10928
    ds_load_b32 v155, v145 offset:10880
    v_add_nc_u32_e32 v144, v154, v144
    ds_load_b128 v[82:85], v146 offset:10880
    ds_load_b128 v[86:89], v146 offset:10896
    ds_load_b128 v[90:93], v146 offset:10912
    ds_load_b128 v[94:97], v146 offset:10928
    v_add_nc_u32_e32 v143, v154, v143
    v_add_nc_u32_e32 v147, v154, v147
    s_wait_dscnt 0x9
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[114:129], v[50:65], 0, v152, v1
    ds_load_b32 v152, v144 offset:10880
    ds_load_b128 v[114:117], v143 offset:10880
    ds_load_b128 v[118:121], v143 offset:10896
    ds_load_b128 v[122:125], v143 offset:10912
    ds_load_b128 v[126:129], v143 offset:10928
    s_wait_dscnt 0x9
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[98:113], v[2:17], v[130:137], v155, v139
    ds_load_b32 v98, v147 offset:10880
    s_wait_dscnt 0x5
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[82:97], v[34:49], v[130:137], v152, v138
    v_add_nc_u32_e32 v152, v154, v149
    ds_load_b128 v[82:85], v152 offset:10880
    ds_load_b128 v[86:89], v152 offset:10896
    ds_load_b128 v[90:93], v152 offset:10912
    ds_load_b128 v[94:97], v152 offset:10928
    s_wait_dscnt 0x4
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[114:129], v[18:33], v[130:137], v98, v140
    v_add_nc_u32_e32 v149, v154, v153
    ds_load_b32 v98, v149 offset:10880
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[82:97], v[66:81], v[130:137], v98, v141
    v_nop
    v_nop
    v_lshlrev_b32_e32 v122, 6, v239
    s_and_saveexec_b32 s0, vcc_lo
    s_cbranch_execz .L_1524c
    v_nop
    v_or3_b32 v82, v122, v142, 64
    v_add3_u32 v82, 0, v82, 0x3f630
    ds_store_b128 v82, v[134:137] offset:16
    ds_store_b128 v82, v[130:133]
.L_1524c:
    s_or_b32 exec_lo, exec_lo, s0
    ds_load_b128 v[98:101], v148 offset:21760
    ds_load_b128 v[102:105], v148 offset:21776
    ds_load_b128 v[106:109], v148 offset:21792
    ds_load_b128 v[110:113], v148 offset:21808
    ds_load_b32 v123, v150 offset:21760
    ds_load_b128 v[82:85], v151 offset:21760
    ds_load_b128 v[86:89], v151 offset:21776
    ds_load_b128 v[90:93], v151 offset:21792
    ds_load_b128 v[94:97], v151 offset:21808
    s_wait_dscnt 0x4
    v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[98:113], v[50:65], 0, v123, v1
    ds_load_b32 v123, v145 offset:21760
    ds_load_b128 v[98:101], v146 offset:21760
    ds_load_b128 v[102:105], v146 offset:21776
    ds_load_b128 v[106:109], v146 offset:21792
    ds_load_b128 v[110:113], v146 offset:21808
    s_wait_dscnt 0x4
    v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[82:97], v[2:17], v[114:121], v123, v139
    ds_load_b32 v123, v144 offset:21760
    ds_load_b128 v[82:85], v143 offset:21760
    ds_load_b128 v[86:89], v143 offset:21776
    ds_load_b128 v[90:93], v143 offset:21792
    ds_load_b128 v[94:97], v143 offset:21808
    s_wait_dscnt 0x4
    v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[98:113], v[34:49], v[114:121], v123, v138
    ds_load_b32 v123, v147 offset:21760
    ds_load_b128 v[98:101], v152 offset:21760
    ds_load_b128 v[102:105], v152 offset:21776
    ds_load_b128 v[106:109], v152 offset:21792
    ds_load_b128 v[110:113], v152 offset:21808
    s_wait_dscnt 0x4
    v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[82:97], v[18:33], v[114:121], v123, v140
    ds_load_b32 v82, v149 offset:21760
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[98:113], v[66:81], v[114:121], v82, v141
    s_and_saveexec_b32 s0, vcc_lo
    s_cbranch_execz .L_153b8
    v_nop
    v_nop
    v_nop
    v_or3_b32 v82, v122, v142, 0x80
    v_add3_u32 v82, 0, v82, 0x3f630
    ds_store_b128 v82, v[118:121] offset:16
    ds_store_b128 v82, v[114:117]
.L_153b8:
    s_or_b32 exec_lo, exec_lo, s0
    ds_load_b128 v[98:101], v148 offset:32640
    ds_load_b128 v[102:105], v148 offset:32656
    ds_load_b128 v[106:109], v148 offset:32672
    ds_load_b128 v[110:113], v148 offset:32688
    ds_load_b32 v123, v150 offset:32640
    ds_load_b128 v[82:85], v151 offset:32640
    ds_load_b128 v[86:89], v151 offset:32656
    ds_load_b128 v[90:93], v151 offset:32672
    ds_load_b128 v[94:97], v151 offset:32688
    s_wait_dscnt 0x4
    v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[98:113], v[50:65], 0, v123, v1
    ds_load_b32 v1, v145 offset:32640
    ds_load_b128 v[50:53], v146 offset:32640
    ds_load_b128 v[54:57], v146 offset:32656
    ds_load_b128 v[58:61], v146 offset:32672
    ds_load_b128 v[62:65], v146 offset:32688
    s_wait_dscnt 0x4
    v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[82:97], v[2:17], v[114:121], v1, v139
    ds_load_b32 v1, v144 offset:32640
    ds_load_b128 v[2:5], v143 offset:32640
    ds_load_b128 v[6:9], v143 offset:32656
    ds_load_b128 v[10:13], v143 offset:32672
    ds_load_b128 v[14:17], v143 offset:32688
    s_wait_dscnt 0x4
    v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[50:65], v[34:49], v[114:121], v1, v138
    ds_load_b32 v1, v147 offset:32640
    ds_load_b128 v[34:37], v152 offset:32640
    ds_load_b128 v[38:41], v152 offset:32656
    ds_load_b128 v[42:45], v152 offset:32672
    ds_load_b128 v[46:49], v152 offset:32688
    s_wait_dscnt 0x4
    v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[2:17], v[18:33], v[114:121], v1, v140
    ds_load_b32 v1, v149 offset:32640
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[34:49], v[66:81], v[114:121], v1, v141
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_15518
    v_or3_b32 v1, v122, v142, 0xc0
    v_add3_u32 v1, 0, v1, 0x3f630
    ds_store_b128 v1, v[118:121] offset:16
    ds_store_b128 v1, v[114:117]
.L_15518:
    s_or_b32 exec_lo, exec_lo, s3
    s_wait_storecnt 0x0
    s_wait_loadcnt_dscnt 0x0
    s_barrier_signal -1
    s_barrier_wait 0xffff
.L_1552c:
    s_and_b32 s0, exec_lo, s21
    s_cselect_b32 s0, 1, 0
    s_cmp_lg_u32 s0, 1
    s_mov_b32 s0, -1
    s_cbranch_scc1 .L_15548
    s_add_co_i32 s54, s74, 1
    s_mov_b32 s0, 0
.L_15548:
    s_and_b32 s0, s0, exec_lo
    s_cselect_b32 s0, 1, 0
    s_cmp_lg_u32 s0, 1
    s_cbranch_scc1 .L_0130c
    v_mov_b32_e32 v1, v0
    s_mov_b32 s14, s69
    s_add_co_i32 s0, s14, -16
    s_cmp_lt_i32 s14, 0x90
    s_wait_kmcnt 0x0
    s_load_b256 s[24:31], s[36:37], 0x398 nv
    s_cselect_b32 s1, s14, s0
    v_cmp_gt_i32_e32 vcc_lo, 32, v1
    s_mul_hi_i32 s0, s1, 0x66666667
    s_lshr_b32 s2, s0, 31
    s_ashr_i32 s0, s0, 4
    s_add_co_i32 s0, s0, s2
    s_mul_i32 s2, s0, 40
    s_cmp_lg_u32 s1, s2
    s_cselect_b32 s3, -1, 0
    s_cmp_lt_i32 s1, 0
    s_cselect_b32 s4, -1, 0
    s_and_b32 s3, s4, s3
    s_sub_co_ci_u32 s3, s0, 0
    s_add_co_i32 s0, s14, 0xffffff60
    s_wait_kmcnt 0x0
.if RANK == 0
    s_add_nc_u64 s[8:9], s[24:25], s[64:65]
.endif
.if RANK == 1
    s_add_nc_u64 s[8:9], s[26:27], s[64:65]
.endif
.if RANK == 2
    s_add_nc_u64 s[8:9], s[28:29], s[64:65]
.endif
.if RANK == 3
    s_add_nc_u64 s[8:9], s[30:31], s[64:65]
.endif
    s_cmp_lt_u32 s0, -16
    s_cselect_b32 s0, -1, 0
    s_cmp_lt_i32 s3, 5
    s_cselect_b32 s4, -1, 0
    s_and_b32 s0, s0, s4
    s_and_b32 s4, s0, vcc_lo
    s_and_saveexec_b32 s0, s4
    s_cbranch_execz .L_15798
    v_nop
    v_lshl_add_u32 v10, v1, 4, 0
    s_sub_co_i32 s1, s1, s2
    s_mul_i32 s2, s3, 40
.if RANK == 0
    s_add_nc_u64 s[4:5], s[26:27], s[64:65]
.endif
.if RANK == 1 || RANK == 2
    s_add_nc_u64 s[4:5], s[24:25], s[64:65]
.endif
.if RANK == 3
    s_add_nc_u64 s[6:7], s[24:25], s[64:65]
.endif
    s_add_co_i32 s2, s2, s1
    v_add_nc_u32_e32 v2, 0x3f030, v10
    v_add_nc_u32_e32 v6, 0x3f230, v10
    v_add_nc_u32_e32 v11, 0x3f430, v10
    v_add_nc_u32_e32 v14, 0x3f630, v10
    v_lshl_add_u32 v18, s2, 5, v1
    ds_load_b128 v[2:5], v2
    ds_load_b128 v[6:9], v6
    ds_load_b128 v[10:13], v11
    ds_load_b128 v[14:17], v14
    v_ashrrev_i32_e32 v19, 31, v18
    s_mul_i32 s1, s78, 0x50000
.if RANK == 0
    s_add_nc_u64 s[2:3], s[28:29], s[64:65]
    s_add_co_i32 s40, s1, 0x28000
    s_or_b32 s1, s20, 0x80000000
.endif
.if RANK == 1
    s_add_nc_u64 s[2:3], s[28:29], s[64:65]
    s_add_co_i32 s40, s1, 0x32000
    s_or_b32 s1, s20, 0x80000000
.endif
.if RANK == 2
    s_add_nc_u64 s[2:3], s[26:27], s[64:65]
    s_add_co_i32 s40, s1, 0x3c000
    s_or_b32 s1, s20, 0x80000000
.endif
.if RANK == 3
    s_add_nc_u64 s[4:5], s[26:27], s[64:65]
    s_add_co_i32 s40, s1, 0x46000
    s_or_b32 s1, s20, 0x80000000
    s_add_nc_u64 s[2:3], s[28:29], s[64:65]
.endif
    s_wait_dscnt 0x3
    v_mov_b32_e32 v20, v2
    v_mov_b32_e32 v21, v4
    s_wait_dscnt 0x2
    v_mov_b32_e32 v22, v6
    v_mov_b32_e32 v23, v8
    v_mov_b32_e32 v4, v3
    v_mov_b32_e32 v8, v7
    s_wait_dscnt 0x1
    v_mov_b32_e32 v2, v10
    v_mov_b32_e32 v3, v12
    v_pk_add_f32 v[6:7], v[20:21], v[22:23]
    v_mov_b32_e32 v12, v11
    v_pk_add_f32 v[4:5], v[4:5], v[8:9]
    s_wait_dscnt 0x0
    v_mov_b32_e32 v8, v14
    v_mov_b32_e32 v9, v16
    v_pk_add_f32 v[2:3], v[6:7], v[2:3]
    v_mov_b32_e32 v16, v15
    v_pk_add_f32 v[4:5], v[4:5], v[12:13]
    v_add_nc_u64_e32 v[6:7], s[40:41], v[18:19]
    v_pk_add_f32 v[2:3], v[2:3], v[8:9]
    v_pk_add_f32 v[4:5], v[4:5], v[16:17]
    v_cvt_pk_bf16_f32 v8, v2, v3
    v_lshlrev_b64_e32 v[2:3], 4, v[6:7]
    v_cvt_pk_bf16_f32 v12, v4, v5
    v_mov_b32_e32 v7, s1
    v_mov_b32_e32 v5, s1
    v_and_b32_e32 v6, 0xffff, v8
    v_lshrrev_b32_e32 v4, 16, v8
    v_lshrrev_b32_e32 v13, 16, v12
.if RANK == 0
    v_add_nc_u64_e32 v[8:9], s[8:9], v[2:3]
    v_add_nc_u64_e32 v[10:11], s[4:5], v[2:3]
.endif
.if RANK == 1
    v_add_nc_u64_e32 v[8:9], s[4:5], v[2:3]
    v_add_nc_u64_e32 v[10:11], s[8:9], v[2:3]
.endif
.if RANK == 2
    v_add_nc_u64_e32 v[8:9], s[4:5], v[2:3]
    v_add_nc_u64_e32 v[10:11], s[2:3], v[2:3]
.endif
.if RANK == 3
    v_add_nc_u64_e32 v[8:9], s[6:7], v[2:3]
    v_add_nc_u64_e32 v[10:11], s[4:5], v[2:3]
.endif
    v_or_b16 v6.h, v12.l, v6.h op_sel:[0,1,1]
.if RANK == 0 || RANK == 1
    s_add_nc_u64 s[4:5], s[30:31], s[64:65]
.endif
.if RANK == 2
    s_add_nc_u64 s[2:3], s[30:31], s[64:65]
.endif
    v_or_b16 v4.h, v13.l, v4.h op_sel:[0,1,1]
.if RANK == 0 || RANK == 1
    v_add_nc_u64_e32 v[12:13], s[2:3], v[2:3]
    v_add_nc_u64_e32 v[2:3], s[4:5], v[2:3]
.endif
.if RANK == 2
    v_add_nc_u64_e32 v[12:13], s[8:9], v[2:3]
    v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
.endif
.if RANK == 3
    v_add_nc_u64_e32 v[12:13], s[2:3], v[2:3]
    v_add_nc_u64_e32 v[2:3], s[8:9], v[2:3]
.endif
    s_clause 0x1
    global_store_b64 v[8:9], v[6:7], off scope:SCOPE_SYS
    global_store_b64 v[8:9], v[4:5], off offset:8 scope:SCOPE_SYS
    s_clause 0x1
    global_store_b64 v[10:11], v[6:7], off scope:SCOPE_SYS
    global_store_b64 v[10:11], v[4:5], off offset:8 scope:SCOPE_SYS
    s_clause 0x1
    global_store_b64 v[12:13], v[6:7], off scope:SCOPE_SYS
    global_store_b64 v[12:13], v[4:5], off offset:8 scope:SCOPE_SYS
    s_clause 0x1
    global_store_b64 v[2:3], v[6:7], off scope:SCOPE_SYS
    global_store_b64 v[2:3], v[4:5], off offset:8 scope:SCOPE_SYS
.L_15798:
    s_or_b32 exec_lo, exec_lo, s0
    s_lshl_b64 s[0:1], s[74:75], 9
    s_cmp_lt_i32 s14, 0xa0
    s_add_nc_u64 s[42:43], s[0:1], s[62:63]
    s_cselect_b32 s15, -1, 0
    s_cmp_gt_i32 s14, 0x9f
    v_nop
    v_mov_b32_e32 v2, v0
    v_cmp_eq_u32_e32 vcc_lo, 0, v2
    s_cbranch_scc1 .L_15850
    s_and_saveexec_b32 s2, vcc_lo
    s_cbranch_execz .L_15840
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    global_load_b32 v3, v195, s[42:43] offset:428 scope:SCOPE_DEV
    s_wait_loadcnt 0x0
    v_cmp_lt_i32_e32 vcc_lo, 0, v3
    s_cbranch_vccnz .L_15830
    s_mov_b64 s[0:1], 0
.L_157fc:
    s_sleep 1
    global_load_b32 v3, v195, s[42:43] offset:428 scope:SCOPE_DEV
    v_cmp_gt_u64_e64 s3, 0x8f0d17f, s[0:1]
    s_add_nc_u64 s[0:1], s[0:1], 1
    s_wait_loadcnt 0x0
    v_cmp_gt_i32_e32 vcc_lo, 1, v3
    s_and_b32 s3, s3, vcc_lo
    s_and_b32 vcc_lo, exec_lo, s3
    s_cbranch_vccnz .L_157fc
.L_15830:
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
.L_15840:
    s_or_b32 exec_lo, exec_lo, s2
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
.L_15850:
    v_ashrrev_i32_e32 v3, 31, v2
    v_cmp_gt_i32_e64 s0, 0, v2
    s_cmp_eq_u32 s74, 42
    s_load_b64 s[2:3], s[36:37], 0xb0 nv
    s_cselect_b32 s21, -1, 0
    v_lshrrev_b32_e32 v3, 27, v3
    s_cmp_lg_u32 s74, 42
    s_load_b128 s[4:7], s[36:37], 0xa0 nv
    s_cselect_b32 s1, -1, 0
    s_min_i32 s10, s14, 0x9f
    v_add_nc_u32_e32 v3, v2, v3
    s_add_co_i32 s54, s74, 1
    v_and_b32_e32 v4, 0xffffffe0, v3
    v_ashrrev_i32_e32 v3, 5, v3
    v_cmp_ne_u32_e32 vcc_lo, v2, v4
    v_sub_nc_u32_e32 v64, v2, v4
    s_and_b32 vcc_lo, s0, vcc_lo
    v_lshl_add_u32 v4, s10, 5, v64
    v_subrev_co_ci_u32_e64 v3, null, 0, v3, vcc_lo
    s_load_b64 s[10:11], s[36:37], 0x60 nv
    v_min_i32_e32 v66, 4, v3
    v_mad_u32 v4, 0x5000, v66, v4
    v_lshlrev_b32_e32 v72, 4, v66
    v_lshlrev_b32_e32 v67, 2, v66
    s_wait_kmcnt 0x0
    s_clause 0x4
    global_load_b32 v71, v67, s[4:5] scale_offset
    global_load_b32 v70, v67, s[4:5] offset:4 scale_offset
    global_load_b32 v68, v67, s[4:5] offset:8 scale_offset
    global_load_b32 v69, v67, s[4:5] offset:12 scale_offset
    global_load_b32 v22, v67, s[6:7] offset:12 scale_offset
    s_wait_loadcnt 0x20
    global_load_b32 v31, v67, s[6:7] offset:8 scale_offset
    s_wait_loadcnt 0x19
    global_load_b32 v43, v67, s[6:7] offset:4 scale_offset
    s_wait_loadcnt 0x13
    global_load_b32 v44, v67, s[6:7] scale_offset
    v_add_nc_u32_e32 v5, 0x1400, v4
    v_add_nc_u32_e32 v6, 0x2800, v4
    v_add_nc_u32_e32 v7, 0x3c00, v4
    s_wait_loadcnt 0xc
    s_clause 0x7
    global_load_b32 v45, v72, s[2:3] scale_offset
    global_load_b32 v25, v72, s[2:3] offset:4 scale_offset
    global_load_b32 v26, v72, s[2:3] offset:8 scale_offset
    global_load_b32 v27, v72, s[2:3] offset:12 scale_offset
    global_load_b32 v40, v72, s[2:3] offset:16 scale_offset
    global_load_b32 v28, v72, s[2:3] offset:20 scale_offset
    global_load_b32 v29, v72, s[2:3] offset:24 scale_offset
    global_load_b32 v30, v72, s[2:3] offset:28 scale_offset
    global_load_u16 v41, v4, s[10:11] scale_offset
    global_load_u16 v39, v5, s[10:11] scale_offset
    global_load_u16 v24, v6, s[10:11] scale_offset
    global_load_u16 v23, v7, s[10:11] scale_offset
    s_wait_loadcnt 0x14
    s_clause 0x7
    global_load_b32 v42, v72, s[2:3] offset:32 scale_offset
    global_load_b32 v32, v72, s[2:3] offset:36 scale_offset
    global_load_b32 v33, v72, s[2:3] offset:40 scale_offset
    global_load_b32 v34, v72, s[2:3] offset:44 scale_offset
    global_load_b32 v35, v72, s[2:3] offset:48 scale_offset
    global_load_b32 v36, v72, s[2:3] offset:52 scale_offset

// ==== shared expert: gate/up (5/5) ====
    global_load_b32 v37, v72, s[2:3] offset:56 scale_offset
    global_load_b32 v38, v72, s[2:3] offset:60 scale_offset
    v_mov_b32_e32 v5, 0
    s_and_b32 s2, s15, exec_lo
    s_cselect_b32 s2, 1, 0
    s_cmp_lg_u32 s2, 1
    s_cbranch_scc1 .L_15f78
    s_and_b32 s1, s1, exec_lo
    s_cselect_b32 s1, 1, 0
    s_cmp_lg_u32 s1, 1
    s_cbranch_scc1 .L_15b08
    s_lshr_b32 s1, s14, 31
    s_mov_b32 s55, s41
    s_add_co_i32 s1, s14, s1
    s_mul_u64 s[2:3], s[54:55], 0x268
    s_and_b32 s4, s1, -2
    s_ashr_i32 s1, s1, 1
    s_add_nc_u64 s[2:3], s[36:37], s[2:3]
    s_cmp_lg_u32 s14, s4
    s_load_b128 s[4:7], s[2:3], 0x410 nv
    s_cselect_b32 s10, -1, 0
    s_cmp_lt_i32 s14, 0
    v_min_i32_e32 v4, 0x5f, v1
    s_cselect_b32 s2, -1, 0
    s_and_b32 s2, s2, s10
    s_sub_co_ci_u32 s1, s1, 0
    s_lshl_b32 s2, s1, 7
    s_ashr_i32 s3, s2, 31
    v_mad_nc_i64_i32 v[4:5], 0x2800, v4, s[2:3]
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[6:7], s[4:5], v[4:5]
    v_add_nc_u64_e32 v[4:5], s[6:7], v[4:5]
    global_prefetch_b8 v[6:7], off
    global_prefetch_b8 v[4:5], off
.L_15b08:
    v_mov_b32_e32 v5, 0
    s_mov_b32 s16, exec_lo
    v_cmpx_gt_i32_e32 0xa0, v1
    s_cbranch_execz .L_15f74
    v_ashrrev_i32_e32 v4, 31, v1
    s_ashr_i32 s1, s14, 31
    v_cmp_gt_i32_e32 vcc_lo, 0, v1
    s_lshr_b32 s1, s1, 30
    s_or_b32 s18, s20, 0x80000000
    v_lshrrev_b32_e32 v4, 27, v4
    s_add_co_i32 s4, s14, s1
    s_ashr_i32 s5, s4, 2
    s_and_b32 s4, s4, -4
    v_add_nc_u32_e32 v5, v1, v4
    v_and_b32_e32 v6, 0xffffffe0, v5
    v_ashrrev_i32_e32 v5, 5, v5
    v_sub_nc_u32_e32 v46, v1, v6
    v_cmp_ne_u32_e64 s1, v1, v6
    v_bfe_i32 v4, v46, 0, 8
    v_cmp_gt_i32_e64 s2, 0, v46
    s_and_b32 vcc_lo, vcc_lo, s1
    v_subrev_co_ci_u32_e64 v5, null, 0, v5, vcc_lo
    v_lshrrev_b16 v4.l, 13, v4.l
    v_and_b16 v4.l, v4.l, 3
    v_add_nc_u16 v4.l, v46.l, v4.l
    v_bfe_i32 v4, v4, 0, 8
    v_ashrrev_i16 v47.l, 2, v4.l
    v_bfe_i32 v4, v47, 0, 16
    v_lshlrev_b32_e32 v7, 2, v4
    v_cmp_ne_u32_e64 s3, v46, v7
    s_and_b32 s1, s2, s3
    s_cmp_lg_u32 s14, s4
    s_cselect_b32 s2, -1, 0
    s_cmp_lt_i32 s14, 0
    s_cselect_b32 s3, -1, 0
    s_and_b32 s2, s3, s2
    s_sub_co_ci_u32 s2, s5, 0
    s_sub_co_i32 s3, s14, s4
    v_mad_u32 v5, v5, 40, s2
    v_lshl_add_u32 v4, s3, 3, v4
    v_subrev_co_ci_u32_e64 v4, null, 0, v4, s1
    s_mul_i32 s1, s78, 0x50000
    s_add_co_i32 s40, s1, 0x28000
    v_lshl_add_u32 v4, v5, 5, v4
    v_ashrrev_i32_e32 v5, 31, v4
    v_add_nc_u64_e32 v[4:5], s[40:41], v[4:5]
    v_lshl_add_u64 v[8:9], v[4:5], 4, s[8:9]
    s_clause 0x7
    global_load_b64 v[10:11], v[8:9], off scope:SCOPE_SYS
    global_load_b64 v[12:13], v[8:9], off offset:8 scope:SCOPE_SYS
    global_load_b64 v[14:15], v[8:9], off offset:655360 scope:SCOPE_SYS
    global_load_b64 v[16:17], v[8:9], off offset:655368 scope:SCOPE_SYS
    global_load_b64 v[4:5], v[8:9], off offset:1310720 scope:SCOPE_SYS
    global_load_b64 v[6:7], v[8:9], off offset:1310728 scope:SCOPE_SYS
    global_load_b64 v[18:19], v[8:9], off offset:1966080 scope:SCOPE_SYS
    global_load_b64 v[20:21], v[8:9], off offset:1966088 scope:SCOPE_SYS
    s_wait_loadcnt 0x7
    v_cmp_ne_u32_e32 vcc_lo, s18, v11
    s_wait_loadcnt 0x6
    v_cmp_ne_u32_e64 s1, s18, v13
    s_wait_loadcnt 0x5
    v_cmp_ne_u32_e64 s2, s18, v15
    s_wait_loadcnt 0x4
    v_cmp_ne_u32_e64 s3, s18, v17
    s_wait_loadcnt 0x3
    v_cmp_ne_u32_e64 s4, s18, v5
    s_wait_loadcnt 0x2
    v_cmp_ne_u32_e64 s5, s18, v7
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e64 s6, s18, v19
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e64 s7, s18, v21
    s_or_b32 s1, vcc_lo, s1
    s_or_b32 s2, s2, s3
    s_or_b32 s3, s4, s5
    s_or_b32 s1, s1, s2
    s_or_b32 s2, s6, s7
    s_or_b32 s1, s1, s3
    s_or_b32 s2, s1, s2
    s_mov_b32 s1, 0
    s_and_saveexec_b32 s19, s2
    s_cbranch_execz .L_15ebc
.if RANK == 0
    s_add_nc_u64 s[10:11], s[24:25], 0x1800000
.endif
.if RANK == 1
    s_add_nc_u64 s[10:11], s[26:27], 0x1800000
.endif
.if RANK == 2
    s_add_nc_u64 s[10:11], s[28:29], 0x1800000
.endif
.if RANK == 3
    s_add_nc_u64 s[10:11], s[30:31], 0x1800000
.endif
    s_mov_b64 s[44:45], 0
    s_mov_b64 s[12:13], 1
    s_mov_b32 s35, 0
    s_mov_b64 s[46:47], 0
.L_15d18:
    s_and_b64 s[2:3], s[12:13], 0xff
    s_sleep 0
    s_wait_kmcnt 0x0
    s_or_b64 s[4:5], s[2:3], s[46:47]
    s_cbranch_scc0 .L_15e74
    s_cmp_lg_u64 s[2:3], 0
    s_cbranch_scc0 .L_15e80
.L_15d38:
    v_cmp_gt_i64_e64 s1, 0x3e9, s[12:13]
    s_mov_b32 s40, -1
    s_and_b32 vcc_lo, exec_lo, s1
    s_cbranch_vccz .L_15e90
.L_15d50:
    s_clause 0x7
    global_load_b64 v[10:11], v[8:9], off scope:SCOPE_SYS
    global_load_b64 v[12:13], v[8:9], off offset:8 scope:SCOPE_SYS
    global_load_b64 v[14:15], v[8:9], off offset:655360 scope:SCOPE_SYS
    global_load_b64 v[16:17], v[8:9], off offset:655368 scope:SCOPE_SYS
    global_load_b64 v[4:5], v[8:9], off offset:1310720 scope:SCOPE_SYS
    global_load_b64 v[6:7], v[8:9], off offset:1310728 scope:SCOPE_SYS
    global_load_b64 v[18:19], v[8:9], off offset:1966080 scope:SCOPE_SYS
    global_load_b64 v[20:21], v[8:9], off offset:1966088 scope:SCOPE_SYS
    v_cmp_gt_i64_e64 s55, 0x77359400, s[44:45]
    s_add_nc_u64 s[12:13], s[12:13], 1
    s_wait_loadcnt 0x7
    v_cmp_ne_u32_e32 vcc_lo, s18, v11
    s_wait_loadcnt 0x6
    v_cmp_ne_u32_e64 s1, s18, v13
    s_wait_loadcnt 0x5
    v_cmp_ne_u32_e64 s2, s18, v15
    s_wait_loadcnt 0x4
    v_cmp_ne_u32_e64 s3, s18, v17
    s_wait_loadcnt 0x3
    v_cmp_ne_u32_e64 s4, s18, v5
    s_wait_loadcnt 0x2
    v_cmp_ne_u32_e64 s5, s18, v7
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e64 s6, s18, v19
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e64 s7, s18, v21
    s_or_b32 s1, vcc_lo, s1
    s_or_b32 s2, s2, s3
    s_or_b32 s3, s4, s5
    s_or_b32 s1, s1, s2
    s_or_b32 s2, s6, s7
    s_or_b32 s1, s1, s3
    s_or_b32 s1, s1, s2
    s_and_b32 s2, s55, s1
    s_and_b32 s2, s40, s2
    s_xor_b32 s2, s2, -1
    s_and_b32 s2, exec_lo, s2
    s_or_b32 s35, s2, s35
    s_and_not1_b32 s2, s23, exec_lo
    s_and_b32 s3, s40, exec_lo
    s_and_not1_b32 s4, s22, exec_lo
    s_and_b32 s1, s1, exec_lo
    s_or_b32 s23, s2, s3
    s_or_b32 s22, s4, s1
    s_and_not1_b32 exec_lo, exec_lo, s35
    s_cbranch_execnz .L_15d18
    s_branch .L_15eb0
.L_15e74:
    s_sendmsg_rtn_b64 s[46:47], sendmsg(MSG_RTN_GET_REALTIME)
    s_cmp_lg_u64 s[2:3], 0
    s_cbranch_scc1 .L_15d38
.L_15e80:
    s_sendmsg_rtn_b64 s[2:3], sendmsg(MSG_RTN_GET_REALTIME)
    s_wait_kmcnt 0x0
    s_sub_nc_u64 s[44:45], s[2:3], s[46:47]
    s_branch .L_15d38
.L_15e90:
    global_load_b32 v4, v195, s[10:11] scope:SCOPE_SYS
    s_wait_loadcnt 0x0
    v_readfirstlane_b32 s1, v4
    s_cmp_eq_u32 s1, 0
    s_cselect_b32 s40, -1, 0
    s_branch .L_15d50
.L_15eb0:
    s_or_b32 exec_lo, exec_lo, s35
    s_and_b32 s1, s23, s22
    s_and_b32 s1, s1, exec_lo
.L_15ebc:
    s_or_b32 exec_lo, exec_lo, s19
    s_and_saveexec_b32 s2, s1
    s_cbranch_execnz .L_188a4
.L_15ec8:
    s_or_b32 exec_lo, exec_lo, s2
    v_lshlrev_b16 v5.l, 2, v47.l
    v_sub_nc_u16 v7.l, v46.l, v5.l
    v_bfe_i32 v5, v7, 0, 8
    v_cmp_gt_i16_e32 vcc_lo, 2, v5.l
    v_and_b16 v5.l, v7.l, 1
    v_cndmask_b32_e32 v7, v12, v10, vcc_lo
    v_cndmask_b32_e32 v9, v16, v14, vcc_lo
    v_cmp_eq_u16_e64 s1, 0, v5.l
    v_cndmask_b32_e32 v4, v6, v4, vcc_lo
    v_cndmask_b32_e32 v8, v20, v18, vcc_lo
    v_lshlrev_b32_e32 v5, 16, v7
    v_and_b32_e32 v7, 0xffff0000, v7
    v_lshlrev_b32_e32 v6, 16, v9
    v_and_b32_e32 v9, 0xffff0000, v9
    v_lshlrev_b32_e32 v10, 16, v8
    v_and_b32_e32 v8, 0xffff0000, v8
    v_cndmask_b32_e64 v5, v7, v5, s1
    v_lshlrev_b32_e32 v7, 16, v4
    v_and_b32_e32 v4, 0xffff0000, v4
    v_cndmask_b32_e64 v6, v9, v6, s1
    v_cndmask_b32_e64 v8, v8, v10, s1
    v_add_f32_e32 v5, 0, v5
    v_cndmask_b32_e64 v4, v4, v7, s1
    v_add_f32_e32 v5, v5, v6
    v_add_f32_e32 v4, v5, v4
    v_add_f32_e32 v4, v4, v8
    v_cvt_pk_bf16_f32 v4, v4, s0
    v_lshlrev_b32_e32 v5, 16, v4
.L_15f74:
    s_or_b32 exec_lo, exec_lo, s16
.L_15f78:
    s_cmp_lt_i32 s14, 0xa0
    s_cbranch_scc1 .L_15f90
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
.L_15f90:
    s_and_b32 s1, s15, exec_lo
    s_cselect_b32 s1, 1, 0
    s_cmp_lg_u32 s1, 1
    s_cbranch_scc1 .L_16770
    s_clause 0x1
    s_load_b64 s[2:3], s[48:49], 0x4c0 nv
    s_load_b64 s[56:57], s[48:49], 0x468 nv
    s_wait_loadcnt 0x14
    v_mul_f32_e32 v6, v44, v5
    v_mul_f32_e32 v7, v43, v5
    v_mul_f32_e32 v8, v31, v5
    v_mul_f32_e32 v5, v22, v5
    s_load_b64 s[58:59], s[36:37], 0x108 nv
    s_wait_kmcnt 0x0
    s_load_b128 s[44:47], s[36:37], 0x288 nv
    s_wait_loadcnt 0xb
    v_fma_mix_f32_bf16 v6, v45, v41, v6 op_sel_hi:[0,1,0]
    v_fma_mix_f32_bf16 v7, v25, v41, v7 op_sel_hi:[0,1,0]
    v_fma_mix_f32_bf16 v8, v26, v41, v8 op_sel_hi:[0,1,0]
    v_fma_mix_f32_bf16 v5, v27, v41, v5 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0xa
    v_fma_mix_f32_bf16 v6, v40, v39, v6 op_sel_hi:[0,1,0]
    v_fma_mix_f32_bf16 v7, v28, v39, v7 op_sel_hi:[0,1,0]
    v_fma_mix_f32_bf16 v8, v29, v39, v8 op_sel_hi:[0,1,0]
    v_fma_mix_f32_bf16 v5, v30, v39, v5 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x7
    v_fma_mix_f32_bf16 v6, v42, v24, v6 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x6
    v_fma_mix_f32_bf16 v7, v32, v24, v7 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x5
    v_fma_mix_f32_bf16 v8, v33, v24, v8 op_sel_hi:[0,1,0]
    s_and_b64 s[4:5], s[2:3], 0x80
    s_wait_loadcnt 0x4
    v_fma_mix_f32_bf16 v9, v34, v24, v5 op_sel_hi:[0,1,0]
    s_cmp_eq_u64 s[4:5], 0
    s_wait_loadcnt 0x3
    v_fma_mixlo_bf16 v5, v35, v23, v6 op_sel_hi:[0,1,0]
    s_cselect_b32 s1, -1, 0
    s_lshl_b32 s15, s14, 5
    s_wait_loadcnt 0x2
    v_fma_mixlo_bf16 v6, v36, v23, v7 op_sel_hi:[0,1,0]
    v_add_nc_u32_e32 v4, s15, v64
    s_wait_loadcnt 0x1
    v_fma_mixlo_bf16 v7, v37, v23, v8 op_sel_hi:[0,1,0]
    s_wait_loadcnt 0x0
    v_fma_mixlo_bf16 v8, v38, v23, v9 op_sel_hi:[0,1,0]
    v_lshlrev_b32_e32 v77, 16, v5
    v_lshlrev_b32_e32 v78, 16, v6
    global_load_u16 v74, v4, s[56:57] scale_offset
    v_mad_u32 v73, 0x6400, v66, v4
    v_lshlrev_b32_e32 v76, 16, v7
    v_lshlrev_b32_e32 v75, 16, v8
    s_cmp_lg_u64 s[4:5], 0
    s_mov_b32 s3, -1
    s_cbranch_scc1 .L_17ccc
    s_and_b32 vcc_lo, exec_lo, s3
    s_cbranch_vccz .L_160e4
    v_lshl_add_u32 v5, v2, 1, 0x2880
.L_160e4:
    v_add_nc_u32_e32 v4, 0, v72
    s_add_nc_u64 s[6:7], s[50:51], 0xc0000
    s_mov_b32 s3, exec_lo
    v_add_nc_u32_e32 v6, 0x2800, v4
    ds_load_u16 v8, v5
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
    v_mul_f32_e32 v5, v71, v6
    v_lshlrev_b32_e32 v4, 16, v4
    v_fmac_f32_e32 v5, v70, v7
    v_cndmask_b32_e64 v8, v4, v75, s1
    v_fmac_f32_e32 v5, v68, v9
    v_fma_mixlo_bf16 v10, v69, v8, v5
    s_wait_loadcnt 0x0
    v_pk_mul_bf16 v4, v74, v10
    v_lshlrev_b32_e32 v11, 16, v4
    v_and_b32_e32 v4, 0x7fffffff, v11
    v_mov_b32_dpp v12, v11 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v13, v11 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v14, v11 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_permlanex16_b32 v4, v4, s34, 0xfedcba98
    v_maximum_f32 v4, |v11|, v4
    v_maximum_f32_e64_dpp v4, v4, v4 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_maximum_f32_e64_dpp v4, v4, v4 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_maximum_f32_e64_dpp v4, v4, v4 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v5, v4 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_cmpx_gt_i32_e32 0xa0, v2
    s_cbranch_execz .L_164d8
    v_maximum3_f32 v18, v4, v5, 0x2edbe6ff
    v_ashrrev_i32_e32 v4, 31, v64
    v_lshl_add_u32 v5, v66, 7, v64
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
    v_add_nc_u32_e32 v20, v20, v67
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
    v_lshl_add_u32 v15, v25, 2, s15
    ds_load_b64 v[16:17], v4
    v_div_fixup_f32 v4, v5, 0x43e00000, v18
    v_mad_u32 v18, 0x1400, v20, v15
    v_and_b32_e32 v20, 3, v2
    v_and_b32_e32 v5, 0x7fffff, v4
    v_bfe_u32 v4, v4, 23, 8
    v_ashrrev_i32_e32 v19, 31, v18
    v_cmp_ne_u32_e32 vcc_lo, 0, v5
    v_lshl_add_u64 v[18:19], v[18:19], 1, s[58:59]
    v_add_co_ci_u32_e64 v5, null, 0, v4, vcc_lo

// ==== experts: down (2/2) ====
    v_mad_u32 v4, 0xffffb000, v66, v73
    s_wait_dscnt 0x0
    global_store_b64 v[18:19], v[16:17], off scope:SCOPE_DEV
    global_store_b16 v4, v10, s[6:7] scale_offset scope:SCOPE_DEV
    v_med3_u32 v15, v5, 1, 0xfe
    v_cmpx_eq_u32_e32 0, v20
    s_cbranch_execz .L_16474
    v_lshlrev_b32_e32 v5, 23, v15
    v_mov_b16_e32 v17.h, 0
    v_sub_nc_u32_e32 v16, 0x7f000000, v5
    v_ashrrev_i32_e32 v5, 31, v4
    v_mov_b16_e32 v17.l, v17.h
    v_mul_f32_e32 v11, v11, v16
    v_mul_f32_e32 v12, v12, v16
    v_mul_f32_e32 v13, v13, v16
    v_mul_f32_e32 v14, v14, v16
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[4:5], s[44:45], v[4:5]
    v_maximumminimum_f32 v11, v11, s61, 0x43e00000
    v_maximumminimum_f32 v12, v12, s61, 0x43e00000
    v_maximumminimum_f32 v13, v13, s61, 0x43e00000
    v_maximumminimum_f32 v14, v14, s61, 0x43e00000
    v_cvt_pk_fp8_f32 v17.l, v11, v12
    v_cvt_pk_fp8_f32 v17.h, v13, v14 op_sel:[0,0,1]
    global_store_b32 v[4:5], v17, off scope:SCOPE_DEV
.L_16474:
    s_or_b32 exec_lo, exec_lo, s1
    s_mov_b32 s1, exec_lo
    v_cmpx_eq_u32_e32 0, v64
    s_cbranch_execz .L_164a0
    v_mad_u32 v4, 0xa0, v66, s14
    s_wait_kmcnt 0x0
    global_store_b32 v4, v15, s[46:47] scale_offset scope:SCOPE_DEV
.L_164a0:
    s_or_b32 exec_lo, exec_lo, s1
    v_fma_f32 v4, v6, v6, 0
    v_lshl_add_u32 v5, v2, 3, 0
    v_fma_mix_f32_bf16 v6, v10, v10, neg(0) op_sel_hi:[1,1,0]
    v_fmac_f32_e32 v4, v7, v7
    v_add_nc_u32_e32 v5, 0x2000, v5
    v_fmac_f32_e32 v4, v9, v9
    v_fmac_f32_e32 v4, v8, v8
    ds_store_2addr_b32 v5, v4, v6 offset1:1
.L_164d8:
    s_or_b32 exec_lo, exec_lo, s3
    v_cmp_gt_i32_e64 s2, 5, v3
    v_cmp_eq_u32_e64 s1, 0, v64
    s_wait_dscnt 0x0
    s_add_nc_u64 s[8:9], s[50:51], 0x80000
    s_and_b32 s4, s1, s2
    s_and_saveexec_b32 s3, s4
    s_cbranch_execz .L_166f8
    v_lshl_add_u32 v65, v3, 8, 0
    ds_load_b128 v[4:7], v65 offset:8192
    ds_load_b128 v[8:11], v65 offset:8208
    ds_load_b128 v[12:15], v65 offset:8224
    ds_load_b128 v[16:19], v65 offset:8240
    ds_load_b128 v[20:23], v65 offset:8256
    ds_load_b128 v[24:27], v65 offset:8272
    ds_load_b128 v[28:31], v65 offset:8288
    ds_load_b128 v[32:35], v65 offset:8304
    ds_load_b128 v[36:39], v65 offset:8320
    ds_load_b128 v[40:43], v65 offset:8336
    ds_load_b128 v[44:47], v65 offset:8352
    ds_load_b128 v[48:51], v65 offset:8368
    ds_load_b128 v[52:55], v65 offset:8384
    ds_load_b128 v[56:59], v65 offset:8400
    ds_load_b128 v[60:63], v65 offset:8416
    ds_load_b128 v[68:71], v65 offset:8432
    s_wait_dscnt 0xf
    v_pk_add_f32 v[4:5], v[4:5], 0 op_sel_hi:[1,0]
    s_lshl_b32 s4, s14, 8
    v_pk_add_f32 v[4:5], v[6:7], v[4:5]
    v_lshl_add_u32 v6, v3, 5, s4
    s_wait_dscnt 0xe
    v_pk_add_f32 v[4:5], v[8:9], v[4:5]
    v_or_b32_e32 v6, 24, v6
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
    global_store_b32 v6, v4, s[8:9] scale_offset scope:SCOPE_DEV
    global_store_b32 v6, v5, s[8:9] offset:4 scale_offset scope:SCOPE_DEV
.L_166f8:
    s_or_b32 exec_lo, exec_lo, s3
    s_wait_storecnt 0x0
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_lshl_b32 s3, s54, 12
    s_lshl4_add_u32 s4, s54, vcc_hi
    s_and_b32 s3, s3, 0x1000
    s_or_b32 s12, s4, 0x8000000b
    s_or_b32 s40, s3, 0xee000
    s_mov_b32 s3, exec_lo
    s_add_nc_u64 s[10:11], s[50:51], s[40:41]
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 0, v2
    s_cbranch_execz .L_16754
    v_mov_b32_e32 v5, s12
    v_mov_b32_e32 v4, v195
    v_mov_b32_e32 v6, s14
    global_store_b64 v6, v[4:5], s[10:11] scale_offset scope:SCOPE_SYS
.L_16754:
    s_or_b32 exec_lo, exec_lo, s3
    s_cmp_gt_i32 s14, 15
    s_cselect_b32 s3, -1, 0
    s_xor_b32 s4, s21, -1
    s_or_b32 s3, s4, s3
    s_and_b32 vcc_lo, exec_lo, s3
    s_cbranch_vccz .L_18198
.L_16770:
    s_cmp_gt_i32 s14, 0xdf
    s_cselect_b32 s0, -1, 0
    s_cmp_eq_u32 s74, 42
    s_cselect_b32 s1, -1, 0
    s_or_b32 s0, s1, s0
    s_and_b32 vcc_lo, exec_lo, s0
    s_cbranch_vccnz .L_168d8
    v_add_nc_u32_e32 v2, 0x100, v1
    v_min_i32_e32 v6, 0x13f, v1
    s_mov_b32 s55, s41
    s_lshr_b32 s2, s14, 31
    s_mul_u64 s[0:1], s[54:55], 0x268
    v_min_i32_e32 v7, 0x13f, v2
    v_mul_hi_i32 v3, 0x66666667, v6
    s_add_co_i32 s2, s14, s2
    s_add_nc_u64 s[0:1], s[0:1], s[36:37]
    s_ashr_i32 s4, s2, 1
    v_mul_hi_i32 v4, 0x66666667, v7
    s_and_b32 s5, s2, -2
    s_load_b64 s[2:3], s[0:1], 0x3b8 nv
    s_cmp_lg_u32 s14, s5
    v_lshrrev_b32_e32 v5, 31, v3
    v_ashrrev_i32_e32 v3, 3, v3
    s_cselect_b32 s1, -1, 0
    s_cmp_lt_i32 s14, 0
    v_lshrrev_b32_e32 v8, 31, v4
    v_ashrrev_i32_e32 v4, 3, v4
    v_add_nc_u32_e32 v9, v3, v5
    s_cselect_b32 s6, -1, 0
    v_cmp_gt_i32_e64 s0, 0, v2
    s_and_b32 s1, s6, s1
    v_add_nc_u32_e32 v8, v4, v8
    v_mul_lo_u32 v10, v9, 20
    s_sub_co_ci_u32 s1, s4, 0
    s_sub_co_i32 s5, s14, s5
    s_lshl_b32 s4, s1, 4
    v_mul_lo_u32 v11, v8, 20
    s_mul_i32 s6, s5, 0xa00
    s_ashr_i32 s5, s4, 31
    s_ashr_i32 s7, s6, 31
    v_sub_nc_u32_e32 v2, v6, v10
    s_mul_u64 s[4:5], s[4:5], 0x1400
    v_cmp_gt_i32_e32 vcc_lo, 0, v1
    s_add_nc_u64 s[4:5], s[4:5], s[6:7]
    v_sub_nc_u32_e32 v4, v7, v11
    v_ashrrev_i32_e32 v3, 31, v2
    v_cmp_ne_u32_e64 s1, v6, v10
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[4:5], s[4:5], s[2:3]
    v_cmp_ne_u32_e64 s2, v7, v11
    v_ashrrev_i32_e32 v5, 31, v4
    v_lshlrev_b64_e32 v[2:3], 7, v[2:3]
    s_and_b32 vcc_lo, vcc_lo, s1
    v_subrev_co_ci_u32_e64 v6, null, 0, v9, vcc_lo
    v_lshlrev_b64_e32 v[4:5], 7, v[4:5]
    v_add_nc_u64_e32 v[2:3], s[4:5], v[2:3]
    s_and_b32 vcc_lo, s0, s2
    v_subrev_co_ci_u32_e64 v7, null, 0, v8, vcc_lo
    v_add_nc_u64_e32 v[4:5], s[4:5], v[4:5]
    v_mad_nc_i64_i32 v[2:3], 0x1400, v6, v[2:3]
    v_mad_nc_i64_i32 v[4:5], 0x1400, v7, v[4:5]
    global_prefetch_b8 v[2:3], off
    global_prefetch_b8 v[4:5], off
.L_168d8:
    s_cmp_gt_i32 s14, 0x4f
    s_cbranch_scc1 .L_16914
    v_min_i32_e32 v2, 0, v1
    s_load_b64 s[0:1], s[48:49], 0x468 nv
    s_ashr_i32 s15, s14, 31
    v_ashrrev_i32_e32 v3, 31, v2
    v_add_nc_u64_e32 v[2:3], s[14:15], v[2:3]
    v_lshlrev_b64_e32 v[2:3], 7, v[2:3]
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[2:3], s[0:1], v[2:3]
    global_prefetch_b8 v[2:3], off
.L_16914:
    s_and_b32 s0, s21, exec_lo
    s_cselect_b32 s0, 1, 0
    s_cmp_lg_u32 s0, 1
    s_cbranch_scc1 .L_0130c
    s_wait_storecnt 0x0
    s_wait_storecnt 0x0
    s_wait_loadcnt_dscnt 0x0
    s_barrier_signal 2
    s_mov_b32 s2, exec_lo
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 0, v1
    s_cbranch_execz .L_012f8
    s_mov_b32 s1, exec_lo
    s_mov_b32 s0, exec_lo
    v_mbcnt_lo_u32_b32 v1, s1, 0
    v_cmpx_eq_u32_e32 0, v1
    s_cbranch_execz .L_16970
    s_bcnt1_i32_b32 s1, s1
    v_mov_b32_e32 v1, s1
    global_atomic_add_u32 v195, v1, s[42:43] offset:28 scope:SCOPE_DEV
.L_16970:
    s_or_b32 exec_lo, exec_lo, s0
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    global_load_b32 v1, v195, s[42:43] offset:28 scope:SCOPE_DEV
    s_wait_loadcnt 0x0
    v_cmp_lt_i32_e32 vcc_lo, 0xff, v1
    s_cbranch_vccnz .L_012e8
    s_mov_b64 s[0:1], 0
.L_169a4:
    s_sleep 1
    global_load_b32 v1, v195, s[42:43] offset:28 scope:SCOPE_DEV
    v_cmp_gt_u64_e64 s3, 0x8f0d17f, s[0:1]
    s_add_nc_u64 s[0:1], s[0:1], 1
    s_wait_loadcnt 0x0

// ==== tail: experts: down ====
    v_cmp_gt_i32_e32 vcc_lo, 0x100, v1
    s_and_b32 s3, s3, vcc_lo
    s_and_b32 vcc_lo, exec_lo, s3
    s_cbranch_vccnz .L_169a4
    s_branch .L_012e8
.L_169e0:
    v_readlane_b32 s8, v255, 4
    v_readlane_b32 s9, v255, 5
    v_mov_b32_e32 v2, v0
    s_mov_b64 s[12:13], 0xffffffffffffff80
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
    s_add_nc_u64 s[10:11], s[8:9], s[40:41]
    s_and_b64 s[12:13], s[10:11], s[12:13]
    s_and_b32 vcc_lo, vcc_lo, s5
    s_ashr_i64 s[10:11], s[10:11], 7
    s_cmp_lg_u64 s[8:9], s[12:13]
    s_cselect_b32 s5, -1, 0
    s_cmp_lt_i32 s9, 0
    s_cselect_b32 s8, -1, 0
    s_and_b32 s5, s8, s5
    s_and_b32 s5, s5, exec_lo
    s_cselect_b64 s[8:9], 1, 0
    s_mov_b32 s5, exec_lo
    s_sub_nc_u64 s[8:9], s[10:11], s[8:9]
    v_min_i64 v[4:5], 0x300, s[8:9]
    v_cndmask_b32_e32 v5, 0, v5, vcc_lo
    v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    v_cmpx_gt_i64_e32 v[4:5], v[2:3]
    s_cbranch_execz .L_16aac
    v_lshlrev_b64_e32 v[6:7], 7, v[2:3]
    v_add_nc_u64_e32 v[6:7], s[6:7], v[6:7]
    global_prefetch_b8 v[6:7], off
.L_16aac:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u64_e32 v[6:7], 0x100, v[2:3]
    s_mov_b32 s5, exec_lo
    v_cmpx_lt_i64_e32 v[6:7], v[4:5]
    s_cbranch_execz .L_16ad8
    v_lshlrev_b64_e32 v[6:7], 7, v[6:7]
    v_add_nc_u64_e32 v[6:7], s[6:7], v[6:7]
    global_prefetch_b8 v[6:7], off
.L_16ad8:
    s_or_b32 exec_lo, exec_lo, s5
    v_add_nc_u64_e32 v[2:3], 0x200, v[2:3]
    s_mov_b32 s5, exec_lo
    v_cmpx_lt_i64_e32 v[2:3], v[4:5]
    s_cbranch_execz .L_16b04
    v_lshlrev_b64_e32 v[2:3], 7, v[2:3]
    v_add_nc_u64_e32 v[2:3], s[6:7], v[2:3]
    global_prefetch_b8 v[2:3], off
.L_16b04:
    s_or_b32 exec_lo, exec_lo, s5
    s_branch .L_076a4
.L_16b0c:
    v_mul_hi_i32 v3, 0x38e38e39, v2
    v_cmp_gt_i32_e64 s3, 0, v2
    v_min_u32_e32 v8, 14, v238
    v_lshrrev_b32_e32 v4, 31, v3
    v_ashrrev_i32_e32 v3, 2, v3
    v_add_nc_u32_e32 v4, v3, v4
    v_mul_lo_u32 v3, v4, 18
    v_cmp_ne_u32_e64 s4, v2, v3
    s_and_b32 s3, s3, s4
    v_subrev_co_ci_u32_e64 v233, null, 0, v4, s3
    v_cmp_lt_i32_e64 s4, -1, v233
    v_cndmask_b32_e64 v5, 0, s1, s4
    v_cmp_gt_i32_e64 s1, s7, v233
    v_cndmask_b32_e64 v5, s0, v5, s1
    v_cmp_gt_i32_e64 s0, s6, v233
    v_cndmask_b32_e64 v6, s7, 0, s1
    v_cndmask_b32_e64 v5, vcc_lo, v5, s0
    v_cmp_gt_i32_e32 vcc_lo, s5, v233
    v_cndmask_b32_e64 v6, s6, v6, s0
    v_cndmask_b32_e32 v5, s2, v5, vcc_lo
    v_cndmask_b32_e32 v6, s5, v6, vcc_lo
    s_load_b128 s[12:15], s[48:49], 0x470 nv
    s_load_b128 s[4:7], s[36:37], 0x70 nv
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    v_lshrrev_b32_e32 v7, v238, v5
    v_mbcnt_lo_u32_b32 v5, v5, 0
    v_sub_co_ci_u32_e64 v4, null, v4, v6, s3
    v_and_b32_e32 v6, 1, v7
    v_lshl_add_u32 v7, v8, 2, 0
    v_cmp_eq_u32_e64 s2, v5, v4
    v_cndmask_b32_e64 v5, 32, 0, s1
    v_cmp_eq_u32_e64 s3, 1, v6
    ds_load_b32 v4, v7 offset:5712
    v_cndmask_b32_e64 v5, 64, v5, s0
    s_and_b32 s1, s2, s3
    v_cndmask_b32_e64 v6, 0, 1, s1
    v_cndmask_b32_e32 v5, 0x60, v5, vcc_lo
    v_cmp_gt_u32_e32 vcc_lo, 15, v238
    v_cmp_ne_u32_e64 s0, 0, v6
    s_add_co_i32 s0, s0, -1
    s_bcnt1_i32_b32 s0, s0
    v_add_nc_u32_e32 v196, s0, v5
    v_lshl_add_u32 v5, v232, 7, 0x11800
    s_wait_dscnt 0x0
    v_cmp_eq_u32_e64 s0, v4, v196
    s_and_b32 s1, vcc_lo, s0
    v_cndmask_b32_e64 v4, 0, 1, s1
    v_cmp_ne_u32_e32 vcc_lo, 0, v4
    v_lshrrev_b32_e32 v4, 5, v1
    v_mbcnt_lo_u32_b32 v6, vcc_lo, 0
    v_cmp_gt_u32_e64 s0, 16, v6
    s_and_b32 s1, s0, s1
    s_and_saveexec_b32 s0, s1
    v_lshl_or_b32 v6, v6, 2, v5
    ds_store_b32 v6, v238
    s_or_b32 exec_lo, exec_lo, s0
    v_and_b32_e32 v8, 15, v1
    s_bcnt1_i32_b32 s2, vcc_lo
    s_wait_dscnt 0x0
    v_sub_nc_u32_e32 v235, v2, v3
    v_lshlrev_b32_e32 v3, 6, v4
    v_lshlrev_b32_e32 v6, 2, v8
    v_cmp_gt_u32_e32 vcc_lo, s2, v8
    v_lshlrev_b32_e32 v10, 1, v8
    v_and_b32_e32 v2, 16, v1
    v_mov_b32_e32 v7, v195
    v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    v_cmp_gt_u32_e32 vcc_lo, 8, v8
    v_add_nc_u32_e32 v12, -15, v10
    v_or_b32_e32 v5, v6, v5
    v_bfe_u32 v6, v4, 1, 1
    ds_load_b32 v9, v5
    v_bfe_u32 v5, v1, 5, 2
    v_mul_u32_u24_e32 v202, 0x1400, v6
    v_mul_u32_u24_e32 v194, 0xa000, v5
    v_and_or_b32 v6, v3, 64, v202
    v_cndmask_b32_e32 v3, v12, v10, vcc_lo
    s_wait_kmcnt 0x0
    v_add_nc_u64_e32 v[4:5], s[12:13], v[194:195]
    v_add_nc_u64_e32 v[6:7], s[14:15], v[6:7]
    v_add_lshl_u32 v198, v3, v2, 4
    v_lshlrev_b32_e32 v200, 2, v3
    v_mov_b32_e32 v3, v195
    v_mad_nc_i64_i32 v[4:5], 0x28000, v235, v[4:5]
    v_ashrrev_i32_e32 v199, 31, v198
    v_mad_nc_i64_i32 v[6:7], 0x2800, v235, v[6:7]
    s_wait_dscnt 0x0
    v_mul_hi_i32 v11, 0x55555556, v9
    v_cmp_gt_i32_e32 vcc_lo, 0, v9
    v_ashrrev_i32_e32 v201, 31, v200
    v_mad_co_u64_u32 v[4:5], null, 0x320000, v196, v[4:5]
    v_mad_co_u64_u32 v[6:7], null, 0x32000, v196, v[6:7]
    v_lshrrev_b32_e32 v8, 31, v11
    v_add_nc_u64_e32 v[18:19], v[4:5], v[198:199]
    v_add_nc_u32_e32 v8, v11, v8
    v_add_nc_u32_e32 v4, -15, v9
    v_add_nc_u64_e32 v[20:21], v[6:7], v[200:201]
    s_clause 0x3
    global_load_b128 v[170:173], v[18:19], off th:TH_LOAD_NT
    global_load_b128 v[174:177], v[18:19], off offset:512 th:TH_LOAD_NT
    global_load_b128 v[178:181], v[18:19], off offset:1024 th:TH_LOAD_NT
    global_load_b128 v[182:185], v[18:19], off offset:1536 th:TH_LOAD_NT
    v_lshl_add_u32 v10, v8, 1, v8
    s_clause 0x5
    global_load_b128 v[162:165], v[18:19], off offset:2048 th:TH_LOAD_NT
    global_load_b128 v[166:169], v[18:19], off offset:2560 th:TH_LOAD_NT
    global_load_b128 v[154:157], v[18:19], off offset:3072 th:TH_LOAD_NT
    global_load_b128 v[158:161], v[18:19], off offset:3584 th:TH_LOAD_NT
    global_load_b128 v[138:141], v[18:19], off offset:4096 th:TH_LOAD_NT
    global_load_b128 v[142:145], v[18:19], off offset:4608 th:TH_LOAD_NT
    v_cmp_ne_u32_e64 s0, v9, v10
    s_and_b32 vcc_lo, vcc_lo, s0
    v_subrev_co_ci_u32_e64 v5, null, 0, v8, vcc_lo
    v_cmp_lt_i32_e32 vcc_lo, 14, v9
    v_cndmask_b32_e32 v228, v5, v4, vcc_lo
    v_mad_nc_i64_i32 v[4:5], 0x1400, v228, s[4:5]
    v_mad_nc_i64_i32 v[6:7], 0xa0, v228, s[6:7]
    v_add_nc_u64_e32 v[220:221], v[4:5], v[2:3]
    s_clause 0x3
    global_load_b128 v[146:149], v[18:19], off offset:5120 th:TH_LOAD_NT
    global_load_b128 v[150:153], v[18:19], off offset:5632 th:TH_LOAD_NT
    global_load_b128 v[130:133], v[18:19], off offset:6144 th:TH_LOAD_NT
    global_load_b128 v[134:137], v[18:19], off offset:6656 th:TH_LOAD_NT
    s_clause 0x1
    global_load_b128 v[208:211], v[6:7], off
    global_load_b128 v[204:207], v[6:7], off offset:16
    s_clause 0xf
    global_load_b128 v[114:117], v[220:221], off
    global_load_b128 v[118:121], v[220:221], off offset:32

// ==== tail: sum over the ranks behind the experts ====
    global_load_b128 v[122:125], v[220:221], off offset:64
    global_load_b128 v[126:129], v[220:221], off offset:96
    global_load_b128 v[98:101], v[220:221], off offset:128
    global_load_b128 v[102:105], v[220:221], off offset:160
    global_load_b128 v[106:109], v[220:221], off offset:192
    global_load_b128 v[110:113], v[220:221], off offset:224
    global_load_b128 v[82:85], v[220:221], off offset:256
    global_load_b128 v[86:89], v[220:221], off offset:288
    global_load_b128 v[90:93], v[220:221], off offset:320
    global_load_b128 v[94:97], v[220:221], off offset:352
    global_load_b128 v[66:69], v[220:221], off offset:384
    global_load_b128 v[70:73], v[220:221], off offset:416
    global_load_b128 v[74:77], v[220:221], off offset:448
    global_load_b128 v[78:81], v[220:221], off offset:480
    s_wait_loadcnt 0x22
    s_clause 0x5
    global_load_b128 v[50:53], v[220:221], off offset:512
    global_load_b128 v[54:57], v[220:221], off offset:544
    global_load_b128 v[58:61], v[220:221], off offset:576
    global_load_b128 v[62:65], v[220:221], off offset:608
    global_load_b128 v[34:37], v[220:221], off offset:640
    global_load_b128 v[38:41], v[220:221], off offset:672
    s_wait_loadcnt 0x26
    s_clause 0x5
    global_load_b128 v[42:45], v[220:221], off offset:704
    global_load_b128 v[46:49], v[220:221], off offset:736
    global_load_b128 v[2:5], v[220:221], off offset:768
    global_load_b128 v[6:9], v[220:221], off offset:800
    global_load_b128 v[10:13], v[220:221], off offset:832
    global_load_b128 v[14:17], v[220:221], off offset:864
    s_clause 0x1
    global_load_b128 v[186:189], v[18:19], off offset:7168 th:TH_LOAD_NT
    global_load_b128 v[190:193], v[18:19], off offset:7680 th:TH_LOAD_NT
    s_clause 0x7
    global_load_b32 v219, v[20:21], off th:TH_LOAD_NT
    global_load_b32 v218, v[20:21], off offset:128 th:TH_LOAD_NT
    global_load_b32 v217, v[20:21], off offset:256 th:TH_LOAD_NT
    global_load_b32 v216, v[20:21], off offset:384 th:TH_LOAD_NT
    global_load_b32 v215, v[20:21], off offset:512 th:TH_LOAD_NT
    global_load_b32 v214, v[20:21], off offset:640 th:TH_LOAD_NT
    global_load_b32 v213, v[20:21], off offset:768 th:TH_LOAD_NT
    global_load_b32 v212, v[20:21], off offset:896 th:TH_LOAD_NT
    s_clause 0x3
    global_load_b128 v[18:21], v[220:221], off offset:896
    global_load_b128 v[22:25], v[220:221], off offset:928
    global_load_b128 v[26:29], v[220:221], off offset:960
    global_load_b128 v[30:33], v[220:221], off offset:992
    v_mad_co_u64_u32 v[222:223], null, 0x32000, v196, s[14:15]
    v_mad_co_u64_u32 v[196:197], null, 0x320000, v196, s[12:13]
    v_lshlrev_b32_e32 v203, 1, v1
    v_mov_b32_e32 v227, v195
    s_add_nc_u64 s[0:1], s[6:7], 60
    v_and_b32_e32 v226, 64, v203
    v_mad_nc_i64_i32 v[222:223], 0x2800, v235, v[222:223]
    v_add_nc_u64_e32 v[224:225], 0x2000, v[196:197]
    v_mov_b32_e32 v203, v195
    v_mov_b32_e32 v196, 0
    v_mad_nc_i64_i32 v[224:225], 0x28000, v235, v[224:225]
    v_add_nc_u64_e32 v[226:227], v[222:223], v[226:227]
    v_mad_nc_i64_i32 v[222:223], 0xa0, v228, s[0:1]
    v_mov_b32_e32 v197, v196
    s_mov_b64 s[0:1], 0
    v_add_nc_u64_e32 v[226:227], v[226:227], v[200:201]
    v_add_nc_u64_e32 v[228:229], v[224:225], v[198:199]
    v_mov_b32_e32 v198, v196
    v_mov_b32_e32 v199, v196
    v_mov_b32_e32 v200, v196
    v_mov_b32_e32 v201, v196
    v_add_nc_u64_e32 v[224:225], v[226:227], v[202:203]
    v_add_nc_u64_e32 v[226:227], v[228:229], v[194:195]
    v_mov_b32_e32 v202, v196
    v_mov_b32_e32 v203, v196
.L_17124:
    v_add_nc_u64_e32 v[230:231], s[0:1], v[224:225]
    v_add_nc_u64_e32 v[228:229], s[0:1], v[220:221]
    s_wait_loadcnt 0xb
    v_wmma_scale_f32_16x16x128_f8f6f4 v[196:203], v[170:177], v[114:129], v[196:203], v219, v208 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x1
    global_load_b128 v[170:173], v[226:227], off th:TH_LOAD_NT
    global_load_b128 v[174:177], v[226:227], off offset:512 th:TH_LOAD_NT
    global_load_b32 v208, v[222:223], off offset:-28
    global_load_b32 v219, v[230:231], off offset:1024 th:TH_LOAD_NT
    s_clause 0x3
    global_load_b128 v[114:117], v[228:229], off offset:1024
    global_load_b128 v[118:121], v[228:229], off offset:1056
    global_load_b128 v[122:125], v[228:229], off offset:1088
    global_load_b128 v[126:129], v[228:229], off offset:1120
    s_wait_loadcnt 0x12
    v_wmma_scale_f32_16x16x128_f8f6f4 v[196:203], v[178:185], v[98:113], v[196:203], v218, v209 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x1
    global_load_b128 v[178:181], v[226:227], off offset:1024 th:TH_LOAD_NT
    global_load_b128 v[182:185], v[226:227], off offset:1536 th:TH_LOAD_NT
    global_load_b32 v218, v[230:231], off offset:1152 th:TH_LOAD_NT
    s_clause 0x3
    global_load_b128 v[98:101], v[228:229], off offset:1152
    global_load_b128 v[102:105], v[228:229], off offset:1184
    global_load_b128 v[106:109], v[228:229], off offset:1216
    global_load_b128 v[110:113], v[228:229], off offset:1248
    global_load_b32 v209, v[222:223], off offset:-24
    s_wait_loadcnt 0x19
    v_wmma_scale_f32_16x16x128_f8f6f4 v[196:203], v[162:169], v[82:97], v[196:203], v217, v210 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x1
    global_load_b128 v[162:165], v[226:227], off offset:2048 th:TH_LOAD_NT
    global_load_b128 v[166:169], v[226:227], off offset:2560 th:TH_LOAD_NT
    global_load_b32 v217, v[230:231], off offset:1280 th:TH_LOAD_NT
    s_clause 0x3
    global_load_b128 v[82:85], v[228:229], off offset:1280
    global_load_b128 v[86:89], v[228:229], off offset:1312
    global_load_b128 v[90:93], v[228:229], off offset:1344
    global_load_b128 v[94:97], v[228:229], off offset:1376
    global_load_b32 v210, v[222:223], off offset:-20
    s_wait_loadcnt 0x20
    v_wmma_scale_f32_16x16x128_f8f6f4 v[196:203], v[154:161], v[66:81], v[196:203], v216, v211 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x1
    global_load_b128 v[154:157], v[226:227], off offset:3072 th:TH_LOAD_NT
    global_load_b128 v[158:161], v[226:227], off offset:3584 th:TH_LOAD_NT
    global_load_b32 v216, v[230:231], off offset:1408 th:TH_LOAD_NT
    s_clause 0x3
    global_load_b128 v[66:69], v[228:229], off offset:1408
    global_load_b128 v[70:73], v[228:229], off offset:1440
    global_load_b128 v[74:77], v[228:229], off offset:1472
    global_load_b128 v[78:81], v[228:229], off offset:1504
    global_load_b32 v211, v[222:223], off offset:-16
    s_wait_loadcnt 0x27
    v_wmma_scale_f32_16x16x128_f8f6f4 v[196:203], v[138:145], v[50:65], v[196:203], v215, v204 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x1
    global_load_b128 v[138:141], v[226:227], off offset:4096 th:TH_LOAD_NT
    global_load_b128 v[142:145], v[226:227], off offset:4608 th:TH_LOAD_NT
    global_load_b32 v215, v[230:231], off offset:1536 th:TH_LOAD_NT
    s_clause 0x3
    global_load_b128 v[50:53], v[228:229], off offset:1536
    global_load_b128 v[54:57], v[228:229], off offset:1568
    global_load_b128 v[58:61], v[228:229], off offset:1600
    global_load_b128 v[62:65], v[228:229], off offset:1632
    global_load_b32 v204, v[222:223], off offset:-12
    s_wait_loadcnt 0x2e
    v_wmma_scale_f32_16x16x128_f8f6f4 v[196:203], v[146:153], v[34:49], v[196:203], v214, v205 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x1
    global_load_b128 v[146:149], v[226:227], off offset:5120 th:TH_LOAD_NT
    global_load_b128 v[150:153], v[226:227], off offset:5632 th:TH_LOAD_NT
    global_load_b32 v214, v[230:231], off offset:1664 th:TH_LOAD_NT
    s_clause 0x3
    global_load_b128 v[34:37], v[228:229], off offset:1664
    global_load_b128 v[38:41], v[228:229], off offset:1696
    global_load_b128 v[42:45], v[228:229], off offset:1728
    global_load_b128 v[46:49], v[228:229], off offset:1760
    global_load_b32 v205, v[222:223], off offset:-8
    s_wait_loadcnt 0x35
    v_wmma_scale_f32_16x16x128_f8f6f4 v[196:203], v[130:137], v[2:17], v[196:203], v213, v206 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x1
    global_load_b128 v[130:133], v[226:227], off offset:6144 th:TH_LOAD_NT
    global_load_b128 v[134:137], v[226:227], off offset:6656 th:TH_LOAD_NT
    global_load_b32 v213, v[230:231], off offset:1792 th:TH_LOAD_NT
    s_clause 0x3
    global_load_b128 v[2:5], v[228:229], off offset:1792
    global_load_b128 v[6:9], v[228:229], off offset:1824
    global_load_b128 v[10:13], v[228:229], off offset:1856
    global_load_b128 v[14:17], v[228:229], off offset:1888
    global_load_b32 v206, v[222:223], off offset:-4
    s_wait_loadcnt 0x38
    v_wmma_scale_f32_16x16x128_f8f6f4 v[196:203], v[186:193], v[18:33], v[196:203], v212, v207 matrix_a_fmt:MATRIX_FMT_FP4
    s_clause 0x1
    global_load_b128 v[186:189], v[226:227], off offset:7168 th:TH_LOAD_NT
    global_load_b128 v[190:193], v[226:227], off offset:7680 th:TH_LOAD_NT
    global_load_b32 v212, v[230:231], off offset:1920 th:TH_LOAD_NT
    s_clause 0x3
    global_load_b128 v[18:21], v[228:229], off offset:1920
    global_load_b128 v[22:25], v[228:229], off offset:1952
    global_load_b128 v[26:29], v[228:229], off offset:1984
    global_load_b128 v[30:33], v[228:229], off offset:2016
    global_load_b32 v207, v[222:223], off
    v_add_nc_u64_e32 v[222:223], 32, v[222:223]
    v_add_nc_u64_e32 v[226:227], 0x2000, v[226:227]
    s_add_nc_u64 s[0:1], s[0:1], 0x400
    s_cmp_lg_u32 s0, 0x1000
    s_cbranch_scc1 .L_17124
    s_wait_loadcnt 0x38
    v_wmma_scale_f32_16x16x128_f8f6f4 v[196:203], v[170:177], v[114:129], v[196:203], v219, v208 matrix_a_fmt:MATRIX_FMT_FP4
    s_mov_b32 s0, exec_lo
    s_wait_loadcnt 0x30
    v_wmma_scale_f32_16x16x128_f8f6f4 v[196:203], v[178:185], v[98:113], v[196:203], v218, v209 matrix_a_fmt:MATRIX_FMT_FP4
    s_wait_loadcnt 0x28
    v_wmma_scale_f32_16x16x128_f8f6f4 v[196:203], v[162:169], v[82:97], v[196:203], v217, v210 matrix_a_fmt:MATRIX_FMT_FP4
    s_wait_loadcnt 0x20
    v_wmma_scale_f32_16x16x128_f8f6f4 v[196:203], v[154:161], v[66:81], v[196:203], v216, v211 matrix_a_fmt:MATRIX_FMT_FP4
    s_wait_loadcnt 0x18
    v_wmma_scale_f32_16x16x128_f8f6f4 v[196:203], v[138:145], v[50:65], v[196:203], v215, v204 matrix_a_fmt:MATRIX_FMT_FP4
    s_wait_loadcnt 0x10
    v_wmma_scale_f32_16x16x128_f8f6f4 v[196:203], v[146:153], v[34:49], v[196:203], v214, v205 matrix_a_fmt:MATRIX_FMT_FP4
    s_wait_loadcnt 0x8
    v_wmma_scale_f32_16x16x128_f8f6f4 v[196:203], v[130:137], v[2:17], v[196:203], v213, v206 matrix_a_fmt:MATRIX_FMT_FP4
    s_wait_loadcnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[196:203], v[186:193], v[18:33], v[196:203], v212, v207 matrix_a_fmt:MATRIX_FMT_FP4
    v_nop
    v_nop
    v_nop
    v_nop
    v_minimum_f32 v3, 0x41200000, v198
    v_minimum_f32 v2, 0x41200000, v196
    v_minimum_f32 v5, 0x41200000, v199
    v_minimum_f32 v4, 0x41200000, v197
    v_minimum_f32 v7, 0x41200000, v202
    v_minimum_f32 v6, 0x41200000, v200
    v_pk_mul_f32 v[10:11], v[2:3], s[68:69] op_sel_hi:[1,0]
    v_minimum_f32 v9, 0x41200000, v203
    v_pk_mul_f32 v[16:17], v[4:5], s[68:69] op_sel_hi:[1,0]
    v_minimum_f32 v8, 0x41200000, v201
    v_pk_mul_f32 v[18:19], v[6:7], s[68:69] op_sel_hi:[1,0]
    v_exp_f32_e32 v10, v10
    v_permlanex16_b32 v12, v196, s34, 0xfedcba98
    v_exp_f32_e32 v11, v11

// ==== tail: seam (1/2) ====
    v_pk_mul_f32 v[20:21], v[8:9], s[68:69] op_sel_hi:[1,0]
    v_exp_f32_e32 v16, v16
    v_permlanex16_b32 v14, v197, s34, 0xfedcba98
    v_exp_f32_e32 v17, v17
    v_permlanex16_b32 v13, v198, s34, 0xfedcba98
    v_add_f32_e32 v10, 1.0, v10
    v_exp_f32_e32 v18, v18
    v_add_f32_e32 v11, 1.0, v11
    v_exp_f32_e32 v19, v19
    v_add_f32_e32 v16, 1.0, v16
    v_exp_f32_e32 v20, v20
    v_add_f32_e32 v17, 1.0, v17
    v_exp_f32_e32 v21, v21
    v_permlanex16_b32 v15, v199, s34, 0xfedcba98
    v_rcp_f32_e32 v10, v10
    v_permlanex16_b32 v22, v202, s34, 0xfedcba98
    v_rcp_f32_e32 v11, v11
    v_add_f32_e32 v18, 1.0, v18
    v_rcp_f32_e32 v16, v16
    v_add_f32_e32 v23, 1.0, v19
    v_rcp_f32_e32 v17, v17
    v_add_f32_e32 v27, 1.0, v20
    v_add_f32_e32 v28, 1.0, v21
    v_minimummaximum_f32 v13, v13, 0x41200000, s17
    v_minimummaximum_f32 v12, v12, 0x41200000, s17
    v_minimummaximum_f32 v15, v15, 0x41200000, s17
    v_minimummaximum_f32 v14, v14, 0x41200000, s17
    v_pk_mul_f32 v[2:3], v[2:3], v[10:11]
    v_pk_mul_f32 v[4:5], v[4:5], v[16:17]
    v_minimummaximum_f32 v19, v22, 0x41200000, s17
    v_rcp_f32_e32 v20, v18
    v_permlanex16_b32 v24, v200, s34, 0xfedcba98
    v_rcp_f32_e32 v21, v23
    v_permlanex16_b32 v25, v201, s34, 0xfedcba98
    v_rcp_f32_e32 v22, v27
    v_permlanex16_b32 v26, v203, s34, 0xfedcba98
    v_rcp_f32_e32 v23, v28
    v_pk_mul_f32 v[2:3], v[12:13], v[2:3]
    v_pk_mul_f32 v[4:5], v[14:15], v[4:5]
    v_minimummaximum_f32 v18, v24, 0x41200000, s17
    v_minimummaximum_f32 v11, v26, 0x41200000, s17
    v_minimummaximum_f32 v10, v25, 0x41200000, s17
    v_pk_mul_f32 v[6:7], v[6:7], v[20:21]
    v_cvt_pk_bf16_f32 v3, v2, v3
    v_pk_mul_f32 v[8:9], v[8:9], v[22:23]
    v_cvt_pk_bf16_f32 v12, v4, v5
    v_pk_mul_f32 v[6:7], v[6:7], v[18:19]
    v_lshlrev_b32_e32 v4, 16, v3
    v_pk_mul_f32 v[8:9], v[8:9], v[10:11]
    v_lshlrev_b32_e32 v2, 16, v12
    v_and_b32_e32 v5, 0xffff0000, v3
    v_cvt_pk_bf16_f32 v7, v6, v7
    v_and_b32_e32 v3, 0xffff0000, v12
    v_cvt_pk_bf16_f32 v9, v8, v9
    v_maximum3_f32 v10, |v4|, 0, |v2|
    v_lshlrev_b32_e32 v6, 16, v7
    v_and_b32_e32 v7, 0xffff0000, v7
    v_lshlrev_b32_e32 v8, 16, v9
    v_maximum3_f32 v11, v10, |v5|, |v3|
    v_or_b32_e32 v10, 0x11c00, v236
    v_and_b32_e32 v9, 0xffff0000, v9
    v_maximum3_f32 v11, v11, |v6|, |v8|
    v_lshl_add_u32 v12, v234, 7, v10
    v_maximum3_f32 v11, v11, |v7|, |v9|
    ds_store_b32 v12, v11
    s_wait_storecnt_dscnt 0x0
    v_cmpx_eq_u32_e32 0, v238
    v_lshl_add_u32 v11, v234, 2, 0x12040
    v_mov_b32_e32 v12, s96
    ds_store_b32 v11, v12
    s_or_b32 exec_lo, exec_lo, s0
    v_bfe_i32 v11, v234, 0, 8
    s_mov_b32 s0, exec_lo
    v_lshrrev_b16 v11.l, 13, v11.l
    v_and_b16 v11.l, v11.l, 3
    v_add_nc_u16 v11.l, v234.l, v11.l
    v_and_b16 v11.l, v11.l, -4
    v_sub_nc_u16 v11.l, v234.l, v11.l
    v_add_nc_u16 v13.l, v11.l, 1
    v_bfe_i32 v12, v13, 0, 8
    v_lshrrev_b16 v11.h, 13, v12.l op_sel:[0,0,1]
    v_and_b16 v11.h, v11.h, 3 op_sel:[1,0,1]
    v_add_nc_u16 v11.h, v13.l, v11.h op_sel:[0,1,1]
    v_and_b16 v11.h, 0xfc, v11.h op_sel:[0,1,1]
    v_bfe_i32 v12, v11, 0, 8
    v_sub_nc_u16 v14.l, v13.l, v11.h op_sel:[0,1,0]
    v_sub_nc_u32_e32 v13, v234, v12
    v_bfe_i32 v14, v14, 0, 8
    v_add_lshl_u32 v14, v13, v14, 2
    v_add3_u32 v14, 0, v14, 0x12040
    ds_load_b32 v15, v14
    s_wait_dscnt 0x0
    v_cmpx_ne_u32_e32 s96, v15
    s_cbranch_execz .L_1795c
    s_mov_b32 s3, 0
    s_mov_b32 s1, 0
.L_17920:
    s_sleep 1
    ds_load_b32 v15, v14
    s_add_co_i32 s4, s3, 1
    s_cmp_gt_u32 s3, 0xffffe
    s_cselect_b32 s3, -1, 0
    s_wait_dscnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s96, v15
    s_or_b32 s3, s3, vcc_lo
    s_and_b32 s3, exec_lo, s3
    s_or_b32 s1, s3, s1
    s_mov_b32 s3, s4
    s_and_not1_b32 exec_lo, exec_lo, s1
    s_cbranch_execnz .L_17920
.L_1795c:
    s_or_b32 exec_lo, exec_lo, s0
    v_add_nc_u16 v15.l, v11.l, 2
    s_min_u32 s0, s2, 16
    s_mov_b32 s1, exec_lo
    v_bfe_i32 v14, v15, 0, 8
    v_lshrrev_b16 v11.h, 13, v14.l op_sel:[0,0,1]
    v_and_b16 v11.h, v11.h, 3 op_sel:[1,0,1]
    v_add_nc_u16 v11.h, v15.l, v11.h op_sel:[0,1,1]
    v_and_b16 v11.h, 0xfc, v11.h op_sel:[0,1,1]
    v_sub_nc_u16 v14.l, v15.l, v11.h op_sel:[0,1,0]
    v_bfe_i32 v14, v14, 0, 8
    v_add_lshl_u32 v14, v13, v14, 2
    v_add3_u32 v14, 0, v14, 0x12040
    ds_load_b32 v15, v14
    s_wait_dscnt 0x0
    v_cmpx_ne_u32_e32 s96, v15
    s_cbranch_execz .L_17a18
    s_mov_b32 s3, 0
    s_mov_b32 s2, 0
.L_179dc:
    s_sleep 1
    ds_load_b32 v15, v14
    s_add_co_i32 s4, s3, 1
    s_cmp_gt_u32 s3, 0xffffe
    s_cselect_b32 s3, -1, 0
    s_wait_dscnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s96, v15
    s_or_b32 s3, s3, vcc_lo
    s_and_b32 s3, exec_lo, s3
    s_or_b32 s2, s3, s2
    s_mov_b32 s3, s4
    s_and_not1_b32 exec_lo, exec_lo, s2
    s_cbranch_execnz .L_179dc
.L_17a18:
    s_or_b32 exec_lo, exec_lo, s1
    v_add_nc_u32_e32 v14, -1, v12
    s_mov_b32 s1, exec_lo
    v_and_b32_e32 v14, 3, v14
    v_add_lshl_u32 v14, v14, v13, 2
    v_add3_u32 v14, 0, v14, 0x12040
    ds_load_b32 v15, v14
    s_wait_dscnt 0x0
    v_cmpx_ne_u32_e32 s96, v15
    s_cbranch_execz .L_17a94
    s_mov_b32 s3, 0
    s_mov_b32 s2, 0
.L_17a58:
    s_sleep 1
    ds_load_b32 v15, v14
    s_add_co_i32 s4, s3, 1
    s_cmp_gt_u32 s3, 0xffffe
    s_cselect_b32 s3, -1, 0
    s_wait_dscnt 0x0
    v_cmp_eq_u32_e32 vcc_lo, s96, v15
    s_or_b32 s3, s3, vcc_lo
    s_and_b32 s3, exec_lo, s3
    s_or_b32 s2, s3, s2
    s_mov_b32 s3, s4
    s_and_not1_b32 exec_lo, exec_lo, s2
    s_cbranch_execnz .L_17a58
.L_17a94:
    s_or_b32 exec_lo, exec_lo, s1
    v_cmp_gt_u32_e32 vcc_lo, s0, v238
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_13358
    v_lshlrev_b32_e32 v13, 7, v13
    v_mov_b32_e32 v239, v195
    v_lshlrev_b32_e32 v20, 4, v12
    v_mov_b16_e32 v18.h, 0
    v_and_b16 v11.l, 0xff, v11.l
    v_lshl_or_b32 v14, v238, 2, v13
    v_add_nc_u32_e32 v10, v10, v13
    v_mov_b32_e32 v23, s96
    v_mov_b16_e32 v22.l, v18.h
    v_mov_b16_e32 v22.h, v18.h
    v_add3_u32 v13, v14, 0, 0x11c80
    v_mov_b16_e32 v18.l, v18.h
    v_mov_b32_e32 v19, s96
    ds_load_b32 v10, v10
    ds_load_2addr_b32 v[14:15], v13 offset1:32
    ds_load_b32 v13, v13 offset:256
    s_wait_dscnt 0x1
    v_maximum3_f32 v10, v10, v14, v15
    s_wait_dscnt 0x0
    v_maximum3_f32 v10, v10, v13, 0x2edbe6ff
    v_div_scale_f32 v13, null, 0x43e00000, 0x43e00000, v10
    v_div_scale_f32 v16, vcc_lo, v10, 0x43e00000, v10
    v_rcp_f32_e32 v14, v13
    v_nop
    v_fma_f32 v15, -v13, v14, 1.0
    v_fmac_f32_e32 v14, v15, v14
    v_mul_f32_e32 v15, v16, v14
    v_fma_f32 v17, -v13, v15, v16
    v_fmac_f32_e32 v15, v17, v14
    v_fma_f32 v13, -v13, v15, v16
    v_lshl_add_u32 v16, v233, 2, v233
    v_div_fmas_f32 v13, v13, v14, v15
    v_mul_lo_u32 v14, 0x48, v235
    v_ashrrev_i32_e32 v17, 31, v16
    v_div_fixup_f32 v10, v13, 0x43e00000, v10
    v_add_nc_u64_e32 v[16:17], v[16:17], v[238:239]
    v_ashrrev_i32_e32 v15, 31, v14
    v_and_b32_e32 v13, 0x7fffff, v10
    v_bfe_u32 v10, v10, 23, 8
    v_add_nc_u64_e32 v[14:15], s[26:27], v[14:15]
    v_cmp_ne_u32_e32 vcc_lo, 0, v13
    v_mad_nc_u64_u32 v[12:13], 0x510, v16, v[14:15]
    v_add_co_ci_u32_e64 v10, null, 0, v10, vcc_lo
    v_cmp_eq_u16_e32 vcc_lo, 0, v11.l
    v_med3_u32 v10, v10, 1, 0xfe
    v_mad_i32_i24 v13, 0x510, v17, v13
    v_lshlrev_b32_e32 v21, 23, v10
    v_sub_nc_u32_e32 v14, 0x7f000000, v21
    v_ashrrev_i32_e32 v21, 31, v20
    v_pk_mul_f32 v[4:5], v[14:15], v[4:5] op_sel_hi:[0,1]
    v_pk_mul_f32 v[2:3], v[14:15], v[2:3] op_sel_hi:[0,1]
    v_pk_mul_f32 v[6:7], v[14:15], v[6:7] op_sel_hi:[0,1]
    v_pk_mul_f32 v[8:9], v[14:15], v[8:9] op_sel_hi:[0,1]
    v_maximumminimum_f32 v5, v5, s61, 0x43e00000
    v_maximumminimum_f32 v4, v4, s61, 0x43e00000
    v_maximumminimum_f32 v14, v3, s61, 0x43e00000
    v_maximumminimum_f32 v15, v2, s61, 0x43e00000
    v_maximumminimum_f32 v7, v7, s61, 0x43e00000
    v_maximumminimum_f32 v6, v6, s61, 0x43e00000
    v_maximumminimum_f32 v8, v8, s61, 0x43e00000
    v_maximumminimum_f32 v9, v9, s61, 0x43e00000
    v_add_nc_u64_e32 v[2:3], v[12:13], v[20:21]
    v_cvt_pk_fp8_f32 v22.l, v4, v15
    v_cvt_pk_fp8_f32 v22.h, v5, v14 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v18.l, v6, v8
    v_cvt_pk_fp8_f32 v18.h, v7, v9 op_sel:[0,0,1]
    s_clause 0x1
    global_store_b64 v[2:3], v[22:23], off scope:SCOPE_SYS
    global_store_b64 v[2:3], v[18:19], off offset:8 scope:SCOPE_SYS
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_13358
    v_mov_b32_e32 v11, s96
    global_store_b64 v[12:13], v[10:11], off offset:64 scope:SCOPE_SYS
    s_branch .L_13358
.L_17ccc:
    s_mul_hi_i32 s5, s14, 0x66666667
    s_bfe_i32 s2, s2, 0x10009
    s_mul_i32 s4, s78, 0x500000
    s_lshr_b32 s6, s5, 31
    s_ashr_i32 s5, s5, 4
    v_ashrrev_i32_e32 v5, 31, v66
    s_mov_b32 s3, s2
    s_or_b32 s40, s4, 0x6e000
    s_add_co_i32 s4, s5, s6
    s_and_b64 s[6:7], s[2:3], 0x258000
    s_mul_i32 s2, s4, 40
    s_or_b32 s16, s20, 0x80000003
    v_lshrrev_b32_e32 v5, 29, v5
    s_cmp_lg_u32 s14, s2
    v_cmp_gt_i32_e32 vcc_lo, 0, v3
    s_cselect_b32 s2, -1, 0
    s_cmp_lt_i32 s14, 0
    v_add_nc_u32_e32 v6, v66, v5
    s_cselect_b32 s3, -1, 0
    v_ashrrev_i32_e32 v10, 31, v4
    s_and_b32 s2, s3, s2
    s_sub_co_ci_u32 s5, s4, 0
    v_and_b32_e32 v7, -8, v6
    v_mad_u32 v8, 0xfffffb00, s5, v4
    v_ashrrev_i32_e32 v6, 3, v6
.if RANK == 0
    s_cmp_lg_u32 s5, 0
.endif
.if RANK == 1
    s_cmp_lg_u32 s5, 1
.endif
.if RANK == 2
    s_cmp_lg_u32 s5, 2
.endif
.if RANK == 3
    s_cmp_lg_u32 s5, 3
.endif
    v_lshrrev_b32_e32 v10, 28, v10
    v_sub_nc_u32_e32 v28, v66, v7
    v_cmp_ne_u32_e64 s3, v66, v7
    s_cselect_b32 s2, -1, 0
    s_add_nc_u64 s[8:9], s[8:9], s[40:41]
    v_ashrrev_i32_e32 v9, 31, v8
    v_bfe_i32 v5, v28, 0, 8
    s_and_b32 vcc_lo, vcc_lo, s3
    v_cmp_gt_i32_e64 s4, 0, v8
    v_subrev_co_ci_u32_e64 v6, null, 0, v6, vcc_lo
    v_lshrrev_b32_e32 v9, 28, v9
    v_lshrrev_b16 v5.l, 13, v5.l
    v_cmp_gt_i32_e64 s3, 0, v28
    v_mul_lo_u32 v6, 0x190, v6
    s_load_b64 s[70:71], s[48:49], 0x5e0 nv
    v_add_nc_u32_e32 v9, v8, v9
    v_and_b16 v5.l, v5.l, 3
    v_and_b32_e32 v7, -16, v9
    v_add_nc_u16 v5.l, v28.l, v5.l
    v_cmp_ne_u32_e32 vcc_lo, v8, v7
    v_ashrrev_i32_e32 v8, 4, v9
    v_bfe_i32 v5, v5, 0, 8
    v_add_nc_u32_e32 v7, v4, v10
    s_and_b32 vcc_lo, s4, vcc_lo
    v_subrev_co_ci_u32_e64 v8, null, 0, v8, vcc_lo
    v_ashrrev_i16 v5.l, 2, v5.l
    v_and_b32_e32 v7, 0x7ffffff0, v7
    v_add_lshl_u32 v6, v8, v6, 5
    v_bfe_i32 v5, v5, 0, 16
    v_sub_nc_u32_e32 v7, v4, v7
    v_mad_u32 v6, 0xa000, s5, v6
    s_load_b64 s[4:5], s[36:37], 0x260 nv
    v_lshlrev_b32_e32 v8, 2, v5
    v_lshlrev_b32_e32 v7, 1, v7
    v_cmp_ne_u32_e32 vcc_lo, v28, v8
    v_add3_u32 v5, v6, v7, v5
    s_and_b32 vcc_lo, s3, vcc_lo
    v_subrev_co_ci_u32_e64 v6, null, 0, v5, vcc_lo
    v_ashrrev_i32_e32 v5, 31, v4
    v_ashrrev_i32_e32 v7, 31, v6

// ==== tail: experts: list of the chosen experts ====
    s_wait_kmcnt 0x0
    s_add_nc_u64 s[4:5], s[6:7], s[4:5]
    v_lshl_add_u64 v[26:27], v[6:7], 4, s[8:9]
    s_clause 0x4
    global_load_u16 v30, v73, s[4:5] scale_offset
    global_load_u16 v31, v73, s[4:5] offset:10240 scale_offset
    global_load_u16 v32, v73, s[4:5] offset:20480 scale_offset
    global_load_u16 v33, v73, s[4:5] offset:30720 scale_offset
    global_load_u16 v29, v73, s[4:5] offset:40960 scale_offset
    s_clause 0x9
    global_load_b64 v[8:9], v[26:27], off scope:SCOPE_SYS
    global_load_b64 v[14:15], v[26:27], off offset:8 scope:SCOPE_SYS
    global_load_b64 v[10:11], v[26:27], off offset:40960 scope:SCOPE_SYS
    global_load_b64 v[16:17], v[26:27], off offset:40968 scope:SCOPE_SYS
    global_load_b64 v[20:21], v[26:27], off offset:81920 scope:SCOPE_SYS
    global_load_b64 v[24:25], v[26:27], off offset:81928 scope:SCOPE_SYS
    global_load_b64 v[18:19], v[26:27], off offset:122880 scope:SCOPE_SYS
    global_load_b64 v[22:23], v[26:27], off offset:122888 scope:SCOPE_SYS
    global_load_b64 v[6:7], v[26:27], off offset:163840 scope:SCOPE_SYS
    global_load_b64 v[12:13], v[26:27], off offset:163848 scope:SCOPE_SYS
    s_wait_loadcnt 0x9
    v_cmp_ne_u32_e32 vcc_lo, s16, v9
    s_wait_loadcnt 0x8
    v_cmp_ne_u32_e64 s4, s16, v15
    s_wait_loadcnt 0x7
    v_cmp_ne_u32_e64 s5, s16, v11
    s_wait_loadcnt 0x6
    v_cmp_ne_u32_e64 s6, s16, v17
    s_wait_loadcnt 0x5
    v_cmp_ne_u32_e64 s7, s16, v21
    s_wait_loadcnt 0x4
    v_cmp_ne_u32_e64 s8, s16, v25
    s_wait_loadcnt 0x3
    v_cmp_ne_u32_e64 s9, s16, v19
    s_wait_loadcnt 0x2
    v_cmp_ne_u32_e64 s10, s16, v23
    s_or_b32 s4, vcc_lo, s4
    s_or_b32 s5, s5, s6
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e64 s11, s16, v7
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e64 s12, s16, v13
    s_or_b32 s6, s7, s8
    s_or_b32 s4, s4, s5
    s_or_b32 s5, s9, s10
    s_or_b32 s4, s4, s6
    s_or_b32 s6, s11, s12
    s_or_b32 s4, s4, s5
    s_or_b32 s4, s4, s6
    s_and_b32 s5, s2, s4
    s_mov_b32 s4, 0
    s_and_saveexec_b32 s18, s5
    s_cbranch_execz .L_188fc
.if RANK == 0
    s_add_nc_u64 s[6:7], s[24:25], 0x1800000
.endif
.if RANK == 1
    s_add_nc_u64 s[6:7], s[26:27], 0x1800000
.endif
.if RANK == 2
    s_add_nc_u64 s[6:7], s[28:29], 0x1800000
.endif
.if RANK == 3
    s_add_nc_u64 s[6:7], s[30:31], 0x1800000
.endif
    s_mov_b64 s[10:11], 0
    s_mov_b64 s[8:9], 1
    s_mov_b32 s23, 0
    s_mov_b64 s[12:13], 0
.L_17fd8:
    s_and_b64 s[4:5], s[8:9], 0xff
    s_sleep 0
    s_wait_kmcnt 0x0
    s_or_b64 s[78:79], s[4:5], s[12:13]
    s_cbranch_scc0 .L_1815c
    s_cmp_lg_u64 s[4:5], 0
    s_cbranch_scc0 .L_18168
.L_17ff8:
    v_cmp_gt_i64_e64 s4, 0x3e9, s[8:9]
    s_mov_b32 s5, -1
    s_and_b32 vcc_lo, exec_lo, s4
    s_cbranch_vccz .L_18178
.L_18010:
    s_clause 0x9
    global_load_b64 v[8:9], v[26:27], off scope:SCOPE_SYS
    global_load_b64 v[14:15], v[26:27], off offset:8 scope:SCOPE_SYS
    global_load_b64 v[10:11], v[26:27], off offset:40960 scope:SCOPE_SYS
    global_load_b64 v[16:17], v[26:27], off offset:40968 scope:SCOPE_SYS
    global_load_b64 v[20:21], v[26:27], off offset:81920 scope:SCOPE_SYS
    global_load_b64 v[24:25], v[26:27], off offset:81928 scope:SCOPE_SYS
    global_load_b64 v[18:19], v[26:27], off offset:122880 scope:SCOPE_SYS
    global_load_b64 v[22:23], v[26:27], off offset:122888 scope:SCOPE_SYS
    global_load_b64 v[6:7], v[26:27], off offset:163840 scope:SCOPE_SYS
    global_load_b64 v[12:13], v[26:27], off offset:163848 scope:SCOPE_SYS
    s_add_nc_u64 s[8:9], s[8:9], 1
    s_wait_loadcnt 0x9
    v_cmp_ne_u32_e32 vcc_lo, s16, v9
    s_wait_loadcnt 0x8
    v_cmp_ne_u32_e64 s4, s16, v15
    s_or_b32 s35, vcc_lo, s4
    s_wait_loadcnt 0x7
    v_cmp_ne_u32_e32 vcc_lo, s16, v11
    s_wait_loadcnt 0x6
    v_cmp_ne_u32_e64 s4, s16, v17
    s_or_b32 s4, vcc_lo, s4
    s_wait_loadcnt 0x5
    v_cmp_ne_u32_e32 vcc_lo, s16, v21
    s_or_b32 s35, s35, s4
    s_wait_loadcnt 0x4
    v_cmp_ne_u32_e64 s4, s16, v25
    s_or_b32 s4, vcc_lo, s4
    s_wait_loadcnt 0x3
    v_cmp_ne_u32_e32 vcc_lo, s16, v19
    s_or_b32 s35, s35, s4
    s_wait_loadcnt 0x2
    v_cmp_ne_u32_e64 s4, s16, v23
    s_or_b32 s4, vcc_lo, s4
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e32 vcc_lo, s16, v7
    s_or_b32 s35, s35, s4
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e64 s4, s16, v13
    s_or_b32 s4, vcc_lo, s4
    s_or_b32 s4, s35, s4
    v_cmp_gt_i64_e64 s35, 0x77359400, s[10:11]
    s_and_b32 s35, s35, s4
    s_and_b32 s35, s5, s35
    s_xor_b32 s35, s35, -1
    s_and_b32 s35, exec_lo, s35
    s_or_b32 s23, s35, s23
    s_and_not1_b32 s19, s19, exec_lo
    s_and_b32 s5, s5, exec_lo
    s_and_b32 s4, s4, exec_lo
    s_or_b32 s19, s19, s5
    s_and_not1_b32 s5, s22, exec_lo
    s_or_b32 s22, s5, s4
    s_and_not1_b32 exec_lo, exec_lo, s23
    s_cbranch_execnz .L_17fd8
    s_branch .L_188f0
.L_1815c:
    s_sendmsg_rtn_b64 s[12:13], sendmsg(MSG_RTN_GET_REALTIME)
    s_cmp_lg_u64 s[4:5], 0
    s_cbranch_scc1 .L_17ff8
.L_18168:
    s_sendmsg_rtn_b64 s[4:5], sendmsg(MSG_RTN_GET_REALTIME)
    s_wait_kmcnt 0x0
    s_sub_nc_u64 s[10:11], s[4:5], s[12:13]
    s_branch .L_17ff8
.L_18178:
    global_load_b32 v6, v195, s[6:7] scope:SCOPE_SYS
    s_wait_loadcnt 0x0
    v_readfirstlane_b32 s4, v6
    s_cmp_eq_u32 s4, 0
    s_cselect_b32 s5, -1, 0
    s_branch .L_18010
.L_18198:
    s_mov_b32 s13, exec_lo
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    v_cmpx_eq_u32_e32 0, v3
    s_cbranch_execz .L_18378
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
    s_cbranch_execz .L_18378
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
    s_mov_b32 s15, 0
.L_182a4:
    v_cmp_gt_u64_e64 s3, 0x1388, s[10:11]
    s_sleep 1
    s_and_b32 vcc_lo, exec_lo, s3
    s_cbranch_vccz .L_18364
.L_182bc:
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
    s_or_b32 s15, s3, s15
    s_and_not1_b32 exec_lo, exec_lo, s15
    s_cbranch_execnz .L_182a4
    s_branch .L_18378
.L_18364:
    s_sleep 0x7f
    s_sleep 0x7f
    s_sleep 0x7f
    s_sleep 0x7f
    s_branch .L_182bc
.L_18378:
    s_or_b32 exec_lo, exec_lo, s13
    s_wait_storecnt_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s3, s2
    s_cbranch_execz .L_18490
    v_lshlrev_b32_e32 v4, 8, v64
    v_lshlrev_b32_e32 v5, 3, v64
    v_lshl_add_u32 v4, v66, 5, v4
    v_add_lshl_u32 v5, v5, v66, 5
    v_or_b32_e32 v4, 25, v4
    v_add_nc_u32_e32 v6, 0x2019, v5
    v_add_nc_u32_e32 v7, 0x4019, v5

// ==== tail: experts: gate/up ====
    v_add_nc_u32_e32 v8, 0x6019, v5
    v_add_nc_u32_e32 v5, 0x8019, v5
    global_load_b32 v4, v4, s[8:9] scale_offset
    global_load_b32 v6, v6, s[8:9] scale_offset
    global_load_b32 v7, v7, s[8:9] scale_offset
    global_load_b32 v8, v8, s[8:9] scale_offset
    global_load_b32 v5, v5, s[8:9] scale_offset
    s_wait_loadcnt 0x4
    v_add_f32_e32 v4, 0, v4
    s_wait_loadcnt 0x3
    v_add_f32_e32 v4, v6, v4
    s_wait_loadcnt 0x2
    v_add_f32_e32 v4, v7, v4
    s_wait_loadcnt 0x1
    v_add_f32_e32 v4, v8, v4
    s_wait_loadcnt 0x0
    v_add_f32_e32 v4, v5, v4
    v_permlanex16_b32 v5, v4, s34, 0xfedcba98
    v_add_f32_e32 v4, v4, v5
    v_add_f32_dpp v4, v4, v4 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v4, v4, v4 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v4, v4, v4 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v5, v4 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    s_and_b32 exec_lo, exec_lo, s1
    s_cbranch_execz .L_18490
    v_add_f32_e32 v4, v4, v5
    v_lshl_add_u32 v3, v3, 2, 0
    v_mul_f32_e32 v4, 0x394ccccd, v4
    v_add_f32_e32 v4, 0x1e3ce508, v4
    v_rsq_f32_e32 v4, v4
    ds_store_b32 v3, v4 offset:10240
.L_18490:
    s_or_b32 exec_lo, exec_lo, s3
    v_min_i32_e32 v18, 0xc7, v2
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_mul_hi_i32 v3, 0x66666667, v18
    v_lshrrev_b32_e32 v4, 31, v3
    v_ashrrev_i32_e32 v3, 4, v3
    s_barrier_wait 1
    v_add_nc_u32_e32 v3, v3, v4
    v_mul_lo_u32 v4, v3, 40
    v_sub_nc_u32_e32 v5, v18, v4
    v_cmp_ne_u32_e32 vcc_lo, v18, v4
    v_lshlrev_b32_e32 v4, 3, v5
    s_and_b32 s0, s0, vcc_lo
    v_cndmask_b32_e64 v5, 0, 1, s0
    s_mov_b32 s0, exec_lo
    v_mad_u32 v4, 0x140, s14, v4
    v_sub_nc_u32_e32 v3, v3, v5
    v_mad_u32 v6, 0x1400, v3, v4
    v_ashrrev_i32_e32 v5, 31, v4
    v_lshl_add_u64 v[10:11], v[4:5], 1, s[56:57]
    v_lshl_add_u32 v5, v3, 2, 0
    v_ashrrev_i32_e32 v7, 31, v6
    ds_load_b32 v20, v5 offset:10240
    v_lshlrev_b64_e32 v[8:9], 1, v[6:7]
    v_add_nc_u64_e32 v[14:15], s[6:7], v[8:9]
    global_load_b128 v[10:13], v[10:11], off
    global_load_b128 v[14:17], v[14:15], off
    s_wait_loadcnt 0x1
    v_and_b32_e32 v23, 0xffff0000, v10
    v_lshlrev_b32_e32 v22, 16, v10
    v_and_b32_e32 v25, 0xffff0000, v11
    v_lshlrev_b32_e32 v24, 16, v11
    s_wait_loadcnt 0x0
    v_and_b32_e32 v11, 0xffff0000, v14
    v_lshlrev_b32_e32 v10, 16, v14
    v_and_b32_e32 v29, 0xffff0000, v15
    v_lshlrev_b32_e32 v28, 16, v15
    v_and_b32_e32 v15, 0xffff0000, v16
    v_lshlrev_b32_e32 v14, 16, v16
    s_wait_dscnt 0x0
    v_pk_mul_f32 v[10:11], v[20:21], v[10:11] op_sel_hi:[0,1]
    v_and_b32_e32 v27, 0xffff0000, v12
    v_pk_mul_f32 v[28:29], v[20:21], v[28:29] op_sel_hi:[0,1]
    v_lshlrev_b32_e32 v26, 16, v12
    v_pk_mul_f32 v[14:15], v[20:21], v[14:15] op_sel_hi:[0,1]
    v_pk_mul_f32 v[10:11], v[10:11], v[22:23]
    v_and_b32_e32 v23, 0xffff0000, v17
    v_lshlrev_b32_e32 v22, 16, v17
    v_pk_mul_f32 v[16:17], v[28:29], v[24:25]
    v_and_b32_e32 v31, 0xffff0000, v13
    v_cvt_pk_bf16_f32 v10, v10, v11
    v_lshlrev_b32_e32 v30, 16, v13
    v_pk_mul_f32 v[12:13], v[20:21], v[22:23] op_sel_hi:[0,1]
    v_pk_mul_f32 v[20:21], v[14:15], v[26:27]
    v_cvt_pk_bf16_f32 v11, v16, v17
    v_lshlrev_b32_e32 v5, 16, v10
    v_and_b32_e32 v15, 0xffff0000, v10
    v_pk_mul_f32 v[16:17], v[12:13], v[30:31]
    v_cvt_pk_bf16_f32 v12, v20, v21
    v_lshlrev_b32_e32 v19, 16, v11
    v_and_b32_e32 v14, 0xffff0000, v11
    v_maximum3_f32 v21, |v5|, 0, |v15|
    v_cvt_pk_bf16_f32 v13, v16, v17
    v_lshlrev_b32_e32 v20, 16, v12
    v_and_b32_e32 v17, 0xffff0000, v12
    v_maximum3_f32 v22, v21, |v19|, |v14|
    v_lshlrev_b32_e32 v21, 16, v13
    v_and_b32_e32 v16, 0xffff0000, v13
    v_maximum3_f32 v22, v22, |v20|, |v17|
    v_maximum3_f32 v22, v22, |v21|, |v16|
    v_maximum_f32_e64_dpp v22, v22, v22 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v23, v22 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_cmpx_gt_i32_e32 0xc8, v2
    s_cbranch_execz .L_18830
    v_maximum3_f32 v2, v22, v23, 0x2edbe6ff
    v_and_b32_e32 v18, 3, v18
    v_add_nc_u64_e32 v[8:9], s[76:77], v[8:9]
    s_add_nc_u64 s[2:3], s[76:77], 0x28000
    v_add_nc_u64_e32 v[6:7], s[2:3], v[6:7]
    v_div_scale_f32 v22, null, 0x43e00000, 0x43e00000, v2
    v_div_scale_f32 v25, vcc_lo, v2, 0x43e00000, v2
    v_rcp_f32_e32 v23, v22
    v_nop
    v_fma_f32 v24, -v22, v23, 1.0
    v_fmac_f32_e32 v23, v24, v23
    v_mul_f32_e32 v24, v25, v23
    v_fma_f32 v26, -v22, v24, v25
    v_fmac_f32_e32 v24, v26, v23
    v_fma_f32 v22, -v22, v24, v25
    v_div_fmas_f32 v22, v22, v23, v24
    v_div_fixup_f32 v2, v22, 0x43e00000, v2
    v_and_b32_e32 v22, 0x7fffff, v2
    v_bfe_u32 v2, v2, 23, 8
    v_cmp_ne_u32_e32 vcc_lo, 0, v22
    v_mov_b16_e32 v22.h, 0
    v_add_co_ci_u32_e64 v2, null, 0, v2, vcc_lo
    v_mov_b16_e32 v22.l, v22.h
    v_cmp_eq_u32_e32 vcc_lo, 0, v18
    v_med3_u32 v2, v2, 1, 0xfe
    v_lshlrev_b32_e32 v23, 23, v2
    v_sub_nc_u32_e32 v24, 0x7f000000, v23
    v_mov_b16_e32 v23.l, v22.h
    v_mov_b16_e32 v23.h, v22.h
    v_mul_f32_e32 v21, v21, v24
    v_mul_f32_e32 v20, v20, v24
    v_pk_mul_f32 v[16:17], v[24:25], v[16:17] op_sel_hi:[0,1]
    v_mul_f32_e32 v19, v19, v24
    v_mul_f32_e32 v5, v5, v24
    v_pk_mul_f32 v[14:15], v[24:25], v[14:15] op_sel_hi:[0,1]
    v_maximumminimum_f32 v21, v21, s61, 0x43e00000
    v_maximumminimum_f32 v20, v20, s61, 0x43e00000
    v_maximumminimum_f32 v16, v16, s61, 0x43e00000
    v_maximumminimum_f32 v17, v17, s61, 0x43e00000
    v_maximumminimum_f32 v19, v19, s61, 0x43e00000
    v_maximumminimum_f32 v5, v5, s61, 0x43e00000
    v_maximumminimum_f32 v15, v15, s61, 0x43e00000
    v_maximumminimum_f32 v14, v14, s61, 0x43e00000
    v_cvt_pk_fp8_f32 v23.l, v20, v17
    v_cvt_pk_fp8_f32 v23.h, v21, v16 op_sel:[0,0,1]
    v_cvt_pk_fp8_f32 v22.l, v5, v15
    v_cvt_pk_fp8_f32 v22.h, v19, v14 op_sel:[0,0,1]
    s_clause 0x1
    global_store_b64 v[8:9], v[10:11], off scope:SCOPE_DEV
    global_store_b64 v[8:9], v[12:13], off offset:8 scope:SCOPE_DEV
    global_store_b64 v[6:7], v[22:23], off scope:SCOPE_DEV
    s_and_b32 exec_lo, exec_lo, vcc_lo
    s_cbranch_execz .L_18830
    v_ashrrev_i32_e32 v4, 5, v4
    s_add_nc_u64 s[2:3], s[76:77], 0x3c000
    v_mad_u32 v3, 0xa0, v3, v4
    global_store_b8 v3, v2, s[2:3] scope:SCOPE_DEV
.L_18830:
    s_or_b32 exec_lo, exec_lo, s0
    s_wait_storecnt 0x0
    s_branch .L_16770
.L_1883c:
    v_mov_b32_e32 v3, s104
.if RANK == 1
    s_load_b64 s[14:15], s[36:37], 0x398 nv
    s_wait_kmcnt 0x0
    s_load_b128 s[24:27], s[36:37], 0x3a8 nv
.endif
.if RANK == 2
    s_wait_kmcnt 0x0
    s_clause 0x1
    s_load_b128 s[24:27], s[36:37], 0x398 nv
    s_load_b64 s[14:15], s[36:37], 0x3b0 nv
.endif
.if RANK == 3
    s_wait_kmcnt 0x0
    s_clause 0x1
    s_load_b128 s[24:27], s[36:37], 0x398 nv
    s_load_b64 s[14:15], s[36:37], 0x3a8 nv
.endif
    v_or_b32_e32 v3, 0x80000000, v3
    v_mov_b32_e32 v5, 0x1800000
.if RANK == 0
    global_store_b32 v5, v3, s[10:11] scope:SCOPE_SYS
.endif
.if RANK == 1
    s_clause 0x1
    global_store_b32 v5, v3, s[14:15] scope:SCOPE_SYS
    global_store_b32 v5, v3, s[10:11] scope:SCOPE_SYS
.endif
    s_wait_kmcnt 0x0
.if RANK == 0
    s_clause 0x1
    s_load_b128 s[24:27], s[36:37], 0x3a0 nv
    s_load_b64 s[10:11], s[36:37], 0x3b0 nv
    s_wait_kmcnt 0x0
    s_clause 0x2
.endif
.if RANK == 1
    s_clause 0x1
.endif
.if RANK == 2 || RANK == 3
    s_clause 0x3
.endif
    global_store_b32 v5, v3, s[24:25] scope:SCOPE_SYS
    global_store_b32 v5, v3, s[26:27] scope:SCOPE_SYS
.if RANK == 0
    global_store_b32 v5, v3, s[10:11] scope:SCOPE_SYS
.endif
.if RANK == 2
    global_store_b32 v5, v3, s[10:11] scope:SCOPE_SYS
    global_store_b32 v5, v3, s[14:15] scope:SCOPE_SYS
.endif
.if RANK == 3
    global_store_b32 v5, v3, s[14:15] scope:SCOPE_SYS
    global_store_b32 v5, v3, s[10:11] scope:SCOPE_SYS
.endif
    s_branch .L_0a2e8
.L_188a4:
    v_mov_b32_e32 v5, s104
    v_or_b32_e32 v5, 0x80000000, v5
    v_mov_b32_e32 v7, 0x1800000
    s_clause 0x3
    global_store_b32 v7, v5, s[24:25] scope:SCOPE_SYS
    global_store_b32 v7, v5, s[26:27] scope:SCOPE_SYS
    global_store_b32 v7, v5, s[28:29] scope:SCOPE_SYS
    global_store_b32 v7, v5, s[30:31] scope:SCOPE_SYS
    s_branch .L_15ec8
.L_188f0:
    s_or_b32 exec_lo, exec_lo, s23
    s_and_b32 s4, s19, s22
    s_and_b32 s4, s4, exec_lo
.L_188fc:
    s_or_b32 exec_lo, exec_lo, s18
    s_and_saveexec_b32 s5, s4
    s_cbranch_execnz .L_19b60
.L_18908:
    s_or_b32 exec_lo, exec_lo, s5
    v_lshl_add_u64 v[26:27], v[4:5], 2, s[70:71]
    v_add_nc_u32_e32 v5, 0x1400, v4
    v_add_nc_u32_e32 v7, 0x2800, v4
    v_add_nc_u32_e32 v4, 0x3c00, v4
    v_lshrrev_b32_e32 v11, 31, v28
    global_load_b32 v17, v[26:27], off
    global_load_b32 v19, v5, s[70:71] scale_offset
    global_load_b32 v21, v7, s[70:71] scale_offset
    global_load_b32 v23, v4, s[70:71] scale_offset
    v_mov_b16_e32 v4.l, v30.l
    v_mov_b16_e32 v9.l, v33.l
    v_mov_b16_e32 v5.l, v31.l
    v_mul_f32_e32 v13, v77, v77
    v_mul_f32_e32 v26, v76, v76
    v_lshlrev_b32_e32 v30, 16, v4
    v_add_nc_u32_e32 v4, v28, v11
    v_lshlrev_b32_e32 v33, 16, v9
    v_lshlrev_b32_e32 v31, 16, v5
    v_permlanex16_b32 v5, v13, s34, 0xfedcba98
    v_permlanex16_b32 v11, v26, s34, 0xfedcba98
    v_and_b32_e32 v9, -2, v4
    v_ashrrev_i32_e32 v4, 1, v4
    v_and_b32_e32 v25, 0x80000001, v66
    v_add_f32_e32 v5, v13, v5
    v_mov_b16_e32 v7.l, v32.l
    v_cmp_ne_u32_e64 s5, v28, v9
    v_add_f32_e32 v9, v26, v11
    v_mul_f32_e32 v27, v75, v75
    v_mul_f32_e32 v15, v78, v78
    v_lshlrev_b32_e32 v32, 16, v7
    s_and_b32 s3, s3, s5
    v_cmp_eq_u32_e64 s5, 1, v25
    v_cndmask_b32_e64 v13, 0, 1, s3
    v_permlanex16_b32 v34, v27, s34, 0xfedcba98
    v_permlanex16_b32 v7, v15, s34, 0xfedcba98
    v_add_f32_dpp v5, v5, v5 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v9, v9, v9 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_sub_nc_u32_e32 v4, v4, v13
    v_add_f32_e32 v11, v27, v34
    v_add_f32_e32 v7, v15, v7
    v_add_f32_dpp v5, v5, v5 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v13, v9, v9 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_and_b32_e32 v26, 0x80000001, v4
    v_add_f32_dpp v11, v11, v11 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v7, v7, v7 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v5, v5, v5 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v4, v13, v13 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_cmp_eq_u32_e64 s3, 1, v26
    v_add_f32_dpp v11, v11, v11 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v7, v7, v7 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_cmp_gt_i32_e64 s4, 5, v3
    v_cmp_eq_u32_e32 vcc_lo, 0, v64
    v_cndmask_b32_e64 v10, v10, v16, s3
    v_cndmask_b32_e64 v16, v20, v24, s3
    v_cndmask_b32_e64 v14, v8, v14, s3
    v_cndmask_b32_e64 v18, v18, v22, s3
    v_cndmask_b32_e64 v6, v6, v12, s3
    v_and_b32_e32 v22, 0xffff0000, v10
    v_lshlrev_b32_e32 v10, 16, v10
    v_and_b32_e32 v24, 0xffff0000, v16
    v_lshlrev_b32_e32 v16, 16, v16
    v_and_b32_e32 v20, 0xffff0000, v14
    v_lshlrev_b32_e32 v14, 16, v14
    v_and_b32_e32 v25, 0xffff0000, v18
    v_lshlrev_b32_e32 v18, 16, v18
    v_cndmask_b32_e64 v10, v10, v22, s5
    v_cndmask_b32_e64 v12, v16, v24, s5
    v_cndmask_b32_e64 v14, v14, v20, s5
    v_add_f32_dpp v9, v7, v7 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_cndmask_b32_e64 v16, v18, v25, s5
    v_cndmask_b32_e64 v20, v31, v10, s2
    v_cndmask_b32_e64 v12, v32, v12, s2
    v_and_b32_e32 v18, 0xffff0000, v6
    v_lshlrev_b32_e32 v6, 16, v6
    v_cndmask_b32_e64 v16, v33, v16, s2
    v_mul_f32_e32 v22, v20, v20
    v_mul_f32_e32 v24, v12, v12
    v_cndmask_b32_e64 v14, v30, v14, s2
    v_cndmask_b32_e64 v6, v6, v18, s5
    v_mul_f32_e32 v25, v16, v16
    v_permlanex16_b32 v18, v22, s34, 0xfedcba98
    v_permlanex16_b32 v27, v24, s34, 0xfedcba98
    v_mul_f32_e32 v10, v14, v14
    v_cvt_pk_bf16_f32 v6, v6, s0
    v_permlanex16_b32 v28, v25, s34, 0xfedcba98
    v_add_f32_e32 v18, v22, v18
    v_add_f32_e32 v22, v24, v27
    v_permlanex16_b32 v26, v10, s34, 0xfedcba98
    v_add_f32_dpp v15, v11, v11 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_e32 v24, v25, v28
    v_add_f32_dpp v18, v18, v18 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v22, v22, v22 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_cndmask_b16 v28.l, v29.l, v6.l, s2
    v_add_f32_e32 v10, v10, v26
    v_add_f32_dpp v24, v24, v24 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v6, v18, v18 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v18, v22, v22 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_lshl_add_u32 v79, v2, 1, 0
    v_add_f32_dpp v10, v10, v10 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v22, v24, v24 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v6, v6, v6 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v11, v5 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v13, v9 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v10, v10, v10 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v7, v4 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v8, v15 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    s_add_nc_u64 s[8:9], s[50:51], 0x108000
    s_and_b32 s3, vcc_lo, s4
    v_add_f32_dpp v10, v10, v10 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    ds_store_b16 v79, v28 offset:10368
    s_wait_loadcnt 0x3
    v_mul_f32_e32 v17, v17, v77
    s_wait_loadcnt 0x2
    v_mul_f32_e32 v19, v19, v78
    s_wait_loadcnt 0x1
    v_mul_f32_e32 v21, v21, v76
    s_wait_loadcnt 0x0
    v_mul_f32_e32 v23, v23, v75
    v_mul_f32_e32 v14, v14, v17
    v_mul_f32_e32 v19, v20, v19
    v_mul_f32_e32 v20, v12, v21
    v_mul_f32_e32 v16, v16, v23
    v_add_f32_dpp v12, v18, v18 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_permlanex16_b32 v18, v14, s34, 0xfedcba98
    v_permlanex16_b32 v21, v19, s34, 0xfedcba98
    v_permlanex16_b32 v23, v20, s34, 0xfedcba98
    v_permlanex16_b32 v24, v16, s34, 0xfedcba98
    v_add_f32_dpp v17, v22, v22 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_e32 v14, v14, v18
    v_add_f32_e32 v18, v19, v21
    v_add_f32_e32 v19, v20, v23
    v_add_f32_e32 v20, v16, v24
    v_mov_b32_dpp v16, v10 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v21, v14, v14 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v18, v18, v18 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v19, v19, v19 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v20, v20, v20 row_ror:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v14, v6 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v21, v21, v21 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v18, v18, v18 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v24, v19, v19 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v20, v20, v20 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v23, v12 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v19, v21, v21 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v22, v18, v18 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v18, v24, v24 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_add_f32_dpp v25, v20, v20 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v26, v17 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v21, v19 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v24, v22 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v20, v18 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    v_mov_b32_dpp v27, v25 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    s_and_saveexec_b32 s2, s3
    s_cbranch_execz .L_18dd4
    s_lshl_b32 s3, s14, 7
    v_add_f32_e32 v26, v17, v26
    v_lshl_add_u32 v28, v3, 4, s3
    v_add_f32_e32 v17, v12, v23
    v_add_f32_e32 v9, v9, v13
    v_add_f32_e32 v13, v10, v16
    v_add_f32_e32 v12, v5, v11
    v_ashrrev_i32_e32 v29, 31, v28
    v_add_f32_e32 v15, v15, v8
    v_add_f32_e32 v8, v19, v21
    v_add_f32_e32 v23, v22, v24
    v_add_f32_e32 v22, v6, v14
    v_lshl_add_u64 v[10:11], v[28:29], 2, s[8:9]
    v_add_f32_e32 v16, v4, v7
    v_add_f32_e32 v14, v18, v20
    v_add_f32_e32 v27, v25, v27
    s_clause 0x5
    global_store_b64 v[10:11], v[12:13], off scope:SCOPE_DEV
    global_store_b64 v[10:11], v[8:9], off offset:8 scope:SCOPE_DEV
    global_store_b64 v[10:11], v[22:23], off offset:16 scope:SCOPE_DEV
    global_store_b64 v[10:11], v[16:17], off offset:24 scope:SCOPE_DEV
    global_store_b64 v[10:11], v[14:15], off offset:32 scope:SCOPE_DEV
    global_store_b64 v[10:11], v[26:27], off offset:40 scope:SCOPE_DEV
.L_18dd4:
    s_or_b32 exec_lo, exec_lo, s2
    s_wait_storecnt 0x0
    s_wait_storecnt_dscnt 0x0
    s_barrier_signal 2
    s_lshl_b64 s[6:7], s[52:53], 12
    s_mov_b32 s3, exec_lo
    s_add_nc_u64 s[10:11], s[50:51], s[6:7]
    s_or_b32 s7, s20, 0x8000000d
    s_add_nc_u64 s[10:11], s[10:11], 0xf2000
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 0, v2
    s_cbranch_execz .L_18e24
    v_mov_b32_e32 v5, s7
    v_mov_b32_e32 v4, v195
    v_mov_b32_e32 v6, s14
    global_store_b64 v6, v[4:5], s[10:11] scale_offset scope:SCOPE_SYS
.L_18e24:
    s_or_b32 exec_lo, exec_lo, s3
    s_wait_kmcnt 0x0
    s_mov_b32 s12, exec_lo
    s_prefetch_inst_pc_rel 0x0, null, 31
    s_prefetch_inst_pc_rel 0x1000, null, 31
    s_prefetch_inst_pc_rel 0x2000, null, 31
    s_prefetch_inst_pc_rel 0x3000, null, 31
    v_cmpx_eq_u32_e32 0, v3
    s_cbranch_execz .L_18ff0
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
    s_cbranch_execz .L_18ff0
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
.L_18f40:
    s_sleep 1
    global_load_b64 v[14:15], v[10:11], off scope:SCOPE_SYS
    global_load_b64 v[16:17], v[4:5], off scope:SCOPE_SYS
    global_load_b64 v[18:19], v[6:7], off scope:SCOPE_SYS
    global_load_b64 v[20:21], v[8:9], off scope:SCOPE_SYS
    global_load_b64 v[22:23], v[12:13], off scope:SCOPE_SYS
    v_cmp_lt_u64_e64 s16, 0x8f0d17e, s[10:11]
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
    s_or_b32 s2, s2, s16
    s_and_b32 s2, exec_lo, s2
    s_or_b32 s13, s2, s13
    s_and_not1_b32 exec_lo, exec_lo, s13
    s_cbranch_execnz .L_18f40
.L_18ff0:
    s_or_b32 exec_lo, exec_lo, s12
    s_wait_storecnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s7, s4
    s_cbranch_execz .L_19b44
    v_lshlrev_b32_e32 v65, 4, v3
    v_lshlrev_b32_e32 v5, 3, v64
    v_cmp_gt_i32_e64 s2, 4, v64
    v_lshl_add_u32 v4, v64, 7, v65
    v_add_lshl_u32 v9, v5, v3, 4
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
    v_permlanex16_b32 v18, v4, s34, 0xfedcba98
    v_permlanex16_b32 v19, v5, s34, 0xfedcba98
    v_pk_add_f32 v[8:9], v[16:17], v[8:9]
    v_pk_add_f32 v[6:7], v[22:23], v[6:7]
    v_permlanex16_b32 v16, v10, s34, 0xfedcba98
    v_permlanex16_b32 v17, v11, s34, 0xfedcba98
    v_pk_add_f32 v[12:13], v[12:13], v[54:55]
    v_pk_add_f32 v[14:15], v[14:15], v[36:37]
    v_pk_add_f32 v[4:5], v[4:5], v[18:19]
    v_permlanex16_b32 v18, v8, s34, 0xfedcba98
    v_permlanex16_b32 v19, v9, s34, 0xfedcba98
    v_permlanex16_b32 v20, v6, s34, 0xfedcba98
    v_permlanex16_b32 v21, v7, s34, 0xfedcba98
    v_pk_add_f32 v[10:11], v[10:11], v[16:17]
    v_permlanex16_b32 v16, v12, s34, 0xfedcba98
    v_permlanex16_b32 v17, v13, s34, 0xfedcba98
    v_permlanex16_b32 v23, v15, s34, 0xfedcba98
    v_permlanex16_b32 v22, v14, s34, 0xfedcba98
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
    s_cbranch_execz .L_19b44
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
.L_19b44:
    s_or_b32 exec_lo, exec_lo, s7
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_add_nc_u32_e32 v5, 0x2880, v79
    s_barrier_wait 1
    s_branch .L_160e4
.L_19b60:
    v_mov_b32_e32 v7, s104
    v_or_b32_e32 v7, 0x80000000, v7
    v_mov_b32_e32 v9, 0x1800000
    s_clause 0x3
    global_store_b32 v9, v7, s[24:25] scope:SCOPE_SYS
    global_store_b32 v9, v7, s[26:27] scope:SCOPE_SYS
    global_store_b32 v9, v7, s[28:29] scope:SCOPE_SYS
    global_store_b32 v9, v7, s[30:31] scope:SCOPE_SYS
    s_branch .L_18908
.L_19bac:
    v_readlane_b32 s0, v255, 0
    s_and_b32 s0, s0, exec_lo
    s_cselect_b32 s0, 1, 0
    s_cmp_lg_u32 s0, 1
    s_cbranch_scc1 .L_1c22c
    v_mov_b32_e32 v1, 0
    v_nop
    v_mov_b32_e32 v82, v0
.if RANK == 0
    s_mov_b32 s16, s69
.endif
.if RANK == 1
    s_mov_b32 s18, s69
.endif
.if RANK == 2
    s_mov_b32 s20, s69
.endif
.if RANK == 3
    s_mov_b32 s22, s69
.endif
    s_clause 0x2
    global_load_b128 v[78:81], v1, s[38:39] offset:88
    global_load_b64 v[4:5], v1, s[38:39] offset:8
    global_load_b128 v[74:77], v1, s[38:39] offset:104
    s_wait_loadcnt 0x1d
    global_load_b128 v[70:73], v1, s[38:39] offset:120
    s_wait_loadcnt 0x1c
    global_load_b128 v[66:69], v1, s[38:39] offset:136
    v_ashrrev_i32_e32 v1, 31, v82
    v_cmp_gt_i32_e32 vcc_lo, 0, v82
    s_mov_b32 s7, 8
    v_mov_b32_e32 v3, v82
.if RANK == 0
    s_mov_b32 s6, s16
.endif
.if RANK == 1
    s_mov_b32 s6, s18
.endif
.if RANK == 2
    s_mov_b32 s6, s20
.endif
.if RANK == 3
    s_mov_b32 s6, s22
.endif
    v_lshrrev_b32_e32 v1, 27, v1
    v_add_nc_u32_e32 v1, v82, v1
    v_and_b32_e32 v2, 0xffffffe0, v1
    v_ashrrev_i32_e32 v6, 5, v1
    v_cmp_ne_u32_e64 s0, v82, v2
    v_sub_nc_u32_e32 v1, v82, v2
    s_and_b32 vcc_lo, vcc_lo, s0
    v_subrev_co_ci_u32_e64 v2, null, 0, v6, vcc_lo
    s_wait_loadcnt 0x4
    v_readfirstlane_b32 s1, v81
    v_readfirstlane_b32 s0, v80
    s_add_nc_u64 s[4:5], s[0:1], 0x28000
.L_19c70:
    v_min_i32_e32 v6, 0x7bb, v3
    v_add_nc_u32_e32 v10, 0x100, v3
    v_cmp_gt_i32_e32 vcc_lo, 0, v3
    s_add_co_i32 s7, s7, -2
    v_mul_hi_i32 v8, 0x66666667, v6
    v_add_nc_u32_e32 v7, 0xfffff880, v6
    v_min_i32_e32 v9, 0x7bb, v10
    v_cmp_gt_i32_e64 s0, 0, v10
    v_mul_hi_i32 v11, 0x66666667, v7
    v_mul_hi_i32 v12, 0x66666667, v9
    v_add_nc_u32_e32 v13, 0xfffff880, v9
    v_lshrrev_b32_e32 v14, 31, v8
    v_ashrrev_i32_e32 v8, 7, v8
    v_cmp_gt_i32_e64 s1, 0, v7
    v_mul_hi_i32 v15, 0x66666667, v13
    v_cmp_gt_i32_e64 s2, 0, v13
    v_add_nc_u32_e32 v8, v8, v14
    v_lshrrev_b32_e32 v14, 31, v11
    v_ashrrev_i32_e32 v11, 2, v11
    v_lshrrev_b32_e32 v16, 31, v12
    v_ashrrev_i32_e32 v12, 7, v12
    v_mul_i32_i24_e32 v17, 0x140, v8
    v_add_nc_u32_e32 v11, v11, v14
    v_lshrrev_b32_e32 v14, 31, v15
    v_add_nc_u32_e32 v12, v12, v16
    v_ashrrev_i32_e32 v15, 2, v15
    v_cmp_ne_u32_e64 s3, v6, v17
    v_sub_nc_u32_e32 v6, v6, v17
    v_mul_lo_u32 v16, v11, 10
    v_mul_i32_i24_e32 v17, 0x140, v12
    v_add_nc_u32_e32 v14, v15, v14
    s_and_b32 vcc_lo, vcc_lo, s3
    v_lshlrev_b32_e32 v6, 4, v6
    v_subrev_co_ci_u32_e64 v15, null, 0, v8, vcc_lo
    v_cmp_ne_u32_e32 vcc_lo, v9, v17
    v_sub_nc_u32_e32 v8, v9, v17
    v_mul_lo_u32 v9, v14, 10
    v_cmp_ne_u32_e64 s3, v7, v16
    v_sub_nc_u32_e32 v7, v7, v16
    s_and_b32 vcc_lo, s0, vcc_lo
    v_mad_u32 v16, 0x1400, v15, v6
    v_subrev_co_ci_u32_e64 v12, null, 0, v12, vcc_lo
    s_and_b32 s0, s1, s3
    v_cmp_ne_u32_e32 vcc_lo, v13, v9
    v_sub_nc_u32_e32 v9, v13, v9
    v_lshlrev_b32_e32 v6, 4, v8
    v_subrev_co_ci_u32_e64 v8, null, 0, v11, s0
    s_and_b32 vcc_lo, s2, vcc_lo
    v_lshlrev_b32_e32 v7, 4, v7
    v_subrev_co_ci_u32_e64 v13, null, 0, v14, vcc_lo
    v_lshlrev_b32_e32 v9, 4, v9
    v_mad_u32 v11, 0x1400, v12, v6
    v_mad_u32 v6, 0xa0, v8, v7
    v_ashrrev_i32_e32 v14, 31, v16
    v_cmp_lt_i32_e32 vcc_lo, 0x77f, v3
    v_mad_u32 v8, 0xa0, v13, v9
    v_lshl_add_u32 v13, v15, 4, v16
    v_cmp_lt_i32_e64 s0, 0x77f, v10
    v_add_nc_u32_e32 v3, 0x200, v3
    v_ashrrev_i32_e32 v15, 31, v11
    v_ashrrev_i32_e32 v7, 31, v6
    v_add_nc_u32_e32 v17, 0x14100, v6
    v_lshl_add_u32 v12, v12, 4, v11
    v_ashrrev_i32_e32 v9, 31, v8
    v_add_nc_u32_e32 v18, 0x14100, v8
    v_add_nc_u64_e32 v[6:7], 0x14000, v[6:7]
    v_cndmask_b32_e32 v10, v13, v17, vcc_lo
    s_cmp_lg_u32 s7, 0
    v_add_nc_u64_e32 v[8:9], 0x14000, v[8:9]
    v_cndmask_b32_e32 v7, v14, v7, vcc_lo
    v_cndmask_b32_e32 v6, v16, v6, vcc_lo
    v_add_nc_u32_e32 v10, 0, v10
    v_cndmask_b32_e64 v9, v15, v9, s0
    v_cndmask_b32_e64 v8, v11, v8, s0
    v_cndmask_b32_e64 v11, v12, v18, s0
    v_add_nc_u64_e32 v[6:7], s[4:5], v[6:7]
    v_add_nc_u64_e32 v[8:9], s[4:5], v[8:9]
    v_add_nc_u32_e32 v11, 0, v11
    global_load_async_to_lds_b128 v10, v[6:7], off
    global_load_async_to_lds_b128 v11, v[8:9], off
    s_cbranch_scc1 .L_19c70
    v_lshrrev_b32_e32 v3, 31, v2
    v_cmp_gt_i32_e32 vcc_lo, 0, v2
    s_wait_loadcnt 0x3
    v_readfirstlane_b32 s1, v5
    v_lshlrev_b32_e32 v80, 4, v1
    v_mul_lo_u32 v24, 0x4400, v2
    v_add_nc_u32_e32 v3, v2, v3
    v_mov_b32_e32 v50, 0
    s_wait_kmcnt 0x0
    v_readlane_b32 s40, v255, 6
    v_add3_u32 v7, 0x14d00, 0, v80
    v_add3_u32 v8, 0x14f00, 0, v80
    v_and_b32_e32 v6, -2, v3
    v_ashrrev_i32_e32 v3, 1, v3
    v_add3_u32 v9, 0x15100, 0, v80
    v_add_nc_u32_e32 v102, v7, v24
    v_add_nc_u32_e32 v103, v8, v24
    v_cmp_ne_u32_e64 s0, v2, v6
    v_sub_nc_u32_e32 v97, v2, v6
    v_ashrrev_i32_e32 v81, 31, v80
    v_add_nc_u32_e32 v104, v9, v24
    v_add3_u32 v11, 0x15580, 0, v80
    s_and_b32 vcc_lo, vcc_lo, s0
    s_lshl_b32 s0, s6, 3
    v_subrev_co_ci_u32_e64 v96, null, 0, v3, vcc_lo
    v_mul_lo_u32 v2, 0xa500, v97
    v_add_nc_u64_e32 v[84:85], 0x200, v[80:81]
    v_add_nc_u64_e32 v[86:87], 0x400, v[80:81]
    v_lshl_add_u32 v83, v96, 1, s0

// ==== tail: seam (2/2) ====
    v_readfirstlane_b32 s0, v4
    v_min_i32_e32 v4, 3, v1
    v_add_nc_u64_e32 v[88:89], 0x600, v[80:81]
    v_add3_u32 v12, 0x15780, 0, v80
    v_mul_hi_i32 v3, 0x81c635bd, v83
    v_or_b32_e32 v5, 1, v83
    v_lshlrev_b32_e32 v4, 4, v4
    v_add3_u32 v13, 0x15980, 0, v80
    v_add3_u32 v99, 0x15300, 0, v24
    v_add3_u32 v98, 0x14b00, v24, v80
    v_mul_hi_i32 v10, 0x81c635bd, v5
    v_add3_u32 v101, 0x15b80, 0, v24
    v_add_nc_u32_e32 v3, v3, v83
    v_add_nc_u32_e32 v105, v11, v24
    v_add_nc_u32_e32 v106, v12, v24
    v_add_nc_u32_e32 v107, v13, v24
    v_add_nc_u32_e32 v108, v99, v4
    v_lshrrev_b32_e32 v14, 31, v3
    v_ashrrev_i32_e32 v3, 10, v3
    v_add_nc_u32_e32 v10, v10, v5
    v_add3_u32 v100, 0x15380, v24, v80
    v_add_nc_u32_e32 v110, v101, v4
    v_add3_u32 v111, 0x15c00, v24, v80
    v_add_nc_u32_e32 v3, v3, v14
    v_lshrrev_b32_e32 v6, 31, v10
    v_ashrrev_i32_e32 v10, 10, v10
    v_add3_u32 v113, 0x16400, 0, v24
    v_add3_u32 v117, 0x16480, v24, v80
    v_mul_i32_i24_e32 v3, 0x7e4, v3
    v_add3_u32 v120, 0x16c80, 0, v24
    v_add_nc_u32_e32 v6, v10, v6
    v_add_nc_u32_e32 v116, v113, v4
    v_add3_u32 v123, 0x16d00, v24, v80
    v_sub_nc_u32_e32 v7, v83, v3
    v_ashrrev_i32_e32 v3, 31, v2
    v_mul_i32_i24_e32 v10, 0x7e4, v6
    v_add_nc_u32_e32 v122, v120, v4
    v_add3_u32 v126, 0x17500, 0, v24
    v_mul_i32_i24_e32 v6, 0x14a00, v7
    v_add_nc_u64_e32 v[2:3], s[0:1], v[2:3]
    v_sub_nc_u32_e32 v8, v5, v10
    v_ashrrev_i32_e32 v5, 31, v4
    v_add_nc_u32_e32 v128, v126, v4
    v_ashrrev_i32_e32 v7, 31, v6
    v_add3_u32 v129, 0x17580, v24, v80
    v_mul_i32_i24_e32 v8, 0x14a00, v8
    v_add_nc_u64_e32 v[92:93], 0x800, v[4:5]
    v_add3_u32 v134, 0x17d80, 0, v24
    v_add_nc_u64_e32 v[90:91], v[2:3], v[6:7]
    v_add_nc_u64_e32 v[6:7], 0x840, v[80:81]
    v_ashrrev_i32_e32 v9, 31, v8
    v_add3_u32 v137, 0x17e00, v24, v80
    v_add_nc_u32_e32 v136, v134, v4
    v_add3_u32 v139, 0x18600, 0, v24
    v_add_nc_u64_e32 v[10:11], v[86:87], v[90:91]
    v_add_nc_u64_e32 v[94:95], v[2:3], v[8:9]
    v_add_nc_u64_e32 v[2:3], v[90:91], v[80:81]
    v_add_nc_u64_e32 v[8:9], v[84:85], v[90:91]
    v_add_nc_u64_e32 v[12:13], v[88:89], v[90:91]
    v_add_nc_u64_e32 v[14:15], v[92:93], v[90:91]
    v_add_nc_u32_e32 v142, v139, v4
    v_add_nc_u64_e32 v[16:17], v[94:95], v[80:81]
    v_add_nc_u64_e32 v[18:19], v[84:85], v[94:95]
    v_add_nc_u64_e32 v[20:21], v[86:87], v[94:95]
    v_add_nc_u64_e32 v[22:23], v[88:89], v[94:95]
    global_load_async_to_lds_b128 v98, v[2:3], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v102, v[8:9], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v103, v[10:11], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v104, v[12:13], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v108, v[14:15], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v100, v[16:17], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v105, v[18:19], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v106, v[20:21], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v107, v[22:23], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[2:3], v[92:93], v[94:95]
    v_add_nc_u64_e32 v[8:9], 0xa40, v[80:81]
    v_add3_u32 v12, 0x15e00, 0, v80
    v_add_nc_u64_e32 v[10:11], v[6:7], v[90:91]
    v_add3_u32 v16, 0x16000, 0, v80
    v_add3_u32 v18, 0x16200, 0, v80
    global_load_async_to_lds_b128 v110, v[2:3], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[2:3], v[8:9], v[90:91]
    v_add_nc_u32_e32 v112, v12, v24
    global_load_async_to_lds_b128 v111, v[10:11], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[10:11], 0xc40, v[80:81]
    v_add_nc_u64_e32 v[12:13], 0x1040, v[4:5]
    global_load_async_to_lds_b128 v112, v[2:3], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[2:3], 0xe40, v[80:81]
    v_add_nc_u32_e32 v114, v16, v24
    v_add_nc_u64_e32 v[14:15], v[10:11], v[90:91]
    v_add_nc_u32_e32 v115, v18, v24
    v_add_nc_u64_e32 v[18:19], v[12:13], v[90:91]
    v_add_nc_u64_e32 v[6:7], v[6:7], v[94:95]
    v_add_nc_u64_e32 v[16:17], v[2:3], v[90:91]
    global_load_async_to_lds_b128 v114, v[14:15], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v115, v[16:17], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v116, v[18:19], off th:TH_LOAD_NT
    v_add3_u32 v14, 0x16680, 0, v80
    v_add_nc_u64_e32 v[8:9], v[8:9], v[94:95]
    v_add3_u32 v15, 0x16880, 0, v80
    global_load_async_to_lds_b128 v117, v[6:7], off th:TH_LOAD_NT
    v_add_nc_u32_e32 v118, v14, v24
    v_add_nc_u64_e32 v[6:7], v[10:11], v[94:95]
    v_add_nc_u32_e32 v119, v15, v24
    v_add_nc_u64_e32 v[2:3], v[2:3], v[94:95]
    v_add3_u32 v14, 0x17100, 0, v80
    global_load_async_to_lds_b128 v118, v[8:9], off th:TH_LOAD_NT
    v_add3_u32 v8, 0x16a80, 0, v80
    global_load_async_to_lds_b128 v119, v[6:7], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[6:7], v[12:13], v[94:95]
    v_add3_u32 v12, 0x16f00, 0, v80
    v_add_nc_u32_e32 v121, v8, v24
    v_add_nc_u64_e32 v[8:9], 0x1080, v[80:81]
    v_add_nc_u32_e32 v125, v14, v24
    v_add_nc_u64_e32 v[14:15], 0x1880, v[4:5]
    v_add_nc_u32_e32 v124, v12, v24
    global_load_async_to_lds_b128 v121, v[2:3], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[2:3], 0x1280, v[80:81]
    global_load_async_to_lds_b128 v122, v[6:7], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[6:7], v[8:9], v[90:91]
    v_add_nc_u64_e32 v[12:13], 0x1480, v[80:81]
    v_add3_u32 v18, 0x17300, 0, v80
    v_add_nc_u64_e32 v[10:11], v[2:3], v[90:91]
    v_add_nc_u64_e32 v[8:9], v[8:9], v[94:95]
    v_add_nc_u64_e32 v[2:3], v[2:3], v[94:95]
    global_load_async_to_lds_b128 v123, v[6:7], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[6:7], 0x1680, v[80:81]
    global_load_async_to_lds_b128 v124, v[10:11], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[10:11], v[12:13], v[90:91]
    v_add_nc_u32_e32 v127, v18, v24
    v_add3_u32 v18, 0x18400, 0, v80
    v_add_nc_u64_e32 v[16:17], v[6:7], v[90:91]
    v_add3_u32 v143, 0x18680, v24, v80
    v_add3_u32 v147, 0x18e80, 0, v24
    global_load_async_to_lds_b128 v125, v[10:11], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[10:11], v[14:15], v[90:91]
    global_load_async_to_lds_b128 v127, v[16:17], off th:TH_LOAD_NT
    v_add3_u32 v16, 0x18200, 0, v80
    v_add_nc_u32_e32 v141, v18, v24
    v_cmp_gt_i32_e64 s0, 0, v1
    global_load_async_to_lds_b128 v128, v[10:11], off th:TH_LOAD_NT
    v_add3_u32 v10, 0x17780, 0, v80
    v_add3_u32 v11, 0x17980, 0, v80
    global_load_async_to_lds_b128 v129, v[8:9], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[8:9], v[12:13], v[94:95]
    v_add_nc_u32_e32 v130, v10, v24
    v_add3_u32 v10, 0x17b80, 0, v80
    v_add_nc_u32_e32 v131, v11, v24
    v_add3_u32 v12, 0x18000, 0, v80
    v_add_nc_u32_e32 v140, v16, v24
    global_load_async_to_lds_b128 v130, v[2:3], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[2:3], v[6:7], v[94:95]
    v_add_nc_u32_e32 v133, v10, v24
    global_load_async_to_lds_b128 v131, v[8:9], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[6:7], 0x18c0, v[80:81]
    v_add_nc_u64_e32 v[8:9], 0x1ac0, v[80:81]
    global_load_async_to_lds_b128 v133, v[2:3], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[2:3], v[14:15], v[94:95]
    v_add_nc_u32_e32 v138, v12, v24
    v_add_nc_u64_e32 v[10:11], v[6:7], v[90:91]
    v_add_nc_u64_e32 v[12:13], 0x20c0, v[4:5]
    v_add3_u32 v5, 0x18880, 0, v80
    v_add_nc_u64_e32 v[6:7], v[6:7], v[94:95]
    global_load_async_to_lds_b128 v136, v[2:3], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[2:3], v[8:9], v[90:91]
    global_load_async_to_lds_b128 v137, v[10:11], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[10:11], 0x1cc0, v[80:81]
    v_add_nc_u64_e32 v[18:19], v[12:13], v[90:91]
    v_add_nc_u64_e32 v[8:9], v[8:9], v[94:95]
    global_load_async_to_lds_b128 v138, v[2:3], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[2:3], 0x1ec0, v[80:81]
    v_add_nc_u64_e32 v[14:15], v[10:11], v[90:91]
    v_add_nc_u32_e32 v144, v5, v24
    v_add3_u32 v5, 0x18a80, 0, v80
    v_add_nc_u32_e32 v148, v147, v4
    v_mul_lo_u32 v109, v97, 20
    v_add_nc_u64_e32 v[16:17], v[2:3], v[90:91]
    global_load_async_to_lds_b128 v140, v[14:15], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v141, v[16:17], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v142, v[18:19], off th:TH_LOAD_NT
    v_ashrrev_i32_e32 v14, 31, v1
    global_load_async_to_lds_b128 v143, v[6:7], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v144, v[8:9], off th:TH_LOAD_NT
    v_lshrrev_b32_e32 v14, 28, v14
    v_add3_u32 v8, 0x18c80, 0, v80
    v_add_nc_u64_e32 v[6:7], v[10:11], v[94:95]
    v_add_nc_u32_e32 v145, v5, v24
    v_add_nc_u64_e32 v[2:3], v[2:3], v[94:95]
    v_add_nc_u32_e32 v5, v1, v14
    v_add_nc_u32_e32 v146, v8, v24
    v_mov_b32_e32 v51, v50
    global_load_async_to_lds_b128 v145, v[6:7], off th:TH_LOAD_NT
    v_and_b32_e32 v6, -16, v5
    global_load_async_to_lds_b128 v146, v[2:3], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[2:3], v[12:13], v[94:95]
    v_ashrrev_i32_e32 v4, 4, v5
    v_cmp_ne_u32_e32 vcc_lo, v1, v6
    v_sub_nc_u32_e32 v132, v1, v6
    v_mul_lo_u32 v5, v1, 48
    v_mov_b32_e32 v52, v50
    global_load_async_to_lds_b128 v148, v[2:3], off th:TH_LOAD_NT
    s_and_b32 vcc_lo, s0, vcc_lo
    s_wait_asynccnt 0x28
    s_wait_storecnt 0x0
    s_wait_loadcnt_dscnt 0x0
    s_barrier_signal 2
    v_subrev_co_ci_u32_e64 v135, null, 0, v4, vcc_lo
    v_mul_lo_u32 v4, 0x1410, v132
    v_add_nc_u32_e32 v149, v98, v5
    s_movk_i32 s0, 0xa0
    v_lshlrev_b32_e32 v2, 4, v135
    v_add_nc_u32_e32 v153, v100, v5
    v_add_nc_u32_e32 v157, v111, v5
    v_add_nc_u32_e32 v161, v117, v5
    v_add_nc_u32_e32 v165, v123, v5
    v_add_nc_u32_e32 v169, v129, v5
    v_add_nc_u32_e32 v173, v137, v5
    v_add_nc_u32_e32 v177, v143, v5
    v_mad_u32 v151, v132, s0, 0x14100
    v_add3_u32 v150, v4, 0, v2
    v_or_b32_e32 v152, 16, v149
    v_or_b32_e32 v154, 32, v149
    v_or_b32_e32 v155, 48, v149
    v_lshlrev_b32_e32 v156, 2, v132
    v_or_b32_e32 v158, 16, v153
    v_or_b32_e32 v159, 32, v153
    v_or_b32_e32 v160, 48, v153
    v_or_b32_e32 v162, 16, v157
    v_or_b32_e32 v163, 32, v157
    v_or_b32_e32 v164, 48, v157
    v_or_b32_e32 v166, 16, v161
    v_or_b32_e32 v167, 32, v161
    v_or_b32_e32 v168, 48, v161
    v_or_b32_e32 v170, 16, v165
    v_or_b32_e32 v171, 32, v165
    v_or_b32_e32 v172, 48, v165
    v_or_b32_e32 v174, 16, v169
    v_or_b32_e32 v175, 32, v169
    v_or_b32_e32 v176, 48, v169
    v_or_b32_e32 v178, 16, v173
    v_or_b32_e32 v179, 32, v173
    v_or_b32_e32 v180, 48, v173
    v_or_b32_e32 v181, 16, v177
    v_or_b32_e32 v182, 32, v177
    v_or_b32_e32 v183, 48, v177
    v_mov_b32_e32 v53, v50
    v_mov_b32_e32 v54, v50
    v_mov_b32_e32 v55, v50
    v_mov_b32_e32 v56, v50
    v_mov_b32_e32 v57, v50
    v_mov_b32_e32 v58, v50
    v_mov_b32_e32 v59, v50
    v_mov_b32_e32 v60, v50
    v_mov_b32_e32 v61, v50
    v_mov_b32_e32 v62, v50
    v_mov_b32_e32 v63, v50
    v_mov_b32_e32 v64, v50
    v_mov_b32_e32 v65, v50
    v_readlane_b32 s41, v255, 7
    v_readlane_b32 s42, v255, 8
    v_readlane_b32 s43, v255, 9
    v_readlane_b32 s44, v255, 10
    v_readlane_b32 s45, v255, 11
    v_readlane_b32 s46, v255, 12
    v_readlane_b32 s47, v255, 13
    s_mov_b32 s1, 0
    s_mov_b32 s2, 0
    s_barrier_wait 1
.L_1a670:
    v_add_nc_u32_e32 v2, s2, v109
    v_add_nc_u32_e32 v34, v99, v156
    s_add_co_i32 s3, s2, 4
    v_add_nc_u32_e32 v186, v101, v156
    s_min_u32 s0, s3, 19
    v_lshl_add_u32 v187, v2, 7, v150
    v_lshl_add_u32 v196, v2, 2, v151
    s_mulk_i32 s0, 0x840
    ds_load_b128 v[2:5], v187
    ds_load_b128 v[6:9], v187 offset:32
    ds_load_b128 v[10:13], v187 offset:64
    ds_load_b128 v[14:17], v187 offset:96
    ds_load_b32 v184, v196
    s_wait_asynccnt 0x1e
    ds_load_b128 v[18:21], v149
    ds_load_b128 v[22:25], v152
    ds_load_b128 v[26:29], v154
    ds_load_b128 v[30:33], v155
    ds_load_b32 v185, v34
    v_add_nc_u64_e32 v[188:189], s[0:1], v[90:91]
    ds_load_b128 v[34:37], v153
    ds_load_b128 v[38:41], v158
    ds_load_b128 v[42:45], v159
    ds_load_b128 v[46:49], v160
    ds_load_b32 v186, v186
    s_wait_dscnt 0x0
    s_wait_dscnt 0x5
    v_wmma_scale_f32_16x16x128_f8f6f4 v[50:57], v[18:33], v[2:17], v[50:57], v185, v184
    v_add_nc_u64_e32 v[190:191], v[188:189], v[80:81]
    v_add_nc_u64_e32 v[192:193], v[84:85], v[188:189]
    v_add_nc_u64_e32 v[194:195], v[86:87], v[188:189]
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[58:65], v[34:49], v[2:17], v[58:65], v186, v184
    v_add_nc_u64_e32 v[18:19], s[0:1], v[94:95]
    v_add_nc_u64_e32 v[20:21], v[88:89], v[188:189]
    v_add_nc_u64_e32 v[22:23], v[92:93], v[188:189]
    v_add_nc_u64_e32 v[24:25], v[18:19], v[80:81]
    global_load_async_to_lds_b128 v98, v[190:191], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v102, v[192:193], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v103, v[194:195], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v104, v[20:21], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v108, v[22:23], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[20:21], v[84:85], v[18:19]
    v_add_nc_u64_e32 v[22:23], v[86:87], v[18:19]
    global_load_async_to_lds_b128 v100, v[24:25], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[24:25], v[88:89], v[18:19]
    v_add_nc_u64_e32 v[18:19], v[92:93], v[18:19]
    global_load_async_to_lds_b128 v105, v[20:21], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v106, v[22:23], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v107, v[24:25], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v110, v[18:19], off th:TH_LOAD_NT
    ds_load_b128 v[2:5], v187 offset:128
    ds_load_b128 v[6:9], v187 offset:160
    ds_load_b128 v[10:13], v187 offset:192
    ds_load_b128 v[14:17], v187 offset:224
    ds_load_b32 v184, v196 offset:4
    s_wait_asynccnt 0x1e
    v_add_nc_u32_e32 v34, v156, v113
    ds_load_b128 v[18:21], v157
    ds_load_b128 v[22:25], v162
    ds_load_b128 v[26:29], v163
    ds_load_b128 v[30:33], v164
    ds_load_b32 v185, v34
    s_min_u32 s0, s2, 14
    v_add_nc_u32_e32 v186, v156, v120
    s_mulk_i32 s0, 0x840
    ds_load_b128 v[34:37], v161
    ds_load_b128 v[38:41], v166
    ds_load_b128 v[42:45], v167
    ds_load_b128 v[46:49], v168
    s_addk_co_i32 s0, 0x2940
    s_wait_dscnt 0x4
    v_wmma_scale_f32_16x16x128_f8f6f4 v[50:57], v[18:33], v[2:17], v[50:57], v185, v184
    ds_load_b32 v186, v186
    s_wait_dscnt 0x0
    v_add_nc_u64_e32 v[188:189], s[0:1], v[90:91]
    v_add_nc_u64_e32 v[190:191], v[188:189], v[80:81]
    v_add_nc_u64_e32 v[192:193], v[84:85], v[188:189]
    v_nop
    v_add_nc_u64_e32 v[18:19], v[86:87], v[188:189]
    v_add_nc_u64_e32 v[20:21], s[0:1], v[94:95]
    v_add_nc_u64_e32 v[22:23], v[88:89], v[188:189]
    v_add_nc_u64_e32 v[24:25], v[92:93], v[188:189]
    global_load_async_to_lds_b128 v111, v[190:191], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v112, v[192:193], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v114, v[18:19], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[18:19], v[20:21], v[80:81]
    global_load_async_to_lds_b128 v115, v[22:23], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v116, v[24:25], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[22:23], v[84:85], v[20:21]
    v_add_nc_u64_e32 v[24:25], v[88:89], v[20:21]
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[58:65], v[34:49], v[2:17], v[58:65], v186, v184
    global_load_async_to_lds_b128 v117, v[18:19], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[18:19], v[86:87], v[20:21]
    v_add_nc_u64_e32 v[20:21], v[92:93], v[20:21]
    global_load_async_to_lds_b128 v118, v[22:23], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v119, v[18:19], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v121, v[24:25], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v122, v[20:21], off th:TH_LOAD_NT
    ds_load_b128 v[2:5], v187 offset:256
    ds_load_b128 v[6:9], v187 offset:288
    ds_load_b128 v[10:13], v187 offset:320
    ds_load_b128 v[14:17], v187 offset:352
    ds_load_b32 v184, v196 offset:8
    s_wait_asynccnt 0x1e
    v_add_nc_u32_e32 v34, v156, v126
    ds_load_b128 v[18:21], v165
    ds_load_b128 v[22:25], v170
    ds_load_b128 v[26:29], v171
    ds_load_b128 v[30:33], v172
    ds_load_b32 v185, v34
    s_min_u32 s0, s2, 13
    v_add_nc_u32_e32 v186, v156, v134
    s_mulk_i32 s0, 0x840
    ds_load_b128 v[34:37], v169
    ds_load_b128 v[38:41], v174
    ds_load_b128 v[42:45], v175
    ds_load_b128 v[46:49], v176
    s_addk_co_i32 s0, 0x3180
    s_wait_dscnt 0x4
    v_wmma_scale_f32_16x16x128_f8f6f4 v[50:57], v[18:33], v[2:17], v[50:57], v185, v184
    ds_load_b32 v186, v186
    s_wait_dscnt 0x0
    v_add_nc_u64_e32 v[188:189], s[0:1], v[90:91]
    v_add_nc_u64_e32 v[190:191], v[188:189], v[80:81]
    v_add_nc_u64_e32 v[192:193], v[84:85], v[188:189]
    v_nop
    v_add_nc_u64_e32 v[18:19], v[86:87], v[188:189]
    v_add_nc_u64_e32 v[20:21], s[0:1], v[94:95]
    v_add_nc_u64_e32 v[22:23], v[88:89], v[188:189]
    v_add_nc_u64_e32 v[24:25], v[92:93], v[188:189]
    global_load_async_to_lds_b128 v123, v[190:191], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v124, v[192:193], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v125, v[18:19], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[18:19], v[20:21], v[80:81]
    global_load_async_to_lds_b128 v127, v[22:23], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v128, v[24:25], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[22:23], v[84:85], v[20:21]
    v_add_nc_u64_e32 v[24:25], v[88:89], v[20:21]
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[58:65], v[34:49], v[2:17], v[58:65], v186, v184
    global_load_async_to_lds_b128 v129, v[18:19], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[18:19], v[86:87], v[20:21]
    v_add_nc_u64_e32 v[20:21], v[92:93], v[20:21]
    global_load_async_to_lds_b128 v130, v[22:23], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v131, v[18:19], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v133, v[24:25], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v136, v[20:21], off th:TH_LOAD_NT
    ds_load_b128 v[2:5], v187 offset:384
    ds_load_b128 v[6:9], v187 offset:416
    ds_load_b128 v[10:13], v187 offset:448
    ds_load_b128 v[14:17], v187 offset:480
    ds_load_b32 v184, v196 offset:12
    s_wait_asynccnt 0x1e
    v_add_nc_u32_e32 v34, v156, v139
    ds_load_b128 v[18:21], v173
    ds_load_b128 v[22:25], v178
    ds_load_b128 v[26:29], v179
    ds_load_b128 v[30:33], v180
    ds_load_b32 v185, v34
    s_min_u32 s0, s2, 12
    v_add_nc_u32_e32 v186, v156, v147
    s_mulk_i32 s0, 0x840
    ds_load_b128 v[34:37], v177
    ds_load_b128 v[38:41], v181
    ds_load_b128 v[42:45], v182
    ds_load_b128 v[46:49], v183
    s_addk_co_i32 s0, 0x39c0
    s_wait_dscnt 0x4
    v_wmma_scale_f32_16x16x128_f8f6f4 v[50:57], v[18:33], v[2:17], v[50:57], v185, v184
    ds_load_b32 v186, v186
    s_wait_dscnt 0x0
    v_add_nc_u64_e32 v[188:189], s[0:1], v[90:91]
    v_add_nc_u64_e32 v[190:191], v[188:189], v[80:81]
    v_add_nc_u64_e32 v[192:193], v[84:85], v[188:189]
    v_nop
    v_add_nc_u64_e32 v[18:19], v[86:87], v[188:189]
    v_add_nc_u64_e32 v[20:21], s[0:1], v[94:95]
    v_add_nc_u64_e32 v[22:23], v[88:89], v[188:189]
    v_add_nc_u64_e32 v[24:25], v[92:93], v[188:189]
    global_load_async_to_lds_b128 v137, v[190:191], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v138, v[192:193], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v140, v[18:19], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[18:19], v[20:21], v[80:81]
    global_load_async_to_lds_b128 v141, v[22:23], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v142, v[24:25], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[22:23], v[84:85], v[20:21]
    v_add_nc_u64_e32 v[24:25], v[88:89], v[20:21]
    s_wait_dscnt 0x0
    v_wmma_scale_f32_16x16x128_f8f6f4 v[58:65], v[34:49], v[2:17], v[58:65], v186, v184
    global_load_async_to_lds_b128 v143, v[18:19], off th:TH_LOAD_NT
    v_add_nc_u64_e32 v[18:19], v[86:87], v[20:21]
    v_add_nc_u64_e32 v[20:21], v[92:93], v[20:21]
    global_load_async_to_lds_b128 v144, v[22:23], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v145, v[18:19], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v146, v[24:25], off th:TH_LOAD_NT
    global_load_async_to_lds_b128 v148, v[20:21], off th:TH_LOAD_NT
    s_cmp_lt_u32 s2, 16
    s_mov_b32 s2, s3
    s_cbranch_scc1 .L_1a670
    s_wait_asynccnt 0x0
    s_barrier_signal 2
    v_lshl_add_u32 v2, v96, 12, 0
    v_lshlrev_b32_e32 v3, 5, v1
    v_lshlrev_b32_e32 v4, 10, v97
    v_readfirstlane_b32 s3, v79
    v_readfirstlane_b32 s2, v78
    v_readfirstlane_b32 s5, v75
    v_add_nc_u32_e32 v1, v2, v3
    v_add3_u32 v2, v3, v4, v2
    v_readfirstlane_b32 s4, v74
    v_readfirstlane_b32 s7, v77
    v_readfirstlane_b32 s6, v76
    v_add_nc_u32_e32 v5, v1, v4
    v_readfirstlane_b32 s29, v71
    v_readfirstlane_b32 s28, v70
    v_readfirstlane_b32 s11, v73
    s_barrier_wait 1
    ds_store_b128 v5, v[54:57] offset:16
    ds_store_b128 v5, v[50:53]
    ds_store_b128 v2, v[62:65] offset:2064
    ds_store_b128 v2, v[58:61] offset:2048
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_readfirstlane_b32 s10, v72
    v_add_nc_u32_e32 v2, v83, v97
    v_readfirstlane_b32 s9, v67
    v_readfirstlane_b32 s8, v66
    v_readfirstlane_b32 s13, v69
    v_readfirstlane_b32 s12, v68
    s_mov_b32 s0, exec_lo
    s_barrier_wait 1
    v_cmpx_gt_i32_e32 0x7e4, v2
    s_cbranch_execz .L_1ad68
    v_lshl_add_u32 v1, v97, 11, v1
    v_lshlrev_b32_e32 v3, 3, v135
    v_mul_lo_u32 v20, 0x7e40, v132
    ds_load_b128 v[4:7], v1
    ds_load_b128 v[8:11], v1 offset:16
    ds_load_b128 v[12:15], v1 offset:1040
    ds_load_b128 v[16:19], v1 offset:1024
    v_lshl_add_u32 v2, v2, 4, v3
    v_ashrrev_i32_e32 v21, 31, v20
    v_ashrrev_i32_e32 v3, 31, v2
    v_add_nc_u64_e32 v[2:3], v[2:3], v[20:21]
    v_lshl_add_u64 v[2:3], v[2:3], 2, s[4:5]
    s_wait_dscnt 0x1
    v_pk_add_f32 v[10:11], v[10:11], v[14:15]
    s_wait_dscnt 0x0
    v_pk_add_f32 v[6:7], v[6:7], v[18:19]
    v_pk_add_f32 v[4:5], v[4:5], v[16:17]
    v_pk_add_f32 v[8:9], v[8:9], v[12:13]
    s_clause 0x1
    global_store_b128 v[2:3], v[4:7], off
    global_store_b128 v[2:3], v[8:11], off offset:16
.L_1ad68:
    s_or_b32 exec_lo, exec_lo, s0
    s_wait_storecnt 0x0
    s_wait_storecnt 0x0
    s_barrier_signal 2
    s_mov_b32 s0, exec_lo
    s_barrier_wait 1
    v_cmpx_eq_u32_e32 0, v82
    s_cbranch_execz .L_1ad98
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
.L_1ad98:
    s_or_b32 exec_lo, exec_lo, s0
    s_barrier_signal 2
    v_mov_b32_e32 v2, 0
    v_mov_b32_e32 v4, v2
    v_mov_b32_e32 v5, v2
    s_barrier_wait 1
    s_clause 0x1
    global_load_b128 v[6:9], v2, s[38:39] offset:152
    global_load_b128 v[10:13], v2, s[38:39] offset:176
    v_ashrrev_i32_e32 v67, 31, v82
    v_cmp_gt_i32_e32 vcc_lo, 0, v82
    v_cmp_lt_i32_e64 s1, 7, v82
    v_lshrrev_b32_e32 v1, 27, v67
    v_add_nc_u32_e32 v1, v82, v1
    v_and_b32_e32 v3, 0xffffffe0, v1
    v_ashrrev_i32_e32 v1, 5, v1
    v_cmp_ne_u32_e64 s0, v82, v3
    v_sub_nc_u32_e32 v68, v82, v3
    v_mov_b32_e32 v3, v2
    s_and_b32 s0, vcc_lo, s0
    v_subrev_co_ci_u32_e64 v66, null, 0, v1, s0
    v_lshlrev_b32_e32 v1, 4, v68
    v_cmp_gt_i32_e64 s0, 8, v82
    v_mad_u32 v1, 0x210, v66, v1
    v_add_nc_u32_e32 v1, 0, v1
    ds_store_b128 v1, v[2:5] offset:4224
    s_wait_loadcnt 0x1
    v_readfirstlane_b32 s31, v7
    v_readfirstlane_b32 s30, v6
    v_readfirstlane_b32 s15, v9
    v_readfirstlane_b32 s14, v8
    s_wait_loadcnt 0x0
    v_readfirstlane_b32 s25, v11
    v_readfirstlane_b32 s24, v10
    v_readfirstlane_b32 s27, v13
    v_readfirstlane_b32 s26, v12
.if RANK == 0
    s_and_saveexec_b32 s17, s1
    s_xor_b32 s1, exec_lo, s17
.endif
.if RANK == 1 || RANK == 2 || RANK == 3
    s_and_saveexec_b32 s16, s1
    s_xor_b32 s1, exec_lo, s16
.endif
    v_mov_b32_e32 v83, v2
    v_lshl_add_u32 v108, v82, 2, 0x2100
    s_and_not1_saveexec_b32 s1, s1
    s_cbranch_execz .L_1aea4
    global_load_b32 v2, v82, s[2:3] scale_offset
    v_lshl_add_u32 v3, v82, 2, 0
    v_mov_b32_e32 v83, v67
    v_add_nc_u32_e32 v108, 0x2100, v3
    s_wait_loadcnt 0x0
    ds_store_b32 v3, v2 offset:8448
.L_1aea4:
    s_or_b32 exec_lo, exec_lo, s1
    v_mov_b32_e32 v109, 0
    v_bfe_i32 v2, v68, 0, 8
.if RANK == 0
    v_lshl_add_u32 v80, s16, 3, v66
.endif
.if RANK == 1
    v_lshl_add_u32 v80, s18, 3, v66
.endif
.if RANK == 2
    v_lshl_add_u32 v80, s20, 3, v66
.endif
.if RANK == 3
    v_lshl_add_u32 v80, s22, 3, v66
.endif
    v_cmp_gt_i32_e64 s1, 0, v68
    v_lshrrev_b32_e32 v67, 29, v67
    s_clause 0x7
    global_load_b32 v89, v109, s[30:31] offset:12
    global_load_b32 v91, v109, s[30:31] offset:204
    global_load_b32 v93, v109, s[30:31] offset:396
.if RANK == 0
    global_load_b32 v94, v109, s[30:31] offset:588
    global_load_b32 v95, v109, s[30:31] offset:780
    global_load_b32 v96, v109, s[30:31] offset:972
    global_load_b32 v97, v109, s[30:31] offset:1164
    global_load_b32 v98, v109, s[30:31] offset:1356
.endif
.if RANK == 1 || RANK == 2 || RANK == 3
    global_load_b32 v95, v109, s[30:31] offset:588
    global_load_b32 v96, v109, s[30:31] offset:780
    global_load_b32 v97, v109, s[30:31] offset:972
    global_load_b32 v98, v109, s[30:31] offset:1164
    global_load_b32 v99, v109, s[30:31] offset:1356
.endif
    v_lshrrev_b16 v2.l, 11, v2.l
    v_min_i32_e32 v5, 0x7e3, v80
    v_lshlrev_b32_e32 v84, 2, v66
    v_lshl_add_u32 v112, v66, 2, v66
    v_add_nc_u32_e32 v66, v82, v67
    v_and_b16 v2.l, v2.l, 15
.if RANK == 0
    v_lshl_add_u32 v103, v82, 5, 0
.endif
.if RANK == 1 || RANK == 2 || RANK == 3
    v_lshl_add_u32 v152, v82, 5, 0
.endif
    v_add_nc_u32_e32 v115, 0, v84
.if RANK == 0
    v_lshlrev_b32_e32 v101, 3, v82
.endif
.if RANK == 1 || RANK == 2 || RANK == 3
    v_lshlrev_b32_e32 v103, 3, v82
.endif
    v_and_b32_e32 v67, -8, v66
    v_add_nc_u16 v3.l, v68.l, v2.l
    v_ashrrev_i32_e32 v85, 3, v66
    v_mov_b64_e32 v[78:79], 0x8000000000000000
    v_lshl_add_u32 v111, v82, 2, v82
    v_cmp_ne_u32_e64 s3, v82, v67
    v_bfe_i32 v2, v3, 0, 8
    v_sub_nc_u32_e32 v86, v82, v67
    v_mov_b32_e32 v113, 0x1800000
.if RANK == 0
    v_add_nc_u32_e32 v114, 0x4000, v103
.endif
.if RANK == 1 || RANK == 2 || RANK == 3
    v_add_nc_u32_e32 v114, 0x4000, v152
.endif
    s_and_b32 s3, vcc_lo, s3
    v_ashrrev_i16 v2.l, 4, v2.l
    v_cndmask_b32_e64 v67, 0, 1, s3
    v_ashrrev_i32_e32 v87, 31, v86
.if RANK == 0
    s_add_nc_u64 s[20:21], s[42:43], s[64:65]
    s_add_nc_u64 s[22:23], s[44:45], s[64:65]
.endif
.if RANK == 1
    s_add_nc_u64 s[20:21], s[40:41], s[64:65]
    s_add_nc_u64 s[22:23], s[44:45], s[64:65]
.endif
.if RANK == 2
    s_add_nc_u64 s[18:19], s[40:41], s[64:65]
    s_add_nc_u64 s[22:23], s[42:43], s[64:65]
.endif
.if RANK == 3
    s_add_nc_u64 s[18:19], s[40:41], s[64:65]
    s_add_nc_u64 s[20:21], s[42:43], s[64:65]
.endif
    v_bfe_i32 v4, v2, 0, 16
    v_and_b16 v2.l, v3.l, -16
    v_sub_nc_u32_e32 v116, v85, v67
.if RANK == 0
    s_mov_b32 s17, 0
    s_add_nc_u64 s[20:21], s[20:21], 0xb20000
.endif
.if RANK == 1
    s_mov_b32 s19, 0
    s_add_nc_u64 s[20:21], s[20:21], 0xb20000
.endif
.if RANK == 2
    s_mov_b32 s21, 0
    s_add_nc_u64 s[18:19], s[18:19], 0xb20000
.endif
.if RANK == 3
    s_mov_b32 s23, 0
    s_add_nc_u64 s[18:19], s[18:19], 0xb20000
.endif
    v_lshlrev_b32_e32 v3, 4, v4
    v_sub_nc_u16 v81.l, v68.l, v2.l
.if RANK == 0
    v_cmp_ne_u32_e64 s3, 0, v116
    s_add_nc_u64 s[22:23], s[22:23], 0xb20000
.endif
.if RANK == 1
    v_cmp_ne_u32_e64 s3, 1, v116
    s_add_nc_u64 s[22:23], s[22:23], 0xb20000
.endif
.if RANK == 2
    v_cmp_ne_u32_e64 s3, 2, v116
    s_add_nc_u64 s[22:23], s[22:23], 0xb20000
.endif
.if RANK == 3
    v_cmp_ne_u32_e64 s3, 3, v116
    s_add_nc_u64 s[20:21], s[20:21], 0xb20000
.endif
    s_mov_b32 s38, 0xbf317218
    v_cmp_ne_u32_e64 s2, v68, v3
    v_lshlrev_b32_e32 v3, 4, v5
    v_bfe_i32 v88, v81, 0, 8
    v_lshlrev_b32_e32 v68, 3, v68
    v_bfe_i32 v66, v81, 0, 8
    s_and_b32 s1, s1, s2
    v_cmp_eq_u32_e64 s2, 0, v82
    v_subrev_co_ci_u32_e64 v90, null, 0, v4, s1
    v_add_nc_u32_e32 v2, v3, v88
    v_min_i32_e32 v92, 7, v88
    v_ashrrev_i32_e32 v69, 31, v68
    v_lshl_add_u32 v74, v90, 3, v3
    v_lshlrev_b32_e32 v4, 4, v90
    v_ashrrev_i32_e32 v3, 31, v2
    v_mul_i32_i24_e32 v110, 5, v92
    v_mul_i32_i24_e32 v6, 6, v92
    v_ashrrev_i32_e32 v75, 31, v74
    v_ashrrev_i32_e32 v5, 31, v4
    v_lshlrev_b64_e32 v[2:3], 9, v[2:3]
    v_cmp_gt_i16_e32 vcc_lo, 8, v66.l
    v_ashrrev_i32_e32 v7, 31, v6
    v_mad_nc_i64_i32 v[8:9], 0x7e40, v110, v[74:75]
    v_lshl_add_u64 v[4:5], v[4:5], 1, s[28:29]
    v_lshlrev_b64_e32 v[68:69], 1, v[68:69]
    v_lshlrev_b32_e32 v66, 3, v92
    v_lshlrev_b64_e32 v[6:7], 5, v[6:7]
    v_mad_i32_i24 v67, 0x210, v88, 0
    v_add_nc_u64_e32 v[58:59], v[4:5], v[2:3]
    v_cmp_gt_i32_e64 s1, 32, v82
    v_lshl_add_u64 v[60:61], v[8:9], 2, s[4:5]
.if RANK == 0
    s_add_nc_u64 s[4:5], s[40:41], s[64:65]
.endif
.if RANK == 1
    s_add_nc_u64 s[4:5], s[42:43], s[64:65]
.endif
.if RANK == 2
    s_add_nc_u64 s[4:5], s[44:45], s[64:65]
.endif
.if RANK == 3
    s_add_nc_u64 s[4:5], s[46:47], s[64:65]
.endif
    v_add_nc_u64_e32 v[2:3], s[30:31], v[6:7]
.if RANK == 0
    s_add_nc_u64 s[18:19], s[4:5], 0xb20000
.endif
.if RANK == 1 || RANK == 2 || RANK == 3
    s_add_nc_u64 s[16:17], s[4:5], 0xb20000
.endif
    v_add_nc_u64_e32 v[10:11], 64, v[58:59]
    v_add_nc_u64_e32 v[22:23], 0x80, v[58:59]
    v_add_nc_u64_e32 v[26:27], 0xc0, v[58:59]
    v_add_nc_u64_e32 v[38:39], 0x100, v[58:59]
    v_add_nc_u64_e32 v[42:43], 0x140, v[58:59]
    v_add_nc_u64_e32 v[54:55], 0x180, v[58:59]
    v_add_nc_u64_e32 v[62:63], 0x1c0, v[58:59]
    v_cmp_gt_i32_e64 s4, 0x7e4, v80
    v_add_nc_u64_e32 v[80:81], s[6:7], v[68:69]
    v_add_nc_u64_e32 v[84:85], s[8:9], v[68:69]
    v_mul_lo_u32 v68, 0x9e3779b1, v74
    v_add_nc_u32_e32 v117, 0, v66
    s_and_b32 s33, vcc_lo, s4
    v_lshlrev_b32_e32 v66, 5, v90
.if RANK == 0
    v_lshl_add_u64 v[86:87], v[86:87], 4, s[18:19]
    v_xor_b32_e32 v88, -4, v74
    v_xor_b32_e32 v90, -3, v74
    v_xor_b32_e32 v92, -2, v74
.endif
.if RANK == 1
    v_lshl_add_u64 v[86:87], v[86:87], 4, s[16:17]
    v_sub_nc_u32_e32 v88, 0xffff81bc, v74
    v_sub_nc_u32_e32 v90, 0xffff81bd, v74
    v_sub_nc_u32_e32 v92, 0xffff81be, v74
.endif
.if RANK == 2
    v_lshl_add_u64 v[86:87], v[86:87], 4, s[16:17]
    v_sub_nc_u32_e32 v88, 0xffff037c, v74
    v_sub_nc_u32_e32 v90, 0xffff037d, v74
    v_sub_nc_u32_e32 v92, 0xffff037e, v74
.endif
.if RANK == 3
    v_lshl_add_u64 v[86:87], v[86:87], 4, s[16:17]
    v_sub_nc_u32_e32 v88, 0xfffe853c, v74
    v_sub_nc_u32_e32 v90, 0xfffe853d, v74
    v_sub_nc_u32_e32 v92, 0xfffe853e, v74
.endif
    v_add_nc_u32_e32 v118, v66, v67
.if RANK == 0
    v_add_nc_u32_e32 v66, 0x9e3779b1, v68
    v_add_nc_u32_e32 v67, 0x3c6ef362, v68
    v_xor_b32_e32 v100, -6, v74
    v_xor_b32_e32 v102, -5, v74
    s_add_nc_u64 s[30:31], s[46:47], s[64:65]
.endif
.if RANK == 1
    v_add_nc_u32_e32 v66, 0xdbc38a40, v68
    v_add_nc_u32_e32 v67, 0x79fb03f1, v68
    v_sub_nc_u32_e32 v94, 0xffff81bf, v74
    v_sub_nc_u32_e32 v100, 0xffff81ba, v74
    v_sub_nc_u32_e32 v102, 0xffff81bb, v74
    s_add_nc_u64 s[30:31], s[46:47], s[64:65]
.endif
.if RANK == 2
    v_add_nc_u32_e32 v66, 0xb7871480, v68
    v_add_nc_u32_e32 v67, 0x55be8e31, v68
    v_sub_nc_u32_e32 v94, 0xffff037f, v74
    v_sub_nc_u32_e32 v100, 0xffff037a, v74
    v_sub_nc_u32_e32 v102, 0xffff037b, v74
    s_add_nc_u64 s[30:31], s[46:47], s[64:65]
.endif
.if RANK == 3
    v_add_nc_u32_e32 v66, 0x934a9ec0, v68
    v_add_nc_u32_e32 v67, 0x31821871, v68
    v_sub_nc_u32_e32 v94, 0xfffe853f, v74
    v_sub_nc_u32_e32 v100, 0xfffe853a, v74
    v_sub_nc_u32_e32 v102, 0xfffe853b, v74
    s_add_nc_u64 s[30:31], s[44:45], s[64:65]
.endif
    s_add_nc_u64 s[28:29], s[62:63], 0x56c0
    s_add_nc_u64 s[30:31], s[30:31], 0xb20000
    s_mov_b32 s39, 0
    s_wait_loadcnt 0x7
    v_cmp_eq_u32_e32 vcc_lo, 0, v89
    v_cndmask_b32_e64 v69, 0, 1, vcc_lo
    s_wait_loadcnt 0x6
    v_cmp_eq_u32_e32 vcc_lo, 0, v91
    v_cndmask_b32_e64 v89, 0, 1, vcc_lo
    s_wait_loadcnt 0x4
.if RANK == 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v94
    v_not_b32_e32 v94, v74
.endif
.if RANK == 1
    v_cmp_eq_u32_e32 vcc_lo, 0, v95
    v_add_nc_u32_e32 v95, 0x91106466, v68
.endif
.if RANK == 2
    v_cmp_eq_u32_e32 vcc_lo, 0, v95
    v_add_nc_u32_e32 v95, 0x6cd3eea6, v68
.endif
.if RANK == 3
    v_cmp_eq_u32_e32 vcc_lo, 0, v95
    v_add_nc_u32_e32 v95, 0x489778e6, v68
.endif
    s_wait_loadcnt_dscnt 0x0
    s_barrier_signal 2
    v_cndmask_b32_e64 v91, 0, 1, vcc_lo
    v_cmp_eq_u32_e32 vcc_lo, 0, v93
.if RANK == 0
    v_add_nc_u32_e32 v93, 0xb54cda26, v68
.endif
.if RANK == 1
    v_add_nc_u32_e32 v93, 0xf2d8eab5, v68
.endif
.if RANK == 2
    v_add_nc_u32_e32 v93, 0xce9c74f5, v68
.endif
.if RANK == 3
    v_add_nc_u32_e32 v93, 0xaa5fff35, v68
.endif
    v_add_co_ci_u32_e64 v69, null, v89, v69, vcc_lo
.if RANK == 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v96
    v_xor_b32_e32 v96, -8, v74
.endif
.if RANK == 1 || RANK == 2 || RANK == 3
    v_cmp_eq_u32_e32 vcc_lo, 0, v97
.endif
    v_cndmask_b32_e64 v89, 0, 1, vcc_lo
    s_barrier_wait 1
    s_clause 0x7
    global_load_b128 v[70:73], v[60:61], off
    global_load_b128 v[104:107], v[60:61], off offset:16
    global_load_b128 v[120:123], v[60:61], off offset:129280
    global_load_b128 v[124:127], v[60:61], off offset:129296
    global_load_b128 v[128:131], v[60:61], off offset:258560
    global_load_b128 v[132:135], v[60:61], off offset:258576
    global_load_b128 v[136:139], v[60:61], off offset:387840
    global_load_b128 v[140:143], v[60:61], off offset:387856
    s_clause 0x1
    global_load_b64 v[76:77], v[2:3], off offset:12
.if RANK == 0
    global_load_b32 v99, v[2:3], off offset:28
.endif
.if RANK == 1 || RANK == 2 || RANK == 3
    global_load_b32 v101, v[2:3], off offset:28
.endif
    s_clause 0x1
    global_load_b128 v[6:9], v[58:59], off offset:16

// ==== tail: head: logits ====
    global_load_b128 v[2:5], v[58:59], off
    s_clause 0x3
    global_load_b128 v[14:17], v[10:11], off offset:16
    global_load_b128 v[10:13], v[58:59], off offset:64
    global_load_b128 v[18:21], v[58:59], off offset:128
    global_load_b128 v[22:25], v[22:23], off offset:16
    s_clause 0x3
    global_load_b128 v[30:33], v[26:27], off offset:16
    global_load_b128 v[26:29], v[58:59], off offset:192
    global_load_b128 v[34:37], v[58:59], off offset:256
    global_load_b128 v[38:41], v[38:39], off offset:16
    s_clause 0x3
    global_load_b128 v[46:49], v[42:43], off offset:16
    global_load_b128 v[42:45], v[58:59], off offset:320
    global_load_b128 v[50:53], v[58:59], off offset:384
    global_load_b128 v[54:57], v[54:55], off offset:16
    s_clause 0x1
    global_load_b128 v[144:147], v[60:61], off offset:517120
    global_load_b128 v[148:151], v[60:61], off offset:517136
    s_clause 0x1
    global_load_b128 v[58:61], v[58:59], off offset:448
    global_load_b128 v[62:65], v[62:63], off offset:16
.if RANK == 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v95
    v_add_nc_u32_e32 v95, 0x538453d7, v68
.endif
.if RANK == 1
    v_cmp_eq_u32_e32 vcc_lo, 0, v96
    v_sub_nc_u32_e32 v96, 0xffff81b8, v74
.endif
.if RANK == 2
    v_cmp_eq_u32_e32 vcc_lo, 0, v96
    v_sub_nc_u32_e32 v96, 0xffff0378, v74
.endif
.if RANK == 3
    v_cmp_eq_u32_e32 vcc_lo, 0, v96
    v_sub_nc_u32_e32 v96, 0xfffe8538, v74
.endif
    s_wait_loadcnt 0x1a
.if RANK == 0
    ds_store_b128 v103, v[104:107] offset:16400
    ds_store_b128 v103, v[70:73] offset:16384
.endif
.if RANK == 1 || RANK == 2 || RANK == 3
    ds_store_b128 v152, v[104:107] offset:16400
    ds_store_b128 v152, v[70:73] offset:16384
.endif
    s_wait_loadcnt 0x18
.if RANK == 0
    ds_store_b128 v103, v[124:127] offset:24592
    ds_store_b128 v103, v[120:123] offset:24576
.endif
.if RANK == 1 || RANK == 2 || RANK == 3
    ds_store_b128 v152, v[124:127] offset:24592
    ds_store_b128 v152, v[120:123] offset:24576
.endif
    s_wait_loadcnt 0x16
.if RANK == 0
    ds_store_b128 v103, v[132:135] offset:32784
    ds_store_b128 v103, v[128:131] offset:32768
.endif
.if RANK == 1 || RANK == 2 || RANK == 3
    ds_store_b128 v152, v[132:135] offset:32784
    ds_store_b128 v152, v[128:131] offset:32768
.endif
    s_wait_loadcnt 0x14
.if RANK == 0
    ds_store_b128 v103, v[140:143] offset:40976
    ds_store_b128 v103, v[136:139] offset:40960
.endif
.if RANK == 1 || RANK == 2 || RANK == 3
    ds_store_b128 v152, v[140:143] offset:40976
    ds_store_b128 v152, v[136:139] offset:40960
.endif
    v_add_co_ci_u32_e64 v69, null, v69, v91, vcc_lo
.if RANK == 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v98
.endif
.if RANK == 1 || RANK == 2 || RANK == 3
    v_cmp_eq_u32_e32 vcc_lo, 0, v99
.endif
    s_wait_loadcnt 0x12
.if RANK == 0
    v_xor_b32_e32 v70, 0x68e31da4, v99
    v_xor_b32_e32 v98, -7, v74
.endif
.if RANK == 1 || RANK == 2 || RANK == 3
    v_xor_b32_e32 v70, 0x68e31da4, v101
.endif
    v_cmp_eq_u32_e64 s5, 0, v76
    v_mov_b32_e32 v76, v77
.if RANK == 1 || RANK == 2 || RANK == 3
    v_mov_b32_e32 v104, v77
.endif
    v_cndmask_b32_e64 v91, 0, 1, vcc_lo
.if RANK == 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v97
    v_mov_b32_e32 v104, v77
.endif
.if RANK == 1
    v_cmp_eq_u32_e32 vcc_lo, 0, v98
    v_sub_nc_u32_e32 v98, 0xffff81b9, v74
.endif
.if RANK == 2
    v_cmp_eq_u32_e32 vcc_lo, 0, v98
    v_sub_nc_u32_e32 v98, 0xffff0379, v74
.endif
.if RANK == 3
    v_cmp_eq_u32_e32 vcc_lo, 0, v98
    v_sub_nc_u32_e32 v98, 0xfffe8539, v74
.endif
    v_mov_b32_e32 v105, v77
.if RANK == 0
    v_xor_b32_e32 v119, v70, v68
    v_xor_b32_e32 v120, v70, v66
.endif
.if RANK == 1 || RANK == 2 || RANK == 3
    v_xor_b32_e32 v119, v70, v66
    v_xor_b32_e32 v120, v70, v67
.endif
    v_add_co_ci_u32_e64 v69, null, v69, v89, vcc_lo
.if RANK == 0
    v_add_nc_u32_e32 v89, 0x78dde6c4, v68
    v_xor_b32_e32 v121, v70, v67
    v_xor_b32_e32 v125, v70, v93
.endif
.if RANK == 1
    v_add_nc_u32_e32 v89, 0x18327da2, v68
    v_xor_b32_e32 v124, v70, v93
    v_xor_b32_e32 v125, v70, v95
.endif
.if RANK == 2
    v_add_nc_u32_e32 v89, 0xf3f607e2, v68
    v_xor_b32_e32 v124, v70, v93
    v_xor_b32_e32 v125, v70, v95
.endif
.if RANK == 3
    v_add_nc_u32_e32 v89, 0xcfb99222, v68
    v_xor_b32_e32 v124, v70, v93
    v_xor_b32_e32 v125, v70, v95
.endif
    v_or_b32_e32 v69, v69, v91
.if RANK == 0
    v_add_nc_u32_e32 v91, 0x17156075, v68
    v_xor_b32_e32 v123, v70, v89
    v_xor_b32_e32 v126, v70, v95
    v_add_nc_u32_e32 v127, 0, v101
.endif
.if RANK == 1
    v_add_nc_u32_e32 v91, 0x54a17104, v68
    v_xor_b32_e32 v121, v70, v89
    v_add_nc_u32_e32 v127, 0, v103
    s_wait_loadcnt 0x2
    ds_store_b128 v152, v[148:151] offset:49168
    ds_store_b128 v152, v[144:147] offset:49152
.endif
.if RANK == 2
    v_add_nc_u32_e32 v91, 0x3064fb44, v68
    v_xor_b32_e32 v121, v70, v89
    v_add_nc_u32_e32 v127, 0, v103
    s_wait_loadcnt 0x2
    ds_store_b128 v152, v[148:151] offset:49168
    ds_store_b128 v152, v[144:147] offset:49152
.endif
.if RANK == 3
    v_add_nc_u32_e32 v91, 0xc288584, v68
    v_xor_b32_e32 v121, v70, v89
    v_add_nc_u32_e32 v127, 0, v103
    s_wait_loadcnt 0x2
    ds_store_b128 v152, v[148:151] offset:49168
    ds_store_b128 v152, v[144:147] offset:49152
.endif
    v_cmp_ne_u32_e64 s4, 0, v69
.if RANK == 0
    v_add_nc_u32_e32 v69, 0xdaa66d13, v68
    v_xor_b32_e32 v124, v70, v91
    s_wait_loadcnt 0x2
    ds_store_b128 v103, v[148:151] offset:49168
    ds_store_b128 v103, v[144:147] offset:49152
.endif
.if RANK == 1
    v_add_nc_u32_e32 v69, 0xb669f753, v68
    v_add_nc_u32_e32 v68, 0x2f47de17, v68
    v_xor_b32_e32 v123, v70, v91
.endif
.if RANK == 2
    v_add_nc_u32_e32 v69, 0x922d8193, v68
    v_add_nc_u32_e32 v68, 0xb0b6857, v68
    v_xor_b32_e32 v123, v70, v91
.endif
.if RANK == 3
    v_add_nc_u32_e32 v69, 0x6df10bd3, v68
    v_add_nc_u32_e32 v68, 0xe6cef297, v68
    v_xor_b32_e32 v123, v70, v91
.endif
    s_and_b32 s34, s33, s4
    v_xor_b32_e32 v122, v70, v69
.if RANK == 0
    s_cmp_eq_u32 s16, 0
.endif
.if RANK == 1
    v_xor_b32_e32 v126, v70, v68
    s_cmp_eq_u32 s18, 0
.endif
.if RANK == 2
    v_xor_b32_e32 v126, v70, v68
    s_cmp_eq_u32 s20, 0
.endif
.if RANK == 3
    v_xor_b32_e32 v126, v70, v68
    s_cmp_eq_u32 s22, 0
.endif
    s_cselect_b32 s35, -1, 0
    s_branch .L_1b480
.L_1b454:
    s_or_b32 exec_lo, exec_lo, s6
    s_wait_storecnt_dscnt 0x0
    s_barrier_signal 2
    s_and_b32 s6, s35, exec_lo
    s_cselect_b32 s6, 1, 0
    s_cmp_lg_u32 s6, 1
    s_barrier_wait 1
    s_cbranch_scc0 .L_1c0c8
.L_1b474:
    s_add_co_i32 s39, s39, 1
    s_cmp_lg_u32 s39, 5
    s_cbranch_scc0 .L_1c22c
.L_1b480:
    ds_load_b32 v66, v115 offset:8448
    s_wait_dscnt 0x0
    v_ashrrev_i32_e32 v67, 31, v66
    v_lshlrev_b64_e32 v[66:67], 9, v[66:67]
    v_add_nc_u64_e32 v[66:67], v[80:81], v[66:67]
    global_load_b128 v[66:69], v[66:67], off
    s_wait_loadcnt 0x0
    ds_store_b128 v1, v[66:69]
    s_and_saveexec_b32 s6, s0
    ds_store_b64 v127, v[78:79] offset:8512
    s_or_b32 exec_lo, exec_lo, s6
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_lshl_add_u32 v89, s39, 13, v114
    s_and_b32 s6, s4, exec_lo
    s_cselect_b32 s6, 1, 0
    s_cmp_lg_u32 s6, 1
    s_barrier_wait 1
    ds_load_b128 v[66:69], v118
    ds_load_b128 v[70:73], v118 offset:16
    ds_load_b128 v[132:135], v118 offset:80
    ds_load_b128 v[128:131], v118 offset:64
    s_wait_dscnt 0x2
    v_wmma_f32_16x16x32_bf16 v[136:143], v[2:9], v[66:73], 0
    ds_load_b128 v[70:73], v118 offset:144
    ds_load_b128 v[66:69], v118 offset:128
    s_wait_dscnt 0x2
    v_wmma_f32_16x16x32_bf16 v[136:143], v[10:17], v[128:135], v[136:143]
    ds_load_b128 v[132:135], v118 offset:208
    ds_load_b128 v[128:131], v118 offset:192
    s_wait_dscnt 0x2
    v_wmma_f32_16x16x32_bf16 v[136:143], v[18:25], v[66:73], v[136:143]
    ds_load_b128 v[70:73], v118 offset:272
    ds_load_b128 v[66:69], v118 offset:256
    s_wait_dscnt 0x2
    v_wmma_f32_16x16x32_bf16 v[136:143], v[26:33], v[128:135], v[136:143]
    ds_load_b128 v[132:135], v118 offset:336
    ds_load_b128 v[128:131], v118 offset:320
    s_wait_dscnt 0x2
    v_wmma_f32_16x16x32_bf16 v[136:143], v[34:41], v[66:73], v[136:143]
    ds_load_b128 v[70:73], v118 offset:400
    ds_load_b128 v[66:69], v118 offset:384
    s_wait_dscnt 0x2
    v_wmma_f32_16x16x32_bf16 v[136:143], v[42:49], v[128:135], v[136:143]
    ds_load_b128 v[132:135], v118 offset:464
    ds_load_b128 v[128:131], v118 offset:448
    s_wait_dscnt 0x2
    v_wmma_f32_16x16x32_bf16 v[136:143], v[50:57], v[66:73], v[136:143]
    ds_load_b128 v[66:69], v89
    ds_load_b128 v[70:73], v89 offset:16
    s_wait_dscnt 0x2
    v_wmma_f32_16x16x32_bf16 v[136:143], v[58:65], v[128:135], v[136:143]
    v_nop
    v_nop
    v_nop
    v_nop
    v_add_nc_u32_e32 v128, s39, v110
    s_wait_dscnt 0x1
    v_pk_add_f32 v[66:67], v[136:137], v[66:67]
    v_pk_add_f32 v[68:69], v[138:139], v[68:69]
    s_wait_dscnt 0x0
    v_pk_add_f32 v[70:71], v[140:141], v[70:71]
    v_pk_add_f32 v[72:73], v[142:143], v[72:73]
    v_xor_b32_e32 v89, 0x7fffffff, v66
    v_cmp_gt_i32_e32 vcc_lo, 0, v66
    v_xor_b32_e32 v91, 0x7fffffff, v67
    v_cndmask_b32_e32 v95, v66, v89, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v67
    v_xor_b32_e32 v89, 0x7fffffff, v68
    v_cndmask_b32_e32 v93, v67, v91, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v68
    v_max_i64 v[106:107], v[94:95], v[92:93]
    v_cndmask_b32_e32 v91, v68, v89, vcc_lo
    v_xor_b32_e32 v89, 0x7fffffff, v69
    v_cmp_gt_i32_e32 vcc_lo, 0, v69
    v_cndmask_b32_e32 v89, v69, v89, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v70
    v_max_i64 v[106:107], v[106:107], v[90:91]
    v_max_i64 v[106:107], v[106:107], v[88:89]
    v_xor_b32_e32 v89, 0x7fffffff, v70
    v_cndmask_b32_e32 v103, v70, v89, vcc_lo
    v_xor_b32_e32 v89, 0x7fffffff, v71
    v_cmp_gt_i32_e32 vcc_lo, 0, v71
    v_cndmask_b32_e32 v101, v71, v89, vcc_lo
    v_xor_b32_e32 v89, 0x7fffffff, v72
    v_cmp_gt_i32_e32 vcc_lo, 0, v72
    v_cndmask_b32_e32 v99, v72, v89, vcc_lo
    v_xor_b32_e32 v89, 0x7fffffff, v73
    v_cmp_gt_i32_e32 vcc_lo, 0, v73
    v_cndmask_b32_e32 v97, v73, v89, vcc_lo
    v_max_i64 v[106:107], v[106:107], v[102:103]
    v_max_i64 v[106:107], v[106:107], v[100:101]
    v_max_i64 v[106:107], v[106:107], v[98:99]
    v_max_i64 v[106:107], v[106:107], v[96:97]
    s_cbranch_scc1 .L_1bd3c
    v_mul_lo_u32 v89, 0x85ebca77, v128
    v_pk_mul_f32 v[140:141], v[76:77], v[66:67]
    v_xor_b32_e32 v91, v122, v89
    v_xor_b32_e32 v93, v121, v89
    v_xor_b32_e32 v95, v119, v89
    v_xor_b32_e32 v97, v120, v89
    v_xor_b32_e32 v103, v123, v89
    v_lshrrev_b32_e32 v99, 16, v91
    v_lshrrev_b32_e32 v101, 16, v93
    v_xor_b32_e32 v129, v124, v89
    v_lshrrev_b32_e32 v130, 16, v97
    v_xor_b32_e32 v91, v99, v91
    v_xor_b32_e32 v93, v101, v93
    v_lshrrev_b32_e32 v99, 16, v95
    v_xor_b32_e32 v97, v130, v97
    v_lshrrev_b32_e32 v130, 16, v129
    v_mul_lo_u32 v91, 0x7feb352d, v91
    v_mul_lo_u32 v93, 0x7feb352d, v93
    v_xor_b32_e32 v95, v99, v95
    v_mul_lo_u32 v97, 0x7feb352d, v97
    v_lshrrev_b32_e32 v99, 16, v103
    v_xor_b32_e32 v101, v125, v89
    v_xor_b32_e32 v89, v126, v89
    v_mul_lo_u32 v95, 0x7feb352d, v95
    v_lshrrev_b32_e32 v131, 15, v91
    v_lshrrev_b32_e32 v132, 15, v93
    v_xor_b32_e32 v99, v99, v103
    v_lshrrev_b32_e32 v135, 15, v97
    v_xor_b32_e32 v103, v130, v129
    v_xor_b32_e32 v91, v131, v91
    v_xor_b32_e32 v93, v132, v93
    v_lshrrev_b32_e32 v131, 15, v95
    v_xor_b32_e32 v97, v135, v97
    v_lshrrev_b32_e32 v133, 16, v101
    v_mul_lo_u32 v91, 0x846ca68b, v91
    v_mul_lo_u32 v93, 0x846ca68b, v93
    v_xor_b32_e32 v95, v131, v95
    v_mul_lo_u32 v97, 0x846ca68b, v97
    v_mul_lo_u32 v99, 0x7feb352d, v99
    v_mul_lo_u32 v103, 0x7feb352d, v103
    v_xor_b32_e32 v101, v133, v101
    v_mul_lo_u32 v95, 0x846ca68b, v95
    v_lshrrev_b32_e32 v129, 25, v91
    v_lshrrev_b32_e32 v130, 25, v93
    v_lshrrev_b32_e32 v91, 9, v91
    v_lshrrev_b32_e32 v93, 9, v93
    v_lshrrev_b32_e32 v132, 25, v97
    v_lshrrev_b32_e32 v97, 9, v97
    v_lshrrev_b32_e32 v134, 16, v89
    v_xor_b32_e32 v91, v129, v91
    v_xor_b32_e32 v93, v130, v93
    v_lshrrev_b32_e32 v129, 25, v95
    v_lshrrev_b32_e32 v95, 9, v95
    v_xor_b32_e32 v89, v134, v89
    v_cvt_f32_u32_e32 v131, v91
    v_cvt_f32_u32_e32 v130, v93
    v_xor_b32_e32 v93, v132, v97
    v_xor_b32_e32 v95, v129, v95
    v_mul_lo_u32 v91, 0x7feb352d, v101
    v_lshrrev_b32_e32 v97, 15, v99
    v_pk_add_f32 v[130:131], v[130:131], 0.5 op_sel_hi:[1,0]
    v_cvt_f32_u32_e32 v133, v93
    v_cvt_f32_u32_e32 v132, v95
    v_lshrrev_b32_e32 v93, 15, v103
    v_mul_lo_u32 v89, 0x7feb352d, v89
    v_pk_mul_f32 v[130:131], 0x34000000, v[130:131] op_sel_hi:[0,1]
    v_xor_b32_e32 v97, v97, v99
    v_pk_add_f32 v[132:133], v[132:133], 0.5 op_sel_hi:[1,0]
    v_xor_b32_e32 v93, v93, v103
    v_lshrrev_b32_e32 v95, 15, v91
    v_cmp_gt_f32_e32 vcc_lo, 0x800000, v131
    v_cmp_gt_f32_e64 s6, 0x800000, v130
    v_pk_mul_f32 v[132:133], 0x34000000, v[132:133] op_sel_hi:[0,1]
    v_lshrrev_b32_e32 v101, 15, v89
    v_xor_b32_e32 v91, v95, v91
    v_cndmask_b32_e64 v129, 0, 32, vcc_lo
    v_cndmask_b32_e64 v134, 0, 32, s6
    v_cmp_gt_f32_e64 s7, 0x800000, v133
    v_cmp_gt_f32_e64 s8, 0x800000, v132
    v_xor_b32_e32 v89, v101, v89
    v_ldexp_f32 v99, v131, v129
    v_ldexp_f32 v103, v130, v134
    v_cndmask_b32_e64 v95, 0, 32, s7
    v_cndmask_b32_e64 v129, 0, 32, s8
    v_cndmask_b32_e64 v130, 0, 0x42000000, vcc_lo
    v_log_f32_e32 v99, v99
    v_cndmask_b32_e64 v134, 0, 0x42000000, s6
    v_log_f32_e32 v103, v103
    v_ldexp_f32 v95, v133, v95
    v_ldexp_f32 v101, v132, v129
    v_mul_lo_u32 v89, 0x846ca68b, v89
    v_mul_lo_u32 v91, 0x846ca68b, v91
    v_mul_lo_u32 v93, 0x846ca68b, v93
    v_sub_f32_e32 v131, v99, v130
    v_log_f32_e32 v95, v95
    v_sub_f32_e32 v130, v103, v134
    v_log_f32_e32 v101, v101
    v_cndmask_b32_e64 v99, 0, 0x42000000, s7
    v_cndmask_b32_e64 v103, 0, 0x42000000, s8
    v_mul_lo_u32 v97, 0x846ca68b, v97
    v_pk_mul_f32 v[130:131], v[130:131], s[38:39] op_sel_hi:[1,0]
    v_lshrrev_b32_e32 v129, 25, v91
    v_sub_f32_e32 v133, v95, v99
    v_lshrrev_b32_e32 v91, 9, v91
    v_sub_f32_e32 v132, v101, v103
    v_cmp_gt_f32_e32 vcc_lo, 0x800000, v131
    v_cmp_gt_f32_e64 s6, 0x800000, v130
    v_lshrrev_b32_e32 v101, 25, v89
    v_lshrrev_b32_e32 v89, 9, v89
    v_pk_mul_f32 v[132:133], v[132:133], s[38:39] op_sel_hi:[1,0]
    v_cndmask_b32_e64 v95, 0, 32, vcc_lo
    v_cndmask_b32_e64 v103, 0, 32, s6
    v_lshrrev_b32_e32 v99, 25, v93
    v_lshrrev_b32_e32 v93, 9, v93
    v_cmp_gt_f32_e64 s7, 0x800000, v133
    v_ldexp_f32 v95, v131, v95
    v_ldexp_f32 v103, v130, v103
    v_cndmask_b32_e64 v130, 0, 0x42000000, vcc_lo
    v_xor_b32_e32 v89, v101, v89
    v_cndmask_b32_e64 v131, 0, 32, s7
    v_log_f32_e32 v95, v95
    v_xor_b32_e32 v91, v129, v91
    v_xor_b32_e32 v93, v99, v93
    v_cvt_f32_u32_e32 v135, v89
    v_ldexp_f32 v133, v133, v131
    v_cmp_gt_f32_e32 vcc_lo, 0x800000, v132
    v_cvt_f32_u32_e32 v134, v91
    v_cvt_f32_u32_e32 v137, v93
    v_sub_f32_e32 v131, v95, v130
    v_lshrrev_b32_e32 v95, 25, v97
    v_lshrrev_b32_e32 v97, 9, v97
    v_cndmask_b32_e64 v89, 0, 32, vcc_lo
    v_pk_add_f32 v[134:135], v[134:135], 0.5 op_sel_hi:[1,0]
    v_log_f32_e32 v101, v133
    v_cndmask_b32_e64 v91, 0, 0x42000000, s6
    v_xor_b32_e32 v95, v95, v97
    v_ldexp_f32 v89, v132, v89
    v_pk_mul_f32 v[134:135], 0x34000000, v[134:135] op_sel_hi:[0,1]
    v_log_f32_e32 v103, v103
    v_cndmask_b32_e64 v93, 0, 0x42000000, s7
    v_cvt_f32_u32_e32 v136, v95
    v_log_f32_e32 v89, v89
    v_cmp_gt_f32_e64 s6, 0x800000, v135
    v_cmp_gt_f32_e64 s7, 0x800000, v134
    v_cndmask_b32_e64 v99, 0, 0x42000000, vcc_lo
    v_pk_add_f32 v[132:133], v[136:137], 0.5 op_sel_hi:[1,0]
    v_sub_f32_e32 v130, v103, v91
    v_sub_f32_e32 v137, v101, v93
    v_cndmask_b32_e64 v91, 0, 32, s6
    v_cndmask_b32_e64 v93, 0, 32, s7
    v_pk_mul_f32 v[132:133], 0x34000000, v[132:133] op_sel_hi:[0,1]
    v_cndmask_b32_e64 v101, 0, 0x42000000, s6
    v_cndmask_b32_e64 v103, 0, 0x42000000, s7
    v_ldexp_f32 v91, v135, v91
    v_ldexp_f32 v93, v134, v93
    v_cmp_gt_f32_e64 s8, 0x800000, v133
    v_cmp_gt_f32_e64 s9, 0x800000, v132
    v_pk_mul_f32 v[130:131], v[130:131], s[38:39] op_sel_hi:[1,0]
    v_log_f32_e32 v91, v91
    v_cndmask_b32_e64 v95, 0, 32, s8
    v_cndmask_b32_e64 v97, 0, 32, s9
    v_log_f32_e32 v93, v93
    v_cndmask_b32_e64 v129, 0, 0x42000000, s8
    v_cndmask_b32_e64 v136, 0, 0x42000000, s9
    v_ldexp_f32 v95, v133, v95
    v_ldexp_f32 v97, v132, v97
    v_sub_f32_e32 v135, v91, v101
    v_pk_mul_f32 v[132:133], v[104:105], v[68:69]
    v_log_f32_e32 v95, v95
    v_sub_f32_e32 v134, v93, v103
    v_log_f32_e32 v97, v97
    v_pk_add_f32 v[130:131], v[132:133], v[130:131]
    v_pk_mul_f32 v[134:135], v[134:135], s[38:39] op_sel_hi:[1,0]
    v_sub_f32_e32 v139, v95, v129
    v_xor_b32_e32 v103, 0x7fffffff, v131
    v_sub_f32_e32 v138, v97, v136
    v_cmp_gt_f32_e32 vcc_lo, 0x800000, v135
    v_sub_f32_e32 v136, v89, v99
    v_cmp_gt_f32_e64 s8, 0x800000, v134
    v_pk_mul_f32 v[138:139], v[138:139], s[38:39] op_sel_hi:[1,0]
    v_cndmask_b32_e64 v89, 0, 32, vcc_lo
    v_pk_mul_f32 v[132:133], v[136:137], s[38:39] op_sel_hi:[1,0]
    v_cndmask_b32_e64 v95, 0, 32, s8
    v_cndmask_b32_e64 v129, 0, 0x42000000, vcc_lo
    v_cmp_gt_f32_e64 s6, 0x800000, v139
    v_cmp_gt_f32_e64 s7, 0x800000, v138
    v_ldexp_f32 v89, v135, v89
    v_ldexp_f32 v95, v134, v95
    v_pk_add_f32 v[132:133], v[140:141], v[132:133]
    v_cndmask_b32_e64 v91, 0, 32, s6
    v_cndmask_b32_e64 v93, 0, 32, s7
    v_log_f32_e32 v89, v89
    v_cndmask_b32_e64 v99, 0, 0x42000000, s6
    v_log_f32_e32 v95, v95
    v_ldexp_f32 v91, v139, v91
    v_ldexp_f32 v93, v138, v93
    v_cndmask_b32_e64 v101, 0, 0x42000000, s7
    v_cndmask_b32_e64 v136, 0, 0x42000000, s8
    v_cmp_gt_i32_e32 vcc_lo, 0, v130
    v_log_f32_e32 v91, v91
    v_sub_f32_e32 v137, v89, v129
    v_log_f32_e32 v93, v93
    v_xor_b32_e32 v89, 0x7fffffff, v130
    v_sub_f32_e32 v136, v95, v136
    v_pk_mul_f32 v[140:141], v[104:105], v[72:73]
    v_xor_b32_e32 v97, 0x7fffffff, v133
    v_pk_mul_f32 v[138:139], v[76:77], v[70:71]
    v_sub_f32_e32 v135, v91, v99
    v_cndmask_b32_e32 v91, v130, v89, vcc_lo
    v_sub_f32_e32 v134, v93, v101
    v_xor_b32_e32 v93, 0x7fffffff, v132
    v_cmp_gt_i32_e32 vcc_lo, 0, v132
    v_pk_mul_f32 v[136:137], v[136:137], s[38:39] op_sel_hi:[1,0]
    v_pk_mul_f32 v[134:135], v[134:135], s[38:39] op_sel_hi:[1,0]
    v_cndmask_b32_e32 v95, v132, v93, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v131
    v_pk_add_f32 v[136:137], v[140:141], v[136:137]
    v_pk_add_f32 v[134:135], v[138:139], v[134:135]
    v_cndmask_b32_e32 v89, v131, v103, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v133
    v_xor_b32_e32 v103, 0x7fffffff, v137
    v_xor_b32_e32 v101, 0x7fffffff, v135
    v_xor_b32_e32 v129, 0x7fffffff, v134
    v_cndmask_b32_e32 v93, v133, v97, vcc_lo
    v_xor_b32_e32 v97, 0x7fffffff, v136
    v_cmp_gt_i32_e32 vcc_lo, 0, v136
    v_cndmask_b32_e32 v99, v136, v97, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v137
    v_max_i64 v[130:131], v[90:91], v[98:99]
    v_cndmask_b32_e32 v97, v137, v103, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v135
    v_max_i64 v[132:133], v[88:89], v[96:97]
    v_cndmask_b32_e32 v101, v135, v101, vcc_lo
    v_cmp_gt_i32_e32 vcc_lo, 0, v134
    v_cndmask_b32_e32 v103, v134, v129, vcc_lo
    v_max_i64 v[134:135], v[92:93], v[100:101]
    v_max_i64 v[136:137], v[94:95], v[102:103]
    v_max_i64 v[132:133], v[134:135], v[132:133]
    v_max_i64 v[130:131], v[136:137], v[130:131]
    v_max_i64 v[130:131], v[130:131], v[132:133]
    v_cndmask_b32_e64 v107, v107, v131, s5
    v_cndmask_b32_e64 v106, v106, v130, s5
.L_1bd3c:
    s_and_saveexec_b32 s6, s33
    ds_max_i64 v117, v[106:107] offset:8512
    s_or_b32 exec_lo, exec_lo, s6
    s_wait_dscnt 0x0
    s_barrier_signal 2
    v_lshl_add_u32 v89, s39, 3, v82
    s_barrier_wait 1
    s_and_saveexec_b32 s6, s0
    s_cbranch_execz .L_1bd80
    ds_load_b64 v[106:107], v127 offset:8512
    s_wait_dscnt 0x0
    global_atomic_max_i64 v89, v[106:107], s[12:13] scale_offset scope:SCOPE_DEV
.L_1bd80:
    s_or_b32 exec_lo, exec_lo, s6
    s_and_saveexec_b32 s6, s1
    s_cbranch_execz .L_1bd90
    s_wait_storecnt 0x0
.L_1bd90:
    s_or_b32 exec_lo, exec_lo, s6
    s_and_saveexec_b32 s6, s2
    s_cbranch_execz .L_1bdf8
    s_mov_b32 s8, exec_lo
    s_mov_b32 s7, exec_lo
    v_mbcnt_lo_u32_b32 v91, s8, 0
    v_cmpx_eq_u32_e32 0, v91
    s_cbranch_execz .L_1bdd0
    s_lshl_b32 s9, s39, 4
    s_bcnt1_i32_b32 s8, s8
    v_mov_b32_e32 v93, s9
    v_mov_b32_e32 v95, s8
    global_atomic_add_u32 v93, v93, v95, s[28:29] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
.L_1bdd0:
    s_or_b32 exec_lo, exec_lo, s7
    s_wait_loadcnt 0x0
    v_readfirstlane_b32 s7, v93
    v_add_nc_u32_e32 v91, s7, v91
    v_cmp_eq_u32_e32 vcc_lo, 0xff, v91
    v_cndmask_b32_e64 v91, 0, 1, vcc_lo
    ds_store_b32 v109, v91 offset:8832
.L_1bdf8:
    s_or_b32 exec_lo, exec_lo, s6
    s_wait_storecnt_dscnt 0x0
    s_barrier_signal 2
    s_add_co_i32 s7, s39, vcc_hi
    s_or_b32 s44, s7, 0x800003d0
    s_barrier_wait 1
    ds_load_b32 v91, v109 offset:8832
    s_wait_dscnt 0x0
    v_readfirstlane_b32 s6, v91
    s_cmp_lg_u32 s6, 0
    s_cselect_b32 s6, -1, 0
    s_and_b32 s7, s0, s6
    s_and_saveexec_b32 s6, s7
    s_cbranch_execz .L_1befc
    global_inv scope:SCOPE_SE
    s_wait_loadcnt 0x0
    global_load_b64 v[106:107], v89, s[12:13] scale_offset scope:SCOPE_DEV
.if RANK == 0
    s_lshl_b32 s16, s39, 5
.endif
.if RANK == 1 || RANK == 2 || RANK == 3
    s_lshl_b32 s7, s39, 5
.endif
    v_mov_b32_e32 v133, s44
.if RANK == 0
    v_add_nc_u64_e32 v[130:131], s[16:17], v[82:83]
.endif
.if RANK == 1
    s_or_b32 s18, s7, 8
.endif
.if RANK == 2
    s_or_b32 s20, s7, 16
.endif
.if RANK == 3
    s_or_b32 s22, s7, 24
.endif
    v_mov_b32_e32 v135, s44
.if RANK == 1
    v_add_nc_u64_e32 v[130:131], s[18:19], v[82:83]
.endif
.if RANK == 2
    v_add_nc_u64_e32 v[130:131], s[20:21], v[82:83]
.endif
.if RANK == 3
    v_add_nc_u64_e32 v[130:131], s[22:23], v[82:83]
.endif
    v_lshlrev_b64_e32 v[130:131], 4, v[130:131]
.if RANK == 0
    v_add_nc_u64_e32 v[136:137], s[18:19], v[130:131]
    v_add_nc_u64_e32 v[138:139], s[20:21], v[130:131]
    v_add_nc_u64_e32 v[140:141], s[22:23], v[130:131]
    v_add_nc_u64_e32 v[130:131], s[30:31], v[130:131]
.endif
.if RANK == 1
    v_add_nc_u64_e32 v[136:137], s[20:21], v[130:131]
    v_add_nc_u64_e32 v[138:139], s[16:17], v[130:131]
    v_add_nc_u64_e32 v[140:141], s[22:23], v[130:131]
    v_add_nc_u64_e32 v[130:131], s[30:31], v[130:131]
.endif
.if RANK == 2
    v_add_nc_u64_e32 v[136:137], s[18:19], v[130:131]
    v_add_nc_u64_e32 v[138:139], s[22:23], v[130:131]
    v_add_nc_u64_e32 v[140:141], s[16:17], v[130:131]
    v_add_nc_u64_e32 v[130:131], s[30:31], v[130:131]
.endif
.if RANK == 3
    v_add_nc_u64_e32 v[136:137], s[18:19], v[130:131]
    v_add_nc_u64_e32 v[138:139], s[20:21], v[130:131]
    v_add_nc_u64_e32 v[140:141], s[30:31], v[130:131]
    v_add_nc_u64_e32 v[130:131], s[16:17], v[130:131]
.endif
    s_wait_loadcnt 0x0
    v_mov_b32_e32 v132, v106
    v_mov_b32_e32 v134, v107
.if RANK == 0
    ds_store_b64 v127, v[106:107] offset:8576
.endif
.if RANK == 1
    ds_store_b64 v127, v[106:107] offset:8640
.endif
.if RANK == 2
    ds_store_b64 v127, v[106:107] offset:8704
.endif
.if RANK == 3
    ds_store_b64 v127, v[106:107] offset:8768
.endif
    s_clause 0x1
    global_store_b64 v[136:137], v[132:133], off scope:SCOPE_SYS
    global_store_b64 v[136:137], v[134:135], off offset:8 scope:SCOPE_SYS
    s_clause 0x1
    global_store_b64 v[138:139], v[132:133], off scope:SCOPE_SYS
    global_store_b64 v[138:139], v[134:135], off offset:8 scope:SCOPE_SYS
    s_clause 0x1
    global_store_b64 v[140:141], v[132:133], off scope:SCOPE_SYS
    global_store_b64 v[140:141], v[134:135], off offset:8 scope:SCOPE_SYS
    s_clause 0x1
    global_store_b64 v[130:131], v[132:133], off scope:SCOPE_SYS
    global_store_b64 v[130:131], v[134:135], off offset:8 scope:SCOPE_SYS
.L_1befc:
    s_or_b32 exec_lo, exec_lo, s6
    s_and_saveexec_b32 s6, s34
    s_cbranch_execz .L_1bf38
    v_mad_nc_i64_i32 v[106:107], 0x7e40, v128, v[74:75]
    v_lshl_add_u64 v[106:107], v[106:107], 2, s[14:15]
    s_clause 0x1
    global_store_b128 v[106:107], v[66:69], off
    global_store_b128 v[106:107], v[70:73], off offset:16
.L_1bf38:
    s_or_b32 exec_lo, exec_lo, s6
    ds_load_b32 v66, v109 offset:8832
    s_wait_dscnt 0x0
    v_readfirstlane_b32 s6, v66
    s_cmp_eq_u32 s6, 0
    s_cselect_b32 s6, -1, 0
    s_or_b32 s6, s3, s6
    s_and_b32 s6, s1, s6
.if RANK == 0
    s_and_saveexec_b32 s16, s6
.endif
.if RANK == 1
    s_and_saveexec_b32 s18, s6
.endif
.if RANK == 2
    s_and_saveexec_b32 s20, s6
.endif
.if RANK == 3
    s_and_saveexec_b32 s22, s6
.endif
    s_cbranch_execz .L_1c138
    v_lshl_add_u32 v66, s39, 2, v116
    v_ashrrev_i32_e32 v67, 31, v66
    v_lshlrev_b64_e32 v[66:67], 7, v[66:67]
    v_add_nc_u64_e32 v[66:67], v[86:87], v[66:67]
    s_clause 0x1
    global_load_b64 v[68:69], v[66:67], off scope:SCOPE_SYS
    global_load_b64 v[70:71], v[66:67], off offset:8 scope:SCOPE_SYS
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e64 s6, s44, v69
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s44, v71
    s_or_b32 s7, vcc_lo, s6
    s_mov_b32 s6, 0
    s_and_saveexec_b32 s45, s7
    s_cbranch_execz .L_1c11c
    s_mov_b64 s[40:41], 0
    s_mov_b64 s[8:9], 1
    s_mov_b32 s46, 0
    s_wait_kmcnt 0x0
    s_mov_b64 s[42:43], 0
.L_1bfcc:
    s_and_b64 s[6:7], s[8:9], 0xff
    s_sleep 0
    s_wait_kmcnt 0x0
    s_or_b64 s[50:51], s[6:7], s[42:43]
    s_cbranch_scc0 .L_1c080
    s_cmp_lg_u64 s[6:7], 0
    s_cbranch_scc0 .L_1c08c
.L_1bfec:
    v_cmp_gt_i64_e64 s6, 0x3e9, s[8:9]
    s_mov_b32 s7, -1
    s_and_b32 vcc_lo, exec_lo, s6
    s_cbranch_vccz .L_1c09c
.L_1c004:
    s_clause 0x1
    global_load_b64 v[68:69], v[66:67], off scope:SCOPE_SYS
    global_load_b64 v[70:71], v[66:67], off offset:8 scope:SCOPE_SYS
    v_cmp_gt_i64_e64 s49, 0x77359400, s[40:41]
    s_add_nc_u64 s[8:9], s[8:9], 1
    s_wait_loadcnt 0x1
    v_cmp_ne_u32_e64 s6, s44, v69
    s_wait_loadcnt 0x0
    v_cmp_ne_u32_e32 vcc_lo, s44, v71
    s_or_b32 s6, vcc_lo, s6
    s_and_b32 s49, s49, s6
    s_and_b32 s49, s7, s49
    s_xor_b32 s49, s49, -1
    s_and_b32 s49, exec_lo, s49
    s_or_b32 s46, s49, s46
    s_and_not1_b32 s48, s48, exec_lo
    s_and_b32 s7, s7, exec_lo
    s_and_not1_b32 s47, s47, exec_lo
    s_and_b32 s6, s6, exec_lo
    s_or_b32 s48, s48, s7
    s_or_b32 s47, s47, s6
    s_and_not1_b32 exec_lo, exec_lo, s46
    s_cbranch_execnz .L_1bfcc
    s_branch .L_1c110
.L_1c080:
    s_sendmsg_rtn_b64 s[42:43], sendmsg(MSG_RTN_GET_REALTIME)
    s_cmp_lg_u64 s[6:7], 0
    s_cbranch_scc1 .L_1bfec
.L_1c08c:
    s_sendmsg_rtn_b64 s[6:7], sendmsg(MSG_RTN_GET_REALTIME)
    s_wait_kmcnt 0x0
    s_sub_nc_u64 s[40:41], s[6:7], s[42:43]
    s_branch .L_1bfec
.L_1c09c:
.if RANK == 0
    s_load_b64 s[6:7], s[36:37], 0x398 nv
.endif
.if RANK == 1
    s_load_b64 s[6:7], s[36:37], 0x3a0 nv
.endif
.if RANK == 2
    s_load_b64 s[6:7], s[36:37], 0x3a8 nv
.endif
.if RANK == 3
    s_load_b64 s[6:7], s[36:37], 0x3b0 nv
.endif
    s_wait_kmcnt 0x0
    global_load_b32 v68, v113, s[6:7] scope:SCOPE_SYS
    s_wait_loadcnt 0x0
    v_readfirstlane_b32 s6, v68
    s_cmp_eq_u32 s6, 0
    s_cselect_b32 s7, -1, 0
    s_branch .L_1c004
.L_1c0c8:
    ds_load_b32 v66, v115 offset:8448
    v_add_nc_u32_e32 v70, s39, v112
    v_ashrrev_i32_e32 v71, 31, v70
    v_lshlrev_b64_e32 v[70:71], 9, v[70:71]
    v_add_nc_u64_e32 v[70:71], v[84:85], v[70:71]
    s_wait_dscnt 0x0
    v_ashrrev_i32_e32 v67, 31, v66
    v_lshlrev_b64_e32 v[66:67], 9, v[66:67]
    v_add_nc_u64_e32 v[66:67], v[80:81], v[66:67]
    global_load_b128 v[66:69], v[66:67], off
    s_wait_loadcnt 0x0
    global_store_b128 v[70:71], v[66:69], off
    s_branch .L_1b474
.L_1c110:
    s_or_b32 exec_lo, exec_lo, s46
    s_and_b32 s6, s48, s47
    s_and_b32 s6, s6, exec_lo
.L_1c11c:
    s_or_b32 exec_lo, exec_lo, s45
    s_and_saveexec_b32 s7, s6
    s_cbranch_execnz .L_1c1d8
.L_1c128:
    s_or_b32 exec_lo, exec_lo, s7
    v_mov_b32_e32 v69, v70
    ds_store_b64 v127, v[68:69] offset:8576
.L_1c138:
.if RANK == 0
    s_or_b32 exec_lo, exec_lo, s16
.endif
.if RANK == 1
    s_or_b32 exec_lo, exec_lo, s18
.endif
.if RANK == 2
    s_or_b32 exec_lo, exec_lo, s20
.endif
.if RANK == 3
    s_or_b32 exec_lo, exec_lo, s22
.endif
    s_wait_dscnt 0x0
    s_barrier_signal 2
    s_barrier_wait 1
    s_and_saveexec_b32 s6, s0
    s_cbranch_execz .L_1b454
    v_add_nc_u32_e32 v72, 0x2000, v127
    s_and_b32 s7, s35, exec_lo
    s_cselect_b32 s7, 1, 0
    s_cmp_lg_u32 s7, 1
    ds_load_2addr_b64 v[66:69], v72 offset0:48 offset1:56
    s_wait_dscnt 0x0
    v_max_i64 v[70:71], v[66:67], v[68:69]
    ds_load_2addr_b64 v[66:69], v72 offset0:64 offset1:72
    s_wait_dscnt 0x0
    v_max_i64 v[66:67], v[70:71], v[66:67]
    v_max_i64 v[66:67], v[66:67], v[68:69]
    v_not_b32_e32 v66, v66
    ds_store_b32 v108, v66
    s_cbranch_scc1 .L_1b454
    v_add_nc_u32_e32 v68, s39, v111
    v_ashrrev_i32_e32 v67, 31, v66
    s_clause 0x2
    global_store_b32 v68, v66, s[10:11] scale_offset
    global_store_b64 v68, v[66:67], s[26:27] scale_offset
    global_store_b32 v68, v66, s[24:25] scale_offset
    s_branch .L_1b454
.L_1c1d8:
    v_mov_b32_e32 v66, s104
    s_wait_kmcnt 0x0
    s_load_b256 s[40:47], s[36:37], 0x398 nv
    v_or_b32_e32 v66, 0x80000000, v66
    s_wait_kmcnt 0x0
    s_clause 0x3
    global_store_b32 v113, v66, s[40:41] scope:SCOPE_SYS
    global_store_b32 v113, v66, s[42:43] scope:SCOPE_SYS
    global_store_b32 v113, v66, s[44:45] scope:SCOPE_SYS
    global_store_b32 v113, v66, s[46:47] scope:SCOPE_SYS
    s_branch .L_1c128
.L_1c22c:
    v_mov_b32_e32 v1, v0
    s_mov_b32 s0, s69
    v_or_b32_e32 v1, s0, v1
    s_mov_b32 s0, exec_lo
    v_cmpx_eq_u32_e32 0, v1
    s_cbranch_execz .L_1c270
    v_readlane_b32 s1, v255, 3
    v_readlane_b32 s2, v255, 1
    v_mov_b32_e32 v1, 0
    v_readlane_b32 s3, v255, 2
    v_mov_b32_e32 v2, s1
    global_store_b32 v1, v2, s[2:3]
.L_1c270:
    s_or_b32 exec_lo, exec_lo, s0
    v_or_b32_e32 v0, s69, v0
    s_mov_b32 s0, exec_lo
    v_cmpx_eq_u32_e32 0, v0
    s_cbranch_execz .L_1c2b8
    v_readlane_b32 s0, v255, 4
    v_readlane_b32 s1, v255, 5
    v_mov_b32_e32 v2, 0
    s_load_b64 s[0:1], s[0:1], 0x0 nv
    s_get_pc_i64 s[2:3]
    v_mov_b64_e32 v[0:1], s[2:3]
    s_wait_kmcnt 0x0
    global_store_b64 v2, v[0:1], s[0:1] offset:131032
.L_1c2b8:
    s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    s_endpgm
.L_end:
    .size body_0, .L_end-body_0
// padding for the instruction fetch
.if RANK == 0
    .fill 112, 4, 0xbf9f0000
.endif
.if RANK == 1 || RANK == 2 || RANK == 3
    .fill 103, 4, 0xbf9f0000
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
    .sgpr_spill_count: 14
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
