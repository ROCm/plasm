; ============================================================================
; baremetal/tests/hotswap_host.asm - host the bare-metal hot-swap path in a Linux process
;
; CPU-only test fixture for test_hotswap_bm.py. It %includes the real bare-metal
; sources (amd_gpuvm.asm, amd_m2.inc, amd_hotswap.inc with the flat hot-swap core
; and hs_e2e.inc), exactly as BOOTX64_HOTSWAP.EFI does, and replaces only what
; touches hardware:
;
;   BAR0 (VRAM), BAR2 (doorbell)   memory the test allocates (gpu_bar0, gpu_bar1)
;   MMIO register access           a table (bm_gc_regs); TLB invalidate requests reach the hook
;   HDP flush, delays, console     events to the Python device model (bm_hook)
;
; bm_test_main() runs amd_m2_init: MEC/HQD bring-up, the M2 self tests, GPUVM setup
; and then amd_hotswap_run. Returns the number of failed hot-swap checks (0 = pass,
; -2 = the hot-swap test never ran).
;
; For the ring tests, after bm_test_main:
;   bm_ring_flood(edi=packets, esi=kick every n, 0 = never) -> eax = packets appended
;       appends numbered WRITE_DATA packets of varying length through amd_m2_ring_append,
;       the routine under test, until one is refused. bm_flood_data != 0: every packet has
;       that many data dwords (1..60) instead
;   bm_ring_sync() -> eax (1 fence arrived, 0 timeout)       amd_m2_fence_kick_wait
;   bm_hs_flood(edi=dispatches) -> eax = dispatches queued; bm_hs_status = status of the last call
;       hs_enqueue of the published golden, without a sync in between
;   bm_hs_sync() -> rax                                       hs_sync
; ============================================================================

bits 64
default rel

%define GUEST 1
%define HOTSWAP_TEST 1

; constants the included drivers take from amd_probe.inc / amd_m1.inc
%define AMD_IP_GC           0
%define AMDFW_ID_GC_MEC     7
%define AMDFW_ID_GC_ME      8
%define AMDFW_ID_GC_PFP     9
%define REG_RLC_CNTL        0x4C00

%define BM_REG_TLB_REQ      0x1647          ; GCVM_INVALIDATE_ENG0_REQ (checked against amd_m2.inc below)

%define BM_EV_EMIT          1               ; arg = byte for the console
%define BM_EV_DELAY         2               ; arg = milliseconds: the GPU gets time to run
%define BM_EV_HDP           3               ; host data path flush
%define BM_EV_TLB           4               ; VMID 0 TLB invalidate request

%macro say 1
    lea rdi,[%1]
    call puts
%endmacro

section .data
global bm_hook
bm_hook:        dq 0                        ; long hook(long event, long arg)

section .text
global bm_test_main, bm_ring_flood, bm_ring_sync, bm_hs_flood, bm_hs_sync

; bm_event(edi=event, rsi=arg): preserves every register
bm_event:
    push rbp
    mov rbp,rsp
    push rax
    push rcx
    push rdx
    push rsi
    push rdi
    push r8
    push r9
    push r10
    push r11
    and rsp,-16
    sub rsp,512
    fxsave [rsp]
    call [bm_hook]
    fxrstor [rsp]
    mov r11,[rbp-72]
    mov r10,[rbp-64]
    mov r9,[rbp-56]
    mov r8,[rbp-48]
    mov rdi,[rbp-40]
    mov rsi,[rbp-32]
    mov rdx,[rbp-24]
    mov rcx,[rbp-16]
    mov rax,[rbp-8]
    mov rsp,rbp
    pop rbp
    ret

; --- console (same contracts as efi/console.inc) ------------------------------------
emit:                                       ; al = byte
    push rdi
    push rsi
    movzx esi,al
    mov edi,BM_EV_EMIT
    call bm_event
    pop rsi
    pop rdi
    ret

nl:
    push rax
    mov al,13
    call emit
    mov al,10
    call emit
    pop rax
    ret

puts:                                       ; rdi = zstr
    push rax
    push rdi
.char:
    mov al,[rdi]
    test al,al
    jz .done
    call emit
    inc rdi
    jmp .char
.done:
    pop rdi
    pop rax
    ret

hex:                                        ; rax = value: "0x" + at least one digit
    push rax
    push rbx
    push rcx
    push rdx
    mov rbx,rax
    mov al,'0'
    call emit
    mov al,'x'
    call emit
    mov ecx,60
.skip:
    test ecx,ecx
    jz .digit
    mov rdx,rbx
    shr rdx,cl
    and edx,0xF
    jnz .digit
    sub ecx,4
    jmp .skip
.digit:
    mov rdx,rbx
    shr rdx,cl
    and edx,0xF
    lea eax,[rdx+'0']
    cmp edx,10
    jb .out
    lea eax,[rdx+'a'-10]
.out:
    call emit
    sub ecx,4
    jns .digit
    pop rdx
    pop rcx
    pop rbx
    pop rax
    ret

putdec64:                                   ; rax = value
    push rax
    push rbx
    push rcx
    push rdx
    sub rsp,32
    mov rbx,rsp
    xor ecx,ecx
    mov r8d,10
.div:
    xor edx,edx
    div r8
    add dl,'0'
    mov [rbx+rcx],dl
    inc ecx
    test rax,rax
    jnz .div
.print:
    dec ecx
    mov al,[rbx+rcx]
    call emit
    test ecx,ecx
    jnz .print
    add rsp,32
    pop rdx
    pop rcx
    pop rbx
    pop rax
    ret

amd_field_reg:                              ; rdi = label, rsi = value
    push rsi
    call puts
    pop rax
    jmp hex

; --- hardware access ------------------------------------------------------------------
; amd_wreg32_ip(edi=ip slot, esi=segment, edx=register, ecx=value)
amd_wreg32_ip:
    test edi,edi
    jnz .done                               ; only the GC block is modelled
    and esi,1
    shl esi,16
    and edx,0xFFFF
    or edx,esi
    lea r10,[bm_gc_regs]
    mov [r10+rdx*4],ecx
    cmp edx,BM_REG_TLB_REQ                  ; segment 0
    jne .done
    mov edi,BM_EV_TLB
    mov esi,ecx
    call bm_event
.done:
    ret

; amd_rreg32_ip(edi=ip slot, esi=segment, edx=register) -> eax
amd_rreg32_ip:
    xor eax,eax
    test edi,edi
    jnz .done
    and esi,1
    shl esi,16
    and edx,0xFFFF
    or edx,esi
    lea r10,[bm_gc_regs]
    mov eax,[r10+rdx*4]
.done:
    ret

amd_hdp_flush:
    sfence
    mov edi,BM_EV_HDP
    xor esi,esi
    jmp bm_event

amd_delay_ms:                               ; edi = milliseconds
    push rsi
    mov esi,edi
    mov edi,BM_EV_DELAY
    call bm_event
    pop rsi
    ret

amd_fw_blob_ptr:                            ; no firmware bundle here: the caller skips the PC setup
    xor eax,eax
    ret

%include "drivers/amd_gfx12/amd_gpuvm.asm"
%include "drivers/amd_gfx12/amd_m2.inc"
%include "drivers/amd_gfx12/amd_hotswap.inc"

%if BM_REG_TLB_REQ != REG_GCVM_INV_ENG0_REQ
%error "hotswap_host.asm: BM_REG_TLB_REQ is not the TLB invalidate request register of amd_m2.inc"
%endif

bm_test_main:
    sub rsp,8
    mov dword [hsbm_result],-2
    call amd_m2_init
    mov eax,[hsbm_result]
    add rsp,8
    ret

; bm_ring_flood(edi=packets, esi=kick interval) -> eax = packets appended before the first refusal
; Packet k: WRITE_DATA of 1 + (k % 7) dwords (or of bm_flood_data dwords, when that is set) to the
; M2 WRITE_DATA page, every data dword = BM_FLOOD_MARK | sequence number, so the device model can
; tell that each packet ran once, in order and unchanged.
%define BM_FLOOD_MARK   0x5EC00000
%define BM_FLOOD_MAX    60                  ; data dwords: with the 4 header dwords one 64-dword packet
bm_ring_flood:
    push rbx
    push r12
    push r13
    push r14
    sub rsp,264                             ; one packet: 4 header dwords + up to BM_FLOOD_MAX data dwords
    mov r12d,edi
    mov r13d,esi
    xor ebx,ebx
.next:
    cmp ebx,r12d
    jae .done
    mov eax,[bm_flood_seq]
    xor edx,edx
    mov ecx,7
    div ecx
    lea r14d,[rdx+1]                        ; data dwords of this packet
    mov eax,[bm_flood_data]
    test eax,eax
    jz .sized
    mov r14d,BM_FLOOD_MAX
    cmp eax,r14d
    cmovb r14d,eax
.sized:
    lea eax,[r14+2]                         ; PACKET3 count = body dwords - 1 = (3 + data) - 1
    shl eax,16
    or eax,0xC0003700
    mov [rsp],eax
    mov dword [rsp+4],((5 << 8) | (1 << 20)) ; destination memory, confirm the write
    mov rax,[amd_fb_start]
    add rax,M2_VRAM_WDATA_OFF
    mov [rsp+8],eax
    shr rax,32
    mov [rsp+12],eax
    mov eax,[bm_flood_seq]
    or eax,BM_FLOOD_MARK
    xor ecx,ecx
.data:
    mov [rsp+16+rcx*4],eax
    inc ecx
    cmp ecx,r14d
    jb .data
    mov rsi,rsp
    lea ecx,[r14+4]
    call amd_m2_ring_append
    test eax,eax
    jnz .done                               ; refused: the ring is full and the GPU does not consume it
    inc dword [bm_flood_seq]
    inc ebx
    test r13d,r13d
    jz .next
    mov eax,ebx
    xor edx,edx
    div r13d
    test edx,edx
    jnz .next
    call amd_m2_ring_kick
    jmp .next
.done:
    mov eax,ebx
    add rsp,264
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

bm_ring_sync:
    sub rsp,8
    mov edi,3000
    call amd_m2_fence_kick_wait
    add rsp,8
    ret

; bm_hs_flood(edi=dispatches) -> eax = dispatches queued before the first refusal
bm_hs_flood:
    push rbx
    push r12
    sub rsp,8
    mov r12d,edi
    xor ebx,ebx
.next:
    cmp ebx,r12d
    jae .done
    lea rdi,[ht_ctx]
    mov esi,HT_SLOT
    mov rdx,[ht_kernarg_gpu]
    mov ecx,1                               ; one element: one workgroup
    mov r8d,HS_BAR_DEFAULT
    xor r9d,r9d
    call hs_enqueue
    mov [bm_hs_status],rax
    test rax,rax
    jnz .done
    inc ebx
    jmp .next
.done:
    mov eax,ebx
    add rsp,8
    pop r12
    pop rbx
    ret

bm_hs_sync:
    sub rsp,8
    lea rdi,[ht_ctx]
    call hs_sync
    add rsp,8
    ret

section .bss align=64
global gpu_bar0, gpu_bar1, amd_fb_start, bm_gc_regs, bm_hs_status, amd_m2_wptr, amd_m2_rfloor, bm_flood_data
    HSBM_BSS
gpu_bar0:           resq 1
gpu_bar1:           resq 1
amd_fb_start:       resq 1
bm_hs_status:       resq 1
bm_flood_seq:       resd 1
bm_flood_data:      resd 1                  ; 0, or the data dwords of every flood packet
                    resd 1
; the M2 queue state of efi/state.inc
amd_m2_wptr:        resq 1
amd_m2_fence_seq:   resq 1
amd_m2_pkt_buf:     resd 64
amd_m2_rfloor:      resq 1
amd_m2_mark_seq:    resq 1
amd_m2_mark_wptr:   resq 1
amd_m2_force_seq:   resq 1
amd_m2_force_wptr:  resq 1
amd_m2_ring_dead:   resd 1
                    resd 1
bm_gc_regs:         resd 2 * 0x10000        ; GC registers, [segment][dword offset]
