; ============================================================================
; serving/serving_consts.inc
; Shared Constants & NASM 2.16+ Structure Definitions for plasm-serve Phase 1:
; - Hybrid Paged KV Allocator (FullKvPool + SwaKvPool, page_size = 16)
; - Zero-Libc Arena-Allocated RadixAttention Prefix Tree (64B RadixNode)
;
; Reference: docs/SERVING_ARCHITECTURE_RFC.md (§2 Paged KV & RadixAttention)
; ABI: x86-64 System V, zero libc dependencies.
; ============================================================================

%ifndef SERVING_CONSTS_INC
%define SERVING_CONSTS_INC

; --- Generic Hybrid KV Geometry Defaults (overridable via -D at assemble time) ---
%ifndef KV_PAGE_SIZE
%define KV_PAGE_SIZE            16              ; tokens per physical KV page
%endif
%ifndef KV_PAGE_SHIFT
%define KV_PAGE_SHIFT           4               ; log2(KV_PAGE_SIZE)
%endif
%ifndef KV_SWA_WINDOW_DEFAULT
%define KV_SWA_WINDOW_DEFAULT   2048            ; default SWA sliding window length in tokens
%endif
%ifndef KV_SWA_MAX_PAGES_DEFAULT
%define KV_SWA_MAX_PAGES_DEFAULT ((KV_SWA_WINDOW_DEFAULT + KV_PAGE_SIZE - 1) / KV_PAGE_SIZE + 1)
%endif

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
    .full_pool:         resq 1      ; +0x20 KvPool* (Full-Attention KV pool)
    .swa_pool:          resq 1      ; +0x28 KvPool* (Sliding-Window Attention KV pool, may be NULL)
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

%ifdef PLASM_KV_HOST_TIER
; ============================================================================
; Host-DRAM KV tier (build flag PLASM_KV_HOST_TIER; default off).
; A device-evicted radix node keeps its tree position and moves its KV page to
; a host-arena slot ("page-out"); a later match allocates a fresh device page
; and queues a "page-in". The engine executes the queued copies (page-outs
; first, then page-ins) before the next forward, then calls
; radix_tier_xfer_done. See arch/gfx1250/engines/ergo/serve/KV_TIER.md.
;
; Invariants (tier build):
; - device-resident  <=> !(flags & RADIX_NODE_HOST); host nodes have
;   pid_full == pid_swa == RADIX_NULL and a valid host_slot.
; - children of a host node are host nodes (page-in walks root->leaf, insert
;   adopts the caller's page for an existing host node).
; - device LRU (lru_head/lru_tail) holds device nodes with ref_cnt == 0,
;   dev_child_cnt == 0, not PINNED_SYS ("device leaves").
; - host LRU (RadixHostTier.hlru_*) holds host nodes with child_cnt == 0;
;   evicting from it really drops the node.
; ============================================================================
%define RADIX_NODE_HOST         16              ; bit 4: KV lives in host slot RN_HOST_SLOT
%define RADIX_NODE_HOST_SWA     32              ; bit 5: host copy includes the SWA-layer page
%define RADIX_NODE_IN_HLRU      64              ; bit 6: linked in the host LRU
%define RADIX_NODE_XFER_PEND    128             ; bit 7: page-in queued, not flushed (never device-evict)
%define RADIX_NODE_OUT_PEND     256             ; bit 8: page-out queued, not flushed (drop/adopt cancels it)

%define RN_HOST_SLOT            RadixNode._pad          ; u32 host slot (RADIX_NULL if none)
%define RN_DEV_CHILD            RadixNode.lru_swa_prev  ; u32 device-resident child count
%define RN_SWA_DIST             RadixNode.lru_swa_next  ; u32 min distance (pages) from a paged-out
                                                        ; child to a leaf/branch below it (RADIX_NULL = none)
%define RT_TIER                 RadixTree._pad          ; RadixHostTier* (0 = tier detached)

; One queued copy (16 B). The same layout is the k_kv_page_copy_ergo pair list.
struc KvXfer
    .dev_full:          resd 1      ; +0x00 device page (full-attention layers)
    .dev_swa:           resd 1      ; +0x04 device page (SWA layers) or RADIX_NULL
    .host_slot:         resd 1      ; +0x08 host arena slot
    .node:              resd 1      ; +0x0C radix node (host bookkeeping only)
endstruc

; RadixHostTier (128 bytes). Arena: n_slots * 16 + max_xfer * 32 bytes.
struc RadixHostTier
    .slot_free_stack:   resq 1      ; +0x00 u32[n_slots]
    .slot_owner:        resq 1      ; +0x08 u32[n_slots] node index (RADIX_NULL = free)
    .slot_prev:         resq 1      ; +0x10 u32[n_slots] host LRU prev (towards MRU head)
    .slot_next:         resq 1      ; +0x18 u32[n_slots] host LRU next (towards LRU tail)
    .out_list:          resq 1      ; +0x20 KvXfer[max_xfer] pending page-outs (device -> host)
    .in_list:           resq 1      ; +0x28 KvXfer[max_xfer] pending page-ins (host -> device)
    .n_slots:           resd 1      ; +0x30
    .free_top:          resd 1      ; +0x34
    .hlru_head:         resd 1      ; +0x38 host LRU MRU slot
    .hlru_tail:         resd 1      ; +0x3C host LRU LRU slot (drop from here)
    .hlru_count:        resd 1      ; +0x40
    .max_xfer:          resd 1      ; +0x44 capacity of each list
    .n_out:             resd 1      ; +0x48
    .n_in:              resd 1      ; +0x4C
    .stat_pageouts:     resq 1      ; +0x50 cumulative page-outs (nodes)
    .stat_pageins:      resq 1      ; +0x58 cumulative page-ins (nodes)
    .stat_host_drops:   resq 1      ; +0x60 host nodes really dropped
    .stat_adopts:       resq 1      ; +0x68 host nodes refilled by radix_insert
    .stat_xfer_full:    resq 1      ; +0x70 page-out/page-in refused (list full / no page)
    ._pad:              resq 1      ; +0x78
endstruc
%endif ; PLASM_KV_HOST_TIER

%endif ; SERVING_CONSTS_INC
