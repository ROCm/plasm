#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Translate gfx1201 Mistral 5 Nano kernels that use TH_LOAD_BYPASS / TH_STORE_BYPASS / SCOPE_SYS
to gfx1151 blobs using arch/gfx1151/translate/plasm_isa.py's exact lift->roundtrip->translate->pack->verify
pipeline, extending th_scope_to_cpol locally without modifying arch/gfx1151/translate/plasm_isa.py.

Mapping on gfx1151 (RDNA 3.5):
  TH_LOAD_BYPASS  + SCOPE_SYS -> glc slc dlc  (bypass GL0/GL1/GL2 coherent system read)
  TH_STORE_BYPASS + SCOPE_SYS -> glc slc      (bypass GL0/GL1/GL2 coherent system write)
  TH_ATOMIC_RETURN + SCOPE_SYS -> glc slc     (system-coherent returning atomic)

Usage:
  translate_sys_bypass.py <out_dir> <kernel1.asm> [kernel2.asm ...]
"""

import json
import os
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
PORT = HERE.parents[3]
TRANS_DIR = PORT / "arch/gfx1151/translate"
sys.path.insert(0, str(TRANS_DIR))
import plasm_isa


def _th_scope_to_cpol_sys_bypass(ctx, i):
    th = plasm_isa.get_mod(i.mods, "th")
    scope = plasm_isa.get_mod(i.mods, "scope")
    bits = []
    is_atomic = "atomic" in i.mnem
    is_store = i.mnem.startswith("global_store_")
    if th in (None, "TH_LOAD_RT", "TH_STORE_RT"):
        pass
    elif th in ("TH_LOAD_NT", "TH_STORE_NT", "TH_LOAD_BYPASS", "TH_STORE_BYPASS"):
        bits.append("slc")
    elif th == "TH_ATOMIC_RETURN" and is_atomic:
        bits.append("glc")
    else:
        raise plasm_isa.Fail("cache policy th:%s has no translator rule" % th)

    if scope in (None, "SCOPE_CU"):
        pass
    elif scope in ("SCOPE_SE", "SCOPE_DEV"):
        if "glc" not in bits:
            bits.append("glc")
    elif scope == "SCOPE_SYS":
        if "glc" not in bits:
            bits.append("glc")
        if is_atomic:
            if "slc" not in bits:
                bits.append("slc")
        elif not is_store and "dlc" not in bits:
            bits.append("dlc")
    else:
        raise plasm_isa.Fail("cache policy scope:%s has no translator rule for %s" % (scope, i.mnem))
    return bits


plasm_isa.th_scope_to_cpol = _th_scope_to_cpol_sys_bypass

_orig_global_lines = plasm_isa.global_lines


def _global_lines_sys_bypass(ctx, i):
    if i.mnem == "global_wb":
        return ["s_waitcnt vmcnt(0)"]
    if i.mnem == "global_inv":
        return ["buffer_gl0_inv", "buffer_gl1_inv"]
    return _orig_global_lines(ctx, i)


plasm_isa.global_lines = _global_lines_sys_bypass


def run(cmd, cwd=None):
    r = subprocess.run(cmd, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, check=False)
    if r.returncode != 0:
        raise RuntimeError(f"cmd failed ({r.returncode}): {' '.join(map(str, cmd))}\n{r.stdout}")
    return r.stdout


def translate_one(asm_path: Path, out_dir: Path, nasm: str, llvm_dir: Path):
    k = asm_path.stem
    edir = asm_path.parent.parent
    sub = asm_path.parent.name
    w = out_dir / "work" / "sys_bypass" / k
    w.mkdir(parents=True, exist_ok=True)
    bin_dir = out_dir / "bin"
    bin_dir.mkdir(parents=True, exist_ok=True)

    mc = str(llvm_dir / "llvm-mc")
    objdump = str(llvm_dir / "llvm-objdump")
    mc12 = ["-triple=amdgcn-amd-amdhsa", "-mcpu=gfx1201", "-mattr=+wavefrontsize32"]
    mc11 = ["-triple=amdgcn-amd-amdhsa", "-mcpu=gfx1151", "-mattr=+wavefrontsize32"]

    # 1. Assemble gfx12 blob with NASM
    gfx12_bin = w / "k.gfx12.bin"
    run(
        [
            nasm,
            "-Wall",
            "-Werror",
            "-I",
            sub,
            "-I",
            str(PORT / "toolchain/isa/"),
            "-f",
            "bin",
            f"{sub}/{k}.asm",
            "-o",
            str(gfx12_bin),
        ],
        cwd=edir,
    )

    # 2. Split descriptor + code
    desc, code = plasm_isa.split_blob(gfx12_bin.read_bytes())
    (w / "k.code").write_bytes(code)
    (w / "k.desc.json").write_text(json.dumps(desc, indent=1, sort_keys=True))

    # 3. Lift via llvm-mc + llvm-objdump --mcpu=gfx1201
    (w / "k.wrap.s").write_text(f'.text\n.p2align 8\nplasm_kernel:\n.incbin "{w / "k.code"}"\n')
    run([mc, *mc12, "-filetype=obj", str(w / "k.wrap.s"), "-o", str(w / "k.wrap.o")])
    dis12 = run([objdump, "-d", "--mcpu=gfx1201", "--mattr=+wavefrontsize32", str(w / "k.wrap.o")])
    (w / "k.gfx12.dis").write_text(dis12)

    # 4. Roundtrip verify (same unused VOP3 src2 tolerance as plasm_isa.py cmp / build_kernels.sh)
    insns12 = plasm_isa.parse_dis(str(w / "k.gfx12.dis"), desc["code_bytes"])
    (w / "k.rt.s").write_text(plasm_isa.rt_source(insns12))
    run([mc, *mc12, "-filetype=obj", str(w / "k.rt.s"), "-o", str(w / "k.rt.o")])
    (w / "k.rt.code").write_bytes(plasm_isa.elf_text(str(w / "k.rt.o")))
    rc = plasm_isa.main(["plasm_isa.py", "cmp", str(w / "k.code"), str(w / "k.rt.code"), str(w / "k.gfx12.dis")])
    if rc != 0:
        raise RuntimeError(f"{k}: gfx12 roundtrip cmp failed (rc={rc})")

    # 5. Translate gfx12 -> gfx1151
    src11, rep = plasm_isa.translate(f"mistral5_nano/{k}", insns12, desc)
    if rep["needs_hand_rewrite"]:
        raise RuntimeError(f"{k}: needs hand rewrite: {rep['hand_rewrite']}")

    # Fixup for k_m5_pf_router_sort TP=1 (n_loc=512) Phase 2B -> Phase 3 LDS hazard:
    # Phase 2B reads exp_cursors[le] (LDS+0x0800) across 2 passes, while Phase 3 immediately
    # atomically increments exp_cursors[e] via ds_add_rtn_u32. Without s_barrier between Phase 2B
    # and Phase 3, fast waves corrupt exp_cursors while slow waves are still emitting tile_off[ti].
    # Idempotent: only inserts s_barrier if not already present upstream.
    if k == "k_m5_pf_router_sort":
        lines = src11.splitlines()
        patched = False
        for idx in range(len(lines) - 2):
            if (
                lines[idx].strip() == "s_cmp_lt_u32 s14, s38"
                and lines[idx + 1].strip().startswith("s_cbranch_scc1 ")
                and lines[idx + 2].strip() == "s_mov_b32 s14, 0"
            ):
                lines.insert(idx + 2, "  s_barrier")
                patched = True
                break
        if patched:
            src11 = "\n".join(lines) + "\n"
            print(f"  [fixup] {k}: inserted s_barrier between Phase 2B and Phase 3 (exp_cursors LDS hazard)")

    (w / "k.gfx11.s").write_text(src11)
    (w / "report.json").write_text(json.dumps(rep, indent=1, sort_keys=True))

    # 6. Assemble & pack gfx1151 blob
    run([mc, *mc11, "-filetype=obj", str(w / "k.gfx11.s"), "-o", str(w / "k.gfx11.o")])
    code11 = plasm_isa.elf_text(str(w / "k.gfx11.o"))
    (w / "k.gfx11.code").write_bytes(code11)
    blob11 = plasm_isa.pack(desc, rep, code11)
    out_bin = bin_dir / f"{k}.bin"
    out_bin.write_bytes(blob11)

    # 7. Disassemble & verify gfx1151 blob
    dis11 = run([objdump, "-d", "--mcpu=gfx1151", "--mattr=+wavefrontsize32", str(w / "k.gfx11.o")])
    (w / "k.gfx11.dis").write_text(dis11)
    if "invalid" in dis11.lower() or "<unknown>" in dis11.lower():
        raise RuntimeError(f"{k}: invalid instruction in gfx1151 disassembly")
    insns11 = plasm_isa.parse_dis(str(w / "k.gfx11.dis"), len(code11))
    want = plasm_isa.mnem_seq_from_asm(str(w / "k.gfx11.s"))
    got = [plasm_isa.canon_mnem(x.text) for x in insns11]
    assert want == got, f"{k}: verify mismatch ({len(want)} vs {len(got)})"
    print(f"OK sys_bypass {k}: code {len(code11)} B, vgprs {rep['vgprs_desc_out']}, insns {len(insns11)}")


def main():
    if len(sys.argv) < 3:
        sys.stderr.write("usage: translate_sys_bypass.py <out_dir> <kernel.asm>...\n")
        sys.exit(2)
    out_dir = Path(sys.argv[1])
    nasm = os.environ.get("NASM", "nasm")
    llvm_dir = Path(os.environ.get("LLVM", "/opt/rocm/llvm/bin"))
    for p in sys.argv[2:]:
        translate_one(Path(p).resolve(), out_dir, nasm, llvm_dir)


if __name__ == "__main__":
    main()
