# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Independent verifier for TP8 cut objects against production orig/*.hsaco:
- Exact descriptor (.rodata) and ELF LOAD segments match production (scratch=0 preserved).
- Every reachable instruction is byte-identical to production (or a branch to the same target,
  or an allowed cut/exit-stub instruction).
- Zero reachable s_code_end filler, exact 2 s_endpgm (normal exit + start_gate STOP exit),
  zero pending barriers at every s_endpgm, farthest s_prefetch_inst_pc_rel inside loaded image.
- Checks the v_nop immediately after each reachable tensor instruction."""

from __future__ import annotations

import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import co2s
from verify import counts, load, reach, succ

ALLOWED_NEW = re.compile(
    r"s_nop 0$|"
    r"s_get_pc_i64 s\[102:103\]|"
    r"s_add_co_u32 s102, s102|"
    r"s_add_co_ci_u32 s103, s103|"
    r"s_set_pc_i64 s\[102:103\]|"
    r"s_cmp_lg_u32 s\d+, \d+$|"
    r"s_branch \d+$|"
    r"s_cbranch_scc1 6$|"
    r"s_mov_b32 exec_lo, -1$|"
    r"s_wait_\w+ 0x0$|"
    r"s_barrier_signal -1$|"
    r"s_barrier_wait 0xffff$|"
    r"v_mov_b32_e32 v\d+, v0$|"
    r"s_mov_b32 s\d+, s\d+$|"
    r"v_readlane_b32 s\d+, v\d+, \d+$|"
    r"s_load_b64 s\[\d+:\d+\], s\[\d+:\d+\], 0x138 nv$"
)


def main(orig_path: str, cut_path: str, seg, expect_ends: int = 2) -> dict:
    b0, S0, I0, z = load(orig_path)
    b1, S1, I1, _ = load(cut_path)
    err = []
    I0 = [[a + z, t, w] for a, t, w in I0]
    I1 = [[a + z, t, w] for a, t, w in I1]
    if S0[".rodata"]["data"] != S1[".rodata"]["data"]:
        err.append("descriptor differs")
    if co2s.loads(b0)[0] != co2s.loads(b1)[0]:
        err.append("segments differ")
    R0, R1 = succ(I0), succ(I1)
    r0, r1 = reach(R0), reach(R1)
    at0 = {x[0]: k for k, x in enumerate(I0)}
    M = {}
    seg_i = [[int(x, 16) for x in s] for s in seg]
    for a, b, n in seg_i:
        for k in range(at0[a], len(I0)):
            if I0[k][0] >= b:
                break
            M[I0[k][0] - a + n] = k

    new = []
    moved = 0
    for k in sorted(r1):
        a, t, w = I1[k]
        q = M.get(a)
        if q is None:
            new.append((hex(a), t, None))
            continue
        x = I0[q]
        if x[2] == w and not t.startswith(("s_branch", "s_cbranch", "s_set_pc")):
            continue
        op = t.split()[0]
        same = x[1].split()[0] == op and len(x[2]) == len(w)
        if same and op.startswith(("s_branch", "s_cbranch", "s_set_pc")):
            g1 = [M.get(I1[y][0]) for y in R1[k]]
            g0 = R0[q]
            if g1 == g0 or all(p == s or (p is None) for p, s in zip(g1, g0)):
                bad = [I1[y][0] for y, p in zip(R1[k], g1) if p is None]
                if x[2] != w:
                    moved += 1
                if bad:
                    new.append((hex(a), t, "target is a cut: " + hex(bad[0])))
                continue
        if (same and op.startswith("s_add_co") and "s102" in t) or (
            same and op.startswith("s_add_co_ci") and "s103" in t
        ):
            moved += 1
            continue
        new.append((hex(a), t, x[1]))

    if [k for k in r1 if I1[k][1] == "s_code_end"]:
        err.append("filler can be reached")
    ends = [k for k in r1 if I1[k][1] == "s_endpgm"]
    if len(ends) != expect_ends:
        err.append(f"{len(ends)} ends (expected {expect_ends})")

    # Pending barrier check across full reachable CFG
    P = {0: frozenset()}
    q = [0]
    bm = {"1": {"1", "2"}, "0xfffd": {"-3"}, "0xffff": {"-1"}}
    while q:
        k = q.pop()
        t = I1[k][1].split()
        s = P[k]
        if t[0] == "s_barrier_signal":
            s = s | {t[1]}
        if t[0] == "s_barrier_wait":
            s = s - bm.get(t[1], {t[1]})
        for x in R1[k]:
            n = P.get(x)
            u = s if n is None else n | s
            if u != n:
                P[x] = u
                q.append(x)
    for ek in ends:
        if P.get(ek):
            err.append(f"barrier pending at end {hex(I1[ek][0])}: {sorted(P[ek])}")

    # Instruction prefetch inside loaded ELF image
    top = max(v + ((sz + 4095) & ~4095) for fl, v, fs, sz in co2s.loads(b1))
    far = 0
    for k in r1:
        m = re.match(r"s_prefetch_inst_pc_rel (\S+), null, (\d+)", I1[k][1])
        if m:
            far = max(far, I1[k][0] + 8 + int(m[1], 0) + 128 * (int(m[2]) + 1))
    if far > top:
        err.append(f"instruction prefetch past image {far:#x} > {top:#x}")

    # Check every inserted/changed instruction matches ALLOWED_NEW
    un = [x for x in new if not ALLOWED_NEW.match(x[1]) and not (x[2] or "").startswith("target is a cut")]
    if un:
        err.append(("unknown new instructions", un[:5]))

    # Check every tensor_load/store in reachable code has immediate v_nop
    tbad = 0
    for k in r1:
        if I1[k][1].startswith("tensor_") and (k + 1 >= len(I1) or I1[k + 1][1] != "v_nop"):
            tbad += 1
    if tbad:
        err.append(f"tdm v_nop violations: {tbad}")

    C = counts(I1, r1)
    C0 = counts(I0, r0)
    return {
        "object": Path(cut_path).name,
        "errors": err,
        "instructions": [len(r1), len(r0)],
        "new": new,
        "offsets_changed": moved,
        "counts": {k: [v, C0[k]] for k, v in C.items()},
        "kept_ranges": [(hex(a), hex(b), hex(n)) for a, b, n in seg_i],
    }
