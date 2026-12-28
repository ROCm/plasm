#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""CPU-executable rocjitsu unit tests for CDNA4 (gfx950 / MI355X) kernels.

Run directly via:
    python3 tests/rocjitsu/run_rocjitsu_test.py --arch gfx950
or inside a mirage session:
    mirage run --in-process --profile mi350x --cpu-thread-budget 2 -- \
        pytest -v tests/rocjitsu/test_gfx950_kernels.py
"""

from __future__ import annotations

import struct
from pathlib import Path

import numpy as np
import pytest

from tests.rocjitsu.harness import (
    REPO_ROOT,
    RocjitsuKFD,
    assemble_nasm,
    in_mirage_session,
    verify_objdump,
)

pytestmark = pytest.mark.skipif(
    not in_mirage_session(),
    reason="Must run inside `mirage run --in-process --profile mi350x` (use run_rocjitsu_test.py)",
)


def _fp64_rmsnorm(x: np.ndarray, w: np.ndarray, eps: float) -> np.ndarray:
    x64 = x.astype(np.float64)
    w64 = w.astype(np.float64)
    inv_rms = 1.0 / np.sqrt(np.mean(x64 * x64, axis=-1, keepdims=True) + float(eps))
    return (x64 * inv_rms * w64).astype(np.float64)


def test_gfx950_k_smoke(tmp_path: Path) -> None:
    """Assemble and execute arch/gfx950/tests/smoke/k_smoke.asm across 2 workgroups (512 work-items)."""
    asm = REPO_ROOT / "arch/gfx950/tests/smoke/k_smoke.asm"
    bin_path = assemble_nasm(asm, out_bin=tmp_path / "k_smoke_gfx950.bin")
    verify_objdump(bin_path, arch="gfx950", skip_desc=256)

    grid_x = 512
    block_x = 256
    base_val = 42

    with RocjitsuKFD(expected_arch="gfx950") as kfd:
        kbuf = kfd.load_kernel(bin_path)
        out_buf = kfd.alloc(grid_x * 4)
        kernarg = struct.pack("<QI", out_buf.va, base_val)
        dt_ms = kfd.dispatch(kbuf, kernarg, grid_x=grid_x, block_x=block_x)
        got = out_buf.read_array(np.uint32, grid_x)

    expected = np.arange(grid_x, dtype=np.uint32) * np.uint32(3) + np.uint32(base_val)
    np.testing.assert_array_equal(got, expected)
    print(f"[gfx950 k_smoke] PASS ({grid_x} items, {dt_ms:.2f} ms)")


def test_gfx950_rmsnorm_vs_fp64(tmp_path: Path) -> None:
    """Assemble and execute arch/gfx950/engines/dense/k_rmsnorm.asm vs FP64 NumPy reference."""
    asm = REPO_ROOT / "arch/gfx950/engines/dense/k_rmsnorm.asm"
    bin_path = assemble_nasm(asm, out_bin=tmp_path / "k_rmsnorm_gfx950.bin")
    verify_objdump(bin_path, arch="gfx950", skip_desc=256)

    rng = np.random.default_rng(12345)
    dim = 1024
    eps = 1e-6
    x = rng.standard_normal(dim).astype(np.float32)
    w = (1.0 + 0.25 * rng.standard_normal(dim)).astype(np.float32)
    ref64 = _fp64_rmsnorm(x, w, eps)

    with RocjitsuKFD(expected_arch="gfx950") as kfd:
        kbuf = kfd.load_kernel(bin_path)
        out_buf = kfd.alloc(dim * 4)
        x_buf = kfd.alloc(dim * 4)
        w_buf = kfd.alloc(dim * 4)
        x_buf.write_array(x)
        w_buf.write_array(w)

        kernarg = struct.pack("<QQQIf", out_buf.va, x_buf.va, w_buf.va, dim, eps)
        dt_ms = kfd.dispatch(kbuf, kernarg, grid_x=256, block_x=256, lds_bytes=1024)
        got = out_buf.read_array(np.float32, dim)

    max_abs = float(np.max(np.abs(got.astype(np.float64) - ref64)))
    assert np.all(np.isfinite(got)), "Non-finite values in gfx950 rmsnorm output"
    assert max_abs < 1e-5, f"gfx950 rmsnorm max_abs_err={max_abs:.3e} >= 1e-5"
    print(f"[gfx950 k_rmsnorm] PASS (dim={dim}, max_abs_err={max_abs:.3e}, {dt_ms:.2f} ms)")


def _dflash(kfd, tmp_path, op):
    asm = REPO_ROOT / "arch/gfx950/engines/qwen4/kernels" / f"k_df_{op}.asm"
    path = assemble_nasm(asm, out_bin=tmp_path / f"{op}.bin")
    verify_objdump(path, arch="gfx950", skip_desc=256)
    return kfd.load_kernel(path)


def _input(kfd, data):
    buf = kfd.alloc(data.nbytes)
    buf.write_array(data)
    return buf


def test_gfx950_df_topk(tmp_path: Path):
    # A partial final group, tied maxima, and a winning index in each group.
    values = np.arange(4133, dtype=np.float32) % 67
    values[[3, 4000, 4111]] = 90
    with RocjitsuKFD(expected_arch="gfx950") as kfd:
        src = _input(kfd, values)
        val, idx = kfd.alloc(128), kfd.alloc(128)
        args = struct.pack("<4Q4I", val.va, idx.va, src.va, 0, len(values), len(values), 2, 32)
        kfd.dispatch(_dflash(kfd, tmp_path, "topk16"), args, grid_x=512, block_x=256, lds_bytes=64)
        order = np.concatenate(
            [base + np.argsort(-values[base : base + 4096], kind="stable")[:16] for base in (0, 4096)]
        )
        np.testing.assert_array_equal(idx.read_array(np.uint32, 32), order)
        np.testing.assert_array_equal(val.read_array(np.float32, 32), values[order])
        out, ids = kfd.alloc(64), kfd.alloc(64)
        args = struct.pack("<4Q4I", out.va, ids.va, val.va, idx.va, 2, 32, 16, 0)
        kfd.dispatch(_dflash(kfd, tmp_path, "topk16_merge"), args, grid_x=64, block_x=64)
        best = np.argsort(-values, kind="stable")[:16]
        np.testing.assert_array_equal(ids.read_array(np.uint32, 16), best)
        np.testing.assert_array_equal(out.read_array(np.float32, 16), values[best])


def test_gfx950_df_norm(tmp_path: Path):
    # Without convolution, the row is unchanged. This input has mean square 1
    # and each quantization block sums to zero.
    row = np.tile(np.array([1, -1], dtype=np.float32), 1024)
    weights = np.full(2048, 0.5, dtype=np.float32)
    expected = _fp64_rmsnorm(row, weights, 1e-6)
    with RocjitsuKFD(expected_arch="gfx950") as kfd:
        src = _input(kfd, row)
        w = _input(kfd, weights)
        h, out, quant = kfd.alloc(8192), kfd.alloc(8192), kfd.alloc(2560)
        args = struct.pack("<8QIIQ", h.va, quant.va, w.va, 0, 0, 0, src.va, src.va, 0, 0, out.va)
        kfd.dispatch(_dflash(kfd, tmp_path, "norm"), args, grid_x=256, block_x=256, lds_bytes=16)
        np.testing.assert_array_equal(h.read_array(np.float32, 2048), row)
        np.testing.assert_allclose(out.read_array(np.float32, 2048), expected, rtol=2e-6)
        blocks = quant.read_array(np.int8, 2560).reshape(64, 40)
        np.testing.assert_array_equal(blocks[:, 8:].ravel(), 127 * row)
        header = blocks[:, :8].copy().view(np.float32)
        np.testing.assert_allclose(header[:, 0], expected[0] / 127, rtol=2e-6)
        np.testing.assert_array_equal(header[:, 1], 0)


def test_gfx950_df_select(tmp_path: Path):
    # Identity prediction codebook and cyclic successor give an exact walk
    # with one nonzero product per step, including the transition 15 -> 0.
    pred = np.eye(16, 256, dtype=np.uint16) * 0x3F80
    succ = np.roll(pred, 1, axis=0)
    with RocjitsuKFD(expected_arch="gfx950") as kfd:
        data = [
            np.array([13], np.uint32),
            np.ones((8, 256), np.float32),
            np.tile(np.arange(16, dtype=np.uint32), (7, 1)),
            np.zeros((7, 16), np.float32),
            pred,
            succ,
        ]
        inp = [_input(kfd, d) for d in data]
        out = kfd.alloc(32)
        args = struct.pack("<7QII", out.va, *(b.va for b in inp), 16, 0)
        kfd.dispatch(_dflash(kfd, tmp_path, "select"), args, grid_x=64, block_x=64, lds_bytes=124992)
        np.testing.assert_array_equal(out.read_array(np.uint32, 8), np.arange(13, 21) % 16)
