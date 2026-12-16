"""Run SPX sparse attention in the CPU ROCjitsu emulator with wait checking."""

import os
import struct
from pathlib import Path

import numpy as np
import pytest

from tests.rocjitsu.harness import RocjitsuKFD

BUILD = Path(__file__).resolve().parent / "build"


@pytest.fixture(scope="module")
def emulator():
    if "librocjitsu" not in os.environ.get("LD_PRELOAD", ""):
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")
    if not (BUILD / ".spx_tp4").exists() or (BUILD / ".spx_tp4").read_text().strip() != "1":
        pytest.skip("Build with SPX_TP4=1")
    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        yield kfd


def unpack(x):
    return (x.astype(np.uint32) << 16).view(np.float32) if x.dtype == np.uint16 else x


@pytest.mark.parametrize("rows", [1, 8])
@pytest.mark.parametrize("chunk_gqa", [False, True])
def test_sparse_transition(emulator, rows, chunk_gqa):
    """Compare cold, forward and backward transitions with a direct NumPy oracle."""
    kfd = emulator
    bf16 = (BUILD / ".bf16_act").read_text().strip() == "1"
    if chunk_gqa and not (
        bf16 and (BUILD / ".chunk_gqa").exists() and (BUILD / ".chunk_gqa").read_text().strip() == "1"
    ):
        pytest.skip("Build with SPX_TP4=1 CHUNK_GQA=1")
    dtype = np.dtype(np.uint16 if bf16 else np.float32)
    rng = np.random.default_rng(42)

    def upload(shape):
        x = rng.standard_normal(shape).astype(np.float32)
        if bf16:
            x = (x.view(np.uint32) >> 16).astype(np.uint16)
        buf = kfd.alloc(x.nbytes)
        buf.write_array(x)
        return buf, unpack(x)

    q, qr = upload((rows, 6144))
    k, kr = upload((2176, 128))
    v, vr = upload((2176, 128))
    iq, iqr = upload((rows, 6144))
    ik, ikr = upload((2176, 128))
    out = kfd.alloc(rows * 6144 * dtype.itemsize)
    partial = kfd.alloc(rows * 64 * 16 * 528)
    scores = kfd.alloc(rows * 8192 * 4)
    ids = kfd.alloc(rows * 16 * 4)
    status = kfd.alloc(4)
    status.zero()
    suffix = "_prefill" if rows == 8 else ""
    score, select, decode, merge = [
        kfd.load_kernel(BUILD / f"k_{name}{suffix}.bin")
        for name in ("index_score", "index_topk", "gqa_decode", "gqa_merge")
    ]
    if chunk_gqa:
        decode = kfd.load_kernel(BUILD / "k_gqa_chunk.bin")
        merge = kfd.load_kernel(BUILD / "k_gqa_merge_chunk.bin")
        meta = kfd.alloc(rows * 16)
    # Reuse the same argument storage and partials on both sides of position 2048.
    for pos in [2048 - rows, 2048, 2080, 2176 - rows, 2048 - rows]:
        completed = pos // 128
        splits = pos // 32 + 1 if completed < 16 else 61 + pos % 128 // 32
        args = struct.pack(
            "<4Q4I6Q",
            out.va,
            q.va,
            k.va,
            v.va,
            pos,
            16,
            1,
            splits,
            partial.va,
            ids.va,
            iq.va,
            ik.va,
            scores.va,
            status.va,
        )
        groups = completed if completed >= 16 else 1
        kfd.dispatch(score, args, grid_x=rows * groups * 256, block_x=256, lds_bytes=32)
        kfd.dispatch(select, args, grid_x=rows * 256, block_x=256, lds_bytes=64)
        if chunk_gqa:
            meta.write_array(np.array([[pos + r, 0, completed, splits] for r in range(rows)], dtype=np.uint32))
            args = struct.pack(
                "<9Q6I",
                out.va,
                q.va,
                k.va,
                v.va,
                partial.va,
                ids.va,
                meta.va,
                0,
                status.va,
                8,
                16,
                1,
                splits,
                6144 * 2,
                0,
            )
        kfd.dispatch(decode, args, grid_x=rows * splits * 16 * 32, block_x=32)
        kfd.dispatch(merge, args, grid_x=rows * 16 * 32, block_x=32)
        assert status.read_array(np.uint32, 1)[0] == 0
        result = unpack(out.read_array(dtype, rows * 6144)).reshape(rows, -1)
        for row in range(rows):
            idx = np.arange(pos + row + 1)
            if completed >= 16:
                ref = (ikr[:2048] @ iqr[row, :128]).reshape(16, 128).max(1)
                got = scores.read_array(np.float32, rows * 8192).reshape(rows, -1)
                np.testing.assert_allclose(got[row, :16], ref, atol=1e-4)
                expected = np.r_[np.argsort(-ref)[:15], 16]
                np.testing.assert_array_equal(ids.read_array(np.uint32, rows * 16).reshape(rows, -1)[row], expected)
                idx = idx[np.isin(idx // 128, expected)]
            z = qr[row, :2048].reshape(16, 128).astype(np.float64) @ kr[idx].T / np.sqrt(128)
            prob = np.exp(z - z.max(axis=1, keepdims=True))
            ref = prob @ vr[idx] / prob.sum(axis=1, keepdims=True)
            err = np.linalg.norm(ref.ravel() - result[row, :2048]) / np.linalg.norm(ref)
            assert err < (0.003 if bf16 else 1e-5)
