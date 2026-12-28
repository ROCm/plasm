#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""co2plasm: turn one kernel of a gfx1250 code object that WE compiled into
Plasm NASM source and a Plasm kernel blob.

Python 3 standard library only, plus llvm-objdump for the mnemonic comments.

Plasm blob layout (same as `nasm -f bin` of a hand-written Plasm kernel):
  +0     64-byte AMDHSA kernel descriptor (compiler's, with
         kernel_code_entry_byte_offset patched to 256)
  +64    zero pad to 256
  +256   kernel code (the FUNC symbol's bytes)

The generated .asm reproduces the blob byte for byte: `db` for the
descriptor, `dd`/`db` for code, one comment per instruction with the
llvm-objdump text. The code is copied whole (gfx1250 branches are
PC-relative), with one change: a v_nop is put directly behind every tensor
instruction that lacks it (tdm_vnop.py: the compiler may not know that rule);
the branches across it and the descriptor's INST_PREF_SIZE follow. The tool
refuses code objects with relocations, and kernels that call other functions.

Usage:
  co2plasm.py KERNEL.co SYMBOL OUT.asm [--blob OUT.bin] [--header FILE]
              [--objdump PATH]
  --header: text placed (as `;` comments) at the top: provenance, license.

Check: when --verify is given, the tool assembles OUT.asm with $NASM (or `nasm`),
compares the assembled bytes with the blob it built, and proves exact
instruction-stream equivalence against the original .co (identical except the
inserted v_nop after tensor instructions, every branch target remapped, 0 in
s_clause, 0 non-branch PC-relative instructions, descriptor equal except entry
offset and INST_PREF_SIZE).
"""

import argparse
import os
import struct
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "tools"))
import tdm_vnop
from license_headers import fix_text

KD_SIZE = 64
CODE_OFF = 256


def read_elf(path):
    data = open(path, "rb").read()  # noqa: SIM115
    if data[:4] != b"\x7fELF" or data[4] != 2 or data[5] != 1:
        sys.exit(f"{path}: not a little-endian ELF64 file")
    (e_shoff,) = struct.unpack_from("<Q", data, 0x28)
    e_shentsize, e_shnum, e_shstrndx = struct.unpack_from("<HHH", data, 0x3A)
    secs = []
    for i in range(e_shnum):
        off = e_shoff + i * e_shentsize
        name, typ, flags, addr, offset, size, link, info, align, entsize = struct.unpack_from("<IIQQQQIIQQ", data, off)  # noqa: RUF059
        secs.append(dict(name=name, type=typ, addr=addr, offset=offset, size=size, link=link, entsize=entsize))  # noqa: C408
    shstr = secs[e_shstrndx]
    for s in secs:
        end = data.index(b"\0", shstr["offset"] + s["name"])
        s["name"] = data[shstr["offset"] + s["name"] : end].decode()
    return data, secs


def symbols(data, secs):
    out = {}
    for s in secs:
        if s["type"] not in (2, 11):  # SHT_SYMTAB, SHT_DYNSYM
            continue
        strtab = secs[s["link"]]
        for i in range(s["size"] // 24):
            st_name, st_info, st_other, st_shndx, st_value, st_size = struct.unpack_from(  # noqa: RUF059
                "<IBBHQQ", data, s["offset"] + i * 24
            )
            end = data.index(b"\0", strtab["offset"] + st_name)
            name = data[strtab["offset"] + st_name : end].decode()
            if name:
                out[name] = dict(value=st_value, size=st_size, shndx=st_shndx, type=st_info & 15)  # noqa: C408
    return out


def bytes_at(data, secs, sym):
    sec = secs[sym["shndx"]]
    off = sec["offset"] + (sym["value"] - sec["addr"])
    return data[off : off + sym["size"]]


def disasm(objdump, co, symbol):
    """address -> (length, text) for the instructions of one symbol."""
    out = subprocess.run(
        [objdump, "-d", "--no-show-raw-insn", f"--disassemble-symbols={symbol}", co],
        check=True,
        capture_output=True,
        text=True,
    ).stdout
    insns = []
    for line in out.splitlines():
        line = line.rstrip()
        if not line.startswith(" ") and not line.startswith("\t"):
            continue
        body = line.strip()
        if "//" not in body:
            continue
        text, addr = body.rsplit("//", 1)
        addr = addr.strip().split(":")[0]
        try:
            a = int(addr, 16)
        except ValueError:
            continue
        insns.append((a, text.strip()))
    insns.sort()
    return insns


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("co")
    ap.add_argument("symbol")
    ap.add_argument("out_asm")
    ap.add_argument("--blob")
    ap.add_argument("--header")
    ap.add_argument("--objdump", default=os.environ.get("LLVM_OBJDUMP", "/opt/rocm/llvm/bin/llvm-objdump"))
    ap.add_argument("--verify", action="store_true")
    a = ap.parse_args()

    data, secs = read_elf(a.co)
    for s in secs:
        if s["type"] in (4, 9) and s["size"]:  # SHT_RELA, SHT_REL
            sys.exit(f"{a.co}: has relocations ({s['name']}); not supported")
    syms = symbols(data, secs)
    if a.symbol not in syms or a.symbol + ".kd" not in syms:
        sys.exit(f"{a.co}: no {a.symbol} / {a.symbol}.kd")
    code_sym, kd_sym = syms[a.symbol], syms[a.symbol + ".kd"]
    code = bytes_at(data, secs, code_sym)
    kd = bytearray(bytes_at(data, secs, kd_sym))
    assert len(kd) == KD_SIZE and len(code) == code_sym["size"] and len(code) % 4 == 0

    kd_entry = struct.unpack_from("<q", kd, 16)[0]
    if kd_sym["value"] + kd_entry != code_sym["value"]:
        sys.exit("descriptor entry does not point at the symbol's code")
    struct.pack_into("<q", kd, 16, CODE_OFF)
    lds, priv, karg = struct.unpack_from("<III", kd, 0)
    if priv:
        sys.exit(f"kernel uses {priv} B of scratch; not supported")

    insns = disasm(a.objdump, a.co, a.symbol)
    base = code_sym["value"]
    rel = [(addr - base, txt) for addr, txt in insns if base <= addr < base + len(code)]
    for _, txt in rel:
        if txt.startswith("s_swappc") or txt.startswith("s_call"):  # noqa: PIE810
            sys.exit(f"kernel calls a function ({txt}); not supported")
    orig_code = code
    orig_kd = bytes(kd)
    orig_rel = dict(rel)
    try:
        fixed, rows, added = tdm_vnop.add_vnop(code, orig_rel)
    except tdm_vnop.Unsupported as e:
        sys.exit(f"{a.co}: {e}")
    if added:
        tdm_vnop.set_pref_size(kd, len(code), len(fixed))
        code = fixed
        rel = [(off, txt) for off, _, txt in rows if txt != "(data / padding)"]
    starts = {off: txt for off, txt in rel}

    lines = []
    if a.header:
        for l in open(a.header).read().splitlines():  # noqa: SIM115
            lines.append(("; " + l).rstrip())
    lines += [
        f"; Generated by arch/gfx1250/tools/co2plasm.py from {os.path.basename(a.co)}, symbol {a.symbol}.",
        f"; LDS {lds} B, kernarg {karg} B, code {len(code)} B. Do not edit by hand:",
        "; change the source, recompile, and regenerate.",
        "bits 64",
        "",
        "; ---- AMDHSA kernel descriptor (compiler's; entry offset patched to 256) ----",
    ]
    for i in range(0, KD_SIZE, 16):
        lines.append("    db " + ", ".join(f"0x{b:02x}" for b in kd[i : i + 16]))
    lines += ["    times (256 - 64) db 0", "", "; ---- code ----"]
    off = 0
    while off < len(code):
        txt = starts.get(off)
        # instruction length: up to the next known start
        nxt = min([o for o in starts if o > off], default=len(code))
        if txt is None:
            nxt = off + 4
            txt = "(data / padding)"
        words = [struct.unpack_from("<I", code, o)[0] for o in range(off, nxt, 4)]
        lines.append("    dd " + ", ".join(f"0x{w:08x}" for w in words) + f"    ; {off:05x}: {txt}")
        off = nxt
    text = "\n".join(lines) + "\n"
    open(a.out_asm, "w").write(fix_text(a.out_asm, text) or text)  # noqa: SIM115

    blob = bytes(kd) + bytes(CODE_OFF - KD_SIZE) + code
    if a.blob:
        open(a.blob, "wb").write(blob)  # noqa: SIM115
    if a.verify:
        nasm = os.environ.get("NASM", "nasm")
        with tempfile.TemporaryDirectory() as td:
            outb = os.path.join(td, "k.bin")
            subprocess.run([nasm, "-f", "bin", a.out_asm, "-o", outb], check=True)
            got = open(outb, "rb").read()  # noqa: SIM115
        if got != blob:
            sys.exit("VERIFY FAILED: assembled .asm differs from the blob")
        try:
            eq = tdm_vnop.verify_equivalence(orig_kd, orig_code, orig_rel, got, a.objdump)
        except tdm_vnop.Unsupported as e:
            sys.exit(f"VERIFY FAILED: {e}")
        print(
            f"VERIFY OK: {a.out_asm} assembles to the {len(blob)}-byte blob "
            f"({len(rel)} instructions, {eq['tensor']} tensor, +{eq['inserted']} v_nop, "
            f"{eq['branches']} branches remapped [{eq['moved']} moved], "
            f"{eq['clause_tensor']} in s_clause, 0 non-branch PC-rel)"
        )


if __name__ == "__main__":
    main()
