# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Build from checked inputs and run Lean's kernel and the independent declaration audit."""

import difflib
import hashlib
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).absolute().parent
CACHE = ROOT / ".lake"
OBJECTS = CACHE / "build/lib/lean"
OPTIONS = ["-DautoImplicit=false", "-DwarningAsError=true"]


def clean_build_directory() -> None:
    if ROOT.is_symlink() or CACHE.is_symlink():
        raise SystemExit("unexpected symlink at formal or formal/.lake")
    if (ROOT.parent / ".git").exists():
        # In a container the mounted checkout can belong to the runner's UID.
        # Trust just this tree for this read, including linked worktrees.
        command = ["git", "-c", f"safe.directory={ROOT.parent}", "ls-files", "--", ".lake"]
        try:
            tracked = subprocess.check_output(command, cwd=ROOT)
        except (OSError, subprocess.CalledProcessError) as error:
            raise SystemExit(f"Cannot check formal/.lake for tracked files with Git. {error}") from error
        if tracked:
            raise SystemExit("tracked files in formal/.lake")
    if CACHE.exists():
        shutil.rmtree(CACHE)


def inputs(folder: Path = ROOT) -> dict[Path, bytes]:
    result = {}
    for path in folder.iterdir():
        if path == CACHE:
            continue
        if path.is_symlink() or not (path.is_file() or path.is_dir()):
            raise SystemExit(f"unexpected formal input {path.relative_to(ROOT)}")
        if path.is_dir():
            result.update(inputs(path))
        else:
            result[path.relative_to(ROOT)] = path.read_bytes()
    return result


def check_signatures() -> None:
    # Report both differences in one run so reviewers can see a change to a
    # statement and the definitions it now uses together.
    changes = []
    for stem, label in (("signatures", "resolved theorem types"), ("definitions", "statement dependencies")):
        records = (CACHE / f"{stem}.jsonl").read_text().splitlines()
        entries = [json.loads(record) for record in records]
        if not entries or len({name for name, _ in entries}) != len(entries):
            raise SystemExit(f"empty or duplicate {stem}")
        actual = [f"{hashlib.sha256(expr.encode()).hexdigest()}  {name}\n" for name, expr in sorted(entries)]
        path = f"{stem}.sha256"
        (CACHE / path).write_text("".join(actual))
        expected = (ROOT / path).read_text().splitlines(keepends=True)
        if actual != expected:
            sys.stderr.writelines(difflib.unified_diff(expected, actual, path, f".lake/{path}"))
            changes.append(f"{label} changed, inspect .lake/{stem}.txt and .lake/{stem}.jsonl")
        else:
            print(f"Matched {len(entries)} {label}")
    if changes:
        raise SystemExit("\n".join(changes))


def verify() -> None:
    clean_build_directory()
    sources = inputs()
    env = os.environ.copy()
    for key in ("LEAN_PATH", "LEAN_SRC_PATH", "LEAN_SYSROOT"):
        env.pop(key, None)
    env.setdefault("LEAN_NUM_THREADS", "4")
    # Otherwise Lake can report a compiler panic as information and exit zero.
    env["LEAN_ABORT_ON_PANIC"] = "1"

    def run(*args: str | Path) -> None:
        print("+", *args, flush=True)
        result = subprocess.run(args, cwd=ROOT, env=env, check=False)
        if result.returncode:
            raise SystemExit(result.returncode)
        if sources != inputs():
            raise SystemExit("formal inputs changed during verification")

    run(sys.executable, "-I", "-B", "check_sources.py")
    prefix = subprocess.check_output(["lean", "--print-prefix"], cwd=ROOT, env=env, text=True).strip()
    tools = Path(prefix) / "bin"
    lean = tools / "lean"
    kernel = tools / "leanchecker"
    # Resolve the tools before Lake builds anything. Never search the project's bin directory.
    run(tools / "lake", "--wfail", "build", "Plasm", "HotSwap", "hs-replay", "plasm-replay")
    # A project build product must never shadow the checker's own imports.
    env["LEAN_PATH"] = os.pathsep.join((str(tools.parent / "lib/lean"), str(OBJECTS)))
    run(kernel, "Plasm", "HotSwap")
    run(lean, *OPTIONS, "--run", "Check.lean", "modules")
    run(lean, *OPTIONS, "-o", OBJECTS / "Audit.olean", "Audit.lean")
    run(kernel, "Audit", "Main", "HsMain")
    run(lean, *OPTIONS, "--run", "Check.lean", "signatures")
    check_signatures()


if __name__ == "__main__":
    verify()
