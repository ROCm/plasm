; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

%include "kfd_mgpu.asm"

section .bss
storage: resb PTRS_OFFSET+4096
input:   resq 4
desc:    resd 16

section .text
global _start
_start:
    mov dword [gpu_count],1
    lea rbp,[contexts]
    lea rax,[storage]
    mov [rbp+GpuCtx.ring],rax
    xor eax,eax
    xor edi,edi
    lea rsi,[input]
    mov edx,32
    syscall
    cmp eax,32
    jne .bad
    cmp qword [input],0
    jne .room
    mov eax,[input+16]
    mov [desc],eax
    mov dword [desc+0x34],0x84
    xor edi,edi
    lea rsi,[desc]
    mov edx,0x1234
    mov ecx,[input+8]
    mov r8d,[input+12]
    mov r9d,[input+20]
    call kfd_mgpu_enqueue
    test rax,rax
    jnz .rejected
    cmp dword [rbp+GpuCtx.queued],1
    jne .bad
    mov rdx,[rbp+GpuCtx.wptr]
    cmp rdx,64
    ja .bad
    shl edx,2
    lea rsi,[storage]
    jmp .write
.rejected:
    cmp rax,-1
    jne .bad
    cmp dword [rbp+GpuCtx.failed],1
    jne .bad
    xor edi,edi
    lea rsi,[desc]
    mov dword [rsi],0
    xor edx,edx
    mov ecx,256
    mov r8d,256
    xor r9d,r9d
    call kfd_mgpu_enqueue
    cmp rax,-1
    jne .bad
    cmp qword [rbp+GpuCtx.wptr],0
    jne .bad
    cmp qword [rbp+GpuCtx.last_desc],0
    jne .bad
    lea rdi,[storage]
    mov ecx,64
    xor eax,eax
    repe scasd
    jne .bad
    jmp .done
.room:
    mov r10,[input+8]
    mov [rbp+GpuCtx.wptr],r10
    mov eax,[input+16]
    and eax,RING_MASK
    mov [storage+RPTR_OFFSET],eax
    ; Inspect a full ring without waiting on real time or using a doorbell.
    call refresh_limit
    jc .full
    call reserve_ring
    jnc .granted
    cmp dword [rbp+GpuCtx.failed],1
    jne .bad
.full:
    mov r10,-1
    jmp .result
.granted:
    mov rdx,[input+8]
    mov eax,edx
    and eax,RING_MASK
    lea rdi,[storage+rax*4]
    mov rcx,r10
    sub rcx,rdx
    cmp rcx,63
    ja .bad
    test ecx,ecx
    jz .result
    mov eax,PM4_NOP_1DW
    repe scasd
    jne .bad
.result:
    mov [input],r10
    mov rax,[rbp+GpuCtx.limit]
    mov [input+8],rax
    lea rsi,[input]
    mov edx,16
.write:
    mov edi,1
    mov eax,1
    syscall
.done:
    xor edi,edi
    mov eax,60
    syscall
.bad:
    ud2
