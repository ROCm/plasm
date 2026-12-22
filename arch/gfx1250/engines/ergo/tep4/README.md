# Ergo TEP4 kernels (4x MI455X, gfx1250)

Kernels for the Ergo verify step at high concurrency (c = 32-64, DSpark 7 rows a request) on
four GPUs: attention TP4, routed experts EP4 ("TEP4"). They were written in Gluon, compiled for
gfx1250 by Triton, and imported as plasm macro assembly (`kernels/*.asm`, one `G1250_*` macro a
instruction, branches as labels, over `toolchain/isa/gfx1250_ext.inc`). The design and the
static performance model are in [DESIGN.md](DESIGN.md).

**Status: assembled and statically checked, never run.** Every image is byte-identical to the
compiler's code object (`make parity`) and passes `toolchain/verify/amdgpu.py` for `gfx1250`, the
only target these kernels are built for. No kernel has executed on hardware or a simulator yet;
`hwtest/` is written for the first hardware session.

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
| `ergo_moe_combine_m16`, `_m32` | 256 | 32 | 112 | 136 | 2197 |
| `ergo_boundary_attn` | 512 | 256 | 89 | 112 | 930 |
| `ergo_boundary_moe` | 512 | 256 | 123 | 128 | 1847 |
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

## Edit, rebuild, regenerate

* Tune instructions in `kernels/<kernel>.asm`, then `make && make verify`. `make parity` fails
  once a kernel is edited; that is expected.
* Structural changes go in the Gluon source (`gluon/`), then `gluon/regen.sh`, which recompiles,
  re-imports, regenerates `toolchain/isa/gfx1250_ext.inc`, rewrites `kernels/*.asm`, `*.inc` and
  `SHA256SUMS`, and runs the parity and verifier checks. **It overwrites hand edits.**
  It needs Triton with Gluon gfx1250 (tested: `vllm/vllm-openai-rocm:nightly`, Triton 3.8.0),
  `AITER_DIR` (an aiter checkout, tested at `a57ca35`) for the attention kernels, and `LLVM`
  pointing at an LLVM with gfx1250 (tested: AMD LLVM 24 from the ROCm SDK wheel).
* `gluon/test_ergo_kernels.py` is the Triton-launched version of the same checks (torch), for a
  host with a gfx1250 PyTorch.
* The importer and converter are generic (`arch/gfx1250/tools/gluon2plasm`, see its README).

## Hand-written expert GEMMs (`asm/ergo_asm_moe_*`)

Replacements for `ergo_moe_up_*` / `ergo_moe_dn_*`, written by hand rather than compiled from Gluon:
`asm/gen_moe_ksp.py` emits LLVM assembly, and `asm/build_moe_ksp.py` builds it with clang and
imports the code object with `gluon2plasm` into `asm/ergo_asm_moe_{up,dn}.asm` (with `.inc`), over
their own macro include `asm/ergo_asm_moe_ext.inc`. `gluon/regen.sh` does not touch them. Each image
is byte-identical to its code object, and both pass `amdgpu.py --arch gfx1250`.

* Design: persistent G = 256 workgroups. A work item is (tile, 128-column block). Each of the 4
  waves streams its own K quarter through a private TDM ring, with no barrier inside the K loop.
  The waves' fp32 partials are reduced in LDS. Up fuses relu^2 + MXFP8 quantization with an LDS
  output burst; down writes bf16 rows of live tokens only.
* Inputs differ from the Gluon kernels (details in `asm/moe_ksp_test.py`):
  * Up's X / XS are pre-gathered in tile order; pad rows are X = 0, XS = 127.
  * W is packed as [E][N/32][K/128] units of 2176 B: 2048 B of preshuffled FP4, then the 128 B
    n32k4 scale block. The WS kernarg is unused.
  * Down takes `tilecnt` (live rows a tile).
  * Kernarg `g` (+88, 8-byte slot, the kernel reads the low 32 bits) is the number of workgroups
    launched, G = `grid_x / 128`. It fills the slot that the Gluon kernels give their unused
    profile-scratch pointer.
    * The kernels are persistent. There are `Meta[0] * 32` work items for up and
      `Meta[0] * 64` for down: item i is tile `i % Meta[0]`, 128-column block `i / Meta[0]`.
      Workgroup w processes items w, w + g, w + 2g, ...
    * `g` must equal the launched grid:
      * Smaller: workgroups g and above repeat other workgroups' items (same result, wasted work).
      * Larger: the items of the missing workgroup slots are never computed.
    * Any G works (checked at 7, 37, 64 and 256). Use 256, one workgroup a CU on MI455X.
      The grid does not depend on the routing, so it can be fixed when the graph is built.
* Check and time on GPU: `make krun && cd asm && python3 build_moe_ksp.py && python3 moe_ksp_test.py`
  (`build_moe_ksp.py` leaves the checked images in `build/asm_moe_ksp/`). It runs up -> down via krun
  against numpy for S:experts = 32:8, 40:16 and 448:64, then times S = 32 and 448 with 64 experts.
* Routing (tests and numbers below): EP4, so each of the S token rows on this rank picks its top 8 of
  256 experts. About S * 8 / 4 (token, expert) rows land on the 64 local experts, all active, 1.14 GB
  of W a GEMM.
  * S = 448 (conc 64 x 7 verify rows) gives about 14 rows an expert.
  * S = 32 (about 4-5 requests x 7) gives 1 row an expert.
* Measured on MI455X, 2026-12-22, GPU 0, in us (TB/s of W). The torch harness uses
  hipModuleLaunch, the median of 11 rounds of 30 dispatches with 50 ms between rounds; the stock
  columns are the Gluon `m32_n128_k512_b2` kernels. krun is this repo's runner, p50 of PLASM_KPROF
  GPU timestamps over 50 back-to-back dispatches.

  | S | up stock | up asm | down stock | down asm | chain stock (up+dn+combine) | chain asm | krun up asm | krun down asm |
  | --: | --: | --: | --: | --: | --: | --: | --: | --: |
  | 448 | 77.7 (14.7) | 66.9 (17.1) | 81.9 (13.9) | 67.6 (16.9) | 169.1 | 150.9 (-10.8%) | 66.3 | 67.6 |
  | 32 | 74.0 (15.4) | 64.6 (17.7) | 79.3 (14.4) | 62.7 (18.2) | 164.0 | 143.5 (-12.5%) | 64.9 | 63.0 |

## Known gaps

* Nothing here has run. Expect the first hardware session to find launch or layout mistakes in
  `hwtest/` as well as in the kernels.
* Missing kernels of a TEP4 layer: QKV GEMM with QK-norm/RoPE/KV write, SWA attention, wo GEMM
  with the reduce-scatter push, router/bucketing with MXFP8 quantization of x, shared expert,
  layer-0 dense FFN, LM head, drafter (DESIGN.md has the list).
* Single GPU only so far: the tests point every inbox and x-buffer at local memory. The
  four-GPU Lamport transport (P2P VRAM, `kfd_mgpu_alloc_vram_p2p`) is untested.
