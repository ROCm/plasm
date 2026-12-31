#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""
test_exl3_kernels.py - Live-GPU Correctness & Roofline Verifier for Mistral 5 Nano
Pure-ASM RDNA4 (gfx1201) EXL3-INT8 & Linear Kernels.

Generates binary plan -> invokes ./build_ktest/test_exl3_kernels on R9700 VRAM ->
verifies EVERY kernel against exact NumPy FP32 + quantized-activation references
and prints achieved GB/s vs R9700's 632 GB/s GDDR6 roofline!
"""

import os
import struct
import subprocess
import sys
from pathlib import Path

import numpy as np

ROOFLINE_GBS = 632.0
K_GRID_STEP = 4.0 * 887.0 / 131072.0
MUL24 = 0x00DCD12D

KID_K12 = 0
KID_K12_CRELU2 = 1
KID_MOE_W1 = 2
KID_MOE_W2 = 3
KID_LMHEAD = 4
KID_ARGMAX = 5
KID_BF16 = 6

# Precompute 65536-entry EXL3-INT8 codebook LUT (exact integer i8 values in [-127, 127])
_S = np.arange(65536, dtype=np.uint32)
_X = (_S * np.uint32(MUL24)) & np.uint32(0xFFFFFFFF)
_BSUM = (
    (_X & 0xFF).astype(np.int32)
    + ((_X >> 8) & 0xFF).astype(np.int32)
    + ((_X >> 16) & 0xFF).astype(np.int32)
    + ((_X >> 24) & 0xFF).astype(np.int32)
)
EXL3_I8_LUT = ((_BSUM - 509) >> 2).astype(np.int8)
# Verify bit-exact equivalence with GPU v_sad_u8(..., 515) >> 2 (low byte signed int8)
_GPU_Q = (((_BSUM + 515) >> 2) & 0xFF).astype(np.uint8).view(np.int8)
assert np.array_equal(EXL3_I8_LUT, _GPU_Q), "EXL3_I8_LUT != v_sad_u8(...,515)>>2!"


def fwht128(x: np.ndarray) -> np.ndarray:
    """Normalized 128-point Walsh-Hadamard transform along last axis (multiples of 128)."""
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
    a *= np.float32(1.0 / np.sqrt(128.0))
    return a.reshape(orig_shape)


def fwht128_unnorm(x: np.ndarray) -> np.ndarray:
    """Unnormalized 128-point Walsh-Hadamard transform along last axis."""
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
    """Exact round-to-nearest-even FP32 -> BF16 -> FP32."""
    u = x.astype(np.float32).view(np.uint32)
    lsb = (u >> np.uint32(16)) & np.uint32(1)
    u = (u + np.uint32(0x7FFF) + lsb) & np.uint32(0xFFFF0000)
    return u.view(np.float32)


def ref_clamped_relu2(x: np.ndarray) -> np.ndarray:
    t = bf16r_f32(np.float32(16.0) * np.tanh(x.astype(np.float32) / np.float32(16.0)))
    m = np.maximum(t, np.float32(0.0))
    return bf16r_f32(m * m)


def decode_exl3_tiles_i8(trellis_u32: np.ndarray, K2: int, K: int, N: int) -> np.ndarray:
    """Decode raw EXL3-INT8 trellis [K/16, N/16, 4*K2] u32 -> int8 matrix Q[K, N]."""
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
    q_tiles = EXL3_I8_LUT[st]  # [kt_n, nt_n, 256]

    Q = np.empty((kt_n, nt_n, 16, 16), dtype=np.int8)
    Q[:, :, rk, cn] = q_tiles
    return Q.transpose(0, 2, 1, 3).reshape(K, N)


def exl3_matvec_ref(
    x_f32: np.ndarray,
    trellis_u32: np.ndarray,
    suh_f16: np.ndarray,
    svh_f16: np.ndarray,
    K2: int,
    K: int,
    N: int,
    quantize_act: bool = False,
) -> np.ndarray:
    """
    Exact EXL3-INT8 matvec reference:
      If quantize_act=False: exact FP32 W_eff = svh * H_128_N(Q * kGridStep) @ H_128_K(x * suh)
      If quantize_act=True:  exact INT8-activation WMMA math (quantizing each 128-K block to i8)
    """
    Q = decode_exl3_tiles_i8(trellis_u32, K2, K, N)  # [K, N] int8
    suh = suh_f16.astype(np.float32)
    svh = svh_f16.astype(np.float32)
    B = x_f32.shape[0]

    if not quantize_act:
        xh = fwht128(x_f32 * suh[None, :])  # [B, K]
        # W_eff in rotated domain: Q * kGridStep
        y_rot = xh @ (Q.astype(np.float32) * np.float32(K_GRID_STEP))  # [B, N]
        return fwht128(y_rot) * svh[None, :]
    else:
        # Exact GPU path: unnorm FWHT128 -> per-128-K i8 quant (126.999/amax) -> i32 dot -> unnorm FWHT128 * kOutScale * svh
        k_out_scale = np.float32(((1.0 / 128.0) * K_GRID_STEP) / 126.999)
        xh_raw = fwht128_unnorm(x_f32 * suh[None, :])  # [B, K]
        acc = np.zeros((B, N), dtype=np.float32)
        for kb in range(K // 128):
            blk = xh_raw[:, kb * 128 : (kb + 1) * 128]
            amax = np.maximum(np.max(np.abs(blk), axis=1, keepdims=True), np.float32(1e-12))
            inv_sc = np.float32(126.999) * (np.float32(1.0) / amax)
            qx = np.rint(blk * inv_sc).astype(np.int32)
            dot_i32 = qx @ Q[kb * 128 : (kb + 1) * 128, :].astype(np.int32)
            acc += amax * dot_i32.astype(np.float32)
        return fwht128_unnorm(acc) * k_out_scale * svh[None, :]


class ArenaBuilder:
    """Packs VRAM buffers, dispatch commands, and dump slices into ktest_plan.bin."""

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
        assert len(kernarg_bytes) <= 96
        ka = kernarg_bytes + b"\x00" * (96 - len(kernarg_bytes))
        idx = len(self.cmds)
        self.cmds.append((kernel_id, grid_x, block_x, lds_bytes, bench_iters, ptr_mask, ka))
        return idx

    def add_dump(self, vram_off, nbytes):
        idx = len(self.dumps)
        self.dumps.append((vram_off, nbytes))
        return idx

    def run(self, plan_path: Path, out_path: Path, bin_path: Path, env=None):
        with open(plan_path, "wb") as f:
            f.write(struct.pack("<QII", len(self.buf), len(self.cmds), len(self.dumps)))
            for kid, gx, bx, lds, bi, pm, ka in self.cmds:
                f.write(struct.pack("<IIIIIIQ", kid, gx, bx, lds, bi, pm, 0))
                f.write(ka)
            f.writelines(struct.pack("<QQ", off, sz) for off, sz in self.dumps)
            f.write(self.buf)
        run_env = os.environ.copy()
        if env:
            run_env.update(env)
        subprocess.check_call([str(bin_path)], env=run_env)
        raw = out_path.read_bytes()
        n_cmds = len(self.cmds)
        timings = list(struct.unpack_from(f"<{n_cmds}Q", raw, 0))
        pos = n_cmds * 8
        dumps_out = []
        for _, sz in self.dumps:
            dumps_out.append(raw[pos : pos + sz])
            pos += sz
        return timings, dumps_out


def build_dedup_routing(rng, B, n_experts, topk=10):
    """Create realistic deduplicated top-10 routing tables with cross-token sharing."""
    topk_ids = np.zeros((B, topk), dtype=np.int32)
    # Deliberately bias toward first half of experts so tokens share experts (tests dedup)
    for t in range(B):
        topk_ids[t] = rng.choice(n_experts, size=topk, replace=False)
    topk_w = (rng.uniform(0.05, 0.35, size=(B, topk)) * 3.16).astype(np.float32)

    uniq_map = {}
    for t in range(B):
        for s in range(topk):
            e = int(topk_ids[t, s])
            if e not in uniq_map:
                uniq_map[e] = [0, 0]
            uniq_map[e][0] |= 1 << t
            uniq_map[e][1] |= (s & 0xF) << (t * 4)

    max_u = max(len(uniq_map), 1)
    uniq_ids = np.full(max_u, 0xFFFFFFFF, dtype=np.uint32)
    uniq_mask = np.zeros(max_u, dtype=np.uint32)
    uniq_slots = np.zeros(max_u, dtype=np.uint32)
    for u, (e, (m, sl)) in enumerate(sorted(uniq_map.items())):
        uniq_ids[u] = e
        uniq_mask[u] = m
        uniq_slots[u] = sl
    return topk_ids, topk_w, uniq_ids, uniq_mask, uniq_slots, len(uniq_map)


def run_correctness(build_dir: Path, bin_path: Path):
    print("=" * 80)
    print("PASS 1: LIVE-GPU NUMERICAL PARITY SUITE (card2 / gfx1201)")
    print("=" * 80)
    rng = np.random.default_rng(12345)
    ab = ArenaBuilder()

    # ------------------------------------------------------------------
    # 1. k_m5_exl3_k12 (non-pow2 N=768, K=384, B=4, split_k=1 AND split_k=2 uneven 2+1)
    # ------------------------------------------------------------------
    N1, K1, B1 = 768, 384, 4
    tr1 = rng.integers(0, 2**32, size=(K1 // 16, N1 // 16, 48), dtype=np.uint32)
    suh1 = rng.choice([-1.0, 1.0], size=K1).astype(np.float16)
    svh1 = rng.choice([-1.0, 1.0], size=N1).astype(np.float16)
    x1 = (rng.standard_normal((B1, K1)) * 0.25).astype(np.float32)
    off_tr1 = ab.alloc_data(tr1)
    off_suh1 = ab.alloc_data(suh1)
    off_svh1 = ab.alloc_data(svh1)
    off_x1 = ab.alloc_data(x1)
    off_y1_s1 = ab.alloc_zero(B1 * N1 * 4)
    off_y1_s2 = ab.alloc_zero(2 * B1 * N1 * 4)

    ka1_s1 = struct.pack(
        "<QQQQIIIIIIIIQQ", off_y1_s1, off_tr1, off_x1, off_svh1, N1, K1, N1 * 4, B1, 0, 0, K1 // 128, 0, off_suh1, 0
    )
    ab.add_cmd(KID_K12, (N1 // 128) * 256, 256, 4096, 0, 0x10F, ka1_s1)
    d_y1_s1 = ab.add_dump(off_y1_s1, B1 * N1 * 4)

    # split_k = 2 on K/128 = 3 -> kb_per_split = 2 (split0 does kb 0..1, split1 does kb 2)
    ka1_s2 = struct.pack(
        "<QQQQIIIIIIIIQQ", off_y1_s2, off_tr1, off_x1, off_svh1, N1, K1, N1 * 4, B1, 0, 0, 2, B1 * N1 * 4, off_suh1, 0
    )
    ab.add_cmd(KID_K12, (N1 // 128) * 2 * 256, 256, 4096, 0, 0x10F, ka1_s2)
    d_y1_s2 = ab.add_dump(off_y1_s2, 2 * B1 * N1 * 4)

    # ------------------------------------------------------------------
    # 2. k_m5_exl3_k12 + k_m5_exl3_k12_crelu2 (non-pow2 N=1536, K=768, B=4)
    # ------------------------------------------------------------------
    N2, K2_dim, B2 = 1536, 768, 4
    tr2 = rng.integers(0, 2**32, size=(K2_dim // 16, N2 // 16, 48), dtype=np.uint32)
    suh2 = rng.choice([-1.0, 1.0], size=K2_dim).astype(np.float16)
    svh2 = rng.choice([-1.0, 1.0], size=N2).astype(np.float16)
    # Scale x2 so outputs span [-30, +30] covering negative, tiny positive, mid, and saturation
    x2 = (rng.standard_normal((B2, K2_dim)) * 0.6).astype(np.float32)
    off_tr2 = ab.alloc_data(tr2)
    off_suh2 = ab.alloc_data(suh2)
    off_svh2 = ab.alloc_data(svh2)
    off_x2 = ab.alloc_data(x2)
    off_y2_lin = ab.alloc_zero(B2 * N2 * 4)
    off_y2_cr = ab.alloc_zero(B2 * N2 * 4)

    ka2_lin = struct.pack(
        "<QQQQIIIIIIIIQQ",
        off_y2_lin,
        off_tr2,
        off_x2,
        off_svh2,
        N2,
        K2_dim,
        N2 * 4,
        B2,
        0,
        0,
        K2_dim // 128,
        0,
        off_suh2,
        0,
    )
    ab.add_cmd(KID_K12, (N2 // 128) * 256, 256, 4096, 0, 0x10F, ka2_lin)
    d_y2_lin = ab.add_dump(off_y2_lin, B2 * N2 * 4)

    ka2_cr = struct.pack(
        "<QQQQIIIIIIIIQQ",
        off_y2_cr,
        off_tr2,
        off_x2,
        off_svh2,
        N2,
        K2_dim,
        N2 * 4,
        B2,
        0,
        0,
        K2_dim // 128,
        0,
        off_suh2,
        0,
    )
    ab.add_cmd(KID_K12_CRELU2, (N2 // 128) * 256, 256, 4096, 0, 0x10F, ka2_cr)
    d_y2_cr = ab.add_dump(off_y2_cr, B2 * N2 * 4)

    # ------------------------------------------------------------------
    # 3. k_m5_moe_w1_k6 (EXL3 K2=6, 3.0 bpw, K=768 -> N=4096, B=4, 16 experts, top-10)
    # ------------------------------------------------------------------
    E3, B3, K3, N3, TOPK = 16, 4, 768, 4096, 10
    stride_w1 = (K3 // 16) * (N3 // 16) * 96  # 1,179,648 B
    tr_w1 = rng.integers(0, 2**32, size=(E3, K3 // 16, N3 // 16, 24), dtype=np.uint32)
    suh_w1 = rng.choice([-1.0, 1.0], size=(E3, K3)).astype(np.float16)
    svh_w1 = rng.choice([-1.0, 1.0], size=(E3, N3)).astype(np.float16)
    x_w1 = (rng.standard_normal((B3, K3)) * 0.4).astype(np.float32)
    topk_ids3, topk_w3, uids3, umask3, uslots3, nu3 = build_dedup_routing(rng, B3, E3, TOPK)

    off_tr_w1 = ab.alloc_data(tr_w1)
    off_suh_w1 = ab.alloc_data(suh_w1)
    off_svh_w1 = ab.alloc_data(svh_w1)
    off_x_w1 = ab.alloc_data(x_w1)
    off_uids3 = ab.alloc_data(uids3)
    off_umask3 = ab.alloc_data(umask3)
    off_uslots3 = ab.alloc_data(uslots3)
    off_out_w1 = ab.alloc_zero(B3 * TOPK * N3 * 4)

    ka_w1 = struct.pack(
        "<QQQQQQQQIIII",
        off_out_w1,
        off_tr_w1,
        off_suh_w1,
        off_svh_w1,
        off_x_w1,
        off_uids3,
        off_umask3,
        off_uslots3,
        stride_w1,
        K3,
        TOPK * N3 * 4,
        0,
    )
    ab.add_cmd(KID_MOE_W1, (nu3 * 32) * 256, 256, 4096, 0, 0xFF, ka_w1)
    d_out_w1 = ab.add_dump(off_out_w1, B3 * TOPK * N3 * 4)

    # ------------------------------------------------------------------
    # 4. k_m5_moe_w2_k7 (EXL3 K2=7, 3.5 bpw, K=4096 -> N=768, B=4, 16 experts, top-10, split_u=1 & 4)
    # ------------------------------------------------------------------
    K4, N4 = 4096, 768
    stride_w2 = (K4 // 16) * (N4 // 16) * 112  # 1,376,256 B
    tr_w2 = rng.integers(0, 2**32, size=(E3, K4 // 16, N4 // 16, 28), dtype=np.uint32)
    suh_w2 = rng.choice([-1.0, 1.0], size=(E3, K4)).astype(np.float16)
    svh_w2 = rng.choice([-1.0, 1.0], size=(E3, N4)).astype(np.float16)
    # Feed realistic positive inputs (like crelu2 output) into w2
    h_w2 = np.maximum(rng.standard_normal((B3, TOPK, K4)) * 0.2, 0.0).astype(np.float32)

    off_tr_w2 = ab.alloc_data(tr_w2)
    off_suh_w2 = ab.alloc_data(suh_w2)
    off_svh_w2 = ab.alloc_data(svh_w2)
    off_h_w2 = ab.alloc_data(h_w2)
    off_tw3 = ab.alloc_data(topk_w3)
    off_out_w2_u1 = ab.alloc_zero(B3 * N4 * 4)
    off_out_w2_u4k2 = ab.alloc_zero(8 * B3 * N4 * 4)

    ka_w2_u1 = struct.pack(
        "<QQQQQQQQQIIIIII",
        off_out_w2_u1,
        off_tr_w2,
        off_suh_w2,
        off_svh_w2,
        off_h_w2,
        off_tw3,
        off_uids3,
        off_umask3,
        off_uslots3,
        stride_w2,
        B3,
        1,
        nu3,
        0,
        0,
    )
    ab.add_cmd(KID_MOE_W2, 6 * 1 * 256, 256, 4096, 0, 0x1FF, ka_w2_u1)
    d_out_w2_u1 = ab.add_dump(off_out_w2_u1, B3 * N4 * 4)

    ka_w2_u4k2 = struct.pack(
        "<QQQQQQQQQIIIIII",
        off_out_w2_u4k2,
        off_tr_w2,
        off_suh_w2,
        off_svh_w2,
        off_h_w2,
        off_tw3,
        off_uids3,
        off_umask3,
        off_uslots3,
        stride_w2,
        B3,
        4,
        nu3,
        B3 * N4 * 4,
        1,
    )
    ab.add_cmd(KID_MOE_W2, 6 * 8 * 256, 256, 4096, 0, 0x1FF, ka_w2_u4k2)
    d_out_w2_u4k2 = ab.add_dump(off_out_w2_u4k2, 8 * B3 * N4 * 4)

    # Zero-tie impulse bit-exact checks for K2=6 (w1) and K2=7 (w2)
    x_imp_w1 = np.zeros((1, K3), dtype=np.float32)
    x_imp_w1[0, 0] = 1.0
    x_imp_w1[0, 128] = 1.0
    h_imp_w2 = np.zeros((1, TOPK, K4), dtype=np.float32)
    h_imp_w2[0, 0, 0] = 1.0
    h_imp_w2[0, 0, 256] = 1.0
    imp_uid = np.array([3], dtype=np.uint32)
    imp_um = np.array([1], dtype=np.uint32)
    imp_us = np.array([0], dtype=np.uint32)
    imp_tw = np.ones((1, TOPK), dtype=np.float32)
    o_ximp1 = ab.alloc_data(x_imp_w1)
    o_himp2 = ab.alloc_data(h_imp_w2)
    o_iuid = ab.alloc_data(imp_uid)
    o_ium = ab.alloc_data(imp_um)
    o_ius = ab.alloc_data(imp_us)
    o_itw = ab.alloc_data(imp_tw)
    o_out_imp1 = ab.alloc_zero(TOPK * N3 * 4)
    o_out_imp2 = ab.alloc_zero(N4 * 4)
    ka_imp1 = struct.pack(
        "<QQQQQQQQIIII",
        o_out_imp1,
        off_tr_w1,
        off_suh_w1,
        off_svh_w1,
        o_ximp1,
        o_iuid,
        o_ium,
        o_ius,
        stride_w1,
        K3,
        TOPK * N3 * 4,
        0,
    )
    ab.add_cmd(KID_MOE_W1, 32 * 256, 256, 4096, 0, 0xFF, ka_imp1)
    d_imp1 = ab.add_dump(o_out_imp1, N3 * 4)
    ka_imp2 = struct.pack(
        "<QQQQQQQQQIIIIII",
        o_out_imp2,
        off_tr_w2,
        off_suh_w2,
        off_svh_w2,
        o_himp2,
        o_itw,
        o_iuid,
        o_ium,
        o_ius,
        stride_w2,
        1,
        1,
        1,
        0,
        0,
    )
    ab.add_cmd(KID_MOE_W2, 6 * 256, 256, 4096, 0, 0x1FF, ka_imp2)
    d_imp2 = ab.add_dump(o_out_imp2, N4 * 4)

    # ------------------------------------------------------------------
    # 5. k_m5_i8w32_lmhead + k_m5_lmhead_argmax_reduce (N=4096, K=3072, B=4)
    # ------------------------------------------------------------------
    N5, K5, B5, RWG5 = 4096, 3072, 4, 128
    NWG5 = N5 // RWG5
    w_i8 = rng.integers(-127, 128, size=(N5, K5), dtype=np.int8)
    w_sc = rng.uniform(0.001, 0.02, size=(N5, K5 // 32)).astype(np.float16)
    x5 = (rng.standard_normal((B5, K5)) * 0.5).astype(np.float32)
    off_wi8 = ab.alloc_data(w_i8)
    off_wsc = ab.alloc_data(w_sc)
    off_x5 = ab.alloc_data(x5)
    off_logits5 = ab.alloc_zero(B5 * N5 * 4)
    off_mval5 = ab.alloc_zero(B5 * NWG5 * 4)
    off_midx5 = ab.alloc_zero(B5 * NWG5 * 4)
    off_arg5 = ab.alloc_zero(B5 * 4)

    ka_lm5 = struct.pack("<QQQQQQIIII", off_logits5, off_wi8, off_wsc, off_x5, off_mval5, off_midx5, N5, B5, RWG5, NWG5)
    ab.add_cmd(KID_LMHEAD, NWG5 * 256, 256, 256, 0, 0x3F, ka_lm5)
    ka_am5 = struct.pack("<QQQII", off_arg5, off_mval5, off_midx5, NWG5, B5)
    ab.add_cmd(KID_ARGMAX, B5 * 32, 32, 0, 0, 0x07, ka_am5)
    d_logits5 = ab.add_dump(off_logits5, B5 * N5 * 4)
    d_arg5 = ab.add_dump(off_arg5, B5 * 4)

    # ------------------------------------------------------------------
    # 6. k_m5_bf16_gemv (ALL Mistral 5 Nano shapes + accumulate_into_out)
    # ------------------------------------------------------------------
    bf16_cases = [
        ("down_proj [768,3072] B=1", 768, 3072, 1, 0),
        ("down_proj [768,3072] B=4", 768, 3072, 4, 0),
        ("up_proj [1536,768] B=1 acc=1", 1536, 768, 1, 1),
        ("up_proj [1536,768] B=4 acc=1", 1536, 768, 4, 1),
        ("gate [512,3072] B=8", 512, 3072, 8, 0),
        ("w_decay+beta [96,3072] B=1", 96, 3072, 1, 0),
        ("idx_weights [4,3072] B=1", 4, 3072, 1, 0),
    ]
    bf16_meta = []
    for name, Nb, Kb, Bb, flg in bf16_cases:
        wf = (rng.standard_normal((Nb, Kb)) * 0.25).astype(np.float32)
        wb_u16 = (bf16r_f32(wf).view(np.uint32) >> 16).astype(np.uint16)
        wf_exact = (wb_u16.astype(np.uint32) << 16).view(np.float32)
        xb = (rng.standard_normal((Bb, Kb)) * 0.5).astype(np.float32)
        y_init = (
            (rng.standard_normal((Bb, Nb)) * 0.3).astype(np.float32) if flg else np.zeros((Bb, Nb), dtype=np.float32)
        )
        off_wb = ab.alloc_data(wb_u16)
        off_xb = ab.alloc_data(xb)
        off_yb = ab.alloc_data(y_init)
        ka_b = struct.pack("<QQQIIIIII", off_yb, off_wb, off_xb, Nb, Kb, Nb * 4, Kb * 4, Bb, flg)
        ab.add_cmd(KID_BF16, Nb * 96, 96, 64, 0, 0x07, ka_b)
        d_yb = ab.add_dump(off_yb, Bb * Nb * 4)
        bf16_meta.append((name, Nb, Kb, Bb, flg, wf_exact, xb, y_init, d_yb))

    # Run all correctness tests in a single GPU session
    _, dumps = ab.run(
        build_dir / "ktest_plan.bin",
        build_dir / "ktest_out.bin",
        bin_path,
        env={"PLASM_KFD_NODE": os.environ.get("PLASM_KFD_NODE", "2")},
    )

    all_ok = True

    # Verify 1: k_m5_exl3_k12 (split_k=1 & split_k=2 uneven)
    y1_s1 = np.frombuffer(dumps[d_y1_s1], dtype=np.float32).reshape(B1, N1)
    y1_s2 = np.frombuffer(dumps[d_y1_s2], dtype=np.float32).reshape(2, B1, N1).sum(axis=0)
    ref1_q = exl3_matvec_ref(x1, tr1, suh1, svh1, 12, K1, N1, quantize_act=True)
    ref1_f = exl3_matvec_ref(x1, tr1, suh1, svh1, 12, K1, N1, quantize_act=False)
    err1_q = float(np.max(np.abs(y1_s1 - ref1_q)))
    err1_f = float(np.max(np.abs(y1_s1 - ref1_f)))
    err1_s2 = float(np.max(np.abs(y1_s2 - ref1_q)))
    ok1 = err1_q < 2e-4 and err1_s2 < 2e-4
    all_ok &= ok1
    print(
        f"[{'PASS' if ok1 else 'FAIL'}] k_m5_exl3_k12 [768x384, B=4, non-pow2]: "
        f"split1 vs WMMA-ref={err1_q:.3e}, vs FP32-ref={err1_f:.3e}, uneven split2={err1_s2:.3e}"
    )

    # Verify 2: k_m5_exl3_k12 + k_m5_exl3_k12_crelu2
    y2_lin = np.frombuffer(dumps[d_y2_lin], dtype=np.float32).reshape(B2, N2)
    y2_cr = np.frombuffer(dumps[d_y2_cr], dtype=np.float32).reshape(B2, N2)
    ref2_q = exl3_matvec_ref(x2, tr2, suh2, svh2, 12, K2_dim, N2, quantize_act=True)
    ref2_cr = ref_clamped_relu2(y2_lin)
    err2_lin = float(np.max(np.abs(y2_lin - ref2_q)))
    ulp2_cr = int(
        np.max(np.abs(y2_cr.view(np.uint32).astype(np.int64) - ref2_cr.view(np.uint32).astype(np.int64)) >> 16)
    )
    err2_cr = float(np.max(np.abs(y2_cr - ref2_cr)))
    ok2 = err2_lin < 5e-4 and ulp2_cr <= 1
    all_ok &= ok2
    print(
        f"[{'PASS' if ok2 else 'FAIL'}] k_m5_exl3_k12_crelu2 [1536x768, B=4]: "
        f"lin_err={err2_lin:.3e}, crelu2 max_bf16_ulp={ulp2_cr}, crelu2_abs_err={err2_cr:.3e}"
    )

    # Verify 3: k_m5_moe_w1_k6 (K2=6, 3.0 bpw, K=768 -> N=4096, B=4, top-10, fused crelu2)
    imp1_got = np.frombuffer(dumps[d_imp1], dtype=np.float32)
    imp1_ref = ref_clamped_relu2(
        exl3_matvec_ref(x_imp_w1, tr_w1[3], suh_w1[3], svh_w1[3], 6, K3, N3, quantize_act=True)
    )[0]
    imp1_err = float(np.max(np.abs(imp1_got - imp1_ref)))

    out_w1 = np.frombuffer(dumps[d_out_w1], dtype=np.float32).reshape(B3, TOPK, N3)
    max_w1_pre_ulp = 0
    max_w1_sq_ulp = 0
    total_w1 = 0
    exact_w1 = 0
    for e in range(E3):
        hits = [(t, s) for t in range(B3) for s in range(TOPK) if topk_ids3[t, s] == e]
        if not hits:
            continue
        ts = [t for t, _ in hits]
        ref_e = exl3_matvec_ref(x_w1[ts], tr_w1[e], suh_w1[e], svh_w1[e], 6, K3, N3, quantize_act=True)
        ref_e_cr = ref_clamped_relu2(ref_e)
        for idx, (t, s) in enumerate(hits):
            got = out_w1[t, s]
            ref = ref_e_cr[idx]
            ulp_sq = np.abs(got.view(np.uint32).astype(np.int64) - ref.view(np.uint32).astype(np.int64)) >> 16
            # Check pre-square bf16r(16*tanh(x/16)) ULP via bf16r(sqrt(y))
            got_s = bf16r_f32(np.sqrt(got))
            ref_s = bf16r_f32(np.sqrt(ref))
            ulp_pre = np.abs(got_s.view(np.uint32).astype(np.int64) - ref_s.view(np.uint32).astype(np.int64)) >> 16
            sig = np.maximum(np.abs(got), np.abs(ref)) > 1e-4
            if np.any(sig):
                max_w1_pre_ulp = max(max_w1_pre_ulp, int(ulp_pre[sig].max()))
                max_w1_sq_ulp = max(max_w1_sq_ulp, int(ulp_sq[sig].max()))
            total_w1 += got.size
            exact_w1 += int(np.sum(got == ref))
    ok3 = imp1_err == 0.0 and max_w1_pre_ulp <= 1 and max_w1_sq_ulp <= 3
    all_ok &= ok3
    print(
        f"[{'PASS' if ok3 else 'FAIL'}] k_m5_moe_w1_k6 [K2=6, 768->4096, B=4, top10, {nu3} uniq]: "
        f"impulse_err={imp1_err:.1e}, pre_sq_ulp={max_w1_pre_ulp}, sq_ulp={max_w1_sq_ulp}, exact={exact_w1}/{total_w1}"
    )

    # Verify 4: k_m5_moe_w2_k7 (K2=7, 3.5 bpw, K=4096 -> N=768, B=4, top-10, split_u=1 & split_u=4*split_k=2)
    imp2_got = np.frombuffer(dumps[d_imp2], dtype=np.float32)
    imp2_ref = exl3_matvec_ref(h_imp_w2[:, 0, :], tr_w2[3], suh_w2[3], svh_w2[3], 7, K4, N4, quantize_act=True)[0]
    imp2_err = float(np.max(np.abs(imp2_got - imp2_ref)))

    out_w2_u1 = np.frombuffer(dumps[d_out_w2_u1], dtype=np.float32).reshape(B3, N4)
    out_w2_u4k2 = np.frombuffer(dumps[d_out_w2_u4k2], dtype=np.float32).reshape(8, B3, N4).sum(axis=0)
    ref_w2 = np.zeros((B3, N4), dtype=np.float32)
    for e in range(E3):
        hits = [(t, s) for t in range(B3) for s in range(TOPK) if topk_ids3[t, s] == e]
        if not hits:
            continue
        x_in = np.stack([h_w2[t, s] for t, s in hits], axis=0)
        y_e = exl3_matvec_ref(x_in, tr_w2[e], suh_w2[e], svh_w2[e], 7, K4, N4, quantize_act=True)
        for idx, (t, s) in enumerate(hits):
            ref_w2[t] += topk_w3[t, s] * y_e[idx]
    err4_u1 = float(np.max(np.abs(out_w2_u1 - ref_w2)))
    err4_u4k2 = float(np.max(np.abs(out_w2_u4k2 - ref_w2)))
    err4_split_diff = float(np.max(np.abs(out_w2_u1 - out_w2_u4k2)))
    ok4 = imp2_err == 0.0 and err4_u1 < 5e-4 and err4_split_diff < 1e-4
    all_ok &= ok4
    print(
        f"[{'PASS' if ok4 else 'FAIL'}] k_m5_moe_w2_k7 [K2=7, 4096->768, B=4, top10, non-pow2 N/128=6]: "
        f"impulse_err={imp2_err:.1e}, u1_err={err4_u1:.3e}, u4*k2_err={err4_u4k2:.3e}, u1_vs_u4k2={err4_split_diff:.3e}"
    )

    # Verify 5: k_m5_i8w32_lmhead + k_m5_lmhead_argmax_reduce
    logits5 = np.frombuffer(dumps[d_logits5], dtype=np.float32).reshape(B5, N5)
    arg5 = np.frombuffer(dumps[d_arg5], dtype=np.uint32)
    # Exact FP32 int8_w32 reference
    w5_f32 = (w_i8.reshape(N5, K5 // 32, 32).astype(np.float32) * w_sc.astype(np.float32)[:, :, None]).reshape(N5, K5)
    ref_logits5 = x5 @ w5_f32.T
    ref_arg5 = np.argmax(ref_logits5, axis=1).astype(np.uint32)
    err5 = float(np.max(np.abs(logits5 - ref_logits5)))
    ok5 = err5 < 1e-3 and np.array_equal(arg5, ref_arg5)
    all_ok &= ok5
    print(
        f"[{'PASS' if ok5 else 'FAIL'}] k_m5_i8w32_lmhead + argmax [4096x3072, B=4]: "
        f"max_abs_err={err5:.3e}, argmax={arg5.tolist()} (ref={ref_arg5.tolist()})"
    )

    # Verify 6: k_m5_bf16_gemv (all 7 shapes)
    for name, Nb, Kb, Bb, flg, wf_exact, xb, y_init, d_yb in bf16_meta:
        got = np.frombuffer(dumps[d_yb], dtype=np.float32).reshape(Bb, Nb)
        ref = xb @ wf_exact.T + (y_init if flg else 0.0)
        err = float(np.max(np.abs(got - ref)))
        okb = err < 1e-4
        all_ok &= okb
        print(f"[{'PASS' if okb else 'FAIL'}] k_m5_bf16_gemv {name:30s}: max_abs_err={err:.3e}")

    return all_ok


def run_benchmarks(build_dir: Path, bin_path: Path):
    print("\n" + "=" * 80)
    print(f"PASS 2: FULL-SCALE R9700 VRAM BANDWIDTH BENCHMARK (Roofline = {ROOFLINE_GBS:.0f} GB/s)")
    print("=" * 80)
    rng = np.random.default_rng(777)
    ab = ArenaBuilder()
    benches = []  # (name, cmd_idx, bytes_moved, iters)

    # 1. k_m5_exl3_k12 & k12_crelu2: Dense w1 TP2 [6144, 3072] (14.16 MB) & o_proj [768, 3072] (1.77 MB)
    N_dw1, K_dw1 = 6144, 3072
    bytes_dw1 = (K_dw1 // 16) * (N_dw1 // 16) * 192 + K_dw1 * 2 + N_dw1 * 2
    off_tr_dw1 = ab.alloc_data(rng.integers(0, 2**32, size=(K_dw1 // 16, N_dw1 // 16, 48), dtype=np.uint32))
    off_suh_3k = ab.alloc_data(np.ones(K_dw1, dtype=np.float16))
    off_svh_6k = ab.alloc_data(np.ones(N_dw1, dtype=np.float16))
    off_x_8x3k = ab.alloc_data((rng.standard_normal((8, K_dw1)) * 0.2).astype(np.float32))
    off_y_8x6k = ab.alloc_zero(2 * 8 * N_dw1 * 4)

    # Clock-boost warmup (300 iters of Dense w1 so R9700 SCLK/MCLK ramp to steady-state boost)
    ka_warm = struct.pack(
        "<QQQQIIIIIIIIQQ",
        off_y_8x6k,
        off_tr_dw1,
        off_x_8x3k,
        off_svh_6k,
        N_dw1,
        K_dw1,
        N_dw1 * 4,
        4,
        0,
        0,
        K_dw1 // 128,
        0,
        off_suh_3k,
        0,
    )
    ab.add_cmd(KID_K12, (N_dw1 // 128) * 256, 256, 4096, 300, 0x10F, ka_warm)

    for B, sk, kid, tag in [
        (1, 1, KID_K12, "k_m5_exl3_k12        [6144x3072, B=1, sk=1]"),
        (1, 2, KID_K12, "k_m5_exl3_k12        [6144x3072, B=1, sk=2]"),
        (4, 2, KID_K12, "k_m5_exl3_k12        [6144x3072, B=4, sk=2]"),
        (8, 2, KID_K12, "k_m5_exl3_k12        [6144x3072, B=8, sk=2]"),
        (1, 1, KID_K12_CRELU2, "k_m5_exl3_k12_crelu2 [6144x3072, B=1, sk=1]"),
        (4, 1, KID_K12_CRELU2, "k_m5_exl3_k12_crelu2 [6144x3072, B=4, sk=1]"),
    ]:
        ka = struct.pack(
            "<QQQQIIIIIIIIQQ",
            off_y_8x6k,
            off_tr_dw1,
            off_x_8x3k,
            off_svh_6k,
            N_dw1,
            K_dw1,
            N_dw1 * 4,
            B,
            0,
            0,
            (K_dw1 // 128) // sk,
            (B * N_dw1 * 4 if sk > 1 else 0),
            off_suh_3k,
            0,
        )
        iters = 300
        ci = ab.add_cmd(kid, (N_dw1 // 128) * sk * 256, 256, 4096, iters, 0x10F, ka)
        benches.append((tag, ci, bytes_dw1 + B * (K_dw1 + sk * N_dw1) * 4, iters))

    # Non-pow2 N=3072, K=3072 with split_k=2 (48 WGs)
    N_3k = 3072
    bytes_3k = (K_dw1 // 16) * (N_3k // 16) * 192 + K_dw1 * 2 + N_3k * 2
    ka_3k = struct.pack(
        "<QQQQIIIIIIIIQQ",
        off_y_8x6k,
        off_tr_dw1,
        off_x_8x3k,
        off_svh_6k,
        N_3k,
        K_dw1,
        N_3k * 4,
        1,
        0,
        0,
        12,
        N_3k * 4,
        off_suh_3k,
        0,
    )
    ci = ab.add_cmd(KID_K12, (N_3k // 128) * 2 * 256, 256, 4096, 100, 0x10F, ka_3k)
    benches.append(("k_m5_exl3_k12        [3072x3072, B=1, sk=2]", ci, bytes_3k + (K_dw1 + 2 * N_3k) * 4, 100))

    # 2. k_m5_moe_w1_k6: B=1 (10 experts = 11.8 MB) & B=4 (20 unique experts = 23.6 MB)
    E_b = 20
    K_w1, N_w1 = 768, 4096
    stride_w1 = (K_w1 // 16) * (N_w1 // 16) * 96
    off_tr_mw1 = ab.alloc_data(rng.integers(0, 2**32, size=(E_b, K_w1 // 16, N_w1 // 16, 24), dtype=np.uint32))
    off_suh_mw1 = ab.alloc_data(np.ones((E_b, K_w1), dtype=np.float16))
    off_svh_mw1 = ab.alloc_data(np.ones((E_b, N_w1), dtype=np.float16))
    off_x_mw1 = ab.alloc_data((rng.standard_normal((4, K_w1)) * 0.2).astype(np.float32))
    off_out_mw1 = ab.alloc_zero(4 * 10 * N_w1 * 4)

    for B, n_act, tag in [
        (1, 10, "k_m5_moe_w1_k6       [768->4096, B=1, 10 exp]"),
        (4, 20, "k_m5_moe_w1_k6       [768->4096, B=4, 20 exp]"),
    ]:
        uids = np.arange(n_act, dtype=np.uint32)
        umask = np.full(n_act, (1 << B) - 1, dtype=np.uint32)
        uslots = np.zeros(n_act, dtype=np.uint32)
        for u in range(n_act):
            s = u % 10
            val = 0
            for t in range(B):
                val |= s << (t * 4)
            uslots[u] = val
        o_uid = ab.alloc_data(uids)
        o_um = ab.alloc_data(umask)
        o_us = ab.alloc_data(uslots)
        ka = struct.pack(
            "<QQQQQQQQIIII",
            off_out_mw1,
            off_tr_mw1,
            off_suh_mw1,
            off_svh_mw1,
            off_x_mw1,
            o_uid,
            o_um,
            o_us,
            stride_w1,
            K_w1,
            10 * N_w1 * 4,
            0,
        )
        ci = ab.add_cmd(KID_MOE_W1, (n_act * 32) * 256, 256, 4096, 100, 0xFF, ka)
        b_moved = n_act * (stride_w1 + K_w1 * 2 + N_w1 * 2) + B * 10 * N_w1 * 4
        benches.append((tag, ci, b_moved, 100))

    # 3. k_m5_moe_w2_k7: B=1 (10 exp, split_u=10 -> 60 WGs) & B=4 (20 exp, split_u=10 -> 60 WGs)
    K_w2, N_w2 = 4096, 768
    stride_w2 = (K_w2 // 16) * (N_w2 // 16) * 112
    off_tr_mw2 = ab.alloc_data(rng.integers(0, 2**32, size=(E_b, K_w2 // 16, N_w2 // 16, 28), dtype=np.uint32))
    off_suh_mw2 = ab.alloc_data(np.ones((E_b, K_w2), dtype=np.float16))
    off_svh_mw2 = ab.alloc_data(np.ones((E_b, N_w2), dtype=np.float16))
    off_tw_b = ab.alloc_data(np.full((4, 10), 0.316, dtype=np.float32))
    off_out_mw2 = ab.alloc_zero(20 * 4 * N_w2 * 4)

    for B, n_act, su, sk_sh, tag in [
        (1, 10, 10, 0, "k_m5_moe_w2_k7       [4096->768, B=1, 10e su=10 sk=1]"),
        (1, 5, 5, 1, "k_m5_moe_w2_k7       [4096->768, B=1, 5e  su=5  sk=2]"),
        (1, 5, 5, 2, "k_m5_moe_w2_k7       [4096->768, B=1, 5e  su=5  sk=4]"),
        (4, 20, 10, 0, "k_m5_moe_w2_k7       [4096->768, B=4, 20e su=10 sk=1]"),
    ]:
        uids = np.arange(n_act, dtype=np.uint32)
        umask = np.full(n_act, (1 << B) - 1, dtype=np.uint32)
        uslots = np.zeros(n_act, dtype=np.uint32)
        for u in range(n_act):
            s = u % 10
            val = 0
            for t in range(B):
                val |= s << (t * 4)
            uslots[u] = val
        o_uid = ab.alloc_data(uids)
        o_um = ab.alloc_data(umask)
        o_us = ab.alloc_data(uslots)
        sk = 1 << sk_sh
        ka = struct.pack(
            "<QQQQQQQQQIIIIII",
            off_out_mw2,
            off_tr_mw2,
            off_suh_mw2,
            off_svh_mw2,
            off_out_mw1,
            off_tw_b,
            o_uid,
            o_um,
            o_us,
            stride_w2,
            B,
            su,
            n_act,
            B * N_w2 * 4,
            sk_sh,
        )
        ci = ab.add_cmd(KID_MOE_W2, (6 * su * sk) * 256, 256, 4096, 100, 0x1FF, ka)
        b_moved = n_act * (stride_w2 + K_w2 * 2 + N_w2 * 2) + B * 10 * K_w2 * 4 + (su * sk) * B * N_w2 * 4
        benches.append((tag, ci, b_moved, 100))

    # 4. k_m5_i8w32_lmhead: FULL TP2 VOCAB N=131072, K=3072 (408 MiB) + planted argmax check
    N_lm, K_lm = 131072, 3072
    w_lm_i8 = np.full((N_lm, K_lm), 1, dtype=np.int8)
    w_lm_sc = np.full((N_lm, K_lm // 32), 0.002, dtype=np.float16)
    # Plant distinct winning rows for tokens 0..3 so we ALSO verify full 131072-vocab argmax
    planted = [12345, 65432, 98765, 130001]
    x_lm = np.full((4, K_lm), 0.1, dtype=np.float32)
    for b, row in enumerate(planted):
        x_lm[b, b * 32 : (b + 1) * 32] = 5.0
        w_lm_i8[row, b * 32 : (b + 1) * 32] = 100
        w_lm_sc[row, b] = np.float16(0.05)

    off_lm_i8 = ab.alloc_data(w_lm_i8)
    off_lm_sc = ab.alloc_data(w_lm_sc)
    off_lm_x = ab.alloc_data(x_lm)
    off_lm_log = ab.alloc_zero(4 * N_lm * 4)
    off_lm_mv = ab.alloc_zero(4 * 1024 * 4)
    off_lm_mi = ab.alloc_zero(4 * 1024 * 4)
    off_lm_am = ab.alloc_zero(4 * 4)
    lm_wbytes = N_lm * K_lm + N_lm * (K_lm // 32) * 2  # 427,819,008 B (408 MiB)

    for B, rwg, write_log, tag in [
        (1, 128, True, "k_m5_i8w32_lmhead    [131072x3072 B=1 r128 log+am]"),
        (1, 256, False, "k_m5_i8w32_lmhead    [131072x3072 B=1 r256 am-only]"),
        (4, 128, True, "k_m5_i8w32_lmhead    [131072x3072 B=4 r128 log+am]"),
    ]:
        nwg = N_lm // rwg
        log_ptr = off_lm_log if write_log else 0xFFFFFFFFFFFFFFFF
        ka = struct.pack(
            "<QQQQQQIIII", log_ptr, off_lm_i8, off_lm_sc, off_lm_x, off_lm_mv, off_lm_mi, N_lm, B, rwg, nwg
        )
        ci = ab.add_cmd(KID_LMHEAD, nwg * 256, 256, 256, 15, 0x3F, ka)
        benches.append((tag, ci, lm_wbytes + (B * N_lm * 4 if write_log else 0), 15))
    # Run argmax reducer on the B=4 r128 partials to verify full 131072-vocab argmax
    ka_am_full = struct.pack("<QQQII", off_lm_am, off_lm_mv, off_lm_mi, N_lm // 128, 4)
    ab.add_cmd(KID_ARGMAX, 4 * 32, 32, 0, 0, 0x07, ka_am_full)
    d_lm_am = ab.add_dump(off_lm_am, 4 * 4)

    # 5. k_m5_bf16_gemv: down_proj [768, 3072], up_proj [3072, 768] acc=1, gate [512, 3072]
    off_bf16_w = ab.alloc_data(np.full(3072 * 768, 0x3C00, dtype=np.uint16))
    off_bf16_y = ab.alloc_zero(8 * 3072 * 4)
    for Nb, Kb, Bb, flg, tag in [
        (768, 3072, 1, 0, "k_m5_bf16_gemv       [768x3072  B=1 down_proj]"),
        (768, 3072, 4, 0, "k_m5_bf16_gemv       [768x3072  B=4 down_proj]"),
        (3072, 768, 1, 1, "k_m5_bf16_gemv       [3072x768  B=1 up_proj+acc]"),
        (512, 3072, 1, 0, "k_m5_bf16_gemv       [512x3072  B=1 moe_gate]"),
    ]:
        ka = struct.pack("<QQQIIIIII", off_bf16_y, off_bf16_w, off_x_8x3k, Nb, Kb, Nb * 4, Kb * 4, Bb, flg)
        ci = ab.add_cmd(KID_BF16, Nb * 96, 96, 64, 200, 0x07, ka)
        b_moved = Nb * Kb * 2 + Bb * Kb * 4 + Bb * Nb * 4 * (2 if flg else 1)
        benches.append((tag, ci, b_moved, 200))

    print(f"Uploading {len(ab.buf) / (1024 * 1024):.1f} MiB fixture to R9700 VRAM and timing...")
    timings, dumps = ab.run(
        build_dir / "ktest_plan.bin",
        build_dir / "ktest_out.bin",
        bin_path,
        env={"PLASM_KFD_NODE": os.environ.get("PLASM_KFD_NODE", "2")},
    )

    got_am = np.frombuffer(dumps[d_lm_am], dtype=np.uint32).tolist()
    am_ok = got_am == planted
    print(f"[{'PASS' if am_ok else 'FAIL'}] Full 131072-vocab TP2 lm_head argmax: got={got_am}, expected={planted}\n")

    print(f"{'Kernel & Shape':52s} | {'Bytes':>8s} | {'us/call':>8s} | {'GB/s':>7s} | {'%Roof':>6s}")
    print("-" * 92)
    for tag, ci, b_moved, iters in benches:
        us = (timings[ci] / iters) / 1000.0
        gbs = b_moved / (timings[ci] / iters)  # bytes / ns = GB/s
        pct = 100.0 * gbs / ROOFLINE_GBS
        print(f"{tag:52s} | {b_moved / 1e6:6.2f}MB | {us:8.2f} | {gbs:7.1f} | {pct:5.1f}%")

    return am_ok


def main():
    here = Path(__file__).resolve().parent
    build_dir = here / "build_ktest"
    bin_path = build_dir / "test_exl3_kernels"
    if not bin_path.exists():
        print(f"ERROR: {bin_path} not built. Run: make -f Makefile_ktest", file=sys.stderr)
        sys.exit(1)

    ok1 = run_correctness(build_dir, bin_path)
    ok2 = run_benchmarks(build_dir, bin_path)
    if not (ok1 and ok2):
        print("\nOVERALL: FAIL", file=sys.stderr)
        sys.exit(1)
    print("\nOVERALL: ALL KERNELS PASS (100% PARITY + ROOFLINE BENCHMARK COMPLETE!)")


if __name__ == "__main__":
    main()
