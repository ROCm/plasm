; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Test-only entry points for the runtime selected by the NASM include path.
; Leave KFD unopened. Emit just the first packet group in a host buffer so
; the auto-kick threshold is never reached.
%include "kfd.asm"

section .text
global probe_packet
probe_packet:
    mov [va_ring],rsi
    mov qword [wptr_val],0
    mov dword [queued_disps],0
    mov qword [last_desc_va],0
    mov dword [last_block_x],0
    xor esi,esi
    xor r9d,r9d
%ifmacro KFD_ENSURE_QUEUE 0
    mov dword [q_state],2        ; bypass the gfx11 lazy device setup
%endif
    mov qword [ring_floor],0
    mov dword [batch_err],0
    sub rsp,8
    call kfd_enqueue
    add rsp,8
    test rax,rax
    jnz .refused
    mov rax,[wptr_val]
    ret
.refused:
    cmp rax,-1
    jne .bad
    cmp dword [batch_err],1
    jne .bad
    cmp qword [wptr_val],0
    jne .bad
    cmp qword [last_desc_va],0
    jne .bad
    cmp dword [last_block_x],0
    jne .bad
    mov rdi,[va_ring]
    mov ecx,64
    xor eax,eax
    repe scasd
    jne .bad
    ret
.bad:
    mov eax,-1
    ret

%ifdef KFD_RING_CHUNK
; probe_take(floor, written, fence, ring) returns the first usable position or -1.
global probe_take
probe_take:
    push rbx
    mov [ring_floor],rdi
    mov [wptr_val],rsi
    mov [va_ring],rcx
    test edx,edx
    mov edx,KFD_RING_RESERVE
    mov eax,0
    cmovnz edx,eax
    call kfd_ring_take
    test rax,rax
    cmovz rax,r10
    pop rbx
    ret
%endif

%ifdef PROBE_GRID
; gfx1250 uses absolute relocations. Link it as a static test executable.
section .bss
probe_desc: resd 16
probe_ring: resd 64

section .text
global _start
_start:
%ifndef PROBE_RSRC2
    %define PROBE_RSRC2 0x84
%endif
    mov dword [probe_desc + 0x34],PROBE_RSRC2
%ifdef PROBE_FIXED
    mov dword [probe_desc],PROBE_FIXED
%endif
%ifdef PROBE_NULL
    xor edi,edi
%elifdef PROBE_ODD
    lea rdi,[probe_desc+1]
%else
    lea rdi,[probe_desc]
%endif
    lea rsi,[probe_ring]
    mov edx,PROBE_GRID
%ifndef PROBE_BLOCK
    %define PROBE_BLOCK 256
%endif
    mov ecx,PROBE_BLOCK
    mov r8d,PROBE_LDS
    call probe_packet
    cmp rax,64
    ja .invalid
    lea rdx,[rax*4]
    lea rsi,[probe_ring]
    mov edi,1
    mov eax,1
    syscall
    xor edi,edi
    mov eax,60
    syscall
.invalid:
    ud2
%endif

%ifdef PROBE_LDS_ORDER
; The last ring word needs padding if there is room, or a sync to
; reclaim space if full. Neither is allowed on an LDS refusal.
section .bss
order_desc: resd 16
order_ring: resd KFD_RING_DWORDS
order_reserved: resb 1
order_synced: resb 1

section .text
global _start
_start:
    lea rax,[order_ring]
    mov [va_ring],rax
    mov qword [wptr_val],KFD_RING_DWORDS - 1
    mov qword [ring_floor],PROBE_FLOOR
    lea rdi,[order_desc]
    mov dword [rdi],PROBE_FIXED
%ifdef PROBE_WARM
    mov [last_desc_va],rdi
    mov dword [last_fixed_lds],PROBE_FIXED
%endif
    xor esi,esi
    mov edx,256
    mov ecx,256
    mov r8d,PROBE_LDS
    xor r9d,r9d
    call kfd_enqueue
    mov edi,1
    cmp qword [ring_floor],PROBE_FLOOR
    jne .exit
%if PROBE_FIXED || PROBE_LDS
    ; Cold and warm refusals must not even try to reserve a slot.
    cmp byte [order_reserved],0
    jne .exit
    cmp byte [order_synced],0
    jne .exit
%else
    ; Positive controls must enter reservation. Only the full ring
    ; attempts sync. The near-wrap case writes padding then a group.
    cmp byte [order_reserved],1
    jne .exit
%if PROBE_FLOOR
    cmp byte [order_synced],0
    jne .exit
    test rax,rax
    jnz .exit
    cmp qword [wptr_val],KFD_RING_DWORDS
    jbe .exit
    cmp dword [order_ring + 4 * (KFD_RING_DWORDS - 1)],PM4_NOP_1DW
    jne .exit
    jmp .passed
%else
    cmp byte [order_synced],1
    jne .exit
%endif
%endif
    cmp rax,-1
    jne .exit
    cmp dword [batch_err],1
    jne .exit
    cmp qword [wptr_val],KFD_RING_DWORDS - 1
    jne .exit
    lea rdi,[order_ring]
    mov ecx,KFD_RING_DWORDS
    xor eax,eax
    repe scasd
    mov edi,1
    jne .exit
.passed:
    xor edi,edi
.exit:
    mov eax,60
    syscall
%endif

%ifdef PROBE_RECLAIM
; Fill the 1024-dword ring to the first refusal. Simulate the consumer
; completing exactly the fence. Only then may enqueue reuse the ring.
section .bss
desc: resd 16
ring: resd 1024
ptrs: resq 16
bell: resq 1
sig: resq 1
section .text
global _start
_start:
%ifmacro KFD_ENSURE_QUEUE 0
    mov dword [q_state],2
%endif
    lea rax,[ring]
    mov [va_ring],rax
    lea rax,[ptrs]
    mov [va_ptrs],rax
    lea rax,[sig]
    mov [va_sig],rax
    lea rax,[bell]
    mov [doorbell_ptr],rax
    mov qword [wptr_val],832
%ifndef PROBE_TIMEOUT
    mov qword [sig],1
%endif
    mov dword [desc+0x34],0x84
    lea rdi,[desc]
    mov esi,0x1234
    mov edx,512
    mov ecx,256
    mov r8d,PROBE_RECLAIM_LDS
    mov r9d,2
    call kfd_enqueue
    ; With 832 unread words this enqueue must first issue a reclaim
    ; fence, including on the path that eventually times out.
    cmp qword [fence_seq],1
    jne .no_reclaim
%ifdef PROBE_TIMEOUT
    cmp rax,-1
    jne .bad
    cmp dword [ring_stalled],1
    jne .bad
    cmp qword [ring_floor],0
    jne .bad
    call kfd_sync
    cmp rax,-1
    jne .bad
    cmp qword [fence_seq],1
    jne .bad
    cmp qword [wptr_val],842
    jne .bad
    mov qword [sig],1
    call kfd_sync
    cmp rax,-1                      ; report the loss even after completion
    jne .bad
    cmp dword [ring_stalled],0
    jne .bad
    cmp dword [batch_err],0
    jne .bad
    cmp qword [fence_seq],1
    jne .bad
    cmp qword [ring_floor],842
    jne .bad
    lea rdi,[desc]
    xor esi,esi
    mov edx,512
    mov ecx,256
    xor r8d,r8d
    xor r9d,r9d
    call kfd_enqueue
    test rax,rax
    jnz .bad
    cmp qword [wptr_val],842
    jbe .bad
    xor edi,edi
    mov eax,60
    syscall
%endif
    test rax,rax
    jnz .bad
    cmp qword [ring_floor],842
    jne .bad
    cmp qword [bell],842
    jne .bad
    cmp qword [ptrs],842
    jne .bad
    cmp dword [ring+832*4+8],PM4_RELEASE_MEM_HDR
    jne .bad
    cmp dword [ring+832*4+28],1
    jne .bad
    lea rdi,[ring]
    mov ecx,832
    xor eax,eax
    repe scasd
    jne .bad
    mov rdx,[wptr_val]
    sub rdx,842
    cmp rdx,64
    ja .bad
    shl rdx,2
    lea rsi,[ring+842*4]
    mov edi,1
    mov eax,1
    syscall
    xor edi,edi
    mov eax,60
    syscall
.no_reclaim:
    mov edi,2
    jmp .exit
.bad:
    mov edi,1
.exit:
    mov eax,60
    syscall
%endif

%ifdef PROBE_START
section .bss
input: resq 3
storage: resd KFD_RING_DWORDS
section .text
global _start
_start:
    xor eax,eax
    xor edi,edi
    lea rsi,[input]
    mov edx,24
    syscall
    cmp eax,24
    jne .bad
    mov rdi,[input]
    mov rsi,[input+8]
    mov edx,[input+16]
    lea rcx,[storage]
    call probe_take
    mov [input],rax
    cmp rax,-1
    jne .write
    lea rdi,[storage]
    mov ecx,KFD_RING_DWORDS
    xor eax,eax
    repe scasd
    jne .bad
.write:
    mov eax,1
    mov edi,1
    lea rsi,[input]
    mov edx,8
    syscall
    xor edi,edi
    mov eax,60
    syscall
.bad:
    ud2
%endif

%ifdef PROBE_REFUSAL
section .bss
packet: resd 64
storage: resd KFD_RING_DWORDS
section .text
global _start
_start:
%ifmacro KFD_ENSURE_QUEUE 0
    mov dword [q_state],2
%endif
    lea rax,[storage]
    mov [va_ring],rax
%ifdef PROBE_ENGINE
    lea rax,[packet+64]
    mov [va_sig],rax
    mov qword [rax],1
    ; Publish the fence and doorbell into separate words of a shared file.
    ; The parent can inspect both even after exit_group.
    xor edi,edi
    mov esi,4096
    mov edx,3
    mov r10d,1
    xor r8d,r8d
    xor r9d,r9d
    mov eax,9
    syscall
    test rax,rax
    js .bad
    mov [va_ptrs],rax
    add rax,128
    mov [doorbell_ptr],rax
    lea rdi,[packet]
    xor esi,esi
    mov edx,PROBE_ENGINE
    mov ecx,256
    xor r8d,r8d
    xor r9d,r9d
    call kfd_enqueue_checked
    xor edi,edi
    mov eax,60
    syscall
%endif
    lea rdi,[packet]
    xor esi,esi
    mov edx,257
    mov ecx,256
    xor r8d,r8d
    xor r9d,r9d
%ifdef PROBE_PGM
    mov dword [packet+KFD_PGM_LDS],65537
    mov edx,256
    call kfd_enqueue_pgm
%else
    call kfd_enqueue
%endif
    cmp rax,-1
    jne .bad
    cmp dword [batch_err],1
    jne .bad
    ; There is room, but a lost dispatch poisons subsequent submissions.
    lea rdi,[packet]
    xor esi,esi
    mov edx,256
    mov ecx,256
    xor r8d,r8d
    xor r9d,r9d
    call kfd_enqueue
    cmp rax,-1
    jne .bad
    cmp qword [wptr_val],0
    jne .bad
%ifmacro KFD_ENSURE_QUEUE 0
%macro CHECK_RAW 3
    lea rdi,[packet]
    mov esi,%1
    call kfd_emit_raw
    cmp rax,%2
    jne .bad
    cmp qword [wptr_val],%3
    jne .bad
%endmacro
    CHECK_RAW 1,-1,0
    mov dword [batch_err],0
    CHECK_RAW 0,-1,0
    mov dword [batch_err],0
    CHECK_RAW 61,-1,0
    mov dword [batch_err],0
    mov dword [packet],0x1234
    mov dword [packet+59*4],0x5678
    CHECK_RAW 1,0,1
    cmp dword [storage],0x1234
    jne .bad
    mov qword [ring_floor],1023
    mov qword [wptr_val],1023
    CHECK_RAW 60,0,1084
    cmp dword [storage+1023*4],0xffff1000
    jne .bad
    cmp dword [storage+59*4],0x5678
    jne .bad
%endif
%ifdef PROBE_PGM
    mov dword [batch_err],0
    lea rdi,[packet]
    lea rax,[packet+64]
    mov [kprof_ts],rax
    xor esi,esi
    mov edx,18432
    mov ecx,256
    xor r8d,r8d
    xor r9d,r9d
    call kfd_enqueue
    test rax,rax
    jnz .bad
    cmp dword [kprof_rec+8],18432
    jne .bad
    cmp dword [kprof_rec+12],256
    jne .bad
    mov qword [kprof_ts],0
%endif
    ; A fence must not consume unread words. gfx1201 reuses an
    ; outstanding fence, the other runtimes refuse the reservation.
    mov dword [batch_err],0
    mov qword [ring_floor],0
    mov qword [wptr_val],960
    lea rax,[packet]
    mov [va_ptrs],rax
    mov [doorbell_ptr],rax
    mov [va_sig],rax
    mov qword [packet],1
%ifdef PROBE_PGM
    mov qword [fence_seq],1
    mov qword [fence_wptr],960
    lea rax,[packet+8]
    mov [va_ptrs],rax
    mov [doorbell_ptr],rax
    call kfd_sync
    test rax,rax
    jne .bad
    cmp qword [ring_floor],960
    jne .bad
    cmp qword [fence_seq],1
%else
    lea rbx,[storage+960*4]
    call kfd_sync
    cmp rax,-1
    jne .bad
    cmp qword [fence_seq],0
%endif
    jne .bad
    cmp qword [wptr_val],960
    jne .bad
    xor edi,edi
    mov eax,60
    syscall
.bad:
    ud2
%endif

%ifdef PROBE_HIT
section .bss
alignb 4096
image: resb 4096
output: resd KFD_RING_DWORDS
%ifdef PROBE_INIT
ptrs:   resb 4096
signal: resb 4096
%endif

section .text
global _start
_start:
    mov dword [last_fixed_lds],-1
    mov dword [image],PROBE_STATIC
    lea rdi,[image]
    lea rsi,[output]
    mov edx,1024
    mov ecx,1024
    xor r8d,r8d
    call probe_packet
    test eax,eax
    jle .bad
    mov r13,rax                 ; first packet contains the program on a zero-only target
    ; Test the bound with a readable descriptor first. An unchecked
    ; dispatch could otherwise fault on the protected page below.
    mov r8d,PROBE_HIT+1
    call .dispatch
    cmp rax,-1
    jne .accepted_lds
    cmp dword [batch_err],1
    jne .bad
    mov dword [batch_err],0
    xor edx,edx
    call .protect
    xor r8d,r8d
    call .dispatch
    test rax,rax
    jnz .bad
    cmp dword [last_fixed_lds],PROBE_STATIC
    jne .bad
    mov r12,[wptr_val]
    mov r14d,[queued_disps]
    ; Even on an exact program hit the requested LDS must be bounded.
    mov r8d,PROBE_HIT+1
    call .dispatch
    cmp rax,-1
    jne .bad
    cmp dword [batch_err],1
    jne .bad
    cmp [wptr_val],r12
    jne .bad
    cmp [queued_disps],r14d
    jne .bad
    cmp dword [last_lds_bytes],0
    jne .bad
    cmp dword [last_fixed_lds],PROBE_STATIC
    jne .bad
    lea rdi,[output]
    lea rdi,[rdi+r12*4]
    mov ecx,64
    xor eax,eax
    repe scasd
    jne .bad
    mov dword [batch_err],0
    mov edx,3
    call .protect
%if PROBE_HIT = 0
    xor r12d,r12d
    mov rdx,r13
%else
    mov r8d,1                  ; new dynamic LDS still uses the larger static amount
    call .dispatch
    test rax,rax
    jnz .bad
    mov rdx,[wptr_val]
    sub rdx,r12
%endif
    cmp rdx,64
    ja .bad
    shl edx,2
    lea rsi,[output]
    lea rsi,[rsi+r12*4]
    mov edi,1
    mov eax,1
    syscall
    ; A reset must also invalidate the cached static size.
    cmp qword [last_desc_va],0
    je .bad
%ifdef PROBE_INIT
    ; Enter the real queue initialization block with a populated cache,
    ; a failed batch, and three dirty host pages. No KFD syscall runs.
    lea rax,[ptrs]
    mov [va_ptrs],rax
    lea rax,[signal]
    mov [va_sig],rax
    lea rdi,[output]
    mov ecx,3*4096/8
    mov rax,-1
    rep stosq
    mov qword [ring_floor],1
    mov qword [fence_seq],2
    mov dword [batch_err],1
    mov dword [ring_stalled],1
%ifdef PROBE_PGM
    mov qword [fence_wptr],-1
    mov dword [flush_next],-1
%endif
    call ..@probe_queue_init
    lea rdi,[output]
    mov ecx,3*4096/8
    xor eax,eax
    repe scasq
    jne .bad
    or rax,[ring_floor]
    or rax,[fence_seq]
%ifdef PROBE_PGM
    or rax,[fence_wptr]
    mov edx,[flush_next]
    or rax,rdx
%endif
    or rax,[wptr_val]
    jnz .bad
    mov eax,[batch_err]
    or eax,[ring_stalled]
    or eax,[queued_disps]
    jnz .bad
%else
    call kfd_pgm_cache_reset
%endif
    cmp qword [last_desc_va],0
    jne .bad
    cmp dword [last_lds_bytes],-1
    jne .bad
    cmp dword [last_block_x],0
    jne .bad
    mov dword [image],PROBE_HIT+1
    xor r8d,r8d
    call .dispatch
    cmp rax,-1
    jne .bad
    xor edi,edi
    mov eax,60
    syscall
.protect:
    lea rdi,[image]
    mov esi,4096
    mov eax,10
    syscall
    test rax,rax
    jnz .bad
    ret
.dispatch:
    lea rdi,[image]
    xor esi,esi
    mov edx,1024
    mov ecx,1024
    xor r9d,r9d
    jmp kfd_enqueue
.accepted_lds:
    mov edi,2
    mov eax,60
    syscall
.bad:
    ud2
%endif
