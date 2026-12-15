"""KFD smoke test on a gfx950 GPU: make -C arch/gfx950/tests/smoke run (a barrier packet, one dispatch,
200 queued dispatches). kfd_smoke exits with the number of the stage that failed."""

import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent


def test_kfd_smoke():
    r = subprocess.run(["make", "-C", str(HERE), "run"], capture_output=True, text=True, timeout=300)
    print(r.stdout, r.stderr)
    assert r.returncode == 0 and "SMOKE PASS" in r.stdout
