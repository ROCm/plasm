# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Analyze L10 inner attention + wo_a + wo_b C1StampRec dumps (1-GPU loopback or 8-rank TP8)."""

from __future__ import annotations

import argparse
import statistics
import struct
from collections import defaultdict
from pathlib import Path

MAGIC = 0x504D5453  # "STMP"
VERSION = 1
N_SITES = 32
N_CTAS = 256
HDR_FMT = "<8I3d48s"
REC_FMT = HDR_FMT + "256I256Q" + f"{N_SITES * N_CTAS}I"
REC_SIZE = struct.calcsize(REC_FMT)

WOA_CTAS = {b for b in range(192, 256) if (b & 15) < 8}

SITES = {
    0: ("L10_WQB_DONE", 256, "anchor: stage_C wqb done (cflag published)"),
    1: ("L10_D_KVFLAG_END", 96, "attn: kvflag wait done (before KV gloads)"),
    2: ("L10_D_CWAIT_END", 96, "attn: hpp_word cflag wait done (before Q async issue)"),
    3: ("L10_D_KV_LOADED", 96, "attn: wave-0 FP4 KV gload+unpack done (before wait_asynccnt0)"),
    4: ("L10_D_Q_HERE", 96, "attn: wait_asynccnt0 + bar_lds done (Q + all KV in LDS)"),
    5: ("L10_D_SCORES_DONE", 96, "attn: QK scores WMMA + bar_lds done"),
    6: ("L10_D_SOFTMAX_DONE", 96, "attn: softmax + bar_lds done"),
    7: ("L10_D_PV_DONE", 96, "attn: PV WMMA + apart stores issued (before cluster_sync)"),
    8: ("L10_D_CLSYNC_DONE", 96, "attn: cluster_sync done (before _d_merge)"),
    9: ("L10_D_PUBLISHED", 96, "attn: _d_merge ypart LL store published (wave 0)"),
    10: ("L10_WOA_START", 32, "wo_a: stage_E4 entry (before Bw/Bs preload)"),
    11: ("L10_WOA_POLL_END", 32, "wo_a: ypart LL poll + LDS + bar_lds done"),
    12: ("L10_WOA_LOOP_END", 32, "wo_a: mx_loop(8) + acc lstore + bar_lds done"),
    13: ("L10_WOA_PUBLISHED", 32, "wo_a: y8 LL store published (wave 0)"),
    14: ("L10_WOB_START", 160, "wo_b: stage_F3 entry (before Bw/Bs preload)"),
    15: ("L10_WOB_POLL_END", 160, "wo_b: y8 LL poll + LDS + bar_lds done"),
    16: ("L10_WOB_LOOP_END", 160, "wo_b: mx_loop(NSB) + acc lstore + bar_lds done"),
    17: ("L10_EX1_PUSH_DONE", 160, "anchor: tp3_push remote xstore16 issued"),
    18: ("L10_EX1_DONE", 160, "anchor: tp3_sum EX1 done"),
}


def _sdiff(a: int, b: int) -> int:
    d = (a - b) & 0xFFFFFFFF
    return d - 0x100000000 if d >= 0x80000000 else d


def read_records(paths: list[Path]) -> list[dict]:
    recs = []
    for p in paths:
        data = p.read_bytes()
        if len(data) % REC_SIZE != 0:
            raise SystemExit(f"{p}: size {len(data)} not multiple of REC_SIZE={REC_SIZE}")
        for off in range(0, len(data), REC_SIZE):
            u = struct.unpack_from(REC_FMT, data, off)
            magic, ver, rank, rnd, arm, rot, has_draft, _n_sites = u[:8]
            if magic != MAGIC or ver != VERSION:
                raise SystemExit(f"{p}@{off}: bad magic={magic:#x} ver={ver}")
            gpu_us, draft_us, wall_us, raw_lbl = u[8:12]
            lbl = raw_lbl.split(b"\x00", 1)[0].decode("ascii", errors="replace")
            lite = u[12 : 12 + 256]
            _exit64 = u[12 + 256 : 12 + 512]
            st_flat = u[12 + 512 :]
            stamps = [st_flat[s * 256 : (s + 1) * 256] for s in range(N_SITES)]
            t0 = lite[0]
            for v in lite[1:]:
                if v and _sdiff(v, t0) < 0:
                    t0 = v
            recs.append(
                {
                    "rank": rank,
                    "round": rnd,
                    "arm": arm,
                    "rot": rot,
                    "has_draft": has_draft,
                    "gpu_us": gpu_us,
                    "draft_us": draft_us,
                    "wall_us": wall_us,
                    "label": lbl,
                    "t0": t0,
                    "stamps": stamps,
                }
            )
    return recs


def site_us(rec: dict, site: int, cta_filter=None) -> list[float]:
    t0 = rec["t0"]
    out = []
    for b, v in enumerate(rec["stamps"][site]):
        if v == 0:
            continue
        if cta_filter is not None and not cta_filter(b):
            continue
        out.append(_sdiff(v, t0) / 100.0)
    return out


def pct(vals: list[float], p: float) -> float:
    s = sorted(vals)
    idx = min(len(s) - 1, max(0, round(p * (len(s) - 1))))
    return s[idx]


def summarize(recs: list[dict], title: str):
    print(f"\n==================== {title} (records={len(recs)}) ====================")
    by_lbl = defaultdict(list)
    for r in recs:
        by_lbl[r["label"]].append(r)

    print("\n--- Timing & Overhead Check ---")
    ctl_g = st_g = None
    for lbl, rs in by_lbl.items():
        mg = statistics.median(r["gpu_us"] for r in rs)
        md = statistics.median(r["draft_us"] for r in rs)
        mw = statistics.median(r["wall_us"] for r in rs)
        print(f"  {lbl:24s} n={len(rs):3d}  target_med={mg:8.2f} us  draft_med={md:6.2f} us  wall_med={mw:8.2f} us")
        if any(sum(r["stamps"][0]) > 0 for r in rs):
            st_g = mg
        else:
            ctl_g = mg
    if ctl_g and st_g:
        dg = st_g - ctl_g
        pg = 100.0 * dg / ctl_g
        verdict = "PASS (<= 3%)" if pg <= 3.0 else "FAIL (> 3%)"
        print(f"  OVERHEAD: target {dg:+.2f} us ({pg:+.2f}%) -> {verdict}")

    st_recs = [r for r in recs if any(r["stamps"][s][b] != 0 for s in range(19) for b in range(256))]
    if not st_recs:
        print("  (No stamped records found.)")
        return

    print("\n--- Per-Site Timeline (us from target first CTA entry; median across rounds) ---")
    print(
        f"  {'ID':>2s}  {'Site':20s} {'N':>4s}  {'min':>8s} {'p10':>8s} {'med':>8s} {'p90':>8s} {'max':>8s} {'spread':>7s}"
    )
    stats = {}
    for sid, (name, exp_n, _desc) in SITES.items():
        per_r = []
        counts = []
        for r in st_recs:
            vs = site_us(r, sid)
            counts.append(len(vs))
            if vs:
                per_r.append((min(vs), pct(vs, 0.1), statistics.median(vs), pct(vs, 0.9), max(vs)))
        n_med = round(statistics.median(counts)) if counts else 0
        if not per_r:
            print(f"  {sid:2d}  {name:20s} {n_med:4d}  (empty)")
            continue
        vals = [statistics.median(x[i] for x in per_r) for i in range(5)]
        stats[sid] = vals
        warn = "" if n_med == exp_n else f"  [EXP {exp_n}!]"
        print(
            f"  {sid:2d}  {name:20s} {n_med:4d}  {vals[0]:8.2f} {vals[1]:8.2f} {vals[2]:8.2f} {vals[3]:8.2f} {vals[4]:8.2f} {vals[4] - vals[0]:7.2f}{warn}"
        )

    def _med_delta(fn):
        ds = []
        for r in st_recs:
            v = fn(r)
            if v is not None:
                ds.append(v)
        return statistics.median(ds) if ds else None

    print("\n--- L10 Inner Stage Breakdown (per-CTA median & max durations across rounds) ---")
    pairs = [
        ("attn: WQB_DONE(max) -> D_CWAIT_END(med/max)", 0, 2, "cross"),
        ("attn: D_KVFLAG_END -> D_CWAIT_END (cflag wait)", 1, 2, "same"),
        ("attn: D_CWAIT_END -> D_KV_LOADED (Q issue+KV)", 2, 3, "same"),
        ("attn: D_KV_LOADED -> D_Q_HERE (Q async tail)", 3, 4, "same"),
        ("attn: D_Q_HERE -> D_SCORES_DONE (QK WMMA)", 4, 5, "same"),
        ("attn: D_SCORES_DONE -> D_SOFTMAX_DONE (softmax)", 5, 6, "same"),
        ("attn: D_SOFTMAX_DONE -> D_PV_DONE (PV WMMA)", 6, 7, "same"),
        ("attn: D_PV_DONE -> D_CLSYNC_DONE (cluster_sync)", 7, 8, "same"),
        ("attn: D_CLSYNC_DONE -> D_PUBLISHED (merge+pub)", 8, 9, "same"),
        ("attn: TOTAL WQB_DONE(max) -> D_PUBLISHED(max)", 0, 9, "cross"),
        ("wo_a: D_PUBLISHED(max) -> WOA_POLL_END(first/med/max)", 9, 11, "cross"),
        ("wo_a: WOA_START -> WOA_POLL_END (poll+preload)", 10, 11, "same"),
        ("wo_a: WOA_POLL_END -> WOA_LOOP_END (mx_loop 8)", 11, 12, "same"),
        ("wo_a: WOA_LOOP_END -> WOA_PUBLISHED (sum+quant)", 12, 13, "same"),
        ("wo_b: WOA_PUBLISHED(max) -> WOB_POLL_END(first/med/max)", 13, 15, "cross"),
        ("wo_b: WOB_START -> WOB_POLL_END (poll+preload)", 14, 15, "same"),
        ("wo_b: WOB_POLL_END -> WOB_LOOP_END (mx_loop 2)", 15, 16, "same"),
        ("ex1 : WOB_LOOP_END -> EX1_PUSH_DONE (tp3_push)", 16, 17, "same"),
        ("ex1 : WOB_LOOP_END(max) -> EX1_DONE(med/max)", 16, 18, "cross"),
    ]
    for label, s_a, s_b, mode in pairs:
        if mode == "same":

            def _same_med(r, sa=s_a, sb=s_b):
                vs = [
                    _sdiff(r["stamps"][sb][b], r["stamps"][sa][b]) / 100.0
                    for b in range(256)
                    if r["stamps"][sa][b] and r["stamps"][sb][b]
                ]
                return statistics.median(vs) if vs else None

            def _same_max(r, sa=s_a, sb=s_b):
                vs = [
                    _sdiff(r["stamps"][sb][b], r["stamps"][sa][b]) / 100.0
                    for b in range(256)
                    if r["stamps"][sa][b] and r["stamps"][sb][b]
                ]
                return max(vs) if vs else None

            med_d = _med_delta(_same_med)
            max_d = _med_delta(_same_max)
            if med_d is not None:
                print(f"  {label:56s}  per-CTA med={med_d:+6.2f} us  max={max_d:+6.2f} us")
        else:

            def _cross(r, fn, sa=s_a, sb=s_b):
                va, vb = site_us(r, sa), site_us(r, sb)
                return fn(vb) - max(va) if (va and vb) else None

            d_first = _med_delta(lambda r: _cross(r, min))
            d_med = _med_delta(lambda r: _cross(r, statistics.median))
            d_max = _med_delta(lambda r: _cross(r, max))
            if d_med is not None:
                print(f"  {label:56s}  first={d_first:+6.2f}  med={d_med:+6.2f}  max={d_max:+6.2f} us")

    print("\n--- wo_b Split: CTAs 0..95 (from attn D) vs CTAs 96..159 (from mix_owner_g) ---")
    for sid in (14, 15, 16):
        name = SITES[sid][0]

        def _flt(r, fn, pred, s=sid):
            vs = site_us(r, s, pred)
            return fn(vs) if vs else None

        lo = _med_delta(lambda r: _flt(r, statistics.median, lambda b: b < 96))
        lo_m = _med_delta(lambda r: _flt(r, max, lambda b: b < 96))
        hi = _med_delta(lambda r: _flt(r, statistics.median, lambda b: 96 <= b < 160))
        hi_m = _med_delta(lambda r: _flt(r, max, lambda b: 96 <= b < 160))
        if lo is not None and hi is not None:
            print(
                f"  {name:18s}  b<96: med={lo:7.2f} max={lo_m:7.2f}  |  96..159: med={hi:7.2f} max={hi_m:7.2f}  (hi-lo med={hi - lo:+.2f} us)"
            )


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("files", nargs="+", type=Path)
    ap.add_argument("--per-rank", action="store_true")
    args = ap.parse_args()
    recs = read_records(args.files)
    ranks = sorted({r["rank"] for r in recs})
    summarize(recs, f"ALL RANKS {ranks}")
    if args.per_rank and len(ranks) > 1:
        for rk in ranks:
            summarize([r for r in recs if r["rank"] == rk], f"RANK {rk}")


if __name__ == "__main__":
    main()
