# Ergo TEP4 kernels (4x MI455X, gfx1250)

Kernels for the Ergo verify step at high concurrency (c = 32-64, DSpark 7 rows a request) on
four GPUs: attention TP4, routed experts EP4 ("TEP4"). They were written in Gluon, compiled for
gfx1250 by Triton, and imported as plasm macro assembly (`kernels/*.asm`, one `G1250_*` macro a
instruction, branches as labels, over `toolchain/isa/gfx1250_ext.inc`). The design and the
static performance model are in [DESIGN.md](DESIGN.md).

**Status:** every image passes `toolchain/verify/amdgpu.py` for `gfx1250`, the only target these
kernels are built for, and matches `kernels/SHA256SUMS` (`make parity`). Most images are the
compiler's code object; six are hand-written replacements, listed under
[Hand-written kernels](#hand-written-kernels). On 2026-12-22 `make hwtest HWTEST_ARGS="--only moe,boundary,ag"`
passed 14/14 on one MI455X with those six in place.

## Run on a gfx1250 host

Needs `/dev/kfd` access, nasm, gcc, python3 with numpy, and an llvm-objdump that knows gfx1250
for `verify` (ROCm LLVM; pass `OBJDUMP=`).

```sh
cd arch/gfx1250/engines/ergo/tep4
make                       # kernels/*.asm -> build/*.bin
make krun                  # build/krun, linked with arch/gfx1250/runtime/kfd_mgpu.asm
make hwtest                # correctness against numpy references (GPU 0)
make hwtest HWTEST_ARGS="--only perf_moe,perf_attn"         # timing at production shapes
make hwtest HWTEST_ARGS="--only moe --moe m16_n128_k512_b2 --keep /tmp/ergo_hw"   # one config, keep files
```

`make hwtest` runs, each through its own krun spec:

| Test | Kernels | Checked against |
| ---- | ------- | --------------- |
| `moe` (8 configs) | expert up -> down -> combine, chained on the GPU | relu^2 MXFP8 up output, bf16 down output, routed + shared inbox rows |
| `boundary` | `ergo_boundary_attn`, `ergo_boundary_moe` (ranks 0 and 3) | residual, the next input in all 4 x buffers, inboxes reset to -0.0 |
| `attn` (pages 64, 128) | verify attention from a work list -> split-KV reduce | float64 softmax attention, causal over the 7 query rows |
| `perf_moe` | up, down, combine at S = 448 rows, 64 local experts | timing only; prints the HBM floor for the weight bytes |
| `perf_attn` | attention + reduce at 64 sequences of ~162K tokens | timing only; prints the HBM floor for the KV bytes |

Timing is wall time over back-to-back dispatches (`krun` `time`), so it includes dispatch
overhead; for per-dispatch GPU timestamps run with `PLASM_KPROF=1` (see `tools/prof`). A kernel
that hangs (e.g. a boundary whose inbox is never filled) makes krun exit 2 on the runtime's sync
timeout.

## Kernels

| Kernel | Block | LDS (B) | VGPRs | Kernargs (B) | Instructions |
| ------ | ----: | ------: | ----: | -----------: | -----------: |
| `ergo_moe_up_m16_n128_k512_b2` | 128 | 87264 | 174 | 96 | 558 |
| `ergo_moe_up_m16_n128_k512_b3` | 128 | 130912 | 237 | 96 | 659 |
| `ergo_moe_up_m16_n256_k256_b3` | 128 | 118240 | 220 | 96 | 729 |
| `ergo_moe_up_m16_n256_k512_b2` | 128 | 157152 | 259 | 96 | 732 |
| `ergo_moe_up_m32_n128_k512_b2` | 128 | 104672 | 256 | 96 | 716 |
| `ergo_moe_up_m32_n128_k512_b3` | 128 | 157024 | 377 | 96 | 893 |
| `ergo_moe_up_m32_n256_k256_b3` | 128 | 131680 | 335 | 96 | 1060 |
| `ergo_moe_up_m32_n256_k512_b2` | 128 | 174560 | 356 | 96 | 1099 |
| `ergo_moe_dn_<same 8 configs>` | 128 | as up | 164-374 | 88 | 421-720 |
| `ergo_moe_combine_m16` | 256 | 32 | 112 | 136 | 2197 |
| `ergo_moe_combine_m32`, `_m32_ns` (hand-written) | 256 | 32 | 120 | 136 | 2530 |
| `ergo_boundary_attn` (hand-written) | 512 | 64 | 92 | 112 | 684 |
| `ergo_boundary_moe` (hand-written) | 512 | 64 | 92 | 128 | 1169 |
| `ergo_attn_verify_fp8kv_p64` | 128 | 36864 | 250 | 200 | 1003 |
| `ergo_attn_verify_fp8kv_p128` | 128 | 69632 | 356 | 200 | 1440 |
| `ergo_attn_reduce_s64_p64`, `_p128` | 64 | 33024 | 36 | 80 | 379 |

Config names: `m` = tile rows (BLOCK_M), `n` = BLOCK_N, `k` = BLOCK_K, `b` = TDM pipeline buffers.
Pair kernels by name: `moe_up_<cfg>` with `moe_dn_<cfg>` and `moe_combine_m<rows>`;
`attn_verify_fp8kv_p<page>` with `attn_reduce_s64_p<page>` (the reduce sizes segments from the
page size).

### Launch contract

* Image: `build/<kernel>.bin` is a 64-byte kernel descriptor, zero padding to 256, then code.
  Load it into executable VRAM and pass its address as the kernel object (as muse_spark does).
* Kernargs: `kernels/<kernel>.inc` gives the size and every offset (`<KERNEL>_KA_<ARG>`), with
  the type in the comment. The two trailing Triton scratch pointers are unused: pass 0.
* Grid: one workgroup a program, 1-D (`grid_x = programs * block`), except the reduce, whose
  grid is (query tokens, 16 heads): call `kfd_mgpu_set_grid_yz(16, 1)` before the enqueue and
  `kfd_mgpu_set_grid_yz(1, 1)` after (added to the runtime by this change).
* Grids: up `max_tiles * 4096 / n`, down `max_tiles * 8192 / n`, combine S rows, boundary R
  owned rows, attention = work-list length.
* Compile-time facts (Triton specialized on them; break them and the code is wrong):
  expert GEMMs are N = 4096 / K = 8192 (up) and N = 8192 / K = 4096 (down), H = 8192;
  attention `num_seqs`, `num_blocks`, `max_num_blocks_per_seq` and the strides are multiples of
  16, `HQ = 16`, `HK = 2`, `D = 128`, 7 query rows a sequence, at most 64 KV segments a
  sequence (`NUM_SEGMENTS_PER_SEQ`). Pointers are 16-byte aligned. `max_tiles`, `n_x_rows`,
  `rows_per_rank` and `my_rank` are not specialized.

Data layouts (weights preshuffled, KV cache shuffled, routing tiles) are documented in
`gluon/moe_gemm.py`, `gluon/boundary.py`, DESIGN.md, and implemented for the tests in
`hwtest/ergo_hwtest.py` (`shuffle_w`, `shuffle_ws`, `make_routing`, the K/V transposes).

## Hand-written kernels

`asm/elementwise/` holds generators, written by the agent agy, for six kernels that replace their
Gluon imports, with the same kernargs. The generators make `kernels/<name>.asm`; each kernel's
`.inc` gives its block, LDS and VGPR count. Commands:

| Kernel | Generator | Block |
| ------ | --------- | ----: |
| `ergo_ag_consume` | `gen_ag_consume.py 0 2048 256` | 256 |
| `ergo_ag_consume_mx` | `gen_ag_consume.py 1 2048 256` | 256 |
| `ergo_boundary_attn` | `gen_boundary.py 0 512` | 512 |
| `ergo_boundary_moe` | `gen_boundary.py 1 512` | 512 |
| `ergo_moe_combine_m32` | `gen_moe_combine.py 1 256` | 256 (Gluon: 512) |
| `ergo_moe_combine_m32_ns` | `gen_moe_combine.py 0 256` | 256 (Gluon: 512) |

Generator arguments are `[MX CH] BLOCK NAME OUT_DIR`, for example
`python3 asm/elementwise/gen_boundary.py 0 512 ergo_boundary_attn kernels`.

Measured on one MI455X (2026-12-21/22) with `asm/elementwise/bench_ew.py --check`, which checks
each kernel against numpy and then times it over back-to-back dispatches (us, M rows):

| Kernel | M = 448 Gluon | M = 448 new | M = 1024 Gluon | M = 1024 new | M = 4096 Gluon | M = 4096 new |
| ------ | ---: | ---: | ---: | ---: | ---: | ---: |
| `ergo_boundary_attn` | 39.5 | 35.9 | 15.7 | 11.9 | 41.2 | 29.2 |
| `ergo_boundary_moe` | 47.5 | 39.7 | 23.2 | 17.1 | 88.7 | 43.4 |
| `ergo_moe_combine_m32` | 11.0 | 10.1 | 19.2 | 15.9 | 74.7 | 50.4 |
| `ergo_moe_combine_m32_ns` | 9.8 | 9.2 | 17.3 | 14.2 | 61.2 | 40.4 |
| `ergo_ag_consume` | 76.9 | 75.4 | 82.8 | 83.0 | 38.1 | 24.4 |
| `ergo_ag_consume_mx` | 68.7 | 69.3 | 62.3 | 64.0 | 29.1 | 25.4 |

The bench's times at small M for the boundary and all-gather kernels are high for both versions,
and higher than at M = 4096. That points to the timing loop, not the kernels: compare the
M = 4096 column. With `CH = 8192` the all-gather kernels take 20.2 and 23.3 us at M = 4096, but
the grid changes from `4 * S` to `S` programs, so callers must change too. These builds keep
2048, which keeps the Gluon launch.

What changed from the Gluon kernels: no `s_wait_storecnt` after each inbox reset store (the resets
still use device scope, so no dirty `-0.0` line can overwrite a peer's later push); loads overlap
the RMS reductions; there is one pass over H in VGPRs; the combine skips remote picks with scalar
branches. `regen.sh` keeps these six files when it re-imports the rest.

`gen_moe_combine.py` refuses `BLOCK = 512`. At 16 waves, its cross-wave LDS reduction loads 16
floats into an 8-VGPR block, which overwrites EScale VGPRs whose global loads are still in flight.
That build hung a GPU (instruction-fetch fault) on 2026-12-21.

## Edit, rebuild, regenerate

* Tune instructions in `kernels/<kernel>.asm`, then `make && make verify`. `make parity` fails
  once a kernel is edited; that is expected. Hand-written kernels: edit the generator in
  `asm/elementwise/`, regenerate, then update `SHA256SUMS`.
* Structural changes go in the Gluon source (`gluon/`), then `gluon/regen.sh`, which recompiles,
  re-imports, regenerates `toolchain/isa/gfx1250_ext.inc`, rewrites `kernels/*.asm`, `*.inc` and
  `SHA256SUMS`, and runs the parity and verifier checks. **It overwrites hand edits** in the
  imported kernels; it keeps the six hand-written ones.
  It needs Triton with Gluon gfx1250 (tested: `vllm/vllm-openai-rocm:nightly`, Triton 3.8.0),
  `AITER_DIR` (an aiter checkout, tested at `a57ca35`) for the attention kernels, and `LLVM`
  pointing at an LLVM with gfx1250 (tested: AMD LLVM 24 from the ROCm SDK wheel).
* `gluon/test_ergo_kernels.py` is the Triton-launched version of the same checks (torch), for a
  host with a gfx1250 PyTorch.
* The importer and converter are generic (`arch/gfx1250/tools/gluon2plasm`, see its README).

## Known gaps

* On hardware, only the `moe`, `boundary` and `ag` tests have been run in this tree (one GPU,
  2026-12-22). The other tests may still find launch or layout mistakes, in `hwtest/` or in the
  kernels.
* Missing kernels of a TEP4 layer: QKV GEMM with QK-norm/RoPE/KV write, SWA attention, wo GEMM
  with the reduce-scatter push, router/bucketing with MXFP8 quantization of x, shared expert,
  layer-0 dense FFN, LM head, drafter (DESIGN.md has the list).
* Single GPU only so far: the tests point every inbox and x-buffer at local memory. The
  four-GPU Lamport transport (P2P VRAM, `kfd_mgpu_alloc_vram_p2p`) is untested.
