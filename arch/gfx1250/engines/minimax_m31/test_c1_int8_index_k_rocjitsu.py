"""Mirage ROCjitsu bit-exact verification for C1 INT8 index-K kernels and k_prefix_copy."""

import os
import struct
from pathlib import Path

import numpy as np
import pytest

from tests.rocjitsu.harness import RocjitsuKFD

HERE = Path(__file__).resolve().parent
BUILD = HERE / "build"
IK_PAGE_BYTES = 16896


def _require_int8_rocjitsu():
    if os.environ.get("MIRAGE_SESSION_ID") is None and "librocjitsu" not in os.environ.get("LD_PRELOAD", ""):
        pytest.skip("Requires in-process Mirage ROCjitsu emulator")
    flag = BUILD / ".int8_index_k"
    if not flag.exists() or flag.read_text().strip() != "1":
        pytest.skip("Build with INT8_INDEX_K=1")


def _f32_to_bf16(x: np.ndarray) -> np.ndarray:
    u = np.asarray(x, dtype=np.float32).view(np.uint32)
    rounding = np.uint32(0x7FFF) + ((u >> np.uint32(16)) & np.uint32(1))
    return ((u + rounding) >> np.uint32(16)).astype(np.uint16)


def _bf16_to_f32(u: np.ndarray) -> np.ndarray:
    return (np.asarray(u, dtype=np.uint16).astype(np.uint32) << np.uint32(16)).view(np.float32)


def _ref_qk_norm_rope(x_bf16: np.ndarray, w_bf16: np.ndarray, pos: int, inv_freq: np.ndarray) -> np.ndarray:
    x = _bf16_to_f32(x_bf16).astype(np.float64)
    w = 1.0 + _bf16_to_f32(w_bf16).astype(np.float64)
    inv_rms = 1.0 / np.sqrt(np.mean(x * x) + 1e-6)
    y = (x * inv_rms * w).astype(np.float32)
    ang = float(pos) * inv_freq.astype(np.float64)
    c = np.cos(ang).astype(np.float32)
    s = np.sin(ang).astype(np.float32)
    out = y.copy()
    out[:32] = y[:32] * c - y[32:64] * s
    out[32:64] = y[:32] * s + y[32:64] * c
    return out


def _ref_quant_i8(y: np.ndarray) -> tuple[np.ndarray, np.float32]:
    amax = float(np.max(np.abs(y)))
    if amax == 0.0:
        return np.zeros(y.shape, dtype=np.int8), np.float32(0.0)
    sc = np.float32(amax / 127.0)
    inv = np.float32(127.0 / amax)
    q = np.clip(np.rint(y.astype(np.float32) * inv), -127, 127).astype(np.int8)
    return q, sc


def _pack_ik_blocks(keys_i8: np.ndarray, scales_f32: np.ndarray, n_blocks: int) -> bytes:
    buf = bytearray(n_blocks * IK_PAGE_BYTES)
    for b in range(n_blocks):
        base = b * IK_PAGE_BYTES
        buf[base : base + 16384] = keys_i8[b].astype(np.int8).tobytes()
        buf[base + 16384 : base + IK_PAGE_BYTES] = scales_f32[b].astype(np.float32).tobytes()
    return bytes(buf)


def _unpack_ik_token(raw_buf: bytes, blk: int, in_blk: int) -> tuple[np.ndarray, float]:
    base = blk * IK_PAGE_BYTES
    k = np.frombuffer(raw_buf[base + in_blk * 128 : base + (in_blk + 1) * 128], dtype=np.int8).copy()
    sc = struct.unpack_from("<f", raw_buf, base + 16384 + in_blk * 4)[0]
    return k, sc


@pytest.mark.parametrize("mode", ["scalar", "prefill", "batch"])
def test_c1_qk_norm_rope_kv_int8_index_k(mode):
    _require_int8_rocjitsu()
    if mode == "scalar":
        kpath, M = BUILD / "k_qk_norm_rope_kv.bin", 1
    elif mode == "prefill":
        kpath, M = BUILD / "k_qk_norm_rope_kv_prefill.bin", 8
    else:
        kpath, M = BUILD / "k_qk_norm_rope_kv_batch.bin", int((BUILD / ".chunk_rows").read_text().strip())

    rng = np.random.default_rng(200 + M)
    n_q, n_kv, H, D = 16, 1, 6144, 128
    row_bytes = H * 2
    inv_freq = np.array([10000000.0 ** (-2.0 * i / 64.0) for i in range(32)], dtype=np.float32)

    q_in = _f32_to_bf16(rng.standard_normal((M, H)).astype(np.float32) * 0.5)
    k_in = _f32_to_bf16(rng.standard_normal((M, H)).astype(np.float32) * 0.5)
    v_in = _f32_to_bf16(rng.standard_normal((M, H)).astype(np.float32) * 0.5)
    iq_in = _f32_to_bf16(rng.standard_normal((M, H)).astype(np.float32) * 0.7)
    ik_in = _f32_to_bf16(rng.standard_normal((M, H)).astype(np.float32) * 0.7)
    iq_in[M - 1, :D] = 0
    ik_in[M - 1, :D] = 0

    qn_w = _f32_to_bf16(rng.standard_normal(D).astype(np.float32) * 0.1)
    kn_w = _f32_to_bf16(rng.standard_normal(D).astype(np.float32) * 0.1)
    iqn_w = _f32_to_bf16(rng.standard_normal(D).astype(np.float32) * 0.1)
    ikn_w = _f32_to_bf16(rng.standard_normal(D).astype(np.float32) * 0.1)

    start_pos = 126
    n_blocks = 8
    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        kern = kfd.load_kernel(kpath)
        bq = kfd.alloc(M * row_bytes); bq.write_bytes(q_in.tobytes())
        bk = kfd.alloc(M * row_bytes); bk.write_bytes(k_in.tobytes())
        bv = kfd.alloc(M * row_bytes); bv.write_bytes(v_in.tobytes())
        biq = kfd.alloc(M * row_bytes); biq.write_bytes(iq_in.tobytes())
        bik = kfd.alloc(M * row_bytes); bik.write_bytes(ik_in.tobytes())
        bkc_k = kfd.alloc(n_blocks * 128 * D * 2); bkc_k.zero()
        bkc_v = kfd.alloc(n_blocks * 128 * D * 2); bkc_v.zero()
        bkc_ik = kfd.alloc(n_blocks * IK_PAGE_BYTES); bkc_ik.zero()
        bqn = kfd.alloc(D * 2); bqn.write_bytes(qn_w.tobytes())
        bkn = kfd.alloc(D * 2); bkn.write_bytes(kn_w.tobytes())
        biqn = kfd.alloc(D * 2); biqn.write_bytes(iqn_w.tobytes())
        bikn = kfd.alloc(D * 2); bikn.write_bytes(ikn_w.tobytes())

        ka = struct.pack(
            "<7Q6I32f5Q",
            bq.va, bk.va, bv.va, bkc_k.va, bkc_v.va, bqn.va, bkn.va,
            start_pos, n_q, n_kv, 1, 0, 0,
            *inv_freq.tolist(),
            biq.va, bik.va, bkc_ik.va, biqn.va, bikn.va,
        )
        kfd.dispatch(kern, ka, grid_x=M * (n_q + 2 * n_kv + 2) * 32, block_x=32, lds_bytes=0)
        iq_raw = biq.read_bytes(M * row_bytes)
        ik_raw = bkc_ik.read_bytes(n_blocks * IK_PAGE_BYTES)

    for r in ([0, 1, 2, M - 1] if M >= 4 else range(M)):
        pos = start_pos + r
        q_ref, _ = _ref_quant_i8(_ref_qk_norm_rope(iq_in[r, :D], iqn_w, pos, inv_freq))
        q_got = np.frombuffer(iq_raw[r * row_bytes : r * row_bytes + D], dtype=np.int8)
        k_ref, sc_ref = _ref_quant_i8(_ref_qk_norm_rope(ik_in[r, :D], ikn_w, pos, inv_freq))
        k_got, sc_got = _unpack_ik_token(ik_raw, pos >> 7, pos & 127)
        if r == M - 1:
            np.testing.assert_array_equal(q_got, 0)
            np.testing.assert_array_equal(k_got, 0)
            assert sc_got == 0.0
        else:
            assert int(np.max(np.abs(q_got.astype(np.int32) - q_ref.astype(np.int32)))) <= 1
            assert int(np.max(np.abs(k_got.astype(np.int32) - k_ref.astype(np.int32)))) <= 1
            np.testing.assert_allclose(sc_got, float(sc_ref), rtol=1e-4, atol=1e-6)


@pytest.mark.parametrize("mode", ["scalar", "prefill", "chunk"])
def test_c1_index_score_wmma_int8_bit_exact(mode):
    _require_int8_rocjitsu()
    if mode == "scalar":
        kpath, M, lds = BUILD / "k_index_score.bin", 1, 512
    elif mode == "prefill":
        kpath, M, lds = BUILD / "k_index_score_prefill.bin", 8, 512
    else:
        kpath, M, lds = BUILD / "k_index_score_wmma.bin", 32, 1024

    rng = np.random.default_rng(555 + M)
    D, n_blocks = 128, 20
    iq_stride_b, score_stride_b = 12288, 8192 * 4
    iq_i8 = rng.integers(-127, 128, size=(M, D), dtype=np.int8)
    ik_i8 = rng.integers(-127, 128, size=(n_blocks, 128, D), dtype=np.int8)
    ik_sc = rng.uniform(0.01, 0.25, size=(n_blocks, 128)).astype(np.float32)
    ik_packed = _pack_ik_blocks(ik_i8, ik_sc, n_blocks)

    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        kern = kfd.load_kernel(kpath)
        iq_buf = bytearray(M * iq_stride_b)
        for r in range(M):
            iq_buf[r * iq_stride_b : r * iq_stride_b + D] = iq_i8[r].tobytes()
        biq = kfd.alloc(len(iq_buf)); biq.write_bytes(bytes(iq_buf))
        bik = kfd.alloc(len(ik_packed)); bik.write_bytes(ik_packed)
        bsc = kfd.alloc(M * score_stride_b); bsc.zero()

        if mode in ("scalar", "prefill"):
            ka = struct.pack("<4Q4I2Q3Q", 0, 0, 0, 0, n_blocks * 128, 16, 1, 61, 0, 0, biq.va, bik.va, bsc.va)
            kfd.dispatch(kern, ka, grid_x=n_blocks * 256, block_x=256, lds_bytes=lds)
        else:
            rm = bytearray(M * 16)
            for r in range(M):
                struct.pack_into("<IiII", rm, r * 16, n_blocks * 128 + r, 0, n_blocks, 0)
            brm = kfd.alloc(len(rm)); brm.write_bytes(bytes(rm))
            ka = struct.pack("<5Q5I4x", biq.va, bik.va, bsc.va, brm.va, 0, M, iq_stride_b, score_stride_b, n_blocks, 0)
            kfd.dispatch(kern, ka, grid_x=((M + 31) // 32) * n_blocks * 256, block_x=256, lds_bytes=lds)

        got = bsc.read_array(np.float32, M * 8192).reshape(M, 8192)[:, :n_blocks]

    ref = np.zeros((M, n_blocks), dtype=np.float32)
    for b in range(n_blocks):
        dots = iq_i8.astype(np.int32) @ ik_i8[b].T.astype(np.int32)
        ref[:, b] = np.max(dots.astype(np.float32) * ik_sc[b][None, :], axis=1)
    np.testing.assert_array_equal(got, ref)


def test_c1_prefix_copy_int8_index_k_non_aligned():
    """Verify k_prefix_copy.bin copies 3 planes (BF16 K/V + block-packed INT8 IK + FP32 scale_k)
    across arbitrary non-128-aligned start_row and total_rows crossing 128-token block boundaries."""
    _require_int8_rocjitsu()
    kpath = BUILD / "k_prefix_copy.bin"
    rng = np.random.default_rng(1234)
    n_layers, n_blocks, D = 3, 4, 128
    n_toks = n_blocks * 128  # 512 tokens per slot
    kv_slot_b = n_toks * D * 2
    ik_slot_b = n_blocks * IK_PAGE_BYTES
    # 2 slots per layer so layer_stride_b = 2 * kv_slot_b (exact 33/64 ratio for ik_layer_stride)
    layer_stride_b = 2 * kv_slot_b
    ik_layer_stride_b = (layer_stride_b >> 1) + (layer_stride_b >> 6)
    assert ik_layer_stride_b == 2 * ik_slot_b

    k_src = rng.integers(0, 65536, size=(n_layers, 2, n_toks, D), dtype=np.uint16)
    v_src = rng.integers(0, 65536, size=(n_layers, 2, n_toks, D), dtype=np.uint16)
    ik_k = rng.integers(-127, 128, size=(n_layers, 2, n_blocks, 128, D), dtype=np.int8)
    ik_s = rng.uniform(0.01, 1.0, size=(n_layers, 2, n_blocks, 128)).astype(np.float32)
    ik_raw = b"".join(
        _pack_ik_blocks(ik_k[l, s], ik_s[l, s], n_blocks)
        for l in range(n_layers)
        for s in range(2)
    )

    # Copy non-128-aligned range [start_row=123, start_row+total_rows=261) across block 0->1->2!
    start_row, total_rows, chunk_rows = 123, 138, 64
    n_chunks = (total_rows + chunk_rows - 1) // chunk_rows

    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        kern = kfd.load_kernel(kpath)
        bk = kfd.alloc(k_src.nbytes); bk.write_bytes(k_src.tobytes())
        bv = kfd.alloc(v_src.nbytes); bv.write_bytes(v_src.tobytes())
        bik = kfd.alloc(len(ik_raw)); bik.write_bytes(ik_raw)
        ka = struct.pack(
            "<7Q6I",
            bk.va, bk.va + kv_slot_b,
            bv.va, bv.va + kv_slot_b,
            bik.va, bik.va + ik_slot_b,
            layer_stride_b, n_chunks, n_layers, start_row, total_rows, chunk_rows, 0,
        )
        kfd.dispatch(kern, ka, grid_x=n_chunks * n_layers * 32, block_x=32, lds_bytes=0)

        k_out = bk.read_array(np.uint16, k_src.size).reshape(k_src.shape)
        v_out = bv.read_array(np.uint16, v_src.size).reshape(v_src.shape)
        ik_out = bik.read_bytes(len(ik_raw))

    lo, hi = start_row, start_row + total_rows
    for l in range(n_layers):
        np.testing.assert_array_equal(k_out[l, 1, lo:hi], k_src[l, 0, lo:hi])
        np.testing.assert_array_equal(v_out[l, 1, lo:hi], v_src[l, 0, lo:hi])
        np.testing.assert_array_equal(k_out[l, 1, :lo], k_src[l, 1, :lo])
        np.testing.assert_array_equal(k_out[l, 1, hi:], k_src[l, 1, hi:])
        dst_slice = ik_out[l * ik_layer_stride_b + ik_slot_b : (l + 1) * ik_layer_stride_b]
        for t in range(n_toks):
            kt, st = _unpack_ik_token(dst_slice, t >> 7, t & 127)
            exp_slot = 0 if (lo <= t < hi) else 1
            np.testing.assert_array_equal(kt, ik_k[l, exp_slot, t >> 7, t & 127])
            assert st == float(ik_s[l, exp_slot, t >> 7, t & 127])
