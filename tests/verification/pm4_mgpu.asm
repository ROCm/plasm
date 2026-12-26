; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Exercise the real wait loop without a 15-second delay. The test changes
; only the deadline or the consumer position once the prefix is published.
%imacro pause 0
    pause
    inc dword [pauses]
    cmp qword [input],5
    jne %%expire
    inc dword [storage+RPTR_OFFSET]
    jmp %%done
%%expire:
    xor r9d,r9d
%%done:
%endmacro
%include "kfd_mgpu.asm"

section .bss
storage: resb PTRS_OFFSET+4096
input:   resq 4
bell:    resq 1
pauses:  resd 1
alignb 4096
desc:    resb 4096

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
    cmp qword [input],3
    je .null
    cmp qword [input],2
    je .cache
    cmp qword [input],0
    jne .room
    mov eax,[input+16]
    mov [desc],eax
    mov eax,[input+24]
    mov [desc+0x34],eax
    mov edi,[input+28]
    lea rsi,[desc]
    jmp .submit
.null:
    xor edi,edi
    xor esi,esi
.submit:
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
    cmp dword [input+28],0
    je .local_failure
    ; An unknown device has no queue to poison. Check all contexts.
    lea rdi,[contexts]
    mov ecx,MAX_GPUS * GpuCtx_size
    xor eax,eax
    lea rdx,[storage]
    cmp [rbp+GpuCtx.ring],rdx
    jne .bad
    mov qword [rbp+GpuCtx.ring],0
    repe scasb
    jne .bad
    jmp .untouched
.local_failure:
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
.untouched:
    lea rdi,[storage]
    mov ecx,64
    xor eax,eax
    repe scasd
    jne .bad
    jmp .done
.cache:
    mov dword [desc],1025
    mov eax,[input+24]
    mov [desc+0x34],eax
    xor r9d,r9d
    call .enqueue
    test rax,rax
    jnz .bad
    mov r9d,[input+20]
    test r9d,r9d
    jnz .over_limit
    xor edx,edx
    call .protect
    xor r9d,r9d
    call .enqueue               ; a complete hit must not touch the descriptor
    test rax,rax
    jnz .bad
    mov edx,3
    call .protect
    ; Poison the source to distinguish the cached static size from a reload.
    mov dword [desc],65537
    mov r12,[rbp+GpuCtx.wptr]
    mov r9d,1
    call .enqueue
    test rax,rax
    jnz .bad
    mov rdx,[rbp+GpuCtx.wptr]
    sub rdx,r12
    cmp rdx,64
    ja .bad
    shl edx,2
    lea rsi,[storage]
    lea rsi,[rsi+r12*4]
    jmp .write
.over_limit:
    ; Keep the cached descriptor readable so an invalid launch cannot hide behind a fault.
    mov r12,[rbp+GpuCtx.wptr]
    call .enqueue
    cmp rax,-1
    jne .bad
    cmp dword [rbp+GpuCtx.failed],1
    jne .bad
    cmp dword [rbp+GpuCtx.queued],1
    jne .bad
    cmp [rbp+GpuCtx.wptr],r12
    jne .bad
    jmp .done
.enqueue:
    xor edi,edi
    lea rsi,[desc]
    xor edx,edx
    mov ecx,256
    mov r8d,256
    sub rsp,8
    call kfd_mgpu_enqueue
    add rsp,8
    ret
.protect:
    mov eax,10
    lea rdi,[desc]
    mov esi,4096
    syscall
    test rax,rax
    jnz .bad
    ret
.room:
    mov r10,[input+8]
    mov [rbp+GpuCtx.wptr],r10
    mov eax,[input+16]
    and eax,RING_MASK
    mov [storage+RPTR_OFFSET],eax
    cmp qword [input],4
    jae .wait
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
.wait:
    lea rax,[bell]
    mov [rbp+GpuCtx.doorbell],rax
    call reserve_ring
    setc byte [input+24]
    mov rax,[input+8]
    cmp [rbp+GpuCtx.wptr],rax
    jne .bad
    cmp [rbp+GpuCtx.published],rax
    jne .bad
    cmp [storage+WPTR_OFFSET],rax
    jne .bad
    cmp [bell],rax
    jne .bad
    cmp qword [input],5
    je .progress
    cmp dword [pauses],4096
    jne .bad
    cmp byte [input+24],1
    jne .bad
    cmp dword [rbp+GpuCtx.failed],1
    jne .bad
    ; Even a full drain after expiry must not re-enable the queue.
    mov [storage+RPTR_OFFSET],eax
    call reserve_ring
    jnc .bad
    lea rdi,[storage]
    mov ecx,RING_DWORDS
    xor eax,eax
    repe scasd
    jne .bad
    jmp .full
.progress:
    cmp dword [pauses],1
    jne .bad
    cmp byte [input+24],0
    jne .bad
    cmp dword [rbp+GpuCtx.failed],0
    jne .bad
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
