# RFC-002: `plasm-serve` — Native Zero-Libc Multi-Tenant Serving Architecture for Plasm (`pl.asm`)

- **Status:** Draft / Proposed
- **Target Runtime:** Zero-`libc` / Zero-ROCm / Zero-RCCL Static ELF64 (`x86-64` Linux + `gfx1250` Wave32 AMDGPU Assembly over direct `/dev/kfd` AQL)
- **Primary Reference Model:** Meta Muse-Spark-Open-816B-A42B (62 layers: 46 SWA `window=2048` + 16 Full Attention NoPE, 256 routed MoE experts Top-8 MXFP4, TP8/EP8 & TP4/EP4) + RadixArk DFlash2 5-layer parallel block drafter (`B=8` / `B=16`)

---

## 1. Executive Summary & Architectural Philosophy

Modern LLM serving engines achieve high multi-tenant throughput (`c = 1..64+`) through five foundational mechanisms: **RadixAttention (prefix caching)**, **Paged KV caching**, **continuous batching with chunked prefill**, **CPU/GPU overlap scheduling**, and **FSM-guided structured output decoding**. However, conventional serving stacks pay a heavy host-side tax: Python interpreter overhead, framework dispatcher latency, runtime command-buffer translation, dynamic memory fragmentation, and inter-process serialization between HTTP workers, tokenizers, and GPU schedulers.

**Plasm (`pl.asm`)** already eliminates the entire GPU software stack: a single static ELF64 binary speaks raw `ioctl(/dev/kfd)` (`arch/gfx1250/runtime/kfd_mgpu.asm`), writes 64-byte HSA 1.1 AQL packets directly into 3-XCC user-mode queues (`KFD_QUEUE_TYPE_COMPUTE_AQL = 2`), synchronizes 8 GPUs via XGMI Lamport rings without RCCL, and launches 62 layers + LM head in 8 BAR2 doorbell writes (`--ib-replay`).

Building these serving mechanisms natively into Plasm yields a uniquely deterministic serving engine (`plasm-serve`) with minimal host scheduling overhead per iteration:

| Dimension | Conventional Python + Runtime Stack | Native `plasm-serve` (Zero-Libc Static ELF64) |
| :--- | :--- | :--- |
| **Memory Management** | `malloc`/Python GC + caching allocator | **100% pre-allocated arenas** at startup (VRAM pools, GTT rings, host Radix/FSM/HTTP slabs) |
| **GPU Submission** | Python → framework → runtime → HSA → KFD | Direct x86-64 stores to 64-byte AQL ring + 2-`sfence` BAR2 doorbell (`kfd_mgpu_kick_all`) |
| **Multi-GPU Collectives** | Collective communicator + stream syncs | In-kernel XGMI Lamport 1-hop rings + `AQL_HDR_BARRIER_AND_SYS` |
| **Scheduling Jitter** | Python asyncio + IPC + GC pauses | **Deterministic** (cache-resident NASM structs, lock-free SPSC rings, zero syscalls on GPU thread) |
| **Structured Output** | Separate CPU/GPU logit-masking kernel launch | **In-kernel 2-VALU bitmask** fused into `k_lmhead_reduce_softcap_argmax.asm` (0 extra launches) |

### System Architecture Overview

```mermaid
flowchart LR
    subgraph NetThread["Thread 0: Network & Tokenizer (epoll / io_uring)"]
        HTTP["HTTP/1.1 + SSE Server\n/v1/completions\n/v1/chat/completions\n/health, /metrics"]
        JSON["Zero-Alloc JSON\nStreaming Parser"]
        BPE["Native BPE Tokenizer\n& Detokenizer (.pbpe)"]
        FSM_C["FSM Grammar State\n(JSON Schema / Regex)"]
        HTTP --> JSON --> BPE
        JSON --> FSM_C
    end

    SPSC_IN(("Lock-Free SPSC\nReqSubmitRing"))
    SPSC_OUT(("Lock-Free SPSC\nTokEmitRing"))

    subgraph GpuThread["Thread 1: GPU Scheduler (Pinned Core, Zero Syscalls)"]
        RADIX["Arena RadixTree\n(Hybrid Full + SWA LRU)"]
        SCHED["Iteration-Level Scheduler\n(Chunked Prefill + Decode +\nBatched DFlash2 Verify)"]
        OVERLAP["Double-Buffered AQL Ring\n& VRAM Kernarg Slabs\n(Slot 0 / Slot 1)"]
        KFD["kfd_mgpu.asm\nDirect /dev/kfd AQL +\n64-bit BAR2 Doorbells"]
        RADIX <--> SCHED
        SCHED --> OVERLAP --> KFD
    end

    subgraph Silicon["8x gfx1250 GPUs (TP8/EP8 or TP4/EP4)"]
        KV["Paged KV Pools\n(16 Full + 46 SWA)"]
        GEMM["Ragged M_TILE=16\nBF16 & MXFP4 TDM GEMMs"]
        GQA["Paged 2-Term BF16\nWMMA FlashAttention"]
        LMH["Fused LM Head + FSM\nBitmask + Softcap Argmax"]
        KV <--> GQA
        GEMM --> GQA --> LMH
    end

    BPE --> SPSC_IN
    FSM_C --> SPSC_IN
    SPSC_IN --> SCHED
    KFD ==>|"AQL Packets"| Silicon
    LMH -.->|"Async GTT Argmax"| OVERLAP
    OVERLAP --> SPSC_OUT
    SPSC_OUT --> BPE
    BPE -->|"SSE Chunks"| HTTP
```

---

## 2. Paged KV Cache & RadixAttention (Prefix Caching)

Currently, `muse_main.asm` allocates a single contiguous KV buffer per layer per GPU sized to `MUSE_MAX_SEQ_LEN = 4096` (`MuseLayer.kv_cache_k` and `MuseLayer.kv_cache_v`, lines 1339–1484). To serve `c = 1..64+` concurrent requests with multi-turn / agentic prefix reuse (typically 80–87% prefix hit rates), we replace the contiguous per-layer allocation with a **two-pool hybrid paged KV cache** (`page_size = 16`) managed by a **zero-libc arena Radix Tree** in host RAM.

### 2.1 Exact Page Geometry & Hybrid SWA + Full-Attention Accounting

Muse Spark has `MS_N_LAYER = 62` layers with a 3:1 hybrid layout (`MS_FULL_ATTN_MASK = 0x2222222222222222`):
- **16 Full-Attention (NoPE) layers:** `il % 4 == 1` (`1, 5, 9, ..., 61`). KV must be retained for the entire sequence length.
- **46 Sliding-Window Attention (SWA + RoPE, `window = 2048`) layers:** all other layers. A token at position `t` only attends to `[max(0, t - 2047), t]`, requiring at most `2048 / 16 = 128` active pages per request regardless of total context length.

With `page_size = 16`, `MS_HEAD_DIM = 64`, and BF16 KV storage (`2` bytes/elem):

| Parallelism | `n_kv` / GPU | Bytes / Token / Plane | Bytes / Page (`16` toks) / Plane | `PAGE_SHIFT` | Full-Attn (16L, K+V) / Logical Page | SWA (46L, K+V) / Logical Page |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **TP8 (default)** | 2 | 256 B | **4,096 B (4 KiB exact)** | `12` | 128 KiB | 368 KiB |
| **TP4 (`MS_SPX_TP4`)** | 4 | 512 B | **8,192 B (8 KiB exact)** | `13` | 256 KiB | 736 KiB |

Splitting VRAM into two independent physical pools per GPU eliminates **74.2% (`46/62`)** of KV memory pressure for tokens outside the 2,048-token sliding window:
1. **`FullKvPool` (16 layers):** Per-layer contiguous plane `[N_FULL_PAGES, 16, n_kv, 64]` BF16. Because each plane is `< 4 GiB` even at `N_FULL_PAGES = 262,144` (4.19M cached tokens!), `phys_page << PAGE_SHIFT` fits cleanly in a 32-bit unsigned byte offset.
2. **`SwaKvPool` (46 layers):** Per-layer contiguous plane `[N_SWA_PAGES, 16, n_kv, 64]` BF16, sized for `max_active_reqs * 128` active window pages plus an LRU cache of hot SWA branch tails (e.g., system prompt endings).

**Hybrid Prefix Eviction Invariant:**
- Every cached 16-token block in the Radix Tree carries **two independent physical page IDs**: `pid_full` (for the 16 full-attention layers) and `pid_swa` (for the 46 SWA layers; `0xFFFFFFFF` = evicted).
- As a long sequence advances past `pos > 2048`, pages older than `pos - 2048` can immediately release `pid_swa` back to `SwaFreeStack` while keeping `pid_full` alive in `FullKvPool`.
- When a new request matches a cached prefix of length `L` tokens:
  - **Case 1 (Hot tail hit):** All trailing `min(L, 2048)` tokens have valid `pid_swa` AND all `L` tokens have valid `pid_full` → **100% zero-copy prefix hit** (0 prefill tokens recomputed).
  - **Case 2 (SWA-evicted mid-prefix divergence):** `pid_full` is valid for all `L` tokens, but `pid_swa` was evicted for tokens in `[L - min(L, 2048), L)` → the scheduler **reuses all Full-Attention KV** for `[0, L - W)` and only schedules a short SWA-refill chunk over the missing trailing window (`<= 2048` tokens), never recomputing the full 16K–128K prefix.

### 2.2 Arena-Allocated Zero-Libc Radix Tree (Host RAM)

All Radix Tree structures live in fixed-size `MAP_ANONYMOUS | MAP_PRIVATE` host arenas allocated once at startup. Every pointer is a compact `u32` pool index (`RADIX_NULL = 0xFFFFFFFF`), halving cache footprint and eliminating pointer-chasing stalls.

```nasm
; ============================================================================
; Zero-Libc Arena RadixAttention Structures (Host RAM, Cache-Line Aligned)
; ============================================================================
%define RADIX_NULL              0xFFFFFFFF
%define KV_PAGE_SIZE            16
%define RADIX_MAX_NODES         65536           ; 65K nodes * 64B = 4 MiB
%define RADIX_MAX_PAGES         262144          ; up to 4.19M cached tokens
%define RADIX_EDGE_BUCKETS      131072          ; open-addressed child hash table

; 64-byte RadixNode (1 node = 1 exact 16-token aligned page block!)
; Using fixed 16-token page-granularity nodes eliminates mid-node splitting
; complexity completely: every node maps 1:1 to a physical page pair.
struc RadixNode
    .block_hash:        resq 1      ; +0x00 64-bit chained hash: H(parent_hash, tok[0..15])
    .parent_idx:        resd 1      ; +0x08 parent RadixNode index (RADIX_NULL for root)
    .pid_full:          resd 1      ; +0x0C physical page ID in FullKvPool (or RADIX_NULL)
    .pid_swa:           resd 1      ; +0x10 physical page ID in SwaKvPool  (or RADIX_NULL)
    .ref_cnt:           resd 1      ; +0x14 active in-flight requests pinning this page
    .child_cnt:         resd 1      ; +0x18 number of child nodes (evictable iff ref_cnt==0 && child_cnt==0)
    .tok_arena_off:     resd 1      ; +0x1C index into g_radix_tok_arena (u32[16] exact tokens)
    .lru_full_prev:     resd 1      ; +0x20 intrusive doubly-linked LRU (FullKvPool eviction)
    .lru_full_next:     resd 1      ; +0x24
    .lru_swa_prev:      resd 1      ; +0x28 intrusive doubly-linked LRU (SwaKvPool eviction)
    .lru_swa_next:      resd 1      ; +0x2C
    .last_access_step:  resq 1      ; +0x30 monotonic scheduler step counter
    .flags:             resd 1      ; +0x38 bit0=VALID, bit1=PINNED_SYS_PROMPT, bit2=SWA_LIVE
    ._pad:              resd 1      ; +0x3C (exact 64B cache line)
endstruc

; 16-byte Open-Addressed Child Lookup Entry: (parent_idx, block_hash) -> node_idx
struc RadixHashSlot
    .block_hash:        resq 1      ; +0x00 0 = empty, 1 = tombstone
    .parent_idx:        resd 1      ; +0x08 disambiguates identical 16-tok blocks at different depths
    .node_idx:          resd 1      ; +0x0C index into g_radix_nodes[]
endstruc
```

**Why Page-Granularity (`16`-token) Chained-Hash Radix Nodes?**
- **O(1) Prefix Match per Page:** Given a prompt's token array `toks[0..L-1]`, we hash each 16-token aligned block (`64` bytes = 1 AVX-512 `zmm` load) chained with `parent_hash`, probe `g_radix_hash_tbl[]`, and verify exact 16-token equality via a single `vpcmpeqd` + `kortestw` (2 instructions!).
- **Zero Tree Splitting & Instant CoW Fork:** Because every `RadixNode` represents one immutable 16-token full page, there is never a mid-node edge split. Partial tail pages (`L % 16 != 0`) remain private to the active `ReqSlot` until they fill to 16 tokens, at which point they are committed into `g_radix_nodes[]` (deduplicating automatically if another request committed the identical block!).
- **O(1) Ref-Counting & LRU Eviction:**
  - When a request matches prefix nodes `n_0 .. n_{k-1}`, `ref_cnt` is incremented along the path; if `ref_cnt` transitions `0 → 1`, the leaf is unlinked from `lru_full` / `lru_swa` in 4 pointer stores.
  - When a request completes or rolls back, `ref_cnt` is decremented; any node reaching `ref_cnt == 0 && child_cnt == 0` is pushed onto the MRU head of `lru_full` (and `lru_swa` if `pid_swa != RADIX_NULL`).
  - Eviction pops from the LRU tail in O(1), decrements `parent.child_cnt`, and pushes `pid_full` / `pid_swa` onto lock-free `u32` free stacks (`g_full_free_stack`, `g_swa_free_stack`).

### 2.3 Per-GPU VRAM & Shared GTT Memory Map (`plasm-serve`)

All memory is allocated once via `kfd_mgpu_alloc_vram` / `kfd_mgpu_alloc_vram_p2p` / `kfd_mgpu_alloc_shared` during server startup:

| Region | Location | Backing Flag | Sizing Formula (TP8 Default) | Purpose |
| :--- | :--- | :--- | :--- | :--- |
| **Model Weights** | Per-GPU VRAM | `KFD_ALLOC_VRAM` | Model shard size (BF16 + MXFP4) | 62 layers + embed + LM head + DFlash2 5L |
| **`FullKvPool`** | Per-GPU VRAM | `KFD_ALLOC_VRAM` | `N_full * 16 * 8 KiB` (e.g., 65,536 pages = **8 GiB/GPU** → 1M toks) | 16 Full-Attention layers (K+V planes) |
| **`SwaKvPool`** | Per-GPU VRAM | `KFD_ALLOC_VRAM` | `N_swa * 46 * 8 KiB` (e.g., 16,384 pages = **5.75 GiB/GPU** → 128 reqs × 2K) | 46 SWA layers (K+V planes) |
| **DFlash2 KV Rings** | Per-GPU VRAM | `KFD_ALLOC_VRAM` | `MAX_REQS * 5 * 2 MiB` (`c=64` → **640 MiB/GPU**) | Per-request `k_ring`/`v_ring` (2048 toks × 5L) |
| **Ragged Activations** | Per-GPU VRAM | `KFD_ALLOC_VRAM_PUBLIC` | Sized for `M_MAX = 2048` tokens (~512 MiB/GPU) | `x_hidden`, `q_rot`, `sk_partials`, ragged MoE scratch |
| **Kernarg Slabs (2×)** | Per-GPU VRAM | `KFD_ALLOC_VRAM_PUBLIC` | `2 * 2 MiB` = **4 MiB/GPU** | Double-buffered VRAM kernargs (avoids GTT `s_load` penalty) |
| **Metadata Slabs (2×)** | Per-GPU VRAM | `KFD_ALLOC_VRAM_PUBLIC` | `2 * 4 MiB` = **8 MiB/GPU** | `block_table_full`, `block_table_swa`, `tok_pos`, `tok_req`, `vocab_mask` |
| **AQL Rings & Signals** | Coherent GTT | `KFD_ALLOC_GTT_COHERENT` | `512 KiB/GPU` ring + `2 * amd_signal_t` | Direct 3-XCC AQL submission + overlap sync |
| **Async Argmax Ring** | Coherent GTT | `KFD_ALLOC_GTT_COHERENT` | `2 * MAX_REQS * 16 * 8 B` (~16 KiB) | Lock-free GPU → CPU `out_val` / `out_idx` readback |

### 2.4 Exact Kernarg & Addressing Diffs for Paged KV

#### A. `k_reduce_qkvg_rope_kv_bf16_w8g.asm` → `k_reduce_qkvg_rope_kv_bf16_paged.asm`

The existing kernel (64B kernarg, 1 WG per token `b = tgid`, 12 Wave32s/WG, zero LDS, zero barriers) computes `seq_pos = base_pos + b` (line 89) and writes linearly to `kv_cache_{k,v}[((base_pos + b) * n_kv + kv_h) << 7]` (lines 252–271).

**Kernarg ABI Diff (64B → 80B, 16B aligned):**

```diff
 ;   +0x00: u64 q_rot           (f32[M, n_q, 64])
-;   +0x08: u64 kv_cache_k      (bf16[max_seq, n_kv, 64], 128B/head)
-;   +0x10: u64 kv_cache_v      (bf16[max_seq, n_kv, 64], 128B/head)
+;   +0x08: u64 kv_pool_k       (bf16[N_pages, 16, n_kv, 64] for this layer)
+;   +0x10: u64 kv_pool_v       (bf16[N_pages, 16, n_kv, 64] for this layer)
 ;   +0x18: u64 attn_gate       (f32[M, n_q * 64])
 ;   +0x20: u64 sk_partials     (f32[split_k, M, (2*n_q + 2*n_kv) * 64])
-;   +0x28: u32 base_pos        (IB-patchable sequence position of token 0)
+;   +0x28: u32 max_pages_req   (stride of block_table rows, e.g. 512 for 8K ctx)
 ;   +0x2C: u32 n_q             (16 in TP8, 32 in TP4)
 ;   +0x30: u32 n_kv            (2 in TP8, 4 in TP4)
 ;   +0x34: u32 is_full_attn    (0 = SWA + RoPE theta=500000, 1 = Full Attn NoPE)
 ;   +0x38: f32 qk_scale        (0x40AF230E = 5.4730065f)
-;   +0x3C: u32 B_and_sk        (bits[15:0] = B (1..16), bits[31:16] = split_k)
+;   +0x3C: u32 M_and_sk        (bits[15:0] = M (1..2048), bits[31:16] = split_k)
+;   +0x40: u64 tok_meta_ptr    (u64[M]: lo32 = seq_pos, hi32 = req_slot)
+;   +0x48: u64 block_table_ptr (u32[MAX_REQS, max_pages_req] for Full or SWA pool)
```

**Exact GFX1250 SALU Addressing Change (Executed ONCE per Token WG, 0 Extra VGPRs):**
```nasm
    ; Load (seq_pos = s28, req_slot = s42) from tok_meta_ptr[b]
    R4_S_LSHL_B32        27, 24, R_IMM(3)           ; b * 8
    R4_S_LOAD_B64        42, 44, 27                 ; s42 = seq_pos, s43 = req_slot (s[44:45]=tok_meta_ptr)
    R4_S_WAIT_KMCNT      0

    ; Lookup phys_page = block_table[req_slot * max_pages_req + (seq_pos >> 4)]
    R4_S_LSHR_B32        27, 42, R_IMM(4)           ; logical_page = seq_pos >> 4
    R4_S_MUL_I32         28, 43, 14                 ; req_slot * max_pages_req (s14)
    R4_S_ADD_CO_U32      28, 28, 27
    R4_S_LSHL_B32        28, 28, R_IMM(2)           ; * 4 bytes
    R4_S_LOAD_B32        46, 48, 28                 ; s46 = phys_page (s[48:49]=block_table_ptr)
    R4_S_WAIT_KMCNT      0

    ; In .store_k / .store_v:
    ;   page_byte_base = phys_page * (16 * n_kv * 128)  [<<12 in TP8, <<13 in TP4]
    ;   slot_byte_off  = ((seq_pos & 15) * n_kv + kv_h) << 7
    R4_S_AND_B32         28, 42, R_IMM(15)          ; slot_in_page = seq_pos & 15
    R4_S_MUL_I32         28, 28, 16                 ; * n_kv
    R4_S_ADD_CO_U32      28, 28, 27                 ; + kv_h
    R4_S_LSHL_B32        28, 28, R_IMM(7)           ; * 128 B
    R4_S_MUL_I32         47, 46, 50                 ; phys_page * page_bytes (s50 = n_kv << 11)
    R4_S_ADD_CO_U32      28, 28, 47                 ; total 32-bit byte offset into kv_pool_{k,v}
```
Everything else — Split-K reduction, weightless RMSNorm, NeoX RoPE (using `s42 = seq_pos`), and zero-LDS `ds_bpermute` BF16 RNE packing — remains **100% untouched**.

#### B. `k_gqa_verify_fused_1k_bf16.asm` → `k_gqa_verify_fused_1k_bf16_paged.asm`

`k_gqa_verify_fused_1k_bf16.asm` processes **32 KV tokens per `.tile_lp` iteration**, split into two 16-token sub-tiles (`K0` = tokens `0..15`, `K1` = tokens `16..31`) and a 32-token `V` tile. Because **`page_size = 16`** divides `32` evenly and `split_size` is already 32-token aligned (lines 160–171), every `.tile_lp` iteration spans **at most two physical pages**:
- `p0 = block_table[req_slot, (t >> 4)]` holds **all 16 tokens of `K0`** and lanes `0..15` of `V`.
- `p1 = block_table[req_slot, (t >> 4) + 1]` holds **all 16 tokens of `K1`** and lanes `16..31` of `V`.

**Kernarg ABI Diff (80B → 96B):**
```diff
 ;   +0x00: u64 out_bf16        (bf16[M, q_heads_pg, 64])
 ;   +0x08: u64 q_rot           (f32[M, q_heads_pg, 64])
-;   +0x10: u64 k_cache         (bf16[max_seq, kv_heads_pg, 64])
-;   +0x18: u64 v_cache         (bf16[max_seq, kv_heads_pg, 64])
+;   +0x10: u64 k_pool          (bf16[N_pages, 16, kv_heads_pg, 64])
+;   +0x18: u64 v_pool          (bf16[N_pages, 16, kv_heads_pg, 64])
 ;   +0x20: u64 attn_gate       (f32[M, q_heads_pg, 64])
-;   +0x28: u32 base_pos
-;   +0x2C: u32 B
+;   +0x28: u32 max_pages_req
+;   +0x2C: u32 M               (total ragged tokens across all requests in batch)
 ;   +0x30: u32 is_full_attn    (0 = SWA window=2048, 1 = Full)
 ;   +0x34: u32 q_heads_pg      (16 TP8, 32 TP4)
 ;   +0x38: u32 kv_heads_pg     (2 TP8, 4 TP4)
-;   +0x3C: u32 _pad
+;   +0x3C: u32 page_bytes      (4096 TP8, 8192 TP4)
 ;   +0x40: u64 out_f32         (optional, 0 = BF16 only)
-;   +0x48: u64 _pad
+;   +0x48: u64 tok_meta_ptr    (u64[M]: lo32 = seq_pos, hi32 = req_slot)
+;   +0x50: u64 block_table_ptr (u32[MAX_REQS, max_pages_req])
+;   +0x58: u64 _pad
```

**Zero-Scatter Paged K/V Inner-Loop Mechanism:**
1. At kernel entry, each WG (`tgid = tok * kv_heads_pg + kv_h`) loads `s14 = seq_pos` and `s41 = req_slot` from `tok_meta_ptr[tok]`, and computes `t_end = seq_pos + 1`, `t_start = is_full_attn ? 0 : max(0, t_end - 2048)` (identical to lines 149–158!).
2. Each wave (`wave_id = 0..SPLITS-1`) computes its 32-token-aligned `t_cur` (`t_cur & 15 == 0` guaranteed whenever `t_start` is 16-aligned; for SWA `t_start > 0`, round `t_start_aligned = t_start & ~15` and mask `t < t_start` to `-inf` on the first tile!).
3. Once per 32-token tile, the wave executes a single scalar `R4_S_LOAD_B64 s[42:43], s[bt_row], (logical_page << 2)` to fetch `(p0, p1)` in one 64-bit SMEM transaction!
4. **K0 loads** use scalar base `k_p0 = k_pool + p0 * page_bytes + kv_h * 128` (`s[8:9]`) with static `v2`. **K1 loads** use scalar base `k_p1 = k_pool + p1 * page_bytes + kv_h * 128` (`s[44:45]`) with static `v3` (rebased to `0..15`!).
5. **V loads** use scalar base `v_pool + kv_h * 128` (`s[10:11]`) and compute `v4 = (lane < 16 ? p0_off : p1_off) + (lane & 15) * kv_stride` in 2 VALU instructions (`R4_V_CNDMASK_B32_E32` + `R4_V_ADD_NC_U32_E32`).
6. **Preserved 100%:** Exact 2-term BF16 WMMA (`PACK_2TERM_BF16_PAIR`), 8Q-per-WG KV sharing, double-buffered 2-slot LDS V-transpose (`2304 B/wave`), and parallel 2-stage LDS merge for `SPLITS=8/16`.

---

## 3. Continuous Batching & Chunked Prefill

### 3.1 Iteration-Level Ragged Scheduler

Every GPU step constructs a single **mixed ragged batch** (`SchedBatch`) combining:
- **Decode / DFlash2-Verify requests:** `1` token (standard decode) or `B = 8` tokens (DFlash2 speculative verify) per active request.
- **Chunked Prefill requests:** Up to `PREFILL_CHUNK_BUDGET` tokens (e.g., 512–2048 tokens) from waiting prompts, filling remaining compute capacity after active decode/verify tokens are admitted.

Total batch tokens `M = sum(req_tokens)` is padded to `M_pad = (M + 15) & ~15` to match `gfx1250`'s native `16×16×32` BF16 and `16×16×128` MXFP4 WMMA `M_TILE = 16`.

```nasm
%define MAX_ACTIVE_REQS         64
%define MAX_BATCH_TOKS          2048            ; 128 M-tiles max per iteration

; Per-request live state (128 bytes, host arena g_reqs[MAX_ACTIVE_REQS])
struc ReqSlot
    .req_id:            resq 1      ; +0x00 monotonic request ID
    .conn_idx:          resd 1      ; +0x04 index into HTTP ConnSlot pool
    .state:             resd 1      ; +0x08 0=FREE, 1=PREFILL, 2=DECODE, 3=DONE
    .prompt_len:        resd 1      ; +0x0C total prompt tokens
    .prefill_done:      resd 1      ; +0x10 tokens already in KV cache (incl. Radix hits)
    .seq_len:           resd 1      ; +0x14 current committed sequence length
    .max_new_toks:      resd 1      ; +0x18 generation budget
    .gen_toks:          resd 1      ; +0x1C generated tokens so far
    .df_committed_pos:  resd 1      ; +0x20 per-request DFlash2 k_ring/v_ring cursor
    .df_active:         resd 1      ; +0x24 1 if DFlash2 B=8 drafting enabled for this req
    .fsm_state:         resd 1      ; +0x28 current grammar/JSON FSM state ID (0xFFFFFFFF=none)
    .fsm_grammar_id:    resd 1      ; +0x2C index into compiled grammar table
    .tail_node_idx:     resd 1      ; +0x30 last committed RadixNode index
    .n_pages_full:      resd 1      ; +0x34 allocated FullKvPool pages
    .n_pages_swa:       resd 1      ; +0x38 allocated SwaKvPool pages
    .draft_toks:        resd 8      ; +0x3C..+0x5B current B=8 draft block (tok[0] = last accepted)
    .prompt_tok_off:    resq 1      ; +0x60 offset into host prompt token arena
    .stop_mask:         resq 1      ; +0x68 stop-token bitmask / flags
    ._pad:              resb (128 - 0x70)
endstruc

; Per-iteration batch descriptor (copied to active VRAM Metadata Slab)
struc SchedBatch
    .M_total:           resd 1      ; +0x00 total active tokens in this step (1..2048)
    .M_pad16:           resd 1      ; +0x04 (M_total + 15) & ~15
    .n_reqs:            resd 1      ; +0x08 requests participating in this step
    .n_lmhead_toks:     resd 1      ; +0x0C tokens requiring LM head (decode/verify + final prefill tok)
    .has_fsm_mask:      resd 1      ; +0x10 1 if any LM-head token has active FSM bitmask
    .slot_id:           resd 1      ; +0x14 double-buffer slot (0 or 1)
    .req_indices:       resd MAX_ACTIVE_REQS    ; active ReqSlot indices
    .req_tok_start:     resd MAX_ACTIVE_REQS    ; start offset in [0..M_total)
    .req_tok_count:     resd MAX_ACTIVE_REQS    ; token count for this req in this step
endstruc
```

> [!TIP]
> **Selective LM Head Evaluation:** During chunked prefill, intermediate prefill tokens do not need logits. Only `n_lmhead_toks` rows (all decode/verify tokens + the final token of a finishing prefill) are gathered into `lm_head_in[n_lmhead_toks, 8192]` before `lm_head` GEMM and `k_lmhead_reduce_softcap_argmax`, saving up to 95% of LM head compute on prefill chunks.

### 3.2 Extending Plasm's `M_TILE = 16` Dense & MoE TDM GEMMs to Ragged Batches

1. **Dense BF16 TDM GEMMs (`k_gemm_bf16_wmma_n128_tdm.asm`, `n64_tdm3`):**
   - Already support arbitrary `M >= 1` via `grid_x = ((M + 15) / 16) * ((N + 127) / 128) * split_k * 128` (line 44 of `k_gemm_bf16_wmma_n128_tdm.asm`).
   - **Adaptive Split-K Schedule:** At `M <= 16`, Split-K (`sk=4` or `sk=2`) is needed to saturate all 3 XCCs. As continuous batching grows `M` to `64..2048`, `grid_m = ceil(M / 16)` provides abundant parallelism naturally:
     - `M <= 16`: `sk = 4` (existing latency-optimal regime)
     - `17 <= M <= 64`: `sk = 2`
     - `M > 64`: `sk = 1` (writes directly to `C_out`, skipping `k_reduce_splitk` entirely!)

2. **Batched MoE Router + Token-Grouped Ragged Expert GEMMs (`k_moe_grouped_gu_highbw_v2.asm`, `k_moe_grouped_dn_n256_tdm_v2.asm`):**
   - Currently, `k_reduce_router_dedup_b8.asm` handles `B <= 8` (1 Wave32/token in 1 WG) and `k_moe_grouped_{gu,dn}*` assume `M <= 16` (1 M-tile per active local expert slot `0..31`).
   - At `c = 16..64`, `M_total` is `16..512+`, so each of the 32 local experts receives `0..64+` tokens. Reading a 4096×4096 MXFP4 expert weight once per **16 compacted tokens** instead of once per 1–2 tokens multiplies MoE arithmetic intensity by **8×–16×**.
   - **Zero-Host-Sync 2-Kernel Ragged MoE Dispatch:**
     1. **`k_router_bucket_sort_ragged.asm`** (replaces `k_reduce_router_dedup_b8` when `M > 16`):
        - Phase 1: `ceil(M / 8)` WGs compute Top-8 routing + EP8 local filtering for all `M` tokens and atomically increment `expert_counts[32]` in VRAM, recording `(token_idx, weight)` into per-expert buckets.
        - Phase 2 (1-WG finalize): Runs a 5-step Wave32 prefix sum over `expert_counts[32]` to compute `m_tiles[e] = ceil(expert_counts[e] / 16)` and emits a flat array of **`ExpertTileDesc`** structs + `total_tiles` count:
        ```nasm
        ; 8-byte ExpertTileDesc (emitted on GPU, read by ragged MoE GU & DN kernels)
        struc ExpertTileDesc
            .e_local:       resw 1      ; +0x00 local expert index (0..31 EP8, 0..63 EP4)
            .bucket_off:    resw 1      ; +0x02 start index in sorted_tok_idx[]
            .tile_m:        resw 1      ; +0x04 valid tokens in this 16-row tile (1..16)
            ._pad:          resw 1      ; +0x06
        endstruc
        ```
     2. **`k_moe_grouped_gu_highbw_v2_ragged.asm` & `k_moe_grouped_dn_n256_tdm_v2_ragged.asm`:**
        - Launched with persistent grid `grid_x = MAX_TILES * (N / N_TILE) * block_x` (with early exit if `tile_idx >= total_tiles`, identical to existing `local_ids[slot] < 0` early exit!).
        - Each WG loads `ExpertTileDesc[tile_idx]`, gathers its `tile_m <= 16` input rows via `sorted_tok_idx[bucket_off .. bucket_off + tile_m - 1]` into the exact same `A` VGPR registers, and runs the **unchanged** zero-barrier `WAVES_PER_WG` TDM + `SCALE_MODE=2` WMMA loop!
        - `k_moe_scatter_accum_ragged.asm` scatters weighted down-proj outputs back to `moe_post[tok_idx, 4096]` using `sorted_tok_idx` + `sorted_tok_w`.

### 3.3 Batched DFlash2 Speculative Decoding (`c = 1..64+`)

In `dflash2_runner.asm`, DFlash2 currently maintains a single global `g_df_committed_pos` and single-request `DFlashLayer.k_ring`/`v_ring` (`2048` tokens × `DF_KV_PER_GPU` × `128` F32 = 1 MiB/layer/GPU in TP8). Extending DFlash2 to `c = 1..64+` concurrent requests requires three targeted extensions:

1. **Indexed Per-Request KV Ring Pool:** Allocate `k_ring_pool` and `v_ring_pool` as `[MAX_ACTIVE_REQS, 2048, DF_KV_PER_GPU, 128]` (5 MiB/req across 5 layers = 320 MiB/GPU for `c=64` in TP8). Each DFlash2 attention WG adds `req_slot * RING_REQ_STRIDE` to `k_ring` / `v_ring`.
2. **Batched Target Tap Capture:** During the target 62-layer forward pass, layers `[1, 16, 30, 44, 59]` (`DF_TAP_MASK = 0x0800100040010002`) copy only the newly accepted tokens of DFlash2-enabled requests into a ragged `df_taps_ctx[M_df_ctx, 5, 8192]` buffer. The 5-layer DFlash2 drafter then runs a single batched forward pass over all `n_df_reqs * 8` draft tokens simultaneously (`M_df = 8 * n_df_reqs`, e.g., `M_df = 128` at `c=16`), fully amortizing its 9.2 GiB BF16 weights!
3. **Per-Request Acceptance-Length (`AL_r`) & KV Rollback:**
   - After target verification produces `target_ids[r, 0..7]`, the host scheduler compares `target_ids[r, k]` against `req.draft_toks[k + 1]` for `k = 0..6` to determine `AL_r ∈ [1..8]`.
   - Rejected tokens `n_rej = 8 - AL_r` are rolled back in O(1) on the host:
     - `req.seq_len += AL_r` (instead of `+ 8`).
     - Any newly allocated tail KV pages beyond `ceil(req.seq_len / 16)` are immediately popped back to `g_full_free_stack` / `g_swa_free_stack` (zero GPU copy needed — rejected KV slots inside the current partial tail page are simply overwritten on the next step!).
     - `req.df_committed_pos` advances by `AL_r` so DFlash2 only commits verified taps.
   - **Adaptive Speculation Throttle:** When `c` exceeds the compute-bound knee (e.g., `c >= 32` where `8 * c = 256+` tokens saturates WMMA compute), the scheduler automatically switches requests from `B=8` DFlash2 to `B=4` or `B=1` standard decode to maximize total tokens/sec without wasting FLOPs on rejected draft tokens.

---

## 4. Zero-Overhead CPU/GPU Overlap Scheduler

Today, `muse_main.asm` executes synchronously: build step → `kfd_mgpu_kick_all` → `kfd_mgpu_sync_all` → CPU reads argmax → build next step. Any host gap between steps wastes GPU cycles across 8 GPUs.

In `plasm-serve`, the GPU Scheduler Thread runs a **2-slot double-buffered overlap pipeline** (`slot = step & 1`, or 3-slot when paired with 3-slot Lamport IB replay) so the CPU builds iteration `N+1` **concurrently while the GPU executes iteration `N`**.

```mermaid
sequenceDiagram
    participant Net as Net/Tokenizer Thread
    participant CPU as GPU Scheduler Thread
    participant GPU as 8x gfx1250 AQL Queues

    Note over CPU,GPU: Step N (Slot 0) executing on GPU; CPU prepares Step N+1 (Slot 1)
    CPU->>GPU: Ring BAR2 Doorbell (Slot 0 AQL packets + sig_0)
    activate GPU
    Net->>CPU: SPSC ReqSubmitRing (new prompts / FSM states)
    CPU->>CPU: RadixCache match/alloc + build Slot 1 block_tables & tok_meta
    CPU->>CPU: Write Slot 1 VRAM kernargs + AQL packets into Ring[Slot 1]
    Note over CPU: Optional: chain Slot 1 via BARRIER_AND(dep_signal = sig_0)
    GPU-->>CPU: sig_0.value: 1 -> 0 (Step N complete, argmax in GTT[Slot 0])
    deactivate GPU
    CPU->>GPU: Ring BAR2 Doorbell (Slot 1) [minimal host gap]
    activate GPU
    CPU->>CPU: Read GTT[Slot 0] argmax, update AL_r / KV rollback / FSM state
    CPU->>Net: SPSC TokEmitRing (accepted token IDs for SSE flush)
    Note over CPU: Immediately begin preparing Step N+2 (Slot 0)...
```

### 4.1 Double-Buffered `kfd_mgpu.asm` Extensions

Only two tiny primitives (~40 lines of NASM) are added to `kfd_mgpu.asm`:
1. **`kfd_mgpu_enqueue_signal(edi = gpu, rsi = sig_va, rdx = dep_sig_va)`:** Emits a 64-byte `HSA_PACKET_TYPE_BARRIER_AND` (`AQL_HDR_BARRIER_AND_SYS = 0x1503`) with `dep_signal[0] = dep_sig_va` (0 if none) and `completion_signal = sig_va`.
   - Each GPU gets `va_sig[2]` (`2 * 64B` in coherent GTT).
   - For decode-only batches whose next input tokens are known or speculative, Slot `s^1` can even be enqueued with `dep_signal[0] = va_sig[s]` so the GPU hardware MEC transitions from Slot `s` to Slot `s^1` with **zero host wakeup bubble**!
2. **`kfd_mgpu_poll_slot(edi = slot)` / `kfd_mgpu_wait_slot(edi = slot)`:** Polls `va_sig[slot]->value == 0` across all `g_n_gpus` with `pause`, followed by a single `lfence`, without resetting `queued_disps` of the *other* in-flight slot.

### 4.2 Async Argmax Readback & Deferred Detokenization

- `k_lmhead_reduce_softcap_argmax.asm` writes `out_val[slot, tok]` and `out_idx[slot, tok]` directly into a tiny coherent GTT ring (`g_argmax_gtt[2]`).
- For TP8/TP4 distributed argmax across GPUs, GPU 0 runs a 1-WG cross-GPU argmax reduction (reading the 8/4 local winners over XGMI P2P) and writes the final global `u32 winner_ids[n_lmhead_toks]` directly into `g_argmax_gtt[slot]` before the slot's `BARRIER_AND` completion signal fires!
- When `sig[slot]` hits `0`, the GPU Scheduler Thread reads `winner_ids[]` from L1-cached GTT (a few nanoseconds), pushes `(req_id, token_id, is_eos)` records into the lock-free `TokEmitRing`, and immediately rings the doorbell for `slot^1`. All BPE detokenization, UTF-8 buffering, JSON escaping, and `writev` SSE flushing happen asynchronously on Thread 0.

---

## 5. Structured-Output FSM Bitmasking + Minimal Zero-Libc OpenAI HTTP/SSE Server

### 5.1 Zero-Launch In-Kernel FSM Bitmasking (`k_lmhead_reduce_softcap_argmax.asm`)

In `k_lmhead_reduce_softcap_argmax.asm` (lines 24–33), the 48-byte kernarg struct **already has an unused 8-byte padding slot at `+0x28`**:

```diff
 ; Kernarg (48B — ZERO SIZE INCREASE!):
 ;   +0x00: u64 out_val        (f32[B]: local max softcapped logit)
 ;   +0x08: u64 out_idx        (u32[B]: global token ID = vocab_offset + local_idx)
 ;   +0x10: u64 sk_partials    (f32[split_k, B, vocab_local])
 ;   +0x18: u32 vocab_local    (25256 in TP8, 50512 in TP4)
 ;   +0x1C: u32 vocab_offset   (tp_rank * vocab_local)
 ;   +0x20: u32 B              (n_lmhead_toks)
 ;   +0x24: u32 split_k        (>= 1; fast-pathed for split_k == 2)
-;   +0x28: u64 _pad
+;   +0x28: u64 vocab_mask_ptr (0 = unconstrained; else u64[B] ptr table -> u32[ceil(vocab_local/32)])
```

**Memory Footprint:**
- TP8 (`vocab_local = 25,256`): `ceil(25256 / 32) = 790` u32 words = **3,160 bytes (~3.09 KiB)** per GPU per active FSM state.
- TP4 (`vocab_local = 50,512`): `ceil(50512 / 32) = 1,579` u32 words = **6,316 bytes (~6.17 KiB)** per GPU per active FSM state.
- Passing `u64[B]` indirection pointers (1 pointer per token in the batch) means:
  - Unconstrained requests in a mixed batch simply pass `mask_ptr[tok] = 0` → branch-free / wave-uniform skip!
  - Multiple requests in the same JSON schema state share the **exact same immutable VRAM bitmask** (zero-copy!).

**Exact GFX1250 VALU Masking Path (2–3 VALU ops per logit, 0 extra kernel launches):**
Inside `.sk2_lp` (where each thread processes 4 contiguous logits `v[a+0..a+3]` at indices `v1 .. v1+3`, with 8 threads per 32-bit mask word):
```nasm
    ; Once per 1024-logit chunk (if s_tok_mask_ptr != 0):
    ;   thread tid loads 1 u32 word covering 32 logits: word_idx = (v1 >> 5)
    ;   each thread extracts its 4-bit nibble: shift = (v1 & 31) = (tid & 7) << 2
    R4_GLOBAL_LOAD_B32   24, v_mask_byte_off, s_mask_lo, 0  ; overlaps with B128 logit prefetch!
    ; Inside REDUCE2_ARGMAX_4 (after v_add_f32 sums slices, before v_cmp_gt_f32):
    ;   s26 = 0xF149F2CA (-1e30f)
    %assign _k 0
    %rep 4
    R4_V_AND_B32_E32     25, R_IMM(1 << _k), 24             ; test bit _k of shifted nibble
    R4_V_CMP_NE_U32_E32  R_IMM(0), 25                       ; vcc = allowed?
    R4_V_CNDMASK_B32_E32 ((%1) + _k), 26, ((%1) + _k)       ; disallowed -> -1e30f
    %assign _k _k + 1
    %endrep
```
Because the `GLOBAL_LOAD_B32` of the 3.1 KiB bitmask hits L1/L2 cache and overlaps with the double-buffered `GLOBAL_LOAD_B128` logit loads, FSM masking adds **negligible overhead** to `k_lmhead_reduce_softcap_argmax` and **zero** extra AQL barrier/launch latency.

**Host-Side Zero-Libc FSM Engine:**
- Pre-compiled DFA tables (compiled offline or via a tiny recursive-descent JSON Schema → DFA builder at request registration) are stored in a fixed `g_fsm_arena`.
- Each DFA state maps to `(vram_mask_va[gpu], transition_edges[])`. On each accepted token, `fsm_state = dfa_step(fsm_state, tok_id)` executes in O(1) (< 50 ns) on the host.
- **Speculative Decoding + FSM:** For DFlash2 `B=8` constrained requests, the host can either mask DFlash2's draft LM head using the same `+0x28` ABI (advancing FSM state across draft positions) or verify target logits with the FSM mask at position 0 and fall back to unconstrained draft + target-side verification rollback.

### 5.2 Minimal Zero-Libc OpenAI HTTP/1.1 + SSE Server

Built directly into the static ELF64 binary using raw Linux x86-64 syscalls (`SYS_socket=41`, `SYS_setsockopt=54`, `SYS_bind=49`, `SYS_listen=50`, `SYS_accept4=288`, `SYS_epoll_create1=291`, `SYS_epoll_ctl=233`, `SYS_epoll_wait=232`, `SYS_read=0`, `SYS_writev=20`, `SYS_eventfd2=290`, `SYS_clone=56`), with optional `io_uring` (`SYS_io_uring_setup=425`, `SYS_io_uring_enter=426`) backend.

```nasm
%define MAX_HTTP_CONNS          256
%define CONN_RX_BYTES           65536           ; 64 KiB RX ring per conn (16 MiB total)
%define CONN_TX_BYTES           65536           ; 64 KiB TX ring per conn (16 MiB total)

struc ConnSlot
    .fd:                resd 1      ; +0x00 client socket fd (-1 = free)
    .state:             resd 1      ; +0x04 0=FREE, 1=READ_HDR, 2=READ_BODY, 3=STREAM_SSE, 4=CLOSE
    .req_slot:          resd 1      ; +0x08 bound ReqSlot index (0xFFFFFFFF if none)
    .rx_len:            resd 1      ; +0x0C bytes buffered in rx_buf
    .body_off:          resd 1      ; +0x10 byte offset of HTTP body
    .content_len:       resd 1      ; +0x14 parsed Content-Length
    .tx_head:           resd 1      ; +0x18 TX ring read cursor
    .tx_tail:           resd 1      ; +0x1C TX ring write cursor
    .rx_buf:            resq 1      ; +0x20 pointer into pre-allocated RX arena
    .tx_buf:            resq 1      ; +0x28 pointer into pre-allocated TX arena
    .req_id:            resq 1      ; +0x30 monotonic request ID
    .t_accept_ns:       resq 1      ; +0x38 CLOCK_MONOTONIC timestamp for latency metrics
    .flags:             resd 1      ; +0x40 bit0=STREAM, bit1=CHAT_API, bit2=KEEP_ALIVE
    ._pad:              resd 3      ; +0x44..+0x4F (80B aligned)
endstruc

; Lock-free Cache-Line-Padded SPSC Ring Header (128 bytes)
struc SpscRing
    .head:              resq 1      ; +0x00 consumer index (own cache line)
    ._pad0:             resb 56
    .tail:              resq 1      ; +0x40 producer index (own cache line)
    ._pad1:             resb 56
endstruc
```

**Supported Endpoints:**
- `POST /v1/completions` & `POST /v1/chat/completions`: Supports `prompt` / `messages`, `max_tokens`, `stream: true|false`, `stop`, and `response_format` (JSON Schema FSM). Streams OpenAI-compatible `data: {"id":...,"choices":[{"delta":{"content":"..."}}]}\n\n` SSE frames via `writev` and terminates with `data: [DONE]\n\n`.
- `GET /health`: Returns `200 OK` with active GPU queue liveness and free KV page ratio.
- `GET /metrics`: Emits zero-alloc Prometheus text metrics (`plasm_kv_full_pages_used`, `plasm_kv_swa_pages_used`, `plasm_radix_prefix_hit_ratio`, `plasm_batch_size`, `plasm_dflash2_accept_len`, `plasm_first_tok_ns`, `plasm_step_ns`).

**Native Zero-Libc BPE Tokenizer (`.pbpe` Binary Format):**
- A tiny offline converter compiles HuggingFace `tokenizer.json` into a single `mmap`-able flat binary (`vocab.pbpe`):
  1. `u32[202048]` token string offsets + flat UTF-8 byte table (O(1) detokenization: 1 table lookup + `memcpy`!).
  2. Flat open-addressed hash table of BPE `(left_id, right_id) -> (merged_id, rank)` pairs for zero-allocation O(L log L) encoding.
  3. Chat template special-token IDs (`MS_BOS_ID = 200000`, `MS_EOS_ID = 200001`, role delimiters).

---

## 6. Phased Implementation Roadmap (Phases 1–5)

| Phase | Milestone & Deliverables | New / Modified Files | Verification Gates |
| :--- | :--- | :--- | :--- |
| **Phase 1: Paged KV + Arena RadixCache** | Implement `FullKvPool` + `SwaKvPool` (`page_size=16`), `k_reduce_qkvg_rope_kv_bf16_paged.asm`, `k_gqa_verify_fused_1k_bf16_paged.asm`, and host `radix_cache.asm`. | `kernels/k_reduce_qkvg_rope_kv_bf16_paged.asm`<br>`kernels/k_gqa_verify_fused_1k_bf16_paged.asm`<br>`serve/radix_cache.asm` | 1. **Bit-exactness:** Paged `B=1`/`B=8` decode matches contiguous `muse_main.asm` to 0 ULP.<br>2. **Hybrid SWA eviction:** 8K-token multi-turn prompt evicts SWA pages `< pos-2048` while achieving 100% Full-Attn prefix hit.<br>3. **CoW fuzz test:** 10K randomized fork/evict/rollback ops with zero leaked pages. |
| **Phase 2: Ragged Continuous Batching & Chunked Prefill** | Implement `k_router_bucket_sort_ragged.asm`, ragged `k_moe_grouped_{gu,dn}_*_ragged.asm`, adaptive Split-K for dense BF16 TDM GEMMs, and `SchedBatch` iteration scheduler. | `kernels/k_router_bucket_sort_ragged.asm`<br>`kernels/k_moe_grouped_gu_highbw_v2_ragged.asm`<br>`kernels/k_moe_grouped_dn_n256_tdm_v2_ragged.asm`<br>`serve/scheduler.asm` | 1. **Parity:** `c=16` ragged batch produces identical token IDs to 16 sequential `c=1` runs.<br>2. **Chunked prefill:** Interleave 1024-token prefill chunk with 8 active decode requests without stalling decode steps. |
| **Phase 3: Batched DFlash2 + CPU/GPU Overlap** | Expand DFlash2 `k_ring`/`v_ring` to `[MAX_REQS, 2048, ...]`, batched target tap capture, per-req `AL_r` KV rollback, and 2-slot `kfd_mgpu.asm` AQL overlap + async GTT argmax. | `dflash2/dflash2_runner.asm` (batched path)<br>`kfd_mgpu.asm` (`enqueue_signal`, `poll_slot`)<br>`serve/overlap_loop.asm` | 1. **Acceptance parity:** Batched `c=1..16` DFlash2 matches single-request `AL` distribution.<br>2. **Overlap trace:** Minimal inter-step GPU idle gap verified via `CLOCK_MONOTONIC` & GPU EOP timestamps. |
| **Phase 4: In-Kernel FSM Bitmasking** | Add `+0x28: vocab_mask_ptr` masking to `k_lmhead_reduce_softcap_argmax.asm` and host zero-libc DFA compiler/runner (`serve/fsm.asm`). | `kernels/k_lmhead_reduce_softcap_argmax.asm`<br>`serve/fsm.asm` | 1. **Zero-regression:** `vocab_mask_ptr == 0` is bit-exact and cycle-identical.<br>2. **JSON Schema compliance:** 100% valid JSON output across 1,000 concurrent constrained requests with minimal LM head overhead. |
| **Phase 5: Zero-Libc HTTP/SSE Server & BPE Tokenizer** | Implement `epoll`/`io_uring` HTTP/1.1 + SSE server, `.pbpe` tokenizer/detokenizer, lock-free SPSC rings, and `/health` + `/metrics`. | `serve/http_server.asm`<br>`serve/bpe_tok.asm`<br>`serve/plasm_serve_main.asm` | 1. **OpenAI API compatibility:** Pass standard OpenAI Python SDK streaming & non-streaming test suite.<br>2. **Soak test:** 64 concurrent SSE clients over 1M tokens with zero memory growth and deterministic scheduler loop time. |

### Expected Structural Scaling Profile (`c = 1` → `c = 64`)

| Concurrency | Active Regime | Key Architectural Mechanism Driving Scaling | Expected Structural Effect |
| :---: | :--- | :--- | :--- |
| **`c = 1`** | Memory-BW bound decode | Batched DFlash2 `B=8` + 2-slot AQL overlap + RadixCache prefix hits | Minimal serving overhead vs. standalone `muse_spark_kfd`; prefix-cache hits eliminate redundant prefill compute on multi-turn prompts. |
| **`c = 4`** | Memory-BW bound MoE | Ragged `ExpertTileDesc` begins coalescing shared experts across 4×`B=8` = 32 tokens; batched DFlash2 amortizes 9.2 GiB drafter weights across requests | Higher aggregate throughput with near-flat per-request step latency. |
| **`c = 16`** | Transition to compute-balanced MoE | 16×`B=8` = 128 verify tokens (or 16 decode + prefill chunks) fills `M_TILE=16` WMMA tiles across all 32 local experts; dense GEMMs drop Split-K to `sk=1` | Eliminates Split-K reduction dispatches; Hybrid SWA KV substantially reduces long-context VRAM footprint. |
| **`c = 32`** | Compute-bound WMMA | Adaptive DFlash2 throttle (`B=8 → B=4` or `B=1`) prevents wasted draft FLOPs; chunked prefill keeps `M` near optimal WMMA saturation | High aggregate throughput with stable tail latency and no prefill stalls. |
| **`c = 64`** | High-throughput serving | Full `M_TILE=16` saturation across dense + MXFP4 MoE; zero-copy shared system-prompt KV + shared FSM bitmasks; lock-free SPSC decouples SSE I/O from GPU | Hardware-saturated throughput with deterministic host overhead and zero GC/allocator tail-latency spikes. |
