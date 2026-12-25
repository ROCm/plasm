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
%ifdef KFD_RING_CHUNK
    mov qword [ring_floor],0
%endif
    sub rsp,8
    call kfd_enqueue
    add rsp,8
    mov rax,[wptr_val]
    ret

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
    lea rdi,[probe_desc]
    lea rsi,[probe_ring]
    mov edx,PROBE_GRID
    mov ecx,256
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
