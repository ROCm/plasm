; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Host the standard firmware step producers through the M2 boundary.
; Each row holds the actual packet count in dwords, up to 63 dwords
; and a snapshot of the current 128-byte argument slot.
bits 64
default rel
%include "q4_step.inc"

section .bss
amd_m2_pkt_buf: resd 64
amd_m2_fence_seq: resq 1
amd_fb_start: resq 1
gpu_bar0: resq 1
fence: resq 1
arena: resb 0x200000
used: resd 1
%ifdef CHECK_ADMISSION
request: resb 40
result: resb 24
%endif
records: resb 1536 * 384

section .text
q4_embed_token:
%ifdef CHECK_ADMISSION
    ; A dirty entry must fail before any embedding work starts.
    jmp bad
%else
%ifdef VERIFY_FOUR
    lea rax,[q4_b4_rows]
    cmp dword [q4_plan_count],1162
%elifdef DRAFT_HEAD
    lea rax,[q4_mtp_rows]
    cmp dword [q4_plan_count],38 + DRAFT_HEAD*7
%else
    lea rax,[q4_prefill_rows]
    cmp dword [q4_plan_count],1157
%endif
    jne q4_fatal
    cmp [q4_plan_rows],rax
    jne q4_fatal
    lea rax,[q4_layers]
    cmp [q4_plan_layers],rax
    jne q4_fatal
%endif
q4_ple_lookup:
    ret
amd_m2_next_fence:
    cmp ecx,10
    jne q4_fatal
    inc qword [amd_m2_fence_seq]
    mov rax,[amd_m2_fence_seq]
    ret
amd_m2_submit:
    sub rsp,8
    call amd_m2_ring_append
    add rsp,8
    mov rax,[amd_m2_fence_seq]
    mov [fence],rax
    mov dword [arena+Q4_SLOT_HOST_ARGMAX],123
    xor eax,eax
    ret
amd_m2_ring_append:
    cmp ecx,63
    ja q4_fatal
    mov eax,[used]
    cmp eax,1536
    jae q4_fatal
    inc dword [used]
    push rdi
    push rcx
    imul eax,eax,384
    lea rdi,[records]
    add rdi,rax
    mov [rdi],ecx
    lea rdx,[rdi+256]
    add rdi,4
    rep movsd
    mov eax,[q4_ka_idx]
    test eax,eax
    jz .init
    cmp eax,8192
    ja q4_fatal
    dec eax
    shl eax,7
    lea rsi,[arena+Q4_SLOT_KERNARG]
    add rsi,rax
    mov rdi,rdx
    mov ecx,16
    rep movsq
.init:
    pop rcx
    pop rdi
    xor eax,eax
    ret
global _start
_start:
    lea rax,[arena]
    mov [q4_arena_cpu],rax
    mov rax,M2_VA_BASE+Q4_VRAM_ARENA_OFF
    mov [q4_arena_va],rax
    mov rax,M2_VA_BASE+Q4_VRAM_STATE_OFF
    mov [q4_state_va],rax
    lea rax,[fence-M2_VRAM_FENCE_OFF]
    mov [gpu_bar0],rax
%ifdef CHECK_ADMISSION
    ; (operation, sent, allocated, kernel, groups, threads, barrier, type, address)
    xor eax,eax
    xor edi,edi
    lea rsi,[request]
    mov edx,40
    syscall
    cmp eax,40
    jne bad
    mov eax,[request+4]
    mov [q4_queued_disps],eax
    mov eax,[request+8]
    mov [q4_ka_idx],eax
    mov rax,[request+32]
    mov [q4_cur_ka_va],rax
    cmp dword [request],3
    je .begin
    ; Raw operations with no admitted plan must fail even when the
    ; fields or counters could otherwise describe a valid prefix.
    mov dword [q4_plan_count],Q4_PREFILL_COUNT
    Q4_BEGIN_STEP Q4_PREFILL_COUNT
    cmp dword [request],10
    jb .admitted
    cmp dword [request],13
    jae .wrong_count
    mov dword [q4_step_open],0
    sub dword [request],10
    jmp .admitted
.wrong_count:
    inc word [q4_step_left]
    sub dword [request],13
.admitted:
    cmp dword [request],6
    je .dispatch
    cmp dword [request],7
    je .allocate
    cmp dword [request],8
    je .flush
    lea rax,[q4_prefill_rows]
    ; Make an out-of-range row look exactly like the valid first row.
    ; The index check must refuse it even with matching fields.
    cmp dword [request+4],Q4_PREFILL_COUNT
    jne .ready
    sub rax,Q4_PREFILL_COUNT*8
.ready:
    mov [q4_plan_rows],rax
    cmp dword [request],9
    jne .layers
    mov dword [q4_step_open],0
    call q4_init_sh_state
    jmp bad
.layers:
    lea rax,[q4_layers]
    mov [q4_plan_layers],rax
    mov ecx,[request+28]
    mov [rax+Q4Layer.t_gate_exps],ecx
    mov dword [rax+Q4Layer.t_up_exps],Q4_GGML_TYPE_Q5_K
    mov dword [rax+Q4Layer.t_down_exps],Q4_GGML_TYPE_Q6_K
    cmp dword [request],4
    jne .active
    mov dword [q4_step_open],0
    mov qword [q4_step_left],0
    jmp .begin
.active:
    cmp dword [request],2
    je .allocate
    cmp dword [request],1
    je .flush
    cmp dword [request],5
    jne .dispatch
    mov qword [q4_arena_va],-Q4_SLOT_KERNARG
.dispatch:
    mov edi,[request+12]
    mov edx,[request+16]
    mov ecx,[request+20]
    mov r8d,[request+24]
    call q4_dispatch_b
    jmp .success
.begin:
    Q4_BEGIN_STEP Q4_PREFILL_COUNT
    mov edi,17
    mov esi,7
    call q4_forward_token
    jmp bad
.allocate:
    call q4_ka_alloc
    jmp .success
.flush:
    call q4_flush_ring
.success:
    xor edi,edi
    jmp report
%endif
    call initial_slots
    mov rax,0x1234567800001000
    mov [q4_ple_nk],rax
    add rax,0x1000
    mov [q4_ple_nq],rax
    add rax,0x1000
    mov [q4_ple_nc],rax
    lea rdi,[q4_layers]
    xor esi,esi
    xor edx,edx
%rep 10
%rep 3
    mov [rdi+Q4Layer.state_idx],esi
    inc esi
    add rdi,Q4Layer_size
%endrep
    mov dword [rdi+Q4Layer.is_full_attn],1
    mov [rdi+Q4Layer.state_idx],edx
    inc edx
    add rdi,Q4Layer_size
%endrep
    lea rdi,[q4_layers]
    mov ecx,41
.moe:
%ifdef VERIFY_FOUR
    mov dword [rdi+Q4Layer.t_gate_exps],GATE
    mov dword [rdi+Q4Layer.t_up_exps],GATE
    mov dword [rdi+Q4Layer.t_down_exps],DOWN
    mov qword [rdi+Q4Layer.stride_gate_exp],0x20000
    mov qword [rdi+Q4Layer.stride_up_exp],0x20000
%else
    mov dword [rdi+Q4Layer.t_gate_exps],Q4_GGML_TYPE_Q4_K
    mov dword [rdi+Q4Layer.t_up_exps],Q4_GGML_TYPE_Q5_K
    mov dword [rdi+Q4Layer.t_down_exps],Q4_GGML_TYPE_Q6_K
%endif
    add rdi,Q4Layer_size
    loop .moe
%ifdef BREAK_FIELD
    ; A mismatch in the last layer must still prevent the fence.
    inc dword [q4_layers+39*Q4Layer_size+BREAK_FIELD]
%ifdef BOTH_STRIDES
    inc dword [q4_layers+39*Q4Layer_size+Q4Layer.stride_up_exp+4]
%endif
%endif
    ; Give each simulated kernel a unique program address and resources.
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
    call q4_init_sh_state
    mov edi,17
    mov esi,7
%ifdef VERIFY_FOUR
    Q4_BEGIN_STEP Q4_B4_COUNT
    lea rdi,[q4_batch_toks]
    call q4_forward_batch4
%elifdef DRAFT_HEAD
    Q4_BEGIN_STEP (Q4_MTP_KV_COUNT + DRAFT_HEAD*7)
    mov ecx,DRAFT_HEAD
    mov rdx,[q4_state_va]
    add rdx,Q4_ACT_H_TRUNK
    call q4_mtp_step
%else
    Q4_BEGIN_STEP Q4_PREFILL_COUNT
    call q4_forward_token
    cmp eax,123
    jne q4_fatal
%endif
    Q4_STEP_DRAINED
    cmp dword [q4_plan_count],0
    jne q4_fatal
    cmp dword [q4_queued_disps],0
    jne q4_fatal
    cmp dword [q4_ka_idx],0
    jne q4_fatal
    cmp qword [q4_plan_rows],0
    jne q4_fatal
    cmp qword [q4_plan_layers],0
    jne q4_fatal
    imul edx,[used],384
    lea rsi,[records]
    mov edi,1
.write:
    mov eax,1
    syscall
    test rax,rax
    jle q4_fatal
    add rsi,rax
    sub rdx,rax
    jnz .write
    xor edi,edi
    jmp exit
q4_fatal:
%ifdef BREAK_FIELD
    cmp edi,0xE0FD
    jne .bad
    cmp qword [amd_m2_fence_seq],0
    jne .bad
    mov edi,42
    jmp exit
.bad:
%endif
%ifdef CHECK_DRAIN
    cmp edi,0xE0FD
    jne .other
    mov edi,42
    jmp exit
.other:
%endif
%ifdef CHECK_ADMISSION
    cmp edi,0xE0FD
    jne bad
report:
    mov [result],edi
    mov eax,[used]
    mov [result+4],eax
    mov eax,[q4_queued_disps]
    mov [result+8],eax
    mov eax,[q4_ka_idx]
    mov [result+12],eax
    mov rax,[amd_m2_fence_seq]
    mov [result+16],rax
    lea rsi,[result]
    mov edx,24
    mov edi,1
    mov eax,1
    syscall
    cmp eax,24
    jne bad
    xor edi,edi
    jmp exit
bad:
%endif
    mov edi,1
exit:
    mov eax,60
    syscall
