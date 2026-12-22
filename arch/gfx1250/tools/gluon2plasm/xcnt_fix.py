# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Find and fix gfx1250 xcnt WAR hazards the compiler leaves after async-to-LDS loads.

Triton 3.8 and 3.9 (AMD LLVM 24) emit global_load_async_to_lds followed by a VALU write to its address
VGPRs with no s_wait_xcnt between them. On MI455X that hung every Ergo MoE up kernel on its last K
iteration (found 2026-12-17 by bisecting with early exits); an s_wait_xcnt 0 after the load fixes it.

Reads plasm macro asm (objdump text in each line's trailing comment). From each global_load_async_to_lds
it scans forward in program order (through labels and branches, up to LIMIT instructions); a write to
an address VGPR before s_wait_xcnt (or an s_wait_loadcnt/asynccnt 0) is reported, and --fix inserts
G1250_S_WAIT_XCNT 0x0 after the load. regen.sh runs it with --fix after the import.

usage: xcnt_fix.py [--fix] kernel.asm...
"""

import re
import sys
from pathlib import Path

LIMIT = 40
RX_LOAD = re.compile(r";\s*[0-9a-f]+:\s*global_load_async_to_lds_\w+\s+v(\d+),\s*(v\[(\d+):(\d+)\]|v(\d+))")
RX_TXT = re.compile(r";\s*[0-9a-f]+:\s*(\S+)\s*(.*)$")


def dst_regs(op, args):
    if op.startswith(("s_", "global_store", "buffer_store", "ds_store", "tensor_", "global_load_async")):
        return set()
    m = re.match(r"v\[(\d+):(\d+)\]|v(\d+)", args)
    if not m:
        return set()
    if m.group(3):
        return {int(m.group(3))}
    return set(range(int(m.group(1)), int(m.group(2)) + 1))


def check(path, fix):
    lines = Path(path).read_text().split("\n")
    hits = []
    for i, l in enumerate(lines):
        m = RX_LOAD.search(l)
        if not m:
            continue
        addr = set(range(int(m.group(3)), int(m.group(4)) + 1)) if m.group(3) else {int(m.group(5))}
        n = 0
        for j in range(i + 1, len(lines)):
            if "G1250_S_WAIT_XCNT" in lines[j]:
                break
            t = RX_TXT.search(lines[j])
            if not t:
                continue
            op, args = t.group(1), t.group(2)
            if op == "s_wait_xcnt" or (op in ("s_wait_loadcnt", "s_wait_asynccnt") and args.startswith("0x0")):
                break
            if "s_set_vgpr_msb" in op:  # bank switch: register numbers not comparable across it
                break
            if dst_regs(op, args) & addr:
                hits.append((i, j))
                break
            n += 1
            if n >= LIMIT:
                break
    for i, j in hits:
        print(f"{path}:{i + 1}: async load address overwritten at line {j + 1}: {lines[j].split(';')[-1].strip()}")
    if fix and hits:
        for i, _ in sorted(hits, reverse=True):
            lines.insert(
                i + 1,
                "    G1250_S_WAIT_XCNT 0x0                                                      ; plasm: xcnt WAR fix",
            )
        Path(path).write_text("\n".join(lines))
    return len(hits)


if __name__ == "__main__":
    fix = "--fix" in sys.argv
    files = [a for a in sys.argv[1:] if a != "--fix"]
    total = sum(check(f, fix) for f in files)
    print(f"{total} hazard(s) in {len(files)} file(s)")
