"""Portable CPU ROCjitsu test suite for the five B17 large-chunk attention kernels:
  1. k_rope_kv_chunk.bin
  2. k_index_score_wmma.bin
  3. k_index_topk_chunk.bin
  4. k_gqa_chunk.bin
  5. k_gqa_merge_chunk.bin

Run inside Mirage with the in-process ROCjitsu emulator (CPU only, <= 2 threads):
  ROCR_VISIBLE_DEVICES="" HIP_VISIBLE_DEVICES="" CUDA_VISIBLE_DEVICES="" \
  mirage run --in-process --profile mi450x --wait-checking all --cpu-thread-budget 2 -- \
    python3 -m pytest -v -s arch/gfx1250/engines/minimax_m31/tests/test_b17_attn_rocjitsu.py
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
from prefill_causal_ref import (
    BLOCK_SIZE,
    SPARSE_MIN_BLOCKS,
    SPARSE_TOPK,
    compute_chunk_index_scores,
    prefill_attention_monolithic_fp64_ref,
    select_chunk_sparse_blocks,
)


def index_score_blocks_ref(iq_row_f32: np.ndarray, ik_cache_f32: np.ndarray, sb: int) -> np.ndarray:
    sc = compute_chunk_index_scores(
        iq_row_f32[None, :], ik_cache_f32, np.array([sb * BLOCK_SIZE], dtype=np.int64)
    )
    return sc[0, :sb]


def index_topk_ref(scores_1d: np.ndarray, sb: int) -> np.ndarray:
    blks = select_chunk_sparse_blocks(
        scores_1d[None, :], np.array([sb * BLOCK_SIZE], dtype=np.int64)
    )
    return blks[0]


def gqa_attention_unsplit_fp64(
    q_row_f32: np.ndarray,
    k_cache_f32: np.ndarray,
    v_cache_f32: np.ndarray,
    pos: int,
    sel_blocks: np.ndarray | None,
) -> np.ndarray:
    """Single-row unsplit FP64 GQA reference matching B16."""
    comp = pos // BLOCK_SIZE
    if sel_blocks is None:
        idx = np.arange(0, pos + 1, dtype=np.int64)
    else:
        parts = [
            np.arange(int(sel_blocks[i]) * BLOCK_SIZE, (int(sel_blocks[i]) + 1) * BLOCK_SIZE, dtype=np.int64)
            for i in range(SPARSE_TOPK)
        ]
        parts.append(np.arange(comp * BLOCK_SIZE, pos + 1, dtype=np.int64))
        idx = np.concatenate(parts)
    q64 = q_row_f32.astype(np.float64)
    k64 = k_cache_f32[idx].astype(np.float64)
    v64 = v_cache_f32[idx].astype(np.float64)
    logits = (q64 @ k64.T) * (1.0 / math.sqrt(HEAD_DIM))
    logits -= np.max(logits, axis=1, keepdims=True)
    probs = np.exp(logits)
    probs /= np.sum(probs, axis=1, keepdims=True)
    return (probs @ v64).astype(np.float32)

BUILD = Path(os.environ.get("MINIMAX_PREFILL_BUILD", str(_HERE.parent / "build" / "prefill_wip")))
REQUIRED_BINS = (
    "k_rope_kv_chunk.bin",
    "k_index_score_wmma.bin",
    "k_index_topk_chunk.bin",
    "k_gqa_chunk.bin",
    "k_gqa_merge_chunk.bin",
    "k_gqa_chunk_v2.bin",
    "k_gqa_merge_chunk_v2.bin",
)

HEAD_DIM = 128
ROTARY_DIM = 64
ROPE_THETA = 10_000_000.0
PARTIAL_STRIDE_B = 528


def _f32_to_bf16(x: np.ndarray) -> np.ndarray:
    u = np.asarray(x, dtype=np.float32).view(np.uint32)
    lsb = (u >> 16) & np.uint32(1)
    u = u + np.uint32(0x7FFF) + lsb
    return (u >> 16).astype(np.uint16)


def _bf16_to_f32(x: np.ndarray) -> np.ndarray:
    return (np.asarray(x, dtype=np.uint16).astype(np.uint32) << 16).view(np.float32)


def _rand_bf16(rng: np.random.Generator, shape, scale: float = 0.5) -> np.ndarray:
    return _f32_to_bf16(rng.standard_normal(shape).astype(np.float32) * scale)


def _spx_n_splits(pos: int) -> int:
    if pos < 2048:
        return (pos >> 5) + 1
    return 61 + ((pos >> 5) & 3)


def _make_row_meta(positions: list[int], seq_slots: list[int] | None = None) -> np.ndarray:
    M = len(positions)
    if seq_slots is None:
        seq_slots = [0] * M
    arr = np.zeros((M, 4), dtype=np.uint32)
    for i, (p, s) in enumerate(zip(positions, seq_slots)):
        arr[i, 0] = p
        arr[i, 1] = s
        arr[i, 2] = p >> 7
        arr[i, 3] = _spx_n_splits(p)
    return arr


def _rope_inv_freq() -> np.ndarray:
    i = np.arange(32, dtype=np.float64)
    return (ROPE_THETA ** (-2.0 * i / ROTARY_DIM)).astype(np.float32)


def _gemma_rope_ref(x_bf16: np.ndarray, norm_w_bf16: np.ndarray, pos: int, inv_freq: np.ndarray) -> np.ndarray:
    """Independent FP64/FP32 reference for GemmaRMSNorm (eps=1e-6) + partial NeoX RoPE (dims 0..63)."""
    x = _bf16_to_f32(x_bf16).astype(np.float64)
    w = 1.0 + _bf16_to_f32(norm_w_bf16).astype(np.float64)
    inv_rms = 1.0 / math.sqrt(float(np.mean(x * x)) + 1e-6)
    y = x * inv_rms * w
    out = y.copy()
    ang = float(pos) * inv_freq.astype(np.float64)
    c = np.cos(ang)
    s = np.sin(ang)
    out[:32] = y[:32] * c - y[32:64] * s
    out[32:64] = y[:32] * s + y[32:64] * c
    return out.astype(np.float32)


def _rel_l2(a: np.ndarray, b: np.ndarray) -> float:
    a64 = np.asarray(a, dtype=np.float64)
    b64 = np.asarray(b, dtype=np.float64)
    denom = float(np.linalg.norm(b64))
    if denom == 0.0:
        return float(np.linalg.norm(a64 - b64))
    return float(np.linalg.norm(a64 - b64) / denom)


def _check_env():
    if "librocjitsu" not in os.environ.get("LD_PRELOAD", ""):
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")
    missing = [name for name in REQUIRED_BINS if not (BUILD / name).exists()]
    if missing:
        pytest.skip(f"Missing built binaries: {', '.join(missing)}")


@pytest.fixture(scope="module")
def kfd():
    _check_env()
    with RocjitsuKFD(expected_arch="gfx1250") as ctx:
        yield ctx


@pytest.fixture(scope="module")
def kernels(kfd):
    return {name[:-4]: kfd.load_kernel(BUILD / name) for name in REQUIRED_BINS}


def _pack_rope_ka(
    q_io, k_in, v_in, kv_k, kv_v, q_norm, k_norm, meta, bt, inv_freq,
    M, n_q, n_kv, q_stride, kv_stride, bt_stride,
) -> bytes:
    return struct.pack(
        "<10Q6I",
        q_io, k_in, v_in, kv_k, kv_v, q_norm, k_norm, meta, bt, inv_freq,
        M, n_q, n_kv, q_stride, kv_stride, bt_stride,
    )


def _pack_score_ka(iq, ik_cache, scores, meta, bt, M, iq_stride, score_stride_b, max_blocks, bt_stride) -> bytes:
    return struct.pack(
        "<5Q6I",
        iq, ik_cache, scores, meta, bt,
        M, iq_stride, score_stride_b, max_blocks, bt_stride, 0,
    )


def _pack_topk_ka(blocks, scores, meta, M, score_stride_b) -> bytes:
    return struct.pack("<3Q2I", blocks, scores, meta, M, score_stride_b)


def _pack_gqa_ka(
    out, q, kv_k, kv_v, partials, blocks, meta, bt, err_flag,
    M, n_q, n_kv, grid_splits, q_stride, bt_stride,
) -> bytes:
    return struct.pack(
        "<9Q6I",
        out, q, kv_k, kv_v, partials, blocks, meta, bt, err_flag,
        M, n_q, n_kv, grid_splits, q_stride, bt_stride,
    )


# ----------------------------------------------------------------------------
# 1. k_rope_kv_chunk: attention + indexer, unaligned pos, 1M pos + paged, M invariance
# ----------------------------------------------------------------------------
def test_rope_kv_chunk_attn_indexer_and_1m_paged(kfd, kernels):
    rng = np.random.default_rng(1701)
    M, n_q, n_kv = 17, 16, 1
    q_stride = n_q * HEAD_DIM * 2  # 4096 B
    kv_stride = n_kv * HEAD_DIM * 2  # 256 B
    positions = [2043 + i for i in range(M)]  # straddles 2048!
    meta = _make_row_meta(positions)

    q_orig = _rand_bf16(rng, (M, n_q, HEAD_DIM))
    k_in = _rand_bf16(rng, (M, n_kv, HEAD_DIM))
    v_in = _rand_bf16(rng, (M, n_kv, HEAD_DIM))
    q_norm = _rand_bf16(rng, (HEAD_DIM,), scale=0.2)
    k_norm = _rand_bf16(rng, (HEAD_DIM,), scale=0.2)
    inv_freq = _rope_inv_freq()

    max_seq = 2176
    q_buf = kfd.alloc(q_orig.nbytes)
    k_buf = kfd.alloc(k_in.nbytes)
    v_buf = kfd.alloc(v_in.nbytes)
    kv_k = kfd.alloc(max_seq * n_kv * HEAD_DIM * 2)
    kv_v = kfd.alloc(max_seq * n_kv * HEAD_DIM * 2)
    qn_buf = kfd.alloc(q_norm.nbytes)
    kn_buf = kfd.alloc(k_norm.nbytes)
    meta_buf = kfd.alloc(meta.nbytes)
    if_buf = kfd.alloc(inv_freq.nbytes)

    q_buf.write_array(q_orig)
    k_buf.write_array(k_in)
    v_buf.write_array(v_in)
    kv_k.write_array(np.zeros((max_seq, n_kv, HEAD_DIM), dtype=np.uint16))
    kv_v.write_array(np.zeros((max_seq, n_kv, HEAD_DIM), dtype=np.uint16))
    qn_buf.write_array(q_norm)
    kn_buf.write_array(k_norm)
    meta_buf.write_array(meta)
    if_buf.write_array(inv_freq)

    waves = n_q + 2 * n_kv
    kfd.dispatch(
        kernels["k_rope_kv_chunk"],
        _pack_rope_ka(
            q_buf.va, k_buf.va, v_buf.va, kv_k.va, kv_v.va,
            qn_buf.va, kn_buf.va, meta_buf.va, 0, if_buf.va,
            M, n_q, n_kv, q_stride, kv_stride, 0,
        ),
        grid_x=M * waves * 32,
        block_x=32,
    )

    got_q = q_buf.read_array(np.uint16, q_orig.shape)
    got_k = kv_k.read_array(np.uint16, (max_seq, n_kv, HEAD_DIM))
    got_v = kv_v.read_array(np.uint16, (max_seq, n_kv, HEAD_DIM))

    # V must be 100% bit-identical at every written position
    for r, pos in enumerate(positions):
        np.testing.assert_array_equal(got_v[pos], v_in[r])
        ref_k = _gemma_rope_ref(k_in[r, 0], k_norm, pos, inv_freq)
        assert _rel_l2(_bf16_to_f32(got_k[pos, 0]), ref_k) < 4e-3
        for h in (0, 7, 15):
            ref_q = _gemma_rope_ref(q_orig[r, h], q_norm, pos, inv_freq)
            assert _rel_l2(_bf16_to_f32(got_q[r, h]), ref_q) < 4e-3

    # Chunk-size invariance: run single row r=5 (pos=2048) with M=1 -> must be bit-exact!
    q1_buf = kfd.alloc(q_stride)
    k1_buf = kfd.alloc(kv_stride)
    v1_buf = kfd.alloc(kv_stride)
    m1_buf = kfd.alloc(16)
    kv_k1 = kfd.alloc(max_seq * HEAD_DIM * 2)
    kv_v1 = kfd.alloc(max_seq * HEAD_DIM * 2)
    q1_buf.write_array(q_orig[5:6])
    k1_buf.write_array(k_in[5:6])
    v1_buf.write_array(v_in[5:6])
    m1_buf.write_array(meta[5:6])
    kfd.dispatch(
        kernels["k_rope_kv_chunk"],
        _pack_rope_ka(
            q1_buf.va, k1_buf.va, v1_buf.va, kv_k1.va, kv_v1.va,
            qn_buf.va, kn_buf.va, m1_buf.va, 0, if_buf.va,
            1, n_q, n_kv, q_stride, kv_stride, 0,
        ),
        grid_x=waves * 32,
        block_x=32,
    )
    np.testing.assert_array_equal(q1_buf.read_array(np.uint16, (1, n_q, HEAD_DIM))[0], got_q[5])
    np.testing.assert_array_equal(kv_k1.read_array(np.uint16, (max_seq, 1, HEAD_DIM))[2048], got_k[2048])
    np.testing.assert_array_equal(kv_v1.read_array(np.uint16, (max_seq, 1, HEAD_DIM))[2048], got_v[2048])

    # Indexer mode (v_in=0, n_q=1, n_kv=1) at 1M position (pos=1_048_570) via paged block_table!
    pos_1m = 1_048_570
    log_blk = pos_1m >> 7  # 8191
    phys_blk = 3
    bt_stride = 8192
    bt = np.zeros((2, bt_stride), dtype=np.uint32)
    bt[1, log_blk] = phys_blk  # seq_slot=1, logical block 8191 -> physical block 3
    meta_1m = _make_row_meta([pos_1m], [1])
    iq_1m = _rand_bf16(rng, (1, 1, HEAD_DIM))
    ik_1m = _rand_bf16(rng, (1, 1, HEAD_DIM))

    iq_b = kfd.alloc(256)
    ik_b = kfd.alloc(256)
    ic_b = kfd.alloc(4 * BLOCK_SIZE * HEAD_DIM * 2)  # 4 physical blocks
    bt_b = kfd.alloc(bt.nbytes)
    m1m_b = kfd.alloc(16)
    iq_b.write_array(iq_1m)
    ik_b.write_array(ik_1m)
    ic_b.write_array(np.zeros((4 * BLOCK_SIZE, HEAD_DIM), dtype=np.uint16))
    bt_b.write_array(bt)
    m1m_b.write_array(meta_1m)

    kfd.dispatch(
        kernels["k_rope_kv_chunk"],
        _pack_rope_ka(
            iq_b.va, ik_b.va, 0, ic_b.va, 0,
            qn_buf.va, kn_buf.va, m1m_b.va, bt_b.va, if_buf.va,
            1, 1, 1, 256, 256, bt_stride,
        ),
        grid_x=2 * 32,
        block_x=32,
    )
    got_iq = iq_b.read_array(np.uint16, (HEAD_DIM,))
    got_ic = ic_b.read_array(np.uint16, (4 * BLOCK_SIZE, HEAD_DIM))
    phys_pos = (phys_blk << 7) | (pos_1m & 127)
    ref_iq = _gemma_rope_ref(iq_1m[0, 0], q_norm, pos_1m, inv_freq)
    ref_ik = _gemma_rope_ref(ik_1m[0, 0], k_norm, pos_1m, inv_freq)
    assert _rel_l2(_bf16_to_f32(got_iq), ref_iq) < 5e-3
    assert _rel_l2(_bf16_to_f32(got_ic[phys_pos]), ref_ik) < 5e-3


# ----------------------------------------------------------------------------
# 2. k_index_score_wmma: accuracy, ULP & changed Top-15 count, partial tails, 2048 transition, paged
# ----------------------------------------------------------------------------
def test_index_score_wmma_accuracy_transition_and_invariance(kfd, kernels):
    rng = np.random.default_rng(1702)
    # Straddles 2048 AND crosses 2 Q-tiles (64+64+9 = 137 rows)
    M = 137
    pos0 = 2030  # rows 0..17 have pos 2030..2047 (sb=15, dense); rows 18..136 have pos 2048..2166 (sb=16)
    # Also add a higher-block case below with 22 completed blocks!
    positions = [pos0 + i for i in range(M)]
    meta = _make_row_meta(positions)
    max_blocks = 18  # > 16 to test blk >= score_blocks guard too!
    iq_stride = 256
    score_stride_b = max_blocks * 4

    iq_bf16 = _rand_bf16(rng, (M, HEAD_DIM), scale=0.4)
    ik_bf16 = _rand_bf16(rng, (max_blocks * BLOCK_SIZE, HEAD_DIM), scale=0.4)
    sentinel = np.full((M, max_blocks), -999.0, dtype=np.float32)

    iq_buf = kfd.alloc(iq_bf16.nbytes)
    ik_buf = kfd.alloc(ik_bf16.nbytes)
    sc_buf = kfd.alloc(sentinel.nbytes)
    m_buf = kfd.alloc(meta.nbytes)
    iq_buf.write_array(iq_bf16)
    ik_buf.write_array(ik_bf16)
    sc_buf.write_array(sentinel)
    m_buf.write_array(meta)

    n_qtiles = (M + 63) // 64
    kfd.dispatch(
        kernels["k_index_score_wmma"],
        _pack_score_ka(iq_buf.va, ik_buf.va, sc_buf.va, m_buf.va, 0, M, iq_stride, score_stride_b, max_blocks, 0),
        grid_x=n_qtiles * max_blocks * 128,
        block_x=128,
        lds_bytes=4096,
    )
    got = sc_buf.read_array(np.float32, (M, max_blocks))

    # Reference from B16 (FP64)
    iq_f32 = _bf16_to_f32(iq_bf16)
    ik_f32 = _bf16_to_f32(ik_bf16)
    max_abs = 0.0
    max_ulp = 0
    for r, pos in enumerate(positions):
        sb = pos >> 7
        if sb < SPARSE_MIN_BLOCKS:
            assert (got[r] == -999.0).all(), f"Dense row {r} (pos={pos}) was overwritten!"
        else:
            ref_s = index_score_blocks_ref(iq_f32[r], ik_f32, sb)
            diff = np.abs(got[r, :sb] - ref_s)
            max_abs = max(max_abs, float(diff.max()))
            u_got = got[r, :sb].view(np.int32)
            u_ref = ref_s.view(np.int32)
            max_ulp = max(max_ulp, int(np.max(np.abs(u_got - u_ref))))
            assert (got[r, sb:] == -999.0).all(), f"Out-of-range blocks for row {r} were overwritten!"

    print(f"\n[B17 WMMA index score, M={M}, transition@2048] max_abs={max_abs:.3e}, max_f32_ulp={max_ulp}")
    assert max_abs < 1e-5

    # Now measure score diffs AND changed Top-15 block selections on 24 completed blocks (pos0=3072, M=65)
    M2 = 65
    sb2 = 24
    pos2 = [sb2 * BLOCK_SIZE + i for i in range(M2)]
    meta2 = _make_row_meta(pos2)
    iq2 = _rand_bf16(rng, (M2, HEAD_DIM), scale=0.4)
    ik2 = _rand_bf16(rng, (sb2 * BLOCK_SIZE, HEAD_DIM), scale=0.4)

    iq2_b = kfd.alloc(iq2.nbytes)
    ik2_b = kfd.alloc(ik2.nbytes)
    sc2_b = kfd.alloc(M2 * sb2 * 4)
    m2_b = kfd.alloc(meta2.nbytes)
    iq2_b.write_array(iq2)
    ik2_b.write_array(ik2)
    sc2_b.write_array(np.full((M2, sb2), -999.0, dtype=np.float32))
    m2_b.write_array(meta2)

    kfd.dispatch(
        kernels["k_index_score_wmma"],
        _pack_score_ka(iq2_b.va, ik2_b.va, sc2_b.va, m2_b.va, 0, M2, 256, sb2 * 4, sb2, 0),
        grid_x=((M2 + 63) // 64) * sb2 * 128,
        block_x=128,
        lds_bytes=4096,
    )
    got2 = sc2_b.read_array(np.float32, (M2, sb2))
    iq2_f32 = _bf16_to_f32(iq2)
    ik2_f32 = _bf16_to_f32(ik2)
    max_abs2 = 0.0
    max_rel2 = 0.0
    changed_sets = 0
    for r in range(M2):
        ref_s = index_score_blocks_ref(iq2_f32[r], ik2_f32, sb2)
        max_abs2 = max(max_abs2, float(np.max(np.abs(got2[r] - ref_s))))
        max_rel2 = max(max_rel2, _rel_l2(got2[r], ref_s))
        if not np.array_equal(index_topk_ref(got2[r], sb2), index_topk_ref(ref_s, sb2)):
            changed_sets += 1
    print(f"[B17 WMMA index score, M={M2}, sb={sb2}] max_abs={max_abs2:.3e}, max_rel_L2={max_rel2:.3e}, changed_top15_rows={changed_sets}/{M2}")
    assert max_abs2 < 1e-5
    assert changed_sets == 0

    # Bit-exact chunk-size invariance: M=1 and M=8 slices of iq2 must match M=65 bit-for-bit!
    for sub_m, start in ((1, 64), (8, 57), (1, 0)):
        sub_iq_b = kfd.alloc(sub_m * 256)
        sub_sc_b = kfd.alloc(sub_m * sb2 * 4)
        sub_m_b = kfd.alloc(sub_m * 16)
        sub_iq_b.write_array(iq2[start : start + sub_m])
        sub_m_b.write_array(meta2[start : start + sub_m])
        kfd.dispatch(
            kernels["k_index_score_wmma"],
            _pack_score_ka(sub_iq_b.va, ik2_b.va, sub_sc_b.va, sub_m_b.va, 0, sub_m, 256, sb2 * 4, sb2, 0),
            grid_x=((sub_m + 63) // 64) * sb2 * 128,
            block_x=128,
            lds_bytes=4096,
        )
        got_sub = sub_sc_b.read_array(np.float32, (sub_m, sb2))
        np.testing.assert_array_equal(got_sub, got2[start : start + sub_m])


# ----------------------------------------------------------------------------
# 3. k_index_topk_chunk: mixed score_blocks, small score_stride, tie-breaking across 256-stride
# ----------------------------------------------------------------------------
def test_index_topk_chunk_random_and_ties(kfd, kernels):
    rng = np.random.default_rng(1703)
    # Mix dense (<16), boundary (16), medium (35), and >256 (300, spanning 2 load chunks!)
    sbs = [0, 15, 16, 17, 35, 300, 300]
    M = len(sbs)
    max_sb = max(sbs)
    score_stride_b = max_sb * 4
    positions = [sb * BLOCK_SIZE + 5 for sb in sbs]
    meta = _make_row_meta(positions)

    scores = rng.standard_normal((M, max_sb)).astype(np.float32)
    # Row 6: deliberate cross-chunk ties (blocks 1, 17, 256, 257, 299 all tied at +10.0; 2, 258 at +5.0)
    scores[6, :] = -1.0
    for b in (299, 257, 256, 17, 1):
        scores[6, b] = 10.0
    for b in (258, 2, 100, 200, 50, 290, 10, 20, 30, 40, 60, 70, 80):
        scores[6, b] = 5.0

    sentinel_blk = np.full((M, 16), 0xDEADBEEF, dtype=np.uint32)
    b_buf = kfd.alloc(sentinel_blk.nbytes)
    s_buf = kfd.alloc(scores.nbytes)
    m_buf = kfd.alloc(meta.nbytes)
    b_buf.write_array(sentinel_blk)
    s_buf.write_array(scores)
    m_buf.write_array(meta)

    kfd.dispatch(
        kernels["k_index_topk_chunk"],
        _pack_topk_ka(b_buf.va, s_buf.va, m_buf.va, M, score_stride_b),
        grid_x=M * 256,
        block_x=256,
        lds_bytes=64,
    )
    got = b_buf.read_array(np.uint32, (M, 16))

    for r, sb in enumerate(sbs):
        if sb < SPARSE_MIN_BLOCKS:
            assert (got[r] == 0xDEADBEEF).all(), f"Dense row {r} topk output was modified!"
        else:
            ref = index_topk_ref(scores[r, :sb], sb).astype(np.uint32)
            np.testing.assert_array_equal(got[r], ref)


# ----------------------------------------------------------------------------
# 4. Full 5-kernel end-to-end pipeline: dense+ns=1, 2048 transition, paged, error flag, chunk invariance
# ----------------------------------------------------------------------------
def _run_full_pipeline_5_kernels(
    kfd, kernels, q_orig, k_in, v_in, iq_in, ik_in,
    kv_k_init, kv_v_init, ik_cache_init,
    q_norm, k_norm, iq_norm, ik_norm, inv_freq,
    positions, seq_slots=None, block_table=None, bt_stride=0,
    q_stride=None, kv_stride=None,
):
    M, n_q, _ = q_orig.shape
    n_kv = k_in.shape[1]
    if q_stride is None:
        q_stride = n_q * HEAD_DIM * 2
    if kv_stride is None:
        kv_stride = n_kv * HEAD_DIM * 2
    meta = _make_row_meta(positions, seq_slots)
    max_sb = int(meta[:, 2].max())
    max_blocks = max(1, max_sb)
    grid_splits = int(meta[:, 3].max())
    score_stride_b = max_blocks * 4

    q_buf = kfd.alloc(M * q_stride)
    out_buf = kfd.alloc(M * q_stride)
    k_buf = kfd.alloc(M * kv_stride)
    v_buf = kfd.alloc(M * kv_stride)
    iq_buf = kfd.alloc(M * 256)
    ik_buf = kfd.alloc(M * 256)
    kv_k = kfd.alloc(kv_k_init.nbytes)
    kv_v = kfd.alloc(kv_v_init.nbytes)
    ic_buf = kfd.alloc(ik_cache_init.nbytes)
    qn_b = kfd.alloc(q_norm.nbytes)
    kn_b = kfd.alloc(k_norm.nbytes)
    iqn_b = kfd.alloc(iq_norm.nbytes)
    ikn_b = kfd.alloc(ik_norm.nbytes)
    if_b = kfd.alloc(inv_freq.nbytes)
    m_b = kfd.alloc(meta.nbytes)
    sc_b = kfd.alloc(M * score_stride_b)
    blk_b = kfd.alloc(M * 64)
    part_b = kfd.alloc(max(1, M * grid_splits * n_q * PARTIAL_STRIDE_B))
    err_b = kfd.alloc(4)

    bt_va = 0
    if block_table is not None:
        bt_b = kfd.alloc(block_table.nbytes)
        bt_b.write_array(block_table)
        bt_va = bt_b.va

    # Write packed or strided rows
    q_raw = np.zeros((M, q_stride // 2), dtype=np.uint16)
    q_raw[:, : n_q * HEAD_DIM] = q_orig.reshape(M, -1)
    k_raw = np.zeros((M, kv_stride // 2), dtype=np.uint16)
    k_raw[:, : n_kv * HEAD_DIM] = k_in.reshape(M, -1)
    v_raw = np.zeros((M, kv_stride // 2), dtype=np.uint16)
    v_raw[:, : n_kv * HEAD_DIM] = v_in.reshape(M, -1)

    q_buf.write_array(q_raw)
    out_buf.write_array(np.zeros_like(q_raw))
    k_buf.write_array(k_raw)
    v_buf.write_array(v_raw)
    iq_buf.write_array(iq_in)
    ik_buf.write_array(ik_in)
    kv_k.write_array(kv_k_init)
    kv_v.write_array(kv_v_init)
    ic_buf.write_array(ik_cache_init)
    qn_b.write_array(q_norm)
    kn_b.write_array(k_norm)
    iqn_b.write_array(iq_norm)
    ikn_b.write_array(ik_norm)
    if_b.write_array(inv_freq)
    m_b.write_array(meta)
    sc_b.write_array(np.full((M, max_blocks), -999.0, dtype=np.float32))
    blk_b.write_array(np.full((M, 16), 0xBAD0BEEF, dtype=np.uint32))
    err_b.write_array(np.zeros(1, dtype=np.uint32))

    # 1a. RoPE + KV store (attention)
    kfd.dispatch(
        kernels["k_rope_kv_chunk"],
        _pack_rope_ka(
            q_buf.va, k_buf.va, v_buf.va, kv_k.va, kv_v.va,
            qn_b.va, kn_b.va, m_b.va, bt_va, if_b.va,
            M, n_q, n_kv, q_stride, kv_stride, bt_stride,
        ),
        grid_x=M * (n_q + 2 * n_kv) * 32,
        block_x=32,
    )
    # 1b. RoPE + Index K store (indexer, v_in=0)
    kfd.dispatch(
        kernels["k_rope_kv_chunk"],
        _pack_rope_ka(
            iq_buf.va, ik_buf.va, 0, ic_buf.va, 0,
            iqn_b.va, ikn_b.va, m_b.va, bt_va, if_b.va,
            M, 1, 1, 256, 256, bt_stride,
        ),
        grid_x=M * 2 * 32,
        block_x=32,
    )
    # 2. WMMA index score
    n_qtiles = (M + 63) // 64
    kfd.dispatch(
        kernels["k_index_score_wmma"],
        _pack_score_ka(iq_buf.va, ic_buf.va, sc_b.va, m_b.va, bt_va, M, 256, score_stride_b, max_blocks, bt_stride),
        grid_x=n_qtiles * max_blocks * 128,
        block_x=128,
        lds_bytes=4096,
    )
    # 3. Index top-k
    kfd.dispatch(
        kernels["k_index_topk_chunk"],
        _pack_topk_ka(blk_b.va, sc_b.va, m_b.va, M, score_stride_b),
        grid_x=M * 256,
        block_x=256,
        lds_bytes=64,
    )
    # 4. GQA chunk
    gqa_ka = _pack_gqa_ka(
        out_buf.va, q_buf.va, kv_k.va, kv_v.va, part_b.va, blk_b.va, m_b.va, bt_va, err_b.va,
        M, n_q, n_kv, grid_splits, q_stride, bt_stride,
    )
    kfd.dispatch(kernels["k_gqa_chunk"], gqa_ka, grid_x=M * grid_splits * n_q * 32, block_x=32)
    # 5. GQA merge chunk
    kfd.dispatch(kernels["k_gqa_merge_chunk"], gqa_ka, grid_x=M * n_q * 32, block_x=32)

    out_raw = out_buf.read_array(np.uint16, (M, q_stride // 2))
    out = out_raw[:, : n_q * HEAD_DIM].reshape(M, n_q, HEAD_DIM)
    q_after = q_buf.read_array(np.uint16, (M, q_stride // 2))[:, : n_q * HEAD_DIM].reshape(M, n_q, HEAD_DIM)
    kv_k_after = kv_k.read_array(np.uint16, kv_k_init.shape)
    kv_v_after = kv_v.read_array(np.uint16, kv_v_init.shape)
    ic_after = ic_buf.read_array(np.uint16, ik_cache_init.shape)
    blocks_after = blk_b.read_array(np.uint32, (M, 16))
    err_val = int(err_b.read_array(np.uint32, (1,))[0])
    return out, q_after, kv_k_after, kv_v_after, ic_after, blocks_after, err_val


def test_end_to_end_dense_mixed_splits_and_2048_transition_and_paged(kfd, kernels):
    rng = np.random.default_rng(1704)
    n_q, n_kv = 16, 1
    q_norm = _rand_bf16(rng, (HEAD_DIM,), scale=0.2)
    k_norm = _rand_bf16(rng, (HEAD_DIM,), scale=0.2)
    iq_norm = _rand_bf16(rng, (HEAD_DIM,), scale=0.2)
    ik_norm = _rand_bf16(rng, (HEAD_DIM,), scale=0.2)
    inv_freq = _rope_inv_freq()

    # Case A: pos0=0, M=36 -> rows 0..31 have n_splits=1, rows 32..35 have n_splits=2 (shared grid_splits=2)
    M_a = 36
    pos_a = list(range(M_a))
    meta_a_chk = _make_row_meta(pos_a)
    assert meta_a_chk[31, 3] == 1 and meta_a_chk[32, 3] == 2
    q_a = _rand_bf16(rng, (M_a, n_q, HEAD_DIM), scale=0.4)
    k_a = _rand_bf16(rng, (M_a, n_kv, HEAD_DIM), scale=0.4)
    v_a = _rand_bf16(rng, (M_a, n_kv, HEAD_DIM), scale=0.4)
    iq_a = _rand_bf16(rng, (M_a, HEAD_DIM), scale=0.4)
    ik_a = _rand_bf16(rng, (M_a, HEAD_DIM), scale=0.4)
    kv_k0 = np.zeros((128, n_kv, HEAD_DIM), dtype=np.uint16)
    kv_v0 = np.zeros((128, n_kv, HEAD_DIM), dtype=np.uint16)
    ic0 = np.zeros((128, HEAD_DIM), dtype=np.uint16)

    out_a, q_rot_a, kk_a, kv_a, _, _, err_a = _run_full_pipeline_5_kernels(
        kfd, kernels, q_a, k_a, v_a, iq_a, ik_a, kv_k0, kv_v0, ic0,
        q_norm, k_norm, iq_norm, ik_norm, inv_freq, pos_a,
    )
    assert err_a == 0
    for r in (0, 1, 30, 31, 32, 35):
        ref = gqa_attention_unsplit_fp64(
            _bf16_to_f32(q_rot_a[r]), _bf16_to_f32(kk_a[:, 0, :]), _bf16_to_f32(kv_a[:, 0, :]),
            pos_a[r], None,
        )
        assert _rel_l2(_bf16_to_f32(out_a[r]), ref) < 4e-3

    # Case B: Unaligned start straddling 2048 transition (pos0=2043, M=13 -> pos 2043..2055)
    # Rows 0..4 dense (pos=2043..2047, sb=15, ns=64); rows 5..12 sparse (pos=2048..2055, sb=16, ns=61)
    pos0 = 2043
    M_b = 13
    pos_b = [pos0 + i for i in range(M_b)]
    n_blks = 17  # 2176 tokens
    kv_k_hist = _rand_bf16(rng, (n_blks * BLOCK_SIZE, n_kv, HEAD_DIM), scale=0.35)
    kv_v_hist = _rand_bf16(rng, (n_blks * BLOCK_SIZE, n_kv, HEAD_DIM), scale=0.35)
    ic_hist = _rand_bf16(rng, (n_blks * BLOCK_SIZE, HEAD_DIM), scale=0.35)
    q_b = _rand_bf16(rng, (M_b, n_q, HEAD_DIM), scale=0.35)
    k_b = _rand_bf16(rng, (M_b, n_kv, HEAD_DIM), scale=0.35)
    v_b = _rand_bf16(rng, (M_b, n_kv, HEAD_DIM), scale=0.35)
    iq_b = _rand_bf16(rng, (M_b, HEAD_DIM), scale=0.35)
    ik_b = _rand_bf16(rng, (M_b, HEAD_DIM), scale=0.35)

    out_b, q_rot_b, kk_b, kv_b, ic_b, blks_b, err_b = _run_full_pipeline_5_kernels(
        kfd, kernels, q_b, k_b, v_b, iq_b, ik_b, kv_k_hist, kv_v_hist, ic_hist,
        q_norm, k_norm, iq_norm, ik_norm, inv_freq, pos_b,
    )
    assert err_b == 0
    for r, pos in enumerate(pos_b):
        sb = pos >> 7
        sel = blks_b[r].astype(np.int32) if sb >= SPARSE_MIN_BLOCKS else None
        if sel is not None:
            assert sel[15] == sb
            assert (sel[:15] < sb).all()
            assert len(set(sel.tolist())) == 16
        ref = gqa_attention_unsplit_fp64(
            _bf16_to_f32(q_rot_b[r]), _bf16_to_f32(kk_b[:, 0, :]), _bf16_to_f32(kv_b[:, 0, :]),
            pos, sel,
        )
        assert _rel_l2(_bf16_to_f32(out_b[r]), ref) < 4e-3

    # Case C: Optional paged block_table != 0 -> MUST be 100% BIT-EXACT vs contiguous Case B!
    perm = rng.permutation(n_blks).astype(np.uint32)
    bt_stride = 32
    bt = np.zeros((3, bt_stride), dtype=np.uint32)
    bt[2, :n_blks] = perm
    kk_paged = np.zeros_like(kv_k_hist)
    kv_paged = np.zeros_like(kv_v_hist)
    ic_paged = np.zeros_like(ic_hist)
    for lb in range(n_blks):
        pb = int(perm[lb])
        kk_paged[pb * BLOCK_SIZE : (pb + 1) * BLOCK_SIZE] = kv_k_hist[lb * BLOCK_SIZE : (lb + 1) * BLOCK_SIZE]
        kv_paged[pb * BLOCK_SIZE : (pb + 1) * BLOCK_SIZE] = kv_v_hist[lb * BLOCK_SIZE : (lb + 1) * BLOCK_SIZE]
        ic_paged[pb * BLOCK_SIZE : (pb + 1) * BLOCK_SIZE] = ic_hist[lb * BLOCK_SIZE : (lb + 1) * BLOCK_SIZE]

    out_p, _, _, _, _, blks_p, err_p = _run_full_pipeline_5_kernels(
        kfd, kernels, q_b, k_b, v_b, iq_b, ik_b, kk_paged, kv_paged, ic_paged,
        q_norm, k_norm, iq_norm, ik_norm, inv_freq, pos_b,
        seq_slots=[2] * M_b, block_table=bt, bt_stride=bt_stride,
        q_stride=12288, kv_stride=12288,  # also verify non-compact MM_ROW_BYTES stride!
    )
    assert err_p == 0
    np.testing.assert_array_equal(out_p, out_b)
    for r, pos in enumerate(pos_b):
        if (pos >> 7) >= SPARSE_MIN_BLOCKS:
            np.testing.assert_array_equal(blks_p[r], blks_b[r])

    # Case D: Chunk-size invariance (M=1 sequential vs M=8 + M=5 vs M=13) -> 100% BIT-EXACT!
    kk_seq = kv_k_hist.copy()
    kv_seq = kv_v_hist.copy()
    ic_seq = ic_hist.copy()
    out_m1 = np.zeros_like(out_b)
    for r in range(M_b):
        o1, _, kk_seq, kv_seq, ic_seq, _, e1 = _run_full_pipeline_5_kernels(
            kfd, kernels, q_b[r : r + 1], k_b[r : r + 1], v_b[r : r + 1],
            iq_b[r : r + 1], ik_b[r : r + 1], kk_seq, kv_seq, ic_seq,
            q_norm, k_norm, iq_norm, ik_norm, inv_freq, [pos_b[r]],
        )
        assert e1 == 0
        out_m1[r] = o1[0]
    np.testing.assert_array_equal(out_m1, out_b)

    # M=8 then M=5 (partial last chunk)
    kk_8 = kv_k_hist.copy()
    kv_8 = kv_v_hist.copy()
    ic_8 = ic_hist.copy()
    o8, _, kk_8, kv_8, ic_8, _, e8 = _run_full_pipeline_5_kernels(
        kfd, kernels, q_b[:8], k_b[:8], v_b[:8], iq_b[:8], ik_b[:8],
        kk_8, kv_8, ic_8, q_norm, k_norm, iq_norm, ik_norm, inv_freq, pos_b[:8],
    )
    o5, _, kk_8, kv_8, ic_8, _, e5 = _run_full_pipeline_5_kernels(
        kfd, kernels, q_b[8:], k_b[8:], v_b[8:], iq_b[8:], ik_b[8:],
        kk_8, kv_8, ic_8, q_norm, k_norm, iq_norm, ik_norm, inv_freq, pos_b[8:],
    )
    assert e8 == 0 and e5 == 0
    np.testing.assert_array_equal(np.concatenate([o8, o5], axis=0), out_b)

    # Case E: Invalid sparse block ID must set *err_flag = 1 without faulting
    bad_blks = blks_b[5:6].copy()
    bad_blks[0, 15] = 999  # wrong current block (must equal score_blocks=16)
    m_bad = _make_row_meta([pos_b[5]])
    out_bad = kfd.alloc(n_q * HEAD_DIM * 2)
    q_bad = kfd.alloc(n_q * HEAD_DIM * 2)
    kk_bad = kfd.alloc(kk_b.nbytes)
    kv_bad = kfd.alloc(kv_b.nbytes)
    p_bad = kfd.alloc(64 * n_q * PARTIAL_STRIDE_B)
    b_bad = kfd.alloc(64)
    mb_bad = kfd.alloc(16)
    ef_bad = kfd.alloc(4)
    q_bad.write_array(q_rot_b[5:6])
    kk_bad.write_array(kk_b)
    kv_bad.write_array(kv_b)
    b_bad.write_array(bad_blks)
    mb_bad.write_array(m_bad)
    ef_bad.write_array(np.zeros(1, dtype=np.uint32))
    kfd.dispatch(
        kernels["k_gqa_chunk"],
        _pack_gqa_ka(out_bad.va, q_bad.va, kk_bad.va, kv_bad.va, p_bad.va, b_bad.va, mb_bad.va, 0, ef_bad.va,
                     1, n_q, n_kv, 64, n_q * HEAD_DIM * 2, 0),
        grid_x=64 * n_q * 32,
        block_x=32,
    )
    assert int(ef_bad.read_array(np.uint32, (1,))[0]) == 1


# ----------------------------------------------------------------------------
# 5. Full M=1024 Chunk Test (straddling 2048 transition) & Bit-Exactness vs M=1 and M=8
# ----------------------------------------------------------------------------
def test_full_1024_chunk_invariance(kfd, kernels):
    rng = np.random.default_rng(1705)
    M = 1024
    pos0 = 1539  # unaligned start! rows 0..508 dense (<2048), rows 509..1023 sparse (>=2048, sb=16..20)
    positions = [pos0 + i for i in range(M)]
    meta = _make_row_meta(positions)
    max_sb = int(meta[:, 2].max())  # 20
    max_seq = (max_sb + 1) * BLOCK_SIZE  # 2688

    # Test RoPE + Index Score WMMA + Index TopK at FULL M=1024 (all 16 Q-tiles, 20 blocks)!
    iq_in = _rand_bf16(rng, (M, 1, HEAD_DIM), scale=0.4)
    ik_in = _rand_bf16(rng, (M, 1, HEAD_DIM), scale=0.4)
    ic_init = _rand_bf16(rng, (max_seq, HEAD_DIM), scale=0.4)
    iq_norm = _rand_bf16(rng, (HEAD_DIM,), scale=0.2)
    ik_norm = _rand_bf16(rng, (HEAD_DIM,), scale=0.2)
    inv_freq = _rope_inv_freq()

    iq_b = kfd.alloc(iq_in.nbytes)
    ik_b = kfd.alloc(ik_in.nbytes)
    ic_b = kfd.alloc(ic_init.nbytes)
    iqn_b = kfd.alloc(iq_norm.nbytes)
    ikn_b = kfd.alloc(ik_norm.nbytes)
    if_b = kfd.alloc(inv_freq.nbytes)
    m_b = kfd.alloc(meta.nbytes)
    sc_b = kfd.alloc(M * max_sb * 4)
    blk_b = kfd.alloc(M * 64)

    iq_b.write_array(iq_in)
    ik_b.write_array(ik_in)
    ic_b.write_array(ic_init)
    iqn_b.write_array(iq_norm)
    ikn_b.write_array(ik_norm)
    if_b.write_array(inv_freq)
    m_b.write_array(meta)
    sc_b.write_array(np.full((M, max_sb), -999.0, dtype=np.float32))
    blk_b.write_array(np.full((M, 16), 0xBAD0BEEF, dtype=np.uint32))

    # 1. RoPE + Index K store for all 1024 rows
    kfd.dispatch(
        kernels["k_rope_kv_chunk"],
        _pack_rope_ka(iq_b.va, ik_b.va, 0, ic_b.va, 0, iqn_b.va, ikn_b.va, m_b.va, 0, if_b.va,
                      M, 1, 1, 256, 256, 0),
        grid_x=M * 2 * 32,
        block_x=32,
    )
    # 2. WMMA index score for all 1024 rows x 20 blocks
    kfd.dispatch(
        kernels["k_index_score_wmma"],
        _pack_score_ka(iq_b.va, ic_b.va, sc_b.va, m_b.va, 0, M, 256, max_sb * 4, max_sb, 0),
        grid_x=((M + 63) // 64) * max_sb * 128,
        block_x=128,
        lds_bytes=4096,
    )
    # 3. Index top-k for all 1024 rows
    kfd.dispatch(
        kernels["k_index_topk_chunk"],
        _pack_topk_ka(blk_b.va, sc_b.va, m_b.va, M, max_sb * 4),
        grid_x=M * 256,
        block_x=256,
        lds_bytes=64,
    )

    got_iq = iq_b.read_array(np.uint16, (M, HEAD_DIM))
    got_ic = ic_b.read_array(np.uint16, (max_seq, HEAD_DIM))
    got_sc = sc_b.read_array(np.float32, (M, max_sb))
    got_blks = blk_b.read_array(np.uint32, (M, 16))

    # Verify transition boundary (row 508 pos=2047 dense, row 509 pos=2048 sparse sb=16, row 1023 pos=2562 sb=20)
    assert (got_sc[508] == -999.0).all()
    assert (got_blks[508] == 0xBAD0BEEF).all()
    for r in (509, 510, 640, 800, 1023):
        sb = positions[r] >> 7
        assert (got_sc[r, sb:] == -999.0).all()
        ref_s = index_score_blocks_ref(_bf16_to_f32(got_iq[r]), _bf16_to_f32(got_ic), sb)
        assert float(np.max(np.abs(got_sc[r, :sb] - ref_s))) < 1e-5
        np.testing.assert_array_equal(got_blks[r], index_topk_ref(got_sc[r, :sb], sb).astype(np.uint32))

    # Verify M=1024 GQA + Merge (n_q=1 for fast CPU emulation across all 1024 rows!)
    # AND bit-exact equality vs M=8 and M=1 slices on sparse row 1023 and dense row 508!
    q_1024 = _rand_bf16(rng, (M, 1, HEAD_DIM), scale=0.35)
    kk_1024 = _rand_bf16(rng, (max_seq, 1, HEAD_DIM), scale=0.35)
    kv_1024 = _rand_bf16(rng, (max_seq, 1, HEAD_DIM), scale=0.35)
    out_1024_b = kfd.alloc(M * 256)
    q_1024_b = kfd.alloc(q_1024.nbytes)
    kk_1024_b = kfd.alloc(kk_1024.nbytes)
    kv_1024_b = kfd.alloc(kv_1024.nbytes)
    part_1024_b = kfd.alloc(M * 64 * 1 * PARTIAL_STRIDE_B)
    err_b = kfd.alloc(4)

    q_1024_b.write_array(q_1024)
    kk_1024_b.write_array(kk_1024)
    kv_1024_b.write_array(kv_1024)
    err_b.write_array(np.zeros(1, dtype=np.uint32))

    ka_1024 = _pack_gqa_ka(
        out_1024_b.va, q_1024_b.va, kk_1024_b.va, kv_1024_b.va,
        part_1024_b.va, blk_b.va, m_b.va, 0, err_b.va,
        M, 1, 1, 64, 256, 0,
    )
    kfd.dispatch(kernels["k_gqa_chunk"], ka_1024, grid_x=M * 64 * 1 * 32, block_x=32)
    kfd.dispatch(kernels["k_gqa_merge_chunk"], ka_1024, grid_x=M * 1 * 32, block_x=32)
    assert int(err_b.read_array(np.uint32, (1,))[0]) == 0
    out_1024 = out_1024_b.read_array(np.uint16, (M, 1, HEAD_DIM))

    # Compare sampled rows from M=1024 against B16 FP64 reference AND M=1 / M=8 dispatches!
    for r in (0, 508, 509, 1023):
        pos = positions[r]
        sb = pos >> 7
        sel = got_blks[r].astype(np.int32) if sb >= SPARSE_MIN_BLOCKS else None
        ref = gqa_attention_unsplit_fp64(
            _bf16_to_f32(q_1024[r]), _bf16_to_f32(kk_1024[:, 0, :]), _bf16_to_f32(kv_1024[:, 0, :]),
            pos, sel,
        )
        assert _rel_l2(_bf16_to_f32(out_1024[r]), ref) < 4e-3

    # Run M=8 slice [505..512] (crossing 2048!) and M=1 slice [1023] -> MUST be bit-exact vs M=1024!
    for start, sub_m in ((505, 8), (1023, 1)):
        sub_out = kfd.alloc(sub_m * 256)
        sub_q = kfd.alloc(sub_m * 256)
        sub_m_b = kfd.alloc(sub_m * 16)
        sub_blk = kfd.alloc(sub_m * 64)
        sub_part = kfd.alloc(sub_m * 64 * PARTIAL_STRIDE_B)
        sub_q.write_array(q_1024[start : start + sub_m])
        sub_m_b.write_array(meta[start : start + sub_m])
        sub_blk.write_array(got_blks[start : start + sub_m])
        gs = int(meta[start : start + sub_m, 3].max())
        ka_sub = _pack_gqa_ka(
            sub_out.va, sub_q.va, kk_1024_b.va, kv_1024_b.va,
            sub_part.va, sub_blk.va, sub_m_b.va, 0, err_b.va,
            sub_m, 1, 1, gs, 256, 0,
        )
        kfd.dispatch(kernels["k_gqa_chunk"], ka_sub, grid_x=sub_m * gs * 32, block_x=32)
        kfd.dispatch(kernels["k_gqa_merge_chunk"], ka_sub, grid_x=sub_m * 32, block_x=32)
        got_sub = sub_out.read_array(np.uint16, (sub_m, 1, HEAD_DIM))
        np.testing.assert_array_equal(got_sub, out_1024[start : start + sub_m])


# ----------------------------------------------------------------------------
# 6. B17 v2 Pipelined k_gqa_chunk_v2 & k_gqa_merge_chunk_v2: 100% BIT-EXACT vs v1
# ----------------------------------------------------------------------------
def test_v2_pipelined_gqa_and_merge_bit_exact_with_v1(kfd, kernels):
    rng = np.random.default_rng(1706)
    n_q, n_kv = 16, 1
    # Cover every remainder mod 8 for both token count (pos%32) and split count (ns%8):
    # pos=0(ns=1,cnt=1), 7(ns=1,cnt=8), 31(ns=1,cnt=32), 32(ns=2,cnt=1), 40(ns=2,cnt=9),
    # 79(ns=3,cnt=16), 142(ns=5,cnt=15), 255(ns=8,cnt=32), 263(ns=9,cnt=8), 399(ns=13,cnt=16),
    # 2047(dense ns=64), 2048(sparse ns=61,cnt=1), 2086(sparse ns=62,cnt=7),
    # 2119(sparse ns=63,cnt=8), 2175(sparse ns=64,cnt=32)
    positions = [0, 7, 31, 32, 40, 79, 142, 255, 263, 399, 2047, 2048, 2086, 2119, 2175]
    M = len(positions)
    meta = _make_row_meta(positions)
    grid_splits = int(meta[:, 3].max())  # 64
    max_seq = 2176
    q_stride = n_q * HEAD_DIM * 2

    q_bf16 = _rand_bf16(rng, (M, n_q, HEAD_DIM), scale=0.35)
    kk_bf16 = _rand_bf16(rng, (max_seq, n_kv, HEAD_DIM), scale=0.35)
    kv_bf16 = _rand_bf16(rng, (max_seq, n_kv, HEAD_DIM), scale=0.35)
    blocks = np.zeros((M, 16), dtype=np.uint32)
    for r, pos in enumerate(positions):
        sb = pos >> 7
        if sb >= SPARSE_MIN_BLOCKS:
            blocks[r, :15] = rng.choice(sb, size=15, replace=False).astype(np.uint32)
            blocks[r, 15] = sb

    q_b = kfd.alloc(q_bf16.nbytes)
    kk_b = kfd.alloc(kk_bf16.nbytes)
    kv_b = kfd.alloc(kv_bf16.nbytes)
    blk_b = kfd.alloc(blocks.nbytes)
    m_b = kfd.alloc(meta.nbytes)
    err1_b = kfd.alloc(4)
    err2_b = kfd.alloc(4)
    out1_b = kfd.alloc(q_bf16.nbytes)
    out2_b = kfd.alloc(q_bf16.nbytes)
    part1_b = kfd.alloc(M * grid_splits * n_q * PARTIAL_STRIDE_B)
    part2_b = kfd.alloc(M * grid_splits * n_q * PARTIAL_STRIDE_B)

    q_b.write_array(q_bf16)
    kk_b.write_array(kk_bf16)
    kv_b.write_array(kv_bf16)
    blk_b.write_array(blocks)
    m_b.write_array(meta)
    err1_b.write_array(np.zeros(1, dtype=np.uint32))
    err2_b.write_array(np.zeros(1, dtype=np.uint32))
    out1_b.write_array(np.zeros_like(q_bf16))
    out2_b.write_array(np.zeros_like(q_bf16))
    part1_b.write_array(np.zeros(M * grid_splits * n_q * (PARTIAL_STRIDE_B // 4), dtype=np.uint32))
    part2_b.write_array(np.zeros(M * grid_splits * n_q * (PARTIAL_STRIDE_B // 4), dtype=np.uint32))

    ka1 = _pack_gqa_ka(
        out1_b.va, q_b.va, kk_b.va, kv_b.va, part1_b.va, blk_b.va, m_b.va, 0, err1_b.va,
        M, n_q, n_kv, grid_splits, q_stride, 0,
    )
    ka2 = _pack_gqa_ka(
        out2_b.va, q_b.va, kk_b.va, kv_b.va, part2_b.va, blk_b.va, m_b.va, 0, err2_b.va,
        M, n_q, n_kv, grid_splits, q_stride, 0,
    )

    kfd.dispatch(kernels["k_gqa_chunk"], ka1, grid_x=M * grid_splits * n_q * 32, block_x=32)
    kfd.dispatch(kernels["k_gqa_merge_chunk"], ka1, grid_x=M * n_q * 32, block_x=32)

    kfd.dispatch(kernels["k_gqa_chunk_v2"], ka2, grid_x=M * grid_splits * n_q * 32, block_x=32)
    kfd.dispatch(kernels["k_gqa_merge_chunk_v2"], ka2, grid_x=M * n_q * 32, block_x=32)

    assert int(err1_b.read_array(np.uint32, (1,))[0]) == 0
    assert int(err2_b.read_array(np.uint32, (1,))[0]) == 0

    # 100% BIT-EXACT on EVERY partial dword AND EVERY final BF16 output!
    p1 = part1_b.read_array(np.uint32, (M, grid_splits, n_q, PARTIAL_STRIDE_B // 4))
    p2 = part2_b.read_array(np.uint32, (M, grid_splits, n_q, PARTIAL_STRIDE_B // 4))
    np.testing.assert_array_equal(p2, p1)

    o1 = out1_b.read_array(np.uint16, q_bf16.shape)
    o2 = out2_b.read_array(np.uint16, q_bf16.shape)
    np.testing.assert_array_equal(o2, o1)
