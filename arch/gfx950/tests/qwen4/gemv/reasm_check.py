#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""reasm_check.py <bin>... - disassemble each gfx950 kernel (skip 256-B desc)
with llvm-objdump, re-assemble the text with llvm-mc -mcpu=gfx950 and compare
the bytes. Catches operand rules the decoder accepts but the assembler
rejects (GFX9 constant bus limit = 1 SGPR/literal per VALU op, VCC counts).
"""

import os
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[5] / "toolchain" / "verify"))
import amdgpu

LLVM = Path(os.environ.get("LLVM", "/opt/rocm/llvm/bin"))


def listing(path: Path):
    code = path.read_bytes()[256:]
    tool = os.environ.get("OBJDUMP", str(LLVM / "llvm-objdump"))
    out = amdgpu.disassemble(code, tool, "gfx950")
    bad = amdgpu.judge_listing(out, len(code), strict=True)
    if not code or bad:
        raise ValueError(f"{path}: invalid or incomplete gfx950 listing {bad[:3]}")
    return code, [text for _, text in amdgpu.parse_listing(out)]


def check(path: Path) -> int:
    code, lines = listing(path)
    with tempfile.TemporaryDirectory() as td:
        obj, binary = Path(td) / "kernel.o", Path(td) / "code"
        subprocess.run(
            [LLVM / "llvm-mc", "-triple=amdgcn-amd-amdhsa", "-mcpu=gfx950", "-filetype=obj", "-o", obj],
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


if __name__ == "__main__":
    if not sys.argv[1:]:
        sys.exit("no gfx950 kernels supplied")
    sys.exit(max(check(Path(p)) for p in sys.argv[1:]))
