; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/test_nonlin_kernels.asm — Live 2x R9700 (gfx1201) unit test
;   & microbenchmark driver for all 8 Mistral 5 Nano non-linear & AR kernels.
;
; Uses kfd_mgpu.asm (PLASM_KFD_NODES=1,2):
;   - Replicates all 8 verified .bin kernels to executable VRAM on both GPUs.
;   - Runs single-GPU kernels on GPU 0 (in VRAM) and multi-GPU Lamport AR
;     kernels (k_m5_ar_pair, k_m5_ar_wide_write) across GPUs 0 & 1 simultaneously
;   - Measures 100-iteration warm average latency (CLOCK_MONOTONIC) per kernel.
;   - Writes build_nonlin/nonlin_out.bin for exact NumPy/FP32 verification.
; ============================================================================
bits 64
default rel
%include "kfd_consts.inc"

extern kfd_mgpu_init, kfd_mgpu_count, kfd_mgpu_fini
extern kfd_mgpu_alloc_vram, kfd_mgpu_alloc_shared
extern kfd_mgpu_upload, kfd_mgpu_download, kfd_mgpu_load_code
extern kfd_mgpu_enqueue, kfd_mgpu_enqueue_sys, kfd_mgpu_sync, kfd_mgpu_sync_all

%define SYS_clock_gettime   228
%ifndef SYS_exit_group
%define SYS_exit_group      231
%endif
%ifndef O_WRONLY
%define O_WRONLY            1
%endif
%ifndef O_CREAT
%define O_CREAT             64
%endif
%ifndef O_TRUNC
%define O_TRUNC             512
%endif
%define CLOCK_MONOTONIC     1
%define IN_SIZE             0x13A0000
%define OUT_SIZE            0x540000
%define VRAM_SIZE           0x3000000           ; 48 MiB per GPU
%define VRAM_IN_OFF         0x0000000
%define VRAM_OUT_OFF        0x1400000
%define VRAM_SCR_OFF        0x1A00000           ; scratch (KV cache, conv copy, DSA arena, etc.)

%define GTT_KA0_OFF         0x000000            ; kernargs GPU 0 (64 KiB)
%define GTT_KA1_OFF         0x010000            ; kernargs GPU 1 (64 KiB)
%define GTT_INBOX0_OFF      0x020000            ; GPU 0 Lamport inbox (256 KiB, init -0.0f)
%define GTT_INBOX1_OFF      0x060000            ; GPU 1 Lamport inbox (256 KiB, init -0.0f)
%define GTT_STATUS_OFF      0x0A0000            ; Lamport status (256 B, init 0)

; Input offsets
%define IN_WR_STREAMS       0x000000
%define IN_WR_READ_LOGIT    0x012000
%define IN_WR_NORM_W        0x012100
%define IN_WR_WRITE_LOGIT   0x014000
%define IN_WR_RET_LOGIT     0x014100
%define IN_WR_UPD           0x015000
%define IN_AR_PART0         0x020000
%define IN_AR_PART1         0x024000
%define IN_AR_ACC           0x028000
%define IN_ARWW_STREAMS     0x030000
%define IN_GDP_Q            0x040000
%define IN_GDP_K            0x046000
%define IN_GDP_V            0x058000
%define IN_GDP_GATE         0x061000
%define IN_GDP_DECAY        0x064000
%define IN_GDP_BETA         0x064100
%define IN_GDP_QW           0x065000
%define IN_GDP_KW           0x068000
%define IN_GDP_VW           0x071000
%define IN_GDP_QST          0x076000
%define IN_GDP_KST          0x07B000
%define IN_GDP_VST          0x089000
%define IN_GDP_ALOG         0x090000
%define IN_GDP_DTB          0x090100
%define IN_GDP_ONORM        0x090200
%define IN_GDP_SMAT         0x091000
%define IN_DSA_K            0x100000
%define IN_DSA_V            0x100400
%define IN_DSA_KIDX         0x100800
%define IN_DSA_KIDX_W       0x100A00
%define IN_DSA_KIDX_B       0x100B00
%define IN_DSA_QIN          0x101000
%define IN_DSA_QLN_W        0x104000
%define IN_DSA_QLN_B        0x106000
%define IN_MQA_QIDX         0x110000
%define IN_MQA_WIDX         0x110800
%define IN_MQA_Q            0x111000
%define IN_MQA_KIDX_C       0x114000
%define IN_MQA_KIDX_S       0x172000
%define IN_MQA_K_C          0x175000
%define IN_MQA_K_S          0x231000
%define IN_MQA_V_C          0x234000
%define IN_MQA_V_S          0x2F0000
%define IN_RT_LOGITS        0x300000
%define IN_RT_BIASES        0x304000
%define IN_DSA_MID_QIDX     0x310000
%define IN_DSA_MID_WIDX     0x312000
%define IN_DSA_BIG_QIDX     0x313000
%define IN_DSA_BIG_WIDX     0x315000
%define IN_DSA_BIG_KIDX_C   0x316000
%define IN_DSA_BIG_KIDX_S   0x1318000

%define DSA_MID_S           9013
%define DSA_MID_STRIDE      0x8D00              ; align256(9013 * 4)
%define DSA_BIG_S           131109
%define DSA_BIG_STRIDE      0x80100             ; align256(131109 * 4)

; Output offsets (relative to VRAM_OUT_OFF)
%define OUT_WR_F32          0x000000
%define OUT_WR_BF16         0x006000
%define OUT_WR_STREAMS      0x009000
%define OUT_AR_TP1          0x01B000
%define OUT_AR_TP2_G0       0x01F000
%define OUT_AR_TP2_G1       0x023000
%define OUT_AR_ACC          0x027000
%define OUT_ARWW_S0         0x02A000
%define OUT_ARWW_S1         0x033000
%define OUT_ARWW_EX0        0x03C000
%define OUT_ARWW_EX1        0x03D000
%define OUT_AR_STATUS       0x03E000
%define OUT_GDP_Y           0x040000
%define OUT_GDP_SMAT        0x043000
%define OUT_GDP_QST         0x0A3000
%define OUT_GDP_KST         0x0A8000
%define OUT_GDP_VST         0x0B6000
%define OUT_GDP_SNAPS       0x0BD000
%define OUT_KV_KC           0x240000
%define OUT_KV_KS           0x240100
%define OUT_KV_VC           0x240200
%define OUT_KV_VS           0x240300
%define OUT_KV_KIC          0x240400
%define OUT_KV_KIS          0x240500
%define OUT_KV_QLN          0x241000
%define OUT_IDX_SCORES      0x244000
%define OUT_IDX_TOPK        0x247000
%define OUT_MQA_SPARSE      0x249000
%define OUT_MQA_DENSE       0x24B000
%define OUT_RT_IDS_TP1      0x250000
%define OUT_RT_W_TP1        0x250200
%define OUT_RT_UID_TP1      0x250400
%define OUT_RT_UMK_TP1      0x250600
%define OUT_RT_USL_TP1      0x250800
%define OUT_RT_UID_R0       0x251000
%define OUT_RT_UMK_R0       0x251200
%define OUT_RT_USL_R0       0x251400
%define OUT_RT_UID_R1       0x252000
%define OUT_RT_UMK_R1       0x252200
%define OUT_RT_USL_R1       0x252400
%define OUT_TIMINGS_NS      0x260000
%define OUT_META_NGPU       0x260100
%define OUT_IDX_MID_B1_SC   0x270000
%define OUT_IDX_MID_B1_TK   0x279000
%define OUT_IDX_MID_B4_SC   0x27B000
%define OUT_IDX_MID_B4_TK   0x29F000
%define OUT_IDX_BIG_B1_SC   0x2A7000
%define OUT_IDX_BIG_B1_TK   0x328000
%define OUT_IDX_BIG_B4_SC   0x32A000
%define OUT_IDX_BIG_B4_TK   0x52B000

; Scratch offsets (relative to VRAM_SCR_OFF)
%define SCR_KV_KC           0x000000            ; u8[16, 256] = 4096B
%define SCR_KV_KS           0x001000            ; f32[16]
%define SCR_KV_VC           0x002000            ; u8[16, 256]
%define SCR_KV_VS           0x003000            ; f32[16]
%define SCR_KV_KIC          0x004000            ; u8[16, 128]
%define SCR_KV_KIS          0x005000            ; f32[16]
%define SCR_BENCH_S         0x010000            ; scratch for timing runs
%define SCR_BENCH_GDP_S     0x020000            ; 1 MiB for GDP timing
%define SCR_BENCH_OUT       0x120000
%define SCR_DSA_HIST        0x200000            ; 0x202000 B wg_hist + meta arena
%define SCR_DSA_BENCH_SC    0x500000            ; >= 4 * 0x80100 B for WMMA timing

%define BENCH_WARMUP        10
%define BENCH_ITERS         100

section .rodata
p_in:   db 'build_nonlin/nonlin_in.bin', 0
p_out:  db 'build_nonlin/nonlin_out.bin', 0
msg_err: db 'test_nonlin_kernels: runtime error', 10
msg_err_len equ $ - msg_err

align 256
k_code_start:
%macro KBIN 2
align 256
%1: incbin %2
%endmacro
KBIN k_wide_rw,       "build_nonlin/k_m5_wide_rw.bin"
KBIN k_ar_pair,       "build_nonlin/k_m5_ar_pair.bin"
KBIN k_ar_wide_write, "build_nonlin/k_m5_ar_wide_write.bin"
KBIN k_gdp3_step,     "build_nonlin/k_m5_gdp3_step.bin"
KBIN k_dsa_kv_idx,    "build_nonlin/k_m5_dsa_kv_idx.bin"
KBIN k_dsa_score,     "build_nonlin/k_m5_dsa_score_topk.bin"
KBIN k_dsa_mqa,       "build_nonlin/k_m5_dsa_mqa.bin"
KBIN k_router_top10,  "build_nonlin/k_m5_router_top10.bin"
align 256
k_code_end:
K_CODE_SZ equ (k_code_end - k_code_start)

section .bss
align 64
h_in:       resb IN_SIZE
h_out:      resb OUT_SIZE
h_tmp:      resb 0x10000
ts0:        resq 2
ts1:        resq 2
g_vram0:    resq 1
g_vram1:    resq 1
g_gtt:      resq 1
g_ar_call:  resd 1
g_ngpu:     resd 1

section .text
global _start

fail_exit:
    mov edi, 2
    lea rsi, [msg_err]
    mov edx, msg_err_len
    mov eax, SYS_write
    syscall
    mov edi, 1
    mov eax, SYS_exit_group
    syscall

; Helper: clock_gettime(CLOCK_MONOTONIC) -> rax = ns
get_ns:
    mov edi, CLOCK_MONOTONIC
    lea rsi, [ts0]
    mov eax, SYS_clock_gettime
    syscall
    mov rax, [ts0]
    imul rax, rax, 1000000000
    add rax, [ts0 + 8]
    ret

; Helper: reset both Lamport inboxes to -0.0f (0x80000000) and status to 0, g_ar_call = 0
reset_lamport:
    mov rdi, [g_gtt]
    add rdi, GTT_INBOX0_OFF
    mov eax, 0x80000000
    mov ecx, 0x80000 / 4
    rep stosd
    mov rdi, [g_gtt]
    add rdi, GTT_STATUS_OFF
    xor eax, eax
    mov ecx, 256 / 4
    rep stosd
    mov dword [g_ar_call], 0
    ret

; Helper: time single-GPU kernel on GPU 0 (10 warmup + 100 timed sync'd dispatches)
; Inputs: rdi=desc, rsi=ka, edx=grid_x, ecx=block_x, r8d=lds, r9d=timing_slot_idx
bench_1gpu:
    push rbx
    push r12
    push r13
    push r14
    push r15
    push rbp
    mov r12, rdi
    mov r13, rsi
    mov r14d, edx
    mov r15d, ecx
    mov ebx, r8d
    mov ebp, r9d

    ; Warmup
    mov dword [h_tmp], BENCH_WARMUP
.wlp:
    xor edi, edi
    mov rsi, r12
    mov rdx, r13
    mov ecx, r14d
    mov r8d, r15d
    mov r9d, ebx
    call kfd_mgpu_enqueue
    xor edi, edi
    call kfd_mgpu_sync
    dec dword [h_tmp]
    jnz .wlp

    call get_ns
    mov [ts1], rax
    mov dword [h_tmp], BENCH_ITERS
.tlp:
    xor edi, edi
    mov rsi, r12
    mov rdx, r13
    mov ecx, r14d
    mov r8d, r15d
    mov r9d, ebx
    call kfd_mgpu_enqueue
    dec dword [h_tmp]
    jnz .tlp
    xor edi, edi
    call kfd_mgpu_sync

    call get_ns
    sub rax, [ts1]
    xor edx, edx
    mov ecx, BENCH_ITERS
    div rcx
    lea rdi, [h_out + OUT_TIMINGS_NS]
    mov [rdi + rbp*8], rax

    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Helper: time 2-GPU Lamport collective kernel (10 warmup + 100 timed)
; Inputs: rdi=desc, rsi=ka0, rdx=ka1, ecx=grid_x, r8d=block_x, r9d=timing_slot_idx
bench_2gpu_ar:
    push rbx
    push r12
    push r13
    push r14
    push r15
    push rbp
    mov r12, rdi
    mov r13, rsi
    mov r14, rdx
    mov r15d, ecx
    mov ebx, r8d
    mov ebp, r9d

    ; Warmup
    mov dword [h_tmp], BENCH_WARMUP
.wlp2:
    mov eax, [g_ar_call]
    mov [r13 + 0x2C], eax
    mov [r14 + 0x2C], eax
    inc eax
    mov [g_ar_call], eax
    xor edi, edi
    mov rsi, r12
    mov rdx, r13
    mov ecx, r15d
    mov r8d, ebx
    xor r9d, r9d
    call kfd_mgpu_enqueue
    mov edi, 1
    mov rsi, r12
    mov rdx, r14
    mov ecx, r15d
    mov r8d, ebx
    xor r9d, r9d
    call kfd_mgpu_enqueue
    call kfd_mgpu_sync_all
    test eax, eax
    js fail_exit
    dec dword [h_tmp]
    jnz .wlp2

    ; Prepare 100 distinct 128B kernarg slots for pipelined 2-GPU timing (no host sync per iter)
    mov rax, [g_gtt]
    lea rdi, [rax + 0xB0000]
    xor ecx, ecx
.prep_ka:
    push rcx
    push rdi
    mov rsi, r13
    mov ecx, 80 / 8
    rep movsq
    pop rdi
    mov rcx, [rsp]
    mov eax, [g_ar_call]
    add eax, ecx
    mov [rdi + 0x2C], eax
    ; Copy rank 1 kernarg into g_gtt + 0xC0000 + i*128
    push rdi
    add rdi, 0x10000
    mov rsi, r14
    mov ecx, 80 / 8
    rep movsq
    pop rdi
    mov rcx, [rsp]
    mov eax, [g_ar_call]
    add eax, ecx
    mov [rdi + 0x10000 + 0x2C], eax
    pop rcx
    add rdi, 128
    inc ecx
    cmp ecx, BENCH_ITERS
    jb .prep_ka
    add dword [g_ar_call], BENCH_ITERS

    call get_ns
    mov [ts1], rax
    mov rax, [g_gtt]
    lea r13, [rax + 0xB0000]
    lea r14, [rax + 0xC0000]
    mov dword [h_tmp], BENCH_ITERS
.tlp2:
    xor edi, edi
    mov rsi, r12
    mov rdx, r13
    mov ecx, r15d
    mov r8d, ebx
    xor r9d, r9d
    call kfd_mgpu_enqueue
    mov edi, 1
    mov rsi, r12
    mov rdx, r14
    mov ecx, r15d
    mov r8d, ebx
    xor r9d, r9d
    call kfd_mgpu_enqueue
    add r13, 128
    add r14, 128
    dec dword [h_tmp]
    jnz .tlp2
    call kfd_mgpu_sync_all
    test eax, eax
    js fail_exit

    call get_ns
    sub rax, [ts1]
    xor edx, edx
    mov ecx, BENCH_ITERS
    div rcx
    lea rdi, [h_out + OUT_TIMINGS_NS]
    mov [rdi + rbp*8], rax

    pop rbp
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Helper: run full 5-dispatch >8192 Lightning Indexer pipeline (modes 0, 1, 2, 3, 4)
; Expects rbx = g_vram0 and kernarg already filled at r13 (+0x00..+0x4C, B at +0x38).
; Poisons wg_hist/meta arena with 0xA5A5A5A5 before mode 0 to verify no stale-zero dependency.
run_dsa_wmma_5pass:
    push r12
    push r14
    mov r14d, [r13 + 0x38]                      ; r14d = B (1..4)

    ; Poison wg_hist + meta arena (0x202000 bytes) via h_out staging slice
    lea rdi, [h_out + OUT_IDX_MID_B1_SC]
    mov eax, 0xA5A5A5A5
    mov ecx, 0x202000 / 4
    rep stosd
    xor edi, edi
    lea rsi, [rbx + VRAM_SCR_OFF + SCR_DSA_HIST]
    lea rdx, [h_out + OUT_IDX_MID_B1_SC]
    mov rcx, 0x202000
    call kfd_mgpu_upload
    test eax, eax
    js fail_exit

    ; Mode 0: BF16-WMMA 16x16x16 scoring + per-WG coarse histogram (64*256, 256, 16384B LDS)
    mov dword [r13 + 0x3C], 0
    xor edi, edi
    lea rsi, [k_dsa_score]
    mov rdx, r13
    mov ecx, 64 * 256
    mov r8d, 256
    mov r9d, 16384
    call kfd_mgpu_enqueue
    xor edi, edi
    call kfd_mgpu_sync
    test eax, eax
    js fail_exit

    ; Mode 1: B-WG coarse hist reduce (B*256, 256, 4672B LDS)
    mov dword [r13 + 0x3C], 1
    xor edi, edi
    lea rsi, [k_dsa_score]
    mov rdx, r13
    mov ecx, r14d
    shl ecx, 8
    mov r8d, 256
    mov r9d, 4672
    call kfd_mgpu_enqueue
    xor edi, edi
    call kfd_mgpu_sync
    test eax, eax
    js fail_exit

    ; Mode 2: (64*B)-WG direct emit (hi10>c1) + fine hist (hi10==c1) (B*64*256, 256, 4224B LDS)
    mov dword [r13 + 0x3C], 2
    xor edi, edi
    lea rsi, [k_dsa_score]
    mov rdx, r13
    mov ecx, r14d
    shl ecx, 14
    mov r8d, 256
    mov r9d, 4224
    call kfd_mgpu_enqueue
    xor edi, edi
    call kfd_mgpu_sync
    test eax, eax
    js fail_exit

    ; Mode 3: B-WG fine hist reduce (B*256, 256, 4672B LDS)
    mov dword [r13 + 0x3C], 3
    xor edi, edi
    lea rsi, [k_dsa_score]
    mov rdx, r13
    mov ecx, r14d
    shl ecx, 8
    mov r8d, 256
    mov r9d, 4672
    call kfd_mgpu_enqueue
    xor edi, edi
    call kfd_mgpu_sync
    test eax, eax
    js fail_exit

    ; Mode 4: (64*B)-WG fine emit (hi10==c1 && mid10>=c2) (B*64*256, 256, 128B LDS)
    mov dword [r13 + 0x3C], 4
    xor edi, edi
    lea rsi, [k_dsa_score]
    mov rdx, r13
    mov ecx, r14d
    shl ecx, 14
    mov r8d, 256
    mov r9d, 128
    call kfd_mgpu_enqueue
    xor edi, edi
    call kfd_mgpu_sync
    test eax, eax
    js fail_exit

    pop r14
    pop r12
    ret

_start:
    ; 1. Read build_nonlin/nonlin_in.bin
    mov edi, AT_FDCWD
    lea rsi, [p_in]
    mov edx, O_RDONLY
    xor r10d, r10d
    mov eax, SYS_openat
    syscall
    test rax, rax
    js fail_exit
    mov r12, rax
    lea r13, [h_in]
    mov r14, IN_SIZE
.rd_lp:
    mov edi, r12d
    mov rsi, r13
    mov rdx, r14
    mov eax, SYS_read
    syscall
    test rax, rax
    jle fail_exit
    add r13, rax
    sub r14, rax
    jnz .rd_lp
    mov edi, r12d
    mov eax, SYS_close
    syscall

    ; 2. Init all visible GPUs (2 on 2x R9700 with PLASM_KFD_NODES=1,2; 1 on gfx1151 TP=1)
    mov edi, KFD_MGPU_ALL_VISIBLE
    call kfd_mgpu_init
    test eax, eax
    js fail_exit
    call kfd_mgpu_count
    cmp eax, 1
    jb fail_exit
    mov [g_ngpu], eax

    ; Replicate all 8 kernels into executable VRAM on all active GPUs
    lea rdi, [k_code_start]
    mov rsi, K_CODE_SZ
    call kfd_mgpu_load_code
    test eax, eax
    js fail_exit

    ; Alloc 48 MiB VRAM on GPU 0 (and GPU 1 when ngpu >= 2), plus 1 MiB coherent GTT
    xor edi, edi
    mov rsi, VRAM_SIZE
    call kfd_mgpu_alloc_vram
    test rax, rax
    jz fail_exit
    mov [g_vram0], rax

    cmp dword [g_ngpu], 2
    jb .skip_gpu1_alloc
    mov edi, 1
    mov rsi, VRAM_SIZE
    call kfd_mgpu_alloc_vram
    test rax, rax
    jz fail_exit
    mov [g_vram1], rax
.skip_gpu1_alloc:

    mov rdi, 0x100000
    call kfd_mgpu_alloc_shared
    test rax, rax
    jz fail_exit
    mov [g_gtt], rax

    ; Upload h_in to GPU 0 VRAM
    xor edi, edi
    mov rsi, [g_vram0]
    lea rdx, [h_in]
    mov rcx, IN_SIZE
    call kfd_mgpu_upload
    test eax, eax
    js fail_exit

    ; Upload rank-1 inputs to GPU 1 VRAM when ngpu >= 2
    cmp dword [g_ngpu], 2
    jb .skip_gpu1_upload
    mov edi, 1
    mov rsi, [g_vram1]
    lea rdx, [h_in]
    mov rcx, 0x40000
    call kfd_mgpu_upload
    mov edi, 1
    mov rsi, [g_vram1]
    add rsi, IN_AR_PART0
    lea rdx, [h_in + IN_AR_PART1]
    mov rcx, 3840 * 4
    call kfd_mgpu_upload
.skip_gpu1_upload:

    ; Keep rbx = vram0, r12 = vram1, r13 = gtt_ka0, r14 = gtt_ka1
    mov rbx, [g_vram0]
    mov r12, [g_vram1]
    mov r13, [g_gtt]
    lea r14, [r13 + GTT_KA1_OFF]

; ============================================================================
; TEST 1: k_m5_wide_rw (wideReadNorm + wideWrite, rows=2)
; ============================================================================
    lea rax, [rbx + IN_WR_STREAMS]
    mov [r13 + 0x00], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_WR_F32]
    mov [r13 + 0x08], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_WR_BF16]
    mov [r13 + 0x10], rax
    lea rax, [rbx + IN_WR_NORM_W]
    mov [r13 + 0x18], rax
    lea rax, [rbx + IN_WR_READ_LOGIT]
    mov [r13 + 0x20], rax
    mov qword [r13 + 0x28], 0
    mov dword [r13 + 0x30], 0                   ; mode 0 = wideReadNorm
    mov dword [r13 + 0x34], 0
    mov dword [r13 + 0x38], 0                   ; default eps=1e-5
    mov dword [r13 + 0x3C], 0
    xor edi, edi
    lea rsi, [k_wide_rw]
    mov rdx, r13
    mov ecx, 2 * 256
    mov r8d, 256
    mov r9d, 32
    call kfd_mgpu_enqueue
    xor edi, edi
    call kfd_mgpu_sync

    ; Copy WR streams into OUT_WR_STREAMS for in-place wideWrite test
    xor edi, edi
    lea rsi, [rbx + VRAM_OUT_OFF + OUT_WR_STREAMS]
    lea rdx, [h_in + IN_WR_STREAMS]
    mov rcx, 2 * 3 * 3072 * 4
    call kfd_mgpu_upload

    lea rax, [rbx + VRAM_OUT_OFF + OUT_WR_STREAMS]
    mov [r13 + 0x00], rax
    lea rax, [rbx + IN_WR_UPD]
    mov [r13 + 0x08], rax
    mov qword [r13 + 0x10], 0
    mov qword [r13 + 0x18], 0
    lea rax, [rbx + IN_WR_WRITE_LOGIT]
    mov [r13 + 0x20], rax
    lea rax, [rbx + IN_WR_RET_LOGIT]
    mov [r13 + 0x28], rax
    mov dword [r13 + 0x30], 1                   ; mode 1 = wideWrite
    mov dword [r13 + 0x34], 0
    mov dword [r13 + 0x38], 0                   ; default max_forget=0.1
    mov dword [r13 + 0x3C], 0
    xor edi, edi
    lea rsi, [k_wide_rw]
    mov rdx, r13
    mov ecx, 2 * 256
    mov r8d, 256
    mov r9d, 32
    call kfd_mgpu_enqueue
    xor edi, edi
    call kfd_mgpu_sync

; ============================================================================
; TEST 2: k_m5_ar_pair (TP=1 H=3840, TP=2 H=3840 Pair, TP=2 H=3072 Acc)
; ============================================================================
    call reset_lamport

    ; 2A. TP=1 pass-through (H=3840)
    lea rax, [rbx + VRAM_OUT_OFF + OUT_AR_TP1]
    mov [r13 + 0x00], rax
    lea rax, [rbx + IN_AR_PART0]
    mov [r13 + 0x08], rax
    mov qword [r13 + 0x10], 0                   ; peer_inbox
    mov qword [r13 + 0x18], 0                   ; own_inbox
    mov qword [r13 + 0x20], 0                   ; status
    mov dword [r13 + 0x28], 1                   ; n = 1
    mov dword [r13 + 0x2C], 0                   ; call
    mov dword [r13 + 0x30], 0                   ; timeout
    mov dword [r13 + 0x34], 0                   ; flags
    mov dword [r13 + 0x38], 3840                ; H
    mov dword [r13 + 0x3C], 0
    xor edi, edi
    lea rsi, [k_ar_pair]
    mov rdx, r13
    mov ecx, 30 * 32
    mov r8d, 32
    xor r9d, r9d
    call kfd_mgpu_enqueue
    xor edi, edi
    call kfd_mgpu_sync

    ; 2B. TP=2 Pair AR H=3840 overwrite (call=0) [only when ngpu >= 2]
    cmp dword [g_ngpu], 2
    jb .skip_ar_2gpu
    lea rax, [rbx + VRAM_OUT_OFF + OUT_AR_TP2_G0]
    mov [r13 + 0x00], rax
    lea rax, [rbx + IN_AR_PART0]
    mov [r13 + 0x08], rax
    lea rax, [r13 + GTT_INBOX1_OFF]             ; peer_inbox = GPU1
    mov [r13 + 0x10], rax
    lea rax, [r13 + GTT_INBOX0_OFF]             ; own_inbox = GPU0
    mov [r13 + 0x18], rax
    lea rax, [r13 + GTT_STATUS_OFF]
    mov [r13 + 0x20], rax
    mov dword [r13 + 0x28], 2                   ; n = 2
    mov dword [r13 + 0x2C], 0                   ; call = 0
    mov dword [r13 + 0x30], 0
    mov dword [r13 + 0x34], 0
    mov dword [r13 + 0x38], 3840

    lea rax, [r12 + VRAM_OUT_OFF + OUT_AR_TP2_G1]
    mov [r14 + 0x00], rax
    lea rax, [r12 + IN_AR_PART0]
    mov [r14 + 0x08], rax
    lea rax, [r13 + GTT_INBOX0_OFF]             ; peer_inbox = GPU0
    mov [r14 + 0x10], rax
    lea rax, [r13 + GTT_INBOX1_OFF]             ; own_inbox = GPU1
    mov [r14 + 0x18], rax
    lea rax, [r13 + GTT_STATUS_OFF]
    mov [r14 + 0x20], rax
    mov dword [r14 + 0x28], 2
    mov dword [r14 + 0x2C], 0
    mov dword [r14 + 0x30], 0
    mov dword [r14 + 0x34], 0
    mov dword [r14 + 0x38], 3840

    xor edi, edi
    lea rsi, [k_ar_pair]
    mov rdx, r13
    mov ecx, 30 * 32
    mov r8d, 32
    xor r9d, r9d
    call kfd_mgpu_enqueue
    mov edi, 1
    lea rsi, [k_ar_pair]
    mov rdx, r14
    mov ecx, 30 * 32
    mov r8d, 32
    xor r9d, r9d
    call kfd_mgpu_enqueue
    call kfd_mgpu_sync_all
    test eax, eax
    js fail_exit
    mov dword [g_ar_call], 1

    ; Copy GPU1 OUT_AR_TP2_G1 -> h_out directly so python sees GPU1 output too
    mov edi, 1
    lea rsi, [h_out + OUT_AR_TP2_G1]
    lea rdx, [r12 + VRAM_OUT_OFF + OUT_AR_TP2_G1]
    mov rcx, 3840 * 4
    call kfd_mgpu_download

    ; 2C. TP=2 Accumulate AR H=3072 (flags=2, reset lamport since H changed)
    call reset_lamport
    xor edi, edi
    lea rsi, [rbx + VRAM_OUT_OFF + OUT_AR_ACC]
    lea rdx, [h_in + IN_AR_ACC]
    mov rcx, 3072 * 4
    call kfd_mgpu_upload
    mov edi, 1
    lea rsi, [r12 + VRAM_OUT_OFF + OUT_AR_ACC]
    lea rdx, [h_in + IN_AR_ACC]
    mov rcx, 3072 * 4
    call kfd_mgpu_upload

    lea rax, [rbx + VRAM_OUT_OFF + OUT_AR_ACC]
    mov [r13 + 0x00], rax
    mov dword [r13 + 0x2C], 0
    mov dword [r13 + 0x34], 2                   ; flags = accumulate
    mov dword [r13 + 0x38], 3072
    lea rax, [r12 + VRAM_OUT_OFF + OUT_AR_ACC]
    mov [r14 + 0x00], rax
    mov dword [r14 + 0x2C], 0
    mov dword [r14 + 0x34], 2
    mov dword [r14 + 0x38], 3072

    xor edi, edi
    lea rsi, [k_ar_pair]
    mov rdx, r13
    mov ecx, 24 * 32
    mov r8d, 32
    xor r9d, r9d
    call kfd_mgpu_enqueue
    mov edi, 1
    lea rsi, [k_ar_pair]
    mov rdx, r14
    mov ecx, 24 * 32
    mov r8d, 32
    xor r9d, r9d
    call kfd_mgpu_enqueue
    call kfd_mgpu_sync_all
    test eax, eax
    js fail_exit

; ============================================================================
; TEST 3: k_m5_ar_wide_write (Bonus Fused TP=2 H=3840 Pair AR + wideWrite + tail 768)
; ============================================================================
    call reset_lamport
    xor edi, edi
    lea rsi, [rbx + VRAM_OUT_OFF + OUT_ARWW_S0]
    lea rdx, [h_in + IN_ARWW_STREAMS]
    mov rcx, 3 * 3072 * 4
    call kfd_mgpu_upload
    mov edi, 1
    lea rsi, [r12 + VRAM_OUT_OFF + OUT_ARWW_S1]
    lea rdx, [h_in + IN_ARWW_STREAMS]
    mov rcx, 3 * 3072 * 4
    call kfd_mgpu_upload

    lea rax, [rbx + VRAM_OUT_OFF + OUT_ARWW_S0]
    mov [r13 + 0x00], rax
    lea rax, [rbx + IN_AR_PART0]
    mov [r13 + 0x08], rax
    lea rax, [r13 + GTT_INBOX1_OFF]
    mov [r13 + 0x10], rax
    lea rax, [r13 + GTT_INBOX0_OFF]
    mov [r13 + 0x18], rax
    lea rax, [r13 + GTT_STATUS_OFF]
    mov [r13 + 0x20], rax
    mov dword [r13 + 0x28], 2
    mov dword [r13 + 0x2C], 0
    mov dword [r13 + 0x30], 0
    mov dword [r13 + 0x34], (1 << 16)           ; rows = 1
    lea rax, [rbx + IN_WR_WRITE_LOGIT]
    mov [r13 + 0x38], rax
    lea rax, [rbx + IN_WR_RET_LOGIT]
    mov [r13 + 0x40], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_ARWW_EX0]
    mov [r13 + 0x48], rax

    lea rax, [r12 + VRAM_OUT_OFF + OUT_ARWW_S1]
    mov [r14 + 0x00], rax
    lea rax, [r12 + IN_AR_PART0]
    mov [r14 + 0x08], rax
    lea rax, [r13 + GTT_INBOX0_OFF]
    mov [r14 + 0x10], rax
    lea rax, [r13 + GTT_INBOX1_OFF]
    mov [r14 + 0x18], rax
    lea rax, [r13 + GTT_STATUS_OFF]
    mov [r14 + 0x20], rax
    mov dword [r14 + 0x28], 2
    mov dword [r14 + 0x2C], 0
    mov dword [r14 + 0x30], 0
    mov dword [r14 + 0x34], (1 << 16)
    lea rax, [r12 + IN_WR_WRITE_LOGIT]
    mov [r14 + 0x38], rax
    lea rax, [r12 + IN_WR_RET_LOGIT]
    mov [r14 + 0x40], rax
    lea rax, [r12 + VRAM_OUT_OFF + OUT_ARWW_EX1]
    mov [r14 + 0x48], rax

    xor edi, edi
    lea rsi, [k_ar_wide_write]
    mov rdx, r13
    mov ecx, 30 * 32
    mov r8d, 32
    xor r9d, r9d
    call kfd_mgpu_enqueue
    mov edi, 1
    lea rsi, [k_ar_wide_write]
    mov rdx, r14
    mov ecx, 30 * 32
    mov r8d, 32
    xor r9d, r9d
    call kfd_mgpu_enqueue
    call kfd_mgpu_sync_all
    test eax, eax
    js fail_exit

    ; Copy GPU1 S1 & EX1 directly to h_out, and copy status
    mov edi, 1
    lea rsi, [h_out + OUT_ARWW_S1]
    lea rdx, [r12 + VRAM_OUT_OFF + OUT_ARWW_S1]
    mov rcx, 3 * 3072 * 4
    call kfd_mgpu_download
    mov edi, 1
    lea rsi, [h_out + OUT_ARWW_EX1]
    lea rdx, [r12 + VRAM_OUT_OFF + OUT_ARWW_EX1]
    mov rcx, 768 * 4
    call kfd_mgpu_download

    lea rdi, [h_out + OUT_AR_STATUS]
    lea rsi, [r13 + GTT_STATUS_OFF]
    mov ecx, 8
    rep movsd
.skip_ar_2gpu:

; ============================================================================
; TEST 4: k_m5_gdp3_step (H=12, B=4 with per-step MTP3 snapshots)
; ============================================================================
    ; Copy initial S_mat and conv states to OUT_* (since kernel updates in-place)
    xor edi, edi
    lea rsi, [rbx + VRAM_OUT_OFF + OUT_GDP_SMAT]
    lea rdx, [h_in + IN_GDP_SMAT]
    mov rcx, 12 * 128 * 64 * 4
    call kfd_mgpu_upload
    xor edi, edi
    lea rsi, [rbx + VRAM_OUT_OFF + OUT_GDP_QST]
    lea rdx, [h_in + IN_GDP_QST]
    mov rcx, 12 * 128 * 3 * 4
    call kfd_mgpu_upload
    xor edi, edi
    lea rsi, [rbx + VRAM_OUT_OFF + OUT_GDP_KST]
    lea rdx, [h_in + IN_GDP_KST]
    mov rcx, 12 * 3 * 128 * 3 * 4
    call kfd_mgpu_upload
    xor edi, edi
    lea rsi, [rbx + VRAM_OUT_OFF + OUT_GDP_VST]
    lea rdx, [h_in + IN_GDP_VST]
    mov rcx, 12 * 3 * 64 * 3 * 4
    call kfd_mgpu_upload

    lea rax, [rbx + IN_GDP_Q]
    mov [r13 + 0x00], rax
    lea rax, [rbx + IN_GDP_K]
    mov [r13 + 0x08], rax
    lea rax, [rbx + IN_GDP_V]
    mov [r13 + 0x10], rax
    lea rax, [rbx + IN_GDP_GATE]
    mov [r13 + 0x18], rax
    lea rax, [rbx + IN_GDP_DECAY]
    mov [r13 + 0x20], rax
    lea rax, [rbx + IN_GDP_BETA]
    mov [r13 + 0x28], rax
    lea rax, [rbx + IN_GDP_QW]
    mov [r13 + 0x30], rax
    lea rax, [rbx + IN_GDP_KW]
    mov [r13 + 0x38], rax
    lea rax, [rbx + IN_GDP_VW]
    mov [r13 + 0x40], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_GDP_QST]
    mov [r13 + 0x48], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_GDP_KST]
    mov [r13 + 0x50], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_GDP_VST]
    mov [r13 + 0x58], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_GDP_SMAT]
    mov [r13 + 0x60], rax
    lea rax, [rbx + IN_GDP_ALOG]
    mov [r13 + 0x68], rax
    lea rax, [rbx + IN_GDP_DTB]
    mov [r13 + 0x70], rax
    lea rax, [rbx + IN_GDP_ONORM]
    mov [r13 + 0x78], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_GDP_Y]
    mov [r13 + 0x80], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_GDP_SNAPS]
    mov [r13 + 0x88], rax
    mov qword [r13 + 0x90], 0
    mov qword [r13 + 0x98], 0
    mov qword [r13 + 0xA0], 0
    mov dword [r13 + 0xA8], 4                   ; rows = 4
    mov dword [r13 + 0xAC], 12                  ; n_heads = 12

    xor edi, edi
    lea rsi, [k_gdp3_step]
    mov rdx, r13
    mov ecx, 12 * 128
    mov r8d, 128
    mov r9d, 3584
    call kfd_mgpu_enqueue
    xor edi, edi
    call kfd_mgpu_sync

; ============================================================================
; TEST 5: k_m5_dsa_kv_idx (pos=5 fused KV+Idx FP8 write + 2x LayerNorm)
; ============================================================================
    lea rax, [rbx + IN_DSA_K]
    mov [r13 + 0x00], rax
    lea rax, [rbx + IN_DSA_V]
    mov [r13 + 0x08], rax
    lea rax, [rbx + IN_DSA_KIDX]
    mov [r13 + 0x10], rax
    lea rax, [rbx + IN_DSA_KIDX_W]
    mov [r13 + 0x18], rax
    lea rax, [rbx + IN_DSA_KIDX_B]
    mov [r13 + 0x20], rax
    lea rax, [rbx + IN_DSA_QIN]
    mov [r13 + 0x28], rax
    lea rax, [rbx + IN_DSA_QLN_W]
    mov [r13 + 0x30], rax
    lea rax, [rbx + IN_DSA_QLN_B]
    mov [r13 + 0x38], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_KV_QLN]
    mov [r13 + 0x40], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_KV_KC]
    mov [r13 + 0x48], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_KV_KS]
    mov [r13 + 0x50], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_KV_VC]
    mov [r13 + 0x58], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_KV_VS]
    mov [r13 + 0x60], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_KV_KIC]
    mov [r13 + 0x68], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_KV_KIS]
    mov [r13 + 0x70], rax
    mov dword [r13 + 0x78], 5                   ; pos = 5
    mov dword [r13 + 0x7C], 0

    xor edi, edi
    lea rsi, [k_dsa_kv_idx]
    mov rdx, r13
    mov ecx, 512
    mov r8d, 256
    mov r9d, 64
    call kfd_mgpu_enqueue
    xor edi, edi
    call kfd_mgpu_sync

    ; Download pos=5 entries directly into h_out
    xor edi, edi
    lea rsi, [h_out + OUT_KV_KC]
    lea rdx, [rbx + VRAM_SCR_OFF + SCR_KV_KC + 5*256]
    mov rcx, 256
    call kfd_mgpu_download
    xor edi, edi
    lea rsi, [h_out + OUT_KV_KS]
    lea rdx, [rbx + VRAM_SCR_OFF + SCR_KV_KS + 5*4]
    mov rcx, 4
    call kfd_mgpu_download
    xor edi, edi
    lea rsi, [h_out + OUT_KV_VC]
    lea rdx, [rbx + VRAM_SCR_OFF + SCR_KV_VC + 5*256]
    mov rcx, 256
    call kfd_mgpu_download
    xor edi, edi
    lea rsi, [h_out + OUT_KV_VS]
    lea rdx, [rbx + VRAM_SCR_OFF + SCR_KV_VS + 5*4]
    mov rcx, 4
    call kfd_mgpu_download
    xor edi, edi
    lea rsi, [h_out + OUT_KV_KIC]
    lea rdx, [rbx + VRAM_SCR_OFF + SCR_KV_KIC + 5*128]
    mov rcx, 128
    call kfd_mgpu_download
    xor edi, edi
    lea rsi, [h_out + OUT_KV_KIS]
    lea rdx, [rbx + VRAM_SCR_OFF + SCR_KV_KIS + 5*4]
    mov rcx, 4
    call kfd_mgpu_download

; ============================================================================
; TEST 6: k_m5_dsa_score_topk (seq_len=3000 -> top-2048, 4-pass parallel)
; ============================================================================
    lea rax, [rbx + IN_MQA_QIDX]
    mov [r13 + 0x00], rax
    lea rax, [rbx + IN_MQA_WIDX]
    mov [r13 + 0x08], rax
    lea rax, [rbx + IN_MQA_KIDX_C]
    mov [r13 + 0x10], rax
    lea rax, [rbx + IN_MQA_KIDX_S]
    mov [r13 + 0x18], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_IDX_SCORES]
    mov [r13 + 0x20], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_IDX_TOPK]
    mov [r13 + 0x28], rax
    mov dword [r13 + 0x30], 2999
    mov dword [r13 + 0x34], 2048
    mov dword [r13 + 0x38], 1
    mov dword [r13 + 0x3C], 0
    lea rax, [rbx + VRAM_SCR_OFF + 0x200000]
    mov [r13 + 0x40], rax
    mov dword [r13 + 0x48], 12288
    mov dword [r13 + 0x4C], 0
    xor edi, edi
    lea rsi, [k_dsa_score]
    mov rdx, r13
    mov ecx, 64 * 256
    mov r8d, 256
    mov r9d, 16384
    call kfd_mgpu_enqueue
    xor edi, edi
    call kfd_mgpu_sync

    mov dword [r13 + 0x3C], 5
    xor edi, edi
    lea rsi, [k_dsa_score]
    mov rdx, r13
    mov ecx, 256
    mov r8d, 256
    mov r9d, 4672
    call kfd_mgpu_enqueue
    xor edi, edi
    call kfd_mgpu_sync

; ============================================================================
; TEST 6B..6E: k_m5_dsa_score_topk (> 8192 tokens: BF16-WMMA Mode 0 + Modes 1..4)
;   Pre-poison output scores & topk region with +1e30f (0x7149F2CA) so any
;   unwritten score, unwritten topk slot, or causal OOB read fails immediately.
; ============================================================================
    lea rdi, [h_out + OUT_IDX_MID_B1_SC]
    mov eax, 0x7149F2CA                         ; +1e30f (and OOB i32 = 1900671690)
    mov ecx, (OUT_SIZE - OUT_IDX_MID_B1_SC) / 4
    rep stosd
    xor edi, edi
    lea rsi, [rbx + VRAM_OUT_OFF + OUT_IDX_MID_B1_SC]
    lea rdx, [h_out + OUT_IDX_MID_B1_SC]
    mov rcx, OUT_SIZE - OUT_IDX_MID_B1_SC
    call kfd_mgpu_upload
    test eax, eax
    js fail_exit

    ; 6B. S = 9013, B = 1 (start_pos = 9012, slice = 144, partial tail WG 62, empty WG 63)
    lea rax, [rbx + IN_DSA_MID_QIDX]
    mov [r13 + 0x00], rax
    lea rax, [rbx + IN_DSA_MID_WIDX]
    mov [r13 + 0x08], rax
    lea rax, [rbx + IN_DSA_BIG_KIDX_C]
    mov [r13 + 0x10], rax
    lea rax, [rbx + IN_DSA_BIG_KIDX_S]
    mov [r13 + 0x18], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_IDX_MID_B1_SC]
    mov [r13 + 0x20], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_IDX_MID_B1_TK]
    mov [r13 + 0x28], rax
    mov dword [r13 + 0x30], DSA_MID_S - 1       ; start_pos = 9012 -> seq_len = 9013
    mov dword [r13 + 0x34], 2048
    mov dword [r13 + 0x38], 1                   ; B = 1
    lea rax, [rbx + VRAM_SCR_OFF + SCR_DSA_HIST]
    mov [r13 + 0x40], rax
    mov dword [r13 + 0x48], DSA_MID_STRIDE
    mov dword [r13 + 0x4C], 0
    call run_dsa_wmma_5pass

    ; 6C. S = 9013, B = 4 (start_pos = 9009 -> seq_len_b = 9010, 9011, 9012, 9013)
    lea rax, [rbx + VRAM_OUT_OFF + OUT_IDX_MID_B4_SC]
    mov [r13 + 0x20], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_IDX_MID_B4_TK]
    mov [r13 + 0x28], rax
    mov dword [r13 + 0x30], DSA_MID_S - 4       ; start_pos = 9009
    mov dword [r13 + 0x38], 4                   ; B = 4
    call run_dsa_wmma_5pass

    ; 6D. S = 131109, B = 1 (start_pos = 131108, slice = 2064 = 2*1024 + 16: ping-pong B128 + tail)
    lea rax, [rbx + IN_DSA_BIG_QIDX]
    mov [r13 + 0x00], rax
    lea rax, [rbx + IN_DSA_BIG_WIDX]
    mov [r13 + 0x08], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_IDX_BIG_B1_SC]
    mov [r13 + 0x20], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_IDX_BIG_B1_TK]
    mov [r13 + 0x28], rax
    mov dword [r13 + 0x30], DSA_BIG_S - 1       ; start_pos = 131108 -> seq_len = 131109
    mov dword [r13 + 0x38], 1                   ; B = 1
    mov dword [r13 + 0x48], DSA_BIG_STRIDE
    call run_dsa_wmma_5pass

    ; 6E. S = 131109, B = 4 (start_pos = 131105 -> seq_len_b = 131106..131109)
    lea rax, [rbx + VRAM_OUT_OFF + OUT_IDX_BIG_B4_SC]
    mov [r13 + 0x20], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_IDX_BIG_B4_TK]
    mov [r13 + 0x28], rax
    mov dword [r13 + 0x30], DSA_BIG_S - 4       ; start_pos = 131105
    mov dword [r13 + 0x38], 4                   ; B = 4
    call run_dsa_wmma_5pass

; ============================================================================
; TEST 7: k_m5_dsa_mqa (8 heads: sparse 3000->2048 AND dense seq_len=128)
; ============================================================================
    ; 7A. Sparse (seq_len=3000, topk=2048, using OUT_IDX_TOPK)
    lea rax, [rbx + IN_MQA_Q]
    mov [r13 + 0x00], rax
    lea rax, [rbx + IN_MQA_K_C]
    mov [r13 + 0x08], rax
    lea rax, [rbx + IN_MQA_K_S]
    mov [r13 + 0x10], rax
    lea rax, [rbx + IN_MQA_V_C]
    mov [r13 + 0x18], rax
    lea rax, [rbx + IN_MQA_V_S]
    mov [r13 + 0x20], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_IDX_TOPK]
    mov [r13 + 0x28], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_MQA_SPARSE]
    mov [r13 + 0x30], rax
    mov dword [r13 + 0x38], 3000
    mov dword [r13 + 0x3C], 2048
    mov qword [r13 + 0x40], 0
    mov qword [r13 + 0x48], 0

    xor edi, edi
    lea rsi, [k_dsa_mqa]
    mov rdx, r13
    mov ecx, 8 * 256
    mov r8d, 256
    mov r9d, 8256
    call kfd_mgpu_enqueue
    xor edi, edi
    call kfd_mgpu_sync

    ; 7B. Dense (seq_len=128 <= 2048)
    mov qword [r13 + 0x28], 0
    lea rax, [rbx + VRAM_OUT_OFF + OUT_MQA_DENSE]
    mov [r13 + 0x30], rax
    mov dword [r13 + 0x38], 128
    mov dword [r13 + 0x3C], 2048
    xor edi, edi
    lea rsi, [k_dsa_mqa]
    mov rdx, r13
    mov ecx, 8 * 256
    mov r8d, 256
    mov r9d, 8256
    call kfd_mgpu_enqueue
    xor edi, edi
    call kfd_mgpu_sync

; ============================================================================
; TEST 8: k_m5_router_top10 (B=8, E=512: TP=1, TP=2 rank=0, TP=2 rank=1)
; ============================================================================
    ; 8A. TP=1 rank=0
    lea rax, [rbx + VRAM_OUT_OFF + OUT_RT_IDS_TP1]
    mov [r13 + 0x00], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_RT_W_TP1]
    mov [r13 + 0x08], rax
    lea rax, [rbx + IN_RT_LOGITS]
    mov [r13 + 0x10], rax
    lea rax, [rbx + IN_RT_BIASES]
    mov [r13 + 0x18], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_RT_UID_TP1]
    mov [r13 + 0x20], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_RT_UMK_TP1]
    mov [r13 + 0x28], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_RT_USL_TP1]
    mov [r13 + 0x30], rax
    mov dword [r13 + 0x38], 8                   ; n_tok = 8
    mov dword [r13 + 0x3C], 1                   ; tp = 1
    mov dword [r13 + 0x40], 0                   ; rank = 0
    mov dword [r13 + 0x44], 0
    mov qword [r13 + 0x48], 0
    xor edi, edi
    lea rsi, [k_router_top10]
    mov rdx, r13
    mov ecx, 256
    mov r8d, 256
    mov r9d, 320
    call kfd_mgpu_enqueue
    xor edi, edi
    call kfd_mgpu_sync

    ; 8B. TP=2 rank=0
    lea rax, [rbx + VRAM_OUT_OFF + OUT_RT_UID_R0]
    mov [r13 + 0x20], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_RT_UMK_R0]
    mov [r13 + 0x28], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_RT_USL_R0]
    mov [r13 + 0x30], rax
    mov dword [r13 + 0x3C], 2                   ; tp = 2
    mov dword [r13 + 0x40], 0                   ; rank = 0
    xor edi, edi
    lea rsi, [k_router_top10]
    mov rdx, r13
    mov ecx, 256
    mov r8d, 256
    mov r9d, 320
    call kfd_mgpu_enqueue
    xor edi, edi
    call kfd_mgpu_sync

    ; 8C. TP=2 rank=1
    lea rax, [rbx + VRAM_OUT_OFF + OUT_RT_UID_R1]
    mov [r13 + 0x20], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_RT_UMK_R1]
    mov [r13 + 0x28], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_RT_USL_R1]
    mov [r13 + 0x30], rax
    mov dword [r13 + 0x3C], 2                   ; tp = 2
    mov dword [r13 + 0x40], 1                   ; rank = 1
    xor edi, edi
    lea rsi, [k_router_top10]
    mov rdx, r13
    mov ecx, 256
    mov r8d, 256
    mov r9d, 320
    call kfd_mgpu_enqueue
    xor edi, edi
    call kfd_mgpu_sync

    ; Download GPU 0 VRAM_OUT_OFF -> h_out (preserving GPU1 & KV slices we already copied)
    xor edi, edi
    lea rsi, [h_out]
    lea rdx, [rbx + VRAM_OUT_OFF]
    mov rcx, OUT_AR_TP2_G1
    call kfd_mgpu_download

    xor edi, edi
    lea rsi, [h_out + OUT_AR_ACC]
    lea rdx, [rbx + VRAM_OUT_OFF + OUT_AR_ACC]
    mov rcx, OUT_ARWW_S1 - OUT_AR_ACC
    call kfd_mgpu_download

    xor edi, edi
    lea rsi, [h_out + OUT_ARWW_EX0]
    lea rdx, [rbx + VRAM_OUT_OFF + OUT_ARWW_EX0]
    mov rcx, 768 * 4
    call kfd_mgpu_download

    xor edi, edi
    lea rsi, [h_out + OUT_GDP_Y]
    lea rdx, [rbx + VRAM_OUT_OFF + OUT_GDP_Y]
    mov rcx, OUT_KV_KC - OUT_GDP_Y
    call kfd_mgpu_download

    xor edi, edi
    lea rsi, [h_out + OUT_KV_QLN]
    lea rdx, [rbx + VRAM_OUT_OFF + OUT_KV_QLN]
    mov rcx, OUT_TIMINGS_NS - OUT_KV_QLN
    call kfd_mgpu_download

    xor edi, edi
    lea rsi, [h_out + OUT_IDX_MID_B1_SC]
    lea rdx, [rbx + VRAM_OUT_OFF + OUT_IDX_MID_B1_SC]
    mov rcx, OUT_SIZE - OUT_IDX_MID_B1_SC
    call kfd_mgpu_download

    mov eax, [g_ngpu]
    mov [h_out + OUT_META_NGPU], eax

; ============================================================================
; LIVE R9700 TIMINGS (100 warm iterations each, on VRAM)
; ============================================================================
    ; Slot 0: k_m5_wide_rw wideReadNorm B=1
    lea rax, [rbx + IN_WR_STREAMS]
    mov [r13 + 0x00], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_BENCH_OUT]
    mov [r13 + 0x08], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_BENCH_OUT + 0x4000]
    mov [r13 + 0x10], rax
    lea rax, [rbx + IN_WR_NORM_W]
    mov [r13 + 0x18], rax
    lea rax, [rbx + IN_WR_READ_LOGIT]
    mov [r13 + 0x20], rax
    mov dword [r13 + 0x30], 0
    mov dword [r13 + 0x38], 0
    lea rdi, [k_wide_rw]
    mov rsi, r13
    mov edx, 256
    mov ecx, 256
    mov r8d, 32
    mov r9d, 0
    call bench_1gpu

    ; Slot 1: k_m5_wide_rw wideWrite B=1
    lea rax, [rbx + VRAM_SCR_OFF + SCR_BENCH_S]
    mov [r13 + 0x00], rax
    lea rax, [rbx + IN_WR_UPD]
    mov [r13 + 0x08], rax
    lea rax, [rbx + IN_WR_WRITE_LOGIT]
    mov [r13 + 0x20], rax
    lea rax, [rbx + IN_WR_RET_LOGIT]
    mov [r13 + 0x28], rax
    mov dword [r13 + 0x30], 1
    lea rdi, [k_wide_rw]
    mov rsi, r13
    mov edx, 256
    mov ecx, 256
    mov r8d, 32
    mov r9d, 1
    call bench_1gpu

    ; Slot 2: k_m5_ar_pair TP=2 H=3072 (only when ngpu >= 2)
    cmp dword [g_ngpu], 2
    jb .skip_bench_2gpu
    call reset_lamport
    lea rax, [rbx + VRAM_SCR_OFF + SCR_BENCH_OUT]
    mov [r13 + 0x00], rax
    lea rax, [rbx + IN_AR_PART0]
    mov [r13 + 0x08], rax
    lea rax, [r13 + GTT_INBOX1_OFF]
    mov [r13 + 0x10], rax
    lea rax, [r13 + GTT_INBOX0_OFF]
    mov [r13 + 0x18], rax
    lea rax, [r13 + GTT_STATUS_OFF]
    mov [r13 + 0x20], rax
    mov dword [r13 + 0x28], 2
    mov dword [r13 + 0x2C], 0
    mov dword [r13 + 0x30], 0
    mov dword [r13 + 0x34], 0
    mov dword [r13 + 0x38], 3072
    lea rax, [r12 + VRAM_SCR_OFF + SCR_BENCH_OUT]
    mov [r14 + 0x00], rax
    lea rax, [r12 + IN_AR_PART0]
    mov [r14 + 0x08], rax
    lea rax, [r13 + GTT_INBOX0_OFF]
    mov [r14 + 0x10], rax
    lea rax, [r13 + GTT_INBOX1_OFF]
    mov [r14 + 0x18], rax
    lea rax, [r13 + GTT_STATUS_OFF]
    mov [r14 + 0x20], rax
    mov dword [r14 + 0x28], 2
    mov dword [r14 + 0x2C], 0
    mov dword [r14 + 0x30], 0
    mov dword [r14 + 0x34], 0
    mov dword [r14 + 0x38], 3072
    lea rdi, [k_ar_pair]
    mov rsi, r13
    mov rdx, r14
    mov ecx, 24 * 32
    mov r8d, 32
    mov r9d, 2
    call bench_2gpu_ar

    ; Slot 3: k_m5_ar_pair TP=2 H=3840 Pair
    call reset_lamport
    mov dword [r13 + 0x38], 3840
    mov dword [r14 + 0x38], 3840
    lea rdi, [k_ar_pair]
    mov rsi, r13
    mov rdx, r14
    mov ecx, 30 * 32
    mov r8d, 32
    mov r9d, 3
    call bench_2gpu_ar

    ; Slot 4: k_m5_ar_wide_write TP=2 H=3840
    call reset_lamport
    lea rax, [rbx + VRAM_SCR_OFF + SCR_BENCH_S]
    mov [r13 + 0x00], rax
    mov dword [r13 + 0x34], (1 << 16)
    lea rax, [rbx + IN_WR_WRITE_LOGIT]
    mov [r13 + 0x38], rax
    lea rax, [rbx + IN_WR_RET_LOGIT]
    mov [r13 + 0x40], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_BENCH_OUT]
    mov [r13 + 0x48], rax
    lea rax, [r12 + VRAM_SCR_OFF + SCR_BENCH_S]
    mov [r14 + 0x00], rax
    mov dword [r14 + 0x34], (1 << 16)
    lea rax, [r12 + IN_WR_WRITE_LOGIT]
    mov [r14 + 0x38], rax
    lea rax, [r12 + IN_WR_RET_LOGIT]
    mov [r14 + 0x40], rax
    lea rax, [r12 + VRAM_SCR_OFF + SCR_BENCH_OUT]
    mov [r14 + 0x48], rax
    lea rdi, [k_ar_wide_write]
    mov rsi, r13
    mov rdx, r14
    mov ecx, 30 * 32
    mov r8d, 32
    mov r9d, 4
    call bench_2gpu_ar
.skip_bench_2gpu:

    ; Slot 5 & 6: k_m5_gdp3_step H=12 B=1 and B=4+snap
    lea rax, [rbx + IN_GDP_Q]
    mov [r13 + 0x00], rax
    lea rax, [rbx + IN_GDP_K]
    mov [r13 + 0x08], rax
    lea rax, [rbx + IN_GDP_V]
    mov [r13 + 0x10], rax
    lea rax, [rbx + IN_GDP_GATE]
    mov [r13 + 0x18], rax
    lea rax, [rbx + IN_GDP_DECAY]
    mov [r13 + 0x20], rax
    lea rax, [rbx + IN_GDP_BETA]
    mov [r13 + 0x28], rax
    lea rax, [rbx + IN_GDP_QW]
    mov [r13 + 0x30], rax
    lea rax, [rbx + IN_GDP_KW]
    mov [r13 + 0x38], rax
    lea rax, [rbx + IN_GDP_VW]
    mov [r13 + 0x40], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_BENCH_GDP_S]
    mov [r13 + 0x48], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_BENCH_GDP_S + 0x10000]
    mov [r13 + 0x50], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_BENCH_GDP_S + 0x20000]
    mov [r13 + 0x58], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_BENCH_GDP_S + 0x30000]
    mov [r13 + 0x60], rax
    lea rax, [rbx + IN_GDP_ALOG]
    mov [r13 + 0x68], rax
    lea rax, [rbx + IN_GDP_DTB]
    mov [r13 + 0x70], rax
    lea rax, [rbx + IN_GDP_ONORM]
    mov [r13 + 0x78], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_BENCH_OUT]
    mov [r13 + 0x80], rax
    mov qword [r13 + 0x88], 0
    mov qword [r13 + 0x90], 0
    mov qword [r13 + 0x98], 0
    mov qword [r13 + 0xA0], 0
    mov dword [r13 + 0xA8], 1
    mov dword [r13 + 0xAC], 12
    lea rdi, [k_gdp3_step]
    mov rsi, r13
    mov edx, 12 * 128
    mov ecx, 128
    mov r8d, 3584
    mov r9d, 5
    call bench_1gpu

    lea rax, [rbx + VRAM_SCR_OFF + SCR_BENCH_OUT + 0x10000]
    mov [r13 + 0x88], rax
    mov dword [r13 + 0xA8], 4
    lea rdi, [k_gdp3_step]
    mov rsi, r13
    mov edx, 12 * 128
    mov ecx, 128
    mov r8d, 3584
    mov r9d, 6
    call bench_1gpu

    ; Slot 7: k_m5_dsa_kv_idx
    lea rax, [rbx + IN_DSA_K]
    mov [r13 + 0x00], rax
    lea rax, [rbx + IN_DSA_V]
    mov [r13 + 0x08], rax
    lea rax, [rbx + IN_DSA_KIDX]
    mov [r13 + 0x10], rax
    lea rax, [rbx + IN_DSA_KIDX_W]
    mov [r13 + 0x18], rax
    lea rax, [rbx + IN_DSA_KIDX_B]
    mov [r13 + 0x20], rax
    lea rax, [rbx + IN_DSA_QIN]
    mov [r13 + 0x28], rax
    lea rax, [rbx + IN_DSA_QLN_W]
    mov [r13 + 0x30], rax
    lea rax, [rbx + IN_DSA_QLN_B]
    mov [r13 + 0x38], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_BENCH_OUT]
    mov [r13 + 0x40], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_KV_KC]
    mov [r13 + 0x48], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_KV_KS]
    mov [r13 + 0x50], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_KV_VC]
    mov [r13 + 0x58], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_KV_VS]
    mov [r13 + 0x60], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_KV_KIC]
    mov [r13 + 0x68], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_KV_KIS]
    mov [r13 + 0x70], rax
    mov dword [r13 + 0x78], 5
    mov dword [r13 + 0x7C], 0
    lea rdi, [k_dsa_kv_idx]
    mov rsi, r13
    mov edx, 512
    mov ecx, 256
    mov r8d, 64
    mov r9d, 7
    call bench_1gpu

    ; Slot 8: k_m5_dsa_score_topk (seq=3000, mode 0)
    lea rax, [rbx + IN_MQA_QIDX]
    mov [r13 + 0x00], rax
    lea rax, [rbx + IN_MQA_WIDX]
    mov [r13 + 0x08], rax
    lea rax, [rbx + IN_MQA_KIDX_C]
    mov [r13 + 0x10], rax
    lea rax, [rbx + IN_MQA_KIDX_S]
    mov [r13 + 0x18], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_BENCH_OUT]
    mov [r13 + 0x20], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_BENCH_OUT + 0x10000]
    mov [r13 + 0x28], rax
    mov dword [r13 + 0x30], 2999
    mov dword [r13 + 0x34], 2048
    mov dword [r13 + 0x38], 1
    mov dword [r13 + 0x3C], 0
    lea rax, [rbx + VRAM_SCR_OFF + 0x200000]
    mov [r13 + 0x40], rax
    mov dword [r13 + 0x48], 12288
    mov dword [r13 + 0x4C], 0
    lea rdi, [k_dsa_score]
    mov rsi, r13
    mov edx, 64 * 256
    mov ecx, 256
    mov r8d, 16384
    mov r9d, 8
    call bench_1gpu

    ; Slot 9: k_m5_dsa_mqa (8H sparse 2048)
    lea rax, [rbx + IN_MQA_Q]
    mov [r13 + 0x00], rax
    lea rax, [rbx + IN_MQA_K_C]
    mov [r13 + 0x08], rax
    lea rax, [rbx + IN_MQA_K_S]
    mov [r13 + 0x10], rax
    lea rax, [rbx + IN_MQA_V_C]
    mov [r13 + 0x18], rax
    lea rax, [rbx + IN_MQA_V_S]
    mov [r13 + 0x20], rax
    lea rax, [rbx + VRAM_OUT_OFF + OUT_IDX_TOPK]
    mov [r13 + 0x28], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_BENCH_OUT]
    mov [r13 + 0x30], rax
    mov dword [r13 + 0x38], 3000
    mov dword [r13 + 0x3C], 2048
    mov qword [r13 + 0x40], 0
    mov qword [r13 + 0x48], 0
    lea rdi, [k_dsa_mqa]
    mov rsi, r13
    mov edx, 8 * 256
    mov ecx, 256
    mov r8d, 8256
    mov r9d, 9
    call bench_1gpu

    ; Slot 10 & 11: k_m5_router_top10 B=1 and B=8 (TP=2)
    lea rax, [rbx + VRAM_SCR_OFF + SCR_BENCH_OUT]
    mov [r13 + 0x00], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_BENCH_OUT + 0x400]
    mov [r13 + 0x08], rax
    lea rax, [rbx + IN_RT_LOGITS]
    mov [r13 + 0x10], rax
    lea rax, [rbx + IN_RT_BIASES]
    mov [r13 + 0x18], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_BENCH_OUT + 0x800]
    mov [r13 + 0x20], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_BENCH_OUT + 0xC00]
    mov [r13 + 0x28], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_BENCH_OUT + 0x1000]
    mov [r13 + 0x30], rax
    mov dword [r13 + 0x38], 1
    mov dword [r13 + 0x3C], 2
    mov dword [r13 + 0x40], 0
    lea rdi, [k_router_top10]
    mov rsi, r13
    mov edx, 256
    mov ecx, 256
    mov r8d, 320
    mov r9d, 10
    call bench_1gpu

    mov dword [r13 + 0x38], 8
    lea rdi, [k_router_top10]
    mov rsi, r13
    mov edx, 256
    mov ecx, 256
    mov r8d, 320
    mov r9d, 11
    call bench_1gpu

    ; Slot 12 & 13: k_m5_dsa_score_topk >8192 BF16-WMMA Mode 0 (S=9013 B=1 and S=131109 B=4)
    lea rax, [rbx + IN_DSA_MID_QIDX]
    mov [r13 + 0x00], rax
    lea rax, [rbx + IN_DSA_MID_WIDX]
    mov [r13 + 0x08], rax
    lea rax, [rbx + IN_DSA_BIG_KIDX_C]
    mov [r13 + 0x10], rax
    lea rax, [rbx + IN_DSA_BIG_KIDX_S]
    mov [r13 + 0x18], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_DSA_BENCH_SC]
    mov [r13 + 0x20], rax
    lea rax, [rbx + VRAM_SCR_OFF + SCR_BENCH_OUT]
    mov [r13 + 0x28], rax
    mov dword [r13 + 0x30], DSA_MID_S - 1
    mov dword [r13 + 0x34], 2048
    mov dword [r13 + 0x38], 1
    mov dword [r13 + 0x3C], 0
    lea rax, [rbx + VRAM_SCR_OFF + SCR_DSA_HIST]
    mov [r13 + 0x40], rax
    mov dword [r13 + 0x48], DSA_MID_STRIDE
    mov dword [r13 + 0x4C], 0
    lea rdi, [k_dsa_score]
    mov rsi, r13
    mov edx, 64 * 256
    mov ecx, 256
    mov r8d, 16384
    mov r9d, 12
    call bench_1gpu

    lea rax, [rbx + IN_DSA_BIG_QIDX]
    mov [r13 + 0x00], rax
    lea rax, [rbx + IN_DSA_BIG_WIDX]
    mov [r13 + 0x08], rax
    mov dword [r13 + 0x30], DSA_BIG_S - 4
    mov dword [r13 + 0x38], 4
    mov dword [r13 + 0x48], DSA_BIG_STRIDE
    lea rdi, [k_dsa_score]
    mov rsi, r13
    mov edx, 64 * 256
    mov ecx, 256
    mov r8d, 16384
    mov r9d, 13
    call bench_1gpu

    ; Write build_nonlin/nonlin_out.bin
    mov edi, AT_FDCWD
    lea rsi, [p_out]
    mov edx, O_WRONLY | O_CREAT | O_TRUNC
    mov r10d, 0644o
    mov eax, SYS_openat
    syscall
    test rax, rax
    js fail_exit
    mov r12, rax
    lea r13, [h_out]
    mov r14, OUT_SIZE
.wr_lp:
    mov edi, r12d
    mov rsi, r13
    mov rdx, r14
    mov eax, SYS_write
    syscall
    test rax, rax
    jle fail_exit
    add r13, rax
    sub r14, rax
    jnz .wr_lp
    mov edi, r12d
    mov eax, SYS_close
    syscall

    call kfd_mgpu_fini
    xor edi, edi
    mov eax, SYS_exit_group
    syscall
