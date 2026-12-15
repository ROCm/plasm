"""pf_gemm kernels on a Strix Halo (gfx1151 GPU): build_pf.sh, then pf_gpu runs every kernel against float64,
with planted failures that must be caught. Settings in arch/gfx1151/tests/conftest.py."""

import os
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
PF = HERE.parents[1] / "engines" / "qwen4ctx" / "pf_gemm"


def run(*cmd, **kw):
    subprocess.run([str(c) for c in cmd], check=True, **kw)


def test_pf_gemm_gpu(halo):
    b = PF / "build"
    run("bash", PF / "build_pf.sh", env={**os.environ, "LLVM": halo.llvm})
    host = halo.root / "arch" / "gfx1151" / "shim" / "host"
    run(halo.nasm, "-w-reloc-rel", "-w-reloc-abs", "-f", "elf64", f"-I{host}/", host / "kfd.asm", "-o", b / "kfd.o")
    run(
        halo.cc,
        "-O2",
        "-no-pie",
        "-I",
        b / "src",
        "-I",
        HERE,
        HERE / "pf_gpu.c",
        HERE / "pf_ref.c",
        b / "kfd.o",
        "-lm",
        "-o",
        b / "pf_gpu",
    )
    run(*halo.lock(), "timeout", "-k", "10", "900", b / "pf_gpu", b / "bin", "--plant")
