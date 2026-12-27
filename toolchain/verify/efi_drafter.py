#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Check the flat CPU drafter's state offset against the final PE image."""

import os
import struct
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from host_elf import inspect, static_elf


def check_image(image, code):
    pe = struct.unpack_from("<I", image, 60)[0]
    magic, machine, count, opt_size = struct.unpack_from("<4sHH12xH", image, pe)
    if (magic, machine, count) != (b"PE\0\0", 0x8664, 2) or image[pe + 24 : pe + 26] != b"\x0b\x02":
        raise ValueError("expected a two-section AMD64 PE32+ image")
    sections = pe + 24 + opt_size
    fmt = "<8s4I12xI"
    name, size, va, raw_size, pos, flags = struct.unpack_from(fmt, image, sections)
    if name != b".text\0\0\0" or flags != 0x60000020 or size != raw_size or size < len(code):
        raise ValueError("expected RX text containing the full drafter")
    if pos + size != len(image) or image[-len(code) :] != code:
        raise ValueError("missing drafter at end of text")
    name, bss, start, raw, off, flags = struct.unpack_from(fmt, image, sections + 40)
    if name != b".bss\0\0\0\0" or flags != 0xC0000080 or bss < 8 or raw or off:
        raise ValueError("expected zero-initialized RW state")
    if start != va + size or start % 4096:
        raise ValueError("state pointer does not reach the BSS boundary")
    return start


def check(elf, image):
    static_elf(elf)
    code = elf.with_suffix(".bin").read_bytes()
    if not code or len(code) % 4096:
        raise ValueError("expected whole pages of drafter code and constants")
    rows = inspect(os.environ.get("NM", "nm"), "-P", "-S", "--defined-only", elf)
    state = [row for row in rows if row[0] == "g_st"]
    if len(state) != 1 or state[0][1] != "d" or [int(x, 16) for x in state[0][2:]] != [len(code), 8]:
        raise ValueError(f"unexpected drafter state symbol {state}")
    start = check_image(image.read_bytes(), code)
    print(f"{image}: CPU drafter ends at RW state RVA {start:#x}")


if __name__ == "__main__":
    obj, pe_file = map(Path, sys.argv[1:])
    check(obj, pe_file)
