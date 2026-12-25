; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Two-device fixture for recorded AQL replay. The short cases use slots
; 0 and 1 one lap into each queue. LONG exercises a full lap and one tail.
%ifdef STAMP
    %define RESERVE_TEST
%elifdef BARRIER
    %define RESERVE_TEST
%endif
%ifdef RESERVE_TEST
    %imacro pause 0
        mov ecx,1                       ; expire the wait on this iteration
%ifdef PROGRESS
        mov qword [queues+AMD_Q_READ_DISP_ID],17
%endif
        pause
    %endmacro
%elifdef STALL
    ; The second reserve stalls. Inject an impossible read position at PAUSE.
    %imacro pause 0
        mov qword [queues+AMD_Q_READ_DISP_ID],MGPU_AQL_RING_PKTS+2
        pause
    %endmacro
%elifdef LONG
    ; Consume exactly the prefix that the slow reservation path published.
    %imacro pause 0
        push rax
        mov rax,[queues+AMD_Q_WRITE_DISP_ID]
        mov [queues+AMD_Q_READ_DISP_ID],rax
        pop rax
        pause
    %endmacro
%endif
%include "kfd_mgpu.asm"
section .data
align 64
packets:
%assign i 0
%rep 128
    db i
%assign i i+1
%endrep
%ifdef LONG
    times (MGPU_AQL_RING_PKTS-2)*64 db 0x42
    times 64 db 0x77
%endif
; A third, valid but empty recording leaves the device-count guard as
; the only reason for preflight to refuse three devices on two queues.
buffers: dq packets,packets,packets
counts: dd FIRST,SECOND,0

outbuf:
rings: times 256 db 0xcc
published: times 2 dq MGPU_AQL_RING_PKTS-1
bells: times 2 dq MGPU_AQL_RING_PKTS-2
written: times 2 dq 0
queued: times 2 dd 0
fatal: dd 0
sync: dd 0
%ifdef STAMP
stamp_used: dd -1
stamp_lost: dd -1
stamp_value: dq -1
%elifdef BARRIER
carry: db 0xff
signal_va: dq signal
done_va: dq done
%endif
outend:
%ifdef BARRIER
align 64
signal: times 8 dq 0
done: times 8 dq 0
%endif

section .bss
%ifdef LONG
long_ring: resb MGPU_AQL_RING_PKTS*64
%endif
queues: resb 2*256
profile_out: resb 4096

section .text
global _start
_start:
    mov dword [g_n_gpus],2
%assign i 0
%rep 2
    lea rax,[rings+i*128]
    mov [g_gpus+i*GpuCtx_size+GpuCtx.va_ring],rax
    lea rax,[queues+i*256]
    mov qword [rax+AMD_Q_READ_DISP_ID],READ
    mov qword [rax+AMD_Q_WRITE_DISP_ID],MGPU_AQL_RING_PKTS-1
    mov [g_gpus+i*GpuCtx_size+GpuCtx.va_ptrs],rax
    lea rax,[bells+i*8]
    mov [g_gpus+i*GpuCtx_size+GpuCtx.doorbell_ptr],rax
    mov qword [g_gpus+i*GpuCtx_size+GpuCtx.wptr_val],MGPU_AQL_RING_PKTS
    mov qword [g_gpus+i*GpuCtx_size+GpuCtx.last_kick_wptr],MGPU_AQL_RING_PKTS-1
%assign i i+1
%endrep

%ifdef LONG
    lea rax,[long_ring]
    mov [g_gpus+GpuCtx.va_ring],rax
%endif
%ifdef NULL_BUFFER
    mov qword [buffers+8*NULL_BUFFER],0
%endif
%ifdef PROFILE
    lea rax,[profile_out]
    mov [pp_out],rax
    mov dword [g_prof_on],1
%endif
%ifdef RESERVE_TEST
    mov qword [g_gpus+GpuCtx.rd_cache],CACHED
%ifdef STICKY
    mov dword [g_mgpu_fatal],1
%endif
    xor edi,edi
%ifdef STAMP
    lea rbp,[g_gpus]
    lea rax,[stamp_value]
    mov [g_stamp_vals],rax
    mov qword [g_stamp_desc],0x4000
    mov qword [g_stamp_ka],0x5000
    mov esi,0x6000
    mov ecx,256
    mov r8d,64
    call mgpu_stamp_emit
    mov eax,[g_stamp_n]
    mov [stamp_used],eax
    mov eax,[g_stamp_drops]
    mov [stamp_lost],eax
%else
    lea rsi,[signal]
    lea rdx,[done]
    call BARRIER
    setc [carry]                         ; before any test or stack adjustment
%endif
%elifdef DIRECT
    mov edi,DIRECT
    mov rsi,[buffers]
    mov edx,FIRST
    call kfd_mgpu_enqueue_ib
%else
    lea rdi,[buffers]
    lea rsi,[counts]
%ifdef NULL_ARRAY
    xor NULL_ARRAY,NULL_ARRAY
%endif
    mov edx,DEVICES
    mov ecx,HEAD
    call kfd_mgpu_enqueue_ib_all_split
%endif

    mov eax,[g_mgpu_fatal]
    mov [fatal],eax
    test eax,eax
    jz .report
    call kfd_mgpu_sync_all
    mov [sync],eax
.report:
%assign i 0
%rep 2
    mov rax,[queues+i*256+AMD_Q_WRITE_DISP_ID]
    mov [published+i*8],rax
    mov rax,[g_gpus+i*GpuCtx_size+GpuCtx.wptr_val]
    mov [written+i*8],rax
    mov eax,[g_gpus+i*GpuCtx_size+GpuCtx.queued_disps]
    mov [queued+i*4],eax
%assign i i+1
%endrep
%ifdef LONG
    lea rsi,[long_ring]
    lea rdi,[rings]
    mov ecx,16
    rep movsq
%endif
    mov edx,outend-outbuf
    lea rsi,[outbuf]
    mov edi,1
    mov eax,1
    syscall
    xor edi,edi
    mov eax,60
    syscall
