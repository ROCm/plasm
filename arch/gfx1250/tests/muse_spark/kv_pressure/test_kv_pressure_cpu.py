"""HTTP regression on a CPU-only build with synthetic token predictions."""
from pathlib import Path
import subprocess


def test_tp4_kv_pressure():
    here = Path(__file__).resolve().parent
    subprocess.run(["bash", "cpu.sh"], cwd=here, timeout=90, check=True)
