#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Live GPU Golden Oracle Test for Mistral 5 2-Matrix Ragged-H PAIR1 MoE Kernels."""

import argparse
import struct
import subprocess
import tempfile
from pathlib import Path

import numpy as np
import stq_oracle as oracle


def bf16_rne(x: np.ndarray) -> np.ndarray:
    u = np.asarray(x, dtype=np.float32).view(np.uint32).copy()
    u += np.uint32(0x7FFF) + ((u >> np.uint32(16)) & np.uint32(1))
    u &= np.uint32(0xFFFF0000)
    return u.view(np.float32)


def clamped_relu2(x: np.ndarray) -> np.ndarray:
    xp = bf16_rne(np.maximum(np.float32(0.0), np.asarray(x, dtype=np.float32)))
    y = bf16_rne(np.float32(16.0) * np.tanh(xp / np.float32(16.0)))
    return bf16_rne(y * y)


def pack_pair1_table() -> bytes:
    out = bytearray()
    for mult, rot, m0, m1 in oracle.PAIR1_W16_V1_ROWS:
        out += struct.pack("<IIII", mult, (32 - rot) & 31, m0, m1)
    return bytes(out)


def rel_err(a: np.ndarray, b: np.ndarray) -> float:
    return float(np.linalg.norm(a - b) / (np.linalg.norm(b) + 1e-12))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--bin", required=True)
    ap.add_argument("--kdir", required=True)
    args = ap.parse_args()

    rng = np.random.default_rng(12345)
    # 6 experts with ragged padded_H and mixed (n1, n2) spanning n<=32 and n>32
    exp_specs = [
        (256, 24, 28),
        (512, 32, 36),
        (384, 40, 24),
        (128, 48, 56),
        (512, 28, 32),
        (256, 64, 44),
    ]
    n_exp = len(exp_specs)
    L = 256
    H_max = 512
    topk = 4
    tile_order = 1  # pair_major
    win_mode = 0  # w16
    flags = tile_order | (win_mode << 1)

    weights_blob = bytearray()
    exp_offs = bytearray()
    w1_dense = []
    w2_dense = []

    def append_aligned(data: bytes, align: int = 64) -> int:
        pad = (-len(weights_blob)) % align
        weights_blob.extend(b"\x00" * pad)
        off = len(weights_blob)
        weights_blob.extend(data)
        return off

    for e, (pad_H, n1, n2) in enumerate(exp_specs):
        it1, ot1 = L // 16, pad_H // 16
        it2, ot2 = pad_H // 16, L // 16
        t1 = rng.integers(0, 65536, size=(ot1 // 2, it1, 2, n1), dtype=np.uint16)
        t2 = rng.integers(0, 65536, size=(ot2 // 2, it2, 2, n2), dtype=np.uint16)
        w1_suh = rng.choice([-1.0, 1.0], size=(L,)).astype(np.float16)
        w1_svh = rng.uniform(0.05, 0.25, size=(pad_H,)).astype(np.float16)
        w2_suh = rng.choice([-1.0, 1.0], size=(pad_H,)).astype(np.float16)
        w2_svh = rng.uniform(0.05, 0.25, size=(L,)).astype(np.float16)

        w1_suh_off = append_aligned(w1_suh.tobytes())
        w1_svh_off = append_aligned(w1_svh.tobytes())
        w2_suh_off = append_aligned(w2_suh.tobytes())
        w2_svh_off = append_aligned(w2_svh.tobytes())
        # Contiguous slot holding [w1.trellis_pm, w2.trellis_pm]
        slot_base_off = append_aligned(t1.tobytes(), 256)
        w2_slot_off = len(weights_blob) - slot_base_off
        pad_w2 = (-w2_slot_off) % 64
        weights_blob.extend(b"\x00" * pad_w2)
        w2_slot_off += pad_w2
        weights_blob.extend(t2.tobytes())
        w1_direct_off = slot_base_off
        w2_direct_off = slot_base_off + w2_slot_off

        exp_offs += struct.pack(
            "<12I",
            w1_suh_off,
            w1_svh_off,
            w2_suh_off,
            w2_svh_off,
            pad_H,
            n1,
            n2,
            w2_slot_off,
            slot_base_off,
            w1_direct_off,
            w2_direct_off,
            0,
        )

        # Reference effective dense matrices via stq_oracle.reconstruct_inner
        w1_q = oracle.f16_bits_to_f32(
            oracle.reconstruct_inner(t1, L, pad_H, n1, "pair1", width_bits=16, tile_order="pair_major")
        )
        w2_q = oracle.f16_bits_to_f32(
            oracle.reconstruct_inner(t2, pad_H, L, n2, "pair1", width_bits=16, tile_order="pair_major")
        )
        w1_dense.append((w1_q, w1_suh.view(np.uint16), w1_svh.view(np.uint16), pad_H))
        w2_dense.append((w2_q, w2_suh.view(np.uint16), w2_svh.view(np.uint16), pad_H))

    def eval_expert_w1(e: int, x_vec: np.ndarray) -> np.ndarray:
        wq, suh_u16, svh_u16, _ = w1_dense[e]
        xr = oracle.prepare_input(x_vec, suh_u16)
        yr = (xr.astype(np.float64) @ wq.astype(np.float64)).astype(np.float32)
        return clamped_relu2(oracle.finish_output(yr, svh_u16))

    def eval_expert_w2(e: int, mid_vec: np.ndarray) -> np.ndarray:
        wq, suh_u16, svh_u16, pad_H = w2_dense[e]
        xr = oracle.prepare_input(mid_vec[:pad_H], suh_u16)
        yr = (xr.astype(np.float64) @ wq.astype(np.float64)).astype(np.float32)
        return oracle.finish_output(yr, svh_u16)

    # Decode B=4 test data
    B_dec = 4
    x_dec = (rng.standard_normal((B_dec, L)) * 0.5).astype(np.float32)
    topk_ids_dec = np.array(
        [
            [0, 1, 2, 3],
            [1, 3, 4, 5],
            [0, 2, 4, 5],
            [0, 1, 3, 5],
        ],
        dtype=np.uint32,
    )
    topk_w_dec = rng.uniform(0.1, 0.5, size=(B_dec, topk)).astype(np.float32)

    # Deduplicate (u -> e, mask, slots)
    u_ids, u_mask, u_slots = [], [], []
    for e in range(n_exp):
        m, sl = 0, 0
        for b in range(B_dec):
            for s in range(topk):
                if topk_ids_dec[b, s] == e:
                    m |= 1 << b
                    sl |= s << (4 * b)
        if m:
            u_ids.append(e)
            u_mask.append(m)
            u_slots.append(sl)
    U_dec = len(u_ids)

    # Single-token B=1 routing (token 0 -> experts 0, 1, 2, 3 spanning n<=32 and n>32)
    b1_ids = topk_ids_dec[0].astype(np.uint32)
    b1_mask = np.ones((topk,), dtype=np.uint32)
    b1_slots = np.arange(topk, dtype=np.uint32)

    # Prefill M=37 test data (covers cnt > 16 and cnt <= 16 tiles)
    M_pf = 37
    x_pf = (rng.standard_normal((M_pf, L)) * 0.5).astype(np.float32)
    pf_ids = np.zeros((M_pf, topk), dtype=np.uint32)
    for m in range(M_pf):
        # Assign expert 0 and 1 to >20 tokens each so BM=32 tiles span cnt > 16 and cnt <= 16
        pf_ids[m] = [0, 1, (m % 4) + 2, ((m + 1) % 4) + 2]
        if pf_ids[m, 2] == pf_ids[m, 3]:
            pf_ids[m, 3] = (pf_ids[m, 3] + 1) % n_exp
    pf_w = rng.uniform(0.1, 0.5, size=(M_pf, topk)).astype(np.float32)

    # Build CSR + BM=32 tiles
    s_tok, s_w, s_slot = [], [], []
    t_exp, t_off, t_cnt = [], [], []
    for e in range(n_exp):
        cur = len(s_tok)
        for m in range(M_pf):
            for s in range(topk):
                if pf_ids[m, s] == e:
                    s_tok.append(m)
                    s_w.append(pf_w[m, s])
                    s_slot.append(s)
        cnt = len(s_tok) - cur
        pos = 0
        while pos < cnt:
            c = min(32, cnt - pos)
            t_exp.append(e)
            t_off.append(cur + pos)
            t_cnt.append(c)
            pos += c
    P_pf = len(s_tok)
    n_tiles = len(t_exp)

    with tempfile.TemporaryDirectory(prefix="stq_m5_p1_") as td:
        d = Path(td)
        (d / "meta.bin").write_bytes(
            struct.pack("<10I", n_exp, L, H_max, topk, B_dec, U_dec, M_pf, P_pf, n_tiles, flags)
        )
        (d / "pair1_table.bin").write_bytes(pack_pair1_table())
        (d / "weights_blob.bin").write_bytes(weights_blob)
        (d / "exp_offs.bin").write_bytes(exp_offs)
        x_dec.tofile(d / "dec_x.bin")
        topk_w_dec.tofile(d / "dec_topk_w.bin")
        np.array(u_ids, dtype=np.uint32).tofile(d / "dec_uniq_ids.bin")
        np.array(u_mask, dtype=np.uint32).tofile(d / "dec_uniq_mask.bin")
        np.array(u_slots, dtype=np.uint32).tofile(d / "dec_uniq_slots.bin")
        b1_ids.tofile(d / "b1_uniq_ids.bin")
        b1_mask.tofile(d / "b1_uniq_mask.bin")
        b1_slots.tofile(d / "b1_uniq_slots.bin")
        x_pf.tofile(d / "pf_x.bin")
        np.array(s_tok, dtype=np.uint32).tofile(d / "pf_sorted_tok.bin")
        np.array(s_w, dtype=np.float32).tofile(d / "pf_sorted_w.bin")
        np.array(s_slot, dtype=np.uint32).tofile(d / "pf_sorted_slot.bin")
        np.array(t_exp, dtype=np.uint32).tofile(d / "pf_tile_exp.bin")
        np.array(t_off, dtype=np.uint32).tofile(d / "pf_tile_off.bin")
        np.array(t_cnt, dtype=np.uint32).tofile(d / "pf_tile_cnt.bin")

        subprocess.run([args.bin, "--kdir", args.kdir, "--oracle-dir", str(d)], check=True)

        # Verify decode B=4 w1 & w2
        got_mid = np.fromfile(d / "out_dec_mid_direct.bin", dtype=np.float32).reshape(B_dec, topk, H_max)
        got_w2_sp2 = np.fromfile(d / "out_dec_w2_sp2.bin", dtype=np.float32).reshape(2, B_dec, L).sum(axis=0)
        got_b1 = np.fromfile(d / "out_b1_w2.bin", dtype=np.float32).reshape(L)

        want_mid = np.zeros_like(got_mid)
        want_w2 = np.zeros((B_dec, L), dtype=np.float32)
        for b in range(B_dec):
            for s in range(topk):
                e = int(topk_ids_dec[b, s])
                pad_H = exp_specs[e][0]
                m_vec = eval_expert_w1(e, x_dec[b])
                want_mid[b, s, :pad_H] = m_vec
                want_w2[b] += topk_w_dec[b, s] * eval_expert_w2(e, m_vec)
        # Mask compare on active [:pad_H] only
        e_dec_w1 = max(
            rel_err(
                got_mid[b, s, : exp_specs[int(topk_ids_dec[b, s])][0]],
                want_mid[b, s, : exp_specs[int(topk_ids_dec[b, s])][0]],
            )
            for b in range(B_dec)
            for s in range(topk)
        )
        e_dec_w2 = rel_err(got_w2_sp2, want_w2)
        e_dec_b1 = rel_err(got_b1, want_w2[0])
        assert e_dec_w1 < 1.5e-2, f"dec_w1 mismatch: {e_dec_w1}"
        assert e_dec_w2 < 5e-3, f"dec_w2 mismatch: {e_dec_w2}"
        assert e_dec_b1 < 5e-3, f"dec_b1 mismatch: {e_dec_b1}"

        # Verify prefill WMMA w1 & w2
        got_pf_mid = np.fromfile(d / "out_pf_mid.bin", dtype=np.float32).reshape(P_pf, H_max)
        got_pf_part = np.fromfile(d / "out_pf_partial.bin", dtype=np.float32).reshape(M_pf, topk, L)
        got_pf_out = got_pf_part.sum(axis=1)

        want_pf_out = np.zeros((M_pf, L), dtype=np.float32)
        e_pf_w1 = 0.0
        for p in range(P_pf):
            m = s_tok[p]
            s = s_slot[p]
            e = int(pf_ids[m, s])
            pad_H = exp_specs[e][0]
            m_vec = eval_expert_w1(e, x_pf[m])
            e_pf_w1 = max(e_pf_w1, rel_err(got_pf_mid[p, :pad_H], m_vec))
            want_pf_out[m] += pf_w[m, s] * eval_expert_w2(e, m_vec)
        e_pf_w2 = rel_err(got_pf_out, want_pf_out)
        assert e_pf_w1 < 1.5e-2, f"pf_w1 mismatch: {e_pf_w1}"
        assert e_pf_w2 < 5e-3, f"pf_w2 mismatch: {e_pf_w2}"

        print(
            f"PASS STQ_M5_PAIR1_GPU_ORACLE: dec_w1={e_dec_w1:.2e} dec_w2_sp2={e_dec_w2:.2e} "
            f"dec_b1={e_dec_b1:.2e} pf_w1={e_pf_w1:.2e} pf_w2={e_pf_w2:.2e}"
        )


if __name__ == "__main__":
    main()
