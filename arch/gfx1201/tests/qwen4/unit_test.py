"""qwen4 kernel unit test on a gfx1201 GPU (arch/gfx1201/engines/qwen4): verify_unit.py --gen writes
build/unit_in.bin, test_unit runs k_moe_q5k, k_moe_q6k, k_moe_iq4xs, k_moe_router and k_delta128 on it,
and verify_unit.py --check compares the outputs with its float64 reference."""

import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
QWEN4 = ROOT / "arch" / "gfx1201" / "engines" / "qwen4"


def run(*cmd):
    subprocess.run([str(c) for c in cmd], check=True, cwd=QWEN4, timeout=600)


def test_qwen4_unit():
    run("make", "all")  # the kernels test_unit loads and build/kfd.o
    nasm = os.environ.get("NASM", "nasm")
    inc = [f"-I{ROOT}/toolchain/isa/", f"-I{ROOT}/arch/gfx1201/runtime/", "-I."]
    warn = ["-Wall", "-Werror", "-w-unknown-warning", "-w-reloc-rel", "-w-reloc-abs"]
    run(nasm, *warn, *inc, "-f", "elf64", "test_unit.asm", "-o", "build/test_unit.o")
    run("ld", "-static", "-nostdlib", "-z", "noexecstack", "-o", "build/test_unit", "build/test_unit.o", "build/kfd.o")
    run(sys.executable, "verify_unit.py", "--gen")
    run("./build/test_unit")
    run(sys.executable, "verify_unit.py", "--check")
