# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Regenerate the hand-written MoE expert GEMMs (gen_moe_ksp.py) and the IOD probe (iod_probe.hip) as plasm macro assembly.

    python3 build_moe_ksp.py   # -> ergo_asm_moe_{up,dn}.{asm,inc}, ergo_asm_iod_{drain,probe,classify,swap}.{asm,inc},
                               #    ergo_asm_moe_ext.inc, ergo_asm_moe_{up,dn}_{sx,px,sxp,pxp}.{asm,inc},
                               #    ergo_asm_moe_up_{sxg,sxpg,sxf}, ergo_asm_moe_dn_sxpt (frozen serve chain, README.md "Serve MoE chain")

The shipped GEMMs are AID-aware (AID=1: W in the aid_pack.py layout, tiles of even experts first, kernarg wphase =
the chunk-phase mask of W from the iod_* kernels; README "AID-aware W layout and item mapping"). The same
configurations without AID=1 (plain packed W, any tile order, wphase ignored) are built as reference images only,
into ../build/asm_moe_ksp/plain/ (moe_ksp_test.py --ab times both).
The expert-permuted images of the first serve integration (EPERM=1 _sv, --eperm _pf) are retired (moe_archive MANIFEST.md);
the prefill images are plasm assembly straight from gen_moe_pf.py + g1250_hazard_fix.py, not through LLVM.
Column-split images (W and WS in separate AID-aware regions of one buffer, 128-column block nb of every expert homed on
AID (nb >> 1) & 1, no expert permutation, zero padding: aid_pack.py cs_offsets, host packer mode 3, kernarg ws = w +
2^30): ergo_asm_moe_{up,dn}_sx (the shipped configurations + gen_moe_ksp.py SX=1 CS=1) and ergo_asm_moe_{up,dn}_px
(gen_moe_pf.py --bk128 --aid --sx --cs), both as barrier-free pairs (BF / XSL, up QG, down TTC: see gen_moe_ksp.py;
--bf --xsl: see gen_moe_pf.py), and the same without the barrier-free options as "plain" pairs for queue-B steps
(shared expert on the second queue: the persistent barrier-free down would starve it): ergo_asm_moe_{up,dn}_sxp and
ergo_asm_moe_{up,dn}_pxp (inter scales in the non-XSL layout: an up and a down are always used as a pair of one kind).

Steps, per kernel: gen_moe_ksp.py (GEMMs) / hipcc -S (probe) -> LLVM .s -> clang/ld.lld code object (the object
the kernels were tuned and validated as) -> gluon2plasm/hsaco2plasm.py (flat image + dd listing, NASM parity) ->
gluon2plasm/plasm_asm.py (G1250_* macro assembly). The macro include is written next to the kernels as
ergo_asm_moe_ext.inc (same generator as toolchain/isa/gfx1250_ext.inc, own include guard), so regenerating
the Gluon kernels (gluon/regen.sh) does not touch these and vice versa. Finally every .asm is reassembled
with NASM and compared byte for byte with the code object's image.
Env: LLVM (bin dir with clang, ld.lld, llvm-objdump; default /opt/rocm/llvm/bin), HIPCC (default /opt/rocm/bin/hipcc).
"""

import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

E = Path(__file__).resolve().parent
ROOT = E.parents[5]
TOOLS = ROOT / "arch/gfx1250/tools/gluon2plasm"
ISA = ROOT / "toolchain/isa"
LLVM = Path(os.environ.get("LLVM", "/opt/rocm/llvm/bin"))
HIPCC = os.environ.get("HIPCC", "/opt/rocm/bin/hipcc")
W = E.parent / "build" / "asm_moe_ksp"

sys.path.insert(0, str(ROOT / "tools"))
from license_headers import COPYRIGHT, HAS_SPDX, SPDX  # noqa: E402


def licensed(text):
    """Prepend the AMD copyright + SPDX lines (tools/license_headers.py) to a generated ';' file. No blank line in
    between, so they stay part of the file's header comment (ci/check_comment_slop.py budgets that one separately)."""
    return text if HAS_SPDX.search(text[:2000]) else f"; {COPYRIGHT}\n; {SPDX}\n" + text


# The shipped GEMM configurations (MI455X 2026-12-22; results in ../README.md)
KERNELS = {
    "ergo_asm_moe_up": ("moe_up_ksp3", "PK=1 BK=128 BURST=1 PRE=1 WTH=NT NS=4 AID=1"),
    "ergo_asm_moe_dn": ("moe_dn_ksp", "PK=1 BK=128 PRE=1 WTH=NT NS=4 CNT=1 DSKIP=1 MSKIP=1 MZERO=0 DN=1 AID=1"),
}
_BASE = list(KERNELS.items())
# column-split W / WS layout (aid_pack.py cs_offsets, packer mode 3, no expert permutation): the shipped kernels + SX=1
# CS=1, as barrier-free pairs (BF=1: the down waits for the up's per-tile flags, XSL=1: inter scales
# [tile][block][32 rows][4 B]; up QG=1: it waits for the fused quant + gather kernel's row-ready flags; down TTC=1:
# live-row counts from TileTok; up ROLL=2 / down ONEB=1: rolled K loop / one item body, 14 / 13 KB of code instead of
# 40 / 24 KB, same output bit for bit; gen_moe_ksp.py) and as plain pairs _sxp (no BF / XSL / QG / TTC: queue-B steps)
_SXF = {"ergo_asm_moe_up": " BF=1 XSL=1 QG=1 ROLL=2", "ergo_asm_moe_dn": " BF=1 XSL=1 TTC=1 ONEB=1"}
KERNELS.update({f"{n}_sx": (sym, f"{cfg} SX=1 CS=1{_SXF[n]}") for n, (sym, cfg) in _BASE})
_ROLLF = {"ergo_asm_moe_up": " ROLL=2", "ergo_asm_moe_dn": " ONEB=1"}  # the plain pairs rolled as well (I-cache)
KERNELS.update({f"{n}_sxp": (sym, f"{cfg} SX=1 CS=1{_ROLLF[n]}") for n, (sym, cfg) in _BASE})
# gather ups (GX=1, the frozen serve chain, README.md "Serve MoE chain"): the up reads the un-gathered MXFP8 X (B3t, token order) itself, row r of
# tile t = token TileTok[BM t + r] (pad rows: row n_x_rows, kept X = 0 / XS = 0x7F), so no gather / fused quant + gather
# kernel runs. _sxg = the _sx up (BF flags) without QG; _sxpg = the plain _sxp up; _sxpt = the plain _sxp down counting
# live rows from TileTok (TTC; no atcnt without the gather kernel); _sxf = 16-row tiles (Gluon m16 tile lists and inter
# layout), BF flag words = the Gluon m16 df down's ready words F[4 (tile 32 + block) + wave] (serve: M <= 64, with the
# iodc m16 down, gen/gen_moe_iodc.py)
_UPB, _DNB = KERNELS["ergo_asm_moe_up"][1], KERNELS["ergo_asm_moe_dn"][1]
KERNELS.update({
    "ergo_asm_moe_up_sxg": ("moe_up_ksp3", f"{_UPB} SX=1 CS=1 BF=1 XSL=1 ROLL=2 GX=1"),
    "ergo_asm_moe_up_sxpg": ("moe_up_ksp3", f"{_UPB} SX=1 CS=1 ROLL=2 GX=1"),
    "ergo_asm_moe_dn_sxpt": ("moe_dn_ksp", f"{_DNB} SX=1 CS=1 ONEB=1 TTC=1"),
    "ergo_asm_moe_up_sxf": ("moe_up_ksp3", f"{_UPB} SX=1 CS=1 ROLL=2 GX=1 BM=16 BF=1"),
})
# prefill tier (gen_moe_pf.py): name -> (kind, flags); _px = column-split layout, barrier-free pair (--bf, --xsl);
# _pxp = the same without --bf / --xsl (queue-B steps)
PF_KERNELS = {f"ergo_asm_moe_{k}_px": (k, "--bk128 --aid --sx --cs --bf --xsl") for k in ("up", "dn")}
PF_KERNELS.update({f"ergo_asm_moe_{k}_pxp": (k, "--bk128 --aid --sx --cs") for k in ("up", "dn")})
# kernarg names (UpArgs layout; down reuses it: Y = bf16 out, X/XS = inter/inter_s, YS and WS unused)
KARGS = ["y", "ys", "x", "xs", "w", "ws", "tilee", "tiletok", "meta", "max_tiles", "n_x_rows", "wphase", "g", "tilecnt"]


def karg_names(cfg):
    """Explicit kernarg names of a gen_moe_ksp.py configuration (the up has no TileCnt slot; BF adds flags / epoch at
    +104 / +112, QG ready at +120)."""
    f = cfg.split()
    names = KARGS if "DN=1" in f or "CNT=1" in f else KARGS[:13]
    if "BF=1" in f:
        names = names + ["flags", "epoch"] + (["ready"] if "QG=1" in f else [])
    return names
# IOD probe kernels: name -> (iod_probe.hip section K, symbol, kernarg names)
PROBES = {
    "ergo_asm_iod_drain": (1, "iod_drain", ["junk", "n", "sink", "stride"]),
    "ergo_asm_iod_probe": (2, "iod_probe", ["base", "npages", "line", "lat", "vx"]),
    "ergo_asm_iod_classify": (3, "iod_classify", ["lat0", "lat1", "vx", "npages", "mask", "agree"]),
    "ergo_asm_iod_swap": (4, "iod_swap", ["base", "nbytes", "mask", "stride"]),
}


def run(cmd, **kw):
    subprocess.run([str(c) for c in cmd], check=True, **kw)


def kernargs(md, names):
    """[(offset, size, kind)] of the explicit kernargs in the .amdgpu_metadata text (flow or block YAML)."""
    flat = " ".join(md.split())
    args = [
        (int(a), int(b), k) for a, b, k in re.findall(r"\.offset: (\d+),? \.size: (\d+),? \.value_kind: (\w+)", flat)
    ]
    args = [x for x in args if not x[2].startswith("hidden_")]
    return args[: len(names)]


def build_one(name, sym, tag, names, make_s, W=W):
    s, o, co = W / f"{name}.s", W / f"{name}.o", W / f"{name}.hsaco"
    make_s(s)
    run([LLVM / "clang", "-x", "assembler", "-target", "amdgcn-amd-amdhsa", "-mcpu=gfx1250", "-c", s, "-o", o])
    run([LLVM / "ld.lld", "-shared", o, "-o", co])
    md = re.search(r"\.amdgpu_metadata(.*?)\.end_amdgpu_metadata", s.read_text(), re.DOTALL).group(1)
    args = kernargs(md, names)
    names = names[: len(args)]  # the up config has no TileCnt slot
    end = args[-1][0] + args[-1][1]
    scal = dict(re.findall(r"^\s+\.(\w+):\s+(\d+)\s*$", md, re.MULTILINE))
    meta = {
        "name": sym,
        "tag": tag,
        "block_size": int(scal.get("max_flat_workgroup_size", 128)),
        "shared": int(scal["group_segment_fixed_size"]),
        "meta": {"vgpr_count": scal["vgpr_count"], "sgpr_count": scal["sgpr_count"], "private_segment_fixed_size": "0"},
        # hsaco2plasm names the kernargs from the signature plus Triton's two scratch pointers: add them as
        # zero-size placeholders past the end and drop their lines below
        "kernargs": [[n, off, sz, k] for n, (off, sz, k) in zip(names, args)]
        + [["global_scratch", end, 0, "x"], ["profile_scratch", end, 0, "x"]],
        "signature": {n: ("*u8" if k == "global_buffer" else f"i{8 * sz}") for n, (off, sz, k) in zip(names, args)},
        "constexprs": {"cfg": tag},
    }
    (W / f"{name}.json").write_text(json.dumps(meta, indent=1))
    run(
        [
            sys.executable,
            TOOLS / "hsaco2plasm.py",
            name,
            "--build",
            W,
            "--out",
            W / "plasm",
            "--objdump",
            LLVM / "llvm-objdump",
        ],
        stdout=subprocess.DEVNULL,
    )
    p = W / "plasm"
    (p / f"{name}.asm").rename(p / f"{name}.dd.asm")
    run(["nasm", "-f", "bin", "-o", p / f"{name}.nasm.bin", p / f"{name}.dd.asm"])
    if (p / f"{name}.bin").read_bytes() != (p / f"{name}.nasm.bin").read_bytes():
        raise SystemExit(f"{name}: dd listing does not reassemble")
    for f in (p / f"{name}.inc", p / f"{name}.dd.asm"):
        f.write_text("".join(ln for ln in f.read_text().splitlines(True) if "_scratch" not in ln.lower()))


def gen_s(cfg):
    return lambda s: run([sys.executable, E / "gen_moe_ksp.py", f"OUT={s}"] + cfg.split(), stdout=subprocess.DEVNULL)


def hip_s(k):
    return lambda s: run(
        [HIPCC, "--offload-arch=gfx1250", "--cuda-device-only", "-O3", "-S", f"-DK={k}", E / "iod_probe.hip", "-o", s],
        stderr=subprocess.DEVNULL,
    )


def build_plain():
    """AID-unaware reference images (same kernargs and LDS as the shipped ones) -> W/plain/<name>.bin."""
    q = W / "plain"
    (q / "plasm").mkdir(parents=True)
    for name, (sym, cfg) in KERNELS.items():
        if name not in dict(_BASE):  # same kernels as the shipped ones without AID
            continue
        c = cfg.replace(" AID=1", "")
        build_one(name, sym, f"gen_moe_ksp.py {c}", karg_names(c), gen_s(c), q)
        shutil.copy(q / "plasm" / f"{name}.bin", q / f"{name}.bin")
        lds = re.search(r"%define\s+\w+_LDS\s+(\d+)", (q / "plasm" / f"{name}.inc").read_text()).group(1)
        assert lds == re.search(r"%define\s+\w+_LDS\s+(\d+)", (E / f"{name}.inc").read_text()).group(1)
        print(f"{name}: plain reference image {q / (name + '.bin')}")


def build_pf():
    """gen_moe_pf.py -> g1250_hazard_fix.py (until clean) -> ergo_asm_moe_{up,dn}_{px,pxp}.{asm,inc}; NASM image checked."""
    q = W / "pf"
    q.mkdir(parents=True)
    fix = ROOT / "toolchain/verify/g1250_hazard_fix.py"
    for name, (kind, flags) in PF_KERNELS.items():
        run([sys.executable, E / "gen_moe_pf.py", q, name, kind] + flags.split(), stdout=subprocess.DEVNULL)
        run([sys.executable, fix, q / f"{name}.asm", "--", f"-I{ISA}/"], stdout=subprocess.DEVNULL)
        r = subprocess.run([sys.executable, fix, "--dry-run", q / f"{name}.asm", "--", f"-I{ISA}/"],
                           capture_output=True, text=True, check=True)
        if " 0 hazards" not in r.stdout + r.stderr:
            raise SystemExit(f"{name}: hazards left after g1250_hazard_fix.py")
        run(["nasm", f"-I{ISA}/", "-Wall", "-Werror", "-f", "bin", q / f"{name}.asm", "-o", q / f"{name}.bin"])
        a = (q / f"{name}.asm").read_text().replace("(tep4/asm/gen_moe_pf.py)", f"(gen_moe_pf.py {kind} {flags}, build_moe_ksp.py)")
        (E / f"{name}.asm").write_text(licensed(a))
        (E / f"{name}.inc").write_text(licensed((q / f"{name}.inc").read_text()))
        out = W / f"{name}.bin"
        run(["nasm", f"-I{E}/", f"-I{ISA}/", "-Wall", "-Werror", "-f", "bin", E / f"{name}.asm", "-o", out])
        if out.read_bytes() != (q / f"{name}.bin").read_bytes():
            raise SystemExit(f"{name}: hosted assembly differs from the generator's image")
        print(f"{name}: {out.stat().st_size} B image (gen_moe_pf.py {kind} {flags})")


def main():
    shutil.rmtree(W, ignore_errors=True)
    (W / "plasm").mkdir(parents=True)
    tags = {}
    for name, (sym, cfg) in KERNELS.items():
        tags[name] = (sym, f"gen_moe_ksp.py {cfg}")
        build_one(name, sym, tags[name][1], karg_names(cfg), gen_s(cfg))
    for name, (k, sym, names) in PROBES.items():
        tags[name] = (sym, f"iod_probe.hip K={k}")
        build_one(name, sym, tags[name][1], names, hip_s(k))
    p = W / "plasm"
    ext = p / "ergo_asm_moe_ext.inc"
    run([sys.executable, TOOLS / "plasm_asm.py", "--inc", ext] + [p / f"{n}.dd.asm" for n in tags])
    t = ext.read_text()
    t = t.replace(
        "toolchain/isa/gfx1250_ext.inc - gfx1250 instruction macros for compiled kernels",
        "ergo_asm_moe_ext.inc - gfx1250 instruction macros of the hand-written MoE GEMMs and the IOD probe",
    )
    t = t.replace("Gluon/Triton gfx1250 compiler output:", "LLVM code objects built by build_moe_ksp.py:")
    t = t.replace("GFX1250_EXT_INC", "ERGO_ASM_MOE_EXT_INC")
    (E / "ergo_asm_moe_ext.inc").write_text(licensed(t))
    for n, (sym, tag) in tags.items():
        a = (p / f"{n}.asm").read_text()
        a = a.replace('%include "gfx1250_ext.inc"', '%include "ergo_asm_moe_ext.inc"')
        a = a.replace(
            "; Generated by arch/gfx1250/tools/gluon2plasm/plasm_asm.py from the Gluon/Triton compile;",
            f"; Generated by build_moe_ksp.py ({tag} -> LLVM -> gluon2plasm);",
        )
        a = a.replace(
            "; assembles byte-identical to the compiler's code object.",
            "; assembles byte-identical to that code object.",
        )
        a = a.replace("Gluon/Triton for gfx1250 wave32 (tag", "LLVM for gfx1250 wave32 (tag")
        if n in KERNELS:
            a = re.sub(r"block_x=128, grid_x=num_programs\*128,", "block_x=128, grid_x=G (persistent, kernarg g),", a)
        (E / f"{n}.asm").write_text(licensed(a))
        (E / f"{n}.inc").write_text(licensed((p / f"{n}.inc").read_text()))
        out = W / f"{n}.bin"
        run(["nasm", f"-I{E}/", f"-I{ISA}/", "-Wall", "-Werror", "-f", "bin", E / f"{n}.asm", "-o", out])
        if out.read_bytes() != (p / f"{n}.bin").read_bytes():
            raise SystemExit(f"{n}: macro assembly differs from the code object image")
        print(f"{n}: {out.stat().st_size} B image, byte-identical to {n}.hsaco ({sym})")
    build_plain()
    build_pf()


if __name__ == "__main__":
    main()
