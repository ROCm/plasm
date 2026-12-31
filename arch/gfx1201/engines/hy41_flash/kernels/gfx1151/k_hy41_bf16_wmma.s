// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// ============================================================================
// gfx1151/k_hy41_bf16_wmma.s - Native RDNA3.5 (gfx1151) Batched BF16 WMMA GEMM
// Exact ABI & numerical sibling of k_hy41_bf16_wmma.asm (BM=32 x BN=64 x BK=32)
// ============================================================================
.amdgcn_target "amdgcn-amd-amdhsa--gfx1151"
.text
.globl k_hy41_bf16_wmma
.p2align 8
.type k_hy41_bf16_wmma,@function

.macro BF16_PACK_RNE vdst, vlo, vhi, vt0, vt1
    v_bfe_u32            \vt0, \vlo, 16, 1
    v_bfe_u32            \vt1, \vhi, 16, 1
    v_add_nc_u32_e32     \vlo, s48, \vlo
    v_add_nc_u32_e32     \vhi, s48, \vhi
    v_add_nc_u32_e32     \vlo, \vt0, \vlo
    v_add_nc_u32_e32     \vhi, \vt1, \vhi
    v_perm_b32           \vdst, \vhi, \vlo, v58
.endm

.macro BF16_SIGMOID vdst, vsrc, vtmp
    v_mul_f32_e32        \vtmp, 0xBFB8AA3B, \vsrc
    v_exp_f32_e32        \vtmp, \vtmp
    v_add_f32_e32        \vtmp, 1.0, \vtmp
    v_rcp_f32_e32        \vdst, \vtmp
.endm

k_hy41_bf16_wmma:
    // s2 is already tgid_x (.amdhsa_user_sgpr_count=2, system_sgpr_workgroup_id_x=1)
    s_load_b256          s[4:11],  s[0:1], 0x0      // y, x, w, bias
    s_load_b256          s[12:19], s[0:1], 0x20     // gate, M, N, K, G, x_rs, x_gs
    s_load_b128          s[20:23], s[0:1], 0x40     // y_rs, y_gs, w_gs, rsv
    s_waitcnt            lgkmcnt(0)

    s_cmp_eq_u32         s18, 0
    s_cbranch_scc0       .Lxrs_ok
    s_lshl_b32           s18, s16, 2
.Lxrs_ok:
    s_cmp_eq_u32         s20, 0
    s_cbranch_scc0       .Lyrs_ok
    s_lshl_b32           s20, s15, 2
.Lyrs_ok:

    // Decode wg_id = (g * n_m + tm) * n_n + tn
    s_lshr_b32           s24, s15, 6                // n_n = N / 64
    s_add_u32            s25, s14, 31
    s_lshr_b32           s25, s25, 5                // n_m = ceil(M / 32)

    // s26 = s2 / s24, s27 = s2 % s24
    v_cvt_f32_u32_e32    v10, s24
    v_rcp_f32_e32        v10, v10
    v_cvt_f32_u32_e32    v11, s2
    v_mul_f32_e32        v10, v11, v10
    v_cvt_u32_f32_e32    v10, v10
    v_readfirstlane_b32  s26, v10
    s_mul_i32            s28, s26, s24
.Ld1_dec:
    s_cmp_ge_u32         s2, s28
    s_cbranch_scc1       .Ld1_ok
    s_sub_u32            s26, s26, 1
    s_sub_u32            s28, s28, s24
    s_branch             .Ld1_dec
.Ld1_ok:
    s_sub_u32            s27, s2, s28
.Ld1_inc:
    s_cmp_ge_u32         s27, s24
    s_cbranch_scc0       .Ld1_dn
    s_add_u32            s26, s26, 1
    s_sub_u32            s27, s27, s24
    s_branch             .Ld1_inc
.Ld1_dn:

    // s30 = s26 / s25, s31 = s26 % s25
    v_cvt_f32_u32_e32    v10, s25
    v_rcp_f32_e32        v10, v10
    v_cvt_f32_u32_e32    v11, s26
    v_mul_f32_e32        v10, v11, v10
    v_cvt_u32_f32_e32    v10, v10
    v_readfirstlane_b32  s30, v10
    s_mul_i32            s28, s30, s25
.Ld2_dec:
    s_cmp_ge_u32         s26, s28
    s_cbranch_scc1       .Ld2_ok
    s_sub_u32            s30, s30, 1
    s_sub_u32            s28, s28, s25
    s_branch             .Ld2_dec
.Ld2_ok:
    s_sub_u32            s31, s26, s28
.Ld2_inc:
    s_cmp_ge_u32         s31, s25
    s_cbranch_scc0       .Ld2_dn
    s_add_u32            s30, s30, 1
    s_sub_u32            s31, s31, s25
    s_branch             .Ld2_inc
.Ld2_dn:

    s_cmp_lt_u32         s30, s17
    s_cbranch_scc0       .Lexit

    s_lshl_b32           s32, s31, 5                // m0 = tm * 32
    s_lshl_b32           s33, s27, 6                // n0 = tn * 64

    // Advance X, Y, gate, W for group g (s30)
    s_mul_i32            s28, s30, s19
    s_mul_hi_u32         s29, s30, s19
    s_add_u32            s6, s6, s28
    s_addc_u32           s7, s7, s29

    s_mul_i32            s28, s30, s21
    s_mul_hi_u32         s29, s30, s21
    s_add_u32            s4, s4, s28
    s_addc_u32           s5, s5, s29
    s_or_b32             s26, s12, s13
    s_cmp_eq_u32         s26, 0
    s_cbranch_scc1       .Lno_g_adv
    s_add_u32            s12, s12, s28
    s_addc_u32           s13, s13, s29
.Lno_g_adv:
    s_mul_i32            s28, s30, s22
    s_mul_hi_u32         s29, s30, s22
    s_add_u32            s8, s8, s28
    s_addc_u32           s9, s9, s29

    // Advance W to row n0: w += n0 * (K * 2)
    s_lshl_b32           s34, s16, 1                // K * 2
    s_mul_i32            s28, s33, s34
    s_mul_hi_u32         s29, s33, s34
    s_add_u32            s8, s8, s28
    s_addc_u32           s9, s9, s29

    // Thread coordinates
    v_and_b32_e32        v1, 15, v0                 // lane & 15
    v_lshrrev_b32_e32    v2, 4, v0
    v_and_b32_e32        v2, 1, v2                  // half (0/1)
    v_lshrrev_b32_e32    v3, 5, v0
    v_readfirstlane_b32  s35, v3                    // wave (0..3)
    s_lshr_b32           s36, s35, 1                // wm (0/1)
    s_and_b32            s37, s35, 1                // wn (0/1)

    s_mov_b32            s48, 0x7FFF
    v_mov_b32_e32        v58, 0x07060302

    // X load coords (128 threads = 32 rows x 4 cols of 8 floats)
    v_lshrrev_b32_e32    v40, 2, v0                 // rx
    v_and_b32_e32        v41, 3, v0                 // cx
    v_add_nc_u32_e32     v42, s32, v40              // m0 + rx
    v_cmp_gt_u32_e32     vcc_lo, s14, v42
    s_mov_b32            s38, vcc_lo                // x_valid_mask
    v_mov_b32_e32        v43, 0
    v_cndmask_b32_e32    v42, v43, v42, vcc_lo
    v_mul_lo_u32         v44, v42, s18
    v_lshlrev_b32_e32    v43, 5, v41
    v_add_nc_u32_e32     v44, v44, v43              // x_g_off

    v_mov_b32_e32        v43, 80
    v_mul_lo_u32         v45, v40, v43
    v_lshlrev_b32_e32    v43, 4, v41
    v_add_nc_u32_e32     v45, v45, v43              // x_lds_st

    // W load coords (128 threads = 64 rows x 2 halves of 16 bf16 = 32 B)
    v_lshrrev_b32_e32    v40, 1, v0                 // rw
    v_and_b32_e32        v41, 1, v0                 // cw
    v_mul_lo_u32         v46, v40, s34
    v_lshlrev_b32_e32    v43, 5, v41
    v_add_nc_u32_e32     v46, v46, v43              // w_g_off

    v_mov_b32_e32        v43, 80
    v_mul_lo_u32         v47, v40, v43
    v_lshlrev_b32_e32    v43, 5, v41
    v_add_nc_u32_e32     v47, v47, v43
    v_add_nc_u32_e32     v47, 2560, v47             // w_lds_st

    // RDNA3.5 replicated A/B LDS read offsets (no v2*16; each lane loads full 16 bf16 = 32 B.)
    s_lshl_b32           s28, s36, 4
    v_add_nc_u32_e32     v40, s28, v1
    v_mov_b32_e32        v43, 80
    v_mul_lo_u32         v48, v40, v43              // a_lds (k0 at +0/+16, k1 at +32/+48)

    s_lshl_b32           s28, s37, 5
    v_add_nc_u32_e32     v40, s28, v1
    v_mul_lo_u32         v49, v40, v43
    v_add_nc_u32_e32     v49, 2560, v49             // b0_lds
    v_add_nc_u32_e32     v50, 1280, v49             // b1_lds

    // Zero accumulators D0=v[8:15], D1=v[16:23]
    .irp reg, v8, v9, v10, v11, v12, v13, v14, v15, v16, v17, v18, v19, v20, v21, v22, v23
        v_mov_b32_e32    \reg, 0
    .endr

    s_mov_b32            s39, 0
    s_mov_b32            s40, 128
    s_mov_b32            s41, 64

.Lk_lp:
    global_load_b128     v[24:27], v44, s[6:7] offset:0
    global_load_b128     v[28:31], v44, s[6:7] offset:16
    global_load_b128     v[32:35], v46, s[8:9] offset:0
    global_load_b128     v[36:39], v46, s[8:9] offset:16
    s_waitcnt            vmcnt(0)

    s_mov_b32            vcc_lo, s38
    v_mov_b32_e32        v59, 0
    .irp reg, v24, v25, v26, v27, v28, v29, v30, v31
        v_cndmask_b32_e32 \reg, v59, \reg, vcc_lo
    .endr

    BF16_PACK_RNE        v24, v24, v25, v56, v57
    BF16_PACK_RNE        v25, v26, v27, v56, v57
    BF16_PACK_RNE        v26, v28, v29, v56, v57
    BF16_PACK_RNE        v27, v30, v31, v56, v57

    ds_store_b128        v45, v[24:27] offset:0
    ds_store_b128        v47, v[32:35] offset:0
    ds_store_b128        v47, v[36:39] offset:16
    s_waitcnt            lgkmcnt(0)
    s_barrier

    // K-subtile 0 (k=0..15): A -> v[24:31], B0 -> v[32:39], B1 -> v[60:67]
    ds_load_b128         v[24:27], v48 offset:0
    ds_load_b128         v[28:31], v48 offset:16
    ds_load_b128         v[32:35], v49 offset:0
    ds_load_b128         v[36:39], v49 offset:16
    ds_load_b128         v[60:63], v50 offset:0
    ds_load_b128         v[64:67], v50 offset:16
    s_waitcnt            lgkmcnt(2)
    v_wmma_f32_16x16x16_bf16 v[8:15],  v[24:31], v[32:39], v[8:15]
    s_waitcnt            lgkmcnt(0)
    v_wmma_f32_16x16x16_bf16 v[16:23], v[24:31], v[60:67], v[16:23]

    // K-subtile 1 (k=16..31)
    ds_load_b128         v[24:27], v48 offset:32
    ds_load_b128         v[28:31], v48 offset:48
    ds_load_b128         v[32:35], v49 offset:32
    ds_load_b128         v[36:39], v49 offset:48
    ds_load_b128         v[60:63], v50 offset:32
    ds_load_b128         v[64:67], v50 offset:48
    s_waitcnt            lgkmcnt(2)
    v_wmma_f32_16x16x16_bf16 v[8:15],  v[24:31], v[32:39], v[8:15]
    s_waitcnt            lgkmcnt(0)
    v_wmma_f32_16x16x16_bf16 v[16:23], v[24:31], v[60:67], v[16:23]

    s_barrier
    v_add_nc_u32_e32     v44, s40, v44
    v_add_nc_u32_e32     v46, s41, v46
    s_add_u32            s39, s39, 32
    s_cmp_lt_u32         s39, s16
    s_cbranch_scc1       .Lk_lp

    // =========================================================================
    // Epilogue (RDNA3.5 D layout: row = m0 + wm*16 + v2 + 2*r, r = 0..7)
    // =========================================================================
    s_or_b32             s42, s10, s11              // has_bias
    s_or_b32             s43, s12, s13              // has_gate
    s_lshl_b32           s45, s20, 1                // 2 * y_rs (row step between r and r+1)

    s_lshl_b32           s28, s36, 4
    s_add_u32            s28, s32, s28              // m0 + wm*16
    v_add_nc_u32_e32     v40, s28, v2               // m_base = m0 + wm*16 + half

.macro BF16_EP_ROW m_add, vreg
    v_add_nc_u32_e32     v46, \m_add, v40
    v_cmp_gt_u32_e32     vcc_lo, s14, v46
    s_and_saveexec_b32   s44, vcc_lo
    s_cbranch_execz      .Lep_sk_\@
    s_cmp_eq_u32         s43, 0
    s_cbranch_scc1       .Lep_st_\@
    global_load_b32      v47, v45, s[12:13] offset:0
    s_waitcnt            vmcnt(0)
    BF16_SIGMOID         v47, v47, v48
    v_mul_f32_e32        \vreg, \vreg, v47
.Lep_st_\@:
    global_store_b32     v45, \vreg, s[4:5] offset:0
.Lep_sk_\@:
    s_mov_b32            exec_lo, s44
    v_add_nc_u32_e32     v45, s45, v45
.endm

.macro BF16_EP_TILE nt, n_add, d0, d1, d2, d3, d4, d5, d6, d7
    s_lshl_b32           s28, s37, 5
    s_add_u32            s28, s33, s28
    .if \n_add != 0
        s_add_u32        s28, s28, \n_add
    .endif
    v_add_nc_u32_e32     v41, s28, v1               // n

    s_cmp_eq_u32         s42, 0
    s_cbranch_scc1       .Lep_nb_\nt
    v_lshlrev_b32_e32    v43, 1, v41
    global_load_u16      v42, v43, s[10:11] offset:0
    s_waitcnt            vmcnt(0)
    v_lshlrev_b32_e32    v42, 16, v42
    v_add_f32_e32        \d0, \d0, v42
    v_add_f32_e32        \d1, \d1, v42
    v_add_f32_e32        \d2, \d2, v42
    v_add_f32_e32        \d3, \d3, v42
    v_add_f32_e32        \d4, \d4, v42
    v_add_f32_e32        \d5, \d5, v42
    v_add_f32_e32        \d6, \d6, v42
    v_add_f32_e32        \d7, \d7, v42
.Lep_nb_\nt:

    v_lshlrev_b32_e32    v44, 2, v41
    v_mul_lo_u32         v45, v40, s20
    v_add_nc_u32_e32     v45, v45, v44              // y_off for r=0

    BF16_EP_ROW          0,  \d0
    BF16_EP_ROW          2,  \d1
    BF16_EP_ROW          4,  \d2
    BF16_EP_ROW          6,  \d3
    BF16_EP_ROW          8,  \d4
    BF16_EP_ROW          10, \d5
    BF16_EP_ROW          12, \d6
    BF16_EP_ROW          14, \d7
.endm

    BF16_EP_TILE         0, 0,  v8,  v9,  v10, v11, v12, v13, v14, v15
    BF16_EP_TILE         1, 16, v16, v17, v18, v19, v20, v21, v22, v23

.Lexit:
    s_endpgm
.Lfunc_end0:
    .size k_hy41_bf16_wmma, .Lfunc_end0 - k_hy41_bf16_wmma

.rodata
.p2align 6
.amdhsa_kernel k_hy41_bf16_wmma
    .amdhsa_group_segment_fixed_size 7680
    .amdhsa_private_segment_fixed_size 0
    .amdhsa_kernarg_size 96
    .amdhsa_user_sgpr_count 2
    .amdhsa_user_sgpr_kernarg_segment_ptr 1
    .amdhsa_system_sgpr_workgroup_id_x 1
    .amdhsa_system_sgpr_workgroup_id_y 0
    .amdhsa_system_sgpr_workgroup_id_z 0
    .amdhsa_system_vgpr_workitem_id 0
    .amdhsa_next_free_vgpr 72
    .amdhsa_next_free_sgpr 56
    .amdhsa_wavefront_size32 1
    .amdhsa_ieee_mode 0
    .amdhsa_dx10_clamp 0
    .amdhsa_float_denorm_mode_32 3
    .amdhsa_float_denorm_mode_16_64 3
.end_amdhsa_kernel
