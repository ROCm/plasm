; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/qwen4-stq/qwen4_stq_forward.asm
; Qwen4-35B-A3B Sushi 2.0 STQ GPU Runtime, Decode (B=1), MTP-1, & Verify (B=2..4)
;
; Reuses serving/stq/ (SPEC1, PAIR1 MoE, 2-bit head screen), Qwen4 GDN/HC/PLE
; kernels, and QSA long-context attention (FP16 KV, dynamic --max-seq).
;
; Exports:
;   qwen4_stq_ctx_init(edi = max_seq, esi = use_head_screen) -> eax (0 ok)
;   qwen4_stq_reset_state()
;   qwen4_stq_forward_b1(edi = tok_id, esi = pos, edx = do_lm_head) -> eax
;   qwen4_stq_mtp_step(edi = tok_id, esi = mtp_pos, rdx = h_in_va, ecx = do_lm_head) -> eax
;   qwen4_stq_verify_b4(rdi = tok_ids, esi = pos0, edx = n_tok, rcx = out_preds)
;   qwen4_stq_commit_slot(edi = accept_k)
;   qwen4_stq_run_lm_head_from_hc(rdi = res_hc_va, esi = n_tok) -> eax (tok0)
;   qwen4_stq_qsa_layer(edi = pos0, esi = nrows)
;   qwen4_stq_run_spec1(rdi = args_ptr)
;   qwen4_stq_enq(edi = kid, esi = grid_x, edx = block_x, rcx = ka, r8d = lds, r9d = bar)
;   qwen4_stq_alloc_ka() -> rax
;   qwen4_stq_reset_ka()
; ============================================================================

bits 64
default rel

%include "kfd_consts.inc"
%include "qwen4_stq_consts.inc"
%include "stq_tables.inc"
%include "weight_stream_consts.inc"

%ifndef KBIN_DIR
%define KBIN_DIR build
%endif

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
extern qwen4_stq_ws_init_copy
extern qwen4_stq_ws_resolve_layer
extern qwen4_stq_ws_unpin_pending
extern qwen4_stq_ws_defer_unpin

extern g_ws_active
extern g_ws_no_promote
extern g_ws_host_ids

extern g_layers
extern g_vram_weights_bytes
extern g_out_hc_norm
extern g_out_hc_down
extern g_out_hc_up
extern g_ple_key
extern g_ple_val
extern g_ple_nk
extern g_ple_nq
extern g_ple_nc
extern g_ple_conv
extern g_lm_trellis
extern g_lm_suh
extern g_lm_svh
extern g_lm_n
extern g_lm_w2bit
extern g_mtp_enorm
extern g_mtp_hnorm
extern g_mtp_eh_proj
extern g_mtp_hc_norm
extern g_mtp_hc_down
extern g_mtp_hc_up
extern g_trunk_win_mask
extern g_exp_flags
extern g_has_mtp
extern g_has_ple

; Macro to embed a compiled GPU kernel blob from KBIN_DIR
%defstr KBIN_DIR_S KBIN_DIR
%defstr PF_C_STR PF_C
%macro INCBIN_K 2
%strcat %%p KBIN_DIR_S, "/", %2
align 16
%1:
    incbin %%p
%1_end:
%endmacro

%macro INCBIN_PFG 2
%strcat %%p KBIN_DIR_S, "/", %2, "_c", PF_C_STR, ".bin"
align 16
%1:
    incbin %%p
%1_end:
%endmacro

%macro KTAB_ENT 1
    dq %1, (%1_end - %1)
%endmacro

section .rodata
align 16
pair1_gpu_tbl_ro:
    STQ_EMIT_PAIR1_GPU_TABLE

INCBIN_K kb_gemv_q8,            "k_gemv_q8.bin"
INCBIN_K kb_gemv_q8_b4_fast,    "k_gemv_q8_b4_fast.bin"
INCBIN_K kb_gemv_q8_b4_k8192,   "k_gemv_q8_b4_k8192.bin"
INCBIN_K kb_gemv_q8_b4_k256,    "k_gemv_q8_b4_k256.bin"
INCBIN_K kb_gemv_bf16,          "k_gemv_bf16.bin"
INCBIN_K kb_gemv_bf16_b8_fast,  "k_gemv_bf16_b8_fast.bin"
INCBIN_K kb_gemv_f32,           "k_gemv_f32.bin"
INCBIN_K kb_hc_norm,            "k_hc_norm.bin"
INCBIN_K kb_hc_pre_mix,         "k_hc_pre_mix.bin"
INCBIN_K kb_hc_combine,         "k_hc_combine.bin"
INCBIN_K kb_hc_up_mix_b4,       "k_hc_up_mix_b4.bin"
INCBIN_K kb_ple_conv_add,       "k_ple_conv_add.bin"
INCBIN_K kb_ple_conv_add_b8,    "k_ple_conv_add_b8.bin"
INCBIN_K kb_conv4_silu,         "k_conv4_silu.bin"
INCBIN_K kb_conv4_silu_b4,      "k_conv4_silu_b4.bin"
INCBIN_K kb_delta128_f32,       "k_delta128_f32.bin"
INCBIN_K kb_delta128_b4_fast,   "k_delta128_b4_fast.bin"
INCBIN_K kb_gdn_norm_gate_f32,  "k_gdn_norm_gate_f32.bin"
INCBIN_K kb_moe_router,         "k_moe_router.bin"
INCBIN_K kb_moe_dedup_b1,       "k_moe_dedup_b1.bin"
INCBIN_K kb_rtr_dedup_b4,       "k_router_dedup_b8.bin"
INCBIN_K kb_swiglu,             "k_swiglu.bin"
INCBIN_K kb_scale_silu,         "k_scale_silu.bin"
INCBIN_K kb_add_shexp,          "k_add_shexp.bin"
INCBIN_K kb_init_hc,            "k_init_hc.bin"
INCBIN_K kb_quant_q8_1,         "k_quant_q8_1.bin"
INCBIN_K kb_copy_f32,           "k_copy_f32.bin"
INCBIN_K kb_mtp_pack_eh,        "k_mtp_pack_eh.bin"
INCBIN_K kb_argmax_s1,          "k_argmax_s1.bin"
INCBIN_K kb_argmax_s2,          "k_argmax_s2.bin"

INCBIN_K kb_stq_spec1_gemv,     "k_stq_spec1_gemv.bin"
INCBIN_K kb_stq_spec1_n64,      "k_stq_spec1_n64_fast.bin"
INCBIN_K kb_stq_spec1_n96,      "k_stq_spec1_n96_fast.bin"
INCBIN_K kb_stq_split_red,      "k_stq_split_reduce.bin"
INCBIN_K kb_stq_pair1_gu,       "k_stq_pair1_moe_gu.bin"
INCBIN_K kb_stq_pair1_dn,       "k_stq_pair1_moe_dn.bin"
INCBIN_K kb_stq_build_2bit,     "k_stq_build_head_2bit.bin"
INCBIN_K kb_stq_head_scr,       "k_stq_head_screen_2bit.bin"
INCBIN_K kb_stq_head_pick,      "k_stq_head_pick_toph.bin"
INCBIN_K kb_stq_head_vfy96,     "k_stq_head_verify_n96.bin"

INCBIN_K kb_qsa_qk_rope,        "k_qsa_qk_rope.bin"
INCBIN_K kb_qsa_iprep,          "k_qsa_iprep.bin"
INCBIN_K kb_qsa_score,          "k_qsa_score.bin"
INCBIN_K kb_qsa_topk,           "k_qsa_topk.bin"
INCBIN_K kb_qsa_attn,           "k_qsa_attn.bin"
INCBIN_K kb_qsa_combine,        "k_qsa_combine.bin"
INCBIN_K kb_qsa_attn_pf,        "k_qsa_attn_pf.bin"

INCBIN_K kb_exp_gather,         "k_q4stq_exp_gather.bin"
INCBIN_K kb_pf_moe_prep,        "k_q4stq_pf_moe_prep.bin"
INCBIN_K kb_pf_had128_suh,      "k_dsv41_had128_suh_batch.bin"
INCBIN_K kb_pf_spec1_n96,       "k_stq_spec1_n96_wmma_pf.bin"
INCBIN_K kb_pf_spec1_n64,       "k_stq_spec1_n64_wmma_pf.bin"
INCBIN_K kb_pf_pair1_gu,        "k_stq_pair1_wmma_moe_gu.bin"
INCBIN_K kb_pf_pair1_dn,        "k_stq_pair1_wmma_moe_dn.bin"
INCBIN_K kb_pf_glue,            "k_dsv41_pf_glue.bin"
INCBIN_K kb_pf_gdn_scan,        "pf_gdn_scan.bin"
INCBIN_K kb_pf_conv_c,          "pf_conv_c.bin"
INCBIN_K kb_pf_ple_gate,        "pf_misc_ple_gate.bin"
INCBIN_K kb_pf_ple_conv,        "pf_misc_ple_conv.bin"
INCBIN_K kb_pf_rowdot,          "pf_misc_rowdot.bin"
INCBIN_K kb_pf_mtp_pack,        "pf_misc_mtp_pack.bin"
INCBIN_K kb_pf_rowcopy,         "pf_misc_rowcopy.bin"

INCBIN_PFG kb_pfg_hc_dn,        "pf_gemm_hc_dn"
INCBIN_PFG kb_pfg_hc_up,        "pf_gemm_hc_up"
INCBIN_PFG kb_pfg_gdn_ba,       "pf_gemm_gdn_ba"
INCBIN_PFG kb_pfg_router,       "pf_gemm_bf16_router"
INCBIN_PFG kb_pfg_ple,          "pf_gemm_bf16_ple"
INCBIN_PFG kb_pfg_indexer,      "pf_gemm_bf16_indexer"
INCBIN_K kb_stream_copy,        "k_stream_copy.bin"

align 8
kblob_tab:
    KTAB_ENT kb_gemv_q8
    KTAB_ENT kb_gemv_q8_b4_fast
    KTAB_ENT kb_gemv_q8_b4_k8192
    KTAB_ENT kb_gemv_q8_b4_k256
    KTAB_ENT kb_gemv_bf16
    KTAB_ENT kb_gemv_bf16_b8_fast
    KTAB_ENT kb_gemv_f32
    KTAB_ENT kb_hc_norm
    KTAB_ENT kb_hc_pre_mix
    KTAB_ENT kb_hc_combine
    KTAB_ENT kb_hc_up_mix_b4
    KTAB_ENT kb_ple_conv_add
    KTAB_ENT kb_ple_conv_add_b8
    KTAB_ENT kb_conv4_silu
    KTAB_ENT kb_conv4_silu_b4
    KTAB_ENT kb_delta128_f32
    KTAB_ENT kb_delta128_b4_fast
    KTAB_ENT kb_gdn_norm_gate_f32
    KTAB_ENT kb_moe_router
    KTAB_ENT kb_moe_dedup_b1
    KTAB_ENT kb_rtr_dedup_b4
    KTAB_ENT kb_swiglu
    KTAB_ENT kb_scale_silu
    KTAB_ENT kb_add_shexp
    KTAB_ENT kb_init_hc
    KTAB_ENT kb_quant_q8_1
    KTAB_ENT kb_copy_f32
    KTAB_ENT kb_mtp_pack_eh
    KTAB_ENT kb_argmax_s1
    KTAB_ENT kb_argmax_s2
    KTAB_ENT kb_stq_spec1_gemv
    KTAB_ENT kb_stq_spec1_n64
    KTAB_ENT kb_stq_spec1_n96
    KTAB_ENT kb_stq_split_red
    KTAB_ENT kb_stq_pair1_gu
    KTAB_ENT kb_stq_pair1_dn
    KTAB_ENT kb_stq_build_2bit
    KTAB_ENT kb_stq_head_scr
    KTAB_ENT kb_stq_head_pick
    KTAB_ENT kb_stq_head_vfy96
    KTAB_ENT kb_qsa_qk_rope
    KTAB_ENT kb_qsa_iprep
    KTAB_ENT kb_qsa_score
    KTAB_ENT kb_qsa_topk
    KTAB_ENT kb_qsa_attn
    KTAB_ENT kb_qsa_combine
    KTAB_ENT kb_qsa_attn_pf
    KTAB_ENT kb_exp_gather
    KTAB_ENT kb_pf_moe_prep
    KTAB_ENT kb_pf_had128_suh
    KTAB_ENT kb_pf_spec1_n96
    KTAB_ENT kb_pf_spec1_n64
    KTAB_ENT kb_pf_pair1_gu
    KTAB_ENT kb_pf_pair1_dn
    KTAB_ENT kb_pf_glue
    KTAB_ENT kb_pf_gdn_scan
    KTAB_ENT kb_pf_conv_c
    KTAB_ENT kb_pf_ple_gate
    KTAB_ENT kb_pf_ple_conv
    KTAB_ENT kb_pf_rowdot
    KTAB_ENT kb_pf_mtp_pack
    KTAB_ENT kb_pf_rowcopy
    KTAB_ENT kb_pfg_hc_dn
    KTAB_ENT kb_pfg_hc_up
    KTAB_ENT kb_pfg_gdn_ba
    KTAB_ENT kb_pfg_router
    KTAB_ENT kb_pfg_ple
    KTAB_ENT kb_pfg_indexer
    KTAB_ENT kb_stream_copy

m_fwd_err:      db '[QWEN4-STQ] FATAL runtime error code=0x',0
m_fwd_nl:       db 10,0

section .bss
align 16
global g_state
global g_arena
global g_code_vram
global g_kva
global g_ka_ptr
global g_ctx
global g_ctx_max_seq
global g_ctx_layer_stride
global g_ctx_v_off
global g_ctx_ik_off
global g_ctx_ip_off
global g_ctx_npool_cap
global g_ctx_scores_off
global g_ctx_total_bytes
global g_gdn_cur
global g_conv_cur
global g_ple_cur
global g_cur_slot
global g_tok_hist_ptr
global g_use_head_screen
global g_total_gpu_bytes
global g_profile
global g_prof_ns
global g_prof_t0

g_state:                resq 1
g_arena:                resq 1
g_code_vram:            resq 1
g_kva:                  resq KID_COUNT
g_ka_ptr:               resq 1
g_ctx:                  resq 1
g_ctx_max_seq:          resd 1
g_ctx_npool_cap:        resd 1
g_ctx_layer_stride:     resq 1
g_ctx_v_off:            resq 1
g_ctx_ik_off:           resq 1
g_ctx_ip_off:           resq 1
g_ctx_scores_off:       resq 1
g_ctx_total_bytes:      resq 1
g_gdn_cur:              resq 1
g_conv_cur:             resq 1
g_ple_cur:              resq 1
g_cur_slot:             resd 1
g_use_head_screen:      resd 1
g_tok_hist_ptr:         resq 1
g_total_gpu_bytes:      resq 1
g_profile:              resd 1
                        resd 1
g_prof_t0:              resq 1
g_prof_ns:              resq PROF_COUNT
g_mtp_inflight:         resd 1
                        resd 1

; Temporary B=4 checkpoint slot indices for verify
vfy_slots:              resd 4

section .text
global qwen4_stq_ctx_init
global qwen4_stq_reset_state
global qwen4_stq_forward_b1
global qwen4_stq_mtp_step
global qwen4_stq_verify_b4
global qwen4_stq_commit_slot
global qwen4_stq_run_lm_head_from_hc
global qwen4_stq_qsa_layer
global qwen4_stq_enq
global qwen4_stq_alloc_ka
global qwen4_stq_reset_ka
global qwen4_stq_sync_checked
global qwen4_stq_prof_mark
global qwen4_stq_prof_acc

fwd_fatal:
    push rdi
    lea rdi, [m_fwd_err]
    call kfd_print_str
    pop rdi
    call kfd_print_hex64
    lea rdi, [m_fwd_nl]
    call kfd_print_str
    mov edi, 1
    mov eax, SYS_exit_group
    syscall

qwen4_stq_reset_ka:
    mov rax, [g_arena]
    add rax, KSLOT_KERNARG_BASE
    mov [g_ka_ptr], rax
    ret

qwen4_stq_alloc_ka:
    mov rax, [g_ka_ptr]
    add qword [g_ka_ptr], KSLOT_KERNARG_STRIDE
    ret

; qwen4_stq_enq(edi=kid, esi=grid_x, edx=block_x, rcx=ka, r8d=lds, r9d=bar)
qwen4_stq_enq:
    lea rax, [g_kva]
    mov rdi, [rax + rdi * 8]
    ; kfd_enqueue(rdi=desc, rsi=ka, rdx=grid_x, rcx=block_x, r8=lds, r9=bar)
    mov eax, esi                    ; grid_x
    mov r10d, edx                   ; block_x
    mov rsi, rcx                    ; ka
    mov edx, eax                    ; grid_x
    mov ecx, r10d                   ; block_x
    jmp kfd_enqueue

qwen4_stq_sync_checked:
    call kfd_sync
    test eax, eax
    js kfd_batch_abort
    ret

; Opt-in phase profiler helpers (zero cost when g_profile == 0)
prof_clock_ns:
    sub rsp, 24
    mov edi, CLOCK_MONOTONIC
    lea rsi, [rsp]
    mov eax, SYS_clock_gettime
    syscall
    mov rax, [rsp]
    imul rax, rax, 1000000000
    add rax, [rsp + 8]
    add rsp, 24
    ret

qwen4_stq_prof_mark:
    cmp dword [g_profile], 0
    je .done
    sub rsp, 8
    call prof_clock_ns
    mov [g_prof_t0], rax
    add rsp, 8
.done:
    ret

; qwen4_stq_prof_acc(edi = bucket, esi = do_sync)
qwen4_stq_prof_acc:
    cmp dword [g_profile], 0
    je .done
    push rbx
    push r12
    sub rsp, 8
    mov ebx, edi
    mov r12d, esi
    test r12d, r12d
    jz .no_sync
    call qwen4_stq_sync_checked
.no_sync:
    call prof_clock_ns
    mov rdx, rax
    sub rdx, [g_prof_t0]
    mov [g_prof_t0], rax
    lea rcx, [g_prof_ns]
    add [rcx + rbx * 8], rdx
    add rsp, 8
    pop r12
    pop rbx
.done:
    ret

%macro PROF_MARK 0
    cmp dword [g_profile], 0
    je %%skip
    call qwen4_stq_prof_mark
%%skip:
%endmacro

%macro PROF_ACC 2
    cmp dword [g_profile], 0
    je %%skip
    mov edi, %1
    mov esi, %2
    call qwen4_stq_prof_acc
%%skip:
%endmacro

%macro ALLOC_KA 1
    mov %1, [g_ka_ptr]
    add qword [g_ka_ptr], KSLOT_KERNARG_STRIDE
%endmacro

; ENQ kid, grid_x, block_x, lds, bar  (expects ka in r9)
%macro ENQ 5
    lea rdi, [g_kva]
    mov rdi, [rdi + (%1) * 8]
    mov rsi, r9
    mov edx, %2
    mov ecx, %3
    mov r8d, %4
    mov r9d, %5
    call kfd_enqueue
%endmacro

; ============================================================================
; qwen4_stq_ctx_init(edi = max_seq, esi = use_head_screen) -> eax (0 ok)
; ============================================================================
qwen4_stq_ctx_init:
    push rbx
    push r12
    push r13
    push r14
    push r15

    ; Clamp & round max_seq to multiple of 1024 in [4096..1048576]
    mov eax, edi
    test eax, eax
    jnz .ms_non0
    mov eax, QSA_DEFAULT_MAX_SEQ
.ms_non0:
    cmp eax, QSA_MIN_MAX_SEQ
    jae .ms_lo
    mov eax, QSA_MIN_MAX_SEQ
.ms_lo:
    cmp eax, QSA_MAX_MAX_SEQ
    jbe .ms_hi
    mov eax, QSA_MAX_MAX_SEQ
.ms_hi:
    add eax, 1023
    and eax, ~1023
    mov [g_ctx_max_seq], eax
    mov [g_use_head_screen], esi

    ; Start GPU byte accounting from resident weights
    mov rax, [g_vram_weights_bytes]
    mov [g_total_gpu_bytes], rax

    ; 1. Compute total code arena size (each blob aligned to 4K + 4K guard)
    xor r12d, r12d                  ; total bytes
    xor ecx, ecx
    lea rbx, [kblob_tab]
.sz_lp:
    cmp ecx, KID_COUNT
    jae .alloc_code
    mov rax, [rbx + 8]
    add rax, 4096 + 4095
    and rax, ~4095
    add r12, rax
    add rbx, 16
    inc ecx
    jmp .sz_lp

.alloc_code:
    mov rdi, r12
    mov rsi, KFD_ALLOC_GTT_EXEC
    call kfd_alloc
    test rax, rax
    jz .err_alloc
    mov [g_code_vram], rax
    add [g_total_gpu_bytes], r12

    ; Zero code arena and upload all blobs
    mov rdi, rax
    xor eax, eax
    mov rcx, r12
    shr rcx, 3
    rep stosq

    mov r13, [g_code_vram]
    xor r14d, r14d
    lea rbx, [kblob_tab]
.up_lp:
    cmp r14d, KID_COUNT
    jae .alloc_arena
    lea rax, [g_kva]
    mov [rax + r14 * 8], r13
    mov rsi, [rbx + 0]
    mov rcx, [rbx + 8]
    mov rdi, r13
    rep movsb
    mov rax, [rbx + 8]
    add rax, 4096 + 4095
    and rax, ~4095
    add r13, rax
    add rbx, 16
    inc r14d
    jmp .up_lp

.alloc_arena:
    ; Initialize dedicated KFD copy queue if weight streaming uses Pool A VRAM
    lea rax, [g_kva]
    mov rdi, [rax + KID_STREAM_COPY * 8]
    call qwen4_stq_ws_init_copy

    ; 2. Allocate 2 MiB coherent GTT arena
    mov rdi, KSLOT_ARENA_SIZE
    mov rsi, KFD_ALLOC_GTT_COHERENT
    call kfd_alloc
    test rax, rax
    jz .err_alloc
    mov [g_arena], rax
    add qword [g_total_gpu_bytes], KSLOT_ARENA_SIZE

    ; 3. Allocate 512 MiB state BO in VRAM
    mov rdi, ST_TOTAL_SIZE
    mov rsi, KFD_ALLOC_VRAM_PUBLIC
    call kfd_alloc
    test rax, rax
    jz .err_alloc
    mov [g_state], rax
    add qword [g_total_gpu_bytes], ST_TOTAL_SIZE

    ; Copy PAIR1 GPU codebook table into g_state + ACT_PAIR1_TABLE
    mov rdi, rax
    add rdi, ACT_PAIR1_TABLE
    lea rsi, [pair1_gpu_tbl_ro]
    mov ecx, STQ_PAIR1_GPU_BYTES
    rep movsb

    ; 4. Allocate dynamic QSA context store (FP16 KV, contiguous 1 GiB chunks + exact tail)
    mov eax, [g_ctx_max_seq]
    mov rdx, rax
    shl rdx, 10                     ; max_seq * 1024 = V_OFF
    mov [g_ctx_v_off], rdx
    mov rdx, rax
    shl rdx, 11                     ; max_seq * 2048 = IK_OFF
    mov [g_ctx_ik_off], rdx
    imul rdx, rax, 2304             ; max_seq * 2304 = IP_OFF
    mov [g_ctx_ip_off], rdx
    imul rdx, rax, QSA_KV_F16_BPP   ; max_seq * 2368 = LAYER_STRIDE
    mov [g_ctx_layer_stride], rdx
    imul rcx, rdx, QSA_CTX_LAYERS   ; 11 * LAYER_STRIDE = SCORES_OFF
    mov [g_ctx_scores_off], rcx
    mov edx, eax
    shr edx, 2
    add edx, 64
    mov [g_ctx_npool_cap], edx
    ; total = align64k(SCORES_OFF + 64 * npool_cap * 4)
    mov eax, edx
    shl rax, 8                      ; 64 * 4 * npool_cap
    add rax, rcx
    add rax, 0xFFFF
    and rax, ~0xFFFF
    mov [g_ctx_total_bytes], rax
    add [g_total_gpu_bytes], rax

    mov r12, rax                    ; remaining ctx bytes
    xor r13d, r13d                  ; first chunk flag
.ctx_alloc_lp:
    test r12, r12
    jz .ctx_alloc_done
    mov rdi, 0x40000000             ; 1 GiB
    cmp r12, rdi
    cmovb rdi, r12
    push rdi
    mov rsi, KFD_ALLOC_VRAM_PUBLIC
    call kfd_alloc
    pop rdi
    test rax, rax
    jz .err_alloc
    test r13d, r13d
    jnz .ctx_not_first
    mov [g_ctx], rax
    mov r13d, 1
.ctx_not_first:
    sub r12, rdi
    jmp .ctx_alloc_lp
.ctx_alloc_done:

    ; 5. Build 2-bit Lloyd-Max LM head shadow on GPU when g_lm_n == 96
    cmp dword [g_lm_n], 96
    jne .skip_2bit
    mov rdi, LM_W2BIT_SIZE
    mov rsi, KFD_ALLOC_VRAM_PUBLIC
    call kfd_alloc
    test rax, rax
    jz .err_alloc
    mov [g_lm_w2bit], rax
    add qword [g_total_gpu_bytes], LM_W2BIT_SIZE

    call qwen4_stq_reset_ka
    mov edi, 96
    mov esi, [g_trunk_win_mask]
    call qwen4_stq_spec1_params     ; eax=mult, edx=(rax>>32)=mask
    mov rdx, rax
    shr rdx, 32

    ALLOC_KA r9
    mov rcx, [g_lm_w2bit]
    mov [r9 + 0x00], rcx
    mov rcx, [g_lm_trellis]
    mov [r9 + 0x08], rcx
    mov rcx, [g_lm_suh]
    mov [r9 + 0x10], rcx
    mov rcx, [g_lm_svh]
    mov [r9 + 0x18], rcx
    mov dword [r9 + 0x20], Q4_N_VOCAB
    mov dword [r9 + 0x24], Q4_N_EMBD
    mov [r9 + 0x28], eax            ; mult
    mov [r9 + 0x2C], edx            ; mask
    mov eax, [g_trunk_win_mask]
    mov [r9 + 0x30], eax
    mov dword [r9 + 0x34], 0        ; pack order
    mov qword [r9 + 0x38], 0
    ; grid = (248320/128) * (2048/128) * 256 = 1940 * 16 * 256 = 7,946,240
    ENQ KID_STQ_BUILD_2BIT, (STQ_HEAD_CHUNKS * 16 * 256), 256, 32768, 2
    call kfd_sync
    test eax, eax
    js kfd_batch_abort
.skip_2bit:

    call qwen4_stq_reset_state
    xor eax, eax
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.err_alloc:
    mov rdi, 0x5301
    jmp fwd_fatal

; ============================================================================
; qwen4_stq_reset_state() - Zero active GDN/Conv/PLE slot 0
; ============================================================================
qwen4_stq_reset_state:
    mov dword [g_cur_slot], 0
    mov dword [g_mtp_inflight], 0
    mov rax, [g_state]
    mov [g_gdn_cur], rax
    lea rdx, [rax + ST_GDN_CONV]
    mov [g_conv_cur], rdx
    lea rdx, [rax + ST_PLE_CONV]
    mov [g_ple_cur], rdx
    ; Zero 64 MiB slot 0 directly via CPU (VRAM_PUBLIC is CPU-mapped)
    mov rdi, rax
    xor eax, eax
    mov rcx, ST_SLOT_STRIDE / 8
    rep stosq
    cmp dword [g_ws_active], 0
    je .done_rst
    sub rsp, 8
    call qwen4_stq_ws_unpin_pending
    add rsp, 8
.done_rst:
    ret

; ============================================================================
; Internal: run_stq_spec1
;   rdi=y, rsi=tr, rdx=x, rcx=suh, r8=svh, r9d=N
;   stack args (pushed before call): [rsp+8]=K, [rsp+16]=y_stride, [rsp+24]=n_tok,
;                                    [rsp+32]=rate_n, [rsp+40]=split_k, [rsp+48]=bar
; ============================================================================
run_stq_spec1:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 24                     ; [rsp+0]=orig_y, [rsp+8]=mult, [rsp+16]=mask

    mov [rsp + 0], rdi              ; orig_y
    mov r12, rsi                    ; tr
    mov r13, rdx                    ; x
    mov r14, rcx                    ; suh
    mov r15, r8                     ; svh
    mov ebx, r9d                    ; N

    ; Lookup SPEC1 params for rate_n
    mov edi, [rbp + 40]             ; rate_n
    mov esi, [g_trunk_win_mask]
    call qwen4_stq_spec1_params
    mov [rsp + 8], eax              ; mult
    shr rax, 32
    mov [rsp + 16], eax             ; mask

    ; Destination: orig_y if split_k <= 1, else g_state + ACT_SPLIT_PART
    mov eax, [rbp + 48]             ; split_k
    cmp eax, 1
    jbe .dst_direct
    mov rdi, [g_state]
    add rdi, ACT_SPLIT_PART
    jmp .dst_ok
.dst_direct:
    mov rdi, [rsp + 0]
.dst_ok:
    ALLOC_KA r9
    mov [r9 + 0x00], rdi            ; y_f32
    mov [r9 + 0x08], r12            ; trellis
    mov [r9 + 0x10], r13            ; x_f32
    mov [r9 + 0x18], r14            ; suh
    mov [r9 + 0x20], r15            ; svh
    mov [r9 + 0x28], ebx            ; N
    mov eax, [rbp + 16]             ; K
    mov [r9 + 0x2C], eax
    mov eax, [rbp + 24]             ; y_stride
    mov [r9 + 0x30], eax
    mov eax, [rbp + 32]             ; n_tok
    mov [r9 + 0x34], eax
    mov eax, [rbp + 40]             ; rate_n
    mov [r9 + 0x38], eax
    mov eax, [rsp + 8]              ; mult
    mov [r9 + 0x3C], eax
    mov eax, [rsp + 16]             ; mask
    mov [r9 + 0x40], eax
    mov eax, [g_trunk_win_mask]
    mov [r9 + 0x44], eax
    mov dword [r9 + 0x48], 0        ; flags: pack order, single group
    mov eax, [rbp + 48]             ; split_k
    test eax, eax
    jnz .sk_nz
    mov eax, 1
.sk_nz:
    mov [r9 + 0x4C], eax
    ; split_out_stride = n_tok * y_stride
    mov ecx, [rbp + 32]
    imul ecx, [rbp + 24]
    mov [r9 + 0x50], ecx
    mov dword [r9 + 0x54], 1        ; n_groups = 1
    mov qword [r9 + 0x58], 0
    mov dword [r9 + 0x60], 0
    mov dword [r9 + 0x64], 0
    mov dword [r9 + 0x68], 0
    mov dword [r9 + 0x6C], 0

    ; grid_x = split_k * (N / 128) * 256 = split_k * N * 2
    mov edx, ebx
    shl edx, 1
    imul edx, eax                   ; grid_x

    ; Pick kernel by rate_n: 96 -> fast96, 64 -> fast64, else generic gemv
    mov eax, [rbp + 40]
    mov edi, KID_STQ_SPEC1_GEMV
    cmp eax, 96
    jne .chk64
    mov edi, KID_STQ_SPEC1_N96
    jmp .do_enq
.chk64:
    cmp eax, 64
    jne .do_enq
    mov edi, KID_STQ_SPEC1_N64
.do_enq:
    lea rax, [g_kva]
    mov rdi, [rax + rdi * 8]
    mov rsi, r9
    mov ecx, 256
    mov r8d, 4096
    mov r9d, [rbp + 56]             ; bar
    call kfd_enqueue

    ; If split_k > 1, reduce partial slices into orig_y
    mov eax, [rbp + 48]
    cmp eax, 1
    jbe .done
    ; Only contiguous y_stride == N*4 supported for split_k > 1
    ALLOC_KA r9
    mov rdi, [rsp + 0]
    mov [r9 + 0x00], rdi            ; out_f32
    mov rdi, [g_state]
    add rdi, ACT_SPLIT_PART
    mov [r9 + 0x08], rdi            ; partial_f32
    mov ecx, [rbp + 32]             ; n_tok
    imul ecx, ebx                   ; total_elems = n_tok * N
    mov [r9 + 0x10], ecx
    mov [r9 + 0x14], eax            ; n_splits
    mov edx, ecx
    shl edx, 2                      ; split_stride_bytes = total_elems * 4
    mov [r9 + 0x18], edx
    mov dword [r9 + 0x1C], 0
    mov qword [r9 + 0x20], 0
    ; grid_x = ((total_elems + 1023) / 1024) * 256
    lea edx, [ecx + 1023]
    shr edx, 10
    shl edx, 8
    ENQ KID_STQ_SPLIT_RED, edx, 256, 0, 1
.done:
    add rsp, 24
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

; Convenience macro: CALL_SPEC1 y, tr, x, suh, svh, N, K, y_stride, n_tok, rate_n, split_k, bar
%macro CALL_SPEC1 12
    push qword %12
    push qword %11
    push qword %10
    push qword %9
    push qword %8
    push qword %7
    mov rdi, %1
    mov rsi, %2
    mov rdx, %3
    mov rcx, %4
    mov r8,  %5
    mov r9d, %6
    call run_stq_spec1
    add rsp, 48
%endmacro

; ============================================================================
; Dense Q8_0 / BF16 / F32 / Q8_1 helpers (for HC, ssm_ba, router, PLE, MTP)
; ============================================================================
; run_gemv_q8_b1(rdi=y, rsi=W, rdx=x_q8, ecx=M, r8d=K, r9d=bar)
run_gemv_q8_b1:
    push rbx
    mov ebx, r9d
    ALLOC_KA r9
    mov [r9 + 0x00], rdi
    mov [r9 + 0x08], rsi
    mov [r9 + 0x10], rdx
    mov [r9 + 0x18], ecx
    mov [r9 + 0x1C], r8d
    shl ecx, 4                      ; (M/2)*32 = M*16
    ENQ KID_GEMV_Q8, ecx, 32, 0, ebx
    pop rbx
    ret

; run_gemv_bf16_b1(rdi=y, rsi=W, rdx=x, ecx=M, r8d=K, r9d=bar)
run_gemv_bf16_b1:
    push rbx
    mov ebx, r9d
    ALLOC_KA r9
    mov [r9 + 0x00], rdi
    mov [r9 + 0x08], rsi
    mov [r9 + 0x10], rdx
    mov [r9 + 0x18], ecx
    mov [r9 + 0x1C], r8d
    mov dword [r9 + 0x20], 0        ; B=1 mode
    mov dword [r9 + 0x24], 0
    mov dword [r9 + 0x28], 1
    shl ecx, 5                      ; M * 32
    ENQ KID_GEMV_BF16, ecx, 32, 0, ebx
    pop rbx
    ret

; run_gemv_bf16_b4(rdi=y, rsi=W, rdx=x, ecx=M, r8d=K, r9d=y_stride, [rsp+8]=x_stride, [rsp+16]=bar)
run_gemv_bf16_b4:
    push rbx
    mov ebx, [rsp + 24]             ; bar
    mov r10d, [rsp + 16]            ; x_stride
    mov eax, r9d                    ; y_stride
    ALLOC_KA r9
    mov [r9 + 0x00], rdi
    mov [r9 + 0x08], rsi
    mov [r9 + 0x10], rdx
    mov [r9 + 0x18], ecx
    mov [r9 + 0x1C], r8d
    mov [r9 + 0x20], eax
    mov [r9 + 0x24], r10d
    mov dword [r9 + 0x28], 4
    shl ecx, 5
    ENQ KID_GEMV_BF16, ecx, 32, 0, ebx
    pop rbx
    ret

; run_gemv_f32_b1(rdi=y, rsi=W, rdx=x, ecx=M, r8d=K, r9d=bar)
run_gemv_f32_b1:
    push rbx
    mov ebx, r9d
    ALLOC_KA r9
    mov [r9 + 0x00], rdi
    mov [r9 + 0x08], rsi
    mov [r9 + 0x10], rdx
    mov [r9 + 0x18], ecx
    mov [r9 + 0x1C], r8d
    mov dword [r9 + 0x20], 0
    mov dword [r9 + 0x24], 0
    mov dword [r9 + 0x28], 1
    shl ecx, 5
    ENQ KID_GEMV_F32, ecx, 32, 0, ebx
    pop rbx
    ret

; run_quant_q8_1(rdi=dst_q8, rsi=src_f32, edx=K_elems, ecx=bar)
run_quant_q8_1:
    push rbx
    mov ebx, ecx
    ALLOC_KA r9
    mov [r9 + 0x00], rdi
    mov [r9 + 0x08], rsi
    mov [r9 + 0x10], edx
    ENQ KID_QUANT_Q8_1, edx, 32, 0, ebx
    pop rbx
    ret

; ============================================================================
; HC Mix Helpers (expect rbx = g_state)
; ============================================================================
; run_hc_mix_b1(rdi=norm_w, rsi=down_w, rdx=up_w, ecx=M_down (260 or 256))
run_hc_mix_b1:
    push r12
    push r13
    push r14
    mov r12, rsi                    ; down_w
    mov r13, rdx                    ; up_w
    mov r14d, ecx                   ; M_down

    ; 1. Grouped RMSNorm + fused Q8_1 -> ACT_XN, ACT_XN_Q8
    ALLOC_KA r9
    lea rax, [rbx + ACT_XN]
    mov [r9 + 0x00], rax
    lea rax, [rbx + ACT_RES_HC]
    mov [r9 + 0x08], rax
    mov [r9 + 0x10], rdi
    mov dword [r9 + 0x18], Q4_N_EMBD
    mov dword [r9 + 0x1C], Q4_RMS_EPS_F32
    lea rax, [rbx + ACT_XN_Q8]
    mov [r9 + 0x20], rax
    ENQ KID_HC_NORM, (4 * 256), 256, 1024, 1

    ; 2. Down + inject GEMV (Q8_0, M_down x 8192) -> ACT_HC_LO_INJ
    lea rdi, [rbx + ACT_HC_LO_INJ]
    mov rsi, r12
    lea rdx, [rbx + ACT_XN_Q8]
    mov ecx, r14d
    mov r8d, Q4_HC_DIM
    mov r9d, 1
    call run_gemv_q8_b1

    ; 3. silu(lo * 0.25) -> ACT_LO_Q8
    ALLOC_KA r9
    lea rax, [rbx + ACT_LO_Q8]
    mov [r9 + 0x00], rax
    lea rax, [rbx + ACT_HC_LO_INJ]
    mov [r9 + 0x08], rax
    mov dword [r9 + 0x10], Q4_HC_LR
    ENQ KID_SCALE_SILU, 256, 256, 0, 1

    ; 4. Up GEMV (Q8_0, 8192 x 256) -> ACT_HC_GATE
    lea rdi, [rbx + ACT_HC_GATE]
    mov rsi, r13
    lea rdx, [rbx + ACT_LO_Q8]
    mov ecx, Q4_HC_DIM
    mov r8d, Q4_HC_LR
    mov r9d, 1
    call run_gemv_q8_b1

    ; 5. Pre-mix + fused Q8_1 -> ACT_CUR, ACT_CUR_Q8
    ALLOC_KA r9
    lea rax, [rbx + ACT_CUR]
    mov [r9 + 0x00], rax
    lea rax, [rbx + ACT_XN]
    mov [r9 + 0x08], rax
    lea rax, [rbx + ACT_HC_GATE]
    mov [r9 + 0x10], rax
    lea rax, [rbx + ACT_CUR_Q8]
    mov [r9 + 0x18], rax
    ENQ KID_HC_PRE_MIX, Q4_N_EMBD, 256, 0, 1

    pop r14
    pop r13
    pop r12
    ret

; run_hc_mix_b4(rdi=norm_w, rsi=down_w, rdx=up_w, ecx=M_down (260 or 256))
run_hc_mix_b4:
    push r12
    push r13
    push r14
    mov r12, rsi
    mov r13, rdx
    mov r14d, ecx

    ; 1. Grouped RMSNorm x 16 groups (4 tokens x 4 streams)
    ALLOC_KA r9
    lea rax, [rbx + ACT_XN]
    mov [r9 + 0x00], rax
    lea rax, [rbx + ACT_RES_HC]
    mov [r9 + 0x08], rax
    mov [r9 + 0x10], rdi
    mov dword [r9 + 0x18], Q4_N_EMBD
    mov dword [r9 + 0x1C], Q4_RMS_EPS_F32
    lea rax, [rbx + ACT_XN_Q8]
    mov [r9 + 0x20], rax
    ENQ KID_HC_NORM, (16 * 256), 256, 1024, 1

    ; 2. Down + inject B=4 K=8192 GEMV -> ACT_HC_LO_INJ (stride 2048B)
    ALLOC_KA r9
    lea rax, [rbx + ACT_HC_LO_INJ]
    mov [r9 + 0x00], rax
    mov [r9 + 0x08], r12
    lea rax, [rbx + ACT_XN_Q8]
    mov [r9 + 0x10], rax
    mov [r9 + 0x18], r14d
    mov dword [r9 + 0x1C], Q4_HC_DIM
    mov dword [r9 + 0x20], 2048
    mov dword [r9 + 0x24], 10240
    mov eax, r14d
    shl eax, 8                      ; M * 256
    ENQ KID_GEMV_Q8_B4_K8192, eax, 256, 128, 1

    ; 3. silu(lo * 0.25) -> ACT_LO_Q8 for 4 tokens
    ALLOC_KA r9
    lea rax, [rbx + ACT_LO_Q8]
    mov [r9 + 0x00], rax
    lea rax, [rbx + ACT_HC_LO_INJ]
    mov [r9 + 0x08], rax
    mov dword [r9 + 0x10], Q4_HC_LR
    ENQ KID_SCALE_SILU, (4 * 256), 256, 0, 1

    ; 4. Fused HC Up + Pre-Mix + Q8_1 (B=4) -> ACT_CUR, ACT_CUR_Q8
    ALLOC_KA r9
    lea rax, [rbx + ACT_CUR]
    mov [r9 + 0x00], rax
    lea rax, [rbx + ACT_CUR_Q8]
    mov [r9 + 0x08], rax
    mov [r9 + 0x10], r13
    lea rax, [rbx + ACT_LO_Q8]
    mov [r9 + 0x18], rax
    lea rax, [rbx + ACT_XN]
    mov [r9 + 0x20], rax
    ENQ KID_HC_UP_MIX_B4, (64 * 1024), 1024, 512, 1

    pop r14
    pop r13
    pop r12
    ret

; ============================================================================
; qwen4_stq_qsa_layer(edi = pos0, esi = nrows)
; Runs full QSA attention for layer r15 (Q4StqLayer*), expects rbx = g_state.
; Assumes QFULL, K, V are already in ACT_ATTN_{QFULL,K,V} and ACT_CUR has x.
; Writes ACT_ATTN_OUT f32[nrows, 16, 256].
; ============================================================================
qwen4_stq_qsa_layer:
    push r12
    push r13
    push r14
    mov r12d, edi                   ; pos0
    mov r13d, esi                   ; nrows

    ; Layer ctx base = g_ctx + state_idx * g_ctx_layer_stride
    mov eax, [r15 + Q4StqLayer.state_idx]
    imul rax, [g_ctx_layer_stride]
    add rax, [g_ctx]
    mov r14, rax                    ; ctx_layer_base

    ; a. Indexer GEMV -> ACT_QSA_IQK [nrows, 640] (stride 2560)
    mov eax, [r15 + Q4StqLayer.idx_n]
    test eax, eax
    jz .idx_bf16
    ; Trunk QSA: STQ SPEC1 indexer
    lea rdi, [rbx + ACT_QSA_IQK]
    mov rsi, [r15 + Q4StqLayer.idx_tr]
    lea rdx, [rbx + ACT_CUR]
    mov rcx, [r15 + Q4StqLayer.idx_suh]
    mov r8,  [r15 + Q4StqLayer.idx_svh]
    CALL_SPEC1 rdi, rsi, rdx, rcx, r8, QSA_IDX_ROWS, Q4_N_EMBD, ACT_QSA_IQK_STRIDE, r13, rax, 1, 0
    jmp .do_qk_rope
.idx_bf16:
    ; MTP layer 40: BF16 indexer (nrows == 1)
    lea rdi, [rbx + ACT_QSA_IQK]
    mov rsi, [r15 + Q4StqLayer.idx_tr]
    lea rdx, [rbx + ACT_CUR]
    mov ecx, QSA_IDX_ROWS
    mov r8d, Q4_N_EMBD
    xor r9d, r9d
    call run_gemv_bf16_b1

.do_qk_rope:
    ; b. k_qsa_qk_rope (barrier=1): splits Q/gate, Q/K norm, RoPE, stores FP16 K/V
    ALLOC_KA r9
    lea rax, [rbx + ACT_ATTN_Q]
    mov [r9 + KA_QR_Q_OUT], rax
    lea rax, [rbx + ACT_ATTN_GATE]
    mov [r9 + KA_QR_GATE_OUT], rax
    lea rax, [rbx + ACT_ATTN_QFULL]
    mov [r9 + KA_QR_QFULL], rax
    lea rax, [rbx + ACT_ATTN_K]
    mov [r9 + KA_QR_K_IN], rax
    lea rax, [rbx + ACT_ATTN_V]
    mov [r9 + KA_QR_V_IN], rax
    mov [r9 + KA_QR_K_CACHE], r14
    mov rax, r14
    add rax, [g_ctx_v_off]
    mov [r9 + KA_QR_V_CACHE], rax
    mov rax, [r15 + Q4StqLayer.aux0] ; q_norm
    mov [r9 + KA_QR_Q_NORM], rax
    mov rax, [r15 + Q4StqLayer.aux1] ; k_norm
    mov [r9 + KA_QR_K_NORM], rax
    mov [r9 + KA_QR_POS0], r12d
    mov [r9 + KA_QR_NROWS], r13d
    imul eax, r13d, 18 * 32
    ENQ KID_QSA_QK_ROPE, eax, 32, 0, 1

    ; c. k_qsa_iprep (barrier=0): indexer q norm+rope, raw k -> IK, pooled -> IP
    ALLOC_KA r9
    lea rax, [rbx + ACT_QSA_IQK]
    mov [r9 + KA_IP_IQK], rax
    lea rax, [rbx + ACT_QSA_IQ]
    mov [r9 + KA_IP_IQ_OUT], rax
    mov rax, r14
    add rax, [g_ctx_ik_off]
    mov [r9 + KA_IP_IK], rax
    mov rax, r14
    add rax, [g_ctx_ip_off]
    mov [r9 + KA_IP_IP], rax
    mov rax, [r15 + Q4StqLayer.aux2] ; idx_q_norm
    mov [r9 + KA_IP_Q_NORM], rax
    mov rax, [r15 + Q4StqLayer.aux3] ; idx_k_norm
    mov [r9 + KA_IP_K_NORM], rax
    mov [r9 + KA_IP_POS0], r12d
    mov [r9 + KA_IP_NROWS], r13d
    ENQ KID_QSA_IPREP, 256, 256, 4096, 0

    ; d. Sparse indexer selection only if nv_max = (pos0 + nrows) >> 2 > QSA_DENSE_NV
    lea eax, [r12d + r13d]
    shr eax, 2                      ; nv_max
    cmp eax, QSA_DENSE_NV
    jbe .do_attn

    ; k_qsa_score (barrier=1)
    push rax                        ; save nv_max
    ALLOC_KA r9
    lea rcx, [rbx + ACT_QSA_IQ]
    mov [r9 + KA_SC_IQ], rcx
    mov rcx, r14
    add rcx, [g_ctx_ip_off]
    mov [r9 + KA_SC_IP], rcx
    mov rcx, [g_ctx]
    add rcx, [g_ctx_scores_off]
    mov [r9 + KA_SC_SCORES], rcx
    mov [r9 + KA_SC_POS0], r12d
    mov [r9 + KA_SC_NROWS], r13d
    mov ecx, [g_ctx_npool_cap]
    mov [r9 + KA_SC_STRIDE], ecx
    mov [r9 + KA_SC_NV_MAX], eax
    add eax, 127
    and eax, ~127                   ; ceil(nv_max/128)*128
    ENQ KID_QSA_SCORE, eax, 128, 0, 1
    pop rax                         ; nv_max

    ; k_qsa_topk (barrier=1): ncols = max(64, pad64(nv_max + 1))
    lea ecx, [eax + 64]
    and ecx, ~63
    cmp ecx, 64
    jae .nc_ok
    mov ecx, 64
.nc_ok:
    ALLOC_KA r9
    mov rax, [g_ctx]
    add rax, [g_ctx_scores_off]
    mov [r9 + KA_TK_SCORES], rax
    lea rax, [rbx + ACT_QSA_SEL]
    mov [r9 + KA_TK_SEL], rax
    mov [r9 + KA_TK_POS0], r12d
    mov [r9 + KA_TK_NROWS], r13d
    mov eax, [g_ctx_npool_cap]
    mov [r9 + KA_TK_STRIDE], eax
    mov [r9 + KA_TK_NCOLS], ecx
    mov eax, r13d
    shl eax, 10                     ; nrows * 1024
    ENQ KID_QSA_TOPK, eax, 1024, 17920, 1

.do_attn:
    ; Short-context fast path when pos0 + nrows <= QSA_SHORT_CELLS: single k_qsa_attn_pf
    lea eax, [r12d + r13d]
    cmp eax, QSA_SHORT_CELLS
    ja .split_k_attn

    ALLOC_KA r9
    lea rax, [rbx + ACT_ATTN_OUT]
    mov [r9 + KA_APF_OUT], rax
    lea rax, [rbx + ACT_ATTN_Q]
    mov [r9 + KA_APF_Q], rax
    mov [r9 + KA_APF_K_CACHE], r14
    mov rax, r14
    add rax, [g_ctx_v_off]
    mov [r9 + KA_APF_V_CACHE], rax
    lea rax, [rbx + ACT_ATTN_GATE]
    mov [r9 + KA_APF_GATE], rax
    lea rax, [rbx + ACT_QSA_SEL]
    mov [r9 + KA_APF_SEL], rax
    mov [r9 + KA_APF_POS0], r12d
    mov [r9 + KA_APF_NROWS], r13d
    mov dword [r9 + KA_APF_SCALE], Q4_ATTN_SCALE_F32
    mov eax, r13d
    shl eax, 9                      ; nrows * 2 * 256
    ENQ KID_QSA_ATTN_PF, eax, 256, 0, 1
    jmp .done

.split_k_attn:
    ; e. k_qsa_attn (barrier=1)
    ALLOC_KA r9
    lea rax, [rbx + ACT_ATTN_Q]
    mov [r9 + KA_AT_Q], rax
    mov [r9 + KA_AT_K_CACHE], r14
    mov rax, r14
    add rax, [g_ctx_v_off]
    mov [r9 + KA_AT_V_CACHE], rax
    lea rax, [rbx + ACT_QSA_SEL]
    mov [r9 + KA_AT_SEL], rax
    lea rax, [rbx + ACT_QSA_PART_O]
    mov [r9 + KA_AT_PART_O], rax
    lea rax, [rbx + ACT_QSA_PART_ML]
    mov [r9 + KA_AT_PART_ML], rax
    mov [r9 + KA_AT_POS0], r12d
    mov [r9 + KA_AT_NROWS], r13d
    mov dword [r9 + KA_AT_SCALE], Q4_ATTN_SCALE_F32
    imul eax, r13d, 2 * QSA_NCH * 256
    ENQ KID_QSA_ATTN, eax, 256, 0, 1

    ; f. k_qsa_combine (barrier=1)
    ALLOC_KA r9
    lea rax, [rbx + ACT_ATTN_OUT]
    mov [r9 + KA_CB_OUT], rax
    lea rax, [rbx + ACT_ATTN_GATE]
    mov [r9 + KA_CB_GATE], rax
    lea rax, [rbx + ACT_QSA_PART_O]
    mov [r9 + KA_CB_PART_O], rax
    lea rax, [rbx + ACT_QSA_PART_ML]
    mov [r9 + KA_CB_PART_ML], rax
    mov [r9 + KA_CB_POS0], r12d
    mov [r9 + KA_CB_NROWS], r13d
    mov eax, r13d
    shl eax, 9                      ; nrows * 16 * 32
    ENQ KID_QSA_COMBINE, eax, 32, 0, 1

.done:
    pop r14
    pop r13
    pop r12
    ret

; ============================================================================
; Internal: run_moe_pair1(edi = n_tok, esi = max_u, edx = split_u, ecx = overlap_shexp_dn)
; Runs k_q4stq_exp_gather -> k_stq_pair1_moe_gu (+ optional overlapped shd) -> k_stq_pair1_moe_dn (+ reduce).
; Expects r15 = Q4StqLayer*, rbx = g_state, ACT_UNIQ_{IDS,MASK,SLOTS} ready.
; ============================================================================
run_moe_pair1:
    push rbp
    push r12
    push r13
    push r14
    sub rsp, 280                    ; [rsp+0..255]=ws_rec_ids[64], [rsp+256]=overlap_shexp_dn, [rsp+264]=ws_n_uniq, [rsp+268]=ws_need_gl2
    mov [rsp + 256], rcx
    mov dword [rsp + 264], 0
    mov dword [rsp + 268], 0
    mov r12d, edi                   ; n_tok
    mov r13d, esi                   ; max_u (8 for B=1, 32 for B=4)
    mov r14d, edx                   ; split_u (1 or 4)
    xor ebp, ebp                    ; ebp = 1 iff WsEngine active on this trunk layer

    ; Resident path: bypass WsEngine when streaming is off or layer is MTP
    cmp dword [g_ws_active], 0
    je .moe_gather
    cmp dword [r15 + Q4StqLayer.is_mtp], 0
    jne .moe_gather

    ; Streaming path: copy ACT_UNIQ_IDS to coherent host GTT, sync (drains L-1 MoE + L router),
    ; reset kernarg ring, release L-1 deferred pins, then resolve L experts via WsEngine.
    mov ebp, 1
    ALLOC_KA r9
    mov rax, [g_ws_host_ids]
    mov [r9 + 0x00], rax
    lea rax, [rbx + ACT_UNIQ_IDS]
    mov [r9 + 0x08], rax
    mov [r9 + 0x10], r13d           ; N_dwords (8 or 32, multiple of 4)
    ENQ KID_COPY_F32, 256, 256, 0, 1
    call qwen4_stq_sync_checked
    call qwen4_stq_reset_ka
    call qwen4_stq_ws_unpin_pending

    ; Collect valid unique expert IDs (< 256) into rec_ids[0..n_uniq-1]
    mov r8, [g_ws_host_ids]
    mov r9d, [r15 + Q4StqLayer.layer_idx]
    shl r9d, 8
    xor ecx, ecx                    ; i = 0..max_u-1
    xor edx, edx                    ; n_uniq = 0
.ws_col_lp:
    cmp ecx, r13d
    jae .ws_col_done
    mov eax, [r8 + rcx * 4]
    cmp eax, Q4_N_EXPERT
    jae .ws_col_nx
    or eax, r9d
    mov [rsp + rdx * 4], eax
    inc edx
.ws_col_nx:
    inc ecx
    jmp .ws_col_lp
.ws_col_done:
    mov [rsp + 264], edx
    test edx, edx
    jz .moe_gather

    mov ecx, WS_FLAG_ALLOW_DIRECT_GTT
    cmp dword [g_ws_no_promote], 0
    je .ws_fl_ok
    or ecx, WS_FLAG_NO_PROMOTE
.ws_fl_ok:
    mov edi, [r15 + Q4StqLayer.layer_idx]
    mov rsi, rsp
    call qwen4_stq_ws_resolve_layer
    mov [rsp + 268], eax

.moe_gather:
    ; 1. Gather per-unique-expert pointers & rates on GPU
    ALLOC_KA r9
    lea rax, [rbx + ACT_UNIQ_IDS]
    mov [r9 + 0x00], rax
    mov rax, [r15 + Q4StqLayer.exp_table_va]
    mov [r9 + 0x08], rax
    lea rax, [rbx + ACT_EXP_G_PTRS]
    mov [r9 + 0x10], rax
    lea rax, [rbx + ACT_EXP_U_PTRS]
    mov [r9 + 0x18], rax
    lea rax, [rbx + ACT_EXP_D_PTRS]
    mov [r9 + 0x20], rax
    lea rax, [rbx + ACT_EXP_G_SUH]
    mov [r9 + 0x28], rax
    lea rax, [rbx + ACT_EXP_G_SVH]
    mov [r9 + 0x30], rax
    lea rax, [rbx + ACT_EXP_U_SUH]
    mov [r9 + 0x38], rax
    lea rax, [rbx + ACT_EXP_U_SVH]
    mov [r9 + 0x40], rax
    lea rax, [rbx + ACT_EXP_D_SUH]
    mov [r9 + 0x48], rax
    lea rax, [rbx + ACT_EXP_D_SVH]
    mov [r9 + 0x50], rax
    lea rax, [rbx + ACT_EXP_G_N]
    mov [r9 + 0x58], rax
    lea rax, [rbx + ACT_EXP_U_N]
    mov [r9 + 0x60], rax
    lea rax, [rbx + ACT_EXP_D_N]
    mov [r9 + 0x68], rax
    mov [r9 + 0x70], r13d
    mov dword [r9 + 0x74], 0
    ENQ KID_EXP_GATHER, 64, 64, 0, 1

    ; 2. k_stq_pair1_moe_gu (fused Gate+Up+SwiGLU, swiglu_limit=0.0f)
    ALLOC_KA r9
    lea rax, [rbx + ACT_EXP_MID]
    mov [r9 + 0x00], rax
    lea rax, [rbx + ACT_CUR]
    mov [r9 + 0x08], rax
    lea rax, [rbx + ACT_EXP_G_PTRS]
    mov [r9 + 0x10], rax
    lea rax, [rbx + ACT_EXP_U_PTRS]
    mov [r9 + 0x18], rax
    lea rax, [rbx + ACT_EXP_G_SUH]
    mov [r9 + 0x20], rax
    lea rax, [rbx + ACT_EXP_G_SVH]
    mov [r9 + 0x28], rax
    lea rax, [rbx + ACT_EXP_U_SUH]
    mov [r9 + 0x30], rax
    lea rax, [rbx + ACT_EXP_U_SVH]
    mov [r9 + 0x38], rax
    lea rax, [rbx + ACT_EXP_G_N]
    mov [r9 + 0x40], rax
    lea rax, [rbx + ACT_EXP_U_N]
    mov [r9 + 0x48], rax
    lea rax, [rbx + ACT_UNIQ_MASK]
    mov [r9 + 0x50], rax
    lea rax, [rbx + ACT_UNIQ_SLOTS]
    mov [r9 + 0x58], rax
    lea rax, [rbx + ACT_PAIR1_TABLE]
    mov [r9 + 0x60], rax
    mov dword [r9 + 0x68], Q4_N_EMBD
    mov dword [r9 + 0x6C], Q4_N_FF_EXP
    mov dword [r9 + 0x70], Q4_N_EXPERT_USED
    mov eax, [g_exp_flags]
    mov [r9 + 0x74], eax
    mov dword [r9 + 0x78], 0        ; swiglu_limit = 0.0f (unclamped)
    mov dword [r9 + 0x7C], 0
    ; grid_x = max_u * (512 / 128) * 256 = max_u * 1024; bar=3 (GL2_ONLY) only when I/O advanced
    mov eax, r13d
    shl eax, 10
    mov r10d, 1
    cmp dword [rsp + 268], 0
    je .gu_bar_ok
    mov r10d, 3
.gu_bar_ok:
    ENQ KID_STQ_PAIR1_GU, eax, 256, 4096, r10d
    ; When overlap_shexp_dn != 0: run disjoint shg + shu (4 WGs each, bar=0) inside 128-WG moe_gu
    cmp qword [rsp + 256], 0
    je .no_ov_shgu
    mov eax, [r15 + Q4StqLayer.shg_n]
    lea rdi, [rbx + ACT_SHEXP_G]
    mov rsi, [r15 + Q4StqLayer.shg_tr]
    lea rdx, [rbx + ACT_CUR]
    mov rcx, [r15 + Q4StqLayer.shg_suh]
    mov r8,  [r15 + Q4StqLayer.shg_svh]
    CALL_SPEC1 rdi, rsi, rdx, rcx, r8, Q4_N_FF_SHEXP, Q4_N_EMBD, 2048, r12, rax, 1, 0

    mov eax, [r15 + Q4StqLayer.shu_n]
    lea rdi, [rbx + ACT_SHEXP_U]
    mov rsi, [r15 + Q4StqLayer.shu_tr]
    lea rdx, [rbx + ACT_CUR]
    mov rcx, [r15 + Q4StqLayer.shu_suh]
    mov r8,  [r15 + Q4StqLayer.shu_svh]
    CALL_SPEC1 rdi, rsi, rdx, rcx, r8, Q4_N_FF_SHEXP, Q4_N_EMBD, 2048, r12, rax, 1, 0
.no_ov_shgu:
    PROF_ACC PROF_DEC_MOE_GU, 1

    ; 3. k_stq_pair1_moe_dn (Down + topk_w reduce, optional split_u)
    ALLOC_KA r9
    lea rax, [rbx + ACT_MOE_OUT]
    cmp r14d, 1
    jbe .dn_direct
    lea rax, [rbx + ACT_SPLIT_PART]
.dn_direct:
    mov [r9 + 0x00], rax
    lea rax, [rbx + ACT_EXP_MID]
    mov [r9 + 0x08], rax
    lea rax, [rbx + ACT_TOPK_W]
    mov [r9 + 0x10], rax
    lea rax, [rbx + ACT_EXP_D_PTRS]
    mov [r9 + 0x18], rax
    lea rax, [rbx + ACT_EXP_D_SUH]
    mov [r9 + 0x20], rax
    lea rax, [rbx + ACT_EXP_D_SVH]
    mov [r9 + 0x28], rax
    lea rax, [rbx + ACT_EXP_D_N]
    mov [r9 + 0x30], rax
    lea rax, [rbx + ACT_UNIQ_MASK]
    mov [r9 + 0x38], rax
    lea rax, [rbx + ACT_UNIQ_SLOTS]
    mov [r9 + 0x40], rax
    lea rax, [rbx + ACT_PAIR1_TABLE]
    mov [r9 + 0x48], rax
    mov dword [r9 + 0x50], Q4_N_FF_EXP
    mov dword [r9 + 0x54], Q4_N_EMBD
    mov [r9 + 0x58], r12d           ; n_tok
    mov dword [r9 + 0x5C], Q4_N_EXPERT_USED
    mov [r9 + 0x60], r14d           ; split_u
    mov eax, [g_exp_flags]
    mov [r9 + 0x64], eax
    mov [r9 + 0x68], r13d           ; num_uniq
    mov dword [r9 + 0x6C], 0
    ; grid_x = split_u * (2048 / 128) * 256 = split_u * 4096
    mov eax, r14d
    shl eax, 12
    ENQ KID_STQ_PAIR1_DN, eax, 256, 4096, 1
    ; Overlap Shared Expert SwiGLU (bar=0) directly with 64-WG moe_dn
    cmp qword [rsp + 256], 0
    je .no_ov_sw
    ALLOC_KA r9
    lea rdx, [rbx + ACT_SHEXP_MID]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_SHEXP_G]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_SHEXP_U]
    mov [r9 + 0x10], rdx
    mov eax, r12d
    shl eax, 9
    mov [r9 + 0x18], eax
    mov dword [r9 + 0x1C], 0
    mov qword [r9 + 0x20], 0
    ENQ KID_SWIGLU, eax, 256, 0, 0
.no_ov_sw:

    ; 4. Reduce split_u partials if split_u > 1
    cmp r14d, 1
    jbe .done_red
    ALLOC_KA r9
    lea rax, [rbx + ACT_MOE_OUT]
    mov [r9 + 0x00], rax
    lea rax, [rbx + ACT_SPLIT_PART]
    mov [r9 + 0x08], rax
    mov eax, r12d
    shl eax, 11                     ; total_elems = n_tok * 2048
    mov [r9 + 0x10], eax
    mov [r9 + 0x14], r14d           ; n_splits
    mov ecx, eax
    shl ecx, 2                      ; split_stride_bytes
    mov [r9 + 0x18], ecx
    mov dword [r9 + 0x1C], 0
    mov qword [r9 + 0x20], 0
    lea edx, [eax + 1023]
    shr edx, 10
    shl edx, 8
    ENQ KID_STQ_SPLIT_RED, edx, 256, 0, 1
.done_red:
    ; Overlap Shared Expert Down (16 WGs, bar=0 when split_reduce ran bar=1, else bar=1)
    cmp qword [rsp + 256], 0
    je .done_shexp
    xor r10d, r10d
    cmp r14d, 1
    ja .shd_bar_ok
    mov r10d, 1
.shd_bar_ok:
    mov eax, [r15 + Q4StqLayer.shd_n]
    lea rdi, [rbx + ACT_SHEXP_OUT]
    mov rsi, [r15 + Q4StqLayer.shd_tr]
    lea rdx, [rbx + ACT_SHEXP_MID]
    mov rcx, [r15 + Q4StqLayer.shd_suh]
    mov r8,  [r15 + Q4StqLayer.shd_svh]
    CALL_SPEC1 rdi, rsi, rdx, rcx, r8, Q4_N_EMBD, Q4_N_FF_SHEXP, 8192, r12, rax, 1, r10
.done_shexp:
    ; Streaming mode: defer unpin to next layer's router sync (0 post-MoE drains) and kick GPU
    test ebp, ebp
    jz .done
    mov esi, [rsp + 264]
    test esi, esi
    jz .done
    mov rdi, rsp
    call qwen4_stq_ws_defer_unpin
    call kfd_kick
.done:
    PROF_ACC PROF_DEC_MOE_DN, 1
    add rsp, 280
    pop r14
    pop r13
    pop r12
    pop rbp
    ret

; ============================================================================
; Internal: run_lm_head(edi = n_tok) -> writes KSLOT_HOST_ARGMAX[0..n_tok-1]
; Assumes ACT_CUR[0..n_tok-1] holds final mixed hidden state, rbx = g_state.
; ============================================================================
run_lm_head:
    push r12
    push r13
    mov r12d, edi                   ; n_tok

    cmp dword [g_use_head_screen], 0
    je .full_logits
    cmp dword [g_lm_n], 96
    jne .full_logits

    ; 1. 2-bit Lloyd-Max head screen (1940 chunks of 128 rows)
    ALLOC_KA r9
    lea rax, [rbx + ACT_HEAD_PVAL]
    mov [r9 + 0x00], rax
    lea rax, [rbx + ACT_HEAD_PIDX]
    mov [r9 + 0x08], rax
    mov rax, [g_lm_w2bit]
    mov [r9 + 0x10], rax
    lea rax, [rbx + ACT_CUR]
    mov [r9 + 0x18], rax
    mov dword [r9 + 0x20], Q4_N_VOCAB
    mov dword [r9 + 0x24], Q4_N_EMBD
    mov [r9 + 0x28], r12d
    mov dword [r9 + 0x2C], 0
    ENQ KID_STQ_HEAD_SCR, (STQ_HEAD_CHUNKS * 128), 128, 2048, 1

    ; 2. Exact global top-H chunk picker (mode=0)
    ALLOC_KA r9
    lea rax, [rbx + ACT_HEAD_CHUNKS]
    mov [r9 + 0x00], rax
    mov qword [r9 + 0x08], 0
    lea rax, [rbx + ACT_HEAD_PVAL]
    mov [r9 + 0x10], rax
    mov qword [r9 + 0x18], 0
    mov dword [r9 + 0x20], STQ_HEAD_CHUNKS
    mov dword [r9 + 0x24], STQ_HEAD_TOPH
    mov [r9 + 0x28], r12d
    mov dword [r9 + 0x2C], 0
    mov eax, r12d
    shl eax, 5
    ENQ KID_STQ_HEAD_PICK, eax, 32, 8192, 1

    ; 3. Exact SPEC1 n=96 candidate chunk verifier
    mov edi, 96
    mov esi, [g_trunk_win_mask]
    call qwen4_stq_spec1_params
    mov rdx, rax
    shr rdx, 32
    ALLOC_KA r9
    lea rcx, [rbx + ACT_HEAD_VER_VAL]
    mov [r9 + 0x00], rcx
    lea rcx, [rbx + ACT_HEAD_VER_IDX]
    mov [r9 + 0x08], rcx
    lea rcx, [rbx + ACT_HEAD_CHUNKS]
    mov [r9 + 0x10], rcx
    mov rcx, [g_lm_trellis]
    mov [r9 + 0x18], rcx
    lea rcx, [rbx + ACT_CUR]
    mov [r9 + 0x20], rcx
    mov rcx, [g_lm_suh]
    mov [r9 + 0x28], rcx
    mov rcx, [g_lm_svh]
    mov [r9 + 0x30], rcx
    mov dword [r9 + 0x38], Q4_N_VOCAB
    mov dword [r9 + 0x3C], Q4_N_EMBD
    mov dword [r9 + 0x40], STQ_HEAD_TOPH
    mov [r9 + 0x44], r12d
    mov [r9 + 0x48], eax
    mov [r9 + 0x4C], edx
    mov eax, [g_trunk_win_mask]
    mov [r9 + 0x50], eax
    mov dword [r9 + 0x54], 0
    mov qword [r9 + 0x58], 0
    imul eax, r12d, STQ_HEAD_TOPH * 256
    ENQ KID_STQ_HEAD_VFY96, eax, 256, 4096, 1

    ; 4. Final argmax reducer (mode=1) -> KSLOT_HOST_ARGMAX & KSLOT_HOST_ARGVAL
    mov rax, [g_arena]
    ALLOC_KA r9
    lea rcx, [rax + KSLOT_HOST_ARGMAX]
    mov [r9 + 0x00], rcx
    lea rcx, [rax + KSLOT_HOST_ARGVAL]
    mov [r9 + 0x08], rcx
    lea rcx, [rbx + ACT_HEAD_VER_VAL]
    mov [r9 + 0x10], rcx
    lea rcx, [rbx + ACT_HEAD_VER_IDX]
    mov [r9 + 0x18], rcx
    mov dword [r9 + 0x20], STQ_HEAD_TOPH
    mov dword [r9 + 0x24], 1
    mov [r9 + 0x28], r12d
    mov dword [r9 + 0x2C], 1
    mov eax, r12d
    shl eax, 5
    ENQ KID_STQ_HEAD_PICK, eax, 32, 8192, 1
    jmp .done

.full_logits:
    ; Exact full vocab STQ GEMV -> ACT_LOGITS -> k_argmax_s1 + k_argmax_s2 per token
    mov eax, [g_lm_n]
    lea rdi, [rbx + ACT_LOGITS]
    mov rsi, [g_lm_trellis]
    lea rdx, [rbx + ACT_CUR]
    mov rcx, [g_lm_suh]
    mov r8,  [g_lm_svh]
    CALL_SPEC1 rdi, rsi, rdx, rcx, r8, Q4_N_VOCAB, Q4_N_EMBD, (Q4_N_VOCAB * 4), r12, rax, 1, 1

    xor r13d, r13d
.am_lp:
    cmp r13d, r12d
    jae .done
    ALLOC_KA r9
    lea rax, [rbx + ACT_HEAD_PVAL]
    mov [r9 + 0x00], rax
    lea rax, [rbx + ACT_HEAD_PIDX]
    mov [r9 + 0x08], rax
    imul rax, r13, Q4_N_VOCAB * 4
    add rax, ACT_LOGITS
    add rax, rbx
    mov [r9 + 0x10], rax
    mov dword [r9 + 0x18], Q4_N_VOCAB
    ENQ KID_ARGMAX_S1, (256 * 256), 256, 2048, 1

    ALLOC_KA r9
    mov rax, [g_arena]
    lea rax, [rax + KSLOT_HOST_ARGMAX + r13 * 4]
    mov [r9 + 0x00], rax
    lea rax, [rbx + ACT_HEAD_PVAL]
    mov [r9 + 0x08], rax
    lea rax, [rbx + ACT_HEAD_PIDX]
    mov [r9 + 0x10], rax
    ENQ KID_ARGMAX_S2, 256, 256, 2048, 1

    inc r13d
    jmp .am_lp
.done:
    pop r13
    pop r12
    ret

; ============================================================================
; qwen4_stq_run_lm_head_from_hc(rdi = res_hc_va, esi = n_tok) -> eax (tok0)
; Used by prefill to run final out_hc_mixer + lm_head on the last prompt token.
; ============================================================================
qwen4_stq_run_lm_head_from_hc:
    push rbx
    push r12
    push r13
    mov rbx, [g_state]
    mov r12d, esi
    mov r13, rdi
    call qwen4_stq_reset_ka

    ; Copy res_hc_va -> ACT_RES_HC (and ACT_H_MTP for MTP step)
    ALLOC_KA r9
    lea rax, [rbx + ACT_RES_HC]
    mov [r9 + 0x00], rax
    mov [r9 + 0x08], r13
    mov dword [r9 + 0x10], Q4_HC_DIM
    ENQ KID_COPY_F32, (Q4_HC_DIM / 4), 256, 0, 2

    ALLOC_KA r9
    lea rax, [rbx + ACT_H_MTP]
    mov [r9 + 0x00], rax
    mov [r9 + 0x08], r13
    mov dword [r9 + 0x10], Q4_HC_DIM
    ENQ KID_COPY_F32, (Q4_HC_DIM / 4), 256, 0, 0

    mov rdi, [g_out_hc_norm]
    mov rsi, [g_out_hc_down]
    mov rdx, [g_out_hc_up]
    mov ecx, 256
    call run_hc_mix_b1

    mov edi, 1
    call run_lm_head

    call kfd_sync
    test eax, eax
    js kfd_batch_abort

    mov rax, [g_arena]
    mov eax, [rax + KSLOT_HOST_ARGMAX]
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; qwen4_stq_forward_b1(edi = tok_id, esi = pos, edx = do_lm_head) -> eax (next_tok)
; ============================================================================
qwen4_stq_forward_b1:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 8
    push rdx                        ; [rsp] = do_lm_head

    mov r12d, edi                   ; tok_id
    mov r13d, esi                   ; pos
    mov rbx, [g_state]
    call qwen4_stq_reset_ka

    ; 1. Host embed -> launch INIT_HC + Layer 0 immediately so io_uring PLE overlaps Layer 0
    mov edi, r12d
    mov rsi, [g_arena]
    add rsi, KSLOT_HOST_EMB
    call qwen4_stq_embed_token

    ; 2. Broadcast emb -> ACT_RES_HC[0..3, 0..2047]
    mov rax, [g_arena]
    ALLOC_KA r9
    lea rdx, [rbx + ACT_RES_HC]
    mov [r9 + 0x00], rdx
    lea rdx, [rax + KSLOT_HOST_EMB]
    mov [r9 + 0x08], rdx
    ENQ KID_INIT_HC, Q4_N_EMBD, 256, 0, 2

    ; 3. 40 transformer layers (at Layer 1 entry, overlap PLE io_uring while Layer 0 runs on GPU)
    xor r14d, r14d
    lea r15, [g_layers]
.lyr_lp:
    cmp r14d, 1
    jne .skip_ple
    cmp dword [g_has_ple], 0
    je .skip_ple

    call kfd_kick
    mov rdi, [g_tok_hist_ptr]
    mov esi, r13d
    mov rdx, [g_arena]
    add rdx, KSLOT_HOST_PLE
    call qwen4_stq_ple_lookup

    mov rax, [g_arena]
    ALLOC_KA r9
    lea rdx, [rbx + ACT_PLE_EMB]
    mov [r9 + 0x00], rdx
    lea rdx, [rax + KSLOT_HOST_PLE]
    mov [r9 + 0x08], rdx
    mov dword [r9 + 0x10], Q4_N_EMBD
    ENQ KID_COPY_F32, (Q4_N_EMBD / 4), 256, 0, 2

    ; Layer 1 PLE (BF16 key/val reading cached VRAM ACT_PLE_EMB)
    lea rdi, [rbx + ACT_PLE_KEY]
    mov rsi, [g_ple_key]
    lea rdx, [rbx + ACT_PLE_EMB]
    mov ecx, Q4_HC_DIM
    mov r8d, Q4_N_EMBD
    mov r9d, 1
    call run_gemv_bf16_b1

    lea rdi, [rbx + ACT_PLE_VAL]
    mov rsi, [g_ple_val]
    lea rdx, [rbx + ACT_PLE_EMB]
    mov ecx, Q4_N_EMBD
    mov r8d, Q4_N_EMBD
    xor r9d, r9d
    call run_gemv_bf16_b1

    ALLOC_KA r9
    lea rdx, [rbx + ACT_XN]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_PLE_KEY]
    mov [r9 + 0x08], rdx
    mov rdx, [g_ple_nk]
    mov [r9 + 0x10], rdx
    mov dword [r9 + 0x18], Q4_N_EMBD
    mov dword [r9 + 0x1C], Q4_RMS_EPS_F32
    mov qword [r9 + 0x20], 0
    ENQ KID_HC_NORM, (4 * 256), 256, 1024, 1

    ALLOC_KA r9
    lea rdx, [rbx + ACT_HC_GATE]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_RES_HC]
    mov [r9 + 0x08], rdx
    mov rdx, [g_ple_nq]
    mov [r9 + 0x10], rdx
    mov dword [r9 + 0x18], Q4_N_EMBD
    mov dword [r9 + 0x1C], Q4_RMS_EPS_F32
    mov qword [r9 + 0x20], 0
    ENQ KID_HC_NORM, (4 * 256), 256, 1024, 0

    ALLOC_KA r9
    lea rdx, [rbx + ACT_PLE_GATED]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_XN]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_HC_GATE]
    mov [r9 + 0x10], rdx
    lea rdx, [rbx + ACT_PLE_VAL]
    mov [r9 + 0x18], rdx
    ENQ KID_PF_PLE_GATE, (4 * 256), 256, 32, 1

    ALLOC_KA r9
    lea rdx, [rbx + ACT_PLE_NORMED]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_PLE_GATED]
    mov [r9 + 0x08], rdx
    mov rdx, [g_ple_nc]
    mov [r9 + 0x10], rdx
    mov dword [r9 + 0x18], Q4_N_EMBD
    mov dword [r9 + 0x1C], Q4_RMS_EPS_F32
    mov qword [r9 + 0x20], 0
    ENQ KID_HC_NORM, (4 * 256), 256, 1024, 1

    ALLOC_KA r9
    lea rdx, [rbx + ACT_RES_HC]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_PLE_GATED]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_PLE_NORMED]
    mov [r9 + 0x10], rdx
    mov rdx, [g_ple_cur]
    mov [r9 + 0x18], rdx
    mov rdx, [g_ple_conv]
    mov [r9 + 0x20], rdx
    ENQ KID_PLE_CONV_ADD, Q4_HC_DIM, 256, 0, 1

.skip_ple:
    ; Pre-Attention HC Mix
    mov rdi, [r15 + Q4StqLayer.hc_attn_norm]
    mov rsi, [r15 + Q4StqLayer.hc_attn_down_inject]
    mov rdx, [r15 + Q4StqLayer.hc_attn_up]
    mov ecx, 260
    call run_hc_mix_b1

    cmp dword [r15 + Q4StqLayer.is_full_attn], 0
    jne .do_qsa

    ; === Gated DeltaNet (STQ in_proj_qkv + in_proj_z + out_proj, Q8_0 ssm_ba) ===
    mov eax, [r15 + Q4StqLayer.mq_n]
    lea rdi, [rbx + ACT_QKVZ]
    mov rsi, [r15 + Q4StqLayer.mq_tr]
    lea rdx, [rbx + ACT_CUR]
    mov rcx, [r15 + Q4StqLayer.mq_suh]
    mov r8,  [r15 + Q4StqLayer.mq_svh]
    CALL_SPEC1 rdi, rsi, rdx, rcx, r8, 8192, Q4_N_EMBD, 49152, 1, rax, 1, 1

    mov eax, [r15 + Q4StqLayer.mk_n]
    lea rdi, [rbx + ACT_QKVZ + 32768]
    mov rsi, [r15 + Q4StqLayer.mk_tr]
    lea rdx, [rbx + ACT_CUR]
    mov rcx, [r15 + Q4StqLayer.mk_suh]
    mov r8,  [r15 + Q4StqLayer.mk_svh]
    CALL_SPEC1 rdi, rsi, rdx, rcx, r8, 4096, Q4_N_EMBD, 49152, 1, rax, 1, 0

    lea rdi, [rbx + ACT_BA]
    mov rsi, [r15 + Q4StqLayer.aux0]
    lea rdx, [rbx + ACT_CUR_Q8]
    mov ecx, 64
    mov r8d, Q4_N_EMBD
    xor r9d, r9d
    call run_gemv_q8_b1

    ; Conv4 + SiLU
    mov eax, [r15 + Q4StqLayer.state_idx]
    imul rax, rax, 0x18000
    add rax, [g_conv_cur]
    ALLOC_KA r9
    lea rdx, [rbx + ACT_QKV_CONV]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_QKVZ]
    mov [r9 + 0x08], rdx
    mov [r9 + 0x10], rax
    mov rdx, [r15 + Q4StqLayer.aux1]
    mov [r9 + 0x18], rdx
    ENQ KID_CONV4_SILU, Q4_SSM_CONV_DIM, 256, 0, 1

    ; DeltaNet 128x128 -> F32 ACT_GDN_OUT
    mov eax, [r15 + Q4StqLayer.state_idx]
    shl rax, 21
    add rax, [g_gdn_cur]
    ALLOC_KA r9
    lea rdx, [rbx + ACT_GDN_OUT]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_QKV_CONV]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_QKVZ + 32768]
    mov [r9 + 0x10], rdx
    lea rdx, [rbx + ACT_BA]
    mov [r9 + 0x18], rdx
    mov [r9 + 0x20], rax
    mov rdx, [r15 + Q4StqLayer.aux2]
    mov [r9 + 0x28], rdx
    mov rdx, [r15 + Q4StqLayer.aux3]
    mov [r9 + 0x30], rdx
    mov rdx, [r15 + Q4StqLayer.aux4]
    mov [r9 + 0x38], rdx
    ENQ KID_DELTA128_F32, (32 * 128), 128, 2048, 1

    ; STQ out_proj (4096 -> 2048) -> ACT_BLOCK_OUT
    mov eax, [r15 + Q4StqLayer.mo_n]
    lea rdi, [rbx + ACT_BLOCK_OUT]
    mov rsi, [r15 + Q4StqLayer.mo_tr]
    lea rdx, [rbx + ACT_GDN_OUT]
    mov rcx, [r15 + Q4StqLayer.mo_suh]
    mov r8,  [r15 + Q4StqLayer.mo_svh]
    CALL_SPEC1 rdi, rsi, rdx, rcx, r8, Q4_N_EMBD, Q4_SSM_VAL_DIM, 8192, 1, rax, 2, 1
    jmp .after_mixer

.do_qsa:
    ; === QSA Full Attention (STQ q/k/v/idx/o) ===
    mov eax, [r15 + Q4StqLayer.mq_n]
    lea rdi, [rbx + ACT_ATTN_QFULL]
    mov rsi, [r15 + Q4StqLayer.mq_tr]
    lea rdx, [rbx + ACT_CUR]
    mov rcx, [r15 + Q4StqLayer.mq_suh]
    mov r8,  [r15 + Q4StqLayer.mq_svh]
    CALL_SPEC1 rdi, rsi, rdx, rcx, r8, 8192, Q4_N_EMBD, 32768, 1, rax, 1, 1

    mov eax, [r15 + Q4StqLayer.mk_n]
    lea rdi, [rbx + ACT_ATTN_K]
    mov rsi, [r15 + Q4StqLayer.mk_tr]
    lea rdx, [rbx + ACT_CUR]
    mov rcx, [r15 + Q4StqLayer.mk_suh]
    mov r8,  [r15 + Q4StqLayer.mk_svh]
    CALL_SPEC1 rdi, rsi, rdx, rcx, r8, 512, Q4_N_EMBD, 2048, 1, rax, 1, 0

    mov eax, [r15 + Q4StqLayer.mv_n]
    lea rdi, [rbx + ACT_ATTN_V]
    mov rsi, [r15 + Q4StqLayer.mv_tr]
    lea rdx, [rbx + ACT_CUR]
    mov rcx, [r15 + Q4StqLayer.mv_suh]
    mov r8,  [r15 + Q4StqLayer.mv_svh]
    CALL_SPEC1 rdi, rsi, rdx, rcx, r8, 512, Q4_N_EMBD, 2048, 1, rax, 1, 0

    mov edi, r13d
    mov esi, 1
    call qwen4_stq_qsa_layer

    mov eax, [r15 + Q4StqLayer.mo_n]
    lea rdi, [rbx + ACT_BLOCK_OUT]
    mov rsi, [r15 + Q4StqLayer.mo_tr]
    lea rdx, [rbx + ACT_ATTN_OUT]
    mov rcx, [r15 + Q4StqLayer.mo_suh]
    mov r8,  [r15 + Q4StqLayer.mo_svh]
    CALL_SPEC1 rdi, rsi, rdx, rcx, r8, Q4_N_EMBD, 4096, 8192, 1, rax, 2, 1

.after_mixer:
    ; Post-Attention HC Combine
    ALLOC_KA r9
    lea rdx, [rbx + ACT_RES_HC]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_BLOCK_OUT]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_HC_LO_INJ + 1024]
    mov [r9 + 0x10], rdx
    mov qword [r9 + 0x18], 0
    mov qword [r9 + 0x20], 0
    ENQ KID_HC_COMBINE, Q4_HC_DIM, 256, 0, 1

    ; Pre-FFN HC Mix
    mov rdi, [r15 + Q4StqLayer.hc_ffn_norm]
    mov rsi, [r15 + Q4StqLayer.hc_ffn_down_inject]
    mov rdx, [r15 + Q4StqLayer.hc_ffn_up]
    mov ecx, 260
    call run_hc_mix_b1

    ; Router (BF16) + Shared Gate Inp (F32) -> dedup -> MoE with Shared Expert interleaved
    lea rdi, [rbx + ACT_ROUTER_LOGITS]
    mov rsi, [r15 + Q4StqLayer.router_bf16]
    lea rdx, [rbx + ACT_CUR]
    mov ecx, Q4_N_EXPERT
    mov r8d, Q4_N_EMBD
    mov r9d, 1
    call run_gemv_bf16_b1

    lea rdi, [rbx + ACT_SHEXP_GATE]
    mov rsi, [r15 + Q4StqLayer.shexp_gate_f32]
    lea rdx, [rbx + ACT_CUR]
    mov ecx, 1
    mov r8d, Q4_N_EMBD
    xor r9d, r9d
    call run_gemv_f32_b1

    ALLOC_KA r9
    lea rdx, [rbx + ACT_TOPK_IDS]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_TOPK_W]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_ROUTER_LOGITS]
    mov [r9 + 0x10], rdx
    ENQ KID_MOE_ROUTER, 256, 256, 3072, 1

    ALLOC_KA r9
    lea rdx, [rbx + ACT_TOPK_IDS]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_UNIQ_IDS]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_UNIQ_MASK]
    mov [r9 + 0x10], rdx
    lea rdx, [rbx + ACT_UNIQ_SLOTS]
    mov [r9 + 0x18], rdx
    ENQ KID_MOE_DEDUP_B1, 32, 32, 0, 1

    ; Routed experts (STQ PAIR1) with Shared Expert (shg/shu/swiglu/shd) interleaved
    mov edi, 1                      ; n_tok = 1
    mov esi, 8                      ; max_u = 8
    mov edx, 4                      ; split_u = 4
    mov ecx, 1
    call run_moe_pair1

    ; Post-FFN HC Combine + Shared Expert Add
    ALLOC_KA r9
    lea rdx, [rbx + ACT_RES_HC]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_MOE_OUT]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_HC_LO_INJ + 1024]
    mov [r9 + 0x10], rdx
    lea rdx, [rbx + ACT_SHEXP_OUT]
    mov [r9 + 0x18], rdx
    lea rdx, [rbx + ACT_SHEXP_GATE]
    mov [r9 + 0x20], rdx
    ENQ KID_HC_COMBINE, Q4_HC_DIM, 256, 0, 1

    add r15, Q4StqLayer_size
    inc r14d
    cmp r14d, Q4_N_LAYER
    jb .lyr_lp

    ; 4. Save post-L39 ACT_RES_HC -> ACT_H_MTP
    ALLOC_KA r9
    lea rdx, [rbx + ACT_H_MTP]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_RES_HC]
    mov [r9 + 0x08], rdx
    mov dword [r9 + 0x10], Q4_HC_DIM
    ENQ KID_COPY_F32, (Q4_HC_DIM / 4), 256, 0, 1

    ; 5. Optional final HC mixer + LM head
    cmp qword [rsp], 0
    je .sync_only

    mov rdi, [g_out_hc_norm]
    mov rsi, [g_out_hc_down]
    mov rdx, [g_out_hc_up]
    mov ecx, 256
    call run_hc_mix_b1

    mov edi, 1
    call run_lm_head

.sync_only:
    call kfd_sync
    test eax, eax
    js kfd_batch_abort
    cmp dword [g_ws_active], 0
    je .b1_ws_done
    call qwen4_stq_ws_unpin_pending
.b1_ws_done:

    xor eax, eax
    cmp qword [rsp], 0
    je .ret
    mov rax, [g_arena]
    mov eax, [rax + KSLOT_HOST_ARGMAX]
.ret:
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; qwen4_stq_mtp_step(edi = tok_id, esi = mtp_pos, rdx = h_in_va, ecx = do_lm_head) -> eax
; Runs MTP layer 40 (Q8_0 dense + BF16 indexer + STQ PAIR1 n=48 routed experts).
; Updates ACT_H_MTP with post-L40 hidden state.
; ============================================================================
qwen4_stq_mtp_step:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 8
    push rcx                        ; [rsp] = do_lm_head

    mov r12d, edi
    mov r13d, esi
    mov r14, rdx
    mov rbx, [g_state]
    ; If a prior do_lm_head=0 MTP catchup is in-flight, pipeline directly without resetting kernargs
    cmp dword [g_mtp_inflight], 0
    jne .mtp_keep_ka
    call qwen4_stq_reset_ka
.mtp_keep_ka:

    ; 1. Host embed token -> slot 1 (KSLOT_HOST_EMB+8192) for async catchup, slot 0 for normal step
    mov edi, r12d
    mov rsi, [g_arena]
    add rsi, KSLOT_HOST_EMB
    cmp qword [rsp], 0
    jne .mtp_emb_s0
    add rsi, 8192
.mtp_emb_s0:
    mov r15, rsi                    ; save host emb VA (callee-saved, free before L40)
    call qwen4_stq_embed_token
    mov rdx, r15                    ; rdx = host emb VA (slot 0 or slot 1)

    ; 2. RMSNorm emb (1 group -> ACT_MTP_E_Q8) & h_in (4 groups -> ACT_MTP_H_Q8)
    ALLOC_KA r9
    lea rax, [rbx + ACT_CUR]
    mov [r9 + 0x00], rax
    mov [r9 + 0x08], rdx
    mov rdx, [g_mtp_enorm]
    mov [r9 + 0x10], rdx
    mov dword [r9 + 0x18], Q4_N_EMBD
    mov dword [r9 + 0x1C], Q4_RMS_EPS_F32
    lea rdx, [rbx + ACT_MTP_E_Q8]
    mov [r9 + 0x20], rdx
    ENQ KID_HC_NORM, 256, 256, 1024, 2

    ALLOC_KA r9
    lea rdx, [rbx + ACT_XN]
    mov [r9 + 0x00], rdx
    mov [r9 + 0x08], r14
    mov rdx, [g_mtp_hnorm]
    mov [r9 + 0x10], rdx
    mov dword [r9 + 0x18], Q4_N_EMBD
    mov dword [r9 + 0x1C], Q4_RMS_EPS_F32
    lea rdx, [rbx + ACT_MTP_H_Q8]
    mov [r9 + 0x20], rdx
    ENQ KID_HC_NORM, (4 * 256), 256, 1024, 0

    ; 3. Pack [e_q8, h_q8[c]] -> ACT_MTP_EH_Q8[0..3]
    ALLOC_KA r9
    lea rdx, [rbx + ACT_MTP_EH_Q8]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_MTP_E_Q8]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_MTP_H_Q8]
    mov [r9 + 0x10], rdx
    ENQ KID_MTP_PACK_EH, 768, 256, 0, 1

    ; 4. eh_proj (Q8_0: 2048 x 4096) for all 4 streams -> ACT_RES_HC
    ALLOC_KA r9
    lea rdx, [rbx + ACT_RES_HC]
    mov [r9 + 0x00], rdx
    mov rdx, [g_mtp_eh_proj]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_MTP_EH_Q8]
    mov [r9 + 0x10], rdx
    mov dword [r9 + 0x18], Q4_N_EMBD
    mov dword [r9 + 0x1C], 4096
    mov dword [r9 + 0x20], 8192
    mov dword [r9 + 0x24], 5120
    ENQ KID_GEMV_Q8_B4_FAST, (Q4_N_EMBD * 64), 64, 32, 1

    ; 5. MTP Layer 40 (QSA Full Attention, state_idx=10)
    lea r15, [g_layers + 40 * Q4StqLayer_size]

    mov rdi, [r15 + Q4StqLayer.hc_attn_norm]
    mov rsi, [r15 + Q4StqLayer.hc_attn_down_inject]
    mov rdx, [r15 + Q4StqLayer.hc_attn_up]
    mov ecx, 260
    call run_hc_mix_b1

    ; When do_lm_head == 0 (KV catchup only), skip q_proj, attention, o_proj, and entire FFN
    cmp qword [rsp], 0
    je .mtp_kv_only

    lea rdi, [rbx + ACT_ATTN_QFULL]
    mov rsi, [r15 + Q4StqLayer.mq_tr]
    lea rdx, [rbx + ACT_CUR_Q8]
    mov ecx, 8192
    mov r8d, Q4_N_EMBD
    mov r9d, 1
    call run_gemv_q8_b1

    lea rdi, [rbx + ACT_ATTN_K]
    mov rsi, [r15 + Q4StqLayer.mk_tr]
    lea rdx, [rbx + ACT_CUR_Q8]
    mov ecx, 512
    mov r8d, Q4_N_EMBD
    xor r9d, r9d
    call run_gemv_q8_b1

    lea rdi, [rbx + ACT_ATTN_V]
    mov rsi, [r15 + Q4StqLayer.mv_tr]
    lea rdx, [rbx + ACT_CUR_Q8]
    mov ecx, 512
    mov r8d, Q4_N_EMBD
    xor r9d, r9d
    call run_gemv_q8_b1

    mov edi, r13d
    mov esi, 1
    call qwen4_stq_qsa_layer
    jmp .mtp_after_qsa

.mtp_kv_only:
    ; Populate blk.40 K/V + IK/IP caches at mtp_pos only (skips Q/attn/O/FFN work)
    lea rdi, [rbx + ACT_ATTN_K]
    mov rsi, [r15 + Q4StqLayer.mk_tr]
    lea rdx, [rbx + ACT_CUR_Q8]
    mov ecx, 512
    mov r8d, Q4_N_EMBD
    mov r9d, 1
    call run_gemv_q8_b1

    lea rdi, [rbx + ACT_ATTN_V]
    mov rsi, [r15 + Q4StqLayer.mv_tr]
    lea rdx, [rbx + ACT_CUR_Q8]
    mov ecx, 512
    mov r8d, Q4_N_EMBD
    xor r9d, r9d
    call run_gemv_q8_b1

    lea rdi, [rbx + ACT_QSA_IQK]
    mov rsi, [r15 + Q4StqLayer.idx_tr]
    lea rdx, [rbx + ACT_CUR]
    mov ecx, QSA_IDX_ROWS
    mov r8d, Q4_N_EMBD
    xor r9d, r9d
    call run_gemv_bf16_b1

    ; Compute blk.40 ctx_layer_base -> r14
    mov eax, [r15 + Q4StqLayer.state_idx]
    imul rax, [g_ctx_layer_stride]
    add rax, [g_ctx]
    mov r14, rax

    ; k_qsa_qk_rope (stores K_CACHE & V_CACHE at mtp_pos)
    ALLOC_KA r9
    lea rax, [rbx + ACT_ATTN_Q]
    mov [r9 + KA_QR_Q_OUT], rax
    lea rax, [rbx + ACT_ATTN_GATE]
    mov [r9 + KA_QR_GATE_OUT], rax
    lea rax, [rbx + ACT_ATTN_QFULL]
    mov [r9 + KA_QR_QFULL], rax
    lea rax, [rbx + ACT_ATTN_K]
    mov [r9 + KA_QR_K_IN], rax
    lea rax, [rbx + ACT_ATTN_V]
    mov [r9 + KA_QR_V_IN], rax
    mov [r9 + KA_QR_K_CACHE], r14
    mov rax, r14
    add rax, [g_ctx_v_off]
    mov [r9 + KA_QR_V_CACHE], rax
    mov rax, [r15 + Q4StqLayer.aux0]
    mov [r9 + KA_QR_Q_NORM], rax
    mov rax, [r15 + Q4StqLayer.aux1]
    mov [r9 + KA_QR_K_NORM], rax
    mov [r9 + KA_QR_POS0], r13d
    mov dword [r9 + KA_QR_NROWS], 1
    ENQ KID_QSA_QK_ROPE, (18 * 32), 32, 0, 1

    ; k_qsa_iprep (stores IK & pooled IP at mtp_pos)
    ALLOC_KA r9
    lea rax, [rbx + ACT_QSA_IQK]
    mov [r9 + KA_IP_IQK], rax
    lea rax, [rbx + ACT_QSA_IQ]
    mov [r9 + KA_IP_IQ_OUT], rax
    mov rax, r14
    add rax, [g_ctx_ik_off]
    mov [r9 + KA_IP_IK], rax
    mov rax, r14
    add rax, [g_ctx_ip_off]
    mov [r9 + KA_IP_IP], rax
    mov rax, [r15 + Q4StqLayer.aux2]
    mov [r9 + KA_IP_Q_NORM], rax
    mov rax, [r15 + Q4StqLayer.aux3]
    mov [r9 + KA_IP_K_NORM], rax
    mov [r9 + KA_IP_POS0], r13d
    mov dword [r9 + KA_IP_NROWS], 1
    ENQ KID_QSA_IPREP, 256, 256, 4096, 0
    jmp .mtp_kick_async

.mtp_after_qsa:

    lea rdi, [rbx + ACT_MIX_Q8]
    lea rsi, [rbx + ACT_ATTN_OUT]
    mov edx, 4096
    mov ecx, 1
    call run_quant_q8_1

    lea rdi, [rbx + ACT_BLOCK_OUT]
    mov rsi, [r15 + Q4StqLayer.mo_tr]
    lea rdx, [rbx + ACT_MIX_Q8]
    mov ecx, Q4_N_EMBD
    mov r8d, 4096
    mov r9d, 1
    call run_gemv_q8_b1

    ; Post-Attention HC Combine
    ALLOC_KA r9
    lea rdx, [rbx + ACT_RES_HC]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_BLOCK_OUT]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_HC_LO_INJ + 1024]
    mov [r9 + 0x10], rdx
    mov qword [r9 + 0x18], 0
    mov qword [r9 + 0x20], 0
    ENQ KID_HC_COMBINE, Q4_HC_DIM, 256, 0, 1

    ; Pre-FFN HC Mix
    mov rdi, [r15 + Q4StqLayer.hc_ffn_norm]
    mov rsi, [r15 + Q4StqLayer.hc_ffn_down_inject]
    mov rdx, [r15 + Q4StqLayer.hc_ffn_up]
    mov ecx, 260
    call run_hc_mix_b1

    ; Router (BF16) + Shared Expert Gate/Up (Q8_0) + Shared Gate Inp (F32)
    lea rdi, [rbx + ACT_ROUTER_LOGITS]
    mov rsi, [r15 + Q4StqLayer.router_bf16]
    lea rdx, [rbx + ACT_CUR]
    mov ecx, Q4_N_EXPERT
    mov r8d, Q4_N_EMBD
    mov r9d, 1
    call run_gemv_bf16_b1

    lea rdi, [rbx + ACT_SHEXP_GATE]
    mov rsi, [r15 + Q4StqLayer.shexp_gate_f32]
    lea rdx, [rbx + ACT_CUR]
    mov ecx, 1
    mov r8d, Q4_N_EMBD
    xor r9d, r9d
    call run_gemv_f32_b1

    lea rdi, [rbx + ACT_SHEXP_G]
    mov rsi, [r15 + Q4StqLayer.shg_tr]
    lea rdx, [rbx + ACT_CUR_Q8]
    mov ecx, Q4_N_FF_SHEXP
    mov r8d, Q4_N_EMBD
    xor r9d, r9d
    call run_gemv_q8_b1

    lea rdi, [rbx + ACT_SHEXP_U]
    mov rsi, [r15 + Q4StqLayer.shu_tr]
    lea rdx, [rbx + ACT_CUR_Q8]
    mov ecx, Q4_N_FF_SHEXP
    mov r8d, Q4_N_EMBD
    xor r9d, r9d
    call run_gemv_q8_b1

    ; Router top-8 + SwiGLU (Q8_1 output for Q8_0 shexp_dn) + Dedup
    ALLOC_KA r9
    lea rdx, [rbx + ACT_TOPK_IDS]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_TOPK_W]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_ROUTER_LOGITS]
    mov [r9 + 0x10], rdx
    ENQ KID_MOE_ROUTER, 256, 256, 3072, 1

    ALLOC_KA r9
    lea rdx, [rbx + ACT_SHEXP_MID]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_SHEXP_G]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_SHEXP_U]
    mov [r9 + 0x10], rdx
    mov dword [r9 + 0x18], Q4_N_FF_SHEXP
    mov dword [r9 + 0x1C], 0
    lea rdx, [rbx + ACT_SHEXP_G_Q8]
    mov [r9 + 0x20], rdx            ; Q8_1 output
    ENQ KID_SWIGLU, Q4_N_FF_SHEXP, 256, 0, 0

    ALLOC_KA r9
    lea rdx, [rbx + ACT_TOPK_IDS]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_UNIQ_IDS]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_UNIQ_MASK]
    mov [r9 + 0x10], rdx
    lea rdx, [rbx + ACT_UNIQ_SLOTS]
    mov [r9 + 0x18], rdx
    ENQ KID_MOE_DEDUP_B1, 32, 32, 0, 1

    ; Shared expert down (Q8_0)
    lea rdi, [rbx + ACT_SHEXP_OUT]
    mov rsi, [r15 + Q4StqLayer.shd_tr]
    lea rdx, [rbx + ACT_SHEXP_G_Q8]
    mov ecx, Q4_N_EMBD
    mov r8d, Q4_N_FF_SHEXP
    xor r9d, r9d
    call run_gemv_q8_b1

    ; MTP routed experts (STQ PAIR1 n=48)
    mov edi, 1
    mov esi, 8
    mov edx, 4
    xor ecx, ecx
    call run_moe_pair1

    ; Post-FFN HC Combine + Shared Expert Add
    ALLOC_KA r9
    lea rdx, [rbx + ACT_RES_HC]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_MOE_OUT]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_HC_LO_INJ + 1024]
    mov [r9 + 0x10], rdx
    lea rdx, [rbx + ACT_SHEXP_OUT]
    mov [r9 + 0x18], rdx
    lea rdx, [rbx + ACT_SHEXP_GATE]
    mov [r9 + 0x20], rdx
    ENQ KID_HC_COMBINE, Q4_HC_DIM, 256, 0, 1

    ; Save post-L40 ACT_RES_HC -> ACT_H_MTP for chaining
    ALLOC_KA r9
    lea rdx, [rbx + ACT_H_MTP]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_RES_HC]
    mov [r9 + 0x08], rdx
    mov dword [r9 + 0x10], Q4_HC_DIM
    ENQ KID_COPY_F32, (Q4_HC_DIM / 4), 256, 0, 1

    cmp qword [rsp], 0
    je .mtp_kick_async

    ; MTP final HC mixer + LM head
    mov rdi, [g_mtp_hc_norm]
    mov rsi, [g_mtp_hc_down]
    mov rdx, [g_mtp_hc_up]
    mov ecx, 256
    call run_hc_mix_b1

    mov edi, 1
    call run_lm_head

    call kfd_sync
    test eax, eax
    js kfd_batch_abort
    mov dword [g_mtp_inflight], 0

    mov rax, [g_arena]
    mov eax, [rax + KSLOT_HOST_ARGMAX]
    jmp .mtp_ret

.mtp_kick_async:
    ; Catchup KV populate needs no CPU readback: kick GPU and let next Draft 1 pipeline directly
    cmp dword [g_profile], 0
    jne .mtp_sync_prof
    call kfd_kick
    mov dword [g_mtp_inflight], 1
    xor eax, eax
    jmp .mtp_ret
.mtp_sync_prof:
    call qwen4_stq_sync_checked
    mov dword [g_mtp_inflight], 0
    xor eax, eax
.mtp_ret:
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; qwen4_stq_verify_b4(rdi = tok_ids[4], esi = pos0, edx = n_tok (2..4), rcx = out_preds[4])
; Runs batched verify over n_tok tokens (2..4) with O(1) checkpointing into
; 4 free ring slots (vfy_slots[0..3]). Call qwen4_stq_commit_slot(accept_k) after.
; ============================================================================
qwen4_stq_verify_b4:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 40
    ; [rsp+0]=tok_ids, [rsp+8]=out_preds, [rsp+16]=n_tok (2..4), [rsp+24]=pos0

    mov [rsp + 0], rdi
    mov [rsp + 8], rcx
    mov [rsp + 16], edx
    mov [rsp + 24], esi
    mov rbx, [g_state]
    call qwen4_stq_reset_ka

    ; Pick 4 checkpoint slots != g_cur_slot from 0..4
    mov eax, [g_cur_slot]
    xor ecx, ecx
    xor r8d, r8d
.pick_sl:
    cmp ecx, 5
    jae .pick_done
    cmp ecx, eax
    je .pick_nx
    mov [vfy_slots + r8 * 4], ecx
    inc r8d
    cmp r8d, 4
    je .pick_done
.pick_nx:
    inc ecx
    jmp .pick_sl
.pick_done:

    ; 1. Host embed (4 slots) -> launch INIT_HC + Layer 0 immediately so io_uring PLE overlaps Layer 0
    PROF_MARK
    xor r12d, r12d
.emb_lp:
    cmp r12d, 4
    jae .emb_done
    mov rdi, [rsp + 0]
    mov eax, r12d
    cmp eax, [rsp + 16]
    jb .tok_ok
    xor eax, eax
.tok_ok:
    mov edi, [rdi + rax * 4]
    mov rsi, [g_arena]
    add rsi, KSLOT_HOST_EMB
    mov rdx, r12
    shl rdx, 13                     ; t * 8192
    add rsi, rdx
    call qwen4_stq_embed_token
    inc r12d
    jmp .emb_lp
.emb_done:
    PROF_ACC PROF_DEC_EMBED, 0

    ; 2. Broadcast 4 embeddings -> ACT_RES_HC[0..3]
    mov rax, [g_arena]
    ALLOC_KA r9
    lea rdx, [rbx + ACT_RES_HC]
    mov [r9 + 0x00], rdx
    lea rdx, [rax + KSLOT_HOST_EMB]
    mov [r9 + 0x08], rdx
    ENQ KID_INIT_HC, (4 * Q4_N_EMBD), 256, 0, 2

    ; 3. 40 transformer layers (at Layer 1 entry, overlap PLE io_uring while Layer 0 runs on GPU)
    xor r14d, r14d
    lea r15, [g_layers]
.lyr_lp:
    cmp r14d, 1
    jne .skip_ple
    cmp dword [g_has_ple], 0
    je .skip_ple

    ; Kick Layer 0 to GPU, run batched io_uring PLE on CPU while Layer 0 executes, then stage GTT->VRAM
    call kfd_kick
    PROF_MARK
    mov rdi, [g_tok_hist_ptr]
    mov esi, [rsp + 24]             ; pos0
    mov edx, [rsp + 16]             ; n_tok (2..4)
    mov rcx, [g_arena]
    add rcx, KSLOT_HOST_PLE
    mov r8d, 8192
    call qwen4_stq_ple_lookup_batch
    mov r12d, [rsp + 16]
.ple_pad_lp:
    cmp r12d, 4
    jae .ple_pad_done
    mov rsi, [g_arena]
    add rsi, KSLOT_HOST_PLE
    mov rdx, r12
    shl rdx, 13
    lea rdi, [rsi + rdx]
    mov ecx, 1024
    rep movsq
    inc r12d
    jmp .ple_pad_lp
.ple_pad_done:
    PROF_ACC PROF_DEC_PLE_IO, 0

    ; Stage KSLOT_HOST_PLE -> VRAM ACT_PLE_EMB with bar=2 (syncs Layer 0 + invalidates L2 for fresh GTT)
    mov rax, [g_arena]
    ALLOC_KA r9
    lea rdx, [rbx + ACT_PLE_EMB]
    mov [r9 + 0x00], rdx
    lea rdx, [rax + KSLOT_HOST_PLE]
    mov [r9 + 0x08], rdx
    mov dword [r9 + 0x10], (4 * Q4_N_EMBD)
    ENQ KID_COPY_F32, (4 * Q4_N_EMBD / 4), 256, 0, 2

    ; Layer 1 PLE (B=4, reading cached VRAM ACT_PLE_EMB)
    push qword 1                    ; bar
    push qword 8192                 ; x_stride
    lea rdi, [rbx + ACT_PLE_KEY]
    mov rsi, [g_ple_key]
    lea rdx, [rbx + ACT_PLE_EMB]
    mov ecx, Q4_HC_DIM
    mov r8d, Q4_N_EMBD
    mov r9d, 32768                  ; y_stride
    call run_gemv_bf16_b4
    add rsp, 16

    push qword 0
    push qword 8192
    lea rdi, [rbx + ACT_PLE_VAL]
    mov rsi, [g_ple_val]
    lea rdx, [rbx + ACT_PLE_EMB]
    mov ecx, Q4_N_EMBD
    mov r8d, Q4_N_EMBD
    mov r9d, 8192
    call run_gemv_bf16_b4
    add rsp, 16

    ALLOC_KA r9
    lea rdx, [rbx + ACT_XN]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_PLE_KEY]
    mov [r9 + 0x08], rdx
    mov rdx, [g_ple_nk]
    mov [r9 + 0x10], rdx
    mov dword [r9 + 0x18], Q4_N_EMBD
    mov dword [r9 + 0x1C], Q4_RMS_EPS_F32
    mov qword [r9 + 0x20], 0
    ENQ KID_HC_NORM, (16 * 256), 256, 1024, 1

    ALLOC_KA r9
    lea rdx, [rbx + ACT_HC_GATE]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_RES_HC]
    mov [r9 + 0x08], rdx
    mov rdx, [g_ple_nq]
    mov [r9 + 0x10], rdx
    mov dword [r9 + 0x18], Q4_N_EMBD
    mov dword [r9 + 0x1C], Q4_RMS_EPS_F32
    mov qword [r9 + 0x20], 0
    ENQ KID_HC_NORM, (16 * 256), 256, 1024, 0

    ALLOC_KA r9
    lea rdx, [rbx + ACT_PLE_GATED]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_XN]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_HC_GATE]
    mov [r9 + 0x10], rdx
    lea rdx, [rbx + ACT_PLE_VAL]
    mov [r9 + 0x18], rdx
    ENQ KID_PF_PLE_GATE, (16 * 256), 256, 32, 1

    ALLOC_KA r9
    lea rdx, [rbx + ACT_PLE_NORMED]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_PLE_GATED]
    mov [r9 + 0x08], rdx
    mov rdx, [g_ple_nc]
    mov [r9 + 0x10], rdx
    mov dword [r9 + 0x18], Q4_N_EMBD
    mov dword [r9 + 0x1C], Q4_RMS_EPS_F32
    mov qword [r9 + 0x20], 0
    ENQ KID_HC_NORM, (16 * 256), 256, 1024, 1

    ; PLE dilated conv + 4 checkpoints (slots 4..7 -> dummy slot 5)
    ALLOC_KA r9
    lea rdx, [rbx + ACT_RES_HC]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_PLE_GATED]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_PLE_NORMED]
    mov [r9 + 0x10], rdx
    mov rdx, [g_ple_cur]
    mov [r9 + 0x18], rdx
    mov rdx, [g_ple_conv]
    mov [r9 + 0x20], rdx
    mov qword [r9 + 0x28], 0
    xor ecx, ecx
.ple_ck:
    mov eax, [vfy_slots + rcx * 4]
    shl rax, 26                     ; slot * 64 MiB
    add rax, ST_PLE_CONV
    add rax, rbx
    mov [r9 + 0x30 + rcx * 8], rax
    inc ecx
    cmp ecx, 4
    jb .ple_ck
    ; Dummy slots 4..7
    mov rax, ST_DUMMY_SLOT * ST_SLOT_STRIDE + ST_PLE_CONV
    add rax, rbx
    mov [r9 + 0x50], rax
    mov [r9 + 0x58], rax
    mov [r9 + 0x60], rax
    mov [r9 + 0x68], rax
    ENQ KID_PLE_CONV_ADD_B8, Q4_HC_DIM, 256, 0, 1
    PROF_ACC PROF_DEC_PLE_GPU, 1

.skip_ple:
    ; Pre-Attention HC Mix (B=4)
    mov rdi, [r15 + Q4StqLayer.hc_attn_norm]
    mov rsi, [r15 + Q4StqLayer.hc_attn_down_inject]
    mov rdx, [r15 + Q4StqLayer.hc_attn_up]
    mov ecx, 260
    call run_hc_mix_b4
    PROF_ACC PROF_DEC_HC, 1

    cmp dword [r15 + Q4StqLayer.is_full_attn], 0
    jne .do_qsa

    ; === GDN B=4 ===
    mov r12d, [rsp + 16]            ; actual n_tok (2..4)
    mov eax, [r15 + Q4StqLayer.mq_n]
    lea rdi, [rbx + ACT_QKVZ]
    mov rsi, [r15 + Q4StqLayer.mq_tr]
    lea rdx, [rbx + ACT_CUR]
    mov rcx, [r15 + Q4StqLayer.mq_suh]
    mov r8,  [r15 + Q4StqLayer.mq_svh]
    CALL_SPEC1 rdi, rsi, rdx, rcx, r8, 8192, Q4_N_EMBD, 49152, r12, rax, 1, 1

    mov eax, [r15 + Q4StqLayer.mk_n]
    lea rdi, [rbx + ACT_QKVZ + 32768]
    mov rsi, [r15 + Q4StqLayer.mk_tr]
    lea rdx, [rbx + ACT_CUR]
    mov rcx, [r15 + Q4StqLayer.mk_suh]
    mov r8,  [r15 + Q4StqLayer.mk_svh]
    CALL_SPEC1 rdi, rsi, rdx, rcx, r8, 4096, Q4_N_EMBD, 49152, r12, rax, 1, 0

    ; ssm_ba (Q8_0 B=4 K=2048)
    ALLOC_KA r9
    lea rdx, [rbx + ACT_BA]
    mov [r9 + 0x00], rdx
    mov rdx, [r15 + Q4StqLayer.aux0]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_CUR_Q8]
    mov [r9 + 0x10], rdx
    mov dword [r9 + 0x18], 64
    mov dword [r9 + 0x1C], Q4_N_EMBD
    mov dword [r9 + 0x20], 256
    mov dword [r9 + 0x24], 2560
    ENQ KID_GEMV_Q8_B4_FAST, (64 * 64), 64, 32, 0
    PROF_ACC PROF_DEC_GDN_PROJ, 1

    ; Conv4 + SiLU B=4 (4 checkpoints)
    mov eax, [r15 + Q4StqLayer.state_idx]
    imul r13, rax, 0x18000
    ALLOC_KA r9
    lea rdx, [rbx + ACT_QKV_CONV]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_QKVZ]
    mov [r9 + 0x08], rdx
    mov rdx, [g_conv_cur]
    add rdx, r13
    mov [r9 + 0x10], rdx
    mov rdx, [r15 + Q4StqLayer.aux1]
    mov [r9 + 0x18], rdx
    xor ecx, ecx
.cv_ck:
    mov eax, [vfy_slots + rcx * 4]
    shl rax, 26
    add rax, ST_GDN_CONV
    add rax, r13
    add rax, rbx
    mov [r9 + 0x20 + rcx * 8], rax
    inc ecx
    cmp ecx, 4
    jb .cv_ck
    ENQ KID_CONV4_SILU_B4, Q4_SSM_CONV_DIM, 256, 0, 1

    ; DeltaNet B=4 fast (writes 4 checkpoints) + k_gdn_norm_gate_f32 -> ACT_GDN_OUT
    mov eax, [r15 + Q4StqLayer.state_idx]
    shl rax, 21
    mov r13, rax
    ALLOC_KA r9
    lea rdx, [rbx + ACT_GDN_OUT]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_QKV_CONV]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_QKVZ + 32768]
    mov [r9 + 0x10], rdx
    lea rdx, [rbx + ACT_BA]
    mov [r9 + 0x18], rdx
    mov rdx, [g_gdn_cur]
    add rdx, r13
    mov [r9 + 0x20], rdx
    mov rdx, [r15 + Q4StqLayer.aux2]
    mov [r9 + 0x28], rdx
    mov rdx, [r15 + Q4StqLayer.aux3]
    mov [r9 + 0x30], rdx
    mov rdx, [r15 + Q4StqLayer.aux4]
    mov [r9 + 0x38], rdx
    xor ecx, ecx
.gd_ck:
    mov eax, [vfy_slots + rcx * 4]
    shl rax, 26
    add rax, r13
    add rax, rbx
    mov [r9 + 0x40 + rcx * 8], rax
    inc ecx
    cmp ecx, 4
    jb .gd_ck
    push r9                         ; share exact kernarg with epilogue
    ENQ KID_DELTA128_B4_FAST, (256 * 32), 32, 0, 1
    pop r9
    mov eax, [rsp + 16]             ; n_tok
    shl eax, 10                     ; n_tok * 32 * 32
    ENQ KID_GDN_NORM_GATE_F32, eax, 32, 0, 1
    PROF_ACC PROF_DEC_GDN_CORE, 1

    ; STQ out_proj (B = n_tok) -> ACT_BLOCK_OUT
    mov r12d, [rsp + 16]
    mov eax, [r15 + Q4StqLayer.mo_n]
    lea rdi, [rbx + ACT_BLOCK_OUT]
    mov rsi, [r15 + Q4StqLayer.mo_tr]
    lea rdx, [rbx + ACT_GDN_OUT]
    mov rcx, [r15 + Q4StqLayer.mo_suh]
    mov r8,  [r15 + Q4StqLayer.mo_svh]
    CALL_SPEC1 rdi, rsi, rdx, rcx, r8, Q4_N_EMBD, Q4_SSM_VAL_DIM, 8192, r12, rax, 2, 1
    PROF_ACC PROF_DEC_GDN_PROJ, 1
    jmp .after_mixer

.do_qsa:
    ; === QSA B = n_tok ===
    mov r12d, [rsp + 16]
    mov eax, [r15 + Q4StqLayer.mq_n]
    lea rdi, [rbx + ACT_ATTN_QFULL]
    mov rsi, [r15 + Q4StqLayer.mq_tr]
    lea rdx, [rbx + ACT_CUR]
    mov rcx, [r15 + Q4StqLayer.mq_suh]
    mov r8,  [r15 + Q4StqLayer.mq_svh]
    CALL_SPEC1 rdi, rsi, rdx, rcx, r8, 8192, Q4_N_EMBD, 32768, r12, rax, 1, 1

    mov eax, [r15 + Q4StqLayer.mk_n]
    lea rdi, [rbx + ACT_ATTN_K]
    mov rsi, [r15 + Q4StqLayer.mk_tr]
    lea rdx, [rbx + ACT_CUR]
    mov rcx, [r15 + Q4StqLayer.mk_suh]
    mov r8,  [r15 + Q4StqLayer.mk_svh]
    CALL_SPEC1 rdi, rsi, rdx, rcx, r8, 512, Q4_N_EMBD, 2048, r12, rax, 1, 0

    mov eax, [r15 + Q4StqLayer.mv_n]
    lea rdi, [rbx + ACT_ATTN_V]
    mov rsi, [r15 + Q4StqLayer.mv_tr]
    lea rdx, [rbx + ACT_CUR]
    mov rcx, [r15 + Q4StqLayer.mv_suh]
    mov r8,  [r15 + Q4StqLayer.mv_svh]
    CALL_SPEC1 rdi, rsi, rdx, rcx, r8, 512, Q4_N_EMBD, 2048, r12, rax, 1, 0
    PROF_ACC PROF_DEC_QSA_PROJ, 1

    mov edi, [rsp + 24]             ; pos0
    mov esi, r12d                   ; n_tok
    call qwen4_stq_qsa_layer
    PROF_ACC PROF_DEC_QSA_CORE, 1

    mov eax, [r15 + Q4StqLayer.mo_n]
    lea rdi, [rbx + ACT_BLOCK_OUT]
    mov rsi, [r15 + Q4StqLayer.mo_tr]
    lea rdx, [rbx + ACT_ATTN_OUT]
    mov rcx, [r15 + Q4StqLayer.mo_suh]
    mov r8,  [r15 + Q4StqLayer.mo_svh]
    CALL_SPEC1 rdi, rsi, rdx, rcx, r8, Q4_N_EMBD, 4096, 8192, r12, rax, 2, 1
    PROF_ACC PROF_DEC_QSA_PROJ, 1

.after_mixer:
    ; Post-Attention HC Combine (4 rows)
    ALLOC_KA r9
    lea rdx, [rbx + ACT_RES_HC]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_BLOCK_OUT]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_HC_LO_INJ + 1024]
    mov [r9 + 0x10], rdx
    mov qword [r9 + 0x18], 0
    mov qword [r9 + 0x20], 0
    ENQ KID_HC_COMBINE, (4 * Q4_HC_DIM), 256, 0, 1

    ; Pre-FFN HC Mix (B=4)
    mov rdi, [r15 + Q4StqLayer.hc_ffn_norm]
    mov rsi, [r15 + Q4StqLayer.hc_ffn_down_inject]
    mov rdx, [r15 + Q4StqLayer.hc_ffn_up]
    mov ecx, 260
    call run_hc_mix_b4
    PROF_ACC PROF_DEC_HC, 1

    ; Router (BF16 B=4) + Shared Gate Inp (pf_misc_rowdot) only, before dedup
    push qword 1
    push qword 8192
    lea rdi, [rbx + ACT_ROUTER_LOGITS]
    mov rsi, [r15 + Q4StqLayer.router_bf16]
    lea rdx, [rbx + ACT_CUR]
    mov ecx, Q4_N_EXPERT
    mov r8d, Q4_N_EMBD
    mov r9d, 1024
    call run_gemv_bf16_b4
    add rsp, 16

    ALLOC_KA r9
    lea rdx, [rbx + ACT_SHEXP_GATE]
    mov [r9 + 0x00], rdx
    mov rdx, [r15 + Q4StqLayer.shexp_gate_f32]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_CUR]
    mov [r9 + 0x10], rdx
    ENQ KID_PF_ROWDOT, (4 * 32), 32, 0, 0

    ; Fused B=1..8 Router + Bitonic-Sorted 4-Bit-Nibble Dedup
    mov r12d, [rsp + 16]
    ALLOC_KA r9
    lea rdx, [rbx + ACT_TOPK_IDS]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_TOPK_W]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_ROUTER_LOGITS]
    mov [r9 + 0x10], rdx
    lea rdx, [rbx + ACT_UNIQ_IDS]
    mov [r9 + 0x18], rdx
    lea rdx, [rbx + ACT_UNIQ_MASK]
    mov [r9 + 0x20], rdx
    lea rdx, [rbx + ACT_UNIQ_SLOTS]
    mov [r9 + 0x28], rdx
    mov [r9 + 0x30], r12d           ; n_tok in 2..4
    mov dword [r9 + 0x34], 0
    ENQ KID_RTR_DEDUP_B4, 256, 256, 256, 1
    PROF_ACC PROF_DEC_RTR_SH, 1

    ; Routed experts (STQ PAIR1, max_u=32) with full Shared Expert (shg/shu/swiglu/shd) interleaved
    mov edi, r12d
    mov esi, 32
    mov edx, 4
    mov ecx, 1
    call run_moe_pair1

    ; Post-FFN HC Combine + Shared Expert Add (4 rows)
    ALLOC_KA r9
    lea rdx, [rbx + ACT_RES_HC]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_MOE_OUT]
    mov [r9 + 0x08], rdx
    lea rdx, [rbx + ACT_HC_LO_INJ + 1024]
    mov [r9 + 0x10], rdx
    lea rdx, [rbx + ACT_SHEXP_OUT]
    mov [r9 + 0x18], rdx
    lea rdx, [rbx + ACT_SHEXP_GATE]
    mov [r9 + 0x20], rdx
    ENQ KID_HC_COMBINE, (4 * Q4_HC_DIM), 256, 0, 1
    PROF_ACC PROF_DEC_HC, 1

    add r15, Q4StqLayer_size
    inc r14d
    cmp r14d, Q4_N_LAYER
    jb .lyr_lp

    ; 4. Save all 4 post-L39 hidden states -> ACT_H_TRUNK[0..3]
    ALLOC_KA r9
    lea rdx, [rbx + ACT_H_TRUNK]
    mov [r9 + 0x00], rdx
    lea rdx, [rbx + ACT_RES_HC]
    mov [r9 + 0x08], rdx
    mov dword [r9 + 0x10], (4 * Q4_HC_DIM)
    ENQ KID_COPY_F32, (4 * Q4_HC_DIM / 4), 256, 0, 1

    ; 5. Final out_hc_mixer (B=4) + LM head (n_tok)
    mov rdi, [g_out_hc_norm]
    mov rsi, [g_out_hc_down]
    mov rdx, [g_out_hc_up]
    mov ecx, 256
    call run_hc_mix_b4

    mov edi, [rsp + 16]
    call run_lm_head

    call kfd_sync
    test eax, eax
    js kfd_batch_abort
    cmp dword [g_ws_active], 0
    je .vfy_ws_done
    call qwen4_stq_ws_unpin_pending
.vfy_ws_done:
    PROF_ACC PROF_DEC_LM_HEAD, 0

    ; Copy n_tok predicted token IDs to out_preds
    mov rsi, [g_arena]
    add rsi, KSLOT_HOST_ARGMAX
    mov rdi, [rsp + 8]
    mov ecx, [rsp + 16]
    rep movsd

    add rsp, 40
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

; ============================================================================
; qwen4_stq_commit_slot(edi = accept_k in 0..3)
; O(1) switches g_cur_slot to vfy_slots[accept_k] and copies ACT_H_TRUNK[accept_k]
; -> ACT_H_MTP (via CPU on VRAM_PUBLIC) so the next MTP draft starts immediately.
; ============================================================================
qwen4_stq_commit_slot:
    mov eax, [vfy_slots + rdi * 4]
    mov [g_cur_slot], eax
    shl rax, 26                     ; slot * 64 MiB
    mov rdx, [g_state]
    add rax, rdx
    mov [g_gdn_cur], rax
    lea rcx, [rax + ST_GDN_CONV]
    mov [g_conv_cur], rcx
    lea rcx, [rax + ST_PLE_CONV]
    mov [g_ple_cur], rcx
    ret
