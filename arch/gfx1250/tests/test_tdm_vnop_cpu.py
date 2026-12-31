#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""CPU test: every gfx1250 tensor instruction must be immediately followed by v_nop (0x7e000000).

Enforces the gfx1250 tdm-context-save-hazard rule across:
  1. Unit tests of arch/gfx1250/tools/tdm_vnop.py (insertion, branch remapping, INST_PREF_SIZE,
     s_clause refusal, PC-relative refusal, equivalence verification).
  2. Every gfx1250 .asm and .s kernel source containing tensor_load_to_lds / tensor_store_from_lds
     (default builds plus all Makefile -D / -p variants), assembled with NASM / llvm-mc and
     scanned at the machine-code byte level.

Run directly (`python3 -I arch/gfx1250/tests/test_tdm_vnop_cpu.py [--root DIR] [PATHS...]`)
or under pytest. Exits non-zero if any tensor instruction lacks an immediate v_nop.
"""

import argparse
import concurrent.futures
import os
import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "arch" / "gfx1250" / "tools"))

import tdm_vnop
import tdmnop

TENSOR_SRC_RE = re.compile(r"tensor_load_to_lds|tensor_store_from_lds|G1250_TENSOR_|0x[dD]071[04]001")

# Extra define / pre-include sets built by repo Makefiles for TDM-containing sources.
EXTRA_VARIANTS = {
    "arch/gfx1250/engines/muse_spark/kernels/k_lxe_moe_gu_v3_pipe.asm": [
        (("TILE_ORDER=1", "TDM_SCALE_FLAGS=TDM_FLAG_DEFAULT"), ()),
    ],
    "arch/gfx1250/engines/muse_spark/kernels/k_lxe_moe_dn_v3_pipe.asm": [
        (("WAVES_PER_WG=2", "STAGES=4", "WS_PAD=0", "POLL_BEFORE_TDM=0", "TILE_ORDER=1"), ()),
    ],
    "arch/gfx1250/engines/muse_spark/serving/kernels/d3.asm": [
        (("D3_MODE=0",), ()),
        (("D3_MODE=1",), ()),
        (("D3_MODE=2",), ()),
        (("D3_MODE=3",), ()),
        (("D3_MODE=1", "D3_WIDE=1"), ()),
    ],
    "arch/gfx1250/engines/muse_spark/serving/kernels/d3_opt.asm": [
        (("D3_MODE=0",), ()),
        (("D3_MODE=1",), ()),
        (("D3_MODE=2",), ()),
        (("D3_MODE=3",), ()),
        (("D3_MODE=3", "D3_KG=8"), ()),
    ],
    "arch/gfx1250/engines/muse_spark/serving/kernels/k_cb_moe_dn_mxfp4_persist.asm": [
        (("PERSIST_WGS=1280",), ()),
        (("PERSIST_WGS=1536",), ()),
        (("PERSIST_WGS=2560",), ()),
    ],
    "arch/gfx1250/engines/muse_spark/serving/kernels/k_cb_gemm_fp8_m64_n128_tdm.asm": [
        (("DF_TOP1",), ()),
    ],
    "arch/gfx1250/engines/muse_spark/serving/kernels/k_cb_gemm_fp8_m64_n64_tdm.asm": [
        (("FP8_MSUB=1", "FP8_APF"), ()),
        (("FP8_MSUB=2", "FP8_APF"), ()),
        (("FP8_SA=1",), ()),
    ],
    "arch/gfx1250/engines/muse_spark/serving/kernels/k_cb_moe_gu_mxfp4_persist_tk.asm": [
        (("MS_SPX_TP4", "STAGES=2", "TILE_K=512", "SCALE_MODE=3", "FE_OPT=1"), ()),
    ],
    "arch/gfx1250/engines/muse_spark/serving/kernels/k_cb_moe_dn_mxfp4_persist_tk.asm": [
        (("MS_SPX_TP4", "STAGES=2", "TILE_K=512", "SCALE_MODE=2", "FE_OPT=1"), ()),
    ],
    "arch/gfx1250/engines/muse_spark/serving/kernels/k_cb_moe_gu_mxfp4_persist_tk_v10.asm": [
        (("MS_SPX_TP4", "STAGES=2", "TILE_K=512", "SCALE_MODE=3", "FE_OPT=1", "CUT1_EPI=1", "CUT2_HOIST=0"), ()),
        (("MS_SPX_TP4", "STAGES=2", "TILE_K=512", "SCALE_MODE=3", "FE_OPT=1", "CUT1_EPI=0", "CUT2_HOIST=1"), ()),
        (("MS_SPX_TP4", "STAGES=2", "TILE_K=512", "SCALE_MODE=3", "FE_OPT=1", "CUT1_EPI=1", "CUT2_HOIST=1"), ()),
    ],
    "arch/gfx1250/engines/muse_spark/serving/kernels/k_cb_moe_dn_mxfp4_persist_v10.asm": [
        (
            (
                "MS_SPX_TP4",
                "STAGES=2",
                "TILE_K=512",
                "SCALE_MODE=2",
                "WS_PAD=1",
                "PERSIST_WGS=1024",
                "FE_OPT=1",
                "EP_FAST=1",
                "HOIST_TDM=1",
                "USE_ADD64=1",
            ),
            (),
        ),
        (
            (
                "MS_SPX_TP4",
                "STAGES=2",
                "TILE_K=512",
                "SCALE_MODE=3",
                "WS_PAD=0",
                "PERSIST_WGS=1024",
                "FE_OPT=1",
                "EP_FAST=1",
                "HOIST_TDM=1",
                "USE_ADD64=1",
            ),
            (),
        ),
        (
            (
                "MS_SPX_TP4",
                "STAGES=2",
                "TILE_K=512",
                "SCALE_MODE=2",
                "WS_PAD=0",
                "PERSIST_WGS=1280",
                "FE_OPT=1",
                "EP_FAST=0",
                "HOIST_TDM=0",
                "USE_ADD64=0",
            ),
            (),
        ),
        (
            (
                "MS_SPX_TP4",
                "STAGES=2",
                "TILE_K=512",
                "SCALE_MODE=3",
                "WS_PAD=0",
                "PERSIST_WGS=1280",
                "FE_OPT=1",
                "EP_FAST=1",
                "HOIST_TDM=1",
                "USE_ADD64=1",
            ),
            (),
        ),
    ],
    "arch/gfx1250/engines/muse_spark/serving/kernels/k_cb_moe_gu_e1.asm": [
        (("MS_SPX_TP4", "DEDUP_SC=1", "TDM3=0", "DSWAIT=0", "HOIST_PROLOGUE=0"), ()),
        (("MS_SPX_TP4", "DEDUP_SC=0", "TDM3=1", "DSWAIT=0", "HOIST_PROLOGUE=0"), ()),
        (("MS_SPX_TP4", "DEDUP_SC=0", "TDM3=0", "DSWAIT=1", "HOIST_PROLOGUE=0"), ()),
        (("MS_SPX_TP4", "DEDUP_SC=1", "TDM3=1", "DSWAIT=1", "HOIST_PROLOGUE=1"), ()),
    ],
    "arch/gfx1250/engines/muse_spark/serving/kernels/k_cb_moe_dn_e1.asm": [
        (("MS_SPX_TP4", "BANK_OPT=1", "DSWAIT=0", "HOIST_TDM=0", "USE_ADD64=0", "EP_FAST=0"), ()),
        (("MS_SPX_TP4", "BANK_OPT=2", "DSWAIT=0", "HOIST_TDM=0", "USE_ADD64=0", "EP_FAST=0"), ()),
        (("MS_SPX_TP4", "BANK_OPT=0", "DSWAIT=1", "HOIST_TDM=1", "USE_ADD64=1", "EP_FAST=0"), ()),
        (("MS_SPX_TP4", "BANK_OPT=1", "DSWAIT=1", "HOIST_TDM=1", "USE_ADD64=1", "EP_FAST=1"), ()),
        (("MS_SPX_TP4", "BANK_OPT=2", "DSWAIT=1", "HOIST_TDM=1", "USE_ADD64=1", "EP_FAST=1"), ()),
        (("MS_SPX_TP4", "BANK_OPT=0", "DSWAIT=1", "HOIST_TDM=1", "USE_ADD64=1", "EP_FAST=0", "PERSIST_WGS=1152"), ()),
    ],
    "arch/gfx1250/engines/ergo/serve/kernels/k_cb_lmhead_m48_ergo.asm": [
        (("BM=96",), ()),
    ],
    "arch/gfx1250/engines/ergo/serve/kernels/k_cb_dense_wo_e0_m16_n128_k64_b4_w4_s4_wn2_ergo.asm": [
        ((), ("k_cb_dense_push.inc",)),
    ],
    "arch/gfx1250/engines/ergo/serve/kernels/k_cb_dense_wo_e0_m32_n128_k64_b6_w4_s2_wn2_ergo.asm": [
        ((), ("k_cb_dense_push.inc",)),
    ],
    "arch/gfx1250/engines/ergo/serve/kernels/k_cb_dense_wo_e0_m64_n64_k64_b6_w4_s2_wn2_ergo.asm": [
        ((), ("k_cb_dense_push.inc",)),
    ],
    "arch/gfx1250/engines/ergo/serve/kernels/k_cb_dense_wo_e0_m64_n128_k64_b6_w4_s1_ergo.asm": [
        ((), ("k_cb_dense_push.inc",)),
        ((), ("k_cb_dense_opush.inc",)),
    ],
    "arch/gfx1250/engines/ergo/serve/kernels/k_cb_dense_wo_e0_m128_n128_k64_b6_w4_s1_ergo.asm": [
        ((), ("k_cb_dense_opush.inc",)),
    ],
    "arch/gfx1250/engines/ergo/serve/kernels/k_cb_dense_wo_e0_m128_n128_k64_b4_w4_s1_ergo.asm": [
        ((), ("k_cb_dense_opush.inc",)),
    ],
}

# Files that require explicit defines (cannot assemble with no -D).
SKIP_DEFAULT = {
    # These four need a newer assembler than ROCm 7.2. `make -C host/step1 test` checks the four ranks of the
    # first two, `make -C host/step1 check-tp8` the eight ranks of the others.
    "arch/gfx1250/engines/dsv41_flash/host/step1/kernels/k_dsv41_step1_target.s",
    "arch/gfx1250/engines/dsv41_flash/host/step1/kernels/k_dsv41_step1_draft.s",
    "arch/gfx1250/engines/dsv41_flash/host/step1/kernels/k_dsv41_step1_tp8_target.s",
    "arch/gfx1250/engines/dsv41_flash/host/step1/kernels/k_dsv41_step1_tp8_draft.s",
    "arch/gfx1250/engines/muse_spark/serving/kernels/d3.asm",
    "arch/gfx1250/engines/muse_spark/serving/kernels/d3_opt.asm",
    "arch/gfx1250/engines/muse_spark/serving/kernels/k_cb_moe_gu_mxfp4_persist_tk.asm",
    "arch/gfx1250/engines/muse_spark/serving/kernels/k_cb_moe_dn_mxfp4_persist_tk.asm",
    "arch/gfx1250/engines/muse_spark/serving/kernels/k_cb_moe_gu_mxfp4_persist_tk_v10.asm",
    "arch/gfx1250/engines/muse_spark/serving/kernels/k_cb_moe_dn_mxfp4_persist_v10.asm",
}


def test_tdm_vnop_rewriter():
    """Unit tests for tdm_vnop.add_vnop, set_pref_size, check_bytes, and refusals."""
    # Synthetic kernel: s_branch +3 (skips 12-byte tensor op), tensor_load_to_lds, s_endpgm
    # +0x00: s_branch 3  (target = 0 + 4 + 12 = 0x10)
    # +0x04: tensor_load_to_lds (3 dwords: 0xd0710001, 0x7c000000, 0x00000000)
    # +0x10: s_endpgm    (0xbfb00000)
    orig = struct.pack("<IIIII", 0xBFA20003, 0xD0710001, 0x7C000000, 0x00000000, 0xBFB00000)
    insts = {0: "s_branch 3", 4: "tensor_load_to_lds s[0:3], s[0:7]", 16: "s_endpgm"}
    total, bad = tdm_vnop.check_bytes(orig)
    assert total == 1 and bad == [4], (total, bad)

    fixed, _rows, added = tdm_vnop.add_vnop(orig, insts)
    assert added == 1 and len(fixed) == len(orig) + 4
    total2, bad2 = tdm_vnop.check_bytes(fixed)
    assert total2 == 1 and bad2 == [], (total2, bad2)
    # Branch displacement must grow from +3 to +4 so it still lands on s_endpgm (+0x14).
    br_word = struct.unpack_from("<I", fixed, 0)[0]
    assert br_word == 0xBFA20004, hex(br_word)
    assert struct.unpack_from("<I", fixed, 16)[0] == tdm_vnop.V_NOP
    assert struct.unpack_from("<I", fixed, 20)[0] == 0xBFB00000

    # INST_PREF_SIZE crosses 128 B boundary (128 -> 132 => 1 -> 2)
    kd = bytearray(64)
    struct.pack_into("<I", kd, 44, 1 << 4)
    tdm_vnop.set_pref_size(kd, 128, 132)
    assert ((struct.unpack_from("<I", kd, 44)[0] >> 4) & 0xFF) == 2

    # Tensor instruction inside s_clause must be refused
    cl_code = struct.pack("<IIIIII", 0xBF850000, 0xD0710001, 0x7C000000, 0x00000000, 0xBFB00000, 0xBFB00000)
    cl_insts = {0: "s_clause 0x0", 4: "tensor_load_to_lds s[0:3], s[0:7]", 16: "s_endpgm", 20: "s_endpgm"}
    try:
        tdm_vnop.add_vnop(cl_code, cl_insts)
        raise AssertionError("expected s_clause refusal")
    except tdm_vnop.Unsupported:
        pass

    # Non-branch PC-relative instruction must be refused
    pc_code = struct.pack("<IIIII", 0xBE801D00, 0xD0710001, 0x7C000000, 0x00000000, 0xBFB00000)
    pc_insts = {0: "s_getpc_b64 s[0:1]", 4: "tensor_load_to_lds s[0:3], s[0:7]", 16: "s_endpgm"}
    try:
        tdm_vnop.add_vnop(pc_code, pc_insts)
        raise AssertionError("expected s_getpc refusal")
    except tdm_vnop.Unsupported:
        pass


def discover_jobs(root, paths=()):
    root = Path(root).resolve()
    files = []
    if paths:
        for p in paths:
            q = Path(p)
            if not q.is_absolute():
                q = (root / q).resolve()
            if q.is_dir():
                for ext in ("*.asm", "*.s", "*.S"):
                    files.extend(q.rglob(ext))
            elif q.is_file():
                files.append(q)
    else:
        base = root / "arch" / "gfx1250"
        for ext in ("*.asm", "*.s", "*.S"):
            files.extend(base.rglob(ext))
    tdm_files = []
    for f in sorted(set(files)):
        try:
            txt = f.read_text(errors="replace")
        except OSError:
            continue
        if TENSOR_SRC_RE.search(txt):
            tdm_files.append(f)

    jobs = []
    for f in tdm_files:
        try:
            rel = f.resolve().relative_to(root).as_posix()
        except ValueError:
            rel = str(f)
        if rel not in SKIP_DEFAULT:
            jobs.append((f, rel, (), ()))
        for defs, pre in EXTRA_VARIANTS.get(rel, ()):
            pre_resolved = tuple(str((f.parent / pi).resolve()) for pi in pre)
            jobs.append((f, rel, defs, pre_resolved))
    return jobs


def _run_one(job):
    f, rel, defs, pre = job
    r = tdmnop.check_file(f, defs=defs, pre_includes=pre, decode_details=False)
    bad = [h for h in r["hits"] if not h[1]]
    return rel, defs, r["method"], len(bad), len(r["hits"]), r["note"], bad[:3]


def scan_tree(root, paths=()):
    jobs = discover_jobs(root, paths)
    assert jobs, f"no gfx1250 tensor sources found under {root}"
    workers = min(8, os.cpu_count() or 4)
    failures = []
    total_tens = 0
    total_bad = 0
    with concurrent.futures.ThreadPoolExecutor(max_workers=workers) as ex:
        for rel, defs, method, nbad, ntot, note, sample in ex.map(_run_one, jobs):
            total_tens += ntot
            total_bad += nbad
            if method == "text" or nbad > 0 or ntot == 0:  # a build without any means that the scan missed them
                failures.append((rel, defs, method, nbad, ntot, note, sample))
    return len(jobs), total_bad, total_tens, failures


def test_all_gfx1250_kernels_have_tdm_vnop():
    njobs, total_bad, total_tens, failures = scan_tree(ROOT)
    assert not failures, (
        f"{total_bad} / {total_tens} bad tensor instructions across {len(failures)} / {njobs} builds:\n"
        + "\n".join(
            f"  {rel} defs={list(defs)} method={method} bad={nbad}/{ntot} {note}"
            for rel, defs, method, nbad, ntot, note, _ in failures[:20]
        )
    )


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=str(ROOT), help="repository root to scan")
    ap.add_argument("paths", nargs="*", help="optional subpaths to scan (default: arch/gfx1250)")
    a = ap.parse_args(argv)
    test_tdm_vnop_rewriter()
    njobs, total_bad, total_tens, failures = scan_tree(a.root, a.paths)
    if failures:
        for rel, defs, method, nbad, ntot, note, _ in failures[:30]:
            dstr = (" -D" + " -D".join(defs)) if defs else ""
            print(f"FAIL {nbad:4d} / {ntot:<4d} {method:<12} {rel}{dstr} {note}")
        if len(failures) > 30:
            print(f"... and {len(failures) - 30} more failing builds")
        print(f"TDM v_nop CPU test FAILED: {total_bad} / {total_tens} bad across {len(failures)} / {njobs} builds")
        return 1
    print(f"TDM v_nop CPU test PASS: 0 / {total_tens} bad across {njobs} builds (unit tests + full scan)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
