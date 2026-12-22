# Ergo serving engine: fork of the Muse Spark TP4 engine

State on 2026-12-18 (CPU-only port; nothing has run on a GPU yet).

`make -C arch/gfx1250/engines/ergo/serve` builds `build/ergo_serve_kfd` (static, zero-libc) plus
every kernel it loads into `build/`. `make verify` runs `amdgpu.py` on all 32 kernel images
(all pass) and checks the ELF. `make check-kernels` lists any kernel the engine needs that is
missing.

## Files

| File | Origin | Owner |
| --- | --- | --- |
| `ergo_batch.asm` | rewrite of `muse_spark/serving/muse_batch_816b.asm` (forward, init, kernel table); Muse's generic helpers copied verbatim | engine |
| `ergo_batch_consts.inc` | `muse_batch_consts.inc` (same `CbFwdArgs` / `CbDfArgs` ABI) | engine |
| `ergo_serve_consts.inc` | `muse_spark/muse_consts.inc`: `MS_*` names kept, Ergo values; includes `../ergo_consts.inc` | engine |
| `ergo_serve_main.asm` | new entry point (CLI, load, residual coefficients, engine init, serve loop, `--selftest`) | engine |
| `engine_kernels/k_cb_ergo_*.asm` | row-batched Ergo tails: blend+norm, shared-expert norm-accumulate, per-expert norm + weighted MoE combine | engine |
| `Makefile` | new | engine |
| `tools/ergo_ref_layers.py` | numpy reference (first N layers, or the full model + LM head) | engine |
| `ergo_serve.asm`, `ergo_sample*.{asm,inc}` | serve layer, sampling | serve/sampling agents |
| `kernels/*_ergo.asm` | qkv/rope/KV, split-KV attention, merge, MoE up (relu^2) / down, sampling | kernel agents |

The serving core (`serving/{http_epoll,paged_kv,radix_tree,scheduler}.asm`) is reassembled into
`build/` with `-DMS_SPX_TP4 -DKV_SWA_WINDOW_DEFAULT=512`; Muse's `serving/*.o` (window 2048) are
never linked, which also avoids the stale `scheduler.o` pitfall. Kernels load from
`--kern-dir`, default the directory of the executable (`build/`), fallback `./build/`.

## CLI

```
ergo_serve_kfd <model_dir> [n_shards=65] [n_gpus=4] [--serve <port>] [--kern-dir <dir>] [--load-only]
               [--layers N] [--dump <file>] [--selftest <n_gen> <tok0> [tok1 ...]]
```

- no `--serve`: load + engine init, exit (smoke test). `--serve <port>`: `muse_serve_loop` (the
  token-id `/v1/completions` SSE protocol the proxy fronts), no drafter (`g_dflash2_dir = 0`).
- `--selftest`: one request through `ergo_cb_forward` without HTTP: prefill (LM row = last prompt
  token) then `n_gen - 1` greedy decode steps; prints `TOK i id us=step_us`.
- `--layers N`: run layers `0..N-1` only (`ergo_cb_debug_layers`); `--dump f`: write GPU 0's
  residual `x_hidden` F32 `[M, 8192]` after the selftest prefill, for `tools/ergo_ref_layers.py --cmp`.

## Forward (per layer, M ragged tokens; see the header of `ergo_batch.asm`)

Attention: (L0 only) RMSNorm(attention_norm) -> QKV GEMM N=2560 -> `k_cb_qkv_rope_paged_kv_fp8_ergo`
(q/k norm, GPT-J RoPE theta 1e6 on sliding layers, NoPE on global, FP8 KV) ->
`k_cb_gqa_mixed_splitkv_fp8_ergo` (window 512 / 0) [+ merge] -> o_proj (BF16 partial) -> Lamport
AR to F32 -> `k_cb_ergo_blend_norm_rows` (post_attention_norm, residual mix, ffn_norm).
FFN L0: up GEMM -> relu^2 -> BF16 -> down GEMM -> AR. FFN L1..63: router GEMM (BF16 gate
[256, 8192]) -> `k_ergo_router` -> MXFP4 quant of the normed input -> bucket -> MoE up (relu^2,
token-row gather) -> MoE down (N=8192) -> `k_cb_ergo_moe_norm_scatter_bf16` -> AR (routed);
shared up -> relu^2 -> BF16 -> shared down -> AR -> `k_cb_ergo_norm_accum_rows` (routed +
RMSNorm(shared) * scale). Tail: `k_cb_ergo_blend_norm_rows` (post_ffn_norm, residual mix, next
layer's attention_norm or the final norm). LM head: rows -> GEMM over 65536 vocab rows/GPU ->
raw argmax (`k_lmhead_softcap_argmax` mode 2: no softcap) + host 4-GPU reduce, or the sampling
hook `ergo_cb_sample_hook` (installed by the serve layer; contract in `ergo_batch.asm` header).

## Decisions and assumptions

- Unfused v1. Muse's fused TP4 tails/collectives encode Muse math (zero-centred BF16 norms,
  residual gate temperature, 4096 latent, pre/post expert projections) and were dropped; the
  generic Lamport AR (`cb_ar_8k_bf16_to_f32`) plus Ergo row kernels replace them. ~4 ARs per
  MoE layer (attn, routed, shared) instead of Muse's 2. Fuse once correct.
- FP8 KV (E4M3 per (token, head) + F32 scale) on all 64 layers; BF16 KV path removed.
- Uniform KV pool: 262,144 pages x 16 tokens (4.19M tokens), every layer a full plane:
  136 GiB/GPU. Weights ~144 GiB/GPU, workspace 3.5 GiB, P2P/Lamport 0.5 GiB -> ~285 GiB of 432.
  393,216 pages would fit too (204 GiB) but `RADIX_MAX_PAGES` caps the radix at 262,144: raise
  both (`EXTRA_DEFS=-DCB_KV_POOL_PAGES=...`). SWA layers only touch their 512-token window.
- MoE activations are MXFP4 (A4W4, like Muse); HF runs W4A16 -> accuracy check needed.
- Router top-k weights are not rounded to BF16 (HF rounds them).
- Embedding: F32 rows gathered on the host from the loader's mmap (shard 1 stays mapped) into
  CPU-visible x_hidden; `madvise(WILLNEED)` at startup. M x 32 KiB x 4 GPUs per step.
- MoE A rows are gathered inside the up kernel by token id (`tile_tok_ids`) for every M (Muse did
  that only for M <= 256 and used `k_cb_moe_gather_persist` above; its MXFP4 row size is
  hard-coded to K=4096, so a K=8192 gather variant is needed if large-M prefill is faster with it).
- Residual stream stays F32 across all layers (HF keeps it in the model dtype).
- `ergo_cb_dflash2_step` returns -38: serve with no drafter.

## Not done / next

1. GPU bring-up (below). Nothing here has executed.
2. DSpark drafter; synthetic acceptance.
3. Host KV offload (serving/ tier, AGENTX_PLAN gap 6).
4. F32 embedding table in VRAM + gather kernel; SWA ring pool; fusing the tails into the ARs.
5. Large-M MoE gather variant; GEMM tile tuning for M=4096 prefill.

## First GPU tests (08:30)

```
cd arch/gfx1250/engines/ergo/serve && make verify
B=build/ergo_serve_kfd M=/mnt/data/models/Ergo
$B $M 65 4 --load-only                              # kfd init, loader, res coeffs, engine init/allocs
$B $M 65 4 --layers 1 --dump /tmp/h1.f32 --selftest 1 2 1120 5339 544 8630 593
python3 tools/ergo_ref_layers.py --layers 1 --tokens 2 1120 5339 544 8630 593 --cmp /tmp/h1.f32
$B $M 65 4 --layers 2 --dump /tmp/h2.f32 --selftest 1 2 1120 5339 544 8630 593   # first MoE layer
$B $M 65 4 --selftest 8 2 1120 5339 544 8630 593   # full model; compare with the CPU greedy reference
$B $M 65 4 --serve 8100                            # then proxy + one chat request, then agentx_run.sh
```

CPU full-model greedy reference (`tools/ergo_ref_layers.py --layers 64 --lm --gen 3 --tokens
2 1120 5339 544 8630 593`, run 2026-12-18 on the real checkpoint, ~6 min per token):
"The capital of France is" -> 9997 (`▁Paris`, logit 38.21; next 251316 at 35.20), then 251334
(`.`, 30.84; next 251336 `,` at 28.26). So the selftest should print `TOK 0 9997` then
`TOK 1 251334`. This also validates the reference's reading of the checkpoint (weight
orientations, GPT-J RoPE, residual blend, router, expert norms) that the engine mirrors.
