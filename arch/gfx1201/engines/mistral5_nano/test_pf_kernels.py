#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""
test_pf_kernels.py - Live-GPU Numerical Parity & Throughput Verifier for ALL
Mistral 5 Nano Wide-M WMMA Prefill RDNA4 (gfx1201) Pure-ASM Kernels.

Usage:
  PLASM_KFD_NODE=2 python3 test_pf_kernels.py [--mode all|parity|bench]
"""

import argparse
import struct
import subprocess
from pathlib import Path

import numpy as np

ROOFLINE_GBS = 632.0
ROOFLINE_INT8_TOPS = 380.0
ROOFLINE_BF16_TFLOPS = 190.0
K_GRID_STEP = 4.0 * 887.0 / 131072.0
MUL24 = 0x00DCD12D

KID_PF_K12 = 0
KID_PF_K12_CRELU2 = 1
KID_PF_BF16 = 2
KID_PF_ROUTER = 3
KID_PF_MOE_W1 = 4
KID_PF_MOE_W2 = 5
KID_PF_GDP3 = 6
KID_PF_DSA = 7

# Precompute 65536-entry EXL3-INT8 codebook LUT
_S = np.arange(65536, dtype=np.uint32)
_X = (_S * np.uint32(MUL24)) & np.uint32(0xFFFFFFFF)
_BSUM = (
    (_X & 0xFF).astype(np.int32)
    + ((_X >> 8) & 0xFF).astype(np.int32)
    + ((_X >> 16) & 0xFF).astype(np.int32)
    + ((_X >> 24) & 0xFF).astype(np.int32)
)
EXL3_I8_LUT = ((_BSUM - 509) >> 2).astype(np.int8)


# Precompute 256-entry OCP FP8 E4M3FN decode LUT
def _build_fp8_lut():
    lut = np.zeros(256, dtype=np.float32)
    for c in range(256):
        sign = -1.0 if (c & 0x80) else 1.0
        mag = c & 0x7F
        if mag == 0x7F:
            lut[c] = np.nan
        elif mag < 8:
            lut[c] = sign * (mag * (2.0**-9))
        else:
            exp = (mag >> 3) - 7
            mant = 1.0 + (mag & 7) / 8.0
            lut[c] = sign * mant * (2.0**exp)
    return lut


FP8_E4M3_LUT = _build_fp8_lut()


def f32_to_fp8_e4m3(x: np.ndarray) -> np.ndarray:
    """Exact OCP FP8 E4M3FN RNE encoder matching GFX12 hardware v_cvt_pk_fp8_f32."""
    u = np.ascontiguousarray(x, dtype=np.float32).view(np.uint32)
    sign = ((u >> np.uint32(24)) & np.uint32(0x80)).astype(np.uint8)
    mag = u & np.uint32(0x7FFFFFFF)
    # Normal path
    lsb = (mag >> np.uint32(20)) & np.uint32(1)
    qn = (mag + np.uint32(0x0007FFFF) + lsb) >> np.uint32(20)
    cn = np.minimum(np.maximum(qn.astype(np.int32) - 960, 0), 0x7E).astype(np.uint8)
    # Subnormal path
    a = mag.view(np.float32)
    cb = np.minimum(np.rint(a * np.float32(512.0)).astype(np.int32), 8).astype(np.uint8)
    code = np.where(mag < np.uint32(0x3C800000), cb, cn)
    out = (sign | code).astype(np.uint8)
    out = np.where(mag > np.uint32(0x7F800000), np.uint8(0x7F), out)
    return out


def fwht128_unnorm(x: np.ndarray) -> np.ndarray:
    orig_shape = x.shape
    a = x.astype(np.float32).reshape(-1, 128).copy()
    h = 1
    while h < 128:
        a = a.reshape(-1, 128 // (2 * h), 2, h)
        u = a[:, :, 0, :].copy()
        v = a[:, :, 1, :].copy()
        a[:, :, 0, :] = u + v
        a[:, :, 1, :] = u - v
        a = a.reshape(-1, 128)
        h <<= 1
    return a.reshape(orig_shape)


def bf16r_f32(x: np.ndarray) -> np.ndarray:
    u = np.ascontiguousarray(x, dtype=np.float32).view(np.uint32)
    lsb = (u >> np.uint32(16)) & np.uint32(1)
    u = (u + np.uint32(0x7FFF) + lsb) & np.uint32(0xFFFF0000)
    return u.view(np.float32)


def f32_to_bf16_u16(x: np.ndarray) -> np.ndarray:
    return (bf16r_f32(x).view(np.uint32) >> np.uint32(16)).astype(np.uint16)


def bf16_u16_to_f32(b: np.ndarray) -> np.ndarray:
    return (b.astype(np.uint32) << np.uint32(16)).view(np.float32)


def ref_clamped_relu2(x: np.ndarray) -> np.ndarray:
    t = bf16r_f32(np.float32(16.0) * np.tanh(x.astype(np.float32) / np.float32(16.0)))
    m = np.maximum(t, np.float32(0.0))
    return bf16r_f32(m * m)


def decode_exl3_tiles_i8(trellis_u32: np.ndarray, K2: int, K: int, N: int) -> np.ndarray:
    nbits = 128 * K2
    nwords = 4 * K2
    kt_n, nt_n = K // 16, N // 16
    tw = trellis_u32.reshape(kt_n, nt_n, nwords)
    t = np.arange(256, dtype=np.int64)
    lane = t >> 3
    j = t & 7
    rk = 8 * (lane >> 4) + j
    cn = lane & 15
    p0 = ((((t + 1) * K2) >> 1) - 16) % nbits
    wi = (p0 >> 5).astype(np.int64)
    wi1 = (wi + 1) % nwords
    sh = (48 - (p0 & 31)).astype(np.uint64)
    w0 = tw[:, :, wi].astype(np.uint64)
    w1 = tw[:, :, wi1].astype(np.uint64)
    merged = (w0 << np.uint64(32)) | w1
    st = ((merged >> sh[None, None, :]) & np.uint64(0xFFFF)).astype(np.uint32)
    q_tiles = EXL3_I8_LUT[st]
    Q = np.empty((kt_n, nt_n, 16, 16), dtype=np.int8)
    Q[:, :, rk, cn] = q_tiles
    return Q.transpose(0, 2, 1, 3).reshape(K, N)


def exl3_matmul_ref(x_f32, trellis_u32, suh_f16, svh_f16, K2, K, N, quantize_act=True):
    Q = decode_exl3_tiles_i8(trellis_u32, K2, K, N)
    suh = suh_f16.astype(np.float32)
    svh = svh_f16.astype(np.float32)
    M = x_f32.shape[0]
    k_out_scale = np.float32(((1.0 / 128.0) * K_GRID_STEP) / 126.999)
    xh_raw = fwht128_unnorm(x_f32 * suh[None, :])
    if not quantize_act:
        y_rot = (xh_raw * np.float32(1.0 / 128.0)) @ (Q.astype(np.float32) * np.float32(K_GRID_STEP))
        return fwht128_unnorm(y_rot) * svh[None, :]
    acc = np.zeros((M, N), dtype=np.float32)
    for kb in range(K // 128):
        blk = xh_raw[:, kb * 128 : (kb + 1) * 128]
        amax = np.maximum(np.max(np.abs(blk), axis=1, keepdims=True), np.float32(1e-12))
        inv_sc = np.float32(126.999) * (np.float32(1.0) / amax)
        qx = np.rint(blk * inv_sc).astype(np.int32)
        dot_i32 = qx @ Q[kb * 128 : (kb + 1) * 128, :].astype(np.int32)
        acc += amax * dot_i32.astype(np.float32)
    return fwht128_unnorm(acc) * k_out_scale * svh[None, :]


def ref_router_top10(logits, biases):
    M = logits.shape[0]
    s = 1.0 / (1.0 + np.exp(-logits.astype(np.float64)))
    key = s.astype(np.float32) + (biases[None, :] if biases is not None else 0.0)
    topk_ids = np.zeros((M, 10), dtype=np.uint32)
    topk_w = np.zeros((M, 10), dtype=np.float32)
    for t in range(M):
        # Exact smaller-e tie-breaking: sort by (-key, e)
        order = sorted(range(512), key=lambda e: (-float(key[t, e]), e))[:10]
        topk_ids[t] = order
        sw = s[t, order].astype(np.float32)
        ssum = float(np.sum(sw))
        topk_w[t] = (sw * np.float32(3.16 / ssum)) if ssum > 0 else 0.0
    return topk_ids, topk_w


def ref_gdp3_chunk(
    q_in,
    k_in,
    v_in,
    gate_in,
    decay_logit,
    beta_logit,
    q_cw,
    k_cw,
    v_cw,
    q_st,
    k_st,
    v_st,
    S_mat,
    A_log,
    dt_bias,
    o_norm,
):
    rows, H, _ = q_in.shape
    q_st = q_st.copy()
    k_st = k_st.copy()
    v_st = v_st.copy()
    S = S_mat.copy()
    out = np.zeros((rows, H, 64), dtype=np.float32)

    q_w = bf16_u16_to_f32(q_cw)
    k_w = bf16_u16_to_f32(k_cw)
    v_w = bf16_u16_to_f32(v_cw)
    a_log_f = bf16_u16_to_f32(A_log)
    dt_b_f = bf16_u16_to_f32(dt_bias)
    on_f = bf16_u16_to_f32(o_norm)

    def silu(x):
        return x / (1.0 + np.exp(-x))

    for r in range(rows):
        for h in range(H):
            # q conv1d + silu + l2 * 1/sqrt(128)
            xq = q_in[r, h]
            qc = (
                q_st[h, :, 0] * q_w[h, :, 0]
                + q_st[h, :, 1] * q_w[h, :, 1]
                + q_st[h, :, 2] * q_w[h, :, 2]
                + xq * q_w[h, :, 3]
            )
            q_st[h, :, 0] = q_st[h, :, 1]
            q_st[h, :, 1] = q_st[h, :, 2]
            q_st[h, :, 2] = xq
            qc = silu(qc)
            q_hat = qc / np.sqrt(np.sum(qc * qc) + 1e-6) / np.sqrt(128.0)

            k_hat = np.zeros((3, 128), dtype=np.float32)
            for u in range(3):
                xk = k_in[r, h, u]
                kc = (
                    k_st[h, u, :, 0] * k_w[h, u, :, 0]
                    + k_st[h, u, :, 1] * k_w[h, u, :, 1]
                    + k_st[h, u, :, 2] * k_w[h, u, :, 2]
                    + xk * k_w[h, u, :, 3]
                )
                k_st[h, u, :, 0] = k_st[h, u, :, 1]
                k_st[h, u, :, 1] = k_st[h, u, :, 2]
                k_st[h, u, :, 2] = xk
                kc = silu(kc)
                k_hat[u] = kc / np.sqrt(np.sum(kc * kc) + 1e-6)

            v_conv = np.zeros((3, 64), dtype=np.float32)
            for u in range(3):
                xv = v_in[r, h, u]
                vc = (
                    v_st[h, u, :, 0] * v_w[h, u, :, 0]
                    + v_st[h, u, :, 1] * v_w[h, u, :, 1]
                    + v_st[h, u, :, 2] * v_w[h, u, :, 2]
                    + xv * v_w[h, u, :, 3]
                )
                v_st[h, u, :, 0] = v_st[h, u, :, 1]
                v_st[h, u, :, 1] = v_st[h, u, :, 2]
                v_st[h, u, :, 2] = xv
                v_conv[u] = silu(vc)

            xv = float(decay_logit[r, h] + dt_b_f[h])
            sp = xv if xv > 20.0 else float(np.log1p(np.exp(xv)))
            g = max(-float(np.exp(a_log_f[h])) * sp, -1e30)
            S[h] *= np.float32(np.exp(g))

            for u in range(3):
                bu = float(1.0 / (1.0 + np.exp(-float(beta_logit[r, h, u]))))
                pred = k_hat[u] @ S[h]  # [64]
                delta = bu * (v_conv[u] - pred)
                S[h] += np.outer(k_hat[u], delta).astype(np.float32)

            y = q_hat @ S[h]
            z = y * silu(gate_in[r, h])
            inv_rms = 1.0 / np.sqrt(np.mean(z * z) + 1e-5)
            out[r, h] = z * inv_rms * on_f[h]

    return out, S, q_st, k_st, v_st


def ref_dsa_score_topk(q_idx, w_idx, k_idx_cache, k_idx_scale, pos_start, topk):
    M = q_idx.shape[0]
    k_deq = FP8_E4M3_LUT[k_idx_cache]  # [max_seq, 128]
    scale_w = w_idx / np.float32(4.0 * np.sqrt(128.0))
    scores_list = []
    topk_out = np.full((M, topk), -1, dtype=np.int32)
    for tok in range(M):
        seq = pos_start + tok + 1
        if seq <= topk:
            topk_out[tok, :seq] = np.arange(seq, dtype=np.int32)
            scores_list.append(None)
        else:
            # [4, seq]
            dots = q_idx[tok] @ k_deq[:seq].T
            sc = np.sum(np.maximum(dots, 0.0) * scale_w[tok, :, None], axis=0) * k_idx_scale[:seq]
            scores_list.append(sc.astype(np.float32))
            idx = np.argpartition(-sc, topk)[:topk]
            topk_out[tok] = idx.astype(np.int32)
    return topk_out, scores_list


def ref_dsa_mqa(q, k_cache, k_scale, v_cache, v_scale, topk_indices, pos_start, topk):
    M, H, D = q.shape
    k_deq = FP8_E4M3_LUT[k_cache] * k_scale[:, None]
    v_deq = FP8_E4M3_LUT[v_cache] * v_scale[:, None]
    out = np.zeros((M, H, D), dtype=np.float32)
    for tok in range(M):
        seq = pos_start + tok + 1
        if seq <= topk or topk_indices is None:
            pos = np.arange(seq, dtype=np.int32)
        else:
            raw = topk_indices[tok]
            pos = raw[(raw >= 0) & (raw < seq)]
        K = k_deq[pos]  # [L, 256]
        V = v_deq[pos]  # [L, 256]
        S = (q[tok] @ K.T) * np.float32(0.0625)  # [H, L]
        S = S - np.max(S, axis=-1, keepdims=True)
        P = np.exp(S)
        P /= np.sum(P, axis=-1, keepdims=True)
        out[tok] = P @ V
    return out


class PfArena:
    """Packs VRAM buffers, 256B dispatch commands, and dump slices into pf_plan.bin."""

    def __init__(self):
        self.buf = bytearray()
        self.cmds = []
        self.dumps = []

    def align(self, a=256):
        rem = len(self.buf) % a
        if rem:
            self.buf.extend(b"\x00" * (a - rem))

    def alloc_data(self, arr: np.ndarray, align=256) -> int:
        self.align(align)
        off = len(self.buf)
        self.buf.extend(np.ascontiguousarray(arr).tobytes())
        return off

    def alloc_zero(self, nbytes: int, align=256) -> int:
        self.align(align)
        off = len(self.buf)
        self.buf.extend(b"\x00" * nbytes)
        return off

    def add_cmd(self, kernel_id, grid_x, block_x, lds_bytes, bench_iters, ptr_mask, kernarg_bytes):
        assert len(kernarg_bytes) <= 192
        ka = kernarg_bytes + b"\x00" * (192 - len(kernarg_bytes))
        idx = len(self.cmds)
        self.cmds.append((kernel_id, grid_x, block_x, lds_bytes, bench_iters, ptr_mask, ka))
        return idx

    def add_dump(self, vram_off, nbytes):
        idx = len(self.dumps)
        self.dumps.append((vram_off, nbytes))
        return idx

    def run(self, build_dir: Path, bin_path: Path):
        plan_path = build_dir / "pf_plan.bin"
        out_path = build_dir / "pf_out.bin"
        with open(plan_path, "wb") as f:
            f.write(struct.pack("<QII", len(self.buf), len(self.cmds), len(self.dumps)))
            for kid, gx, bx, lds, bi, pm, ka in self.cmds:
                f.write(struct.pack("<IIIIIIQ", kid, gx, bx, lds, bi, pm, 0))
                f.write(b"\x00" * 32)
                f.write(ka)
            f.writelines(struct.pack("<QQ", off, sz) for off, sz in self.dumps)
            f.write(self.buf)
        subprocess.check_call([str(bin_path)])
        raw = out_path.read_bytes()
        n_cmds = len(self.cmds)
        timings = list(struct.unpack_from(f"<{n_cmds}Q", raw, 0))
        pos = n_cmds * 8
        dumps_out = []
        for _, sz in self.dumps:
            dumps_out.append(raw[pos : pos + sz])
            pos += sz
        return timings, dumps_out


def check_err(name, gpu, ref, max_tol, rel_tol=None):
    diff = np.abs(gpu.astype(np.float64) - ref.astype(np.float64))
    max_abs = float(np.max(diff))
    l2_ref = float(np.linalg.norm(ref.astype(np.float64)))
    rel_l2 = float(np.linalg.norm(diff) / max(l2_ref, 1e-12))
    cos = float(
        np.dot(gpu.ravel().astype(np.float64), ref.ravel().astype(np.float64))
        / (max(np.linalg.norm(gpu.astype(np.float64)) * l2_ref, 1e-12))
    )
    ok = (max_abs <= max_tol) and (rel_tol is None or rel_l2 <= rel_tol)
    tag = "PASS" if ok else "FAIL"
    print(f"  [{tag}] {name:46s} max_abs={max_abs:.3e} rel_L2={rel_l2:.3e} cos={cos:.6f}")
    if not ok:
        raise AssertionError(f"Parity failed for {name}: max_abs={max_abs}, rel_l2={rel_l2}")
    return max_abs, rel_l2


def run_parity(build_dir: Path, bin_path: Path):
    print("\n================ PARITY SUITE (M=64, 73 [tail!], 128, 256) ================")
    rng = np.random.default_rng(20261220)

    # -------------------------------------------------------------------------
    # 1. k_m5_pf_exl3_k12 & k_m5_pf_exl3_k12_crelu2 (mode=0 BM=64 & mode=1+2 BM=128)
    # -------------------------------------------------------------------------
    print("\n--- 1. k_m5_pf_exl3_k12 (Wide-M INT8 WMMA: mode=0 BM=64 & preq mode=1+2 BM=128) ---")
    a = PfArena()
    cases_k12 = [
        ("exl3_k12 M=64  [1536,3072] mode=0 BM=64", 64, 1536, 3072, False, False),
        ("exl3_k12 M=73  [3072, 768] TAIL mode=0", 73, 3072, 768, False, False),
        ("exl3_k12 M=128 [2048,3072] CRELU2 mode=0", 128, 2048, 3072, True, False),
        ("exl3_k12 M=64  [1536,3072] preq BM=128", 64, 1536, 3072, False, True),
        ("exl3_k12 M=73  [3072, 768] TAIL preq BM=128", 73, 3072, 768, False, True),
        ("exl3_k12 M=128 [2048,3072] CRELU2 BM=128", 128, 2048, 3072, True, True),
        ("exl3_k12 M=256 [ 768,1536] preq BM=128", 256, 768, 1536, False, True),
    ]
    refs_k12 = []
    for name, M, N, K, crelu2, use_preq in cases_k12:
        x = rng.standard_normal((M, K), dtype=np.float32) * 0.5
        tr = rng.integers(0, 0xFFFFFFFF, size=(K // 16, N // 16, 48), dtype=np.uint32)
        suh = rng.choice([-1.0, 1.0], size=K).astype(np.float16)
        svh = rng.uniform(0.5, 1.5, size=N).astype(np.float16) * rng.choice([-1.0, 1.0], size=N).astype(np.float16)

        y_off = a.alloc_zero(M * N * 4)
        tr_off = a.alloc_data(tr)
        x_off = a.alloc_data(x)
        svh_off = a.alloc_data(svh)
        suh_off = a.alloc_data(suh)
        mt64 = (M + 63) // 64
        mt128 = (M + 127) // 128
        kb = K // 128
        if use_preq:
            qx_off = a.alloc_zero(mt128 * kb * 16384)
            am_off = a.alloc_zero(mt128 * kb * 512)
            ka1 = struct.pack("<QQQQQIIIIII", qx_off, 0, x_off, am_off, suh_off, M, N, K, N * 4, K * 4, 1)
            a.add_cmd(KID_PF_K12, mt64 * kb * 256, 256, 0, 0, 0x1D, ka1)
            ka2 = struct.pack("<QQQQQIIIIII", y_off, tr_off, qx_off, svh_off, am_off, M, N, K, N * 4, K * 4, 2)
            a.add_cmd(KID_PF_K12_CRELU2 if crelu2 else KID_PF_K12, mt128 * (N // 128) * 256, 256, 16384, 0, 0x1F, ka2)
        else:
            ka = struct.pack("<QQQQQIIIIII", y_off, tr_off, x_off, svh_off, suh_off, M, N, K, N * 4, K * 4, 0)
            a.add_cmd(KID_PF_K12_CRELU2 if crelu2 else KID_PF_K12, mt64 * (N // 128) * 256, 256, 8448, 0, 0x1F, ka)
        didx = a.add_dump(y_off, M * N * 4)

        y_qref = exl3_matmul_ref(x, tr, suh, svh, 12, K, N, quantize_act=True)
        if crelu2:
            y_qref = ref_clamped_relu2(y_qref)
        refs_k12.append((name, M, N, didx, y_qref, crelu2))

    _, dumps = a.run(build_dir, bin_path)
    for name, M, N, didx, y_ref, crelu2 in refs_k12:
        gpu = np.frombuffer(dumps[didx], dtype=np.float32).reshape(M, N)
        # BF16 rounding before squaring in clamped_relu2 has 1-ULP step ~2.0 near 256.0; rel_L2 stays ~2e-5
        check_err(name, gpu, y_ref, max_tol=(2.0 if crelu2 else 2e-4), rel_tol=2e-4)

    # -------------------------------------------------------------------------
    # 2. k_m5_pf_bf16_gemm (Native BF16 WMMA + acc=1 + tiny/tail N & M)
    # -------------------------------------------------------------------------
    print("\n--- 2. k_m5_pf_bf16_gemm (BM=64 x BN=128 BF16 WMMA) ---")
    a = PfArena()
    cases_bf16 = [
        ("bf16_gemm M=64  [ 768,3072] down_proj", 64, 768, 3072, 0),
        ("bf16_gemm M=73  [1536, 768] TAIL up_proj acc=1", 73, 1536, 768, 1),
        ("bf16_gemm M=128 [ 512,3072] gate/wq_b", 128, 512, 3072, 0),
        ("bf16_gemm M=128 [  48,3072] decay_beta N=48", 128, 48, 3072, 0),
        ("bf16_gemm M=73  [   4,3072] idx_w N=4 TAIL", 73, 4, 3072, 0),
    ]
    refs_bf16 = []
    for name, M, N, K, flags in cases_bf16:
        x = rng.standard_normal((M, K), dtype=np.float32) * 0.25
        w_f = rng.standard_normal((N, K), dtype=np.float32) * 0.25
        w_bf16 = f32_to_bf16_u16(w_f)
        y_init = rng.standard_normal((M, N), dtype=np.float32) if (flags & 1) else np.zeros((M, N), dtype=np.float32)

        y_off = a.alloc_data(y_init)
        w_off = a.alloc_data(w_bf16)
        x_off = a.alloc_data(x)
        ka = struct.pack("<QQQIIIIII", y_off, w_off, x_off, N, K, N * 4, K * 4, M, flags)
        gx = ((M + 63) // 64) * ((N + 127) // 128) * 256
        a.add_cmd(KID_PF_BF16, gx, 256, 15360, 0, 0x07, ka)
        didx = a.add_dump(y_off, M * N * 4)

        y_ref = bf16r_f32(x) @ bf16_u16_to_f32(w_bf16).T
        if flags & 1:
            y_ref = y_ref + y_init
        refs_bf16.append((name, M, N, didx, y_ref))

    _, dumps = a.run(build_dir, bin_path)
    for name, M, N, didx, y_ref in refs_bf16:
        gpu = np.frombuffer(dumps[didx], dtype=np.float32).reshape(M, N)
        check_err(name, gpu, y_ref, max_tol=2e-4, rel_tol=2e-4)

    # -------------------------------------------------------------------------
    # 3. k_m5_pf_router_sort + k_m5_pf_moe_w1_k6 + k_m5_pf_moe_w2_k7 (Full MoE)
    # -------------------------------------------------------------------------
    print("\n--- 3. Grouped MoE Pipeline (router_sort + moe_w1_k6 + moe_w2_k7) ---")
    # Test with 16 local experts (tp=2 -> global even experts 0..30) AND hot-expert >32 tokens
    n_loc_test = 16
    K_lat, N_hid = 768, 4096
    w1_tr = rng.integers(0, 0xFFFFFFFF, size=(n_loc_test, K_lat // 16, N_hid // 16, 24), dtype=np.uint32)
    w1_suh = rng.choice([-1.0, 1.0], size=(n_loc_test, K_lat)).astype(np.float16)
    w1_svh = (
        rng.uniform(0.5, 1.2, size=(n_loc_test, N_hid)) * rng.choice([-1.0, 1.0], size=(n_loc_test, N_hid))
    ).astype(np.float16)
    w2_tr = rng.integers(0, 0xFFFFFFFF, size=(n_loc_test, N_hid // 16, K_lat // 16, 28), dtype=np.uint32)
    w2_suh = rng.choice([-1.0, 1.0], size=(n_loc_test, N_hid)).astype(np.float16)
    w2_svh = (
        rng.uniform(0.5, 1.2, size=(n_loc_test, K_lat)) * rng.choice([-1.0, 1.0], size=(n_loc_test, K_lat))
    ).astype(np.float16)

    for M, tp, rank, fused_q8 in [(64, 2, 0, False), (73, 2, 1, True), (128, 2, 0, True)]:
        a = PfArena()
        # Bias logits strongly onto experts 0..31 so all local hits land in 0..15 AND hot experts exceed 32 tokens
        logits = rng.standard_normal((M, 512), dtype=np.float32) * 0.5 - 5.0
        logits[:, :32] += 8.0
        logits[:, rank] += 4.0  # force local expert 0 to be super hot (>32 tokens at M=73/128)
        biases = rng.uniform(-0.2, 0.2, size=512).astype(np.float32)
        z_in = rng.standard_normal((M, K_lat), dtype=np.float32) * 0.15

        max_tiles = min(M * 10, 256 + (M * 10) // 32)
        topk_ids_off = a.alloc_zero(M * 10 * 4)
        topk_w_off = a.alloc_zero(M * 10 * 4)
        logits_off = a.alloc_data(logits)
        biases_off = a.alloc_data(biases)
        sorted_tok_off = a.alloc_zero(M * 10 * 4)
        sorted_w_off = a.alloc_zero(M * 10 * 4)
        sorted_slot_off = a.alloc_zero(M * 10 * 4)
        tile_exp_off = a.alloc_zero(max_tiles * 4)
        tile_off_off = a.alloc_zero(max_tiles * 4)
        tile_cnt_off = a.alloc_zero(max_tiles * 4)
        meta_off = a.alloc_zero(64)
        # Pre-fill moe_out with garbage to prove Mode 3 deterministic reduce overwrites it cleanly
        moe_out_off = a.alloc_data(np.full((M, K_lat), 999.0, dtype=np.float32))
        moe_partial_off = a.alloc_zero(M * 10 * K_lat * 4)
        exp_mid_off = a.alloc_zero(max(M * 10 * N_hid * 4, max_tiles * 32 * 4224))
        z_q8_off = a.alloc_zero(max_tiles * 6 * 4224)

        w1_tr_off = a.alloc_data(w1_tr)
        w1_suh_off = a.alloc_data(w1_suh)
        w1_svh_off = a.alloc_data(w1_svh)
        w2_tr_off = a.alloc_data(w2_tr)
        w2_suh_off = a.alloc_data(w2_suh)
        w2_svh_off = a.alloc_data(w2_svh)
        zin_off = a.alloc_data(z_in)

        # 1) Router + CSR sort + tile build (test mode=0 on M=64, parallel mode=1+2 on M=73/128)
        tp_rank = (rank << 16) | tp
        if fused_q8:
            ka_r1 = struct.pack(
                "<QQQQQQQQQQQIIQQ",
                topk_ids_off,
                topk_w_off,
                logits_off,
                biases_off,
                sorted_tok_off,
                sorted_w_off,
                tile_exp_off,
                tile_off_off,
                tile_cnt_off,
                meta_off,
                0,
                M,
                tp_rank | (1 << 24),
                0,
                0,
            )
            a.add_cmd(KID_PF_ROUTER, ((M + 7) // 8) * 256, 256, 6656, 0, 0x3FF, ka_r1)
            ka_r2 = struct.pack(
                "<QQQQQQQQQQQIIQQ",
                topk_ids_off,
                topk_w_off,
                logits_off,
                biases_off,
                sorted_tok_off,
                sorted_w_off,
                tile_exp_off,
                tile_off_off,
                tile_cnt_off,
                meta_off,
                0,
                M,
                tp_rank | (2 << 24),
                sorted_slot_off,
                0,
            )
            a.add_cmd(KID_PF_ROUTER, 256, 256, 6656, 0, 0x13FF, ka_r2)
        else:
            ka_r = struct.pack(
                "<QQQQQQQQQQQIIQQ",
                topk_ids_off,
                topk_w_off,
                logits_off,
                biases_off,
                sorted_tok_off,
                sorted_w_off,
                tile_exp_off,
                tile_off_off,
                tile_cnt_off,
                meta_off,
                0,
                M,
                tp_rank,
                sorted_slot_off,
                0,
            )
            a.add_cmd(KID_PF_ROUTER, 256, 256, 6656, 0, 0x13FF, ka_r)

        if fused_q8:
            # 2a) Mode Q: pre-quantize z_in * w1_suh -> z_q8 (0 redundant FWHT128)
            ka_q = struct.pack(
                "<QQQQQQQQQQIIQ",
                z_q8_off,
                0,
                w1_suh_off,
                0,
                zin_off,
                sorted_tok_off,
                tile_exp_off,
                tile_off_off,
                tile_cnt_off,
                meta_off,
                0,
                K_lat,
                0,
            )
            a.add_cmd(KID_PF_MOE_W1, (max_tiles * 6) * 256, 256, 0, 0, 0x3F5, ka_q)
            # 2b) MoE w1 (preq z_q8 in + FUSED w2_suh+FWHT128 -> exp_mid_q8 out)
            ka_w1 = struct.pack(
                "<QQQQQQQQQQIIQ",
                exp_mid_off,
                w1_tr_off,
                0,
                w1_svh_off,
                z_q8_off,
                sorted_tok_off,
                tile_exp_off,
                tile_off_off,
                tile_cnt_off,
                meta_off,
                w1_tr[0].nbytes,
                K_lat,
                w2_suh_off,
            )
            a.add_cmd(KID_PF_MOE_W1, (max_tiles * 32) * 256, 256, 8192, 0, 0xBFB, ka_w1)
            # 3) MoE w2 (flags=1: zero-FWHT exp_mid_q8 in -> deterministic per-slot partial)
            ka_w2 = struct.pack(
                "<QQQQQQQQQQQIIQQ",
                moe_partial_off,
                w2_tr_off,
                0,
                w2_svh_off,
                exp_mid_off,
                sorted_tok_off,
                sorted_w_off,
                tile_exp_off,
                tile_off_off,
                tile_cnt_off,
                meta_off,
                w2_tr[0].nbytes,
                1,
                sorted_slot_off,
                0,
            )
            a.add_cmd(KID_PF_MOE_W2, (max_tiles * 6) * 256, 256, 8192, 0, 0x17FB, ka_w2)
        else:
            # Legacy FP32 path
            ka_w1 = struct.pack(
                "<QQQQQQQQQQIIQ",
                exp_mid_off,
                w1_tr_off,
                w1_suh_off,
                w1_svh_off,
                zin_off,
                sorted_tok_off,
                tile_exp_off,
                tile_off_off,
                tile_cnt_off,
                meta_off,
                w1_tr[0].nbytes,
                K_lat,
                0,
            )
            a.add_cmd(KID_PF_MOE_W1, (max_tiles * 32) * 256, 256, 8192, 0, 0x3FF, ka_w1)
            ka_w2 = struct.pack(
                "<QQQQQQQQQQQIIQQ",
                moe_partial_off,
                w2_tr_off,
                w2_suh_off,
                w2_svh_off,
                exp_mid_off,
                sorted_tok_off,
                sorted_w_off,
                tile_exp_off,
                tile_off_off,
                tile_cnt_off,
                meta_off,
                w2_tr[0].nbytes,
                0,
                sorted_slot_off,
                0,
            )
            a.add_cmd(KID_PF_MOE_W2, (max_tiles * 6) * 256, 256, 8192, 0, 0x17FF, ka_w2)

        # 4) Router Mode 3: deterministic slot=0..9 reduction -> moe_out[M, 768]
        ka_r3 = struct.pack(
            "<QQQQQQQQQQQIIQQ",
            topk_ids_off,
            0,
            0,
            0,
            0,
            0,
            0,
            0,
            0,
            0,
            moe_out_off,
            M,
            tp_rank | (3 << 24),
            moe_partial_off,
            0,
        )
        a.add_cmd(KID_PF_ROUTER, M * 256, 256, 0, 0, 0x1401, ka_r3)

        d_ids = a.add_dump(topk_ids_off, M * 10 * 4)
        d_w = a.add_dump(topk_w_off, M * 10 * 4)
        d_meta = a.add_dump(meta_off, 16)
        d_out = a.add_dump(moe_out_off, M * K_lat * 4)

        _, dumps = a.run(build_dir, bin_path)
        g_ids = np.frombuffer(dumps[d_ids], dtype=np.uint32).reshape(M, 10)
        g_w = np.frombuffer(dumps[d_w], dtype=np.float32).reshape(M, 10)
        g_meta = np.frombuffer(dumps[d_meta], dtype=np.uint32)
        g_out = np.frombuffer(dumps[d_out], dtype=np.float32).reshape(M, K_lat)

        r_ids, r_w = ref_router_top10(logits, biases)
        assert np.array_equal(g_ids, r_ids), f"Router topk_ids mismatch at M={M}!"
        check_err(f"router_sort M={M:3d} tp={tp} rank={rank} weights", g_w, r_w, max_tol=2e-6)

        # Exact MoE reference across local experts
        ref_out = np.zeros((M, K_lat), dtype=np.float32)
        loc_pairs = 0
        for le in range(n_loc_test):
            ge = le * tp + rank
            toks, slots = np.where(r_ids == ge)
            if len(toks) == 0:
                continue
            loc_pairs += len(toks)
            h1 = ref_clamped_relu2(
                exl3_matmul_ref(z_in[toks], w1_tr[le], w1_suh[le], w1_svh[le], 6, K_lat, N_hid, True)
            )
            h2 = exl3_matmul_ref(h1, w2_tr[le], w2_suh[le], w2_svh[le], 7, N_hid, K_lat, True)
            for idx_i, (t_i, s_i) in enumerate(zip(toks, slots)):
                ref_out[t_i] += r_w[t_i, s_i] * h2[idx_i]
        assert int(g_meta[1]) == loc_pairs, f"total_local_pairs mismatch: {g_meta[1]} vs {loc_pairs}"
        ref_scale = max(float(np.max(np.abs(ref_out))), 1.0)
        mtag = "FUSED-Q8" if fused_q8 else "FP32-MID"
        check_err(
            f"moe_w1+w2   M={M:3d} {mtag} tiles={g_meta[0]:2d}", g_out, ref_out, max_tol=5e-3 * ref_scale, rel_tol=5e-4
        )

    # -------------------------------------------------------------------------
    # 4. k_m5_pf_gdp3_chunk (Mode 0 Legacy + Mode 1/2 Chunkwise Parallel WY FP16-WMMA)
    # -------------------------------------------------------------------------
    print("\n--- 4. k_m5_pf_gdp3_chunk (Mode 0 Seq + Mode 1/2 Chunkwise Parallel WY FP16-WMMA) ---")
    for M, H, use_wy in [
        (64, 12, False),
        (64, 12, True),
        (73, 12, True),
        (128, 12, True),
        (512, 12, True),
        (1024, 12, True),
    ]:
        a = PfArena()
        q_in = rng.standard_normal((M, H, 128), dtype=np.float32) * 0.4
        k_in = rng.standard_normal((M, H, 3, 128), dtype=np.float32) * 0.4
        v_in = rng.standard_normal((M, H, 3, 64), dtype=np.float32) * 0.4
        gate_in = rng.standard_normal((M, H, 64), dtype=np.float32) * 0.5
        decay_logit = rng.uniform(-2.0, 2.0, size=(M, H)).astype(np.float32)
        beta_logit = rng.uniform(-2.0, 2.0, size=(M, H, 3)).astype(np.float32)
        q_cw = f32_to_bf16_u16(rng.standard_normal((H, 128, 4), dtype=np.float32) * 0.5)
        k_cw = f32_to_bf16_u16(rng.standard_normal((H, 3, 128, 4), dtype=np.float32) * 0.5)
        v_cw = f32_to_bf16_u16(rng.standard_normal((H, 3, 64, 4), dtype=np.float32) * 0.5)
        q_st = rng.standard_normal((H, 128, 3), dtype=np.float32) * 0.3
        k_st = rng.standard_normal((H, 3, 128, 3), dtype=np.float32) * 0.3
        v_st = rng.standard_normal((H, 3, 64, 3), dtype=np.float32) * 0.3
        S_mat = rng.standard_normal((H, 128, 64), dtype=np.float32) * 0.1
        A_log = f32_to_bf16_u16(rng.uniform(-2.0, 0.5, size=H).astype(np.float32))
        dt_bias = f32_to_bf16_u16(rng.uniform(-1.0, 1.0, size=H).astype(np.float32))
        o_norm = f32_to_bf16_u16(rng.uniform(0.5, 1.5, size=(H, 64)).astype(np.float32))

        offs = [
            a.alloc_data(q_in),
            a.alloc_data(k_in),
            a.alloc_data(v_in),
            a.alloc_data(gate_in),
            a.alloc_data(decay_logit),
            a.alloc_data(beta_logit),
            a.alloc_data(q_cw),
            a.alloc_data(k_cw),
            a.alloc_data(v_cw),
            a.alloc_data(q_st),
            a.alloc_data(k_st),
            a.alloc_data(v_st),
            a.alloc_data(S_mat),
            a.alloc_data(A_log),
            a.alloc_data(dt_bias),
            a.alloc_data(o_norm),
            a.alloc_zero(M * H * 64 * 4),
        ]
        n_chunks = (M + 15) // 16
        if use_wy:
            wy_ws_off = a.alloc_zero(H * n_chunks * 45056)
            pm = ((1 << 17) - 1) | (1 << 18)
            ka1 = struct.pack("<17QIIQII", *offs, M, H, wy_ws_off, 1, 0)
            a.add_cmd(KID_PF_GDP3, H * n_chunks * 256, 256, 40960, 0, pm, ka1)
            ka2 = struct.pack("<17QIIQII", *offs, M, H, wy_ws_off, 2, 0)
            a.add_cmd(KID_PF_GDP3, H * 256, 256, 40960, 0, pm, ka2)
        else:
            ka = struct.pack("<17QIIQII", *offs, M, H, 0, 0, 0)
            a.add_cmd(KID_PF_GDP3, H * 256, 256, 40960, 0, (1 << 17) - 1, ka)
        d_out = a.add_dump(offs[16], M * H * 64 * 4)
        d_S = a.add_dump(offs[12], H * 128 * 64 * 4)
        d_qst = a.add_dump(offs[9], H * 128 * 3 * 4)
        d_kst = a.add_dump(offs[10], H * 3 * 128 * 3 * 4)
        d_vst = a.add_dump(offs[11], H * 3 * 64 * 3 * 4)

        _, dumps = a.run(build_dir, bin_path)
        g_out = np.frombuffer(dumps[d_out], dtype=np.float32).reshape(M, H, 64)
        g_S = np.frombuffer(dumps[d_S], dtype=np.float32).reshape(H, 128, 64)
        g_qst = np.frombuffer(dumps[d_qst], dtype=np.float32).reshape(H, 128, 3)
        g_kst = np.frombuffer(dumps[d_kst], dtype=np.float32).reshape(H, 3, 128, 3)
        g_vst = np.frombuffer(dumps[d_vst], dtype=np.float32).reshape(H, 3, 64, 3)

        r_out, r_S, r_qst, r_kst, r_vst = ref_gdp3_chunk(
            q_in,
            k_in,
            v_in,
            gate_in,
            decay_logit,
            beta_logit,
            q_cw,
            k_cw,
            v_cw,
            q_st,
            k_st,
            v_st,
            S_mat,
            A_log,
            dt_bias,
            o_norm,
        )
        mtag = "WY-FP16" if use_wy else "SEQ-v3 "
        check_err(
            f"gdp3_{mtag} M={M:4d} H={H} out_f32",
            g_out,
            r_out,
            max_tol=(5e-2 if use_wy else 5e-4),
            rel_tol=(1e-3 if use_wy else 2e-4),
        )
        check_err(
            f"gdp3_{mtag} M={M:4d} H={H} final S_mat",
            g_S,
            r_S,
            max_tol=(5e-2 if use_wy else 5e-4),
            rel_tol=(1e-3 if use_wy else 2e-4),
        )
        assert (
            np.allclose(g_qst, r_qst, atol=1e-6)
            and np.allclose(g_kst, r_kst, atol=1e-6)
            and np.allclose(g_vst, r_vst, atol=1e-6)
        )

    # -------------------------------------------------------------------------
    # 5. k_m5_pf_dsa_flash (Mode 0, Mode 1, Mode 2: Dense Causal & Sparse 4K)
    # -------------------------------------------------------------------------
    print("\n--- 5. k_m5_pf_dsa_flash (Modes 0, 1, 2: FP8 Write + Indexer + Flash-MQA) ---")
    # 5A: Mode 0 (M=73 tail, pos_start=100)
    M0, pos0, max_seq0 = 73, 100, 256
    a = PfArena()
    k_in = rng.standard_normal((M0, 256), dtype=np.float32) * 3.0
    v_in = rng.standard_normal((M0, 256), dtype=np.float32) * 3.0
    ki_in = rng.standard_normal((M0, 128), dtype=np.float32) * 2.0
    ki_w = f32_to_bf16_u16(rng.uniform(0.5, 1.5, size=128).astype(np.float32))
    ki_b = f32_to_bf16_u16(rng.uniform(-0.5, 0.5, size=128).astype(np.float32))
    q_in = rng.standard_normal((M0, 3072), dtype=np.float32) * 2.0
    q_w = f32_to_bf16_u16(rng.uniform(0.5, 1.5, size=3072).astype(np.float32))
    q_b = f32_to_bf16_u16(rng.uniform(-0.5, 0.5, size=3072).astype(np.float32))

    o_kin = a.alloc_data(k_in)
    o_vin = a.alloc_data(v_in)
    o_kiin = a.alloc_data(ki_in)
    o_kiw = a.alloc_data(ki_w)
    o_kib = a.alloc_data(ki_b)
    o_qin = a.alloc_data(q_in)
    o_qw = a.alloc_data(q_w)
    o_qb = a.alloc_data(q_b)
    o_qout = a.alloc_zero(M0 * 3072 * 4)
    o_kc = a.alloc_zero(max_seq0 * 256)
    o_ks = a.alloc_zero(max_seq0 * 4)
    o_vc = a.alloc_zero(max_seq0 * 256)
    o_vs = a.alloc_zero(max_seq0 * 4)
    o_kic = a.alloc_zero(max_seq0 * 128)
    o_kis = a.alloc_zero(max_seq0 * 4)
    ka0 = struct.pack(
        "<15QII",
        o_kin,
        o_vin,
        o_kiin,
        o_kiw,
        o_kib,
        o_qin,
        o_qw,
        o_qb,
        o_qout,
        o_kc,
        o_ks,
        o_vc,
        o_vs,
        o_kic,
        o_kis,
        pos0,
        0,
    )
    a.add_cmd(KID_PF_DSA, 2 * M0 * 256, 256, 64, 0, (1 << 15) - 1, ka0)
    dkc = a.add_dump(o_kc, max_seq0 * 256)
    dks = a.add_dump(o_ks, max_seq0 * 4)
    dvc = a.add_dump(o_vc, max_seq0 * 256)
    dvs = a.add_dump(o_vs, max_seq0 * 4)
    dkic = a.add_dump(o_kic, max_seq0 * 128)
    dkis = a.add_dump(o_kis, max_seq0 * 4)
    dqo = a.add_dump(o_qout, M0 * 3072 * 4)
    _, dumps = a.run(build_dir, bin_path)

    g_kc = np.frombuffer(dumps[dkc], dtype=np.uint8).reshape(max_seq0, 256)[pos0 : pos0 + M0]
    g_ks = np.frombuffer(dumps[dks], dtype=np.float32)[pos0 : pos0 + M0]
    g_vc = np.frombuffer(dumps[dvc], dtype=np.uint8).reshape(max_seq0, 256)[pos0 : pos0 + M0]
    g_vs = np.frombuffer(dumps[dvs], dtype=np.float32)[pos0 : pos0 + M0]
    g_kic = np.frombuffer(dumps[dkic], dtype=np.uint8).reshape(max_seq0, 128)[pos0 : pos0 + M0]
    g_kis = np.frombuffer(dumps[dkis], dtype=np.float32)[pos0 : pos0 + M0]
    g_qo = np.frombuffer(dumps[dqo], dtype=np.float32).reshape(M0, 3072)

    # Check K, V FP8 dequantized parity + q_ln parity
    ks_ref = np.maximum(np.max(np.abs(k_in), axis=1), 0.0) / np.float32(448.0)
    k_fp8_ref = f32_to_fp8_e4m3(np.clip(k_in / ks_ref[:, None], -448.0, 448.0))
    check_err(
        "dsa_mode0 M=73 K_fp8 dequant",
        FP8_E4M3_LUT[g_kc] * g_ks[:, None],
        FP8_E4M3_LUT[k_fp8_ref] * ks_ref[:, None],
        max_tol=1e-2,
        rel_tol=2e-3,
    )
    vs_ref = np.maximum(np.max(np.abs(v_in), axis=1), 0.0) / np.float32(448.0)
    v_fp8_ref = f32_to_fp8_e4m3(np.clip(v_in / vs_ref[:, None], -448.0, 448.0))
    check_err(
        "dsa_mode0 M=73 V_fp8 dequant",
        FP8_E4M3_LUT[g_vc] * g_vs[:, None],
        FP8_E4M3_LUT[v_fp8_ref] * vs_ref[:, None],
        max_tol=1e-2,
        rel_tol=2e-3,
    )

    ki_mean = np.mean(ki_in, axis=1, keepdims=True)
    ki_var = np.mean((ki_in - ki_mean) ** 2, axis=1, keepdims=True)
    ki_ln = (ki_in - ki_mean) / np.sqrt(ki_var + 1e-6) * bf16_u16_to_f32(ki_w)[None, :] + bf16_u16_to_f32(ki_b)[None, :]
    kis_ref = np.max(np.abs(ki_ln), axis=1) / np.float32(448.0)
    ki_fp8_ref = f32_to_fp8_e4m3(np.clip(ki_ln / kis_ref[:, None], -448.0, 448.0))
    check_err(
        "dsa_mode0 M=73 k_idx LN+FP8",
        FP8_E4M3_LUT[g_kic] * g_kis[:, None],
        FP8_E4M3_LUT[ki_fp8_ref] * kis_ref[:, None],
        max_tol=1e-2,
        rel_tol=2e-3,
    )

    q_mean = np.mean(q_in, axis=1, keepdims=True)
    q_var = np.mean((q_in - q_mean) ** 2, axis=1, keepdims=True)
    q_ln_ref = (q_in - q_mean) / np.sqrt(q_var + 1e-6) * bf16_u16_to_f32(q_w)[None, :] + bf16_u16_to_f32(q_b)[None, :]
    check_err("dsa_mode0 M=73 q_ln[3072]", g_qo, q_ln_ref, max_tol=5e-4, rel_tol=1e-4)

    # 5B: Mode 1 + Mode 2 (Dense Causal M=73 1-tok AND 2-tok packed, H=16 M=64, Sparse 4K M=64)
    for tag, M_d, pos_s, H_q, topk, pack2 in [
        ("dense_H8_M73_1tok", 73, 256, 8, 2048, False),
        ("dense_H8_M73_PACK2", 73, 256, 8, 2048, True),
        ("dense_H8_M128_PACK2", 128, 512, 8, 2048, True),
        ("dense_H16_M64", 64, 128, 16, 2048, False),
        ("sparse4K_H8_M64", 64, 4096, 8, 2048, False),
    ]:
        a = PfArena()
        max_seq = pos_s + M_d
        q = rng.standard_normal((M_d, H_q, 256), dtype=np.float32) * 0.3
        k_raw = rng.standard_normal((max_seq, 256), dtype=np.float32) * 0.5
        v_raw = rng.standard_normal((max_seq, 256), dtype=np.float32) * 0.5
        ks = np.max(np.abs(k_raw), axis=1) / np.float32(448.0)
        vs = np.max(np.abs(v_raw), axis=1) / np.float32(448.0)
        kc = f32_to_fp8_e4m3(np.clip(k_raw / ks[:, None], -448.0, 448.0))
        vc = f32_to_fp8_e4m3(np.clip(v_raw / vs[:, None], -448.0, 448.0))

        q_idx = rng.standard_normal((M_d, 4, 128), dtype=np.float32) * 0.4
        w_idx = rng.uniform(0.1, 1.5, size=(M_d, 4)).astype(np.float32)
        ki_raw = rng.standard_normal((max_seq, 128), dtype=np.float32) * 0.5
        kis = np.max(np.abs(ki_raw), axis=1) / np.float32(448.0)
        kic = f32_to_fp8_e4m3(np.clip(ki_raw / kis[:, None], -448.0, 448.0))

        o_qidx = a.alloc_data(q_idx)
        o_widx = a.alloc_data(w_idx)
        o_kic = a.alloc_data(kic)
        o_kis = a.alloc_data(kis)
        sc_stride = ((max_seq * 4 + 255) // 256) * 256
        o_sc = a.alloc_zero(M_d * sc_stride)
        o_topk = a.alloc_zero(M_d * topk * 4)

        o_q = a.alloc_data(q)
        o_kc = a.alloc_data(kc)
        o_ks = a.alloc_data(ks)
        o_vc = a.alloc_data(vc)
        o_vs = a.alloc_data(vs)
        o_out = a.alloc_zero(M_d * H_q * 256 * 4)

        # Mode 1: Score + Top-2048
        ka1 = bytearray(128)
        struct.pack_into("<6QII", ka1, 0, o_qidx, o_widx, o_kic, o_kis, o_sc, o_topk, topk, sc_stride)
        struct.pack_into("<II", ka1, 0x78, pos_s, 1)
        a.add_cmd(KID_PF_DSA, M_d * 256, 256, 6400, 0, 0x3F, bytes(ka1))

        # Mode 2: WMMA FP16 Flash-MQA (1-tok or 2-tok packed)
        ka2 = bytearray(128)
        struct.pack_into("<7QII", ka2, 0, o_q, o_kc, o_ks, o_vc, o_vs, o_topk, o_out, H_q, topk)
        struct.pack_into("<III", ka2, 0x74, M_d, pos_s, (2 | 4) if pack2 else 2)
        gx2 = (((M_d + 1) // 2) if pack2 else M_d) * 256
        a.add_cmd(KID_PF_DSA, gx2, 256, 9216, 0, 0x7F, bytes(ka2))

        dtk = a.add_dump(o_topk, M_d * topk * 4)
        dout = a.add_dump(o_out, M_d * H_q * 256 * 4)
        _, dumps = a.run(build_dir, bin_path)

        g_topk = np.frombuffer(dumps[dtk], dtype=np.int32).reshape(M_d, topk)
        g_out = np.frombuffer(dumps[dout], dtype=np.float32).reshape(M_d, H_q, 256)

        r_topk, _r_scores = ref_dsa_score_topk(q_idx, w_idx, kic, kis, pos_s, topk)
        # Verify Mode 1 top-k quality (exact set match or score threshold match within 20-bit radix)
        if pos_s + 1 <= topk:
            assert np.array_equal(g_topk, r_topk), f"Dense topk mismatch for {tag}"
        else:
            min_overlap = 1.0
            for t in range(M_d):
                gs = {int(x) for x in g_topk[t] if 0 <= x < pos_s + t + 1}
                rs = {int(x) for x in r_topk[t]}
                assert len(gs) == topk, f"Expected {topk} unique valid causal keys, got {len(gs)}"
                min_overlap = min(min_overlap, len(gs & rs) / topk)
            assert min_overlap > 0.995, f"Top-2048 overlap too low: {min_overlap}"
            print(f"  [PASS] dsa_mode1 {tag:36s} top-2048 overlap={min_overlap * 100:.2f}%")

        # Verify Mode 2 Flash-MQA against exact FP32 reference using GPU's selected topk
        r_out = ref_dsa_mqa(q, kc, ks, vc, vs, g_topk, pos_s, topk)
        check_err(f"dsa_mode2 {tag}", g_out, r_out, max_tol=2e-3, rel_tol=4e-3)

    # Mode 3 (BF16 WMMA Indexer Scoring) + Mode 1 (flags=13 B128 Radix Top-2048)
    for M_d, pos_s, tag in [(64, 4096, "wmma_sparse4K_M64"), (45, 3000, "wmma_sparse3K_M45_TAIL")]:
        a = PfArena()
        max_seq = pos_s + M_d
        topk = 2048
        q_idx = rng.standard_normal((M_d, 4, 128), dtype=np.float32) * 0.4
        w_idx = rng.uniform(0.1, 1.5, size=(M_d, 4)).astype(np.float32)
        ki_raw = rng.standard_normal((max_seq, 128), dtype=np.float32) * 0.5
        kis = np.max(np.abs(ki_raw), axis=1) / np.float32(448.0)
        kic = f32_to_fp8_e4m3(np.clip(ki_raw / kis[:, None], -448.0, 448.0))

        o_qidx = a.alloc_data(q_idx)
        o_widx = a.alloc_data(w_idx)
        o_kic = a.alloc_data(kic)
        o_kis = a.alloc_data(kis)
        sc_stride = ((max_seq * 4 + 255) // 256) * 256
        o_sc = a.alloc_zero(M_d * sc_stride)
        o_topk = a.alloc_zero(M_d * topk * 4)

        n_mt = 2 if M_d > 32 else 1
        p_chunk = 512
        n_p = (max_seq + p_chunk - 1) // p_chunk
        ka3 = bytearray(128)
        struct.pack_into("<6QIIII", ka3, 0, o_qidx, o_widx, o_kic, o_kis, o_sc, 0, M_d, sc_stride, n_mt, p_chunk)
        struct.pack_into("<II", ka3, 0x78, pos_s, 3)
        a.add_cmd(KID_PF_DSA, n_p * n_mt * 256, 256, 9216, 0, 0x1F, bytes(ka3))

        ka1 = bytearray(128)
        struct.pack_into("<6QII", ka1, 0, o_qidx, o_widx, o_kic, o_kis, o_sc, o_topk, topk, sc_stride)
        struct.pack_into("<II", ka1, 0x78, pos_s, 13)
        a.add_cmd(KID_PF_DSA, M_d * 256, 256, 6400, 0, 0x3F, bytes(ka1))

        dtk = a.add_dump(o_topk, M_d * topk * 4)
        _, dumps = a.run(build_dir, bin_path)
        g_topk = np.frombuffer(dumps[dtk], dtype=np.int32).reshape(M_d, topk)
        r_topk, _ = ref_dsa_score_topk(q_idx, w_idx, kic, kis, pos_s, topk)
        min_overlap = 1.0
        for t in range(M_d):
            gs = {int(x) for x in g_topk[t] if 0 <= x < pos_s + t + 1}
            rs = {int(x) for x in r_topk[t]}
            assert len(gs) == topk, f"Mode3 {tag} tok={t}: expected {topk} unique keys, got {len(gs)}"
            min_overlap = min(min_overlap, len(gs & rs) / topk)
        assert min_overlap > 0.99, f"Mode3 {tag} top-2048 overlap too low: {min_overlap}"
        print(f"  [PASS] dsa_mode3+1 {tag:34s} top-2048 overlap={min_overlap * 100:.2f}%")

    print("\nALL PREFILL KERNEL PARITY TESTS PASSED!")


def run_benchmarks(build_dir: Path, bin_path: Path):
    print("\n================ R9700 (gfx1201) PREFILL BENCHMARK & FULL-MODEL PROJECTION ================")
    rng = np.random.default_rng(777)

    for M in [128, 256, 512, 1024]:
        print(f"\n==================== CHUNK SIZE M = {M} (TP2 + EP2 per R9700) ====================")
        # --- 1. EXL3 K2=12 Shapes (Pre-Quantized mode=1 + Zero-FWHT mode=2) ---
        k12_shapes = [
            ("gdp_wk    [4608,3072]", 4608, 3072, False, 32),
            ("gdp_wv    [2304,3072]", 2304, 3072, False, 32),
            ("gdp_wq    [1536,3072]", 1536, 3072, False, 32),
            ("gdp_ogate [ 768,3072]", 768, 3072, False, 32),
            ("gdp_wo    [3072, 768]", 3072, 768, False, 32),
            ("dsa_wq    [2048,3072]", 2048, 3072, False, 8),
            ("dsa_wkv   [ 256,3072]", 256, 3072, False, 16),  # 8 wk + 8 wv
            ("dsa_wo    [3072,2048]", 3072, 2048, False, 8),
            ("dense_w1  [6144,3072]", 6144, 3072, True, 4),
            ("dense_w2  [3072,6144]", 3072, 6144, False, 4),
            ("shared_w1 [2048,3072]", 2048, 3072, True, 28),
            ("shared_w2 [3072,2048]", 3072, 2048, False, 28),
        ]
        a = PfArena()
        cmds = []
        mt64 = (M + 63) // 64
        mt128 = (M + 127) // 128
        x_off = a.alloc_data(rng.standard_normal((M, 6144), dtype=np.float32))
        y_off = a.alloc_zero(M * 6144 * 4)
        qx_off = a.alloc_zero(mt128 * (6144 // 128) * 16384)
        am_off = a.alloc_zero(mt128 * (6144 // 128) * 512)
        tr_off = a.alloc_data(rng.integers(0, 0xFFFFFFFF, size=(6144 // 16, 6144 // 16, 48), dtype=np.uint32))
        suh_off = a.alloc_data(np.ones(6144, dtype=np.float16))
        svh_off = a.alloc_data(np.ones(6144, dtype=np.float16))
        iters = 40
        for label, N, K, crelu2, count in k12_shapes:
            kb = K // 128
            ka1 = struct.pack("<QQQQQIIIIII", qx_off, 0, x_off, am_off, suh_off, M, N, K, N * 4, K * 4, 1)
            cid1 = a.add_cmd(KID_PF_K12, mt64 * kb * 256, 256, 0, iters, 0x1D, ka1)
            ka2 = struct.pack("<QQQQQIIIIII", y_off, tr_off, qx_off, svh_off, am_off, M, N, K, N * 4, K * 4, 2)
            cid2 = a.add_cmd(
                KID_PF_K12_CRELU2 if crelu2 else KID_PF_K12, mt128 * (N // 128) * 256, 256, 16384, iters, 0x1F, ka2
            )
            cmds.append((label, N, K, count, cid1, cid2))
        timings, _ = a.run(build_dir, bin_path)

        total_k12_ms = 0.0
        for label, N, K, count, cid1, cid2 in cmds:
            us1 = timings[cid1] / iters / 1e3
            us2 = timings[cid2] / iters / 1e3
            us = us1 + us2
            tops = (2.0 * M * N * K) / (us * 1e-6) / 1e12
            tops_gemm = (2.0 * M * N * K) / (us2 * 1e-6) / 1e12
            layer_ms = us * count / 1e3
            total_k12_ms += layer_ms
            print(
                f"  K12  {label} x{count:2d}: {us1:4.1f}+{us2:5.1f}={us:6.1f} us | {tops:5.1f} ({tops_gemm:5.1f} gemm) TOPS | total {layer_ms:5.2f} ms"
            )

        # --- 2. BF16 WMMA GEMM Shapes ---
        bf16_shapes = [
            ("decay_beta [  48,3072]", 48, 3072, 0, 32),
            ("moe_gate   [ 512,3072]", 512, 3072, 0, 28),
            ("moe_down   [ 768,3072]", 768, 3072, 0, 28),
            ("moe_up_acc [1536, 768]", 1536, 768, 1, 28),
            ("idx_wq_b   [ 512,3072]", 512, 3072, 0, 8),
            ("idx_wk     [ 128,3072]", 128, 3072, 0, 8),
            ("idx_w      [   4,3072]", 4, 3072, 0, 8),
        ]
        a = PfArena()
        x_off = a.alloc_data(rng.standard_normal((M, 3072), dtype=np.float32))
        w_off = a.alloc_data(rng.integers(0, 65535, size=(1536, 3072), dtype=np.uint16))
        y_off = a.alloc_zero(M * 1536 * 4)
        cmds = []
        for label, N, K, flags, count in bf16_shapes:
            ka = struct.pack("<QQQIIIIII", y_off, w_off, x_off, N, K, N * 4, K * 4, M, flags)
            gx = ((M + 63) // 64) * ((N + 127) // 128) * 256
            cid = a.add_cmd(KID_PF_BF16, gx, 256, 15360, iters, 0x07, ka)
            cmds.append((label, N, K, count, cid))
        timings, _ = a.run(build_dir, bin_path)

        total_bf16_ms = 0.0
        for label, N, K, count, cid in cmds:
            us = timings[cid] / iters / 1e3
            tflops = (2.0 * M * N * K) / (us * 1e-6) / 1e12
            layer_ms = us * count / 1e3
            total_bf16_ms += layer_ms
            print(f"  BF16 {label} x{count:2d}: {us:7.1f} us | {tflops:6.1f} TFLOPS | total {layer_ms:5.2f} ms")

        # --- 3. FULL 256-Local-Expert MoE Layer (EP2 Realistic Uniform Routing) ---
        n_loc = 256
        K_lat, N_hid = 768, 4096
        a = PfArena()
        logits = rng.standard_normal((M, 512), dtype=np.float32)
        biases = rng.uniform(-0.1, 0.1, size=512).astype(np.float32)
        z_in = rng.standard_normal((M, K_lat), dtype=np.float32)
        max_tiles = min(M * 10, n_loc + (M * 10) // 32)

        o_ids = a.alloc_zero(M * 10 * 4)
        o_w = a.alloc_zero(M * 10 * 4)
        o_log = a.alloc_data(logits)
        o_bia = a.alloc_data(biases)
        o_st = a.alloc_zero(M * 10 * 4)
        o_sw = a.alloc_zero(M * 10 * 4)
        o_te = a.alloc_zero(max_tiles * 4)
        o_to = a.alloc_zero(max_tiles * 4)
        o_tc = a.alloc_zero(max_tiles * 4)
        o_meta = a.alloc_zero(64)
        o_mout = a.alloc_zero(M * K_lat * 4)
        o_zq8 = a.alloc_zero(max_tiles * 6 * 4224)
        o_midq8 = a.alloc_zero(max_tiles * 32 * 4224)
        # Allocate REAL full 256-expert weight footprints (302 MB w1 + 352 MB w2 = 654 MB -> cold GDDR6)
        o_w1tr = a.alloc_zero(n_loc * 1179648)
        o_w1suh = a.alloc_zero(n_loc * K_lat * 2)
        o_w1svh = a.alloc_zero(n_loc * N_hid * 2)
        o_w2tr = a.alloc_zero(n_loc * 1376256)
        o_w2suh = a.alloc_zero(n_loc * N_hid * 2)
        o_w2svh = a.alloc_zero(n_loc * K_lat * 2)
        o_ss = a.alloc_zero(M * 10 * 4)
        o_mpart = a.alloc_zero(M * 10 * K_lat * 4)
        o_zin = a.alloc_data(z_in)

        ka_r1 = struct.pack(
            "<QQQQQQQQQQQIIQQ",
            o_ids,
            o_w,
            o_log,
            o_bia,
            o_st,
            o_sw,
            o_te,
            o_to,
            o_tc,
            o_meta,
            0,
            M,
            2 | (1 << 24),
            0,
            0,
        )
        c_r1 = a.add_cmd(KID_PF_ROUTER, ((M + 7) // 8) * 256, 256, 6656, 20, 0x3FF, ka_r1)
        ka_r2 = struct.pack(
            "<QQQQQQQQQQQIIQQ",
            o_ids,
            o_w,
            o_log,
            o_bia,
            o_st,
            o_sw,
            o_te,
            o_to,
            o_tc,
            o_meta,
            0,
            M,
            2 | (2 << 24),
            o_ss,
            0,
        )
        c_r2 = a.add_cmd(KID_PF_ROUTER, 256, 256, 6656, 20, 0x13FF, ka_r2)
        ka_q = struct.pack(
            "<QQQQQQQQQQIIQ",
            o_zq8,
            0,
            o_w1suh,
            0,
            o_zin,
            o_st,
            o_te,
            o_to,
            o_tc,
            o_meta,
            0,
            K_lat,
            0,
        )
        c_q = a.add_cmd(KID_PF_MOE_W1, (max_tiles * 6) * 256, 256, 0, 20, 0x3F5, ka_q)
        ka_w1 = struct.pack(
            "<QQQQQQQQQQIIQ",
            o_midq8,
            o_w1tr,
            0,
            o_w1svh,
            o_zq8,
            o_st,
            o_te,
            o_to,
            o_tc,
            o_meta,
            1179648,
            K_lat,
            o_w2suh,
        )
        c_w1 = a.add_cmd(KID_PF_MOE_W1, (max_tiles * 32) * 256, 256, 8192, 20, 0xBFB, ka_w1)
        ka_w2 = struct.pack(
            "<QQQQQQQQQQQIIQQ",
            o_mpart,
            o_w2tr,
            0,
            o_w2svh,
            o_midq8,
            o_st,
            o_sw,
            o_te,
            o_to,
            o_tc,
            o_meta,
            1376256,
            1,
            o_ss,
            0,
        )
        c_w2 = a.add_cmd(KID_PF_MOE_W2, (max_tiles * 6) * 256, 256, 8192, 20, 0x17FB, ka_w2)
        ka_r3 = struct.pack(
            "<QQQQQQQQQQQIIQQ",
            o_ids,
            0,
            0,
            0,
            0,
            0,
            0,
            0,
            0,
            0,
            o_mout,
            M,
            2 | (3 << 24),
            o_mpart,
            0,
        )
        c_r3 = a.add_cmd(KID_PF_ROUTER, M * 256, 256, 0, 20, 0x1401, ka_r3)
        dm = a.add_dump(o_meta, 16)
        timings, dumps = a.run(build_dir, bin_path)
        meta = np.frombuffer(dumps[dm], dtype=np.uint32)
        n_tiles, n_pairs = int(meta[0]), int(meta[1])
        us_r = (timings[c_r1] + timings[c_r2] + timings[c_r3]) / 20 / 1e3
        us_q = timings[c_q] / 20 / 1e3
        us_w1 = timings[c_w1] / 20 / 1e3
        us_w2 = timings[c_w2] / 20 / 1e3
        gbs_w1 = (n_tiles * 1179648) / (us_w1 * 1e-6) / 1e9
        gbs_w2 = (n_tiles * 1376256) / (us_w2 * 1e-6) / 1e9
        total_moe_ms = (us_r + us_q + us_w1 + us_w2) * 28 / 1e3
        print(
            f"  MoE  router+preq   x28: {us_r:6.1f} + {us_q:5.1f} us (tiles={n_tiles}, pairs={n_pairs}, avg={n_pairs / max(n_tiles, 1):.1f} tok/tile) | total {(us_r + us_q) * 28 / 1e3:5.2f} ms"
        )
        print(
            f"  MoE  w1_k6 (q8out) x28: {us_w1:7.1f} us | {gbs_w1:6.1f} GB/s ({gbs_w1 / ROOFLINE_GBS * 100:4.1f}% GDDR6) | total {us_w1 * 28 / 1e3:5.2f} ms"
        )
        print(
            f"  MoE  w2_k7 (q8in)  x28: {us_w2:7.1f} us | {gbs_w2:6.1f} GB/s ({gbs_w2 / ROOFLINE_GBS * 100:4.1f}% GDDR6) | total {us_w2 * 28 / 1e3:5.2f} ms"
        )

        # --- 4. GDP-3 Chunkwise Parallel WY FP16-WMMA (H=12 per GPU, 32 layers) ---
        H = 12
        n_chunks = (M + 15) // 16
        a = PfArena()
        offs = [
            a.alloc_zero(M * H * 128 * 4),
            a.alloc_zero(M * H * 3 * 128 * 4),
            a.alloc_zero(M * H * 3 * 64 * 4),
            a.alloc_zero(M * H * 64 * 4),
            a.alloc_zero(M * H * 4),
            a.alloc_zero(M * H * 3 * 4),
            a.alloc_zero(H * 128 * 4 * 2),
            a.alloc_zero(H * 3 * 128 * 4 * 2),
            a.alloc_zero(H * 3 * 64 * 4 * 2),
            a.alloc_zero(H * 128 * 3 * 4),
            a.alloc_zero(H * 3 * 128 * 3 * 4),
            a.alloc_zero(H * 3 * 64 * 3 * 4),
            a.alloc_zero(H * 128 * 64 * 4),
            a.alloc_zero(H * 2),
            a.alloc_zero(H * 2),
            a.alloc_zero(H * 64 * 2),
            a.alloc_zero(M * H * 64 * 4),
        ]
        wy_ws_off = a.alloc_zero(H * n_chunks * 45056)
        pm = ((1 << 17) - 1) | (1 << 18)
        ka_g1 = struct.pack("<17QIIQII", *offs, M, H, wy_ws_off, 1, 0)
        c_g1 = a.add_cmd(KID_PF_GDP3, H * n_chunks * 256, 256, 40960, 20, pm, ka_g1)
        ka_g2 = struct.pack("<17QIIQII", *offs, M, H, wy_ws_off, 2, 0)
        c_g2 = a.add_cmd(KID_PF_GDP3, H * 256, 256, 40960, 20, pm, ka_g2)
        timings, _ = a.run(build_dir, bin_path)
        us_g1 = timings[c_g1] / 20 / 1e3
        us_g2 = timings[c_g2] / 20 / 1e3
        us_g = us_g1 + us_g2
        total_gdp_ms = us_g * 32 / 1e3
        print(f"  GDP3 WY (prep+scan) x32: {us_g1:6.1f} + {us_g2:6.1f} = {us_g:6.1f} us | total {total_gdp_ms:5.2f} ms")

        # --- 5. DSA Flash-MQA + Indexer @ 2K (packed 2-tok), 16K, & 128K context (8 layers) ---
        dsa_totals = {}
        for ctx_label, pos_s in [("2K", 2048 - M), ("16K", 16384), ("128K", 131072)]:
            a = PfArena()
            max_seq = pos_s + M
            use_pack2 = max_seq <= 2048
            o_kin = a.alloc_zero(M * 256 * 4)
            o_vin = a.alloc_zero(M * 256 * 4)
            o_kiin = a.alloc_zero(M * 128 * 4)
            o_kiw = a.alloc_zero(128 * 2)
            o_kib = a.alloc_zero(128 * 2)
            o_qin = a.alloc_zero(M * 3072 * 4)
            o_qw = a.alloc_zero(3072 * 2)
            o_qb = a.alloc_zero(3072 * 2)
            o_qout = a.alloc_zero(M * 3072 * 4)
            o_kc = a.alloc_zero(max_seq * 256)
            o_ks = a.alloc_data(np.ones(max_seq, dtype=np.float32))
            o_vc = a.alloc_zero(max_seq * 256)
            o_vs = a.alloc_data(np.ones(max_seq, dtype=np.float32))
            o_kic = a.alloc_zero(max_seq * 128)
            o_kis = a.alloc_data(np.ones(max_seq, dtype=np.float32))
            o_qidx = a.alloc_zero(M * 4 * 128 * 4)
            o_widx = a.alloc_data(np.ones((M, 4), dtype=np.float32))
            sc_stride = ((max_seq * 4 + 255) // 256) * 256
            o_sc = a.alloc_zero(M * sc_stride)
            o_topk = a.alloc_data(np.tile(np.arange(2048, dtype=np.int32), (M, 1)))
            o_q = a.alloc_zero(M * 8 * 256 * 4)
            o_out = a.alloc_zero(M * 8 * 256 * 4)

            ka0 = struct.pack(
                "<15QII",
                o_kin,
                o_vin,
                o_kiin,
                o_kiw,
                o_kib,
                o_qin,
                o_qw,
                o_qb,
                o_qout,
                o_kc,
                o_ks,
                o_vc,
                o_vs,
                o_kic,
                o_kis,
                pos_s,
                0,
            )
            c0 = a.add_cmd(KID_PF_DSA, 2 * M * 256, 256, 64, 10, (1 << 15) - 1, ka0)

            ka1 = bytearray(128)
            struct.pack_into("<6QII", ka1, 0, o_qidx, o_widx, o_kic, o_kis, o_sc, o_topk, 2048, sc_stride)
            struct.pack_into("<II", ka1, 0x78, pos_s, 1 | 4)  # skip dense emit when <= 2048
            c1 = a.add_cmd(KID_PF_DSA, M * 256, 256, 6400, 10, 0x3F, bytes(ka1))

            ka2 = bytearray(128)
            struct.pack_into("<7QII", ka2, 0, o_q, o_kc, o_ks, o_vc, o_vs, o_topk, o_out, 8, 2048)
            struct.pack_into("<III", ka2, 0x74, M, pos_s, (2 | 4) if use_pack2 else 2)
            gx2 = (((M + 1) // 2) if use_pack2 else M) * 256
            c2 = a.add_cmd(KID_PF_DSA, gx2, 256, 9216, 10, 0x7F, bytes(ka2))

            timings, _ = a.run(build_dir, bin_path)
            u0, u1, u2 = timings[c0] / 10 / 1e3, timings[c1] / 10 / 1e3, timings[c2] / 10 / 1e3
            ms_dsa = (u0 + u1 + u2) * 8 / 1e3
            dsa_totals[ctx_label] = ms_dsa
            ptag = "pack2" if use_pack2 else "1tok "
            print(
                f"  DSA  @{ctx_label:4s} ({ptag} m0+m1+m2) x 8: {u0:6.1f} + {u1:6.1f} + {u2:6.1f} us | total {ms_dsa:5.2f} ms"
            )

        # Full-model 44-layer summary (adding fixed estimate for 72 PCIe AllReduces + norms/wideRW)
        misc_ar_ms = 1.5 + 0.004 * M  # 72 batched ARs + bandwidth term for M*3072*4*72
        for ctx_label in ["2K", "16K", "128K"]:
            total_ms = total_k12_ms + total_bf16_ms + total_moe_ms + total_gdp_ms + dsa_totals[ctx_label] + misc_ar_ms
            tok_s = M / (total_ms * 1e-3)
            print(
                f"  >>> PROJECTED FULL-MODEL 2xR9700 @{ctx_label} (M={M}): "
                f"K12={total_k12_ms:.2f} + BF16={total_bf16_ms:.2f} + MoE={total_moe_ms:.2f} + "
                f"GDP3={total_gdp_ms:.2f} + DSA={dsa_totals[ctx_label]:.2f} + AR/norm~{misc_ar_ms:.2f} "
                f"= {total_ms:.2f} ms  ==>  {tok_s:,.0f} tok/s!"
            )


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--mode", choices=("all", "parity", "bench"), default="all")
    ap.add_argument("--build-dir", default="build_pf")
    args = ap.parse_args()
    build_dir = Path(args.build_dir)
    bin_path = build_dir / "test_pf_kernels"
    if args.mode in ("all", "parity"):
        run_parity(build_dir, bin_path)
    if args.mode in ("all", "bench"):
        run_benchmarks(build_dir, bin_path)


if __name__ == "__main__":
    main()
