"""KFD smoke test on a gfx1201 GPU: make -C arch/gfx1201/tests/smoke run (256 RDNA4 threads). kfd_smoke
exits with the number of the stage that failed."""

import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent


def test_kfd_smoke():
    r = subprocess.run(["make", "-C", str(HERE), "run"], capture_output=True, text=True, timeout=300, check=False)
    print(r.stdout, r.stderr)
    assert r.returncode == 0 and "SMOKE PASS" in r.stdout
