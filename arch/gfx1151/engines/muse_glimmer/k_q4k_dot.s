// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// ============================================================================
// arch/gfx1151/engines/muse_glimmer/k_q4k_dot.s
// Native RDNA3.5 (gfx1151) Wave32 Q4_K x Q8_1 GEMM for few token rows (B = 1..32)
//
// Same kernarg, output and float32 order as k_q4k_wmma_b16.s / k_q4k_wmma_pf.s (main.asm
// dispatch_q4k_mm takes it for B <= MG_DOT_MAX_B and the B = 1 LM head). Per output (row r,
// token t), over the superblocks in K order and their sub-blocks j = 0..7 in order:
//   acc = fma(d * sc_j, dx * float(idot), acc);  acc = fma(-dmin * m_j, sx, acc)
// idot = exact int32 dot of the 32 weight nibbles and the token's Q8_1 quants.
//
// One lane owns one row, so that chain is serial: the lane streams its row through two 144 B
// superblock buffers (v122, v158); v_dot4_i32_iu8 takes the x quants from SGPRs (s_load, the
// same for every lane). Per superblock a wave unpacks its rows' nibbles once (sub-block j at
// v58 + 8j), then per half superblock and token loads that token's 4 x blocks (s32..s71:
// {dx, sx, q[8]} x 4) and updates acc[t] (v10 + t, indexed through m0).
//   v1 row, v2 row clamped to M-1, v3 W row offset, v5..v8 int dots, v9 acc[t], v42..v49 d*sc_j,
//   v50..v57 -dmin*m_j, v194..v199 header temporaries
//   s16 K/256, s18 superblock, s19 token, s22 x + sb*320, s24 W of the next load, s26 x of token,
//   s28 next superblock to load
//
// Kernarg (64B): +0x00 y (f32, y[t * y_stride + 4r]), +0x08 W, +0x10 x, +0x18 M, +0x1C K,
//   +0x20 B, +0x24 y_stride, +0x28 x_stride
// Launch: block_x = 128 (4 waves x 32 rows), grid_x = ceil(M / 128) * 128, lds_bytes >= 0
//   (main.asm requests MG_DOT_LDS to cap residency). 1 <= B <= 32, K % 256 == 0, K >= 256,
//   M * K / 256 * 144 < 2^32.
// ============================================================================
.amdgcn_target "amdgcn-amd-amdhsa--gfx1151"
.text
.globl k_q4k_dot
.p2align 8
.type k_q4k_dot,@function
k_q4k_dot:
    s_load_b256 s[4:11], s[0:1], 0x0
    s_load_b128 s[12:15], s[0:1], 0x20
    s_waitcnt lgkmcnt(0)
    v_lshrrev_b32_e32 v1, 5, v0
    v_readfirstlane_b32 s20, v1
    s_lshl_b32 s20, s20, 5
    s_lshl_b32 s21, s2, 7
    s_add_u32 s20, s20, s21
    s_cmp_ge_u32 s20, s10
    s_cbranch_scc1 .Lend
    v_and_b32_e32 v1, 31, v0
    v_add_nc_u32_e32 v1, s20, v1
    s_sub_u32 s20, s10, 1
    v_min_u32_e32 v2, s20, v1
    s_lshr_b32 s16, s11, 8
    s_mul_i32 s20, s16, 144
    v_mul_lo_u32 v3, v2, s20
    v_mov_b32_e32 v10, 0
    v_mov_b32_e32 v11, 0
    v_mov_b32_e32 v12, 0
    v_mov_b32_e32 v13, 0
    v_mov_b32_e32 v14, 0
    v_mov_b32_e32 v15, 0
    v_mov_b32_e32 v16, 0
    v_mov_b32_e32 v17, 0
    v_mov_b32_e32 v18, 0
    v_mov_b32_e32 v19, 0
    v_mov_b32_e32 v20, 0
    v_mov_b32_e32 v21, 0
    v_mov_b32_e32 v22, 0
    v_mov_b32_e32 v23, 0
    v_mov_b32_e32 v24, 0
    v_mov_b32_e32 v25, 0
    v_mov_b32_e32 v26, 0
    v_mov_b32_e32 v27, 0
    v_mov_b32_e32 v28, 0
    v_mov_b32_e32 v29, 0
    v_mov_b32_e32 v30, 0
    v_mov_b32_e32 v31, 0
    v_mov_b32_e32 v32, 0
    v_mov_b32_e32 v33, 0
    v_mov_b32_e32 v34, 0
    v_mov_b32_e32 v35, 0
    v_mov_b32_e32 v36, 0
    v_mov_b32_e32 v37, 0
    v_mov_b32_e32 v38, 0
    v_mov_b32_e32 v39, 0
    v_mov_b32_e32 v40, 0
    v_mov_b32_e32 v41, 0
    s_mov_b64 s[24:25], s[6:7]
    s_mov_b64 s[22:23], s[8:9]
    s_mov_b32 s18, 0
    s_mov_b32 s28, 0
    global_load_b128 v[122:125], v3, s[24:25] offset:0
    global_load_b128 v[126:129], v3, s[24:25] offset:16
    global_load_b128 v[130:133], v3, s[24:25] offset:32
    global_load_b128 v[134:137], v3, s[24:25] offset:48
    global_load_b128 v[138:141], v3, s[24:25] offset:64
    global_load_b128 v[142:145], v3, s[24:25] offset:80
    global_load_b128 v[146:149], v3, s[24:25] offset:96
    global_load_b128 v[150:153], v3, s[24:25] offset:112
    global_load_b128 v[154:157], v3, s[24:25] offset:128
    s_add_u32 s24, s24, 144
    s_addc_u32 s25, s25, 0
    s_add_u32 s28, s28, 1
    s_cmp_lt_u32 s28, s16
    s_cbranch_scc0 .Lpro1
    global_load_b128 v[158:161], v3, s[24:25] offset:0
    global_load_b128 v[162:165], v3, s[24:25] offset:16
    global_load_b128 v[166:169], v3, s[24:25] offset:32
    global_load_b128 v[170:173], v3, s[24:25] offset:48
    global_load_b128 v[174:177], v3, s[24:25] offset:64
    global_load_b128 v[178:181], v3, s[24:25] offset:80
    global_load_b128 v[182:185], v3, s[24:25] offset:96
    global_load_b128 v[186:189], v3, s[24:25] offset:112
    global_load_b128 v[190:193], v3, s[24:25] offset:128
    s_add_u32 s24, s24, 144
    s_addc_u32 s25, s25, 0
    s_add_u32 s28, s28, 1
.Lpro1:
.Lsb_loop:
    s_add_u32 s20, s18, 1
    s_cmp_gt_u32 s28, s20
    s_cbranch_scc0 .Lwall1
    s_waitcnt vmcnt(9)
    s_branch .Lwgo2
.Lwall1:
    s_waitcnt vmcnt(0)
.Lwgo2:
    v_cvt_f32_f16_e64 v194, v122
    v_lshrrev_b32_e32 v195, 16, v122
    v_cvt_f32_f16_e64 v195, v195
    v_mul_f32_e32 v195, -1.0, v195
    v_and_b32_e32 v196, 0x3f3f3f3f, v123
    v_and_b32_e32 v197, 0x3f3f3f3f, v124
    v_lshrrev_b32_e32 v198, 2, v123
    v_and_b32_e32 v198, 0x30303030, v198
    v_and_b32_e32 v199, 0x0f0f0f0f, v125
    v_or_b32_e32 v198, v198, v199
    v_lshrrev_b32_e32 v199, 2, v124
    v_and_b32_e32 v199, 0x30303030, v199
    v_lshrrev_b32_e32 v125, 4, v125
    v_and_b32_e32 v125, 0x0f0f0f0f, v125
    v_or_b32_e32 v199, v199, v125
    v_bfe_u32 v42, v196, 0, 8
    v_bfe_u32 v50, v197, 0, 8
    v_cvt_f32_u32_e32 v42, v42
    v_cvt_f32_u32_e32 v50, v50
    v_mul_f32_e32 v42, v194, v42
    v_mul_f32_e32 v50, v195, v50
    v_bfe_u32 v43, v196, 8, 8
    v_bfe_u32 v51, v197, 8, 8
    v_cvt_f32_u32_e32 v43, v43
    v_cvt_f32_u32_e32 v51, v51
    v_mul_f32_e32 v43, v194, v43
    v_mul_f32_e32 v51, v195, v51
    v_bfe_u32 v44, v196, 16, 8
    v_bfe_u32 v52, v197, 16, 8
    v_cvt_f32_u32_e32 v44, v44
    v_cvt_f32_u32_e32 v52, v52
    v_mul_f32_e32 v44, v194, v44
    v_mul_f32_e32 v52, v195, v52
    v_bfe_u32 v45, v196, 24, 8
    v_bfe_u32 v53, v197, 24, 8
    v_cvt_f32_u32_e32 v45, v45
    v_cvt_f32_u32_e32 v53, v53
    v_mul_f32_e32 v45, v194, v45
    v_mul_f32_e32 v53, v195, v53
    v_bfe_u32 v46, v198, 0, 8
    v_bfe_u32 v54, v199, 0, 8
    v_cvt_f32_u32_e32 v46, v46
    v_cvt_f32_u32_e32 v54, v54
    v_mul_f32_e32 v46, v194, v46
    v_mul_f32_e32 v54, v195, v54
    v_bfe_u32 v47, v198, 8, 8
    v_bfe_u32 v55, v199, 8, 8
    v_cvt_f32_u32_e32 v47, v47
    v_cvt_f32_u32_e32 v55, v55
    v_mul_f32_e32 v47, v194, v47
    v_mul_f32_e32 v55, v195, v55
    v_bfe_u32 v48, v198, 16, 8
    v_bfe_u32 v56, v199, 16, 8
    v_cvt_f32_u32_e32 v48, v48
    v_cvt_f32_u32_e32 v56, v56
    v_mul_f32_e32 v48, v194, v48
    v_mul_f32_e32 v56, v195, v56
    v_bfe_u32 v49, v198, 24, 8
    v_bfe_u32 v57, v199, 24, 8
    v_cvt_f32_u32_e32 v49, v49
    v_cvt_f32_u32_e32 v57, v57
    v_mul_f32_e32 v49, v194, v49
    v_mul_f32_e32 v57, v195, v57
    v_and_b32_e32 v58, 0x0f0f0f0f, v126
    v_lshrrev_b32_e32 v66, 4, v126
    v_and_b32_e32 v66, 0x0f0f0f0f, v66
    v_and_b32_e32 v59, 0x0f0f0f0f, v127
    v_lshrrev_b32_e32 v67, 4, v127
    v_and_b32_e32 v67, 0x0f0f0f0f, v67
    v_and_b32_e32 v60, 0x0f0f0f0f, v128
    v_lshrrev_b32_e32 v68, 4, v128
    v_and_b32_e32 v68, 0x0f0f0f0f, v68
    v_and_b32_e32 v61, 0x0f0f0f0f, v129
    v_lshrrev_b32_e32 v69, 4, v129
    v_and_b32_e32 v69, 0x0f0f0f0f, v69
    v_and_b32_e32 v62, 0x0f0f0f0f, v130
    v_lshrrev_b32_e32 v70, 4, v130
    v_and_b32_e32 v70, 0x0f0f0f0f, v70
    v_and_b32_e32 v63, 0x0f0f0f0f, v131
    v_lshrrev_b32_e32 v71, 4, v131
    v_and_b32_e32 v71, 0x0f0f0f0f, v71
    v_and_b32_e32 v64, 0x0f0f0f0f, v132
    v_lshrrev_b32_e32 v72, 4, v132
    v_and_b32_e32 v72, 0x0f0f0f0f, v72
    v_and_b32_e32 v65, 0x0f0f0f0f, v133
    v_lshrrev_b32_e32 v73, 4, v133
    v_and_b32_e32 v73, 0x0f0f0f0f, v73
    v_and_b32_e32 v74, 0x0f0f0f0f, v134
    v_lshrrev_b32_e32 v82, 4, v134
    v_and_b32_e32 v82, 0x0f0f0f0f, v82
    v_and_b32_e32 v75, 0x0f0f0f0f, v135
    v_lshrrev_b32_e32 v83, 4, v135
    v_and_b32_e32 v83, 0x0f0f0f0f, v83
    v_and_b32_e32 v76, 0x0f0f0f0f, v136
    v_lshrrev_b32_e32 v84, 4, v136
    v_and_b32_e32 v84, 0x0f0f0f0f, v84
    v_and_b32_e32 v77, 0x0f0f0f0f, v137
    v_lshrrev_b32_e32 v85, 4, v137
    v_and_b32_e32 v85, 0x0f0f0f0f, v85
    v_and_b32_e32 v78, 0x0f0f0f0f, v138
    v_lshrrev_b32_e32 v86, 4, v138
    v_and_b32_e32 v86, 0x0f0f0f0f, v86
    v_and_b32_e32 v79, 0x0f0f0f0f, v139
    v_lshrrev_b32_e32 v87, 4, v139
    v_and_b32_e32 v87, 0x0f0f0f0f, v87
    v_and_b32_e32 v80, 0x0f0f0f0f, v140
    v_lshrrev_b32_e32 v88, 4, v140
    v_and_b32_e32 v88, 0x0f0f0f0f, v88
    v_and_b32_e32 v81, 0x0f0f0f0f, v141
    v_lshrrev_b32_e32 v89, 4, v141
    v_and_b32_e32 v89, 0x0f0f0f0f, v89
    v_and_b32_e32 v90, 0x0f0f0f0f, v142
    v_lshrrev_b32_e32 v98, 4, v142
    v_and_b32_e32 v98, 0x0f0f0f0f, v98
    v_and_b32_e32 v91, 0x0f0f0f0f, v143
    v_lshrrev_b32_e32 v99, 4, v143
    v_and_b32_e32 v99, 0x0f0f0f0f, v99
    v_and_b32_e32 v92, 0x0f0f0f0f, v144
    v_lshrrev_b32_e32 v100, 4, v144
    v_and_b32_e32 v100, 0x0f0f0f0f, v100
    v_and_b32_e32 v93, 0x0f0f0f0f, v145
    v_lshrrev_b32_e32 v101, 4, v145
    v_and_b32_e32 v101, 0x0f0f0f0f, v101
    v_and_b32_e32 v94, 0x0f0f0f0f, v146
    v_lshrrev_b32_e32 v102, 4, v146
    v_and_b32_e32 v102, 0x0f0f0f0f, v102
    v_and_b32_e32 v95, 0x0f0f0f0f, v147
    v_lshrrev_b32_e32 v103, 4, v147
    v_and_b32_e32 v103, 0x0f0f0f0f, v103
    v_and_b32_e32 v96, 0x0f0f0f0f, v148
    v_lshrrev_b32_e32 v104, 4, v148
    v_and_b32_e32 v104, 0x0f0f0f0f, v104
    v_and_b32_e32 v97, 0x0f0f0f0f, v149
    v_lshrrev_b32_e32 v105, 4, v149
    v_and_b32_e32 v105, 0x0f0f0f0f, v105
    v_and_b32_e32 v106, 0x0f0f0f0f, v150
    v_lshrrev_b32_e32 v114, 4, v150
    v_and_b32_e32 v114, 0x0f0f0f0f, v114
    v_and_b32_e32 v107, 0x0f0f0f0f, v151
    v_lshrrev_b32_e32 v115, 4, v151
    v_and_b32_e32 v115, 0x0f0f0f0f, v115
    v_and_b32_e32 v108, 0x0f0f0f0f, v152
    v_lshrrev_b32_e32 v116, 4, v152
    v_and_b32_e32 v116, 0x0f0f0f0f, v116
    v_and_b32_e32 v109, 0x0f0f0f0f, v153
    v_lshrrev_b32_e32 v117, 4, v153
    v_and_b32_e32 v117, 0x0f0f0f0f, v117
    v_and_b32_e32 v110, 0x0f0f0f0f, v154
    v_lshrrev_b32_e32 v118, 4, v154
    v_and_b32_e32 v118, 0x0f0f0f0f, v118
    v_and_b32_e32 v111, 0x0f0f0f0f, v155
    v_lshrrev_b32_e32 v119, 4, v155
    v_and_b32_e32 v119, 0x0f0f0f0f, v119
    v_and_b32_e32 v112, 0x0f0f0f0f, v156
    v_lshrrev_b32_e32 v120, 4, v156
    v_and_b32_e32 v120, 0x0f0f0f0f, v120
    v_and_b32_e32 v113, 0x0f0f0f0f, v157
    v_lshrrev_b32_e32 v121, 4, v157
    v_and_b32_e32 v121, 0x0f0f0f0f, v121
    s_cmp_lt_u32 s28, s16
    s_cbranch_scc0 .Lld3
    global_load_b128 v[122:125], v3, s[24:25] offset:0
    global_load_b128 v[126:129], v3, s[24:25] offset:16
    global_load_b128 v[130:133], v3, s[24:25] offset:32
    global_load_b128 v[134:137], v3, s[24:25] offset:48
    global_load_b128 v[138:141], v3, s[24:25] offset:64
    global_load_b128 v[142:145], v3, s[24:25] offset:80
    global_load_b128 v[146:149], v3, s[24:25] offset:96
    global_load_b128 v[150:153], v3, s[24:25] offset:112
    global_load_b128 v[154:157], v3, s[24:25] offset:128
    s_add_u32 s24, s24, 144
    s_addc_u32 s25, s25, 0
    s_add_u32 s28, s28, 1
.Lld3:
    s_mov_b64 s[26:27], s[22:23]
    s_mov_b32 s19, 0
.Ltok4:
    s_load_b512 s[32:47], s[26:27], 0x0
    s_load_b512 s[48:63], s[26:27], 0x40
    s_load_b256 s[64:71], s[26:27], 0x80
    s_mov_b32 m0, s19
    v_movrels_b32_e32 v9, v10
    s_waitcnt lgkmcnt(0)
    v_dot4_i32_iu8 v5, v58, s34, 0 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v66, s44, 0 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v74, s54, 0 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v82, s64, 0 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v59, s35, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v67, s45, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v75, s55, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v83, s65, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v60, s36, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v68, s46, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v76, s56, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v84, s66, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v61, s37, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v69, s47, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v77, s57, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v85, s67, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v62, s38, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v70, s48, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v78, s58, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v86, s68, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v63, s39, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v71, s49, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v79, s59, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v87, s69, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v64, s40, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v72, s50, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v80, s60, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v88, s70, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v65, s41, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v73, s51, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v81, s61, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v89, s71, v8 neg_lo:[1,1,0]
    v_cvt_f32_i32_e32 v5, v5
    v_mul_f32_e32 v5, s32, v5
    v_cvt_f32_i32_e32 v6, v6
    v_mul_f32_e32 v6, s42, v6
    v_cvt_f32_i32_e32 v7, v7
    v_mul_f32_e32 v7, s52, v7
    v_cvt_f32_i32_e32 v8, v8
    v_mul_f32_e32 v8, s62, v8
    v_fmac_f32_e32 v9, v42, v5
    v_fmac_f32_e32 v9, s33, v50
    v_fmac_f32_e32 v9, v43, v6
    v_fmac_f32_e32 v9, s43, v51
    v_fmac_f32_e32 v9, v44, v7
    v_fmac_f32_e32 v9, s53, v52
    v_fmac_f32_e32 v9, v45, v8
    v_fmac_f32_e32 v9, s63, v53
    v_movreld_b32_e32 v10, v9
    s_add_u32 s26, s26, s14
    s_addc_u32 s27, s27, 0
    s_add_u32 s19, s19, 1
    s_cmp_lt_u32 s19, s12
    s_cbranch_scc1 .Ltok4
    s_add_u32 s22, s22, 160
    s_addc_u32 s23, s23, 0
    s_mov_b64 s[26:27], s[22:23]
    s_mov_b32 s19, 0
.Ltok5:
    s_load_b512 s[32:47], s[26:27], 0x0
    s_load_b512 s[48:63], s[26:27], 0x40
    s_load_b256 s[64:71], s[26:27], 0x80
    s_mov_b32 m0, s19
    v_movrels_b32_e32 v9, v10
    s_waitcnt lgkmcnt(0)
    v_dot4_i32_iu8 v5, v90, s34, 0 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v98, s44, 0 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v106, s54, 0 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v114, s64, 0 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v91, s35, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v99, s45, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v107, s55, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v115, s65, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v92, s36, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v100, s46, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v108, s56, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v116, s66, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v93, s37, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v101, s47, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v109, s57, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v117, s67, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v94, s38, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v102, s48, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v110, s58, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v118, s68, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v95, s39, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v103, s49, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v111, s59, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v119, s69, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v96, s40, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v104, s50, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v112, s60, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v120, s70, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v97, s41, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v105, s51, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v113, s61, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v121, s71, v8 neg_lo:[1,1,0]
    v_cvt_f32_i32_e32 v5, v5
    v_mul_f32_e32 v5, s32, v5
    v_cvt_f32_i32_e32 v6, v6
    v_mul_f32_e32 v6, s42, v6
    v_cvt_f32_i32_e32 v7, v7
    v_mul_f32_e32 v7, s52, v7
    v_cvt_f32_i32_e32 v8, v8
    v_mul_f32_e32 v8, s62, v8
    v_fmac_f32_e32 v9, v46, v5
    v_fmac_f32_e32 v9, s33, v54
    v_fmac_f32_e32 v9, v47, v6
    v_fmac_f32_e32 v9, s43, v55
    v_fmac_f32_e32 v9, v48, v7
    v_fmac_f32_e32 v9, s53, v56
    v_fmac_f32_e32 v9, v49, v8
    v_fmac_f32_e32 v9, s63, v57
    v_movreld_b32_e32 v10, v9
    s_add_u32 s26, s26, s14
    s_addc_u32 s27, s27, 0
    s_add_u32 s19, s19, 1
    s_cmp_lt_u32 s19, s12
    s_cbranch_scc1 .Ltok5
    s_add_u32 s22, s22, 160
    s_addc_u32 s23, s23, 0
    s_add_u32 s18, s18, 1
    s_cmp_lt_u32 s18, s16
    s_cbranch_scc0 .Lstore
    s_add_u32 s20, s18, 1
    s_cmp_gt_u32 s28, s20
    s_cbranch_scc0 .Lwall6
    s_waitcnt vmcnt(9)
    s_branch .Lwgo7
.Lwall6:
    s_waitcnt vmcnt(0)
.Lwgo7:
    v_cvt_f32_f16_e64 v194, v158
    v_lshrrev_b32_e32 v195, 16, v158
    v_cvt_f32_f16_e64 v195, v195
    v_mul_f32_e32 v195, -1.0, v195
    v_and_b32_e32 v196, 0x3f3f3f3f, v159
    v_and_b32_e32 v197, 0x3f3f3f3f, v160
    v_lshrrev_b32_e32 v198, 2, v159
    v_and_b32_e32 v198, 0x30303030, v198
    v_and_b32_e32 v199, 0x0f0f0f0f, v161
    v_or_b32_e32 v198, v198, v199
    v_lshrrev_b32_e32 v199, 2, v160
    v_and_b32_e32 v199, 0x30303030, v199
    v_lshrrev_b32_e32 v161, 4, v161
    v_and_b32_e32 v161, 0x0f0f0f0f, v161
    v_or_b32_e32 v199, v199, v161
    v_bfe_u32 v42, v196, 0, 8
    v_bfe_u32 v50, v197, 0, 8
    v_cvt_f32_u32_e32 v42, v42
    v_cvt_f32_u32_e32 v50, v50
    v_mul_f32_e32 v42, v194, v42
    v_mul_f32_e32 v50, v195, v50
    v_bfe_u32 v43, v196, 8, 8
    v_bfe_u32 v51, v197, 8, 8
    v_cvt_f32_u32_e32 v43, v43
    v_cvt_f32_u32_e32 v51, v51
    v_mul_f32_e32 v43, v194, v43
    v_mul_f32_e32 v51, v195, v51
    v_bfe_u32 v44, v196, 16, 8
    v_bfe_u32 v52, v197, 16, 8
    v_cvt_f32_u32_e32 v44, v44
    v_cvt_f32_u32_e32 v52, v52
    v_mul_f32_e32 v44, v194, v44
    v_mul_f32_e32 v52, v195, v52
    v_bfe_u32 v45, v196, 24, 8
    v_bfe_u32 v53, v197, 24, 8
    v_cvt_f32_u32_e32 v45, v45
    v_cvt_f32_u32_e32 v53, v53
    v_mul_f32_e32 v45, v194, v45
    v_mul_f32_e32 v53, v195, v53
    v_bfe_u32 v46, v198, 0, 8
    v_bfe_u32 v54, v199, 0, 8
    v_cvt_f32_u32_e32 v46, v46
    v_cvt_f32_u32_e32 v54, v54
    v_mul_f32_e32 v46, v194, v46
    v_mul_f32_e32 v54, v195, v54
    v_bfe_u32 v47, v198, 8, 8
    v_bfe_u32 v55, v199, 8, 8
    v_cvt_f32_u32_e32 v47, v47
    v_cvt_f32_u32_e32 v55, v55
    v_mul_f32_e32 v47, v194, v47
    v_mul_f32_e32 v55, v195, v55
    v_bfe_u32 v48, v198, 16, 8
    v_bfe_u32 v56, v199, 16, 8
    v_cvt_f32_u32_e32 v48, v48
    v_cvt_f32_u32_e32 v56, v56
    v_mul_f32_e32 v48, v194, v48
    v_mul_f32_e32 v56, v195, v56
    v_bfe_u32 v49, v198, 24, 8
    v_bfe_u32 v57, v199, 24, 8
    v_cvt_f32_u32_e32 v49, v49
    v_cvt_f32_u32_e32 v57, v57
    v_mul_f32_e32 v49, v194, v49
    v_mul_f32_e32 v57, v195, v57
    v_and_b32_e32 v58, 0x0f0f0f0f, v162
    v_lshrrev_b32_e32 v66, 4, v162
    v_and_b32_e32 v66, 0x0f0f0f0f, v66
    v_and_b32_e32 v59, 0x0f0f0f0f, v163
    v_lshrrev_b32_e32 v67, 4, v163
    v_and_b32_e32 v67, 0x0f0f0f0f, v67
    v_and_b32_e32 v60, 0x0f0f0f0f, v164
    v_lshrrev_b32_e32 v68, 4, v164
    v_and_b32_e32 v68, 0x0f0f0f0f, v68
    v_and_b32_e32 v61, 0x0f0f0f0f, v165
    v_lshrrev_b32_e32 v69, 4, v165
    v_and_b32_e32 v69, 0x0f0f0f0f, v69
    v_and_b32_e32 v62, 0x0f0f0f0f, v166
    v_lshrrev_b32_e32 v70, 4, v166
    v_and_b32_e32 v70, 0x0f0f0f0f, v70
    v_and_b32_e32 v63, 0x0f0f0f0f, v167
    v_lshrrev_b32_e32 v71, 4, v167
    v_and_b32_e32 v71, 0x0f0f0f0f, v71
    v_and_b32_e32 v64, 0x0f0f0f0f, v168
    v_lshrrev_b32_e32 v72, 4, v168
    v_and_b32_e32 v72, 0x0f0f0f0f, v72
    v_and_b32_e32 v65, 0x0f0f0f0f, v169
    v_lshrrev_b32_e32 v73, 4, v169
    v_and_b32_e32 v73, 0x0f0f0f0f, v73
    v_and_b32_e32 v74, 0x0f0f0f0f, v170
    v_lshrrev_b32_e32 v82, 4, v170
    v_and_b32_e32 v82, 0x0f0f0f0f, v82
    v_and_b32_e32 v75, 0x0f0f0f0f, v171
    v_lshrrev_b32_e32 v83, 4, v171
    v_and_b32_e32 v83, 0x0f0f0f0f, v83
    v_and_b32_e32 v76, 0x0f0f0f0f, v172
    v_lshrrev_b32_e32 v84, 4, v172
    v_and_b32_e32 v84, 0x0f0f0f0f, v84
    v_and_b32_e32 v77, 0x0f0f0f0f, v173
    v_lshrrev_b32_e32 v85, 4, v173
    v_and_b32_e32 v85, 0x0f0f0f0f, v85
    v_and_b32_e32 v78, 0x0f0f0f0f, v174
    v_lshrrev_b32_e32 v86, 4, v174
    v_and_b32_e32 v86, 0x0f0f0f0f, v86
    v_and_b32_e32 v79, 0x0f0f0f0f, v175
    v_lshrrev_b32_e32 v87, 4, v175
    v_and_b32_e32 v87, 0x0f0f0f0f, v87
    v_and_b32_e32 v80, 0x0f0f0f0f, v176
    v_lshrrev_b32_e32 v88, 4, v176
    v_and_b32_e32 v88, 0x0f0f0f0f, v88
    v_and_b32_e32 v81, 0x0f0f0f0f, v177
    v_lshrrev_b32_e32 v89, 4, v177
    v_and_b32_e32 v89, 0x0f0f0f0f, v89
    v_and_b32_e32 v90, 0x0f0f0f0f, v178
    v_lshrrev_b32_e32 v98, 4, v178
    v_and_b32_e32 v98, 0x0f0f0f0f, v98
    v_and_b32_e32 v91, 0x0f0f0f0f, v179
    v_lshrrev_b32_e32 v99, 4, v179
    v_and_b32_e32 v99, 0x0f0f0f0f, v99
    v_and_b32_e32 v92, 0x0f0f0f0f, v180
    v_lshrrev_b32_e32 v100, 4, v180
    v_and_b32_e32 v100, 0x0f0f0f0f, v100
    v_and_b32_e32 v93, 0x0f0f0f0f, v181
    v_lshrrev_b32_e32 v101, 4, v181
    v_and_b32_e32 v101, 0x0f0f0f0f, v101
    v_and_b32_e32 v94, 0x0f0f0f0f, v182
    v_lshrrev_b32_e32 v102, 4, v182
    v_and_b32_e32 v102, 0x0f0f0f0f, v102
    v_and_b32_e32 v95, 0x0f0f0f0f, v183
    v_lshrrev_b32_e32 v103, 4, v183
    v_and_b32_e32 v103, 0x0f0f0f0f, v103
    v_and_b32_e32 v96, 0x0f0f0f0f, v184
    v_lshrrev_b32_e32 v104, 4, v184
    v_and_b32_e32 v104, 0x0f0f0f0f, v104
    v_and_b32_e32 v97, 0x0f0f0f0f, v185
    v_lshrrev_b32_e32 v105, 4, v185
    v_and_b32_e32 v105, 0x0f0f0f0f, v105
    v_and_b32_e32 v106, 0x0f0f0f0f, v186
    v_lshrrev_b32_e32 v114, 4, v186
    v_and_b32_e32 v114, 0x0f0f0f0f, v114
    v_and_b32_e32 v107, 0x0f0f0f0f, v187
    v_lshrrev_b32_e32 v115, 4, v187
    v_and_b32_e32 v115, 0x0f0f0f0f, v115
    v_and_b32_e32 v108, 0x0f0f0f0f, v188
    v_lshrrev_b32_e32 v116, 4, v188
    v_and_b32_e32 v116, 0x0f0f0f0f, v116
    v_and_b32_e32 v109, 0x0f0f0f0f, v189
    v_lshrrev_b32_e32 v117, 4, v189
    v_and_b32_e32 v117, 0x0f0f0f0f, v117
    v_and_b32_e32 v110, 0x0f0f0f0f, v190
    v_lshrrev_b32_e32 v118, 4, v190
    v_and_b32_e32 v118, 0x0f0f0f0f, v118
    v_and_b32_e32 v111, 0x0f0f0f0f, v191
    v_lshrrev_b32_e32 v119, 4, v191
    v_and_b32_e32 v119, 0x0f0f0f0f, v119
    v_and_b32_e32 v112, 0x0f0f0f0f, v192
    v_lshrrev_b32_e32 v120, 4, v192
    v_and_b32_e32 v120, 0x0f0f0f0f, v120
    v_and_b32_e32 v113, 0x0f0f0f0f, v193
    v_lshrrev_b32_e32 v121, 4, v193
    v_and_b32_e32 v121, 0x0f0f0f0f, v121
    s_cmp_lt_u32 s28, s16
    s_cbranch_scc0 .Lld8
    global_load_b128 v[158:161], v3, s[24:25] offset:0
    global_load_b128 v[162:165], v3, s[24:25] offset:16
    global_load_b128 v[166:169], v3, s[24:25] offset:32
    global_load_b128 v[170:173], v3, s[24:25] offset:48
    global_load_b128 v[174:177], v3, s[24:25] offset:64
    global_load_b128 v[178:181], v3, s[24:25] offset:80
    global_load_b128 v[182:185], v3, s[24:25] offset:96
    global_load_b128 v[186:189], v3, s[24:25] offset:112
    global_load_b128 v[190:193], v3, s[24:25] offset:128
    s_add_u32 s24, s24, 144
    s_addc_u32 s25, s25, 0
    s_add_u32 s28, s28, 1
.Lld8:
    s_mov_b64 s[26:27], s[22:23]
    s_mov_b32 s19, 0
.Ltok9:
    s_load_b512 s[32:47], s[26:27], 0x0
    s_load_b512 s[48:63], s[26:27], 0x40
    s_load_b256 s[64:71], s[26:27], 0x80
    s_mov_b32 m0, s19
    v_movrels_b32_e32 v9, v10
    s_waitcnt lgkmcnt(0)
    v_dot4_i32_iu8 v5, v58, s34, 0 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v66, s44, 0 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v74, s54, 0 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v82, s64, 0 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v59, s35, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v67, s45, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v75, s55, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v83, s65, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v60, s36, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v68, s46, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v76, s56, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v84, s66, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v61, s37, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v69, s47, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v77, s57, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v85, s67, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v62, s38, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v70, s48, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v78, s58, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v86, s68, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v63, s39, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v71, s49, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v79, s59, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v87, s69, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v64, s40, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v72, s50, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v80, s60, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v88, s70, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v65, s41, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v73, s51, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v81, s61, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v89, s71, v8 neg_lo:[1,1,0]
    v_cvt_f32_i32_e32 v5, v5
    v_mul_f32_e32 v5, s32, v5
    v_cvt_f32_i32_e32 v6, v6
    v_mul_f32_e32 v6, s42, v6
    v_cvt_f32_i32_e32 v7, v7
    v_mul_f32_e32 v7, s52, v7
    v_cvt_f32_i32_e32 v8, v8
    v_mul_f32_e32 v8, s62, v8
    v_fmac_f32_e32 v9, v42, v5
    v_fmac_f32_e32 v9, s33, v50
    v_fmac_f32_e32 v9, v43, v6
    v_fmac_f32_e32 v9, s43, v51
    v_fmac_f32_e32 v9, v44, v7
    v_fmac_f32_e32 v9, s53, v52
    v_fmac_f32_e32 v9, v45, v8
    v_fmac_f32_e32 v9, s63, v53
    v_movreld_b32_e32 v10, v9
    s_add_u32 s26, s26, s14
    s_addc_u32 s27, s27, 0
    s_add_u32 s19, s19, 1
    s_cmp_lt_u32 s19, s12
    s_cbranch_scc1 .Ltok9
    s_add_u32 s22, s22, 160
    s_addc_u32 s23, s23, 0
    s_mov_b64 s[26:27], s[22:23]
    s_mov_b32 s19, 0
.Ltok10:
    s_load_b512 s[32:47], s[26:27], 0x0
    s_load_b512 s[48:63], s[26:27], 0x40
    s_load_b256 s[64:71], s[26:27], 0x80
    s_mov_b32 m0, s19
    v_movrels_b32_e32 v9, v10
    s_waitcnt lgkmcnt(0)
    v_dot4_i32_iu8 v5, v90, s34, 0 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v98, s44, 0 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v106, s54, 0 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v114, s64, 0 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v91, s35, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v99, s45, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v107, s55, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v115, s65, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v92, s36, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v100, s46, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v108, s56, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v116, s66, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v93, s37, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v101, s47, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v109, s57, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v117, s67, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v94, s38, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v102, s48, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v110, s58, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v118, s68, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v95, s39, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v103, s49, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v111, s59, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v119, s69, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v96, s40, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v104, s50, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v112, s60, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v120, s70, v8 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v5, v97, s41, v5 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v6, v105, s51, v6 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v7, v113, s61, v7 neg_lo:[1,1,0]
    v_dot4_i32_iu8 v8, v121, s71, v8 neg_lo:[1,1,0]
    v_cvt_f32_i32_e32 v5, v5
    v_mul_f32_e32 v5, s32, v5
    v_cvt_f32_i32_e32 v6, v6
    v_mul_f32_e32 v6, s42, v6
    v_cvt_f32_i32_e32 v7, v7
    v_mul_f32_e32 v7, s52, v7
    v_cvt_f32_i32_e32 v8, v8
    v_mul_f32_e32 v8, s62, v8
    v_fmac_f32_e32 v9, v46, v5
    v_fmac_f32_e32 v9, s33, v54
    v_fmac_f32_e32 v9, v47, v6
    v_fmac_f32_e32 v9, s43, v55
    v_fmac_f32_e32 v9, v48, v7
    v_fmac_f32_e32 v9, s53, v56
    v_fmac_f32_e32 v9, v49, v8
    v_fmac_f32_e32 v9, s63, v57
    v_movreld_b32_e32 v10, v9
    s_add_u32 s26, s26, s14
    s_addc_u32 s27, s27, 0
    s_add_u32 s19, s19, 1
    s_cmp_lt_u32 s19, s12
    s_cbranch_scc1 .Ltok10
    s_add_u32 s22, s22, 160
    s_addc_u32 s23, s23, 0
    s_add_u32 s18, s18, 1
    s_cmp_lt_u32 s18, s16
    s_cbranch_scc1 .Lsb_loop
.Lstore:
    v_cmp_gt_u32_e32 vcc_lo, s10, v1
    s_and_saveexec_b32 s20, vcc_lo
    v_lshlrev_b32_e32 v4, 2, v1
    s_mov_b32 s19, 0
.Lst_loop:
    s_mov_b32 m0, s19
    v_movrels_b32_e32 v9, v10
    global_store_b32 v4, v9, s[4:5]
    v_add_nc_u32_e32 v4, s13, v4
    s_add_u32 s19, s19, 1
    s_cmp_lt_u32 s19, s12
    s_cbranch_scc1 .Lst_loop
.Lend:
    s_endpgm
.Lk_q4k_dot_end:
.size k_q4k_dot, .Lk_q4k_dot_end-k_q4k_dot

.rodata
.p2align 6
.amdhsa_kernel k_q4k_dot
    .amdhsa_user_sgpr_kernarg_segment_ptr 1
    .amdhsa_system_sgpr_workgroup_id_x 1
    .amdhsa_kernarg_size 64
    .amdhsa_group_segment_fixed_size 0
    .amdhsa_wavefront_size32 1
    .amdhsa_ieee_mode 0
    .amdhsa_dx10_clamp 0
    .amdhsa_float_denorm_mode_32 3
    .amdhsa_float_denorm_mode_16_64 3
    .amdhsa_workgroup_processor_mode 1
    .amdhsa_memory_ordered 1
    .amdhsa_forward_progress 1
    .amdhsa_next_free_vgpr 200
    .amdhsa_next_free_sgpr 72
.end_amdhsa_kernel
