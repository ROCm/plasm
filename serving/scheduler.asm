; ============================================================================
; serving/scheduler.asm
; Zero-Libc Continuous Batching Iteration-Level Scheduler (Phase 3)
;
; Pure x86-64 NASM 2.16+ (System V ABI, 0 undefined libc symbols).
; Coordinates:
; - paged_kv.asm (FullKvPool + SwaKvPool, page_size=16, SWA window=2048)
; - radix_tree.asm (RadixAttention prefix match, pin/unpin, incremental insert, LRU evict)
; - Request lifecycle: FREE -> WAITING -> PREFILLING -> DECODING -> FINISHED
; - Iteration-level mixed-batch planner: packs batched DFlash2 (B=1..8) decode/verify
; tokens + chunked prefill tokens into M_TILE=16 padded ragged GPU batches with
; tok_meta_ptr, AttnTileDesc[], q_offsets, seq_lens, and VRAM pressure preemption.
;
; Exports:
; - sched_init(Scheduler *s, const SchedConfig *cfg) -> i32
; - sched_submit_req(Scheduler *s, u64 req_id, const u32 *tok_buf,
; u32 prompt_len, u32 max_new_toks, u32 draft_b) -> i32 slot_idx
; - sched_build_batch(Scheduler *s, SchedBatch *batch) -> u32 M_total
; - sched_step_complete(Scheduler *s, u32 slot_idx, u32 accepted_len, u32 is_eos) -> i32 state
; - sched_preempt_req(Scheduler *s, u32 slot_idx) -> i32
; - sched_reap_finished(Scheduler *s, u32 slot_idx) -> void
; ============================================================================

bits 64
default rel

%include "scheduler_consts.inc"

extern kv_pool_alloc
extern kv_pool_retain
extern kv_pool_release
extern kv_pool_free_count
extern kv_hybrid_evict_swa_window

extern radix_match_prefix
extern radix_insert
extern radix_insert_resume
extern radix_pin_path
extern radix_unpin_path
extern radix_evict_lru

section .data
align 4
global sched_max_run
sched_max_run:   dd 0

section .text

global sched_init
global sched_submit_req
global sched_build_batch
global sched_step_complete
global sched_preempt_req
global sched_reap_finished

; ============================================================================
; Internal Helpers
; ============================================================================

; ----------------------------------------------------------------------------
; void sched_get_bt_rows(Scheduler *s [rdi], u32 slot [esi])
; Returns rax = &bt_full[slot * max_pages_req]
; rdx = &bt_swa[slot * max_pages_req]
; Clobbers: rax, rcx, rdx
; ----------------------------------------------------------------------------
sched_get_bt_rows:
    mov     eax, esi
    mov     ecx, [rdi + Scheduler.max_pages_req]
    imul    rax, rcx
    shl     rax, 2                          ; byte offset = slot * max_pages_req * 4
    mov     rdx, [rdi + Scheduler.bt_swa]
    add     rdx, rax
    add     rax, [rdi + Scheduler.bt_full]
    ret

; ----------------------------------------------------------------------------
; void sched_release_slot_pages(Scheduler *s [rdi], u32 slot [esi])
; Releases every non-NULL page in bt_full_row and bt_swa_row for [0..n_pages_alloc),
; unpins radix_tail_node, and resets page counters on SchedReq.
; ----------------------------------------------------------------------------
sched_release_slot_pages:
    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 8                          ; 16B stack alignment

    mov     r12, rdi                        ; s
    mov     r13d, esi                       ; slot

    ; rbp = &s->reqs[slot]
    mov     rbp, r13
    shl     rbp, 7                          ; * 128 (SchedReq_size)
    add     rbp, [r12 + Scheduler.reqs]

    ; Get bt_full_row (r14) and bt_swa_row (r15)
    mov     rdi, r12
    mov     esi, r13d
    call    sched_get_bt_rows
    mov     r14, rax                        ; bt_full_row
    mov     r15, rdx                        ; bt_swa_row

    mov     ebx, [rbp + SchedReq.n_pages_alloc]
    test    ebx, ebx
    jz      .unpin_radix

    xor     ecx, ecx                        ; p = 0
.rel_loop:
    push    rcx
    mov     esi, [r14 + rcx*4]
    cmp     esi, RADIX_NULL
    je      .rel_swa
    mov     dword [r14 + rcx*4], RADIX_NULL
    mov     rdi, [r12 + Scheduler.full_pool]
    test    rdi, rdi
    jz      .rel_swa
    call    kv_pool_release

.rel_swa:
    mov     rcx, [rsp]
    mov     esi, [r15 + rcx*4]
    cmp     esi, RADIX_NULL
    je      .rel_next
    mov     dword [r15 + rcx*4], RADIX_NULL
    mov     rdi, [r12 + Scheduler.swa_pool]
    test    rdi, rdi
    jz      .rel_next
    call    kv_pool_release

.rel_next:
    pop     rcx
    inc     ecx
    cmp     ecx, ebx
    jb      .rel_loop

.unpin_radix:
    mov     esi, [rbp + SchedReq.radix_tail_node]
    cmp     esi, RADIX_NULL
    je      .clear_meta
    mov     dword [rbp + SchedReq.radix_tail_node], RADIX_NULL
    mov     rdi, [r12 + Scheduler.radix]
    test    rdi, rdi
    jz      .clear_meta
    call    radix_unpin_path

.clear_meta:
    mov     dword [rbp + SchedReq.n_pages_alloc], 0
    mov     dword [rbp + SchedReq.radix_hit_pages], 0
    mov     dword [rbp + SchedReq.committed_pages], 0
    mov     qword [rbp + SchedReq.radix_cursor_tail], 0

    add     rsp, 8
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret

; ----------------------------------------------------------------------------
; i32 sched_find_preempt_victim(Scheduler *s [rdi], u32 exclude_slot [esi])
; Finds the youngest active (PREFILLING or DECODING) request slot != exclude_slot
; that has pending_toks == 0 (not yet emitted into the current batch) and
; n_pages_alloc > 0. Returns eax = victim_slot, or -1 if none.
; ----------------------------------------------------------------------------
sched_find_preempt_victim:
    mov     r8, [rdi + Scheduler.reqs]
    mov     r9d, [rdi + Scheduler.max_reqs]
    xor     ecx, ecx                        ; i = 0
    mov     eax, -1                         ; best_slot = -1
    xor     r10, r10                        ; best_step = 0 (unsigned)
    xor     r11d, r11d                      ; found = 0

.scan_loop:
    cmp     ecx, r9d
    jae     .done
    cmp     ecx, esi
    je      .next

    mov     rdx, rcx
    shl     rdx, 7
    add     rdx, r8                         ; &reqs[i]

    mov     edi, [rdx + SchedReq.state]
    cmp     edi, REQ_STATE_PREFILLING
    je      .check_cand
    cmp     edi, REQ_STATE_DECODING
    jne     .next

.check_cand:
    cmp     dword [rdx + SchedReq.pending_toks], 0
    jne     .next                           ; already emitted in this batch
    cmp     dword [rdx + SchedReq.n_pages_alloc], 0
    je      .next                           ; holds no pages to free

    test    r11d, r11d
    jz      .take
    cmp     [rdx + SchedReq.admit_step], r10
    jb      .next                           ; prefer youngest (largest admit_step)

.take:
    mov     r10, [rdx + SchedReq.admit_step]
    mov     eax, ecx
    mov     r11d, 1

.next:
    inc     ecx
    jmp     .scan_loop

.done:
    ret

; ----------------------------------------------------------------------------
; i32 sched_ensure_pages(Scheduler *s [rdi], u32 slot [esi], u32 target_pages [edx],
; u32 allow_preempt [ecx], SchedBatch *batch [r8])
; Ensures req[slot].n_pages_alloc >= target_pages by allocating (full, swa)
; page pairs, triggering radix_evict_lru and optional preemption on pressure.
; Returns eax = 0 on success, -1 on failure (leaves pool unchanged on failure).
; ----------------------------------------------------------------------------
sched_ensure_pages:
    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 40                         ; 6 pushes + 40B = 88B -> 16B aligned
    ; Stack locals:
    ; [rsp + 0x00] = target_pages (u32)
    ; [rsp + 0x04] = allow_preempt (u32)
    ; [rsp + 0x08] = batch (u64)
    ; [rsp + 0x10] = bt_full_row (u64)
    ; [rsp + 0x18] = bt_swa_row (u64)

    mov     r12, rdi                        ; s
    mov     r13d, esi                       ; slot
    mov     [rsp + 0x00], edx
    mov     [rsp + 0x04], ecx
    mov     [rsp + 0x08], r8

    cmp     edx, [r12 + Scheduler.max_pages_req]
    ja      .fail

    mov     rbp, r13
    shl     rbp, 7
    add     rbp, [r12 + Scheduler.reqs]     ; rbp = &reqs[slot]

    mov     r14d, [rbp + SchedReq.n_pages_alloc]
    cmp     r14d, edx
    jae     .ok                             ; already have enough pages

    mov     r15d, edx
    sub     r15d, r14d                      ; r15d = need_pages (> 0)

.check_avail:
    ; Check full_pool free count
    mov     rdi, [r12 + Scheduler.full_pool]
    call    kv_pool_free_count
    mov     ebx, eax                        ; ebx = free_full

    mov     rdi, [r12 + Scheduler.swa_pool]
    call    kv_pool_free_count              ; eax = free_swa

    cmp     ebx, r15d
    jb      .try_evict
    cmp     eax, r15d
    jae     .do_alloc

.try_evict:
    mov     rdi, [r12 + Scheduler.radix]
    test    rdi, rdi
    jz      .try_preempt
    ; radix_evict_lru stops when pool->free_top >= target, so pass total
    ; required free pages (r15d) rather than the deficit (r15d - free).
    xor     esi, esi
    cmp     ebx, r15d
    jae     .ev_calc_swa
    mov     esi, r15d                       ; target free_full >= need_pages
.ev_calc_swa:
    xor     edx, edx
    cmp     eax, r15d
    jae     .ev_call
    mov     edx, r15d                       ; target free_swa >= need_pages
.ev_call:
    call    radix_evict_lru

    ; Re-check after LRU eviction
    mov     rdi, [r12 + Scheduler.full_pool]
    call    kv_pool_free_count
    mov     ebx, eax
    mov     rdi, [r12 + Scheduler.swa_pool]
    call    kv_pool_free_count
    cmp     ebx, r15d
    jb      .try_preempt
    cmp     eax, r15d
    jae     .do_alloc

.try_preempt:
    cmp     dword [rsp + 0x04], 0
    je      .fail
    mov     rdi, r12
    mov     esi, r13d
    call    sched_find_preempt_victim
    cmp     eax, 0
    jl      .fail

    ; Preempt victim
    mov     rdi, r12
    mov     esi, eax
    call    sched_preempt_req
    mov     rcx, [rsp + 0x08]
    test    rcx, rcx
    jz      .check_avail
    inc     dword [rcx + SchedBatch.preempted_count]
    jmp     .check_avail

.do_alloc:
    mov     rdi, r12
    mov     esi, r13d
    call    sched_get_bt_rows
    mov     [rsp + 0x10], rax               ; bt_full_row
    mov     [rsp + 0x18], rdx               ; bt_swa_row

    mov     ebx, r14d                       ; p = old n_pages_alloc
    mov     r15d, [rsp + 0x00]              ; target_pages
.alloc_loop:
    cmp     ebx, r15d
    jae     .alloc_done

    mov     rdi, [r12 + Scheduler.full_pool]
    call    kv_pool_alloc
    cmp     eax, 0
    jl      .fail
    mov     rcx, [rsp + 0x10]
    mov     [rcx + rbx*4], eax

    mov     rdi, [r12 + Scheduler.swa_pool]
    call    kv_pool_alloc
    cmp     eax, 0
    jl      .fail
    mov     rcx, [rsp + 0x18]
    mov     [rcx + rbx*4], eax

    inc     ebx
    mov     [rbp + SchedReq.n_pages_alloc], ebx
    jmp     .alloc_loop

.alloc_done:
.ok:
    xor     eax, eax
    add     rsp, 40
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret

.fail:
    mov     eax, -1
    add     rsp, 40
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret

; ----------------------------------------------------------------------------
; void sched_finish_slot(Scheduler *s [rdi], u32 slot [esi])
; Commits full completed 16-token blocks to RadixTree, unpins path, releases
; request's private page refs, marks REQ_STATE_FINISHED, updates counts.
; ----------------------------------------------------------------------------
sched_finish_slot:
    push    rbx
    push    rbp
    push    r12
    push    r13
    sub     rsp, 8

    mov     r12, rdi                        ; s
    mov     r13d, esi                       ; slot

    mov     rbp, r13
    shl     rbp, 7
    add     rbp, [r12 + Scheduler.reqs]

    ; Final commit of completed 16-token pages into RadixTree
    mov     rdi, [r12 + Scheduler.radix]
    test    rdi, rdi
    jz      .do_release
    mov     rsi, [rbp + SchedReq.tok_buf_ptr]
    test    rsi, rsi
    jz      .do_release
    mov     edx, [rbp + SchedReq.seq_len]
    cmp     edx, KV_PAGE_SIZE
    jb      .do_release

    ; Get bt_full_row and bt_swa_row
    mov     rdi, r12
    mov     esi, r13d
    call    sched_get_bt_rows
    mov     rcx, rax                        ; full_pages
    mov     r8,  rdx                        ; swa_pages
    mov     rdi, [r12 + Scheduler.radix]
    mov     rsi, [rbp + SchedReq.tok_buf_ptr]
    mov     edx, [rbp + SchedReq.seq_len]
    call    sched_radix_append
    cmp     eax, 0
    jl      .do_release
    or      dword [rbp + SchedReq.flags], REQ_FLAG_RADIX_COMMIT
    inc     qword [r12 + Scheduler.stat_radix_commits]

.do_release:
    mov     rdi, r12
    mov     esi, r13d
    call    sched_release_slot_pages

    mov     dword [rbp + SchedReq.state], REQ_STATE_FINISHED
    mov     dword [rbp + SchedReq.pending_toks], 0
    dec     dword [r12 + Scheduler.n_active]
    inc     dword [r12 + Scheduler.n_finished_total]

    add     rsp, 8
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret

; ============================================================================
; Public Exported API
; ============================================================================

; ----------------------------------------------------------------------------
; i32 sched_init(Scheduler *s [rdi], const SchedConfig *cfg [rsi])
; ----------------------------------------------------------------------------
sched_init:
    mov     eax, [rsi + SchedConfig.max_reqs]
    test    eax, eax
    jz      .bad_cfg
    cmp     eax, SCHED_MAX_REQS
    ja      .bad_cfg
    mov     ecx, [rsi + SchedConfig.max_pages_req]
    test    ecx, ecx
    jz      .bad_cfg

    ; Copy config pointers & fields
    mov     rax, [rsi + SchedConfig.reqs]
    mov     [rdi + Scheduler.reqs], rax
    mov     rax, [rsi + SchedConfig.bt_full]
    mov     [rdi + Scheduler.bt_full], rax
    mov     rax, [rsi + SchedConfig.bt_swa]
    mov     [rdi + Scheduler.bt_swa], rax
    mov     rax, [rsi + SchedConfig.full_pool]
    mov     [rdi + Scheduler.full_pool], rax
    mov     rax, [rsi + SchedConfig.swa_pool]
    mov     [rdi + Scheduler.swa_pool], rax
    mov     rax, [rsi + SchedConfig.radix]
    mov     [rdi + Scheduler.radix], rax

    mov     eax, [rsi + SchedConfig.max_reqs]
    mov     [rdi + Scheduler.max_reqs], eax
    mov     eax, [rsi + SchedConfig.max_pages_req]
    mov     [rdi + Scheduler.max_pages_req], eax
    mov     eax, [rsi + SchedConfig.token_budget]
    test    eax, eax
    jnz     .set_budget
    mov     eax, SCHED_MAX_BATCH_TOKS
.set_budget:
    mov     [rdi + Scheduler.token_budget], eax
    mov     eax, [rsi + SchedConfig.default_draft_b]
    test    eax, eax
    jnz     .set_draftb
    mov     eax, SCHED_DFLASH_B
.set_draftb:
    mov     [rdi + Scheduler.default_draft_b], eax

    ; Zero runtime counters & stats
    xor     eax, eax
    mov     [rdi + Scheduler.n_active], eax
    mov     [rdi + Scheduler.n_waiting], eax
    mov     [rdi + Scheduler.n_finished_total], eax
    mov     [rdi + Scheduler.n_preemptions], eax
    mov     [rdi + Scheduler.step_counter], rax
    mov     [rdi + Scheduler.stat_radix_hits], rax
    mov     [rdi + Scheduler.stat_prefill_toks], rax
    mov     [rdi + Scheduler.stat_decode_toks], rax
    mov     [rdi + Scheduler.stat_swa_evicted], rax
    mov     [rdi + Scheduler.stat_radix_commits], rax

    ; Zero SchedReq[0 .. max_reqs-1] and set slot_idx + radix_tail_node = RADIX_NULL
    mov     r8, [rdi + Scheduler.reqs]
    mov     r9d, [rdi + Scheduler.max_reqs]
    xor     ecx, ecx
.zero_reqs:
    mov     rdx, rcx
    shl     rdx, 7
    add     rdx, r8
    xor     r10d, r10d
.zero_req_qwords:
    mov     qword [rdx + r10*8], 0
    inc     r10d
    cmp     r10d, 16                        ; 128 / 8 = 16 qwords
    jb      .zero_req_qwords
    mov     [rdx + SchedReq.slot_idx], ecx
    mov     dword [rdx + SchedReq.radix_tail_node], RADIX_NULL
    inc     ecx
    cmp     ecx, r9d
    jb      .zero_reqs

    ; Fill bt_full and bt_swa with RADIX_NULL
    mov     eax, [rdi + Scheduler.max_reqs]
    mov     ecx, [rdi + Scheduler.max_pages_req]
    imul    rax, rcx                        ; total u32 entries
    mov     r8, [rdi + Scheduler.bt_full]
    mov     r9, [rdi + Scheduler.bt_swa]
    xor     rcx, rcx
.fill_bt:
    mov     dword [r8 + rcx*4], RADIX_NULL
    mov     dword [r9 + rcx*4], RADIX_NULL
    inc     rcx
    cmp     rcx, rax
    jb      .fill_bt

    xor     eax, eax
    ret

.bad_cfg:
    mov     eax, -1
    ret

; ----------------------------------------------------------------------------
; i32 sched_submit_req(Scheduler *s [rdi], u64 req_id [rsi], const u32 *tok_buf [rdx],
; u32 prompt_len [ecx], u32 max_new_toks [r8d], u32 draft_b [r9d])
; Returns eax = slot_idx (>= 0), or -1 if table full.
; ----------------------------------------------------------------------------
sched_submit_req:
    mov     r10, [rdi + Scheduler.reqs]
    mov     r11d, [rdi + Scheduler.max_reqs]

    ; Pass 1: find REQ_STATE_FREE
    xor     eax, eax
.find_free:
    cmp     eax, r11d
    jae     .pass2
    push    rax
    shl     rax, 7
    cmp     dword [r10 + rax + SchedReq.state], REQ_STATE_FREE
    pop     rax
    je      .found
    inc     eax
    jmp     .find_free

.pass2:
    ; Pass 2: reuse REQ_STATE_FINISHED
    xor     eax, eax
.find_fin:
    cmp     eax, r11d
    jae     .full
    push    rax
    shl     rax, 7
    cmp     dword [r10 + rax + SchedReq.state], REQ_STATE_FINISHED
    pop     rax
    je      .found
    inc     eax
    jmp     .find_fin

.found:
    push    rax                             ; save slot_idx
    shl     rax, 7
    add     r10, rax                        ; r10 = &reqs[slot_idx]

    ; Clamp draft_b to [1..8]
    test    r9d, r9d
    jnz     .chk_b_hi
    mov     r9d, [rdi + Scheduler.default_draft_b]
.chk_b_hi:
    cmp     r9d, SCHED_DFLASH_B
    jbe     .b_ok
    mov     r9d, SCHED_DFLASH_B
.b_ok:

    mov     [r10 + SchedReq.req_id], rsi
    mov     dword [r10 + SchedReq.state], REQ_STATE_WAITING
    mov     [r10 + SchedReq.prompt_len], ecx
    mov     dword [r10 + SchedReq.prefill_done], 0
    mov     dword [r10 + SchedReq.seq_len], 0
    mov     [r10 + SchedReq.max_new_toks], r8d
    mov     dword [r10 + SchedReq.gen_toks], 0
    mov     [r10 + SchedReq.draft_b], r9d
    mov     dword [r10 + SchedReq.radix_tail_node], RADIX_NULL
    mov     dword [r10 + SchedReq.radix_hit_pages], 0
    mov     dword [r10 + SchedReq.n_pages_alloc], 0
    mov     dword [r10 + SchedReq.pending_toks], 0
    mov     dword [r10 + SchedReq.last_tok_start], 0
    mov     dword [r10 + SchedReq.flags], 0
    mov     [r10 + SchedReq.tok_buf_ptr], rdx
    mov     qword [r10 + SchedReq.admit_step], 0
    mov     dword [r10 + SchedReq.committed_pages], 0
    mov     qword [r10 + SchedReq.radix_cursor_tail], 0

    inc     dword [rdi + Scheduler.n_waiting]
    pop     rax                             ; return slot_idx
    ret

.full:
    mov     eax, -1
    ret

; ----------------------------------------------------------------------------
; i32 sched_preempt_req(Scheduler *s [rdi], u32 slot_idx [esi])
; ----------------------------------------------------------------------------
sched_preempt_req:
    cmp     esi, [rdi + Scheduler.max_reqs]
    jae     .fail

    push    rbp
    push    r12
    push    r13

    mov     r12, rdi
    mov     r13d, esi

    mov     rbp, r13
    shl     rbp, 7
    add     rbp, [r12 + Scheduler.reqs]

    mov     eax, [rbp + SchedReq.state]
    cmp     eax, REQ_STATE_PREFILLING
    je      .do_preempt
    cmp     eax, REQ_STATE_DECODING
    jne     .fail_pop

.do_preempt:
    mov     rdi, r12
    mov     esi, r13d
    call    sched_release_slot_pages

    ; Preserve gen_toks and keep prompt_len immutable so re-admission re-prefills
    ; prompt_len + gen_toks from tok_buf_ptr and honors the remaining max_new_toks budget.
    mov     dword [rbp + SchedReq.prefill_done], 0
    mov     dword [rbp + SchedReq.seq_len], 0
    mov     dword [rbp + SchedReq.pending_toks], 0
    or      dword [rbp + SchedReq.flags], REQ_FLAG_PREEMPTED
    mov     dword [rbp + SchedReq.state], REQ_STATE_WAITING

    dec     dword [r12 + Scheduler.n_active]
    inc     dword [r12 + Scheduler.n_waiting]
    inc     dword [r12 + Scheduler.n_preemptions]

    xor     eax, eax
    pop     r13
    pop     r12
    pop     rbp
    ret

.fail_pop:
    pop     r13
    pop     r12
    pop     rbp
.fail:
    mov     eax, -1
    ret

; ----------------------------------------------------------------------------
; void sched_reap_finished(Scheduler *s [rdi], u32 slot_idx [esi])
; ----------------------------------------------------------------------------
sched_reap_finished:
    cmp     esi, [rdi + Scheduler.max_reqs]
    jae     .ret
    mov     eax, esi
    shl     rax, 7
    add     rax, [rdi + Scheduler.reqs]
    cmp     dword [rax + SchedReq.state], REQ_STATE_FINISHED
    jne     .ret
    mov     dword [rax + SchedReq.state], REQ_STATE_FREE
.ret:
    ret

; ----------------------------------------------------------------------------
; u32 sched_build_batch(Scheduler *s [rdi], SchedBatch *batch [rsi])
; Builds one mixed-batch iteration:
; 1. Schedules all active DECODING requests (DFlash2 B=1..8) with preemption
; fallback on KV pool pressure.
; 2. Admits WAITING requests into PREFILLING using RadixAttention prefix cache
; hits when KV pages & token budget are available.
; 3. Schedules chunked PREFILLING requests up to token_budget.
; Populates tok_meta_ptr, attn_tiles_ptr, q_offsets_ptr, seq_lens_ptr, and
; returns eax = M_total.
; ----------------------------------------------------------------------------
sched_build_batch:
    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 40                         ; 6 pushes + 40B = 88B -> 16B aligned
    ; Stack locals:
    ; [rsp + 0x00] = M_total (u32)
    ; [rsp + 0x04] = n_reqs_in_batch (u32)
    ; [rsp + 0x08] = last_node (u32) for radix_match_prefix
    ; [rsp + 0x0C] = tmp_u32
    ; [rsp + 0x10] = bt_full_row (u64)
    ; [rsp + 0x18] = bt_swa_row (u64)
    ; [rsp + 0x20] = chunk (u32)

    mov     r12, rdi                        ; s
    mov     r13, rsi                        ; batch

    ; Reset batch output counters (preserving caller buffer pointers at +0x28..+0x47)
    xor     eax, eax
    mov     [r13 + SchedBatch.M_total], eax
    mov     [r13 + SchedBatch.M_pad16], eax
    mov     [r13 + SchedBatch.n_decode_reqs], eax
    mov     [r13 + SchedBatch.n_prefill_reqs], eax
    mov     [r13 + SchedBatch.n_decode_toks], eax
    mov     [r13 + SchedBatch.n_prefill_toks], eax
    mov     [r13 + SchedBatch.n_lmhead_toks], eax
    mov     [r13 + SchedBatch.n_attn_tiles], eax
    mov     [r13 + SchedBatch.preempted_count], eax
    mov     [rsp + 0x00], eax               ; M_total = 0
    mov     [rsp + 0x04], eax               ; n_reqs_in_batch = 0

    ; Clear pending_toks across all slots
    mov     r8, [r12 + Scheduler.reqs]
    mov     r9d, [r12 + Scheduler.max_reqs]
    xor     ecx, ecx
.clr_pend:
    mov     rdx, rcx
    shl     rdx, 7
    mov     dword [r8 + rdx + SchedReq.pending_toks], 0
    inc     ecx
    cmp     ecx, r9d
    jb      .clr_pend

    ; ========================================================================
    ; PASS 1: Schedule active DECODING requests (batched DFlash2 B=1..8)
    ; ========================================================================
    xor     ebx, ebx                        ; slot r = 0
.dec_loop:
    cmp     ebx, [r12 + Scheduler.max_reqs]
    jae     .pass2_admit

    mov     rbp, rbx
    shl     rbp, 7
    add     rbp, [r12 + Scheduler.reqs]     ; rbp = &reqs[r]

    cmp     dword [rbp + SchedReq.state], REQ_STATE_DECODING
    jne     .dec_next

    mov     r14d, [rbp + SchedReq.draft_b]  ; b_req (1..8)
    mov     eax, [rsp + 0x00]               ; M_total
    add     eax, r14d
    cmp     eax, [r12 + Scheduler.token_budget]
    ja      .dec_next                       ; budget full for this decode req

    ; target_pages = (seq_len + b_req + 15) >> 4
    mov     edx, [rbp + SchedReq.seq_len]
    add     edx, r14d
    add     edx, 15
    shr     edx, KV_PAGE_SHIFT
    cmp     edx, [r12 + Scheduler.max_pages_req]
%ifdef MS_SPX_TP4
    jbe     .dec_width_ok
    ; The remaining logical context can fit a real token but not B=8.
    ; Emit the ordinary B=1 path only for this step. Leave draft_b unchanged.
    mov     r14d, 1
    mov     edx, [rbp + SchedReq.seq_len]
    shr     edx, KV_PAGE_SHIFT
    inc     edx
    cmp     edx, [r12 + Scheduler.max_pages_req]
    ja      .dec_next
.dec_width_ok:
%else
    ja      .dec_next
%endif

    ; Ensure pages (allow_preempt = 1)
    mov     rdi, r12
    mov     esi, ebx
    mov     ecx, 1
    mov     r8, r13
    call    sched_ensure_pages
    test    eax, eax
    js      .dec_next

    ; Emit b_req tok_meta entries: lo32 = seq_len + k, hi32 = r
    mov     r15d, [rsp + 0x00]              ; tok_start = M_total
    mov     r8, [r13 + SchedBatch.tok_meta_ptr]
    test    r8, r8
    jz      .dec_emit_tile
    mov     r9d, [rbp + SchedReq.seq_len]
    xor     ecx, ecx
.dec_meta_lp:
    mov     eax, r9d
    add     eax, ecx                        ; seq_pos = seq_len + k
    mov     rdx, rbx
    shl     rdx, 32
    or      rax, rdx
    mov     edx, r15d
    add     edx, ecx
    mov     [r8 + rdx*8], rax
    inc     ecx
    cmp     ecx, r14d
    jb      .dec_meta_lp

.dec_emit_tile:
    ; Emit 1 AttnTileDesc (tok_offset=r15d, seq_pos=seq_len, req_slot=r, tile_m=b_req)
    mov     r8, [r13 + SchedBatch.attn_tiles_ptr]
    test    r8, r8
    jz      .dec_record
    mov     eax, [r13 + SchedBatch.n_attn_tiles]
    cmp     eax, SCHED_MAX_ATTN_TILES
    jae     .dec_record
    mov     rcx, rax
    shl     rcx, 4                          ; * 16 (AttnTileDesc_size)
    mov     [r8 + rcx + AttnTileDesc.tok_offset], r15d
    mov     edx, [rbp + SchedReq.seq_len]
    mov     [r8 + rcx + AttnTileDesc.seq_pos], edx
    mov     [r8 + rcx + AttnTileDesc.req_slot], ebx
    mov     [r8 + rcx + AttnTileDesc.tile_m], r14d
    inc     dword [r13 + SchedBatch.n_attn_tiles]

.dec_record:
    mov     eax, [rsp + 0x04]               ; idx = n_reqs_in_batch
    mov     [r13 + SchedBatch.req_slots + rax*4], ebx
    mov     [r13 + SchedBatch.req_tok_start + rax*4], r15d
    mov     [r13 + SchedBatch.req_tok_count + rax*4], r14d

    mov     r8, [r13 + SchedBatch.q_offsets_ptr]
    test    r8, r8
    jz      .dec_seqlens
    mov     [r8 + rax*4], r15d
.dec_seqlens:
    mov     r8, [r13 + SchedBatch.seq_lens_ptr]
    test    r8, r8
    jz      .dec_upd
    mov     edx, [rbp + SchedReq.seq_len]
    add     edx, r14d
    mov     [r8 + rax*4], edx

.dec_upd:
    inc     eax
    mov     [rsp + 0x04], eax
    mov     [rbp + SchedReq.pending_toks], r14d
    mov     [rbp + SchedReq.last_tok_start], r15d
    add     r15d, r14d
    mov     [rsp + 0x00], r15d
    inc     dword [r13 + SchedBatch.n_decode_reqs]
    add     [r13 + SchedBatch.n_decode_toks], r14d
    add     [r13 + SchedBatch.n_lmhead_toks], r14d

.dec_next:
    inc     ebx
    jmp     .dec_loop

    ; ========================================================================
    ; PASS 2: Admit WAITING requests -> PREFILLING (with RadixAttention hit!)
    ; ========================================================================
.pass2_admit:
    mov     eax, [rsp + 0x00]
    cmp     eax, [r12 + Scheduler.token_budget]
    jae     .pass3_prefill
    cmp     dword [r12 + Scheduler.n_waiting], 0
    je      .pass3_prefill

    cmp     dword [sched_max_run], 0
    je      .admit_uncapped
.admit_capped_loop:
    mov     eax, [r12 + Scheduler.n_active]
    cmp     eax, [sched_max_run]
    jae     .pass3_prefill
    cmp     dword [r12 + Scheduler.n_waiting], 0
    je      .pass3_prefill
    ; Pick WAITING request with minimum req_id (strict FIFO, avoids slot starvation)
    mov     r8, [r12 + Scheduler.reqs]
    xor     r9d, r9d
    mov     ebx, -1
    mov     r10, -1
.mr_scan:
    cmp     r9d, [r12 + Scheduler.max_reqs]
    jae     .mr_done
    cmp     dword [r8 + SchedReq.state], REQ_STATE_WAITING
    jne     .mr_next
    mov     r11, [r8 + SchedReq.req_id]
    cmp     r11, r10
    jae     .mr_next
    mov     r10, r11
    mov     ebx, r9d
.mr_next:
    add     r8, SchedReq_size
    inc     r9d
    jmp     .mr_scan
.mr_done:
    cmp     ebx, -1
    je      .pass3_prefill
    mov     rbp, rbx
    shl     rbp, 7
    add     rbp, [r12 + Scheduler.reqs]
    jmp     .admit_have_slot
.admit_uncapped:
    xor     ebx, ebx                        ; slot r = 0
.admit_loop:
    cmp     ebx, [r12 + Scheduler.max_reqs]
    jae     .pass3_prefill

    mov     rbp, rbx
    shl     rbp, 7
    add     rbp, [r12 + Scheduler.reqs]
    cmp     dword [rbp + SchedReq.state], REQ_STATE_WAITING
    jne     .admit_next
.admit_have_slot:

    ; Ensure at least 1 free page in both pools before admitting (backpressure!)
    mov     rdi, [r12 + Scheduler.full_pool]
    call    kv_pool_free_count
    mov     r14d, eax
    mov     rdi, [r12 + Scheduler.swa_pool]
    call    kv_pool_free_count
    test    r14d, r14d
    jz      .admit_evict
    test    eax, eax
    jnz     .admit_match

.admit_evict:
    mov     rdi, [r12 + Scheduler.radix]
    test    rdi, rdi
    jz      .pass3_prefill                  ; no radix to evict -> stop admitting
    mov     esi, 1
    mov     edx, 1
    call    radix_evict_lru
    mov     rdi, [r12 + Scheduler.full_pool]
    call    kv_pool_free_count
    test    eax, eax
    jz      .pass3_prefill
    mov     rdi, [r12 + Scheduler.swa_pool]
    call    kv_pool_free_count
    test    eax, eax
    jz      .pass3_prefill

.admit_match:
    ; Get bt_full_row and bt_swa_row
    mov     rdi, r12
    mov     esi, ebx
    call    sched_get_bt_rows
    mov     [rsp + 0x10], rax
    mov     [rsp + 0x18], rdx

    xor     r14d, r14d                      ; hit_pages = 0
    mov     dword [rsp + 0x08], RADIX_NULL  ; last_node = RADIX_NULL

    mov     rdi, [r12 + Scheduler.radix]
    test    rdi, rdi
    jz      .admit_done_match
    mov     rsi, [rbp + SchedReq.tok_buf_ptr]
    test    rsi, rsi
    jz      .admit_done_match
    mov     edx, [rbp + SchedReq.prompt_len]
    add     edx, [rbp + SchedReq.gen_toks]
    cmp     edx, KV_PAGE_SIZE
    jbe     .admit_done_match               ; need > 16 tokens to leave >= 1 uncached token
    dec     edx                             ; match up to (prompt_len + gen_toks) - 1 so final token runs!
    mov     rcx, [rsp + 0x10]               ; out_full_pages
    mov     r8,  [rsp + 0x18]               ; out_swa_pages
    lea     r9,  [rsp + 0x08]               ; &last_node
    call    radix_match_prefix
    mov     r14d, eax                       ; hit_pages

    ; Hybrid SWA window guard: ensure every trailing page in [max(0, hit-129) .. hit-1]
    ; has a live pid_swa (!= RADIX_NULL). Only triggers when interior nodes had pid_swa
    ; stripped in Split-KV mode; zero-cost fast-path when all trailing SWA pages are live.
.swa_guard_lp:
    test    r14d, r14d
    jz      .admit_done_match
    xor     ecx, ecx
    cmp     r14d, KV_SWA_MAX_PAGES_DEFAULT
    jbe     .swa_g_scan
    lea     ecx, [r14d - KV_SWA_MAX_PAGES_DEFAULT]
.swa_g_scan:
    mov     rdx, [rsp + 0x18]               ; out_swa_pages
.swa_g_inner:
    cmp     ecx, r14d
    jae     .swa_guard_ok
    cmp     dword [rdx + rcx*4], RADIX_NULL
    je      .swa_g_backoff
    inc     ecx
    jmp     .swa_g_inner
.swa_g_backoff:
    mov     eax, r14d
    sub     eax, ecx                        ; steps = old_hit - q
    mov     r14d, ecx                       ; new hit_pages = q
    mov     r8d, [rsp + 0x08]               ; last_node
    mov     r9, [r12 + Scheduler.radix]
    mov     r9, [r9 + RadixTree.nodes]
.swa_g_up:
    test    eax, eax
    jz      .swa_g_up_done
    cmp     r8d, RADIX_NULL
    je      .swa_g_up_done
    mov     r10, r8
    shl     r10, 6
    mov     r8d, [r9 + r10 + RadixNode.parent_idx]
    dec     eax
    jmp     .swa_g_up
.swa_g_up_done:
    mov     [rsp + 0x08], r8d
    jmp     .swa_guard_lp
.swa_guard_ok:

    ; Retain every matched full/swa page for this request's own uniform refcount!
    xor     r15d, r15d                      ; p = 0
.ret_hit_lp:
    mov     rcx, [rsp + 0x10]
    mov     esi, [rcx + r15*4]
    cmp     esi, RADIX_NULL
    je      .ret_hit_swa
    mov     rdi, [r12 + Scheduler.full_pool]
    call    kv_pool_retain
.ret_hit_swa:
    mov     rcx, [rsp + 0x18]
    mov     esi, [rcx + r15*4]
    cmp     esi, RADIX_NULL
    je      .ret_hit_next
    mov     rdi, [r12 + Scheduler.swa_pool]
    call    kv_pool_retain
.ret_hit_next:
    inc     r15d
    cmp     r15d, r14d
    jb      .ret_hit_lp

    ; Pin RadixTree path so matched nodes cannot be evicted while active
    mov     esi, [rsp + 0x08]
    cmp     esi, RADIX_NULL
    je      .admit_done_match
    mov     rdi, [r12 + Scheduler.radix]
    call    radix_pin_path

.admit_done_match:
    mov     [rbp + SchedReq.radix_hit_pages], r14d
    mov     eax, [rsp + 0x08]
    mov     [rbp + SchedReq.radix_tail_node], eax
    mov     [rbp + SchedReq.n_pages_alloc], r14d
    mov     [rbp + SchedReq.committed_pages], r14d
    mov     qword [rbp + SchedReq.radix_cursor_tail], 0

    mov     eax, r14d
    shl     eax, KV_PAGE_SHIFT              ; hit_toks = hit_pages * 16
    mov     [rbp + SchedReq.prefill_done], eax
    mov     [rbp + SchedReq.seq_len], eax
    mov     rcx, [r12 + Scheduler.step_counter]
    mov     [rbp + SchedReq.admit_step], rcx
    mov     dword [rbp + SchedReq.state], REQ_STATE_PREFILLING

    dec     dword [r12 + Scheduler.n_waiting]
    inc     dword [r12 + Scheduler.n_active]
    mov     eax, eax
    add     [r12 + Scheduler.stat_radix_hits], rax

.admit_next:
    cmp     dword [sched_max_run], 0
    jne     .admit_capped_loop
    inc     ebx
    jmp     .admit_loop

    ; ========================================================================
    ; PASS 3: Schedule chunked PREFILLING requests with remaining token_budget
    ; Under MS_SPX_TP4: use full token_budget (4096) for pure prefill,
    ; and cap total batch to 2048 when decoding requests are active.
    ; ========================================================================
.pass3_prefill:
    xor     ebx, ebx                        ; slot r = 0
.pref_loop:
    mov     ecx, [r12 + Scheduler.token_budget]
%ifdef MS_SPX_TP4
    cmp     dword [r13 + SchedBatch.n_decode_reqs], 0
    je      .p3_bud_ok
    cmp     ecx, 1024
    jbe     .p3_bud_ok
    mov     ecx, 1024
.p3_bud_ok:
%endif
    mov     eax, [rsp + 0x00]               ; M_total
    cmp     eax, ecx
    jae     .finalize
    cmp     ebx, [r12 + Scheduler.max_reqs]
    jae     .finalize

    mov     rbp, rbx
    shl     rbp, 7
    add     rbp, [r12 + Scheduler.reqs]
    cmp     dword [rbp + SchedReq.state], REQ_STATE_PREFILLING
    jne     .pref_next

    ; rem = (prompt_len + gen_toks) - prefill_done
    mov     r14d, [rbp + SchedReq.prompt_len]
    add     r14d, [rbp + SchedReq.gen_toks]
    sub     r14d, [rbp + SchedReq.prefill_done]
    jbe     .pref_next

    ; chunk = min(rem, eff_budget - M_total)
    sub     ecx, [rsp + 0x00]
    cmp     r14d, ecx
    jbe     .pref_chk_pages
    mov     r14d, ecx

.pref_chk_pages:
    ; target_pages = (prefill_done + chunk + 15) >> 4
    mov     edx, [rbp + SchedReq.prefill_done]
    add     edx, r14d
    add     edx, 15
    shr     edx, KV_PAGE_SHIFT
    cmp     edx, [r12 + Scheduler.max_pages_req]
    jbe     .pref_ensure
    mov     edx, [r12 + Scheduler.max_pages_req]
    mov     r14d, edx
    shl     r14d, KV_PAGE_SHIFT
    sub     r14d, [rbp + SchedReq.prefill_done]
    jbe     .pref_next

.pref_ensure:
    mov     rdi, r12
    mov     esi, ebx
    xor     ecx, ecx                        ; allow_preempt = 0 (shrink chunk instead!)
    mov     r8, r13
    call    sched_ensure_pages
    test    eax, eax
    jns     .pref_emit

    ; Pool was tight -> shrink chunk to fit available pages in both pools
    mov     rdi, [r12 + Scheduler.full_pool]
    call    kv_pool_free_count
    mov     r15d, eax
    mov     rdi, [r12 + Scheduler.swa_pool]
    call    kv_pool_free_count
    cmp     eax, r15d
    cmova   eax, r15d                       ; eax = min(free_full, free_swa)

    mov     edx, [rbp + SchedReq.n_pages_alloc]
    add     edx, eax                        ; max_pages
    mov     ecx, edx
    shl     ecx, KV_PAGE_SHIFT              ; max_pos
    sub     ecx, [rbp + SchedReq.prefill_done]
    jle     .pref_next                      ; 0 tokens fit right now
    cmp     ecx, r14d
    jae     .pref_next
    mov     r14d, ecx

    mov     rdi, r12
    mov     esi, ebx
    xor     ecx, ecx
    mov     r8, r13
    call    sched_ensure_pages
    test    eax, eax
    js      .pref_next

.pref_emit:
    ; Emit r14d tok_meta entries: lo32 = prefill_done + k, hi32 = r
    mov     r15d, [rsp + 0x00]              ; tok_start = M_total
    mov     r8, [r13 + SchedBatch.tok_meta_ptr]
    test    r8, r8
    jz      .pref_emit_tiles
    mov     r9d, [rbp + SchedReq.prefill_done]
    xor     ecx, ecx
.pref_meta_lp:
    mov     eax, r9d
    add     eax, ecx
    mov     rdx, rbx
    shl     rdx, 32
    or      rax, rdx
    mov     edx, r15d
    add     edx, ecx
    mov     [r8 + rdx*8], rax
    inc     ecx
    cmp     ecx, r14d
    jb      .pref_meta_lp

.pref_emit_tiles:
    ; Emit ceil(chunk / 8) AttnTileDescs
    mov     r8, [r13 + SchedBatch.attn_tiles_ptr]
    test    r8, r8
    jz      .pref_record
    xor     ecx, ecx                        ; off = 0
.pref_tile_lp:
    cmp     ecx, r14d
    jae     .pref_record
    mov     eax, [r13 + SchedBatch.n_attn_tiles]
    cmp     eax, SCHED_MAX_ATTN_TILES
    jae     .pref_record
    mov     edx, r14d
    sub     edx, ecx
    cmp     edx, SCHED_ATTN_TILE_M
    jbe     .tile_m_ok
    mov     edx, SCHED_ATTN_TILE_M
.tile_m_ok:
    mov     r9, rax
    shl     r9, 4                           ; * 16
    mov     r10d, r15d
    add     r10d, ecx                       ; tok_offset = tok_start + off
    mov     [r8 + r9 + AttnTileDesc.tok_offset], r10d
    mov     r10d, [rbp + SchedReq.prefill_done]
    add     r10d, ecx                       ; seq_pos = prefill_done + off
    mov     [r8 + r9 + AttnTileDesc.seq_pos], r10d
    mov     [r8 + r9 + AttnTileDesc.req_slot], ebx
    mov     [r8 + r9 + AttnTileDesc.tile_m], edx
    inc     dword [r13 + SchedBatch.n_attn_tiles]
    add     ecx, edx
    jmp     .pref_tile_lp

.pref_record:
    mov     eax, [rsp + 0x04]               ; idx = n_reqs_in_batch
    mov     [r13 + SchedBatch.req_slots + rax*4], ebx
    mov     [r13 + SchedBatch.req_tok_start + rax*4], r15d
    mov     [r13 + SchedBatch.req_tok_count + rax*4], r14d

    mov     r8, [r13 + SchedBatch.q_offsets_ptr]
    test    r8, r8
    jz      .pref_seqlens
    mov     [r8 + rax*4], r15d
.pref_seqlens:
    mov     r8, [r13 + SchedBatch.seq_lens_ptr]
    test    r8, r8
    jz      .pref_upd
    mov     edx, [rbp + SchedReq.prefill_done]
    add     edx, r14d
    mov     [r8 + rax*4], edx

.pref_upd:
    inc     eax
    mov     [rsp + 0x04], eax
    mov     [rbp + SchedReq.pending_toks], r14d
    mov     [rbp + SchedReq.last_tok_start], r15d
    add     r15d, r14d
    mov     [rsp + 0x00], r15d
    inc     dword [r13 + SchedBatch.n_prefill_reqs]
    add     [r13 + SchedBatch.n_prefill_toks], r14d

    ; Selective LM head: only if this chunk completes prompt_len + gen_toks!
    mov     edx, [rbp + SchedReq.prefill_done]
    add     edx, r14d
    mov     ecx, [rbp + SchedReq.prompt_len]
    add     ecx, [rbp + SchedReq.gen_toks]
    cmp     edx, ecx
    jb      .pref_next
    inc     dword [r13 + SchedBatch.n_lmhead_toks]

.pref_next:
    inc     ebx
    jmp     .pref_loop

    ; ========================================================================
    ; FINALIZE BATCH
    ; ========================================================================
.finalize:
    mov     eax, [rsp + 0x00]               ; M_total
    mov     [r13 + SchedBatch.M_total], eax
    mov     edx, eax
    add     edx, 15
    and     edx, ~15
    mov     [r13 + SchedBatch.M_pad16], edx

    ; Final sentinel entry in q_offsets_ptr[n_reqs_in_batch] = M_total
    mov     r8, [r13 + SchedBatch.q_offsets_ptr]
    test    r8, r8
    jz      .inc_step
    mov     ecx, [rsp + 0x04]
    mov     [r8 + rcx*4], eax

.inc_step:
    inc     qword [r12 + Scheduler.step_counter]

    add     rsp, 40
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret

; ----------------------------------------------------------------------------
; i32 sched_step_complete(Scheduler *s [rdi], u32 slot_idx [esi],
; u32 accepted_len [edx], u32 is_eos [ecx])
; Advances prefill or speculative decode state for slot_idx:
; - PREFILLING: advances prefill_done/seq_len, evicts SWA window, commits
; full 16-tok blocks to RadixTree, transitions to DECODING (or FINISHED).
; - DECODING: advances seq_len/gen_toks by accepted_len (1..pending_toks),
; rolls back unused speculative tail pages, evicts SWA window (2048),
; commits newly completed 16-tok blocks to RadixTree, finishes on EOS/budget.
; Returns eax = new REQ_STATE_* (or -1 on invalid slot).
; ----------------------------------------------------------------------------
sched_step_complete:
    cmp     esi, [rdi + Scheduler.max_reqs]
    jae     .invalid

    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 24                         ; 6 pushes + 24B = 72B -> 16B aligned
    ; Stack locals:
    ; [rsp + 0x00] = bt_full_row (u64)
    ; [rsp + 0x08] = bt_swa_row (u64)

    mov     r12, rdi                        ; s
    mov     r13d, esi                       ; slot
    mov     r14d, edx                       ; accepted_len
    mov     r15d, ecx                       ; is_eos

    mov     rbp, r13
    shl     rbp, 7
    add     rbp, [r12 + Scheduler.reqs]

    mov     rdi, r12
    mov     esi, r13d
    call    sched_get_bt_rows
    mov     [rsp + 0x00], rax
    mov     [rsp + 0x08], rdx

    mov     eax, [rbp + SchedReq.state]
    cmp     eax, REQ_STATE_PREFILLING
    je      .complete_prefill
    cmp     eax, REQ_STATE_DECODING
    je      .complete_decode
    jmp     .ret_state

.complete_prefill:
    mov     ebx, [rbp + SchedReq.pending_toks]
    mov     dword [rbp + SchedReq.pending_toks], 0
    add     [rbp + SchedReq.prefill_done], ebx
    mov     eax, [rbp + SchedReq.prefill_done]
    mov     [rbp + SchedReq.seq_len], eax
    mov     ebx, ebx
    add     [r12 + Scheduler.stat_prefill_toks], rbx

    ; Evict rolled-over SWA pages outside window=2048
    mov     rdi, [r12 + Scheduler.swa_pool]
    test    rdi, rdi
    jz      .pref_commit
    mov     rsi, [rsp + 0x08]
    mov     edx, [rbp + SchedReq.seq_len]
    call    sched_swa_advance
    mov     eax, eax
    add     [r12 + Scheduler.stat_swa_evicted], rax

.pref_commit:
    ; Incrementally commit newly completed 16-tok pages to RadixTree
    mov     eax, [rbp + SchedReq.seq_len]
    shr     eax, KV_PAGE_SHIFT
    cmp     eax, [rbp + SchedReq.committed_pages]
    jbe     .pref_check_done
    mov     rdi, [r12 + Scheduler.radix]
    test    rdi, rdi
    jz      .pref_check_done
    mov     rsi, [rbp + SchedReq.tok_buf_ptr]
    test    rsi, rsi
    jz      .pref_check_done
    mov     edx, [rbp + SchedReq.seq_len]
    mov     rcx, [rsp + 0x00]
    mov     r8,  [rsp + 0x08]
    call    sched_radix_append
    cmp     eax, 0
    jl      .pref_check_done
    mov     eax, [rbp + SchedReq.seq_len]
    shr     eax, KV_PAGE_SHIFT
    mov     [rbp + SchedReq.committed_pages], eax
    inc     qword [r12 + Scheduler.stat_radix_commits]

.pref_check_done:
    mov     eax, [rbp + SchedReq.prefill_done]
    mov     edx, [rbp + SchedReq.prompt_len]
    add     edx, [rbp + SchedReq.gen_toks]
    cmp     eax, edx
    jb      .ret_state

    ; Prefill (or re-prefill after preemption) completed!
    test    r15d, r15d
    jnz     .do_finish
    mov     eax, [rbp + SchedReq.gen_toks]
    cmp     eax, [rbp + SchedReq.max_new_toks]
    jae     .do_finish
    mov     dword [rbp + SchedReq.state], REQ_STATE_DECODING
    jmp     .ret_state

.complete_decode:
    mov     ebx, [rbp + SchedReq.pending_toks]
    mov     dword [rbp + SchedReq.pending_toks], 0
    ; Clamp accepted_len to [0 .. pending_toks]
    cmp     r14d, ebx
    jbe     .acc_ok
    mov     r14d, ebx
.acc_ok:
    add     [rbp + SchedReq.seq_len], r14d
    add     [rbp + SchedReq.gen_toks], r14d
    mov     eax, r14d
    add     [r12 + Scheduler.stat_decode_toks], rax

    ; Speculative rollback: release any allocated tail pages >= ceil(seq_len / 16)
    mov     ebx, [rbp + SchedReq.seq_len]
    add     ebx, 15
    shr     ebx, KV_PAGE_SHIFT              ; keep_pages
.rb_loop:
    mov     ecx, [rbp + SchedReq.n_pages_alloc]
    cmp     ecx, ebx
    jbe     .rb_done
    dec     ecx
    mov     [rbp + SchedReq.n_pages_alloc], ecx

    ; Release bt_full_row[ecx]
    mov     rax, [rsp + 0x00]
    mov     esi, [rax + rcx*4]
    cmp     esi, RADIX_NULL
    je      .rb_swa
    mov     dword [rax + rcx*4], RADIX_NULL
    mov     rdi, [r12 + Scheduler.full_pool]
    push    rcx
    call    kv_pool_release
    pop     rcx

.rb_swa:
    mov     rax, [rsp + 0x08]
    mov     esi, [rax + rcx*4]
    cmp     esi, RADIX_NULL
    je      .rb_loop
    mov     dword [rax + rcx*4], RADIX_NULL
    mov     rdi, [r12 + Scheduler.swa_pool]
    call    kv_pool_release
    jmp     .rb_loop

.rb_done:
    ; SWA window=2048 rolling eviction
    mov     rdi, [r12 + Scheduler.swa_pool]
    test    rdi, rdi
    jz      .dec_commit
    mov     rsi, [rsp + 0x08]
    mov     edx, [rbp + SchedReq.seq_len]
    call    sched_swa_advance
    mov     eax, eax
    add     [r12 + Scheduler.stat_swa_evicted], rax

.dec_commit:
    ; Incremental RadixAttention commit of newly completed 16-tok pages
    mov     eax, [rbp + SchedReq.seq_len]
    shr     eax, KV_PAGE_SHIFT
    cmp     eax, [rbp + SchedReq.committed_pages]
    jbe     .dec_check_done
    mov     rdi, [r12 + Scheduler.radix]
    test    rdi, rdi
    jz      .dec_check_done
    mov     rsi, [rbp + SchedReq.tok_buf_ptr]
    test    rsi, rsi
    jz      .dec_check_done
    mov     edx, [rbp + SchedReq.seq_len]
    mov     rcx, [rsp + 0x00]
    mov     r8,  [rsp + 0x08]
    call    sched_radix_append
    cmp     eax, 0
    jl      .dec_check_done
    mov     eax, [rbp + SchedReq.seq_len]
    shr     eax, KV_PAGE_SHIFT
    mov     [rbp + SchedReq.committed_pages], eax
    inc     qword [r12 + Scheduler.stat_radix_commits]

.dec_check_done:
    test    r15d, r15d
    jnz     .do_finish
    mov     eax, [rbp + SchedReq.gen_toks]
    cmp     eax, [rbp + SchedReq.max_new_toks]
    jb      .ret_state

.do_finish:
    mov     rdi, r12
    mov     esi, r13d
    call    sched_finish_slot

.ret_state:
    mov     eax, [rbp + SchedReq.state]
    add     rsp, 24
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret

.invalid:
    mov     eax, -1
    ret

; Cancel an owned request when no batch is in flight. Never commit a
; pending chunk. Leave a finished slot for the usual response and reap.
; rdi = scheduler, esi = slot. A second call has no effect.
global sched_cancel_req
sched_cancel_req:
    cmp     esi, [rdi + Scheduler.max_reqs]
    jae     .done
    mov     eax, esi
    shl     rax, 7
    add     rax, [rdi + Scheduler.reqs]
    mov     edx, [rax + SchedReq.state]
    cmp     edx, REQ_STATE_WAITING
    je      .waiting
    cmp     edx, REQ_STATE_PREFILLING
    je      .active
    cmp     edx, REQ_STATE_DECODING
    jne     .done
.active:
    push    rdi
    push    rax
    sub     rsp, 8
    call    sched_release_slot_pages
    add     rsp, 8
    pop     rax
    pop     rdi
    dec     dword [rdi + Scheduler.n_active]
    jmp     .finish
.waiting:
    ; Initial waiting slots have no pages. Preemption releases all pages
    ; and unpins the prefix before it makes a slot wait again.
    dec     dword [rdi + Scheduler.n_waiting]
.finish:
    mov     dword [rax + SchedReq.pending_toks], 0
    mov     dword [rax + SchedReq.state], REQ_STATE_FINISHED
    inc     dword [rdi + Scheduler.n_finished_total]
.done:
    ret

; ----------------------------------------------------------------------------
; Internal helper: same ABI as radix_insert, plus rbp = current SchedReq*.
; Resumes from the request's cached leaf cursor when no tree eviction has
; occurred since the last commit. Cached admissions start with an empty cursor
; so the first commit performs a full walk (handling any SWA refill).
; ----------------------------------------------------------------------------
sched_radix_append:
    xor     r9d, r9d
    mov     eax, [rbp + SchedReq.radix_cursor_tail]
    test    eax, eax
    jz      .insert
    mov     r10d, [rbp + SchedReq.radix_cursor_epoch]
    ; Full 64-bit compare invalidates reuse on any eviction and safely
    ; disables cursor reuse after 2^32 lifetime evictions.
    cmp     r10, [rdi + RadixTree.stat_evictions]
    jne     .insert
    mov     r9d, [rbp + SchedReq.committed_pages]
    shl     r9, 32
    or      r9, rax
.insert:
    push    rdi
    call    radix_insert_resume
    pop     rdi
    ; Failure (-1) stores 0, clearing the cursor even after partial insertion.
    lea     ecx, [rax + 1]
    mov     [rbp + SchedReq.radix_cursor_tail], ecx
    mov     ecx, [rdi + RadixTree.stat_evictions]
    mov     [rbp + SchedReq.radix_cursor_epoch], ecx
    ret

; ----------------------------------------------------------------------------
; Internal helper: same ABI as kv_hybrid_evict_swa_window, plus rbp = SchedReq*.
; Once a commit cursor is active, all pages strictly below
; committed_pages - ceil(KV_SWA_WINDOW_DEFAULT / KV_PAGE_SIZE) are already null.
; Shift both the block-table pointer and seq_len by the same number of pages to
; preserve exact release order and partial-tail handling.
; ----------------------------------------------------------------------------
sched_swa_advance:
    cmp     dword [rbp + SchedReq.radix_cursor_tail], 0
    je      kv_hybrid_evict_swa_window
    mov     eax, [rbp + SchedReq.committed_pages]
    sub     eax, ((KV_SWA_WINDOW_DEFAULT + KV_PAGE_SIZE - 1) >> KV_PAGE_SHIFT)
    jbe     kv_hybrid_evict_swa_window
    lea     rsi, [rsi + rax*4]
    shl     eax, KV_PAGE_SHIFT
    sub     edx, eax
    jmp     kv_hybrid_evict_swa_window

section .note.GNU-stack noalloc noexec nowrite progbits
