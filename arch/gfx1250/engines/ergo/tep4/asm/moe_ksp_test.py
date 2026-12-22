"""On-device check + timing of the hand-written MoE expert GEMMs (ergo_asm_moe_up / ergo_asm_moe_dn) via krun.

    python3 build_moe_ksp.py && (cd .. && make krun)   # writes ../build/asm_moe_ksp/ergo_asm_moe_{up,dn}.bin
    PLASM_GPU_BASE=0 python3 moe_ksp_test.py                 # correctness cases + timing at S = 32 and 448, 64 experts

Routing: EP4, top 8 of 256 experts per token, about S * 8 / 4 local (token, expert) rows over exactly n_act of the
64 local experts (S = 448 = conc 64 x 7 verify rows: ~14 rows an expert).
Chain per case: up (MXFP8 X pre-gathered in tile order x packed MXFP4 W, relu^2 -> MXFP8 inter) -> down (inter
x packed W -> bf16 Y, live rows only). Both checked tile by tile against numpy (tolerances of
hwtest/ergo_hwtest.py test_moe). Launch: G = 256 persistent workgroups of 128 threads.

Input contract (differs from the Gluon ergo_moe_up_* / ergo_moe_dn_*):
  * X / XS of up are pre-gathered in tile order ([max_tiles * 32, H] / [.., H / 32]); pad rows X = 0, XS = 127
    (so the pad rows of inter come out 0, which down relies on for power, not for correctness).
  * W (and Wd) packed: [E][N / 32][K / 128] units of 2176 B = 2048 B of the 16x16-preshuffled FP4 W (two n16
    groups, 128 k each) + the 128 B n32k4 scale block of the same (n32, k128); WS kernarg unused.
  * down: TileCnt[max_tiles] = live rows per tile (kernarg tilecnt); rows past it are not written.
"""

import argparse
import sys
from pathlib import Path

import numpy as np

E = Path(__file__).resolve().parent
sys.path.insert(0, str(E.parent / "hwtest"))
import ergo_hwtest as H

ap = argparse.ArgumentParser()
ap.add_argument("--cases", default="32:8,40:16,448:64", help="S:active_experts,... (correctness)")
ap.add_argument("--perf", default="32:64,448:64", help="S:active_experts,... (timing, also checked)")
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


def routing(S, n_act, rng):
    """EP4 routing over exactly n_act of the 64 local experts: each token picks its top 8 of 256 experts, a
    quarter of the S * 8 picks are local (distinct (token, expert) pairs, <= 8 per token, every active expert
    picked at least once). Tiles of 32 rows, an expert's tiles consecutive."""
    P = S * 8 // 4
    assert n_act <= P
    act = np.sort(rng.choice(64, n_act, replace=False))
    while True:
        e_of = np.concatenate([act, rng.choice(act, P - n_act)])
        tok = rng.permutation(np.arange(P) % S)
        pairs = set(zip(tok.tolist(), e_of.tolist()))
        if len(pairs) == P and max(np.bincount(tok, minlength=S)) <= 8:
            break
    tile_e, tile_tok = [], []
    for e in act:
        rows = sorted(t for t, ee in pairs if ee == e)
        for i in range(0, len(rows), BM):
            ch = rows[i : i + BM]
            tile_e.append(int(e))
            tile_tok += ch + [-1] * (BM - len(ch))
    return tile_e, tile_tok


def case(S, n_act, rng, time):
    tile_e, tile_tok = routing(S, n_act, rng)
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

    sp = H.Spec(a.work, f"moe_ksp_s{S}_e{n_act}")
    sp.buf("x", xg)
    sp.buf("xs", xsg)
    sp.buf("wu", pack(wu, wus))
    sp.buf("wd", pack(wd, wds))
    sp.buf("tile_e", np.array(tile_e + [-1] * 3, np.int32))
    sp.buf("tile_tok", tok.astype(np.int32))
    sp.buf("tile_cnt", tcnt)
    sp.buf("meta", np.array([nt, 0, 0, 0], np.int32))
    sp.buf("inter", nbytes=rows * ID, fill=0x7F)  # e4m3 NaN: unwritten rows show
    sp.buf("inter_s", nbytes=rows * ID // 32, fill=0xFF)
    sp.buf("y", nbytes=rows * HD * 2, fill=0xFF)
    null = ("u64", 0)
    common = {
        "tilee": "tile_e",
        "tiletok": "tile_tok",
        "meta": "meta",
        "max_tiles": mt,
        "n_x_rows": S,
        "gs": null,
        "g": ("i64", G),
    }
    tm = (3, a.iters) if time else None
    sp.dispatch(
        "ergo_asm_moe_up", a.bins, [G], dict(y="inter", ys="inter_s", x="x", xs="xs", w="wu", ws=null, **common), tm
    )
    sp.dispatch(
        "ergo_asm_moe_dn",
        a.bins,
        [G],
        dict(y="y", ys=null, x="inter", xs="inter_s", w="wd", ws=null, tilecnt="tile_cnt", **common),
        tm,
    )
    for n, dt, sh in (
        ("inter", np.uint8, (rows, ID)),
        ("inter_s", np.uint8, (rows, ID // 32)),
        ("y", np.uint16, (rows, HD)),
    ):
        sp.dump(n, dt, sh)
    print(
        f"S {S}, {n_act} active experts: {nt} tiles, {sum(live)} live rows, "
        f"{n_act * (ID * HD * 17 // 32) / 1e9:.2f} GB W per GEMM"
    )
    out = sp.run(a.krun, a.dry_run)
    if out is None:
        return True
    xd = H.mxfp8_dequant(xq, xs).astype(np.float32)
    ok, cur = True, None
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
    S, n = map(int, spec.split(":"))
    res.append(case(S, n, rng, tm))
print("ALL PASS" if all(res) else "FAILED")
sys.exit(0 if all(res) else 1)
