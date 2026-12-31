#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""End-to-end synthetic 3-layer Hy4.1-Flash STQ pack verifier.

Builds a real Hy4.1-Flash STQ pack (L0 sparse dense, L1 sparse MoE + Engram,
L2 SWA-512 MoE) with SPEC1 n=80 trunk/embed/lm_head, PAIR1 pair_major n={32,36}
routed experts, sym_i8_row Engram, and tokenizer.json. Runs the compiled static
ELF64 engine with both --pf-chunk 1 (serial) and --pf-chunk 4 (WMMA batched
prefill) and verifies exact greedy token parity against a NumPy reference.
"""

import argparse
import json
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[4] / "serving/stq"))
import stq_oracle as stq


def f32_to_bf16(x: np.ndarray) -> np.ndarray:
    u = np.asarray(x, dtype=np.float32).view(np.uint32)
    return ((u + np.uint32(0x7FFF) + ((u >> 16) & 1)) >> 16).astype(np.uint16)


def bf16_to_f32(u: np.ndarray) -> np.ndarray:
    return (u.astype(np.uint32) << 16).view(np.float32)


def write_safetensors(path: Path, tensors: dict):
    header = {}
    chunks = []
    off = 0
    dt_map = {
        "uint8": "U8",
        "int8": "I8",
        "uint16": "U16",
        "int32": "I32",
        "uint32": "U32",
        "float16": "F16",
        "float32": "F32",
        "bf16": "BF16",
    }
    for name, (arr, dt_key) in tensors.items():
        raw = np.ascontiguousarray(arr).tobytes()
        # Pad each tensor offset to 64 bytes for clean alignment
        pad = (64 - (off % 64)) % 64
        if pad:
            chunks.append(b"\x00" * pad)
            off += pad
        header[name] = {
            "dtype": dt_map[dt_key],
            "shape": list(arr.shape),
            "data_offsets": [off, off + len(raw)],
        }
        chunks.append(raw)
        off += len(raw)
    hdr_bytes = json.dumps(header, separators=(",", ":")).encode("utf-8")
    pad_h = (64 - ((8 + len(hdr_bytes)) % 64)) % 64
    hdr_bytes += b" " * pad_h
    with open(path, "wb") as f:
        f.write(struct.pack("<Q", len(hdr_bytes)))
        f.write(hdr_bytes)
        f.writelines(chunks)


def make_spec1_lin(rng, K, N, n=80, scale=0.05):
    it, ot = K // 16, N // 16
    # Full-rank 128x128 (8x8 distinct 16x16 tiles) tiled across K/128 x N/128 blocks
    # so H128 @ blk @ H128 is completely non-degenerate while ref decode stays fast.
    blk_tiles = rng.integers(0, 65536, size=(8, 8, n), dtype=np.uint16)
    tr = np.tile(blk_tiles, (it // 8, ot // 8, 1))
    suh = rng.uniform(-scale, scale, size=(K,)).astype(np.float16)
    svh = rng.uniform(-scale, scale, size=(N,)).astype(np.float16)
    return tr, suh, svh


def spec1_effective_w(tr, suh, svh, n=80):
    # Reconstruct effective 128x128 block W_blk = (H128 @ blk_inner @ H128).T
    blk_inner = np.empty((128, 128), dtype=np.float32)
    for ti in range(8):
        for to in range(8):
            t16 = stq.decode_tile_spec1(tr[ti, to, :], n, table="spec1-w15", width_bits=15)
            blk_inner[ti * 16 : (ti + 1) * 16, to * 16 : (to + 1) * 16] = (
                t16.view(np.float16).reshape(16, 16).astype(np.float32)
            )
    H = stq.HAD128_MAT.astype(np.float32)
    blk_eff = (H @ blk_inner @ H).T  # [128_out, 128_in]
    return blk_eff, suh.astype(np.float32), svh.astype(np.float32)


def apply_spec1_ref(x, eff_tuple):
    # x: [B, K] -> y: [B, N]
    blk, suh, svh = eff_tuple
    B, K = x.shape
    N = svh.shape[0]
    xs = (x * suh[None, :]).reshape(B, K // 128, 128).sum(axis=1)  # [B, 128]
    y128 = xs @ blk.T  # [B, 128]
    y = np.tile(y128, (1, N // 128)) * svh[None, :]
    return y.astype(np.float32)


def make_pair1_group(rng, cnt, n, scale=0.05):
    # U16 [cnt, 48, 96, 2, n] pair_major (K=1536, N=1536 -> IT=96, OT=96, OT/2=48)
    # Full-rank 128x128 block = [4 out-pairs, 8 in-tiles, 2, n] tiled across [12, 12]
    blk_pm = rng.integers(0, 65536, size=(1, 4, 8, 2, n), dtype=np.uint16)
    tr = np.tile(blk_pm, (cnt, 12, 12, 1, 1))
    suh = rng.uniform(-scale, scale, size=(cnt, 1536)).astype(np.float16)
    svh = rng.uniform(-scale, scale, size=(cnt, 1536)).astype(np.float16)
    return tr, suh, svh


def pair1_block_eff(blk_pm_4x8x2, n):
    blk_inner = np.empty((128, 128), dtype=np.float32)
    for op in range(4):
        for ti in range(8):
            for p in range(2):
                to = op * 2 + p
                t16 = stq.decode_tile_pair1(blk_pm_4x8x2[op, ti, p, :], n, width_bits=16)
                blk_inner[ti * 16 : (ti + 1) * 16, to * 16 : (to + 1) * 16] = (
                    t16.view(np.float16).reshape(16, 16).astype(np.float32)
                )
    H = stq.HAD128_MAT.astype(np.float32)
    return (H @ blk_inner @ H).T


def rmsnorm(x, w, eps):
    ms = np.mean(x.astype(np.float32) ** 2, axis=-1, keepdims=True)
    return (x / np.sqrt(ms + np.float32(eps))) * w


def sigmoid(x):
    return (1.0 / (1.0 + np.exp(-x.astype(np.float64)))).astype(np.float32)


def rope_interleaved(x, pos, inv_freqs):
    x0, x1 = x[..., 0::2], x[..., 1::2]
    th = pos[..., None].astype(np.float64) * inv_freqs.astype(np.float64)
    c, s = np.cos(th).astype(np.float32), np.sin(th).astype(np.float32)
    out = np.empty_like(x)
    out[..., 0::2] = x0 * c - x1 * s
    out[..., 1::2] = x0 * s + x1 * c
    return out


def make_minimal_tokenizer(path: Path):
    # Valid GPT-2 byte-level BPE tokenizer (all 256 canonical byte glyphs + BOS/EOS/PAD)
    bs = (
        list(range(ord("!"), ord("~") + 1))
        + list(range(ord("\xa1"), ord("\xac") + 1))
        + list(range(ord("\xae"), ord("\xff") + 1))
    )
    cs = list(bs)
    n = 0
    for b in range(256):
        if b not in bs:
            bs.append(b)
            cs.append(256 + n)
            n += 1
    vocab = {chr(c): b for b, c in zip(bs, cs)}
    vocab["<|startoftext|>"] = 120000
    vocab["<|pad|>"] = 120002
    vocab["<|eos|>"] = 120025
    tok = {
        "version": "1.0",
        "added_tokens": [
            {"id": 120000, "content": "<|startoftext|>", "special": True},
            {"id": 120002, "content": "<|pad|>", "special": True},
            {"id": 120025, "content": "<|eos|>", "special": True},
        ],
        "normalizer": None,
        "pre_tokenizer": {"type": "ByteLevel", "add_prefix_space": False},
        "model": {"type": "BPE", "vocab": vocab, "merges": []},
    }
    path.write_text(json.dumps(tok))


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--bin", required=True)
    ap.add_argument("--rate-n", type=int, default=80, choices=[80, 96])
    ap.add_argument("--keep-dir", default="")
    ap.add_argument("--extra-arg", action="append", default=[])
    args = ap.parse_args()

    rng = np.random.default_rng(20261229)
    n_trunk = args.rate_n
    D, V = 3072, 120832
    primes_small = [
        [101, 103, 107, 109, 113, 127, 131, 137, 139, 149, 151, 157, 163, 167, 173, 179],
        [181, 191, 193, 197, 199, 211, 223, 227, 229, 233, 239, 241, 251, 257, 263, 269],
        [271, 277, 281, 283, 293, 307, 311, 313, 317, 331, 337, 347, 349, 353, 359, 367],
        [373, 379, 383, 389, 397, 401, 409, 419, 421, 431, 433, 439, 443, 449, 457, 461],
    ]

    td_ctx = None
    if args.keep_dir:
        pdir = Path(args.keep_dir)
        pdir.mkdir(parents=True, exist_ok=True)
    else:
        td_ctx = tempfile.TemporaryDirectory(prefix="hy41_e2e_")
        pdir = Path(td_ctx.name)
    try:
        make_minimal_tokenizer(pdir / "tokenizer.json")
        cfg = {
            "model_type": "hy_v4_flash",
            "text_config": {
                "engram_layer_head_vocab_sizes": {
                    "2": [primes_small[0][:8], primes_small[0][8:]],
                    "12": [primes_small[1][:8], primes_small[1][8:]],
                    "22": [primes_small[2][:8], primes_small[2][8:]],
                    "32": [primes_small[3][:8], primes_small[3][8:]],
                }
            },
        }
        (pdir / "config.json").write_text(json.dumps(cfg))

        # Globals
        emb_tr, emb_suh, emb_svh = make_spec1_lin(rng, D, V, n=n_trunk, scale=0.3)
        # Distinguish tokens cleanly by varying emb_svh per token
        emb_svh = rng.uniform(-0.8, 0.8, size=(V,)).astype(np.float16)
        hd_tr, hd_suh, hd_svh = make_spec1_lin(rng, D, V, n=n_trunk, scale=0.2)
        hd_svh = rng.uniform(-1.0, 1.0, size=(V,)).astype(np.float16)
        hc_hd_fn = rng.normal(0, 0.01, (4, 12288)).astype(np.float32)
        hc_hd_bs = rng.normal(0, 0.1, (4,)).astype(np.float32)
        hc_hd_sc = np.array([0.8], dtype=np.float32)
        f_norm = f32_to_bf16(rng.uniform(0.8, 1.2, (D,)))

        write_safetensors(
            pdir / "model-globals.safetensors",
            {
                "model.embed_tokens.trellis": (emb_tr, "uint16"),
                "model.embed_tokens.suh": (emb_suh, "float16"),
                "model.embed_tokens.svh": (emb_svh, "float16"),
                "lm_head.trellis": (hd_tr, "uint16"),
                "lm_head.suh": (hd_suh, "float16"),
                "lm_head.svh": (hd_svh, "float16"),
                "model.hc_head.hc_head_fn": (hc_hd_fn, "float32"),
                "model.hc_head.hc_head_base": (hc_hd_bs, "float32"),
                "model.hc_head.hc_head_scale": (hc_hd_sc, "float32"),
                "model.norm.weight": (f_norm, "bf16"),
            },
        )

        # Reference weight store for 3 layers (0=sparse dense, 1=sparse MoE+Engram, 2=SWA MoE)
        emb_eff = spec1_effective_w(emb_tr, emb_suh, emb_svh, n=n_trunk)
        hd_eff = spec1_effective_w(hd_tr, hd_suh, hd_svh, n=n_trunk)

        lookup = np.arange(120818, dtype=np.int32)
        lookup[120002] = 0
        eng0_rows = sum(primes_small[0])
        eng0_i8 = rng.integers(-64, 64, size=(eng0_rows, 96), dtype=np.int8)
        eng0_sc = rng.uniform(0.02, 0.08, size=(eng0_rows,)).astype(np.float16)
        eng0_raw = np.zeros((eng0_rows, 98), dtype=np.uint8)
        eng0_raw[:, :96] = eng0_i8.view(np.uint8)
        eng0_raw[:, 96:98] = eng0_sc.view(np.uint8).reshape(eng0_rows, 2)
        write_safetensors(
            pdir / "engram-layer-01.safetensors",
            {
                "model.layers.1.engram_layer.multi_head_embedding.embedding.weight": (eng0_raw, "uint8"),
            },
        )

        layers_ref = []
        for L in range(3):
            is_sparse = L in (0, 1)
            H = 32 if is_sparse else 64
            tmap = {}
            lref = {"is_sparse": is_sparse, "H": H}
            pfx = f"model.layers.{L}."

            for tag in ("hc_attn_layer", "hc_mlp_layer"):
                fn = rng.normal(0, 0.01, (8, 12288)).astype(np.float32)
                bs = rng.normal(0, 0.1, (8,)).astype(np.float32)
                sc = np.array([0.8, 0.9], dtype=np.float32)
                tmap[f"{pfx}{tag}.hc_pre.hc_fn"] = (fn, "float32")
                tmap[f"{pfx}{tag}.hc_pre.hc_base"] = (bs, "float32")
                tmap[f"{pfx}{tag}.hc_pre.hc_scale"] = (sc, "float32")
                lref[tag] = (fn, bs, sc)

            for nm, dim in [
                ("input_layernorm.weight", D),
                ("post_attention_layernorm.weight", D),
                ("self_attn.q_a_layernorm.weight", 1024),
                ("self_attn.kv_a_layernorm.weight", 512),
                ("self_attn.post_proj_norm.weight", D),
            ]:
                w = f32_to_bf16(rng.uniform(0.8, 1.2, (dim,)))
                tmap[pfx + nm] = (w, "bf16")
                lref[nm] = bf16_to_f32(w)

            sink = rng.normal(-0.5, 0.5, (H,)).astype(np.float32)
            tmap[pfx + "self_attn.learnable_sink_param"] = (sink, "float32")
            lref["sink"] = sink

            kva = f32_to_bf16(rng.normal(0, 0.05, (576, D)))
            tmap[pfx + "self_attn.kv_a_proj_with_mqa.weight"] = (kva, "bf16")
            lref["kv_a"] = bf16_to_f32(kva)

            for nm, K, N in [
                ("self_attn.q_a_proj", D, 1024),
                ("self_attn.q_b_proj", 1024, H * 256),
                ("self_attn.kv_b_proj", 512, H * 448),
                ("self_attn.linear_gate", D, H * 256),
                ("self_attn.o_proj", H * 256, D),
            ]:
                tr, suh, svh = make_spec1_lin(rng, K, N, n=n_trunk, scale=0.05)
                tmap[f"{pfx}{nm}.trellis"] = (tr, "uint16")
                tmap[f"{pfx}{nm}.suh"] = (suh, "float16")
                tmap[f"{pfx}{nm}.svh"] = (svh, "float16")
                lref[nm] = spec1_effective_w(tr, suh, svh, n=n_trunk)

            if is_sparse:
                ip = pfx + "self_attn.compressed_indexer."
                for nm, sh, dt in [
                    ("query_projection.weight", (2048, 1024), "bf16"),
                    ("token_key_projection.weight", (128, D), "bf16"),
                    ("token_key_norm.weight", (128,), "bf16"),
                    ("head_weight_projection.weight", (16, D), "bf16"),
                    ("key_value_projection.weight", (128, 128), "float32"),
                    ("key_gate_projection.weight", (128, 128), "float32"),
                    ("intra_group_ape", (4, 128), "float32"),
                    ("key_norm.weight", (128,), "float32"),
                ]:
                    arr = rng.normal(0, 0.05, sh).astype(np.float32)
                    tmap[ip + nm] = (f32_to_bf16(arr), "bf16") if dt == "bf16" else (arr, "float32")

            if L == 0:
                for nm, K, N in [("mlp.gate_proj", D, 13824), ("mlp.up_proj", D, 13824), ("mlp.down_proj", 13824, D)]:
                    tr, suh, svh = make_spec1_lin(rng, K, N, n=n_trunk, scale=0.05)
                    tmap[f"{pfx}{nm}.trellis"] = (tr, "uint16")
                    tmap[f"{pfx}{nm}.suh"] = (suh, "float16")
                    tmap[f"{pfx}{nm}.svh"] = (svh, "float16")
                    lref[nm] = spec1_effective_w(tr, suh, svh, n=n_trunk)
                pfc = f32_to_bf16(rng.uniform(0.8, 1.2, (D,)))
                tmap[pfx + "mlp.post_fc2_norm.weight"] = (pfc, "bf16")
                lref["post_fc2"] = bf16_to_f32(pfc)
            else:
                rg = f32_to_bf16(rng.normal(0, 0.1, (512, D)))
                rb = rng.normal(0, 0.2, (512,)).astype(np.float32)
                tmap[pfx + "mlp.gate.weight"] = (rg, "bf16")
                tmap[pfx + "mlp.gate.e_score_correction_bias"] = (rb, "float32")
                lref["router_w"] = bf16_to_f32(rg)
                lref["router_b"] = rb
                for nm, K, N in [
                    ("mlp.routed_expert_down_proj", D, 1536),
                    ("mlp.routed_expert_up_proj", 1536, D),
                    ("mlp.shared_experts.gate_proj", D, 1536),
                    ("mlp.shared_experts.up_proj", D, 1536),
                    ("mlp.shared_experts.down_proj", 1536, D),
                ]:
                    tr, suh, svh = make_spec1_lin(rng, K, N, n=n_trunk, scale=0.05)
                    tmap[f"{pfx}{nm}.trellis"] = (tr, "uint16")
                    tmap[f"{pfx}{nm}.suh"] = (suh, "float16")
                    tmap[f"{pfx}{nm}.svh"] = (svh, "float16")
                    lref[nm] = spec1_effective_w(tr, suh, svh, n=n_trunk)
                cn = f32_to_bf16(rng.uniform(0.8, 1.2, (D,)))
                tmap[pfx + "mlp.combine_output_norm.weight"] = (cn, "bf16")
                lref["combine"] = bf16_to_f32(cn)

                # Routed PAIR1 pair_major shard (2 rate groups: g0=256 @ n=32, g1=256 @ n=36)
                moe_tmap = {}
                lref["routed"] = []
                for gidx, (cnt, rn) in enumerate([(256, 32), (256, 36)]):
                    g_tr, g_suh, g_svh = make_pair1_group(rng, cnt, rn, scale=0.05)
                    u_tr, u_suh, u_svh = make_pair1_group(rng, cnt, rn, scale=0.05)
                    d_tr, d_suh, d_svh = make_pair1_group(rng, cnt, rn, scale=0.05)
                    sw = f"{pfx}mlp.switch_mlp."
                    for pn, tr_, su_, sv_ in [
                        ("gate_proj", g_tr, g_suh, g_svh),
                        ("up_proj", u_tr, u_suh, u_svh),
                        ("down_proj", d_tr, d_suh, d_svh),
                    ]:
                        moe_tmap[f"{sw}{pn}.g{gidx}.trellis_pm"] = (tr_, "uint16")
                        moe_tmap[f"{sw}{pn}.g{gidx}.suh"] = (su_, "float16")
                        moe_tmap[f"{sw}{pn}.g{gidx}.svh"] = (sv_, "float16")
                    lref["routed"].append(
                        (
                            pair1_block_eff(g_tr[0, :4, :8, :, :], rn),
                            g_suh.astype(np.float32),
                            g_svh.astype(np.float32),
                            pair1_block_eff(u_tr[0, :4, :8, :, :], rn),
                            u_suh.astype(np.float32),
                            u_svh.astype(np.float32),
                            pair1_block_eff(d_tr[0, :4, :8, :, :], rn),
                            d_suh.astype(np.float32),
                            d_svh.astype(np.float32),
                        )
                    )
                write_safetensors(pdir / f"model-layer-{L:02d}.safetensors", moe_tmap)

            if L == 1:
                ep = pfx + "engram_layer."
                tmap[ep + "lookup_table"] = (lookup, "int32")
                hns = [f32_to_bf16(rng.uniform(0.8, 1.2, (96,))) for _ in range(16)]
                for j in range(16):
                    tmap[f"{ep}lookup_per_head_norms.{j}.weight"] = (hns[j], "bf16")
                vw = f32_to_bf16(rng.normal(0, 0.05, (D, 1536)))
                vb = f32_to_bf16(rng.normal(0, 0.05, (D,)))
                gm = f32_to_bf16(rng.uniform(0.8, 1.2, (D,)))
                tmap[ep + "value_proj.weight"] = (vw, "bf16")
                tmap[ep + "value_proj.bias"] = (vb, "bf16")
                tmap[ep + "unified_pre_gamma"] = (gm, "bf16")
                kws, kbs, nks, nqs, scs = [], [], [], [], []
                for c in range(4):
                    kw = f32_to_bf16(rng.normal(0, 0.05, (D, 1536)))
                    kb = f32_to_bf16(rng.normal(0, 0.05, (D,)))
                    nk = f32_to_bf16(rng.uniform(0.8, 1.2, (D,)))
                    nq = f32_to_bf16(rng.uniform(0.8, 1.2, (D,)))
                    sc = f32_to_bf16(rng.normal(0, 0.1, (D,)))
                    tmap[f"{ep}key_projs.{c}.weight"] = (kw, "bf16")
                    tmap[f"{ep}key_projs.{c}.bias"] = (kb, "bf16")
                    tmap[f"{ep}norm_key.{c}.weight"] = (nk, "bf16")
                    tmap[f"{ep}norm_query.{c}.weight"] = (nq, "bf16")
                    tmap[f"{ep}unified_per_hc_scales.{c}"] = (sc, "bf16")
                    kws.append(bf16_to_f32(kw))
                    kbs.append(bf16_to_f32(kb))
                    nks.append(bf16_to_f32(nk))
                    nqs.append(bf16_to_f32(nq))
                    scs.append(bf16_to_f32(sc))
                lref["engram"] = (
                    np.stack([bf16_to_f32(x) for x in hns]),
                    bf16_to_f32(vw),
                    bf16_to_f32(vb),
                    bf16_to_f32(gm),
                    kws,
                    kbs,
                    nks,
                    nqs,
                    scs,
                )

            write_safetensors(pdir / f"model-trunk-{L:02d}.safetensors", tmap)
            layers_ref.append(lref)

        # Compute NumPy reference greedy trajectory for prompt "Hi!" (BOS=120000 + 'H','i','!' = 4 tokens)
        prompt_ids = [120000, ord("H"), ord("i"), ord("!")]
        frq10k = (1.0 / (10000.0 ** (np.arange(0, 64, 2) / 64.0))).astype(np.float32)
        frq10m = (1.0 / (10000000.0 ** (np.arange(0, 64, 2) / 64.0))).astype(np.float32)

        # Engram L1 hash multipliers (NumPy PCG64 default_rng(10007 * 2))
        comp_vocab = int(lookup.max()) + 1
        bound = ((0x7FFFFFFFFFFFFFFF) // comp_vocab) // 2
        eng_rng = np.random.default_rng(10007 * 2)
        eng_mult = [int(eng_rng.integers(0, bound)) * 2 + 1 for _ in range(3)]
        eng_primes = primes_small[0]
        eng_offs = [sum(eng_primes[:j]) for j in range(16)]
        eng0_deq = eng0_i8.astype(np.float32) * eng0_sc.astype(np.float32)[:, None]

        # Precompute kv_b BF16 weights per layer (from SPEC1 on I_512)
        eye512 = np.eye(512, dtype=np.float32)
        kvb_layers = []
        for L in range(3):
            H = layers_ref[L]["H"]
            kvb_f = apply_spec1_ref(eye512, layers_ref[L]["self_attn.kv_b_proj"]).T  # [H*448, 512]
            kvb_layers.append(bf16_to_f32(f32_to_bf16(kvb_f)).reshape(H, 448, 512))

        # Run full autoregressive reference (4 prompt + 6 generated tokens)
        def ref_forward(seq_ids):
            T = len(seq_ids)
            # Embedding lookup: row r of W_embed = apply_spec1_ref(e_r) -> svh[r] * blk[r%128, :] * suh
            blk_e, suh_e, svh_e = emb_eff
            embs = np.zeros((T, D), dtype=np.float32)
            for t, tid in enumerate(seq_ids):
                embs[t] = svh_e[tid] * np.tile(blk_e[tid % 128], D // 128) * suh_e
            h = np.broadcast_to(embs[:, None, :], (T, 4, D)).copy()

            for L in range(3):
                lr = layers_ref[L]
                H = lr["H"]
                if L == 1:
                    hns, vw, vb, gm, kws, kbs, nks, nqs, scs = lr["engram"]
                    eps_e = np.finfo(np.float32).eps
                    u = np.zeros((T, 1536), dtype=np.float32)
                    live = np.ones((T,), dtype=np.float32)
                    for t in range(T):
                        c0 = int(lookup[seq_ids[t]])
                        c1 = int(lookup[seq_ids[t - 1]]) if t >= 1 else int(lookup[120002])
                        c2 = int(lookup[seq_ids[t - 2]]) if t >= 2 else int(lookup[120002])
                        r2 = ((c0 * eng_mult[0]) & 0xFFFFFFFFFFFFFFFF) ^ ((c1 * eng_mult[1]) & 0xFFFFFFFFFFFFFFFF)
                        r3 = r2 ^ ((c2 * eng_mult[2]) & 0xFFFFFFFFFFFFFFFF)
                        for hd in range(8):
                            rid = eng_offs[hd] + (r2 % eng_primes[hd])
                            u[t, hd * 96 : (hd + 1) * 96] = rmsnorm(eng0_deq[rid], hns[hd], eps_e)
                        for hd in range(8):
                            rid = eng_offs[8 + hd] + (r3 % eng_primes[8 + hd])
                            u[t, (8 + hd) * 96 : (9 + hd) * 96] = rmsnorm(eng0_deq[rid], hns[8 + hd], eps_e)
                    v = u @ vw.T + vb
                    yv = rmsnorm(v, gm, eps_e)
                    for c in range(4):
                        kc = rmsnorm(u @ kws[c].T + kbs[c], nks[c], eps_e)
                        qc = rmsnorm(h[:, c, :], nqs[c], eps_e)
                        dc = np.sum(kc * qc, axis=-1) / np.sqrt(3072.0)
                        gc = sigmoid(np.sign(dc) * np.sqrt(np.maximum(np.abs(dc), 1e-6)))
                        h[:, c, :] += live[:, None] * (gc[:, None] + scs[c][None, :]) * yv

                # Attn iHC pre
                fn, bs, sc = lr["hc_attn_layer"]
                flat = h.reshape(T, 12288)
                rsq = 1.0 / np.sqrt(np.mean(flat**2, axis=-1, keepdims=True) + 1e-5)
                m = (flat @ fn.T) * rsq
                pre = sigmoid(m[:, :4] * sc[0] + bs[:4]) + 1e-6
                post = 2.0 * sigmoid(m[:, 4:] * sc[1] + bs[4:]) + 1e-6
                x = rmsnorm(np.sum(pre[:, :, None] * h, axis=1), lr["input_layernorm.weight"], 1e-5)

                qa = apply_spec1_ref(x, lr["self_attn.q_a_proj"])
                qres = rmsnorm(qa, lr["self_attn.q_a_layernorm.weight"], 1e-5)
                qf = apply_spec1_ref(qres, lr["self_attn.q_b_proj"]).reshape(T, H, 256)
                kva = x @ lr["kv_a"].T
                ckv = bf16_to_f32(f32_to_bf16(rmsnorm(kva[:, :512], lr["self_attn.kv_a_layernorm.weight"], 1e-5)))
                frq = frq10m if lr["is_sparse"] else frq10k
                kpe = bf16_to_f32(f32_to_bf16(rope_interleaved(kva[:, 512:], np.arange(T), frq)))
                qf[:, :, 192:] = rope_interleaved(qf[:, :, 192:], np.arange(T)[:, None], frq)
                kvb = kvb_layers[L]
                qlat = np.einsum("thk,hkl->thl", qf[:, :, :192], kvb[:, :192, :])
                ulat = np.zeros((T, H, 512), dtype=np.float32)
                for t in range(T):
                    for hd in range(H):
                        s_sc = (qlat[t, hd] @ ckv[: t + 1].T + qf[t, hd, 192:] @ kpe[: t + 1].T) * 0.0625
                        all_s = np.append(s_sc, lr["sink"][hd])
                        ex = np.exp(all_s - np.max(all_s))
                        ulat[t, hd] = (ex[:-1] / np.sum(ex)) @ ckv[: t + 1]
                gate = apply_spec1_ref(x, lr["self_attn.linear_gate"])
                vg = np.einsum("thl,hvl->thv", ulat, kvb[:, 192:, :]).reshape(T, H * 256) * sigmoid(gate)
                oo = rmsnorm(apply_spec1_ref(vg, lr["self_attn.o_proj"]), lr["self_attn.post_proj_norm.weight"], 1e-5)
                h = h + post[:, :, None] * oo[:, None, :]

                # MLP iHC pre
                fn, bs, sc = lr["hc_mlp_layer"]
                flat = h.reshape(T, 12288)
                rsq = 1.0 / np.sqrt(np.mean(flat**2, axis=-1, keepdims=True) + 1e-5)
                m = (flat @ fn.T) * rsq
                pre = sigmoid(m[:, :4] * sc[0] + bs[:4]) + 1e-6
                post = 2.0 * sigmoid(m[:, 4:] * sc[1] + bs[4:]) + 1e-6
                x = rmsnorm(np.sum(pre[:, :, None] * h, axis=1), lr["post_attention_layernorm.weight"], 1e-5)

                if L == 0:
                    dg = apply_spec1_ref(x, lr["mlp.gate_proj"])
                    du = apply_spec1_ref(x, lr["mlp.up_proj"])
                    dd = apply_spec1_ref((dg * sigmoid(dg)) * du, lr["mlp.down_proj"])
                    mo = rmsnorm(dd, lr["post_fc2"], 1e-5)
                else:
                    lg = x @ lr["router_w"].T
                    s = sigmoid(lg)
                    ch = s + lr["router_b"][None, :]
                    picks = np.argsort(-ch, axis=-1, kind="stable")[:, :16]
                    ps = np.take_along_axis(s, picks, axis=-1)
                    pw = (ps / (np.sum(ps, axis=-1, keepdims=True) + 1e-20)) * np.float32(3.998)
                    lat = apply_spec1_ref(x, lr["mlp.routed_expert_down_proj"])
                    routed = np.zeros((T, 1536), dtype=np.float32)
                    for t in range(T):
                        for k in range(16):
                            eid = int(picks[t, k])
                            gidx = 0 if eid < 256 else 1
                            le = eid if gidx == 0 else eid - 256
                            gb, gsu, gsv, ub, usu, usv, db, dsu, dsv = lr["routed"][gidx]
                            g_o = apply_spec1_ref(lat[t : t + 1], (gb, gsu[le], gsv[le]))
                            u_o = apply_spec1_ref(lat[t : t + 1], (ub, usu[le], usv[le]))
                            g_c = np.minimum(g_o, 10.0)
                            u_c = np.clip(u_o, -10.0, 10.0)
                            act = (g_c * sigmoid(g_c)) * u_c
                            d_o = apply_spec1_ref(act, (db, dsu[le], dsv[le]))
                            routed[t] += pw[t, k] * d_o[0]
                    up = apply_spec1_ref(routed, lr["mlp.routed_expert_up_proj"])
                    sg = apply_spec1_ref(x, lr["mlp.shared_experts.gate_proj"])
                    su = apply_spec1_ref(x, lr["mlp.shared_experts.up_proj"])
                    sh = apply_spec1_ref((sg * sigmoid(sg)) * su, lr["mlp.shared_experts.down_proj"])
                    mo = rmsnorm(up + sh, lr["combine"], 1e-5)
                h = h + post[:, :, None] * mo[:, None, :]

            # Final hc_head + model.norm + lm_head on last token
            flat = h[-1:].reshape(1, 12288)
            rsq = 1.0 / np.sqrt(np.mean(flat**2, axis=-1, keepdims=True) + 1e-5)
            m = (flat @ hc_hd_fn.T) * rsq
            pre = sigmoid(m * hc_hd_sc[0] + hc_hd_bs) + 1e-6
            xf = rmsnorm(np.sum(pre[:, :, None] * h[-1:], axis=1), bf16_to_f32(f_norm), 1e-5)
            logits = apply_spec1_ref(xf, hd_eff)[0]
            return int(np.argmax(logits))

        ref_ids = []
        cur = list(prompt_ids)
        for _ in range(6):
            nt = ref_forward(cur)
            ref_ids.append(nt)
            cur.append(nt)
        print(f"Python ref (n={n_trunk}) greedy IDs: {ref_ids}")

        # Run compiled binary with --pf-chunk 1 (serial) and --pf-chunk 4 (WMMA prefill)
        for pfc in (1, 4):
            cmd = [
                args.bin,
                "--model",
                str(pdir),
                "--prompt",
                "Hi!",
                "--max-tokens",
                "6",
                "--smoke-layers",
                "3",
                "--pf-chunk",
                str(pfc),
                "--dump-ids",
            ] + args.extra_arg
            proc = subprocess.run(cmd, text=True, capture_output=True, check=False)
            if proc.returncode != 0:
                raise RuntimeError(
                    f"Command failed (rc={proc.returncode}): {' '.join(cmd)}\n"
                    f"--- STDOUT ---\n{proc.stdout}\n--- STDERR ---\n{proc.stderr}"
                )
            out = proc.stdout
            got_ids = None
            for line in out.splitlines():
                if line.startswith("Generated IDs:"):
                    got_ids = [int(x) for x in line.split(":", 1)[1].strip().split()]
            print(f"Engine (n={n_trunk}, pf_chunk={pfc}) IDs: {got_ids}")
            assert got_ids == ref_ids, f"MISMATCH (n={n_trunk}, pf_chunk={pfc}): got {got_ids} vs ref {ref_ids}\n{out}"
        print(f"HY41_E2E_SYNTHETIC_PASS (n={n_trunk}, serial & batched prefill 6/6 exact match)")
    finally:
        if td_ctx is not None:
            td_ctx.cleanup()


if __name__ == "__main__":
    main()
