# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""On-device check + timing of the hand-written MoE expert GEMMs (ergo_asm_moe_up / ergo_asm_moe_dn) via krun.

    python3 build_moe_ksp.py && (cd .. && make krun)   # writes ../build/asm_moe_ksp/ergo_asm_moe_{up,dn}.bin
    PLASM_GPU_BASE=0 python3 moe_ksp_test.py                 # correctness cases + timing (S = 32 / 448)
    PLASM_GPU_BASE=0 python3 moe_ksp_test.py --cases= --ab --perf 448:64,448:45:1.0   # AID-aware vs plain, skewed

Routing: EP4, top 8 of 256 experts per token, about S * 8 / 4 local (token, expert) rows over exactly n_act of the
64 local experts (S = 448 = conc 64 x 7 verify rows: ~14 rows an expert). S:n_act:alpha draws the expert of
each extra pick from Zipf(alpha) over the active experts (skewed popularity, several tiles for hot experts).
Chain per case: up (MXFP8 X pre-gathered in tile order x packed MXFP4 W, relu^2 -> MXFP8 inter) -> down (inter
x packed W -> bf16 Y, live rows only). Both checked tile by tile against numpy (tolerances of
hwtest/ergo_hwtest.py test_moe). Launch: G = 256 persistent workgroups of 128 threads.

Input contract (differs from the Gluon ergo_moe_up_* / ergo_moe_dn_*):
  * X / XS of up are pre-gathered in tile order ([max_tiles * 32, H] / [.., H / 32]); pad rows X = 0, XS = 127
    (so the pad rows of inter come out 0, which down relies on for power, not for correctness).
  * W (and Wd) packed: [E][N / 32][K / 128] units of 2176 B = 2048 B of the 16x16-preshuffled FP4 W (two n16
    groups, 128 k each) + the 128 B n32k4 scale block of the same (n32, k128) (pack below), then placed in the
    AID-aware layout (aid_pack.py; 1.34 GB for 64 experts, 2 MiB-aligned buffer); WS kernarg unused.
  * tile order: the tiles of even experts first (an expert's tiles consecutive); any order is correct, this one
    keeps every expert on the AID that holds its W (README "AID-aware W layout and item mapping").
  * wphase: pointer to the u64 phase mask of W's 32 MiB chunks, measured on the W buffer by the iod_* kernels
    (iod_probe.hip; once per weight buffer, about 10 ms here, in the same spec before the GEMMs); iod_swap then
    moves the halves of phase-1 chunks (aid_pack.py packs for phase 0).
  * G % 8 == 0 (G = 256).
  * down: TileCnt[max_tiles] = live rows per tile (kernarg tilecnt); rows past it are not written.
"""

import argparse
import contextlib
import io
import re
import sys
from pathlib import Path

import numpy as np

E = Path(__file__).resolve().parent
sys.path.insert(0, str(E.parent / "hwtest"))
import ergo_hwtest as H
from aid_pack import aid_pack

ap = argparse.ArgumentParser()
ap.add_argument("--cases", default="32:8,40:16,448:64,448:45:1.5", help="S:active_experts[:alpha],... (correctness)")
ap.add_argument("--perf", default="32:64,448:64,448:45", help="S:active_experts[:alpha],... (timing, also checked)")
ap.add_argument("--ab", action="store_true", help="also run + time the plain (AID-unaware) kernels on plain W")
ap.add_argument(
    "--force-phase",
    type=lambda v: int(v, 0),
    default=None,
    help="skip the probe, use this wphase mask (0xffffffffffffffff on a phase-0 buffer: every W read remote, still correct)",
)
ap.add_argument("--iters", type=int, default=50)
ap.add_argument("--work", default=str(E.parent / "build" / "asm_moe_ksp" / "work"))
ap.add_argument("--bins", default=str(E.parent / "build" / "asm_moe_ksp"))
ap.add_argument("--krun", default=str(E.parent / "build" / "krun"))
ap.add_argument("--dry-run", action="store_true")
a = ap.parse_args()

HD, ID, BM, G = H.H, H.I_DIM, 32, 256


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


def pack(wb, ws):
    """true [E, N, K/2] FP4 + [E, N, K/32] e8m0 -> [E, N/32, K/128, 2176] (preshuffled W | n32k4 scales)."""
    e, n, kb = wb.shape
    k = kb * 2
    w4 = (
        H.shuffle_w(wb)
        .reshape(e, n // 32, 2, k // 128, 1024)
        .transpose(0, 1, 3, 2, 4)
        .reshape(e, n // 32, k // 128, 2048)
    )
    s4 = H.shuffle_ws(ws).reshape(e, n // 32, k // 128, 128)
    return np.ascontiguousarray(np.concatenate([w4, s4], -1))


def routing(S, n_act, rng, alpha=0.0):
    """EP4 routing over exactly n_act of the 64 local experts: each token picks its top 8 of 256 experts, a
    quarter of the S * 8 picks are local (distinct (token, expert) pairs, 2 per token, every active expert
    picked at least once; alpha > 0: the other picks from Zipf(alpha) over a random order of the active
    experts). Tiles of 32 rows, an expert's tiles consecutive, the tiles of even experts first."""
    P = S * 8 // 4
    assert n_act <= P
    act = np.sort(rng.choice(64, n_act, replace=False))
    if alpha:
        w = (np.arange(n_act) + 1.0) ** -alpha
        e_of = np.concatenate([act, rng.choice(rng.permutation(act), P - n_act, p=w / w.sum())])
        rng.shuffle(e_of)
        a_, b_ = e_of[:S], e_of[S:]  # token t picks a_[t], b_[t]: swap b_ entries until they differ
        for _ in range(100000):
            dup = np.flatnonzero(a_ == b_)
            if not len(dup):
                break
            t, j = dup[0], rng.integers(S)
            if b_[j] != a_[t] and a_[j] != b_[t]:
                b_[t], b_[j] = b_[j], b_[t]
        else:
            raise RuntimeError("skew too high: an expert has more picks than tokens")
        pairs = set(zip(list(range(S)) * 2, e_of.tolist()))
    else:
        while True:
            e_of = np.concatenate([act, rng.choice(act, P - n_act)])
            tok = rng.permutation(np.arange(P) % S)
            pairs = set(zip(tok.tolist(), e_of.tolist()))
            if len(pairs) == P and max(np.bincount(tok, minlength=S)) <= 8:
                break
    tile_e, tile_tok = [], []
    for e in sorted(act, key=lambda e: (e & 1, e)):
        rows = sorted(t for t, ee in pairs if ee == e)
        for i in range(0, len(rows), BM):
            ch = rows[i : i + BM]
            tile_e.append(int(e))
            tile_tok += ch + [-1] * (BM - len(ch))
    return tile_e, tile_tok


def case(S, n_act, alpha, rng, time):
    tile_e, tile_tok = routing(S, n_act, rng, alpha)
    nt = len(tile_e)
    mt = nt + 3
    rows = mt * BM
    tok = np.array(tile_tok + [-1] * (3 * BM))
    live = tok >= 0
    xq, xs = H.mxfp8_quant(rng.standard_normal((S, HD)) * 2.0)
    xg = np.where(live[:, None], xq[np.maximum(tok, 0)], 0).astype(np.uint8)
    xsg = np.where(live[:, None], xs[np.maximum(tok, 0)], 127).astype(np.uint8)
    wu = rng.integers(0, 256, (64, ID, HD // 2), dtype=np.uint8)
    wus = rng.integers(118, 124, (64, ID, HD // 32), dtype=np.uint8)
    wd = rng.integers(0, 256, (64, HD, ID // 2), dtype=np.uint8)
    wds = rng.integers(118, 124, (64, HD, ID // 32), dtype=np.uint8)
    tcnt = live.reshape(mt, BM).sum(1).astype(np.int32)

    sp = H.Spec(a.work, f"moe_ksp_s{S}_e{n_act}_a{alpha:g}")
    sp.buf("x", xg)
    sp.buf("xs", xsg)
    wup, wdp = pack(wu, wus), pack(wd, wds)
    wbytes = {}
    for nm, wp in (("wu", wup), ("wd", wdp)):
        wa = aid_pack(wp)
        wbytes[nm] = wa.nbytes
        sp.buf(nm, wa)
        del wa
    if a.ab:
        sp.buf("wu_plain", wup)
        sp.buf("wd_plain", wdp)
    del wup, wdp
    sp.buf("tile_e", np.array(tile_e + [-1] * 3, np.int32))
    sp.buf("tile_tok", tok.astype(np.int32))
    sp.buf("tile_cnt", tcnt)
    sp.buf("meta", np.array([nt, 0, 0, 0], np.int32))
    sp.buf("inter", nbytes=rows * ID, fill=0x7F)  # e4m3 NaN: unwritten rows show
    sp.buf("inter_s", nbytes=rows * ID // 32, fill=0xFF)
    sp.buf("y", nbytes=rows * HD * 2, fill=0xFF)
    null = ("u64", 0)
    for w in ("wu", "wd"):  # chunk-phase masks of the two W buffers (inputs of the AID-aware kernels)
        if a.force_phase is None:
            iod_phase(sp, w, wbytes[w])
        else:
            sp.buf(f"wphase_{w}", np.array([a.force_phase], np.uint64))
            sp.buf(f"agree_{w}", nbytes=256)
        sp.dispatch(  # move the halves of phase-1 chunks to where the kernels read them
            "ergo_asm_iod_swap",
            a.bins,
            [4096],
            {"base": w, "nbytes": ("u64", wbytes[w]), "mask": f"wphase_{w}", "stride": ("u64", 4096 * 64)},
        )
    common = {
        "tilee": "tile_e",
        "tiletok": "tile_tok",
        "meta": "meta",
        "max_tiles": mt,
        "n_x_rows": S,
        "g": ("i64", G),
    }
    tm = (3, a.iters) if time else None
    runs = [("", a.bins)] + ([("_plain", str(Path(a.bins) / "plain"))] if a.ab else [])
    for sfx, bins in runs[::-1]:  # plain first (A/B in one process)
        if sfx:
            for n, sz, fl in (
                ("inter", rows * ID, 0x7F),
                ("inter_s", rows * ID // 32, 0xFF),
                ("y", rows * HD * 2, 0xFF),
            ):
                sp.buf(n + sfx, nbytes=sz, fill=fl)
        sp.dispatch(
            "ergo_asm_moe_up",
            bins,
            [G],
            dict(
                y="inter" + sfx, ys="inter_s" + sfx, x="x", xs="xs", w="wu" + sfx, ws=null, wphase="wphase_wu", **common
            ),
            tm,
        )
        if tm:
            sp.timed[len(sp.lines)] = "up" + sfx
        sp.dispatch(
            "ergo_asm_moe_dn",
            bins,
            [G],
            dict(
                y="y" + sfx,
                ys=null,
                x="inter" + sfx,
                xs="inter_s" + sfx,
                w="wd" + sfx,
                ws=null,
                wphase="wphase_wd",
                tilecnt="tile_cnt",
                **common,
            ),
            tm,
        )
        if tm:
            sp.timed[len(sp.lines)] = "dn" + sfx
        for n, dt, sh in (
            ("inter", np.uint8, (rows, ID)),
            ("inter_s", np.uint8, (rows, ID // 32)),
            ("y", np.uint16, (rows, HD)),
        ):
            sp.dump(n + sfx, dt, sh)
    for w in ("wu", "wd"):
        sp.dump(f"wphase_{w}", np.uint64, (1,))
        sp.dump(f"agree_{w}", np.uint32, (64,))
    ne = int(np.sum(np.array(tile_e) % 2 == 0))
    print(
        f"S {S}, {n_act} active experts{f', skew alpha {alpha:g}' if alpha else ''}: {nt} tiles "
        f"(even/odd experts {ne}/{nt - ne}, max {max(np.bincount(tile_e))} an expert), {sum(live)} live rows, "
        f"{n_act * (ID * HD * 17 // 32) / 1e9:.2f} GB W per GEMM"
    )
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        out = sp.run(a.krun, a.dry_run)
    print(buf.getvalue(), end="")
    t = {m.group(1): float(m.group(2)) for m in re.finditer(r"time (\w+): ([\d.]+) us", buf.getvalue())}
    if a.ab and "up" in t and "up_plain" in t:
        print(
            "  AID-aware vs plain: "
            + ", ".join(
                f"{k} {t[k + '_plain']:.1f} -> {t[k]:.1f} us ({100 * (t[k] / t[k + '_plain'] - 1):+.1f}%)"
                for k in ("up", "dn")
            )
        )
    if out is None:
        return True
    for w in ("wu", "wd"):
        nc = -(-(wbytes[w] >> 21) // 16)
        m, ag = int(out[f"wphase_{w}"][0]), out[f"agree_{w}"][:nc]
        print(
            f"  W {w}: {nc} chunks of 32 MiB, phase mask {m:#x} ({''.join(str(m >> c & 1) for c in range(nc))}), "
            f"vote agreement min {ag.min() / 10:.1f}% mean {ag.mean() / 10:.1f}%"
        )
    ok = True
    if a.ab:  # the plain kernels compute in the same order: outputs must be bitwise equal
        for n in ("inter", "inter_s", "y"):
            same = np.array_equal(out[n + "_plain"], out[n])
            ok &= chk(not same, f"plain kernels: {n} bitwise equal to AID-aware", int(not same), 0, 0, 0)
        if ok:
            print("  PASS plain kernels: inter, inter_s, y bitwise equal to AID-aware")
    xd = H.mxfp8_dequant(xq, xs).astype(np.float32)
    cur = None
    for t in range(nt):
        e = tile_e[t]
        if cur != e:
            cur = e
            w_up = H.fp4_dequant(wu[e], wus[e]).astype(np.float32)
            w_dn = H.fp4_dequant(wd[e], wds[e]).astype(np.float32)
        toks = [v for v in tile_tok[t * BM : (t + 1) * BM] if v >= 0]
        r0, r1 = t * BM, t * BM + len(toks)
        ref_up = np.maximum(xd[toks] @ w_up.T, 0.0).astype(np.float64) ** 2
        got_s = out["inter_s"][r0:r1]
        got_up = H.mxfp8_dequant(out["inter"][r0:r1], got_s)
        sub = np.repeat(H.e8m0(got_s), 32, -1) * 2.0**-10
        q = len(toks) < BM or t % 8 == 0 or t == nt - 1  # print a sample; failures always print
        ok &= chk(q, f"up tile {t} (expert {e}, {len(toks)} rows)", got_up, ref_up, sub * 1.01, 0.0626)
        ref_s = H.mx_scale_e(np.abs(ref_up.reshape(len(toks), -1, 32)).max(-1))
        ok &= chk(q, f"up tile {t} scales (+-1 binade)", got_s.astype(np.int32), ref_s.astype(np.int32), 1, 0)
        pad = out["inter"][r1 : (t + 1) * BM]
        ok &= chk(q and len(pad), f"up tile {t} pad rows zero", pad, np.zeros_like(pad), 0, 0)
        ref_dn = got_up.astype(np.float32) @ w_dn.T
        rms = np.sqrt((ref_dn.astype(np.float64) ** 2).mean())
        ok &= chk(q, f"down tile {t}", H.bf16_decode(out["y"][r0:r1]), ref_dn, 1e-3 * rms, 0.01)
        if not ok:
            break
    unw = out["y"][~live[:rows]]
    ok &= chk(True, "down: rows past TileCnt not written", unw, np.full_like(unw, 0xFFFF), 0, 0)
    return ok


def iod_phase(sp, w, nbytes):
    """Spec steps: wphase_<w> (u64) <- phase mask of buffer w's 32 MiB chunks (iod_probe.hip), agree_<w> <- votes."""
    npg = nbytes >> 21
    assert npg <= 64 * 16, "W > 2 GiB: one u64 mask covers 64 chunks of 32 MiB"
    if "iod_junk" not in sp.__dict__:
        sp.iod_junk = True
        sp.buf("iod_junk", nbytes=512 << 20, fill=0x11)
        sp.buf("iod_vx", nbytes=64)
        sp.buf("iod_sink", nbytes=64)
    for i in (0, 1):
        sp.buf(f"iod_lat{i}_{w}", nbytes=16 * npg * 16 * 4)
    sp.buf(f"wphase_{w}", nbytes=8)
    sp.buf(f"agree_{w}", nbytes=256)
    for line in (0, 1):
        sp.dispatch(
            "ergo_asm_iod_drain",
            a.bins,
            [4096],
            {"junk": "iod_junk", "n": ("u64", (512 << 20) // 16), "sink": "iod_sink", "stride": ("u64", 4096 * 64)},
        )
        sp.dispatch(
            "ergo_asm_iod_probe",
            a.bins,
            [16],
            {"base": w, "npages": ("u32", npg), "line": ("u32", line), "lat": f"iod_lat{line}_{w}", "vx": "iod_vx"},
        )
    sp.dispatch(
        "ergo_asm_iod_classify",
        a.bins,
        [1],
        {
            "lat0": f"iod_lat0_{w}",
            "lat1": f"iod_lat1_{w}",
            "vx": "iod_vx",
            "npages": ("u32", npg),
            "mask": f"wphase_{w}",
            "agree": f"agree_{w}",
        },
    )


def chk(show, name, got, ref, atol, rtol):
    got = np.asarray(got, np.float64)
    ref = np.asarray(ref, np.float64)
    err = np.abs(got - ref)
    bad = ~(err <= atol + rtol * np.abs(ref))
    if show or bad.any():
        mx = np.nanmax(err) if err.size else 0.0
        print(f"  {'FAIL' if bad.any() else 'PASS'} {name}: max_abs={mx:.4g} bad={int(bad.sum())}/{bad.size}")
    return not bad.any()


rng = np.random.default_rng(0)
res = []
for spec, tm in [(c, False) for c in a.cases.split(",") if c] + [(c, True) for c in a.perf.split(",") if c]:
    f = spec.split(":")
    res.append(case(int(f[0]), int(f[1]), float(f[2]) if len(f) > 2 else 0.0, rng, tm))
print("ALL PASS" if all(res) else "FAILED")
sys.exit(0 if all(res) else 1)
