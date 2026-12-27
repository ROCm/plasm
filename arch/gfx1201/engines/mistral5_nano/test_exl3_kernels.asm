; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/test_exl3_kernels.asm - Pure Zero-Libc Live-GPU Kernel Runner
;
; Reads build_ktest/ktest_plan.bin, uploads input payload to large-BAR VRAM
; (KFD_ALLOC_VRAM_PUBLIC, 768 MiB), runs every scheduled kernel (correctness +
; timed back-to-back VRAM benchmark loop), and writes build_ktest/ktest_out.bin.
;
; Plan binary format (build_ktest/ktest_plan.bin):
;   +0x00: u64 vram_in_bytes    (bytes of payload at end of header+cmds+dumps)
;   +0x08: u32 n_cmds           (number of 128-byte Cmd entries)
;   +0x0C: u32 n_dumps          (number of 16-byte Dump entries)
;   +0x10: Cmd[n_cmds]          (128B each)
;          +0x00: u32 kernel_id (0..6)
;          +0x04: u32 grid_x
;          +0x08: u32 block_x
;          +0x0C: u32 lds_bytes
;          +0x10: u32 bench_iters (0 = correctness only; >0 = 2 warmup + N timed)
;          +0x14: u32 ptr_mask  (bit i => kernarg qword i gets +vram_base; ~0ULL => NULL)
;          +0x18: u64 reserved
;          +0x20: u8  kernarg[96]
;   Dump[n_dumps]               (16B each: u64 vram_off, u64 byte_len)
;   u8 payload[vram_in_bytes]   (copied to vram_base + 0)
;
; Output binary format (build_ktest/ktest_out.bin):
;   u64 timings_ns[n_cmds]      (total ns over bench_iters, or 0 if bench_iters==0)
;   concatenated VRAM dump slices for Dump[0..n_dumps-1]
; ============================================================================
bits 64
default rel

%include "kfd_consts.inc"

extern kfd_init, kfd_alloc, kfd_dispatch, kfd_sync, kfd_fini
%define kfd_enqueue kfd_enqueue_checked
extern kfd_enqueue
extern kfd_print_str, kfd_print_hex64

%define VRAM_ARENA_SZ   0x30000000      ; 768 MiB VRAM (fits 408 MiB TP2 lm_head + all test tensors)
%define GTT_ARENA_SZ    0x00100000      ; 1 MiB GTT_EXEC for kernels & kernargs
%define KERN_STRIDE     0x4000          ; 16 KiB slot per kernel in GTT_EXEC
%define KERNARG_OFF     0x40000         ; kernarg buffer in GTT_EXEC
%define CMD_SZ          128
%define MAX_CMDS        64
%define MAX_DUMPS       64

section .rodata
p_plan:     db 'build_ktest/ktest_plan.bin',0
p_out:      db 'build_ktest/ktest_out.bin',0
m_err_init: db 'kfd_init failed: 0x',0
m_err_vram: db 'kfd_alloc VRAM failed',10,0
m_err_gtt:  db 'kfd_alloc GTT failed',10,0
m_err_plan: db 'invalid kernel test plan',10,0
m_err_open: db 'open plan failed',10,0
m_err_disp: db 'kfd_dispatch failed/timeout',10,0
m_nl:       db 10,0

%macro KBIN 2
align 256
%1: incbin %2
%1_SZ equ ($ - %1)
%endmacro

KBIN bk_k12,        "build_ktest/k_m5_exl3_k12.bin"
KBIN bk_k12_crelu2, "build_ktest/k_m5_exl3_k12_crelu2.bin"
KBIN bk_moe_w1,     "build_ktest/k_m5_moe_w1_k6.bin"
KBIN bk_moe_w2,     "build_ktest/k_m5_moe_w2_k7.bin"
KBIN bk_lmhead,     "build_ktest/k_m5_i8w32_lmhead.bin"
KBIN bk_argmax,     "build_ktest/k_m5_lmhead_argmax_reduce.bin"
KBIN bk_bf16,       "build_ktest/k_m5_bf16_gemv.bin"

section .bss
align 16
g_vram:     resq 1
g_gtt:      resq 1
g_plan_fd:  resd 1
g_out_fd:   resd 1
g_vram_in:  resq 1
g_n_cmds:   resd 1
g_n_dumps:  resd 1
g_cmds:     resb MAX_CMDS * CMD_SZ
g_dumps:    resb MAX_DUMPS * 16
g_timings:  resq MAX_CMDS
ts0:        resq 2
ts1:        resq 2
g_io_buf:   resb 1048576        ; 1 MiB streaming IO buffer

section .text
global _start

; read_exact(edi=fd, rsi=buf, rdx=len)
read_exact:
    push rbx
    push r12
    push r13
    mov ebx,edi
    mov r12,rsi
    mov r13,rdx
.lp:
    test r13,r13
    jz .ok
    mov edi,ebx
    mov rsi,r12
    mov rdx,r13
    mov eax,SYS_read
    syscall
    test rax,rax
    jle .fail
    add r12,rax
    sub r13,rax
    jmp .lp
.fail:
    mov edi,2
    mov eax,SYS_exit
    syscall
.ok:
    pop r13
    pop r12
    pop rbx
    ret

; write_exact(edi=fd, rsi=buf, rdx=len)
write_exact:
    push rbx
    push r12
    push r13
    mov ebx,edi
    mov r12,rsi
    mov r13,rdx
.lp:
    test r13,r13
    jz .ok
    mov edi,ebx
    mov rsi,r12
    mov rdx,r13
    mov eax,SYS_write
    syscall
    test rax,rax
    jle .fail
    add r12,rax
    sub r13,rax
    jmp .lp
.fail:
    mov edi,3
    mov eax,SYS_exit
    syscall
.ok:
    pop r13
    pop r12
    pop rbx
    ret

_start:
    call kfd_init
    test rax,rax
    jns .init_ok
    push rax
    lea rdi,[m_err_init]
    call kfd_print_str
    pop rdi
    call kfd_print_hex64
    lea rdi,[m_nl]
    call kfd_print_str
    mov edi,1
    mov eax,SYS_exit
    syscall
.init_ok:

    mov rdi,GTT_ARENA_SZ
    mov rsi,KFD_ALLOC_GTT_EXEC
    call kfd_alloc
    test rax,rax
    jnz .gtt_ok
    lea rdi,[m_err_gtt]
    call kfd_print_str
    mov edi,1
    mov eax,SYS_exit
    syscall
.gtt_ok:
    mov [g_gtt],rax
    mov rbx,rax

    ; Copy 7 kernels into GTT_EXEC at id * KERN_STRIDE
%macro CPK 2
    lea rdi,[rbx + (%1)*KERN_STRIDE]
    lea rsi,[%2]
    mov ecx,%2_SZ
    rep movsb
%endmacro
    CPK 0, bk_k12
    CPK 1, bk_k12_crelu2
    CPK 2, bk_moe_w1
    CPK 3, bk_moe_w2
    CPK 4, bk_lmhead
    CPK 5, bk_argmax
    CPK 6, bk_bf16

    mov rdi,VRAM_ARENA_SZ
    mov rsi,KFD_ALLOC_VRAM_PUBLIC
    call kfd_alloc
    test rax,rax
    jnz .vram_ok
    lea rdi,[m_err_vram]
    call kfd_print_str
    mov edi,1
    mov eax,SYS_exit
    syscall
.vram_ok:
    mov [g_vram],rax

    ; Open plan file
    mov edi,AT_FDCWD
    lea rsi,[p_plan]
    mov edx,O_RDONLY
    xor r10d,r10d
    mov eax,SYS_openat
    syscall
    test rax,rax
    jns .open_ok
    lea rdi,[m_err_open]
    call kfd_print_str
    mov edi,1
    mov eax,SYS_exit
    syscall
.open_ok:
    mov [g_plan_fd],eax

    ; Read 16-byte header
    mov edi,eax
    lea rsi,[g_vram_in]
    mov edx,16
    call read_exact
    cmp dword [g_n_cmds],MAX_CMDS
    ja .bad_plan
    cmp dword [g_n_dumps],MAX_DUMPS
    ja .bad_plan
    cmp qword [g_vram_in],VRAM_ARENA_SZ
    ja .bad_plan

    ; Read Cmd[n_cmds]
    mov edi,[g_plan_fd]
    lea rsi,[g_cmds]
    mov edx,[g_n_cmds]
    shl rdx,7                   ; * 128
    call read_exact

    ; Read Dump[n_dumps]
    mov edi,[g_plan_fd]
    lea rsi,[g_dumps]
    mov edx,[g_n_dumps]
    shl rdx,4                   ; * 16
    call read_exact

    lea rsi,[g_dumps]
    mov ecx,[g_n_dumps]
.check_dump:
    test ecx,ecx
    jz .checked_dumps
    mov eax,VRAM_ARENA_SZ
    sub rax,[rsi]
    jb .bad_plan
    cmp [rsi+8],rax
    ja .bad_plan
    add rsi,16
    dec ecx
    jmp .check_dump
.checked_dumps:

    ; Stream payload into VRAM in 1 MiB chunks
    mov r12,[g_vram]            ; dst in VRAM
    mov r13,[g_vram_in]         ; remaining bytes
.load_vram:
    test r13,r13
    jz .load_done
    mov r14,1048576
    cmp r13,r14
    cmovb r14,r13
    mov edi,[g_plan_fd]
    lea rsi,[g_io_buf]
    mov rdx,r14
    call read_exact
    mov rdi,r12
    lea rsi,[g_io_buf]
    mov rcx,r14
    shr rcx,3
    rep movsq
    mov rcx,r14
    and rcx,7
    rep movsb
    add r12,r14
    sub r13,r14
    jmp .load_vram
.load_done:
    mov edi,[g_plan_fd]
    mov eax,SYS_close
    syscall

    ; Execute every command
    xor r12d,r12d               ; cmd_idx
.cmd_loop:
    cmp r12d,[g_n_cmds]
    jae .cmds_done

    mov rax,r12
    shl rax,7
    lea r13,[g_cmds + rax]      ; r13 = &Cmd[cmd_idx]

    ; Relocate 96-byte kernarg into GTT_EXEC + KERNARG_OFF
    mov r14,[g_gtt]
    add r14,KERNARG_OFF
    mov r15,[g_vram]
    mov ebx,[r13 + 0x14]        ; ptr_mask
    xor ecx,ecx                 ; qword slot 0..11
.reloc_lp:
    mov rax,[r13 + 0x20 + rcx*8]
    bt ebx,ecx
    jnc .reloc_store
    cmp rax,-1
    jne .reloc_add
    xor eax,eax
    jmp .reloc_store
.reloc_add:
    cmp rax,VRAM_ARENA_SZ
    jae .bad_plan
    add rax,r15
.reloc_store:
    mov [r14 + rcx*8],rax
    inc ecx
    cmp ecx,12
    jb .reloc_lp

    ; Compute kernel_desc_va in rbp
    mov eax,[r13 + 0x00]        ; kernel_id
    cmp eax,7
    jae .bad_plan
    shl eax,14                  ; * KERN_STRIDE (0x4000)
    mov rbp,[g_gtt]
    add rbp,rax

    ; 1. Correctness dispatch (blocking SYS)
    mov rdi,rbp
    mov rsi,r14
    mov edx,[r13 + 0x04]        ; grid_x
    mov ecx,[r13 + 0x08]        ; block_x
    mov r8d,[r13 + 0x0C]        ; lds_bytes
    call kfd_dispatch
    test rax,rax
    js .disp_err

    ; 2. Optional benchmark loop
    mov ebx,[r13 + 0x10]        ; bench_iters
    mov qword [g_timings + r12*8], 0
    test ebx,ebx
    jz .cmd_next

    ; 2 warmup dispatches + sync
    mov rdi,rbp
    mov rsi,r14
    mov edx,[r13 + 0x04]
    mov ecx,[r13 + 0x08]
    mov r8d,[r13 + 0x0C]
    mov r9d,1
    call kfd_enqueue
    mov rdi,rbp
    mov rsi,r14
    mov edx,[r13 + 0x04]
    mov ecx,[r13 + 0x08]
    mov r8d,[r13 + 0x0C]
    mov r9d,1
    call kfd_enqueue
    call kfd_sync
    test rax,rax
    js .disp_err

    ; t0 = clock_gettime(CLOCK_MONOTONIC)
    mov edi,CLOCK_MONOTONIC
    lea rsi,[ts0]
    mov eax,SYS_clock_gettime
    syscall

    mov ecx,ebx
.bench_lp:
    push rcx
    mov rdi,rbp
    mov rsi,r14
    mov edx,[r13 + 0x04]
    mov ecx,[r13 + 0x08]
    mov r8d,[r13 + 0x0C]
    mov r9d,1
    call kfd_enqueue
    pop rcx
    dec ecx
    jnz .bench_lp
    call kfd_sync
    test rax,rax
    js .disp_err

    ; t1 = clock_gettime(CLOCK_MONOTONIC)
    mov edi,CLOCK_MONOTONIC
    lea rsi,[ts1]
    mov eax,SYS_clock_gettime
    syscall

    mov rax,[ts1]
    sub rax,[ts0]
    imul rax,rax,1000000000
    add rax,[ts1 + 8]
    sub rax,[ts0 + 8]
    mov [g_timings + r12*8], rax

.cmd_next:
    inc r12d
    jmp .cmd_loop

.cmds_done:
    ; Write output file: timings + VRAM dumps
    mov edi,AT_FDCWD
    lea rsi,[p_out]
    mov edx,(1 | 0o100 | 0o1000) ; O_WRONLY | O_CREAT | O_TRUNC
    mov r10d,0o644
    mov eax,SYS_openat
    syscall
    mov [g_out_fd],eax

    mov edi,eax
    lea rsi,[g_timings]
    mov edx,[g_n_cmds]
    shl rdx,3
    call write_exact

    xor r12d,r12d
.dump_lp:
    cmp r12d,[g_n_dumps]
    jae .dumps_done
    mov rax,r12
    shl rax,4
    mov r13,[g_dumps + rax + 0] ; vram_off
    add r13,[g_vram]
    mov r14,[g_dumps + rax + 8] ; byte_len
.dump_chunk:
    test r14,r14
    jz .dump_next
    mov r15,1048576
    cmp r14,r15
    cmovb r15,r14
    lea rdi,[g_io_buf]
    mov rsi,r13
    mov rcx,r15
    shr rcx,3
    rep movsq
    mov rcx,r15
    and rcx,7
    rep movsb
    mov edi,[g_out_fd]
    lea rsi,[g_io_buf]
    mov rdx,r15
    call write_exact
    add r13,r15
    sub r14,r15
    jmp .dump_chunk
.dump_next:
    inc r12d
    jmp .dump_lp

.dumps_done:
    mov edi,[g_out_fd]
    mov eax,SYS_close
    syscall

    call kfd_fini
    xor edi,edi
    mov eax,SYS_exit
    syscall

.disp_err:
    lea rdi,[m_err_disp]
    call kfd_print_str
    mov edi,4
    mov eax,SYS_exit
    syscall

.bad_plan:
    lea rdi,[m_err_plan]
    call kfd_print_str
    mov edi,2
    mov eax,SYS_exit
    syscall
