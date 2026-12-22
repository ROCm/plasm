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
their own macro include `asm/ergo_asm_moe_ext.inc`. The same script builds four small IOD kernels
`asm/ergo_asm_iod_{drain,probe,classify,swap}` from `asm/iod_probe.hip` (hipcc -> LLVM -> `gluon2plasm`).
`gluon/regen.sh` does not touch any of them. Each image is byte-identical to its code object, and all
pass `amdgpu.py --arch gfx1250`.

* Design: persistent G = 256 workgroups. A work item is (tile, 128-column block). Each of the 4
  waves streams its own K quarter through a private TDM ring, with no barrier inside the K loop.
  The waves' fp32 partials are reduced in LDS. Up fuses relu^2 + MXFP8 quantization with an LDS
  output burst; down writes bf16 rows of live tokens only. The kernels are AID-aware (next section):
  every workgroup reads its weights from the HBM stacks of its own AID.
* Inputs differ from the Gluon kernels (details in `asm/moe_ksp_test.py`):
  * Up's X / XS are pre-gathered in tile order; pad rows are X = 0, XS = 127.
  * W is packed as [E][N/32][K/128] units of 2176 B (2048 B of preshuffled FP4, then the 128 B
    n32k4 scale block of the same n32 x k128), then placed in the AID-aware layout by
    `asm/aid_pack.py`: 1.34 GB for 64 experts (1.14 GB of data), in a 2 MiB-aligned buffer. The WS
    kernarg is unused.
  * Tile order: the tiles of even experts first, then odd (an expert's tiles stay consecutive). Any
    order gives the same result; this one keeps the experts on the AID that holds their W.
  * Kernarg `wphase` (+80): pointer to a u64, the home phase of W's 32 MiB chunks, measured once per
    W buffer by the iod kernels, which also fix up the packed W for it (next section). Up and down each take the mask of their own W.
  * Down takes `tilecnt` (live rows a tile).
  * Kernarg `g` (+88, 8-byte slot, the kernel reads the low 32 bits) is the number of workgroups
    launched, G = `grid_x / 128`. It fills the slot that the Gluon kernels give their unused
    profile-scratch pointer.
    * The kernels are persistent. A workgroup on AID a with rank r among that AID's G/2 workgroups
      processes the items r, r + G/2, r + G, ... of its AID's tile range (next section); item i of
      the range is tile `t0 + i % n_a`, 128-column block `i / n_a` (32 blocks for up, 64 for down).
    * `g` must equal the launched grid, and G must be a multiple of 8 (an aligned group of 8
      workgroups covers the 8 XCCs once, so the ranks are unique). Use 256, one workgroup a CU on
      MI455X. The grid does not depend on the routing, so it can be fixed when the graph is built.
* Check and time on GPU: `make krun && cd asm && python3 build_moe_ksp.py && python3 moe_ksp_test.py`
  (`build_moe_ksp.py` leaves the checked images in `build/asm_moe_ksp/`). It runs probe -> up -> down
  via krun and checks against numpy for S:experts = 32:8, 40:16, 448:64 and 448:45 with skewed routing,
  then times S = 32 / 448. `--ab` also runs the AID-unaware build of the same kernels
  (`build/asm_moe_ksp/plain/`, plain packed W) in the same process: their outputs must be bitwise
  equal (same math order), and it prints both timings. `--perf S:experts[:alpha]` picks the timed cases.
* Routing (tests and numbers below): EP4, so each of the S token rows on this rank picks its top 8 of
  256 experts. About S * 8 / 4 (token, expert) rows land on the 64 local experts.
  * S = 448 (conc 64 x 7 verify rows) gives about 14 rows an expert when all 64 are active.
  * S = 32 (about 4-5 requests x 7) gives 1 row an expert.
  * `alpha` > 0 skews expert popularity: the picks beyond one per active expert follow Zipf(alpha)
    over the active experts (alpha 1.5: the hottest expert gets ~12 tiles of 32 rows).

### AID-aware W layout and item mapping

MI455X (MI450 IOD) has 2 AIDs with 4 XCCs each. Every 16 KiB granule of HBM has a home AID, and an
XCC reads its own AID's granules faster: about 28 vs 44 ticks of latency for one cold load, and the
reads that cross to the other AID share one link that caps them at about 10 TB/s. With W spread
evenly over both AIDs (the plain packing), half of every GEMM's weight traffic crosses that link.
With every read remote, up takes 115 us instead of 62 (measured with `moe_ksp_test.py --force-phase
0xffffffffffffffff`, which inverts the home choice below; the outputs stay correct).

* Home of a granule at byte offset o of a buffer: `o14 ^ o17 ^ o20 ^ o23 ^ o26 ^ phase`, where
  phase is constant over each 32 MiB chunk of a buffer and depends on where the driver placed it
  physically (the hash runs on physical address bits, some above o26). The iod kernels measure it:
  `iod_drain` evicts L2 / MALL, `iod_probe` runs 16 single-lane probers (2 per XCC, AID from
  `MSG_RTN_GET_SE_AID_ID`) that time one cold load per granule, `iod_classify` takes the faster AID
  as the home of each granule and writes the majority phase of each chunk into the u64 mask (and
  the vote agreement, 96-99% in practice). `aid_pack.py` packs for phase 0, so `iod_swap` then
  exchanges the two halves of every block in the phase-1 chunks. Run once per W buffer at load time
  (about 10 ms), before the first GEMM.
  Seen so far: all chunks phase 0 for the test's W buffers, but chunks 16..31 phase 1 for a W buffer
  allocated on its own in krun, so the mask must be measured on the actual allocation.
* Layout (`asm/aid_pack.py`, mirrored by the kernels' address math): expert e lives on AID e & 1.
  For each pair of experts (2m, 2m+1) and 128-column block there are NSETS 128 KiB blocks; the two
  halves of a block (its even / odd 16 KiB granules, o14 = 0 / 1) are homed on different AIDs, and half
  `p = (e & 1) ^ parity(o17 ^ o20 ^ o23 ^ o26 of the block offset) ^ chunk phase` belongs to expert e.
  A half is 4 granules at 32 KiB (o15 / o16 are not in the hash): granule r holds n32 row r, so one
  TDM op (4 rows, row stride 32 KiB) still loads a whole step of one wave, with 7 consecutive steps
  of the wave in each granule. Wave w (K quarter w): full sets of 7 steps, then its remaining steps
  in a tail set shared with the other waves.
  * up (K 8192, 16 steps a wave): 2 full sets + 2 tail steps, 10 sets a block pair.
  * down (K 4096, 8 steps a wave): 1 full set + 1 tail step, 5 sets a block pair.
  * The cost is footprint, not traffic: 1.34 GB instead of 1.14 GB for 64 experts (partly filled
    16 KiB granules and tail sets); bytes read per item are unchanged.
* Mapping: each workgroup reads its AID (vxcc bit 2) and its rank among the G/2 workgroups of that
  AID, `(wg >> 3) * 4 + (vxcc & 3)`. The router puts the tiles of even experts first, and AID 0
  takes tiles [0, m), AID 1 takes [m, Meta[0]), m = ceil(Meta[0] / 2). So the two AIDs get equal
  work and disjoint experts. When the active experts have unequal parity counts, the few boundary
  tiles run on the other AID (correct, but those reads are remote).
* Per item and wave the kernel computes 2-3 W base addresses (full sets, tail) when it swaps in the
  next item: about 40 SALU per item, hidden behind the TDM stream.

### Results

Measured on MI455X, 2026-12-22, in us (TB/s of W).

* AID-unaware kernels against the stock Gluon kernels. Torch harness: hipModuleLaunch, median of 11
  rounds of 30 dispatches with 50 ms between rounds; the stock columns are the Gluon
  `m32_n128_k512_b2` kernels. krun is this repo's runner, p50 of PLASM_KPROF GPU timestamps over 50
  back-to-back dispatches. All 64 experts active.

  | S | up stock | up asm | down stock | down asm | chain stock (up+dn+combine) | chain asm | krun up asm | krun down asm |
  | --: | --: | --: | --: | --: | --: | --: | --: | --: |
  | 448 | 77.7 (14.7) | 66.9 (17.1) | 81.9 (13.9) | 67.6 (16.9) | 169.1 | 150.9 (-10.8%) | 66.3 | 67.6 |
  | 32 | 74.0 (15.4) | 64.6 (17.7) | 79.3 (14.4) | 62.7 (18.2) | 164.0 | 143.5 (-12.5%) | 64.9 | 63.0 |

* AID-aware against AID-unaware (`moe_ksp_test.py --ab`, krun, both in one process, outputs bitwise
  equal). GPU 0 or 2. "even/odd" = tiles of even / odd experts; a mismatch
  makes the boundary tiles remote. TB/s = W of the active experts (17.8 MB an expert a GEMM) / time;
  with skew a hot expert's W is read once per tile, so it counts once. Run-to-run spread is about +-2%.

  | S | experts | alpha | tiles (even/odd, max an expert) | up unaware us (TB/s) | up aware us (TB/s) | up | down unaware us (TB/s) | down aware us (TB/s) | down |
  | --: | --: | --: | :-- | --: | --: | --: | --: | --: | --: |
  | 448 | 64 | 0 | 64 (32/32, 1) | 68.0 (16.8) | 62.2 (18.3) | -8.5% | 67.2 (17.0) | 65.2 (17.5) | -3.0% |
  | 448 | 64 | 0.5 | 67 (34/33, 2) | 73.8 (15.5) | 67.9 (16.8) | -8.0% | 69.3 (16.5) | 67.9 (16.8) | -2.0% |
  | 448 | 64 | 1.0 | 74 (33/41, 6) | 79.2 (14.4) | 73.4 (15.5) | -7.3% | 75.4 (15.1) | 72.8 (15.7) | -3.4% |
  | 448 | 64 | 1.5 | 82 (50/32, 12) | 84.9 (13.4) | 82.1 (13.9) | -3.3% | 80.5 (14.2) | 78.9 (14.5) | -2.0% |
  | 448 | 45 (70%) | 0 | 45 (21/24, 1) | 53.3 (15.0) | 50.4 (15.9) | -5.4% | 52.9 (15.2) | 50.1 (16.0) | -5.3% |
  | 448 | 45 (70%) | 0.5 | 51 (23/28, 3) | 57.8 (13.9) | 54.6 (14.7) | -5.5% | 54.7 (14.7) | 53.6 (15.0) | -2.0% |
  | 448 | 45 (70%) | 1.0 | 58 (21/37, 7) | 63.5 (12.6) | 59.6 (13.5) | -6.1% | 60.6 (13.2) | 59.0 (13.6) | -2.6% |
  | 448 | 45 (70%) | 1.5 | 63 (39/24, 12) | 65.1 (12.3) | 59.4 (13.5) | -8.8% | 63.0 (12.7) | 61.1 (13.1) | -3.0% |
  | 32 | 64 | 0 | 64 (32/32, 1) | 64.3 (17.7) | 62.0 (18.4) | -3.6% | 62.4 (18.3) | 60.4 (18.9) | -3.2% |
  | 32 | 48 | 0 | 48 (24/24, 1) | 49.2 (17.4) | 46.6 (18.4) | -5.3% | 48.1 (17.8) | 46.7 (18.3) | -2.9% |
  | 32 | 32 | 0 | 32 (16/16, 1) | 33.7 (16.9) | 32.3 (17.7) | -4.2% | 33.3 (17.1) | 32.3 (17.7) | -3.0% |
  | 32 | 32 | 0 | 32 (15/17, 1) | 33.7 (16.9) | 33.4 (17.1) | -0.9% | 33.0 (17.3) | 33.2 (17.2) | +0.6% |
  | 32 | 16 | 0 | 16 (9/7, 1) | 19.2 (14.9) | 19.0 (15.0) | -1.0% | 19.1 (14.9) | 19.4 (14.7) | +1.6% |

  * With balanced parity, up gains 4-9% and down 2-5%. Another 448:45 draw (20/25) gave -3.0% / -3.5%.
  * Unbalanced parity costs the most when there are few tiles: a workgroup keeps the same tile in
    every round, so the one or two remote boundary tiles all run on a few workgroups, and the
    persistent kernel waits for them. Open: spread those items over more workgroups.

## Known gaps

* Nothing here has run. Expect the first hardware session to find launch or layout mistakes in
  `hwtest/` as well as in the kernels.
* Missing kernels of a TEP4 layer: QKV GEMM with QK-norm/RoPE/KV write, SWA attention, wo GEMM
  with the reduce-scatter push, router/bucketing with MXFP8 quantization of x, shared expert,
  layer-0 dense FFN, LM head, drafter (DESIGN.md has the list).
* Single GPU only so far: the tests point every inbox and x-buffer at local memory. The
  four-GPU Lamport transport (P2P VRAM, `kfd_mgpu_alloc_vram_p2p`) is untested.
