#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""tdm_vnop: put v_nop directly behind every gfx1250 tensor instruction of a decoded kernel.

gfx1250 needs v_nop as the very next instruction after tensor_load_to_lds and tensor_store_from_lds
(LLVM subtarget feature tdm-context-save-hazard, GCNHazardRecognizer::fixTDMContextSaveHazard). A
compiler without that feature leaves it out, so the import tools (co2plasm.py, gluon2plasm/hsaco2plasm.py)
add it here. Hand-written kernels get it from the G1250_TENSOR_LOAD_TO_LDS macros, and
arch/gfx1250/tests/test_tdm_vnop_cpu.py checks every kernel.

add_vnop(code, insts) inserts the word, moves every branch displacement and returns the new code and the
new instruction list. It refuses code whose position is used by anything but a branch (s_getpc_b64,
s_prefetch_inst_pc_rel, s_call_b64, s_swappc_b64, s_setpc_b64, s_jump, s_rfe) or a tensor instruction
inside an s_clause. set_pref_size(kd, old, new) keeps INST_PREF_SIZE of compute_pgm_rsrc3 on the new
code size. verify_equivalence(...) proves exact instruction-stream equivalence between the original
code object bytes and the rewritten Plasm blob.

Python 3 standard library only.
"""

import re
import struct
import subprocess
import tempfile
from pathlib import Path

V_NOP = 0x7E000000
V_NOP_BYTES = struct.pack("<I", V_NOP)
TENSOR_MASK, TENSOR_BITS = 0xFFFFBFFF, 0xD0710001  # tensor_load_to_lds / tensor_store_from_lds, 3 words
# The unused third operand is 0x00 or 0x7C, depending on the assembler.
TENSOR_PAT = re.compile(rb"\x01[\x00\x40]\x71\xd0.{3}[\x00\x7c].{4}", re.DOTALL)
POSITION = ("s_getpc", "s_prefetch_inst", "s_call", "s_swappc", "s_setpc", "s_jump", "s_rfe")
RSRC3_OFF = 44
PREF_UNIT = 128
EF_AMDGPU_MACH_GFX1250 = 0x49
INSN_LINE_RE = re.compile(r"^\s*(\S.*?)\s*//\s*([0-9A-Fa-f]{6,}):((?:\s+[0-9A-Fa-f]{8})+)(?:\s*<[^>]*>)?\s*$")


class Unsupported(ValueError):
    pass


def is_tensor(words):
    return len(words) == 3 and (words[0] & TENSOR_MASK) == TENSOR_BITS and (words[1] >> 24) in (0, 0x7C)


def is_branch(words, text):
    return len(words) == 1 and 0xBFA0 <= (words[0] >> 16) <= 0xBFAA and text.startswith(("s_branch", "s_cbranch"))


def _disp(word):
    d = word & 0xFFFF
    return d - 0x10000 if d & 0x8000 else d


def _rows_from_code(code, insts):
    if len(code) % 4:
        raise Unsupported("code size is not a multiple of 4")
    starts = sorted(o for o in insts if 0 <= o < len(code))
    rows, off, k = [], 0, 0
    while off < len(code):
        while k < len(starts) and starts[k] < off:
            k += 1
        if k < len(starts) and starts[k] == off:
            end = starts[k + 1] if k + 1 < len(starts) else len(code)
            text = insts[off]
        else:
            end, text = off + 4, "(data / padding)"
        rows.append((off, list(struct.unpack_from(f"<{(end - off) // 4}I", code, off)), text))
        off = end
    return rows


def _in_clause(rows):
    """Indices of instructions that sit inside an s_clause."""
    cl = set()
    for i, (_, words, text) in enumerate(rows):
        mn = text.split(None, 1)[0] if text else ""
        if mn == "s_clause" and len(words) == 1:
            n = (words[0] & 0x3F) + 1
            cl.update(range(i + 1, min(len(rows), i + 1 + n)))
    return cl


def check_bytes(data):
    """Scan raw gfx1250 code bytes for tensor instructions lacking an immediate v_nop.
    Returns (total_tensor, bad_offsets)."""
    total = 0
    bad = []
    for m in TENSOR_PAT.finditer(data):
        o = m.start()
        total += 1
        if data[o + 12 : o + 16] != V_NOP_BYTES:
            bad.append(o)
    return total, bad


def add_vnop(code, insts):
    """code: the kernel's bytes. insts: {offset: disassembly text} of its instructions; bytes between
    two known starts belong to the earlier one, unknown words stand alone.
    Returns (new code, [(offset, words, text)], number of v_nop added)."""
    rows = _rows_from_code(code, insts)
    for off, _, text in rows:
        if text.startswith(POSITION):
            raise Unsupported(f"{off:05x}: {text.split()[0]} uses the code position; not handled")
    cl = _in_clause(rows)
    new, moved, added = [], {}, 0
    for i, (off, words, text) in enumerate(rows):
        moved[off] = off + 4 * added
        new.append([off + 4 * added, words, text, off])
        if is_tensor(words) and not (i + 1 < len(rows) and rows[i + 1][1] == [V_NOP]):
            if i in cl:
                raise Unsupported(f"{off:05x}: tensor instruction inside an s_clause; not handled")
            new.append([off + 12 + 4 * added, [V_NOP], "v_nop", None])
            added += 1
    moved[len(code)] = len(code) + 4 * added
    for row in new if added else []:
        at, words, text, off = row
        if off is None or not is_branch(words, text):
            continue
        was = _disp(words[0])
        target = off + 4 + 4 * was
        if target not in moved:
            raise Unsupported(f"{off:05x}: branch target {target:05x} is not an instruction")
        d = (moved[target] - at - 4) // 4
        if not -0x8000 <= d <= 0x7FFF:
            raise Unsupported(f"{off:05x}: branch out of range after the insert")
        if d != was:
            shown = re.search(r"(-?\d+)\s*$", text)
            if shown:  # llvm-objdump prints the 16-bit field unsigned
                row[2] = text[: shown.start(1)] + str(d if int(shown.group(1)) < 0 else d & 0xFFFF)
            row[1] = [(words[0] & 0xFFFF0000) | (d & 0xFFFF)]
    out = b"".join(struct.pack(f"<{len(r[1])}I", *r[1]) for r in new)
    return out, [tuple(r[:3]) for r in new], added


def set_pref_size(kd, old_len, new_len):
    """kd: bytearray of the kernel descriptor. INST_PREF_SIZE (bits 4..11 of compute_pgm_rsrc3, units of
    128 bytes of code) is raised to the new size if it matched the old one."""
    r3 = struct.unpack_from("<I", kd, RSRC3_OFF)[0]
    old = min(255, (old_len + PREF_UNIT - 1) // PREF_UNIT)
    new = min(255, (new_len + PREF_UNIT - 1) // PREF_UNIT)
    if (r3 >> 4) & 0xFF == old and new != old:
        struct.pack_into("<I", kd, RSRC3_OFF, (r3 & ~0xFF0) | (new << 4))


def _wrap_amdgpu_elf(code):
    """Minimal ELF64 EM_AMDGPU relocatable object containing .text for llvm-objdump."""
    shstrtab = b"\x00.text\x00.shstrtab\x00.symtab\x00.strtab\x00"
    strtab = b"\x00kernel\x00"
    symtab = struct.pack("<IBBHQQ", 0, 0, 0, 0, 0, 0)
    symtab += struct.pack("<IBBHQQ", 1, 0x12, 0, 1, 0, len(code))
    ehdr_sz = 64
    text_off = ehdr_sz
    shstr_off = text_off + len(code)
    str_off = shstr_off + len(shstrtab)
    sym_off = (str_off + len(strtab) + 7) & ~7
    pad = b"\x00" * (sym_off - (str_off + len(strtab)))
    sh_off = sym_off + len(symtab)
    ehdr = struct.pack(
        "<16sHHIQQQIHHHHHH",
        b"\x7fELF\x02\x01\x01\x40\x02" + b"\x00" * 7,
        1,
        224,
        1,
        0,
        0,
        sh_off,
        EF_AMDGPU_MACH_GFX1250,
        ehdr_sz,
        0,
        0,
        64,
        5,
        2,
    )
    shdrs = b"".join(
        [
            struct.pack("<IIQQQQIIQQ", 0, 0, 0, 0, 0, 0, 0, 0, 0, 0),
            struct.pack("<IIQQQQIIQQ", 1, 1, 6, 0, text_off, len(code), 0, 0, 4, 0),
            struct.pack("<IIQQQQIIQQ", 7, 3, 0, 0, shstr_off, len(shstrtab), 0, 0, 1, 0),
            struct.pack("<IIQQQQIIQQ", 17, 2, 0, 0, sym_off, len(symtab), 4, 1, 8, 24),
            struct.pack("<IIQQQQIIQQ", 25, 3, 0, 0, str_off, len(strtab), 0, 0, 1, 0),
        ]
    )
    return ehdr + code + shstrtab + strtab + pad + symtab + shdrs


def decode_code(code, objdump):
    """Decode raw gfx1250 code bytes via llvm-objdump -> [(offset, [words], text)]."""
    if len(code) % 4:
        raise Unsupported("code size is not a multiple of 4")
    with tempfile.NamedTemporaryFile(suffix=".o", delete=False) as tf:
        tf.write(_wrap_amdgpu_elf(code))
        tmp = Path(tf.name)
    try:
        out = subprocess.check_output(
            [objdump, "-d", "--disassemble-zeroes", "--mcpu=gfx1250", str(tmp)],
            text=True,
        )
    finally:
        tmp.unlink(missing_ok=True)
    rows, pos = [], 0
    for ln in out.splitlines():
        m = INSN_LINE_RE.match(ln)
        if not m:
            continue
        off = int(m.group(2), 16)
        words = [int(w, 16) for w in m.group(3).split()]
        if off != pos:
            raise Unsupported(f"decode gap at 0x{off:x} (expected 0x{pos:x})")
        rows.append((off, words, m.group(1).strip()))
        pos = off + 4 * len(words)
    if pos != len(code):
        raise Unsupported(f"decode stopped at 0x{pos:x} of 0x{len(code):x}")
    return rows


def verify_equivalence(orig_kd, orig_code, orig_insts, blob, objdump):
    """Prove exact instruction-stream equivalence between (orig_kd, orig_code) and the rewritten
    Plasm flat blob (64 B descriptor + 192 B zero pad + code).

    Checks:
      1. Descriptor bytes equal except INST_PREF_SIZE following the new code size;
      2. Reassembled code decodes linearly and equals orig_code except 1 inserted v_nop after each
         tensor instruction lacking one;
      3. Every s_branch / s_cbranch target maps to the exact moved target instruction;
      4. 0 tensor instructions inside s_clause, 0 non-branch PC-relative instructions, 0 tensor
         instructions left without an immediate v_nop.
    """
    if len(blob) < 256 or blob[64:256] != b"\x00" * 192:
        raise Unsupported("blob header/padding layout invalid")
    new_kd, new_code = blob[:64], blob[256:]
    if new_kd[:RSRC3_OFF] != orig_kd[:RSRC3_OFF] or new_kd[RSRC3_OFF + 4 :] != orig_kd[RSRC3_OFF + 4 :]:
        raise Unsupported("descriptor bytes outside compute_pgm_rsrc3 differ")
    ra = struct.unpack_from("<I", orig_kd, RSRC3_OFF)[0]
    rb = struct.unpack_from("<I", new_kd, RSRC3_OFF)[0]
    pa, pb = (ra >> 4) & 0xFF, (rb >> 4) & 0xFF
    if (ra & ~0xFF0) != (rb & ~0xFF0):
        raise Unsupported(f"compute_pgm_rsrc3 non-prefetch bits changed: 0x{ra:08x} -> 0x{rb:08x}")
    want_a = min(255, (len(orig_code) + PREF_UNIT - 1) // PREF_UNIT)
    want_b = min(255, (len(new_code) + PREF_UNIT - 1) // PREF_UNIT)
    if pa == want_a and pb != want_b:
        raise Unsupported(f"INST_PREF_SIZE {pb} does not cover {len(new_code)} B (expected {want_b})")

    a = _rows_from_code(orig_code, orig_insts)
    b = decode_code(new_code, objdump)
    cl = _in_clause(a)
    omap, inserted, i, j = {}, 0, 0, 0
    branches = []
    tens = sum(1 for _, w, _ in a if is_tensor(w))
    cl_t = sum(1 for idx, (_, w, _) in enumerate(a) if is_tensor(w) and idx in cl)
    while i < len(a):
        off_a, w_a, txt_a = a[i]
        if j >= len(b):
            raise Unsupported(f"new stream ends early at old 0x{off_a:x}")
        off_b, w_b, txt_b = b[j]
        omap[off_a] = off_b
        if txt_a.startswith(POSITION) or txt_b.startswith(POSITION):
            raise Unsupported(f"PC-relative instruction {txt_a} at 0x{off_a:x}: not handled")
        if is_branch(w_a, txt_a):
            if not is_branch(w_b, txt_b) or (w_a[0] >> 16) != (w_b[0] >> 16):
                raise Unsupported(f"branch changed at old 0x{off_a:x}")
            branches.append(((off_a, w_a), (off_b, w_b)))
        elif w_a != w_b:
            raise Unsupported(f"streams differ at old 0x{off_a:x} ({txt_a}) / new 0x{off_b:x} ({txt_b})")
        i += 1
        j += 1
        if is_tensor(w_a):
            na = nb = 0
            while i + na < len(a) and a[i + na][1] == [V_NOP]:
                na += 1
            while j + nb < len(b) and b[j + nb][1] == [V_NOP]:
                nb += 1
            if nb < 1 or nb not in (na, na + 1):
                raise Unsupported(f"after tensor at old 0x{off_a:x}: {na} v_nop before, {nb} after")
            if nb == na + 1:
                inserted += 1
                if i - 1 in cl:
                    raise Unsupported(f"v_nop inserted inside s_clause at old 0x{off_a:x}")
            for k in range(na):
                omap[a[i + k][0]] = b[j + k + (nb - na)][0]
            i += na
            j += nb
    if j != len(b):
        raise Unsupported(f"new stream has {len(b) - j} extra instructions at end")
    omap[len(orig_code)] = len(new_code)
    if len(new_code) - len(orig_code) != 4 * inserted:
        raise Unsupported(f"code size grew by {len(new_code) - len(orig_code)}, expected {4 * inserted}")
    moved = 0
    for (oa, wa), (ob, wb) in branches:
        ta = oa + 4 + 4 * _disp(wa[0])
        tb = ob + 4 + 4 * _disp(wb[0])
        if ta not in omap or tb != omap[ta]:
            raise Unsupported(f"branch at old 0x{oa:x}: target 0x{ta:x} -> 0x{tb:x}, expected 0x{omap.get(ta, -1):x}")
        if wa != wb:
            moved += 1
    left = [off for k, (off, w, _) in enumerate(b) if is_tensor(w) and (k + 1 >= len(b) or b[k + 1][1] != [V_NOP])]
    if left:
        raise Unsupported(f"{len(left)} tensor instructions still lack v_nop")
    _, bad_raw = check_bytes(new_code)
    if bad_raw:
        raise Unsupported(f"raw byte scan found {len(bad_raw)} tensor instructions lacking v_nop")
    return {
        "tensor": tens,
        "inserted": inserted,
        "branches": len(branches),
        "moved": moved,
        "clause_tensor": cl_t,
        "old_bytes": len(orig_code),
        "new_bytes": len(new_code),
        "pref_old": pa,
        "pref_new": pb,
    }
