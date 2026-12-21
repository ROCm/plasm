; ============================================================================
; hotswap/tests/hs_e2e.inc - end-to-end live hot-swap test body (pure x86-64 NASM)
;
; One test sequence for every runtime: it is %included by the Linux /dev/kfd test
; (arch/gfx1201/tests/hotswap/kfd_hotswap_test.asm) and by the bare-metal UEFI
; image (baremetal/drivers/amd_gfx12/amd_hotswap.inc). On a real R9700 it proves,
; in one live process and one queue:
;
;   1. generation 0 (golden) loads, dispatches and produces the exact output,
;      through the first, the 86th and the last slot of the table
;   2. images that break a rule are refused and change nothing
;   3. a live swap to generation 1 (other computation, other RSRC1/2/3, LDS and
;      workgroup size) produces the exact generation-1 output: no stale
;      instruction cache, no stale resource registers
;   4. a live swap to generation 2 (third computation, footprint and launch shape)
;   5. pointer-only flips between resident images, rollback of one slot, and the
;      instant rollback of all slots, each back to the exact expected output
;   6. a swap loop: every iteration stages a fresh copy in the next cell (cells
;      are reused with other code after one lap), commits, dispatches, verifies
;
; Every dispatch uses a new `base`, a poisoned output buffer and canaries on both
; sides, so stale output, a missed dispatch or an out-of-bounds write cannot pass.
;
; The including file provides (SysV x86-64, preserving rbx, rbp, r12..r15):
;   ht_puts(rdi=zstr), ht_puthex(rdi=value), ht_putdec(rdi=value)   console output
;   ht_now_ns() -> rax                                                monotonic nanoseconds
;   ht_open(rdi=ctx, esi=placement) -> rax                            code regions + hs_init: 0 ok, < 0 failed,
;                                                                     1 = this machine has no such placement
;   ht_gen0/ht_gen0_end, ht_gen1/ht_gen1_end, ht_gen2/ht_gen2_end    the sealed bundles
;   HT_BSS in its zero-initialised data, and ht_kernarg_cpu/gpu and ht_out_cpu/gpu set
;   to GPU-writable memory: 64 bytes of kernarg, HT_OUT_BYTES of output.
;
; Entry: ht_run(edi=placement, esi=swap-loop iterations) -> eax = failed checks,
;        -1 when the placement does not exist on this machine (nothing ran).
; A fence that times out ends the run of the placement at once (one failed check):
; every later step would only wait for the same timeout again.
; ============================================================================

%define HT_N                5003            ; elements per dispatch (not a multiple of any workgroup size)
%define HT_SLOT             0               ; the slot that evolves
%define HT_SLOT_MID         85              ; beyond a 64-entry table: the DFlash2 engine loads 86 kernels
%define HT_SLOT_TOP         (HS_SLOT_CAP - 1)
%define HT_GUARD_DW         16              ; canary dwords before and after the output
%define HT_OUT_BYTES        ((HT_N + 2 * HT_GUARD_DW) * 4)
%define HT_POISON           0xDEADC0DE
%define HT_CANARY           0xC0FFEE00
%define HT_ROLLBACK_EVERY   8               ; the swap loop rolls back to the golden every 8th iteration

%macro HT_BSS 0
ht_ctx:             resb HSX_BYTES
ht_kernarg_cpu:     resq 1
ht_kernarg_gpu:     resq 1
ht_out_cpu:         resq 1
ht_out_gpu:         resq 1
ht_img1:            resq 1
ht_img2:            resq 1
ht_last_stage_ns:   resq 1
ht_last_commit_ns:  resq 1
ht_stat_stage:      resq 4                  ; min, max, sum, count (nanoseconds)
ht_stat_commit:     resq 4
ht_stat_rollback:   resq 4
ht_checks:          resd 1
ht_fails:           resd 1
ht_base:            resd 1
ht_loop_rollbacks:  resd 1
ht_abort_sp:        resq 1                  ; stack pointer of ht_run, for ht_lost
ht_scratch:         resb 4096
%endmacro

%macro HT_SAY 1
    lea rdi,[%1]
    call ht_puts
%endmacro

%macro HT_CHECK 3                           ; label, slot, generation
    lea rdi,[%1]
    mov esi,%2
    mov edx,%3
    xor ecx,ecx
    call ht_check
%endmacro

%macro HT_STATUS 2                          ; label, wanted status; rax = status got
    call ht_alive
    mov rsi,rax
    lea rdi,[%1]
    mov rdx,%2
    call ht_status
%endmacro

; ----------------------------------------------------------------------------
; ht_expect(edi=generation, esi=i) -> eax = out[i] the kernel of that generation
; must write for the current base. Clobbers ecx.
; ----------------------------------------------------------------------------
ht_expect:
    cmp edi,1
    je .gen1
    ja .gen2
    lea eax,[rsi+rsi*2]                     ; gen 0: i * 3 + base
    add eax,[ht_base]
    ret
.gen1:                                      ; gen 1: t(i) + 2 * t(i ^ 63), t(j) = (j ^ 0xA5A5A5) * 7 + base
    mov eax,esi
    xor eax,0x00A5A5A5
    imul eax,eax,7
    add eax,[ht_base]
    mov ecx,esi
    xor ecx,63                              ; mirror thread of the 64-thread workgroup
    xor ecx,0x00A5A5A5
    imul ecx,ecx,7
    add ecx,[ht_base]
    lea eax,[rax+rcx*2]
    ret
.gen2:                                      ; gen 2: e * 0x9E3779B1 + ((e / 4) ^ 127 ^ 0x5A5A5A5A) + base
    mov eax,esi
    imul eax,eax,0x9E3779B1
    mov ecx,esi
    shr ecx,2
    xor ecx,127                             ; mirror thread of the 128-thread workgroup
    xor ecx,0x5A5A5A5A
    add eax,ecx
    add eax,[ht_base]
    ret

; ----------------------------------------------------------------------------
; ht_prepare(): new base, poisoned output between fresh canaries, kernarg.
; ----------------------------------------------------------------------------
ht_prepare:
    add dword [ht_base],0x01000193
    mov rdi,[ht_out_cpu]
    mov eax,HT_CANARY
    mov ecx,HT_GUARD_DW
.lo:
    stosd
    inc eax
    dec ecx
    jnz .lo
    mov eax,HT_POISON
    mov ecx,HT_N
    rep stosd
    mov eax,HT_CANARY + HT_GUARD_DW
    mov ecx,HT_GUARD_DW
.hi:
    stosd
    inc eax
    dec ecx
    jnz .hi
    mov rdi,[ht_kernarg_cpu]
    mov rax,[ht_out_gpu]
    add rax,HT_GUARD_DW * 4
    mov [rdi+0],rax                         ; u64 out
    mov eax,[ht_base]
    mov [rdi+8],eax                         ; u32 base
    mov dword [rdi+12],HT_N                 ; u32 n
    sfence
    ret

; ----------------------------------------------------------------------------
; ht_verify(edi=generation) -> eax = 0 exact, 1 otherwise (prints the first difference)
; ----------------------------------------------------------------------------
ht_verify:
    push rbx
    push r12
    push r13
    push r14
    mov r12d,edi
    mov r13,[ht_out_cpu]
    xor ebx,ebx
.lo:
    mov ecx,HT_CANARY
    add ecx,ebx
    cmp [r13+rbx*4],ecx
    jne .canary
    inc ebx
    cmp ebx,HT_GUARD_DW
    jb .lo
    add r13,HT_GUARD_DW * 4
    xor ebx,ebx
.data:
    mov edi,r12d
    mov esi,ebx
    call ht_expect
    cmp [r13+rbx*4],eax
    jne .differs
    inc ebx
    cmp ebx,HT_N
    jb .data
    xor ebx,ebx
.hi:
    mov ecx,HT_CANARY + HT_GUARD_DW
    add ecx,ebx
    cmp [r13+HT_N*4+rbx*4],ecx
    jne .canary
    inc ebx
    cmp ebx,HT_GUARD_DW
    jb .hi
    xor eax,eax
    jmp .out
.differs:
    mov r14d,eax
    HT_SAY ht_s_diff
    mov edi,ebx
    call ht_putdec
    HT_SAY ht_s_expected
    mov edi,r14d
    call ht_puthex
    HT_SAY ht_s_got
    mov edi,[r13+rbx*4]
    call ht_puthex
    HT_SAY ht_s_nl
    mov eax,1
    jmp .out
.canary:
    HT_SAY ht_s_canary
    mov edi,ebx
    call ht_putdec
    HT_SAY ht_s_nl
    mov eax,1
.out:
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; ht_result(rdi=label, eax=0 pass / else fail, esi=quiet): count one check and print it.
; A quiet check prints only when it fails.
; ----------------------------------------------------------------------------
ht_result:
    push rbx
    push r12
    mov r12,rdi
    mov ebx,eax
    inc dword [ht_checks]
    test ebx,ebx
    jz .pass
    inc dword [ht_fails]
    HT_SAY ht_s_fail
    jmp .label
.pass:
    test esi,esi
    jnz .out
    HT_SAY ht_s_pass
.label:
    mov rdi,r12
    call ht_puts
    HT_SAY ht_s_nl
.out:
    mov eax,ebx
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; ht_check(rdi=label, esi=slot, edx=generation, ecx=quiet) -> eax = 0 pass, 1 fail
; Dispatches `slot` through the published epoch and compares every output word.
; ----------------------------------------------------------------------------
ht_check:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12,rdi
    mov r13d,esi
    mov r14d,edx
    mov r15d,ecx
    lea rbx,[ht_ctx]
    call ht_prepare
    mov rdi,rbx
    mov esi,r13d
    mov rdx,[ht_kernarg_gpu]
    mov ecx,HT_N
    mov r8d,HS_BAR_DEFAULT
    call hs_enqueue
    test rax,rax
    jnz .dispatch_failed
    mov rdi,rbx
    call hs_sync
    test rax,rax
    jnz ht_lost                             ; the fence did not come back
    mov edi,r14d
    call ht_verify
    jmp .report
.dispatch_failed:
    push rax
    HT_SAY ht_s_dispatch
    pop rdi
    call ht_puthex
    HT_SAY ht_s_nl
    mov eax,1
.report:
    mov rdi,r12
    mov esi,r15d
    call ht_result
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; ht_status(rdi=label, rsi=status got, rdx=status wanted) -> eax = 0 pass, 1 fail
; ----------------------------------------------------------------------------
ht_status:
    push rbx
    push r12
    push r13
    mov rbx,rdi
    mov r12,rsi
    mov r13,rdx
    xor eax,eax
    cmp r12,r13
    je .report
    HT_SAY ht_s_status
    mov rdi,r12
    call ht_puthex
    HT_SAY ht_s_wanted
    mov rdi,r13
    call ht_puthex
    HT_SAY ht_s_nl
    mov eax,1
.report:
    mov rdi,rbx
    xor esi,esi
    call ht_result
    pop r13
    pop r12
    pop rbx
    ret

; ht_stat_add(rdi=stat {min,max,sum,count}, rsi=value)
ht_stat_add:
    cmp rsi,[rdi+0]
    jae .not_min
    mov [rdi+0],rsi
.not_min:
    cmp rsi,[rdi+8]
    jbe .not_max
    mov [rdi+8],rsi
.not_max:
    add [rdi+16],rsi
    inc qword [rdi+24]
    ret

; ht_stat_print(rdi=label, rsi=stat): "label min A avg B max C ns (n=N)"
ht_stat_print:
    push rbx
    mov rbx,rsi
    call ht_puts
    cmp qword [rbx+24],0
    je .none
    HT_SAY ht_s_min
    mov rdi,[rbx+0]
    call ht_putdec
    HT_SAY ht_s_avg
    mov rax,[rbx+16]
    xor edx,edx
    div qword [rbx+24]
    mov rdi,rax
    call ht_putdec
    HT_SAY ht_s_max
    mov rdi,[rbx+8]
    call ht_putdec
    HT_SAY ht_s_ns_n
    mov rdi,[rbx+24]
    call ht_putdec
    HT_SAY ht_s_close
    pop rbx
    ret
.none:
    HT_SAY ht_s_none
    pop rbx
    ret

; ----------------------------------------------------------------------------
; ht_alive(rax=status) -> rax: returns, unless the status says that a fence timed out.
; ht_lost(rax=status): the queue does not answer. Every later step would wait for the
; same timeout again, so the run of this placement ends here: unwinds to ht_run, which
; reports it and returns (its frame holds the caller's registers).
; ----------------------------------------------------------------------------
ht_alive:
    cmp rax,HS_E_DRAIN
    je ht_lost
    cmp rax,HS_E_ICACHE
    je ht_lost
    ret
ht_lost:
    mov rsp,[ht_abort_sp]
    jmp ht_run.lost

; ----------------------------------------------------------------------------
; ht_stage_gen(esi=generation 1|2) -> rax = image address / status < 0
; Stages the bundle of that generation into the next free cell; timed.
; ----------------------------------------------------------------------------
ht_stage_gen:
    push rbx
    push r12
    push r13
    mov r12d,esi
    call ht_now_ns
    mov r13,rax
    lea rdx,[ht_gen1]
    mov ecx,ht_gen1_end - ht_gen1
    cmp r12d,1
    je .stage
    lea rdx,[ht_gen2]
    mov ecx,ht_gen2_end - ht_gen2
.stage:
    lea rdi,[ht_ctx]
    mov esi,HT_SLOT
    call hs_stage
    mov rbx,rax
    call ht_now_ns
    sub rax,r13
    mov [ht_last_stage_ns],rax
    test rbx,rbx
    js .out
    lea rdi,[ht_stat_stage]
    mov rsi,rax
    call ht_stat_add
.out:
    mov rax,rbx
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; ht_commit_timed(rsi=image) -> rax = status of hs_commit for HT_SLOT; timed.
; ----------------------------------------------------------------------------
ht_commit_timed:
    push rbx
    push r12
    push r13
    mov r12,rsi
    call ht_now_ns
    mov r13,rax
    lea rdi,[ht_ctx]
    mov esi,HT_SLOT
    mov rdx,r12
    call hs_commit
    mov rbx,rax
    call ht_now_ns
    sub rax,r13
    mov [ht_last_commit_ns],rax
    test rbx,rbx
    jnz .out
    lea rdi,[ht_stat_commit]
    mov rsi,rax
    call ht_stat_add
.out:
    mov rax,rbx
    pop r13
    pop r12
    pop rbx
    ret

; ht_print_swap(): "      stage A ns + commit B ns"
ht_print_swap:
    HT_SAY ht_s_swap_stage
    mov rdi,[ht_last_stage_ns]
    call ht_putdec
    HT_SAY ht_s_swap_commit
    mov rdi,[ht_last_commit_ns]
    call ht_putdec
    HT_SAY ht_s_ns_nl
    ret

; ht_scratch_gen1(): private copy of the generation-1 bundle for the refusal checks
ht_scratch_gen1:
    lea rsi,[ht_gen1]
    lea rdi,[ht_scratch]
    mov ecx,ht_gen1_end - ht_gen1
    rep movsb
    ret

; ht_scratch_stage(eax=1: seal the copy first) -> rax = status of hs_stage for the copy
ht_scratch_stage:
    test eax,eax
    jz .stage
    lea rdi,[ht_scratch]
    mov esi,ht_gen1_end - ht_gen1
    call hs_image_crc
    mov [ht_scratch+KB_CRC],eax
.stage:
    lea rdi,[ht_ctx]
    mov esi,HT_SLOT
    lea rdx,[ht_scratch]
    mov ecx,ht_gen1_end - ht_gen1
    jmp hs_stage

; ----------------------------------------------------------------------------
; ht_refusals(): images that break a rule are refused with the right status.
; ----------------------------------------------------------------------------
ht_refusals:
    ; a flipped code bit under the old seal
    call ht_scratch_gen1
    xor dword [ht_scratch+KB_CODE_OFF+4],0x00010000
    xor eax,eax
    call ht_scratch_stage
    HT_STATUS ht_l_ref_crc, HS_E_CRC
    ; no static-gate receipt
    call ht_scratch_gen1
    and dword [ht_scratch+KB_FLAGS],~KB_F_VERIFIED
    mov eax,1
    call ht_scratch_stage
    HT_STATUS ht_l_ref_unverified, HS_E_UNVERIFIED
    ; another kernarg contract
    call ht_scratch_gen1
    inc dword [ht_scratch+KB_CONTRACT]
    mov eax,1
    call ht_scratch_stage
    HT_STATUS ht_l_ref_contract, HS_E_CONTRACT
    ; a privileged-mode bit in RSRC1 (descriptor and header agree, the seal is valid)
    call ht_scratch_gen1
    or dword [ht_scratch+KD_RSRC1],0x00100000
    or dword [ht_scratch+KB_RSRC1],0x00100000
    mov eax,1
    call ht_scratch_stage
    HT_STATUS ht_l_ref_pinned, HS_E_PINNED
    ; built for another GPU
    call ht_scratch_gen1
    mov word [ht_scratch+KB_TARGET],KB_TGT_GFX1250
    mov eax,1
    call ht_scratch_stage
    HT_STATUS ht_l_ref_target, HS_E_TARGET
    ; header says more VGPRs than RSRC1 allocates
    call ht_scratch_gen1
    mov word [ht_scratch+KB_VGPRS],200
    mov eax,1
    call ht_scratch_stage
    HT_STATUS ht_l_ref_regs, HS_E_REGS
    ; a golden image cannot be staged as a candidate
    lea rdi,[ht_ctx]
    mov esi,HT_SLOT
    lea rdx,[ht_gen0]
    mov ecx,ht_gen0_end - ht_gen0
    call hs_stage
    HT_STATUS ht_l_ref_flags, HS_E_FLAGS
    ; an address that is not an image
    lea rdi,[ht_ctx]
    mov esi,HT_SLOT
    mov edx,0x1000
    call hs_commit
    HT_STATUS ht_l_ref_image, HS_E_BADIMAGE
    ret

; ----------------------------------------------------------------------------
; ht_run(edi=placement, esi=swap-loop iterations) -> eax
; ----------------------------------------------------------------------------
ht_run:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp,8
    mov [ht_abort_sp],rsp
    mov r12d,edi
    mov r13d,esi
    lea rbx,[ht_ctx]
    xor eax,eax
    mov [ht_checks],eax
    mov [ht_fails],eax
    mov [ht_loop_rollbacks],eax
    mov dword [ht_base],0x00001000
    lea rdi,[ht_stat_stage]
    mov ecx,12
    rep stosq
    mov rax,-1
    mov [ht_stat_stage],rax
    mov [ht_stat_commit],rax
    mov [ht_stat_rollback],rax

    mov rdi,rbx
    mov esi,r12d
    call ht_open
    test rax,rax
    js .fatal
    jnz .unavailable

    ; --- generation 0 (golden) in the first, the 86th and the last slot --------
    mov rdi,rbx
    mov esi,HT_SLOT
    lea rdx,[ht_gen0]
    mov ecx,ht_gen0_end - ht_gen0
    call hs_golden
    test rax,rax
    js .fatal
    mov rdi,rbx
    mov esi,HT_SLOT_MID
    lea rdx,[ht_gen0]
    mov ecx,ht_gen0_end - ht_gen0
    call hs_golden
    test rax,rax
    js .fatal
    mov rdi,rbx
    mov esi,HT_SLOT_TOP
    lea rdx,[ht_gen0]
    mov ecx,ht_gen0_end - ht_gen0
    call hs_golden
    test rax,rax
    js .fatal
    mov rdi,rbx
    call hs_seal
    test rax,rax
    jnz .fatal
    HT_CHECK ht_l_g0, HT_SLOT, 0
    HT_CHECK ht_l_g0_mid, HT_SLOT_MID, 0
    HT_CHECK ht_l_g0_top, HT_SLOT_TOP, 0

    ; --- refused images change nothing ---------------------------------------------
    call ht_refusals
    HT_CHECK ht_l_g0_refused, HT_SLOT, 0

    ; --- live swap to generation 1 ---------------------------------------------------
    mov esi,1
    call ht_stage_gen
    test rax,rax
    js .fatal
    mov [ht_img1],rax
    HT_CHECK ht_l_g0_staged, HT_SLOT, 0     ; staged, not published: the golden still runs
    mov rsi,[ht_img1]
    call ht_commit_timed
    HT_STATUS ht_l_commit1, HS_OK
    call ht_print_swap
    HT_CHECK ht_l_g1, HT_SLOT, 1
    HT_CHECK ht_l_g0_other, HT_SLOT_MID, 0  ; the other slots keep their image

    ; --- live swap to generation 2 ---------------------------------------------------
    mov esi,2
    call ht_stage_gen
    test rax,rax
    js .fatal
    mov [ht_img2],rax
    mov rsi,[ht_img2]
    call ht_commit_timed
    HT_STATUS ht_l_commit2, HS_OK
    call ht_print_swap
    HT_CHECK ht_l_g2, HT_SLOT, 2

    ; --- pointer-only flips between resident images -------------------------------------
    mov rsi,[ht_img1]
    call ht_commit_timed
    HT_STATUS ht_l_flip1, HS_OK
    HT_CHECK ht_l_g1_flip, HT_SLOT, 1
    mov rsi,[ht_img2]
    call ht_commit_timed
    HT_STATUS ht_l_flip2, HS_OK
    HT_CHECK ht_l_g2_flip, HT_SLOT, 2

    ; --- rollback of the slot to its golden ------------------------------------------------
    call ht_now_ns
    mov r14,rax
    mov rdi,rbx
    mov esi,HT_SLOT
    call hs_rollback
    mov r15,rax
    call ht_now_ns
    sub rax,r14
    lea rdi,[ht_stat_rollback]
    mov rsi,rax
    call ht_stat_add
    mov rax,r15
    HT_STATUS ht_l_rollback, HS_OK
    HT_CHECK ht_l_g0_rollback, HT_SLOT, 0

    ; --- instant rollback of every slot -------------------------------------------------------
    mov rsi,[ht_img1]
    call ht_commit_timed
    HT_STATUS ht_l_recommit1, HS_OK
    HT_CHECK ht_l_g1_again, HT_SLOT, 1
    call ht_now_ns
    mov r14,rax
    mov rdi,rbx
    call hs_rollback_all
    mov r15,rax
    call ht_now_ns
    sub rax,r14
    lea rdi,[ht_stat_rollback]
    mov rsi,rax
    call ht_stat_add
    mov rax,r15
    HT_STATUS ht_l_rollback_all, HS_OK
    HT_CHECK ht_l_g0_rollback_all, HT_SLOT, 0
    HT_CHECK ht_l_g0_top_again, HT_SLOT_TOP, 0
    mov rdi,rbx
    mov rsi,[ht_img1]
    call hs_release
    HT_STATUS ht_l_release1, HS_OK
    mov rdi,rbx
    mov rsi,[ht_img2]
    call hs_release
    HT_STATUS ht_l_release2, HS_OK

    ; --- swap loop ---------------------------------------------------------------------------------
    ; iteration i: generation 1 if i % 3 == 0, else 2 (so a reused cell gets other code),
    ; staged into the next cell, committed, dispatched, verified; the image it replaced is
    ; released. Every HT_ROLLBACK_EVERY-th iteration ends with a rollback to the golden.
    xor r14d,r14d                           ; i
    xor r15d,r15d                           ; previous image (0 = none)
    mov ebp,[ht_fails]                      ; failures before the loop
.loop:
    cmp r14d,r13d
    jae .loop_done
    mov eax,r14d
    xor edx,edx
    mov ecx,3
    div ecx
    mov esi,2
    test edx,edx
    jnz .loop_gen
    mov esi,1
.loop_gen:
    mov [rsp],esi                           ; generation of this iteration
    call ht_stage_gen
    test rax,rax
    js .loop_broken
    push rax
    mov rsi,rax
    call ht_commit_timed
    pop rcx
    test rax,rax
    jnz .loop_broken
    xchg r15,rcx                            ; r15 = image now published, rcx = the one it replaced
    test rcx,rcx
    jz .loop_check
    mov rdi,rbx
    mov rsi,rcx
    call hs_release
    test rax,rax
    jnz .loop_broken
.loop_check:
    lea rdi,[ht_l_loop_step]
    mov esi,HT_SLOT
    mov edx,[rsp]
    mov ecx,1
    call ht_check
    lea eax,[r14+1]
    xor edx,edx
    mov ecx,HT_ROLLBACK_EVERY
    div ecx
    test edx,edx
    jnz .loop_next
    mov rdi,rbx
    mov esi,HT_SLOT
    call hs_rollback
    test rax,rax
    jnz .loop_broken
    inc dword [ht_loop_rollbacks]
    lea rdi,[ht_l_loop_golden]
    mov esi,HT_SLOT
    xor edx,edx
    mov ecx,1
    call ht_check
    mov rdi,rbx
    mov rsi,r15
    call hs_release
    test rax,rax
    jnz .loop_broken
    xor r15d,r15d
.loop_next:
    inc r14d
    jmp .loop
.loop_broken:
    call ht_alive
    push rax
    HT_SAY ht_s_loop_broken
    mov edi,r14d
    call ht_putdec
    HT_SAY ht_s_loop_status
    pop rdi
    call ht_puthex
    HT_SAY ht_s_nl
    inc dword [ht_fails]
.loop_done:
    mov eax,[ht_fails]
    sub eax,ebp                             ; 0 = every swap of the loop was exact
    lea rdi,[ht_l_loop]
    xor esi,esi
    call ht_result
    HT_SAY ht_s_loop_count
    mov edi,r14d
    call ht_putdec
    HT_SAY ht_s_loop_rollbacks
    mov edi,[ht_loop_rollbacks]
    call ht_putdec
    HT_SAY ht_s_nl

    ; --- back to the golden for good -------------------------------------------------------------------
    mov rdi,rbx
    call hs_rollback_all
    HT_STATUS ht_l_final_rollback, HS_OK
    HT_CHECK ht_l_g0_final, HT_SLOT, 0

    ; --- summary ---------------------------------------------------------------------------------------------
.summary:
    HT_SAY ht_s_sum_checks
    mov edi,[ht_checks]
    call ht_putdec
    HT_SAY ht_s_sum_failed
    mov edi,[ht_fails]
    call ht_putdec
    HT_SAY ht_s_sum_stages
    mov rdi,[rbx+HSX_STAT_STAGES]
    call ht_putdec
    HT_SAY ht_s_sum_commits
    mov rdi,[rbx+HSX_STAT_COMMITS]
    call ht_putdec
    HT_SAY ht_s_sum_rollbacks
    mov rdi,[rbx+HSX_STAT_ROLLBACKS]
    call ht_putdec
    HT_SAY ht_s_sum_rejects
    mov rdi,[rbx+HSX_STAT_REJECTS]
    call ht_putdec
    HT_SAY ht_s_sum_epoch
    mov rdi,[rbx+HSX_EPOCH_SEQ]
    call ht_putdec
    HT_SAY ht_s_nl
    lea rdi,[ht_s_lat_stage]
    lea rsi,[ht_stat_stage]
    call ht_stat_print
    lea rdi,[ht_s_lat_commit]
    lea rsi,[ht_stat_commit]
    call ht_stat_print
    lea rdi,[ht_s_lat_rollback]
    lea rsi,[ht_stat_rollback]
    call ht_stat_print
    mov eax,[ht_fails]
    jmp .out
.lost:
    ; ht_lost: a fence timed out. rax = status; no other register survived the unwind.
    lea rbx,[ht_ctx]
    push rax
    push rax
    HT_SAY ht_s_lost
    pop rdi
    pop rax
    call ht_puthex
    HT_SAY ht_s_lost_tail
    inc dword [ht_fails]
    jmp .summary
.fatal:
    push rax
    HT_SAY ht_s_fatal
    pop rdi
    call ht_puthex
    HT_SAY ht_s_nl
    mov eax,[ht_fails]
    inc eax
    jmp .out
.unavailable:
    mov eax,-1
.out:
    add rsp,8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

ht_s_pass:              db '  PASS  ',0
ht_s_fail:              db '  FAIL  ',0
ht_s_nl:                db 10,0
ht_s_diff:              db '        output differs at element ',0
ht_s_expected:          db ': expected ',0
ht_s_got:               db ' got ',0
ht_s_canary:            db '        canary overwritten at guard word ',0
ht_s_dispatch:          db '        dispatch failed, status ',0
ht_s_status:            db '        status ',0
ht_s_wanted:            db ', wanted ',0
ht_s_min:               db 'min ',0
ht_s_avg:               db ' avg ',0
ht_s_max:               db ' max ',0
ht_s_ns_n:              db ' ns (n=',0
ht_s_close:             db ')',10,0
ht_s_none:              db 'none',10,0
ht_s_swap_stage:        db '        swap latency: stage ',0
ht_s_swap_commit:       db ' ns + commit ',0
ht_s_ns_nl:             db ' ns',10,0
ht_s_loop_broken:       db '        swap loop stopped at iteration ',0
ht_s_loop_status:       db ', status ',0
ht_s_loop_count:        db '        swaps ',0
ht_s_loop_rollbacks:    db ', rollbacks to the golden ',0
ht_s_fatal:             db 10,'  FATAL setup failed, status ',0
ht_s_lost:              db 10,'  ABORT the queue stopped answering (fence timeout), status ',0
ht_s_lost_tail:         db ': the remaining checks of this placement are skipped',10,0
ht_s_sum_checks:        db '  SUMMARY checks=',0
ht_s_sum_failed:        db ' failed=',0
ht_s_sum_stages:        db ' stages=',0
ht_s_sum_commits:       db ' commits=',0
ht_s_sum_rollbacks:     db ' rollbacks=',0
ht_s_sum_rejects:       db ' refused=',0
ht_s_sum_epoch:         db ' epoch=',0
ht_s_lat_stage:         db '  latency stage    (validate + copy + flush + read back):  ',0
ht_s_lat_commit:        db '  latency commit   (flush + drain + invalidate + publish): ',0
ht_s_lat_rollback:      db '  latency rollback (to the golden):                       ',0

ht_l_g0:                db 'generation 0 (golden) in slot 0: exact output',0
ht_l_g0_mid:            db 'generation 0 in slot 85: exact output',0
ht_l_g0_top:            db 'generation 0 in the last slot of the table: exact output',0
ht_l_ref_crc:           db 'refused: code changed under the seal (CRC)',0
ht_l_ref_unverified:    db 'refused: no static-gate receipt',0
ht_l_ref_contract:      db 'refused: another kernarg contract',0
ht_l_ref_pinned:        db 'refused: privileged RSRC1 bit (pinned to the golden)',0
ht_l_ref_target:        db 'refused: built for another GPU target',0
ht_l_ref_regs:          db 'refused: declares more VGPRs than RSRC1 allocates',0
ht_l_ref_flags:         db 'refused: a golden image staged as a candidate',0
ht_l_ref_image:         db 'refused: commit of an address that is not an image',0
ht_l_g0_refused:        db 'generation 0 still exact after the refusals',0
ht_l_g0_staged:         db 'generation 1 staged, not committed: generation 0 still runs',0
ht_l_commit1:           db 'live swap to generation 1 committed',0
ht_l_g1:                db 'generation 1: exact output (new code, RSRC1/2/3, LDS, workgroup size)',0
ht_l_g0_other:          db 'slot 85 still runs generation 0',0
ht_l_commit2:           db 'live swap to generation 2 committed',0
ht_l_g2:                db 'generation 2: exact output (third code, footprint and launch shape)',0
ht_l_flip1:             db 'pointer-only flip back to the resident generation 1',0
ht_l_g1_flip:           db 'generation 1 after the flip: exact output',0
ht_l_flip2:             db 'pointer-only flip to the resident generation 2',0
ht_l_g2_flip:           db 'generation 2 after the flip: exact output',0
ht_l_rollback:          db 'rollback of slot 0 to its golden',0
ht_l_g0_rollback:       db 'generation 0 after the rollback: exact output',0
ht_l_recommit1:         db 'generation 1 committed again',0
ht_l_g1_again:          db 'generation 1 again: exact output',0
ht_l_rollback_all:      db 'instant rollback of every slot (one store)',0
ht_l_g0_rollback_all:   db 'generation 0 after the instant rollback: exact output',0
ht_l_g0_top_again:      db 'last slot after the instant rollback: exact output',0
ht_l_release1:          db 'generation 1 image released',0
ht_l_release2:          db 'generation 2 image released',0
ht_l_loop_step:         db 'swap loop: output after a swap',0
ht_l_loop_golden:       db 'swap loop: output after a rollback',0
ht_l_loop:              db 'swap loop: every swap and rollback produced the exact output',0
ht_l_final_rollback:    db 'final rollback to the golden table',0
ht_l_g0_final:          db 'generation 0 at the end: exact output',0
