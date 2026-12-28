; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Host one iteration of the standard firmware draft and commit loop.
; Keep the actual slot planner. Replace the device results and output.
bits 64
default rel
%define Q4_B4_COUNT 1162
%define Q4_MTP_COUNT 45
%define Q4_MTP_KV_COUNT 38
%include "q4_commit.inc"
    inc qword [amd_m2_fence_seq]
    Q4_END_PLAN
    ; Return from the production slot loop with a controlled completion.
    cmp dword [fault],1
    jne .bases
    inc dword [q4_b4_slots+12]
.bases:
    cmp dword [fault],2
    jne .pending
    add qword [q4_b4_bases+24],8
.pending:
    cmp dword [fault],3
    jne .args
    inc dword [q4_queued_disps]
.args:
    cmp dword [fault],4
    jne .ok
    inc dword [q4_ka_idx]
.ok:
    mov rax,[target]
    mov rdx,[target+8]
    mov [arena+Q4_SLOT_HOST_ARGMAX],rax
    mov [arena+Q4_SLOT_HOST_ARGMAX+8],rdx
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

section .bss
amd_m2_fence_seq: resq 1
q4_b4_rows: resq 1  ; only the planner runs in this fixture
timer_port: resw 1
arena: resb 0x40000
request:
position: resd 1
slot: resd 1
limit: resd 1
tokens: resd 4
target: resd 4
fault: resd 1
end_request:
result:
status: resd 1
next: resd 1
keep: resd 1
bonus: resd 1
emitted: resd 1
steps: resd 1
printed: resd 4
gdn: resq 1
conv: resq 1
ple: resq 1
hidden: resq 1
end_result:

section .text
q4_embed_token:
q4_ple_lookup:
    ret

q4_mtp_step:
    shr qword [q4_step_left],16
    inc qword [amd_m2_fence_seq]
    mov eax,[steps]
    cmp eax,3
    ja bad
    lea r8,[tokens]
    cmp edi,[r8+rax*4]
    jne bad
    add esi,1
    sub esi,eax
    cmp esi,[position]
    jne bad
    inc dword [steps]
    cmp eax,3
    je .last
    cmp ecx,1
    jne bad
    cmp rdx,[q4_h_mtp_ptr]
    jne bad
    mov eax,[r8+rax*4+4]
    ret
.last:
    test ecx,ecx
    jnz bad
    mov rax,[q4_state_va]
    add rax,Q4_ACT_H_TRUNK+2*32768
    cmp rdx,rax
    jne bad
    cmp dword [fault],5
    je q4_plan_invalid
    cmp dword [fault],6
    jne .return
    inc dword [q4_queued_disps]
.return:
    cmp dword [fault],7
    jne .complete
    inc dword [q4_ka_idx]
.complete:
    ret

q4_tok_print:
    mov eax,[emitted]
    cmp eax,4
    jae bad
    lea rdx,[printed]
    mov [rdx+rax*4],edi
    inc dword [emitted]
    cmp dword [fault],8
    jne .return
    ; A later update cannot change the snapshot during printing.
    mov dword [arena+Q4_SLOT_HOST_ARGMAX+12],-1
.return:
    ret

global _start
_start:
    xor eax,eax
    xor edi,edi
    lea rsi,[request]
    mov edx,end_request-request
    syscall
    cmp eax,end_request-request
    jne bad
    sub rsp,32
    mov eax,[limit]
    mov [rsp+16],rax
    mov r14d,[position]
    mov r15d,[tokens]
    xor r12d,r12d
    mov eax,[slot]
    mov [q4_cur_slot],eax
    mov dword [q4_tok_im_end],248045
    mov eax,[fault]
    sub eax,12
    cmp eax,3
    jae .no_stop
    lea rdx,[tokens]
    mov eax,[rdx+rax*4+4]
    mov [q4_tok_im_end],eax
.no_stop:
    lea rdx,[arena]
    mov [q4_arena_cpu],rdx
    mov rdx,0x120000000
    mov [q4_state_va],rdx
    add rdx,Q4_ACT_H_MTP
    mov [q4_h_mtp_ptr],rdx
    cmp dword [fault],9
    jne .check_queue
    inc qword [q4_plan_rows]
.check_queue:
    cmp dword [fault],10
    jne .check_args
    inc dword [q4_queued_disps]
.check_args:
    cmp dword [fault],11
    jne .enter
    inc dword [q4_ka_idx]
.enter:
    jmp q4_run_prompt.enter

bad:
    mov edi,1
    jmp quit
q4_plan_invalid:
    mov dword [status],2
    jmp report
report:
    mov [next],r14d
    mov eax,[q4_cur_slot]
    mov [keep],eax
    mov [bonus],r15d
    mov rax,[q4_gdn_cur]
    mov [gdn],rax
    mov rax,[q4_conv_cur]
    mov [conv],rax
    mov rax,[q4_ple_cur]
    mov [ple],rax
    mov rax,[q4_h_mtp_ptr]
    mov [hidden],rax
    mov edi,1
    mov eax,1
    lea rsi,[result]
    mov edx,end_result-result
    syscall
    xor edi,edi
quit:
    mov eax,60
    syscall
