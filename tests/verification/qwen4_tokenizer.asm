; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Exercise the firmware tokenizer on resident metadata. The host supplies
; optional lengths for negative cases. No device or UEFI calls are needed.
bits 64
default rel
%include "q4_token.inc"
section .bss
input: resq 3
section .data
k_q4_tokens: dq 0, 263
incbin "vocab.bin"
align 4096
times (4096-24) db 0
k_q4_merges: dq 0, 1, 0
body: incbin "merge.bin", 8
section .text
q4_gg_meta:
    mov rax,rdi
    ret
global _start
_start:
    xor eax,eax
    xor edi,edi
    lea rsi,[input]
    mov edx,24
    syscall
    cmp rax,24
    jne .error
    mov rax,[input]
    mov [k_q4_tokens+8],rax
    mov rax,[input+8]
    mov [k_q4_merges+8],rax
    mov rax,[input+16]
    mov [k_q4_merges+16],rax
    ; Invalid counts and lengths must fail before touching the rule.
    ; A second, unrelated rejection cannot satisfy this test.
    cmp qword [input+8],1
    jne .protect
    cmp rax,3
    jb .protect
    cmp rax,513
    jbe .ready
.protect:
    mov eax,10
    lea rdi,[body]
    mov esi,4096
    xor edx,edx
    syscall
    test eax,eax
    jnz .error
.ready:
    mov qword [q4_ple_mult],-1
    mov qword [state_end],-1
    call q4_tok_init
    cmp qword [q4_ple_mult],-1
    jne .error
    cmp qword [state_end],-1
    jne .error
    cmp dword [q4_tok_im_start],256
    jne .error
    cmp dword [q4_tok_think_end],259
    jne .error
    cmp byte [q4_rev_bytes+256],0
    jne .error
    mov edi,260
    mov esi,261
    call q4_lookup_merge
    test eax,eax
    jnz .error
    cmp edx,262
    jne .error
    xor edi,edi
    jmp exit
.error:
    mov edi,2
    jmp exit
q4_fatal:
    cmp edi,0xDEAD0011
    jne _start.error
    mov edi,1
exit:
    mov eax,60
    syscall
