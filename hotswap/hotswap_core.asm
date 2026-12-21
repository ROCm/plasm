; ============================================================================
; hotswap/hotswap_core.asm - live kernel hot-swap core (pure x86-64 NASM)
;
; Target- and runtime-agnostic: validates kernel bundles, owns the slot registry,
; the staging cells and the epoch tables, and publishes a swap with one atomic
; 64-bit store. Everything device-specific goes through the backend descriptor
; (hotswap/hotswap.inc). No libc, no C, no system calls, no writable static data:
; all state lives in the caller's context.
;
; Two ways to build:
;   * as an ELF64 object (Linux engines):   nasm -f elf64 hotswap_core.asm
;   * %included into a flat position-independent image (bare-metal UEFI), after
;     `%define HS_FLAT`; the including file supplies bits 64 / default rel.
;
; Exports (SysV x86-64; preserve rbx, rbp, r12..r15; status in rax, 0 = ok):
;   hs_init(rdi=ctx, rsi=cfg)                          -> status
;   hs_golden(rdi=ctx, esi=slot, rdx=src, rcx=bytes)   -> image GPU address, or status < 0
;   hs_seal(rdi=ctx)                                   -> status
;   hs_stage(rdi=ctx, esi=slot, rdx=src, rcx=bytes)    -> image GPU address, or status < 0
;   hs_commit(rdi=ctx, esi=slot, rdx=image)            -> status
;   hs_rollback(rdi=ctx, esi=slot)                     -> status
;   hs_rollback_all(rdi=ctx)                           -> status
;   hs_release(rdi=ctx, rsi=image)                     -> status
;   hs_enqueue(rdi=ctx, esi=slot, rdx=kernarg, ecx=n, r8d=barrier) -> status
;   hs_sync(rdi=ctx)                                   -> status
;   hs_entry(rdi=ctx, esi=slot)                        -> rax = published launch record, 0 if none
;   hs_validate_image(rdi=ctx, rsi=src, rdx=bytes, ecx=slot, r8d=KB_F_GOLDEN|KB_F_CANDIDATE) -> status
;   hs_image_crc(rdi=image, rsi=bundle_bytes)          -> eax = CRC-32C with the CRC field as zero
;
; One control thread calls everything except hs_enqueue / hs_entry / hs_sync;
; those may run on the dispatch thread and read only HSX_ACTIVE and the table it
; points to.
; ============================================================================

%include "hotswap.inc"

%ifndef HS_FLAT
bits 64
default rel
section .text
%macro HS_FN 1
global %1
%1:
%endmacro
%else
%macro HS_FN 1
%1:
%endmacro
%endif

; HS_BCALL op - call a mandatory backend operation. rbx = ctx; rsi.. = arguments.
; Every use sits at a 16-byte aligned stack (SysV), which test_hotswap_core.py checks.
%macro HS_BCALL 1
    mov r11,[rbx+HSX_BACKEND]
    mov rax,[r11+%1]
    add rax,r11
    mov rdi,[rbx+HSX_BCTX]
    call rax
%endmacro

; HS_TSC reg - reg = time-stamp counter. Clobbers rax, rdx.
%macro HS_TSC 1
    rdtsc
    shl rdx,32
    or rax,rdx
    mov %1,rax
%endmacro

; ----------------------------------------------------------------------------
; hs_crc_update(rdi=ptr, rsi=bytes, eax=crc state) -> eax, rdi = ptr + bytes
; Raw CRC-32C update (no initial or final inversion). Clobbers rcx, rsi.
; ----------------------------------------------------------------------------
hs_crc_update:
    mov rcx,rsi
    shr rcx,3
    jz .tail
.qword:
    crc32 rax,qword [rdi]
    add rdi,8
    dec rcx
    jnz .qword
.tail:
    and esi,7
    jz .done
.byte:
    crc32 eax,byte [rdi]
    inc rdi
    dec esi
    jnz .byte
.done:
    ret

; ----------------------------------------------------------------------------
; hs_image_crc(rdi=image, rsi=bundle_bytes) -> eax
; CRC-32C over descriptor + header + code with the header's CRC field as zero.
; ----------------------------------------------------------------------------
HS_FN hs_image_crc
    push r12
    push r13
    mov r12,rdi
    mov r13,rsi
    mov eax,0xFFFFFFFF
    mov esi,KB_CRC
    call hs_crc_update          ; bytes [0, KB_CRC)
    xor edx,edx
    crc32 eax,edx               ; the CRC field itself counts as zero
    lea rdi,[r12+KB_CODE_OFF]
    lea rsi,[r13-KB_CODE_OFF]
    call hs_crc_update          ; the code
    not eax
    pop r13
    pop r12
    ret

; ----------------------------------------------------------------------------
; hs_validate_image(rdi=ctx, rsi=src, rdx=bytes, ecx=slot, r8d=kind) -> status
; kind = KB_F_GOLDEN or KB_F_CANDIDATE. Reads only host memory; changes nothing.
; A candidate is also checked against the golden image of its slot.
; ----------------------------------------------------------------------------
HS_FN hs_validate_image
    push rbx
    mov rbx,rdi
    mov rax,HS_E_STATE
    cmp dword [rbx+HSX_STATE],HS_ST_NONE
    je .out
    mov rax,HS_E_SLOT
    cmp ecx,[rbx+HSX_NSLOTS]
    jae .out
    cmp r8d,KB_F_CANDIDATE
    jne .validate
    ; a candidate is judged against the golden of its slot: there has to be one
    mov eax,ecx
    shl rax,HSR_SHIFT
    cmp qword [rbx+HSX_REG+rax+HSR_GOLDEN_VA],0
    mov rax,HS_E_SLOT
    je .out
.validate:
    call hs_validate
.out:
    pop rbx
    ret

; hs_validate: rbx=ctx, rsi=src, rdx=bytes, ecx=slot, r8d=kind -> rax
hs_validate:
    push r12
    push r13
    push r14
    push r15
    mov r12,rsi                 ; image in host memory
    mov r9,rdx                  ; bytes available at src
    mov r14d,ecx                ; slot
    mov r15d,r8d                ; kind
    mov r13,[rbx+HSX_TARGET]    ; target row

    mov rax,HS_E_SIZE
    cmp r9,KB_CODE_OFF + 4
    jb .out
    mov rax,HS_E_MAGIC
    cmp dword [r12+KB_MAGIC_OFF],KB_MAGIC
    jne .out
    mov rax,HS_E_ABI
    cmp word [r12+KB_ABI],KB_ABI_VERSION
    jne .out
    cmp word [r12+KB_HDR_SIZE],KB_HDR_BYTES
    jne .out

    ; built for this target: id, wave size, queue kind, kernel_code_properties
    mov rax,HS_E_TARGET
    mov cx,[r12+KB_TARGET]
    cmp cx,[r13+KBT_ID]
    jne .out
    mov cl,[r12+KB_WAVE]
    cmp cl,[r13+KBT_WAVE]
    jne .out
    mov cl,[r12+KB_QUEUE]
    cmp cl,[r13+KBT_QUEUE]
    jne .out
    mov cx,[r12+KB_KCP]
    cmp cx,[r13+KBT_KCP]
    jne .out

    ; flags: nothing unknown, exactly the kind asked for, no waived encoding in a candidate
    mov rax,HS_E_FLAGS
    mov ecx,[r12+KB_FLAGS]
    test ecx,~KB_F_KNOWN
    jnz .out
    cmp dword [r12+KB_RSVD],0
    jne .out
    mov edx,ecx
    and edx,KB_F_GOLDEN | KB_F_CANDIDATE
    cmp edx,r15d
    jne .out
    test ecx,KB_F_CANDIDATE
    jz .flags_ok
    test ecx,KB_F_NONCANONICAL
    jnz .out
.flags_ok:

    ; static-gate receipt
    test dword [rbx+HSX_POLICY],HS_POL_REQUIRE_VERIFIED
    jz .verified_ok
    mov rax,HS_E_UNVERIFIED
    test ecx,KB_F_VERIFIED
    jz .out
    mov rdx,[rbx+HSX_VERIFIER_HASH]
    test rdx,rdx
    jz .verified_ok
    cmp rdx,[r12+KB_VERIFIER_HASH]
    jne .out
.verified_ok:

    ; generation 0 is the golden image and only that
    mov rax,HS_E_GENERATION
    mov rdx,[r12+KB_GENERATION]
    cmp r15d,KB_F_GOLDEN
    jne .gen_candidate
    test rdx,rdx
    jnz .out
    jmp .gen_ok
.gen_candidate:
    test rdx,rdx
    jz .out
.gen_ok:

    ; sizes
    mov rax,HS_E_SIZE
    mov ecx,[r12+KB_BUNDLE_BYTES]
    cmp rcx,r9
    ja .out
    cmp ecx,KB_CODE_OFF + 4
    jb .out
    mov edx,ecx
    sub edx,KB_CODE_OFF
    cmp edx,[r12+KB_CODE_BYTES]
    jne .out
    test edx,3
    jnz .out
    mov edx,[r12+KB_GUARD]
    cmp edx,KB_GUARD_BYTES
    jb .out
    test edx,KB_PAGE - 1
    jnz .out

    ; the header repeats the kernel descriptor exactly
    mov rax,HS_E_DESC
    cmp qword [r12+KD_ENTRY_OFF],KB_CODE_OFF
    jne .out
    mov ecx,[r12+KD_LDS_BYTES]
    cmp ecx,[r12+KB_LDS_BYTES]
    jne .out
    mov ecx,[r12+KD_SCRATCH_BYTES]
    cmp ecx,[r12+KB_SCRATCH_BYTES]
    jne .out
    mov ecx,[r12+KD_KERNARG_BYTES]
    cmp ecx,[r12+KB_KERNARG_BYTES]
    jne .out
    mov ecx,[r12+KD_RSRC1]
    cmp ecx,[r12+KB_RSRC1]
    jne .out
    mov ecx,[r12+KD_RSRC3]
    cmp ecx,[r12+KB_RSRC3]
    jne .out
    mov cx,[r12+KD_KCP]
    cmp cx,[r12+KB_KCP]
    jne .out
    ; RSRC2: on a PM4 target the header value has the static LDS size folded in,
    ; on an AQL target it is the descriptor value
    mov edx,[r12+KD_RSRC2]
    cmp byte [r13+KBT_QUEUE],KB_Q_PM4
    jne .rsrc2_cmp
    mov r10d,[r12+KB_LDS_BYTES]
    movzx ecx,byte [r13+KBT_LDS_UNIT_LOG2]
    mov r11d,1
    shl r11d,cl
    dec r11d
    add r10d,r11d
    shr r10d,cl                 ; LDS units, rounded up
    mov r11d,[r13+KBT_LDS_FIELD_MASK]
    and r10d,r11d
    movzx ecx,byte [r13+KBT_LDS_FIELD_SHIFT]
    shl r10d,cl
    shl r11d,cl
    not r11d
    and edx,r11d
    or edx,r10d
.rsrc2_cmp:
    cmp edx,[r12+KB_RSRC2]
    jne .out

    ; RSRC3: the right kind for the target, only the bits it defines, and a value
    ; the backend can actually program
    mov rax,HS_E_RSRC3
    mov cl,[r12+KB_RSRC3_KIND]
    cmp cl,[r13+KBT_RSRC3_KIND]
    jne .out
    mov ecx,[r12+KB_RSRC3]
    mov edx,[r13+KBT_RSRC3_MASK]
    not edx
    test ecx,edx
    jnz .out
    cmp byte [r13+KBT_QUEUE],KB_Q_AQL
    je .rsrc3_ok                ; the command processor reads RSRC3 from the descriptor
    mov r10,[rbx+HSX_BACKEND]
    test dword [r10+HSB_CAPS],HSB_CAP_RSRC3
    jnz .rsrc3_ok
    cmp ecx,[r13+KBT_RSRC3_LEGACY]
    jne .out                    ; this host programs one RSRC3 value for every kernel
.rsrc3_ok:

    ; registers: declared <= allocated by RSRC1 <= what the target has
    mov rax,HS_E_REGS
    movzx ecx,word [r12+KB_VGPRS]
    test ecx,ecx
    jz .out
    movzx edx,word [r12+KB_AGPRS]
    add ecx,edx
    movzx edx,word [r13+KBT_VGPR_MAX]
    cmp ecx,edx
    ja .out
    mov edx,[r12+KB_RSRC1]
    and edx,0x3F
    inc edx
    movzx r10d,byte [r13+KBT_VGPR_GRANULE]
    imul edx,r10d
    cmp ecx,edx
    ja .out
    movzx ecx,word [r12+KB_SGPRS]
    movzx edx,word [r13+KBT_SGPR_MAX]
    cmp ecx,edx
    ja .out

    ; LDS
    mov rax,HS_E_LDS
    mov ecx,[r12+KB_LDS_BYTES]
    mov edx,[r13+KBT_LDS_MAX]
    cmp ecx,edx
    ja .out
    mov r10d,[r12+KB_LDS_DYN_MAX]
    cmp r10d,edx
    ja .out
    test r10d,r10d
    jz .lds_ok
    cmp r10d,ecx
    jb .out
.lds_ok:

    ; launch record
    mov rax,HS_E_LAUNCH
    mov ecx,[r12+KB_WG_SIZE]
    test ecx,ecx
    jz .out
    cmp ecx,[r13+KBT_WG_MAX]
    ja .out
    movzx edx,byte [r13+KBT_WAVE]
    dec edx
    test ecx,edx                ; a whole number of waves (the wave size is a power of two)
    jnz .out
    cmp dword [r12+KB_GRID_MUL],0
    je .out
    cmp dword [r12+KB_GRID_SHR],31
    ja .out
    cmp byte [r12+KB_BARRIER],HS_BAR_SYSTEM
    ja .out

    ; built for this slot (or for any)
    mov rax,HS_E_SLOT
    mov ecx,[r12+KB_SLOT]
    cmp ecx,KB_SLOT_ANY
    je .slot_ok
    cmp ecx,r14d
    jne .out
.slot_ok:

    ; a candidate keeps the slot's contract and may change only what a kernel owns:
    ; register counts in RSRC1, LDS_SIZE in RSRC2, RSRC3. Every other RSRC bit
    ; (privilege, debug, traps, float mode, user SGPRs, ...) is pinned to the golden.
    cmp r15d,KB_F_CANDIDATE
    jne .crc
    mov ecx,r14d
    shl rcx,HSR_SHIFT
    mov rax,HS_E_CONTRACT
    mov edx,[rbx+HSX_REG+rcx+HSR_CONTRACT]
    cmp edx,[r12+KB_CONTRACT]
    jne .out
    mov ecx,r14d
    shl rcx,HSE_SHIFT
    lea r10,[rbx+HSX_TBL_GOLDEN+HST_ENTRIES]
    add r10,rcx                 ; launch record of the golden image
    mov rax,HS_E_PINNED
    mov ecx,[r12+KB_RSRC1]
    xor ecx,[r10+HSE_RSRC1]
    mov edx,[r13+KBT_RSRC1_COUNTS]
    not edx
    test ecx,edx
    jnz .out
    mov edx,[r13+KBT_LDS_FIELD_MASK]
    movzx ecx,byte [r13+KBT_LDS_FIELD_SHIFT]
    shl edx,cl
    not edx
    mov ecx,[r12+KB_RSRC2]
    xor ecx,[r10+HSE_RSRC2]
    test ecx,edx
    jnz .out
    mov ecx,[r12+KB_KERNARG_BYTES]
    cmp ecx,[r10+HSE_KERNARG_BYTES]
    jne .out

.crc:
    mov rdi,r12
    mov esi,[r12+KB_BUNDLE_BYTES]
    call hs_image_crc
    cmp eax,[r12+KB_CRC]
    mov rax,HS_E_CRC
    jne .out
    xor eax,eax
.out:
    pop r15
    pop r14
    pop r13
    pop r12
    ret

; ----------------------------------------------------------------------------
; hs_install: rbx=ctx, rdi=destination (CPU mapping of GPU-visible memory),
;             rsi=image in host memory, rdx=bundle bytes -> rax
; Writes the image and its executable guard, makes the writes visible to the GPU
; and reads the image back through the same mapping.
; ----------------------------------------------------------------------------
hs_install:
    push r12
    push r13
    push r14
    mov r12,rdi
    mov r13,rsi
    mov r14,rdx
    mov rcx,rdx
    rep movsb                   ; descriptor + header + code
    ; from the end of the code to the end of its page, then the guard: s_endpgm
    lea rcx,[r14+KB_PAGE-1]
    and rcx,-KB_PAGE
    sub rcx,r14
    mov eax,[r13+KB_GUARD]
    add rcx,rax
    shr rcx,2
    mov r8,[rbx+HSX_TARGET]
    mov eax,[r8+KBT_ENDPGM]
    rep stosd
    sfence
    HS_BCALL HSB_FLUSH_WRITES
    mov rdi,r12
    mov rsi,r14
    call hs_image_crc
    cmp eax,[r13+KB_CRC]
    mov rax,HS_E_READBACK
    jne .out
    xor eax,eax
.out:
    pop r14
    pop r13
    pop r12
    ret

; hs_image_span: rsi=image in host memory -> rax = bytes an installed image occupies
; (code rounded up to a page, plus the guard). Clobbers nothing else.
hs_image_span:
    mov eax,[rsi+KB_BUNDLE_BYTES]
    add rax,KB_PAGE-1
    and rax,-KB_PAGE
    push rcx
    mov ecx,[rsi+KB_GUARD]
    add rax,rcx
    pop rcx
    ret

; hs_fill_entry: rdi=launch record, rsi=image in host memory, rdx=GPU address, ecx=cell
hs_fill_entry:
    mov [rdi+HSE_BUNDLE_VA],rdx
    mov rax,[rsi+KB_GENERATION]
    mov [rdi+HSE_GENERATION],rax
    mov eax,[rsi+KB_RSRC1]
    mov [rdi+HSE_RSRC1],eax
    mov eax,[rsi+KB_RSRC2]
    mov [rdi+HSE_RSRC2],eax
    mov eax,[rsi+KB_RSRC3]
    mov [rdi+HSE_RSRC3],eax
    mov eax,[rsi+KB_LDS_BYTES]
    mov [rdi+HSE_LDS_BYTES],eax
    mov eax,[rsi+KB_WG_SIZE]
    mov [rdi+HSE_WG_SIZE],eax
    mov eax,[rsi+KB_GRID_MUL]
    mov [rdi+HSE_GRID_MUL],eax
    mov eax,[rsi+KB_GRID_SHR]
    mov [rdi+HSE_GRID_SHR],eax
    mov al,[rsi+KB_BARRIER]
    mov [rdi+HSE_BARRIER],al
    mov al,[rsi+KB_WAVE]
    mov [rdi+HSE_WAVE],al
    mov ax,[rsi+KB_FLAGS]
    mov [rdi+HSE_FLAGS],ax
    mov eax,[rsi+KB_KERNARG_BYTES]
    mov [rdi+HSE_KERNARG_BYTES],eax
    mov eax,[rsi+KB_CRC]
    mov [rdi+HSE_CRC],eax
    mov [rdi+HSE_CELL],ecx
    mov eax,[rsi+KB_LDS_DYN_MAX]
    mov [rdi+HSE_LDS_DYN_MAX],eax
    ret

; ----------------------------------------------------------------------------
; hs_init(rdi=ctx, rsi=cfg) -> status
; ----------------------------------------------------------------------------
HS_FN hs_init
    push rbx
    push r12
    mov rbx,rdi
    mov r12,rsi
    mov ecx,HSX_BYTES / 8
    xor eax,eax
    rep stosq

    mov rax,HS_E_ARG
    mov rdx,[r12+HSI_BACKEND]
    test rdx,rdx
    jz .out
    mov ecx,[rdx+HSB_TARGET_ID]
    dec ecx
    cmp ecx,KB_TGT_COUNT
    jae .out
    shl ecx,6                   ; KBT_BYTES
    lea r8,[kb_targets]
    add r8,rcx
    mov [rbx+HSX_TARGET],r8
    ; every mandatory operation is provided (rebind and protect are optional)
    cmp qword [rdx+HSB_FLUSH_WRITES],0
    je .out
    cmp qword [rdx+HSB_DRAIN],0
    je .out
    cmp qword [rdx+HSB_INVALIDATE],0
    je .out
    cmp qword [rdx+HSB_FLUSH_ICACHE],0
    je .out
    cmp qword [rdx+HSB_ENQUEUE],0
    je .out
    cmp qword [rdx+HSB_SYNC],0
    je .out
    mov [rbx+HSX_BACKEND],rdx
    mov rcx,[r12+HSI_BCTX]
    mov [rbx+HSX_BCTX],rcx

    mov ecx,[r12+HSI_NSLOTS]
    test ecx,ecx
    jz .out
    cmp ecx,HS_SLOT_CAP
    ja .out
    mov [rbx+HSX_NSLOTS],ecx
    mov [rbx+HSX_TBL_GOLDEN+HST_NSLOTS],ecx
    mov [rbx+HSX_TBL_A+HST_NSLOTS],ecx
    mov [rbx+HSX_TBL_B+HST_NSLOTS],ecx
    mov dword [rbx+HSX_TBL_GOLDEN+HST_FLAGS],HST_F_GOLDEN

    ; golden region: mapped, page aligned, room for at least one image
    mov rcx,[r12+HSI_GOLD_CPU]
    mov rdx,[r12+HSI_GOLD_GPU]
    mov r8,[r12+HSI_GOLD_BYTES]
    test rcx,rcx
    jz .out
    test rdx,rdx
    jz .out
    mov r9,rcx
    or r9,rdx
    or r9,r8
    test r9,KB_PAGE-1
    jnz .out
    cmp r8,2*KB_PAGE
    jb .out
    mov [rbx+HSX_GOLD_CPU],rcx
    mov [rbx+HSX_GOLD_GPU],rdx
    mov [rbx+HSX_GOLD_BYTES],r8

    ; staging arena: mapped, page aligned, whole cells
    mov rcx,[r12+HSI_STAGE_CPU]
    mov rdx,[r12+HSI_STAGE_GPU]
    mov r8,[r12+HSI_CELL_BYTES]
    test rcx,rcx
    jz .out
    test rdx,rdx
    jz .out
    mov r9,rcx
    or r9,rdx
    or r9,r8
    test r9,KB_PAGE-1
    jnz .out
    cmp r8,2*KB_PAGE
    jb .out
    mov [rbx+HSX_STAGE_CPU],rcx
    mov [rbx+HSX_STAGE_GPU],rdx
    mov [rbx+HSX_CELL_BYTES],r8
    mov rax,[r12+HSI_STAGE_BYTES]
    xor edx,edx
    div r8                      ; cells that fit
    mov ecx,HS_CELL_CAP
    cmp rax,rcx
    cmova rax,rcx
    mov ecx,eax
    mov rax,HS_E_ARG
    test ecx,ecx
    jz .out
    mov [rbx+HSX_NCELLS],ecx

    mov ecx,[r12+HSI_POLICY]
    mov [rbx+HSX_POLICY],ecx
    mov rcx,[r12+HSI_VERIFIER_HASH]
    mov [rbx+HSX_VERIFIER_HASH],rcx
    mov dword [rbx+HSX_STATE],HS_ST_INIT
    xor eax,eax
.out:
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; hs_golden(rdi=ctx, esi=slot, rdx=src, rcx=bytes) -> image GPU address / status < 0
; Installs the reviewed baseline image of a slot into the golden region.
; ----------------------------------------------------------------------------
HS_FN hs_golden
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx,rdi
    mov r12d,esi
    mov r13,rdx
    mov r14,rcx
    mov rax,HS_E_STATE
    cmp dword [rbx+HSX_STATE],HS_ST_INIT
    jne .out
    mov rax,HS_E_SLOT
    cmp r12d,[rbx+HSX_NSLOTS]
    jae .out
    mov ecx,r12d
    shl rcx,HSR_SHIFT
    lea r15,[rbx+HSX_REG+rcx]   ; registry entry
    cmp qword [r15+HSR_GOLDEN_VA],0
    jne .out                    ; a slot has one golden

    mov rsi,r13
    mov rdx,r14
    mov ecx,r12d
    mov r8d,KB_F_GOLDEN
    call hs_validate
    test rax,rax
    jnz .reject

    mov rsi,r13
    call hs_image_span
    mov r14,rax                 ; bytes this image occupies
    add rax,[rbx+HSX_GOLD_USED]
    cmp rax,[rbx+HSX_GOLD_BYTES]
    mov rax,HS_E_NOSPACE
    ja .reject

    mov rdi,[rbx+HSX_GOLD_CPU]
    add rdi,[rbx+HSX_GOLD_USED]
    mov rsi,r13
    mov edx,[r13+KB_BUNDLE_BYTES]
    call hs_install
    test rax,rax
    jnz .reject

    mov rdx,[rbx+HSX_GOLD_GPU]
    add rdx,[rbx+HSX_GOLD_USED] ; GPU address of the image
    add [rbx+HSX_GOLD_USED],r14
    mov [r15+HSR_GOLDEN_VA],rdx
    mov eax,[r13+KB_CONTRACT]
    mov [r15+HSR_CONTRACT],eax
    mov dword [r15+HSR_ACTIVE_CELL],HS_CELL_GOLDEN
    mov ecx,r12d
    shl rcx,HSE_SHIFT
    lea rdi,[rbx+HSX_TBL_GOLDEN+HST_ENTRIES]
    add rdi,rcx
    mov rsi,r13
    mov ecx,HS_CELL_GOLDEN
    call hs_fill_entry
    mov rax,[r15+HSR_GOLDEN_VA]
    jmp .out
.reject:
    inc dword [r15+HSR_REJECTS]
    inc qword [rbx+HSX_STAT_REJECTS]
.out:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; hs_seal(rdi=ctx) -> status
; Ends golden registration: the golden region is made read-only for the GPU where
; the backend can do that, every cache is invalidated once, and epoch 1 (all
; goldens) is published. From here on the golden table never changes.
; ----------------------------------------------------------------------------
HS_FN hs_seal
    push rbx
    mov rbx,rdi
    mov rax,HS_E_STATE
    cmp dword [rbx+HSX_STATE],HS_ST_INIT
    jne .out

    mov r11,[rbx+HSX_BACKEND]
    mov rax,[r11+HSB_PROTECT]
    test rax,rax
    jz .no_protect
    add rax,r11
    mov rdi,[rbx+HSX_BCTX]
    mov rsi,[rbx+HSX_GOLD_GPU]
    mov rdx,[rbx+HSX_GOLD_BYTES]
    mov ecx,HS_PROT_RX
    call rax
    test rax,rax
    mov rax,HS_E_BACKEND
    js .out
.no_protect:
    HS_BCALL HSB_FLUSH_WRITES
    HS_BCALL HSB_DRAIN
    test rax,rax
    mov rax,HS_E_DRAIN
    js .out
    HS_BCALL HSB_INVALIDATE
    HS_BCALL HSB_FLUSH_ICACHE
    test rax,rax
    mov rax,HS_E_ICACHE
    js .out

    lea rsi,[rbx+HSX_TBL_GOLDEN]
    lea rdi,[rbx+HSX_TBL_A]
    mov ecx,HST_BYTES / 8
    rep movsq
    mov qword [rbx+HSX_TBL_A+HST_EPOCH],1
    mov dword [rbx+HSX_TBL_A+HST_FLAGS],0
    mov qword [rbx+HSX_EPOCH_SEQ],1
    lea rax,[rbx+HSX_TBL_B]
    mov [rbx+HSX_SPARE],rax
    mov dword [rbx+HSX_STATE],HS_ST_LIVE
    lea rax,[rbx+HSX_TBL_A]
    sfence
    mov [rbx+HSX_ACTIVE],rax    ; first publication
    xor eax,eax
.out:
    pop rbx
    ret

; ----------------------------------------------------------------------------
; hs_stage(rdi=ctx, esi=slot, rdx=src, rcx=bytes) -> image GPU address / status < 0
; Validates a candidate and writes it into a free staging cell. Nothing is
; published and nothing that is live is touched. The returned address identifies
; the image for hs_commit / hs_release.
; ----------------------------------------------------------------------------
HS_FN hs_stage
    push rbx
    push r12
    push r13
    push r14
    push r15
    push rbp
    sub rsp,8                   ; backend operations are called with a 16-byte aligned stack
    mov rbx,rdi
    mov r12d,esi
    mov r13,rdx
    mov r14,rcx
    HS_TSC rbp
    mov rax,HS_E_STATE
    cmp dword [rbx+HSX_STATE],HS_ST_LIVE
    jne .out
    mov rax,HS_E_SLOT
    cmp r12d,[rbx+HSX_NSLOTS]
    jae .out
    mov ecx,r12d
    shl rcx,HSR_SHIFT
    lea r15,[rbx+HSX_REG+rcx]   ; registry entry
    cmp qword [r15+HSR_GOLDEN_VA],0
    je .out                     ; only a slot with a golden can evolve

    mov rsi,r13
    mov rdx,r14
    mov ecx,r12d
    mov r8d,KB_F_CANDIDATE
    call hs_validate
    test rax,rax
    jnz .reject

    mov rsi,r13
    call hs_image_span
    cmp rax,[rbx+HSX_CELL_BYTES]
    mov rax,HS_E_TOOBIG
    ja .reject

    ; next-fit over the cells: the address used longest ago is reused first
    mov ecx,[rbx+HSX_NCELLS]
    mov edx,[rbx+HSX_NEXT_CELL]
    mov r8d,ecx
.find:
    mov eax,edx
    shl rax,HSC_SHIFT
    cmp dword [rbx+HSX_CELLS+rax+HSC_STATE],HSC_FREE
    je .found
    inc edx
    cmp edx,ecx
    jb .no_wrap
    xor edx,edx
.no_wrap:
    dec r8d
    jnz .find
    mov rax,HS_E_NOSPACE
    jmp .reject
.found:
    mov r14d,edx                ; cell index
    mov rax,[rbx+HSX_CELL_BYTES]
    imul rax,r14
    mov rdi,[rbx+HSX_STAGE_CPU]
    add rdi,rax
    mov rsi,r13
    mov edx,[r13+KB_BUNDLE_BYTES]
    call hs_install
    test rax,rax
    jnz .reject                 ; the cell stays free

    inc qword [rbx+HSX_STAT_STAGES]
    inc dword [r15+HSR_STAGES]
    mov eax,r14d
    shl rax,HSC_SHIFT
    lea r15,[rbx+HSX_CELLS+rax] ; cell record
    mov dword [r15+HSC_STATE],HSC_STAGED
    mov [r15+HSC_SLOT],r12d
    mov rax,[rbx+HSX_STAT_STAGES]
    mov [r15+HSC_SERIAL],rax
    mov rdx,[rbx+HSX_CELL_BYTES]
    imul rdx,r14
    add rdx,[rbx+HSX_STAGE_GPU] ; GPU address of the image
    lea rdi,[r15+HSC_ENTRY]
    mov rsi,r13
    mov ecx,r14d
    call hs_fill_entry
    lea eax,[r14+1]
    xor edx,edx
    cmp eax,[rbx+HSX_NCELLS]
    cmovae eax,edx
    mov [rbx+HSX_NEXT_CELL],eax
    HS_TSC rcx
    sub rcx,rbp
    mov [rbx+HSX_LAST_STAGE_TSC],rcx
    mov rax,[r15+HSC_ENTRY+HSE_BUNDLE_VA]
    jmp .out
.reject:
    inc dword [r15+HSR_REJECTS]
    inc qword [rbx+HSX_STAT_REJECTS]
.out:
    add rsp,8
    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; hs_cell_of: rbx=ctx, rsi=image GPU address -> rax = cell record or 0, edx = cell index
; ----------------------------------------------------------------------------
hs_cell_of:
    mov rax,rsi
    sub rax,[rbx+HSX_STAGE_GPU]
    jb .none
    xor edx,edx
    div qword [rbx+HSX_CELL_BYTES]
    test rdx,rdx
    jnz .none                   ; not the start of a cell
    mov edx,[rbx+HSX_NCELLS]
    cmp rax,rdx
    jae .none
    mov edx,eax
    shl rax,HSC_SHIFT
    lea rax,[rbx+HSX_CELLS+rax]
    ret
.none:
    xor eax,eax
    ret

; ----------------------------------------------------------------------------
; hs_commit(rdi=ctx, esi=slot, rdx=image) -> status
; The swap. `image` is an address returned by hs_stage for this slot (staged, or
; retired and not released: a pointer-only flip), or the slot's golden address.
; ----------------------------------------------------------------------------
HS_FN hs_commit
    push rbx
    push r12
    push r13
    push r14
    push r15
    push rbp
    sub rsp,8                   ; [rsp] = cell index of the image
    mov rbx,rdi
    mov r12d,esi
    mov r13,rdx
    mov rax,HS_E_STATE
    cmp dword [rbx+HSX_STATE],HS_ST_LIVE
    jne .out
    mov rax,HS_E_SLOT
    cmp r12d,[rbx+HSX_NSLOTS]
    jae .out
    mov ecx,r12d
    shl rcx,HSR_SHIFT
    lea r15,[rbx+HSX_REG+rcx]   ; registry entry
    cmp qword [r15+HSR_GOLDEN_VA],0
    je .out

    ; already published: nothing to do
    mov rax,[rbx+HSX_ACTIVE]
    mov ecx,r12d
    shl rcx,HSE_SHIFT
    cmp [rax+HST_ENTRIES+rcx+HSE_BUNDLE_VA],r13
    je .ok

    ; resolve the image to its prepared launch record
    cmp r13,[r15+HSR_GOLDEN_VA]
    jne .staged
    mov ecx,r12d
    shl rcx,HSE_SHIFT
    lea r14,[rbx+HSX_TBL_GOLDEN+HST_ENTRIES]
    add r14,rcx
    mov dword [rsp],HS_CELL_GOLDEN
    jmp .resolved
.staged:
    mov rsi,r13
    call hs_cell_of
    mov rcx,rax
    mov rax,HS_E_BADIMAGE
    test rcx,rcx
    jz .out
    cmp dword [rcx+HSC_STATE],HSC_STAGED
    je .state_ok
    cmp dword [rcx+HSC_STATE],HSC_RETIRED
    jne .out
.state_ok:
    cmp [rcx+HSC_SLOT],r12d
    jne .out
    lea r14,[rcx+HSC_ENTRY]
    mov [rsp],edx
.resolved:
    HS_TSC rbp

    ; 1. host writes to code memory are with the GPU (hs_stage flushed and read back already)
    HS_BCALL HSB_FLUSH_WRITES
    ; 2. prove idle  3. drop host caches  4. system-scope cache invalidate, completed
    HS_BCALL HSB_DRAIN
    test rax,rax
    mov rax,HS_E_DRAIN
    js .out
    HS_BCALL HSB_INVALIDATE
    HS_BCALL HSB_FLUSH_ICACHE
    test rax,rax
    mov rax,HS_E_ICACHE
    js .out

    ; 5. next epoch: the published table with this slot's record replaced
    mov rdi,[rbx+HSX_SPARE]
    mov rsi,[rbx+HSX_ACTIVE]
    mov ecx,HST_BYTES / 8
    rep movsq
    mov rdi,[rbx+HSX_SPARE]
    mov rax,[rbx+HSX_EPOCH_SEQ]
    inc rax
    mov [rdi+HST_EPOCH],rax
    mov dword [rdi+HST_FLAGS],0
    mov qword [rdi+HST_BAKED],0
    mov ecx,r12d
    shl rcx,HSE_SHIFT
    lea rdi,[rdi+HST_ENTRIES+rcx]
    mov rsi,r14
    mov ecx,HSE_BYTES / 8
    rep movsq

    ; 6. baked streams are derived from an epoch: re-record them, never patch them
    mov r11,[rbx+HSX_BACKEND]
    mov rax,[r11+HSB_REBIND]
    test rax,rax
    jz .publish
    add rax,r11
    mov rdi,[rbx+HSX_BCTX]
    mov rsi,[rbx+HSX_ACTIVE]
    mov rdx,[rbx+HSX_SPARE]
    call rax
    test rax,rax
    mov rax,HS_E_REBIND
    js .out

.publish:
    ; 7. the swap: one atomic 64-bit store
    mov rax,[rbx+HSX_SPARE]
    sfence
    xchg [rbx+HSX_ACTIVE],rax
    inc qword [rbx+HSX_EPOCH_SEQ]
    ; the next commit builds in the buffer that is not published
    lea rax,[rbx+HSX_TBL_A]
    lea rcx,[rbx+HSX_TBL_B]
    cmp [rbx+HSX_ACTIVE],rax
    cmove rax,rcx
    mov [rbx+HSX_SPARE],rax

    ; control-plane bookkeeping
    mov eax,[r15+HSR_ACTIVE_CELL]
    cmp eax,HS_CELL_GOLDEN
    je .old_done
    shl rax,HSC_SHIFT
    mov dword [rbx+HSX_CELLS+rax+HSC_STATE],HSC_RETIRED
.old_done:
    mov eax,[rsp]
    mov [r15+HSR_ACTIVE_CELL],eax
    cmp eax,HS_CELL_GOLDEN
    je .is_rollback
    shl rax,HSC_SHIFT
    mov dword [rbx+HSX_CELLS+rax+HSC_STATE],HSC_ACTIVE
    inc dword [r15+HSR_COMMITS]
    inc qword [rbx+HSX_STAT_COMMITS]
    jmp .timed
.is_rollback:
    inc dword [r15+HSR_ROLLBACKS]
    inc qword [rbx+HSX_STAT_ROLLBACKS]
.timed:
    HS_TSC rcx
    sub rcx,rbp
    mov [rbx+HSX_LAST_SWAP_TSC],rcx
.ok:
    xor eax,eax
.out:
    add rsp,8
    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; hs_rollback(rdi=ctx, esi=slot) -> status
; Publishes the golden image of one slot again (same sequence as hs_commit; no
; copy and no validation: the golden never left its region).
; ----------------------------------------------------------------------------
HS_FN hs_rollback
    mov rax,HS_E_STATE
    cmp dword [rdi+HSX_STATE],HS_ST_LIVE
    jne .out
    mov rax,HS_E_SLOT
    cmp esi,[rdi+HSX_NSLOTS]
    jae .out
    mov ecx,esi
    shl rcx,HSR_SHIFT
    mov rdx,[rdi+HSX_REG+rcx+HSR_GOLDEN_VA]
    test rdx,rdx
    jz .out
    jmp hs_commit
.out:
    ret

; ----------------------------------------------------------------------------
; hs_rollback_all(rdi=ctx) -> status
; Instant rollback of every slot: publishes the immutable golden table with one
; store, before anything else. Goldens were never rewritten, so no cache can hold
; stale code for them and the store is safe at any time; dispatches queued before
; it still ran the previous epoch. Afterwards the queue is drained and the caches
; are invalidated; the status says whether that completed (the golden table is
; published in either case).
; ----------------------------------------------------------------------------
HS_FN hs_rollback_all
    push rbx
    push rbp
    push r12
    mov rbx,rdi
    mov rax,HS_E_STATE
    cmp dword [rbx+HSX_STATE],HS_ST_LIVE
    jne .out
    HS_TSC rbp
    lea rax,[rbx+HSX_TBL_GOLDEN]
    sfence
    xchg [rbx+HSX_ACTIVE],rax   ; the rollback
    inc qword [rbx+HSX_EPOCH_SEQ]
    HS_TSC rcx
    sub rcx,rbp
    mov [rbx+HSX_LAST_SWAP_TSC],rcx

    ; every evolved image is retired; it stays resident until released
    mov ecx,[rbx+HSX_NSLOTS]
    lea rdx,[rbx+HSX_REG]
.slot:
    mov eax,[rdx+HSR_ACTIVE_CELL]
    cmp eax,HS_CELL_GOLDEN
    je .next
    cmp qword [rdx+HSR_GOLDEN_VA],0
    je .next
    shl rax,HSC_SHIFT
    mov dword [rbx+HSX_CELLS+rax+HSC_STATE],HSC_RETIRED
    mov dword [rdx+HSR_ACTIVE_CELL],HS_CELL_GOLDEN
    inc dword [rdx+HSR_ROLLBACKS]
.next:
    add rdx,HSR_BYTES
    dec ecx
    jnz .slot
    inc qword [rbx+HSX_STAT_ROLLBACKS]

    HS_BCALL HSB_INVALIDATE
    HS_BCALL HSB_DRAIN
    test rax,rax
    mov rax,HS_E_DRAIN
    js .out
    HS_BCALL HSB_FLUSH_ICACHE
    test rax,rax
    mov rax,HS_E_ICACHE
    js .out
    xor eax,eax
.out:
    pop r12
    pop rbp
    pop rbx
    ret

; ----------------------------------------------------------------------------
; hs_release(rdi=ctx, rsi=image) -> status
; Gives the cell of a staged or retired image back to the allocator.
; ----------------------------------------------------------------------------
HS_FN hs_release
    push rbx
    mov rbx,rdi
    mov rax,HS_E_STATE
    cmp dword [rbx+HSX_STATE],HS_ST_LIVE
    jne .out
    call hs_cell_of
    mov rcx,rax
    mov rax,HS_E_BADIMAGE
    test rcx,rcx
    jz .out
    mov edx,[rcx+HSC_STATE]
    cmp edx,HSC_FREE
    je .out
    mov rax,HS_E_BUSY
    cmp edx,HSC_ACTIVE
    je .out
    mov dword [rcx+HSC_STATE],HSC_FREE
    mov qword [rcx+HSC_ENTRY+HSE_BUNDLE_VA],0
    xor eax,eax
.out:
    pop rbx
    ret

; ----------------------------------------------------------------------------
; hs_entry(rdi=ctx, esi=slot) -> rax = launch record in the published epoch, or 0
; ----------------------------------------------------------------------------
HS_FN hs_entry
    mov rax,[rdi+HSX_ACTIVE]
    test rax,rax
    jz .none
    cmp esi,[rax+HST_NSLOTS]
    jae .none
    mov ecx,esi
    shl rcx,HSE_SHIFT
    lea rax,[rax+HST_ENTRIES+rcx]
    cmp qword [rax+HSE_BUNDLE_VA],0
    jne .done
.none:
    xor eax,eax
.done:
    ret

; ----------------------------------------------------------------------------
; hs_enqueue(rdi=ctx, esi=slot, rdx=kernarg, ecx=n, r8d=barrier) -> status
; Dispatches the image published for `slot`. n is the contract dimension; the
; launch shape comes from the image:
;   threads = ceil(n * grid_mul / 2^grid_shr), grid_x = threads rounded up to a workgroup
; barrier = HS_BAR_* (HS_BAR_DEFAULT: the class recorded in the image).
; HSX_ACTIVE is loaded exactly once.
; ----------------------------------------------------------------------------
HS_FN hs_enqueue
    mov rax,[rdi+HSX_ACTIVE]
    test rax,rax
    jz .e_state
    cmp esi,[rax+HST_NSLOTS]
    jae .e_slot
    mov r10d,esi
    shl r10,HSE_SHIFT
    lea rsi,[rax+HST_ENTRIES+r10]       ; launch record
    cmp qword [rsi+HSE_BUNDLE_VA],0
    je .e_empty
    mov r9d,r8d
    cmp r9d,HS_BAR_DEFAULT
    jne .have_barrier
    movzx r9d,byte [rsi+HSE_BARRIER]
.have_barrier:
    mov r8,rdx                          ; kernarg
    mov r10d,ecx                        ; n
    mov eax,[rsi+HSE_GRID_MUL]
    imul rax,r10
    mov ecx,[rsi+HSE_GRID_SHR]
    mov r11d,1
    shl r11,cl
    dec r11
    add rax,r11
    shr rax,cl                          ; threads
    mov r10d,[rsi+HSE_WG_SIZE]
    lea rax,[rax+r10-1]
    xor edx,edx
    div r10
    imul rax,r10                        ; grid_x
    mov rcx,rax
    shr rax,32
    jnz .e_launch
    test ecx,ecx
    jz .e_launch
    mov rdx,r8
    mov r8d,[rsi+HSE_LDS_BYTES]
    mov r11,[rdi+HSX_BACKEND]
    mov rax,[r11+HSB_ENQUEUE]
    add rax,r11
    mov rdi,[rdi+HSX_BCTX]
    jmp rax
.e_state:
    mov rax,HS_E_STATE
    ret
.e_slot:
    mov rax,HS_E_SLOT
    ret
.e_empty:
    mov rax,HS_E_EMPTY
    ret
.e_launch:
    mov rax,HS_E_LAUNCH
    ret

; ----------------------------------------------------------------------------
; hs_sync(rdi=ctx) -> status: kick and wait for everything queued.
; ----------------------------------------------------------------------------
HS_FN hs_sync
    mov r11,[rdi+HSX_BACKEND]
    mov rax,[r11+HSB_SYNC]
    add rax,r11
    mov rdi,[rdi+HSX_BCTX]
    jmp rax

; Read-only target facts, kept next to the code so that the core needs no relocation.
%ifndef HS_FLAT
global kb_targets
%endif
    KB_TARGET_TABLE
