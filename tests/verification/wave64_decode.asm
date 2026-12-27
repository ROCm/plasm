; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Run the engine's mirror wait with synthetic progress and a drain stub.
bits 64
default rel
%include "qwen4_consts.inc"
section .bss
g_arena: resq 1
g_step_polls: resq 1
g_mp_cur: resq 1
empty: resd 1
c4_pend: resd 1
c4_osl: resd 4
mode: resd 1
status: resd 1
pauses: resd 1
drains: resd 1
printed: resd 1
arena: resb KSLOT_ARENA_SIZE

section .text
global _start
_start:
    xor eax,eax
    xor edi,edi
    lea rsi,[mode]
    mov edx,4
    syscall
    cmp eax,4
    jne bad
    lea rax,[empty]
    mov [g_mp_cur],rax
    lea rax,[arena]
    mov [g_arena],rax
    mov dword [arena+KSLOT_STEP_MIRROR+8],1
    mov dword [arena+KSLOT_STEP_RING+4],19
    mov r12d,1
    mov ebp,2
    cmp dword [mode],0
    jne .stall
    mov dword [arena+KSLOT_STEP_MIRROR],1
.stall:
%ifdef MULTI
    cmp dword [mode],7
    jb .start
    mov r12d,3
    mov eax,[mode]
    add eax,Q4_MAX_SEQ-7
    mov [arena+(3 << C4_HX_SHIFT)+KSLOT_STEP_MIRROR+8],eax
    jmp c4_out_free
%endif
    cmp dword [mode],8
    jne .start
    mov dword [arena+KSLOT_STEP_MIRROR+8],Q4_MAX_SEQ+1
.start:
%imacro pause 0
    pause
    inc dword [pauses]
    cmp dword [pauses],1
    jne %%later
    cmp dword [g_step_polls],1 << 24
    jne bad
    mov dword [g_step_polls],3
%%later:
    cmp dword [pauses],3
    ja bad
    cmp dword [pauses],2
    jne %%end
    cmp dword [mode],1
    jne %%stop
    mov dword [arena+KSLOT_STEP_MIRROR],1
%%stop:
    cmp dword [mode],5
    jne %%printed
    mov dword [arena+KSLOT_STEP_MIRROR+4],1
%%printed:
    cmp dword [mode],7
    jne %%end
    mov dword [arena+KSLOT_STEP_MIRROR+8],2
%%end:
%endmacro
%include "poll.inc"
%unimacro pause 0
%ifdef MULTI
.build:
%else
.dec_build:
%endif
    mov eax,1
    jmp report
%ifndef MULTI
.dec_stop:
%endif
c4_finish:
    mov eax,2
    jmp report
c4_drain:
bad:
    ud2
tok_print:
    cmp edi,19
    jne bad
    inc dword [printed]
    xor r8d,r8d
    ret
c4_poll:
    xor eax,eax
    cmp dword [arena+KSLOT_STEP_MIRROR+4],0
    sete al
    ret
kfd_sync:
    inc dword [drains]
    cmp dword [drains],1
    jne bad
    xor r8d,r8d
    mov eax,[mode]
    cmp eax,6
    jne .no_stop
    mov dword [arena+KSLOT_STEP_MIRROR+4],1
.no_stop:
    cmp eax,2
    je .ack
    cmp eax,3
    jne .result
.ack:
    mov dword [arena+KSLOT_STEP_MIRROR],1
.result:
    cmp eax,2
    sete al
    movzx eax,al
    neg rax
    ret
%ifdef MULTI
%include "release.inc"
    cmp dword [c4_osl+3*4],Q4_MAX_SEQ
    jne bad
    mov eax,3
    jmp report
%endif
kfd_batch_abort:
    mov eax,5
report:
    mov [status],eax
    lea rsi,[status]
    mov edx,16
    mov edi,1
    mov eax,1
    syscall
    cmp eax,16
    jne bad
    xor edi,edi
    mov eax,60
    syscall
