; ============================================================================
; drivers/amd_gfx12/amd_hotswap.inc - bare-metal live kernel hot-swap (gfx1201)
;
; Pure x86-64 NASM, no OS. Plugs the direct MEC queue of amd_m2.inc into the
; hot-swap core (hotswap/hotswap_core.asm, built flat into this image) and runs
; the shared end-to-end sequence of hotswap/tests/hs_e2e.inc right after the M2
; bring-up (image BOOTX64_HOTSWAP.EFI, -DHOTSWAP_TEST).
;
; VRAM layout (offsets from BAR0; GPU address = M2_VA_BASE + offset), all in the
; 4 KiB-page window that amd_m2_setup_compute_gpuvm maps:
;
;   HSBM_GOLD_OFF    golden region   GPU: read + execute   immutable after hs_seal
;   HSBM_STAGE_OFF   staging arena   GPU: read + execute   one cell per staged image
;   HSBM_DATA_OFF    kernarg + out   GPU: read + write     never executable
;
; The CPU writes code through the BAR0 mapping; the GPU never gets write access
; to a page it can execute, and never gets execute access to a page it can write.
; A kernel, golden or candidate, therefore cannot change any kernel, and rolling
; back to the golden table is one pointer store.
;
; Backend operations:
;   flush writes   sfence + HDP flush (amd_hdp_flush)
;   drain / sync   CS_PARTIAL_FLUSH + RELEASE_MEM fence, kick, wait (bounded)
;   invalidate     forget which bundle / workgroup size the queue was programmed with
;   flush icache   ACQUIRE_MEM with GLI_INV | GL2_INV | GL2_WB | GLV_INV | GLK_INV, fenced
;   enqueue        fresh PM4 from the published launch record: PGM_LO/HI, RSRC1/2/3,
;                  USER_DATA, NUM_THREAD_X, DISPATCH_DIRECT. Nothing queued is edited.
;   protect        clear the write (code) or execute (data) bit of the GPU PTEs
; ============================================================================

%ifdef HAVE_QWEN4
%error "amd_hotswap.inc: the hot-swap image is built without a Qwen4 engine (4 KiB page window)"
%endif

%define HS_FLAT
%include "hotswap_core.asm"

%define HSBM_GOLD_OFF       0x02000000              ; 256 KiB
%define HSBM_GOLD_BYTES     0x00040000
%define HSBM_STAGE_OFF      0x02100000              ; 61 cells of 16 KiB
%define HSBM_CELL_BYTES     0x00004000
%define HSBM_CELLS          61
%define HSBM_STAGE_BYTES    (HSBM_CELLS * HSBM_CELL_BYTES)
%define HSBM_DATA_OFF       0x02200000              ; kernarg page + output buffer
%define HSBM_DATA_BYTES     0x00010000
%define HSBM_WINDOW_LO      0x02000000              ; VRAM offsets mapped with 4 KiB PTEs (PTB pool)
%define HSBM_WINDOW_HI      0x62000000
%define HSBM_LOOPS          200                     ; swap-loop iterations
%define HSBM_SPIN           20000                   ; fence polls before falling back to 1 ms sleeps
%define HSBM_TIMEOUT_MS     3000
%define HSBM_VRAM           1                       ; the one code placement on bare metal

%define HSBM_TLB_REQ        0x00F80001              ; GCVM_INVALIDATE_ENG0_REQ: VMID 0, legacy flush, L2 PTEs,
                                                    ; L2 PDE0..PDE2 and L1 PTEs
%define HSBM_GCR_SYSTEM     0x0001C1C1              ; SEQ_FORWARD|GL2_WB|GL2_INV|GLV_INV|GLK_INV|GLK_WB|GLI_INV
%define HSBM_GCR_AGENT      0x000101C0              ; SEQ_FORWARD|GLV_INV|GLK_INV|GLK_WB

%macro HSBM_BSS 0
alignb 64
    HT_BSS
hsbm_last_bundle:   resq 1                          ; bundle the queue was last programmed with (0 = none)
hsbm_tsc_per_ms:    resq 1
hsbm_queued:        resd 1                          ; packets queued since the last fence
hsbm_last_block:    resd 1
hsbm_last_lds:      resd 1
hsbm_ready:         resd 1
hsbm_result:        resd 1
                    resd 1
%endmacro

%macro HSBM_DW 1
    mov dword [rbx + rbp*4], %1
    inc ebp
%endmacro

align 16, db 0
amd_hs_backend:
    dd HSB_ID_GFX1201_UEFI_PM4
    dd HSB_CAP_RSRC3 | HSB_CAP_HDP | HSB_CAP_CODE_RO
    dd KB_TGT_GFX1201
    dd 0
    HSB_OP amd_hs_backend, amd_hs_flush_writes
    HSB_OP amd_hs_backend, amd_hs_sync
    HSB_OP amd_hs_backend, amd_hs_invalidate
    HSB_OP amd_hs_backend, amd_hs_flush_icache
    dq 0                                            ; rebind: this test bakes no indirect buffers
    HSB_OP amd_hs_backend, amd_hs_enqueue
    HSB_OP amd_hs_backend, amd_hs_sync
    HSB_OP amd_hs_backend, amd_hs_protect

amd_hs_flush_writes:
    sfence
    jmp amd_hdp_flush

amd_hs_invalidate:
    mov qword [hsbm_last_bundle],0
    mov dword [hsbm_last_block],0
    mov dword [hsbm_last_lds],-1
    ret

; ----------------------------------------------------------------------------
; amd_hs_sync() -> rax (0 ok, -1 timeout)
; Fences everything queued since the last fence and waits for it. With nothing
; queued the queue is already idle.
; ----------------------------------------------------------------------------
amd_hs_sync:
    cmp dword [hsbm_queued],0
    jne .fence
    xor eax,eax
    ret
.fence:
    push rbx
    push r12
    push r13
    mov r12,[amd_m2_fence_seq]
    inc r12
    mov [amd_m2_fence_seq],r12
    lea rdi,[amd_m2_pkt_buf]
    mov dword [rdi+0*4],0xC0004600
    mov dword [rdi+1*4],0x80000407                  ; CS_PARTIAL_FLUSH | OFFLOAD_ENABLE
    mov dword [rdi+2*4],0xC0064900                  ; RELEASE_MEM
    mov dword [rdi+3*4],0x06600514                  ; EOP_TS + GL2_WB|GL2_INV
    mov dword [rdi+4*4],0x40000000                  ; 64-bit immediate to memory
    mov rax,[amd_fb_start]
    add rax,M2_VRAM_FENCE_OFF
    mov [rdi+5*4],eax
    shr rax,32
    mov [rdi+6*4],eax
    mov [rdi+7*4],r12d
    mov rax,r12
    shr rax,32
    mov [rdi+8*4],eax
    mov dword [rdi+9*4],0
    mov rsi,rdi
    mov ecx,10
    call amd_m2_submit

    mov rbx,[gpu_bar0]
    add rbx,M2_VRAM_FENCE_OFF
    mov ecx,HSBM_SPIN
.spin:
    cmp [rbx],r12
    jae .done
    pause
    dec ecx
    jnz .spin
    mov r13d,HSBM_TIMEOUT_MS
.sleep:
    cmp [rbx],r12
    jae .done
    mov edi,1
    call amd_delay_ms
    dec r13d
    jnz .sleep
    mov rax,-1
    jmp .out
.done:
    mov dword [hsbm_queued],0
    call amd_hs_invalidate                          ; drained: the next dispatch programs everything again
    xor eax,eax
.out:
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; amd_hs_flush_icache() -> rax: fenced system-scope cache invalidate
; ----------------------------------------------------------------------------
amd_hs_flush_icache:
    push rbx
    push rbp
    lea rbx,[amd_m2_pkt_buf]
    xor ebp,ebp
    cmp dword [hsbm_queued],0
    je .acquire
    HSBM_DW 0xC0004600
    HSBM_DW 0x80000407
.acquire:
    HSBM_DW 0xC0065800
    HSBM_DW 0
    HSBM_DW 0xFFFFFFFF
    HSBM_DW 0x00FFFFFF
    HSBM_DW 0
    HSBM_DW 0
    HSBM_DW 10
    HSBM_DW HSBM_GCR_SYSTEM
    mov rsi,rbx
    mov ecx,ebp
    call amd_m2_ring_append
    inc dword [hsbm_queued]
    pop rbp
    pop rbx
    jmp amd_hs_sync

; ----------------------------------------------------------------------------
; amd_hs_enqueue(rdi=ctx, rsi=launch record, rdx=kernarg, ecx=grid_x,
;                r8d=lds_bytes, r9d=barrier) -> rax = 0
; ----------------------------------------------------------------------------
amd_hs_enqueue:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    mov r12,rsi
    mov r13,rdx
    mov r14d,ecx
    mov r15d,r8d
    lea rbx,[amd_m2_pkt_buf]
    xor ebp,ebp

    cmp dword [hsbm_queued],0
    je .first
    test r9d,r9d
    jz .program
    HSBM_DW 0xC0004600
    HSBM_DW 0x80000407
    mov eax,HSBM_GCR_AGENT
    cmp r9d,HS_BAR_SYSTEM
    jne .acquire
.first:
    mov eax,HSBM_GCR_SYSTEM                         ; first dispatch after a fence: instruction cache included
.acquire:
    HSBM_DW 0xC0065800
    HSBM_DW 0
    HSBM_DW 0xFFFFFFFF
    HSBM_DW 0x00FFFFFF
    HSBM_DW 0
    HSBM_DW 0
    HSBM_DW 10
    HSBM_DW eax

.program:
    mov rax,[r12+HSE_BUNDLE_VA]
    cmp rax,[hsbm_last_bundle]
    jne .new_kernel
    cmp r15d,[hsbm_last_lds]
    je .same_kernel
.new_kernel:
    mov [hsbm_last_bundle],rax
    mov [hsbm_last_lds],r15d
    add rax,KB_CODE_OFF
    shr rax,8
    HSBM_DW 0xC0027602
    HSBM_DW SH_COMPUTE_PGM_LO
    HSBM_DW eax
    shr rax,32
    HSBM_DW eax
    ; RSRC2 of the image has its static LDS folded in; a larger dynamic request replaces it
    mov ecx,[r12+HSE_RSRC2]
    cmp r15d,[r12+HSE_LDS_BYTES]
    jbe .rsrc
    mov eax,r15d
    add eax,511
    shr eax,9
    and eax,0x1FF
    shl eax,15
    and ecx,~(0x1FF << 15)
    or ecx,eax
.rsrc:
    mov eax,[r12+HSE_RSRC1]
    HSBM_DW 0xC0027602
    HSBM_DW SH_COMPUTE_PGM_RSRC1
    HSBM_DW eax
    HSBM_DW ecx
    mov eax,[r12+HSE_RSRC3]
    HSBM_DW 0xC0017602
    HSBM_DW SH_COMPUTE_PGM_RSRC3
    HSBM_DW eax
.same_kernel:
    HSBM_DW 0xC0027602
    HSBM_DW SH_COMPUTE_USER_DATA_0
    HSBM_DW r13d
    mov rax,r13
    shr rax,32
    HSBM_DW eax
    mov ecx,[r12+HSE_WG_SIZE]
    cmp ecx,[hsbm_last_block]
    je .dispatch
    mov [hsbm_last_block],ecx
    HSBM_DW 0xC0017602
    HSBM_DW SH_COMPUTE_NUM_THREAD_X
    HSBM_DW ecx
.dispatch:
    mov eax,r14d
    xor edx,edx
    div dword [r12+HSE_WG_SIZE]                     ; workgroups
    HSBM_DW 0xC0031502
    HSBM_DW eax
    HSBM_DW 1
    HSBM_DW 1
    HSBM_DW 0x00008005                              ; COMPUTE_SHADER_EN | FORCE_START | wave32
    mov rsi,rbx
    mov ecx,ebp
    call amd_m2_ring_append
    inc dword [hsbm_queued]
    xor eax,eax
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ----------------------------------------------------------------------------
; amd_hs_sh_init(): compute state that no kernel owns, programmed once.
; ----------------------------------------------------------------------------
amd_hs_sh_init:
    push rbx
    push rbp
    lea rbx,[amd_m2_pkt_buf]
    xor ebp,ebp
    HSBM_DW 0xC0017602
    HSBM_DW SH_COMPUTE_TMPRING_SIZE
    HSBM_DW 0
    HSBM_DW 0xC0037602
    HSBM_DW SH_COMPUTE_RESTART_X
    HSBM_DW 0
    HSBM_DW 0
    HSBM_DW 0
    HSBM_DW 0xC0017602
    HSBM_DW SH_COMPUTE_RESOURCE_LIMITS
    HSBM_DW 0
    HSBM_DW 0xC0087602
    HSBM_DW SH_COMPUTE_START_X
    HSBM_DW 0                                       ; START_X/Y/Z
    HSBM_DW 0
    HSBM_DW 0
    HSBM_DW 0                                       ; NUM_THREAD_X: set by every dispatch
    HSBM_DW 1                                       ; NUM_THREAD_Y/Z
    HSBM_DW 1
    HSBM_DW 0
    HSBM_DW 0
    mov rsi,rbx
    mov ecx,ebp
    call amd_m2_ring_append
    inc dword [hsbm_queued]
    call amd_hs_invalidate
    pop rbp
    pop rbx
    ret

; ----------------------------------------------------------------------------
; amd_hs_tlb_flush(): invalidate the VMID 0 TLB. Same sequence as the GPUVM setup, with
; the request the Linux driver uses: every cached PTE and PDE level, not only the VMID.
; ----------------------------------------------------------------------------
amd_hs_tlb_flush:
    push rbx
    call amd_hdp_flush
    mov edi,REG_GCVM_INV_ENG0_RNG_LO
    mov esi,0xFFFFFFFF
    call amd_gc0_w
    mov edi,(REG_GCVM_INV_ENG0_RNG_LO + 1)
    mov esi,0x1F
    call amd_gc0_w
    mov edi,REG_GCVM_INV_ENG0_SEM
    mov esi,1
    call amd_gc0_w
    mov edi,REG_GCVM_INV_ENG0_REQ
    mov esi,HSBM_TLB_REQ
    call amd_gc0_w
    mov ebx,100
.ack:
    mov edi,REG_GCVM_INV_ENG0_ACK
    call amd_gc0_r
    test eax,1
    jnz .acked
    dec ebx
    jnz .ack
.acked:
    mov edi,REG_GCVM_INV_ENG0_SEM
    xor esi,esi
    call amd_gc0_w
    call amd_hdp_flush
    pop rbx
    ret

; ----------------------------------------------------------------------------
; amd_hs_protect(rdi=ctx, rsi=GPU address, rdx=bytes, ecx=HS_PROT_*) -> rax (0 ok, -1 bad range)
; HS_PROT_RX clears the GPU write bit, HS_PROT_RW the GPU execute bit, of every
; 4 KiB PTE in the range. The CPU keeps writing through BAR0.
; ----------------------------------------------------------------------------
amd_hs_protect:
    push rbx
    push r12
    push r13
    mov rax,M2_VA_BASE
    sub rsi,rax                                     ; VRAM offset
    mov r12,rsi
    mov r13,rdx
    mov rax,-1
    cmp r12,HSBM_WINDOW_LO
    jb .out
    lea rdx,[r12+r13]
    cmp rdx,HSBM_WINDOW_HI
    ja .out
    mov rdx,r12
    or rdx,r13
    test rdx,4095
    jnz .out
    test r13,r13
    jz .out
    mov rdx,~AMD_PTE_WRITEABLE
    cmp ecx,HS_PROT_RX
    je .mask
    mov rdx,~AMD_PTE_EXECUTABLE
    cmp ecx,HS_PROT_RW
    jne .out
.mask:
    mov rbx,[gpu_bar0]
    add rbx,M2_VRAM_PTB_POOL_OFF                    ; consecutive page tables: one PTE per 4 KiB from HSBM_WINDOW_LO
    mov rax,r12
    sub rax,HSBM_WINDOW_LO
    shr rax,12
    lea rbx,[rbx+rax*8]
    shr r13,12
.pte:
    and [rbx],rdx
    add rbx,8
    dec r13
    jnz .pte
    sfence
    call amd_hs_tlb_flush
    xor eax,eax
.out:
    pop r13
    pop r12
    pop rbx
    ret

; --- console and clock for hs_e2e.inc -------------------------------------------
ht_puts:                                            ; LF -> CR LF for the serial console
    push rax
    push rdi
.char:
    mov al,[rdi]
    test al,al
    jz .done
    cmp al,10
    jne .emit
    mov al,13
    call emit
    mov al,10
.emit:
    call emit
    inc rdi
    jmp .char
.done:
    pop rdi
    pop rax
    ret

ht_puthex:
    mov rax,rdi
    jmp hex

ht_putdec:
    mov rax,rdi
    jmp putdec64

ht_now_ns:
    rdtsc
    shl rdx,32
    or rax,rdx
    mov ecx,1000000
    mul rcx
    div qword [hsbm_tsc_per_ms]
    ret

; hsbm_calibrate(): TSC ticks per millisecond, against the ACPI PM timer
hsbm_calibrate:
    rdtsc
    shl rdx,32
    or rax,rdx
    mov r8,rax
    mov edi,20
    call amd_delay_ms
    rdtsc
    shl rdx,32
    or rax,rdx
    sub rax,r8
    xor edx,edx
    mov ecx,20
    div rcx
    test rax,rax
    jnz .store
    mov eax,1
.store:
    mov [hsbm_tsc_per_ms],rax
    ret

; ----------------------------------------------------------------------------
; ht_open(rdi=ctx, esi=placement) -> rax: code regions + hs_init.
; 0 ok, < 0 failed, 1 = no such placement (bare metal has VRAM only)
; ----------------------------------------------------------------------------
ht_open:
    cmp esi,HSBM_VRAM
    je .vram
    mov eax,1
    ret
.vram:
    push rbx
    sub rsp,HSI_BYTES + 8
    mov rbx,rdi
    cmp dword [hsbm_ready],0
    jne .config
    ; staging arena: execute, never write. Kernarg and output: write, never execute.
    mov rsi,M2_VA_BASE + HSBM_STAGE_OFF
    mov edx,HSBM_STAGE_BYTES
    mov ecx,HS_PROT_RX
    call amd_hs_protect
    test rax,rax
    js .failed
    mov rsi,M2_VA_BASE + HSBM_DATA_OFF
    mov edx,HSBM_DATA_BYTES
    mov ecx,HS_PROT_RW
    call amd_hs_protect
    test rax,rax
    js .failed
    call amd_hs_sh_init
    mov dword [hsbm_ready],1
.config:
    lea rax,[amd_hs_backend]
    mov [rsp+HSI_BACKEND],rax
    mov qword [rsp+HSI_BCTX],0
    mov rax,[gpu_bar0]
    add rax,HSBM_GOLD_OFF
    mov [rsp+HSI_GOLD_CPU],rax
    mov rax,M2_VA_BASE + HSBM_GOLD_OFF
    mov [rsp+HSI_GOLD_GPU],rax
    mov qword [rsp+HSI_GOLD_BYTES],HSBM_GOLD_BYTES
    mov rax,[gpu_bar0]
    add rax,HSBM_STAGE_OFF
    mov [rsp+HSI_STAGE_CPU],rax
    mov rax,M2_VA_BASE + HSBM_STAGE_OFF
    mov [rsp+HSI_STAGE_GPU],rax
    mov qword [rsp+HSI_STAGE_BYTES],HSBM_STAGE_BYTES
    mov qword [rsp+HSI_CELL_BYTES],HSBM_CELL_BYTES
    mov dword [rsp+HSI_NSLOTS],HS_SLOT_CAP
    mov dword [rsp+HSI_POLICY],HS_POL_REQUIRE_VERIFIED
    mov rax,KB_VERIFIER_HASH_V1
    mov [rsp+HSI_VERIFIER_HASH],rax
    mov rdi,rbx
    mov rsi,rsp
    call hs_init
    jmp .out
.failed:
    mov rax,HS_E_BACKEND
.out:
    add rsp,HSI_BYTES + 8
    pop rbx
    ret

%include "hs_e2e.inc"

; ----------------------------------------------------------------------------
; amd_hotswap_run(): called by amd_m2_init once the queue and the GPUVM are up
; ----------------------------------------------------------------------------
amd_hotswap_run:
    push rbx
    lea rdi,[k_hsbm_banner]
    call ht_puts
    call hsbm_calibrate
    mov rax,[gpu_bar0]
    add rax,HSBM_DATA_OFF
    mov [ht_kernarg_cpu],rax
    add rax,4096
    mov [ht_out_cpu],rax
    mov rax,M2_VA_BASE + HSBM_DATA_OFF
    mov [ht_kernarg_gpu],rax
    add rax,4096
    mov [ht_out_gpu],rax
    mov edi,HSBM_VRAM
    mov esi,HSBM_LOOPS
    call ht_run
    mov [hsbm_result],eax
    test eax,eax
    jnz .failed
    lea rdi,[k_hsbm_pass]
    call ht_puts
    jmp .out
.failed:
    mov ebx,eax
    lea rdi,[k_hsbm_fail]
    call ht_puts
    movsxd rdi,ebx
    call ht_putdec
    lea rdi,[k_hsbm_stars]
    call ht_puts
.out:
    pop rbx
    ret

k_hsbm_banner:  db 'HOTSWAP-GFX1201: bare-metal live kernel hot-swap (pure x86-64 NASM host, AMDGPU assembly kernels, direct MEC queue)',10
                db 'HOTSWAP-GFX1201: [vram] code regions: GPU read + execute; kernarg and output: GPU read + write, no execute',10,0
k_hsbm_pass:    db '*** HOTSWAP-GFX1201 BARE-METAL PASS: live hot-swap gen0 -> gen1 -> gen2 -> golden verified ***',10,0
k_hsbm_fail:    db '*** HOTSWAP-GFX1201 BARE-METAL FAIL: failed checks: ',0
k_hsbm_stars:   db ' ***',10,0

align 64, db 0
ht_gen0:
    incbin "k_hs_gen0.kbn"
ht_gen0_end:
align 64, db 0
ht_gen1:
    incbin "k_hs_gen1.kbn"
ht_gen1_end:
align 64, db 0
ht_gen2:
    incbin "k_hs_gen2.kbn"
ht_gen2_end:
align 4, db 0
