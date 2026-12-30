# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Paired step time of k7a/k9/k9a vs ctl and again at 142K and 700K (real picks, strict ALL_EXACT)."""

import sys
from itertools import product
from math import isfinite
from pathlib import Path
from statistics import median

from sorted_compare import Counter, Picks, summary

BASE = ("ctl", "k7a", "k9", "k9a", "again")
arms = BASE
sizes = (142000, 700000)
orders = ("fwd", "rev")
parts = ("logits", "hidden", "tokens", "sorted_selection", "kv")
procs = tuple(product(range(1), orders))


def check(ok, message):
    if not ok:
        raise ValueError(message)


def control(arm):
    return "ctl"


def read(path, pair, order, dry):
    lines = path.read_text().splitlines()
    starts = [s.split() for s in lines if s.startswith("BEGIN ")]
    mode = "--dry" if dry else "--run"
    check(len(starts) == 1 and starts[0][1] == mode and starts[0][3:] == [f"order={order}", f"pair={pair}"], path)
    check(lines.count("CTX_OK") == 1 and not any("FAIL" in s for s in lines), path)
    check(sum(s.startswith("BASELINE evicted_ms=") for s in lines) == 1, path)
    ready = [s.split()[1:3] for s in lines if s.startswith("READY ")]
    check(ready == [[a, str(n)] for a in (arms if order == "fwd" else arms[::-1]) for n in sizes], path)
    rows = {}
    for s in lines:
        if not s.startswith("ROW "):
            continue
        cols = s.split()
        check(len(cols) == 43, s)
        arm = cols[1]
        n, rd, q, timed, epoch = map(int, cols[2:7])
        us, wall, ev = map(float, cols[7:10])
        falls = tuple(map(int, cols[10:14]))
        anchors = tuple(map(float, cols[14:38]))
        bits = tuple(cols[38:])
        check(all(isfinite(x) for x in anchors) and all(0 <= x <= 6 for x in falls), s)
        check(0 < us < 500000 and isfinite(wall) and ev == 0 and epoch == 2 + 4 * (rd + 2) + q, s)
        check(timed == int(rd >= 0 and q > 0) and all(len(b) == 16 for b in bits), s)
        check((int(bits[4], 16) != 0) == ((rd, q) in ((-2, 0), (7, 3))), s)
        key = arm, n, rd, q
        check(key not in rows, s)
        rows[key] = us, falls, bits
    expected = []
    narm = len(arms)
    nctx = len(sizes)
    for rd in range(-2, 8):
        flip = (rd + 2 + (order == "rev")) % 2
        rot = 2 * pair + 5 * ((rd + 2) // 2)
        for i in range(nctx - 1, -1, -1) if flip else range(nctx):
            for a in range(narm - 1, -1, -1) if flip else range(narm):
                expected.extend((arms[(a + rot) % narm], sizes[(i + pair) % nctx], rd, q) for q in range(4))
    check(list(rows) == expected, f"{path} visit order or missing samples")
    logits = {}
    for s in lines:
        if not s.startswith("LOGIT "):
            continue
        cols = s.split()
        check(len(cols) == 8, s)
        key = (cols[1], *map(int, cols[2:5]))
        vals = tuple(map(float, cols[5:]))
        check(key in rows and key not in logits and all(isfinite(v) and v >= 0 for v in vals), s)
        check(bool(vals[0]) == bool(vals[1]) == bool(vals[2]), s)
        if vals[0]:
            check(rows[key][2][0] != rows[(control(key[0]), *key[1:])][2][0], s)
        logits[key] = vals
    check(logits.keys() == rows.keys(), path)
    return rows, logits


def analyze(root, dry):
    global procs
    if not dry:
        procs = tuple(product(range(5), orders))
    reps = 1 if dry else 5
    denom = f"of {80 * reps * len(sizes)} (kv of {4 * reps * len(sizes)})"
    diff = {}
    diff_mean = {}
    diff_ag = {}
    level = {}
    data = {}
    logits = {}
    picks = {}
    fall_tot = {}
    for pair, order in procs:
        rows, logits[pair, order] = read(root / f"{pair}-{order}.log", pair, order, dry)
        data[pair, order] = rows
        picks[pair, order] = Picks(root / f"{pair}-{order}.picks", rows, arms)
        for arm, n in product(arms, sizes):
            m = lambda a, rd, rows=rows, n=n: median(rows[a, n, rd, q][0] for q in range(1, 4))
            diff[pair, order, arm, n] = median(m(arm, rd) - m(control(arm), rd) for rd in range(8))
            diff_ag[pair, order, arm, n] = median(m(arm, rd) - m("again", rd) for rd in range(8))
            diff_mean[pair, order, arm, n] = median(
                m(arm, rd) - 0.5 * (m("ctl", rd) + m("again", rd)) for rd in range(8)
            )
            level[pair, order, arm, n] = median(rows[arm, n, rd, q][0] for rd in range(8) for q in range(1, 4))
            falls = tuple(map(sum, zip(*(rows[arm, n, r, q][1] for r in range(8) for q in range(1, 4)))))
            fall_tot[pair, order, arm, n] = sum(falls)
            print(
                "PROCESS",
                pair,
                order,
                arm,
                n,
                "median_us",
                round(level[pair, order, arm, n], 2),
                "minus_ctl",
                round(diff[pair, order, arm, n], 2),
                "minus_mean",
                round(diff_mean[pair, order, arm, n], 2),
                "fallback/144",
                *falls,
            )
            if dry:
                want = (arms.index(arm) - arms.index(control(arm))) * 1.0
                check(abs(diff[pair, order, arm, n] - want) < 1e-6 and falls == (0,) * 4, (arm, n))
    print('\nTIME in us, negative = faster than control. Paired processes. "again" = control twice (noise).')
    for n, arm in product(sizes, arms):
        d = [diff[p, o, arm, n] for p, o in procs]
        dm = [diff_mean[p, o, arm, n] for p, o in procs]
        da = [diff_ag[p, o, arm, n] for p, o in procs]
        ft = sum(fall_tot[p, o, arm, n] for p, o in procs)
        print(
            "SUMMARY",
            n,
            f"{arm:12}",
            "step",
            round(median(level[p, o, arm, n] for p, o in procs), 1),
            "minus_ctl",
            round(median(d), 2),
            "minus_again",
            round(median(da), 2),
            "minus_mean",
            round(median(dm), 2),
            f"[{min(dm):+.1f},{max(dm):+.1f}]",
            "fwd",
            round(median(diff_mean[p, "fwd", arm, n] for p in range(reps)), 2),
            "rev",
            round(median(diff_mean[p, "rev", arm, n] for p in range(reps)), 2),
            "faster",
            f"{sum(x < 0 for x in dm)}/{2 * reps}",
            "falls",
            ft,
        )
    print("\nBITS: launches whose output differs from ctl of the same process, context and epoch.")

    def count(a, b, cross=False):
        bad = [0] * 5
        first = None
        counts = Counter()
        examples = {}
        for p, o in procs:
            other = data[procs[0]] if cross else data[p, o]
            for n, rd, q in product(sizes, range(-2, 8), range(4)):
                x = data[p, o][a, n, rd, q][2]
                y = other[b, n, rd, q][2]
                mismatch = picks[p, o].compare(
                    (a, n, rd, q), picks[procs[0] if cross else (p, o)], (b, n, rd, q), counts, examples, p, o
                )
                for j in range(5):
                    if mismatch if j == 3 else x[j] != y[j]:
                        bad[j] += 1
                        first = first or (parts[j], p, o, n, rd, q)
        if counts["icand", "ordered_diff"]:
            print("BLOCK_ORDER_DIFFERENCE", a, counts["icand", "ordered_diff"])
            bad[3] = max(bad[3], 1)
        summary(a + ("_cross" if cross else "_vs_" + b), counts, examples)
        return bad, first

    noisy = False
    for a, b, cross, label in [("ctl", "ctl", True, "across processes"), ("again", "ctl", False, "control twice")]:
        bad, first = count(a, b, cross)
        noisy |= any(bad)
        print(
            "REPEAT",
            f"{b:12}",
            label,
            *(f"{k}={v}" for k, v in zip(parts, bad)),
            denom,
            "" if first is None else f"first={first}",
        )
    different = []
    for arm in arms:
        if arm in ("ctl", "again"):
            continue
        bad, first = count(arm, control(arm))
        if any(bad):
            different.append(arm)
        print(
            "BITS",
            f"{arm:12}",
            "DIFFERENT" if any(bad) else "SAME",
            *(f"{k}={v}" for k, v in zip(parts, bad)),
            denom,
            "" if first is None else f"first={first}",
        )
    print(
        "BITS_RESULT",
        ("CONTROL_NOT_REPEATABLE " if noisy else "")
        + ("DIFFERENT " + " ".join(different) if different else "ALL_SAME"),
    )
    for n, arm in product(sizes, arms):
        v = [logits[p, o][arm, n, r, q] for p, o in procs for r in range(-2, 8) for q in range(4)]
        print(
            "LOGIT_DIFF",
            n,
            arm,
            "launches",
            len(v),
            "max_abs",
            max(x[0] for x in v),
            "median_rmse",
            median(x[1] for x in v),
            "median_rel_l2",
            median(x[2] for x in v),
            "max_rel_l2",
            max(x[2] for x in v),
        )
    check(not noisy, "control mismatch")
    check(not different, "output differs")
    print("ALL_EXACT")
    print("DRY_OK" if dry else "RESULT_ARMS")


if __name__ == "__main__":
    check(len(sys.argv) == 3 and sys.argv[1] in ("--dry", "--results"), "--dry|--results LOGDIR")
    analyze(Path(sys.argv[2]), sys.argv[1] == "--dry")
