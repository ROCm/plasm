; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/hy41_flash/hy41_forward.asm
; Zero-Libc Hy4.1-Flash STQ Forward Engine (gfx1201 1x/2x R9700 + gfx1151 APU).
;
; Unified decode (B=1) + batched WMMA prefill (B<=64) forward pass with:
;   - 4-stream iHC Hyper-Connections (attn, mlp, hc_head)
;   - Hybrid Gated MLA (12 DSA 32-head sparse + 30 SWA-512 64-head) + sink + sandwich norm
;   - Compressed Indexer gated 4-token key pooling & top-511 group selection
;   - L0 Dense SwiGLU + L1..41 Latent MoE (E=512, top_k=16, 3.998 scale, limit=10.0)
;   - 4 SSD-streamed sym_i8_row Engram modules (L1, L11, L21, L31)
;   - Auto-detected SPEC1 n=80 (2.25bpw) and n=96 (4bpw)
;   - Optional 2-GPU Layer-21 pipeline split (--pp2) on gfx1201
;
; Exports (x86-64 System V ABI, zero libc):
;   hy41_ctx_init(Hy41Ctx *ctx, const Hy41InitCfg *cfg) -> i32
;   hy41_ctx_fini(Hy41Ctx *ctx)
;   hy41_step_batch(Hy41Ctx *ctx, const u32 *tok_ids, u32 B, u32 pos0,
;                   u32 want_logits) -> i32 (next_tok_id if want_logits, else 0, or <0 err)
; ============================================================================

bits 64
default rel

%include "kfd_consts.inc"
%include "hy41_engine.inc"
%include "stq_tables.inc"

%define ENG_KFD_VRAM            0x90000001
%define ENG_KFD_GTT_CACHED      0xA4000002
; Non-coherent GTT (MTYPE_NC): full L1/L2/MALL caching on Halo APU + 0-VRAM lm_xhc on R9700
%define ENG_KFD_GTT_NC          0xA0000002
%define ENG_KFD_GTT_EXEC        0xE6000002
%define ENG_KFD_GTT_COH         0xA6000002

extern kfd_alloc
extern kfd_batch_abort
%define kfd_enqueue kfd_enqueue_checked
extern kfd_enqueue
extern kfd_kick
extern kfd_sync
%ifndef GFX1151
extern kfd_alloc_shared
extern kfd_set_device
extern ws_kfd_copy_init
extern ws_kfd_copy_fini
%endif
extern hy41_weights_load
extern hy41_weights_unload
extern hy41_weights_resolve_experts
extern hy41_weights_unpin_experts
extern hy41_engram_hash_batch
extern hy41_engram_table_read_rows

section .rodata

align 64
tbl_pair1_gpu:
    STQ_EMIT_PAIR1_GPU_TABLE

align 64
tbl_freqs_10k:
    dd 0x3F800000, 0x3F3FF911, 0x3F0FF59A, 0x3ED7E89B
    dd 0x3EA1E89B, 0x3E72D424, 0x3E361887, 0x3E088D77
    dd 0x3DCCCCCD, 0x3D99940E, 0x3D6655C3, 0x3D2CBA15
    dd 0x3D0186E2, 0x3CC24350, 0x3C91AD39, 0x3C5A7BF1
    dd 0x3C23D70A, 0x3BF5B9B0, 0x3BB8449C, 0x3B8A2E77
    dd 0x3B4F3E37, 0x3B1B690D, 0x3AE91528, 0x3AAEC98E
    dd 0x3A83126F, 0x3A44948C, 0x3A136A16, 0x39DD1726
    dd 0x39A5CB5F, 0x3978A814, 0x393A7753, 0x390BD472

align 64
tbl_freqs_10m:
    dd 0x3F800000, 0x3F1AB32B, 0x3EBAF81A, 0x3E61F836
    dd 0x3E088D77, 0x3DA50957, 0x3D47763F, 0x3CF11176
    dd 0x3C91AD39, 0x3C301052, 0x3BD4CA14, 0x3B80967D
    dd 0x3B1B690D, 0x3ABBD3EC, 0x3A6301E2, 0x3A092E02
    dd 0x39A5CB5F, 0x394860C1, 0x38F22CE3, 0x3892587F
    dd 0x3830DF51, 0x37D5C442, 0x37812DAC, 0x371C1FC4
    dd 0x36BCB0C1, 0x36640CC6, 0x3609CF4B, 0x35A68E4C
    dd 0x35494C56, 0x34F3499C, 0x3493048E, 0x3431AF44

; Embedded GPU kernel blobs (path selected at assemble time via -DKBIN_DIR=...)
%ifndef KBIN_DIR
%define KBIN_DIR "build/kbin_gfx1201"
%endif

%macro EMBED_KBIN 2
%defstr _kpath %2
%strcat _kfull KBIN_DIR, _kpath
align 256
kb_%1:
    incbin _kfull
kb_%1_end:
%endmacro

EMBED_KBIN bf16_gemm,        /k_hy41_bf16_gemm.bin
EMBED_KBIN bf16_wmma,        /k_hy41_bf16_wmma.bin
EMBED_KBIN ihc_pre,          /k_hy41_ihc_pre.bin
EMBED_KBIN ihc_post,         /k_hy41_ihc_post.bin
EMBED_KBIN mla_prep,         /k_hy41_mla_prep.bin
EMBED_KBIN mla_absorb,       /k_hy41_mla_absorb.bin
EMBED_KBIN mla_attn,         /k_hy41_mla_attn.bin
EMBED_KBIN mla_attn_wmma,    /k_hy41_mla_attn_wmma.bin
EMBED_KBIN idx_pool,         /k_hy41_indexer_pool.bin
EMBED_KBIN idx_score_topk,   /k_hy41_indexer_score_topk.bin
EMBED_KBIN router_top16,     /k_hy41_router_top16.bin
EMBED_KBIN engram,           /k_hy41_engram.bin
EMBED_KBIN aux,              /k_hy41_aux.bin
EMBED_KBIN dfly,             /k_hy41_dfly.bin
EMBED_KBIN embed_spec1,      /k_stq_embed_spec1.bin
EMBED_KBIN spec1_n64_fast,   /k_stq_spec1_n64_fast.bin
EMBED_KBIN spec1_n80_fast,   /k_stq_spec1_n80_fast.bin
EMBED_KBIN spec1_n96_fast,   /k_stq_spec1_n96_fast.bin
EMBED_KBIN spec1_n64_wmma,   /k_stq_spec1_n64_wmma_pf.bin
EMBED_KBIN spec1_n80_wmma,   /k_stq_spec1_n80_wmma_pf.bin
EMBED_KBIN spec1_n96_wmma,   /k_stq_spec1_n96_wmma_pf.bin
EMBED_KBIN had128_suh,       /k_dsv41_had128_suh_batch.bin
EMBED_KBIN had128_q8,        /k_dsv41_had128_q8_batch.bin
EMBED_KBIN dequant_i8,       /k_stq_dequant_i8.bin
EMBED_KBIN wmma_i8,          /k_dsv41_wmma_i8_gemm.bin
EMBED_KBIN split_reduce,     /k_stq_split_reduce.bin
EMBED_KBIN moe_gu,           /k_stq_pair1_moe_gu.bin
EMBED_KBIN moe_dn,           /k_stq_pair1_moe_dn.bin
EMBED_KBIN wmma_moe_gu,      /k_stq_pair1_wmma_moe_gu.bin
EMBED_KBIN wmma_moe_dn,      /k_stq_pair1_wmma_moe_dn.bin
EMBED_KBIN stream_copy,      /k_stream_copy.bin

section .bss
alignb 16
global g_hy41_prof
g_hy41_prof:    resb Hy41Prof_size

section .text

global hy41_ctx_init
global hy41_ctx_fini
global hy41_step_batch
global hy41_prefill_prompt
global hy41_dfly_draft
global hy41_rollback_pos

; Zero-clobber profiler helpers (no-op when g_hy41_prof.enabled == 0).
; Preserves ALL GPRs (rax..r15) and flags are only touched on enabled path.
prof_now_ns_raw:
    push rdi
    push rsi
    push rcx
    push r11
    sub rsp, 24
    mov edi, HY41_CLOCK_MONOTONIC
    lea rsi, [rsp]
    mov eax, HY41_SYS_clock_gettime
    syscall
    mov rax, [rsp]
    imul rax, rax, 1000000000
    add rax, [rsp + 8]
    add rsp, 24
    pop r11
    pop rcx
    pop rsi
    pop rdi
    ret

; prof_mark(): sets g_hy41_prof.t0_ns = now_ns (preserves all regs)
prof_mark:
    cmp dword [g_hy41_prof + Hy41Prof.enabled], 0
    je .done
    push rax
    call prof_now_ns_raw
    mov [g_hy41_prof + Hy41Prof.t0_ns], rax
    pop rax
.done:
    ret

; prof_end(phase [edi], is_dec [esi], do_sync [edx]): preserves all regs
prof_end:
    cmp dword [g_hy41_prof + Hy41Prof.enabled], 0
    je .done
    push rax
    push rcx
    push rdx
    push rdi
    push rsi
    push r8
    push r9
    push r10
    push r11
    sub rsp, 8                      ; keep 16B alignment
    test edx, edx
    jz .nosync
    call kfd_sync
    test rax, rax
    js kfd_batch_abort
.nosync:
    call prof_now_ns_raw
    mov rcx, [g_hy41_prof + Hy41Prof.t0_ns]
    mov [g_hy41_prof + Hy41Prof.t0_ns], rax
    sub rax, rcx
    mov edi, [rsp + 8 + 40]         ; saved rdi = phase
    mov esi, [rsp + 8 + 32]         ; saved rsi = is_dec
    test esi, esi
    jnz .dec
    add [g_hy41_prof + Hy41Prof.pf_ns + rdi*8], rax
    jmp .pop
.dec:
    add [g_hy41_prof + Hy41Prof.dec_ns + rdi*8], rax
.pop:
    add rsp, 8
    pop r11
    pop r10
    pop r9
    pop r8
    pop rsi
    pop rdi
    pop rdx
    pop rcx
    pop rax
.done:
    ret

%macro PROF_MARK 0
    cmp dword [g_hy41_prof + Hy41Prof.enabled], 0
    je %%sk
    call prof_mark
%%sk:
%endmacro

%macro PROF_ACC 2                   ; phase_const, do_sync (0/1)
    cmp dword [g_hy41_prof + Hy41Prof.enabled], 0
    je %%sk
    mov edi, %1
    xor esi, esi
    cmp dword [rsp + 0], 1
    sete sil
    mov edx, %2
    call prof_end
%%sk:
%endmacro

; ============================================================================
; Internal: alloc_karg(Hy41Ctx *ctx [rdi]) -> rax (256B-aligned karg slot VA)
; ============================================================================
alloc_karg:
    mov eax, [rdi + Hy41Ctx.karg_cursor]
    mov ecx, eax
    inc ecx
    and ecx, (HY41_KARG_SLOTS - 1)
    mov [rdi + Hy41Ctx.karg_cursor], ecx
    shl rax, 8                      ; * 256
    add rax, [rdi + Hy41Ctx.karg_ring_va]
    ret

; ============================================================================
; Internal: copy_blob(dst [rdi], src [rsi], len [rdx]) -> next_dst (4K aligned)
; Adds a 4 KiB guard page after each kernel blob for GPU instruction prefetch.
; ============================================================================
copy_blob:
    mov rax, rdi
    mov rcx, rdx
    rep movsb
    add rax, rdx
    add rax, 4095
    and rax, ~4095
    add rax, 4096                   ; guard page
    ret

; ============================================================================
; Internal: bind_act_ptrs(Hy41Ctx *ctx [rdi], u64 base_va [rsi]) -> u64 size
; Slices phase-aliased activation + INT8 WMMA arena (B <= 256) at `base_va`.
; ============================================================================
bind_act_ptrs:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov rax, rsi

    %macro SLICE_ACT 2              ; ctx_field, byte_size
        mov [rbx + %1], rax
        add rax, ((%2) + 4095) & ~4095
    %endmacro

    ; 1. Persistent across layer (32.5 MiB)
    SLICE_ACT Hy41Ctx.x_hc_va,        (HY41_MAX_PF_CHUNK * 4 * 3072 * 4)  ; 12.0 MiB
    SLICE_ACT Hy41Ctx.hc_post_va,     (HY41_MAX_PF_CHUNK * 4 * 4)         ; 4 KiB
    SLICE_ACT Hy41Ctx.h_norm_va,      (HY41_MAX_PF_CHUNK * 3072 * 4)      ; 3.0 MiB
    SLICE_ACT Hy41Ctx.sub_out_va,     (HY41_MAX_PF_CHUNK * 3072 * 4)      ; 3.0 MiB
    SLICE_ACT Hy41Ctx.logits_va,      (HY41_VOCAB * 4)                    ; 472 KiB
    SLICE_ACT Hy41Ctx.split_buf_va,   (128 * 28672 * 4)                   ; 14.0 MiB
    ; DFly2.1 persistent handover & scratch buffers (~4.9 MiB total)
    SLICE_ACT Hy41Ctx.dfly_h_verify_va,     (HY41_DFLY_BLOCK * HY41_HIDDEN * 4)
    SLICE_ACT Hy41Ctx.dfly_picks_verify_va, (HY41_DFLY_LAYERS * HY41_DFLY_BLOCK * HY41_IDX_GROUP_TOPK * 4)
    SLICE_ACT Hy41Ctx.dfly_x_va,            (HY41_DFLY_DRAFT * HY41_HIDDEN * 4)
    SLICE_ACT Hy41Ctx.dfly_e_va,            (2 * HY41_HIDDEN * 4)
    SLICE_ACT Hy41Ctx.dfly_f_va,            (HY41_HIDDEN * 4)
    SLICE_ACT Hy41Ctx.dfly_pair_va,         (2 * HY41_HIDDEN * 4)
    SLICE_ACT Hy41Ctx.dfly_hf_va,           (HY41_DFLY_DRAFT * HY41_HIDDEN * 4)
    SLICE_ACT Hy41Ctx.dfly_logits_va,       (HY41_DFLY_BLOCK * HY41_VOCAB * 4)
    SLICE_ACT Hy41Ctx.dfly_delta_va,        (HY41_VOCAB * 4)
    SLICE_ACT Hy41Ctx.dfly_lc_low_va,       (HY41_DFLY_LC_RANK * 4)
    SLICE_ACT Hy41Ctx.dfly_picks_va,        (HY41_DFLY_DRAFT * HY41_DFLY_PICKS_N * 4)

    ; 2. Transient STQ linear scratch (FP16 / INT8 WMMA: 58.1 MiB)
    SLICE_ACT Hy41Ctx.x_had_va,       (HY41_MAX_PF_CHUNK * 16384 * 2)     ; 8.0 MiB (also i8_x 4 MiB)
    SLICE_ACT Hy41Ctx.i8_xsc_va,      (HY41_MAX_PF_CHUNK * 128 * 4)       ; 128 KiB
    SLICE_ACT Hy41Ctx.i8_w_va,        (16384 * 3072)                      ; 48.0 MiB
    SLICE_ACT Hy41Ctx.i8_wsc_va,      (16384 * 24 * 4)                    ; 1.5 MiB

    ; 3. Phase-aliased Union Slab (Attention vs FFN/MoE vs Engram)
    mov r12, rax                    ; union_base
    mov r13, rax                    ; union_max

    ; 3a. Attention slice (q_full/q_lat dead after mla_attn -> gate_buf aliases q_lat, v_gated aliases q_full)
    SLICE_ACT Hy41Ctx.q_a_va,         (HY41_MAX_PF_CHUNK * 1024 * 4)
    SLICE_ACT Hy41Ctx.q_resid_va,     (HY41_MAX_PF_CHUNK * 1024 * 4)
    SLICE_ACT Hy41Ctx.kv_a_va,        (HY41_MAX_PF_CHUNK * 576 * 4)
    SLICE_ACT Hy41Ctx.q_full_va,      (HY41_MAX_PF_CHUNK * 64 * 256 * 4)  ; 16.0 MiB
    mov rcx, [rbx + Hy41Ctx.q_full_va]
    mov [rbx + Hy41Ctx.v_gated_va], rcx                                   ; aliases q_full (post-attn)
    SLICE_ACT Hy41Ctx.q_lat_va,       (HY41_MAX_PF_CHUNK * 64 * 512 * 4)  ; 32.0 MiB
    mov rcx, [rbx + Hy41Ctx.q_lat_va]
    mov [rbx + Hy41Ctx.gate_buf_va], rcx                                  ; aliases q_lat (post-attn)
    SLICE_ACT Hy41Ctx.u_lat_va,       (HY41_MAX_PF_CHUNK * 64 * 512 * 4)  ; 32.0 MiB
    SLICE_ACT Hy41Ctx.idx_q_va,       (HY41_MAX_PF_CHUNK * 2048 * 4)
    SLICE_ACT Hy41Ctx.idx_raw_k_va,   (HY41_MAX_PF_CHUNK * 128 * 4)
    SLICE_ACT Hy41Ctx.idx_hw_va,      (HY41_MAX_PF_CHUNK * 16 * 4)
    ; idx_scores: HY41_MAX_PF_CHUNK * (max_seq / 4) * 4 = HY41_MAX_PF_CHUNK * max_seq bytes
    mov [rbx + Hy41Ctx.idx_scores_va], rax
    mov ecx, [rbx + Hy41Ctx.max_seq]
    imul rcx, rcx, HY41_MAX_PF_CHUNK
    add rcx, 4095
    and rcx, ~4095
    add rax, rcx
    SLICE_ACT Hy41Ctx.idx_sel_va,     (HY41_MAX_PF_CHUNK * 512 * 4)
    cmp rax, r13
    cmova r13, rax

    ; 3b. FFN / MoE slice (aliases union_base)
    mov rax, r12
    SLICE_ACT Hy41Ctx.dense_g_va,     (HY41_MAX_PF_CHUNK * 13824 * 4)     ; 13.5 MiB
    SLICE_ACT Hy41Ctx.dense_u_va,     (HY41_MAX_PF_CHUNK * 13824 * 4)     ; 13.5 MiB
    ; Reset to union_base for MoE (L0 dense and L1.41 MoE never coexist.)
    cmp rax, r13
    cmova r13, rax
    mov rax, r12
    SLICE_ACT Hy41Ctx.router_lg_va,   (HY41_MAX_PF_CHUNK * 512 * 4)
    SLICE_ACT Hy41Ctx.lat_in_va,      (HY41_MAX_PF_CHUNK * 1536 * 4)
    SLICE_ACT Hy41Ctx.moe_mid_va,     (HY41_MAX_PF_CHUNK * 16 * 1536 * 4) ; 24.0 MiB
    SLICE_ACT Hy41Ctx.moe_dn_slot_va, (HY41_MAX_PF_CHUNK * 16 * 1536 * 4) ; 24.0 MiB
    SLICE_ACT Hy41Ctx.moe_routed_va,  (HY41_MAX_PF_CHUNK * 1536 * 4)
    SLICE_ACT Hy41Ctx.moe_up_va,      (HY41_MAX_PF_CHUNK * 3072 * 4)
    SLICE_ACT Hy41Ctx.shared_g_va,    (HY41_MAX_PF_CHUNK * 1536 * 4)
    SLICE_ACT Hy41Ctx.shared_u_va,    (HY41_MAX_PF_CHUNK * 1536 * 4)
    SLICE_ACT Hy41Ctx.shared_out_va,  (HY41_MAX_PF_CHUNK * 3072 * 4)
    cmp rax, r13
    cmova r13, rax

    ; 3c. Engram slice (aliases union_base)
    mov rax, r12
    SLICE_ACT Hy41Ctx.eng_u_va,       (HY41_MAX_PF_CHUNK * 1536 * 4)
    SLICE_ACT Hy41Ctx.eng_v_va,       (HY41_MAX_PF_CHUNK * 3072 * 4)
    SLICE_ACT Hy41Ctx.eng_keys_va,    (4 * HY41_MAX_PF_CHUNK * 3072 * 4)  ; 12.0 MiB
    cmp rax, r13
    cmova r13, rax

    mov rax, r13
    sub rax, rsi
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal: enqueue_stq_lin(Hy41Ctx *ctx [rdi], const Hy41StqLin *lin [rsi],
;                           u64 x_va [rdx], u64 y_va [rcx], u32 B [r8d])
; Dispatches SPEC1 n=80 or n=96 linear projection for B=1 (fast GEMV) or
; B>1 (k_dsv41_had128_suh_batch + k_stq_spec1_{n80,n96}_wmma_pf).
; ============================================================================
enqueue_stq_lin:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                    ; ctx
    mov r12, rsi                    ; lin
    mov r13, rdx                    ; x_va
    mov r14, rcx                    ; y_va
    mov r15d, r8d                   ; B

    ; Determine mult & mask from lin->rate_n (64, 80, or 96)
    movzx eax, word [r12 + Hy41StqLin.rate_n]
    cmp eax, 64
    je .use_n64
    cmp eax, 96
    je .use_n96
    mov ebp, HY41_SPEC1_N80_MULT
    mov r9d, HY41_SPEC1_N80_MASK
    jmp .rate_ok
.use_n64:
    mov ebp, HY41_SPEC1_N64_MULT
    mov r9d, HY41_SPEC1_N64_MASK
    jmp .rate_ok
.use_n96:
    mov ebp, HY41_SPEC1_N96_MULT
    mov r9d, HY41_SPEC1_N96_MASK
.rate_ok:

    cmp r15d, 8
    ja .do_wmma

    ; --- B = 1..8: k_stq_spec1_{n64,n80,n96}_fast (exact FP32, zero had128_suh pass) ---
    ; Shape-aware split_k to saturate 40-64 CUs on narrow N matrices:
    ;   N <= 1024 && K >= 2048 (q_a, lc_down)         -> split_k = 4
    ;   N == 1536 && K >= 2048 (lat_dn/sh_g/sh_u)     -> split_k = 4
    ;   N == 3072 && K >= 4096 (o_proj/eh/lc_gu)      -> split_k = 4 (B==1) or 2 (B>1)
    ;   N == 3072 && K == 1536 (lat_up/sh_dn)         -> split_k = 2
    ;   Else (N >= 8192: q_b/gate/dense/lm_head)      -> split_k = 1
    mov eax, [r12 + Hy41StqLin.out_dim]
    mov ecx, [r12 + Hy41StqLin.in_dim]
    mov r11d, 1                     ; split_k = 1
    cmp eax, 1024
    ja .sk_chk1536
    cmp ecx, 2048
    jb .sk_ready
    mov r11d, 4
    jmp .sk_ready
.sk_chk1536:
    cmp eax, 1536
    jne .sk_chk3072
    cmp ecx, 2048
    jb .sk_ready
    mov r11d, 4
    jmp .sk_ready
.sk_chk3072:
    cmp eax, 3072
    jne .sk_ready
    cmp ecx, 4096
    jae .sk_4
    cmp ecx, 1536
    jne .sk_ready
    mov r11d, 2
    jmp .sk_ready
.sk_4:
    mov r11d, 4
    cmp r15d, 1
    je .sk_ready
    mov r11d, 2
.sk_ready:
    push r11                        ; save split_k
    push r9
    mov rdi, rbx
    call alloc_karg
    pop r9
    pop r11
    mov r10, rax
    mov rax, r14                    ; dst = y_va if split_k==1 else split_buf_va
    cmp r11d, 1
    je .sk_dst_ok
    mov rax, [rbx + Hy41Ctx.split_buf_va]
.sk_dst_ok:
    mov [r10 + 0x00], rax           ; y_f32
    mov rax, [r12 + Hy41StqLin.trellis_va]
    mov [r10 + 0x08], rax           ; trellis
    mov [r10 + 0x10], r13           ; x_f32
    mov rax, [r12 + Hy41StqLin.suh_va]
    mov [r10 + 0x18], rax           ; suh_fp16
    mov rax, [r12 + Hy41StqLin.svh_va]
    mov [r10 + 0x20], rax           ; svh_fp16
    mov eax, [r12 + Hy41StqLin.out_dim]
    mov [r10 + 0x28], eax           ; N
    mov ecx, [r12 + Hy41StqLin.in_dim]
    mov [r10 + 0x2C], ecx           ; K
    shl eax, 2
    mov [r10 + 0x30], eax           ; y_stride_bytes = N * 4
    mov [r10 + 0x34], r15d          ; n_tok = B (1..8)
    movzx edx, word [r12 + Hy41StqLin.rate_n]
    mov [r10 + 0x38], edx           ; n (64, 80, or 96)
    mov [r10 + 0x3C], ebp           ; mult
    mov [r10 + 0x40], r9d           ; mask
    mov dword [r10 + 0x44], HY41_SPEC1_WIN_MASK
    movzx edx, word [r12 + Hy41StqLin.tile_order]
    mov [r10 + 0x48], edx           ; flags (bit0 = tile_order)
    mov [r10 + 0x4C], r11d          ; split_k
    xor edx, edx
    cmp r11d, 1
    je .sk_st_ok
    mov edx, eax
    imul edx, r15d                  ; split_out_stride = B * N * 4
.sk_st_ok:
    mov [r10 + 0x50], edx           ; split_out_stride
    mov dword [r10 + 0x54], 1       ; n_groups = 1
    mov qword [r10 + 0x58], 0       ; trellis_group_stride = 0
    mov dword [r10 + 0x60], 0       ; x_group_stride = 0
    mov dword [r10 + 0x64], 0       ; y_group_stride = 0
    mov dword [r10 + 0x68], 0       ; x_tok_stride = 0
    mov dword [r10 + 0x6C], 0

    push r11                        ; save split_k across kfd_enqueue
    mov rdi, [rbx + Hy41Ctx.k_spec1_n80_fast]
    cmp word [r12 + Hy41StqLin.rate_n], 64
    jne .f_chk96
    mov rdi, [rbx + Hy41Ctx.k_spec1_n64_fast]
    jmp .f_go
.f_chk96:
    cmp word [r12 + Hy41StqLin.rate_n], 96
    jne .f_go
    mov rdi, [rbx + Hy41Ctx.k_spec1_n96_fast]
.f_go:
    mov rsi, r10
    mov edx, [r12 + Hy41StqLin.out_dim]
    shr edx, 7                      ; N / 128
    imul edx, r11d                  ; * split_k
    shl edx, 8                      ; * 256
    mov ecx, 256
    mov r8d, 4096
    mov r9d, 1
    call kfd_enqueue
    pop r11

    cmp r11d, 1
    je .done

    ; Reduce split_k partials -> y_va via k_stq_split_reduce (total_elems = B * N)
    push r11
    mov rdi, rbx
    call alloc_karg
    pop r11
    mov [rax + 0x00], r14           ; out_f32 = y_va
    mov rcx, [rbx + Hy41Ctx.split_buf_va]
    mov [rax + 0x08], rcx           ; partial_f32
    mov edx, [r12 + Hy41StqLin.out_dim]
    imul edx, r15d                  ; total_elems = B * N
    mov [rax + 0x10], edx
    mov [rax + 0x14], r11d          ; n_splits = split_k
    mov ecx, edx
    shl ecx, 2
    mov [rax + 0x18], ecx           ; split_stride_bytes = B * N * 4
    mov dword [rax + 0x1C], 0       ; flags = 0 (overwrite)
    mov qword [rax + 0x20], 0
    add edx, 1023
    shr edx, 10
    shl edx, 8                      ; ((B*N+1023)/1024)*256
    mov rdi, [rbx + Hy41Ctx.k_split_reduce]
    mov rsi, rax
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue
    jmp .done

.do_wmma:
    ; For wide trunk projections at B >= 128 (K >= 1024, N >= 1024, N*K <= 48 MiB):
    ; use decode-once INT8 WMMA (k_dsv41_had128_q8_batch || k_stq_dequant_i8 -> k_dsv41_wmma_i8_gemm).
    ; Keeps decode_layer_kvb (K=512) and narrow/short batches on exact FP16 WMMA.
    cmp r15d, 128
    jb .do_wmma_fp16
    cmp dword [r12 + Hy41StqLin.in_dim], 1024
    jb .do_wmma_fp16
    cmp dword [r12 + Hy41StqLin.out_dim], 1024
    jb .do_wmma_fp16

    ; 1. k_dsv41_had128_q8_batch(x_f32 -> x_had_va as i8_x, i8_xsc_va)
    push r9
    mov rdi, rbx
    call alloc_karg
    pop r9
    mov r10, rax
    mov rax, [rbx + Hy41Ctx.x_had_va]
    mov [r10 + 0x00], rax           ; x_i8
    mov rax, [rbx + Hy41Ctx.i8_xsc_va]
    mov [r10 + 0x08], rax           ; x_scale
    mov [r10 + 0x10], r13           ; x_f32
    mov rax, [r12 + Hy41StqLin.suh_va]
    mov [r10 + 0x18], rax           ; suh_fp16
    mov qword [r10 + 0x20], 0       ; tok_list = 0
    mov qword [r10 + 0x28], 0       ; slot_list = 0
    mov qword [r10 + 0x30], 0       ; row_exp = 0
    mov [r10 + 0x38], r15d          ; B
    mov eax, [r12 + Hy41StqLin.in_dim]
    mov [r10 + 0x3C], eax           ; K
    mov dword [r10 + 0x40], 1       ; G = 1
    mov dword [r10 + 0x44], 0       ; x_row_stride default
    mov dword [r10 + 0x48], 0       ; x_group_stride default
    mov dword [r10 + 0x4C], 0       ; topk = 0
    mov dword [r10 + 0x50], 0       ; flags = 0
    mov dword [r10 + 0x54], 0
    mov qword [r10 + 0x58], 0

    mov edx, eax
    shr edx, 7                      ; K / 128
    imul edx, r15d                  ; B * (K/128)
    add edx, 3
    shr edx, 2
    shl edx, 7
    push r9
    mov rdi, [rbx + Hy41Ctx.k_had128_q8]
    mov rsi, r10
    mov ecx, 128
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; 2. k_stq_dequant_i8(trellis -> i8_w_va, i8_wsc_va), bar=0 overlapped with had128_q8.
    mov rdi, rbx
    call alloc_karg
    pop r9
    mov r10, rax
    mov rax, [rbx + Hy41Ctx.i8_w_va]
    mov [r10 + 0x00], rax           ; w_i8
    mov rax, [rbx + Hy41Ctx.i8_wsc_va]
    mov [r10 + 0x08], rax           ; w_scale
    mov rax, [r12 + Hy41StqLin.trellis_va]
    mov [r10 + 0x10], rax           ; trellis
    mov qword [r10 + 0x18], 0       ; pair1_table = 0
    mov qword [r10 + 0x20], 0       ; n_arr = 0
    mov eax, [r12 + Hy41StqLin.out_dim]
    mov [r10 + 0x28], eax           ; N
    mov ecx, [r12 + Hy41StqLin.in_dim]
    mov [r10 + 0x2C], ecx           ; K
    mov dword [r10 + 0x30], 1       ; G = 1
    mov dword [r10 + 0x34], 1       ; U = 1
    mov edx, 3                      ; fmt=3 (SPEC1_n80)
    cmp word [r12 + Hy41StqLin.rate_n], 96
    jne .i8_fmt_ok
    mov edx, 1                      ; fmt=1 (SPEC1_n96)
.i8_fmt_ok:
    mov [r10 + 0x38], edx
    movzx edx, word [r12 + Hy41StqLin.tile_order]
    mov [r10 + 0x3C], edx           ; flags (bit0 = tile_order)
    mov dword [r10 + 0x40], 0       ; n_val
    mov [r10 + 0x44], ebp           ; mult
    mov [r10 + 0x48], r9d           ; mask
    mov dword [r10 + 0x4C], HY41_SPEC1_WIN_MASK
    mov qword [r10 + 0x50], 0
    mov qword [r10 + 0x58], 0

    mov edx, ecx
    shr edx, 7                      ; K / 128
    mov ecx, eax
    shr ecx, 4                      ; N / 16
    imul edx, ecx
    add edx, 3
    shr edx, 2
    shl edx, 7
    mov rdi, [rbx + Hy41Ctx.k_dequant_i8]
    mov rsi, r10
    mov ecx, 128
    xor r8d, r8d
    xor r9d, r9d                    ; bar=0: parallel with had128_q8.
    call kfd_enqueue

    ; 3. k_dsv41_wmma_i8_gemm(i8_w, i8_x -> y_va)
    mov rdi, rbx
    call alloc_karg
    mov r10, rax
    mov [r10 + 0x00], r14           ; y_f32
    mov rax, [rbx + Hy41Ctx.i8_w_va]
    mov [r10 + 0x08], rax           ; w_i8
    mov rax, [rbx + Hy41Ctx.i8_wsc_va]
    mov [r10 + 0x10], rax           ; w_scale
    mov rax, [rbx + Hy41Ctx.x_had_va]
    mov [r10 + 0x18], rax           ; x_i8
    mov rax, [rbx + Hy41Ctx.i8_xsc_va]
    mov [r10 + 0x20], rax           ; x_scale
    mov rax, [r12 + Hy41StqLin.svh_va]
    mov [r10 + 0x28], rax           ; svh_fp16
    mov qword [r10 + 0x30], 0       ; aux_f32
    mov qword [r10 + 0x38], 0       ; uniq_cnt
    mov qword [r10 + 0x40], 0       ; uniq_off
    mov qword [r10 + 0x48], 0       ; tok_list
    mov qword [r10 + 0x50], 0       ; slot_list
    mov eax, [r12 + Hy41StqLin.out_dim]
    mov [r10 + 0x58], eax           ; N
    mov ecx, [r12 + Hy41StqLin.in_dim]
    mov [r10 + 0x5C], ecx           ; K
    mov [r10 + 0x60], r15d          ; M = B
    mov dword [r10 + 0x64], 1       ; G = 1
    mov dword [r10 + 0x68], 1       ; U = 1
    lea edx, [r15d + 63]
    shr edx, 6                      ; max_bm = ceil(B/64)
    mov [r10 + 0x6C], edx
    mov dword [r10 + 0x70], 0       ; y_row_stride default
    mov dword [r10 + 0x74], 0       ; y_group_stride default
    mov dword [r10 + 0x78], 0       ; topk = 0
    mov dword [r10 + 0x7C], 0       ; flags = 0 (trunk plain)
    mov dword [r10 + 0x80], 0       ; fparam0
    mov qword [r10 + 0x88], 0

    shr eax, 7                      ; N / 128
    imul edx, eax                   ; max_bm * (N/128)
    shl edx, 7                      ; * 128
    mov rdi, [rbx + Hy41Ctx.k_wmma_i8]
    mov rsi, r10
    mov ecx, 128
    mov r8d, 24576
    mov r9d, 1
    call kfd_enqueue
    jmp .done

.do_wmma_fp16:
    ; --- B > 1 (or B=128 kv_b decode): H128(x*suh)->x_had_va, then FP16 WMMA PF ---
    push r9
    mov rdi, rbx
    call alloc_karg
    pop r9
    mov r10, rax
    mov rax, [rbx + Hy41Ctx.x_had_va]
    mov [r10 + 0x00], rax           ; out_fp16
    mov [r10 + 0x08], r13           ; x_f32
    mov rax, [r12 + Hy41StqLin.suh_va]
    mov [r10 + 0x10], rax           ; suh_fp16
    mov [r10 + 0x18], r15d          ; B
    mov eax, [r12 + Hy41StqLin.in_dim]
    mov [r10 + 0x1C], eax           ; K
    mov dword [r10 + 0x20], 1       ; G = 1
    mov dword [r10 + 0x24], 0       ; x_row_stride default
    mov dword [r10 + 0x28], 0       ; x_group_stride default
    mov dword [r10 + 0x2C], 0

    ; grid_x = ((B * (K/128) + 3) / 4) * 128
    mov edx, eax
    shr edx, 7
    imul edx, r15d
    add edx, 3
    shr edx, 2
    shl edx, 7
    push r9
    mov rdi, [rbx + Hy41Ctx.k_had128_suh]
    mov rsi, r10
    mov ecx, 128
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; Now k_stq_spec1_{n80,n96}_wmma_pf (96B kernarg, block_x=256, lds=8192)
    mov rdi, rbx
    call alloc_karg
    pop r9
    mov r10, rax
    mov [r10 + 0x00], r14           ; y_f32
    mov rax, [r12 + Hy41StqLin.trellis_va]
    mov [r10 + 0x08], rax           ; trellis
    mov rax, [rbx + Hy41Ctx.x_had_va]
    mov [r10 + 0x10], rax           ; x_h_fp16
    mov rax, [r12 + Hy41StqLin.svh_va]
    mov [r10 + 0x18], rax           ; svh_fp16
    mov eax, [r12 + Hy41StqLin.out_dim]
    mov [r10 + 0x20], eax           ; N
    mov ecx, [r12 + Hy41StqLin.in_dim]
    mov [r10 + 0x24], ecx           ; K
    mov [r10 + 0x28], r15d          ; B
    mov dword [r10 + 0x2C], 0       ; y_row_stride default
    mov dword [r10 + 0x30], 0       ; y_group_stride default
    mov dword [r10 + 0x34], 1       ; G = 1
    mov dword [r10 + 0x38], 1       ; split_k = 1
    mov dword [r10 + 0x3C], 0
    mov [r10 + 0x40], ebp           ; mult
    mov [r10 + 0x44], r9d           ; mask
    mov dword [r10 + 0x48], HY41_SPEC1_WIN_MASK
    movzx ecx, word [r12 + Hy41StqLin.tile_order]
    mov [r10 + 0x4C], ecx           ; tile_order
    mov dword [r10 + 0x50], 0
    mov dword [r10 + 0x54], 0
    mov qword [r10 + 0x58], 0

    ; grid_x = (ceil(B/64) * (N/128)) * 256
    lea edx, [r15d + 63]
    shr edx, 6
    shr eax, 7
    imul edx, eax
    shl edx, 8
    mov rdi, [rbx + Hy41Ctx.k_spec1_n80_wmma]
    cmp word [r12 + Hy41StqLin.rate_n], 64
    jne .w_chk96
    mov rdi, [rbx + Hy41Ctx.k_spec1_n64_wmma]
    jmp .w_go
.w_chk96:
    cmp word [r12 + Hy41StqLin.rate_n], 96
    jne .w_go
    mov rdi, [rbx + Hy41Ctx.k_spec1_n96_wmma]
.w_go:
    mov rsi, r10
    mov ecx, 256
    mov r8d, 8192
    mov r9d, 1
    call kfd_enqueue

.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; Internal: enqueue_bf16_gemm(ctx [rdi], out [rsi], x [rdx], w [rcx],
;                             bias [r8], B [r9d], N [rsp+8], K [rsp+16], flags [rsp+24])
; ============================================================================
enqueue_bf16_gemm:
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; 5 pushes = 40B + 8B ret = 48B -> stack args at +48, +56, +64
    mov rbx, rdi
    mov r12, rsi                    ; out
    mov r13, rdx                    ; x
    mov r14, rcx                    ; w
    mov r15, r8                     ; bias
    mov r11d, r9d                   ; B
    ; Auto-dispatch BF16 WMMA when B > 8, W/bias are BF16 (flags&3 == 0),
    ; N is a multiple of 64, and K is a multiple of 32 (0% padding.).
    cmp r11d, 8
    jbe .bg_simt
    mov eax, [rsp + 64]             ; flags
    test eax, 3
    jnz .bg_simt
    mov edx, [rsp + 48]             ; N
    test edx, 63
    jnz .bg_simt
    mov ecx, [rsp + 56]             ; K
    test ecx, 31
    jnz .bg_simt

    push r11
    mov rdi, rbx
    call alloc_karg
    pop r11
    mov [rax + 0x00], r12           ; y_ptr
    mov [rax + 0x08], r13           ; x_ptr
    mov [rax + 0x10], r14           ; w_ptr
    mov [rax + 0x18], r15           ; bias_ptr
    mov qword [rax + 0x20], 0       ; gate_ptr = 0
    mov [rax + 0x28], r11d          ; M = B
    mov edx, [rsp + 48]
    mov [rax + 0x2C], edx           ; N
    mov ecx, [rsp + 56]
    mov [rax + 0x30], ecx           ; K
    mov dword [rax + 0x34], 1       ; G = 1
    mov dword [rax + 0x38], 0       ; x_rs default
    mov dword [rax + 0x3C], 0       ; x_gs = 0
    mov dword [rax + 0x40], 0       ; y_rs default
    mov dword [rax + 0x44], 0       ; y_gs = 0
    mov dword [rax + 0x48], 0       ; w_gs = 0
    mov dword [rax + 0x4C], 0
    mov qword [rax + 0x50], 0
    mov qword [rax + 0x58], 0

    mov r9d, 1
    test dword [rsp + 64], 0x100
    jz .bw_bar_ok
    xor r9d, r9d
.bw_bar_ok:
    ; grid_x = ceil(B/32) * (N/64) * 128
    lea ecx, [r11d + 31]
    shr ecx, 5                      ; ceil(B/32)
    shr edx, 6                      ; N / 64
    imul edx, ecx
    shl edx, 7                      ; * 128
    mov rdi, [rbx + Hy41Ctx.k_bf16_wmma]
    mov rsi, rax
    mov ecx, 128
    mov r8d, 7680
    call kfd_enqueue
    jmp .bg_ret

.bg_simt:
    push r11
    mov rdi, rbx
    call alloc_karg
    pop r11
    mov [rax + 0x00], r12
    mov [rax + 0x08], r13
    mov [rax + 0x10], r14
    mov [rax + 0x18], r15
    mov [rax + 0x20], r11d          ; B
    mov edx, [rsp + 48]             ; N
    mov [rax + 0x24], edx
    mov ecx, [rsp + 56]             ; K
    mov [rax + 0x28], ecx
    mov ecx, [rsp + 64]             ; flags (bit8 = no_barrier)
    mov r9d, 1
    test ecx, 0x100
    jz .bg_bar_ok
    xor r9d, r9d
.bg_bar_ok:
    and ecx, 0xFF
    mov [rax + 0x2C], ecx

    imul edx, r11d                  ; B * N
    shl edx, 7                      ; * 128
    mov rdi, [rbx + Hy41Ctx.k_bf16_gemm]
    mov rsi, rax
    mov ecx, 128
    mov r8d, 32
    call kfd_enqueue

.bg_ret:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal: decode_kvb_stq(Hy41Ctx *ctx [rdi], const Hy41StqLin *lin [rsi],
;                          u64 dst_bf16_va [rdx], u32 n_heads [ecx])
; Decodes kv_b_proj (SPEC1 K=512 -> N=H*448) into dst_bf16_va ([H*448, 512] BF16)
; in 4 chunks of B=128 rows of I_512 (shared by target layers & DFly layers).
; ============================================================================
decode_kvb_stq:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    mov rbx, rdi                    ; ctx
    mov r12, rsi                    ; stq_lin
    mov r13, rdx                    ; dst_bf16_va
    mov r14d, ecx                   ; n_heads

    xor ebp, ebp                    ; k0 = 0, 128, 256, 384
.ch_lp:
    cmp ebp, 512
    jae .done

    ; 1. Fill identity chunk [128, 512] at q_lat_va (f32)
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.q_lat_va]
    mov [rax + 0x00], rcx
    mov dword [rax + 0x18], 128     ; R
    mov dword [rax + 0x1C], 512     ; K
    mov [rax + 0x20], ebp           ; k0
    mov dword [rax + 0x28], 3       ; mode 3 = eye
    mov rdi, [rbx + Hy41Ctx.k_aux]
    mov rsi, rax
    mov edx, (128 * 512)
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; 2. Run STQ WMMA linear: I_chunk[128, 512] @ kv_b^T -> split_buf_va[128, N] f32
    mov rdi, rbx
    mov rsi, r12
    mov rdx, [rbx + Hy41Ctx.q_lat_va]
    mov rcx, [rbx + Hy41Ctx.split_buf_va]
    mov r8d, 128
    call enqueue_stq_lin

    ; 3a. Transpose W_v slice f32[128, H*448] -> bf16 W_v[H, 256, 512] at col k0
    mov rdi, rbx
    call alloc_karg
    mov [rax + 0x00], r13
    mov rcx, [rbx + Hy41Ctx.split_buf_va]
    mov [rax + 0x08], rcx
    mov edx, r14d
    mov [rax + 0x18], edx           ; H
    mov dword [rax + 0x1C], 128     ; R
    mov dword [rax + 0x20], 512     ; K_tot
    mov [rax + 0x24], ebp           ; k0
    mov dword [rax + 0x28], 2       ; mode 2 = trans_bf16 (W_v only)
    shl edx, 14                     ; H * 256 * 64
    mov rdi, [rbx + Hy41Ctx.k_aux]
    mov rsi, rax
    mov ecx, 64
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; 3b. Pack W_k^T[H, 512, 192] bf16 at row l0 = k0 (mode 6, bar=0 parallel with W_v.)
    mov rdi, rbx
    call alloc_karg
    mov [rax + 0x00], r13
    mov rcx, [rbx + Hy41Ctx.split_buf_va]
    mov [rax + 0x08], rcx
    mov edx, r14d
    mov [rax + 0x18], edx           ; H
    mov dword [rax + 0x1C], 128     ; R
    mov [rax + 0x20], ebp           ; k0
    mov dword [rax + 0x24], 0
    mov dword [rax + 0x28], 6       ; mode 6 = pack_wkt
    shl edx, 14                     ; H * 128 * 128
    mov rdi, [rbx + Hy41Ctx.k_aux]
    mov rsi, rax
    mov ecx, 128
    xor r8d, r8d
    xor r9d, r9d
    call kfd_enqueue

    add ebp, 128
    jmp .ch_lp

.done:
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

decode_layer_kvb:
    mov rdx, [rsi + Hy41Layer.kv_b_bf16_va]
    mov ecx, [rsi + Hy41Layer.n_heads]
    lea rsi, [rsi + Hy41Layer.kv_b_proj]
    jmp decode_kvb_stq

; ============================================================================
; i32 hy41_ctx_init(Hy41Ctx *ctx [rdi], const Hy41InitCfg *cfg [rsi])
; ============================================================================
hy41_ctx_init:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 24
    mov rbx, rdi                    ; ctx
    mov r12, rsi                    ; cfg

    ; Zero ctx
    mov rdi, rbx
    xor eax, eax
    mov rcx, Hy41Ctx_size
    shr rcx, 3
    rep stosq
    mov rcx, Hy41Ctx_size
    and rcx, 7
    rep stosb

    ; Copy scalar config
    mov eax, [r12 + Hy41InitCfg.is_unified]
    mov [rbx + Hy41Ctx.is_unified], eax
    mov eax, [r12 + Hy41InitCfg.max_seq]
    test eax, eax
    jnz .ms_ok
    mov eax, HY41_DEFAULT_MAX_SEQ
.ms_ok:
    mov [rbx + Hy41Ctx.max_seq], eax
    mov eax, [r12 + Hy41InitCfg.pf_chunk]
    test eax, eax
    jnz .pf_ok
    mov eax, HY41_DEFAULT_PF_CHUNK
    cmp dword [rbx + Hy41Ctx.is_unified], 0
    jne .pf_ok
    mov eax, 256
.pf_ok:
    cmp eax, HY41_MAX_PF_CHUNK
    jbe .pf_cap
    mov eax, HY41_MAX_PF_CHUNK
.pf_cap:
    mov [rbx + Hy41Ctx.pf_chunk], eax
    mov eax, [r12 + Hy41InitCfg.debug_stats]
    mov [rbx + Hy41Ctx.debug_stats], eax
    mov eax, [r12 + Hy41InitCfg.pp2]
    mov [rbx + Hy41Ctx.pp2], eax
    mov eax, [r12 + Hy41InitCfg.split_layer]
    test eax, eax
    jnz .sp_ok
    mov eax, HY41_PP2_SPLIT_LAYER
.sp_ok:
    mov [rbx + Hy41Ctx.split_layer], eax

    ; 1. Allocate executable GTT arena for all kernel blobs (1 MiB, shared under --pp2)
    mov rdi, (1024 * 1024)
    mov esi, ENG_KFD_GTT_EXEC
%ifndef GFX1151
    cmp dword [rbx + Hy41Ctx.pp2], 0
    je .code_single
    call kfd_alloc_shared
    jmp .code_chk
.code_single:
%endif
    call kfd_alloc
.code_chk:
    test rax, rax
    jz .err_kfd
    mov [rbx + Hy41Ctx.code_va], rax
    add qword [rbx + Hy41Ctx.total_gpu_bytes], (1024 * 1024)

    %macro UP_KBIN 2
        mov [rbx + %1], rax
        mov rdi, rax
        lea rsi, [kb_%2]
        mov rdx, (kb_%2_end - kb_%2)
        call copy_blob
    %endmacro

    UP_KBIN Hy41Ctx.k_bf16_gemm,      bf16_gemm
    UP_KBIN Hy41Ctx.k_bf16_wmma,      bf16_wmma
    UP_KBIN Hy41Ctx.k_ihc_pre,        ihc_pre
    UP_KBIN Hy41Ctx.k_ihc_post,       ihc_post
    UP_KBIN Hy41Ctx.k_mla_prep,       mla_prep
    UP_KBIN Hy41Ctx.k_mla_absorb,     mla_absorb
    UP_KBIN Hy41Ctx.k_mla_attn,       mla_attn
    UP_KBIN Hy41Ctx.k_mla_attn_wmma,  mla_attn_wmma
    UP_KBIN Hy41Ctx.k_idx_pool,       idx_pool
    UP_KBIN Hy41Ctx.k_idx_score_topk, idx_score_topk
    UP_KBIN Hy41Ctx.k_router_top16,   router_top16
    UP_KBIN Hy41Ctx.k_engram,         engram
    UP_KBIN Hy41Ctx.k_aux,            aux
    UP_KBIN Hy41Ctx.k_dfly,           dfly
    UP_KBIN Hy41Ctx.k_embed_spec1,    embed_spec1
    UP_KBIN Hy41Ctx.k_spec1_n64_fast, spec1_n64_fast
    UP_KBIN Hy41Ctx.k_spec1_n80_fast, spec1_n80_fast
    UP_KBIN Hy41Ctx.k_spec1_n96_fast, spec1_n96_fast
    UP_KBIN Hy41Ctx.k_spec1_n64_wmma, spec1_n64_wmma
    UP_KBIN Hy41Ctx.k_spec1_n80_wmma, spec1_n80_wmma
    UP_KBIN Hy41Ctx.k_spec1_n96_wmma, spec1_n96_wmma
    UP_KBIN Hy41Ctx.k_had128_suh,     had128_suh
    UP_KBIN Hy41Ctx.k_had128_q8,      had128_q8
    UP_KBIN Hy41Ctx.k_dequant_i8,     dequant_i8
    UP_KBIN Hy41Ctx.k_wmma_i8,        wmma_i8
    UP_KBIN Hy41Ctx.k_split_reduce,   split_reduce
    UP_KBIN Hy41Ctx.k_moe_gu,         moe_gu
    UP_KBIN Hy41Ctx.k_moe_dn,         moe_dn
    UP_KBIN Hy41Ctx.k_wmma_moe_gu,    wmma_moe_gu
    UP_KBIN Hy41Ctx.k_wmma_moe_dn,    wmma_moe_dn
    UP_KBIN Hy41Ctx.k_stream_copy,    stream_copy

    ; 2. Init async copy queues (gfx1201 only) BEFORE hy41_weights_load
%ifndef GFX1151
    cmp dword [rbx + Hy41Ctx.is_unified], 0
    jne .skip_cp
    lea rdi, [rbx + Hy41Ctx.kfd_copy]
    mov rsi, [rbx + Hy41Ctx.k_stream_copy]
    call ws_kfd_copy_init
    test eax, eax
    js .err_kfd
    mov dword [rbx + Hy41Ctx.kfd_copy_active], 1

    cmp dword [rbx + Hy41Ctx.pp2], 0
    je .skip_cp
    mov edi, 1
    call kfd_set_device
    lea rdi, [rbx + Hy41Ctx.kfd_copy_c1]
    mov rsi, [rbx + Hy41Ctx.k_stream_copy]
    call ws_kfd_copy_init
    test eax, eax
    js .err_kfd
    mov dword [rbx + Hy41Ctx.kfd_copy_c1_active], 1
    xor edi, edi
    call kfd_set_device
.skip_cp:
%endif

    ; 3. Load weights, WsEngine, and Engram tables
    mov rdi, rbx
    mov rsi, r12
    call hy41_weights_load
    test eax, eax
    js .ret

    ; 4. Allocate coherent GTT handshake + karg ring (8 MiB, shared under --pp2)
    mov rdi, (8 * 1024 * 1024)
    mov esi, ENG_KFD_GTT_COH
%ifndef GFX1151
    cmp dword [rbx + Hy41Ctx.pp2], 0
    je .hs_single
    call kfd_alloc_shared
    jmp .hs_chk
.hs_single:
%endif
    call kfd_alloc
.hs_chk:
    test rax, rax
    jz .err_kfd
    mov [rbx + Hy41Ctx.gtt_hs_va], rax
    add qword [rbx + Hy41Ctx.total_gpu_bytes], (8 * 1024 * 1024)

    ; Slice coherent GTT handshake
    %macro SLICE_HS 2
        mov [rbx + %1], rax
        add rax, ((%2) + 255) & ~255
    %endmacro

    SLICE_HS Hy41Ctx.karg_ring_va,     (HY41_KARG_SLOTS * HY41_KARG_STRIDE) ; 512 KiB
    SLICE_HS Hy41Ctx.pair1_table_va,   512
    SLICE_HS Hy41Ctx.freqs_10k_va,     256
    SLICE_HS Hy41Ctx.freqs_10m_va,     256
    SLICE_HS Hy41Ctx.tok_ids_va,       (HY41_MAX_PF_CHUNK * 4)
    SLICE_HS Hy41Ctx.eng_raw_va,       (4 * HY41_MAX_PF_CHUNK * 16 * 98)
    SLICE_HS Hy41Ctx.eng_live_va,      (4 * HY41_MAX_PF_CHUNK * 4)
    SLICE_HS Hy41Ctx.topk_ids_va,      (HY41_MAX_PF_CHUNK * 16 * 4)
    SLICE_HS Hy41Ctx.topk_w_va,        (HY41_MAX_PF_CHUNK * 16 * 4)
    ; 1024-entry power-of-two strides matching k_hy41_aux mode=5 (+0x0000..+0x15100)
    SLICE_HS Hy41Ctx.gate_ptrs_va,     (1024 * 8)
    SLICE_HS Hy41Ctx.up_ptrs_va,       (1024 * 8)
    SLICE_HS Hy41Ctx.dn_ptrs_va,       (1024 * 8)
    SLICE_HS Hy41Ctx.gate_suh_ptrs_va, (1024 * 8)
    SLICE_HS Hy41Ctx.gate_svh_ptrs_va, (1024 * 8)
    SLICE_HS Hy41Ctx.up_suh_ptrs_va,   (1024 * 8)
    SLICE_HS Hy41Ctx.up_svh_ptrs_va,   (1024 * 8)
    SLICE_HS Hy41Ctx.dn_suh_ptrs_va,   (1024 * 8)
    SLICE_HS Hy41Ctx.dn_svh_ptrs_va,   (1024 * 8)
    SLICE_HS Hy41Ctx.gate_n_va,        (1024 * 4)
    SLICE_HS Hy41Ctx.up_n_va,          (1024 * 4)
    SLICE_HS Hy41Ctx.dn_n_va,          (1024 * 4)
    SLICE_HS Hy41Ctx.uniq_mask_va,     (128 * 4)
    SLICE_HS Hy41Ctx.uniq_slots_va,    (128 * 4)
    SLICE_HS Hy41Ctx.uniq_cnt_va,      (1024 * 4)
    SLICE_HS Hy41Ctx.uniq_off_va,      (1024 * 4)
    SLICE_HS Hy41Ctx.tok_list_va,      (HY41_MAX_PF_CHUNK * 16 * 4)
    SLICE_HS Hy41Ctx.slot_list_va,     (HY41_MAX_PF_CHUNK * 16 * 4)
    SLICE_HS Hy41Ctx.argmax_id_va,     64
    SLICE_HS Hy41Ctx.argmax_val_va,    64
    SLICE_HS Hy41Ctx.dfly_tok_ids_va,  64
    SLICE_HS Hy41Ctx.dfly_out_ids_va,  64

    ; Upload constant tables into coherent GTT
    mov rdi, [rbx + Hy41Ctx.pair1_table_va]
    lea rsi, [tbl_pair1_gpu]
    mov ecx, (21 * 16)
    rep movsb
    mov rdi, [rbx + Hy41Ctx.freqs_10k_va]
    lea rsi, [tbl_freqs_10k]
    mov ecx, 128
    rep movsb
    mov rdi, [rbx + Hy41Ctx.freqs_10m_va]
    lea rsi, [tbl_freqs_10m]
    mov ecx, 128
    rep movsb

    ; 5. Allocate Hy4.1 scratch buffers (Card 0 + optional Card 1 hop buffer).
    mov rdi, rbx
    xor esi, esi
    call bind_act_ptrs              ; rax = exact size
    add rax, 65535
    and rax, ~65535
    mov [rbx + Hy41Ctx.act_arena_sz], rax
    mov rdi, rax
    mov esi, ENG_KFD_VRAM
    cmp dword [rbx + Hy41Ctx.is_unified], 0
    je .act0_go
    mov esi, ENG_KFD_GTT_NC
.act0_go:
    call kfd_alloc
    test rax, rax
    jz .err_kfd
    mov [rbx + Hy41Ctx.act_arena_c0], rax
    mov [rbx + Hy41Ctx.act_c0_base], rax
    mov rcx, [rbx + Hy41Ctx.act_arena_sz]
    add [rbx + Hy41Ctx.total_gpu_bytes], rcx
    mov rdi, rbx
    mov rsi, rax
    call bind_act_ptrs

    ; 6. Allocate KV + Indexer cache arena(s)
    ; Per SWA layer: 512*(512+64)*2 = 589,824 B (600 KiB aligned)
    ; Per sparse layer: max_seq*(512+64)*2 + max_seq*128*4 + (max_seq/4)*128*4
    mov r13, [rbx + Hy41Ctx.idx]
    mov r14d, [rbx + Hy41Ctx.n_layers]
    cmp dword [rbx + Hy41Ctx.pp2], 0
    je .kv_sz0
    mov r14d, [rbx + Hy41Ctx.split_layer]
.kv_sz0:
    xor r15d, r15d                  ; kv_bytes_c0
    xor ecx, ecx
.ks0_lp:
    cmp ecx, r14d
    jae .kv_alloc0
    imul rax, rcx, Hy41Layer_size
    cmp dword [r13 + Hy41PackIndex.layers + rax + Hy41Layer.is_sparse], 0
    je .ks0_swa
    mov eax, [rbx + Hy41Ctx.max_seq]
    imul rax, rax, (1152 + 512 + 128) ; c_kv+k_pe(1152B) + tok_key(512B) + pooled(128B)
    add rax, 16383
    and rax, ~4095
    add r15, rax
    jmp .ks0_nx
.ks0_swa:
    add r15, (HY41_SWA_RING * 1152 + 8192)
.ks0_nx:
    inc ecx
    jmp .ks0_lp

.kv_alloc0:
    add r15, 65535
    and r15, ~65535
    mov rdi, r15
    mov esi, ENG_KFD_VRAM
    cmp dword [rbx + Hy41Ctx.is_unified], 0
    je .kv0_go
    mov esi, ENG_KFD_GTT_NC
.kv0_go:
    call kfd_alloc
    test rax, rax
    jz .err_kfd
    mov [rbx + Hy41Ctx.kv_arena_c0], rax
    add [rbx + Hy41Ctx.total_gpu_bytes], r15

    ; Bind Card 0 per-layer KV & indexer VAs
    mov rdx, rax
    xor ecx, ecx
.kb0_lp:
    cmp ecx, r14d
    jae .decode_kvb0
    imul rax, rcx, Hy41Layer_size
    cmp dword [r13 + Hy41PackIndex.layers + rax + Hy41Layer.is_sparse], 0
    je .kb0_swa
    mov [rbx + Hy41Ctx.c_kv_va + rcx*8], rdx
    mov eax, [rbx + Hy41Ctx.max_seq]
    shl rax, 10                     ; * 1024 (512 bf16)
    add rax, 4095
    and rax, ~4095
    add rdx, rax
    mov [rbx + Hy41Ctx.k_pe_va + rcx*8], rdx
    mov eax, [rbx + Hy41Ctx.max_seq]
    shl rax, 7                      ; * 128 (64 bf16)
    add rax, 4095
    and rax, ~4095
    add rdx, rax
    mov [rbx + Hy41Ctx.idx_tok_keys_va + rcx*8], rdx
    mov eax, [rbx + Hy41Ctx.max_seq]
    shl rax, 9                      ; * 512 (128 f32)
    add rax, 4095
    and rax, ~4095
    add rdx, rax
    mov [rbx + Hy41Ctx.idx_pooled_va + rcx*8], rdx
    mov eax, [rbx + Hy41Ctx.max_seq]
    shl rax, 7                      ; (max_seq/4) * 512 = max_seq * 128
    add rax, 4095
    and rax, ~4095
    add rdx, rax
    jmp .kb0_nx
.kb0_swa:
    mov [rbx + Hy41Ctx.c_kv_va + rcx*8], rdx
    add rdx, (HY41_SWA_RING * 1024)
    mov [rbx + Hy41Ctx.k_pe_va + rcx*8], rdx
    add rdx, (HY41_SWA_RING * 128 + 4096)
.kb0_nx:
    inc ecx
    jmp .kb0_lp

.decode_kvb0:
    ; Decode Card 0 layers' kv_b_proj -> BF16
    xor ebp, ebp
.dk0_lp:
    cmp ebp, r14d
    jae .dk0_sync
    mov rdi, rbx
    imul rax, rbp, Hy41Layer_size
    lea rsi, [r13 + Hy41PackIndex.layers + rax]
    call decode_layer_kvb
    inc ebp
    jmp .dk0_lp
.dk0_sync:
    ; Decode DFly2.1 5 layers' kv_b_proj -> BF16 if DFly active
    cmp dword [rbx + Hy41Ctx.dfly_active], 0
    je .dk0_do_sync
    xor ebp, ebp
.dk_df_lp:
    cmp ebp, HY41_DFLY_LAYERS
    jae .dk0_do_sync
    imul rax, rbp, Hy41DflyLayer_size
    lea r15, [r13 + Hy41PackIndex.dfly + Hy41DflyIndex.layers + rax]
    mov rdi, rbx
    lea rsi, [r15 + Hy41DflyLayer.kv_b_proj]
    mov rdx, [r15 + Hy41DflyLayer.kv_b_bf16_va]
    mov ecx, HY41_SPARSE_HEADS
    call decode_kvb_stq
    inc ebp
    jmp .dk_df_lp
.dk0_do_sync:
    call kfd_sync
    test rax, rax
    js kfd_batch_abort

    ; --- Optional Card 1 arenas + kv_b decode when pp2 == 1 ---
    cmp dword [rbx + Hy41Ctx.pp2], 0
    je .alloc_hist
%ifndef GFX1151
    ; Shared hop buffer for x_hc (24 MiB for B <= 512)
    mov rdi, (HY41_MAX_PF_CHUNK * 4 * 3072 * 4)
    mov esi, ENG_KFD_GTT_COH
    call kfd_alloc_shared
    test rax, rax
    jz .err_kfd
    mov [rbx + Hy41Ctx.hop_x_hc_va], rax
    add qword [rbx + Hy41Ctx.total_gpu_bytes], (HY41_MAX_PF_CHUNK * 4 * 3072 * 4)

    mov edi, 1
    call kfd_set_device
    mov rdi, [rbx + Hy41Ctx.act_arena_sz]
    mov esi, ENG_KFD_VRAM
    call kfd_alloc
    test rax, rax
    jz .err_kfd
    mov [rbx + Hy41Ctx.act_arena_c1], rax
    mov [rbx + Hy41Ctx.act_c1_base], rax
    mov rcx, [rbx + Hy41Ctx.act_arena_sz]
    add [rbx + Hy41Ctx.total_gpu_bytes], rcx
    mov rdi, rbx
    mov rsi, rax
    call bind_act_ptrs

    xor r15d, r15d
    mov ecx, r14d
.ks1_lp:
    cmp ecx, [rbx + Hy41Ctx.n_layers]
    jae .kv_alloc1
    imul rax, rcx, Hy41Layer_size
    cmp dword [r13 + Hy41PackIndex.layers + rax + Hy41Layer.is_sparse], 0
    je .ks1_swa
    mov eax, [rbx + Hy41Ctx.max_seq]
    imul rax, rax, (1152 + 512 + 128)
    add rax, 16383
    and rax, ~4095
    add r15, rax
    jmp .ks1_nx
.ks1_swa:
    add r15, (HY41_SWA_RING * 1152 + 8192)
.ks1_nx:
    inc ecx
    jmp .ks1_lp
.kv_alloc1:
    add r15, 65535
    and r15, ~65535
    mov rdi, r15
    mov esi, ENG_KFD_VRAM
    call kfd_alloc
    test rax, rax
    jz .err_kfd
    mov [rbx + Hy41Ctx.kv_arena_c1], rax
    add [rbx + Hy41Ctx.total_gpu_bytes], r15

    mov rdx, rax
    mov ecx, r14d
.kb1_lp:
    cmp ecx, [rbx + Hy41Ctx.n_layers]
    jae .dk1_go
    imul rax, rcx, Hy41Layer_size
    cmp dword [r13 + Hy41PackIndex.layers + rax + Hy41Layer.is_sparse], 0
    je .kb1_swa
    mov [rbx + Hy41Ctx.c_kv_va + rcx*8], rdx
    mov eax, [rbx + Hy41Ctx.max_seq]
    shl rax, 10
    add rax, 4095
    and rax, ~4095
    add rdx, rax
    mov [rbx + Hy41Ctx.k_pe_va + rcx*8], rdx
    mov eax, [rbx + Hy41Ctx.max_seq]
    shl rax, 7
    add rax, 4095
    and rax, ~4095
    add rdx, rax
    mov [rbx + Hy41Ctx.idx_tok_keys_va + rcx*8], rdx
    mov eax, [rbx + Hy41Ctx.max_seq]
    shl rax, 9
    add rax, 4095
    and rax, ~4095
    add rdx, rax
    mov [rbx + Hy41Ctx.idx_pooled_va + rcx*8], rdx
    mov eax, [rbx + Hy41Ctx.max_seq]
    shl rax, 7
    add rax, 4095
    and rax, ~4095
    add rdx, rax
    jmp .kb1_nx
.kb1_swa:
    mov [rbx + Hy41Ctx.c_kv_va + rcx*8], rdx
    add rdx, (HY41_SWA_RING * 1024)
    mov [rbx + Hy41Ctx.k_pe_va + rcx*8], rdx
    add rdx, (HY41_SWA_RING * 128 + 4096)
.kb1_nx:
    inc ecx
    jmp .kb1_lp

.dk1_go:
    mov ebp, r14d
.dk1_lp:
    cmp ebp, [rbx + Hy41Ctx.n_layers]
    jae .dk1_sync
    mov rdi, rbx
    imul rax, rbp, Hy41Layer_size
    lea rsi, [r13 + Hy41PackIndex.layers + rax]
    call decode_layer_kvb
    inc ebp
    jmp .dk1_lp
.dk1_sync:
    call kfd_sync
    test rax, rax
    js kfd_batch_abort
    xor edi, edi
    call kfd_set_device
    mov rdi, rbx
    mov rsi, [rbx + Hy41Ctx.act_c0_base]
    call bind_act_ptrs
%endif

.alloc_hist:
    ; Host token history buffer u32[max_seq]
    mov esi, [rbx + Hy41Ctx.max_seq]
    shl rsi, 2
    add rsi, 4095
    and rsi, ~4095
    mov [rbx + Hy41Ctx.hist_buf_sz], rsi
    xor edi, edi
    mov edx, HY41_PROT_READ | HY41_PROT_WRITE
    mov r10d, HY41_MAP_PRIVATE | HY41_MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, HY41_SYS_mmap
    syscall
    test rax, rax
    js .err_mmap
    mov [rbx + Hy41Ctx.hist_buf], rax

    xor eax, eax
    jmp .ret

.err_mmap:
    mov eax, HY41_ERR_MMAP
    jmp .ret
.err_kfd:
    mov eax, HY41_ERR_KFD
.ret:
    add rsp, 24
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; void hy41_ctx_fini(Hy41Ctx *ctx [rdi])
; ============================================================================
hy41_ctx_fini:
    push rbx
    mov rbx, rdi
    call hy41_weights_unload
%ifndef GFX1151
    cmp dword [rbx + Hy41Ctx.kfd_copy_active], 0
    je .no_cp0
    lea rdi, [rbx + Hy41Ctx.kfd_copy]
    call ws_kfd_copy_fini
    mov dword [rbx + Hy41Ctx.kfd_copy_active], 0
.no_cp0:
    cmp dword [rbx + Hy41Ctx.kfd_copy_c1_active], 0
    je .no_cp1
    mov edi, 1
    call kfd_set_device
    lea rdi, [rbx + Hy41Ctx.kfd_copy_c1]
    call ws_kfd_copy_fini
    mov dword [rbx + Hy41Ctx.kfd_copy_c1_active], 0
    xor edi, edi
    call kfd_set_device
.no_cp1:
%endif
    mov rdi, [rbx + Hy41Ctx.hist_buf]
    test rdi, rdi
    jz .done
    mov rsi, [rbx + Hy41Ctx.hist_buf_sz]
    mov eax, HY41_SYS_munmap
    syscall
    mov qword [rbx + Hy41Ctx.hist_buf], 0
.done:
    pop rbx
    ret

; ============================================================================
; i32 hy41_step_batch(Hy41Ctx *ctx [rdi], const u32 *tok_ids [rsi],
;                     u32 B [edx], u32 pos0 [ecx], u32 want_logits [r8d])
; Unified forward step for decode (B=1) and batched prefill (1 <= B <= 64).
; Returns next greedy token ID if want_logits .= 0, else 0, or <0 on error.
; ============================================================================
hy41_step_batch:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 56
    ; Locals:
    ;   [rsp+0]  = B (u32)
    ;   [rsp+4]  = pos0 (u32)
    ;   [rsp+8]  = want_logits (u32)
    ;   [rsp+12] = layer L (u32)
    ;   [rsp+16] = tok_ids ptr
    ;   [rsp+24] = idx ptr
    ;   [rsp+32] = n_uniq (u32)
    ;   [rsp+36] = use_sparse_sel (u32)
    mov rbx, rdi                    ; ctx
    mov [rsp + 16], rsi             ; tok_ids
    mov [rsp + 0], edx              ; B
    mov [rsp + 4], ecx              ; pos0
    mov [rsp + 8], r8d              ; want_logits
    mov rax, [rbx + Hy41Ctx.idx]
    mov [rsp + 24], rax

    ; Validate bounds: 1 <= B <= 64, pos0 + B <= max_seq
    test edx, edx
    jz .err_param
    cmp edx, HY41_MAX_PF_CHUNK
    ja .err_param
    lea eax, [ecx + edx]
    cmp eax, [rbx + Hy41Ctx.max_seq]
    ja .err_seq

    ; Copy tok_ids -> coherent GTT tok_ids_va AND append to hist_buf[pos0..pos0+B-1]
    mov rdi, [rbx + Hy41Ctx.tok_ids_va]
    mov r9, [rbx + Hy41Ctx.hist_buf]
    mov eax, ecx
    lea r9, [r9 + rax*4]
    xor r10d, r10d
.cp_tok:
    cmp r10d, edx
    jae .dev0
    mov eax, [rsi + r10*4]
    mov [rdi + r10*4], eax
    mov [r9 + r10*4], eax
    inc r10d
    jmp .cp_tok

.dev0:
%ifndef GFX1151
    cmp dword [rbx + Hy41Ctx.pp2], 0
    je .embed_go
    xor edi, edi
    call kfd_set_device
    mov rdi, rbx
    mov rsi, [rbx + Hy41Ctx.act_c0_base]
    call bind_act_ptrs
.embed_go:
%endif

    ; --- 1. SPEC1 Embedding Gather + 4-stream iHC replication ---
    cmp dword [g_hy41_prof + Hy41Prof.enabled], 0
    je .prof_cnt_done
    cmp dword [rsp + 0], 1
    je .prof_cnt_dec
    inc dword [g_hy41_prof + Hy41Prof.pf_calls]
    jmp .prof_cnt_done
.prof_cnt_dec:
    inc dword [g_hy41_prof + Hy41Prof.dec_calls]
.prof_cnt_done:
    PROF_MARK
    mov r12, [rsp + 24]             ; idx
    lea r13, [r12 + Hy41PackIndex.embed_tokens]
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.x_hc_va]
    mov [rax + 0x00], rcx           ; out_f32 [B, 4, 3072]
    mov rcx, [rbx + Hy41Ctx.tok_ids_va]
    mov [rax + 0x08], rcx           ; tok_ids
    mov rcx, [r13 + Hy41StqLin.trellis_va]
    mov [rax + 0x10], rcx
    mov rcx, [r13 + Hy41StqLin.suh_va]
    mov [rax + 0x18], rcx
    mov rcx, [r13 + Hy41StqLin.svh_va]
    mov [rax + 0x20], rcx
    mov dword [rax + 0x28], HY41_HIDDEN ; D = 3072
    mov dword [rax + 0x2C], HY41_VOCAB  ; V = 120832
    mov ecx, [rsp + 0]
    mov [rax + 0x30], ecx           ; B
    mov dword [rax + 0x34], HY41_HC_STREAMS ; hc_mult = 4
    movzx edx, word [r13 + Hy41StqLin.rate_n]
    mov [rax + 0x38], edx           ; n (80 or 96)
    mov r8d, HY41_SPEC1_N80_MULT
    mov r9d, HY41_SPEC1_N80_MASK
    cmp edx, 96
    jne .em_mm
    mov r8d, HY41_SPEC1_N96_MULT
    mov r9d, HY41_SPEC1_N96_MASK
.em_mm:
    mov [rax + 0x3C], r8d           ; mult
    mov [rax + 0x40], r9d           ; mask
    mov dword [rax + 0x44], HY41_SPEC1_WIN_MASK
    movzx edx, word [r13 + Hy41StqLin.tile_order]
    mov [rax + 0x48], edx           ; tile_order
    mov dword [rax + 0x4C], 0       ; out_tok_stride default
    mov qword [rax + 0x50], 0

    ; grid_x = B * (D / 128) * 256 = B * 6144 (block_x = 256, lds = 512)
    mov edx, [rsp + 0]
    imul edx, edx, (HY41_HIDDEN / 128) * 256
    mov rdi, [rbx + Hy41Ctx.k_embed_spec1]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 512
    mov r9d, 1
    call kfd_enqueue
    PROF_ACC HY41_P_EMBED, 1

    ; --- 1b. Upfront Host Engram Hash + SSD/Cache Read for ALL 4 Modules ---
    ; Hash depends only on input token history, so batch all 4 modules BEFORE Layer 0.
    ; This keeps the entire 42-layer GPU command stream uninterrupted on resident Halo.
    cmp dword [rbx + Hy41Ctx.engram_active_mask], 0
    je .eng_pre_done
    PROF_MARK
    xor ebp, ebp                    ; slot = 0..3
.eng_pre_lp:
    cmp ebp, 4
    jae .eng_pre_acc
    mov eax, 1
    mov ecx, ebp
    shl eax, cl
    test [rbx + Hy41Ctx.engram_active_mask], eax
    jz .eng_pre_nx
    ; live_va = eng_live_va + slot * (HY41_MAX_PF_CHUNK * 4)
    imul r14, rbp, (HY41_MAX_PF_CHUNK * 4)
    add r14, [rbx + Hy41Ctx.eng_live_va]
    sub rsp, 32
    mov [rsp + 0], ebp              ; mod_idx
    lea rax, [rbx + Hy41Ctx.eng_row_ids]
    mov [rsp + 8], rax
    mov [rsp + 16], r14
    lea rdi, [rbx + Hy41Ctx.engram_hash]
    mov rsi, [rbx + Hy41Ctx.engram_lookup]
    mov rdx, [rbx + Hy41Ctx.hist_buf]
    mov ecx, [rsp + 32 + 4]         ; hist_len = pos0
    mov r8, [rsp + 32 + 16]         ; toks
    mov r9d, [rsp + 32 + 0]         ; B
    call hy41_engram_hash_batch
    add rsp, 32

    ; raw_va = eng_raw_va + slot * (HY41_MAX_PF_CHUNK * 16 * 98)
    imul rcx, rbp, (HY41_MAX_PF_CHUNK * 16 * 98)
    add rcx, [rbx + Hy41Ctx.eng_raw_va]
    imul rax, rbp, Hy41EngramTable_size
    lea rdi, [rbx + Hy41Ctx.engram_tables + rax]
    lea rsi, [rbx + Hy41Ctx.eng_row_ids]
    mov edx, [rsp + 0]
    shl edx, 4                      ; B * 16
    call hy41_engram_table_read_rows
    test eax, eax
    js .ret
.eng_pre_nx:
    inc ebp
    jmp .eng_pre_lp
.eng_pre_acc:
    PROF_ACC HY41_P_ENG_IO, 0
.eng_pre_done:

    ; --- 2. Layer Loop L = 0 .. n_layers - 1 ---
    mov dword [rsp + 12], 0
.layer_lp:
    mov eax, [rsp + 12]
    cmp eax, [rbx + Hy41Ctx.n_layers]
    jae .final_head

    ; Optional --pp2 Layer-21 cross-card hop
%ifndef GFX1151
    cmp dword [rbx + Hy41Ctx.pp2], 0
    je .no_hop
    cmp eax, [rbx + Hy41Ctx.split_layer]
    jne .no_hop
    ; Copy x_hc_va -> hop_x_hc_va on Card 0 via WsCopyJob at karg+32
    mov rdi, rbx
    call alloc_karg
    lea rcx, [rax + 32]
    mov [rax + 0x00], rcx           ; jobs_ptr
    mov dword [rax + 0x08], 1       ; n_jobs = 1
    mov dword [rax + 0x0C], 6       ; wgs_shift = 6 (64 WGs)
    mov rcx, [rbx + Hy41Ctx.x_hc_va]
    mov [rax + 32 + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.hop_x_hc_va]
    mov [rax + 32 + 0x08], rcx
    mov edx, [rsp + 0]
    imul edx, edx, (4 * 3072 / 4)   ; n_vec4 = B * 4 * 3072 * 4 / 16
    mov [rax + 32 + 0x10], edx
    mov rdi, [rbx + Hy41Ctx.k_stream_copy]
    mov rsi, rax
    mov edx, (64 * 256)
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue
    call kfd_sync
    test rax, rax
    js kfd_batch_abort

    mov edi, 1
    call kfd_set_device
    mov rdi, rbx
    mov rsi, [rbx + Hy41Ctx.act_c1_base]
    call bind_act_ptrs

    mov rdi, rbx
    call alloc_karg
    lea rcx, [rax + 32]
    mov [rax + 0x00], rcx
    mov dword [rax + 0x08], 1
    mov dword [rax + 0x0C], 6
    mov rcx, [rbx + Hy41Ctx.hop_x_hc_va]
    mov [rax + 32 + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.x_hc_va]
    mov [rax + 32 + 0x08], rcx
    mov edx, [rsp + 0]
    imul edx, edx, (4 * 3072 / 4)
    mov [rax + 32 + 0x10], edx
    mov rdi, [rbx + Hy41Ctx.k_stream_copy]
    mov rsi, rax
    mov edx, (64 * 256)
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue
.no_hop:
%endif

    mov rdi, rbx
    mov esi, [rsp + 12]             ; L
    mov edx, [rsp + 0]              ; B
    mov ecx, [rsp + 4]              ; pos0
    mov r8d, [rsp + 8]              ; want_logits
    call hy41_run_one_layer
    test eax, eax
    js .ret
    inc dword [rsp + 12]
    jmp .layer_lp

.final_head:
    mov rdi, rbx
    mov esi, [rsp + 0]              ; B
    mov edx, [rsp + 8]              ; want_logits
    mov ecx, [rsp + 0]              ; prof_b = B
    call hy41_run_final_head
    jmp .ret

.err_param:
    mov eax, HY41_ERR_PARAM
    jmp .ret
.err_seq:
    mov eax, HY41_ERR_SEQ
.ret:
    add rsp, 56
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; Internal: hy41_sync_or_abort() - synchronous GPU barrier with fatal check
; ============================================================================
hy41_sync_or_abort:
    sub rsp, 8
    call kfd_sync
    test rax, rax
    js kfd_batch_abort
    add rsp, 8
    ret

; ============================================================================
; Internal: hy41_run_one_layer(Hy41Ctx *ctx [rdi], u32 L [esi], u32 B [edx],
;                              u32 pos0 [ecx], u32 want_logits [r8d]) -> i32
; Executes one Hy4.1 layer (Engram GPU + iHC + Hybrid Gated MLA + Indexer +
; L0 Dense SwiGLU / L1..41 Latent MoE) on ctx->x_hc_va[0..B-1].
; ============================================================================
hy41_run_one_layer:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 56
    ; Locals (identical offsets to hy41_step_batch for PROF_ACC):
    ;   [rsp+0]  = B (u32)
    ;   [rsp+4]  = pos0 (u32)
    ;   [rsp+8]  = want_logits (u32)
    ;   [rsp+12] = layer L (u32)
    ;   [rsp+24] = idx ptr
    ;   [rsp+32] = n_uniq (u32)
    ;   [rsp+36] = use_sparse_sel (u32)
    mov rbx, rdi                    ; ctx
    mov [rsp + 12], esi             ; L
    mov [rsp + 0], edx              ; B
    mov [rsp + 4], ecx              ; pos0
    mov [rsp + 8], r8d              ; want_logits
    mov rax, [rbx + Hy41Ctx.idx]
    mov [rsp + 24], rax

    ; r13 = &idx->layers[L]
    mov eax, [rsp + 12]
    imul rax, rax, Hy41Layer_size
    mov r12, [rsp + 24]
    lea r13, [r12 + Hy41PackIndex.layers + rax]

    ; --- 2a. Engram module (at L in {1, 11, 21, 31}) ---
    mov r14d, [r13 + Hy41Layer.engram_slot]
    test r14d, r14d
    js .after_engram
    mov eax, 1
    mov ecx, r14d
    shl eax, cl
    test [rbx + Hy41Ctx.engram_active_mask], eax
    jz .after_engram

    ; r15 = &idx->engram[slot] (host hash + SSD read already done upfront before L0)
    PROF_MARK
    imul rax, r14, Hy41EngramLayerW_size
    lea r15, [r12 + Hy41PackIndex.engram + rax]

    ; GPU: k_hy41_engram(mode=0) -> eng_u_va[B, 1536]
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.eng_u_va]
    mov [rax + 0x00], rcx
    imul rcx, r14, (HY41_MAX_PF_CHUNK * 16 * 98)
    add rcx, [rbx + Hy41Ctx.eng_raw_va]
    mov [rax + 0x08], rcx
    mov rcx, [r15 + Hy41EngramLayerW.head_norms_va]
    mov [rax + 0x10], rcx
    mov ecx, [rsp + 0]
    mov [rax + 0x40], ecx           ; B
    mov dword [rax + 0x44], 0       ; mode 0
    mov edx, ecx
    shl edx, 9                      ; B * 16 * 32
    mov rdi, [rbx + Hy41Ctx.k_engram]
    mov rsi, rax
    mov ecx, 32
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; GPU: value_proj(eng_u) + value_b -> eng_v_va[B, 3072] (bar=1 after mode=0)
    sub rsp, 32
    mov dword [rsp + 0], HY41_HIDDEN
    mov dword [rsp + 8], HY41_ENGRAM_U_DIM
    mov dword [rsp + 16], 0         ; bf16 W + bf16 bias, bar=1
    mov rdi, rbx
    mov rsi, [rbx + Hy41Ctx.eng_v_va]
    mov rdx, [rbx + Hy41Ctx.eng_u_va]
    mov rcx, [r15 + Hy41EngramLayerW.value_w + Hy41DenseRef.gpu_va]
    mov r8,  [r15 + Hy41EngramLayerW.value_b + Hy41DenseRef.gpu_va]
    mov r9d, [rsp + 32 + 0]
    call enqueue_bf16_gemm
    add rsp, 32

    ; GPU: 4 x key_projs[c](eng_u) + key_b[c] -> eng_keys_va[c, B, 3072] (bar=0, parallel.)
    xor ebp, ebp                    ; c = 0..3
.ek_g_lp:
    cmp ebp, 4
    jae .ek_apply
    imul rax, rbp, Hy41DenseRef_size
    mov ecx, [rsp + 0]
    imul rcx, rcx, (HY41_HIDDEN * 4)
    imul rcx, rbp
    add rcx, [rbx + Hy41Ctx.eng_keys_va]
    sub rsp, 32
    mov dword [rsp + 0], HY41_HIDDEN
    mov dword [rsp + 8], HY41_ENGRAM_U_DIM
    mov dword [rsp + 16], 0x100     ; bf16 W + bias, bar=0 (overlapped with value_proj.)
    mov rdi, rbx
    mov rsi, rcx                    ; dst = eng_keys[c]
    mov rdx, [rbx + Hy41Ctx.eng_u_va]
    mov rcx, [r15 + Hy41EngramLayerW.key_w + rax + Hy41DenseRef.gpu_va]
    mov r8,  [r15 + Hy41EngramLayerW.key_b + rax + Hy41DenseRef.gpu_va]
    mov r9d, [rsp + 32 + 0]
    call enqueue_bf16_gemm
    add rsp, 32
    inc ebp
    jmp .ek_g_lp

.ek_apply:
    ; GPU: k_hy41_engram(mode=1) -> updates x_hc_va in-place.
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.x_hc_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.eng_v_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.eng_keys_va]
    mov [rax + 0x10], rcx
    mov rcx, [r15 + Hy41EngramLayerW.gamma + Hy41DenseRef.gpu_va]
    mov [rax + 0x18], rcx
    mov rcx, [r15 + Hy41EngramLayerW.norm_key_va]
    mov [rax + 0x20], rcx
    mov rcx, [r15 + Hy41EngramLayerW.norm_query_va]
    mov [rax + 0x28], rcx
    mov rcx, [r15 + Hy41EngramLayerW.scales_va]
    mov [rax + 0x30], rcx
    imul rcx, r14, (HY41_MAX_PF_CHUNK * 4)
    add rcx, [rbx + Hy41Ctx.eng_live_va]
    mov [rax + 0x38], rcx
    mov ecx, [rsp + 0]
    mov [rax + 0x40], ecx
    mov dword [rax + 0x44], 1       ; mode 1
    mov edx, ecx
    shl edx, 8                      ; B * 256
    mov rdi, [rbx + Hy41Ctx.k_engram]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 64
    mov r9d, 1
    call kfd_enqueue
    PROF_ACC HY41_P_ENG_GPU, 1

.after_engram:
    ; --- 2b. Attention iHC Pre-Mix + Collapse + input_layernorm ---
    PROF_MARK
    cmp dword [rsp + 0], 1
    jne .ihc_a_single
    ; B == 1 parallel 2-pass iHC pre (32 WGs pass1 -> 1 WG pass2)
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.split_buf_va]
    mov [rax + 0x00], rcx           ; part_buf
    mov rcx, [rbx + Hy41Ctx.hc_post_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.x_hc_va]
    mov [rax + 0x10], rcx
    mov rcx, [r13 + Hy41Layer.hc_attn_fn + Hy41DenseRef.gpu_va]
    mov [rax + 0x18], rcx
    mov rcx, [r13 + Hy41Layer.hc_attn_base + Hy41DenseRef.gpu_va]
    mov [rax + 0x20], rcx
    mov rcx, [r13 + Hy41Layer.hc_attn_scale + Hy41DenseRef.gpu_va]
    mov [rax + 0x28], rcx
    mov rcx, [r13 + Hy41Layer.input_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x30], rcx
    mov dword [rax + 0x38], 1
    mov dword [rax + 0x3C], 2       ; mode=1, is_head=0
    mov rdi, [rbx + Hy41Ctx.k_ihc_pre]
    mov rsi, rax
    mov edx, (32 * 256)
    mov ecx, 256
    mov r8d, 512
    mov r9d, 1
    call kfd_enqueue

    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.h_norm_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.hc_post_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.x_hc_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Hy41Ctx.split_buf_va]
    mov [rax + 0x18], rcx           ; part_buf
    mov rcx, [r13 + Hy41Layer.hc_attn_base + Hy41DenseRef.gpu_va]
    mov [rax + 0x20], rcx
    mov rcx, [r13 + Hy41Layer.hc_attn_scale + Hy41DenseRef.gpu_va]
    mov [rax + 0x28], rcx
    mov rcx, [r13 + Hy41Layer.input_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x30], rcx
    mov dword [rax + 0x38], 1
    mov dword [rax + 0x3C], 4       ; mode=2, is_head=0
    mov rdi, [rbx + Hy41Ctx.k_ihc_pre]
    mov rsi, rax
    mov edx, 256
    mov ecx, 256
    mov r8d, 512
    mov r9d, 1
    call kfd_enqueue
    jmp .ihc_a_done
.ihc_a_single:
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.h_norm_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.hc_post_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.x_hc_va]
    mov [rax + 0x10], rcx
    mov rcx, [r13 + Hy41Layer.hc_attn_fn + Hy41DenseRef.gpu_va]
    mov [rax + 0x18], rcx
    mov rcx, [r13 + Hy41Layer.hc_attn_base + Hy41DenseRef.gpu_va]
    mov [rax + 0x20], rcx
    mov rcx, [r13 + Hy41Layer.hc_attn_scale + Hy41DenseRef.gpu_va]
    mov [rax + 0x28], rcx
    mov rcx, [r13 + Hy41Layer.input_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x30], rcx
    mov ecx, [rsp + 0]
    mov [rax + 0x38], ecx
    mov dword [rax + 0x3C], 0       ; is_head = 0
    mov edx, ecx
    shl edx, 8                      ; B * 256
    mov rdi, [rbx + Hy41Ctx.k_ihc_pre]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 512
    mov r9d, 1
    call kfd_enqueue
.ihc_a_done:
    PROF_ACC HY41_P_IHC, 1

    ; --- 2c. Hybrid Gated MLA ---
    ; q_a = q_a_proj(h_norm)
    mov rdi, rbx
    lea rsi, [r13 + Hy41Layer.q_a_proj]
    mov rdx, [rbx + Hy41Ctx.h_norm_va]
    mov rcx, [rbx + Hy41Ctx.q_a_va]
    mov r8d, [rsp + 0]
    call enqueue_stq_lin

    ; q_resid = RMSNorm(q_a, q_a_norm, 1e-5)
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.q_resid_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.q_a_va]
    mov [rax + 0x08], rcx
    mov rcx, [r13 + Hy41Layer.q_a_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x10], rcx
    mov ecx, [rsp + 0]
    mov [rax + 0x28], ecx
    mov dword [rax + 0x34], 0       ; mode 0 = q_a_norm
    mov edx, ecx
    shl edx, 8
    mov rdi, [rbx + Hy41Ctx.k_mla_prep]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 64
    mov r9d, 1
    call kfd_enqueue

    ; q_full = q_b_proj(q_resid)
    mov rdi, rbx
    lea rsi, [r13 + Hy41Layer.q_b_proj]
    mov rdx, [rbx + Hy41Ctx.q_resid_va]
    mov rcx, [rbx + Hy41Ctx.q_full_va]
    mov r8d, [rsp + 0]
    call enqueue_stq_lin
    PROF_ACC HY41_P_MLA_STQ, 1

    ; kv_a = bf16_gemm(h_norm, kv_a_proj) [B, 576]
    sub rsp, 32
    mov dword [rsp + 0], 576
    mov dword [rsp + 8], HY41_HIDDEN
    mov dword [rsp + 16], 0
    mov rdi, rbx
    mov rsi, [rbx + Hy41Ctx.kv_a_va]
    mov rdx, [rbx + Hy41Ctx.h_norm_va]
    mov rcx, [r13 + Hy41Layer.kv_a_proj + Hy41DenseRef.gpu_va]
    xor r8d, r8d                    ; no bias
    mov r9d, [rsp + 32 + 0]
    call enqueue_bf16_gemm
    add rsp, 32
    PROF_ACC HY41_P_MLA_KVA, 1

    ; kv_norm_rope_store -> c_kv_va[L], k_pe_va[L]
    mov r14d, [rsp + 12]            ; L
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.c_kv_va + r14*8]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.k_pe_va + r14*8]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.kv_a_va]
    mov [rax + 0x10], rcx
    mov rcx, [r13 + Hy41Layer.kv_a_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x18], rcx
    mov rcx, [rbx + Hy41Ctx.freqs_10k_va]
    mov edx, HY41_SWA_RING
    cmp dword [r13 + Hy41Layer.is_sparse], 0
    je .kv_fr_ok
    mov rcx, [rbx + Hy41Ctx.freqs_10m_va]
    xor edx, edx                    ; win = 0 for sparse
.kv_fr_ok:
    mov [rax + 0x20], rcx           ; inv_freqs
    mov ecx, [rsp + 0]
    mov [rax + 0x28], ecx           ; B
    mov r8d, [rsp + 4]
    mov [rax + 0x2C], r8d           ; p0
    mov [rax + 0x30], edx           ; win
    mov dword [rax + 0x34], 1       ; mode 1 = kv_norm_rope_store
    mov edx, ecx
    shl edx, 8
    mov rdi, [rbx + Hy41Ctx.k_mla_prep]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 64
    mov r9d, 1
    call kfd_enqueue

    ; q_rope (in-place on q_full trailing 64 dims)
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.q_full_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.freqs_10k_va]
    cmp dword [r13 + Hy41Layer.is_sparse], 0
    je .qr_fr_ok
    mov rcx, [rbx + Hy41Ctx.freqs_10m_va]
.qr_fr_ok:
    mov [rax + 0x08], rcx
    mov ecx, [rsp + 0]
    mov [rax + 0x28], ecx
    mov r8d, [rsp + 4]
    mov [rax + 0x2C], r8d
    mov r9d, [r13 + Hy41Layer.log2_heads]
    mov [rax + 0x30], r9d
    mov dword [rax + 0x34], 2       ; mode 2 = q_rope
    mov edx, ecx
    imul edx, [r13 + Hy41Layer.n_heads]
    shl edx, 5                      ; B * H * 32
    mov rdi, [rbx + Hy41Ctx.k_mla_prep]
    mov rsi, rax
    mov ecx, 32
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue
    PROF_ACC HY41_P_MLA_STQ, 1

    ; q_absorb: q_nope @ W_k -> q_lat_va (BF16 WMMA when B > 8, coalesced FP32 Wave32 when B <= 8)
    cmp dword [rsp + 0], 8
    ja .qa_wmma
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.q_lat_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.q_full_va]
    mov [rax + 0x08], rcx
    mov rcx, [r13 + Hy41Layer.kv_b_bf16_va]
    mov [rax + 0x10], rcx
    mov ecx, [rsp + 0]
    mov [rax + 0x20], ecx           ; B (1..8)
    mov edx, [r13 + Hy41Layer.n_heads]
    mov [rax + 0x24], edx
    mov r8d, [r13 + Hy41Layer.log2_heads]
    mov [rax + 0x28], r8d
    mov dword [rax + 0x2C], 0       ; mode 0 = q_absorb (W_k^T coalesced)
    imul edx, ecx
    shl edx, 14                     ; B * H * 512 * 32
    mov rdi, [rbx + Hy41Ctx.k_mla_absorb]
    mov rsi, rax
    mov ecx, 32
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue
    jmp .qa_done
.qa_wmma:
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.q_lat_va]
    mov [rax + 0x00], rcx           ; y_ptr
    mov rcx, [rbx + Hy41Ctx.q_full_va]
    mov [rax + 0x08], rcx           ; x_ptr
    mov rcx, [r13 + Hy41Layer.kv_b_bf16_va]
    mov [rax + 0x10], rcx           ; w_ptr = W_k^T[H, 512, 192]
    mov qword [rax + 0x18], 0       ; bias = 0
    mov qword [rax + 0x20], 0       ; gate = 0
    mov ecx, [rsp + 0]
    mov [rax + 0x28], ecx           ; M = B
    mov dword [rax + 0x2C], 512     ; N = 512
    mov dword [rax + 0x30], 192     ; K = 192
    mov edx, [r13 + Hy41Layer.n_heads]
    mov [rax + 0x34], edx           ; G = H
    mov r8d, edx
    shl r8d, 10                     ; H * 256 * 4 = x_row_stride
    mov [rax + 0x38], r8d
    mov dword [rax + 0x3C], 1024    ; 256 * 4 = x_grp_stride
    shl r8d, 1                      ; H * 512 * 4 = y_row_stride
    mov [rax + 0x40], r8d
    mov dword [rax + 0x44], 2048    ; 512 * 4 = y_grp_stride
    mov dword [rax + 0x48], 458752  ; 448 * 512 * 2 = w_grp_stride
    mov dword [rax + 0x4C], 0
    mov qword [rax + 0x50], 0
    mov qword [rax + 0x58], 0
    ; grid_x = H * ceil(B/32) * (512/64) * 128 = H * ceil(B/32) * 1024
    add ecx, 31
    shr ecx, 5
    imul edx, ecx
    shl edx, 10
    mov rdi, [rbx + Hy41Ctx.k_bf16_wmma]
    mov rsi, rax
    mov ecx, 128
    mov r8d, 7680
    mov r9d, 1
    call kfd_enqueue
.qa_done:
    PROF_ACC HY41_P_MLA_ABSORB, 1

    ; --- Compressed Indexer (sparse layers only) ---
    mov dword [rsp + 36], 0         ; use_sparse_sel = 0
    cmp dword [r13 + Hy41Layer.is_sparse], 0
    je .do_mla_attn

    ; 1. token_key_raw = bf16_gemm(h_norm, idx_tok_key) [B, 128]
    sub rsp, 32
    mov dword [rsp + 0], HY41_IDX_DIM
    mov dword [rsp + 8], HY41_HIDDEN
    mov dword [rsp + 16], 0
    mov rdi, rbx
    mov rsi, [rbx + Hy41Ctx.idx_raw_k_va]
    mov rdx, [rbx + Hy41Ctx.h_norm_va]
    mov rcx, [r13 + Hy41Layer.idx_tok_key + Hy41DenseRef.gpu_va]
    xor r8d, r8d
    mov r9d, [rsp + 32 + 0]
    call enqueue_bf16_gemm
    add rsp, 32

    ; 2. tok_key_norm -> idx_tok_keys_va[L][pos0..pos0+B-1]
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.idx_tok_keys_va + r14*8]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.idx_raw_k_va]
    mov [rax + 0x08], rcx
    mov rcx, [r13 + Hy41Layer.idx_tok_key_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x10], rcx
    mov ecx, [rsp + 0]
    mov [rax + 0x30], ecx           ; count = B
    mov edx, [rsp + 4]
    mov [rax + 0x34], edx           ; start = pos0
    mov dword [rax + 0x38], 0       ; mode 0
    mov edx, ecx
    shl edx, 5                      ; B * 32
    mov rdi, [rbx + Hy41Ctx.k_idx_pool]
    mov rsi, rax
    mov ecx, 32
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; 3. Pool any newly completed 4-token groups
    mov eax, [rsp + 4]
    add eax, [rsp + 0]              ; total_toks = pos0 + B
    mov ebp, eax
    shr eax, 2                      ; new_groups = total_toks / 4
    mov r15d, [rbx + Hy41Ctx.idx_pooled_cnt + r14*4]
    cmp eax, r15d
    jbe .chk_idx_sel
    mov edx, eax
    sub edx, r15d                   ; ng = new_groups - old_cnt
    mov [rbx + Hy41Ctx.idx_pooled_cnt + r14*4], eax
    push rdx
    mov rdi, rbx
    call alloc_karg
    pop rdx
    mov rcx, [rbx + Hy41Ctx.idx_pooled_va + r14*8]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.idx_tok_keys_va + r14*8]
    mov [rax + 0x08], rcx
    mov rcx, [r13 + Hy41Layer.idx_key_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x10], rcx
    mov rcx, [r13 + Hy41Layer.idx_key_val + Hy41DenseRef.gpu_va]
    mov [rax + 0x18], rcx
    mov rcx, [r13 + Hy41Layer.idx_key_gate + Hy41DenseRef.gpu_va]
    mov [rax + 0x20], rcx
    mov rcx, [r13 + Hy41Layer.idx_ape + Hy41DenseRef.gpu_va]
    mov [rax + 0x28], rcx
    mov [rax + 0x30], edx           ; ng
    mov [rax + 0x34], r15d          ; g0
    mov dword [rax + 0x38], 1       ; mode 1 = pool_groups
    shl edx, 7                      ; ng * 128
    mov rdi, [rbx + Hy41Ctx.k_idx_pool]
    mov rsi, rax
    mov ecx, 128
    mov r8d, 2080
    mov r9d, 1
    call kfd_enqueue

.chk_idx_sel:
    ; Activate sparse indexer recall iff pos0 + B > 2048
    cmp ebp, 2048
    jbe .do_mla_attn
    mov dword [rsp + 36], 1

    ; idx_q = bf16_gemm(q_resid, idx_query) [B, 2048]
    sub rsp, 32
    mov dword [rsp + 0], 2048
    mov dword [rsp + 8], HY41_Q_LORA
    mov dword [rsp + 16], 0
    mov rdi, rbx
    mov rsi, [rbx + Hy41Ctx.idx_q_va]
    mov rdx, [rbx + Hy41Ctx.q_resid_va]
    mov rcx, [r13 + Hy41Layer.idx_query + Hy41DenseRef.gpu_va]
    xor r8d, r8d
    mov r9d, [rsp + 32 + 0]
    call enqueue_bf16_gemm
    add rsp, 32

    ; idx_hw = bf16_gemm(h_norm, idx_hw) [B, 16]
    sub rsp, 32
    mov dword [rsp + 0], HY41_IDX_HEADS
    mov dword [rsp + 8], HY41_HIDDEN
    mov dword [rsp + 16], 0
    mov rdi, rbx
    mov rsi, [rbx + Hy41Ctx.idx_hw_va]
    mov rdx, [rbx + Hy41Ctx.h_norm_va]
    mov rcx, [r13 + Hy41Layer.idx_hw + Hy41DenseRef.gpu_va]
    xor r8d, r8d
    mov r9d, [rsp + 32 + 0]
    call enqueue_bf16_gemm
    add rsp, 32

    ; idx_score_topk(m0 = score)
    mov r15d, [rbx + Hy41Ctx.idx_pooled_cnt + r14*4] ; n_groups
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.idx_scores_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.idx_q_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.idx_pooled_va + r14*8]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Hy41Ctx.idx_hw_va]
    mov [rax + 0x18], rcx
    mov rcx, [rbx + Hy41Ctx.freqs_10m_va]
    mov [rax + 0x20], rcx
    mov ecx, [rsp + 0]
    mov [rax + 0x28], ecx           ; B
    mov [rax + 0x2C], r15d          ; n_groups
    mov edx, [rsp + 4]
    mov [rax + 0x30], edx           ; p0
    mov dword [rax + 0x34], 0       ; mode 0 = score
    mov edx, ecx
    imul edx, r15d
    shl edx, 7                      ; B * n_groups * 128
    mov rdi, [rbx + Hy41Ctx.k_idx_score_topk]
    mov rsi, rax
    mov ecx, 128
    mov r8d, 2048
    mov r9d, 1
    call kfd_enqueue

    ; idx_score_topk(m1 = topk511)
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.idx_sel_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.idx_scores_va]
    mov [rax + 0x08], rcx
    mov ecx, [rsp + 0]
    mov [rax + 0x28], ecx
    mov [rax + 0x2C], r15d
    mov edx, [rsp + 4]
    mov [rax + 0x30], edx
    mov dword [rax + 0x34], 1       ; mode 1 = topk511
    mov edx, ecx
    shl edx, 8                      ; B * 256
    mov rdi, [rbx + Hy41Ctx.k_idx_score_topk]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 2048
    mov r9d, 1
    call kfd_enqueue

    ; Save target sparse picks for DFly2.1 at target layers [25, 29, 33, 37, 41] (sparse_slot 7..11)
    cmp dword [rbx + Hy41Ctx.dfly_active], 0
    je .do_mla_attn
    cmp dword [rsp + 8], 0          ; want_logits != 0?
    je .do_mla_attn
    mov eax, [r13 + Hy41Layer.sparse_slot]
    sub eax, 7                      ; li = 0..4 for layers 25..41
    cmp eax, HY41_DFLY_LAYERS
    jae .do_mla_attn
    push rax
    mov rdi, rbx
    call alloc_karg
    pop r8                          ; li = 0..4
    lea r9, [rax + 32]              ; WsCopyJob at karg+32
    mov rcx, [rbx + Hy41Ctx.idx_sel_va]
    mov edx, [rsp + 0]              ; B
    cmp dword [rsp + 8], 2          ; want_logits == 2 -> copy all B rows, else last row only
    je .dfp_all
    dec edx
    shl rdx, 11                     ; (B - 1) * 512 * 4
    add rcx, rdx
    mov edx, 1
.dfp_all:
    mov [r9 + 0x00], rcx            ; src_va
    shl r8, 14                      ; li * 8 * 512 * 4 = li * 16384
    add r8, [rbx + Hy41Ctx.dfly_picks_verify_va]
    mov [r9 + 0x08], r8             ; dst_va
    shl edx, 7                      ; (n_rows * 2048) >> 4 = n_rows * 128 vec4s
    mov [r9 + 0x10], edx
    mov dword [r9 + 0x14], 0
    mov qword [r9 + 0x18], 0
    mov [rax + 0x00], r9            ; jobs_ptr
    mov dword [rax + 0x08], 1       ; n_jobs = 1
    mov dword [rax + 0x0C], 0       ; wgs_shift = 0
    mov rdi, [rbx + Hy41Ctx.k_stream_copy]
    mov rsi, rax
    mov edx, 256
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

.do_mla_attn:
    ; Track whether sparse picks were active on final layer 41
    cmp dword [rsp + 12], (HY41_N_LAYERS - 1)
    jne .dfp_no_flag
    mov eax, [rsp + 36]
    mov [rbx + Hy41Ctx.dfly_picks_valid], eax
.dfp_no_flag:
    PROF_ACC HY41_P_INDEXER, 1
    ; Shape-Optimized 16-Head/WG BF16 WMMA FlashMLA with optional Split-KV FlashDecoding:
    ;   B > 8 or pos0 < 64: split_shift = 0 (direct output to u_lat_va with sink merge)
    ;   1 <= B <= 8 && pos0 >= 64: split_shift = 2 (4-way FlashDecoding -> exact parity B=1..8)
    xor r11d, r11d                  ; split_shift = 0
    cmp dword [rsp + 0], 8
    ja .att_sp_ok
    cmp dword [rsp + 4], 64
    jb .att_sp_ok
    mov r11d, 2                     ; split_kv = 4 uniformly for B = 1..8
.att_sp_ok:
    push r11                        ; save split_shift
    mov rdi, rbx
    call alloc_karg
    pop r11
    mov rcx, [rbx + Hy41Ctx.u_lat_va]
    xor r8d, r8d                    ; partial_md = 0
    test r11d, r11d
    jz .att_dst_ok
    mov rcx, [rbx + Hy41Ctx.split_buf_va]
    lea r8, [rcx + (8 * 1024 * 1024)] ; partial_md at +8 MiB inside 14 MiB split_buf_va
.att_dst_ok:
    mov [rax + 0x00], rcx           ; u_lat_out / partial_o
    mov rcx, [rbx + Hy41Ctx.q_lat_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.q_full_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Hy41Ctx.c_kv_va + r14*8]
    mov [rax + 0x18], rcx
    mov rcx, [rbx + Hy41Ctx.k_pe_va + r14*8]
    mov [rax + 0x20], rcx
    mov rcx, [r13 + Hy41Layer.sink_param + Hy41DenseRef.gpu_va]
    mov [rax + 0x28], rcx
    xor r9d, r9d                    ; sel_groups = 0
    xor r10d, r10d                  ; n_sel = 0
    cmp dword [rsp + 36], 0
    je .att_sel_ok
    mov r9, [rbx + Hy41Ctx.idx_sel_va]
    mov r10d, HY41_IDX_GROUP_TOPK
.att_sel_ok:
    mov [rax + 0x30], r9            ; sel_groups
    mov [rax + 0x38], r8            ; partial_md
    mov ecx, [rsp + 0]
    mov [rax + 0x40], ecx           ; B
    mov edx, [r13 + Hy41Layer.n_heads]
    mov [rax + 0x44], edx           ; H
    mov r8d, [r13 + Hy41Layer.log2_heads]
    mov [rax + 0x48], r8d           ; log2_H
    mov r8d, [rsp + 4]
    mov [rax + 0x4C], r8d           ; p0
    mov r8d, HY41_SWA_WIN
    cmp dword [r13 + Hy41Layer.is_sparse], 0
    je .att_win_ok
    xor r8d, r8d
.att_win_ok:
    mov [rax + 0x50], r8d           ; win
    mov [rax + 0x54], r10d          ; n_sel
    mov [rax + 0x58], r11d          ; split_shift
    mov dword [rax + 0x5C], 0

    ; grid_x = (B * (H / 16) * (1 << split_shift)) * 256
    shr edx, 4                      ; H / 16 (2 or 4)
    imul edx, ecx                   ; B * (H / 16)
    mov ecx, r11d
    shl edx, cl                     ; * split_kv
    shl edx, 8                      ; * 256
    push r11
    mov rdi, [rbx + Hy41Ctx.k_mla_attn_wmma]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 27648
    mov r9d, 1
    call kfd_enqueue
    pop r11

    test r11d, r11d
    jz .att_done

    ; FlashDecode Split-KV Combine via k_hy41_aux(mode=7)
    push r11
    mov rdi, rbx
    call alloc_karg
    pop r11
    mov rcx, [rbx + Hy41Ctx.u_lat_va]
    mov [rax + 0x00], rcx           ; ptr0 = u_lat_out
    mov rcx, [rbx + Hy41Ctx.split_buf_va]
    mov [rax + 0x08], rcx           ; ptr1 = partial_o
    lea rcx, [rcx + (8 * 1024 * 1024)]
    mov [rax + 0x10], rcx           ; ptr2 = partial_md
    mov edx, [rsp + 0]
    mov [rax + 0x18], edx           ; p0 = B
    mov r8d, [r13 + Hy41Layer.n_heads]
    mov [rax + 0x1C], r8d           ; p1 = H
    mov r9d, [r13 + Hy41Layer.log2_heads]
    mov [rax + 0x20], r9d           ; p2 = log2_H
    mov r10d, 1
    mov ecx, r11d
    shl r10d, cl                    ; split_kv = 1 << split_shift
    mov [rax + 0x24], r10d          ; p3 = split_kv
    mov dword [rax + 0x28], 7       ; mode = 7
    mov dword [rax + 0x2C], 0
    mov rcx, [r13 + Hy41Layer.sink_param + Hy41DenseRef.gpu_va]
    mov [rax + 0x30], rcx           ; +0x30 = sink_f32
    mov qword [rax + 0x38], 0
    imul edx, r8d                   ; B * H
    shl edx, 8                      ; * 256
    mov rdi, [rbx + Hy41Ctx.k_aux]
    mov rsi, rax
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue
.att_done:
    PROF_ACC HY41_P_MLA_ATTN, 1

    ; linear_gate(h_norm) -> gate_buf_va [B, H*256]
    mov rdi, rbx
    lea rsi, [r13 + Hy41Layer.linear_gate]
    mov rdx, [rbx + Hy41Ctx.h_norm_va]
    mov rcx, [rbx + Hy41Ctx.gate_buf_va]
    mov r8d, [rsp + 0]
    call enqueue_stq_lin
    PROF_ACC HY41_P_MLA_STQ, 1

    ; v_absorb_gate: u_lat @ W_v^T * sigmoid(gate_buf) -> v_gated_va (BF16 WMMA when B > 8)
    cmp dword [rsp + 0], 8
    ja .va_wmma
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.v_gated_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.u_lat_va]
    mov [rax + 0x08], rcx
    mov rcx, [r13 + Hy41Layer.kv_b_bf16_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Hy41Ctx.gate_buf_va]
    mov [rax + 0x18], rcx
    mov ecx, [rsp + 0]
    mov [rax + 0x20], ecx           ; B (1..8)
    mov edx, [r13 + Hy41Layer.n_heads]
    mov [rax + 0x24], edx
    mov r8d, [r13 + Hy41Layer.log2_heads]
    mov [rax + 0x28], r8d
    mov dword [rax + 0x2C], 1       ; mode 1 = v_absorb_gate
    imul edx, ecx
    shl edx, 13                     ; B * H * 256 * 32
    mov rdi, [rbx + Hy41Ctx.k_mla_absorb]
    mov rsi, rax
    mov ecx, 32
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue
    jmp .va_done
.va_wmma:
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.v_gated_va]
    mov [rax + 0x00], rcx           ; y_ptr
    mov rcx, [rbx + Hy41Ctx.u_lat_va]
    mov [rax + 0x08], rcx           ; x_ptr
    mov rcx, [r13 + Hy41Layer.kv_b_bf16_va]
    add rcx, 196608                 ; W_v starts at +192*512*2
    mov [rax + 0x10], rcx           ; w_ptr = W_v[H, 256, 512]
    mov qword [rax + 0x18], 0       ; bias = 0
    mov rcx, [rbx + Hy41Ctx.gate_buf_va]
    mov [rax + 0x20], rcx           ; gate_ptr
    mov ecx, [rsp + 0]
    mov [rax + 0x28], ecx           ; M = B
    mov dword [rax + 0x2C], 256     ; N = 256
    mov dword [rax + 0x30], 512     ; K = 512
    mov edx, [r13 + Hy41Layer.n_heads]
    mov [rax + 0x34], edx           ; G = H
    mov r8d, edx
    shl r8d, 11                     ; H * 512 * 4 = x_row_stride
    mov [rax + 0x38], r8d
    mov dword [rax + 0x3C], 2048    ; 512 * 4 = x_grp_stride
    shr r8d, 1                      ; H * 256 * 4 = y_row_stride
    mov [rax + 0x40], r8d
    mov dword [rax + 0x44], 1024    ; 256 * 4 = y_grp_stride
    mov dword [rax + 0x48], 458752  ; 448 * 512 * 2 = w_grp_stride
    mov dword [rax + 0x4C], 0
    mov qword [rax + 0x50], 0
    mov qword [rax + 0x58], 0
    ; grid_x = H * ceil(B/32) * (256/64) * 128 = H * ceil(B/32) * 512
    add ecx, 31
    shr ecx, 5
    imul edx, ecx
    shl edx, 9
    mov rdi, [rbx + Hy41Ctx.k_bf16_wmma]
    mov rsi, rax
    mov ecx, 128
    mov r8d, 7680
    mov r9d, 1
    call kfd_enqueue
.va_done:
    PROF_ACC HY41_P_MLA_ABSORB, 1

    ; o_proj(v_gated) -> sub_out_va [B, 3072]
    mov rdi, rbx
    lea rsi, [r13 + Hy41Layer.o_proj]
    mov rdx, [rbx + Hy41Ctx.v_gated_va]
    mov rcx, [rbx + Hy41Ctx.sub_out_va]
    mov r8d, [rsp + 0]
    call enqueue_stq_lin
    PROF_ACC HY41_P_MLA_STQ, 1

    ; iHC post-writeback + sandwich post_proj_norm
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.x_hc_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.sub_out_va]
    mov [rax + 0x08], rcx
    mov qword [rax + 0x10], 0       ; y2 = 0
    mov rcx, [r13 + Hy41Layer.post_proj_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x18], rcx
    mov rcx, [rbx + Hy41Ctx.hc_post_va]
    mov [rax + 0x20], rcx
    mov ecx, [rsp + 0]
    mov [rax + 0x28], ecx
    mov edx, ecx
    shl edx, 8
    mov rdi, [rbx + Hy41Ctx.k_ihc_post]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 64
    mov r9d, 1
    call kfd_enqueue

    ; --- 2d. MLP iHC Pre-Mix + Collapse + post_attention_layernorm ---
    cmp dword [rsp + 0], 1
    jne .ihc_m_single
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.split_buf_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.hc_post_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.x_hc_va]
    mov [rax + 0x10], rcx
    mov rcx, [r13 + Hy41Layer.hc_mlp_fn + Hy41DenseRef.gpu_va]
    mov [rax + 0x18], rcx
    mov rcx, [r13 + Hy41Layer.hc_mlp_base + Hy41DenseRef.gpu_va]
    mov [rax + 0x20], rcx
    mov rcx, [r13 + Hy41Layer.hc_mlp_scale + Hy41DenseRef.gpu_va]
    mov [rax + 0x28], rcx
    mov rcx, [r13 + Hy41Layer.post_attn_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x30], rcx
    mov dword [rax + 0x38], 1
    mov dword [rax + 0x3C], 2       ; mode=1, is_head=0
    mov rdi, [rbx + Hy41Ctx.k_ihc_pre]
    mov rsi, rax
    mov edx, (32 * 256)
    mov ecx, 256
    mov r8d, 512
    mov r9d, 1
    call kfd_enqueue

    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.h_norm_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.hc_post_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.x_hc_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Hy41Ctx.split_buf_va]
    mov [rax + 0x18], rcx
    mov rcx, [r13 + Hy41Layer.hc_mlp_base + Hy41DenseRef.gpu_va]
    mov [rax + 0x20], rcx
    mov rcx, [r13 + Hy41Layer.hc_mlp_scale + Hy41DenseRef.gpu_va]
    mov [rax + 0x28], rcx
    mov rcx, [r13 + Hy41Layer.post_attn_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x30], rcx
    mov dword [rax + 0x38], 1
    mov dword [rax + 0x3C], 4       ; mode=2, is_head=0
    mov rdi, [rbx + Hy41Ctx.k_ihc_pre]
    mov rsi, rax
    mov edx, 256
    mov ecx, 256
    mov r8d, 512
    mov r9d, 1
    call kfd_enqueue
    jmp .ihc_m_done
.ihc_m_single:
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.h_norm_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.hc_post_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.x_hc_va]
    mov [rax + 0x10], rcx
    mov rcx, [r13 + Hy41Layer.hc_mlp_fn + Hy41DenseRef.gpu_va]
    mov [rax + 0x18], rcx
    mov rcx, [r13 + Hy41Layer.hc_mlp_base + Hy41DenseRef.gpu_va]
    mov [rax + 0x20], rcx
    mov rcx, [r13 + Hy41Layer.hc_mlp_scale + Hy41DenseRef.gpu_va]
    mov [rax + 0x28], rcx
    mov rcx, [r13 + Hy41Layer.post_attn_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x30], rcx
    mov ecx, [rsp + 0]
    mov [rax + 0x38], ecx
    mov dword [rax + 0x3C], 0
    mov edx, ecx
    shl edx, 8
    mov rdi, [rbx + Hy41Ctx.k_ihc_pre]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 512
    mov r9d, 1
    call kfd_enqueue
.ihc_m_done:
    PROF_ACC HY41_P_IHC, 1

    ; --- 2e. FFN: L0 Dense SwiGLU vs L1..41 Latent MoE ---
    cmp dword [rsp + 12], 0
    jne .do_moe

    ; L0 Dense SwiGLU
    mov rdi, rbx
    lea rsi, [r13 + Hy41Layer.dense_gate]
    mov rdx, [rbx + Hy41Ctx.h_norm_va]
    mov rcx, [rbx + Hy41Ctx.dense_g_va]
    mov r8d, [rsp + 0]
    call enqueue_stq_lin

    mov rdi, rbx
    lea rsi, [r13 + Hy41Layer.dense_up]
    mov rdx, [rbx + Hy41Ctx.h_norm_va]
    mov rcx, [rbx + Hy41Ctx.dense_u_va]
    mov r8d, [rsp + 0]
    call enqueue_stq_lin

    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.dense_g_va]
    mov [rax + 0x00], rcx
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.dense_u_va]
    mov [rax + 0x10], rcx
    mov edx, [rsp + 0]
    imul edx, edx, HY41_DENSE_INTER
    mov [rax + 0x18], edx
    mov dword [rax + 0x28], 0       ; mode 0 = swiglu
    shr edx, 2                      ; N / 4
    add edx, 255
    and edx, ~255
    mov rdi, [rbx + Hy41Ctx.k_aux]
    mov rsi, rax
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    mov rdi, rbx
    lea rsi, [r13 + Hy41Layer.dense_down]
    mov rdx, [rbx + Hy41Ctx.dense_g_va]
    mov rcx, [rbx + Hy41Ctx.sub_out_va]
    mov r8d, [rsp + 0]
    call enqueue_stq_lin
    PROF_ACC HY41_P_DENSE_FFN, 1

    ; iHC post-writeback + post_fc2_norm
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.x_hc_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.sub_out_va]
    mov [rax + 0x08], rcx
    mov qword [rax + 0x10], 0
    mov rcx, [r13 + Hy41Layer.post_fc2_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x18], rcx
    mov rcx, [rbx + Hy41Ctx.hc_post_va]
    mov [rax + 0x20], rcx
    mov ecx, [rsp + 0]
    mov [rax + 0x28], ecx
    mov edx, ecx
    shl edx, 8
    mov rdi, [rbx + Hy41Ctx.k_ihc_post]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 64
    mov r9d, 1
    call kfd_enqueue
    PROF_ACC HY41_P_IHC, 1
    jmp .next_layer

.do_moe:
    ; 1. Router logits = bf16_gemm(h_norm, router_gate) [B, 512]
    sub rsp, 32
    mov dword [rsp + 0], HY41_N_EXPERTS
    mov dword [rsp + 8], HY41_HIDDEN
    mov dword [rsp + 16], 0
    mov rdi, rbx
    mov rsi, [rbx + Hy41Ctx.router_lg_va]
    mov rdx, [rbx + Hy41Ctx.h_norm_va]
    mov rcx, [r13 + Hy41Layer.router_gate + Hy41DenseRef.gpu_va]
    xor r8d, r8d
    mov r9d, [rsp + 32 + 0]
    call enqueue_bf16_gemm
    add rsp, 32

    ; 2. Router top-16 (scale = 3.998) -> GTT topk_ids_va[B,16], topk_w_va[B,16]
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.topk_ids_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.topk_w_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.router_lg_va]
    mov [rax + 0x10], rcx
    mov rcx, [r13 + Hy41Layer.router_bias + Hy41DenseRef.gpu_va]
    mov [rax + 0x18], rcx
    mov ecx, [rsp + 0]
    mov [rax + 0x20], ecx
    mov dword [rax + 0x24], HY41_ROUTED_SCALE_F32
    mov edx, ecx
    shl edx, 5                      ; B * 32
    mov rdi, [rbx + Hy41Ctx.k_router_top16]
    mov rsi, rax
    mov ecx, 32
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; 3. Latent down & Shared expert (overlapped before host router sync.)
    mov rdi, rbx
    lea rsi, [r13 + Hy41Layer.lat_down]
    mov rdx, [rbx + Hy41Ctx.h_norm_va]
    mov rcx, [rbx + Hy41Ctx.lat_in_va]
    mov r8d, [rsp + 0]
    call enqueue_stq_lin

    mov rdi, rbx
    lea rsi, [r13 + Hy41Layer.shared_gate]
    mov rdx, [rbx + Hy41Ctx.h_norm_va]
    mov rcx, [rbx + Hy41Ctx.shared_g_va]
    mov r8d, [rsp + 0]
    call enqueue_stq_lin

    mov rdi, rbx
    lea rsi, [r13 + Hy41Layer.shared_up]
    mov rdx, [rbx + Hy41Ctx.h_norm_va]
    mov rcx, [rbx + Hy41Ctx.shared_u_va]
    mov r8d, [rsp + 0]
    call enqueue_stq_lin

    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.shared_g_va]
    mov [rax + 0x00], rcx
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.shared_u_va]
    mov [rax + 0x10], rcx
    mov edx, [rsp + 0]
    imul edx, edx, HY41_MOE_INTER
    mov [rax + 0x18], edx
    mov dword [rax + 0x28], 0       ; unclamped SwiGLU
    shr edx, 2
    add edx, 255
    and edx, ~255
    mov rdi, [rbx + Hy41Ctx.k_aux]
    mov rsi, rax
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    mov rdi, rbx
    lea rsi, [r13 + Hy41Layer.shared_down]
    mov rdx, [rbx + Hy41Ctx.shared_g_va]
    mov rcx, [rbx + Hy41Ctx.shared_out_va]
    mov r8d, [rsp + 0]
    call enqueue_stq_lin

    ; Fast zero-sync GPU resident MoE path on unified APU for B = 1..8
    cmp dword [rsp + 0], 8
    ja .moe_host_sync
    cmp dword [rbx + Hy41Ctx.all_experts_resident], 0
    je .moe_host_sync

    ; Profile router_sh cleanly if profiling is enabled
    PROF_ACC HY41_P_ROUTER_SH, 1

    ; GPU kernel k_hy41_aux(mode=5, p0=B): populate gate_ptrs..uniq_slots on GPU (0 host syncs)
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.gate_ptrs_va]
    mov [rax + 0x00], rcx           ; ptr0 = base of 14 GTT arrays
    mov edx, [rsp + 12]             ; L (1..41)
    dec edx
    shl rdx, 16                     ; (L - 1) * 512 * 128
    add rdx, [rbx + Hy41Ctx.res_exp_tbl_va]
    mov [rax + 0x08], rdx           ; ptr1 = res_exp_tbl[L-1]
    mov rcx, [rbx + Hy41Ctx.topk_ids_va]
    mov [rax + 0x10], rcx           ; ptr2 = topk_ids
    mov r10d, [rsp + 0]             ; B (1..8)
    mov [rax + 0x18], r10d          ; p0 = B
    mov dword [rax + 0x28], 5       ; mode 5 = moe_prep_res
    mov edx, 32
    mov ecx, 32
    xor r8d, r8d
    cmp r10d, 1
    je .m5_go
    mov edx, 128
    mov ecx, 128
    mov r8d, 2048
.m5_go:
    mov rdi, [rbx + Hy41Ctx.k_aux]
    mov rsi, rax
    mov r9d, 1
    call kfd_enqueue
    mov r15d, [rsp + 0]
    shl r15d, 4                     ; max_uniq = B * 16 (trailing sentinels zeroed by mode=5)
    mov [rsp + 32], r15d
    jmp .b1_gu_ka

.moe_host_sync:
    ; Sync GPU so topk_ids_va is visible on host
    call kfd_sync
    test rax, rax
    js kfd_batch_abort
    PROF_ACC HY41_P_ROUTER_SH, 0

    ; --- Host MoE Deduplication + WsEngine Resolve ---
    ; Reset moe_eid_to_u[0..511] = 0xFFFF
    lea rdi, [rbx + Hy41Ctx.moe_eid_to_u]
    mov eax, 0xFFFFFFFF
    mov ecx, 256
    rep stosd

    xor r15d, r15d                  ; n_uniq = 0
    mov r8, [rbx + Hy41Ctx.topk_ids_va]
    lea r9, [rbx + Hy41Ctx.moe_raw_cnt]
    mov edx, [rsp + 0]              ; B
    shl edx, 4                      ; total = B * 16
    xor ecx, ecx                    ; idx = 0..B*16-1
.dd_lp:
    cmp ecx, edx
    jae .dd_done
    mov eax, [r8 + rcx*4]           ; eid
    movzx r10d, word [rbx + Hy41Ctx.moe_eid_to_u + rax*2]
    cmp r10d, 0xFFFF
    jne .dd_inc
    mov [rbx + Hy41Ctx.moe_eid_to_u + rax*2], r15w
    mov [rbx + Hy41Ctx.moe_uniq_eids + r15*4], eax
    mov dword [r9 + r15*4], 1
    inc r15d
    jmp .dd_nx
.dd_inc:
    inc dword [r9 + r10*4]
.dd_nx:
    inc ecx
    jmp .dd_lp

.dd_done:
    mov [rsp + 32], r15d            ; save n_uniq (for WsEngine unpin)

    ; Resolve & pin n_uniq experts via WsEngine
    mov rdi, rbx
    mov esi, [rsp + 12]             ; layer L
    lea rdx, [rbx + Hy41Ctx.moe_uniq_eids]
    mov ecx, r15d
    lea r8, [rbx + Hy41Ctx.moe_rec_vas]
    call hy41_weights_resolve_experts
    test eax, eax
    js .ret

    ; For B <= 8: use exact FP32 k_stq_pair1_moe_{gu,dn} (bit-identical between B=1 and B=2..8).
    ; For B > 8: build prefix-sum moe_raw_off, scatter tok_list/slot_list, then
    ; emit virtual expert entries splitting any expert with cnt > 64 into <=64 chunks.
    cmp dword [rsp + 0], 8
    jbe .ptr_b1

    lea r8, [rbx + Hy41Ctx.moe_raw_cnt]
    lea r9, [rbx + Hy41Ctx.moe_raw_off]
    mov r10, [rbx + Hy41Ctx.uniq_cnt_va] ; used temporarily as write cursor
    xor eax, eax
    xor ecx, ecx
.pf_off:
    cmp ecx, r15d
    jae .pf_fill
    mov [r9 + rcx*4], eax
    add eax, [r8 + rcx*4]
    mov dword [r10 + rcx*4], 0
    inc ecx
    jmp .pf_off

.pf_fill:
    mov r11, [rbx + Hy41Ctx.topk_ids_va]
    mov rdi, [rbx + Hy41Ctx.tok_list_va]
    mov rsi, [rbx + Hy41Ctx.slot_list_va]
    mov ebp, [rsp + 0]
    shl ebp, 4                      ; B * 16
    xor ecx, ecx
.pf_fl:
    cmp ecx, ebp
    jae .pf_emit_virt
    mov eax, [r11 + rcx*4]          ; eid
    movzx edx, word [rbx + Hy41Ctx.moe_eid_to_u + rax*2]
    mov eax, [r9 + rdx*4]           ; raw_off[u]
    add eax, [r10 + rdx*4]          ; + cur[u]
    inc dword [r10 + rdx*4]
    mov r8d, ecx
    shr r8d, 4                      ; tok
    mov [rdi + rax*4], r8d
    mov r8d, ecx
    and r8d, 15                     ; slot
    mov [rsi + rax*4], r8d
    inc ecx
    jmp .pf_fl

.pf_emit_virt:
    ; Emit virtual entries v = 0..n_virt-1 (splitting any raw_cnt[u] > 64 into <=64)
    mov r14d, [rsp + 12]
    shl r14d, 9
    add r14, [rbx + Hy41Ctx.expert_grp_tbl]
    xor ebp, ebp                    ; v = 0 (n_virt)
    xor ecx, ecx                    ; u = 0..n_uniq-1
.virt_u:
    cmp ecx, r15d
    jae .virt_done
    mov r8d, [rbx + Hy41Ctx.moe_raw_cnt + rcx*4] ; rem
    mov r9d, [rbx + Hy41Ctx.moe_raw_off + rcx*4] ; off
.virt_slice:
    test r8d, r8d
    jz .virt_u_nx
    mov r10d, r8d
    cmp r10d, 64
    jbe .vs_ok
    mov r10d, 64
.vs_ok:
    ; Populate GPU arrays at slot ebp (v) for expert u (ecx)
    push rcx
    push r8
    push r9
    push r10
    mov eax, [rbx + Hy41Ctx.moe_uniq_eids + rcx*4]
    mov r11, [rbx + Hy41Ctx.moe_rec_vas + rcx*8]
    movzx edx, byte [r14 + rax]
    imul rdx, rdx, Hy41RateGroup_size
    lea r8, [r13 + Hy41Layer.rate_groups + rdx]
    movzx r9d, word [r8 + Hy41RateGroup.expert_start]
    sub eax, r9d
    imul r10, rax, HY41_SUH_MOE_BYTES

    mov rdi, [rbx + Hy41Ctx.gate_ptrs_va]
    mov [rdi + rbp*8], r11
    mov edx, [r8 + Hy41RateGroup.up_dst_off]
    lea rsi, [r11 + rdx]
    mov rdi, [rbx + Hy41Ctx.up_ptrs_va]
    mov [rdi + rbp*8], rsi
    mov edx, [r8 + Hy41RateGroup.dn_dst_off]
    lea rsi, [r11 + rdx]
    mov rdi, [rbx + Hy41Ctx.dn_ptrs_va]
    mov [rdi + rbp*8], rsi

    mov rsi, [r8 + Hy41RateGroup.gate_suh_va]
    add rsi, r10
    mov rdi, [rbx + Hy41Ctx.gate_suh_ptrs_va]
    mov [rdi + rbp*8], rsi
    mov rsi, [r8 + Hy41RateGroup.gate_svh_va]
    add rsi, r10
    mov rdi, [rbx + Hy41Ctx.gate_svh_ptrs_va]
    mov [rdi + rbp*8], rsi
    mov rsi, [r8 + Hy41RateGroup.up_suh_va]
    add rsi, r10
    mov rdi, [rbx + Hy41Ctx.up_suh_ptrs_va]
    mov [rdi + rbp*8], rsi
    mov rsi, [r8 + Hy41RateGroup.up_svh_va]
    add rsi, r10
    mov rdi, [rbx + Hy41Ctx.up_svh_ptrs_va]
    mov [rdi + rbp*8], rsi
    mov rsi, [r8 + Hy41RateGroup.dn_suh_va]
    add rsi, r10
    mov rdi, [rbx + Hy41Ctx.dn_suh_ptrs_va]
    mov [rdi + rbp*8], rsi
    mov rsi, [r8 + Hy41RateGroup.dn_svh_va]
    add rsi, r10
    mov rdi, [rbx + Hy41Ctx.dn_svh_ptrs_va]
    mov [rdi + rbp*8], rsi

    movzx edx, word [r8 + Hy41RateGroup.n_gate]
    mov rdi, [rbx + Hy41Ctx.gate_n_va]
    mov [rdi + rbp*4], edx
    movzx edx, word [r8 + Hy41RateGroup.n_up]
    mov rdi, [rbx + Hy41Ctx.up_n_va]
    mov [rdi + rbp*4], edx
    movzx edx, word [r8 + Hy41RateGroup.n_dn]
    mov rdi, [rbx + Hy41Ctx.dn_n_va]
    mov [rdi + rbp*4], edx

    pop r10                         ; take (<=64)
    pop r9                          ; off
    pop r8                          ; rem
    pop rcx                         ; u
    mov rdi, [rbx + Hy41Ctx.uniq_cnt_va]
    mov [rdi + rbp*4], r10d
    mov rdi, [rbx + Hy41Ctx.uniq_off_va]
    mov [rdi + rbp*4], r9d
    inc ebp
    add r9d, r10d
    sub r8d, r10d
    jmp .virt_slice
.virt_u_nx:
    inc ecx
    jmp .virt_u

.virt_done:
    mov r15d, ebp                   ; r15d = n_virt (for WMMA launch; [rsp+32] still holds n_uniq.)
    PROF_ACC HY41_P_MOE_WS_HOST, 0
    jmp .wmma_gu

.ptr_b1:
    ; Populate per-unique-expert GPU pointer & rate arrays for B == 1 streamed path
    mov r14d, [rsp + 12]            ; L
    shl r14d, 9                     ; L * 512
    add r14, [rbx + Hy41Ctx.expert_grp_tbl]
    xor ecx, ecx                    ; u = 0..n_uniq-1
.ptr_lp:
    cmp ecx, r15d
    jae .ptr_done
    mov eax, [rbx + Hy41Ctx.moe_uniq_eids + rcx*4] ; eid
    movzx edx, byte [r14 + rax]     ; g = group idx
    imul rdx, rdx, Hy41RateGroup_size
    lea r8, [r13 + Hy41Layer.rate_groups + rdx]    ; &rg[g]
    movzx r9d, word [r8 + Hy41RateGroup.expert_start]
    sub eax, r9d                    ; local_e = eid - expert_start
    imul r10, rax, HY41_SUH_MOE_BYTES ; scale byte off

    mov r11, [rbx + Hy41Ctx.moe_rec_vas + rcx*8]   ; base slot VA
    mov rdi, [rbx + Hy41Ctx.gate_ptrs_va]
    mov [rdi + rcx*8], r11
    mov edx, [r8 + Hy41RateGroup.up_dst_off]
    lea rsi, [r11 + rdx]
    mov rdi, [rbx + Hy41Ctx.up_ptrs_va]
    mov [rdi + rcx*8], rsi
    mov edx, [r8 + Hy41RateGroup.dn_dst_off]
    lea rsi, [r11 + rdx]
    mov rdi, [rbx + Hy41Ctx.dn_ptrs_va]
    mov [rdi + rcx*8], rsi

    mov rsi, [r8 + Hy41RateGroup.gate_suh_va]
    add rsi, r10
    mov rdi, [rbx + Hy41Ctx.gate_suh_ptrs_va]
    mov [rdi + rcx*8], rsi
    mov rsi, [r8 + Hy41RateGroup.gate_svh_va]
    add rsi, r10
    mov rdi, [rbx + Hy41Ctx.gate_svh_ptrs_va]
    mov [rdi + rcx*8], rsi

    mov rsi, [r8 + Hy41RateGroup.up_suh_va]
    add rsi, r10
    mov rdi, [rbx + Hy41Ctx.up_suh_ptrs_va]
    mov [rdi + rcx*8], rsi
    mov rsi, [r8 + Hy41RateGroup.up_svh_va]
    add rsi, r10
    mov rdi, [rbx + Hy41Ctx.up_svh_ptrs_va]
    mov [rdi + rcx*8], rsi

    mov rsi, [r8 + Hy41RateGroup.dn_suh_va]
    add rsi, r10
    mov rdi, [rbx + Hy41Ctx.dn_suh_ptrs_va]
    mov [rdi + rcx*8], rsi
    mov rsi, [r8 + Hy41RateGroup.dn_svh_va]
    add rsi, r10
    mov rdi, [rbx + Hy41Ctx.dn_svh_ptrs_va]
    mov [rdi + rcx*8], rsi

    movzx edx, word [r8 + Hy41RateGroup.n_gate]
    mov rdi, [rbx + Hy41Ctx.gate_n_va]
    mov [rdi + rcx*4], edx
    movzx edx, word [r8 + Hy41RateGroup.n_up]
    mov rdi, [rbx + Hy41Ctx.up_n_va]
    mov [rdi + rcx*4], edx
    movzx edx, word [r8 + Hy41RateGroup.n_dn]
    mov rdi, [rbx + Hy41Ctx.dn_n_va]
    mov [rdi + rcx*4], edx

    inc ecx
    jmp .ptr_lp

.ptr_done:
    PROF_ACC HY41_P_MOE_WS_HOST, 0

    ; --- B = 1..8: Build uniq_mask[u] (bitmask of active tokens) & uniq_slots[u] (4-bit slots) ---
    mov rdi, [rbx + Hy41Ctx.uniq_mask_va]
    mov rsi, [rbx + Hy41Ctx.uniq_slots_va]
    xor ecx, ecx
.b1_z:
    cmp ecx, r15d
    jae .b1_z_done
    mov dword [rdi + rcx*4], 0
    mov dword [rsi + rcx*4], 0
    inc ecx
    jmp .b1_z
.b1_z_done:
    mov r8, [rbx + Hy41Ctx.topk_ids_va]
    mov r9d, [rsp + 0]
    shl r9d, 4                      ; total = B * 16
    xor r10d, r10d                  ; idx = 0 .. B*16 - 1
.b1_sl:
    cmp r10d, r9d
    jae .b1_gu
    mov eax, [r8 + r10*4]
    movzx edx, word [rbx + Hy41Ctx.moe_eid_to_u + rax*2]
    mov ecx, r10d
    shr ecx, 4                      ; t = 0..7
    mov eax, 1
    shl eax, cl
    or [rdi + rdx*4], eax
    shl ecx, 2                      ; t * 4
    mov eax, r10d
    and eax, 15                     ; slot = 0..15
    shl eax, cl
    or [rsi + rdx*4], eax
    inc r10d
    jmp .b1_sl

.b1_gu:
    ; Zero sentinel entry gate_ptrs[n_uniq] = 0, dn_ptrs[n_uniq] = 0
    cmp r15d, HY41_MAX_MOE_VIRT
    jae .b1_gu_ka
    mov rdi, [rbx + Hy41Ctx.gate_ptrs_va]
    mov qword [rdi + r15*8], 0
    mov rdi, [rbx + Hy41Ctx.dn_ptrs_va]
    mov qword [rdi + r15*8], 0

.b1_gu_ka:
    ; k_stq_pair1_moe_gu (128B kernarg, K=1536, N=1536, topk=16, flags=1, limit=10.0f)
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.moe_mid_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.lat_in_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.gate_ptrs_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Hy41Ctx.up_ptrs_va]
    mov [rax + 0x18], rcx
    mov rcx, [rbx + Hy41Ctx.gate_suh_ptrs_va]
    mov [rax + 0x20], rcx
    mov rcx, [rbx + Hy41Ctx.gate_svh_ptrs_va]
    mov [rax + 0x28], rcx
    mov rcx, [rbx + Hy41Ctx.up_suh_ptrs_va]
    mov [rax + 0x30], rcx
    mov rcx, [rbx + Hy41Ctx.up_svh_ptrs_va]
    mov [rax + 0x38], rcx
    mov rcx, [rbx + Hy41Ctx.gate_n_va]
    mov [rax + 0x40], rcx
    mov rcx, [rbx + Hy41Ctx.up_n_va]
    mov [rax + 0x48], rcx
    mov rcx, [rbx + Hy41Ctx.uniq_mask_va]
    mov [rax + 0x50], rcx
    mov rcx, [rbx + Hy41Ctx.uniq_slots_va]
    mov [rax + 0x58], rcx
    mov rcx, [rbx + Hy41Ctx.pair1_table_va]
    mov [rax + 0x60], rcx
    mov dword [rax + 0x68], HY41_LAT_DIM
    mov dword [rax + 0x6C], HY41_MOE_INTER
    mov dword [rax + 0x70], HY41_TOP_K
    mov dword [rax + 0x74], 1       ; pair_major, w16
    mov dword [rax + 0x78], HY41_SWIGLU_LIMIT_F32
    mov dword [rax + 0x7C], 0

    mov edx, r15d
    imul edx, edx, (HY41_MOE_INTER / 128)
    shl edx, 8                      ; n_uniq * 12 * 256
    mov rdi, [rbx + Hy41Ctx.k_moe_gu]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 4096
    mov r9d, 1
    call kfd_enqueue

    ; k_stq_pair1_moe_dn (128B kernarg, K=1536, N=1536, B=1..8, topk=16, split_u=4)
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.split_buf_va]
    mov [rax + 0x00], rcx           ; out_f32 = split_buf_va (4 * B * 1536 * 4 <= 192 KiB)
    mov rcx, [rbx + Hy41Ctx.moe_mid_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.topk_w_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Hy41Ctx.dn_ptrs_va]
    mov [rax + 0x18], rcx
    mov rcx, [rbx + Hy41Ctx.dn_suh_ptrs_va]
    mov [rax + 0x20], rcx
    mov rcx, [rbx + Hy41Ctx.dn_svh_ptrs_va]
    mov [rax + 0x28], rcx
    mov rcx, [rbx + Hy41Ctx.dn_n_va]
    mov [rax + 0x30], rcx
    mov rcx, [rbx + Hy41Ctx.uniq_mask_va]
    mov [rax + 0x38], rcx
    mov rcx, [rbx + Hy41Ctx.uniq_slots_va]
    mov [rax + 0x40], rcx
    mov rcx, [rbx + Hy41Ctx.pair1_table_va]
    mov [rax + 0x48], rcx
    mov dword [rax + 0x50], HY41_MOE_INTER
    mov dword [rax + 0x54], HY41_LAT_DIM
    mov ecx, [rsp + 0]
    mov [rax + 0x58], ecx           ; n_tok = B (1..8)
    mov dword [rax + 0x5C], HY41_TOP_K
    mov dword [rax + 0x60], 4       ; split_u = 4 (48 WGs)
    mov dword [rax + 0x64], 1       ; pair_major, w16
    mov [rax + 0x68], r15d          ; num_uniq
    mov dword [rax + 0x6C], 0

    mov edx, (4 * (HY41_LAT_DIM / 128)) * 256
    mov rdi, [rbx + Hy41Ctx.k_moe_dn]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 4096
    mov r9d, 1
    call kfd_enqueue

    ; Reduce 4 split_u slices -> moe_routed_va[B * 1536]
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.moe_routed_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.split_buf_va]
    mov [rax + 0x08], rcx
    mov edx, [rsp + 0]
    imul edx, edx, HY41_LAT_DIM     ; total_elems = B * 1536
    mov [rax + 0x10], edx
    mov dword [rax + 0x14], 4
    mov ecx, edx
    shl ecx, 2
    mov [rax + 0x18], ecx           ; split_stride_bytes = B * 1536 * 4
    mov dword [rax + 0x1C], 0
    mov qword [rax + 0x20], 0
    add edx, 1023
    shr edx, 10
    shl edx, 8
    mov rdi, [rbx + Hy41Ctx.k_split_reduce]
    mov rsi, rax
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue
    jmp .moe_finish

.wmma_gu:
    ; k_stq_pair1_wmma_moe_gu (144B kernarg, lds=16384)
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.moe_mid_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.lat_in_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.gate_ptrs_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Hy41Ctx.up_ptrs_va]
    mov [rax + 0x18], rcx
    mov rcx, [rbx + Hy41Ctx.gate_suh_ptrs_va]
    mov [rax + 0x20], rcx
    mov rcx, [rbx + Hy41Ctx.gate_svh_ptrs_va]
    mov [rax + 0x28], rcx
    mov rcx, [rbx + Hy41Ctx.up_suh_ptrs_va]
    mov [rax + 0x30], rcx
    mov rcx, [rbx + Hy41Ctx.up_svh_ptrs_va]
    mov [rax + 0x38], rcx
    mov rcx, [rbx + Hy41Ctx.gate_n_va]
    mov [rax + 0x40], rcx
    mov rcx, [rbx + Hy41Ctx.up_n_va]
    mov [rax + 0x48], rcx
    mov rcx, [rbx + Hy41Ctx.uniq_cnt_va]
    mov [rax + 0x50], rcx
    mov rcx, [rbx + Hy41Ctx.uniq_off_va]
    mov [rax + 0x58], rcx
    mov rcx, [rbx + Hy41Ctx.tok_list_va]
    mov [rax + 0x60], rcx
    mov rcx, [rbx + Hy41Ctx.slot_list_va]
    mov [rax + 0x68], rcx
    mov rcx, [rbx + Hy41Ctx.pair1_table_va]
    mov [rax + 0x70], rcx
    mov dword [rax + 0x78], HY41_LAT_DIM
    mov dword [rax + 0x7C], HY41_MOE_INTER
    mov dword [rax + 0x80], HY41_TOP_K
    mov dword [rax + 0x84], 1       ; pair_major, w16
    mov dword [rax + 0x88], HY41_SWIGLU_LIMIT_F32
    mov dword [rax + 0x8C], 0

    mov edx, r15d
    imul edx, edx, (HY41_MOE_INTER / 128)
    shl edx, 8
    mov rdi, [rbx + Hy41Ctx.k_wmma_moe_gu]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 16384
    mov r9d, 1
    call kfd_enqueue

    ; k_stq_pair1_wmma_moe_dn (128B kernarg, lds=16384) -> moe_dn_slot_va[B, 16, 1536]
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.moe_dn_slot_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.moe_mid_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.topk_w_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Hy41Ctx.dn_ptrs_va]
    mov [rax + 0x18], rcx
    mov rcx, [rbx + Hy41Ctx.dn_suh_ptrs_va]
    mov [rax + 0x20], rcx
    mov rcx, [rbx + Hy41Ctx.dn_svh_ptrs_va]
    mov [rax + 0x28], rcx
    mov rcx, [rbx + Hy41Ctx.dn_n_va]
    mov [rax + 0x30], rcx
    mov rcx, [rbx + Hy41Ctx.uniq_cnt_va]
    mov [rax + 0x38], rcx
    mov rcx, [rbx + Hy41Ctx.uniq_off_va]
    mov [rax + 0x40], rcx
    mov rcx, [rbx + Hy41Ctx.tok_list_va]
    mov [rax + 0x48], rcx
    mov rcx, [rbx + Hy41Ctx.slot_list_va]
    mov [rax + 0x50], rcx
    mov rcx, [rbx + Hy41Ctx.pair1_table_va]
    mov [rax + 0x58], rcx
    mov dword [rax + 0x60], HY41_MOE_INTER
    mov dword [rax + 0x64], HY41_LAT_DIM
    mov dword [rax + 0x68], HY41_TOP_K
    mov dword [rax + 0x6C], 1

    mov edx, r15d
    imul edx, edx, (HY41_LAT_DIM / 128)
    shl edx, 8
    mov rdi, [rbx + Hy41Ctx.k_wmma_moe_dn]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 16384
    mov r9d, 1
    call kfd_enqueue

    ; Reduce moe_dn_slot[B, 16, 1536] -> moe_routed[B, 1536] via k_hy41_aux(mode=4)
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.moe_routed_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.moe_dn_slot_va]
    mov [rax + 0x08], rcx
    mov ecx, [rsp + 0]
    mov [rax + 0x18], ecx           ; B
    mov dword [rax + 0x1C], HY41_LAT_DIM
    mov dword [rax + 0x20], HY41_TOP_K
    mov dword [rax + 0x28], 4       ; mode 4 = topk_sum
    mov edx, ecx
    shl edx, 8
    mov rdi, [rbx + Hy41Ctx.k_aux]
    mov rsi, rax
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

.moe_finish:
    ; Latent up: moe_routed[B, 1536] -> moe_up_va[B, 3072]
    mov rdi, rbx
    lea rsi, [r13 + Hy41Layer.lat_up]
    mov rdx, [rbx + Hy41Ctx.moe_routed_va]
    mov rcx, [rbx + Hy41Ctx.moe_up_va]
    mov r8d, [rsp + 0]
    call enqueue_stq_lin
    PROF_ACC HY41_P_MOE_ROUTED, 1

    ; iHC post-writeback + combine_output_norm(moe_up + shared_out)
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.x_hc_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.moe_up_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.shared_out_va]
    mov [rax + 0x10], rcx
    mov rcx, [r13 + Hy41Layer.combine_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x18], rcx
    mov rcx, [rbx + Hy41Ctx.hc_post_va]
    mov [rax + 0x20], rcx
    mov ecx, [rsp + 0]
    mov [rax + 0x28], ecx
    mov edx, ecx
    shl edx, 8
    mov rdi, [rbx + Hy41Ctx.k_ihc_post]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 64
    mov r9d, 1
    call kfd_enqueue

    ; Skip GPU sync & WsEngine unpin on zero-sync B=1..8 resident Halo path
    cmp dword [rsp + 0], 8
    ja .moe_unpin_sync
    cmp dword [rbx + Hy41Ctx.all_experts_resident], 0
    je .moe_unpin_sync
    PROF_ACC HY41_P_IHC, 1
    jmp .next_layer

.moe_unpin_sync:
    ; Sync GPU before unpinning WsEngine slots for this layer
    call kfd_sync
    test rax, rax
    js kfd_batch_abort
    PROF_ACC HY41_P_IHC, 0

    mov rdi, rbx
    mov esi, [rsp + 12]
    lea rdx, [rbx + Hy41Ctx.moe_uniq_eids]
    mov ecx, [rsp + 32]
    call hy41_weights_unpin_experts
    PROF_ACC HY41_P_MOE_WS_HOST, 0

.next_layer:
    xor eax, eax
.ret:
    add rsp, 56
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; Internal: hy41_run_final_head(Hy41Ctx *ctx [rdi], u32 B [esi],
;                               u32 want_logits [edx], u32 prof_b [ecx]) -> i32
; ============================================================================
hy41_run_final_head:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 40
    ; [rsp+0]=prof_b (for PROF_ACC), [rsp+4]=B, [rsp+8]=want_logits, [rsp+24]=idx
    mov rbx, rdi
    mov [rsp + 0], ecx              ; prof_b
    mov [rsp + 4], esi              ; B
    mov [rsp + 8], edx              ; want_logits
    mov rax, [rbx + Hy41Ctx.idx]
    mov [rsp + 24], rax

    cmp dword [rsp + 8], 0
    je .sync_no_logits
    cmp dword [rsp + 8], 2
    je .final_head_verify

    ; Final hc_head + model.norm on the LAST token (index B - 1)
    PROF_MARK
    mov r12, [rsp + 24]
    mov eax, [rsp + 4]
    dec eax
    imul rax, rax, (4 * HY41_HIDDEN * 4)
    add rax, [rbx + Hy41Ctx.x_hc_va] ; &x_hc[B - 1]
    mov r14, rax

    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.h_norm_va]
    cmp dword [rbx + Hy41Ctx.dfly_active], 0
    je .fh_dst_ok
    mov rcx, [rbx + Hy41Ctx.dfly_h_verify_va] ; handover slot 0 for DFly2.1.
.fh_dst_ok:
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.hc_post_va]
    mov [rax + 0x08], rcx
    mov [rax + 0x10], r14           ; h_in = &x_hc[B - 1]
    mov rcx, [r12 + Hy41PackIndex.hc_head_fn + Hy41DenseRef.gpu_va]
    mov [rax + 0x18], rcx
    mov rcx, [r12 + Hy41PackIndex.hc_head_base + Hy41DenseRef.gpu_va]
    mov [rax + 0x20], rcx
    mov rcx, [r12 + Hy41PackIndex.hc_head_scale + Hy41DenseRef.gpu_va]
    mov [rax + 0x28], rcx
    mov rcx, [r12 + Hy41PackIndex.final_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x30], rcx
    mov dword [rax + 0x38], 1       ; B = 1
    mov dword [rax + 0x3C], 1       ; is_head = 1
    mov rdi, [rbx + Hy41Ctx.k_ihc_pre]
    mov rsi, rax
    mov edx, 256
    mov ecx, 256
    mov r8d, 512
    mov r9d, 1
    call kfd_enqueue

    ; lm_head(h_norm[0]) -> logits_va[120832] (B = 1 exact SPEC1)
    mov rdi, rbx
    lea rsi, [r12 + Hy41PackIndex.lm_head]
    mov rdx, [rbx + Hy41Ctx.h_norm_va]
    cmp dword [rbx + Hy41Ctx.dfly_active], 0
    je .fh_src_ok
    mov rdx, [rbx + Hy41Ctx.dfly_h_verify_va]
.fh_src_ok:
    mov rcx, [rbx + Hy41Ctx.logits_va]
    mov r8d, 1
    call enqueue_stq_lin

    ; Argmax over 120,832 logits
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.argmax_id_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.argmax_val_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.logits_va]
    mov [rax + 0x10], rcx
    mov dword [rax + 0x18], HY41_VOCAB
    mov dword [rax + 0x28], 1       ; mode 1 = argmax
    mov rdi, [rbx + Hy41Ctx.k_aux]
    mov rsi, rax
    mov edx, 256
    mov ecx, 256
    mov r8d, 64
    mov r9d, 1
    call kfd_enqueue

    call kfd_sync
    test rax, rax
    js kfd_batch_abort
    PROF_ACC HY41_P_LM_HEAD, 0

    mov rax, [rbx + Hy41Ctx.argmax_id_va]
    mov eax, [rax]
    jmp .fh_ret

.final_head_verify:
    ; Batched verify head (want_logits == 2, B <= 8):
    ;   1. k_ihc_pre(is_head=1, B=B) -> dfly_h_verify_va[B, 3072]
    ;   2. lm_head(dfly_h_verify_va, B=B) -> dfly_logits_va[B, 120832]
    ;   3. k_dfly(mode=4, delta=0, B=B) -> dfly_out_ids_va[0..B-1]
    PROF_MARK
    mov r12, [rsp + 24]
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.dfly_h_verify_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.hc_post_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.x_hc_va]
    mov [rax + 0x10], rcx
    mov rcx, [r12 + Hy41PackIndex.hc_head_fn + Hy41DenseRef.gpu_va]
    mov [rax + 0x18], rcx
    mov rcx, [r12 + Hy41PackIndex.hc_head_base + Hy41DenseRef.gpu_va]
    mov [rax + 0x20], rcx
    mov rcx, [r12 + Hy41PackIndex.hc_head_scale + Hy41DenseRef.gpu_va]
    mov [rax + 0x28], rcx
    mov rcx, [r12 + Hy41PackIndex.final_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x30], rcx
    mov ecx, [rsp + 4]
    mov [rax + 0x38], ecx           ; B
    mov dword [rax + 0x3C], 1       ; is_head = 1
    mov edx, ecx
    shl edx, 8                      ; B * 256
    mov rdi, [rbx + Hy41Ctx.k_ihc_pre]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 512
    mov r9d, 1
    call kfd_enqueue

    mov rdi, rbx
    lea rsi, [r12 + Hy41PackIndex.lm_head]
    mov rdx, [rbx + Hy41Ctx.dfly_h_verify_va]
    mov rcx, [rbx + Hy41Ctx.dfly_logits_va]
    mov r8d, [rsp + 4]
    call enqueue_stq_lin

    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.dfly_out_ids_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.dfly_logits_va]
    mov [rax + 0x08], rcx
    mov qword [rax + 0x10], 0       ; delta = 0
    mov dword [rax + 0x30], HY41_VOCAB
    mov ecx, [rsp + 4]
    mov [rax + 0x34], ecx           ; B
    mov dword [rax + 0x3C], 4       ; mode 4 = add_argmax
    mov edx, ecx
    shl edx, 8                      ; B * 256
    mov rdi, [rbx + Hy41Ctx.k_dfly]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 64
    mov r9d, 1
    call kfd_enqueue

    call kfd_sync
    test rax, rax
    js kfd_batch_abort
    PROF_ACC HY41_P_LM_HEAD, 0

    mov rax, [rbx + Hy41Ctx.dfly_out_ids_va]
    mov eax, [rax]
    jmp .fh_ret

.sync_no_logits:
    call hy41_sync_or_abort
    xor eax, eax
.fh_ret:
    add rsp, 40
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; i32 hy41_prefill_prompt(Hy41Ctx *ctx [rdi], const u32 *tok_ids [rsi],
;                         u32 n_toks [edx])
; Layer-Major Prompt Prefill for strict 2-hop streaming (1x R9700): processes
; all chunks of Layer L before advancing to Layer L+1 so each layer's 512
; routed experts (~955 MiB) are streamed from SSD -> Pool B -> Pool A ONCE
; across the entire prompt. Falls back to chunk-major for single-chunk prompts,
; --pf-chunk 1 parity tests, --pp2, or 100%-resident Strix Halo.
; ============================================================================
hy41_prefill_prompt:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 72
    ; Locals (6 pushes = 48B + 72B = 120B -> 16B aligned):
    ;   [rsp+0]  = n_toks (u32, >1 on LM path so PROF_ACC attributes to pf_ns)
    ;   [rsp+8]  = tok_ids ptr
    ;   [rsp+16] = orig_x_hc_va
    ;   [rsp+24] = idx ptr
    ;   [rsp+32] = L (u32)
    ;   [rsp+36] = pos0 (u32)
    ;   [rsp+40] = B (u32)
    ;   [rsp+44] = active_engram_slot (i32, -1 if none)
    mov rbx, rdi
    mov [rsp + 8], rsi
    mov [rsp + 0], edx
    mov rax, [rbx + Hy41Ctx.idx]
    mov [rsp + 24], rax

    test edx, edx
    jz .lm_err_param
    cmp edx, [rbx + Hy41Ctx.max_seq]
    ja .lm_err_seq

    ; Use chunk-major fallback when pf_chunk <= 1, n_toks <= pf_chunk, pp2 != 0,
    ; or all_experts_resident != 0 (Strix Halo 100% resident).
    mov eax, [rbx + Hy41Ctx.pf_chunk]
    cmp eax, 1
    jbe .lm_chunk_fallback
    cmp edx, eax
    jbe .lm_chunk_fallback
    cmp dword [rbx + Hy41Ctx.pp2], 0
    jne .lm_chunk_fallback
    cmp dword [rbx + Hy41Ctx.all_experts_resident], 0
    jne .lm_chunk_fallback

    ; Copy all n_toks -> ctx.hist_buf[0..n_toks-1]
    mov rdi, [rbx + Hy41Ctx.hist_buf]
    mov ecx, edx
    rep movsd

    ; Lazy-allocate lm_xhc_va >= n_toks * 49152:
    ; Prefer GDDR6 VRAM when <= 512 MiB (eliminates 2+ s PCIe GTT iHC traffic on R9700),
    ; falling back automatically to 0-VRAM non-coherent GTT for >10K prompts or tight VRAM.
    mov eax, [rsp + 0]
    imul r14, rax, (4 * HY41_HIDDEN * 4)
    add r14, 0x1FFFFF
    and r14, ~0x1FFFFF
    cmp r14, [rbx + Hy41Ctx.lm_xhc_bytes]
    jbe .lm_buf_ok
    cmp dword [rbx + Hy41Ctx.is_unified], 0
    jne .lm_alloc_gtt
    cmp r14, (512 * 1024 * 1024)
    ja .lm_alloc_gtt
    mov rdi, r14
    mov esi, ENG_KFD_VRAM
    call kfd_alloc
    test rax, rax
    jz .lm_alloc_gtt
    add [rbx + Hy41Ctx.total_gpu_bytes], r14
    jmp .lm_alloc_done
.lm_alloc_gtt:
    mov rdi, r14
    mov esi, ENG_KFD_GTT_NC
    call kfd_alloc
    test rax, rax
    jz .lm_err_kfd
.lm_alloc_done:
    mov [rbx + Hy41Ctx.lm_xhc_va], rax
    mov [rbx + Hy41Ctx.lm_xhc_bytes], r14
.lm_buf_ok:

    mov rax, [rbx + Hy41Ctx.x_hc_va]
    mov [rsp + 16], rax             ; save orig_x_hc_va
    mov dword [rbx + Hy41Ctx.lm_prefill_active], 1

    ; --- Step 0: Embed all chunks into lm_xhc_va[0..n_toks-1] ---
    mov dword [rsp + 36], 0         ; pos0 = 0
.lm_emb_lp:
    mov r13d, [rsp + 36]
    mov r14d, [rsp + 0]
    sub r14d, r13d                  ; rem
    jbe .lm_emb_done
    mov eax, [rbx + Hy41Ctx.pf_chunk]
    cmp r14d, eax
    cmova r14d, eax                 ; B = min(pf_chunk, rem)
    mov [rsp + 40], r14d

    cmp dword [g_hy41_prof + Hy41Prof.enabled], 0
    je .lm_emb_pgo
    inc dword [g_hy41_prof + Hy41Prof.pf_calls]
.lm_emb_pgo:
    PROF_MARK

    ; Copy B token IDs -> coherent GTT tok_ids_va
    mov rsi, [rbx + Hy41Ctx.hist_buf]
    lea rsi, [rsi + r13*4]
    mov rdi, [rbx + Hy41Ctx.tok_ids_va]
    mov ecx, r14d
    rep movsd

    ; Enqueue k_embed_spec1 directly into lm_xhc_va + pos0 * 49152
    mov r12, [rsp + 24]             ; idx
    lea r15, [r12 + Hy41PackIndex.embed_tokens]
    mov rdi, rbx
    call alloc_karg
    imul rcx, r13, (4 * HY41_HIDDEN * 4)
    add rcx, [rbx + Hy41Ctx.lm_xhc_va]
    mov [rax + 0x00], rcx           ; out_f32 [B, 4, 3072]
    mov rcx, [rbx + Hy41Ctx.tok_ids_va]
    mov [rax + 0x08], rcx           ; tok_ids
    mov rcx, [r15 + Hy41StqLin.trellis_va]
    mov [rax + 0x10], rcx
    mov rcx, [r15 + Hy41StqLin.suh_va]
    mov [rax + 0x18], rcx
    mov rcx, [r15 + Hy41StqLin.svh_va]
    mov [rax + 0x20], rcx
    mov dword [rax + 0x28], HY41_HIDDEN
    mov dword [rax + 0x2C], HY41_VOCAB
    mov [rax + 0x30], r14d          ; B
    mov dword [rax + 0x34], HY41_HC_STREAMS
    movzx edx, word [r15 + Hy41StqLin.rate_n]
    mov [rax + 0x38], edx
    mov r8d, HY41_SPEC1_N80_MULT
    mov r9d, HY41_SPEC1_N80_MASK
    cmp edx, 96
    jne .lm_em_mm
    mov r8d, HY41_SPEC1_N96_MULT
    mov r9d, HY41_SPEC1_N96_MASK
.lm_em_mm:
    mov [rax + 0x3C], r8d
    mov [rax + 0x40], r9d
    mov dword [rax + 0x44], HY41_SPEC1_WIN_MASK
    movzx edx, word [r15 + Hy41StqLin.tile_order]
    mov [rax + 0x48], edx
    mov dword [rax + 0x4C], 0
    mov qword [rax + 0x50], 0

    imul edx, r14d, (HY41_HIDDEN / 128) * 256
    mov rdi, [rbx + Hy41Ctx.k_embed_spec1]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 512
    mov r9d, 1
    call kfd_enqueue
    call hy41_sync_or_abort
    PROF_ACC HY41_P_EMBED, 0

    mov eax, [rsp + 40]
    add [rsp + 36], eax
    jmp .lm_emb_lp
.lm_emb_done:

    ; --- Step 1: Layer-Major Loop (L = 0 .. n_layers-1, all chunks per layer) ---
    mov dword [rsp + 32], 0         ; L = 0
.lm_layer_lp:
    mov r12d, [rsp + 32]
    cmp r12d, [rbx + Hy41Ctx.n_layers]
    jae .lm_layers_done

    ; Check whether Layer L has an active Engram module
    mov rax, [rsp + 24]
    imul rcx, r12, Hy41Layer_size
    mov ebp, [rax + Hy41PackIndex.layers + rcx + Hy41Layer.engram_slot]
    test ebp, ebp
    js .lm_eng_none
    mov eax, 1
    mov ecx, ebp
    shl eax, cl
    test [rbx + Hy41Ctx.engram_active_mask], eax
    jnz .lm_eng_set
.lm_eng_none:
    mov ebp, -1
.lm_eng_set:
    mov [rsp + 44], ebp

    mov dword [rsp + 36], 0         ; pos0 = 0
.lm_chunk_lp:
    mov r13d, [rsp + 36]            ; pos0
    mov r14d, [rsp + 0]
    sub r14d, r13d                  ; rem
    jbe .lm_layer_end
    mov eax, [rbx + Hy41Ctx.pf_chunk]
    cmp r14d, eax
    cmova r14d, eax                 ; B = min(pf_chunk, rem)
    mov [rsp + 40], r14d

    ; Host Engram hash + SSD read for this layer's active Engram module (if any)
    mov ebp, [rsp + 44]
    test ebp, ebp
    js .lm_no_eng
    ; Sync GPU before overwriting shared eng_raw_va/eng_live_va
    call hy41_sync_or_abort
    PROF_MARK
    imul r15, rbp, (HY41_MAX_PF_CHUNK * 4)
    add r15, [rbx + Hy41Ctx.eng_live_va]
    sub rsp, 32
    mov [rsp + 0], ebp              ; mod_idx
    lea rax, [rbx + Hy41Ctx.eng_row_ids]
    mov [rsp + 8], rax
    mov [rsp + 16], r15
    lea rdi, [rbx + Hy41Ctx.engram_hash]
    mov rsi, [rbx + Hy41Ctx.engram_lookup]
    mov rdx, [rbx + Hy41Ctx.hist_buf]
    mov ecx, r13d                   ; hist_len = pos0
    lea r8, [rdx + r13*4]           ; toks = &hist_buf[pos0]
    mov r9d, r14d                   ; n_toks = B
    call hy41_engram_hash_batch
    add rsp, 32

    imul rcx, rbp, (HY41_MAX_PF_CHUNK * 16 * 98)
    add rcx, [rbx + Hy41Ctx.eng_raw_va]
    imul rax, rbp, Hy41EngramTable_size
    lea rdi, [rbx + Hy41Ctx.engram_tables + rax]
    lea rsi, [rbx + Hy41Ctx.eng_row_ids]
    mov edx, r14d
    shl edx, 4                      ; B * 16
    call hy41_engram_table_read_rows
    test eax, eax
    js .lm_restore_ret
    PROF_ACC HY41_P_ENG_IO, 0
.lm_no_eng:

    ; Point ctx.x_hc_va -> lm_xhc_va[pos0] and run Layer L on chunk [pos0 .. pos0+B-1]
    imul rax, r13, (4 * HY41_HIDDEN * 4)
    add rax, [rbx + Hy41Ctx.lm_xhc_va]
    mov [rbx + Hy41Ctx.x_hc_va], rax

    ; want_logits = 1 on the last chunk so DFly2.1 saves sparse picks on L25..41
    xor r8d, r8d
    lea eax, [r13d + r14d]
    cmp eax, [rsp + 0]
    sete r8b

    mov rdi, rbx
    mov esi, r12d                   ; L
    mov edx, r14d                   ; B
    mov ecx, r13d                   ; pos0
    call hy41_run_one_layer
    test eax, eax
    js .lm_restore_ret

    mov eax, [rsp + 40]
    add [rsp + 36], eax
    jmp .lm_chunk_lp

.lm_layer_end:
    ; Sync after dense Layer 0 so karg_ring_va never wraps on long prompts
    test r12d, r12d
    jnz .lm_next_layer
    call hy41_sync_or_abort
.lm_next_layer:
    inc dword [rsp + 32]
    jmp .lm_layer_lp

.lm_layers_done:
    mov dword [rbx + Hy41Ctx.lm_prefill_active], 0

    ; --- Step 2: Final hc_head + model.norm + lm_head on last token (n_toks - 1) ---
    mov eax, [rsp + 0]
    dec eax
    imul rax, rax, (4 * HY41_HIDDEN * 4)
    add rax, [rbx + Hy41Ctx.lm_xhc_va]
    mov [rbx + Hy41Ctx.x_hc_va], rax

    mov rdi, rbx
    mov esi, 1                      ; B = 1 (&x_hc[0] is last token)
    mov edx, 1                      ; want_logits = 1
    mov ecx, [rsp + 0]              ; prof_b = n_toks (attribute to PF_ms)
    call hy41_run_final_head

    ; Fall through to restore orig_x_hc_va and return eax
.lm_restore_ret:
    mov dword [rbx + Hy41Ctx.lm_prefill_active], 0
    mov rcx, [rsp + 16]
    mov [rbx + Hy41Ctx.x_hc_va], rcx
    jmp .lm_ret

    ; Chunk-major fallback (n_toks <= pf_chunk, pf_chunk <= 1, pp2, or resident Halo)
.lm_chunk_fallback:
    xor r13d, r13d                  ; pos0 = 0
.fb_lp:
    mov r14d, [rsp + 0]
    sub r14d, r13d                  ; rem
    jbe .lm_err_param
    mov eax, [rbx + Hy41Ctx.pf_chunk]
    cmp r14d, eax
    cmova r14d, eax                 ; B = min(pf_chunk, rem)
    xor r8d, r8d
    lea ecx, [r13d + r14d]
    cmp ecx, [rsp + 0]
    sete r8b                        ; want_logits = 1 on last chunk

    mov rdi, rbx
    mov rsi, [rsp + 8]
    lea rsi, [rsi + r13*4]
    mov edx, r14d
    mov ecx, r13d
    call hy41_step_batch
    test eax, eax
    js .lm_ret
    add r13d, r14d
    cmp r13d, [rsp + 0]
    jb .fb_lp
    jmp .lm_ret

.lm_err_param:
    mov eax, HY41_ERR_PARAM
    jmp .lm_ret
.lm_err_seq:
    mov eax, HY41_ERR_SEQ
    jmp .lm_ret
.lm_err_kfd:
    mov eax, HY41_ERR_KFD
.lm_ret:
    add rsp, 72
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; void hy41_rollback_pos(Hy41Ctx *ctx [rdi], u32 new_pos [esi])
; Rolls back sparse indexer pooled group counts after speculative rejection.
; ============================================================================
hy41_rollback_pos:
    mov eax, esi
    shr eax, 2                      ; new_pos >> 2
    xor ecx, ecx
.rb_lp:
    cmp ecx, HY41_N_LAYERS
    jae .rb_done
    mov [rdi + Hy41Ctx.idx_pooled_cnt + rcx*4], eax
    inc ecx
    jmp .rb_lp
.rb_done:
    ret

; ============================================================================
; i32 hy41_dfly_draft(Hy41Ctx *ctx [rdi], u32 t1 [esi], u32 cur_pos [edx],
;                     u32 acc_slot [ecx], u32 n_draft [r8d], u32 *out_ids [r9])
; Runs the 5-layer DFly2.1 speculative drafter + batched lm_head + 7-step
; rank-128 logit_correction in ONE unbroken GPU submission (1 kfd_sync).
; Writes out_ids[0] = t1, out_ids[1..n_draft] = drafted tokens. Returns n_draft.
; ============================================================================
hy41_dfly_draft:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 56
    ; Locals:
    ;   [rsp+0]  = t1 (u32)
    ;   [rsp+4]  = cur_pos (u32)
    ;   [rsp+8]  = acc_slot (u32)
    ;   [rsp+12] = n_draft (u32, 1..7)
    ;   [rsp+16] = out_ids (u32*)
    ;   [rsp+24] = idx (Hy41PackIndex*)
    ;   [rsp+32] = dfly (Hy41DflyIndex*)
    ;   [rsp+40] = li / s loop counter (u32)
    mov rbx, rdi
    mov [rsp + 0], esi
    mov [rsp + 4], edx
    mov [rsp + 8], ecx
    mov [rsp + 12], r8d
    mov [rsp + 16], r9
    mov r12, [rbx + Hy41Ctx.idx]
    mov [rsp + 24], r12
    lea r13, [r12 + Hy41PackIndex.dfly]
    mov [rsp + 32], r13

    ; 1. Embed [t1, HY41_DFLY_MASK_ID] -> dfly_e_va[2, 3072] (hc_mult = 1)
    mov rax, [rbx + Hy41Ctx.dfly_tok_ids_va]
    mov [rax + 0], esi
    mov dword [rax + 4], HY41_DFLY_MASK_ID

    lea r14, [r12 + Hy41PackIndex.embed_tokens]
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.dfly_e_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.dfly_tok_ids_va]
    mov [rax + 0x08], rcx
    mov rcx, [r14 + Hy41StqLin.trellis_va]
    mov [rax + 0x10], rcx
    mov rcx, [r14 + Hy41StqLin.suh_va]
    mov [rax + 0x18], rcx
    mov rcx, [r14 + Hy41StqLin.svh_va]
    mov [rax + 0x20], rcx
    mov dword [rax + 0x28], HY41_HIDDEN
    mov dword [rax + 0x2C], HY41_VOCAB
    mov dword [rax + 0x30], 2       ; B = 2 ([t1, mask])
    mov dword [rax + 0x34], 1       ; hc_mult = 1
    movzx edx, word [r14 + Hy41StqLin.rate_n]
    mov [rax + 0x38], edx
    mov r8d, HY41_SPEC1_N80_MULT
    mov r9d, HY41_SPEC1_N80_MASK
    cmp edx, 96
    jne .df_em_mm
    mov r8d, HY41_SPEC1_N96_MULT
    mov r9d, HY41_SPEC1_N96_MASK
.df_em_mm:
    mov [rax + 0x3C], r8d
    mov [rax + 0x40], r9d
    mov dword [rax + 0x44], HY41_SPEC1_WIN_MASK
    movzx edx, word [r14 + Hy41StqLin.tile_order]
    mov [rax + 0x48], edx
    mov dword [rax + 0x4C], 0
    mov qword [rax + 0x50], 0
    mov rdi, [rbx + Hy41Ctx.k_embed_spec1]
    mov rsi, rax
    mov edx, (2 * (HY41_HIDDEN / 128) * 256)
    mov ecx, 256
    mov r8d, 512
    mov r9d, 1
    call kfd_enqueue

    ; 2. mtp_fusion: pair_rms_concat(e0, h_final[acc_slot], enorm, hnorm) -> dfly_pair_va[6144]
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.dfly_pair_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.dfly_e_va]
    mov [rax + 0x08], rcx           ; a = e0
    mov ecx, [rsp + 8]              ; acc_slot
    imul rcx, rcx, (HY41_HIDDEN * 4)
    add rcx, [rbx + Hy41Ctx.dfly_h_verify_va]
    mov [rax + 0x10], rcx           ; b = h_final
    mov rcx, [r13 + Hy41DflyIndex.enorm + Hy41DenseRef.gpu_va]
    mov [rax + 0x18], rcx
    mov rcx, [r13 + Hy41DflyIndex.hnorm + Hy41DenseRef.gpu_va]
    mov [rax + 0x20], rcx
    mov dword [rax + 0x3C], 1       ; mode 1 = pair_rms_concat
    mov rdi, [rbx + Hy41Ctx.k_dfly]
    mov rsi, rax
    mov edx, (2 * 256)
    mov ecx, 256
    mov r8d, 64
    mov r9d, 1
    call kfd_enqueue

    ; 3. f = eh_proj(dfly_pair_va, B=1) -> dfly_f_va[3072]
    mov rdi, rbx
    lea rsi, [r13 + Hy41DflyIndex.eh_proj]
    mov rdx, [rbx + Hy41Ctx.dfly_pair_va]
    mov rcx, [rbx + Hy41Ctx.dfly_f_va]
    mov r8d, 1
    call enqueue_stq_lin

    ; 4. fuse012(e, f, gate0, gate1, gate2) -> dfly_x_va[n_draft, 3072]
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.dfly_x_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.dfly_e_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.dfly_f_va]
    mov [rax + 0x10], rcx
    mov rcx, [r13 + Hy41DflyIndex.gate0 + Hy41DenseRef.gpu_va]
    mov [rax + 0x18], rcx
    mov rcx, [r13 + Hy41DflyIndex.gate1 + Hy41DenseRef.gpu_va]
    mov [rax + 0x20], rcx
    mov rcx, [r13 + Hy41DflyIndex.gate2 + Hy41DenseRef.gpu_va]
    mov [rax + 0x28], rcx
    mov ecx, [rsp + 12]             ; q = n_draft
    mov [rax + 0x30], ecx
    mov dword [rax + 0x3C], 0       ; mode 0 = fuse012
    mov edx, ecx
    shl edx, 8
    mov rdi, [rbx + Hy41Ctx.k_dfly]
    mov rsi, rax
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; Layer 0 initial input_layernorm(dfly_x_va) -> h_norm_va[n_draft, 3072]
    lea r14, [r13 + Hy41DflyIndex.layers]
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.h_norm_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.dfly_x_va]
    mov [rax + 0x08], rcx
    mov qword [rax + 0x10], 0       ; y = 0
    mov rcx, [r14 + Hy41DflyLayer.input_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x18], rcx
    mov ecx, [rsp + 12]
    mov [rax + 0x30], ecx           ; B = n_draft
    mov dword [rax + 0x34], 0       ; write_sum = 0
    mov dword [rax + 0x3C], 2       ; mode 2 = add_rms
    mov edx, ecx
    shl edx, 8
    mov rdi, [rbx + Hy41Ctx.k_dfly]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 64
    mov r9d, 1
    call kfd_enqueue

    ; 5. 5 Draft Decoder Layers (li = 0..4)
    mov dword [rsp + 40], 0
.df_lyr_lp:
    mov eax, [rsp + 40]
    cmp eax, HY41_DFLY_LAYERS
    jae .df_head
    imul rax, rax, Hy41DflyLayer_size
    lea r14, [r13 + Hy41DflyIndex.layers + rax] ; r14 = Hy41DflyLayer*
    mov r15d, [r14 + Hy41DflyLayer.target_layer] ; r15d = T_L in {25,29,33,37,41}

    ; q_a -> q_a_norm -> q_b -> q_rope
    mov rdi, rbx
    lea rsi, [r14 + Hy41DflyLayer.q_a_proj]
    mov rdx, [rbx + Hy41Ctx.h_norm_va]
    mov rcx, [rbx + Hy41Ctx.q_a_va]
    mov r8d, [rsp + 12]
    call enqueue_stq_lin

    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.q_resid_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.q_a_va]
    mov [rax + 0x08], rcx
    mov rcx, [r14 + Hy41DflyLayer.q_a_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x10], rcx
    mov ecx, [rsp + 12]
    mov [rax + 0x28], ecx
    mov dword [rax + 0x34], 0       ; mode 0 = q_a_norm
    mov edx, ecx
    shl edx, 8
    mov rdi, [rbx + Hy41Ctx.k_mla_prep]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 64
    mov r9d, 1
    call kfd_enqueue

    mov rdi, rbx
    lea rsi, [r14 + Hy41DflyLayer.q_b_proj]
    mov rdx, [rbx + Hy41Ctx.q_resid_va]
    mov rcx, [rbx + Hy41Ctx.q_full_va]
    mov r8d, [rsp + 12]
    call enqueue_stq_lin

    ; kv_a -> kv_norm_rope_store into target KV[T_L] at cur_pos..cur_pos+n_draft-1
    sub rsp, 32
    mov dword [rsp + 0], 576
    mov dword [rsp + 8], HY41_HIDDEN
    mov dword [rsp + 16], 0
    mov rdi, rbx
    mov rsi, [rbx + Hy41Ctx.kv_a_va]
    mov rdx, [rbx + Hy41Ctx.h_norm_va]
    mov rcx, [r14 + Hy41DflyLayer.kv_a_proj + Hy41DenseRef.gpu_va]
    xor r8d, r8d
    mov r9d, [rsp + 32 + 12]
    call enqueue_bf16_gemm
    add rsp, 32

    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.c_kv_va + r15*8]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.k_pe_va + r15*8]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.kv_a_va]
    mov [rax + 0x10], rcx
    mov rcx, [r14 + Hy41DflyLayer.kv_a_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x18], rcx
    mov rcx, [rbx + Hy41Ctx.freqs_10m_va]
    mov [rax + 0x20], rcx
    mov ecx, [rsp + 12]
    mov [rax + 0x28], ecx           ; B
    mov edx, [rsp + 4]
    mov [rax + 0x2C], edx           ; p0 = cur_pos
    mov dword [rax + 0x30], 0       ; win = 0 (sparse)
    mov dword [rax + 0x34], 1       ; mode 1 = kv_norm_rope_store
    mov edx, ecx
    shl edx, 8
    mov rdi, [rbx + Hy41Ctx.k_mla_prep]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 64
    mov r9d, 1
    call kfd_enqueue

    ; q_rope (H = 32, log2_H = 5, freqs_10m, p0 = cur_pos)
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.q_full_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.freqs_10m_va]
    mov [rax + 0x08], rcx
    mov ecx, [rsp + 12]
    mov [rax + 0x28], ecx
    mov edx, [rsp + 4]
    mov [rax + 0x2C], edx
    mov dword [rax + 0x30], 5       ; log2(32)
    mov dword [rax + 0x34], 2       ; mode 2 = q_rope
    mov edx, ecx
    shl edx, 10                     ; B * 32 * 32
    mov rdi, [rbx + Hy41Ctx.k_mla_prep]
    mov rsi, rax
    mov ecx, 32
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; q_absorb (BF16 WMMA when B >= 2, coalesced Wave32 when B == 1)
    cmp dword [rsp + 12], 1
    jne .df_qa_wmma
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.q_lat_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.q_full_va]
    mov [rax + 0x08], rcx
    mov rcx, [r14 + Hy41DflyLayer.kv_b_bf16_va]
    mov [rax + 0x10], rcx
    mov dword [rax + 0x20], 1
    mov dword [rax + 0x24], 32
    mov dword [rax + 0x28], 5
    mov dword [rax + 0x2C], 0
    mov rdi, [rbx + Hy41Ctx.k_mla_absorb]
    mov rsi, rax
    mov edx, (32 * 512 * 32)
    mov ecx, 32
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue
    jmp .df_qa_ok
.df_qa_wmma:
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.q_lat_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.q_full_va]
    mov [rax + 0x08], rcx
    mov rcx, [r14 + Hy41DflyLayer.kv_b_bf16_va]
    mov [rax + 0x10], rcx
    mov qword [rax + 0x18], 0
    mov qword [rax + 0x20], 0
    mov ecx, [rsp + 12]
    mov [rax + 0x28], ecx           ; M = n_draft
    mov dword [rax + 0x2C], 512
    mov dword [rax + 0x30], 192
    mov dword [rax + 0x34], 32      ; G = 32
    mov dword [rax + 0x38], (32 * 256 * 4)
    mov dword [rax + 0x3C], 1024
    mov dword [rax + 0x40], (32 * 512 * 4)
    mov dword [rax + 0x44], 2048
    mov dword [rax + 0x48], 458752
    mov dword [rax + 0x4C], 0
    mov qword [rax + 0x50], 0
    mov qword [rax + 0x58], 0
    mov rdi, [rbx + Hy41Ctx.k_bf16_wmma]
    mov rsi, rax
    mov edx, (32 * 1 * 8 * 128)     ; G=32 * ceil(7/32)=1 * (512/64)=8 * 128
    mov ecx, 128
    mov r8d, 7680
    mov r9d, 1
    call kfd_enqueue
.df_qa_ok:

    ; Optional sparse picks prep when dfly_picks_valid != 0
    cmp dword [rbx + Hy41Ctx.dfly_picks_valid], 0
    je .df_attn
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.dfly_picks_va]
    mov [rax + 0x00], rcx
    mov ecx, [rsp + 40]             ; li
    shl ecx, 3
    add ecx, [rsp + 8]              ; li * 8 + acc_slot
    shl rcx, 11                     ; * 2048
    add rcx, [rbx + Hy41Ctx.dfly_picks_verify_va]
    mov [rax + 0x08], rcx
    mov ecx, [rsp + 4]
    mov [rax + 0x30], ecx           ; cur_pos
    mov ecx, [rsp + 12]
    mov [rax + 0x34], ecx           ; q
    mov dword [rax + 0x3C], 5       ; mode 5 = prep_picks
    mov rdi, [rbx + Hy41Ctx.k_dfly]
    mov rsi, rax
    mov edx, 256
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

.df_attn:
    ; FlashMLA attention over target KV[T_L][0..cur_pos-1] + draft KV[cur_pos..cur_pos+q-1]
    xor r11d, r11d                  ; split_shift = 0
    cmp dword [rsp + 4], 64
    jb .df_sp_ok
    mov r11d, 2                     ; 4-way FlashDecode for cur_pos >= 64
.df_sp_ok:
    push r11
    mov rdi, rbx
    call alloc_karg
    pop r11
    mov rcx, [rbx + Hy41Ctx.u_lat_va]
    xor r8d, r8d
    test r11d, r11d
    jz .df_adst_ok
    mov rcx, [rbx + Hy41Ctx.split_buf_va]
    lea r8, [rcx + (8 * 1024 * 1024)]
.df_adst_ok:
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.q_lat_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.q_full_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Hy41Ctx.c_kv_va + r15*8]
    mov [rax + 0x18], rcx
    mov rcx, [rbx + Hy41Ctx.k_pe_va + r15*8]
    mov [rax + 0x20], rcx
    mov rcx, [r14 + Hy41DflyLayer.sink_f32_va]
    mov [rax + 0x28], rcx
    xor r9d, r9d
    xor r10d, r10d
    cmp dword [rbx + Hy41Ctx.dfly_picks_valid], 0
    je .df_asel_ok
    mov r9, [rbx + Hy41Ctx.dfly_picks_va]
    mov r10d, HY41_DFLY_PICKS_N
.df_asel_ok:
    mov [rax + 0x30], r9
    mov [rax + 0x38], r8
    mov ecx, [rsp + 12]
    mov [rax + 0x40], ecx           ; B = n_draft
    mov dword [rax + 0x44], 32      ; H = 32
    mov dword [rax + 0x48], 5       ; log2_H = 5
    mov edx, [rsp + 4]
    mov [rax + 0x4C], edx           ; p0 = cur_pos
    mov dword [rax + 0x50], 0       ; win = 0
    mov [rax + 0x54], r10d          ; n_sel
    mov [rax + 0x58], r11d          ; split_shift
    mov dword [rax + 0x5C], 0
    ; grid_x = B * 2 * (1 << split_shift) * 256
    mov edx, ecx
    shl edx, 1                      ; B * (32/16)
    mov ecx, r11d
    shl edx, cl
    shl edx, 8
    push r11
    mov rdi, [rbx + Hy41Ctx.k_mla_attn_wmma]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 27648
    mov r9d, 1
    call kfd_enqueue
    pop r11

    test r11d, r11d
    jz .df_att_done
    push r11
    mov rdi, rbx
    call alloc_karg
    pop r11
    mov rcx, [rbx + Hy41Ctx.u_lat_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.split_buf_va]
    mov [rax + 0x08], rcx
    lea rcx, [rcx + (8 * 1024 * 1024)]
    mov [rax + 0x10], rcx
    mov edx, [rsp + 12]
    mov [rax + 0x18], edx           ; B
    mov dword [rax + 0x1C], 32      ; H
    mov dword [rax + 0x20], 5       ; log2_H
    mov r10d, 1
    mov ecx, r11d
    shl r10d, cl
    mov [rax + 0x24], r10d          ; split_kv
    mov dword [rax + 0x28], 7       ; mode 7
    mov dword [rax + 0x2C], 0
    mov rcx, [r14 + Hy41DflyLayer.sink_f32_va]
    mov [rax + 0x30], rcx
    mov qword [rax + 0x38], 0
    shl edx, 13                     ; B * 32 * 256
    mov rdi, [rbx + Hy41Ctx.k_aux]
    mov rsi, rax
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue
.df_att_done:

    ; linear_gate -> v_absorb_gate -> o_proj -> post_proj_norm
    mov rdi, rbx
    lea rsi, [r14 + Hy41DflyLayer.linear_gate]
    mov rdx, [rbx + Hy41Ctx.h_norm_va]
    mov rcx, [rbx + Hy41Ctx.gate_buf_va]
    mov r8d, [rsp + 12]
    call enqueue_stq_lin

    cmp dword [rsp + 12], 1
    jne .df_va_wmma
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.v_gated_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.u_lat_va]
    mov [rax + 0x08], rcx
    mov rcx, [r14 + Hy41DflyLayer.kv_b_bf16_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Hy41Ctx.gate_buf_va]
    mov [rax + 0x18], rcx
    mov dword [rax + 0x20], 1
    mov dword [rax + 0x24], 32
    mov dword [rax + 0x28], 5
    mov dword [rax + 0x2C], 1
    mov rdi, [rbx + Hy41Ctx.k_mla_absorb]
    mov rsi, rax
    mov edx, (32 * 256 * 32)
    mov ecx, 32
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue
    jmp .df_va_ok
.df_va_wmma:
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.v_gated_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.u_lat_va]
    mov [rax + 0x08], rcx
    mov rcx, [r14 + Hy41DflyLayer.kv_b_bf16_va]
    add rcx, 196608
    mov [rax + 0x10], rcx
    mov qword [rax + 0x18], 0
    mov rcx, [rbx + Hy41Ctx.gate_buf_va]
    mov [rax + 0x20], rcx
    mov ecx, [rsp + 12]
    mov [rax + 0x28], ecx
    mov dword [rax + 0x2C], 256
    mov dword [rax + 0x30], 512
    mov dword [rax + 0x34], 32
    mov dword [rax + 0x38], (32 * 512 * 4)
    mov dword [rax + 0x3C], 2048
    mov dword [rax + 0x40], (32 * 256 * 4)
    mov dword [rax + 0x44], 1024
    mov dword [rax + 0x48], 458752
    mov dword [rax + 0x4C], 0
    mov qword [rax + 0x50], 0
    mov qword [rax + 0x58], 0
    mov rdi, [rbx + Hy41Ctx.k_bf16_wmma]
    mov rsi, rax
    mov edx, (32 * 1 * 4 * 128)
    mov ecx, 128
    mov r8d, 7680
    mov r9d, 1
    call kfd_enqueue
.df_va_ok:

    mov rdi, rbx
    lea rsi, [r14 + Hy41DflyLayer.o_proj]
    mov rdx, [rbx + Hy41Ctx.v_gated_va]
    mov rcx, [rbx + Hy41Ctx.sub_out_va]
    mov r8d, [rsp + 12]
    call enqueue_stq_lin

    ; post_proj_norm(sub_out) -> eng_v_va[n_draft, 3072]
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.eng_v_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.sub_out_va]
    mov [rax + 0x08], rcx
    mov qword [rax + 0x10], 0
    mov rcx, [r14 + Hy41DflyLayer.post_proj_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x18], rcx
    mov ecx, [rsp + 12]
    mov [rax + 0x30], ecx
    mov dword [rax + 0x34], 0
    mov dword [rax + 0x3C], 2
    mov edx, ecx
    shl edx, 8
    mov rdi, [rbx + Hy41Ctx.k_dfly]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 64
    mov r9d, 1
    call kfd_enqueue

    ; dfly_x += eng_v_va; h_norm = RMSNorm(dfly_x, post_attn_norm)
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.h_norm_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Hy41Ctx.dfly_x_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.eng_v_va]
    mov [rax + 0x10], rcx
    mov rcx, [r14 + Hy41DflyLayer.post_attn_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x18], rcx
    mov ecx, [rsp + 12]
    mov [rax + 0x30], ecx
    mov dword [rax + 0x34], 1       ; write_sum = 1
    mov dword [rax + 0x3C], 2
    mov edx, ecx
    shl edx, 8
    mov rdi, [rbx + Hy41Ctx.k_dfly]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 64
    mov r9d, 1
    call kfd_enqueue

    ; Dense SwiGLU MLP: 3072 -> 9216 -> 3072
    mov rdi, rbx
    lea rsi, [r14 + Hy41DflyLayer.mlp_gate]
    mov rdx, [rbx + Hy41Ctx.h_norm_va]
    mov rcx, [rbx + Hy41Ctx.dense_g_va]
    mov r8d, [rsp + 12]
    call enqueue_stq_lin

    mov rdi, rbx
    lea rsi, [r14 + Hy41DflyLayer.mlp_up]
    mov rdx, [rbx + Hy41Ctx.h_norm_va]
    mov rcx, [rbx + Hy41Ctx.dense_u_va]
    mov r8d, [rsp + 12]
    call enqueue_stq_lin

    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.dense_g_va]
    mov [rax + 0x00], rcx
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.dense_u_va]
    mov [rax + 0x10], rcx
    mov edx, [rsp + 12]
    imul edx, edx, HY41_DFLY_INTER
    mov [rax + 0x18], edx
    mov dword [rax + 0x28], 0       ; k_aux mode 0 = unclamped SwiGLU
    shr edx, 2
    add edx, 255
    shr edx, 8
    shl edx, 8
    mov rdi, [rbx + Hy41Ctx.k_aux]
    mov rsi, rax
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    mov rdi, rbx
    lea rsi, [r14 + Hy41DflyLayer.mlp_down]
    mov rdx, [rbx + Hy41Ctx.dense_g_va]
    mov rcx, [rbx + Hy41Ctx.sub_out_va]
    mov r8d, [rsp + 12]
    call enqueue_stq_lin

    ; Fused dfly_x += sub_out + next layer input_norm (or final_norm -> dfly_hf_va on li == 4)
    mov rdi, rbx
    call alloc_karg
    mov edx, [rsp + 40]
    cmp edx, (HY41_DFLY_LAYERS - 1)
    je .df_fin_norm
    mov rcx, [rbx + Hy41Ctx.h_norm_va]
    mov [rax + 0x00], rcx
    lea r15, [r14 + Hy41DflyLayer_size]
    mov rcx, [r15 + Hy41DflyLayer.input_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x18], rcx
    mov dword [rax + 0x34], 1       ; write_sum = 1
    jmp .df_nrm_go
.df_fin_norm:
    mov rcx, [rbx + Hy41Ctx.dfly_hf_va]
    mov [rax + 0x00], rcx
    mov rcx, [r13 + Hy41DflyIndex.final_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x18], rcx
    mov dword [rax + 0x34], 0       ; no need to write back dfly_x on final layer
.df_nrm_go:
    mov rcx, [rbx + Hy41Ctx.dfly_x_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.sub_out_va]
    mov [rax + 0x10], rcx
    mov ecx, [rsp + 12]
    mov [rax + 0x30], ecx
    mov dword [rax + 0x3C], 2
    mov edx, ecx
    shl edx, 8
    mov rdi, [rbx + Hy41Ctx.k_dfly]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 64
    mov r9d, 1
    call kfd_enqueue

    inc dword [rsp + 40]
    jmp .df_lyr_lp

.df_head:
    ; 6. Batched target lm_head(dfly_hf_va, B = n_draft) -> dfly_logits_va[n_draft, 120832]
    mov rdi, rbx
    lea rsi, [r12 + Hy41PackIndex.lm_head]
    mov rdx, [rbx + Hy41Ctx.dfly_hf_va]
    mov rcx, [rbx + Hy41Ctx.dfly_logits_va]
    mov r8d, [rsp + 12]
    call enqueue_stq_lin

    ; 7. Sequential rank-128 logit_correction for s = 0..n_draft-1 on GPU
    mov dword [rsp + 40], 0
.df_lc_lp:
    mov eax, [rsp + 40]
    cmp eax, [rsp + 12]
    jae .df_sync

    ; 7a. pair_rms_concat(hf[s], prev_e, lc_hidden_norm, lc_embed_norm) -> dfly_pair_va[6144]
    ;     Exact order: hidden_norm FIRST, embed_norm SECOND.
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.dfly_pair_va]
    mov [rax + 0x00], rcx
    mov ecx, [rsp + 40]
    imul rcx, rcx, (HY41_HIDDEN * 4)
    add rcx, [rbx + Hy41Ctx.dfly_hf_va]
    mov [rax + 0x08], rcx           ; a = hf[s]
    mov rcx, [rbx + Hy41Ctx.dfly_e_va]
    mov [rax + 0x10], rcx           ; b = prev_e (e0 on s=0, embed(best_{s-1}) on s>0)
    mov rcx, [r13 + Hy41DflyIndex.lc_hidden_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x18], rcx
    mov rcx, [r13 + Hy41DflyIndex.lc_embed_norm + Hy41DenseRef.gpu_va]
    mov [rax + 0x20], rcx
    mov dword [rax + 0x3C], 1       ; mode 1 = pair_rms_concat
    mov rdi, [rbx + Hy41Ctx.k_dfly]
    mov rsi, rax
    mov edx, (2 * 256)
    mov ecx, 256
    mov r8d, 64
    mov r9d, 1
    call kfd_enqueue

    ; 7b. lc_gate, lc_up (6144 -> 3072, B = 1)
    mov rdi, rbx
    lea rsi, [r13 + Hy41DflyIndex.lc_gate]
    mov rdx, [rbx + Hy41Ctx.dfly_pair_va]
    mov rcx, [rbx + Hy41Ctx.dense_g_va]
    mov r8d, 1
    call enqueue_stq_lin

    mov rdi, rbx
    lea rsi, [r13 + Hy41DflyIndex.lc_up]
    mov rdx, [rbx + Hy41Ctx.dfly_pair_va]
    mov rcx, [rbx + Hy41Ctx.dense_u_va]
    mov r8d, 1
    call enqueue_stq_lin

    ; 7c. swiglu * slot_scale[s] (N = 3072)
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.dense_g_va]
    mov [rax + 0x00], rcx
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Hy41Ctx.dense_u_va]
    mov [rax + 0x10], rcx
    mov rcx, [r13 + Hy41DflyIndex.lc_slot_scale_f32]
    mov [rax + 0x18], rcx
    mov dword [rax + 0x30], HY41_DFLY_LC_INTER
    mov ecx, [rsp + 40]
    mov [rax + 0x34], ecx           ; slot = s
    mov dword [rax + 0x3C], 3       ; mode 3 = swiglu_scale
    mov rdi, [rbx + Hy41Ctx.k_dfly]
    mov rsi, rax
    mov edx, (((HY41_DFLY_LC_INTER / 4) + 255) / 256) * 256
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; 7d. lc_down (3072 -> 128, B = 1) -> dfly_lc_low_va
    mov rdi, rbx
    lea rsi, [r13 + Hy41DflyIndex.lc_down]
    mov rdx, [rbx + Hy41Ctx.dense_g_va]
    mov rcx, [rbx + Hy41Ctx.dfly_lc_low_va]
    mov r8d, 1
    call enqueue_stq_lin

    ; 7e. lc_out (128 -> 120832, SPEC1 n=96, B = 1) -> dfly_delta_va
    mov rdi, rbx
    lea rsi, [r13 + Hy41DflyIndex.lc_out]
    mov rdx, [rbx + Hy41Ctx.dfly_lc_low_va]
    mov rcx, [rbx + Hy41Ctx.dfly_delta_va]
    mov r8d, 1
    call enqueue_stq_lin

    ; 7f. add_argmax(dfly_logits_va[s], dfly_delta_va) -> dfly_out_ids_va[s]
    mov rdi, rbx
    call alloc_karg
    mov ecx, [rsp + 40]
    lea rdx, [rcx * 4]
    add rdx, [rbx + Hy41Ctx.dfly_out_ids_va]
    mov [rax + 0x00], rdx           ; out_id[s]
    imul rcx, rcx, (HY41_VOCAB * 4)
    add rcx, [rbx + Hy41Ctx.dfly_logits_va]
    mov [rax + 0x08], rcx           ; base[s]
    mov rcx, [rbx + Hy41Ctx.dfly_delta_va]
    mov [rax + 0x10], rcx           ; delta
    mov dword [rax + 0x30], HY41_VOCAB
    mov dword [rax + 0x34], 1       ; B = 1
    mov dword [rax + 0x3C], 4       ; mode 4 = add_argmax
    mov rdi, [rbx + Hy41Ctx.k_dfly]
    mov rsi, rax
    mov edx, 256
    mov ecx, 256
    mov r8d, 64
    mov r9d, 1
    call kfd_enqueue

    ; 7g. If s + 1 < n_draft: embed(dfly_out_ids_va[s]) -> dfly_e_va (prev_e for next slot.)
    mov eax, [rsp + 40]
    inc eax
    cmp eax, [rsp + 12]
    jae .df_lc_nx
    lea r14, [r12 + Hy41PackIndex.embed_tokens]
    mov rdi, rbx
    call alloc_karg
    mov rcx, [rbx + Hy41Ctx.dfly_e_va]
    mov [rax + 0x00], rcx
    mov ecx, [rsp + 40]
    lea rcx, [rcx * 4]
    add rcx, [rbx + Hy41Ctx.dfly_out_ids_va]
    mov [rax + 0x08], rcx           ; tok_ids = &dfly_out_ids_va[s]
    mov rcx, [r14 + Hy41StqLin.trellis_va]
    mov [rax + 0x10], rcx
    mov rcx, [r14 + Hy41StqLin.suh_va]
    mov [rax + 0x18], rcx
    mov rcx, [r14 + Hy41StqLin.svh_va]
    mov [rax + 0x20], rcx
    mov dword [rax + 0x28], HY41_HIDDEN
    mov dword [rax + 0x2C], HY41_VOCAB
    mov dword [rax + 0x30], 1       ; B = 1
    mov dword [rax + 0x34], 1       ; hc_mult = 1
    movzx edx, word [r14 + Hy41StqLin.rate_n]
    mov [rax + 0x38], edx
    mov r8d, HY41_SPEC1_N80_MULT
    mov r9d, HY41_SPEC1_N80_MASK
    cmp edx, 96
    jne .df_e2_mm
    mov r8d, HY41_SPEC1_N96_MULT
    mov r9d, HY41_SPEC1_N96_MASK
.df_e2_mm:
    mov [rax + 0x3C], r8d
    mov [rax + 0x40], r9d
    mov dword [rax + 0x44], HY41_SPEC1_WIN_MASK
    movzx edx, word [r14 + Hy41StqLin.tile_order]
    mov [rax + 0x48], edx
    mov dword [rax + 0x4C], 0
    mov qword [rax + 0x50], 0
    mov rdi, [rbx + Hy41Ctx.k_embed_spec1]
    mov rsi, rax
    mov edx, ((HY41_HIDDEN / 128) * 256)
    mov ecx, 256
    mov r8d, 512
    mov r9d, 1
    call kfd_enqueue

.df_lc_nx:
    inc dword [rsp + 40]
    jmp .df_lc_lp

.df_sync:
    call kfd_sync
    test rax, rax
    js kfd_batch_abort

    ; Copy out_ids[0] = t1, out_ids[1..n_draft] = dfly_out_ids_va[0..n_draft-1]
    mov rdi, [rsp + 16]
    mov eax, [rsp + 0]
    mov [rdi], eax
    mov rsi, [rbx + Hy41Ctx.dfly_out_ids_va]
    mov ecx, [rsp + 12]
    xor edx, edx
.df_cp:
    cmp edx, ecx
    jae .df_ret
    mov eax, [rsi + rdx*4]
    mov [rdi + rdx*4 + 4], eax
    inc edx
    jmp .df_cp

.df_ret:
    mov eax, [rsp + 12]
    add rsp, 56
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

section .note.GNU-stack noalloc noexec nowrite progbits
