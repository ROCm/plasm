#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Ergo paged fp8 GQA verify attention for gfx1250: QLEN query tokens per sequence, one wave per
(sequence, kv head). The WMMA query
columns are QLEN tokens x 8 Q heads, two tokens per 16-column tile (NT = ceil(QLEN/2) tiles, no wasted
columns at even QLEN), with per-column (= per-lane) causal and sliding-window bounds inside the loop.

  Q  fp8 e4m3 [num_seq, QLEN, QH, 128]   token j of a sequence sits at position L - QLEN + j (L = seq_lens)
  K  fp8 e4m3 [num_pages, KVH, 128/16, 128 (page rows), 16]    ("shuffled", kwidth 16)
  V  fp8 e4m3 [num_pages, KVH, 128/16 (row groups), 128 d, 16]
  block_table int32 [num_seq, max_pages], seq_lens int32 [num_seq]; window (0 = full attention):
  token j sees rows [max(0, pos_j + 1 - window), pos_j]
  O  bf16 [num_seq, QLEN, QH, 128]

Per page (TDM ring as A4), column tiles in groups of two: S^T = K Q_ct^T for both tiles (each K operand LDS
load feeds two WMMAs), per-lane bounds mask (boundary pages only), online softmax with per-ct m and l (the two
tiles' chains interleaved; packed fma/add; O rescale skipped when alpha == 1 in every lane), P -> fp8 in place
over S, O_ct^T += V^T P_ct^T (each V operand load feeds two WMMAs). The O tiles live in the high VGPR page
(v256 + 64 ct, reached with s_set_vgpr_msb), so a single wave holds all of them.

Split-KV, dynamic: wave w serves (seq, kvh, k) = MAP[w] (host-built; each (seq, kvh) gets NSPLIT[seq] waves).
The waves of one (seq, kvh) claim G-page granules of its page range (all pages any of its tokens can see) from
an atomic counter, so faster waves take more pages; online softmax does not care about page order, so each wave
keeps one running state and writes one result: bf16 O when NSPLIT[seq] == 1, else O/l (fp32) and
lse = m + log2(l) (log2 domain; -inf and O = 0 if it got no row) into split slot k, combined by gen_attn_merge.py.
The counters must be zero at launch; the merge kernel zeroes them for the next launch.

Kernel arguments (0x70 B, 0x78 with TS=1):
  0x00 O  0x08 Q  0x10 K  0x18 V  0x20 block_table  0x28 seq_lens
  0x30 u32 max_pages  0x34 u32 window  0x38 f32 c = log2(e)/sqrt(128)  0x3C u32 log2(KVH)
  0x40 OP f32 [num_seq, max_splits, QLEN, QH, 128]  0x48 LSE f32 [num_seq, max_splits, QLEN, QH]
  0x50 MAP int32 [num_waves]  0x58 NSPLIT int32 [num_seq]  0x60 counters: int32 at byte (seq*KVH + kvh) * 256
  0x68 u32 G (pages per claim)  0x6C u32 max_splits  (0x70 TS record buffer, 64 B per wave)
Grid: x = wave (len(MAP)), 32 threads per workgroup.
"""
import os
import pathlib

QLEN = int(os.environ.get("QLEN", "7"))
NSTAGE = int(os.environ.get("NSTAGE", "2"))
assert 1 <= QLEN <= 8
NT = (QLEN + 1) // 2
G = int(os.environ.get("G", "8"))       # pages per claim (compile time; the kernarg G must match)
assert G in (1, 2, 4, 8)
TS = os.environ.get("TS", "0") == "1"
CSH = int(os.environ.get("CSH", "8"))   # log2 byte stride between the per-(seq, kvh) counters: packed counters make
                                        # one L2 channel an atomic hot spot that slows the whole stream
L = []


def e(s=""):
    L.append(s)


def vr(a, n):
    return f"v[{a}:{a + n - 1}]"


# ---------------- register map (VGPR, low page). Column tiles are processed in groups of two (one K/V LDS
# load feeds both tiles' WMMAs; their softmax chains are interleaved); slot 0/1 = first/second tile of a group.
# v0 lane | v1 n >> 3 | v6 K lane base | v7 V lane base | v8 K slot addr | v9 V slot addr | v14 VRB | v15 claim
VNB = 1
ALP = (2, 10)            # alpha pair per slot (even-aligned for v_pk_mul_f32)
SCR = ((4, 5), (12, 13))  # scratch pair per slot
VRB, VCL = 14, 15        # VCL: page-claim atomic return (lane 0)
VM = [16 + c for c in range(4)]     # running max per column tile
VLS = [20 + c for c in range(4)]    # running sum per column tile (per-lane partial)
ACC = ((24, 25, 26, 27), (28, 29, 30, 31))   # reduction accumulators per slot
QB = 32                  # v[32 + 16 ct ...]  Q^T B operand per column tile
KV = (96, 112)           # K / V^T A operand ping-pong (16 each), shared by QK and PV
SSB = (128, 192)         # S^T tiles of slot i at SSB[i] + 8t (fp32); P^T (fp8) written in place over SSB[i]+0..15
# high page: O^T tile T of column tile ct at (high) v[64 ct + 8 T ...]
NVGPR = 256 + 64 * NT
NEG_INF = "0xff800000"
SLOT = 32768
LDS_BYTES = NSTAGE * SLOT
GROUPS = [list(range(c, min(c + 2, NT))) for c in range(0, NT, 2)]

# SGPRs: s[4:5] O  s[6:7] Q  s[8:9] K  s[10:11] V  s[12:13] BT  s[14:15] SL  s16 max_pages  s17 window  s18 c
#  s19 log2KVH  | s22 seq s23 kvh s24 L s25 lo_min s26 p0 s27 np s28 i (compute page)
#  s29 j (next page to issue) s30 compute slot s31 issue slot s[32:33] BT row ptr (&bt[seq][p0])
#  s34 phys of page j  s[36:39] TDM group0  s[40:47] TDM group1  s49 L - page start (tail)
#  s50,s51 permlanex16 sels  s52 KVH  s[53:59] tmps  s60,s61 tmp64  s62 W' (window or 0x7fffffff)
#  s63 lo_max (window start of the last token)  s64 lo_max_local  s65 hi_min_local  s66 hi of token 0
#  s[68:71] OP, LSE  s72 G (pages per claim)  s73 max_splits  s74 k (wave index within its (seq, kvh))
#  s75 write partials (nsplit > 1)  s76 next unissued page of the current granule  s77 its end  s2 its start
#  s[78:79] &counter[seq*KVH + kvh]  s92 claim pending  s93.. page held by LDS slot  s48 next page (-1: none)
#  s21 exec save  s[100:103] MAP, NSPLIT (prologue)  s[0:1] staged next granule [s0, s1), s3 its state
#  (0 unknown, 1 staged, 2 none), s[96:103] its block-table entries; BANKA: the current granule's entries
#  (s12..s17, s25, s35 are dead after the prologue)  (s80..s91 TS build)


def nops(n):
    for _ in range(n):
        e("    v_nop")


BANKA = ["s12", "s13", "s14", "s15", "s16", "s17", "s25", "s35"]   # phys pages of the current granule
LA = G // 2                       # page of a granule at which the next claim is taken and its phys pages loaded


def claim_issue():
    """Atomically claim the next G-page granule of this (seq, kvh): lane 0, returns the granule index in VCL."""
    e("    s_mov_b32     s21, exec_lo\n    s_mov_b32     exec_lo, 1")
    e(f"    v_mov_b32     v{VCL}, 1")
    e(f"    global_atomic_add_u32 v{VCL}, v0, v{VCL}, s[78:79] th:TH_ATOMIC_RETURN")
    e("    s_mov_b32     exec_lo, s21\n    s_mov_b32     s92, 1")


def take_next():
    """Wait for the pending claim: next granule [s0, s1) and its phys pages -> s[96:103] (s3 = 1), or s3 = 2 (none)."""
    lb = f".Ltk{len(L)}"
    if TS:
        e("    s_sendmsg_rtn_b64 s[86:87], sendmsg(MSG_RTN_GET_REALTIME)\n    s_wait_kmcnt  0x0\n    s_mov_b32     s89, s86")
    e("    s_wait_loadcnt 0x0")
    if TS:
        e("    s_sendmsg_rtn_b64 s[86:87], sendmsg(MSG_RTN_GET_REALTIME)\n    s_wait_kmcnt  0x0")
        e("    s_sub_co_u32  s86, s86, s89\n    s_add_co_u32  s88, s88, s86   // time waiting for claims")
    e(f"    v_readfirstlane_b32 s53, v{VCL}")
    e(f"    s_mov_b32     s92, 0\n    s_mul_i32     s0, s53, {G}")
    e(f"    s_add_co_u32  s1, s0, {G}\n    s_min_u32     s1, s1, s27")
    e(f"    s_mov_b32     s3, 2\n    s_cmp_lt_u32  s0, s27\n    s_cbranch_scc0 {lb}")
    e("    s_mov_b32     s3, 1\n    s_lshl_b32    s53, s0, 2")
    e(f"    s_load_b{32 * G}   s[96:{95 + G}], s[32:33], s53 offset:0x0   // block-table entries of the granule"
      if G > 1 else "    s_load_b32    s96, s[32:33], s53 offset:0x0")
    e(f"{lb}:")


def advance():
    """s48 = next page (local index) to issue, or -1, and its phys in s34. Granules switch from the staged next
    granule (taken at page LA of the current one, or here if it was not); then the following one is claimed."""
    lb = f".Ladv{len(L)}"
    e(f"    s_cmp_lt_u32  s76, s77\n    s_cbranch_scc1 {lb}_have")
    e(f"    s_cmp_eq_u32  s3, 0\n    s_cbranch_scc0 {lb}_known")
    take_next()                                   # slow path: first granule or a short one
    e(f"{lb}_known:")
    e(f"    s_cmp_eq_u32  s3, 2\n    s_cbranch_scc1 {lb}_none")
    e("    s_wait_kmcnt  0x0")
    for k in range(G):
        e(f"    s_mov_b32     {BANKA[k]}, s{96 + k}")
    e("    s_mov_b32     s2, s0\n    s_mov_b32     s76, s0\n    s_mov_b32     s77, s1\n    s_mov_b32     s3, 0")
    claim_issue()
    e(f"{lb}_have:")
    e("    s_sub_co_u32  s53, s76, s2                    // index in the granule")
    e(f"    s_mov_b32     s34, {BANKA[0]}")
    for k in range(1, G):
        e(f"    s_cmp_eq_u32  s53, {k}\n    s_cselect_b32 s34, {BANKA[k]}, s34")
    e("    s_mov_b32     s48, s76\n    s_add_co_u32  s76, s76, 1")
    e(f"    s_cmp_eq_u32  s53, {LA}\n    s_cbranch_scc0 {lb}_end")
    e(f"    s_cmp_eq_u32  s92, 1\n    s_cbranch_scc0 {lb}_end")
    take_next()                                   # stage the next granule while this one streams
    e(f"    s_branch      {lb}_end")
    e(f"{lb}_none:")
    e("    s_mov_b32     s48, -1")
    e(f"{lb}_end:")


def slot_sel(dst, slot):
    """dst = page held by LDS slot `slot` (SGPR)."""
    e(f"    s_mov_b32     {dst}, s93")
    for k in range(1, NSTAGE):
        e(f"    s_cmp_eq_u32  {slot}, {k}\n    s_cselect_b32 {dst}, s{93 + k}, {dst}")


def tdm_issue():
    """Issue TDM loads of page s48 (phys in s34) into issue slot s31; j++, slot++, advance to the next page."""
    for k in range(NSTAGE):
        e(f"    s_cmp_eq_u32  s31, {k}\n    s_cselect_b32 s{93 + k}, s48, s{93 + k}")
    e("    s_mul_i32     s53, s34, s52")
    e("    s_add_co_u32  s53, s53, s23")
    e("    s_lshr_b32    s61, s53, 18\n    s_lshl_b32    s60, s53, 14")
    e(f"    s_mul_i32     s54, s31, {SLOT}                 // LDS slot base")
    for base, ldsoff in (("s[8:9]", 0), ("s[10:11]", 16384)):
        lo, hi = base[2:-1].split(":")
        e(f"    s_add_co_u32  s38, s{lo}, s60\n    s_add_co_ci_u32 s39, s{hi}, s61")
        e("    s_and_b32     s39, s39, 0x1ffffff\n    s_or_b32      s39, s39, 0x80000000")
        e(f"    s_add_co_u32  s37, s54, {ldsoff}")
        e("    tensor_load_to_lds s[36:39], s[40:47]")
    e("    s_add_co_u32  s29, s29, 1")
    e(f"    s_add_co_u32  s31, s31, 1\n    s_cmp_eq_u32  s31, {NSTAGE}\n    s_cselect_b32 s31, 0, s31")
    advance()


def wait_page():
    """After issuing: wait until page i landed; allowed outstanding TDM ops = 2*(j-1-i)."""
    e("    s_sub_co_u32  s53, s29, s28\n    s_sub_co_u32  s53, s53, 1     // pages in flight after page i")
    lbl = f".Lw{len(L)}"
    for d in range(NSTAGE - 1, 0, -1):
        e(f"    s_cmp_ge_u32  s53, {d}\n    s_cbranch_scc0 {lbl}_{d}")
        e(f"    s_wait_tensorcnt {2 * d}\n    s_branch      {lbl}_end")
        e(f"{lbl}_{d}:")
    e("    s_wait_tensorcnt 0")
    e(f"{lbl}_end:")


def k_load(t, buf):
    for q in range(4):
        off = q * 4096 + 16 * (32 * (t // 2) + 8 * (t % 2))
        e(f"    ds_load_b128  {vr(KV[buf] + 4 * q, 4)}, v8 offset:{off}")


def v_load(T, buf):
    for q in range(4):
        e(f"    ds_load_b128  {vr(KV[buf] + 4 * q, 4)}, v9 offset:{16384 + q * 4096 + T * 256}")


def tok_rows(ct):
    """(tokens of column tile ct, lanes n < 16 valid?) -> second token exists?"""
    return 2 * ct + 1 < QLEN


# ================================================================== prologue
e('.amdgcn_target "amdgcn-amd-amdhsa--gfx1250"')
e(".text\n.globl ergo_verify\n.p2align 8\n.type ergo_verify,@function\nergo_verify:")
e("    global_prefetch_b8 v0, s[0:1] scope:SCOPE_SE")
e("    v_nop")
e("    s_load_b512   s[4:19], s[0:1], 0x00")
e("    s_load_b128   s[68:71], s[0:1], 0x40               // OP, LSE")
e("    s_load_b128   s[100:103], s[0:1], 0x50             // MAP, NSPLIT")
e("    s_load_b64    s[78:79], s[0:1], 0x60               // counters")
e("    s_load_b64    s[72:73], s[0:1], 0x68               // G, max_splits")
if TS:
    # s[80:81] t_start  s82 t_loop0  s83 t_loopend  s84 wait sum  s85 t tmp  s[90:91] TS buffer
    e("    s_load_b64    s[90:91], s[0:1], 0x70")
    e("    s_sendmsg_rtn_b64 s[80:81], sendmsg(MSG_RTN_GET_REALTIME)")
    e("    s_mov_b32     s84, 0\n    s_mov_b32     s88, 0")
e("    v_and_b32     v0, 0x3ff, v0")
e("    s_wait_kmcnt  0x0")
e("    s_lshl_b32    s52, 1, s19                       // KVH")
e("    s_lshl_b32    s53, ttmp9, 2")
e("    s_load_b32    s53, s[100:101], s53 offset:0x0    // MAP[wave] = (seq*KVH + kvh) << 8 | k")
e("    s_wait_kmcnt  0x0")
e("    s_and_b32     s74, s53, 0xff                     // k")
e("    s_lshr_b32    s53, s53, 8")
e(f"    s_lshl_b32    s54, s53, {CSH}\n    s_add_co_u32  s78, s78, s54\n    s_add_co_ci_u32 s79, s79, 0   // &counter")
e("    s_lshr_b32    s22, s53, s19                     // seq")
e("    s_sub_co_u32  s54, s52, 1\n    s_and_b32     s23, s53, s54     // kvh")
e("    s_lshl_b32    s53, s22, 2")
e("    s_load_b32    s24, s[14:15], s53 offset:0x0")
e("    s_load_b32    s75, s[102:103], s53 offset:0x0     // nsplit of this sequence")
e("    s_wait_kmcnt  0x0")
e("    s_mov_b32     s20, s75\n    s_mov_b32     s21, 0")
e("    s_cmp_gt_u32  s75, 1\n    s_cselect_b32 s75, 1, 0")
e("    s_cmp_eq_u32  s24, 0\n    s_cbranch_scc1 .Lexit                 // empty sequence")
# W' = window, or "infinite" for full attention; lo_min = max(0, L - QLEN + 1 - W'), lo_max = max(0, L - W')
e("    s_cmp_eq_u32  s17, 0\n    s_cselect_b32 s62, 0x7fffffff, s17")
e(f"    s_sub_co_i32  s25, s24, {QLEN - 1}\n    s_sub_co_i32  s25, s25, s62\n    s_max_i32     s25, s25, 0   // lo_min")
e("    s_sub_co_i32  s63, s24, s62\n    s_max_i32     s63, s63, 0          // lo_max")
e("    s_lshr_b32    s26, s25, 7                       // p0")
e("    s_sub_co_u32  s53, s24, 1\n    s_lshr_b32    s53, s53, 7\n    s_sub_co_u32  s27, s53, s26\n    s_add_co_u32  s27, s27, 1   // np")
# dynamic split: the waves of this (seq, kvh) claim G-page granules of [p0, p0 + np) from its counter
e("    s_mov_b32     s76, 0\n    s_mov_b32     s77, 0\n    s_mov_b32     s92, 0\n    s_mov_b32     s3, 0")
claim_issue()
# &bt[seq][p0]
e("    s_mul_i32     s53, s22, s16\n    s_add_co_u32  s53, s53, s26\n    s_lshl_b32    s53, s53, 2")
e("    s_add_co_u32  s32, s12, s53\n    s_add_co_ci_u32 s33, s13, 0")
advance()
# TDM group1: 64x64 tile of 4-byte elements, tensor 64x64, row pitch 64 (= 16 KB contiguous)
e("    s_mov_b32     s40, 2 << 16\n    s_mov_b32     s41, 64 << 16\n    s_mov_b32     s42, 64 << 16")
e("    s_mov_b32     s43, 64 << 16\n    s_mov_b32     s44, 64\n    s_mov_b32     s45, 64")
e("    s_mov_b32     s46, 0\n    s_mov_b32     s47, 0\n    s_mov_b32     s36, 1")
e("    s_mov_b32     s50, 0x76543210\n    s_mov_b32     s51, 0xfedcba98")
# lane constants
e("    v_and_b32     v4, 15, v0                        // n = lane%16")
e("    v_lshrrev_b32 v3, 4, v0                         // h")
e(f"    v_lshrrev_b32 v{VNB}, 3, v4                     // n >> 3")
e("    v_lshrrev_b32 v5, 3, v4\n    v_lshlrev_b32 v5, 8, v5           // 16*16*(n/8)")
e("    v_and_b32     v2, 7, v4\n    v_lshl_add_u32 v5, v2, 4, v5      // + 16*(n%8)")
e("    v_lshl_add_u32 v6, v3, 11, v5                  // K lane base = h*2048 + 16*(16(n/8)+n%8)")
e("    v_lshlrev_b32 v5, 4, v4")
e("    v_lshl_add_u32 v7, v3, 11, v5                  // V lane base = h*2048 + 16*d")
# per-lane column bounds are rebuilt on mask pages from s66 = L - QLEN + 1 (hi of token 0) and n >> 3
e(f"    s_sub_co_i32  s66, s24, {QLEN - 1}")
# Q: lane (n, h) of tile ct loads token 2ct + n/8, head 8kvh + n%8, bytes 32q + 16h
for k in range(0, 16 * NT, 2):
    e(f"    v_mov_b64     v[{QB + k}:{QB + k + 1}], 0")
e(f"    s_mul_i32     s53, s22, {QLEN}\n    s_lshl_b32    s53, s53, 3\n    s_lshl_b32    s53, s53, s19   // seq*QLEN*QH")
e("    s_lshl_b32    s54, s23, 3\n    s_add_co_u32  s53, s53, s54")
e("    s_lshl_b32    s53, s53, 7\n    s_add_co_u32  s56, s6, s53\n    s_add_co_ci_u32 s57, s7, 0    // &Q[seq][0][8kvh]")
e("    s_add_co_u32  s58, s19, 10                      // log2(QH*128)")
e(f"    v_lshlrev_b32 v5, s58, v{VNB}                     // (n>>3) * QH * 128")
e("    v_and_b32     v2, 7, v4\n    v_lshl_add_u32 v5, v2, 7, v5      // + (n%8)*128")
e("    v_and_b32     v3, 16, v0\n    v_add_nc_u32  v5, v5, v3          // + 16h")
e("    s_mov_b32     s53, exec_lo")
for ct in range(NT):
    if not tok_rows(ct):
        e("    v_cmp_gt_u32  vcc_lo, 8, v4\n    s_and_b32     exec_lo, s53, vcc_lo")
    e(f"    s_lshl_b32    s54, {2 * ct}, s58                 // token 2ct row offset")
    e("    s_add_co_u32  s60, s56, s54\n    s_add_co_ci_u32 s61, s57, 0")
    for q in range(4):
        e(f"    global_load_b128 {vr(QB + 16 * ct + 4 * q, 4)}, v5, s[60:61] offset:{32 * q}")
e("    s_mov_b32     exec_lo, s53")
# accumulators
for ct in range(NT):
    e(f"    v_mov_b32     v{VM[ct]}, {NEG_INF}\n    v_mov_b32     v{VLS[ct]}, 0")
e("    s_set_vgpr_msb 0x40")
for t in range(0, 64 * NT, 2):
    e(f"    v_mov_b64     v[{t}:{t + 1}], 0")
e("    s_set_vgpr_msb 0")
# ring prologue: issue pages 0 .. min(NSTAGE-1, np)-1
e("    s_mov_b32     s28, 0\n    s_mov_b32     s29, 0\n    s_mov_b32     s30, 0\n    s_mov_b32     s31, 0")
e("    s_wait_kmcnt  0x0")
for k in range(NSTAGE - 1):
    e("    s_cmp_lt_i32  s48, 0\n    s_cbranch_scc1 .Lpro_done")
    tdm_issue()
    e("    s_wait_kmcnt  0x0")
e(".Lpro_done:")
e("    s_wait_loadcnt 0x0                              // Q resident")
e("    s_cmp_eq_u32  s29, 0\n    s_cbranch_scc1 .Lloop_done            // this wave got no page")

# ================================================================== page loop
if TS:
    e("    s_sendmsg_rtn_b64 s[86:87], sendmsg(MSG_RTN_GET_REALTIME)\n    s_wait_kmcnt  0x0\n    s_mov_b32     s82, s86")
e(".Lpage:")
e("    s_cmp_lt_i32  s48, 0\n    s_cbranch_scc1 .Lnoissue")
tdm_issue()
e(".Lnoissue:")
if TS:
    e("    s_sendmsg_rtn_b64 s[86:87], sendmsg(MSG_RTN_GET_REALTIME)\n    s_wait_kmcnt  0x0\n    s_mov_b32     s85, s86")
wait_page()
if TS:
    e("    s_sendmsg_rtn_b64 s[86:87], sendmsg(MSG_RTN_GET_REALTIME)\n    s_wait_kmcnt  0x0")
    e("    s_sub_co_u32  s86, s86, s85\n    s_add_co_u32  s84, s84, s86   // time waiting for the page")
e(f"    s_mul_i32     s53, s30, {SLOT}")
e("    v_add_nc_u32  v8, s53, v6\n    v_add_nc_u32  v9, s53, v7")
slot_sel("s53", "s30")
e("    s_add_co_u32  s53, s26, s53\n    s_lshl_b32    s53, s53, 7          // page start row")
e("    s_sub_co_i32  s49, s24, s53                     // L - start (tail)")
e("    s_sub_co_i32  s64, s63, s53                     // lo_max - start")
e(f"    s_sub_co_i32  s65, s24, s53\n    s_sub_co_i32  s65, s65, {QLEN - 1}   // hi_min - start")
e(f"    v_and_b32     v{VRB}, 16, v0\n    v_add_nc_u32  v{VRB}, s53, v{VRB}   // start + 16h")

TZ, TP = SSB[0], SSB[0] + 4   # temps (S is dead at page start)
# ---- zero the V tail rows [L - start, 128) of the last page (NaN safety: 0*NaN = NaN in WMMA)
e("    s_cmp_lt_i32  s49, 128\n    s_cbranch_scc0 .Lnotail")
for g in range(8):
    e(f"    s_cmp_ge_i32  s49, {16 * g + 16}\n    s_cbranch_scc1 .Ltail_{g}_done")
    e(f"    s_cmp_le_i32  s49, {16 * g}\n    s_cbranch_scc0 .Ltail_{g}_part")
    for k in range(0, 4, 2):
        e(f"    v_mov_b64     v[{TZ + k}:{TZ + k + 1}], 0")
    e(f"    v_sub_nc_u32  v5, v9, v7\n    v_lshl_add_u32 v5, v0, 4, v5")
    for q in range(4):
        e(f"    ds_store_b128 v5, {vr(TZ, 4)} offset:{16384 + 2048 * g + 512 * q}")
    e(f"    s_branch      .Ltail_{g}_done")
    e(f".Ltail_{g}_part:")
    e(f"    s_sub_co_i32  s55, s49, {16 * g}               // b0 (1..15)")
    for i in range(4):
        e(f"    s_sub_co_i32  s56, s55, {4 * i}\n    s_max_i32     s56, s56, 0\n    s_min_i32     s56, s56, 4")
        e("    s_lshl_b32    s56, s56, 3                      // 8*k bits")
        e("    s_bfm_b32     s57, s56, 0\n    s_cmp_eq_u32  s56, 32\n    s_cselect_b32 s57, -1, s57")
        e(f"    v_mov_b32     v{TZ + i}, s57")
    e(f"    v_sub_nc_u32  v5, v9, v7\n    v_lshl_add_u32 v5, v0, 4, v5")
    for q in range(4):
        e(f"    ds_load_b128  v[{TP}:{TP + 3}], v5 offset:{16384 + 2048 * g + 512 * q}")
        e("    s_wait_dscnt  0x0")
        for i in range(4):
            e(f"    v_and_b32     v{TP + i}, v{TP + i}, v{TZ + i}")
        e(f"    ds_store_b128 v5, v[{TP}:{TP + 3}] offset:{16384 + 2048 * g + 512 * q}")
    e(f".Ltail_{g}_done:")
e("    s_wait_dscnt  0x0")
e(".Lnotail:")

def interleave(*streams):
    """Round-robin merge of instruction lists (independent dependency chains)."""
    out, its = [], [list(x) for x in streams]
    while any(its):
        for x in its:
            if x:
                out.append(x.pop(0))
    return out


def mask_lines(ct, i):
    """-inf the S rows outside [lo, hi) of each lane's column (boundary pages only)."""
    S, (lo, hi) = SSB[i], SCR[i]
    o = []
    if tok_rows(ct):
        o.append(f"    v_add3_u32    v{hi}, s66, {2 * ct}, v{VNB}          // hi of this lane's token")
    else:
        o.append(f"    v_add_nc_u32  v{hi}, s66, {2 * ct}")
    o.append(f"    v_subrev_nc_u32 v{lo}, s62, v{hi}\n    v_max_i32     v{lo}, 0, v{lo}       // lo = max(0, hi - W')")
    o.append(f"    v_sub_nc_u32  v{lo}, v{VRB}, v{lo}          // start + 16h - lo")
    o.append(f"    v_sub_nc_u32  v{hi}, v{VRB}, v{hi}          // start + 16h - hi")
    for t in range(8):
        for r in range(8):
            k = 32 * (t // 2) + 8 * (t % 2) + r      # row = start + 16h + k ; valid iff lo <= row < hi
            o.append(f"    v_cmp_le_i32  s53, -{k}, v{lo}" if k else f"    v_cmp_le_i32  s53, 0, v{lo}")
            o.append(f"    v_cmp_gt_i32  vcc_lo, -{k}, v{hi}" if k else f"    v_cmp_gt_i32  vcc_lo, 0, v{hi}")
            o.append("    s_and_b32     vcc_lo, vcc_lo, s53")
            o.append(f"    v_cndmask_b32 v{S + 8 * t + r}, {NEG_INF}, v{S + 8 * t + r}, vcc_lo")
    return o


def softmax_phases(ct, i):
    """Online softmax of column tile ct held in slot i, as phases that can be interleaved across slots."""
    S, acc, al, (x, y), m = SSB[i], ACC[i], ALP[i], SCR[i], VM[ct]
    ph = []
    o = [f"    v_max3_num_f32 v{acc[a]}, v{S + 16 * a}, v{S + 16 * a + 1}, v{S + 16 * a + 2}" for a in range(4)]
    for j in range(3, 16, 2):
        for a in range(4):
            if j + 1 < 16:
                o.append(f"    v_max3_num_f32 v{acc[a]}, v{acc[a]}, v{S + 16 * a + j}, v{S + 16 * a + j + 1}")
            else:
                o.append(f"    v_max_num_f32 v{acc[a]}, v{acc[a]}, v{S + 16 * a + j}")
    o.append(f"    v_max3_num_f32 v{acc[0]}, v{acc[0]}, v{acc[1]}, v{acc[2]}\n    v_max_num_f32 v{acc[0]}, v{acc[0]}, v{acc[3]}")
    o.append(f"    v_permlanex16_b32 v{x}, v{acc[0]}, s50, s51")
    o.append(f"    v_max_num_f32 v{acc[0]}, v{acc[0]}, v{x}")
    o.append(f"    v_mul_f32     v{acc[0]}, s18, v{acc[0]}         // page max * c (-inf if fully masked)")
    o.append(f"    v_max_num_f32 v{y}, v{m}, v{acc[0]}             // m_new (-inf while every row so far is masked)")
    o.append(f"    v_cmp_eq_f32  vcc_lo, {NEG_INF}, v{y}\n    v_cndmask_b32 v{x}, v{y}, 0, vcc_lo   // m_use: 0 instead of -inf")
    o.append(f"    v_sub_f32     v{al}, v{m}, v{x}\n    v_exp_f32     v{al}, v{al}          // alpha = 2^(m_old - m_use)")
    o.append(f"    v_mov_b32     v{m}, v{y}\n    v_mov_b32     v{al + 1}, v{al}\n    v_mov_b32     v{y}, v{x}")
    ph.append(o)
    o = []      # p = 2^(s*c - m_use): packed fma (c from s18 in both halves), exp lagging two pairs behind
    for k in range(0, 64, 2):
        o.append(f"    v_pk_fma_f32  v[{S + k}:{S + k + 1}], v[{S + k}:{S + k + 1}], s[18:19], v[{x}:{y}] "
                 "op_sel_hi:[1,0,1] neg_lo:[0,0,1] neg_hi:[0,0,1]")
        if k >= 4:
            o += [f"    v_exp_f32     v{S + k - 4}, v{S + k - 4}", f"    v_exp_f32     v{S + k - 3}, v{S + k - 3}"]
    o += [f"    v_exp_f32     v{S + k}, v{S + k}" for k in range(60, 64)]
    ph.append(o)
    o = [f"    v_pk_add_f32  v[{acc[2 * a]}:{acc[2 * a + 1]}], v[{S + 2 * a}:{S + 2 * a + 1}], v[{S + 2 * a + 4}:{S + 2 * a + 5}]"
         for a in range(2)]                            # row sums: two packed accumulators
    for j in range(8, 64, 4):
        for a in range(2):
            o.append(f"    v_pk_add_f32  v[{acc[2 * a]}:{acc[2 * a + 1]}], v[{acc[2 * a]}:{acc[2 * a + 1]}], v[{S + j + 2 * a}:{S + j + 2 * a + 1}]")
    o.append(f"    v_pk_add_f32  v[{acc[0]}:{acc[1]}], v[{acc[0]}:{acc[1]}], v[{acc[2]}:{acc[3]}]")
    o.append(f"    v_add_f32     v{acc[0]}, v{acc[0]}, v{acc[1]}")
    o.append(f"    v_fma_f32     v{VLS[ct]}, v{VLS[ct]}, v{al}, v{acc[0]}    // l = l*alpha + sum p")
    ph.append(o)
    lbl = f".Lnors_{len(L)}_{ct}"      # O rescale, skipped when alpha == 1 in every lane (max unchanged)
    ph.append([f"    v_cmp_neq_f32 vcc_lo, 1.0, v{al}\n    s_cbranch_vccz {lbl}\n    s_set_vgpr_msb 0x41"]
              + [f"    v_pk_mul_f32  v[{64 * ct + t}:{64 * ct + t + 1}], v[{64 * ct + t}:{64 * ct + t + 1}], v[{al}:{al + 1}]"
                 for t in range(0, 64, 2)] + [f"    s_set_vgpr_msb 0\n{lbl}:"])
    # P^T fp8 in place: byte j = 8t + r of the B operand -> VGPR S + 2t + r/4, byte r%4 (reads run ahead of writes)
    o = []
    for t in range(8):
        for w in range(2):
            s0 = S + 8 * t + 4 * w
            o.append(f"    v_cvt_pk_fp8_f32 v{S + 2 * t + w}, v{s0}, v{s0 + 1}")
            o.append(f"    v_cvt_pk_fp8_f32 v{S + 2 * t + w}, v{s0 + 2}, v{s0 + 3} op_sel:[0,0,1]")
    ph.append(o)
    return ph


for gi, grp in enumerate(GROUPS):
    # ---- S^T tiles of both column tiles: each K operand load feeds len(grp) WMMAs
    k_load(0, 0)
    k_load(1, 1)
    for t in range(8):
        e(f"    s_wait_dscnt  {4 if t < 7 else 0}")
        for i, ct in enumerate(grp):
            e(f"    v_wmma_f32_16x16x128_fp8_fp8 {vr(SSB[i] + 8 * t, 8)}, {vr(KV[t % 2], 16)}, {vr(QB + 16 * ct, 16)}, 0")
        if t + 2 < 8:
            nops(1)
            k_load(t + 2, t % 2)
    nops(1)
    v_load(0, 0)                  # V operands for the PV pass, in flight under the softmax
    v_load(1, 1)
    nops(3)
    # ---- mask (boundary pages only)
    e(f"    s_cmp_gt_i32  s64, 0\n    s_cbranch_scc1 .Lmask{gi}")
    e(f"    s_cmp_lt_i32  s65, 128\n    s_cbranch_scc0 .Lnomask{gi}")
    e(f".Lmask{gi}:")
    for i, ct in enumerate(grp):          # sequential: both slots use s53 / vcc
        for ln in mask_lines(ct, i):
            e(ln)
    e(f".Lnomask{gi}:")
    # ---- online softmax, both tiles interleaved
    phs = [softmax_phases(ct, i) for i, ct in enumerate(grp)]
    for p in range(len(phs[0])):
        for ln in (sum((ph[p] for ph in phs), []) if p == 3 else interleave(*[ph[p] for ph in phs])):
            e(ln)
    # ---- O_ct^T += V^T P_ct^T  (D, C in the high page); each V operand load feeds len(grp) WMMAs
    for T in range(8):
        e(f"    s_wait_dscnt  {4 if T < 7 else 0}")
        e("    s_set_vgpr_msb 0x50")
        for i, ct in enumerate(grp):
            o = 64 * ct + 8 * T
            e(f"    v_wmma_f32_16x16x128_fp8_fp8 {vr(o, 8)}, {vr(KV[T % 2], 16)}, {vr(SSB[i], 16)}, {vr(o, 8)}")
        e("    s_set_vgpr_msb 0")
        if T + 2 < 8:
            nops(1)
            v_load(T + 2, T % 2)
    nops(4)

e("    s_add_co_u32  s28, s28, 1")
e(f"    s_add_co_u32  s30, s30, 1\n    s_cmp_eq_u32  s30, {NSTAGE}\n    s_cselect_b32 s30, 0, s30")
e("    s_wait_kmcnt  0x0                               // phys(j) prefetch")
e("    s_cmp_lt_u32  s28, s29\n    s_cbranch_scc1 .Lpage")
e(".Lloop_done:")
if TS:
    e("    s_sendmsg_rtn_b64 s[86:87], sendmsg(MSG_RTN_GET_REALTIME)\n    s_wait_kmcnt  0x0\n    s_mov_b32     s83, s86")


def ts_store():
    """Record: u32 [t_start lo, hi, loop0, loopend, end, wait sum, pages done, hw_id, seq, kvh, k, np, 0...]."""
    if not TS:
        return
    e("    s_wait_storecnt 0x0")
    e("    s_sendmsg_rtn_b64 s[86:87], sendmsg(MSG_RTN_GET_REALTIME)")
    e("    s_getreg_b32  s85, hwreg(HW_REG_WAVE_HW_ID1)")
    e("    s_wait_kmcnt  0x0")
    e("    s_lshl_b32    s89, ttmp9, 6                   // record offset")
    e("    s_add_co_u32  s90, s90, s89\n    s_add_co_ci_u32 s91, s91, 0")
    e("    s_mov_b32     exec_lo, 1\n    v_mov_b32     v95, 0")
    for i, src in enumerate(["s80", "s81", "s82", "s83", "s86", "s84", "s29", "s85", "s22", "s23", "s74", "s27", "s88"]):
        e(f"    v_mov_b32     v{96 + i}, {src}")
    for i in range(4):
        e(f"    global_store_b128 v95, v[{96 + 4 * i}:{99 + 4 * i}], s[90:91] offset:{16 * i}")


# ---- epilogue: O / l, bf16, store token 2ct + n/8, head 8kvh + n%8
e("    s_cmp_eq_u32  s75, 0\n    s_cbranch_scc0 .Lpartials")
e(f"    s_mul_i32     s53, s22, {QLEN}\n    s_lshl_b32    s53, s53, 3\n    s_lshl_b32    s53, s53, s19")
e("    s_lshl_b32    s54, s23, 3\n    s_add_co_u32  s53, s53, s54")
e("    s_lshl_b32    s53, s53, 8\n    s_add_co_u32  s56, s4, s53\n    s_add_co_ci_u32 s57, s5, 0     // &O[seq][0][8kvh]")
e("    s_add_co_u32  s58, s19, 11                      // log2(QH*256)")
e("    v_and_b32     v4, 15, v0")
e(f"    v_lshlrev_b32 v5, s58, v{VNB}\n    v_and_b32     v2, 7, v4\n    v_lshl_add_u32 v5, v2, 8, v5")
e("    v_and_b32     v3, 16, v0\n    v_add_nc_u32  v5, v5, v3          // (n>>3)*QH*256 + (n%8)*256 + 16h")
e("    s_mov_b32     s53, exec_lo")
for ct in range(NT):
    e(f"    v_permlanex16_b32 v4, v{VLS[ct]}, s50, s51")
    e(f"    v_add_f32     v{ACC[0][0]}, v{VLS[ct]}, v4\n    v_rcp_f32     v2, v{ACC[0][0]}\n    v_mov_b32     v3, v2")
    e("    s_set_vgpr_msb 0x41")
    for t in range(0, 64, 2):
        o = 64 * ct + t
        e(f"    v_pk_mul_f32  v[{o}:{o + 1}], v[{o}:{o + 1}], v[2:3]")
    e("    s_set_vgpr_msb 0x05                             // src0, src1 high")
    for T in range(8):
        for w in range(4):
            o = 64 * ct + 8 * T + 2 * w
            e(f"    v_cvt_pk_bf16_f32 v{SSB[0] + 4 * T + w}, v{o}, v{o + 1}")
    e("    s_set_vgpr_msb 0")
    if not tok_rows(ct):
        e("    v_and_b32     v4, 15, v0\n    v_cmp_gt_u32  vcc_lo, 8, v4\n    s_and_b32     exec_lo, s53, vcc_lo")
    e(f"    s_lshl_b32    s54, {2 * ct}, s58\n    s_add_co_u32  s60, s56, s54\n    s_add_co_ci_u32 s61, s57, 0")
    for T in range(8):
        e(f"    global_store_b128 v5, {vr(SSB[0] + 4 * T, 4)}, s[60:61] offset:{32 * T}")
e("    s_mov_b32     exec_lo, s53")
ts_store()
e("    s_endpgm")

# ---- split partials: OP row (tok, head) = O/l fp32 (lane (n, h) holds d = 16T + 8h + i of column n), LSE = m + log2 l
e(".Lpartials:")
e(f"    s_mul_i32     s53, s22, s73\n    s_add_co_u32  s53, s53, s74\n    s_mul_i32     s53, s53, {QLEN}")
e("    s_lshl_b32    s53, s53, 3\n    s_lshl_b32    s53, s53, s19       // (seq*max_splits + split)*QLEN*QH")
e("    s_lshl_b32    s54, s23, 3\n    s_add_co_u32  s53, s53, s54          // + 8kvh: row index")
e("    s_lshl_b32    s54, s53, 9\n    s_lshr_b32    s55, s53, 23")
e("    s_add_co_u32  s56, s68, s54\n    s_add_co_ci_u32 s57, s69, s55      // &OP row")
e("    s_lshl_b32    s54, s53, 2\n    s_lshr_b32    s55, s53, 30")
e("    s_add_co_u32  s66, s70, s54\n    s_add_co_ci_u32 s67, s71, s55      // &LSE row")
e("    s_add_co_u32  s58, s19, 3                       // log2(QH)")
e("    v_and_b32     v4, 15, v0")
e(f"    v_lshlrev_b32 v5, s58, v{VNB}\n    v_and_b32     v2, 7, v4\n    v_add_nc_u32  v5, v5, v2   // row in block")
e(f"    v_lshlrev_b32 v{VRB}, 2, v5                        // LSE byte offset")
e("    v_and_b32     v3, 16, v0\n    v_lshlrev_b32 v5, 9, v5\n    v_lshl_add_u32 v5, v3, 1, v5   // row*512 + 32h")
e("    s_mov_b32     s53, exec_lo")
e("    v_cmp_gt_u32  s76, 16, v0                        // h == 0 lanes store LSE")
for ct in range(NT):
    e(f"    v_permlanex16_b32 v4, v{VLS[ct]}, s50, s51")
    e(f"    v_add_f32     v{ACC[0][0]}, v{VLS[ct]}, v4")
    e(f"    v_rcp_f32     v2, v{ACC[0][0]}")
    e(f"    v_cmp_eq_f32  vcc_lo, 0, v{ACC[0][0]}\n    v_cndmask_b32 v2, v2, 0, vcc_lo      // l = 0: no row seen, O = 0")
    e(f"    v_mov_b32     v3, v2")
    e(f"    v_log_f32     v{ACC[0][1]}, v{ACC[0][0]}\n    v_add_f32     v{ACC[0][1]}, v{VM[ct]}, v{ACC[0][1]}   // lse")
    e("    s_set_vgpr_msb 0x01                             // src0 high: O/l into the low page")
    for t in range(0, 64, 2):
        e(f"    v_pk_mul_f32  v[{SSB[0] + t}:{SSB[0] + t + 1}], v[{64 * ct + t}:{64 * ct + t + 1}], v[2:3]")
    e("    s_set_vgpr_msb 0")
    if not tok_rows(ct):
        e("    v_and_b32     v4, 15, v0\n    v_cmp_gt_u32  vcc_lo, 8, v4\n    s_and_b32     exec_lo, s53, vcc_lo")
    e(f"    s_lshl_b32    s54, {2 * ct}, s58\n    s_lshl_b32    s55, s54, 9\n    s_lshl_b32    s59, s54, 2")
    e("    s_add_co_u32  s60, s56, s55\n    s_add_co_ci_u32 s61, s57, 0")
    for T in range(8):
        for w in range(2):
            e(f"    global_store_b128 v5, {vr(SSB[0] + 8 * T + 4 * w, 4)}, s[60:61] offset:{64 * T + 16 * w}")
    e("    s_add_co_u32  s60, s66, s59\n    s_add_co_ci_u32 s61, s67, 0")
    e("    s_and_saveexec_b32 s55, s76")
    e(f"    global_store_b32 v{VRB}, v{ACC[0][1]}, s[60:61]")
    e("    s_mov_b32     exec_lo, s55")
e("    s_mov_b32     exec_lo, s53")
ts_store()
e(".Lexit:")
e("    s_endpgm")
e(".Lergo_verify_end:\n.size ergo_verify, .Lergo_verify_end - ergo_verify")
KA_SIZE = 120 if TS else 112
TS_ARG = "\n      - { .offset: 112, .size: 8, .value_kind: global_buffer, .address_space: global }" if TS else ""
e(f"""
.rodata
.p2align 6
.amdhsa_kernel ergo_verify
    .amdhsa_user_sgpr_kernarg_segment_ptr 1
    .amdhsa_user_sgpr_count 2
    .amdhsa_kernarg_size {KA_SIZE}
    .amdhsa_wavefront_size32 1
    .amdhsa_system_sgpr_workgroup_id_x 1
    .amdhsa_system_vgpr_workitem_id 0
    .amdhsa_group_segment_fixed_size {LDS_BYTES}
    .amdhsa_next_free_vgpr {NVGPR}
    .amdhsa_next_free_sgpr 104
    .amdhsa_reserve_vcc 1
    .amdhsa_float_denorm_mode_32 3
    .amdhsa_float_denorm_mode_16_64 3
.end_amdhsa_kernel
.amdgpu_metadata
---
amdhsa.version: [ 1, 2 ]
amdhsa.kernels:
  - .name: ergo_verify
    .symbol: ergo_verify.kd
    .kernarg_segment_size: {KA_SIZE}
    .kernarg_segment_align: 8
    .group_segment_fixed_size: {LDS_BYTES}
    .private_segment_fixed_size: 0
    .wavefront_size: 32
    .sgpr_count: 106
    .vgpr_count: {NVGPR}
    .max_flat_workgroup_size: 32
    .args:
      - {{ .offset: 0,  .size: 8, .value_kind: global_buffer, .address_space: global }}
      - {{ .offset: 8,  .size: 8, .value_kind: global_buffer, .address_space: global }}
      - {{ .offset: 16, .size: 8, .value_kind: global_buffer, .address_space: global }}
      - {{ .offset: 24, .size: 8, .value_kind: global_buffer, .address_space: global }}
      - {{ .offset: 32, .size: 8, .value_kind: global_buffer, .address_space: global }}
      - {{ .offset: 40, .size: 8, .value_kind: global_buffer, .address_space: global }}
      - {{ .offset: 48, .size: 4, .value_kind: by_value }}
      - {{ .offset: 52, .size: 4, .value_kind: by_value }}
      - {{ .offset: 56, .size: 4, .value_kind: by_value }}
      - {{ .offset: 60, .size: 4, .value_kind: by_value }}
      - {{ .offset: 64, .size: 8, .value_kind: global_buffer, .address_space: global }}
      - {{ .offset: 72, .size: 8, .value_kind: global_buffer, .address_space: global }}
      - {{ .offset: 80, .size: 8, .value_kind: global_buffer, .address_space: global }}
      - {{ .offset: 88, .size: 8, .value_kind: global_buffer, .address_space: global }}
      - {{ .offset: 96, .size: 8, .value_kind: global_buffer, .address_space: global }}
      - {{ .offset: 104, .size: 4, .value_kind: by_value }}
      - {{ .offset: 108, .size: 4, .value_kind: by_value }}{TS_ARG}
...
.end_amdgpu_metadata""")
L = [x for x in L if x != ""]
name = f"ergo_verify_q{QLEN}_ns{NSTAGE}{'' if G == 8 else f'_g{G}'}{'_ts' if TS else ''}{'' if CSH == 8 else f'_c{CSH}'}.s"
out = pathlib.Path(os.environ["OUT"]) if os.environ.get("OUT") else pathlib.Path(__file__).with_name(name)
out.write_text("\n".join(L) + "\n")
print("wrote", name, sum(1 for x in L if x.strip()[:2] in ("v_", "s_", "ds", "gl", "te")), "instructions")
