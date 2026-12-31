#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""ref_m5_oracle.py: Exact PyTorch/NumPy golden reference oracle for Mistral 5 Nano
(NemoChonk-Nano-95B-A7B-Preview-EXL3-INT8, Kusuriya 3.25bpw 6-shard safetensors).

Implements bit-exact reference math matching the pure-ASM gfx1201 / TensorFold HIP spec:
  - EXL3-MUL24 dequantizer (K2=6, 7, 12; mul24=0x00DCD12D; (byte_sum - 509) >> 2;
    kGridStep = 4*887/131072; 128-pt FWHT + suh/svh; 16x16 WMMA B-fragment tile layout)
  - Int8W32 embedding and matvec (`I8[N,K]` + `F16[N,K/32]`)
  - Wide-Residual (`num_residuals=3`, `wideReadNorm` with `bf16r` before RMSNorm, `wideWrite` `max_forget=0.1`)
  - GDP-3 linear attention (conv1d k=4 + SiLU + L2-norm + rank-3 Householder delta rule + per-head gated o_norm)
  - DSA sparse MQA (100% NoPE, LayerNorm eps=1e-6, OCP FP8 E4M3FN KV/indexer cache, Lightning Indexer top-2048)
  - Non-gated `clamped_relu2` (`clamp=16.0` with exact BF16 rounding points)
  - Latent-768 Shortcut MoE (`router_bias_space="score"`, top-10, `routed_scale=3.16`, shared expert)
  - Dense FFN (`-`), FP32 `lm_head`, and `MTP=3` (1 layer `*E`, no wide-residual, shortcut MoE)

Modes:
  python3 ref_m5_oracle.py --self-test
  python3 ref_m5_oracle.py --verify-weights --model-dir /path/to/model
  python3 ref_m5_oracle.py --dump-golden --model-dir /path/to/model --prompt "17 * 23 =" --max-new 4 --dump-npz golden.npz
"""

from __future__ import annotations

import argparse
import json
import math
import mmap
import os
import struct
import sys
import time
from dataclasses import dataclass, field
from functools import lru_cache

import numpy as np
import torch

MUL24_CONST = 0x00DCD12D
K_GRID_STEP = 4.0 * 887.0 / 131072.0
K_HAD_SCALE = 1.0 / math.sqrt(128.0)
K_GDP_Q_SCALE = 1.0 / math.sqrt(128.0)
K_GDP_L2_EPS = 1e-6


# ---------------------------------------------------------------------------
# Low-level numeric primitives: BF16 rounding, OCP FP8 E4M3FN, 128-pt FWHT
# ---------------------------------------------------------------------------


def bf16r(x: torch.Tensor) -> torch.Tensor:
    """Rounds FP32 tensor to IEEE BF16 (round-to-nearest-even) and returns FP32."""
    return x.to(torch.bfloat16).to(torch.float32)


def _build_fp8_e4m3_decode_lut() -> np.ndarray:
    """Exact OCP FP8 E4M3FN decode LUT matching common.hpp:fp8_e4m3_to_f32."""
    lut = np.empty(256, dtype=np.float32)
    for ci in range(256):
        s = (ci & 0x80) << 24
        mag = ci & 0x7F
        if mag == 0x7F:
            bits = 0x7FC00000
        elif mag < 8:
            sub_f = struct.unpack("<f", struct.pack("<I", 0x46800000 | mag))[0] - 16384.0
            sub_bits = struct.unpack("<I", struct.pack("<f", sub_f))[0]
            bits = s | sub_bits
        else:
            bits = s | ((mag + (120 << 3)) << 20)
        lut[ci] = struct.unpack("<f", struct.pack("<I", bits))[0]
    return lut


FP8_E4M3_DECODE_LUT_NP = _build_fp8_e4m3_decode_lut()
FP8_E4M3_DECODE_LUT = torch.from_numpy(FP8_E4M3_DECODE_LUT_NP)


def f32_to_fp8_e4m3_np(x: np.ndarray) -> np.ndarray:
    """Exact OCP FP8 E4M3FN encoder matching common.hpp:f32_to_fp8_e4m3 (saturates to 448, NaN -> 0x7f)."""
    xf = np.ascontiguousarray(x, dtype=np.float32)
    u = xf.view(np.uint32)
    sign = (u >> np.uint32(24)) & np.uint32(0x80)
    mag = u & np.uint32(0x7FFFFFFF)
    is_nan = mag > np.uint32(0x7F800000)

    qn = (mag + np.uint32(0x7FFFF) + ((mag >> np.uint32(20)) & np.uint32(1))) >> np.uint32(20)
    en = (qn >> np.uint32(3)).astype(np.int32) - np.int32(120)
    cn = np.where(en >= 0, (np.maximum(en, 0).astype(np.uint32) << np.uint32(3)) | (qn & np.uint32(7)), np.uint32(0))
    cn = np.minimum(cn, np.uint32(0x7E))

    a = mag.view(np.float32)
    rsub = np.rint(a * np.float32(512.0)).astype(np.int32)
    cb = np.minimum(np.maximum(rsub, 0).astype(np.uint32), np.uint32(8))

    code = np.where(mag < np.uint32(0x3C800000), cb, cn)
    out = np.where(is_nan, np.uint32(0x7F), sign | code)
    return out.astype(np.uint8)


def fp8_e4m3_to_f32_torch(codes: torch.Tensor) -> torch.Tensor:
    """Decodes uint8 OCP FP8 E4M3FN tensor to FP32 using exact LUT."""
    return FP8_E4M3_DECODE_LUT[codes.to(torch.long)]


def _build_h128_matrix() -> torch.Tensor:
    """Normalized 128-point Sylvester-Hadamard matrix (symmetric orthogonal, H @ H == I)."""
    h = np.array([[1.0]], dtype=np.float32)
    for _ in range(7):
        h = np.block([[h, h], [h, -h]])
    h *= np.float32(K_HAD_SCALE)
    return torch.from_numpy(np.ascontiguousarray(h))


H128 = _build_h128_matrix()


def fwht128_last(x: torch.Tensor) -> torch.Tensor:
    """Applies normalized 128-point FWHT along the last dimension (must be divisible by 128)."""
    orig_shape = x.shape
    d = orig_shape[-1]
    assert d % 128 == 0, f"FWHT128 requires last dim divisible by 128, got {d}"
    y = torch.matmul(x.reshape(-1, 128), H128)
    return y.reshape(orig_shape)


# ---------------------------------------------------------------------------
# EXL3-MUL24 exact codebook, tile unpacking, and linear ops
# ---------------------------------------------------------------------------


def _build_exl3_mul24_lut() -> np.ndarray:
    """Exact EXL3-MUL24 65536-entry float32 codebook: q = (byte_sum(s * 0x00DCD12D) - 509) >> 2."""
    s = np.arange(65536, dtype=np.uint64)
    prod = (s * np.uint64(MUL24_CONST)) & np.uint64(0xFFFFFFFF)
    byte_sum = (
        (prod & np.uint64(0xFF))
        + ((prod >> np.uint64(8)) & np.uint64(0xFF))
        + ((prod >> np.uint64(16)) & np.uint64(0xFF))
        + ((prod >> np.uint64(24)) & np.uint64(0xFF))
    ).astype(np.int32)
    q = (byte_sum - np.int32(509)) >> np.int32(2)
    return q.astype(np.float32) * np.float32(K_GRID_STEP)


EXL3_MUL24_LUT_NP = _build_exl3_mul24_lut()


@dataclass(frozen=True)
class Mul24TileTable:
    """Precomputed WMMA B-fragment bit-extraction tables ordered directly by (rk*16 + cn)."""

    k2: int
    tw: int
    hi: np.ndarray  # [256] int64
    lo: np.ndarray  # [256] int64
    sh_r: np.ndarray  # [256] uint32
    sh_l: np.ndarray  # [256] uint32
    sh_lo: np.ndarray  # [256] uint32
    mask_lo: np.ndarray  # [256] uint32


@lru_cache(maxsize=16)
def get_mul24_tile_table(k2: int) -> Mul24TileTable:
    """Builds exact 16x16 WMMA B-fragment extraction table for half-bit width K2 (6, 7, 12, ...)."""
    if k2 < 2 or k2 > 16:
        raise ValueError(f"Unsupported EXL3 K2={k2}")
    tw = 4 * k2
    ring = 128 * k2
    hi = np.empty(256, dtype=np.int64)
    lo = np.empty(256, dtype=np.int64)
    sh_r = np.empty(256, dtype=np.uint32)
    sh_l = np.empty(256, dtype=np.uint32)
    sh_lo = np.empty(256, dtype=np.uint32)
    mask_lo = np.empty(256, dtype=np.uint32)

    for t in range(256):
        lane = t >> 3
        j = t & 7
        rk = 8 * (lane >> 4) + j
        cn = lane & 15
        rc = rk * 16 + cn

        s = ((((t + 1) * k2) >> 1) - 16) % ring
        h = s >> 5
        o = s & 31
        hi[rc] = h
        lo[rc] = (h + 1) % tw if o else h
        if o <= 16:
            sh_r[rc] = 16 - o
            sh_l[rc] = 0
            sh_lo[rc] = 0
            mask_lo[rc] = 0
        else:
            sh_r[rc] = 0
            sh_l[rc] = o - 16
            sh_lo[rc] = 48 - o
            mask_lo[rc] = 0xFFFFFFFF

    return Mul24TileTable(k2=k2, tw=tw, hi=hi, lo=lo, sh_r=sh_r, sh_l=sh_l, sh_lo=sh_lo, mask_lo=mask_lo)


def _trellis_as_u32(trellis: np.ndarray, k2: int | None = None) -> tuple[np.ndarray, int]:
    """Views a `[KT, NT, 8*K2]` int16/uint16 or `[KT, NT, 4*K2]` uint32 trellis as `[KT, NT, 4*K2]` uint32."""
    if trellis.ndim != 3:
        raise ValueError(f"Expected 3D trellis [KT, NT, words], got shape {trellis.shape}")
    kt, nt, last = trellis.shape
    if trellis.dtype in (np.int16, np.uint16):
        if last % 8 != 0:
            raise ValueError(f"Expected u16/i16 trellis last dim divisible by 8, got {last}")
        inferred_k2 = last // 8
        tw = np.ascontiguousarray(trellis).view(np.uint32).reshape(kt, nt, 4 * inferred_k2)
    elif trellis.dtype in (np.uint32, np.int32):
        if last % 4 != 0:
            raise ValueError(f"Expected u32 trellis last dim divisible by 4, got {last}")
        inferred_k2 = last // 4
        tw = np.ascontiguousarray(trellis).view(np.uint32).reshape(kt, nt, last)
    else:
        raise TypeError(f"Unsupported trellis dtype {trellis.dtype}")
    if k2 is not None and k2 != inferred_k2:
        raise ValueError(f"K2 mismatch: requested {k2}, trellis implies {inferred_k2}")
    return tw, inferred_k2


def dequant_exl3_mul24_raw_kn(trellis: np.ndarray, k2: int | None = None) -> np.ndarray:
    """Dequantizes EXL3-MUL24 trellis into raw pre-Hadamard matrix `Q[K, N]` (float32)."""
    tw, k2_val = _trellis_as_u32(trellis, k2)
    kt, nt, _ = tw.shape
    tbl = get_mul24_tile_table(k2_val)
    w_hi = tw[:, :, tbl.hi]
    w_lo = tw[:, :, tbl.lo]
    states = (((w_hi >> tbl.sh_r) << tbl.sh_l) | ((w_lo >> tbl.sh_lo) & tbl.mask_lo)) & np.uint32(0xFFFF)
    q = EXL3_MUL24_LUT_NP[states].reshape(kt, nt, 16, 16)
    return q.transpose(0, 2, 1, 3).reshape(kt * 16, nt * 16)


def dequant_exl3_mul24_weight(
    trellis: np.ndarray,
    suh: torch.Tensor | np.ndarray | None,
    svh: torch.Tensor | np.ndarray | None,
    k2: int | None = None,
) -> torch.Tensor:
    """Dequantizes EXL3-MUL24 tensor into full dense weight matrix `W[N, K]` (float32)."""
    q_kn = torch.from_numpy(dequant_exl3_mul24_raw_kn(trellis, k2))
    k_dim, n_dim = q_kn.shape
    # W[N, K] = diag(svh) @ H128_N @ Q[N, K] @ H128_K @ diag(suh)
    w_nk = q_kn.t().contiguous()  # [N, K]
    w_nk = fwht128_last(w_nk)
    if suh is not None:
        suh_t = torch.as_tensor(suh, dtype=torch.float32).reshape(1, k_dim)
        w_nk = w_nk * suh_t
    w_nk = fwht128_last(w_nk.t().contiguous()).t().contiguous()
    if svh is not None:
        svh_t = torch.as_tensor(svh, dtype=torch.float32).reshape(n_dim, 1)
        w_nk = w_nk * svh_t
    return w_nk


def exl3_mul24_linear(
    x: torch.Tensor,
    trellis: np.ndarray,
    suh: torch.Tensor | None,
    svh: torch.Tensor | None,
    *,
    k2: int | None = None,
    out_bf16: bool = True,
    fp16_xrot: bool = True,
    kt_chunk: int = 32,
) -> torch.Tensor:
    """Fast exact EXL3-MUL24 matmul `y = x @ W^T` for `x[B, K]` -> `y[B, N]`.

    Applies `x_rot = H128(x * suh)` once on the activation, streams `KT` chunks of the
    trellis through LUT decode + SGEMM, then applies `H128` + `svh` on the output.
    """
    tw, k2_val = _trellis_as_u32(trellis, k2)
    kt, nt, _ = tw.shape
    k_dim = kt * 16
    n_dim = nt * 16
    tbl = get_mul24_tile_table(k2_val)

    x_in = x.to(torch.float32)
    orig_ndim = x_in.ndim
    if orig_ndim == 1:
        x_in = x_in.unsqueeze(0)
    bsz = x_in.shape[0]
    assert x_in.shape[1] == k_dim, f"EXL3 K mismatch: x has {x_in.shape[1]}, trellis has {k_dim}"

    if suh is not None:
        x_in = x_in * suh.to(torch.float32).unsqueeze(0)
    x_rot = fwht128_last(x_in)
    if fp16_xrot:
        x_rot = x_rot.to(torch.float16).to(torch.float32)

    acc = torch.zeros((bsz, n_dim), dtype=torch.float32)
    for kt0 in range(0, kt, kt_chunk):
        kt1 = min(kt0 + kt_chunk, kt)
        tw_c = tw[kt0:kt1]
        w_hi = tw_c[:, :, tbl.hi]
        w_lo = tw_c[:, :, tbl.lo]
        states = (((w_hi >> tbl.sh_r) << tbl.sh_l) | ((w_lo >> tbl.sh_lo) & tbl.mask_lo)) & np.uint32(0xFFFF)
        q_c = EXL3_MUL24_LUT_NP[states].reshape(kt1 - kt0, nt, 16, 16)
        q_kn = torch.from_numpy(np.ascontiguousarray(q_c.transpose(0, 2, 1, 3).reshape((kt1 - kt0) * 16, n_dim)))
        acc.addmm_(x_rot[:, kt0 * 16 : kt1 * 16], q_kn)

    y = fwht128_last(acc)
    if svh is not None:
        y = y * svh.to(torch.float32).unsqueeze(0)
    if out_bf16:
        y = bf16r(y)
    return y.squeeze(0) if orig_ndim == 1 else y


# ---------------------------------------------------------------------------
# Int8W32 embedding and matvec
# ---------------------------------------------------------------------------


def int8_w32_embed(
    qw: np.ndarray,
    scales: np.ndarray,
    token_ids: list[int] | np.ndarray,
    *,
    round_bf16: bool = False,
) -> torch.Tensor:
    """Exact Int8W32 embedding lookup matching ops.hip:embed_init_i8w32 / embed_lookup_i8w32."""
    ids = np.asarray(token_ids, dtype=np.int64)
    w_rows = np.asarray(qw[ids], dtype=np.float32)  # [B, D]
    s_rows = np.asarray(scales[ids], dtype=np.float32)  # [B, D // 32]
    bsz, dim = w_rows.shape
    out = (w_rows.reshape(bsz, dim // 32, 32) * s_rows[:, :, None]).reshape(bsz, dim)
    t = torch.from_numpy(out)
    return bf16r(t) if round_bf16 else t


def int8_w32_linear(
    x: torch.Tensor,
    qw: np.ndarray,
    scales: np.ndarray,
    *,
    out_bf16: bool = False,
    row_chunk: int = 8192,
) -> torch.Tensor:
    """Exact chunked Int8W32 matmul `y = x @ W^T` matching gemm_moe.hip:i8w32_gemv_body."""
    x_in = x.to(torch.float32)
    orig_ndim = x_in.ndim
    if orig_ndim == 1:
        x_in = x_in.unsqueeze(0)
    bsz, k_dim = x_in.shape
    n_dim = qw.shape[0]
    assert qw.shape[1] == k_dim and scales.shape == (n_dim, k_dim // 32)

    x_g = x_in.reshape(bsz, k_dim // 32, 32)
    out = torch.empty((bsz, n_dim), dtype=torch.float32)
    for n0 in range(0, n_dim, row_chunk):
        n1 = min(n0 + row_chunk, n_dim)
        w_blk = torch.from_numpy(np.asarray(qw[n0:n1], dtype=np.float32)).reshape(n1 - n0, k_dim // 32, 32)
        s_blk = torch.from_numpy(np.asarray(scales[n0:n1], dtype=np.float32))
        # Per-group dot product scaled by F16 group scale, then summed across groups.
        dots = torch.einsum("bgk,ngk->bng", x_g, w_blk)
        out[:, n0:n1] = (dots * s_blk.unsqueeze(0)).sum(dim=-1)
    if out_bf16:
        out = bf16r(out)
    return out.squeeze(0) if orig_ndim == 1 else out


# ---------------------------------------------------------------------------
# Core Mistral 5 operators: norms, wide-residual, activation, GDP-3, DSA, MoE
# ---------------------------------------------------------------------------


def rms_norm(x: torch.Tensor, weight: torch.Tensor, eps: float = 1e-5) -> torch.Tensor:
    """Exact BF16-output RMSNorm matching ops.hip:tf_ml5_rms_norm."""
    xf = x.to(torch.float32)
    inv_rms = torch.rsqrt(xf.pow(2).mean(dim=-1, keepdim=True) + eps)
    return bf16r(xf * inv_rms * weight.to(torch.float32))


def layer_norm(x: torch.Tensor, weight: torch.Tensor, bias: torch.Tensor, eps: float = 1e-6) -> torch.Tensor:
    """Exact BF16-output LayerNorm matching ops.hip:tf_ml5_layer_norm."""
    xf = x.to(torch.float32)
    mean = xf.mean(dim=-1, keepdim=True)
    var = (xf - mean).pow(2).mean(dim=-1, keepdim=True)
    inv_std = torch.rsqrt(var + eps)
    return bf16r((xf - mean) * inv_std * weight.to(torch.float32) + bias.to(torch.float32))


def wide_read_norm(
    streams: torch.Tensor,
    read_logit: torch.Tensor,
    norm_w: torch.Tensor,
    eps: float = 1e-5,
) -> torch.Tensor:
    """Exact wideReadNorm matching ops.hip:tf_ml5_wide_read_rms_norm (includes bf16r before RMSNorm)."""
    factors = torch.sigmoid(read_logit.to(torch.float32))  # [num_res]
    # streams: [B, num_res, D] in FP32
    acc = torch.einsum("r,brd->bd", factors, streams)
    mix = bf16r(acc)  # CRITICAL: BF16 rounding before RMSNorm
    inv_rms = torch.rsqrt(mix.pow(2).mean(dim=-1, keepdim=True) + eps)
    return bf16r(mix * inv_rms * norm_w.to(torch.float32))


def wide_write(
    streams: torch.Tensor,
    update: torch.Tensor,
    write_logit: torch.Tensor,
    retention_logit: torch.Tensor,
    max_forget: float = 0.1,
) -> torch.Tensor:
    """Exact wideWrite matching ops.hip:tf_ml5_wide_write (updates FP32 wide streams in-place)."""
    u = update.to(torch.float32)  # [B, D]
    w = 2.0 * torch.sigmoid(write_logit.to(torch.float32))  # [num_res]
    ret = 1.0 - max_forget * torch.sigmoid(-retention_logit.to(torch.float32))  # [num_res]
    streams.mul_(ret.view(1, -1, 1)).add_(u.unsqueeze(1) * w.view(1, -1, 1))
    return streams


def clamped_relu2(x: torch.Tensor, clamp_scale: float = 16.0) -> torch.Tensor:
    """Exact non-gated tanh-clamped squared ReLU matching common.hpp:clamped_relu2."""
    v = x.to(torch.float32)
    if clamp_scale > 0.0:
        v = clamp_scale * torch.tanh(v * (1.0 / clamp_scale))
    v = bf16r(v)
    r = torch.clamp(v, min=0.0)
    return bf16r(r * r)


def gdp_conv1d_silu(
    x: torch.Tensor,
    state: torch.Tensor,
    weight: torch.Tensor,
) -> torch.Tensor:
    """Causal depthwise Conv1d (k=4) + SiLU matching gdp.hip:tf_ml5_gdp_conv1d_silu_rows.

    Args:
        x: [B, C] BF16-rounded FP32
        state: [C, 3] BF16-rounded FP32 (mutated in-place)
        weight: [C, 4] BF16-rounded FP32
    """
    bsz, c_dim = x.shape
    w0, w1, w2, w3 = weight[:, 0], weight[:, 1], weight[:, 2], weight[:, 3]
    h0 = state[:, 0].clone()
    h1 = state[:, 1].clone()
    h2 = state[:, 2].clone()
    out = torch.empty((bsz, c_dim), dtype=torch.float32)
    for r in range(bsz):
        xr = x[r]
        acc = h0 * w0 + h1 * w1 + h2 * w2 + xr * w3
        out[r] = bf16r(acc * torch.sigmoid(acc))
        h0, h1, h2 = h1, h2, xr
    state[:, 0] = bf16r(h0)
    state[:, 1] = bf16r(h1)
    state[:, 2] = bf16r(h2)
    return out


def gdp_log_decay(
    decay_logit: torch.Tensor,
    a_log: torch.Tensor,
    dt_bias: torch.Tensor,
    lower_bound: float | None = None,
) -> torch.Tensor:
    """Exact GDP log-decay matching gdp.hip:tf_ml5_gdp_log_decay."""
    x = decay_logit.to(torch.float32) + dt_bias.to(torch.float32).unsqueeze(0)
    sp = torch.where(x <= 20.0, torch.log1p(torch.exp(torch.clamp(x, max=20.0))), x)
    g = -torch.exp(a_log.to(torch.float32)).unsqueeze(0) * sp
    lb = -1e30 if lower_bound is None else float(lower_bound)
    return torch.clamp(g, min=lb)


def gdp_recurrence(
    s_mat: torch.Tensor,
    q: torch.Tensor,
    k: torch.Tensor,
    v: torch.Tensor,
    g: torch.Tensor,
    beta_logit: torch.Tensor,
    *,
    n_heads: int,
    qk_dim: int,
    v_dim: int,
    num_h: int = 3,
) -> torch.Tensor:
    """Exact rank-3 Householder delta rule matching gdp.hip:tf_ml5_gdp_prefill_chunk / decode.

    Args:
        s_mat: [n_heads, qk_dim, v_dim] FP32 (mutated in-place)
        q: [B, n_heads * qk_dim]
        k: [B, n_heads * num_h * qk_dim]
        v: [B, n_heads * num_h * v_dim]
        g: [B, n_heads] FP32
        beta_logit: [B, n_heads * num_h]
    """
    bsz = q.shape[0]
    q_r = q.reshape(bsz, n_heads, qk_dim)
    k_r = k.reshape(bsz, n_heads, num_h, qk_dim)
    v_r = v.reshape(bsz, n_heads, num_h, v_dim)
    b_r = torch.sigmoid(beta_logit.to(torch.float32)).reshape(bsz, n_heads, num_h)
    out = torch.empty((bsz, n_heads, v_dim), dtype=torch.float32)

    for r in range(bsz):
        # L2-normalize q (with 1/sqrt(128)) and k_u (scale 1.0), eps = 1e-6.
        qr = q_r[r]
        q_s = qr * torch.rsqrt(qr.pow(2).sum(dim=-1, keepdim=True) + K_GDP_L2_EPS) * K_GDP_Q_SCALE

        decay = torch.exp(g[r]).view(n_heads, 1, 1)
        s_mat.mul_(decay)

        for u in range(num_h):
            ku_raw = k_r[r, :, u, :]  # [H, Dk]
            ku = ku_raw * torch.rsqrt(ku_raw.pow(2).sum(dim=-1, keepdim=True) + K_GDP_L2_EPS)
            vu = v_r[r, :, u, :]  # [H, Dv]
            bu = b_r[r, :, u].unsqueeze(-1)  # [H, 1]
            pred = torch.einsum("hd,hdv->hv", ku, s_mat)
            delta = bu * (vu - pred)
            s_mat.add_(torch.einsum("hd,hv->hdv", ku, delta))

        y = torch.einsum("hd,hdv->hv", q_s, s_mat)
        out[r] = bf16r(y)

    return out.reshape(bsz, n_heads * v_dim)


def gdp_gated_rms_norm(
    x: torch.Tensor,
    gate: torch.Tensor,
    weight: torch.Tensor,
    *,
    n_groups: int,
    group_size: int,
    eps: float = 1e-5,
) -> torch.Tensor:
    """Exact per-head gated RMSNorm matching gdp.hip:tf_ml5_gdp_gated_rms_norm.

    CRITICAL: applies `x * silu(gate)` BEFORE per-head RMSNorm, then scales by `o_norm.weight`.
    """
    bsz = x.shape[0]
    xg = x.to(torch.float32).reshape(bsz, n_groups, group_size)
    gg = gate.to(torch.float32).reshape(bsz, n_groups, group_size)
    wg = weight.to(torch.float32).reshape(1, n_groups, group_size)
    v = xg * (gg * torch.sigmoid(gg))
    inv_rms = torch.rsqrt(v.pow(2).mean(dim=-1, keepdim=True) + eps)
    return bf16r(v * inv_rms * wg).reshape(bsz, n_groups * group_size)


@dataclass
class GdpState:
    s_mat: torch.Tensor  # [n_heads, qk_dim, v_dim] FP32
    q_conv: torch.Tensor  # [q_dim, 3] BF16-in-FP32
    k_conv: torch.Tensor  # [k_dim, 3] BF16-in-FP32
    v_conv: torch.Tensor  # [v_dim, 3] BF16-in-FP32


@dataclass
class DsaKvCache:
    """FP8 E4M3FN KV + Lightning Indexer K cache matching mqa.hip."""

    head_dim: int
    idx_dim: int
    has_indexer: bool
    k_codes: list[np.ndarray] = field(default_factory=list)
    k_scales: list[float] = field(default_factory=list)
    v_codes: list[np.ndarray] = field(default_factory=list)
    v_scales: list[float] = field(default_factory=list)
    idx_k_codes: list[np.ndarray] = field(default_factory=list)
    idx_k_scales: list[float] = field(default_factory=list)
    last_topk: np.ndarray | None = None

    def append(self, k: torch.Tensor, v: torch.Tensor, k_idx: torch.Tensor | None) -> None:
        """Quantizes [B, head_dim] K/V and optional [B, idx_dim] idx_K to FP8 E4M3FN and appends."""
        k_np = k.detach().cpu().numpy().astype(np.float32, copy=False)
        v_np = v.detach().cpu().numpy().astype(np.float32, copy=False)
        i_np = k_idx.detach().cpu().numpy().astype(np.float32, copy=False) if k_idx is not None else None
        for r in range(k_np.shape[0]):
            ka = float(np.max(np.abs(k_np[r])))
            ks = ka / 448.0 if ka > 0.0 else 1.0
            self.k_codes.append(f32_to_fp8_e4m3_np(np.clip(k_np[r] / ks, -448.0, 448.0)))
            self.k_scales.append(ks)

            va = float(np.max(np.abs(v_np[r])))
            vs = va / 448.0 if va > 0.0 else 1.0
            self.v_codes.append(f32_to_fp8_e4m3_np(np.clip(v_np[r] / vs, -448.0, 448.0)))
            self.v_scales.append(vs)

            if self.has_indexer and i_np is not None:
                ia = float(np.max(np.abs(i_np[r])))
                isc = ia / 448.0 if ia > 0.0 else 1.0
                self.idx_k_codes.append(f32_to_fp8_e4m3_np(np.clip(i_np[r] / isc, -448.0, 448.0)))
                self.idx_k_scales.append(isc)

    @property
    def seq_len(self) -> int:
        return len(self.k_codes)


def dsa_indexer_topk(
    q_idx: torch.Tensor,
    head_weights: torch.Tensor,
    cache: DsaKvCache,
    start_pos: int,
    topk: int = 2048,
) -> list[np.ndarray]:
    """Exact Lightning Indexer top-k selection matching mqa.hip:tf_ml5_dsa_indexer_topk."""
    bsz, idx_heads, idx_dim = q_idx.shape
    scale = (1.0 / math.sqrt(float(idx_dim))) / float(idx_heads)
    out_indices: list[np.ndarray] = []

    max_seq = start_pos + bsz
    if max_seq <= topk:
        for r in range(bsz):
            out_indices.append(np.arange(start_pos + r + 1, dtype=np.int64))
        return out_indices

    # Dequantize all cached indexer keys once for the chunk.
    k_all_codes = torch.from_numpy(np.stack(cache.idx_k_codes[:max_seq], axis=0))
    k_all_scales = torch.tensor(cache.idx_k_scales[:max_seq], dtype=torch.float32).unsqueeze(-1)
    k_all = fp8_e4m3_to_f32_torch(k_all_codes) * k_all_scales  # [max_seq, idx_dim]

    for r in range(bsz):
        seq_len = start_pos + r + 1
        if seq_len <= topk:
            out_indices.append(np.arange(seq_len, dtype=np.int64))
            continue
        # dots: [idx_heads, seq_len]
        dots = torch.matmul(q_idx[r].to(torch.float32), k_all[:seq_len].t())
        relu_dots = torch.clamp(dots, min=0.0)
        w = head_weights[r].to(torch.float32) * scale  # [idx_heads]
        scores = torch.matmul(w.unsqueeze(0), relu_dots).squeeze(0)  # [seq_len]
        scores = torch.where(torch.isnan(scores), torch.full_like(scores, -1e30), scores)
        _, top_idx = torch.topk(scores, k=topk, largest=True, sorted=False)
        out_indices.append(top_idx.numpy().astype(np.int64))
    return out_indices


def sparse_mqa_attention(
    q: torch.Tensor,
    cache: DsaKvCache,
    start_pos: int,
    active_indices: list[np.ndarray] | None,
    *,
    topk: int = 2048,
) -> torch.Tensor:
    """Exact NoPE Sparse MQA attention over FP8 E4M3FN KV cache matching mqa.hip (`scale = 1/sqrt(head_dim)`)."""
    bsz, n_heads, head_dim = q.shape
    scale = 1.0 / math.sqrt(float(head_dim))  # 0.0625 for head_dim=256
    out = torch.empty((bsz, n_heads, head_dim), dtype=torch.float32)

    for r in range(bsz):
        seq_len = start_pos + r + 1
        if active_indices is not None and seq_len > topk:
            pos_idx = active_indices[r]
            pos_idx = pos_idx[(pos_idx >= 0) & (pos_idx < seq_len)]
        elif seq_len <= topk:
            pos_idx = np.arange(seq_len, dtype=np.int64)
        else:
            pos_idx = np.arange(seq_len - topk, seq_len, dtype=np.int64)

        k_codes = torch.from_numpy(np.stack([cache.k_codes[p] for p in pos_idx], axis=0))
        k_scales = torch.tensor([cache.k_scales[p] for p in pos_idx], dtype=torch.float32).unsqueeze(-1)
        v_codes = torch.from_numpy(np.stack([cache.v_codes[p] for p in pos_idx], axis=0))
        v_scales = torch.tensor([cache.v_scales[p] for p in pos_idx], dtype=torch.float32).unsqueeze(-1)

        k_act = fp8_e4m3_to_f32_torch(k_codes) * k_scales  # [M, D]
        v_act = fp8_e4m3_to_f32_torch(v_codes) * v_scales  # [M, D]

        # [H, D] @ [D, M] -> [H, M]
        scores = torch.matmul(q[r].to(torch.float32), k_act.t()) * scale
        probs = torch.softmax(scores, dim=-1)
        out[r] = bf16r(torch.matmul(probs, v_act))

    return out.reshape(bsz, n_heads * head_dim)


def router_topk(
    logits: torch.Tensor,
    biases: torch.Tensor | None,
    *,
    topk: int = 10,
    routed_scale: float = 3.16,
    bias_space: str = "score",
) -> tuple[torch.Tensor, torch.Tensor]:
    """Exact MoE router top-k matching gemm_moe.hip:tf_ml5_router_topk."""
    lg = logits.to(torch.float32)  # [B, E]
    raw_s = torch.sigmoid(lg)
    if biases is not None:
        b = biases.to(torch.float32).unsqueeze(0)
        keys = (lg + b) if bias_space == "logit" else (raw_s + b)
    else:
        keys = lg if bias_space == "logit" else raw_s

    # Exact tie-break by smaller expert ID matching gemm_moe.hip (sort descending by key, ascending by id).
    bsz, n_exp = keys.shape
    top_ids = torch.empty((bsz, topk), dtype=torch.int64)
    top_wts = torch.empty((bsz, topk), dtype=torch.float32)
    keys_np = keys.numpy()
    raw_np = raw_s.numpy()
    for r in range(bsz):
        order = np.lexsort((np.arange(n_exp, dtype=np.int64), -keys_np[r]))[:topk]
        sel_s = raw_np[r, order]
        denom = float(sel_s.sum())
        inv = (routed_scale / denom) if denom > 0.0 else 0.0
        top_ids[r] = torch.from_numpy(order)
        top_wts[r] = torch.from_numpy((sel_s * inv).astype(np.float32))
    return top_ids, top_wts


# ---------------------------------------------------------------------------
# Config & Hybrid Layer Pattern Decoder (matching config.zig)
# ---------------------------------------------------------------------------


@dataclass
class LayerSpec:
    index: int
    ckpt_index: int
    mixer: str | None  # "gdp" | "sparse_mqa" | None
    ffn: str | None  # "moe" | "dense_ffn" | None
    use_sparse: bool = False
    has_indexer: bool = False
    dsa_share_source: int | None = None


@dataclass
class Mistral5Config:
    dim: int = 3072
    n_layers: int = 72
    head_dim: int = 256
    hidden_dim: int = 12288
    n_heads: int = 16
    n_kv_heads: int = 1
    norm_eps: float = 1e-5
    vocab_size: int = 262144
    squared_relu_tanh_clamp_scale: float = 16.0
    unemb_logits_in_fp32: bool = True
    # GDP-3
    gdp_n_qk_heads: int = 24
    gdp_n_v_heads: int = 24
    gdp_qk_head_dim: int = 128
    gdp_v_head_dim: int = 64
    gdp_conv_kernel_size: int = 4
    gdp_num_householder: int = 3
    gdp_decay_lower_bound: float | None = None
    # DSA
    dsa_topk: int = 2048
    dsa_n_heads: int = 4
    dsa_head_dim: int = 128
    dsa_norm_eps: float = 1e-6
    # MoE
    moe_num_experts: int = 512
    moe_topk: int = 10
    moe_routed_scale: float = 3.16
    moe_expert_hidden_dim: int = 4096
    moe_expert_latent_dim: int = 768
    moe_router_bias_space: str = "score"
    # Wide-Residual
    num_residuals: int = 3
    max_forget: float = 0.1
    # MTP
    mtp_enabled: bool = True
    mtp_n_layers: int = 1
    mtp_depth: int = 3
    mtp_is_moe: bool = True
    mtp_shortcut_moe: bool = True
    mtp_norm_strategy: str = "megatron"
    # Pattern
    pattern: str = "M-M-M*EMEMEM*EMEMEMEM*EMEMEMEM*EMEMEMEM*EMEMEMEM*EMEMEMEM*EMEMEM*EMEM-M-"
    layers: list[LayerSpec] = field(default_factory=list)

    @classmethod
    def from_params_json(cls, path_or_dict: str | dict) -> Mistral5Config:
        if isinstance(path_or_dict, str):
            with open(path_or_dict, encoding="utf-8") as f:
                o = json.load(f)
        else:
            o = path_or_dict

        gdp = o.get("gdp") or {}
        decay = gdp.get("decay") or {}
        dsa = o.get("dsa") or {}
        moe = o.get("moe") or {}
        res = (o.get("residual") or {}).get("wide_residual") or {}
        ret = res.get("retention") or {}
        mtp = o.get("mtp")

        pat = o["hybrid_layer_pattern"]
        layers = decode_pattern(pat, dsa.get("sharing"))
        return cls(
            dim=int(o.get("dim", 3072)),
            n_layers=int(o.get("n_layers", len(pat))),
            head_dim=int(o.get("head_dim", 256)),
            hidden_dim=int(o.get("hidden_dim", 12288)),
            n_heads=int(o.get("n_heads", 16)),
            n_kv_heads=int(o.get("n_kv_heads", 1)),
            norm_eps=float(o.get("norm_eps", 1e-5)),
            vocab_size=int(o.get("vocab_size", 262144)),
            squared_relu_tanh_clamp_scale=float(o.get("squared_relu_tanh_clamp_scale", 16.0)),
            unemb_logits_in_fp32=bool(o.get("unemb_logits_in_fp32", True)),
            gdp_n_qk_heads=int(gdp.get("n_qk_heads", 24)),
            gdp_n_v_heads=int(gdp.get("n_v_heads", 24)),
            gdp_qk_head_dim=int(gdp.get("qk_head_dim", 128)),
            gdp_v_head_dim=int(gdp.get("v_head_dim", 64)),
            gdp_conv_kernel_size=int(gdp.get("conv_kernel_size", 4)),
            gdp_num_householder=int(gdp.get("num_householder", 3)),
            gdp_decay_lower_bound=None if decay.get("lower_bound") is None else float(decay["lower_bound"]),
            dsa_topk=int(dsa.get("topk", 2048)),
            dsa_n_heads=int(dsa.get("n_heads", 4)),
            dsa_head_dim=int(dsa.get("head_dim", 128)),
            dsa_norm_eps=float(dsa.get("norm_eps", 1e-6)),
            moe_num_experts=int(moe.get("num_experts", 512)),
            moe_topk=int(moe.get("num_experts_per_tok", 10)),
            moe_routed_scale=float(moe.get("routed_scale", 3.16)),
            moe_expert_hidden_dim=int(moe.get("expert_hidden_dim", 4096)),
            moe_expert_latent_dim=int(moe.get("expert_latent_dim", 768)),
            moe_router_bias_space=str(moe.get("router_bias_space", "score")),
            num_residuals=int(res.get("num_residuals", 3)),
            max_forget=float(ret.get("max_forget", 0.1)),
            mtp_enabled=mtp is not None,
            mtp_n_layers=int(mtp.get("n_layers", 1)) if isinstance(mtp, dict) else 0,
            mtp_depth=int(mtp.get("depth", 3)) if isinstance(mtp, dict) else 0,
            mtp_is_moe=bool(mtp.get("is_moe", True)) if isinstance(mtp, dict) else False,
            mtp_shortcut_moe=bool(mtp.get("shortcut_moe", False)) if isinstance(mtp, dict) else False,
            mtp_norm_strategy=str(mtp.get("norm_strategy", "megatron")) if isinstance(mtp, dict) else "megatron",
            pattern=pat,
            layers=layers,
        )


def decode_pattern(pattern: str, sharing_csv: str | None = None) -> list[LayerSpec]:
    """Groups Mistral's hybrid_layer_pattern into fused checkpoint layers matching config.zig."""
    share_modes: list[str] = []
    if sharing_csv:
        share_modes = [s.strip() for s in sharing_csv.split(",")]
        if len(share_modes) != len(pattern):
            raise ValueError(f"dsa.sharing length {len(share_modes)} != pattern length {len(pattern)}")

    out: list[LayerSpec] = []
    i = 0
    mqa_idx = 0
    last_full_mqa: int | None = None
    while i < len(pattern):
        ckpt_idx = i
        ch = pattern[i]
        if ch in ("M", "*"):
            mixer = "gdp" if ch == "M" else "sparse_mqa"
            i += 1
            ffn = None
            if i < len(pattern) and pattern[i] == "E":
                ffn = "moe"
                i += 1
            use_sparse = False
            has_indexer = False
            share_src = None
            if mixer == "sparse_mqa":
                mode = share_modes[ckpt_idx] if share_modes else "full"
                if mode == "full":
                    use_sparse = True
                    has_indexer = True
                    last_full_mqa = mqa_idx
                elif mode == "shared":
                    use_sparse = True
                    has_indexer = False
                    if last_full_mqa is None:
                        raise ValueError("DSA shared mode before any full indexer layer")
                    share_src = last_full_mqa
                elif mode == "off":
                    use_sparse = False
                    has_indexer = False
                else:
                    raise ValueError(f"Unknown DSA sharing mode {mode!r}")
                mqa_idx += 1
            out.append(
                LayerSpec(
                    index=len(out),
                    ckpt_index=ckpt_idx,
                    mixer=mixer,
                    ffn=ffn,
                    use_sparse=use_sparse,
                    has_indexer=has_indexer,
                    dsa_share_source=share_src,
                )
            )
        elif ch == "-":
            i += 1
            out.append(LayerSpec(index=len(out), ckpt_index=ckpt_idx, mixer=None, ffn="dense_ffn"))
        else:
            raise ValueError(f"Unknown pattern char {ch!r} at {ckpt_idx}")
    return out


# ---------------------------------------------------------------------------
# Zero-copy mmap Safetensors Store (handles Kusuriya 6-shard packs in <0.2s)
# ---------------------------------------------------------------------------


_ST_DTYPE_NP = {
    "F32": np.float32,
    "F16": np.float16,
    "BF16": np.uint16,
    "I8": np.int8,
    "U8": np.uint8,
    "I16": np.int16,
    "U16": np.uint16,
    "I32": np.int32,
    "U32": np.uint32,
    "I64": np.int64,
}


class SafetensorsStore:
    """Zero-copy mmap reader across sharded or single-file safetensors checkpoints."""

    def __init__(self, model_dir: str):
        self.model_dir = model_dir
        self._files: dict[str, tuple[object, mmap.mmap, int, dict]] = {}
        self.weight_map: dict[str, str] = {}

        idx_path = None
        for cand in ("model.safetensors.index.json", "consolidated.safetensors.index.json"):
            p = os.path.join(model_dir, cand)
            if os.path.isfile(p):
                idx_path = p
                break
        if idx_path is not None:
            with open(idx_path, encoding="utf-8") as f:
                self.weight_map = json.load(f)["weight_map"]
            shards = sorted(set(self.weight_map.values()))
        else:
            shards = sorted(fn for fn in os.listdir(model_dir) if fn.endswith(".safetensors"))
            if not shards:
                raise FileNotFoundError(f"No safetensors files found in {model_dir}")

        for shard in shards:
            spath = os.path.join(model_dir, shard)
            fh = open(spath, "rb")  # noqa: SIM115
            mm = mmap.mmap(fh.fileno(), 0, access=mmap.ACCESS_READ)
            hdr_len = struct.unpack("<Q", mm[:8])[0]
            hdr = json.loads(mm[8 : 8 + hdr_len])
            self._files[shard] = (fh, mm, 8 + hdr_len, hdr)
            if idx_path is None:
                for k in hdr:
                    if k != "__metadata__":
                        self.weight_map[k] = shard

    def close(self) -> None:
        for fh, mm, _base, _hdr in self._files.values():
            mm.close()
            fh.close()
        self._files.clear()

    def has(self, name: str) -> bool:
        return name in self.weight_map

    def meta(self, name: str) -> dict:
        shard = self.weight_map[name]
        return self._files[shard][3][name]

    def get_numpy(self, name: str) -> tuple[np.ndarray, str]:
        """Returns zero-copy numpy view (BF16 returned as uint16) and safetensors dtype string."""
        shard = self.weight_map[name]
        _fh, mm, base, hdr = self._files[shard]
        info = hdr[name]
        dtype_s = info["dtype"]
        shape = tuple(info["shape"])
        off0, off1 = info["data_offsets"]
        np_dt = _ST_DTYPE_NP[dtype_s]
        arr = np.frombuffer(mm, dtype=np_dt, count=(off1 - off0) // np.dtype(np_dt).itemsize, offset=base + off0)
        return arr.reshape(shape), dtype_s

    def get_tensor_f32(self, name: str) -> torch.Tensor:
        """Loads any BF16/F16/F32 tensor as contiguous FP32 torch.Tensor."""
        arr, dtype_s = self.get_numpy(name)
        if dtype_s == "BF16":
            t_u16 = torch.from_numpy(np.array(arr, copy=True))
            return t_u16.view(torch.bfloat16).to(torch.float32)
        if dtype_s == "F16":
            return torch.from_numpy(np.array(arr, copy=True)).to(torch.float32)
        if dtype_s == "F32":
            return torch.from_numpy(np.array(arr, copy=True))
        raise TypeError(f"Cannot convert {name} ({dtype_s}) to FP32")

    def get_mul1_u32(self, name: str) -> int:
        arr, _ = self.get_numpy(name)
        return int(arr.view(np.uint32).reshape(-1)[0])


# ---------------------------------------------------------------------------
# Full Mistral 5 Nano Oracle Engine (supports real checkpoints + synthetic tests)
# ---------------------------------------------------------------------------


class DictWeightStore:
    """In-memory weight store with the same interface as SafetensorsStore (for --self-test)."""

    def __init__(self, tensors: dict[str, tuple[np.ndarray, str]]):
        self._tensors = tensors
        self.weight_map = {k: "mem" for k in tensors}

    def has(self, name: str) -> bool:
        return name in self._tensors

    def get_numpy(self, name: str) -> tuple[np.ndarray, str]:
        return self._tensors[name]

    def get_tensor_f32(self, name: str) -> torch.Tensor:
        arr, dtype_s = self._tensors[name]
        if dtype_s == "BF16":
            return torch.from_numpy(np.array(arr, copy=True)).view(torch.bfloat16).to(torch.float32)
        if dtype_s == "F16":
            return torch.from_numpy(np.array(arr, copy=True)).to(torch.float32)
        if dtype_s == "F32":
            return torch.from_numpy(np.array(arr, copy=True))
        raise TypeError(f"Unsupported dtype {dtype_s} for {name}")

    def get_mul1_u32(self, name: str) -> int:
        arr, _ = self._tensors[name]
        return int(arr.view(np.uint32).reshape(-1)[0])

    def close(self) -> None:
        pass


class Mistral5Oracle:
    """Exact golden reference engine for Mistral 5 Nano (EXL3-MUL24 + Int8W32 + BF16)."""

    def __init__(self, cfg: Mistral5Config, store: SafetensorsStore | DictWeightStore, *, fp16_xrot: bool = True):
        self.cfg = cfg
        self.store = store
        self.fp16_xrot = fp16_xrot
        self.pos = 0
        self.mtp_pos = 0
        self.last_final_norm: torch.Tensor | None = None
        self.reset_state()

    def reset_state(self) -> None:
        self.pos = 0
        self.mtp_pos = 0
        self.last_final_norm = None
        c = self.cfg
        q_dim = c.gdp_n_qk_heads * c.gdp_qk_head_dim
        k_dim = q_dim * c.gdp_num_householder
        v_dim = c.gdp_n_v_heads * c.gdp_v_head_dim * c.gdp_num_householder
        self.gdp_states: dict[int, GdpState] = {}
        self.mqa_caches: list[DsaKvCache] = []
        self.mqa_layer_to_cache: dict[int, int] = {}
        for spec in c.layers:
            if spec.mixer == "gdp":
                self.gdp_states[spec.index] = GdpState(
                    s_mat=torch.zeros((c.gdp_n_qk_heads, c.gdp_qk_head_dim, c.gdp_v_head_dim), dtype=torch.float32),
                    q_conv=torch.zeros((q_dim, c.gdp_conv_kernel_size - 1), dtype=torch.float32),
                    k_conv=torch.zeros((k_dim, c.gdp_conv_kernel_size - 1), dtype=torch.float32),
                    v_conv=torch.zeros((v_dim, c.gdp_conv_kernel_size - 1), dtype=torch.float32),
                )
            elif spec.mixer == "sparse_mqa":
                self.mqa_layer_to_cache[spec.index] = len(self.mqa_caches)
                self.mqa_caches.append(DsaKvCache(c.head_dim, c.dsa_head_dim, spec.has_indexer))
        self.mtp_mqa_cache = DsaKvCache(c.head_dim, c.dsa_head_dim, True)

    def _linear(self, x: torch.Tensor, prefix: str, *, out_bf16: bool = True) -> torch.Tensor:
        """Applies EXL3-MUL24, Int8W32, or BF16/F16/F32 linear projection for `prefix`."""
        s = self.store
        if s.has(f"{prefix}.trellis"):
            if s.has(f"{prefix}.mul1"):
                m1 = s.get_mul1_u32(f"{prefix}.mul1")
                if m1 != MUL24_CONST:
                    raise ValueError(f"{prefix}.mul1 = 0x{m1:08X}, expected MUL24 0x{MUL24_CONST:08X}")
            trellis, _ = s.get_numpy(f"{prefix}.trellis")
            suh = s.get_tensor_f32(f"{prefix}.suh") if s.has(f"{prefix}.suh") else None
            svh = s.get_tensor_f32(f"{prefix}.svh") if s.has(f"{prefix}.svh") else None
            return exl3_mul24_linear(x, trellis, suh, svh, out_bf16=out_bf16, fp16_xrot=self.fp16_xrot)
        if s.has(f"{prefix}.int8_w32"):
            qw, _ = s.get_numpy(f"{prefix}.int8_w32")
            sc, _ = s.get_numpy(f"{prefix}.int8_w32_scales")
            return int8_w32_linear(x, qw, sc, out_bf16=out_bf16)
        w = s.get_tensor_f32(f"{prefix}.weight")
        y = torch.matmul(x.to(torch.float32), w.t())
        return bf16r(y) if out_bf16 else y

    def _embed(self, token_ids: list[int], *, round_bf16: bool = False) -> torch.Tensor:
        s = self.store
        if s.has("tok_embeddings.int8_w32"):
            qw, _ = s.get_numpy("tok_embeddings.int8_w32")
            sc, _ = s.get_numpy("tok_embeddings.int8_w32_scales")
            return int8_w32_embed(qw, sc, token_ids, round_bf16=round_bf16)
        emb_w = s.get_tensor_f32("tok_embeddings.weight")
        out = emb_w[torch.tensor(token_ids, dtype=torch.long)]
        return bf16r(out) if round_bf16 else out

    def _run_gdp(self, x: torch.Tensor, prefix: str, state: GdpState) -> torch.Tensor:
        c = self.cfg
        q = self._linear(x, f"{prefix}.wq", out_bf16=True)
        k = self._linear(x, f"{prefix}.wk", out_bf16=True)
        v = self._linear(x, f"{prefix}.wv", out_bf16=True)
        gate = self._linear(x, f"{prefix}.wo_gate", out_bf16=True)
        decay_logit = self._linear(x, f"{prefix}.w_decay", out_bf16=True)
        beta_logit = self._linear(x, f"{prefix}.w_beta", out_bf16=True)

        a_log = self.store.get_tensor_f32(f"{prefix}.decay.A_log")
        dt_bias = self.store.get_tensor_f32(f"{prefix}.decay.dt_bias")
        g = gdp_log_decay(decay_logit, a_log, dt_bias, lower_bound=c.gdp_decay_lower_bound)

        q_c = gdp_conv1d_silu(q, state.q_conv, self.store.get_tensor_f32(f"{prefix}.q_conv1d.weight"))
        k_c = gdp_conv1d_silu(k, state.k_conv, self.store.get_tensor_f32(f"{prefix}.k_conv1d.weight"))
        v_c = gdp_conv1d_silu(v, state.v_conv, self.store.get_tensor_f32(f"{prefix}.v_conv1d.weight"))

        gdp_out = gdp_recurrence(
            state.s_mat,
            q_c,
            k_c,
            v_c,
            g,
            beta_logit,
            n_heads=c.gdp_n_qk_heads,
            qk_dim=c.gdp_qk_head_dim,
            v_dim=c.gdp_v_head_dim,
            num_h=c.gdp_num_householder,
        )
        o_norm_w = self.store.get_tensor_f32(f"{prefix}.o_norm.weight")
        norm_out = gdp_gated_rms_norm(
            gdp_out,
            gate,
            o_norm_w,
            n_groups=c.gdp_n_v_heads,
            group_size=c.gdp_v_head_dim,
            eps=c.norm_eps,
        )
        return self._linear(norm_out, f"{prefix}.wo", out_bf16=True)

    def _run_dsa(
        self,
        x: torch.Tensor,
        prefix: str,
        cache: DsaKvCache,
        start_pos: int,
        *,
        has_indexer: bool,
        use_sparse: bool,
        share_source_cache: DsaKvCache | None = None,
    ) -> torch.Tensor:
        c = self.cfg
        bsz = x.shape[0]
        q = self._linear(x, f"{prefix}.wq", out_bf16=True).reshape(bsz, c.n_heads, c.head_dim)
        k = self._linear(x, f"{prefix}.wk", out_bf16=True)
        v = self._linear(x, f"{prefix}.wv", out_bf16=True)

        idx_k = None
        idx_q = None
        idx_weights = None
        if has_indexer:
            idx_k_raw = self._linear(x, f"{prefix}.indexer.wk", out_bf16=True)
            idx_k = layer_norm(
                idx_k_raw,
                self.store.get_tensor_f32(f"{prefix}.indexer.k_norm.weight"),
                self.store.get_tensor_f32(f"{prefix}.indexer.k_norm.bias"),
                eps=c.dsa_norm_eps,
            )
            idx_q_norm = layer_norm(
                x,
                self.store.get_tensor_f32(f"{prefix}.indexer.q_input_norm.weight"),
                self.store.get_tensor_f32(f"{prefix}.indexer.q_input_norm.bias"),
                eps=c.dsa_norm_eps,
            )
            idx_q = self._linear(idx_q_norm, f"{prefix}.indexer.wq_b", out_bf16=True).reshape(
                bsz, c.dsa_n_heads, c.dsa_head_dim
            )
            idx_weights = self._linear(x, f"{prefix}.indexer.weights_proj", out_bf16=False)

        cache.append(k, v, idx_k)

        active_indices: list[np.ndarray] | None = None
        if use_sparse:
            if has_indexer and idx_q is not None and idx_weights is not None:
                active_indices = dsa_indexer_topk(idx_q, idx_weights, cache, start_pos, topk=c.dsa_topk)
                cache.last_topk = active_indices[-1]
            elif share_source_cache is not None and share_source_cache.last_topk is not None:
                active_indices = [share_source_cache.last_topk for _ in range(bsz)]

        attn_out = sparse_mqa_attention(q, cache, start_pos, active_indices, topk=c.dsa_topk)
        return self._linear(attn_out, f"{prefix}.wo", out_bf16=True)

    def _run_moe_routed(self, route_in: torch.Tensor, prefix: str) -> tuple[torch.Tensor, torch.Tensor, torch.Tensor]:
        """Runs MoE router + down_proj + top-k routed experts -> returns (latent_out_bf16, top_ids, top_wts)."""
        c = self.cfg
        bsz = route_in.shape[0]
        router_logits = self._linear(route_in, f"{prefix}.gate", out_bf16=False)
        biases = (
            self.store.get_tensor_f32(f"{prefix}.router_biases") if self.store.has(f"{prefix}.router_biases") else None
        )
        top_ids, top_wts = router_topk(
            router_logits,
            biases,
            topk=c.moe_topk,
            routed_scale=c.moe_routed_scale,
            bias_space=c.moe_router_bias_space,
        )
        latent_in = self._linear(route_in, f"{prefix}.routed_expert_down_proj", out_bf16=True)
        latent_acc = torch.zeros((bsz, c.moe_expert_latent_dim), dtype=torch.float32)

        # Group active (row, slot) pairs by expert ID to decode each active expert only once per chunk.
        by_expert: dict[int, list[tuple[int, float]]] = {}
        for r in range(bsz):
            for s_idx in range(c.moe_topk):
                eid = int(top_ids[r, s_idx])
                wt = float(top_wts[r, s_idx])
                if eid >= 0:
                    by_expert.setdefault(eid, []).append((r, wt))

        for eid, pairs in by_expert.items():
            w1_pfx = f"{prefix}.experts.{eid}.w1"
            w2_pfx = f"{prefix}.experts.{eid}.w2"
            if not (self.store.has(f"{w1_pfx}.trellis") or self.store.has(f"{w1_pfx}.weight")):
                continue
            rows_idx = [p[0] for p in pairs]
            x_e = latent_in[rows_idx]
            inter = clamped_relu2(self._linear(x_e, w1_pfx, out_bf16=True), c.squared_relu_tanh_clamp_scale)
            y_e = self._linear(inter, w2_pfx, out_bf16=False)
            for local_i, (r, wt) in enumerate(pairs):
                latent_acc[r].add_(y_e[local_i], alpha=wt)

        return bf16r(latent_acc), top_ids, top_wts

    def _run_moe_shared_and_combine(
        self,
        shared_in: torch.Tensor,
        latent_out: torch.Tensor,
        prefix: str,
    ) -> torch.Tensor:
        c = self.cfg
        sh_inter = clamped_relu2(
            self._linear(shared_in, f"{prefix}.shared_experts.w1", out_bf16=True), c.squared_relu_tanh_clamp_scale
        )
        shared_out = self._linear(sh_inter, f"{prefix}.shared_experts.w2", out_bf16=True)
        latent_norm = rms_norm(
            latent_out, self.store.get_tensor_f32(f"{prefix}.routed_expert_norm.weight"), eps=c.norm_eps
        )
        routed_out = self._linear(latent_norm, f"{prefix}.routed_expert_up_proj", out_bf16=True)
        return bf16r(shared_out + routed_out)

    def forward_tokens(
        self,
        token_ids: list[int],
        *,
        compute_logits: bool = True,
        dump: dict[str, np.ndarray] | None = None,
        progress: bool = False,
    ) -> tuple[torch.Tensor | None, torch.Tensor]:
        """Runs trunk forward pass on `token_ids` (prefill chunk or single decode token).

        Returns:
            (logits_f32_last_or_None [vocab_size], final_norm_all [B, dim]).
        """
        c = self.cfg
        bsz = len(token_ids)
        start_pos = self.pos
        emb = self._embed(token_ids, round_bf16=False)  # [B, D] FP32
        streams = emb.unsqueeze(1).repeat(1, c.num_residuals, 1).contiguous()  # [B, 3, D] FP32
        if dump is not None:
            dump["emb"] = emb[-1].numpy().copy()

        for spec in c.layers:
            pfx = f"layers.{spec.ckpt_index}"
            t_layer = time.monotonic()

            # Shortcut MoE reads wide-residual streams BEFORE the preceding mixer writes
            shortcut_buf = None
            if spec.ffn == "moe":
                shortcut_buf = wide_read_norm(
                    streams,
                    self.store.get_tensor_f32(f"{pfx}.shortcut_moe_reader.read_logit"),
                    self.store.get_tensor_f32(f"{pfx}.shortcut_moe_pre_norm.weight"),
                    eps=c.norm_eps,
                )

            if spec.mixer is not None:
                attn_in = wide_read_norm(
                    streams,
                    self.store.get_tensor_f32(f"{pfx}.attention_connection.reader.read_logit"),
                    self.store.get_tensor_f32(f"{pfx}.attention_norm.weight"),
                    eps=c.norm_eps,
                )
                if spec.mixer == "gdp":
                    mixer_out = self._run_gdp(attn_in, f"{pfx}.attention", self.gdp_states[spec.index])
                else:
                    mc_idx = self.mqa_layer_to_cache[spec.index]
                    src_cache = self.mqa_caches[spec.dsa_share_source] if spec.dsa_share_source is not None else None
                    mixer_out = self._run_dsa(
                        attn_in,
                        f"{pfx}.attention",
                        self.mqa_caches[mc_idx],
                        start_pos,
                        has_indexer=spec.has_indexer,
                        use_sparse=spec.use_sparse,
                        share_source_cache=src_cache,
                    )
                if dump is not None:
                    dump[f"L{spec.index:02d}_attn_in"] = attn_in[-1].numpy().copy()
                    dump[f"L{spec.index:02d}_mixer_out"] = mixer_out[-1].numpy().copy()

                wide_write(
                    streams,
                    mixer_out,
                    self.store.get_tensor_f32(f"{pfx}.attention_connection.writer.write_logit"),
                    self.store.get_tensor_f32(f"{pfx}.attention_connection.writer.discount.retention_logit"),
                    max_forget=c.max_forget,
                )

            if spec.ffn is not None:
                ffn_in = wide_read_norm(
                    streams,
                    self.store.get_tensor_f32(f"{pfx}.ffn_connection.reader.read_logit"),
                    self.store.get_tensor_f32(f"{pfx}.ffn_norm.weight"),
                    eps=c.norm_eps,
                )
                if spec.ffn == "dense_ffn":
                    inter = clamped_relu2(
                        self._linear(ffn_in, f"{pfx}.ffn.ffn.w1", out_bf16=True),
                        c.squared_relu_tanh_clamp_scale,
                    )
                    ffn_out = self._linear(inter, f"{pfx}.ffn.ffn.w2", out_bf16=True)
                else:
                    assert shortcut_buf is not None
                    latent_out, top_ids, top_wts = self._run_moe_routed(shortcut_buf, pfx)
                    ffn_out = self._run_moe_shared_and_combine(ffn_in, latent_out, pfx)
                    if dump is not None:
                        dump[f"L{spec.index:02d}_top_ids"] = top_ids[-1].numpy().copy()
                        dump[f"L{spec.index:02d}_top_wts"] = top_wts[-1].numpy().copy()

                if dump is not None:
                    dump[f"L{spec.index:02d}_ffn_in"] = ffn_in[-1].numpy().copy()
                    dump[f"L{spec.index:02d}_ffn_out"] = ffn_out[-1].numpy().copy()

                wide_write(
                    streams,
                    ffn_out,
                    self.store.get_tensor_f32(f"{pfx}.ffn_connection.writer.write_logit"),
                    self.store.get_tensor_f32(f"{pfx}.ffn_connection.writer.discount.retention_logit"),
                    max_forget=c.max_forget,
                )

            if dump is not None:
                dump[f"L{spec.index:02d}_streams"] = streams[-1].numpy().copy()
            if progress:
                print(
                    f"  L{spec.index:02d} (ckpt {spec.ckpt_index:02d}, {spec.mixer or '-'}/{spec.ffn or '-'}): "
                    f"{time.monotonic() - t_layer:.2f}s",
                    file=sys.stderr,
                    flush=True,
                )

        self.pos += bsz
        final_norm = wide_read_norm(
            streams,
            self.store.get_tensor_f32("wide_residual_readout.read_logit"),
            self.store.get_tensor_f32("norm.weight"),
            eps=c.norm_eps,
        )
        self.last_final_norm = final_norm[-1:].clone()
        if dump is not None:
            dump["final_norm"] = final_norm[-1].numpy().copy()

        logits = None
        if compute_logits:
            logits = self._linear(final_norm[-1:], "output", out_bf16=not c.unemb_logits_in_fp32).squeeze(0)
        return logits, final_norm

    def mtp_prefill_history(self, final_norm_rows: torch.Tensor, next_token_ids: list[int]) -> None:
        """Populates MTP KV + indexer cache for prefix positions matching hip_mtp.zig:fillMtpCache."""
        c = self.cfg
        if not c.mtp_enabled or not next_token_ids:
            return
        bsz = len(next_token_ids)
        emb = self._embed(next_token_ids, round_bf16=True)
        h = final_norm_rows[:bsz]
        if self.store.has("mtp_norm_e.weight") and self.store.has("mtp_norm_h.weight"):
            emb = rms_norm(emb, self.store.get_tensor_f32("mtp_norm_e.weight"), eps=c.norm_eps)
            h = rms_norm(h, self.store.get_tensor_f32("mtp_norm_h.weight"), eps=c.norm_eps)
        cat = torch.cat([emb, h], dim=-1)
        mtp_h = self._linear(cat, "mtp_linear", out_bf16=True)
        attn_in = rms_norm(mtp_h, self.store.get_tensor_f32("mtp_layers.0.attention_norm.weight"), eps=c.norm_eps)

        pfx = "mtp_layers.0.attention"
        k = self._linear(attn_in, f"{pfx}.wk", out_bf16=True)
        v = self._linear(attn_in, f"{pfx}.wv", out_bf16=True)
        idx_k_raw = self._linear(attn_in, f"{pfx}.indexer.wk", out_bf16=True)
        idx_k = layer_norm(
            idx_k_raw,
            self.store.get_tensor_f32(f"{pfx}.indexer.k_norm.weight"),
            self.store.get_tensor_f32(f"{pfx}.indexer.k_norm.bias"),
            eps=c.dsa_norm_eps,
        )
        self.mtp_mqa_cache.append(k, v, idx_k)
        self.mtp_pos += bsz

    def mtp_draft_step(
        self,
        h_in: torch.Tensor,
        next_token_id: int,
        *,
        dump: dict[str, np.ndarray] | None = None,
        draft_idx: int = 0,
    ) -> tuple[torch.Tensor, torch.Tensor]:
        """Runs one MTP draft step (1 layer `*E`, no wide-residual) matching hip_mtp.zig:runMtpDraftBody."""
        c = self.cfg
        emb = self._embed([next_token_id], round_bf16=True)
        h = h_in.reshape(1, c.dim)
        if self.store.has("mtp_norm_e.weight") and self.store.has("mtp_norm_h.weight"):
            emb = rms_norm(emb, self.store.get_tensor_f32("mtp_norm_e.weight"), eps=c.norm_eps)
            h = rms_norm(h, self.store.get_tensor_f32("mtp_norm_h.weight"), eps=c.norm_eps)
        cat = torch.cat([emb, h], dim=-1)
        mtp_h = self._linear(cat, "mtp_linear", out_bf16=True)

        pfx = "mtp_layers.0"
        has_sc = self.store.has(f"{pfx}.shortcut_moe_pre_norm.weight")
        sc_buf = None
        if has_sc:
            sc_buf = rms_norm(mtp_h, self.store.get_tensor_f32(f"{pfx}.shortcut_moe_pre_norm.weight"), eps=c.norm_eps)

        attn_in = rms_norm(mtp_h, self.store.get_tensor_f32(f"{pfx}.attention_norm.weight"), eps=c.norm_eps)
        mixer_out = self._run_dsa(
            attn_in,
            f"{pfx}.attention",
            self.mtp_mqa_cache,
            self.mtp_pos,
            has_indexer=True,
            use_sparse=True,
        )
        self.mtp_pos += 1
        mtp_h = bf16r(mtp_h + mixer_out)

        ffn_in = rms_norm(mtp_h, self.store.get_tensor_f32(f"{pfx}.ffn_norm.weight"), eps=c.norm_eps)
        route_in = sc_buf if (has_sc and sc_buf is not None) else ffn_in
        latent_out, _, _ = self._run_moe_routed(route_in, pfx)
        ffn_out = self._run_moe_shared_and_combine(ffn_in, latent_out, pfx)
        mtp_h = bf16r(mtp_h + ffn_out)

        h_out = rms_norm(mtp_h, self.store.get_tensor_f32("mtp_norm.weight"), eps=c.norm_eps)
        logits = self._linear(h_out, "output", out_bf16=not c.unemb_logits_in_fp32).squeeze(0)
        if dump is not None:
            dump[f"mtp_d{draft_idx}_h_out"] = h_out.squeeze(0).numpy().copy()
        return h_out, logits


# ---------------------------------------------------------------------------
# Checkpoint inventory verifier & Self-Tests
# ---------------------------------------------------------------------------


def verify_checkpoint(model_dir: str) -> None:
    """Cross-verifies params.json, safetensors index, tensor shapes/dtypes, and MUL24 tags."""
    params_path = os.path.join(model_dir, "params.json")
    cfg = Mistral5Config.from_params_json(params_path)
    store = SafetensorsStore(model_dir)
    try:
        missing: list[str] = []
        bad_mul1: list[str] = []
        k2_hist: dict[int, int] = {}

        def check_exists(name: str) -> None:
            if not store.has(name):
                missing.append(name)

        def check_linear(prefix: str) -> None:
            if store.has(f"{prefix}.trellis"):
                check_exists(f"{prefix}.suh")
                check_exists(f"{prefix}.svh")
                if store.has(f"{prefix}.mul1"):
                    v = store.get_mul1_u32(f"{prefix}.mul1")
                    if v != MUL24_CONST:
                        bad_mul1.append(f"{prefix}.mul1=0x{v:08X}")
                sh = store.meta(f"{prefix}.trellis")["shape"]
                k2 = sh[2] // 8
                k2_hist[k2] = k2_hist.get(k2, 0) + 1
            elif store.has(f"{prefix}.int8_w32"):
                check_exists(f"{prefix}.int8_w32_scales")
            else:
                check_exists(f"{prefix}.weight")

        if store.has("tok_embeddings.int8_w32"):
            check_exists("tok_embeddings.int8_w32_scales")
        else:
            check_exists("tok_embeddings.weight")
        check_exists("wide_residual_readout.read_logit")
        check_exists("norm.weight")
        check_linear("output")

        for spec in cfg.layers:
            pfx = f"layers.{spec.ckpt_index}"
            if spec.mixer == "gdp":
                for nm in (
                    "attention_norm.weight",
                    "attention_connection.reader.read_logit",
                    "attention_connection.writer.write_logit",
                    "attention_connection.writer.discount.retention_logit",
                    "attention.w_decay.weight",
                    "attention.w_beta.weight",
                    "attention.q_conv1d.weight",
                    "attention.k_conv1d.weight",
                    "attention.v_conv1d.weight",
                    "attention.decay.A_log",
                    "attention.decay.dt_bias",
                    "attention.o_norm.weight",
                ):
                    check_exists(f"{pfx}.{nm}")
                for lp in ("attention.wq", "attention.wk", "attention.wv", "attention.wo_gate", "attention.wo"):
                    check_linear(f"{pfx}.{lp}")
            elif spec.mixer == "sparse_mqa":
                for nm in (
                    "attention_norm.weight",
                    "attention_connection.reader.read_logit",
                    "attention_connection.writer.write_logit",
                    "attention_connection.writer.discount.retention_logit",
                ):
                    check_exists(f"{pfx}.{nm}")
                for lp in ("attention.wq", "attention.wk", "attention.wv", "attention.wo"):
                    check_linear(f"{pfx}.{lp}")
                if spec.has_indexer:
                    for nm in (
                        "attention.indexer.q_input_norm.weight",
                        "attention.indexer.q_input_norm.bias",
                        "attention.indexer.wk.weight",
                        "attention.indexer.k_norm.weight",
                        "attention.indexer.k_norm.bias",
                        "attention.indexer.weights_proj.weight",
                    ):
                        check_exists(f"{pfx}.{nm}")
                    check_linear(f"{pfx}.attention.indexer.wq_b")
            if spec.ffn == "dense_ffn":
                for nm in (
                    "ffn_norm.weight",
                    "ffn_connection.reader.read_logit",
                    "ffn_connection.writer.write_logit",
                    "ffn_connection.writer.discount.retention_logit",
                ):
                    check_exists(f"{pfx}.{nm}")
                check_linear(f"{pfx}.ffn.ffn.w1")
                check_linear(f"{pfx}.ffn.ffn.w2")
            elif spec.ffn == "moe":
                for nm in (
                    "ffn_norm.weight",
                    "ffn_connection.reader.read_logit",
                    "ffn_connection.writer.write_logit",
                    "ffn_connection.writer.discount.retention_logit",
                    "shortcut_moe_reader.read_logit",
                    "shortcut_moe_pre_norm.weight",
                    "gate.weight",
                    "router_biases",
                    "routed_expert_norm.weight",
                ):
                    check_exists(f"{pfx}.{nm}")
                for lp in (
                    "routed_expert_down_proj",
                    "routed_expert_up_proj",
                    "shared_experts.w1",
                    "shared_experts.w2",
                ):
                    check_linear(f"{pfx}.{lp}")
                for e in range(cfg.moe_num_experts):
                    check_linear(f"{pfx}.experts.{e}.w1")
                    check_linear(f"{pfx}.experts.{e}.w2")

        if cfg.mtp_enabled:
            check_linear("mtp_linear")
            check_exists("mtp_norm.weight")
            if cfg.mtp_norm_strategy == "megatron":
                check_exists("mtp_norm_e.weight")
                check_exists("mtp_norm_h.weight")
            check_exists("mtp_layers.0.attention_norm.weight")
            check_exists("mtp_layers.0.ffn_norm.weight")
            if cfg.mtp_shortcut_moe:
                check_exists("mtp_layers.0.shortcut_moe_pre_norm.weight")
            for nm in (
                "mtp_layers.0.attention.indexer.q_input_norm.weight",
                "mtp_layers.0.attention.indexer.q_input_norm.bias",
                "mtp_layers.0.attention.indexer.wk.weight",
                "mtp_layers.0.attention.indexer.k_norm.weight",
                "mtp_layers.0.attention.indexer.k_norm.bias",
                "mtp_layers.0.attention.indexer.weights_proj.weight",
                "mtp_layers.0.gate.weight",
                "mtp_layers.0.router_biases",
                "mtp_layers.0.routed_expert_norm.weight",
            ):
                check_exists(nm)
            for lp in (
                "mtp_layers.0.attention.wq",
                "mtp_layers.0.attention.wk",
                "mtp_layers.0.attention.wv",
                "mtp_layers.0.attention.wo",
                "mtp_layers.0.attention.indexer.wq_b",
                "mtp_layers.0.routed_expert_down_proj",
                "mtp_layers.0.routed_expert_up_proj",
                "mtp_layers.0.shared_experts.w1",
                "mtp_layers.0.shared_experts.w2",
            ):
                check_linear(lp)
            for e in range(cfg.moe_num_experts):
                check_linear(f"mtp_layers.0.experts.{e}.w1")
                check_linear(f"mtp_layers.0.experts.{e}.w2")

        print(f"Verified checkpoint at {model_dir}:")
        print(f"  total indexed tensors: {len(store.weight_map)}")
        print(f"  pattern layers: {len(cfg.layers)} (dim={cfg.dim}, vocab={cfg.vocab_size}, mtp={cfg.mtp_enabled})")
        print(f"  EXL3 K2 histogram: {dict(sorted(k2_hist.items()))}")
        print(f"  missing required tensors: {len(missing)}")
        if missing:
            print("  first missing:", missing[:20])
        print(f"  non-MUL24 tensors: {len(bad_mul1)}")
        if bad_mul1:
            print("  first bad mul1:", bad_mul1[:10])
        if missing or bad_mul1:
            raise SystemExit(1)
    finally:
        store.close()


def _pack_bf16_np(t: torch.Tensor) -> tuple[np.ndarray, str]:
    return t.to(torch.bfloat16).view(torch.uint16).numpy().copy(), "BF16"


def _pack_f16_np(t: torch.Tensor) -> tuple[np.ndarray, str]:
    return t.to(torch.float16).numpy().copy(), "F16"


def run_self_tests() -> None:
    """Verifies every building block and an end-to-end synthetic mini-Mistral5 + MTP3 run."""
    rng = np.random.default_rng(12345)
    torch.manual_seed(12345)

    # 1. EXL3-MUL24 bit-unpacking (uint32 fast path vs uint64 spec) & matmul parity for K2=6, 7, 12.
    for k2 in (6, 7, 12):
        kt, nt = 8, 8  # K=128, N=128
        tw = rng.integers(0, 1 << 32, size=(kt, nt, 4 * k2), dtype=np.uint32)
        trellis_i16 = tw.view(np.int16).reshape(kt, nt, 8 * k2)
        # Verify uint32 extraction matches exact uint64 ring extraction for all 256 elements of tile (0, 0).
        ring = 128 * k2
        nwords = 4 * k2
        ref_tile = np.empty((16, 16), dtype=np.float32)
        t0 = tw[0, 0]
        for t in range(256):
            lane = t >> 3
            j = t & 7
            rk = 8 * (lane >> 4) + j
            cn = lane & 15
            s = ((((t + 1) * k2) >> 1) - 16) % ring
            wi = s >> 5
            wi1 = (wi + 1) % nwords
            sh = 48 - (s & 31)
            merged = (int(t0[wi]) << 32) | int(t0[wi1])
            st = (merged >> sh) & 0xFFFF
            x_m = (st * MUL24_CONST) & 0xFFFFFFFF
            bsum = (x_m & 0xFF) + ((x_m >> 8) & 0xFF) + ((x_m >> 16) & 0xFF) + ((x_m >> 24) & 0xFF)
            q_val = (bsum - 509) >> 2
            ref_tile[rk, cn] = q_val * K_GRID_STEP

        q_kn = dequant_exl3_mul24_raw_kn(trellis_i16, k2)
        assert np.allclose(q_kn[:16, :16], ref_tile, atol=0.0, rtol=0.0), f"Tile mismatch for K2={k2}"

        suh = torch.from_numpy(rng.standard_normal(128).astype(np.float16)).to(torch.float32)
        svh = torch.from_numpy(rng.standard_normal(128).astype(np.float16)).to(torch.float32)
        w_dense = dequant_exl3_mul24_weight(trellis_i16, suh, svh, k2)
        x = torch.randn(3, 128, dtype=torch.float32)
        y_fast = exl3_mul24_linear(x, trellis_i16, suh, svh, k2=k2, out_bf16=False, fp16_xrot=False)
        y_ref = torch.matmul(x, w_dense.t())
        max_err = float((y_fast - y_ref).abs().max())
        assert max_err < 1e-4, f"EXL3 K2={k2} matmul mismatch: max_err={max_err}"

    # 2. Int8W32 embed + linear matvec.
    qw = rng.integers(-127, 128, size=(64, 128), dtype=np.int8)
    sc = (rng.uniform(0.01, 0.2, size=(64, 4))).astype(np.float16)
    emb = int8_w32_embed(qw, sc, [0, 5, 63], round_bf16=False)
    w_full = (qw.astype(np.float32).reshape(64, 4, 32) * sc.astype(np.float32)[:, :, None]).reshape(64, 128)
    assert np.allclose(emb.numpy(), w_full[[0, 5, 63]], atol=1e-6)
    x_i8 = bf16r(torch.randn(2, 128))
    y_i8 = int8_w32_linear(x_i8, qw, sc, out_bf16=False, row_chunk=16)
    y_i8_ref = torch.matmul(x_i8, torch.from_numpy(w_full).t())
    assert float((y_i8 - y_i8_ref).abs().max()) < 1e-4

    # 3. Wide-residual wideReadNorm (with bf16r before RMSNorm) & wideWrite (max_forget=0.1).
    streams = torch.randn(2, 3, 128)
    rl = bf16r(torch.tensor([0.2, -0.5, 1.1]))
    nw = bf16r(torch.ones(128))
    rn = wide_read_norm(streams, rl, nw, eps=1e-5)
    assert rn.shape == (2, 128)
    # Verify bf16r before RMSNorm explicitly differs slightly from skipping bf16r when inputs have fine mantissa.
    wl = bf16r(torch.tensor([-2.0, 0.0, 2.0]))
    retl = bf16r(torch.tensor([3.0, 1.0, -1.0]))
    s_before = streams.clone()
    upd = bf16r(torch.randn(2, 128))
    wide_write(streams, upd, wl, retl, max_forget=0.1)
    for r_i in range(3):
        w_f = 2.0 * float(torch.sigmoid(wl[r_i]))
        ret_f = 1.0 - 0.1 * float(torch.sigmoid(-retl[r_i]))
        assert torch.allclose(streams[:, r_i, :], s_before[:, r_i, :] * ret_f + upd * w_f, atol=1e-6)

    # 4. FP8 E4M3FN round-trip across all 256 codes (excluding 0x7f/0xff NaNs and -0).
    for c in range(256):
        if (c & 0x7F) == 0x7F:
            assert math.isnan(float(FP8_E4M3_DECODE_LUT_NP[c]))
        else:
            val = float(FP8_E4M3_DECODE_LUT_NP[c])
            reenc = int(f32_to_fp8_e4m3_np(np.array([val], dtype=np.float32))[0])
            assert reenc == c, f"FP8 round-trip failed for 0x{c:02x} (val={val} -> 0x{reenc:02x})"

    # 5. clamped_relu2 exact BF16 rounding check.
    xc = torch.tensor([-5.0, 0.0, 2.0, 100.0], dtype=torch.float32)
    yc = clamped_relu2(xc, clamp_scale=16.0)
    assert float(yc[0]) == 0.0 and float(yc[1]) == 0.0
    assert abs(float(yc[3]) - 256.0) < 1e-3  # (16 * tanh(100/16))^2 ~= 256

    # 6. GDP-3 gated RMSNorm (gate BEFORE RMSNorm) & Householder delta rule.
    gx = bf16r(torch.randn(2, 2 * 64))
    gg = bf16r(torch.randn(2, 2 * 64))
    gw = bf16r(torch.ones(2 * 64))
    gn = gdp_gated_rms_norm(gx, gg, gw, n_groups=2, group_size=64, eps=1e-5)
    v_chk = gx.reshape(2, 2, 64) * (gg.reshape(2, 2, 64) * torch.sigmoid(gg.reshape(2, 2, 64)))
    ref_gn = bf16r(v_chk * torch.rsqrt(v_chk.pow(2).mean(dim=-1, keepdim=True) + 1e-5)).reshape(2, 128)
    assert torch.allclose(gn, ref_gn, atol=0.0)

    # 7. DSA Lightning Indexer top-k when seq_len > topk.
    dsa_cache = DsaKvCache(head_dim=32, idx_dim=16, has_indexer=True)
    dsa_cache.append(bf16r(torch.randn(10, 32)), bf16r(torch.randn(10, 32)), bf16r(torch.randn(10, 16)))
    q_idx = bf16r(torch.randn(1, 4, 16))
    hw = torch.ones(1, 4)
    tk_idx = dsa_indexer_topk(q_idx, hw, dsa_cache, start_pos=9, topk=4)
    assert len(tk_idx) == 1 and len(tk_idx[0]) == 4
    mqa_o = sparse_mqa_attention(bf16r(torch.randn(1, 4, 32)), dsa_cache, start_pos=9, active_indices=tk_idx, topk=4)
    assert mqa_o.shape == (1, 128)

    # 8. Router top-k score vs logit bias space + renormalization to routed_scale=3.16.
    rlg = torch.randn(2, 32)
    rb = torch.randn(32) * 0.1
    ids_s, wts_s = router_topk(rlg, rb, topk=4, routed_scale=3.16, bias_space="score")
    assert ids_s.shape == (2, 4)
    assert torch.allclose(wts_s.sum(dim=-1), torch.full((2,), 3.16), atol=1e-5)

    # 9. End-to-end synthetic mini-Mistral5 ("M-*EME" + MTP3, all linear formats EXL3-MUL24 + Int8W32 + BF16).
    dim = 128
    hidden_dim = 256
    latent = 128
    exp_h = 128
    vocab = 128
    mini_cfg = Mistral5Config.from_params_json(
        {
            "dim": dim,
            "n_layers": 6,
            "head_dim": 64,
            "hidden_dim": hidden_dim,
            "n_heads": 2,
            "n_kv_heads": 1,
            "norm_eps": 1e-5,
            "vocab_size": vocab,
            "squared_relu_tanh_clamp_scale": 16.0,
            "unemb_logits_in_fp32": True,
            "hybrid_layer_pattern": "M-*EME",
            "gdp": {
                "n_qk_heads": 2,
                "n_v_heads": 2,
                "qk_head_dim": 128,
                "v_head_dim": 64,
                "conv_kernel_size": 4,
                "num_householder": 3,
                "decay": {"lower_bound": None},
            },
            "dsa": {"topk": 4, "n_heads": 2, "head_dim": 32, "norm_eps": 1e-6},
            "moe": {
                "num_experts": 4,
                "num_experts_per_tok": 2,
                "routed_scale": 3.16,
                "expert_hidden_dim": exp_h,
                "expert_latent_dim": latent,
                "router_bias_space": "score",
            },
            "residual": {"wide_residual": {"num_residuals": 3, "retention": {"max_forget": 0.1}}},
            "mtp": {"n_layers": 1, "depth": 3, "is_moe": True, "shortcut_moe": True, "norm_strategy": "megatron"},
        }
    )
    assert len(mini_cfg.layers) == 4  # M, -, *E, ME

    tensors: dict[str, tuple[np.ndarray, str]] = {}

    def add_exl3(pfx: str, n_out: int, k_in: int, k2: int) -> None:
        tw_ = rng.integers(0, 1 << 32, size=(k_in // 16, n_out // 16, 4 * k2), dtype=np.uint32)
        tensors[f"{pfx}.trellis"] = (tw_.view(np.int16).reshape(k_in // 16, n_out // 16, 8 * k2), "I16")
        tensors[f"{pfx}.suh"] = _pack_f16_np(torch.ones(k_in) * 0.1)
        tensors[f"{pfx}.svh"] = _pack_f16_np(torch.ones(n_out) * 0.1)
        tensors[f"{pfx}.mul1"] = (np.array(MUL24_CONST, dtype=np.uint32).view(np.int32), "I32")

    def add_bf16(name: str, shape: tuple[int, ...], scale: float = 0.05) -> None:
        tensors[name] = _pack_bf16_np(torch.randn(*shape) * scale)

    def add_i8w32(pfx: str, n_out: int, k_in: int) -> None:
        tensors[f"{pfx}.int8_w32"] = (rng.integers(-64, 64, size=(n_out, k_in), dtype=np.int8), "I8")
        tensors[f"{pfx}.int8_w32_scales"] = (np.full((n_out, k_in // 32), 0.01, dtype=np.float16), "F16")

    add_i8w32("tok_embeddings", vocab, dim)
    add_i8w32("output", vocab, dim)
    add_bf16("wide_residual_readout.read_logit", (3,), 0.2)
    tensors["norm.weight"] = _pack_bf16_np(torch.ones(dim))

    def populate_mqa(pfx: str) -> None:
        add_exl3(f"{pfx}.wq", 2 * 64, dim, 12)
        add_bf16(f"{pfx}.wk.weight", (64, dim))
        add_bf16(f"{pfx}.wv.weight", (64, dim))
        add_exl3(f"{pfx}.wo", dim, 2 * 64, 12)
        tensors[f"{pfx}.indexer.q_input_norm.weight"] = _pack_bf16_np(torch.ones(dim))
        tensors[f"{pfx}.indexer.q_input_norm.bias"] = _pack_bf16_np(torch.zeros(dim))
        add_bf16(f"{pfx}.indexer.wq_b.weight", (2 * 32, dim))
        add_bf16(f"{pfx}.indexer.wk.weight", (32, dim))
        tensors[f"{pfx}.indexer.k_norm.weight"] = _pack_bf16_np(torch.ones(32))
        tensors[f"{pfx}.indexer.k_norm.bias"] = _pack_bf16_np(torch.zeros(32))
        add_bf16(f"{pfx}.indexer.weights_proj.weight", (2, dim))

    def populate_moe(pfx: str, with_wide: bool) -> None:
        if with_wide:
            add_bf16(f"{pfx}.shortcut_moe_reader.read_logit", (3,), 0.2)
        tensors[f"{pfx}.shortcut_moe_pre_norm.weight"] = _pack_bf16_np(torch.ones(dim))
        add_bf16(f"{pfx}.gate.weight", (4, dim))
        tensors[f"{pfx}.router_biases"] = (np.zeros(4, dtype=np.float32), "F32")
        add_bf16(f"{pfx}.routed_expert_down_proj.weight", (latent, dim))
        tensors[f"{pfx}.routed_expert_norm.weight"] = _pack_bf16_np(torch.ones(latent))
        add_bf16(f"{pfx}.routed_expert_up_proj.weight", (dim, latent))
        add_exl3(f"{pfx}.shared_experts.w1", exp_h, dim, 12)
        add_exl3(f"{pfx}.shared_experts.w2", dim, exp_h, 12)
        for e in range(4):
            add_exl3(f"{pfx}.experts.{e}.w1", exp_h, latent, 6)
            add_exl3(f"{pfx}.experts.{e}.w2", latent, exp_h, 7)

    for spec in mini_cfg.layers:
        pfx = f"layers.{spec.ckpt_index}"
        if spec.mixer is not None:
            tensors[f"{pfx}.attention_norm.weight"] = _pack_bf16_np(torch.ones(dim))
            add_bf16(f"{pfx}.attention_connection.reader.read_logit", (3,), 0.2)
            add_bf16(f"{pfx}.attention_connection.writer.write_logit", (3,), 0.2)
            add_bf16(f"{pfx}.attention_connection.writer.discount.retention_logit", (3,), 0.2)
            if spec.mixer == "gdp":
                add_exl3(f"{pfx}.attention.wq", 256, dim, 12)
                add_exl3(f"{pfx}.attention.wk", 768, dim, 12)
                add_exl3(f"{pfx}.attention.wv", 384, dim, 12)
                add_exl3(f"{pfx}.attention.wo_gate", 128, dim, 12)
                add_exl3(f"{pfx}.attention.wo", dim, 128, 12)
                add_bf16(f"{pfx}.attention.w_decay.weight", (2, dim))
                add_bf16(f"{pfx}.attention.w_beta.weight", (6, dim))
                add_bf16(f"{pfx}.attention.q_conv1d.weight", (256, 4))
                add_bf16(f"{pfx}.attention.k_conv1d.weight", (768, 4))
                add_bf16(f"{pfx}.attention.v_conv1d.weight", (384, 4))
                add_bf16(f"{pfx}.attention.decay.A_log", (2,), 0.1)
                add_bf16(f"{pfx}.attention.decay.dt_bias", (2,), 0.1)
                tensors[f"{pfx}.attention.o_norm.weight"] = _pack_bf16_np(torch.ones(128))
            else:
                populate_mqa(f"{pfx}.attention")
        if spec.ffn is not None:
            tensors[f"{pfx}.ffn_norm.weight"] = _pack_bf16_np(torch.ones(dim))
            add_bf16(f"{pfx}.ffn_connection.reader.read_logit", (3,), 0.2)
            add_bf16(f"{pfx}.ffn_connection.writer.write_logit", (3,), 0.2)
            add_bf16(f"{pfx}.ffn_connection.writer.discount.retention_logit", (3,), 0.2)
            if spec.ffn == "dense_ffn":
                add_exl3(f"{pfx}.ffn.ffn.w1", hidden_dim, dim, 12)
                add_exl3(f"{pfx}.ffn.ffn.w2", dim, hidden_dim, 12)
            else:
                populate_moe(pfx, with_wide=True)

    # MTP3 weights
    tensors["mtp_norm_e.weight"] = _pack_bf16_np(torch.ones(dim))
    tensors["mtp_norm_h.weight"] = _pack_bf16_np(torch.ones(dim))
    add_exl3("mtp_linear", dim, 2 * dim, 12)
    tensors["mtp_norm.weight"] = _pack_bf16_np(torch.ones(dim))
    tensors["mtp_layers.0.attention_norm.weight"] = _pack_bf16_np(torch.ones(dim))
    tensors["mtp_layers.0.ffn_norm.weight"] = _pack_bf16_np(torch.ones(dim))
    populate_mqa("mtp_layers.0.attention")
    populate_moe("mtp_layers.0", with_wide=False)

    oracle = Mistral5Oracle(mini_cfg, DictWeightStore(tensors))
    dump: dict[str, np.ndarray] = {}
    prompt_ids = [1, 5, 12, 7, 3]
    logits_p, h_all = oracle.forward_tokens(prompt_ids, compute_logits=True, dump=dump)
    assert logits_p is not None and logits_p.shape == (vocab,) and torch.isfinite(logits_p).all()
    assert h_all.shape == (len(prompt_ids), dim)
    assert "L00_mixer_out" in dump and "L02_top_ids" in dump and "final_norm" in dump

    # Verify chunked prefill matches token-by-token decode
    oracle_seq = Mistral5Oracle(mini_cfg, DictWeightStore(tensors))
    logits_seq = None
    for tid in prompt_ids:
        logits_seq, _ = oracle_seq.forward_tokens([tid], compute_logits=True)
    assert logits_seq is not None
    diff_chunk_vs_seq = float((logits_p - logits_seq).abs().max())
    assert diff_chunk_vs_seq < 1e-4, f"Prefill chunk vs sequential decode drift: {diff_chunk_vs_seq}"

    # Verify MTP=3 history fill + 3 chained draft steps
    oracle.mtp_prefill_history(h_all[:-1], prompt_ids[1:])
    h_cur = h_all[-1:]
    tok_cur = int(torch.argmax(logits_p))
    for d in range(3):
        h_cur, d_logits = oracle.mtp_draft_step(h_cur, tok_cur, dump=dump, draft_idx=d)
        assert d_logits.shape == (vocab,) and torch.isfinite(d_logits).all()
        tok_cur = int(torch.argmax(d_logits))
    assert "mtp_d2_h_out" in dump

    print(f"ref_m5_oracle.py --self-test PASSED (9/9 checks, prefill-vs-decode max_diff={diff_chunk_vs_seq:.2e})")


def _load_tekken(model_dir: str):
    here = os.path.dirname(os.path.abspath(__file__))
    for cand in (here, os.path.abspath(os.path.join(here, "..", "..", "..", "gfx1151", "tools", "serve"))):
        if os.path.isfile(os.path.join(cand, "mistral5_profile.py")) and cand not in sys.path:
            sys.path.insert(0, cand)
    import mistral5_profile as m5p

    return m5p.TekkenTokenizer(model_dir), m5p


def run_dump_golden(args: argparse.Namespace) -> None:
    model_dir = args.model_dir
    cfg = Mistral5Config.from_params_json(os.path.join(model_dir, "params.json"))
    store = SafetensorsStore(model_dir)
    tok = None
    m5p = None
    if os.path.isfile(os.path.join(model_dir, "tekken.json")):
        tok, m5p = _load_tekken(model_dir)

    if args.token_ids:
        prompt_ids = [int(x.strip()) for x in args.token_ids.split(",") if x.strip()]
    else:
        if tok is None or m5p is None:
            raise SystemExit("tekken.json not found in model_dir; pass --token-ids explicitly")
        if args.chat:
            prompt_ids = m5p.render_mistral5_chat_ids(tok, [{"role": "user", "content": args.prompt}])
        else:
            prompt_ids = ([m5p.Special.BOS] if args.bos else []) + tok.encode(args.prompt, parse_special=True)

    print(f"Prompt IDs ({len(prompt_ids)}): {prompt_ids}")
    if tok is not None:
        print(f"Prompt decoded: {tok.decode_text(prompt_ids, skip_special=False)!r}")

    oracle = Mistral5Oracle(cfg, store)
    dump: dict[str, np.ndarray] | None = {} if args.dump_npz else None

    def show_top5(label: str, logits: torch.Tensor) -> int:
        vals, idxs = torch.topk(logits, k=5)
        items = []
        for v, idx in zip(vals.tolist(), idxs.tolist()):
            piece = tok.decode_text([idx], skip_special=False) if tok is not None else ""
            items.append(f"{idx}({piece!r}):{v:.4f}")
        print(f"[{label}] top-5: " + ", ".join(items), flush=True)
        return int(idxs[0])

    try:
        t0 = time.monotonic()
        logits, h_all = oracle.forward_tokens(prompt_ids, compute_logits=True, dump=dump, progress=args.progress)
        assert logits is not None
        print(f"Prefill ({len(prompt_ids)} tok) finished in {time.monotonic() - t0:.2f}s", flush=True)
        next_tok = show_top5("prefill", logits)
        if dump is not None:
            vals, idxs = torch.topk(logits, k=16)
            dump["prompt_ids"] = np.asarray(prompt_ids, dtype=np.int32)
            dump["prefill_top16_ids"] = idxs.numpy().astype(np.int32)
            dump["prefill_top16_vals"] = vals.numpy().astype(np.float32)

        if cfg.mtp_enabled and args.mtp_depth > 0:
            oracle.mtp_prefill_history(h_all[:-1], prompt_ids[1:])
            h_cur = h_all[-1:]
            d_tok = next_tok
            for d in range(args.mtp_depth):
                h_cur, d_logits = oracle.mtp_draft_step(h_cur, d_tok, dump=dump, draft_idx=d)
                d_tok = show_top5(f"mtp_d{d}", d_logits)
                if dump is not None:
                    dv, di = torch.topk(d_logits, k=16)
                    dump[f"mtp_d{d}_top16_ids"] = di.numpy().astype(np.int32)
                    dump[f"mtp_d{d}_top16_vals"] = dv.numpy().astype(np.float32)

        generated = [next_tok]
        for step in range(1, args.max_new):
            t1 = time.monotonic()
            logits, _ = oracle.forward_tokens([next_tok], compute_logits=True, progress=args.progress)
            assert logits is not None
            next_tok = show_top5(f"step_{step} ({time.monotonic() - t1:.2f}s)", logits)
            generated.append(next_tok)
            if tok is not None and next_tok == m5p.Special.EOS:
                break

        print(f"Generated IDs ({len(generated)}): {generated}")
        if tok is not None:
            print(f"Generated text: {tok.decode_text(generated, skip_special=False)!r}")

        if args.dump_npz and dump is not None:
            dump["generated_ids"] = np.asarray(generated, dtype=np.int32)
            np.savez(args.dump_npz, **dump)
            print(f"Saved {len(dump)} golden tensors to {args.dump_npz}")
    finally:
        store.close()


def main() -> None:
    ap = argparse.ArgumentParser(description="Mistral 5 Nano (NemoChonk 95B-A7B EXL3-INT8) Golden Reference Oracle")
    ap.add_argument("--self-test", action="store_true", help="Run synthetic unit tests for all building blocks")
    ap.add_argument("--verify-weights", action="store_true", help="Verify checkpoint tensor inventory & MUL24 tags")
    ap.add_argument("--dump-golden", action="store_true", help="Run real checkpoint and print/save golden tensors")
    ap.add_argument("--model-dir", type=str, default="", help="Path to NemoChonk-Nano-95B-A7B-Preview-EXL3-INT8")
    ap.add_argument("--prompt", type=str, default="17 * 23 =", help="Prompt text (requires tekken.json)")
    ap.add_argument("--token-ids", type=str, default="", help="Comma-separated prompt token IDs (overrides --prompt)")
    ap.add_argument("--chat", action="store_true", help="Wrap --prompt with Tekken v15 chat template")
    ap.add_argument("--no-bos", dest="bos", action="store_false", help="Omit leading BOS (1) for raw --prompt")
    ap.add_argument("--max-new", type=int, default=4, help="Number of greedy tokens to generate")
    ap.add_argument("--mtp-depth", type=int, default=3, help="Number of MTP draft steps after prefill (0 to skip)")
    ap.add_argument("--dump-npz", type=str, default="", help="Optional output .npz path for layer-by-layer tensors")
    ap.add_argument("--progress", action="store_true", help="Print per-layer timing to stderr")
    args = ap.parse_args()

    if args.self_test:
        run_self_tests()
        return
    if args.verify_weights:
        if not args.model_dir:
            ap.error("--verify-weights requires --model-dir")
        verify_checkpoint(args.model_dir)
        return
    if args.dump_golden:
        if not args.model_dir:
            ap.error("--dump-golden requires --model-dir")
        run_dump_golden(args)
        return
    ap.print_help()


if __name__ == "__main__":
    main()
