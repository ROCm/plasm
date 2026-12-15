"""KFD smoke tests on gfx1250 GPUs (make -C arch/gfx1250/tests/smoke): kfd_smoke runs 256 threads on one
GPU, kfd_mgpu_smoke 8x256 across the 8 GPUs of a node. Both exit with the number of the stage that
failed."""

import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent


def run_smoke(binary):
    subprocess.run(["make", "-C", str(HERE), "all"], check=True, timeout=300)
    r = subprocess.run([str(HERE / "build" / binary)], capture_output=True, text=True, timeout=300)
    print(r.stdout, r.stderr)
    return r.returncode == 0 and "SMOKE PASS" in r.stdout


def test_kfd_smoke():
    assert run_smoke("kfd_smoke")


def test_kfd_mgpu_smoke():
    assert run_smoke("kfd_mgpu_smoke")
