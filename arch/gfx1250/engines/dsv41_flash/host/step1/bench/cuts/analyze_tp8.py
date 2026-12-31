# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Aggregate and analyze TP8 real-machine-code ablation CSVs (P1..P4).

Reads read-only CSVs from the argument directory.
and prints pooled medians, IQRs, paired and chain-additive steps, error estimates,
per-rank breakdown (tray 0 vs tray 1), three-way Layer 10 split (layer / sync / GPUs),
index scaling (A / 142K / 600K), Engram, entry, tail, and draft breakdowns.
"""

import csv
import glob
import math
import os
import statistics as st
import sys
from collections import defaultdict

ABL_DIR = sys.argv[1] if len(sys.argv) > 1 else "."


def pct(vals, p):
    s = sorted(vals)
    if not s:
        return float("nan")
    idx = (len(s) - 1) * p
    lo = math.floor(idx)
    hi = math.ceil(idx)
    if lo == hi:
        return s[lo]
    return s[lo] + (s[hi] - s[lo]) * (idx - lo)


def load_csv(path):
    """Return dict[label] -> list of row dicts (timed == 1)."""
    rows = defaultdict(list)
    with open(path, newline="") as f:
        for r in csv.DictReader(f):
            if r.get("timed") != "1":
                continue
            rows[r["label"]].append(
                {
                    "round": int(r["round"]),
                    "rep": int(r["rep"]),
                    "max_gpu_us": float(r["max_gpu_us"]),
                    "ranks": [float(r[f"r{i}_us"]) for i in range(8)],
                    "ex1_skew_us": float(r["ex1_skew_us"]) if r.get("ex1_skew_us") else 0.0,
                    "wall_us": float(r["wall_us"]) if r.get("wall_us") else 0.0,
                }
            )
    return rows


def find_dirs(pattern):
    out = []
    for d in sorted(glob.glob(os.path.join(ABL_DIR, pattern))):
        csvs = glob.glob(os.path.join(d, "*.csv"))
        if csvs:
            out.append((os.path.basename(d), csvs[0]))
    return out


def pool_dirs(patterns):
    """Load and pool all matching directories."""
    per_dir = []
    pooled = defaultdict(list)
    for pat in patterns:
        for name, cpath in find_dirs(pat):
            d = load_csv(cpath)
            per_dir.append((name, d))
            for k, v in d.items():
                pooled[k].extend(v)
    return per_dir, pooled


def med_iqr(rows):
    vals = [r["max_gpu_us"] for r in rows]
    if not vals:
        return None
    return st.median(vals), pct(vals, 0.25), pct(vals, 0.75), len(vals)


def paired_step(per_dir, k_prev, k_cur):
    diffs = []
    for _, d in per_dir:
        if k_prev not in d or k_cur not in d:
            continue
        m_prev = {(r["round"], r["rep"]): r["max_gpu_us"] for r in d[k_prev]}
        m_cur = {(r["round"], r["rep"]): r["max_gpu_us"] for r in d[k_cur]}
        for key, value in m_cur.items():
            if key in m_prev:
                diffs.append(value - m_prev[key])
    if not diffs:
        return None
    return st.median(diffs), pct(diffs, 0.25), pct(diffs, 0.75), len(diffs)


def fmt_med(t):
    if t is None:
        return "n/a"
    m, q1, q3, n = t
    return f"{m:7.2f} [{q1:6.2f} {q3:6.2f}] (n={n})"


def sigma_from_pairs(pairs):
    if not pairs:
        return float("nan"), 0
    # diff = x1 - x2; var(diff) = 2 * sigma^2
    msq = sum((a - b) ** 2 for a, b in pairs) / len(pairs)
    return math.sqrt(msq / 2.0), len(pairs)


# Layer 10 P3 ordered chain and three-way classification:
# (label, block, cls, note)
# cls in {'start', 'layer', 'sync', 'GPUs', 'unassigned'}
P3_CHAIN = [
    ("layers10", "start", "start", "start of plain L10"),
    ("L10_01_a_polled", "wqkv", "sync", "160 attention post flags poll (6ba8)"),
    ("L10_02_wqkv_done", "wqkv", "layer", "WQKV K-half GEMM + local partial stores"),
    ("L10_03_wqkv_cluster", "wqkv", "sync", "16-CTA cluster barrier _cbar16 (70ec)"),
    ("L10_04_wqkv_posted", "wqkv", "mixed", "56-CTA K-half sum + tagged q/kv publish"),
    ("L10_05_q_polled", "wqb", "sync", "256-CTA tagged Q latent poll (7cc4/7e18)"),
    ("L10_06_wqb_done", "wqb", "layer", "WQ-B GEMM (4 main waves in TP8)"),
    ("L10_07_wqb_posted", "wqb", "sync", "WQ-B drain + C-flag publish (8ccc/8cf4)"),
    ("L10_08_attn_polled", "attention", "sync", "96-CTA KV flag poll (8f24/8f80; C-helper 93b4 in 09)"),
    ("L10_09_attn_done", "attention", "layer", "C-helper LDS wait (93b4) + attention QK/PV math"),
    ("L10_10_attn_cluster", "attention", "sync", "16-CTA softmax cluster barrier _cbar16 (a81c)"),
    ("L10_11_attn_posted", "attention", "layer", "16-segment softmax reduction + FP8/tag publish"),
    ("L10_12_mix1_done", "mix 1", "mixed", "mHC mix1 (160->6->1 bd88/c20c + Sinkhorn) past attn"),
    ("L10_13_woa_polled", "wo_a", "sync", "32-CTA WO-A tagged head poll (cb38/cde4)"),
    ("L10_14_woa_done", "wo_a", "layer", "WO-A GEMM"),
    ("L10_15_woa_posted", "wo_a", "sync", "WO-A drain + tagged publish (da28)"),
    ("L10_16_wob_polled", "wo_b", "sync", "160-CTA WO-B K-quarter poll (dbd0..df9c)"),
    ("L10_17_wob_done", "wo_b", "layer", "WO-B GEMM + LDS partial sum"),
    ("L10_18_ex1_sent", "exchange 1", "GPUs", "EX1 7-peer sends issued (nodrain)"),
    ("L10_19_sink1_polled", "exchange 1", "sync", "Wait for mix1 Sinkhorn +452 (f34c)"),
    ("L10_20_ex1_loads", "exchange 1", "layer", "EX1 pre-SYS setup before peer loads (f5d0)"),
    ("L10_21_ex1_polled", "exchange 1", "GPUs", "EX1 7-peer SYS loads + tag poll (f5d0..fb0c)"),
    ("L10_22_ex1_sum", "exchange 1", "layer", "EX1 8-rank sum + LDS share (fe44)"),
    ("L10_23_post1_done", "post 1", "layer", "Residual post 1 update"),
    ("L10_24_post1_posted", "post 1", "sync", "Post 1 drain + 160 flags publish (100a4..100f0)"),
    ("L10_25_router_polled", "router", "sync", "96-CTA router flag poll (e814)"),
    ("L10_26_router_done", "router", "layer", "Router GEMM + score publish (f188/f300)"),
    ("L10_27_ffnmix_done", "top-k, x8", "mixed", "134-CTA FFN mix partials + 10ecc publish"),
    ("L10_28_x8_polled", "top-k, x8", "sync", "6-CTA input quantizer 160-flag poll (11140)"),
    ("L10_29_x8_done", "top-k, x8", "layer", "FP4 input quantize"),
    ("L10_30_x8_posted", "top-k, x8", "sync", "Quantizer drain + 6 row flags (118d0..11944)"),
    ("L10_31_scores_polled", "top-k, x8", "sync", "6-CTA top-k 384-score tag poll (11d94)"),
    ("L10_32_topk_done", "top-k, x8", "mixed", "Top-k select + 8-replica broadcast + routed picks/x8 poll"),
    ("L10_33_sh_done", "shared up", "layer", "16-CTA shared expert GEMM (14ed4..18834)"),
    ("L10_34_mix2_polled", "mix 2", "sync", "6-CTA FFN mix2 wait for 160 at 1888c"),
    ("L10_35_mix2_done", "mix 2", "layer", "FFN mix2 6-way sum + +432 publish (18c94)"),
    ("L10_36_sink2_polled", "mix 2", "sync", "CTA 155 wait for 6 at 18d14"),
    ("L10_37_sink2_done", "mix 2", "layer", "FFN Sinkhorn + +428 publish (191e8)"),
    ("L10_38_shared_posted", "shared up", "sync", "Shared post + helper wake (19238)"),
    ("L10_39_up_posted", "experts up", "mixed", "240-CTA routed up/gate GEMM + SwiGLU + publish"),
    ("L10_40_mid_polled", "experts down", "sync", "240-CTA down routed intermediate poll (19a80/19b8c)"),
    ("L10_41_shact_polled", "experts down", "sync", "240-CTA down shared activation poll (1a304/1a4e8)"),
    ("L10_42_dn_done", "experts down", "layer", "240-CTA down GEMM + 16-wave join (1b194) + reduce"),
    ("L10_43_ex2_sent", "exchange 2", "GPUs", "EX2 7-peer + self sends issued (nodrain)"),
    ("L10_44_sink2_wait", "exchange 2", "sync", "160-owner wait for FFN Sinkhorn +428 (1b4e0)"),
    ("L10_45_ex2_loads", "exchange 2", "layer", "EX2 pre-SYS setup before peer loads (1b9a4)"),
    ("L10_46_ex2_polled", "exchange 2", "GPUs", "EX2 8-rank SYS loads + tag poll (1b9a4..1bda4)"),
    ("L10_47_ex2_sum", "exchange 2", "layer", "EX2 8-rank sum + LDS share (1c08c)"),
    ("L10_48_post2_done", "post 2", "layer", "Residual post 2 update + next-layer A quantize"),
    ("layers11", "post 2", "sync", "Post 2 drain + 160 next-layer A flags (1c6a4)"),
]

P3_DRAINS = [
    ("L10_02_wqkv_done", "L10_02_wqkv_done_dr"),
    ("L10_06_wqb_done", "L10_06_wqb_done_dr"),
    ("L10_18_ex1_sent", "L10_18_ex1_sent_dr"),
    ("L10_43_ex2_sent", "L10_43_ex2_sent_dr"),
]


def analyze_p3():
    print("=" * 96)
    print("PACKAGE 3: LAYER 10 THREE-WAY SPLIT (WORK / INTRA-GPU SYNC / INTER-GPU EXCHANGE)")
    print("=" * 96)
    case_meds = {}
    case_perdir = {}
    for case in ("C", "A"):
        pats = [f"out_p3_*_{case}_*t0", f"out_p3_*_{case}_t0", f"out_p3_*_{case}_r*_t0"]
        # Deduplicate matched dirs
        seen = set()
        per_dir = []
        pooled = defaultdict(list)
        for pat in pats:
            for name, cpath in find_dirs(pat):
                if name in seen:
                    continue
                seen.add(name)
                d = load_csv(cpath)
                per_dir.append((name, d))
                for k, v in d.items():
                    pooled[k].extend(v)
        if not per_dir:
            print(f"  [Case {case}: no out_p3 CSVs found yet]")
            continue
        case_perdir[case] = per_dir
        print(f"\nCase {case}: {len(per_dir)} CSV dirs loaded: {[n for n, _ in per_dir]}")

        # Compute overlap sigma across dirs sharing the same arm (excluding full/draft)
        arm_dir_meds = defaultdict(list)
        for name, d in per_dir:
            for k, rows in d.items():
                if k in ("full", "draft"):
                    continue
                arm_dir_meds[k].append((name, st.median([r["max_gpu_us"] for r in rows])))
        overlap_pairs = []
        for k, lst in arm_dir_meds.items():
            for i in range(len(lst)):
                for j in range(i + 1, len(lst)):
                    overlap_pairs.append((lst[i][1], lst[j][1]))
        sig_ov, n_ov = sigma_from_pairs(overlap_pairs)
        print(f"  Overlap 1-sigma across plans/repeats: {sig_ov:.2f} us ({n_ov} pairs)")

        # Chain-aligned medians: stitch plans sequentially using overlap anchor?
        # Also print raw pooled medians (Dec 25 P6 method: median of all launches for each arm).
        meds = {}
        for k, rows in pooled.items():
            meds[k] = med_iqr(rows)
        case_meds[case] = meds

        # Check anchor offsets between plans
        anchors = ["L10_11_attn_posted", "L10_26_router_done", "L10_39_up_posted"]
        print("  Plan boundary anchor medians:")
        for a in anchors:
            pts = ", ".join(f"{n}={v:.2f}" for n, v in arm_dir_meds.get(a, []))
            print(f"    {a:22s}: {pts}")

        # Map each arm pair (prev_k, k) to the exact plan(s) containing BOTH arms
        # so the two measurements share a baseline.
        print(
            f"\n  {'kernel':22s} {'block':13s} {'class':8s} {'stitched':>8s} {'med':>7s} {'[q1':>7s} {'q3]':>7s} {'n':>4s} {'step':>7s} {'paired':>7s}"
        )
        prev_k = None
        block_sums = defaultdict(lambda: defaultdict(float))
        block_order = []
        tot_sums = defaultdict(float)
        stitched = None
        for k, blk, cls, _ in P3_CHAIN:
            t = meds.get(k)
            if t is None:
                continue
            m, q1, q3, n = t
            if prev_k is None:
                stitched = m
                step_s = ""
                pair_s = ""
            else:
                # Pair adjacent arms within a single plan.
                shared_prev = []
                shared_cur = []
                for _, d in per_dir:
                    if prev_k in d and k in d:
                        shared_prev.extend(r["max_gpu_us"] for r in d[prev_k])
                        shared_cur.extend(r["max_gpu_us"] for r in d[k])
                if shared_prev and shared_cur:
                    step = st.median(shared_cur) - st.median(shared_prev)
                else:
                    step = m - meds[prev_k][0]
                stitched += step
                step_s = f"{step:+7.2f}"
                ps = paired_step(per_dir, prev_k, k)
                pair_s = f"{ps[0]:+7.2f}" if ps else "    n/a"
                if blk not in block_order:
                    block_order.append(blk)
                block_sums[blk][cls] += step
                block_sums[blk]["total"] += step
                tot_sums[cls] += step
                tot_sums["total"] += step
            print(
                f"  {k:22s} {blk:13s} {cls:8s} {stitched:8.2f} {m:7.2f} [{q1:6.2f} {q3:6.2f}] {n:4d} {step_s:>7s} {pair_s:>7s}"
            )
            prev_k = k

        print(f"\n  Case {case} THREE-WAY SUMMARY (within-plan stitched medians, additive):")
        print(f"  {'block':15s} {'layer':>8s} {'sync':>8s} {'GPUs':>8s} {'mixed':>8s} {'total':>8s}")
        print(
            f"  {'LAYER 10 TOTAL':15s} {tot_sums['layer']:+8.2f} {tot_sums['sync']:+8.2f} {tot_sums['GPUs']:+8.2f} {tot_sums['mixed']:+8.2f} {tot_sums['total']:+8.2f}"
        )
        for blk in block_order:
            b = block_sums[blk]
            print(
                f"  {blk:15s} {b['layer']:+8.2f} {b['sync']:+8.2f} {b['GPUs']:+8.2f} {b['mixed']:+8.2f} {b['total']:+8.2f}"
            )

        print(f"\n  Case {case} DRAIN CONTROLS (drain=True minus drain=False, within-plan):")
        for k0, k1 in P3_DRAINS:
            s0 = [r["max_gpu_us"] for _, d in per_dir if k0 in d and k1 in d for r in d[k0]]
            s1 = [r["max_gpu_us"] for _, d in per_dir if k0 in d and k1 in d for r in d[k1]]
            if s0 and s1:
                d_med = st.median(s1) - st.median(s0)
                ps = paired_step(per_dir, k0, k1)
                ps_s = f"paired {ps[0]:+.2f} [{ps[1]:+.2f} {ps[2]:+.2f}]" if ps else ""
                print(f"    {k1:22s} - {k0:18s} = {d_med:+6.2f} us ({ps_s})")

    # Cross-case C vs A step sigma
    if "C" in case_meds and "A" in case_meds:
        ac_pairs = []
        prev_k = None
        for k, blk, cls, _ in P3_CHAIN:
            if k in case_meds["C"] and k in case_meds["A"]:
                if prev_k is not None:
                    sc = case_meds["C"][k][0] - case_meds["C"][prev_k][0]
                    sa = case_meds["A"][k][0] - case_meds["A"][prev_k][0]
                    ac_pairs.append((sc, sa))
                prev_k = k
        sig_ac, n_ac = sigma_from_pairs(ac_pairs)
        print(f"\n  Cross-case C vs A step 1-sigma: {sig_ac:.2f} us ({n_ac} steps)")


def analyze_per_rank_entry():
    print("\n" + "=" * 96)
    print("PER-RANK TIMINGS (TRAY 0 r0..3 vs TRAY 1 r4..7): ENTRY, FULL, L10")
    print("=" * 96)
    for case in ("C", "A"):
        _per_dir, pooled = pool_dirs([f"out_p2_plan3_engram_entry_{case}_t0"])
        if not pooled:
            continue
        print(f"\n  P2 Entry Case {case} (median per rank r0..r7, max_gpu, wall, wall-gpu):")
        for k in ("e_state", "e_front", "e_look", "e_polled", "e_engram", "e_all", "full"):
            if k not in pooled:
                continue
            rs = pooled[k]
            rmeds = [st.median([x["ranks"][i] for x in rs]) for i in range(8)]
            mg = st.median([x["max_gpu_us"] for x in rs])
            wl = st.median([x["wall_us"] for x in rs])
            t0 = st.median(rmeds[:4])
            t1 = st.median(rmeds[4:])
            rstr = " ".join(f"{v:6.2f}" for v in rmeds)
            print(f"    {k:10s} max={mg:7.2f} wall={wl:7.2f} (ovh={wl - mg:5.1f}) t0={t0:6.2f} t1={t1:6.2f} | {rstr}")


def analyze_p4():
    print("\n" + "=" * 96)
    print("PACKAGE 4: DRAFT (draft_r0..r7)")
    print("=" * 96)
    for plan in ("plan1_draft_layer", "plan2_draft_tail"):
        case_data = {}
        order = None
        for case in ("A", "C"):
            seen = set()
            per_dir = []
            pooled = defaultdict(list)
            for pat in (f"out_p4_{plan}_{case}_t0", f"out_p4_{plan}_{case}_r*_t0"):
                for name, cpath in find_dirs(pat):
                    if name in seen:
                        continue
                    seen.add(name)
                    d = load_csv(cpath)
                    per_dir.append((name, d))
                    for k, v in d.items():
                        pooled[k].extend(v)
            if not per_dir:
                continue
            case_data[case] = (per_dir, pooled)
            if order is None:
                order = [k for k in per_dir[0][1] if not k.startswith("t_") and k not in ("full", "draft")]
        if not case_data or not order:
            continue
        print(f"\n--- P4 {plan} ---")
        print(
            f"  {'label':20s} | {'A med':>7s} {'A [q1..q3]':>15s} {'A step':>7s} {'(pair)':>7s} | {'C med':>7s} {'C [q1..q3]':>15s} {'C step':>7s} {'(pair)':>7s}"
        )
        prev = None
        for k in order + ["draft"]:
            line = f"  {k:20s}"
            for c in ("A", "C"):
                if c not in case_data:
                    continue
                pd, pl = case_data[c]
                t = med_iqr(pl.get(k, []))
                if t is None:
                    line += f" | {'n/a':>7s} {'':>15s} {'':>7s} {'':>7s}"
                elif prev is None:
                    line += f" | {t[0]:7.2f} [{t[1]:6.2f} {t[2]:6.2f}] {'':>7s} {'':>7s}"
                else:
                    pt = med_iqr(pl.get(prev, []))
                    dm = t[0] - pt[0] if pt else float("nan")
                    ps = paired_step(pd, prev, k)
                    ps_s = f"{ps[0]:+7.2f}" if ps else "    n/a"
                    line += f" | {t[0]:7.2f} [{t[1]:6.2f} {t[2]:6.2f}] {dm:+7.2f} {ps_s}"
            print(line)
            prev = k
        # Cross-case A vs C sigma for draft steps
        if "A" in case_data and "C" in case_data:
            pairs = []
            for i in range(1, len(order)):
                k0, k1 = order[i - 1], order[i]
                sa = med_iqr(case_data["A"][1][k1])[0] - med_iqr(case_data["A"][1][k0])[0]
                sc = med_iqr(case_data["C"][1][k1])[0] - med_iqr(case_data["C"][1][k0])[0]
                pairs.append((sa, sc))
            sig, n = sigma_from_pairs(pairs)
            print(f"  Draft A vs C step 1-sigma: {sig:.2f} us ({n} steps)")


def analyze_p1_p2():
    print("=" * 96)
    print("PACKAGE 1 & PACKAGE 2: STEP BUDGET, LAYERS, INDEX (A/142K/600K), ENTRY, ENGRAM, TAIL")
    print("=" * 96)
    specs = [
        ("P1 plan1_l0_layers", ["out_p1_plan1_l0_layers_{case}_t0"], ("A", "C")),
        ("P1 plan2_l10", ["out_p1_plan2_l10_{case}_t0", "out_p1_plan2_l10_{case}_r2_t0"], ("A", "C")),
        ("P2 plan1_index_a", ["out_p2_plan1_index_a_{case}_t0"], ("A", "C", "600")),
        ("P2 plan2_index_b", ["out_p2_plan2_index_b_{case}_t0"], ("A", "C", "600")),
        ("P2 plan3_engram_entry", ["out_p2_plan3_engram_entry_{case}_t0"], ("A", "C")),
        ("P2 plan4_tail", ["out_p2_plan4_tail_{case}_t0"], ("A", "C")),
    ]
    for title, pats, cases in specs:
        print(f"\n--- {title} ---")
        case_data = {}
        order = None
        for c in cases:
            pd, pl = pool_dirs([p.format(case=c) for p in pats])
            if not pd:
                continue
            case_data[c] = (pd, pl)
            if order is None:
                order = [k for k in pd[0][1] if k != "draft"]
        if not case_data or not order:
            continue
        hdr = f"  {'label':20s}"
        for c in cases:
            if c in case_data:
                hdr += f" | {c:>7s} {'step':>7s} {'(pair)':>7s}"
        print(hdr)
        prev = None
        for k in order:
            if k == "full":
                continue
            line = f"  {k:20s}"
            for c in cases:
                if c not in case_data:
                    continue
                pd, pl = case_data[c]
                t = med_iqr(pl[k])
                if t is None:
                    line += f" | {'n/a':>7s} {'':>7s} {'':>7s}"
                elif prev is None:
                    line += f" | {t[0]:7.2f} {'':>7s} {'':>7s}"
                else:
                    pt = med_iqr(pl[prev])
                    dm = t[0] - pt[0] if pt else float("nan")
                    ps = paired_step(pd, prev, k)
                    ps_s = f"{ps[0]:+7.2f}" if ps else "    n/a"
                    line += f" | {t[0]:7.2f} {dm:+7.2f} {ps_s}"
            print(line)
            prev = k
        # Also print full & draft controls
        for ctrl in ("full", "draft"):
            if any(ctrl in case_data[c][1] for c in case_data):
                line = f"  {ctrl:20s}"
                for c in cases:
                    if c not in case_data:
                        continue
                    t = med_iqr(case_data[c][1].get(ctrl, []))
                    if t is None:
                        line += f" | {'n/a':>7s} {'':>7s} {'':>7s}"
                    else:
                        line += f" | {t[0]:7.2f} {'[q1..q3]':>15s}"
                print(line)


if __name__ == "__main__":
    analyze_p1_p2()
    analyze_per_rank_entry()
    analyze_p3()
    analyze_p4()
