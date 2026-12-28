#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Check the host programs and symbol policies used by the assembly build."""

import argparse
import os
import re
import subprocess
import sys


def inspect(tool, *args):
    result = subprocess.run(
        [tool, *args], env={**os.environ, "LC_ALL": "C"}, text=True, capture_output=True, check=False
    )
    if result.returncode or result.stderr or not result.stdout.strip():
        sys.exit(f"{tool} {' '.join(args)} failed ({result.returncode})\n{result.stderr}{result.stdout}")
    return [line.split() for line in result.stdout.splitlines() if line.strip()]


def static_elf(path):
    rows = inspect(os.environ.get("READELF", "readelf"), "-lW", path)
    if any(row[0] in ("INTERP", "DYNAMIC") for row in rows) or not any(row[0] == "LOAD" for row in rows):
        sys.exit(f"{path}: expected a static executable")
    for row in rows:
        if row[0] == "LOAD":
            flags = "".join(row[6:-1])
            if not flags or ("W" in flags and "E" in flags):
                sys.exit(f"{path}: missing permissions or writable executable LOAD segment")
    stacks = [row for row in rows if row[0] == "GNU_STACK"]
    if len(stacks) != 1 or stacks[0][6:-1] != ["RW"]:
        sys.exit(f"{path}: expected a single non-executable RW GNU_STACK, got {stacks}")
    print(f"STATIC_ELF_OK: {path} (RW GNU_STACK)")


def symbols(path):
    # Read the full table. No undefined symbols is valid, an empty or
    # stripped table cannot substantiate the audit.
    table = inspect(os.environ.get("NM", "nm"), "-P", path)
    if any(len(row) < 2 or len(row[1]) != 1 or row[1] == "?" for row in table):
        sys.exit(f"{path}: malformed symbol table")
    return {(row[0], row[1]) for row in table}


def audit(args):
    if args.static:
        for path in args.files:
            static_elf(path)
        return
    files = args.files
    available = set()
    if args.freestanding:
        for path in files[1:]:
            available.update(sym for sym, kind in symbols(path) if kind.isupper() and kind != "U")
        files = files[:1]
    for path in files:
        table = symbols(path)
        imports = {sym for sym, kind in table if kind in ("U", "w", "v")}
        if args.allow:
            bad = {name for name in imports if not re.fullmatch(args.allow, name)}
        elif args.deny:
            bad = {name for name in imports if re.search(args.deny, name, re.IGNORECASE)}
        elif args.text:
            bad = {name for name in args.text.split(",") if (name, "T") not in table}
        else:
            bad = imports - available
        if bad:
            sys.exit(f"{path}: symbol check failed for {sorted(bad)}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--static", action="store_true", help="require a static executable with an RW stack")
    group.add_argument("--allow", help="regular expression for permitted imports")
    group.add_argument("--deny", help="case-insensitive substring expression for forbidden imports")
    group.add_argument("--text", help="comma-separated required global function names")
    group.add_argument("--freestanding", action="store_true", help="resolve all imports of the first object")
    parser.add_argument("files", nargs="+")
    audit(parser.parse_args())
