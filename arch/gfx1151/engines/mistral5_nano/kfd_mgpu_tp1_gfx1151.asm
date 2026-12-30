; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; arch/gfx1151/engines/mistral5_nano/kfd_mgpu_tp1_gfx1151.asm
;
; Thin TP=1 adapter implementing the exact kfd_mgpu_* ABI backed by single-GPU
; arch/gfx1151/runtime/kfd.asm on AMD Strix Halo (gfx1151, unified 128 GiB).
;
; Key Strix Halo properties leveraged:
;   - Large-BAR APU unified memory: KFD_ALLOC_VRAM_PUBLIC maps every VRAM BO
;     into both CPU and GPU at the same VA, so kfd_mgpu_upload/download are
;     direct CPU copies (zero SDMA staging, and does not force early queue
;     creation before the 40 GiB weight allocations).
;   - kfd_mgpu_alloc_shared_wb allocates WB-cached coherent GTT (no UNCACHED
;     bit), giving full DDR5 bandwidth for safetensors_m5's 2-thread AVX2
;     upload staging buffer.
;   - kfd_mgpu_load_code copies the 256B-aligned kernel code arena into
;     executable coherent GTT (CPU+GPU accessible) and records host->GPU VA
;     remapping for kfd_mgpu_enqueue*.
; ============================================================================

bits 64
default rel
%include "kfd_consts.inc"

%ifndef KFD_MGPU_ALL_VISIBLE
%define KFD_MGPU_ALL_VISIBLE    (1 << 31)
%endif

%define TP1_MAX_ARENAS          4

extern kfd_init
extern kfd_alloc
%define kfd_enqueue kfd_enqueue_checked
extern kfd_enqueue
extern kfd_kick
extern kfd_sync
extern kfd_fini

global kfd_mgpu_init
global kfd_mgpu_count
global kfd_mgpu_p2p
global kfd_mgpu_vram_bytes
global kfd_mgpu_dev0_info
global kfd_mgpu_alloc_vram
global kfd_mgpu_alloc_vram_p2p
global kfd_mgpu_alloc_gtt
global kfd_mgpu_alloc_shared
global kfd_mgpu_alloc_shared_wb
global kfd_mgpu_alloc_raw
global kfd_mgpu_upload
global kfd_mgpu_download
global kfd_mgpu_load_code
global kfd_mgpu_enqueue
global kfd_mgpu_enqueue_nobar
global kfd_mgpu_enqueue_sys
global kfd_mgpu_kick
global kfd_mgpu_kick_all
global kfd_mgpu_sync
global kfd_mgpu_sync_all
global kfd_mgpu_fini

section .bss align=16
tp1_inited:     resd 1
tp1_queued:     resd 1
arena_count:    resd 1
_pad0:          resd 1
arena_base:     resq TP1_MAX_ARENAS
arena_bytes:    resq TP1_MAX_ARENAS
arena_code_va:  resq TP1_MAX_ARENAS

section .text

; ----------------------------------------------------------------------------
; kfd_mgpu_init(edi = n) -> rax (0 ok, <0 error)
; Accepts n=1 or n=KFD_MGPU_ALL_VISIBLE.
; ----------------------------------------------------------------------------
kfd_mgpu_init:
    cmp dword [tp1_inited], 0
    jne .bad
    cmp edi, 1
    je .go
    cmp edi, KFD_MGPU_ALL_VISIBLE
    jne .bad
.go:
    call kfd_init
    test rax, rax
    js .ret
    mov dword [tp1_inited], 1
    mov dword [tp1_queued], 0
    mov dword [arena_count], 0
    xor eax, eax
.ret:
    ret
.bad:
    mov rax, -1
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_count() -> eax (1 if initialized, else 0)
; ----------------------------------------------------------------------------
kfd_mgpu_count:
    mov eax, [tp1_inited]
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_p2p(edi = from, esi = to) -> eax = 0 (single GPU)
; ----------------------------------------------------------------------------
kfd_mgpu_p2p:
    xor eax, eax
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_alloc_vram_p2p(edi = owner, rsi = bytes) -> rax = 0 (single GPU)
; ----------------------------------------------------------------------------
kfd_mgpu_alloc_vram_p2p:
    xor eax, eax
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_vram_bytes(edi = gpu) -> rax = 0 (unified APU: no discrete VRAM cap)
; ----------------------------------------------------------------------------
kfd_mgpu_vram_bytes:
    xor eax, eax
    ret

; kfd_mgpu_dev0_info(rdi=&fd_kfd, rsi=&gpu_id, rdx=&cwsr_size, rcx=&ctl_size) -> -1 (APU)
kfd_mgpu_dev0_info:
    mov eax, -1
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_alloc_vram(edi = gpu, rsi = bytes) -> rax = va (0 on fail)
; Uses KFD_ALLOC_VRAM_PUBLIC so APU memory is CPU+GPU mapped at identical VA.
; ----------------------------------------------------------------------------
kfd_mgpu_alloc_vram:
    cmp dword [tp1_inited], 0
    je .fail
    test edi, edi
    jnz .fail
    test rsi, rsi
    jz .fail
    mov rdi, rsi
    mov rsi, KFD_ALLOC_VRAM_PUBLIC
    jmp kfd_alloc
.fail:
    xor eax, eax
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_alloc_gtt(edi = gpu, rsi = bytes) -> rax = va (0 on fail)
; ----------------------------------------------------------------------------
kfd_mgpu_alloc_gtt:
    cmp dword [tp1_inited], 0
    je .fail
    test edi, edi
    jnz .fail
    test rsi, rsi
    jz .fail
    mov rdi, rsi
    mov rsi, (KFD_MEM_GTT | KFD_MEM_WRITABLE | KFD_MEM_PUBLIC)
    jmp kfd_alloc
.fail:
    xor eax, eax
    ret

; kfd_mgpu_alloc_raw(edi = gpu, rsi = bytes, edx = kfd_flags) -> rax = va (0 on fail)
kfd_mgpu_alloc_raw:
    cmp dword [tp1_inited], 0
    je .raw_fail
    test edi, edi
    jnz .raw_fail
    test rsi, rsi
    jz .raw_fail
    mov rdi, rsi
    mov esi, edx
    jmp kfd_alloc
.raw_fail:
    xor eax, eax
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_alloc_shared(rdi = bytes) -> rax = va (0 on fail)
; Coherent uncached executable GTT, padded + zeroed trailing guard page.
; ----------------------------------------------------------------------------
kfd_mgpu_alloc_shared:
    mov rsi, KFD_ALLOC_GTT_EXEC
    jmp alloc_shared_common

; ----------------------------------------------------------------------------
; kfd_mgpu_alloc_shared_wb(rdi = bytes) -> rax = va (0 on fail)
; Coherent WB-cached GTT (no KFD_MEM_UNCACHED), padded + zeroed guard page.
; ----------------------------------------------------------------------------
kfd_mgpu_alloc_shared_wb:
    mov rsi, (KFD_MEM_GTT | KFD_MEM_WRITABLE | KFD_MEM_PUBLIC | KFD_MEM_COHERENT)

alloc_shared_common:
    cmp dword [tp1_inited], 0
    je .fail
    test rdi, rdi
    jz .fail
    push rbx
    push r12
    add rdi, 4095
    jc .fail_pop
    and rdi, -4096
    add rdi, 4096               ; +1 guard page (matches kfd_mgpu.asm)
    jc .fail_pop
    mov r12, rdi
    call kfd_alloc              ; rdi = size, rsi = flags -> rax = va
    test rax, rax
    jz .fail_pop
    mov rbx, rax
    ; Zero trailing 4096-byte guard page
    lea rdi, [rbx + r12 - 4096]
    xor eax, eax
    mov ecx, (4096 / 8)
    rep stosq
    mov rax, rbx
    pop r12
    pop rbx
    ret
.fail_pop:
    pop r12
    pop rbx
.fail:
    xor eax, eax
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_upload(edi = gpu, rsi = gpu_dst, rdx = host_src, rcx = bytes) -> 0/-1
; Direct CPU copy into CPU-mapped APU VRAM/GTT (syncs first if work queued).
; ----------------------------------------------------------------------------
kfd_mgpu_upload:
    cmp dword [tp1_inited], 0
    je .bad
    test edi, edi
    jnz .bad
    test rcx, rcx
    jz .ok
    test rsi, rsi
    jz .bad
    test rdx, rdx
    jz .bad
    cmp dword [tp1_queued], 0
    je .do_copy
    push rsi
    push rdx
    push rcx
    call kfd_sync
    test rax, rax
    js .sync_bad
    mov dword [tp1_queued], 0
    pop rcx
    pop rdx
    pop rsi
.do_copy:
    mov rdi, rsi                ; dst = gpu_dst (CPU-mapped)
    mov rsi, rdx                ; src = host_src
    mov rax, rcx
    shr rcx, 3
    rep movsq
    mov ecx, eax
    and ecx, 7
    rep movsb
    sfence
.ok:
    xor eax, eax
    ret
.sync_bad:
    mov dword [tp1_queued], 0
    pop rcx
    pop rdx
    pop rsi
.bad:
    mov rax, -1
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_download(edi = gpu, rsi = host_dst, rdx = gpu_src, rcx = bytes) -> 0/-1
; Syncs queued GPU work (if any) then reads directly from CPU-mapped APU BO.
; ----------------------------------------------------------------------------
kfd_mgpu_download:
    cmp dword [tp1_inited], 0
    je .bad
    test edi, edi
    jnz .bad
    test rcx, rcx
    jz .ok
    test rsi, rsi
    jz .bad
    test rdx, rdx
    jz .bad
    cmp dword [tp1_queued], 0
    je .do_copy
    push rsi
    push rdx
    push rcx
    call kfd_sync
    test rax, rax
    js .sync_bad
    mov dword [tp1_queued], 0
    pop rcx
    pop rdx
    pop rsi
.do_copy:
    lfence
    mov rdi, rsi                ; dst = host_dst
    mov rsi, rdx                ; src = gpu_src (CPU-mapped)
    mov rax, rcx
    shr rcx, 3
    rep movsq
    mov ecx, eax
    and ecx, 7
    rep movsb
.ok:
    xor eax, eax
    ret
.sync_bad:
    mov dword [tp1_queued], 0
    pop rcx
    pop rdx
    pop rsi
.bad:
    mov rax, -1
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_load_code(rdi = host_base, rsi = bytes) -> 0/-1
; Copies 256B-aligned kernel arena into executable coherent GTT and records
; host->GPU descriptor VA translation. Does NOT start the GPU queue.
; ----------------------------------------------------------------------------
kfd_mgpu_load_code:
    cmp dword [tp1_inited], 0
    je .bad
    mov eax, [arena_count]
    cmp eax, TP1_MAX_ARENAS
    jae .bad
    test rdi, rdi
    jz .bad
    test dil, 255
    jnz .bad
    cmp rsi, 256
    jb .bad
    push rbx
    push r12
    push r13
    mov r12, rdi                ; host_base
    mov r13, rsi                ; bytes
    lea rdi, [r13 + 4096]
    mov rsi, (KFD_ALLOC_VRAM_PUBLIC | KFD_MEM_EXECUTABLE)
    call kfd_alloc
    test rax, rax
    jz .bad_pop
    mov rbx, rax                ; gpu_code_va (also CPU-mapped)
    ; Copy kernel arena bytes
    mov rdi, rbx
    mov rsi, r12
    mov rcx, r13
    shr rcx, 3
    rep movsq
    mov rcx, r13
    and rcx, 7
    rep movsb
    sfence
    mov eax, [arena_count]
    lea rdx, [arena_base]
    mov [rdx + rax*8], r12
    lea rdx, [arena_bytes]
    mov [rdx + rax*8], r13
    lea rdx, [arena_code_va]
    mov [rdx + rax*8], rbx
    inc dword [arena_count]
    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret
.bad_pop:
    pop r13
    pop r12
    pop rbx
.bad:
    mov rax, -1
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_enqueue{,_nobar,_sys}(edi=gpu, rsi=host_desc, rdx=ka_va,
;                                ecx=grid_x, r8d=block_x, r9d=lds_bytes) -> 0/-1
; Translates host_desc -> gpu_desc_va via arena table and calls kfd_enqueue.
; ----------------------------------------------------------------------------
kfd_mgpu_enqueue_nobar:
    xor r11d, r11d
    jmp enqueue_common
kfd_mgpu_enqueue_sys:
    mov r11d, 2
    jmp enqueue_common
kfd_mgpu_enqueue:
    mov r11d, 1

enqueue_common:
    cmp dword [tp1_inited], 0
    je .bad
    test edi, edi
    jnz .bad
    test rsi, rsi
    jz .bad
    test ecx, ecx
    jz .bad
    test r8d, r8d
    jz .bad

    ; Remap host descriptor VA (rsi) -> GPU code arena VA if registered
    mov r10d, [arena_count]
    lea rax, [arena_base]
    lea rdi, [arena_bytes]
.lookup:
    test r10d, r10d
    jz .direct
    dec r10d
    push rcx
    mov rcx, rsi
    sub rcx, [rax + r10*8]
    cmp rcx, [rdi + r10*8]
    jae .next_arena
    lea rax, [arena_code_va]
    add rcx, [rax + r10*8]
    mov rdi, rcx                ; rdi = translated gpu_desc_va
    pop rcx
    jmp .dispatch
.next_arena:
    pop rcx
    jmp .lookup
.direct:
    mov rdi, rsi                ; unregistered (e.g., already in GTT)

.dispatch:
    ; Map args to kfd_enqueue(rdi=desc, rsi=ka, edx=grid_x, ecx=block_x, r8d=lds, r9d=bar)
    mov rsi, rdx                ; kernarg_va
    mov edx, ecx                ; grid_x
    mov ecx, r8d                ; block_x
    mov r8d, r9d                ; lds_bytes
    mov r9d, r11d               ; barrier_flag (0/1/2)
    call kfd_enqueue
    inc dword [tp1_queued]
    xor eax, eax
    ret
.bad:
    mov rax, -1
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_kick / kfd_mgpu_kick_all
; ----------------------------------------------------------------------------
kfd_mgpu_kick:
    cmp dword [tp1_inited], 0
    je tp1_err_ret
    test edi, edi
    jnz tp1_err_ret
kfd_mgpu_kick_all:
    cmp dword [tp1_inited], 0
    je .done
    call kfd_kick
.done:
    xor eax, eax
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_sync / kfd_mgpu_sync_all -> 0 ok, -1 timeout
; ----------------------------------------------------------------------------
kfd_mgpu_sync:
    cmp dword [tp1_inited], 0
    je tp1_err_ret
    test edi, edi
    jnz tp1_err_ret
kfd_mgpu_sync_all:
    cmp dword [tp1_inited], 0
    je tp1_err_ret
    call kfd_sync
    test rax, rax
    js .sync_err
    mov dword [tp1_queued], 0
    ret
.sync_err:
    mov dword [tp1_queued], 0
    ret

tp1_err_ret:
    mov rax, -1
    ret

; ----------------------------------------------------------------------------
; kfd_mgpu_fini() -> void
; ----------------------------------------------------------------------------
kfd_mgpu_fini:
    cmp dword [tp1_inited], 0
    je .done
    call kfd_fini
    mov dword [tp1_inited], 0
    mov dword [tp1_queued], 0
    mov dword [arena_count], 0
.done:
    ret
