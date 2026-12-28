; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; The real callers populate a CPU arena. Run the real AQL writers and
; replace the device's progress at the first pause of each signal wait.
%imacro pause 0
    mov qword [probe_signal+8],0
    pause
%endmacro
%include "kfd.asm"

section .bss
alignb 256
probe_arena:    resb 0x40000
probe_ring:     resb 256*64
probe_queue:    resb 256
probe_bell:     resq 1
probe_signal:   resq 8

section .data
probe_base:     dq probe_arena

section .text
global probe_init, probe_alloc, probe_print, probe_fini
probe_init:
    lea rax,[probe_ring]
    mov [va_ring],rax
    lea rax,[probe_queue]
    mov [va_ptrs],rax
    lea rax,[probe_bell]
    mov [doorbell_ptr],rax
    lea rax,[probe_signal]
    mov [va_sig],rax
    xor eax,eax
    ret
probe_alloc:
    cmp rdi,0x40000
    ja probe_error
    lea rax,[probe_arena]
    ret
probe_print:
    ret

; Supply the two expected smoke outputs so both caller phases can run.
; No dense output or smoke arithmetic is being tested.
global probe_dispatch, probe_sync
probe_dispatch:
    sub rsp,8
    call kfd_dispatch
    add rsp,8
    mov edx,0x1000
    jmp probe_output
probe_sync:
    sub rsp,8
    call kfd_sync
    add rsp,8
    mov edx,0x2000 + 199
probe_output:
    lea rdi,[probe_arena + 0x10000]
    mov ecx,16384
.loop:
    mov [rdi],edx
    add edx,3
    add rdi,4
    dec ecx
    jnz .loop
    ret

probe_fini:
    sub rsp,8
    lea rsi,[probe_base]
    mov edx,8
    call probe_write
    lea rsi,[probe_arena]
    mov edx,0x8000
    call probe_write
    add rsp,8
    lea rsi,[probe_ring]
    mov rdx,[wptr_val]
    cmp rdx,256
    ja probe_error
    shl edx,6
probe_write:
    mov edi,1
    mov eax,SYS_write
    syscall
    test rax,rax
    jle probe_error
    add rsi,rax
    sub rdx,rax
    jnz probe_write
    ret
probe_error:
    ud2
