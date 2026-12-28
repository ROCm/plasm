; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Both instructions have the same displacement before linking. Only their
; ELF relocations can distinguish the correct slot from its neighbor.
bits 64
default rel
section .bss
    resq 1
ht_abort_sp: resq 2
section .text
global _start, hs_test_main
_start:
    call hs_test_main
    ud2
hs_test_main:
    jmp ht_run
ht_run:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 24
    mov [ht_abort_sp + SAVE_DELTA], rsp
    jmp ht_lost
.lost:
    add rsp, 24
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
ht_lost:
    mov rsp, [ht_abort_sp + LOAD_DELTA]
    jmp ht_run.lost
