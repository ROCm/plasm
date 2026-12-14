; ============================================================================
; kernels/gfx1250/muse_spark/serving/serving_consts.inc
; Shared Constants & NASM 2.16+ Structure Definitions for plasm-serve Phase 1:
; - Hybrid Paged KV Allocator (FullKvPool + SwaKvPool, page_size = 16)
; - Zero-Libc Arena-Allocated RadixAttention Prefix Tree (64B RadixNode)
;
; Reference: docs/SERVING_ARCHITECTURE_RFC.md (§2 Paged KV & RadixAttention)
; ABI: x86-64 System V, zero libc dependencies.
; ============================================================================

%ifndef SERVING_CONSTS_INC
%define SERVING_CONSTS_INC

; --- Muse-Spark-Open-816B-A42B Hybrid KV Geometry ---
%define KV_PAGE_SIZE            16              ; tokens per physical KV page
%define KV_PAGE_SHIFT           4               ; log2(KV_PAGE_SIZE)
%define MS_FULL_LAYERS          16              ; Full-Attention NoPE layers (il % 4 == 1)
%define MS_SWA_LAYERS           46              ; Sliding-Window Attention layers
%define MS_SWA_WINDOW           2048            ; SWA sliding window length in tokens
%define MS_SWA_MAX_PAGES        129             ; ceil(2048 / 16) + 1 max active SWA pages/req

; --- RadixAttention Constants ---
%define RADIX_NULL              0xFFFFFFFF      ; sentinel index (u32)
%define RADIX_HASH_EMPTY        0               ; empty open-addressed hash slot
%define RADIX_HASH_TOMBSTONE    1               ; reserved tombstone marker
%define RADIX_MAX_NODES         65536           ; default max nodes (65K * 64B = 4 MiB)
%define RADIX_MAX_PAGES         262144          ; up to 4.19M cached tokens
%define RADIX_EDGE_BUCKETS      131072          ; default open-addressed hash capacity

; --- RadixNode.flags bitmask ---
%define RADIX_NODE_VALID        1               ; bit 0: node is live in tree
%define RADIX_NODE_PINNED_SYS   2               ; bit 1: permanently pinned (never evicted)
%define RADIX_NODE_SWA_LIVE     4               ; bit 2: pid_swa is valid & retained
%define RADIX_NODE_IN_LRU       8               ; bit 3: currently linked in intrusive LRU list

; --- Chained Block Hash Constants (FNV-1a 64 + SplitMix64) ---
%define RADIX_FNV_OFFSET        0xCBF29CE484222325
%define RADIX_FNV_PRIME         0x00000100000001B3

; ============================================================================
; KvPool (32 bytes, 8-byte aligned)
; Arena layout for num_pages:
; [0 .. num_pages*4 - 1] : u32 free_stack[num_pages]
; [num_pages*4 .. num_pages*6 - 1] : u16 ref_cnt[num_pages]
; Total arena bytes required = num_pages * 6
; ============================================================================
struc KvPool
    .free_stack:        resq 1      ; +0x00 u32* free-page stack
    .ref_cnt:           resq 1      ; +0x08 u16* per-page refcount array
    .num_pages:         resd 1      ; +0x10 total physical pages in pool
    .free_top:          resd 1      ; +0x14 number of free pages on stack (0..num_pages)
    .alloc_count:       resd 1      ; +0x18 currently allocated pages (free_top + alloc_count == num_pages)
    ._pad:              resd 1      ; +0x1C padding to 32 bytes
endstruc

; ============================================================================
; RadixNode (exact 64 bytes — 1 cache line, 1 node = 16-token aligned page)
; Matches docs/SERVING_ARCHITECTURE_RFC.md §2.2
; ============================================================================
struc RadixNode
    .block_hash:        resq 1      ; +0x00 64-bit chained hash: H(parent_hash, tok[0..15])
    .parent_idx:        resd 1      ; +0x08 parent RadixNode index (RADIX_NULL for depth-0)
    .pid_full:          resd 1      ; +0x0C physical page ID in FullKvPool (or RADIX_NULL)
    .pid_swa:           resd 1      ; +0x10 physical page ID in SwaKvPool (or RADIX_NULL)
    .ref_cnt:           resd 1      ; +0x14 active in-flight requests pinning this node
    .child_cnt:         resd 1      ; +0x18 child node count (evictable iff ref_cnt==0 && child_cnt==0)
    .tok_arena_off:     resd 1      ; +0x1C index into tok_arena (64 bytes per node = u32[16])
    .lru_full_prev:     resd 1      ; +0x20 intrusive doubly-linked LRU prev (towards MRU head)
    .lru_full_next:     resd 1      ; +0x24 intrusive doubly-linked LRU next (towards LRU tail)
    .lru_swa_prev:      resd 1      ; +0x28 intrusive doubly-linked SWA LRU prev (reserved)
    .lru_swa_next:      resd 1      ; +0x2C intrusive doubly-linked SWA LRU next (reserved)
    .last_access_step:  resq 1      ; +0x30 monotonic scheduler access counter
    .flags:             resd 1      ; +0x38 bit0=VALID, bit1=PINNED_SYS, bit2=SWA_LIVE, bit3=IN_LRU
    ._pad:              resd 1      ; +0x3C exact 64B cache line
endstruc

; ============================================================================
; RadixHashSlot (exact 16 bytes — open-addressed child lookup entry)
; ============================================================================
struc RadixHashSlot
    .block_hash:        resq 1      ; +0x00 0 = empty, >= 2 = valid hash
    .parent_idx:        resd 1      ; +0x08 disambiguates identical 16-tok blocks at different depths
    .node_idx:          resd 1      ; +0x0C index into RadixTree.nodes[]
endstruc

; ============================================================================
; RadixTree (128 bytes, 8-byte aligned)
; Arena layout for (max_nodes, hash_cap):
; nodes : max_nodes * 64 bytes
; hash_tbl : hash_cap * 16 bytes
; tok_arena : max_nodes * 64 bytes
; node_free_stack : max_nodes * 4 bytes
; Total arena bytes required = max_nodes * 132 + hash_cap * 16
; ============================================================================
struc RadixTree
    .nodes:             resq 1      ; +0x00 RadixNode[max_nodes]
    .hash_tbl:          resq 1      ; +0x08 RadixHashSlot[hash_cap]
    .tok_arena:         resq 1      ; +0x10 u32[max_nodes * 16]
    .node_free_stack:   resq 1      ; +0x18 u32[max_nodes]
    .full_pool:         resq 1      ; +0x20 KvPool* (Full-Attention 16 layers)
    .swa_pool:          resq 1      ; +0x28 KvPool* (SWA 46 layers, may be NULL)
    .max_nodes:         resd 1      ; +0x30 max node capacity
    .hash_cap:          resd 1      ; +0x34 hash table capacity (power of 2)
    .hash_mask:         resd 1      ; +0x38 hash_cap - 1
    .node_free_top:     resd 1      ; +0x3C free node stack count
    .live_nodes:        resd 1      ; +0x40 currently live nodes in tree
    .lru_head:          resd 1      ; +0x44 MRU head of unpinned leaves (RADIX_NULL if empty)
    .lru_tail:          resd 1      ; +0x48 LRU tail (evict from here; RADIX_NULL if empty)
    .lru_count:         resd 1      ; +0x4C count of nodes currently in LRU list
    .access_step:       resq 1      ; +0x50 monotonic access counter
    .hash_tombstones:   resd 1      ; +0x58 tombstone count (0 with backward-shift delete)
    .hash_entries:      resd 1      ; +0x5C live hash entries
    .stat_hits:         resq 1      ; +0x60 cumulative matched pages
    .stat_lookups:      resq 1      ; +0x68 cumulative queried pages
    .stat_evictions:    resq 1      ; +0x70 cumulative evicted nodes
    ._pad:              resq 1      ; +0x78 padding to 128 bytes
endstruc

%endif ; SERVING_CONSTS_INC
