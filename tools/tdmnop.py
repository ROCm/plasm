#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""tdmnop.py [-q] [--json] [-D NAME=VALUE] FILE...

Check that every gfx1250 tensor instruction (tensor_load_to_lds / tensor_store_from_lds)
is immediately followed by v_nop (0x7e000000), required by LLVM subtarget feature
tdm-context-save-hazard (GCNHazardRecognizer::fixTDMContextSaveHazard).

FILE may be:
  - an ELF object (.hsaco, .co, .o, .so)
  - a raw binary image (.bin)
  - an assembly source: llvm-mc (.s, .S) or NASM (.asm, .inc)

Sources are assembled first (llvm-mc -mcpu=gfx1250 or nasm -f bin/-f elf64) and the
assembled bytes are scanned so macros, comments, labels, and stale listing comments
cannot hide a missing v_nop. Only fragments that cannot assemble standalone fall back
to a statement-level text scan.

Exit codes:
  0  all tensor instructions are immediately followed by v_nop
  1  at least one tensor instruction lacks an immediate v_nop
  2  usage or I/O error
"""

import json
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

LLVM = Path(os.environ.get("LLVM_BIN", "/opt/rocm/llvm/bin"))
VNOP = bytes.fromhex("0000007e")
# The unused third operand is 0x00 or 0x7C, depending on the assembler.
PAT = re.compile(rb"\x01[\x00\x40]\x71\xd0.{3}[\x00\x7c].{4}", re.DOTALL)
MC = ["-triple=amdgcn-amd-amdhsa", "-mcpu=gfx1250"]
TENS_RE = re.compile(r"(?i)\btensor_(load_to_lds|store_from_lds)|\bG1250_TENSOR_(LOAD|STORE)\w*|\b0x?d071[04]001\b")
NOPS_RE = re.compile(r"(?i)^\s*(v_nop\b|G1250_V_NOP\b|dd\s+0x7e000000\s*$|\.long\s+0x7e000000\s*$)")


def find_nasm():
    return os.environ.get("NASM") or shutil.which("nasm") or "nasm"


def run(cmd, **kw):
    return subprocess.run([str(c) for c in cmd], capture_output=True, check=False, **kw)


def decode_insn(b):
    if len(b) < 4:
        return "(end of code)"
    txt = " ".join(f"0x{x:02x}" for x in b[:12])
    for n in (len(b[:12]), 8, 4):
        p = run([LLVM / "llvm-mc", "--disassemble", *MC], input=(" ".join(txt.split()[:n]) + "\n").encode())
        ins = [
            l.strip()
            for l in p.stdout.decode(errors="replace").splitlines()
            if l.strip() and not l.strip().startswith(".")
        ]
        if ins:
            return re.sub(r"\s+", " ", ins[0])
    return f"0x{struct.unpack('<I', b[:4])[0]:08x}"


def scan_bytes(data, decode_details=True):
    """[(offset, ok, text, next_text)] for every tensor instruction in data."""
    out = []
    for m in PAT.finditer(data):
        o = m.start()
        nxt = data[o + 12 : o + 16]
        ok = nxt == VNOP
        if decode_details:
            t = decode_insn(data[o : o + 12])
            nt = "v_nop" if ok else decode_insn(data[o + 12 : o + 24])
        else:
            t = "tensor_op"
            nt = "v_nop" if ok else (f"0x{struct.unpack('<I', nxt)[0]:08x}" if len(nxt) == 4 else "(end of code)")
        out.append((o, ok, t, nt))
    return out


def objdump_count(path):
    p = run([LLVM / "llvm-objdump", "-d", "--mcpu=gfx1250", "--no-show-raw-insn", path])
    if p.returncode:
        return None
    ins = [
        l.split()[0] for l in p.stdout.decode(errors="replace").splitlines() if l.startswith(("\t", "  ")) and l.split()
    ]
    idx = [i for i, x in enumerate(ins) if x.startswith(("tensor_load_to_lds", "tensor_store_from_lds"))]
    return len(idx), sum(1 for i in idx if i + 1 >= len(ins) or ins[i + 1] != "v_nop")


def is_amdgpu_elf(d):
    return d[:4] == b"\x7fELF" and len(d) > 20 and struct.unpack("<H", d[18:20])[0] == 224


def include_roots(path):
    inc = []
    p = path.resolve().parent
    top = None
    for q in [p, *p.parents]:
        inc += [q, q / "kernels"]  # sources outside an engine's kernels directory include from it
        if (q / "toolchain" / "isa").is_dir():
            top = q
            break
    if top:
        inc += [top / "toolchain" / "isa", top / "tools" / "prof", top / "serving"]
        arch = [x for x in path.resolve().parts if x.startswith("gfx")]
        if arch:
            a = top / "arch" / arch[0]
            inc += [a / "runtime", a / "kernels", a]
    return [x for x in inc if x.is_dir()]


def assemble(path, tmp, defs=(), pre_includes=()):
    suf = path.suffix.lower()
    txt = path.read_text(errors="replace")
    nasmish = suf in (".asm", ".inc", ".mac", ".nasm") or re.search(
        r"^\s*(%include|%macro|bits\s+64|dd\s+0x|db\s+0x)", txt, re.MULTILINE
    )
    err = []
    if not nasmish or suf == ".s":
        o = tmp / "a.o"
        # Older assemblers do not know instprefsize(). The line sets a descriptor field only, the code stays the same.
        src = re.sub(r"^\s*\.amdhsa_inst_pref_size\s.*$", "", txt, flags=re.MULTILINE)
        p = run(
            [LLVM / "llvm-mc", *MC, "-filetype=obj", *[f"--defsym={d}" for d in defs], "-I", path.parent, "-", "-o", o],
            input=src.encode(),
        )
        if p.returncode == 0:
            return o.read_bytes(), "llvm-mc"
        err = p.stderr.decode(errors="replace").strip().splitlines()[0:1]
    if nasmish:
        nasm = find_nasm()
        inc = [f"-I{d}/" for d in include_roots(path)]
        dflags = [f"-D{d}" for d in defs]
        pflags = []
        for pi in pre_includes:
            pflags += ["-p", str(Path(pi).resolve())]
        for fmt in ("bin", "elf64"):
            o = tmp / ("n." + fmt)
            p = run([nasm, "-f", fmt, *dflags, *inc, *pflags, "-o", o, path], cwd=path.parent)
            if p.returncode == 0 and o.exists():
                return o.read_bytes(), "nasm -f " + fmt
            err = p.stderr.decode(errors="replace").strip().splitlines()[0:1]
    return None, "not assembled: " + (err[0][-110:] if err else "?")


def text_scan(path):
    st = []
    for n, line in enumerate(path.read_text(errors="replace").splitlines(), 1):
        s = re.sub(r"/\*.*?\*/", "", line)
        s = re.split(r";|//|(?<!\S)#(?!\w)", s)[0].strip()
        s = re.sub(r"^[.\w$@]+:\s*", "", s)
        if not s or re.match(
            r"(?i)^(%(define|assign|undef|include|if\w*|else|endif|macro|endmacro|rep|endrep|push|pop)|"
            r"\.(text|p2align|align|globl|global|type|size|section|set|amdgcn_target|amdhsa_\w+|end_amdhsa_\w+)|"
            r"align\b|section\b|global\b|bits\b)",
            s,
        ):
            continue
        st.append((n, s))
    out = []
    for i, (n, s) in enumerate(st):
        if TENS_RE.search(s) and not re.match(r"(?i)^%?macro\b", s):
            nxt = st[i + 1][1] if i + 1 < len(st) else "(end of file)"
            out.append((n, bool(NOPS_RE.match(nxt)), s[:60], nxt[:60]))
    return out


def check_file(path, defs=(), pre_includes=(), decode_details=True):
    shown, p = str(path), Path(path).resolve()
    d = p.read_bytes()
    note = ""
    is_text = b"\0" not in d[:4096] and d[:4] != b"\x7fELF"
    if is_text:
        with tempfile.TemporaryDirectory() as t:
            img, method = assemble(p, Path(t), defs=defs, pre_includes=pre_includes)
        if img is None:
            return dict(file=shown, method="text", note=method, unit="line", hits=text_scan(p))  # noqa: C408
        hits = scan_bytes(img, decode_details=decode_details)
    else:
        img, method = d, "object" if d[:4] == b"\x7fELF" else "raw"
        hits = scan_bytes(img, decode_details=decode_details)
        if is_amdgpu_elf(d):
            c = objdump_count(p)
            if c is not None and c != (len(hits), sum(not h[1] for h in hits)):
                note = f"objdump disagrees: bad {c[1]} / total {c[0]}"
    return dict(file=shown, method=method, note=note, unit="offset", hits=hits)  # noqa: C408


def main(argv):
    argv = list(argv)
    defs = []
    pre_includes = []
    while "-D" in argv:
        k = argv.index("-D")
        defs.append(argv[k + 1])
        del argv[k : k + 2]
    while "-p" in argv:
        k = argv.index("-p")
        pre_includes.append(argv[k + 1])
        del argv[k : k + 2]
    quiet = "-q" in argv
    js = "--json" in argv
    files = [a for a in argv if not a.startswith("-")]
    if not files:
        print(__doc__)
        return 2
    rc = 0
    tb = tt = 0
    res = []
    for f in files:
        try:
            r = check_file(f, defs=defs, pre_includes=pre_includes, decode_details=not quiet)
        except OSError as e:
            print("ERROR", f, e)
            rc = 2
            continue
        bad = [h for h in r["hits"] if not h[1]]
        r["bad"], r["total"] = len(bad), len(r["hits"])
        tb += r["bad"]
        tt += r["total"]
        res.append(r)
        if js:
            continue
        note = f"   [{r['note']}]" if r["note"] else ""
        print(f"{r['bad']:4d} / {r['total']:<4d} {r['method']:<14} {r['file']}{note}")
        if not quiet:
            for h in bad:
                loc = f"      line {h[0]}" if r["unit"] == "line" else f"      +0x{h[0]:06x}"
                print(loc, h[2], " -> next:", h[3])
    if js:
        print(json.dumps([{k: v for k, v in r.items() if k != "hits"} for r in res], indent=1))
    else:
        print(f"TOTAL bad {tb} / {tt} tensor instructions in {len(res)} files")
    return 1 if tb else rc


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
