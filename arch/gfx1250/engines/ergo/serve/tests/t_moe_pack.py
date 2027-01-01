#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""t_moe_pack.py: CPU test of serve/ergo_moe_pack.inc (host MoE weight packer) against the numpy reference
aid_pack(pack(wb, ws)) (tep4/asm/moe_ksp_test.pack, tep4/asm/aid_pack.py), with the expert permutation
e' = ((e mod E/2) << 1) | (e div E/2) for aid = 1, and against sx_pack (aid_pack.py: split W / WS layout, same
permutation) for aid = 2, and against cs_pack (aid_pack.py: column-split layout, no permutation) for aid = 3, for the
up (N 4096, K 8192) and down (N 8192, K 4096) shards.
Builds a shared object (nasm + ld, no libc) and calls it with ctypes. Also times single-thread packing.

usage: python3 t_moe_pack.py [--small-only] [--no-perf] [--reps 5]
"""

import argparse
import ast
import ctypes
import subprocess
import sys
import time
from pathlib import Path

import numpy as np

SERVE = Path(__file__).resolve().parent.parent
ERGO = SERVE.parent
sys.path.insert(0, str(ERGO / "tep4" / "hwtest"))
sys.path.insert(0, str(ERGO / "tep4" / "asm"))
import ergo_hwtest as H  # noqa: E402
from aid_pack import UNIT, aid_pack, cs_pack, sx_geom, sx_pack, unit_offsets  # noqa: E402


def load_ref_pack():
    """moe_ksp_test.pack, taken verbatim from its source (the module parses argv at import)."""
    src = (ERGO / "tep4" / "asm" / "moe_ksp_test.py").read_text()
    fn = next(n for n in ast.parse(src).body if isinstance(n, ast.FunctionDef) and n.name == "pack")
    ns = {"H": H, "np": np}
    exec(compile(ast.Module([fn], []), "moe_ksp_test.py", "exec"), ns)
    return ns["pack"]


pack = load_ref_pack()
SHAPES = {"up": (4096, 8192), "down": (8192, 4096)}


def build(out, inc=SERVE):
    out.mkdir(parents=True, exist_ok=True)
    obj, so = out / "t_moe_pack.o", out / "libt_moe_pack.so"
    asm = Path(__file__).with_suffix(".asm")
    subprocess.run(["nasm", "-f", "elf64", f"-I{inc}/", str(asm), "-o", str(obj)], check=True)
    subprocess.run(["ld", "-shared", "-o", str(so), str(obj)], check=True)
    lib = ctypes.CDLL(str(so))
    for f in ("ergo_pack_w_e", "ergo_pack_s_e"):
        getattr(lib, f).argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_uint64, ctypes.c_uint64,
                                    ctypes.c_uint32, ctypes.c_uint64]
        getattr(lib, f).restype = None
    for f in ("ergo_pack_w", "ergo_pack_s"):
        getattr(lib, f).argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_uint64, ctypes.c_uint64,
                                    ctypes.c_uint32]
        getattr(lib, f).restype = None
    lib.ergo_pack_size.argtypes = [ctypes.c_uint64, ctypes.c_uint64, ctypes.c_uint32]
    lib.ergo_pack_size_e.argtypes = [ctypes.c_uint64, ctypes.c_uint64, ctypes.c_uint32, ctypes.c_uint64]
    lib.ergo_pack_size.restype = lib.ergo_pack_size_e.restype = ctypes.c_uint64
    return lib


def aligned(nbytes, fill, align=2 << 20):
    raw = np.empty(nbytes + align, np.uint8)
    o = (-raw.ctypes.data) % align
    buf = raw[o : o + nbytes]
    buf.fill(fill)
    return buf


def perm(E):
    e = np.arange(E)
    return ((e % (E // 2)) << 1) | (e // (E // 2))


def reference(wb, ws, aid):
    wp = pack(wb, ws)
    if not aid:
        return wp.reshape(-1)
    if aid == 3:
        return cs_pack(wp)  # no expert permutation
    wpp = np.empty_like(wp)
    wpp[perm(wb.shape[0])] = wp  # position e' holds expert e
    return sx_pack(wpp) if aid == 2 else aid_pack(wpp)


def run(lib, dst, wb, ws, aid, order="ws"):
    E, N, KB = wb.shape
    K = KB * 2
    for o in order:
        if o == "w":
            lib.ergo_pack_w_e(dst.ctypes.data, wb.ctypes.data, N, K, aid, E)
        else:
            lib.ergo_pack_s_e(dst.ctypes.data, ws.ctypes.data, N, K, aid, E)


def shard(rng, E, N, K):
    wb = rng.integers(0, 256, (E, N, K // 2), dtype=np.uint8)
    ws = rng.integers(0, 256, (E, N, K // 32), dtype=np.uint8)
    return wb, ws


def check(lib, rng, name, E, aid, gap_check):
    N, K = SHAPES[name]
    wb, ws = shard(rng, E, N, K)
    ref = reference(wb, ws, aid)
    size = lib.ergo_pack_size_e(N, K, aid, E)
    exp = (sx_geom(E, N, K)[3] if aid >= 2 else unit_offsets(E, N, K)[1]) if aid else E * (N // 32) * (K // 128) * UNIT
    ok = size == exp == ref.size
    for order in ("ws", "sw"):
        dst = aligned(ref.size, 0xA5 if aid >= 2 and order == "sw" else 0)  # aid 2 / 3 write every byte
        run(lib, dst, wb, ws, aid, order)
        ok &= bool(np.array_equal(dst, ref))
    msg = ""
    if gap_check and aid == 1:  # unused bytes must stay untouched
        cover = aid_pack(np.ones((E, N // 32, K // 128, UNIT), np.uint8)).astype(bool)
        dst = aligned(ref.size, 0xA5)
        run(lib, dst, wb, ws, aid)
        g = bool(np.array_equal(dst[cover], ref[cover])) and bool((dst[~cover] == 0xA5).all())
        ok &= g
        msg = f", gaps untouched {'OK' if g else 'FAIL'} ({(~cover).sum() / 1e6:.1f} MB unused)"
    if aid and not ok:
        bad = np.flatnonzero(dst != ref)[:4] if dst.size == ref.size else []
        msg += f", first bad bytes {list(bad)}"
    print(f"{name:4s} E {E:2d} aid {aid}: size {size} ({size / 1e9:.3f} GB), byte compare (W->S, S->W) "
          f"{'OK' if ok else 'FAIL'}{msg}", flush=True)
    return ok


def perf(lib, rng, reps):
    print("single-thread throughput (GB/s of source bytes, best of %d):" % reps)
    for name, (N, K) in SHAPES.items():
        wb, ws = shard(rng, 64, N, K)
        for aid in (3, 2, 1, 0):
            dst = aligned(lib.ergo_pack_size(N, K, aid), 0)
            res = []
            for part, src, f in (("W", wb, lib.ergo_pack_w), ("S", ws, lib.ergo_pack_s)):
                f(dst.ctypes.data, src.ctypes.data, N, K, aid)  # fault pages in
                best = 1e9
                for _ in range(reps):
                    t = time.perf_counter()
                    f(dst.ctypes.data, src.ctypes.data, N, K, aid)
                    best = min(best, time.perf_counter() - t)
                res.append(f"{part} {src.nbytes / 2**20:6.0f} MiB {best * 1e3:7.1f} ms {src.nbytes / best / 1e9:5.1f}")
            print(f"  {name:4s} aid {aid}: " + " | ".join(res), flush=True)
            del dst
        cp = np.empty_like(wb)
        np.copyto(cp, wb)
        best = 1e9
        for _ in range(reps):
            t = time.perf_counter()
            np.copyto(cp, wb)
            best = min(best, time.perf_counter() - t)
        print(f"  {name:4s} numpy memcpy of W: {wb.nbytes / best / 1e9:5.1f} GB/s", flush=True)
        del wb, ws, cp


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--small-only", action="store_true", help="only E = 4 (fast)")
    ap.add_argument("--no-perf", action="store_true")
    ap.add_argument("--reps", type=int, default=5)
    ap.add_argument("--build", default=str(SERVE / "build" / "t_moe_pack"))
    ap.add_argument("--inc", default=str(SERVE), help="directory of the ergo_moe_pack.inc to test")
    a = ap.parse_args()
    lib = build(Path(a.build), a.inc)
    rng = np.random.default_rng(1)
    ok = True
    assert lib.ergo_pack_size(4096, 8192, 1) == unit_offsets(64, 4096, 8192)[1]
    assert lib.ergo_pack_size(8192, 4096, 1) == unit_offsets(64, 8192, 4096)[1]
    assert lib.ergo_pack_size(4096, 8192, 2) == lib.ergo_pack_size(8192, 4096, 2) == 1140850688
    assert lib.ergo_pack_size(4096, 8192, 3) == lib.ergo_pack_size(8192, 4096, 3) == 1140850688
    for E in (4,) if a.small_only else (4, 64):
        for name in SHAPES:
            for aid in (3, 2, 1, 0):
                ok &= check(lib, rng, name, E, aid, gap_check=E <= 4)
    if not a.no_perf:
        perf(lib, rng, a.reps)
    print("ALL OK" if ok else "FAILED")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
