; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; arch/gfx950/runtime/baremetal.inc - kfd.asm without a GPU driver (-DBAREMETAL)
;
; The program runs under baremetal/drivers/amd_gfx950/run950, which has started the GPU with one
; AQL queue over all 8 XCCs. run950 passes the BAR files as descriptors BM_FD.. (resource0,
; resource0_wc, resource2, resource5) and a parameter page in VRAM (struc BmParam).
; GTT allocations come from the uncached heap (MTYPE UC), VRAM allocations from the data heap
; (MTYPE RW, as KFD maps local VRAM). Both are mapped at their GPU addresses.
;   kfd_half_bytes() -> rax: 0, or with the memory in NPS2 mode the distance in the data heap from one
;                       half of the memory to the other: pieces of this size alternate, the first
;                       is near XCC 0..3. The data heap is then MTYPE NC.
; ============================================================================
%define BM_FD           100
%define BM_PARAM_OFF    0x20000F000             ; VRAM offset 8 GiB + 0xF000

struc BmParam
    .magic:     resq 1
    .uc_va:     resq 1                          ; uncached heap: address, VRAM offset, bytes
    .uc_off:    resq 1
    .uc_bytes:  resq 1
    .data_va:   resq 1                          ; data heap
    .data_off:  resq 1
    .data_bytes:resq 1
    .ring:      resq 1
    .queue:     resq 1                          ; amd_queue_t
    .signal:    resq 1
    .uc_first:  resq 1                          ; first free address of the uncached heap
    .doorbell:  resq 1                          ; byte offset in resource2
    .hdp:       resq 1                          ; HDP flush register, byte offset in resource5
    .piece:     resq 1                          ; NPS2: the data heap's pieces of this size lie at data_off
    .half_off:  resq 1                          ; and at half_off in turn; 0: one piece
endstruc

section .rodata
m_bm:           db 'KFD-GFX950: no driver, using the queue of run950',10,0

section .bss
bm_rptr_seen:   resq 1
bm_uc_cur:      resq 1
bm_uc_end:      resq 1
bm_data_cur:    resq 1
bm_data_end:    resq 1
bm_piece:       resq 1

global kfd_half_bytes

section .text
kfd_half_bytes:
    mov rax,[bm_piece]
    ret

; bm_map(rdi = va or 0, rsi = bytes, edx = BAR 0..3, r9 = offset) -> rax = address, CF = 1 on failure
bm_map:
    lea r8d,[rdx+BM_FD]
    mov edx,PROT_READ | PROT_WRITE
    mov r10d,MAP_SHARED
    test rdi,rdi
    jz .go
    mov r10d,MAP_SHARED | MAP_FIXED
.go:
    mov eax,SYS_mmap
    syscall
    cmp rax,-4096
    cmc
    ret

; kfd_init: 0, or -20 no parameter page, -21 a mapping failed, -22 the queue does not answer
bm_init:
    push rbx
    push r12
    push r13
    xor edi,edi
    mov esi,4096
    xor edx,edx
    mov r9,BM_PARAM_OFF
    call bm_map
    mov ebx,-20
    jc .fail
    mov r12,rax                                 ; r12 = parameter page
    mov rax,'PLSBM950'
    cmp [r12+BmParam.magic],rax
    jne .fail
    mov ebx,-21
    mov rdi,[r12+BmParam.uc_va]
    mov rsi,[r12+BmParam.uc_bytes]
    mov edx,1
    mov r9,[r12+BmParam.uc_off]
    call bm_map
    jc .fail
    mov rax,[r12+BmParam.piece]
    mov [bm_piece],rax
    xor r13d,r13d                               ; r13 = offset in the data heap
.data:
    mov rsi,[r12+BmParam.data_bytes]
    sub rsi,r13
    jbe .data_done
    mov r9,[r12+BmParam.data_off]
    mov rcx,[bm_piece]
    test rcx,rcx
    jz .map_data
    cmp rsi,rcx
    cmova rsi,rcx
    mov rax,r13                                 ; piece n: n / 2 pieces behind the start of half n % 2
    xor edx,edx
    div rcx
    shr rax,1
    cmovc r9,[r12+BmParam.half_off]
    imul rax,rcx
    add r9,rax
.map_data:
    mov rdi,[r12+BmParam.data_va]
    add rdi,r13
    add r13,rsi
    mov edx,1
    call bm_map
    jnc .data
    jmp .fail
.data_done:
    xor edi,edi
    mov esi,4096
    mov edx,2
    xor r9d,r9d
    call bm_map
    jc .fail
    add rax,[r12+BmParam.doorbell]
    mov [doorbell_ptr],rax
    xor edi,edi
    mov esi,4096
    mov edx,3
    mov r9,[r12+BmParam.hdp]
    and r9,-4096
    call bm_map
    jc .fail
    mov ecx,[r12+BmParam.hdp]
    and ecx,4095
    add rax,rcx
    mov [kfd_hdp_ptr],rax

    mov rax,[r12+BmParam.ring]
    mov [va_ring],rax
    mov rax,[r12+BmParam.signal]
    mov [va_sig],rax
    mov rax,[r12+BmParam.uc_first]
    mov [bm_uc_cur],rax
    mov rax,[r12+BmParam.uc_va]
    add rax,[r12+BmParam.uc_bytes]
    mov [bm_uc_end],rax
    mov rax,[r12+BmParam.data_va]
    mov [bm_data_cur],rax
    add rax,[r12+BmParam.data_bytes]
    mov [bm_data_end],rax
    mov rax,[r12+BmParam.queue]
    mov [va_ptrs],rax
    mov rcx,[rax+AQ_WRITE_DISPATCH_ID]          ; continue behind the packets of earlier programs
    mov [wptr_val],rcx
    mov rcx,[rax+AQ_READ_DISPATCH_ID]
    mov [bm_rptr_seen],rcx
    mov dword [queued_disps],0
    lea rdi,[m_bm]
    call kfd_print_str

    ; Every program uses the same addresses in VMID 0, so the code and arguments of the one before
    ; have to leave the caches: a PM4 ACQUIRE_MEM in an AQL vendor packet, see
    ; GpuAgent::InvalidateCodeCaches in ROCr (amd_gpu_agent.cpp).
    mov rbx,[va_sig]
    add rbx,0x800                               ; the indirect buffer
    mov dword [rbx+0],0xC0055800                ; ACQUIRE_MEM
    mov dword [rbx+4],0x28C40000                ; SH_ICACHE | SH_KCACHE | TC | TCL1 | TC_WB actions
    mov dword [rbx+8],0xFFFFFFFF
    mov dword [rbx+12],0x00FFFFFF
    mov dword [rbx+16],0
    mov dword [rbx+20],0
    mov dword [rbx+24],0x0000000A
    mov r10,[wptr_val]
    mov eax,r10d
    and eax,KFD_RING_MASK
    shl eax,6
    add rax,[va_ring]
    mov dword [rax+0x04],0xC0023F00             ; INDIRECT_BUFFER
    mov [rax+0x08],rbx
    mov dword [rax+0x10],0x00800007             ; 7 dwords, valid
    mov dword [rax+0x14],0x0000000A
    mov qword [rax+0x18],0
    mov qword [rax+0x20],0
    mov qword [rax+0x28],0
    mov qword [rax+0x30],0
    mov qword [rax+0x38],0
    sfence
    mov dword [rax+0x00],0x00011500             ; vendor packet, barrier bit, system fences
    inc r10
    mov [wptr_val],r10
    call kfd_sync
    test rax,rax
    mov ebx,-22
    jnz .fail
    xor ebx,ebx
.fail:
    movsxd rax,ebx
    pop r13
    pop r12
    pop rbx
    ret

; kfd_alloc: 64 KiB granules, so that consecutive chunks are contiguous as with KFD. Below 1 GiB the
; memory is zeroed.
bm_alloc:
    add rdi,0xFFFF
    and rdi,-0x10000
    lea r8,[bm_data_cur]
    test esi,KFD_MEM_GTT
    jz .heap
    lea r8,[bm_uc_cur]
.heap:
    mov rdx,[r8]
    lea rcx,[rdx+rdi]
    xor eax,eax
    cmp rcx,[r8+8]                              ; the heap's end
    ja .none
    mov [r8],rcx
    cmp rdi,0x40000000
    jae .done
    mov rcx,rdi
    shr rcx,3
    mov rdi,rdx
    rep stosq
    sfence
.done:
    mov rax,rdx
.none:
    xor edx,edx
    ret

; kfd_ring_room(r10 = wptr): the ring is in VRAM and a look at the CP's read index is a PCIe round
; trip, so look only when the ring could be full
bm_ring_room:
    mov r11,r10
    sub r11,[bm_rptr_seen]
    cmp r11,KFD_RING_PKTS - 64
    jb .room
    mov rax,[va_ptrs]
    mov rax,[rax+AQ_READ_DISPATCH_ID]
    mov [bm_rptr_seen],rax
    jmp bm_ring_room
.room:
    ret
