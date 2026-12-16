"""Kernel-ABI-independent CPU reference for MiniMax M3.1 SPX 1024-row causal prefill.

Matches the MiniMax M3.1 SPX sparse-attention geometry:
  - Block size:       128 tokens (complete_blocks = pos // 128)
  - Split size:       32 tokens per KV split
  - Maximum splits:   64 splits per row
  - Sparse threshold: complete_blocks >= 16 (absolute pos >= 2048)
  - Sparse selection: Top-15 completed blocks in [0 .. complete_blocks - 1]
                      + mandatory current causal block (complete_blocks)
  - Attention scale:  1 / sqrt(128)
  - Index score:      max_{t in block} dot(iq[row], ik[t])

Each valid row carries its own absolute sequence position `pos_r`, allowing a
single chunk of up to 1024 rows (or a smaller partial tail chunk) to start at
any unaligned prefix position and straddle both 128-token block boundaries and
the first dense-to-sparse transition at pos == 2048.
"""

from __future__ import annotations

import math
from dataclasses import dataclass

import numpy as np

BLOCK_SIZE = 128
SPLIT_SIZE = 32
MAX_SPLITS = 64
SPARSE_MIN_BLOCKS = 16
SPARSE_TOPK = 15
HEAD_DIM = 128
CHUNK_MAX_ROWS = 1024
ATTN_SCALE = float(np.float32(1.0 / math.sqrt(HEAD_DIM)))
NEG_INF_SENTINEL = np.float32(-1e30)


def f32_to_bf16(x: np.ndarray) -> np.ndarray:
    """Round-to-nearest-even FP32 -> BF16 (stored as uint16)."""
    u = np.asarray(x, dtype=np.float32).view(np.uint32)
    return ((u + np.uint32(0x7FFF) + ((u >> np.uint32(16)) & np.uint32(1))) >> np.uint32(16)).astype(np.uint16)


def bf16_to_f32(x: np.ndarray) -> np.ndarray:
    """Exact BF16 (uint16) -> FP32."""
    return (np.asarray(x, dtype=np.uint16).astype(np.uint32) << np.uint32(16)).view(np.float32)


def quantize_bf16_f32(x: np.ndarray) -> np.ndarray:
    """Round FP32 values to BF16 precision and widen back to FP32."""
    return bf16_to_f32(f32_to_bf16(x))


@dataclass(frozen=True)
class RowCausalSpec:
    """Per-row causal bounds and split geometry derived strictly from absolute `pos`."""

    pos: int
    complete_blocks: int
    is_sparse: bool
    attended_tokens: int
    n_splits: int

    @classmethod
    def from_pos(cls, pos: int) -> "RowCausalSpec":
        if pos < 0:
            raise ValueError(f"Absolute position must be >= 0, got {pos}")
        complete = pos // BLOCK_SIZE
        is_sparse = complete >= SPARSE_MIN_BLOCKS
        if is_sparse:
            attended = SPARSE_TOPK * BLOCK_SIZE + (pos % BLOCK_SIZE) + 1
        else:
            attended = pos + 1
        n_splits = (attended + SPLIT_SIZE - 1) // SPLIT_SIZE
        assert 1 <= n_splits <= MAX_SPLITS, f"Invalid n_splits={n_splits} for pos={pos}"
        return cls(
            pos=pos,
            complete_blocks=complete,
            is_sparse=is_sparse,
            attended_tokens=attended,
            n_splits=n_splits,
        )

    def split_ranges(
        self,
        selected_blocks: np.ndarray | None = None,
        grid_splits: int | None = None,
    ) -> list[tuple[int, int]]:
        """Return `(t_start, t_end)` half-open KV index range for each split `0 .. grid_splits - 1`.

        Inactive splits (`s >= self.n_splits`) return an empty range `(t, t)`.
        """
        n_emit = self.n_splits if grid_splits is None else int(grid_splits)
        if n_emit < self.n_splits or n_emit > MAX_SPLITS:
            raise ValueError(f"grid_splits={n_emit} must be in [{self.n_splits}, {MAX_SPLITS}]")

        ranges: list[tuple[int, int]] = []
        if not self.is_sparse:
            for s in range(n_emit):
                t0 = s * SPLIT_SIZE
                t1 = min(t0 + SPLIT_SIZE, self.pos + 1)
                if t0 >= t1:
                    ranges.append((self.pos + 1, self.pos + 1))
                else:
                    ranges.append((t0, t1))
        else:
            if selected_blocks is None or len(selected_blocks) != SPARSE_TOPK + 1:
                raise ValueError("Sparse row requires 16 selected block IDs (15 completed + 1 current)")
            for i in range(SPARSE_TOPK):
                b = int(selected_blocks[i])
                if not (0 <= b < self.complete_blocks):
                    raise ValueError(f"Slot {i} block {b} must be < complete_blocks={self.complete_blocks}")
            if int(selected_blocks[SPARSE_TOPK]) != self.complete_blocks:
                raise ValueError(
                    f"Slot 15 block {int(selected_blocks[SPARSE_TOPK])} must equal complete_blocks={self.complete_blocks}"
                )
            for s in range(n_emit):
                blk_slot = s // (BLOCK_SIZE // SPLIT_SIZE)
                in_blk = (s % (BLOCK_SIZE // SPLIT_SIZE)) * SPLIT_SIZE
                phys_blk = int(selected_blocks[blk_slot])
                t0 = phys_blk * BLOCK_SIZE + in_blk
                if blk_slot < SPARSE_TOPK:
                    t1 = t0 + SPLIT_SIZE
                else:
                    t1 = min(t0 + SPLIT_SIZE, self.pos + 1)
                if t0 >= t1:
                    ranges.append((t0, t0))
                else:
                    ranges.append((t0, t1))
        return ranges


def compute_chunk_index_scores(
    iq_chunk: np.ndarray,
    ik_cache: np.ndarray,
    row_positions: np.ndarray,
) -> np.ndarray:
    """Compute Lightning Indexer block scores for each sparse row in the chunk.

    Args:
        iq_chunk: [M, HEAD_DIM] float32 (or BF16-quantized float32) index queries.
        ik_cache: [max_seq, HEAD_DIM] float32 index keys covering `0 .. max(row_positions)`.
        row_positions: [M] int64 absolute positions for each valid row.

    Returns:
        scores: [M, max_complete] float32 where for each row with `complete_r >= 16`
                and `0 <= b < complete_r`:
                    scores[r, b] = max_{t in [b*128 .. b*128+127]} dot(iq[r], ik[t])
                and `-inf` elsewhere.
    """
    pos_arr = np.asarray(row_positions, dtype=np.int64)
    m_rows = len(pos_arr)
    if m_rows == 0:
        return np.empty((0, 0), dtype=np.float32)

    max_complete = int(np.max(pos_arr)) // BLOCK_SIZE
    scores = np.full((m_rows, max_complete), -np.inf, dtype=np.float32)
    if max_complete < SPARSE_MIN_BLOCKS:
        return scores

    # Reshape completed blocks [max_complete, 128, HEAD_DIM] once for vectorized dot products.
    ik_blocks = np.asarray(ik_cache[: max_complete * BLOCK_SIZE], dtype=np.float32).reshape(
        max_complete, BLOCK_SIZE, HEAD_DIM
    )
    iq_f32 = np.asarray(iq_chunk[:m_rows], dtype=np.float32)

    sparse_rows = [r for r in range(m_rows) if (int(pos_arr[r]) // BLOCK_SIZE) >= SPARSE_MIN_BLOCKS]
    if not sparse_rows:
        return scores

    # Compute all sparse rows against all completed blocks in chunks to keep memory small.
    for r0 in range(0, len(sparse_rows), 128):
        batch_rows = sparse_rows[r0 : r0 + 128]
        max_b = max(int(pos_arr[r]) // BLOCK_SIZE for r in batch_rows)
        # [B, max_b, 128] -> max over axis=2 -> [B, max_b]
        dots = np.einsum("rd,bkd->rbk", iq_f32[batch_rows], ik_blocks[:max_b], optimize=True)
        blk_max = np.max(dots, axis=2).astype(np.float32)
        for bi, r in enumerate(batch_rows):
            comp = int(pos_arr[r]) // BLOCK_SIZE
            scores[r, :comp] = blk_max[bi, :comp]
    return scores


def select_chunk_sparse_blocks(
    scores: np.ndarray,
    row_positions: np.ndarray,
) -> np.ndarray:
    """Select Top-15 completed blocks + mandatory current causal block per sparse row.

    Matches `k_index_topk.asm` tie-breaking: strict greater-than over ascending block IDs,
    so ties prefer smaller block IDs. Returns [M, 16] int32 (`-1` for dense rows).
    """
    pos_arr = np.asarray(row_positions, dtype=np.int64)
    m_rows = len(pos_arr)
    blocks = np.full((m_rows, SPARSE_TOPK + 1), -1, dtype=np.int32)
    for r in range(m_rows):
        comp = int(pos_arr[r]) // BLOCK_SIZE
        if comp < SPARSE_MIN_BLOCKS:
            continue
        row_sc = scores[r, :comp]
        # Stable argsort on negated scores breaks ties by ascending block index.
        order = np.argsort(-row_sc, kind="stable")[:SPARSE_TOPK]
        blocks[r, :SPARSE_TOPK] = order.astype(np.int32)
        blocks[r, SPARSE_TOPK] = comp
    return blocks


def prefill_attention_split_kv_ref(
    q_chunk: np.ndarray,
    k_cache: np.ndarray,
    v_cache: np.ndarray,
    iq_chunk: np.ndarray,
    ik_cache: np.ndarray,
    row_positions: np.ndarray,
    grid_splits: int | None = None,
    bf16_io: bool = True,
) -> tuple[np.ndarray, np.ndarray, np.ndarray, list[RowCausalSpec]]:
    """Two-stage Split-KV (split=32, max_splits=64) online-softmax + merge CPU reference.

    Args:
        q_chunk:       [M, n_q, HEAD_DIM] float32 (or BF16-quantized float32)
        k_cache:       [max_seq, HEAD_DIM] float32 (1 shared KV head per SPX rank)
        v_cache:       [max_seq, HEAD_DIM] float32
        iq_chunk:      [M, HEAD_DIM] float32
        ik_cache:      [max_seq, HEAD_DIM] float32
        row_positions: [M] int64 absolute positions for each valid row
        grid_splits:   optional shared split launch width (must be >= max_r(n_splits_r)
                       and <= MAX_SPLITS); if None, uses per-row `spec.n_splits`
        bf16_io:       if True, quantizes inputs and final output to BF16 precision

    Returns:
        (out [M, n_q, HEAD_DIM] float32, blocks [M, 16] int32,
         scores [M, max_complete] float32, specs list[RowCausalSpec])
    """
    pos_arr = np.asarray(row_positions, dtype=np.int64)
    m_rows = len(pos_arr)
    if m_rows == 0:
        n_q = q_chunk.shape[1]
        return (
            np.empty((0, n_q, HEAD_DIM), dtype=np.float32),
            np.empty((0, SPARSE_TOPK + 1), dtype=np.int32),
            np.empty((0, 0), dtype=np.float32),
            [],
        )

    specs = [RowCausalSpec.from_pos(int(p)) for p in pos_arr]
    max_pos = int(np.max(pos_arr))
    q = quantize_bf16_f32(q_chunk[:m_rows]) if bf16_io else np.asarray(q_chunk[:m_rows], dtype=np.float32)
    k = quantize_bf16_f32(k_cache[: max_pos + 1]) if bf16_io else np.asarray(k_cache[: max_pos + 1], dtype=np.float32)
    v = quantize_bf16_f32(v_cache[: max_pos + 1]) if bf16_io else np.asarray(v_cache[: max_pos + 1], dtype=np.float32)
    iq = quantize_bf16_f32(iq_chunk[:m_rows]) if bf16_io else np.asarray(iq_chunk[:m_rows], dtype=np.float32)
    ik = quantize_bf16_f32(ik_cache[: max_pos + 1]) if bf16_io else np.asarray(ik_cache[: max_pos + 1], dtype=np.float32)

    scores = compute_chunk_index_scores(iq, ik, pos_arr)
    blocks = select_chunk_sparse_blocks(scores, pos_arr)

    n_q = q.shape[1]
    out = np.zeros((m_rows, n_q, HEAD_DIM), dtype=np.float32)
    scale = np.float32(ATTN_SCALE)

    for r, spec in enumerate(specs):
        n_splits_launch = spec.n_splits if grid_splits is None else int(grid_splits)
        ranges = spec.split_ranges(blocks[r] if spec.is_sparse else None, grid_splits=n_splits_launch)

        # Stage 1: per-split online softmax partials (o_s [n_q, 128], m_s [n_q], l_s [n_q])
        part_o = np.zeros((n_splits_launch, n_q, HEAD_DIM), dtype=np.float32)
        part_m = np.full((n_splits_launch, n_q), NEG_INF_SENTINEL, dtype=np.float32)
        part_l = np.zeros((n_splits_launch, n_q), dtype=np.float32)
        qr = q[r]  # [n_q, 128]

        for s, (t0, t1) in enumerate(ranges):
            if t0 >= t1:
                # Neutral empty split: (o=0, m=-1e30f, l=0)
                continue
            # Strictly enforce causal bound on every split access
            assert t1 <= spec.pos + 1, f"Causal violation: t1={t1} > pos+1={spec.pos + 1}"
            ks = k[t0:t1]  # [L, 128]
            vs = v[t0:t1]  # [L, 128]
            logits = (qr @ ks.T) * scale  # [n_q, L]
            m_s = np.max(logits, axis=1)  # [n_q]
            p_s = np.exp(logits - m_s[:, None]).astype(np.float32)  # [n_q, L]
            part_m[s] = m_s
            part_l[s] = np.sum(p_s, axis=1, dtype=np.float32)
            part_o[s] = (p_s @ vs).astype(np.float32)

        # Stage 2: merge all splits (exact match to k_gqa_merge.asm reduction)
        acc_m = part_m[0].copy()
        acc_l = part_l[0].copy()
        acc_o = part_o[0].copy()
        for s in range(1, n_splits_launch):
            m_new = np.maximum(acc_m, part_m[s])
            alpha = np.exp(acc_m - m_new).astype(np.float32)
            beta = np.exp(part_m[s] - m_new).astype(np.float32)
            acc_o = acc_o * alpha[:, None] + part_o[s] * beta[:, None]
            acc_l = acc_l * alpha + part_l[s] * beta
            acc_m = m_new

        row_out = acc_o / acc_l[:, None]
        out[r] = quantize_bf16_f32(row_out) if bf16_io else row_out

    return out, blocks, scores, specs


def prefill_attention_monolithic_fp64_ref(
    q_chunk: np.ndarray,
    k_cache: np.ndarray,
    v_cache: np.ndarray,
    iq_chunk: np.ndarray,
    ik_cache: np.ndarray,
    row_positions: np.ndarray,
    bf16_io: bool = True,
) -> tuple[np.ndarray, np.ndarray]:
    """Independent unsplit FP64 single-pass reference (no splits, no online merge)."""
    pos_arr = np.asarray(row_positions, dtype=np.int64)
    m_rows = len(pos_arr)
    n_q = q_chunk.shape[1]
    if m_rows == 0:
        return np.empty((0, n_q, HEAD_DIM), dtype=np.float32), np.empty((0, SPARSE_TOPK + 1), dtype=np.int32)

    max_pos = int(np.max(pos_arr))
    q = quantize_bf16_f32(q_chunk[:m_rows]) if bf16_io else np.asarray(q_chunk[:m_rows], dtype=np.float32)
    k = quantize_bf16_f32(k_cache[: max_pos + 1]) if bf16_io else np.asarray(k_cache[: max_pos + 1], dtype=np.float32)
    v = quantize_bf16_f32(v_cache[: max_pos + 1]) if bf16_io else np.asarray(v_cache[: max_pos + 1], dtype=np.float32)
    iq = quantize_bf16_f32(iq_chunk[:m_rows]) if bf16_io else np.asarray(iq_chunk[:m_rows], dtype=np.float32)
    ik = quantize_bf16_f32(ik_cache[: max_pos + 1]) if bf16_io else np.asarray(ik_cache[: max_pos + 1], dtype=np.float32)

    scores = compute_chunk_index_scores(iq, ik, pos_arr)
    blocks = select_chunk_sparse_blocks(scores, pos_arr)

    out = np.zeros((m_rows, n_q, HEAD_DIM), dtype=np.float32)
    scale64 = 1.0 / math.sqrt(HEAD_DIM)
    for r, pos in enumerate(pos_arr):
        p = int(pos)
        comp = p // BLOCK_SIZE
        if comp < SPARSE_MIN_BLOCKS:
            idx = np.arange(0, p + 1, dtype=np.int64)
        else:
            parts = [np.arange(int(blocks[r, i]) * BLOCK_SIZE, (int(blocks[r, i]) + 1) * BLOCK_SIZE, dtype=np.int64)
                     for i in range(SPARSE_TOPK)]
            parts.append(np.arange(comp * BLOCK_SIZE, p + 1, dtype=np.int64))
            idx = np.concatenate(parts)
        q64 = q[r].astype(np.float64)
        k64 = k[idx].astype(np.float64)
        v64 = v[idx].astype(np.float64)
        logits = (q64 @ k64.T) * scale64
        logits -= np.max(logits, axis=1, keepdims=True)
        probs = np.exp(logits)
        probs /= np.sum(probs, axis=1, keepdims=True)
        row_out = (probs @ v64).astype(np.float32)
        out[r] = quantize_bf16_f32(row_out) if bf16_io else row_out

    return out, blocks


def run_chunked_sequence_ref(
    q_all: np.ndarray,
    k_all: np.ndarray,
    v_all: np.ndarray,
    iq_all: np.ndarray,
    ik_all: np.ndarray,
    chunk_sizes: list[int],
    prefix_len: int = 0,
    bf16_io: bool = True,
    use_shared_grid_splits: bool = True,
) -> tuple[np.ndarray, np.ndarray]:
    """Run a sequence starting from cached `prefix_len` across arbitrary chunk sizes.

    Simulates prefix-cache hits (including unaligned `prefix_len`) followed by chunked
    prefill (e.g. 1024-row chunks + partial last chunk), enforcing that KV/IK for future
    chunks are poisoned with NaN until that chunk is written to cache!
    """
    total_len = q_all.shape[0]
    n_q = q_all.shape[1]
    assert prefix_len + sum(chunk_sizes) == total_len

    # Poison future KV/IK cache slots with NaN to prove zero future-chunk leakage.
    k_cache = np.full_like(k_all, np.nan, dtype=np.float32)
    v_cache = np.full_like(v_all, np.nan, dtype=np.float32)
    ik_cache = np.full_like(ik_all, np.nan, dtype=np.float32)
    if prefix_len > 0:
        k_cache[:prefix_len] = k_all[:prefix_len]
        v_cache[:prefix_len] = v_all[:prefix_len]
        ik_cache[:prefix_len] = ik_all[:prefix_len]

    out_parts = []
    blk_parts = []
    cur = prefix_len
    for sz in chunk_sizes:
        assert 1 <= sz <= CHUNK_MAX_ROWS
        end = cur + sz
        # Scatter this chunk's KV and IK into cache before attention
        k_cache[cur:end] = k_all[cur:end]
        v_cache[cur:end] = v_all[cur:end]
        ik_cache[cur:end] = ik_all[cur:end]

        row_pos = np.arange(cur, end, dtype=np.int64)
        grid_sp = max(RowCausalSpec.from_pos(int(p)).n_splits for p in row_pos) if use_shared_grid_splits else None
        out_c, blk_c, _, _ = prefill_attention_split_kv_ref(
            q_all[cur:end], k_cache, v_cache, iq_all[cur:end], ik_cache, row_pos,
            grid_splits=grid_sp, bf16_io=bf16_io,
        )
        out_parts.append(out_c)
        blk_parts.append(blk_c)
        cur = end

    return np.concatenate(out_parts, axis=0), np.concatenate(blk_parts, axis=0)
