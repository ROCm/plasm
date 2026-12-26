; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Single-queue controller. Only hosted conformance tests exercise
; authorization and recovery using synthetic supervisor records.
; Linked images have no protected evaluator or checkpoint service.
bits 64
default rel

; Keep the larger HsPlanManager ABI distinct from both fixed images and
; the historical conformance harness. No normal build accepts a caller's
; claim of a complete batch without checking an explicit schedule.
%ifdef HM_PLANNED
%error "the controller selects its own schedule format"
%endif
%ifndef HS_FLAT
%ifndef HS_TEST_PERMITS
%define HM_PLANNED
%endif
%endif
%ifdef HM_PLANNED
%include "plan.inc"
%else
%include "managed.inc"
%endif
%ifnidn __?OUTPUT_FORMAT?__,bin
section .text
%ifndef HS_FLAT
%ifdef HS_TEST_PERMITS
extern hs_commit
%endif
%ifndef HS_PLAN_SUPERVISOR
extern hs_stage, hs_rollback, hs_rollback_all, hs_quiesce
extern hs_release, hs_enqueue, hs_sync
%endif
%endif
%ifdef HM_PLANNED
global hsm_plan_init, hsm_plan_step, hsm_faster
%else
global hsm_init, hsm_step, hsm_faster
%endif
%endif

; The two linked images have fixed workloads.
%ifdef HS_FLAT
%ifdef HS_MANAGED_BOOT
%define HM_REQUIRED 2
%define HM_BOOT_WORDS 5003
%else
%define HM_REQUIRED 1
%endif
%endif

; hsm_faster(candidate, incumbent) -> 1 iff a positive measured duration
; improves by at least 2%. Compare the full 128-bit products.
hsm_faster:
    xor eax,eax
    test rdi,rdi
    jz .return
    mov eax,100
    mul rdi
    mov r8,rax
    mov r9,rdx
    mov eax,98
    mul rsi
    sub rax,r8
    sbb rdx,r9
    setnc al
    movzx eax,al
.return:
    ret

; hsm_init(manager, newly sealed context, fresh session, configuration, policy)
; The supervisor owns initialization and all pointers passed to this interface.
%ifdef HM_PLANNED
hsm_plan_init:
%else
hsm_init:
%endif
    cmp dword [rsi+HSX_STATE],HS_ST_LIVE
    jne .deny
    cmp dword [rsi+HSX_POLICY],HS_POL_REQUIRE_VERIFIED | HS_POL_REQUIRE_CODE_RO
    jne .deny
    mov rax,KB_RULESET_HASH
    cmp [rsi+HSX_RULESET],rax
    jne .deny
    cmp qword [rsi+HSX_EPOCH_SEQ],1
    jne .deny
    cmp qword [rsi+HSX_STAT_STAGES],0
    jne .deny
    test rdx,rdx
    jz .deny
    test rcx,rcx
    jz .deny
    test r8,r8
    jz .deny
    mov [rdi+HsManager.ctx],rsi
    mov [rdi+HsManager.session],rdx
    mov [rdi+HsManager.configuration],rcx
    mov [rdi+HsManager.policy],r8
%ifdef HM_PLANNED
    mov ecx,HsPlanManager_size - HsManager.issued
%else
    mov ecx,HsManager_size - HsManager.issued
%endif
    mov r9,rdi
    add rdi,HsManager.issued
    xor eax,eax
    rep stosb
    mov dword [r9+HsManager.clear],1
    ret
.deny:
    mov rax,HS_E_STATE
    ret

; hsm_step(manager, request, trusted control or NULL) -> HS_* status.
; A supervisor must serialize callers. A concurrent attempt returns BUSY
; before admission. This includes emergencies, which must then be retried.
%ifdef HM_PLANNED
hsm_plan_step:
%else
hsm_step:
%endif
    mov eax,1
    xchg [rdi+HsManager.gate],eax
    test eax,eax
    jz .entered
    mov rax,HS_E_BUSY
    ret
.entered:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx,rdi
    mov r12,rsi
    mov r13,rdx
    mov r14,[rbx+HsManager.ctx]
    mov r15,[r14+HSX_EPOCH_SEQ]
    mov rdi,r14
    mov rax,[r12+HsRequest.session]
    cmp rax,[rbx+HsManager.session]
    jne .deny
    mov rax,[r12+HsRequest.op]
    cmp rax,HM_EMERGENCY
    je .emergency
    cmp rax,HM_RECOVER
    je .recover
    cmp dword [rbx+HsManager.recovering],0
    jne .deny
    cmp byte [rbx+HsManager.open],0
    jne .token
    cmp rax,HM_BEGIN
    je .begin
    cmp rax,HM_RELEASE
    je .handle
    cmp rax,HM_PROMOTE
    je .handle
    mov esi,[r14+HSX_NSLOTS]
    cmp [r12+HsRequest.slot],rsi
    jae .deny
    mov esi,[r12+HsRequest.slot]
    cmp rax,HM_ROLLBACK
    je .rollback
    cmp rax,HM_STAGE
    jne .deny
    test r13,r13
    jz .deny
    mov rdx,[r12+HsRequest.data]
    mov rcx,[r12+HsRequest.count]
    mov r8,[r13+HsControl.receipt]
    ; Reject an impossible reviewed minimum before hs_stage allocates a
    ; cell. The supervisor pins these bytes until validation and copy finish.
    test rdx,rdx
    jz .deny
    cmp rcx,KB_CODE_OFF
    jb .deny
    mov r9,rdx
    add r9,rcx
    jc .deny
    mov eax,[rdx+KB_LDS_BYTES]
    cmp eax,[rdx+KB_LDS_DYN_MAX]
    cmovb eax,[rdx+KB_LDS_DYN_MAX]
    cmp [r13+HsControl.minimum],rax
    ja .deny
    call hs_stage
    test rax,rax
    js .out
    sub rax,[r14+HSX_STAGE_GPU]
    xor edx,edx
    div qword [r14+HSX_CELL_BYTES]
    mov [r12+HsRequest.cell],rax
    mov ecx,[r13+HsControl.minimum]
    mov [rbx+HsManager.minimum+rax*4],ecx
    mov rdx,[r14+HSX_STAT_STAGES]
    mov [r12+HsRequest.serial],rdx
    jmp .ok

.handle:
    mov ecx,[r14+HSX_NCELLS]
    mov rdx,[r12+HsRequest.cell]
    cmp rdx,rcx
    jae .deny
    shl rdx,HSC_SHIFT
    lea r10,[r14+HSX_CELLS+rdx]
    cmp dword [r10+HSC_STATE],HSC_FREE
    je .deny
    mov rcx,[r12+HsRequest.serial]
    cmp rcx,[r10+HSC_SERIAL]
    jne .deny
    mov rsi,[r10+HSC_ENTRY+HSE_BUNDLE_VA]
    cmp rax,HM_RELEASE
    jne .promote
    call hs_release
    jmp .out
.promote:
%ifndef HS_TEST_PERMITS
    ; No trusted promotion source in this build. Do not read a report.
    jmp .deny
%else
%ifdef HS_FLAT
%error "synthetic permits are forbidden in flat managed images"
%endif
    cmp dword [r10+HSC_STATE],HSC_ACTIVE
    je .deny
    test r13,r13
    jz .deny
    cmp qword [r13+HsControl.qualified],1
    jne .deny
    cmp qword [r13+HsControl.revoked],0
    jne .deny
    cmp qword [r13+HsControl.reports],4
    jne .deny
    mov rax,[r13+HsControl.reviewer]
    cmp rax,[r13+HsControl.author]
    je .deny
    ; Build the expected subject exclusively from protected live state.
    sub rsp,80
    mov rax,[rbx+HsManager.session]
    mov [rsp],rax
    mov rax,[rbx+HsManager.configuration]
    mov [rsp+8],rax
    mov eax,[r10+HSC_SLOT]
    mov [rsp+16],rax
    mov edx,eax
    shl rdx,HSR_SHIFT
    mov edx,[r14+HSX_REG+rdx+HSR_CONTRACT]
    mov [rsp+24],rdx
    mov [rsp+32],rsi
    mov [rsp+40],rcx
    shl rax,HSE_SHIFT
    add rax,[r14+HSX_ACTIVE]
    mov rax,[rax+HST_ENTRIES+HSE_BUNDLE_VA]
    mov [rsp+48],rax
    mov [rsp+56],r15
    mov rax,[rbx+HsManager.policy]
    mov [rsp+64],rax
    lea r8,[r13+HsControl.permit]
    xor r9d,r9d
.report:
    mov rdi,rsp
    mov rsi,r8
    mov ecx,9
    repe cmpsq
    jne .bad_report
    cmp [r8+HsEvidence.gate],r9
    jne .bad_report
    cmp qword [r8+HsEvidence.authenticated],1
    jne .bad_report
    cmp qword [r8+HsEvidence.passed],1
    jne .bad_report
    mov rax,[r13+HsControl.now]
    cmp [r8+HsEvidence.expires],rax
    jbe .bad_report
    add r8,HsEvidence_size
    inc r9d
    cmp r9d,5
    jb .report
    mov rdi,r14
    mov esi,[rsp+16]
    mov rdx,[rsp+32]
    add rsp,80
    call hs_commit
    jmp .changed
.bad_report:
    add rsp,80
    jmp .deny
%endif
.rollback:
    call hs_rollback
.changed:
    cmp rax,HS_E_REBIND
    jne .check_seq
    mov dword [rbx+HsManager.recovering],1
.check_seq:
    cmp r15,[r14+HSX_EPOCH_SEQ]
    je .out
    mov dword [rbx+HsManager.clear],1
    jmp .out

.begin:
    mov rax,[rbx+HsManager.issued]
    inc rax
    jz .deny
%ifdef HM_PLANNED
    ; Reject an empty, missing or wrapping list before issuing the token.
    ; The protected supervisor establishes accessibility and lifetime.
    test r13,r13
    jz .deny
    mov r8,rax
    mov rax,[r13+HsSchedule.count]
    test rax,rax
    jz .deny
    mov edx,HsSubmission_size
    mul rdx
    test rdx,rdx
    jnz .deny
    mov rdx,[r13+HsSchedule.rows]
    test rdx,rdx
    jz .deny
    add rax,rdx
    jc .deny
    mov [rbx+HsPlanManager.next],rdx
    mov [rbx+HsPlanManager.limit],rax
    mov rax,r8
%endif
    mov [rbx+HsManager.issued],rax
    mov [r12+HsRequest.batch],rax
    mov rcx,[r12+HsRequest.owner]
    mov [rbx+HsManager.owner],rcx
    mov [rbx+HsManager.sequence],r15
    mov [r12+HsRequest.sequence],r15
    mov byte [rbx+HsManager.open],1
    mov byte [rbx+HsManager.closed],0
    mov byte [rbx+HsManager.lost],0
    mov byte [rbx+HsManager.submitted],0
    jmp .ok
.token:
    mov rcx,[r12+HsRequest.owner]
    cmp rcx,[rbx+HsManager.owner]
    jne .deny
    mov rcx,[r12+HsRequest.batch]
    cmp rcx,[rbx+HsManager.issued]
    jne .deny
    cmp [r12+HsRequest.sequence],r15
    jne .deny
    cmp [rbx+HsManager.sequence],r15
    jne .deny
    cmp rax,HM_FINISH
    je .finish
    cmp byte [rbx+HsManager.closed],0
    jne .deny
    cmp rax,HM_CLOSE
    je .close
    cmp rax,HM_COPY
    je .enqueue
    cmp rax,HM_ENQUEUE
    jne .deny
.enqueue:
    cmp byte [rbx+HsManager.lost],0
    jne .lost
%ifdef HM_PLANNED
    ; Match all fields before quiescence, argument loads or packet writes.
    mov rdx,[rbx+HsPlanManager.next]
    cmp rdx,[rbx+HsPlanManager.limit]
    jae .lost
    mov rcx,[rdx+HsSubmission.op]
    cmp [r12+HsRequest.op],rcx
    jne .lost
    mov rcx,[rdx+HsSubmission.slot]
    cmp [r12+HsRequest.slot],rcx
    jne .lost
    mov rcx,[rdx+HsSubmission.data]
    cmp [r12+HsRequest.data],rcx
    jne .lost
    mov rcx,[rdx+HsSubmission.count]
    cmp [r12+HsRequest.count],rcx
    jne .lost
    mov rcx,[rdx+HsSubmission.lds]
    cmp [r12+HsRequest.lds],rcx
    jne .lost
%endif
%ifdef HS_FLAT
    cmp byte [rbx+HsManager.submitted],HM_REQUIRED
    jae .lost
    cmp qword [r12+HsRequest.slot],0
    jne .lost
%ifdef HS_MANAGED_BOOT
    cmp rax,HM_ENQUEUE
    jne .lost
    cmp qword [r12+HsRequest.count],HM_BOOT_WORDS
    jne .lost
    cmp qword [r12+HsRequest.lds],0
    jne .lost
    mov rdx,[ht_kernarg_gpu]
    cmp [r12+HsRequest.data],rdx
    jne .lost
%else
    ; Do not let the unchecked generic operation bypass copy admission.
    cmp rax,HM_COPY
    jne .lost
%endif
%endif
    mov esi,[r14+HSX_NSLOTS]
    cmp [r12+HsRequest.slot],rsi
    jae .lost
    mov eax,0xffffffff
    cmp [r12+HsRequest.count],rax
    ja .lost
    cmp [r12+HsRequest.lds],rax
    ja .lost
    mov rax,[r12+HsRequest.slot]
    shl rax,HSE_SHIFT
    add rax,[r14+HSX_ACTIVE]
    cmp qword [rax+HST_ENTRIES+HSE_BUNDLE_VA],0
    je .lost
    cmp qword [r12+HsRequest.op],HM_COPY
    jne .resources
    test r13,r13
    jz .lost
    mov rdx,[r12+HsRequest.slot]
    shl rdx,HSR_SHIFT
    mov edx,[r14+HSX_REG+rdx+HSR_CONTRACT]
    cmp [r13+HsCopy.contract],rdx
    jne .lost
    cmp dword [rax+HST_ENTRIES+HSE_WG_SIZE],256
    jne .lost
    cmp dword [rax+HST_ENTRIES+HSE_GRID_MUL],1
    jne .lost
    cmp dword [rax+HST_ENTRIES+HSE_GRID_SHR],2
    jne .lost
    cmp dword [rax+HST_ENTRIES+HSE_KERNARG_BYTES],24
    jne .lost
    cmp qword [r12+HsRequest.lds],0
    jne .lost
    cmp qword [r13+HsCopy.readable],1
    jne .lost
    cmp qword [r13+HsCopy.writable],1
    jne .lost
    cmp qword [r13+HsCopy.ordered],1
    jne .lost
    mov rsi,[r12+HsRequest.data]
    test rsi,rsi
    jz .lost
    mov edx,[rsi+16]
    cmp [r12+HsRequest.count],rdx
    jne .lost
    test edx,edx
    jz .lost
    test dl,3
    jnz .lost
    cmp edx,1 << 30
    ja .lost
    shl rdx,2
    mov r8,[r13+HsCopy.dstSize]
    mov r9,[r13+HsCopy.srcSize]
    cmp r8,rdx
    jb .lost
    cmp r9,rdx
    jb .lost
    mov r10,[rsi]
    mov r11,[rsi+8]
    mov rdx,r10
    or rdx,r11
    test dl,15
    jnz .lost
    ; Inclusive ends let a span end at the last representable byte.
    dec r8
    dec r9
    add r8,r10
    jc .lost
    add r9,r11
    jc .lost
    cmp r8,r11
    jb .resources
    cmp r9,r10
    jae .lost
.resources:
    mov ecx,[rax+HST_ENTRIES+HSE_CELL]
    cmp ecx,HS_CELL_GOLDEN
    je .clear
    cmp ecx,[r14+HSX_NCELLS]
    jae .lost
    mov edx,[r12+HsRequest.lds]
    test edx,edx
    cmovz edx,[rax+HST_ENTRIES+HSE_LDS_BYTES]
    cmp edx,[rbx+HsManager.minimum+rcx*4]
    jb .lost
.clear:
    cmp dword [rbx+HsManager.clear],0
    je .send
    call hs_quiesce
    test rax,rax
    jnz .lost
.send:
    mov rdi,r14
    mov esi,[r12+HsRequest.slot]
    mov rdx,[r12+HsRequest.data]
    mov ecx,[r12+HsRequest.count]
    mov r8d,HS_BAR_DEFAULT
    mov r9d,[r12+HsRequest.lds]
    call hs_enqueue
    test rax,rax
    jnz .lost
%ifdef HS_FLAT
    inc byte [rbx+HsManager.submitted]       ; bounded by HM_REQUIRED
%else
%ifdef HM_PLANNED
    ; An unsuccessful enqueue never consumes a row. Loss is sticky.
    add qword [rbx+HsPlanManager.next],HsSubmission_size
%endif
    mov byte [rbx+HsManager.submitted],1
%endif
    mov dword [rbx+HsManager.clear],0
    jmp .ok
.lost:
    mov byte [rbx+HsManager.lost],1
    mov rax,HS_E_NOROOM
    jmp .out
.close:
    mov byte [rbx+HsManager.closed],1
    jmp .ok
.finish:
    cmp byte [rbx+HsManager.closed],1
    jne .deny
    call hs_sync
    test rax,rax
    jnz .out
    mov byte [rbx+HsManager.open],0
    mov rax,HS_E_BACKEND
    cmp byte [rbx+HsManager.lost],0
    jne .out
%ifdef HS_FLAT
    cmp byte [rbx+HsManager.submitted],HM_REQUIRED
    jne .out
%else
%ifdef HM_PLANNED
    mov rdx,[rbx+HsPlanManager.next]
    cmp rdx,[rbx+HsPlanManager.limit]
    jne .out
%endif
    cmp byte [rbx+HsManager.submitted],0
    je .out
%endif
    jmp .ok

.emergency:
    mov byte [rbx+HsManager.open],0
    mov dword [rbx+HsManager.recovering],1
    mov dword [rbx+HsManager.clear],1
    call hs_rollback_all
    jmp .out
.recover:
%ifndef HS_TEST_PERMITS
    ; A restoration flag cannot prove that an external checkpoint was
    ; restored. Keep the session stopped, even after a successful drain.
    jmp .deny
%else
    cmp dword [rbx+HsManager.recovering],0
    je .deny
    test r13,r13
    jz .deny
    cmp qword [r13+HsControl.restored],1
    jne .deny
    call hs_quiesce
    test rax,rax
    jnz .out
    mov dword [rbx+HsManager.recovering],0
    mov dword [rbx+HsManager.clear],1
%endif
.ok:
    xor eax,eax
    jmp .out
.deny:
    mov rax,HS_E_STATE
.out:
    mov dword [rbx+HsManager.gate],0
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

%ifnidn __?OUTPUT_FORMAT?__,bin
section .note.GNU-stack noalloc noexec nowrite progbits
%endif
