#!/usr/bin/env python3
"""Generate fixed-seed deterministic DSpark test vectors from local checkpoint.

Strictly CPU-only, capped at 8 threads. Saves:
  - dspark_test_vectors.npz
  - dspark_test_vectors_summary.json
"""

from __future__ import annotations

import hashlib
import json
import os
import time

# Enforce CPU-only and <= 8 threads before numpy import
for _var in (
    "OMP_NUM_THREADS",
    "OPENBLAS_NUM_THREADS",
    "MKL_NUM_THREADS",
    "BLIS_NUM_THREADS",
    "VECLIB_MAXIMUM_THREADS",
    "NUMEXPR_NUM_THREADS",
):
    os.environ[_var] = "8"
os.environ["CUDA_VISIBLE_DEVICES"] = ""
os.environ["HIP_VISIBLE_DEVICES"] = ""
os.environ["ROCR_VISIBLE_DEVICES"] = ""

import numpy as np  # noqa: E402

from dspark_reference import (  # noqa: E402
    MiniMaxM31DSparkReference,
    run_unit_tests,
    verify_greedy,
    verify_probabilistic_block,
    verify_probabilistic_token,
)

SPEC_REPO = "https://github.com/vllm-project/vllm"
SPEC_COMMIT = "243ad344ad2d58bfdf5e87178e60bdea4c669fb2"
SPEC_FILES = [
    "vllm/models/minimax_m3/common/dspark.py",
    "vllm/model_executor/models/qwen3_dspark.py",
    "vllm/model_executor/models/qwen3_dflash.py",
    "vllm/config/speculative.py",
    "vllm/v1/worker/gpu/spec_decode/dspark/speculator.py",
    "vllm/v1/worker/gpu/spec_decode/dflash/speculator.py",
    "vllm/v1/worker/gpu/spec_decode/rejection_sampler_utils.py",
    "tests/models/minimax_m3/test_dspark_drafter.py",
]
MODEL_DIR = os.environ.get("MINIMAX_MODEL_DIR", "")
OUT_DIR = os.environ.get("DSPARK_OUT_DIR", str(Path(__file__).resolve().parent))
SEED = 20261215


def main() -> None:
    t0 = time.time()
    print("[1/4] Running unit tests...")
    run_unit_tests()

    print(f"[2/4] Loading DSpark checkpoint from {MODEL_DIR}/dspark (CPU, <=8 threads)...")
    ref = MiniMaxM31DSparkReference(MODEL_DIR)
    print(f"Loaded in {time.time() - t0:.2f}s. Config: {ref.cfg}")

    rng = np.random.default_rng(SEED)

    # ------------------------------------------------------------------
    # Case 1: Short context (T_ctx = 8, positions 0..7), greedy (temp=0)
    # ------------------------------------------------------------------
    t1 = time.time()
    c1_aux = rng.normal(0.0, 0.5, size=(8, 5, ref.cfg.hidden_size)).astype(np.float32)
    c1_pos = np.arange(0, 8, dtype=np.int64)
    c1_last_token = 1234
    c1 = ref.draft_step(
        c1_aux, c1_pos, last_token=c1_last_token, query_start_pos=8,
        temperature=0.0, seed=SEED, return_full_logits=True,
    )
    # Reproducibility check
    c1_repeat = ref.draft_step(
        c1_aux, c1_pos, last_token=c1_last_token, query_start_pos=8,
        temperature=0.0, seed=SEED, return_full_logits=False,
    )
    assert np.array_equal(c1["draft_tokens"], c1_repeat["draft_tokens"])
    assert np.array_equal(c1["confidence_probs"], c1_repeat["confidence_probs"])
    assert np.array_equal(c1["head_hidden"], c1_repeat["head_hidden"])
    print(f"Case 1 (short greedy, T_ctx=8) done in {time.time() - t1:.2f}s: "
          f"tokens={c1['draft_tokens'].tolist()} conf={np.round(c1['confidence_probs'], 4).tolist()}")

    # ------------------------------------------------------------------
    # Case 2: Sliding-window boundary (positions [0..3, 4096..4103], query_start=4104)
    # Positions 0..3 are OUTSIDE the 4096 left sliding window for queries 4104..4110,
    # directly testing sliding-window masking and high-position RoPE!
    # ------------------------------------------------------------------
    t2 = time.time()
    c2_aux = rng.normal(0.0, 0.5, size=(12, 5, ref.cfg.hidden_size)).astype(np.float32)
    c2_pos = np.array([0, 1, 2, 3, 4096, 4097, 4098, 4099, 4100, 4101, 4102, 4103], dtype=np.int64)
    c2_last_token = 5678
    c2 = ref.draft_step(
        c2_aux, c2_pos, last_token=c2_last_token, query_start_pos=4104,
        temperature=0.0, seed=SEED + 1, return_full_logits=False,
    )
    # Also prove positions 0..3 are truly masked out by zeroing/perturbing them!
    c2_aux_pert = c2_aux.copy()
    c2_aux_pert[:4] = 99.0
    c2_check = ref.draft_step(
        c2_aux_pert, c2_pos, last_token=c2_last_token, query_start_pos=4104,
        temperature=0.0, seed=SEED + 1, return_full_logits=False,
    )
    assert np.array_equal(c2["head_hidden"], c2_check["head_hidden"]), "Sliding window failed to mask pos 0..3!"
    print(f"Case 2 (sliding-window boundary pos=4104) done in {time.time() - t2:.2f}s (window mask verified exact): "
          f"tokens={c2['draft_tokens'].tolist()} conf={np.round(c2['confidence_probs'], 4).tolist()}")

    # ------------------------------------------------------------------
    # Case 3: Probabilistic sampling (temp=1.0, top_p=0.95) + Accept/Reject vectors
    # Uses Case 1's head_hidden and full draft_logits plus fixed-seed synthetic target logits.
    # ------------------------------------------------------------------
    t3 = time.time()
    c3 = ref.sample_markov_and_confidence(
        c1["head_hidden"], last_token=c1_last_token, temperature=1.0, seed=SEED + 2, return_full_logits=True
    )
    # Build compact full-vocab target logits (8 x V) by perturbing Case 3's draft logits on top candidates
    # and adding realistic noise so some tokens accept and some reject cleanly.
    v_size = ref.cfg.vocab_size
    # Use a compact 1024-vocab slice for fast, exact accept/reject verification vectors AND full-vocab greedy check!
    # Full-vocab greedy verify vector: force first 3 tokens to match target argmax, 4th to mismatch.
    target_logits_full = c1["draft_logits"].copy()
    target_logits_full = np.vstack([target_logits_full, target_logits_full[-1:]])  # [8, V]
    # Perturb step 3 so target argmax flips to token 42
    target_logits_full[3, 42] = float(np.max(target_logits_full[3])) + 5.0
    # Perturb bonus row 7 so target argmax is token 99
    target_logits_full[7, 99] = float(np.max(target_logits_full[7])) + 5.0
    ar_greedy_partial = verify_greedy(target_logits_full, c1["draft_tokens"])
    assert ar_greedy_partial["accepted_length"] == 3
    assert int(ar_greedy_partial["emitted_tokens"][-1]) == 42

    # Full-accept greedy check
    target_logits_all_acc = target_logits_full.copy()
    target_logits_all_acc[3] = c1["draft_logits"][3]
    ar_greedy_full = verify_greedy(target_logits_all_acc, c1["draft_tokens"])
    assert ar_greedy_full["accepted_length"] == 7
    assert int(ar_greedy_full["emitted_tokens"][-1]) == 99

    # Compact V=256 probabilistic accept/reject vectors (saved in full inside .npz for exact kernel comparison)
    rng_ar = np.random.default_rng(SEED + 3)
    v_small = 256
    ar_draft_logits_s = rng_ar.normal(0.0, 2.0, size=(7, v_small)).astype(np.float32)
    ar_target_logits_s = (np.vstack([ar_draft_logits_s, rng_ar.normal(0.0, 2.0, size=(1, v_small))])
                          + rng_ar.normal(0.0, 0.7, size=(8, v_small))).astype(np.float32)
    ar_draft_tokens_s = np.argmax(ar_draft_logits_s, axis=-1).astype(np.int64)
    u_acc_fixed = np.array([0.15, 0.42, 0.73, 0.28, 0.61, 0.89, 0.33], dtype=np.float64)
    u_res_fixed = 0.517

    ar_greedy_s = verify_greedy(ar_target_logits_s, ar_draft_tokens_s)
    ar_token_s = verify_probabilistic_token(
        ar_target_logits_s, ar_draft_logits_s, ar_draft_tokens_s,
        temperature=1.0, top_p=0.95, u_accept=u_acc_fixed, u_resample=u_res_fixed,
    )
    ar_block_s = verify_probabilistic_block(
        ar_target_logits_s, ar_draft_logits_s, ar_draft_tokens_s,
        temperature=1.0, top_p=0.95, u_accept=u_acc_fixed, u_resample=u_res_fixed,
    )
    print(f"Case 3 (probabilistic + accept/reject) done in {time.time() - t3:.2f}s: "
          f"prob_tokens={c3['draft_tokens'].tolist()} "
          f"ar_greedy_al={ar_greedy_s['accepted_length']} "
          f"ar_token_al={ar_token_s['accepted_length']} "
          f"ar_block_al={ar_block_s['accepted_length']}")

    # ------------------------------------------------------------------
    # Save .npz test vectors and JSON summary
    # ------------------------------------------------------------------
    print("[3/4] Saving deterministic test vectors...")
    npz_path = os.path.join(OUT_DIR, "dspark_test_vectors.npz")
    np.savez(
        npz_path,
        # Case 1 (short context, greedy)
        c1_aux_hidden=c1_aux,
        c1_context_positions=c1_pos,
        c1_last_token=np.int64(c1_last_token),
        c1_query_start_pos=np.int64(8),
        c1_query_ids=c1["query_ids"],
        c1_query_positions=c1["query_positions"],
        c1_ctx_fc=c1["ctx_fc"],
        c1_ctx_norm=c1["ctx_norm"],
        c1_ctx_k_l0=c1["ctx_k"][0],
        c1_ctx_v_l0=c1["ctx_v"][0],
        c1_layer_outputs=np.stack(c1["layer_outputs"], axis=0),
        c1_head_hidden=c1["head_hidden"],
        c1_markov_embeds=c1["markov_embeds"],
        c1_draft_tokens=c1["draft_tokens"],
        c1_confidence_logits=c1["confidence_logits"],
        c1_confidence_probs=c1["confidence_probs"],
        c1_top8_ids=c1["top8_ids"],
        c1_top8_logits=c1["top8_logits"],
        # Case 2 (sliding window boundary, greedy)
        c2_aux_hidden=c2_aux,
        c2_context_positions=c2_pos,
        c2_last_token=np.int64(c2_last_token),
        c2_query_start_pos=np.int64(4104),
        c2_head_hidden=c2["head_hidden"],
        c2_markov_embeds=c2["markov_embeds"],
        c2_draft_tokens=c2["draft_tokens"],
        c2_confidence_logits=c2["confidence_logits"],
        c2_confidence_probs=c2["confidence_probs"],
        c2_top8_ids=c2["top8_ids"],
        c2_top8_logits=c2["top8_logits"],
        # Case 3 (probabilistic draft + accept/reject V=256)
        c3_prob_draft_tokens=c3["draft_tokens"],
        c3_prob_confidence_logits=c3["confidence_logits"],
        c3_prob_confidence_probs=c3["confidence_probs"],
        c3_prob_markov_embeds=c3["markov_embeds"],
        ar_draft_logits=ar_draft_logits_s,
        ar_target_logits=ar_target_logits_s,
        ar_draft_tokens=ar_draft_tokens_s,
        ar_u_accept=u_acc_fixed,
        ar_u_resample=np.float64(u_res_fixed),
        ar_greedy_emitted=ar_greedy_s["emitted_tokens"],
        ar_greedy_accepted_length=np.int64(ar_greedy_s["accepted_length"]),
        ar_token_emitted=ar_token_s["emitted_tokens"],
        ar_token_accepted_length=np.int64(ar_token_s["accepted_length"]),
        ar_block_emitted=ar_block_s["emitted_tokens"],
        ar_block_accepted_length=np.int64(ar_block_s["accepted_length"]),
        ar_block_p_vals=ar_block_s["p_vals"],
        ar_block_res_mass=ar_block_s["res_mass"],
        ar_block_h_vals=ar_block_s["h_vals"],
    )
    sha256_npz = hashlib.sha256(open(npz_path, "rb").read()).hexdigest()

    summary = {
        "spec_repo": SPEC_REPO,
        "spec_commit": SPEC_COMMIT,
        "spec_files": SPEC_FILES,
        "checkpoint_dir": os.path.join(MODEL_DIR, "dspark"),
        "seed": SEED,
        "cpu_threads_cap": 8,
        "npz_file": npz_path,
        "npz_sha256": sha256_npz,
        "npz_bytes": os.path.getsize(npz_path),
        "case1_short_greedy": {
            "T_ctx": 8,
            "context_positions": c1_pos.tolist(),
            "last_token": c1_last_token,
            "query_start_pos": 8,
            "draft_tokens": c1["draft_tokens"].tolist(),
            "confidence_logits": [float(x) for x in c1["confidence_logits"]],
            "confidence_probs": [float(x) for x in c1["confidence_probs"]],
            "head_hidden_l2_norms": [float(np.linalg.norm(c1["head_hidden"][i])) for i in range(7)],
        },
        "case2_sliding_window_boundary_greedy": {
            "T_ctx": 12,
            "context_positions": c2_pos.tolist(),
            "last_token": c2_last_token,
            "query_start_pos": 4104,
            "window_mask_verified_exact": True,
            "draft_tokens": c2["draft_tokens"].tolist(),
            "confidence_logits": [float(x) for x in c2["confidence_logits"]],
            "confidence_probs": [float(x) for x in c2["confidence_probs"]],
            "head_hidden_l2_norms": [float(np.linalg.norm(c2["head_hidden"][i])) for i in range(7)],
        },
        "case3_probabilistic_and_accept_reject": {
            "draft_temp": 1.0,
            "draft_seed": SEED + 2,
            "prob_draft_tokens": c3["draft_tokens"].tolist(),
            "prob_confidence_probs": [float(x) for x in c3["confidence_probs"]],
            "ar_vocab_size": v_small,
            "ar_temperature": 1.0,
            "ar_top_p": 0.95,
            "ar_greedy_accepted_length": int(ar_greedy_s["accepted_length"]),
            "ar_greedy_emitted": ar_greedy_s["emitted_tokens"].tolist(),
            "ar_token_accepted_length": int(ar_token_s["accepted_length"]),
            "ar_token_emitted": ar_token_s["emitted_tokens"].tolist(),
            "ar_block_accepted_length": int(ar_block_s["accepted_length"]),
            "ar_block_emitted": ar_block_s["emitted_tokens"].tolist(),
            "ar_block_p_vals": [float(x) for x in ar_block_s["p_vals"]],
            "ar_block_h_vals": [float(x) for x in ar_block_s["h_vals"]],
        },
    }
    sum_path = os.path.join(OUT_DIR, "dspark_test_vectors_summary.json")
    with open(sum_path, "w") as f:
        json.dump(summary, f, indent=2)
    ref.close()
    print(f"[4/4] Done in {time.time() - t0:.2f}s. Saved {npz_path} ({os.path.getsize(npz_path)/1e6:.2f} MB, sha256={sha256_npz[:16]}...)")


if __name__ == "__main__":
    main()
