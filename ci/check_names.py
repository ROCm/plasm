#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Check the names and places of the files a PR adds.

    ci/check_names.py --from-ref REF [--to-ref HEAD]

Looks at every file added since the merge-base with REF (a move is not an add) and at each folder on
its path that the base tree does not have. Exit 1 if one of them breaks a rule. Unit tests:
ci/test_check_names.py.
"""

import argparse
import re
import subprocess
import sys

CODE_EXTS = {".py", ".sh", ".asm", ".inc", ".s", ".c", ".h", ".cpp", ".hpp", ".hip", ".cl", ".mk", ".ld"}
KERNEL_EXTS = {".asm", ".s", ".cpp", ".hip", ".cl"}
NAME_RE = re.compile(r"^[a-z0-9_]+$")
REVISION_RE = re.compile(r"(^|_)(v[0-9]+|new|old|fixed|tmp|backup)(_|$)")
ROOT_MD = {"README.md", "CONTRIBUTING.md", "AGENTS.md"}

LOWERCASE = "names use lowercase letters, digits and _"
REVISION = "no revision or state in a name (_v2, _new, _old, _fixed, _tmp, _backup)"
KERNEL = "a GPU kernel's file name starts with k_"
MARKDOWN = "new Markdown goes only in a README.md, docs/<NAME>.md, or CONTRIBUTING.md and AGENTS.md at the root"


def name_problems(path, name):
    found = []
    if not NAME_RE.match(name):
        found.append((path, LOWERCASE))
    if REVISION_RE.search(name):
        found.append((path, REVISION))
    return found


def md_allowed(parts):
    name = parts[-1]
    return name == "README.md" or (len(parts) == 1 and name in ROOT_MD) or (len(parts) == 2 and parts[0] == "docs")


def problems(added, base_dirs):
    """(path, rule) for each rule that an added file, or a folder it creates, breaks.

    `added` holds repository paths; `base_dirs` holds every folder of the base tree. Paths with a part that
    starts with "." (.github/, dotfiles) follow their own tools' names and are skipped; so are files that
    are neither code nor Markdown, and the folders that only they create.
    """
    found = []
    new_dirs = set()
    for path in added:
        parts = path.split("/")
        if any(p.startswith(".") for p in parts):
            continue
        name = parts[-1]
        stem, dot, ext = name.rpartition(".")
        ext = dot + ext if stem else ""
        stem = stem or name
        if ext == ".md":
            if not md_allowed(parts):
                found.append((path, MARKDOWN))
            continue
        if ext not in CODE_EXTS:
            continue
        for i in range(1, len(parts)):
            folder = "/".join(parts[:i])
            if folder not in base_dirs and folder not in new_dirs:
                new_dirs.add(folder)
                found += name_problems(folder + "/", parts[i - 1])
        found += name_problems(path, stem)
        if ext in KERNEL_EXTS and "kernels" in parts[:-1] and not name.startswith("k_"):
            found.append((path, KERNEL))
    return found


def git(*args):
    return subprocess.run(["git", *args], check=True, capture_output=True, text=True).stdout


def main(argv=None):
    ap = argparse.ArgumentParser(description="Check the names and places of the files a PR adds.")
    ap.add_argument("--from-ref", required=True, help="check files added since the merge-base with this ref")
    ap.add_argument("--to-ref", default="HEAD")
    args = ap.parse_args(argv)
    base = git("merge-base", args.from_ref, args.to_ref).strip()
    added = [p for p in git("diff", "--name-only", "--diff-filter=A", "-M", "-z", base, args.to_ref).split("\0") if p]
    base_files = [p for p in git("ls-tree", "-r", "--name-only", "-z", base).split("\0") if p]
    base_dirs = {"/".join(p.split("/")[:i]) for p in base_files for i in range(1, p.count("/") + 1)}
    found = problems(added, base_dirs)
    for path, rule in found:
        print(f"{path}: {rule}")
    if found:
        print(f"{len(found)} name problem(s) in the files this PR adds")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
