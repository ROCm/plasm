#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Split-KV merge for ergo_verify (gen_attn_verify.py / gen_attn_verify2.py, NSPLIT > 1).

One wave per output row (seq, tok, head): with lse_i = m_i + log2(l_i) and OP_i = O_i / l_i of split i,
  O = sum_i 2^(lse_i - M) OP_i / sum_i 2^(lse_i - M),   M = max_i lse_i,   written as bf16.
Sequences with NSPLIT 1 were written by ergo_verify directly and are skipped here. Any split count
(blocks of 32 splits, one per lane).

Kernel arguments (0x30 B):
  0x00 O bf16 [num_seq, QLEN, QH, 128]  0x08 OP f32 [num_seq, max_splits, QLEN, QH, 128]
  0x10 LSE f32 [num_seq, max_splits, QLEN, QH]  0x18 NSPLIT int32 [num_seq]
  0x20 counters, int32 every 256 B per (seq, kvh) (zeroed here for the next ergo_verify launch)  0x28 u32 max_splits
  0x2C u32 log2(KVH)
Grid: x = tok*QH + head (QLEN*QH), y = seq; 32 threads per workgroup.
"""
import os
import pathlib

QLEN = int(os.environ.get("QLEN", "7"))
PB = os.environ.get("PB", "0") == "1"   # OP partials in bf16 (row 256 B; gen_attn_verify2.py PB=1) instead of fp32
OPSH = 8 if PB else 9
L = []


def e(s=""):
    L.append(s)


# permlane16 selects for lane ^ 1, 2, 4, 8 within a 16-lane row
XOR_SEL = {1: (0x67452301, 0xefcdab89), 2: (0x54761032, 0xdcfe98ba), 4: (0x32107654, 0xba98fedc),
           8: (0xfedcba98, 0x76543210)}


def wave_reduce(op, v, tmp):
    for x in (1, 2, 4, 8):
        lo, hi = XOR_SEL[x]
        e(f"    s_mov_b32     s40, {hex(lo)}\n    s_mov_b32     s41, {hex(hi)}")
        e(f"    v_permlane16_b32 v{tmp}, v{v}, s40, s41")
        e(f"    {op} v{v}, v{v}, v{tmp}")
    e("    s_mov_b32     s40, 0x76543210\n    s_mov_b32     s41, 0xfedcba98")
    e(f"    v_permlanex16_b32 v{tmp}, v{v}, s40, s41")
    e(f"    {op} v{v}, v{v}, v{tmp}")


e('.amdgcn_target "amdgcn-amd-amdhsa--gfx1250"')
e(".text\n.globl ergo_verify_merge\n.p2align 8\n.type ergo_verify_merge,@function\nergo_verify_merge:")
e("    s_load_b256   s[4:11], s[0:1], 0x00               // O, OP, LSE, NSPLIT")
e("    s_load_b128   s[12:15], s[0:1], 0x20              // counters, max_splits, log2KVH")
e("    v_and_b32     v0, 0x3ff, v0")
e("    s_mov_b32     s16, ttmp9                          // row = tok*QH + head")
e("    s_and_b32     s17, ttmp7, 0xffff                  // seq")
e("    s_wait_kmcnt  0x0")
# row 0 of each sequence zeroes its page-claim counters (for the next ergo_verify launch)
e("    s_cmp_eq_u32  s16, 0\n    s_cbranch_scc0 .Lnoreset")
e("    s_lshl_b32    s53, 1, s15                         // KVH")
e("    s_mov_b32     s50, exec_lo")
e("    v_cmp_gt_u32  vcc_lo, s53, v0\n    s_and_b32     exec_lo, s50, vcc_lo")
e("    s_mul_i32     s54, s17, s53\n    s_lshl_b32    s54, s54, 8     // counters 256 B apart")
e("    s_add_co_u32  s56, s12, s54\n    s_add_co_ci_u32 s57, s13, 0")
e("    v_lshlrev_b32 v1, 8, v0\n    v_mov_b32     v2, 0")
e("    global_store_b32 v1, v2, s[56:57]")
e("    s_mov_b32     exec_lo, s50")
e(".Lnoreset:")
e("    s_lshl_b32    s53, s17, 2\n    s_load_b32    s22, s[10:11], s53 offset:0x0   // nsplit")
e("    s_wait_kmcnt  0x0")
e("    s_cmp_le_u32  s22, 1\n    s_cbranch_scc1 .Lexit                 // single split: written by ergo_verify")
# row indices: split stride QLQH = QLEN*QH rows; base = seq*max_splits*QLQH + row
e(f"    s_add_co_u32  s53, s15, 3\n    s_lshl_b32    s24, {QLEN}, s53      // QLQH")
e("    s_mul_i32     s25, s17, s14\n    s_mul_i32     s25, s25, s24\n    s_add_co_u32  s25, s25, s16   // base row")
# splits are taken in blocks of 32 (lane l <-> split 32b + l); pass 1: M = max lse
e("    s_lshl_b32    s53, s25, 2\n    s_lshr_b32    s54, s25, 30")
e("    s_add_co_u32  s26, s8, s53\n    s_add_co_ci_u32 s27, s9, s54      // &LSE[base]")
e("    v_mul_lo_u32  v1, v0, s24\n    v_lshlrev_b32 v1, 2, v1              // lane * QLQH * 4")
e("    s_lshl_b32    s46, s24, 7                         // block stride: 32 * QLQH * 4 bytes")
e("    s_mov_b32     s50, exec_lo")
e("    v_mov_b32     v6, 0xff800000")
e("    s_mov_b32     s31, 0                              // block first split")
e("    s_mov_b32     s60, s26\n    s_mov_b32     s61, s27")
e(".Lmax:")
e("    v_mov_b32     v3, 0xff800000")
e("    v_add_nc_u32  v5, s31, v0\n    v_cmp_gt_u32  vcc_lo, s22, v5\n    s_and_b32     exec_lo, s50, vcc_lo")
e("    global_load_b32 v3, v1, s[60:61]")
e("    s_mov_b32     exec_lo, s50")
e("    s_wait_loadcnt 0x0")
e("    v_max_num_f32 v6, v6, v3")
e("    s_add_co_u32  s60, s60, s46\n    s_add_co_ci_u32 s61, s61, 0")
e("    s_add_co_u32  s31, s31, 32")
e("    s_cmp_lt_u32  s31, s22\n    s_cbranch_scc1 .Lmax")
wave_reduce("v_max_num_f32", 6, 7)
# pass 2: per block, w = 2^(lse - M) (0 past nsplit); acc += w_i OP_i, 4 splits per step, index clamped
e(f"    s_lshl_b32    s53, s25, {OPSH}\n    s_lshr_b32    s54, s25, {32 - OPSH}")
e("    s_add_co_u32  s28, s6, s53\n    s_add_co_ci_u32 s29, s7, s54      // &OP[base]")
e(f"    s_lshl_b32    s30, s24, {OPSH}                         // split stride in bytes")
e(f"    v_lshlrev_b32 v9, {3 if PB else 4}, v0")
for k in range(10, 14):
    e(f"    v_mov_b32     v{k}, 0")
e("    v_mov_b32     v8, 0                               // per-lane sum of w")
e("    s_sub_co_u32  s32, s22, 1")
e("    s_mov_b32     s31, 0")
e("    s_mov_b32     s60, s26\n    s_mov_b32     s61, s27")
e(".Lblk:")
e("    v_mov_b32     v3, 0xff800000")
e("    v_add_nc_u32  v5, s31, v0\n    v_cmp_gt_u32  vcc_lo, s22, v5\n    s_and_b32     exec_lo, s50, vcc_lo")
e("    global_load_b32 v3, v1, s[60:61]")
e("    s_mov_b32     exec_lo, s50")
e("    s_wait_loadcnt 0x0")
e("    v_sub_f32     v3, v3, v6\n    v_exp_f32     v3, v3                // w, 0 for -inf")
e("    v_add_f32     v8, v8, v3")
e("    s_mov_b32     s47, 0                              // lane within block")
e(".Lacc:")
for u in range(4):
    e(f"    s_add_co_u32  s33, s31, s47\n    s_add_co_u32  s33, s33, {u}\n    s_min_u32     s33, s33, s32")
    e("    s_mul_i32     s53, s33, s30")
    e(f"    s_add_co_u32  s{34 + 2 * u}, s28, s53\n    s_add_co_ci_u32 s{35 + 2 * u}, s29, 0")
for u in range(4):
    if PB:
        e(f"    global_load_b64 v[{18 + 4 * u}:{19 + 4 * u}], v9, s[{34 + 2 * u}:{35 + 2 * u}]")
    else:
        e(f"    global_load_b128 v[{16 + 4 * u}:{19 + 4 * u}], v9, s[{34 + 2 * u}:{35 + 2 * u}]")
for u in range(4):
    e(f"    s_add_co_u32  s53, s47, {u}")
    e(f"    v_readlane_b32 s{42 + u}, v3, s53                 // 0 past nsplit (w = 0 there)")
e("    s_wait_loadcnt 0x0")
for u in range(4 if PB else 0):  # bf16 x4 in v[18:19] + 4u -> fp32 v16..19 + 4u
    b = 16 + 4 * u
    e(f"    v_lshlrev_b32 v{b}, 16, v{b + 2}\n    v_and_b32     v{b + 1}, 0xffff0000, v{b + 2}")
    e(f"    v_lshlrev_b32 v{b + 2}, 16, v{b + 3}\n    v_and_b32     v{b + 3}, 0xffff0000, v{b + 3}")
for u in range(4):
    for k in range(4):
        e(f"    v_fmac_f32    v{10 + k}, s{42 + u}, v{16 + 4 * u + k}")
e("    s_add_co_u32  s47, s47, 4")
e("    s_add_co_u32  s53, s31, s47")
e("    s_cmp_lt_u32  s53, s22\n    s_cselect_b32 s54, 1, 0")
e("    s_cmp_lt_u32  s47, 32\n    s_cselect_b32 s54, s54, 0")
e("    s_cmp_eq_u32  s54, 1\n    s_cbranch_scc1 .Lacc")
e("    s_add_co_u32  s60, s60, s46\n    s_add_co_ci_u32 s61, s61, 0")
e("    s_add_co_u32  s31, s31, 32")
e("    s_cmp_lt_u32  s31, s22\n    s_cbranch_scc1 .Lblk")
wave_reduce("v_add_f32", 8, 7)
e("    v_rcp_f32     v8, v8")
for k in range(10, 14):
    e(f"    v_mul_f32     v{k}, v{k}, v8")
# store bf16: O + (seq*QLQH + row)*256 + 8 lane
e("    v_cvt_pk_bf16_f32 v14, v10, v11\n    v_cvt_pk_bf16_f32 v15, v12, v13")
e("    s_mul_i32     s53, s17, s24\n    s_add_co_u32  s53, s53, s16")
e("    s_lshl_b32    s54, s53, 8\n    s_lshr_b32    s55, s53, 24")
e("    s_add_co_u32  s56, s4, s54\n    s_add_co_ci_u32 s57, s5, s55")
e("    v_lshlrev_b32 v9, 3, v0")
e("    global_store_b64 v9, v[14:15], s[56:57]")
e(".Lexit:")
e("    s_endpgm")
e(".Lergo_verify_merge_end:\n.size ergo_verify_merge, .Lergo_verify_merge_end - ergo_verify_merge")
e("""
.rodata
.p2align 6
.amdhsa_kernel ergo_verify_merge
    .amdhsa_user_sgpr_kernarg_segment_ptr 1
    .amdhsa_user_sgpr_count 2
    .amdhsa_kernarg_size 48
    .amdhsa_wavefront_size32 1
    .amdhsa_system_sgpr_workgroup_id_x 1
    .amdhsa_system_sgpr_workgroup_id_y 1
    .amdhsa_system_vgpr_workitem_id 0
    .amdhsa_next_free_vgpr 32
    .amdhsa_next_free_sgpr 64
    .amdhsa_reserve_vcc 1
    .amdhsa_float_denorm_mode_32 3
    .amdhsa_float_denorm_mode_16_64 3
.end_amdhsa_kernel
.amdgpu_metadata
---
amdhsa.version: [ 1, 2 ]
amdhsa.kernels:
  - .name: ergo_verify_merge
    .symbol: ergo_verify_merge.kd
    .kernarg_segment_size: 48
    .kernarg_segment_align: 8
    .group_segment_fixed_size: 0
    .private_segment_fixed_size: 0
    .wavefront_size: 32
    .sgpr_count: 66
    .vgpr_count: 32
    .max_flat_workgroup_size: 32
    .args:
      - { .offset: 0,  .size: 8, .value_kind: global_buffer, .address_space: global }
      - { .offset: 8,  .size: 8, .value_kind: global_buffer, .address_space: global }
      - { .offset: 16, .size: 8, .value_kind: global_buffer, .address_space: global }
      - { .offset: 24, .size: 8, .value_kind: global_buffer, .address_space: global }
      - { .offset: 32, .size: 8, .value_kind: global_buffer, .address_space: global }
      - { .offset: 40, .size: 4, .value_kind: by_value }
      - { .offset: 44, .size: 4, .value_kind: by_value }
...
.end_amdgpu_metadata""")
L = [x for x in L if x != ""]
name = f"ergo_verify_merge_q{QLEN}{'_pb' if PB else ''}.s"
out = pathlib.Path(os.environ["OUT"]) if os.environ.get("OUT") else pathlib.Path(__file__).with_name(name)
out.write_text("\n".join(L) + "\n")
print("wrote", name)
