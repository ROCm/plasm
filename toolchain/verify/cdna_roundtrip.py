# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Round-trip the CDNA DFlash kernels and check the dot accumulator spacing."""

import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import amdgpu

LLVM = Path(os.environ.get("LLVM", os.environ.get("LLVM_BIN", "/opt/rocm/llvm/bin")))


def listing(path: Path, arch: str):
    code = path.read_bytes()[256:]
    tool = os.environ.get("OBJDUMP", str(LLVM / "llvm-objdump"))
    out = amdgpu.disassemble(code, tool, arch)
    bad = amdgpu.judge_listing(out, len(code), strict=True)
    if not code or bad:
        raise ValueError(f"{path}: invalid or incomplete {arch} listing {bad[:3]}")
    return code, [text for _, text in amdgpu.parse_listing(out)]


def check(path: Path, arch: str) -> int:
    code, lines = listing(path, arch)
    with tempfile.TemporaryDirectory() as td:
        obj, binary = Path(td) / "kernel.o", Path(td) / "code"
        subprocess.run(
            [LLVM / "llvm-mc", "-triple=amdgcn-amd-amdhsa", f"-mcpu={arch}", "-filetype=obj", "-o", obj],
            input=".text\n" + "\n".join(lines) + "\n",
            text=True,
            check=True,
        )
        subprocess.run([LLVM / "llvm-objcopy", "--dump-section", f".text={binary}", obj], check=True)
        assembled = binary.read_bytes()
    if code != assembled:
        offset = next((i for i, (a, b) in enumerate(zip(code, assembled)) if a != b), min(len(code), len(assembled)))
        print(f"{path}: mismatch at byte {offset}, original {len(code)} bytes, assembled {len(assembled)}")
        return 1
    print(f"{path}: reassembled {len(lines)} instructions, {len(code)} bytes match")
    return 0


def reassemble(arch: str):
    if not sys.argv[1:]:
        sys.exit(f"no {arch} kernels supplied")
    sys.exit(max(check(Path(p), arch) for p in sys.argv[1:]))


def check_dots(arch: str):
    """Require three wait states before reading a dot result outside an accumulator chain."""
    if not sys.argv[1:]:
        sys.exit(f"no {arch} kernels supplied")
    bad = 0
    for arg in sys.argv[1:]:
        p = Path(arg)
        _, ins = listing(p, arch)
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
