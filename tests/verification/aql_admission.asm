; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; One request per process, with a slot available in both destinations.
%include "kfd_mgpu.asm"

section .bss
alignb 64
request:
gpu:       resd 1
grid:      resd 3
cluster:   resd 3
block:     resd 1
fixed:     resd 1
requested: resd 1
record:    resd 1
options:   resd 1
alignb 64
descriptor: resb 64

section .data
align 64
output:
live:       times 64 db 0xcc
recorded:   times 64 db 0xdd
address:    dq descriptor
producer:   dq 0
words:      dd 0
queued:     dd 0
fatal:      dd 0
synced:     dd 0
output_size equ $-output

section .text
global _start
_start:
    xor eax,eax
    xor edi,edi
    lea rsi,[request]
    mov edx,48
    syscall
    cmp eax,48
    jne .bad
    mov dword [g_n_gpus],1
    lea rax,[live]
    mov [g_gpus + GpuCtx.va_ring],rax
    lea rax,[recorded]
    test byte [options],1
    jz .buffer
    xor eax,eax
.buffer:
    mov [g_gpus + GpuCtx.ib_va],rax
    mov dword [g_gpus + GpuCtx.ib_max_dw],16
    mov eax,[record]
    mov [g_gpus + GpuCtx.ib_rec_mode],eax
    test byte [options],8
    jz .mode
    mov dword [g_prof_on],1
    mov dword [g_prof_tag],0x7321d4ef
.mode:
    mov eax,[fixed]
    mov [descriptor],eax
    mov dword [descriptor+4],37
    test byte [options],2
    jz .configuration
    ; Seed a warm cache with the input minimum. Poison the backing bytes.
    lea rdi,[g_desc_cache]
    mov ecx,1024
.seed:
    lea rax,[descriptor]
    stosq
    mov rax,[descriptor]
    stosq
    loop .seed
    not dword [descriptor]
.configuration:
    mov edi,[grid+4]
    mov esi,[grid+8]
    call kfd_mgpu_set_grid_yz
    mov edi,[cluster]
    mov esi,[cluster+4]
    mov edx,[cluster+8]
    call kfd_mgpu_set_cluster
    mov edi,[gpu]
    lea rsi,[descriptor]
    test byte [options],4
    jz .submit
    xor esi,esi
.submit:
    mov rdx,0x123456789abcdef0
    mov ecx,[grid]
    mov r8d,[block]
    mov r9d,[requested]
    bts r9,55                           ; upper bits outside the ABI
    call kfd_mgpu_enqueue
    mov eax,[g_mgpu_fatal]
    mov [fatal],eax
    test eax,eax
    jz .report
    ; A fresh valid enqueue cannot clear or bypass a failed batch.
    xor edi,edi
    lea rsi,[descriptor]
    xor edx,edx
    mov ecx,256
    mov r8d,256
    xor r9d,r9d
    call kfd_mgpu_enqueue
    call kfd_mgpu_sync_all
    mov [synced],eax
.report:
    mov rax,[g_gpus + GpuCtx.wptr_val]
    mov [producer],rax
    mov eax,[g_gpus + GpuCtx.ib_dw_count]
    mov [words],eax
    mov eax,[g_gpus + GpuCtx.queued_disps]
    mov [queued],eax
    mov eax,1
    mov edi,1
    lea rsi,[output]
    mov edx,output_size
    syscall
    xor edi,edi
    mov eax,60
    syscall
.bad:
    ud2
