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

The ordinary GEMM and OPUS builds use the committed `.asm` files.
Their `*_src/build.sh` scripts generate assembly from C++.
`gemm_src/check_wmma_scale_vgpr.py` checks the scale operand. On gfx1250, a scaled WMMA whose
scale comes from an SGPR returns wrong results without faulting.

## Build and test

The root `make verify-dsv41-host` target runs this CPU suite in isolation.
See the [tool and tokenizer requirements](../../../../../docs/VERIFICATION.md#extended-build-matrix).
With ROCm 7.2, set `LLVM_NEXT` to the LLVM 23.1.8 or 24 bin directory
for the root target. When invoking this directory's Makefile directly,
set `H32_MC=$LLVM_NEXT/llvm-mc` and `MQA_LLVM_BIN=$LLVM_NEXT`. These
select the assembler for both prefetch expressions and the decoder for
the MQA scorer. Keep the top-k compiler and assembler together in `LLVM_BIN`.

The ordinary offload build assembles the checked-in segment copy.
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

The device server refuses nonzero `--par-enqueue`. Parallel enqueue is
available only with fake KFD. Rebuild clients for the
[64-bit restore handles](../../../../../serving/README.md#migration-for-restore-handles).
Restoring a KV page does not restore a service after a queue fault.
The [verification scope](../../../../../docs/VERIFICATION.md#scope-and-follow-up-prs)
defers production live promotion and recovery beyond golden images (D1),
end-to-end managed Qwen4 inference (D2), Gates 2–4 and protected evaluation
and signing (D3), and checkpoint capture, restoration, service resumption
and physical gfx1201 and gfx1250 bare-metal GPU qualification (D4) to
follow-up PRs.

Opt-in environment variables:
- `DSV41_SEAM_TG1=1` and `DSV41_SEAM_TG2=1`: small-M seam builds, from `../hc`.
- `DSV41_MOE_GU_SH_K4=1`: the 4-wave shared-expert GU kernel.
- `DSV41_INDEX_STAGE=1` and `DSV41_TILE_CACHE=1`: staged index publish and the per-slot index tile cache.

### Lamport overlap (TP4, off by default)

With `DSV41_SEAM_PUSH=1`, set `DSV41_LAMPORT_OVERLAP=11` to overlap a WO_B
or AR_PUSH with the immediately following HC_SEAM or HC_POST that reads its
inbox. Only the consumer drops the queue barrier. Both AGENT fences remain.
The first dispatch keeps its SYSTEM acquire. The kernels, slot protocol,
timeouts and error flag are unchanged.

The decimal mask selects WO_B (1) and AR_PUSH (2). Add 8 to admit TG8
consumers. For example, 11 enables WO_B and AR_PUSH for TG1, TG2 and TG8.
Shared DN always retains its queue barrier.
Unset the variable or use 0 for the normal schedule. A nonzero mask needs the
updated runtime, complete kernel loading and four physical GPUs. Leave it
unset for CPU simulations.

Matching stops at range boundaries and excludes changed grids, mismatched
slots, unexpected buffer sharing, M > 96, seed-head and mid-prefill plans.
Profiling, KTIME and broad overlap also disable matching. A short prompt
using an ordinary plan can still qualify. Check the Lamport error flag and
outputs when evaluating a new workload.

## Historical kernel timings (gfx1250, one GPU, `gemm_test/test_gemm_gpu --bench 200`)

| GEMM | Time | Bandwidth |
|---|---|---|
| wq_b, M=12 | 2.62 us | 4009 GB/s |
| wo_b, M=12 | 2.72 us | 3864 GB/s |
| shared DN, M=12 | 2.26 us | |
| shared GU, M=6 | 3.49 us | |
| qkv_a, M=6 | 3.57 us | 2572 GB/s |
| wo_a g2, M=6 | 3.16 us | 2659 GB/s |
| qkv_a, M=1024 (11 row slabs) | 33.99 us | |
