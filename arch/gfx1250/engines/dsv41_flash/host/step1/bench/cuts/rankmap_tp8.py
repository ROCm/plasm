# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Map rank-0 cut addresses to ranks 1..7 by matching (opcode, source-line) order on sync/branch instructions."""

from __future__ import annotations

from collections import defaultdict

KEY = ("s_barrier", "s_wait_storecnt", "s_cbranch", "s_branch", "global_inv", "global_atomic")


def table(c):
    d = defaultdict(list)
    last = ""
    for k in range(len(c.I)):
        o = c.I[k][1].split()[0]
        if o.startswith(KEY):
            if c.src[k]:
                last = c.src[k]
            d[(o, c.src[k] or "behind " + last)].append(k)
    return d


class Map:
    def __init__(self, c0, c1):
        self.c0, self.c1 = c0, c1
        self.t0, self.t1 = table(c0), table(c1)
        self.pos = {k: (q, i) for q, v in self.t0.items() if len(v) == len(self.t1.get(q, ())) for i, k in enumerate(v)}

    def key(self, k: int) -> int:
        q, i = self.pos[k]
        assert len(self.t0[q]) == len(self.t1[q]), (q, len(self.t0[q]), len(self.t1[q]))
        return self.t1[q][i]

    def __call__(self, a: int) -> int:
        k = self.c0.at[a]
        r = []
        if k in self.pos:
            r.append(self.key(k))
        if k - 1 in self.pos and not self.c0.I[k - 1][1].startswith("s_branch"):
            r.append(self.key(k - 1) + 1)
        for b in self.c0.pred[k]:
            if b != k - 1 and b in self.pos and self.c0.I[b][1].startswith(("s_cbranch", "s_branch")):
                r.append(self.c1.succ[self.key(b)][0])
        assert r, ("no rankmap match", hex(a), self.c0.I[k][1], self.c0.src[k])
        r = set(r)
        assert len(r) == 1, ("ambiguous rankmap match", hex(a), [hex(self.c1.I[x][0]) for x in r])
        x = r.pop()
        assert self.c0.I[k][1].split()[0] == self.c1.I[x][1].split()[0] or k not in self.pos, (
            hex(a),
            self.c0.I[k][1],
            self.c1.I[x][1],
        )
        return self.c1.I[x][0]
