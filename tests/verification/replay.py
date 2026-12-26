# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Run model predictions separately from the code under test."""

import os
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BIN = ROOT / "formal" / ".lake" / "build" / "bin"
NASM = os.environ.get("NASM", "nasm")
LLVM = Path(os.environ.get("LLVM", "/opt/rocm/llvm/bin"))
PLASM = BIN / "plasm-replay"
HS = BIN / "hs-replay"


def fields(*items) -> str:
    return " ".join(map(str, items))


def predict(program: Path, queries: list[str]) -> list[str]:
    if not queries:
        raise ValueError("empty replay suite")
    lines = "".join(f"v1 {query}\n" for query in queries)
    run = subprocess.run([program], input=lines, text=True, capture_output=True, timeout=60, check=False)
    predictions = run.stdout.splitlines()
    if run.returncode or len(predictions) != len(queries):
        index = min(len(predictions), len(queries) - 1)
        raise AssertionError(
            f"{program.name} returned {run.returncode}, got {len(predictions)}/{len(queries)} replies\n"
            f"v1 {queries[index]}\n{run.stderr}"
        )
    return predictions


def compare(program: Path, cases: list[tuple[str, str]]) -> None:
    """Each pair is (input history, independently observed or expected outputs)."""
    predictions = predict(program, [query for query, _ in cases])
    for (query, expected), actual in zip(cases, predictions, strict=True):
        if actual == expected:
            continue
        lhs, rhs = actual.split(" | "), expected.split(" | ")
        first = next(i for i in range(max(len(lhs), len(rhs))) if lhs[i : i + 1] != rhs[i : i + 1])
        # Prefix and decision consume multiple records for a single reply.
        prefix = (
            query
            if query.startswith(("prefix ", "decision ", "scheduled-batch "))
            else " | ".join(query.split(" | ")[: first + 2])
        )
        raise AssertionError(
            f"event {first + 1} model {lhs[first : first + 1]} vs reference {rhs[first : first + 1]}\n"
            f"printf '%s\\n' 'v1 {prefix}' | formal/.lake/build/bin/{program.name}"
        )


def assemble(folder: Path, source: Path, *, includes=(), defines=(), flat=False) -> Path:
    out = folder / (source.stem + (".bin" if flat else ".o"))
    flags = [f"-I{ROOT / inc}/" for inc in includes] + [f"-D{name}" for name in defines]
    subprocess.run(
        [
            NASM,
            "-Wall",
            "-Werror",
            "-w-reloc-rel",
            "-w-reloc-abs",
            "-w-unknown-warning",
            *flags,
            "-f",
            "bin" if flat else "elf64",
            ROOT / source,
            "-o",
            out,
        ],
        cwd=folder,
        check=True,
        timeout=30,
    )
    return out


def link(folder: Path, name: str, objects: list[Path]) -> Path:
    out = folder / (name + ".so")
    subprocess.run(["ld", "-shared", "-Bsymbolic", "-z", "noexecstack", "-o", out, *objects], check=True, timeout=30)
    return out
