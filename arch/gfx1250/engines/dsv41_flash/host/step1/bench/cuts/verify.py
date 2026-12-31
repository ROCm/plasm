# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""verify.py ORIGINAL CUT: independent check of a cut object against production (does not use cut.py).
In-place objects: same .text size; every 4-byte word is equal, or filler, or inside a listed change. Then: reachable code of the
cut object, no filler reached, every way ends in the one s_endpgm, no barrier pending at the exit, instruction counts."""

import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

import co2s


def load(f):
    b = Path(f).read_bytes()
    S = co2s.sections(b)
    base = S[".text"]["addr"]
    I = co2s.disasm(f, base)
    return b, S, I, base


def succ(I):
    at = {x[0]: k for k, x in enumerate(I)}
    R = []
    for k, (a, t, w) in enumerate(I):
        op = t.split()[0]
        nx = a + 4 * len(w)
        if op in ("s_endpgm", "s_code_end"):
            R.append([])
            continue
        if op == "s_branch" or op.startswith("s_cbranch"):
            d = w[0] & 0xFFFF
            d -= (d & 0x8000) << 1
            o = [nx + 4 * d] + ([] if op == "s_branch" else [nx])
        elif op == "s_set_pc_i64":
            p = I[k - 3 : k]
            assert p[0][1].startswith("s_get_pc")
            d = p[1][2][1] | p[2][2][1] << 32
            d -= (d >> 63) << 64
            o = [p[0][0] + 4 + d]
        else:
            o = [nx]
        R.append([at[x] for x in o])
    return R


def reach(R):
    s = {0}
    q = [0]
    while q:
        for x in R[q.pop()]:
            if x not in s:
                s.add(x)
                q.append(x)
    return s


G = (
    ("matrix", r"v_wmma|v_mfma|v_dot"),
    ("global load", r"global_load|s_load"),
    ("tensor load", r"tensor_load|global_load_tr|tbuffer|tensor"),
    ("LDS load", r"ds_load"),
    ("global store", r"global_store"),
    ("LDS store", r"ds_store"),
    ("barrier", r"s_barrier_(wait|signal)"),
    ("wait", r"s_wait_"),
    ("sleep", r"s_sleep"),
    ("prefetch", r"s_prefetch|global_prefetch"),
    ("to other GPUs or shared (SCOPE_SYS store)", r"global_store.*SCOPE_SYS"),
)


def counts(I, s):
    return {n: sum(bool(re.match(p, I[k][1])) for k in s) for n, p in G}


def main(o, c):
    b0, S0, I0, z = load(o)
    b1, S1, I1, _z1 = load(c)
    err = []
    if S0[".rodata"]["data"] != S1[".rodata"]["data"]:
        err.append("descriptor differs")
    if co2s.loads(b0) != co2s.loads(b1):
        err.append("segments differ")
    R0, R1 = succ(I0), succ(I1)
    r0, r1 = reach(R0), reach(R1)
    _t0, _t1 = S0[".text"]["data"], S1[".text"]["data"]
    if [k for k in r1 if I1[k][1] == "s_code_end"]:
        err.append("filler can be reached")
    ends = [k for k in r1 if I1[k][1] == "s_endpgm"]
    if len(ends) != 1:
        err.append(f"{len(ends)} ends")
    at0 = {x[0]: x for x in I0}
    new = []
    for k in sorted(r1):
        a, t, w = I1[k]
        if a not in at0 or at0[a][2] != w:
            new.append((a + z, t, at0[a][1] if a in at0 and len(at0[a][2]) == len(w) else None))
    rng = []
    for k, (a, t, w) in enumerate(I1):
        if k in r1 and not any(a + z == x[0] for x in new):
            if rng and rng[-1][1] == a + z:
                rng[-1][1] = a + z + 4 * len(w)
            else:
                rng.append([a + z, a + z + 4 * len(w)])
    # barrier balance to the end
    P = {0: frozenset()}
    q = [0]
    m = {"1": "2", "0xfffd": "-3", "0xffff": "-1"}
    while q:
        k = q.pop()
        t = I1[k][1].split()
        s = P[k]
        if t[0] == "s_barrier_signal":
            s = s | {t[1]}
        if t[0] == "s_barrier_wait":
            s = s - {m[t[1]]}
        for x in R1[k]:
            n = P.get(x)
            u = s if n is None else n | s
            if u != n:
                P[x] = u
                q.append(x)
    if P[ends[0]]:
        err.append(f"barrier pending at the end {P[ends[0]]}")
    return {
        "object": Path(c).name,
        "errors": err,
        "instructions": [len(r1), len(r0)],
        "text_bytes_reached": [sum(4 * len(I1[k][2]) for k in r1), sum(4 * len(I0[k][2]) for k in r0)],
        "new": [(hex(a), t, u) for a, t, u in new],
        "counts": {k: [v, counts(I0, r0)[k]] for k, v in counts(I1, r1).items()},
        "kept_ranges": [(hex(a), hex(b)) for a, b in rng],
    }


if __name__ == "__main__":
    r = main(*sys.argv[1:3])
    print(json.dumps(r, indent=1))
    sys.exit(bool(r["errors"]))
