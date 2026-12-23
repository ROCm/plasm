# Hand-written TEP4 elementwise kernels

Generators, written by the agent agy, for six kernels in `../../kernels/` that replace their Gluon
imports and keep the same kernargs: `ergo_ag_consume`, `ergo_ag_consume_mx`, `ergo_boundary_attn`,
`ergo_boundary_moe`, `ergo_moe_combine_m32` and `ergo_moe_combine_m32_ns`. The commands, timings
and caveats are in [../../README.md](../../README.md#hand-written-kernels).

`bench_ew.py` checks one kernel against numpy and then times it, for example from `tep4/`:

```sh
python3 asm/elementwise/bench_ew.py --krun build/krun --check --kind cmb \
  --bin build/ergo_moe_combine_m32.bin --block 256 --lds 32 --ms 448 1024 4096
```

`--kind` is one of `ag`, `ag_mx`, `bnd_attn`, `bnd_moe`, `cmb` or `cmb_ns`; give `--block` and
`--lds` from the kernel's `.inc` (`--ch 2048` for the all-gather kernels). The repository tests
are `make hwtest HWTEST_ARGS="--only moe,boundary,ag"`.
