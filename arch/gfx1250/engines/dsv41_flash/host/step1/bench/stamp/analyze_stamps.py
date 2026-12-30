# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Analyze raw C1StampRec binary dumps from 1-GPU loopback or 8-rank TP8 stamp runs.

Prints:
  1. Control vs Stamped timing overhead (% and us) and 3% threshold check.
  2. Per-site timing distribution (n_ctas, min, p10, median, p90, max in us from target entry).
  3. Hand-over table: for EVERY hand-over, last producer, first / middle / last reader,
     explicitly separating late producer skew (max - med) from hand-over delay (reader - last_prod).
  4. Optional per-rank breakdown on 8-GPU runs.
"""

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

# C1StampRec layout:
#   8 uint32 (32 B) + 3 double (24 B) + char[48] (48 B)
#   + uint32[256] lite (1024 B) + uint64[256] exit64 (2048 B) + uint32[32*256] stamps (32768 B)
HDR_FMT = "<8I3d48s"
HDR_SIZE = struct.calcsize(HDR_FMT)
REC_FMT = HDR_FMT + "256I256Q" + f"{N_SITES * N_CTAS}I"
REC_SIZE = struct.calcsize(REC_FMT)

SITES = {
    0: ("ENT_FRONT_DONE", 96, "entry: front done (CTAs 0..95)"),
    1: ("ENT_ENG0_DONE", 50, "entry: engram slot 0 done (CTAs 96..145)"),
    2: ("ENT_ENG1_DONE", 50, "entry: engram slot 1 done (CTAs 146..195)"),
    3: ("L10_WQKV_END", 56, "L10: end of wqkv (56 producers: 40 Q + 16 KV)"),
    4: ("L10_QPOLL_START", 256, "L10: start of q poll (256 readers)"),
    5: ("L10_QPOLL_END", 256, "L10: end of q poll (256 readers)"),
    6: ("L10_WQB_DONE", 256, "L10: wqb done (256)"),
    7: ("L10_ATTN_DONE", 96, "L10: attention done (96)"),
    8: ("L10_MIX1_DONE", 1, "L10: mix1 done (group 191)"),
    9: ("L10_WOB_DONE", 160, "L10: wo_b done (160)"),
    10: ("L10_EX1_DONE", 160, "L10: EX1 sum done (160)"),
    11: ("L10_POST1_PUB", 160, "L10: post1 published (160)"),
    12: ("L10_RTR_START", 96, "L10: router start (96)"),
    13: ("L10_RTR_POLL_END", 96, "L10: router poll end (96)"),
    14: ("L10_RTR_LOOP_END", 96, "L10: router loop end (96)"),
    15: ("L10_RTR_PUB", 96, "L10: router published (96)"),
    16: ("L10_X8_PUB", 6, "L10: x8 published (6)"),
    17: ("L10_TOPK_PUB", 6, "L10: top-k published (6)"),
    18: ("L10_TOPK_TAKEN", 240, "L10: topk_take done (240)"),
    19: ("L10_UG_START", 240, "L10: routed-up start (240)"),
    20: ("L24_RX_FRONT", 256, "L24: rx front (select_ma_prep done)"),
    21: ("L24_SCORE_START", 192, "L24: scores start (after iq_wait)"),
    22: ("L24_SCORE_END", 192, "L24: scores end"),
    23: ("L24_SEL_P1_END", 192, "L24: select pass 1 end"),
    24: ("L24_SEL_P2_END", 192, "L24: select pass 2 end"),
    25: ("L24_SEL_FALLBACK", 0, "L24: select_mc fallback (0 = fast path)"),
    26: ("L24_PICKS_VIS", 96, "L24: picks visible in attn (96)"),
    27: ("DR_ENTRY_IN", 256, "draft entry: group in (256)"),
    28: ("DR_FIRST_WORK", 256, "draft entry: first real work (256)"),
    29: ("DR_ENTRY_DONE", 256, "draft entry: d_entry done (256)"),
}


def _signed_diff_u32(a: int, b: int) -> int:
    d = (a - b) & 0xFFFFFFFF
    return d - 0x100000000 if d >= 0x80000000 else d


def _rx_bx(b: int, G: int = 32) -> int:
    cl = b >> 4
    ci = b & 15
    xcd = cl & 7
    half = cl >> 3
    if xcd >= 2:
        return (xcd - 2) * 32 + half * 16 + ci
    return 192 + xcd * 32 + half * 16 + ci


def read_records(paths: list[Path]) -> list[dict]:
    recs = []
    for p in paths:
        data = p.read_bytes()
        if len(data) % REC_SIZE != 0:
            raise SystemExit(f"{p}: size {len(data)} not a multiple of REC_SIZE={REC_SIZE}")
        for off in range(0, len(data), REC_SIZE):
            unpacked = struct.unpack_from(REC_FMT, data, off)
            magic, ver, rank, rnd, arm, rot, has_draft, _n_sites = unpacked[:8]
            if magic != MAGIC or ver != VERSION:
                raise SystemExit(f"{p}@{off}: bad magic={magic:#x} ver={ver}")
            gpu_us, draft_us, wall_us, raw_lbl = unpacked[8:12]
            lbl = raw_lbl.split(b"\x00", 1)[0].decode("ascii", errors="replace")
            lite = unpacked[12 : 12 + 256]
            exit64 = unpacked[12 + 256 : 12 + 512]
            st_flat = unpacked[12 + 512 :]
            stamps = [st_flat[s * 256 : (s + 1) * 256] for s in range(N_SITES)]

            # Base clock = earliest CTA entry in lite (wrap-safe)
            t0 = lite[0]
            for v in lite[1:]:
                if v and _signed_diff_u32(v, t0) < 0:
                    t0 = v
            exit_us = [_signed_diff_u32(v & 0xFFFFFFFF, t0) / 100.0 for v in exit64 if v]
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
                    "exit_us": exit_us,
                    "stamps": stamps,
                }
            )
    return recs


def site_us(rec: dict, site: int, cta_filter=None) -> list[float]:
    t0 = rec["t0"]
    arr = rec["stamps"][site]
    out = []
    for b, v in enumerate(arr):
        if v == 0:
            continue
        if cta_filter is not None and not cta_filter(b):
            continue
        out.append(_signed_diff_u32(v, t0) / 100.0)
    return sorted(out)


def pct(vals: list[float], p: float) -> float:
    if not vals:
        return float("nan")
    idx = min(len(vals) - 1, max(0, round((len(vals) - 1) * p)))
    return vals[idx]


def summarize_records(recs: list[dict], title: str) -> None:
    print(f"\n==================== {title} (records={len(recs)}) ====================")
    # Timing summary by label
    by_lbl = defaultdict(list)
    for r in recs:
        by_lbl[r["label"]].append(r)
    print("\n--- Timing & Overhead Check ---")
    lbl_meds = {}
    for lbl, group in sorted(by_lbl.items()):
        tm = statistics.median(r["gpu_us"] for r in group)
        dm = statistics.median(r["draft_us"] for r in group) if any(r["has_draft"] for r in group) else 0.0
        wm = statistics.median(r["wall_us"] for r in group)
        lbl_meds[lbl] = (tm, dm, wm)
        print(f"  {lbl:24s} n={len(group):3d}  target_med={tm:8.2f} us  draft_med={dm:6.2f} us  wall_med={wm:8.2f} us")
    if "ctl_p2z" in lbl_meds and "stamp_p2z" in lbl_meds:
        ct, cd, _ = lbl_meds["ctl_p2z"]
        st, sd, _ = lbl_meds["stamp_p2z"]
        pt = 100.0 * (st - ct) / ct if ct > 0 else 0.0
        pd = 100.0 * (sd - cd) / cd if cd > 0 else 0.0
        ok = "PASS (<= 3%)" if abs(pt) <= 3.0 and (cd == 0 or abs(pd) <= 3.0) else "WARN (> 3% -> SPLIT!)"
        print(f"  OVERHEAD: target {st - ct:+.2f} us ({pt:+.2f}%), draft {sd - cd:+.2f} us ({pd:+.2f}%) -> {ok}")

    # Filter to records that actually contain stamps
    stamped = [r for r in recs if any(any(row) for row in r["stamps"])]
    if not stamped:
        print("  (no stamped records found)")
        return

    print("\n--- Per-Site Raw Timeline (us from target first CTA entry; median across rounds) ---")
    print(
        f"  {'ID':>2s}  {'Site':18s} {'N':>4s} {'min':>8s} {'p10':>8s} {'med':>8s} {'p90':>8s} {'max':>8s} {'spread':>7s}"
    )
    for sid in range(30):
        name, _, _ = SITES[sid]
        per_r = [site_us(r, sid) for r in stamped]
        nonempty = [v for v in per_r if v]
        if not nonempty:
            print(f"  {sid:2d}  {name:18s} {0:4d}      ---      ---      ---      ---      ---     ---")
            continue
        n_med = round(statistics.median(len(v) for v in nonempty))
        mn = statistics.median(v[0] for v in nonempty)
        p10 = statistics.median(pct(v, 0.10) for v in nonempty)
        md = statistics.median(pct(v, 0.50) for v in nonempty)
        p90 = statistics.median(pct(v, 0.90) for v in nonempty)
        mx = statistics.median(v[-1] for v in nonempty)
        print(f"  {sid:2d}  {name:18s} {n_med:4d} {mn:8.2f} {p10:8.2f} {md:8.2f} {p90:8.2f} {mx:8.2f} {mx - mn:7.2f}")

    # Special sub-views: Q-only vs KV-only wqkv, L24 g==0 finalizers, target exit
    def sub_row(label: str, fn):
        per_r = [fn(r) for r in stamped]
        ne = [v for v in per_r if v]
        if not ne:
            return
        n_med = round(statistics.median(len(v) for v in ne))
        mn = statistics.median(v[0] for v in ne)
        md = statistics.median(pct(v, 0.50) for v in ne)
        mx = statistics.median(v[-1] for v in ne)
        print(
            f"  {'*':>2s}  {label:18s} {n_med:4d} {mn:8.2f} {statistics.median(pct(v, 0.10) for v in ne):8.2f} "
            f"{md:8.2f} {statistics.median(pct(v, 0.90) for v in ne):8.2f} {mx:8.2f} {mx - mn:7.2f}"
        )

    sub_row("L10_WQKV_Q40", lambda r: site_us(r, 3, lambda b: b < 160))
    sub_row("L10_WQKV_KV16", lambda r: site_us(r, 3, lambda b: b >= 160))
    sub_row("L24_SEL_P2_G0", lambda r: site_us(r, 24, lambda b: _rx_bx(b, 32) < 192 and _rx_bx(b, 32) % 32 == 0))
    sub_row("TGT_COM_EXIT", lambda r: sorted(r["exit_us"]))

    # Hand-over table: last producer, first / middle / last reader
    print("\n--- Hand-Over Table (us): Last Producer vs First / Middle / Last Reader ---")
    print(
        f"  {'Hand-Over':34s} {'P_med':>7s} {'P_last':>7s} {'P_skew':>7s} | "
        f"{'R_1st':>7s} {'R_med':>7s} {'R_last':>7s} | {'1st-Pl':>7s} {'Med-Pl':>7s} {'Lst-Pl':>7s}"
    )

    handovers = [
        ("L10 wqkv(Q40) -> q_poll_end(256)", lambda r: site_us(r, 3, lambda b: b < 160), lambda r: site_us(r, 5)),
        ("L10 wqkv(all56) -> q_poll_end(256)", lambda r: site_us(r, 3), lambda r: site_us(r, 5)),
        ("L10 q_poll_start -> q_poll_end(256)", lambda r: site_us(r, 4), lambda r: site_us(r, 5)),
        ("L10 wqb_done(256) -> attn_done(96)", lambda r: site_us(r, 6), lambda r: site_us(r, 7)),
        ("L10 attn_done(96) -> wo_b_done(160)", lambda r: site_us(r, 7), lambda r: site_us(r, 9)),
        ("L10 mix1(191) -> wo_b_done(160)", lambda r: site_us(r, 8), lambda r: site_us(r, 9)),
        ("L10 mix1(191) -> EX1_done(160)", lambda r: site_us(r, 8), lambda r: site_us(r, 10)),
        ("L10 wo_b(160) -> EX1_done(160)", lambda r: site_us(r, 9), lambda r: site_us(r, 10)),
        ("L10 post1(160) -> rtr_poll_end(96)", lambda r: site_us(r, 11), lambda r: site_us(r, 13)),
        ("L10 rtr_start -> rtr_poll_end(96)", lambda r: site_us(r, 12), lambda r: site_us(r, 13)),
        ("L10 rtr_poll -> rtr_loop_end(96)", lambda r: site_us(r, 13), lambda r: site_us(r, 14)),
        ("L10 rtr_loop -> rtr_pub(96)", lambda r: site_us(r, 14), lambda r: site_us(r, 15)),
        ("L10 rtr_pub(96) -> topk_pub(6)", lambda r: site_us(r, 15), lambda r: site_us(r, 17)),
        ("L10 topk_pub(6) -> topk_taken(240)", lambda r: site_us(r, 17), lambda r: site_us(r, 18)),
        ("L10 post1(160) -> x8_pub(6)", lambda r: site_us(r, 11), lambda r: site_us(r, 16)),
        ("L10 x8_pub(6) -> ug_start(240)", lambda r: site_us(r, 16), lambda r: site_us(r, 19)),
        ("L10 topk_pub(6) -> ug_start(240)", lambda r: site_us(r, 17), lambda r: site_us(r, 19)),
        ("L10 topk_taken -> ug_start(240)", lambda r: site_us(r, 18), lambda r: site_us(r, 19)),
        ("L24 rx_front -> scores_start(192)", lambda r: site_us(r, 20), lambda r: site_us(r, 21)),
        ("L24 scores_start -> scores_end(192)", lambda r: site_us(r, 21), lambda r: site_us(r, 22)),
        ("L24 scores_end -> sel_p1_end(192)", lambda r: site_us(r, 22), lambda r: site_us(r, 23)),
        ("L24 sel_p1_end -> sel_p2_end(192)", lambda r: site_us(r, 23), lambda r: site_us(r, 24)),
        (
            "L24 sel_p2(g0) -> picks_vis(96)",
            lambda r: site_us(r, 24, lambda b: _rx_bx(b, 32) < 192 and _rx_bx(b, 32) % 32 == 0),
            lambda r: site_us(r, 26),
        ),
        ("L24 sel_p2(all) -> picks_vis(96)", lambda r: site_us(r, 24), lambda r: site_us(r, 26)),
        ("ENT front(96) -> eng_slot0(50)", lambda r: site_us(r, 0), lambda r: site_us(r, 1)),
        ("ENT front(96) -> eng_slot1(50)", lambda r: site_us(r, 0), lambda r: site_us(r, 2)),
        ("ENT eng_slot0(50) -> eng_slot1(50)", lambda r: site_us(r, 1), lambda r: site_us(r, 2)),
        ("TGT_EXIT(256) -> DR_IN(256)", lambda r: sorted(r["exit_us"]), lambda r: site_us(r, 27)),
        ("DR_IN(256) -> DR_FIRST_WORK(256)", lambda r: site_us(r, 27), lambda r: site_us(r, 28)),
        ("DR_WORK(256) -> DR_ENTRY_DONE(256)", lambda r: site_us(r, 28), lambda r: site_us(r, 29)),
    ]

    for hname, pfn, rfn in handovers:
        rows = []
        for r in stamped:
            pv, rv = pfn(r), rfn(r)
            if pv and rv:
                p_med, p_last = pct(pv, 0.50), pv[-1]
                r_1st, r_med, r_last = rv[0], pct(rv, 0.50), rv[-1]
                rows.append(
                    (
                        p_med,
                        p_last,
                        p_last - p_med,
                        r_1st,
                        r_med,
                        r_last,
                        r_1st - p_last,
                        r_med - p_last,
                        r_last - p_last,
                    )
                )
        if not rows:
            print(f"  {hname:34s}     ---     ---     --- |     ---     ---     --- |     ---     ---     ---")
            continue
        m = [statistics.median(x[i] for x in rows) for i in range(9)]
        print(
            f"  {hname:34s} {m[0]:7.2f} {m[1]:7.2f} {m[2]:+7.2f} | "
            f"{m[3]:7.2f} {m[4]:7.2f} {m[5]:7.2f} | {m[6]:+7.2f} {m[7]:+7.2f} {m[8]:+7.2f}"
        )


def main() -> None:
    ap = argparse.ArgumentParser(description="Analyze TP8/1-GPU stamp binary dumps.")
    ap.add_argument("files", nargs="+", type=Path, help="stamps_1gpu.bin or stamps_tray0.bin stamps_tray1.bin")
    ap.add_argument("--per-rank", action="store_true", help="Also print separate summary per rank")
    args = ap.parse_args()

    recs = read_records(args.files)
    ranks = sorted({r["rank"] for r in recs})
    summarize_records(recs, f"ALL RANKS {ranks}")
    if args.per_rank and len(ranks) > 1:
        for rk in ranks:
            summarize_records([r for r in recs if r["rank"] == rk], f"RANK {rk}")


if __name__ == "__main__":
    main()
