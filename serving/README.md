# Top-Level `serving/` — Model- & GPU-Architecture-Agnostic Serving Core

Zero-libc x86-64 NASM serving primitives and an optional C11 OpenAI HTTP/1.1 + SSE server library shared across all Plasm targets (`gfx1201`, `gfx1151`, `gfx950`, `gfx1250`, and future backends).

## Components

| File | Role | Dependencies |
| :--- | :--- | :--- |
| `http_epoll.asm` | Raw Linux x86-64 syscall TCP + `epoll` layer (`plasm_sys_*`, `plasm_http_listen_tcp`, `plasm_http_write_all`) | Zero libc (`nm -u` empty) |
| `paged_kv.asm` | Hybrid Full-Attention + Sliding-Window Attention (`page_size = 16`) reference-counted paged KV allocator (`kv_pool_*`, `kv_hybrid_evict_swa_window`, `kv_hybrid_evict_swa_window_ex`) | Zero libc (`nm -u` empty) |
| `radix_tree.asm` | Arena-allocated 64B-node RadixAttention prefix cache with chained FNV-1a64 + SplitMix64 hashing, backward-shift deletion, and intrusive LRU eviction (`radix_*`) | Zero libc (`paged_kv.o` only) |
| `scheduler.asm` | Iteration-level continuous batching scheduler with chunked prefill, mixed decode/speculative verify batches, preemption, and `AttnTileDesc` emission (`sched_*`) | Zero libc (`paged_kv.o`, `radix_tree.o` only) |
| `serving_consts.inc` | Shared NASM constants & ABI structs (`KvPool`, `RadixNode`, `RadixHashSlot`, `RadixTree`); geometry defaults (`KV_PAGE_SIZE`, `KV_SWA_WINDOW_DEFAULT`) overridable via `-D` | — |
| `scheduler_consts.inc` | Shared NASM scheduler ABI structs (`AttnTileDesc`, `SchedConfig`, `SchedReq`, `SchedBatch`, `Scheduler`) | `serving_consts.inc` |
| `plasm_serve.h` / `plasm_serve.c` | OpenAI-compatible HTTP/1.1 + SSE server library (`/health`, `/v1/completions`, `/v1/chat/completions`, JSON FSM constrained decoding) wired to `http_epoll.o`, `paged_kv.o`, `radix_tree.o`, `scheduler.o` | C11 libc + pluggable `PlasmServeBackend` |
| `test_serving_phase1.c` | CPU-only unit & 100k-op soak test suite for `paged_kv.o` and `radix_tree.o` | C11 libc |

## Backend Hook Interface

Model and GPU-architecture backends plug into `serving/` at either layer:

1. **Zero-Libc Static Assembly Engine (recommended for `/dev/kfd` static ELFs):**
   - Assemble with `-I<path-to-repo>/serving` and `%include "serving_consts.inc"` / `%include "scheduler_consts.inc"`.
   - Link `serving/{http_epoll,paged_kv,radix_tree,scheduler}.o` directly with `ld -static -nostdlib`.
   - The backend owns model-specific KV geometry, VRAM allocation, kernel dispatch (`kfd.asm` / `kfd_mgpu.asm`), tokenizer, and per-step execution loop; `serving/` provides TCP/epoll I/O, paged KV pools, prefix caching, and ragged batch planning.
   - Reference integration: `arch/gfx1250/engines/muse_spark/serving/`.

2. **C Library Server (`plasm_serve.h`):**
   - Populate `PlasmServerConfig.backend` (`PlasmServeBackend`) with runtime callbacks:
     - `alloc_vram(ctx, gpu, size, flags)`
     - `enqueue(ctx, gpu, desc_va, kernarg_va, grid_x, block_x, lds_bytes)`
     - `kick_all(ctx)`
     - `sync_all(ctx)`
   - Leave `gpu_enabled = 0` or `backend` callbacks `NULL` for CPU-only loopback testing.

## Build & Verify (CPU-Only)

```bash
make -C serving -j8 all
make -C serving verify-zero-libc
./serving/test_serving_phase1
```
