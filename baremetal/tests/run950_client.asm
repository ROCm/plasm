; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; baremetal/tests/run950_client.asm - a program for test_run950.py: starts the BAREMETAL runtime, allocates
; from both heaps, writes to them, sends one kernel packet and waits for the queue. Exit 0, or the failed step.
bits 64
default rel

%include "kfd_consts.inc"

extern kfd_init
extern kfd_alloc
extern kfd_dispatch
extern kfd_fini
extern kfd_half_bytes

section .text
global _start
_start:
    mov ebx,1
    call kfd_init
    test rax,rax
    jnz .exit
    inc ebx                             ; 2: uncached heap, zeroed and writable
    mov edi,0x3000
    mov rsi,KFD_ALLOC_GTT_COHERENT
    call kfd_alloc
    mov r12,rax
    call .check
    inc ebx                             ; 3: data heap
    mov edi,0x20001
    mov rsi,KFD_ALLOC_VRAM_PUBLIC
    call kfd_alloc
    mov r13,rax
    call .check
    inc ebx                             ; 4: 64 KiB granules
    mov edi,0x1000
    mov rsi,KFD_ALLOC_VRAM_PUBLIC
    call kfd_alloc
    sub rax,r13
    cmp rax,0x30000
    jne .exit
    inc ebx                             ; 5: more than the heap holds
    mov rdi,1 << 40
    mov rsi,KFD_ALLOC_VRAM_PUBLIC
    call kfd_alloc
    test rax,rax
    jnz .exit
    inc ebx                             ; 6: a packet and its completion
    mov rdi,r13
    mov rsi,r12
    mov edx,256
    mov ecx,256
    xor r8d,r8d
    call kfd_dispatch
    test rax,rax
    jnz .exit
    inc ebx                             ; 7: NPS2: the other half of the memory
    call kfd_half_bytes
    test rax,rax
    jz .done
    mov rdi,rax
    mov rsi,KFD_ALLOC_VRAM_PUBLIC
    call kfd_alloc                      ; ends behind the start of the next piece
    test rax,rax
    jz .exit
    mov rax,1 << 36 | 1 << 34
    call .check
.done:
    call kfd_fini
    xor ebx,ebx
.exit:
    mov edi,ebx
    mov eax,SYS_exit
    syscall
.check:                                 ; rax = address
    test rax,rax
    jz .exit
    cmp qword [rax],0
    jne .exit
    mov [rax],rax
    cmp [rax],rax
    jne .exit
    ret
