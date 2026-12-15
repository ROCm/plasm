"""pytest setup for the gfx1151 tests (Strix Halo).

The halo fixture carries the settings the Halo tests share; env vars override them:
  WORK    shim build folder (default arch/gfx1151/shim/build)
  W       prefill test folder (default $WORK/prefill-tests)
  KBIN    Plasm's translated k_*.bin (default $WORK/isa/bin, from make shim)
  MODELS  folder with qwen4-35b-a3b/ for the engine test (default models/), given to the engine as
          PLASM_MODEL_DIR
  LLVM (/opt/rocm/llvm/bin), NASM (nasm), CC (cc, gcc or $LLVM/clang), PF_C (prefill chunk, 512)
The Halo is shared: every build and GPU run holds /tmp/qwen4-gpu.lock (halo.lock()). A dispatch timeout
is a GPU hang: stop and report, never reboot.
"""

import os
import shutil
import subprocess
from pathlib import Path
from types import SimpleNamespace

import pytest

ROOT = Path(__file__).resolve().parents[3]
QWEN4CTX_TESTS = Path(__file__).resolve().parent / "qwen4ctx"


@pytest.fixture(scope="session")
def halo():
    work = Path(os.environ.get("WORK", ROOT / "arch" / "gfx1151" / "shim" / "build"))
    w = Path(os.environ.get("W", work / "prefill-tests"))
    (w / "run").mkdir(parents=True, exist_ok=True)
    llvm = os.environ.get("LLVM", "/opt/rocm/llvm/bin")
    cc = os.environ.get("CC") or shutil.which("cc") or shutil.which("gcc") or f"{llvm}/clang"

    def lock(wait=600):
        """Command prefix: run while holding the Halo's GPU lock, waiting up to `wait` seconds for it."""
        return ["flock", "-w", str(wait), "/tmp/qwen4-gpu.lock"]

    def cbuild(name):
        """$W/<name> from qwen4ctx/<name>.c, or the prebuilt static $W/bin/<name> on a box without C headers."""
        out = w / name
        cmd = [cc, "-O2", "-std=c11", "-o", str(out), str(QWEN4CTX_TESTS / f"{name}.c"), "-lm"]
        if subprocess.run(cmd, capture_output=True, check=False).returncode == 0:
            return out
        prebuilt = w / "bin" / name
        assert prebuilt.exists(), f"no C compiler for {name}.c and no prebuilt {prebuilt}"
        shutil.copy(prebuilt, out)
        return out

    return SimpleNamespace(
        root=ROOT,
        work=work,
        w=w,
        kbin=Path(os.environ.get("KBIN", work / "isa" / "bin")),
        llvm=llvm,
        cc=cc,
        nasm=os.environ.get("NASM", "nasm"),
        models=Path(os.environ.get("MODELS", ROOT / "models")),
        pf_c=os.environ.get("PF_C", "512"),
        lock=lock,
        cbuild=cbuild,
    )
