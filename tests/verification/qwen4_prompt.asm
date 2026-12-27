; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Run the standard firmware piece writer and prompt builder with no
; merges. Stop after computing the embedding address, before any load.
bits 64
default rel
%include "q4_prompt.inc"
    mov [address],rax
    jmp report

section .bss
request: resd 4
text: resb 4100
output:
refused: resd 1
first: resd 1
last: resd 1
guard: resd 1
scratch: resd 1
address: resq 1
end_output:

section .text
s_q4_sys_hdr:
s_q4_user_nl:
s_q4_nl_only:
s_q4_asst_nl: db 0
q4_lookup_merge:
    mov eax,-1
    ret

global _start
_start:
    xor eax,eax
    xor edi,edi
    lea rsi,[request]
    mov edx,16
    syscall
    cmp eax,16
    jne bad
    mov dword [q4_piece_ids+4095*4],-1
    mov dword [q4_tok_hist],-1
    mov dword [q4_tok_hist+2047*4],-1
    mov dword [q4_tok_hist+2048*4],-1
    mov eax,[request+12]
    mov [q4_byte_ids+65*4],eax
    mov [q4_tok_think_end],eax
    cmp dword [request],2
    je .embed
    mov ecx,[request+4]
    cmp ecx,4097
    ja bad
    lea rdi,[text]
    mov al,65
    rep stosb
    cmp dword [request],1
    je .chat
    mov ecx,[request+4]
    mov eax,[request+8]
    lea rdi,[q4_tok_hist]
    lea rdi,[rdi+rax*4]
    lea rsi,[text]
    call q4_encode_piece
    jmp report
.chat:
    lea rdi,[text]
    lea rsi,[q4_tok_hist]
    call q4_tok_encode_chat_prompt
    mov [address],rax
    jmp report
.embed:
    mov edi,eax
    mov qword [q4_tok_embd_host],4096
    jmp q4_embed_token

q4_plan_invalid:
    mov dword [refused],1
report:
    mov eax,[q4_tok_hist]
    mov [first],eax
    mov eax,[q4_tok_hist+2047*4]
    mov [last],eax
    mov eax,[q4_tok_hist+2048*4]
    mov [guard],eax
    mov eax,[q4_piece_ids+4095*4]
    mov [scratch],eax
    mov edi,1
    mov eax,1
    lea rsi,[output]
    mov edx,end_output-output
    syscall
    xor edi,edi
    jmp quit
bad:
    mov edi,1
quit:
    mov eax,60
    syscall
