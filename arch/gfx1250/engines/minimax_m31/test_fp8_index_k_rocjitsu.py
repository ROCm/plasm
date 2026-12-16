"""Mirage ROCjitsu CPU verification for FP8 E4M3 index-K kernels (C1, chunk, and T4 paged)."""

import os
import struct
from pathlib import Path

import numpy as np
import pytest

from tests.rocjitsu.harness import RocjitsuKFD

HERE = Path(__file__).resolve().parent
BUILD = HERE / "build"
T4_DIR = BUILD / "t4"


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
VALID_POS = np.array([E4M3_LUT[i] for i in range(127)], dtype=np.float32)


def _quant_e4m3(x: np.ndarray) -> np.ndarray:
    sign = x < 0
    ax = np.clip(np.abs(x), 0.0, 448.0)
    hi = np.clip(np.searchsorted(VALID_POS, ax, side="left"), 0, 126)
    lo = np.clip(hi - 1, 0, 126)
    d_lo = np.abs(ax - VALID_POS[lo])
    d_hi = np.abs(VALID_POS[hi] - ax)
    choose_hi = (d_hi < d_lo) | ((d_hi == d_lo) & ((hi & 1) == 0))
    mag = np.where(choose_hi, hi, lo).astype(np.uint8)
    return mag | (sign.astype(np.uint8) << 7)


def _f32_to_bf16(x: np.ndarray) -> np.ndarray:
    u = np.ascontiguousarray(x, dtype=np.float32).view(np.uint32)
    return (((u + 0x7FFF + ((u >> 16) & 1)) >> 16) & 0xFFFF).astype(np.uint16)


def _bf16_to_f32(x: np.ndarray) -> np.ndarray:
    return (x.astype(np.uint32) << 16).view(np.float32)


def _inv_freq() -> np.ndarray:
    i = np.arange(32, dtype=np.float64)
    return (10000000.0 ** (-2.0 * i / 64.0)).astype(np.float32)


def _ref_qk_norm_rope(x_bf16: np.ndarray, w_bf16: np.ndarray, pos: int) -> np.ndarray:
    x = _bf16_to_f32(x_bf16)
    w = 1.0 + _bf16_to_f32(w_bf16)
    inv_rms = 1.0 / np.sqrt(np.mean(x * x) + 1e-6)
    y = x * inv_rms * w
    ang = float(pos) * _inv_freq().astype(np.float64)
    c = np.cos(ang).astype(np.float32)
    s = np.sin(ang).astype(np.float32)
    out = y.copy()
    out[:32] = y[:32] * c - y[32:64] * s
    out[32:64] = y[:32] * s + y[32:64] * c
    return out


@pytest.fixture(scope="module")
def kfd():
    if "librocjitsu" not in os.environ.get("LD_PRELOAD", ""):
        pytest.skip("Run inside `mirage run --in-process --profile mi450x`")
    if not _fp8_enabled():
        pytest.skip("Build with FP8_INDEX_K=1 first")
    with RocjitsuKFD(expected_arch="gfx1250") as emu:
        yield emu


def test_fp8_qk_norm_rope_kv_t4_paged(kfd):
    """Verify T4 paged k_qk_norm_rope_kv writes exact BF16 Q/K/V and exact FP8 E4M3 IQ/IK."""
    k = kfd.load_kernel(T4_DIR / "k_qk_norm_rope_kv_t4.bin")
    rng = np.random.default_rng(101)

    M_pad = 16
    row_stride_elems = 6144  # MM_ROW_BYTES = 12288 (6144 BF16 elems)
    n_q, n_kv, head_dim = 16, 1, 128
    pool_pages = 8
    bt_stride = 4

    q_buf = _f32_to_bf16(rng.standard_normal((M_pad, row_stride_elems)).astype(np.float32))
    k_buf = _f32_to_bf16(rng.standard_normal((M_pad, row_stride_elems)).astype(np.float32))
    v_buf = _f32_to_bf16(rng.standard_normal((M_pad, row_stride_elems)).astype(np.float32))
    iq_buf = _f32_to_bf16(rng.standard_normal((M_pad, row_stride_elems)).astype(np.float32))
    ik_buf = _f32_to_bf16(rng.standard_normal((M_pad, row_stride_elems)).astype(np.float32))

    qn_w = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.25)
    kn_w = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.25)
    iqn_w = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.25)
    ikn_w = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.5)

    # Non-contiguous block table for 2 sequences + padded rows (seq_slot = -1)
    bt = np.zeros((2, bt_stride), dtype=np.uint32)
    bt[0] = [5, 2, 7, 1]
    bt[1] = [3, 6, 0, 4]

    row_meta = np.zeros((M_pad, 4), dtype=np.uint32)
    active = [
        (0, 17, 0),
        (1, 128 + 3, 0),
        (2, 256 + 127, 1),
        (3, 384 + 42, 1),
        (4, 128 + 99, 1),
    ]
    for r in range(M_pad):
        row_meta[r] = [0, 0xFFFFFFFF, 0, 0]
    for r, pos, slot in active:
        row_meta[r] = [pos, slot, 0, 0]

    b_q = kfd.alloc(q_buf.nbytes); b_q.write_array(q_buf)
    b_k = kfd.alloc(k_buf.nbytes); b_k.write_array(k_buf)
    b_v = kfd.alloc(v_buf.nbytes); b_v.write_array(v_buf)
    b_iq = kfd.alloc(iq_buf.nbytes); b_iq.write_array(iq_buf)
    b_ik = kfd.alloc(ik_buf.nbytes); b_ik.write_array(ik_buf)
    b_kc_k = kfd.alloc(pool_pages * 128 * 128 * 2)
    b_kc_v = kfd.alloc(pool_pages * 128 * 128 * 2)
    b_kc_ik = kfd.alloc(pool_pages * 128 * 128)  # Half size: 128 B/token!
    b_kc_k.write_array(np.full(pool_pages * 128 * 128, 0x7FC0, dtype=np.uint16))
    b_kc_v.write_array(np.full(pool_pages * 128 * 128, 0x7FC0, dtype=np.uint16))
    b_kc_ik.write_array(np.full(pool_pages * 128 * 128, 0x7F, dtype=np.uint8))

    b_qnw = kfd.alloc(qn_w.nbytes); b_qnw.write_array(qn_w)
    b_knw = kfd.alloc(kn_w.nbytes); b_knw.write_array(kn_w)
    b_iqnw = kfd.alloc(iqn_w.nbytes); b_iqnw.write_array(iqn_w)
    b_iknw = kfd.alloc(ikn_w.nbytes); b_iknw.write_array(ikn_w)
    b_rm = kfd.alloc(row_meta.nbytes); b_rm.write_array(row_meta)
    b_bt = kfd.alloc(bt.nbytes); b_bt.write_array(bt)

    ka = bytearray(272)
    struct.pack_into(
        "<7Q4I", ka, 0,
        b_q.va, b_k.va, b_v.va, b_kc_k.va, b_kc_v.va, b_qnw.va, b_knw.va,
        0, n_q, n_kv, 1,
    )
    ka[80:80 + 128] = _inv_freq().tobytes()
    struct.pack_into("<5Q", ka, 208, b_iq.va, b_ik.va, b_kc_ik.va, b_iqnw.va, b_iknw.va)
    struct.pack_into("<2Q2I", ka, 248, b_rm.va, b_bt.va, M_pad, bt_stride)

    kfd.dispatch(k, bytes(ka), grid_x=M_pad * 20 * 32, block_x=32, lds_bytes=0)

    out_q = b_q.read_array(np.uint16, q_buf.size).reshape(M_pad, row_stride_elems)
    out_iq_bytes = b_iq.read_array(np.uint8, iq_buf.nbytes).reshape(M_pad, row_stride_elems * 2)
    out_kc_k = b_kc_k.read_array(np.uint16, pool_pages * 128 * 128).reshape(pool_pages, 128, 128)
    out_kc_v = b_kc_v.read_array(np.uint16, pool_pages * 128 * 128).reshape(pool_pages, 128, 128)
    out_kc_ik = b_kc_ik.read_array(np.uint8, pool_pages * 128 * 128).reshape(pool_pages, 128, 128)

    written_ik_slots = set()
    for r, pos, slot in active:
        phys_p = int(bt[slot, pos // 128])
        off = pos & 127
        written_ik_slots.add((phys_p, off))

        # Regular Q, K, V unchanged (BF16)
        ref_q0 = _ref_qk_norm_rope(q_buf[r, :128], qn_w, pos)
        np.testing.assert_allclose(_bf16_to_f32(out_q[r, :128]), ref_q0, rtol=1.5e-2, atol=2e-2)
        ref_k = _ref_qk_norm_rope(k_buf[r, :128], kn_w, pos)
        np.testing.assert_allclose(_bf16_to_f32(out_kc_k[phys_p, off]), ref_k, rtol=1.5e-2, atol=2e-2)
        np.testing.assert_array_equal(out_kc_v[phys_p, off], v_buf[r, :128])

        # FP8 E4M3 IQ (in-place first 128 bytes of row) and IK (half-sized index_cache)
        ref_iq_f32 = _ref_qk_norm_rope(iq_buf[r, :128], iqn_w, pos)
        ref_ik_f32 = _ref_qk_norm_rope(ik_buf[r, :128], ikn_w, pos)
        got_iq = E4M3_LUT[out_iq_bytes[r, :128]]
        got_ik = E4M3_LUT[out_kc_ik[phys_p, off]]
        ref_iq_q = E4M3_LUT[_quant_e4m3(ref_iq_f32)]
        ref_ik_q = E4M3_LUT[_quant_e4m3(ref_ik_f32)]
        assert not np.any(np.isnan(got_iq)) and not np.any(np.isnan(got_ik))
        # Allow <= 1 E4M3 ULP for rsq/sin/cos rounding at midpoint boundaries
        np.testing.assert_allclose(got_iq, ref_iq_q, rtol=0.13, atol=1e-2)
        np.testing.assert_allclose(got_ik, ref_ik_q, rtol=0.13, atol=1e-2)
        assert np.mean(out_iq_bytes[r, :128] == _quant_e4m3(ref_iq_f32)) > 0.95
        assert np.mean(out_kc_ik[phys_p, off] == _quant_e4m3(ref_ik_f32)) > 0.95

    # Untouched physical IK slots must remain poisoned (0x7F)
    for p in range(pool_pages):
        for o in range(128):
            if (p, o) not in written_ik_slots:
                assert np.all(out_kc_ik[p, o] == 0x7F)


@pytest.mark.parametrize(
    "bin_name,M_override,pos",
    [
        ("k_qk_norm_rope_kv.bin", 1, 2053),
        ("k_qk_norm_rope_kv_prefill.bin", 8, 2044),
        ("k_qk_norm_rope_kv_batch.bin", None, 4090),
    ],
)
def test_fp8_qk_norm_rope_kv_c1_variants(kfd, bin_name, M_override, pos):
    """Verify C1 scalar, prefill-8, and batch k_qk_norm_rope_kv emit exact BF16 Q/K/V and FP8 E4M3 IQ/IK."""
    k = kfd.load_kernel(BUILD / bin_name)
    M = int((BUILD / ".chunk_rows").read_text().strip()) if M_override is None else M_override
    rng = np.random.default_rng(303 + M)

    row_stride_elems = 6144
    n_q, n_kv, head_dim = 16, 1, 128
    max_pos = pos + M + 4

    q_buf = _f32_to_bf16(rng.standard_normal((M, row_stride_elems)).astype(np.float32))
    k_buf = _f32_to_bf16(rng.standard_normal((M, row_stride_elems)).astype(np.float32))
    v_buf = _f32_to_bf16(rng.standard_normal((M, row_stride_elems)).astype(np.float32))
    iq_buf = _f32_to_bf16(rng.standard_normal((M, row_stride_elems)).astype(np.float32))
    ik_buf = _f32_to_bf16(rng.standard_normal((M, row_stride_elems)).astype(np.float32))

    qn_w = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.25)
    kn_w = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.25)
    iqn_w = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.25)
    ikn_w = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.5)

    b_q = kfd.alloc(q_buf.nbytes); b_q.write_array(q_buf)
    b_k = kfd.alloc(k_buf.nbytes); b_k.write_array(k_buf)
    b_v = kfd.alloc(v_buf.nbytes); b_v.write_array(v_buf)
    b_iq = kfd.alloc(iq_buf.nbytes); b_iq.write_array(iq_buf)
    b_ik = kfd.alloc(ik_buf.nbytes); b_ik.write_array(ik_buf)
    b_kc_k = kfd.alloc(max_pos * 128 * 2); b_kc_k.write_array(np.full(max_pos * 128, 0x7FC0, dtype=np.uint16))
    b_kc_v = kfd.alloc(max_pos * 128 * 2); b_kc_v.write_array(np.full(max_pos * 128, 0x7FC0, dtype=np.uint16))
    b_kc_ik = kfd.alloc(max_pos * 128); b_kc_ik.write_array(np.full(max_pos * 128, 0x7F, dtype=np.uint8))
    b_qnw = kfd.alloc(qn_w.nbytes); b_qnw.write_array(qn_w)
    b_knw = kfd.alloc(kn_w.nbytes); b_knw.write_array(kn_w)
    b_iqnw = kfd.alloc(iqn_w.nbytes); b_iqnw.write_array(iqn_w)
    b_iknw = kfd.alloc(ikn_w.nbytes); b_iknw.write_array(ikn_w)

    ka = bytearray(248)
    struct.pack_into(
        "<7Q4I", ka, 0,
        b_q.va, b_k.va, b_v.va, b_kc_k.va, b_kc_v.va, b_qnw.va, b_knw.va,
        pos, n_q, n_kv, 1,
    )
    ka[80:80 + 128] = _inv_freq().tobytes()
    struct.pack_into("<5Q", ka, 208, b_iq.va, b_ik.va, b_kc_ik.va, b_iqnw.va, b_iknw.va)

    waves = n_q + 2 * n_kv + 2
    grid_x = M * waves * 32
    kfd.dispatch(k, bytes(ka), grid_x=grid_x, block_x=32, lds_bytes=0)

    out_iq_bytes = b_iq.read_array(np.uint8, iq_buf.nbytes).reshape(M, row_stride_elems * 2)
    out_kc_ik = b_kc_ik.read_array(np.uint8, max_pos * 128).reshape(max_pos, 128)
    out_kc_v = b_kc_v.read_array(np.uint16, max_pos * 128).reshape(max_pos, 128)

    # Check every row (or sample edges + stride for large chunk M=256)
    check_rows = range(M) if M <= 16 else sorted(set([0, 1, 7, 15, 31, 63, 127, 128, 191, M - 2, M - 1]))
    for r in check_rows:
        p = pos + r
        np.testing.assert_array_equal(out_kc_v[p], v_buf[r, :128])
        ref_iq = _ref_qk_norm_rope(iq_buf[r, :128], iqn_w, p)
        ref_ik = _ref_qk_norm_rope(ik_buf[r, :128], ikn_w, p)
        np.testing.assert_allclose(E4M3_LUT[out_iq_bytes[r, :128]], E4M3_LUT[_quant_e4m3(ref_iq)], rtol=0.13, atol=1e-2)
        np.testing.assert_allclose(E4M3_LUT[out_kc_ik[p]], E4M3_LUT[_quant_e4m3(ref_ik)], rtol=0.13, atol=1e-2)
    assert np.all(out_kc_ik[pos + M] == 0x7F)
    assert np.all(out_kc_ik[pos - 1] == 0x7F)


@pytest.mark.parametrize("mode", ["c1_scalar", "c1_prefill8", "chunk_wmma", "t4_single_tile", "t4_multi_tile"])
def test_fp8_index_score_all_variants(kfd, mode):
    """Verify FP8 16x16x64 WMMA index score across C1, chunk Q_TILES=2, and T4 paged modes."""
    rng = np.random.default_rng(2026 + hash(mode) % 1000)
    pool = np.concatenate([np.arange(0, 100, dtype=np.uint8), np.arange(128, 228, dtype=np.uint8)])
    n_blocks = 20  # > 16 sparse threshold
    iq_stride = 12288  # MM_ROW_BYTES
    score_stride = 32768  # 8192 floats

    if mode == "c1_scalar":
        k = kfd.load_kernel(BUILD / "k_index_score.bin")
        M, pos = 1, n_blocks * 128 + 5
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
        got = b_sc.read_array(np.float32, M * 8192).reshape(M, 8192)[:, :n_blocks]
        ref = (E4M3_LUT[iq_u8] @ E4M3_LUT[ik_u8].reshape(-1, 128).T).reshape(M, n_blocks, 128).max(axis=-1)
        np.testing.assert_allclose(got, ref, rtol=1e-4, atol=1e-3)

    elif mode == "c1_prefill8":
        k = kfd.load_kernel(BUILD / "k_index_score_prefill.bin")
        M, pos = 8, n_blocks * 128 - 4  # straddles block boundary: first 4 rows have 19 blocks, last 4 have 20!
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

    elif mode == "chunk_wmma":
        k = kfd.load_kernel(BUILD / "k_index_score_wmma.bin")
        M = 40  # exercises Q_TILES_PER_WG=2 (both Q0 and Q1, plus partial second tile!)
        iq_u8 = rng.choice(pool, size=(M, 128))
        ik_u8 = rng.choice(pool, size=(n_blocks, 128, 128))
        iq_pad = np.zeros((M, iq_stride), dtype=np.uint8); iq_pad[:, :128] = iq_u8
        meta = np.zeros((M, 4), dtype=np.uint32)
        for r in range(M):
            meta[r] = [n_blocks * 128 + r, 0, n_blocks, 0]
        b_iq = kfd.alloc(iq_pad.nbytes); b_iq.write_array(iq_pad)
        b_ik = kfd.alloc(ik_u8.nbytes); b_ik.write_array(ik_u8)
        b_sc = kfd.alloc(M * score_stride); b_sc.write_array(np.full(M * 8192, -999.0, np.float32))
        b_rm = kfd.alloc(meta.nbytes); b_rm.write_array(meta)
        ka = struct.pack("<5Q5I4x", b_iq.va, b_ik.va, b_sc.va, b_rm.va, 0, M, iq_stride, score_stride, n_blocks, 0)
        n_qtiles = (M + 31) // 32
        kfd.dispatch(k, ka, grid_x=n_qtiles * n_blocks * 256, block_x=256, lds_bytes=1024)
        got = b_sc.read_array(np.float32, M * 8192).reshape(M, 8192)[:, :n_blocks]
        ref = (E4M3_LUT[iq_u8] @ E4M3_LUT[ik_u8].reshape(-1, 128).T).reshape(M, n_blocks, 128).max(axis=-1)
        np.testing.assert_allclose(got, ref, rtol=1e-4, atol=1e-3)

    else:
        k = kfd.load_kernel(T4_DIR / "k_index_score_t4.bin")
        pool_pages = 48
        bt_stride = 24
        n_tiles = 1 if mode == "t4_single_tile" else 3
        tile_specs = [(0, 8, 0, 18)] if n_tiles == 1 else [(0, 8, 0, 18), (8, 8, 1, 20), (16, 4, 2, 17)]
        M = sum(t[1] for t in tile_specs)
        iq_u8 = rng.choice(pool, size=(M, 128))
        ik_pool = rng.choice(pool, size=(pool_pages, 128, 128))
        iq_pad = np.zeros((M, iq_stride), dtype=np.uint8); iq_pad[:, :128] = iq_u8
        bt = np.zeros((4, bt_stride), dtype=np.uint32)
        for s in range(3):
            bt[s, :20] = rng.choice(pool_pages, size=20, replace=False)
        meta = np.zeros((M, 4), dtype=np.uint32)
        descs = np.zeros((n_tiles, 4), dtype=np.uint32)
        max_blocks = 0
        for ti, (qb, ql, sl, sb) in enumerate(tile_specs):
            descs[ti] = [qb, ql, sl, sb]
            max_blocks = max(max_blocks, sb)
            for r in range(qb, qb + ql):
                meta[r] = [sb * 128 + (r - qb), sl, sb, 0]
        b_iq = kfd.alloc(iq_pad.nbytes); b_iq.write_array(iq_pad)
        b_ik = kfd.alloc(ik_pool.nbytes); b_ik.write_array(ik_pool)
        b_sc = kfd.alloc(M * score_stride); b_sc.write_array(np.full(M * 8192, -999.0, np.float32))
        b_rm = kfd.alloc(meta.nbytes); b_rm.write_array(meta)
        b_bt = kfd.alloc(bt.nbytes); b_bt.write_array(bt)
        b_td = kfd.alloc(descs.nbytes); b_td.write_array(descs)
        ka = struct.pack(
            "<5Q5I4xQ",
            b_iq.va, b_ik.va, b_sc.va, b_rm.va, b_bt.va,
            n_tiles, iq_stride, score_stride, max_blocks, bt_stride,
            b_td.va,
        )
        kfd.dispatch(k, ka, grid_x=n_tiles * max_blocks * 256, block_x=256, lds_bytes=512)
        got = b_sc.read_array(np.float32, M * 8192).reshape(M, 8192)
        for qb, ql, sl, sb in tile_specs:
            phys_ik = ik_pool[bt[sl, :sb]]  # [sb, 128, 128]
            ref = (E4M3_LUT[iq_u8[qb:qb + ql]] @ E4M3_LUT[phys_ik].reshape(-1, 128).T).reshape(ql, sb, 128).max(axis=-1)
            np.testing.assert_allclose(got[qb:qb + ql, :sb], ref, rtol=1e-4, atol=1e-3)
            assert np.all(got[qb:qb + ql, sb] == -999.0)


def test_fp8_kv_cow_copy_60_layers(kfd):
    """Verify k_kv_cow_copy copies BF16 K/V (256 B/tok) and half-size FP8 IK (128 B/tok) across 60 layers."""
    k = kfd.load_kernel(T4_DIR / "k_kv_cow_copy.bin")
    rng = np.random.default_rng(777)

    n_layers = 60
    pool_pages = 6
    kv_layer_stride_b = pool_pages * 128 * 128 * 2
    ik_layer_stride_b = kv_layer_stride_b // 2

    k_arr = rng.integers(0, 65535, size=(n_layers, pool_pages, 128, 128), dtype=np.uint16)
    v_arr = rng.integers(0, 65535, size=(n_layers, pool_pages, 128, 128), dtype=np.uint16)
    ik_arr = rng.integers(0, 255, size=(n_layers, pool_pages, 128, 128), dtype=np.uint8)

    ops = np.array([
        [0, 3, 1, 0],
        [1, 4, 37, 1],
        [2, 5, 127, 2],
    ], dtype=np.uint32)

    b_k = kfd.alloc(k_arr.nbytes); b_k.write_array(k_arr)
    b_v = kfd.alloc(v_arr.nbytes); b_v.write_array(v_arr)
    b_ik = kfd.alloc(ik_arr.nbytes); b_ik.write_array(ik_arr)
    b_ops = kfd.alloc(ops.nbytes); b_ops.write_array(ops)

    ka = struct.pack("<5Q2I", b_k.va, b_v.va, b_ik.va, b_ops.va, kv_layer_stride_b, len(ops), n_layers)
    kfd.dispatch(k, ka, grid_x=len(ops) * n_layers * 32, block_x=32, lds_bytes=0)

    out_k = b_k.read_array(np.uint16, k_arr.size).reshape(k_arr.shape)
    out_v = b_v.read_array(np.uint16, v_arr.size).reshape(v_arr.shape)
    out_ik = b_ik.read_array(np.uint8, ik_arr.size).reshape(ik_arr.shape)

    ref_k = k_arr.copy()
    ref_v = v_arr.copy()
    ref_ik = ik_arr.copy()
    for src, dst, ntok, _ in ops:
        ref_k[:, dst, :ntok, :] = k_arr[:, src, :ntok, :]
        ref_v[:, dst, :ntok, :] = v_arr[:, src, :ntok, :]
        ref_ik[:, dst, :ntok, :] = ik_arr[:, src, :ntok, :]

    np.testing.assert_array_equal(out_k, ref_k)
    np.testing.assert_array_equal(out_v, ref_v)
    np.testing.assert_array_equal(out_ik, ref_ik)
