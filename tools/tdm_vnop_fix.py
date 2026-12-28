#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""tdm_vnop_fix.py: put v_nop directly after every gfx1250 tensor instruction, and prove the change.

Implements the LLVM/gfx1250 compiler hazard rule (tdm-context-save-hazard,
GCNHazardRecognizer::fixTDMContextSaveHazard): v_nop immediately after tensor_load_to_lds /
tensor_store_from_lds.

  tdm_vnop_fix.py macro INC                 the shared NASM macros G1250_TENSOR_LOAD_TO_LDS[_D4] emit the v_nop themselves
                                            (toolchain/isa/gfx1250_strict.inc); every macro source is then fixed by it
  tdm_vnop_fix.py fix [-D NAME=V] FILE...   rewrite FILE in place:
        .s (llvm-mc)       a "v_nop" statement after each tensor statement (labels keep the branches right)
        .asm of dd words   a "dd 0x7e000000" after each tensor instruction, every branch displacement recomputed,
                           listing offsets in the comments and the "code N B" header line updated
        .asm with macros   a "G1250_V_NOP" statement (only with --explicit; default is the macro fix above)
  tdm_vnop_fix.py verify [-D NAME=V] OLD NEW   the proof for one file (OLD and NEW each inside its own tree)
  tdm_vnop_fix.py clause FILE...            tensor instructions that sit inside an s_clause

verify assembles both files, decodes both images with llvm-objdump and walks them together:
  1. the instruction streams are equal except for one inserted v_nop after a tensor instruction;
  2. every branch goes to the same instruction as before (old target mapped to its new offset);
  3. no instruction with a PC-relative address other than a branch is present (s_getpc, s_prefetch_inst_pc_rel,
     s_call, s_jump would need the same treatment: the file is refused);
  4. bytes that are not code (descriptor, data) are unchanged;
  5. no tensor instruction is left without a v_nop; no v_nop was put inside an s_clause;
  6. the size named in the header comment is the new code size.
Exit 0 only if everything holds. Environment: LLVM_BIN (/opt/rocm/llvm/bin), NASM."""

import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

LLVM = Path(os.environ.get("LLVM_BIN", "/opt/rocm/llvm/bin"))
NASM = os.environ.get("NASM") or shutil.which("nasm") or "nasm"
MC = ["-triple=amdgcn-amd-amdhsa", "-mcpu=gfx1250"]
VNOP = 0x7E000000
POSDEP = ("s_getpc", "s_prefetch_inst", "s_call", "s_jump", "s_setpc", "s_swappc", "s_rfe")


class Refuse(Exception):
    pass


def run(cmd, **kw):
    return subprocess.run([str(c) for c in cmd], capture_output=True, check=False, **kw)


def roots(path):
    inc, p, top = [], path.resolve().parent, None
    for q in [p, *p.parents]:
        inc.append(q)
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


def assemble(path, defs=()):
    """Raw image of a source: NASM -f bin, or the .text of an llvm-mc object."""
    path = Path(path).resolve()
    with tempfile.TemporaryDirectory() as t:
        t = Path(t)
        if path.suffix in (".s", ".S"):
            o = t / "a.o"
            p = run(
                [
                    LLVM / "llvm-mc",
                    *MC,
                    "-filetype=obj",
                    *[f"--defsym={d}" for d in defs],
                    "-I",
                    path.parent,
                    path,
                    "-o",
                    o,
                ]
            )
            if p.returncode:
                raise Refuse("llvm-mc: " + p.stderr.decode(errors="replace").strip().splitlines()[0][-160:])
            b = t / "a.bin"
            p = run([LLVM / "llvm-objcopy", "-O", "binary", "--only-section=.text", o, b])
            if p.returncode:
                raise Refuse("objcopy failed")
            return b.read_bytes()
        o = t / "n.bin"
        p = run(
            [NASM, "-f", "bin", *[f"-D{d}" for d in defs], *[f"-I{d}/" for d in roots(path)], "-o", o, path],
            cwd=path.parent,
        )
        if p.returncode or not o.exists():
            raise Refuse("nasm: " + p.stderr.decode(errors="replace").strip().splitlines()[0][-160:])
        return o.read_bytes()


def decode(img, base=0):
    """[(offset, [words], mnemonic, operands)] of img[base:], linear."""
    code = img[base:]
    if len(code) % 4:
        code = code[: len(code) // 4 * 4]
    with tempfile.TemporaryDirectory() as t:
        t = Path(t)
        (t / "c.bin").write_bytes(code)
        (t / "c.s").write_text('.text\n.incbin "c.bin"\n')
        p = run([LLVM / "llvm-mc", *MC, "-filetype=obj", "c.s", "-o", "c.o"], cwd=t)
        if p.returncode:
            raise Refuse("wrap failed")
        p = run([LLVM / "llvm-objdump", "-d", "--mcpu=gfx1250", "c.o"], cwd=t)
    out, pos = [], 0
    for l in p.stdout.decode(errors="replace").splitlines():
        m = re.match(r"\s+(.*?)\s*//\s*([0-9A-F]{8,}):((?:\s+[0-9A-F]{8})+)\s*(?:<[^>]*>)?\s*$", l)
        if not m:
            continue
        off = int(m.group(2), 16)
        words = [int(w, 16) for w in m.group(3).split()]
        if off != pos:
            raise Refuse("decode gap at 0x%x" % off)
        txt = m.group(1).split(None, 1)
        out.append((base + off, words, txt[0] if txt else "<unknown>", txt[1] if len(txt) > 1 else ""))
        pos = off + 4 * len(words)
    if pos != len(code):
        raise Refuse("decode stopped at 0x%x of 0x%x" % (pos, len(code)))
    return out


def is_tensor(i):
    return i[2].startswith(("tensor_load_to_lds", "tensor_store_from_lds")) and (i[1][0] & 0xFFFFBFFF) == 0xD0710001


def is_branch(i):
    return i[2].startswith(("s_branch", "s_cbranch")) and len(i[1]) == 1 and 0xBFA0 <= (i[1][0] >> 16) <= 0xBFAA


def target(i):
    d = i[1][0] & 0xFFFF
    return i[0] + 4 + 4 * (d - 0x10000 if d & 0x8000 else d)


def entry(img):
    """Start of the code: the descriptor's kernel_code_entry_byte_offset if the image starts with one."""
    if len(img) >= 256 and struct.unpack_from("<Q", img, 16)[0] == 256 and not any(img[64:256]):
        return 256
    return 0


def in_clause(ins):
    """Indices of instructions that are inside an s_clause."""
    s = set()
    for k, i in enumerate(ins):
        if i[2] == "s_clause" and len(i[1]) == 1:
            n = (i[1][0] & 0x3F) + 1
            s.update(range(k + 1, min(len(ins), k + 1 + n)))
    return s


# ---------------------------------------------------------------- verify
def verify(old, new, defs=(), quiet=False):
    A, B = assemble(old, defs), assemble(new, defs)
    ea, eb = entry(A), entry(B)
    if ea != eb or (ea and (A[:44] != B[:44] or A[48:ea] != B[48:eb])):
        raise Refuse("the bytes before the code differ")
    a, b = decode(A, ea), decode(B, eb)
    pref = ""
    if (
        ea and A[44:48] != B[44:48]
    ):  # compute_pgm_rsrc3: only INST_PREF_SIZE (bits 4..11, units of 128 B of code) may follow the code size
        ra, rb = struct.unpack_from("<I", A, 44)[0], struct.unpack_from("<I", B, 44)[0]
        pa, pb = (ra >> 4) & 0xFF, (rb >> 4) & 0xFF
        if (ra & ~0xFF0) != (rb & ~0xFF0) or not 0 < pb - pa <= (len(B) - len(A) + 127) // 128:
            raise Refuse("descriptor word at 44 changed from 0x%x to 0x%x" % (ra, rb))
        pref = ", instruction prefetch size %d -> %d" % (pa, pb)
    if ea:
        pa = (struct.unpack_from("<I", A, 44)[0] >> 4) & 0xFF
        pb = (struct.unpack_from("<I", B, 44)[0] >> 4) & 0xFF
        if pa == min(255, (len(A) - ea + 127) // 128) and pb != min(255, (len(B) - eb + 127) // 128):
            raise Refuse("instruction prefetch size %d does not cover the new code (%d B)" % (pb, len(B) - eb))
    omap, ins, i, j = {}, 0, 0, 0
    cl = in_clause(a)
    tens = sum(map(is_tensor, a))
    cl_t = sum(1 for k, x in enumerate(a) if is_tensor(x) and k in cl)
    branches = []
    while i < len(a):
        x = a[i]
        if j >= len(b):
            raise Refuse("new stream ends early at old 0x%x" % x[0])
        y = b[j]
        omap[x[0]] = y[0]
        if x[2].startswith(POSDEP):
            raise Refuse("PC-relative instruction %s at 0x%x: not handled" % (x[2], x[0]))
        if is_branch(x):
            if not is_branch(y) or (x[1][0] >> 16) != (y[1][0] >> 16):
                raise Refuse("branch changed at old 0x%x" % x[0])
            branches.append((x, y))
        elif x[1] != y[1]:
            raise Refuse("streams differ at old 0x%x (%s) / new 0x%x (%s)" % (x[0], x[2], y[0], y[2]))
        i += 1
        j += 1
        if is_tensor(x):
            na = nb = 0
            while i + na < len(a) and a[i + na][1] == [VNOP]:
                na += 1
            while j + nb < len(b) and b[j + nb][1] == [VNOP]:
                nb += 1
            if nb < 1 or nb not in (na, na + 1):
                raise Refuse("after the tensor instruction at old 0x%x: %d v_nop before, %d after" % (x[0], na, nb))
            if nb == na + 1:
                ins += 1
                if i - 1 in cl:
                    raise Refuse("v_nop inserted inside an s_clause at old 0x%x" % x[0])
            for k in range(na):
                omap[a[i + k][0]] = b[j + k + (nb - na)][0]
            i += na
            j += nb
    if j != len(b):
        raise Refuse("new stream has %d instructions more at the end" % (len(b) - j))
    omap[len(A) // 4 * 4] = len(B) // 4 * 4
    if len(B) - len(A) != 4 * ins:
        raise Refuse("size grew by %d, expected %d" % (len(B) - len(A), 4 * ins))
    for x, y in branches:
        t = target(x)
        if t not in omap:
            raise Refuse("old branch at 0x%x goes to 0x%x, not an instruction" % (x[0], t))
        if target(y) != omap[t]:
            raise Refuse("branch at old 0x%x: target 0x%x should move to 0x%x, is 0x%x" % (x[0], t, omap[t], target(y)))
    left = [x for k, x in enumerate(b) if is_tensor(x) and (k + 1 >= len(b) or b[k + 1][1] != [VNOP])]
    if left:
        raise Refuse("%d tensor instructions still without v_nop" % len(left))
    hdr = ""
    m = re.search(r"(?im)^;.*\bcode (\d+) B", "\n".join(Path(new).read_text(errors="replace").splitlines()[:12]))
    if m:
        if int(m.group(1)) != len(B) - eb:
            mo = re.search(
                r"(?im)^;.*\bcode (\d+) B", "\n".join(Path(old).read_text(errors="replace").splitlines()[:12])
            )
            if mo and int(mo.group(1)) == len(A) - ea:
                raise Refuse("header says code %s B, the code is %d B" % (m.group(1), len(B) - eb))
            hdr = " header-size-was-already-off"
        else:
            hdr = " header-size-ok"
    res = dict(  # noqa: C408
        tensor=tens,
        inserted=ins,
        branches=len(branches),
        moved=sum(1 for x, y in branches if x[1] != y[1]),
        clause_tensor=cl_t,
        old=len(A) - ea,
        new=len(B) - eb,
        pref=pref,
    )
    if not quiet:
        print(
            "PASS %s: %d tensor, %d v_nop inserted, %d branches same target (%d displacements changed), code %d -> %d B%s%s"
            % (
                new,
                tens,
                ins,
                len(branches),
                res["moved"],
                res["old"],
                res["new"],
                hdr + pref,
                (", %d tensor inside s_clause" % cl_t) if cl_t else "",
            )
        )
    return res


# ---------------------------------------------------------------- fixes
def fix_macro(inc):
    p = Path(inc)
    t = p.read_text()
    if "tdm-context-save-hazard" in t:
        print("already fixed:", inc)
        return
    note = (
        "    dd 0x7E000000    ; v_nop: LLVM/gfx1250 compiler hazard rule (tdm-context-save-hazard)\n"
        "                     ; immediately after tensor_load_to_lds / tensor_store_from_lds\n"
    )
    n = 0
    for name in (
        "G1250_TENSOR_LOAD_TO_LDS",
        "G1250_TENSOR_LOAD_TO_LDS_D4",
        "G1250_TENSOR_STORE_FROM_LDS",
        "G1250_TENSOR_STORE_FROM_LDS_D4",
    ):
        m = re.search(r"(?m)^%macro " + name + r" [^\n]*\n(?:(?!%endmacro)[^\n]*\n)*?(?=%endmacro)", t)
        if m:
            t = t[: m.end()] + note + t[m.end() :]
            n += 1
    if not n:
        raise Refuse("no tensor macro in " + str(inc))
    p.write_text(t)
    print("macro fix: %d macros in %s" % (n, inc))


def statements(text):
    """(line index, statement without comment and label) of an asm source."""
    out = []
    for n, line in enumerate(text.splitlines()):
        s = re.sub(r"/\*.*?\*/", "", line)
        s = re.split(r";|//", s)[0].strip()
        s = re.sub(r"^[.\w$@]+:\s*", "", s)
        if s:
            out.append((n, s))
    return out


def fix_lines(path, tens_re, nop_re, nop_stmt):
    t = Path(path).read_text()
    lines = t.split("\n")
    st = statements(t)
    add = []
    for k, (n, s) in enumerate(st):
        if re.match(tens_re, s) and not (k + 1 < len(st) and re.match(nop_re, st[k + 1][1])):
            add.append(n)
    for n in reversed(add):
        ind = re.match(r"\s*", lines[n]).group(0)
        if re.match(r"\s*[.\w$@]+:", lines[n]):
            ind = "    "
        lines.insert(n + 1, ind + nop_stmt)
    Path(path).write_text("\n".join(lines))
    return len(add)


NUM = r"(?:0x[0-9a-fA-F]+|\d+)"


def fix_dd(path, defs=()):
    """A file of encoded words: insert the v_nop words and move every branch."""
    path = Path(path)
    text = path.read_text()
    img = assemble(path, defs)
    lines = text.split("\n")
    # layout: bytes of every line
    lay, pos = [], 0
    for n, line in enumerate(lines):
        s = line.split(";")[0].strip()
        s = re.sub(r"^[.\w$@]+:\s*", "", s)
        size, words = 0, None
        if not s or re.match(r"(?i)(bits\s+\d+|%define\b.*|section\b.*|global\b.*)$", s):
            pass
        elif re.match(r"(?i)d[bwdq]\s", s):
            unit = {"b": 1, "w": 2, "d": 4, "q": 8}[s[1].lower()]
            vals = [v.strip() for v in s[2:].split(",")]
            if not all(re.fullmatch(NUM, v) for v in vals):
                raise Refuse("line %d: only plain numbers are handled: %s" % (n + 1, s[:50]))
            size = unit * len(vals)
            if unit == 4:
                words = [int(v, 0) for v in vals]
        elif re.match(r"(?i)times\s+(.+?)\s+d([bwdq])\s+" + NUM + "$", s):
            m = re.match(r"(?i)times\s+(.+?)\s+d([bwdq])\s+", s)
            if not re.fullmatch(r"[\d\s()+\-*]+", m.group(1)):
                raise Refuse("line %d: times expression" % (n + 1))
            size = eval(m.group(1)) * {"b": 1, "w": 2, "d": 4, "q": 8}[m.group(2).lower()]
        else:
            raise Refuse("line %d: statement not handled: %s" % (n + 1, s[:50]))
        lay.append((pos, size, words))
        pos += size
    if pos != len(img):
        raise Refuse("layout %d B, image %d B" % (pos, len(img)))
    e0 = entry(img)
    ins = decode(img, e0)
    if any(i[2].startswith(POSDEP) for i in ins):
        raise Refuse("PC-relative instruction other than a branch")
    starts = {i[0] for i in ins}
    cl = in_clause(ins)
    # new offsets
    nmap, shift, addnop = {}, 0, set()
    for k, i in enumerate(ins):
        nmap[i[0]] = i[0] + shift
        if is_tensor(i) and not (k + 1 < len(ins) and ins[k + 1][1] == [VNOP]):
            if k in cl:
                raise Refuse("tensor instruction inside an s_clause at 0x%x" % i[0])
            addnop.add(i[0] + 12)
            shift += 4
    nmap[len(img)] = len(img) + shift
    if not addnop:
        return 0
    patch = {}
    for i in ins:
        if is_branch(i):
            t = target(i)
            if t not in nmap:
                raise Refuse("branch at 0x%x goes to 0x%x, not an instruction" % (i[0], t))
            d = (nmap[t] - nmap[i[0]] - 4) // 4
            if not -32768 <= d <= 32767:
                raise Refuse("branch at 0x%x out of range after the move" % i[0])
            patch[i[0]] = (i[1][0] & 0xFFFF0000) | (d & 0xFFFF)
    # descriptor: INST_PREF_SIZE of compute_pgm_rsrc3 (bits 4..11 of the word at 44, units of 128 B) follows the code size
    dpatch = {}
    if e0 == 256:
        r3 = struct.unpack_from("<I", img, 44)[0]
        old_p, new_p = min(255, (len(img) - e0 + 127) // 128), min(255, (len(img) - e0 + shift + 127) // 128)
        if (r3 >> 4) & 0xFF == old_p and new_p != old_p:
            n3 = struct.pack("<I", (r3 & ~0xFF0) | (new_p << 4))
            for k in range(4):
                if n3[k] != img[44 + k]:
                    dpatch[44 + k] = n3[k]
    # new text
    out = []
    for n, line in enumerate(lines):
        p0, size, words = lay[n]
        if dpatch and p0 < e0 and any(p0 <= o < p0 + size for o in dpatch):
            head, sep, com = line.partition(";")
            st = head.strip()
            if not re.match(r"(?i)db\s", st):
                raise Refuse("line %d: descriptor word 44 is not in db bytes" % (n + 1))
            toks = [v.strip() for v in st[2:].split(",")]
            for o, v in dpatch.items():
                if p0 <= o < p0 + size:
                    toks[o - p0] = "0x%02x" % v
            out.append(
                re.match(r"\s*", head).group(0) + "db " + ", ".join(toks) + head[len(head.rstrip()) :] + sep + com
            )
            continue
        if words is None or p0 < e0:
            out.append(line)
            continue
        if p0 not in starts:
            raise Refuse("line %d does not start at an instruction" % (n + 1))
        head, sep, com = line.partition(";")
        toks = re.findall(NUM, head.split("dd", 1)[1])
        new, extra = [], False
        for w, tok in enumerate(toks):
            o = p0 + 4 * w
            new.append("0x%08x" % patch[o] if o in patch and patch[o] != words[w] else tok)
            if o + 4 in addnop:
                if w == len(toks) - 1:
                    extra = True
                else:
                    new.append("0x7e000000")
        ind = re.match(r"\s*", head).group(0)
        lab = re.match(r"\s*([.\w$@]+:\s*)?", head).group(0)
        body = lab + "dd " + ", ".join(new)
        if new == toks:
            body = head.rstrip()
        m = re.match(r"(\s*)([0-9a-f]{4,8}):(\s*)(.*)$", com)
        listing = bool(sep and m)
        if listing:
            com = "%s%0*x:%s%s" % (m.group(1), len(m.group(2)), nmap[p0] - e0, m.group(3), m.group(4))
        pad = head[len(head.rstrip()) :] if new == toks else "    "
        out.append(body + (pad + ";" + com if sep else ""))
        if p0 in patch and listing and len(toks) == 1:
            out[-1] = ("@BR", len(out) - 1, p0, out[-1])
        if extra:
            o = p0 + size
            out.append(
                ind
                + "dd 0x7e000000"
                + (("    ; %0*x: v_nop" % (len(m.group(2)), nmap[o] - e0 - 4)) if listing else "    ; v_nop")
            )
    # branch comments from the new disassembly
    final = [x[3] if isinstance(x, tuple) else x for x in out]
    hdr = re.compile(r"(?i)^(;.*\bcode )(\d+)( B)")
    for k in range(min(12, len(final))):
        mm = hdr.match(final[k])
        if mm and int(mm.group(2)) == len(img) - e0:
            final[k] = hdr.sub(lambda q: q.group(1) + str(len(img) - e0 + shift) + q.group(3), final[k])
    path.write_text("\n".join(final))
    try:
        nd = {i[0]: i for i in decode(assemble(path, defs), e0)}
    except Refuse:
        path.write_text(text)
        raise
    for x in out:
        if isinstance(x, tuple):
            _, k, p0, s = x
            i = nd[nmap[p0]]
            head, sep, com = s.partition(";")
            m = re.match(r"(\s*[0-9a-f]{4,8}:\s*)", com)
            final[k] = head + ";" + m.group(1) + (i[2] + " " + i[3]).strip()
    path.write_text("\n".join(final))
    return len(addnop)


def fix_pref(path, defs=()):
    """A macro source whose descriptor names INST_PREF_SIZE as a plain number: raise it if the v_nop from the shared
    macro pushed the code over a 128 B step. Returns the new value, or None if nothing had to change."""
    path = Path(path)
    img = assemble(path, defs)
    if entry(img) != 256:
        return None
    ins = decode(img, 256)
    grown = 4 * sum(1 for k, i in enumerate(ins) if is_tensor(i) and k + 1 < len(ins) and ins[k + 1][1] == [VNOP])
    r3 = struct.unpack_from("<I", img, 44)[0]
    cur, want, before = (
        (r3 >> 4) & 0xFF,
        min(255, (len(img) - 256 + 127) // 128),
        min(255, (len(img) - 256 - grown + 127) // 128),
    )
    if cur == want or cur != before:
        return None  # right already, or never followed the code size (padding after the code, a generator's own number)
    new = (r3 & ~0xFF0) | (want << 4)
    lines = path.read_text().split("\n")
    hits = []
    for n, l in enumerate(lines):
        code = l.split(";")[0]
        m = re.match(r"(\s*G1250_KERNEL_DESC_FULL\s+(?:[^,]+,){5}\s*)(0x[0-9a-fA-F]+|\d+)(\s*,.*)$", code)
        if m and int(m.group(2), 0) == r3:
            hits.append((n, m.group(1) + "0x%08x" % new + m.group(3) + l[len(code) :]))
            continue
        m = re.match(r"(\s*dd\s+)(0x[0-9a-fA-F]+|\d+)(\s*)$", code)
        if m and int(m.group(2), 0) == r3 and "rsrc3" in l:
            hits.append((n, m.group(1) + "0x%08x" % new + m.group(3) + l[len(code) :]))
    if len(hits) != 1:
        raise Refuse("descriptor word compute_pgm_rsrc3 = 0x%x found %d times in the source" % (r3, len(hits)))
    lines[hits[0][0]] = hits[0][1]
    path.write_text("\n".join(lines))
    chk = assemble(path, defs)
    if struct.unpack_from("<I", chk, 44)[0] != new or chk[:44] != img[:44] or chk[48:] != img[48:]:
        raise Refuse("descriptor patch did not assemble as expected")
    return want


def kind(path):
    t = Path(path).read_text(errors="replace")
    if Path(path).suffix in (".s", ".S"):
        return "mc"
    code = "\n".join(l.split(";")[0] for l in t.splitlines())
    if re.search(r"(?m)^\s*(?:[.\w$@]+:\s*)?G1250_TENSOR_", code):
        return "macro"
    if re.search(r"(?im)^\s*dd\s+0xd071[04]001\b", code):
        return "dd"
    return "none"


def main(a):
    if not a or a[0] in ("-h", "--help"):
        print(__doc__)
        return 2
    cmd, a = a[0], a[1:]
    defs = []
    while "-D" in a:
        k = a.index("-D")
        defs.append(a[k + 1])
        del a[k : k + 2]
    explicit = "--explicit" in a
    a = [x for x in a if not x.startswith("--")]
    rc = 0
    try:
        if cmd == "macro":
            for f in a:
                fix_macro(f)
        elif cmd == "verify":
            verify(a[0], a[1], defs)
        elif cmd == "clause":
            for f in a:
                img = assemble(f, defs)
                ins = decode(img, entry(img))
                cl = in_clause(ins)
                bad = [x for k, x in enumerate(ins) if is_tensor(x) and k in cl]
                print("%3d tensor inside s_clause / %d  %s" % (len(bad), sum(map(is_tensor, ins)), f))
        elif cmd == "fix":
            for f in a:
                try:
                    k = kind(f)
                    if k == "mc":
                        n = fix_lines(f, r"(?i)tensor_(load_to_lds|store_from_lds)\b", r"(?i)v_nop\b", "v_nop")
                    elif k == "dd":
                        n = fix_dd(f, defs)
                    elif k == "macro" and explicit:
                        n = fix_lines(
                            f,
                            r"G1250_TENSOR_(LOAD_TO|STORE_FROM)_LDS",
                            r"G1250_V_NOP\b|dd\s+0x7[eE]000000\s*$",
                            "G1250_V_NOP",
                        )
                    elif k == "macro":
                        w = fix_pref(f, defs)
                        print(
                            "macro source (v_nop from the shared macro)%s: %s"
                            % ("" if w is None else ", instruction prefetch size -> %d" % w, f)
                        )
                        continue
                    else:
                        print("no tensor instruction:", f)
                        continue
                    print("fixed %-5s +%d v_nop  %s" % (k, n, f))
                except Refuse as e:
                    print("REFUSED %s: %s" % (f, e))
                    rc = 1
        else:
            print(__doc__)
            return 2
    except Refuse as e:
        print("FAIL:", e)
        return 1
    return rc


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
