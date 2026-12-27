; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Synthetic image for the decoded-frame checker. Never executed.
bits 64
default rel
[map symbols fixture.map]
times 4096 db 0
efi_main:
.ebs_ok:
    call runtime_init_cpu_and_paging
    lea rsp, [rt_stack_top]
    and rsp, -16
    call smp_init
    sub rsp, 16
    mov [rsp], rax
    lea rdi, [k_plasm_smp]
    call puts
    mov rax, [rsp + SMP_SLOT]
    add rsp, 16
    call putdec64
    call q4_build_w2bit_from_q8
%ifdef TAP_INTERIOR
    jne q4_verify_b8_body.save
%endif
    call q4_verify_b8_body
    ud2
k_plasm_banner: db 0
k_plasm_smp: db 0
k_q4_fatal: db 0
smp_online_cnt: dd 1
rt_stack_top:
runtime_init_cpu_and_paging: ret
puts:
    push rax
    push rdi
%ifdef SWAP_SCRATCH
    pop rax
    pop rdi
%else
    pop rdi
    pop rax
%endif
amd_field_reg:
%ifdef EXTRA_POP
    push rdi
    pop rdi
%endif
%ifdef WRONG_SOURCE
    push rdx
%else
    push rsi
%endif
%ifdef WRONG_DEST
    pop rsi
%elifndef OMIT_POP
    pop rax
%else
    lea rsp, [rsp+8]
%endif
    ret
putdec64: ret
hex: ret
nl: ret
halt: ud2

smp_init:
    push rbx
    push r12
    push r13
    push r14
    push r15
.done:
    mov eax, [smp_online_cnt]
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

q4_fatal:
    and rsp, -16
    sub rsp, 16
    mov [rsp], rdi
    lea rdi, [k_q4_fatal]
    call puts
    mov rax, [rsp + FATAL_SLOT]
    call hex
    call nl
    jmp halt

q4_build_w2bit_from_q8:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    and rsp, -32
    sub rsp, FRAME_SIZE
    lea rsp, [rbp - 40]
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

df_state_va: dq 0
q4_ka_alloc: ret
q4_dispatch_b: ret
q4_verify_b8_body:
    sub rsp, 8
.b8_pre_attn_done:
    mov eax, r14d
    sub eax, 20
    cmp eax, 16
    ja .b8_no_tap
    test eax, 3
    jne .b8_no_tap
    shr eax, 2
    shl rax, 13
    add rax, [df_state_va]
    add rax, 0x1400000
.save:
%ifdef PAD_AFTER_SAVE
    push rax
    sub rsp, 8
%else
    sub rsp, 8
    push rax
%endif
%assign T 0
%rep 8
    call q4_ka_alloc
    mov rdx, [rsp]
    add rdx, T * 40960
    mov [r9], rdx
    lea rdx, [rbx + 0x2a080000 + T * SOURCE_STRIDE]
    mov [r9+8], rdx
    mov dword [r9+16], 2048
    mov edi, 25
    mov edx, 2
    mov ecx, 256
    mov r8d, (T == 0)
    call q4_dispatch_b
%assign T T+1
%endrep
%ifdef PAD_AFTER_SAVE
    lea rsp, [rsp+8]
    pop rax
%else
    pop rax
    lea rsp, [rsp+8]
%endif
.b8_no_tap:
    lea rsp, [rsp+8]
    ret

amd_hs_flush_writes: ret
amd_hs_drain: ret
amd_hs_invalidate: ret
amd_hs_flush_icache: ret
amd_hs_enqueue: ret
amd_hs_sync: ret
amd_hs_protect:
    sub rsp, 8
    call puts
    add rsp, 8
    ret
amd_hs_backend:
    times 16 db 0
    dq amd_hs_flush_writes - amd_hs_backend, amd_hs_drain - amd_hs_backend
    dq amd_hs_invalidate - amd_hs_backend, amd_hs_flush_icache - amd_hs_backend
    dq 0, amd_hs_enqueue - amd_hs_backend, amd_hs_sync - amd_hs_backend
    dq amd_hs_protect - amd_hs_backend + CALLBACK_DELTA
    times 16 db 0
df_cpu_bm_blob: db 0
