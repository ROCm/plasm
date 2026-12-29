; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; serving/ws_kfd_copy.asm
; Zero-Libc Dedicated Async KFD Copy Queue (Queue #2) for Weight Streaming.
;
; Implements the WsConfig copy backend callbacks (System V ABI):
;   ws_kfd_copy_init(ctx, k_stream_copy_desc_va, wgs_shift) -> i32
;   ws_kfd_copy_submit(ctx, src_va, dst_va, bytes) -> u64 ticket
;   ws_kfd_copy_flush(ctx)
;   ws_kfd_copy_done(ctx) -> u64 completed_ticket
;   ws_kfd_copy_fini(ctx)
;
; Runs k_stream_copy on its own independent KFD compute queue so Pool B (GTT)
; -> Pool A (VRAM) transfers overlap asynchronously with the main inference
; compute queue.
; ============================================================================

bits 64
default rel

%include "kfd_consts.inc"

%ifndef SYS_exit_group
%define SYS_exit_group          231
%endif
%ifndef KFD_ALLOC_GTT_CACHED
%define KFD_ALLOC_GTT_CACHED    (KFD_MEM_GTT | KFD_MEM_WRITABLE | KFD_MEM_PUBLIC | KFD_MEM_COHERENT)
%endif
%ifndef PM4_GCR_GL2_ONLY
%define PM4_GCR_GL2_ONLY        0x0001C3F0
%endif
%ifndef PM4_RELEASE_MEM_HDR
%define PM4_RELEASE_MEM_HDR     0xC0064900
%endif
%ifndef PM4_RELEASE_MEM_DW1
%define PM4_RELEASE_MEM_DW1     0x06600514
%endif
%ifndef PM4_RELEASE_MEM_DW2
%define PM4_RELEASE_MEM_DW2     0x40000000
%endif
%ifndef PM4_DISPATCH_DIRECT_SC
%define PM4_DISPATCH_DIRECT_SC  0xC0031502
%endif
%ifndef PM4_DISPATCH_INIT_WAVE32
%define PM4_DISPATCH_INIT_WAVE32 0x00008005
%endif

%define WS_COPY_RING_SIZE       65536           ; 16384 dwords
%define WS_COPY_RING_DW         16384
%define WS_COPY_MAX_JOBS        2048            ; 64 KiB job ring (32 B/job)
%define WS_COPY_MAX_BATCHES     256             ; 256 kernarg slots (16 B/slot)
%define WS_COPY_CWSR_ALLOC_SZ   0x1d57000       ; matches gfx1201 kfd.asm
%define WS_COPY_CWSR_SIZE       0x1d47000
%define WS_COPY_CTL_STACK_SZ    0x7000
%define WS_COPY_TIMEOUT_NS      15000000000     ; 15 s monotonic wait deadline

struc WsKfdCopy
    .fd_kfd:            resd 1      ; +0x00
    .gpu_id:            resd 1      ; +0x04
    .queue_id:          resd 1      ; +0x08
    .wgs_shift:         resd 1      ; +0x0C
    .va_ring:           resq 1      ; +0x10
    .va_ptrs:           resq 1      ; +0x18
    .va_eop:            resq 1      ; +0x20
    .va_cwsr:           resq 1      ; +0x28
    .va_sig:            resq 1      ; +0x30 coherent GTT u64 completion ticket
    .doorbell_ptr:      resq 1      ; +0x38 BAR2 doorbell mapping
    .va_jobs:           resq 1      ; +0x40 WsCopyJob[WS_COPY_MAX_JOBS]
    .va_kargs:          resq 1      ; +0x48 kernarg[WS_COPY_MAX_BATCHES] (16 B each)
    .wptr_val:          resq 1      ; +0x50 monotonic dword write pointer
    .next_ticket:       resq 1      ; +0x58 monotonic copy ticket counter
    .job_cursor:        resd 1      ; +0x60 current job index in va_jobs ring
    .open_start:        resd 1      ; +0x64 start index of open batch
    .open_count:        resd 1      ; +0x68 jobs in open batch
    .karg_cursor:       resd 1      ; +0x6C kernarg slot cursor (0..255)
    .open_last_ticket:  resq 1      ; +0x70 ticket of last job in open batch
    .doorbell_mmap:     resq 1      ; +0x78 page-aligned base for munmap
endstruc                            ; 128 bytes

%ifdef WS_KFD_MGPU
extern kfd_mgpu_dev0_info
extern kfd_mgpu_alloc_raw
%else
extern kfd_alloc
extern kfd_get_device_info
%endif

section .rodata

m_ws_copy_timeout:  db '[ws_kfd_copy] TIMEOUT waiting for copy queue', 10
m_ws_copy_timeout_len equ $ - m_ws_copy_timeout

section .text

ws_copy_mono_ns:
    sub rsp, 24
    mov edi, CLOCK_MONOTONIC
    mov rsi, rsp
    mov eax, SYS_clock_gettime
    syscall
    imul rax, [rsp], 1000000000
    add rax, [rsp + 8]
    add rsp, 24
    ret

; Fail-fast on Queue #2 GPU hang so committed copy tickets are never dropped silently.
ws_copy_fatal_timeout:
    mov edi, 2
    lea rsi, [m_ws_copy_timeout]
    mov edx, m_ws_copy_timeout_len
    mov eax, SYS_write
    syscall
    mov edi, 124
    mov eax, SYS_exit_group
    syscall

global ws_kfd_copy_init
global ws_kfd_copy_submit
global ws_kfd_copy_flush
global ws_kfd_copy_done
global ws_kfd_copy_fini

; ============================================================================
; i32 ws_kfd_copy_init(WsKfdCopy *ctx [rdi], u64 desc_va [rsi], u32 wgs_shift [edx])
; ============================================================================
ws_kfd_copy_init:
    push rbx
    push r12
    push r13
    sub rsp, 128                    ; ioctl buffer (96 B) + locals
    mov rbx, rdi
    mov r12, rsi                    ; k_stream_copy AMDHSA descriptor VA
    mov r13d, edx                   ; wgs_shift (default 3 = 8 WGs/job)
    test r13d, r13d
    jnz .ws_ok
    mov r13d, 3
.ws_ok:
    ; Zero ctx (128 B)
    mov rdi, rbx
    xor eax, eax
    mov ecx, WsKfdCopy_size / 8
    rep stosq
    mov [rbx + WsKfdCopy.wgs_shift], r13d

%ifdef WS_KFD_MGPU
    lea rdi, [rbx + WsKfdCopy.fd_kfd]
    lea rsi, [rbx + WsKfdCopy.gpu_id]
    lea rdx, [rsp + 104]            ; cwsr_size
    lea rcx, [rsp + 108]            ; ctl_size
    call kfd_mgpu_dev0_info
    test eax, eax
    js .fail
    mov eax, [rsp + 104]
    test eax, eax
    jnz .cwsr_sz_ok
    mov eax, WS_COPY_CWSR_SIZE
    mov [rsp + 104], eax
.cwsr_sz_ok:
    mov eax, [rsp + 108]
    test eax, eax
    jnz .ctl_sz_ok
    mov dword [rsp + 108], WS_COPY_CTL_STACK_SZ
.ctl_sz_ok:

    xor edi, edi
    mov rsi, WS_COPY_RING_SIZE
    mov edx, KFD_ALLOC_GTT_EXEC
    call kfd_mgpu_alloc_raw
    test rax, rax
    jz .fail
    mov [rbx + WsKfdCopy.va_ring], rax

    xor edi, edi
    mov rsi, 4096
    mov edx, KFD_ALLOC_GTT_COHERENT
    call kfd_mgpu_alloc_raw
    test rax, rax
    jz .fail
    mov [rbx + WsKfdCopy.va_ptrs], rax

    xor edi, edi
    mov rsi, 4096
    mov edx, (KFD_ALLOC_VRAM | KFD_MEM_EXECUTABLE)
    call kfd_mgpu_alloc_raw
    test rax, rax
    jz .fail
    mov [rbx + WsKfdCopy.va_eop], rax

    xor edi, edi
    mov esi, [rsp + 104]
    add rsi, 0x10FFF
    and rsi, -4096
    mov edx, KFD_ALLOC_GTT_CACHED
    call kfd_mgpu_alloc_raw
    test rax, rax
    jz .fail
    mov [rbx + WsKfdCopy.va_cwsr], rax

    xor edi, edi
    mov rsi, 4096
    mov edx, KFD_ALLOC_GTT_COHERENT
    call kfd_mgpu_alloc_raw
    test rax, rax
    jz .fail
    mov [rbx + WsKfdCopy.va_sig], rax

    xor edi, edi
    mov rsi, WS_COPY_MAX_JOBS * 32
    mov edx, KFD_ALLOC_GTT_COHERENT
    call kfd_mgpu_alloc_raw
    test rax, rax
    jz .fail
    mov [rbx + WsKfdCopy.va_jobs], rax

    xor edi, edi
    mov rsi, WS_COPY_MAX_BATCHES * 16
    mov edx, KFD_ALLOC_GTT_COHERENT
    call kfd_mgpu_alloc_raw
    test rax, rax
    jz .fail
    mov [rbx + WsKfdCopy.va_kargs], rax
%else
    mov dword [rsp + 104], WS_COPY_CWSR_SIZE
    mov dword [rsp + 108], WS_COPY_CTL_STACK_SZ

    lea rdi, [rbx + WsKfdCopy.fd_kfd]
    lea rsi, [rbx + WsKfdCopy.gpu_id]
    call kfd_get_device_info

    ; Allocate PM4 ring, ptrs, EOP, CWSR, sig, jobs, kargs
    mov rdi, WS_COPY_RING_SIZE
    mov rsi, KFD_ALLOC_GTT_EXEC
    call kfd_alloc
    test rax, rax
    jz .fail
    mov [rbx + WsKfdCopy.va_ring], rax

    mov rdi, 4096
    mov rsi, KFD_ALLOC_GTT_COHERENT
    call kfd_alloc
    test rax, rax
    jz .fail
    mov [rbx + WsKfdCopy.va_ptrs], rax

    mov rdi, 4096
    mov rsi, KFD_ALLOC_GTT_EXEC
    call kfd_alloc
    test rax, rax
    jz .fail
    mov [rbx + WsKfdCopy.va_eop], rax

    mov rdi, WS_COPY_CWSR_ALLOC_SZ
    mov rsi, KFD_ALLOC_GTT_CACHED
    call kfd_alloc
    test rax, rax
    jz .fail
    mov [rbx + WsKfdCopy.va_cwsr], rax

    mov rdi, 4096
    mov rsi, KFD_ALLOC_GTT_COHERENT
    call kfd_alloc
    test rax, rax
    jz .fail
    mov [rbx + WsKfdCopy.va_sig], rax

    mov rdi, WS_COPY_MAX_JOBS * 32
    mov rsi, KFD_ALLOC_GTT_COHERENT
    call kfd_alloc
    test rax, rax
    jz .fail
    mov [rbx + WsKfdCopy.va_jobs], rax

    mov rdi, WS_COPY_MAX_BATCHES * 16
    mov rsi, KFD_ALLOC_GTT_COHERENT
    call kfd_alloc
    test rax, rax
    jz .fail
    mov [rbx + WsKfdCopy.va_kargs], rax
%endif

    ; Zero ring, ptrs, sig
    mov rdi, [rbx + WsKfdCopy.va_ring]
    xor eax, eax
    mov ecx, WS_COPY_RING_SIZE / 8
    rep stosq
    mov rdi, [rbx + WsKfdCopy.va_ptrs]
    mov ecx, 4096 / 8
    rep stosq
    mov rdi, [rbx + WsKfdCopy.va_sig]
    mov ecx, 4096 / 8
    rep stosq

    ; Zero ioctl buffer (96 B; preserve locals at [rsp+104..111])
    mov rdi, rsp
    xor eax, eax
    mov ecx, 12
    rep stosq

    mov rax, [rbx + WsKfdCopy.va_ring]
    mov [rsp + 0], rax
    mov rax, [rbx + WsKfdCopy.va_ptrs]
    mov [rsp + 8], rax
    add rax, 0x40
    mov [rsp + 16], rax
    mov dword [rsp + 32], WS_COPY_RING_SIZE
    mov eax, [rbx + WsKfdCopy.gpu_id]
    mov [rsp + 36], eax
    mov dword [rsp + 40], KFD_QUEUE_TYPE_COMPUTE
    mov dword [rsp + 44], 100
    mov dword [rsp + 48], 7
    mov rax, [rbx + WsKfdCopy.va_eop]
    mov [rsp + 56], rax
    mov qword [rsp + 64], 4096
    mov rax, [rbx + WsKfdCopy.va_cwsr]
    mov [rsp + 72], rax
    mov eax, [rsp + 104]
    mov [rsp + 80], eax
    mov eax, [rsp + 108]
    mov [rsp + 84], eax

    mov edi, [rbx + WsKfdCopy.fd_kfd]
    mov esi, AMDKFD_IOC_CREATE_QUEUE
    mov rdx, rsp
    mov eax, SYS_ioctl
    syscall
    test rax, rax
    js .fail_raw

    mov eax, [rsp + 52]
    mov [rbx + WsKfdCopy.queue_id], eax

    ; Map BAR2 doorbell page (8 KiB aperture alignment; matches kfd_mgpu.asm)
    mov r8, [rsp + 24]              ; doorbell_offset
    mov r9, r8
    and r9, -8192
    and r8, 8191
    push r8
    xor edi, edi
    mov rsi, 8192
    mov edx, PROT_READ | PROT_WRITE
    mov r10d, MAP_SHARED
    mov r8d, [rbx + WsKfdCopy.fd_kfd]
    mov eax, SYS_mmap
    syscall
    pop r8
    cmp rax, -4095
    jae .fail_destroy_q
    mov [rbx + WsKfdCopy.doorbell_mmap], rax
    add rax, r8
    mov [rbx + WsKfdCopy.doorbell_ptr], rax

    ; Emit invariant GFX12 SH compute registers + k_stream_copy PGM ONCE
    mov rcx, [rbx + WsKfdCopy.va_ring]
    mov dword [rcx +  0*4], 0xC0017602
    mov dword [rcx +  1*4], SH_COMPUTE_PGM_RSRC3
    mov eax, [r12 + 0x2C]           ; rsrc3 from AMDHSA descriptor (or 0x10)
    test eax, eax
    jnz .r3_ok
    mov eax, 0x10
.r3_ok:
    mov dword [rcx +  2*4], eax

    mov dword [rcx +  3*4], 0xC0017602
    mov dword [rcx +  4*4], SH_COMPUTE_TMPRING_SIZE
    mov dword [rcx +  5*4], 0

    mov dword [rcx +  6*4], 0xC0037602
    mov dword [rcx +  7*4], SH_COMPUTE_RESTART_X
    mov dword [rcx +  8*4], 0
    mov dword [rcx +  9*4], 0
    mov dword [rcx + 10*4], 0

    mov dword [rcx + 11*4], 0xC0017602
    mov dword [rcx + 12*4], SH_COMPUTE_RESOURCE_LIMITS
    mov dword [rcx + 13*4], 0

    mov dword [rcx + 14*4], 0xC0087602
    mov dword [rcx + 15*4], SH_COMPUTE_START_X
    mov dword [rcx + 16*4], 0
    mov dword [rcx + 17*4], 0
    mov dword [rcx + 18*4], 0
    mov dword [rcx + 19*4], 256     ; NUM_THREAD_X = 256
    mov dword [rcx + 20*4], 1
    mov dword [rcx + 21*4], 1
    mov dword [rcx + 22*4], 0
    mov dword [rcx + 23*4], 0

    ; PGM_LO / PGM_HI = (desc_va + 256) >> 8
    lea rax, [r12 + 256]
    shr rax, 8
    mov dword [rcx + 24*4], 0xC0027602
    mov dword [rcx + 25*4], SH_COMPUTE_PGM_LO
    mov dword [rcx + 26*4], eax
    shr rax, 32
    mov dword [rcx + 27*4], eax

    ; PGM_RSRC1 / PGM_RSRC2 from descriptor (+0x30, +0x34)
    mov dword [rcx + 28*4], 0xC0027602
    mov dword [rcx + 29*4], SH_COMPUTE_PGM_RSRC1
    mov eax, [r12 + 0x30]
    mov dword [rcx + 30*4], eax
    mov eax, [r12 + 0x34]
    mov dword [rcx + 31*4], eax

    mov qword [rbx + WsKfdCopy.wptr_val], 32
    sfence
    mov rax, [rbx + WsKfdCopy.va_ptrs]
    mov qword [rax], 32
    sfence
    mov rax, [rbx + WsKfdCopy.doorbell_ptr]
    mov qword [rax], 32
    sfence

    xor eax, eax
    add rsp, 128
    pop r13
    pop r12
    pop rbx
    ret

.fail_destroy_q:
    push rax
    mov eax, [rbx + WsKfdCopy.queue_id]
    mov [rsp + 8], eax
    mov dword [rsp + 12], 0
    mov edi, [rbx + WsKfdCopy.fd_kfd]
    mov esi, AMDKFD_IOC_DESTROY_QUEUE
    lea rdx, [rsp + 8]
    mov eax, SYS_ioctl
    syscall
    pop rax
    or rax, -0x10000                ; tag mmap failure
    jmp .fail_raw
.fail:
    mov eax, -1
.fail_raw:
    add rsp, 128
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; u64 ws_kfd_copy_submit(WsKfdCopy *ctx [rdi], u64 src_va [rsi],
;                        u64 dst_va [rdx], u64 bytes [rcx])
; Appends a 32-byte WsCopyJob into the open batch. Auto-flushes if the batch
; hits the end of the job ring so every batch stays contiguous in va_jobs.
; ============================================================================
ws_kfd_copy_submit:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 8                      ; 16-byte stack alignment for calls
    mov rbx, rdi
    mov r12, rsi                    ; src_va
    mov r13, rdx                    ; dst_va
    mov r14, rcx                    ; bytes

    ; Keep open batch contiguous inside va_jobs[0..WS_COPY_MAX_JOBS-1]
    mov eax, [rbx + WsKfdCopy.job_cursor]
    cmp eax, WS_COPY_MAX_JOBS
    jb .sub_room
    cmp dword [rbx + WsKfdCopy.open_count], 0
    je .sub_drain_wrap
    mov rdi, rbx
    call ws_kfd_copy_flush
.sub_drain_wrap:
    ; Drain in-flight GPU jobs before wrapping va_jobs cursor back to 0
    mov r8, [rbx + WsKfdCopy.va_sig]
    mov r9, [rbx + WsKfdCopy.next_ticket]
    lfence
    cmp [r8], r9
    jae .sub_wrap
    call ws_copy_mono_ns
    mov r15, WS_COPY_TIMEOUT_NS
    add r15, rax
    xor ebp, ebp
.sub_wrap_wait:
    mov r8, [rbx + WsKfdCopy.va_sig]
    mov r9, [rbx + WsKfdCopy.next_ticket]
    lfence
    cmp [r8], r9
    jae .sub_wrap
    pause
    inc ebp
    test ebp, 4095
    jnz .sub_wrap_wait
    call ws_copy_mono_ns
    cmp rax, r15
    jb .sub_wrap_wait
    jmp ws_copy_fatal_timeout
.sub_wrap:
    mov dword [rbx + WsKfdCopy.job_cursor], 0
    mov dword [rbx + WsKfdCopy.open_start], 0
    xor eax, eax

.sub_room:
    cmp dword [rbx + WsKfdCopy.open_count], 0
    jne .sub_append
    mov [rbx + WsKfdCopy.open_start], eax
.sub_append:
    mov r8, [rbx + WsKfdCopy.va_jobs]
    mov ecx, eax
    shl rcx, 5                      ; idx * 32
    lea r9, [r8 + rcx]
    mov [r9 + 0x00], r12            ; src_va
    mov [r9 + 0x08], r13            ; dst_va
    lea r10, [r14 + 15]
    shr r10, 4                      ; n_vec4
    mov [r9 + 0x10], r10d
    mov dword [r9 + 0x14], 0
    mov qword [r9 + 0x18], 0

    inc eax
    mov [rbx + WsKfdCopy.job_cursor], eax
    inc dword [rbx + WsKfdCopy.open_count]

    mov rax, [rbx + WsKfdCopy.next_ticket]
    inc rax
    mov [rbx + WsKfdCopy.next_ticket], rax
    mov [rbx + WsKfdCopy.open_last_ticket], rax

.sub_ret:
    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; void ws_kfd_copy_flush(WsKfdCopy *ctx [rdi])
; Emits ACQUIRE_MEM + USER_DATA_0..1 + DISPATCH_DIRECT(k_stream_copy) +
; CS_PARTIAL_FLUSH + RELEASE_MEM(ticket -> va_sig) on Queue #2 and rings
; Queue #2's doorbell without blocking.
; ============================================================================
ws_kfd_copy_flush:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov r12d, [rbx + WsKfdCopy.open_count]
    test r12d, r12d
    jz .fl_done

    ; Bound already-flushed in-flight Queue #2 tickets (< 128) so va_kargs (256) and
    ; PM4 ring (512 flushes) never wrap onto live GPU packets. Subtract open_count so an
    ; unsubmitted batch of >= 128 jobs never deadlocks waiting on itself.
    mov r8, [rbx + WsKfdCopy.va_sig]
    mov r13, [rbx + WsKfdCopy.open_last_ticket]
    mov eax, r12d
    sub r13, rax                    ; highest already-flushed ticket
    lfence
    mov rax, r13
    sub rax, [r8]
    jbe .fl_bp_ok
    cmp rax, 128
    jb .fl_bp_ok
    call ws_copy_mono_ns
    mov r15, WS_COPY_TIMEOUT_NS
    add r15, rax
    xor r14d, r14d
.fl_bp_wait:
    mov r8, [rbx + WsKfdCopy.va_sig]
    lfence
    mov rax, r13
    sub rax, [r8]
    jbe .fl_bp_ok
    cmp rax, 128
    jb .fl_bp_ok
    pause
    inc r14d
    test r14d, 4095
    jnz .fl_bp_wait
    call ws_copy_mono_ns
    cmp rax, r15
    jb .fl_bp_wait
    jmp ws_copy_fatal_timeout
.fl_bp_ok:

    ; Populate kernarg slot: { jobs_ptr, n_jobs, wgs_shift }
    mov eax, [rbx + WsKfdCopy.karg_cursor]
    mov ecx, eax
    inc ecx
    and ecx, WS_COPY_MAX_BATCHES - 1
    mov [rbx + WsKfdCopy.karg_cursor], ecx
    shl rax, 4                      ; * 16 B
    mov r8, [rbx + WsKfdCopy.va_kargs]
    add r8, rax                     ; r8 = karg_va

    mov edx, [rbx + WsKfdCopy.open_start]
    shl rdx, 5                      ; * 32 B
    add rdx, [rbx + WsKfdCopy.va_jobs]
    mov [r8 + 0x00], rdx            ; jobs_ptr
    mov [r8 + 0x08], r12d           ; n_jobs
    mov eax, [rbx + WsKfdCopy.wgs_shift]
    mov [r8 + 0x0C], eax            ; wgs_shift

    ; Reserve 32 dwords on Queue #2 ring (wrap with NOPs if < 32 dw before end)
    mov r10, [rbx + WsKfdCopy.wptr_val]
    mov rax, r10
    and eax, WS_COPY_RING_DW - 1
    mov r9, [rbx + WsKfdCopy.va_ring]
    cmp eax, WS_COPY_RING_DW - 32
    jbe .fl_emit
    ; Pad remainder of ring with NOPs
    mov ecx, WS_COPY_RING_DW
    sub ecx, eax
    add r10, rcx
.fl_nop:
    mov dword [r9 + rax*4], PM4_NOP_1DW
    inc eax
    dec ecx
    jnz .fl_nop
    xor eax, eax

.fl_emit:
    lea rdx, [r9 + rax*4]           ; ring write cursor

    ; 1. ACQUIRE_MEM (8 dw): invalidate GL2/L1 so GPU sees CPU/SSD GTT writes (never flush I$)
    mov dword [rdx +  0*4], PM4_ACQUIRE_MEM_HDR
    mov dword [rdx +  1*4], 0
    mov dword [rdx +  2*4], 0xFFFFFFFF
    mov dword [rdx +  3*4], 0x00FFFFFF
    mov dword [rdx +  4*4], 0
    mov dword [rdx +  5*4], 0
    mov dword [rdx +  6*4], 10
    mov dword [rdx +  7*4], PM4_GCR_GL2_ONLY

    ; 2. SET_SH_REG USER_DATA_0..1 = karg_va (4 dw)
    mov dword [rdx +  8*4], 0xC0027602
    mov dword [rdx +  9*4], SH_COMPUTE_USER_DATA_0
    mov dword [rdx + 10*4], r8d
    mov rax, r8
    shr rax, 32
    mov dword [rdx + 11*4], eax

    ; 3. DISPATCH_DIRECT(num_wg = n_jobs << wgs_shift, 1, 1) (5 dw)
    mov ecx, [rbx + WsKfdCopy.wgs_shift]
    mov eax, r12d
    shl eax, cl
    mov dword [rdx + 12*4], PM4_DISPATCH_DIRECT_SC
    mov dword [rdx + 13*4], eax
    mov dword [rdx + 14*4], 1
    mov dword [rdx + 15*4], 1
    mov dword [rdx + 16*4], PM4_DISPATCH_INIT_WAVE32

    ; 4. CS_PARTIAL_FLUSH (2 dw)
    mov dword [rdx + 17*4], PM4_EVENT_WRITE_CS_FLUSH
    mov dword [rdx + 18*4], PM4_CS_PARTIAL_FLUSH_OFFLD

    ; 5. RELEASE_MEM(open_last_ticket -> va_sig) (8 dw)
    mov dword [rdx + 19*4], PM4_RELEASE_MEM_HDR
    mov dword [rdx + 20*4], PM4_RELEASE_MEM_DW1
    mov dword [rdx + 21*4], PM4_RELEASE_MEM_DW2
    mov rax, [rbx + WsKfdCopy.va_sig]
    mov dword [rdx + 22*4], eax
    shr rax, 32
    mov dword [rdx + 23*4], eax
    mov rax, [rbx + WsKfdCopy.open_last_ticket]
    mov dword [rdx + 24*4], eax
    shr rax, 32
    mov dword [rdx + 25*4], eax
    mov dword [rdx + 26*4], 0

    add r10, 27
    mov [rbx + WsKfdCopy.wptr_val], r10
    mov dword [rbx + WsKfdCopy.open_count], 0

    ; Publish wptr and ring Queue #2 BAR2 doorbell
    sfence
    mov rax, [rbx + WsKfdCopy.va_ptrs]
    mov [rax], r10
    sfence
    mov rax, [rbx + WsKfdCopy.doorbell_ptr]
    mov [rax], r10
    sfence

.fl_done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; u64 ws_kfd_copy_done(WsKfdCopy *ctx [rdi])
; ============================================================================
ws_kfd_copy_done:
    mov rax, [rdi + WsKfdCopy.va_sig]
    mov rax, [rax]
    ret

; ============================================================================
; void ws_kfd_copy_fini(WsKfdCopy *ctx [rdi])
; Drains any in-flight Queue #2 work, destroys the compute queue, and unmaps
; the BAR2 doorbell page.
; ============================================================================
ws_kfd_copy_fini:
    push rbx
    push r12
    push r13
    sub rsp, 16
    mov rbx, rdi
    test rbx, rbx
    jz .fi_done

    ; Flush any open batch and wait for all submitted tickets to complete
    cmp qword [rbx + WsKfdCopy.doorbell_ptr], 0
    je .fi_unmap
    cmp dword [rbx + WsKfdCopy.open_count], 0
    je .fi_drain
    mov rdi, rbx
    call ws_kfd_copy_flush
.fi_drain:
    mov r8, [rbx + WsKfdCopy.va_sig]
    test r8, r8
    jz .fi_destroy
    mov r9, [rbx + WsKfdCopy.next_ticket]
    lfence
    cmp [r8], r9
    jae .fi_destroy
    call ws_copy_mono_ns
    mov r12, WS_COPY_TIMEOUT_NS
    add r12, rax
    xor r13d, r13d
.fi_wait:
    mov r8, [rbx + WsKfdCopy.va_sig]
    mov r9, [rbx + WsKfdCopy.next_ticket]
    lfence
    cmp [r8], r9
    jae .fi_destroy
    pause
    inc r13d
    test r13d, 4095
    jnz .fi_wait
    call ws_copy_mono_ns
    cmp rax, r12
    jb .fi_wait
    jmp ws_copy_fatal_timeout

.fi_destroy:
    mov eax, [rbx + WsKfdCopy.queue_id]
    mov [rsp + 0], eax
    mov dword [rsp + 4], 0
    mov edi, [rbx + WsKfdCopy.fd_kfd]
    mov esi, AMDKFD_IOC_DESTROY_QUEUE
    mov rdx, rsp
    mov eax, SYS_ioctl
    syscall
    mov qword [rbx + WsKfdCopy.doorbell_ptr], 0

.fi_unmap:
    mov rdi, [rbx + WsKfdCopy.doorbell_mmap]
    test rdi, rdi
    jz .fi_done
    mov rsi, 8192
    mov eax, SYS_munmap
    syscall
    mov qword [rbx + WsKfdCopy.doorbell_mmap], 0

.fi_done:
    add rsp, 16
    pop r13
    pop r12
    pop rbx
    ret

section .note.GNU-stack noalloc noexec nowrite progbits
