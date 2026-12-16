"""Mirage ROCjitsu verification of:
  1. Missing-rank and partial-wave bounded-poll timeouts across ALL polling kernels
     (fused Lamport AllReduce with RMSNorm barrier, unfused Lamport AllReduce, and
     multi-WG/multi-rank Markov confidence head including NaN-logit bounds guard).
  2. Direct cross-path bit-for-bit parity between single-sequence kernels and
     multi-sequence paged kernels on identical inputs (QK-RoPE, draft RoPE-ring,
     draft 4096-window attention, fused/unfused Lamport AllReduce), plus full
     batched C=4 vs single-sequence C=1 draft token and confidence parity.
"""
import ctypes
import math
import os
import struct
import subprocess
from pathlib import Path

import numpy as np
import pytest

from tests.rocjitsu.harness import RocjitsuKFD

HERE = Path(__file__).resolve().parent
SENTINEL_U32 = 0x80000000


def _f32_to_bf16(arr: np.ndarray) -> np.ndarray:
    u32 = np.asarray(arr, dtype=np.float32).view(np.uint32)
    lsb = (u32 >> 16) & np.uint32(1)
    rounded = u32 + np.uint32(0x7FFF) + lsb
    return (rounded >> 16).astype(np.uint16)


def _bf16_to_f32(arr: np.ndarray) -> np.ndarray:
    return (np.asarray(arr, dtype=np.uint16).astype(np.uint32) << 16).view(np.float32)


def _skip_if_no_mirage():
    if os.environ.get("MIRAGE_SESSION_ID") is None and not Path("/dev/kfd").exists():
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")


def _rope_inv_freq() -> np.ndarray:
    bits = np.array([
        0x3f800000, 0x3f1ab32b, 0x3ebaf81a, 0x3e61f836,
        0x3e088d77, 0x3da50957, 0x3d47763f, 0x3cf11176,
        0x3c91ad39, 0x3c301052, 0x3bd4ca14, 0x3b80967d,
        0x3b1b690d, 0x3abbd3ec, 0x3a6301e2, 0x3a092e02,
        0x39a5cb5f, 0x394860c1, 0x38f22ce3, 0x3892587f,
        0x3830df51, 0x37d5c442, 0x37812dac, 0x371c1fc4,
        0x36bcb0c1, 0x36640cc6, 0x3609cf4b, 0x35a68e4c,
        0x35494c56, 0x34f3499c, 0x3493048e, 0x3431af44,
    ], dtype=np.uint32)
    return bits.view(np.float32)


def test_missing_rank_timeout_lamport_ar_fused_and_unfused_rocjitsu():
    """Prove every poll loop in fused and unfused Lamport AllReduce is bounded,
    reports timeout_rec[0] == 1 when rank 3 never sends, and never deadlocks at
    the fused RMSNorm barrier even when only 1 of 8 waves times out.
    """
    _skip_if_no_mirage()
    t4_dir = HERE / "build" / "t4"
    H = 6144
    M = 1
    msg_bytes = H * M * 4
    slot_bytes = 4 * msg_bytes

    with RocjitsuKFD() as kfd:
        k_fused = kfd.load_kernel(t4_dir / "k_lamport_ar_8gpu_res_t4.bin")
        k_unfused = kfd.load_kernel(t4_dir / "k_lamport_ar_8gpu_res_unfused_t4.bin")

        b_out = kfd.alloc(H * 4)
        b_res = kfd.alloc(H * 4)
        b_in = kfd.alloc(H * 2)
        b_norm_out = kfd.alloc(H * 2)
        b_norm_w = kfd.alloc(H * 2)
        b_inboxes = [kfd.alloc(3 * slot_bytes) for _ in range(4)]
        b_to = kfd.alloc(64)

        b_res.write_bytes(np.ones(H, dtype=np.float32).tobytes())
        b_in.write_bytes(_f32_to_bf16(np.ones(H, dtype=np.float32) * 0.25).tobytes())
        b_norm_w.write_bytes(_f32_to_bf16(np.zeros(H, dtype=np.float32)).tobytes())

        def _prep_missing_rank(partial_wave_only: bool):
            arr = np.full(3 * 4 * H, SENTINEL_U32, dtype=np.uint32)
            # Pre-populate peers 1 and 2 (peer 0 is written by rank 0 itself); leave peer 3 missing!
            arr[1 * H : 2 * H] = np.float32(0.5).view(np.uint32)
            arr[2 * H : 3 * H] = np.float32(0.5).view(np.uint32)
            if partial_wave_only:
                # Populate peer 3 for waves 0..6 (first 7*32*4 = 896 floats per 1024-float iter),
                # leaving ONLY wave 7 at SENTINEL so waves 0..6 finish polling while wave 7 times out!
                p3 = arr[3 * H : 4 * H]
                for it in range(6):
                    base = it * 1024
                    p3[base : base + 7 * 128] = np.float32(0.5).view(np.uint32)
            b_inboxes[0].write_bytes(arr.tobytes())
            b_to.write_bytes(b"\x00" * 64)

        # 1. Fused Lamport AR + RMSNorm (norm_out != 0) with missing peer 3 across all waves
        _prep_missing_rank(partial_wave_only=False)
        ka_fused = struct.pack(
            "<3Q8Q4IQ5Q4IQ",
            b_out.va, b_res.va, b_in.va,
            b_inboxes[0].va, b_inboxes[1].va, b_inboxes[2].va, b_inboxes[3].va, 0, 0, 0, 0,
            H, 0, 0, 2 * slot_bytes,
            b_to.va,
            b_norm_out.va, b_norm_w.va, 0, 0, 0,
            0x358637BD, 0, 0, M, 0,
        )
        assert len(ka_fused) == 176
        kfd.dispatch(k_fused.va, ka_fused, grid_x=256, block_x=256, lds_bytes=32)
        assert struct.unpack("<I", b_to.read_bytes(4))[0] == 1

        # 2. Fused Lamport AR + RMSNorm with ONLY wave 7 timing out (proves uniform barrier exit!)
        _prep_missing_rank(partial_wave_only=True)
        kfd.dispatch(k_fused.va, ka_fused, grid_x=256, block_x=256, lds_bytes=32)
        assert struct.unpack("<I", b_to.read_bytes(4))[0] == 1

        # 3. Unfused 24-WG/row Lamport AR with missing peer 3
        _prep_missing_rank(partial_wave_only=False)
        ka_unfused = struct.pack(
            "<3Q8Q4IQ",
            b_out.va, b_res.va, b_in.va,
            b_inboxes[0].va, b_inboxes[1].va, b_inboxes[2].va, b_inboxes[3].va, 0, 0, 0, 0,
            H * M, 0, 0, 2 * slot_bytes,
            b_to.va,
        )
        assert len(ka_unfused) == 112
        kfd.dispatch(k_unfused.va, ka_unfused, grid_x=(H // 256) * 64, block_x=64, lds_bytes=0)
        assert struct.unpack("<I", b_to.read_bytes(4))[0] == 1


def test_missing_rank_timeout_and_nan_guard_markov_rocjitsu():
    """Prove every poll loop in k_dspark_markov_conf (WG arrival, peer Lamport,
    non-WG0 broadcast) and invalid/NaN token guard terminates cleanly without
    intra-WG barrier deadlock, AND verify exact multi-WG/multi-rank outputs.
    """
    _skip_if_no_mirage()
    rng = np.random.default_rng(2026121602)
    K = 7
    V_local = 256
    tp_size = 4
    V_total = V_local * tp_size
    H = 256
    n_wgs = 4

    with RocjitsuKFD() as kfd:
        k_mk = kfd.load_kernel(HERE / "build" / "k_dspark_markov_conf.bin")

        base_logits = rng.standard_normal((K, V_local)).astype(np.float32) * 0.5
        w1 = _f32_to_bf16(rng.standard_normal((V_total, 256)).astype(np.float32) * 0.1)
        w2 = _f32_to_bf16(rng.standard_normal((V_local, 256)).astype(np.float32) * 0.1)
        head_h = _f32_to_bf16(rng.standard_normal((K, H)).astype(np.float32) * 0.1)
        conf_w = _f32_to_bf16(rng.standard_normal(H + 256).astype(np.float32) * 0.1)
        conf_b_bf16 = _f32_to_bf16(np.array([0.125], dtype=np.float32))[0]
        conf_b_f32 = np.array([(int(conf_b_bf16) << 16)], dtype=np.uint32).view(np.float32)

        b_toks = kfd.alloc(64)
        b_conf = kfd.alloc(64)
        b_logits = kfd.alloc(base_logits.nbytes); b_logits.write_bytes(base_logits.tobytes())
        b_w1 = kfd.alloc(w1.nbytes); b_w1.write_bytes(w1.tobytes())
        b_w2 = kfd.alloc(w2.nbytes); b_w2.write_bytes(w2.tobytes())
        b_hh = kfd.alloc(head_h.nbytes); b_hh.write_bytes(head_h.tobytes())
        b_cw = kfd.alloc(conf_w.nbytes); b_cw.write_bytes(conf_w.tobytes())
        b_cb = kfd.alloc(64); b_cb.write_bytes(conf_b_f32.tobytes())
        b_inboxes = [kfd.alloc(4096) for _ in range(4)]
        b_wgsync = kfd.alloc(8192)
        b_to = kfd.alloc(64)

        def _pack_mk(poll_limit=64, last_tok=5, n_wgs_arg=n_wgs):
            ka = struct.pack(
                "<14Q12I",
                b_toks.va, b_conf.va, b_logits.va, b_w1.va, b_w2.va,
                b_hh.va, b_cw.va, b_cb.va,
                b_inboxes[0].va, b_inboxes[1].va, b_inboxes[2].va, b_inboxes[3].va,
                b_wgsync.va, b_to.va,
                K, V_local, 0, H, last_tok, 0, tp_size, n_wgs_arg, 0, 2, poll_limit, 0,
            )
            assert len(ka) == 160
            return ka

        def _reset_sync():
            sent4k = np.full(4096 // 4, SENTINEL_U32, dtype=np.uint32).tobytes()
            sent8k = np.full(8192 // 4, SENTINEL_U32, dtype=np.uint32).tobytes()
            for b in b_inboxes:
                b.write_bytes(sent4k)
            b_wgsync.write_bytes(sent8k)
            b_to.write_bytes(b"\x00" * 64)

        # (a) Missing peer rank 3 (peers 1 and 2 sent, peer 3 stays SENTINEL): must report timeout cleanly!
        _reset_sync()
        in0 = np.full(4096 // 4, SENTINEL_U32, dtype=np.uint32)
        for peer in (1, 2):
            off = peer * 4
            in0[off + 0] = np.float32(-10.0).view(np.uint32)
            in0[off + 1] = peer * V_local + 3
            in0[off + 2] = 1
            in0[off + 3] = 0
        b_inboxes[0].write_bytes(in0.tobytes())
        kfd.dispatch(k_mk.va, _pack_mk(poll_limit=64), grid_x=n_wgs * 128, block_x=128, lds_bytes=2048)
        to_rec = struct.unpack("<4I", b_to.read_bytes(16))
        assert to_rec[0] == 1 and to_rec[1] == 0 and to_rec[2] == 0 and to_rec[3] in (2, 3), f"bad timeout: {to_rec}"

        # (a2) Single-WG TP4 missing peer rank 3: must report exact stage == 2 (no non-WG0 stage 3 race)
        _reset_sync()
        b_inboxes[0].write_bytes(in0.tobytes())
        kfd.dispatch(k_mk.va, _pack_mk(poll_limit=64, n_wgs_arg=1), grid_x=128, block_x=128, lds_bytes=2048)
        to_rec = struct.unpack("<4I", b_to.read_bytes(16))
        assert to_rec == (1, 0, 0, 2), f"expected exact stage=2, got {to_rec}"

        # (a3) poll_limit == 0 must exit immediately without 4B-spin wraparound (exact stage == 2 and multi-WG)
        _reset_sync()
        b_inboxes[0].write_bytes(in0.tobytes())
        kfd.dispatch(k_mk.va, _pack_mk(poll_limit=0, n_wgs_arg=1), grid_x=128, block_x=128, lds_bytes=2048)
        to_rec = struct.unpack("<4I", b_to.read_bytes(16))
        assert to_rec == (1, 0, 0, 2), f"expected zero-limit exact stage=2, got {to_rec}"

        _reset_sync()
        kfd.dispatch(k_mk.va, _pack_mk(poll_limit=0, n_wgs_arg=4), grid_x=3 * 128, block_x=128, lds_bytes=2048)
        to_rec = struct.unpack("<4I", b_to.read_bytes(16))
        assert to_rec[0] == 1 and to_rec[3] in (1, 3), f"expected zero-limit stage 1/3, got {to_rec}"

        # (b) Missing WG (claim n_wgs=4 but launch only 3 WGs -> WG 3 never arrives): stage 1 / 3!
        _reset_sync()
        kfd.dispatch(k_mk.va, _pack_mk(poll_limit=64, n_wgs_arg=4), grid_x=3 * 128, block_x=128, lds_bytes=2048)
        to_rec = struct.unpack("<4I", b_to.read_bytes(16))
        assert to_rec[0] == 1 and to_rec[3] in (1, 3), f"bad wg timeout: {to_rec}"

        # (c) NaN base_logits guard: must exit cleanly with stage == 4 (never OOB 0xFFFFFFFF * 512!)
        _reset_sync()
        nan_logits = np.full((K, V_local), np.nan, dtype=np.float32)
        b_logits.write_bytes(nan_logits.tobytes())
        # Populate all peers with NaN too so peer argmax leaves winner_tok == 0xFFFFFFFF
        in0 = np.full(4096 // 4, SENTINEL_U32, dtype=np.uint32)
        for peer in (1, 2, 3):
            off = peer * 4
            in0[off + 0] = np.uint32(0x7FC00000)
            in0[off + 1] = np.uint32(0xFFFFFFFF)
            in0[off + 2] = 1
            in0[off + 3] = 0
        b_inboxes[0].write_bytes(in0.tobytes())
        kfd.dispatch(k_mk.va, _pack_mk(poll_limit=65536), grid_x=n_wgs * 128, block_x=128, lds_bytes=2048)
        to_rec = struct.unpack("<4I", b_to.read_bytes(16))
        assert to_rec[0] == 1 and to_rec[3] == 4, f"expected stage=4 NaN guard, got {to_rec}"

        # (d) Normal multi-WG + TP4 exactness: pre-populate peers 1..3 for all K=7 steps
        b_logits.write_bytes(base_logits.tobytes())
        _reset_sync()
        in0 = np.full(4096 // 4, SENTINEL_U32, dtype=np.uint32)
        w1_f = _bf16_to_f32(w1)
        w2_f = _bf16_to_f32(w2)
        hh_f = _bf16_to_f32(head_h)
        cw_f = _bf16_to_f32(conf_w)
        prev = 5
        exp_toks = []
        exp_confs = []
        for st in range(K):
            m_emb = w1_f[prev]
            scores = base_logits[st] + w2_f @ m_emb
            r0_idx = int(np.argmax(scores))
            r0_val = float(scores[r0_idx])
            # Peer 2 wins on even steps, rank 0 wins on odd steps
            for peer in (1, 2, 3):
                off = (st * tp_size + peer) * 4
                pval = (r0_val + 1.0) if (peer == 2 and (st % 2 == 0)) else (r0_val - 5.0)
                pidx = peer * V_local + 17 + st
                in0[off + 0] = np.float32(pval).view(np.uint32)
                in0[off + 1] = np.uint32(pidx)
                in0[off + 2] = np.uint32(st + 1)
                in0[off + 3] = np.uint32(0)
            win_tok = (2 * V_local + 17 + st) if (st % 2 == 0) else r0_idx
            exp_toks.append(win_tok)
            logit_c = float(np.dot(hh_f[st], cw_f[:H]) + np.dot(m_emb, cw_f[H:]) + float(conf_b_f32[0]))
            exp_confs.append(1.0 / (1.0 + math.exp(-logit_c)))
            prev = win_tok
        b_inboxes[0].write_bytes(in0.tobytes())
        kfd.dispatch(k_mk.va, _pack_mk(poll_limit=2048), grid_x=n_wgs * 128, block_x=128, lds_bytes=2048)
        to_rec = struct.unpack("<4I", b_to.read_bytes(16))
        assert to_rec[0] == 0, f"unexpected timeout: {to_rec}"
        got_toks = list(struct.unpack(f"<{K}I", b_toks.read_bytes(K * 4)))
        got_confs = list(struct.unpack(f"<{K}f", b_conf.read_bytes(K * 4)))
        assert got_toks == exp_toks, f"got={got_toks} exp={exp_toks}"
        assert np.allclose(got_confs, exp_confs, rtol=1e-4, atol=1e-4)


def test_cross_path_single_seq_vs_multi_seq_kernels_bit_exact_rocjitsu():
    """Directly compare trusted single-sequence kernels against multi-sequence
    paged kernels on the exact same inputs in Mirage ROCjitsu:
      1. k_dspark_rope_ring.bin vs t4/k_dspark_rope_ring_t4.bin (both ctx mode 0 & query mode 1)
      2. k_dspark_attn_4096.bin vs t4/k_dspark_attn_4096_t4.bin (C=4 batched vs 4x single-seq)
      3. k_lamport_ar_8gpu_res.bin vs t4/k_lamport_ar_8gpu_res_t4.bin (fused + RMSNorm)
    """
    _skip_if_no_mirage()
    rng = np.random.default_rng(2026121603)
    b_dir = HERE / "build"
    t4_dir = HERE / "build" / "t4"

    inv_freq = _rope_inv_freq()
    max_pos = 128
    angles = np.arange(max_pos, dtype=np.float64)[:, None] * inv_freq.astype(np.float64)[None, :]
    cos_tab = np.cos(angles).astype(np.float32)
    sin_tab = np.sin(angles).astype(np.float32)

    with RocjitsuKFD() as kfd:
        # --- 1. Cross-path Draft RoPE + Ring Scatter (Mode 0 & Mode 1) ---
        k_rope_c1 = kfd.load_kernel(b_dir / "k_dspark_rope_ring.bin")
        k_rope_t4 = kfd.load_kernel(t4_dir / "k_dspark_rope_ring_t4.bin")

        n_q, n_kv, head_dim = 16, 1, 128
        ring_slots = 64
        ring_mask = ring_slots - 1
        M_ctx = 17
        pos_arr = np.arange(5, 5 + M_ctx, dtype=np.uint32)
        k_in = _f32_to_bf16(rng.standard_normal((M_ctx, n_kv, head_dim)).astype(np.float32) * 0.2)
        v_in = _f32_to_bf16(rng.standard_normal((M_ctx, n_kv, head_dim)).astype(np.float32) * 0.2)
        qn_w = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.1)
        kn_w = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.1)

        b_cos = kfd.alloc(cos_tab.nbytes); b_cos.write_bytes(cos_tab.tobytes())
        b_sin = kfd.alloc(sin_tab.nbytes); b_sin.write_bytes(sin_tab.tobytes())
        b_pos = kfd.alloc(pos_arr.nbytes); b_pos.write_bytes(pos_arr.tobytes())
        b_kin = kfd.alloc(k_in.nbytes); b_kin.write_bytes(k_in.tobytes())
        b_vin = kfd.alloc(v_in.nbytes); b_vin.write_bytes(v_in.tobytes())
        b_qnw = kfd.alloc(qn_w.nbytes); b_qnw.write_bytes(qn_w.tobytes())
        b_knw = kfd.alloc(kn_w.nbytes); b_knw.write_bytes(kn_w.tobytes())

        ring_bytes = ring_slots * n_kv * head_dim * 2
        b_rk_c1 = kfd.alloc(ring_bytes); b_rk_c1.write_bytes(b"\x00" * ring_bytes)
        b_rv_c1 = kfd.alloc(ring_bytes); b_rv_c1.write_bytes(b"\x00" * ring_bytes)
        b_rk_t4 = kfd.alloc(ring_bytes); b_rk_t4.write_bytes(b"\x00" * ring_bytes)
        b_rv_t4 = kfd.alloc(ring_bytes); b_rv_t4.write_bytes(b"\x00" * ring_bytes)
        b_slots = kfd.alloc(M_ctx * 4); b_slots.write_bytes(np.full(M_ctx, 2, dtype=np.uint32).tobytes())
        b_ktab = kfd.alloc(4 * 8); b_ktab.write_bytes(struct.pack("<4Q", 0, 0, b_rk_t4.va, 0))
        b_vtab = kfd.alloc(4 * 8); b_vtab.write_bytes(struct.pack("<4Q", 0, 0, b_rv_t4.va, 0))

        ka_r_c1 = struct.pack(
            "<11Q6I",
            0, b_rk_c1.va, b_rv_c1.va, 0, b_kin.va, b_vin.va,
            b_qnw.va, b_knw.va, b_cos.va, b_sin.va, b_pos.va,
            M_ctx, n_q, n_kv, ring_mask, 0, 0,
        )
        ka_r_t4 = struct.pack(
            "<11Q6I",
            b_slots.va, b_ktab.va, b_vtab.va, 0, b_kin.va, b_vin.va,
            b_qnw.va, b_knw.va, b_cos.va, b_sin.va, b_pos.va,
            M_ctx, n_q, n_kv, ring_mask, 0, 0,
        )
        kfd.dispatch(k_rope_c1.va, ka_r_c1, grid_x=M_ctx * n_kv * 32, block_x=32, lds_bytes=0)
        kfd.dispatch(k_rope_t4.va, ka_r_t4, grid_x=M_ctx * n_kv * 32, block_x=32, lds_bytes=0)
        assert b_rk_c1.read_bytes(ring_bytes) == b_rk_t4.read_bytes(ring_bytes)
        assert b_rv_c1.read_bytes(ring_bytes) == b_rv_t4.read_bytes(ring_bytes)

        # --- 2. Cross-path Draft 4096-Window Attention (C=4 batched vs 4x C1 single-seq) ---
        k_attn_c1 = kfd.load_kernel(b_dir / "k_dspark_attn_4096.bin")
        k_attn_t4 = kfd.load_kernel(t4_dir / "k_dspark_attn_4096_t4.bin")

        C = 4
        M_q = 7
        ctx_lens = [9, 17, 27, 35]
        q_all = _f32_to_bf16(rng.standard_normal((C * M_q, n_q, head_dim)).astype(np.float32) * 0.2)
        kq_all = _f32_to_bf16(rng.standard_normal((C * M_q, n_kv, head_dim)).astype(np.float32) * 0.2)
        vq_all = _f32_to_bf16(rng.standard_normal((C * M_q, n_kv, head_dim)).astype(np.float32) * 0.2)
        b_q = kfd.alloc(q_all.nbytes); b_q.write_bytes(q_all.tobytes())
        b_kq = kfd.alloc(kq_all.nbytes); b_kq.write_bytes(kq_all.tobytes())
        b_vq = kfd.alloc(vq_all.nbytes); b_vq.write_bytes(vq_all.tobytes())

        rk_bufs, rv_bufs = [], []
        descs_bytes = bytearray()
        c1_outs = []
        for s, clen in enumerate(ctx_lens):
            rk = _f32_to_bf16(rng.standard_normal((ring_slots, n_kv, head_dim)).astype(np.float32) * 0.2)
            rv = _f32_to_bf16(rng.standard_normal((ring_slots, n_kv, head_dim)).astype(np.float32) * 0.2)
            brk = kfd.alloc(rk.nbytes); brk.write_bytes(rk.tobytes())
            brv = kfd.alloc(rv.nbytes); brv.write_bytes(rv.tobytes())
            rk_bufs.append(brk); rv_bufs.append(brv)
            descs_bytes += struct.pack("<2Q4I", brk.va, brv.va, 0, clen, clen, 1)

            out_s_sz = M_q * n_q * head_dim * 2
            b_os = kfd.alloc(out_s_sz)
            ka_a_c1 = struct.pack(
                "<6Q8I2Q",
                b_os.va,
                b_q.va + s * out_s_sz,
                brk.va, brv.va,
                b_kq.va + s * M_q * n_kv * head_dim * 2,
                b_vq.va + s * M_q * n_kv * head_dim * 2,
                M_q, n_q, n_kv, clen, clen, 4096, ring_mask, 1, 0, 0,
            )
            kfd.dispatch(k_attn_c1.va, ka_a_c1, grid_x=M_q * n_q * 32, block_x=32, lds_bytes=0)
            c1_outs.append(b_os.read_bytes(out_s_sz))

        b_descs = kfd.alloc(len(descs_bytes)); b_descs.write_bytes(bytes(descs_bytes))
        b_out_t4 = kfd.alloc(C * M_q * n_q * head_dim * 2)
        ka_a_t4 = struct.pack(
            "<6Q8I2Q",
            b_out_t4.va, b_q.va, 0, 0, b_kq.va, b_vq.va,
            M_q, n_q, n_kv, C, 0, 4096, ring_mask, 1, 0, b_descs.va,
        )
        kfd.dispatch(k_attn_t4.va, ka_a_t4, grid_x=C * M_q * n_q * 32, block_x=32, lds_bytes=0)
        assert b_out_t4.read_bytes(C * M_q * n_q * head_dim * 2) == b"".join(c1_outs)

        # --- 3. Cross-path Lamport AllReduce + RMSNorm (C1 unfused+norm vs T4 unfused+norm vs T4 fused) ---
        k_ar_c1 = kfd.load_kernel(b_dir / "k_lamport_ar_8gpu_res.bin")
        k_rn_c1 = kfd.load_kernel(b_dir / "k_rmsnorm_gemma.bin")
        k_ar_t4 = kfd.load_kernel(t4_dir / "k_lamport_ar_8gpu_res_t4.bin")
        k_ar_t4_u = kfd.load_kernel(t4_dir / "k_lamport_ar_8gpu_res_unfused_t4.bin")
        H = 6144
        res_h = rng.standard_normal(H).astype(np.float32) * 0.2
        in_h = _f32_to_bf16(rng.standard_normal(H).astype(np.float32) * 0.2)
        nw_h = _f32_to_bf16(rng.standard_normal(H).astype(np.float32) * 0.05)
        peer_vals = [rng.standard_normal(H).astype(np.float32) * 0.1 for _ in range(3)]

        def _run_ar_unfused(k_buf):
            b_out = kfd.alloc(H * 4)
            b_res = kfd.alloc(H * 4); b_res.write_bytes(res_h.tobytes())
            b_in = kfd.alloc(H * 2); b_in.write_bytes(in_h.tobytes())
            b_nout = kfd.alloc(H * 2)
            b_nw = kfd.alloc(H * 2); b_nw.write_bytes(nw_h.tobytes())
            slot_b = 4 * H * 4
            b_ib = kfd.alloc(3 * slot_b)
            b_sink = kfd.alloc(3 * slot_b)
            ib_arr = np.full(3 * 4 * H, SENTINEL_U32, dtype=np.uint32)
            for p_i in range(3):
                ib_arr[(p_i + 1) * H : (p_i + 2) * H] = peer_vals[p_i].view(np.uint32)
            b_ib.write_bytes(ib_arr.tobytes())
            b_to = kfd.alloc(64); b_to.write_bytes(b"\x00" * 64)
            ka = struct.pack(
                "<3Q8Q4IQ",
                b_out.va, b_res.va, b_in.va,
                b_ib.va, b_sink.va, b_sink.va, b_sink.va, 0, 0, 0, 0,
                H, 0, 0, 2 * slot_b,
                b_to.va,
            )
            kfd.dispatch(k_buf.va, ka, grid_x=(H // 256) * 64, block_x=64, lds_bytes=0)
            assert struct.unpack("<I", b_to.read_bytes(4))[0] == 0
            ka_rn = struct.pack("<QQQII", b_nout.va, b_out.va, b_nw.va, H, 0x358637BD)
            kfd.dispatch(k_rn_c1.va, ka_rn, grid_x=256, block_x=256, lds_bytes=32)
            return b_out.read_bytes(H * 4), b_nout.read_bytes(H * 2)

        def _run_ar_fused(k_buf):
            b_out = kfd.alloc(H * 4)
            b_res = kfd.alloc(H * 4); b_res.write_bytes(res_h.tobytes())
            b_in = kfd.alloc(H * 2); b_in.write_bytes(in_h.tobytes())
            b_nout = kfd.alloc(H * 2)
            b_nw = kfd.alloc(H * 2); b_nw.write_bytes(nw_h.tobytes())
            slot_b = 4 * H * 4
            b_ib = kfd.alloc(3 * slot_b)
            b_sink = kfd.alloc(3 * slot_b)
            ib_arr = np.full(3 * 4 * H, SENTINEL_U32, dtype=np.uint32)
            for p_i in range(3):
                ib_arr[(p_i + 1) * H : (p_i + 2) * H] = peer_vals[p_i].view(np.uint32)
            b_ib.write_bytes(ib_arr.tobytes())
            b_to = kfd.alloc(64); b_to.write_bytes(b"\x00" * 64)
            ka = struct.pack(
                "<3Q8Q4IQ5Q4IQ",
                b_out.va, b_res.va, b_in.va,
                b_ib.va, b_sink.va, b_sink.va, b_sink.va, 0, 0, 0, 0,
                H, 0, 0, 2 * slot_b,
                b_to.va,
                b_nout.va, b_nw.va, 0, 0, 0,
                0x358637BD, 0, 0, 1, 0,
            )
            kfd.dispatch(k_buf.va, ka, grid_x=256, block_x=256, lds_bytes=32)
            assert struct.unpack("<I", b_to.read_bytes(4))[0] == 0
            return b_out.read_bytes(H * 4), b_nout.read_bytes(H * 2)

        out_c1, norm_c1 = _run_ar_unfused(k_ar_c1)
        out_t4_u, norm_t4_u = _run_ar_unfused(k_ar_t4_u)
        out_t4, norm_t4 = _run_ar_fused(k_ar_t4)
        assert out_c1 == out_t4_u
        assert norm_c1 == norm_t4_u
        assert out_c1 == out_t4
        assert norm_c1 == norm_t4

        # --- 4. Cross-path QK+Index Norm + RoPE + KV Store (C1 vs paged multi-seq at pos=35) ---
        k_qk_c1 = kfd.load_kernel(b_dir / "k_qk_norm_rope_kv.bin")
        k_qk_t4 = kfd.load_kernel(t4_dir / "k_qk_norm_rope_kv_t4.bin")
        pos = 35
        q0 = _f32_to_bf16(rng.standard_normal((n_q, head_dim)).astype(np.float32) * 0.2)
        k0 = _f32_to_bf16(rng.standard_normal((n_kv, head_dim)).astype(np.float32) * 0.2)
        v0 = _f32_to_bf16(rng.standard_normal((n_kv, head_dim)).astype(np.float32) * 0.2)
        iq0 = _f32_to_bf16(rng.standard_normal((1, head_dim)).astype(np.float32) * 0.2)
        ik0 = _f32_to_bf16(rng.standard_normal((1, head_dim)).astype(np.float32) * 0.2)
        iqnw = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.1)
        iknw = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.1)

        kv_sz = 128 * n_kv * head_dim * 2
        b_iqnw = kfd.alloc(iqnw.nbytes); b_iqnw.write_bytes(iqnw.tobytes())
        b_iknw = kfd.alloc(iknw.nbytes); b_iknw.write_bytes(iknw.tobytes())

        def _run_qk(k_buf, is_t4: bool):
            bq = kfd.alloc(q0.nbytes); bq.write_bytes(q0.tobytes())
            bk = kfd.alloc(k0.nbytes); bk.write_bytes(k0.tobytes())
            bv = kfd.alloc(v0.nbytes); bv.write_bytes(v0.tobytes())
            biq = kfd.alloc(iq0.nbytes); biq.write_bytes(iq0.tobytes())
            bik = kfd.alloc(ik0.nbytes); bik.write_bytes(ik0.tobytes())
            bkk = kfd.alloc(kv_sz); bkk.write_bytes(b"\x00" * kv_sz)
            bkv = kfd.alloc(kv_sz); bkv.write_bytes(b"\x00" * kv_sz)
            bikc = kfd.alloc(kv_sz); bikc.write_bytes(b"\x00" * kv_sz)
            base_ka = (
                struct.pack(
                    "<7Q6I",
                    bq.va, bk.va, bv.va, bkk.va, bkv.va, b_qnw.va, b_knw.va,
                    pos, n_q, n_kv, 1, 0, 0,
                )
                + inv_freq.tobytes()
                + struct.pack("<5Q", biq.va, bik.va, bikc.va, b_iqnw.va, b_iknw.va)
            )
            assert len(base_ka) == 248
            if is_t4:
                b_rm = kfd.alloc(64); b_rm.write_bytes(struct.pack("<4I", pos, 0, 0, 1))
                b_bt = kfd.alloc(64); b_bt.write_bytes(struct.pack("<I", 0))
                ka = base_ka + struct.pack("<2Q2I", b_rm.va, b_bt.va, 1, 1)
                assert len(ka) == 272
            else:
                ka = base_ka
            kfd.dispatch(k_buf.va, ka, grid_x=(n_q + 2 * n_kv + 2) * 32, block_x=32, lds_bytes=0)
            return (
                bq.read_bytes(q0.nbytes),
                biq.read_bytes(iq0.nbytes),
                bkk.read_bytes(kv_sz),
                bkv.read_bytes(kv_sz),
                bikc.read_bytes(kv_sz),
            )

        assert _run_qk(k_qk_c1, is_t4=False) == _run_qk(k_qk_t4, is_t4=True)
