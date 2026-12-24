; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Test-only entry points for the runtime selected by the NASM include path.
; Leave KFD unopened. Emit just the first packet group in a host buffer so
; the auto-kick threshold is never reached.
%include "kfd.asm"

section .text
global probe_packet
probe_packet:
    mov [va_ring],rsi
    mov qword [wptr_val],0
    mov dword [queued_disps],0
    mov qword [last_desc_va],0
    mov dword [last_block_x],0
    xor esi,esi
    xor r9d,r9d
%ifmacro KFD_ENSURE_QUEUE 0
    mov dword [q_state],2        ; bypass the gfx11 lazy device setup
%endif
    mov qword [ring_floor],0
    mov dword [batch_err],0
    sub rsp,8
    call kfd_enqueue
    add rsp,8
    test rax,rax
    jnz .refused
    mov rax,[wptr_val]
    ret
.refused:
    cmp rax,-1
    jne .bad
    cmp dword [batch_err],1
    jne .bad
    cmp qword [wptr_val],0
    jne .bad
    cmp qword [last_desc_va],0
    jne .bad
    cmp dword [last_block_x],0
    jne .bad
    mov rdi,[va_ring]
    mov ecx,64
    xor eax,eax
    repe scasd
    jne .bad
    ret
.bad:
    ud2

%ifdef KFD_RING_CHUNK
; probe_take(floor, written, fence, ring) returns the first usable position or -1.
global probe_take
probe_take:
    push rbx
    mov [ring_floor],rdi
    mov [wptr_val],rsi
    mov [va_ring],rcx
    test edx,edx
    mov edx,KFD_RING_RESERVE
    mov eax,0
    cmovnz edx,eax
    call kfd_ring_take
    test rax,rax
    cmovz rax,r10
    pop rbx
    ret
%endif

%ifdef PROBE_GRID
; gfx1250 uses absolute relocations. Link it as a static test executable.
section .bss
probe_desc: resd 16
probe_ring: resd 64

section .text
global _start
_start:
    mov dword [probe_desc + 0x34],0x84
%ifdef PROBE_FIXED
    mov dword [probe_desc],PROBE_FIXED
%endif
    lea rdi,[probe_desc]
    lea rsi,[probe_ring]
    mov edx,PROBE_GRID
%ifndef PROBE_BLOCK
    %define PROBE_BLOCK 256
%endif
    mov ecx,PROBE_BLOCK
    mov r8d,PROBE_LDS
    call probe_packet
    lea rdx,[rax*4]
    lea rsi,[probe_ring]
    mov edi,1
    mov eax,1
    syscall
    xor edi,edi
    mov eax,60
    syscall
%endif

%ifdef PROBE_RECLAIM
; Fill the 1024-dword ring to the first refusal. Simulate the consumer
; completing exactly the fence. Only then may enqueue reuse the ring.
section .bss
desc: resd 16
ring: resd 1024
ptrs: resq 16
bell: resq 1
sig: resq 1
section .text
global _start
_start:
%ifmacro KFD_ENSURE_QUEUE 0
    mov dword [q_state],2
%endif
    lea rax,[ring]
    mov [va_ring],rax
    lea rax,[ptrs]
    mov [va_ptrs],rax
    lea rax,[sig]
    mov [va_sig],rax
    lea rax,[bell]
    mov [doorbell_ptr],rax
    mov qword [wptr_val],832
%ifndef PROBE_TIMEOUT
    mov qword [sig],1
%endif
    mov dword [desc+0x34],0x84
    lea rdi,[desc]
    mov esi,0x1234
    mov edx,512
    mov ecx,256
    mov r8d,1025
    mov r9d,2
    call kfd_enqueue
%ifdef PROBE_TIMEOUT
    cmp rax,-1
    jne .bad
    cmp dword [ring_stalled],1
    jne .bad
    cmp qword [ring_floor],0
    jne .bad
    call kfd_sync
    cmp rax,-1
    jne .bad
    cmp qword [fence_seq],1
    jne .bad
    cmp qword [wptr_val],842
    jne .bad
    mov qword [sig],1
    call kfd_sync
    cmp rax,-1                      ; report the loss even after completion
    jne .bad
    cmp dword [ring_stalled],0
    jne .bad
    cmp dword [batch_err],0
    jne .bad
    cmp qword [fence_seq],1
    jne .bad
    cmp qword [ring_floor],842
    jne .bad
    lea rdi,[desc]
    xor esi,esi
    mov edx,512
    mov ecx,256
    xor r8d,r8d
    xor r9d,r9d
    call kfd_enqueue
    test rax,rax
    jnz .bad
    cmp qword [wptr_val],842
    jbe .bad
    xor edi,edi
    mov eax,60
    syscall
%endif
    test rax,rax
    jnz .bad
    cmp qword [ring_floor],842
    jne .bad
    cmp qword [bell],842
    jne .bad
    cmp qword [ptrs],842
    jne .bad
    cmp dword [ring+832*4+8],PM4_RELEASE_MEM_HDR
    jne .bad
    cmp dword [ring+832*4+28],1
    jne .bad
    lea rdi,[ring]
    mov ecx,832
    xor eax,eax
    repe scasd
    jne .bad
    mov rdx,[wptr_val]
    sub rdx,842
    cmp rdx,64
    ja .bad
    shl rdx,2
    lea rsi,[ring+842*4]
    mov edi,1
    mov eax,1
    syscall
    xor edi,edi
    mov eax,60
    syscall
.bad:
    ud2
%endif

%ifdef PROBE_START
section .bss
input: resq 3
storage: resd KFD_RING_DWORDS
section .text
global _start
_start:
    xor eax,eax
    xor edi,edi
    lea rsi,[input]
    mov edx,24
    syscall
    cmp eax,24
    jne .bad
    mov rdi,[input]
    mov rsi,[input+8]
    mov edx,[input+16]
    lea rcx,[storage]
    call probe_take
    mov [input],rax
    cmp rax,-1
    jne .write
    lea rdi,[storage]
    mov ecx,KFD_RING_DWORDS
    xor eax,eax
    repe scasd
    jne .bad
.write:
    mov eax,1
    mov edi,1
    lea rsi,[input]
    mov edx,8
    syscall
    xor edi,edi
    mov eax,60
    syscall
.bad:
    ud2
%endif
