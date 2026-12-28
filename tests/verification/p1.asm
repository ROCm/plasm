; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; Stop before the P1 diagnostic can wait for a marker it failed to queue.
section .text
global __wrap_kfd_init, __wrap_kfd_queue_create, __wrap_kfd_emit_raw, __wrap_kfd_kick
__wrap_kfd_init:
__wrap_kfd_queue_create:
    xor eax,eax
    ret
__wrap_kfd_emit_raw:
    mov rax,-1
    ret
__wrap_kfd_kick:
    ud2
