# MiniMax M3.1 Flash on four gfx1250 SPX devices

MiniMax follows Muse Spark's build-time selection. Both configurations produce `build/minimax_m31_kfd`. Switching modes rebuilds the affected objects automatically.

| Build command | Partition | Parallelism |
| --- | --- | --- |
| `make SPX_TP4=1` | SPX | TP4/EP4 |
| `make` or `make SPX_TP4=0` | DPX | TP8/EP8 |

Pass the same flag to subsequent make invocations, including `verify`. The build selects the engine geometry and leaves the hardware partition unchanged.

A single KFD process owns all four queues. The SPX greedy engine assigns 16 query heads, one KV head and 32 whole routed experts to each rank.

## Activation storage

SPX defaults to `BF16_ACT=1`. The RMSNorm outputs, MX projections,
fused gate/up activations, normalized Q and K, KV history, attention output
and rank-local partials use packed BF16. The kernels round when storing and
widen when loading. Fused operations keep FP32 intermediates in registers.
The bypass, Lamport messages and accumulation, split softmax states, router
scores and vocabulary logits stay FP32. The rank-zero residual dump is FP32.

Use `BF16_ACT=0` to reproduce the FP32 activation layout. DPX defaults to
this layout. Pass the same flags on each make invocation. For a short BF16
trace use `reference.py --bf16-tp 4` to round the projection partials before
the rank sum. Adding `--isolate-layers` feeds the traced input to each layer.
It isolates local discrepancies and does not measure accumulated drift.
Both comparisons retain the original strict residual error check.

Independent CPU residual comparisons can exceed the strict relative L2
limit with BF16 storage. Small score differences can change the fourth
expert selection. Compare route IDs on the same inputs when investigating
a mismatch. Matching output tokens alone does not establish residual parity.

## Grouped routed experts

Build with `SPX_TP4=1 GROUPED_MOE=1` to use the optional W4A16 path.
It requires BF16 activations. The planner groups up to eight rows per
local expert. Both decode and prefill unpack MXFP4 weights to BF16, use
FP32 matrix accumulation and store BF16 gate/up and down results.
The fold reads the selected routes in slot order, weights them in FP32,
adds the shared output and rounds to BF16. The residual stays FP32.
For this build, pass `--bf16-tp 4 --grouped-moe` to `reference.py`.

From this directory, build and check packet replay on the CPU.

```bash
make SPX_TP4=1 GROUPED_MOE=1 verify check-replay build/check_moe_basis
```

Run the CPU emulator from the repository root.

```bash
OPENBLAS_NUM_THREADS=1 mirage run --in-process --profile mi450x \
    --exec-mode functional --cpu-thread-budget 4 --wait-checking all -- \
    python -m pytest -q arch/gfx1250/engines/minimax_m31/test_grouped_moe_rocjitsu.py
```

On four exclusive SPX devices, the optional hardware test checks each input
coordinate against the expected down-projection value. It covers all FP4
codes and changes the scale at 32-element boundaries. Run it from this
directory after the build above.

```bash
python3 spx_run.py --timeout 60 build/check_moe_basis --run
```

## Full-step replay

Both builds record the 60-layer dispatch sequence once per rank. A single
process patches the token and positions, copies the recorded AQL packets
into each queue and waits once per model step. Kernel arguments stay in
rank-local VRAM. Intermediate prompt positions skip the final norm, vocabulary
projection and argmax.

Each SPX rank receives a private executable VRAM copy of the kernel descriptors
and instructions. Startup compares each copy with the host image before any
queue runs. The recorded packets, AQL rings and completion signals stay in
host memory. DPX retains the shared kernel image. On a timeout, the engine
reports the queue read and write IDs and the completion signal for each rank.
It decodes the current and previous packet from the submitted range. The
read cursor may have advanced beyond a kernel that is still executing.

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

SPX batches eight consecutive prompt rows when they fit in one 32-token
split, and runs tails and the final prompt token individually. The indexer
retains a replicated key history from position zero. Beyond 2,048 tokens
each rank selects 15 completed blocks by maximum index score and appends
the current causal block. Each block contains 128 tokens. At 1,048,576
positions the three BF16 histories use 45 GiB per rank across 60 layers.

## Reproduce on four gfx1250 SPX GPUs

The following historical benchmarks and emulator fixtures expect FP32 activation buffers. Run from this directory. NASM 3.01, GCC with OpenMP, Python with NumPy and the ROCm LLVM disassembler were used. The checkpoint is `amd/MiniMax-M3.1-Flash-Quark-MXFP4`.

```bash
set -eo pipefail
export MODEL=/path/to/MiniMax-M3.1-Flash-Quark-MXFP4
make -j4 SPX_TP4=1 BF16_ACT=0 verify checks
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

The earlier builds passed 26 ISA checks, static ELF checks, loader dry runs and
12 ROCjitsu tests each. Only the SPX build ran on physical GPUs. To repeat
the emulator tests, first build the desired partition and then run from the
repository root with Mirage, NumPy and pytest installed.

```bash
MM_ARCH=gfx1250 OPENBLAS_NUM_THREADS=1 mirage run --in-process --profile mi450x \
    --exec-mode functional --cpu-thread-budget 4 --wait-checking all -- \
    python -m pytest -q arch/gfx950/engines/minimax_m31/test_minimax_m31_rocjitsu.py
```

## Pipelined attention

Use `make SPX_TP4=1 GROUPED_MOE=1 CHUNK_GQA=1 verify check-replay` to select
the optional BF16 attention and merge kernels. Keep these build flags
together when rebuilding. They share a 96-byte argument record. Each active
row has a 16-byte record with its position, sequence slot, completed block
count and split count. This stream uses contiguous KV storage with sequence
slot zero. A scalar call dispatches only row zero. The recorded eight-row
grid stays within one 32-position split.

The CPU replay test checks all argument links and the metadata for each
active row. Run the sparse ROCjitsu test described in C1.md with this
build to compare both attention paths to the same NumPy calculation.

## Variable-row expert kernels

Run `make chunk-kernels` to build and verify the standalone BF16 kernels
in `build/large`. The serving engine still uses the one-row and eight-row
plans. To test the standalone kernels, use the ROCjitsu command above with
`arch/gfx1250/engines/minimax_m31/test_chunk_moe_rocjitsu.py`.

The planner accepts 1 to 1024 rows. Each row has four distinct routed
experts in the first four columns of a 16-element int32 row. Use IDs
0 through 31 for local experts and -1 for remote slots. Launch one group
of `ceil(rows/32)` waves with 4096 bytes of LDS. Reserve 40960 bytes for
the plan and up to `4 * rows` unpadded BF16 vectors per projection.

Each projection block reads one expert tile with up to 16 rows. To avoid a
host readback, dispatch up to `floor((4 * rows + 32 * 15) / 16)` tiles.
Each expert can waste at most 15 slots. Inactive blocks exit on the tile
count. Use 192 blocks per tile and 8192 bytes of LDS for gate and up, then
384 blocks and 4096 bytes for down. Fold uses 12 blocks per input row.
All three dispatches use 128 threads per block.

## Experimental chunk prefill

Build the optional third replay stream with
`make SPX_TP4=1 GROUPED_MOE=1 CHUNK_GQA=1 CHUNK_PREFILL=1 verify chunk-kernels check-replay`.
The serving binary and the partition configuration stay the same. This
option defaults to off. Changing the number of rows changes matrix reduction
order and can change greedy results. Check token agreement and task accuracy
before using this option for benchmarking.

The scheduler sends 64 rows when at least 65 prompt tokens remain. Smaller
suffixes retain the existing eight-row and scalar paths. The scalar path
computes the final logits. All streams use the same KV history, expert
weights and residual buffers. The 64-row path builds projection descriptors
from the scalar stream once per rank and uses per-row block counts and split
counts across arbitrary prefix-cache boundaries. Activations use BF16
storage with an FP32 residual. Hidden-state dumps keep the shorter streams.

The CPU replay check exercises the three stream sizes, including unaligned
prefixes around dense and sparse attention boundaries and the last full tile
in the context window. It checks the recorded packets and their arguments.
