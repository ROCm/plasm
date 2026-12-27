; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Link the real Linux smoke entry with an inert backend. Return two
; distinct values through the diagnostic routine on each failure path.
bits 64
default rel
section .bss
global kfd_hdp_ptr
kfd_hdp_ptr: resq 1
arena: resb 0x40000

section .text
global kfd_init, kfd_mgpu_init, kfd_alloc, kfd_mgpu_alloc_shared
global kfd_mgpu_alloc_vram, kfd_dispatch, kfd_enqueue, kfd_sync, kfd_fini
global kfd_mgpu_enqueue, kfd_mgpu_sync_all, kfd_mgpu_fini
global kfd_print_str, kfd_print_hex64
kfd_init:
kfd_mgpu_init:
    ; argc sits above the return address of the direct call from _start.
    mov rax,-37
    cmp qword [rsp+8],2
    je .done
    xor eax,eax
.done:
    ret

kfd_mgpu_alloc_vram:
    mov eax,1
    ret

kfd_alloc:
kfd_mgpu_alloc_shared:
    lea rax,[arena]
    mov dword [rax+0x10000],0x1000
    mov dword [rax+0x10004],0x89abcdef
    ret

kfd_dispatch:
kfd_enqueue:
kfd_sync:
kfd_fini:
kfd_mgpu_enqueue:
kfd_mgpu_sync_all:
kfd_mgpu_fini:
    xor eax,eax
    ret

kfd_print_str:
    mov rax,rsp
    and eax,15
    cmp eax,8
    jne bad_stack
    ret

kfd_print_hex64:
    push rdi
    test rsp,15
    jnz bad_stack
    mov rsi,rsp
    mov edx,8
    mov edi,1
    mov eax,1
    syscall
    add rsp,8
    ret
bad_stack:
    ud2
