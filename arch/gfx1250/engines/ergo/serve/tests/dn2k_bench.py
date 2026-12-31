#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""k_cb_dn2k_* (gen/gen_dn2k.py) against today's o_proj / shared-down images: values and time on one GPU, inboxes in local memory.

  dn2k_bench.py --krun KRUN --work DIR [--build serve/build] [--dir DIR] [--rows 7,14,..] [--impl today,t1w8,..] [--no-time] [--plain]

impl 'today' = the image cb_disp_dense picks (its _push build); 'sel' = k_cb_dn2k_mNN_ergo from the build; anything else = <dir>/<impl>.bin
(name tTwW..: T tiles of 16 rows, W waves). Values: float64 reference, row by row, and the difference to 'today'. Times, us a launch:
  hot    same code, weights rotated over 12 copies (400 MB)
  cold   chain of 48 launches, each its own copy of the image (more code than the instruction cache holds), 12 copies of the weights,
         barrier between them"""

import argparse
import re
import subprocess
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from dense_gemm_bench import bf16_decode, bf16_encode, sel_tables

N, K, NW, NC = 8192, 2048, 12, 48


MODE = "push"


def today(M, build):
    geo, sel, names = sel_tables()
    i = next(k for mm, k in sel["WO"] if M <= mm)
    bm, nt, sk, lds, block = geo[i]
    own = names[sel["WO"][3][1]]  # cb_disp_dense, owner push: the image for 65 .. 256 rows
    if MODE == "own":
        bm, nt, sk, lds, block = geo[sel["WO"][3][1]]
        return {"img": build / f"{own}_opush.bin", "block": block, "grid": -(-M // bm) * nt * sk, "lds": lds}
    return {
        "img": build / f"{names[i]}_push.bin",
        "plain": build / f"{names[i]}.bin",
        "block": block,
        "grid": -(-M // bm) * nt * sk,
        "lds": lds,
    }


def image(impl, M, a):
    if impl == "today":
        return today(M, a.build)
    if impl == "sel":
        p = a.build / f"k_cb_dn2k_m{-(-M // 16) * 16}_ergo.bin"
    else:
        p = a.dir / f"{impl}.bin"
        if -(-M // 16) != int(re.match(r"t(\d)", impl)[1]):
            return None
    head = np.fromfile(p, np.uint32, 1)
    src = (
        a.build.parent / "kernels" / p.with_suffix(".asm").name if impl == "sel" else p.with_suffix(".asm")
    ).read_text()[:600]
    return {
        "img": p,
        "plain": p,
        "block": 32 * int(re.search(r"of (\d+) waves", src)[1]),
        "grid": 256,
        "lds": int(head[0]),
        "kind": "dn2k",
    }


def patched(src, dst):
    """a copy of the image with INST_PREF_SIZE set as kfd_mgpu_set_inst_pref does in the engine"""
    b = np.fromfile(src, np.uint32)
    n = len(b)
    while n > 64 and b[n - 1] in (0, 0xBF800000, 0xBF9F0000):
        n -= 1
    b[11] = max(b[11] & 0xFF0, min(255, (4 * n - 256 + 127) // 128) << 4) | (b[11] & ~np.uint32(0xFF0))
    b.tofile(dst)
    return dst


def spec(d, M, w, plain, img=None):
    L = [
        f"kernel {img or d['plain' if plain else 'img']}",
        f"block {d['block']}",
        f"grid {d['grid']}",
        f"lds {d['lds']}",
        "kargs 96",
        "arg 0 ptr Y" if plain else f"arg 0 u64 {int(MODE == 'own' and 'dn2k' in str(d.get('kind')))}",
        "arg 8 ptr X",
        f"arg 16 ptr W{w}",
    ]
    L += [f"arg {24 + 8 * g} ptr {'Y' if plain else f'IB{g}'}" for g in range(4)]
    return L + ["arg 56 ptr part", "arg 64 ptr cnt", f"arg 72 i32 {M}", f"arg 76 i32 {M}", "arg 80 null", "arg 88 null"]


def gather(work, impl, M, outs):
    """the outputs as [rows, 8192]"""
    g = [np.fromfile(work / f"{impl}_{M}_{o}.bin", np.uint16) for o in outs]
    if MODE == "own":  # four inboxes of quarters
        assert all((q[128 * N // 4 :] == 0x8000).all() for q in g), "owner push outside its rows"
        return [np.concatenate([q[: 128 * N // 4].reshape(-1, N // 4) for q in g], 1)]
    return [q.reshape(-1, N) for q in g]


def d_waves(d):
    return d["block"] // 32


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--krun", required=True)
    ap.add_argument("--work", type=Path, required=True)
    ap.add_argument("--build", type=Path, default=HERE.parent / "build")
    ap.add_argument("--dir", type=Path, default=Path("."))
    ap.add_argument("--rows", default="7,14,21,28,35,42,56")
    ap.add_argument("--impl", default="today,sel")
    ap.add_argument("--few", action="store_true", help="few launches: the first test of an image")
    ap.add_argument("--no-time", action="store_true")
    ap.add_argument("--own", action="store_true", help="owner push: quarter r of the columns to inbox r, rows of 4 KiB")
    ap.add_argument("--plain", action="store_true", help="output to Y instead of the inboxes")
    a = ap.parse_args()
    if a.own:
        global MODE
        MODE = "own"
    a.work.mkdir(parents=True, exist_ok=True)
    rows = [int(x) for x in a.rows.split(",")]
    rng = np.random.default_rng(7)
    x = bf16_encode((rng.standard_normal((64, K)) * np.exp(rng.standard_normal((64, 1)))).astype(np.float32))
    w = bf16_encode((rng.standard_normal((N, K)) / 45).astype(np.float32))
    x.tofile(a.work / "x.bin")
    w.tofile(a.work / "w.bin")
    size = 128 * N * 2  # twice the rows: nothing may land behind row M
    L = [
        "gpu 0",
        f"buf X {x.nbytes} file {a.work}/x.bin",
        f"buf Y {size} u16 0x8000",
        "buf part 268435456 zero",
        "buf cnt 65536 zero",
    ]
    L += [f"buf W{i} {w.nbytes} file {a.work}/w.bin" for i in range(4 if a.no_time else NW)]
    L += [f"buf IB{g} {size} u16 0x8000" for g in range(4)]
    np.full(size // 2, 0x8000, np.uint16).tofile(a.work / "empty.bin")
    outs = ["Y"] if a.plain else [f"IB{g}" for g in range(4)]
    head, todo, line, tm = L, [], {}, {}
    plan = [(M, impl, d) for M in rows for impl in a.impl.split(",") if (d := image(impl, M, a))]
    for part in [plan[i : i + 4] for i in range(0, len(plan), 4)]:  # krun takes 256 images
        L, line = list(head), {}
        for M, impl, d in part:
            todo.append((M, impl))
            L += (
                [f"load {o} {a.work}/empty.bin" for o in outs]
                + spec(d, M, 0, a.plain, patched(d["plain" if a.plain else "img"], a.work / f"{impl}_{M}.bin"))
                + ["run"]
            )
            L += [f"dump {o} {a.work}/{impl}_{M}_{o}.bin" for o in outs]
            if not a.no_time:
                L += [f"rotate 16 {' '.join(f'W{i}' for i in range(NW))}", "time 2 10" if a.few else "time 24 480"]
                line[(M, impl, "hot")] = len(L)
                L.append("stage clear")
                for c in range(NC):
                    p = a.work / f"{impl}_{M}_c{c}.bin"
                    patched(d["plain" if a.plain else "img"], p)
                    L += [*spec(d, M, c % NW, a.plain, p), "stage"]
                L.append("timestaged 1 2" if a.few else "timestaged 3 20")
                line[(M, impl, "cold")] = len(L)
                if "prof" in impl:  # stamps of the last launch of the chain
                    L.append(f"dump part {a.work}/{impl}_{M}_prof.bin 0 {256 * 1024}")
        (a.work / "spec.txt").write_text("\n".join(L) + "\n")
        r = subprocess.run([a.krun, str(a.work / "spec.txt")], capture_output=True, text=True, check=False)
        (a.work / "krun.out").write_text(r.stdout + r.stderr)
        if r.returncode:
            sys.exit(f"krun rc {r.returncode}\n{r.stdout[-2000:]}{r.stderr[-2000:]}")
        t = {int(m[1]): float(m[2]) for m in re.finditer(r"line (\d+): ([\d.]+) us", r.stdout)}
        tm.update({k: t[n] for k, n in line.items() if n in t})
    ref = bf16_decode(x).astype(np.float64) @ bf16_decode(w).astype(np.float64).T
    bad = 0
    for M, impl in todo:
        got = gather(a.work, impl, M, outs)
        same = all((g == got[0]).all() for g in got)
        clean = (got[0][M:] == 0x8000).all() and (a.plain or not (got[0][:M] == 0x8000).any())
        y = bf16_decode(got[0][:M]).astype(np.float64)
        rms = np.sqrt((ref[:M] ** 2).mean(1, keepdims=True))
        e = np.abs(y - ref[:M]) / rms
        s = f"M {M:3} {impl:8} max err / row rms {e.max():.2e}, mean {e.mean():.3e}"
        ok = same and clean and e.max() < 2e-2
        if impl != "today" and (M, "today") in todo:
            d = gather(a.work, "today", M, outs)[0][:M] != got[0][:M]
            s += f", {d.mean() * 100:.2f}% of the words differ from today's"
        bad += not ok
        s += "" if ok else f"   BAD same {same} clean {clean}"
        if not a.no_time:
            s += f"   hot {tm[(M, impl, 'hot')]:6.2f}   cold {tm[(M, impl, 'cold')] / NC:6.2f}"
        print(s, flush=True)
        if "prof" in impl and not a.no_time:
            nw, T = d_waves(image(impl, M, a)), int(impl[1])
            p = (
                np.fromfile(a.work / f"{impl}_{M}_prof.bin", np.uint32)
                .reshape(256, 16, 16)[:, :nw, : T + 7]
                .astype(np.int64)
            )
            p = (p - p[:, :, 0].min()) / 100
            print(
                "      us, min / median / max: "
                + "  ".join(
                    f"{n} {q.min():.2f} {np.median(q):.2f} {q.max():.2f}"
                    for n, q in zip(
                        ["entry", "args", *[f"cell{i}" for i in range(T + 2)], "sums", "barrier", "end"],
                        np.moveaxis(p, 2, 0),
                    )
                )
            )
    sys.exit(bool(bad))


if __name__ == "__main__":
    main()
