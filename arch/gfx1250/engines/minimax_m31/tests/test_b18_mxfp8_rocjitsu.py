"""Portable CPU ROCjitsu test suite for B18 large-chunk OCP MXFP8 W8A16 GEMM kernels:
  1. k_gemm_mxfp8_bf16.bin   (linear: single or grouped Q/K/V/IQ/IK, O, dense/shared down)
  2. k_gemm_mxfp8_swiglu.bin (fused gate/up + SwiGLU-OAI: dense and shared MLP)

Run inside Mirage (CPU only, <= 2 threads):
  ROCR_VISIBLE_DEVICES="" HIP_VISIBLE_DEVICES="" CUDA_VISIBLE_DEVICES="" \
  mirage run --in-process --profile mi450x --wait-checking all --cpu-thread-budget 2 -- \
    python3 -m pytest -v -s arch/gfx1250/engines/minimax_m31/tests/test_b18_mxfp8_rocjitsu.py
"""
from __future__ import annotations

import os
import struct
import sys
from pathlib import Path

import numpy as np
import pytest

_HERE = Path(__file__).resolve().parent
_REPO = _HERE.parents[4]
sys.path.insert(0, str(_REPO))
from tests.rocjitsu.harness import RocjitsuKFD

BUILD = Path(os.environ.get("MINIMAX_PREFILL_BUILD", str(_HERE.parent / "build" / "prefill_wip")))
REQUIRED_BINS = ("k_gemm_mxfp8_bf16.bin", "k_gemm_mxfp8_swiglu.bin")


def _f32_to_bf16(x: np.ndarray) -> np.ndarray:
    u = np.asarray(x, dtype=np.float32).view(np.uint32)
    lsb = (u >> 16) & np.uint32(1)
    u = u + np.uint32(0x7FFF) + lsb
    return (u >> 16).astype(np.uint16)


def _bf16_to_f32(x: np.ndarray) -> np.ndarray:
    return (np.asarray(x, dtype=np.uint16).astype(np.uint32) << 16).view(np.float32)


def _build_e4m3_lut() -> np.ndarray:
    """Independent OCP FP8 E4M3FN lookup table (bias=7, 0x7F/0xFF = NaN, no Inf)."""
    lut = np.zeros(256, dtype=np.float64)
    for b in range(256):
        s = -1.0 if (b & 0x80) else 1.0
        e = (b >> 3) & 0x0F
        m = b & 0x07
        if e == 15 and m == 7:
            lut[b] = np.nan
        elif e == 0:
            lut[b] = s * (m / 8.0) * (2.0 ** -6)
        else:
            lut[b] = s * (1.0 + m / 8.0) * (2.0 ** (e - 7))
    return lut


E4M3_LUT = _build_e4m3_lut()
# Valid finite non-NaN E4M3FN byte codes (excluding 0x7F and 0xFF)
VALID_E4M3_CODES = np.array([b for b in range(256) if (b & 0x7F) != 0x7F], dtype=np.uint8)
# Moderate-magnitude finite E4M3FN codes (exponents 4..10 -> values ~0.125..15.0) for well-conditioned random tests
RAND_E4M3_CODES = np.array(
    [b for b in range(256) if 4 <= ((b >> 3) & 0x0F) <= 10], dtype=np.uint8
)


def _dequant_mxfp8_fp64(W_u8: np.ndarray, S_u8: np.ndarray) -> np.ndarray:
    """Independent FP64 OCP MXFP8 dequantization: W[N, K] * 2^(S[N, K/32] - 127)."""
    N, K = W_u8.shape
    w = E4M3_LUT[W_u8].reshape(N, K // 32, 32)
    sc = np.ldexp(1.0, S_u8.astype(np.int32) - 127)[:, :, None]
    return (w * sc).reshape(N, K)


def _swiglu_oai_fp64(gate: np.ndarray, up: np.ndarray) -> np.ndarray:
    g = np.minimum(gate, 7.0)
    u = np.clip(up, -7.0, 7.0) + 1.0
    z = np.clip(-1.702 * g, -80.0, 80.0)
    sig = 1.0 / (1.0 + np.exp(z))
    return g * sig * u


def _rel_l2(a: np.ndarray, b: np.ndarray) -> float:
    a64 = np.asarray(a, dtype=np.float64)
    b64 = np.asarray(b, dtype=np.float64)
    d = float(np.linalg.norm(b64))
    return float(np.linalg.norm(a64 - b64) / d) if d > 0 else float(np.linalg.norm(a64 - b64))


def _rand_bf16(rng: np.random.Generator, shape, scale: float = 0.5) -> np.ndarray:
    return _f32_to_bf16(rng.standard_normal(shape).astype(np.float32) * scale)


def _rand_mxfp8(rng: np.random.Generator, N: int, K: int, scale_lo: int = 120, scale_hi: int = 129):
    W = rng.choice(RAND_E4M3_CODES, size=(N, K)).astype(np.uint8)
    S = rng.integers(scale_lo, scale_hi + 1, size=(N, K // 32), dtype=np.uint8)
    return W, S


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


def _pack_proj_desc(y_va: int, w_va: int, s_va: int, N: int, y_stride_b: int) -> bytes:
    return struct.pack("<3Q2I", y_va, w_va, s_va, N, y_stride_b)


def _pack_linear_ka(projs_va: int, x_va: int, M: int, K: int, x_stride_b: int, n_projs: int, total_n_tiles: int, flags: int = 0) -> bytes:
    return struct.pack("<2Q6IQ", projs_va, x_va, M, K, x_stride_b, n_projs, total_n_tiles, flags, 0)


def _pack_swiglu_ka(out_va, wg_va, sg_va, wu_va, su_va, x_va, M, N, K, out_stride_b, x_stride_b) -> bytes:
    return struct.pack("<6Q6I", out_va, wg_va, sg_va, wu_va, su_va, x_va, M, N, K, out_stride_b, x_stride_b, 0)


# ----------------------------------------------------------------------------
# 1. One-Hot Basis Test Over EVERY K Position + Mixed Scales (Linear & SwiGLU)
# ----------------------------------------------------------------------------
def test_onehot_every_k_position_and_mixed_scales(kfd, kernels):
    # Linear: K=256 (8 E8M0 blocks), N=64 (full 2x2 wave N_TILE), M=256 (one-hot e_k for every k!)
    M, N, K = 256, 64, 256
    x_f32 = np.eye(K, dtype=np.float32)
    x_bf16 = _f32_to_bf16(x_f32)

    # Distinct non-zero FP8 code per (n, k) and distinct mixed E8M0 scale per (n, blk)
    nonzero_codes = np.array([b for b in RAND_E4M3_CODES if (b & 0x7F) != 0], dtype=np.uint8)
    idx = (np.arange(N)[:, None] * 13 + np.arange(K)[None, :] * 7) % len(nonzero_codes)
    W = nonzero_codes[idx]
    S = (118 + ((np.arange(N)[:, None] * 3 + np.arange(K // 32)[None, :] * 5) % 16)).astype(np.uint8)

    x_b = kfd.alloc(x_bf16.nbytes)
    w_b = kfd.alloc(W.nbytes)
    s_b = kfd.alloc(S.nbytes)
    y_b = kfd.alloc(M * N * 2)
    pd_b = kfd.alloc(32)
    x_b.write_array(x_bf16)
    w_b.write_array(W)
    s_b.write_array(S)
    y_b.write_array(np.zeros((M, N), dtype=np.uint16))
    pd_b.write_array(np.frombuffer(_pack_proj_desc(y_b.va, w_b.va, s_b.va, N, N * 2), dtype=np.uint8))

    n_mtiles = (M + 63) // 64
    kfd.dispatch(
        kernels["k_gemm_mxfp8_bf16"],
        _pack_linear_ka(pd_b.va, x_b.va, M, K, K * 2, 1, N // 64, 0),
        grid_x=n_mtiles * (N // 64) * 128,
        block_x=128,
        lds_bytes=6400,
    )
    got_bf16 = y_b.read_array(np.uint16, (M, N))
    ref_f64 = _dequant_mxfp8_fp64(W, S).T  # [K, N] == [M, N]
    ref_bf16 = _f32_to_bf16(ref_f64.astype(np.float32))
    mismatches = int(np.count_nonzero(got_bf16 != ref_bf16))
    print(f"\n[B18 one-hot linear K={K}, N={N}] exact BF16 mismatches = {mismatches}/{M * N}")
    assert mismatches == 0

    # SwiGLU one-hot over K=128, N=64 with distinct W_gate/S_gate vs W_up/S_up
    Ms, Ns, Ks = 128, 64, 128
    xs_bf16 = _f32_to_bf16(np.eye(Ks, dtype=np.float32))
    rng = np.random.default_rng(1801)
    Wg, Sg = _rand_mxfp8(rng, Ns, Ks, 122, 127)
    Wu, Su = _rand_mxfp8(rng, Ns, Ks, 122, 127)

    xs_b = kfd.alloc(xs_bf16.nbytes)
    wg_b = kfd.alloc(Wg.nbytes)
    sg_b = kfd.alloc(Sg.nbytes)
    wu_b = kfd.alloc(Wu.nbytes)
    su_b = kfd.alloc(Su.nbytes)
    ys_b = kfd.alloc(Ms * Ns * 2)
    xs_b.write_array(xs_bf16)
    wg_b.write_array(Wg)
    sg_b.write_array(Sg)
    wu_b.write_array(Wu)
    su_b.write_array(Su)
    ys_b.write_array(np.zeros((Ms, Ns), dtype=np.uint16))

    kfd.dispatch(
        kernels["k_gemm_mxfp8_swiglu"],
        _pack_swiglu_ka(ys_b.va, wg_b.va, sg_b.va, wu_b.va, su_b.va, xs_b.va, Ms, Ns, Ks, Ns * 2, Ks * 2),
        grid_x=((Ms + 63) // 64) * (Ns // 64) * 128,
        block_x=128,
        lds_bytes=6400,
    )
    got_s = _bf16_to_f32(ys_b.read_array(np.uint16, (Ms, Ns)))
    ref_s = _swiglu_oai_fp64(_dequant_mxfp8_fp64(Wg, Sg).T, _dequant_mxfp8_fp64(Wu, Su).T)
    rel = _rel_l2(got_s, ref_s)
    print(f"[B18 one-hot SwiGLU K={Ks}, N={Ns}] rel_L2 = {rel:.6e}")
    assert rel < 3e-3


# ----------------------------------------------------------------------------
# 2. Grouped Q/K/V/IQ/IK (5 projections in 1 dispatch) + O + Shared/Dense Down
# ----------------------------------------------------------------------------
def test_grouped_qkv_iq_ik_and_o_and_down(kfd, kernels):
    rng = np.random.default_rng(1802)
    # 5 grouped projections sharing x: Q(256), K(128), V(128), IQ(128), IK(128), partial tail M=73!
    M, K = 73, 512
    x_stride_b = 12288  # test non-compact MM_ROW_BYTES stride!
    x_bf16 = _rand_bf16(rng, (M, K), scale=0.35)
    x_padded = np.zeros((M, x_stride_b // 2), dtype=np.uint16)
    x_padded[:, :K] = x_bf16
    x_b = kfd.alloc(x_padded.nbytes)
    x_b.write_array(x_padded)

    specs = [
        ("Q",  256, 4096),   # non-compact stride
        ("K",  128, 256),    # compact stride
        ("V",  128, 12288),  # MM_ROW_BYTES stride
        ("IQ", 128, 256),
        ("IK", 128, 512),
    ]
    descs = bytearray()
    bufs = []
    total_ntiles = 0
    for name, N, y_stride_b in specs:
        W, S = _rand_mxfp8(rng, N, K, 120, 127)
        w_b = kfd.alloc(W.nbytes)
        s_b = kfd.alloc(S.nbytes)
        y_b = kfd.alloc(M * y_stride_b)
        w_b.write_array(W)
        s_b.write_array(S)
        y_b.write_array(np.full((M, y_stride_b // 2), 0xBEEF, dtype=np.uint16))
        descs.extend(_pack_proj_desc(y_b.va, w_b.va, s_b.va, N, y_stride_b))
        bufs.append((name, N, y_stride_b, W, S, y_b))
        total_ntiles += N // 64

    pd_b = kfd.alloc(len(descs))
    pd_b.write_array(np.frombuffer(descs, dtype=np.uint8))

    n_mtiles = (M + 63) // 64
    kfd.dispatch(
        kernels["k_gemm_mxfp8_bf16"],
        _pack_linear_ka(pd_b.va, x_b.va, M, K, x_stride_b, len(specs), total_ntiles, 0),
        grid_x=n_mtiles * total_ntiles * 128,
        block_x=128,
        lds_bytes=6400,
    )

    x_f64 = _bf16_to_f32(x_bf16).astype(np.float64)
    for name, N, y_stride_b, W, S, y_b in bufs:
        raw = y_b.read_array(np.uint16, (M, y_stride_b // 2))
        got = _bf16_to_f32(raw[:, :N])
        # Verify padding past N was untouched!
        if y_stride_b // 2 > N:
            assert (raw[:, N:] == 0xBEEF).all(), f"{name} overwrote row padding!"
        ref = x_f64 @ _dequant_mxfp8_fp64(W, S).T
        rel = _rel_l2(got, ref)
        print(f"[B18 grouped {name} M={M}, N={N}, K={K}] rel_L2 = {rel:.6e}")
        assert rel < 3e-3

    # O projection shape (K=2048) & shared down shape (K=768)
    for label, M2, N2, K2 in (("O_proj", 65, 256, 2048), ("Shared_down", 17, 256, 768)):
        x2 = _rand_bf16(rng, (M2, K2), scale=0.25)
        W2, S2 = _rand_mxfp8(rng, N2, K2, 120, 126)
        x2_b = kfd.alloc(x2.nbytes)
        w2_b = kfd.alloc(W2.nbytes)
        s2_b = kfd.alloc(S2.nbytes)
        y2_b = kfd.alloc(M2 * N2 * 2)
        p2_b = kfd.alloc(32)
        x2_b.write_array(x2)
        w2_b.write_array(W2)
        s2_b.write_array(S2)
        p2_b.write_array(np.frombuffer(_pack_proj_desc(y2_b.va, w2_b.va, s2_b.va, N2, N2 * 2), dtype=np.uint8))
        kfd.dispatch(
            kernels["k_gemm_mxfp8_bf16"],
            _pack_linear_ka(p2_b.va, x2_b.va, M2, K2, K2 * 2, 1, N2 // 64, 0),
            grid_x=((M2 + 63) // 64) * (N2 // 64) * 128,
            block_x=128,
            lds_bytes=6400,
        )
        got2 = _bf16_to_f32(y2_b.read_array(np.uint16, (M2, N2)))
        ref2 = _bf16_to_f32(x2).astype(np.float64) @ _dequant_mxfp8_fp64(W2, S2).T
        rel2 = _rel_l2(got2, ref2)
        print(f"[B18 {label} M={M2}, N={N2}, K={K2}] rel_L2 = {rel2:.6e}")
        assert rel2 < 3e-3


# ----------------------------------------------------------------------------
# 3. Fused SwiGLU-OAI (Shared Expert N=768 & Clamping Extremes)
# ----------------------------------------------------------------------------
def test_swiglu_shared_n768_and_clamping(kfd, kernels):
    rng = np.random.default_rng(1803)
    M, N, K = 73, 768, 256
    # Use larger scale so gate/up regularly exceed +/-7.0 clamp limits!
    x = _rand_bf16(rng, (M, K), scale=1.2)
    Wg, Sg = _rand_mxfp8(rng, N, K, 123, 128)
    Wu, Su = _rand_mxfp8(rng, N, K, 123, 128)

    x_b = kfd.alloc(x.nbytes)
    wg_b = kfd.alloc(Wg.nbytes)
    sg_b = kfd.alloc(Sg.nbytes)
    wu_b = kfd.alloc(Wu.nbytes)
    su_b = kfd.alloc(Su.nbytes)
    out_b = kfd.alloc(M * N * 2)
    x_b.write_array(x)
    wg_b.write_array(Wg)
    sg_b.write_array(Sg)
    wu_b.write_array(Wu)
    su_b.write_array(Su)

    kfd.dispatch(
        kernels["k_gemm_mxfp8_swiglu"],
        _pack_swiglu_ka(out_b.va, wg_b.va, sg_b.va, wu_b.va, su_b.va, x_b.va, M, N, K, N * 2, K * 2),
        grid_x=((M + 63) // 64) * (N // 64) * 128,
        block_x=128,
        lds_bytes=6400,
    )
    got = _bf16_to_f32(out_b.read_array(np.uint16, (M, N)))
    x64 = _bf16_to_f32(x).astype(np.float64)
    g64 = x64 @ _dequant_mxfp8_fp64(Wg, Sg).T
    u64 = x64 @ _dequant_mxfp8_fp64(Wu, Su).T
    # Verify both upper and lower clamps were actually exercised
    assert float(g64.max()) > 7.5 and float(u64.max()) > 7.5 and float(u64.min()) < -7.5
    ref = _swiglu_oai_fp64(g64, u64)
    rel = _rel_l2(got, ref)
    print(f"[B18 SwiGLU M={M}, N={N}, K={K}] rel_L2 = {rel:.6e}")
    assert rel < 3e-3


# ----------------------------------------------------------------------------
# 4. Chunk-Size Invariance: Full M=1024 vs M=64, M=8, M=1 (100% BIT-EXACT)
# ----------------------------------------------------------------------------
def test_chunk_size_invariance_1_8_64_1024(kfd, kernels):
    rng = np.random.default_rng(1804)
    M_full, N, K = 1024, 128, 256
    x_all = _rand_bf16(rng, (M_full, K), scale=0.4)
    Wg, Sg = _rand_mxfp8(rng, N, K, 120, 127)
    Wu, Su = _rand_mxfp8(rng, N, K, 120, 127)

    wg_b = kfd.alloc(Wg.nbytes)
    sg_b = kfd.alloc(Sg.nbytes)
    wu_b = kfd.alloc(Wu.nbytes)
    su_b = kfd.alloc(Su.nbytes)
    wg_b.write_array(Wg)
    sg_b.write_array(Sg)
    wu_b.write_array(Wu)
    su_b.write_array(Su)

    def run_lin(x_sub: np.ndarray) -> np.ndarray:
        m = x_sub.shape[0]
        xb = kfd.alloc(x_sub.nbytes)
        yb = kfd.alloc(m * N * 2)
        pb = kfd.alloc(32)
        xb.write_array(x_sub)
        pb.write_array(np.frombuffer(_pack_proj_desc(yb.va, wg_b.va, sg_b.va, N, N * 2), dtype=np.uint8))
        kfd.dispatch(
            kernels["k_gemm_mxfp8_bf16"],
            _pack_linear_ka(pb.va, xb.va, m, K, K * 2, 1, N // 64, 0),
            grid_x=((m + 63) // 64) * (N // 64) * 128,
            block_x=128,
            lds_bytes=6400,
        )
        return yb.read_array(np.uint16, (m, N))

    def run_sw(x_sub: np.ndarray) -> np.ndarray:
        m = x_sub.shape[0]
        xb = kfd.alloc(x_sub.nbytes)
        yb = kfd.alloc(m * N * 2)
        xb.write_array(x_sub)
        kfd.dispatch(
            kernels["k_gemm_mxfp8_swiglu"],
            _pack_swiglu_ka(yb.va, wg_b.va, sg_b.va, wu_b.va, su_b.va, xb.va, m, N, K, N * 2, K * 2),
            grid_x=((m + 63) // 64) * (N // 64) * 128,
            block_x=128,
            lds_bytes=6400,
        )
        return yb.read_array(np.uint16, (m, N))

    lin_1024 = run_lin(x_all)
    sw_1024 = run_sw(x_all)

    # Verify accuracy of M=1024 against FP64 reference
    x64 = _bf16_to_f32(x_all).astype(np.float64)
    g64 = x64 @ _dequant_mxfp8_fp64(Wg, Sg).T
    u64 = x64 @ _dequant_mxfp8_fp64(Wu, Su).T
    assert _rel_l2(_bf16_to_f32(lin_1024), g64) < 3e-3
    assert _rel_l2(_bf16_to_f32(sw_1024), _swiglu_oai_fp64(g64, u64)) < 3e-3

    # Bit-exact invariance across M=1, M=8, M=64 slices from start, middle, and tail of M=1024!
    for start, sub_m in ((0, 1), (1023, 1), (509, 8), (960, 64), (500, 64)):
        np.testing.assert_array_equal(run_lin(x_all[start : start + sub_m]), lin_1024[start : start + sub_m])
        np.testing.assert_array_equal(run_sw(x_all[start : start + sub_m]), sw_1024[start : start + sub_m])
