"""QSA kernel tests on a Strix Halo (gfx1151 GPU): every case in cases_*.txt runs its test binary
(build_gpu_tests.sh), then its float64 checker, which must pass on the dump and fail on a planted error.
The Halo is shared: the build and each GPU run hold /tmp/qwen4-gpu.lock. A dispatch timeout (exit 2) is
a GPU hang: the run stops there; report it, never reboot."""

import subprocess
import sys
from pathlib import Path

import pytest

HERE = Path(__file__).resolve().parent
QSA = HERE.parents[1] / "engines" / "qwen4ctx"
BUILD = QSA / "build"


def cases():
    """cases_*.txt, one line each: <test binary> <checker> <case name> <args...>"""
    for f in sorted(HERE.glob("cases_*.txt")):
        for line in f.read_text().splitlines():
            if line.strip() and not line.startswith("#"):
                binary, checker, name, *args = line.split()
                yield pytest.param(binary, checker, args, id=name)


@pytest.fixture(scope="module")
def built(halo):
    subprocess.run(
        [*halo.lock(), "sh", "-c", '"$0" && "$1"', str(QSA / "build_qsa.sh"), str(HERE / "build_gpu_tests.sh")],
        check=True,
    )


@pytest.mark.parametrize(("binary", "checker", "args"), list(cases()))
def test_qsa_kernel(halo, built, binary, checker, args, tmp_path):
    dump = tmp_path / "dump.bin"
    run = [str(BUILD / "test" / binary), str(BUILD), str(dump), *args]
    rc = subprocess.run([*halo.lock(), "timeout", "-k", "5", "120", *run], check=False).returncode
    if rc == 2:
        pytest.exit(f"{binary} {args}: dispatch timeout (GPU hang); stop and report, never reboot", returncode=2)
    assert rc == 0, f"{binary} exited {rc}"
    check = [sys.executable, "-I", str(HERE / checker)]
    subprocess.run([*check, str(dump)], check=True)
    assert subprocess.run([*check, "--plant", str(dump)], capture_output=True, check=False).returncode != 0, (
        "planted failure not caught"
    )
