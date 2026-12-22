#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""dsp_attn_test.py: the drafter attention k_dsp_attn_bf16 + k_dsp_attn_merge_bf16 against a float64 numpy reference and against
k_dsp_gqa_splitkv + k_cb_df_gqa_splitkv_merge_fp8, on random rings, through krun.

  dsp_attn_test.py check --krun KRUN --new DIR --old DIR --work DIR [--run "wrapper .."] [--cases a,b]
  dsp_attn_test.py time  (same)  [--reqs 1,3,6] [--layers 5] [--iters 40]
  dsp_attn_test.py map --obj dspark/build/dspark_runner.o

check: every case is run with both kernel pairs; prints the error of each against the reference. time: the whole sequence
(attention + merge) of --layers layers with their own rings, so no ring is still in a cache. DIR holds the .bin images.
map: runs dsp_build_map of the engine's object file on the CPU (no GPU) against build_map below, on random requests."""
import argparse
import ctypes
import mmap
import os
import re
import subprocess
import sys
import tempfile
import numpy as np

W, RSTR = 32768, 32768 * 512
CATT = np.float32(np.frombuffer(np.uint32(0x3E0293EE).tobytes(), np.float32)[0])


def to_bf16(x):
    u = np.ascontiguousarray(x, np.float32).view(np.uint32).astype(np.uint64)
    return ((u + 0x7FFF + ((u >> 16) & 1)) >> 16).astype(np.uint16)


def from_bf16(u):
    return (u.astype(np.uint32) << 16).view(np.float32)


class Req:
    """slot, end [, begin, donor slot, prefix]: context keys [max(begin, end - W), end), those below prefix from the donor's ring"""

    def __init__(self, slot, end, begin=0, donor=0, prefix=0):
        self.slot, self.end, self.begin, self.donor, self.prefix = slot, end, begin, donor, prefix
        self.lo = max(begin, end - W if end >= W else 0)
        if self.lo >= end:
            self.lo = end
        self.b = min(max(prefix, self.lo), end)


def tiles(lo, hi):
    return ((hi + 31) >> 5) - (lo >> 5) if hi > lo else 0


def build_map(reqs, tmin, wmax=1024):
    """the host's dsp_build_map: records, tiles a split, workgroups, longest split list"""
    t = [(tiles(r.lo, r.b), tiles(r.b, r.end)) for r in reqs]
    seg = sum((a > 0) + (b > 0) for a, b in t)
    tot = 2 * sum(a + b for a, b in t)
    budget = wmax - 2 * len(reqs) - 2 * seg
    T = max(tmin, -(-tot // budget))
    m = np.zeros((64, 8), np.uint32)
    m[:, 0] = 0xFFFFFFFF
    wg = nmax = 0
    for i, (r, (a, b)) in enumerate(zip(reqs, t)):
        nd, no = -(-a // T), -(-b // T)
        n = nd + no + 1
        m[i, :6] = wg, nd | no << 16, r.slot | r.donor << 8, r.lo, r.b, r.end
        wg += 2 * n
        nmax = max(nmax, n)
    return m, T, wg, nmax


def old_splits(reqs):
    n = max(r.end - r.lo for r in reqs)
    return 2 if n < 4096 else 4 if n < 8192 else 8 if n < 16384 else 16 if n < 24576 else 32


def reference(reqs, kblk, q, kr, vr, kb, vb):
    out = np.zeros((len(reqs) * 8, 16, 128))
    qb = from_bf16(to_bf16(q * CATT)).astype(np.float64)
    for i, r in enumerate(reqs):
        pos = np.arange(r.lo, r.end)
        ks = np.where(pos < r.b, r.donor, r.slot)
        for h in range(2):
            K = np.concatenate([from_bf16(kr[ks, pos % W, h]), from_bf16(kb[i * 8:i * 8 + kblk, h])]).astype(np.float64)
            Vv = np.concatenate([from_bf16(vr[ks, pos % W, h]), from_bf16(vb[i * 8:i * 8 + kblk, h])]).astype(np.float64)
            S = qb[i * 8:i * 8 + 8, h * 8:h * 8 + 8].reshape(64, 128) @ K.T
            S[:, len(pos):][np.arange(kblk)[None, :] > (np.arange(64) // 8)[:, None]] = -np.inf
            P = np.exp2(S - S.max(1, keepdims=True))
            out[i * 8:i * 8 + 8, h * 8:h * 8 + 8] = (P @ Vv / P.sum(1, keepdims=True)).reshape(8, 8, 128)
    return out


class Spec:
    def __init__(self):
        self.l = ["gpus 1", "on 0"]
        self.size = {}

    def buf(self, name, size, init="zero"):
        self.size[name] = size
        self.l.append(f"buf {name} {size} {init}")

    def disp(self, image, block, grid, lds, kargs, args, reach, go):
        """reach: highest byte the kernel touches in each buffer; go: what to do with the dispatch"""
        for b, top in reach.items():
            assert 0 < top <= self.size[b], (image, b, top, self.size[b])
        self.l += [f"kernel {image}", f"block {block}", f"grid {grid}", f"lds {lds}", f"kargs {kargs}"]
        self.l += [f"arg {o} " + (f"ptr {v}" if isinstance(v, str) else f"u32 {v}") for o, v in args] + [go]


def new_pair(sp, d, c, K, mp, T, wg, nmax, tag, layer, go):
    nw = min(8, -(-nmax // 20))
    sp.disp(f"{d}/k_dsp_attn_bf16.bin", 32, wg, 0, 80,
            [(0, "OPN"), (8, "MLN"), (16, "Q"), (24, "KB"), (32, "VB"), (40, f"KR{layer}"), (48, f"VR{layer}"), (56, f"MAP{tag}"),
             (64, c), (68, T), (72, K), (76, RSTR)],
            {"OPN": wg * 32768, "MLN": wg * 512, "Q": c * 65536, "KB": (c - 1) * 4096 + 16384, "VB": (c - 1) * 4096 + 16384,
             f"KR{layer}": (int((mp[:c, 2] & 255).max()) + 1) * RSTR, f"VR{layer}": (int((mp[:c, 2] >> 8).max()) + 1) * RSTR,
             f"MAP{tag}": 2048}, go)
    sp.disp(f"{d}/k_dsp_attn_merge_bf16.bin", 32 * nw, c * 64, 0, 48,
            [(0, f"NEW{tag}"), (8, "OPN"), (16, "MLN"), (24, f"MAP{tag}"), (32, c), (36, nw)],
            {f"NEW{tag}": c * 32768, "OPN": wg * 32768}, go)


def old_pair(sp, d, c, K, ns, tag, layer, go, slots):
    sp.disp(f"{d}/k_dsp_gqa_splitkv.bin", 256, c * 2 * ns, 12800, 96,
            [(0, "OPO"), (8, "Q"), (16, "KB"), (24, "VB"), (32, f"KR{layer}"), (40, f"VR{layer}"), (48, f"SL{tag}"), (56, f"BP{tag}"),
             (64, c), (68, 16), (72, RSTR), (76, ns), (80, "MLO"), (88, K)],
            {"OPO": c * 2 * ns * 32768, "MLO": c * 2 * ns * 512, "Q": c * 65536, f"KR{layer}": slots * RSTR}, go)
    sp.disp(f"{d}/k_cb_df_gqa_splitkv_merge_fp8.bin", 512, c * 8, 64, 48,
            [(0, f"OLD{tag}"), (16, "OPO"), (24, "MLO"), (32, c * 8), (36, ns)], {f"OLD{tag}": c * 32768}, go)


def meta(sp, a, tag, reqs, mp):
    f = f"{a.work}/m{tag}"
    np.array([[r.slot | r.donor << 8, r.prefix] for r in reqs], np.uint32).tofile(f + ".sl")
    np.array([[r.end, r.begin] for r in reqs], np.uint32).tofile(f + ".bp")
    mp.tofile(f + ".map")
    for n, x in (("SL", "sl"), ("BP", "bp"), ("MAP", "map")):
        sp.buf(f"{n}{tag}", 4096, f"file {f}.{x}")
    sp.buf(f"NEW{tag}", len(reqs) * 32768, "fill 0x7f")
    sp.buf(f"OLD{tag}", len(reqs) * 32768, "fill 0x7f")


def run(a, sp, name):
    path = f"{a.work}/{name}.spec"
    open(path, "w").write("\n".join(sp.l) + "\n")
    p = subprocess.run([*a.run.split(), a.krun, path], capture_output=True, text=True)
    if p.returncode:
        sys.exit(f"krun exit {p.returncode}: {p.stdout[-600:]}{p.stderr[-600:]}")
    return p.stdout


def data(a, slots, cmax):
    rng = np.random.default_rng(7)
    kr = to_bf16(rng.standard_normal((min(slots, 6), W, 2, 128), np.float32))
    vr = to_bf16(rng.standard_normal((min(slots, 6), W, 2, 128), np.float32))
    if slots > 6:
        kr, vr = kr[np.arange(slots) % 6], vr[np.arange(slots) % 6]
    kb, vb = (to_bf16(rng.standard_normal((cmax * 8 + 32, 2, 128), np.float32)) for _ in range(2))
    q = rng.standard_normal((cmax * 8, 16, 128), np.float32)
    q *= np.array([0.2, 1, 3, 6, 12, 25, 0, 2], np.float32)[(np.arange(cmax * 8)[:, None] + 3 * np.arange(16)) % 8][:, :, None]
    for n, x in (("kr", kr), ("vr", vr), ("kb", kb), ("vb", vb), ("q", q)):
        x.tofile(f"{a.work}/{n}.dat")
    return kr, vr, kb, vb, q


def cases():
    c = {}
    c["one_short"] = ([Req(0, 300)], 6)
    c["tiny"] = ([Req(0, 1), Req(1, 5), Req(2, 0), Req(3, 31), Req(4, 32), Req(5, 33)], 6)
    c["one_full"] = ([Req(2, 32768)], 6)
    c["mixed"] = ([Req(0, 300), Req(1, 3000), Req(2, 20000), Req(3, 32768)], 6)
    c["wrap"] = ([Req(0, 40000), Req(1, 32769), Req(2, 100007), Req(3, 65536), Req(4, 70001, 60013), Req(5, 1000003)], 6)
    c["begin"] = ([Req(0, 9000, 8990), Req(1, 5000, 5000), Req(2, 5000, 6000), Req(3, 33000, 777), Req(4, 64, 32)], 6)
    c["donor"] = ([Req(0, 20000, 0, 3, 12345), Req(1, 50000, 0, 4, 40001), Req(2, 6000, 100, 5, 6000), Req(3, 6000, 100, 5, 90000),
                   Req(4, 45000, 0, 0, 5000), Req(5, 33333, 0, 1, 33332)], 6)
    c["k1"] = ([Req(0, 1000), Req(1, 40000)], 1)
    c["k7"] = ([Req(0, 1000), Req(1, 40000)], 7)
    c["six_full"] = ([Req(i, 40000 + 1017 * i) for i in range(6)], 6)
    c["fourteen"] = ([Req(i, 50000 + 777 * i) for i in range(14)], 6)
    for n in (3, 10, 20, 32, 33, 64):
        c[f"full_{n}"] = ([Req(i % 14, 32768 + 1999 * i) for i in range(n)], 6)
    c["many"] = ([Req(i % 14, 200 + 131 * i, 0, (i + 3) % 14, 97 * (i % 5)) for i in range(40)], 6)
    return c


def check(a):
    cs = {k: v for k, v in cases().items() if not a.cases or k in a.cases.split(",")}
    slots = 1 + max(max(r.slot, r.donor) for rs, _ in cs.values() for r in rs)
    cmax = max(len(rs) for rs, _ in cs.values())
    kr, vr, kb, vb, q = data(a, slots, cmax)
    sp = Spec()
    for n, x in (("KR0", "kr"), ("VR0", "vr"), ("KB", "kb"), ("VB", "vb"), ("Q", "q")):
        sp.buf(n, os.path.getsize(f"{a.work}/{x}.dat"), f"file {a.work}/{x}.dat")
    maps = {k: build_map(rs, a.tmin) for k, (rs, _) in cs.items()}
    ow = max(len(rs) * 2 * old_splits(rs) for rs, _ in cs.values())
    nw = max(m[2] for m in maps.values())
    for n, w in (("O", ow), ("N", nw)):
        sp.buf(f"OP{n}", w * 32768, "fill 0x7f")
        sp.buf(f"ML{n}", w * 512, "fill 0x7f")
    for k, (rs, K) in cs.items():
        mp, T, wg, nmax = maps[k]
        meta(sp, a, k, rs, mp)
        if not a.new_only:
            old_pair(sp, a.old, len(rs), K, old_splits(rs), k, 0, "run", slots)
        new_pair(sp, a.new, len(rs), K, mp, T, wg, nmax, k, 0, "run")
        sp.l += [f"dump NEW{k} {a.work}/new_{k}.out", f"dump OLD{k} {a.work}/old_{k}.out"]
    run(a, sp, "check")
    bad = 0
    print(f"{'case':10s} reqs   T  wgs  splits | new: rms rel err  worst row  max abs | old: rms rel err  worst row  max abs | new - old max")
    for k, (rs, K) in cs.items():
        ref = reference(rs, K, q, kr, vr, kb, vb)
        res = [from_bf16(np.fromfile(f"{a.work}/{w}_{k}.out", np.uint16)).astype(np.float64).reshape(ref.shape) for w in ("new", "old")]
        st = []
        for r in res:
            d = r - ref
            nr = np.sqrt((ref ** 2).sum(-1))
            row = np.sqrt((d ** 2).sum(-1)) / nr
            st.append((np.sqrt((d ** 2).sum() / (ref ** 2).sum()), row.max(), np.abs(d).max()))
        ok = np.isfinite(st[0]).all() and (a.new_only or (st[0][0] <= 1.5 * st[1][0] and st[0][1] <= 2.5 * st[1][1]))
        bad += not ok
        print(f"{k:10s} {len(rs):4d} {maps[k][1]:3d} {maps[k][2]:4d} {maps[k][3]:6d}  | " +
              " | ".join(f"{x:13.2e} {y:12.2e} {z:9.2e}" for x, y, z in st) +
              f" | {np.abs(res[0] - res[1]).max():9.2e} {'ok' if ok else 'FAIL'}")
    sys.exit(bad != 0)


def time_(a):
    for c in [int(x) for x in a.reqs.split(",")]:
        rs = [Req(i, 40000 + 1017 * i) for i in range(c)]
        if a.fills:
            f = [int(x) for x in a.fills.split(",")]
            rs = [Req(i, f[i % len(f)]) for i in range(c)]
        data(a, c, c)
        mp, T, wg, nmax = build_map(rs, a.tmin, a.wmax)
        sp = Spec()
        for l in range(a.layers):
            sp.buf(f"KR{l}", c * RSTR, f"file {a.work}/kr.dat")
            sp.buf(f"VR{l}", c * RSTR, f"file {a.work}/vr.dat")
        for n, x in (("KB", "kb"), ("VB", "vb"), ("Q", "q")):
            sp.buf(n, os.path.getsize(f"{a.work}/{x}.dat"), f"file {a.work}/{x}.dat")
        ns = old_splits(rs)
        for n, w in (("O", c * 2 * ns), ("N", wg)):
            sp.buf(f"OP{n}", w * 32768)
            sp.buf(f"ML{n}", w * 512)
        meta(sp, a, "t", rs, mp)
        what = []
        for which in ("old", "new"):
            for part in ("both", "attn"):
                if which == "old" and a.new_only:
                    continue
                sp.l.append("stage clear")
                n0 = len(sp.l)
                for l in range(a.layers):
                    old_pair(sp, a.old, c, 6, ns, "t", l, "stage", c) if which == "old" else \
                        new_pair(sp, a.new, c, 6, mp, T, wg, nmax, "t", l, "stage")
                if part == "attn":              # drop the merge's dispatch
                    st = [i for i in range(n0, len(sp.l)) if sp.l[i] == "stage"]
                    for i in st[1::2]:
                        sp.l[i] = "# stage"
                sp.l += [f"timestaged 3 {a.iters}"] * a.rep
                what.append((which, part))
        t = [float(x) / a.layers for x in re.findall(r"timestaged line \d+: ([\d.]+) us", run(a, sp, "time"))]
        t = [min(t[i * a.rep:(i + 1) * a.rep]) for i in range(len(what))]
        print(f"requests {c:2d} T {T} workgroups {wg} splits {nmax}: " + "  ".join(f"{w} {p} {x:.1f}" for (w, p), x in zip(what, t)) +
              "  us a layer", flush=True)


def host_map(obj):
    """dsp_build_map of the object file as a function (requests, K) -> records, T, workgroups, NW"""
    tool = lambda *c: subprocess.run(c, capture_output=True, text=True, check=True).stdout
    sym = {f[2]: int(f[0], 16) for f in (x.split() for x in tool("nm", obj).splitlines()) if len(f) == 3}
    lo, hi = sym["dsp_build_map"], sym["dsp_build_map_end"]
    text = tool("objdump", "-r", "-j", ".text", obj)
    assert not [x for x in re.findall(r"^([0-9a-f]{16}) R_", text, re.M) if lo <= int(x, 16) < hi], "relocations"
    with tempfile.TemporaryDirectory() as d:
        tool("objcopy", "-O", "binary", "-j", ".text", obj, f"{d}/t")
        code = open(f"{d}/t", "rb").read()[lo:hi]
    # push rdx; call code; pop r8; [r8] = eax, edx, ecx; ret
    stub = bytes.fromhex("52e80f00000041584189004189500441894808c3").ljust(21, b"\x90")
    m = mmap.mmap(-1, 1 << 16, prot=mmap.PROT_READ | mmap.PROT_WRITE | mmap.PROT_EXEC)
    m.write(stub + code)
    f = ctypes.CFUNCTYPE(None, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p)(ctypes.addressof(ctypes.c_char.from_buffer(m)))

    def call(reqs):
        sl = np.array([[r.slot | r.donor << 8, r.prefix] for r in reqs] or [[0, 0]], np.uint32)
        bp = np.array([[r.end, r.begin] for r in reqs] or [[0, 0]], np.uint32)
        args = np.zeros(16, np.uint64)
        args[3], args[4] = sl.ctypes.data, bp.ctypes.data       # CbDsArgs: req_slots, req_base_pos, c_draft
        args.view(np.uint32)[13] = len(reqs)
        mp, out = np.full((66, 8), 0x55555555, np.uint32), np.zeros(3, np.uint32)
        f(args.ctypes.data, mp.ctypes.data, out.ctypes.data)
        assert (mp[64:] == 0x55555555).all(), "write past the map"
        return mp[:64], int(out[1]), int(out[0]), int(out[2])
    call.code = m                                               # f holds only the address
    return call


def map_(a):
    call, rng = host_map(a.obj), np.random.default_rng(3)
    sets = [rs for rs, _ in cases().values()]
    for c in range(1, 65):
        sets += [[Req(i, 40000 + 1017 * i) for i in range(c)], [Req(i, 10 ** 6 + i, 0, i ^ 1, 10 ** 6 - 7) for i in range(c)]]
    for _ in range(a.iters * 100):
        rs = []
        for _ in range(int(rng.integers(1, 65))):
            end = int(rng.integers(0, [40, 3000, 33000, 70000, 1 << 20][rng.integers(5)]))
            beg = int(rng.integers(0, end + 40)) if rng.random() < 0.5 else 0
            pre = int(rng.integers(0, end + 40)) if rng.random() < 0.5 else 0
            rs.append(Req(int(rng.integers(64)), end, beg, int(rng.integers(64)), pre))
        sets.append(rs)
    most = 0
    for rs in sets:
        mp, T, wg, nmax = build_map(rs, a.tmin, a.wmax)
        hm, ht, hwg, hnw = call(rs)
        n = 64 if len(rs) > 32 else 32
        assert (ht, hwg, hnw) == (T, wg, min(8, -(-nmax // 20))), (ht, hwg, hnw, T, wg, nmax)
        assert (hm[:len(rs), :6] == mp[:len(rs), :6]).all() and (hm[len(rs):n, 0] == 0xFFFFFFFF).all()
        assert wg <= a.wmax
        most = max(most, wg)
        for r, m in zip(rs, hm):                                # the splits of a part cover its tiles, none is empty
            assert max(0, r.end - W, r.begin) == r.lo or r.lo == r.end
            for lo, hi, k in ((r.lo, r.b, int(m[1]) & 0xFFFF), (r.b, r.end, int(m[1]) >> 16)):
                assert (k - 1) * T < tiles(lo, hi) <= k * T, (r.__dict__, k, T)
    assert call([])[2] == 0 and call([Req(0, 5), Req(1, 0x80000000)])[2] == 0
    print(f"map: {len(sets)} request sets equal, up to {most} workgroups")


ap = argparse.ArgumentParser()
ap.add_argument("mode", choices=("check", "time", "map"))
for o in ("krun", "new", "old", "work", "obj"):
    ap.add_argument(f"--{o}", default="")
ap.add_argument("--run", default="")
ap.add_argument("--cases", default="")
ap.add_argument("--fills", default="")
ap.add_argument("--reqs", default="1,3,6,10,14,20,32")
ap.add_argument("--layers", type=int, default=5)
ap.add_argument("--iters", type=int, default=40)
ap.add_argument("--rep", type=int, default=2)
ap.add_argument("--tmin", type=int, default=8)
ap.add_argument("--wmax", type=int, default=1024)
ap.add_argument("--new-only", action="store_true")
a = ap.parse_args()
need = ("obj",) if a.mode == "map" else ("krun", "new", "old", "work")
if not all(getattr(a, o) for o in need):
    ap.error(f"{a.mode} needs " + ", ".join(f"--{o}" for o in need))
if a.work:
    os.makedirs(a.work, exist_ok=True)
{"check": check, "time": time_, "map": map_}[a.mode](a)
