#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Test and timing of k_cb_moe_gather_x_ergo (MXFP8 MoE input -> expert-tile order + live rows a tile) via krun.

  PLASM_GPU_BASE=1 python3 -u tests/t_moe_gather.py check
  PLASM_GPU_BASE=1 python3 -u tests/t_moe_gather.py time [--iters 200]

Routing: EP4, each of M tokens picks 8 of 256 experts, rank 0 owns experts 0..63; an expert's rows fill
ceil(rows / BM) consecutive tiles (pad slots -1 at the end of its last tile). max_tiles = M * 8 / BM + 63
(the host bound), meta[0] = live tiles < max_tiles. Slots past meta[0] * BM carry junk (valid) tokens: the
kernel must not touch them. check: every byte of xg / xgs against numpy, rows past meta[0] * BM and
tilecnt past meta[0] still hold the sentinel; BM 32 / 64 x M 448 / 4096, plus meta[0] = 0.
time: unique bytes = distinct live tokens read (8448 B each) + every live-tile row written (8448 B).
"""
import argparse, os, re, subprocess, sys
from pathlib import Path
import numpy as np

HERE = Path(__file__).resolve().parent
ap = argparse.ArgumentParser()
ap.add_argument("mode", choices=("check", "time"))
ap.add_argument("--iters", type=int, default=200)
ap.add_argument("--warm", type=int, default=5)
ap.add_argument("--build", default=str(HERE.parent / "build"))
ap.add_argument("--krun", default=str(HERE.parent.parent / "tep4/build/krun"))
ap.add_argument("--work", default="/tmp/t_moe_gather")
a = ap.parse_args()
H, HS, KN = 8192, 256, "k_cb_moe_gather_x_ergo"
wd = Path(a.work); wd.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(5)
SENT, CSENT = 0xA5, 0x5A


def routing(M, BM):
    p = rng.random((M, 256)); top = np.argsort(-p, 1)[:, :8]
    tt = []
    for e in range(64):
        toks = np.nonzero((top == e).any(1))[0]
        for i in range(0, len(toks), BM):
            c = toks[i:i + BM]; tt.append(np.concatenate([c, -np.ones(BM - len(c), np.int64)]))
    nt = len(tt); mt = M * 8 // BM + 63
    assert nt < mt, (nt, mt)
    junk = rng.integers(0, M, (mt - nt) * BM)                  # slots past meta[0] * BM: valid but must be ignored
    return np.concatenate(tt + [junk]).astype(np.int32), nt, mt


def disp(c, tag):
    i, M, BM, nt, mt = c
    return [f"kernel {a.build}/{KN}.bin", "block 256", f"grid {mt * BM // 8}", "lds 0", "kargs 64",
            f"arg 0 ptr xq{M}", f"arg 8 ptr xs{M}", f"arg 16 ptr tt{i}", f"arg 24 ptr meta{i}",
            f"arg 32 ptr xg{tag}", f"arg 40 ptr xgs{tag}", f"arg 48 ptr cnt{tag}",
            f"arg 56 u32 {BM.bit_length() - 1}", f"arg 60 u32 {mt}"]


def krun(L, tag):
    p = wd / f"{tag}.txt"; p.write_text("\n".join(L) + "\n"); o = wd / f"{tag}.out"
    env = dict(os.environ, HSA_COREDUMP_PATTERN="/dev/null")
    with open(o, "w") as f:
        r = subprocess.run(f"ulimit -c 0; exec {a.krun} {p}", shell=True, stdout=f, stderr=subprocess.STDOUT, env=env)
    out = o.read_text()
    if r.returncode: sys.exit(f"krun exit {r.returncode} (spec {p}; do not re-run a timed-out spec)\n{out[-2000:]}")
    return out


Ms = (448, 4096)
xq = {M: rng.integers(0, 256, (M, H), dtype=np.uint8) for M in Ms}
xs = {M: rng.integers(100, 140, (M, HS), dtype=np.uint8) for M in Ms}
L = ["gpu 0"]
for M in Ms:
    xq[M].tofile(wd / f"xq{M}.bin"); xs[M].tofile(wd / f"xs{M}.bin")
    L += [f"buf xq{M} {M * H} file {wd}/xq{M}.bin", f"buf xs{M} {M * HS} file {wd}/xs{M}.bin"]
cases = []                                                     # (i, M, BM, meta0, max_tiles), tiletok
tts = {}
for M in Ms:
    for BM in (32, 64):
        tt, nt, mt = routing(M, BM); i = len(cases); cases.append((i, M, BM, nt, mt)); tts[i] = tt
i = len(cases); cases.append((i, 448, 32, 0, cases[0][4])); tts[i] = tts[0]   # meta[0] = 0: writes nothing
for c in cases:
    i, M, BM, nt, mt = c
    tts[i].tofile(wd / f"tt{i}.bin"); np.array([nt, 0, 0, 0], np.int32).tofile(wd / f"meta{i}.bin")
    L += [f"buf tt{i} {tts[i].nbytes} file {wd}/tt{i}.bin", f"buf meta{i} 16 file {wd}/meta{i}.bin"]

if a.mode == "check":
    for c in cases:
        i, M, BM, nt, mt = c; R = mt * BM
        L += [f"buf xg{i} {R * H} fill {SENT}", f"buf xgs{i} {R * HS} fill {SENT}", f"buf cnt{i} {mt * 4} fill {CSENT}"]
        L += disp(c, i) + ["run"] + [f"dump {n}{i} {wd}/{n}{i}.bin" for n in ("xg", "xgs", "cnt")]
    krun(L, "check")
    bad = 0
    for c in cases:
        i, M, BM, nt, mt = c; R = mt * BM; tt = tts[i]; n = nt * BM; e = []
        xg = np.fromfile(wd / f"xg{i}.bin", np.uint8).reshape(R, H)
        xgs = np.fromfile(wd / f"xgs{i}.bin", np.uint8).reshape(R, HS)
        cnt = np.fromfile(wd / f"cnt{i}.bin", np.int32)
        live = tt[:n] >= 0; tok = np.where(live, tt[:n], 0)
        rx = np.where(live[:, None], xq[M][tok], 0).astype(np.uint8)
        rs = np.where(live[:, None], xs[M][tok], 127).astype(np.uint8)
        if (xg[:n] != rx).any(): e.append(f"xg: {int((xg[:n] != rx).any(1).sum())} rows differ")
        if (xgs[:n] != rs).any(): e.append(f"xgs: {int((xgs[:n] != rs).any(1).sum())} rows differ")
        if (xg[n:] != SENT).any() or (xgs[n:] != SENT).any(): e.append("wrote rows past meta[0] * BM")
        rc = live.reshape(nt, BM).sum(1) if nt else np.zeros(0, np.int64)
        if (cnt[:nt] != rc).any(): e.append(f"tilecnt: {int((cnt[:nt] != rc).sum())} tiles differ")
        if (cnt[nt:] != np.int32(np.uint32(CSENT * 0x01010101))).any(): e.append("wrote tilecnt past meta[0]")
        print(f"M {M:4d} BM {BM}: meta[0] {nt:4d} of max_tiles {mt:4d}, {int(live.sum()):5d} live / {n:5d} slots, "
              f"tilecnt {rc.min() if nt else 0}..{rc.max() if nt else 0}: {'FAIL ' + '; '.join(e) if e else 'ok'}", flush=True)
        bad += bool(e)
        for nm in ("xg", "xgs", "cnt"): (wd / f"{nm}{i}.bin").unlink()
    print(f"{len(cases) - bad} of {len(cases)} ok"); sys.exit(bad > 0)

tc = [c for c in cases if (c[1], c[2]) in ((448, 32), (4096, 64), (448, 64), (4096, 32))]
for c in tc:
    i, M, BM, nt, mt = c; R = mt * BM
    L += [f"buf xg{i} {R * H} zero", f"buf xgs{i} {R * HS} zero", f"buf cnt{i} {mt * 4} zero"]
    L += disp(c, i) + [f"time {a.warm} {a.iters}"]
o = krun(L, "time"); t = [float(v) for v in re.findall(r"time line \d+: ([\d.]+) us a dispatch", o)]
if len(t) != len(tc): sys.exit(o)
for c, us in zip(tc, t):
    i, M, BM, nt, mt = c; n = nt * BM; tt = tts[i][:n]
    ub = len(np.unique(tt[tt >= 0])) * (H + HS) + n * (H + HS) + n * 4 + nt * 4
    print(f"M {M:4d} BM {BM}: {nt} live tiles ({n} rows, {int((tt >= 0).sum())} live, {len(np.unique(tt[tt >= 0]))} distinct tokens), "
          f"grid {mt * BM // 8} WGs: {us:6.2f} us, {ub / 1e6:6.1f} MB unique -> {ub / us / 1e3:6.0f} GB/s")
