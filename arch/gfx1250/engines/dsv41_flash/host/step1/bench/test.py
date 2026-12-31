# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""CPU tests for plan validation, mode selection and clock stamp readers."""

import argparse
import json
import struct
import subprocess
import sys
import tempfile
from pathlib import Path


def run(*args, code=0, contains=""):
    result = subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=60, text=True, check=False)
    if result.returncode != code or contains not in result.stdout:
        raise RuntimeError(f"{args!r} returned {result.returncode}\n{result.stdout}")
    return result.stdout


def check(root, pair):
    tp8 = "build/c1_run_tp8"
    stamp = "build/c1_stamp_1gpu"
    for runner in (tp8, stamp, "build/session", "build/dry"):
        run(runner, code=64)
    run(tp8, "--run-tp8-pair", code=64)
    run(tp8, "--check-only", "--run", code=64)
    run("build/session", "--dry", "fwd", "0", code=64)
    run("build/dry", "--run", "fwd", "0", code=64)

    # Only the fields inspected by --check-only. These files are never loaded.
    (root / "manifest.json").write_text(json.dumps({"case": "A"}))
    look = struct.pack("<64Q", *([10000000] * 64))
    for i in range(2):
        (root / f"look{i}.bin").write_bytes(look)
    for i in range(8):
        (root / f"k_r{i}.hsaco").write_bytes(struct.pack("<4sB13xH44x", b"\x7fELF", 2, 224))
    obj = root / "k_r0.hsaco"
    plan = root / "plan"
    ctl = f"ctl 40 0 tp8-fp4-psiq {root}/k\n"
    draft = f"+draft 3 0 tp8-fp4-ps {root}/k\n"
    cut = f"test 40 0 tp8-fp4-psiq-cut {root}/k\n"
    plan.write_text(ctl + draft)
    args = (tp8, "--plan", plan, "--case", root)
    run(*args, "--check-only", contains="CHECK_ONLY_OK tp=8 case=A arms=1 draft=1")
    run(*args, "--dry", "--tray", "0", code=64)
    if pair:
        run(*args, "--dry", contains="scenarios=8/8")
    plan.write_text(ctl + cut)
    run(*args, "--check-only", code=2, contains="requires --allow-cuts")
    run(*args, "--check-only", "--allow-cuts", contains="arms=2 draft=0")
    plan.write_text(cut)
    run(*args, "--check-only", "--allow-cuts", code=2, contains="uncut control")
    plan.write_text(
        ctl + draft + ctl.replace("ctl", "other") + draft.replace("+draft", "+short").replace("-ps ", "-ps-cut ")
    )
    run(*args, "--check-only", "--allow-cuts", contains="arms=2 draft=1")
    (root / "k_r7.hsaco").unlink()
    run(*args, "--check-only", "--allow-cuts", code=2, contains="k_r7.hsaco")

    common = (stamp, "--target-ctl", obj, "--target-stamp", obj)
    run(*common, "--check-only", contains="draft=0")
    run(
        *common,
        "--dry",
        "--out",
        root,
        "--rounds",
        "3",
        "--draft-ctl",
        obj,
        "--draft-stamp",
        obj,
        contains="STAMP_1GPU_DRY_OK",
    )
    for reader in ("analyze_stamps", "analyze_l10_stamps"):
        run(sys.executable, "-B", f"stamp/{reader}.py", root / "stamps_1gpu.bin")
    for path in [*Path("cuts").glob("*.py"), *Path("stamp").glob("*.py")]:
        compile(path.read_text(), str(path), "exec")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pair", action="store_true", help="also test local socketpair teardown")
    with tempfile.TemporaryDirectory() as tmp:
        check(Path(tmp), parser.parse_args().pair)
    print("BENCH_TESTS_OK")
