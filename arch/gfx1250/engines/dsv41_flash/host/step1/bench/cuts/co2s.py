# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Code object -> one readable assembly source, and the proof that it assembles back to the same bytes.

co2s.py IN.hsaco OUT.s [--name body_0] [--title TEXT] [--lds BYTES] [--stages STAGES.json]
Writes OUT.s, assembles it to OUT.co and compares .text, .rodata (descriptor), the entry offset and the program header sizes.
Exit code 0 only if everything is equal. An instruction that the assembler would encode in another way is written as .long
with its text behind it (they are counted)."""

import argparse
import json
import os
import re
import struct
import subprocess
import sys
from pathlib import Path

BIN = str(Path(os.environ.get("ROCM", "/opt/rocm")) / "llvm/bin") + "/"
CPU = "gfx1250"
ARGS = {
    0: "recv0  receive buffer of rank 0",
    8: "recv1",
    16: "recv2",
    24: "recv3",
    32: "cnt    step counters, zero before every launch",
    40: "scale  attention scale (float)",
    48: "fp     table of pointers",
    56: "tp     table of the head / sampling part",
    64: "lo     first layer",
    68: "hi     end layer",
    72: "rot    rotation of the group numbers",
}


def sections(b):
    (o,) = struct.unpack_from("<Q", b, 0x28)
    n, ix = struct.unpack_from("<HH", b, 0x3C)
    sh = [struct.unpack_from("<IIQQQQIIQQ", b, o + 64 * i) for i in range(n)]
    st = sh[ix][4]
    r = {}
    for s in sh:
        r[b[st + s[0] : b.index(b"\0", st + s[0])].decode()] = {
            "type": s[1],
            "addr": s[3],
            "off": s[4],
            "size": s[5],
            "data": b"" if s[1] == 8 else b[s[4] : s[4] + s[5]],
        }
    return r


def loads(b):
    (po,) = struct.unpack_from("<Q", b, 32)
    (n,) = struct.unpack_from("<H", b, 56)
    return [
        (fl, v, fs, m)
        for t, fl, o, v, p, fs, m, a in (struct.unpack_from("<IIQQQQQQ", b, po + 56 * i) for i in range(n))
        if t == 1
    ]


def run(*a, **k):
    return subprocess.run([str(x) for x in a], capture_output=True, text=True, check=k.pop("check", False), **k)


def disasm(f, base):
    I = []
    for l in run(BIN + "llvm-objdump", "-d", "-j", ".text", f).stdout.splitlines():
        m = re.match(r"\s+(\S.*?)\s*// ([0-9A-F]{12}): ((?:[0-9A-F]{8} ?)+)(?:<.*>)?\s*$", l)
        if m:
            I.append([int(m[2], 16) - base, m[1], [int(x, 16) for x in m[3].split()]])
    return I


def convert(I):
    """Branch targets and address calculations become labels. Returns text per instruction and the label map."""
    at = {x[0]: i for i, x in enumerate(I)}
    T = [x[1] for x in I]
    L = {}

    def lab(a, why):
        assert a in at, ("target is not an instruction", hex(a))
        L.setdefault(a, set()).add(why)
        return f".L_{a:05x}"

    for i, (a, t, w) in enumerate(I):
        op = t.split()[0]
        if re.match(r"s_(c?branch)", op):
            s = w[0] & 0xFFFF
            s -= (s & 0x8000) << 1
            T[i] = f"{op} {lab(a + 4 + 4 * s, 'branch')}"
        m = re.match(r"s_get_pc_i64 s\[(\d+):(\d+)\]", t)
        if m:  # long jump: pc + 64-bit constant
            lo, hi = m[1], m[2]
            n = I[i + 1 : i + 4]
            x = re.fullmatch(rf"s_add_co_u32 s{lo}, s{lo}, (\S+)", n[0][1]) if len(n) == 3 else None
            if x:
                y = re.fullmatch(rf"s_add_co_ci_u32 s{hi}, s{hi}, (\S+)", n[1][1])
                assert y and n[2][1] == f"s_set_pc_i64 s[{lo}:{hi}]", n
                d = n[0][2][1] | (n[1][2][1] << 32)
                d -= (d >> 63) << 64
                pc = a + 4
                g = lab(pc + d, "long jump")
                L.setdefault(pc, set())
                T[i + 1] = f"s_add_co_u32 s{lo}, s{lo}, ({g}-.L_{pc:05x})&0xffffffff"
                T[i + 2] = f"s_add_co_ci_u32 s{hi}, s{hi}, ({g}-.L_{pc:05x})>>32"
    return T, L


def descriptor(b, f, name):
    """The descriptor as assembler directives, from the disassembler; its unset fields are left at their defaults."""
    o = run(BIN + "llvm-objdump", "-d", "-j", ".rodata", f).stdout
    k = o[o.index(".amdhsa_kernel") : o.index(".end_amdhsa_kernel")].splitlines()[1:]
    out = []
    for l in k:
        l = l.strip()
        if not l or l.startswith(";"):
            m = re.match(r"; (\w+) (\d+)$", l)
            if m and int(m[2]):
                sys.exit(f"descriptor field {m[1]} = {m[2]} has no directive")
            continue
        out.append("    " + l)
    return out


def metadata(f, old, name):
    o = run(BIN + "llvm-readelf", "--notes", f).stdout
    y = o[o.index("---") : o.rindex("...")] if "..." in o[o.index("---") :] else o[o.index("---") :]
    y = re.sub(r"\n\s*$", "", y)
    return re.sub(rf"\b{re.escape(old)}\b", name, y).splitlines()[1:]


def emit(I, T, L, raw, A, f, b, S, old):
    tx = S[".text"]
    code = next((a for a, t, _ in I if t == "s_code_end"), tx["size"])
    pad = [x for x in I if x[0] >= code]
    assert all(x[1] == "s_code_end" for x in pad)
    kd = S[".rodata"]["data"]
    lds, scr, ka = struct.unpack_from("<III", kd, 0)
    st = json.loads(Path(A.stages).read_text()) if A.stages else {}
    st = {int(k): v for k, v in st.items()}
    o = [
        f"// {A.title}",
        f"// Code {code:,} B, {len(I) - len(pad):,} instructions. Kernel arguments {ka} B, fixed LDS {lds} B, scratch {scr} B a lane.",
    ]
    if A.lds:
        o.append(f"// Launch: 256 groups x 512 threads, clusters of 16 groups, {A.lds:,} B of dynamic LDS.")
    o += [
        f"// Assemble: clang -target amdgcn-amd-amdhsa -mcpu={CPU} -mcode-object-version=6 -nogpulib -fno-rtlib-add-rpath -x assembler IN.s -o OUT.co",
        "// Labels are the code offsets of the first build. The offsets of s_prefetch_inst_pc_rel are plain distances: after a change of",
        "// the code size, check that the farthest prefetch still ends inside the loaded image.",
    ]
    if ka == 76:
        o += ["//", "// Arguments:"] + [f"//   +{k:<3d} {v}" for k, v in ARGS.items()]
    o += [
        "",
        f'    .amdgcn_target "amdgcn-amd-amdhsa--{CPU}"',
        "    .amdhsa_code_object_version 6" if b[8] == 4 else "",
        "    .text",
        f"    .globl {A.name}",
        "    .p2align 8",
        f"    .type {A.name},@function",
        f"{A.name}:",
    ]
    run_ = {}
    i = 0  # runs of s_nop 0 with no label inside: an alignment, or a block of them
    while i < len(I):
        j = i
        while j < len(I) and I[j][1] == "s_nop 0" and (j == i or I[j][0] not in L):
            j += 1
        if j > i:
            e = I[j][0]
            if e % 256 == 0 and j - i < 64:
                run_[i] = (j, "    .p2align 8    // keep the code behind it on a 256 B line")
            elif j - i > 4:
                run_[i] = (j, f"    .fill {j - i}, 4, 0xbf800000    // {j - i} x s_nop 0")
        i = max(j, i + 1)
    skip = 0
    for i, (a, t, w) in enumerate(I):
        if a >= code:
            break
        if i < skip:
            continue
        if a in st:
            o += st[a]
        if a in L:
            o.append(f".L_{a:05x}:")
        if i in run_:
            skip = run_[i][0]
            o.append(run_[i][1])
            continue
        o.append("    .long " + ", ".join(f"0x{x:08x}" for x in w) + f"    // {t}" if i in raw else "    " + T[i])
    if code in L:
        o.append(f".L_{code:05x}:")
    o += [".L_end:", f"    .size {A.name}, .L_end-{A.name}"]
    if pad:
        o += [
            "// padding behind the code, so that the instruction fetch never leaves the image",
            f"    .fill {len(pad)}, 4, 0x{pad[0][2][0]:08x}    // s_code_end",
        ]
    o += (
        ["", "    .rodata", "    .p2align 6", f"    .amdhsa_kernel {A.name}"]
        + descriptor(b, f, A.name)
        + [
            "    .end_amdhsa_kernel",
            f"    .protected {A.name}   // (behind the descriptor: the .kd symbol keeps the default visibility)",
            "",
            "    .amdgpu_metadata",
            "---",
        ]
        + metadata(f, old, A.name)
        + ["...", "    .end_amdgpu_metadata"]
    )
    return "\n".join(x for x in o if x is not None) + "\n"


def assemble(s, co):
    return run(
        BIN + "clang",
        "-target",
        "amdgcn-amd-amdhsa",
        f"-mcpu={CPU}",
        "-mcode-object-version=6",
        "-nogpulib",
        "-fno-rtlib-add-rpath",
        "-x",
        "assembler",
        s,
        "-o",
        co,
    )


def main():
    p = argparse.ArgumentParser()
    p.add_argument("src")
    p.add_argument("out")
    p.add_argument("--name", default="body_0")
    p.add_argument("--title", default="Decode step kernel for gfx1250")
    p.add_argument("--lds", type=int, default=0)
    p.add_argument("--stages")
    A = p.parse_args()
    b = Path(A.src).read_bytes()
    S = sections(b)
    tx = S[".text"]
    I = disasm(A.src, tx["addr"])
    assert b"".join(struct.pack("<I", x) for i in I for x in i[2]) == tx["data"], "the disassembly does not cover .text"
    old = re.search(r"\.name:\s+(\S+)", run(BIN + "llvm-readelf", "--notes", A.src).stdout)[1]
    T, L = convert(I)
    raw = set()
    co = str(Path(A.out).with_suffix(".co"))
    for rnd in range(6):
        Path(A.out).write_text(emit(I, T, L, raw, A, A.src, b, S, old))
        r = assemble(A.out, co)
        lines = Path(A.out).read_text().splitlines()
        # line number -> instruction
        n = 0
        ln = {}
        go = False
        for q, l in enumerate(lines, 1):
            if l == f"{A.name}:":
                go = True
            elif l == ".L_end:":
                break
            elif go and l.startswith("    ") and not l.startswith(("    .p2align", "    .fill")):
                ln[q] = l
        bad = set()
        for m in re.finditer(r":(\d+):\d+: error: (.*)", r.stderr):
            q = int(m[1])
            if q not in ln:
                sys.exit(f"line {q}: {lines[q - 1]}: {m[2]}")
            bad |= {i for i, t in enumerate(T) if "    " + t == ln[q]}
            print("no encoding:", lines[q - 1].strip(), "|", m[2])
        if r.returncode and not bad:
            sys.exit(r.stderr[:2000])
        if not bad:
            N = disasm(co, sections(Path(co).read_bytes())[".text"]["addr"])
            d = 0
            for i, (x, y) in enumerate(zip(I, N)):  # sizes can differ: compare one instruction at a time, in order
                if x[2] != y[2] and i not in raw:
                    rel = re.match(r"s_c?branch|s_add_co(_ci)?_u32", x[1]) and len(x[2]) == len(y[2])
                    if not rel:
                        bad.add(i)
                    if d < 12:
                        print(
                            f"other encoding at {x[0]:05x}: {x[1]}  {['%08x' % k for k in x[2]]} -> {y[1]} {['%08x' % k for k in y[2]]}"
                        )
                        d += 1
                    if x[1].split()[0] != y[1].split()[0]:
                        break
        if not bad:
            break
        raw |= bad
    n = Path(co).read_bytes()
    R = sections(n)
    ok = True

    def chk(what, v):
        nonlocal ok
        ok &= bool(v)
        print(f"  {what:44s} {'same' if v else 'DIFFERENT'}")

    print(f"{A.src} -> {A.out}: {len(I)} instructions, {len(L)} labels, {len(raw)} as .long")
    chk(".text bytes", R[".text"]["data"] == tx["data"])
    x, y = S[".rodata"]["data"], R[".rodata"]["data"]
    chk(".rodata (descriptor) bytes", x == y)
    if x != y:
        print("   old", x.hex(), "\n   new", y.hex())
    chk("ELF flags and ABI version", b[8] == n[8] and b[48:52] == n[48:52])
    chk("loaded segments (flags, address, sizes)", loads(b) == loads(n))
    if loads(b) != loads(n):
        print("   ", loads(b), "\n   ", loads(n))
    print(
        "  .note bytes",
        ".. same"
        if S[".note"]["data"].replace(old.encode(), A.name.encode()) == R[".note"]["data"]
        else ".. differ (metadata text only)",
    )
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
