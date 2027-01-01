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
* The serve engine does not use this expert-per-AID layout: its router emits tiles in ascending
  local-expert order, so the serve images split every expert's columns over both AIDs instead (next
  section) and take any tile order.
* Per item and wave the kernel computes 2-3 W base addresses (full sets, tail) when it swaps in the
  next item: about 40 SALU per item, hidden behind the TDM stream.

### Column-split W / WS layout (the serve images: `_sx*`, `_px*`, iodc)

The packed layout above wastes 15% of HBM (1.34 GB a GEMM). Every image the serve engine loads reads a layout without
padding instead: one 2 MiB-aligned buffer `[W region | WS region]` of exactly W + WS bytes (1,140,850,688 B for up and for
down), with kernarg `ws` (+40) = `w + WSR`, WSR = 2^30.

* **Column split** (`gen_moe_ksp.py SX=1 CS=1`, `gen_moe_pf.py --sx --cs`, `aid_pack.py` `cs_offsets` / `cs_pack`,
  host packer `../serve/ergo_moe_pack.inc` mode 3): 128-column block nb of every expert is homed on AID `(nb >> 1) & 1`
  (runs of 256 columns alternate, so a prefill 256-column tile is on one AID), with no expert permutation. The
  workgroups of AID a take every tile over the column blocks homed on a, so the two AIDs get equal work for any
  routing and tile order.
* It is the split layout below applied to 2E virtual experts of N/2 columns: virtual position `p = 2e + h`, virtual
  block `nb' = ((nb >> 2) << 1) | (nb & 1)`, virtual n32 row `4 nb' + r`. Run `aid_pack.py` for the self-check.
* The Gluon m16 down reads the same buffer: one of its 1024-B 16-column slices is half of a 2048-B unit here (same
  shuffle bytes), so `../gen/gen_moe_iodc.py` only rewrites its weight addresses (the iodc down, "Serve MoE chain").

The split layout itself, used as the formula base (`aid_pack.py` `sx_offsets`):

* Notation: p = AID-layout position, m = p >> 1, h = p & 1, R = n32 row = 4 nb + r, kc = k128 step,
  par(o) = parity(o & 0x4920000), all offsets from the buffer base.
* W, 2048 B a (p, R, kc): `blk = ((m * N/128 + nb) * K/1024 + kc / 8) << 17`,
  `off = blk + (h ^ par(blk)) * 16 KiB + r * 32 KiB + (kc % 8) * 2048`. A granule holds 8 consecutive steps of one
  n32 row. One TDM op a wave a step still loads 4 rows (ksp) or 2 rows (pf) of 2048 B with a row stride of 32 KiB.
* WS, 128 B a (p, R, kc) (n32k4): stream offset `s = R * K + kc * 128` inside the expert's N*K/32 B, granule
  `G = s >> 14`, `blk = WSR + ((m * N*K/2^21 + G / 4) << 17)`, `off = blk + (h ^ par(blk)) * 16 KiB + (G % 4) * 32 KiB + s % 16 KiB`.
  WSR = W bytes rounded up to 2 MiB; buffer = WSR + E*N*K/32.
* Both regions use the same 128 KiB block / o14 half / 32 MiB chunk-phase convention. So one probe + classify +
  `iod_swap` over the whole buffer fixes both regions. The mask covers 35 chunks.
* Kernels: same TDM ops and LDS as the packed images. The scales of a step (4 rows x 128 B) come with one per-lane
  async load (32 lanes x 16 B) into slot + 8192. In pf, waves 2 and 3 load the scales of their 128-column block
  while waves 0 and 1 load XS, so every wave issues one async op a step. Timing against the packed images on the
  same routing, ksp and pf, is in `build/sx_bench.py`: all points within -2.4% .. +1.3% (up + down).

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

### Production routing (what to test against)

Measured 2026-12-22 by running the serve engine (`../serve`, its own MoE kernels) on 4x MI455X under
the InferenceX AgentX client:
* aiperf 0.15, scenario `inferencex-agentx-mvp`, concurrency 32, 900 s;
* traces `semianalysisai/cc-traces-weka-062126-256k`, with prompt text synthesized by aiperf from the
  traces' block hashes;
* 552 requests, ISL mean 64.6k, OSL mean 535.

A routing dump (an engine build flag, not committed) recorded every token's top-8 experts in all 63 MoE layers.
* Decode steps in this engine held only 10-18 requests: prefill runs in separate 4096-token steps.
* So the batches below are pooled from 310k decode tokens of 4182 request streams. A token's experts
  depend only on its own context.
* "x 7" = 7 consecutive tokens of each request, standing in for a speculative verify block.

Per GPU and MoE layer (EP4, 64 local experts), p10 / p50 / p90. alpha is fitted with the generator
`moe_ksp_test.py` uses: every active expert gets one row, and the other rows are drawn Zipf(alpha).

| batch | S | active experts | max rows an expert | 32-row tiles | alpha | busiest GPU / mean rows |
| :-- | --: | :-- | :-- | :-- | :-- | :-- |
| 32 requests (c32 decode) | 32 | 25 / 31 / 36 | 5 / 7 / 12 | 25 / 31 / 36 | 0.5 / 0.9 / 1.2 | 1.19 / p90 1.36 |
| 32 requests x 7 | 224 | 48 / 54 / 60 | 28 / 47 / 84 | 50 / 56 / 62 | 0.6 / 0.8 / 1.0 | 1.16 / p90 1.30 |
| 224 requests x 1 (control) | 224 | 51 / 56 / 61 | 28 / 46 / 81 | 53 / 58 / 63 | 0.6 / 0.8 / 0.9 | 1.15 / p90 1.29 |
| 64 requests x 7 | 448 | 55 / 59 / 63 | 55 / 92 / 161 | 62 / 68 / 73 | 0.6 / 0.8 / 0.9 | 1.15 / p90 1.29 |

* Skew is moderate and stable: alpha is about 0.8 at every batch size, and per-layer medians fall in 0.5-1.1.
* Layers differ. Layers 1-8 are nearly uniform (61-64 active at S = 448); layers 23-28 are the sparsest (53-56).
* Consecutive tokens of one request share few experts: at S = 224, 54 active against 56 for independent tokens.
* The four GPUs are uneven: the busiest gets 1.15-1.2x the mean rows. In a synchronous TEP4 layer this
  costs about as much as the skew inside a GPU.
* Test points: `448:59:0.8` (typical), `448:55:0.8` (sparse layers), `224:54:0.8`, `32:31:0.9`.
  In the AID table above, the 448:45 rows are sparser than production, and 448:64 alpha 1.5 is more skewed.

## Serve MoE chain (frozen 2027-01-01)

The routed experts of the serve engine (`../serve`) run on one of two chains:

* **Gluon** (default): the Gluon-generated kernels of `kernels/` (the production chain).
* **Hand-written** (`ERGO_MOE_ASM=1`): the A8W4 GEMMs of `asm/` on the column-split layout (previous sections). By step
  size M (rows of the step on this GPU):
  * **M ≤ 64:** 16-row tiles. The 16-row gather up `ergo_asm_moe_up_sxf` feeds the iodc m16 down
    `kernels/ergo_moe_dn_m16_n128_k512_iodc`. The two kernels hand over through the Gluon df flag words
    (`F[4 (tile 32 + block) + wave]`). The down's poll is bounded: on timeout it writes the error word
    `0xdead0000 | tile` and finishes.
  * **64 < M < 192:** 32-row tiles, the gather up `ergo_asm_moe_up_sxg` + the barrier-free ksp down `ergo_asm_moe_dn_sx`.
  * **M ≥ 192:** the shared expert runs on queue B, so the plain pair `ergo_asm_moe_up_sxpg` + `ergo_asm_moe_dn_sxpt`
    runs (the persistent barrier-free down would starve queue B).
  * **Prefill** (M ≥ `--moe-asm-pf-m`, default 1152): the 64-row pair `_px`, or `_pxp` on queue-B steps, fed by the
    fused quantization + gather kernel `../serve/kernels/k_cb_moe_quant_gather_ergo`.
  * The gather ups read the B3t MXFP8 rows (token order) themselves, row r of tile t = token `tile_tok_ids[BM t + r]`,
    so no gather kernel runs and B3t runs beside the router. Pad rows come from row `CB_MAX_M` of `moe_pre_q4` /
    `moe_pre_sc` (X = 0, XS = 0x7F, written at init).
  * Flag epochs wrap at 2^31 − 1: the flags are zeroed on the GPU and the next dispatch is barriered.
  * Details: the header of `../serve/ergo_moe_asm.inc`.

### Selecting the chain

| Setting | Chain |
|---|---|
| `ERGO_MOE_ASM` unset or `0` | Gluon |
| `ERGO_MOE_ASM=1` (any nonzero value) | hand-written |
| `--moe-asm 0` / `--moe-asm 1` | overrides the environment |

* The engine reads `ERGO_MOE_ASM` at startup (`moe_mode_resolve` in `../serve/ergo_serve_main.asm`) and prints the
  choice and its source, e.g. `[ERGO-SERVE] MoE chain: hand-written ASM (...) (ERGO_MOE_ASM)`.
* `../serve/tools/agentx_run.sh` passes the environment through: `ERGO_MOE_ASM=1 tools/agentx_run.sh`.
* The other `--moe-asm-*` knobs keep their defaults.

### Kernel variants

Name key: `ergo_asm_moe_<up|dn>_<tier><layout>[<options>]`.

* **Tier:** `s` = decode ksp (`asm/gen_moe_ksp.py`: 256 persistent workgroups, a workgroup_item = (tile, 128-column
  block), 4 waves split K); `p` = prefill port (`asm/gen_moe_pf.py`: 64-row tiles, a workgroup a (tile, 256 columns)).
* **Layout:** `x` = column-split W / WS.
* **Options:**
  * no letter = barrier-free pair: the up writes per-tile flags (BF) and the inter scales in the XSL layout, and the
    down waits on those flags instead of a dispatch barrier;
  * `p` = plain: no flags, barriers between the kernels (queue-B steps);
  * `g` = gather up (GX): reads the token-order X through `tile_tok_ids`;
  * `t` = the down counts live rows from `tile_tok_ids` (TTC);
  * `f` = 16-row tiles with the Gluon m16 flag words and inter layout.

| Image | Role in the frozen chain | What it is |
| ----- | ------------------------ | ---------- |
| `ergo_asm_moe_up_sxf` | up, M ≤ 64 | 16-row gather up, BF flag words = the Gluon m16 df down's |
| `ergo_moe_dn_m16_n128_k512_iodc` (`kernels/`) | down, M ≤ 64 | production Gluon m16 df down edited by `../gen/gen_moe_iodc.py`: reads our down W, kernarg `wphase`, bounded poll |
| `ergo_asm_moe_up_sxg` | up, 64 < M < 192 | `_sx` up + gather (GX), without QG |
| `ergo_asm_moe_dn_sx` | down, 64 < M < 192 | barrier-free ksp down (BF, XSL, TTC) |
| `ergo_asm_moe_up_sxpg` | up, M ≥ 192 (queue B) | plain gather up |
| `ergo_asm_moe_dn_sxpt` | down, M ≥ 192 (queue B) | plain down + TTC |
| `ergo_asm_moe_{up,dn}_px` | prefill | 64-row barrier-free pair (`--bk128 --aid --sx --cs --bf --xsl`) |
| `ergo_asm_moe_{up,dn}_pxp` | prefill, queue B | 64-row plain pair |
| `ergo_asm_iod_{drain,probe,classify,swap}` | init | measure the chunk phase of every W buffer and fix up the phase-1 chunks |
| `ergo_asm_moe_up_sx` | built, not dispatched | barrier-free up that waits for the fused quant + gather kernel's row-ready flags (QG); replaced by `_sxg` |
| `ergo_asm_moe_{up,dn}_sxp` | built, not dispatched | plain pair without gather / TTC; replaced by `_sxpg` / `_sxpt` |
| `ergo_asm_moe_{up,dn}` | not in serve | the 2026-12-22 ksp kernels on the packed layout with pre-gathered X (`asm/moe_ksp_test.py`, krun) |

* The three images that are built but not dispatched stay because the kernel-id table (`cb_ax_plain_kid`) and the
  attention engine copy use their slots.
* `../serve/kernels/k_cb_moe_gather_x_ergo` (separate gather) runs only with `--moe-asm-qg 0`.
* Retired variants (lower-LDS NS=2, the shared-expert fold, the 32-row flag ups, IOD on Gluon-layout weights, the
  expert-permuted `_sv` / `_pf` images) and the research benches are in `/home/shaoclee/moe_archive` (`MANIFEST.md`).

### Layer time: full S range, one GPU, shared expert alongside

µs per MoE layer, the mean of 6 batches × 8 iterations × 4 layers, on GPU 0 with the serve-built images.

* **Setup:** the hand-written chain as serve selects it, against the production Gluon chain, with the shared expert on
  the serve schedule: single queue below S = 192, queue B from S = 192.
* **Checks** passed at every S (chain bench):
  * the 16-row path bitwise against the reference chains, on the mid activations, their scales, the output and the
    reduced output;
  * the gather up bitwise against the pre-gathered up;
  * the flag epochs strictly increasing.

| S | Hand-written path | Hand-written µs | Gluon µs | Δ µs | Δ % |
|---|---|---:|---:|---:|---:|
| 7 | 16-row (`_sxf` + iodc) | 51.51 | 55.06 | −3.55 | −6.4% |
| 32 | 16-row | 93.81 | 97.49 | −3.68 | −3.8% |
| 64 | 16-row | 113.32 | 118.09 | −4.77 | −4.0% |
| 96 | 32-row, `_sxg` + `_sx` | 137.25 | 142.72 | −5.47 | −3.8% |
| 128 | 32-row | 155.11 | 187.45 | −32.34 | −17.3% |
| 160 | 32-row | 162.60 | 196.36 | −33.76 | −17.2% |
| 192 | queue B, `_sxpg` + `_sxpt` | 196.90 | 253.25 | −56.35 | −22.3% |
| 224 | queue B | 200.14 | 256.00 | −55.86 | −21.8% |
| 448 | queue B | 228.85 | 268.61 | −39.76 | −14.8% |
| 1024 | queue B | 292.99 | 308.71 | −15.72 | −5.1% |
| **c32 weighted** | | **130.08** | **137.92** | **−7.84** | **−5.7%** |
| **c64 weighted** | | **181.11** | **190.70** | **−9.59** | **−5.0%** |

The weighted rows use the step mix of the AgentX runs `P9_ergo_serve/run_main1230_c{32,64}/steps.bin`: each step is
binned to the nearest S above, and steps above 1024 rows count as 1024 (4.6% of steps at c32, 17.2% at c64).

| S | 7 | 32 | 64 | 96 | 128 | 160 | 192 | 224 | 448 | 1024 |
|---|---|---|---|---|---|---|---|---|---|---|
| c32 | 0.2040 | 0.3288 | 0.1566 | 0.0821 | 0.0395 | 0.0077 | 0.0008 | 0.0025 | 0.0078 | 0.1703 |
| c64 | 0.1511 | 0.2585 | 0.1111 | 0.0199 | 0.0016 | 0.0004 | 0.0003 | 0.0015 | 0.0058 | 0.4497 |

### Server A/B (AgentX, 4 × MI455X, 600 s, 2027-01-01)

Hand-written (`ERGO_MOE_ASM=1`) vs Gluon, the same build, one arm at a time. Total tok/s is aiperf's effective total
throughput; p90 interactivity is aiperf's `output_token_throughput_per_user` at p90 (tok/s per user). Both come from
each run's `client/profile_export_aiperf.json` (`../serve/tools/moe_ab_report.py --vs`).

| Concurrency | Total tok/s: hand-written | Total tok/s: Gluon | Δ | p90 interactivity: hand-written | p90 interactivity: Gluon | Δ |
|---|---:|---:|---:|---:|---:|---:|
| c64 | 246,800 | 245,312 | +0.61% | 350.6 | 337.4 | +3.9% |
| c32 | 208,918 | 206,913 | +0.97% | 405.9 | 386.0 | +5.2% |

* Before the freeze (32-row ksp at every S, `run_p14v5_c64_asm{1,0}`), c64 was 243,623 vs 243,958 total tok/s (−0.14%)
  and p90 interactivity 332.7 vs 337.5 (−1.4%).
* Run directories: `P9_ergo_serve/run_p14yc_c{64,32}_{ours,gl}` (client export, `serve.log`, `steps.bin`, kernel
  stamps `ks.bin`). That A/B ran with the engine flags of the day, `--moe-asm 1 --moe-yf 64 --moe-gx 1` vs
  `--moe-asm 0`. `ERGO_MOE_ASM=1` selects the same chain, and all 198 kernel images of the frozen build are
  byte-identical to that build's.

Selftest (4 GPUs, the seed-600 prompt of 600 tokens, 8 tokens generated):

| Chain | TOK 0–7 | Median decode |
|---|---|---:|
| Gluon | `9 9 248 1 7155 15019 61442 1390` | 5.03 ms |
| Hand-written | `9 9 248 1 7155 554 971 614` | 4.57 ms |

The chains agree through TOK 4 and then split, because their up GEMMs add in a different order. The prefill hidden
state differs by 6.2% relative L2, the same as before this chain.

### Reproduce

Build, in the plasm container:

```sh
cd arch/gfx1250/engines/ergo/tep4/asm && python3 build_moe_ksp.py
cd ../../serve && make -j16 all    # -> "all 152 engine kernels present in build/", "STATIC_ELF_OK: build/ergo_serve_kfd"
```

The iodc down's `.asm` / `.inc` are checked in next to the production df down in `kernels/`, and `make` assembles them.
`../gen/gen_moe_iodc.py` (run by hand, with `nasm` on the PATH) regenerates them byte-identically from
`kernels/ergo_moe_dn_m16_n128_k512_df.asm`: it checks every weight address of the edited kernel against
`aid_pack.cs_offsets` and reassembles the result.

Layer table (GPU 0; chain bench in `asm/moe_chain_bench/`, data in `$MOE_BENCH_DATA`, default `/home/shaoclee/moe_bench_data`):

```sh
asm/moe_chain_bench/setup.sh       # krun3, spins, weights (rng 123), serve-image shims; re-run after a serve build
asm/moe_chain_bench/run_table.sh   # the 10 S above -> $MOE_BENCH_DATA/logs/tb_<S>_*.log
# one case: python3 asm/moe_chain_bench/bench_moe_chain.py --case 32:31:0.9 --sweep --serveimg --table --tag _tb
```

Selftest and server A/B (4 GPUs, from `../serve`):

```sh
OUT=<dir> tools/moe_selftest.sh both   # ERGO_MOE_ASM=1, then unset; checks the tokens above
OUTROOT=<P9_ergo_serve> TAG=<name> tools/moe_ab.sh   # agentx_run.sh arms c64 ours, c64 gl, c32 ours, c32 gl (DURATION=600)
tools/moe_ab_report.py --vs $OUTROOT/run_<name>_c64_ours $OUTROOT/run_<name>_c64_gl $OUTROOT/run_<name>_c32_ours $OUTROOT/run_<name>_c32_gl
tools/moe_ks_report.py $OUTROOT/run_<name>_c64_ours/ks.bin $OUTROOT/run_<name>_c64_gl/ks.bin   # per step type: step ms, up / down µs
```

## Hand-written attention (`asm/ergo_asm_attn_*`)

Paged fp8 GQA attention over our own KV layout, with dynamic split-KV and a merge kernel. These are replacements
for `ergo_attn_verify_fp8kv_p*` / `ergo_attn_reduce_*`, written by hand rather than compiled from Gluon.
`asm/gen_attn_verify2.py`, `asm/gen_attn_verify.py` and `asm/gen_attn_merge.py` emit LLVM assembly.
`asm/build_attn.py` builds it with clang and imports the code objects with `gluon2plasm` into
`asm/ergo_asm_attn_*.asm` (with `.inc`), over their own macro include `asm/ergo_asm_attn_ext.inc`. Each image is
byte-identical to its code object, and all pass `amdgpu.py --arch gfx1250`.
The fp8 WMMA is VOP3P opcode 0x80, so `gluon2plasm/g1250_isa.py` now decodes the VOP3P opcode as 8 bits
(word0 [23:16]; it was 7). For every opcode below 0x80 the encoding is unchanged: the MoE images rebuild
byte-identical, and their macro include differs only in the mask (`& 0xFF`).

| Kernel | Generator, config | Block | LDS (B) | VGPRs | Use |
| ------ | ----------------- | ----: | ------: | ----: | --- |
| `ergo_asm_attn_verify_q7` | `gen_attn_verify2.py QLEN=7 G=4` | 64 | 65552 | 384 | verify step, 7 query tokens a sequence |
| `ergo_asm_attn_decode_q1` | `gen_attn_verify.py QLEN=1 G=2` | 32 | 65536 | 320 | plain decode, 1 query token |
| `ergo_asm_attn_merge_q7`, `_q1` | `gen_attn_merge.py QLEN=7` / `1` | 32 | 0 | 32 | combines the splits, resets the claim counters |
| `ergo_asm_attn_verify_q7_pb` | `gen_attn_verify2.py QLEN=7 G=4 PB=1` | 64 | 65552 | 384 | `_q7` with bf16 split partials |
| `ergo_asm_attn_merge_q7_pb` | `gen_attn_merge.py QLEN=7 PB=1` | 32 | 0 | 32 | merge of bf16 partials |

**Partial precision switch (`PB`).** Both generators take `PB=1`: the split partials O/l are written as bf16
(OP rows of 256 B instead of 512 B fp32; lse stays fp32). The verify and merge kernels must agree, so launch
either the `_q7` pair or the `_q7_pb` pair, never one of each. bf16 partials are 5.5 us faster at the
production shape (table below) and pass the same accuracy checks. The fp32 pair stays for comparison and as a
fallback. `gen_attn_verify.py` (q1) has no `PB` option: with 10 splits its partials cost little.

Other query lengths are generator flags:
* `gen_attn_verify.py` supports QLEN 1-8, one wave a (seq, kv head, split).
* `gen_attn_verify2.py` supports QLEN 5-8, two waves a split.

Add a row to `KERNELS` in `build_attn.py` to ship one.

* **KV layout, not the serve engine's.** fp8 e4m3, 128-token pages, no scales, "shuffled" so that a TDM copy of
  a page lands in LDS as WMMA operands. The serve engine today uses 16-token pages with f32 scales; adopting
  these kernels means moving its pages to this layout (next list).
  * K `[num_pages][2][128/16][128 rows][16]`.
  * V `[num_pages][2][128/16 row groups][128 dims][16]`.
  * The exact index maps and the full input contract are in `asm/attn_test.py`.
* **Per page:**
  * The page's K and V are TDM-copied into a 2-slot LDS ring (32 KB a slot).
  * S^T = K Q^T with `v_wmma_f32_16x16x128_fp8_fp8`. The query columns are QLEN tokens x 8 heads: two tokens
    a 16-column tile, with a per-lane causal / sliding-window mask on boundary pages only.
  * Online softmax with packed fp32 math. The O rescale is skipped when no lane's max changed.
  * P goes to fp8 in place, then O^T += V^T P^T.
  * The O tiles live in VGPRs 256 and up (`s_set_vgpr_msb`).
* **2-wave verify kernel (`_q7`).** One workgroup of two waves a (seq, kv head, split). Wave w owns column
  tiles 2w and 2w+1. Wave 0 runs the page ring: claims, TDM issue and wait, zeroing the tail rows of the last
  page. A page's start row goes to wave 1 through a 16 B LDS mailbox, with one workgroup barrier a page. This
  halves the per-wave compute of a page. The single-wave version is compute-bound at QLEN 7 (325 us, below).
* **Split-KV, dynamic.**
  * The host gives sequence s `NSPLIT[s]` workgroups per kv head, proportional to its pages so that the grid
    fills the GPU once (`plan()` in `attn_test.py`).
  * Each workgroup claims G-page granules of its (seq, kv head) from an atomic counter, so fast workgroups take
    more pages and all of them finish within a few us of each other.
  * One result a workgroup: bf16 O directly when `NSPLIT[s] == 1`, else O/l and lse partials.
  * `ergo_asm_attn_merge_q*` (grid (QLEN x 16, num_seqs)) combines the partials, any split count. It also
    zeroes the counters, so attention + merge relaunch as a pair. Attention launched alone a second time sees
    used counters and does nothing.
  * The counters are int32, 256 B apart. Packed counters make one L2 channel an atomic hot spot that slows the
    whole KV stream by 14%.
* **Launch.**
  * Attention: grid_x = len(MAP), 1-D.
  * Merge: grid (QLEN x 16, num_seqs) (`kfd_mgpu_set_grid_yz`).
  * Kernarg `g` must equal the G the kernel was built with (q7: 4, q1: 2).
  * The block table needs G - 1 readable entries past each row's end: pad one row.
* **Check and time on GPU:** `make krun && cd asm && python3 build_attn.py && python3 attn_test.py`.
  * Correctness: 21 cases (variants `7`, `7pb`, `1`; global and SWA 512; lengths 7 to 16k; page-edge windows; 1 to 64
    splits) against float64 softmax attention, each launched twice so the second launch tests the counter
    reset.
  * Pass rule: all finite, counters zero, max abs error <= 0.15, rel L2 <= 0.03. fp8 P in the PV product
    dominates the error.
  * Timing: `--perf variant:splits,...` (variant `7`, `7pb` or `1`) at 64 sequences x 162048 tokens.

### Results

Production verify shape: 64 sequences x 162048 tokens, 2 KV heads a GPU, 5.31 GB of fp8 KV a layer a GPU;
the HBM floor at 20 TB/s is 265.5 us. MI455X, 2026-12-23.
* krun = `attn_test.py` (`timestaged` attention + merge pairs, 20 iterations).
* torch = hipModuleLaunch, median of 20.
* Gluon = the stock `ergo_attn_verify_fp8kv` + reduce, page 64 / 128, torch harness, 2026-12-22.

| Kernel | QLEN | splits a (seq, kvh) | attention + merge, krun us (TB/s) | torch us | Gluon us |
| ------ | ---: | ---: | ---: | ---: | ---: |
| `ergo_asm_attn_verify_q7` | 7 | 8 | 290.5 (18.3) | 294.8 | 488-502 |
| `ergo_asm_attn_verify_q7` | 7 | 10 | 293.7 (18.1) | 296.1 | |
| `ergo_asm_attn_verify_q7_pb` (bf16 partials) | 7 | 8 | 285.3 (18.6) | 291.2 | |
| single-wave `gen_attn_verify.py QLEN=7 G=4` | 7 | 10 | | 324.9 | |
| `ergo_asm_attn_decode_q1` | 1 | 10 | 279.8 (19.0) | 280.2 | |

### Remaining opportunity: QLEN 7 at 295 us against 265.5 us

The kernel is now bound by the KV stream, not by compute. Timing-only builds (wrong results) of the 2-wave
kernel at the shape above, torch harness:

| build | us |
| :-- | --: |
| shipped kernel | 295.4 |
| no compute at all (pure page stream) | 288.7 |
| no partial stores | 288.9 |
| no compute and no partial stores | 280.3 |
| half the partial stores (the bytes of bf16 partials) | 292.9 |

These did not move the no-compute floor:
* 3 ring slots;
* issuing page i+1 before waiting for page i (two barriers a page);
* 5 workgroups a CU instead of 4;
* skipping the Q loads.

What is left, largest first:

1. **Partial-result stores, about 7 us.**
   * With 8 splits a (seq, kvh), the split workgroups write about 29-37 MB of fp32 O/l + lse.
   * They write it in one burst at the end, because dynamic claiming makes every workgroup finish together.
   * Candidates:
     * bf16 partials: done, the `_pb` pair (-5.5 us krun, -3.9 us torch).
     * Store full 128 B lines per instruction: today each instruction writes 2 x 16 B pieces of 16 rows.
     * Fewer splits per sequence where the grid allows it.
2. **The separate merge launch: at most about 2 us** (measured 2026-12-23: replacing the merge launch by a
   counter memset saves 2.1 us with bf16 partials). Fusing it into the attention kernel:
   * Each workgroup bumps a done-counter of its (seq, kvh) after its partial stores, with release ordering.
   * The last one merges from L2 (acquire), writes bf16 O, and resets both counters.
   * This removes a launch and its ramp, and the last workgroup keeps its own partial in registers.
3. **Ramp-up, tail and steady-state bandwidth, about 8 us.** The q1 kernel, with no partials worth mentioning,
   sits at 279.8 us against 265.5.
   * Ramp-up: the first page of 1024 workgroups at once.
   * Tail: the last granules plus the epilogue.
   * Candidates: smaller granules near the end of a sequence (G = 4 → 1 for the last granules); prefetch the
     first page's block-table entry with the MAP load.
4. **Compute, about 6.5 us** (shipped 295.4 against the no-compute 288.7). It is no longer the limiter.
5. **Serve-engine integration (pinned, not started).**
   * Move the serve KV cache to 128-token shuffled fp8 pages without scales.
   * Make the KV-append write that layout.
   * Swap in `ergo_asm_attn_verify_q7` / `_decode_q1` plus the merge for the global layers, with a host
     `plan()` per step.
   * SWA layers: same kernels, `window` = 512.

## Attention integration TODO (serve engine, `../serve`)

What it takes to run `asm/ergo_asm_attn_*` inside the serve engine in place of its own `k_cb_gqa_*` kernels. Each item
says what the serve side does today and what our kernels expect. (The MoE is integrated: "Serve MoE chain" above.)

### Attention

1. **KV page size, 16 → 128 tokens.**
   * The serve block manager, block tables (`bt_full`, `bt_swa`) and radix tree use 16-token pages today:
     4096 B of FP8 KV a page plane (`ergo_batch_consts.inc`).
   * Our kernels need 128-token pages: 32 KB a page and layer for K and V of the 2 kv heads.
   * Decide the radix granularity:
     * Matching prefixes in 128-token units costs prefix-cache hits.
     * The alternative is to keep 16-token radix nodes inside 128-token pages, with copy-on-write of a
       partially shared page.
   * Re-size the pool constants (`CB_KV_FP8_LAYER_B`, `CB_KV_FP8_PLANE_B`), the host KV tier arena
     (`KV_TIER.md`) and `k_kv_page_copy_ergo`.
   * SWA layers: window 512 spans 4-5 pages instead of 32. `RADIX_NULL` pages inside a window must never be
     handed to the kernel (`KV_TIER.md` §3.6).
2. **KV layout: shuffled fp8, no scales.**
   * K is `[page][kvh][128/16][128 rows][16]` and V is `[page][kvh][128/16 row groups][128 dims][16]`
     (`asm/attn_test.py`).
   * The serve pools are row-major `[page][16 tok][kvh][128]` with per-(token, head) f32 scales (amax/440).
     The scale planes go away.
   * KV must be quantized to e4m3 at unit scale, or with one per-layer scale per K and per V.
   * To add per-layer scales, fold k_scale into the kernarg `c` (one multiply on the host). v_scale needs a new
     kernarg multiplied into the 1/l of the epilogue and the merge.
3. **KV flush kernel for our layout (fuse it with a nearby kernel).**
   * It writes the step's new K/V rows (after QK RMSNorm + RoPE) into the shuffled pages.
     * A K row is 8 chunks of 16 B, 2 KB apart.
     * A V row is one byte in each of 128 16-byte groups, so a token's V write is a byte scatter.
     * Better: write whole 16-token row groups. Up to 8 rows of a verify block often share a group, so
       read-modify-write or byte stores are needed at group edges.
   * Fusion candidates, in order of preference:
     * a. The epilogue of the QKV kernel (`k_cb_qkv_rope_paged_kv_fp8_ergo` already computes the normed, roped
       K/V and stores them paged). Swap its quant + row store for the unit-scale shuffled store, and emit fp8 Q
       (item 4) from the same kernel.
     * b. The attention prologue. The workgroup that claims a sequence's last granule writes the new rows
       before reading that page; no other split reads it. This saves a pass over the new rows, but it couples
       KV append to the attention launch.
     * c. A standalone flush kernel. It is the simplest and is needed anyway for prefill chunks and KV-tier
       page-in.
4. **Q input.**
   * Our kernels take fp8 e4m3 Q `[seq][QLEN][16][128]` with no scale; the softmax scale is `c` =
     log2(e)/sqrt(128).
   * The serve QKV kernel writes f32 `q_rot` and the serve attention quantizes Q itself.
   * Emit fp8 Q from the QKV kernel. Either clamp to the e4m3 range, or add a per-step Q scale folded into `c`.
5. **Ragged batches.**
   * QLEN is compile time (7: `verify_q7`, 1: `decode_q1`). The serve engine mixes verify lengths and runs
     prefill in separate steps.
   * Options:
     * dispatch per QLEN bucket;
     * pad short requests to 7 rows, ignoring the extra outputs (the causal mask makes padded rows see too
       much, so put the real rows last);
     * build more QLEN variants (`gen_attn_verify.py` does QLEN 1-8; `gen_attn_verify2.py` does 5-8).
   * Prefill attention is not covered by these kernels.
6. **Host plan per step.**
   * Inputs: `plan()` from `asm/attn_test.py`, giving MAP and NSPLIT from the step's seq_lens. Use 1024 resident
     workgroups for `verify_q7` and 1280 for `decode_q1`. This is a few us of CPU at 64 sequences; it can move
     to a tiny GPU kernel if the step is graph-captured.
   * Workspace:
     * OP and LSE sized by max_splits;
     * claim counters, int32 256 B apart, allocated once and zeroed. The merge re-zeroes them every step, so
       attention and merge must always run as a pair.
   * Pad the block table with G - 1 readable entries past each row (one spare row).
7. **Output.** bf16 O `[seq][QLEN][16][128]`, token-major, is the row layout the wo GEMM takes. Check the
   serve row order (request order vs. tile order) when wiring it.
8. **SWA layers.** These are the same kernels with kernarg `window` = 512 and `bt_swa`. Most sequences get
   NSPLIT = 1 (bf16 written directly, the merge skips them). Plan them separately from the global layers.
9. **Tests.** Engine A/B against the serve kernels on the AgentX replay; per-layer attention output diff on
   recorded steps.

### Both

* **Fusion with neighbours.** Candidates:
  * QKV GEMM epilogue → KV flush + fp8 Q;
  * attention merge → wo GEMM prologue (the last-WG merge in the attention kernel, "Remaining opportunity" 2,
    removes the separate launch).
* **Port order.** The MoE went first (done, "Serve MoE chain"). Attention goes behind a page-size switch: pool, radix
  and tier first, then the kernels. Measure with the AgentX c32 run (`scripts/agentx_run.sh`).

## Known gaps

* On hardware, only the `moe`, `boundary` and `ag` tests have been run in this tree (one GPU,
  2026-12-22). The other tests may still find launch or layout mistakes, in `hwtest/` or in the
  kernels.
* Missing kernels of a TEP4 layer: QKV GEMM with QK-norm/RoPE/KV write, SWA attention, wo GEMM
  with the reduce-scatter push, router/bucketing with MXFP8 quantization of x, shared expert,
  layer-0 dense FFN, LM head, drafter (DESIGN.md has the list).
* Single GPU only so far: the tests point every inbox and x-buffer at local memory. The
  four-GPU Lamport transport (P2P VRAM, `kfd_mgpu_alloc_vram_p2p`) is untested.
