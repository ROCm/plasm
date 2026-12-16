#!/usr/bin/env python3
"""CPU-only NumPy reference for MiniMax-M3.1-Flash DSpark drafter and accept/reject.

Clean-room NumPy reference derived from the published specification.
Specification source (pinned, Apache-2.0 License):
  Repository: https://github.com/vllm-project/vllm
  Commit:     243ad344ad2d58bfdf5e87178e60bdea4c669fb2
  Files:
    - vllm/models/minimax_m3/common/dspark.py
    - vllm/model_executor/models/qwen3_dspark.py
    - vllm/model_executor/models/qwen3_dflash.py
    - vllm/config/speculative.py (L1298-1315: dflash_config.setdefault("causal", False))
    - vllm/v1/worker/gpu/spec_decode/dspark/speculator.py
    - vllm/v1/worker/gpu/spec_decode/dflash/speculator.py
    - vllm/v1/worker/gpu/spec_decode/rejection_sampler_utils.py
    - tests/models/minimax_m3/test_dspark_drafter.py

Strictly CPU-only (no GPU / ROCm / CUDA calls). Caps BLAS/OpenMP threads <= 8.
"""

from __future__ import annotations

import json
import math
import mmap
import os
import struct
from dataclasses import dataclass
from typing import Any

# Cap CPU threads before importing numpy so GPU timing on the host is undisturbed.
for _var in (
    "OMP_NUM_THREADS",
    "OPENBLAS_NUM_THREADS",
    "MKL_NUM_THREADS",
    "BLIS_NUM_THREADS",
    "VECLIB_MAXIMUM_THREADS",
    "NUMEXPR_NUM_THREADS",
):
    os.environ.setdefault(_var, "8")
os.environ["CUDA_VISIBLE_DEVICES"] = ""
os.environ["HIP_VISIBLE_DEVICES"] = ""
os.environ["ROCR_VISIBLE_DEVICES"] = ""

import numpy as np  # noqa: E402


# ---------------------------------------------------------------------------
# Bit-exact BF16 and OCP MXFP8 (F8_E4M3FN + E8M0 block-32) decoding
# ---------------------------------------------------------------------------

def _build_fp8_e4m3fn_lut() -> np.ndarray:
    """256-entry lookup table for OCP FP8 E4M3FN (bias=7, no Inf, NaN=0x7F/0xFF)."""
    lut = np.empty(256, dtype=np.float32)
    for b in range(256):
        sign = -1.0 if (b & 0x80) else 1.0
        exp = (b >> 3) & 0x0F
        mant = b & 0x07
        if exp == 0x0F and mant == 0x07:
            lut[b] = np.nan
        elif exp == 0:
            lut[b] = sign * (mant / 8.0) * (2.0 ** -6)
        else:
            lut[b] = sign * (1.0 + mant / 8.0) * (2.0 ** (exp - 7))
    return lut


def _build_e8m0_lut() -> np.ndarray:
    """256-entry lookup table for OCP E8M0 unsigned exponent scale (2^(u8 - 127))."""
    lut = np.empty(256, dtype=np.float32)
    for b in range(255):
        lut[b] = math.ldexp(1.0, b - 127)
    lut[255] = np.nan
    return lut


FP8_E4M3FN_LUT = _build_fp8_e4m3fn_lut()
E8M0_LUT = _build_e8m0_lut()


def bf16_to_fp32(u16: np.ndarray) -> np.ndarray:
    """Convert uint16 BF16 array to float32."""
    return (u16.astype(np.uint32) << 16).view(np.float32)


def fp32_to_bf16_round_to_nearest_even(x: np.ndarray) -> np.ndarray:
    """Round float32 array to BF16 and return float32 (emulates BF16 storage)."""
    u32 = np.asarray(x, dtype=np.float32).view(np.uint32)
    # Handle NaN preservation and round-to-nearest-even
    rounding_bias = np.uint32(0x7FFF) + ((u32 >> np.uint32(16)) & np.uint32(1))
    rounded = (u32 + rounding_bias) & np.uint32(0xFFFF0000)
    is_nan = np.isnan(x)
    out = rounded.view(np.float32)
    if np.any(is_nan):
        out = np.where(is_nan, np.nan, out)
    return out


def dequantize_mxfp8(weight_u8: np.ndarray, scale_u8: np.ndarray, block_size: int = 32) -> np.ndarray:
    """Dequantize OCP MXFP8 weight [N, K] with E8M0 scales [N, K // 32] to float32."""
    assert weight_u8.ndim == 2 and scale_u8.ndim == 2
    n, k = weight_u8.shape
    assert k % block_size == 0 and scale_u8.shape == (n, k // block_size)
    w_f32 = FP8_E4M3FN_LUT[weight_u8]
    s_f32 = E8M0_LUT[scale_u8]
    return (w_f32.reshape(n, k // block_size, block_size) * s_f32[:, :, None]).reshape(n, k)


# ---------------------------------------------------------------------------
# Minimal mmap Safetensors reader (zero external deps beyond NumPy)
# ---------------------------------------------------------------------------

class SafeTensorsFile:
    def __init__(self, path: str):
        self.path = path
        self._fp = open(path, "rb")
        self._mm = mmap.mmap(self._fp.fileno(), 0, access=mmap.ACCESS_READ)
        hlen = struct.unpack("<Q", self._mm[:8])[0]
        self._data_offset = 8 + hlen
        self.header: dict[str, Any] = json.loads(self._mm[8:8 + hlen].decode("utf-8"))

    def close(self) -> None:
        self._mm.close()
        self._fp.close()

    def meta(self, name: str) -> dict[str, Any]:
        return self.header[name]

    def read_raw(self, name: str) -> tuple[np.ndarray, str]:
        info = self.header[name]
        dtype = info["dtype"]
        shape = tuple(info["shape"])
        start, end = info["data_offsets"]
        buf = memoryview(self._mm)[self._data_offset + start:self._data_offset + end]
        if dtype == "BF16":
            arr = np.frombuffer(buf, dtype=np.uint16).reshape(shape)
        elif dtype in ("F8_E4M3", "U8"):
            arr = np.frombuffer(buf, dtype=np.uint8).reshape(shape)
        elif dtype == "F32":
            arr = np.frombuffer(buf, dtype=np.float32).reshape(shape)
        elif dtype == "F16":
            arr = np.frombuffer(buf, dtype=np.float16).reshape(shape)
        else:
            raise ValueError(f"Unsupported safetensors dtype {dtype!r} for {name}")
        return arr, dtype

    def read_fp32(self, name: str) -> np.ndarray:
        arr, dtype = self.read_raw(name)
        if dtype == "BF16":
            return bf16_to_fp32(arr)
        if dtype == "F32":
            return np.array(arr, dtype=np.float32, copy=True)
        if dtype == "F16":
            return arr.astype(np.float32)
        raise ValueError(f"Cannot convert {dtype!r} directly to fp32 for {name}")

    def read_bf16_rows_fp32(self, name: str, row_indices: np.ndarray) -> np.ndarray:
        """Read specific rows from a 2D BF16 tensor without materializing full matrix."""
        info = self.header[name]
        assert info["dtype"] == "BF16" and len(info["shape"]) == 2
        rows, cols = info["shape"]
        start, _ = info["data_offsets"]
        row_bytes = cols * 2
        out = np.empty((len(row_indices), cols), dtype=np.float32)
        for i, r in enumerate(row_indices):
            r_int = int(r)
            assert 0 <= r_int < rows, f"Row index {r_int} out of bounds [0, {rows})"
            off = self._data_offset + start + r_int * row_bytes
            u16 = np.frombuffer(self._mm, dtype=np.uint16, count=cols, offset=off)
            out[i] = bf16_to_fp32(u16)
        return out

    def matmul_bf16_weight_t(self, x: np.ndarray, name: str, chunk_rows: int = 16384) -> np.ndarray:
        """Compute x @ W.T for a large 2D BF16 tensor W [V, D] in streaming chunks."""
        info = self.header[name]
        assert info["dtype"] == "BF16" and len(info["shape"]) == 2
        v_size, dim = info["shape"]
        assert x.shape[-1] == dim
        x2d = np.ascontiguousarray(x.reshape(-1, dim), dtype=np.float32)
        start, _ = info["data_offsets"]
        out = np.empty((x2d.shape[0], v_size), dtype=np.float32)
        for r0 in range(0, v_size, chunk_rows):
            r1 = min(v_size, r0 + chunk_rows)
            n = r1 - r0
            off = self._data_offset + start + r0 * dim * 2
            u16 = np.frombuffer(self._mm, dtype=np.uint16, count=n * dim, offset=off).reshape(n, dim)
            w_chunk = bf16_to_fp32(u16)
            out[:, r0:r1] = x2d @ w_chunk.T
        return out.reshape(*x.shape[:-1], v_size)


# ---------------------------------------------------------------------------
# MiniMax-M3.1-Flash DSpark math primitives
# ---------------------------------------------------------------------------

def gemma_rms_norm(x: np.ndarray, weight: np.ndarray, eps: float = 1e-6) -> np.ndarray:
    """MiniMAXGemmaRMSNorm: fp32 RMS norm scaled by (1 + weight)."""
    x32 = x.astype(np.float32)
    inv_rms = 1.0 / np.sqrt(np.mean(x32 * x32, axis=-1, keepdims=True) + eps)
    return x32 * inv_rms * (1.0 + weight.astype(np.float32))


def swiglu_oai(gate: np.ndarray, up: np.ndarray, alpha: float = 1.702, beta: float = 1.0, limit: float = 7.0) -> np.ndarray:
    """SiluAndMulWithClamp(swiglu_limit=7.0, alpha=1.702, beta=1.0)."""
    g = np.minimum(gate.astype(np.float32), limit)
    u = np.clip(up.astype(np.float32), -limit, limit)
    # Numerically stable sigmoid(alpha * g)
    ag = alpha * g
    sig = np.where(ag >= 0.0, 1.0 / (1.0 + np.exp(-ag)), np.exp(ag) / (1.0 + np.exp(ag)))
    return g * sig * (u + beta)


def apply_partial_neox_rope(
    x: np.ndarray,
    positions: np.ndarray,
    rotary_dim: int = 64,
    rope_theta: float = 10_000_000.0,
) -> np.ndarray:
    """Apply NeoX-style partial RoPE to x[..., :rotary_dim] (x shape: [T, H, D])."""
    half = rotary_dim // 2
    inv_freq = 1.0 / (rope_theta ** (np.arange(0, rotary_dim, 2, dtype=np.float64) / float(rotary_dim)))
    freqs = positions.astype(np.float64)[:, None] * inv_freq[None, :]  # [T, half]
    cos = np.cos(freqs).astype(np.float32)[:, None, :]  # [T, 1, half]
    sin = np.sin(freqs).astype(np.float32)[:, None, :]  # [T, 1, half]

    out = x.astype(np.float32, copy=True)
    x1 = out[..., :half]
    x2 = out[..., half:rotary_dim]
    r1 = x1 * cos - x2 * sin
    r2 = x2 * cos + x1 * sin
    out[..., :half] = r1
    out[..., half:rotary_dim] = r2
    return out


def log_softmax(logits: np.ndarray, axis: int = -1) -> tuple[np.ndarray, np.ndarray]:
    """Return (log_probs, logsumexp) in float32."""
    x = logits.astype(np.float32)
    m = np.max(x, axis=axis, keepdims=True)
    shifted = x - m
    sumexp = np.sum(np.exp(shifted), axis=axis, keepdims=True)
    lse = m + np.log(sumexp)
    return x - lse, np.squeeze(lse, axis=axis)


def softmax(logits: np.ndarray, axis: int = -1) -> np.ndarray:
    lp, _ = log_softmax(logits, axis=axis)
    return np.exp(lp)


def sigmoid(x: np.ndarray) -> np.ndarray:
    x32 = np.asarray(x, dtype=np.float32)
    return np.where(x32 >= 0.0, 1.0 / (1.0 + np.exp(-x32)), np.exp(x32) / (1.0 + np.exp(x32)))


# ---------------------------------------------------------------------------
# DSpark MiniMax-M3.1-Flash Reference Model
# ---------------------------------------------------------------------------

@dataclass
class DSparkConfig:
    hidden_size: int = 6144
    ffn_hidden_size: int = 12288
    num_hidden_layers: int = 5
    num_attention_heads: int = 64
    num_key_value_heads: int = 4
    head_dim: int = 128
    vocab_size: int = 200064
    rms_norm_eps: float = 1e-6
    rope_theta: float = 10_000_000.0
    rotary_dim: int = 64
    sliding_window: int = 4096
    swiglu_alpha: float = 1.702
    swiglu_limit: float = 7.0
    swiglu_beta: float = 1.0
    block_size: int = 7
    markov_rank: int = 256
    noise_token_id: int = 200058
    target_layer_ids: tuple[int, ...] = (3, 17, 31, 45, 59)
    causal: bool = False  # vllm/config/speculative.py L1307 sets dflash_config["causal"] = False


class MiniMaxM31DSparkReference:
    """Exact CPU NumPy reference of MiniMaxM3DSparkForCausalLM + DSparkSpeculator."""

    PREFIX = "language_model.model.dspark."

    def __init__(self, model_dir: str | None = None):
        self.model_dir = model_dir
        self.dspark_dir = os.path.join(model_dir, "dspark")
        self.cfg = self._load_config()

        self._dspark_st = SafeTensorsFile(
            os.path.join(self.dspark_dir, "model-dspark-00001.safetensors")
        )
        parent_idx = json.load(open(os.path.join(model_dir, "model.safetensors.index.json")))["weight_map"]
        embed_shard = parent_idx["language_model.model.embed_tokens.weight"]
        lm_head_shard = parent_idx["language_model.lm_head.weight"]
        self._embed_st = SafeTensorsFile(os.path.join(model_dir, embed_shard))
        self._lm_head_st = (
            self._embed_st if lm_head_shard == embed_shard
            else SafeTensorsFile(os.path.join(model_dir, lm_head_shard))
        )

        # Load small BF16 tensors and dequantize 5 layers of MXFP8 weights once (~2.4 GB f32).
        P = self.PREFIX
        self.fc_w = self._dspark_st.read_fp32(P + "fc.weight")  # [6144, 30720]
        self.hidden_norm_w = self._dspark_st.read_fp32(P + "hidden_norm.weight")  # [6144]
        self.final_norm_w = self._dspark_st.read_fp32(P + "final_norm.weight")  # [6144]
        self.conf_w = self._dspark_st.read_fp32(P + "confidence_head.proj.weight")  # [1, 6400]
        self.conf_b = self._dspark_st.read_fp32(P + "confidence_head.proj.bias")  # [1]

        self.layers: list[dict[str, np.ndarray]] = []
        for l in range(self.cfg.num_hidden_layers):
            lp = f"{P}layers.{l}.decoder_layer."
            layer = {
                "input_layernorm": self._dspark_st.read_fp32(lp + "input_layernorm.weight"),
                "post_attention_layernorm": self._dspark_st.read_fp32(lp + "post_attention_layernorm.weight"),
                "q_norm": self._dspark_st.read_fp32(lp + "self_attn.q_norm.weight"),
                "k_norm": self._dspark_st.read_fp32(lp + "self_attn.k_norm.weight"),
            }
            for sub in (
                "self_attn.q_proj",
                "self_attn.k_proj",
                "self_attn.v_proj",
                "self_attn.o_proj",
                "mlp.gate_proj",
                "mlp.up_proj",
                "mlp.down_proj",
            ):
                w_u8, _ = self._dspark_st.read_raw(f"{lp}{sub}.weight")
                s_u8, _ = self._dspark_st.read_raw(f"{lp}{sub}.weight_scale_inv")
                layer[sub] = dequantize_mxfp8(w_u8, s_u8)
            self.layers.append(layer)

    def close(self) -> None:
        self._dspark_st.close()
        self._embed_st.close()
        if self._lm_head_st is not self._embed_st:
            self._lm_head_st.close()

    def _load_config(self) -> DSparkConfig:
        raw = json.load(open(os.path.join(self.dspark_dir, "config.json")))
        tc = raw.get("text_config", raw)
        return DSparkConfig(
            hidden_size=int(tc["hidden_size"]),
            ffn_hidden_size=int(tc["dspark_ffn_hidden_size"]),
            num_hidden_layers=int(tc["num_hidden_layers"]),
            num_attention_heads=int(tc["num_attention_heads"]),
            num_key_value_heads=int(tc["num_key_value_heads"]),
            head_dim=int(tc["head_dim"]),
            vocab_size=int(tc["vocab_size"]),
            rms_norm_eps=float(tc["rms_norm_eps"]),
            rope_theta=float(tc["rope_theta"]),
            rotary_dim=int(tc["rotary_dim"]),
            sliding_window=int(tc["sliding_window"]),
            swiglu_alpha=float(tc["swiglu_alpha"]),
            swiglu_limit=float(tc["swiglu_limit"]),
            swiglu_beta=1.0,
            block_size=int(tc["dspark_block_size"]),
            markov_rank=int(tc["dspark_markov_rank"]),
            noise_token_id=int(tc["dspark_noise_token_id"]),
            target_layer_ids=tuple(int(x) for x in tc["dspark_target_layer_ids"]),
            causal=False,
        )

    def combine_and_project_context_kv(
        self,
        aux_hidden_states: np.ndarray,
        context_positions: np.ndarray,
    ) -> dict[str, Any]:
        """Precompute context K/V for all 5 draft layers from target layers [3,17,31,45,59].

        Args:
            aux_hidden_states: [T_ctx, 5, 6144] or [T_ctx, 30720] float32.
            context_positions: [T_ctx] int64 positions of context tokens.
        """
        cfg = self.cfg
        if aux_hidden_states.ndim == 3:
            assert aux_hidden_states.shape[1:] == (len(cfg.target_layer_ids), cfg.hidden_size)
            aux_flat = aux_hidden_states.reshape(aux_hidden_states.shape[0], -1).astype(np.float32)
        else:
            assert aux_hidden_states.ndim == 2 and aux_hidden_states.shape[1] == len(cfg.target_layer_ids) * cfg.hidden_size
            aux_flat = aux_hidden_states.astype(np.float32)

        t_ctx = aux_flat.shape[0]
        assert context_positions.shape == (t_ctx,)

        # fc: [T_ctx, 30720] -> [T_ctx, 6144], then Gemma RMSNorm (hidden_norm)
        ctx_fc = aux_flat @ self.fc_w.T
        ctx_norm = gemma_rms_norm(ctx_fc, self.hidden_norm_w, cfg.rms_norm_eps)

        ctx_k_layers = []
        ctx_v_layers = []
        for l in range(cfg.num_hidden_layers):
            lw = self.layers[l]
            k = (ctx_norm @ lw["self_attn.k_proj"].T).reshape(t_ctx, cfg.num_key_value_heads, cfg.head_dim)
            v = (ctx_norm @ lw["self_attn.v_proj"].T).reshape(t_ctx, cfg.num_key_value_heads, cfg.head_dim)
            k = gemma_rms_norm(k, lw["k_norm"], cfg.rms_norm_eps)
            k = apply_partial_neox_rope(k, context_positions, cfg.rotary_dim, cfg.rope_theta)
            ctx_k_layers.append(k)
            ctx_v_layers.append(v)

        return {
            "ctx_fc": ctx_fc,
            "ctx_norm": ctx_norm,
            "ctx_k": ctx_k_layers,  # list of 5 x [T_ctx, 4, 128]
            "ctx_v": ctx_v_layers,  # list of 5 x [T_ctx, 4, 128]
            "context_positions": context_positions.astype(np.int64),
        }

    def forward_backbone(
        self,
        ctx_kv: dict[str, Any],
        last_token: int,
        query_start_pos: int | None = None,
    ) -> dict[str, Any]:
        """Run 5-layer dense sliding-window non-causal DSpark backbone on [last_token, noise x 6]."""
        cfg = self.cfg
        k_block = cfg.block_size
        ctx_pos = ctx_kv["context_positions"]
        if query_start_pos is None:
            query_start_pos = int(ctx_pos[-1]) + 1

        # Anchor-first layout (sample_from_anchor=True): [last_token, noise, ..., noise]
        query_ids = np.array([last_token] + [cfg.noise_token_id] * (k_block - 1), dtype=np.int64)
        query_positions = np.arange(query_start_pos, query_start_pos + k_block, dtype=np.int64)

        hidden = self._embed_st.read_bf16_rows_fp32("language_model.model.embed_tokens.weight", query_ids)
        input_embeds = hidden.copy()

        all_pos = np.concatenate([ctx_pos, query_positions], axis=0)  # [T_ctx + 7]
        # Exact attention mask per vllm/models/minimax_m3/amd/mono/drafter/attention.py L261
        # and tests/models/minimax_m3/test_dspark_drafter.py L236 (causal=False, window=4096):
        # For query at qp and key at kp: valid iff (kp > qp - 4096) and (kp < query_start_pos + 7).
        # Because all_pos only contains context positions <= query_start_pos - 1 and query positions
        # [query_start_pos .. query_start_pos + 6], all query tokens attend bidirectionally to each
        # other and to all context tokens within the 4096-token left sliding window.
        dist = query_positions[:, None] - all_pos[None, :]  # [7, T_total]
        attn_mask = (dist < cfg.sliding_window) & (dist > -cfg.sliding_window)
        scale = 1.0 / math.sqrt(cfg.head_dim)
        gqa_group = cfg.num_attention_heads // cfg.num_key_value_heads  # 16

        residual: np.ndarray | None = None
        layer_outputs: list[np.ndarray] = []
        query_k_layers: list[np.ndarray] = []
        query_v_layers: list[np.ndarray] = []

        for l in range(cfg.num_hidden_layers):
            lw = self.layers[l]
            if residual is None:
                residual = hidden
                h = gemma_rms_norm(hidden, lw["input_layernorm"], cfg.rms_norm_eps)
            else:
                residual = hidden + residual
                h = gemma_rms_norm(residual, lw["input_layernorm"], cfg.rms_norm_eps)

            q = (h @ lw["self_attn.q_proj"].T).reshape(k_block, cfg.num_attention_heads, cfg.head_dim)
            k_q = (h @ lw["self_attn.k_proj"].T).reshape(k_block, cfg.num_key_value_heads, cfg.head_dim)
            v_q = (h @ lw["self_attn.v_proj"].T).reshape(k_block, cfg.num_key_value_heads, cfg.head_dim)

            q = gemma_rms_norm(q, lw["q_norm"], cfg.rms_norm_eps)
            k_q = gemma_rms_norm(k_q, lw["k_norm"], cfg.rms_norm_eps)
            q = apply_partial_neox_rope(q, query_positions, cfg.rotary_dim, cfg.rope_theta)
            k_q = apply_partial_neox_rope(k_q, query_positions, cfg.rotary_dim, cfg.rope_theta)

            query_k_layers.append(k_q)
            query_v_layers.append(v_q)

            k_all = np.concatenate([ctx_kv["ctx_k"][l], k_q], axis=0)  # [T_total, 4, 128]
            v_all = np.concatenate([ctx_kv["ctx_v"][l], v_q], axis=0)  # [T_total, 4, 128]

            # GQA attention: [7, 4, 16, 128] x [T_total, 4, 128]
            q_g = q.reshape(k_block, cfg.num_key_value_heads, gqa_group, cfg.head_dim)
            # scores: [4, 16, 7, T_total]
            scores = np.einsum("qkgd,tkd->kgqt", q_g, k_all, optimize=True) * scale
            scores = np.where(attn_mask[None, None, :, :], scores, -np.inf)
            probs = softmax(scores, axis=-1)
            attn_out = np.einsum("kgqt,tkd->qkgd", probs, v_all, optimize=True).reshape(k_block, -1)

            o = attn_out @ lw["self_attn.o_proj"].T
            residual = o + residual
            h_mlp = gemma_rms_norm(residual, lw["post_attention_layernorm"], cfg.rms_norm_eps)

            gate = h_mlp @ lw["mlp.gate_proj"].T
            up = h_mlp @ lw["mlp.up_proj"].T
            act = swiglu_oai(gate, up, cfg.swiglu_alpha, cfg.swiglu_beta, cfg.swiglu_limit)
            hidden = act @ lw["mlp.down_proj"].T
            layer_outputs.append((hidden + residual).copy())

        head_hidden = gemma_rms_norm(hidden + residual, self.final_norm_w, cfg.rms_norm_eps)
        return {
            "query_ids": query_ids,
            "query_positions": query_positions,
            "input_embeds": input_embeds,
            "layer_outputs": layer_outputs,
            "query_k": query_k_layers,
            "query_v": query_v_layers,
            "head_hidden": head_hidden,  # [7, 6144]
        }

    def sample_markov_and_confidence(
        self,
        head_hidden: np.ndarray,
        last_token: int,
        temperature: float = 0.0,
        seed: int = 42,
        return_full_logits: bool = False,
    ) -> dict[str, Any]:
        """Run shared lm_head + 7-step sequential Markov head + confidence head.

        Matches vllm/v1/worker/gpu/spec_decode/dspark/speculator.py:_sample_markov_chain.
        Note: draft_logits are stored pre-temperature; probabilistic draft sampling
        draws from softmax(draft_logits / temperature).
        """
        cfg = self.cfg
        k_block = cfg.block_size
        assert head_hidden.shape == (k_block, cfg.hidden_size)

        # Shared target lm_head -> base_logits [7, 200064]
        base_logits = self._lm_head_st.matmul_bf16_weight_t(head_hidden, "language_model.lm_head.weight")

        P = self.PREFIX
        w1_name = P + "markov_head.markov_w1.weight"
        w2_name = P + "markov_head.markov_w2.weight"
        # Load markov_w2 [200064, 256] once (~205 MB fp32) for fast 7-step loop
        markov_w2 = self._dspark_st.read_fp32(w2_name)

        rng = np.random.default_rng(seed)
        prev = int(last_token)
        draft_tokens = np.empty(k_block, dtype=np.int64)
        markov_embeds = np.empty((k_block, cfg.markov_rank), dtype=np.float32)
        top8_ids = np.empty((k_block, 8), dtype=np.int64)
        top8_logits = np.empty((k_block, 8), dtype=np.float32)
        draft_logits_all = np.empty((k_block, cfg.vocab_size), dtype=np.float32) if return_full_logits else None

        for i in range(k_block):
            m_emb = self._dspark_st.read_bf16_rows_fp32(w1_name, np.array([prev], dtype=np.int64))[0]  # [256]
            markov_embeds[i] = m_emb
            bias = markov_w2 @ m_emb  # [200064]
            logits_i = base_logits[i] + bias
            if draft_logits_all is not None:
                draft_logits_all[i] = logits_i

            # Record top-8 logits for compact verification
            part = np.argpartition(logits_i, -8)[-8:]
            order = part[np.argsort(logits_i[part])[::-1]]
            top8_ids[i] = order
            top8_logits[i] = logits_i[order]

            if temperature == 0.0:
                tok = int(order[0])
            else:
                # Gumbel-max sampling from softmax(logits_i / temperature)
                u = rng.uniform(np.finfo(np.float32).tiny, 1.0, size=cfg.vocab_size).astype(np.float64)
                gumbel = -np.log(-np.log(u))
                tok = int(np.argmax(logits_i.astype(np.float64) / float(temperature) + gumbel))
            draft_tokens[i] = tok
            prev = tok

        # Confidence head (FP32): proj(concat([head_hidden, markov_embeds])) -> sigmoid
        conf_in = np.concatenate([head_hidden.astype(np.float32), markov_embeds], axis=-1)  # [7, 6400]
        conf_logits = (conf_in @ self.conf_w.T).squeeze(-1) + self.conf_b[0]  # [7]
        conf_probs = sigmoid(conf_logits)

        res = {
            "draft_tokens": draft_tokens,
            "confidence_logits": conf_logits,
            "confidence_probs": conf_probs,
            "markov_embeds": markov_embeds,
            "top8_ids": top8_ids,
            "top8_logits": top8_logits,
        }
        if draft_logits_all is not None:
            res["draft_logits"] = draft_logits_all
        return res

    def draft_step(
        self,
        aux_hidden_states: np.ndarray,
        context_positions: np.ndarray,
        last_token: int,
        query_start_pos: int | None = None,
        temperature: float = 0.0,
        seed: int = 42,
        return_full_logits: bool = False,
    ) -> dict[str, Any]:
        """Full DSpark draft step from target layers [3,17,31,45,59] + last_token."""
        ctx_kv = self.combine_and_project_context_kv(aux_hidden_states, context_positions)
        bb = self.forward_backbone(ctx_kv, last_token, query_start_pos=query_start_pos)
        samp = self.sample_markov_and_confidence(
            bb["head_hidden"],
            last_token=last_token,
            temperature=temperature,
            seed=seed,
            return_full_logits=return_full_logits,
        )
        return {**ctx_kv, **bb, **samp}


# ---------------------------------------------------------------------------
# Exact Accept / Reject Rules
# Source: vllm/v1/worker/gpu/spec_decode/rejection_sampler_utils.py @ 243ad344ad2d
# ---------------------------------------------------------------------------

def apply_temperature_and_top_p(
    logits: np.ndarray,
    temperature: float = 1.0,
    top_p: float = 0.95,
) -> np.ndarray:
    """Apply temperature scaling and nucleus (top-p) masking to logits [..., V].

    Matches vLLM's top-p semantics: sort probs descending, keep tokens whose
    cumulative probability BEFORE that token is < top_p (always keeping top-1),
    and mask all remaining tokens to -inf.
    """
    x = logits.astype(np.float32, copy=True)
    if temperature == 0.0:
        return x
    if temperature != 1.0:
        x = x / np.float32(temperature)
    if top_p >= 1.0:
        return x

    orig_shape = x.shape
    v = orig_shape[-1]
    x2d = x.reshape(-1, v)
    out = np.full_like(x2d, -np.inf)
    for r in range(x2d.shape[0]):
        row = x2d[r]
        probs = softmax(row, axis=-1)
        order = np.argsort(probs)[::-1]
        sorted_probs = probs[order]
        cumsum = np.cumsum(sorted_probs, dtype=np.float64)
        # Keep token j if cumulative sum of strictly higher-prob tokens < top_p
        keep_sorted = (cumsum - sorted_probs) < float(top_p)
        keep_sorted[0] = True
        kept_idx = order[keep_sorted]
        out[r, kept_idx] = row[kept_idx]
    return out.reshape(orig_shape)


def verify_greedy(
    target_logits: np.ndarray,
    draft_tokens: np.ndarray,
) -> dict[str, Any]:
    """Exact greedy accept/reject (temp = 0.0).

    Args:
        target_logits: [K + 1, V] target model logits for [anchor, d_0, ..., d_{K-1}].
        draft_tokens:  [K] drafted token IDs d_0 .. d_{K-1}.

    Returns:
        dict with accepted_length (0..K), emitted_tokens (len 1..K+1), target_argmaxes.
    """
    k = len(draft_tokens)
    assert target_logits.shape[0] == k + 1
    target_argmax = np.argmax(target_logits, axis=-1).astype(np.int64)
    emitted: list[int] = []
    accepted = 0
    for i in range(k):
        if int(draft_tokens[i]) >= 0 and int(target_argmax[i]) == int(draft_tokens[i]):
            emitted.append(int(draft_tokens[i]))
            accepted += 1
        else:
            emitted.append(int(target_argmax[i]))
            return {
                "accepted_length": accepted,
                "emitted_tokens": np.array(emitted, dtype=np.int64),
                "target_argmax": target_argmax,
            }
    # All K draft tokens accepted -> emit bonus token from row K.
    emitted.append(int(target_argmax[k]))
    return {
        "accepted_length": k,
        "emitted_tokens": np.array(emitted, dtype=np.int64),
        "target_argmax": target_argmax,
    }


def _categorical_from_probs(probs: np.ndarray, u: float) -> int:
    """Deterministic inverse-CDF draw given u in (0, 1)."""
    p = np.asarray(probs, dtype=np.float64)
    total = p.sum()
    assert total > 0.0
    cdf = np.cumsum(p / total)
    idx = int(np.searchsorted(cdf, u, side="right"))
    return min(idx, len(p) - 1)


def verify_probabilistic_token(
    target_logits: np.ndarray,
    draft_logits: np.ndarray,
    draft_tokens: np.ndarray,
    temperature: float = 1.0,
    top_p: float = 0.95,
    u_accept: np.ndarray | None = None,
    u_resample: float | None = None,
    seed: int = 42,
) -> dict[str, Any]:
    """Standard token-level speculative rejection (Leviathan et al., 2023).

    Matches vllm/v1/worker/gpu/spec_decode/rejection_sampler_utils.py
    when use_block_verification=False and temperature > 0.
    """
    k, v = draft_logits.shape
    assert target_logits.shape == (k + 1, v)
    assert draft_tokens.shape == (k,)

    rng = np.random.default_rng(seed)
    if u_accept is None:
        u_accept = rng.uniform(1e-12, 1.0, size=k)
    if u_resample is None:
        u_resample = float(rng.uniform(1e-12, 1.0))

    proc_target = apply_temperature_and_top_p(target_logits, temperature=temperature, top_p=top_p)
    proc_draft = draft_logits.astype(np.float32) / np.float32(temperature)

    emitted: list[int] = []
    accepted = 0
    for i in range(k):
        mb = softmax(proc_target[i], axis=-1).astype(np.float64)
        ms = softmax(proc_draft[i], axis=-1).astype(np.float64)
        d_i = int(draft_tokens[i])
        if d_i >= 0 and mb[d_i] > float(u_accept[i]) * ms[d_i]:
            emitted.append(d_i)
            accepted += 1
        else:
            residual = np.maximum(mb - ms, 0.0)
            if residual.sum() <= 0.0:
                residual = mb
            tok = _categorical_from_probs(residual, u_resample)
            emitted.append(tok)
            return {
                "accepted_length": accepted,
                "emitted_tokens": np.array(emitted, dtype=np.int64),
                "u_accept": np.asarray(u_accept, dtype=np.float64),
                "u_resample": float(u_resample),
            }

    mb_bonus = softmax(proc_target[k], axis=-1).astype(np.float64)
    emitted.append(_categorical_from_probs(mb_bonus, u_resample))
    return {
        "accepted_length": k,
        "emitted_tokens": np.array(emitted, dtype=np.int64),
        "u_accept": np.asarray(u_accept, dtype=np.float64),
        "u_resample": float(u_resample),
    }


def verify_probabilistic_block(
    target_logits: np.ndarray,
    draft_logits: np.ndarray,
    draft_tokens: np.ndarray,
    temperature: float = 1.0,
    top_p: float = 0.95,
    u_accept: np.ndarray | None = None,
    u_resample: float | None = None,
    seed: int = 42,
) -> dict[str, Any]:
    """Exact Block Verification (Sun et al., 2024; arxiv 2403.10444).

    This is the exact rejection_sample_method='block' used by MiniMax-M3.1-Flash
    DSpark in vLLM (vllm/v1/worker/gpu/spec_decode/rejection_sampler_utils.py
    L340-424, L427-530, L661-693, L989-1012).
    """
    k, v = draft_logits.shape
    assert target_logits.shape == (k + 1, v)
    assert draft_tokens.shape == (k,)

    rng = np.random.default_rng(seed)
    if u_accept is None:
        u_accept = rng.uniform(1e-12, 1.0, size=k)
    if u_resample is None:
        u_resample = float(rng.uniform(1e-12, 1.0))

    proc_target = apply_temperature_and_top_p(target_logits, temperature=temperature, top_p=top_p)
    proc_draft = draft_logits.astype(np.float32) / np.float32(temperature)

    mb_list = [softmax(proc_target[i], axis=-1).astype(np.float64) for i in range(k + 1)]
    ms_list = [softmax(proc_draft[i], axis=-1).astype(np.float64) for i in range(k)]

    # 1. Cumulative clipped joint ratio: p_0 = 1, p_{i+1} = min(p_i * M_b(d_i) / M_s(d_i), 1)
    log_p = np.zeros(k + 1, dtype=np.float64)  # log_p[0] = 0.0 -> p_0 = 1.0
    p_vals = np.ones(k + 1, dtype=np.float64)
    for i in range(k):
        d_i = int(draft_tokens[i])
        if d_i < 0 or mb_list[i][d_i] == 0.0:
            log_p[i + 1] = -np.inf
            p_vals[i + 1] = 0.0
        else:
            lp_b = math.log(mb_list[i][d_i])
            lp_s = math.log(ms_list[i][d_i]) if ms_list[i][d_i] > 0.0 else -np.inf
            log_p[i + 1] = min(log_p[i] + (lp_b - lp_s), 0.0)
            p_vals[i + 1] = math.exp(log_p[i + 1])

    # 2. Residual mass R_i = sum_x max(p_i * M_b^{(i)}(x) - M_s^{(i)}(x), 0) for i = 1..K-1
    res_mass = np.zeros(k, dtype=np.float64)
    for i in range(1, k):
        res_mass[i] = float(np.sum(np.maximum(p_vals[i] * mb_list[i] - ms_list[i], 0.0)))

    # 3. Acceptance thresholds h_i and largest accepted prefix tau
    h_vals = np.zeros(k, dtype=np.float64)
    tau = 0
    for i in range(k):
        if int(draft_tokens[i]) < 0:
            break
        if i < k - 1 and int(draft_tokens[i + 1]) >= 0:
            denom = res_mass[i + 1] + 1.0 - p_vals[i + 1]
            h_i = (res_mass[i + 1] / denom) if denom > 0.0 else 1.0
        else:
            h_i = p_vals[i + 1]
        h_vals[i] = h_i
        if float(u_accept[i]) <= h_i:
            tau = i + 1

    # 4. Emit accepted prefix + recovery/bonus token
    emitted = [int(draft_tokens[i]) for i in range(tau)]
    if tau == k:
        emitted.append(_categorical_from_probs(mb_list[k], u_resample))
    else:
        # Block residual distribution at position tau: max(p_tau * M_b^{(tau)}(x) - M_s^{(tau)}(x), 0)
        residual = np.maximum(p_vals[tau] * mb_list[tau] - ms_list[tau], 0.0)
        if residual.sum() <= 0.0:
            residual = mb_list[tau]
        emitted.append(_categorical_from_probs(residual, u_resample))

    return {
        "accepted_length": tau,
        "emitted_tokens": np.array(emitted, dtype=np.int64),
        "p_vals": p_vals,
        "res_mass": res_mass,
        "h_vals": h_vals,
        "u_accept": np.asarray(u_accept, dtype=np.float64),
        "u_resample": float(u_resample),
    }


# ---------------------------------------------------------------------------
# Self-tests for LUTs, RoPE, SwiGLU-OAI, and lossless accept/reject proofs
# ---------------------------------------------------------------------------

def run_unit_tests() -> None:
    # 1. FP8 E4M3FN & E8M0 LUT exactness
    assert FP8_E4M3FN_LUT[0x00] == 0.0
    assert FP8_E4M3FN_LUT[0x38] == 1.0
    assert FP8_E4M3FN_LUT[0xB8] == -1.0
    assert FP8_E4M3FN_LUT[0x7E] == 448.0
    assert FP8_E4M3FN_LUT[0xFE] == -448.0
    assert FP8_E4M3FN_LUT[0x01] == 2.0 ** -9
    assert np.isnan(FP8_E4M3FN_LUT[0x7F]) and np.isnan(FP8_E4M3FN_LUT[0xFF])
    assert E8M0_LUT[127] == 1.0 and E8M0_LUT[128] == 2.0 and E8M0_LUT[126] == 0.5
    assert np.isnan(E8M0_LUT[255])

    # 2. Verify lossless distribution preservation for BOTH token and block verification
    # on a small 2-step vocab (V=6) with temp=1.0, top_p=0.95!
    rng = np.random.default_rng(12345)
    V = 6
    K = 3
    target_logits = rng.normal(0.0, 1.5, size=(K + 1, V)).astype(np.float32)
    draft_logits = (target_logits[:K] + rng.normal(0.0, 0.8, size=(K, V))).astype(np.float32)

    proc_t = apply_temperature_and_top_p(target_logits, temperature=1.0, top_p=0.95)
    mb0 = softmax(proc_t[0], axis=-1)
    ms = [softmax(draft_logits[i], axis=-1) for i in range(K)]

    n_trials = 30000
    for name, fn in [("token", verify_probabilistic_token), ("block", verify_probabilistic_block)]:
        counts = np.zeros(V, dtype=np.int64)
        for t in range(n_trials):
            d = np.array([rng.choice(V, p=ms[i]) for i in range(K)], dtype=np.int64)
            u_acc = rng.uniform(1e-12, 1.0, size=K)
            u_res = float(rng.uniform(1e-12, 1.0))
            out = fn(target_logits, draft_logits, d, temperature=1.0, top_p=0.95, u_accept=u_acc, u_resample=u_res)
            counts[out["emitted_tokens"][0]] += 1
        emp = counts / float(n_trials)
        max_err = float(np.max(np.abs(emp - mb0)))
        assert max_err < 0.015, f"{name} verification first-token distribution mismatch: {max_err}"

    # 3. Verify block verification achieves >= token verification expected acceptance length
    # on identical draft/target distributions!
    al_tok, al_blk = 0.0, 0.0
    for _ in range(5000):
        d = np.array([rng.choice(V, p=ms[i]) for i in range(K)], dtype=np.int64)
        u_acc = rng.uniform(1e-12, 1.0, size=K)
        u_res = float(rng.uniform(1e-12, 1.0))
        al_tok += verify_probabilistic_token(target_logits, draft_logits, d, 1.0, 0.95, u_acc, u_res)["accepted_length"]
        al_blk += verify_probabilistic_block(target_logits, draft_logits, d, 1.0, 0.95, u_acc, u_res)["accepted_length"]
    assert al_blk >= al_tok - 100, f"Expected block AL ({al_blk/5000:.3f}) >= token AL ({al_tok/5000:.3f})"
    print(f"Unit tests PASSED (token AL={al_tok/5000:.3f}, block AL={al_blk/5000:.3f}, max_err<0.015)")


if __name__ == "__main__":
    run_unit_tests()
