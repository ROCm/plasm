"""Regenerate the hand-written MoE expert GEMMs (gen_moe_ksp.py) as plasm macro assembly.

    python3 build_moe_ksp.py          # -> ergo_asm_moe_up.{asm,inc}, ergo_asm_moe_dn.{asm,inc}, ergo_asm_moe_ext.inc

Steps, per kernel: gen_moe_ksp.py -> LLVM .s -> clang/ld.lld code object (the object the kernels were tuned
and validated as) -> gluon2plasm/hsaco2plasm.py (flat image + dd listing, NASM parity) ->
gluon2plasm/plasm_asm.py (G1250_* macro assembly). The macro include is written next to the kernels as
ergo_asm_moe_ext.inc (same generator as toolchain/isa/gfx1250_ext.inc, own include guard), so regenerating
the Gluon kernels (gluon/regen.sh) does not touch these and vice versa. Finally every .asm is reassembled
with NASM and compared byte for byte with the code object's image.
Env: LLVM (bin dir with clang, ld.lld, llvm-objdump; default /opt/rocm/llvm/bin).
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
W = E.parent / "build" / "asm_moe_ksp"

# The frozen configurations (MI455X 2026-12-22, S = 32 x 64 experts: up 64.6 us / 17.7 TB/s, down 62.7 us / 18.2 TB/s)
KERNELS = {
    "ergo_asm_moe_up": ("moe_up_ksp3", "PK=1 BK=128 NS=4 BURST=1 PRE=1 WTH=NT"),
    "ergo_asm_moe_dn": ("moe_dn_ksp", "PK=1 BK=128 NS=4 PRE=1 WTH=NT CNT=1 DSKIP=1 MSKIP=1 MZERO=0 DN=1"),
}
# kernarg names (UpArgs layout; down reuses it: Y = bf16 out, X/XS = inter/inter_s, YS and WS unused)
KARGS = ["y", "ys", "x", "xs", "w", "ws", "tilee", "tiletok", "meta", "max_tiles", "n_x_rows", "gs", "g", "tilecnt"]


def run(cmd, **kw):
    subprocess.run([str(c) for c in cmd], check=True, **kw)


def build_one(name, sym, cfg):
    s, o, co = W / f"{name}.s", W / f"{name}.o", W / f"{name}.hsaco"
    run([sys.executable, E / "gen_moe_ksp.py", f"OUT={s}"] + cfg.split(), stdout=subprocess.DEVNULL)
    run([LLVM / "clang", "-x", "assembler", "-target", "amdgcn-amd-amdhsa", "-mcpu=gfx1250", "-c", s, "-o", o])
    run([LLVM / "ld.lld", "-shared", o, "-o", co])
    md = re.search(r"\.amdgpu_metadata(.*?)\.end_amdgpu_metadata", s.read_text(), re.DOTALL).group(1)
    args = [(int(a), int(b), k) for a, b, k in re.findall(r"\.offset: (\d+), \.size: (\d+), \.value_kind: (\w+)", md)]
    names = KARGS[: len(args)]  # the up config has no TileCnt slot
    end = args[-1][0] + args[-1][1]
    scal = dict(re.findall(r"^\s+\.(\w+):\s+(\d+)\s*$", md, re.MULTILINE))
    meta = {
        "name": sym,
        "tag": f"gen_moe_ksp.py {cfg}",
        "block_size": 128,
        "shared": int(scal["group_segment_fixed_size"]),
        "meta": {"vgpr_count": scal["vgpr_count"], "sgpr_count": scal["sgpr_count"], "private_segment_fixed_size": "0"},
        # hsaco2plasm names the kernargs from the signature plus Triton's two scratch pointers: add them as
        # zero-size placeholders past the end and drop their lines below
        "kernargs": [[n, off, sz, k] for n, (off, sz, k) in zip(names, args)]
        + [["global_scratch", end, 0, "x"], ["profile_scratch", end, 0, "x"]],
        "signature": {n: ("*u8" if k == "global_buffer" else f"i{8 * sz}") for n, (off, sz, k) in zip(names, args)},
        "constexprs": {"cfg": cfg},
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


def main():
    shutil.rmtree(W, ignore_errors=True)
    (W / "plasm").mkdir(parents=True)
    for name, (sym, cfg) in KERNELS.items():
        build_one(name, sym, cfg)
    p = W / "plasm"
    ext = p / "ergo_asm_moe_ext.inc"
    run([sys.executable, TOOLS / "plasm_asm.py", "--inc", ext] + [p / f"{n}.dd.asm" for n in KERNELS])
    t = ext.read_text()
    t = t.replace(
        "toolchain/isa/gfx1250_ext.inc - gfx1250 instruction macros for compiled kernels",
        "ergo_asm_moe_ext.inc - gfx1250 instruction macros of the hand-written MoE GEMMs",
    )
    t = t.replace("Gluon/Triton gfx1250 compiler output:", "LLVM code objects built by build_moe_ksp.py:")
    t = t.replace("GFX1250_EXT_INC", "ERGO_ASM_MOE_EXT_INC")
    (E / "ergo_asm_moe_ext.inc").write_text(t)
    for n, (sym, cfg) in KERNELS.items():
        a = (p / f"{n}.asm").read_text()
        a = a.replace('%include "gfx1250_ext.inc"', '%include "ergo_asm_moe_ext.inc"')
        a = a.replace(
            "; Generated by arch/gfx1250/tools/gluon2plasm/plasm_asm.py from the Gluon/Triton compile;",
            f"; Generated by build_moe_ksp.py (gen_moe_ksp.py {cfg} -> LLVM -> gluon2plasm);",
        )
        a = a.replace(
            "; assembles byte-identical to the compiler's code object.",
            "; assembles byte-identical to that code object.",
        )
        a = a.replace("Gluon/Triton for gfx1250 wave32 (tag", "LLVM for gfx1250 wave32 (tag")
        a = re.sub(r"block_x=128, grid_x=num_programs\*128,", "block_x=128, grid_x=G (persistent, kernarg g),", a)
        (E / f"{n}.asm").write_text(a)
        shutil.copy(p / f"{n}.inc", E / f"{n}.inc")
        out = W / f"{n}.bin"
        run(["nasm", f"-I{E}/", f"-I{ISA}/", "-Wall", "-Werror", "-f", "bin", E / f"{n}.asm", "-o", out])
        if out.read_bytes() != (p / f"{n}.bin").read_bytes():
            raise SystemExit(f"{n}: macro assembly differs from the code object image")
        print(f"{n}: {out.stat().st_size} B image, byte-identical to {n}.hsaco ({sym})")


if __name__ == "__main__":
    main()
