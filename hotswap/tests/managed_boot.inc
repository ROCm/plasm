; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; A single boot session with no external evaluator. Admit a sealed candidate
; to staging, deny promotion, release it and check the golden batch.
%if HT_N != HM_BOOT_WORDS || HT_SLOT != 0
%error "managed boot workload differs from controller admission"
%endif
ht_managed_boot:
    push rbx
    lea rdi,[ht_manager]
    lea rsi,[ht_ctx]
    mov edx,1
    mov ecx,2
    mov r8d,3
    call hsm_init
    test rax,rax
    jnz .failed
    lea rbx,[ht_request]
    mov qword [rbx+HsRequest.session],1
    mov qword [rbx+HsRequest.owner],1
    mov qword [rbx+HsRequest.slot],HT_SLOT
    lea rax,[ht_gen1]
    mov [rbx+HsRequest.data],rax
    mov qword [rbx+HsRequest.count],ht_gen1_end - ht_gen1
    lea rax,[ht_rc1]
    mov [ht_control+HsControl.receipt],rax
    mov eax,HM_STAGE
    call .step
    test rax,rax
    jnz .failed
    mov eax,HM_PROMOTE
    call .step
    cmp rax,HS_E_STATE
    jne .failed
    mov eax,HM_RELEASE
    call .step
    test rax,rax
    jnz .failed
    call ht_prepare
    mov rax,[ht_kernarg_gpu]
    mov [rbx+HsRequest.data],rax
    mov qword [rbx+HsRequest.count],HT_N
    mov eax,HM_BEGIN
    call .step
    test rax,rax
    jnz .failed
    mov eax,HM_ENQUEUE
    call .step
    test rax,rax
    jnz .close
    mov eax,HM_ENQUEUE
    call .step
.close:
    ; Even a rejected enqueue must be closed and finished. A lost batch
    ; cannot finish successfully, so never read the output before finish.
    mov eax,HM_CLOSE
    call .step
    test rax,rax
    jnz .failed
    mov eax,HM_FINISH
    call .step
    test rax,rax
    jnz .failed
    xor edi,edi
    call ht_verify
    pop rbx
    ret
.failed:
    mov eax,1
    pop rbx
    ret
.step:
    mov [rbx+HsRequest.op],rax
    lea rdi,[ht_manager]
    mov rsi,rbx
    lea rdx,[ht_control]
    jmp hsm_step
