#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""check_step1.py LIST OBJECT ...: the code objects of the one-launch step.

Of every object: gfx1250, no relocations, no scratch, the limits that the host code relies on, and a v_nop right
behind every tensor instruction (tensor_load_to_lds, tensor_store_from_lds). Then SHA-256 of the loaded bytes (all
PT_LOAD segments) against LIST. These hashes are normalized: the first segment starts with the ELF header, and its section
table fields and e_flags are taken as zero. They describe the file, not the code, and change with the assembler version.
e_flags is tested by itself: the low byte must be gfx1250 (0x49), XNACK and SRAMECC must be "any" or absent. LLVM
versions differ in which of the two they mark as "any" (0x149 or 0x449). --write makes LIST new."""

import hashlib
import os
import re
import struct
import sys

TENSOR = re.compile(rb"\x01[\x00\x40]\x71\xd0.{3}\x7c.{4}", re.DOTALL)
V_NOP = struct.pack("<I", 0x7E000000)


def sections(b):
    off, (size, n, names) = struct.unpack_from("<Q", b, 40)[0], struct.unpack_from("<HHH", b, 58)
    h = [struct.unpack_from("<IIQQQQIIQQ", b, off + i * size) for i in range(n)]
    return {b[h[names][4] + s[0] :].split(b"\0", 1)[0].decode(): s for s in h}


def loaded(b):
    """normalized SHA-256 over flags, address, sizes and content of every PT_LOAD segment"""
    m = bytearray(b)
    m[40:52] = bytes(12)  # e_shoff, e_flags
    m[60:64] = bytes(4)  # e_shnum, e_shstrndx
    h, off, n = hashlib.sha256(), struct.unpack_from("<Q", b, 32)[0], struct.unpack_from("<H", b, 56)[0]
    for i in range(n):
        typ, flags, o, va, _, fs, ms, _ = struct.unpack_from("<IIQQQQQQ", b, off + i * 56)
        if typ == 1:
            h.update(struct.pack("<IQQQ", flags, va, fs, ms) + m[o : o + fs])
    return h.hexdigest()


def check(path):
    b, bad = open(path, "rb").read(), []  # noqa: SIM115
    copy = "wt_copy" in os.path.basename(path)
    s = sections(b)
    text = b[s[".text"][4] : s[".text"][4] + s[".text"][5]]
    note = b[s[".note"][4] : s[".note"][4] + s[".note"][5]]
    lds, scratch, args = struct.unpack_from("<III", b, s[".rodata"][4])
    flags = struct.unpack_from("<I", b, 48)[0]
    if flags & ~0x500 != 0x49:
        bad.append(f"e_flags {flags:#x}: not gfx1250 with any XNACK and SRAMECC setting")
    if b"gfx1250" not in note:
        bad.append("not for gfx1250")
    if any(x[1] in (4, 9, 19) for x in s.values()):
        bad.append("relocations")
    if scratch:
        bad.append(f"scratch {scratch} B")
    if lds:
        bad.append(f"fixed LDS {lds} B")
    if args != (8 if copy else 76):
        bad.append(f"kernel arguments {args} B")
    t = [m.start() for m in TENSOR.finditer(text)]
    gaps = [o for o in t if text[o + 12 : o + 16] != V_NOP]
    if gaps:
        bad.append(f"no v_nop behind {len(gaps)} tensor instructions, first at {gaps[0]:#x}")
    if not t and not copy:
        bad.append("no tensor instruction found")
    return loaded(b), bad, f"{len(text):,} B of code, scratch 0, {len(t)} tensor instructions with v_nop"


def main():
    write = "--write" in sys.argv
    args = [a for a in sys.argv[1:] if a != "--write"]
    want = {} if write else dict(reversed(l.split()) for l in open(args[0]) if l.strip())  # noqa: SIM115
    got, fail = {}, 0
    for p in args[1:]:
        name = os.path.basename(p)[:-3]
        got[name], bad, info = check(p)
        if not write and got[name] != want.get(name):
            bad.append("loaded bytes differ from the list")
        fail += bool(bad)
        print("FAIL" if bad else "PASS", name + ":", "; ".join(bad) or info)
    if write:
        with open(args[0], "w") as f:
            f.write("".join(f"{h} {n}\n" for n, h in got.items()))
    elif set(want) != set(got):
        fail = 1
        print("FAIL list and objects do not have the same names")
    print("STEP1_CHECK_FAIL" if fail else "STEP1_CHECK_OK")
    return bool(fail)


if __name__ == "__main__":
    sys.exit(main())
