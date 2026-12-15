# MiniMax M3.1 Flash on four gfx1250 SPX devices

MiniMax follows Muse Spark's build-time selection. Both configurations produce `build/minimax_m31_kfd`. Switching modes rebuilds the affected objects automatically.

| Build command | Partition | Parallelism |
| --- | --- | --- |
| `make SPX_TP4=1` | SPX | TP4/EP4 |
| `make` or `make SPX_TP4=0` | DPX | TP8/EP8 |

Pass the same flag to subsequent make invocations, including `verify`. The build selects the engine geometry and leaves the hardware partition unchanged.

A single KFD process owns all four queues. The SPX greedy engine assigns 16 query heads, one KV head and 32 whole routed experts to each rank.

## Full-step replay

Both builds record the 60-layer dispatch sequence once per rank. A single
process patches the token and positions, copies the recorded AQL packets
into each queue and waits once per model step. Kernel arguments stay in
rank-local VRAM. Intermediate prompt positions skip the final norm, vocabulary
projection and argmax.

SPX keeps grouped QKV and updates the attention grid whenever the active
number of 32-position ranges changes, including when a prefix hit moves the
position backwards. One range writes its output directly and the recorded
merge returns immediately. DPX keeps its fixed one-wave-per-head grid.

The fused MXFP8 MLP overlaps the router projection with the gate and up
projections. The router leaves four expert IDs and weights in VRAM. The fused
MXFP4 kernels consume them directly, including expert IDs 16–31 on EP4.
Both routed projections unpack weights in registers. Two Lamport reductions
per layer exchange FP32 partials through peer-mapped VRAM and add the
residual. The three inbox slots rotate over 120 calls per step.

## Short-context comparison with main

The 27-token question below generated nine IDs, including EOS. These are
medians over ten repetitions of eight timed decode steps after a separate
residual trace. Both binaries ran with phase timers disabled.

| Four gfx1250 SPX GPUs | Main at `18515c9` | Full-step replay |
|---|---:|---:|
| Decode time per step | 11.397 ms | 8.060 ms |
| Decode tokens/s | 87.7 | 124.1 |
| Maximum relative L2 error vs CPU | 3.93e-6 | 2.49e-6 |

All 11 generations in each build matched the unsharded CPU reference. The
first pass checked rank 0 at 35 positions across 60 layers, crossing the
first split-KV boundary. The reference routes exercised all 32 local
expert indices and zero through four active slots per rank.

The first replay port took 17.00 ms/step. Pipelining
the routed projections and polling four peer messages together brought that
to 15.54 ms. Moving the kernel arguments from shared host memory to local
VRAM brought it to 8.07 ms in that experiment.

The checkpoint uses MXFP4 expert weights. The engine still computes with
FP32 activations. See [C1.md](C1.md) for the separate serving measurements.

## Earlier short-context measurements

The 27-token question about the capital of France produced nine identical IDs across 11 runs. The first comes from prefill. The original port divided elapsed decode time by all generated IDs. The corrected baseline for the eight timed steps is approximately 26.55 ms/step on one run. The optimized port measured **11.480 ms/step** median across ten runs after a trace pass (11.385–11.559 ms, 87.1 tokens/s). This is a 2.31× improvement over the initial local port on that prompt. Short runs vary with machine state.

Changes include grouped QKV and gate/up launches, pipelined matrix-vector products, native FP8 conversion, register lookup for FP4, shorter queue waits and skipping intermediate prompt logits. The median phase times were 3.906 ms for attention, 3.154 ms for the dense or shared MLP and router, 3.906 ms for routed work and 0.502 ms for the head. Host timers include dispatch and waits. Residual reductions can cross phase boundaries. Dispatch profiling timed out twice on this host. The GPUs returned to idle and passed smoke checks after both timeouts.

The CPU reference reads the unsharded checkpoint and evaluates dense short-context GQA with FP32 activations. All nine greedy IDs matched. Rank 0 matched at 35 positions × 60 layers with maximum relative L2 error 2.432e-6. The trace pass adds synchronization. The greedy engine still uses FP32 activations. Checkpoint-compatible dynamic MXFP4 activation quantization remains to be integrated.

## Eight-row routed projection experiment

The standalone WMMA benchmark uses real layer 3 MXFP4 weights, synthetic E2M1 activations and E8M0 scales. It checks 88 shape/count combinations on all four ranks against independent FP64 matrix products rounded to FP32. All matched exactly in the three tiled sweeps. TP4 tests repeat the same first quarter shard on each rank to measure its shape. The benchmark excludes cross-rank recombination. It rotates input buffers, measures 128 queued launches per sample, and takes nine samples per shape. Tiling places each 16×128 weight tile in two contiguous 512-byte loads per wave plus 64 bytes of scales. The measured 512 MiB streaming read rate was **11.716 TB/s per rank**.

For positions 27–34 of the greedy run, 32 routing choices per layer touched 16.211 distinct experts on average. With contiguous placement, a rank averaged 4.053 whole experts. The busiest rank averaged 6.018 and peaked at 10. Each whole expert requires 3 × 6144 × 3072 × (0.5 + 1/32) bytes including scales.

| Layout | Weight reads on the critical path | At measured streaming rate | Gate/up + down from timed shapes |
| --- | ---: | ---: | ---: |
| EP4, whole experts | 10.318 GB | 0.881 ms | 0.817 + 0.442 = 1.259 ms |
| TP4, quarter intermediate width | 6.949 GB | 0.593 ms | 0.610 + 0.355 = 0.965 ms |

These projections sum the median time at each layer's busiest rank over 57 layers. Unpacked row-major weights gave 1.583 ms for EP4 and 1.166 ms for TP4 in an earlier sweep. The sample comes from consecutive greedy tokens. Rejected proposals and longer contexts may change route overlap. The estimates omit packing, activation quantization, SwiGLU, routing, merging, collectives, attention, shared layers, head and drafting. They do not measure AgentX performance.

The optional `semianalysisai/cc-traces-weka-062126` dataset contains 98,827 requests including inner subagent turns. Reported input lengths at p50, p90 and p99 are 142,016, 549,504 and 863,488 tokens. These are prefix-block counts converted to tokens. Only 411 inputs fit the current 512-token prompt limit and 684 fit the 2,048-position dense attention window. Scaling to AgentX requires sparse indexing, long-context KV management and prefix reuse. The trace contains block IDs and lengths, so it cannot supply actual model routing decisions.

## Reproduce on four gfx1250 SPX GPUs

Run from this directory. NASM 3.01, GCC with OpenMP, Python with NumPy and the ROCm LLVM disassembler were used. The checkpoint is `amd/MiniMax-M3.1-Flash-Quark-MXFP4`.

```bash
set -eo pipefail
export MODEL=/path/to/MiniMax-M3.1-Flash-Quark-MXFP4
make -j4 SPX_TP4=1 verify checks
build/minimax_m31_kfd --dry-run --model-dir "$MODEL"
```

Run each GPU binary exclusively with the wrapper. It checks the host topology, an advisory lock, KFD clients and sysfs utilization before launch and after exit. It checks longer runs every 290 seconds. The default timeout is 240 seconds. The lock covers cooperating launchers only. Keep other GPU clients off these devices.

```bash
PROMPT=200034,200019,28463,10,200020,10,200019,53556,10,200020,10,200019,3995,10,3376,355,275,5505,300,5969,63,200020,10,200019,1361,10,200060
python3 spx_run.py build/minimax_m31_kfd --model-dir "$MODEL" \
    --prompt-ids "$PROMPT" --max-tokens 24 --repeat 11 --dump-hidden \
    3>build/final.f32 | tee build/final.log
OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=16 python3 reference.py "$MODEL" "$PROMPT" \
    --compare build/final.f32 --log build/final.log --routes build/routes.npy
OMP_NUM_THREADS=1 python3 spx_run.py build/bench_gemv \
    build/k_gemv_mxfp8.bin build/k_gemv_mxfp4.bin build/k_read_bw.bin \
    | tee build/final_bw.log
OPENBLAS_NUM_THREADS=8 python3 verify_inputs.py "$MODEL" build
(
    cd build
    for name in tiled tiled2 tiled3; do
        python3 ../spx_run.py ./bench_verify | tee "$name.log"
    done
)
python3 spx_budget.py build/routes.npy build/final_bw.log build/tiled{,2,3}.log
```

Append `--traces /path/to/traces.jsonl` to the last command to include the input length distribution.

For phase diagnostics, add `--timings` to the CLI. This divides the recorded
stream into smaller ranges and synchronizes between phases. Leave it off
when measuring full-step replay. The first `--dump-hidden` pass also uses
the diagnostic path.

Both builds passed 26 ISA checks, static ELF checks, loader dry runs and
12 ROCjitsu tests each. Only the SPX build ran on physical GPUs. To repeat
the emulator tests, first build the desired partition and then run from the
repository root with Mirage, NumPy and pytest installed.

```bash
MM_ARCH=gfx1250 OPENBLAS_NUM_THREADS=1 mirage run --in-process --profile mi450x \
    --exec-mode functional --cpu-thread-budget 4 --wait-checking all -- \
    python -m pytest -q arch/gfx950/engines/minimax_m31/test_minimax_m31_rocjitsu.py
```
