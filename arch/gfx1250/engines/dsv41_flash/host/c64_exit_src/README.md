# c64 MoE GU Row Early-Exit and Router without Raw Scores

**Status:** on one gfx1250 GPU, every kernel here gives the same output bytes as the
kernel it replaces (random weights, 3 to 12 row counts per family). The whole server
has not run on a GPU with these switches yet.

This directory holds the kernel sources and CPU tests for two opt-in c64 kernel
sets (both off by default):

## 1. MoE Gate/Up Epilogue Row Early-Exit (`DSV41_MOE_GU_EXIT_ALL=1`)

Extends the `EXIT_ROWS=1` epilogue row early-exit (previously wired only for
`k_dsv41_moe_gu_w4a8_v6c_w15_s10_s1nb3_nt_exit1` behind `DSV41_MOE_GU_EXIT=1`)
to the remaining five live MoE gate/up kernels. Each variant adds seven
`s_cmp_lt_u32` + `s_cbranch_scc0` pairs (+56 B, +14 instructions) to skip
trailing epilogue row pairs once `s59` (valid rows) has been written, keeping
the same ABI, grid, block size, and LDS:

| Committed listing (`../c64_build/`) | Source | Slot |
|---|---|---|
| `k_dsv41_moe_gu_w4a8_sh2_v5_n32_s2nb3_exit1.asm` | `gu_sh2_v5_exit.asm` (`GR_S=2 GR_NB=3 GR_WTH=0x10 GR_STH=0 EXIT_ROWS=1`) | `DSV41_MOE_GU_SH2=1` (M 17..48) |
| `k_dsv41_moe_gu_w4a8_sh2_w15_s10_s2nb2_nt_exit1.asm` | `gu_sh2_w15_exit.asm` (`GR_S=2 GR_NB=2 GR_WTH=0x10 GR_STH=0 EXIT_ROWS=1`) | `DSV41_MOE_GU_SH2=1` (M 49..96) |
| `k_dsv41_moe_gu_w4a8_v6c_w15_s10_s2nb2_nt_exit1.asm` | `gu_w15_exit.asm` (`GR_S=2 GR_NB=2 GR_WTH=0x10 EXIT_ROWS=1`) | `DSV41_MOE_GU_V6C_REAL=1` + `DSV41_MOE_GU_BIG=1` |
| `k_dsv41_moe_gu_w4a8_v6c_w15_s10_s2nb3_ntrt_exit1.asm` | `gu_w15_exit.asm` (`GR_S=2 GR_NB=3 GR_WTH=0x40 EXIT_ROWS=1`) | `DSV41_MOE_GU_V6C_REAL=1` + `DSV41_MOE_GU_BIG=1` |
| `k_dsv41_moe_gu_w4a8_r32_exit1.asm` | `gu_r32_exit.asm` (`EXIT_ROWS=1`) | `DSV41_MOE_GU_R32=1` (M 512..1024) |

`DSV41_MOE_GU_EXIT_ALL=1` requires at least one of `DSV41_MOE_GU_SH2=1`,
`DSV41_MOE_GU_V6C_REAL=1` with `DSV41_MOE_GU_BIG=1`, or `DSV41_MOE_GU_R32=1`.
The `s1nb3` slot remains controlled by `DSV41_MOE_GU_EXIT=1`.

## 2. Router `r6_16x48` without Raw Scores (`DSV41_ROUTER_V6_NOSCORE=1`)

`k_dsv41_router_v6_r6_16x48_noscore.asm` is `router_r6.cpp` built with
`-DOMIT_SCORES`: same 96 B kernarg ABI, 308,240 B LDS, and `M 97..384` range as
`k_dsv41_router_v6_r6_16x48.asm`. It suppresses the global raw score buffer
stores on the `97 <= M <= 384, E == 384, k == 6` fast path while keeping `ids`,
`wt`, `tasks`, and `nt` identical.

Requires `DSV41_ROUTER_V6_R2=1`.

## CPU Tests

```bash
python3 test_gu_exit_all.py          # assembly match, disasm diff, hazard check, Wave32 CPU emulation
python3 test_gu_exit_all.py --full   # all 131 Wave32 CPU emulation cases
python3 test_router_exit.py          # assembly + hazard check, 37 CPU comparison cases
```
