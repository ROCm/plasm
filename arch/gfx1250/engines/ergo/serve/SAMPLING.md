# Ergo sampling: request parameters to token ids

AgentX runs OpenAI chat streaming through `serving/openai_proxy.py` with temperature 1.0
and top_p 0.99. This file covers what the serve layer parses, what the engine calls, and
what is left to wire. Status 2026-12-18: everything below assembles and the host merge and
the parser pass CPU tests. Nothing has run on a GPU yet.

## Files

| file | role |
|---|---|
| `ergo_sample.inc` | shared structs: `ErgoReqSampling`, `ErgoSampleRow`, `ErgoSampleArgs`, stop ids |
| `ergo_serve.asm` | parses `temperature`, `top_p`, `seed` into `ConnMeta`. At admission it writes `ergo_req_sampling[sched_slot]`. At init it loads the sampler and sets `ergo_cb_sample_hook` |
| `kernels/k_cb_lmhead_sample_topk_ergo.asm` | per GPU, per row: shard max m, sum exp, top-64 of logits/T (`kernels/README_sampling.md`) |
| `ergo_sample_host.asm` | `ergo_sample_init`, `ergo_sample_hook` (the engine hook), `ergo_sample_merge_host`, row builders, RNG |

## Request semantics (ergo_serve.asm)

- `temperature`: default 1.0 (the OpenAI default). Absent or `null` gives 1.0, `< 0` or NaN
  returns 400, and `<= 1e-4` means greedy. Note that `openai_proxy.py` forwards
  `temperature` with its own default of **0.0** when the client leaves it out, so a client
  that omits it gets greedy through the proxy. AgentX sends 1.0 explicitly.
- `top_p`: default 1.0, and it must be in (0, 1], otherwise 400.
- `seed`: optional i64. When absent, the seed is `req_id * 0x9E3779B97F4A7C15 ^ 'ERGOSEED'`,
  which is deterministic for one server run. **The proxy does not forward `seed`**. If
  seeded runs are wanted, add `"seed": req_obj.get("seed")` to `be_body` in
  `serving/openai_proxy.py` (not done here: that file is shared).
- Stop ids are 1 (`<eos>`) and 248 (end-of-turn), unless `ignore_eos` is set. `SV_EOT_ID`
  is `ERGO_STOP_ID_B`, and `MS_EOS_ID` comes from `ergo_serve_consts.inc`.
- `prompt_token_ids` is required. Each id must be `< 262144`, otherwise 400 (Muse dropped
  bad ids silently). The Muse ASCII to tiktoken fallback is removed.
- `response_format: json_object` is ignored: the Muse GPU FSM masks Muse token ids. The
  FSM kernel loader and the Muse c=1 path (`sv_execute_request`) only assemble with
  `-DERGO_SERVE_MUSE_LEGACY` and are off by default, so the serve object no longer needs
  `muse_forward_*` or `muse_prefill_*`.
- Model strings report `"ergo"`. `/health` reports `"sampling": true|false`, meaning the
  hook is installed.

## Per-slot table (serve to engine)

```
ergo_req_sampling: ErgoReqSampling[CB_MAX_REQS]   ; global, in ergo_serve.asm .bss
  +0x00 f32 temperature
  +0x04 f32 top_p
  +0x08 u64 seed
```
The table is written in `sv_cb_admit_queued` right after `sched_submit_req` returns the
slot. A preempted request keeps its slot, so its parameters persist.

## Engine wiring (ergo_batch.asm)

The engine already has the hook. `ergo_cb_sample_hook` (dq, 0 means greedy) is called
after the LM-head GEMMs are enqueued and kicked, as
`eax = fn(rdi = CbFwdArgs*, esi = n_lm, rdx = lm_row_idx)`. `ergo_serve_loop` installs
`ergo_sample_hook` after `ergo_cb_init` once `ergo_sample_init([g_kern_dir])` succeeds.
If it fails, the server prints a warning and stays greedy.

`ergo_sample_hook` does the following:
1. `ergo_sample_build_rows`: for each LM row j it finds token index
   `i = lm_start_tok + (row_idx ? row_idx[j] : j)`, reads `tok_meta[i]`
   (lo32 = seq_pos, hi32 = slot), and copies `{T, top_p, seed}` from
   `ergo_req_sampling[slot]` plus `pos = seq_pos`.
2. Fills `temps[n_lm]` in coherent GTT. For each GPU g it writes a 64 B kernarg (logits =
   `ergo_cb_get_logits(g)`, row stride 262144, vocab_offset `g*65536`, K = 64) and calls
   `kfd_mgpu_enqueue(g, kern_va[g], ka, n_lm*1024, 1024, 1536)`.
3. Calls `kfd_mgpu_sync_all`, then `ergo_sample_merge_host`, which writes
   `out_preds[row_idx ? row_idx[j] : j]`.

Symbols the sampler depends on (all present in today's `ergo_batch.asm` and
`ergo_serve.asm`; the three objects partial-link with `ld -r`): `ergo_cb_get_logits`,
`ergo_cb_sample_hook`, `ergo_req_sampling`, `g_n_gpus`, `g_kern_dir`,
`kfd_mgpu_alloc_vram`, `kfd_mgpu_alloc_shared`, `kfd_mgpu_enqueue`, `kfd_mgpu_sync_all`.
The serve calls `ergo_cb_init`, `ergo_cb_forward` and `ergo_cb_dflash2_step`
(`-DERGO_CB_MUSE_NAMES` maps them back to the `muse_cb_*` names).

The engine agent still needs to:
- Add `ergo_sample_host.o` to the link and build
  `kernels/k_cb_lmhead_sample_topk_ergo.bin` into the kernel dir, at `g_kern_dir` or
  `build/`. Assemble the host module with `-I serve/ -I arch/gfx1250/runtime/` (it
  includes `ergo_batch_consts.inc` and `kfd_consts.inc`).
- Optional: export `cb_alloc_ka` so the sampler uses the VRAM kernarg ring instead of its
  coherent-GTT kernarg slots (the GTT slots work but are uncached).
- With speculative drafts: keep the verify rule "accept while `out_preds[k] == draft[k+1]`".
  Drafts are one-hot proposals, so with the target sampled at each position this is exact
  speculative sampling. Because the RNG is keyed on `(seed, seq_pos)`, the output does not
  depend on whether a position was decoded in a verify step or a plain step.

## Host merge math (exact)

Per row, with the per-GPU `(m_g, Z_g)` and the sorted top-K lists `{y, id}`:
`M = max m_g`, `Z = sum_g Z_g exp(m_g - M)`, `p(id) = exp(y - M) / Z`. The code runs a
4-way merge of the sorted lists and stops at the smallest prefix with
`sum p >= top_p` (with top_p 1.0 it uses all 256 candidates). Then it draws
`u = splitmix64(seed + (pos + 1) * golden) >> 11 * 2^-53` and picks the first index whose
prefix sum exceeds `u * prefix_mass`. If the 256 candidates hold less than `top_p` of the
mass, it samples within them and increments `ergo_sample_stat_lowmass`. Greedy rows take
the argmax over the GPUs' first candidates.

Counters (u64 globals) are `ergo_sample_stat_rows`, `_greedy`, `_lowmass` and `_cand_sum`
(sum of nucleus sizes), plus `sv_stat_cancelled` in the serve. A run with a high lowmass
rate means K = 64 per GPU is too small for top_p 0.99 at that temperature. If so, raise K:
the kernel supports up to 64, so a larger K needs a two-pass kernel.

## Client disconnects

While a request is queued or running, its fd stays in epoll with `EPOLLRDHUP`
(`EPOLLHUP` and `EPOLLERR` are implicit) instead of being removed. On a hang-up the epoll
loop sets `ConnMeta.cancel` and drops the fd from epoll. At the top of the next CB step,
`sv_cb_reap_cancelled` runs (after `sv_defer_flush` and the poll, before admission):
- a queued connection is closed;
- an active one gets `sched_cancel_req` and then `sv_cb_finish_slot`, which skips all
  writes for cancelled connections, frees the KV pages and the reservation, and closes
  the fd.

A client that half-closes (`shutdown(SHUT_WR)`) after sending its request is treated as
gone. The proxy and curl do not half-close.

## Tests run (CPU)

- Host merge against a C reference over 200 rows (mixed T, top_p, flat and peaked
  distributions): 0 mismatches. On a fully covered 64-token vocab, chi-square of 200k
  draws is 66.8 (63 dof). With top_p 0.5 nothing is drawn outside the nucleus (chi2 9.3,
  9 dof).
- Parser, 11 cases (defaults, floats with exponents, negative seed, null values, the 400
  cases, out-of-vocab id, text prompt, empty prompt): all as specified.
- Kernel: the image assembles and passes `toolchain/verify/amdgpu.py` (gfx1250).
  `tests/emu_sample_topk.py` interprets its disassembly (32 waves, exec masks, LDS,
  barriers) and matches the numpy reference bit for bit (y, ids, m; Z rel err ~1e-7) on six
  rows: random rows at T 1.0, 0.7 and 0 with vocab_offset 3*65536, ties, all of the top 64
  in one lane (64 knock-outs), and K = 1 and 7. The emulator caught a load-offset bug
  (chunk stride 4096 B instead of 16384 B), now fixed. The emulator does not model timing,
  the `s_wait_alu` hazards, or the hardware `v_exp`/`v_rcp` approximations: those still
  need the GPU (`kernels/README_sampling.md`).
- Tests are in `tests/`: `emu_sample_topk.py`, `test_ergo_sample_merge.c`,
  `test_ergo_serve_parse.c` (build lines are in each file header).

## Open questions

- K = 64 per GPU (256 total) against top_p 0.99 at T = 1.0: the lowmass counter will show
  how often the nucleus does not fit. vLLM keeps the whole vocab.
- Kernel cost is about 45 us per row-wave (estimate). It runs once per step after the LM
  head, serialized with it.
- Should a missing sampler kernel be fatal rather than a greedy fallback? Today it warns.
