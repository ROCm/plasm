// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// gfx1250 Wave32 (waves_per_wg=4). Wave 3 index_h32: VOPD dual ReLU + full cross-row Q/QS/W prefetch + zero-stall xcnt.
.text
.p2align 8
.globl k_dsv41_index_h32
.type k_dsv41_index_h32,@function
k_dsv41_index_h32:
    s_mov_b64 s[52:53], 0
    v_nop
    global_prefetch_b8 v0, s[52:53] scope:SCOPE_SE
    s_load_b128 s[4:7], s[0:1], 0
    v_readfirstlane_b32 s3, v0
    s_lshr_b32 s3, s3, 5
    s_wait_alu depctr_vm_vsrc(0)
    v_and_b32_e32 v0, 31, v0
    s_lshl_b32 s2, ttmp9, 2
    s_or_b32 s2, s2, s3
    v_and_b32_e32 v1, 15, v0
    v_and_b32_e32 v2, 7, v0
    v_lshrrev_b32_e32 v3, 4, v0
    v_lshlrev_b32_e32 v8, 6, v1
    v_lshlrev_b32_e32 v4, 4, v3
    v_add_nc_u32_e32 v8, v4, v8
    v_lshlrev_b32_e32 v9, 2, v0
    v_lshlrev_b32_e32 v10, 5, v3
    v_lshrrev_b32_e32 v11, 3, v0
    v_lshlrev_b32_e32 v11, 2, v11
    s_wait_kmcnt 0
    s_lshr_b32 s3, s2, s6
    s_and_b32 s2, s2, s7
    s_mul_i32 s3, s3, 96
    s_add_u32 s4, s4, s3
    s_addc_u32 s5, s5, 0
    s_load_b256 s[8:15], s[4:5], 0
    s_load_b256 s[16:23], s[4:5], 32
    s_load_b256 s[24:31], s[4:5], 64
    s_lshl_b32 s3, s2, 5
    s_lshl_b32 s50, s2, 8
    s_lshl_b32 s51, s2, 3
    s_mov_b32 s49, 0xff800000
    v_add_nc_u32_e32 v11, s3, v11
    s_wait_kmcnt 0
    s_wait_xcnt 0
    s_cmp_ge_u32 s51, s28
    s_cbranch_scc1 .Ldone
    s_cmp_eq_u32 s26, 0
    s_cbranch_scc1 .Ldone
    s_load_b256 s[40:47], s[18:19], s3
    s_add_u32 s20, s20, s50
    s_addc_u32 s21, s21, 0
    // Prefetch Row 0 row_ends + Q/QS/W while tile descriptors return
    s_load_b32 s48, s[22:23], 0
    s_wait_alu depctr_va_vdst(0)
    global_load_b128 v[16:19], v8, s[8:9]
    global_load_b128 v[20:23], v8, s[8:9] offset:32
    global_load_b128 v[24:27], v8, s[8:9] offset:1024
    global_load_b128 v[28:31], v8, s[8:9] offset:1056
    global_load_b32 v100, v9, s[10:11]
    global_load_b128 v[64:67], v10, s[12:13]
    global_load_b128 v[68:71], v10, s[12:13] offset:16
    global_load_b128 v[72:75], v10, s[12:13] offset:64
    global_load_b128 v[76:79], v10, s[12:13] offset:80
    s_or_b32 s4, s24, s25
    s_cbranch_scc0 .Ldense
    s_load_b256 s[32:39], s[24:25], s3
    s_branch .Lgroups
.Ldense:
    .irp i,0,1,2,3,4,5,6,7
    s_add_u32 s[32+\i], s51, \i
    .endr
.Lgroups:
    s_wait_kmcnt 0
    s_add_u32 s4, s51, 8
    s_cmp_ge_u32 s28, s4
    s_cbranch_scc1 .Lvalid
    .irp i,0,1,2,3,4,5,6,7
    s_add_u32 s4, s51, \i
    s_cmp_lt_u32 s4, s28
    s_cselect_b32 s[32+\i], s[32+\i], -1
    .endr
.Lvalid:
    .irp j,0,1,2,3
    v_cmp_lt_u32_e32 vcc_lo, 7, v1
    v_mov_b32_e32 v5, s[41+2*\j]
    v_cndmask_b32_e32 v5, s[40+2*\j], v5, vcc_lo
    v_mov_b32_e32 v[12+\j], s[33+2*\j]
    v_cndmask_b32_e32 v[12+\j], s[32+2*\j], v[12+\j], vcc_lo
    v_lshlrev_b32_e32 v[12+\j], 3, v[12+\j]
    v_or_b32_e32 v[12+\j], v2, v[12+\j]
    v_lshlrev_b32_e32 v5, 3, v5
    v_or_b32_e32 v5, v2, v5
    .set va,80+4*\j
    v_mad_u64_u32 v[va:va+1], vcc_lo, v5, 4, s[16:17]
    s_wait_alu depctr_va_vdst(0)
    global_load_b32 v[96+\j], v[va:va+1], off
    v_mad_u64_u32 v[va+2:va+3], vcc_lo, v5, 64, s[14:15]
    v_add_co_u32 v[va+2], vcc_lo, v4, v[va+2]
    v_add_co_ci_u32_e32 v[va+3], vcc_lo, 0, v[va+3], vcc_lo
    s_wait_alu depctr_va_vdst(0)
    global_load_b128 v[32+8*\j:35+8*\j], v[va+2:va+3], off
    global_load_b128 v[36+8*\j:39+8*\j], v[va+2:va+3], off offset:32
    .endr
    v_permlane16_swap_b32 v12, v13
    v_permlane16_swap_b32 v14, v15
    s_wait_xcnt 0
    .macro score_dot j, base
    v_wmma_scale_f32_32x16x128_f4 v[\base:\base+15], v[16:31], v[32+8*\j:39+8*\j], 0, v100, v[96+\j]
    .endm

.Lr0_body:
    s_wait_kmcnt 0
    s_wait_loadcnt 6
    score_dot 0,80
    score_dot 1,112
    v_nop
    v_nop
    v_nop
    // j = 0
    .set acc,80
    .irp i,0,2,4,6,8,10,12,14
    v_dual_max_num_f32 v[acc+\i], 0, v[acc+\i] :: v_dual_max_num_f32 v[acc+\i+1], 0, v[acc+\i+1]
    .endr
    v_pk_mul_f32 v[104:105], v[acc:acc+1], v[64:65]
    v_pk_mul_f32 v[106:107], v[acc+2:acc+3], v[66:67]
    .irp i,4,6,8,10,12,14
    v_pk_fma_f32 v[104+(\i%4):105+(\i%4)], v[acc+\i:acc+\i+1], v[64+\i:65+\i], v[104+(\i%4):105+(\i%4)]
    .endr
    s_wait_loadcnt 3
    score_dot 2,acc
    v_pk_add_f32 v[104:105], v[104:105], v[106:107]
    v_add_f32_e32 v108, v104, v105
    // j = 1
    .set acc,112
    .irp i,0,2,4,6,8,10,12,14
    v_dual_max_num_f32 v[acc+\i], 0, v[acc+\i] :: v_dual_max_num_f32 v[acc+\i+1], 0, v[acc+\i+1]
    .endr
    v_pk_mul_f32 v[104:105], v[acc:acc+1], v[64:65]
    v_pk_mul_f32 v[106:107], v[acc+2:acc+3], v[66:67]
    .irp i,4,6,8,10,12,14
    v_pk_fma_f32 v[104+(\i%4):105+(\i%4)], v[acc+\i:acc+\i+1], v[64+\i:65+\i], v[104+(\i%4):105+(\i%4)]
    .endr
    s_wait_loadcnt 0
    score_dot 3,acc
    v_pk_add_f32 v[104:105], v[104:105], v[106:107]
    v_add_f32_e32 v109, v104, v105
    // j = 2
    .set acc,80
    .irp i,0,2,4,6,8,10,12,14
    v_dual_max_num_f32 v[acc+\i], 0, v[acc+\i] :: v_dual_max_num_f32 v[acc+\i+1], 0, v[acc+\i+1]
    .endr
    v_pk_mul_f32 v[104:105], v[acc:acc+1], v[64:65]
    v_pk_mul_f32 v[106:107], v[acc+2:acc+3], v[66:67]
    .irp i,4,6,8,10,12,14
    v_pk_fma_f32 v[104+(\i%4):105+(\i%4)], v[acc+\i:acc+\i+1], v[64+\i:65+\i], v[104+(\i%4):105+(\i%4)]
    .endr
    v_pk_add_f32 v[104:105], v[104:105], v[106:107]
    v_add_f32_e32 v110, v104, v105
    // Prefetch next row's row_ends + Q + QS (score_dot 3 finished reading v[16:31]/v100 ~20 cycles ago.)
    s_cmp_gt_u32 s26, 1
    s_cbranch_scc0 .Lr0_no_q
    s_add_u32 s8, s8, 2048
    s_addc_u32 s9, s9, 0
    s_add_u32 s10, s10, 128
    s_addc_u32 s11, s11, 0
    s_add_u32 s22, s22, 4
    s_addc_u32 s23, s23, 0
    s_load_b32 s54, s[22:23], 0
    global_load_b128 v[16:19], v8, s[8:9]
    global_load_b128 v[20:23], v8, s[8:9] offset:32
    global_load_b128 v[24:27], v8, s[8:9] offset:1024
    global_load_b128 v[28:31], v8, s[8:9] offset:1056
    global_load_b32 v100, v9, s[10:11]
.Lr0_no_q:
    // j = 3
    .set acc,112
    .irp i,0,2,4,6,8,10,12,14
    v_dual_max_num_f32 v[acc+\i], 0, v[acc+\i] :: v_dual_max_num_f32 v[acc+\i+1], 0, v[acc+\i+1]
    .endr
    v_pk_mul_f32 v[104:105], v[acc:acc+1], v[64:65]
    v_pk_mul_f32 v[106:107], v[acc+2:acc+3], v[66:67]
    .irp i,4,6,8,10,12,14
    v_pk_fma_f32 v[104+(\i%4):105+(\i%4)], v[acc+\i:acc+\i+1], v[64+\i:65+\i], v[104+(\i%4):105+(\i%4)]
    .endr
    // Prefetch next row's 4 W loads (v[64:79] dead after j=3 fma.)
    s_cmp_gt_u32 s26, 1
    s_cbranch_scc0 .Lr0_no_w
    s_add_u32 s12, s12, 128
    s_addc_u32 s13, s13, 0
    s_wait_alu depctr_va_vdst(0)
    global_load_b128 v[64:67], v10, s[12:13]
    global_load_b128 v[68:71], v10, s[12:13] offset:16
    global_load_b128 v[72:75], v10, s[12:13] offset:64
    global_load_b128 v[76:79], v10, s[12:13] offset:80
.Lr0_no_w:
    v_pk_add_f32 v[104:105], v[104:105], v[106:107]
    v_add_f32_e32 v111, v104, v105
    v_permlane16_swap_b32 v108, v109
    v_permlane16_swap_b32 v110, v111
    s_mov_b64 s[56:57], s[20:21]
    .irp j,0,2
    v_add_f32_e32 v[108+\j], v[108+\j], v[109+\j]
    v_cmp_gt_u32_e32 vcc_lo, s48, v[12+\j]
    v_cndmask_b32_e32 v[108+\j], s49, v[108+\j], vcc_lo
    s_wait_alu depctr_va_vdst(0)
    global_store_b32 v9, v[108+\j], s[56:57] offset:(64*\j)
    .endr
    s_add_u32 s20, s20, s27
    s_addc_u32 s21, s21, 0
    s_or_b32 s4, s30, s31
    s_cbranch_scc0 .Lr0_next
    v_dual_mov_b32 v104, v108 :: v_dual_mov_b32 v105, v110
    s_nop 0
    .irp bit,1,2,4
    v_max_f32_dpp v104, v104, v104 row_xmask:\bit row_mask:0xf bank_mask:0xf
    v_max_f32_dpp v105, v105, v105 row_xmask:\bit row_mask:0xf bank_mask:0xf
    s_nop 0
    .endr
    s_mov_b64 s[58:59], s[30:31]
    s_wait_xcnt 0
    s_mov_b32 exec_lo, 0x01010101
    s_wait_alu depctr_va_vdst(0)
    global_store_b32 v11, v104, s[58:59]
    global_store_b32 v11, v105, s[58:59] offset:16
    s_wait_xcnt 0
    s_mov_b32 exec_lo, -1
    s_add_u32 s30, s30, s29
    s_addc_u32 s31, s31, 0
.Lr0_next:
    s_sub_u32 s26, s26, 1
    s_cmp_lg_u32 s26, 0
    s_cbranch_scc0 .Ldone
    s_wait_kmcnt 0
    s_mov_b32 s48, s54
    s_wait_loadcnt 4


.Lrn_body:

    score_dot 0,80
    score_dot 1,112
    v_nop
    v_nop
    v_nop
    // j = 0
    .set acc,80
    .irp i,0,2,4,6,8,10,12,14
    v_dual_max_num_f32 v[acc+\i], 0, v[acc+\i] :: v_dual_max_num_f32 v[acc+\i+1], 0, v[acc+\i+1]
    .endr
    s_wait_loadcnt 0
    s_wait_alu depctr_vm_vsrc(0)
    v_pk_mul_f32 v[104:105], v[acc:acc+1], v[64:65]
    v_pk_mul_f32 v[106:107], v[acc+2:acc+3], v[66:67]
    .irp i,4,6,8,10,12,14
    v_pk_fma_f32 v[104+(\i%4):105+(\i%4)], v[acc+\i:acc+\i+1], v[64+\i:65+\i], v[104+(\i%4):105+(\i%4)]
    .endr
    score_dot 2,acc
    v_pk_add_f32 v[104:105], v[104:105], v[106:107]
    s_wait_xcnt 0
    v_add_f32_e32 v108, v104, v105
    // j = 1
    .set acc,112
    .irp i,0,2,4,6,8,10,12,14
    v_dual_max_num_f32 v[acc+\i], 0, v[acc+\i] :: v_dual_max_num_f32 v[acc+\i+1], 0, v[acc+\i+1]
    .endr
    v_pk_mul_f32 v[104:105], v[acc:acc+1], v[64:65]
    v_pk_mul_f32 v[106:107], v[acc+2:acc+3], v[66:67]
    .irp i,4,6,8,10,12,14
    v_pk_fma_f32 v[104+(\i%4):105+(\i%4)], v[acc+\i:acc+\i+1], v[64+\i:65+\i], v[104+(\i%4):105+(\i%4)]
    .endr
    score_dot 3,acc
    v_pk_add_f32 v[104:105], v[104:105], v[106:107]
    v_add_f32_e32 v109, v104, v105
    // j = 2
    .set acc,80
    .irp i,0,2,4,6,8,10,12,14
    v_dual_max_num_f32 v[acc+\i], 0, v[acc+\i] :: v_dual_max_num_f32 v[acc+\i+1], 0, v[acc+\i+1]
    .endr
    v_pk_mul_f32 v[104:105], v[acc:acc+1], v[64:65]
    v_pk_mul_f32 v[106:107], v[acc+2:acc+3], v[66:67]
    .irp i,4,6,8,10,12,14
    v_pk_fma_f32 v[104+(\i%4):105+(\i%4)], v[acc+\i:acc+\i+1], v[64+\i:65+\i], v[104+(\i%4):105+(\i%4)]
    .endr
    v_pk_add_f32 v[104:105], v[104:105], v[106:107]
    v_add_f32_e32 v110, v104, v105
    // Prefetch next row's row_ends + Q + QS (score_dot 3 finished reading v[16:31]/v100 ~20 cycles ago.)
    s_cmp_gt_u32 s26, 1
    s_cbranch_scc0 .Lrn_no_q
    s_add_u32 s8, s8, 2048
    s_addc_u32 s9, s9, 0
    s_add_u32 s10, s10, 128
    s_addc_u32 s11, s11, 0
    s_add_u32 s22, s22, 4
    s_addc_u32 s23, s23, 0
    s_load_b32 s54, s[22:23], 0
    global_load_b128 v[16:19], v8, s[8:9]
    global_load_b128 v[20:23], v8, s[8:9] offset:32
    global_load_b128 v[24:27], v8, s[8:9] offset:1024
    global_load_b128 v[28:31], v8, s[8:9] offset:1056
    global_load_b32 v100, v9, s[10:11]
.Lrn_no_q:
    // j = 3
    .set acc,112
    .irp i,0,2,4,6,8,10,12,14
    v_dual_max_num_f32 v[acc+\i], 0, v[acc+\i] :: v_dual_max_num_f32 v[acc+\i+1], 0, v[acc+\i+1]
    .endr
    v_pk_mul_f32 v[104:105], v[acc:acc+1], v[64:65]
    v_pk_mul_f32 v[106:107], v[acc+2:acc+3], v[66:67]
    .irp i,4,6,8,10,12,14
    v_pk_fma_f32 v[104+(\i%4):105+(\i%4)], v[acc+\i:acc+\i+1], v[64+\i:65+\i], v[104+(\i%4):105+(\i%4)]
    .endr
    // Prefetch next row's 4 W loads (v[64:79] dead after j=3 fma.)
    s_cmp_gt_u32 s26, 1
    s_cbranch_scc0 .Lrn_no_w
    s_add_u32 s12, s12, 128
    s_addc_u32 s13, s13, 0
    s_wait_alu depctr_va_vdst(0)
    global_load_b128 v[64:67], v10, s[12:13]
    global_load_b128 v[68:71], v10, s[12:13] offset:16
    global_load_b128 v[72:75], v10, s[12:13] offset:64
    global_load_b128 v[76:79], v10, s[12:13] offset:80
.Lrn_no_w:
    v_pk_add_f32 v[104:105], v[104:105], v[106:107]
    v_add_f32_e32 v111, v104, v105
    v_permlane16_swap_b32 v108, v109
    v_permlane16_swap_b32 v110, v111
    s_mov_b64 s[56:57], s[20:21]
    .irp j,0,2
    v_add_f32_e32 v[108+\j], v[108+\j], v[109+\j]
    v_cmp_gt_u32_e32 vcc_lo, s48, v[12+\j]
    v_cndmask_b32_e32 v[108+\j], s49, v[108+\j], vcc_lo
    s_wait_alu depctr_va_vdst(0)
    global_store_b32 v9, v[108+\j], s[56:57] offset:(64*\j)
    .endr
    s_add_u32 s20, s20, s27
    s_addc_u32 s21, s21, 0
    s_or_b32 s4, s30, s31
    s_cbranch_scc0 .Lrn_next
    v_dual_mov_b32 v104, v108 :: v_dual_mov_b32 v105, v110
    s_nop 0
    .irp bit,1,2,4
    v_max_f32_dpp v104, v104, v104 row_xmask:\bit row_mask:0xf bank_mask:0xf
    v_max_f32_dpp v105, v105, v105 row_xmask:\bit row_mask:0xf bank_mask:0xf
    s_nop 0
    .endr
    s_mov_b64 s[58:59], s[30:31]
    s_wait_xcnt 0
    s_mov_b32 exec_lo, 0x01010101
    s_wait_alu depctr_va_vdst(0)
    global_store_b32 v11, v104, s[58:59]
    global_store_b32 v11, v105, s[58:59] offset:16
    s_wait_xcnt 0
    s_mov_b32 exec_lo, -1
    s_add_u32 s30, s30, s29
    s_addc_u32 s31, s31, 0
.Lrn_next:
    s_sub_u32 s26, s26, 1
    s_cmp_lg_u32 s26, 0
    s_cbranch_scc0 .Ldone
    s_wait_kmcnt 0
    s_mov_b32 s48, s54
    s_wait_loadcnt 4

    s_branch .Lrn_body
.Ldone:
    s_endpgm
.size k_dsv41_index_h32,.-k_dsv41_index_h32

.Lend_score:
.section .rodata,"a",@progbits
.p2align 6
.amdhsa_kernel k_dsv41_index_h32
    .amdhsa_group_segment_fixed_size 0
    .amdhsa_private_segment_fixed_size 0
    .amdhsa_kernarg_size 16
    .amdhsa_user_sgpr_kernarg_segment_ptr 1
    .amdhsa_wavefront_size32 1
    .amdhsa_system_sgpr_workgroup_id_x 1
    .amdhsa_system_vgpr_workitem_id 0
    .amdhsa_next_free_vgpr 128
    .amdhsa_next_free_sgpr 64
    .amdhsa_reserve_vcc 1
    .amdhsa_float_denorm_mode_32 3
    .amdhsa_float_denorm_mode_16_64 3
    .amdhsa_memory_ordered 1
    .amdhsa_forward_progress 1
    .amdhsa_inst_pref_size instprefsize(.Lend_score-k_dsv41_index_h32)
.end_amdhsa_kernel
