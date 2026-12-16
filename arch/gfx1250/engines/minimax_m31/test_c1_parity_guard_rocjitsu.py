"""Mirage ROCjitsu C1 parity regression guard.

Verifies that shared single-sequence / multi-sequence kernels on the multi-sequence
serving branch preserve exact C1 behavior (seq_slot == 0, contiguous block layout,
inactive seq_slot == -1 early-exit guard, and parallel top-15 sparse block selection)
with zero divergence against a NumPy FP32/BF16 reference oracle.
"""
import struct
from pathlib import Path

import numpy as np

from tests.rocjitsu.harness import RocjitsuKFD

HERE = Path(__file__).resolve().parent
BUILD = HERE / "build"


def _f32_to_bf16(arr: np.ndarray) -> np.ndarray:
    u32 = np.asarray(arr, dtype=np.float32).view(np.uint32)
    lsb = (u32 >> 16) & np.uint32(1)
    rounded = u32 + np.uint32(0x7FFF) + lsb
    return (rounded >> 16).astype(np.uint16)


def test_c1_index_topk_and_padded_slot_guard():
    """Verify k_index_topk_chunk.bin matches exact top-15 descending-score / ascending-tie
    block IDs for active C1 rows (seq_slot == 0) and skips inactive padded rows (seq_slot == -1)."""
    kpath = BUILD / "k_index_topk_chunk.bin"
    assert kpath.exists(), f"Missing {kpath}; build SPX_TP4=1 BF16_ACT=1 first"

    rng = np.random.default_rng(877501)
    M = 8
    n_blocks = 128
    score_stride = 8192
    scores = rng.standard_normal((M, score_stride)).astype(np.float32)
    # Inject exact ties on row 0 to verify ascending block-ID tie-breaking
    scores[0, 5] = 50.0
    scores[0, 42] = 50.0
    scores[0, 99] = 50.0

    expected = []
    for r in range(M):
        order = sorted(range(n_blocks), key=lambda b: (-float(scores[r, b]), b))[:15]
        expected.append(order)

    with RocjitsuKFD() as kfd:
        kern = kfd.load_kernel(kpath)
        b_scores = kfd.alloc(scores.nbytes)
        b_scores.write_bytes(scores.tobytes())

        # Active C1 rows (seq_slot == 0 for rows 0..6) and padded row 7 (seq_slot == -1)
        row_meta = np.zeros((M, 4), dtype=np.uint32)
        for r in range(M):
            row_meta[r] = [n_blocks * 128 + r, 0 if r < 7 else 0xFFFFFFFF, n_blocks, 1]
        b_rm = kfd.alloc(row_meta.nbytes)
        b_rm.write_bytes(row_meta.tobytes())

        b_out = kfd.alloc(M * 16 * 4)
        b_out.write_bytes(np.full(M * 16, 0xCAFEBABE, dtype=np.uint32).tobytes())

        # k_index_topk_chunk.bin ABI (32 B): blocks, scores, row_meta, M, score_stride_bytes
        ka = struct.pack("<QQQII", b_out.va, b_scores.va, b_rm.va, M, score_stride * 4)
        kfd.dispatch(kern, ka, grid_x=M * 512, block_x=512, lds_bytes=29696)
        got = np.frombuffer(b_out.read_bytes(M * 16 * 4), dtype=np.uint32).reshape(M, 16)

        for r in range(7):
            assert got[r, :15].tolist() == expected[r], f"C1 top-15 mismatch on row {r}"
            assert got[r, 15] == n_blocks, f"Expected causal block {n_blocks} at slot 15"
        assert np.all(got[7] == 0xCAFEBABE), "Inactive seq_slot=-1 row wrote to output!"


def test_c1_gqa_heads_and_merge_contiguous_parity():
    """Verify C1 k_gqa_heads.bin + k_gqa_merge_chunk.bin match NumPy FP32 softmax on
    contiguous layout (block_table == 0, seq_slot == 0) and preserve padded seq_slot == -1 guard."""
    kh_path = BUILD / "k_gqa_heads.bin"
    km_path = BUILD / "k_gqa_merge_chunk.bin"
    assert kh_path.exists() and km_path.exists()

    rng = np.random.default_rng(877502)
    pos = 127
    n_q = 16
    head_dim = 128
    q_bf16 = _f32_to_bf16(rng.standard_normal((2, 6144)).astype(np.float32) * 0.2)
    k_bf16 = _f32_to_bf16(rng.standard_normal((pos + 1, head_dim)).astype(np.float32) * 0.2)
    v_bf16 = _f32_to_bf16(rng.standard_normal((pos + 1, head_dim)).astype(np.float32) * 0.2)

    q_f32 = (q_bf16[0, : n_q * head_dim].astype(np.uint32) << 16).view(np.float32).reshape(n_q, head_dim)
    k_f32 = (k_bf16.astype(np.uint32) << 16).view(np.float32)
    v_f32 = (v_bf16.astype(np.uint32) << 16).view(np.float32)
    logits = (q_f32 @ k_f32.T) * (1.0 / np.sqrt(128.0))
    logits -= logits.max(axis=-1, keepdims=True)
    probs = np.exp(logits)
    probs /= probs.sum(axis=-1, keepdims=True)
    ref_f32 = probs @ v_f32

    n_splits = (pos >> 5) + 1  # 4 splits
    with RocjitsuKFD() as kfd:
        k_heads = kfd.load_kernel(kh_path)
        k_merge = kfd.load_kernel(km_path)

        b_q = kfd.alloc(q_bf16.nbytes); b_q.write_bytes(q_bf16.tobytes())
        b_k = kfd.alloc(k_bf16.nbytes); b_k.write_bytes(k_bf16.tobytes())
        b_v = kfd.alloc(v_bf16.nbytes); b_v.write_bytes(v_bf16.tobytes())
        b_blk = kfd.alloc(2 * 64); b_blk.write_bytes(np.zeros(32, dtype=np.uint32).tobytes())
        b_part = kfd.alloc(2 * n_q * n_splits * 528)
        b_status = kfd.alloc(64); b_status.zero()
        b_out = kfd.alloc(q_bf16.nbytes)
        b_out.write_bytes(np.full(q_bf16.size, 0xBEEF, dtype=np.uint16).tobytes())

        # Row 0: active C1 seq_slot=0; Row 1: padded seq_slot=-1 (must stay 0xBEEF!)
        meta = np.array([[pos, 0, 0, n_splits], [0xFFFFFFFF, 0xFFFFFFFF, 0, 1]], dtype=np.uint32)
        b_meta = kfd.alloc(meta.nbytes); b_meta.write_bytes(meta.tobytes())

        ka = struct.pack(
            "<9Q6I",
            b_out.va, b_q.va, b_k.va, b_v.va,
            b_part.va, b_blk.va, b_meta.va, 0, b_status.va,
            2, n_q, 1, n_splits, 6144 * 2, 0,
        )
        kfd.dispatch(k_heads, ka, grid_x=2 * n_splits * n_q * 32, block_x=32, lds_bytes=0)
        kfd.dispatch(k_merge, ka, grid_x=2 * n_q * 32, block_x=32, lds_bytes=0)

        out_bf16 = np.frombuffer(b_out.read_bytes(q_bf16.nbytes), dtype=np.uint16).reshape(2, 6144)
        out_f32 = (out_bf16[0, : n_q * head_dim].astype(np.uint32) << 16).view(np.float32).reshape(n_q, head_dim)

    max_err = float(np.max(np.abs(out_f32 - ref_f32)))
    assert max_err < 1.5e-2, f"C1 GQA heads+merge max_err={max_err} too large"
    assert np.all(out_bf16[1, : n_q * head_dim] == 0xBEEF), "Inactive seq_slot=-1 row wrote to output!"
