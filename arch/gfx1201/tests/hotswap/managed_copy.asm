; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Golden-only device check. No promotion, synthetic permit or evaluator.
bits 64
default rel

%include "kfd_consts.inc"
%include "kfd_hotswap.inc"
%include "managed.inc"

extern kfd_init, kfd_fini, kfd_alloc, kfd_print_str, kfd_hs_open
extern hs_golden, hs_seal, hsm_init, hsm_step

%define WORDS (9 * 8192)
%define GUARD 1024                  ; one whole workgroup in dwords
%define CAPACITY (WORDS + 2 * GUARD)
%define SENTINEL 0xdeadbeef

section .rodata
image: incbin COPY_BUNDLE
image_end:
receipt: incbin COPY_RECEIPT
%ifdef TEST_VRAM_CODE
    %define CODE_PLACEMENT KHO_VRAM
passed: db "PASS managed gfx1201 VRAM code, 73728 and 1028 words, source and guards intact",10,0
%else
    %define CODE_PLACEMENT KHO_GTT
passed: db "PASS managed gfx1201 golden copy, 73728 and 1028 words, source and guards intact",10,0
%endif
failed: db "FAIL managed gfx1201 golden copy",10,0

section .bss
ctx: resb HSX_BYTES
manager: resb HsManager_size
request: resb HsRequest_size
bounds: resb HsCopy_size
cfg: resb KHO_BYTES

section .text
global _start
_start:
    call kfd_init
    test rax,rax
    js .setup
    mov edi,4096 + 8 * CAPACITY
    mov esi,KFD_ALLOC_GTT_COHERENT
    call kfd_alloc
    test rax,rax
    jz .fail
    mov r12,rax
    lea r13,[rax+4096+4*GUARD]
    lea r14,[r13+4*CAPACITY]
    mov [r12],r14
    mov [r12+8],r13
    mov [request+HsRequest.data],r12
    mov dword [cfg+KHO_PLACEMENT],CODE_PLACEMENT
    mov dword [cfg+KHO_NSLOTS],1
    mov qword [cfg+KHO_GOLD_BYTES],0x4000
    mov qword [cfg+KHO_STAGE_BYTES],0x10000
    mov qword [cfg+KHO_CELL_BYTES],0x4000
    mov dword [cfg+KHO_POLICY],HS_POL_REQUIRE_VERIFIED | HS_POL_REQUIRE_CODE_RO
    mov rax,KB_RULESET_HASH
    mov [cfg+KHO_RULESET],rax
    lea rdi,[ctx]
    lea rsi,[cfg]
    call kfd_hs_open
    test rax,rax
    jnz .fail
    lea rdi,[ctx]
    xor esi,esi
    lea rdx,[image]
    mov ecx,image_end - image
    lea r8,[receipt]
    call hs_golden
    test rax,rax
    js .fail
    lea rdi,[ctx]
    call hs_seal
    test rax,rax
    jnz .fail
    lea rdi,[manager]
    lea rsi,[ctx]
    mov edx,1
    mov ecx,2
    mov r8d,3
    call hsm_init
    test rax,rax
    jnz .fail
    mov qword [request+HsRequest.session],1
    mov qword [request+HsRequest.owner],7
    mov qword [bounds+HsCopy.contract],2
    mov qword [bounds+HsCopy.readable],1
    mov qword [bounds+HsCopy.writable],1
    mov qword [bounds+HsCopy.ordered],1

    mov r15d,WORDS
.case:
    mov [request+HsRequest.count],r15
    mov [r12+16],r15               ; word count and zero tail
    lea rax,[r15*4]
    mov [bounds+HsCopy.dstSize],rax
    mov [bounds+HsCopy.srcSize],rax
    lea rdi,[r14-4*GUARD]
    mov eax,SENTINEL
    mov ecx,CAPACITY
    rep stosd
    xor ecx,ecx
.fill:
    mov eax,ecx
    xor eax,r15d
    mov [r13+rcx*4-4*GUARD],eax
    inc ecx
    cmp ecx,CAPACITY
    jb .fill
    mfence
%macro RUN_STEP 1
    mov qword [request+HsRequest.op],%1
    lea rdi,[manager]
    lea rsi,[request]
    lea rdx,[bounds]
    call hsm_step
    test rax,rax
    jnz .fail
%endmacro
    RUN_STEP HM_BEGIN
    RUN_STEP HM_COPY
    RUN_STEP HM_CLOSE
    RUN_STEP HM_FINISH
    lfence
    xor ecx,ecx
.check:
    mov eax,ecx
    xor eax,r15d
    cmp [r13+rcx*4-4*GUARD],eax
    jne .fail
    lea edx,[rcx-GUARD]
    cmp edx,r15d
    mov edx,SENTINEL
    cmovae eax,edx
    cmp [r14+rcx*4-4*GUARD],eax
    jne .fail
    inc ecx
    cmp ecx,CAPACITY
    jb .check
    cmp r15d,1028
    mov r15d,1028
    jne .case
    call kfd_fini
    lea rdi,[passed]
    call kfd_print_str
    xor edi,edi
    jmp .exit
.fail:
    call kfd_fini
.setup:
    lea rdi,[failed]
    call kfd_print_str
    mov edi,1
.exit:
    mov eax,60
    syscall

section .note.GNU-stack noalloc noexec nowrite progbits
