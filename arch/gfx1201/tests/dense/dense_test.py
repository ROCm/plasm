"""Dense engine kernels on a gfx1201 GPU: make -C arch/gfx1201/engines/dense test (verify_kernels.py
writes the inputs, test_kernels runs the kernels, verify_kernels.py checks the outputs)."""

import subprocess
from pathlib import Path

DENSE = Path(__file__).resolve().parents[2] / "engines" / "dense"


def test_dense_kernels():
    subprocess.run(["make", "-C", str(DENSE), "test"], check=True, timeout=600)
