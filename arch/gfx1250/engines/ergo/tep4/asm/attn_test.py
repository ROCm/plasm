# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""On-device check + timing of the hand-written attention kernels (ergo_asm_attn_*) via krun.

    python3 build_attn.py && (cd .. && make krun)        # writes ../build/asm_attn/ergo_asm_attn_*.bin
    PLASM_GPU_BASE=0 python3 attn_test.py                 # correctness cases + timing at 64 seqs x 162048 tokens
    PLASM_GPU_BASE=0 python3 attn_test.py --cases= --perf 7:8,7pb:8,1:10   # timing only (variant:workgroups per (seq, kvh))

Variants: 7 = verify_q7 + merge_q7 (fp32 split partials), 7pb = verify_q7_pb + merge_q7_pb (bf16 split partials),
1 = decode_q1 + merge_q1.

Per GPU (TP4): 16 Q heads, 2 KV heads, head dim 128. Query token j of a sequence of length L sits at position
L - QLEN + j and sees rows [max(0, pos + 1 - window), pos] (window 0 = global attention).

Input contract (README "Hand-written attention"):
  * Q  fp8 e4m3 [num_seq, QLEN, 16, 128]; O bf16 [num_seq, QLEN, 16, 128].
  * KV cache fp8 e4m3, 128-token pages, no scales, "shuffled":
      K [num_pages, 2, 128/16, 128 (page row), 16]    (K[page][h][c][r][b] = k[row r][dim 16c + b])
      V [num_pages, 2, 128/16, 128 (dim), 16]         (V[page][h][g][d][b] = v[row 16g + b][dim d])
    block_table int32 [num_seq, max_pages] plus G - 1 readable entries past every row's end (pad one row);
    seq_lens int32 [num_seq]. Rows past L of the last page may hold anything (NaN included).
  * Split-KV, dynamic: the host plan (plan() below) gives sequence s NSPLIT[s] workgroups per kv head; MAP lists
    them, (seq * 2 + kvh) << 8 | k, k-major (interleaved over sequences). Each workgroup claims G-page granules of
    its (seq, kvh) from an atomic counter (int32 every 256 B, zero at launch) and writes bf16 O itself when
    NSPLIT[s] == 1, else O/l (OP [num_seq, max_splits, QLEN, 16, 128], f32, or bf16 for the _pb pair) and lse
    (f32 LSE [.., QLEN, 16]).
  * The merge kernel (grid (QLEN * 16, num_seq)) combines the splits of sequences with NSPLIT > 1 into O and
    zeroes the counters, so attention + merge can be relaunched as a pair.
  * Kernarg g = G the kernel was built with (verify_q7: 4, decode_q1: 2); c = log2(e) / sqrt(128);
    log2kvh = 1; max_splits = max(NSPLIT).
"""

import argparse
import math
import re
import subprocess
import sys
from pathlib import Path

import numpy as np

E = Path(__file__).resolve().parent
sys.path.insert(0, str(E.parent / "hwtest"))
import ergo_hwtest as H

ap = argparse.ArgumentParser()
ap.add_argument("--cases", default="7,7pb,1", help="variants to check (7: verify_q7, 7pb: verify_q7_pb, 1: decode_q1)")
ap.add_argument("--perf", default="7:8,7pb:8,1:10", help="variant:workgroups per (seq, kvh),... timed at 64 x 162048")
ap.add_argument("--iters", type=int, default=20)
ap.add_argument("--work", default=str(E.parent / "build" / "asm_attn" / "work"))
ap.add_argument("--bins", default=str(E.parent / "build" / "asm_attn"))
ap.add_argument("--krun", default=str(E.parent / "build" / "krun"))
ap.add_argument("--dry-run", action="store_true")
a = ap.parse_args()

KVH, QH, D, PG = 2, 16, 128, 128
C = math.log2(math.e) / math.sqrt(D)
KERN = {"7": ("ergo_asm_attn_verify_q7", 4), "7pb": ("ergo_asm_attn_verify_q7_pb", 4), "1": ("ergo_asm_attn_decode_q1", 2)}


def vq(var):
    """variant -> (QLEN, bf16 partials)"""
    return int(var.rstrip("pb")), var.endswith("pb")
SLOTS = {7: 1024, 1: 1280}   # resident workgroups on MI455X (verify_q7: 4 a CU, 64 KB + 16 B LDS; decode_q1: 5)


def iface(name):
    import re

    txt = (E / f"{name}.inc").read_text()
    pre = name.upper() + "_"
    return {
        m.group(1)[len(pre) :]: int(m.group(2))
        for m in re.finditer(r"^%define\s+(\w+)\s+(\d+)", txt, re.MULTILINE)
        if m.group(1).startswith(pre)
    }


H.kernel_iface = iface


def seq_pages(L, qlen, window):
    """Pages any of the sequence's qlen tokens can see."""
    if L == 0:
        return 0
    lo = max(0, L - qlen + 1 - (window if window else 1 << 31))
    return (L - 1) // PG - lo // PG + 1


def plan(seq_lens, qlen, window, G, slots, nsplit=None):
    """Workgroups per sequence (per kv head), proportional to its pages so that the grid fills `slots` once, at
    most one per G-page granule; MAP interleaves the workgroups of each (seq, kvh) across the dispatch order."""
    npg = [seq_pages(L, qlen, window) for L in seq_lens]
    tot = max(1, sum(npg))
    if nsplit is None:
        nsplit = [0 if n == 0 else max(1, min(255, (n + G - 1) // G, round(slots / KVH * n / tot))) for n in npg]
    nsplit = [max(1, w) for w in nsplit]
    order = [((s * KVH + h) << 8) | k for k in range(max(nsplit)) for s, w in enumerate(nsplit) if k < w
             for h in range(KVH)]
    return np.array(order, np.int32), np.array(nsplit, np.int32)


def stage(sp):
    """Turn the dispatch just added into a staged one (krun 'stage' / 'timestaged')."""
    assert sp.lines[-1] == "run"
    sp.lines[-1] = "stage"


def add_launch(sp, var, ns, max_pages, window, mp, nsp, time=None, cnt="cnt", rotate=None):
    kname, G = KERN[var]
    sp.dispatch(kname, a.bins, [len(mp)], {
        "o": "o", "q": "q", "k": "kc", "v": "vc", "bt": "bt", "sl": "sl", "max_pages": max_pages,
        "window": window, "c": C, "log2kvh": 1, "op": "op", "lse": "lse", "map": "map", "nsplit": "nsplit",
        "cnt": cnt, "g": G, "max_splits": int(nsp.max())}, time, rotate=rotate, consumes=rotate is not None)


def add_merge(sp, var, ns, nsp, time=None):
    qlen, pb = vq(var)
    sp.dispatch(f"ergo_asm_attn_merge_q{qlen}{'_pb' if pb else ''}", a.bins, [qlen * QH, ns], {
        "o": "o", "op": "op", "lse": "lse", "nsplit": "nsplit", "cnt": "cnt", "max_splits": int(nsp.max()),
        "log2kvh": 1}, time)


def case(var, seq_lens, window, rng, amp=1.0, nsplit=None, tag=""):
    kname, G = KERN[var]
    qlen, pb = vq(var)
    ns = len(seq_lens)
    max_pages = max(1, max(-(-L // PG) for L in seq_lens))
    npool = ns * max_pages + 3
    T = max_pages * PG
    q = H.e4m3_encode(rng.standard_normal((ns, qlen, QH, D)) * amp)
    k = H.e4m3_encode(rng.standard_normal((ns, T, KVH, D)) * amp)
    v = H.e4m3_encode(rng.standard_normal((ns, T, KVH, D)))
    bt = rng.permutation(npool)[: ns * max_pages].reshape(ns, max_pages).astype(np.int32)
    kc = np.full((npool, KVH, D // 16, PG, 16), 0x7F, np.uint8)   # e4m3 NaN: rows past L must not leak
    vc = np.full((npool, KVH, PG // 16, D, 16), 0x7F, np.uint8)
    for s, L in enumerate(seq_lens):
        for p in range(-(-L // PG)):
            rows = min(PG, L - p * PG)
            kk = k[s, p * PG : p * PG + PG].reshape(PG, KVH, D // 16, 16).transpose(1, 2, 0, 3)
            vv = v[s, p * PG : p * PG + PG].reshape(PG // 16, 16, KVH, D).transpose(2, 0, 3, 1)
            kc[bt[s, p], :, :, :rows] = kk[:, :, :rows]
            vt = vc[bt[s, p]]
            vv_full = np.where((np.arange(PG) < rows).reshape(1, PG // 16, 1, 16), vv, vt)
            vc[bt[s, p]] = vv_full
    mp, nsp = plan(seq_lens, qlen, window, G, SLOTS[qlen], nsplit)
    ms = int(nsp.max())
    sp = H.Spec(a.work, f"attn_q{var}_{tag.replace(' ', '_').replace(',', '')}")
    sp.buf("q", q)
    sp.buf("kc", kc)
    sp.buf("vc", vc)
    sp.buf("bt", np.concatenate([bt, np.zeros((1, max_pages), np.int32)]))   # granule reads may run past a row
    sp.buf("sl", np.array(seq_lens, np.int32))
    sp.buf("map", mp)
    sp.buf("nsplit", nsp)
    sp.buf("cnt", nbytes=ns * KVH * 256)
    sp.buf("o", nbytes=ns * qlen * QH * D * 2, fill=0xFF)
    sp.buf("op", nbytes=ns * ms * qlen * QH * D * (2 if pb else 4), fill=0xFF)
    sp.buf("lse", nbytes=ns * ms * qlen * QH * 4, fill=0xFF)
    for _ in range(2):   # twice: the second launch relies on the merge having zeroed the counters
        add_launch(sp, var, ns, max_pages, window, mp, nsp)
        add_merge(sp, var, ns, nsp)
    sp.dump("o", np.uint16, (ns, qlen, QH, D))
    sp.dump("cnt", np.int32, (ns * KVH * 64,))
    out = sp.run(a.krun, a.dry_run)
    if out is None:
        return True
    got = H.bf16_decode(out["o"]).astype(np.float64)
    qd, kd, vd = (H.e4m3_decode(x).astype(np.float64) for x in (q, k, v))
    num = den = emax = 0.0
    finite = bool(np.isfinite(got).all())
    for s, L in enumerate(seq_lens):
        hi = np.arange(L - qlen + 1, L + 1)
        lo = np.maximum(hi - window, 0) if window else np.zeros(qlen, np.int64)
        rows = np.arange(L)
        valid = (rows[None] >= lo[:, None]) & (rows[None] < hi[:, None])        # [qlen, L]
        for h in range(KVH):
            sc = np.einsum("tgd,rd->tgr", qd[s, :, 8 * h : 8 * h + 8], kd[s, :L, h]) / math.sqrt(D)
            sc = np.where(valid[:, None], sc, -np.inf)
            p = np.exp(sc - sc.max(-1, keepdims=True))
            ref = (p / p.sum(-1, keepdims=True)) @ vd[s, :L, h]
            g = got[s, :, 8 * h : 8 * h + 8]
            emax = max(emax, float(np.nanmax(np.abs(g - ref))))
            num += float(np.nansum((g - ref) ** 2))
            den += float((ref**2).sum())
    rel = math.sqrt(num / den)
    cnt_ok = not out["cnt"].any()
    # fp8 P in the PV product is the dominant error (the algorithm alone: max 0.065, rel_L2 0.023 on these cases)
    ok = finite and cnt_ok and emax <= 0.15 and rel <= 0.03
    print(f"  {'PASS' if ok else 'FAIL'} q{var:3s} {tag:30s} splits<={ms:<3d} max|err| vs fp64 {emax:.2e}, rel_L2 {rel:.2e}"
          + ("" if finite else ", NON-FINITE") + ("" if cnt_ok else ", counters not reset"))
    return ok


def perf(var, W, rng, B=64, L=162048):
    kname, G = KERN[var]
    qlen, pb = vq(var)
    npg = -(-L // PG)
    pool = B * npg
    bt = rng.permutation(pool).astype(np.int32).reshape(B, npg)
    mp, nsp = plan([L] * B, qlen, 0, G, SLOTS[qlen], [W] * B)
    ms = int(nsp.max())
    sp = H.Spec(a.work, f"perf_attn_q{var}_w{W}")
    sp.buf("q", nbytes=B * qlen * QH * D, fill=0x30)
    sp.buf("kc", nbytes=pool * KVH * D * PG, fill=0x30)
    sp.buf("vc", nbytes=pool * KVH * D * PG, fill=0x30)
    sp.buf("bt", np.concatenate([bt, np.zeros((1, npg), np.int32)]))
    sp.buf("sl", np.full(B, L, np.int32))
    sp.buf("map", mp)
    sp.buf("nsplit", nsp)
    sp.buf("o", nbytes=B * qlen * QH * D * 2)
    sp.buf("op", nbytes=B * ms * qlen * QH * D * (2 if pb else 4))
    sp.buf("lse", nbytes=B * ms * qlen * QH * 4)
    sp.buf("cnt", nbytes=B * KVH * 256)
    # attention + merge as one iteration (the merge zeroes the counters for the next attention launch)
    add_launch(sp, var, B, npg, 0, mp, nsp)
    stage(sp)
    add_merge(sp, var, B, nsp)
    stage(sp)
    sp.lines.append(f"timestaged 3 {a.iters}")
    sp.lines.append("stage clear")
    # attention alone: a fresh zeroed counter buffer for every launch (rotate; no untimed run)
    rot = [f"cnt{i}" for i in range(3 + a.iters)]
    for r in rot:
        sp.buf(r, nbytes=B * KVH * 256)
    add_launch(sp, var, B, npg, 0, mp, nsp, (3, a.iters), cnt=rot[0], rotate={"cnt": rot})
    add_merge(sp, var, B, nsp, (3, a.iters))
    kv = B * KVH * L * D * 2
    print(f"q{var}: {B} seqs x {L} tokens, {W} workgroups per (seq, kvh) = {len(mp)}: {kv / 1e9:.2f} GB of KV, "
          f"{kv / 20e12 * 1e6:.1f} us at 20 TB/s")
    spec = sp.dir / "spec.txt"
    spec.write_text("\n".join(sp.lines) + "\n")
    if a.dry_run:
        print(f"  (dry run) spec: {spec}")
        return True
    r = subprocess.run([a.krun, str(spec)], capture_output=True, text=True, check=False)
    if r.returncode:
        print(r.stdout + r.stderr)
        return False
    t = [float(m.group(1)) for m in re.finditer(r"([\d.]+) us an? (?:iteration|dispatch)", r.stdout)]
    pair, att, mrg = t
    print(f"  attention + merge {pair:.1f} us ({kv / pair / 1e6:.2f} TB/s); attention alone {att:.1f} us, "
          f"merge alone {mrg:.1f} us  (krun wall time, back-to-back)")
    return True


rng = np.random.default_rng(0)
res = []
for ql in [x for x in a.cases.split(",") if x]:
    n = vq(ql)[0]
    lens = [n, n + 1, 100, 127, 128, 129, 255, 256, 513, 640, 1000, 2049]
    edge = [130, 131, 133, 134, 637, 638, 639, 640, 641, 645]
    res.append(case(ql, lens, 0, rng, tag="global, short..2k"))
    res.append(case(ql, lens, 512, rng, tag="SWA 512, short..2k"))
    res.append(case(ql, edge, 512, rng, nsplit=[5] * 10, tag="SWA page-edge, 5 splits"))
    res.append(case(ql, [16384, 5000, 9999], 0, rng, amp=3.0, tag="global 16k, amp 3"))
    res.append(case(ql, [16384, 5000, 9999], 512, rng, amp=3.0, tag="SWA 512 16k, amp 3"))
    res.append(case(ql, [16384, 8191, 129], 0, rng, amp=2.0, nsplit=[1, 1, 1], tag="global 16k, no split"))
    res.append(case(ql, [16384, 8191, 129], 0, rng, amp=2.0, nsplit=[64, 64, 64], tag="global 16k, 64 splits"))
for spec in [x for x in a.perf.split(",") if x]:
    ql, W = spec.split(":")
    W = int(W)
    res.append(perf(ql, W, rng))
print("ALL PASS" if all(res) else "FAILED")
sys.exit(0 if all(res) else 1)
