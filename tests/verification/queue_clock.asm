; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Substitute only clock reads and the device progress visible at PAUSE.
; Mode 2 shortens a frozen-clock wait to the last iteration of its counter.
bits 64
default rel
%imacro syscall 0
    cmp eax,228
    jne %%real
    cmp edi,1
    jne probe_bad
    mov rcx,[probe_reads]
    cmp rcx,3
    jae probe_bad
    inc qword [probe_reads]
%ifdef SECOND
    mov qword [probe_sig+AMD_SIG_VALUE],0
%endif
    test rcx,rcx
    setnz cl
    imul rcx,24
    lea r11,[probe_input+8]
    add r11,rcx
    mov rax,[r11+8]
    mov [rsi],rax
    mov rax,[r11+16]
    mov [rsi+8],rax
    mov rax,[r11]
    mov rcx,-1
    mov r11,-1
    jmp %%done
%%real:
    syscall
%%done:
%endmacro

%imacro pause 0
    pause
    pushfq
    inc qword [probe_polls]
    cmp qword [probe_input],1
    je %%done
    cmp qword [probe_input],2
    jne %%grant
    cmp qword [probe_polls],1
    jne probe_bad
%ifdef DIRECT
    mov r14d,-1
%elifdef AQL
%ifdef ROOM
    cmp ecx,1 << 28
    jne probe_bad
%else
    cmp edx,65536
    jne probe_bad
    mov edx,1
%endif
    mov ecx,1
%elifdef ROOM
    mov r8d,-1
%else
    mov ebx,-1
%endif
    jmp %%done
%%grant:
    cmp qword [probe_input],3
    jne %%release
    cmp qword [probe_reads],2
    jb %%done
%%release:
%ifdef DIRECT
    mov qword [probe_sig],1
%elifdef AQL
%ifdef ROOM
    mov qword [probe_queue + AMD_Q_READ_DISP_ID],1
%elifdef SECOND
    mov qword [probe_sig + 256 + AMD_SIG_VALUE],0
%else
    mov qword [probe_sig + AMD_SIG_VALUE],0
%endif
%elifdef ROOM
    mov dword [probe_storage+RPTR_OFFSET],1
%else
    mov qword [probe_storage+FENCE_OFFSET],1
%endif
%%done:
    popfq
%endmacro
%ifdef DIRECT
%include "kfd.asm"
%else
%include "kfd_mgpu.asm"
%endif

section .bss
probe_input: resq 7
probe_queue: resb 512
probe_sig: resb 512
probe_bell: resq 2
probe_reads: resq 1
probe_polls: resq 1
probe_result: resq 1
probe_error: resq 1
alignb 4096
probe_storage: resb 0x204000

section .text
global _start
_start:
    xor eax,eax
    xor edi,edi
    lea rsi,[probe_input]
    mov edx,56
    syscall
    cmp eax,56
    jne probe_bad
%ifdef DIRECT
    lea rax,[probe_storage]
    mov [va_ring],rax
    lea rax,[probe_queue]
    mov [va_ptrs],rax
    lea rax,[probe_bell]
    mov [doorbell_ptr],rax
    lea rax,[probe_sig]
    mov [va_sig],rax
    call kfd_sync
    mov edx,[ring_stalled]
%elifdef AQL
    mov dword [g_n_gpus],1
%macro PROBE_QUEUE 2
    lea rbp,[%1]
    lea rax,[probe_storage+%2*256]
    mov [rbp+GpuCtx.va_ring],rax
    lea rax,[probe_queue+%2*256]
    mov [rbp+GpuCtx.va_ptrs],rax
    lea rax,[probe_bell+%2*8]
    mov [rbp+GpuCtx.doorbell_ptr],rax
    lea rax,[probe_sig+%2*256]
    mov [rbp+GpuCtx.va_sig],rax
%endmacro
%ifdef SECOND
    mov dword [g_q2_on],1
    PROBE_QUEUE m_q2_ctx,1
%endif
    PROBE_QUEUE g_gpus,0
%ifdef ROOM
    mov r10,MGPU_AQL_RING_PKTS-MGPU_RING_HEADROOM
    mov [rbp+GpuCtx.wptr_val],r10
    call mgpu_ring_reserve
    sbb rax,rax
%else
    call kfd_mgpu_sync_all
%endif
    mov edx,[g_mgpu_fatal]
%else
    mov dword [gpu_count],1
    lea rbp,[contexts]
    lea rax,[probe_storage]
    mov [rbp+GpuCtx.ring],rax
    lea rax,[probe_bell]
    mov [rbp+GpuCtx.doorbell],rax
%ifdef ROOM
    mov qword [rbp+GpuCtx.wptr],RING_DWORDS-2*RESERVE_DWORDS+1
    call wait_space
    sbb rax,rax
%else
    call kfd_mgpu_sync_all
%endif
    mov edx,[rbp+GpuCtx.failed]
%endif
    mov [probe_result],rax
    mov [probe_error],rdx
    mov eax,1
    mov edi,1
    lea rsi,[probe_reads]
    mov edx,32
    syscall
    cmp eax,32
    jne probe_bad
    xor edi,edi
    jmp probe_exit
probe_bad:
    mov edi,1
probe_exit:
    mov eax,60
    syscall
