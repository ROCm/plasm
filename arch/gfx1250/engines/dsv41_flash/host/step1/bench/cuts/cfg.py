# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Control flow graph of a production object, from its .map file (address, text, source chain)."""

from pathlib import Path

if not __debug__:
    raise RuntimeError("cut validation requires Python assertions")
import co2s


class Cfg:
    def __init__(s, n):
        s.n = n
        f = f"orig/{n}.hsaco"
        b = Path(f).read_bytes()
        S = co2s.sections(b)
        s.base = S[".text"]["addr"]
        I = co2s.disasm(f, s.base)
        s.S = S
        with open(f"asm/{n}.map") as stream:
            M = [l.rstrip("\n").split("\t") for l in stream]
        assert len(M) == len(I) and all(int(m[0], 16) == i[0] + s.base and m[1] == i[1] for m, i in zip(M, I))
        s.I = [(i[0] + s.base, i[1], i[2]) for i in I]
        s.src = [m[2] for m in M]
        s.at = {x[0]: k for k, x in enumerate(s.I)}
        s.succ = []
        k = 0
        for k, (a, t, w) in enumerate(s.I):
            op = t.split()[0]
            nx = a + 4 * len(w)
            o = []
            if op == "s_endpgm" or op == "s_code_end":
                pass
            elif op == "s_branch" or op.startswith("s_cbranch"):
                d = w[0] & 0xFFFF
                d -= (d & 0x8000) << 1
                o = [nx + 4 * d]
                if op != "s_branch":
                    o.append(nx)
            elif op == "s_set_pc_i64":
                p = s.I[k - 3 : k]
                assert p[0][1].startswith("s_get_pc_i64"), (hex(a), p)
                d = p[1][2][1] | (p[2][2][1] << 32)
                d -= (d >> 63) << 64
                o = [p[0][0] + 4 + d]
            elif op in ("s_swap_pc_i64", "s_call_i64"):
                raise SystemExit("call")
            else:
                o = [nx]
            s.succ.append([s.at[x] for x in o])
        s.pred = [[] for _ in s.I]
        for k, o in enumerate(s.succ):
            for x in o:
                s.pred[x].append(k)

    def reach(s, start, stop=(), edges=None):
        seen = set()
        st = list(start)
        while st:
            k = st.pop()
            if k in seen or k in stop:
                continue
            seen.add(k)
            for x in s.succ[k]:
                if edges and (k, x) in edges:
                    continue
                st.append(x)
        return seen

    def co(s, k):
        return " < ".join(s.src[k].split(" < ")[:3])

    def show(s, a, b):
        for k in range(min(k for x, k in s.at.items() if x >= a), max(k for x, k in s.at.items() if x <= b) + 1):
            print(f"{s.I[k][0]:06x} {s.I[k][1][:86]:86s} {s.co(k)[:110]}")
