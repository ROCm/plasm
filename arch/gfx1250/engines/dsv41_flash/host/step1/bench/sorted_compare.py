# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Pair real and pool indices before sorting independently inside each 512-key row."""

from collections import Counter

import numpy as np

layers = (2, 8, 14, 20, 24, 28, 32, 36)
dt = np.dtype([("arm", "<u4"), ("epoch", "<u4"), ("key", "<u8", (8, 6, 512)), ("cand", "<u4", (6, 2048))])
assert dt.itemsize == 245768


class Picks:
    def __init__(self, path, rows, arms):
        if path.stat().st_size != len(rows) * dt.itemsize:
            raise ValueError("bad pick file length")
        self.raw = np.memmap(path, dtype=dt, mode="r")
        self.index = {k: j for j, k in enumerate(rows)}
        for (a, n, r, q), j in self.index.items():
            if self.raw["arm"][j] != arms.index(a) or self.raw["epoch"][j] != 2 + 4 * (r + 2) + q:
                raise ValueError("pick sample order")
        # uint64 bijection of two uint32 words, preserving both and all multiplicities.
        self.sorted = np.sort(self.raw["key"], axis=-1)
        self.blocks = np.sort(self.raw["cand"], axis=-1)

    def compare(self, a, other, b, counts, first, p, o):
        i, j = self.index[a], other.index[b]
        bad = False
        for typ, x, y, xx, yy in (
            ("irow", self.raw["key"][i], other.raw["key"][j], self.sorted[i], other.sorted[j]),
            ("icand", self.raw["cand"][i], other.raw["cand"][j], self.blocks[i], other.blocks[j]),
        ):
            counts[typ, "rows"] += xx.size // xx.shape[-1]
            counts[typ, "ordered_diff"] += int(np.any(x != y, axis=-1).sum())
            diff = np.any(xx != yy, axis=-1)
            counts[typ, "sorted_diff"] += int(diff.sum())
            if not diff.any():
                continue
            bad = True
            for idx in zip(*np.where(diff)):
                ly = layers[idx[0]] if typ == "irow" else 20
                key = typ, a[1], ly, int(idx[-1])
                counts[key] += 1
                if key in first:
                    continue
                u, v = Counter(map(int, xx[idx])), Counter(map(int, yy[idx]))

                def unpack(t, typ=typ):
                    return (t & 0xFFFFFFFF, t >> 32) if typ == "irow" else t

                first[key] = (
                    p,
                    o,
                    2 + 4 * (a[2] + 2) + a[3],
                    sum((u - v).values()),
                    unpack(next(iter(u - v))),
                    unpack(next(iter(v - u))),
                )
        return bad


def summary(label, counts, first):
    for kind in ("irow", "icand"):
        print(
            "PICKS",
            label,
            kind,
            "rows",
            counts[kind, "rows"],
            "ordered_diff",
            counts[kind, "ordered_diff"],
            "sorted_diff",
            counts[kind, "sorted_diff"],
        )
    for key in sorted(first):
        print("PICK_DIFF", label, *key, "launches", counts[key], "first_pair_order_epoch_nchanged_arm_ref", *first[key])
