#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Complete compiler output (gfx950 .s) whose inline assembly the compiler did not look into.

  finish_inline_asm.py FILE.s [--first-agpr N]

A buffer instruction must not read a scalar register within 5 wait states of the vector instruction that
wrote it. The compiler keeps this rule in its own code only: insert the missing s_nop in front of the
buffer instructions of inline assembly. With --first-agpr, also check that the compiler's code leaves the
accumulation registers from aN on to the inline assembly.
"""

import argparse
import re
import sys
from pathlib import Path

WAIT = 5
WRITES_SGPR = re.compile(r"v_readlane_b32|v_readfirstlane_b32|v_cmp\w*_e64|v_\w+_co_\w+")


def registers(text, kind):
    """numbers of the scalar ("s") or accumulation ("a") registers named in an operand list"""
    found = {int(n) for n in re.findall(rf"\b{kind}(\d+)\b", text)}
    for a, b in re.findall(rf"\b{kind}\[(\d+):(\d+)\]", text):
        found.update(range(int(a), int(b) + 1))
    return found


def missing_wait(operands, before):
    """wait states missing in front of a buffer instruction, given the (op, operands, wait states) before it"""
    used, waited = registers(operands, "s"), 0
    for op, args, states in reversed(before):
        if waited >= WAIT:
            break
        if WRITES_SGPR.fullmatch(op) and registers(args.split(",")[0], "s") & used:
            return WAIT - waited
        waited += states
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("file", type=Path)
    ap.add_argument("--first-agpr", type=int)
    a = ap.parse_args()
    out, before, inline, inserted, top = [], [], False, 0, -1
    for line in a.file.read_text().split("\n"):
        if "#ASMSTART" in line or "#ASMEND" in line:
            inline = "#ASMSTART" in line
        m = re.match(r"\s+([a-z]+_\w+)\s*([^;/]*)", line)
        if m:
            op, args = m[1], m[2].strip()
            if inline and op.startswith("buffer_"):
                need = missing_wait(args, before)
                if need:
                    out.append(f"\ts_nop {need - 1}")
                    before.append(("s_nop", "", need))
                    inserted += 1
            elif not inline:
                top = max(top, *registers(args, "a"), -1)
            before = [*before[-WAIT:], (op, args, int(args) + 1 if op == "s_nop" else 1)]
        out.append(line)
    a.file.write_text("\n".join(out))
    print(f"{a.file.name}: {inserted} s_nop inserted, the compiler uses accumulation registers up to a{top}")
    if a.first_agpr is not None and top >= a.first_agpr:
        sys.exit(f"the compiler's code uses a{top}; the inline assembly owns a{a.first_agpr} and up")


if __name__ == "__main__":
    main()
