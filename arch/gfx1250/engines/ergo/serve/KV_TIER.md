> **Status (12-21 merge of main into PR #85):** not built. This tier extended `serving/radix_tree.asm` with a
> `radix_tier_*` API; main merged a different host KV offload tier (#109, `serving/kv_host_tier.asm`,
> `kv_offload.asm`). Port `ergo_kv_tier.asm` to that API before enabling it.

# Host-DRAM KV tier for the Ergo engine (`PLASM_KV_HOST_TIER`)

Status 2026-12-18: CPU-complete and CPU-tested. **Not yet run on a GPU.** Not wired
into `ergo_serve.asm` / `ergo_batch.asm`: the diffs to apply are in section 4.
Default off. With the flag off, every serving object is byte-identical to HEAD, and
so is the Ergo engine binary (`ergo_kv_tier.o` assembles empty).

## 1. What it does

When the device KV pool is full, the radix tree normally drops the LRU leaf and its
KV is lost. With the tier on, the tree instead copies that node's KV page (all 64
layers: K, V and the scale pages) into a per-GPU host arena ("page-out") and keeps
the node in the tree as *host-resident*. When a later match reaches a host-resident
node, the tree allocates a fresh device page and queues a copy back ("page-in").
The engine runs the queued copies with `k_kv_page_copy_ergo`, before the forward
of the same step, on the same in-order queue.

AgentX fit: sessions come back after think time with a 50-95K-token prefix. Without
the tier, any part of that prefix evicted in the meantime is recomputed. With it,
that part comes back over PCIe instead: about 0.54 MB per 16-token page per GPU, at
the ~98 GB/s measured host-to-GPU read rate.

Measured on CPU, with the real scheduler and AgentX-like sessions: 12 sessions,
shared system prompt, growing contexts, short outputs, think time, a 2048-page
device pool. KV contents are checked on every step.

| run (6000 steps) | radix hit (prompt tokens) | prefill tokens computed | turns done |
|---|---|---|---|
| no tier (baseline) | 56.9% | 1,585,717 | 1,084 |
| tier build, 0 host slots | 56.4% | 1,574,688 | 1,058 |
| host tier (8192 slots) | **78.8%** | **876,098** (-45%) | **1,188** (+10%) |

## 2. Files

| file | what |
|---|---|
| `serving/serving_consts.inc` | flag-gated: node flags, `KvXfer`, `RadixHostTier`, field aliases |
| `serving/radix_tree.asm` | flag-gated tier logic (≈1000 lines; nothing changes with the flag off) |
| `serving/test_kv_host_tier.c` | CPU tests (unit + soak + scheduler-driven AgentX) |
| `serving/Makefile` | `make -C serving test-tier`: builds into `tier_build/` and `tier_build_ergo/` |
| `ergo/serve/kernels/k_kv_page_copy_ergo.asm` | copy kernel, both directions |
| `ergo/serve/ergo_kv_tier.asm` | engine side: arenas, kernel load, `ergo_kv_tier_flush` |
| `ergo/serve/tests/kernel_tests.py` | new GPU test `--only kvcopy` (round trip + bandwidth) |
| `arch/gfx1250/tools/krun/krun.c` | new directive `bufgtt` (pinned host buffer); additive only |

Build: `make -C arch/gfx1250/engines/ergo/serve EXTRA_DEFS=-DPLASM_KV_HOST_TIER`. This
reaches the serving core, the engine files and the kernels. It links only after
diff 4.1 (`global cb_kv_base, cb_kv_scale_base`). I verified that the link succeeds
once those two symbols are exported.

Knobs (all `-D`):
- `KV_HOST_ARENA_GIB`: host arena per GPU, default 112.
- `KV_HOST_MAX_XFER`: pages per list per flush, default 16384.
- `RT_SWA_DROP_FAR`: off by default; see 3.6.

## 3. Design

### 3.1 Node states (tier build; `RadixNode` stays 64 B)
- **device**: as today. `pid_full`/`pid_swa` are valid; the node sits in the device
  LRU when `ref_cnt == 0`, `dev_child_cnt == 0` and it is not `PINNED_SYS`.
- **host** (`RADIX_NODE_HOST`): `pid_full = pid_swa = RADIX_NULL`. `host_slot` (in
  `_pad`) indexes the arena. `RADIX_NODE_HOST_SWA` means the host copy includes the
  SWA-layer page. The node is in the host LRU when `child_cnt == 0`.
- Invariant: a host node's children are host nodes. Page-in walks root to leaf, and
  insert adopts the caller's page for an existing host node.
- `dev_child_cnt` (in `lru_swa_prev`) replaces `child_cnt` for device-LRU
  membership, so a parent becomes a device leaf once its children have moved to host.
- Transient flags:
  - `XFER_PEND`: page-in queued. The node is never device-evicted until the flush.
  - `OUT_PEND`: page-out queued. Dropping or adopting the node cancels the entry.

### 3.2 Page-out (inside `radix_evict_lru`, when the tier is attached)
For each LRU-tail device leaf:
1. If its device page is still held by an active request (pool refcount > 1),
   evicting frees nothing. It is moved to MRU instead (bounded by `lru_count`).
2. Take a host slot. When the arena is full, really drop host-LRU tail nodes first.
3. Queue `KvXfer{pid_full, pid_swa, slot, node}`, release the device pages, mark the
   node HOST.

Fallbacks: if there is no slot or `out_list` is full, the leaf is dropped as before
(only if it has no host children); a queued page-in into the tail node stops
eviction.

### 3.3 Page-in (inside `radix_match_prefix`)
For each matched host node:
1. Allocate a full page, plus an SWA page if `HOST_SWA`.
2. If a pool is empty, `rt_make_room` pins the already-matched path, protects the
   node from host-LRU drop, evicts one node (a page-out) and retries.
3. Queue `KvXfer{dev_full, dev_swa, slot, node}` on `in_list`. The node becomes a
   device node with `XFER_PEND`.

The host slot is freed only at `radix_tier_xfer_done`, so no page-out in the same
flush can overwrite it. If no page can be obtained, the match stops there and the
rest of the prompt is computed normally.

### 3.4 Ordering contract (what the engine must do)
After everything that can match or evict in a step (`sched_build_batch`), and before
that step's forward:
1. enqueue the page-outs (dir 0),
2. then the page-ins (dir 1),
3. then the forward, all on the same in-order AQL queue with the barrier bit,
4. then call `radix_tier_xfer_done`.

`ergo_kv_tier_flush` does steps 1, 2 and 4. Why this order is safe:
- A device page released by a page-out may be reallocated in the same step, as a
  page-in destination or a request tail. The page-out reads it before anything
  writes it.
- Within one dispatch all pairs run concurrently, so no two live entries of a list
  may share a destination. The tree guarantees this, and the CPU tests assert it on
  every flush:
  - page-in destinations are fresh pages, and its slots are unique and deferred-freed;
  - a page-out slot reused within a flush (host drop or adopt freed it) gets its
    earlier entry cancelled through `OUT_PEND` (561 such cancellations happened in
    the scheduler test).

### 3.5 Insert adoption and node reclaim
- `radix_insert` meeting an existing host node (a request recomputed a prefix that
  was host-resident) takes the caller's freshly computed page and frees the slot.
- When the node pool is exhausted, `radix_insert` really drops host-LRU nodes.

### 3.6 SWA layers and a pre-existing serving-core issue
Ergo has 48 SWA layers (window 512 = 32 pages) and 16 full-attention layers. The
pool is uniform: full-attention layers address it through `bt_full` page ids and
SWA layers through `bt_swa` page ids. The copy kernel picks the page per layer from
`full_layer_mask` (`0x8888888888888888`) and skips a layer whose page is
`RADIX_NULL`.

**Pre-existing issue (Muse and Ergo, independent of the tier):**
- `sched_step_complete` runs `kv_hybrid_evict_swa_window` before committing, so
  nodes committed late in a long request carry `pid_swa = RADIX_NULL`.
- A later match that ends earlier (LRU evicted the tail, or the prompt is shorter)
  then has `RADIX_NULL` SWA pages inside its window.
- In the scheduler test with Ergo's window (512) this happened on 601
  request-steps without the tier. In the `qkv` kernel a `RADIX_NULL` page means
  "skip"; I have not checked what the attention kernel reads there.

With the tier attached, `rt_swa_guard` truncates every match (and probe) to the
longest prefix whose last ceil(window/16) pages all have SWA KV. Muse's behaviour is
unchanged, as required. Recommendation: enable the guard in the baseline too.

`RT_SWA_DROP_FAR` (off by default) drops the SWA copy at page-out for nodes more
than W pages from a leaf or branch point. A/B in the Ergo config: it saves ~22% of
page-out bytes but costs 10 points of hit rate (68.5% vs 78.8%), so keep-all is the
default.

### 3.7 Host arena and kernel
- Arena: per GPU, `kfd_mgpu_alloc_vram(g, 4 GiB, 0xA0000002)` repeated, which is
  VA-contiguous (checked; init fails with -14 otherwise).
- Slot size: 64 layers × 8448 B = 540,672 B, laid out per layer as
  `[K 4096 | V 4096 | Ks 128 | Vs 128]`.
- 112 GiB/GPU gives 222,425 slots (≈3.56M tokens), on top of the 262,144-page
  (4.19M-token) device pool.
- **Scale page stride is 128 B**, not the 256 B that `CB_KV_FP8_SC_PAGE_B` and the
  brief describe. The writer (`k_cb_qkv_rope_paged_kv_fp8_ergo`: `(page*n_kv + h)*64`)
  and the reader (`k_cb_gqa_mixed_splitkv_fp8_ergo`: "scale page stride =
  kv_heads_pg * 16 * 4") both use 128 B. The plane is allocated at 256 B/page, so
  half of each scale plane is never used. The kernel copies `page*128`.
- `k_kv_page_copy_ergo`: one wave32 per (pair, layer).
  - 16 × b128 loads (K and V pages, 512 contiguous bytes per instruction) plus one
    b64 load (lanes 0-15 K scale, 16-31 V scale), all in flight before the stores.
  - Grid = n_pairs × 64 workgroups of 32 threads. Kernarg layout is in the file
    header.
  - Verifies clean with `amdgpu.py`; `s_wait_alu depctr_va_vdst(0)` precedes the
    first VMEM; 16 KB of `s_nop` pad.
- Pair lists and kernargs live in coherent GTT, double-buffered per flush. This is
  safe because every step ends in `kfd_mgpu_sync_all` (comment at ergo_batch.asm
  ~2033). Dispatches use `kfd_mgpu_enqueue_sys` (system acquire/release), and the
  flush kicks the queues so copies start while the host prepares the forward.

## 4. Integration diffs (apply when `ergo_serve.asm` / `ergo_batch.asm` are free)

All are flag-gated. Line numbers are from 560af6c.

**4.1 `ergo_batch.asm`**, after `cb_kv_scale_base:` (~334):
```nasm
%ifdef PLASM_KV_HOST_TIER
global cb_kv_base, cb_kv_scale_base     ; ergo_kv_tier.asm builds copy kernargs from them
%endif
```

**4.2 `ergo_serve.asm` constants** (lines 80-81). Replace the two TP4 radix sizes:
```nasm
%ifdef PLASM_KV_HOST_TIER
%define SV_CB_RADIX_MAX_NODES   1048576         ; device 262K + host 222K (112 GiB) nodes + headroom
%define SV_CB_RADIX_HASH_CAP    2097152
%else
%define SV_CB_RADIX_MAX_NODES   524288          ; 524K nodes (8.39M token capacity)
%define SV_CB_RADIX_HASH_CAP    1048576         ; 1M open-addressed hash slots
%endif
```
(arena 168 MiB, mmapped by `sv_ensure_arenas` from these constants)

**4.3 externs** (after `extern radix_match_prefix`, ~199):
```nasm
%ifdef PLASM_KV_HOST_TIER
extern radix_probe_prefix
extern ergo_kv_tier_init
extern ergo_kv_tier_flush
extern ergo_kv_tier_reset
%endif
```

**4.4 `sv_cb_admit_queued` admission probe** (~3038). The probe must not page in.
Host hits each need a fresh device page, so they count as unshared:
```nasm
%ifdef PLASM_KV_HOST_TIER
    lea     rcx, [rsp + 8]          ; out_host_pages ([rsp+8] is free in this frame)
    call    radix_probe_prefix      ; rdi/rsi/edx already set above
    sub     eax, [rsp + 8]          ; device-resident hits only
%else
    lea     r9,  [rsp + 0]
    call    radix_match_prefix
%endif
.calc_pages:
```

**4.5 `sv_cb_mirror_c1_prefix` probe** (~3864, same pattern; host pages count as
warm, and the CB admission match pages them in):
```nasm
%ifdef PLASM_KV_HOST_TIER
    lea     rcx, [rsp + 8]
    call    radix_probe_prefix
%else
    lea     r9,  [rsp + 0]
    call    radix_match_prefix
%endif
```

**4.6 flush, main CB loop** (`sv_cb_run_engine`, after `call sched_build_batch` /
`PROF_HOST prof_host_end, kps_sched`, ~4083):
```nasm
%ifdef PLASM_KV_HOST_TIER
    lea     rdi, [sv_cb_radix]
    call    ergo_kv_tier_flush      ; page-outs, page-ins, before this step's forward
%endif
    mov     eax, [sv_cb_batch + SchedBatch.M_total]
```

**4.7 flush, mirror loop** (after `call sched_build_batch` in `.mir_lp`, ~3887):
```nasm
%ifdef PLASM_KV_HOST_TIER
    lea     rdi, [sv_cb_radix]
    call    ergo_kv_tier_flush
%endif
    mov     r15d, [sv_cb_batch + SchedBatch.M_total]
```

**4.8 init** (`.init_pools`, right after `call ergo_cb_init` / `js .cb_init_err`,
~5012):
```nasm
%ifdef PLASM_KV_HOST_TIER
    lea     rdi, [sv_cb_radix]
    xor     esi, esi                ; 0 = KV_HOST_ARENA_GIB per GPU
    xor     edx, edx                ; 0 = KV_HOST_MAX_XFER
    mov     rcx, [g_kern_dir]
    call    ergo_kv_tier_init       ; loads k_kv_page_copy_ergo.bin, pins the arenas
    test    eax, eax
    js      .cb_init_err            ; fail loudly: a run without the tier is not the run we want
%endif
```

**4.9 `sv_reset_cache`** (`.rst_done:` before `ret`, ~4920). Its `radix_init`
detaches the tier:
```nasm
.rst_done:
%ifdef PLASM_KV_HOST_TIER
    lea     rdi, [sv_cb_radix]
    call    ergo_kv_tier_reset      ; no-op before ergo_kv_tier_init
%endif
    ret
```

Optional: print `ergo_kv_tier_stat_out_pages`, `ergo_kv_tier_stat_in_pages` and
`ergo_kv_tier_state` (`RadixHostTier` stats at +0x50..+0x70) with the run stats.

## 5. API

Radix (`serving/radix_tree.asm`, tier build):
- `i32 radix_tier_init(RadixHostTier*, u32 n_slots, u32 max_xfer, void *arena)`;
  arena = `n_slots*16 + max_xfer*32` bytes.
- `void radix_tier_attach(RadixTree*, RadixHostTier*)` (NULL detaches).
- `void radix_tier_xfer_done(RadixTree*)`.
- `u32 radix_probe_prefix(RadixTree*, const u32 *tok, u32 n_tok, u32 *out_host_pages)`:
  no side effects, SWA-guarded.
- Unchanged signatures: `radix_match_prefix` (pages in), `radix_insert` (adopts,
  reclaims), `radix_evict_lru` (pages out), pin/unpin.

Engine (`ergo_kv_tier.asm`):
- `i32 ergo_kv_tier_init(tree, arena_bytes|0, max_xfer|0, kern_dir|0)`
- `i32 ergo_kv_tier_flush(tree)` → pages queued
- `void ergo_kv_tier_reset(tree)`

## 6. Tests

`make -C serving test-tier` passes:
- `test_kv_host_tier` (twice: CPU-default window 2048, and Ergo config TP4 + window
  512) covers:
  - evict, host, match, page-in cycles with emulated KV contents;
  - shared prefix and branch;
  - host exhaustion: host-LRU drop, 0-slot tier, `out_list` full;
  - refcounts and pins: busy pages are never copied;
  - device pool short: partial page-in;
  - adoption, node-pool reclaim, detached tier;
  - a 20,000-request soak with full invariants every 97 requests;
  - the scheduler-driven AgentX run (table in section 1), with KV verified on every
    step and disjoint destinations asserted on every flush.
- `test_serving_phase1`, `test_scheduler_evict` and `test_scheduler_preempt` pass
  against the tier objects with the tier detached. The flag-off objects are
  byte-identical to HEAD (md5).
- Ergo: `make verify` passes all 33 kernels, including `k_kv_page_copy_ergo`. The
  flag-on engine links once 4.1 is applied (checked with objcopy).
- GPU, not run yet:
  `make -C arch/gfx1250/engines/ergo/tep4 build/krun` (picks up `bufgtt`), then
  `python3 arch/gfx1250/engines/ergo/serve/tests/kernel_tests.py --only kvcopy --time`.
  This runs a round trip of 12 pairs (with a no-SWA pair and a cancelled pair) and
  a bandwidth case of 1024 pages each way, with an arena in GTT
  (`--kvcopy-vram` puts it in VRAM). `--mock` / `--mock-corrupt` pass / fail as
  expected offline.

## 7. Open issues / risks

1. **GPU unvalidated.** Run the `kvcopy` test first, then an engine A/B on AgentX.
   Expected per GPU: ≈5.5 ms per 1,000 pages each way at ~98-105 GB/s
   (95K-token context = 5.9K pages ≈ 3.2 GB ≈ 33 ms if fully host-resident).
2. **Pinned GTT cap.** `mem_info_gtt_total` = 538.6 GB here, consistent with TTM's
   50%-of-RAM limit, which I believe is shared by all GPUs. Hence 112 GiB/GPU
   (448 GiB total). 160 GiB/GPU needs a larger `ttm.pages_limit`. Allocating and
   zero-pinning 448 GiB at startup may take tens of seconds. Single 4 GiB GTT
   allocations through `kfd_mgpu_alloc_vram` are untested at this scale.
3. **No copy/compute overlap.** The copies sit on the forward's queue, so a step
   with page-ins pays their time before its forward. Follow-ups: a second compute
   queue with a signal, or issuing page-ins at admission one step ahead.
4. Slots are fixed at 64 layers. Nodes without an SWA page use 135 KB of their
   540 KB slot; a compact layout (separate full and SWA slot pools) would be about
   4× capacity for those nodes. Their SWA layers' waves exit immediately (48 of 64
   waves; cheap, but not free).
5. The pre-existing SWA-window issue (3.6) affects baseline Muse/Ergo correctness on
   radix hits. The guard is active only in the tier build.
6. The c=1 path (`sv_sched` / `sv_radix`) is not tiered. CB (`sv_cb_radix`) is.
7. `ergo_kv_tier_flush` must not run while `kfd_mgpu` IB recording is active.
8. Limits:
   - a step needing more than `KV_HOST_MAX_XFER` page-outs drops the excess
     (as today);
   - more page-ins than that truncate the match (the rest is recomputed).
