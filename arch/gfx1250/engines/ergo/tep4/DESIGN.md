# Ergo on 4x MI455X (gfx1250): TEP4 high-concurrency verify step

Scope: c = 32-64 concurrent requests, DSpark verify (7 rows a request), so
S = 224-448 rows a step. Four GPUs. Attention TP4, experts EP4 ("TEP4").

## Sharding

| Part | Split | Per GPU |
| ---- | ----- | ------- |
| Attention QKV / O (BF16) | TP4 by head | 16 Q heads, 2 KV heads; QKV N = 2560, wo K = 2048 |
| KV cache | TP4 by KV head | global: FP8 (2 heads x 256 B a token); SWA: BF16 |
| Routed experts (MXFP4) | EP4 | 64 of 256 experts, 2.28 GB a layer |
| Shared expert | TP4 by intermediate | 2048 of 8192 |
| Router (BF16 gate, fp32 bias) | replicated | every GPU routes every row (identical results) |
| Residual stream (fp32) | sequence parallel | rank o owns rows [o R, (o + 1) R), R = S / 4 |
| LM head (BF16) | vocab parallel | 65536 rows |

Each sublayer ends in a reduce-scatter of bf16 partials to the row owner
(fp32 accumulate), the owner applies the boundary math, and an all-gather of
the next projection input (bf16). Transport is Lamport, as in muse_spark: inbox
elements start as bf16 -0.0, producers turn -0.0 into +0.0, and readers poll
with system-scope loads, then write -0.0 back. Remote stores are plain
b128 stores (not Gluon `.wt`, see the transport item below), and
polls are `th:TH_LOAD_NT scope:SCOPE_SYS` (Gluon `".cv"`): the same bits as
muse's `B128_SYS` macros. No float atomics (plasm rule).

## Kernels of one MoE layer

Status: **C** compiled for gfx1250 and imported into plasm macro assembly
(`kernels/`; NASM output byte-identical to the compiler's code object;
`amdgpu.py --arch gfx1250` passes), **T** has
an on-device check in `hwtest/ergo_hwtest.py` that passes on MI455X, **todo** not
started.

| # | Kernel | Source | Status |
| - | ------ | ------ | ------ |
| 1 | QKV GEMM BF16 + per-head QK RMSNorm + RoPE (SWA) + KV write (FP8 global / BF16 SWA) | `qkv_gemm.py`: `ergo_qkv_global_fp8kv_p128` (NoPE) and `ergo_qkv_swa_bf16kv_p64` (GPT-J RoPE): GEMM + q/k norm + RoPE, Q out, k/v rows staged token-major; `kv_scatter.py` `ergo_kv_scatter_fp8_p128` / `_bf16_p64` write them into the paged caches. One 128-column tile = one head; math from HF `modeling_ergo.py`; cos/sin per row from the host (float64) | C, T (25.2 / 26.3 us + scatter 3.1-3.3 us; was 32.2 / 32.5 with the paged write in the GEMM tail) |
| 2a | Verify attention, global layers: BF16 Q x FP8 KV (A16W8), split-KV | `attn_verify.py` = aiter `unified_attention_3d` + host work list | C, T |
| 2b | Split-KV merge (one a page size: it sizes segments from the page) | aiter `reduce_segments_split_rebalance_gluon` | C, T |
| 2c | Verify attention, SWA layers (window 512, BF16 KV) | `attn_swa.py` = aiter `unified_attention_2d` without the hidden grid-size kernarg (`make_attn2d_fork.py`); 2-D grid (KV head, q block) | C, T |
| 3 | wo GEMM BF16 -> bf16 partial -> owner inbox | `dense_gemm.py` EPI 3 (`ergo_dense_wo`) | C, T (local inboxes) |
| 4 | Attention boundary (poll RS, post-attn norm, residual mix, ffn_norm, AG push) | `boundary.py::_ergo_boundary` (HAS_SHARED=False) | C, T |
| 5 | AG consume + MXFP8 quant of x + router logits + sigmoid/bias top-8 + tile bucketing | logits: `dense_gemm.py` (`ergo_dense_router`, fp32); `route.py`: `ergo_route_topk` (16 rows a workgroup: top-8, weights, ranks, histograms) + `ergo_route_bucket_m16/m32` (one workgroup: `moe_gemm.py` tile tables). Routing math = HF `ErgoTopKRouter` (bias selects only, weights renormalized x 2.828, rounded to bf16). AG consume + MXFP8 quant of x: `ag_consume.py` (`ergo_ag_consume[_mx]`: poll, reset, bf16 + MXFP8 rows) | logits/top-k/bucket C, T (9 + 7.4 + 7.3 us at S = 448) |
| 6 | Shared expert up/relu^2/down, BF16 (the checkpoint's dtype) | `dense_gemm.py` EPI 1 / EPI 3 (`ergo_dense_shup`, `ergo_dense_shdn`; down pushes to the owner inbox) | C, T |
| 7 | Expert up: gather MXFP8 x, MXFP4 W_up, relu^2, MXFP8 out | `moe_gemm.py` (GATHER, RELU2_MX_OUT) | C (8 configs), T |
| 8 | Expert down: MXFP8 inter, MXFP4 W_dn, bf16 tile rows | `moe_gemm.py` | C (8 configs), T |
| 9 | Combine: per-expert norm, route weights, top-k sum, push routed + shared partials | `boundary.py::_ergo_moe_combine` (m16, m32) | C, T |
| 10 | FFN boundary (poll, shared norm, post-ffn norm, residual mix, next attention_norm, AG push) | `boundary.py::_ergo_boundary` | C, T |

DSpark verify sampling (`spec_sample.py`, C, T with 4 simulated ranks): `ergo_spec_stats` (per row and vocab
shard: max, sum-exp, draft-token logit -> every rank), `ergo_spec_accept` (identical accept decisions u q(x) < p(x),
then this shard's Gumbel-max candidate from max(p - q, 0) or p), `ergo_spec_final` (max over the ranks). Rule
from SGLang `sharded_accept_hip.py`; random numbers from a hash of (seed, row, token), so draws are a max over
ranks. Not yet: top-p on the target; fusing the stats into the LM head epilogue (the stats pass re-reads the
fp32 logits, ~150 MB a rank at c = 64).

DSpark drafter pieces (C, T): `ergo_qkv_draft_bf16kv_p64` (drafter QKV: q/k norm, neox RoPE, BF16 KV; the
drafter's per-GPU shapes equal the target's), `ergo_dense_draft_gateup` (EPI 4 SwiGLU, gate/up rows
interleaved, 45 us at S = 448), `ergo_dense_draft_down` (RS push, 23 us); o_proj = `ergo_dense_wo`. Missing:
fc + hidden_norm + context K/V injection, drafter attention (window 32768), draft head (Markov + confidence +
sequential sampling).

DSpark capture: `ergo_boundary_moe_cap` (the MoE boundary that also stores bf16(residual) of its owned rows;
use it for layers 1, 16, 31, 46, 61, as SGLang's ergo.py `aux.append(res)`; C, T).

Once a step: `ergo_embed` (`boundary.py`: embedding row gather, fp32 residual, layer-0 attention_norm,
all-gather push; C, T). Compiled and checked on MI455X (`dense_gemm.py`): layer-0 up (EPI 1) and down (EPI 3),
LM head (EPI 2, fp32 logits). Measured 2026-12-17 at S = 448, weights cold in HBM (rotated, warmed copies):

| Image | Time | Floor (3000 TF BF16, 18 TB/s, 1.5 us launch) |
| ----- | ---- | -------------------------------------------- |
| `ergo_dense_qkv` (split-K 3) | 23.3 us | 7.8 us |
| `ergo_dense_wo` | 18.4 us | 6.5 us |
| `ergo_dense_shup` (split-K 3) / `shdn` | 21.2 / 18.2 us | 6.5 us |
| `ergo_dense_l0up` / `l0dn` | 44.6 / 47.2 us | 21.5 us |
| `ergo_dense_lmhead` | 265 us | 162 us |
| `ergo_attn_swa_bf16kv_p64` | 10.8 us | 3.3 us |

The dense GEMMs are latency-bound on the weight stream: a 128x128 tile costs ~0.30 us a 64-wide K step from
HBM against ~0.19 us with the weights warm, plus ~5 us fixed a launch. See `build_dense.py` for what did not
help.

Once a step: embedding, layer 0 dense ReLU^2 FFN (BF16, TP4), final norm, LM
head (vocab parallel, full fp32 logits for temperature 1.0 / top-p 0.99), and
the 5-layer BF16 DSpark drafter (TP4).

### Numerics (match the Ergo reference: HF transformers `models/ergo/modeling_ergo.py`, SGLang `models/ergo.py`)

* RMSNorm: `x / sqrt(mean(x^2) + 1e-12) * w`, fp32, weight used as is (not 1 + w).
* Layers 3, 7, ..., 63 (0-based) are global (NoPE, FP8 KV); the rest sliding window: 512 keys including the
  current one, GPT-J interleaved RoPE, theta 1e6. No extra global attention scale (config null).
* Residual mix `sigmoid(s) * norm(branch) + sqrt(1 - sigmoid(s)^2) * residual` (`BranchC`, `ResidC` of the
  boundary kernel, precomputed from `post_*_residual.scale`). Embedding held fp32, no scaling; no logit softcap.

* Expert activations: MXFP8, scale = ceil_pow2(amax / 448), code >= 1 (the
  mono `e8m0` rule), e4m3 RNE.
* Combine = `_post_expert_finalize_loop_kernel` with `round_routes=True`:
  `bf16(y * rsqrt(mean(y^2) + eps) * scale_e)` times the route weight, fp32 sum
  over this rank's picks in top-k order, bf16 partial. Weights are already
  renormalized and scaled by `moe_routed_scaling_factor`.
* Boundary = `_residual_norm_kernel` (shared term only in MoE layers), after
  the 4 bf16 partials are summed in fp32 and rounded to bf16 (the all-reduce).

## Whole layer on hardware

`hwtest/ergo_layer_test.py` chains every kernel of one MoE decoder layer on 4 ranks over xGMI (60 dispatches
a sliding-window layer, 64 a global one) and repeats it. MI455X 2026-12-17, 3 GPUs (ranks 0 and 3 share
GPU 0, so its queue runs two ranks' kernels: about twice one rank's time), S = 448, wall time a layer:
sliding-window 706 us, global (162K context) 1654 us; c = 48: sliding-window 632 us; c = 32: sliding-window
575 us, global 1059 us. Runtime integers that set addresses (M, rows_per_rank, S, ...) are compiled with
`do_not_specialize`: compile_util marks integers divisible by 16 as such, and rows_per_rank 112 compiled that
way hung c = 32 / 48 (R = 56 / 84). Inbox resets to -0.0 are write-through (`.wt`, see boundary.py). Per rank that is about 350 / 830 us, so a 64-layer
step would be about 48 x 350 + 16 x 830 = 30 ms against the ~15 ms floor. Biggest gaps: verify attention
(474 vs 298 us), the dense BF16 GEMMs (~4 x 20 us a layer vs ~6 us each), the expert GEMMs (160 vs 130 us),
the routing chain (3 launches, ~25 us).

## hipBLASLt comparison and fusion (2026-12-17)

hipBLASLt (rocprofv3 trace + disassembly of TensileLibrary_BB_BB_..._gfx1250.co) on the same shapes: LM head
231 us (MT 448x128x128: one tile covers all 448 rows, 4 waves with 128x112 accumulators each, ~320 KB LDS,
one TDM load and one barrier a 128-deep K step, matrix_a_reuse on almost every WMMA, partial ds waits),
layer-0 up 47 + 10 us (split-K 4 + reduce kernel), QKV 17 + 7 us, shared up 25 + 6.5 us, wo 17.6 us. Ours is
faster on all but the LM head (265 us) and wo (18.4). Tried from it: whole-M tiles 512x128 (265 us, no gain);
setting WMMA reuse hints after compile: our compiler's WMMA order shares B, and matrix_b_reuse raised shader
errors on MI455X (hang); A reuse would need the WMMAs reordered. 8192^3: hipBLASLt 2351 TF, aiter Gluon
1851 TF (the practical BF16 ceiling here is ~78% of 3000 TF).

Fusion: a one-launch router (route_fused.py: logits GEMM + top-k + bucketing chained by last-arriver
counters) is correct but slower, 54 / 132 us against 24 us for three launches: last-arriver handoffs
serialize the latency-bound tails onto a few workgroups. Per GPU a layer is ~15 launches (~1.6 us each,
~1.5 ms a step); the glue kernels (all-gather consumes, boundaries, routing, combine) are ~58 us a layer.
A persistent version (moe_front.py: all-gather consume + router + top-k + bucketing, 256 workgroups, phases
split by grid barriers, every phase spread over all workgroups) is correct but also slower, ~76 us against
~36 us: a cross-XCD grid barrier costs ~7 us on MI455X (an empty 256-workgroup kernel 1.6 us, with 1 / 4 / 16
barriers 8.3 / 29.7 / 115 us), against ~1.6 us for a kernel boundary, whatever the barrier's shape (flat or per
XCD, relaxed spins). So on this machine: fuse epilogues (done: QKV norm/RoPE/KV, RS push, SwiGLU), merge
independent kernels into one launch without a barrier (router GEMM with shared up; top-k with shared down),
and use dataflow flags per item instead of grid barriers in any persistent kernel. Tried too: router GEMM +
shared-expert up as one launch (two GEMMs on disjoint workgroups, no barrier; LDS aliased to the larger):
correct but 31.7 us against 31.1 us back to back. Both are bound by per-CU operand feed, not latency, so
sharing the GPU only splits that feed. Net: on MI455X fusion pays when it removes a memory pass (epilogue
fusion); otherwise the kernels themselves must get faster.

## Expert GEMM design

Fork of aiter's gfx1250 `_moe_gemm_a8w4_decode`: TDM loads of the
preshuffled MXFP4 weight tile, the gathered MXFP8 x rows and the swizzled
weight scales; x scales by `async_copy`; `v_wmma_scale_f32_16x16x128_f8f6f4`
(weights as A in FP4, x as B in FP8, `MATRIX_SCALE_ROW1` shares scale VGPRs);
output stored from registers (aiter found LDS->TDM stores can read stale data).

Routing is muse_spark's tile format: `TileE[t]`, `TileTok[t * BLOCK_M + r]`
(-1 pad), `Meta[0]` = tiles, `TokSlot[s, k]` = tile row of a pick (-1 when the
expert is remote). Grid = max_tiles x N / BLOCK_N, tile index fastest, so the
tiles of one expert run together and a second tile of the same weights hits L2.

Static model (uniform routing; LDS limits CTAs a CU; "in flight" = weight
bytes queued a CU):

| Variant | LDS/CTA | CTA/CU | In flight/CU | Tiles c=32 | Tiles c=64 |
| ------- | ------- | ------ | ------------ | ---------- | ---------- |
| m16 n128 k512 b2 | 85 KB | 3 | 96 KB | 64 | 79 |
| m16 n256 k256 b3 | 115 KB | 2 | 128 KB | 64 | 79 |
| m32 n128 k512 b2 | 102 KB | 3 | 96 KB | 64 | 64 |
| m32 n256 k256 b3 | 129 KB | 2 | 128 KB | 64 | 64 |
| m32 n256 k512 b2 | 170 KB | 1 | 64 KB | 64 | 64 |

Per CU, HBM share = 11.73 TB/s / 256 = 46 GB/s; at 1.5-2 us loaded latency a CU
needs 70-92 KB in flight. Start with m16 n128 k512 b2 at c <= 40 and
m32 n128 k512 b2 above; measure m*_n256_k256_b3. Floor: 2.28 GB a layer =
195 us; 12.3 ms a step over 63 layers.

## Verify attention design

aiter's A16W8 path is the policy-compliant one: BF16 Q (Q must stay BF16),
FP8 K and V upcast to BF16 in registers, BF16 WMMA for QK and PV. BLOCK_M = 64
= 8 query rows (7 + 1 pad) x 8 heads a KV head, 4 warps, page = tile = 64 or
128, `SPEC_DECODE`, `SEQLEN_Q = 7`, shuffled KV cache
(`K [nb, HK, D/16, page, 16]`, `V [nb, HK, page/16, D, 16]`).

Change for plasm: the host knows every context length, so it sizes segments
(`segm_tiles` = max(16, ceil(longest tiles / 64))) and writes a work list of
live (q_block, kv_head, segment) items. Grid = list length, 1-D, no early-exit
programs (aiter's grid at ctx 162K has about 16K programs of which about 2K are
live). At c=64 / ctx 162K: about 2250 items of 2.4 MB each, 5.3 GB a global
layer a GPU = 452 us floor; 16 global layers = 7.2 ms a step.

Static risk: about 64 KB of KV in flight a CU (page 128: 70 KB LDS, 356 VGPRs,
2 CTAs/CU, one tile of prefetch). Cheap fix to try first: `tdm.prefetch` of
tile j + 2 to L2 in the loop.

## Open items

1. **Run it.** `make hwtest` (correctness, one GPU) and `--only perf_moe,perf_attn`
   (timing at S = 448 / 162K context) are the first things to do on hardware.
2. **Four-GPU transport**: `hwtest/ergo_xgpu_test.py` runs wo (RS push) -> attention boundary (poll, AG
   push) -> AG consume across GPUs over P2P inboxes (`--gpus 3`: ranks 0 and 3 share a GPU) and passes
   on MI455X: 93 us an attention-sublayer tail (wall time, two ranks on one GPU). Pushes are plain stores:
   Triton's `.wt` adds `s_wait_storecnt 0` after each store (an xGMI round trip each; wo's push cost
   +53 us). Steady-state slot alternation (no reuse race between rounds) is still the host's job.
3. **Weight converter**: expert weights to the gfx1250 16x16 preshuffle and scales
   to the n32k4 swizzle (`shuffle_w`, `shuffle_ws` in `hwtest/ergo_hwtest.py`).
4. **Collective bytes at c=64**: each RS/AG moves 5.5 MB out of each GPU; 4 a
   layer. At an assumed 400 GB/s that is 14 us each, 3.5 ms a step. Measure
   xGMI on MI455X; overlap the AG with router/shared work; fuse the RS push into
   the wo / shared-down / combine epilogues.
5. **Assembly form**: edit `kernels/<k>.asm` for instruction-level tuning; make
   structural changes in Gluon and rerun `gluon/regen.sh` (it overwrites hand edits).
6. Launch count: about 10 kernels a layer, 640 a step. Fuse once measured
   (combine into down epilogue; boundary into the next GEMM prologue).
7. Static risks to check first on hardware: attention page 128 has 3 SGPR spills (to
   VGPR lanes) and 356 VGPRs (2 CTAs/CU); the m32 b3 expert GEMMs use 374-377 VGPRs.

## Files

* `kernels/`: `<k>.asm` (macro assembly), `<k>.inc` (launch geometry, kernarg offsets),
  `SHA256SUMS` (the compiler's images, for `make parity`).
* `gluon/`: `moe_gemm.py`, `boundary.py`, `make_attn_fork.py` (writes `attn_verify.py`
  from aiter), `build_*.py` (compile), `regen.sh` (compile + import + convert + checks),
  `test_ergo_kernels.py` (Triton-launched checks), `paths.py`.
* `hwtest/ergo_hwtest.py`: on-device checks and timing through `arch/gfx1250/tools/krun`.
* `arch/gfx1250/tools/gluon2plasm/`: `compile_util.py` (offline gfx1250 compile),
  `hsaco2plasm.py` (code object -> flat image + word listing + `.inc`), `g1250_isa.py`
  (encoding table; decode refuses unknown bits), `plasm_asm.py` (macro-assembly emitter and
  `gfx1250_ext.inc` generator), `probe/` (the llvm-mc probes the bit layouts came from).
