"""Check the tie vectors and simulate original and canonical lane masks on CPU."""
from pathlib import Path
import subprocess


def test_router_mask(tmp_path):
    src = Path(__file__).resolve().with_name("reference.c")
    binary = tmp_path / "router_reference"
    subprocess.run(["cc", "-std=c11", "-O2", "-Wall", "-Wextra", "-Werror",
                    src, "-lm", "-o", binary], check=True)
    subprocess.run([binary], check=True)
