// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// ============================================================================
// arch/gfx1151/engines/muse_glimmer/k_gqa_dsk_s1.s
// Native RDNA3.5 (gfx1151) Split-KV GQA decode attention, stage 1 (F16 KV, 32 Q / 2 KV heads)
//
// Decode rows (any slots) and DFlash-2 verify rows below MG_VERIFY_COOP_MIN_POS (main.asm
// dispatch_dec_attn). A row's visible range [t_start, pos] is cut into fixed 2^log2_chunk
// position chunks of the absolute position grid, numbered from the chunk holding t_start, so its
// partition and result depend only on its own position. k_gqa_splitkv_s2 merges the chunks in
// order, applies the gate and quantizes; numerically close to k_gqa_gate_q8, not bit-identical.
//
// Workgroup (split, row, kv head), 4 waves; wave w owns Q heads kvh*16 + 4w .. +3. Per 32-position
// tile (aligned on the absolute grid, so its SWA ring slots are contiguous) lane p dots K[t0 + p]
// (v52..v115) with the 4 heads' Q (s44..s75, a quarter head per s_load) in 4 partial sums
// (v12..v27, v_fma_mix converts K exactly); masked lanes score -2^99. Online softmax per head in
// raw dot units (the stage-2 convention): m (v28..), l (v32..), p = exp2((dot - m) * 0x3E0295B5),
// the constant k_gqa_splitkv_s2 uses. Then lanes own 4 dims and accumulate p * V[t] (V rows
// v116..v179, O v36..v51) over the tile's visible positions.
// Out: O_part[split][row][h][128] = sum p * V; ml_part[split][row][h] = {m, l}, l = 0 for a chunk
// past the row's position (stage 2 skips it).
//
// Kernarg (64B): +0x00 O_part, +0x08 qkvg (float[B, 8704], Q at 0, stride 34816), +0x10 K_cache,
//   +0x18 V_cache (fp16[slots, cap, 2, 128]), +0x20 row_meta ({u32 pos, u32 slot}[B]), +0x28 is_swa,
//   +0x2C slot_bytes, +0x30 B (>= 1), +0x34 log2_chunk (>= 5), +0x38 ml_part
// Launch: block_x = 128, grid_x = n_splits * B * 2 * 128 (workgroup = (split * B + row) * 2 + kvh),
//   lds_bytes = 0; n_splits = max over rows of (pos >> lc) - (t_start >> lc) + 1. The 2048-position
//   SWA window matches MG_SWA_WINDOW.
// ============================================================================
.amdgcn_target "amdgcn-amd-amdhsa--gfx1151"
.text
.globl k_gqa_dsk_s1
.p2align 8
.type k_gqa_dsk_s1,@function
k_gqa_dsk_s1:
    s_load_b512 s[4:19], s[0:1], 0x0
    s_waitcnt lgkmcnt(0)
    s_and_b32 s21, s2, 1
    s_lshr_b32 s28, s2, 1
    s_mov_b32 s24, 0
.Ldiv:
    s_cmp_lt_u32 s28, s16
    s_cbranch_scc1 .Ldiv_done
    s_sub_u32 s28, s28, s16
    s_add_u32 s24, s24, 1
    s_branch .Ldiv
.Ldiv_done:
    s_mov_b32 s20, s28
    s_lshl_b32 s28, s20, 3
    s_load_b64 s[22:23], s[12:13], s28
    v_lshrrev_b32_e32 v4, 5, v0
    v_readfirstlane_b32 s34, v4
    s_lshl_b32 s34, s34, 2
    s_lshl_b32 s28, s21, 4
    s_add_u32 s34, s34, s28
    s_waitcnt lgkmcnt(0)
    s_mov_b32 s25, 0
    s_cmp_eq_u32 s14, 0
    s_cbranch_scc1 .Lts
    s_sub_u32 s28, s22, 2047
    s_cmp_ge_i32 s28, 0
    s_cselect_b32 s25, s28, 0
.Lts:
    s_lshr_b32 s28, s25, s17
    s_add_u32 s28, s28, s24
    s_lshl_b32 s27, s28, s17
    s_max_u32 s25, s25, s27
    s_add_u32 s28, s28, 1
    s_lshl_b32 s26, s28, s17
    s_sub_u32 s26, s26, 1
    s_min_u32 s26, s26, s22
    s_mul_i32 s28, s24, s16
    s_add_u32 s28, s28, s20
    s_lshl_b32 s28, s28, 5
    s_add_u32 s28, s28, s34
    s_lshl_b32 s29, s28, 9
    s_add_u32 s4, s4, s29
    s_addc_u32 s5, s5, 0
    s_lshl_b32 s29, s28, 3
    s_add_u32 s18, s18, s29
    s_addc_u32 s19, s19, 0
    v_mov_b32_e32 v28, 0xF1000000
    v_mov_b32_e32 v32, 0
    v_mov_b32_e32 v29, 0xF1000000
    v_mov_b32_e32 v33, 0
    v_mov_b32_e32 v30, 0xF1000000
    v_mov_b32_e32 v34, 0
    v_mov_b32_e32 v31, 0xF1000000
    v_mov_b32_e32 v35, 0
    v_mov_b32_e32 v36, 0
    v_mov_b32_e32 v37, 0
    v_mov_b32_e32 v38, 0
    v_mov_b32_e32 v39, 0
    v_mov_b32_e32 v40, 0
    v_mov_b32_e32 v41, 0
    v_mov_b32_e32 v42, 0
    v_mov_b32_e32 v43, 0
    v_mov_b32_e32 v44, 0
    v_mov_b32_e32 v45, 0
    v_mov_b32_e32 v46, 0
    v_mov_b32_e32 v47, 0
    v_mov_b32_e32 v48, 0
    v_mov_b32_e32 v49, 0
    v_mov_b32_e32 v50, 0
    v_mov_b32_e32 v51, 0
    s_cmp_gt_u32 s25, s26
    s_cbranch_scc1 .Lwrite_ml
    s_mul_i32 s28, s20, 34816
    s_lshl_b32 s29, s34, 9
    s_add_u32 s28, s28, s29
    s_add_u32 s6, s6, s28
    s_addc_u32 s7, s7, 0
    s_mul_i32 s28, s23, s15
    s_lshl_b32 s29, s21, 8
    s_add_u32 s28, s28, s29
    s_add_u32 s8, s8, s28
    s_addc_u32 s9, s9, 0
    s_add_u32 s10, s10, s28
    s_addc_u32 s11, s11, 0
    v_and_b32_e32 v3, 31, v0
    v_lshlrev_b32_e32 v1, 3, v3
    v_lshlrev_b32_e32 v2, 9, v3
    s_and_b32 s27, s25, 0xffffffe0
.Ltile:
    s_mov_b32 s28, s27
    s_cmp_eq_u32 s14, 0
    s_cbranch_scc1 .Lnw
    s_and_b32 s28, s28, 4095
.Lnw:
    s_lshl_b32 s28, s28, 9
    s_add_u32 s30, s8, s28
    s_addc_u32 s31, s9, 0
    global_load_b128 v[52:55], v2, s[30:31] offset:0
    global_load_b128 v[56:59], v2, s[30:31] offset:16
    global_load_b128 v[60:63], v2, s[30:31] offset:32
    global_load_b128 v[64:67], v2, s[30:31] offset:48
    global_load_b128 v[68:71], v2, s[30:31] offset:64
    global_load_b128 v[72:75], v2, s[30:31] offset:80
    global_load_b128 v[76:79], v2, s[30:31] offset:96
    global_load_b128 v[80:83], v2, s[30:31] offset:112
    global_load_b128 v[84:87], v2, s[30:31] offset:128
    global_load_b128 v[88:91], v2, s[30:31] offset:144
    global_load_b128 v[92:95], v2, s[30:31] offset:160
    global_load_b128 v[96:99], v2, s[30:31] offset:176
    global_load_b128 v[100:103], v2, s[30:31] offset:192
    global_load_b128 v[104:107], v2, s[30:31] offset:208
    global_load_b128 v[108:111], v2, s[30:31] offset:224
    global_load_b128 v[112:115], v2, s[30:31] offset:240
    s_add_u32 s32, s10, s28
    s_addc_u32 s33, s11, 0
    global_load_b64 v[116:117], v1, s[32:33] offset:0
    global_load_b64 v[118:119], v1, s[32:33] offset:512
    global_load_b64 v[120:121], v1, s[32:33] offset:1024
    global_load_b64 v[122:123], v1, s[32:33] offset:1536
    global_load_b64 v[124:125], v1, s[32:33] offset:2048
    global_load_b64 v[126:127], v1, s[32:33] offset:2560
    global_load_b64 v[128:129], v1, s[32:33] offset:3072
    global_load_b64 v[130:131], v1, s[32:33] offset:3584
    s_add_u32 s32, s10, s28
    s_addc_u32 s33, s11, 0
    s_add_u32 s32, s32, 4096
    s_addc_u32 s33, s33, 0
    global_load_b64 v[132:133], v1, s[32:33] offset:0
    global_load_b64 v[134:135], v1, s[32:33] offset:512
    global_load_b64 v[136:137], v1, s[32:33] offset:1024
    global_load_b64 v[138:139], v1, s[32:33] offset:1536
    global_load_b64 v[140:141], v1, s[32:33] offset:2048
    global_load_b64 v[142:143], v1, s[32:33] offset:2560
    global_load_b64 v[144:145], v1, s[32:33] offset:3072
    global_load_b64 v[146:147], v1, s[32:33] offset:3584
    s_add_u32 s32, s10, s28
    s_addc_u32 s33, s11, 0
    s_add_u32 s32, s32, 8192
    s_addc_u32 s33, s33, 0
    global_load_b64 v[148:149], v1, s[32:33] offset:0
    global_load_b64 v[150:151], v1, s[32:33] offset:512
    global_load_b64 v[152:153], v1, s[32:33] offset:1024
    global_load_b64 v[154:155], v1, s[32:33] offset:1536
    global_load_b64 v[156:157], v1, s[32:33] offset:2048
    global_load_b64 v[158:159], v1, s[32:33] offset:2560
    global_load_b64 v[160:161], v1, s[32:33] offset:3072
    global_load_b64 v[162:163], v1, s[32:33] offset:3584
    s_add_u32 s32, s10, s28
    s_addc_u32 s33, s11, 0
    s_add_u32 s32, s32, 12288
    s_addc_u32 s33, s33, 0
    global_load_b64 v[164:165], v1, s[32:33] offset:0
    global_load_b64 v[166:167], v1, s[32:33] offset:512
    global_load_b64 v[168:169], v1, s[32:33] offset:1024
    global_load_b64 v[170:171], v1, s[32:33] offset:1536
    global_load_b64 v[172:173], v1, s[32:33] offset:2048
    global_load_b64 v[174:175], v1, s[32:33] offset:2560
    global_load_b64 v[176:177], v1, s[32:33] offset:3072
    global_load_b64 v[178:179], v1, s[32:33] offset:3584
    s_sub_u32 s35, s25, s27
    s_cmp_lt_i32 s35, 0
    s_cselect_b32 s35, 0, s35
    s_sub_u32 s36, s26, s27
    s_min_u32 s36, s36, 31
    s_waitcnt vmcnt(32)
    s_load_b512 s[44:59], s[6:7], 0
    s_load_b512 s[60:75], s[6:7], 64
    s_waitcnt lgkmcnt(0)
    v_fma_mix_f32 v12, s44, v52, 0 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s45, v52, 0 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s46, v53, 0 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s47, v53, 0 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s48, v54, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s49, v54, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s50, v55, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s51, v55, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s52, v56, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s53, v56, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s54, v57, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s55, v57, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s56, v58, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s57, v58, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s58, v59, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s59, v59, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s60, v60, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s61, v60, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s62, v61, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s63, v61, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s64, v62, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s65, v62, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s66, v63, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s67, v63, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s68, v64, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s69, v64, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s70, v65, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s71, v65, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s72, v66, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s73, v66, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s74, v67, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s75, v67, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    s_load_b512 s[44:59], s[6:7], 128
    s_load_b512 s[60:75], s[6:7], 192
    s_waitcnt lgkmcnt(0)
    v_fma_mix_f32 v12, s44, v68, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s45, v68, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s46, v69, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s47, v69, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s48, v70, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s49, v70, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s50, v71, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s51, v71, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s52, v72, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s53, v72, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s54, v73, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s55, v73, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s56, v74, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s57, v74, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s58, v75, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s59, v75, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s60, v76, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s61, v76, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s62, v77, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s63, v77, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s64, v78, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s65, v78, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s66, v79, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s67, v79, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s68, v80, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s69, v80, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s70, v81, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s71, v81, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s72, v82, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s73, v82, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s74, v83, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s75, v83, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    s_load_b512 s[44:59], s[6:7], 256
    s_load_b512 s[60:75], s[6:7], 320
    s_waitcnt lgkmcnt(0)
    v_fma_mix_f32 v12, s44, v84, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s45, v84, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s46, v85, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s47, v85, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s48, v86, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s49, v86, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s50, v87, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s51, v87, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s52, v88, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s53, v88, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s54, v89, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s55, v89, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s56, v90, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s57, v90, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s58, v91, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s59, v91, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s60, v92, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s61, v92, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s62, v93, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s63, v93, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s64, v94, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s65, v94, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s66, v95, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s67, v95, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s68, v96, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s69, v96, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s70, v97, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s71, v97, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s72, v98, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s73, v98, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s74, v99, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s75, v99, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    s_load_b512 s[44:59], s[6:7], 384
    s_load_b512 s[60:75], s[6:7], 448
    s_waitcnt lgkmcnt(0)
    v_fma_mix_f32 v12, s44, v100, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s45, v100, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s46, v101, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s47, v101, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s48, v102, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s49, v102, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s50, v103, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s51, v103, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s52, v104, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s53, v104, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s54, v105, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s55, v105, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s56, v106, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s57, v106, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s58, v107, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s59, v107, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s60, v108, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s61, v108, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s62, v109, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s63, v109, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s64, v110, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s65, v110, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s66, v111, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s67, v111, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s68, v112, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s69, v112, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s70, v113, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s71, v113, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v12, s72, v114, v12 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v13, s73, v114, v13 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v14, s74, v115, v14 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v15, s75, v115, v15 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    s_load_b512 s[44:59], s[6:7], 512
    s_load_b512 s[60:75], s[6:7], 576
    s_waitcnt lgkmcnt(0)
    v_fma_mix_f32 v16, s44, v52, 0 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s45, v52, 0 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s46, v53, 0 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s47, v53, 0 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s48, v54, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s49, v54, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s50, v55, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s51, v55, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s52, v56, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s53, v56, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s54, v57, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s55, v57, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s56, v58, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s57, v58, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s58, v59, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s59, v59, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s60, v60, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s61, v60, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s62, v61, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s63, v61, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s64, v62, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s65, v62, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s66, v63, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s67, v63, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s68, v64, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s69, v64, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s70, v65, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s71, v65, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s72, v66, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s73, v66, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s74, v67, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s75, v67, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    s_load_b512 s[44:59], s[6:7], 640
    s_load_b512 s[60:75], s[6:7], 704
    s_waitcnt lgkmcnt(0)
    v_fma_mix_f32 v16, s44, v68, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s45, v68, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s46, v69, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s47, v69, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s48, v70, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s49, v70, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s50, v71, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s51, v71, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s52, v72, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s53, v72, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s54, v73, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s55, v73, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s56, v74, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s57, v74, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s58, v75, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s59, v75, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s60, v76, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s61, v76, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s62, v77, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s63, v77, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s64, v78, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s65, v78, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s66, v79, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s67, v79, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s68, v80, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s69, v80, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s70, v81, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s71, v81, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s72, v82, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s73, v82, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s74, v83, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s75, v83, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    s_load_b512 s[44:59], s[6:7], 768
    s_load_b512 s[60:75], s[6:7], 832
    s_waitcnt lgkmcnt(0)
    v_fma_mix_f32 v16, s44, v84, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s45, v84, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s46, v85, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s47, v85, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s48, v86, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s49, v86, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s50, v87, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s51, v87, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s52, v88, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s53, v88, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s54, v89, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s55, v89, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s56, v90, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s57, v90, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s58, v91, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s59, v91, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s60, v92, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s61, v92, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s62, v93, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s63, v93, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s64, v94, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s65, v94, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s66, v95, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s67, v95, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s68, v96, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s69, v96, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s70, v97, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s71, v97, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s72, v98, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s73, v98, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s74, v99, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s75, v99, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    s_load_b512 s[44:59], s[6:7], 896
    s_load_b512 s[60:75], s[6:7], 960
    s_waitcnt lgkmcnt(0)
    v_fma_mix_f32 v16, s44, v100, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s45, v100, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s46, v101, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s47, v101, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s48, v102, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s49, v102, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s50, v103, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s51, v103, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s52, v104, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s53, v104, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s54, v105, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s55, v105, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s56, v106, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s57, v106, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s58, v107, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s59, v107, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s60, v108, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s61, v108, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s62, v109, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s63, v109, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s64, v110, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s65, v110, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s66, v111, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s67, v111, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s68, v112, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s69, v112, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s70, v113, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s71, v113, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v16, s72, v114, v16 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v17, s73, v114, v17 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v18, s74, v115, v18 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v19, s75, v115, v19 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    s_load_b512 s[44:59], s[6:7], 1024
    s_load_b512 s[60:75], s[6:7], 1088
    s_waitcnt lgkmcnt(0)
    v_fma_mix_f32 v20, s44, v52, 0 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s45, v52, 0 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s46, v53, 0 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s47, v53, 0 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s48, v54, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s49, v54, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s50, v55, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s51, v55, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s52, v56, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s53, v56, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s54, v57, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s55, v57, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s56, v58, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s57, v58, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s58, v59, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s59, v59, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s60, v60, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s61, v60, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s62, v61, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s63, v61, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s64, v62, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s65, v62, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s66, v63, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s67, v63, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s68, v64, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s69, v64, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s70, v65, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s71, v65, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s72, v66, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s73, v66, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s74, v67, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s75, v67, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    s_load_b512 s[44:59], s[6:7], 1152
    s_load_b512 s[60:75], s[6:7], 1216
    s_waitcnt lgkmcnt(0)
    v_fma_mix_f32 v20, s44, v68, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s45, v68, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s46, v69, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s47, v69, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s48, v70, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s49, v70, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s50, v71, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s51, v71, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s52, v72, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s53, v72, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s54, v73, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s55, v73, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s56, v74, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s57, v74, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s58, v75, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s59, v75, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s60, v76, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s61, v76, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s62, v77, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s63, v77, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s64, v78, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s65, v78, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s66, v79, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s67, v79, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s68, v80, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s69, v80, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s70, v81, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s71, v81, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s72, v82, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s73, v82, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s74, v83, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s75, v83, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    s_load_b512 s[44:59], s[6:7], 1280
    s_load_b512 s[60:75], s[6:7], 1344
    s_waitcnt lgkmcnt(0)
    v_fma_mix_f32 v20, s44, v84, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s45, v84, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s46, v85, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s47, v85, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s48, v86, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s49, v86, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s50, v87, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s51, v87, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s52, v88, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s53, v88, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s54, v89, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s55, v89, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s56, v90, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s57, v90, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s58, v91, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s59, v91, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s60, v92, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s61, v92, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s62, v93, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s63, v93, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s64, v94, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s65, v94, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s66, v95, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s67, v95, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s68, v96, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s69, v96, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s70, v97, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s71, v97, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s72, v98, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s73, v98, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s74, v99, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s75, v99, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    s_load_b512 s[44:59], s[6:7], 1408
    s_load_b512 s[60:75], s[6:7], 1472
    s_waitcnt lgkmcnt(0)
    v_fma_mix_f32 v20, s44, v100, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s45, v100, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s46, v101, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s47, v101, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s48, v102, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s49, v102, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s50, v103, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s51, v103, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s52, v104, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s53, v104, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s54, v105, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s55, v105, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s56, v106, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s57, v106, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s58, v107, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s59, v107, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s60, v108, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s61, v108, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s62, v109, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s63, v109, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s64, v110, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s65, v110, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s66, v111, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s67, v111, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s68, v112, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s69, v112, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s70, v113, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s71, v113, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v20, s72, v114, v20 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v21, s73, v114, v21 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v22, s74, v115, v22 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v23, s75, v115, v23 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    s_load_b512 s[44:59], s[6:7], 1536
    s_load_b512 s[60:75], s[6:7], 1600
    s_waitcnt lgkmcnt(0)
    v_fma_mix_f32 v24, s44, v52, 0 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s45, v52, 0 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s46, v53, 0 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s47, v53, 0 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s48, v54, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s49, v54, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s50, v55, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s51, v55, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s52, v56, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s53, v56, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s54, v57, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s55, v57, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s56, v58, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s57, v58, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s58, v59, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s59, v59, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s60, v60, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s61, v60, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s62, v61, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s63, v61, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s64, v62, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s65, v62, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s66, v63, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s67, v63, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s68, v64, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s69, v64, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s70, v65, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s71, v65, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s72, v66, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s73, v66, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s74, v67, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s75, v67, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    s_load_b512 s[44:59], s[6:7], 1664
    s_load_b512 s[60:75], s[6:7], 1728
    s_waitcnt lgkmcnt(0)
    v_fma_mix_f32 v24, s44, v68, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s45, v68, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s46, v69, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s47, v69, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s48, v70, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s49, v70, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s50, v71, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s51, v71, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s52, v72, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s53, v72, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s54, v73, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s55, v73, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s56, v74, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s57, v74, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s58, v75, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s59, v75, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s60, v76, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s61, v76, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s62, v77, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s63, v77, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s64, v78, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s65, v78, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s66, v79, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s67, v79, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s68, v80, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s69, v80, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s70, v81, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s71, v81, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s72, v82, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s73, v82, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s74, v83, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s75, v83, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    s_load_b512 s[44:59], s[6:7], 1792
    s_load_b512 s[60:75], s[6:7], 1856
    s_waitcnt lgkmcnt(0)
    v_fma_mix_f32 v24, s44, v84, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s45, v84, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s46, v85, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s47, v85, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s48, v86, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s49, v86, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s50, v87, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s51, v87, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s52, v88, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s53, v88, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s54, v89, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s55, v89, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s56, v90, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s57, v90, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s58, v91, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s59, v91, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s60, v92, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s61, v92, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s62, v93, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s63, v93, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s64, v94, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s65, v94, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s66, v95, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s67, v95, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s68, v96, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s69, v96, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s70, v97, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s71, v97, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s72, v98, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s73, v98, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s74, v99, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s75, v99, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    s_load_b512 s[44:59], s[6:7], 1920
    s_load_b512 s[60:75], s[6:7], 1984
    s_waitcnt lgkmcnt(0)
    v_fma_mix_f32 v24, s44, v100, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s45, v100, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s46, v101, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s47, v101, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s48, v102, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s49, v102, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s50, v103, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s51, v103, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s52, v104, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s53, v104, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s54, v105, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s55, v105, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s56, v106, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s57, v106, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s58, v107, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s59, v107, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s60, v108, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s61, v108, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s62, v109, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s63, v109, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s64, v110, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s65, v110, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s66, v111, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s67, v111, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s68, v112, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s69, v112, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s70, v113, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s71, v113, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v24, s72, v114, v24 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v25, s73, v114, v25 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v26, s74, v115, v26 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v27, s75, v115, v27 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_add_f32_e32 v12, v12, v13
    v_add_f32_e32 v14, v14, v15
    v_add_f32_e32 v8, v12, v14
    v_add_f32_e32 v16, v16, v17
    v_add_f32_e32 v18, v18, v19
    v_add_f32_e32 v9, v16, v18
    v_add_f32_e32 v20, v20, v21
    v_add_f32_e32 v22, v22, v23
    v_add_f32_e32 v10, v20, v22
    v_add_f32_e32 v24, v24, v25
    v_add_f32_e32 v26, v26, v27
    v_add_f32_e32 v11, v24, v26
    v_cmp_le_u32_e64 s28, s35, v3
    v_cmp_ge_u32_e32 vcc_lo, s36, v3
    s_and_b32 vcc_lo, vcc_lo, s28
    v_cndmask_b32_e32 v8, 0xF1000000, v8, vcc_lo
    v_cndmask_b32_e32 v9, 0xF1000000, v9, vcc_lo
    v_cndmask_b32_e32 v10, 0xF1000000, v10, vcc_lo
    v_cndmask_b32_e32 v11, 0xF1000000, v11, vcc_lo
    v_mov_b32_e32 v4, v8
    v_max_f32_dpp v4, v4, v4 row_xmask:1 row_mask:0xf bank_mask:0xf
    v_max_f32_dpp v4, v4, v4 row_xmask:2 row_mask:0xf bank_mask:0xf
    v_max_f32_dpp v4, v4, v4 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_max_f32_dpp v4, v4, v4 row_xmask:8 row_mask:0xf bank_mask:0xf
    v_permlanex16_b32 v5, v4, 0, 0
    v_max_f32_e32 v4, v4, v5
    v_max_f32_e32 v4, v28, v4
    v_sub_f32_e32 v5, v28, v4
    v_mul_f32_e32 v5, 0x3E0295B5, v5
    v_exp_f32_e32 v5, v5
    s_waitcnt_depctr depctr_va_vdst(0)
    v_mov_b32_e32 v28, v4
    v_sub_f32_e32 v8, v8, v4
    v_mul_f32_e32 v8, 0x3E0295B5, v8
    v_exp_f32_e32 v8, v8
    s_waitcnt_depctr depctr_va_vdst(0)
    v_mov_b32_e32 v6, v8
    v_add_f32_dpp v6, v6, v6 row_xmask:1 row_mask:0xf bank_mask:0xf
    v_add_f32_dpp v6, v6, v6 row_xmask:2 row_mask:0xf bank_mask:0xf
    v_add_f32_dpp v6, v6, v6 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_add_f32_dpp v6, v6, v6 row_xmask:8 row_mask:0xf bank_mask:0xf
    v_permlanex16_b32 v7, v6, 0, 0
    v_add_f32_e32 v6, v6, v7
    v_mul_f32_e32 v32, v32, v5
    v_add_f32_e32 v32, v32, v6
    v_mul_f32_e32 v36, v36, v5
    v_mul_f32_e32 v37, v37, v5
    v_mul_f32_e32 v38, v38, v5
    v_mul_f32_e32 v39, v39, v5
    v_mov_b32_e32 v4, v9
    v_max_f32_dpp v4, v4, v4 row_xmask:1 row_mask:0xf bank_mask:0xf
    v_max_f32_dpp v4, v4, v4 row_xmask:2 row_mask:0xf bank_mask:0xf
    v_max_f32_dpp v4, v4, v4 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_max_f32_dpp v4, v4, v4 row_xmask:8 row_mask:0xf bank_mask:0xf
    v_permlanex16_b32 v5, v4, 0, 0
    v_max_f32_e32 v4, v4, v5
    v_max_f32_e32 v4, v29, v4
    v_sub_f32_e32 v5, v29, v4
    v_mul_f32_e32 v5, 0x3E0295B5, v5
    v_exp_f32_e32 v5, v5
    s_waitcnt_depctr depctr_va_vdst(0)
    v_mov_b32_e32 v29, v4
    v_sub_f32_e32 v9, v9, v4
    v_mul_f32_e32 v9, 0x3E0295B5, v9
    v_exp_f32_e32 v9, v9
    s_waitcnt_depctr depctr_va_vdst(0)
    v_mov_b32_e32 v6, v9
    v_add_f32_dpp v6, v6, v6 row_xmask:1 row_mask:0xf bank_mask:0xf
    v_add_f32_dpp v6, v6, v6 row_xmask:2 row_mask:0xf bank_mask:0xf
    v_add_f32_dpp v6, v6, v6 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_add_f32_dpp v6, v6, v6 row_xmask:8 row_mask:0xf bank_mask:0xf
    v_permlanex16_b32 v7, v6, 0, 0
    v_add_f32_e32 v6, v6, v7
    v_mul_f32_e32 v33, v33, v5
    v_add_f32_e32 v33, v33, v6
    v_mul_f32_e32 v40, v40, v5
    v_mul_f32_e32 v41, v41, v5
    v_mul_f32_e32 v42, v42, v5
    v_mul_f32_e32 v43, v43, v5
    v_mov_b32_e32 v4, v10
    v_max_f32_dpp v4, v4, v4 row_xmask:1 row_mask:0xf bank_mask:0xf
    v_max_f32_dpp v4, v4, v4 row_xmask:2 row_mask:0xf bank_mask:0xf
    v_max_f32_dpp v4, v4, v4 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_max_f32_dpp v4, v4, v4 row_xmask:8 row_mask:0xf bank_mask:0xf
    v_permlanex16_b32 v5, v4, 0, 0
    v_max_f32_e32 v4, v4, v5
    v_max_f32_e32 v4, v30, v4
    v_sub_f32_e32 v5, v30, v4
    v_mul_f32_e32 v5, 0x3E0295B5, v5
    v_exp_f32_e32 v5, v5
    s_waitcnt_depctr depctr_va_vdst(0)
    v_mov_b32_e32 v30, v4
    v_sub_f32_e32 v10, v10, v4
    v_mul_f32_e32 v10, 0x3E0295B5, v10
    v_exp_f32_e32 v10, v10
    s_waitcnt_depctr depctr_va_vdst(0)
    v_mov_b32_e32 v6, v10
    v_add_f32_dpp v6, v6, v6 row_xmask:1 row_mask:0xf bank_mask:0xf
    v_add_f32_dpp v6, v6, v6 row_xmask:2 row_mask:0xf bank_mask:0xf
    v_add_f32_dpp v6, v6, v6 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_add_f32_dpp v6, v6, v6 row_xmask:8 row_mask:0xf bank_mask:0xf
    v_permlanex16_b32 v7, v6, 0, 0
    v_add_f32_e32 v6, v6, v7
    v_mul_f32_e32 v34, v34, v5
    v_add_f32_e32 v34, v34, v6
    v_mul_f32_e32 v44, v44, v5
    v_mul_f32_e32 v45, v45, v5
    v_mul_f32_e32 v46, v46, v5
    v_mul_f32_e32 v47, v47, v5
    v_mov_b32_e32 v4, v11
    v_max_f32_dpp v4, v4, v4 row_xmask:1 row_mask:0xf bank_mask:0xf
    v_max_f32_dpp v4, v4, v4 row_xmask:2 row_mask:0xf bank_mask:0xf
    v_max_f32_dpp v4, v4, v4 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_max_f32_dpp v4, v4, v4 row_xmask:8 row_mask:0xf bank_mask:0xf
    v_permlanex16_b32 v5, v4, 0, 0
    v_max_f32_e32 v4, v4, v5
    v_max_f32_e32 v4, v31, v4
    v_sub_f32_e32 v5, v31, v4
    v_mul_f32_e32 v5, 0x3E0295B5, v5
    v_exp_f32_e32 v5, v5
    s_waitcnt_depctr depctr_va_vdst(0)
    v_mov_b32_e32 v31, v4
    v_sub_f32_e32 v11, v11, v4
    v_mul_f32_e32 v11, 0x3E0295B5, v11
    v_exp_f32_e32 v11, v11
    s_waitcnt_depctr depctr_va_vdst(0)
    v_mov_b32_e32 v6, v11
    v_add_f32_dpp v6, v6, v6 row_xmask:1 row_mask:0xf bank_mask:0xf
    v_add_f32_dpp v6, v6, v6 row_xmask:2 row_mask:0xf bank_mask:0xf
    v_add_f32_dpp v6, v6, v6 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_add_f32_dpp v6, v6, v6 row_xmask:8 row_mask:0xf bank_mask:0xf
    v_permlanex16_b32 v7, v6, 0, 0
    v_add_f32_e32 v6, v6, v7
    v_mul_f32_e32 v35, v35, v5
    v_add_f32_e32 v35, v35, v6
    v_mul_f32_e32 v48, v48, v5
    v_mul_f32_e32 v49, v49, v5
    v_mul_f32_e32 v50, v50, v5
    v_mul_f32_e32 v51, v51, v5
    s_waitcnt vmcnt(0)
    s_cmp_lt_u32 s36, 0
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 0
    s_cbranch_scc1 .Lpv0
    v_readlane_b32 s37, v8, 0
    v_readlane_b32 s38, v9, 0
    v_readlane_b32 s39, v10, 0
    v_readlane_b32 s40, v11, 0
    v_fma_mix_f32 v36, s37, v116, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v116, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v117, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v117, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v116, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v116, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v117, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v117, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v116, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v116, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v117, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v117, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v116, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v116, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v117, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v117, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv0:
    s_cmp_lt_u32 s36, 1
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 1
    s_cbranch_scc1 .Lpv1
    v_readlane_b32 s37, v8, 1
    v_readlane_b32 s38, v9, 1
    v_readlane_b32 s39, v10, 1
    v_readlane_b32 s40, v11, 1
    v_fma_mix_f32 v36, s37, v118, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v118, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v119, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v119, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v118, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v118, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v119, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v119, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v118, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v118, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v119, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v119, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v118, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v118, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v119, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v119, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv1:
    s_cmp_lt_u32 s36, 2
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 2
    s_cbranch_scc1 .Lpv2
    v_readlane_b32 s37, v8, 2
    v_readlane_b32 s38, v9, 2
    v_readlane_b32 s39, v10, 2
    v_readlane_b32 s40, v11, 2
    v_fma_mix_f32 v36, s37, v120, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v120, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v121, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v121, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v120, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v120, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v121, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v121, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v120, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v120, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v121, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v121, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v120, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v120, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v121, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v121, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv2:
    s_cmp_lt_u32 s36, 3
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 3
    s_cbranch_scc1 .Lpv3
    v_readlane_b32 s37, v8, 3
    v_readlane_b32 s38, v9, 3
    v_readlane_b32 s39, v10, 3
    v_readlane_b32 s40, v11, 3
    v_fma_mix_f32 v36, s37, v122, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v122, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v123, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v123, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v122, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v122, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v123, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v123, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v122, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v122, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v123, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v123, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v122, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v122, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v123, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v123, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv3:
    s_cmp_lt_u32 s36, 4
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 4
    s_cbranch_scc1 .Lpv4
    v_readlane_b32 s37, v8, 4
    v_readlane_b32 s38, v9, 4
    v_readlane_b32 s39, v10, 4
    v_readlane_b32 s40, v11, 4
    v_fma_mix_f32 v36, s37, v124, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v124, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v125, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v125, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v124, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v124, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v125, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v125, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v124, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v124, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v125, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v125, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v124, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v124, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v125, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v125, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv4:
    s_cmp_lt_u32 s36, 5
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 5
    s_cbranch_scc1 .Lpv5
    v_readlane_b32 s37, v8, 5
    v_readlane_b32 s38, v9, 5
    v_readlane_b32 s39, v10, 5
    v_readlane_b32 s40, v11, 5
    v_fma_mix_f32 v36, s37, v126, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v126, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v127, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v127, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v126, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v126, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v127, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v127, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v126, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v126, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v127, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v127, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v126, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v126, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v127, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v127, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv5:
    s_cmp_lt_u32 s36, 6
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 6
    s_cbranch_scc1 .Lpv6
    v_readlane_b32 s37, v8, 6
    v_readlane_b32 s38, v9, 6
    v_readlane_b32 s39, v10, 6
    v_readlane_b32 s40, v11, 6
    v_fma_mix_f32 v36, s37, v128, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v128, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v129, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v129, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v128, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v128, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v129, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v129, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v128, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v128, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v129, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v129, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v128, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v128, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v129, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v129, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv6:
    s_cmp_lt_u32 s36, 7
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 7
    s_cbranch_scc1 .Lpv7
    v_readlane_b32 s37, v8, 7
    v_readlane_b32 s38, v9, 7
    v_readlane_b32 s39, v10, 7
    v_readlane_b32 s40, v11, 7
    v_fma_mix_f32 v36, s37, v130, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v130, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v131, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v131, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v130, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v130, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v131, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v131, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v130, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v130, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v131, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v131, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v130, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v130, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v131, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v131, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv7:
    s_cmp_lt_u32 s36, 8
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 8
    s_cbranch_scc1 .Lpv8
    v_readlane_b32 s37, v8, 8
    v_readlane_b32 s38, v9, 8
    v_readlane_b32 s39, v10, 8
    v_readlane_b32 s40, v11, 8
    v_fma_mix_f32 v36, s37, v132, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v132, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v133, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v133, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v132, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v132, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v133, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v133, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v132, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v132, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v133, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v133, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v132, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v132, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v133, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v133, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv8:
    s_cmp_lt_u32 s36, 9
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 9
    s_cbranch_scc1 .Lpv9
    v_readlane_b32 s37, v8, 9
    v_readlane_b32 s38, v9, 9
    v_readlane_b32 s39, v10, 9
    v_readlane_b32 s40, v11, 9
    v_fma_mix_f32 v36, s37, v134, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v134, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v135, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v135, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v134, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v134, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v135, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v135, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v134, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v134, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v135, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v135, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v134, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v134, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v135, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v135, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv9:
    s_cmp_lt_u32 s36, 10
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 10
    s_cbranch_scc1 .Lpv10
    v_readlane_b32 s37, v8, 10
    v_readlane_b32 s38, v9, 10
    v_readlane_b32 s39, v10, 10
    v_readlane_b32 s40, v11, 10
    v_fma_mix_f32 v36, s37, v136, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v136, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v137, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v137, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v136, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v136, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v137, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v137, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v136, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v136, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v137, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v137, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v136, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v136, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v137, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v137, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv10:
    s_cmp_lt_u32 s36, 11
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 11
    s_cbranch_scc1 .Lpv11
    v_readlane_b32 s37, v8, 11
    v_readlane_b32 s38, v9, 11
    v_readlane_b32 s39, v10, 11
    v_readlane_b32 s40, v11, 11
    v_fma_mix_f32 v36, s37, v138, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v138, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v139, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v139, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v138, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v138, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v139, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v139, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v138, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v138, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v139, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v139, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v138, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v138, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v139, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v139, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv11:
    s_cmp_lt_u32 s36, 12
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 12
    s_cbranch_scc1 .Lpv12
    v_readlane_b32 s37, v8, 12
    v_readlane_b32 s38, v9, 12
    v_readlane_b32 s39, v10, 12
    v_readlane_b32 s40, v11, 12
    v_fma_mix_f32 v36, s37, v140, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v140, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v141, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v141, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v140, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v140, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v141, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v141, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v140, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v140, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v141, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v141, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v140, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v140, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v141, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v141, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv12:
    s_cmp_lt_u32 s36, 13
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 13
    s_cbranch_scc1 .Lpv13
    v_readlane_b32 s37, v8, 13
    v_readlane_b32 s38, v9, 13
    v_readlane_b32 s39, v10, 13
    v_readlane_b32 s40, v11, 13
    v_fma_mix_f32 v36, s37, v142, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v142, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v143, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v143, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v142, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v142, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v143, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v143, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v142, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v142, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v143, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v143, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v142, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v142, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v143, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v143, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv13:
    s_cmp_lt_u32 s36, 14
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 14
    s_cbranch_scc1 .Lpv14
    v_readlane_b32 s37, v8, 14
    v_readlane_b32 s38, v9, 14
    v_readlane_b32 s39, v10, 14
    v_readlane_b32 s40, v11, 14
    v_fma_mix_f32 v36, s37, v144, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v144, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v145, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v145, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v144, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v144, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v145, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v145, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v144, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v144, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v145, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v145, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v144, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v144, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v145, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v145, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv14:
    s_cmp_lt_u32 s36, 15
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 15
    s_cbranch_scc1 .Lpv15
    v_readlane_b32 s37, v8, 15
    v_readlane_b32 s38, v9, 15
    v_readlane_b32 s39, v10, 15
    v_readlane_b32 s40, v11, 15
    v_fma_mix_f32 v36, s37, v146, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v146, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v147, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v147, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v146, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v146, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v147, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v147, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v146, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v146, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v147, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v147, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v146, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v146, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v147, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v147, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv15:
    s_cmp_lt_u32 s36, 16
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 16
    s_cbranch_scc1 .Lpv16
    v_readlane_b32 s37, v8, 16
    v_readlane_b32 s38, v9, 16
    v_readlane_b32 s39, v10, 16
    v_readlane_b32 s40, v11, 16
    v_fma_mix_f32 v36, s37, v148, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v148, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v149, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v149, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v148, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v148, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v149, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v149, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v148, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v148, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v149, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v149, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v148, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v148, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v149, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v149, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv16:
    s_cmp_lt_u32 s36, 17
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 17
    s_cbranch_scc1 .Lpv17
    v_readlane_b32 s37, v8, 17
    v_readlane_b32 s38, v9, 17
    v_readlane_b32 s39, v10, 17
    v_readlane_b32 s40, v11, 17
    v_fma_mix_f32 v36, s37, v150, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v150, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v151, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v151, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v150, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v150, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v151, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v151, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v150, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v150, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v151, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v151, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v150, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v150, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v151, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v151, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv17:
    s_cmp_lt_u32 s36, 18
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 18
    s_cbranch_scc1 .Lpv18
    v_readlane_b32 s37, v8, 18
    v_readlane_b32 s38, v9, 18
    v_readlane_b32 s39, v10, 18
    v_readlane_b32 s40, v11, 18
    v_fma_mix_f32 v36, s37, v152, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v152, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v153, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v153, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v152, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v152, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v153, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v153, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v152, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v152, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v153, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v153, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v152, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v152, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v153, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v153, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv18:
    s_cmp_lt_u32 s36, 19
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 19
    s_cbranch_scc1 .Lpv19
    v_readlane_b32 s37, v8, 19
    v_readlane_b32 s38, v9, 19
    v_readlane_b32 s39, v10, 19
    v_readlane_b32 s40, v11, 19
    v_fma_mix_f32 v36, s37, v154, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v154, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v155, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v155, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v154, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v154, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v155, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v155, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v154, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v154, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v155, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v155, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v154, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v154, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v155, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v155, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv19:
    s_cmp_lt_u32 s36, 20
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 20
    s_cbranch_scc1 .Lpv20
    v_readlane_b32 s37, v8, 20
    v_readlane_b32 s38, v9, 20
    v_readlane_b32 s39, v10, 20
    v_readlane_b32 s40, v11, 20
    v_fma_mix_f32 v36, s37, v156, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v156, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v157, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v157, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v156, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v156, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v157, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v157, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v156, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v156, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v157, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v157, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v156, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v156, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v157, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v157, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv20:
    s_cmp_lt_u32 s36, 21
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 21
    s_cbranch_scc1 .Lpv21
    v_readlane_b32 s37, v8, 21
    v_readlane_b32 s38, v9, 21
    v_readlane_b32 s39, v10, 21
    v_readlane_b32 s40, v11, 21
    v_fma_mix_f32 v36, s37, v158, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v158, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v159, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v159, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v158, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v158, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v159, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v159, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v158, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v158, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v159, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v159, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v158, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v158, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v159, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v159, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv21:
    s_cmp_lt_u32 s36, 22
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 22
    s_cbranch_scc1 .Lpv22
    v_readlane_b32 s37, v8, 22
    v_readlane_b32 s38, v9, 22
    v_readlane_b32 s39, v10, 22
    v_readlane_b32 s40, v11, 22
    v_fma_mix_f32 v36, s37, v160, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v160, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v161, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v161, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v160, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v160, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v161, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v161, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v160, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v160, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v161, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v161, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v160, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v160, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v161, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v161, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv22:
    s_cmp_lt_u32 s36, 23
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 23
    s_cbranch_scc1 .Lpv23
    v_readlane_b32 s37, v8, 23
    v_readlane_b32 s38, v9, 23
    v_readlane_b32 s39, v10, 23
    v_readlane_b32 s40, v11, 23
    v_fma_mix_f32 v36, s37, v162, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v162, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v163, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v163, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v162, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v162, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v163, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v163, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v162, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v162, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v163, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v163, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v162, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v162, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v163, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v163, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv23:
    s_cmp_lt_u32 s36, 24
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 24
    s_cbranch_scc1 .Lpv24
    v_readlane_b32 s37, v8, 24
    v_readlane_b32 s38, v9, 24
    v_readlane_b32 s39, v10, 24
    v_readlane_b32 s40, v11, 24
    v_fma_mix_f32 v36, s37, v164, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v164, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v165, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v165, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v164, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v164, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v165, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v165, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v164, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v164, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v165, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v165, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v164, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v164, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v165, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v165, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv24:
    s_cmp_lt_u32 s36, 25
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 25
    s_cbranch_scc1 .Lpv25
    v_readlane_b32 s37, v8, 25
    v_readlane_b32 s38, v9, 25
    v_readlane_b32 s39, v10, 25
    v_readlane_b32 s40, v11, 25
    v_fma_mix_f32 v36, s37, v166, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v166, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v167, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v167, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v166, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v166, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v167, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v167, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v166, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v166, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v167, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v167, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v166, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v166, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v167, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v167, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv25:
    s_cmp_lt_u32 s36, 26
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 26
    s_cbranch_scc1 .Lpv26
    v_readlane_b32 s37, v8, 26
    v_readlane_b32 s38, v9, 26
    v_readlane_b32 s39, v10, 26
    v_readlane_b32 s40, v11, 26
    v_fma_mix_f32 v36, s37, v168, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v168, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v169, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v169, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v168, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v168, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v169, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v169, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v168, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v168, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v169, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v169, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v168, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v168, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v169, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v169, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv26:
    s_cmp_lt_u32 s36, 27
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 27
    s_cbranch_scc1 .Lpv27
    v_readlane_b32 s37, v8, 27
    v_readlane_b32 s38, v9, 27
    v_readlane_b32 s39, v10, 27
    v_readlane_b32 s40, v11, 27
    v_fma_mix_f32 v36, s37, v170, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v170, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v171, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v171, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v170, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v170, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v171, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v171, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v170, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v170, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v171, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v171, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v170, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v170, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v171, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v171, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv27:
    s_cmp_lt_u32 s36, 28
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 28
    s_cbranch_scc1 .Lpv28
    v_readlane_b32 s37, v8, 28
    v_readlane_b32 s38, v9, 28
    v_readlane_b32 s39, v10, 28
    v_readlane_b32 s40, v11, 28
    v_fma_mix_f32 v36, s37, v172, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v172, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v173, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v173, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v172, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v172, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v173, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v173, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v172, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v172, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v173, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v173, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v172, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v172, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v173, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v173, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv28:
    s_cmp_lt_u32 s36, 29
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 29
    s_cbranch_scc1 .Lpv29
    v_readlane_b32 s37, v8, 29
    v_readlane_b32 s38, v9, 29
    v_readlane_b32 s39, v10, 29
    v_readlane_b32 s40, v11, 29
    v_fma_mix_f32 v36, s37, v174, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v174, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v175, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v175, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v174, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v174, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v175, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v175, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v174, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v174, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v175, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v175, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v174, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v174, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v175, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v175, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv29:
    s_cmp_lt_u32 s36, 30
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 30
    s_cbranch_scc1 .Lpv30
    v_readlane_b32 s37, v8, 30
    v_readlane_b32 s38, v9, 30
    v_readlane_b32 s39, v10, 30
    v_readlane_b32 s40, v11, 30
    v_fma_mix_f32 v36, s37, v176, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v176, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v177, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v177, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v176, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v176, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v177, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v177, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v176, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v176, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v177, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v177, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v176, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v176, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v177, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v177, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv30:
    s_cmp_lt_u32 s36, 31
    s_cbranch_scc1 .Lpv_done
    s_cmp_gt_u32 s35, 31
    s_cbranch_scc1 .Lpv31
    v_readlane_b32 s37, v8, 31
    v_readlane_b32 s38, v9, 31
    v_readlane_b32 s39, v10, 31
    v_readlane_b32 s40, v11, 31
    v_fma_mix_f32 v36, s37, v178, v36 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v37, s37, v178, v37 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v38, s37, v179, v38 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v39, s37, v179, v39 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v40, s38, v178, v40 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v41, s38, v178, v41 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v42, s38, v179, v42 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v43, s38, v179, v43 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v44, s39, v178, v44 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v45, s39, v178, v45 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v46, s39, v179, v46 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v47, s39, v179, v47 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v48, s40, v178, v48 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v49, s40, v178, v49 op_sel:[0,1,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v50, s40, v179, v50 op_sel:[0,0,0] op_sel_hi:[0,1,0]
    v_fma_mix_f32 v51, s40, v179, v51 op_sel:[0,1,0] op_sel_hi:[0,1,0]
.Lpv31:
.Lpv_done:
    s_add_u32 s27, s27, 32
    s_cmp_le_u32 s27, s26
    s_cbranch_scc1 .Ltile
    v_lshlrev_b32_e32 v4, 4, v3
    global_store_b128 v4, v[36:39], s[4:5] offset:0
    global_store_b128 v4, v[40:43], s[4:5] offset:512
    global_store_b128 v4, v[44:47], s[4:5] offset:1024
    global_store_b128 v4, v[48:51], s[4:5] offset:1536
.Lwrite_ml:
    v_and_b32_e32 v5, 31, v0
    v_cmp_eq_u32_e32 vcc_lo, 0, v5
    s_and_saveexec_b32 s28, vcc_lo
    v_mov_b32_e32 v6, 0
    v_mov_b32_e32 v12, v28
    v_mov_b32_e32 v13, v32
    global_store_b64 v6, v[12:13], s[18:19] offset:0
    v_mov_b32_e32 v12, v29
    v_mov_b32_e32 v13, v33
    global_store_b64 v6, v[12:13], s[18:19] offset:8
    v_mov_b32_e32 v12, v30
    v_mov_b32_e32 v13, v34
    global_store_b64 v6, v[12:13], s[18:19] offset:16
    v_mov_b32_e32 v12, v31
    v_mov_b32_e32 v13, v35
    global_store_b64 v6, v[12:13], s[18:19] offset:24
    s_endpgm
.Lk_gqa_dsk_s1_end:
.size k_gqa_dsk_s1, .Lk_gqa_dsk_s1_end-k_gqa_dsk_s1

.rodata
.p2align 6
.amdhsa_kernel k_gqa_dsk_s1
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
    .amdhsa_next_free_vgpr 180
    .amdhsa_next_free_sgpr 76
.end_amdhsa_kernel
