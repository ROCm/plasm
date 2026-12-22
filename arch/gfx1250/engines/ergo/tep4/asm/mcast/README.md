# Cluster and multicast BF16 prefill GEMMs (gfx1250)

`C[M, N] (fp32) = X[M, K] (bf16) @ W[N, K]^T (bf16)`, for the large-M (prefill) GEMMs of Ergo.
Written by the agent agy on top of `../gen_gemm_pf.py`, using the cluster and TDM multicast support
in `arch/gfx1250/runtime` (`kfd_mgpu_set_cluster`, krun `cluster cx cy`).

| File | What it is |
| ---- | ---------- |
| `gen_gemm_mc4w.py` | 4 waves a workgroup (1024 VGPRs a wave), 256x256x128 tiles |
| `gen_gemm_mc.py` | 8 waves a workgroup (512 VGPRs), any `MT_M x MT_N x 128`, 2-3 TDM stages |
| `gemm_mc8w_*_{qkv,shup,sm}.asm` | three 8-wave kernels as delivered (the generator settings that made them were not recorded) |
| `build_mc.sh [OUT]` | regenerates the other three kernels, then assembles all six into `../../build/mcast` |
| `bench_mc.py` | checks against numpy (`--check M N K`, float64 reference) and times (`--time M N K`) through krun |

## Kernels and timings

One MI455X, 2026-12-22, `bench_mc.py --time` (wall time over back-to-back dispatches, 20
iterations), against `../gen_gemm_pf.py` with 448-row tiles and no clusters:

| M x N x K | Ergo use | Kernel | Block | Cluster | Baseline (us) | This kernel (us) | TFLOP/s | Speedup |
| --------- | -------- | ------ | ----: | ------- | ------------: | ---------------: | ------: | ------: |
| 8192 x 8192 x 8192 | (square) | `gemm_mc4w_256x256x128_c2x2_ht` | 128 | 2 x 2 | 590.2 | 437.3 | 2514 | 1.35x |
| 4096 x 8192 x 8192 | layer-0 dense | `gemm_mc4w_256x256x128_c2x2_ht` | 128 | 2 x 2 | 352.3 | 220.8 | 2490 | 1.60x |
| 8192 x 8192 x 7168 | (K = 7168) | `gemm_mc4w_256x256x128_c2x2_ntht` | 128 | 2 x 2 | 624.2 | 393.0 | 2448 | 1.59x |
| 1024 x 8192 x 8192 | small-M prefill | `gemm_mc8w_128x256x128_s3_c4x4_sm` | 256 | 4 x 4 | 102.6 | 57.4 | 2394 | 1.79x |
| 4096 x 2048 x 8192 | shared expert up | `gemm_mc8w_256x128x128_s3_c2x2_shup` | 256 | 2 x 2 | 109.1 | 57.0 | 2413 | 1.91x |
| 4096 x 2560 x 8192 | QKV | `gemm_mc8w_256x160x128_c2x2_qkv` | 256 | 2 x 2 | 117.0 | 74.1 | 2319 | 1.58x |
| 4096 x 8192 x 2048 | o_proj / shared down | `gemm_mc8w_256x256x128_c1x1_oproj` | 256 | 1 x 1 | 103.6 | 70.1 | 1960 | 1.48x |

Every kernel also passes `--check 1000 N 1024` (an M that is not a multiple of the tile) and its
production shape, with relative L2 error 1.4e-7 to 4.1e-7. Peak BF16 is 3000 TFLOP/s.

Run, from `tep4/` (`make krun` first; `PLASM_GPU_BASE` picks the GPU):

```sh
asm/mcast/build_mc.sh
python3 asm/mcast/bench_mc.py --krun build/krun --bin build/mcast/gemm_mc4w_256x256x128_c2x2_ht.bin \
  --block 128 --cluster 2 2 --check 1000 2048 1024 --time 4096 8192 8192
python3 asm/mcast/bench_mc.py --krun build/krun --bin build/mcast/gemm_mc8w_256x160x128_c2x2_qkv.bin \
  --mt-m 256 --mt-n 160 --cluster 2 2 --time 4096 2560 8192
```

Launch: `grid (N / MT_N) x ceil(M / MT_M)`, with y rounded up to a multiple of the cluster's y.
Kernargs (40 B): `+0 C`, `+8 X`, `+16 W`, `+24 M`, `+28 N`, `+32 K` (u32). N must be a multiple of
`MT_N`, and `N / MT_N` a multiple of the cluster's x.

## What made them faster (agy's measurements)

* **4 waves of 1024 VGPRs beat 8 of 512 on 256x256 tiles.** That cuts LDS reads by a third
  (128 instead of 192 `ds_load_b128` a K step), so TDM writes into LDS contend less with the
  reads. 2x2 multicast is then worth +18-19% (8192^3: 520.6 -> 440.7 us).
* **Cache hints by operand:** keep the smaller, more reused operand in L2 (`TDM_FLAG_TH_HT`) and
  stream the larger one (`TDM_FLAG_TH_NT`). That is worth 100-200 TFLOP/s on the skinny shapes.
* **Fewer `s_set_vgpr_msb` switches:** each extra switch a K step cost 3.7-5 us on 8192^3, so
  DS loads are batched ahead of the WMMAs.
* **`matrix_a_reuse`** on WMMAs after the first in a row: about +12 TFLOP/s.

Tried, no gain: non-temporal C stores, persistent workgroups, manual cluster and XCD swizzles.

agy also measured power: on 500 back-to-back 8192^3 runs the card reaches its 2437 W limit and
the clock drops to 2235 MHz (440 -> 506 us). Short timings like the ones above are taken before
that throttling.

o_proj (K = 2048) spends 11.2 of its 70 us writing a 128 MB fp32 C. A bf16 C, as the engine
would use, should bring it to about 63 us.

## Encoding note

As delivered, the `matrix_a_reuse` WMMAs carried mods `4`: the reuse bit (bit 13) with op_sel_hi =
0. LLVM encodes WMMA with op_sel_hi = 3 and cannot disassemble the other form, so
`toolchain/verify/amdgpu.py` rejected the images. The generators and the three committed kernels
now use mods `28` (reuse plus op_sel_hi = 3), which matches `llvm-mc`'s encoding of
`matrix_a_reuse`. The timings and checks above are from the fixed images.

## Not done

These kernels are standalone: the Ergo engine does not call them yet. Ergo's prefill output is
bf16, and these kernels write fp32 C.
