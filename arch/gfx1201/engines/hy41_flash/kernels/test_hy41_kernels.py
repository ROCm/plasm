# ./usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Golden-oracle verifier for all 11 Hy4.1-Flash custom GPU kernels."""

import argparse
import subprocess
import tempfile
from pathlib import Path

import numpy as np


def f32_to_bf16_u16(x: np.ndarray) -> np.ndarray:
    u = np.asarray(x, dtype=np.float32).view(np.uint32)
    lsb = (u >> 16) & 1
    return ((u + np.uint32(0x7FFF) + lsb) >> 16).astype(np.uint16)


def bf16_u16_to_f32(u: np.ndarray) -> np.ndarray:
    return (u.astype(np.uint32) << 16).view(np.float32)


def rmsnorm(x: np.ndarray, w: np.ndarray, eps: float) -> np.ndarray:
    ms = np.mean(x.astype(np.float32) ** 2, axis=-1, keepdims=True)
    return (x / np.sqrt(ms + np.float32(eps))) * w


def sigmoid(x: np.ndarray) -> np.ndarray:
    return (1.0 / (1.0 + np.exp(-x.astype(np.float64)))).astype(np.float32)


def rope_interleaved(x: np.ndarray, pos: np.ndarray, inv_freqs: np.ndarray) -> np.ndarray:
    # x: [..., 64], pos: [...] broadcastable, inv_freqs: [32]
    x0 = x[..., 0::2]
    x1 = x[..., 1::2]
    th = pos[..., None].astype(np.float64) * inv_freqs.astype(np.float64)
    c = np.cos(th).astype(np.float32)
    s = np.sin(th).astype(np.float32)
    out = np.empty_like(x)
    out[..., 0::2] = x0 * c - x1 * s
    out[..., 1::2] = x0 * s + x1 * c
    return out


def check_close(name: str, got: np.ndarray, ref: np.ndarray, tol: float):
    diff = np.abs(got.astype(np.float64) - ref.astype(np.float64))
    rel = np.linalg.norm(diff) / (np.linalg.norm(ref.astype(np.float64)) + 1e-12)
    mx = float(diff.max())
    print(f"  {name:24s} rel={rel:.3e} max={mx:.3e} (tol={tol:.1e})")
    assert rel <= tol, f"FAIL {name}: rel={rel} > {tol}"


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--bin", required=True)
    ap.add_argument("--kdir", required=True)
    args = ap.parse_args()

    rng = np.random.default_rng(20261228)
    with tempfile.TemporaryDirectory(prefix="hy41_k_") as td:
        d = Path(td)

        # 1. bf16_gemm
        gx = rng.normal(0, 0.5, (3, 256)).astype(np.float32)
        gw_u16 = f32_to_bf16_u16(rng.normal(0, 0.2, (64, 256)))
        gb_u16 = f32_to_bf16_u16(rng.normal(0, 0.1, (64,)))
        gx.tofile(d / "gemm_x.bin")
        gw_u16.tofile(d / "gemm_w.bin")
        gb_u16.tofile(d / "gemm_b.bin")
        ref_gemm = gx @ bf16_u16_to_f32(gw_u16).T + bf16_u16_to_f32(gb_u16)

        # 2. ihc_pre + ihc_head + ihc_post
        ih_h = rng.normal(0, 0.5, (2, 4, 3072)).astype(np.float32)
        ih_fn = rng.normal(0, 0.02, (8, 12288)).astype(np.float32)
        ih_bs = rng.normal(0, 0.2, (8,)).astype(np.float32)
        ih_sc = np.array([0.8, 0.9], dtype=np.float32)
        ih_nw = f32_to_bf16_u16(rng.uniform(0.5, 1.5, (3072,)))
        ih_y1 = rng.normal(0, 0.3, (2, 3072)).astype(np.float32)
        ih_y2 = rng.normal(0, 0.3, (2, 3072)).astype(np.float32)
        ih_nw2 = f32_to_bf16_u16(rng.uniform(0.5, 1.5, (3072,)))
        ih_h.tofile(d / "ihc_h.bin")
        ih_fn.tofile(d / "ihc_fn.bin")
        ih_bs.tofile(d / "ihc_base.bin")
        ih_sc.tofile(d / "ihc_scale.bin")
        ih_nw.tofile(d / "ihc_nw.bin")
        ih_y1.tofile(d / "ihc_y1.bin")
        ih_y2.tofile(d / "ihc_y2.bin")
        ih_nw2.tofile(d / "ihc_nw2.bin")

        flat = ih_h.reshape(2, 12288)
        rsq = 1.0 / np.sqrt(np.mean(flat**2, axis=-1, keepdims=True) + 1e-5)
        m = (flat @ ih_fn.T) * rsq
        ref_pre = sigmoid(m[:, :4] * ih_sc[0] + ih_bs[:4]) + np.float32(1e-6)
        ref_post = np.float32(2.0) * sigmoid(m[:, 4:] * ih_sc[1] + ih_bs[4:]) + np.float32(1e-6)
        x_col = np.sum(ref_pre[:, :, None] * ih_h, axis=1)
        ref_xnorm = rmsnorm(x_col, bf16_u16_to_f32(ih_nw), 1e-5)
        ref_head_xnorm = ref_xnorm  # same first 4 rows of ih_fn & scale[0]
        y_comb = rmsnorm(ih_y1 + ih_y2, bf16_u16_to_f32(ih_nw2), 1e-5)
        ref_h_after = ih_h + ref_post[:, :, None] * y_comb[:, None, :]

        # 3. MLA prep + absorb + attn
        qa = rng.normal(0, 0.5, (4, 1024)).astype(np.float32)
        qan = f32_to_bf16_u16(rng.uniform(0.5, 1.5, (1024,)))
        kva = rng.normal(0, 0.5, (4, 576)).astype(np.float32)
        kvan = f32_to_bf16_u16(rng.uniform(0.5, 1.5, (512,)))
        frq10k = (1.0 / (10000.0 ** (np.arange(0, 64, 2) / 64.0))).astype(np.float32)
        q = rng.normal(0, 0.3, (4, 32, 256)).astype(np.float32)
        kvb = f32_to_bf16_u16(rng.normal(0, 0.1, (32 * 448, 512)))
        gate = rng.normal(0, 0.5, (4, 32 * 256)).astype(np.float32)
        sink = rng.normal(-1.0, 1.0, (32,)).astype(np.float32)
        qa.tofile(d / "mla_qa.bin")
        qan.tofile(d / "mla_qan.bin")
        kva.tofile(d / "mla_kva.bin")
        kvan.tofile(d / "mla_kvan.bin")
        frq10k.tofile(d / "mla_freqs.bin")
        q.tofile(d / "mla_q.bin")
        kvb.tofile(d / "mla_kvb.bin")
        gate.tofile(d / "mla_gate.bin")
        sink.tofile(d / "mla_sink.bin")

        ref_qres = rmsnorm(qa, bf16_u16_to_f32(qan), 1e-5)
        ckv_f32 = rmsnorm(kva[:, :512], bf16_u16_to_f32(kvan), 1e-5)
        ckv_bf = bf16_u16_to_f32(f32_to_bf16_u16(ckv_f32))
        kpe_rot_w = bf16_u16_to_f32(f32_to_bf16_u16(rope_interleaved(kva[:, 512:], np.arange(510, 514), frq10k)))
        kpe_rot_0 = bf16_u16_to_f32(f32_to_bf16_u16(rope_interleaved(kva[:, 512:], np.arange(0, 4), frq10k)))
        q_roped = q.copy()
        q_roped[:, :, 192:] = rope_interleaved(q[:, :, 192:], np.arange(0, 4)[:, None], frq10k)
        kvb_f = bf16_u16_to_f32(kvb).reshape(32, 448, 512)
        ref_qlat = np.einsum("thk,hkl->thl", q_roped[:, :, :192], kvb_f[:, :192, :])
        ref_ulat = np.zeros((4, 32, 512), dtype=np.float32)
        for t in range(4):
            for h in range(32):
                sc = (ref_qlat[t, h] @ ckv_bf[: t + 1].T + q_roped[t, h, 192:] @ kpe_rot_0[: t + 1].T) * 0.0625
                all_sc = np.append(sc, sink[h])
                mx = np.max(all_sc)
                ex = np.exp(all_sc - mx)
                probs = ex[:-1] / np.sum(ex)
                ref_ulat[t, h] = probs @ ckv_bf[: t + 1]
        ref_vout = np.einsum("thl,hvl->thv", ref_ulat, kvb_f[:, 192:, :]).reshape(4, 32 * 256) * sigmoid(gate)

        # 4. Indexer pool + score + topk511
        idx_raw = rng.normal(0, 0.4, (2400, 128)).astype(np.float32)
        idx_tkn = f32_to_bf16_u16(rng.uniform(0.5, 1.5, (128,)))
        idx_kv = rng.normal(0, 0.1, (128, 128)).astype(np.float32)
        idx_kg = rng.normal(0, 0.1, (128, 128)).astype(np.float32)
        idx_ape = rng.normal(0, 0.2, (4, 128)).astype(np.float32)
        idx_kn = rng.uniform(0.5, 1.5, (128,)).astype(np.float32)
        idx_q = rng.normal(0, 0.3, (2, 2048)).astype(np.float32)
        idx_hw = rng.normal(0, 0.5, (2, 16)).astype(np.float32)
        frq10m = (1.0 / (10000000.0 ** (np.arange(0, 64, 2) / 64.0))).astype(np.float32)
        idx_raw.tofile(d / "idx_raw.bin")
        idx_tkn.tofile(d / "idx_tkn.bin")
        idx_kv.tofile(d / "idx_kv.bin")
        idx_kg.tofile(d / "idx_kg.bin")
        idx_ape.tofile(d / "idx_ape.bin")
        idx_kn.tofile(d / "idx_kn.bin")
        idx_q.tofile(d / "idx_q.bin")
        idx_hw.tofile(d / "idx_hw.bin")
        frq10m.tofile(d / "idx_freqs.bin")

        tks = rmsnorm(idx_raw, bf16_u16_to_f32(idx_tkn), 1e-5).reshape(600, 4, 128)
        vals = tks @ idx_kv.T
        gts = tks @ idx_kg.T + idx_ape[None, :, :]
        gts_m = gts - np.max(gts, axis=1, keepdims=True)
        pr = np.exp(gts_m) / np.sum(np.exp(gts_m), axis=1, keepdims=True)
        ref_pooled = rmsnorm(np.sum(pr * vals, axis=1), idx_kn, 1e-5)

        k_rot = ref_pooled.copy()
        k_rot[:, 64:] = rope_interleaved(ref_pooled[:, 64:], np.arange(600) * 4, frq10m)
        q_rot = idx_q.reshape(2, 16, 128).copy()
        q_rot[:, :, 64:] = rope_interleaved(q_rot[:, :, 64:], np.array([2398, 2399])[:, None], frq10m)
        dots = np.einsum("thd,gd->thg", q_rot, k_rot)
        wsc = np.float32(1.0 / np.sqrt(2048.0))
        ref_scores = np.sum(np.maximum(0.0, dots) * (idx_hw * wsc)[:, :, None], axis=1).astype(np.float32)
        for t in range(2):
            own_g = (2398 + t) // 4
            ref_scores[t, own_g:] = -np.inf

        # 5. router_top16
        rt_lg = rng.normal(0, 1.5, (3, 512)).astype(np.float32)
        rt_bs = rng.normal(0, 0.2, (512,)).astype(np.float32)
        rt_lg.tofile(d / "rt_logits.bin")
        rt_bs.tofile(d / "rt_bias.bin")
        rt_s = sigmoid(rt_lg)
        rt_ch = rt_s + rt_bs[None, :]
        ref_rt_ids = np.argsort(-rt_ch, axis=-1, kind="stable")[:, :16].astype(np.uint32)
        ref_rt_s = np.take_along_axis(rt_s, ref_rt_ids, axis=-1)
        ref_rt_w = (ref_rt_s / (np.sum(ref_rt_s, axis=-1, keepdims=True) + 1e-20)) * np.float32(3.998)

        # 6. Engram (sym_i8_row + gate)
        eng_i8 = rng.integers(-127, 128, (2, 16, 96), dtype=np.int8)
        eng_sc16 = rng.uniform(0.01, 0.1, (2, 16)).astype(np.float16)
        eng_raw = np.zeros((2, 16, 98), dtype=np.uint8)
        eng_raw[:, :, :96] = eng_i8.view(np.uint8)
        eng_raw[:, :, 96:98] = eng_sc16.view(np.uint8).reshape(2, 16, 2)
        eng_hns = f32_to_bf16_u16(rng.uniform(0.5, 1.5, (16, 96)))
        eng_h = rng.normal(0, 0.5, (2, 4, 3072)).astype(np.float32)
        eng_v = rng.normal(0, 0.4, (2, 3072)).astype(np.float32)
        eng_ks = rng.normal(0, 0.4, (4, 2, 3072)).astype(np.float32)
        eng_gm = f32_to_bf16_u16(rng.uniform(0.5, 1.5, (3072,)))
        eng_nk = f32_to_bf16_u16(rng.uniform(0.5, 1.5, (4, 3072)))
        eng_nq = f32_to_bf16_u16(rng.uniform(0.5, 1.5, (4, 3072)))
        eng_sc = f32_to_bf16_u16(rng.normal(0, 0.1, (4, 3072)))
        eng_lv = np.array([1.0, 0.0], dtype=np.float32)
        for fn_, arr_ in [
            ("eng_raw.bin", eng_raw),
            ("eng_hns.bin", eng_hns),
            ("eng_h.bin", eng_h),
            ("eng_v.bin", eng_v),
            ("eng_ks.bin", eng_ks),
            ("eng_gm.bin", eng_gm),
            ("eng_nk.bin", eng_nk),
            ("eng_nq.bin", eng_nq),
            ("eng_sc.bin", eng_sc),
            ("eng_lv.bin", eng_lv),
        ]:
            arr_.tofile(d / fn_)
        eps_eng = np.finfo(np.float32).eps
        deq = eng_i8.astype(np.float32) * eng_sc16.astype(np.float32)[:, :, None]
        ref_eng_u = rmsnorm(deq, bf16_u16_to_f32(eng_hns)[None, :, :], eps_eng).reshape(2, 1536)
        ref_eng_h = eng_h.copy()
        y_v = rmsnorm(eng_v, bf16_u16_to_f32(eng_gm)[None, :], eps_eng)
        for t in range(2):
            if eng_lv[t] == 0.0:
                continue
            for c in range(4):
                kc = rmsnorm(eng_ks[c, t], bf16_u16_to_f32(eng_nk[c]), eps_eng)
                qc = rmsnorm(eng_h[t, c], bf16_u16_to_f32(eng_nq[c]), eps_eng)
                dc = float(np.dot(kc, qc) / np.sqrt(3072.0))
                s_val = np.sign(dc) * np.sqrt(max(abs(dc), 1e-6))
                gc = float(1.0 / (1.0 + np.exp(-s_val)))
                ref_eng_h[t, c] += eng_lv[t] * (gc + bf16_u16_to_f32(eng_sc[c])) * y_v[t]

        # 7. aux
        ag = rng.normal(0, 1.0, (1536,)).astype(np.float32)
        au = rng.normal(0, 1.0, (1536,)).astype(np.float32)
        alg = rng.normal(0, 3.0, (120832,)).astype(np.float32)
        alg[77777] = 25.5
        atr = rng.normal(0, 1.0, (128, 64)).astype(np.float32)
        ag.tofile(d / "aux_g.bin")
        au.tofile(d / "aux_u.bin")
        alg.tofile(d / "aux_lg.bin")
        atr.tofile(d / "aux_tr_in.bin")
        ref_sw = (ag * sigmoid(ag)) * au
        ref_bo = np.zeros((64, 512), dtype=np.uint16)
        ref_bo[:, 128:256] = f32_to_bf16_u16(atr.T)
        ref_eye = np.zeros((128, 512), dtype=np.float32)
        for r in range(128):
            ref_eye[r, 128 + r] = 1.0

        subprocess.run([args.bin, args.kdir, str(d)], check=True)

        # Verify every output.
        check_close("bf16_gemm", np.fromfile(d / "gemm_y.bin", np.float32).reshape(3, 64), ref_gemm, 1e-5)
        check_close("ihc_pre.xnorm", np.fromfile(d / "ihc_xnorm.bin", np.float32).reshape(2, 3072), ref_xnorm, 1e-5)
        check_close("ihc_pre.post", np.fromfile(d / "ihc_post_out.bin", np.float32).reshape(2, 4), ref_post, 1e-5)
        check_close(
            "ihc_head.xnorm", np.fromfile(d / "ihc_head_xnorm.bin", np.float32).reshape(2, 3072), ref_head_xnorm, 1e-5
        )
        check_close("ihc_post.h", np.fromfile(d / "ihc_h_after.bin", np.float32).reshape(2, 4, 3072), ref_h_after, 1e-5)
        check_close("mla.q_a_norm", np.fromfile(d / "mla_qres.bin", np.float32).reshape(4, 1024), ref_qres, 1e-5)
        got_ckv = bf16_u16_to_f32(np.fromfile(d / "mla_ckv.bin", np.uint16).reshape(512, 512))
        got_kpe = bf16_u16_to_f32(np.fromfile(d / "mla_kpe.bin", np.uint16).reshape(512, 64))
        slots = [510, 511, 0, 1]
        check_close("mla.kv_store.ckv", got_ckv[slots], ckv_bf, 1e-3)
        check_close("mla.kv_store.kpe", got_kpe[slots], kpe_rot_w, 1e-3)
        check_close("mla.q_rope", np.fromfile(d / "mla_q_roped.bin", np.float32).reshape(4, 32, 256), q_roped, 1e-5)
        check_close("mla.q_absorb", np.fromfile(d / "mla_qlat.bin", np.float32).reshape(4, 32, 512), ref_qlat, 1e-5)
        check_close("mla.attn_sink", np.fromfile(d / "mla_ulat.bin", np.float32).reshape(4, 32, 512), ref_ulat, 1e-4)
        check_close("mla.v_gate", np.fromfile(d / "mla_vout.bin", np.float32).reshape(4, 32 * 256), ref_vout, 1e-4)
        check_close("idx.pool", np.fromfile(d / "idx_pooled.bin", np.float32).reshape(600, 128), ref_pooled, 1e-4)
        got_sc = np.fromfile(d / "idx_scores.bin", np.float32).reshape(2, 600)
        for t in range(2):
            own_g = (2398 + t) // 4
            assert np.all(np.isneginf(got_sc[t, own_g:])), "masked own/future groups must be -inf"
            check_close(f"idx.score[t={t}]", got_sc[t, :own_g], ref_scores[t, :own_g], 1e-4)
        got_sel = np.fromfile(d / "idx_sel.bin", np.int32).reshape(2, 512)
        for t in range(2):
            own_g = (2398 + t) // 4
            assert got_sel[t, 511] == own_g, f"slot 511 must be own_g {own_g}, got {got_sel[t, 511]}"
            picks = got_sel[t, :511]
            assert len(set(picks.tolist())) == 511, "duplicate picks in topk511!"
            kth = np.partition(got_sc[t, :own_g], -511)[-511]
            assert np.all(got_sc[t, picks] >= kth - 1e-6), "topk511 picked element below 511th threshold!"
        print("  idx.topk511              2x511 exact + own_g slot 511 OK")

        got_rt_ids = np.fromfile(d / "rt_ids.bin", np.uint32).reshape(3, 16)
        got_rt_w = np.fromfile(d / "rt_w.bin", np.float32).reshape(3, 16)
        assert np.array_equal(got_rt_ids, ref_rt_ids), f"router ids mismatch: {got_rt_ids} vs {ref_rt_ids}"
        check_close("router_top16.w", got_rt_w, ref_rt_w, 1e-5)

        check_close("engram.deq_norm", np.fromfile(d / "eng_u.bin", np.float32).reshape(2, 1536), ref_eng_u, 1e-5)
        check_close("engram.gate", np.fromfile(d / "eng_h_after.bin", np.float32).reshape(2, 4, 3072), ref_eng_h, 1e-5)

        check_close("aux.swiglu", np.fromfile(d / "aux_sw_out.bin", np.float32), ref_sw, 1e-5)
        got_aid = int(np.fromfile(d / "aux_aid.bin", np.uint32)[0])
        got_avl = float(np.fromfile(d / "aux_avl.bin", np.float32)[0])
        assert got_aid == 77777 and abs(got_avl - 25.5) < 1e-6, f"argmax mismatch: {got_aid}, {got_avl}"
        print(f"  aux.argmax               id={got_aid} val={got_avl:.2f} OK")
        got_bo = np.fromfile(d / "aux_bo.bin", np.uint16).reshape(64, 512)
        assert np.array_equal(got_bo, ref_bo), "transpose_f32_to_bf16 mismatch!"
        print("  aux.trans_bf16           bit-exact OK")
        got_eye = np.fromfile(d / "aux_eye.bin", np.float32).reshape(128, 512)
        assert np.array_equal(got_eye, ref_eye), "make_eye_chunk mismatch!"
        print("  aux.eye                  bit-exact OK")

    print("ALL_11_HY41_KERNELS_ORACLE_PASS")


if __name__ == "__main__":
    main()
