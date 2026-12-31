# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Source position of every instruction of an object with line information: list of (offset, [(file, line), ... inner to outer])."""

import ast
import json
import subprocess
import sys
from pathlib import Path

import co2s


def chains(f):
    b = Path(f).read_bytes()
    base = co2s.sections(b)[".text"]["addr"]
    I = co2s.disasm(f, base)
    r = subprocess.run(
        [co2s.BIN + "llvm-symbolizer", "--obj=" + str(f), "--inlining", "--output-style=JSON"],
        input="\n".join(hex(x[0] + base) for x in I) + "\n",
        capture_output=True,
        check=False,
        text=True,
    ).stdout.splitlines()
    assert len(r) == len(I), (len(r), len(I))
    O = []
    for (a, t, w), l in zip(I, r):
        O.append(
            (a, t, [(Path(s["FileName"]).name, s["Line"]) for s in json.loads(l).get("Symbol", []) if s["FileName"]])
        )
    return O


class Fun:
    def __init__(s, d):
        s.t = {}
        for p in Path(d).glob("*.py"):
            L = []

            def go(n, pre, L=L):
                for x in ast.iter_child_nodes(n):
                    if isinstance(x, ast.FunctionDef):
                        L.append((x.lineno, x.end_lineno, pre + x.name))
                        go(x, pre + x.name + ".")
                    else:
                        go(x, pre)

            go(ast.parse(p.read_text()), "")
            s.t[p.name] = L

    def __call__(s, f, l):
        h = [x for x in s.t.get(f, []) if x[0] <= l <= x[1]]
        return min(h, key=lambda x: x[1] - x[0])[2] if h else ""


if __name__ == "__main__":
    import collections

    O = chains(sys.argv[1])
    F = Fun(sys.argv[2])
    c = collections.Counter()
    d = collections.Counter()
    for a, t, ch in O:
        if t == "s_code_end":
            continue
        d[len(ch)] += 1
        fs = [f"{x[0][:-3]}.{F(*x)}" for x in ch if x[1]]
        c[" < ".join(fs[:4])] += 1
    print(d)
    for k, v in c.most_common(75):
        print(v, k)
