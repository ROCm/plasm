# dsv41_flash hc kernels: MoE router, hyper-connection seam, TP all-reduce push

Own-source gfx1250 kernels for DeepSeek-V4.1-Flash (TP4). Each kernel is C++ compiled by ROCm clang
for gfx1250 and turned into a Plasm NASM source by `arch/gfx1250/tools/co2plasm.py`. The `.asm` files in
`hc_build/` are the source of the served blobs: `make -C hc_test blobs` assembles them.
`hc_src/build.sh <target>` regenerates them from the C++ (set `HC_OUT` to build somewhere else).

| Blob | Source / build | Use |
|---|---|---|
| `k_dsv41_router.bin` | `dsv41_router.cpp` | router, M <= 96 |
| `k_dsv41_router_m16.bin` | `dsv41_router.cpp -DRT_MAX_M=16` | router, M <= 16 |
| `k_dsv41_router_big.bin` | `dsv41_router.cpp`, symbol `dsv41_router_big` | router, M <= 4096 (prefill) |
| `k_dsv41_hc_seam.bin` | `dsv41_hc_seam.cpp` (HC_TG 4) | seam / post / mix, 4 tokens per group |
| `k_dsv41_hc_seam_tg1.bin` | `dsv41_hc_seam.cpp -DHC_TG=1` | 1 token per group (opt-in, M <= 16) |
| `k_dsv41_hc_seam_tg1_push.bin` | `-DHC_TG=1 -DHC_PUSH=1 -DHC_P3PAR=1 -DHC_CLUSTER=1 -DHC_FN_DEPTH=6` | 1 token per 10-workgroup cluster (opt-in, M <= 64) |
| `k_dsv41_hc_seam_tg1_v2_push.bin` | the same with `-DHC_C1=63` | the same, second flow (opt-in, M <= 96) |
| `k_dsv41_hc_seam_tg2.bin` | `dsv41_hc_seam.cpp -DHC_TG=2` | 2 tokens per group (opt-in, M <= 64) |
| `k_dsv41_ar_push.bin` | `dsv41_ar_push.cpp` | Lamport all-reduce producer |

## Router

- Scores are computed with WMMA in units of 16 experts x 32 rows.
- The last workgroup to finish a 32-row tile selects the top-k for that tile. One wave handles one token.
- A batch with a single tile builds the MoE task list in LDS, with no second cross-workgroup level.
- In the m16 build, the selection reads its scores from LDS.
- Hang safety:
  - waits use one last-arriver counter per level;
  - barriers sit only under uniform conditions;
  - NaN scores cannot produce an out-of-range expert id;
  - there is no scratch.

## Seam

The seam fuses four phases:
1. the stream mixes;
2. LDS column sums;
3. Sinkhorn plus RMS, done by the last workgroup;
4. RMSNorm plus MXFP8 quantization.

The cross-GPU inputs come through a Lamport inbox. The first four-source reads are batched, then only the
words that are still empty are polled, with a bounded poll that sets an error word on timeout.
The tokens per workgroup (HC_TG 1, 2 or 4) trade parallelism for redundant `fn` loads.

The cluster build has a second flow for the common seam (HC_C1): all phase 1 loads are issued before the first wait, the
column sums run on four waves, the part slots go straight to registers, and phase 4 runs before Sinkhorn. It is used by every
launch with 4 sources, a stream output, mixes and norm weights. That includes the engine's first seam, whose stream and
coefficients are constants. The final seam and the Engram post / mix launches keep the first flow. Outputs are
bit-identical to the other small groups (HC_TG 1, 2, 4). The HC_BIG builds (8 and 16 tokens) sum the mixes in another order, so
a launch that moves from them to this build changes `coef_out` in the last bits.

Cluster builds, us per launch, median of alternating runs, one GPU:

| Case | `tg1_push` | `tg1_v2_push` |
|---|---|---|
| M=6, inbox, cold / warm | 11.38 / 9.91 | 6.94 / 6.18 |
| M=13, inbox, cold / warm | 11.50 / 10.09 | 7.12 / 6.57 |
| M=17, cold `fn` | 11.4 | 7.9 |
| M=42, cold `fn` | 12.9 | 9.45 |
| M=64, cold `fn` | 21.4 | 13.3 |
| M=80, cold `fn` | 23.3 | 15.7 |
| M=96, cold `fn` | 30.5 | 16.8 |

## Kernel timings (gfx1250, one GPU, 200 back-to-back launches, `hc_test/test_*_gpu --bench 200`)

| Kernel | M=6 | M=12 | M=16 | M=24 | M=32 | M=48 | M=64 | M=96 |
|---|---|---|---|---|---|---|---|---|
| seam HC_TG 1 (us) | 13.96 | 17.03 | 17.77 | 20.94 | 25.35 | 31.44 | 39.40 | 52.75 |
| seam HC_TG 2 (us) | 19.20 | 20.73 | 19.36 | 20.62 | 22.09 | 25.28 | 30.03 | 36.49 |
| seam HC_TG 4 (us) | 29.05 | 33.52 | 29.82 | 29.69 | 30.02 | 31.06 | 32.11 | 35.12 |

The previous seam took 29.85 us at M=6 and 37.32 us at M=96.

| Router (us) | M=5 (E128 top3) | M=6 | M=12 | M=40 | M=77 | M=96 | M=1024 |
|---|---|---|---|---|---|---|---|
| `k_dsv41_router` | 10.81 | 15.74 | 16.49 | 23.26 | 18.05 | 27.17 | |
| `k_dsv41_router_m16` | 9.81 | 12.83 | 15.80 | | | | |
| `k_dsv41_router_big` | | | | | | | 106.38 |

## Tests (`hc_test/`)

- `make cpu`: CPU workgroup simulations of the seam and router, against NumPy references. Each check
  runs several workgroup orders. The router task list must match `dsv41_moe_build_tasks` byte for byte.
- `make router-m16`, `make seam-tg1`, `make seam-tg2`: the other builds.
  `seam-tg1` and `seam-tg2` also compare outputs byte for byte with the HC_TG 4 reference.
- `make seam-bitexact`: compares the seam with `bitexact/dsv41_hc_seam_ref.cpp`.
- `make seam-poll`: tests the batched Lamport receive on the CPU, under UBSAN. It covers delayed and
  partial arrivals, timeouts, and every group shape.
- `make seam-tg1-v2`: the suite and the byte-for-byte compare for both cluster builds.
- `make seam-late`: late, half-written and out-of-order inbox words for the second flow, with two mutants that must fail.
- `make dry` and `make gpu`: the GPU harnesses. A dry run checks blob headers, grids and buffer
  guards without a GPU. A GPU run checks against the CPU reference and times the kernel.
  `--tg` must match the blob.
