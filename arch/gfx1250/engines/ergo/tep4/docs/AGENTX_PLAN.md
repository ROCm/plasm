# Ergo TEP4 on plasm: what a full AgentX run needs

Status 2026-12-17: the decode/verify kernels of every target layer pass on MI455X and run as a layer pipeline over
xGMI (`hwtest/ergo_layer_test.py`). Nothing yet loads real weights, runs a forward pass end to end, or serves
requests. This file lists what a realistic AgentX run needs, what exists, and the order to build it.

## The run

AgentX is aiperf's `inferencex-agentx-mvp` scenario (client image `agentx-client:1016` on e15-06; see
`scripts/agentx_run.sh`): OpenAI `/v1/chat/completions`, streaming, on port 8000; dataset
`semianalysis_cc_traces_weka_062126_256k` (downloaded from the HF hub at run time); `--max-context-length 163840`;
`--use-server-token-count`; `ignore_eos`; temperature 1.0, top_p 0.99 (Ergo's generation_config); multi-turn
agentic sessions whose tool-call delays hold client slots. Throughput uses synthetic acceptance at the golden AL of
the chosen DSpark draft length (InferenceX golden_al_distribution; K is ours, 1..8; AMD's vLLM recipe uses K=6,
which is what the kernels assume: 7 verify rows). A real-verification acceptance-length gate runs first.

Realistic serving means: continuous batching with chunked prefill, prefix reuse across turns, and KV cache offload
to host DRAM for idle sessions.

Workload (aiperf smoke run 2026-12-17 against `scripts/mock_engine.py` behind the proxy, concurrency 4): the dataset
downloads from the HF hub (`semianalysisai/cc-traces-weka-062126-256k`, anonymous; set HF_TOKEN to avoid
throttling); 263 of 393 traces exceed 163840 tokens and are dropped. Per request, input (context) p50 49-66K,
p90 71-89K, p99 80-95K tokens; output p50 92-128, p90 160-2100, p99 350-5000 tokens. 45 requests, 0 errors: the
client, proxy, chat template, streaming and usage path works end to end. So the run is long-context and
prefill/prefix-reuse heavy with short outputs: prefill throughput and cross-turn KV reuse (and its host offload
at high concurrency) matter as much as decode.

## Sizing (per GPU, TEP4)

| Item | Size |
| --- | --- |
| HBM | 432 GiB |
| Weights (584 GB checkpoint / 4, attention TP4, experts EP4) | ~146 GB |
| Global-layer KV (16 layers, FP8, 2 KV heads x 128) | 8 KB a token: 1.3 GB at 160K context |
| Sliding-window KV (48 layers, BF16, window 512) | 12.6 MB a sequence, fixed |
| DSpark drafter KV (5 layers, BF16, window 32768) | up to ~0.3 GB a sequence |
| Host DRAM (whole box) | 1 TB, ~850 GB available |

About 250 GB per GPU is left for KV and workspace: ~190 sequences at a full 160K context, far more at AgentX's
typical lengths. Host DRAM holds the idle sessions; a resumed session needs its global KV back plus the last 512
tokens of sliding-window KV (or a re-prefill of those 512 tokens).

## What exists

| Piece | Where | State |
| --- | --- | --- |
| Decode/verify kernels, all target layers | `kernels/`, `gluon/` | pass, timed (DESIGN.md) |
| Cross-GPU Lamport transport, layer pipeline | `hwtest/ergo_layer_test.py` | pass on 3 GPUs (4 ranks) |
| Spec acceptance (standard rejection), capture, drafter QKV/SwiGLU/down | `gluon/spec_sample.py`, ... | pass |
| OpenAI proxy: HF tokenizer + chat template + usage + SSE | `serving/openai_proxy.py --hf-tokenizer` | exact vs HF on Ergo (chat template, 200 encode and 300 decode round trips; 2026-12-17), forwards top_p |
| AgentX launcher, mock engine | `scripts/agentx_run.sh`, `scripts/mock_engine.py` | client + proxy + mock pass an aiperf smoke run |
| Serving core: paged KV (full + SWA), radix prefix cache, scheduler | `serving/*.asm` | used by muse_spark |
| **Muse Spark TP4 serving engine (the base to fork)** | `engines/muse_spark/` (`make SPX_TP4=1`; `serving/SPX_TP4_NOTES.md`) | 4-GPU TP4/EP4; continuous batching verify + batched DFlash2 drafting (c <= 64); chunked prefill (1024-token chunks); 4.19M-token paged KV pool + 524K-node radix cache; prompts up to 1M tokens; token-id HTTP serve (`muse_serve_816b.asm`) that the proxy fronts; zero-libc multi-shard safetensors loader. Greedy + JSON-FSM decoding only; no host KV offload |
| C OpenAI server | `serving/plasm_serve.c` | prototype: max_tokens <= 128, <= 128 requests, no sampling params |
| Tensor manifests of the checkpoints | `docs/ergo_tensors.txt`, `docs/ergo_dspark_tensors.txt` | names, dtypes, shapes, shards |

## Gaps, in build order

1. **Weight loader** (no GPU needed to write; manifests in docs/). Per rank: wqkv rows of 16 q + 2 k + 2 v heads
   (heads ordered q, k, v), wo columns; q/k norms; layer-0 dense MLP (up rows / down columns 8192 a rank); experts
   64 a rank: `up_proj` U8 [256, 4096, 4096] + `up_proj_scale` [256, 4096, 256], `down_proj` [256, 8192, 2048] +
   scale [256, 8192, 128] into moe_gemm.py's preshuffled layout (hwtest's shuffle, ergo_hwtest.py ~line 121) and
   scale layout; `gate_kernel` BF16 [8192, 256] transposed to [256, 8192]; `router_bias`; `expert_output_norm.scale`
   rows of the rank's experts; shared up/down TP4; `tok_embeddings` is **F32** [262144, 8192] (the embed kernel
   reads BF16 today: add an F32 path, HF uses the F32 table); `output` BF16 vocab shard 65536 a rank; norms and
   residual scales. Drafter: 6.1 GB BF16. Load 584 GB in parallel from /mnt/data (NVMe), pinned staging.
2. **Engine: fork the Muse Spark TP4 engine**, not a new one. Muse matches Ergo's shape closely (hidden 8192, MoE
   intermediate 4096, 256 experts top-8, per-GPU QKV 2560 = 16 q + 2 k + 2 v heads x 128 at TP4, hybrid SWA+RoPE /
   full+NoPE attention, MXFP4 experts, a block drafter fed by target taps, Lamport transport). Keep its serve
   layer, scheduler / radix / paged-KV integration, continuous batching control flow, chunked-prefill driver,
   batched drafting loop and loader mechanics. Change what is model-specific:
   - loader tensor map (gap 1): fused wqkv with no attention gate, stacked U8 experts with `up_proj` only (relu^2,
     no gate), shared expert, layer-0 dense MLP, F32 embedding, router `gate_kernel` [H, E], per-expert output-norm
     scales, post norms and residual scales; vocab 262144 (Muse 202048);
   - per-layer dispatch: Ergo has no attention gate, no LM-head softcap, relu^2 experts, a shared expert, the
     per-expert output RMSNorm in combine, the sigmoid residual mix with post norms, FP8 KV on global layers only,
     GPT-J RoPE, window 512 -- dispatch the Ergo kernels here (`kernels/`, kernarg layouts in the .inc files)
     where Muse's differ;
   - DSpark instead of DFlash2: taps [1, 16, 31, 46, 61], fc 5 x 8192 -> 8192, Markov head, confidence head,
     window 32768;
   - sampling (gap 4) and host offload (gap 6), which Muse lacks too; build the offload in serving/ so both use it.
   The proxy's backend protocol: `POST /v1/completions` {prompt_token_ids, max_tokens, stream: true, ignore_eos,
   temperature, top_p} -> SSE `data: {"choices":[{"text":"<space-separated token ids>"}]}` ... `data: [DONE]`,
   header `X-Plasm-Radix-Hit-Tokens` (check muse_serve_816b.asm's SSE format against it). First milestone: greedy
   decode of one prompt on real weights matching HF.
3. **Prefill.** AgentX prompts are long (up to 160K). Muse's chunked-prefill driver (`muse_prefill_chunked.asm`,
   with `k_gqa_chunked_prefill_wmma_bf16`) is the template; Ergo needs FP8-KV global and window-512 SWA variants.
   Chunked prefill reuses the dense and MoE GEMMs (M is a
   runtime argument), QKV (+ RoPE positions, KV staging/scatter) and the boundary / all-gather kernels (rows a rank
   = chunk / 4). Missing: prefill attention for global layers (FP8 KV, causal, long context) and sliding-window
   layers (window 512); aiter's unified_attention 2-D/3-D Gluon kernels cover general query lengths (the forks
   here bake SEQLEN_Q = 7 / SPEC_DECODE). Tune GEMM configs for large M (the 448-row configs are decode-tuned).
4. **Sampling**: temperature + top-p 0.99 for target and draft (probabilistic drafting, block rejection to match
   the golden curve used), plus **synthetic acceptance** for throughput runs (vLLM's minimum-variance per-position
   schedule for the golden AL; accepted positions emit the real draft tokens). Recipes must not hard-code AL, and
   the srt connector does not drive plasm: implement it as a server option fed from the committed curve.
5. **DSpark drafter** rest: fc (5 x 8192 -> 8192) + hidden_norm, context KV injection, drafter attention (neox
   RoPE, window 32768), Markov head (rank-256: W2 . W1[prev] over the 262144 vocab), confidence head.
6. **KV tiers and host offload.** GPU pool: global layers FP8 pages of 128 tokens (the verify attention's page),
   sliding-window BF16 pages of 64 as a per-request ring (only the last 512 tokens live), drafter KV. Radix tree
   over 128-token blocks: entries point at GPU pages or host offsets. Offload on session idle and on pool pressure
   (LRU), write-back of global KV blocks plus the sliding-window tail; prefetch when a new turn arrives, before its
   prefill chunk runs. Transfer by a copy kernel reading/writing host memory mapped into the GPU (GTT / userptr),
   or SDMA. Measured 2026-12-17 (one GPU, host GTT memory from `kfd_mgpu_alloc_vram` with KFD_MEM_GTT |
   WRITABLE | PUBLIC, cached or coherent-uncached alike): a kernel reading host memory ~98 GB/s; writing it ~105
   GB/s with contiguous 512 B-a-wave stores (ag_consume's copy-out) but only ~17 GB/s with scattered 16 B row
   pieces (the embed pushes). So offload/restore copy kernels must stream wide contiguous blocks: ~13 ms a
   direction for a 160K session's 1.3 GB a GPU, versus seconds to re-prefill. Not yet measured: 4 GPUs at once,
   and SDMA.
7. **Validation**: greedy and sampled outputs against HF on real weights; GSM8K-style accuracy; the AL gate
   (SPEED-Bench coding prompts at concurrency 64 with real verification against the golden AL for K).

## Tomorrow (all 4 GPUs after the resets)

Day session, in order: (a) 4-GPU host<->GPU bandwidth (one GPU done: ~100 GB/s each way); (b) loader + one real-weight layer
against HF (needs the loader from the night); (c) full decode forward of one request, greedy, vs HF; (d) proxy +
engine for a single chat request; (e) prefill kernels; then (f) a short AgentX point with
`scripts/agentx_run.sh` before offload and DSpark land, to shake out the protocol.

Night agent (no gfx1250): fork muse_spark's TP4 engine into engines/ergo (2), loader map (1) against the
manifests, prefill
attention forks (3) compiled offline, top-p + synthetic acceptance (4), offload data structures (6).
