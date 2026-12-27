// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

// arch/gfx1151/engines/qwen4ctx/qsa_attn_kv8.s - QSA gathered GQA decode, split-K partials,
// reading HINT8 / FAST8 H_128 8.125-bit KV8 (2 x H_128 blocks/head; 520 B/pos vs 1024 B/pos FP16).
// Same 64-byte KA_AT_* kernarg ABI as k_qsa_attn (+0x3C u32 fast8_signs); translated to gfx1201 by gfx12_asm.py.
//
// Per wave32: rotated Q'[256] in v[8:15] (lane l owns dims 4l..4l+3 and 128+4l..128+4l+3).
// Uniform sc_f16 ({f16 s_lo, f16 s_hi} = 4 B/cell) loaded via s_load_b32 into 4 SGPRs (s[88:91] / s[92:95]).
// Zero bias, zero q_sum. Chunk partials O_c' are un-rotated via H_128 (+ optional FAST8 sign XOR)
// right before storing to part_o so k_qsa_combine merges in the unrotated basis unchanged.
// Launch: block_x = 256, grid_x = nrows*2*33*256, lds 0.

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

// Compute one cell's partial Q'.K' in dst from packed signed i8x4 k_lo/k_hi and packed {s_lo, s_hi} in sc_s.
.macro KV8_QDOT dst, k_lo, k_hi, sc_s
    s_and_b32       s44, \sc_s, 0xffff
    s_lshr_b32      s45, \sc_s, 16
    v_cvt_f32_f16   v50, s44                      // scale_lo
    v_cvt_f32_f16   v51, s45                      // scale_hi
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
    v_mul_f32       \dst, v50, v49                // scale_lo * dot_lo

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
    v_fmac_f32      \dst, v51, v49                // + scale_hi * dot_hi
.endm

// Accumulate O'[16..23] += (p * scale) * v_i8 for one cell.
.macro KV8_VACC p_reg, v_lo, v_hi, sc_s
    s_and_b32       s44, \sc_s, 0xffff
    s_lshr_b32      s45, \sc_s, 16
    v_cvt_f32_f16   v50, s44                      // scale_lo
    v_cvt_f32_f16   v51, s45                      // scale_hi
    v_mul_f32       v50, \p_reg, v50              // p * scale_lo
    v_mul_f32       v51, \p_reg, v51              // p * scale_hi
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
.globl k_qsa_attn_kv8
.p2align 8
.type k_qsa_attn_kv8,@function
k_qsa_attn_kv8:
    s_load_b512     s[4:19], s[0:1], 0x0        // Q, K, V, sel, part_o, part_ml, pos0, nrows, scale, fast8_signs
    v_lshrrev_b32   v1, 5, v0
    v_and_b32       v0, 31, v0                  // lane
    v_readfirstlane_b32 s20, v1                 // w (wave in workgroup)
    v_lshlrev_b32   v2, 4, v0                   // lane*16
    s_waitcnt       lgkmcnt(0)
    // Derive sc_off64 = Q4_MAX_SEQ * 512 from V_cache - K_cache = Q4_MAX_SEQ * 520
    s_sub_u32       s80, s8, s6
    s_subb_u32      s81, s9, s7
    s_lshr_b32      s80, s80, 3
    s_lshl_b32      s81, s81, 29
    s_or_b32        s80, s80, s81
    s_mul_i32       s80, s80, 0xc0fc0fc1        // Q4_MAX_SEQ
    s_lshl_b32      s82, s80, 9                 // sc_off_lo
    s_lshr_b32      s83, s80, 23                // sc_off_hi
    // chunk-major order: wg = (chunk*2 + g)*nrows + row
    v_cvt_f32_u32   v4, s2
    v_add_f32       v4, 0.5, v4
    v_cvt_f32_u32   v5, s17
    v_rcp_f32       v5, v5
    s_waitcnt_depctr depctr_va_vdst(0)
    v_mul_f32       v4, v4, v5
    v_cvt_u32_f32   v4, v4
    v_readfirstlane_b32 s24, v4
    s_mul_i32       s21, s24, s17
    s_sub_u32       s21, s2, s21                // row
    s_and_b32       s23, s24, 1                 // g
    s_lshr_b32      s22, s24, 1                 // chunk
    s_cmp_ge_u32    s21, s17
    s_cbranch_scc1  .Lexit
    s_add_u32       s25, s16, s21               // r
    s_add_u32       s26, s25, 1                 // r+1
    s_lshr_b32      s27, s26, 2                 // nv
    s_and_b32       s28, s26, 3                 // tail cells
    s_lshl_b32      s31, s22, 6                 // chunk*64
    s_cmp_gt_u32    s27, 512
    s_cbranch_scc1  .Lsparse
    s_mov_b32       s30, s26                    // dense: n_cells = r+1
    s_mov_b32       s36, 0
    s_mov_b32       s37, s31
    s_branch        .Lncells
.Lsparse:
    s_add_u32       s30, s28, 2048              // n_cells = 2048 + tail
    s_cmp_ge_u32    s22, 32
    s_cbranch_scc1  .Ltailchunk
    s_mov_b32       s36, 1
    s_lshl_b32      s35, s21, 12                // row*4096 + 16 + chunk*64
    s_add_u32       s35, s35, s31
    s_add_u32       s35, s35, 16
    s_add_u32       s10, s10, s35
    s_addc_u32      s11, s11, 0
    s_load_b512     s[64:79], s[10:11], 0x0     // chunk's 16 block ids
    s_branch        .Lncells
.Ltailchunk:
    s_mov_b32       s36, 2
    s_lshl_b32      s37, s27, 2
.Lncells:
    s_add_u32       s29, s30, 63
    s_lshr_b32      s29, s29, 6                 // n_chunks
    s_cmp_ge_u32    s22, s29
    s_cbranch_scc1  .Lexit
    s_sub_u32       s30, s30, s31
    s_min_u32       s30, s30, 64                // cnt: entries in this chunk
    // h = g*8 + w; Q' row (row*16 + h)
    s_lshl_b32      s32, s23, 3
    s_add_u32       s32, s32, s20               // h
    s_lshl_b32      s33, s21, 4
    s_add_u32       s33, s33, s32               // rh = row*16 + h
    s_lshl_b32      s34, s33, 10
    s_add_u32       s4, s4, s34
    s_addc_u32      s5, s5, 0
    global_load_b128 v[8:11], v2, s[4:5]
    global_load_b128 v[12:15], v2, s[4:5] offset:512
    // Setup K_sc_base (s[96:97]), V_sc_base (s[98:99]) and K_i8_base (s[6:7]), V_i8_base (s[8:9]) for KV head g
    s_lshl_b32      s34, s23, 2                 // g * 4 (sc_f16)
    s_add_u32       s80, s82, s34
    s_addc_u32      s81, s83, 0
    s_add_u32       s96, s6, s80                // K_sc_base + g*4
    s_addc_u32      s97, s7, s81
    s_add_u32       s98, s8, s80                // V_sc_base + g*4
    s_addc_u32      s99, s9, s81
    s_lshl_b32      s34, s23, 8                 // g * 256 (q_i8)
    s_add_u32       s6, s6, s34
    s_addc_u32      s7, s7, 0
    s_add_u32       s8, s8, s34
    s_addc_u32      s9, s9, 0
    v_lshlrev_b32   v4, 2, v0                   // lane*4 (q_i8 b32 offset)
    v_mov_b32       v7, s18
    v_mul_f32_e32   v7, 0x3fb8aa3b, v7          // scale * log2(e)
    s_mov_b32       s38, 0x76543210
    s_mov_b32       s39, 0xfedcba98
    v_mov_b32       v1, 0xf1000000              // m = -2^99
    v_mov_b32       v3, 0                       // l
    v_mov_b32       v16, 0
    v_mov_b32       v17, 0
    v_mov_b32       v18, 0
    v_mov_b32       v19, 0
    v_mov_b32       v20, 0
    v_mov_b32       v21, 0
    v_mov_b32       v22, 0
    v_mov_b32       v23, 0
    s_mov_b32       s40, 0                      // i: list entry in chunk (step 4)
    s_waitcnt       vmcnt(0) lgkmcnt(0)         // wait Q' and block ids (mode 1)
.Lgroup:
    s_cmp_eq_u32    s36, 1
    s_cbranch_scc0  .Lcb_lin
    s_lshr_b32      s41, s40, 2
    s_mov_b32       m0, s41
    s_nop           0
    s_movrels_b32   s41, s64                    // block id
    s_lshl_b32      s41, s41, 2                 // first cell of block
    s_branch        .Lcb_done
.Lcb_lin:
    s_add_u32       s41, s37, s40
.Lcb_done:
    // 64-bit byte offset of cell s41 in q_i8 (cell * 512) and 32-bit offset in sc_f16 (cell * 8)
    s_lshl_b32      s42, s41, 9
    s_lshr_b32      s43, s41, 23
    s_add_u32       s48, s6, s42
    s_addc_u32      s49, s7, s43
    s_add_u32       s56, s8, s42
    s_addc_u32      s57, s9, s43
    s_lshl_b32      s84, s41, 3                 // sc_off0 = cell * 8 (<= 8 MiB at 1M ctx)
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
    // Load 4 cells of q_K_i8 -> v[24:31] (8 x b32), 4 cells of q_V_i8 -> v[32:39] (8 x b32)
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
    // Load sc_K for all 4 cells into s[88:91] (4 B each)
    s_load_b32      s88, s[96:97], s84
    s_load_b32      s89, s[96:97], s85
    s_load_b32      s90, s[96:97], s86
    s_load_b32      s91, s[96:97], s87
    s_waitcnt       vmcnt(8) lgkmcnt(0)         // K i8 rows & sc_K[0..3] ready; V still in flight
    KV8_QDOT        v40, v24, v25, s88
    KV8_QDOT        v41, v26, v27, s89
    KV8_QDOT        v42, v28, v29, s90
    KV8_QDOT        v43, v30, v31, s91
    // Start loading sc_V for all 4 cells into s[92:95] while reducing scores & running softmax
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
    v_max3_f32      v5, v5, v42, v43            // m_new
    v_sub_f32_e32   v6, v1, v5
    v_exp_f32_e32   v6, v6                      // alpha = exp2(m - m_new)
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
    s_waitcnt       vmcnt(0) lgkmcnt(0)         // V i8 rows & sc_V[0..3] ready
    KV8_VACC        v40, v32, v33, s92
    KV8_VACC        v41, v34, v35, s93
    KV8_VACC        v42, v36, v37, s94
    KV8_VACC        v43, v38, v39, s95
    s_add_u32       s40, s40, 4
    s_cmp_lt_u32    s40, s30
    s_cbranch_scc1  .Lgroup
    // Un-rotate chunk partial O_c' -> O_c = O_c' H_128 [D] so k_qsa_combine stays in standard basis
    HINT8_FWHT128   v16, v17, v18, v19, v48, v49, v50, v51
    HINT8_FWHT128   v20, v21, v22, v23, v48, v49, v50, v51
    s_cmp_lg_u32    s19, 0
    s_cbranch_scc0  .Lno_f8_sign
    FAST8_SIGN_CONTIG v16, v17, v18, v19, v48
    FAST8_SIGN_CONTIG v20, v21, v22, v23, v48
.Lno_f8_sign:
    // Write chunk partials: idx = (row*16 + h)*33 + chunk
    s_mul_i32       s44, s33, 33
    s_add_u32       s44, s44, s22
    s_lshl_b32      s45, s44, 10
    s_add_u32       s12, s12, s45
    s_addc_u32      s13, s13, 0
    global_store_b128 v2, v[16:19], s[12:13]
    global_store_b128 v2, v[20:23], s[12:13] offset:512
    s_lshl_b32      s45, s44, 3
    s_add_u32       s14, s14, s45
    s_addc_u32      s15, s15, 0
    v_mov_b32       v6, v1
    v_mov_b32       v7, v3
    v_mov_b32       v24, 0
    v_cmp_eq_u32_e32 vcc_lo, 0, v0
    s_and_saveexec_b32 s46, vcc_lo
    global_store_b64 v24, v[6:7], s[14:15]
    s_mov_b32       exec_lo, s46
.Lexit:
    s_endpgm
.Lk_qsa_attn_kv8_end:
.size k_qsa_attn_kv8, .Lk_qsa_attn_kv8_end-k_qsa_attn_kv8

.rodata
.p2align 6
.amdhsa_kernel k_qsa_attn_kv8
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
