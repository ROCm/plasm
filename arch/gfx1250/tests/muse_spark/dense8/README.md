# Small-batch BF16 projections on gfx1250

Build from the repository root with
`make -B -C arch/gfx1250/engines/muse_spark ARCH=gfx1250-strict SPX_TP4=1 CB_D3=1`.
Force a rebuild whenever the flags change. The enabled build loads four
additional images from the serving kernel directory, even at mask zero.

Set `PLASM_D3` to a decimal mask from 0 through 15. The default is 0.
Duplicate keys or noncanonical values cause exit status 64. Only matching
TP4 projections with 1 through 8 rows use the new path.

| Bit value | Projection | N | K | Splits | Output |
| ---: | --- | ---: | ---: | ---: | --- |
| 1 | Pre-expert and router | 1280 | 8192 | 16 | Reduced FP32 |
| 2 | QKVG | 4608 | 8192 | 8 | Reduced FP32 |
| 4 | Attention output | 8192 | 2048 | 4 | FP32 split planes |
| 8 | Post-expert (`k_cb_d3_post_kg8`) | 2048 | 4096 | 8 (8 K-groups, 1 wave/WG) | FP32 split planes |

For pre-expert, QKVG, and attention output, one workgroup computes 16 columns
with one wave per split. For post-expert (`D3_KG=8`), each of the 8 splits
runs in its own single-wave workgroup (1,024 workgroups total, 6,912 B LDS),
writing the exact same 8 FP32 split planes to C for downstream reduction.
Each wave keeps three padded weight panels in LDS and three corresponding
activation strips in registers. The first two projections sum the split
results in LDS in increasing split order. The other two retain the existing
downstream reduction. The argument layout and output buffers match the
original launches.

Run `python3 -m pytest arch/gfx1250/tests/muse_spark/dense8` for the CPU
tests. These compare launch metadata and dense arguments for all masks,
including the larger batch fallback, and inspect descriptors and waits.

Before merge compare every FP32 output word with the original kernels at
each row count, including the split planes. Check guard regions, repeat
with different seeds and confirm end-to-end token parity. Benchmark each
mask against zero on the same workload with matching build settings.
