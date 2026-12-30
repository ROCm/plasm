; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/qwen4-stq/qwen4_stq_prefill.asm
; Chunked Prompt Prefill for Qwen4-35B-A3B Sushi 2.0 STQ (gfx1201 & gfx1151)
;
; Exports:
;   qwen4_stq_prefill_init() -> eax (0 ok)
;   qwen4_stq_prefill_chunk(rdi = tok_hist, esi = n, edx = pos0, ecx = n_prompt) -> eax
; ============================================================================

bits 64
default rel

%include "kfd_consts.inc"
%include "qwen4_stq_consts.inc"
%include "pf_abi.inc"

%define PGF(k,f) PFK_PF_GEMM_ %+ k %+ _C %+ PF_C %+ _ %+ f
%define PGGRID(k) PFK_PF_GEMM_ %+ k %+ _C %+ PF_C %+ _GRID_WG
%ifdef GFX1151
%define PFG_BA_GRID PGGRID(BA)
%else
%define PFG_BA_GRID PGGRID(GDN_BA)
%endif

%define PF_SYNC_DISPS           1500

; Per-token strides in prefill activation BO
%define PFS_RES_HC              32768
%define PFS_XN                  32768
%define PFS_XN_Q8               10240
%define PFS_CUR                 8192
%define PFS_CUR_Q8              2560
%define PFS_LO_INJ              2048
%define PFS_LO_Q8               320
%define PFS_HC_GATE             32768
%define PFS_XH_FP16             8192        ; up to K=4096 * 2B
%define PFS_QKVZ                49152
%define PFS_QKV_CONV            32768
%define PFS_BA                  256
%define PFS_GDN_OUT             16384       ; F32[4096]
%define PFS_BLOCK_OUT           8192
%define PFS_QFULL               32768
%define PFS_ATTN_Q              16384
%define PFS_ATTN_GATE           16384
%define PFS_ATTN_K              2048
%define PFS_ATTN_V              2048
%define PFS_ATTN_OUT            16384
%define PFS_IQK                 2560
%define PFS_PLE_KEY             32768
%define PFS_PLE_VAL             8192
%define PFS_PLE_GATED           32768
%define PFS_PLE_NORMED          32768
%define PFS_ROUTER              1024
%define PFS_TOPK                32
%define PFS_EXP_MID             16384       ; F32[8][512]
%define PFS_DN_SLOT             65536       ; F32[8][2048]
%define PFS_MOE_OUT             8192
%define PFS_SHEXP_OUT           8192
%define PFS_SHEXP_GATE          16
%define PFS_SHEXP               2048
%define PFS_MTP_E_Q8            2560
%define PFS_MTP_H_Q8            10240
%define PFS_MTP_EH_Q8           20480
%define PFS_LO_PACK             1040
%define PFS_IQ_Q                2048
%define PFS_IQ_K                512

%define PF_ALIGN(x)             (((x) + 0xFFFF) & ~0xFFFF)
%define PFA_RES_HC              0
%define PFA_XN                  (PFA_RES_HC      + PF_ALIGN(PF_C * PFS_RES_HC))
%define PFA_XN_Q8               (PFA_XN          + PF_ALIGN(PF_C * PFS_XN))
%define PFA_CUR                 (PFA_XN_Q8       + PF_ALIGN(PF_C * PFS_XN_Q8))
%define PFA_CUR_Q8              (PFA_CUR         + PF_ALIGN(PF_C * PFS_CUR))
%define PFA_LO_INJ              (PFA_CUR_Q8      + PF_ALIGN(PF_C * PFS_CUR_Q8))
%define PFA_LO_Q8               (PFA_LO_INJ      + PF_ALIGN(PF_C * PFS_LO_INJ))
%define PFA_HC_GATE             (PFA_LO_Q8       + PF_ALIGN(PF_C * PFS_LO_Q8))
%define PFA_XH_FP16_STRIDE      PF_ALIGN(PF_C * PFS_XH_FP16)
%define PFA_XH_FP16             (PFA_HC_GATE     + PF_ALIGN(PF_C * PFS_HC_GATE))
%define PFA_QKVZ                (PFA_XH_FP16     + 4 * PFA_XH_FP16_STRIDE)
%define PFA_QKV_CONV            (PFA_QKVZ        + PF_ALIGN(PF_C * PFS_QKVZ))
%define PFA_BA                  (PFA_QKV_CONV    + PF_ALIGN(PF_C * PFS_QKV_CONV))
%define PFA_GDN_OUT             (PFA_BA          + PF_ALIGN(PF_C * PFS_BA))
%define PFA_BLOCK_OUT           (PFA_GDN_OUT     + PF_ALIGN(PF_C * PFS_GDN_OUT))
%define PFA_QFULL               (PFA_BLOCK_OUT   + PF_ALIGN(PF_C * PFS_BLOCK_OUT))
%define PFA_ATTN_Q              (PFA_QFULL       + PF_ALIGN(PF_C * PFS_QFULL))
%define PFA_ATTN_GATE           (PFA_ATTN_Q      + PF_ALIGN(PF_C * PFS_ATTN_Q))
%define PFA_ATTN_K              (PFA_ATTN_GATE   + PF_ALIGN(PF_C * PFS_ATTN_GATE))
%define PFA_ATTN_V              (PFA_ATTN_K      + PF_ALIGN(PF_C * PFS_ATTN_K))
%define PFA_ATTN_OUT            (PFA_ATTN_V      + PF_ALIGN(PF_C * PFS_ATTN_V))
%define PFA_IQK                 (PFA_ATTN_OUT    + PF_ALIGN(PF_C * PFS_ATTN_OUT))
%define PFA_PLE_KEY             (PFA_IQK         + PF_ALIGN(PF_C * PFS_IQK))
%define PFA_PLE_VAL             (PFA_PLE_KEY     + PF_ALIGN(PF_C * PFS_PLE_KEY))
%define PFA_PLE_GATED           (PFA_PLE_VAL     + PF_ALIGN(PF_C * PFS_PLE_VAL))
%define PFA_PLE_NORMED          (PFA_PLE_GATED   + PF_ALIGN(PF_C * PFS_PLE_GATED))
%define PFA_ROUTER              (PFA_PLE_NORMED  + PF_ALIGN(PF_C * PFS_PLE_NORMED))
%define PFA_TOPK_IDS            (PFA_ROUTER      + PF_ALIGN(PF_C * PFS_ROUTER))
%define PFA_TOPK_W              (PFA_TOPK_IDS    + PF_ALIGN(PF_C * PFS_TOPK))
%define PFA_TOK_LIST            (PFA_TOPK_W      + PF_ALIGN(PF_C * PFS_TOPK))
%define PFA_SLOT_LIST           (PFA_TOK_LIST    + PF_ALIGN(PF_C * PFS_TOPK))
%define PFA_MOE_META            (PFA_SLOT_LIST   + PF_ALIGN(PF_C * PFS_TOPK))
; Inside PFA_MOE_META (64 KiB, all 4 KiB-aligned for PF_U_MAX <= 512):
%define PFMO_UNIQ_CNT           0x0000
%define PFMO_UNIQ_OFF           0x1000
%define PFMO_G_PTRS             0x2000
%define PFMO_U_PTRS             0x3000
%define PFMO_D_PTRS             0x4000
%define PFMO_G_SUH              0x5000
%define PFMO_G_SVH              0x6000
%define PFMO_U_SUH              0x7000
%define PFMO_U_SVH              0x8000
%define PFMO_D_SUH              0x9000
%define PFMO_D_SVH              0xA000
%define PFMO_G_N                0xB000
%define PFMO_U_N                0xC000
%define PFMO_D_N                0xD000

%define PFA_EXP_MID             (PFA_MOE_META    + 0x10000)
%define PFA_DN_SLOT             (PFA_EXP_MID     + PF_ALIGN(PF_C * PFS_EXP_MID))
%define PFA_MOE_OUT             (PFA_DN_SLOT     + PF_ALIGN(PF_C * PFS_DN_SLOT))
%define PFA_SHEXP_OUT           (PFA_MOE_OUT     + PF_ALIGN(PF_C * PFS_MOE_OUT))
%define PFA_SHEXP_GATE          (PFA_SHEXP_OUT   + PF_ALIGN(PF_C * PFS_SHEXP_OUT))
%define PFA_SHEXP_G             (PFA_SHEXP_GATE  + PF_ALIGN(PF_C * PFS_SHEXP_GATE))
%define PFA_SHEXP_U             (PFA_SHEXP_G     + PF_ALIGN(PF_C * PFS_SHEXP))
%define PFA_SHEXP_MID           (PFA_SHEXP_U     + PF_ALIGN(PF_C * PFS_SHEXP))
%define PFA_MTP_E_Q8            (PFA_SHEXP_MID   + PF_ALIGN(PF_C * PFS_SHEXP))
%define PFA_MTP_H_Q8            (PFA_MTP_E_Q8    + PF_ALIGN(PF_C * PFS_MTP_E_Q8))
%define PFA_MTP_EH_Q8           (PFA_MTP_H_Q8    + PF_ALIGN(PF_C * PFS_MTP_H_Q8))
%define PFA_DUMMY               (PFA_MTP_EH_Q8   + PF_ALIGN(PF_C * PFS_MTP_EH_Q8))
%define PFA_LO_PACK             (PFA_DUMMY       + PF_ALIGN(PF_C * 8192))
%define PFA_IQ_Q                (PFA_LO_PACK     + PF_ALIGN(PF_C * PFS_LO_PACK))
%define PFA_IQ_K                (PFA_IQ_Q        + PF_ALIGN(PF_C * PFS_IQ_Q))
%define PFA_ENORM4              (PFA_IQ_K        + PF_ALIGN(PF_C * PFS_IQ_K))
%define PF_BO_SIZE              (PFA_ENORM4      + 0x10000)

%define PFH_EMB                 0
%define PFH_PLE                 PF_ALIGN((PF_C + 1) * 8192)
%define PF_HOST_SIZE            (PFH_PLE + PF_ALIGN(PF_C * 8192))
%define PF_GDN_LDS              20736

%define kfd_enqueue kfd_enqueue_checked
extern kfd_enqueue
extern kfd_batch_abort
extern kfd_alloc
extern kfd_kick
extern kfd_sync
extern kfd_print_str
extern kfd_print_hex64

extern qwen4_stq_embed_token
extern qwen4_stq_ple_lookup
extern qwen4_stq_ple_lookup_batch
extern qwen4_stq_spec1_params
extern qwen4_stq_run_lm_head_from_hc
extern qwen4_stq_reset_ka
extern qwen4_stq_prof_mark
extern qwen4_stq_prof_acc
extern g_profile
extern g_opt_mtp

extern g_layers
extern g_ple_key
extern g_ple_val
extern g_ple_nk
extern g_ple_nq
extern g_ple_nc
extern g_ple_conv
extern g_mtp_enorm
extern g_mtp_hnorm
extern g_mtp_eh_proj
extern g_trunk_win_mask
extern g_exp_flags
extern g_has_mtp
extern g_has_ple

extern g_state
extern g_arena
extern g_kva
extern g_ka_ptr
extern g_ctx
extern g_ctx_max_seq
extern g_ctx_npool_cap
extern g_ctx_layer_stride
extern g_ctx_v_off
extern g_ctx_ik_off
extern g_ctx_ip_off
extern g_ctx_scores_off
extern g_gdn_cur
extern g_conv_cur
extern g_ple_cur
extern g_total_gpu_bytes

section .rodata
m_pf_err:       db '[QWEN4-STQ] FATAL prefill error code=0x',0
m_pf_nl:        db 10,0

section .bss
align 16
global g_pf_bo
global g_pf_host
g_pf_bo:        resq 1
g_pf_host:      resq 1
g_pf_host_base: resq 1
pf_host_idx:    resd 1
pf_gpu_inflight: resd 1
pf_inited:      resd 1
pf_ndisp:       resd 1
pf_tok:         resq 1
pf_n:           resd 1
pf_pos0:        resd 1
pf_nprompt:     resd 1
pf_m:           resd 1
pf_final:       resd 1

; Scratch args for pf_spec1_wmma
pfs_y:          resq 1
pfs_tr:         resq 1
pfs_x:          resq 1
pfs_suh:        resq 1
pfs_svh:        resq 1
pfs_n:          resd 1
pfs_k:          resd 1
pfs_b:          resd 1
pfs_ys:         resd 1
pfs_rate:       resd 1
pfs_bar:        resd 1

section .text
global qwen4_stq_prefill_init
global qwen4_stq_prefill_chunk

pf_fatal:
    push rdi
    lea rdi, [m_pf_err]
    call kfd_print_str
    pop rdi
    call kfd_print_hex64
    lea rdi, [m_pf_nl]
    call kfd_print_str
    mov edi, 1
    mov eax, SYS_exit_group
    syscall

%macro PF_KA 1
    mov %1, [g_ka_ptr]
    add qword [g_ka_ptr], KSLOT_KERNARG_STRIDE
%endmacro

; PF_ENQ kid, grid_x, block_x, lds, bar (kernarg in r9)
%macro PF_ENQ 5
    lea rdi, [g_kva]
    mov rdi, [rdi + (%1) * 8]
    mov rsi, r9
    mov edx, %2
    mov ecx, %3
    mov r8d, %4
    mov r9d, %5
    call pf_enq
%endmacro

%macro GRID_ROWS 1
    mov edx, r12d
    imul edx, edx, (%1)
%endmacro

pf_enq:
    inc dword [pf_ndisp]
    jmp kfd_enqueue

pf_sync:
    sub rsp, 8
    call kfd_sync
    test eax, eax
    js kfd_batch_abort
    call qwen4_stq_reset_ka
    mov dword [pf_ndisp], 0
    add rsp, 8
    ret

pf_maybe_sync:
    cmp dword [pf_ndisp], PF_SYNC_DISPS
    jae pf_sync
    ret

%macro PF_PROF_MARK 0
    cmp dword [g_profile], 0
    je %%skip
    call qwen4_stq_prof_mark
%%skip:
%endmacro

%macro PF_PROF_ACC 2
    cmp dword [g_profile], 0
    je %%skip
    mov edi, %1
    mov esi, %2
    call qwen4_stq_prof_acc
%%skip:
%endmacro

; ============================================================================
; qwen4_stq_prefill_init() -> eax (0 ok)
; ============================================================================
qwen4_stq_prefill_init:
    cmp dword [pf_inited], 0
    jne .ok
    push rbx

    mov rdi, PF_BO_SIZE
    mov rsi, KFD_ALLOC_VRAM_PUBLIC
    call kfd_alloc
    test rax, rax
    jz .err
    mov [g_pf_bo], rax
    add qword [g_total_gpu_bytes], PF_BO_SIZE

    mov rdi, (PF_HOST_SIZE * 2)
    mov rsi, KFD_ALLOC_GTT_COHERENT
    call kfd_alloc
    test rax, rax
    jz .err
    mov [g_pf_host_base], rax
    mov [g_pf_host], rax
    mov dword [pf_host_idx], 0
    mov dword [pf_gpu_inflight], 0
    add qword [g_total_gpu_bytes], (PF_HOST_SIZE * 2)

    ; Repeat g_mtp_enorm 4x into PFA_ENORM4 for k_hc_norm on 1-group MTP embed rows
    cmp dword [g_has_mtp], 0
    je .done_enorm
    call qwen4_stq_reset_ka
    mov dword [pf_ndisp], 0
    mov rbx, [g_pf_bo]
%assign _c 0
%rep 4
    PF_KA r9
    lea rax, [rbx + PFA_ENORM4 + _c * 8192]
    mov [r9 + 0x00], rax
    mov rax, [g_mtp_enorm]
    mov [r9 + 0x08], rax
    mov dword [r9 + 0x10], Q4_N_EMBD
    PF_ENQ KID_COPY_F32, (Q4_N_EMBD / 4), 256, 0, 1
%assign _c (_c + 1)
%endrep
    call pf_sync
.done_enorm:
    mov dword [pf_inited], 1
    pop rbx
.ok:
    xor eax, eax
    ret
.err:
    mov rdi, 0xF001
    jmp pf_fatal

; ============================================================================
; pf_had128_slot(rdi=x_f32, rsi=suh, edx=K, ecx=B, r8d=slot(0..3), r9d=bar)
; Runs H128(x*suh) into PFA_XH_FP16 + slot * PFA_XH_FP16_STRIDE.
; ============================================================================
pf_had128_slot:
    push r12
    push r13
    push r14
    mov r12d, ecx                   ; B
    mov r13d, edx                   ; K
    mov r14d, r9d                   ; bar
    mov eax, r8d
    imul rax, rax, PFA_XH_FP16_STRIDE
    lea r10, [rbx + PFA_XH_FP16 + rax]
    PF_KA r9
    mov [r9 + 0x00], r10
    mov [r9 + 0x08], rdi
    mov [r9 + 0x10], rsi
    mov [r9 + 0x18], r12d
    mov [r9 + 0x1C], r13d
    mov dword [r9 + 0x20], 1
    mov dword [r9 + 0x24], 0
    mov dword [r9 + 0x28], 0
    mov dword [r9 + 0x2C], 0
    mov eax, r13d
    shr eax, 7
    imul eax, r12d
    add eax, 3
    shr eax, 2
    shl eax, 7
    PF_ENQ KID_PF_HAD128_SUH, eax, 128, 0, r14d
    pop r14
    pop r13
    pop r12
    ret

; pf_spec1_wmma_from_slot: runs WMMA SPEC1 reading PFA_XH_FP16 + r8d * PFA_XH_FP16_STRIDE
; Uses pfs_y, pfs_tr, pfs_svh, pfs_n, pfs_k, pfs_b, pfs_ys, pfs_rate, pfs_bar.
; Falls back to pf_spec1_wmma if rate != 96 and rate != 64.
pf_spec1_wmma_from_slot:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov eax, [pfs_rate]
    cmp eax, 96
    je .go_slot
    cmp eax, 64
    je .go_slot
    call pf_spec1_wmma
    jmp .ret
.go_slot:
    mov rbx, [g_pf_bo]
    mov r12d, r8d                   ; slot
    mov edi, eax
    mov esi, [g_trunk_win_mask]
    call qwen4_stq_spec1_params
    mov rdx, rax
    shr rdx, 32

    PF_KA r9
    mov rcx, [pfs_y]
    mov [r9 + 0x00], rcx
    mov rcx, [pfs_tr]
    mov [r9 + 0x08], rcx
    mov ecx, r12d
    imul rcx, rcx, PFA_XH_FP16_STRIDE
    lea rcx, [rbx + PFA_XH_FP16 + rcx]
    mov [r9 + 0x10], rcx
    mov rcx, [pfs_svh]
    mov [r9 + 0x18], rcx
    mov r14d, [pfs_n]
    mov [r9 + 0x20], r14d
    mov r13d, [pfs_k]
    mov [r9 + 0x24], r13d
    mov r12d, [pfs_b]
    mov [r9 + 0x28], r12d
    mov ecx, [pfs_ys]
    mov [r9 + 0x2C], ecx
    mov dword [r9 + 0x30], 0
    mov dword [r9 + 0x34], 1
    mov dword [r9 + 0x38], 1
    mov dword [r9 + 0x3C], 0
    mov [r9 + 0x40], eax
    mov [r9 + 0x44], edx
    mov eax, [g_trunk_win_mask]
    mov [r9 + 0x48], eax
    mov dword [r9 + 0x4C], 0
    mov dword [r9 + 0x50], 0
    mov dword [r9 + 0x54], 0
    mov qword [r9 + 0x58], 0

    lea eax, [r12d + 63]
    shr eax, 6
    mov ecx, r14d
    shr ecx, 7
    imul eax, ecx
    shl eax, 8
    mov edi, KID_PF_SPEC1_N96
    cmp dword [pfs_rate], 96
    je .enq_s
    mov edi, KID_PF_SPEC1_N64
.enq_s:
    lea rcx, [g_kva]
    mov rdi, [rcx + rdi * 8]
    mov rsi, r9
    mov edx, eax
    mov ecx, 256
    mov r8d, 8192
    mov r9d, [pfs_bar]
    call pf_enq
.ret:
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; PF_SPEC1_WMMA_SLOT y, tr, x, suh, svh, N, K, B, ys, rate, slot, bar
%macro PF_SPEC1_WMMA_SLOT 12
    mov rax, %1
    mov [pfs_y], rax
    mov rax, %2
    mov [pfs_tr], rax
    mov rax, %3
    mov [pfs_x], rax
    mov rax, %4
    mov [pfs_suh], rax
    mov rax, %5
    mov [pfs_svh], rax
    mov eax, %6
    mov [pfs_n], eax
    mov eax, %7
    mov [pfs_k], eax
    mov eax, %8
    mov [pfs_b], eax
    mov eax, %9
    mov [pfs_ys], eax
    mov eax, %10
    mov [pfs_rate], eax
    mov eax, %12
    mov [pfs_bar], eax
    mov r8d, %11
    call pf_spec1_wmma_from_slot
%endmacro

; ============================================================================
; pf_spec1_wmma: run H128(x*suh) + WMMA SPEC1 (n=96/64) or GEMV fallback.
; Reads pfs_* globals. Preserves rbx, r12..r15.
; ============================================================================
pf_spec1_wmma:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 8
    mov rbx, [g_pf_bo]
    call pf_maybe_sync

    mov eax, [pfs_rate]
    cmp eax, 96
    je .use_wmma
    cmp eax, 64
    je .use_wmma
    jmp .fallback_gemv

.use_wmma:
    ; 1. k_dsv41_had128_suh_batch(out_fp16=PFA_XH_FP16, x_f32=pfs_x, suh=pfs_suh, B, K, G=1)
    PF_KA r9
    lea rcx, [rbx + PFA_XH_FP16]
    mov [r9 + 0x00], rcx
    mov rcx, [pfs_x]
    mov [r9 + 0x08], rcx
    mov rcx, [pfs_suh]
    mov [r9 + 0x10], rcx
    mov r12d, [pfs_b]
    mov [r9 + 0x18], r12d
    mov r13d, [pfs_k]
    mov [r9 + 0x1C], r13d
    mov dword [r9 + 0x20], 1
    mov dword [r9 + 0x24], 0
    mov dword [r9 + 0x28], 0
    mov dword [r9 + 0x2C], 0
    ; grid_x = ceil(B * (K / 128) / 4) * 128
    mov eax, r13d
    shr eax, 7
    imul eax, r12d
    add eax, 3
    shr eax, 2
    shl eax, 7
    mov r14d, [pfs_bar]
    PF_ENQ KID_PF_HAD128_SUH, eax, 128, 0, r14d

    ; 2. k_stq_spec1_{n96,n64}_wmma_pf
    mov edi, [pfs_rate]
    mov esi, [g_trunk_win_mask]
    call qwen4_stq_spec1_params
    mov rdx, rax
    shr rdx, 32

    PF_KA r9
    mov rcx, [pfs_y]
    mov [r9 + 0x00], rcx
    mov rcx, [pfs_tr]
    mov [r9 + 0x08], rcx
    lea rcx, [rbx + PFA_XH_FP16]
    mov [r9 + 0x10], rcx
    mov rcx, [pfs_svh]
    mov [r9 + 0x18], rcx
    mov r14d, [pfs_n]
    mov [r9 + 0x20], r14d
    mov [r9 + 0x24], r13d
    mov [r9 + 0x28], r12d
    mov ecx, [pfs_ys]
    mov [r9 + 0x2C], ecx
    mov dword [r9 + 0x30], 0
    mov dword [r9 + 0x34], 1
    mov dword [r9 + 0x38], 1
    mov dword [r9 + 0x3C], 0
    mov [r9 + 0x40], eax            ; mult
    mov [r9 + 0x44], edx            ; mask
    mov eax, [g_trunk_win_mask]
    mov [r9 + 0x48], eax
    mov dword [r9 + 0x4C], 0        ; pack order
    mov dword [r9 + 0x50], 0
    mov dword [r9 + 0x54], 0
    mov qword [r9 + 0x58], 0

    ; grid_x = ceil(B/64) * (N/128) * 256
    lea eax, [r12d + 63]
    shr eax, 6
    mov ecx, r14d
    shr ecx, 7
    imul eax, ecx
    shl eax, 8
    mov edi, KID_PF_SPEC1_N96
    cmp dword [pfs_rate], 96
    je .go_wmma
    mov edi, KID_PF_SPEC1_N64
.go_wmma:
    lea rcx, [g_kva]
    mov rdi, [rcx + rdi * 8]
    mov rsi, r9
    mov edx, eax
    mov ecx, 256
    mov r8d, 8192
    mov r9d, 1
    call pf_enq
    jmp .ret

.fallback_gemv:
    ; Generic fallback for rates other than 64/96 (batches of up to 8 rows)
    mov edi, [pfs_rate]
    mov esi, [g_trunk_win_mask]
    call qwen4_stq_spec1_params
    mov r13, rax                    ; lo=mult, hi=mask
    xor r12d, r12d                  ; row offset
.fb_lp:
    mov eax, [pfs_b]
    sub eax, r12d
    jbe .ret
    mov r14d, 8
    cmp eax, r14d
    cmovb r14d, eax                 ; nr in 1..8
    call pf_maybe_sync
    PF_KA r9
    mov eax, [pfs_ys]
    test eax, eax
    jnz .fb_ys_ok
    mov eax, [pfs_n]
    shl eax, 2
.fb_ys_ok:
    imul rax, r12
    add rax, [pfs_y]
    mov [r9 + 0x00], rax
    mov rax, [pfs_tr]
    mov [r9 + 0x08], rax
    mov eax, [pfs_k]
    shl eax, 2
    imul rax, r12
    add rax, [pfs_x]
    mov [r9 + 0x10], rax
    mov rax, [pfs_suh]
    mov [r9 + 0x18], rax
    mov rax, [pfs_svh]
    mov [r9 + 0x20], rax
    mov eax, [pfs_n]
    mov [r9 + 0x28], eax
    mov eax, [pfs_k]
    mov [r9 + 0x2C], eax
    mov eax, [pfs_rate]
    mov [r9 + 0x30], eax
    mov [r9 + 0x34], r14d
    mov [r9 + 0x38], r13d
    mov rax, r13
    shr rax, 32
    mov [r9 + 0x3C], eax
    mov eax, [g_trunk_win_mask]
    mov [r9 + 0x40], eax
    mov dword [r9 + 0x44], 1
    mov dword [r9 + 0x48], 0
    mov eax, [pfs_ys]
    mov [r9 + 0x4C], eax
    mov dword [r9 + 0x50], 0
    mov dword [r9 + 0x54], 0
    mov qword [r9 + 0x58], 0
    mov edx, [pfs_n]
    shl edx, 1                      ; (N / 128) * 256
    xor eax, eax
    test r12d, r12d
    jnz .fb_nb
    mov eax, [pfs_bar]
.fb_nb:
    PF_ENQ KID_STQ_SPEC1_GEMV, edx, 256, 4096, eax
    add r12d, r14d
    jmp .fb_lp

.ret:
    add rsp, 8
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Helper macro to invoke pf_spec1_wmma:
; PF_SPEC1 y, tr, x, suh, svh, N, K, B, ys, rate, bar
%macro PF_SPEC1 11
    mov rax, %1
    mov [pfs_y], rax
    mov rax, %2
    mov [pfs_tr], rax
    mov rax, %3
    mov [pfs_x], rax
    mov rax, %4
    mov [pfs_suh], rax
    mov rax, %5
    mov [pfs_svh], rax
    mov eax, %6
    mov [pfs_n], eax
    mov eax, %7
    mov [pfs_k], eax
    mov eax, %8
    mov [pfs_b], eax
    mov eax, %9
    mov [pfs_ys], eax
    mov eax, %10
    mov [pfs_rate], eax
    mov eax, %11
    mov [pfs_bar], eax
    call pf_spec1_wmma
%endmacro

; ============================================================================
; pf_hc_mix(rdi=norm_w, rsi=down_w, rdx=up_w), rows in r12d
; PFA_RES_HC -> PFA_CUR + PFA_CUR_Q8
; ============================================================================
pf_hc_mix:
    push r13
    push r14
    push r15
    mov r13, rsi                    ; down_w (Q8_0 260 x 8192)
    mov r14, rdx                    ; up_w   (Q8_0 8192 x 256)
    mov r15, rdi                    ; norm_w
    call pf_maybe_sync

    ; 1. k_hc_norm -> PFA_XN + PFA_XN_Q8
    PF_KA r9
    lea rax, [rbx + PFA_XN]
    mov [r9 + 0x00], rax
    lea rax, [rbx + PFA_RES_HC]
    mov [r9 + 0x08], rax
    mov [r9 + 0x10], r15
    mov dword [r9 + 0x18], Q4_N_EMBD
    mov dword [r9 + 0x1C], Q4_RMS_EPS_F32
    lea rax, [rbx + PFA_XN_Q8]
    mov [r9 + 0x20], rax
    GRID_ROWS (4 * 256)
    PF_ENQ KID_HC_NORM, edx, 256, 1024, 1

    ; 2. pf_gemm_hc_dn_c256: PFA_XN_Q8 -> PFA_LO_INJ (gfx1201 ldy=2048; gfx1151 ldy=1040 + rowcopy)
    PF_KA r9
    lea rax, [rbx + PFA_XN_Q8]
    mov [r9 + 0x00], rax
    mov [r9 + 0x08], r12d
    mov dword [r9 + 0x0C], 0
    mov [r9 + 0x10], r13
%ifdef GFX1151
    lea rax, [rbx + PFA_LO_PACK]
%else
    lea rax, [rbx + PFA_LO_INJ]
%endif
    mov [r9 + 0x18], rax
    PF_ENQ KID_PFG_HC_DN, (PGGRID(HC_DN) * 128), 128, 0, 1
%ifdef GFX1151
    PF_KA r9
    lea rax, [rbx + PFA_LO_INJ]
    mov [r9 + 0x00], rax
    lea rax, [rbx + PFA_LO_PACK]
    mov [r9 + 0x08], rax
    mov dword [r9 + 0x10], PFS_LO_INJ
    mov dword [r9 + 0x14], PFS_LO_PACK
    mov dword [r9 + 0x18], (PFS_LO_PACK / 16)
    GRID_ROWS 256
    PF_ENQ KID_PF_ROWCOPY, edx, 256, 0, 1
%endif

    ; 3. k_scale_silu: PFA_LO_INJ -> PFA_LO_Q8
    PF_KA r9
    lea rax, [rbx + PFA_LO_Q8]
    mov [r9 + 0x00], rax
    lea rax, [rbx + PFA_LO_INJ]
    mov [r9 + 0x08], rax
    mov dword [r9 + 0x10], Q4_HC_LR
    GRID_ROWS 256
    PF_ENQ KID_SCALE_SILU, edx, 256, 0, 1

    ; 4. pf_gemm_hc_up_c256: PFA_LO_Q8 -> PFA_HC_GATE
    PF_KA r9
    lea rax, [rbx + PFA_LO_Q8]
    mov [r9 + 0x00], rax
    mov [r9 + 0x08], r12d
    mov dword [r9 + 0x0C], 0
    mov [r9 + 0x10], r14
    lea rax, [rbx + PFA_HC_GATE]
    mov [r9 + 0x18], rax
    PF_ENQ KID_PFG_HC_UP, (PGGRID(HC_UP) * 128), 128, 0, 1

    ; 5. k_hc_pre_mix: PFA_XN + PFA_HC_GATE -> PFA_CUR + PFA_CUR_Q8
    PF_KA r9
    lea rax, [rbx + PFA_CUR]
    mov [r9 + 0x00], rax
    lea rax, [rbx + PFA_XN]
    mov [r9 + 0x08], rax
    lea rax, [rbx + PFA_HC_GATE]
    mov [r9 + 0x10], rax
    lea rax, [rbx + PFA_CUR_Q8]
    mov [r9 + 0x18], rax
    GRID_ROWS Q4_N_EMBD
    PF_ENQ KID_HC_PRE_MIX, edx, 256, 0, 1

    pop r15
    pop r14
    pop r13
    ret

; ============================================================================
; pf_ple_block: layer-1 PLE over r12d rows
; ============================================================================
pf_ple_block:
    sub rsp, 8
    cmp dword [g_has_ple], 0
    je .ret
    ; Stage GTT PFH_PLE -> VRAM PFA_QKVZ (dead at layer 1 entry)
    PF_KA r9
    lea rax, [rbx + PFA_QKVZ]
    mov [r9 + 0x00], rax
    mov rax, [g_pf_host]
    add rax, PFH_PLE
    mov [r9 + 0x08], rax
    mov eax, r12d
    shl eax, 11
    mov [r9 + 0x10], eax
    GRID_ROWS (Q4_N_EMBD / 4)
    PF_ENQ KID_COPY_F32, edx, 256, 0, 1

    ; pf_gemm_bf16_ple_c256: key (8192x2048) + val (2048x2048)
    PF_KA r9
    lea rax, [rbx + PFA_QKVZ]
    mov [r9 + 0x00], rax
    mov [r9 + 0x08], r12d
    mov dword [r9 + 0x0C], 0
    mov rax, [g_ple_key]
    mov [r9 + 0x10], rax
    lea rax, [rbx + PFA_PLE_KEY]
    mov [r9 + 0x18], rax
    mov rax, [g_ple_val]
    mov [r9 + 0x20], rax
    lea rax, [rbx + PFA_PLE_VAL]
    mov [r9 + 0x28], rax
    PF_ENQ KID_PFG_PLE, (PGGRID(BF16_PLE) * 128), 128, 0, 1

    ; norm_key + norm_query
    PF_KA r9
    lea rax, [rbx + PFA_XN]
    mov [r9 + 0x00], rax
    lea rax, [rbx + PFA_PLE_KEY]
    mov [r9 + 0x08], rax
    mov rax, [g_ple_nk]
    mov [r9 + 0x10], rax
    mov dword [r9 + 0x18], Q4_N_EMBD
    mov dword [r9 + 0x1C], Q4_RMS_EPS_F32
    mov qword [r9 + 0x20], 0
    GRID_ROWS (4 * 256)
    PF_ENQ KID_HC_NORM, edx, 256, 1024, 1

    PF_KA r9
    lea rax, [rbx + PFA_HC_GATE]
    mov [r9 + 0x00], rax
    lea rax, [rbx + PFA_RES_HC]
    mov [r9 + 0x08], rax
    mov rax, [g_ple_nq]
    mov [r9 + 0x10], rax
    mov dword [r9 + 0x18], Q4_N_EMBD
    mov dword [r9 + 0x1C], Q4_RMS_EPS_F32
    mov qword [r9 + 0x20], 0
    GRID_ROWS (4 * 256)
    PF_ENQ KID_HC_NORM, edx, 256, 1024, 0

    ; pf_misc_ple_gate
    PF_KA r9
    lea rax, [rbx + PFA_PLE_GATED]
    mov [r9 + 0x00], rax
    lea rax, [rbx + PFA_XN]
    mov [r9 + 0x08], rax
    lea rax, [rbx + PFA_HC_GATE]
    mov [r9 + 0x10], rax
    lea rax, [rbx + PFA_PLE_VAL]
    mov [r9 + 0x18], rax
    GRID_ROWS (4 * 256)
    PF_ENQ KID_PF_PLE_GATE, edx, 256, 32, 1

    ; norm_conv
    PF_KA r9
    lea rax, [rbx + PFA_PLE_NORMED]
    mov [r9 + 0x00], rax
    lea rax, [rbx + PFA_PLE_GATED]
    mov [r9 + 0x08], rax
    mov rax, [g_ple_nc]
    mov [r9 + 0x10], rax
    mov dword [r9 + 0x18], Q4_N_EMBD
    mov dword [r9 + 0x1C], Q4_RMS_EPS_F32
    mov qword [r9 + 0x20], 0
    GRID_ROWS (4 * 256)
    PF_ENQ KID_HC_NORM, edx, 256, 1024, 1

    ; pf_misc_ple_conv mode 0 (dilated conv + add) then mode 1 (update ple_hist)
%assign _md 0
%rep 2
    PF_KA r9
    lea rax, [rbx + PFA_RES_HC]
    mov [r9 + 0x00], rax
    lea rax, [rbx + PFA_PLE_GATED]
    mov [r9 + 0x08], rax
    lea rax, [rbx + PFA_PLE_NORMED]
    mov [r9 + 0x10], rax
    mov rax, [g_ple_cur]
    mov [r9 + 0x18], rax
    mov rax, [g_ple_conv]
    mov [r9 + 0x20], rax
    mov [r9 + 0x28], r12d
    mov dword [r9 + 0x2C], _md
  %if _md == 0
    GRID_ROWS 2048
  %else
    mov edx, 2048
  %endif
    PF_ENQ KID_PF_PLE_CONV, edx, 256, 0, 1
%assign _md (_md + 1)
%endrep
.ret:
    add rsp, 8
    ret

; ============================================================================
; pf_qsa_block(r15 = layer, ecx = with_attn (1 trunk, 0 MTP KV-only))
; Expects PFA_QFULL/PFA_ATTN_K/PFA_ATTN_V/PFA_IQK populated for r12d rows at r13d pos0.
; ============================================================================
pf_qsa_block:
    push rbp
    push r14
    sub rsp, 24
    mov [rsp + 0], ecx              ; with_attn
    ; Compute layer ctx base -> r14
    mov eax, [r15 + Q4StqLayer.state_idx]
    imul rax, [g_ctx_layer_stride]
    add rax, [g_ctx]
    mov r14, rax
    mov rbp, [g_state]              ; ACT_QSA_* scratch

    ; ncols = max(64, pad64((pos0 + r12d) >> 2 + 64))
    lea eax, [r13d + r12d]
    cmp eax, [g_ctx_max_seq]
    ja .e_seq
    shr eax, 2
    add eax, 64
    and eax, ~63
    mov ecx, 64
    cmp eax, ecx
    cmovb eax, ecx
    mov [rsp + 4], eax              ; ncols

    ; 1. k_qsa_qk_rope
    PF_KA r9
    lea rax, [rbx + PFA_ATTN_Q]
    mov [r9 + KA_QR_Q_OUT], rax
    lea rax, [rbx + PFA_ATTN_GATE]
    mov [r9 + KA_QR_GATE_OUT], rax
    lea rax, [rbx + PFA_QFULL]
    mov [r9 + KA_QR_QFULL], rax
    lea rax, [rbx + PFA_ATTN_K]
    mov [r9 + KA_QR_K_IN], rax
    lea rax, [rbx + PFA_ATTN_V]
    mov [r9 + KA_QR_V_IN], rax
    mov [r9 + KA_QR_K_CACHE], r14
    mov rax, [g_ctx_v_off]
    add rax, r14
    mov [r9 + KA_QR_V_CACHE], rax
    mov rax, [r15 + Q4StqLayer.aux0]
    mov [r9 + KA_QR_Q_NORM], rax
    mov rax, [r15 + Q4StqLayer.aux1]
    mov [r9 + KA_QR_K_NORM], rax
    mov [r9 + KA_QR_POS0], r13d
    mov [r9 + KA_QR_NROWS], r12d
    GRID_ROWS (18 * 32)
    PF_ENQ KID_QSA_QK_ROPE, edx, 32, 0, 1

    ; 2. k_qsa_iprep (multi-WG if pos0 is 4-aligned, else sequential 8-row WGs)
    test r13d, 3
    jnz .iprep_seq
    PF_KA r9
    lea rax, [rbx + PFA_IQK]
    mov [r9 + KA_IP_IQK], rax
    lea rax, [rbp + ACT_QSA_IQ]
    mov [r9 + KA_IP_IQ_OUT], rax
    mov rax, [g_ctx_ik_off]
    add rax, r14
    mov [r9 + KA_IP_IK], rax
    mov rax, [g_ctx_ip_off]
    add rax, r14
    mov [r9 + KA_IP_IP], rax
    mov rax, [r15 + Q4StqLayer.aux2]
    mov [r9 + KA_IP_Q_NORM], rax
    mov rax, [r15 + Q4StqLayer.aux3]
    mov [r9 + KA_IP_K_NORM], rax
    mov [r9 + KA_IP_POS0], r13d
    mov [r9 + KA_IP_NROWS], r12d
    lea edx, [r12d + 7]
    shr edx, 3
    shl edx, 8
    PF_ENQ KID_QSA_IPREP, edx, 256, 4096, 1
    jmp .iprep_done

.iprep_seq:
    mov dword [rsp + 8], 0
.ip_lp:
    mov eax, [rsp + 8]
    mov ecx, r12d
    sub ecx, eax
    jbe .iprep_done
    mov edx, 8
    cmp ecx, edx
    cmova ecx, edx
    mov [rsp + 12], ecx
    call pf_maybe_sync
    mov r10d, [rsp + 8]
    lea r11d, [r13d + r10d]
    PF_KA r9
    imul eax, r10d, PFS_IQK
    lea rdx, [rbx + PFA_IQK + rax]
    mov [r9 + KA_IP_IQK], rdx
    mov eax, r10d
    shl eax, 11
    lea rdx, [rbp + ACT_QSA_IQ + rax]
    mov [r9 + KA_IP_IQ_OUT], rdx
    mov rdx, [g_ctx_ik_off]
    add rdx, r14
    mov [r9 + KA_IP_IK], rdx
    mov rdx, [g_ctx_ip_off]
    add rdx, r14
    mov [r9 + KA_IP_IP], rdx
    mov rdx, [r15 + Q4StqLayer.aux2]
    mov [r9 + KA_IP_Q_NORM], rdx
    mov rdx, [r15 + Q4StqLayer.aux3]
    mov [r9 + KA_IP_K_NORM], rdx
    mov [r9 + KA_IP_POS0], r11d
    mov ecx, [rsp + 12]
    mov [r9 + KA_IP_NROWS], ecx
    PF_ENQ KID_QSA_IPREP, 256, 256, 4096, 1
    mov eax, [rsp + 12]
    add [rsp + 8], eax
    jmp .ip_lp

.iprep_done:
    cmp dword [rsp + 0], 0
    je .done

    ; 3. Score + TopK in <=64-row groups whenever nv_max > QSA_DENSE_NV
    mov dword [rsp + 8], 0
.grp_lp:
    mov r10d, [rsp + 8]
    mov eax, r12d
    sub eax, r10d
    jbe .run_attn
    mov ecx, QSA_B_MAX
    cmp eax, ecx
    cmova eax, ecx
    mov [rsp + 12], eax             ; nr
    lea r11d, [r13d + r10d]
    lea eax, [r11d + eax]
    shr eax, 2                      ; nv_max
    cmp eax, QSA_DENSE_NV
    jbe .grp_next

    ; k_qsa_score
    mov [rsp + 16], eax             ; save nv_max
    call pf_maybe_sync
    PF_KA r9
    mov eax, [rsp + 16]
    mov r10d, [rsp + 8]
    lea r11d, [r13d + r10d]
    mov ecx, r10d
    shl ecx, 11
    lea rdx, [rbp + ACT_QSA_IQ + rcx]
    mov [r9 + KA_SC_IQ], rdx
    mov rdx, [g_ctx_ip_off]
    add rdx, r14
    mov [r9 + KA_SC_IP], rdx
    mov rdx, [g_ctx_scores_off]
    add rdx, [g_ctx]
    mov [r9 + KA_SC_SCORES], rdx
    mov [r9 + KA_SC_POS0], r11d
    mov ecx, [rsp + 12]
    mov [r9 + KA_SC_NROWS], ecx
    mov ecx, [g_ctx_npool_cap]
    mov [r9 + KA_SC_STRIDE], ecx
    mov [r9 + KA_SC_NV_MAX], eax
    lea edx, [eax + 127]
    and edx, ~127
    PF_ENQ KID_QSA_SCORE, edx, 128, 0, 1

    ; k_qsa_topk
    mov r10d, [rsp + 8]
    lea r11d, [r13d + r10d]
    PF_KA r9
    mov rdx, [g_ctx_scores_off]
    add rdx, [g_ctx]
    mov [r9 + KA_TK_SCORES], rdx
    mov eax, r10d
    shl eax, 12
    lea rdx, [rbp + ACT_QSA_SEL + rax]
    mov [r9 + KA_TK_SEL], rdx
    mov [r9 + KA_TK_POS0], r11d
    mov ecx, [rsp + 12]
    mov [r9 + KA_TK_NROWS], ecx
    mov edx, [g_ctx_npool_cap]
    mov [r9 + KA_TK_STRIDE], edx
    mov edx, [rsp + 4]
    mov [r9 + KA_TK_NCOLS], edx
    mov edx, ecx
    shl edx, 10
    PF_ENQ KID_QSA_TOPK, edx, 1024, 17920, 1

.grp_next:
    mov eax, [rsp + 12]
    add [rsp + 8], eax
    jmp .grp_lp

.run_attn:
    ; 4. Single-pass QSA prefill attention across all r12d rows -> PFA_ATTN_OUT
    PF_KA r9
    lea rax, [rbx + PFA_ATTN_OUT]
    mov [r9 + KA_APF_OUT], rax
    lea rax, [rbx + PFA_ATTN_Q]
    mov [r9 + KA_APF_Q], rax
    mov [r9 + KA_APF_K_CACHE], r14
    mov rax, [g_ctx_v_off]
    add rax, r14
    mov [r9 + KA_APF_V_CACHE], rax
    lea rax, [rbx + PFA_ATTN_GATE]
    mov [r9 + KA_APF_GATE], rax
    lea rax, [rbp + ACT_QSA_SEL]
    mov [r9 + KA_APF_SEL], rax
    mov [r9 + KA_APF_POS0], r13d
    mov [r9 + KA_APF_NROWS], r12d
    mov dword [r9 + KA_APF_SCALE], Q4_ATTN_SCALE_F32
    mov dword [r9 + KA_APF_SCALE + 4], 0
    mov edx, r12d
    shl edx, 9                      ; r12d * 2 * 256
    PF_ENQ KID_QSA_ATTN_PF, edx, 256, 0, 1

.done:
    add rsp, 24
    pop r14
    pop rbp
    ret
.e_seq:
    mov rdi, 0xF002
    jmp pf_fatal

; ============================================================================
; pf_ffn_block(r15 = layer, r12d = rows): router + PAIR1 WMMA MoE + STQ Shexp + HC combine
; ============================================================================
pf_ffn_block:
    push rbp
    mov rbp, [g_state]
    call pf_maybe_sync

    ; 1. Router logits: pf_gemm_bf16_router (PFA_CUR -> PFA_ROUTER)
    PF_KA r9
    lea rax, [rbx + PFA_CUR]
    mov [r9 + 0x00], rax
    mov [r9 + 0x08], r12d
    mov dword [r9 + 0x0C], 0
    mov rax, [r15 + Q4StqLayer.router_bf16]
    mov [r9 + 0x10], rax
    lea rax, [rbx + PFA_ROUTER]
    mov [r9 + 0x18], rax
    PF_ENQ KID_PFG_ROUTER, (PGGRID(BF16_ROUTER) * 128), 128, 0, 1

    ; 2. Shared-expert gate scalar dot (pf_misc_rowdot, parallel with router)
    PF_KA r9
    lea rax, [rbx + PFA_SHEXP_GATE]
    mov [r9 + 0x00], rax
    mov rax, [r15 + Q4StqLayer.shexp_gate_f32]
    mov [r9 + 0x08], rax
    lea rax, [rbx + PFA_CUR]
    mov [r9 + 0x10], rax
    GRID_ROWS 32
    PF_ENQ KID_PF_ROWDOT, edx, 32, 0, 0

    ; 3. k_moe_router -> PFA_TOPK_IDS, PFA_TOPK_W
    PF_KA r9
    lea rax, [rbx + PFA_TOPK_IDS]
    mov [r9 + 0x00], rax
    lea rax, [rbx + PFA_TOPK_W]
    mov [r9 + 0x08], rax
    lea rax, [rbx + PFA_ROUTER]
    mov [r9 + 0x10], rax
    GRID_ROWS 256
    PF_ENQ KID_MOE_ROUTER, edx, 256, 3072, 1

    ; 4. k_q4stq_pf_moe_prep -> deduplicated <=64-tok expert worklists & ptr arrays
    PF_KA r9
    lea rax, [rbx + PFA_TOPK_IDS]
    mov [r9 + 0x00], rax
    mov rax, [r15 + Q4StqLayer.exp_table_va]
    mov [r9 + 0x08], rax
    lea rax, [rbx + PFA_TOK_LIST]
    mov [r9 + 0x10], rax
    lea rax, [rbx + PFA_SLOT_LIST]
    mov [r9 + 0x18], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_UNIQ_CNT]
    mov [r9 + 0x20], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_UNIQ_OFF]
    mov [r9 + 0x28], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_G_PTRS]
    mov [r9 + 0x30], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_U_PTRS]
    mov [r9 + 0x38], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_D_PTRS]
    mov [r9 + 0x40], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_G_SUH]
    mov [r9 + 0x48], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_G_SVH]
    mov [r9 + 0x50], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_U_SUH]
    mov [r9 + 0x58], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_U_SVH]
    mov [r9 + 0x60], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_D_SUH]
    mov [r9 + 0x68], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_D_SVH]
    mov [r9 + 0x70], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_G_N]
    mov [r9 + 0x78], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_U_N]
    mov [r9 + 0x80], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_D_N]
    mov [r9 + 0x88], rax
    mov eax, r12d
    shl eax, 3                      ; n_pairs = B * 8
    mov [r9 + 0x90], eax
    mov dword [r9 + 0x94], PF_U_MAX
    mov qword [r9 + 0x98], 0
    PF_ENQ KID_PF_MOE_PREP, 256, 256, 4096, 1
    PF_PROF_ACC PROF_PF_RTR_PREP, 1

    ; 5. k_stq_pair1_wmma_moe_gu (144B kernarg): PFA_CUR -> PFA_EXP_MID (SwiGLU, limit=0)
    PF_KA r9
    lea rax, [rbx + PFA_EXP_MID]
    mov [r9 + 0x00], rax
    lea rax, [rbx + PFA_CUR]
    mov [r9 + 0x08], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_G_PTRS]
    mov [r9 + 0x10], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_U_PTRS]
    mov [r9 + 0x18], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_G_SUH]
    mov [r9 + 0x20], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_G_SVH]
    mov [r9 + 0x28], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_U_SUH]
    mov [r9 + 0x30], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_U_SVH]
    mov [r9 + 0x38], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_G_N]
    mov [r9 + 0x40], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_U_N]
    mov [r9 + 0x48], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_UNIQ_CNT]
    mov [r9 + 0x50], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_UNIQ_OFF]
    mov [r9 + 0x58], rax
    lea rax, [rbx + PFA_TOK_LIST]
    mov [r9 + 0x60], rax
    lea rax, [rbx + PFA_SLOT_LIST]
    mov [r9 + 0x68], rax
    lea rax, [rbp + ACT_PAIR1_TABLE]
    mov [r9 + 0x70], rax
    mov dword [r9 + 0x78], Q4_N_EMBD
    mov dword [r9 + 0x7C], Q4_N_FF_EXP
    mov dword [r9 + 0x80], Q4_N_EXPERT_USED
    mov eax, [g_exp_flags]
    mov [r9 + 0x84], eax
    mov dword [r9 + 0x88], 0        ; swiglu_limit = 0.0f
    mov dword [r9 + 0x8C], 0
    PF_ENQ KID_PF_PAIR1_GU, (PF_U_MAX * (Q4_N_FF_EXP / 128) * 256), 256, 16384, 1
    PF_PROF_ACC PROF_PF_MOE_GU, 1

    ; 6. k_stq_pair1_wmma_moe_dn (128B kernarg): PFA_EXP_MID * topk_w -> PFA_DN_SLOT
    PF_KA r9
    lea rax, [rbx + PFA_DN_SLOT]
    mov [r9 + 0x00], rax
    lea rax, [rbx + PFA_EXP_MID]
    mov [r9 + 0x08], rax
    lea rax, [rbx + PFA_TOPK_W]
    mov [r9 + 0x10], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_D_PTRS]
    mov [r9 + 0x18], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_D_SUH]
    mov [r9 + 0x20], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_D_SVH]
    mov [r9 + 0x28], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_D_N]
    mov [r9 + 0x30], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_UNIQ_CNT]
    mov [r9 + 0x38], rax
    lea rax, [rbx + PFA_MOE_META + PFMO_UNIQ_OFF]
    mov [r9 + 0x40], rax
    lea rax, [rbx + PFA_TOK_LIST]
    mov [r9 + 0x48], rax
    lea rax, [rbx + PFA_SLOT_LIST]
    mov [r9 + 0x50], rax
    lea rax, [rbp + ACT_PAIR1_TABLE]
    mov [r9 + 0x58], rax
    mov dword [r9 + 0x60], Q4_N_FF_EXP
    mov dword [r9 + 0x64], Q4_N_EMBD
    mov dword [r9 + 0x68], Q4_N_EXPERT_USED
    mov eax, [g_exp_flags]
    mov [r9 + 0x6C], eax
    mov qword [r9 + 0x70], 0
    mov qword [r9 + 0x78], 0
    PF_ENQ KID_PF_PAIR1_DN, (PF_U_MAX * (Q4_N_EMBD / 128) * 256), 256, 16384, 1

    ; 7. k_dsv41_pf_glue mode=5 submode=2: deterministic slot reduce -> PFA_MOE_OUT
    PF_KA r9
    lea rax, [rbx + PFA_MOE_OUT]
    mov [r9 + 0x00], rax
    lea rax, [rbx + PFA_DN_SLOT]
    mov [r9 + 0x08], rax
    mov qword [r9 + 0x10], 0        ; shared expert added by k_hc_combine
    mov qword [r9 + 0x18], 0        ; topk_w already applied in moe_dn
    mov qword [r9 + 0x20], 0
    mov qword [r9 + 0x28], 0
    mov qword [r9 + 0x30], 0
    mov qword [r9 + 0x38], 0
    mov qword [r9 + 0x40], 0
    mov qword [r9 + 0x48], 0
    mov [r9 + 0x50], r12d           ; B
    mov dword [r9 + 0x54], Q4_N_EMBD ; D
    mov dword [r9 + 0x58], Q4_N_EXPERT_USED ; param0 = topk = 8
    mov dword [r9 + 0x5C], 5        ; mode = 5
    mov dword [r9 + 0x60], 2        ; submode = 2 (moe_slot_reduce)
    mov dword [r9 + 0x64], 0
    mov qword [r9 + 0x68], 0
    mov qword [r9 + 0x70], 0
    mov qword [r9 + 0x78], 0
    GRID_ROWS 256
    PF_ENQ KID_PF_GLUE, edx, 256, 256, 1
    PF_PROF_ACC PROF_PF_MOE_DN, 1

    ; 8. Shared Expert: parallel had128(shg,shu) beside PF_GLUE -> parallel wmma(shg,shu) -> swiglu -> shd
    cmp dword [r15 + Q4StqLayer.shg_n], 96
    jne .shexp_seq
    cmp dword [r15 + Q4StqLayer.shu_n], 96
    jne .shexp_seq
    lea rdi, [rbx + PFA_CUR]
    mov rsi, [r15 + Q4StqLayer.shg_suh]
    mov edx, Q4_N_EMBD
    mov ecx, r12d
    xor r8d, r8d
    xor r9d, r9d
    call pf_had128_slot

    lea rdi, [rbx + PFA_CUR]
    mov rsi, [r15 + Q4StqLayer.shu_suh]
    mov edx, Q4_N_EMBD
    mov ecx, r12d
    mov r8d, 1
    xor r9d, r9d
    call pf_had128_slot

    lea rdi, [rbx + PFA_SHEXP_G]
    lea rsi, [rbx + PFA_CUR]
    PF_SPEC1_WMMA_SLOT rdi, [r15 + Q4StqLayer.shg_tr], rsi, [r15 + Q4StqLayer.shg_suh], [r15 + Q4StqLayer.shg_svh], \
                       Q4_N_FF_SHEXP, Q4_N_EMBD, r12d, 0, [r15 + Q4StqLayer.shg_n], 0, 1

    lea rdi, [rbx + PFA_SHEXP_U]
    lea rsi, [rbx + PFA_CUR]
    PF_SPEC1_WMMA_SLOT rdi, [r15 + Q4StqLayer.shu_tr], rsi, [r15 + Q4StqLayer.shu_suh], [r15 + Q4StqLayer.shu_svh], \
                       Q4_N_FF_SHEXP, Q4_N_EMBD, r12d, 0, [r15 + Q4StqLayer.shu_n], 1, 0
    jmp .shexp_swiglu
.shexp_seq:
    lea rdi, [rbx + PFA_SHEXP_G]
    lea rsi, [rbx + PFA_CUR]
    PF_SPEC1 rdi, [r15 + Q4StqLayer.shg_tr], rsi, [r15 + Q4StqLayer.shg_suh], [r15 + Q4StqLayer.shg_svh], \
             Q4_N_FF_SHEXP, Q4_N_EMBD, r12d, 0, [r15 + Q4StqLayer.shg_n], 0

    lea rdi, [rbx + PFA_SHEXP_U]
    lea rsi, [rbx + PFA_CUR]
    PF_SPEC1 rdi, [r15 + Q4StqLayer.shu_tr], rsi, [r15 + Q4StqLayer.shu_suh], [r15 + Q4StqLayer.shu_svh], \
             Q4_N_FF_SHEXP, Q4_N_EMBD, r12d, 0, [r15 + Q4StqLayer.shu_n], 1
.shexp_swiglu:

    PF_KA r9
    lea rax, [rbx + PFA_SHEXP_MID]
    mov [r9 + 0x00], rax
    lea rax, [rbx + PFA_SHEXP_G]
    mov [r9 + 0x08], rax
    lea rax, [rbx + PFA_SHEXP_U]
    mov [r9 + 0x10], rax
    mov eax, r12d
    shl eax, 9                      ; r12d * 512
    mov [r9 + 0x18], eax
    mov qword [r9 + 0x20], 0        ; F32 output only
    PF_ENQ KID_SWIGLU, eax, 256, 0, 1

    lea rdi, [rbx + PFA_SHEXP_OUT]
    lea rsi, [rbx + PFA_SHEXP_MID]
    PF_SPEC1 rdi, [r15 + Q4StqLayer.shd_tr], rsi, [r15 + Q4StqLayer.shd_suh], [r15 + Q4StqLayer.shd_svh], \
             Q4_N_EMBD, Q4_N_FF_SHEXP, r12d, 0, [r15 + Q4StqLayer.shd_n], 1
    PF_PROF_ACC PROF_PF_SHEXP, 1

    ; 9. k_hc_combine (adds PFA_MOE_OUT + sigmoid(PFA_SHEXP_GATE) * PFA_SHEXP_OUT into PFA_RES_HC)
    PF_KA r9
    lea rax, [rbx + PFA_RES_HC]
    mov [r9 + 0x00], rax
    lea rax, [rbx + PFA_MOE_OUT]
    mov [r9 + 0x08], rax
    lea rax, [rbx + PFA_LO_INJ + 1024]
    mov [r9 + 0x10], rax
    lea rax, [rbx + PFA_SHEXP_OUT]
    mov [r9 + 0x18], rax
    lea rax, [rbx + PFA_SHEXP_GATE]
    mov [r9 + 0x20], rax
    GRID_ROWS Q4_HC_DIM
    PF_ENQ KID_HC_COMBINE, edx, 256, 0, 1
    PF_PROF_ACC PROF_PF_HC, 1

    pop rbp
    ret

; ============================================================================
; pf_q8_gemv_rows(rdi=y, rsi=w, rdx=x, ecx=M, r8d=K, r9d=nrows, [rsp+8]=ys, [rsp+16]=xs, [rsp+24]=bar)
; Batched 4-row Q8_0 GEMV helper for MTP blk.40 prefill KV (eh_proj, k_proj, v_proj).
; ============================================================================
pf_q8_gemv_rows:
    push rbp
    mov rbp, rsp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32
    mov [rsp + 0], rdi              ; y
    mov [rsp + 8], rsi              ; w
    mov [rsp + 16], rdx             ; x
    mov [rsp + 24], ecx             ; M
    mov [rsp + 28], r8d             ; K
    mov r12d, r9d                   ; nrows
    xor r13d, r13d                  ; row cursor
.lp:
    cmp r13d, r12d
    jae .done
    call pf_maybe_sync
    mov eax, r12d
    sub eax, r13d
    cmp eax, 4
    jb .single_row

    ; Fast 4-row batch via KID_GEMV_Q8_B4_FAST (y_stride = M*4, x_stride = K/32*40)
    PF_KA r9
    mov eax, [rbp + 16]             ; ys
    imul rax, r13
    add rax, [rsp + 0]
    mov [r9 + 0x00], rax
    mov rax, [rsp + 8]
    mov [r9 + 0x08], rax
    mov eax, [rbp + 24]             ; xs
    imul rax, r13
    add rax, [rsp + 16]
    mov [r9 + 0x10], rax
    mov eax, [rsp + 24]             ; M
    mov [r9 + 0x18], eax
    mov ecx, [rsp + 28]             ; K
    mov [r9 + 0x1C], ecx
    mov r14d, [rbp + 16]            ; ys
    mov [r9 + 0x20], r14d
    mov r15d, [rbp + 24]            ; xs
    mov [r9 + 0x24], r15d
    ; grid_x = M * 64, block_x = 64, lds = 32
    shl eax, 6
    xor ecx, ecx
    test r13d, r13d
    jnz .b4_nb
    mov ecx, [rbp + 32]
.b4_nb:
    PF_ENQ KID_GEMV_Q8_B4_FAST, eax, 64, 32, ecx
    add r13d, 4
    jmp .lp

.single_row:
    PF_KA r9
    mov eax, [rbp + 16]
    imul rax, r13
    add rax, [rsp + 0]
    mov [r9 + 0x00], rax
    mov rax, [rsp + 8]
    mov [r9 + 0x08], rax
    mov eax, [rbp + 24]
    imul rax, r13
    add rax, [rsp + 16]
    mov [r9 + 0x10], rax
    mov eax, [rsp + 24]
    mov [r9 + 0x18], eax
    mov ecx, [rsp + 28]
    mov [r9 + 0x1C], ecx
    shl eax, 4
    xor ecx, ecx
    test r13d, r13d
    jnz .b1_nb
    mov ecx, [rbp + 32]
.b1_nb:
    PF_ENQ KID_GEMV_Q8, eax, 32, 0, ecx
    inc r13d
    jmp .lp

.done:
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    ret

; ============================================================================
; pf_mtp_block: populate blk.40 MTP K/V + IK/IP caches for pos0 .. pos0+pf_m-1
; ============================================================================
pf_mtp_block:
    push r12
    push r15
    sub rsp, 8
    mov r12d, [pf_m]
    test r12d, r12d
    jz .ret
    lea r15, [g_layers + 40 * Q4StqLayer_size]
    call pf_maybe_sync

    ; 1. enorm(emb[1..m]) -> PFA_MTP_E_Q8, hnorm(PFA_RES_HC[0..m-1]) -> PFA_MTP_H_Q8
    PF_KA r9
    lea rax, [rbx + PFA_DUMMY]
    mov [r9 + 0x00], rax
    mov rax, [g_pf_host]
    add rax, (PFH_EMB + 8192)
    mov [r9 + 0x08], rax
    lea rax, [rbx + PFA_ENORM4]
    mov [r9 + 0x10], rax
    mov dword [r9 + 0x18], Q4_N_EMBD
    mov dword [r9 + 0x1C], Q4_RMS_EPS_F32
    lea rax, [rbx + PFA_MTP_E_Q8]
    mov [r9 + 0x20], rax
    GRID_ROWS 256
    PF_ENQ KID_HC_NORM, edx, 256, 1024, 1

    PF_KA r9
    lea rax, [rbx + PFA_XN]
    mov [r9 + 0x00], rax
    lea rax, [rbx + PFA_RES_HC]
    mov [r9 + 0x08], rax
    mov rax, [g_mtp_hnorm]
    mov [r9 + 0x10], rax
    mov dword [r9 + 0x18], Q4_N_EMBD
    mov dword [r9 + 0x1C], Q4_RMS_EPS_F32
    lea rax, [rbx + PFA_MTP_H_Q8]
    mov [r9 + 0x20], rax
    GRID_ROWS (4 * 256)
    PF_ENQ KID_HC_NORM, edx, 256, 1024, 0

    ; 2. pf_misc_mtp_pack: pack [e_q8 | h_q8(c)] -> PFA_MTP_EH_Q8
    PF_KA r9
    lea rax, [rbx + PFA_MTP_EH_Q8]
    mov [r9 + 0x00], rax
    lea rax, [rbx + PFA_MTP_E_Q8]
    mov [r9 + 0x08], rax
    lea rax, [rbx + PFA_MTP_H_Q8]
    mov [r9 + 0x10], rax
    GRID_ROWS 1024
    PF_ENQ KID_PF_MTP_PACK, edx, 256, 0, 1

    ; 3. eh_proj (Q8_0 2048 x 4096) on 4*r12d rows -> PFA_RES_HC
    sub rsp, 8
    push qword 1                    ; bar
    push qword 5120                 ; xs = Q8_1[4096]
    push qword 8192                 ; ys = F32[2048]
    lea rdi, [rbx + PFA_RES_HC]
    mov rsi, [g_mtp_eh_proj]
    lea rdx, [rbx + PFA_MTP_EH_Q8]
    mov ecx, Q4_N_EMBD
    mov r8d, 4096
    lea r9d, [r12d * 4]
    call pf_q8_gemv_rows
    add rsp, 32

    ; 4. Pre-attn HC mix (blk.40 Q8_0 down/up)
    mov rdi, [r15 + Q4StqLayer.hc_attn_norm]
    mov rsi, [r15 + Q4StqLayer.hc_attn_down_inject]
    mov rdx, [r15 + Q4StqLayer.hc_attn_up]
    call pf_hc_mix

    ; 5. K/V GEMVs (Q8_0 512 x 2048) + BF16 Indexer GEMM (640 x 2048)
    sub rsp, 8
    push qword 1
    push qword PFS_CUR_Q8
    push qword PFS_ATTN_K
    lea rdi, [rbx + PFA_ATTN_K]
    mov rsi, [r15 + Q4StqLayer.mk_tr]
    lea rdx, [rbx + PFA_CUR_Q8]
    mov ecx, 512
    mov r8d, Q4_N_EMBD
    mov r9d, r12d
    call pf_q8_gemv_rows
    add rsp, 32

    sub rsp, 8
    push qword 0
    push qword PFS_CUR_Q8
    push qword PFS_ATTN_V
    lea rdi, [rbx + PFA_ATTN_V]
    mov rsi, [r15 + Q4StqLayer.mv_tr]
    lea rdx, [rbx + PFA_CUR_Q8]
    mov ecx, 512
    mov r8d, Q4_N_EMBD
    mov r9d, r12d
    call pf_q8_gemv_rows
    add rsp, 32

    ; BF16 indexer GEMM (pf_gemm_bf16_indexer_c256)
    PF_KA r9
    lea rax, [rbx + PFA_CUR]
    mov [r9 + 0x00], rax
    mov [r9 + 0x08], r12d
    mov dword [r9 + 0x0C], 0
    mov rax, [r15 + Q4StqLayer.idx_tr]
    mov [r9 + 0x10], rax
%ifdef GFX1151
    lea rcx, [rbx + PFA_IQ_Q]
    mov [r9 + 0x18], rcx
    add rax, (512 * Q4_N_EMBD * 2)
    mov [r9 + 0x20], rax
    lea rcx, [rbx + PFA_IQ_K]
    mov [r9 + 0x28], rcx
%else
    lea rcx, [rbx + PFA_IQK]
    mov [r9 + 0x18], rcx
    add rax, (512 * Q4_N_EMBD * 2)
    mov [r9 + 0x20], rax
    add rcx, 2048
    mov [r9 + 0x28], rcx
%endif
    PF_ENQ KID_PFG_INDEXER, (PGGRID(BF16_INDEXER) * 128), 128, 0, 0
%ifdef GFX1151
    PF_KA r9
    lea rax, [rbx + PFA_IQK]
    mov [r9 + 0x00], rax
    lea rax, [rbx + PFA_IQ_Q]
    mov [r9 + 0x08], rax
    mov dword [r9 + 0x10], PFS_IQK
    mov dword [r9 + 0x14], PFS_IQ_Q
    mov dword [r9 + 0x18], (PFS_IQ_Q / 16)
    GRID_ROWS 256
    PF_ENQ KID_PF_ROWCOPY, edx, 256, 0, 1
    PF_KA r9
    lea rax, [rbx + PFA_IQK + 2048]
    mov [r9 + 0x00], rax
    lea rax, [rbx + PFA_IQ_K]
    mov [r9 + 0x08], rax
    mov dword [r9 + 0x10], PFS_IQK
    mov dword [r9 + 0x14], PFS_IQ_K
    mov dword [r9 + 0x18], (PFS_IQ_K / 16)
    GRID_ROWS 256
    PF_ENQ KID_PF_ROWCOPY, edx, 256, 0, 0
%endif

    ; 6. Store K/V + IK/IP (with_attn = 0)
    xor ecx, ecx
    call pf_qsa_block

.ret:
    add rsp, 8
    pop r15
    pop r12
    ret

; ============================================================================
; qwen4_stq_prefill_chunk(rdi = tok_hist, esi = n, edx = pos0, ecx = n_prompt) -> eax
; ============================================================================
qwen4_stq_prefill_chunk:
    push rbx
    push r12
    push r13
    push r14
    push r15

    mov [pf_tok], rdi
    mov [pf_n], esi
    mov [pf_pos0], edx
    mov [pf_nprompt], ecx
    test esi, esi
    jz .bad
    cmp esi, PF_C
    ja .bad
    lea eax, [edx + esi]
    cmp eax, ecx
    ja .bad

    cmp dword [pf_inited], 0
    jne .inited
    call qwen4_stq_prefill_init
.inited:
    mov r12d, [pf_n]
    mov r13d, [pf_pos0]
    mov rbx, [g_pf_bo]

    lea eax, [r13d + r12d]
    xor ecx, ecx
    cmp eax, [pf_nprompt]
    sete cl
    mov [pf_final], ecx
    mov eax, r12d
    sub eax, ecx
    mov [pf_m], eax

    ; Select double-buffered host staging slot so CPU embed + io_uring PLE overlap prior GPU chunk
    mov eax, [pf_host_idx]
    xor eax, 1
    mov [pf_host_idx], eax
    mov rdx, [g_pf_host_base]
    test eax, eax
    jz .hbuf_ok
    add rdx, PF_HOST_SIZE
.hbuf_ok:
    mov [g_pf_host], rdx

    ; 1. Fill host embeddings (n rows + next token for MTP) and batched io_uring PLE n-grams
    PF_PROF_MARK
    xor r14d, r14d
.host_lp:
    mov rax, [pf_tok]
    lea ecx, [r13d + r14d]
    mov edi, [rax + rcx * 4]
    mov rsi, r14
    shl rsi, 13
    add rsi, [g_pf_host]
    add rsi, PFH_EMB
    call qwen4_stq_embed_token
    inc r14d
    cmp r14d, r12d
    jb .host_lp

    cmp dword [pf_final], 0
    jne .emb_done
    mov rax, [pf_tok]
    lea ecx, [r13d + r12d]
    mov edi, [rax + rcx * 4]
    mov rsi, r12
    shl rsi, 13
    add rsi, [g_pf_host]
    add rsi, PFH_EMB
    call qwen4_stq_embed_token
.emb_done:
    PF_PROF_ACC PROF_PF_EMBED, 0

    cmp dword [g_has_ple], 0
    je .host_done
    mov rdi, [pf_tok]
    mov esi, r13d
    mov edx, r12d
    mov rcx, [g_pf_host]
    add rcx, PFH_PLE
    mov r8d, 8192
    call qwen4_stq_ple_lookup_batch
    PF_PROF_ACC PROF_PF_PLE_IO, 0
.host_done:

    ; Wait for previous overlapped GPU chunk (if any) before resetting kernarg ring & writing g_pf_bo
    cmp dword [pf_gpu_inflight], 0
    je .no_prev_sync
    call pf_sync
    mov dword [pf_gpu_inflight], 0
    jmp .ka_ready
.no_prev_sync:
    call qwen4_stq_reset_ka
    mov dword [pf_ndisp], 0
.ka_ready:
    PF_PROF_MARK

    ; 2. k_init_hc: PFH_EMB -> PFA_RES_HC[0..n-1][0..3]
    PF_KA r9
    lea rax, [rbx + PFA_RES_HC]
    mov [r9 + 0x00], rax
    mov rax, [g_pf_host]
    add rax, PFH_EMB
    mov [r9 + 0x08], rax
    GRID_ROWS Q4_N_EMBD
    PF_ENQ KID_INIT_HC, edx, 256, 0, 2

    ; 3. 40 trunk layers
    xor r14d, r14d
    lea r15, [g_layers]
.layer_lp:
    call pf_maybe_sync
    cmp r14d, 1
    jne .no_ple
    call pf_ple_block
    PF_PROF_ACC PROF_PF_PLE_GPU, 1
.no_ple:
    mov rdi, [r15 + Q4StqLayer.hc_attn_norm]
    mov rsi, [r15 + Q4StqLayer.hc_attn_down_inject]
    mov rdx, [r15 + Q4StqLayer.hc_attn_up]
    call pf_hc_mix
    PF_PROF_ACC PROF_PF_HC, 1

    cmp dword [r15 + Q4StqLayer.is_full_attn], 0
    jne .full_attn

    ; === GDN layer ===
    ; Parallel had128(qkv, z) + BA -> parallel wmma(qkv, z) when both rates are 96
    cmp dword [r15 + Q4StqLayer.mq_n], 96
    jne .gdn_seq
    cmp dword [r15 + Q4StqLayer.mk_n], 96
    jne .gdn_seq
    lea rdi, [rbx + PFA_CUR]
    mov rsi, [r15 + Q4StqLayer.mq_suh]
    mov edx, Q4_N_EMBD
    mov ecx, r12d
    xor r8d, r8d
    mov r9d, 1
    call pf_had128_slot

    lea rdi, [rbx + PFA_CUR]
    mov rsi, [r15 + Q4StqLayer.mk_suh]
    mov edx, Q4_N_EMBD
    mov ecx, r12d
    mov r8d, 1
    xor r9d, r9d
    call pf_had128_slot

    ; BA (Q8_0 64 x 2048 -> PFA_BA) in parallel with had128s
    PF_KA r9
    lea rax, [rbx + PFA_CUR_Q8]
    mov [r9 + 0x00], rax
    mov [r9 + 0x08], r12d
    mov dword [r9 + 0x0C], 0
    mov rax, [r15 + Q4StqLayer.aux0]
    mov [r9 + 0x10], rax
    lea rax, [rbx + PFA_BA]
    mov [r9 + 0x18], rax
    PF_ENQ KID_PFG_GDN_BA, (PFG_BA_GRID * 128), 128, 0, 0

    lea rdi, [rbx + PFA_QKVZ]
    lea rsi, [rbx + PFA_CUR]
    PF_SPEC1_WMMA_SLOT rdi, [r15 + Q4StqLayer.mq_tr], rsi, [r15 + Q4StqLayer.mq_suh], [r15 + Q4StqLayer.mq_svh], \
                       8192, Q4_N_EMBD, r12d, PFS_QKVZ, [r15 + Q4StqLayer.mq_n], 0, 1

    lea rdi, [rbx + PFA_QKVZ + 32768]
    lea rsi, [rbx + PFA_CUR]
    PF_SPEC1_WMMA_SLOT rdi, [r15 + Q4StqLayer.mk_tr], rsi, [r15 + Q4StqLayer.mk_suh], [r15 + Q4StqLayer.mk_svh], \
                       4096, Q4_N_EMBD, r12d, PFS_QKVZ, [r15 + Q4StqLayer.mk_n], 1, 0
    jmp .gdn_proj_done

.gdn_seq:
    lea rdi, [rbx + PFA_QKVZ]
    lea rsi, [rbx + PFA_CUR]
    PF_SPEC1 rdi, [r15 + Q4StqLayer.mq_tr], rsi, [r15 + Q4StqLayer.mq_suh], [r15 + Q4StqLayer.mq_svh], \
             8192, Q4_N_EMBD, r12d, PFS_QKVZ, [r15 + Q4StqLayer.mq_n], 1

    lea rdi, [rbx + PFA_QKVZ + 32768]
    lea rsi, [rbx + PFA_CUR]
    PF_SPEC1 rdi, [r15 + Q4StqLayer.mk_tr], rsi, [r15 + Q4StqLayer.mk_suh], [r15 + Q4StqLayer.mk_svh], \
             4096, Q4_N_EMBD, r12d, PFS_QKVZ, [r15 + Q4StqLayer.mk_n], 1

    PF_KA r9
    lea rax, [rbx + PFA_CUR_Q8]
    mov [r9 + 0x00], rax
    mov [r9 + 0x08], r12d
    mov dword [r9 + 0x0C], 0
    mov rax, [r15 + Q4StqLayer.aux0]
    mov [r9 + 0x10], rax
    lea rax, [rbx + PFA_BA]
    mov [r9 + 0x18], rax
    PF_ENQ KID_PFG_GDN_BA, (PFG_BA_GRID * 128), 128, 0, 0
.gdn_proj_done:
    PF_PROF_ACC PROF_PF_GDN_PROJ, 1

    ; pf_conv_c mode 0 (conv4 + SiLU) then mode 1 (update conv state)
    mov eax, [r15 + Q4StqLayer.state_idx]
    imul rax, rax, 0x18000
    add rax, [g_conv_cur]
    PF_KA r9
    lea rdx, [rbx + PFA_QKV_CONV]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + PFA_QKVZ]
    mov [r9 + 0x08], rdx
    mov [r9 + 0x10], rax
    mov rdx, [r15 + Q4StqLayer.aux1]
    mov [r9 + 0x18], rdx
    mov [r9 + 0x20], r12d
    mov dword [r9 + 0x24], 0
    GRID_ROWS 2048
    PF_ENQ KID_PF_CONV_C, edx, 256, 0, 1

    mov eax, [r15 + Q4StqLayer.state_idx]
    imul rax, rax, 0x18000
    add rax, [g_conv_cur]
    PF_KA r9
    lea rdx, [rbx + PFA_QKV_CONV]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + PFA_QKVZ]
    mov [r9 + 0x08], rdx
    mov [r9 + 0x10], rax
    mov rdx, [r15 + Q4StqLayer.aux1]
    mov [r9 + 0x18], rdx
    mov [r9 + 0x20], r12d
    mov dword [r9 + 0x24], 1
    PF_ENQ KID_PF_CONV_C, 2048, 256, 0, 1

    ; pf_gdn_scan (split, pre-norm o -> PFA_QKV_CONV+16384) + k_gdn_norm_gate_f32 -> PFA_GDN_OUT
    mov eax, [r15 + Q4StqLayer.state_idx]
    shl rax, 21
    add rax, [g_gdn_cur]
    PF_KA r9
    lea rdx, [rbx + PFA_GDN_OUT]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + PFA_QKV_CONV]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + PFA_QKVZ + 32768]
    mov [r9 + 0x10], rdx
    lea rdx, [rbx + PFA_BA]
    mov [r9 + 0x18], rdx
    mov [r9 + 0x20], rax
    mov rdx, [r15 + Q4StqLayer.aux2]
    mov [r9 + 0x28], rdx
    mov rdx, [r15 + Q4StqLayer.aux3]
    mov [r9 + 0x30], rdx
    mov rdx, [r15 + Q4StqLayer.aux4]
    mov [r9 + 0x38], rdx
    mov [r9 + 0x40], r12d
    sub rsp, 8
    push r9
    PF_ENQ KID_PF_GDN_SCAN, (64 * 64), 64, PF_GDN_LDS, 0
    pop r9
    add rsp, 8
    GRID_ROWS (32 * 32)
    PF_ENQ KID_GDN_NORM_GATE_F32, edx, 32, 0, 1
    PF_PROF_ACC PROF_PF_GDN_CORE, 1

    ; out_proj (STQ 2048 x 4096): PFA_GDN_OUT -> PFA_BLOCK_OUT
    lea rdi, [rbx + PFA_BLOCK_OUT]
    lea rsi, [rbx + PFA_GDN_OUT]
    PF_SPEC1 rdi, [r15 + Q4StqLayer.mo_tr], rsi, [r15 + Q4StqLayer.mo_suh], [r15 + Q4StqLayer.mo_svh], \
             Q4_N_EMBD, Q4_SSM_VAL_DIM, r12d, 0, [r15 + Q4StqLayer.mo_n], 1
    PF_PROF_ACC PROF_PF_GDN_PROJ, 1
    jmp .after_mixer

.full_attn:
    ; === QSA layer: parallel had128(q,k,v,idx) -> parallel wmma(q,k,v,idx) when all rates are 96 ===
    cmp dword [r15 + Q4StqLayer.mq_n], 96
    jne .qsa_seq
    cmp dword [r15 + Q4StqLayer.mk_n], 96
    jne .qsa_seq
    cmp dword [r15 + Q4StqLayer.mv_n], 96
    jne .qsa_seq
    cmp dword [r15 + Q4StqLayer.idx_n], 96
    jne .qsa_seq
    lea rdi, [rbx + PFA_CUR]
    mov rsi, [r15 + Q4StqLayer.mq_suh]
    mov edx, Q4_N_EMBD
    mov ecx, r12d
    xor r8d, r8d
    mov r9d, 1
    call pf_had128_slot

    lea rdi, [rbx + PFA_CUR]
    mov rsi, [r15 + Q4StqLayer.mk_suh]
    mov edx, Q4_N_EMBD
    mov ecx, r12d
    mov r8d, 1
    xor r9d, r9d
    call pf_had128_slot

    lea rdi, [rbx + PFA_CUR]
    mov rsi, [r15 + Q4StqLayer.mv_suh]
    mov edx, Q4_N_EMBD
    mov ecx, r12d
    mov r8d, 2
    xor r9d, r9d
    call pf_had128_slot

    lea rdi, [rbx + PFA_CUR]
    mov rsi, [r15 + Q4StqLayer.idx_suh]
    mov edx, Q4_N_EMBD
    mov ecx, r12d
    mov r8d, 3
    xor r9d, r9d
    call pf_had128_slot

    lea rdi, [rbx + PFA_QFULL]
    lea rsi, [rbx + PFA_CUR]
    PF_SPEC1_WMMA_SLOT rdi, [r15 + Q4StqLayer.mq_tr], rsi, [r15 + Q4StqLayer.mq_suh], [r15 + Q4StqLayer.mq_svh], \
                       8192, Q4_N_EMBD, r12d, 0, [r15 + Q4StqLayer.mq_n], 0, 1

    lea rdi, [rbx + PFA_ATTN_K]
    lea rsi, [rbx + PFA_CUR]
    PF_SPEC1_WMMA_SLOT rdi, [r15 + Q4StqLayer.mk_tr], rsi, [r15 + Q4StqLayer.mk_suh], [r15 + Q4StqLayer.mk_svh], \
                       512, Q4_N_EMBD, r12d, 0, [r15 + Q4StqLayer.mk_n], 1, 0

    lea rdi, [rbx + PFA_ATTN_V]
    lea rsi, [rbx + PFA_CUR]
    PF_SPEC1_WMMA_SLOT rdi, [r15 + Q4StqLayer.mv_tr], rsi, [r15 + Q4StqLayer.mv_suh], [r15 + Q4StqLayer.mv_svh], \
                       512, Q4_N_EMBD, r12d, 0, [r15 + Q4StqLayer.mv_n], 2, 0

    lea rdi, [rbx + PFA_IQK]
    lea rsi, [rbx + PFA_CUR]
    PF_SPEC1_WMMA_SLOT rdi, [r15 + Q4StqLayer.idx_tr], rsi, [r15 + Q4StqLayer.idx_suh], [r15 + Q4StqLayer.idx_svh], \
                       QSA_IDX_ROWS, Q4_N_EMBD, r12d, 0, [r15 + Q4StqLayer.idx_n], 3, 0
    jmp .qsa_proj_done

.qsa_seq:
    lea rdi, [rbx + PFA_QFULL]
    lea rsi, [rbx + PFA_CUR]
    PF_SPEC1 rdi, [r15 + Q4StqLayer.mq_tr], rsi, [r15 + Q4StqLayer.mq_suh], [r15 + Q4StqLayer.mq_svh], \
             8192, Q4_N_EMBD, r12d, 0, [r15 + Q4StqLayer.mq_n], 1

    lea rdi, [rbx + PFA_ATTN_K]
    lea rsi, [rbx + PFA_CUR]
    PF_SPEC1 rdi, [r15 + Q4StqLayer.mk_tr], rsi, [r15 + Q4StqLayer.mk_suh], [r15 + Q4StqLayer.mk_svh], \
             512, Q4_N_EMBD, r12d, 0, [r15 + Q4StqLayer.mk_n], 1

    lea rdi, [rbx + PFA_ATTN_V]
    lea rsi, [rbx + PFA_CUR]
    PF_SPEC1 rdi, [r15 + Q4StqLayer.mv_tr], rsi, [r15 + Q4StqLayer.mv_suh], [r15 + Q4StqLayer.mv_svh], \
             512, Q4_N_EMBD, r12d, 0, [r15 + Q4StqLayer.mv_n], 1

    lea rdi, [rbx + PFA_IQK]
    lea rsi, [rbx + PFA_CUR]
    PF_SPEC1 rdi, [r15 + Q4StqLayer.idx_tr], rsi, [r15 + Q4StqLayer.idx_suh], [r15 + Q4StqLayer.idx_svh], \
             QSA_IDX_ROWS, Q4_N_EMBD, r12d, 0, [r15 + Q4StqLayer.idx_n], 1
.qsa_proj_done:
    PF_PROF_ACC PROF_PF_QSA_PROJ, 1

    mov ecx, 1
    call pf_qsa_block
    PF_PROF_ACC PROF_PF_QSA_CORE, 1

    ; o_proj (STQ 2048 x 4096): PFA_ATTN_OUT -> PFA_BLOCK_OUT
    lea rdi, [rbx + PFA_BLOCK_OUT]
    lea rsi, [rbx + PFA_ATTN_OUT]
    PF_SPEC1 rdi, [r15 + Q4StqLayer.mo_tr], rsi, [r15 + Q4StqLayer.mo_suh], [r15 + Q4StqLayer.mo_svh], \
             Q4_N_EMBD, 4096, r12d, 0, [r15 + Q4StqLayer.mo_n], 1
    PF_PROF_ACC PROF_PF_QSA_PROJ, 1

.after_mixer:
    ; Post-mixer HC combine
    PF_KA r9
    lea rax, [rbx + PFA_RES_HC]
    mov [r9 + 0x00], rax
    lea rax, [rbx + PFA_BLOCK_OUT]
    mov [r9 + 0x08], rax
    lea rax, [rbx + PFA_LO_INJ + 1024]
    mov [r9 + 0x10], rax
    mov qword [r9 + 0x18], 0
    mov qword [r9 + 0x20], 0
    GRID_ROWS Q4_HC_DIM
    PF_ENQ KID_HC_COMBINE, edx, 256, 0, 1

    ; Pre-FFN HC mix + FFN block
    mov rdi, [r15 + Q4StqLayer.hc_ffn_norm]
    mov rsi, [r15 + Q4StqLayer.hc_ffn_down_inject]
    mov rdx, [r15 + Q4StqLayer.hc_ffn_up]
    call pf_hc_mix
    PF_PROF_ACC PROF_PF_HC, 1
    call pf_ffn_block

    add r15, Q4StqLayer_size
    inc r14d
    call kfd_kick
    cmp r14d, Q4_N_LAYER
    jb .layer_lp

    ; 4. On final chunk, preserve post-L39 last-token hidden state into ACT_H_MTP before pf_mtp_block
    cmp dword [pf_final], 0
    je .no_save_last
    mov rax, r12
    dec rax
    shl rax, 15
    lea rsi, [rbx + PFA_RES_HC + rax]
    mov rdi, [g_state]
    PF_KA r9
    lea rdx, [rdi + ACT_H_MTP]
    mov [r9 + 0x00], rdx
    mov [r9 + 0x08], rsi
    mov dword [r9 + 0x10], Q4_HC_DIM
    PF_ENQ KID_COPY_F32, (Q4_HC_DIM / 4), 256, 0, 1
.no_save_last:

    ; 5. Populate MTP blk.40 K/V + IK/IP caches for pos0 .. pos0+pf_m-1
    cmp dword [g_has_mtp], 0
    je .no_mtp
    cmp dword [g_opt_mtp], 0
    je .no_mtp
    cmp dword [pf_m], 0
    je .no_mtp
    call pf_mtp_block
    PF_PROF_ACC PROF_PF_MTP, 1
.no_mtp:
    ; Non-final chunks return immediately after kfd_kick (when not profiling) so next chunk's host I/O overlaps
    cmp dword [pf_final], 0
    jne .do_final_sync
    cmp dword [g_profile], 0
    jne .do_final_sync
    call kfd_kick
    mov dword [pf_gpu_inflight], 1
    xor eax, eax
    jmp .done

.do_final_sync:
    call pf_sync
    mov dword [pf_gpu_inflight], 0

    ; 6. On final chunk, run output HC mix + LM head + argmax on ACT_H_MTP -> first token
    xor eax, eax
    cmp dword [pf_final], 0
    je .done
    PF_PROF_MARK
    mov rdi, [g_state]
    add rdi, ACT_H_MTP
    mov esi, 1
    call qwen4_stq_run_lm_head_from_hc
    push rax
    PF_PROF_ACC PROF_PF_LM_HEAD, 0
    pop rax

.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.bad:
    mov rdi, 0xF003
    jmp pf_fatal
