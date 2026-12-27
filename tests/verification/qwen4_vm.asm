; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Execute the initial Qwen4 table builder with dirty table memory.
; Report the directory and leaf pool as they stand at invalidation.
bits 64
default rel
%define GUEST
%define HAVE_QWEN4
section .bss
gpu_bar0: resq 1
issued: resd 1
root: resd 1
flushes: resd 1
tables: resb 0xCB000

section .text
%include "baremetal/drivers/amd_gfx12/amd_gpuvm.asm"
%include "q4_vm.inc"
global _start
_start:
    lea rdi,[tables]
    lea rax,[rdi-0x01050000]
    mov [gpu_bar0],rax
    mov ecx,0xCB000
    mov al,0xA5
    rep stosb
    call amd_m2_setup_compute_gpuvm
%ifdef TIMEOUT
    test eax,eax
    jnz fail
%else
    test eax,eax
    jz fail
%endif
    cmp dword [issued],2
    jne fail
    cmp dword [flushes],2
    jne fail
    xor edi,edi
    jmp exit
fail:
    mov edi,1
exit:
    mov eax,60
    syscall
amd_hdp_flush:
    inc dword [flushes]
amd_delay_ms:
    ret
amd_gc0_r:
    xor eax,eax
    cmp edi,0x1659
    jne .read
    cmp dword [issued],1
    jne fail
%ifndef TIMEOUT
    inc eax
%endif
.read:
    ret
amd_gc0_w:
    cmp edi,0x168F
    jne .semaphore
    mov [root],esi
.semaphore:
    cmp edi,0x1635
    jne .request
    test esi,esi
    jnz .return
    cmp dword [issued],1
    jne fail
    inc dword [issued]
    ret
.request:
    cmp edi,0x1647
    jne .return
    cmp esi,1
    jne fail
    cmp dword [root],0x01050001
    jne fail
    cmp dword [flushes],1
    jne fail
    cmp dword [issued],0
    jne fail
    inc dword [issued]
    lea rsi,[tables]
    mov edx,0xCB000
.write:
    mov edi,1
    mov eax,1
    syscall
    test rax,rax
    jle fail
    add rsi,rax
    sub rdx,rax
    jnz .write
.return:
    ret
