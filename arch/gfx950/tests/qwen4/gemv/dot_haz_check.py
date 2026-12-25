#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""dot_haz_check.py <bin>... - every v_dot4 result vN: the next 3 wait states
(instructions; s_nop k counts k+1) must not read vN, except a v_dot4 reading
it as src2 (accumulator chain)."""

import re
import sys
from pathlib import Path

from reasm_check import listing

if not sys.argv[1:]:
    sys.exit("no gfx950 kernels supplied")
bad = 0
for arg in sys.argv[1:]:
    p = Path(arg)
    _, ins = listing(p)
    dots = 0
    n = 0
    for i, a in enumerate(ins):
        if not a.startswith("v_dot4"):
            continue
        dots += 1
        dst = re.match(r"v_dot4\w*\s+(v\d+)", a).group(1)
        ws = 0
        for b in ins[i + 1 :]:
            if ws >= 3:
                break
            if b.startswith("s_nop"):
                ws += int(b.split()[1]) + 1
                continue
            ops = [x.strip() for x in b.split(None, 1)[1].split(",")] if len(b.split(None, 1)) > 1 else []
            srcs = ops[1:]
            if b.startswith("v_dot4") and ops[0] == dst and srcs[2:3] == [dst] and dst not in srcs[:2]:
                break  # same-opcode accumulator chain continues
            if dst in srcs or any(re.search(rf"\b{dst}\b", s) for s in srcs):
                print(f"{p.name}: HAZARD {a!r} -> {b!r} after {ws} wait states")
                n += 1
                break
            ws += 1
    if not dots:
        sys.exit(f"{p}: no v_dot4 instructions")
    print(f"{p.name}: {dots} dot instructions, {n} dot hazards")
    bad += n
sys.exit(1 if bad else 0)
