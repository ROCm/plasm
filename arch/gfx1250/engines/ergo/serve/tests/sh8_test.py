#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Test and timing of the MXFP8 shared expert (gen/gen_sh8.py) against numpy and the BF16 images it replaces.

  python3 tests/sh8_test.py check [--n 1,64,250] [--model DIR --layers 1,30,63]
  python3 tests/sh8_test.py time  [--n 64,128,250,256,511] [--iters 40]

check: the converted weights (codes and scales) are numpy's, bit for bit; up (codes and scales, decoded) and down against
float64 products of the same MXFP8 operands; nothing written past row n; the same bits on every run; and the error of
up + down against float64 with the BF16 weights (SQNR in dB), beside that of the current BF16 images.
Weights are random, or with --model the shared experts of the given layers. Inputs are Gaussian rows with RMS 1.
time: up then down back to back, --nw weight pairs in turn (more than the MALL holds), current images against new ones.

One GPU. --prefix is put before the krun command (GPU selection, locks). Exit status 1 on a mismatch.
"""
import argparse
import json
import os
import shlex
import struct
import subprocess
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
ap = argparse.ArgumentParser()
ap.add_argument("mode", choices=("check", "time"))
ap.add_argument("--n", default="1,15,64,65,128,250,256,257,511")
ap.add_argument("--model")
ap.add_argument("--layers", default="1")
ap.add_argument("--runs", type=int, default=3)
ap.add_argument("--warm", type=int, default=3)
ap.add_argument("--iters", type=int, default=40)
ap.add_argument("--bf16", action="store_true", help="also the BF16 images of the same method (k_cb_sh16_*, not in the build)")
ap.add_argument("--nw", type=int, default=4)
ap.add_argument("--build", default=str(HERE.parent / "build"))
ap.add_argument("--krun", default=str(HERE.parent.parent / "tep4/build/krun"))
ap.add_argument("--prefix", default=os.environ.get("KRUN_PREFIX", ""))
ap.add_argument("--work", default="/tmp/sh8")
a = ap.parse_args()
Ns = [int(v) for v in a.n.split(",")]
wd = Path(a.work)
wd.mkdir(parents=True, exist_ok=True)
H = 8192
NMAX = -(-max(Ns) // 256) * 256


def enc(f):
    u = np.ascontiguousarray(f, np.float32).view(np.uint32)
    return ((u + ((u >> 16) & 1) + 0x7FFF) >> 16).astype(np.uint16)


def dec(u):
    return (u.astype(np.uint32) << 16).view(np.float32)


def dec8(c):
    """E4M3 codes -> f32"""
    t = np.arange(256)
    e, m = (t >> 3) & 15, t & 7
    v = np.where(e == 0, m * 2.0 ** -9, (1 + m / 8) * 2.0 ** (e - 7.0))
    return np.where(t & 128, -v, v).astype(np.float32)[c]


def mx(v):
    """f32 [.., 32 k] -> (codes, scales): the rule of k_cb_quant_mxfp8_bf16_ergo"""
    b = v.reshape(*v.shape[:-1], -1, 32)
    u = (np.abs(b).max(-1) * np.float32(1 / 448)).astype(np.float32).view(np.uint32)
    s = np.maximum((u >> 23) + ((u & 0x7FFFFF) != 0), 1).astype(np.uint8)
    q = b * np.ldexp(np.float32(1), 127 - s.astype(np.int32))[..., None]
    m = np.abs(q)
    ex = np.maximum(np.frexp(m)[1] - 1, -6)
    i = np.rint(np.ldexp(m, 3 - ex)).astype(np.int32)       # 8 .. 16 (normal), 0 .. 8
    c = np.where(i < 8, i, ((ex + 7) << 3) + i - 8) | (np.signbit(q) << 7)
    return c.astype(np.uint8).reshape(v.shape), s


def unmx(c, s):
    v = dec8(c).reshape(*c.shape[:-1], -1, 32)
    return (v * np.ldexp(np.float32(1), s.astype(np.int32) - 127)[..., None]).reshape(c.shape)


def swizzle(c, s):
    """row-major codes [8192, 8192], scales [8192, 256] -> the kernels' layout"""
    w = c.reshape(512, 16, 64, 4, 2, 16).transpose(0, 2, 3, 4, 1, 5)
    return np.ascontiguousarray(w), np.ascontiguousarray(s.reshape(256, 32, 16, 16).transpose(0, 2, 1, 3))


def krun(lines, tag):
    p = wd / f"{tag}.txt"
    p.write_text("\n".join(lines) + "\n")
    for _ in range(20):
        r = subprocess.run(shlex.split(a.prefix) + [a.krun, str(p)], capture_output=True, text=True)
        if r.returncode != 75:                              # 75: the lock wrapper did not get the GPU
            break
    if r.returncode:
        sys.exit(f"krun exit {r.returncode}\n{r.stdout[-1500:]}\n{r.stderr[-1500:]}")
    return r.stdout


def head(k, block, grid, lds, kargs):
    return [f"kernel {a.build}/{k}.bin", f"block {block}", f"grid {grid}", f"lds {lds}", f"kargs {kargs}"]


def conv(c, s, src):
    return head("k_cb_sh8_conv_ergo", 32, 512, 0, 24) + [f"arg 0 ptr {c}", f"arg 8 ptr {s}", f"arg 16 ptr {src}"]


def sh8(k, n, y, ys, x, xs, w, ws):
    return head(f"k_cb_sh8_{k}_ergo", 128, -(-n // 256) * 256, 319488, 72) + [
        f"arg 0 ptr {y}", f"arg 8 ptr {ys}" if ys else "arg 8 null", f"arg 16 ptr {x}", f"arg 24 ptr {xs}", f"arg 32 ptr {w}",
        f"arg 40 ptr {ws}", "arg 48 ptr part", f"arg 56 ptr cnt{k}", f"arg 64 u32 {n}"]


def sh16(k, n, y, x, w):
    return head(f"k_cb_sh16_{k}_ergo", 128, -(-n // 256) * 256, 276480, 72) + [
        f"arg 0 ptr {y}", "arg 8 null", f"arg 16 ptr {x}", "arg 24 null", f"arg 32 ptr {w}", "arg 40 null", "arg 48 ptr part",
        f"arg 56 ptr cnt{k}", f"arg 64 u32 {n}"]


def cur(k, n, y, x, w):
    """the BF16 image ergo_dense_sel.inc picks (sites L0UP, L0DN)"""
    t = "l0up_e1" if k == "up" else "l0dn_e0"
    nm, bm, nt, sk, lds = (("m32_n128_k128_b4_w4_s4_wn2", 32, 64, 4, 174048) if n <= 32 else
                           ("m64_n64_k64_b8_w4_s2_wn2", 64, 128, 2, 147424) if n <= 64 else
                           ("m128_n128_k64_b6_w4_s2", 128, 64, 2, 221152) if n <= 256 else
                           ("m128_n128_k64_b6_w4_s1", 128, 64, 1, 221152))
    return head(f"k_cb_dense_{t}_{nm}_ergo", 128, -(-n // bm) * nt * sk, lds, 96) + [
        f"arg 0 ptr {y}", f"arg 8 ptr {x}", f"arg 16 ptr {w}"] + [f"arg {o} ptr {y}" for o in (24, 32, 40, 48)] + [
        "arg 56 ptr part", "arg 64 ptr gcnt", f"arg 72 u32 {n}", f"arg 76 u32 {n}", "arg 80 null", "arg 88 null"]


def quant(n):
    return head("k_cb_quant_mxfp8_bf16_ergo", 256, n, 0, 32) + ["arg 0 ptr xq", "arg 8 ptr xs", "arg 16 ptr x", f"arg 24 u32 {n}",
                                                               "arg 28 u32 0"]


def tensor(name):
    ix = json.load(open(Path(a.model) / "model.safetensors.index.json"))["weight_map"]
    with open(Path(a.model) / ix[name], "rb") as f:
        h = struct.unpack("<Q", f.read(8))[0]
        o = json.loads(f.read(h))[name]
        assert o["dtype"] == "BF16" and o["shape"] == [H, H], o
        return np.fromfile(f, np.uint16, H * H, offset=o["data_offsets"][0]).reshape(H, H)


SCR = [f"buf part {max(640, NMAX // 8) << 20} zero", "buf cntup 32768 zero", "buf cntdn 32768 zero", "buf gcnt 65536 zero"]


def sqnr(got, ref):
    return 10 * np.log10((ref ** 2).sum() / ((got - ref) ** 2).sum())


def check(layer):
    rng = np.random.default_rng(7 + layer)
    if a.model:
        wu, wd_ = (tensor(f"layers.{layer}.feed_forward.shared_{k}_proj").T for k in ("up", "down"))
    else:
        wu, wd_ = (enc(rng.standard_normal((H, H), np.float32) * np.float32(H ** -0.5)) for _ in "ud")
    x = rng.standard_normal((NMAX, H), np.float32)
    x = enc(x / np.sqrt((x * x).mean(-1, keepdims=True)))
    x.tofile(wd / "x.bin")
    np.ascontiguousarray(wu).tofile(wd / "wu.bin")
    np.ascontiguousarray(wd_).tofile(wd / "wd.bin")
    L = ["gpus 1", "on 0", f"buf x {NMAX * H * 2} file {wd}/x.bin", f"buf xq {NMAX * H} zero", f"buf xs {NMAX * 256} zero"] + SCR
    for k in "ud":
        L += [f"buf w{k} {H * H * 2} file {wd}/w{k}.bin", f"buf c{k} {H * H} zero", f"buf s{k} {H * 256} zero"]
        L += conv(f"c{k}", f"s{k}", f"w{k}") + ["run", f"dump c{k} {wd}/c{k}.bin", f"dump s{k} {wd}/s{k}.bin"]
    for i, n in enumerate(Ns):
        L += quant(n) + ["run"]
        for r in range(a.runs):
            t = f"{i}_{r}"
            L += [f"buf h{t} {NMAX * H} fill 0xEE", f"buf hs{t} {NMAX * 256} fill 0xEE", f"buf y{t} {NMAX * H * 2} fill 0xEE"]
            L += sh8("up", n, f"h{t}", f"hs{t}", "xq", "xs", "cu", "su") + ["run"]
            L += sh8("dn", n, f"y{t}", None, f"h{t}", f"hs{t}", "cd", "sd") + ["run"]
            L += [f"dump {b}{t} {wd}/{b}{t}.bin" for b in ("h", "hs", "y")]
        L += [f"buf m{i} {NMAX * H * 2} zero", f"buf z{i} {NMAX * H * 2} zero"]
        L += cur("up", n, f"m{i}", "x", "wu") + ["run"] + cur("dn", n, f"z{i}", f"m{i}", "wd") + ["run", f"dump z{i} {wd}/z{i}.bin"]
        if a.bf16:
            L += [f"buf p{i} {NMAX * H * 2} zero", f"buf q{i} {NMAX * H * 2} zero"] + sh16("up", n, f"p{i}", "x", "wu") + ["run"]
            L += sh16("dn", n, f"q{i}", f"p{i}", "wd") + ["run", f"dump m{i} {wd}/m{i}.bin", f"dump p{i} {wd}/p{i}.bin", f"dump q{i} {wd}/q{i}.bin"]
    krun(L, "check")
    bad = 0
    wq = {}
    for k, w in (("u", wu), ("d", wd_)):
        c, s = mx(dec(w))
        wq[k] = unmx(c, s).astype(np.float64)
        rc, rs = swizzle(c, s)
        gc, gs = np.fromfile(wd / f"c{k}.bin", np.uint8), np.fromfile(wd / f"s{k}.bin", np.uint8)
        # -0 and +0 count as equal
        dc, ds = int(((gc != rc.ravel()) & ((gc | rc.ravel()) & 127 != 0)).sum()), int((gs != rs.ravel()).sum())
        bad += bool(dc or ds)
        print(f"layer {layer} conv {k}: {dc} codes, {ds} scales differ; weight SQNR {sqnr(wq[k], dec(w).astype(np.float64)):.1f} dB")
    fu, fd = dec(wu).astype(np.float64), dec(wd_).astype(np.float64)
    xq = unmx(*mx(dec(x))).astype(np.float64)
    hx = np.maximum(xq @ wq["u"].T, 0) ** 2                  # exact up of the MXFP8 operands
    yx = np.maximum(dec(x).astype(np.float64) @ fu.T, 0) ** 2 @ fd.T
    for i, n in enumerate(Ns):
        e = []
        g = {b: [np.fromfile(wd / f"{b}{i}_{r}.bin", np.uint16 if b == "y" else np.uint8) for r in range(a.runs)] for b in ("h", "hs", "y")}
        for b, v in g.items():
            if any((v[0] != o).any() for o in v[1:]):
                e.append(f"{b}: runs differ")
            if (v[0][n * (256 if b == "hs" else H):] != (0xEEEE if b == "y" else 0xEE)).any():
                e.append(f"{b}: written past row {n}")
        h, hs = g["h"][0].reshape(NMAX, H)[:n], g["hs"][0].reshape(NMAX, 256)[:n]
        rc, rs = mx(hx[:n].astype(np.float32))
        hv = unmx(h, hs).astype(np.float64)
        step = np.repeat(np.ldexp(1.0, rs.astype(np.int32) - 127), 32, -1) * np.maximum(2.0 ** np.floor(np.log2(
            np.maximum(dec8(rc & 127), 2.0 ** -6))) / 8, 2.0 ** -9)
        off = np.abs(hv - hx[:n]) / step
        flips = int((h != rc).sum())
        if off.max() > 1.02:
            e.append(f"up: {off.max():.2f} code steps off")
        y = dec(g["y"][0].reshape(NMAX, H)[:n]).astype(np.float64)
        yr = hv @ wq["d"].T
        d = np.abs(y - yr).max() / np.abs(yr).max()
        if not d < 3e-3:
            e.append("down")
        z = dec(np.fromfile(wd / f"z{i}.bin", np.uint16).reshape(NMAX, H)[:n]).astype(np.float64)
        bad += bool(e)
        print(f"layer {layer} n {n}: {'; '.join(e) or 'ok'}; up max {off.max():.3f} steps, {flips} codes and {int((hs != rs).sum())} scales "
              f"off numpy's; down max err {d:.1e} of max; SQNR up + down {sqnr(y, yx[:n]):.1f} dB (BF16 images {sqnr(z, yx[:n]):.1f})")
        if a.bf16:
            g = {b: dec(np.fromfile(wd / f"{b}{i}.bin", np.uint16).reshape(NMAX, H)).astype(np.float64) for b in "mpq"}
            du, dd = np.abs(g["p"] - g["m"]).max() / g["m"].max(), np.abs(g["q"][:n] - z).max() / np.abs(z).max()
            ok = du < 5e-3 and dd < 5e-3 and not g["q"][n:].any()
            bad += not ok
            print(f"   BF16 of the same method: {'ok' if ok else 'WRONG'}; max difference from the current images {du:.1e} (up), {dd:.1e} "
                  f"(up + down) of max; SQNR {sqnr(g['q'][:n], yx[:n]):.1f} dB")
    return bad


def timing():
    L = ["gpus 1", "on 0", f"buf x {NMAX * H * 2} u16 0x3c00", f"buf xq {NMAX * H} fill 0x38", f"buf xs {NMAX * 256} fill 127",
         f"buf m {NMAX * H * 2} zero", f"buf ms {NMAX * 256} zero", f"buf y {NMAX * H * 2} zero"] + SCR
    for i in range(a.nw):
        for k in "ud":
            L += [f"buf w{k}{i} {H * H * 2} u16 0x3c00", f"buf c{k}{i} {H * H} fill 0x38", f"buf s{k}{i} {H * 256} fill 120"]
    order = []
    for n in Ns:
        cu = [(cur("up", n, "m", "x", f"wu{i}"), cur("dn", n, "y", "m", f"wd{i}")) for i in range(a.nw)]
        nw = [(sh8("up", n, "m", "ms", "xq", "xs", f"cu{i}", f"su{i}"), sh8("dn", n, "y", None, "m", "ms", f"cd{i}", f"sd{i}"))
              for i in range(a.nw)]
        nb = [(sh16("up", n, "m", "x", f"wu{i}"), sh16("dn", n, "y", "m", f"wd{i}")) for i in range(a.nw)]
        for what, seq in (("current", cu), ("new", nw)) + ((("bf16 new", nb),) if a.bf16 else ()):
            for part, idx in (("up", (0,)), ("down", (1,)), ("up + down", (0, 1))):
                L.append("stage clear")
                for p in seq:
                    for j in idx:
                        L += p[j] + ["stage"]
                L.append(f"timestaged {a.warm} {a.iters}")
                order.append((n, what, part))
    ts = [float(ln.split(":")[1].split()[0]) / a.nw for ln in krun(L, "time").splitlines() if ln.startswith("timestaged")]
    assert len(ts) == len(order)
    for (n, what, part), t in zip(order, ts):
        print(f"n {n:4d} {what:8s} {part:10s} {t:7.2f} us")
    return 0


if a.mode == "time":
    sys.exit(timing())
sys.exit(1 if sum(check(int(v)) for v in a.layers.split(",")) else 0)
