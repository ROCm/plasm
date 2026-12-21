; ============================================================================
; serving/radix_tree.asm
; Zero-Libc Arena-Allocated RadixAttention Prefix Tree (16-Token Page Granularity)
;
; Pure x86-64 NASM 2.16+ (System V ABI, zero libc dependencies).
; Features:
; - 64B cache-line-aligned RadixNode pool (u32 indices, zero pointers)
; - Open-addressed RadixHashSlot table with chained FNV-1a64 + SplitMix64
; 16-token block hashing, exact 64B token verification, and Knuth
; backward-shift deletion (zero tombstones!)
; - Intrusive doubly-linked LRU list (lru_head/lru_tail) over unpinned leaves
; - Hybrid FullKvPool + SwaKvPool reference counting & recursive LRU eviction
;
; Exports:
; - radix_init(tree, max_nodes, hash_cap, arena_mem, full_pool, swa_pool) -> i32
; - radix_match_prefix(tree, tokens, n_tokens, out_full_pages, out_swa_pages, out_last_node) -> u32
; - radix_insert(tree, tokens, n_tokens, full_pages, swa_pages) -> i32 leaf_node_id
; - radix_pin_path(tree, node_id)
; - radix_unpin_path(tree, node_id)
; - radix_evict_lru(tree, need_full_pages, need_swa_pages) -> u32 evicted_nodes
; ============================================================================

bits 64
default rel

%include "serving_consts.inc"

extern kv_pool_retain
extern kv_pool_release
%ifdef PLASM_KV_HOST_TIER
extern kv_pool_alloc
%endif

section .text

global radix_init
global radix_match_prefix
global radix_insert
global radix_pin_path
global radix_unpin_path
global radix_evict_lru
%ifdef PLASM_KV_HOST_TIER
global radix_tier_init
global radix_tier_attach
global radix_tier_xfer_done
global radix_probe_prefix
%endif

; ============================================================================
; Internal Helpers
; ============================================================================

; ----------------------------------------------------------------------------
; u64 radix_hash_block(u64 parent_hash [rdi], const u32 *tok_ptr [rsi])
; Chained FNV-1a64 over 16 u32 tokens + SplitMix64 avalanche.
; Result is guaranteed >= 2 (0 = empty, 1 = reserved).
; Clobbers: rax, rcx, rdx, r8
; ----------------------------------------------------------------------------
radix_hash_block:
    mov     rax, rdi
    mov     r8, RADIX_FNV_PRIME
    xor     ecx, ecx
.fnv_loop:
    mov     edx, [rsi + rcx*4]              ; zero-extended u32 token
    xor     rax, rdx
    imul    rax, r8
    inc     ecx
    cmp     ecx, KV_PAGE_SIZE
    jb      .fnv_loop

    ; SplitMix64 finalizer
    mov     rdx, rax
    shr     rdx, 30
    xor     rax, rdx
    mov     r8, 0xBF58476D1CE4E5B9
    imul    rax, r8

    mov     rdx, rax
    shr     rdx, 27
    xor     rax, rdx
    mov     r8, 0x94D049BB133111EB
    imul    rax, r8

    mov     rdx, rax
    shr     rdx, 31
    xor     rax, rdx

    cmp     rax, 2
    jae     .done
    add     rax, 2
.done:
    ret

; ----------------------------------------------------------------------------
; u32 radix_tok_eq64(const void *a [rdi], const void *b [rsi])
; Returns eax = 1 if 64 bytes (16 u32 tokens) are equal, 0 otherwise.
; Clobbers: rax, rcx, rdx
; ----------------------------------------------------------------------------
radix_tok_eq64:
    xor     ecx, ecx
.cmp_loop:
    mov     rdx, [rdi + rcx*8]
    cmp     rdx, [rsi + rcx*8]
    jne     .ne
    inc     ecx
    cmp     ecx, 8
    jb      .cmp_loop
    mov     eax, 1
    ret
.ne:
    xor     eax, eax
    ret

; ----------------------------------------------------------------------------
; void radix_lru_push_head(RadixTree *tree [rdi], u32 node_idx [esi])
; Pushes node_idx onto MRU head of tree->lru_head/lru_tail if not already IN_LRU.
; Clobbers: rax, rcx, rdx, r8, r9
; ----------------------------------------------------------------------------
radix_lru_push_head:
    mov     eax, esi                        ; zero-extended node_idx
    shl     rax, 6                          ; * 64 (RadixNode_size)
    mov     r8, [rdi + RadixTree.nodes]
    lea     r9, [r8 + rax]                  ; r9 = &nodes[node_idx]

    test    dword [r9 + RadixNode.flags], RADIX_NODE_IN_LRU
    jnz     .ret

    mov     ecx, [rdi + RadixTree.lru_head] ; old_head
    mov     dword [r9 + RadixNode.lru_full_prev], RADIX_NULL
    mov     [r9 + RadixNode.lru_full_next], ecx

    cmp     ecx, RADIX_NULL
    je      .was_empty

    mov     edx, ecx
    shl     rdx, 6
    mov     [r8 + rdx + RadixNode.lru_full_prev], esi
    jmp     .finish

.was_empty:
    mov     [rdi + RadixTree.lru_tail], esi

.finish:
    mov     [rdi + RadixTree.lru_head], esi
    or      dword [r9 + RadixNode.flags], RADIX_NODE_IN_LRU
    inc     dword [rdi + RadixTree.lru_count]
.ret:
    ret

; ----------------------------------------------------------------------------
; void radix_lru_unlink(RadixTree *tree [rdi], u32 node_idx [esi])
; Unlinks node_idx from tree->lru_head/lru_tail if currently IN_LRU.
; Clobbers: rax, rcx, rdx, r8, r9, r10
; ----------------------------------------------------------------------------
radix_lru_unlink:
    mov     eax, esi
    shl     rax, 6
    mov     r8, [rdi + RadixTree.nodes]
    lea     r9, [r8 + rax]                  ; r9 = &nodes[node_idx]

    test    dword [r9 + RadixNode.flags], RADIX_NODE_IN_LRU
    jz      .ret

    mov     ecx, [r9 + RadixNode.lru_full_prev]     ; prev
    mov     edx, [r9 + RadixNode.lru_full_next]     ; next

    cmp     ecx, RADIX_NULL
    je      .unlink_head
    mov     r10d, ecx
    shl     r10, 6
    mov     [r8 + r10 + RadixNode.lru_full_next], edx
    jmp     .check_next

.unlink_head:
    mov     [rdi + RadixTree.lru_head], edx

.check_next:
    cmp     edx, RADIX_NULL
    je      .unlink_tail
    mov     r10d, edx
    shl     r10, 6
    mov     [r8 + r10 + RadixNode.lru_full_prev], ecx
    jmp     .finish

.unlink_tail:
    mov     [rdi + RadixTree.lru_tail], ecx

.finish:
    mov     dword [r9 + RadixNode.lru_full_prev], RADIX_NULL
    mov     dword [r9 + RadixNode.lru_full_next], RADIX_NULL
    and     dword [r9 + RadixNode.flags], ~RADIX_NODE_IN_LRU
    dec     dword [rdi + RadixTree.lru_count]
.ret:
    ret

; ----------------------------------------------------------------------------
; void radix_lru_touch(RadixTree *tree [rdi], u32 node_idx [esi])
; If node_idx is currently in LRU and not already lru_head, move it to MRU head.
; Clobbers: rax, rcx, rdx, r8, r9, r10
; ----------------------------------------------------------------------------
radix_lru_touch:
    cmp     esi, [rdi + RadixTree.lru_head]
    je      .ret
    mov     eax, esi
    shl     rax, 6
    mov     r8, [rdi + RadixTree.nodes]
    test    dword [r8 + rax + RadixNode.flags], RADIX_NODE_IN_LRU
    jz      .ret
    call    radix_lru_unlink
    call    radix_lru_push_head
.ret:
    ret

; ----------------------------------------------------------------------------
; u32 radix_hash_find(RadixTree *tree [rdi], u32 parent_idx [esi],
; u64 block_hash [rdx], const u32 *tok_ptr [rcx])
; Returns eax = node_idx if found (with exact 64B token match), else RADIX_NULL.
; ----------------------------------------------------------------------------
radix_hash_find:
    push    rbx
    push    r12
    push    r13
    push    r14
    push    r15

    mov     r12, rdi                        ; tree
    mov     r13d, esi                       ; parent_idx
    mov     r14, rdx                        ; block_hash
    mov     r15, rcx                        ; tok_ptr

    mov     r8,  [r12 + RadixTree.hash_tbl]
    mov     r9d, [r12 + RadixTree.hash_mask]
    mov     r10d, [r12 + RadixTree.hash_cap]
    mov     ebx, r14d
    and     ebx, r9d                        ; slot = block_hash & mask

.probe_loop:
    mov     rax, rbx
    shl     rax, 4                          ; slot * 16
    mov     rcx, [r8 + rax + RadixHashSlot.block_hash]
    test    rcx, rcx
    jz      .not_found                      ; empty slot -> miss

    cmp     rcx, r14
    jne     .next_slot
    cmp     [r8 + rax + RadixHashSlot.parent_idx], r13d
    jne     .next_slot

    ; Candidate match -> verify exact 16 tokens (64 bytes)
    mov     r11d, [r8 + rax + RadixHashSlot.node_idx]
    mov     rdi, r11
    shl     rdi, 6                          ; node_idx * 64
    add     rdi, [r12 + RadixTree.tok_arena]
    mov     rsi, r15
    ; Save r8/r9/r10/r11 across call? radix_tok_eq64 only clobbers rax, rcx, rdx!
    call    radix_tok_eq64
    test    eax, eax
    jz      .next_slot

    mov     eax, r11d                       ; exact match!
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
    ret

.next_slot:
    inc     ebx
    and     ebx, r9d
    dec     r10d
    jnz     .probe_loop

.not_found:
    mov     eax, RADIX_NULL
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
    ret

; ----------------------------------------------------------------------------
; void radix_hash_insert(RadixTree *tree [rdi], u32 parent_idx [esi],
; u64 block_hash [rdx], u32 node_idx [ecx])
; Inserts (parent_idx, block_hash, node_idx) into open-addressed hash table.
; ----------------------------------------------------------------------------
radix_hash_insert:
    mov     r8,  [rdi + RadixTree.hash_tbl]
    mov     r9d, [rdi + RadixTree.hash_mask]
    mov     r10d, [rdi + RadixTree.hash_cap]
    mov     eax, edx
    and     eax, r9d                        ; slot = block_hash & mask

.ins_loop:
    mov     r11, rax
    shl     r11, 4
    cmp     qword [r8 + r11 + RadixHashSlot.block_hash], 0
    je      .place
    inc     eax
    and     eax, r9d
    dec     r10d
    jnz     .ins_loop
    ret                                     ; table completely full (should not happen)

.place:
    mov     [r8 + r11 + RadixHashSlot.block_hash], rdx
    mov     [r8 + r11 + RadixHashSlot.parent_idx], esi
    mov     [r8 + r11 + RadixHashSlot.node_idx], ecx
    inc     dword [rdi + RadixTree.hash_entries]
    ret

; ----------------------------------------------------------------------------
; void radix_hash_delete(RadixTree *tree [rdi], u32 parent_idx [esi],
; u64 block_hash [rdx], u32 node_idx [ecx])
; Deletes exact entry using Knuth backward-shift deletion (zero tombstones!).
; ----------------------------------------------------------------------------
radix_hash_delete:
    mov     r8,  [rdi + RadixTree.hash_tbl]
    mov     r9d, [rdi + RadixTree.hash_mask]
    mov     r10d, [rdi + RadixTree.hash_cap]
    mov     eax, edx
    and     eax, r9d                        ; i = block_hash & mask

.find_loop:
    mov     r11, rax
    shl     r11, 4
    cmp     qword [r8 + r11 + RadixHashSlot.block_hash], 0
    je      .ret                            ; not present
    cmp     [r8 + r11 + RadixHashSlot.block_hash], rdx
    jne     .find_next
    cmp     [r8 + r11 + RadixHashSlot.parent_idx], esi
    jne     .find_next
    cmp     [r8 + r11 + RadixHashSlot.node_idx], ecx
    je      .found

.find_next:
    inc     eax
    and     eax, r9d
    dec     r10d
    jnz     .find_loop
    ret

.found:
    ; Backward-shift deletion starting at hole i = eax
    mov     r10d, eax                       ; j = i
.bs_scan:
    inc     r10d
    and     r10d, r9d                       ; j = (j + 1) & mask
    cmp     r10d, eax
    je      .bs_clear_i                     ; wrapped all the way around (100% full table)

    mov     r11, r10
    shl     r11, 4                          ; j * 16
    mov     rdx, [r8 + r11 + RadixHashSlot.block_hash]
    test    rdx, rdx
    jz      .bs_clear_i                     ; reached empty slot -> done shifting

    ; k = tbl[j].block_hash & mask
    mov     ecx, edx
    and     ecx, r9d
    ; dist_ik = (k - i) & mask
    sub     ecx, eax
    and     ecx, r9d
    ; dist_ij = (j - i) & mask
    mov     edx, r10d
    sub     edx, eax
    and     edx, r9d

    ; Move tbl[j] -> tbl[i] iff dist_ik == 0 || dist_ik > dist_ij
    test    ecx, ecx
    jz      .bs_move
    cmp     ecx, edx
    jbe     .bs_scan

.bs_move:
    mov     rcx, rax
    shl     rcx, 4                          ; i * 16
    mov     rdx, [r8 + r11 + 0]
    mov     [r8 + rcx + 0], rdx
    mov     rdx, [r8 + r11 + 8]
    mov     [r8 + rcx + 8], rdx
    mov     eax, r10d                       ; i = j
    jmp     .bs_scan

.bs_clear_i:
    mov     rcx, rax
    shl     rcx, 4
    mov     qword [r8 + rcx + RadixHashSlot.block_hash], 0
    mov     dword [r8 + rcx + RadixHashSlot.parent_idx], RADIX_NULL
    mov     dword [r8 + rcx + RadixHashSlot.node_idx], RADIX_NULL
    dec     dword [rdi + RadixTree.hash_entries]
.ret:
    ret

; ============================================================================
; Public API
; ============================================================================

; ----------------------------------------------------------------------------
; i32 radix_init(RadixTree *tree [rdi], u32 max_nodes [esi], u32 hash_cap [edx],
; void *arena_mem [rcx], KvPool *full_pool [r8], KvPool *swa_pool [r9])
; Arena size required: max_nodes * 132 + hash_cap * 16 bytes.
; Returns 0 on success, -1 on invalid arguments.
; ----------------------------------------------------------------------------
radix_init:
    test    esi, esi
    jz      .bad_arg
    test    edx, edx
    jz      .bad_arg
    ; Verify hash_cap is a power of 2: (hash_cap & (hash_cap - 1)) == 0
    mov     eax, edx
    dec     eax
    test    eax, edx
    jnz     .bad_arg
    ; Require hash_cap >= max_nodes
    cmp     edx, esi
    jb      .bad_arg

    ; Carve arena_mem:
    ; nodes = arena_mem
    ; hash_tbl = nodes + max_nodes * 64
    ; tok_arena = hash_tbl + hash_cap * 16
    ; node_free_stack = tok_arena + max_nodes * 64
    mov     [rdi + RadixTree.nodes], rcx
    mov     r10d, esi                       ; zero-extended max_nodes
    shl     r10, 6                          ; max_nodes * 64
    lea     r11, [rcx + r10]                ; hash_tbl
    mov     [rdi + RadixTree.hash_tbl], r11

    mov     eax, edx                        ; zero-extended hash_cap
    shl     rax, 4                          ; hash_cap * 16
    lea     rcx, [r11 + rax]                ; tok_arena
    mov     [rdi + RadixTree.tok_arena], rcx

    lea     rcx, [rcx + r10]                ; node_free_stack
    mov     [rdi + RadixTree.node_free_stack], rcx

    mov     [rdi + RadixTree.full_pool], r8
    mov     [rdi + RadixTree.swa_pool], r9
    mov     [rdi + RadixTree.max_nodes], esi
    mov     [rdi + RadixTree.hash_cap], edx
    mov     eax, edx
    dec     eax
    mov     [rdi + RadixTree.hash_mask], eax
    mov     [rdi + RadixTree.node_free_top], esi
    mov     dword [rdi + RadixTree.live_nodes], 0
    mov     dword [rdi + RadixTree.lru_head], RADIX_NULL
    mov     dword [rdi + RadixTree.lru_tail], RADIX_NULL
    mov     dword [rdi + RadixTree.lru_count], 0
    mov     qword [rdi + RadixTree.access_step], 0
    mov     dword [rdi + RadixTree.hash_tombstones], 0
    mov     dword [rdi + RadixTree.hash_entries], 0
    mov     qword [rdi + RadixTree.stat_hits], 0
    mov     qword [rdi + RadixTree.stat_lookups], 0
    mov     qword [rdi + RadixTree.stat_evictions], 0
    mov     qword [rdi + RadixTree._pad], 0

    ; Zero hash_tbl (hash_cap * 16 bytes)
    xor     r8d, r8d
.zero_hash:
    mov     r9, r8
    shl     r9, 4
    mov     qword [r11 + r9 + RadixHashSlot.block_hash], 0
    mov     dword [r11 + r9 + RadixHashSlot.parent_idx], RADIX_NULL
    mov     dword [r11 + r9 + RadixHashSlot.node_idx], RADIX_NULL
    inc     r8d
    cmp     r8d, edx
    jb      .zero_hash

    ; Initialize node_free_stack[i] = max_nodes - 1 - i and clear node flags
    mov     r11, [rdi + RadixTree.nodes]
    xor     r8d, r8d
    mov     r9d, esi
    dec     r9d
.init_nodes:
    mov     [rcx + r8*4], r9d
    mov     rax, r8
    shl     rax, 6
    mov     dword [r11 + rax + RadixNode.flags], 0
    mov     dword [r11 + rax + RadixNode.parent_idx], RADIX_NULL
    mov     dword [r11 + rax + RadixNode.pid_full], RADIX_NULL
    mov     dword [r11 + rax + RadixNode.pid_swa], RADIX_NULL
    mov     dword [r11 + rax + RadixNode.ref_cnt], 0
    mov     dword [r11 + rax + RadixNode.child_cnt], 0
%ifdef PLASM_KV_HOST_TIER
    mov     dword [r11 + rax + RN_HOST_SLOT], RADIX_NULL
    mov     dword [r11 + rax + RN_DEV_CHILD], 0
    mov     dword [r11 + rax + RN_SWA_DIST], RADIX_NULL
%endif
    inc     r8d
    dec     r9d
    cmp     r8d, esi
    jb      .init_nodes

    xor     eax, eax
    ret

.bad_arg:
    mov     eax, -1
    ret

; ----------------------------------------------------------------------------
; u32 radix_match_prefix(RadixTree *tree [rdi], const u32 *tokens [rsi],
; u32 n_tokens [edx], u32 *out_full_pages [rcx],
; u32 *out_swa_pages [r8], u32 *out_last_node [r9])
; Zero-copy longest prefix match in 16-token blocks.
; Returns eax = matched_pages.
; ----------------------------------------------------------------------------
radix_match_prefix:
    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 40                         ; 6 pushes (48B) + 40B = 88B -> 16B aligned!
    ; Stack locals:
    ; [rsp + 0x00] = out_full_pages
    ; [rsp + 0x08] = out_swa_pages
    ; [rsp + 0x10] = out_last_node
    ; [rsp + 0x18] = step
    ; [rsp + 0x20] = n_pages (u32)

    mov     [rsp + 0x00], rcx
    mov     [rsp + 0x08], r8
    mov     [rsp + 0x10], r9

    mov     r12, rdi                        ; tree
    mov     r13, rsi                        ; tokens
    shr     edx, KV_PAGE_SHIFT              ; n_pages = n_tokens / 16
    mov     [rsp + 0x20], edx

    mov     eax, edx
    add     [r12 + RadixTree.stat_lookups], rax

    mov     r14d, RADIX_NULL                ; parent_idx
    mov     r15, RADIX_FNV_OFFSET           ; parent_hash
    xor     ebx, ebx                        ; p = 0 (matched_pages)

    test    edx, edx
    jz      .done

    mov     rax, [r12 + RadixTree.access_step]
    inc     rax
    mov     [r12 + RadixTree.access_step], rax
    mov     [rsp + 0x18], rax

.match_loop:
    cmp     ebx, [rsp + 0x20]
    jae     .done

    ; tok_ptr = tokens + p * 64
    mov     rbp, rbx
    shl     rbp, 6
    add     rbp, r13

    ; h = radix_hash_block(parent_hash, tok_ptr)
    mov     rdi, r15
    mov     rsi, rbp
    call    radix_hash_block
    mov     r15, rax                        ; candidate block_hash

    ; node_idx = radix_hash_find(tree, parent_idx, h, tok_ptr)
    mov     rdi, r12
    mov     esi, r14d
    mov     rdx, r15
    mov     rcx, rbp
    call    radix_hash_find
    cmp     eax, RADIX_NULL
    je      .done                           ; prefix mismatch -> stop

%ifdef PLASM_KV_HOST_TIER
    mov     [rsp + 0x24], r14d              ; last matched node (restored if page-in fails)
%endif
    mov     r14d, eax                       ; parent_idx = node_idx
    mov     rcx, rax
    shl     rcx, 6
    add     rcx, [r12 + RadixTree.nodes]    ; rcx = &nodes[node_idx]
%ifdef PLASM_KV_HOST_TIER
    test    dword [rcx + RadixNode.flags], RADIX_NODE_HOST
    jz      .resident
    mov     rdi, r12
    mov     esi, r14d
    call    rt_page_in                      ; fresh device page(s) + queued page-in
    test    eax, eax
    jns     .paged_in
    mov     r14d, [rsp + 0x24]              ; no device page / list full: stop the match here
    jmp     .done
.paged_in:
    mov     rcx, r14
    shl     rcx, 6
    add     rcx, [r12 + RadixTree.nodes]
.resident:
%endif

    ; Write out_full_pages[p] if non-NULL
    mov     rdx, [rsp + 0x00]
    test    rdx, rdx
    jz      .skip_full
    mov     eax, [rcx + RadixNode.pid_full]
    mov     [rdx + rbx*4], eax
.skip_full:

    ; Write out_swa_pages[p] if non-NULL
    mov     rdx, [rsp + 0x08]
    test    rdx, rdx
    jz      .skip_swa
    mov     eax, [rcx + RadixNode.pid_swa]
    mov     [rdx + rbx*4], eax
.skip_swa:

    ; Update last_access_step & touch LRU if leaf is in LRU
    mov     rax, [rsp + 0x18]
    mov     [rcx + RadixNode.last_access_step], rax

    mov     rdi, r12
    mov     esi, r14d
    call    radix_lru_touch

    inc     ebx
    jmp     .match_loop

.done:
%ifdef PLASM_KV_HOST_TIER
    cmp     qword [r12 + RT_TIER], 0        ; guard only with the tier attached
    je      .guard_done
    cmp     qword [r12 + RadixTree.swa_pool], 0
    je      .guard_done
    mov     rdi, r12
    mov     esi, r14d
    mov     edx, ebx
    call    rt_swa_guard                    ; hit -> longest prefix with SWA KV in its window
    mov     ebx, eax
    mov     r14d, edx
.guard_done:
%endif
    add     [r12 + RadixTree.stat_hits], rbx
    mov     rdx, [rsp + 0x10]
    test    rdx, rdx
    jz      .ret
    mov     [rdx], r14d
.ret:
    mov     eax, ebx
    add     rsp, 40
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret

; ----------------------------------------------------------------------------
; i32 radix_insert(RadixTree *tree [rdi], const u32 *tokens [rsi], u32 n_tokens [edx],
; const u32 *full_pages [rcx], const u32 *swa_pages [r8])
; Inserts new 16-token suffix blocks into the RadixTree, retaining physical
; pages in FullKvPool & SwaKvPool, maintaining parent/child counts and LRU.
; Returns eax = leaf_node_id (>= 0), or -1 if n_tokens < 16 or node pool full.
; ----------------------------------------------------------------------------
radix_insert:
    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 56                         ; 6 pushes + 56B = 104B -> 16B aligned!
    ; Stack locals:
    ; [rsp + 0x00] = full_pages
    ; [rsp + 0x08] = swa_pages
    ; [rsp + 0x10] = step
    ; [rsp + 0x18] = n_pages (u32)
    ; [rsp + 0x1C] = new_node_idx (u32)
    ; [rsp + 0x20] = tok_ptr (u64)

    mov     [rsp + 0x00], rcx
    mov     [rsp + 0x08], r8

    mov     r12, rdi                        ; tree
    mov     r13, rsi                        ; tokens
    shr     edx, KV_PAGE_SHIFT              ; n_pages = n_tokens / 16
    test    edx, edx
    jz      .fail
    mov     [rsp + 0x18], edx

    mov     rax, [r12 + RadixTree.access_step]
    inc     rax
    mov     [r12 + RadixTree.access_step], rax
    mov     [rsp + 0x10], rax

    mov     r14d, RADIX_NULL                ; parent_idx
    mov     r15, RADIX_FNV_OFFSET           ; parent_hash
    xor     ebx, ebx                        ; p = 0

.ins_loop:
    cmp     ebx, [rsp + 0x18]
    jae     .done

    ; tok_ptr = tokens + p * 64
    mov     rbp, rbx
    shl     rbp, 6
    add     rbp, r13
    mov     [rsp + 0x20], rbp

    ; h = radix_hash_block(parent_hash, tok_ptr)
    mov     rdi, r15
    mov     rsi, rbp
    call    radix_hash_block
    mov     r15, rax                        ; block_hash

    ; Check if node already exists
    mov     rdi, r12
    mov     esi, r14d
    mov     rdx, r15
    mov     rcx, rbp
    call    radix_hash_find
    cmp     eax, RADIX_NULL
    je      .alloc_new

    ; Existing node -> update access step & touch LRU
    mov     r14d, eax
    mov     rbp, rax
    shl     rbp, 6
    add     rbp, [r12 + RadixTree.nodes]    ; rbp = &nodes[node_idx]
    mov     rax, [rsp + 0x10]
    mov     [rbp + RadixNode.last_access_step], rax
%ifdef PLASM_KV_HOST_TIER
    ; Host-resident node: adopt the caller's freshly computed page (children of a
    ; host node must be host nodes, so a node we may extend has to be on device).
    test    dword [rbp + RadixNode.flags], RADIX_NODE_HOST
    jz      .existing_resident
    mov     rdx, [rsp + 0x00]
    test    rdx, rdx
    jz      .fail
    mov     edx, [rdx + rbx*4]
    cmp     edx, RADIX_NULL
    je      .fail
    mov     rdi, r12
    mov     esi, r14d
    call    rt_adopt
.existing_resident:
%endif

    ; Hybrid SWA refill: if node has pid_swa == RADIX_NULL and caller provides a live swa page
    mov     rdx, [rsp + 0x08]
    test    rdx, rdx
    jz      .existing_touch
    cmp     dword [rbp + RadixNode.pid_swa], RADIX_NULL
    jne     .existing_touch
    mov     esi, [rdx + rbx*4]
    cmp     esi, RADIX_NULL
    je      .existing_touch
    mov     [rbp + RadixNode.pid_swa], esi
    or      dword [rbp + RadixNode.flags], RADIX_NODE_SWA_LIVE
    mov     rdi, [r12 + RadixTree.swa_pool]
    test    rdi, rdi
    jz      .existing_touch
    call    kv_pool_retain

.existing_touch:
    mov     rdi, r12
    mov     esi, r14d
    call    radix_lru_touch

    inc     ebx
    jmp     .ins_loop

.alloc_new:
    ; Pop a free RadixNode index
    mov     eax, [r12 + RadixTree.node_free_top]
    test    eax, eax
%ifdef PLASM_KV_HOST_TIER
    jnz     .have_node
    ; Out of nodes: really drop the host-LRU tail (never on this device path) and retry.
    mov     rcx, [r12 + RT_TIER]
    test    rcx, rcx
    jz      .fail
    mov     eax, [rcx + RadixHostTier.hlru_tail]
    cmp     eax, RADIX_NULL
    je      .fail                           ; out of nodes!
    mov     rdx, [rcx + RadixHostTier.slot_owner]
    mov     esi, [rdx + rax*4]
    mov     rdi, r12
    call    rt_drop_host
    jmp     .alloc_new
.have_node:
%else
    jz      .fail                           ; out of nodes!
%endif
    dec     eax
    mov     [r12 + RadixTree.node_free_top], eax
    mov     rcx, [r12 + RadixTree.node_free_stack]
    mov     edx, [rcx + rax*4]              ; edx = new_node_idx
    mov     [rsp + 0x1C], edx
    inc     dword [r12 + RadixTree.live_nodes]

    ; Initialize RadixNode fields
    mov     rbp, rdx
    shl     rbp, 6
    add     rbp, [r12 + RadixTree.nodes]    ; rbp = &nodes[new_node_idx]

    mov     [rbp + RadixNode.block_hash], r15
    mov     [rbp + RadixNode.parent_idx], r14d

    ; pid_full
    mov     rcx, [rsp + 0x00]
    mov     eax, RADIX_NULL
    test    rcx, rcx
    jz      .set_full
    mov     eax, [rcx + rbx*4]
.set_full:
    mov     [rbp + RadixNode.pid_full], eax

    ; pid_swa
    mov     rcx, [rsp + 0x08]
    mov     eax, RADIX_NULL
    test    rcx, rcx
    jz      .set_swa
    mov     eax, [rcx + rbx*4]
.set_swa:
    mov     [rbp + RadixNode.pid_swa], eax

    mov     dword [rbp + RadixNode.ref_cnt], 0
    mov     dword [rbp + RadixNode.child_cnt], 0
    mov     [rbp + RadixNode.tok_arena_off], edx
    mov     dword [rbp + RadixNode.lru_full_prev], RADIX_NULL
    mov     dword [rbp + RadixNode.lru_full_next], RADIX_NULL
    mov     dword [rbp + RadixNode.lru_swa_prev], RADIX_NULL
    mov     dword [rbp + RadixNode.lru_swa_next], RADIX_NULL
    mov     rcx, [rsp + 0x10]
    mov     [rbp + RadixNode.last_access_step], rcx

    mov     ecx, RADIX_NODE_VALID
    cmp     eax, RADIX_NULL
    je      .set_flags
    or      ecx, RADIX_NODE_SWA_LIVE
.set_flags:
    mov     [rbp + RadixNode.flags], ecx
%ifdef PLASM_KV_HOST_TIER
    mov     dword [rbp + RN_HOST_SLOT], RADIX_NULL
    mov     dword [rbp + RN_DEV_CHILD], 0
    mov     dword [rbp + RN_SWA_DIST], RADIX_NULL
%else
    mov     dword [rbp + RadixNode._pad], 0
%endif

    ; Copy 16 tokens (64 bytes) into tok_arena[new_node_idx]
    mov     rdi, rdx
    shl     rdi, 6
    add     rdi, [r12 + RadixTree.tok_arena]
    mov     rsi, [rsp + 0x20]
    xor     ecx, ecx
.copy_tok:
    mov     rax, [rsi + rcx*8]
    mov     [rdi + rcx*8], rax
    inc     ecx
    cmp     ecx, 8
    jb      .copy_tok

    ; Retain pid_full in full_pool
    mov     esi, [rbp + RadixNode.pid_full]
    cmp     esi, RADIX_NULL
    je      .retain_swa
    mov     rdi, [r12 + RadixTree.full_pool]
    test    rdi, rdi
    jz      .retain_swa
    call    kv_pool_retain

.retain_swa:
    mov     esi, [rbp + RadixNode.pid_swa]
    cmp     esi, RADIX_NULL
    je      .update_parent
    mov     rdi, [r12 + RadixTree.swa_pool]
    test    rdi, rdi
    jz      .update_parent
    call    kv_pool_retain

.update_parent:
    cmp     r14d, RADIX_NULL
    je      .insert_hash
    mov     rax, r14
    shl     rax, 6
    add     rax, [r12 + RadixTree.nodes]
    inc     dword [rax + RadixNode.child_cnt]
%ifdef PLASM_KV_HOST_TIER
    inc     dword [rax + RN_DEV_CHILD]      ; new nodes are device-resident
%endif
    ; Parent is no longer a leaf -> unlink from LRU if present
    mov     rdi, r12
    mov     esi, r14d
    call    radix_lru_unlink

.insert_hash:
    mov     rdi, r12
    mov     esi, r14d                       ; parent_idx
    mov     rdx, r15                        ; block_hash
    mov     ecx, [rsp + 0x1C]               ; new_node_idx
    call    radix_hash_insert

    ; New leaf has ref_cnt == 0 && child_cnt == 0 -> push onto MRU head of LRU
    mov     rdi, r12
    mov     esi, [rsp + 0x1C]
    call    radix_lru_push_head

    mov     r14d, [rsp + 0x1C]              ; parent_idx = new_node_idx
    inc     ebx
    jmp     .ins_loop

.done:
    mov     eax, r14d
    add     rsp, 56
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret

.fail:
    mov     eax, -1
    add     rsp, 56
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret

; ----------------------------------------------------------------------------
; void radix_pin_path(RadixTree *tree [rdi], u32 node_id [esi])
; Walks from node_id up to root, incrementing ref_cnt and unlinking from LRU.
; ----------------------------------------------------------------------------
radix_pin_path:
    cmp     esi, [rdi + RadixTree.max_nodes]
    jae     .ret

    push    rbx
    push    r12
    push    r13

    mov     r12, rdi                        ; tree
    mov     ebx, esi                        ; cur = node_id
    mov     r13, [r12 + RadixTree.access_step]
    inc     r13
    mov     [r12 + RadixTree.access_step], r13

.pin_loop:
    cmp     ebx, RADIX_NULL
    je      .done
    cmp     ebx, [r12 + RadixTree.max_nodes]
    jae     .done

    mov     rax, rbx
    shl     rax, 6
    add     rax, [r12 + RadixTree.nodes]
    inc     dword [rax + RadixNode.ref_cnt]
    mov     [rax + RadixNode.last_access_step], r13

    ; Unlink from LRU if present (only leaves could be in LRU, harmless check)
    test    dword [rax + RadixNode.flags], RADIX_NODE_IN_LRU
    jz      .next_parent
    push    rax
    mov     rdi, r12
    mov     esi, ebx
    call    radix_lru_unlink
    pop     rax

.next_parent:
    mov     ebx, [rax + RadixNode.parent_idx]
    jmp     .pin_loop

.done:
    pop     r13
    pop     r12
    pop     rbx
.ret:
    ret

; ----------------------------------------------------------------------------
; void radix_unpin_path(RadixTree *tree [rdi], u32 node_id [esi])
; Walks from node_id up to root, decrementing ref_cnt; any unpinned leaf
; reaching ref_cnt == 0 && child_cnt == 0 re-enters the LRU list!
; ----------------------------------------------------------------------------
radix_unpin_path:
    cmp     esi, [rdi + RadixTree.max_nodes]
    jae     .ret

    push    rbx
    push    r12

    mov     r12, rdi                        ; tree
    mov     ebx, esi                        ; cur = node_id

.unpin_loop:
    cmp     ebx, RADIX_NULL
    je      .done
    cmp     ebx, [r12 + RadixTree.max_nodes]
    jae     .done

    mov     rax, rbx
    shl     rax, 6
    add     rax, [r12 + RadixTree.nodes]

    mov     ecx, [rax + RadixNode.ref_cnt]
    test    ecx, ecx
    jz      .next_parent
    dec     ecx
    mov     [rax + RadixNode.ref_cnt], ecx
    test    ecx, ecx
    jnz     .next_parent

    ; ref_cnt reached 0 -> if leaf (child_cnt == 0) and not PINNED_SYS, push to LRU
%ifdef PLASM_KV_HOST_TIER
    cmp     dword [rax + RN_DEV_CHILD], 0   ; device leaf (host children do not count)
%else
    cmp     dword [rax + RadixNode.child_cnt], 0
%endif
    jne     .next_parent
    test    dword [rax + RadixNode.flags], RADIX_NODE_PINNED_SYS
    jnz     .next_parent

    push    rax
    mov     rdi, r12
    mov     esi, ebx
    call    radix_lru_push_head
    pop     rax

.next_parent:
    mov     ebx, [rax + RadixNode.parent_idx]
    jmp     .unpin_loop

.done:
    pop     r12
    pop     rbx
.ret:
    ret

; ----------------------------------------------------------------------------
; u32 radix_evict_lru(RadixTree *tree [rdi], u32 need_full_pages [esi],
; u32 need_swa_pages [edx])
; Evicts unpinned LRU leaves from lru_tail recursively up to parents when
; child_cnt reaches 0, releasing Full & SWA pages back to their KvPools,
; until full_pool.free_top >= need_full_pages AND
; (swa_pool == NULL || swa_pool.free_top >= need_swa_pages),
; or no evictable leaves remain.
; Returns eax = number of evicted nodes.
; ----------------------------------------------------------------------------
radix_evict_lru:
    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 8                          ; 6 pushes + 8B -> 16B aligned!

    mov     r12, rdi                        ; tree
    mov     r13d, esi                       ; need_full_pages
    mov     r14d, edx                       ; need_swa_pages
    xor     r15d, r15d                      ; evicted_nodes = 0
%ifdef PLASM_KV_HOST_TIER
    mov     dword [rsp], 0                  ; busy skips (bounded by lru_count)
%endif

.evict_loop:
    ; Check if full_pool has enough free pages
    mov     rax, [r12 + RadixTree.full_pool]
    test    rax, rax
    jz      .check_swa
    cmp     [rax + KvPool.free_top], r13d
    jb      .do_evict

.check_swa:
    mov     rax, [r12 + RadixTree.swa_pool]
    test    rax, rax
    jz      .done                           ; both satisfied!
    cmp     [rax + KvPool.free_top], r14d
    jae     .done                           ; both satisfied!

.do_evict:
    mov     ebx, [r12 + RadixTree.lru_tail] ; u = lru_tail
    cmp     ebx, RADIX_NULL
    je      .done                           ; no evictable unpinned leaves left

%ifdef PLASM_KV_HOST_TIER
    cmp     qword [r12 + RT_TIER], 0
    je      .drop_device                    ; tier detached: original behaviour
    mov     rdi, r12
    mov     esi, ebx
    call    rt_page_out                     ; eax: 0 = paged out, 1 = drop u, 2 = busy, -1 = stop
    test    eax, eax
    js      .done
    jz      .paged_out
    cmp     eax, 2
    jne     .drop_leaf_only
    ; busy: an active request still holds u's page (evicting frees nothing) -> MRU, bounded
    mov     eax, [rsp]
    inc     eax
    mov     [rsp], eax
    cmp     eax, [r12 + RadixTree.lru_count]
    ja      .done
    mov     rdi, r12
    mov     esi, ebx
    call    radix_lru_touch
    jmp     .evict_loop
.paged_out:
    inc     r15d
    jmp     .evict_loop
.drop_leaf_only:
    ; Cannot page out: really drop u, but only if it has no (host) children.
    mov     rax, rbx
    shl     rax, 6
    add     rax, [r12 + RadixTree.nodes]
    cmp     dword [rax + RadixNode.child_cnt], 0
    jne     .done
.drop_device:
%endif
    ; 1. Unlink u from LRU
    mov     rdi, r12
    mov     esi, ebx
    call    radix_lru_unlink

    ; rbp = &nodes[u]
    mov     rbp, rbx
    shl     rbp, 6
    add     rbp, [r12 + RadixTree.nodes]

    ; 2. Remove u from open-addressed hash table
    mov     rdi, r12
    mov     esi, [rbp + RadixNode.parent_idx]
    mov     rdx, [rbp + RadixNode.block_hash]
    mov     ecx, ebx
    call    radix_hash_delete

    ; 3. Release pid_full
    mov     esi, [rbp + RadixNode.pid_full]
    cmp     esi, RADIX_NULL
    je      .rel_swa
    mov     rdi, [r12 + RadixTree.full_pool]
    test    rdi, rdi
    jz      .rel_swa
    call    kv_pool_release

.rel_swa:
    ; 4. Release pid_swa
    mov     esi, [rbp + RadixNode.pid_swa]
    cmp     esi, RADIX_NULL
    je      .free_node
    mov     rdi, [r12 + RadixTree.swa_pool]
    test    rdi, rdi
    jz      .free_node
    call    kv_pool_release

.free_node:
    ; 5. Save parent_idx, reset node, return to node_free_stack
    mov     ecx, [rbp + RadixNode.parent_idx]
    mov     dword [rbp + RadixNode.flags], 0
    mov     dword [rbp + RadixNode.parent_idx], RADIX_NULL
    mov     dword [rbp + RadixNode.pid_full], RADIX_NULL
    mov     dword [rbp + RadixNode.pid_swa], RADIX_NULL
    mov     dword [rbp + RadixNode.ref_cnt], 0
    mov     dword [rbp + RadixNode.child_cnt], 0
%ifdef PLASM_KV_HOST_TIER
    mov     dword [rbp + RN_HOST_SLOT], RADIX_NULL
    mov     dword [rbp + RN_DEV_CHILD], 0
%endif

    mov     eax, [r12 + RadixTree.node_free_top]
    mov     rdx, [r12 + RadixTree.node_free_stack]
    mov     [rdx + rax*4], ebx
    inc     eax
    mov     [r12 + RadixTree.node_free_top], eax
    dec     dword [r12 + RadixTree.live_nodes]
    inc     qword [r12 + RadixTree.stat_evictions]
    inc     r15d

    ; 6. Decrement parent's child_cnt; if parent becomes unpinned leaf, push to LRU
    cmp     ecx, RADIX_NULL
    je      .evict_loop

    mov     rax, rcx
    shl     rax, 6
    add     rax, [r12 + RadixTree.nodes]
%ifdef PLASM_KV_HOST_TIER
    dec     dword [rax + RadixNode.child_cnt]
    dec     dword [rax + RN_DEV_CHILD]
    jnz     .evict_loop                     ; parent still has device children
%else
    dec     dword [rax + RadixNode.child_cnt]
    jnz     .evict_loop                     ; parent still has other children
%endif

    cmp     dword [rax + RadixNode.ref_cnt], 0
    jne     .evict_loop                     ; parent is pinned!
    test    dword [rax + RadixNode.flags], RADIX_NODE_PINNED_SYS
    jnz     .evict_loop                     ; permanently pinned!

    mov     rdi, r12
    mov     esi, ecx
    call    radix_lru_push_head
    jmp     .evict_loop

.done:
    mov     eax, r15d
    add     rsp, 8
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret

%ifdef PLASM_KV_HOST_TIER
%define RT_SWA_W ((KV_SWA_WINDOW_DEFAULT + KV_PAGE_SIZE - 1) / KV_PAGE_SIZE)
; ============================================================================
; Host-DRAM KV tier (PLASM_KV_HOST_TIER). Internal helpers preserve rbx, rbp,
; r12-r15 (System V) and may clobber rax, rcx, rdx, rsi, rdi, r8-r11.
; ============================================================================

; ----------------------------------------------------------------------------
; void rt_hlru_add(RadixTree *tree [rdi], u32 node [esi])
; Pushes the node's host slot on the host-LRU MRU head (no-op if IN_HLRU).
; ----------------------------------------------------------------------------
rt_hlru_add:
    mov     r8, [rdi + RadixTree.nodes]
    mov     eax, esi
    shl     rax, 6
    add     r8, rax                         ; r8 = &nodes[node]
    test    dword [r8 + RadixNode.flags], RADIX_NODE_IN_HLRU | RADIX_NODE_XFER_PEND
    jnz     .ret                            ; listed already / protected (page-in in progress)
    or      dword [r8 + RadixNode.flags], RADIX_NODE_IN_HLRU
    mov     r9, [rdi + RT_TIER]
    mov     eax, [r8 + RN_HOST_SLOT]        ; slot
    mov     r10, [r9 + RadixHostTier.slot_prev]
    mov     r11, [r9 + RadixHostTier.slot_next]
    mov     dword [r10 + rax*4], RADIX_NULL
    mov     ecx, [r9 + RadixHostTier.hlru_head]
    mov     [r11 + rax*4], ecx
    cmp     ecx, RADIX_NULL
    je      .was_empty
    mov     [r10 + rcx*4], eax
    jmp     .finish
.was_empty:
    mov     [r9 + RadixHostTier.hlru_tail], eax
.finish:
    mov     [r9 + RadixHostTier.hlru_head], eax
    inc     dword [r9 + RadixHostTier.hlru_count]
.ret:
    ret

; ----------------------------------------------------------------------------
; void rt_hlru_del(RadixTree *tree [rdi], u32 node [esi])
; Unlinks the node's host slot from the host LRU (no-op if not IN_HLRU).
; ----------------------------------------------------------------------------
rt_hlru_del:
    mov     r8, [rdi + RadixTree.nodes]
    mov     eax, esi
    shl     rax, 6
    add     r8, rax
    test    dword [r8 + RadixNode.flags], RADIX_NODE_IN_HLRU
    jz      .ret
    and     dword [r8 + RadixNode.flags], ~RADIX_NODE_IN_HLRU
    mov     r9, [rdi + RT_TIER]
    mov     eax, [r8 + RN_HOST_SLOT]
    mov     r10, [r9 + RadixHostTier.slot_prev]
    mov     r11, [r9 + RadixHostTier.slot_next]
    mov     ecx, [r10 + rax*4]              ; prev
    mov     edx, [r11 + rax*4]              ; next
    cmp     ecx, RADIX_NULL
    je      .unlink_head
    mov     [r11 + rcx*4], edx
    jmp     .check_next
.unlink_head:
    mov     [r9 + RadixHostTier.hlru_head], edx
.check_next:
    cmp     edx, RADIX_NULL
    je      .unlink_tail
    mov     [r10 + rdx*4], ecx
    jmp     .finish
.unlink_tail:
    mov     [r9 + RadixHostTier.hlru_tail], ecx
.finish:
    mov     dword [r10 + rax*4], RADIX_NULL
    mov     dword [r11 + rax*4], RADIX_NULL
    dec     dword [r9 + RadixHostTier.hlru_count]
.ret:
    ret

; ----------------------------------------------------------------------------
; void rt_slot_release(RadixHostTier *tier [rdi], u32 slot [esi])
; Clobbers rax, rcx
; ----------------------------------------------------------------------------
rt_slot_release:
    mov     rcx, [rdi + RadixHostTier.slot_owner]
    mov     dword [rcx + rsi*4], RADIX_NULL
    mov     eax, [rdi + RadixHostTier.free_top]
    mov     rcx, [rdi + RadixHostTier.slot_free_stack]
    mov     [rcx + rax*4], esi
    inc     eax
    mov     [rdi + RadixHostTier.free_top], eax
    ret

; ----------------------------------------------------------------------------
; void rt_cancel_out(RadixTree *tree [rdi], u32 node [esi])
; The node's host slot is about to be freed (drop / adopt) while its page-out
; is still queued: neutralize that entry (both pages RADIX_NULL: the copy
; kernel skips every layer) so a later page-out of the same flush that reuses
; the slot is the only writer (pairs of one dispatch run concurrently).
; Linear in n_out; only reached for nodes with RADIX_NODE_OUT_PEND.
; Clobbers rax, rcx, rdx, r8, r9.
; ----------------------------------------------------------------------------
rt_cancel_out:
    mov     r8, [rdi + RadixTree.nodes]
    mov     eax, esi
    shl     rax, 6
    add     r8, rax
    test    dword [r8 + RadixNode.flags], RADIX_NODE_OUT_PEND
    jz      .ret
    and     dword [r8 + RadixNode.flags], ~RADIX_NODE_OUT_PEND
    mov     r9, [rdi + RT_TIER]
    mov     rdx, [r9 + RadixHostTier.out_list]
    mov     ecx, [r9 + RadixHostTier.n_out]
.lp:
    test    ecx, ecx
    jz      .ret
    cmp     [rdx + KvXfer.node], esi
    jne     .next
    mov     dword [rdx + KvXfer.dev_full], RADIX_NULL
    mov     dword [rdx + KvXfer.dev_swa], RADIX_NULL
    mov     dword [rdx + KvXfer.node], RADIX_NULL
.next:
    add     rdx, KvXfer_size
    dec     ecx
    jmp     .lp
.ret:
    ret

; ----------------------------------------------------------------------------
; void rt_drop_host(RadixTree *tree [rdi], u32 node [esi])
; Really drops a host node with child_cnt == 0: hash delete, slot + node freed.
; A parent left childless joins the host LRU if it is a host node (a device
; parent is already a device leaf: dev_child_cnt is unaffected).
; ----------------------------------------------------------------------------
rt_drop_host:
    push    rbx
    push    r12
    push    r13
    mov     r12, rdi
    mov     ebx, esi
    mov     r13, rbx
    shl     r13, 6
    add     r13, [r12 + RadixTree.nodes]    ; r13 = &nodes[node]

    call    rt_hlru_del
    mov     rdi, r12
    mov     esi, ebx
    call    rt_cancel_out

    mov     rdi, r12
    mov     esi, [r13 + RadixNode.parent_idx]
    mov     rdx, [r13 + RadixNode.block_hash]
    mov     ecx, ebx
    call    radix_hash_delete

    mov     rdi, [r12 + RT_TIER]
    mov     esi, [r13 + RN_HOST_SLOT]
    call    rt_slot_release
    inc     qword [rdi + RadixHostTier.stat_host_drops]

    mov     ecx, [r13 + RadixNode.parent_idx]
    mov     dword [r13 + RadixNode.flags], 0
    mov     dword [r13 + RadixNode.parent_idx], RADIX_NULL
    mov     dword [r13 + RadixNode.pid_full], RADIX_NULL
    mov     dword [r13 + RadixNode.pid_swa], RADIX_NULL
    mov     dword [r13 + RadixNode.ref_cnt], 0
    mov     dword [r13 + RadixNode.child_cnt], 0
    mov     dword [r13 + RN_HOST_SLOT], RADIX_NULL
    mov     dword [r13 + RN_DEV_CHILD], 0

    mov     eax, [r12 + RadixTree.node_free_top]
    mov     rdx, [r12 + RadixTree.node_free_stack]
    mov     [rdx + rax*4], ebx
    inc     eax
    mov     [r12 + RadixTree.node_free_top], eax
    dec     dword [r12 + RadixTree.live_nodes]

    cmp     ecx, RADIX_NULL
    je      .ret
    mov     rax, rcx
    shl     rax, 6
    add     rax, [r12 + RadixTree.nodes]
    dec     dword [rax + RadixNode.child_cnt]
    jnz     .ret
    test    dword [rax + RadixNode.flags], RADIX_NODE_HOST
    jz      .ret
    mov     rdi, r12
    mov     esi, ecx
    call    rt_hlru_add
.ret:
    pop     r13
    pop     r12
    pop     rbx
    ret

; ----------------------------------------------------------------------------
; u32 rt_slot_acquire(RadixTree *tree [rdi]) -> eax = slot or RADIX_NULL
; Pops a free host slot; when none is free, really drops host-LRU tail nodes.
; ----------------------------------------------------------------------------
rt_slot_acquire:
    push    rbx
    mov     rbx, rdi
.try:
    mov     r9, [rbx + RT_TIER]
    mov     eax, [r9 + RadixHostTier.free_top]
    test    eax, eax
    jz      .reclaim
    dec     eax
    mov     [r9 + RadixHostTier.free_top], eax
    mov     rcx, [r9 + RadixHostTier.slot_free_stack]
    mov     eax, [rcx + rax*4]
    pop     rbx
    ret
.reclaim:
    mov     eax, [r9 + RadixHostTier.hlru_tail]
    cmp     eax, RADIX_NULL
    je      .none
    mov     rcx, [r9 + RadixHostTier.slot_owner]
    mov     esi, [rcx + rax*4]
    mov     rdi, rbx
    call    rt_drop_host
    jmp     .try
.none:
    mov     eax, RADIX_NULL
    pop     rbx
    ret

; ----------------------------------------------------------------------------
; i32 rt_page_out(RadixTree *tree [rdi], u32 node [esi])
; node = device-LRU tail (ref_cnt == 0, dev_child_cnt == 0). Moves its KV to a
; host slot: queues KvXfer{pid_full, pid_swa, slot, node} on out_list, releases
; the device pages, marks the node HOST. Returns 0 = paged out, 1 = caller
; should really drop it (no slot / out_list full), 2 = busy (an active request
; still holds pid_full: paging out would free nothing; caller moves it to MRU),
; -1 = stop evicting (a page-in into this node is still queued).
; ----------------------------------------------------------------------------
rt_page_out:
    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    sub     rsp, 16                         ; [rsp] = dist
    mov     r12, rdi
    mov     ebx, esi
    mov     rbp, rbx
    shl     rbp, 6
    add     rbp, [r12 + RadixTree.nodes]    ; rbp = &nodes[node]
    mov     r13, [r12 + RT_TIER]

    test    dword [rbp + RadixNode.flags], RADIX_NODE_XFER_PEND
    jnz     .stop
    ; busy: full page also held by an active request (ref_cnt > 1) -> nothing to gain
    mov     esi, [rbp + RadixNode.pid_full]
    cmp     esi, RADIX_NULL
    je      .not_busy
    mov     rdi, [r12 + RadixTree.full_pool]
    test    rdi, rdi
    jz      .not_busy
    cmp     esi, [rdi + KvPool.num_pages]
    jae     .not_busy
    mov     rax, [rdi + KvPool.ref_cnt]
    cmp     word [rax + rsi*2], 1
    ja      .busy
.not_busy:
    mov     eax, [r13 + RadixHostTier.n_out]
    cmp     eax, [r13 + RadixHostTier.max_xfer]
    jae     .refuse
    mov     rdi, r12
    call    rt_slot_acquire                 ; may drop host-LRU nodes (never this one)
    cmp     eax, RADIX_NULL
    je      .refuse
    mov     r14d, eax

    mov     rdi, r12
    mov     esi, ebx
    call    radix_lru_unlink

    ; SWA layers only read the last W pages before a match end. With
    ; -DRT_SWA_DROP_FAR the SWA copy is kept only within W pages of a leaf /
    ; branch point below (dist < W) and dropped elsewhere (fewer bytes per
    ; page-out; rt_swa_guard keeps matches ending in such a region correct).
    ; Default keeps it: measured (Ergo window 512, AgentX-like sessions) the drop
    ; saves ~22% of page-out bytes but costs 10 points of radix hit rate.
    xor     eax, eax                        ; dist = 0 (leaf or branch point)
    cmp     dword [rbp + RadixNode.child_cnt], 1
    jne     .have_dist
    mov     eax, [rbp + RN_SWA_DIST]        ; pass-through: from its paged-out child
.have_dist:
    mov     [rsp], eax
%ifndef RT_SWA_DROP_FAR
    jmp     .swa_keep                       ; default: always keep the SWA copy (A/B in KV_TIER.md)
%endif
    cmp     eax, RT_SWA_W
    jb      .swa_keep
    mov     esi, [rbp + RadixNode.pid_swa]
    cmp     esi, RADIX_NULL
    je      .swa_keep
    mov     dword [rbp + RadixNode.pid_swa], RADIX_NULL
    mov     rdi, [r12 + RadixTree.swa_pool]
    test    rdi, rdi
    jz      .swa_keep
    call    kv_pool_release
.swa_keep:
    ; parent.swa_dist = min(parent.swa_dist, dist + 1) (saturating)
    mov     eax, [rsp]
    cmp     eax, RADIX_NULL
    je      .dist_parent_done
    inc     eax
    mov     ecx, [rbp + RadixNode.parent_idx]
    cmp     ecx, RADIX_NULL
    je      .dist_parent_done
    shl     rcx, 6
    add     rcx, [r12 + RadixTree.nodes]
    cmp     eax, [rcx + RN_SWA_DIST]
    jae     .dist_parent_done
    mov     [rcx + RN_SWA_DIST], eax
.dist_parent_done:

    mov     eax, [r13 + RadixHostTier.n_out]
    lea     ecx, [eax + 1]
    mov     [r13 + RadixHostTier.n_out], ecx
    shl     rax, 4
    add     rax, [r13 + RadixHostTier.out_list]
    mov     ecx, [rbp + RadixNode.pid_full]
    mov     [rax + KvXfer.dev_full], ecx
    mov     ecx, [rbp + RadixNode.pid_swa]
    mov     [rax + KvXfer.dev_swa], ecx
    mov     [rax + KvXfer.host_slot], r14d
    mov     [rax + KvXfer.node], ebx

    mov     rcx, [r13 + RadixHostTier.slot_owner]
    mov     [rcx + r14*4], ebx
    mov     [rbp + RN_HOST_SLOT], r14d

    mov     eax, [rbp + RadixNode.flags]
    and     eax, ~(RADIX_NODE_SWA_LIVE | RADIX_NODE_HOST_SWA)
    or      eax, RADIX_NODE_HOST | RADIX_NODE_OUT_PEND
    cmp     dword [rbp + RadixNode.pid_swa], RADIX_NULL
    je      .set_flags
    or      eax, RADIX_NODE_HOST_SWA
.set_flags:
    mov     [rbp + RadixNode.flags], eax

    mov     esi, [rbp + RadixNode.pid_full]
    cmp     esi, RADIX_NULL
    je      .rel_swa
    mov     rdi, [r12 + RadixTree.full_pool]
    test    rdi, rdi
    jz      .rel_swa
    call    kv_pool_release
.rel_swa:
    mov     esi, [rbp + RadixNode.pid_swa]
    cmp     esi, RADIX_NULL
    je      .rel_done
    mov     rdi, [r12 + RadixTree.swa_pool]
    test    rdi, rdi
    jz      .rel_done
    call    kv_pool_release
.rel_done:
    mov     dword [rbp + RadixNode.pid_full], RADIX_NULL
    mov     dword [rbp + RadixNode.pid_swa], RADIX_NULL
    inc     qword [r13 + RadixHostTier.stat_pageouts]
    inc     qword [r12 + RadixTree.stat_evictions]

    cmp     dword [rbp + RadixNode.child_cnt], 0
    jne     .parent
    mov     rdi, r12
    mov     esi, ebx
    call    rt_hlru_add
.parent:
    mov     ecx, [rbp + RadixNode.parent_idx]
    cmp     ecx, RADIX_NULL
    je      .ok
    mov     rax, rcx
    shl     rax, 6
    add     rax, [r12 + RadixTree.nodes]
    dec     dword [rax + RN_DEV_CHILD]
    jnz     .ok
    cmp     dword [rax + RadixNode.ref_cnt], 0
    jne     .ok
    test    dword [rax + RadixNode.flags], RADIX_NODE_PINNED_SYS
    jnz     .ok
    mov     rdi, r12
    mov     esi, ecx
    call    radix_lru_push_head
.ok:
    xor     eax, eax
    jmp     .ret
.refuse:
    inc     qword [r13 + RadixHostTier.stat_xfer_full]
    mov     eax, 1
    jmp     .ret
.busy:
    mov     eax, 2
    jmp     .ret
.stop:
    mov     eax, -1
.ret:
    add     rsp, 16
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret

; ----------------------------------------------------------------------------
; i32 rt_page_in(RadixTree *tree [rdi], u32 node [esi])
; node is HOST. Allocates a fresh full page (and an SWA page if the host copy
; has one) WITHOUT evicting, queues KvXfer{dev_full, dev_swa, slot, node} on
; in_list, makes the node device-resident with XFER_PEND set. The host slot is
; freed by radix_tier_xfer_done (so no page-out of this step can reuse it).
; Returns 0, or -1 if no free device page / in_list full (node unchanged).
; ----------------------------------------------------------------------------
rt_page_in:
    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 8
    mov     r12, rdi
    mov     ebx, esi
    mov     rbp, rbx
    shl     rbp, 6
    add     rbp, [r12 + RadixTree.nodes]
    mov     r13, [r12 + RT_TIER]

    mov     eax, [r13 + RadixHostTier.n_in]
    cmp     eax, [r13 + RadixHostTier.max_xfer]
    jae     .fail
    mov     rdi, [r12 + RadixTree.full_pool]
    test    rdi, rdi
    jz      .fail
    call    kv_pool_alloc
    test    eax, eax
    jns     .got_full
    mov     rdi, r12
    mov     esi, ebx
    call    rt_make_room                    ; evict (page out) one node, matched path pinned
    test    eax, eax
    jnz     .fail
    mov     rdi, [r12 + RadixTree.full_pool]
    call    kv_pool_alloc
    test    eax, eax
    js      .fail
.got_full:
    mov     r14d, eax
    mov     r15d, RADIX_NULL
    test    dword [rbp + RadixNode.flags], RADIX_NODE_HOST_SWA
    jz      .queue
    mov     rdi, [r12 + RadixTree.swa_pool]
    test    rdi, rdi
    jz      .queue
    call    kv_pool_alloc
    test    eax, eax
    jns     .got_swa
    mov     rdi, r12
    mov     esi, ebx
    call    rt_make_room
    test    eax, eax
    jnz     .fail_rel_full
    mov     rdi, [r12 + RadixTree.swa_pool]
    call    kv_pool_alloc
    test    eax, eax
    jns     .got_swa
.fail_rel_full:
    mov     rdi, [r12 + RadixTree.full_pool]
    mov     esi, r14d
    call    kv_pool_release
    jmp     .fail
.got_swa:
    mov     r15d, eax
.queue:
    mov     eax, [r13 + RadixHostTier.n_in]
    lea     ecx, [eax + 1]
    mov     [r13 + RadixHostTier.n_in], ecx
    shl     rax, 4
    add     rax, [r13 + RadixHostTier.in_list]
    mov     [rax + KvXfer.dev_full], r14d
    mov     [rax + KvXfer.dev_swa], r15d
    mov     ecx, [rbp + RN_HOST_SLOT]
    mov     [rax + KvXfer.host_slot], ecx
    mov     [rax + KvXfer.node], ebx

    mov     rdi, r12
    mov     esi, ebx
    call    rt_hlru_del

    mov     [rbp + RadixNode.pid_full], r14d
    mov     [rbp + RadixNode.pid_swa], r15d
    mov     dword [rbp + RN_HOST_SLOT], RADIX_NULL
    mov     eax, [rbp + RadixNode.flags]
    and     eax, ~(RADIX_NODE_HOST | RADIX_NODE_HOST_SWA | RADIX_NODE_SWA_LIVE)
    or      eax, RADIX_NODE_XFER_PEND
    cmp     r15d, RADIX_NULL
    je      .set_flags
    or      eax, RADIX_NODE_SWA_LIVE
.set_flags:
    mov     [rbp + RadixNode.flags], eax

    mov     ecx, [rbp + RadixNode.parent_idx]
    cmp     ecx, RADIX_NULL
    je      .self
    mov     rax, rcx
    shl     rax, 6
    add     rax, [r12 + RadixTree.nodes]
    inc     dword [rax + RN_DEV_CHILD]
    mov     rdi, r12
    mov     esi, ecx
    call    radix_lru_unlink                ; parent is no longer a device leaf
.self:
    cmp     dword [rbp + RN_DEV_CHILD], 0
    jne     .ok
    cmp     dword [rbp + RadixNode.ref_cnt], 0
    jne     .ok
    test    dword [rbp + RadixNode.flags], RADIX_NODE_PINNED_SYS
    jnz     .ok
    mov     rdi, r12
    mov     esi, ebx
    call    radix_lru_push_head
.ok:
    inc     qword [r13 + RadixHostTier.stat_pageins]
    xor     eax, eax
    jmp     .ret
.fail:
    inc     qword [r13 + RadixHostTier.stat_xfer_full]
    mov     eax, -1
.ret:
    add     rsp, 8
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret

; ----------------------------------------------------------------------------
; i32 rt_make_room(RadixTree *tree [rdi], u32 node [esi])
; node is HOST and about to be paged in but a pool is empty. Pins the matched
; path above it (its parent chain), protects the node itself from the host-LRU
; drop (XFER_PEND, out of the host LRU), runs radix_evict_lru(1, 1) (pages one
; node out; its device page is read by the page-out before the page-in that
; reuses it), then undoes the protection. Returns 0 if something was evicted.
; ----------------------------------------------------------------------------
rt_make_room:
    push    rbx
    push    rbp
    push    r12
    push    r13
    sub     rsp, 8
    mov     r12, rdi
    mov     ebx, esi
    mov     rbp, rbx
    shl     rbp, 6
    add     rbp, [r12 + RadixTree.nodes]
    call    rt_hlru_del
    or      dword [rbp + RadixNode.flags], RADIX_NODE_XFER_PEND
    mov     esi, [rbp + RadixNode.parent_idx]
    cmp     esi, RADIX_NULL
    je      .evict
    mov     rdi, r12
    call    radix_pin_path
.evict:
    mov     rdi, r12
    mov     esi, 1
    mov     edx, 1
    call    radix_evict_lru
    mov     r13d, eax
    mov     esi, [rbp + RadixNode.parent_idx]
    cmp     esi, RADIX_NULL
    je      .unprotect
    mov     rdi, r12
    call    radix_unpin_path
.unprotect:
    and     dword [rbp + RadixNode.flags], ~RADIX_NODE_XFER_PEND
    cmp     dword [rbp + RadixNode.child_cnt], 0
    jne     .ret
    mov     rdi, r12
    mov     esi, ebx
    call    rt_hlru_add
.ret:
    xor     eax, eax
    test    r13d, r13d
    jnz     .out
    mov     eax, -1
.out:
    add     rsp, 8
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret

; ----------------------------------------------------------------------------
; void rt_adopt(RadixTree *tree [rdi], u32 node [esi], u32 full_page [edx])
; radix_insert met an existing HOST node: take the caller's (freshly computed)
; full page instead (retained for the tree), free the host slot now (a HOST
; node never has a queued page-in), node becomes a device node. pid_swa is left
; RADIX_NULL so radix_insert's SWA refill retains the caller's SWA page.
; ----------------------------------------------------------------------------
rt_adopt:
    push    rbx
    push    rbp
    push    r12
    push    r13
    sub     rsp, 8
    mov     r12, rdi
    mov     ebx, esi
    mov     r13d, edx
    mov     rbp, rbx
    shl     rbp, 6
    add     rbp, [r12 + RadixTree.nodes]

    call    rt_hlru_del
    mov     rdi, r12
    mov     esi, ebx
    call    rt_cancel_out
    mov     rdi, [r12 + RT_TIER]
    mov     esi, [rbp + RN_HOST_SLOT]
    call    rt_slot_release
    inc     qword [rdi + RadixHostTier.stat_adopts]
    mov     dword [rbp + RN_HOST_SLOT], RADIX_NULL
    and     dword [rbp + RadixNode.flags], ~(RADIX_NODE_HOST | RADIX_NODE_HOST_SWA | RADIX_NODE_SWA_LIVE)
    mov     [rbp + RadixNode.pid_full], r13d
    mov     dword [rbp + RadixNode.pid_swa], RADIX_NULL
    mov     rdi, [r12 + RadixTree.full_pool]
    test    rdi, rdi
    jz      .parent
    mov     esi, r13d
    call    kv_pool_retain
.parent:
    mov     ecx, [rbp + RadixNode.parent_idx]
    cmp     ecx, RADIX_NULL
    je      .self
    mov     rax, rcx
    shl     rax, 6
    add     rax, [r12 + RadixTree.nodes]
    inc     dword [rax + RN_DEV_CHILD]
    mov     rdi, r12
    mov     esi, ecx
    call    radix_lru_unlink
.self:
    cmp     dword [rbp + RN_DEV_CHILD], 0
    jne     .ret
    cmp     dword [rbp + RadixNode.ref_cnt], 0
    jne     .ret
    test    dword [rbp + RadixNode.flags], RADIX_NODE_PINNED_SYS
    jnz     .ret
    mov     rdi, r12
    mov     esi, ebx
    call    radix_lru_push_head
.ret:
    add     rsp, 8
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret

; ----------------------------------------------------------------------------
; (u32 h [eax], u32 last [edx]) rt_swa_guard(RadixTree *tree [rdi], u32 last [esi], u32 hit [edx])
; SWA hit guard. A request resuming at token h*16 has its SWA layers read the
; pages [h - W, h), W = ceil(KV_SWA_WINDOW_DEFAULT / 16). Nodes committed after
; kv_hybrid_evict_swa_window carry pid_swa == RADIX_NULL, so a match that ends
; earlier than the committing request did (tail evicted, shorter prompt) can
; have SWA holes in its window (a pre-existing serving-core issue). Returns the
; largest h <= hit whose window is hole-free and the node at index h-1
; (RADIX_NULL if h == 0). A node has SWA KV iff pid_swa != RADIX_NULL (device)
; or RADIX_NODE_HOST_SWA (host). Clobbers rax, rcx, rdx, rsi, r8-r10.
; ----------------------------------------------------------------------------
rt_swa_guard:
    mov     r8, [rdi + RadixTree.nodes]
    mov     eax, edx                        ; h = hit
    mov     r9d, esi                        ; result last
    mov     ecx, edx
    dec     ecx                             ; i = hit - 1 (signed)
    mov     r10d, esi                       ; u = last
.lp:
    cmp     r10d, RADIX_NULL
    je      .out
    mov     edx, eax
    sub     edx, RT_SWA_W                   ; h - W (signed)
    cmp     ecx, edx
    jl      .out                            ; window of h fully checked
    mov     rdx, r10
    shl     rdx, 6
    add     rdx, r8                         ; &nodes[u]
    mov     esi, [rdx + RadixNode.flags]
    test    esi, RADIX_NODE_HOST
    jz      .dev
    test    esi, RADIX_NODE_HOST_SWA
    jnz     .ok
    jmp     .hole
.dev:
    cmp     dword [rdx + RadixNode.pid_swa], RADIX_NULL
    jne     .ok
.hole:
    mov     eax, ecx                        ; h = i
    mov     r9d, [rdx + RadixNode.parent_idx]
.ok:
    mov     r10d, [rdx + RadixNode.parent_idx]
    dec     ecx
    jmp     .lp
.out:
    mov     edx, r9d
    test    eax, eax
    jnz     .ret
    mov     edx, RADIX_NULL
.ret:
    ret

; ----------------------------------------------------------------------------
; i32 radix_tier_init(RadixHostTier *tier [rdi], u32 n_slots [esi],
;                     u32 max_xfer [edx], void *arena [rcx])
; Arena bytes: n_slots * 16 + max_xfer * 32. Returns 0, or -1 if max_xfer == 0.
; n_slots may be 0 (tier then never pages out: eviction drops as before).
; ----------------------------------------------------------------------------
radix_tier_init:
    test    edx, edx
    jz      .bad
    mov     eax, esi
    shl     rax, 2                          ; n_slots * 4
    mov     [rdi + RadixHostTier.slot_free_stack], rcx
    lea     r8, [rcx + rax]
    mov     [rdi + RadixHostTier.slot_owner], r8
    lea     r9, [r8 + rax]
    mov     [rdi + RadixHostTier.slot_prev], r9
    lea     r10, [r9 + rax]
    mov     [rdi + RadixHostTier.slot_next], r10
    lea     r11, [r10 + rax]
    mov     [rdi + RadixHostTier.out_list], r11
    mov     eax, edx
    shl     rax, 4
    add     rax, r11
    mov     [rdi + RadixHostTier.in_list], rax
    mov     [rdi + RadixHostTier.n_slots], esi
    mov     [rdi + RadixHostTier.free_top], esi
    mov     dword [rdi + RadixHostTier.hlru_head], RADIX_NULL
    mov     dword [rdi + RadixHostTier.hlru_tail], RADIX_NULL
    mov     dword [rdi + RadixHostTier.hlru_count], 0
    mov     [rdi + RadixHostTier.max_xfer], edx
    mov     dword [rdi + RadixHostTier.n_out], 0
    mov     dword [rdi + RadixHostTier.n_in], 0
    xor     eax, eax
    mov     [rdi + RadixHostTier.stat_pageouts], rax
    mov     [rdi + RadixHostTier.stat_pageins], rax
    mov     [rdi + RadixHostTier.stat_host_drops], rax
    mov     [rdi + RadixHostTier.stat_adopts], rax
    mov     [rdi + RadixHostTier.stat_xfer_full], rax
    mov     [rdi + RadixHostTier._pad], rax
    ; free_stack[i] = n_slots - 1 - i (slot 0 popped first); owner/prev/next = NULL
    xor     eax, eax
    mov     edx, esi
.init_lp:
    cmp     eax, esi
    jae     .ok
    dec     edx
    mov     [rcx + rax*4], edx
    mov     dword [r8 + rax*4], RADIX_NULL
    mov     dword [r9 + rax*4], RADIX_NULL
    mov     dword [r10 + rax*4], RADIX_NULL
    inc     eax
    jmp     .init_lp
.ok:
    xor     eax, eax
    ret
.bad:
    mov     eax, -1
    ret

; ----------------------------------------------------------------------------
; void radix_tier_attach(RadixTree *tree [rdi], RadixHostTier *tier [rsi])
; tier = NULL detaches (eviction drops, match never pages in).
; ----------------------------------------------------------------------------
radix_tier_attach:
    mov     [rdi + RT_TIER], rsi
    ret

; ----------------------------------------------------------------------------
; void radix_tier_xfer_done(RadixTree *tree [rdi])
; Call once the queued copies of out_list then in_list are ENQUEUED on every
; GPU's in-order queue ahead of the next forward (or completed). Frees the
; page-in source slots, clears XFER_PEND, empties both lists.
; ----------------------------------------------------------------------------
radix_tier_xfer_done:
    push    rbx
    push    r12
    push    r13
    mov     r12, rdi
    mov     r13, [r12 + RT_TIER]
    test    r13, r13
    jz      .ret
    xor     ebx, ebx
.lp:
    cmp     ebx, [r13 + RadixHostTier.n_in]
    jae     .clear
    mov     rax, rbx
    shl     rax, 4
    add     rax, [r13 + RadixHostTier.in_list]
    mov     ecx, [rax + KvXfer.node]
    mov     esi, [rax + KvXfer.host_slot]
    shl     rcx, 6
    add     rcx, [r12 + RadixTree.nodes]
    and     dword [rcx + RadixNode.flags], ~RADIX_NODE_XFER_PEND
    mov     rdi, r13
    call    rt_slot_release
    inc     ebx
    jmp     .lp
.clear:
    xor     ebx, ebx
.out_lp:
    cmp     ebx, [r13 + RadixHostTier.n_out]
    jae     .lists_done
    mov     rax, rbx
    shl     rax, 4
    add     rax, [r13 + RadixHostTier.out_list]
    mov     ecx, [rax + KvXfer.node]
    cmp     ecx, RADIX_NULL
    je      .out_next                       ; cancelled entry
    shl     rcx, 6
    add     rcx, [r12 + RadixTree.nodes]
    and     dword [rcx + RadixNode.flags], ~RADIX_NODE_OUT_PEND
.out_next:
    inc     ebx
    jmp     .out_lp
.lists_done:
    mov     dword [r13 + RadixHostTier.n_in], 0
    mov     dword [r13 + RadixHostTier.n_out], 0
.ret:
    pop     r13
    pop     r12
    pop     rbx
    ret

; ----------------------------------------------------------------------------
; u32 radix_probe_prefix(RadixTree *tree [rdi], const u32 *tokens [rsi],
;                        u32 n_tokens [edx], u32 *out_host_pages [rcx])
; Side-effect-free longest prefix match (no LRU touch, no stats, no page-in).
; Returns matched pages; *out_host_pages (if non-NULL) = host-resident ones
; among them (each needs a fresh device page at admission).
; ----------------------------------------------------------------------------
radix_probe_prefix:
    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 24
    ; [rsp + 0x00] = out_host_pages, [rsp + 0x08] = n_pages, [rsp + 0x0C] = host count
    mov     [rsp + 0x00], rcx
    mov     r12, rdi
    mov     r13, rsi
    shr     edx, KV_PAGE_SHIFT
    mov     [rsp + 0x08], edx
    mov     dword [rsp + 0x0C], 0
    mov     r14d, RADIX_NULL
    mov     r15, RADIX_FNV_OFFSET
    xor     ebx, ebx
.lp:
    cmp     ebx, [rsp + 0x08]
    jae     .done
    mov     rbp, rbx
    shl     rbp, 6
    add     rbp, r13
    mov     rdi, r15
    mov     rsi, rbp
    call    radix_hash_block
    mov     r15, rax
    mov     rdi, r12
    mov     esi, r14d
    mov     rdx, r15
    mov     rcx, rbp
    call    radix_hash_find
    cmp     eax, RADIX_NULL
    je      .done
    mov     r14d, eax
    shl     rax, 6
    add     rax, [r12 + RadixTree.nodes]
    test    dword [rax + RadixNode.flags], RADIX_NODE_HOST
    jz      .next
    inc     dword [rsp + 0x0C]
.next:
    inc     ebx
    jmp     .lp
.done:
    cmp     qword [r12 + RT_TIER], 0
    je      .count_done
    cmp     qword [r12 + RadixTree.swa_pool], 0
    je      .count_done
    mov     rdi, r12
    mov     esi, r14d
    mov     edx, ebx
    call    rt_swa_guard
    mov     ebx, eax
    ; recount host nodes on the (possibly truncated) path
    mov     dword [rsp + 0x0C], 0
    mov     ecx, ebx
.recount:
    test    ecx, ecx
    jz      .count_done
    mov     rax, rdx
    shl     rax, 6
    add     rax, [r12 + RadixTree.nodes]
    test    dword [rax + RadixNode.flags], RADIX_NODE_HOST
    jz      .rc_next
    inc     dword [rsp + 0x0C]
.rc_next:
    mov     edx, [rax + RadixNode.parent_idx]
    dec     ecx
    jmp     .recount
.count_done:
    mov     rdx, [rsp + 0x00]
    test    rdx, rdx
    jz      .ret
    mov     eax, [rsp + 0x0C]
    mov     [rdx], eax
.ret:
    mov     eax, ebx
    add     rsp, 24
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret
%endif ; PLASM_KV_HOST_TIER

section .note.GNU-stack noalloc noexec nowrite progbits
