"""Mirage ROCjitsu CPU verification for C1 prefix-cache FP8 E4M3 index-K kernels."""

import os
import struct
from pathlib import Path

import numpy as np
import pytest

from tests.rocjitsu.harness import RocjitsuKFD

HERE = Path(__file__).resolve().parent
BUILD = HERE / "build"


def _fp8_enabled() -> bool:
    flag = BUILD / ".fp8_index_k"
    return flag.exists() and flag.read_text().strip() == "1"


def _build_e4m3_lut() -> np.ndarray:
    lut = np.zeros(256, dtype=np.float32)
    for i in range(256):
        s = -1.0 if (i & 0x80) else 1.0
        e = (i >> 3) & 0xF
        m = i & 0x7
        if e == 15 and m == 7:
            lut[i] = np.nan
        elif e == 0:
            lut[i] = s * (m / 512.0)
        else:
            lut[i] = s * (1.0 + m / 8.0) * (2.0 ** (e - 7))
    return lut


E4M3_LUT = _build_e4m3_lut()


@pytest.fixture(scope="module")
def kfd():
    if "librocjitsu" not in os.environ.get("LD_PRELOAD", ""):
        pytest.skip("Run inside `mirage run --in-process --profile mi450x`")
    if not _fp8_enabled():
        pytest.skip("Build with FP8_INDEX_K=1 first")
    with RocjitsuKFD(expected_arch="gfx1250") as emu:
        yield emu


def test_c1_prefix_copy_3plane_fp8_ik_60_layers(kfd):
    """Verify k_prefix_copy copies 256 B/tok K/V and 128 B/tok FP8 IK (half layer stride) across 60 layers."""
    k = kfd.load_kernel(BUILD / "k_prefix_copy.bin")
    rng = np.random.default_rng(909)

    n_layers = 60
    n_slots = 2
    slot_tokens = 300  # small multi-slot pool per layer
    kv_slot_b = slot_tokens * 256
    kv_layer_stride_b = n_slots * kv_slot_b
    ik_slot_b = slot_tokens * 128
    ik_layer_stride_b = n_slots * ik_slot_b
    assert ik_layer_stride_b * 2 == kv_layer_stride_b

    k_pool = rng.integers(0, 65535, size=(n_layers, n_slots, slot_tokens, 128), dtype=np.uint16)
    v_pool = rng.integers(0, 65535, size=(n_layers, n_slots, slot_tokens, 128), dtype=np.uint16)
    ik_pool = rng.integers(0, 255, size=(n_layers, n_slots, slot_tokens, 128), dtype=np.uint8)

    b_k = kfd.alloc(k_pool.nbytes); b_k.write_array(k_pool)
    b_v = kfd.alloc(v_pool.nbytes); b_v.write_array(v_pool)
    b_ik = kfd.alloc(ik_pool.nbytes); b_ik.write_array(ik_pool)

    # Copy non-128-aligned 197 tokens from slot 0 -> slot 1 with chunk_rows=64 (4 chunks)
    total_rows = 197
    chunk_rows = 64
    n_chunks = (total_rows + chunk_rows - 1) // chunk_rows
    ka = struct.pack(
        "<7Q6I",
        b_k.va + 0 * kv_slot_b, b_k.va + 1 * kv_slot_b,
        b_v.va + 0 * kv_slot_b, b_v.va + 1 * kv_slot_b,
        b_ik.va + 0 * ik_slot_b, b_ik.va + 1 * ik_slot_b,
        kv_layer_stride_b,
        n_chunks, n_layers, 0, total_rows, chunk_rows, 0,
    )
    kfd.dispatch(k, ka, grid_x=n_chunks * n_layers * 32, block_x=32, lds_bytes=0)

    out_k = b_k.read_array(np.uint16, k_pool.size).reshape(k_pool.shape)
    out_v = b_v.read_array(np.uint16, v_pool.size).reshape(v_pool.shape)
    out_ik = b_ik.read_array(np.uint8, ik_pool.size).reshape(ik_pool.shape)

    ref_k = k_pool.copy(); ref_k[:, 1, :total_rows, :] = k_pool[:, 0, :total_rows, :]
    ref_v = v_pool.copy(); ref_v[:, 1, :total_rows, :] = v_pool[:, 0, :total_rows, :]
    ref_ik = ik_pool.copy(); ref_ik[:, 1, :total_rows, :] = ik_pool[:, 0, :total_rows, :]
    np.testing.assert_array_equal(out_k, ref_k)
    np.testing.assert_array_equal(out_v, ref_v)
    np.testing.assert_array_equal(out_ik, ref_ik)


def test_c1_prefix_copy_2plane_and_1plane_unchanged(kfd):
    """Verify 2-plane (draft KV) and 1-plane (aux ring) paths remain exact 256 B/row under FP8_INDEX_K=1."""
    k = kfd.load_kernel(BUILD / "k_prefix_copy.bin")
    rng = np.random.default_rng(910)

    # 2-plane (5 layers, 256 B/row)
    n_layers, rows = 5, 133
    stride_b = 200 * 256
    s0 = rng.integers(0, 255, size=(n_layers, 200, 256), dtype=np.uint8)
    d0 = rng.integers(0, 255, size=(n_layers, 200, 256), dtype=np.uint8)
    s1 = rng.integers(0, 255, size=(n_layers, 200, 256), dtype=np.uint8)
    d1 = rng.integers(0, 255, size=(n_layers, 200, 256), dtype=np.uint8)
    bs0 = kfd.alloc(s0.nbytes); bs0.write_array(s0)
    bd0 = kfd.alloc(d0.nbytes); bd0.write_array(d0)
    bs1 = kfd.alloc(s1.nbytes); bs1.write_array(s1)
    bd1 = kfd.alloc(d1.nbytes); bd1.write_array(d1)
    n_chunks = (rows + 63) // 64
    ka2 = struct.pack("<7Q6I", bs0.va, bd0.va, bs1.va, bd1.va, 0, 0, stride_b, n_chunks, n_layers, 7, rows, 64, 0)
    kfd.dispatch(k, ka2, grid_x=n_chunks * n_layers * 32, block_x=32, lds_bytes=0)
    ref0 = d0.copy(); ref0[:, 7:7 + rows, :] = s0[:, 7:7 + rows, :]
    ref1 = d1.copy(); ref1[:, 7:7 + rows, :] = s1[:, 7:7 + rows, :]
    np.testing.assert_array_equal(bd0.read_array(np.uint8, d0.size).reshape(d0.shape), ref0)
    np.testing.assert_array_equal(bd1.read_array(np.uint8, d1.size).reshape(d1.shape), ref1)

    # 1-plane (1 layer, 256 B/row)
    d0.fill(0x5A)
    bd0.write_array(d0)
    ka1 = struct.pack("<7Q6I", bs0.va, bd0.va, 0, 0, 0, 0, stride_b, n_chunks, 1, 13, rows, 64, 0)
    kfd.dispatch(k, ka1, grid_x=n_chunks * 32, block_x=32, lds_bytes=0)
    ref_1p = d0.copy(); ref_1p[0, 13:13 + rows, :] = s0[0, 13:13 + rows, :]
    np.testing.assert_array_equal(bd0.read_array(np.uint8, d0.size).reshape(d0.shape), ref_1p)


@pytest.mark.parametrize("mode", ["c1_scalar", "c1_prefill8", "chunk_wmma"])
def test_c1_fp8_index_score(kfd, mode):
    """Verify C1 scalar, prefill-8, and chunk-wmma FP8 16x16x64 index score kernels."""
    rng = np.random.default_rng(4242 + len(mode))
    pool = np.concatenate([np.arange(0, 100, dtype=np.uint8), np.arange(128, 228, dtype=np.uint8)])
    n_blocks, iq_stride, score_stride = 20, 12288, 32768

    if mode == "chunk_wmma":
        k = kfd.load_kernel(BUILD / "k_index_score_wmma.bin")
        M = 40
        iq_u8 = rng.choice(pool, size=(M, 128))
        ik_u8 = rng.choice(pool, size=(n_blocks, 128, 128))
        iq_pad = np.zeros((M, iq_stride), dtype=np.uint8); iq_pad[:, :128] = iq_u8
        meta = np.array([[n_blocks * 128 + r, 0, n_blocks, 0] for r in range(M)], dtype=np.uint32)
        b_iq = kfd.alloc(iq_pad.nbytes); b_iq.write_array(iq_pad)
        b_ik = kfd.alloc(ik_u8.nbytes); b_ik.write_array(ik_u8)
        b_sc = kfd.alloc(M * score_stride); b_sc.write_array(np.full(M * 8192, -999.0, np.float32))
        b_rm = kfd.alloc(meta.nbytes); b_rm.write_array(meta)
        ka = struct.pack("<5Q5I4x", b_iq.va, b_ik.va, b_sc.va, b_rm.va, 0, M, iq_stride, score_stride, n_blocks, 0)
        kfd.dispatch(k, ka, grid_x=((M + 31) // 32) * n_blocks * 256, block_x=256, lds_bytes=1024)
        got = b_sc.read_array(np.float32, M * 8192).reshape(M, 8192)[:, :n_blocks]
        ref = (E4M3_LUT[iq_u8] @ E4M3_LUT[ik_u8].reshape(-1, 128).T).reshape(M, n_blocks, 128).max(axis=-1)
        np.testing.assert_allclose(got, ref, rtol=1e-4, atol=1e-3)
    else:
        k = kfd.load_kernel(BUILD / ("k_index_score.bin" if mode == "c1_scalar" else "k_index_score_prefill.bin"))
        M = 1 if mode == "c1_scalar" else 8
        pos = n_blocks * 128 + 3 if M == 1 else n_blocks * 128 - 4
        iq_u8 = rng.choice(pool, size=(M, 128))
        ik_u8 = rng.choice(pool, size=(n_blocks, 128, 128))
        iq_pad = np.zeros((M, iq_stride), dtype=np.uint8); iq_pad[:, :128] = iq_u8
        b_iq = kfd.alloc(iq_pad.nbytes); b_iq.write_array(iq_pad)
        b_ik = kfd.alloc(ik_u8.nbytes); b_ik.write_array(ik_u8)
        b_sc = kfd.alloc(M * score_stride); b_sc.write_array(np.full(M * 8192, -999.0, np.float32))
        ka = bytearray(88)
        struct.pack_into("<I", ka, 32, pos)
        struct.pack_into("<3Q", ka, 64, b_iq.va, b_ik.va, b_sc.va)
        kfd.dispatch(k, bytes(ka), grid_x=n_blocks * 256, block_x=256, lds_bytes=512)
        got = b_sc.read_array(np.float32, M * 8192).reshape(M, 8192)
        ref = (E4M3_LUT[iq_u8] @ E4M3_LUT[ik_u8].reshape(-1, 128).T).reshape(M, n_blocks, 128).max(axis=-1)
        for r in range(M):
            sb = (pos + r) // 128
            np.testing.assert_allclose(got[r, :sb], ref[r, :sb], rtol=1e-4, atol=1e-3)
            assert got[r, sb] == -999.0
