# Serve MoE on the tep4 A8W4 expert GEMMs

State 2026-12-19: CPU work only. Nothing here has run on a GPU yet. The engine changes are in
`moe_tep4.patch`, which is not applied (`git apply arch/gfx1250/engines/ergo/serve/moe_tep4.patch` from the
repo root). The new kernels and tests are already in the tree.

## Why

On 12-19 at M = 448 (64 requests x 7 verify rows, 45 experts hit, 0.80 GB of weights a GEMM), the serve A4W4
kernels took 138 us (up) and 94 us (down), 35% and 52% of the 16.5 TB/s floor. On the same weights the tep4
Gluon kernels `ergo_moe_{up,dn}_m32_n128_k512_b2` reach 85-87% (74.6 / 76.4 us for 64 live experts =
1.14 GB). They are also A8W4: activations and the up output are MXFP8 rather than MXFP4. On the
`kernel_tests` synthetic chain, with the same MXFP4 weights, the error against float64 (no activation
quantization) drops from rel-L2 0.19 (A4W4) to 0.040 (A8W4).

## Data flow (engine with `-DERGO_MOE_TEP4`, the patch default `MOE_TEP4=1`)

| Step | Kernel | In -> out |
| --- | --- | --- |
| B1, B2 | unchanged: router GEMM + `k_ergo_router` | `topk_ids` (local id or -1), `topk_weights` (unchanged, not bf16-rounded) |
| B3t | `kernels/k_cb_quant_mxfp8_bf16_ergo` (new, hand asm) | `x_bf16` [M, 8192] -> `moe_pre_q4` as e4m3 [M, 8192] + `moe_pre_sc` e8m0 [M, 256] |
| B4t | `k_cb_moe_bucket_fast` (BM 16, **pack_valid 0**) or `kernels/k_cb_moe_bucket_m32_ergo` (BM 32, new) | `tile_local_e` (plain local id), `tile_tok_ids`, `tok_tile_slot`, `meta[0]` |
| B5t | tep4 `ergo_moe_up_m{BM}_n128_k512_b2` (image unchanged) | TDM row gather of `moe_pre_q4`, preshuffled MXFP4 up, relu^2 -> MXFP8 `tile_mid_q4` [max_tiles*BM, 4096] + `tile_mid_sc` [.., 128] |
| B6t | tep4 `ergo_moe_dn_m{BM}_n128_k512_b2` (unchanged) | -> BF16 tile rows in `tile_dn_f32` [max_tiles*BM, 8192] |
| B7t | `kernels/k_cb_ergo_moe_norm_scatter_y16_ergo` (new) | per-route RMSNorm * `expert_output_norm[e]` * w, summed -> BF16 `cb_p2p_a[g]`, then the same AR |

The shared expert, the all-reduce and the FFN tail do not change. Router outputs, expert-norm math, routing
weights and the norm/scatter semantics stay the same. Three precision changes, each an improvement or neutral:

- activations go to MXFP8 instead of MXFP4;
- the intermediate goes to MXFP8 instead of MXFP4;
- the down output is rounded to BF16 before the expert RMSNorm (the F32 path did not round). HF computes
  experts in BF16 anyway.

The MXFP8 input is quantized from `x_bf16`, the same tensor the router GEMM reads. The rule is the vLLM Ergo
one that tep4 uses: one e8m0 scale per 32 columns, scale = ceil_pow2(amax / 448) with code >= 1, e4m3
round-to-nearest-even.

## Gaps and how they are closed

| Gap | Serve before | tep4 expects | Resolution |
| --- | --- | --- | --- |
| Weight layout | loader copies `up_proj` [64, 4096, 4096 B] and `down_proj` [64, 8192, 2048 B] row-major (rows = output dim, low nibble = even k) | W [E, N/16, K/2/16, 16, 16] (16x16 byte-tile preshuffle) | host relayout while copying: `ergo_moe_shuffle.inc` `ergo_shuffle_w16`, called from the loader's 4-thread copy pool (`copy_job`, kind 1) |
| Scale layout | `*_scale` [64, N, K/32] e8m0 row-major | WS [E, N/32, K/32/4, 32, 4] (GFX1250 n32k4 swizzle) | `ergo_shuffle_ws` (kind 2) |
| Activations | `k_quant_mxfp4` of `x_norm` (F32) | MXFP8 [rows, 8192] + e8m0 [rows, 256] | `k_cb_quant_mxfp8_bf16_ergo`: the instruction sequence of tep4 `ergo_ag_consume_mx` (`v_max3_num_f32` on \|x\|, `v_mul_f32` by 0x3b124925, `v_cvt_scalef32_pk8_fp8_f32`), so the codes match tep4 exactly. tep4 has no standalone quant kernel: its quant sits inside the all-gather consume |
| Routing format | `k_cb_moe_bucket_fast` already writes the muse tile format that `moe_gemm.py` takes, 16-row tiles | TileE = plain local id, TileTok -1 pad, Meta[0], BM 16 or 32 | BM 16: pass `pack_valid = 0` (with 1, the e \| rows << 8 packing would index the wrong expert). BM 32: `k_cb_moe_bucket_m32_ergo` is the Muse TP4 bucket with the tile height as a parameter; with `-DBM_LOG2=4` its code is byte-identical to the Muse kernel. The tep4 topk/bucket kernels are not used, so the router and weights stay the serve ones |
| Intermediate | MXFP4 [rows, 2048 B] + scales | e4m3 [max_tiles*BM, 4096] + e8m0 [.., 128] | `tile_mid_q4` grows from 72 to 136 MiB; `tile_mid_sc` (6 MiB) already fits |
| Down output | F32 [rows, 8192] | BF16 tile rows | written into `tile_dn_f32` (bf16 needs half of its 1056 MiB); norm/scatter gets a BF16-input variant with a tile_shift kernarg |
| Workspace | `moe_pre_q4` 16 MiB | MXFP8 x: 32 MiB at M = 4096 | grows to 32 MiB. The slab uses 2,732 of 3,584 MiB |
| Launch geometry | persistent grids (2560 / 1024 WGs) | grid = max_tiles * N/128 WGs x 128 threads; tiles >= Meta[0] exit | max_tiles = min((8M + 64 (BM-1)) / BM, 64 ceil(M/BM), 8M), a proven bound (<= 64 hit experts, <= M rows per expert, >= 1 row per tile). LDS, kernarg size and offsets come from `tep4/kernels/*.inc` via `%include`, so they cannot drift. Assembly fails if the m16 and m32 layouts differ |

Tile height: BM = 32 from `ERGO_T4_M32_MIN_M` (default 256) rows, else 16. At M = 448 an expert averages 14
local rows: 16-row tiles split about 27% of experts in two, and each half re-reads the expert's weights, while
32-row tiles read each once (tep4 also picked m32 at c64). At M <= 224 (<= 7 rows on average) 16-row tiles
lose nothing (tep4 c32 measured m16 at 95%). Tune it with `--t4-bm both` (below) and
`EXTRA_DEFS=-DERGO_T4_M32_MIN_M=...`.

Configs: only the `_b2` images are used. The `_b3` configs race (intermittent wrong down tiles) and
`m32_n256_k256_b3` hung, per tep4 notes. All four images pass `xcnt_check.py` (0 hazards) and match
`tep4/kernels/SHA256SUMS`. The serve Makefile assembles them from `tep4/kernels/*.asm` with tep4's flags,
byte-identical to `tep4/build`.

## Files

- `kernels/k_cb_quant_mxfp8_bf16_ergo.asm`: new. Block 256, one WG a row, thread t owns scale block t,
  80 VGPRs, 16 KB pad.
- `kernels/k_cb_moe_bucket_m32_ergo.asm`: new, Muse TP4 bucket with a BM parameter.
- `kernels/k_cb_ergo_moe_norm_scatter_y16_ergo.asm`: new. A copy of the 12-19 working-tree
  `engine_kernels/k_cb_ergo_moe_norm_scatter_bf16.asm` (agy's tuned version) with BF16 tile rows
  (8x B64 loads, expanded in registers) and `tile = slot >> kernarg[0x38]`.
- `ergo_moe_shuffle.inc`: new, the host relayout (x86-64, System V; used only under `ERGO_MOE_TEP4`).
- `moe_tep4.patch` changes three files:
  - `ergo_batch.asm`: kernel ids 32-38, the `%include`d tep4 interfaces, workspace sizes, per-step
    BM/max_tiles (`[rsp+64]`, `[rsp+68]`), B3t-B7t under `%ifdef ERGO_MOE_TEP4` with the old B3-B7 in
    `%else`;
  - `Makefile`: `MOE_TEP4 ?= 1`, the tep4 image rule, `$(DEFS)` on `safetensors_ergo.o`;
  - `../safetensors_ergo.asm`: `copy_job` / `load_ep4_layer_field_kind`; only the four expert
    weight/scale tensors are relayouted. `ergo_kfd` builds without the define and is unchanged.
- `tests/kernel_tests.py`: new tests `t4shuffle` (CPU) and `moe_tep4` (GPU), plus `--t4-bm`.

The new kernels are built by the current Makefile already (it assembles every `kernels/*.asm`), and the
engine without the patch does not load them. `MOE_TEP4=0` builds the old A4W4 path. It still loads the 7 new
images, all built by the patched Makefile.

## Verified on CPU (12-19)

- The 3 new kernels pass `amdgpu.py --arch gfx1250-strict --skip-desc 256`. `s_wait_alu depctr_va_vdst(0)`
  sits before every VMEM that reads a VALU-written VGPR. Each image ends with a 16 KB `s_nop` pad.
- `k_cb_moe_bucket_m32_ergo -DBM_LOG2=4` assembles byte-identical (code) to the Muse TP4
  `k_cb_moe_bucket_fast`. BM 32 changes 7 instructions.
- The y16 norm/scatter disassembly differs from the F32 kernel only in the intended lines: shift by s18,
  `<< 14` row addressing, B64 loads, and 32 bf16-to-f32 VALU ops.
- `t4shuffle`: the asm relayout equals the tep4 numpy `shuffle_w` / `shuffle_ws` byte for byte on real
  shapes, at about 22 GB/s on host memory (the WC BAR write stays the bound, as for `memcpy_fast`).
- With the patch in a scratch copy of `engines/ergo`, the build succeeds for both `MOE_TEP4=1` and
  `MOE_TEP4=0`; `make verify` passes (42 images); `check-kernels` lists 40 present; ELF static.
  The `ergo_kfd` loader object still builds without the define.
- `kernel_tests.py --dry-run --mock` on `moe_tep4` (M 1/8/64/448, BM 16/32) exercises every comparison;
  `--mock-corrupt` makes them fail. The generated krun specs were reviewed: grids, LDS and kernarg offsets
  match the `.inc` files.
- `git apply --check` passes against the 12-19 working tree.

## GPU tests (for the user)

```
cd arch/gfx1250/engines/ergo/serve
make build/k_cb_quant_mxfp8_bf16_ergo.bin build/k_cb_moe_bucket_m32_ergo.bin build/k_cb_ergo_moe_norm_scatter_y16_ergo.bin
# 1. kernels alone (tep4 images from ../tep4/build if build/ lacks them); small first, then production
PLASM_GPU_BASE=0 python3 tests/kernel_tests.py --build build --krun ../tep4/build/krun --only t4shuffle,moe_tep4 --rows 1,8 --moe-experts 8
PLASM_GPU_BASE=0 python3 tests/kernel_tests.py --build build --krun ../tep4/build/krun --only moe_tep4 --time
PLASM_GPU_BASE=0 python3 tests/kernel_tests.py --build build --krun ../tep4/build/krun --only moe_tep4 --rows 224,256,320,448 --t4-bm both --time   # BM crossover
PLASM_GPU_BASE=0 python3 tests/kernel_tests.py --build build --krun ../tep4/build/krun --only moe,moe_tep4 --rows 448 --time   # old vs new, same routing seed
# 2. engine (after git apply ... moe_tep4.patch; make; make verify)
B=build/ergo_serve_kfd M=/mnt/data/models/Ergo
$B $M 65 4 --load-only        # loader relayout timing (compare with the pre-patch load time)
$B $M 65 4 --layers 2 --dump /tmp/h2.f32 --selftest 1 2 1120 5339 544 8630 593
python3 tools/ergo_ref_layers.py --layers 2 --tokens 2 1120 5339 544 8630 593 --cmp /tmp/h2.f32   # first MoE layer
$B $M 65 4 --selftest 8 2 1120 5339 544 8630 593   # expect TOK 0 9997, TOK 1 251334
```

## Expected time per MoE layer (B3-B7, one GPU, excluding router, shared expert and AR)

- M = 448 (BM 32), uniform routing, all 64 local experts hit, 1.14 GB a GEMM (floor 69 us):
  - up about 75 us and down about 77 us (tep4 `perf_moe`);
  - quant about 3 us, bucket about 5 us, norm/scatter about 8-10 us;
  - total about 165-170 us. The same routing on the A4W4 kernels would be about 330 us (their per-GB rate).
  - With the skewed routing of the 12-19 measurement (45 experts, 0.80 GB): up and down about 53-55 us
    each, versus 138 + 94 us.
- M = 64 (BM 16, decode): about 55 experts hit, about 0.99 GB a GEMM (floor 60 us).
  - up and down about 63-66 us each;
  - total about 140 us.

## Risks / open items

- **Dead workgroups.** The grid covers the worst case, and tiles past `meta[0]` exit after two scalar loads.
  At M = 448 / BM 32: max_tiles 174 against about 70 live tiles, so 60% of the WGs exit at once. Expected cost
  is a few us a GEMM; measure it with `--time` against tep4 `perf_moe`, which uses a tight max_tiles. If it
  matters: a persistent tile loop in the GEMM (Gluon change), or the bucket kernel writing the grid into an
  indirect-dispatch-style kernarg.
- **Untested on hardware**: the shuffled real checkpoint through the asm loader. The relayout is verified on
  CPU against the numpy reference that the hwtest GPU runs passed with. The first MoE-layer `--cmp` against
  `ergo_ref_layers.py` is the end-to-end check: expect a smaller error than A4W4.
- `v_cvt_scalef32_pk8_fp8_f32` rounding and the WAVE_MODE prologue are copied from the Triton output, and
  the quant test expects exact codes. If it reports 1-step flips, inspect them before loosening the check.
- Prefill (M = 4096, BM 32): 4 tiles an expert. Each tile streams the expert's weights; adjacent pids share
  through L2/MALL. A BM 64/128 compile (`build_moe.py`) would cut that for prefill.
- Load time: the relayout runs in the existing 4 copy threads at memcpy-like speed (CPU-measured). Confirm
  with `--load-only` before and after.
- Fusion left on the table: quantize inside `k_cb_ergo_blend_norm_rows` (saves a launch and about 3 us), and
  fold the norm/scatter into the AR push (as tep4's combine does).
