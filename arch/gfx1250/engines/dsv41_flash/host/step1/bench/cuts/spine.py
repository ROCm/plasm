# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Instructions that every main wave passes on the way start -> goal (dominators), and the pending barrier state there."""

import sys

sys.path.insert(0, "tools")


def dominators(c, start, goal, cut=()):
    """indices k such that every path start->goal passes k, in order. cut: removed edges (a,b)"""
    cut = set(cut)
    fw = c.reach([start], edges=cut)
    bw = set()
    st = [goal]
    while st:
        k = st.pop()
        if k in bw:
            continue
        bw.add(k)
        st += [p for p in c.pred[k] if (p, k) not in cut and p in fw]
    N = fw & bw
    order = []
    seen = set()
    st = [(start, iter([x for x in c.succ[start] if x in N and (start, x) not in cut]))]
    seen.add(start)
    while st:
        k, it = st[-1]
        for x in it:
            if x not in seen and k != goal:
                seen.add(x)
                st.append((x, iter([y for y in c.succ[x] if y in N and (x, y) not in cut])))
                break
        else:
            order.append(k)
            st.pop()
    rpo = order[::-1]
    num = {k: i for i, k in enumerate(rpo)}
    idom = {start: start}
    ch = True
    while ch:
        ch = False
        for k in rpo[1:]:
            ps = [p for p in c.pred[k] if p in idom and p in num and (p, k) not in cut and p != goal]
            n = ps[0]
            for p in ps[1:]:
                a, b = n, p
                while a != b:
                    while num[a] > num[b]:
                        a = idom[a]
                    while num[b] > num[a]:
                        b = idom[b]
                n = a
            if idom.get(k) != n:
                idom[k] = n
                ch = True
    o = [goal]
    while o[-1] != start:
        o.append(idom[o[-1]])
    return o[::-1]


def pending(c, start, edges=()):
    """forward: set of barriers signalled but not yet waited for, per instruction (before it). Union over paths."""
    edges = set(edges)
    P = {start: frozenset()}
    st = [start]
    m = {"1": {"1", "2"}, "0xfffd": {"-3"}, "0xffff": {"-1"}}
    while st:
        k = st.pop()
        t = c.I[k][1].split()
        s = P[k]
        if t[0] == "s_barrier_signal":
            s = s | {t[1]}
        if t[0] == "s_barrier_wait":
            s = s - m.get(t[1], {t[1]})
        for x in c.succ[k]:
            if (k, x) in edges:
                continue
            n = P.get(x)
            q = s if n is None else n | s
            if q != n:
                P[x] = q
                st.append(x)
    return P
