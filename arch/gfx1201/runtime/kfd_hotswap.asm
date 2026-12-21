; ============================================================================
; arch/gfx1201/runtime/kfd_hotswap.asm - Linux /dev/kfd backend of the hot-swap core
;
; Pure x86-64 NASM, zero libc. Plugs the gfx1201 direct-PM4 runtime (kfd.asm) into
; hotswap/hotswap_core.asm:
;
;   flush writes   sfence + HDP flush (kfd_hdp_flush; a no-op for system memory)
;   drain          kfd_sync: RELEASE_MEM fence behind everything queued
;   invalidate     kfd_pgm_cache_reset: forget the cached COMPUTE_PGM_* state
;   flush icache   kfd_cache_flush: fenced system-scope ACQUIRE_MEM (GLI, GL2, GLV, GLK)
;   enqueue        kfd_enqueue with the bundle address as the kernel descriptor;
;                  kfd_enqueue programs PGM_LO/HI and RSRC1/2/3 from the bundle
;
; A bundle address is a kernel descriptor address, and CPU address == GPU address
; under KFD, so a bundle is dispatched exactly like a legacy kernel blob.
;
; Exports:
;   kfd_hs_backend                      backend descriptor (HSB_*)
;   kfd_hs_open(rdi=ctx, rsi=params) -> rax (0 ok, HS_E_BACKEND: no memory of that kind
;                                            (VRAM also needs the HDP flush page), or the
;                                            status of hs_init)
;       Allocates the golden region and the staging arena and calls hs_init.
;       params (KHO_*, kfd_hotswap.inc): placement, slots, region sizes, policy; on return
;       KHO_CODE_RO tells whether the GPU can write to the code regions.
; ============================================================================

bits 64
default rel

%include "kfd_consts.inc"
%include "hotswap.inc"
%include "kfd_hotswap.inc"

extern kfd_alloc
extern kfd_enqueue
extern kfd_sync
extern kfd_hdp_flush
extern kfd_hdp_ptr
extern kfd_pgm_cache_reset
extern kfd_cache_flush
extern hs_init

section .text
global kfd_hs_backend
global kfd_hs_open

align 16, db 0
kfd_hs_backend:
    dd HSB_ID_GFX1201_KFD_PM4
    dd HSB_CAP_RSRC3 | HSB_CAP_HDP
    dd KB_TGT_GFX1201
    dd 0
    HSB_OP kfd_hs_backend, kfd_hs_flush_writes
    HSB_OP kfd_hs_backend, kfd_hs_drain
    HSB_OP kfd_hs_backend, kfd_hs_invalidate
    HSB_OP kfd_hs_backend, kfd_hs_flush_icache
    dq 0                                    ; rebind: this runtime bakes no command streams
    HSB_OP kfd_hs_backend, kfd_hs_enqueue
    HSB_OP kfd_hs_backend, kfd_hs_drain     ; sync
    dq 0                                    ; protect: access rights are fixed when the region is allocated

kfd_hs_flush_writes:
    sfence
    jmp kfd_hdp_flush

kfd_hs_drain:
    jmp kfd_sync

kfd_hs_invalidate:
    jmp kfd_pgm_cache_reset

kfd_hs_flush_icache:
    jmp kfd_cache_flush

; (rdi=backend ctx, rsi=launch record, rdx=kernarg, ecx=grid_x, r8d=lds_bytes, r9d=barrier)
kfd_hs_enqueue:
    mov rdi,[rsi+HSE_BUNDLE_VA]             ; kernel descriptor == bundle
    mov eax,[rsi+HSE_WG_SIZE]
    mov rsi,rdx                             ; kernarg
    mov edx,ecx                             ; grid_x
    mov ecx,eax                             ; block_x
    call kfd_enqueue                        ; r8d = lds_bytes, r9d = barrier
    xor eax,eax
    ret

; ----------------------------------------------------------------------------
; kfd_hs_open(rdi=ctx, rsi=params) -> rax
; ----------------------------------------------------------------------------
kfd_hs_open:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp,HSI_BYTES + 8
    mov rbx,rdi
    mov r12,rsi

    mov r13d,KFD_ALLOC_GTT_CODE_RO
    cmp dword [r12+KHO_PLACEMENT],KHO_GTT
    je .flags
    ; code written through the BAR is only safe to run after an HDP flush
    cmp qword [kfd_hdp_ptr],0
    je .no_memory
    mov r13d,KFD_ALLOC_VRAM_CODE_RO
.flags:
    mov dword [r12+KHO_CODE_RO],1
    cmp dword [r12+KHO_CODE_RW],0
    je .golden
    mov dword [r12+KHO_CODE_RO],0
    or r13d,KFD_MEM_WRITABLE
.golden:

    ; golden region: first without GPU write permission, then (older kernels) with
    mov rdi,[r12+KHO_GOLD_BYTES]
    mov esi,r13d
    call kfd_alloc
    test rax,rax
    jnz .golden_ok
    test r13d,KFD_MEM_WRITABLE
    jnz .no_memory
    mov dword [r12+KHO_CODE_RO],0
    or r13d,KFD_MEM_WRITABLE
    mov rdi,[r12+KHO_GOLD_BYTES]
    mov esi,r13d
    call kfd_alloc
    test rax,rax
    jz .no_memory
.golden_ok:
    mov r14,rax

    ; staging arena: same rights as the golden region
    mov rdi,[r12+KHO_STAGE_BYTES]
    mov esi,r13d
    call kfd_alloc
    test rax,rax
    jnz .stage_ok
    test r13d,KFD_MEM_WRITABLE
    jnz .no_memory
    mov dword [r12+KHO_CODE_RO],0
    or r13d,KFD_MEM_WRITABLE
    mov rdi,[r12+KHO_STAGE_BYTES]
    mov esi,r13d
    call kfd_alloc
    test rax,rax
    jz .no_memory
.stage_ok:
    mov r15,rax
    mov [r12+KHO_GOLD_VA],r14
    mov [r12+KHO_STAGE_VA],r15

    lea rax,[kfd_hs_backend]
    mov [rsp+HSI_BACKEND],rax
    mov qword [rsp+HSI_BCTX],0
    mov [rsp+HSI_GOLD_CPU],r14              ; KFD maps a public buffer at the same CPU and GPU address
    mov [rsp+HSI_GOLD_GPU],r14
    mov rax,[r12+KHO_GOLD_BYTES]
    mov [rsp+HSI_GOLD_BYTES],rax
    mov [rsp+HSI_STAGE_CPU],r15
    mov [rsp+HSI_STAGE_GPU],r15
    mov rax,[r12+KHO_STAGE_BYTES]
    mov [rsp+HSI_STAGE_BYTES],rax
    mov rax,[r12+KHO_CELL_BYTES]
    mov [rsp+HSI_CELL_BYTES],rax
    mov eax,[r12+KHO_NSLOTS]
    mov [rsp+HSI_NSLOTS],eax
    mov eax,[r12+KHO_POLICY]
    mov [rsp+HSI_POLICY],eax
    mov rax,[r12+KHO_VERIFIER_HASH]
    mov [rsp+HSI_VERIFIER_HASH],rax
    mov rdi,rbx
    mov rsi,rsp
    call hs_init
    jmp .out
.no_memory:
    mov rax,HS_E_BACKEND
.out:
    add rsp,HSI_BYTES + 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
