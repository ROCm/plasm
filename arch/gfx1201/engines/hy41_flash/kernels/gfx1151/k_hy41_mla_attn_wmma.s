// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// ============================================================================
// gfx1151/k_hy41_mla_attn_wmma.s - Native RDNA3.5 (gfx1151) 16-Head/WG BF16
// WMMA FlashMLA Attention for Hy4.1-Flash (Exact ABI & numerical sibling of
// k_hy41_mla_attn_wmma.asm: SWA-512, Dense/Gathered Sparse, Sink, Split-KV).
//
// Launch: block_x = 256, grid_x = (B * (H/16) * (1 << split_shift)) * 256,
//         lds_bytes = 27648, VGPRs = 128
// ============================================================================
.amdgcn_target "amdgcn-amd-amdhsa--gfx1151"
.text
.globl k_hy41_mla_attn_wmma
.p2align 8
.type k_hy41_mla_attn_wmma,@function

.macro MLA_PACK_BF16X2 vdst, vlo, vhi, vt0, vt1
    v_bfe_u32            \vt0, \vlo, 16, 1
    v_bfe_u32            \vt1, \vhi, 16, 1
    v_add_nc_u32_e32     \vlo, s58, \vlo
    v_add_nc_u32_e32     \vhi, s58, \vhi
    v_add_nc_u32_e32     \vlo, \vt0, \vlo
    v_add_nc_u32_e32     \vhi, \vt1, \vhi
    v_perm_b32           \vdst, \vhi, \vlo, v80
.endm

.macro MLA_PACK_BF16_1 vdst, vsrc, vtmp
    v_bfe_u32            \vtmp, \vsrc, 16, 1
    v_add_nc_u32_e32     \vdst, s58, \vsrc
    v_add_nc_u32_e32     \vdst, \vtmp, \vdst
    v_lshrrev_b32_e32    \vdst, 16, \vdst
.endm

.macro MLA_RCP_NR vdst, vsrc, vtmp
    v_rcp_f32_e32        \vdst, \vsrc
    v_fma_f32            \vtmp, -\vsrc, \vdst, 1.0
    v_fma_f32            \vdst, \vdst, \vtmp, \vdst
.endm

.macro MLA_RESOLVE_KEY sval, sslot, j
    s_lshl_b32           s50, s28, 1
    .if \j == 1
        s_add_u32        s50, s50, 1
    .endif
    s_add_u32            s50, s41, s50
    s_mov_b32            \sval, 0
    s_mov_b32            \sslot, 0
    s_cmp_lt_u32         s50, s39
    s_cbranch_scc0       .Lrk_dn_\@
    s_cmp_eq_u32         s25, 0
    s_cbranch_scc0       .Lrk_g_\@
    s_add_u32            \sslot, s37, s50
    s_cmp_eq_u32         s24, 0
    s_cbranch_scc1       .Lrk_ok_\@
    s_and_b32            \sslot, \sslot, s40
    s_branch             .Lrk_ok_\@
.Lrk_g_\@:
    s_lshr_b32           s51, s50, 2
    s_lshl_b32           s51, s51, 2
    s_add_u32            s52, s16, s51
    s_addc_u32           s53, s17, 0
    s_load_b32           s51, s[52:53], 0x0
    s_waitcnt            lgkmcnt(0)
    s_cmp_lt_i32         s51, 0
    s_cbranch_scc1       .Lrk_dn_\@
    s_lshl_b32           s51, s51, 2
    s_and_b32            s52, s50, 3
    s_or_b32             \sslot, s51, s52
    s_cmp_gt_u32         \sslot, s34
    s_cbranch_scc1       .Lrk_dn_\@
.Lrk_ok_\@:
    s_mov_b32            \sval, 1
.Lrk_dn_\@:
.endm

.macro MLA_LOAD_KEY_TO_LDS sval, sslot, vkv_st, vkpe_st
    s_cmp_eq_u32         \sval, 0
    s_cbranch_scc0       .Llk_rd_\@
    .irp r, v100, v101, v102, v103, v104, v105, v106, v107, v108, v109
        v_mov_b32_e32    \r, 0
    .endr
    s_branch             .Llk_st_\@
.Llk_rd_\@:
    s_lshl_b32           s50, \sslot, 10
    s_lshr_b32           s51, \sslot, 22
    s_add_u32            s50, s10, s50
    s_addc_u32           s51, s11, s51
    s_lshl_b32           s52, \sslot, 7
    s_lshr_b32           s53, \sslot, 25
    s_add_u32            s52, s12, s52
    s_addc_u32           s53, s13, s53
    global_load_b128     v[100:103], v82, s[50:51] offset:0
    global_load_b128     v[104:107], v82, s[50:51] offset:16
    v_cmp_gt_u32_e32     vcc_lo, 16, v3
    s_and_saveexec_b32   s54, vcc_lo
    global_load_b64      v[108:109], v83, s[52:53] offset:0
    s_mov_b32            exec_lo, s54
    s_waitcnt            vmcnt(0)
.Llk_st_\@:
    ds_store_b128        \vkv_st, v[100:103] offset:0
    ds_store_b128        \vkv_st, v[104:107] offset:16
    v_cmp_gt_u32_e32     vcc_lo, 16, v3
    s_and_saveexec_b32   s54, vcc_lo
    ds_store_b64         \vkpe_st, v[108:109] offset:0
    s_mov_b32            exec_lo, s54
.endm

.macro MLA_PV_DB db, o_lo, o_hi
    ds_load_u16          v108, v93 offset:(0  * 128 + (\db ^ 0) * 32)
    ds_load_u16          v109, v93 offset:(2  * 128 + (\db ^ 2) * 32)
    ds_load_u16          v110, v93 offset:(4  * 128 + (\db ^ 0) * 32)
    ds_load_u16          v111, v93 offset:(6  * 128 + (\db ^ 2) * 32)
    ds_load_u16          v112, v93 offset:(8  * 128 + (\db ^ 0) * 32)
    ds_load_u16          v113, v93 offset:(10 * 128 + (\db ^ 2) * 32)
    ds_load_u16          v114, v93 offset:(12 * 128 + (\db ^ 0) * 32)
    ds_load_u16          v115, v93 offset:(14 * 128 + (\db ^ 2) * 32)
    s_waitcnt            lgkmcnt(0)
    ds_load_u16_d16_hi   v108, v93 offset:(1  * 128 + (\db ^ 1) * 32)
    ds_load_u16_d16_hi   v109, v93 offset:(3  * 128 + (\db ^ 3) * 32)
    ds_load_u16_d16_hi   v110, v93 offset:(5  * 128 + (\db ^ 1) * 32)
    ds_load_u16_d16_hi   v111, v93 offset:(7  * 128 + (\db ^ 3) * 32)
    ds_load_u16_d16_hi   v112, v93 offset:(9  * 128 + (\db ^ 1) * 32)
    ds_load_u16_d16_hi   v113, v93 offset:(11 * 128 + (\db ^ 3) * 32)
    ds_load_u16_d16_hi   v114, v93 offset:(13 * 128 + (\db ^ 1) * 32)
    ds_load_u16_d16_hi   v115, v93 offset:(15 * 128 + (\db ^ 3) * 32)
    s_waitcnt            lgkmcnt(0)
    v_wmma_f32_16x16x16_bf16 v[\o_lo:\o_hi], v[108:115], v[100:107], v[\o_lo:\o_hi]
.endm

k_hy41_mla_attn_wmma:
    // s2 is tgid_x (.amdhsa_user_sgpr_count=2, system_sgpr_workgroup_id_x=1)
    s_load_b256          s[4:11],  s[0:1], 0x0      // out, q_lat, q_full, c_kv
    s_load_b256          s[12:19], s[0:1], 0x20     // k_pe, sink, sel, pmd
    s_load_b256          s[20:27], s[0:1], 0x40     // B, H, log2H, p0, win, n_sel, sp_sh, rsv
    s_waitcnt            lgkmcnt(0)

    v_and_b32_e32        v3, 31, v0                 // lane (0..31)
    v_and_b32_e32        v1, 15, v3                 // lane & 15
    v_lshrrev_b32_e32    v2, 4,  v3                 // half (0/1)
    v_lshrrev_b32_e32    v100, 5, v0
    v_readfirstlane_b32  s28, v100                  // wave (0..7)

    s_mov_b32            s29, 1
    s_lshl_b32           s29, s29, s26              // split_kv
    s_sub_u32            s50, s29, 1
    s_and_b32            s30, s2, s50               // sp
    s_lshr_b32           s51, s2, s26
    s_lshr_b32           s52, s21, 4                // H / 16
    s_sub_u32            s53, s52, 1
    s_and_b32            s31, s51, s53              // hg
    s_sub_u32            s54, s22, 4
    s_lshr_b32           s32, s51, s54              // t
    s_cmp_lt_u32         s32, s20
    s_cbranch_scc0       .Lexit
    s_lshl_b32           s33, s31, 4                // h0 = hg * 16
    s_add_u32            s34, s23, s32              // pos = p0 + t

    s_mov_b32            s58, 0x7FFF
    s_mov_b32            s59, 0xFF800000            // -inf
    v_mov_b32_e32        v80, 0x07060302
    v_mov_b32_e32        v81, s59                   // v81 = -inf

    // --- 2. Load Q_lat[16, w*64..+63] -> v[40:71] (replicated 16 bf16/tile on RDNA3.5) ---
    s_lshl_b32           s35, s32, s22
    s_add_u32            s35, s35, s33              // th0 = t*H + h0

    s_lshl_b32           s50, s35, 11
    s_lshr_b32           s51, s35, 21
    s_add_u32            s6, s6, s50
    s_addc_u32           s7, s7, s51
    s_lshl_b32           s50, s28, 8
    s_add_u32            s6, s6, s50
    s_addc_u32           s7, s7, 0

    v_lshlrev_b32_e32    v100, 11, v1               // h_loc * 2048

    .macro LD_Q_TILE db, q0, q1, q2, q3, q4, q5, q6, q7
        global_load_b128 v[102:105], v100, s[6:7] offset:(\db * 64 + 0)
        global_load_b128 v[106:109], v100, s[6:7] offset:(\db * 64 + 16)
        global_load_b128 v[110:113], v100, s[6:7] offset:(\db * 64 + 32)
        global_load_b128 v[114:117], v100, s[6:7] offset:(\db * 64 + 48)
        s_waitcnt        vmcnt(0)
        MLA_PACK_BF16X2  \q0, v102, v103, v118, v119
        MLA_PACK_BF16X2  \q1, v104, v105, v118, v119
        MLA_PACK_BF16X2  \q2, v106, v107, v118, v119
        MLA_PACK_BF16X2  \q3, v108, v109, v118, v119
        MLA_PACK_BF16X2  \q4, v110, v111, v118, v119
        MLA_PACK_BF16X2  \q5, v112, v113, v118, v119
        MLA_PACK_BF16X2  \q6, v114, v115, v118, v119
        MLA_PACK_BF16X2  \q7, v116, v117, v118, v119
    .endm

    LD_Q_TILE 0, v40, v41, v42, v43, v44, v45, v46, v47
    LD_Q_TILE 1, v48, v49, v50, v51, v52, v53, v54, v55
    LD_Q_TILE 2, v56, v57, v58, v59, v60, v61, v62, v63
    LD_Q_TILE 3, v64, v65, v66, v67, v68, v69, v70, v71

    // Q_pe for waves 0..3 -> v[72:79]
    s_cmp_lt_u32         s28, 4
    s_cbranch_scc0       .Lqpe_done
    s_lshl_b32           s50, s35, 10
    s_lshr_b32           s51, s35, 22
    s_add_u32            s8, s8, s50
    s_addc_u32           s9, s9, s51
    s_lshl_b32           s50, s28, 6
    s_add_u32            s50, s50, 768
    s_add_u32            s8, s8, s50
    s_addc_u32           s9, s9, 0
    v_lshlrev_b32_e32    v100, 10, v1               // h_loc * 1024
    global_load_b128     v[102:105], v100, s[8:9] offset:0
    global_load_b128     v[106:109], v100, s[8:9] offset:16
    global_load_b128     v[110:113], v100, s[8:9] offset:32
    global_load_b128     v[114:117], v100, s[8:9] offset:48
    s_waitcnt            vmcnt(0)
    MLA_PACK_BF16X2      v72, v102, v103, v118, v119
    MLA_PACK_BF16X2      v73, v104, v105, v118, v119
    MLA_PACK_BF16X2      v74, v106, v107, v118, v119
    MLA_PACK_BF16X2      v75, v108, v109, v118, v119
    MLA_PACK_BF16X2      v76, v110, v111, v118, v119
    MLA_PACK_BF16X2      v77, v112, v113, v118, v119
    MLA_PACK_BF16X2      v78, v114, v115, v118, v119
    MLA_PACK_BF16X2      v79, v116, v117, v118, v119
.Lqpe_done:

    // --- 3. Zero O_f32[8..39] & init softmax state (v4=m=-inf, v5=l=0.0f) ---
    .irp reg, v8, v9, v10, v11, v12, v13, v14, v15, v16, v17, v18, v19, v20, v21, v22, v23, v24, v25, v26, v27, v28, v29, v30, v31, v32, v33, v34, v35, v36, v37, v38, v39
        v_mov_b32_e32    \reg, 0
    .endr
    v_mov_b32_e32        v4, s59
    v_mov_b32_e32        v5, 0

    // --- 4. Precompute LDS & Global load addresses (v82..v97) ---
    v_lshlrev_b32_e32    v82, 5, v3                 // lane * 32 (c_kv)
    v_lshlrev_b32_e32    v83, 3, v3                 // lane * 8  (k_pe)

    // LDS_KV store addrs (v84=j0, v85=j1)
    v_lshrrev_b32_e32    v100, 2, v3
    v_lshlrev_b32_e32    v100, 11, v100             // w_dst * 2048
    v_and_b32_e32        v101, 3, v3                // db
    s_lshl_b32           s50, s28, 1
    s_and_b32            s51, s50, 3
    v_xor_b32_e32        v84, s51, v101
    v_lshlrev_b32_e32    v84, 5, v84
    s_lshl_b32           s52, s50, 7
    v_add_nc_u32_e32     v84, s52, v84
    v_add_nc_u32_e32     v84, v100, v84

    s_add_u32            s50, s50, 1
    s_and_b32            s51, s50, 3
    v_xor_b32_e32        v85, s51, v101
    v_lshlrev_b32_e32    v85, 5, v85
    s_lshl_b32           s52, s50, 7
    v_add_nc_u32_e32     v85, s52, v85
    v_add_nc_u32_e32     v85, v100, v85

    // LDS_KPE store addrs (v86=j0, v87=j1)
    s_lshl_b32           s50, s28, 8
    s_add_u32            s50, s50, 16384
    v_add_nc_u32_e32     v86, s50, v83
    v_add_nc_u32_e32     v87, 128, v86

    // LDS_KV read addrs for QK^T (v88.v91): RDNA3.5 replicated (no v2*16.)
    s_lshl_b32           s50, s28, 11
    v_lshlrev_b32_e32    v100, 7, v1
    v_add_nc_u32_e32     v100, s50, v100
    v_and_b32_e32        v101, 3, v1
    v_lshlrev_b32_e32    v88, 5, v101
    v_add_nc_u32_e32     v88, v100, v88
    v_xor_b32_e32        v89, 1, v101
    v_lshlrev_b32_e32    v89, 5, v89
    v_add_nc_u32_e32     v89, v100, v89
    v_xor_b32_e32        v90, 2, v101
    v_lshlrev_b32_e32    v90, 5, v90
    v_add_nc_u32_e32     v90, v100, v90
    v_xor_b32_e32        v91, 3, v101
    v_lshlrev_b32_e32    v91, 5, v91
    v_add_nc_u32_e32     v91, v100, v91

    // LDS_KPE read addr (v92): 16384 + v1*128 + w*32
    s_lshl_b32           s50, s28, 5
    s_add_u32            s50, s50, 16384
    v_lshlrev_b32_e32    v92, 7, v1
    v_add_nc_u32_e32     v92, s50, v92

    // LDS_KV V^T base (v93): w*2048 + v1*2 (replicated across both halves on RDNA3.5.)
    s_lshl_b32           s50, s28, 11
    v_lshlrev_b32_e32    v93, 1, v1
    v_add_nc_u32_e32     v93, s50, v93

    // LDS_S store addr (v94): 18432 + w*1024 + v1*64 + v2*4 (even/odd interleave.)
    s_lshl_b32           s50, s28, 10
    s_add_u32            s50, s50, 18432
    v_lshlrev_b32_e32    v94, 6, v1
    v_lshlrev_b32_e32    v101, 2, v2
    v_add_nc_u32_e32     v94, v94, v101
    v_add_nc_u32_e32     v94, s50, v94

    // LDS_S softmax read addr (v95): 18432 + (2*w + half)*64 + v1*4
    s_lshl_b32           s50, s28, 7
    s_add_u32            s50, s50, 18432
    v_lshlrev_b32_e32    v95, 6, v2
    v_lshlrev_b32_e32    v101, 2, v1
    v_add_nc_u32_e32     v95, v95, v101
    v_add_nc_u32_e32     v95, s50, v95

    // LDS_P store addr (v96): 26624 + (2*w + half)*32 + v1*2
    s_lshl_b32           s50, s28, 6
    s_add_u32            s50, s50, 26624
    v_lshlrev_b32_e32    v96, 5, v2
    v_lshlrev_b32_e32    v101, 1, v1
    v_add_nc_u32_e32     v96, v96, v101
    v_add_nc_u32_e32     v96, s50, v96

    // LDS_P PV read addr (v97): 26624 + v1*32 (full 16 bf16 = 2x b128.)
    v_lshlrev_b32_e32    v97, 5, v1
    v_add_nc_u32_e32     v97, 26624, v97

    // --- 5. Compute Key Range [it_start .. it_end) ---
    s_cmp_eq_u32         s25, 0
    s_cbranch_scc0       .Lrng_gath
    s_add_u32            s36, s34, 1
    s_mov_b32            s37, 0
    s_cmp_eq_u32         s24, 0
    s_cbranch_scc1       .Lrng_d_ok
    s_cmp_gt_u32         s36, s24
    s_cbranch_scc0       .Lrng_d_ok
    s_sub_u32            s37, s36, s24
.Lrng_d_ok:
    s_sub_u32            s38, s36, s37
    s_lshl_b32           s40, s24, 1
    s_sub_u32            s40, s40, 1
    s_branch             .Lrng_split
.Lrng_gath:
    s_lshl_b32           s38, s25, 2
    s_mul_i32            s50, s32, s38
    s_mul_hi_u32         s51, s32, s38
    s_add_u32            s16, s16, s50
    s_addc_u32           s17, s17, s51
    s_mov_b32            s37, 0

.Lrng_split:
    s_mov_b32            s41, 0
    s_mov_b32            s39, s38
    s_cmp_eq_u32         s26, 0
    s_cbranch_scc1       .Lloop_chk
    s_add_u32            s50, s38, 15
    s_lshr_b32           s50, s50, 4
    s_sub_u32            s51, s29, 1
    s_add_u32            s52, s50, s51
    s_lshr_b32           s52, s52, s26
    s_mul_i32            s41, s30, s52
    s_lshl_b32           s41, s41, 4
    s_add_u32            s53, s30, 1
    s_mul_i32            s53, s53, s52
    s_lshl_b32           s53, s53, 4
    s_min_u32            s39, s39, s53
.Lloop_chk:
    s_cmp_lt_u32         s41, s39
    s_cbranch_scc0       .Lepilogue

    // =========================================================================
    // 6. Main 16-Key FlashMLA Tile Loop
    // =========================================================================
.Ltile_lp:
    MLA_RESOLVE_KEY      s42, s43, 0
    MLA_RESOLVE_KEY      s44, s45, 1
    MLA_LOAD_KEY_TO_LDS  s42, s43, v84, v86
    MLA_LOAD_KEY_TO_LDS  s44, s45, v85, v87

    v_cmp_eq_u32_e32     vcc_lo, 0, v3
    s_and_saveexec_b32   s54, vcc_lo
    s_lshl_b32           s50, s28, 3
    v_mov_b32_e32        v100, s50
    v_mov_b32_e32        v101, s42
    v_mov_b32_e32        v102, s44
    ds_store_b64         v100, v[101:102] offset:27136
    s_mov_b32            exec_lo, s54
    s_waitcnt            lgkmcnt(0)
    s_barrier

    // 6b. QK^T (4x c_kv WMMAs + wave<4 k_pe WMMA -> S_part in v[100:107])
    ds_load_b128         v[108:111], v88 offset:0
    ds_load_b128         v[112:115], v88 offset:16
    ds_load_b128         v[116:119], v89 offset:0
    ds_load_b128         v[120:123], v89 offset:16
    s_waitcnt            lgkmcnt(2)
    v_wmma_f32_16x16x16_bf16 v[100:107], v[108:115], v[40:47], 0
    ds_load_b128         v[108:111], v90 offset:0
    ds_load_b128         v[112:115], v90 offset:16
    s_waitcnt            lgkmcnt(2)
    v_wmma_f32_16x16x16_bf16 v[100:107], v[116:123], v[48:55], v[100:107]
    ds_load_b128         v[116:119], v91 offset:0
    ds_load_b128         v[120:123], v91 offset:16
    s_waitcnt            lgkmcnt(2)
    v_wmma_f32_16x16x16_bf16 v[100:107], v[108:115], v[56:63], v[100:107]
    s_waitcnt            lgkmcnt(0)
    v_wmma_f32_16x16x16_bf16 v[100:107], v[116:123], v[64:71], v[100:107]

    s_cmp_lt_u32         s28, 4
    s_cbranch_scc0       .Lqk_st
    ds_load_b128         v[108:111], v92 offset:0
    ds_load_b128         v[112:115], v92 offset:16
    s_waitcnt            lgkmcnt(0)
    v_wmma_f32_16x16x16_bf16 v[100:107], v[108:115], v[72:79], v[100:107]
.Lqk_st:
    // Store S_part to LDS_S (RDNA3.5 even/odd interleave: offsets 0,8,16,...,56)
    ds_store_b32         v94, v100 offset:0
    ds_store_b32         v94, v101 offset:8
    ds_store_b32         v94, v102 offset:16
    ds_store_b32         v94, v103 offset:24
    ds_store_b32         v94, v104 offset:32
    ds_store_b32         v94, v105 offset:40
    ds_store_b32         v94, v106 offset:48
    ds_store_b32         v94, v107 offset:56
    s_waitcnt            lgkmcnt(0)
    s_barrier

    // 6c. 8-Wave S Reduction + 16-Lane Online Softmax
    ds_load_b32          v100, v95 offset:0
    ds_load_b32          v101, v95 offset:1024
    ds_load_b32          v102, v95 offset:2048
    ds_load_b32          v103, v95 offset:3072
    ds_load_b32          v104, v95 offset:4096
    ds_load_b32          v105, v95 offset:5120
    ds_load_b32          v106, v95 offset:6144
    ds_load_b32          v107, v95 offset:7168
    v_lshlrev_b32_e32    v108, 2, v1
    ds_load_b32          v109, v108 offset:27136
    s_waitcnt            lgkmcnt(0)
    v_add_f32_e32        v100, v100, v101
    v_add_f32_e32        v102, v102, v103
    v_add_f32_e32        v104, v104, v105
    v_add_f32_e32        v106, v106, v107
    v_add_f32_e32        v100, v100, v102
    v_add_f32_e32        v104, v104, v106
    v_add_f32_e32        v100, v100, v104
    v_mul_f32_e32        v100, 0x3D800000, v100     // * 0.0625f
    v_cmp_ne_u32_e32     vcc_lo, 0, v109
    v_cndmask_b32_e32    v100, v81, v100, vcc_lo

    v_mov_b32_e32        v101, v100
    .irp xo, 8, 4, 2, 1
        v_xor_b32_e32    v102, \xo, v3
        v_lshlrev_b32_e32 v102, 2, v102
        ds_bpermute_b32  v103, v102, v101
        s_waitcnt        lgkmcnt(0)
        v_max_f32_e32    v101, v101, v103
    .endr

    v_max_f32_e32        v102, v4, v101             // m_new
    v_sub_f32_e32        v103, v4, v102
    v_mul_f32_e32        v103, 0x3FB8AA3B, v103
    v_exp_f32_e32        v103, v103
    v_cmp_eq_u32_e32     vcc_lo, s59, v4
    v_mov_b32_e32        v104, 0
    v_cndmask_b32_e32    v103, v103, v104, vcc_lo   // corr

    v_sub_f32_e32        v105, v100, v102
    v_mul_f32_e32        v105, 0x3FB8AA3B, v105
    v_exp_f32_e32        v105, v105
    v_cmp_eq_u32_e32     vcc_lo, s59, v100
    v_cndmask_b32_e32    v105, v105, v104, vcc_lo   // p

    MLA_PACK_BF16_1      v106, v105, v107
    ds_store_b16         v96, v106 offset:0

    v_mov_b32_e32        v106, v105
    .irp xo, 8, 4, 2, 1
        v_xor_b32_e32    v107, \xo, v3
        v_lshlrev_b32_e32 v107, 2, v107
        ds_bpermute_b32  v108, v107, v106
        s_waitcnt        lgkmcnt(0)
        v_add_f32_e32    v106, v106, v108
    .endr

    v_mov_b32_e32        v4, v102
    v_fma_f32            v5, v5, v103, v106
    v_cmp_eq_u32_e32     vcc_lo, 0, v1
    s_and_saveexec_b32   s54, vcc_lo
    s_lshl_b32           s50, s28, 3
    v_lshlrev_b32_e32    v107, 2, v2
    v_add_nc_u32_e32     v107, s50, v107
    ds_store_b32         v107, v103 offset:27200
    s_mov_b32            exec_lo, s54
    s_waitcnt            lgkmcnt(0)
    s_barrier

    // 6d. Rescale O_f32[8..39] & PV (4x WMMA)
    v_lshlrev_b32_e32    v108, 2, v1
    ds_load_b32          v109, v108 offset:27200
    ds_load_b128         v[100:103], v97 offset:0
    ds_load_b128         v[104:107], v97 offset:16
    s_waitcnt            lgkmcnt(2)
    .irp reg, v8, v9, v10, v11, v12, v13, v14, v15, v16, v17, v18, v19, v20, v21, v22, v23, v24, v25, v26, v27, v28, v29, v30, v31, v32, v33, v34, v35, v36, v37, v38, v39
        v_mul_f32_e32    \reg, \reg, v109
    .endr
    s_waitcnt            lgkmcnt(0)

    MLA_PV_DB            0, 8,  15
    MLA_PV_DB            1, 16, 23
    MLA_PV_DB            2, 24, 31
    MLA_PV_DB            3, 32, 39

    s_barrier
    s_add_u32            s41, s41, 16
    s_cmp_lt_u32         s41, s39
    s_cbranch_scc1       .Ltile_lp

    // =========================================================================
    // 7. Epilogue
    // =========================================================================
.Lepilogue:
    s_cmp_eq_u32         s26, 0
    s_cbranch_scc0       .Lep_split

    v_cmp_eq_u32_e32     vcc_lo, 0, v1
    s_and_saveexec_b32   s54, vcc_lo
    s_lshl_b32           s50, s28, 1
    v_add_nc_u32_e32     v100, s50, v2              // h_a
    v_add_nc_u32_e32     v101, s33, v100
    v_lshlrev_b32_e32    v101, 2, v101
    global_load_b32      v102, v101, s[14:15] offset:0
    s_waitcnt            vmcnt(0)
    v_max_f32_e32        v103, v4, v102             // m_fin
    v_sub_f32_e32        v104, v4, v103
    v_mul_f32_e32        v104, 0x3FB8AA3B, v104
    v_exp_f32_e32        v104, v104
    v_cmp_eq_u32_e32     vcc_lo, s59, v4
    v_mov_b32_e32        v105, 0
    v_cndmask_b32_e32    v104, v104, v105, vcc_lo   // scale_o
    v_sub_f32_e32        v106, v102, v103
    v_mul_f32_e32        v106, 0x3FB8AA3B, v106
    v_exp_f32_e32        v106, v106
    v_fma_f32            v106, v5, v104, v106       // l_fin
    MLA_RCP_NR           v107, v106, v108
    v_mul_f32_e32        v104, v104, v107           // inv_l
    v_lshlrev_b32_e32    v100, 2, v100
    ds_store_b32         v100, v104 offset:27200
    s_mov_b32            exec_lo, s54
    s_waitcnt            lgkmcnt(0)
    s_barrier

    v_lshlrev_b32_e32    v100, 2, v1
    ds_load_b32          v101, v100 offset:27200
    s_waitcnt            lgkmcnt(0)
    .irp reg, v8, v9, v10, v11, v12, v13, v14, v15, v16, v17, v18, v19, v20, v21, v22, v23, v24, v25, v26, v27, v28, v29, v30, v31, v32, v33, v34, v35, v36, v37, v38, v39
        v_mul_f32_e32    \reg, \reg, v101
    .endr
    s_mov_b32            s46, s35
    s_branch             .Lep_store_o

.Lep_split:
    s_lshl_b32           s46, s32, s26
    s_or_b32             s46, s46, s30
    s_lshl_b32           s46, s46, s22
    s_add_u32            s46, s46, s33

    v_cmp_eq_u32_e32     vcc_lo, 0, v1
    s_and_saveexec_b32   s54, vcc_lo
    s_lshl_b32           s50, s46, 3
    s_lshr_b32           s51, s46, 29
    s_add_u32            s50, s18, s50
    s_addc_u32           s51, s19, s51
    s_lshl_b32           s52, s28, 4
    v_lshlrev_b32_e32    v100, 3, v2
    v_add_nc_u32_e32     v100, s52, v100
    global_store_b64     v100, v[4:5], s[50:51] offset:0
    s_mov_b32            exec_lo, s54

.Lep_store_o:
    // Store O_f32[16, 64] (RDNA3.5 even/odd interleave: d = db*16 + half + 2*r)
    s_lshl_b32           s50, s46, 11
    s_lshr_b32           s51, s46, 21
    s_add_u32            s4, s4, s50
    s_addc_u32           s5, s5, s51
    s_lshl_b32           s50, s28, 8
    s_add_u32            s4, s4, s50
    s_addc_u32           s5, s5, 0

    v_lshlrev_b32_e32    v100, 11, v1               // h_loc * 2048
    v_lshlrev_b32_e32    v101, 2,  v2               // half * 4
    v_add_nc_u32_e32     v100, v100, v101

    .macro ST_O_DB db, o0, o1, o2, o3, o4, o5, o6, o7
        global_store_b32 v100, \o0, s[4:5] offset:(\db * 64 + 0)
        global_store_b32 v100, \o1, s[4:5] offset:(\db * 64 + 8)
        global_store_b32 v100, \o2, s[4:5] offset:(\db * 64 + 16)
        global_store_b32 v100, \o3, s[4:5] offset:(\db * 64 + 24)
        global_store_b32 v100, \o4, s[4:5] offset:(\db * 64 + 32)
        global_store_b32 v100, \o5, s[4:5] offset:(\db * 64 + 40)
        global_store_b32 v100, \o6, s[4:5] offset:(\db * 64 + 48)
        global_store_b32 v100, \o7, s[4:5] offset:(\db * 64 + 56)
    .endm

    ST_O_DB 0, v8,  v9,  v10, v11, v12, v13, v14, v15
    ST_O_DB 1, v16, v17, v18, v19, v20, v21, v22, v23
    ST_O_DB 2, v24, v25, v26, v27, v28, v29, v30, v31
    ST_O_DB 3, v32, v33, v34, v35, v36, v37, v38, v39

.Lexit:
    s_endpgm
.Lfunc_end0:
    .size k_hy41_mla_attn_wmma, .Lfunc_end0 - k_hy41_mla_attn_wmma

.rodata
.p2align 6
.amdhsa_kernel k_hy41_mla_attn_wmma
    .amdhsa_group_segment_fixed_size 27648
    .amdhsa_private_segment_fixed_size 0
    .amdhsa_kernarg_size 96
    .amdhsa_user_sgpr_count 2
    .amdhsa_user_sgpr_kernarg_segment_ptr 1
    .amdhsa_system_sgpr_workgroup_id_x 1
    .amdhsa_system_sgpr_workgroup_id_y 0
    .amdhsa_system_sgpr_workgroup_id_z 0
    .amdhsa_system_vgpr_workitem_id 0
    .amdhsa_next_free_vgpr 128
    .amdhsa_next_free_sgpr 64
    .amdhsa_wavefront_size32 1
    .amdhsa_ieee_mode 0
    .amdhsa_dx10_clamp 0
    .amdhsa_float_denorm_mode_32 3
    .amdhsa_float_denorm_mode_16_64 3
.end_amdhsa_kernel
