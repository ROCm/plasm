#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Golden verification for SPEC1 n=80 (fast, WMMA prefill, head verify) and STQ SPEC1 embed."""

import argparse
import subprocess
import tempfile
from pathlib import Path

import numpy as np
import stq_oracle as oracle


def embed_oracle(ids, trellis, suh_f16, svh_f16, D: int, V: int, n: int, tile_order: str):
    w_inner = oracle.f16_bits_to_f32(
        oracle.reconstruct_inner(trellis, D, V, n, "spec1", table="spec1-w15", width_bits=15, tile_order=tile_order)
    )
    suh = oracle.f16_bits_to_f32(suh_f16)
    svh = oracle.f16_bits_to_f32(svh_f16)
    out = np.empty((len(ids), D), dtype=np.float32)
    for t, tok in enumerate(ids):
        blk = int(tok) // 128
        col = int(tok) % 128
        h_row = oracle.HAD128_MAT[:, col].astype(np.float64)
        for ch in range(D // 128):
            blk_w = w_inner[ch * 128 : (ch + 1) * 128, blk * 128 : (blk + 1) * 128].astype(np.float64)
            tmp = blk_w @ h_row
            vec = (oracle.HAD128_MAT.astype(np.float64) @ tmp).astype(np.float32)
            out[t, ch * 128 : (ch + 1) * 128] = vec * suh[ch * 128 : (ch + 1) * 128] * svh[int(tok)]
    return out


def check_close(name: str, got: np.ndarray, want: np.ndarray, tol: float = 5e-3):
    err = float(np.max(np.abs(got - want)))
    rel = err / max(float(np.max(np.abs(want))), 1e-6)
    assert rel < tol, f"{name} mismatch: abs={err:.3e} rel={rel:.3e}"
    print(f"PASS {name}: abs={err:.2e} rel={rel:.2e}")


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--bin", required=True)
    ap.add_argument("--kdir", required=True)
    args = ap.parse_args()

    oracle.self_test()
    rng = np.random.default_rng(20261229)

    with tempfile.TemporaryDirectory(prefix="stq_n80_") as td:
        d = Path(td)

        # 1. k_stq_spec1_n80_fast (B=1 pack, B=4 pair_major split_k=2)
        cases_gemv = [
            ("g1_pack", 1, 1024, 256, "pack"),
            ("g4_pm_sk2", 4, 512, 256, "pair_major"),
        ]
        wants_gemv = {}
        for tag, B, K, N, order in cases_gemv:
            x = rng.uniform(-0.5, 0.5, size=(B, K)).astype(np.float32)
            suh = np.where(rng.integers(0, 2, size=K) == 0, np.uint16(0x3C00), np.uint16(0xBC00))
            svh = oracle.f32_to_f16_bits(rng.uniform(-1.0, 1.0, size=N).astype(np.float32))
            tr_pack = rng.integers(0, 65536, size=(K // 16, N // 16, 80), dtype=np.uint16)
            tr = oracle.tile_major(tr_pack, K // 16, N // 16, 80) if order == "pair_major" else tr_pack
            x.tofile(d / f"{tag}_x.bin")
            tr.tofile(d / f"{tag}_tr.bin")
            suh.tofile(d / f"{tag}_suh.bin")
            svh.tofile(d / f"{tag}_svh.bin")
            wants_gemv[tag] = oracle.project_stq(x, tr, suh, svh, K, N, 80, "spec1", "spec1-w15", 15, order)

        # 2. k_stq_spec1_n80_wmma_pf (B=17 pack, B=64 pair_major)
        cases_wmma = [
            ("w17_pack", 17, 512, 256, "pack"),
            ("w64_pm", 64, 256, 256, "pair_major"),
        ]
        wants_wmma = {}
        for tag, B, K, N, order in cases_wmma:
            x = rng.uniform(-0.5, 0.5, size=(B, K)).astype(np.float32)
            suh = np.where(rng.integers(0, 2, size=K) == 0, np.uint16(0x3C00), np.uint16(0xBC00))
            svh = oracle.f32_to_f16_bits(rng.uniform(-1.0, 1.0, size=N).astype(np.float32))
            xh = oracle.prepare_input(x, suh).astype(np.float16)
            tr_pack = rng.integers(0, 65536, size=(K // 16, N // 16, 80), dtype=np.uint16)
            tr = oracle.tile_major(tr_pack, K // 16, N // 16, 80) if order == "pair_major" else tr_pack
            xh.tofile(d / f"{tag}_xh.bin")
            tr.tofile(d / f"{tag}_tr.bin")
            svh.tofile(d / f"{tag}_svh.bin")
            wants_wmma[tag] = oracle.project_stq(x, tr, suh, svh, K, N, 80, "spec1", "spec1-w15", 15, order)

        # 3. k_stq_head_verify_n80 (B=2, H=3, K=512, N=512, pack)
        B_v, H_v, K_v, N_v = 2, 3, 512, 512
        xv = rng.uniform(-0.5, 0.5, size=(B_v, K_v)).astype(np.float32)
        suh_v = np.where(rng.integers(0, 2, size=K_v) == 0, np.uint16(0x3C00), np.uint16(0xBC00))
        svh_v = oracle.f32_to_f16_bits(rng.uniform(-1.0, 1.0, size=N_v).astype(np.float32))
        tr_v = rng.integers(0, 65536, size=(K_v // 16, N_v // 16, 80), dtype=np.uint16)
        hot_v = np.array([0, 2, 3, 1, 3, 0], dtype=np.uint32)
        xv.tofile(d / "vfy_b2_x.bin")
        tr_v.tofile(d / "vfy_b2_tr.bin")
        suh_v.tofile(d / "vfy_b2_suh.bin")
        svh_v.tofile(d / "vfy_b2_svh.bin")
        hot_v.tofile(d / "vfy_b2_hot.bin")
        full_v = oracle.project_stq(xv, tr_v, suh_v, svh_v, K_v, N_v, 80, "spec1", "spec1-w15", 15, "pack")

        # 4. k_stq_embed_spec1 (n=80 pack hc_mult=4, n=96 pair_major hc_mult=1)
        cases_emb = [
            ("emb_n80_hc4", [0, 129, 511], 256, 512, 4, 80, "pack"),
            ("emb_n96_pm", [7, 384], 256, 512, 1, 96, "pair_major"),
        ]
        wants_emb = {}
        for tag, ids_list, D, V, hc, n, order in cases_emb:
            ids = np.array(ids_list, dtype=np.uint32)
            suh = oracle.f32_to_f16_bits(rng.uniform(-1.0, 1.0, size=D).astype(np.float32))
            svh = oracle.f32_to_f16_bits(rng.uniform(-1.0, 1.0, size=V).astype(np.float32))
            tr_pack = rng.integers(0, 65536, size=(D // 16, V // 16, n), dtype=np.uint16)
            tr = oracle.tile_major(tr_pack, D // 16, V // 16, n) if order == "pair_major" else tr_pack
            ids.tofile(d / f"{tag}_ids.bin")
            tr.tofile(d / f"{tag}_tr.bin")
            suh.tofile(d / f"{tag}_suh.bin")
            svh.tofile(d / f"{tag}_svh.bin")
            base = embed_oracle(ids_list, tr, suh, svh, D, V, n, order)
            wants_emb[tag] = np.broadcast_to(base[:, None, :], (len(ids_list), hc, D)).copy()

        subprocess.run([args.bin, args.kdir, str(d)], check=True)

        for tag, B, _, N, _ in cases_gemv:
            got = np.fromfile(d / f"{tag}_y.bin", dtype=np.float32).reshape(B, N)
            check_close(f"spec1_n80_fast[{tag}]", got, wants_gemv[tag])

        for tag, B, _, N, _ in cases_wmma:
            got = np.fromfile(d / f"{tag}_y.bin", dtype=np.float32).reshape(B, N)
            check_close(f"spec1_n80_wmma[{tag}]", got, wants_wmma[tag])

        got_val = np.fromfile(d / "vfy_b2_val.bin", dtype=np.float32)
        got_idx = np.fromfile(d / "vfy_b2_idx.bin", dtype=np.uint32)
        for t in range(B_v):
            for h in range(H_v):
                gi = t * H_v + h
                nb = int(hot_v[gi])
                sl = full_v[t, nb * 128 : (nb + 1) * 128]
                w_idx = nb * 128 + int(np.argmax(sl))
                w_val = float(sl[w_idx - nb * 128])
                assert int(got_idx[gi]) == w_idx, f"vfy idx mismatch t={t} h={h}: got {got_idx[gi]} want {w_idx}"
                assert abs(float(got_val[gi]) - w_val) / max(abs(w_val), 1e-6) < 5e-3
        print("PASS head_verify_n80[vfy_b2]: 6/6 exact chunk argmax + val match")

        for tag, ids_list, D, _, hc, _, _ in cases_emb:
            got = np.fromfile(d / f"{tag}_out.bin", dtype=np.float32).reshape(len(ids_list), hc, D)
            check_close(f"embed_spec1[{tag}]", got, wants_emb[tag], tol=2e-4)

        print("ALL_STQ_N80_EMBED_GPU_TESTS_PASSED")


if __name__ == "__main__":
    main()
