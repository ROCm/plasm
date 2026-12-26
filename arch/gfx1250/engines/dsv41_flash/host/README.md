# dsv41_flash host stack

This directory is the TP4 inference host stack for DeepSeek-V4.1-Flash on gfx1250, plus three of the
kernels it launches.

| Directory | Contents |
|---|---|
| `plan/` | Step planner and kernarg builders: launches, buffers and the workspace arena. Freestanding C, no libc. |
| `engine/` | Step executor: blob loading and descriptor checks, per-GPU queues, the kernarg arena, KV memory, and the index tile cache |
| `offload/` | KV offload backend: segment copy kernel, transfer queue, restore admission |
| `serve/` | Serving core (plasm scheduler, text batches, confidence schedule), HTTP front end, `dsv41_server` |
| `loader/` | Checkpoint loader; Engram LUT generator |
| `gemm_src/`, `gemm_build/`, `gemm_test/` | Small-M MXFP8 GEMM with fused epilogues (own source + generated asm) |
| `opus_src/`, `opus_build/`, `attn_test/` | Sparse MLA attention, H=16 per rank. The source is AITER-derived; see `opus_src/LICENSE.aiter`. The asm is generated. |
| `big_build/` | `_big` variants (more than 96 rows) of the embed, draft, head and exchange kernels in `../kernels` |
| `smoke/` | Layer-0 attention smoke fixture and test |

The committed `.asm` files are the source of the served blobs. Each `*_src/build.sh` regenerates them from
the C++. `gemm_src/check_wmma_scale_vgpr.py` enforces one ISA rule: on gfx1250, a scaled WMMA whose
scale comes from an SGPR returns wrong results without faulting.

## Build and test

The root `make verify-dsv41-host` target runs this CPU suite in isolation.
See the [tool and tokenizer requirements](../../../../../docs/VERIFICATION.md#extended-build-matrix).
When building locally with ROCm 7.2, set `H32_MC` to the path to
LLVM 23.1.8 or newer llvm-mc for the H32 prefetch expression. The
ordinary offload build assembles the checked-in segment copy.
With ROCm installed, `make -C offload regen` generates a trial in a
new directory under `offload/build/`. It verifies the generated assembly
against the compiled blob, then compares the blob with a fresh assembly
of the tracked file. A mismatch fails the target and leaves both versions
for inspection. ROCm 7.2 produces different bytes. No compiler version
that reproduces the tracked kernel is established. See the
[offload check](../../../../../docs/VERIFICATION.md#offload-regeneration).

```
make blobs NASM=<nasm>          # every blob the server loads (this tree + ../, ../e24a, ../e24b, ../hc)
make lut MODEL=<checkpoint dir>  # Engram LUT (loader/engram_lut.u32)
make test NASM=<nasm>           # CPU suites: planner, builders, executor, offload, serving core, GEMM epilogues, _big
make -C serve server-dry-test   # dry server on the real checkpoint headers (fake device)
make server NASM=<nasm>         # serve/dsv41_server
```

The server's blob search path is `BLOB_DIRS` in `Makefile`.

Opt-in environment variables:
- `DSV41_SEAM_TG1=1` and `DSV41_SEAM_TG2=1`: small-M seam builds, from `../hc`.
- `DSV41_MOE_GU_SH_K4=1`: the 4-wave shared-expert GU kernel.
- `DSV41_INDEX_STAGE=1` and `DSV41_TILE_CACHE=1`: staged index publish and the per-slot index tile cache.

## Kernel timings (gfx1250, one GPU, `gemm_test/test_gemm_gpu --bench 200`)

| GEMM | Time | Bandwidth |
|---|---|---|
| wq_b, M=12 | 2.62 us | 4009 GB/s |
| wo_b, M=12 | 2.72 us | 3864 GB/s |
| shared DN, M=12 | 2.26 us | |
| shared GU, M=6 | 3.49 us | |
| qkv_a, M=6 | 3.57 us | 2572 GB/s |
| wo_a g2, M=6 | 3.16 us | 2659 GB/s |
| qkv_a, M=1024 (11 row slabs) | 33.99 us | |
