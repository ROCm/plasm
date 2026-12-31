#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Import compiled gfx950 kernels as plasm macro assembly that assembles to the same bytes.

  hsaco2plasm.py --out DIR --inc EXT.inc [--llvm DIR] CODE_OBJECT...

Writes DIR/k_<kernel>.asm for every kernel of the code objects and adds a macro to EXT.inc for every
instruction EXT.inc does not have yet. A kernel file that exists keeps its leading comment block. The
import stops on an encoding bit it does not know, on scratch and on relocations, and compares what
NASM makes of each file with the flat image of the compiled kernel.
"""

import argparse
import re
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

ENTRY = 256
SDWA, DPP, LIT = 249, 250, 255
BRANCH = {2, 4, 5, 6, 7, 8, 9}
LIT_VOP2 = {23, 24}  # v_fmamk_f32, v_fmaak_f32
LIT_ALWAYS = ("v_fmamk", "v_fmaak", "s_setreg_imm32")
SDST_VOP3 = re.compile(r"^v_((add|sub|subrev|addc|subb|subbrev)_co_u32|div_scale_|mad_(u64_u32|i64_i32))")

SRCS = [("src0", 1, 0, 9, 1), ("src1", 1, 9, 9, 1), ("src2", 1, 18, 9, 1)]
SDST, VDST = ("sdst", 0, 16, 7, 1), ("vdst", 0, 0, 8, 1)
# family: constant bits, their mask, the opcode's (lo, width), then (argument, word, lo, width, scale)
FAM = {
    "SOPP": (0xBF800000, 0xFF800000, (16, 7), [("simm16", 0, 0, 16, 1)]),
    "SOPC": (0xBF000000, 0xFF800000, (16, 7), [("ssrc0", 0, 0, 8, 1), ("ssrc1", 0, 8, 8, 1)]),
    "SOP1": (0xBE800000, 0xFF800000, (8, 8), [SDST, ("ssrc0", 0, 0, 8, 1)]),
    "SOPK": (0xB0000000, 0xF0000000, (23, 5), [SDST, ("simm16", 0, 0, 16, 1)]),
    "SOP2": (0x80000000, 0xC0000000, (23, 7), [SDST, ("ssrc0", 0, 0, 8, 1), ("ssrc1", 0, 8, 8, 1)]),
    "VOP1": (0x7E000000, 0xFE000000, (9, 8), [("vdst", 0, 17, 8, 1), ("src0", 0, 0, 9, 1)]),
    "VOPC": (0x7C000000, 0xFE000000, (17, 8), [("src0", 0, 0, 9, 1), ("vsrc1", 0, 9, 8, 1)]),
    "VOP2": (0x00000000, 0x80000000, (25, 6), [("vdst", 0, 17, 8, 1), ("src0", 0, 0, 9, 1), ("vsrc1", 0, 9, 8, 1)]),
    "VOP3P": (0xD3800000, 0xFF800000, (16, 7), [VDST, *SRCS, ("m0", 0, 8, 8, 1), ("m1", 1, 27, 5, 1)]),
    "VOP3": (0xD0000000, 0xFC000000, (16, 10), [VDST, *SRCS, ("m0", 0, 8, 8, 1), ("m1", 1, 27, 5, 1)]),
    "VOP3B": (
        0xD0000000,
        0xFC000000,
        (16, 10),
        [VDST, ("sdst", 0, 8, 7, 1), *SRCS, ("m0", 0, 15, 1, 1), ("m1", 1, 27, 5, 1)],
    ),
    "SMEM": (
        0xC0000000,
        0xFC000000,
        (18, 8),
        [
            ("sdata", 0, 6, 7, 1),
            ("sbase", 0, 0, 6, 2),
            ("offset", 1, 0, 21, 1),
            ("soffset", 1, 25, 7, 1),
            ("flags", 0, 13, 5, 1),
        ],
    ),
    "DS": (
        0xD8000000,
        0xFC000000,
        (17, 8),
        [
            ("vdst", 1, 24, 8, 1),
            ("addr", 1, 0, 8, 1),
            ("data0", 1, 8, 8, 1),
            ("data1", 1, 16, 8, 1),
            ("offset", 0, 0, 16, 1),
            ("gds", 0, 16, 1, 1),
            ("acc", 0, 25, 1, 1),
        ],
    ),
    "FLAT": (
        0xDC000000,
        0xFC000000,
        (18, 7),
        [
            ("vdst", 1, 24, 8, 1),
            ("addr", 1, 0, 8, 1),
            ("data", 1, 8, 8, 1),
            ("saddr", 1, 16, 7, 1),
            ("offset", 0, 0, 13, 1),
            ("cpol", 0, 16, 2, 1),
            ("sc1", 0, 25, 1, 1),
            ("seg", 0, 13, 3, 1),
            ("acc", 1, 23, 1, 1),
        ],
    ),
    "MUBUF": (
        0xE0000000,
        0xFC000000,
        (18, 7),
        [
            ("vdata", 1, 8, 8, 1),
            ("srsrc", 1, 16, 5, 4),
            ("vaddr", 1, 0, 8, 1),
            ("soffset", 1, 24, 8, 1),
            ("offset", 0, 0, 12, 1),
            ("flags", 0, 12, 6, 1),
            ("acc", 1, 21, 3, 1),
            ("b25", 0, 25, 1, 1),
        ],
    ),
}
ORDER = ["SOPP", "SOPC", "SOP1", "SOPK", "SOP2", "SMEM", "VOP3P", "VOP3", "DS", "FLAT", "MUBUF", "VOP1", "VOPC", "VOP2"]
TWO = {"SMEM", "VOP3P", "VOP3", "VOP3B", "DS", "FLAT", "MUBUF"}
SRC8, SRC9 = {"ssrc0", "ssrc1", "sdst", "sdata", "soffset"}, {"src0", "src1", "src2"}
HEX = {"m0", "m1", "flags", "ctl"}
# what a macro's trailing arguments default to
DEFAULTS = {
    "SOPP": {"simm16": 0},
    "SMEM": {"soffset": 0, "flags": 0x10},
    "VOP3": {"src2": 0, "m0": 0, "m1": 0},
    "VOP3B": {"src2": 0, "m0": 0, "m1": 0},
    "VOP3P": {"src2": 0, "m0": 0x40, "m1": 3},
    "DS": {"offset": 0, "gds": 0, "acc": 0},
    "FLAT": {"offset": 0, "cpol": 0, "sc1": 0, "seg": 4, "acc": 0},
    "MUBUF": {"offset": 0, "flags": 0, "acc": 0, "b25": 0},
}
NOTES = {
    "SMEM": "flags: bits 13..17 (soffset enable, nv, glc, imm)",
    "VOP3": "m0: bits 8..15 (abs, op_sel, clamp); m1: omod, neg",
    "VOP3B": "m0: clamp; m1: omod, neg",
    "VOP3P": "m0: bits 8..15 (neg_hi or cbsz, op_sel or abid, op_sel_hi[2], clamp or acc_cd); "
    "m1: op_sel_hi[1:0], neg_lo or blgp",
    "FLAT": "cpol: sc0 | nt << 1; seg: bits 13..15 (2 = scratch, 4 = global)",
    "MUBUF": "flags: bits 12..17 (offen, idxen, sc0, sc1, lds, nt)",
}
NAMED = dict(enumerate(["R_F05", "R_FN05", "R_F1", "R_FN1", "R_F2", "R_FN2", "R_F4", "R_FN4", "R_INV2PI"], 240))
NAMED |= {106: "S_VCC", 107: "S_VCC_HI", 124: "S_M0", 126: "S_EXEC", 127: "S_EXEC_HI", 253: "S_SCC", 255: "S_LIT32"}


def die(msg):
    sys.exit(f"hsaco2plasm: {msg}")


def flat_images(path):
    """{kernel: descriptor + padding + code} of a code object."""
    d = path.read_bytes()
    if d[:4] != b"\x7fELF":
        die(f"{path}: not a code object")
    relocatable = struct.unpack_from("<H", d, 16)[0] == 1
    (shoff,) = struct.unpack_from("<Q", d, 0x28)
    size, num, strndx = struct.unpack_from("<3H", d, 0x3A)
    sec = [struct.unpack_from("<IIQQQQIIQQ", d, shoff + i * size) for i in range(num)]

    def text(tab, off):
        return d[tab[4] + off : d.index(b"\0", tab[4] + off)].decode()

    names = [text(sec[strndx], s[0]) for s in sec]
    if any(s[1] in (4, 9) and s[5] and "text" in n for n, s in zip(names, sec)):
        die(f"{path}: the code has relocations")
    symtab = sec[names.index(".symtab")]
    syms = {}
    for i in range(symtab[5] // 24):
        n, _, _, shndx, val, sz = struct.unpack_from("<IBBHQQ", d, symtab[4] + 24 * i)
        syms[text(sec[symtab[6]], n)] = (shndx, val, sz)

    def data(sym, n=None):
        i, v, sz = syms[sym]
        off = sec[i][4] + v - (0 if relocatable else sec[i][3])
        return d[off : off + (n or sz)]

    out = {}
    for k in sorted(x[:-3] for x in syms if x.endswith(".kd")):
        kd = bytearray(data(k + ".kd", 64))
        if struct.unpack_from("<I", kd, 4)[0]:
            die(f"{k}: needs scratch")
        struct.pack_into("<q", kd, 16, ENTRY)
        image = bytes(kd) + bytes(ENTRY - 64) + data(k)
        out[k] = image + struct.pack("<I", 0xBF800000) * (-(len(image) // 4) % 64)
    return out


def family(w0):
    for f in ORDER:
        const, mask = FAM[f][:2]
        if w0 & mask == const:
            return f
    return die(f"unknown encoding {w0:08x}")


def third_word(f, w):
    """What follows the instruction's own words: None, "lit", "sdwa" or "dpp"."""
    if f in ("VOP1", "VOP2", "VOPC"):
        if f == "VOP2" and (w >> 25) & 63 in LIT_VOP2:
            return "lit"
        return {LIT: "lit", SDWA: "sdwa", DPP: "dpp"}.get(w & 511)
    if f in ("SOP2", "SOPC"):
        return "lit" if LIT in (w & 255, (w >> 8) & 255) else None
    if f == "SOP1":
        return "lit" if w & 255 == LIT else None
    return "lit" if f == "SOPK" and (w >> 23) & 31 == 20 else None


def split(code):
    """[(byte offset, family, words, third word)]"""
    w = struct.unpack(f"<{len(code) // 4}I", code)
    out, i = [], 0
    while i < len(w):
        f = family(w[i])
        extra = third_word(f, w[i])
        n = (2 if f in TWO else 1) + (extra is not None)
        out.append((4 * i, f, w[i : i + n], extra))
        i += n
    return out


def mnemonics(insts, llvm):
    """llvm-mc's name of every distinct instruction."""
    uniq = sorted({t[2] for t in insts})
    text = "".join("[" + " ".join(f"0x{b:02x}" for b in struct.pack(f"<{len(u)}I", *u)) + "]\n" for u in uniq)
    cmd = [str(llvm / "llvm-mc"), "-disassemble", "-triple=amdgcn-amd-amdhsa", "-mcpu=gfx950"]
    r = subprocess.run(cmd, input=text, capture_output=True, text=True, check=False)
    lines = [x.split()[0] for x in r.stdout.splitlines() if x.strip() and not x.strip().startswith(".")]
    if r.returncode or len(lines) != len(uniq):
        die(f"llvm-mc: {len(lines)} names for {len(uniq)} instructions\n{r.stderr[:800]}")
    return dict(zip(uniq, lines))


def fields(fam, extra):
    """The arguments of an encoder: the family's fields, then what the third word holds."""
    fs = list(FAM[fam][3])
    if extra in ("sdwa", "dpp"):
        fs = [("src0", 1, 0, 8, 1) if a[0] == "src0" else a for a in fs] + [("ctl", 1, 8, 24, 1)]
    if extra == "lit":
        fs.append(("lit", 1, 0, 32, 1))
    return fs


def absent(fam, mn):
    """Fields an instruction does not have; they are 0."""
    if fam in ("DS", "FLAT") and re.search(r"_(load|read)", mn):
        return {"data", "data0", "data1"}
    if fam in ("DS", "FLAT") and re.search(r"_(store|write)", mn):
        return {"vdst"} if "write2" in mn else {"vdst", "data1"}
    return set()


def show(name, v, extra):
    if name == "lit":
        return f"0x{v:08x}"
    if name in HEX:
        return f"0x{v:x}"
    if name == "src0" and extra in ("sdwa", "dpp"):
        return str(v)
    if name in SRC9 and v >= 256:
        return f"R_VSRC({v - 256})"
    if name in SRC8 | SRC9:
        if v in NAMED:
            return NAMED[v]
        if 128 <= v <= 192:
            return f"R_IMM({v - 128})"
        if 193 <= v <= 208:
            return f"R_NEG({v - 192})"
        if 108 <= v < 124:
            return f"S_TTMP({v - 108})"
    return str(v)


def convert(image, names, used):
    """The lines of an image's code; used[macro] = (family, opcode, third word, mnemonic)."""
    insts = split(image[ENTRY:])
    starts = {t[0] for t in insts}
    target = {}
    for o, f, w, _ in insts:
        if f == "SOPP" and (w[0] >> 16) & 127 in BRANCH:
            rel = w[0] & 0xFFFF
            target[o] = o + 4 + 4 * (rel - 65536 if rel > 32767 else rel)
            if target[o] not in starts:
                die(f"branch at {o:#x} into the middle of an instruction")
    label = {t: f".L{i}" for i, t in enumerate(sorted(set(target.values())))}
    lines = []
    for o, f, w, extra in insts:
        if o in label:
            lines.append(label[o] + ":")
        mn = names[w]
        fam = "VOP3B" if f == "VOP3" and SDST_VOP3.match(mn) else f
        const, _, (lo, width), _ = FAM[fam]
        op = (w[0] >> lo) & ((1 << width) - 1)
        fs = fields(fam, extra)
        vals = [(w[wd] >> b) & ((1 << n) - 1) for _, wd, b, n, _ in fs]
        back = [const | op << lo | {"sdwa": SDWA, "dpp": DPP}.get(extra, 0)] + [0] * (len(w) - 1)
        for v, (_, wd, b, _, _) in zip(vals, fs):
            back[wd] |= v << b
        if tuple(back) != w:
            die(f"{mn} at {o:#x}: unknown bits {[f'{a ^ b:08x}' for a, b in zip(back, w)]}")
        macro = "C4X_" + mn.upper()
        if extra == "lit" and not mn.startswith(LIT_ALWAYS):
            macro += "_LIT"
        if o in target:
            args = [label[target[o]]]
        else:
            gone, dflt = absent(fam, mn), {} if extra else DEFAULTS.get(fam, {})
            if any(v for v, a in zip(vals, fs) if a[0] in gone):
                die(f"{mn} at {o:#x}: sets a field it does not have")
            have = [(a[0], v, show(a[0], v * a[4], extra)) for v, a in zip(vals, fs) if a[0] not in gone]
            while len(have) > 1 and dflt.get(have[-1][0], -1) == have[-1][1]:
                have.pop()
            args = [x[2] for x in have]
        spec = (fam, op, extra, mn)
        if used.setdefault(macro, spec) != spec:
            die(f"{macro}: two encodings")
        lines.append(f"    {macro} " + ", ".join(args))
    return lines


def encoder(fam, extra):
    """(name, text) of a format's encoder macro."""
    const, _, (lo, _), _ = FAM[fam]
    const |= {"sdwa": SDWA, "dpp": DPP}.get(extra, 0)
    fs = fields(fam, extra)
    words = [[f"0x{const:08X}", f"((%1) << {lo})"]] + [[] for _ in range((fam in TWO) + (extra is not None))]
    for i, (_, wd, b, n, s) in enumerate(fs, 2):
        a = f"(%{i})" if s == 1 else f"((%{i}) / {s})"
        words[wd].append(f"(({a} & 0x{(1 << n) - 1:X}) << {b})" if b else f"({a} & 0x{(1 << n) - 1:X})")
    name = f"C4X_ENC_{fam}" + (f"_{extra.upper()}" if extra else "")
    note = f"  ({NOTES[fam]})" if fam in NOTES else ""
    body = "\n".join("    dd " + " | ".join(w) for w in words)
    return name, f"%macro {name} {len(fs) + 1} ; op, {', '.join(f[0] for f in fs)}{note}\n{body}\n%endmacro\n"


def macro_text(m, spec):
    fam, op, extra, mn = spec
    if fam == "SOPP" and op in BRANCH:
        return f"%macro {m} 1 ; label\n    C4_SOPP_BR 0x{op:02X}, %1\n%endmacro\n"
    fs, gone = [f[0] for f in fields(fam, extra)], absent(fam, mn)
    dflt = {} if extra else DEFAULTS.get(fam, {})
    have = [a for a in fs if a not in gone]
    need = len(have)
    while need > 1 and have[need - 1] in dflt:
        need -= 1
    opt = [f"0x{dflt[a]:x}" if a in HEX else str(dflt[a]) for a in have[need:]]
    count = f"{need}-{len(have)} {', '.join(opt)}" if opt else str(need)
    args = ", ".join("0" if a in gone else f"%{have.index(a) + 1}" for a in fs)
    return f"%macro {m} {count} ; {', '.join(have)}\n    {encoder(fam, extra)[0]} 0x{op:X}, {args}\n%endmacro\n"


def write_inc(path, used):
    """Adds the macros of `used` and their encoders to the include."""
    old = path.read_text() if path.exists() else ""
    have = {m[1]: m[0] for m in re.finditer(r"^%macro (C4X_\w+) .*?^%endmacro\n", old, re.DOTALL | re.MULTILINE)}
    for m, spec in used.items():
        new = [(m, macro_text(m, spec))]
        if not (spec[0] == "SOPP" and spec[1] in BRANCH):
            new.append(encoder(spec[0], spec[2]))
        for name, text in new:
            if have.setdefault(name, text) != text:
                die(f"{path}: {name} is defined differently")
    enc = "\n".join(have[m] for m in sorted(have) if m.startswith("C4X_ENC_"))
    ins = "\n".join(have[m] for m in sorted(have) if not m.startswith("C4X_ENC_"))
    path.write_text(f"""; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; toolchain/isa/{path.name} - gfx950 instruction macros of compiled kernels
;
; Written by arch/gfx950/tools/hsaco2plasm.py: import the kernels again rather than edit it.
; One C4X_<MNEMONIC> macro per instruction, named as in LLVM's assembler, on top of one
; C4X_ENC_<format> encoder per format. Sources take the R_* and S_* names of cdna4_gfx950.inc.
; ============================================================================

%ifndef CDNA4_GFX950_EXT_INC
%define CDNA4_GFX950_EXT_INC
%include "cdna4_gfx950.inc"

{enc}
{ins}
%endif
""")


def descriptor(image):
    lds, priv, karg, _ = struct.unpack_from("<4I", image, 0)
    r3, r1, r2 = struct.unpack_from("<3I", image, 44)
    props, preload = struct.unpack_from("<2H", image, 56)
    if image[24:44] != bytes(20) or image[60:64] != bytes(4) or image[64:ENTRY] != bytes(ENTRY - 64):
        die("descriptor: unknown fields")
    sizes = f"{lds}, {priv}, {karg}, 0"
    return f"""    dd {sizes:<36}; LDS, scratch and kernarg bytes
    dq {ENTRY}
    times 20 db 0
    dd 0x{r3:08x}, 0x{r1:08x}, 0x{r2:08x}  ; compute_pgm_rsrc3, 1, 2
    dw 0x{props:04x}, {preload}
    dd 0
    times (256 - 64) db 0"""


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--inc", type=Path, required=True)
    ap.add_argument("--llvm", type=Path, default=Path("/opt/rocm/llvm/bin"))
    ap.add_argument("--nasm", default="nasm")
    ap.add_argument("co", type=Path, nargs="+", metavar="CODE_OBJECT")
    a = ap.parse_args()
    a.out.mkdir(parents=True, exist_ok=True)
    images, source = {}, {}
    for p in a.co:
        src = next((f.name for f in sorted(a.out.glob(p.stem + ".*"))), p.name)
        for k, im in flat_images(p).items():
            images[k], source[k] = im, src
    names = mnemonics([t for im in images.values() for t in split(im[ENTRY:])], a.llvm)
    used = {}
    code = {k: convert(im, names, used) for k, im in images.items()}
    write_inc(a.inc, used)
    isa = Path(__file__).resolve().parents[3] / "toolchain/isa"
    for k, im in images.items():
        f = a.out / f"k_{k}.asm"
        head = (
            "; Copyright (C) 2026 Advanced Micro Devices, Inc.\n; SPDX-License-Identifier: MIT\n;\n"
            f"; k_{k}.asm - {source[k]}, compiled and imported by arch/gfx950/tools/hsaco2plasm.py\n"
        )
        if f.exists():
            old = f.read_text().split("\n")
            head = "\n".join(old[: next(i for i, x in enumerate(old) if not x.startswith(";"))]) + "\n"
        text = "\n".join(code[k])
        f.write_text(f'{head}bits 64\n%include "{a.inc.name}"\n\n{descriptor(im)}\n\n{text}\n')
        with tempfile.TemporaryDirectory() as t:
            inc = [f"-I{a.inc.resolve().parent}/", f"-I{isa}/"]
            cmd = [a.nasm, "-f", "bin", "-Wall", "-Werror", *inc, str(f), "-o", f"{t}/image"]
            r = subprocess.run(cmd, capture_output=True, text=True, check=False)
            if r.returncode:
                die(f"{f}: {r.stderr[:1500]}")
            if Path(f"{t}/image").read_bytes() != im:
                die(f"{f}: NASM's output differs from the compiled kernel")
        print(f"{f}: {len(im)} bytes, {sum(not x.startswith('.') for x in code[k])} instructions, identical")


if __name__ == "__main__":
    main()
