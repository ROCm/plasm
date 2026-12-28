# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Exercise Plasm queue writers on Mirage devices with RocJitsu wait checking."""

import ctypes as ct
import os
import re
import struct
import subprocess
import sys
import sysconfig
import tempfile
import time
from pathlib import Path

import numpy as np
from harness import REPO_ROOT, RocjitsuKFD, assemble_nasm, in_mirage_session, run_under_mirage

HERE = Path(__file__).resolve().parent
PM4 = ("gfx1030", "gfx1100", "gfx1151", "gfx1201", "gfx1250")
AQL = ("gfx90a", "gfx942", "gfx950", "gfx1250")


def execute(arch, queue, binary):
    if not in_mirage_session():
        raise RuntimeError("the assembly driver requires an in-process Mirage session")
    lib = ct.CDLL(None)
    lib.bind_queue.argtypes = [ct.c_uint64] * 4
    lib.bind_queue.restype = None
    multi = arch == "gfx1250" and queue == "aql"

    class Device(RocjitsuKFD):
        PM4 = queue == "pm4"
        RING_SIZE = lib.ring_size()
        RING_PKTS = RING_SIZE // 64
        RING_MASK = RING_PKTS - 1

    grid = 256 if Device.PM4 or multi else 512
    write, read = (0, 64) if Device.PM4 else (56, 128)
    with Device(expected_arch=arch) as kfd:
        ptrs, signal = kfd._buf_ptrs.va, kfd._buf_sig.va
        lib.bind_queue(kfd._buf_ring.va, ptrs, signal, kfd._doorbell_ptr)
        code = kfd.load_kernel(binary)
        out = kfd.alloc(grid * 4)
        last = 0
        for i in range(3):
            kfd._buf_kernarg.write_bytes(struct.pack("<QI", out.va, 42 + i))
            args = (ct.c_uint64(code.va), ct.c_uint64(kfd._buf_kernarg.va), grid, 256, 0)
            if multi:
                lib.kfd_mgpu_enqueue(0, *args)
                status = lib.kfd_mgpu_sync_all()
            else:
                status = lib.kfd_dispatch(*args)
            if status:
                raise RuntimeError(f"{arch} {queue} completion status {status}")
            written = ct.c_uint64.from_address(ptrs + write).value
            if written <= last or (not Device.PM4 and written != 2 * (i + 1)):
                raise RuntimeError(f"unexpected producer position {written} after {last}")
            last = written
            end = time.monotonic() + 5
            while ct.c_uint64.from_address(ptrs + read).value != written:
                if time.monotonic() >= end:
                    raise RuntimeError("consumer failed to converge")
                time.sleep(0.001)
            observed = ct.c_uint64.from_address(signal + (0 if Device.PM4 else 8)).value
            if observed != (i + 1 if Device.PM4 else 0):
                raise RuntimeError(f"unexpected completion value {observed}")
            np.testing.assert_array_equal(out.read_array(np.uint32, grid), np.arange(grid) * 3 + 42 + i)
            print(arch, queue, "lanes", grid, "positions", written, "completion", observed)
    print("PASS assembly", arch, queue, flush=True)


def build_smoke(arch, folder):
    root = REPO_ROOT / "arch" / arch
    dest = folder / "smoke.bin"
    source = root / "tests/p1/k_smoke.s"
    if arch == "gfx1100":
        script = root / "translate/build_kernels.sh"
        subprocess.run(["bash", script, "--native", "k_smoke", source, folder / "native", dest], check=True)
    elif arch == "gfx1151":
        llvm = Path(os.environ.get("LLVM", "/opt/rocm/llvm/bin"))
        obj, shared = folder / "smoke.o", folder / "smoke.so"
        subprocess.run(
            [llvm / "llvm-mc", "-triple=amdgcn-amd-amdhsa", "-mcpu=gfx1151", "-filetype=obj", source, "-o", obj],
            check=True,
        )
        subprocess.run([llvm / "ld.lld", "-shared", obj, "-o", shared], check=True)
        subprocess.run([sys.executable, "-I", root / "tools/mkblob.py", shared, "k_smoke", dest], check=True)
    else:
        assemble_nasm(root / "tests/smoke/k_smoke.asm", dest)
    return dest


def check_queue(arch, queue, folder):
    runtime = REPO_ROOT / "arch" / arch / "runtime"
    flags = ["-Wall", "-Werror", "-w-reloc-rel", "-w-reloc-abs", "-w-unknown-warning"]
    if queue == "pm4":
        # Use the runtime's startup packet block. Register initial values
        # are required even when the first call does not change the block.
        source = (runtime / "kfd.asm").read_text()
        [setup] = re.findall(r"^    ; 12\. Emit invariant.*?^    sfence$", source, re.DOTALL | re.MULTILINE)
        if len(setup.splitlines()) >= 64 or setup.count("[wptr_val]") != 1:
            raise ValueError("review the PM4 startup packet block")
        (folder / "setup.inc").write_text(setup + "\n")
        flags.append("-DPM4")
    elif arch == "gfx1250":
        flags.append("-DMULTI")
    flags += [f"-I{runtime}/", f"-I{REPO_ROOT}/tools/prof/"]
    obj, driver = folder / "queue.o", folder / "driver"
    subprocess.run(["nasm", *flags, "-f", "elf64", HERE / "queue.asm", "-o", obj], cwd=folder, check=True)
    version = sysconfig.get_config_var("LDVERSION")
    subprocess.run(
        ["cc", "-no-pie", "-rdynamic", "-Wl,-z,noexecstack", obj, f"-lpython{version}", "-o", driver], check=True
    )
    binary = build_smoke(arch, folder)
    command = [str(driver), "-B", str(Path(__file__).resolve()), arch, queue]
    result = run_under_mirage(arch, [*command, str(binary)], wait_checking="all", timeout=90)
    if f"PASS assembly {arch} {queue}".encode() not in result.stdout:
        raise RuntimeError("missing assembly result")
    if queue == "aql" and arch in ("gfx950", "gfx1250"):
        # The broken variant can still produce correct numbers. Require the
        # checker to report a wait violation on the exact same submissions.
        original = REPO_ROOT / f"arch/{arch}/tests/smoke/k_smoke.asm"
        text, count = re.subn(
            r"^ +(?:C4_S_WAITCNT_LGKMCNT|R4_S_WAIT_KMCNT) +0\b.*$", "", original.read_text(), flags=re.MULTILINE
        )
        if count != 1:
            raise ValueError("expected one scalar wait")
        fault = folder / "missing_wait.asm"
        fault.write_text(text)
        bad = assemble_nasm(fault, folder / "fault.bin", include_dirs=[original.parent])
        result = run_under_mirage(arch, [*command, str(bad)], wait_checking="all", timeout=90, check=False)
        if result.returncode != 1 or b"memory-wait:" not in result.stdout or b"PASS assembly" not in result.stdout:
            raise RuntimeError("wait fault did not trigger the diagnostic gate")
        print("Detected missing scalar wait", arch, result.stdout.count(b"memory-wait:"))


def check_numerics(arch, folder):
    env = {"PYTHONPATH": str(REPO_ROOT), "PLASM_TARGET_ARCH": arch, "PYTEST_DISABLE_PLUGIN_AUTOLOAD": "1"}
    cmd = [sys.executable, "-B", "-m", "pytest", "-q", "-s", "-p", "no:cacheprovider"]
    name = arch.removesuffix("-strict")
    result = run_under_mirage(
        arch, [*cmd, str(HERE / f"test_{name}_kernels.py")], env=env, wait_checking="all", timeout=180
    )
    expected = b"5" if arch == "gfx950" else b"2"
    if not re.search(rb"^" + expected + rb" passed in ", result.stdout, re.MULTILINE):
        raise RuntimeError(f"missing {arch} numerical or smoke result")
    if arch != name:
        return
    engine = REPO_ROOT / f"arch/{arch}/engines/kimi_k3"
    subprocess.run(["make", "-C", engine, f"BUILD={folder}", "kernels"], check=True)
    env.update(K3_TEST_ARCH=arch, K3_TEST_BIN_DIR=str(folder))
    result = run_under_mirage(
        arch, [*cmd, str(HERE.parent / "kimi_k3/test_kimi_k3_rocjitsu.py")], env=env, wait_checking="all", timeout=240
    )
    expected = b"11 passed, 1 skipped in " if arch == "gfx950" else b"12 passed in "
    if b"\n" + expected not in result.stdout:
        raise RuntimeError("missing Kimi K3 results")


def main():
    if len(sys.argv) > 1:
        execute(*sys.argv[1:])
        return
    for queue, arches in (("pm4", PM4), ("aql", AQL)):
        for arch in arches:
            with tempfile.TemporaryDirectory() as tmp:
                check_queue(arch, queue, Path(tmp))
    for arch in ("gfx950", "gfx1250", "gfx1250-strict"):
        with tempfile.TemporaryDirectory() as tmp:
            check_numerics(arch, Path(tmp))


if __name__ == "__main__":
    main()
