#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""4-GPU test + timing of whole all-reduce sequences: the producer of the BF16 partials, then the all-reduce + tail.

  python3 tests/ar_push_bench.py --seq attn|ffn --impl cur2,cur1,new --M 42,98 [--check] [--time N] [--only prod|tail]

  attn: o_proj GEMM (the image cb_disp_dense picks for M), all-reduce + residual blend + norms
  ffn : k_cb_ergo_moe_norm_scatter_y16_ergo, the same with an addend (the shared expert's normed rows)

  cur2: producer -> local partial, barrier, two-hop k_cb_ar_tail_tp4_ergo
  cur1: producer -> local partial, barrier, one-hop k_cb_ar1w_tail_tp4_ergo
  new : attn: push image of the GEMM, then k_cb_ar1p_tail_tp4_ergo; ffn: k_cb_scat_ar1p_tail_tp4_ergo (one dispatch)

--time runs NL staged layers an iteration, each with its own weights, norm vectors and buffers (so the weights are not
in the last-level cache), and prints the time of one layer. --check runs one layer four times (the residual is updated in
place, the inbox slots go round) and compares res / out with float64 numpy computed from the dumped partials; it also checks that the four GPUs
hold the same bits and that every inbox range is back at the 0x8000 sentinel.
Environment: AR_KRUN = command that runs krun (it may take a lock), AR_KDIR = image directory, AR_WORK = scratch directory;
AR_KRUN_MULTI=1: AR_KRUN takes every spec at once and prints a line '== spec' before the output of each.
No timeout is put around krun: it has its own.
"""
import argparse
import os
import shlex
import subprocess
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
KD = Path(os.environ.get("AR_KDIR", HERE.parent / "build"))
KRUN = shlex.split(os.environ.get("AR_KRUN", str(HERE.parent.parent / "tep4/build/krun")))
WORK = Path(os.environ.get("AR_WORK", "ar_work"))
H = 8192
INBOX = 192 << 20
# ergo_dense_sel.inc, site WO: (M_max, image, BM, N / BN, SPLIT_K, LDS)
WO = [(16, "k_cb_dense_wo_e0_m16_n128_k64_b4_w4_s4_wn2_ergo", 16, 64, 4, 82912),
      (32, "k_cb_dense_wo_e0_m32_n128_k64_b6_w4_s2_wn2_ergo", 32, 64, 2, 138208),
      (64, "k_cb_dense_wo_e0_m64_n64_k64_b6_w4_s2_wn2_ergo", 64, 128, 2, 110560),
      (256, "k_cb_dense_wo_e0_m64_n128_k64_b6_w4_s1_ergo", 64, 64, 1, 165856)]


def b2f(u): return (u.astype(np.uint32) << 16).view(np.float32)


def f2b(x):
    u = x.astype(np.float32).view(np.uint32).astype(np.uint64)
    return (((u + 0x7FFF + ((u >> 16) & 1)) >> 16) & 0xFFFF).astype(np.uint16)


def san(u):
    u = u.copy(); u[u == 0x8000] = 0; return u


def irms(x): return 1.0 / np.sqrt((x.astype(np.float64) ** 2).mean(-1, keepdims=True) + 1e-12)


class Spec:
    def __init__(self): self.L = ["gpus 4"]

    def add(self, *l): self.L += l

    def stage(self, g, img, block, grid, lds, kargs, args):
        self.L += [f"on {g}", f"kernel {img}", f"block {block}", f"grid {grid}", f"lds {lds}", f"kargs {kargs}"]
        for off, ty, *v in args:
            self.L.append(f"arg {off:#x} {ty} " + " ".join(str(x) for x in v))
        self.L.append("stage")

    def queue(self, wd, name, done):
        """Write the spec; done(stdout) is called after run_jobs() ran it."""
        f = wd / f"{name}.txt"; f.write_text("\n".join(self.L) + "\n"); JOBS.append((f, done))


JOBS = []


def run_jobs():
    """All queued specs in one KRUN command (AR_KRUN may take a lock around the lot: it gets every spec as an argument)."""
    multi = os.environ.get("AR_KRUN_MULTI") == "1"
    for grp in ([JOBS] if multi else [[j] for j in JOBS]):
        p = subprocess.run(KRUN + [str(f) for f, _ in grp], capture_output=True, text=True)
        if p.returncode:
            print((p.stdout + p.stderr)[-3000:]); sys.exit(f"krun rc={p.returncode}")
        parts = p.stdout.split("== spec ")[1:] if multi else [p.stdout]
        for (_, done), out in zip(grp, parts): done(out)


def data(M, seq, wd, NL, seed):
    """Files of one test case (same for every impl)."""
    rng = np.random.default_rng(seed + M)
    v = lambda lo, hi: rng.uniform(lo, hi, H).astype(np.float32)
    for k, t in dict(pw=v(.2, 2), bc=v(.05, .5), rc=v(.5, 1), nw=v(.2, 2)).items(): t.tofile(wd / f"{k}.bin")
    (rng.standard_normal((M, H)) * 3).astype(np.float32).tofile(wd / "res.bin")
    (rng.standard_normal((M, H)) * 1.5).astype(np.float32).tofile(wd / "add.bin")
    if seq == "attn":
        for g in range(4):
            x = (rng.standard_normal((M, 2048)) * (0.5 + g)).astype(np.float32); x[rng.random((M, 2048)) < .01] = 0
            f2b(x).tofile(wd / f"x{g}.bin")
            w = (rng.standard_normal((H, 2048)) * 0.02).astype(np.float32)
            w[rng.integers(0, H, 40)] = 0                       # zero rows: +-0.0 partials
            f2b(w).tofile(wd / f"w{g}.bin")
        return
    # ffn: 8 distinct experts a row out of 256; expert e on GPU e // 64; 16-row tiles, one expert a tile
    ex = np.stack([rng.permutation(256)[:8] for _ in range(M)]); tw = rng.uniform(.05, 1, (M, 8)).astype(np.float32)
    tw.tofile(wd / "tw.bin")
    for g in range(4):
        slot = np.full((M, 8), -1, np.int32); te = []; fill = {}
        for m in range(M):
            for k in range(8):
                if ex[m, k] // 64 != g: continue
                e = int(ex[m, k] % 64)
                if e not in fill or fill[e][1] == 16: fill[e] = [len(te), 0]; te.append(e | (16 << 8))
                slot[m, k] = fill[e][0] * 16 + fill[e][1]; fill[e][1] += 1
        nt = max(len(te), 1); te = np.array((te + [0])[:nt] if te else [0], np.int32)
        slot.tofile(wd / f"slot{g}.bin"); te.tofile(wd / f"te{g}.bin")
        y = (rng.standard_normal((nt * 16, H)) * (0.3 + g)).astype(np.float32); y[rng.random(y.shape) < .002] = 0
        f2b(y).tofile(wd / f"y{g}.bin")
        rng.uniform(.2, 2, (64, H)).astype(np.float32).tofile(wd / f"en{g}.bin")


def bufs(S, M, seq, wd, NL):
    sz = lambda n: (wd / n).stat().st_size
    for g in range(4):
        S.add(f"on {g}", f"bufp2p rs{g} {INBOX} u16 0x8000", f"bufp2p ag{g} {INBOX} u16 0x8000",
              f"buf part{g} {64 << 20} zero", f"buf cnt{g} 65536 zero")
        if seq == "attn": S.add(f"buf x{g} {M * 4096} file {wd}/x{g}.bin")
        else:
            S.add(f"buf y{g} {sz(f'y{g}.bin')} file {wd}/y{g}.bin", f"buf slot{g} {M * 32} file {wd}/slot{g}.bin",
                  f"buf te{g} {sz(f'te{g}.bin')} file {wd}/te{g}.bin", f"buf tw{g} {M * 32} file {wd}/tw.bin")
        for l in range(NL):
            S.add(f"buf a{g}_{l} {M * H * 2} fill 0x11")
            if seq == "attn": S.add(f"buf w{g}_{l} {H * 4096} file {wd}/w{g}.bin")
            else: S.add(f"buf en{g}_{l} {64 * H * 4} file {wd}/en{g}.bin")
            for k in ("pw", "bc", "rc", "nw"): S.add(f"buf {k}{g}_{l} {H * 4} file {wd}/{k}.bin")
            S.add(f"buf add{g}_{l} {M * H * 4} file {wd}/add.bin", f"buf res{g}_{l} {M * H * 4} file {wd}/res.bin",
                  f"buf out{g}_{l} {M * H * 2} zero")


EPOCH = [0]
PROFDIR = Path(os.environ.get("AR_PROFDIR", "."))               # images built with -DPROF: <name>_prof.bin


def layer(S, M, seq, impl, l, only=None, prof=None, sl=None):
    """Stage one layer on the four GPUs (buffers of layer l, inbox slot sl)."""
    EPOCH[0] += 1; ep = EPOCH[0]; slot = (l % 3 if sl is None else sl) << 26
    rs = [(8 * p, "ptr", f"rs{p}") for p in range(4)]; ag = [(0x20 + 8 * p, "ptr", f"ag{p}") for p in range(4)]
    for g in range(4):
        tail = rs + ag + [(0x40, "ptr", f"a{g}_{l}"), (0x48, "ptr", f"res{g}_{l}"), (0x50, "u32", g), (0x54, "u32", M),
                          (0x58, "u32", slot), (0x60, "null"), (0x68, "u32", min(M, 256)), (0x6C, "u32", 1 << 20),
                          (0x70, "ptr", f"pw{g}_{l}"), (0x78, "ptr", f"bc{g}_{l}"), (0x80, "ptr", f"rc{g}_{l}"),
                          (0x88, "ptr", f"nw{g}_{l}"), (0x90, "ptr", f"out{g}_{l}")]
        tail.append((0x98, "ptr", f"add{g}_{l}") if seq == "ffn" else (0x98, "null"))
        ka = 176 if prof else 160
        timg = lambda n: PROFDIR / f"{n}_prof.bin" if prof else KD / f"{n}.bin"
        if prof: tail.append((0xA0, "ptr", f"dbg{g}"))
        push = impl == "new"
        if push: tail = [(8 * p, "ptr", f"ag{p}") for p in range(4)] + [t for t in tail if t[0] >= 0x40]
        if only != "tail" and not (push and seq == "ffn"):
            if seq == "attn":
                _, img, bm, nn, sk, lds = next(w for w in WO if M <= w[0])
                base = f"ag{{}} {slot + (g << 24)}" if push else f"a{g}_{l}"
                ib = [(0x18 + 8 * p, "ptr", *base.format(p).split()) for p in range(4)]
                S.stage(g, KD / f"{img + '_push' if push else img}.bin", 128, -(-M // bm) * nn * sk, lds, 96,
                        [(0, "null") if push else (0, "ptr", f"a{g}_{l}"), (8, "ptr", f"x{g}"), (16, "ptr", f"w{g}_{l}")] + ib +
                        [(0x38, "ptr", f"part{g}"), (0x40, "ptr", f"cnt{g}"), (0x48, "u32", M), (0x4C, "u32", M),
                         (0x50, "u64", 0), (0x58, "u64", 0)])
            else:
                S.stage(g, KD / "k_cb_ergo_moe_norm_scatter_y16_ergo.bin", 256, M, 64, 64,
                        [(0, "ptr", f"a{g}_{l}"), (8, "ptr", f"y{g}"), (16, "ptr", f"slot{g}"), (24, "ptr", f"tw{g}"),
                         (32, "ptr", f"en{g}_{l}"), (40, "ptr", f"te{g}"), (48, "u32", M), (52, "f32", 1e-12),
                         (56, "u32", 4), (60, "u32", 0)])
        if only == "prod": continue
        if impl == "cur2":
            S.stage(g, timg("k_cb_ar_tail_tp4_ergo"), 256, min(M, 256), 128, ka, tail + [(0x5C, "u32", slot)])
        elif impl == "cur1":
            S.stage(g, timg("k_cb_ar1w_tail_tp4_ergo"), 32, M * 32, 0, ka, tail + [(0x5C, "u32", ep)])
        elif seq == "attn":
            S.stage(g, timg("k_cb_ar1p_tail_tp4_ergo"), 1024, M, 1024, ka, tail + [(0x5C, "u32", 0)])
        else:
            sc = [(0xB0, "ptr", f"y{g}"), (0xB8, "ptr", f"slot{g}"), (0xC0, "ptr", f"tw{g}"), (0xC8, "ptr", f"en{g}_{l}"),
                  (0xD0, "ptr", f"te{g}"), (0xD8, "u32", 4), (0xDC, "u32", 0)]
            S.stage(g, timg("k_cb_scat_ar1p_tail_tp4_ergo"), 1024, 3 * M, 1024, 224, tail + [(0x5C, "u32", 0)] + sc)


def check(M, seq, impls, wd, seed, res):
    """Every impl on the same data: two passes of one layer; errors against float64 from the dumped partials."""
    data(M, seq, wd, 1, seed)
    S = Spec(); NL = len(impls) + 1; bufs(S, M, seq, wd, NL)
    layer(S, M, seq, "cur2", NL - 1, only="prod"); S.add("timestaged 0 1", "stage clear")
    for l, im in enumerate(impls):
        for q in range(4): layer(S, M, seq, im, l, sl=q % 3)    # four passes on one residual: every slot, slot 0 twice
        S.add("timestaged 0 1")                                 # (each dispatch has its own epoch)
        S.add("stage clear")
    for g in range(4):
        S.add(f"dump a{g}_{NL - 1} {wd}/a{g}.o")
        for l in range(len(impls)): S.add(f"dump res{g}_{l} {wd}/r{g}_{l}.o", f"dump out{g}_{l} {wd}/o{g}_{l}.o")
        for l, im in enumerate(impls):
            for r in range(12):
                o = ((r >> 2) << 26) + ((r & 3) << 24)
                if im != "new" and r & 3 != g:                  # (own rank: unused, or k_cb_ar1w's exchange records)
                    S.add(f"dump rs{g} {wd}/rs{g}_{l}_{r}.o {o} {M * (4096 if im == 'cur2' else 16384)}")
                if im != "cur1": S.add(f"dump ag{g} {wd}/ag{g}_{l}_{r}.o {o} {M * (4096 if im == 'cur2' else 16384)}")
    for f in wd.glob("*.o"): f.unlink()
    S.queue(wd, "check", lambda out: evaluate(M, seq, impls, wd, res))


def evaluate(M, seq, impls, wd, res):
    rd = lambda n, t: np.fromfile(wd / n, t)
    P = [b2f(san(rd(f"a{g}.o", np.uint16))).reshape(M, H).astype(np.float64) for g in range(4)]
    if seq == "attn":                                           # the producer itself, against numpy
        for g in range(4):
            x = b2f(rd(f"x{g}.bin", np.uint16)).reshape(M, 2048).astype(np.float64)
            w = b2f(rd(f"w{g}.bin", np.uint16)).reshape(H, 2048).astype(np.float64); y = x @ w.T
            e = np.abs(P[g] - y).max() / np.abs(y).max()
            if e > 5e-3: print(f"  producer GPU {g}: relative error {e:.1e}")
    W = {k: rd(f"{k}.bin", np.float32).astype(np.float64) for k in ("pw", "bc", "rc", "nw")}
    br = P[0] + P[1] + P[2] + P[3]
    if seq == "ffn": br = br + rd("add.bin", np.float32).reshape(M, H)
    ref = rd("res.bin", np.float32).reshape(M, H).astype(np.float64)
    for _ in range(4): ref = W["rc"] * ref + W["bc"] * W["pw"] * br * irms(br)
    refx = ref * irms(ref) * W["nw"]; scale = np.abs(ref) + 1 / irms(ref)
    good = True
    for l, im in enumerate(impls):
        r = [rd(f"r{g}_{l}.o", np.uint32).reshape(M, H) for g in range(4)]
        o = [rd(f"o{g}_{l}.o", np.uint16).reshape(M, H) for g in range(4)]
        same = all(np.array_equal(r[0], q) for q in r[1:]) and all(np.array_equal(o[0], q) for q in o[1:])
        e = np.abs(r[0].view(np.float32) - ref) / scale; eo = b2f(o[0]) - refx
        big = (np.abs(eo) - np.abs(refx) * 2.0 ** -8 * 1.0001) * irms(refx)     # beyond half a bf16 ulp, in row rms
        clean = all(np.all(np.fromfile(f, np.uint16) == 0x8000)
                    for f in list(wd.glob(f"rs?_{l}_*.o")) + list(wd.glob(f"ag?_{l}_*.o")))
        lim = 3e-2 if im == "cur2" else 1e-6                    # the two-hop kernel rounds the sum to BF16 between the hops
        # the fused scatter adds up its route norms in another order than the scatter the reference partials come from: a
        # last-bit difference can flip the BF16 rounding of a partial (one ulp, a few elements in 100,000)
        flips = int((e > lim).sum())
        ok = same and clean and np.isfinite(e).all() and (e.max() < lim and big.max() < 4 * lim or
             im == "new" and seq == "ffn" and flips <= 1 + 5e-5 * e.size and e.max() < 4e-3 and big.max() < 1.6e-2); good &= ok
        print(f"  {'PASS' if ok else 'FAIL'} {seq} M={M:<4d} {im}: GPUs identical={same} inbox clean={clean} "
              f"res err max {e.max():.1e} rms {np.sqrt((e ** 2).mean()):.1e}; out != bf16(ref) {(o[0] != f2b(refx)).mean():.1e}, "
              f"error beyond half an ulp {max(big.max(), 0):.1e} rms" + (f"; {flips} of {e.size} elements off by a partial's "
              "BF16 rounding" if flips and lim < 1e-5 else ""))
    for f in wd.glob("*.o"): f.unlink()
    res.append(good)


def timing(M, seq, impls, wd, seed, iters, NL, only, prof):
    data(M, seq, wd, NL, seed)
    S = Spec(); bufs(S, M, seq, wd, NL)
    if prof: S.add(*[x for g in range(4) for x in (f"on {g}", f"buf dbg{g} {16384 * 64} zero")])
    for im in impls:
        EPOCH[0] = 0
        # cur1 needs a new epoch whenever a slot comes round: NL layers of one iteration use NL epochs, slots repeat every
        # 3, and the same (slot, epoch) pair returns only after NL layers
        for l in range(NL): layer(S, M, seq, im, l, only, prof)
        S.add(f"timestaged 5 {iters}", "stage clear")
        if prof: S.add(f"dump dbg0 {wd}/dbg_{im}.o")

    def done(out):
        t = [float(x.split(":")[1].split("us")[0]) / NL for x in out.splitlines() if x.startswith("timestaged")]
        print(f"{seq} M={M:<4d} {only or 'sequence'}: " + "  ".join(f"{k} {v:6.2f} us" for k, v in zip(impls, t)), flush=True)
        for im in impls if prof else []:
            fused = im == "new" and seq == "ffn"                # 2 M scatter workgroups, then M tails
            n = 32 * 3 * M if fused else prof
            d = np.fromfile(wd / f"dbg_{im}.o", np.uint32).reshape(-1, 16)[:n, :12].astype(np.int64)
            t0 = d[:, 0].min(); start = d[:, 0] - t0; d = (d - d[:, :1]) & 0xFFFFFFFF
            grp = [("scatter", slice(0, 64 * M)), ("tail", slice(64 * M, None))] if fused else [("", slice(None))]
            for nm, q in grp:
                print(f"  {im} {nm} stamps, cycles (median / max; start {int(np.median(start[q]))}/{int(start[q].max())}): " +
                      " ".join(f"{i}:{int(np.median(d[q, i]))}/{int(d[q, i].max())}" for i in range(12)))
    S.queue(wd, f"time_{only or 'seq'}", done)


def main():
    ap = argparse.ArgumentParser(); A = ap.add_argument
    A("--seq", default="attn"); A("--impl", default="cur2,cur1"); A("--M", default="42"); A("--check", action="store_true")
    A("--time", type=int, default=0); A("--only", default=None); A("--NL", type=int, default=9); A("--seed", type=int, default=7)
    A("--prof", type=int, default=0, help="workgroups to read stamps of (images built with -DPROF)")
    a = ap.parse_args(); res = []
    for seq in a.seq.split(","):
        for M in map(int, a.M.split(",")):
            impls = a.impl.split(",")
            wd = (WORK / f"{seq}_M{M}").resolve(); wd.mkdir(parents=True, exist_ok=True)
            if a.check: check(M, seq, impls, wd, a.seed, res)
            for only in (a.only.split(",") if a.only else [None]) if a.time else []:
                timing(M, seq, impls, wd, a.seed, a.time, a.NL, None if only == "seq" else only, a.prof)
    run_jobs()
    sys.exit(0 if all(res) else 1)


if __name__ == "__main__":
    main()
