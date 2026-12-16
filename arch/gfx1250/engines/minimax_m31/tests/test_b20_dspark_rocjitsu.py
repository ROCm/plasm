"""Portable CPU ROCjitsu test suite for B20 DSpark GPU draft kernels:
  1. k_dspark_fc_bf16.bin     (BF16xBF16 WMMA GEMM: fc BF16 out & TP4 lm_head FP32 out)
  2. k_dspark_rope_ring.bin   (Gemma QK-Norm + partial NeoX RoPE dim=64 + 4096 ring KV)
  3. k_dspark_attn_4096.bin   (non-causal 4096-window GQA attention over ring + query KV)
  4. k_dspark_markov_conf.bin (persistent TP4 7-step greedy Markov + bounded Lamport + conf)
  5. End-to-end greedy speculation + target KV / index-key / block-score rollback across a
     128-token block boundary, proving 100% bit-exact parity with non-speculative greedy.

Run inside Mirage (CPU only, <= 2 threads):
  ROCR_VISIBLE_DEVICES="" HIP_VISIBLE_DEVICES="" CUDA_VISIBLE_DEVICES="" \
  mirage run --in-process --profile mi450x --wait-checking all --cpu-thread-budget 2 -- \
    python3 -m pytest -v -s arch/gfx1250/engines/minimax_m31/tests/test_b20_dspark_rocjitsu.py
"""
from __future__ import annotations

import math
import os
import struct
import sys
from pathlib import Path

import numpy as np
import pytest

_HERE = Path(__file__).resolve().parent
_REPO = _HERE.parents[4]
sys.path.insert(0, str(_REPO))
sys.path.insert(0, str(_HERE))

from tests.rocjitsu.harness import RocjitsuKFD
from dspark_reference import apply_partial_neox_rope, gemma_rms_norm, sigmoid, softmax
from prefill_causal_ref import (
    BLOCK_SIZE,
    compute_chunk_index_scores,
    prefill_attention_monolithic_fp64_ref,
    select_chunk_sparse_blocks,
)

BUILD = Path(os.environ.get("MINIMAX_DSPARK_BUILD", str(_HERE.parent / "build" / "dspark_wip")))
B17_BUILD = Path(os.environ.get("MINIMAX_PREFILL_BUILD", str(_HERE.parent / "build" / "prefill_wip")))
REQUIRED_BINS = (
    "k_dspark_fc_bf16.bin",
    "k_dspark_rope_ring.bin",
    "k_dspark_attn_4096.bin",
    "k_dspark_markov_conf.bin",
)


def _f32_to_bf16(x: np.ndarray) -> np.ndarray:
    u = np.asarray(x, dtype=np.float32).view(np.uint32)
    lsb = (u >> 16) & np.uint32(1)
    u = u + np.uint32(0x7FFF) + lsb
    return (u >> 16).astype(np.uint16)


def _bf16_to_f32(x: np.ndarray) -> np.ndarray:
    return (np.asarray(x, dtype=np.uint16).astype(np.uint32) << 16).view(np.float32)


def _build_cos_sin(max_pos: int, rotary_dim: int = 64, theta: float = 10_000_000.0):
    half = rotary_dim // 2
    inv_freq = 1.0 / (theta ** (np.arange(0, rotary_dim, 2, dtype=np.float64) / rotary_dim))
    pos = np.arange(max_pos, dtype=np.float64)[:, None]
    ang = pos * inv_freq[None, :]
    return np.cos(ang).astype(np.float32), np.sin(ang).astype(np.float32)


def _check_env():
    if os.environ.get("MIRAGE_SESSION_ID") is None and not Path("/dev/kfd").exists():
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")
    missing = [b for b in REQUIRED_BINS if not (BUILD / b).exists()]
    if missing:
        pytest.skip(f"Missing built B20 binaries: {missing}")


@pytest.fixture(scope="module")
def kfd():
    _check_env()
    with RocjitsuKFD(expected_arch="gfx1250") as ctx:
        yield ctx


@pytest.fixture(scope="module")
def kernels(kfd):
    return {name[:-4]: kfd.load_kernel(BUILD / name) for name in REQUIRED_BINS}


def _dispatch_fc(kfd, kern, x_bf16: np.ndarray, w_bf16: np.ndarray, out_f32: bool):
    M, K = x_bf16.shape
    N, Kw = w_bf16.shape
    assert K == Kw and K % 32 == 0
    y_bytes = M * N * (4 if out_f32 else 2)
    y_stride = N * (4 if out_f32 else 2)
    buf_y = kfd.alloc(max(y_bytes, 64), zero=True)
    buf_w = kfd.alloc(w_bf16.nbytes)
    buf_x = kfd.alloc(x_bf16.nbytes)
    buf_w.write_array(w_bf16)
    buf_x.write_array(x_bf16)

    ka = struct.pack(
        "<QQQIIIIIIIQ",
        buf_y.va, buf_w.va, buf_x.va,
        M, N, K, y_stride, K * 2, K * 2,
        1 if out_f32 else 0, 0,
    )
    n_mtiles = (M + 15) // 16
    n_ntiles = (N + 63) // 64
    kfd.dispatch(kern, ka, grid_x=n_mtiles * n_ntiles * 128, block_x=128, lds_bytes=0)
    if out_f32:
        return buf_y.read_array(np.float32, M * N).reshape(M, N)
    return buf_y.read_array(np.uint16, M * N).reshape(M, N)


def test_fc_bf16_onehot_and_random(kfd, kernels):
    """Test k_dspark_fc_bf16 on one-hot (0 mismatches) and random (BF16 fc + FP32 lm_head, non-64 N)."""
    kern = kernels["k_dspark_fc_bf16"]

    # 1. One-hot test (exact recovery of W rows, both BF16 and FP32 output!)
    M, K, N = 7, 128, 64
    rng = np.random.default_rng(202601)
    x_f32 = np.zeros((M, K), dtype=np.float32)
    hot_ks = [0, 15, 31, 32, 63, 95, 127]
    for r, hk in enumerate(hot_ks):
        x_f32[r, hk] = 1.0
    w_f32 = rng.normal(0.0, 0.5, size=(N, K)).astype(np.float32)
    w_bf16 = _f32_to_bf16(w_f32)
    x_bf16 = _f32_to_bf16(x_f32)

    y_bf16 = _dispatch_fc(kfd, kern, x_bf16, w_bf16, out_f32=False)
    ref_bf16 = np.stack([w_bf16[:, hk] for hk in hot_ks], axis=0)
    assert np.array_equal(y_bf16, ref_bf16), "One-hot BF16 fc mismatch!"

    y_f32 = _dispatch_fc(kfd, kern, x_bf16, w_bf16, out_f32=True)
    ref_f32 = _bf16_to_f32(ref_bf16)
    assert np.array_equal(y_f32, ref_f32), "One-hot FP32 lm_head mismatch!"

    # 2. Random test with non-multiple-of-64 N = 144 (like 50016 = 3126*16) and M = 7, K = 256
    M2, K2, N2 = 7, 256, 144
    x2 = _f32_to_bf16(rng.normal(0.0, 0.3, size=(M2, K2)).astype(np.float32))
    w2 = _f32_to_bf16(rng.normal(0.0, 0.3, size=(N2, K2)).astype(np.float32))
    ref2 = _bf16_to_f32(x2).astype(np.float64) @ _bf16_to_f32(w2).astype(np.float64).T

    got_bf16 = _bf16_to_f32(_dispatch_fc(kfd, kern, x2, w2, out_f32=False))
    got_f32 = _dispatch_fc(kfd, kern, x2, w2, out_f32=True)
    rel_bf16 = np.linalg.norm(got_bf16 - ref2) / np.linalg.norm(ref2)
    rel_f32 = np.linalg.norm(got_f32 - ref2) / np.linalg.norm(ref2)
    assert rel_bf16 < 3e-3, f"Random BF16 fc rel_L2={rel_bf16}"
    assert rel_f32 < 1e-5, f"Random FP32 lm_head rel_L2={rel_f32}"


def test_rope_ring_ctx_and_query_wraparound(kfd, kernels):
    """Test k_dspark_rope_ring in Mode 0 (ctx ring wraparound past 4096) and Mode 1 (query Q+K)."""
    kern = kernels["k_dspark_rope_ring"]
    rng = np.random.default_rng(202602)
    ring_size = 4096
    ring_mask = ring_size - 1
    n_q, n_kv, D = 16, 1, 128

    # Positions crossing 4096 wraparound!
    ctx_pos = np.array([4093, 4094, 4095, 4096, 4097, 4098], dtype=np.uint32)
    q_pos = np.arange(4099, 4106, dtype=np.uint32)
    cos_tab, sin_tab = _build_cos_sin(4110)

    k_norm_w = _f32_to_bf16(rng.normal(0.0, 0.2, size=(D,)).astype(np.float32))
    q_norm_w = _f32_to_bf16(rng.normal(0.0, 0.2, size=(D,)).astype(np.float32))

    # --- Mode 0: Context KV ring update (one-hot row 0 + random rows 1..5) ---
    M_ctx = len(ctx_pos)
    k_in_f32 = rng.normal(0.0, 0.5, size=(M_ctx, n_kv, D)).astype(np.float32)
    k_in_f32[0, 0, :] = 0.0
    k_in_f32[0, 0, 5] = 2.0  # one-hot inside rotary dim
    k_in_f32[0, 0, 70] = -1.5  # one-hot inside NoPE dim
    v_in_f32 = rng.normal(0.0, 0.5, size=(M_ctx, n_kv, D)).astype(np.float32)
    k_in_bf16 = _f32_to_bf16(k_in_f32)
    v_in_bf16 = _f32_to_bf16(v_in_f32)

    buf_k_ring = kfd.alloc(ring_size * n_kv * D * 2, zero=True)
    buf_v_ring = kfd.alloc(ring_size * n_kv * D * 2, zero=True)
    buf_k_in = kfd.alloc(k_in_bf16.nbytes)
    buf_v_in = kfd.alloc(v_in_bf16.nbytes)
    buf_knw = kfd.alloc(k_norm_w.nbytes)
    buf_qnw = kfd.alloc(q_norm_w.nbytes)
    buf_cos = kfd.alloc(cos_tab.nbytes)
    buf_sin = kfd.alloc(sin_tab.nbytes)
    buf_cpos = kfd.alloc(ctx_pos.nbytes)
    buf_k_in.write_array(k_in_bf16)
    buf_v_in.write_array(v_in_bf16)
    buf_knw.write_array(k_norm_w)
    buf_qnw.write_array(q_norm_w)
    buf_cos.write_array(cos_tab)
    buf_sin.write_array(sin_tab)
    buf_cpos.write_array(ctx_pos)

    ka0 = struct.pack(
        "<QQQQQQQQQQQIIIIII",
        0, buf_k_ring.va, buf_v_ring.va, 0, buf_k_in.va, buf_v_in.va,
        0, buf_knw.va, buf_cos.va, buf_sin.va, buf_cpos.va,
        M_ctx, n_q, n_kv, ring_mask, 0, 0,
    )
    kfd.dispatch(kern, ka0, grid_x=M_ctx * n_kv * 32, block_x=32, lds_bytes=0)

    k_ring_got = buf_k_ring.read_array(np.uint16, ring_size * n_kv * D).reshape(ring_size, n_kv, D)
    v_ring_got = buf_v_ring.read_array(np.uint16, ring_size * n_kv * D).reshape(ring_size, n_kv, D)

    k_ref = apply_partial_neox_rope(
        gemma_rms_norm(_bf16_to_f32(k_in_bf16), _bf16_to_f32(k_norm_w), 1e-6),
        ctx_pos.astype(np.int64), 64, 10_000_000.0,
    )
    for r, p in enumerate(ctx_pos):
        slot = int(p) & ring_mask
        assert np.array_equal(v_ring_got[slot], v_in_bf16[r]), f"V ring slot {slot} not bit-exact!"
        rel = np.linalg.norm(_bf16_to_f32(k_ring_got[slot]) - k_ref[r]) / np.linalg.norm(k_ref[r])
        assert rel < 3e-3, f"K ring slot {slot} rel_L2={rel}"

    # --- Mode 1: Query Q + K prep (M = 7) ---
    M_q = 7
    q_in_bf16 = _f32_to_bf16(rng.normal(0.0, 0.5, size=(M_q, n_q, D)).astype(np.float32))
    kq_in_bf16 = _f32_to_bf16(rng.normal(0.0, 0.5, size=(M_q, n_kv, D)).astype(np.float32))
    buf_q_out = kfd.alloc(q_in_bf16.nbytes, zero=True)
    buf_kq_out = kfd.alloc(kq_in_bf16.nbytes, zero=True)
    buf_q_in = kfd.alloc(q_in_bf16.nbytes)
    buf_kq_in = kfd.alloc(kq_in_bf16.nbytes)
    buf_qpos = kfd.alloc(q_pos.nbytes)
    buf_q_in.write_array(q_in_bf16)
    buf_kq_in.write_array(kq_in_bf16)
    buf_qpos.write_array(q_pos)

    ka1 = struct.pack(
        "<QQQQQQQQQQQIIIIII",
        buf_q_out.va, buf_kq_out.va, 0, buf_q_in.va, buf_kq_in.va, 0,
        buf_qnw.va, buf_knw.va, buf_cos.va, buf_sin.va, buf_qpos.va,
        M_q, n_q, n_kv, ring_mask, 1, 0,
    )
    kfd.dispatch(kern, ka1, grid_x=M_q * (n_q + n_kv) * 32, block_x=32, lds_bytes=0)

    q_got = _bf16_to_f32(buf_q_out.read_array(np.uint16, M_q * n_q * D).reshape(M_q, n_q, D))
    kq_got = _bf16_to_f32(buf_kq_out.read_array(np.uint16, M_q * n_kv * D).reshape(M_q, n_kv, D))
    q_ref = apply_partial_neox_rope(
        gemma_rms_norm(_bf16_to_f32(q_in_bf16), _bf16_to_f32(q_norm_w), 1e-6),
        q_pos.astype(np.int64), 64, 10_000_000.0,
    )
    kq_ref = apply_partial_neox_rope(
        gemma_rms_norm(_bf16_to_f32(kq_in_bf16), _bf16_to_f32(k_norm_w), 1e-6),
        q_pos.astype(np.int64), 64, 10_000_000.0,
    )
    assert np.linalg.norm(q_got - q_ref) / np.linalg.norm(q_ref) < 3e-3
    assert np.linalg.norm(kq_got - kq_ref) / np.linalg.norm(kq_ref) < 3e-3


def test_rope_ring_single_writer_over_ring_size(kfd, kernels):
    """Regression matching PR #38: when M > ring_size (e.g. long prefill > 4096 rows),
    k_dspark_rope_ring Mode 0 keeps only the newest ring_size rows so every ring slot has
    at most one writer (tested for both aligned and unaligned start positions).
    """
    kern = kernels["k_dspark_rope_ring"]
    rng = np.random.default_rng(202606)
    ring_size, ring_mask = 64, 63
    n_q, n_kv, D = 16, 1, 128
    k_nw = _f32_to_bf16(np.zeros((D,), dtype=np.float32))
    cos_tab, sin_tab = _build_cos_sin(300)
    buf_knw = kfd.alloc(k_nw.nbytes); buf_knw.write_array(k_nw)
    buf_cos = kfd.alloc(cos_tab.nbytes); buf_cos.write_array(cos_tab)
    buf_sin = kfd.alloc(sin_tab.nbytes); buf_sin.write_array(sin_tab)

    for start_pos, M_ctx in ((0, 150), (37, 135)):
        ctx_pos = np.arange(start_pos, start_pos + M_ctx, dtype=np.uint32)
        k_in = _f32_to_bf16(rng.normal(0.0, 0.5, size=(M_ctx, n_kv, D)).astype(np.float32))
        v_in = np.zeros((M_ctx, n_kv, D), dtype=np.uint16)
        # Distinct tag per row so any stale early writer overwriting a slot fails immediately!
        for r in range(M_ctx):
            v_in[r, 0, :] = np.uint16(0x3F80 + r)

        buf_kr = kfd.alloc(ring_size * n_kv * D * 2, zero=True)
        buf_vr = kfd.alloc(ring_size * n_kv * D * 2, zero=True)
        buf_ki = kfd.alloc(k_in.nbytes); buf_ki.write_array(k_in)
        buf_vi = kfd.alloc(v_in.nbytes); buf_vi.write_array(v_in)
        buf_cp = kfd.alloc(ctx_pos.nbytes); buf_cp.write_array(ctx_pos)

        ka = struct.pack(
            "<QQQQQQQQQQQIIIIII",
            0, buf_kr.va, buf_vr.va, 0, buf_ki.va, buf_vi.va,
            0, buf_knw.va, buf_cos.va, buf_sin.va, buf_cp.va,
            M_ctx, n_q, n_kv, ring_mask, 0, 0,
        )
        kfd.dispatch(kern, ka, grid_x=M_ctx * n_kv * 32, block_x=32, lds_bytes=0)

        kr_got = buf_kr.read_array(np.uint16, ring_size * n_kv * D).reshape(ring_size, n_kv, D)
        vr_got = buf_vr.read_array(np.uint16, ring_size * n_kv * D).reshape(ring_size, n_kv, D)
        first_keep = M_ctx - ring_size
        k_ref = apply_partial_neox_rope(
            gemma_rms_norm(_bf16_to_f32(k_in[first_keep:]), _bf16_to_f32(k_nw), 1e-6),
            ctx_pos[first_keep:].astype(np.int64), 64, 10_000_000.0,
        )
        for idx, r in enumerate(range(first_keep, M_ctx)):
            slot = int(ctx_pos[r]) & ring_mask
            assert np.array_equal(vr_got[slot], v_in[r]), f"Stale writer hit slot {slot} (start={start_pos})!"
            rel = np.linalg.norm(_bf16_to_f32(kr_got[slot]) - k_ref[idx]) / np.linalg.norm(k_ref[idx])
            assert rel < 3e-3, f"K ring slot {slot} rel_L2={rel}"


def test_attn_4096_onehot_and_window_wraparound(kfd, kernels):
    """Test k_dspark_attn_4096: one-hot key recovery, non-causal query block, and sliding window wraparound."""
    kern = kernels["k_dspark_attn_4096"]
    rng = np.random.default_rng(202603)
    M, n_q, n_kv, D = 7, 16, 1, 128

    # Use a compact power-of-2 ring (window=64, ring_size=64) to exercise exact wraparound
    # fast in ROCjitsu, plus a separate test with ring_size=4096, ctx_len=19!
    for window, ctx_len in ((64, 70), (4096, 19)):
        ring_size = window
        ring_mask = ring_size - 1
        q_start = ctx_len

        # Fill logical positions 0..ctx_len-1 into ring buffer at slot = pos & ring_mask
        k_logical = _f32_to_bf16(rng.normal(0.0, 0.5, size=(ctx_len, n_kv, D)).astype(np.float32))
        v_logical = _f32_to_bf16(rng.normal(0.0, 0.5, size=(ctx_len, n_kv, D)).astype(np.float32))
        q_bf16 = _f32_to_bf16(rng.normal(0.0, 0.5, size=(M, n_q, D)).astype(np.float32))
        kq_bf16 = _f32_to_bf16(rng.normal(0.0, 0.5, size=(M, n_kv, D)).astype(np.float32))
        vq_bf16 = _f32_to_bf16(rng.normal(0.0, 0.5, size=(M, n_kv, D)).astype(np.float32))

        # Make head 0 row 0 strongly select query token 6 (future query token -> proves NON-CAUSAL!)
        q_f = _bf16_to_f32(q_bf16)
        kq_f = _bf16_to_f32(kq_bf16)
        q_f[0, 0, :] = 0.0
        q_f[0, 0, 3] = 25.0
        kq_f[6, 0, :] = 0.0
        kq_f[6, 0, 3] = 25.0
        q_bf16 = _f32_to_bf16(q_f)
        kq_bf16 = _f32_to_bf16(kq_f)

        k_ring = np.zeros((ring_size, n_kv, D), dtype=np.uint16)
        v_ring = np.zeros((ring_size, n_kv, D), dtype=np.uint16)
        for p in range(ctx_len):
            k_ring[p & ring_mask] = k_logical[p]
            v_ring[p & ring_mask] = v_logical[p]

        buf_out = kfd.alloc(M * n_q * D * 2, zero=True)
        buf_q = kfd.alloc(q_bf16.nbytes)
        buf_kr = kfd.alloc(k_ring.nbytes)
        buf_vr = kfd.alloc(v_ring.nbytes)
        buf_kq = kfd.alloc(kq_bf16.nbytes)
        buf_vq = kfd.alloc(vq_bf16.nbytes)
        buf_q.write_array(q_bf16)
        buf_kr.write_array(k_ring)
        buf_vr.write_array(v_ring)
        buf_kq.write_array(kq_bf16)
        buf_vq.write_array(vq_bf16)

        ka = struct.pack(
            "<QQQQQQIIIIIIIIQ",
            buf_out.va, buf_q.va, buf_kr.va, buf_vr.va, buf_kq.va, buf_vq.va,
            M, n_q, n_kv, ctx_len, q_start, window, ring_mask, 0, 0,
        )
        kfd.dispatch(kern, ka, grid_x=M * n_q * 32, block_x=32, lds_bytes=0)

        got = _bf16_to_f32(buf_out.read_array(np.uint16, M * n_q * D).reshape(M, n_q, D))

        # Reference matching dspark_reference.py exact mask!
        k_all = np.concatenate([_bf16_to_f32(k_logical), _bf16_to_f32(kq_bf16)], axis=0)
        v_all = np.concatenate([_bf16_to_f32(v_logical), _bf16_to_f32(vq_bf16)], axis=0)
        all_pos = np.arange(ctx_len + M, dtype=np.int64)
        q_pos = np.arange(q_start, q_start + M, dtype=np.int64)
        dist = q_pos[:, None] - all_pos[None, :]
        mask = (dist < window) & (dist > -window)
        q_f32 = _bf16_to_f32(q_bf16)
        scores = np.einsum("qhd,td->hqt", q_f32, k_all[:, 0, :]) / math.sqrt(D)
        scores = np.where(mask[None, :, :], scores, -np.inf)
        probs = softmax(scores, axis=-1)
        ref = np.einsum("hqt,td->qhd", probs, v_all[:, 0, :])

        # Non-causal check: row 0 head 0 must match vq[6]
        assert np.allclose(got[0, 0], _bf16_to_f32(vq_bf16[6, 0]), atol=2e-2)
        rel = np.linalg.norm(got - ref) / np.linalg.norm(ref)
        assert rel < 3e-3, f"window={window} ctx={ctx_len} rel_L2={rel}"


def test_markov_conf_tp1_tp4_tiebreak_and_timeout(kfd, kernels):
    """Test k_dspark_markov_conf:
    1. 1-rank 7-step one-hot + random chain + confidence head exact parity.
    2. 4-rank TP4 Lamport argmax + deterministic lowest-global-id tie-break + multi-WG.
    3. Bounded poll timeout: missing peer rank exits cleanly with timeout_rec[0] == 1 (NO HANG!).
    """
    kern = kernels["k_dspark_markov_conf"]
    rng = np.random.default_rng(202604)
    K, R, H = 7, 256, 256  # H multiple of 128

    # --- 1. 1-rank 7-step chain (V=512) with deterministic transitions ---
    V = 512
    w1_f32 = rng.normal(0.0, 0.25, size=(V, R)).astype(np.float32)
    w2_f32 = rng.normal(0.0, 0.25, size=(V, R)).astype(np.float32)
    # Plant a distinct chain: 17 -> 42 -> 103 -> 255 -> 7 -> 388 -> 500 -> 12
    chain = [17, 42, 103, 255, 7, 388, 500, 12]
    for s in range(K):
        w1_f32[chain[s], :] = 0.0
        w1_f32[chain[s], s * 10] = 4.0
        w2_f32[chain[s + 1], :] = 0.0
        w2_f32[chain[s + 1], s * 10] = 4.0
    w1_bf16 = _f32_to_bf16(w1_f32)
    w2_bf16 = _f32_to_bf16(w2_f32)
    base_logits = rng.normal(0.0, 0.5, size=(K, V)).astype(np.float32)
    head_hidden = _f32_to_bf16(rng.normal(0.0, 0.4, size=(K, H)).astype(np.float32))
    conf_w = _f32_to_bf16(rng.normal(0.0, 0.2, size=(H + R,)).astype(np.float32))
    conf_b = np.array([0.35], dtype=np.float32)

    buf_toks = kfd.alloc(K * 4, zero=True)
    buf_conf = kfd.alloc(K * 4, zero=True)
    buf_base = kfd.alloc(base_logits.nbytes)
    buf_w1 = kfd.alloc(w1_bf16.nbytes)
    buf_w2 = kfd.alloc(w2_bf16.nbytes)
    buf_hh = kfd.alloc(head_hidden.nbytes)
    buf_cw = kfd.alloc(conf_w.nbytes)
    buf_cb = kfd.alloc(64, zero=True)
    buf_inbox = kfd.alloc(3 * K * 4 * 16)
    buf_wgsync = kfd.alloc(3 * K * 4 * 16)
    buf_trec = kfd.alloc(64, zero=True)

    buf_base.write_array(base_logits)
    buf_w1.write_array(w1_bf16)
    buf_w2.write_array(w2_bf16)
    buf_hh.write_array(head_hidden)
    buf_cw.write_array(conf_w)
    buf_cb.write_array(conf_b)
    sent_arr = np.full(3 * K * 4 * 4, 0x80000000, dtype=np.uint32)
    buf_inbox.write_array(sent_arr)
    buf_wgsync.write_array(sent_arr)

    ka_tp1 = struct.pack(
        "<QQQQQQQQQQQQQQIIIIIIIIIIII",
        buf_toks.va, buf_conf.va, buf_base.va, buf_w1.va, buf_w2.va,
        buf_hh.va, buf_cw.va, buf_cb.va,
        buf_inbox.va, 0, 0, 0,
        buf_wgsync.va, buf_trec.va,
        K, V, 0, H, chain[0], 0, 1, 1, 0, 2, 1024, 0,
    )
    kfd.dispatch(kern, ka_tp1, grid_x=128, block_x=128, lds_bytes=2048)

    got_toks = buf_toks.read_array(np.uint32, K)
    got_conf = buf_conf.read_array(np.float32, K)
    trec = buf_trec.read_array(np.uint32, 4)
    assert trec[0] == 0, f"Unexpected timeout: {trec}"

    # Independent NumPy reference
    prev = chain[0]
    ref_toks = []
    ref_conf = []
    w1_r = _bf16_to_f32(w1_bf16)
    w2_r = _bf16_to_f32(w2_bf16)
    hh_r = _bf16_to_f32(head_hidden)
    cw_r = _bf16_to_f32(conf_w)
    for s in range(K):
        me = w1_r[prev]
        lg = base_logits[s] + w2_r @ me
        tok = int(np.argmax(lg))
        ref_toks.append(tok)
        ci = np.concatenate([hh_r[s], me])
        ref_conf.append(float(sigmoid(np.array([float(ci @ cw_r) + float(conf_b[0])]))[0]))
        prev = tok

    assert list(got_toks) == ref_toks == chain[1:], f"got={list(got_toks)} ref={ref_toks}"
    assert np.allclose(got_conf, ref_conf, atol=2e-3), f"conf got={got_conf} ref={ref_conf}"

    # --- 2. 4-rank TP4 Lamport argmax + tie-break (rank 1 executing, peers 0, 2, 3 pre-populated) ---
    # Rank 1 owns vocab [128..255]. Pre-populate peers 0, 2, 3 in rank 1's inbox for all 7 steps:
    #   step 0: peer 0 has val=50.0 idx=10; peer 2 ties val=50.0 idx=300 -> global winner MUST be 10 (lowest idx!)
    #   step 1: rank 1 wins (we set base_logits[1, local=5] = 100.0 -> global idx 133!)
    #   steps 2..6: peer 3 wins with val=80.0 idx=400+step
    V_loc = 128
    vocab_base = 128  # my_rank = 1
    base_tp4 = np.zeros((K, V_loc), dtype=np.float32)
    base_tp4[1, 5] = 100.0
    w2_tp4 = _f32_to_bf16(np.zeros((V_loc, R), dtype=np.float32))
    buf_base_tp4 = kfd.alloc(base_tp4.nbytes)
    buf_w2_tp4 = kfd.alloc(w2_tp4.nbytes)
    buf_base_tp4.write_array(base_tp4)
    buf_w2_tp4.write_array(w2_tp4)

    inboxes = [kfd.alloc(3 * K * 4 * 16) for _ in range(4)]
    for ib in inboxes:
        ib.write_array(sent_arr)

    # Pre-populate rank 1's own inbox (inboxes[1]) slot 0 with peer ranks 0, 2, 3 for steps 0..K-1
    ib1 = sent_arr.copy().reshape(3, K, 4, 4)
    def _f32_bits(v: float) -> np.uint32:
        return np.array([v], dtype=np.float32).view(np.uint32)[0]
    expected_tp4 = []
    for s in range(K):
        if s == 0:
            ib1[0, s, 0] = [_f32_bits(50.0), 10, s + 1, 0]
            ib1[0, s, 2] = [_f32_bits(50.0), 300, s + 1, 0]  # tie with rank 0!
            ib1[0, s, 3] = [_f32_bits(40.0), 400, s + 1, 0]
            expected_tp4.append(10)
        elif s == 1:
            ib1[0, s, 0] = [_f32_bits(10.0), 11, s + 1, 0]
            ib1[0, s, 2] = [_f32_bits(10.0), 301, s + 1, 0]
            ib1[0, s, 3] = [_f32_bits(10.0), 401, s + 1, 0]
            expected_tp4.append(133)  # rank 1 wins!
        else:
            ib1[0, s, 0] = [_f32_bits(10.0), 10 + s, s + 1, 0]
            ib1[0, s, 2] = [_f32_bits(20.0), 300 + s, s + 1, 0]
            ib1[0, s, 3] = [_f32_bits(80.0), 400 + s, s + 1, 0]
            expected_tp4.append(400 + s)
    inboxes[1].write_array(ib1.reshape(-1))
    buf_trec.write_array(np.zeros(4, dtype=np.uint32))

    ka_tp4 = struct.pack(
        "<QQQQQQQQQQQQQQIIIIIIIIIIII",
        buf_toks.va, buf_conf.va, buf_base_tp4.va, buf_w1.va, buf_w2_tp4.va,
        buf_hh.va, buf_cw.va, buf_cb.va,
        inboxes[0].va, inboxes[1].va, inboxes[2].va, inboxes[3].va,
        buf_wgsync.va, buf_trec.va,
        K, V_loc, vocab_base, H, 0, 1, 4, 1, 0, 2, 256, 0,
    )
    kfd.dispatch(kern, ka_tp4, grid_x=128, block_x=128, lds_bytes=2048)

    assert list(buf_toks.read_array(np.uint32, K)) == expected_tp4
    assert buf_trec.read_array(np.uint32, 4)[0] == 0
    # Verify rank 1 pushed its step 1 winner (100.0, 133) into peer 0's inbox!
    ib0 = inboxes[0].read_array(np.uint32, sent_arr.size).reshape(3, K, 4, 4)
    assert ib0[0, 1, 1, 0] == _f32_bits(100.0) and ib0[0, 1, 1, 1] == 133

    # --- 3. Bounded poll timeout test: leave peer 3 missing at step 2 -> clean exit, NO HANG! ---
    ib1_to = ib1.copy()
    ib1_to[0, 2, 3] = [0x80000000, 0x80000000, 0x80000000, 0x80000000]  # missing peer 3 at step 2!
    inboxes[1].write_array(ib1_to.reshape(-1))
    buf_trec.write_array(np.zeros(4, dtype=np.uint32))

    ka_to = struct.pack(
        "<QQQQQQQQQQQQQQIIIIIIIIIIII",
        buf_toks.va, buf_conf.va, buf_base_tp4.va, buf_w1.va, buf_w2_tp4.va,
        buf_hh.va, buf_cw.va, buf_cb.va,
        inboxes[0].va, inboxes[1].va, inboxes[2].va, inboxes[3].va,
        buf_wgsync.va, buf_trec.va,
        K, V_loc, vocab_base, H, 0, 1, 4, 1, 0, 2, 32, 0,
    )
    kfd.dispatch(kern, ka_to, grid_x=128, block_x=128, lds_bytes=2048)
    trec_to = buf_trec.read_array(np.uint32, 4)
    assert list(trec_to) == [1, 1, 2, 2], f"Expected timeout [flag=1, rank=1, step=2, stage=2], got {list(trec_to)}"

    # --- 4. Multi-WG (n_wgs=2) persistent execution on TP1: must match 1-WG bit-exact! ---
    buf_wgsync.write_array(sent_arr)
    buf_trec.write_array(np.zeros(4, dtype=np.uint32))
    buf_toks.write_array(np.zeros(K, dtype=np.uint32))
    buf_conf.write_array(np.zeros(K, dtype=np.float32))
    ka_wg2 = struct.pack(
        "<QQQQQQQQQQQQQQIIIIIIIIIIII",
        buf_toks.va, buf_conf.va, buf_base.va, buf_w1.va, buf_w2.va,
        buf_hh.va, buf_cw.va, buf_cb.va,
        buf_inbox.va, 0, 0, 0,
        buf_wgsync.va, buf_trec.va,
        K, V, 0, H, chain[0], 0, 1, 2, 0, 2, 4096, 0,
    )
    kfd.dispatch(kern, ka_wg2, grid_x=2 * 128, block_x=128, lds_bytes=2048)
    assert list(buf_toks.read_array(np.uint32, K)) == ref_toks == chain[1:]
    assert np.allclose(buf_conf.read_array(np.float32, K), ref_conf, atol=2e-3)
    assert buf_trec.read_array(np.uint32, 4)[0] == 0


def test_greedy_speculation_and_128block_boundary_rollback_exact(kfd, kernels):
    """Condition 3 & 5: Greedy speculation + accept + reject ACROSS a 128-token block boundary,
    including target KV, index key history, block scores, and draft 4096-ring KV.
    Result MUST be 100% bit-exact equal to a non-speculative greedy run.
    """
    b17_score_p = B17_BUILD / "k_index_score_wmma.bin"
    if not b17_score_p.exists():
        pytest.skip("B17 k_index_score_wmma.bin not found")
    k_score = kfd.load_kernel(b17_score_p)
    k_rope = kernels["k_dspark_rope_ring"]

    rng = np.random.default_rng(202605)
    V = 64
    D = 128
    max_pos = 160
    cos_tab, sin_tab = _build_cos_sin(max_pos)
    k_norm_w = _f32_to_bf16(rng.normal(0.0, 0.1, size=(D,)).astype(np.float32))

    # Deterministic miniature target projection tables (embed -> Q, K, V, IQ, IK, lm_head)
    E = rng.normal(0.0, 0.4, size=(V, D)).astype(np.float32)
    Wk = rng.normal(0.0, 0.15, size=(D, D)).astype(np.float32)
    Wv = rng.normal(0.0, 0.15, size=(D, D)).astype(np.float32)
    Wq = rng.normal(0.0, 0.15, size=(D, D)).astype(np.float32)
    Wik = rng.normal(0.0, 0.15, size=(D, D)).astype(np.float32)
    Wiq = rng.normal(0.0, 0.15, size=(D, D)).astype(np.float32)
    Wlm = rng.normal(0.0, 0.2, size=(V, D)).astype(np.float32)

    def run_target_step_range(tokens: list[int], start_pos: int, kv_k, kv_v, ik_cache, score_hist):
        """Run exact causal target forward on tokens[0..M-1] at positions start_pos..start_pos+M-1.
        Writes kv_k, kv_v, ik_cache, and computes block scores using GPU k_index_score_wmma!
        Returns target greedy logits [M, V].
        """
        M = len(tokens)
        x = E[tokens]  # [M, D]
        q = x @ Wq.T
        k = x @ Wk.T
        v = x @ Wv.T
        iq = x @ Wiq.T
        ik = x @ Wik.T
        for r in range(M):
            p = start_pos + r
            kv_k[p] = _bf16_to_f32(_f32_to_bf16(k[r]))
            kv_v[p] = _bf16_to_f32(_f32_to_bf16(v[r]))
            ik_cache[p] = _bf16_to_f32(_f32_to_bf16(ik[r]))

        # Compute exact block scores via GPU k_index_score_wmma for any row with score_blocks > 0
        positions = np.arange(start_pos, start_pos + M, dtype=np.int64)
        max_sb = int(positions[-1] // BLOCK_SIZE)
        if max_sb > 0:
            iq_bf16 = _f32_to_bf16(iq)
            ik_bf16 = _f32_to_bf16(ik_cache[: max_sb * BLOCK_SIZE])
            meta = np.zeros((M, 4), dtype=np.uint32)
            for r, p in enumerate(positions):
                meta[r, 0] = int(p)
                meta[r, 2] = int(p // BLOCK_SIZE)
            buf_sc = kfd.alloc(M * max_sb * 4, zero=True)
            buf_iq = kfd.alloc(iq_bf16.nbytes)
            buf_ik = kfd.alloc(ik_bf16.nbytes)
            buf_mt = kfd.alloc(meta.nbytes)
            buf_iq.write_array(iq_bf16)
            buf_ik.write_array(ik_bf16)
            buf_mt.write_array(meta)
            ka = struct.pack(
                "<QQQQQIIIIII",
                buf_sc.va, buf_iq.va, buf_ik.va, buf_mt.va, 0,
                M, max_sb, D * 2, max_sb, 0, 0,
            )
            n_qtiles = (M + 63) // 64
            kfd.dispatch(k_score, ka, grid_x=max_sb * n_qtiles * 128, block_x=128, lds_bytes=4096)
            gpu_scores = buf_sc.read_array(np.float32, M * max_sb).reshape(M, max_sb)
            for r, p in enumerate(positions):
                sb = int(p // BLOCK_SIZE)
                if sb > 0:
                    score_hist[int(p), :sb] = gpu_scores[r, :sb]

        # Exact causal attention over [0..p]
        logits = np.zeros((M, V), dtype=np.float32)
        for r, p in enumerate(positions):
            sc = (q[r] @ kv_k[: int(p) + 1].T) / math.sqrt(D)
            pr = softmax(sc, axis=-1)
            out = pr @ kv_v[: int(p) + 1]
            # Mix with block score summary so stale scores would visibly corrupt logits!
            sb = int(p // BLOCK_SIZE)
            if sb > 0:
                out = out + 0.01 * float(np.sum(score_hist[int(p), :sb]))
            logits[r] = out @ Wlm.T
        return logits

    # Shared initial prompt of 124 tokens (4 tokens before the 128-token block boundary!)
    prompt = list(rng.integers(0, V, size=124))

    # --- Reference: non-speculative greedy decoding for 16 steps (pos 124..139) ---
    ref_k = np.zeros((max_pos, D), dtype=np.float32)
    ref_v = np.zeros((max_pos, D), dtype=np.float32)
    ref_ik = np.zeros((max_pos, D), dtype=np.float32)
    ref_sc = np.zeros((max_pos, 4), dtype=np.float32)
    lg = run_target_step_range(prompt, 0, ref_k, ref_v, ref_ik, ref_sc)
    ref_gen = [int(np.argmax(lg[-1]))]
    cur_pos = len(prompt)
    for _ in range(15):
        lg = run_target_step_range([ref_gen[-1]], cur_pos, ref_k, ref_v, ref_ik, ref_sc)
        ref_gen.append(int(np.argmax(lg[-1])))
        cur_pos += 1

    # --- Speculative run with forced reject ACROSS the 128-token block boundary + draft ring KV ---
    sp_k = np.zeros((max_pos, D), dtype=np.float32)
    sp_v = np.zeros((max_pos, D), dtype=np.float32)
    sp_ik = np.zeros((max_pos, D), dtype=np.float32)
    sp_sc = np.zeros((max_pos, 4), dtype=np.float32)
    lg = run_target_step_range(prompt, 0, sp_k, sp_v, sp_ik, sp_sc)
    sp_gen = [int(np.argmax(lg[-1]))]
    valid = len(prompt)  # 124

    # Track draft 4096-slot ring KV on GPU via k_dspark_rope_ring (only accepted rows enter!)
    buf_dk = kfd.alloc(4096 * D * 2, zero=True)
    buf_dv = kfd.alloc(4096 * D * 2, zero=True)
    buf_knw = kfd.alloc(k_norm_w.nbytes)
    buf_cos = kfd.alloc(cos_tab.nbytes)
    buf_sin = kfd.alloc(sin_tab.nbytes)
    buf_knw.write_array(k_norm_w)
    buf_cos.write_array(cos_tab)
    buf_sin.write_array(sin_tab)

    # Round 1 at valid=124: propose 7 draft tokens spanning 124..130 (crosses 128 boundary!):
    #   Match first 2 tokens (ref_gen[1], ref_gen[2]), deliberately mismatch token 2 (pos 127)
    #   and tokens 3..6 (pos 128..131 inside block 1!) -> forces reject at tau=2 and rollback from 131 -> 127!
    draft1 = [ref_gen[1], ref_gen[2], (ref_gen[3] + 1) % V, 0, 1, 2, 3]
    verify_in = [sp_gen[-1]] + draft1  # 8 rows at pos 124..131!
    t_logits = run_target_step_range(verify_in, valid, sp_k, sp_v, sp_ik, sp_sc)
    tau = 0
    emitted = []
    for i in range(7):
        t_tok = int(np.argmax(t_logits[i]))
        emitted.append(t_tok)
        if t_tok == draft1[i]:
            tau += 1
        else:
            break
    else:
        emitted.append(int(np.argmax(t_logits[7])))
    assert tau == 2 and len(emitted) == 3

    # O(1) rollback: rewind valid = valid + tau + 1 = 127 (discards rejected 127..131 including block 1!)
    # Explicitly poison rolled-back slots [127..131] to prove nothing reads stale KV / IK / scores!
    accepted_end = valid + tau + 1
    sp_k[accepted_end : valid + 8] = np.nan
    sp_v[accepted_end : valid + 8] = np.nan
    sp_ik[accepted_end : valid + 8] = np.nan
    sp_sc[accepted_end : valid + 8] = np.nan
    # Update draft ring KV ONLY for the tau+1 = 3 accepted rows [124, 125, 126]
    acc_pos = np.arange(valid, accepted_end, dtype=np.uint32)
    b_ki = kfd.alloc(3 * D * 2)
    b_vi = kfd.alloc(3 * D * 2)
    b_ap = kfd.alloc(acc_pos.nbytes)
    b_ki.write_array(_f32_to_bf16(sp_k[valid:accepted_end]))
    b_vi.write_array(_f32_to_bf16(sp_v[valid:accepted_end]))
    b_ap.write_array(acc_pos)
    ka_dr = struct.pack(
        "<QQQQQQQQQQQIIIIII",
        0, buf_dk.va, buf_dv.va, 0, b_ki.va, b_vi.va,
        0, buf_knw.va, buf_cos.va, buf_sin.va, b_ap.va,
        3, 1, 1, 4095, 0, 0,
    )
    kfd.dispatch(k_rope, ka_dr, grid_x=3 * 32, block_x=32, lds_bytes=0)

    sp_gen.extend(emitted)
    valid = accepted_end  # 127 (1 token before block 1 boundary!)

    # Round 2 at valid=127: propose 7 draft tokens crossing 128 boundary with 5 accepted (pos 127..132)
    draft2 = [ref_gen[4], ref_gen[5], ref_gen[6], ref_gen[7], ref_gen[8], (ref_gen[9] + 1) % V, 0]
    t_logits2 = run_target_step_range([sp_gen[-1]] + draft2, valid, sp_k, sp_v, sp_ik, sp_sc)
    tau2 = 0
    emitted2 = []
    for i in range(7):
        t_tok = int(np.argmax(t_logits2[i]))
        emitted2.append(t_tok)
        if t_tok == draft2[i]:
            tau2 += 1
        else:
            break
    else:
        emitted2.append(int(np.argmax(t_logits2[7])))
    assert tau2 == 5 and len(emitted2) == 6
    accepted_end2 = valid + tau2 + 1  # 133 (well past block 1!)
    sp_k[accepted_end2 : valid + 8] = np.nan
    sp_v[accepted_end2 : valid + 8] = np.nan
    sp_ik[accepted_end2 : valid + 8] = np.nan
    sp_sc[accepted_end2 : valid + 8] = np.nan
    sp_gen.extend(emitted2)
    valid = accepted_end2  # 133

    # Continue until 16 total generated tokens (pos 133..139)
    while len(sp_gen) < 16:
        lg = run_target_step_range([sp_gen[-1]], valid, sp_k, sp_v, sp_ik, sp_sc)
        sp_gen.append(int(np.argmax(lg[-1])))
        valid += 1

    # Assertions: 100% BIT-EXACT tokens, KV, index keys, AND valid block scores vs non-speculative!
    assert sp_gen == ref_gen, f"Speculative greedy {sp_gen} != non-speculative {ref_gen}"
    assert np.array_equal(sp_k[:valid], ref_k[:valid]), "Target K cache mismatch after rollback!"
    assert np.array_equal(sp_v[:valid], ref_v[:valid]), "Target V cache mismatch after rollback!"
    assert np.array_equal(sp_ik[:valid], ref_ik[:valid]), "Index key history mismatch after rollback!"
    for p in range(valid):
        sb = p // BLOCK_SIZE
        if sb > 0:
            assert np.array_equal(sp_sc[p, :sb], ref_sc[p, :sb]), f"Block score mismatch at pos {p}!"
    # Draft ring slot 127 (rejected in round 1) must still be untouched zero!
    dk_ring = buf_dk.read_array(np.uint16, 4096 * D).reshape(4096, D)
    assert np.all(dk_ring[127] == 0), "Rejected token leaked into draft ring KV!"
