# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Locate and dominator-verify all TP8 target cut anchors and per-rank exit registers across r0..r7."""

from __future__ import annotations

import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from cfg import Cfg
from spine import dominators


def find_exit_info(c: Cfg) -> dict:
    """Dynamically extract the normal exit entry point and every register it expects live."""
    I, S = c.I, c.src
    # Normal exit starts at v_cmp_eq_u32_e32 vcc_lo, 0, vNNN on step.build.body:508
    end = next(k for k in range(len(I)) if I[k][1] == "s_code_end")
    endpgms = [k for k in range(end) if I[k][1] == "s_endpgm"]
    assert len(endpgms) == 2, (c.n, len(endpgms))
    e0 = endpgms[0]
    X = next(
        k
        for k in range(e0 - 80, e0)
        if "step.build.body:508" in S[k] and re.match(r"v_cmp_eq_u32_e32 vcc_lo, 0, v\d+$", I[k][1])
    )
    v_t = re.match(r"v_cmp_eq_u32_e32 vcc_lo, 0, (v\d+)$", I[X][1])[1]
    s_m = re.match(r"s_and_b32 s\d+, (s\d+), vcc_lo$", I[X + 2][1])[1]
    # s_lshl3_add_u32 s6, s90, 0x100 -> block reg
    k_blk = next(k for k in range(X, e0) if re.match(r"s_lshl3_add_u32 s\d+, (s\d+), 0x100$", I[k][1]))
    s_b = re.match(r"s_lshl3_add_u32 s\d+, (s\d+), 0x100$", I[k_blk][1])[1]
    # s_mov_b32 s0, s95 -> rot_bid reg (never clobbered)
    k_ep = next(
        k for k in range(X, e0) if "step.tp_epoch_end:154" in S[k] and re.match(r"s_mov_b32 s\d+, (s\d+)$", I[k][1])
    )
    s_rot = re.match(r"s_mov_b32 s\d+, (s\d+)$", I[k_ep][1])[1]
    # global_store_b64 v2, v[0:1], s[12:13] offset:131024 -> cyc pair
    k_ce = next(k for k in range(X, e0) if "device.code_end:432" in S[k] and "global_store_b64" in I[k][1])
    cyc_pair = re.search(r"(s\[\d+:\d+\])", I[k_ce][1])[1]
    # Locate after-loop reload of cyc_pair and s_m to get fp_pair and v254 lane
    k_ld_cyc = next(
        k
        for k in range(X - 10000, X)
        if re.match(rf"s_load_b64 {re.escape(cyc_pair)}, (s\[\d+:\d+\]), 0x138\b", I[k][1])
    )
    fp_pair = re.search(r", (s\[\d+:\d+\]), 0x138\b", I[k_ld_cyc][1])[1]
    k_ld_m = next(
        k for k in range(k_ld_cyc - 20, k_ld_cyc + 20) if re.match(rf"v_readlane_b32 {s_m}, (v\d+), (\d+)$", I[k][1])
    )
    m_rl = re.match(rf"v_readlane_b32 {s_m}, (v\d+), (\d+)$", I[k_ld_m][1])
    assert len(endpgms) == 2, (c.n, len(endpgms))
    return {
        "X": X,
        "Xa": I[X][0],
        "v_t": v_t,
        "s_m": s_m,
        "s_b": s_b,
        "s_rot": s_rot,
        "cyc_pair": cyc_pair,
        "fp_pair": fp_pair,
        "m_vreg": m_rl[1],
        "m_lane": int(m_rl[2]),
        "endpgms": endpgms,
    }


def anchors(n: str):
    c = Cfg(n)
    I, S = c.I, c.src
    A = {}

    def first(p, t="", lo=0, hi=1 << 30):
        return next(k for k in range(len(I)) if lo <= k < hi and re.search(p, S[k]) and re.match(t, I[k][1]))

    # Loop header & bound
    A["bound"] = first("", r"s_cmp_lg_u32 s\d+, 40$")
    bound_reg = re.match(r"s_cmp_lg_u32 (s\d+), 40$", I[A["bound"]][1])[1]
    # Next instruction moves bound_reg -> layer_reg (s96)
    m_ly = re.match(rf"s_mov_b32 (s\d+), {bound_reg}$", I[A["bound"] + 1][1])
    assert m_ly, (n, I[A["bound"] + 1][1])
    layer_reg = m_ly[1]
    A["loopout"] = next(k for k in range(A["bound"], A["bound"] + 10) if I[k][1].startswith("s_get_pc_i64 s[102:103]"))

    top = first(r"^step\.target_layer:609", r"v_readfirstlane", A["bound"])
    A["loop"] = top
    hb = first(r"step\.target_layer:612", r"s_cbranch_vccz", top)
    A["help0"] = hb + 1
    assert re.search(r"step\.target_layer:624", S[hb + 1]), (n, S[hb + 1])

    A["park"] = first(r"^device\.nb_park:335", r"ds_load_b32", top)
    wsc = first(r"^device\.nb_park:338", r"s_wait_storecnt", top)
    split = first("", r"s_cbranch_vccz", wsc)
    assert c.succ[split][0] > top + 10000, (n, hex(I[split][0]), c.succ[split][0])
    A["part1"] = c.succ[split][0]
    cut = [(hb, hb + 1), (split, A["part1"])]

    # Index / cold branches leaving main body (layers 2, 8, 14, 20, 24, 28, 32, 36 or tap/engram)
    gi = []
    for lno in (914, 923, 930, 955, 982):
        q = first(rf"^step\.layer_part:{lno}\b", r"s_cbranch_scc0", top)
        assert c.succ[q][0] > top + 12000, (n, lno, hex(I[q][0]))
        gi.append(c.succ[q][0])
    assert len(set(gi)) == len(gi)
    for i, g in enumerate(gi):
        A[f"idx{i}"] = g

    # Record the stage_D, tap and Engram cold branches for L0 prefix cuts.
    # Wait: L0 has lflags = 128 | 512 (Engram entry -> 930 IS NOT taken, 980 IS NOT taken, 955/982 NOT taken).
    # Note: 914 (stage_Apub) IS NOT taken on L0 (lflags & 8 == 0), 923 (iq/iw prefetch) NOT taken on L0,
    # Exclude the index chain at 955 and stage_score at 982 from L0.
    # At 930, ENG_ENTRY selects the fallthrough path for the first layer.
    # Select index branches 914, 923, 955 and 982 with lflags bit 3.
    A["idx_only"] = [A["idx0"], A["idx1"], A["idx3"], A["idx4"]]

    # Attention / EX1 anchors
    A["a_end"] = first(r"^attention\.pf_rows:327", r"v_min_i32", top)
    A["c_end"] = first(r"^step\.layer_part:955", r"s_and_b32", A["a_end"])
    A["d_begin"] = first(r"^attention\.stage_D:1218", r"s_lshr_b32", A["c_end"])
    A["d_end"] = first(r"^step\.layer_part:1253", r"s_cmp_lt_i32", A["d_begin"])
    A["mix_end"] = first(r"^attention\.stage_E4:2159", r"s_cmp_lt_i32", A["d_end"])
    A["woa_end"] = first(r"^attention\.stage_F3:1948", r"s_cmp_lt_i32", A["mix_end"])
    A["ex1pre"] = first(r"^attention\.tp3_push:2072", r"s_and_saveexec_b32", A["woa_end"])
    A["ex1sent"] = first(r"^step\.layer_part:1305", r"v_mov_b32_e32", A["ex1pre"])

    b = first(r"^step\.layer_part:1307", r"s_cbranch_vccz", A["ex1sent"])
    A["ex1other"] = b + 1
    A["ex1poll"] = first(r"^attention\.tp3_sum:2097", r"s_and_saveexec_b32", A["ex1other"])
    A["ex1polled"] = first(r"^device\._stop_mark:771", r"s_cbranch_execnz", A["ex1poll"]) + 1
    last_tp3 = max(k for k in range(A["ex1poll"], A["part1"]) if S[k].startswith("attention.tp3_sum:"))
    A["ex1sum"] = first(r"^step\.layer_part:1307", r"s_wait_dscnt 0x0", last_tp3)
    assert I[A["ex1sum"] + 1][1] == "s_barrier_signal 2", (n, I[A["ex1sum"] + 1])
    A["ex1skip"] = A["ex1sum"] - 1
    assert I[A["ex1skip"]][1].startswith("s_or_b32 exec_lo"), (n, I[A["ex1skip"]])

    m = max(
        k
        for k in range(b, A["ex1sum"])
        if I[k][1].startswith("s_cbranch_vccz")
        and S[k].startswith("step.build.body:495")
        and c.succ[k][0] > A["ex1sum"]
    )
    A["ex1join"] = c.succ[m][0]

    # Router / MoE / EX2 anchors
    A["post_end"] = first(r"^step\.layer_part:1342", r"s_add_co_i32", A["ex1join"])
    A["ffnmix_end"] = first(r"^moe\.rslot:1527", r"s_and_b32", A["post_end"])
    q_sc = first(r"^step\.layer_part:1374", r"s_cbranch_scc0", A["ffnmix_end"])
    A["sc_begin"] = c.succ[q_sc][0]
    w_tk = first(r"^step\.layer_part:1449", r"s_cmp_lg_u32 s\d+, 0$", A["ffnmix_end"])
    A["topk_end"] = w_tk - 1
    assert I[A["topk_end"]][1].startswith("v_readfirstlane_b32") and I[A["topk_end"] - 1][1].startswith(
        "s_or_b32 exec_lo"
    ), (n, I[A["topk_end"] - 1 : A["topk_end"] + 1])
    A["part0_end"] = first(r"^step\.target_layer:612", r"s_mov_b32", A["topk_end"])

    # Part 1 (main + helpers) and Part 2 (main only)
    A["ug_end"] = first(r"^step\.layer_part:849", r"s_addk_co_i32", A["part1"])
    A["dn_end"] = first(r"^step\.target_layer:661", r"s_and_b32", A["ug_end"])
    q_p2 = first(r"^step\.layer_part:680", r"v_mov_b32_e32 v1, v0", A["dn_end"])
    assert I[q_p2 - 1][1].startswith("s_cbranch_scc1"), (n, I[q_p2 - 1])
    A["ex2sent"] = first(r"^step\.layer_part:865", r"s_and_b32", q_p2)
    A["ex2poll"] = first(r"^moe\.recv_owner_s:1806", r"s_mov_b32 s\d+, exec_lo", A["ex2sent"])
    A["ex2polled"] = first(r"^device\._stop_mark:771", r"s_cbranch_execnz", A["ex2poll"]) + 1
    A["ex2sum"] = first(r"^step\.layer_part:852", r"s_cmp_gt_i32", A["ex2polled"])
    A["ex2skip"] = A["ex2sum"] - 1
    assert I[A["ex2skip"]][1].startswith("s_or_b32 exec_lo"), (n, I[A["ex2skip"]])
    assert I[A["ex2polled"]][1].startswith("s_or_b32 exec_lo"), (n, I[A["ex2polled"]])
    assert I[A["ex1polled"]][1].startswith("s_or_b32 exec_lo"), (n, I[A["ex1polled"]])

    D = set(dominators(c, top, A["bound"], cut))
    D |= set(dominators(c, q_p2, A["bound"], cut))
    for x in (
        "a_end",
        "c_end",
        "d_begin",
        "d_end",
        "mix_end",
        "woa_end",
        "ex1pre",
        "ex1sent",
        "post_end",
        "ffnmix_end",
        "part0_end",
        "ug_end",
        "dn_end",
        "ex2sent",
        "ex2sum",
    ):
        assert A[x] in D, (n, x, hex(I[A[x]][0]), I[A[x]][1])

    H = set(dominators(c, A["help0"], A["bound"], [(split, split + 1)]))
    for x in ("park", "ug_end", "dn_end"):
        assert A[x] in H, (n, x, "not in helper dominators")

    # Verify EX1 owner/other split disconnects bound
    c2 = c.reach([top], stop={A["ex1other"], A["ex1sum"], A["ex1join"]}, edges=set(cut))
    assert A["bound"] not in c2, (n, "EX1 split did not separate bound")
    ow = set(dominators(c, m + 1, A["ex1join"], []))
    assert A["ex1sum"] in ow, (n, "ex1sum not in owner dominators")

    # Verify topk_end separates routed CTAs from part0_end
    assert A["part0_end"] not in c.reach([q_sc + 1], stop={A["topk_end"]}, edges=set(cut))
    assert A["topk_end"] in dominators(c, q_sc + 1, A["part0_end"], cut)

    ex = find_exit_info(c)
    ex["bound_reg"] = bound_reg
    ex["layer_reg"] = layer_reg
    addrs = {k: (I[v][0] if isinstance(v, int) else [I[u][0] for u in v]) for k, v in A.items()}
    return c, addrs, A, ex


if __name__ == "__main__":
    for r in range(8):
        n = f"target_r{r}"
        c, a, ix, ex = anchors(n)
        print(
            f"OK {n}: bound={ex['bound_reg']} layer={ex['layer_reg']} exit={hex(ex['Xa'])} (v_t={ex['v_t']} s_b={ex['s_b']} s_rot={ex['s_rot']} s_m={ex['s_m']}={ex['m_vreg']}[{ex['m_lane']}] cyc={ex['cyc_pair']} fp={ex['fp_pair']})"
        )
        if r == 0:
            for k, v in a.items():
                if isinstance(v, int):
                    print(f"   {k:12s} {v:#07x}  {c.I[c.at[v]][1]:44s} | {c.co(c.at[v])[:65]}")
