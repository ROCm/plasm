// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

// qsa_qk_rope_kv8.s - k_qsa_qk_rope_kv8 (gfx1151, translated to gfx1201).
// Per-head QK-RMSNorm + partial RoPE (rotary_dim=64, HD=256) + HINT8 / FAST8 H_128 8.125-bit KV8 store.
// Grid: (B_tok, 1, 1), block: (32, 1, 1); 2 x H_128 blocks/head, 520 B/pos (512 B q_i8 + 8 B sc_f16).
// Kernarg +0x50 u32 fast8_signs: 1 = FAST8 H_128 (SplitMix64 sign XOR before H_128), 0 = pure HINT8 H_128.

.amdgcn_target "amdgcn-amd-amdhsa--gfx1151"
.include "qsa_rope.inc"

// Apply SplitMix64 seed=0 bit-0 sign XOR on 128 dims in contiguous 4-per-lane layout (d = 4*lane + r).
// Masks C0..C3 are de-interleaved from M0=0xC331F555, M1=0xD9B5E8FE, M2=0x7D386C8A, M3=0xA4A9A903.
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

// Apply SplitMix64 seed=0 bit-0 sign XOR on 128 dims in strided-32 layout (d = 32*r + lane).
.macro FAST8_SIGN_STRIDED x0, x1, x2, x3, t0
    s_mov_b32       vcc_lo, 0xc331f555
    v_xor_b32       \t0, 0x80000000, \x0
    v_cndmask_b32_e32 \x0, \x0, \t0, vcc_lo
    s_mov_b32       vcc_lo, 0xd9b5e8fe
    v_xor_b32       \t0, 0x80000000, \x1
    v_cndmask_b32_e32 \x1, \x1, \t0, vcc_lo
    s_mov_b32       vcc_lo, 0x7d386c8a
    v_xor_b32       \t0, 0x80000000, \x2
    v_cndmask_b32_e32 \x2, \x2, \t0, vcc_lo
    s_mov_b32       vcc_lo, 0xa4a9a903
    v_xor_b32       \t0, 0x80000000, \x3
    v_cndmask_b32_e32 \x3, \x3, \t0, vcc_lo
.endm

// Register-only normalized H_128 ((1/sqrt(128)) * H_128) across wave32 x 4 regs.
// Valid for both contiguous (d = 4*lane + r) and strided-32 (d = 32*r + lane) layouts because
// all 7 Walsh-Hadamard stages commute. Requires s38 = 0x76543210, s39 = 0xfedcba98.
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

// Symmetric signed i8 quantization of 128 contiguous dims (32 lanes x 4) -> packed i8x4 in qdst, f16 scale in scdst.
.macro HINT8_QUANT128_V x0, x1, x2, x3, qdst, scdst, t0, t1, t2, t3
    v_and_b32       \t0, 0x7fffffff, \x0
    v_and_b32       \t1, 0x7fffffff, \x1
    v_max_f32       \t0, \t0, \t1
    v_and_b32       \t1, 0x7fffffff, \x2
    v_and_b32       \t2, 0x7fffffff, \x3
    v_max_f32       \t1, \t1, \t2
    v_max_f32       \t0, \t0, \t1
    v_max_f32_dpp   \t0, \t0, \t0 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    v_max_f32_dpp   \t0, \t0, \t0 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    v_max_f32_dpp   \t0, \t0, \t0 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_max_f32_dpp   \t0, \t0, \t0 row_xmask:8 row_mask:0xf bank_mask:0xf
    v_permlanex16_b32 \t1, \t0, s38, s39
    v_max_f32       \t0, \t0, \t1
    v_mul_f32       \t0, 0x3c010204, \t0          // amax / 127.0f
    v_cvt_f16_f32   \scdst, \t0                   // scale_f16
    v_cvt_f32_f16   \t1, \scdst                   // f32(scale_f16)
    v_rcp_f32       \t2, \t1
    v_cmp_lt_f32_e32 vcc_lo, 0, \t1
    v_cndmask_b32_e32 \t2, 0, \t2, vcc_lo         // inv_scale (0 on zero block)
    v_mul_f32       \t3, \x0, \t2
    v_rndne_f32     \t3, \t3
    v_max_f32       \t3, 0xc2fe0000, \t3
    v_min_f32       \t3, 0x42fe0000, \t3
    v_cvt_i32_f32   \qdst, \t3
    v_and_b32       \qdst, 0xff, \qdst
    v_mul_f32       \t3, \x1, \t2
    v_rndne_f32     \t3, \t3
    v_max_f32       \t3, 0xc2fe0000, \t3
    v_min_f32       \t3, 0x42fe0000, \t3
    v_cvt_i32_f32   \t3, \t3
    v_and_b32       \t3, 0xff, \t3
    v_lshlrev_b32   \t3, 8, \t3
    v_or_b32        \qdst, \qdst, \t3
    v_mul_f32       \t3, \x2, \t2
    v_rndne_f32     \t3, \t3
    v_max_f32       \t3, 0xc2fe0000, \t3
    v_min_f32       \t3, 0x42fe0000, \t3
    v_cvt_i32_f32   \t3, \t3
    v_and_b32       \t3, 0xff, \t3
    v_lshlrev_b32   \t3, 16, \t3
    v_or_b32        \qdst, \qdst, \t3
    v_mul_f32       \t3, \x3, \t2
    v_rndne_f32     \t3, \t3
    v_max_f32       \t3, 0xc2fe0000, \t3
    v_min_f32       \t3, 0x42fe0000, \t3
    v_cvt_i32_f32   \t3, \t3
    v_lshlrev_b32   \t3, 24, \t3
    v_or_b32        \qdst, \qdst, \t3
.endm

// Symmetric signed i8 quantization of 128 strided-32 dims (32 lanes x 4) -> store q_K_i8 at off0..off3, f16 scale in scdst.
.macro HINT8_QUANT128_K x0, x1, x2, x3, scdst, off0, off1, off2, off3, t0, t1, t2, t3
    v_and_b32       \t0, 0x7fffffff, \x0
    v_and_b32       \t1, 0x7fffffff, \x1
    v_max_f32       \t0, \t0, \t1
    v_and_b32       \t1, 0x7fffffff, \x2
    v_and_b32       \t2, 0x7fffffff, \x3
    v_max_f32       \t1, \t1, \t2
    v_max_f32       \t0, \t0, \t1
    v_max_f32_dpp   \t0, \t0, \t0 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    v_max_f32_dpp   \t0, \t0, \t0 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    v_max_f32_dpp   \t0, \t0, \t0 row_xmask:4 row_mask:0xf bank_mask:0xf
    v_max_f32_dpp   \t0, \t0, \t0 row_xmask:8 row_mask:0xf bank_mask:0xf
    v_permlanex16_b32 \t1, \t0, s38, s39
    v_max_f32       \t0, \t0, \t1
    v_mul_f32       \t0, 0x3c010204, \t0          // amax / 127.0f
    v_cvt_f16_f32   \scdst, \t0
    v_cvt_f32_f16   \t1, \scdst
    v_rcp_f32       \t2, \t1
    v_cmp_lt_f32_e32 vcc_lo, 0, \t1
    v_cndmask_b32_e32 \t2, 0, \t2, vcc_lo
    v_mul_f32       \t3, \x0, \t2
    v_rndne_f32     \t3, \t3
    v_max_f32       \t3, 0xc2fe0000, \t3
    v_min_f32       \t3, 0x42fe0000, \t3
    v_cvt_i32_f32   \t3, \t3
    global_store_b8 v0, \t3, s[32:33] offset:\off0
    v_mul_f32       \t3, \x1, \t2
    v_rndne_f32     \t3, \t3
    v_max_f32       \t3, 0xc2fe0000, \t3
    v_min_f32       \t3, 0x42fe0000, \t3
    v_cvt_i32_f32   \t3, \t3
    global_store_b8 v0, \t3, s[32:33] offset:\off1
    v_mul_f32       \t3, \x2, \t2
    v_rndne_f32     \t3, \t3
    v_max_f32       \t3, 0xc2fe0000, \t3
    v_min_f32       \t3, 0x42fe0000, \t3
    v_cvt_i32_f32   \t3, \t3
    global_store_b8 v0, \t3, s[32:33] offset:\off2
    v_mul_f32       \t3, \x3, \t2
    v_rndne_f32     \t3, \t3
    v_max_f32       \t3, 0xc2fe0000, \t3
    v_min_f32       \t3, 0x42fe0000, \t3
    v_cvt_i32_f32   \t3, \t3
    global_store_b8 v0, \t3, s[32:33] offset:\off3
.endm

.text
.globl k_qsa_qk_rope_kv8
.p2align 8
.type k_qsa_qk_rope_kv8,@function
k_qsa_qk_rope_kv8:
    s_load_b512     s[4:19], s[0:1], 0x0          // Q_out, gate_out, Qfull, K_in, V_in, K_cache, V_cache, q_norm
    s_load_b128     s[20:23], s[0:1], 0x40        // k_norm, p0, nrows
    s_load_b32      s27, s[0:1], 0x50             // fast8_signs (1 = FAST8, 0 = HINT8)
    s_getpc_b64     s[36:37]
.Lpc:
    s_add_u32       s36, s36, .Ltab-.Lpc
    s_addc_u32      s37, s37, 0
    s_mov_b32       s30, 0x6dc9c883               // f64 1/(2 pi)
    s_mov_b32       s31, 0x3fc45f30
    s_mov_b32       s38, 0x76543210
    s_mov_b32       s39, 0xfedcba98
    v_lshlrev_b32   v1, 2, v0                     // l*4
    v_lshlrev_b32   v2, 4, v0                     // l*16
    global_load_b32 v3, v1, s[36:37]              // freq[l]
    s_mul_hi_u32    s24, s2, 238609295
    s_mul_i32       s25, s24, 18
    s_sub_u32       s25, s2, s25
    s_waitcnt       lgkmcnt(0)
    s_cmp_ge_u32    s24, s23
    s_cbranch_scc1  .Lend
    s_add_u32       s26, s22, s24                 // pos = p0 + row
    s_cmp_ge_u32    s25, 16
    s_cbranch_scc1  .Lkv

    // ---- Q head h: src = Qfull + row*32768 + h*2048, dst = Q_out + row*16384 + h*1024 ----
    s_mul_i32       s40, s24, 32768
    s_lshl_b32      s41, s25, 11
    s_add_u32       s40, s40, s41
    s_add_u32       s28, s8, s40
    s_addc_u32      s29, s9, 0
    s_mul_i32       s40, s24, 16384
    s_lshl_b32      s41, s25, 10
    s_add_u32       s40, s40, s41
    s_add_u32       s32, s4, s40                  // Q_out row/head
    s_addc_u32      s33, s5, 0
    s_add_u32       s42, s6, s40                  // gate_out row/head
    s_addc_u32      s43, s7, 0
    s_mov_b64       s[34:35], s[18:19]            // q_norm
    global_load_b128 v[24:27], v2, s[28:29] offset:1024
    global_load_b128 v[28:31], v2, s[28:29] offset:1536
    s_branch        .Lnorm

.Lkv:
    // ---- KV head kvh = h-16: src = K_in/V_in + row*2048 + kvh*1024 (F32) ----
    s_sub_u32       s41, s25, 16                  // kvh (0 or 1)
    s_lshl_b32      s46, s41, 10
    s_lshl_b32      s40, s24, 11
    s_add_u32       s40, s40, s46
    s_add_u32       s28, s10, s40
    s_addc_u32      s29, s11, 0
    s_add_u32       s44, s12, s40                 // V_in row/head
    s_addc_u32      s45, s13, 0
    // Derive sc_off64 = Q4_MAX_SEQ * 512 from V_cache - K_cache = Q4_MAX_SEQ * 520
    s_sub_u32       s46, s16, s14
    s_subb_u32      s47, s17, s15
    s_lshr_b32      s46, s46, 3
    s_lshl_b32      s47, s47, 29
    s_or_b32        s46, s46, s47                 // Q4_MAX_SEQ * 65
    s_mul_i32       s46, s46, 0xc0fc0fc1          // Q4_MAX_SEQ (exact: 65 * 0xc0fc0fc1 == 1 mod 2^32)
    s_lshl_b32      s48, s46, 9                   // sc_off_lo = Q4_MAX_SEQ * 512
    s_lshr_b32      s49, s46, 23                  // sc_off_hi
    // q_i8 dst: K_cache/V_cache + pos*512 + kvh*256 (64-bit safe)
    s_lshl_b32      s40, s26, 9
    s_lshr_b32      s47, s26, 23
    s_lshl_b32      s46, s41, 8                   // kvh*256
    s_add_u32       s40, s40, s46
    s_addc_u32      s47, s47, 0
    s_add_u32       s32, s14, s40                 // K_q_ptr
    s_addc_u32      s33, s15, s47
    s_add_u32       s42, s16, s40                 // V_q_ptr
    s_addc_u32      s43, s17, s47
    // sc_f16 dst: K_cache/V_cache + sc_off64 + pos*8 + kvh*4 (64-bit safe)
    s_lshl_b32      s40, s26, 3
    s_lshr_b32      s47, s26, 29
    s_lshl_b32      s46, s41, 2                   // kvh*4
    s_add_u32       s40, s40, s46
    s_addc_u32      s47, s47, 0
    s_add_u32       s40, s40, s48
    s_addc_u32      s47, s47, s49
    s_add_u32       s50, s14, s40                 // K_sc_ptr
    s_addc_u32      s51, s15, s47
    s_add_u32       s52, s16, s40                 // V_sc_ptr
    s_addc_u32      s53, s17, s47
    s_mov_b64       s[34:35], s[20:21]            // k_norm
    global_load_b128 v[24:27], v2, s[44:45]
    global_load_b128 v[28:31], v2, s[44:45] offset:512

.Lnorm:
    global_load_b32 v8,  v1, s[28:29]
    global_load_b32 v9,  v1, s[28:29] offset:128
    global_load_b32 v10, v1, s[28:29] offset:256
    global_load_b32 v11, v1, s[28:29] offset:384
    global_load_b32 v12, v1, s[28:29] offset:512
    global_load_b32 v13, v1, s[28:29] offset:640
    global_load_b32 v14, v1, s[28:29] offset:768
    global_load_b32 v15, v1, s[28:29] offset:896
    global_load_b32 v16, v1, s[34:35]
    global_load_b32 v17, v1, s[34:35] offset:128
    global_load_b32 v18, v1, s[34:35] offset:256
    global_load_b32 v19, v1, s[34:35] offset:384
    global_load_b32 v20, v1, s[34:35] offset:512
    global_load_b32 v21, v1, s[34:35] offset:640
    global_load_b32 v22, v1, s[34:35] offset:768
    global_load_b32 v23, v1, s[34:35] offset:896
    s_waitcnt       vmcnt(0)
    // Pass-through: unrotated F32 gate for Q heads, rotated H_128 i8 quant for V on KV heads
    s_cmp_ge_u32    s25, 16
    s_cbranch_scc1  .Lst_v_kv8
    global_store_b128 v2, v[24:27], s[42:43]
    global_store_b128 v2, v[28:31], s[42:43] offset:512
    s_branch        .Ldo_rms

.Lst_v_kv8:
    s_cmp_lg_u32    s27, 0
    s_cbranch_scc0  .Lv_no_sign
    FAST8_SIGN_CONTIG v24, v25, v26, v27, v4
    FAST8_SIGN_CONTIG v28, v29, v30, v31, v4
.Lv_no_sign:
    HINT8_FWHT128   v24, v25, v26, v27, v4, v5, v6, v7
    HINT8_FWHT128   v28, v29, v30, v31, v4, v5, v6, v7
    HINT8_QUANT128_V v24, v25, v26, v27, v24, v32, v4, v5, v6, v7
    HINT8_QUANT128_V v28, v29, v30, v31, v28, v33, v4, v5, v6, v7
    global_store_b32 v1, v24, s[42:43]
    global_store_b32 v1, v28, s[42:43] offset:128
    v_pack_b32_f16  v32, v32, v33                 // lo16 = s_lo, hi16 = s_hi
    v_cmp_eq_u32_e32 vcc_lo, 0, v0
    s_and_saveexec_b32 s46, vcc_lo
    global_store_b32 v0, v32, s[52:53]
    s_mov_b32       exec_lo, s46

.Ldo_rms:
    // RMSNorm over 256 dims (exact same order as k_qsa_qk_rope)
    v_mul_f32       v4, v8, v8
    v_fmac_f32      v4, v9, v9
    v_fmac_f32      v4, v10, v10
    v_fmac_f32      v4, v11, v11
    v_fmac_f32      v4, v12, v12
    v_fmac_f32      v4, v13, v13
    v_fmac_f32      v4, v14, v14
    v_fmac_f32      v4, v15, v15
    QSA_RMS_SCALE   v4, 0x3b800000, v5            // 1/256
    v_mul_f32       v8,  v4, v8
    v_mul_f32       v9,  v4, v9
    v_mul_f32       v10, v4, v10
    v_mul_f32       v11, v4, v11
    v_mul_f32       v12, v4, v12
    v_mul_f32       v13, v4, v13
    v_mul_f32       v14, v4, v14
    v_mul_f32       v15, v4, v15
    v_mul_f32       v8,  v8,  v16
    v_mul_f32       v9,  v9,  v17
    v_mul_f32       v10, v10, v18
    v_mul_f32       v11, v11, v19
    v_mul_f32       v12, v12, v20
    v_mul_f32       v13, v13, v21
    v_mul_f32       v14, v14, v22
    v_mul_f32       v15, v15, v23
    // RoPE pair (l, l+32) at pos
    v_cvt_f32_u32   v5, s26
    v_mul_f32       v5, v5, v3                    // theta = f32(pos) * freq[l]
    QSA_ROPE        v8, v9, v5, v[32:33], v6, v7, v4
    // Orthogonal H_128 (with optional SplitMix64 sign XOR) on both Q and K halves (0..127 and 128..255)
    s_cmp_lg_u32    s27, 0
    s_cbranch_scc0  .Lqk_no_sign
    FAST8_SIGN_STRIDED v8, v9, v10, v11, v4
    FAST8_SIGN_STRIDED v12, v13, v14, v15, v4
.Lqk_no_sign:
    HINT8_FWHT128   v8, v9, v10, v11, v4, v5, v6, v7
    HINT8_FWHT128   v12, v13, v14, v15, v4, v5, v6, v7
    s_cmp_ge_u32    s25, 16
    s_cbranch_scc1  .Lst_k_kv8
    global_store_b32 v1, v8,  s[32:33]
    global_store_b32 v1, v9,  s[32:33] offset:128
    global_store_b32 v1, v10, s[32:33] offset:256
    global_store_b32 v1, v11, s[32:33] offset:384
    global_store_b32 v1, v12, s[32:33] offset:512
    global_store_b32 v1, v13, s[32:33] offset:640
    global_store_b32 v1, v14, s[32:33] offset:768
    global_store_b32 v1, v15, s[32:33] offset:896
    s_branch        .Lend

.Lst_k_kv8:
    HINT8_QUANT128_K v8,  v9,  v10, v11, v20, 0,   32,  64,  96,  v4, v5, v6, v7
    HINT8_QUANT128_K v12, v13, v14, v15, v21, 128, 160, 192, 224, v4, v5, v6, v7
    v_pack_b32_f16  v20, v20, v21                 // lo16 = s_lo, hi16 = s_hi
    v_cmp_eq_u32_e32 vcc_lo, 0, v0
    s_and_saveexec_b32 s46, vcc_lo
    global_store_b32 v0, v20, s[50:51]
    s_mov_b32       exec_lo, s46

.Lend:
    s_endpgm
.p2align 2
.Ltab:
.include "qsa_rope_tab.inc"
.Lk_qsa_qk_rope_kv8_end:
.size k_qsa_qk_rope_kv8, .Lk_qsa_qk_rope_kv8_end-k_qsa_qk_rope_kv8

.rodata
.p2align 6
.amdhsa_kernel k_qsa_qk_rope_kv8
    .amdhsa_user_sgpr_kernarg_segment_ptr 1
    .amdhsa_system_sgpr_workgroup_id_x 1
    .amdhsa_kernarg_size 88
    .amdhsa_group_segment_fixed_size 0
    .amdhsa_wavefront_size32 1
    .amdhsa_ieee_mode 0
    .amdhsa_dx10_clamp 0
    .amdhsa_float_denorm_mode_32 3
    .amdhsa_float_denorm_mode_16_64 3
    .amdhsa_next_free_vgpr 34
    .amdhsa_next_free_sgpr 56
.end_amdhsa_kernel
