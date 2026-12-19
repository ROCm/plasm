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

section .text

global radix_init
global radix_match_prefix
global radix_insert
global radix_pin_path
global radix_unpin_path
global radix_evict_lru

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

    mov     r14d, eax                       ; parent_idx = node_idx
    mov     rcx, rax
    shl     rcx, 6
    add     rcx, [r12 + RadixTree.nodes]    ; rcx = &nodes[node_idx]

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
    xor     r9d, r9d
; Internal scheduler entry. The immutable prefix has already been inserted
; and there has been no eviction since. r9 = (page_count << 32) | (id + 1).
; A zero cursor uses the standard root walk. No new pin or allocation.
global radix_insert_resume
radix_insert_resume:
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
    test    r9d, r9d
    jz      .ins_loop
    lea     r14d, [r9 - 1]
    shr     r9, 32
    mov     ebx, r9d
    mov     rax, r14
    shl     rax, 6
    add     rax, [r12 + RadixTree.nodes]
    mov     r15, [rax + RadixNode.block_hash]
    ; Skipped ancestors have children and cannot be on the leaf LRU.
    ; Touch the cursor node even when insertion fails or no suffix remains.
    mov     rcx, [rsp + 0x10]
    mov     [rax + RadixNode.last_access_step], rcx
    mov     rdi, r12
    mov     esi, r14d
    call    radix_lru_touch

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
    jz      .fail                           ; out of nodes!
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
    mov     dword [rbp + RadixNode._pad], 0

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
    ; Split-KV O(chunk) SWA stripping: only when swa_pool.num_pages < full_pool.num_pages
    ; and n_pages > 512. Walks parent_idx 512 hops from leaf r14d to page n_pages - 513,
    ; then strips pid_swa on newly rolled-out single-branch unpinned interior nodes
    ; (up to 256 nodes, stopping early once an already-stripped node is reached).
    mov     rax, [r12 + RadixTree.swa_pool]
    test    rax, rax
    jz      .done_ret
    mov     rcx, [r12 + RadixTree.full_pool]
    test    rcx, rcx
    jz      .done_ret
    mov     edx, [rax + KvPool.num_pages]
    cmp     edx, [rcx + KvPool.num_pages]
    jae     .done_ret
    mov     r8, [rsp + 0x08]                ; swa_pages
    test    r8, r8
    jz      .done_ret
    mov     ebx, [rsp + 0x18]               ; n_pages
    cmp     ebx, 512
    jbe     .done_ret

    ; Walk 512 parent_idx hops from leaf r14d (page n_pages-1) -> node(n_pages-513)
    mov     r15d, r14d                      ; cur_node
    mov     ecx, 512
    mov     rdx, [r12 + RadixTree.nodes]
    mov     eax, [r12 + RadixTree.max_nodes]
.strip_walk:
    cmp     r15d, eax
    jae     .done_ret                       ; includes RADIX_NULL
    mov     rbp, r15
    shl     rbp, 6
    mov     r15d, [rdx + rbp + RadixNode.parent_idx]
    dec     ecx
    jnz     .strip_walk

    sub     ebx, 513                        ; q = n_pages - 513 (first strip candidate)
    xor     r13d, r13d                      ; q_min = max(0, q - 255)
    cmp     ebx, 255
    jbe     .strip_lp
    lea     r13d, [ebx - 255]
.strip_lp:
    cmp     ebx, r13d
    jl      .done_ret
    cmp     r15d, [r12 + RadixTree.max_nodes]
    jae     .done_ret
    mov     rbp, r15
    shl     rbp, 6
    add     rbp, [r12 + RadixTree.nodes]
    mov     r15d, [rbp + RadixNode.parent_idx]
    cmp     dword [r8 + rbx*4], RADIX_NULL
    jne     .strip_nx
    test    dword [rbp + RadixNode.flags], RADIX_NODE_VALID
    jz      .strip_nx
    mov     esi, [rbp + RadixNode.pid_swa]
    cmp     esi, RADIX_NULL
    je      .done_ret                       ; already stripped -> stop early!
    cmp     dword [rbp + RadixNode.ref_cnt], 0
    jne     .strip_nx
    cmp     dword [rbp + RadixNode.child_cnt], 1
    jne     .strip_nx
    mov     dword [rbp + RadixNode.pid_swa], RADIX_NULL
    and     dword [rbp + RadixNode.flags], ~RADIX_NODE_SWA_LIVE
    mov     rdi, [r12 + RadixTree.swa_pool]
    call    kv_pool_release
    mov     r8, [rsp + 0x08]                ; reload caller-saved r8 = swa_pages
.strip_nx:
    dec     ebx
    jmp     .strip_lp

.done_ret:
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
    cmp     dword [rax + RadixNode.child_cnt], 0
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
    ; Internal-node timestamps are lazy (logical value = subtree maximum).
    ; Propagate the maximum before removing a child so a parent returning
    ; to leaf status carries its exact logical timestamp.
    mov     rdx, [rbp + RadixNode.last_access_step]
    cmp     [rax + RadixNode.last_access_step], rdx
    jae     .stamp_ok
    mov     [rax + RadixNode.last_access_step], rdx
.stamp_ok:
    dec     dword [rax + RadixNode.child_cnt]
    jnz     .evict_loop                     ; parent still has other children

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

section .note.GNU-stack noalloc noexec nowrite progbits
