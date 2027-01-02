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
| `step1/` | One-launch decode step of a lone request: kernels (asm source), host code, checks |
| `gemm_src/`, `gemm_build/`, `gemm_test/` | Small-M MXFP8 GEMM with fused epilogues (own source + generated asm) |
| `opus_src/`, `opus_build/`, `attn_test/` | Sparse MLA attention, H=16 per rank. The source is AITER-derived; see `opus_src/LICENSE.aiter`. The asm is generated. The `_kv4` kernels read FP4 KV in the compressed layers (`DSV41_KV4`). |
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
make server-step1 NASM=<nasm>   # serve/dsv41_server_step1 and step1/build/step1.sha256
make -C step1 dry-test          # dry server with the one-launch step on a stand-in GPU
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
- `DSV41_GEMM_TDM=8` selects WO_B with fused BF16 push for 17..64 rows.
  Use the same prerequisites as WQ_B below. The switch keeps the consumer barrier.
  For 65..96 rows existing choices apply, including K4 when enabled for WO_B above its threshold.
  The expanded WO_B scales add 14,090,240 bytes per rank for 43 layers.
  Set the mask to 10 to enable both WO_B and WQ_B. Both default to off. Bits 1 (WQKV_A) and 4 (WO_A) have no kernel
  here and fail startup, as does a mask without `PL_FUSE_EPI` in `--flags`.
  Rebuild WO_B offline with `sh gemm_src/build_tdm_wo_b.sh OUT` and compare with
  `gemm_build/k_dsv41_gemm_tdm_wo_b.bin` after `make blobs`.
- `DSV41_GEMM_TDM=2` selects the WQ_B cluster kernel with fused QRoPE for 17..96 rows.
  Enable `DSV41_GEMM_PLANE=1`, `DSV41_GEMM_M16_INREG=1` and `DSV41_GEMM_BIG2D=1` with fused epilogues.
  The switch defaults to off. Smaller and larger steps retain their existing dispatch.
  It adds 14,090,240 bytes of expanded weight scales per rank for 43 layers.
  `make blobs` assembles the checked-in image. To regenerate from source, run
  `sh gemm_src/build_tdm_wq_b.sh OUT` and compare with `gemm_build/k_dsv41_gemm_tdm_wq_b.bin`.
  Update the image size and FNV-1a in `engine/dsv41_engine.c` on a reviewed rebuild.
- `DSV41_CODE_COPIES=n` accepts 1 through 40. The default is 1. Try 4 to test instruction fetch
  on repeated layers. Each GPU holds n identical images of every loaded plan kernel, including
  optional variants. Each image includes its descriptor, page padding and a zeroed 4 KiB guard.
  Both enqueue paths use the plan layer modulo n. Target prologue and epilogue use layer 40.
  Draft layers use 40 through 42 and their final launches use 43. Readback and offload stay single-copy.
  With multiple copies the startup log reports executable bytes per GPU including padding and guards.
  Compare whole steps across batch sizes, including host enqueue time, before changing the default.
- `DSV41_SEAM_TG1=1` and `DSV41_SEAM_TG2=1`: small-M seam builds, from `../hc`.
- `DSV41_SEAM_TG1_V2=1`: the tg1 clusters run the second-flow build. Needs `DSV41_SEAM_TG1=1`, `DSV41_SEAM_PUSH=1` and
  `DSV41_SEAM_CLUSTER=1`. Default off. With it, `DSV41_SEAM_TG1_MAX` accepts 16..96 instead of 16..64.
  Startup checks the size and FNV-1a checksum of the reviewed V2 image. Update both in dsv41_engine.c on rebuild.
  When V2 replaces an 8- or 16-token reduction, rounding can change coefficients, normalized BF16 values,
  and packed activations. Token choices may change.
- `DSV41_GEMM_MID_MIN=n`: first row count (exclusive, 32..95) of the M32X64 / K4 GEMMs, default 64. WQKV_A keeps its own
  limit, `DSV41_GEMM_MID_MIN_WQKV_A`, default 64; the larger of the two counts.
- `DSV41_GEMM_TDM5=<mask>` (`1` WO_A, `2` WQKV_A, `3` both; default off; requires `DSV41_GEMM_PLANE=1`, and `PL_FUSE_EPI` for WO_A):
  runs `k_dsv41_gemm_mxfp8_m32x32_tdm5.bin` (5-stage TDM, 32x32, 4 waves, LDS 168960, ks=1) for `17 <= M <= 96` using
  native compact weight scales. It takes priority over K4 at those row counts. The normal dispatch applies outside that range.
  Set `DSV41_GEMM_TDM=10` and `DSV41_GEMM_TDM5=3` to select all four weights. Only WQ_B and WO_B need expanded scales.
  Rebuild with `sh gemm_src/build_tdm5.sh OUT`. Startup checks the image size and FNV-1a checksum.
- `DSV41_MOE_GU_SH_K4=1`: the 4-wave shared-expert GU kernel.
- `DSV41_MOE_GU_MID=1`: the 8-wave GU kernel for 17 to 96 rows. It needs `DSV41_MOE_GU_TILE=1` and `DSV41_MOE_GU_SH_K4=1`.
- `DSV41_MOE_DN_DEEP=1|2`: the deep shared-expert DN for steps of up to `DSV41_MOE_DN_DEEP_MAX` rows (default 16).
- `DSV41_MONO_MOE=1`: the MoE of each target layer (BF16 router, routed and shared experts, push) in one launch of
  `k_dsv41_moe_mono_m16_e384.bin`, for M = 1, 2, 3, 4, 5, 6, 7, 12 and 16, the row counts the kernel was checked at. All other M and the
  draft layers keep the separate launches, so `DSV41_MOE_GU_BN96`, `DSV41_MOE_GU_MID` and `DSV41_MOE_DN_DEEP` still apply there.
  It is independent of `DSV41_WQB_IN` (attention). It needs `PL_FUSE_MOE` and `PL_FUSE_SHARED` in `--flags`, `DSV41_MOE_GU_TILE=1`,
  `DSV41_MOE_DN_TILE=1`, `DSV41_ROUTER_FAST=1` and `DSV41_SEAM_PUSH=1`, and `DSV41_PAIR_OVERLAP` off. Any value but 0 or 1 stops the
  server. Its workgroups wait for each other for at most 100 ms; on a timeout or bad input the step's error word is set and the
  server stops at that step. Startup checks the image size and FNV-1a checksum.
- `DSV41_INDEX_STAGE=1` and `DSV41_TILE_CACHE=1`: staged index publish and the per-slot index tile cache.
- `DSV41_SELECT_PACK=1` uses the packed 256-thread index selector for all selection rounds.
  Unset, empty or `0` keeps the standard selector. Other values fail startup.
  The packed build uses the same task list, order, 8,232-byte LDS and 16-byte arguments.
  Build both with `make blobs`. A missing or mismatched packed image fails engine initialization
  when enabled. Update its byte count and FNV-1a in `engine/dsv41_engine.c` after a reviewed rebuild.
  The separate 512-thread wide build is unchanged.

- `DSV41_GEMM_C8=<mask>` (1 WO_A, 2 WQKV_A, 3 both; needs `DSV41_GEMM_PLANE=1`): at 2 <= M <= 16 these GEMMs split K over an
  8-workgroup hardware cluster (`k_dsv41_gemm_mxfp8_c8.bin`), with 1 MiB of partial sums in the arena.
- `DSV41_WQB_IN=1` (needs `DSV41_GEMM_K8` bits 4 and 8): at M <= 16 `k_dsv41_wqb_in.bin` does the query and KV prep and WQ_B in one
  launch behind WQKV_A (either the 16x16 GEMM or, with `DSV41_GEMM_C8` mask value 2, the cluster GEMM).
  WQB_IN requires PL_FUSE_EPI. Keep DSV41_PAIR_OVERLAP off when using GEMM_C8.

### Steps with many requests (TP4, off by default)

`serve/c64_env.sh` holds the switch set for 64 requests with up to 170 decode runs a step. Source it before
`dsv41_server_p2`, the build for wide steps. The kernels are assembly in `c64_build/` and `kernels/`; `make blobs` builds them, and the
server refuses to start when one of them is missing or changed.

- GEMMs, attention, index, router, MoE and seams have their own kernels for 65 to 256, 257 to 512 and up to 1024 rows. The router stays in BF16.
- `--early-end 1024 --early-end-mixed` lets the last part of a prompt end inside a step of decode rows. Off unless set.
- `--evict-batch N` frees N prompt cache pages at once when the pool is empty. 0 (default) frees only the pages needed.
- `DSV41_PIPE_LAYERS=1` starts the GPUs with the first layers while the host prepares the rest, in four parts. The workers prepare arguments;
  one thread writes the packets of all four queues. `DSV41_KICK_PREFIX=1` starts them once after the first `DSV41_EARLY_KICK` launches.
- Tests: `make -C serve steps-test radix-test early-end-test server-dry-test-c64`.

### One-launch decode step (TP4, off by default)

`dsv41_server_step1` with `DSV41_STEP1=1` decodes a lone request in one launch per rank for the whole target step
(embedding, 40 layers, head, sampling), one for the draft and one small copy kernel between them. The three launches
of a rank are queued together. Without the variable, or with 0, the server works as before. `dsv41_server` does not
contain this code.

- Needs `DSV41_KV4=1`, four GPUs and `DSV41_STEP1_SET=step1/build/step1.sha256`, the list of the nine code objects. The
  server checks their SHA-256 before it loads anything.
- Launch of target and draft: 256 groups of 512 threads in clusters of 16, 315,920 B of LDS per group, 76 B of
  arguments, no scratch. The step always has six rows (one token and five drafts). The ranks exchange data inside the launch
  through receive buffers in peer memory (`kfd_mgpu_alloc_vram_p2p_fine`).
- The engine keeps prefill, every step with two or more requests, and positions above `DSV41_STEP1_MAX_POS`. A request
  changes sides at any step. KV and index pools are shared, only the window rings and the compressor state are copied.
- The kernels read their own weight layout: the server loads a second copy of the weights. The target reads the attention and
  index weights of the 40 layers in tiles of 16 rows by 16 bytes; the loader reads them back and compares them with the checkpoint.
- The kernels mark their blocks in LDS and local memory with 24-bit step tags. The server clears the tagged memory every 4096 steps, long
  before a tag repeats. A host program without this reset must not run them.
- An error, a lost packet or a time-out ends the server. Nothing is tried again. A changed guard page ends it within the
  first `DSV41_STEP1_GUARD_STEPS` steps (64 if unset); later changes are reported at shutdown with exit code 1.
- `--step1-rot` sets which cluster of groups does which share of the work, by rank: four digits with commas (`0,0,0,0`), `vote` or `probe`.
  `--step1-fast-host 1` uploads only the changed part of the page table and of the step's constants.
- `DSV41_STEP1_EARLY_TOKENS=1` sends the tokens as soon as the target has written the same result on all four ranks, and not after the
  draft. `DSV41_STEP1_GPU_HANDOFF_IN=1` lets a small kernel (`k_dsv41_step1_hi_copy.s`, 175 groups of 64 threads, no LDS) copy the window
  rows and compressor state when a request comes to the step; it needs `DSV41_STEP1_HI_SHA`. `DSV41_STEP1_WIDEN_ACTIVE=1` with
  `--max-running 1` keeps a running request in the one-launch step while others wait. All three are off by default.
  The other variables are listed in `step1/step1_main.h`.
- `DSV41_STEP1_OVERLAP_PREP=1` prepares the inputs of the next step in a second bank while the draft runs. With four
  ranks it needs `DSV41_STEP1_EARLY_TOKENS=1`. Without `DSV41_STEP1_OVERLAP_PREP=1` the four-rank server allocates no second bank.

`k_dsv41_step1_target.s` and `k_dsv41_step1_draft.s` hold all four ranks (`.if RANK`). `make -C step1 check` tests the objects: no
scratch, no relocations, a `v_nop` behind every tensor instruction, and the normalized hashes of the loaded bytes in `step1/loaded.sha256`.
Normalized: the section table fields and `e_flags` of the ELF header count as zero, because they change with the assembler version.
`e_flags` may be 0x149 or 0x449. Both are gfx1250 without a demand on XNACK or SRAMECC. The server does not read the field.
After a reviewed change of a kernel, write new hashes with `check_step1.py --write`.

### One-launch decode step (TP8, two trays)

`dsv41_server_tp8` runs the one-launch decode step across eight GPUs in two four-GPU trays (`STEP1_TP=8`; see `step1/step1_tp8.h`
and `step1/step1_tp8_set.h`). `k_dsv41_step1_tp8_target.s` and `k_dsv41_step1_tp8_draft.s` hold all eight ranks (`.if RANK` 0..7)
and are assembled and checked with `make -C step1 tp8` against the normalized hashes in `step1/loaded_tp8.sha256`.

- Same launch shape per rank as TP4: 256 groups of 512 threads in clusters of 16, 315,920 B of dynamic LDS, 76 B of arguments,
  zero scratch, and a `v_nop` after every tensor instruction.
- Routed MoE up/gate dynamically splits K in two when a group owns one routed expert group and runs the full-K path when it owns
  two or more; workgroups with zero groups skip cleanly.
- Each wait of the key selection has its own counter. If two keys have the same score at the limit, layer 20 keeps the lower one.
- Index key preload: in the index layers, each group issues its page-table lookups, FP4 key loads and key-scale loads before
  it waits for the index query. Layers 2, 8, 14 and 20 start the first chunk's async loads into LDS and the next chunk's page-table
  loads early. Layers 24-36 load all their keys and scales into VGPRs early. The key scores are unchanged. Measured at conc=1 with
  8 ranks on two trays: about -13 us a step on the bench runner and about -5 us a step (~0.3 %) when serving AgentX traces.
- CPU tests: `make -C step1 test` and `step1/dry_test_tp8.sh` (two loopback processes with shared-memory receive buffers).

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
