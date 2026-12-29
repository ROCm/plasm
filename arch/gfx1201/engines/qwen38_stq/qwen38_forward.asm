; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/qwen38_stq/qwen38_forward.asm
; Zero-Libc Forward Engine for Qwen3.8-Flash-Next-Sushi-STQ (qwen4_exp).
;
; Supports:
;   - 48 layers (36 GDN 16K/48V sigmoid-gate + 12 Full Attn/QSA 24Q/2KV YaRN 4x)
;   - Layer 1 PLE n-gram (3-gram x 8-head = 16x160 from ngram_table.bin, 0 GiB VRAM)
;   - 512 routed experts (top-10 softmax): PAIR1 (2bpw) AND SPEC1 (2.75/4bpw)
;   - Both 100% resident (Strix Halo 128 GB) AND strict 2-hop WsEngine streaming
;     (1x R9700 32 GB: SSD -> Pool B System RAM/GTT -> Pool A VRAM)
;   - Unified decode (B=1) + chunked prefill (B=1..64) using FP16 WMMA for STQ
;     dense projections & PAIR1 MoE
;   - 2-bit Lloyd-Max screened LM head (1940 chunks -> top-64 exact verify)
;   - Optional MTP-1 speculative drafting & verification (SPEC1 n=64 routed experts)
;
; Exports (x86-64 System V ABI, zero libc):
;   q38_ctx_init(ctx, cfg) -> i32 (0 ok, <0 err)
;   q38_ctx_fini(ctx)
;   q38_forward_batch(ctx, tok_ids_u32, n_toks, pos0, do_logits) -> i64 (next_tok or <0 err)
;   q38_mtp_draft(ctx, last_tok_u32, pos) -> i64 (draft_tok or <0 err)
; ============================================================================

bits 64
default rel

%include "kfd_consts.inc"
%include "qwen38_engine.inc"

%define F_GTT_COHERENT      0xA6000002
%define F_GTT_NC            0xA0000002
%define F_GTT_EXEC          0xE6000002
%ifdef GFX1151
; Non-coherent GTT (MTYPE_NC): full L1/L2/MALL caching on Strix Halo APU
; (CPU writes to ple_emb_va are followed by GL2_INV barrier=3 on k_embed_q8)
%define F_GPU_BUF           0xA0000002
%else
%define F_GPU_BUF           0xB0000001
%endif

%define SPEC1_N64_MULT      0x3FED4CEF
%define SPEC1_N64_MASK      0x8FF08FF0
%define SPEC1_N80_MULT      0x8000387B
%define SPEC1_N80_MASK      0x8FE08FF7
%define SPEC1_N96_MULT      0xD0003751
%define SPEC1_N96_MASK      0x8FF98FFF
%define SPEC1_WIN_W15       0x7FFF

extern kfd_alloc
extern kfd_batch_abort
%define kfd_enqueue kfd_enqueue_checked
extern kfd_enqueue
extern kfd_kick
extern kfd_sync
%ifndef GFX1151
extern kfd_hdp_flush
%endif
extern ws_kfd_copy_init
extern ws_kfd_copy_fini
extern q38_weights_load
extern q38_weights_unload
extern q38_weights_prefetch_batch
extern q38_weights_resolve_batch
extern q38_weights_unpin_batch
extern q38_ple_gather_f32

; ============================================================================
; Embedded GPU Kernel Blobs (.rodata)
; ============================================================================
section .rodata
align 256
blob_embed_q8:          incbin "build/k_q38_embed_q8.bin"
blob_embed_q8_sz        equ $ - blob_embed_q8
align 256
blob_q8_gemv:           incbin "build/k_q38_q8_gemv.bin"
blob_q8_gemv_sz         equ $ - blob_q8_gemv
align 256
blob_hc_ops:            incbin "build/k_q38_hc_ops.bin"
blob_hc_ops_sz          equ $ - blob_hc_ops
align 256
blob_gdn_ops:           incbin "build/k_q38_gdn_ops.bin"
blob_gdn_ops_sz         equ $ - blob_gdn_ops
align 256
blob_attn_ops:          incbin "build/k_q38_attn_ops.bin"
blob_attn_ops_sz        equ $ - blob_attn_ops
align 256
blob_moe_ops:           incbin "build/k_q38_moe_ops.bin"
blob_moe_ops_sz         equ $ - blob_moe_ops
align 256
blob_moe_prep_res:      incbin "build/k_q38_moe_prep_res.bin"
blob_moe_prep_res_sz    equ $ - blob_moe_prep_res
align 256
blob_had128_suh:        incbin "build/k_dsv41_had128_suh_batch.bin"
blob_had128_suh_sz      equ $ - blob_had128_suh
align 256
blob_spec1_n64_fast:    incbin "build/k_stq_spec1_n64_fast.bin"
blob_spec1_n64_fast_sz  equ $ - blob_spec1_n64_fast
align 256
blob_spec1_n80_fast:    incbin "build/k_stq_spec1_n80_fast.bin"
blob_spec1_n80_fast_sz  equ $ - blob_spec1_n80_fast
align 256
blob_spec1_n96_fast:    incbin "build/k_stq_spec1_n96_fast.bin"
blob_spec1_n96_fast_sz  equ $ - blob_spec1_n96_fast
align 256
blob_spec1_n80_wmma:    incbin "build/k_stq_spec1_n80_wmma_pf.bin"
blob_spec1_n80_wmma_sz  equ $ - blob_spec1_n80_wmma
align 256
blob_spec1_n96_wmma:    incbin "build/k_stq_spec1_n96_wmma_pf.bin"
blob_spec1_n96_wmma_sz  equ $ - blob_spec1_n96_wmma
align 256
blob_split_reduce:      incbin "build/k_stq_split_reduce.bin"
blob_split_reduce_sz    equ $ - blob_split_reduce
align 256
blob_pair1_moe_gu:      incbin "build/k_stq_pair1_moe_gu.bin"
blob_pair1_moe_gu_sz    equ $ - blob_pair1_moe_gu
align 256
blob_pair1_moe_dn:      incbin "build/k_stq_pair1_moe_dn.bin"
blob_pair1_moe_dn_sz    equ $ - blob_pair1_moe_dn
align 256
blob_pair1_wmma_gu:     incbin "build/k_stq_pair1_wmma_moe_gu.bin"
blob_pair1_wmma_gu_sz   equ $ - blob_pair1_wmma_gu
align 256
blob_pair1_wmma_dn:     incbin "build/k_stq_pair1_wmma_moe_dn.bin"
blob_pair1_wmma_dn_sz   equ $ - blob_pair1_wmma_dn
align 256
blob_spec1_moe_gu:      incbin "build/k_stq_spec1_moe_gu.bin"
blob_spec1_moe_gu_sz    equ $ - blob_spec1_moe_gu
align 256
blob_spec1_moe_dn:      incbin "build/k_stq_spec1_moe_dn.bin"
blob_spec1_moe_dn_sz    equ $ - blob_spec1_moe_dn
align 256
blob_build_head_n80:    incbin "build/k_stq_build_head_2bit_n80.bin"
blob_build_head_n80_sz  equ $ - blob_build_head_n80
align 256
blob_build_head_n96:    incbin "build/k_stq_build_head_2bit.bin"
blob_build_head_n96_sz  equ $ - blob_build_head_n96
align 256
blob_head_screen:       incbin "build/k_stq_head_screen_2bit.bin"
blob_head_screen_sz     equ $ - blob_head_screen
align 256
blob_head_pick:         incbin "build/k_stq_head_pick_toph.bin"
blob_head_pick_sz       equ $ - blob_head_pick
align 256
blob_head_verify_n80:   incbin "build/k_stq_head_verify_n80.bin"
blob_head_verify_n80_sz equ $ - blob_head_verify_n80
align 256
blob_head_verify_n96:   incbin "build/k_stq_head_verify_n96.bin"
blob_head_verify_n96_sz equ $ - blob_head_verify_n96
align 256
blob_stream_copy:       incbin "build/k_stream_copy.bin"
blob_stream_copy_sz     equ $ - blob_stream_copy

; --- Pinned STQ Constant Tables ---
align 16
tbl_pair1_gpu:
    dd 0x58F41BF3, 29, 0x8ED78C13, 0x8EEE8C03   ; n=24
    dd 0x58F41BF3, 29, 0x8ED78C13, 0x8EEE8C03   ; n=26
    dd 0x7AA2BE15, 29, 0x8ED78C13, 0x8ECE8C03   ; n=28
    dd 0x7B229E11, 29, 0x8ED78C13, 0x8ECE8C03   ; n=30
    dd 0x3B22BE15, 29, 0x8ED78C13, 0x8ECE8C03   ; n=32
    dd 0x46C63E17, 13, 0x8F9A8E6E, 0x8E258FFE   ; n=34
    dd 0x46C63E17, 13, 0x8F9A8E6E, 0x8E258FFE   ; n=36
    dd 0x46C63E17, 13, 0x8E6E8F9A, 0x8E258FFE   ; n=38
    dd 0x46C63E17, 13, 0x8F9A8E6E, 0x8E258FFE   ; n=40
    dd 0xF75D60FF, 13, 0x8E6E8F9A, 0x8E258FFE   ; n=42
    dd 0xF75D60FF, 13, 0x8E6E8F9A, 0x8E258FFE   ; n=44
    dd 0xF75D60FF, 13, 0x8E6E8F9A, 0x8E258FFE   ; n=46
    dd 0xF75D60FF, 13, 0x8E6E8F9A, 0x8E258FFE   ; n=48
    dd 0xF75D60FF, 13, 0x8E6E8F9A, 0x8E258FFE   ; n=50
    dd 0xF75D60FF, 13, 0x8E6E8F9A, 0x8E258FFE   ; n=52
    dd 0xF75D60FF, 13, 0x8E6E8F9A, 0x8E258FFE   ; n=54
    dd 0x82439F67, 13, 0x8E6E8F9A, 0x8E258FAE   ; n=56
    dd 0xE2C7FC0D, 13, 0x8F408FB0, 0x8F918F89   ; n=58
    dd 0xE2C7FC0D, 13, 0x8F408FA0, 0x8F118FC9   ; n=60
    dd 0xE2C7FC0D, 13, 0x8F408FA0, 0x8F118FC9   ; n=62
    dd 0xE2C7FC0D, 13, 0x8F408FA0, 0x8F118FC9   ; n=64
tbl_pair1_gpu_sz        equ $ - tbl_pair1_gpu

align 16
tbl_spec1_w15:
    dd 0x84D1CF89, 0x8FE08947, 0x84C1CF49, 0x8FE48A47, 0x84D1CFE9, 0x8FE08A47, 0x84D1CFC9, 0x8FF08B67
    dd 0x84C1CF49, 0x8FE08B47, 0x84C1CF99, 0x8FA08B66, 0x862C1D37, 0x8FF28C50, 0x84641FB7, 0x8FA08C40
    dd 0x846C1FA7, 0x8FE08C80, 0x844C1FD7, 0x8FFE8C98, 0x846C1FA7, 0x8FFE8D10, 0x845C1F77, 0x8FFA8E10
    dd 0x843C1FA7, 0x8FFE8E40, 0x843C1FA7, 0x8FFE8E40, 0x842C1FC7, 0x8FFF8F00, 0x843C1FB7, 0x8FFE8F10
    dd 0x84181FB5, 0x8FE08F80, 0x84081F75, 0x8FFA8F72, 0x84081F75, 0x8FD68FD0, 0x84241F27, 0x8FFC8FC0
    dd 0x84081F73, 0x8FE08F80, 0x84081F75, 0x8FBE8FF0, 0x3FED4CEF, 0x8FE08FE0, 0x3FED4CEF, 0x8FC18FF2
    dd 0x3FED4CEF, 0x8FF08FF0, 0x3FED4CEF, 0x8FE28FF0, 0x3FED4CEF, 0x8FE08FE0, 0x80081B7B, 0x8FF08FC8
    dd 0x80081B7B, 0x8FF48FC0, 0x400036CB, 0x8F448FFF, 0x400036CB, 0x8FE48FFF, 0x400036CB, 0x8F448FF9
    dd 0x8000387B, 0x8FE08FF7, 0x8000387B, 0x8FC08FEE, 0x80003779, 0x8FE88FFE, 0x80003779, 0x8FC88FFC
    dd 0x80003779, 0x8FCA8FFC, 0x80003779, 0x8FCC8FFE, 0x80003879, 0x8FFC8FEF, 0x50003851, 0x8FF98FFF
    dd 0xD0003751, 0x8FF98FFF, 0x50003851, 0x8FF98FF6, 0xD0003931, 0x8FF98FFF, 0xD0003931, 0x8FF98FFA
    dd 0xD0003931, 0x8FF48FFA, 0x300031B1, 0x8FFB8FFC, 0x300031B1, 0x8FFA8FFE, 0x300031B1, 0x8FFB8FFC
    dd 0xC00031F1, 0x8FFE8FFA, 0x400031F1, 0x8FFE8FFE, 0x400031F1, 0x8FFE8FFE, 0x40003931, 0x8FFC8FFC
    dd 0x40003931, 0x8FFC8FFC, 0x40003931, 0x8FF88FFE, 0x40003931, 0x8FF88FFC, 0x80003811, 0x8FFC8FFC
    dd 0x80003811, 0x8FFC8FFC
tbl_spec1_w15_sz        equ $ - tbl_spec1_w15

; YaRN 4x inv_freq / (2*pi) (turns per position, theta=1e7, dim=64, orig_max=262144)
align 16
tbl_yarn_inv_turns:
    dd 0x3E22F983, 0x3DC4F852, 0x3D6E0E78, 0x3D0FDB50, 0x3CADDD3A, 0x3C522187, 0x3BFDF679, 0x3B997803
    dd 0x3B397B35, 0x3AE02BDC, 0x3A877747, 0x3A23B91F, 0x39C5DFE6, 0x396F265A, 0x39108472, 0x389E49BC
    dd 0x382B83F9, 0x37B75FC2, 0x3740B78E, 0x36C5FA9B, 0x36450CFD, 0x35BB1EFF, 0x3524799D, 0x34C6C88A
    dd 0x34703F85, 0x34112E5B, 0x33AF76FD, 0x335410C4, 0x33002681, 0x329AE1B5, 0x323B3059, 0x31E23C30
tbl_yarn_inv_turns_sz   equ $ - tbl_yarn_inv_turns

section .text
global q38_ctx_init
global q38_ctx_fini
global q38_forward_batch
global q38_forward_verify
global q38_prefill_prompt
global q38_ring_commit
global q38_mtp_draft
global q38_prof_reset

; ============================================================================
; Phase profiler (active only when ctx.debug_stats != 0)
; Buckets: 0=ple_io, 1=ple_gpu, 2=hc, 3=gdn_lin, 4=gdn_core, 5=attn_lin,
;          6=attn_core, 7=router_sh, 8=moe_sync_ws, 9=moe_gpu, 10=lm_head, 11=embed
; ============================================================================
q38_prof_reset:
    mov qword [rdi + Q38Ctx.prof_t0], 0
    xor eax, eax
    lea rdi, [rdi + Q38Ctx.prof_ns]
    mov ecx, 12
    rep stosq
    ret

prof_now_ns:
    sub rsp, 24
    mov edi, Q38_CLOCK_MONOTONIC
    lea rsi, [rsp]
    mov eax, Q38_SYS_clock_gettime
    syscall
    mov rax, [rsp]
    imul rax, rax, 1000000000
    add rax, [rsp + 8]
    add rsp, 24
    ret

; prof_mark(ctx [rdi]) - sets ctx.prof_t0 when debug_stats != 0
prof_mark:
    cmp dword [rdi + Q38Ctx.debug_stats], 0
    je .done
    push rdi
    call prof_now_ns
    pop rdi
    mov [rdi + Q38Ctx.prof_t0], rax
.done:
    ret

; prof_acc(ctx [rdi], bucket [esi], do_sync [edx])
prof_acc:
    cmp dword [rdi + Q38Ctx.debug_stats], 0
    je .done
    push rbx
    push r12
    mov rbx, rdi
    mov r12d, esi
    test edx, edx
    jz .no_sync
    call kfd_kick
    call kfd_sync
    test rax, rax
    js kfd_batch_abort
.no_sync:
    call prof_now_ns
    mov rcx, [rbx + Q38Ctx.prof_t0]
    mov [rbx + Q38Ctx.prof_t0], rax
    sub rax, rcx
    add [rbx + Q38Ctx.prof_ns + r12*8], rax
    pop r12
    pop rbx
.done:
    ret

; ============================================================================
; Internal: next_karg(ctx [rdi]) -> rax (256-byte zeroed kernarg VA)
; ============================================================================
next_karg:
    mov eax, [rdi + Q38Ctx.karg_cursor]
    mov ecx, eax
    inc ecx
    and ecx, (Q38_KARG_SLOTS - 1)
    mov [rdi + Q38Ctx.karg_cursor], ecx
    shl rax, 8
    add rax, [rdi + Q38Ctx.gtt_hs_va]
    ; Zero 160 bytes (covers max 144B kernarg)
    push rax
    mov rdi, rax
    xor eax, eax
    mov ecx, 20
    rep stosq
    pop rax
    ret

; See dsv41_weights_load.asm for host-to-GPU staging.
upload_blob:
    mov rax, [rcx]
    mov [rdi], rax
    push rcx
    push rdx
    mov rdi, rax
    mov rcx, rdx
    shr rcx, 3
    rep movsq
    mov rcx, rdx
    and rcx, 7
    rep movsb
    pop rdx
    pop rcx
    mov rax, [rcx]
    add rax, rdx
    add rax, 255
    and rax, ~255
    mov [rcx], rax
    ret

; ============================================================================
; Internal: bump_va(out_va_ptr [rdi], bytes [rsi], cur_va_ptr [rdx])
; ============================================================================
bump_va:
    mov rax, [rdx]
    mov [rdi], rax
    add rax, rsi
    add rax, 255
    and rax, ~255
    mov [rdx], rax
    ret

; ============================================================================
; Internal: dispatch_q8_lin(ctx [rdi], q8 [rsi], out_va [rdx], x_va [rcx],
;                           N [r8d], K [r9d], B [stack+8], out_scale_u32 [stack+16], act_mode [stack+24])
; ============================================================================
dispatch_q8_lin:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                    ; ctx
    mov r12, rsi                    ; Q38Q8Lin*
    mov r13, rdx                    ; out_va
    mov r14, rcx                    ; x_va
    mov r15d, r8d                   ; N
    mov r10d, r9d                   ; K
    mov r11d, [rsp + 48]            ; B
    mov eax, [rsp + 56]             ; out_scale
    mov edx, [rsp + 64]             ; act_mode

    push r10
    push r11
    push rax
    push rdx
    mov rdi, rbx
    call next_karg
    pop rdx
    pop r8                          ; out_scale
    pop r11                         ; B
    pop r10                         ; K

    mov [rax + 0x00], r13           ; out_f32
    mov [rax + 0x08], r14           ; x_f32
    mov rcx, [r12 + Q38Q8Lin.w_va]
    mov [rax + 0x10], rcx
    mov rcx, [r12 + Q38Q8Lin.sc_va]
    mov [rax + 0x18], rcx
    mov rcx, [r12 + Q38Q8Lin.bi_va]
    mov [rax + 0x20], rcx
    mov [rax + 0x28], r15d          ; N
    mov [rax + 0x2C], r10d          ; K
    mov [rax + 0x30], r11d          ; B
    mov ecx, [r12 + Q38Q8Lin.gs]
    mov [rax + 0x34], ecx           ; gs (64 or 128)
    mov [rax + 0x38], r8d           ; out_scale
    mov [rax + 0x3C], edx           ; act_mode

    ; grid_x = ((N + 3) / 4) * ((B + 31) / 32) * 128
    mov edx, r15d
    add edx, 3
    shr edx, 2
    mov ecx, r11d
    add ecx, 31
    shr ecx, 5
    imul edx, ecx
    shl edx, 7

    mov rdi, [rbx + Q38Ctx.k_q8_gemv]
    mov rsi, rax
    mov ecx, 128
    xor r8d, r8d
    mov r9d, 1
    cmp r14, [rbx + Q38Ctx.ple_emb_va]
    jne .q8_enq
    mov r9d, 3                      ; GL2_INV for freshly CPU-written PLE embeddings
.q8_enq:
    call kfd_enqueue

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal: dispatch_stq_lin(ctx [rdi], lin [rsi], out_va [rdx], x_va [rcx],
;                            N [r8d], K [r9d], B [stack+8])
; Dispatches STQ SPEC1 (n=80 or n=96 or n=64):
;   - B <= 4 : k_stq_spec1_n{80,96,64}_fast (direct on-the-fly H128, split_k=1)
;   - B >  4 : k_dsv41_had128_suh_batch -> k_stq_spec1_n{80,96}_wmma_pf (FP16 WMMA)
; ============================================================================
dispatch_stq_lin:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                    ; ctx
    mov r12, rsi                    ; Q38StqLin*
    mov r13, rdx                    ; out_va
    mov r14, rcx                    ; x_va
    mov r15d, r8d                   ; N
    mov ebp, r9d                    ; K
    mov r10d, [rsp + 56]            ; B

    ; Select (mult, mask) from n_rate
    mov eax, [r12 + Q38StqLin.n_rate]
    cmp eax, 96
    je .is_96
    cmp eax, 64
    je .is_64
    mov r8d, SPEC1_N80_MULT
    mov r9d, SPEC1_N80_MASK
    jmp .got_tbl
.is_96:
    mov r8d, SPEC1_N96_MULT
    mov r9d, SPEC1_N96_MASK
    jmp .got_tbl
.is_64:
    mov r8d, SPEC1_N64_MULT
    mov r9d, SPEC1_N64_MASK
.got_tbl:

    cmp r10d, 4
    ja .use_wmma

    ; --- Decode / narrow path (B <= 4): k_stq_spec1_n{80,96,64}_fast (+ dynamic split_k) ---
    ; Pick split_k to saturate CUs on skinny decode projections:
    ;   N <= 640 & K >= 2560 -> split_k = 4; N == 2560 & K >= 2560 -> split_k = 2; else 1
    mov r11d, 1                     ; split_k = 1
    cmp ebp, 2560
    jb .sk_ok
    cmp r15d, 640
    ja .sk_chk2560
    mov r11d, 4
    jmp .sk_ok
.sk_chk2560:
    cmp r15d, 2560
    jne .sk_ok
    mov r11d, 2
.sk_ok:
    push r8
    push r9
    push r10
    push r11
    mov rdi, rbx
    call next_karg
    pop r11                         ; split_k
    pop r10                         ; B
    pop r9                          ; mask
    pop r8                          ; mult

    mov rcx, r13                    ; out_f32 (direct if split_k == 1)
    cmp r11d, 1
    je .sk_dst_ok
    mov rcx, [rbx + Q38Ctx.split_buf_va]
.sk_dst_ok:
    mov [rax + 0x00], rcx
    mov rcx, [r12 + Q38StqLin.trellis_va]
    mov [rax + 0x08], rcx
    mov [rax + 0x10], r14           ; x_f32
    mov rcx, [r12 + Q38StqLin.suh_va]
    mov [rax + 0x18], rcx
    mov rcx, [r12 + Q38StqLin.svh_va]
    mov [rax + 0x20], rcx
    mov [rax + 0x28], r15d          ; N
    mov [rax + 0x2C], ebp           ; K
    mov ecx, r15d
    shl ecx, 2
    mov [rax + 0x30], ecx           ; y_stride_bytes = N * 4
    mov [rax + 0x34], r10d          ; n_tok = B
    mov ecx, [r12 + Q38StqLin.n_rate]
    mov [rax + 0x38], ecx           ; n
    mov [rax + 0x3C], r8d           ; mult
    mov [rax + 0x40], r9d           ; mask
    mov dword [rax + 0x44], SPEC1_WIN_W15
    mov ecx, [r12 + Q38StqLin.tile_order]
    mov [rax + 0x48], ecx           ; flags
    mov [rax + 0x4C], r11d          ; split_k
    imul ecx, r15d, 4
    imul ecx, r10d                  ; split_out_stride = B * N * 4
    mov [rax + 0x50], ecx
    mov dword [rax + 0x54], 1       ; n_groups = 1

    ; Pick fast kernel by n_rate
    mov ecx, [r12 + Q38StqLin.n_rate]
    mov rdi, [rbx + Q38Ctx.k_spec1_n80_fast]
    cmp ecx, 96
    jne .chk64
    mov rdi, [rbx + Q38Ctx.k_spec1_n96_fast]
    jmp .enq_fast
.chk64:
    cmp ecx, 64
    jne .enq_fast
    mov rdi, [rbx + Q38Ctx.k_spec1_n64_fast]
.enq_fast:
    ; grid_x = split_k * (N / 128) * 256
    mov edx, r15d
    shr edx, 7
    imul edx, r11d
    shl edx, 8
    push r10
    push r11
    mov rsi, rax
    mov ecx, 256
    mov r8d, 4096
    mov r9d, 1
    call kfd_enqueue
    pop r11
    pop r10

    cmp r11d, 1
    je .done

    ; Reduce split_k partials from split_buf_va -> out_va (r13)
    push r10
    push r11
    mov rdi, rbx
    call next_karg
    pop r11                         ; n_splits
    pop r10                         ; B
    mov [rax + 0x00], r13           ; out_f32
    mov rcx, [rbx + Q38Ctx.split_buf_va]
    mov [rax + 0x08], rcx           ; partial_f32
    mov edx, r15d
    imul edx, r10d                  ; total_elems = B * N
    mov [rax + 0x10], edx
    mov [rax + 0x14], r11d          ; n_splits
    mov ecx, edx
    shl ecx, 2                      ; split_stride_bytes = B * N * 4
    mov [rax + 0x18], ecx
    mov dword [rax + 0x1C], 0       ; flags = 0 (overwrite)
    ; grid_x = ((total_elems + 1023) / 1024) * 256
    add edx, 1023
    shr edx, 10
    shl edx, 8
    mov rdi, [rbx + Q38Ctx.k_split_reduce]
    mov rsi, rax
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue
    jmp .done

    ; --- Prefill FP16 WMMA path (B > 4) ---
.use_wmma:
    ; 1. Pre-rotate x_f32 -> x_h_fp16 via k_dsv41_had128_suh_batch
    push r8
    push r9
    push r10
    mov rdi, rbx
    call next_karg
    pop r10
    pop r9
    pop r8

    mov rcx, [rbx + Q38Ctx.x_h_fp16_va]
    mov [rax + 0x00], rcx           ; out_fp16
    mov [rax + 0x08], r14           ; x_f32
    mov rcx, [r12 + Q38StqLin.suh_va]
    mov [rax + 0x10], rcx           ; suh_fp16
    mov [rax + 0x18], r10d          ; B
    mov [rax + 0x1C], ebp           ; K
    mov dword [rax + 0x20], 1       ; G = 1

    ; grid_x = ceil(B * (K/128) / 4) * 128
    mov edx, ebp
    shr edx, 7
    imul edx, r10d
    add edx, 3
    shr edx, 2
    shl edx, 7

    push r8
    push r9
    push r10
    mov rdi, [rbx + Q38Ctx.k_had128_suh]
    mov rsi, rax
    mov ecx, 128
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; 2. k_stq_spec1_n{80,96}_wmma_pf
    mov rdi, rbx
    call next_karg
    pop r10                         ; B
    pop r9                          ; mask
    pop r8                          ; mult

    mov [rax + 0x00], r13           ; y_f32
    mov rcx, [r12 + Q38StqLin.trellis_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.x_h_fp16_va]
    mov [rax + 0x10], rcx
    mov rcx, [r12 + Q38StqLin.svh_va]
    mov [rax + 0x18], rcx
    mov [rax + 0x20], r15d          ; N
    mov [rax + 0x24], ebp           ; K
    mov [rax + 0x28], r10d          ; B
    mov dword [rax + 0x34], 1       ; G = 1
    mov dword [rax + 0x38], 1       ; split_k = 1
    mov [rax + 0x40], r8d           ; mult
    mov [rax + 0x44], r9d           ; mask
    mov dword [rax + 0x48], SPEC1_WIN_W15
    mov ecx, [r12 + Q38StqLin.tile_order]
    mov [rax + 0x4C], ecx

    ; grid_x = ceil(B / 64) * (N / 128) * 256
    mov edx, r10d
    add edx, 63
    shr edx, 6
    mov ecx, r15d
    shr ecx, 7
    imul edx, ecx
    shl edx, 8

    mov rdi, [rbx + Q38Ctx.k_spec1_n80_wmma]
    cmp dword [r12 + Q38StqLin.n_rate], 96
    jne .enq_wmma
    mov rdi, [rbx + Q38Ctx.k_spec1_n96_wmma]
.enq_wmma:
    mov rsi, rax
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
; Internal: dispatch_hc_read(ctx [rdi], hc [rsi], x_hc_va [rdx], B [ecx], do_inject [r8d])
; Produces x_mixed_va[B, 2560] and (if do_inject) hc_inj_va[B, 4].
; ============================================================================
dispatch_hc_read:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    mov rbx, rdi                    ; ctx
    mov r12, rsi                    ; Q38HcGpu*
    mov r13, rdx                    ; x_hc_va
    mov r14d, ecx                   ; B
    mov ebp, r8d                    ; do_inject

    ; 1. hc_norm: x_n4 = hc_norm(x_hc, hc.norm)
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.x_n4_va]
    mov [rax + 0x00], rcx
    mov [rax + 0x08], r13
    mov rcx, [r12 + Q38HcGpu.norm_va]
    mov [rax + 0x10], rcx
    mov [rax + 0x28], r14d
    mov dword [rax + 0x30], 0       ; mode 0 = hc_norm
    mov edx, r14d
    shl edx, 10                     ; B * 4 * 256
    mov rdi, [rbx + Q38Ctx.k_hc_ops]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 1024
    mov r9d, 1
    call kfd_enqueue

    ; 2. Optional hc_inject: hc_inj = 2*sigmoid(0.25 * (x_n4 @ hc.inject))
    test ebp, ebp
    jz .skip_inj
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.hc_inj_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.x_n4_va]
    mov [rax + 0x08], rcx
    mov rcx, [r12 + Q38HcGpu.inject_va]
    mov [rax + 0x10], rcx
    mov [rax + 0x28], r14d
    mov dword [rax + 0x30], 1       ; mode 1 = hc_inject
    mov edx, r14d
    shl edx, 10                     ; B * 4 * 256
    mov rdi, [rbx + Q38Ctx.k_hc_ops]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 1024
    mov r9d, 1
    call kfd_enqueue
.skip_inj:

    ; 3. hc_down: hc_down[B, 320] = silu(0.25 * (x_n4 @ hc.down))
    ; Note: hc_inject and hc_down both read x_n4 independently; barrier=1 on hc_norm already flushed x_n4.
    mov rdi, rbx
    lea rsi, [r12 + Q38HcGpu.down]
    mov rdx, [rbx + Q38Ctx.hc_down_va]
    mov rcx, [rbx + Q38Ctx.x_n4_va]
    mov r8d, Q38_HC_LR
    mov r9d, Q38_HC_DIM
    push 1                          ; act_mode = 1 (SiLU)
    push Q38_HC_INV_F32             ; out_scale = 0.25f
    push r14                        ; B
    call dispatch_q8_lin
    add rsp, 24

    ; 4. hc_up: hc_up[B, 10240] = hc_down @ hc.up
    mov rdi, rbx
    lea rsi, [r12 + Q38HcGpu.up]
    mov rdx, [rbx + Q38Ctx.hc_up_va]
    mov rcx, [rbx + Q38Ctx.hc_down_va]
    mov r8d, Q38_HC_DIM
    mov r9d, Q38_HC_LR
    push 0                          ; act_mode = 0
    push 0                          ; out_scale = 1.0f
    push r14                        ; B
    call dispatch_q8_lin
    add rsp, 24

    ; 5. hc_mix: x_mixed[B, 2560] = 0.25 * sum_c(sigmoid(hc_up[c]) * x_n4[c])
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.hc_up_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.x_n4_va]
    mov [rax + 0x10], rcx
    mov [rax + 0x28], r14d
    mov dword [rax + 0x30], 2       ; mode 2 = hc_mix
    imul edx, r14d, 10
    shl edx, 8                      ; B * 10 * 256
    mov rdi, [rbx + Q38Ctx.k_hc_ops]
    mov rsi, rax
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; Internal: dispatch_hc_write(ctx [rdi], x_hc_va [rsi], sub_out_va [rdx], B [ecx])
; ============================================================================
dispatch_hc_write:
    push rbx
    push r12
    push r13
    push r14
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov r14d, ecx
    mov rdi, rbx
    call next_karg
    mov [rax + 0x00], r12
    mov [rax + 0x08], r13
    mov rcx, [rbx + Q38Ctx.hc_inj_va]
    mov [rax + 0x10], rcx
    mov [rax + 0x28], r14d
    mov dword [rax + 0x30], 3       ; mode 3 = hc_write
    imul edx, r14d, 40
    shl edx, 8                      ; B * 40 * 256
    mov rdi, [rbx + Q38Ctx.k_hc_ops]
    mov rsi, rax
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; q38_ctx_init(ctx [rdi], cfg [rsi]) -> i32
; ============================================================================
q38_ctx_init:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32                     ; [rsp+0]=cur_va

    mov rbx, rdi                    ; ctx
    mov r12, rsi                    ; cfg

    ; Zero Q38Ctx
    mov rdi, rbx
    xor eax, eax
    mov rcx, Q38Ctx_size
    rep stosb

    ; Apply defaults
    mov eax, [r12 + Q38InitCfg.is_unified]
    mov [rbx + Q38Ctx.is_unified], eax
    mov eax, [r12 + Q38InitCfg.max_seq]
    test eax, eax
    jnz .ms_ok
    mov eax, Q38_DEFAULT_MAX_SEQ
.ms_ok:
    ; Align max_seq to 4
    add eax, 3
    and eax, ~3
    mov [rbx + Q38Ctx.max_seq], eax

    mov eax, [r12 + Q38InitCfg.pf_chunk]
    test eax, eax
    jnz .pf_ok
    mov eax, Q38_DEFAULT_PF_CHUNK
.pf_ok:
    cmp eax, Q38_MAX_PF_CHUNK
    jbe .pf_cap
    mov eax, Q38_MAX_PF_CHUNK
.pf_cap:
    mov [rbx + Q38Ctx.pf_chunk], eax

    mov eax, [r12 + Q38InitCfg.smoke_layers]
    test eax, eax
    jnz .nl_ok
    mov eax, Q38_N_LAYERS
.nl_ok:
    mov [rbx + Q38Ctx.n_layers], eax

    mov eax, [r12 + Q38InitCfg.debug_stats]
    mov [rbx + Q38Ctx.debug_stats], eax

    ; 1. Allocate 1 MiB GTT coherent handshake + kernarg ring
    mov rdi, Q38_HS_TOTAL_BYTES
    mov esi, F_GTT_COHERENT
    call kfd_alloc
    test rax, rax
    jz .err_kfd
    mov [rbx + Q38Ctx.gtt_hs_va], rax
    add qword [rbx + Q38Ctx.ctx_gpu_bytes], Q38_HS_TOTAL_BYTES

    ; 2. Allocate 1 MiB GTT_EXEC code arena & upload all GPU kernel blobs + tables
    mov rdi, (1024 * 1024)
    mov esi, F_GTT_EXEC
    call kfd_alloc
    test rax, rax
    jz .err_kfd
    mov [rbx + Q38Ctx.code_va], rax
    mov [rsp + 0], rax
    add qword [rbx + Q38Ctx.ctx_gpu_bytes], (1024 * 1024)

%macro UP_K 2
    lea rdi, [rbx + Q38Ctx.%1]
    lea rsi, [blob_%2]
    mov rdx, blob_%2_sz
    lea rcx, [rsp + 0]
    call upload_blob
%endmacro
    UP_K k_embed_q8,        embed_q8
    UP_K k_q8_gemv,         q8_gemv
    UP_K k_hc_ops,          hc_ops
    UP_K k_gdn_ops,         gdn_ops
    UP_K k_attn_ops,        attn_ops
    UP_K k_moe_ops,         moe_ops
    UP_K k_moe_prep_res,    moe_prep_res
    UP_K k_had128_suh,      had128_suh
    UP_K k_spec1_n64_fast,  spec1_n64_fast
    UP_K k_spec1_n80_fast,  spec1_n80_fast
    UP_K k_spec1_n96_fast,  spec1_n96_fast
    UP_K k_spec1_n80_wmma,  spec1_n80_wmma
    UP_K k_spec1_n96_wmma,  spec1_n96_wmma
    UP_K k_split_reduce,    split_reduce
    UP_K k_pair1_moe_gu,    pair1_moe_gu
    UP_K k_pair1_moe_dn,    pair1_moe_dn
    UP_K k_pair1_wmma_gu,   pair1_wmma_gu
    UP_K k_pair1_wmma_dn,   pair1_wmma_dn
    UP_K k_spec1_moe_gu,    spec1_moe_gu
    UP_K k_spec1_moe_dn,    spec1_moe_dn
    UP_K k_build_head_n80,  build_head_n80
    UP_K k_build_head_n96,  build_head_n96
    UP_K k_head_screen,     head_screen
    UP_K k_head_pick,       head_pick
    UP_K k_head_verify_n80, head_verify_n80
    UP_K k_head_verify_n96, head_verify_n96
    UP_K k_stream_copy,     stream_copy

    ; Upload constant tables
    lea rdi, [rbx + Q38Ctx.pair1_table_va]
    lea rsi, [tbl_pair1_gpu]
    mov rdx, tbl_pair1_gpu_sz
    lea rcx, [rsp + 0]
    call upload_blob

    lea rdi, [rbx + Q38Ctx.spec1_w15_va]
    lea rsi, [tbl_spec1_w15]
    mov rdx, tbl_spec1_w15_sz
    lea rcx, [rsp + 0]
    call upload_blob

    lea rdi, [rbx + Q38Ctx.yarn_inv_turns_va]
    lea rsi, [tbl_yarn_inv_turns]
    mov rdx, tbl_yarn_inv_turns_sz
    lea rcx, [rsp + 0]
    call upload_blob

    ; 3. Initialize async copy queue for discrete 2-hop streaming
    xor rdx, rdx
    cmp dword [rbx + Q38Ctx.is_unified], 0
    jne .skip_copy_q
    lea rdi, [rbx + Q38Ctx.kfd_copy]
    mov rsi, [rbx + Q38Ctx.k_stream_copy]
    call ws_kfd_copy_init
    test eax, eax
    js .skip_copy_q
    mov dword [rbx + Q38Ctx.kfd_copy_active], 1
    lea rdx, [rbx + Q38Ctx.kfd_copy]
.skip_copy_q:

    ; 4. Load model weights (+ 2-hop WsEngine or 100% resident)
    lea rdi, [rbx + Q38Ctx.weights]
    mov rsi, r12
    call q38_weights_load
    test eax, eax
    js .ret

    mov rax, [rbx + Q38Ctx.weights + Q38Weights.resident_gpu_bytes]
    add [rbx + Q38Ctx.ctx_gpu_bytes], rax
    mov rax, [rbx + Q38Ctx.weights + Q38Weights.ws_pool_a_bytes]
    add [rbx + Q38Ctx.ctx_gpu_bytes], rax

    ; Activate PLE & MTP flags from loaded weights
    mov eax, [rbx + Q38Ctx.weights + Q38Weights.ple + Q38PleGpu.present]
    mov [rbx + Q38Ctx.ple_active], eax
    mov eax, [rbx + Q38Ctx.weights + Q38Weights.mtp + Q38MtpGpu.present]
    mov [rbx + Q38Ctx.mtp_active], eax

    ; Configure speculative MTP depth & O(1) state ring slots (1 when off, else depth+1)
    xor eax, eax
    cmp dword [rbx + Q38Ctx.mtp_active], 0
    je .mtp_d_ok
    mov eax, [r12 + Q38InitCfg.mtp_depth]
    cmp eax, 3
    jbe .mtp_d_ok
    mov eax, 3
.mtp_d_ok:
    mov [rbx + Q38Ctx.mtp_depth], eax
    inc eax
    mov [rbx + Q38Ctx.ring_n], eax
    mov dword [rbx + Q38Ctx.ring_cur], 0

    ; Upload resident expert VA & meta tables to GPU for zero-sync k_q38_moe_prep_res
    cmp dword [rbx + Q38Ctx.weights + Q38Weights.resident_experts], 0
    je .skip_res_tbl
    mov rdi, ((Q38_TOTAL_EXPERT_RECS * 24 + 4095) & ~4095)
    mov esi, F_GPU_BUF
    call kfd_alloc
    test rax, rax
    jz .err_kfd
    add qword [rbx + Q38Ctx.ctx_gpu_bytes], ((Q38_TOTAL_EXPERT_RECS * 24 + 4095) & ~4095)
    mov [rbx + Q38Ctx.res_exp_va_gpu], rax
    mov rdi, rax
    mov rsi, [rbx + Q38Ctx.weights + Q38Weights.exp_res_va_ptr]
    mov rcx, Q38_TOTAL_EXPERT_RECS
    rep movsq
    mov [rbx + Q38Ctx.res_exp_meta_gpu], rdi
    mov rsi, [rbx + Q38Ctx.weights + Q38Weights.exp_meta_ptr]
    mov rcx, (Q38_TOTAL_EXPERT_RECS * 2)
    rep movsq
.skip_res_tbl:

    ; 5. Allocate persistent State Arena (ring_n slots of GDN conv/ssm + PLE conv + KV + QSA idx)
    mov r13d, [rbx + Q38Ctx.max_seq] ; max_seq
    mov qword [rbx + Q38Ctx.gdn_conv_ring_stride], (36 * 3 * 10240 * 4)
    mov qword [rbx + Q38Ctx.gdn_ssm_ring_stride],  (36 * 48 * 128 * 128 * 4)
    mov qword [rbx + Q38Ctx.ple_conv_ring_stride], (9 * 10240 * 4)

    mov eax, [rbx + Q38Ctx.ring_n]
    imul r14, rax, 120000000        ; ring_n * ~118 MiB for GDN+PLE + slack
    mov rax, r13
    imul rax, rax, 34112            ; 13312+13312+6656+832 = 34112 B/pos
    add r14, rax
    add r14, 0x1FFFFF
    and r14, ~0x1FFFFF

    mov rdi, r14
    mov esi, F_GPU_BUF
    call kfd_alloc
    test rax, rax
    jz .err_kfd
    mov [rbx + Q38Ctx.state_arena_va], rax
    add [rbx + Q38Ctx.ctx_gpu_bytes], r14

    ; Zero state arena (required for initial conv_state, ssm_state, ple_conv_state)
    mov rdi, rax
    xor eax, eax
    mov rcx, r14
    shr rcx, 3
    rep stosq

    mov rax, [rbx + Q38Ctx.state_arena_va]
    mov [rsp + 0], rax
    mov eax, [rbx + Q38Ctx.ring_n]
    imul rsi, rax, (36 * 3 * 10240 * 4)
    lea rdi, [rbx + Q38Ctx.gdn_conv_va]
    lea rdx, [rsp + 0]
    call bump_va
    mov eax, [rbx + Q38Ctx.ring_n]
    imul rsi, rax, (36 * 48 * 128 * 128 * 4)
    lea rdi, [rbx + Q38Ctx.gdn_ssm_va]
    lea rdx, [rsp + 0]
    call bump_va
    mov eax, [rbx + Q38Ctx.ring_n]
    imul rsi, rax, (9 * 10240 * 4)
    lea rdi, [rbx + Q38Ctx.ple_conv_va]
    lea rdx, [rsp + 0]
    call bump_va

    mov rsi, r13
    imul rsi, rsi, (13 * 2 * 512)
    lea rdi, [rbx + Q38Ctx.kv_k_va]
    lea rdx, [rsp + 0]
    call bump_va
    lea rdi, [rbx + Q38Ctx.kv_v_va]
    lea rdx, [rsp + 0]
    call bump_va

    mov rsi, r13
    imul rsi, rsi, (13 * 512)
    lea rdi, [rbx + Q38Ctx.idx_k_raw_va]
    lea rdx, [rsp + 0]
    call bump_va

    mov rsi, r13
    shr rsi, 2
    imul rsi, rsi, (13 * 256)
    lea rdi, [rbx + Q38Ctx.idx_k_pool_va]
    lea rdx, [rsp + 0]
    call bump_va

    ; 6. Allocate Activation Scratch Arena (164 MiB + B * max_seq bytes for QSA scores)
    mov r14, (164 * 1024 * 1024)
    mov rax, r13
    imul rax, rax, Q38_MAX_PF_CHUNK ; B * (max_seq / 4) * 4 = B * max_seq
    add r14, rax
    add r14, 0x1FFFFF
    and r14, ~0x1FFFFF

    mov rdi, r14
    mov esi, F_GPU_BUF
    call kfd_alloc
    test rax, rax
    jz .err_kfd
    mov [rbx + Q38Ctx.act_arena_va], rax
    mov [rsp + 0], rax
    add [rbx + Q38Ctx.ctx_gpu_bytes], r14

%macro BUMP_ACT 2
    lea rdi, [rbx + Q38Ctx.%1]
    mov rsi, %2
    lea rdx, [rsp + 0]
    call bump_va
%endmacro
    BUMP_ACT x_hc_va,         (Q38_MAX_PF_CHUNK * 40960)
    BUMP_ACT x_n4_va,         (Q38_MAX_PF_CHUNK * 40960)
    BUMP_ACT hc_down_va,      (Q38_MAX_PF_CHUNK * 1280)
    BUMP_ACT hc_up_va,        (Q38_MAX_PF_CHUNK * 40960)
    BUMP_ACT hc_inj_va,       (Q38_MAX_PF_CHUNK * 16)
    BUMP_ACT x_mixed_va,      (Q38_MAX_PF_CHUNK * 10240)
    BUMP_ACT x_h_fp16_va,     (Q38_MAX_PF_CHUNK * 12288)
    BUMP_ACT ple_emb_va,      (Q38_MAX_PF_CHUNK * 10240)
    BUMP_ACT ple_key_va,      (Q38_MAX_PF_CHUNK * 40960)
    BUMP_ACT ple_val_va,      (Q38_MAX_PF_CHUNK * 10240)
    BUMP_ACT ple_gv_va,       (Q38_MAX_PF_CHUNK * 40960)
    BUMP_ACT ple_gvn_va,      (Q38_MAX_PF_CHUNK * 40960)
    BUMP_ACT qkv_buf_va,      (Q38_MAX_PF_CHUNK * 49152)
    BUMP_ACT qkv_conv_va,     (Q38_MAX_PF_CHUNK * 40960)
    BUMP_ACT gdn_z_va,        (Q38_MAX_PF_CHUNK * 24576)
    BUMP_ACT gdn_a_va,        (Q38_MAX_PF_CHUNK * 2048)
    BUMP_ACT gdn_b_va,        (Q38_MAX_PF_CHUNK * 2048)
    BUMP_ACT idx_qk_va,       (Q38_MAX_PF_CHUNK * 2560)
    BUMP_ACT idx_q_va,        (Q38_MAX_PF_CHUNK * 2048)
    mov rsi, r13
    imul rsi, rsi, Q38_MAX_PF_CHUNK
    lea rdi, [rbx + Q38Ctx.qsa_scores_va]
    lea rdx, [rsp + 0]
    call bump_va
    BUMP_ACT qsa_sel_va,      (Q38_MAX_PF_CHUNK * 2048)
    BUMP_ACT sub_out_va,      (Q38_MAX_PF_CHUNK * 10240)
    BUMP_ACT router_logits_va,(Q38_MAX_PF_CHUNK * 2048)
    BUMP_ACT sh_gate_logit_va,(Q38_MAX_PF_CHUNK * 4)
    BUMP_ACT sh_gate_va,      (Q38_MAX_PF_CHUNK * 2560)
    BUMP_ACT sh_up_va,        (Q38_MAX_PF_CHUNK * 2560)
    BUMP_ACT sh_down_va,      (Q38_MAX_PF_CHUNK * 10240)
    BUMP_ACT moe_mid_va,      (Q38_MAX_PF_CHUNK * 10 * 2560)
    BUMP_ACT moe_dn_slot_va,  (Q38_MAX_PF_CHUNK * 10 * 10240)
    BUMP_ACT split_buf_va,    (8 * 4 * 49152)
    BUMP_ACT logits_va,       (Q38_VOCAB * 4)
    BUMP_ACT head_scores_va,  (8 * Q38_HEAD_CHUNKS * 4)
    BUMP_ACT head_hot_va,     (8 * Q38_HEAD_SCREEN_H * 4)
    BUMP_ACT head_pval_va,    (8 * Q38_HEAD_SCREEN_H * 4)
    BUMP_ACT head_pidx_va,    (8 * Q38_HEAD_SCREEN_H * 4)
    BUMP_ACT mtp_xhc_save_va, (8 * 40960)
    BUMP_ACT mtp_en_va,       10240
    BUMP_ACT mtp_hn_va,       40960

    ; 7. Allocate host hist_buf + ple_host_buf
    mov rax, r13
    shl rax, 2
    add rax, 4095
    and rax, ~4095
    mov [rbx + Q38Ctx.hist_buf_sz], rax
    xor edi, edi
    mov rsi, rax
    mov edx, Q38_PROT_READ | Q38_PROT_WRITE
    mov r10d, Q38_MAP_PRIVATE | Q38_MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, Q38_SYS_mmap
    syscall
    cmp rax, -4095
    jae .err_mmap
    mov [rbx + Q38Ctx.hist_buf], rax

    mov rax, (Q38_MAX_PF_CHUNK * 10240 + 4095) & ~4095
    mov [rbx + Q38Ctx.ple_host_sz], rax
    xor edi, edi
    mov rsi, rax
    mov edx, Q38_PROT_READ | Q38_PROT_WRITE
    mov r10d, Q38_MAP_PRIVATE | Q38_MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, Q38_SYS_mmap
    syscall
    cmp rax, -4095
    jae .err_mmap
    mov [rbx + Q38Ctx.ple_host_buf], rax

    ; 8. Build 2-bit LM head shadow (if !no_head_screen)
    cmp dword [r12 + Q38InitCfg.no_head_screen], 0
    jne .skip_head_build

    mov rdi, Q38_HEAD_W2BIT_BYTES
    mov esi, F_GPU_BUF
    call kfd_alloc
    test rax, rax
    jz .skip_head_build
    mov [rbx + Q38Ctx.head_w2bit_va], rax
    add qword [rbx + Q38Ctx.ctx_gpu_bytes], Q38_HEAD_W2BIT_BYTES

    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.head_w2bit_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.weights + Q38Weights.lm_head + Q38StqLin.trellis_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.weights + Q38Weights.lm_head + Q38StqLin.suh_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Q38Ctx.weights + Q38Weights.lm_head + Q38StqLin.svh_va]
    mov [rax + 0x18], rcx
    mov dword [rax + 0x20], Q38_VOCAB
    mov dword [rax + 0x24], Q38_HIDDEN
    mov ecx, [rbx + Q38Ctx.weights + Q38Weights.lm_head + Q38StqLin.n_rate]
    cmp ecx, 96
    je .hb_96
    mov dword [rax + 0x28], SPEC1_N80_MULT
    mov dword [rax + 0x2C], SPEC1_N80_MASK
    mov rdi, [rbx + Q38Ctx.k_build_head_n80]
    jmp .hb_enq
.hb_96:
    mov dword [rax + 0x28], SPEC1_N96_MULT
    mov dword [rax + 0x2C], SPEC1_N96_MASK
    mov rdi, [rbx + Q38Ctx.k_build_head_n96]
.hb_enq:
    mov dword [rax + 0x30], SPEC1_WIN_W15
    mov ecx, [rbx + Q38Ctx.weights + Q38Weights.lm_head + Q38StqLin.tile_order]
    mov [rax + 0x34], ecx
    mov rsi, rax
    mov edx, (Q38_HEAD_CHUNKS * (Q38_HIDDEN / 128) * 256)
    mov ecx, 256
    mov r8d, 32768
    mov r9d, 1
    call kfd_enqueue
    call kfd_kick
    call kfd_sync
    test rax, rax
    js kfd_batch_abort
    mov dword [rbx + Q38Ctx.head_screen_active], 1
.skip_head_build:

%ifndef GFX1151
    call kfd_hdp_flush
%endif
    xor eax, eax
    jmp .ret

.err_kfd:
    mov eax, Q38_ERR_KFD
    jmp .ret
.err_mmap:
    mov eax, Q38_ERR_MMAP
.ret:
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; q38_ctx_fini(ctx [rdi])
; ============================================================================
q38_ctx_fini:
    push rbx
    mov rbx, rdi
    lea rdi, [rbx + Q38Ctx.weights]
    call q38_weights_unload
    cmp dword [rbx + Q38Ctx.kfd_copy_active], 0
    je .no_cq
    lea rdi, [rbx + Q38Ctx.kfd_copy]
    call ws_kfd_copy_fini
    mov dword [rbx + Q38Ctx.kfd_copy_active], 0
.no_cq:
    mov rdi, [rbx + Q38Ctx.hist_buf]
    test rdi, rdi
    jz .no_hb
    mov rsi, [rbx + Q38Ctx.hist_buf_sz]
    mov eax, Q38_SYS_munmap
    syscall
.no_hb:
    mov rdi, [rbx + Q38Ctx.ple_host_buf]
    test rdi, rdi
    jz .done
    mov rsi, [rbx + Q38Ctx.ple_host_sz]
    mov eax, Q38_SYS_munmap
    syscall
.done:
    pop rbx
    ret

; ============================================================================
; Internal: run_moe_routed(ctx [rdi], lgpu [rsi], L [edx], B [ecx]) -> i32
; Reads topk_ids[B, 10] from GTT handshake, deduplicates unique experts,
; resolves VAs (resident OR 2-hop WsEngine), dispatches PAIR1 or SPEC1 MoE,
; and combines with shared expert gate tail into sub_out_va[B, 2560]
; ============================================================================
run_moe_routed:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 14896
    ; Stack locals (all cleanly aligned, zero heap alloc):
    ;   [rsp+0]     u32 rec_ids[512]     (2048 B)
    ;   [rsp+2048]  u64 base_vas[512]    (4096 B)
    ;   [rsp+6144]  u32 exp_to_u[512]    (2048 B, 0xFFFFFFFF = unseen)
    ;   [rsp+8192]  u32 u_exp[512]       (2048 B)
    ;   [rsp+10240] u32 n_uniq, [rsp+10244] u32 L, [rsp+10248] u32 B, [rsp+10256] Q38LayerGpu* lgpu
    ;   [rsp+10264] u32 n_work
    ;   [rsp+10304] u32 raw_cnt[512]     (2048 B, pre-split expert counts)
    ;   [rsp+12352] u32 raw_off[512]     (2048 B, pre-split expert offsets)
    mov rbx, rdi                    ; ctx
    mov [rsp + 10256], rsi          ; lgpu
    mov [rsp + 10244], edx          ; L
    mov [rsp + 10248], ecx          ; B
    mov r12, [rbx + Q38Ctx.gtt_hs_va]

    ; --- ZERO-SYNC GPU FAST PATH: 100% resident AND B <= 4 ---
    cmp dword [rbx + Q38Ctx.weights + Q38Weights.ws_active], 0
    jne .host_sync_prep
    cmp ecx, 4
    ja .host_sync_prep

    mov rdi, rbx
    mov esi, 7
    mov edx, 1
    call prof_acc

    mov rbp, [rsp + 10256]          ; Q38LayerGpu* lgpu
    mov rdi, rbx
    call next_karg
    lea rcx, [r12 + Q38_HS_TOPK_IDS_OFF]
    mov [rax + 0x00], rcx
    mov edx, [rsp + 10244]          ; L
    shl rdx, 12                     ; L * 512 * 8
    add rdx, [rbx + Q38Ctx.res_exp_va_gpu]
    mov [rax + 0x08], rdx           ; res_va_layer
    mov edx, [rsp + 10244]          ; L
    shl rdx, 13                     ; L * 512 * 16
    add rdx, [rbx + Q38Ctx.res_exp_meta_gpu]
    mov [rax + 0x10], rdx           ; meta_layer
    mov rcx, [rbp + Q38LayerGpu.exp_g_suh_va]
    mov [rax + 0x18], rcx
    mov rcx, [rbp + Q38LayerGpu.exp_g_svh_va]
    mov [rax + 0x20], rcx
    mov rcx, [rbp + Q38LayerGpu.exp_u_suh_va]
    mov [rax + 0x28], rcx
    mov rcx, [rbp + Q38LayerGpu.exp_u_svh_va]
    mov [rax + 0x30], rcx
    mov rcx, [rbp + Q38LayerGpu.exp_d_suh_va]
    mov [rax + 0x38], rcx
    mov rcx, [rbp + Q38LayerGpu.exp_d_svh_va]
    mov [rax + 0x40], rcx
    lea rcx, [r12 + Q38_HS_MOE_GPTRS_OFF]
    mov [rax + 0x48], rcx           ; hs_moe_base
    mov ecx, [rsp + 10248]          ; B
    mov [rax + 0x50], ecx
    imul r15d, ecx, Q38_TOPK        ; max_u = B * 10
    mov [rax + 0x54], r15d
    mov rdi, [rbx + Q38Ctx.k_moe_prep_res]
    mov rsi, rax
    mov edx, 32
    mov ecx, 32
    mov r8d, 512
    mov r9d, 1
    call kfd_enqueue

    mov rdi, rbx
    mov esi, 8
    mov edx, 1
    call prof_acc

    mov r14d, [rbp + Q38LayerGpu.exp_tile_order]
    or r14d, [rbp + Q38LayerGpu.exp_win_flags]
    jmp .b14_moe_dispatch

.host_sync_prep:
    ; Sync so topk_ids[B, 10] & topk_w[B, 10] are visible in GTT handshake
    call kfd_kick
    call kfd_sync
    test rax, rax
    js kfd_batch_abort
    mov rdi, rbx
    mov esi, 7
    xor edx, edx
    call prof_acc

    ; Clear exp_to_u[0..511] = 0xFFFFFFFF
    lea rdi, [rsp + 6144]
    mov eax, -1
    mov ecx, 512
    rep stosd

    ; Pass 1: count occurrences & build unique expert list u = 0..n_uniq-1
    mov r12, [rbx + Q38Ctx.gtt_hs_va]
    lea r13, [r12 + Q38_HS_TOPK_IDS_OFF] ; u32[B * 10]
    lea r14, [rsp + 10304]               ; u32[512] raw_cnt
    xor r15d, r15d                       ; n_uniq = 0
    mov ebp, [rsp + 10248]
    imul ebp, ebp, Q38_TOPK              ; total_pairs = B * 10
    xor ecx, ecx                         ; p = 0..total_pairs-1
.dedup_lp:
    cmp ecx, ebp
    jae .dedup_done
    mov eax, [r13 + rcx*4]          ; expert e (0..511)
    and eax, 511
    mov edx, [rsp + 6144 + rax*4]   ; u = exp_to_u[e]
    cmp edx, -1
    jne .seen_u
    mov edx, r15d
    mov [rsp + 6144 + rax*4], edx
    mov [rsp + 8192 + rdx*4], eax   ; u_exp[u] = e
    ; rec_id = L * 512 + e
    mov r8d, [rsp + 10244]
    shl r8d, 9
    add r8d, eax
    mov [rsp + 0 + rdx*4], r8d      ; rec_ids[u]
    mov dword [r14 + rdx*4], 0      ; raw_cnt[u] = 0
    inc r15d
.seen_u:
    inc dword [r14 + rdx*4]
    inc ecx
    jmp .dedup_lp
.dedup_done:
    mov [rsp + 10240], r15d         ; n_uniq

    ; Compute raw_off[u] prefix sum + fill tok_list & slot_list (for WMMA prefill)
    lea r8, [rsp + 12352]           ; raw_off[512]
    xor eax, eax                    ; running off
    xor ecx, ecx
.off_lp:
    cmp ecx, r15d
    jae .off_done
    mov [r8 + rcx*4], eax
    add eax, [r14 + rcx*4]
    inc ecx
    jmp .off_lp
.off_done:

    cmp dword [rsp + 10248], 4
    jbe .fill_b14_masks

    ; Scatter (tok, slot) for B > 4 (WMMA prefill)
    lea r9, [r12 + Q38_HS_MOE_TLIST_OFF]
    lea r10, [r12 + Q38_HS_MOE_SLIST_OFF]
    xor ecx, ecx                    ; b = 0..B-1
.sc_b:
    cmp ecx, [rsp + 10248]
    jae .sc_restore
    xor edx, edx                    ; slot = 0..9
.sc_s:
    imul eax, ecx, Q38_TOPK
    add eax, edx
    mov eax, [r13 + rax*4]
    and eax, 511
    mov r11d, [rsp + 6144 + rax*4]  ; u
    mov eax, [r8 + r11*4]           ; cur write pos
    mov [r9 + rax*4], ecx           ; tok_list
    mov [r10 + rax*4], edx          ; slot_list
    inc eax
    mov [r8 + r11*4], eax
    inc edx
    cmp edx, Q38_TOPK
    jb .sc_s
    inc ecx
    jmp .sc_b
.sc_restore:
    xor ecx, ecx
.sc_r_lp:
    cmp ecx, r15d
    jae .resolve_vas
    mov eax, [r8 + rcx*4]
    sub eax, [r14 + rcx*4]
    mov [r8 + rcx*4], eax
    inc ecx
    jmp .sc_r_lp

.fill_b14_masks:
    ; B <= 4 (decode / MTP verify): ucnt holds 8-bit uniq_mask, uoff holds 4-bit nibbles uniq_slots
    lea r14, [r12 + Q38_HS_MOE_UCNT_OFF]
    lea r8,  [r12 + Q38_HS_MOE_UOFF_OFF]
    xor ecx, ecx
.b14_clr:
    cmp ecx, r15d
    jae .b14_clr_done
    mov dword [r14 + rcx*4], 0
    mov dword [r8 + rcx*4], 0
    inc ecx
    jmp .b14_clr
.b14_clr_done:
    xor ecx, ecx                    ; b = 0..B-1
.b14_b_lp:
    cmp ecx, [rsp + 10248]
    jae .resolve_vas
    xor edx, edx                    ; slot = 0..9
.b14_s_lp:
    imul eax, ecx, Q38_TOPK
    add eax, edx
    mov eax, [r13 + rax*4]
    and eax, 511
    mov r11d, [rsp + 6144 + rax*4]  ; u
    mov eax, 1
    shl eax, cl                     ; 1 << b
    or [r14 + r11*4], eax
    mov eax, edx                    ; slot
    push rcx
    shl ecx, 2                      ; b * 4
    shl eax, cl                     ; slot << (b * 4)
    pop rcx
    or [r8 + r11*4], eax
    inc edx
    cmp edx, Q38_TOPK
    jb .b14_s_lp
    inc ecx
    jmp .b14_b_lp

    ; --- Resolve all n_uniq expert base VAs (Resident OR strict 2-hop WsEngine) ---
.resolve_vas:
    ; For prefill (B > 4), request FORCE_VRAM | ALLOW_DIRECT_GTT so Layer L's
    ; experts promote immediately to Pool A VRAM on chunk 0 and stay 100% hot
    ; in VRAM across all remaining chunks in Layer-Major prefill!
    mov ebp, WS_FLAG_ALLOW_DIRECT_GTT
    cmp dword [rsp + 10248], 4
    jbe .ws_fl_ok
    mov ebp, (WS_FLAG_ALLOW_DIRECT_GTT | WS_FLAG_FORCE_VRAM)
.ws_fl_ok:
    lea rdi, [rbx + Q38Ctx.weights]
    lea rsi, [rsp + 0]              ; rec_ids[n_uniq]
    mov edx, r15d
    mov ecx, ebp
    call q38_weights_prefetch_batch

    lea rdi, [rbx + Q38Ctx.weights]
    lea rsi, [rsp + 0]
    mov edx, r15d
    mov ecx, ebp
    lea r8, [rsp + 2048]            ; base_vas[n_uniq]
    call q38_weights_resolve_batch
    test eax, eax
    js .done

    ; Fill GPU pointer, rate, and work-item arrays in GTT handshake.
    ; For B > 1 PAIR1 WMMA, split any expert with raw_cnt[u] > 64 into <= 64-row work items!
    mov rbp, [rsp + 10256]          ; Q38LayerGpu* lgpu
    mov r8, [rbx + Q38Ctx.weights + Q38Weights.exp_meta_ptr]
    xor ecx, ecx                    ; u = 0..n_uniq-1
    xor r14d, r14d                  ; w = work item index (0..n_work-1)
.fill_u:
    cmp ecx, r15d
    jae .fill_u_done
    ; Determine split count: 1 for B<=4 or SPEC1, else ceil(raw_cnt[u] / 64)
    mov eax, 1                      ; rem (sentinel for non-split path)
    xor esi, esi                    ; cur_off
    cmp dword [rsp + 10248], 4
    jbe .fill_w_lp
    cmp dword [rbp + Q38LayerGpu.exp_fmt], Q38_FMT_SPEC1
    je .fill_w_lp
    mov eax, [rsp + 10304 + rcx*4]  ; rem = raw_cnt[u]
    mov esi, [rsp + 12352 + rcx*4]  ; cur_off = raw_off[u]
.fill_w_lp:
    ; chunk = min(rem, 64)
    mov edi, eax
    cmp edi, 64
    jbe .chk_ok
    mov edi, 64
.chk_ok:
    mov r9d, [rsp + 0 + rcx*4]      ; rec_id
    shl r9, 4
    add r9, r8                      ; Q38ExpMeta*
    mov r10, [rsp + 2048 + rcx*8]   ; base_va

    ; gate_va = base_va, up_va = base_va + up_dst_off, dn_va = base_va + dn_dst_off
    mov [r12 + Q38_HS_MOE_GPTRS_OFF + r14*8], r10
    mov edx, [r9 + Q38ExpMeta.up_dst_off]
    lea r11, [r10 + rdx]
    mov [r12 + Q38_HS_MOE_UPTRS_OFF + r14*8], r11
    mov edx, [r9 + Q38ExpMeta.dn_dst_off]
    lea r11, [r10 + rdx]
    mov [r12 + Q38_HS_MOE_DPTRS_OFF + r14*8], r11

    ; Rates gate_n, up_n, dn_n
    movzx edx, word [r9 + Q38ExpMeta.gate_n]
    mov [r12 + Q38_HS_MOE_GN_OFF + r14*4], edx
    movzx edx, word [r9 + Q38ExpMeta.up_n]
    mov [r12 + Q38_HS_MOE_UN_OFF + r14*4], edx
    movzx edx, word [r9 + Q38ExpMeta.dn_n]
    mov [r12 + Q38_HS_MOE_DN_OFF + r14*4], edx

    ; Scale pointers for expert e = u_exp[u] (fp16: 2560 -> 5120 B, 640 -> 1280 B)
    mov edx, [rsp + 8192 + rcx*4]   ; e
    imul r10, rdx, 5120
    imul r11, rdx, 1280
    mov rdx, [rbp + Q38LayerGpu.exp_g_suh_va]
    add rdx, r10
    mov [r12 + Q38_HS_MOE_GSUH_OFF + r14*8], rdx
    mov rdx, [rbp + Q38LayerGpu.exp_g_svh_va]
    add rdx, r11
    mov [r12 + Q38_HS_MOE_GSVH_OFF + r14*8], rdx
    mov rdx, [rbp + Q38LayerGpu.exp_u_suh_va]
    add rdx, r10
    mov [r12 + Q38_HS_MOE_USUH_OFF + r14*8], rdx
    mov rdx, [rbp + Q38LayerGpu.exp_u_svh_va]
    add rdx, r11
    mov [r12 + Q38_HS_MOE_USVH_OFF + r14*8], rdx
    mov rdx, [rbp + Q38LayerGpu.exp_d_suh_va]
    add rdx, r11
    mov [r12 + Q38_HS_MOE_DSUH_OFF + r14*8], rdx
    mov rdx, [rbp + Q38LayerGpu.exp_d_svh_va]
    add rdx, r10
    mov [r12 + Q38_HS_MOE_DSVH_OFF + r14*8], rdx

    ; Write work-item UCNT/UOFF for B>4 PAIR1 WMMA (B<=4 already set masks/slots!)
    cmp dword [rsp + 10248], 4
    jbe .fill_w_nx
    cmp dword [rbp + Q38LayerGpu.exp_fmt], Q38_FMT_SPEC1
    je .fill_w_nx
    mov [r12 + Q38_HS_MOE_UCNT_OFF + r14*4], edi
    mov [r12 + Q38_HS_MOE_UOFF_OFF + r14*4], esi
.fill_w_nx:
    inc r14d
    add esi, edi
    sub eax, edi
    jnz .fill_w_lp

    inc ecx
    jmp .fill_u
.fill_u_done:
    mov [rsp + 10264], r14d         ; n_work
    mov rdi, rbx
    mov esi, 8
    xor edx, edx
    call prof_acc

    ; Compute kernel flags: bit0 = tile_order, bits 2:1 = exp_win_flags
    mov r14d, [rbp + Q38LayerGpu.exp_tile_order]
    or r14d, [rbp + Q38LayerGpu.exp_win_flags]

    ; --- Branch: B<=4 decode/verify vs B>4 prefill, PAIR1 vs SPEC1 ---
    cmp dword [rsp + 10248], 4
    ja .moe_prefill

    ; ===== B = 1..4 DECODE / MTP VERIFY (single-read dedup + split_u=2) =====
.b14_moe_dispatch:
    ; 1. GU kernel (k_pair1_moe_gu OR k_spec1_moe_gu — identical 128B kernarg ABI)
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.moe_mid_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov [rax + 0x08], rcx
    lea rcx, [r12 + Q38_HS_MOE_GPTRS_OFF]
    mov [rax + 0x10], rcx
    lea rcx, [r12 + Q38_HS_MOE_UPTRS_OFF]
    mov [rax + 0x18], rcx
    lea rcx, [r12 + Q38_HS_MOE_GSUH_OFF]
    mov [rax + 0x20], rcx
    lea rcx, [r12 + Q38_HS_MOE_GSVH_OFF]
    mov [rax + 0x28], rcx
    lea rcx, [r12 + Q38_HS_MOE_USUH_OFF]
    mov [rax + 0x30], rcx
    lea rcx, [r12 + Q38_HS_MOE_USVH_OFF]
    mov [rax + 0x38], rcx
    lea rcx, [r12 + Q38_HS_MOE_GN_OFF]
    mov [rax + 0x40], rcx
    lea rcx, [r12 + Q38_HS_MOE_UN_OFF]
    mov [rax + 0x48], rcx
    lea rcx, [r12 + Q38_HS_MOE_UCNT_OFF]
    mov [rax + 0x50], rcx           ; uniq_mask
    lea rcx, [r12 + Q38_HS_MOE_UOFF_OFF]
    mov [rax + 0x58], rcx           ; uniq_slots
    mov rcx, [rbx + Q38Ctx.pair1_table_va]
    mov rdi, [rbx + Q38Ctx.k_pair1_moe_gu]
    cmp dword [rbp + Q38LayerGpu.exp_fmt], Q38_FMT_SPEC1
    jne .b1_gu_enq
    mov rcx, [rbx + Q38Ctx.spec1_w15_va]
    mov rdi, [rbx + Q38Ctx.k_spec1_moe_gu]
.b1_gu_enq:
    mov [rax + 0x60], rcx           ; table
    mov dword [rax + 0x68], Q38_HIDDEN
    mov dword [rax + 0x6C], Q38_MOE_INTER
    mov dword [rax + 0x70], Q38_TOPK
    mov [rax + 0x74], r14d          ; flags
    mov dword [rax + 0x78], 0       ; swiglu_limit = 0 (unclamped)
    ; grid_x = r15d * (640/128) * 256
    imul edx, r15d, 5
    shl edx, 8
    mov rsi, rax
    mov ecx, 256
    mov r8d, 4096
    mov r9d, 1
    cmp dword [rbx + Q38Ctx.weights + Q38Weights.ws_active], 0
    je .b1_gu_bar_ok
    mov r9d, 3                      ; GL2_INV only when WsEngine copied fresh Pool B/A bytes
.b1_gu_bar_ok:
    call kfd_enqueue

    ; 2. DN kernel with split_u=2 -> split_buf_va -> k_stq_split_reduce -> sub_out_va[B, 2560]
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.split_buf_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.moe_mid_va]
    mov [rax + 0x08], rcx
    lea rcx, [r12 + Q38_HS_TOPK_W_OFF]
    mov [rax + 0x10], rcx
    lea rcx, [r12 + Q38_HS_MOE_DPTRS_OFF]
    mov [rax + 0x18], rcx
    lea rcx, [r12 + Q38_HS_MOE_DSUH_OFF]
    mov [rax + 0x20], rcx
    lea rcx, [r12 + Q38_HS_MOE_DSVH_OFF]
    mov [rax + 0x28], rcx
    lea rcx, [r12 + Q38_HS_MOE_DN_OFF]
    mov [rax + 0x30], rcx
    lea rcx, [r12 + Q38_HS_MOE_UCNT_OFF]
    mov [rax + 0x38], rcx           ; uniq_mask
    lea rcx, [r12 + Q38_HS_MOE_UOFF_OFF]
    mov [rax + 0x40], rcx           ; uniq_slots
    mov rcx, [rbx + Q38Ctx.pair1_table_va]
    mov rdi, [rbx + Q38Ctx.k_pair1_moe_dn]
    cmp dword [rbp + Q38LayerGpu.exp_fmt], Q38_FMT_SPEC1
    jne .b1_dn_enq
    mov rcx, [rbx + Q38Ctx.spec1_w15_va]
    mov rdi, [rbx + Q38Ctx.k_spec1_moe_dn]
.b1_dn_enq:
    mov [rax + 0x48], rcx
    mov dword [rax + 0x50], Q38_MOE_INTER
    mov dword [rax + 0x54], Q38_HIDDEN
    mov ecx, [rsp + 10248]
    mov [rax + 0x58], ecx           ; n_tok = B
    mov dword [rax + 0x5C], Q38_TOPK
    mov dword [rax + 0x60], 2       ; split_u = 2 (40 WGs saturates Halo/R9700!)
    mov [rax + 0x64], r14d
    mov [rax + 0x68], r15d          ; num_uniq
    ; grid_x = split_u * (2560/128) * 256 = 40 * 256
    mov edx, (40 * 256)
    mov rsi, rax
    mov ecx, 256
    mov r8d, 4096
    mov r9d, 1
    call kfd_enqueue

    ; Reduce 2 splits -> sub_out_va[B, 2560]
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.sub_out_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.split_buf_va]
    mov [rax + 0x08], rcx
    mov edx, [rsp + 10248]
    imul edx, edx, Q38_HIDDEN       ; total_elems = B * 2560
    mov [rax + 0x10], edx
    mov dword [rax + 0x14], 2       ; n_splits = 2
    mov ecx, edx
    shl ecx, 2                      ; stride = B * 10240
    mov [rax + 0x18], ecx
    mov dword [rax + 0x1C], 0
    add edx, 1023
    shr edx, 10
    shl edx, 8
    mov rdi, [rbx + Q38Ctx.k_split_reduce]
    mov rsi, rax
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; 3. Combine with shared expert gate tail (param0 = 0: pre-reduced sub_out_va)
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.sub_out_va]
    mov [rax + 0x00], rcx
    mov [rax + 0x08], rcx           ; routed_in = sub_out_va
    mov rcx, [rbx + Q38Ctx.sh_down_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Q38Ctx.sh_gate_logit_va]
    mov [rax + 0x18], rcx
    mov ecx, [rsp + 10248]
    mov [rax + 0x28], ecx           ; B
    mov dword [rax + 0x30], 3       ; mode 3 = moe_shared_tail
    mov dword [rax + 0x34], 0       ; param0 = 0
    imul edx, ecx, 10
    shl edx, 8                      ; B * 10 * 256
    mov rdi, [rbx + Q38Ctx.k_moe_ops]
    mov rsi, rax
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue
    jmp .unpin_done

    ; ===== B > 1 PREFILL =====
.moe_prefill:
    cmp dword [rbp + Q38LayerGpu.exp_fmt], Q38_FMT_SPEC1
    je .moe_pf_spec1

    ; PAIR1 WMMA deduplicated batched GU + DN (1 read per unique expert across entire chunk)
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.moe_mid_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov [rax + 0x08], rcx
    lea rcx, [r12 + Q38_HS_MOE_GPTRS_OFF]
    mov [rax + 0x10], rcx
    lea rcx, [r12 + Q38_HS_MOE_UPTRS_OFF]
    mov [rax + 0x18], rcx
    lea rcx, [r12 + Q38_HS_MOE_GSUH_OFF]
    mov [rax + 0x20], rcx
    lea rcx, [r12 + Q38_HS_MOE_GSVH_OFF]
    mov [rax + 0x28], rcx
    lea rcx, [r12 + Q38_HS_MOE_USUH_OFF]
    mov [rax + 0x30], rcx
    lea rcx, [r12 + Q38_HS_MOE_USVH_OFF]
    mov [rax + 0x38], rcx
    lea rcx, [r12 + Q38_HS_MOE_GN_OFF]
    mov [rax + 0x40], rcx
    lea rcx, [r12 + Q38_HS_MOE_UN_OFF]
    mov [rax + 0x48], rcx
    lea rcx, [r12 + Q38_HS_MOE_UCNT_OFF]
    mov [rax + 0x50], rcx
    lea rcx, [r12 + Q38_HS_MOE_UOFF_OFF]
    mov [rax + 0x58], rcx
    lea rcx, [r12 + Q38_HS_MOE_TLIST_OFF]
    mov [rax + 0x60], rcx
    lea rcx, [r12 + Q38_HS_MOE_SLIST_OFF]
    mov [rax + 0x68], rcx
    mov rcx, [rbx + Q38Ctx.pair1_table_va]
    mov [rax + 0x70], rcx
    mov dword [rax + 0x78], Q38_HIDDEN
    mov dword [rax + 0x7C], Q38_MOE_INTER
    mov dword [rax + 0x80], Q38_TOPK
    mov [rax + 0x84], r14d
    mov dword [rax + 0x88], 0       ; swiglu_limit = 0
    mov edx, [rsp + 10264]          ; n_work
    imul edx, edx, 5
    shl edx, 8
    mov rdi, [rbx + Q38Ctx.k_pair1_wmma_gu]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 16384
    mov r9d, 3
    call kfd_enqueue

    ; PAIR1 WMMA DN -> moe_dn_slot_va[B, 10, 2560]
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.moe_dn_slot_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.moe_mid_va]
    mov [rax + 0x08], rcx
    lea rcx, [r12 + Q38_HS_TOPK_W_OFF]
    mov [rax + 0x10], rcx
    lea rcx, [r12 + Q38_HS_MOE_DPTRS_OFF]
    mov [rax + 0x18], rcx
    lea rcx, [r12 + Q38_HS_MOE_DSUH_OFF]
    mov [rax + 0x20], rcx
    lea rcx, [r12 + Q38_HS_MOE_DSVH_OFF]
    mov [rax + 0x28], rcx
    lea rcx, [r12 + Q38_HS_MOE_DN_OFF]
    mov [rax + 0x30], rcx
    lea rcx, [r12 + Q38_HS_MOE_UCNT_OFF]
    mov [rax + 0x38], rcx
    lea rcx, [r12 + Q38_HS_MOE_UOFF_OFF]
    mov [rax + 0x40], rcx
    lea rcx, [r12 + Q38_HS_MOE_TLIST_OFF]
    mov [rax + 0x48], rcx
    lea rcx, [r12 + Q38_HS_MOE_SLIST_OFF]
    mov [rax + 0x50], rcx
    mov rcx, [rbx + Q38Ctx.pair1_table_va]
    mov [rax + 0x58], rcx
    mov dword [rax + 0x60], Q38_MOE_INTER
    mov dword [rax + 0x64], Q38_HIDDEN
    mov dword [rax + 0x68], Q38_TOPK
    mov [rax + 0x6C], r14d
    mov edx, [rsp + 10264]          ; n_work
    imul edx, edx, 20
    shl edx, 8
    mov rdi, [rbx + Q38Ctx.k_pair1_wmma_dn]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 16384
    mov r9d, 1
    call kfd_enqueue

    ; Reduce 10 slots + shared expert gate tail -> sub_out_va[B, 2560]
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.sub_out_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.moe_dn_slot_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.sh_down_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Q38Ctx.sh_gate_logit_va]
    mov [rax + 0x18], rcx
    mov ecx, [rsp + 10248]
    mov [rax + 0x28], ecx           ; B
    mov dword [rax + 0x30], 3       ; mode 3 = moe_shared_tail
    mov dword [rax + 0x34], Q38_TOPK ; param0 = 10 slots
    imul edx, ecx, 10
    shl edx, 8
    mov rdi, [rbx + Q38Ctx.k_moe_ops]
    mov rsi, rax
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue
    jmp .unpin_done

    ; SPEC1 prefill fallback (2.75bpw / 4bpw): process in 8-token micro-batches via k_stq_spec1_moe_{gu,dn}
.moe_pf_spec1:
    ; Process per-token (b = 0..B-1) cleanly using k_stq_spec1_moe_{gu,dn} with already-resolved VAs
    xor r8d, r8d                    ; b = 0
.sp1_b_lp:
    cmp r8d, [rsp + 10248]
    jae .sp1_tail
    push r8
    ; Build 10-entry uniq_mask/slots for token b
    xor ecx, ecx
.sp1_m_clr:
    cmp ecx, r15d
    jae .sp1_m_set
    mov dword [r12 + Q38_HS_MOE_UCNT_OFF + rcx*4], 0
    inc ecx
    jmp .sp1_m_clr
.sp1_m_set:
    xor edx, edx                    ; slot = 0..9
.sp1_ms_lp:
    imul eax, r8d, Q38_TOPK
    add eax, edx
    mov eax, [r13 + rax*4]
    and eax, 511
    mov r11d, [rsp + 6152 + rax*4]  ; u (+8 for push r8)
    mov dword [r12 + Q38_HS_MOE_UCNT_OFF + r11*4], 1
    mov [r12 + Q38_HS_MOE_UOFF_OFF + r11*4], edx
    inc edx
    cmp edx, Q38_TOPK
    jb .sp1_ms_lp

    mov rdi, rbx
    call next_karg
    pop r8
    push r8
    mov rcx, [rbx + Q38Ctx.moe_mid_va]
    mov [rax + 0x00], rcx
    imul rcx, r8, 10240
    add rcx, [rbx + Q38Ctx.x_mixed_va]
    mov [rax + 0x08], rcx
    lea rcx, [r12 + Q38_HS_MOE_GPTRS_OFF]
    mov [rax + 0x10], rcx
    lea rcx, [r12 + Q38_HS_MOE_UPTRS_OFF]
    mov [rax + 0x18], rcx
    lea rcx, [r12 + Q38_HS_MOE_GSUH_OFF]
    mov [rax + 0x20], rcx
    lea rcx, [r12 + Q38_HS_MOE_GSVH_OFF]
    mov [rax + 0x28], rcx
    lea rcx, [r12 + Q38_HS_MOE_USUH_OFF]
    mov [rax + 0x30], rcx
    lea rcx, [r12 + Q38_HS_MOE_USVH_OFF]
    mov [rax + 0x38], rcx
    lea rcx, [r12 + Q38_HS_MOE_GN_OFF]
    mov [rax + 0x40], rcx
    lea rcx, [r12 + Q38_HS_MOE_UN_OFF]
    mov [rax + 0x48], rcx
    lea rcx, [r12 + Q38_HS_MOE_UCNT_OFF]
    mov [rax + 0x50], rcx
    lea rcx, [r12 + Q38_HS_MOE_UOFF_OFF]
    mov [rax + 0x58], rcx
    mov rcx, [rbx + Q38Ctx.spec1_w15_va]
    mov [rax + 0x60], rcx
    mov dword [rax + 0x68], Q38_HIDDEN
    mov dword [rax + 0x6C], Q38_MOE_INTER
    mov dword [rax + 0x70], Q38_TOPK
    mov [rax + 0x74], r14d
    imul edx, r15d, 5
    shl edx, 8
    mov rdi, [rbx + Q38Ctx.k_spec1_moe_gu]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 4096
    mov r9d, 3
    call kfd_enqueue

    mov rdi, rbx
    call next_karg
    pop r8
    push r8
    imul rcx, r8, 10240
    add rcx, [rbx + Q38Ctx.sub_out_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.moe_mid_va]
    mov [rax + 0x08], rcx
    imul rcx, r8, 40
    lea rcx, [r12 + Q38_HS_TOPK_W_OFF + rcx]
    mov [rax + 0x10], rcx
    lea rcx, [r12 + Q38_HS_MOE_DPTRS_OFF]
    mov [rax + 0x18], rcx
    lea rcx, [r12 + Q38_HS_MOE_DSUH_OFF]
    mov [rax + 0x20], rcx
    lea rcx, [r12 + Q38_HS_MOE_DSVH_OFF]
    mov [rax + 0x28], rcx
    lea rcx, [r12 + Q38_HS_MOE_DN_OFF]
    mov [rax + 0x30], rcx
    lea rcx, [r12 + Q38_HS_MOE_UCNT_OFF]
    mov [rax + 0x38], rcx
    lea rcx, [r12 + Q38_HS_MOE_UOFF_OFF]
    mov [rax + 0x40], rcx
    mov rcx, [rbx + Q38Ctx.spec1_w15_va]
    mov [rax + 0x48], rcx
    mov dword [rax + 0x50], Q38_MOE_INTER
    mov dword [rax + 0x54], Q38_HIDDEN
    mov dword [rax + 0x58], 1
    mov dword [rax + 0x5C], Q38_TOPK
    mov dword [rax + 0x60], 1
    mov [rax + 0x64], r14d
    mov [rax + 0x68], r15d
    mov edx, (20 * 256)
    mov rdi, [rbx + Q38Ctx.k_spec1_moe_dn]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 4096
    mov r9d, 1
    call kfd_enqueue

    call kfd_kick
    call kfd_sync
    test rax, rax
    js kfd_batch_abort
    pop r8
    inc r8d
    jmp .sp1_b_lp

.sp1_tail:
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.sub_out_va]
    mov [rax + 0x00], rcx
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.sh_down_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Q38Ctx.sh_gate_logit_va]
    mov [rax + 0x18], rcx
    mov ecx, [rsp + 10248]
    mov [rax + 0x28], ecx
    mov dword [rax + 0x30], 3
    mov dword [rax + 0x34], 0
    imul edx, ecx, 10
    shl edx, 8
    mov rdi, [rbx + Q38Ctx.k_moe_ops]
    mov rsi, rax
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

.unpin_done:
    ; Wait for GPU to finish reading streamed expert VAs before unpinning Pool A/B slots
    cmp dword [rbx + Q38Ctx.weights + Q38Weights.ws_active], 0
    je .done_ok
    call kfd_kick
    call kfd_sync
    test rax, rax
    js kfd_batch_abort
    mov rdi, rbx
    mov esi, 9
    xor edx, edx
    call prof_acc
    lea rdi, [rbx + Q38Ctx.weights]
    lea rsi, [rsp + 0]
    mov edx, r15d
    call q38_weights_unpin_batch
    mov rdi, rbx
    mov esi, 8
    xor edx, edx
    call prof_acc
    jmp .done_prof_ok

.done_ok:
    mov rdi, rbx
    mov esi, 9
    mov edx, 1
    call prof_acc
.done_prof_ok:
    xor eax, eax
.done:
    add rsp, 14896
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; q38_forward_batch(ctx [rdi], tok_ids_u32 [rsi], n_toks [edx], pos0 [ecx], do_logits [r8d]) -> i64
; ============================================================================
q38_forward_batch:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 48
    ; [rsp+0]=B, [rsp+4]=pos0, [rsp+8]=do_logits, [rsp+12]=L
    mov rbx, rdi                    ; ctx
    mov [rsp + 0], edx              ; B
    mov [rsp + 4], ecx              ; pos0
    mov [rsp + 8], r8d              ; do_logits

    ; Bounds check
    mov eax, ecx
    add eax, edx
    cmp eax, [rbx + Q38Ctx.max_seq]
    ja .err_seq
    cmp edx, Q38_MAX_PF_CHUNK
    ja .err_param

    ; Copy tok_ids_u32 -> ctx.hist_buf[pos0..pos0+B-1] and gtt_hs + Q38_HS_TOKS_OFF
    mov r12, [rbx + Q38Ctx.gtt_hs_va]
    mov r9, [rbx + Q38Ctx.hist_buf]
    mov r10d, ecx
    xor r11d, r11d
.cp_tok:
    cmp r11d, edx
    jae .cp_tok_done
    mov eax, [rsi + r11*4]
    mov [r12 + Q38_HS_TOKS_OFF + r11*4], eax
    lea r13d, [r10d + r11d]
    mov [r9 + r13*4], eax
    inc r11d
    jmp .cp_tok
.cp_tok_done:

    ; Pre-gather PLE embeddings on host (if active) -> upload to ple_emb_va
    mov rdi, rbx
    call prof_mark
    cmp dword [rbx + Q38Ctx.ple_active], 0
    je .after_ple_io
    lea rdi, [rbx + Q38Ctx.weights + Q38Weights.ple_table]
    mov rsi, [rbx + Q38Ctx.hist_buf]
    mov edx, [rsp + 4]              ; pos0
    mov ecx, [rsp + 0]              ; B
    mov r8, [rbx + Q38Ctx.ple_host_buf]
    call q38_ple_gather_f32
    test eax, eax
    js .ret
    ; Copy ple_host_buf -> ple_emb_va (B * 10240 bytes)
    mov rdi, [rbx + Q38Ctx.ple_emb_va]
    mov rsi, [rbx + Q38Ctx.ple_host_buf]
    mov eax, [rsp + 0]
    imul rcx, rax, 1280             ; 10240 / 8
    rep movsq
%ifndef GFX1151
    call kfd_hdp_flush
%endif
    mov rdi, rbx
    xor esi, esi
    xor edx, edx
    call prof_acc
.after_ple_io:

    ; Step 0: Embed lookup -> x_hc_va[B, 4, 2560]
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.x_hc_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.weights + Q38Weights.embed + Q38Q8Lin.w_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.weights + Q38Weights.embed + Q38Q8Lin.sc_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Q38Ctx.weights + Q38Weights.embed + Q38Q8Lin.bi_va]
    mov [rax + 0x18], rcx
    lea rcx, [r12 + Q38_HS_TOKS_OFF]
    mov [rax + 0x20], rcx
    mov ecx, [rsp + 0]
    mov [rax + 0x28], ecx           ; B
    mov dword [rax + 0x2C], 1       ; tile_hc = 1
    imul edx, ecx, 10
    shl edx, 8                      ; B * 10 * 256
    mov rdi, [rbx + Q38Ctx.k_embed_q8]
    mov rsi, rax
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 3                      ; GL2_INV for fresh host PLE/tok writes
    call kfd_enqueue
    mov rdi, rbx
    mov esi, 11
    mov edx, 1
    call prof_acc

    ; Step 1: 48 Transformer Layers
    mov dword [rsp + 12], 0         ; L = 0
.layer_loop:
    mov r14d, [rsp + 12]
    cmp r14d, [rbx + Q38Ctx.n_layers]
    jae .layers_finished

    mov rdi, rbx
    mov esi, r14d
    mov edx, [rsp + 0]              ; B
    mov ecx, [rsp + 4]              ; pos0
    call run_one_layer
    test eax, eax
    js .ret

    inc dword [rsp + 12]
    jmp .layer_loop

.layers_finished:
    mov eax, [rsp + 4]
    add eax, [rsp + 0]
    mov [rbx + Q38Ctx.cur_pos], eax

    cmp dword [rsp + 8], 0
    je .finish_no_logits

    ; --- Step 2: Final HC Mixer + LM Head ---
    cmp dword [rbx + Q38Ctx.verify_mode], 0
    jne .head_all_b
    mov edx, 1
    mov eax, [rsp + 0]
    dec eax
    imul rsi, rax, 40960
    add rsi, [rbx + Q38Ctx.x_hc_va]     ; x_hc[B-1]
    jmp .call_final_head
.head_all_b:
    mov edx, [rsp + 0]                  ; B (<= 4)
    mov rsi, [rbx + Q38Ctx.x_hc_va]     ; x_hc[0..B-1]
.call_final_head:
    mov rdi, rbx
    call run_final_head
    jmp .ret

.finish_no_logits:
    call kfd_kick
    call kfd_sync
    test rax, rax
    js kfd_batch_abort
    xor eax, eax
    jmp .ret

.err_param:
    mov rax, Q38_ERR_PARAM
    jmp .ret
.err_seq:
    mov rax, Q38_ERR_SEQ
.ret:
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; Internal: run_one_layer(ctx [rdi], L [esi], B [edx], pos0 [ecx]) -> i32
; Runs 1 full transformer layer (optional L1 PLE, Attn/GDN, Router, Shared +
; Routed MoE, HC Read/Write) on ctx.x_hc_va[0..B-1] at positions pos0..pos0+B-1.
; ============================================================================
run_one_layer:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32
    ; [rsp+0]=B, [rsp+4]=pos0 (exact same offsets as q38_forward_batch!)
    mov rbx, rdi
    mov r14d, esi                   ; L
    mov r13d, edx                   ; B
    mov [rsp + 0], edx
    mov [rsp + 4], ecx
    mov r12, [rbx + Q38Ctx.gtt_hs_va]

    imul rax, r14, Q38LayerGpu_size
    lea r15, [rbx + Q38Ctx.weights + Q38Weights.layers + rax] ; Q38LayerGpu* lgpu

    ; --- Layer 1 PLE Injection (before L1 attention HC) ---
    cmp r14d, Q38_PLE_LAYER
    jne .skip_ple_layer
    cmp dword [rbx + Q38Ctx.ple_active], 0
    je .skip_ple_layer

    ; 1. ple_key = ple_emb @ key_proj (2560 -> 10240), ple_val = ple_emb @ val_proj (2560 -> 2560)
    mov rdi, rbx
    lea rsi, [rbx + Q38Ctx.weights + Q38Weights.ple + Q38PleGpu.key_proj]
    mov rdx, [rbx + Q38Ctx.ple_key_va]
    mov rcx, [rbx + Q38Ctx.ple_emb_va]
    mov r8d, Q38_HC_DIM
    mov r9d, Q38_HIDDEN
    push 0
    push 0
    push r13
    call dispatch_q8_lin
    add rsp, 24

    mov rdi, rbx
    lea rsi, [rbx + Q38Ctx.weights + Q38Weights.ple + Q38PleGpu.val_proj]
    mov rdx, [rbx + Q38Ctx.ple_val_va]
    mov rcx, [rbx + Q38Ctx.ple_emb_va]
    mov r8d, Q38_HIDDEN
    mov r9d, Q38_HIDDEN
    push 0
    push 0
    push r13
    call dispatch_q8_lin
    add rsp, 24

    ; 2. key_n = hc_norm(ple_key, norm_key) -> x_n4; query_n = hc_norm(x_hc, norm_query) -> hc_up
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.x_n4_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.ple_key_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.weights + Q38Weights.ple + Q38PleGpu.norm_key_va]
    mov [rax + 0x10], rcx
    mov [rax + 0x28], r13d
    mov dword [rax + 0x30], 0
    mov edx, r13d
    shl edx, 10
    mov rdi, [rbx + Q38Ctx.k_hc_ops]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 1024
    mov r9d, 1
    call kfd_enqueue

    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.hc_up_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.x_hc_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.weights + Q38Weights.ple + Q38PleGpu.norm_query_va]
    mov [rax + 0x10], rcx
    mov [rax + 0x28], r13d
    mov dword [rax + 0x30], 0
    mov edx, r13d
    shl edx, 10
    mov rdi, [rbx + Q38Ctx.k_hc_ops]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 1024
    mov r9d, 1
    call kfd_enqueue

    ; 3. ple_gv = ple_gate(key_n, query_n, ple_val)
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.ple_gv_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.x_n4_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.hc_up_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Q38Ctx.ple_val_va]
    mov [rax + 0x18], rcx
    mov [rax + 0x28], r13d
    mov dword [rax + 0x30], 4       ; mode 4 = ple_gate
    mov edx, r13d
    shl edx, 10
    mov rdi, [rbx + Q38Ctx.k_hc_ops]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 1024
    mov r9d, 1
    call kfd_enqueue

    ; 4. ple_gvn = hc_norm(ple_gv, norm_conv)
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.ple_gvn_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.ple_gv_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.weights + Q38Weights.ple + Q38PleGpu.norm_conv_va]
    mov [rax + 0x10], rcx
    mov [rax + 0x28], r13d
    mov dword [rax + 0x30], 0
    mov edx, r13d
    shl edx, 10
    mov rdi, [rbx + Q38Ctx.k_hc_ops]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 1024
    mov r9d, 1
    call kfd_enqueue

    ; 5. ple_conv_add: x_hc += ple_gv + silu(dilated_conv(state, ple_gvn, conv_w))
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.x_hc_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.ple_gv_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.ple_gvn_va]
    mov [rax + 0x10], rcx
    mov r8d, [rbx + Q38Ctx.ring_cur]
    imul r8, [rbx + Q38Ctx.ple_conv_ring_stride]
    add r8, [rbx + Q38Ctx.ple_conv_va]
    mov [rax + 0x18], r8
    mov rcx, [rbx + Q38Ctx.weights + Q38Weights.ple + Q38PleGpu.conv_w_va]
    mov [rax + 0x20], rcx
    mov [rax + 0x28], r13d
    mov dword [rax + 0x30], 5       ; mode 5 = ple_conv_add
    cmp dword [rbx + Q38Ctx.verify_mode], 0
    je .ple_no_ring
    mov rcx, [rbx + Q38Ctx.ple_conv_va]
    mov [rax + 0x40], rcx           ; ring_base
    mov rcx, [rbx + Q38Ctx.ple_conv_ring_stride]
    mov [rax + 0x48], ecx           ; ring_stride
    mov ecx, [rbx + Q38Ctx.ring_cur]
    inc ecx
    mov r8d, [rbx + Q38Ctx.ring_n]
    cmp ecx, r8d
    jb .ple_s0_ok
    sub ecx, r8d
.ple_s0_ok:
    shl r8d, 16
    or ecx, r8d
    mov [rax + 0x4C], ecx           ; ring_packed = (ring_n << 16) | slot0
.ple_no_ring:
    mov edx, (40 * 256)
    mov rdi, [rbx + Q38Ctx.k_hc_ops]
    mov rsi, rax
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue
    mov rdi, rbx
    mov esi, 1
    mov edx, 1
    call prof_acc
.skip_ple_layer:

    ; --- Attention Sublayer HC Read ---
    mov rdi, rbx
    lea rsi, [r15 + Q38LayerGpu.hc_attn]
    mov rdx, [rbx + Q38Ctx.x_hc_va]
    mov ecx, r13d
    mov r8d, 1
    call dispatch_hc_read
    mov rdi, rbx
    mov esi, 2
    mov edx, 1
    call prof_acc

    ; --- Token Mixer: GDN vs Full Attn + QSA ---
    cmp dword [r15 + Q38LayerGpu.is_full_attn], 0
    jne .do_full_attn

    ; ===== GDN LAYER (16K / 48V, sigmoid output gate) =====
    mov rdi, rbx
    lea rsi, [r15 + Q38LayerGpu.lin0]
    mov rdx, [rbx + Q38Ctx.qkv_buf_va]
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov r8d, Q38_GDN_CONV_DIM
    mov r9d, Q38_HIDDEN
    push r13
    call dispatch_stq_lin
    add rsp, 8

    mov rdi, rbx
    lea rsi, [r15 + Q38LayerGpu.lin1]
    mov rdx, [rbx + Q38Ctx.gdn_z_va]
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov r8d, Q38_GDN_VAL_DIM
    mov r9d, Q38_HIDDEN
    push r13
    call dispatch_stq_lin
    add rsp, 8

    mov rdi, rbx
    lea rsi, [r15 + Q38LayerGpu.gdn_a]
    mov rdx, [rbx + Q38Ctx.gdn_a_va]
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov r8d, Q38_GDN_HV
    mov r9d, Q38_HIDDEN
    push 0
    push 0
    push r13
    call dispatch_q8_lin
    add rsp, 24

    mov rdi, rbx
    lea rsi, [r15 + Q38LayerGpu.gdn_b]
    mov rdx, [rbx + Q38Ctx.gdn_b_va]
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov r8d, Q38_GDN_HV
    mov r9d, Q38_HIDDEN
    push 0
    push 0
    push r13
    call dispatch_q8_lin
    add rsp, 24
    mov rdi, rbx
    mov esi, 3
    mov edx, 1
    call prof_acc

    ; GDN conv4 + SiLU
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.qkv_conv_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.qkv_buf_va]
    mov [rax + 0x08], rcx
    mov ebp, [r15 + Q38LayerGpu.state_idx]
    imul rcx, rbp, (3 * 10240 * 4)
    add rcx, [rbx + Q38Ctx.gdn_conv_va] ; layer_base in slot 0
    mov r8d, [rbx + Q38Ctx.ring_cur]
    imul r8, [rbx + Q38Ctx.gdn_conv_ring_stride]
    add r8, rcx
    mov [rax + 0x10], r8                ; src conv_state[ring_cur]
    mov rdx, [r15 + Q38LayerGpu.p0_va]
    mov [rax + 0x18], rdx
    mov [rax + 0x48], r13d
    mov dword [rax + 0x4C], 0           ; mode 0 = conv4_silu
    cmp dword [rbx + Q38Ctx.verify_mode], 0
    je .gdn_c_no_ring
    mov [rax + 0x50], rcx               ; ring_base = layer_base
    mov rdx, [rbx + Q38Ctx.gdn_conv_ring_stride]
    mov [rax + 0x58], edx               ; ring_stride
    mov edx, [rbx + Q38Ctx.ring_cur]
    inc edx
    mov r8d, [rbx + Q38Ctx.ring_n]
    cmp edx, r8d
    jb .gdn_cs0_ok
    sub edx, r8d
.gdn_cs0_ok:
    shl r8d, 16
    or edx, r8d
    mov [rax + 0x5C], edx
.gdn_c_no_ring:
    mov rdi, [rbx + Q38Ctx.k_gdn_ops]
    mov rsi, rax
    mov edx, (40 * 256)
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; GDN delta128_sigmoid -> writes gdn_out[B, 6144] into qkv_buf_va
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.qkv_buf_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.qkv_conv_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.gdn_z_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Q38Ctx.gdn_a_va]
    mov [rax + 0x18], rcx
    mov rcx, [rbx + Q38Ctx.gdn_b_va]
    mov [rax + 0x20], rcx
    imul rcx, rbp, (48 * 128 * 128 * 4)
    add rcx, [rbx + Q38Ctx.gdn_ssm_va]  ; layer_base in slot 0
    mov r8d, [rbx + Q38Ctx.ring_cur]
    imul r8, [rbx + Q38Ctx.gdn_ssm_ring_stride]
    add r8, rcx
    mov [rax + 0x28], r8                ; src ssm_state[ring_cur]
    mov rdx, [r15 + Q38LayerGpu.p1_va]
    mov [rax + 0x30], rdx               ; neg_exp_a
    mov rdx, [r15 + Q38LayerGpu.p2_va]
    mov [rax + 0x38], rdx               ; dt_bias
    mov rdx, [r15 + Q38LayerGpu.p3_va]
    mov [rax + 0x40], rdx               ; norm_w
    mov [rax + 0x48], r13d
    mov dword [rax + 0x4C], 1           ; mode 1 = delta128_sigmoid
    cmp dword [rbx + Q38Ctx.verify_mode], 0
    je .gdn_s_no_ring
    mov [rax + 0x50], rcx               ; ring_base = layer_base
    mov rdx, [rbx + Q38Ctx.gdn_ssm_ring_stride]
    mov [rax + 0x58], edx               ; ring_stride
    mov edx, [rbx + Q38Ctx.ring_cur]
    inc edx
    mov r8d, [rbx + Q38Ctx.ring_n]
    cmp edx, r8d
    jb .gdn_ss0_ok
    sub edx, r8d
.gdn_ss0_ok:
    shl r8d, 16
    or edx, r8d
    mov [rax + 0x5C], edx
.gdn_s_no_ring:
    mov rdi, [rbx + Q38Ctx.k_gdn_ops]
    mov rsi, rax
    mov edx, (48 * 128)
    mov ecx, 128
    mov r8d, 2048
    mov r9d, 1
    call kfd_enqueue
    mov rdi, rbx
    mov esi, 4
    mov edx, 1
    call prof_acc

    ; GDN out_proj: sub_out = qkv_buf[B, 6144] @ lin2
    mov rdi, rbx
    lea rsi, [r15 + Q38LayerGpu.lin2]
    mov rdx, [rbx + Q38Ctx.sub_out_va]
    mov rcx, [rbx + Q38Ctx.qkv_buf_va]
    mov r8d, Q38_HIDDEN
    mov r9d, Q38_GDN_VAL_DIM
    push r13
    call dispatch_stq_lin
    add rsp, 8
    mov rdi, rbx
    mov esi, 3
    mov edx, 1
    call prof_acc
    jmp .after_mixer

    ; ===== FULL ATTN + QSA LAYER (24Q/2KV, YaRN 4x, QSA ratio=4 budget=2048) =====
.do_full_attn:
    mov rdi, rbx
    lea rsi, [r15 + Q38LayerGpu.lin0]
    mov rdx, [rbx + Q38Ctx.qkv_buf_va]
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov r8d, Q38_Q_GATE_DIM
    mov r9d, Q38_HIDDEN
    push r13
    call dispatch_stq_lin
    add rsp, 8

    mov rdi, rbx
    lea rsi, [r15 + Q38LayerGpu.lin1]
    mov rdx, [rbx + Q38Ctx.gdn_a_va] ; reuse as k_in[B, 512]
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov r8d, Q38_KV_DIM
    mov r9d, Q38_HIDDEN
    push r13
    call dispatch_stq_lin
    add rsp, 8

    mov rdi, rbx
    lea rsi, [r15 + Q38LayerGpu.lin2]
    mov rdx, [rbx + Q38Ctx.gdn_b_va] ; reuse as v_in[B, 512]
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov r8d, Q38_KV_DIM
    mov r9d, Q38_HIDDEN
    push r13
    call dispatch_stq_lin
    add rsp, 8

    mov rdi, rbx
    lea rsi, [r15 + Q38LayerGpu.lin4]
    mov rdx, [rbx + Q38Ctx.idx_qk_va]
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov r8d, Q38_IDX_QK_DIM
    mov r9d, Q38_HIDDEN
    push r13
    call dispatch_stq_lin
    add rsp, 8
    mov rdi, rbx
    mov esi, 5
    mov edx, 1
    call prof_acc

    ; Compute per-layer KV & QSA cache base pointers for state_idx (0..11)
    mov ebp, [r15 + Q38LayerGpu.state_idx]
    mov eax, [rbx + Q38Ctx.max_seq]
    ; kv_layer_stride = 2 * max_seq * 512 = max_seq * 1024
    imul r8, rax, 1024
    imul r8, rbp                    ; kv_off
    mov r9, r8
    add r8, [rbx + Q38Ctx.kv_k_va]  ; k_cache_layer
    add r9, [rbx + Q38Ctx.kv_v_va]  ; v_cache_layer
    imul r10, rax, 512
    imul r10, rbp
    add r10, [rbx + Q38Ctx.idx_k_raw_va]
    mov r11, rax
    shr r11, 2
    imul r11, r11, 256
    imul r11, rbp
    add r11, [rbx + Q38Ctx.idx_k_pool_va]

    ; mode 0: qk_norm_yarn_rope_store
    push r8
    push r9
    push r10
    push r11
    mov rdi, rbx
    call next_karg
    pop r11
    pop r10
    pop r9
    pop r8

    mov rcx, [rbx + Q38Ctx.qkv_conv_va] ; Q_rope out
    mov [rax + 0x00], rcx
    mov [rax + 0x08], r8
    mov [rax + 0x10], r9
    mov rcx, [rbx + Q38Ctx.qkv_buf_va]  ; q_gate_in
    mov [rax + 0x18], rcx
    mov rcx, [rbx + Q38Ctx.gdn_a_va]    ; k_in
    mov [rax + 0x20], rcx
    mov rcx, [rbx + Q38Ctx.gdn_b_va]    ; v_in
    mov [rax + 0x28], rcx
    mov rcx, [r15 + Q38LayerGpu.p0_va]  ; q_norm
    mov [rax + 0x30], rcx
    mov rcx, [r15 + Q38LayerGpu.p1_va]  ; k_norm
    mov [rax + 0x38], rcx
    mov [rax + 0x40], r13d
    mov ecx, [rsp + 4]
    mov [rax + 0x44], ecx               ; pos0
    mov ecx, [rbx + Q38Ctx.max_seq]
    mov [rax + 0x48], ecx
    mov dword [rax + 0x4C], 0           ; mode 0
    mov rcx, [rbx + Q38Ctx.yarn_inv_turns_va]
    mov [rax + 0x58], rcx

    push r8
    push r9
    push r10
    push r11
    imul edx, r13d, 26
    shl edx, 5                          ; B * 26 * 32
    mov rdi, [rbx + Q38Ctx.k_attn_ops]
    mov rsi, rax
    mov ecx, 32
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; mode 1: idx_qk_norm_rope_pool
    mov rdi, rbx
    call next_karg
    pop r11
    pop r10
    pop r9
    pop r8

    mov rcx, [rbx + Q38Ctx.idx_q_va]
    mov [rax + 0x00], rcx
    mov [rax + 0x08], r10               ; idx_k_raw
    mov [rax + 0x10], r11               ; idx_k_pool
    mov rcx, [rbx + Q38Ctx.idx_qk_va]
    mov [rax + 0x18], rcx
    mov rcx, [r15 + Q38LayerGpu.p2_va]  ; idx_q_norm
    mov [rax + 0x20], rcx
    mov rcx, [r15 + Q38LayerGpu.p3_va]  ; idx_k_norm
    mov [rax + 0x28], rcx
    mov [rax + 0x40], r13d
    mov ecx, [rsp + 4]
    mov [rax + 0x44], ecx
    mov ecx, [rbx + Q38Ctx.max_seq]
    mov [rax + 0x48], ecx
    mov dword [rax + 0x4C], 1           ; mode 1
    mov rcx, [rbx + Q38Ctx.yarn_inv_turns_va]
    mov [rax + 0x58], rcx

    push r8
    push r9
    push r11
    imul edx, r13d, 5
    shl edx, 5                          ; B * 5 * 32
    mov rdi, [rbx + Q38Ctx.k_attn_ops]
    mov rsi, rax
    mov ecx, 32
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; If (pos0 + B) > 2048: run QSA mode 2 (score) + mode 3 (topk512)
    mov eax, [rsp + 28]                 ; pos0 (+24 for 3 pushes)
    add eax, r13d
    shr eax, 2                          ; nv_max = (pos0 + B) >> 2
    cmp eax, Q38_QSA_TOPK
    jbe .skip_qsa_sel

    push rax                            ; save nv_max
    mov rdi, rbx
    call next_karg
    pop r10                             ; nv_max
    mov r11, [rsp + 0]                  ; idx_k_pool
    mov rcx, [rbx + Q38Ctx.qsa_scores_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.idx_q_va]
    mov [rax + 0x08], rcx
    mov [rax + 0x10], r11
    mov [rax + 0x40], r13d
    mov ecx, [rsp + 28]                 ; pos0
    mov [rax + 0x44], ecx
    mov ecx, [rbx + Q38Ctx.max_seq]
    mov [rax + 0x48], ecx
    mov dword [rax + 0x4C], 2           ; mode 2 = qsa_score
    shr ecx, 2                          ; score_stride = max_seq / 4
    mov [rax + 0x50], ecx
    mov [rax + 0x54], r10d              ; nv_max

    ; grid_x = B * ceil(nv_max / 128) * 128
    mov edx, r10d
    add edx, 127
    shr edx, 7
    imul edx, r13d
    shl edx, 7
    push r10
    mov rdi, [rbx + Q38Ctx.k_attn_ops]
    mov rsi, rax
    mov ecx, 128
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; mode 3: qsa_topk512
    mov rdi, rbx
    call next_karg
    pop r10
    mov rcx, [rbx + Q38Ctx.qsa_sel_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.qsa_scores_va]
    mov [rax + 0x08], rcx
    mov [rax + 0x40], r13d
    mov ecx, [rsp + 28]
    mov [rax + 0x44], ecx
    mov ecx, [rbx + Q38Ctx.max_seq]
    mov [rax + 0x48], ecx
    mov dword [rax + 0x4C], 3           ; mode 3 = qsa_topk512
    shr ecx, 2
    mov [rax + 0x50], ecx
    mov [rax + 0x54], r10d
    mov edx, r13d
    shl edx, 8                          ; B * 256
    mov rdi, [rbx + Q38Ctx.k_attn_ops]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 4096
    mov r9d, 1
    call kfd_enqueue
.skip_qsa_sel:

    ; mode 4: gqa_qsa_attn_gate -> gdn_z_va[B, 6144]
    mov rdi, rbx
    call next_karg
    pop r11
    pop r9                              ; v_cache_layer
    pop r8                              ; k_cache_layer

    mov rcx, [rbx + Q38Ctx.gdn_z_va]    ; attn_out[B, 24, 256]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.qkv_conv_va] ; Q_rope
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.qkv_buf_va]  ; q_gate_in
    mov [rax + 0x10], rcx
    mov [rax + 0x18], r8
    mov [rax + 0x20], r9
    mov rcx, [rbx + Q38Ctx.qsa_sel_va]
    mov [rax + 0x28], rcx
    mov [rax + 0x40], r13d
    mov ecx, [rsp + 4]
    mov [rax + 0x44], ecx
    mov ecx, [rbx + Q38Ctx.max_seq]
    mov [rax + 0x48], ecx
    mov dword [rax + 0x4C], 4           ; mode 4 (8-wave Split-KV)
    imul edx, r13d, 24
    shl edx, 8                          ; B * 24 * 256
    mov rdi, [rbx + Q38Ctx.k_attn_ops]
    mov rsi, rax
    mov ecx, 256
    mov r8d, 8704
    mov r9d, 1
    call kfd_enqueue
    mov rdi, rbx
    mov esi, 6
    mov edx, 1
    call prof_acc

    ; o_proj: sub_out = gdn_z[B, 6144] @ lin3
    mov rdi, rbx
    lea rsi, [r15 + Q38LayerGpu.lin3]
    mov rdx, [rbx + Q38Ctx.sub_out_va]
    mov rcx, [rbx + Q38Ctx.gdn_z_va]
    mov r8d, Q38_HIDDEN
    mov r9d, Q38_Q_DIM
    push r13
    call dispatch_stq_lin
    add rsp, 8
    mov rdi, rbx
    mov esi, 5
    mov edx, 1
    call prof_acc

.after_mixer:
    ; --- Attention Sublayer HC Write ---
    mov rdi, rbx
    mov rsi, [rbx + Q38Ctx.x_hc_va]
    mov rdx, [rbx + Q38Ctx.sub_out_va]
    mov ecx, r13d
    call dispatch_hc_write

    ; --- MoE Sublayer HC Read ---
    mov rdi, rbx
    lea rsi, [r15 + Q38LayerGpu.hc_mlp]
    mov rdx, [rbx + Q38Ctx.x_hc_va]
    mov ecx, r13d
    mov r8d, 1
    call dispatch_hc_read
    mov rdi, rbx
    mov esi, 2
    mov edx, 1
    call prof_acc

    ; --- MoE Router + Shared Expert ---
    ; 1. Router BF16 GEMV + sh_gate_logit
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.router_logits_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.sh_gate_logit_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov [rax + 0x10], rcx
    mov rcx, [r15 + Q38LayerGpu.router_w_va]
    mov [rax + 0x18], rcx
    mov rcx, [r15 + Q38LayerGpu.sh_gate_w_va]
    mov [rax + 0x20], rcx
    mov [rax + 0x28], r13d
    mov dword [rax + 0x30], 0           ; mode 0 = router_bf16_gemv (8-tok batched)
    mov edx, r13d
    add edx, 7
    shr edx, 3
    imul edx, edx, 129
    shl edx, 7                          ; ceil(B/8) * 129 * 128
    mov rdi, [rbx + Q38Ctx.k_moe_ops]
    mov rsi, rax
    mov ecx, 128
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; 2. Softmax Top-10 -> GTT handshake topk_ids & topk_w
    mov rdi, rbx
    call next_karg
    lea rcx, [r12 + Q38_HS_TOPK_IDS_OFF]
    mov [rax + 0x00], rcx
    lea rcx, [r12 + Q38_HS_TOPK_W_OFF]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.router_logits_va]
    mov [rax + 0x10], rcx
    mov [rax + 0x28], r13d
    mov dword [rax + 0x30], 1           ; mode 1 = softmax_top10
    mov edx, r13d
    shl edx, 5                          ; B * 32
    mov rdi, [rbx + Q38Ctx.k_moe_ops]
    mov rsi, rax
    mov ecx, 32
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; 3. Shared expert (gate, up, swiglu, down)
    mov rdi, rbx
    lea rsi, [r15 + Q38LayerGpu.sh_gate]
    mov rdx, [rbx + Q38Ctx.sh_gate_va]
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov r8d, Q38_SHEXP_INTER
    mov r9d, Q38_HIDDEN
    push r13
    call dispatch_stq_lin
    add rsp, 8

    mov rdi, rbx
    lea rsi, [r15 + Q38LayerGpu.sh_up]
    mov rdx, [rbx + Q38Ctx.sh_up_va]
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov r8d, Q38_SHEXP_INTER
    mov r9d, Q38_HIDDEN
    push r13
    call dispatch_stq_lin
    add rsp, 8

    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.sh_gate_va]
    mov [rax + 0x00], rcx
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.sh_up_va]
    mov [rax + 0x10], rcx
    mov [rax + 0x28], r13d
    mov dword [rax + 0x2C], Q38_SHEXP_INTER
    mov dword [rax + 0x30], 2           ; mode 2 = swiglu_inplace
    imul edx, r13d, Q38_SHEXP_INTER
    add edx, 255
    and edx, ~255
    mov rdi, [rbx + Q38Ctx.k_moe_ops]
    mov rsi, rax
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    mov rdi, rbx
    lea rsi, [r15 + Q38LayerGpu.sh_down]
    mov rdx, [rbx + Q38Ctx.sh_down_va]
    mov rcx, [rbx + Q38Ctx.sh_gate_va]
    mov r8d, Q38_HIDDEN
    mov r9d, Q38_SHEXP_INTER
    push r13
    call dispatch_stq_lin
    add rsp, 8

    ; 4. Dispatch routed + shared MoE combine -> sub_out_va
    mov rdi, rbx
    mov rsi, r15
    mov edx, r14d
    mov ecx, r13d
    call run_moe_routed
    test eax, eax
    js .rol_ret

    ; --- MoE Sublayer HC Write ---
    mov rdi, rbx
    mov rsi, [rbx + Q38Ctx.x_hc_va]
    mov rdx, [rbx + Q38Ctx.sub_out_va]
    mov ecx, r13d
    call dispatch_hc_write
    mov rdi, rbx
    mov esi, 2
    mov edx, 1
    call prof_acc

    xor eax, eax
.rol_ret:
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; Internal: run_final_head(ctx [rdi], src_xhc_va [rsi], n_head_toks [edx]) -> i64
; Runs Final HC Mixer, saves MTP x_hc (if active), runs 2-bit screened or exact
; LM head for n_head_toks (1..4), syncs, and returns argmax_id[0].
; ============================================================================
run_final_head:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    mov rbx, rdi
    mov r13, rsi                    ; src_xhc_va
    mov r14d, edx                   ; n_head_toks
    mov r12, [rbx + Q38Ctx.gtt_hs_va]

.head_run_mix:
    ; Run final_mixer HC read (no inject) -> x_mixed_va[0..n_head_toks-1]
    mov rdi, rbx
    lea rsi, [rbx + Q38Ctx.weights + Q38Weights.final_mixer]
    mov rdx, r13
    mov ecx, r14d
    xor r8d, r8d
    call dispatch_hc_read
    mov rdi, rbx
    mov esi, 2
    mov edx, 1
    call prof_acc

    ; Save x_hc[0..n_head_toks-1] -> mtp_xhc_save_va if MTP active
    cmp dword [rbx + Q38Ctx.mtp_active], 0
    je .do_lm_head
    mov rdi, rbx
    call next_karg
    lea rcx, [rax + 0x20]
    mov [rax + 0x00], rcx               ; jobs_ptr -> inline WsCopyJob at +0x20
    mov dword [rax + 0x08], 1           ; n_jobs = 1
    mov dword [rax + 0x0C], 2           ; wgs_shift = 2 (4 WGs)
    mov [rax + 0x20], r13               ; job.src_va
    mov rcx, [rbx + Q38Ctx.mtp_xhc_save_va]
    mov [rax + 0x28], rcx               ; job.dst_va = mtp_xhc_save_va
    imul ecx, r14d, (40960 >> 4)        ; job.n_vec4 = n_head_toks * 2560
    mov [rax + 0x30], ecx
    mov rdi, [rbx + Q38Ctx.k_stream_copy]
    mov rsi, rax
    mov edx, (4 * 256)
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

.do_lm_head:
    cmp dword [rbx + Q38Ctx.head_screen_active], 0
    je .exact_lm_head

    ; --- 2-Bit Screened LM Head (batched B = n_head_toks in 1..4) ---
    ; 1. Screen all 1940 chunks for all n_head_toks
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.head_scores_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.logits_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.head_w2bit_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov [rax + 0x18], rcx
    mov dword [rax + 0x20], Q38_VOCAB
    mov dword [rax + 0x24], Q38_HIDDEN
    mov [rax + 0x28], r14d              ; n_tok = n_head_toks
    mov rdi, [rbx + Q38Ctx.k_head_screen]
    mov rsi, rax
    mov edx, (Q38_HEAD_CHUNKS * 128)
    mov ecx, 128
    mov r8d, 2048
    mov r9d, 1
    call kfd_enqueue

    ; 2. Pick exact top-64 chunks per token (grid_x = n_head_toks * 32)
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.head_hot_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.head_scores_va]
    mov [rax + 0x10], rcx
    mov dword [rax + 0x20], Q38_HEAD_CHUNKS
    mov dword [rax + 0x24], Q38_HEAD_SCREEN_H
    mov [rax + 0x28], r14d
    mov dword [rax + 0x2C], 0           ; mode 0 = top-H chunks
    mov edx, r14d
    shl edx, 5                          ; n_head_toks * 32
    mov rdi, [rbx + Q38Ctx.k_head_pick]
    mov rsi, rax
    mov ecx, 32
    mov r8d, 8192
    mov r9d, 1
    call kfd_enqueue

    ; 3. Exact SPEC1 verify of the 64 candidate chunks per token
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.head_pval_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.head_pidx_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.head_hot_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Q38Ctx.weights + Q38Weights.lm_head + Q38StqLin.trellis_va]
    mov [rax + 0x18], rcx
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov [rax + 0x20], rcx
    mov rcx, [rbx + Q38Ctx.weights + Q38Weights.lm_head + Q38StqLin.suh_va]
    mov [rax + 0x28], rcx
    mov rcx, [rbx + Q38Ctx.weights + Q38Weights.lm_head + Q38StqLin.svh_va]
    mov [rax + 0x30], rcx
    mov dword [rax + 0x38], Q38_VOCAB
    mov dword [rax + 0x3C], Q38_HIDDEN
    mov dword [rax + 0x40], Q38_HEAD_SCREEN_H
    mov [rax + 0x44], r14d
    mov ecx, [rbx + Q38Ctx.weights + Q38Weights.lm_head + Q38StqLin.n_rate]
    cmp ecx, 96
    je .hv_96
    mov dword [rax + 0x48], SPEC1_N80_MULT
    mov dword [rax + 0x4C], SPEC1_N80_MASK
    mov rdi, [rbx + Q38Ctx.k_head_verify_n80]
    jmp .hv_enq
.hv_96:
    mov dword [rax + 0x48], SPEC1_N96_MULT
    mov dword [rax + 0x4C], SPEC1_N96_MASK
    mov rdi, [rbx + Q38Ctx.k_head_verify_n96]
.hv_enq:
    mov dword [rax + 0x50], SPEC1_WIN_W15
    mov ecx, [rbx + Q38Ctx.weights + Q38Weights.lm_head + Q38StqLin.tile_order]
    mov [rax + 0x54], ecx
    mov rsi, rax
    imul edx, r14d, (Q38_HEAD_SCREEN_H * 256)
    mov ecx, 256
    mov r8d, 4096
    mov r9d, 1
    call kfd_enqueue

    ; 4. Final argmax across the 64 verified chunks per token -> argmax_id[0..n_head_toks-1]
    mov rdi, rbx
    call next_karg
    lea rcx, [r12 + Q38_HS_ARGMAX_ID_OFF]
    mov [rax + 0x00], rcx
    lea rcx, [r12 + Q38_HS_ARGMAX_VAL_OFF]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.head_pval_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Q38Ctx.head_pidx_va]
    mov [rax + 0x18], rcx
    mov dword [rax + 0x20], Q38_HEAD_SCREEN_H
    mov dword [rax + 0x24], 1
    mov [rax + 0x28], r14d
    mov dword [rax + 0x2C], 1           ; mode 1 = final argmax
    mov edx, r14d
    shl edx, 5                          ; n_head_toks * 32
    mov rdi, [rbx + Q38Ctx.k_head_pick]
    mov rsi, rax
    mov ecx, 32
    mov r8d, 8192
    mov r9d, 1
    call kfd_enqueue
    jmp .sync_ret_tok

    ; --- Exact Full 248,320 LM Head (--no-head-screen, handles 1..4 tokens) ---
.exact_lm_head:
    xor ebp, ebp                        ; b = 0..n_head_toks-1
.ex_head_lp:
    cmp ebp, r14d
    jae .sync_ret_tok
    imul rcx, rbp, 10240
    add rcx, [rbx + Q38Ctx.x_mixed_va]
    mov rdi, rbx
    lea rsi, [rbx + Q38Ctx.weights + Q38Weights.lm_head]
    mov rdx, [rbx + Q38Ctx.logits_va]
    mov r8d, Q38_VOCAB
    mov r9d, Q38_HIDDEN
    push 1
    call dispatch_stq_lin
    add rsp, 8

    mov rdi, rbx
    call next_karg
    lea rcx, [r12 + Q38_HS_ARGMAX_ID_OFF + rbp*4]
    mov [rax + 0x00], rcx
    lea rcx, [r12 + Q38_HS_ARGMAX_VAL_OFF + rbp*4]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.logits_va]
    mov [rax + 0x10], rcx
    mov dword [rax + 0x2C], Q38_VOCAB
    mov dword [rax + 0x30], 4           ; mode 4 = argmax_f32
    mov rdi, [rbx + Q38Ctx.k_moe_ops]
    mov rsi, rax
    mov edx, 256
    mov ecx, 256
    mov r8d, 2048
    mov r9d, 1
    call kfd_enqueue
    inc ebp
    jmp .ex_head_lp

.sync_ret_tok:
    call kfd_kick
    call kfd_sync
    test rax, rax
    js kfd_batch_abort
    mov rdi, rbx
    mov esi, 10
    xor edx, edx
    call prof_acc
    mov eax, [r12 + Q38_HS_ARGMAX_ID_OFF]
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; q38_prefill_prompt(ctx [rdi], tok_ids_u32 [rsi], n_toks [edx]) -> i64
; Layer-Major Prompt Prefill (strict 2-hop SSD -> Pool B -> Pool A on R9700,
; 100% resident on Halo). For n_toks > pf_chunk && pf_chunk > 1, runs all
; chunks of Layer L before advancing to Layer L+1 so each layer's 512 routed
; experts (~610 MiB) stay 100% hot in Pool A VRAM across all chunks (1x SSD
; read per prompt regardless of 1K / 4K / 16K context length!).
; ============================================================================
q38_prefill_prompt:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 48
    ; [rsp+0]=tok_ids, [rsp+8]=n_toks, [rsp+16]=orig_x_hc_va, [rsp+24]=L, [rsp+28]=pos0
    mov rbx, rdi                    ; ctx
    mov [rsp + 0], rsi
    mov [rsp + 8], edx

    ; Bounds check
    cmp edx, [rbx + Q38Ctx.max_seq]
    ja .lm_err_seq
    test edx, edx
    jz .lm_err_param

    ; Small prompt (<= pf_chunk) OR --pf-chunk 1 parity test -> standard chunk loop
    mov eax, [rbx + Q38Ctx.pf_chunk]
    cmp eax, 1
    jbe .lm_chunk_fallback
    cmp edx, eax
    jbe .lm_chunk_fallback

    ; Copy all n_toks -> ctx.hist_buf[0..n_toks-1]
    mov rdi, [rbx + Q38Ctx.hist_buf]
    mov ecx, edx
    rep movsd

    ; Ensure lazy lm_xhc_va >= n_toks * 40960 (non-coherent cached GTT: 0 VRAM on R9700!)
    mov eax, [rsp + 8]
    imul r14, rax, 40960
    add r14, 0x1FFFFF
    and r14, ~0x1FFFFF
    cmp r14, [rbx + Q38Ctx.lm_xhc_bytes]
    jbe .lm_buf_ok
    mov rdi, r14
    mov esi, F_GTT_NC
    call kfd_alloc
    test rax, rax
    jz .lm_err_kfd
    mov [rbx + Q38Ctx.lm_xhc_va], rax
    mov [rbx + Q38Ctx.lm_xhc_bytes], r14
.lm_buf_ok:

    mov r12, [rbx + Q38Ctx.gtt_hs_va]
    mov rax, [rbx + Q38Ctx.x_hc_va]
    mov [rsp + 16], rax             ; save orig_x_hc_va

    ; --- Step 0: Embed all chunks into lm_xhc_va[0..n_toks-1] ---
    mov rdi, rbx
    call prof_mark
    xor r13d, r13d                  ; pos0 = 0
.lm_emb_lp:
    mov r14d, [rsp + 8]
    sub r14d, r13d                  ; rem
    jbe .lm_emb_done
    mov eax, [rbx + Q38Ctx.pf_chunk]
    cmp r14d, eax
    cmova r14d, eax                 ; B = min(pf_chunk, rem)

    ; Copy B token IDs -> gtt_hs_va + Q38_HS_TOKS_OFF
    mov rsi, [rbx + Q38Ctx.hist_buf]
    lea rsi, [rsi + r13*4]
    lea rdi, [r12 + Q38_HS_TOKS_OFF]
    mov ecx, r14d
    rep movsd

    mov rdi, rbx
    call next_karg
    imul rcx, r13, 40960
    add rcx, [rbx + Q38Ctx.lm_xhc_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.weights + Q38Weights.embed + Q38Q8Lin.w_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.weights + Q38Weights.embed + Q38Q8Lin.sc_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Q38Ctx.weights + Q38Weights.embed + Q38Q8Lin.bi_va]
    mov [rax + 0x18], rcx
    lea rcx, [r12 + Q38_HS_TOKS_OFF]
    mov [rax + 0x20], rcx
    mov [rax + 0x28], r14d          ; B
    mov dword [rax + 0x2C], 1       ; tile_hc = 1
    imul edx, r14d, 10
    shl edx, 8
    mov rdi, [rbx + Q38Ctx.k_embed_q8]
    mov rsi, rax
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 3
    call kfd_enqueue
    call kfd_kick
    call kfd_sync
    test rax, rax
    js kfd_batch_abort

    add r13d, r14d
    jmp .lm_emb_lp
.lm_emb_done:
    mov rdi, rbx
    mov esi, 11
    xor edx, edx
    call prof_acc

    ; --- Step 1: Layer-Major Loop (L = 0 .. n_layers-1, all chunks per layer) ---
    mov dword [rsp + 24], 0         ; L = 0
.lm_layer_lp:
    mov r15d, [rsp + 24]
    cmp r15d, [rbx + Q38Ctx.n_layers]
    jae .lm_layers_done

    mov dword [rsp + 28], 0         ; pos0 = 0
.lm_chunk_lp:
    mov r13d, [rsp + 28]            ; pos0
    mov r14d, [rsp + 8]
    sub r14d, r13d                  ; rem
    jbe .lm_next_layer
    mov eax, [rbx + Q38Ctx.pf_chunk]
    cmp r14d, eax
    cmova r14d, eax                 ; B = min(pf_chunk, rem)

    ; On Layer 1 with PLE active: gather PLE embeddings for this chunk right before Layer 1
    cmp r15d, Q38_PLE_LAYER
    jne .lm_no_ple
    cmp dword [rbx + Q38Ctx.ple_active], 0
    je .lm_no_ple
    call kfd_kick
    call kfd_sync
    test rax, rax
    js kfd_batch_abort
    mov rdi, rbx
    call prof_mark
    lea rdi, [rbx + Q38Ctx.weights + Q38Weights.ple_table]
    mov rsi, [rbx + Q38Ctx.hist_buf]
    mov edx, r13d                   ; pos0
    mov ecx, r14d                   ; B
    mov r8, [rbx + Q38Ctx.ple_host_buf]
    call q38_ple_gather_f32
    test eax, eax
    js .lm_restore_ret
    mov rdi, [rbx + Q38Ctx.ple_emb_va]
    mov rsi, [rbx + Q38Ctx.ple_host_buf]
    imul rcx, r14, 1280
    rep movsq
%ifndef GFX1151
    call kfd_hdp_flush
%endif
    mov rdi, rbx
    xor esi, esi
    xor edx, edx
    call prof_acc
.lm_no_ple:

    ; Point ctx.x_hc_va to lm_xhc_va[pos0] and run Layer L on chunk [pos0 .. pos0+B-1]
    imul rax, r13, 40960
    add rax, [rbx + Q38Ctx.lm_xhc_va]
    mov [rbx + Q38Ctx.x_hc_va], rax

    mov rdi, rbx
    mov esi, r15d                   ; L
    mov edx, r14d                   ; B
    mov ecx, r13d                   ; pos0
    call run_one_layer
    test eax, eax
    js .lm_restore_ret

    add [rsp + 28], r14d
    jmp .lm_chunk_lp

.lm_next_layer:
    inc dword [rsp + 24]
    jmp .lm_layer_lp

.lm_layers_done:
    mov rax, [rsp + 16]
    mov [rbx + Q38Ctx.x_hc_va], rax ; restore orig_x_hc_va
    mov eax, [rsp + 8]
    mov [rbx + Q38Ctx.cur_pos], eax

    ; --- Step 2: Final HC Mixer + LM Head on last token (n_toks - 1) ---
    dec eax
    imul rsi, rax, 40960
    add rsi, [rbx + Q38Ctx.lm_xhc_va]
    mov rdi, rbx
    mov edx, 1
    call run_final_head
    jmp .lm_ret

.lm_restore_ret:
    push rax
    mov rax, [rsp + 24]             ; orig_x_hc_va (+8 for push)
    mov [rbx + Q38Ctx.x_hc_va], rax
    pop rax
    jmp .lm_ret

    ; Chunk-major fallback (for n_toks <= pf_chunk OR --pf-chunk 1 parity test)
.lm_chunk_fallback:
    xor r13d, r13d                  ; pos0 = 0
.fb_lp:
    mov r14d, [rsp + 8]
    sub r14d, r13d
    mov ecx, [rbx + Q38Ctx.pf_chunk]
    cmp r14d, ecx
    jbe .fb_last
    mov rdi, rbx
    mov rsi, [rsp + 0]
    lea rsi, [rsi + r13*4]
    mov edx, ecx
    mov ecx, r13d
    xor r8d, r8d
    call q38_forward_batch
    test rax, rax
    js .lm_ret
    add r13d, [rbx + Q38Ctx.pf_chunk]
    jmp .fb_lp
.fb_last:
    mov rdi, rbx
    mov rsi, [rsp + 0]
    lea rsi, [rsi + r13*4]
    mov edx, r14d
    mov ecx, r13d
    mov r8d, 1
    call q38_forward_batch
    jmp .lm_ret

.lm_err_param:
    mov rax, Q38_ERR_PARAM
    jmp .lm_ret
.lm_err_seq:
    mov rax, Q38_ERR_SEQ
    jmp .lm_ret
.lm_err_kfd:
    mov rax, Q38_ERR_KFD
.lm_ret:
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; q38_forward_verify(ctx [rdi], tok_ids_u32 [rsi], n_toks [edx], pos0 [ecx], out_preds_u32 [r8]) -> i32
; Speculative multi-token verification (B = 1..4):
;   - Writes per-token GDN/PLE post-states into state ring slots (cur+1+t) % ring_n
;   - Saves all B post-L47 x_hc slots into mtp_xhc_save_va[0..B-1]
;   - Evaluates batched LM head for all B tokens -> writes out_preds_u32[0..B-1]
; ============================================================================
q38_forward_verify:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12d, edx                       ; B
    mov r13, r8                         ; out_preds_u32
    mov dword [rbx + Q38Ctx.verify_mode], 1
    mov r8d, 1                          ; do_logits = 1
    call q38_forward_batch
    mov dword [rbx + Q38Ctx.verify_mode], 0
    test rax, rax
    js .vf_ret
    ; Copy B argmax IDs from gtt_hs_va -> out_preds_u32[0..B-1]
    mov rcx, [rbx + Q38Ctx.gtt_hs_va]
    xor edx, edx
.vf_cp:
    cmp edx, r12d
    jae .vf_ok
    mov eax, [rcx + Q38_HS_ARGMAX_ID_OFF + rdx*4]
    mov [r13 + rdx*4], eax
    inc edx
    jmp .vf_cp
.vf_ok:
    xor eax, eax
.vf_ret:
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; q38_ring_commit(ctx [rdi], n_accept_drafts [esi])
; O(1) zero-copy state ring commit/rollback: ring_cur = (ring_cur + 1 + a) % ring_n
; ============================================================================
q38_ring_commit:
    mov eax, [rdi + Q38Ctx.ring_cur]
    add eax, esi
    inc eax
    mov ecx, [rdi + Q38Ctx.ring_n]
    xor edx, edx
    div ecx
    mov [rdi + Q38Ctx.ring_cur], edx
    ret

; ============================================================================
; q38_mtp_draft(ctx [rdi], tok_u32 [esi], pos [edx], xhc_slot_idx [ecx]) -> i64
; Runs the 1-layer MTP-1 head on (mtp_xhc_save[xhc_slot_idx], tok_u32) at pos:
;   - Zero mid-draft sync via k_q38_moe_prep_res + split_u=2
;   - Saves post-layer-0 x_hc into mtp_xhc_save[7] for depth >= 2 chaining
; ============================================================================
q38_mtp_draft:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32
    ; [rsp+0]=pos, [rsp+4]=xhc_slot_idx
    mov rbx, rdi
    mov [rsp + 0], edx
    mov [rsp + 4], ecx
    cmp dword [rbx + Q38Ctx.mtp_active], 0
    je .mtp_disabled

    mov r12, [rbx + Q38Ctx.gtt_hs_va]
    mov [r12 + Q38_HS_TOKS_OFF], esi
    lea r15, [rbx + Q38Ctx.weights + Q38Weights.mtp]

    ; 1. Embed tok (tile_hc=0) -> x_mixed_va[2560]
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.weights + Q38Weights.embed + Q38Q8Lin.w_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.weights + Q38Weights.embed + Q38Q8Lin.sc_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Q38Ctx.weights + Q38Weights.embed + Q38Q8Lin.bi_va]
    mov [rax + 0x18], rcx
    lea rcx, [r12 + Q38_HS_TOKS_OFF]
    mov [rax + 0x20], rcx
    mov dword [rax + 0x28], 1
    mov dword [rax + 0x2C], 0           ; single [1, 2560]
    mov rdi, [rbx + Q38Ctx.k_embed_q8]
    mov rsi, rax
    mov edx, (10 * 256)
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; 2. pre_fc_norm_embedding (2560) -> mtp_en_va; pre_fc_norm_hidden (10240) -> mtp_hn_va
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.mtp_en_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov [rax + 0x08], rcx
    mov rcx, [r15 + Q38MtpGpu.pre_norm_emb_va]
    mov [rax + 0x10], rcx
    mov dword [rax + 0x28], 1
    mov dword [rax + 0x2C], Q38_HIDDEN
    mov dword [rax + 0x30], 6           ; mode 6 = rmsnorm
    mov rdi, [rbx + Q38Ctx.k_hc_ops]
    mov rsi, rax
    mov edx, 256
    mov ecx, 256
    mov r8d, 1024
    mov r9d, 1
    call kfd_enqueue

    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.mtp_hn_va]
    mov [rax + 0x00], rcx
    mov ecx, [rsp + 4]                  ; xhc_slot_idx (0..3 or 7)
    imul rcx, rcx, 40960
    add rcx, [rbx + Q38Ctx.mtp_xhc_save_va]
    mov [rax + 0x08], rcx
    mov rcx, [r15 + Q38MtpGpu.pre_norm_hid_va]
    mov [rax + 0x10], rcx
    mov dword [rax + 0x28], 1
    mov dword [rax + 0x2C], Q38_HC_DIM
    mov dword [rax + 0x30], 6           ; mode 6 = rmsnorm over all 10240
    mov rdi, [rbx + Q38Ctx.k_hc_ops]
    mov rsi, rax
    mov edx, 256
    mov ecx, 256
    mov r8d, 1024
    mov r9d, 1
    call kfd_enqueue

    ; 3. fc_emb(mtp_en) -> sub_out_va[2560]; fc_hid(mtp_hn[4, 2560]) -> x_n4_va[4, 2560]
    mov rdi, rbx
    lea rsi, [r15 + Q38MtpGpu.fc_emb]
    mov rdx, [rbx + Q38Ctx.sub_out_va]
    mov rcx, [rbx + Q38Ctx.mtp_en_va]
    mov r8d, Q38_HIDDEN
    mov r9d, Q38_HIDDEN
    push 0
    push 0
    push 1
    call dispatch_q8_lin
    add rsp, 24

    mov rdi, rbx
    lea rsi, [r15 + Q38MtpGpu.fc_hid]
    mov rdx, [rbx + Q38Ctx.x_n4_va]
    mov rcx, [rbx + Q38Ctx.mtp_hn_va]
    mov r8d, Q38_HIDDEN
    mov r9d, Q38_HIDDEN
    push 0
    push 0
    push 4                              ; 4 streams batched
    call dispatch_q8_lin
    add rsp, 24

    ; Combine: x_hc = x_n4 + broadcast(sub_out)
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.x_hc_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.x_n4_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.sub_out_va]
    mov [rax + 0x10], rcx
    mov dword [rax + 0x28], 1
    mov dword [rax + 0x30], 7           ; mode 7 = mtp_combine
    mov rdi, [rbx + Q38Ctx.k_hc_ops]
    mov rsi, rax
    mov edx, (40 * 256)
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; 4. MTP Layer 0 Attn HC read + Q8 Full Attn/QSA (state slot 12)
    mov rdi, rbx
    lea rsi, [r15 + Q38MtpGpu.hc_attn]
    mov rdx, [rbx + Q38Ctx.x_hc_va]
    mov ecx, 1
    mov r8d, 1
    call dispatch_hc_read

    mov rdi, rbx
    lea rsi, [r15 + Q38MtpGpu.q_proj]
    mov rdx, [rbx + Q38Ctx.qkv_buf_va]
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov r8d, Q38_Q_GATE_DIM
    mov r9d, Q38_HIDDEN
    push 0
    push 0
    push 1
    call dispatch_q8_lin
    add rsp, 24

    mov rdi, rbx
    lea rsi, [r15 + Q38MtpGpu.k_proj]
    mov rdx, [rbx + Q38Ctx.gdn_a_va]
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov r8d, Q38_KV_DIM
    mov r9d, Q38_HIDDEN
    push 0
    push 0
    push 1
    call dispatch_q8_lin
    add rsp, 24

    mov rdi, rbx
    lea rsi, [r15 + Q38MtpGpu.v_proj]
    mov rdx, [rbx + Q38Ctx.gdn_b_va]
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov r8d, Q38_KV_DIM
    mov r9d, Q38_HIDDEN
    push 0
    push 0
    push 1
    call dispatch_q8_lin
    add rsp, 24

    mov rdi, rbx
    lea rsi, [r15 + Q38MtpGpu.idx_qk]
    mov rdx, [rbx + Q38Ctx.idx_qk_va]
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov r8d, Q38_IDX_QK_DIM
    mov r9d, Q38_HIDDEN
    push 0
    push 0
    push 1
    call dispatch_q8_lin
    add rsp, 24

    ; Slot 12 KV & QSA cache pointers
    mov eax, [rbx + Q38Ctx.max_seq]
    imul r8, rax, (12 * 1024)
    mov r9, r8
    add r8, [rbx + Q38Ctx.kv_k_va]
    add r9, [rbx + Q38Ctx.kv_v_va]
    imul r10, rax, (12 * 512)
    add r10, [rbx + Q38Ctx.idx_k_raw_va]
    mov r11, rax
    shr r11, 2
    imul r11, r11, (12 * 256)
    add r11, [rbx + Q38Ctx.idx_k_pool_va]

    push r8
    push r9
    push r10
    push r11
    mov rdi, rbx
    call next_karg
    pop r11
    pop r10
    pop r9
    pop r8
    mov rcx, [rbx + Q38Ctx.qkv_conv_va]
    mov [rax + 0x00], rcx
    mov [rax + 0x08], r8
    mov [rax + 0x10], r9
    mov rcx, [rbx + Q38Ctx.qkv_buf_va]
    mov [rax + 0x18], rcx
    mov rcx, [rbx + Q38Ctx.gdn_a_va]
    mov [rax + 0x20], rcx
    mov rcx, [rbx + Q38Ctx.gdn_b_va]
    mov [rax + 0x28], rcx
    mov rcx, [r15 + Q38MtpGpu.q_norm_va]
    mov [rax + 0x30], rcx
    mov rcx, [r15 + Q38MtpGpu.k_norm_va]
    mov [rax + 0x38], rcx
    mov dword [rax + 0x40], 1
    mov ecx, [rsp + 0]
    mov [rax + 0x44], ecx
    mov ecx, [rbx + Q38Ctx.max_seq]
    mov [rax + 0x48], ecx
    mov dword [rax + 0x4C], 0
    mov rcx, [rbx + Q38Ctx.yarn_inv_turns_va]
    mov [rax + 0x58], rcx
    push r8
    push r9
    push r10
    push r11
    mov rdi, [rbx + Q38Ctx.k_attn_ops]
    mov rsi, rax
    mov edx, (26 * 32)
    mov ecx, 32
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; MTP mode 1: idx_qk_norm_rope_pool (slot 12)
    mov rdi, rbx
    call next_karg
    pop r11
    pop r10
    pop r9
    pop r8
    mov rcx, [rbx + Q38Ctx.idx_q_va]
    mov [rax + 0x00], rcx
    mov [rax + 0x08], r10
    mov [rax + 0x10], r11
    mov rcx, [rbx + Q38Ctx.idx_qk_va]
    mov [rax + 0x18], rcx
    mov rcx, [r15 + Q38MtpGpu.idx_q_norm_va]
    mov [rax + 0x20], rcx
    mov rcx, [r15 + Q38MtpGpu.idx_k_norm_va]
    mov [rax + 0x28], rcx
    mov dword [rax + 0x40], 1
    mov ecx, [rsp + 0]
    mov [rax + 0x44], ecx
    mov ecx, [rbx + Q38Ctx.max_seq]
    mov [rax + 0x48], ecx
    mov dword [rax + 0x4C], 1
    mov rcx, [rbx + Q38Ctx.yarn_inv_turns_va]
    mov [rax + 0x58], rcx
    push r8
    push r9
    push r11
    mov rdi, [rbx + Q38Ctx.k_attn_ops]
    mov rsi, rax
    mov edx, (5 * 32)
    mov ecx, 32
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; If (pos + 1) > 2048: run QSA mode 2 (score) + mode 3 (topk512)
    mov eax, [rsp + 24]
    inc eax
    shr eax, 2
    cmp eax, Q38_QSA_TOPK
    jbe .mtp_skip_qsa_sel
    push rax
    mov rdi, rbx
    call next_karg
    pop r10
    mov r11, [rsp + 0]
    mov rcx, [rbx + Q38Ctx.qsa_scores_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.idx_q_va]
    mov [rax + 0x08], rcx
    mov [rax + 0x10], r11
    mov dword [rax + 0x40], 1
    mov ecx, [rsp + 24]
    mov [rax + 0x44], ecx
    mov ecx, [rbx + Q38Ctx.max_seq]
    mov [rax + 0x48], ecx
    mov dword [rax + 0x4C], 2
    shr ecx, 2
    mov [rax + 0x50], ecx
    mov [rax + 0x54], r10d
    mov edx, r10d
    add edx, 127
    shr edx, 7
    shl edx, 7
    push r10
    mov rdi, [rbx + Q38Ctx.k_attn_ops]
    mov rsi, rax
    mov ecx, 128
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    mov rdi, rbx
    call next_karg
    pop r10
    mov rcx, [rbx + Q38Ctx.qsa_sel_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.qsa_scores_va]
    mov [rax + 0x08], rcx
    mov dword [rax + 0x40], 1
    mov ecx, [rsp + 24]
    mov [rax + 0x44], ecx
    mov ecx, [rbx + Q38Ctx.max_seq]
    mov [rax + 0x48], ecx
    mov dword [rax + 0x4C], 3
    shr ecx, 2
    mov [rax + 0x50], ecx
    mov [rax + 0x54], r10d
    mov rdi, [rbx + Q38Ctx.k_attn_ops]
    mov rsi, rax
    mov edx, 256
    mov ecx, 256
    mov r8d, 4096
    mov r9d, 1
    call kfd_enqueue
.mtp_skip_qsa_sel:

    ; MTP GQA attention (dense for <=2048; full QSA when >2048)
    mov rdi, rbx
    call next_karg
    pop r11
    pop r9
    pop r8
    mov rcx, [rbx + Q38Ctx.gdn_z_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.qkv_conv_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.qkv_buf_va]
    mov [rax + 0x10], rcx
    mov [rax + 0x18], r8
    mov [rax + 0x20], r9
    mov rcx, [rbx + Q38Ctx.qsa_sel_va]
    mov [rax + 0x28], rcx
    mov dword [rax + 0x40], 1
    mov ecx, [rsp + 0]
    mov [rax + 0x44], ecx
    mov ecx, [rbx + Q38Ctx.max_seq]
    mov [rax + 0x48], ecx
    mov dword [rax + 0x4C], 4
    mov rdi, [rbx + Q38Ctx.k_attn_ops]
    mov rsi, rax
    mov edx, (24 * 256)
    mov ecx, 256
    mov r8d, 8704
    mov r9d, 1
    call kfd_enqueue

    mov rdi, rbx
    lea rsi, [r15 + Q38MtpGpu.o_proj]
    mov rdx, [rbx + Q38Ctx.sub_out_va]
    mov rcx, [rbx + Q38Ctx.gdn_z_va]
    mov r8d, Q38_HIDDEN
    mov r9d, Q38_Q_DIM
    push 0
    push 0
    push 1
    call dispatch_q8_lin
    add rsp, 24

    mov rdi, rbx
    mov rsi, [rbx + Q38Ctx.x_hc_va]
    mov rdx, [rbx + Q38Ctx.sub_out_va]
    mov ecx, 1
    call dispatch_hc_write

    ; 5. MTP MoE (HC read + router + Q8 shared + SPEC1 n=64 resident routed)
    mov rdi, rbx
    lea rsi, [r15 + Q38MtpGpu.hc_mlp]
    mov rdx, [rbx + Q38Ctx.x_hc_va]
    mov ecx, 1
    mov r8d, 1
    call dispatch_hc_read

    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.router_logits_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.sh_gate_logit_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov [rax + 0x10], rcx
    mov rcx, [r15 + Q38MtpGpu.router_w_va]
    mov [rax + 0x18], rcx
    mov rcx, [r15 + Q38MtpGpu.sh_gate_w_va]
    mov [rax + 0x20], rcx
    mov dword [rax + 0x28], 1
    mov dword [rax + 0x30], 0
    mov rdi, [rbx + Q38Ctx.k_moe_ops]
    mov rsi, rax
    mov edx, (129 * 128)
    mov ecx, 128
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    mov rdi, rbx
    call next_karg
    lea rcx, [r12 + Q38_HS_TOPK_IDS_OFF]
    mov [rax + 0x00], rcx
    lea rcx, [r12 + Q38_HS_TOPK_W_OFF]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.router_logits_va]
    mov [rax + 0x10], rcx
    mov dword [rax + 0x28], 1
    mov dword [rax + 0x30], 1
    mov rdi, [rbx + Q38Ctx.k_moe_ops]
    mov rsi, rax
    mov edx, 32
    mov ecx, 32
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; MTP Shared Expert (Q8)
    mov rdi, rbx
    lea rsi, [r15 + Q38MtpGpu.sh_gate]
    mov rdx, [rbx + Q38Ctx.sh_gate_va]
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov r8d, Q38_SHEXP_INTER
    mov r9d, Q38_HIDDEN
    push 0
    push 0
    push 1
    call dispatch_q8_lin
    add rsp, 24

    mov rdi, rbx
    lea rsi, [r15 + Q38MtpGpu.sh_up]
    mov rdx, [rbx + Q38Ctx.sh_up_va]
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov r8d, Q38_SHEXP_INTER
    mov r9d, Q38_HIDDEN
    push 0
    push 0
    push 1
    call dispatch_q8_lin
    add rsp, 24

    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.sh_gate_va]
    mov [rax + 0x00], rcx
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.sh_up_va]
    mov [rax + 0x10], rcx
    mov dword [rax + 0x28], 1
    mov dword [rax + 0x2C], Q38_SHEXP_INTER
    mov dword [rax + 0x30], 2
    mov rdi, [rbx + Q38Ctx.k_moe_ops]
    mov rsi, rax
    mov edx, 768
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    mov rdi, rbx
    lea rsi, [r15 + Q38MtpGpu.sh_down]
    mov rdx, [rbx + Q38Ctx.sh_down_va]
    mov rcx, [rbx + Q38Ctx.sh_gate_va]
    mov r8d, Q38_HIDDEN
    mov r9d, Q38_SHEXP_INTER
    push 0
    push 0
    push 1
    call dispatch_q8_lin
    add rsp, 24

    ; Zero-sync GPU MTP expert prep (MTP uniform stride mode: res_va_layer = 0)
    mov rdi, rbx
    call next_karg
    lea rcx, [r12 + Q38_HS_TOPK_IDS_OFF]
    mov [rax + 0x00], rcx
    mov qword [rax + 0x08], 0           ; res_va_layer = 0 -> MTP uniform stride mode
    mov qword [rax + 0x10], 0
    mov rcx, [r15 + Q38MtpGpu.exp_g_suh_va]
    mov [rax + 0x18], rcx
    mov rcx, [r15 + Q38MtpGpu.exp_g_svh_va]
    mov [rax + 0x20], rcx
    mov rcx, [r15 + Q38MtpGpu.exp_u_suh_va]
    mov [rax + 0x28], rcx
    mov rcx, [r15 + Q38MtpGpu.exp_u_svh_va]
    mov [rax + 0x30], rcx
    mov rcx, [r15 + Q38MtpGpu.exp_d_suh_va]
    mov [rax + 0x38], rcx
    mov rcx, [r15 + Q38MtpGpu.exp_d_svh_va]
    mov [rax + 0x40], rcx
    lea rcx, [r12 + Q38_HS_MOE_GPTRS_OFF]
    mov [rax + 0x48], rcx
    mov dword [rax + 0x50], 1           ; B = 1
    mov dword [rax + 0x54], Q38_TOPK    ; max_u = 10
    mov rcx, [r15 + Q38MtpGpu.exp_g_trellis_va]
    mov [rax + 0x58], rcx
    mov rcx, [r15 + Q38MtpGpu.exp_u_trellis_va]
    mov [rax + 0x60], rcx
    mov rcx, [r15 + Q38MtpGpu.exp_d_trellis_va]
    mov [rax + 0x68], rcx
    mov rcx, [r15 + Q38MtpGpu.exp_tile_bytes_g]
    mov [rax + 0x70], ecx
    mov rcx, [r15 + Q38MtpGpu.exp_tile_bytes_d]
    mov [rax + 0x74], ecx
    mov ecx, [r15 + Q38MtpGpu.exp_n_rate]
    mov [rax + 0x78], ecx
    mov rdi, [rbx + Q38Ctx.k_moe_prep_res]
    mov rsi, rax
    mov edx, 32
    mov ecx, 32
    mov r8d, 512
    mov r9d, 1
    call kfd_enqueue

    ; Dispatch k_spec1_moe_gu + k_spec1_moe_dn (split_u=2) + split_reduce + shared tail
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.moe_mid_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov [rax + 0x08], rcx
    lea rcx, [r12 + Q38_HS_MOE_GPTRS_OFF]
    mov [rax + 0x10], rcx
    lea rcx, [r12 + Q38_HS_MOE_UPTRS_OFF]
    mov [rax + 0x18], rcx
    lea rcx, [r12 + Q38_HS_MOE_GSUH_OFF]
    mov [rax + 0x20], rcx
    lea rcx, [r12 + Q38_HS_MOE_GSVH_OFF]
    mov [rax + 0x28], rcx
    lea rcx, [r12 + Q38_HS_MOE_USUH_OFF]
    mov [rax + 0x30], rcx
    lea rcx, [r12 + Q38_HS_MOE_USVH_OFF]
    mov [rax + 0x38], rcx
    lea rcx, [r12 + Q38_HS_MOE_GN_OFF]
    mov [rax + 0x40], rcx
    lea rcx, [r12 + Q38_HS_MOE_UN_OFF]
    mov [rax + 0x48], rcx
    lea rcx, [r12 + Q38_HS_MOE_UCNT_OFF]
    mov [rax + 0x50], rcx
    lea rcx, [r12 + Q38_HS_MOE_UOFF_OFF]
    mov [rax + 0x58], rcx
    mov rcx, [rbx + Q38Ctx.spec1_w15_va]
    mov [rax + 0x60], rcx
    mov dword [rax + 0x68], Q38_HIDDEN
    mov dword [rax + 0x6C], Q38_MOE_INTER
    mov dword [rax + 0x70], Q38_TOPK
    mov dword [rax + 0x74], 0           ; pack, w15
    mov rdi, [rbx + Q38Ctx.k_spec1_moe_gu]
    mov rsi, rax
    mov edx, (10 * 5 * 256)
    mov ecx, 256
    mov r8d, 4096
    mov r9d, 1
    call kfd_enqueue

    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.split_buf_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.moe_mid_va]
    mov [rax + 0x08], rcx
    lea rcx, [r12 + Q38_HS_TOPK_W_OFF]
    mov [rax + 0x10], rcx
    lea rcx, [r12 + Q38_HS_MOE_DPTRS_OFF]
    mov [rax + 0x18], rcx
    lea rcx, [r12 + Q38_HS_MOE_DSUH_OFF]
    mov [rax + 0x20], rcx
    lea rcx, [r12 + Q38_HS_MOE_DSVH_OFF]
    mov [rax + 0x28], rcx
    lea rcx, [r12 + Q38_HS_MOE_DN_OFF]
    mov [rax + 0x30], rcx
    lea rcx, [r12 + Q38_HS_MOE_UCNT_OFF]
    mov [rax + 0x38], rcx
    lea rcx, [r12 + Q38_HS_MOE_UOFF_OFF]
    mov [rax + 0x40], rcx
    mov rcx, [rbx + Q38Ctx.spec1_w15_va]
    mov [rax + 0x48], rcx
    mov dword [rax + 0x50], Q38_MOE_INTER
    mov dword [rax + 0x54], Q38_HIDDEN
    mov dword [rax + 0x58], 1
    mov dword [rax + 0x5C], Q38_TOPK
    mov dword [rax + 0x60], 2           ; split_u = 2
    mov dword [rax + 0x64], 0
    mov dword [rax + 0x68], Q38_TOPK
    mov rdi, [rbx + Q38Ctx.k_spec1_moe_dn]
    mov rsi, rax
    mov edx, (40 * 256)
    mov ecx, 256
    mov r8d, 4096
    mov r9d, 1
    call kfd_enqueue

    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.sub_out_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.split_buf_va]
    mov [rax + 0x08], rcx
    mov dword [rax + 0x10], Q38_HIDDEN
    mov dword [rax + 0x14], 2
    mov dword [rax + 0x18], 10240
    mov dword [rax + 0x1C], 0
    mov rdi, [rbx + Q38Ctx.k_split_reduce]
    mov rsi, rax
    mov edx, (3 * 256)
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.sub_out_va]
    mov [rax + 0x00], rcx
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.sh_down_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Q38Ctx.sh_gate_logit_va]
    mov [rax + 0x18], rcx
    mov dword [rax + 0x28], 1
    mov dword [rax + 0x30], 3
    mov dword [rax + 0x34], 0
    mov rdi, [rbx + Q38Ctx.k_moe_ops]
    mov rsi, rax
    mov edx, (10 * 256)
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    mov rdi, rbx
    mov rsi, [rbx + Q38Ctx.x_hc_va]
    mov rdx, [rbx + Q38Ctx.sub_out_va]
    mov ecx, 1
    call dispatch_hc_write

    ; Save MTP post-layer-0 x_hc -> mtp_xhc_save[7] for depth >= 2 chaining
    mov rdi, rbx
    call next_karg
    lea rcx, [rax + 0x20]
    mov [rax + 0x00], rcx
    mov dword [rax + 0x08], 1
    mov dword [rax + 0x0C], 2
    mov rcx, [rbx + Q38Ctx.x_hc_va]
    mov [rax + 0x20], rcx
    mov rcx, [rbx + Q38Ctx.mtp_xhc_save_va]
    add rcx, (7 * 40960)
    mov [rax + 0x28], rcx
    mov dword [rax + 0x30], (40960 >> 4)
    mov rdi, [rbx + Q38Ctx.k_stream_copy]
    mov rsi, rax
    mov edx, (4 * 256)
    mov ecx, 256
    xor r8d, r8d
    mov r9d, 1
    call kfd_enqueue

    ; 6. MTP Mixer -> Shared 2-bit screened LM head -> greedy draft token
    mov rdi, rbx
    lea rsi, [r15 + Q38MtpGpu.mixer]
    mov rdx, [rbx + Q38Ctx.x_hc_va]
    mov ecx, 1
    xor r8d, r8d
    call dispatch_hc_read

    ; Project through shared lm_head (reuse screened or exact path)
    cmp dword [rbx + Q38Ctx.head_screen_active], 0
    je .mtp_exact_head
    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.head_scores_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.logits_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.head_w2bit_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov [rax + 0x18], rcx
    mov dword [rax + 0x20], Q38_VOCAB
    mov dword [rax + 0x24], Q38_HIDDEN
    mov dword [rax + 0x28], 1
    mov rdi, [rbx + Q38Ctx.k_head_screen]
    mov rsi, rax
    mov edx, (Q38_HEAD_CHUNKS * 128)
    mov ecx, 128
    mov r8d, 2048
    mov r9d, 1
    call kfd_enqueue

    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.head_hot_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.head_scores_va]
    mov [rax + 0x10], rcx
    mov dword [rax + 0x20], Q38_HEAD_CHUNKS
    mov dword [rax + 0x24], Q38_HEAD_SCREEN_H
    mov dword [rax + 0x28], 1
    mov dword [rax + 0x2C], 0
    mov rdi, [rbx + Q38Ctx.k_head_pick]
    mov rsi, rax
    mov edx, 32
    mov ecx, 32
    mov r8d, 8192
    mov r9d, 1
    call kfd_enqueue

    mov rdi, rbx
    call next_karg
    mov rcx, [rbx + Q38Ctx.head_pval_va]
    mov [rax + 0x00], rcx
    mov rcx, [rbx + Q38Ctx.head_pidx_va]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.head_hot_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Q38Ctx.weights + Q38Weights.lm_head + Q38StqLin.trellis_va]
    mov [rax + 0x18], rcx
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov [rax + 0x20], rcx
    mov rcx, [rbx + Q38Ctx.weights + Q38Weights.lm_head + Q38StqLin.suh_va]
    mov [rax + 0x28], rcx
    mov rcx, [rbx + Q38Ctx.weights + Q38Weights.lm_head + Q38StqLin.svh_va]
    mov [rax + 0x30], rcx
    mov dword [rax + 0x38], Q38_VOCAB
    mov dword [rax + 0x3C], Q38_HIDDEN
    mov dword [rax + 0x40], Q38_HEAD_SCREEN_H
    mov dword [rax + 0x44], 1
    mov dword [rax + 0x48], SPEC1_N80_MULT
    mov dword [rax + 0x4C], SPEC1_N80_MASK
    mov dword [rax + 0x50], SPEC1_WIN_W15
    mov ecx, [rbx + Q38Ctx.weights + Q38Weights.lm_head + Q38StqLin.tile_order]
    mov [rax + 0x54], ecx
    mov rdi, [rbx + Q38Ctx.k_head_verify_n80]
    cmp dword [rbx + Q38Ctx.weights + Q38Weights.lm_head + Q38StqLin.n_rate], 96
    jne .mhv_enq
    mov dword [rax + 0x48], SPEC1_N96_MULT
    mov dword [rax + 0x4C], SPEC1_N96_MASK
    mov rdi, [rbx + Q38Ctx.k_head_verify_n96]
.mhv_enq:
    mov rsi, rax
    mov edx, (Q38_HEAD_SCREEN_H * 256)
    mov ecx, 256
    mov r8d, 4096
    mov r9d, 1
    call kfd_enqueue

    mov rdi, rbx
    call next_karg
    lea rcx, [r12 + Q38_HS_ARGMAX_ID_OFF]
    mov [rax + 0x00], rcx
    lea rcx, [r12 + Q38_HS_ARGMAX_VAL_OFF]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.head_pval_va]
    mov [rax + 0x10], rcx
    mov rcx, [rbx + Q38Ctx.head_pidx_va]
    mov [rax + 0x18], rcx
    mov dword [rax + 0x20], Q38_HEAD_SCREEN_H
    mov dword [rax + 0x24], 1
    mov dword [rax + 0x28], 1
    mov dword [rax + 0x2C], 1
    mov rdi, [rbx + Q38Ctx.k_head_pick]
    mov rsi, rax
    mov edx, 32
    mov ecx, 32
    mov r8d, 8192
    mov r9d, 1
    call kfd_enqueue
    jmp .mtp_sync

.mtp_exact_head:
    mov rdi, rbx
    lea rsi, [rbx + Q38Ctx.weights + Q38Weights.lm_head]
    mov rdx, [rbx + Q38Ctx.logits_va]
    mov rcx, [rbx + Q38Ctx.x_mixed_va]
    mov r8d, Q38_VOCAB
    mov r9d, Q38_HIDDEN
    push 1
    call dispatch_stq_lin
    add rsp, 8

    mov rdi, rbx
    call next_karg
    lea rcx, [r12 + Q38_HS_ARGMAX_ID_OFF]
    mov [rax + 0x00], rcx
    lea rcx, [r12 + Q38_HS_ARGMAX_VAL_OFF]
    mov [rax + 0x08], rcx
    mov rcx, [rbx + Q38Ctx.logits_va]
    mov [rax + 0x10], rcx
    mov dword [rax + 0x2C], Q38_VOCAB
    mov dword [rax + 0x30], 4
    mov rdi, [rbx + Q38Ctx.k_moe_ops]
    mov rsi, rax
    mov edx, 256
    mov ecx, 256
    mov r8d, 2048
    mov r9d, 1
    call kfd_enqueue

.mtp_sync:
    call kfd_kick
    call kfd_sync
    test rax, rax
    js kfd_batch_abort
    mov eax, [r12 + Q38_HS_ARGMAX_ID_OFF]
    jmp .mtp_ret

.mtp_disabled:
    mov rax, -1
.mtp_ret:
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
