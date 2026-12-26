; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Start one lap into a host-backed ring. At the headroom limit the test
; scheduler observes the producer at PAUSE, before changing the read index.
%ifdef PROBE_FINI
    %imacro pause 0
        mov qword [probe_signal+8],0
        pause
    %endmacro
%elifdef PROBE_SIGNAL
    %imacro pause 0
%ifdef PROBE_MGPU
        mov qword [g_sync_deadline],0
%else
        mov qword [ts_buf],-20          ; expire the wait after the first clock check
%endif
        pause
    %endmacro
%elifdef PROBE_STALL
    %imacro pause 0
        pause
        call probe_wait
    %endmacro
%endif

%ifdef PROBE_MGPU
    %include "kfd_mgpu.asm"
    %define RING_ADDR (g_gpus + GpuCtx.va_ring)
    %define QUEUE_ADDR (g_gpus + GpuCtx.va_ptrs)
    %define WRITE_INDEX (g_gpus + GpuCtx.wptr_val)
    %define DOORBELL (g_gpus + GpuCtx.doorbell_ptr)
    %define SLOTS MGPU_AQL_RING_PKTS
    %define SIGNAL_ADDR (g_gpus + GpuCtx.va_sig)
    %define FATAL_ADDR g_mgpu_fatal
    %define SYNC_CALL kfd_mgpu_sync_all
%else
    %include "kfd.asm"
    %define RING_ADDR va_ring
    %define QUEUE_ADDR va_ptrs
    %define WRITE_INDEX wptr_val
    %define DOORBELL doorbell_ptr
    %define SLOTS KFD_RING_PKTS
    %define SIGNAL_ADDR va_sig
    %define FATAL_ADDR ring_failed
    %define SYNC_CALL kfd_sync
%endif

section .data
align 64
probe_desc:
    dd PROBE_FIXED
    times 12 dd 0
    dd 0x84
    dq 0
probe_ring:
    times 64 db 0xcc
    dq probe_desc
probe_written: dq 0
probe_waits: dq 0
probe_published: dq 0
probe_bell: dq 0
probe_cached: dq 0
probe_fatal: dd 0
probe_sync: dd 0
probe_end:

section .bss
probe_queue: resb 256
probe_doorbell: resq 1
probe_signal: resq 8

section .text
global _start
_start:
    lea rax,[probe_ring]
    mov [RING_ADDR],rax
    lea rax,[probe_queue]
    mov [QUEUE_ADDR],rax
    lea rax,[probe_doorbell]
    mov [DOORBELL],rax
    mov qword [WRITE_INDEX],SLOTS
    mov qword [probe_queue + 128],PROBE_READ
    mov qword [probe_queue + 56],SLOTS - 1
    mov qword [probe_doorbell],SLOTS - 2
%ifdef PROBE_MGPU
    mov dword [g_n_gpus],1
    mov qword [g_gpus + GpuCtx.last_kick_wptr],SLOTS - 1
    mov qword [g_gpus + GpuCtx.rd_cache],PROBE_CACHE
%endif
%ifdef PROBE_ABORT
    jmp kfd_mgpu_batch_abort
%elifdef PROBE_FINI
    lea rax,[probe_signal]
    mov [va_sig],rax
    mov dword [fd_kfd],-1
    mov dword [fd_drm],-1
    mov dword [ring_failed],PROBE_FINI
    mov qword [prof_on],1
    call kfd_fini
    xor edi,edi
    mov eax,60
    syscall
%elifdef PROBE_SIGNAL
    lea rax,[probe_signal]
    mov [SIGNAL_ADDR],rax
    call SYNC_CALL
    cmp rax,-1
    jne .bad
    cmp qword [WRITE_INDEX],SLOTS+1
    jne .bad
    cmp dword [FATAL_ADDR],1
    jne .bad
    mov qword [probe_signal+8],0        ; late arrival cannot re-arm the signal
    call SYNC_CALL
    cmp rax,-1
    jne .bad
    cmp qword [WRITE_INDEX],SLOTS+1
    jne .bad
    cmp qword [probe_signal+8],0
    jne .bad
    xor edi,edi
    mov eax,60
    syscall
.bad:
    ud2
%elifdef PROBE_ROOM
    ; Observe the timeout latch before sync or enqueue handles the failure.
    mov r10,[WRITE_INDEX]
    call kfd_ring_room
    jnc probe_wait.bound
    mov eax,[FATAL_ADDR]
    mov [probe_fatal],eax
    inc qword [probe_queue + 128]
    mov r10,[WRITE_INDEX]
    call kfd_ring_room
    jnc probe_wait.bound
%elifdef PROBE_WRAP
%ifdef PROBE_MGPU
    lea rbp,[g_gpus]
    mov r10,-MGPU_RING_HEADROOM
    mov [probe_queue+128],r10
    call mgpu_ring_reserve
%else
    mov r10,-64
    mov [probe_queue+128],r10
    call kfd_ring_room
%endif
    jnc probe_wait.bound
    mov eax,[FATAL_ADDR]
    mov [probe_fatal],eax
%elifdef PROBE_SYNC
    lea rax,[probe_signal]
    mov [SIGNAL_ADDR],rax
    call SYNC_CALL
    cmp qword [probe_signal+8],0        ; reservation failed before arming
    jne probe_wait.bound
    cmp rax,-1
    jne probe_wait.bound
    inc qword [probe_queue + 128]
    call SYNC_CALL                      ; a failed queue stays retired
    cmp qword [probe_signal+8],0
    jne probe_wait.bound
    mov [probe_sync],eax
    mov eax,[FATAL_ADDR]
    mov [probe_fatal],eax
%else
%ifdef PROBE_IB
    mov dword [g_gpus + GpuCtx.ib_rec_mode],1
%ifdef PROBE_CARRY
    mov dword [g_gpus + GpuCtx.ib_dw_count],-16
    mov dword [g_gpus + GpuCtx.ib_max_dw],-1
%else
    mov dword [g_gpus + GpuCtx.ib_max_dw],15
%endif
    lea rax,[probe_ring]
    mov [g_gpus + GpuCtx.ib_va],rax
%endif
    call probe_enqueue
%ifdef PROBE_DROP
    ; Retain the historical flag on a refused live reservation. The
    ; public enqueue ABI is void. Sync still has to report the failure.
    jnc probe_wait.carry
%endif
%endif
%ifdef PROBE_MGPU
    mov eax,[g_mgpu_fatal]
    mov [probe_fatal],eax
%ifdef PROBE_STALL
    test eax,eax
    jz .report
    inc qword [probe_queue + 128]       ; progress must not clear a lost submission
    call probe_enqueue
%ifdef PROBE_DROP
    jnc probe_wait.carry
%endif
    call kfd_mgpu_sync_all
    mov [probe_sync],eax
.report:
%endif
    mov rax,[g_gpus + GpuCtx.rd_cache]
    mov [probe_cached],rax
%endif
    mov rax,[probe_queue + 56]
    mov [probe_published],rax
    mov rax,[probe_doorbell]
    mov [probe_bell],rax
    mov rax,[WRITE_INDEX]
    mov [probe_written],rax
    mov edx,probe_end - probe_ring
    lea rsi,[probe_ring]
    mov edi,1
    mov eax,1
    syscall
    xor edi,edi
    mov eax,60
    syscall

probe_enqueue:
%ifdef PROBE_MGPU
    xor edi,edi
    lea rsi,[probe_desc]
    mov rdx,0x100004000
    mov ecx,PROBE_GRID
    mov r8d,PROBE_BLOCK
    mov r9d,PROBE_LDS
    jmp kfd_mgpu_enqueue
%else
    lea rdi,[probe_desc]
    mov rsi,0x100004000
    mov edx,PROBE_GRID
    mov ecx,PROBE_BLOCK
    mov r8d,PROBE_LDS
    mov r9d,2
    jmp kfd_enqueue
%endif

%ifdef PROBE_STALL
probe_wait:
    pushfq
    cmp qword [WRITE_INDEX],SLOTS
    jne .producer
%assign probe_offset 0
%rep 16
    cmp dword [probe_ring + probe_offset],0xcccccccc
    jne .packet
%assign probe_offset probe_offset + 4
%endrep
    cmp qword [probe_queue + 56],SLOTS
    jne .publish
    cmp qword [probe_doorbell],SLOTS - 1
    jne .bell
    inc qword [probe_waits]
%ifdef PROBE_READ_AHEAD
    mov qword [probe_queue + 128],SLOTS+1
    cmp qword [probe_waits],1
    jne .bound
%elifdef PROBE_PROGRESS
    cmp qword [probe_waits],2
    jne .resume
    inc qword [probe_queue + 128]
%else
    cmp qword [probe_waits],1
    jne .resume
    cmp ecx,1 << 28
    jne .bound
    mov ecx,2                           ; shorten the timeout in this test build
%endif
.resume:
    popfq
    ret
.producer:
    mov edi,1
    jmp .fail
.packet:
    mov edi,2
    jmp .fail
.publish:
    mov edi,3
    jmp .fail
.bell:
    mov edi,4
    jmp .fail
.carry:
    mov edi,7
    jmp .fail
.bound:
    mov edi,6
.fail:
    mov eax,60
    syscall
%endif
