// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

// arch/gfx1151/engines/qwen4ctx/qsa_attn_pf_kv8.s - Non-split-K KV-head-major QSA short-context
// attention reading HINT8 / FAST8 H_128 8.125-bit KV8 (520 B/pos vs 1024 B/pos FP16).
// Translated to gfx1201 by gfx12_asm.py.
//
// Exact same 64-byte KA_APF_* kernarg ABI as k_qsa_attn_pf (+0x3C u32 fast8_signs).
// Un-rotates O'/l via H_128 (+ optional FAST8 sign XOR) before multiplying by sigmoid(gate).
// Launch: block_x = 256 (8 waves = 8 Q heads per KV head), grid_x = nrows * 2 * 256, lds 0.

.amdgcn_target "amdgcn-amd-amdhsa--gfx1151"

.macro FAST8_SIGN_CONTIG x0, x1, x2, x3, t0
    s_mov_b32       vcc_lo, 0x15e0f27f
    v_xor_b32       \t0, 0x80000000, \x0
    v_cndmask_b32_e32 \x0, \x0, \t0, vcc_lo
    s_mov_b32       vcc_lo, 0xa9a92b68
    v_xor_b32       \t0, 0x80000000, \x1
    v_cndmask_b32_e32 \x1, \x1, \t0, vcc_lo
    s_mov_b32       vcc_lo, 0x40cc9b8f
    v_xor_b32       \t0, 0x80000000, \x2
    v_cndmask_b32_e32 \x2, \x2, \t0, vcc_lo
    s_mov_b32       vcc_lo, 0xbc57ef88
    v_xor_b32       \t0, 0x80000000, \x3
    v_cndmask_b32_e32 \x3, \x3, \t0, vcc_lo
.endm

.macro HINT8_FWHT128 x0, x1, x2, x3, t0, t1, t2, t3
    v_add_f32       \t0, \x0, \x1
    v_sub_f32       \t1, \x0, \x1
    v_add_f32       \t2, \x2, \x3
    v_sub_f32       \t3, \x2, \x3
    v_add_f32       \x0, \t0, \t2
    v_sub_f32       \x2, \t0, \t2
    v_add_f32       \x1, \t1, \t3
    v_sub_f32       \x3, \t1, \t3

    s_mov_b32       vcc_lo, 0xaaaaaaaa
    .irp rx, \x0, \x1, \x2, \x3
        v_add_f32_dpp   \t0, \rx, \rx quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
        v_sub_f32_dpp   \t1, \rx, \rx quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
        v_cndmask_b32_e32 \rx, \t0, \t1, vcc_lo
    .endr

    s_mov_b32       vcc_lo, 0xcccccccc
    .irp rx, \x0, \x1, \x2, \x3
        v_add_f32_dpp   \t0, \rx, \rx quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
        v_sub_f32_dpp   \t1, \rx, \rx quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
        v_cndmask_b32_e32 \rx, \t0, \t1, vcc_lo
    .endr

    s_mov_b32       vcc_lo, 0xf0f0f0f0
    .irp rx, \x0, \x1, \x2, \x3
        v_add_f32_dpp   \t0, \rx, \rx row_xmask:4 row_mask:0xf bank_mask:0xf
        v_sub_f32_dpp   \t1, \rx, \rx row_xmask:4 row_mask:0xf bank_mask:0xf
        v_cndmask_b32_e32 \rx, \t0, \t1, vcc_lo
    .endr

    s_mov_b32       vcc_lo, 0xff00ff00
    .irp rx, \x0, \x1, \x2, \x3
        v_add_f32_dpp   \t0, \rx, \rx row_xmask:8 row_mask:0xf bank_mask:0xf
        v_sub_f32_dpp   \t1, \rx, \rx row_xmask:8 row_mask:0xf bank_mask:0xf
        v_cndmask_b32_e32 \rx, \t0, \t1, vcc_lo
    .endr

    s_mov_b32       vcc_lo, 0xffff0000
    .irp rx, \x0, \x1, \x2, \x3
        v_permlanex16_b32 \t0, \rx, s38, s39
        v_add_f32       \t1, \t0, \rx
        v_sub_f32       \t0, \t0, \rx
        v_cndmask_b32_e32 \rx, \t1, \t0, vcc_lo
    .endr

    v_mul_f32       \x0, 0x3db504f3, \x0
    v_mul_f32       \x1, 0x3db504f3, \x1
    v_mul_f32       \x2, 0x3db504f3, \x2
    v_mul_f32       \x3, 0x3db504f3, \x3
.endm

.macro KV8_PF_QDOT dst, k_lo, k_hi, sc_s
    s_and_b32       s44, \sc_s, 0xffff
    s_lshr_b32      s45, \sc_s, 16
    v_cvt_f32_f16   v50, s44
    v_cvt_f32_f16   v51, s45
    v_bfe_i32       v48, \k_lo, 0, 8
    v_cvt_f32_i32   v48, v48
    v_mul_f32       v49, v8, v48
    v_bfe_i32       v48, \k_lo, 8, 8
    v_cvt_f32_i32   v48, v48
    v_fmac_f32      v49, v9, v48
    v_bfe_i32       v48, \k_lo, 16, 8
    v_cvt_f32_i32   v48, v48
    v_fmac_f32      v49, v10, v48
    v_ashrrev_i32   v48, 24, \k_lo
    v_cvt_f32_i32   v48, v48
    v_fmac_f32      v49, v11, v48
    v_mul_f32       \dst, v50, v49

    v_bfe_i32       v48, \k_hi, 0, 8
    v_cvt_f32_i32   v48, v48
    v_mul_f32       v49, v12, v48
    v_bfe_i32       v48, \k_hi, 8, 8
    v_cvt_f32_i32   v48, v48
    v_fmac_f32      v49, v13, v48
    v_bfe_i32       v48, \k_hi, 16, 8
    v_cvt_f32_i32   v48, v48
    v_fmac_f32      v49, v14, v48
    v_ashrrev_i32   v48, 24, \k_hi
    v_cvt_f32_i32   v48, v48
    v_fmac_f32      v49, v15, v48
    v_fmac_f32      \dst, v51, v49
.endm

.macro KV8_PF_VACC p_reg, v_lo, v_hi, sc_s
    s_and_b32       s44, \sc_s, 0xffff
    s_lshr_b32      s45, \sc_s, 16
    v_cvt_f32_f16   v50, s44
    v_cvt_f32_f16   v51, s45
    v_mul_f32       v50, \p_reg, v50
    v_mul_f32       v51, \p_reg, v51
    v_bfe_i32       v48, \v_lo, 0, 8
    v_cvt_f32_i32   v48, v48
    v_fmac_f32      v16, v50, v48
    v_bfe_i32       v48, \v_lo, 8, 8
    v_cvt_f32_i32   v48, v48
    v_fmac_f32      v17, v50, v48
    v_bfe_i32       v48, \v_lo, 16, 8
    v_cvt_f32_i32   v48, v48
    v_fmac_f32      v18, v50, v48
    v_ashrrev_i32   v48, 24, \v_lo
    v_cvt_f32_i32   v48, v48
    v_fmac_f32      v19, v50, v48

    v_bfe_i32       v48, \v_hi, 0, 8
    v_cvt_f32_i32   v48, v48
    v_fmac_f32      v20, v51, v48
    v_bfe_i32       v48, \v_hi, 8, 8
    v_cvt_f32_i32   v48, v48
    v_fmac_f32      v21, v51, v48
    v_bfe_i32       v48, \v_hi, 16, 8
    v_cvt_f32_i32   v48, v48
    v_fmac_f32      v22, v51, v48
    v_ashrrev_i32   v48, 24, \v_hi
    v_cvt_f32_i32   v48, v48
    v_fmac_f32      v23, v51, v48
.endm

.text
.globl k_qsa_attn_pf_kv8
.p2align 8
.type k_qsa_attn_pf_kv8,@function
k_qsa_attn_pf_kv8:
    s_load_b512     s[4:19], s[0:1], 0x0        // out, Q, K, V, gate, sel, pos0, nrows, scale, fast8_signs
    v_lshrrev_b32   v1, 5, v0
    v_and_b32       v0, 31, v0                  // lane
    v_readfirstlane_b32 s20, v1                 // w (wave 0..7)
    v_lshlrev_b32   v2, 4, v0                   // lane * 16
    s_waitcnt       lgkmcnt(0)

    // Derive sc_off64 = Q4_MAX_SEQ * 512 from V_cache - K_cache = Q4_MAX_SEQ * 520
    s_sub_u32       s80, s10, s8
    s_subb_u32      s81, s11, s9
    s_lshr_b32      s80, s80, 3
    s_lshl_b32      s81, s81, 29
    s_or_b32        s80, s80, s81
    s_mul_i32       s80, s80, 0xc0fc0fc1        // Q4_MAX_SEQ
    s_lshl_b32      s82, s80, 9                 // sc_off_lo
    s_lshr_b32      s83, s80, 23                // sc_off_hi

    // KV-head-major: g = (wg >= nrows), row = wg - g * nrows
    s_cmp_ge_u32    s2, s17
    s_cselect_b32   s23, 1, 0                   // g
    s_cselect_b32   s24, s17, 0
    s_sub_u32       s21, s2, s24                // row
    s_cmp_ge_u32    s21, s17
    s_cbranch_scc1  .Lexit

    s_add_u32       s25, s16, s21               // r = pos0 + row
    s_add_u32       s26, s25, 1                 // r + 1
    s_lshr_b32      s27, s26, 2                 // nv
    s_and_b32       s28, s26, 3                 // tail
    s_cmp_gt_u32    s27, 512
    s_cbranch_scc1  .Lsparse
    s_mov_b32       s30, s26                    // dense: n_cells = r + 1
    s_mov_b32       s36, 0
    s_branch        .Lsetup
.Lsparse:
    s_add_u32       s30, s28, 2048
    s_mov_b32       s36, 1
    s_lshl_b32      s35, s21, 12
    s_add_u32       s35, s35, 16
    s_add_u32       s14, s14, s35
    s_addc_u32      s15, s15, 0
.Lsetup:
    s_lshl_b32      s32, s23, 3
    s_add_u32       s32, s32, s20               // h
    s_lshl_b32      s33, s21, 4
    s_add_u32       s33, s33, s32               // rh
    s_lshl_b32      s34, s33, 10
    s_add_u32       s4, s4, s34                 // out_ptr
    s_addc_u32      s5, s5, 0
    s_add_u32       s6, s6, s34                 // Q_ptr
    s_addc_u32      s7, s7, 0
    s_add_u32       s12, s12, s34               // gate_ptr
    s_addc_u32      s13, s13, 0

    global_load_b128 v[8:11], v2, s[6:7]
    global_load_b128 v[12:15], v2, s[6:7] offset:512

    // Setup K_sc_base (s[96:97]), V_sc_base (s[98:99]) and K_i8 (s[8:9]), V_i8 (s[10:11]) for KV head g
    s_lshl_b32      s34, s23, 2                 // g * 4 (sc_f16)
    s_add_u32       s80, s82, s34
    s_addc_u32      s81, s83, 0
    s_add_u32       s96, s8, s80
    s_addc_u32      s97, s9, s81
    s_add_u32       s98, s10, s80
    s_addc_u32      s99, s11, s81
    s_lshl_b32      s34, s23, 8                 // g * 256 (q_i8)
    s_add_u32       s8, s8, s34
    s_addc_u32      s9, s9, 0
    s_add_u32       s10, s10, s34
    s_addc_u32      s11, s11, 0

    v_lshlrev_b32   v4, 2, v0                   // lane * 4
    v_mov_b32       v7, s18
    v_mul_f32_e32   v7, 0x3fb8aa3b, v7          // scale * log2(e)
    s_mov_b32       s38, 0x76543210
    s_mov_b32       s39, 0xfedcba98
    v_mov_b32       v1, 0xf1000000              // m = -2^99
    v_mov_b32       v3, 0                       // l = 0
    v_mov_b32       v16, 0
    v_mov_b32       v17, 0
    v_mov_b32       v18, 0
    v_mov_b32       v19, 0
    v_mov_b32       v20, 0
    v_mov_b32       v21, 0
    v_mov_b32       v22, 0
    v_mov_b32       v23, 0
    s_mov_b32       s40, 0
    s_waitcnt       vmcnt(0)                    // wait rotated Q'

.Lgroup:
    s_cmp_eq_u32    s36, 1
    s_cbranch_scc0  .Lcb_dense
    s_cmp_ge_u32    s40, 2048
    s_cbranch_scc1  .Lcb_tail
    s_and_b32       s41, s40, 63
    s_cmp_eq_u32    s41, 0
    s_cbranch_scc0  .Lhave_blks
    s_load_b512     s[64:79], s[14:15], 0x0
    s_add_u32       s14, s14, 64
    s_addc_u32      s15, s15, 0
    s_waitcnt       lgkmcnt(0)
.Lhave_blks:
    s_lshr_b32      s41, s40, 2
    s_and_b32       s41, s41, 15
    s_mov_b32       m0, s41
    s_nop           0
    s_movrels_b32   s41, s64
    s_lshl_b32      s41, s41, 2
    s_branch        .Lcb_done
.Lcb_tail:
    s_lshl_b32      s41, s27, 2
    s_branch        .Lcb_done
.Lcb_dense:
    s_mov_b32       s41, s40
.Lcb_done:
    // 64-bit byte offset of cell0 in q_i8 (cell0 * 512) and 32-bit offset in sc_f16 (cell0 * 8)
    s_lshl_b32      s42, s41, 9
    s_lshr_b32      s43, s41, 23
    s_add_u32       s48, s8, s42
    s_addc_u32      s49, s9, s43
    s_add_u32       s56, s10, s42
    s_addc_u32      s57, s11, s43
    s_lshl_b32      s84, s41, 3

    s_add_u32       s44, s40, 1
    s_cmp_lt_u32    s44, s30
    s_cselect_b32   s45, 512, 0
    s_cselect_b32   s80, 8, 0
    s_add_u32       s50, s48, s45
    s_addc_u32      s51, s49, 0
    s_add_u32       s58, s56, s45
    s_addc_u32      s59, s57, 0
    s_add_u32       s85, s84, s80

    s_add_u32       s44, s40, 2
    s_cmp_lt_u32    s44, s30
    s_cselect_b32   s45, 1024, 0
    s_cselect_b32   s80, 16, 0
    s_add_u32       s52, s48, s45
    s_addc_u32      s53, s49, 0
    s_add_u32       s60, s56, s45
    s_addc_u32      s61, s57, 0
    s_add_u32       s86, s84, s80

    s_add_u32       s44, s40, 3
    s_cmp_lt_u32    s44, s30
    s_cselect_b32   s45, 1536, 0
    s_cselect_b32   s80, 24, 0
    s_add_u32       s54, s48, s45
    s_addc_u32      s55, s49, 0
    s_add_u32       s62, s56, s45
    s_addc_u32      s63, s57, 0
    s_add_u32       s87, s84, s80

    global_load_b32 v24, v4, s[48:49]
    global_load_b32 v25, v4, s[48:49] offset:128
    global_load_b32 v26, v4, s[50:51]
    global_load_b32 v27, v4, s[50:51] offset:128
    global_load_b32 v28, v4, s[52:53]
    global_load_b32 v29, v4, s[52:53] offset:128
    global_load_b32 v30, v4, s[54:55]
    global_load_b32 v31, v4, s[54:55] offset:128
    global_load_b32 v32, v4, s[56:57]
    global_load_b32 v33, v4, s[56:57] offset:128
    global_load_b32 v34, v4, s[58:59]
    global_load_b32 v35, v4, s[58:59] offset:128
    global_load_b32 v36, v4, s[60:61]
    global_load_b32 v37, v4, s[60:61] offset:128
    global_load_b32 v38, v4, s[62:63]
    global_load_b32 v39, v4, s[62:63] offset:128
    s_load_b32      s88, s[96:97], s84
    s_load_b32      s89, s[96:97], s85
    s_load_b32      s90, s[96:97], s86
    s_load_b32      s91, s[96:97], s87
    s_waitcnt       vmcnt(8) lgkmcnt(0)
    KV8_PF_QDOT     v40, v24, v25, s88
    KV8_PF_QDOT     v41, v26, v27, s89
    KV8_PF_QDOT     v42, v28, v29, s90
    KV8_PF_QDOT     v43, v30, v31, s91
    s_load_b32      s92, s[98:99], s84
    s_load_b32      s93, s[98:99], s85
    s_load_b32      s94, s[98:99], s86
    s_load_b32      s95, s[98:99], s87

    .irp c, 0,1,2,3
      v_add_f32_dpp   v[40+\c], v[40+\c], v[40+\c] quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
      v_add_f32_dpp   v[40+\c], v[40+\c], v[40+\c] quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
      v_add_f32_dpp   v[40+\c], v[40+\c], v[40+\c] row_xmask:4 row_mask:0xf bank_mask:0xf
      v_add_f32_dpp   v[40+\c], v[40+\c], v[40+\c] row_xmask:8 row_mask:0xf bank_mask:0xf
      v_permlanex16_b32 v[44+\c], v[40+\c], s38, s39
      v_add_f32_e32   v[40+\c], v[40+\c], v[44+\c]
    .endr

    v_mul_f32_e32   v40, v40, v7
    v_mul_f32_e32   v41, v41, v7
    v_mul_f32_e32   v42, v42, v7
    v_mul_f32_e32   v43, v43, v7

    s_sub_u32       s44, s30, s40
    s_cmp_ge_u32    s44, 4
    s_cbranch_scc1  .Lallvalid_kv8
    v_mov_b32       v43, 0xff800000
    s_cmp_le_u32    s44, 2
    s_cbranch_scc0  .Lallvalid_kv8
    v_mov_b32       v42, 0xff800000
    s_cmp_le_u32    s44, 1
    s_cbranch_scc0  .Lallvalid_kv8
    v_mov_b32       v41, 0xff800000
.Lallvalid_kv8:
    v_max3_f32      v5, v1, v40, v41
    v_max3_f32      v5, v5, v42, v43
    v_sub_f32_e32   v6, v1, v5
    v_exp_f32_e32   v6, v6
    v_sub_f32_e32   v40, v40, v5
    v_exp_f32_e32   v40, v40
    v_sub_f32_e32   v41, v41, v5
    v_exp_f32_e32   v41, v41
    v_sub_f32_e32   v42, v42, v5
    v_exp_f32_e32   v42, v42
    v_sub_f32_e32   v43, v43, v5
    v_exp_f32_e32   v43, v43
    v_mul_f32_e32   v3, v3, v6
    v_add_f32_e32   v3, v3, v40
    v_add_f32_e32   v3, v3, v41
    v_add_f32_e32   v3, v3, v42
    v_add_f32_e32   v3, v3, v43
    v_mov_b32       v1, v5
    v_mul_f32_e32   v16, v16, v6
    v_mul_f32_e32   v17, v17, v6
    v_mul_f32_e32   v18, v18, v6
    v_mul_f32_e32   v19, v19, v6
    v_mul_f32_e32   v20, v20, v6
    v_mul_f32_e32   v21, v21, v6
    v_mul_f32_e32   v22, v22, v6
    v_mul_f32_e32   v23, v23, v6
    s_waitcnt       vmcnt(0) lgkmcnt(0)
    KV8_PF_VACC     v40, v32, v33, s92
    KV8_PF_VACC     v41, v34, v35, s93
    KV8_PF_VACC     v42, v36, v37, s94
    KV8_PF_VACC     v43, v38, v39, s95

    s_add_u32       s40, s40, 4
    s_cmp_lt_u32    s40, s30
    s_cbranch_scc1  .Lgroup

    // Fused epilogue: O = ((O' / l) H_128 [D]) * sigmoid(gate) -> out[row, h] directly.
    global_load_b128 v[8:11], v2, s[12:13]
    global_load_b128 v[12:15], v2, s[12:13] offset:512
    v_rcp_f32_e32   v3, v3
    v_mul_f32_e32   v16, v16, v3
    v_mul_f32_e32   v17, v17, v3
    v_mul_f32_e32   v18, v18, v3
    v_mul_f32_e32   v19, v19, v3
    v_mul_f32_e32   v20, v20, v3
    v_mul_f32_e32   v21, v21, v3
    v_mul_f32_e32   v22, v22, v3
    v_mul_f32_e32   v23, v23, v3
    HINT8_FWHT128   v16, v17, v18, v19, v48, v49, v50, v51
    HINT8_FWHT128   v20, v21, v22, v23, v48, v49, v50, v51
    s_cmp_lg_u32    s19, 0
    s_cbranch_scc0  .Lno_f8_sign
    FAST8_SIGN_CONTIG v16, v17, v18, v19, v48
    FAST8_SIGN_CONTIG v20, v21, v22, v23, v48
.Lno_f8_sign:
    s_waitcnt       vmcnt(0)

    .irp k, 0,1,2,3,4,5,6,7
      v_mul_f32_e32   v[8+\k], 0xbfb8aa3b, v[8+\k]
      v_exp_f32_e32   v[8+\k], v[8+\k]
      v_add_f32_e32   v[8+\k], 1.0, v[8+\k]
      v_rcp_f32_e32   v[8+\k], v[8+\k]
      v_mul_f32_e32   v[16+\k], v[16+\k], v[8+\k]
    .endr

    global_store_b128 v2, v[16:19], s[4:5]
    global_store_b128 v2, v[20:23], s[4:5] offset:512
.Lexit:
    s_endpgm
.Lk_qsa_attn_pf_kv8_end:
.size k_qsa_attn_pf_kv8, .Lk_qsa_attn_pf_kv8_end-k_qsa_attn_pf_kv8

.rodata
.p2align 6
.amdhsa_kernel k_qsa_attn_pf_kv8
    .amdhsa_user_sgpr_kernarg_segment_ptr 1
    .amdhsa_system_sgpr_workgroup_id_x 1
    .amdhsa_kernarg_size 64
    .amdhsa_group_segment_fixed_size 0
    .amdhsa_wavefront_size32 1
    .amdhsa_ieee_mode 0
    .amdhsa_dx10_clamp 0
    .amdhsa_float_denorm_mode_32 3
    .amdhsa_float_denorm_mode_16_64 3
    .amdhsa_next_free_vgpr 52
    .amdhsa_next_free_sgpr 100
.end_amdhsa_kernel
