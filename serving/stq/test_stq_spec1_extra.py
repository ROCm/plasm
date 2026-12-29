#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Cross-verify all new SPEC1 n=80 + SPEC1 MoE GPU kernels against stq_oracle.py."""

import argparse
import subprocess
import tempfile
from pathlib import Path

import numpy as np
import stq_oracle as oracle


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--bin", required=True, help="Path to test_stq_spec1_extra binary")
    ap.add_argument("--kdir", required=True, help="Directory with assembled .bin kernels")
    args = ap.parse_args()

    oracle.self_test()
    rng = np.random.default_rng(20261229)

    with tempfile.TemporaryDirectory(prefix="stq_spec1_extra_") as td:
        d = Path(td)

        # 1. SPEC1 n=80 fast (K=1024, N=256, B=4, pack + pair_major)
        K, N, B = 1024, 256, 4
        x = rng.uniform(-0.5, 0.5, size=(B, K)).astype(np.float32)
        suh = np.where(rng.integers(0, 2, size=K) == 0, np.uint16(0x3C00), np.uint16(0xBC00))
        svh = oracle.f32_to_f16_bits(rng.uniform(-1.0, 1.0, size=N).astype(np.float32))
        tr_pk = rng.integers(0, 65536, size=(K // 16, N // 16, 80), dtype=np.uint16)
        tr_pm = oracle.tile_major(tr_pk, K // 16, N // 16, 80)
        x.tofile(d / "n80_x.bin")
        suh.tofile(d / "n80_suh.bin")
        svh.tofile(d / "n80_svh.bin")
        tr_pk.tofile(d / "n80_tr_pk.bin")
        tr_pm.tofile(d / "n80_tr_pm.bin")

        # 2. SPEC1 n=80 WMMA prefill (B=37, K=512, N=256, pack)
        Bw, Kw, Nw = 37, 512, 256
        xw = rng.uniform(-0.5, 0.5, size=(Bw, Kw)).astype(np.float32)
        suh_w = np.where(rng.integers(0, 2, size=Kw) == 0, np.uint16(0x3C00), np.uint16(0xBC00))
        svh_w = oracle.f32_to_f16_bits(rng.uniform(-1.0, 1.0, size=Nw).astype(np.float32))
        tr_w = rng.integers(0, 65536, size=(Kw // 16, Nw // 16, 80), dtype=np.uint16)
        xh_f32 = oracle.prepare_input(xw, suh_w)
        xh_f16 = xh_f32.astype(np.float16)
        xh_f16.tofile(d / "wmma_xh.bin")
        svh_w.tofile(d / "wmma_svh.bin")
        tr_w.tofile(d / "wmma_tr.bin")

        # 3. SPEC1 MoE GU + DN (B=2, topk=2, U=2, K=256, N=128, mixed n=48/64/80/96)
        Bm, Km, Nm = 2, 256, 128
        g_ns, u_ns, d_ns = (64, 80), (48, 96), (64, 80)
        xm = rng.uniform(-0.5, 0.5, size=(Bm, Km)).astype(np.float32)
        twm = np.array([[0.6, 0.4], [0.3, 0.7]], dtype=np.float32)
        xm.tofile(d / "s1moe_x.bin")
        twm.tofile(d / "s1moe_tw.bin")
        moe_data = []
        for u in range(2):
            gt = rng.integers(0, 65536, size=(Km // 16, Nm // 16, g_ns[u]), dtype=np.uint16)
            ut = rng.integers(0, 65536, size=(Km // 16, Nm // 16, u_ns[u]), dtype=np.uint16)
            dt = rng.integers(0, 65536, size=(Nm // 16, Km // 16, d_ns[u]), dtype=np.uint16)
            gs = np.where(rng.integers(0, 2, size=Km) == 0, np.uint16(0x3C00), np.uint16(0xBC00))
            gv = oracle.f32_to_f16_bits(rng.uniform(-1.0, 1.0, size=Nm).astype(np.float32))
            us = np.where(rng.integers(0, 2, size=Km) == 0, np.uint16(0x3C00), np.uint16(0xBC00))
            uv = oracle.f32_to_f16_bits(rng.uniform(-1.0, 1.0, size=Nm).astype(np.float32))
            ds = np.where(rng.integers(0, 2, size=Nm) == 0, np.uint16(0x3C00), np.uint16(0xBC00))
            dv = oracle.f32_to_f16_bits(rng.uniform(-1.0, 1.0, size=Km).astype(np.float32))
            gt.tofile(d / f"s1moe_g{u}_tr.bin")
            ut.tofile(d / f"s1moe_u{u}_tr.bin")
            dt.tofile(d / f"s1moe_d{u}_tr.bin")
            gs.tofile(d / f"s1moe_g{u}_suh.bin")
            gv.tofile(d / f"s1moe_g{u}_svh.bin")
            us.tofile(d / f"s1moe_u{u}_suh.bin")
            uv.tofile(d / f"s1moe_u{u}_svh.bin")
            ds.tofile(d / f"s1moe_d{u}_suh.bin")
            dv.tofile(d / f"s1moe_d{u}_svh.bin")
            moe_data.append((gt, ut, dt, gs, gv, us, uv, ds, dv))

        subprocess.run([args.bin, "--kdir", args.kdir, "--oracle-dir", str(d)], check=True)

        # Check 1: SPEC1 n=80 fast
        want_n80 = oracle.project_stq(
            x, tr_pk, suh, svh, K, N, 80, "spec1", table="spec1-w15", width_bits=15, tile_order="pack"
        )
        got_b1 = np.fromfile(d / "n80_y_b1.bin", dtype=np.float32)
        got_sk2 = np.fromfile(d / "n80_y_sk2.bin", dtype=np.float32)
        got_b4 = np.fromfile(d / "n80_y_b4.bin", dtype=np.float32).reshape(B, N)

        rel_b1 = float(np.max(np.abs(got_b1 - want_n80[0]))) / max(float(np.max(np.abs(want_n80[0]))), 1e-6)
        rel_sk2 = float(np.max(np.abs(got_sk2 - want_n80[0]))) / max(float(np.max(np.abs(want_n80[0]))), 1e-6)
        rel_b4 = float(np.max(np.abs(got_b4 - want_n80))) / max(float(np.max(np.abs(want_n80))), 1e-6)
        assert rel_b1 < 5e-3, f"n80 B=1 pack mismatch: rel={rel_b1}"
        assert rel_sk2 < 5e-3, f"n80 B=1 sk=2 mismatch: rel={rel_sk2}"
        assert rel_b4 < 5e-3, f"n80 B=4 pair_major mismatch: rel={rel_b4}"

        # Check 2: head_verify_n80 (exact argmax across both chunks for t=0,1)
        vfy_val = np.fromfile(d / "n80_vfy_val.bin", dtype=np.float32).reshape(2, 2)
        vfy_idx = np.fromfile(d / "n80_vfy_idx.bin", dtype=np.uint32).reshape(2, 2)
        for t in range(2):
            best_pos = int(np.argmax(vfy_val[t]))
            got_tok = int(vfy_idx[t, best_pos])
            want_tok = int(np.argmax(got_b4[t]))
            assert got_tok == want_tok, f"head_verify_n80 t={t} argmax mismatch: got={got_tok} want={want_tok}"

        # Check 3: SPEC1 n=80 WMMA prefill
        want_w = oracle.project_stq(
            xw, tr_w, suh_w, svh_w, Kw, Nw, 80, "spec1", table="spec1-w15", width_bits=15, tile_order="pack"
        )
        got_w = np.fromfile(d / "wmma_y.bin", dtype=np.float32).reshape(Bw, Nw)
        rel_w = float(np.max(np.abs(got_w - want_w))) / max(float(np.max(np.abs(want_w))), 1e-6)
        assert rel_w < 5e-3, f"n80 WMMA prefill mismatch: rel={rel_w}"

        # Check 4: SPEC1 MoE GU + DN (mixed W<=32 and W>32)
        got_gu = np.fromfile(d / "s1moe_gu_out.bin", dtype=np.float32).reshape(Bm, 2, Nm)
        want_gu = np.zeros_like(got_gu)
        for u in range(2):
            gt, ut, dt, gs, gv, us, uv, ds, dv = moe_data[u]
            go = oracle.project_stq(
                xm, gt, gs, gv, Km, Nm, g_ns[u], "spec1", table="spec1-w15", width_bits=15, tile_order="pack"
            )
            uo = oracle.project_stq(
                xm, ut, us, uv, Km, Nm, u_ns[u], "spec1", table="spec1-w15", width_bits=15, tile_order="pack"
            )
            want_gu[:, u, :] = oracle.silu(go) * uo
        rel_gu = float(np.max(np.abs(got_gu - want_gu))) / max(float(np.max(np.abs(want_gu))), 1e-6)
        assert rel_gu < 5e-3, f"SPEC1 MoE GU mismatch: rel={rel_gu}"

        got_dn = np.fromfile(d / "s1moe_dn_out.bin", dtype=np.float32).reshape(Bm, Km)
        want_dn = np.zeros_like(got_dn)
        for u in range(2):
            gt, ut, dt, gs, gv, us, uv, ds, dv = moe_data[u]
            do = oracle.project_stq(
                got_gu[:, u, :],
                dt,
                ds,
                dv,
                Nm,
                Km,
                d_ns[u],
                "spec1",
                table="spec1-w15",
                width_bits=15,
                tile_order="pack",
            )
            want_dn += do * twm[:, u : u + 1]
        rel_dn = float(np.max(np.abs(got_dn - want_dn))) / max(float(np.max(np.abs(want_dn))), 1e-6)
        assert rel_dn < 5e-3, f"SPEC1 MoE DN mismatch: rel={rel_dn}"

        print(
            f"PASS SPEC1_EXTRA_ORACLE: n80_b1_rel={rel_b1:.2e} n80_sk2_rel={rel_sk2:.2e} "
            f"n80_b4_pm_rel={rel_b4:.2e} head_verify_n80=EXACT(2/2) "
            f"n80_wmma_pf_rel={rel_w:.2e} spec1_moe_gu_rel={rel_gu:.2e} spec1_moe_dn_rel={rel_dn:.2e}"
        )


if __name__ == "__main__":
    main()
