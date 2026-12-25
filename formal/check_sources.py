# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Check the model sources before importing any project syntax into Lean."""

import hashlib
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent
HEADER = """-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

"""

# Check the dependency-free package and executable roots before invoking
# Lake. Changes to the build configuration need a joint review with this file.
BUILD_FILES = {
    "lakefile.toml": "7a55ef6b5d9a0387128aaf6b7b6b49e9e3b62e27c0eedbb555f30226407380b5",
    "lake-manifest.json": "82bc90a29a152d586123184a74a6d4b113f838c41a2c3a9fee6fd25afb1e957b",
}


MODULE = re.compile(r"(?:Plasm|hotswap/HotSwap)(?:/[A-Za-z][A-Za-z0-9_]*)*\.lean")


def check() -> None:
    if (ROOT / "lean-toolchain").read_bytes() != b"leanprover/lean4:v4.35.0\n":
        raise SystemExit("unexpected Lean toolchain")
    for path, digest in BUILD_FILES.items():
        if hashlib.sha256((ROOT / path).read_bytes()).hexdigest() != digest:
            raise SystemExit(f"unexpected build configuration {path}")
    entries = {"Main.lean": "Plasm", "hotswap/HsMain.lean": "HotSwap"}
    for path, library in entries.items():
        expected = f"{HEADER}import {library}\n\ndef main := Plasm.Trace.main {library}.Replay.replay\n"
        if (ROOT / path).read_bytes() != expected.encode():
            raise SystemExit(f"unexpected replay entry point {path}")

    modules = []
    support = {
        *BUILD_FILES,
        "lean-toolchain",
        "check_sources.py",
        "verify.py",
        "SourcePolicy.lean",
        "Check.lean",
        "signatures.sha256",
        "definitions.sha256",
    }
    for path in sorted(ROOT.rglob("*")):
        relative = path.relative_to(ROOT)
        if relative.parts[0] == ".lake":
            continue
        name = relative.as_posix()
        if path.is_symlink():
            raise SystemExit(f"unexpected symlink {name}")
        if path.is_dir() or name in support:
            continue
        if not (MODULE.fullmatch(name) or name in entries or name == "Audit.lean"):
            raise SystemExit(f"unexpected formal input {name}")
        modules.append(name)
    result = subprocess.run(
        ["lean", "-DautoImplicit=false", "-DwarningAsError=true", "--run", "SourcePolicy.lean", *modules],
        cwd=ROOT,
        check=False,
    )
    if result.returncode:
        raise SystemExit(result.returncode)


if __name__ == "__main__":
    check()
