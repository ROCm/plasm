"""Pure-CPU pytest suite for MiniMax M3.1 SPX 1024-row causal prefill reference.

Independent of GPU kernel argument layout; requires no GPU, no model weights,
and no network. Run directly via:
    pytest -v test_prefill_1024_causal_ref.py
"""

from __future__ import annotations

import numpy as np
import pytest

from prefill_causal_ref import (
    BLOCK_SIZE,
    CHUNK_MAX_ROWS,
    HEAD_DIM,
    MAX_SPLITS,
    SPARSE_MIN_BLOCKS,
    SPARSE_TOPK,
    SPLIT_SIZE,
    RowCausalSpec,
    compute_chunk_index_scores,
    prefill_attention_monolithic_fp64_ref,
    prefill_attention_split_kv_ref,
    run_chunked_sequence_ref,
    select_chunk_sparse_blocks,
)


def _make_random_seq(rng: np.random.Generator, length: int, n_q: int = 16):
    q = rng.normal(scale=0.5, size=(length, n_q, HEAD_DIM)).astype(np.float32)
    k = rng.normal(scale=0.5, size=(length, HEAD_DIM)).astype(np.float32)
    v = rng.normal(scale=0.5, size=(length, HEAD_DIM)).astype(np.float32)
    iq = rng.normal(scale=0.5, size=(length, HEAD_DIM)).astype(np.float32)
    ik = rng.normal(scale=0.5, size=(length, HEAD_DIM)).astype(np.float32)
    return q, k, v, iq, ik


def test_per_row_causal_split_geometry_exhaustive():
    """Verify exact per-row block, split, and causal-bound invariants across dense and sparse positions."""
    positions = list(range(0, 4353)) + [8191, 8192, 131071, 131072, 1048575]
    for pos in positions:
        spec = RowCausalSpec.from_pos(pos)
        assert 1 <= spec.n_splits <= MAX_SPLITS
        assert spec.complete_blocks == pos // BLOCK_SIZE
        assert spec.is_sparse == (pos >= 2048)

        if pos < 2048:
            assert spec.attended_tokens == pos + 1
            assert spec.n_splits == (pos // SPLIT_SIZE) + 1
            sel = None
        else:
            in_blk = (pos % BLOCK_SIZE) + 1
            assert spec.attended_tokens == SPARSE_TOPK * BLOCK_SIZE + in_blk
            assert spec.n_splits == 60 + ((in_blk + SPLIT_SIZE - 1) // SPLIT_SIZE)
            # Pick 15 distinct completed blocks + mandatory current block
            sel = np.array(
                [spec.complete_blocks - 1 - i for i in range(SPARSE_TOPK)] + [spec.complete_blocks],
                dtype=np.int32,
            )

        # Verify both tight per-row split count and shared MAX_SPLITS=64 grid launch
        for grid_sp in (spec.n_splits, MAX_SPLITS):
            ranges = spec.split_ranges(sel, grid_splits=grid_sp)
            assert len(ranges) == grid_sp
            non_empty = [(t0, t1) for (t0, t1) in ranges if t0 < t1]
            assert len(non_empty) == spec.n_splits
            total = 0
            seen = set()
            for t0, t1 in non_empty:
                assert 0 <= t0 < t1 <= pos + 1
                assert (t1 - t0) <= SPLIT_SIZE
                total += t1 - t0
                if pos <= 4352:
                    # Check no duplicate split spans
                    assert (t0, t1) not in seen
                    seen.add((t0, t1))
            assert total == spec.attended_tokens

    # Explicit boundary checks around the first sparse transition (2047 -> 2048) and block 17 (2176)
    assert RowCausalSpec.from_pos(0).n_splits == 1
    assert RowCausalSpec.from_pos(31).n_splits == 1
    assert RowCausalSpec.from_pos(32).n_splits == 2
    assert RowCausalSpec.from_pos(2047).is_sparse is False and RowCausalSpec.from_pos(2047).n_splits == 64
    assert RowCausalSpec.from_pos(2048).is_sparse is True and RowCausalSpec.from_pos(2048).n_splits == 61
    assert RowCausalSpec.from_pos(2079).n_splits == 61
    assert RowCausalSpec.from_pos(2080).n_splits == 62
    assert RowCausalSpec.from_pos(2112).n_splits == 63
    assert RowCausalSpec.from_pos(2144).n_splits == 64
    assert RowCausalSpec.from_pos(2175).n_splits == 64
    assert RowCausalSpec.from_pos(2176).n_splits == 61


def test_full_1024_chunk_straddling_first_sparse_transition():
    """Full 1024-row chunk at pos0=1536 ([1536..2559]) straddles pos=2048 and 8 block boundaries.

    Rows 0..511 (pos 1536..2047) are dense (n_splits 49..64); rows 512..1023
    (pos 2048..2559) are sparse (complete_blocks 16..19, n_splits 61..64).
    Verifies shared grid_splits=64 Split-KV matches unsplit FP64 on all 1024 rows.
    """
    rng = np.random.default_rng(1024)
    pos0 = 1536
    m_rows = CHUNK_MAX_ROWS
    total_len = pos0 + m_rows  # 2560
    q, k, v, iq, ik = _make_random_seq(rng, total_len, n_q=8)
    row_pos = np.arange(pos0, total_len, dtype=np.int64)

    out_split, blk_split, _, specs = prefill_attention_split_kv_ref(
        q[pos0:], k, v, iq[pos0:], ik, row_pos, grid_splits=MAX_SPLITS, bf16_io=False
    )
    out_mono, blk_mono = prefill_attention_monolithic_fp64_ref(
        q[pos0:], k, v, iq[pos0:], ik, row_pos, bf16_io=False
    )

    assert len(specs) == CHUNK_MAX_ROWS
    assert all(not specs[r].is_sparse for r in range(512))
    assert all(specs[r].is_sparse for r in range(512, CHUNK_MAX_ROWS))
    assert specs[511].pos == 2047 and specs[511].n_splits == 64
    assert specs[512].pos == 2048 and specs[512].n_splits == 61 and specs[512].complete_blocks == 16
    assert specs[640].pos == 2176 and specs[640].n_splits == 61 and specs[640].complete_blocks == 17

    np.testing.assert_array_equal(blk_split, blk_mono)
    np.testing.assert_allclose(out_split, out_mono, rtol=1e-5, atol=1e-5)


@pytest.mark.parametrize("tail_rows", [1, 7, 17, 129, 313, 1023])
def test_partial_last_chunk_with_poisoned_trailing_rows(tail_rows):
    """Partial last chunks (< 1024 rows) with NaN-poisoned trailing rows in a 1024-row buffer."""
    rng = np.random.default_rng(2000 + tail_rows)
    pos0 = 2040  # Straddles 2048 whenever tail_rows >= 9
    total_len = pos0 + tail_rows
    q, k, v, iq, ik = _make_random_seq(rng, total_len, n_q=4)

    # Place valid rows in [0..tail_rows-1] of a 1024-row buffer and poison [tail_rows..1023] with NaN
    q_padded = np.full((CHUNK_MAX_ROWS, 4, HEAD_DIM), np.nan, dtype=np.float32)
    iq_padded = np.full((CHUNK_MAX_ROWS, HEAD_DIM), np.nan, dtype=np.float32)
    q_padded[:tail_rows] = q[pos0:]
    iq_padded[:tail_rows] = iq[pos0:]
    row_pos = np.arange(pos0, total_len, dtype=np.int64)
    grid_sp = max(RowCausalSpec.from_pos(int(p)).n_splits for p in row_pos)

    out_split, blk_split, _, specs = prefill_attention_split_kv_ref(
        q_padded, k, v, iq_padded, ik, row_pos, grid_splits=grid_sp, bf16_io=True
    )
    out_mono, blk_mono = prefill_attention_monolithic_fp64_ref(
        q[pos0:], k, v, iq[pos0:], ik, row_pos, bf16_io=True
    )

    assert out_split.shape == (tail_rows, 4, HEAD_DIM)
    assert not np.isnan(out_split).any()
    assert [s.pos for s in specs] == list(range(pos0, total_len))
    np.testing.assert_array_equal(blk_split, blk_mono)
    np.testing.assert_allclose(out_split, out_mono, rtol=1e-2, atol=2e-3)


@pytest.mark.parametrize("prefix_len", [1, 31, 33, 127, 129, 1920, 2047, 2048, 2049, 2175, 2177])
def test_unaligned_prefix_hits_match_cold_monolithic(prefix_len):
    """Prefix hits at unaligned and boundary positions match cold monolithic execution."""
    rng = np.random.default_rng(3000 + prefix_len)
    tail_len = 135  # Crosses at least one 128-token block boundary and multiple 32-token splits
    total_len = prefix_len + tail_len
    q, k, v, iq, ik = _make_random_seq(rng, total_len, n_q=4)

    # Run tail starting from cached prefix [0 .. prefix_len - 1] (future KV NaN-poisoned before write)
    out_pref, blk_pref = run_chunked_sequence_ref(
        q, k, v, iq, ik, chunk_sizes=[tail_len], prefix_len=prefix_len, bf16_io=False
    )
    row_pos = np.arange(prefix_len, total_len, dtype=np.int64)
    out_mono, blk_mono = prefill_attention_monolithic_fp64_ref(
        q[prefix_len:], k, v, iq[prefix_len:], ik, row_pos, bf16_io=False
    )

    np.testing.assert_array_equal(blk_pref, blk_mono)
    np.testing.assert_allclose(out_pref, out_mono, rtol=1e-5, atol=1e-5)


def test_multichunk_1024_sequence_and_mixed_batch_equivalence():
    """Full 3500-token sequence: 1024+1024+1024+428, unaligned prefix+tail, and mixed-position batch."""
    rng = np.random.default_rng(4096)
    total_len = 3500
    q, k, v, iq, ik = _make_random_seq(rng, total_len, n_q=4)
    all_pos = np.arange(0, total_len, dtype=np.int64)

    out_mono, blk_mono = prefill_attention_monolithic_fp64_ref(
        q, k, v, iq, ik, all_pos, bf16_io=False
    )

    # 1. Cold 1024-row chunks + partial last chunk (428 rows)
    out_1024, blk_1024 = run_chunked_sequence_ref(
        q, k, v, iq, ik, chunk_sizes=[1024, 1024, 1024, 428], prefix_len=0, bf16_io=False
    )
    np.testing.assert_array_equal(blk_1024, blk_mono)
    np.testing.assert_allclose(out_1024, out_mono, rtol=1e-5, atol=1e-5)

    # 2. Unaligned prefix hit at 1997 + 1024-row chunk (straddles 2048!) + partial last chunk (479)
    out_unaligned, blk_unaligned = run_chunked_sequence_ref(
        q, k, v, iq, ik, chunk_sizes=[1024, 479], prefix_len=1997, bf16_io=False
    )
    np.testing.assert_array_equal(blk_unaligned, blk_mono[1997:])
    np.testing.assert_allclose(out_unaligned, out_mono[1997:], rtol=1e-5, atol=1e-5)

    # 3. Exact sparse-boundary prefix hit at 2048 + 1024 + 428
    out_2048, blk_2048 = run_chunked_sequence_ref(
        q, k, v, iq, ik, chunk_sizes=[1024, 428], prefix_len=2048, bf16_io=False
    )
    np.testing.assert_array_equal(blk_2048, blk_mono[2048:])
    np.testing.assert_allclose(out_2048, out_mono[2048:], rtol=1e-5, atol=1e-5)

    # 4. Non-contiguous arbitrary absolute positions in one batch (simulating mixed decode+prefill rows)
    mixed_pos = np.array([0, 15, 31, 32, 127, 128, 2047, 2048, 2049, 2175, 2176, 3499], dtype=np.int64)
    out_mix, blk_mix, _, _ = prefill_attention_split_kv_ref(
        q[mixed_pos], k, v, iq[mixed_pos], ik, mixed_pos, grid_splits=MAX_SPLITS, bf16_io=False
    )
    np.testing.assert_array_equal(blk_mix, blk_mono[mixed_pos])
    np.testing.assert_allclose(out_mix, out_mono[mixed_pos], rtol=1e-5, atol=1e-5)


def test_causal_isolation_and_analytic_first_sparse_transition():
    """Analytic block-0 drop at pos==2048 (generalizing check_attention.c to 1024-row chunks) + future-token isolation."""
    pos0 = 1920
    m_rows = 512  # [1920 .. 2431]: 128 dense rows [1920..2047] + 384 sparse rows [2048..2431]
    total_len = pos0 + m_rows

    # Analytic setup: Q=0, K=0 -> uniform softmax over attended tokens.
    # Block 0 has V=2.0, all other blocks have V=1.0.
    # Index score of block b equals b -> sparse attention (pos >= 2048) drops block 0!
    q = np.zeros((m_rows, 4, HEAD_DIM), dtype=np.float32)
    k = np.zeros((total_len + 16, HEAD_DIM), dtype=np.float32)
    v = np.ones((total_len + 16, HEAD_DIM), dtype=np.float32)
    v[:BLOCK_SIZE] = 2.0
    # Poison future KV beyond total_len to prove zero out-of-bounds read
    k[total_len:] = 1e6
    v[total_len:] = 1e6

    iq = np.zeros((m_rows, HEAD_DIM), dtype=np.float32)
    iq[:, 0] = 1.0
    ik = np.zeros((total_len + 16, HEAD_DIM), dtype=np.float32)
    for t in range(total_len):
        ik[t, 0] = float(t // BLOCK_SIZE)
    ik[total_len:, 0] = 1e6

    row_pos = np.arange(pos0, total_len, dtype=np.int64)
    out, blocks, scores, specs = prefill_attention_split_kv_ref(
        q, k, v, iq, ik, row_pos, grid_splits=MAX_SPLITS, bf16_io=True
    )

    for r, pos in enumerate(row_pos):
        p = int(pos)
        comp = p // BLOCK_SIZE
        if p < 2048:
            assert not specs[r].is_sparse
            assert (blocks[r] == -1).all()
            expected = 1.0 + float(BLOCK_SIZE) / float(p + 1)
        else:
            assert specs[r].is_sparse
            # Scores for completed blocks [0..comp-1] equal 0..comp-1; block 0 is dropped!
            np.testing.assert_array_equal(scores[r, :comp], np.arange(comp, dtype=np.float32))
            expected_blks = [comp - 1 - i for i in range(SPARSE_TOPK)] + [comp]
            assert blocks[r].tolist() == expected_blks
            assert 0 not in blocks[r]
            expected = 1.0
        np.testing.assert_allclose(out[r], expected, rtol=4e-3, atol=1e-4)

    # Adversarial single-row future-token poison: mutate KV at t = pos_r + 1 -> must NOT affect row r!
    rng = np.random.default_rng(777)
    q2, k2, v2, iq2, ik2 = _make_random_seq(rng, 2200, n_q=2)
    test_rows = np.array([127, 2047, 2048, 2176], dtype=np.int64)
    out_clean, _, _, _ = prefill_attention_split_kv_ref(
        q2[test_rows], k2, v2, iq2[test_rows], ik2, test_rows, grid_splits=MAX_SPLITS, bf16_io=False
    )
    for idx_r, pos in enumerate(test_rows):
        p = int(pos)
        k_mut = k2.copy()
        v_mut = v2.copy()
        ik_mut = ik2.copy()
        k_mut[p + 1 :] = 1e5
        v_mut[p + 1 :] = -1e5
        ik_mut[p + 1 :] = 1e5
        out_mut, _, _, _ = prefill_attention_split_kv_ref(
            q2[p : p + 1], k_mut, v_mut, iq2[p : p + 1], ik_mut, np.array([p], dtype=np.int64),
            grid_splits=MAX_SPLITS, bf16_io=False,
        )
        np.testing.assert_array_equal(out_mut[0], out_clean[idx_r])


def test_sparse_topk_tie_breaking_stability():
    """Exact ties in Lightning Indexer block scores select 15 unique blocks (lowest IDs) + current block."""
    # 20 completed blocks at pos = 2560 (complete_blocks = 20)
    pos = 20 * BLOCK_SIZE
    row_pos = np.array([pos], dtype=np.int64)
    scores = np.full((1, 20), 1.0, dtype=np.float32)  # 20-way exact tie!
    blks = select_chunk_sparse_blocks(scores, row_pos)
    assert blks[0, :SPARSE_TOPK].tolist() == list(range(15))
    assert int(blks[0, SPARSE_TOPK]) == 20
    assert len(set(blks[0].tolist())) == 16

    # Partial tie: blocks 5, 10, 15, 19 tied at 9.0, rest at 2.0
    scores2 = np.full((1, 20), 2.0, dtype=np.float32)
    scores2[0, [5, 10, 15, 19]] = 9.0
    blks2 = select_chunk_sparse_blocks(scores2, row_pos)
    assert blks2[0, :4].tolist() == [5, 10, 15, 19]
    assert len(set(blks2[0].tolist())) == 16
    assert int(blks2[0, SPARSE_TOPK]) == 20
