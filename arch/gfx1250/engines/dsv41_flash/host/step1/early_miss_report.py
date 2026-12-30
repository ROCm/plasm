# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Match two complete server logs after an early-token run."""

import gzip
import re
import sys
from collections import Counter

event = re.compile(
    r"server: early miss tray=([01]) step=(\d+) epoch=(\d+) bank=(\d+) local=(\w+) rank=(-?\d+) peer_missed=([01])"
)
total = re.compile(r"early tokens: (\d+) steps, (\d+) missed")
guard = re.compile(r"early misses during guard steps: (\d+), after guard steps: (\d+)")


def parse(lines, tray):
    rows, totals, guards = {}, [], []
    for line in lines:
        if "server: early miss " in line:
            m = event.search(line)
            if not m:
                raise ValueError("malformed event")
            t, step, epoch, bank, why, rank, other = m.groups()
            k = (int(step), int(epoch), int(bank))
            if int(t) != tray or k in rows:
                raise ValueError(f"wrong tray or duplicate {tray} {k}")
            if why == "ticket_timeout" and 0 <= int(rank) < 4:
                why += f"(r{4 * tray + int(rank)})"
            elif why not in ("ready", "injected", "preview_pending", "preview_timeout") or rank != "-1":
                raise ValueError(f"bad reason/rank {tray} {k}")
            rows[k] = (why, int(other))
        totals += total.findall(line)
        guards += guard.findall(line)
    if len(totals) != 1 or len(guards) != 1:
        raise ValueError(f"tray {tray} needs one complete shutdown summary")
    counts = tuple(map(int, totals[0] + guards[0]))
    if counts[1] != len(rows) or counts[1] != sum(counts[2:]):
        raise ValueError(f"tray {tray} events {len(rows)} disagree with counts {counts}")
    return rows, counts


def match(a, b):
    left, counts = parse(a, 0)
    right, second = parse(b, 1)
    if counts != second or left.keys() != right.keys():
        raise ValueError("tray counts or (step,epoch,bank) do not match")
    pairs = Counter()
    for k, (u, x) in left.items():
        v, y = right[k]
        if x != (v != "ready") or y != (u != "ready") or not (x or y):
            raise ValueError(f"peer flags disagree {k}")
        pairs[u, v] += 1
    return counts, pairs


def read(name):
    return (gzip.open if name.endswith(".gz") else open)(name, "rt", errors="replace")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit("usage: early_miss_report.py tray0.log tray1.log")
    with read(sys.argv[1]) as a, read(sys.argv[2]) as b:
        counts, pairs = match(a, b)
    print("sent=%d missed=%d guard=%d after=%d" % counts)
    for (u, v), n in pairs.most_common():
        print(f"{n:5d} tray0={u} tray1={v}")
