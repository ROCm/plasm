; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Two prompt tokens and a speculative iteration on one real M2 producer.
; Replace the embeddings, device registers, fence progress and GPU output.
bits 64
default rel
%include "q4_step.inc"
%include "q4_sequence.inc"

section .bss
timer_port: resw 1
gpu_bar0: resq 1
gpu_bar1: resq 1
amd_fb_start: resq 1
input:
agreement: resd 1
lose: resd 1
start_wptr: resq 1
alignb 64
bar: resb 0x45000
arena: resb 0x200000
result:
status: resd 1
slot: resd 1
batch_error: resd 1
emitted: resd 1
tokens: resd 4
kicks: resq 1
last_wptr: resq 1
current: resq 1
hidden: resq 1
counts: resd 8
stream: resd 2*M2_RING_DWORDS

section .text
q4_embed_token:
    ; Inject a sticky loss after earlier batches have completed.
    mov eax,[kicks]
    inc eax
    cmp eax,[lose]
    jne .done
    mov dword [amd_m2_batch_err],1
.done:
q4_ple_lookup:
amd_hdp_flush:
amd_gc0_w:
amd_grbm_select:
    ret

q4_tok_print:
    mov eax,[emitted]
    cmp eax,4
    jae failed
    test eax,eax
    jz .print
    mov ecx,[agreement]
    inc ecx
    cmp ecx,[q4_cur_slot]
    jne failed
    shl rcx,26
    add rcx,[q4_state_va]
    cmp rcx,[q4_gdn_cur]
    jne failed
.print:
    lea rdx,[tokens]
    mov [rdx+rax*4],edi
    inc dword [emitted]
    ret

amd_grbm_deselect:
    ; Observe actual ring words at kick, including wrap padding. Return
    ; completion for exactly the fence at the tail of this publication.
    mov rdi,[last_wptr]
    mov rsi,[bar+M2_VRAM_WPTR_OFF-M2_VRAM_RING_OFF]
    cmp rsi,[amd_m2_wptr]
    jne failed
    mov rax,rsi
    sub rax,rdi
    cmp rax,M2_RING_DWORDS
    jae failed
    cmp eax,10
    jb failed
    mov rax,rsi
    sub rax,[start_wptr]
    cmp rax,2*M2_RING_DWORDS
    ja failed
    lea r8,[stream]
    lea r8,[r8+rax*4]
    lea r9,[bar]
    mov rcx,rdi
    sub rcx,rsi
.copy:
    mov eax,edi
    and eax,M2_RING_DWORDS-1
    mov edx,[r9+rax*4]
    mov [r8+rcx*4],edx
    inc rdi
    inc rcx
    jnz .copy
    mov [last_wptr],rsi
    cmp dword [r8-32],0xC0064900
    jne failed
    cmp dword [r8-20],M2_VRAM_FENCE_OFF
    jne failed
    mov rax,[r8-12]
    cmp rax,[amd_m2_fence_seq]
    jne failed
    mov [bar+M2_VRAM_FENCE_OFF-M2_VRAM_RING_OFF],rax
    mov rcx,[kicks]
    cmp ecx,8
    jae failed
    lea rdx,[counts]
    mov eax,[q4_queued_disps]
    mov [rdx+rcx*4],eax
    inc qword [kicks]
    ; Faults at the first completion, before the producer returns.
    cmp dword [lose],9
    jne .stale
    inc qword [amd_m2_fence_seq]
.stale:
    cmp dword [lose],10
    jne .back
    mov rax,[amd_m2_fence_seq]
    mov [q4_step_fence],rax
.back:
    cmp dword [lose],11
    jne .owner
    mov qword [q4_step_fence],-1
.owner:
    cmp dword [lose],12
    jne .count
    mov dword [q4_step_open],0
.count:
    cmp dword [lose],13
    jne .vote
    inc word [q4_step_left]
.vote:
    ; Return token 17 from prefill, then drafts 18..20, then the
    ; selected agreement prefix followed by a stop token.
    lea rdx,[arena+Q4_SLOT_HOST_ARGMAX]
    lea eax,[rcx+15]
    mov [rdx],eax
    cmp ecx,6
    jne .done
    mov dword [rdx],18
    mov dword [rdx+4],19
    mov dword [rdx+8],20
    mov dword [rdx+12],21
    mov eax,[agreement]
    mov dword [rdx+rax*4],Q4_EOS_ID
.done:
    ret

global _start
_start:
    xor eax,eax
    xor edi,edi
    lea rsi,[input]
    mov edx,16
    syscall
    cmp eax,16
    jne failed
    cmp dword [agreement],3
    ja failed
    lea rax,[bar-M2_VRAM_RING_OFF]
    mov [gpu_bar0],rax
    lea rax,[arena]
    mov [q4_arena_cpu],rax
    mov rax,M2_VA_BASE+Q4_VRAM_ARENA_OFF
    mov [q4_arena_va],rax
    mov rax,M2_VA_BASE+Q4_VRAM_STATE_OFF
    mov [q4_state_va],rax
    call initial_slots
    mov rax,[start_wptr]
    mov [last_wptr],rax
    mov [amd_m2_wptr],rax
    mov [amd_m2_rfloor],rax
    mov rax,0xFFFFFFFC
    mov [amd_m2_fence_seq],rax
    lea rdi,[q4_layers]
    mov ecx,41
    xor esi,esi
    xor edx,edx
.layer:
    mov dword [rdi+Q4Layer.t_gate_exps],12
    mov dword [rdi+Q4Layer.t_up_exps],12
    mov dword [rdi+Q4Layer.t_down_exps],14
    cmp ecx,1
    je .attention
    lea eax,[rcx-2]
    test eax,3
    jz .attention
    mov [rdi+Q4Layer.state_idx],esi
    inc esi
    jmp .next
.attention:
    mov [rdi+Q4Layer.state_idx],edx
    inc edx
    mov dword [rdi+Q4Layer.is_full_attn],1
.next:
    add rdi,Q4Layer_size
    loop .layer
    lea rdi,[q4_k_meta]
    xor eax,eax
.kernel:
    mov [rdi+4],eax
    mov [rdi+8],eax
    mov edx,eax
    shl edx,12
    mov [rdi],edx
    add rdi,16
    inc eax
    cmp eax,55
    jb .kernel
    cmp dword [lose],14
    jne .init
    mov dword [q4_step_open],1
.init:
    call q4_init_sh_state
    cmp dword [lose],15
    jne .pending
    mov dword [q4_step_open],1
.pending:
    cmp dword [lose],16
    jne .enter
    mov qword [q4_step_left],1
.enter:
    sub rsp,32
    mov qword [rsp+16],10
    mov dword [q4_tok_hist],100
    mov dword [q4_tok_hist+4],101
    mov r13d,2
    jmp q4_run_prompt

q4_fatal:
    mov [status],edi
report:
    cmp dword [status],0
    jne .error
    cmp dword [q4_step_open],0
    jne failed
    cmp qword [q4_step_left],0
    jne failed
    jmp .slot
.error:
    cmp dword [status],0xE0FE
    jne .slot
    cmp dword [q4_step_open],1
    jne failed
    cmp qword [q4_step_left],0
    je failed
.slot:
    mov eax,[q4_cur_slot]
    mov [slot],eax
    mov eax,[amd_m2_batch_err]
    mov [batch_error],eax
    mov rax,[q4_gdn_cur]
    mov [current],rax
    mov rax,[q4_h_mtp_ptr]
    mov [hidden],rax
    lea rsi,[result]
    mov rdx,[last_wptr]
    sub rdx,[start_wptr]
    lea rdx,[rdx*4+stream-result]
.write:
    mov edi,1
    mov eax,1
    syscall
    test rax,rax
    jle failed
    add rsi,rax
    sub rdx,rax
    jnz .write
    xor edi,edi
    jmp exit
amd_delay_ms:
failed:
    mov edi,1
exit:
    mov eax,60
    syscall
