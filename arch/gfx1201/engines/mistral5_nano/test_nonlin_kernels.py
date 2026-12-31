#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""test_nonlin_kernels.py — Comprehensive NumPy/FP32 oracle & verifier for all
8 Mistral 5 Nano pure-ASM RDNA4 (gfx1201) non-linear & collective kernels:
  1. k_m5_wide_rw         (wideReadNorm F32+BF16, wideWrite)
  2. k_m5_ar_pair         (Lamport AR: TP1, TP2 H=3840 Pair, TP2 H=3072 Acc)
  3. k_m5_ar_wide_write   (Fused Lamport AR + wideWrite + tail 768 on TP2)
  4. k_m5_gdp3_step       (Full GDP-3 B=4 with MTP3 snapshots)
  5. k_m5_dsa_kv_idx      (Fused FP8 KV+Idx cache write + k_idx & q_in LayerNorm)
  6. k_m5_dsa_score_topk  (Lightning Indexer FP8 score + 2-pass Radix Top-2048)
  7. k_m5_dsa_mqa         (Split-K Wave32 Sparse MQA: sparse 3000->2048 & dense 128)
  8. k_m5_router_top10    (Score-space Top-10 of 512 + exact ties + EP1/EP2 128-sort dedup)
"""

import argparse
import math
import sys
from pathlib import Path

import numpy as np

IN_SIZE = 0x13A0000
OUT_SIZE = 0x540000

DSA_MID_S = 9013
DSA_MID_STRIDE_ELEMS = 0x8D00 // 4
DSA_BIG_S = 131109
DSA_BIG_STRIDE_ELEMS = 0x80100 // 4

# Input offsets (must match test_nonlin_kernels.asm)
IN_WR_STREAMS = 0x000000
IN_WR_READ_LOGIT = 0x012000
IN_WR_NORM_W = 0x012100
IN_WR_WRITE_LOGIT = 0x014000
IN_WR_RET_LOGIT = 0x014100
IN_WR_UPD = 0x015000

IN_AR_PART0 = 0x020000
IN_AR_PART1 = 0x024000
IN_AR_ACC = 0x028000
IN_ARWW_STREAMS = 0x030000

IN_GDP_Q = 0x040000
IN_GDP_K = 0x046000
IN_GDP_V = 0x058000
IN_GDP_GATE = 0x061000
IN_GDP_DECAY = 0x064000
IN_GDP_BETA = 0x064100
IN_GDP_QW = 0x065000
IN_GDP_KW = 0x068000
IN_GDP_VW = 0x071000
IN_GDP_QST = 0x076000
IN_GDP_KST = 0x07B000
IN_GDP_VST = 0x089000
IN_GDP_ALOG = 0x090000
IN_GDP_DTB = 0x090100
IN_GDP_ONORM = 0x090200
IN_GDP_SMAT = 0x091000

IN_DSA_K = 0x100000
IN_DSA_V = 0x100400
IN_DSA_KIDX = 0x100800
IN_DSA_KIDX_W = 0x100A00
IN_DSA_KIDX_B = 0x100B00
IN_DSA_QIN = 0x101000
IN_DSA_QLN_W = 0x104000
IN_DSA_QLN_B = 0x106000

IN_MQA_QIDX = 0x110000
IN_MQA_WIDX = 0x110800
IN_MQA_Q = 0x111000
IN_MQA_KIDX_C = 0x114000
IN_MQA_KIDX_S = 0x172000
IN_MQA_K_C = 0x175000
IN_MQA_K_S = 0x231000
IN_MQA_V_C = 0x234000
IN_MQA_V_S = 0x2F0000

IN_RT_LOGITS = 0x300000
IN_RT_BIASES = 0x304000
IN_DSA_MID_QIDX = 0x310000
IN_DSA_MID_WIDX = 0x312000
IN_DSA_BIG_QIDX = 0x313000
IN_DSA_BIG_WIDX = 0x315000
IN_DSA_BIG_KIDX_C = 0x316000
IN_DSA_BIG_KIDX_S = 0x1318000

# Output offsets (must match test_nonlin_kernels.asm)
OUT_WR_F32 = 0x000000
OUT_WR_BF16 = 0x006000
OUT_WR_STREAMS = 0x009000
OUT_AR_TP1 = 0x01B000
OUT_AR_TP2_G0 = 0x01F000
OUT_AR_TP2_G1 = 0x023000
OUT_AR_ACC = 0x027000
OUT_ARWW_S0 = 0x02A000
OUT_ARWW_S1 = 0x033000
OUT_ARWW_EX0 = 0x03C000
OUT_ARWW_EX1 = 0x03D000
OUT_AR_STATUS = 0x03E000

OUT_GDP_Y = 0x040000
OUT_GDP_SMAT = 0x043000
OUT_GDP_QST = 0x0A3000
OUT_GDP_KST = 0x0A8000
OUT_GDP_VST = 0x0B6000
OUT_GDP_SNAPS = 0x0BD000

OUT_KV_KC = 0x240000
OUT_KV_KS = 0x240100
OUT_KV_VC = 0x240200
OUT_KV_VS = 0x240300
OUT_KV_KIC = 0x240400
OUT_KV_KIS = 0x240500
OUT_KV_QLN = 0x241000

OUT_IDX_SCORES = 0x244000
OUT_IDX_TOPK = 0x247000
OUT_MQA_SPARSE = 0x249000
OUT_MQA_DENSE = 0x24B000

OUT_RT_IDS_TP1 = 0x250000
OUT_RT_W_TP1 = 0x250200
OUT_RT_UID_TP1 = 0x250400
OUT_RT_UMK_TP1 = 0x250600
OUT_RT_USL_TP1 = 0x250800
OUT_RT_UID_R0 = 0x251000
OUT_RT_UMK_R0 = 0x251200
OUT_RT_USL_R0 = 0x251400
OUT_RT_UID_R1 = 0x252000
OUT_RT_UMK_R1 = 0x252200
OUT_RT_USL_R1 = 0x252400

OUT_TIMINGS_NS = 0x260000
OUT_META_NGPU = 0x260100
OUT_IDX_MID_B1_SC = 0x270000
OUT_IDX_MID_B1_TK = 0x279000
OUT_IDX_MID_B4_SC = 0x27B000
OUT_IDX_MID_B4_TK = 0x29F000
OUT_IDX_BIG_B1_SC = 0x2A7000
OUT_IDX_BIG_B1_TK = 0x328000
OUT_IDX_BIG_B4_SC = 0x32A000
OUT_IDX_BIG_B4_TK = 0x52B000


def f32_to_bf16_u16(x: np.ndarray) -> np.ndarray:
    u = np.asarray(x, dtype=np.float32).view(np.uint32)
    nan_mask = np.isnan(x)
    bias = ((u >> 16) & np.uint32(1)) + np.uint32(0x7FFF)
    out = ((u + bias) >> 16).astype(np.uint16)
    out = np.where(nan_mask, np.uint16(0x7FC0), out)
    return out


def bf16_u16_to_f32(h: np.ndarray) -> np.ndarray:
    return (h.astype(np.uint32) << np.uint32(16)).view(np.float32)


def bf16r(x: np.ndarray) -> np.ndarray:
    return bf16_u16_to_f32(f32_to_bf16_u16(x))


def sigmoid(x: np.ndarray) -> np.ndarray:
    x64 = x.astype(np.float64)
    return (1.0 / (1.0 + np.exp(-x64))).astype(np.float32)


def silu(x: np.ndarray) -> np.ndarray:
    return (x * sigmoid(x)).astype(np.float32)


def f32_to_fp8_e4m3(v: np.ndarray) -> np.ndarray:
    """Bit-exact OCP FP8 E4M3FN encoder matching common.hpp."""
    v = np.asarray(v, dtype=np.float32)
    u = v.view(np.uint32)
    sign = (u >> np.uint32(24)) & np.uint32(0x80)
    mag = u & np.uint32(0x7FFFFFFF)
    is_nan = mag > np.uint32(0x7F800000)
    qn = (mag + np.uint32(0x7FFFF) + ((mag >> np.uint32(20)) & np.uint32(1))) >> np.uint32(20)
    en = (qn >> np.uint32(3)).astype(np.int64) - 120
    cn = np.where(en >= 0, (np.maximum(en, 0).astype(np.uint32) << np.uint32(3)) | (qn & np.uint32(7)), np.uint32(0))
    cn = np.minimum(cn, np.uint32(0x7E))
    a = mag.view(np.float32)
    rsub = np.rint(a * np.float32(512.0)).astype(np.int64)
    cb = np.minimum(np.maximum(rsub, 0).astype(np.uint32), np.uint32(8))
    code = np.where(mag < np.uint32(0x3C800000), cb, cn)
    return np.where(is_nan, np.uint8(0x7F), (sign | code).astype(np.uint8))


def fp8_e4m3_to_f32(c: np.ndarray) -> np.ndarray:
    """Bit-exact OCP FP8 E4M3FN decoder matching common.hpp."""
    ci = np.asarray(c, dtype=np.uint8).astype(np.uint32)
    s = (ci & np.uint32(0x80)) << np.uint32(24)
    mag = ci & np.uint32(0x7F)
    norm_bits = (mag + np.uint32(960)) << np.uint32(20)
    sub_f = (np.uint32(0x46800000) | mag).view(np.float32) - np.float32(16384.0)
    sub_bits = sub_f.view(np.uint32)
    mag_bits = np.where(mag < np.uint32(8), sub_bits, norm_bits)
    bits = np.where(mag == np.uint32(0x7F), np.uint32(0x7FC00000), s | mag_bits)
    return bits.view(np.float32)


def float_sort_key(x: np.ndarray) -> np.ndarray:
    """Order-preserving IEEE-754 f32 -> u32 sort key matching FLOAT_SORT_KEY."""
    u = np.asarray(x, dtype=np.float32).view(np.uint32)
    mask = np.where((u & np.uint32(0x80000000)) != 0, np.uint32(0xFFFFFFFF), np.uint32(0x80000000))
    return u ^ mask


def dsa_indexer_scores_ref(
    q_idx: np.ndarray, w_idx: np.ndarray, kidx_c: np.ndarray, kidx_s: np.ndarray, use_bf16_q: bool
) -> np.ndarray:
    """Reference Lightning Indexer scores for single token (q_idx[4,128], w_idx[4])."""
    q_use = bf16r(q_idx) if use_bf16_q else q_idx
    k_f = fp8_e4m3_to_f32(kidx_c)
    dots = k_f.astype(np.float64) @ q_use.astype(np.float64).T
    w_scale = np.float32(1.0 / (4.0 * math.sqrt(128.0)))
    ws = (w_idx.astype(np.float32) * w_scale).astype(np.float64)
    raw = np.sum(np.maximum(dots, 0.0) * ws[None, :], axis=1)
    return (raw * kidx_s.astype(np.float64)).astype(np.float32)


def make_inputs():
    rng = np.random.default_rng(20261220)
    d = {}
    # 1. Wide-residual
    d["wr_streams"] = rng.normal(0.0, 0.5, size=(2, 3, 3072)).astype(np.float32)
    d["wr_read_logit"] = f32_to_bf16_u16(np.array([-0.7, 0.25, 1.3], dtype=np.float32))
    d["wr_norm_w"] = f32_to_bf16_u16(rng.uniform(0.5, 1.5, size=(3072,)).astype(np.float32))
    d["wr_write_logit"] = f32_to_bf16_u16(np.array([0.4, -1.1, 0.9], dtype=np.float32))
    d["wr_ret_logit"] = f32_to_bf16_u16(np.array([-0.5, 0.8, 2.0], dtype=np.float32))
    d["wr_upd"] = rng.normal(0.0, 0.3, size=(2, 3072)).astype(np.float32)

    # 2 & 3. AllReduce + Fused AR+wideWrite
    p0 = rng.normal(0.0, 1.0, size=(3840,)).astype(np.float32)
    p1 = rng.normal(0.0, 1.0, size=(3840,)).astype(np.float32)
    # Inject exact -0.0f sentinels to stress canonicalization
    p0[0] = np.float32(-0.0)
    p0[127] = np.float32(-0.0)
    p1[3072] = np.float32(-0.0)
    p1[3839] = np.float32(-0.0)
    d["ar_part0"] = p0
    d["ar_part1"] = p1
    d["ar_acc"] = rng.normal(0.0, 0.5, size=(3072,)).astype(np.float32)
    d["arww_streams"] = rng.normal(0.0, 0.5, size=(3, 3072)).astype(np.float32)

    # 4. GDP-3 (H=12, B=4)
    d["gdp_q"] = rng.normal(0.0, 0.4, size=(4, 12, 128)).astype(np.float32)
    d["gdp_k"] = rng.normal(0.0, 0.4, size=(4, 12, 3, 128)).astype(np.float32)
    d["gdp_v"] = rng.normal(0.0, 0.4, size=(4, 12, 3, 64)).astype(np.float32)
    d["gdp_gate"] = rng.normal(0.0, 0.6, size=(4, 12, 64)).astype(np.float32)
    # Mix normal and >20.0 decay logits to test both softplus branches
    dec = rng.normal(-1.0, 2.0, size=(4, 12)).astype(np.float32)
    dec[0, 0] = 25.0
    dec[2, 5] = -15.0
    d["gdp_decay"] = dec
    d["gdp_beta"] = rng.normal(0.0, 1.0, size=(4, 12, 3)).astype(np.float32)
    d["gdp_qw"] = f32_to_bf16_u16(rng.normal(0.0, 0.3, size=(12, 128, 4)).astype(np.float32))
    d["gdp_kw"] = f32_to_bf16_u16(rng.normal(0.0, 0.3, size=(12, 3, 128, 4)).astype(np.float32))
    d["gdp_vw"] = f32_to_bf16_u16(rng.normal(0.0, 0.3, size=(12, 3, 64, 4)).astype(np.float32))
    d["gdp_qst"] = rng.normal(0.0, 0.2, size=(12, 128, 3)).astype(np.float32)
    d["gdp_kst"] = rng.normal(0.0, 0.2, size=(12, 3, 128, 3)).astype(np.float32)
    d["gdp_vst"] = rng.normal(0.0, 0.2, size=(12, 3, 64, 3)).astype(np.float32)
    d["gdp_alog"] = f32_to_bf16_u16(rng.uniform(-3.0, -0.2, size=(12,)).astype(np.float32))
    d["gdp_dtb"] = f32_to_bf16_u16(rng.uniform(-1.0, 1.0, size=(12,)).astype(np.float32))
    d["gdp_onorm"] = f32_to_bf16_u16(rng.uniform(0.5, 1.5, size=(12, 64)).astype(np.float32))
    d["gdp_smat"] = rng.normal(0.0, 0.1, size=(12, 128, 64)).astype(np.float32)

    # 5. DSA KV+Idx cache write + LayerNorms
    dk = rng.normal(0.0, 1.5, size=(256,)).astype(np.float32)
    dk[0] = 0.0
    dk[1] = 1e-4  # subnormal after scale
    dk[2] = -1e-4
    d["dsa_k"] = dk
    d["dsa_v"] = rng.normal(0.0, 0.8, size=(256,)).astype(np.float32)
    d["dsa_kidx"] = rng.normal(0.2, 1.1, size=(128,)).astype(np.float32)
    d["dsa_kidx_w"] = f32_to_bf16_u16(rng.uniform(0.5, 1.5, size=(128,)).astype(np.float32))
    d["dsa_kidx_b"] = f32_to_bf16_u16(rng.normal(0.0, 0.2, size=(128,)).astype(np.float32))
    d["dsa_qin"] = rng.normal(-0.3, 1.2, size=(3072,)).astype(np.float32)
    d["dsa_qln_w"] = f32_to_bf16_u16(rng.uniform(0.5, 1.5, size=(3072,)).astype(np.float32))
    d["dsa_qln_b"] = f32_to_bf16_u16(rng.normal(0.0, 0.2, size=(3072,)).astype(np.float32))

    # 6 & 7. DSA Indexer Score+TopK (seq_len=3000) & Sparse MQA (n_heads=8)
    seq_len = 3000
    d["mqa_qidx"] = rng.normal(0.0, 0.6, size=(4, 128)).astype(np.float32)
    d["mqa_widx"] = np.array([1.2, 0.8, 1.5, 0.6], dtype=np.float32)
    d["mqa_q"] = rng.normal(0.0, 0.5, size=(8, 256)).astype(np.float32)

    kidx_raw = rng.normal(0.0, 0.6, size=(seq_len, 128)).astype(np.float32)
    kidx_amax = np.max(np.abs(kidx_raw), axis=1)
    kidx_s = np.where(kidx_amax > 0, kidx_amax / 448.0, 1.0).astype(np.float32)
    kidx_c = f32_to_fp8_e4m3(np.clip(kidx_raw / kidx_s[:, None], -448.0, 448.0))
    d["mqa_kidx_c"] = kidx_c
    d["mqa_kidx_s"] = kidx_s

    k_raw = rng.normal(0.0, 0.6, size=(seq_len, 256)).astype(np.float32)
    k_amax = np.max(np.abs(k_raw), axis=1)
    k_s = np.where(k_amax > 0, k_amax / 448.0, 1.0).astype(np.float32)
    k_c = f32_to_fp8_e4m3(np.clip(k_raw / k_s[:, None], -448.0, 448.0))
    d["mqa_k_c"] = k_c
    d["mqa_k_s"] = k_s

    v_raw = rng.normal(0.0, 0.6, size=(seq_len, 256)).astype(np.float32)
    v_amax = np.max(np.abs(v_raw), axis=1)
    v_s = np.where(v_amax > 0, v_amax / 448.0, 1.0).astype(np.float32)
    v_c = f32_to_fp8_e4m3(np.clip(v_raw / v_s[:, None], -448.0, 448.0))
    d["mqa_v_c"] = v_c
    d["mqa_v_s"] = v_s

    # 8. Router Top-10 of 512 (B=8) with deliberate EXACT ties across lanes & within lanes
    logits = rng.normal(0.0, 1.5, size=(8, 512)).astype(np.float32)
    biases = rng.normal(0.0, 0.1, size=(512,)).astype(np.float32)
    # Token 0: create 4-way exact tie for top slots across lanes 3, 17, 35, 290
    for e in (3, 17, 35, 290, 500):
        logits[0, e] = 4.0
        biases[e] = 0.5
    # Token 1: create exact tie within same lane (5, 37, 69)
    for e in (5, 37, 69):
        logits[1, e] = 3.5
        biases[e] = 0.25
    d["rt_logits"] = logits
    d["rt_biases"] = biases

    # 6B..6E. >8192 Lightning Indexer (BF16-WMMA Mode 0 + Modes 1..4) for B=1 and B=4
    # Mix positive & negative weights to stress both IEEE-754 sign halves of FLOAT_SORT_KEY.
    q_mid = rng.normal(0.0, 0.6, size=(4, 4, 128)).astype(np.float32)
    w_mid = np.array(
        [
            [1.2, 0.8, 1.5, 0.6],
            [0.9, 1.4, 0.7, 1.1],
            [1.3, -0.5, 0.9, 1.2],
            [0.7, 1.0, 1.6, 0.5],
        ],
        dtype=np.float32,
    )
    q_big = rng.normal(0.0, 0.6, size=(4, 4, 128)).astype(np.float32)
    w_big = np.array(
        [
            [1.1, 0.9, 1.3, 0.7],
            [1.5, -0.4, 0.8, 1.0],
            [0.8, 1.2, 1.4, 0.6],
            [1.0, 0.7, 1.1, 1.5],
        ],
        dtype=np.float32,
    )

    # Generate FP8 K_idx directly in quantized code space for fast deterministic generation.
    # Avoid 0x7F/0xFF (FP8 NaN) while covering subnormals, zeros, and full normal dynamic range.
    raw_codes = rng.integers(0, 127, size=(DSA_BIG_S, 128), dtype=np.uint8)
    raw_signs = rng.integers(0, 2, size=(DSA_BIG_S, 128), dtype=np.uint8) << np.uint8(7)
    big_kidx_c = (raw_codes | raw_signs).astype(np.uint8)
    # Clamp exponent distribution to realistic magnitudes (bias around normal range)
    exp_mask = (big_kidx_c & np.uint8(0x78)) >> np.uint8(3)
    big_kidx_c = np.where(exp_mask > 11, (big_kidx_c & np.uint8(0x87)) | np.uint8(9 << 3), big_kidx_c).astype(np.uint8)
    # Explicitly inject all FP8 subnormals (0x00..0x07, 0x80..0x87) & max normals (0x7E, 0xFE) in row 0
    edge_codes = np.array(list(range(0x08)) + list(range(0x80, 0x88)) + [0x7E, 0xFE, 0x38, 0xB8], dtype=np.uint8)
    big_kidx_c[0, : len(edge_codes)] = edge_codes
    big_kidx_s = rng.uniform(0.002, 0.025, size=(DSA_BIG_S,)).astype(np.float32)

    # Inject boundary tie cluster 1 across WGs 0..62 within 0..9009 (right at S=9013 top-2048 cutoff)
    sc_mid0 = dsa_indexer_scores_ref(q_mid[0], w_mid[0], big_kidx_c[: DSA_MID_S - 3], big_kidx_s[: DSA_MID_S - 3], True)
    p_tie_mid = int(np.argsort(sc_mid0)[::-1][2047])
    tie_mid_pos = np.arange(50, DSA_MID_S - 60, 41)
    big_kidx_c[tie_mid_pos] = big_kidx_c[p_tie_mid]
    big_kidx_s[tie_mid_pos] = big_kidx_s[p_tie_mid]

    # Inject boundary tie cluster 2 across WGs 4..63 within 9100..130900 (right at S=131109 top-2048 cutoff)
    sc_big0 = dsa_indexer_scores_ref(q_big[0], w_big[0], big_kidx_c[: DSA_BIG_S - 3], big_kidx_s[: DSA_BIG_S - 3], True)
    p_tie_big = int(np.argsort(sc_big0)[::-1][2047])
    tie_big_pos = np.arange(9100, DSA_BIG_S - 200, 409)
    big_kidx_c[tie_big_pos] = big_kidx_c[p_tie_big]
    big_kidx_s[tie_big_pos] = big_kidx_s[p_tie_big]

    # Inject high-score causal boundary spikes at positions [S-3, S-2, S-1] for both S=9013 and S=131109.
    # For B=4 (start_pos = S-4), token b sees 0..S-4+b, so any causal leak immediately selects a spike.
    def make_spike_row(q_batch: np.ndarray, w_batch: np.ndarray):
        v = np.zeros(128, dtype=np.float64)
        for b in range(4):
            for h in range(4):
                if w_batch[b, h] > 0:
                    v += q_batch[b, h].astype(np.float64)
        v = v / (np.max(np.abs(v)) + 1e-6) * 400.0
        return f32_to_fp8_e4m3(v.astype(np.float32)), np.float32(1.0)

    mid_sp_c, mid_sp_s = make_spike_row(q_mid, w_mid)
    for p in (DSA_MID_S - 3, DSA_MID_S - 2, DSA_MID_S - 1):
        big_kidx_c[p] = mid_sp_c
        big_kidx_s[p] = mid_sp_s
    big_sp_c, big_sp_s = make_spike_row(q_big, w_big)
    for p in (DSA_BIG_S - 3, DSA_BIG_S - 2, DSA_BIG_S - 1):
        big_kidx_c[p] = big_sp_c
        big_kidx_s[p] = big_sp_s

    d["dsa_mid_qidx"] = q_mid
    d["dsa_mid_widx"] = w_mid
    d["dsa_big_qidx"] = q_big
    d["dsa_big_widx"] = w_big
    d["dsa_big_kidx_c"] = big_kidx_c
    d["dsa_big_kidx_s"] = big_kidx_s
    return d


def put(buf: bytearray, off: int, arr: np.ndarray):
    raw = np.ascontiguousarray(arr).tobytes()
    buf[off : off + len(raw)] = raw


def gen(out_dir: Path):
    d = make_inputs()
    buf = bytearray(IN_SIZE)
    put(buf, IN_WR_STREAMS, d["wr_streams"])
    put(buf, IN_WR_READ_LOGIT, d["wr_read_logit"])
    put(buf, IN_WR_NORM_W, d["wr_norm_w"])
    put(buf, IN_WR_WRITE_LOGIT, d["wr_write_logit"])
    put(buf, IN_WR_RET_LOGIT, d["wr_ret_logit"])
    put(buf, IN_WR_UPD, d["wr_upd"])

    put(buf, IN_AR_PART0, d["ar_part0"])
    put(buf, IN_AR_PART1, d["ar_part1"])
    put(buf, IN_AR_ACC, d["ar_acc"])
    put(buf, IN_ARWW_STREAMS, d["arww_streams"])

    put(buf, IN_GDP_Q, d["gdp_q"])
    put(buf, IN_GDP_K, d["gdp_k"])
    put(buf, IN_GDP_V, d["gdp_v"])
    put(buf, IN_GDP_GATE, d["gdp_gate"])
    put(buf, IN_GDP_DECAY, d["gdp_decay"])
    put(buf, IN_GDP_BETA, d["gdp_beta"])
    put(buf, IN_GDP_QW, d["gdp_qw"])
    put(buf, IN_GDP_KW, d["gdp_kw"])
    put(buf, IN_GDP_VW, d["gdp_vw"])
    put(buf, IN_GDP_QST, d["gdp_qst"])
    put(buf, IN_GDP_KST, d["gdp_kst"])
    put(buf, IN_GDP_VST, d["gdp_vst"])
    put(buf, IN_GDP_ALOG, d["gdp_alog"])
    put(buf, IN_GDP_DTB, d["gdp_dtb"])
    put(buf, IN_GDP_ONORM, d["gdp_onorm"])
    put(buf, IN_GDP_SMAT, d["gdp_smat"])

    put(buf, IN_DSA_K, d["dsa_k"])
    put(buf, IN_DSA_V, d["dsa_v"])
    put(buf, IN_DSA_KIDX, d["dsa_kidx"])
    put(buf, IN_DSA_KIDX_W, d["dsa_kidx_w"])
    put(buf, IN_DSA_KIDX_B, d["dsa_kidx_b"])
    put(buf, IN_DSA_QIN, d["dsa_qin"])
    put(buf, IN_DSA_QLN_W, d["dsa_qln_w"])
    put(buf, IN_DSA_QLN_B, d["dsa_qln_b"])

    put(buf, IN_MQA_QIDX, d["mqa_qidx"])
    put(buf, IN_MQA_WIDX, d["mqa_widx"])
    put(buf, IN_MQA_Q, d["mqa_q"])
    put(buf, IN_MQA_KIDX_C, d["mqa_kidx_c"])
    put(buf, IN_MQA_KIDX_S, d["mqa_kidx_s"])
    put(buf, IN_MQA_K_C, d["mqa_k_c"])
    put(buf, IN_MQA_K_S, d["mqa_k_s"])
    put(buf, IN_MQA_V_C, d["mqa_v_c"])
    put(buf, IN_MQA_V_S, d["mqa_v_s"])

    put(buf, IN_RT_LOGITS, d["rt_logits"])
    put(buf, IN_RT_BIASES, d["rt_biases"])
    put(buf, IN_DSA_MID_QIDX, d["dsa_mid_qidx"])
    put(buf, IN_DSA_MID_WIDX, d["dsa_mid_widx"])
    put(buf, IN_DSA_BIG_QIDX, d["dsa_big_qidx"])
    put(buf, IN_DSA_BIG_WIDX, d["dsa_big_widx"])
    put(buf, IN_DSA_BIG_KIDX_C, d["dsa_big_kidx_c"])
    put(buf, IN_DSA_BIG_KIDX_S, d["dsa_big_kidx_s"])

    out_dir.mkdir(parents=True, exist_ok=True)
    (out_dir / "nonlin_in.bin").write_bytes(buf)
    print(f"Generated {out_dir / 'nonlin_in.bin'} ({len(buf)} bytes)")


def get(raw: bytes, off: int, shape, dtype) -> np.ndarray:
    n = int(np.prod(shape))
    return np.frombuffer(raw, dtype=dtype, count=n, offset=off).reshape(shape).copy()


def check_err(name: str, got: np.ndarray, ref: np.ndarray, tol: float) -> bool:
    diff = np.abs(got.astype(np.float64) - ref.astype(np.float64))
    max_abs = float(np.max(diff))
    rms = float(np.sqrt(np.mean(diff * diff)))
    ok = max_abs <= tol and np.all(np.isfinite(got))
    status = "PASS" if ok else "FAIL"
    print(f"  [{status}] {name:34s} max_abs={max_abs:.3e}  rms={rms:.3e}  (tol={tol:.1e})")
    return ok


def check(out_dir: Path):
    d = make_inputs()
    raw = (out_dir / "nonlin_out.bin").read_bytes()
    assert len(raw) == OUT_SIZE, f"Expected {OUT_SIZE}, got {len(raw)}"
    ngpu = int(get(raw, OUT_META_NGPU, (1,), np.uint32)[0])
    print(f"Detected ngpu={ngpu} in nonlin_out.bin")
    all_ok = True

    print("\n=== 1. k_m5_wide_rw (wideReadNorm + wideWrite, rows=2) ===")
    f_rd = sigmoid(bf16_u16_to_f32(d["wr_read_logit"]))
    nw = bf16_u16_to_f32(d["wr_norm_w"])
    ref_wr_f32 = np.zeros((2, 3072), dtype=np.float32)
    for r in range(2):
        mix = bf16r(np.sum(f_rd[:, None] * d["wr_streams"][r], axis=0))
        inv = 1.0 / np.sqrt(np.mean(mix.astype(np.float64) ** 2) + 1e-5)
        ref_wr_f32[r] = (mix * inv * nw).astype(np.float32)
    ref_wr_bf16 = f32_to_bf16_u16(ref_wr_f32)

    got_wr_f32 = get(raw, OUT_WR_F32, (2, 3072), np.float32)
    got_wr_bf16 = get(raw, OUT_WR_BF16, (2, 3072), np.uint16)
    all_ok &= check_err("wideReadNorm F32", got_wr_f32, ref_wr_f32, 1e-5)
    bf16_diff = int(np.sum(got_wr_bf16 != ref_wr_bf16))
    bf16_fdiff = np.max(np.abs(bf16_u16_to_f32(got_wr_bf16) - bf16_u16_to_f32(ref_wr_bf16)))
    ok_bf = bf16_fdiff <= 1e-2 and bf16_diff <= 4
    print(
        f"  [{'PASS' if ok_bf else 'FAIL'}] {'wideReadNorm BF16':34s} diff_u16={bf16_diff}/6144  max_f32={bf16_fdiff:.3e}"
    )
    all_ok &= ok_bf

    w_wr = 2.0 * sigmoid(bf16_u16_to_f32(d["wr_write_logit"]))
    ret_wr = 1.0 - 0.1 * sigmoid(-bf16_u16_to_f32(d["wr_ret_logit"]))
    ref_S = d["wr_streams"] * ret_wr[None, :, None] + d["wr_upd"][:, None, :] * w_wr[None, :, None]
    got_S = get(raw, OUT_WR_STREAMS, (2, 3, 3072), np.float32)
    all_ok &= check_err("wideWrite S[2,3,3072]", got_S, ref_S, 1e-5)

    print("\n=== 2. k_m5_ar_pair (TP=1 & TP=2, H=3840 Pair AR & H=3072 Acc) ===")
    got_ar_tp1 = get(raw, OUT_AR_TP1, (3840,), np.float32)
    all_ok &= check_err("AR TP=1 H=3840 pass-through", got_ar_tp1, d["ar_part0"], 0.0)
    if ngpu >= 2:
        got_ar_g0 = get(raw, OUT_AR_TP2_G0, (3840,), np.float32)
        got_ar_g1 = get(raw, OUT_AR_TP2_G1, (3840,), np.float32)
        got_ar_acc = get(raw, OUT_AR_ACC, (3072,), np.float32)
        got_status = get(raw, OUT_AR_STATUS, (8,), np.uint32)
        ref_sum = (d["ar_part0"] + d["ar_part1"]).astype(np.float32)
        ref_acc = (d["ar_acc"] + d["ar_part0"][:3072] + d["ar_part1"][:3072]).astype(np.float32)
        all_ok &= check_err("AR TP=2 H=3840 GPU0", got_ar_g0, ref_sum, 1e-6)
        bit_eq_ar = bool(np.array_equal(got_ar_g0.view(np.uint32), got_ar_g1.view(np.uint32)))
        print(f"  [{'PASS' if bit_eq_ar else 'FAIL'}] {'AR TP=2 GPU0==GPU1 bit-exact':34s} equal={bit_eq_ar}")
        all_ok &= bit_eq_ar
        all_ok &= check_err("AR TP=2 H=3072 accumulate", got_ar_acc, ref_acc, 1e-6)
        st_ok = bool(np.all(got_status == 0))
        print(f"  [{'PASS' if st_ok else 'FAIL'}] {'Lamport status==0 (0 timeouts)':34s} status={got_status.tolist()}")
        all_ok &= st_ok

        print("\n=== 3. k_m5_ar_wide_write (Bonus Fused TP=2 Pair AR + wideWrite + tail 768) ===")
        ref_arww_S = d["arww_streams"] * ret_wr[:, None] + ref_sum[:3072][None, :] * w_wr[:, None]
        ref_arww_ex = ref_sum[3072:]
        got_s0 = get(raw, OUT_ARWW_S0, (3, 3072), np.float32)
        got_s1 = get(raw, OUT_ARWW_S1, (3, 3072), np.float32)
        got_ex0 = get(raw, OUT_ARWW_EX0, (768,), np.float32)
        got_ex1 = get(raw, OUT_ARWW_EX1, (768,), np.float32)
        all_ok &= check_err("AR+wideWrite S[3,3072] GPU0", got_s0, ref_arww_S, 1e-5)
        all_ok &= check_err("AR+wideWrite tail[768] GPU0", got_ex0, ref_arww_ex, 1e-6)
        bit_eq_ww = bool(
            np.array_equal(got_s0.view(np.uint32), got_s1.view(np.uint32))
            and np.array_equal(got_ex0.view(np.uint32), got_ex1.view(np.uint32))
        )
        print(f"  [{'PASS' if bit_eq_ww else 'FAIL'}] {'AR+wideWrite GPU0==GPU1 bit-exact':34s} equal={bit_eq_ww}")
        all_ok &= bit_eq_ww
    else:
        print("  [SKIP] TP=2 Lamport AR & AR+wideWrite (ngpu=1)")

    print("\n=== 4. k_m5_gdp3_step (H=12, B=4 MTP3 + per-step snapshots) ===")
    S = d["gdp_smat"].astype(np.float64).copy()
    qst = d["gdp_qst"].astype(np.float64).copy()
    kst = d["gdp_kst"].astype(np.float64).copy()
    vst = d["gdp_vst"].astype(np.float64).copy()
    qw = bf16_u16_to_f32(d["gdp_qw"]).astype(np.float64)
    kw = bf16_u16_to_f32(d["gdp_kw"]).astype(np.float64)
    vw = bf16_u16_to_f32(d["gdp_vw"]).astype(np.float64)
    alog = bf16_u16_to_f32(d["gdp_alog"]).astype(np.float64)
    dtb = bf16_u16_to_f32(d["gdp_dtb"]).astype(np.float64)
    onorm = bf16_u16_to_f32(d["gdp_onorm"]).astype(np.float64)
    ref_y = np.zeros((4, 12, 64), dtype=np.float64)
    ref_snaps = np.zeros((4, 12, 128, 64), dtype=np.float64)

    for r in range(4):
        # Conv1D + SiLU on Q, K, V
        xq = d["gdp_q"][r].astype(np.float64)
        q_acc = qst[..., 0] * qw[..., 0] + qst[..., 1] * qw[..., 1] + qst[..., 2] * qw[..., 2] + xq * qw[..., 3]
        qst[..., 0] = qst[..., 1]
        qst[..., 1] = qst[..., 2]
        qst[..., 2] = xq
        q_act = q_acc / (1.0 + np.exp(-q_acc))
        q_hat = q_act / np.sqrt(np.sum(q_act**2, axis=-1, keepdims=True) + 1e-6) * (1.0 / math.sqrt(128.0))

        xk = d["gdp_k"][r].astype(np.float64)
        k_acc = kst[..., 0] * kw[..., 0] + kst[..., 1] * kw[..., 1] + kst[..., 2] * kw[..., 2] + xk * kw[..., 3]
        kst[..., 0] = kst[..., 1]
        kst[..., 1] = kst[..., 2]
        kst[..., 2] = xk
        k_act = k_acc / (1.0 + np.exp(-k_acc))
        k_hat = k_act / np.sqrt(np.sum(k_act**2, axis=-1, keepdims=True) + 1e-6)

        xv = d["gdp_v"][r].astype(np.float64)
        v_acc = vst[..., 0] * vw[..., 0] + vst[..., 1] * vw[..., 1] + vst[..., 2] * vw[..., 2] + xv * vw[..., 3]
        vst[..., 0] = vst[..., 1]
        vst[..., 1] = vst[..., 2]
        vst[..., 2] = xv
        v_act = v_acc / (1.0 + np.exp(-v_acc))

        # Decay
        xd = d["gdp_decay"][r].astype(np.float64) + dtb
        sp = np.where(xd > 20.0, xd, np.log1p(np.exp(np.minimum(xd, 20.0))))
        g = np.maximum(-np.exp(alog) * sp, -1e30)
        decay = np.exp(g)
        S *= decay[:, None, None]

        # Sequential rank-3 Householder
        beta = 1.0 / (1.0 + np.exp(-d["gdp_beta"][r].astype(np.float64)))
        for u in range(3):
            ku = k_hat[:, u, :]  # [12, 128]
            vu = v_act[:, u, :]  # [12, 64]
            pred = np.einsum("hkv,hk->hv", S, ku)
            delta = beta[:, u, None] * (vu - pred)
            S += ku[:, :, None] * delta[:, None, :]

        # Output read + gated RMSNorm
        y_raw = np.einsum("hkv,hk->hv", S, q_hat)
        gt = d["gdp_gate"][r].astype(np.float64)
        z = y_raw * (gt / (1.0 + np.exp(-gt)))
        inv_rms = 1.0 / np.sqrt(np.mean(z**2, axis=-1, keepdims=True) + 1e-5)
        ref_y[r] = z * inv_rms * onorm
        ref_snaps[r] = S

    all_ok &= check_err("GDP-3 out[4,12,64]", get(raw, OUT_GDP_Y, (4, 12, 64), np.float32), ref_y, 2e-5)
    all_ok &= check_err("GDP-3 final S_mat[12,128,64]", get(raw, OUT_GDP_SMAT, (12, 128, 64), np.float32), S, 2e-5)
    all_ok &= check_err(
        "GDP-3 snap_S[3,12,128,64]",
        get(raw, OUT_GDP_SNAPS, (4, 12, 128, 64), np.float32)[:3],
        ref_snaps[:3],
        2e-5,
    )
    all_ok &= check_err("GDP-3 q_conv_st", get(raw, OUT_GDP_QST, (12, 128, 3), np.float32), qst, 1e-6)
    all_ok &= check_err("GDP-3 k_conv_st", get(raw, OUT_GDP_KST, (12, 3, 128, 3), np.float32), kst, 1e-6)
    all_ok &= check_err("GDP-3 v_conv_st", get(raw, OUT_GDP_VST, (12, 3, 64, 3), np.float32), vst, 1e-6)

    print("\n=== 5. k_m5_dsa_kv_idx (FP8 KV+Idx Cache Write + 2x LayerNorm) ===")

    def ref_fp8_quant(vec):
        amax = float(np.max(np.abs(vec)))
        sc = np.float32(amax / 448.0 if amax > 0.0 else 1.0)
        q = f32_to_fp8_e4m3(np.clip((vec / sc).astype(np.float32), -448.0, 448.0))
        return q, sc

    def ref_ln(x, w_u16, b_u16, eps=1e-6):
        x64 = x.astype(np.float64)
        m = np.mean(x64)
        v = np.mean((x64 - m) ** 2)
        y = (x64 - m) / np.sqrt(v + eps) * bf16_u16_to_f32(w_u16) + bf16_u16_to_f32(b_u16)
        return y.astype(np.float32)

    ref_kc, ref_ks = ref_fp8_quant(d["dsa_k"])
    ref_vc, ref_vs = ref_fp8_quant(d["dsa_v"])
    ref_kidx_ln = ref_ln(d["dsa_kidx"], d["dsa_kidx_w"], d["dsa_kidx_b"])
    ref_kic, ref_kis = ref_fp8_quant(ref_kidx_ln)
    ref_qln = ref_ln(d["dsa_qin"], d["dsa_qln_w"], d["dsa_qln_b"])

    got_kc = get(raw, OUT_KV_KC, (256,), np.uint8)
    got_ks = get(raw, OUT_KV_KS, (1,), np.float32)[0]
    got_vc = get(raw, OUT_KV_VC, (256,), np.uint8)
    got_vs = get(raw, OUT_KV_VS, (1,), np.float32)[0]
    got_kic = get(raw, OUT_KV_KIC, (128,), np.uint8)
    got_kis = get(raw, OUT_KV_KIS, (1,), np.float32)[0]
    got_qln = get(raw, OUT_KV_QLN, (3072,), np.float32)

    all_ok &= check_err("k_cache FP8 dequant", fp8_e4m3_to_f32(got_kc) * got_ks, fp8_e4m3_to_f32(ref_kc) * ref_ks, 1e-4)
    all_ok &= check_err("v_cache FP8 dequant", fp8_e4m3_to_f32(got_vc) * got_vs, fp8_e4m3_to_f32(ref_vc) * ref_vs, 1e-4)
    all_ok &= check_err(
        "k_idx_cache LN+FP8 dequant", fp8_e4m3_to_f32(got_kic) * got_kis, fp8_e4m3_to_f32(ref_kic) * ref_kis, 1e-4
    )
    k_exact = int(np.sum(got_kc == ref_kc))
    v_exact = int(np.sum(got_vc == ref_vc))
    ki_exact = int(np.sum(got_kic == ref_kic))
    print(f"  [INFO] FP8 byte exactness: K={k_exact}/256  V={v_exact}/256  K_idx={ki_exact}/128")
    all_ok &= check_err("q_in[3072] LayerNorm", got_qln, ref_qln, 1e-5)

    print("\n=== 6. k_m5_dsa_score_topk (seq_len=3000 -> top-2048) ===")
    kidx_f = fp8_e4m3_to_f32(d["mqa_kidx_c"]) * d["mqa_kidx_s"][:, None]  # [3000, 128]
    dots = kidx_f.astype(np.float64) @ d["mqa_qidx"].astype(np.float64).T  # [3000, 4]
    ws = d["mqa_widx"].astype(np.float64) / (4.0 * math.sqrt(128.0))
    ref_scores = np.sum(np.maximum(dots, 0.0) * ws[None, :], axis=1).astype(np.float32)

    got_scores = get(raw, OUT_IDX_SCORES, (3000,), np.float32)
    got_topk = get(raw, OUT_IDX_TOPK, (2048,), np.int32)
    all_ok &= check_err("DSA indexer scores[3000]", got_scores, ref_scores, 2e-5)
    uniq_tk = len({int(x) for x in got_topk})
    in_range = bool(np.all((got_topk >= 0) & (got_topk < 3000)))
    # Check 2048th largest score threshold
    sorted_ref = np.sort(ref_scores)[::-1]
    thresh_2048 = sorted_ref[2047]
    min_sel = float(np.min(ref_scores[got_topk]))
    # Allow tiny 20-bit radix bucket tolerance (~0.05% rel) on tie boundary
    topk_ok = (uniq_tk == 2048) and in_range and (min_sel >= thresh_2048 - 1e-3 * max(1.0, abs(thresh_2048)))
    print(
        f"  [{'PASS' if topk_ok else 'FAIL'}] {'DSA top-2048 selection':34s} "
        f"unique={uniq_tk}/2048  min_sel={min_sel:.6f}  true_2048th={thresh_2048:.6f}"
    )
    all_ok &= topk_ok

    print("\n=== 6B..6E. k_m5_dsa_score_topk (>8192 BF16-WMMA Mode 0 + 64-CU Modes 1..4, B=1 & B=4) ===")

    def verify_dsa_wmma(label, sc_off, tk_off, q_batch, w_batch, seq_len_max, B, stride_elems):
        nonlocal all_ok
        start_pos = seq_len_max - B
        got_sc_all = get(raw, sc_off, (B, stride_elems), np.float32)
        got_tk_all = get(raw, tk_off, (B, 2048), np.int32)
        k_c = d["dsa_big_kidx_c"][:seq_len_max]
        k_s = d["dsa_big_kidx_s"][:seq_len_max]
        poison_u32 = np.uint32(0x7149F2CA)
        print(f"  --- {label} (start_pos={start_pos}, max_seq={seq_len_max}, B={B}) ---")
        for b in range(B):
            seq_b = start_pos + b + 1
            got_sc = got_sc_all[b, :seq_b]
            got_tk = got_tk_all[b]
            ref_bf16 = dsa_indexer_scores_ref(q_batch[b], w_batch[b], k_c[:seq_b], k_s[:seq_b], use_bf16_q=True)
            ref_fp32 = dsa_indexer_scores_ref(q_batch[b], w_batch[b], k_c[:seq_b], k_s[:seq_b], use_bf16_q=False)

            diff_bf16 = np.abs(got_sc.astype(np.float64) - ref_bf16.astype(np.float64))
            max_abs_bf16 = float(np.max(diff_bf16))
            max_rel_bf16 = float(np.max(diff_bf16 / np.maximum(np.abs(ref_bf16.astype(np.float64)), 1.0)))
            diff_fp32 = np.abs(got_sc.astype(np.float64) - ref_fp32.astype(np.float64))
            max_abs_fp32 = float(np.max(diff_fp32))
            max_rel_fp32 = float(np.max(diff_fp32 / np.maximum(np.abs(ref_fp32.astype(np.float64)), 1.0)))
            sc_ok = bool(np.all(np.isfinite(got_sc)) and max_rel_bf16 <= 2e-5 and max_rel_fp32 <= 1e-2)

            # Verify future causal slots [seq_b..seq_len_max-1] were never written by Mode 0
            causal_pad_ok = True
            if seq_b < seq_len_max:
                pad_u32 = got_sc_all[b, seq_b:seq_len_max].view(np.uint32)
                causal_pad_ok = bool(np.all(pad_u32 == poison_u32))

            print(
                f"  [{'PASS' if (sc_ok and causal_pad_ok) else 'FAIL'}] b={b} scores[0:{seq_b}]  "
                f"vs_bf16(abs={max_abs_bf16:.3e}, rel={max_rel_bf16:.3e})  "
                f"vs_fp32(abs={max_abs_fp32:.3e}, rel={max_rel_fp32:.3e})  causal_pad={causal_pad_ok}"
            )
            all_ok &= sc_ok and causal_pad_ok

            # Verify all 2048 selected indices: uniqueness, causal bounds, exact 20-bit radix spec, & reference match
            uniq = len({int(x) for x in got_tk})
            in_causal = bool(np.all((got_tk >= 0) & (got_tk < seq_b)))
            sel_set = set(got_tk.tolist())

            if uniq == 2048 and in_causal:
                # Exact 20-bit radix invariant on GPU-computed scores
                hi20 = float_sort_key(got_sc) >> np.uint32(12)
                kth_hi20 = np.sort(hi20)[::-1][2047]
                strict_above = set(np.flatnonzero(hi20 > kth_hi20).tolist())
                strict_ok = strict_above.issubset(sel_set)
                ge_ok = bool(np.all(hi20[got_tk] >= kth_hi20))
                tie_pool = int(np.sum(hi20 == kth_hi20))

                # Compare against exact BF16-WMMA reference and FP32 reference top-2048
                sorted_bf16 = np.sort(ref_bf16)[::-1]
                kth_bf16 = float(sorted_bf16[2047])
                min_sel_bf16 = float(np.min(ref_bf16[got_tk]))
                thresh_ok = min_sel_bf16 >= kth_bf16 - 1e-3 * max(1.0, abs(kth_bf16))

                # Strictly-above reference count & set match (accounting for boundary ties)
                ref_gt_bf16 = set(np.flatnonzero(ref_bf16 > kth_bf16 + 1e-3 * max(1.0, abs(kth_bf16))).tolist())
                ref_gt_ok = ref_gt_bf16.issubset(sel_set)
                # Raw top-2048 overlap (for exact ties, count elements >= kth_bf16 - tol)
                raw_bf16_top = set(np.argsort(ref_bf16)[::-1][:2048].tolist())
                raw_fp32_top = set(np.argsort(ref_fp32)[::-1][:2048].tolist())
                ov_bf16 = len(sel_set & raw_bf16_top)
                ov_fp32 = len(sel_set & raw_fp32_top)

                # Causal spike check: for b > 0, position start_pos + b must be selected
                spike_ok = True
                if B == 4 and b > 0:
                    spike_ok = (start_pos + b) in sel_set
                tk_ok = strict_ok and ge_ok and thresh_ok and ref_gt_ok and spike_ok
            else:
                strict_ok = ge_ok = thresh_ok = ref_gt_ok = spike_ok = False
                tie_pool = ov_bf16 = ov_fp32 = 0
                min_sel_bf16 = kth_bf16 = float("nan")
                strict_above = set()
                tk_ok = False

            print(
                f"  [{'PASS' if tk_ok else 'FAIL'}] b={b} top-2048  "
                f"uniq={uniq}/2048 causal={in_causal} radix20_exact={strict_ok and ge_ok} "
                f"(gt={len(strict_above)}, tie_pool={tie_pool}) "
                f"min_sel={min_sel_bf16:.6f} kth={kth_bf16:.6f} "
                f"ov_bf16={ov_bf16}/2048 ov_fp32={ov_fp32}/2048 spike={spike_ok}"
            )
            all_ok &= tk_ok

    verify_dsa_wmma(
        "6B: S=9013 B=1",
        OUT_IDX_MID_B1_SC,
        OUT_IDX_MID_B1_TK,
        d["dsa_mid_qidx"],
        d["dsa_mid_widx"],
        DSA_MID_S,
        1,
        DSA_MID_STRIDE_ELEMS,
    )
    verify_dsa_wmma(
        "6C: S=9013 B=4",
        OUT_IDX_MID_B4_SC,
        OUT_IDX_MID_B4_TK,
        d["dsa_mid_qidx"],
        d["dsa_mid_widx"],
        DSA_MID_S,
        4,
        DSA_MID_STRIDE_ELEMS,
    )
    verify_dsa_wmma(
        "6D: S=131109 B=1",
        OUT_IDX_BIG_B1_SC,
        OUT_IDX_BIG_B1_TK,
        d["dsa_big_qidx"],
        d["dsa_big_widx"],
        DSA_BIG_S,
        1,
        DSA_BIG_STRIDE_ELEMS,
    )
    verify_dsa_wmma(
        "6E: S=131109 B=4",
        OUT_IDX_BIG_B4_SC,
        OUT_IDX_BIG_B4_TK,
        d["dsa_big_qidx"],
        d["dsa_big_widx"],
        DSA_BIG_S,
        4,
        DSA_BIG_STRIDE_ELEMS,
    )

    print("\n=== 7. k_m5_dsa_mqa (8 Q heads, 1 KV head, dim=256, scale=0.0625) ===")
    k_full = fp8_e4m3_to_f32(d["mqa_k_c"]) * d["mqa_k_s"][:, None]  # [3000, 256]
    v_full = fp8_e4m3_to_f32(d["mqa_v_c"]) * d["mqa_v_s"][:, None]  # [3000, 256]

    def ref_mqa(q, k_sel, v_sel):
        sc = (q.astype(np.float64) @ k_sel.astype(np.float64).T) * 0.0625
        sc -= np.max(sc, axis=-1, keepdims=True)
        p = np.exp(sc)
        p /= np.sum(p, axis=-1, keepdims=True)
        return (p @ v_sel.astype(np.float64)).astype(np.float32)

    ref_mqa_sparse = ref_mqa(d["mqa_q"], k_full[got_topk], v_full[got_topk])
    ref_mqa_dense = ref_mqa(d["mqa_q"], k_full[:128], v_full[:128])
    all_ok &= check_err(
        "DSA MQA sparse (3000->2048)", get(raw, OUT_MQA_SPARSE, (8, 256), np.float32), ref_mqa_sparse, 2e-5
    )
    all_ok &= check_err("DSA MQA dense  (seq=128)", get(raw, OUT_MQA_DENSE, (8, 256), np.float32), ref_mqa_dense, 2e-5)

    print("\n=== 8. k_m5_router_top10 (B=8, E=512, top-10, exact ties, EP1/EP2 dedup) ===")
    s_all = sigmoid(d["rt_logits"])
    key_all = s_all + d["rt_biases"][None, :]
    ref_ids = np.zeros((8, 10), dtype=np.uint32)
    ref_w = np.zeros((8, 10), dtype=np.float32)
    for tok in range(8):
        # Stable sort descending by key, ascending by expert ID on ties
        order = sorted(range(512), key=lambda e: (-float(key_all[tok, e]), e))[:10]
        ref_ids[tok] = order
        sv = s_all[tok, order].astype(np.float64)
        ref_w[tok] = (3.16 * sv / np.sum(sv)).astype(np.float32)

    got_ids = get(raw, OUT_RT_IDS_TP1, (8, 10), np.uint32)
    got_w = get(raw, OUT_RT_W_TP1, (8, 10), np.float32)
    ids_ok = bool(np.array_equal(got_ids, ref_ids))
    print(f"  [{'PASS' if ids_ok else 'FAIL'}] {'Router top-10 IDs (incl. ties!)':34s} exact_match={ids_ok}")
    if not ids_ok:
        for t in range(8):
            if not np.array_equal(got_ids[t], ref_ids[t]):
                print(f"    tok {t}: got={got_ids[t].tolist()} ref={ref_ids[t].tolist()}")
    all_ok &= ids_ok
    all_ok &= check_err("Router top-10 weights (scale=3.16)", got_w, ref_w, 2e-5)

    def ref_dedup(tp: int, rank: int):
        tbl = {}
        for tok in range(8):
            for slot in range(10):
                e = int(ref_ids[tok, slot])
                if (e % tp) != rank:
                    continue
                le = e // tp
                m, sl = tbl.get(le, (0, 0))
                m |= 1 << tok
                sl |= slot << (tok * 4)
                tbl[le] = (m, sl)
        keys = sorted(tbl.keys())
        uids = np.full(128, 0xFFFFFFFF, dtype=np.uint32)
        umk = np.zeros(128, dtype=np.uint32)
        usl = np.zeros(128, dtype=np.uint32)
        for i, le in enumerate(keys):
            uids[i] = le
            umk[i], usl[i] = tbl[le]
        return uids, umk, usl, len(keys)

    for label, tp, rank, oi, om, os_ in [
        ("Dedup TP=1 rank=0 (128-sort)", 1, 0, OUT_RT_UID_TP1, OUT_RT_UMK_TP1, OUT_RT_USL_TP1),
        ("Dedup TP=2 rank=0 (EP2 even)", 2, 0, OUT_RT_UID_R0, OUT_RT_UMK_R0, OUT_RT_USL_R0),
        ("Dedup TP=2 rank=1 (EP2 odd)", 2, 1, OUT_RT_UID_R1, OUT_RT_UMK_R1, OUT_RT_USL_R1),
    ]:
        ru, rm, rs, cnt = ref_dedup(tp, rank)
        gu = get(raw, oi, (128,), np.uint32)
        gm = get(raw, om, (128,), np.uint32)
        gs = get(raw, os_, (128,), np.uint32)
        ok_d = bool(np.array_equal(gu, ru) and np.array_equal(gm, rm) and np.array_equal(gs, rs))
        print(f"  [{'PASS' if ok_d else 'FAIL'}] {label:34s} uniq={cnt} exact={ok_d}")
        all_ok &= ok_d

    print("\n=== Live GPU Timings (100 warm pipelined dispatches, VRAM) ===")
    t_ns = get(raw, OUT_TIMINGS_NS, (16,), np.uint64)
    labels = [
        "k_m5_wide_rw (wideReadNorm B=1)",
        "k_m5_wide_rw (wideWrite B=1)",
        "k_m5_ar_pair (TP=2 H=3072)",
        "k_m5_ar_pair (TP=2 H=3840 Pair)",
        "k_m5_ar_wide_write (TP=2 H=3840)",
        "k_m5_gdp3_step (H=12 B=1)",
        "k_m5_gdp3_step (H=12 B=4+snap)",
        "k_m5_dsa_kv_idx (pos=5 fused)",
        "k_m5_dsa_score_topk (seq=3000)",
        "k_m5_dsa_mqa (8H sparse 2048)",
        "k_m5_router_top10 (B=1 TP=2)",
        "k_m5_router_top10 (B=8 TP=2)",
        "k_m5_dsa_score_topk (9013 B=1 m0)",
        "k_m5_dsa_score_topk (131K B=4 m0)",
    ]
    for i, lbl in enumerate(labels):
        if ngpu < 2 and i in (2, 3, 4):
            print(f"  {lbl:36s}:    SKIP (ngpu=1)")
            continue
        us = float(t_ns[i]) / 1000.0
        print(f"  {lbl:36s}: {us:7.2f} us/dispatch")

    if not all_ok:
        print("\nOVERALL: FAIL", file=sys.stderr)
        sys.exit(1)
    print("\nOVERALL: ALL 8 KERNELS PASS!")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["gen", "check"])
    ap.add_argument("--dir", type=Path, default=Path("build_nonlin"))
    args = ap.parse_args()
    if args.cmd == "gen":
        gen(args.dir)
    else:
        check(args.dir)


if __name__ == "__main__":
    main()
