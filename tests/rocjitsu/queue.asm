; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Test executable linked without PIE for the runtimes with absolute
; relocations. Python sets up the emulated device through the interposer.
%ifdef MULTI
    %include "kfd_mgpu.asm"
    %define RING g_gpus + GpuCtx.va_ring
    %define PTRS g_gpus + GpuCtx.va_ptrs
    %define SIG g_gpus + GpuCtx.va_sig
    %define BELL g_gpus + GpuCtx.doorbell_ptr
    %define SIZE MGPU_AQL_RING_SIZE
%else
    %include "kfd.asm"
    %define RING va_ring
    %define PTRS va_ptrs
    %define SIG va_sig
    %define BELL doorbell_ptr
    %define SIZE KFD_RING_SIZE
%endif

section .text
global bind_queue, ring_size, main
extern Py_BytesMain
main:
    jmp Py_BytesMain wrt ..plt

ring_size:
    mov eax,SIZE
    ret

bind_queue:
%ifmacro KFD_ENSURE_QUEUE 0
    mov dword [q_state],2
%endif
%ifdef MULTI
    mov dword [g_n_gpus],1
%endif
    mov [RING],rdi
    mov [PTRS],rsi
    mov [SIG],rdx
    mov [BELL],rcx
%ifdef PM4
    push rbx
    %include "setup.inc"
    pop rbx
%endif
    ret
