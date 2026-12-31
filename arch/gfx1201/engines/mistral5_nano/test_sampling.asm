; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

%include "main.asm"

section .bss
test_gtt: resb GTT_ARGMAX_OUT + 8

section .text
global test_sampling, __wrap_kfd_mgpu_download
__wrap_kfd_mgpu_download:
    ; The logits buffer already contains the synthetic distribution.
    xor eax, eax
    ret

test_sampling:
    mov dword [g_tp], 1
    mov dword [g_m5_globals + M5GlobalGPU.vocab_loc], M5_VOCAB
    lea rax, [test_gtt]
    mov [g_gtt], rax
    mov dword [g_samp_active], 1
    mov eax, [c_f32_one]
    mov [g_samp_temp], eax
    mov [g_samp_top_p], eax

    ; This draw lands in the last uniform bin of a 262144-token vocabulary.
    mov qword [g_rng_state], 91199
    call sample_or_argmax_tok
    cmp eax, M5_VOCAB - 1
    jne .failed

    mov dword [g_samp_top_k], 1
    mov eax, [c_f32_one]
    mov [test_gtt + GTT_ARGMAX_OUT], eax
    mov [g_logits_buf + (M5_VOCAB - 1) * 4], eax
    call sample_or_argmax_tok
    cmp eax, M5_VOCAB - 1
    jne .failed

    xor edi, edi
    jmp .exit
.failed:
    mov edi, 1
.exit:
    mov eax, SYS_exit
    syscall
