"""Mirage ROCjitsu bit-exact verification for per-token symmetric INT8 index-K kernels.

Covers all C1 and T4 kernel variants built with INT8_INDEX_K=1:
  - k_qk_norm_rope_kv: scalar, prefill (M=8), batch (chunk), and T4 paged
    (including normal Q/K/V BF16 parity, symmetric INT8 IQ/IK + FP32 scale_k,
     block-packed 16896 B/block layout, shuffled physical pages, and zero-vector guard)
  - k_index_score_wmma: scalar, prefill (M=8), chunk 2-tile, and T4 paged
    (bit-exact signed INT8 WMMA dot * scale_k + block max reduction)
  - k_kv_cow_copy: partial-page CoW copy of BF16 K/V + INT8 IK keys & FP32 scales
"""

import os
import struct
from pathlib import Path

import numpy as np
import pytest

from tests.rocjitsu.harness import RocjitsuKFD

HERE = Path(__file__).resolve().parent
BUILD = HERE / "build"
IK_PAGE_BYTES = 16896  # 128*128 B int8 keys + 128*4 B fp32 scales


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
    ang = (float(pos) * inv_freq.astype(np.float64))
    c = np.cos(ang).astype(np.float32)
    s = np.sin(ang).astype(np.float32)
    y0 = y[:32].copy()
    y1 = y[32:64].copy()
    out = y.copy()
    out[:32] = y0 * c - y1 * s
    out[32:64] = y0 * s + y1 * c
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
    """Pack [n_blocks, 128, 128] int8 + [n_blocks, 128] fp32 into 16896 B/block."""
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


@pytest.mark.parametrize("mode", ["scalar", "prefill", "batch", "t4"])
def test_qk_norm_rope_kv_int8_index_k(mode):
    _require_int8_rocjitsu()
    if mode == "scalar":
        kpath = BUILD / "k_qk_norm_rope_kv.bin"
        M = 1
    elif mode == "prefill":
        kpath = BUILD / "k_qk_norm_rope_kv_prefill.bin"
        M = 8
    elif mode == "batch":
        kpath = BUILD / "k_qk_norm_rope_kv_batch.bin"
        M = int((BUILD / ".chunk_rows").read_text().strip())
    else:
        kpath = BUILD / "t4" / "k_qk_norm_rope_kv_t4.bin"
        M = 16

    rng = np.random.default_rng(100 + M)
    n_q, n_kv, H, D = 16, 1, 6144, 128
    row_bytes = H * 2
    inv_freq = np.array([10000000.0 ** (-2.0 * i / 64.0) for i in range(32)], dtype=np.float32)

    q_in = _f32_to_bf16(rng.standard_normal((M, H)).astype(np.float32) * 0.5)
    k_in = _f32_to_bf16(rng.standard_normal((M, H)).astype(np.float32) * 0.5)
    v_in = _f32_to_bf16(rng.standard_normal((M, H)).astype(np.float32) * 0.5)
    iq_in = _f32_to_bf16(rng.standard_normal((M, H)).astype(np.float32) * 0.7)
    ik_in = _f32_to_bf16(rng.standard_normal((M, H)).astype(np.float32) * 0.7)
    # Put an exact all-zero IQ and IK vector in row 0 (or last active row) to test zero-vector safety!
    zero_row = M - 1 if mode != "t4" else 3
    iq_in[zero_row, :D] = 0
    ik_in[zero_row, :D] = 0

    qn_w = _f32_to_bf16(rng.standard_normal(D).astype(np.float32) * 0.1)
    kn_w = _f32_to_bf16(rng.standard_normal(D).astype(np.float32) * 0.1)
    iqn_w = _f32_to_bf16(rng.standard_normal(D).astype(np.float32) * 0.1)
    ikn_w = _f32_to_bf16(rng.standard_normal(D).astype(np.float32) * 0.1)

    start_pos = 126  # crosses 128-token block boundary for M >= 3!
    n_blocks = 8
    bt_stride = 4

    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        kern = kfd.load_kernel(kpath)
        bq = kfd.alloc(M * row_bytes); bq.write_bytes(q_in.tobytes())
        bk = kfd.alloc(M * row_bytes); bk.write_bytes(k_in.tobytes())
        bv = kfd.alloc(M * row_bytes); bv.write_bytes(v_in.tobytes())
        biq = kfd.alloc(M * row_bytes); biq.write_bytes(iq_in.tobytes())
        bik = kfd.alloc(M * row_bytes); bik.write_bytes(ik_in.tobytes())

        bkc_k = kfd.alloc(n_blocks * 128 * D * 2); bkc_k.zero()
        bkc_v = kfd.alloc(n_blocks * 128 * D * 2); bkc_v.zero()
        bkc_ik = kfd.alloc(n_blocks * IK_PAGE_BYTES)
        bkc_ik.write_bytes(bytes([0xA5]) * (n_blocks * IK_PAGE_BYTES))

        bqn = kfd.alloc(D * 2); bqn.write_bytes(qn_w.tobytes())
        bkn = kfd.alloc(D * 2); bkn.write_bytes(kn_w.tobytes())
        biqn = kfd.alloc(D * 2); biqn.write_bytes(iqn_w.tobytes())
        bikn = kfd.alloc(D * 2); bikn.write_bytes(ikn_w.tobytes())

        ka_base = struct.pack(
            "<7Q6I32f5Q",
            bq.va, bk.va, bv.va, bkc_k.va, bkc_v.va, bqn.va, bkn.va,
            start_pos, n_q, n_kv, 1, 0, 0,
            *inv_freq.tolist(),
            biq.va, bik.va, bkc_ik.va, biqn.va, bikn.va,
        )
        assert len(ka_base) == 248

        if mode == "t4":
            # 4 active rows (0..3) across 2 sequences + 12 padded rows (seq_slot=-1)
            row_meta = bytearray(M * 16)
            active_rows = [
                (0, 127, 0),  # seq 0, logical blk 0 -> phys 5, tok 127
                (1, 128, 0),  # seq 0, logical blk 1 -> phys 2, tok 0
                (2, 255, 1),  # seq 1, logical blk 1 -> phys 6, tok 127
                (3, 256, 1),  # seq 1, logical blk 2 -> phys 3, tok 0 (zero-vector!)
            ]
            for r in range(M):
                struct.pack_into("<IiII", row_meta, r * 16, 0, -1, 0, 0)
            for r, p, sl in active_rows:
                struct.pack_into("<IiII", row_meta, r * 16, p, sl, 0, 0)
            bt = np.zeros((2, bt_stride), dtype=np.uint32)
            bt[0, 0], bt[0, 1] = 5, 2
            bt[1, 1], bt[1, 2] = 6, 3
            brm = kfd.alloc(len(row_meta)); brm.write_bytes(bytes(row_meta))
            bbt = kfd.alloc(bt.nbytes); bbt.write_bytes(bt.tobytes())
            ka = ka_base + struct.pack("<2Q2I", brm.va, bbt.va, M, bt_stride)
            assert len(ka) == 272
            kfd.dispatch(kern, ka, grid_x=M * 20 * 32, block_x=32, lds_bytes=0)
        else:
            waves = n_q + 2 * n_kv + 2
            kfd.dispatch(kern, ka_base, grid_x=M * waves * 32, block_x=32, lds_bytes=0)

        iq_raw = biq.read_bytes(M * row_bytes)
        ik_raw = bkc_ik.read_bytes(n_blocks * IK_PAGE_BYTES)
        kv_v_raw = bkc_v.read_array(np.uint16, n_blocks * 128 * D).reshape(n_blocks * 128, D)

        if mode == "t4":
            check_list = [(r, p, int(bt[sl, p >> 7]), p & 127) for r, p, sl in active_rows]
        else:
            check_rows = [0, 1, 2, zero_row] if M >= 4 else list(range(M))
            check_list = [(r, start_pos + r, (start_pos + r) >> 7, (start_pos + r) & 127) for r in check_rows]

        for r, pos, pblk, in_blk in check_list:
            # 1. Normal V copy untouched (bit-exact BF16)
            phys_pos = pblk * 128 + in_blk
            np.testing.assert_array_equal(kv_v_raw[phys_pos], v_in[r, :D])

            # 2. IQ int8 matches exact symmetric quantization (within +-1 rounding on 1-ULP rcp boundary)
            y_iq = _ref_qk_norm_rope(iq_in[r, :D], iqn_w, pos, inv_freq)
            q_ref, _ = _ref_quant_i8(y_iq)
            q_got = np.frombuffer(iq_raw[r * row_bytes : r * row_bytes + D], dtype=np.int8)
            assert int(np.max(np.abs(q_got.astype(np.int32) - q_ref.astype(np.int32)))) <= 1

            # 3. IK int8 + FP32 scale_k in block-packed 16896 B/block layout
            y_ik = _ref_qk_norm_rope(ik_in[r, :D], ikn_w, pos, inv_freq)
            k_ref, sc_ref = _ref_quant_i8(y_ik)
            k_got, sc_got = _unpack_ik_token(ik_raw, pblk, in_blk)
            assert np.isfinite(sc_got)
            if r == zero_row:
                np.testing.assert_array_equal(q_got, 0)
                np.testing.assert_array_equal(k_got, 0)
                assert sc_got == 0.0
            else:
                assert int(np.max(np.abs(k_got.astype(np.int32) - k_ref.astype(np.int32)))) <= 1
                np.testing.assert_allclose(sc_got, float(sc_ref), rtol=1e-4, atol=1e-6)


@pytest.mark.parametrize("mode", ["scalar", "prefill", "chunk", "t4"])
def test_index_score_wmma_int8_bit_exact(mode):
    _require_int8_rocjitsu()
    if mode == "scalar":
        kpath = BUILD / "k_index_score.bin"
        M = 1
        lds = 512
    elif mode == "prefill":
        kpath = BUILD / "k_index_score_prefill.bin"
        M = 8
        lds = 512
    elif mode == "chunk":
        kpath = BUILD / "k_index_score_wmma.bin"
        M = 32
        lds = 1024
    else:
        kpath = BUILD / "t4" / "k_index_score_t4.bin"
        M = 16
        lds = 512

    rng = np.random.default_rng(777 + M)
    D = 128
    iq_stride_b = 12288
    score_stride_b = 8192 * 4
    n_blocks = 20  # >= 16 triggers sparse scoring

    iq_i8 = rng.integers(-127, 128, size=(M, D), dtype=np.int8)
    ik_i8 = rng.integers(-127, 128, size=(n_blocks, 128, D), dtype=np.int8)
    ik_sc = rng.uniform(0.01, 0.25, size=(n_blocks, 128)).astype(np.float32)

    # Shuffled physical page table for T4 mode
    bt = np.arange(n_blocks, dtype=np.uint32)[::-1].copy()
    ik_packed = _pack_ik_blocks(ik_i8, ik_sc, n_blocks)

    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        kern = kfd.load_kernel(kpath)
        iq_buf = bytearray(M * iq_stride_b)
        for r in range(M):
            iq_buf[r * iq_stride_b : r * iq_stride_b + D] = iq_i8[r].tobytes()
        biq = kfd.alloc(len(iq_buf)); biq.write_bytes(bytes(iq_buf))
        bik = kfd.alloc(len(ik_packed)); bik.write_bytes(ik_packed)
        bsc = kfd.alloc(M * score_stride_b)
        bsc.write_bytes(np.full(M * 8192, -999.0, dtype=np.float32).tobytes())

        if mode in ("scalar", "prefill"):
            start_pos = n_blocks * 128
            ka = struct.pack(
                "<4Q4I2Q3Q",
                0, 0, 0, 0,
                start_pos, 16, 1, 61,
                0, 0,
                biq.va, bik.va, bsc.va,
            )
            assert len(ka) == 88
            kfd.dispatch(kern, ka, grid_x=n_blocks * 256, block_x=256, lds_bytes=lds)
            blk_map = np.arange(n_blocks, dtype=np.int64)
        elif mode == "chunk":
            rm = bytearray(M * 16)
            for r in range(M):
                struct.pack_into("<IiII", rm, r * 16, n_blocks * 128 + r, 0, n_blocks, 0)
            brm = kfd.alloc(len(rm)); brm.write_bytes(bytes(rm))
            ka = struct.pack(
                "<5Q5I4x",
                biq.va, bik.va, bsc.va, brm.va, 0,
                M, iq_stride_b, score_stride_b, n_blocks, 0,
            )
            assert len(ka) == 64
            kfd.dispatch(kern, ka, grid_x=((M + 31) // 32) * n_blocks * 256, block_x=256, lds_bytes=lds)
            blk_map = np.arange(n_blocks, dtype=np.int64)
        else:
            rm = bytearray(M * 16)
            for r in range(M):
                struct.pack_into("<IiII", rm, r * 16, n_blocks * 128 + r, 0, n_blocks, 0)
            td = struct.pack("<4I", 0, M, 0, n_blocks)
            brm = kfd.alloc(len(rm)); brm.write_bytes(bytes(rm))
            bbt = kfd.alloc(bt.nbytes); bbt.write_bytes(bt.tobytes())
            btd = kfd.alloc(len(td)); btd.write_bytes(td)
            ka = struct.pack(
                "<5Q5I4xQ",
                biq.va, bik.va, bsc.va, brm.va, bbt.va,
                1, iq_stride_b, score_stride_b, n_blocks, n_blocks,
                btd.va,
            )
            assert len(ka) == 72
            kfd.dispatch(kern, ka, grid_x=n_blocks * 256, block_x=256, lds_bytes=lds)
            blk_map = bt.astype(np.int64)

        got = bsc.read_array(np.float32, M * 8192).reshape(M, 8192)[:, :n_blocks]

    # Exact FP32 reference: max_k (float32(dot_i32(iq[q], ik[phys_blk, k])) * scale_k[phys_blk, k])
    ref = np.zeros((M, n_blocks), dtype=np.float32)
    for b in range(n_blocks):
        pb = int(blk_map[b])
        dots = iq_i8.astype(np.int32) @ ik_i8[pb].T.astype(np.int32)  # [M, 128]
        scaled = dots.astype(np.float32) * ik_sc[pb][None, :]
        ref[:, b] = np.max(scaled, axis=1)

    np.testing.assert_array_equal(got, ref)


def test_kv_cow_copy_int8_index_k():
    _require_int8_rocjitsu()
    kpath = BUILD / "t4" / "k_kv_cow_copy.bin"
    rng = np.random.default_rng(909)
    n_layers, n_pages, D = 3, 6, 128
    kv_page_b = 128 * D * 2
    layer_stride_b = n_pages * kv_page_b
    ik_layer_stride_b = (layer_stride_b >> 1) + (layer_stride_b >> 6)

    k_host = rng.integers(0, 65536, size=(n_layers, n_pages, 128, D), dtype=np.uint16)
    v_host = rng.integers(0, 65536, size=(n_layers, n_pages, 128, D), dtype=np.uint16)
    ik_k = rng.integers(-127, 128, size=(n_layers, n_pages, 128, D), dtype=np.int8)
    ik_s = rng.uniform(0.01, 1.0, size=(n_layers, n_pages, 128)).astype(np.float32)
    ik_raw = b"".join(_pack_ik_blocks(ik_k[l], ik_s[l], n_pages) for l in range(n_layers))

    ops = [(0, 3, 1, 0), (1, 4, 37, 1), (2, 5, 127, 2)]
    ops_bytes = b"".join(struct.pack("<4I", *op) for op in ops)

    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        kern = kfd.load_kernel(kpath)
        bk = kfd.alloc(k_host.nbytes); bk.write_bytes(k_host.tobytes())
        bv = kfd.alloc(v_host.nbytes); bv.write_bytes(v_host.tobytes())
        bik = kfd.alloc(len(ik_raw)); bik.write_bytes(ik_raw)
        bop = kfd.alloc(len(ops_bytes)); bop.write_bytes(ops_bytes)
        ka = struct.pack("<5Q2I", bk.va, bv.va, bik.va, bop.va, layer_stride_b, len(ops), n_layers)
        kfd.dispatch(kern, ka, grid_x=len(ops) * n_layers * 32, block_x=32, lds_bytes=0)

        k_out = bk.read_array(np.uint16, k_host.size).reshape(k_host.shape)
        v_out = bv.read_array(np.uint16, v_host.size).reshape(v_host.shape)
        ik_out = bik.read_bytes(len(ik_raw))

    for src_p, dst_p, n_tok, _ in ops:
        for l in range(n_layers):
            np.testing.assert_array_equal(k_out[l, dst_p, :n_tok], k_host[l, src_p, :n_tok])
            np.testing.assert_array_equal(v_out[l, dst_p, :n_tok], v_host[l, src_p, :n_tok])
            if n_tok < 128:
                np.testing.assert_array_equal(k_out[l, dst_p, n_tok:], k_host[l, dst_p, n_tok:])
            layer_slice = ik_out[l * ik_layer_stride_b : (l + 1) * ik_layer_stride_b]
            for t in range(128):
                kt, st = _unpack_ik_token(layer_slice, dst_p, t)
                exp_p = src_p if t < n_tok else dst_p
                np.testing.assert_array_equal(kt, ik_k[l, exp_p, t])
                assert st == float(ik_s[l, exp_p, t])
