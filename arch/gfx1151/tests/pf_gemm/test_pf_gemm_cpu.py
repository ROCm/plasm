"""pf_gemm kernels on the CPU (any x86-64 Linux, no GPU): build_pf.sh (generate, assemble with llvm-mc for
gfx1151, decode check, blobs, register/LDS budget); pf_selftest, whose float64 references must equal
llama.cpp's own dequantize_row_* (needs GGML_DIR: a folder with ggml-quants.c and ggml-common.h of
llama.cpp 3a4d3041); the pf_gpu test program compiles against the shim's kfd.o; and every kernel's
assembly in the CPU emulator (emu_test.py) against float64, in wave order, in reversed wave order (exposes
missing barriers), and with one planted mutation per kernel that must be caught. JOBS (default 7) kernels
run at a time."""

import json
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import pytest

HERE = Path(__file__).resolve().parent
PF = HERE.parents[1] / "engines" / "qwen4ctx" / "pf_gemm"
BUILD = PF / "build"
HOST = HERE.parents[1] / "shim" / "host"


def run(*cmd, **kw):
    subprocess.run([str(c) for c in cmd], check=True, **kw)


@pytest.fixture(scope="module")
def built():
    run("bash", PF / "build_pf.sh", os.environ.get("CMAX", "128,256,512"))
    run("gcc", "-O2", "-shared", "-fPIC", HERE / "pf_ref.c", "-lm", "-o", BUILD / "libpfref.so")
    return BUILD


def test_selftest(built):
    ggml = os.environ.get("GGML_DIR")
    if not ggml:
        pytest.fail("set GGML_DIR to a folder with llama.cpp's ggml-quants.c and ggml-common.h")
    run(sys.executable, "-I", HERE / "ggml_xcheck_gen.py", Path(ggml) / "ggml-quants.c", built / "ggml_xcheck.c")
    run(
        "gcc",
        "-O2",
        "-std=gnu11",
        "-w",
        f"-I{ggml}",
        "-I",
        HERE,
        HERE / "pf_selftest.c",
        HERE / "pf_ref.c",
        built / "ggml_xcheck.c",
        "-lm",
        "-o",
        built / "pf_selftest",
    )
    run(built / "pf_selftest")


def test_pf_gpu_compiles(built):
    nasm = os.environ.get("NASM", "nasm")
    run(nasm, "-w-reloc-rel", "-w-reloc-abs", "-f", "elf64", f"-I{HOST}/", HOST / "kfd.asm", "-o", built / "kfd.o")
    run(
        "gcc",
        "-O2",
        "-Wall",
        "-no-pie",
        "-I",
        built / "src",
        "-I",
        HERE,
        HERE / "pf_gpu.c",
        HERE / "pf_ref.c",
        built / "kfd.o",
        "-lm",
        "-o",
        built / "pf_gpu",
    )


@pytest.mark.parametrize("flags", [[], ["--rev"], ["--plant", "--quick"]], ids=["forward", "reversed", "planted"])
def test_emulator(built, flags):
    names = sorted(json.loads((built / "src" / "pf_manifest.json").read_text()))
    so = built / "libpfref.so"

    def one(name):
        cmd = [sys.executable, "-I", str(HERE / "emu_test.py"), str(built), str(so), name, *flags]
        r = subprocess.run(cmd, capture_output=True, text=True, check=False)
        return name, r.returncode, r.stdout + r.stderr

    with ThreadPoolExecutor(int(os.environ.get("JOBS", "7"))) as pool:
        results = list(pool.map(one, names))
    bad = [(name, out) for name, rc, out in results if rc]
    for _, out in bad:
        print(out)
    assert not bad, [name for name, _ in bad]
