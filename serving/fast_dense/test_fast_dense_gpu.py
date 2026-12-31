#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Golden GPU oracle crosscheck for all 7 FAST6-G1 & FAST8 kernels."""

import argparse
import subprocess
import tempfile
from pathlib import Path

import fast_dense_oracle as oracle
import numpy as np


def rel_err(a: np.ndarray, b: np.ndarray) -> float:
    return float(np.linalg.norm(a - b) / max(float(np.linalg.norm(b)), 1e-12))


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--bin", required=True, help="Path to test_fast_dense_gpu binary")
    ap.add_argument("--kdir", required=True, help="Directory with fast_dense .bin kernels")
    ap.add_argument("--stq-kdir", default=None, help="Directory with stq .bin kernels (for 2-bit head screen)")
    args = ap.parse_args()

    oracle.self_test()
    rng = np.random.default_rng(0xF661_2026)

    with tempfile.TemporaryDirectory(prefix="fd_oracle_") as td:
        d = Path(td)
        (d / "tables.bin").write_bytes(oracle.build_gpu_tables_bytes())

        # Test 1 & 2: N=24, K=384 (G=3, KW=74)
        N1, K1 = 24, 384
        KW1 = oracle.words_for_k(K1)
        w1 = rng.integers(-(2**31), 2**31 - 1, size=(N1, KW1), dtype=np.int32)
        sc1 = rng.uniform(0.002, 0.05, size=(1, N1)).astype(np.float32)
        ids1 = np.array([23, 0, 11, 7], dtype=np.uint32)
        w1.tofile(d / "t1_w.bin")
        sc1.tofile(d / "t1_sc.bin")
        ids1.tofile(d / "t1_ids.bin")

        x2 = rng.standard_normal((4, K1)).astype(np.float32)
        x2.tofile(d / "t2_x.bin")

        # Test 3: WMMA prefill (M=37, N=152, K=512, k_off_g=4)
        M3, N3, K3 = 37, 152, 512
        KW3 = oracle.words_for_k(K3)
        w3 = rng.integers(-(2**31), 2**31 - 1, size=(N3, KW3), dtype=np.int32)
        sc3 = rng.uniform(0.002, 0.04, size=(1, N3)).astype(np.float32)
        x3 = rng.standard_normal((M3, K3)).astype(np.float32)
        w3.tofile(d / "t3_w.bin")
        sc3.tofile(d / "t3_sc.bin")
        x3.tofile(d / "t3_x.bin")

        # Test 4: Head screen + verify (N=2048, K=512, B=2)
        N4, K4, B4 = 2048, 512, 2
        KW4 = oracle.words_for_k(K4)
        w4 = rng.integers(-(2**31), 2**31 - 1, size=(N4, KW4), dtype=np.int32)
        sc4 = rng.uniform(0.005, 0.03, size=(1, N4)).astype(np.float32)
        # Plant a strong winning direction for each token so 2-bit shortlist hits exact argmax
        x4 = rng.standard_normal((B4, K4)).astype(np.float32) * 0.25
        w4_dense = oracle.fast6_g1_dequant_rows(w4, sc4, inv_rotate=True)
        x4[0] += 2.5 * w4_dense[777]
        x4[1] += 2.5 * w4_dense[1919]
        w4.tofile(d / "t4_w.bin")
        sc4.tofile(d / "t4_sc.bin")
        x4.tofile(d / "t4_x.bin")

        # Test 5: FAST8 (B=3, N=36, K=384, G=128 & G=64, k_off_g=1)
        B5, N5, K5 = 3, 36, 384
        w5 = rng.integers(-127, 128, size=(N5, K5), dtype=np.int8)
        sc5_128 = rng.uniform(0.005, 0.05, size=(K5 // 128, N5)).astype(np.float16)
        sc5_64 = rng.uniform(0.005, 0.05, size=(K5 // 64, N5)).astype(np.float16)
        x5 = rng.standard_normal((B5, K5)).astype(np.float32)
        w5.tofile(d / "t5_w8.bin")
        sc5_128.tofile(d / "t5_sc128.bin")
        sc5_64.tofile(d / "t5_sc64.bin")
        x5.tofile(d / "t5_x8.bin")

        cmd = [args.bin, "--kdir", args.kdir, "--oracle-dir", str(d)]
        if args.stq_kdir:
            cmd += ["--stq-kdir", args.stq_kdir]
        subprocess.run(cmd, check=True)

        # Verify 1a: bit-exact raw dequant (0 ULP)
        got_raw = np.fromfile(d / "t1_out_raw.bin", dtype=np.float32).reshape(N1, K1)
        want_raw = oracle.fast6_g1_dequant_rows(w1, sc1, inv_rotate=False)
        assert np.array_equal(got_raw, want_raw), f"deq_raw mismatch: max={np.max(np.abs(got_raw - want_raw))}"

        # Verify 1b: inverse-rotated dense dequant
        got_rot = np.fromfile(d / "t1_out_rot.bin", dtype=np.float32).reshape(N1, K1)
        want_rot = oracle.fast6_g1_dequant_rows(w1, sc1, inv_rotate=True)
        e1b = rel_err(got_rot, want_rot)
        assert e1b < 1e-6, f"deq_rot rel_err={e1b}"

        # Verify 1c: indexed embed gather
        got_emb = np.fromfile(d / "t1_out_emb.bin", dtype=np.float32).reshape(4, K1)
        want_emb = want_rot[ids1]
        e1c = rel_err(got_emb, want_emb)
        assert e1c < 1e-6, f"deq_emb rel_err={e1c}"

        # Verify 2a/2b/2c: FAST6-G1 GEMV linear, crelu2, split_k=2
        got_lin = np.fromfile(d / "t2_out_lin.bin", dtype=np.float32).reshape(4, N1)
        want_lin = oracle.fast6_g1_linear(x2, w1, sc1, k_offset_g=2, crelu2=False)
        e2a = rel_err(got_lin, want_lin)
        assert e2a < 1e-5, f"gemv_lin rel_err={e2a}"

        got_cr = np.fromfile(d / "t2_out_crelu2.bin", dtype=np.float32).reshape(4, N1)
        want_cr = oracle.fast6_g1_linear(x2, w1, sc1, k_offset_g=2, crelu2=True)
        e2b = rel_err(got_cr, want_cr)
        assert e2b < 1e-5, f"gemv_crelu2 rel_err={e2b}"

        got_sk = np.fromfile(d / "t2_out_sk2.bin", dtype=np.float32).reshape(2, 4, N1).sum(axis=0)
        e2c = rel_err(got_sk, want_lin)
        assert e2c < 1e-5, f"gemv_sk2 rel_err={e2c}"

        got_rot4 = np.fromfile(d / "t2_out_rot4.bin", dtype=np.float32).reshape(4, N1)
        assert np.array_equal(got_rot4, got_lin), f"gemv_rot4 vs gemv_lin max={np.max(np.abs(got_rot4 - got_lin))}"
        got_rot1_acc = np.fromfile(d / "t2_out_rot1_acc.bin", dtype=np.float32).reshape(N1)
        assert rel_err(got_rot1_acc, 2.0 * got_lin[0]) < 1e-6, "gemv_rot1_acc mismatch"
        got_r2_4 = np.fromfile(d / "t2_out_r2_4.bin", dtype=np.float32).reshape(4, N1)
        assert np.array_equal(got_r2_4, got_lin), f"gemv_r2_4 vs gemv_lin max={np.max(np.abs(got_r2_4 - got_lin))}"
        got_r2_1 = np.fromfile(d / "t2_out_r2_1.bin", dtype=np.float32).reshape(N1)
        assert np.array_equal(got_r2_1, got_rot1_acc), f"gemv_r2_1 vs rot1_acc max={np.max(np.abs(got_r2_1 - got_rot1_acc))}"

        # Verify 3: quant_x + pf_wmma (exact INT8 WMMA parity + vs FP32 linear)
        got_xq = np.fromfile(d / "t3_out_xq.bin", dtype=np.int8).reshape(M3, K3)
        got_xsc = np.fromfile(d / "t3_out_xsc.bin", dtype=np.float32).reshape(M3)
        want_xq, want_xsc = oracle.fast6_g1_quant_x_i8(x3, k_offset_g=4)
        max_qdiff = int(np.max(np.abs(got_xq.astype(np.int32) - want_xq.astype(np.int32))))
        assert max_qdiff <= 1, f"quant_x max_qdiff={max_qdiff}"
        assert rel_err(got_xsc, want_xsc) < 1e-6

        got_pf = np.fromfile(d / "t3_out_pf.bin", dtype=np.float32).reshape(M3, N3)
        w3_i8 = oracle.fast6_g1_dequant_i8(w3)
        exact_wmma = (got_xq.astype(np.int32) @ w3_i8.astype(np.int32).T).astype(np.float32) * (got_xsc[:, None] * sc3)
        e3_exact = rel_err(got_pf, exact_wmma)
        want_pf_fp32 = oracle.fast6_g1_linear(x3, w3, sc3, k_offset_g=4, crelu2=False)
        e3_fp32 = rel_err(got_pf, want_pf_fp32)
        assert e3_exact < 1e-6, f"pf_wmma exact int8 parity err={e3_exact}"
        assert e3_fp32 < 1e-2, f"pf_wmma vs fp32 err={e3_fp32}"

        got_pf64 = np.fromfile(d / "t3_out_pf64.bin", dtype=np.float32).reshape(M3, N3)
        assert np.array_equal(got_pf64, got_pf), f"pf_wmma_bm64 vs bm32 max={np.max(np.abs(got_pf64 - got_pf))}"
        got_pf128 = np.fromfile(d / "t3_out_pf128.bin", dtype=np.float32).reshape(M3, N3)
        assert np.array_equal(got_pf128, got_pf), f"pf_wmma_bm128 vs bm32 max={np.max(np.abs(got_pf128 - got_pf))}"

        got_pf_cr = np.fromfile(d / "t3_out_pf_cr.bin", dtype=np.float32).reshape(M3, N3)
        want_pf_cr = oracle.crelu2_f32(exact_wmma)
        e3_cr = rel_err(got_pf_cr, want_pf_cr)
        assert e3_cr < 1e-5, f"pf_wmma_cr err={e3_cr}"

        # Verify 4: 2-bit Head Screen + Verify argmax match
        h_msg = "skipped"
        if args.stq_kdir:
            mval = np.fromfile(d / "t4_out_mval.bin", dtype=np.float32).reshape(B4, 16)
            midx = np.fromfile(d / "t4_out_midx.bin", dtype=np.uint32).reshape(B4, 16)
            want_logits = oracle.fast6_g1_linear(x4, w4, sc4, k_offset_g=0)
            for b in range(B4):
                best_sub = int(np.argmax(mval[b]))
                got_tok = int(midx[b, best_sub])
                want_tok = int(np.argmax(want_logits[b]))
                assert got_tok == want_tok, f"head_verify tok[{b}]: got={got_tok} want={want_tok}"
                assert abs(float(mval[b, best_sub]) - float(want_logits[b, want_tok])) < 1e-4
            h_msg = "exact_top1_match(B=2)"

        # Verify 5: FAST8 GEMV G=128 and G=64
        got_f8_128 = np.fromfile(d / "t5_out_128.bin", dtype=np.float32).reshape(B5, N5)
        want_f8_128 = oracle.fast8_linear(x5, w5, sc5_128, k_offset_g=1)
        e5a = rel_err(got_f8_128, want_f8_128)
        assert e5a < 1e-5, f"fast8_g128 rel_err={e5a}"

        got_f8_64 = np.fromfile(d / "t5_out_64.bin", dtype=np.float32).reshape(B5, N5)
        want_f8_64 = oracle.fast8_linear(x5, w5, sc5_64, k_offset_g=1)
        e5b = rel_err(got_f8_64, want_f8_64)
        assert e5b < 1e-5, f"fast8_g64 rel_err={e5b}"

        print(
            f"PASS FAST_DENSE_GPU_ORACLE: deq_raw=0-ULP deq_rot={e1b:.2e} emb={e1c:.2e} "
            f"gemv={e2a:.2e} crelu2={e2b:.2e} sk2={e2c:.2e} "
            f"pf_wmma_exact={e3_exact:.2e}(vs_fp32={e3_fp32:.2e}) pf_cr={e3_cr:.2e} "
            f"head={h_msg} fast8_128={e5a:.2e} fast8_64={e5b:.2e}"
        )


if __name__ == "__main__":
    main()
