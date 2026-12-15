# MiniMax M3.1 Flash on four gfx1250 SPX devices

MiniMax follows Muse Spark's build-time selection. Both configurations produce `build/minimax_m31_kfd`. Switching modes rebuilds the affected objects automatically.

| Build command | Partition | Parallelism |
| --- | --- | --- |
| `make SPX_TP4=1` | SPX | TP4/EP4 |
| `make` or `make SPX_TP4=0` | DPX | TP8/EP8 |

Pass the same flag to subsequent make invocations, including `verify`. The build selects the engine geometry and leaves the hardware partition unchanged.

A single KFD process owns all four queues. The SPX greedy engine assigns 16 query heads, one KV head and 32 whole routed experts to each rank.

## Measured short-context greedy decode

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
    --prompt-ids "$PROMPT" --max-tokens 24 --timings --repeat 11 --dump-hidden \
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

Both SPX and DPX passed static verification of all 17 binaries and dry-ran the loader. Only the four-device SPX build was executed on GPUs.
