; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Supply two Linux timespec results. Clobber rcx and r11 as SYSCALL does.
; Leave the elapsed-time arithmetic, ring check and signal wait intact.
%imacro syscall 0
    cmp eax,SYS_clock_gettime
    jne %%real
    cmp edi,CLOCK_MONOTONIC
    jne probe_bad
    mov rcx,[samples]
    cmp rcx,2
    jb %%fetch
    ; A delayed grant spans two periodic checks and a final clock sample.
    cmp qword [mode],5
    jb probe_bad
    cmp rcx,4
    jae probe_bad
    mov ecx,1
%%fetch:
    inc qword [samples]
    cmp qword [mode],10
    jne %%no_signal
    ; The device completed before the first signal load.
    mov qword [signal+8],0
%%no_signal:
    imul rcx,24
    lea r11,[probe_samples]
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
    inc qword [polls]
    cmp qword [mode],8
    jb %%sync
    ; Keep a real clock sample between the first and last room polls.
    cmp qword [polls],1
    jne %%room
    cmp ecx,1 << 28
    jne probe_bad
    mov ecx,1025
%%room:
    cmp qword [polls],1026
    jae %%advance
    cmp qword [mode],9
    jne %%done
    cmp qword [polls],1025
    je %%advance
    jmp %%done
%%sync:
    cmp qword [mode],6
    jb %%normal
    ; Begin two polls before the last periodic sample. A late signal
    ; stores zero during the pause that will exhaust the poll budget.
    cmp qword [polls],1
    jne %%near
    test r12d,r12d
    jnz probe_bad
    mov r12d,-65538
%%near:
    cmp qword [mode],6
    jne %%early
    cmp qword [polls],65538
    jne %%done
    jmp %%complete
%%early:
    cmp qword [polls],65537
    jne %%done
    jmp %%complete
%%normal:
    cmp qword [mode],1
    je %%advance
    cmp qword [mode],5
    jne %%signal
    cmp qword [polls],2049
    jne %%done
%%advance:
    mov qword [queue+AQ_READ_DISPATCH_ID],65
%%signal:
    cmp qword [mode],3
    jne %%done
%%complete:
    mov qword [signal+8],0
%%done:
    popfq
%endmacro

%include "kfd.asm"
%unimacro pause 0
%unimacro syscall 0

section .bss
queue:      resb 256
ring:       resb 64
signal:     resb 64
bell:       resq 1
mode:       resq 1
probe_samples:      resq 6
outcome:    resq 1
samples:    resq 1
polls:      resq 1
retired:    resq 1

section .text
global _start
_start:
    xor eax,eax
    xor edi,edi
    lea rsi,[mode]
    mov edx,56
    syscall
    cmp rax,56
    jne probe_bad
    lea rax,[queue]
    mov [va_ptrs],rax
    lea rax,[ring]
    mov [va_ring],rax
    lea rax,[signal]
    mov [va_sig],rax
    lea rax,[bell]
    mov [doorbell_ptr],rax
    mov qword [wptr_val],KFD_RING_PKTS
    mov qword [queue+AQ_READ_DISPATCH_ID],65
    cmp qword [mode],10
    je .sync
    cmp qword [mode],8
    jae .full
    cmp qword [mode],5
    je .full
    cmp qword [mode],3
    jae .sync
    cmp qword [mode],0
    je .room
.full:
    dec qword [queue+AQ_READ_DISPATCH_ID]
.room:
    mov r10,[wptr_val]
    mov edi,11
    mov esi,12
    mov edx,13
    mov ecx,14
    mov r8d,15
    mov r9d,16
    call kfd_ring_room
    setnc byte [outcome]
    cmp r10,KFD_RING_PKTS
    jne probe_bad
    cmp rdi,11
    jne probe_bad
    cmp rsi,12
    jne probe_bad
    cmp rdx,13
    jne probe_bad
    cmp rcx,14
    jne probe_bad
    cmp r8,15
    jne probe_bad
    cmp r9,16
    jne probe_bad
    cmp qword [mode],0
    je .report
    cmp qword [queue+AQ_WRITE_DISPATCH_ID],KFD_RING_PKTS
    jne probe_bad
    cmp qword [bell],KFD_RING_PKTS-1
    jne probe_bad
    jmp .report
.sync:
    call kfd_sync
    cmp rax,-1
    je .report
    test rax,rax
    jnz probe_bad
    mov qword [outcome],1
.report:
    mov eax,[ring_failed]
    mov [retired],rax
    mov edi,1
    lea rsi,[outcome]
    mov edx,32
    mov eax,1
    syscall
    cmp rax,32
    jne probe_bad
    xor edi,edi
    mov eax,60
    syscall
probe_bad:
    ud2
