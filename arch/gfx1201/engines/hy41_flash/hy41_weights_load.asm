; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/hy41_flash/hy41_weights_load.asm
; Zero-Libc Hy4.1-Flash STQ Pack -> KFD GPU + 2-Pool WsEngine + Engram Loader.
;
; Loads resident globals (embed_tokens, lm_head, hc_head, model.norm), 42 trunk
; layers (reserving decoded BF16 kv_b_proj slots filled by hy41_ctx_init),
; routed PAIR1 suh/svh scales, sets up WsEngine for model-layer-01..41.safetensors
; (1x R9700 strict 2-hop SSD->RAM->VRAM, 2x R9700 --pp2 L21 split, or gfx1151
; Strix Halo unified RAM), and opens the 4 sym_i8_row Engram tables.
;
; Exports (x86-64 System V ABI, zero libc):
;   hy41_weights_load(Hy41Ctx *ctx, const Hy41InitCfg *cfg) -> i32
;   hy41_weights_unload(Hy41Ctx *ctx)
;   hy41_weights_resolve_experts(Hy41Ctx *ctx, u32 layer, const u32 *eids,
;                                u32 n_uniq, u64 *out_vas) -> i32
;   hy41_weights_unpin_experts(Hy41Ctx *ctx, u32 layer, const u32 *eids,
;                              u32 n_uniq)
; ============================================================================

bits 64
default rel

%include "hy41_engine.inc"

%define WL_KFD_MEM_VRAM         0x00000001
%define WL_KFD_MEM_GTT          0x00000002
%define WL_KFD_MEM_COHERENT     0x04000000
%define WL_KFD_MEM_NO_SUBST     0x10000000
%define WL_KFD_MEM_PUBLIC       0x20000000
%define WL_KFD_MEM_WRITABLE     0x80000000

%define WL_KFD_VRAM             (WL_KFD_MEM_VRAM | WL_KFD_MEM_WRITABLE | WL_KFD_MEM_NO_SUBST)
%define WL_KFD_VRAM_PUBLIC      (WL_KFD_MEM_VRAM | WL_KFD_MEM_WRITABLE | WL_KFD_MEM_PUBLIC | WL_KFD_MEM_NO_SUBST)
%define WL_KFD_GTT_CACHED       (WL_KFD_MEM_GTT | WL_KFD_MEM_WRITABLE | WL_KFD_MEM_PUBLIC | WL_KFD_MEM_COHERENT)
; Non-coherent GTT (MTYPE_NC): full L1/L2/MALL caching on Halo APU and cached PCIe bursts on discrete R9700
%define WL_KFD_GTT_NC           (WL_KFD_MEM_GTT | WL_KFD_MEM_WRITABLE | WL_KFD_MEM_PUBLIC)
%define WL_KFD_GTT_POOL_B       WL_KFD_GTT_NC

%define WL_ALIGN_256            256
%define WL_STAGE_BYTES          (1024 * 1024)
%define WL_DEFAULT_POOL_A       (22 * 1024 * 1024 * 1024)
%define WL_PP2_POOL_A           (24 * 1024 * 1024 * 1024)
%define WL_DEFAULT_POOL_B       (46 * 1024 * 1024 * 1024)
%define WL_DISCRETE_POOL_B      (28 * 1024 * 1024 * 1024)
%define WL_PP2_POOL_B           (2 * 1024 * 1024 * 1024)

extern kfd_alloc
extern ws_alloc_contig
%ifndef GFX1151
extern kfd_set_device
extern kfd_hdp_flush
extern ws_kfd_copy_submit
extern ws_kfd_copy_done
extern ws_kfd_copy_flush
%endif
extern hy41_scan_pack_dir
extern hy41_build_ws_recs
extern hy41_engram_hash_init
extern hy41_engram_table_open
extern hy41_engram_table_close
extern ws_meta_size
extern ws_init
extern ws_destroy
extern ws_set_rec
extern ws_set_rec_file
extern ws_preload_host
extern ws_prefetch_batch
extern ws_wait_batch
extern ws_unpin_batch

section .rodata
s_wl_globals:       db '/model-globals.safetensors',0
s_wl_trunk:         db '/model-trunk-',0
s_wl_layer:         db '/model-layer-',0
s_wl_engram:        db '/engram-layer-',0
s_wl_dfly:          db '/model-dfly.safetensors',0
s_wl_ext:           db '.safetensors',0
align 16
wl_eng_layers:      dd 1, 11, 21, 31

section .text

global hy41_weights_load
global hy41_weights_unload
global hy41_weights_resolve_experts
global hy41_weights_unpin_experts

; ============================================================================
; Internal: wl_fmt_path(dst [rdi], dir [rsi], pfx [rdx], num [ecx], ext [r8])
; ============================================================================
wl_fmt_path:
    push rbx
    mov rbx, rdi
.d:
    mov al, [rsi]
    test al, al
    jz .p
    mov [rbx], al
    inc rsi
    inc rbx
    jmp .d
.p:
    mov al, [rdx]
    test al, al
    jz .n
    mov [rbx], al
    inc rdx
    inc rbx
    jmp .p
.n:
    test ecx, ecx
    js .e
    mov eax, ecx
    mov r9d, 10
    xor edx, edx
    div r9d
    add al, '0'
    add dl, '0'
    mov [rbx], al
    mov [rbx + 1], dl
    add rbx, 2
.e:
    test r8, r8
    jz .z
.el:
    mov al, [r8]
    test al, al
    jz .z
    mov [rbx], al
    inc r8
    inc rbx
    jmp .el
.z:
    mov byte [rbx], 0
    pop rbx
    ret

; ============================================================================
; Internal: wl_pread_to_gpu(fd [edi], file_off [rsi], len [rdx], dst_va [rcx],
;                           stage [r8]) -> i32 (0 ok, <0 err)
; Copies `len` bytes from file at `file_off` into GPU VA via 1 MiB staging buf.
; ============================================================================
wl_pread_to_gpu:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    mov ebx, edi                    ; fd
    mov r12, rsi                    ; file_off
    mov r13, rdx                    ; rem
    mov r14, rcx                    ; dst_va
    mov r15, r8                     ; stage

.lp:
    test r13, r13
    jz .ok
    mov rbp, r13
    mov rax, WL_STAGE_BYTES
    cmp rbp, rax
    cmova rbp, rax                  ; chunk = min(rem, 1 MiB)

    xor r9d, r9d                    ; read_so_far
.rd:
    cmp r9, rbp
    jae .cp
    mov edi, ebx
    lea rsi, [r15 + r9]
    mov rdx, rbp
    sub rdx, r9
    lea r10, [r12 + r9]
    mov eax, HY41_SYS_pread64
    syscall
    cmp rax, -HY41_EINTR
    je .rd
    test rax, rax
    jle .err
    add r9, rax
    jmp .rd

.cp:
    mov rsi, r15
    mov rdi, r14
    mov rcx, rbp
    shr rcx, 3
    rep movsq
    mov rcx, rbp
    and rcx, 7
    rep movsb

    add r12, rbp
    add r14, rbp
    sub r13, rbp
    jmp .lp

.ok:
    xor eax, eax
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.err:
    mov eax, HY41_ERR_READ
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; Internal: wl_align256(val [rax]) -> rax
; ============================================================================
wl_align256:
    add rax, 255
    and rax, ~255
    ret

; ============================================================================
; Internal: wl_size_dense(const Hy41DenseRef *ref [rdi]) -> rax (aligned bytes)
; ============================================================================
wl_size_dense:
    cmp byte [rdi + Hy41DenseRef.present], 0
    je .z
    mov rax, [rdi + Hy41DenseRef.byte_len]
    jmp wl_align256
.z:
    xor eax, eax
    ret

; ============================================================================
; Internal: wl_size_stq(const Hy41StqLin *lin [rdi]) -> rax (aligned bytes)
; ============================================================================
wl_size_stq:
    cmp byte [rdi + Hy41StqLin.present], 0
    je .z
    mov rax, [rdi + Hy41StqLin.trellis_bytes]
    call wl_align256
    mov rcx, rax
    mov eax, [rdi + Hy41StqLin.suh_bytes]
    call wl_align256
    add rcx, rax
    mov eax, [rdi + Hy41StqLin.svh_bytes]
    call wl_align256
    add rax, rcx
    ret
.z:
    xor eax, eax
    ret

; ============================================================================
; Internal: wl_size_layer(Hy41PackIndex *idx [rdi], u32 L [esi]) -> rax
; Computes total resident weight arena bytes for layer L (trunk + decoded
; kv_b_bf16 + routed suh/svh + Engram gate weights if present).
; ============================================================================
wl_size_layer:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12d, esi
    imul rax, r12, Hy41Layer_size
    lea r13, [rbx + Hy41PackIndex.layers + rax]
    xor r10d, r10d                  ; total bytes

    %macro ADD_DENSE_SZ 1
        lea rdi, [r13 + %1]
        call wl_size_dense
        add r10, rax
    %endmacro
    %macro ADD_STQ_SZ 1
        lea rdi, [r13 + %1]
        call wl_size_stq
        add r10, rax
    %endmacro

    ADD_DENSE_SZ Hy41Layer.hc_attn_fn
    ADD_DENSE_SZ Hy41Layer.hc_attn_base
    ADD_DENSE_SZ Hy41Layer.hc_attn_scale
    ADD_DENSE_SZ Hy41Layer.hc_mlp_fn
    ADD_DENSE_SZ Hy41Layer.hc_mlp_base
    ADD_DENSE_SZ Hy41Layer.hc_mlp_scale
    ADD_DENSE_SZ Hy41Layer.input_norm
    ADD_DENSE_SZ Hy41Layer.post_attn_norm
    ADD_DENSE_SZ Hy41Layer.q_a_norm
    ADD_DENSE_SZ Hy41Layer.kv_a_norm
    ADD_DENSE_SZ Hy41Layer.post_proj_norm
    ADD_DENSE_SZ Hy41Layer.sink_param
    ADD_DENSE_SZ Hy41Layer.kv_a_proj

    ADD_STQ_SZ Hy41Layer.q_a_proj
    ADD_STQ_SZ Hy41Layer.q_b_proj
    ADD_STQ_SZ Hy41Layer.kv_b_proj
    ADD_STQ_SZ Hy41Layer.linear_gate
    ADD_STQ_SZ Hy41Layer.o_proj

    ; Decoded kv_b_bf16 space: H * 448 * 512 * 2 bytes
    mov eax, [r13 + Hy41Layer.n_heads]
    imul rax, rax, (HY41_KVB_HEAD_ROWS * HY41_KV_LORA * 2)
    call wl_align256
    add r10, rax

    ; Sparse indexer
    cmp dword [r13 + Hy41Layer.is_sparse], 0
    je .no_idx
    ADD_DENSE_SZ Hy41Layer.idx_query
    ADD_DENSE_SZ Hy41Layer.idx_tok_key
    ADD_DENSE_SZ Hy41Layer.idx_tok_key_norm
    ADD_DENSE_SZ Hy41Layer.idx_hw
    ADD_DENSE_SZ Hy41Layer.idx_key_val
    ADD_DENSE_SZ Hy41Layer.idx_key_gate
    ADD_DENSE_SZ Hy41Layer.idx_ape
    ADD_DENSE_SZ Hy41Layer.idx_key_norm
.no_idx:

    ; Dense (L0) vs Latent MoE (L1..41)
    test r12d, r12d
    jnz .is_moe
    ADD_STQ_SZ Hy41Layer.dense_gate
    ADD_STQ_SZ Hy41Layer.dense_up
    ADD_STQ_SZ Hy41Layer.dense_down
    ADD_DENSE_SZ Hy41Layer.post_fc2_norm
    jmp .chk_eng
.is_moe:
    ADD_DENSE_SZ Hy41Layer.router_gate
    ADD_DENSE_SZ Hy41Layer.router_bias
    ADD_STQ_SZ Hy41Layer.lat_down
    ADD_STQ_SZ Hy41Layer.lat_up
    ADD_STQ_SZ Hy41Layer.shared_gate
    ADD_STQ_SZ Hy41Layer.shared_up
    ADD_STQ_SZ Hy41Layer.shared_down
    ADD_DENSE_SZ Hy41Layer.combine_norm

    ; Routed suh/svh scales: n_rate_groups * 6 tensors (each E_g * 3072 B, aligned 256)
    xor ecx, ecx
.rg_lp:
    cmp ecx, [r13 + Hy41Layer.n_rate_groups]
    jae .chk_eng
    imul rax, rcx, Hy41RateGroup_size
    lea rdx, [r13 + Hy41Layer.rate_groups + rax]
    movzx eax, word [rdx + Hy41RateGroup.expert_count]
    imul rax, rax, HY41_SUH_MOE_BYTES
    call wl_align256
    imul rax, rax, 6                ; gate/up/dn x suh/svh
    add r10, rax
    inc ecx
    jmp .rg_lp

.chk_eng:
    mov eax, [r13 + Hy41Layer.engram_slot]
    test eax, eax
    js .done
    imul rax, rax, Hy41EngramLayerW_size
    lea r11, [rbx + Hy41PackIndex.engram + rax]
    ; Packed head_norms[16*192] = 3072 -> 3072
    ; Packed norm_key[4*6144] = 24576, norm_query[24576], scales[24576]
    ; value_w[3072*1536*2] + value_b[6144] + gamma[6144] + 4*(key_w + key_b)
    add r10, (3072 + 24576 + 24576 + 24576 + 4096)
    push r10
    lea rdi, [r11 + Hy41EngramLayerW.value_w]
    call wl_size_dense
    pop r10
    add r10, rax
    push r10
    lea rdi, [r11 + Hy41EngramLayerW.value_b]
    call wl_size_dense
    pop r10
    add r10, rax
    push r10
    lea rdi, [r11 + Hy41EngramLayerW.gamma]
    call wl_size_dense
    pop r10
    add r10, rax
    xor ecx, ecx
.ek_lp:
    cmp ecx, 4
    jae .done
    push rcx
    push r10
    imul rax, rcx, Hy41DenseRef_size
    lea rdi, [r11 + Hy41EngramLayerW.key_w + rax]
    call wl_size_dense
    pop r10
    add r10, rax
    pop rcx
    push rcx
    push r10
    imul rax, rcx, Hy41DenseRef_size
    lea rdi, [r11 + Hy41EngramLayerW.key_b + rax]
    call wl_size_dense
    pop r10
    add r10, rax
    pop rcx
    inc ecx
    jmp .ek_lp

.done:
    mov rax, r10
    pop r13
    pop r12
    pop rbx
    ret

; See dsv41_weights_load.asm for stage-upload cursor details.
wl_upload_dense:
    cmp byte [rsi + Hy41DenseRef.present], 0
    je .ok
    push rbx
    push r12
    push r13
    mov rbx, rsi                    ; ref
    mov r12, rdx                    ; cursor ptr
    mov r13, [r12]                  ; cur_va
    mov [rbx + Hy41DenseRef.gpu_va], r13

    mov rsi, [rbx + Hy41DenseRef.file_off]
    mov rdx, [rbx + Hy41DenseRef.byte_len]
    mov r8, rcx                     ; stage
    mov rcx, r13                    ; dst_va
    call wl_pread_to_gpu
    test eax, eax
    js .fail

    mov rax, [rbx + Hy41DenseRef.byte_len]
    call wl_align256
    add [r12], rax
    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret
.fail:
    pop r13
    pop r12
    pop rbx
    ret
.ok:
    xor eax, eax
    ret

; See dsv41_weights_load.asm for stage-upload cursor details.
wl_upload_stq:
    cmp byte [rsi + Hy41StqLin.present], 0
    je .ok
    push rbx
    push r12
    push r13
    push r14
    mov ebx, edi                    ; fd
    mov r12, rsi                    ; lin
    mov r13, rdx                    ; cursor ptr
    mov r14, rcx                    ; stage

    ; trellis
    mov rcx, [r13]
    mov [r12 + Hy41StqLin.trellis_va], rcx
    mov edi, ebx
    mov rsi, [r12 + Hy41StqLin.trellis_off]
    mov rdx, [r12 + Hy41StqLin.trellis_bytes]
    mov r8, r14
    call wl_pread_to_gpu
    test eax, eax
    js .fail
    mov rax, [r12 + Hy41StqLin.trellis_bytes]
    call wl_align256
    add [r13], rax

    ; suh
    mov rcx, [r13]
    mov [r12 + Hy41StqLin.suh_va], rcx
    mov edi, ebx
    mov rsi, [r12 + Hy41StqLin.suh_off]
    mov edx, [r12 + Hy41StqLin.suh_bytes]
    mov r8, r14
    call wl_pread_to_gpu
    test eax, eax
    js .fail
    mov eax, [r12 + Hy41StqLin.suh_bytes]
    call wl_align256
    add [r13], rax

    ; svh
    mov rcx, [r13]
    mov [r12 + Hy41StqLin.svh_va], rcx
    mov edi, ebx
    mov rsi, [r12 + Hy41StqLin.svh_off]
    mov edx, [r12 + Hy41StqLin.svh_bytes]
    mov r8, r14
    call wl_pread_to_gpu
    test eax, eax
    js .fail
    mov eax, [r12 + Hy41StqLin.svh_bytes]
    call wl_align256
    add [r13], rax

    xor eax, eax
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.fail:
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.ok:
    xor eax, eax
    ret

; See dsv41_weights_load.asm for stage-upload cursor details.
wl_upload_layer:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 536                    ; [0..511]=path, [512]=L
    mov rbx, rdi                    ; ctx
    mov [rsp + 512], esi            ; L
    mov r12, rdx                    ; cursor ptr
    mov r13, rcx                    ; stage
    mov r14, [rbx + Hy41Ctx.idx]
    mov eax, esi
    imul rax, rax, Hy41Layer_size
    lea r15, [r14 + Hy41PackIndex.layers + rax] ; &idx->layers[L]

    ; Open model-trunk-LL.safetensors
    lea rdi, [rsp]
    lea rsi, [r14 + Hy41PackIndex.pack_dir]
    lea rdx, [s_wl_trunk]
    mov ecx, [rsp + 512]
    lea r8, [s_wl_ext]
    call wl_fmt_path
    lea rdi, [rsp]
    xor esi, esi
    xor edx, edx
    mov eax, HY41_SYS_open
    syscall
    test eax, eax
    js .err_open
    mov ebp, eax                    ; trunk_fd

    %macro UP_DENSE 1
        mov edi, ebp
        lea rsi, [r15 + %1]
        mov rdx, r12
        mov rcx, r13
        call wl_upload_dense
        test eax, eax
        js .err_close
    %endmacro
    %macro UP_STQ 1
        mov edi, ebp
        lea rsi, [r15 + %1]
        mov rdx, r12
        mov rcx, r13
        call wl_upload_stq
        test eax, eax
        js .err_close
    %endmacro

    UP_DENSE Hy41Layer.hc_attn_fn
    UP_DENSE Hy41Layer.hc_attn_base
    UP_DENSE Hy41Layer.hc_attn_scale
    UP_DENSE Hy41Layer.hc_mlp_fn
    UP_DENSE Hy41Layer.hc_mlp_base
    UP_DENSE Hy41Layer.hc_mlp_scale
    UP_DENSE Hy41Layer.input_norm
    UP_DENSE Hy41Layer.post_attn_norm
    UP_DENSE Hy41Layer.q_a_norm
    UP_DENSE Hy41Layer.kv_a_norm
    UP_DENSE Hy41Layer.post_proj_norm
    UP_DENSE Hy41Layer.sink_param
    UP_DENSE Hy41Layer.kv_a_proj

    UP_STQ Hy41Layer.q_a_proj
    UP_STQ Hy41Layer.q_b_proj
    UP_STQ Hy41Layer.kv_b_proj
    UP_STQ Hy41Layer.linear_gate
    UP_STQ Hy41Layer.o_proj

    ; Reserve decoded BF16 kv_b_bf16_va (filled on GPU in hy41_ctx_init)
    mov rax, [r12]
    mov [r15 + Hy41Layer.kv_b_bf16_va], rax
    mov eax, [r15 + Hy41Layer.n_heads]
    imul rax, rax, (HY41_KVB_HEAD_ROWS * HY41_KV_LORA * 2)
    call wl_align256
    add [r12], rax

    cmp dword [r15 + Hy41Layer.is_sparse], 0
    je .up_ffn
    UP_DENSE Hy41Layer.idx_query
    UP_DENSE Hy41Layer.idx_tok_key
    UP_DENSE Hy41Layer.idx_tok_key_norm
    UP_DENSE Hy41Layer.idx_hw
    UP_DENSE Hy41Layer.idx_key_val
    UP_DENSE Hy41Layer.idx_key_gate
    UP_DENSE Hy41Layer.idx_ape
    UP_DENSE Hy41Layer.idx_key_norm

.up_ffn:
    cmp dword [rsp + 512], 0
    jne .up_moe_trunk
    UP_STQ Hy41Layer.dense_gate
    UP_STQ Hy41Layer.dense_up
    UP_STQ Hy41Layer.dense_down
    UP_DENSE Hy41Layer.post_fc2_norm
    jmp .up_eng
.up_moe_trunk:
    UP_DENSE Hy41Layer.router_gate
    UP_DENSE Hy41Layer.router_bias
    UP_STQ Hy41Layer.lat_down
    UP_STQ Hy41Layer.lat_up
    UP_STQ Hy41Layer.shared_gate
    UP_STQ Hy41Layer.shared_up
    UP_STQ Hy41Layer.shared_down
    UP_DENSE Hy41Layer.combine_norm

.up_eng:
    ; If Engram layer (1, 11, 21, 31): upload Engram gate weights (packed contiguous.)
    mov eax, [r15 + Hy41Layer.engram_slot]
    test eax, eax
    js .close_trunk
    imul rax, rax, Hy41EngramLayerW_size
    lea r14, [r14 + Hy41PackIndex.engram + rax] ; &idx->engram[slot]

    ; Upload value_w, value_b, gamma
    mov edi, ebp
    lea rsi, [r14 + Hy41EngramLayerW.value_w]
    mov rdx, r12
    mov rcx, r13
    call wl_upload_dense
    test eax, eax
    js .err_close
    mov edi, ebp
    lea rsi, [r14 + Hy41EngramLayerW.value_b]
    mov rdx, r12
    mov rcx, r13
    call wl_upload_dense
    test eax, eax
    js .err_close
    mov edi, ebp
    lea rsi, [r14 + Hy41EngramLayerW.gamma]
    mov rdx, r12
    mov rcx, r13
    call wl_upload_dense
    test eax, eax
    js .err_close

    ; Upload key_w[0..3], key_b[0..3]
    xor r8d, r8d
.ek_up:
    cmp r8d, 4
    jae .ek_pack
    push r8
    imul rax, r8, Hy41DenseRef_size
    mov edi, ebp
    lea rsi, [r14 + Hy41EngramLayerW.key_w + rax]
    mov rdx, r12
    mov rcx, r13
    call wl_upload_dense
    pop r8
    test eax, eax
    js .err_close
    push r8
    imul rax, r8, Hy41DenseRef_size
    mov edi, ebp
    lea rsi, [r14 + Hy41EngramLayerW.key_b + rax]
    mov rdx, r12
    mov rcx, r13
    call wl_upload_dense
    pop r8
    test eax, eax
    js .err_close
    inc r8d
    jmp .ek_up

.ek_pack:
    ; Pack head_norms[16 x 192 B] contiguously at head_norms_va (3072 B)
    mov rax, [r12]
    mov [r14 + Hy41EngramLayerW.head_norms_va], rax
    xor r8d, r8d
.hn_lp:
    cmp r8d, 16
    jae .hn_done
    push r8
    imul rax, r8, Hy41DenseRef_size
    lea r9, [r14 + Hy41EngramLayerW.head_norms + rax]
    mov edi, ebp
    mov rsi, [r9 + Hy41DenseRef.file_off]
    mov edx, 192
    imul rcx, r8, 192
    add rcx, [r14 + Hy41EngramLayerW.head_norms_va]
    mov r8, r13
    call wl_pread_to_gpu
    pop r8
    test eax, eax
    js .err_close
    inc r8d
    jmp .hn_lp
.hn_done:
    add qword [r12], 3072

    ; Helper macro to pack 4 x 6144 B BF16 vectors contiguously
    %macro PACK_4X6144 2            ; array_field, va_field
        mov rax, [r12]
        mov [r14 + %2], rax
        xor r8d, r8d
    %%lp:
        cmp r8d, 4
        jae %%done
        push r8
        imul rax, r8, Hy41DenseRef_size
        lea r9, [r14 + %1 + rax]
        mov edi, ebp
        mov rsi, [r9 + Hy41DenseRef.file_off]
        mov edx, 6144
        imul rcx, r8, 6144
        add rcx, [r14 + %2]
        mov r8, r13
        call wl_pread_to_gpu
        pop r8
        test eax, eax
        js .err_close
        inc r8d
        jmp %%lp
    %%done:
        add qword [r12], 24576
    %endmacro

    PACK_4X6144 Hy41EngramLayerW.norm_key,   Hy41EngramLayerW.norm_key_va
    PACK_4X6144 Hy41EngramLayerW.norm_query, Hy41EngramLayerW.norm_query_va
    PACK_4X6144 Hy41EngramLayerW.scales,     Hy41EngramLayerW.scales_va

    ; If layer 1 (slot 0) and lookup_table present: load host engram_lookup mmap
    cmp qword [rbx + Hy41Ctx.engram_lookup], 0
    jne .close_trunk
    cmp byte [r14 + Hy41EngramLayerW.lookup_table + Hy41DenseRef.present], 0
    je .close_trunk
    mov rsi, [r14 + Hy41EngramLayerW.lookup_table + Hy41DenseRef.byte_len]
    add rsi, 4095
    and rsi, ~4095
    mov [rbx + Hy41Ctx.engram_lookup_sz], rsi
    xor edi, edi
    mov edx, HY41_PROT_READ | HY41_PROT_WRITE
    mov r10d, HY41_MAP_PRIVATE | HY41_MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, HY41_SYS_mmap
    syscall
    test rax, rax
    js .err_close
    mov [rbx + Hy41Ctx.engram_lookup], rax
    mov edi, ebp
    mov rsi, [r14 + Hy41EngramLayerW.lookup_table + Hy41DenseRef.file_off]
    mov rdx, [r14 + Hy41EngramLayerW.lookup_table + Hy41DenseRef.byte_len]
    mov rcx, rax
    mov r8, r13
    call wl_pread_to_gpu
    test eax, eax
    js .err_close

.close_trunk:
    mov edi, ebp
    mov eax, HY41_SYS_close
    syscall

    ; If L >= 1: upload routed suh/svh scales from model-layer-LL.safetensors
    cmp dword [rsp + 512], 0
    je .ok
    mov r14, [rbx + Hy41Ctx.idx]
    lea rdi, [rsp]
    lea rsi, [r14 + Hy41PackIndex.pack_dir]
    lea rdx, [s_wl_layer]
    mov ecx, [rsp + 512]
    lea r8, [s_wl_ext]
    call wl_fmt_path
    lea rdi, [rsp]
    xor esi, esi
    xor edx, edx
    mov eax, HY41_SYS_open
    syscall
    test eax, eax
    js .err_open
    mov ebp, eax                    ; layer_fd

    xor r8d, r8d                    ; g = 0..n_rate_groups-1
.rg_up_lp:
    cmp r8d, [r15 + Hy41Layer.n_rate_groups]
    jae .close_layer
    push r8
    imul rax, r8, Hy41RateGroup_size
    lea r14, [r15 + Hy41Layer.rate_groups + rax]
    movzx r9d, word [r14 + Hy41RateGroup.expert_count]
    imul r9, r9, HY41_SUH_MOE_BYTES ; bytes per scale array

    %macro UP_RG_SCALE 2            ; off_field, va_field
        mov rcx, [r12]
        mov [r14 + %2], rcx
        push r9
        mov edi, ebp
        mov rsi, [r14 + %1]
        mov rdx, r9
        mov r8, r13
        call wl_pread_to_gpu
        pop r9
        test eax, eax
        js .rg_pop_err
        mov rax, r9
        call wl_align256
        add [r12], rax
    %endmacro

    UP_RG_SCALE Hy41RateGroup.gate_suh_off, Hy41RateGroup.gate_suh_va
    UP_RG_SCALE Hy41RateGroup.gate_svh_off, Hy41RateGroup.gate_svh_va
    UP_RG_SCALE Hy41RateGroup.up_suh_off,   Hy41RateGroup.up_suh_va
    UP_RG_SCALE Hy41RateGroup.up_svh_off,   Hy41RateGroup.up_svh_va
    UP_RG_SCALE Hy41RateGroup.dn_suh_off,   Hy41RateGroup.dn_suh_va
    UP_RG_SCALE Hy41RateGroup.dn_svh_off,   Hy41RateGroup.dn_svh_va

    pop r8
    inc r8d
    jmp .rg_up_lp

.rg_pop_err:
    pop r8
    jmp .err_close
.close_layer:
    mov edi, ebp
    mov eax, HY41_SYS_close
    syscall
.ok:
    xor eax, eax
    jmp .ret
.err_close:
    mov r14d, eax
    mov edi, ebp
    mov eax, HY41_SYS_close
    syscall
    mov eax, r14d
    jmp .ret
.err_open:
    mov eax, HY41_ERR_OPEN
.ret:
    add rsp, 536
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; i32 hy41_weights_load(Hy41Ctx *ctx [rdi], const Hy41InitCfg *cfg [rsi])
; ============================================================================
hy41_weights_load:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 728                    ; [0..511]=path, [512..655]=WsConfig(144B), [656]=cursor, [664]=stage, [672]=cfg
    mov rbx, rdi                    ; ctx
    mov [rsp + 672], rsi            ; cfg

    ; Init ws_fds[] = -1
    xor ecx, ecx
.fd_init:
    cmp ecx, HY41_N_LAYERS
    jae .alloc_idx
    mov dword [rbx + Hy41Ctx.ws_fds + rcx*4], -1
    inc ecx
    jmp .fd_init

.alloc_idx:
    ; mmap Hy41PackIndex + 1 MiB staging buffer
    mov rsi, (Hy41PackIndex_size + 4095) & ~4095
    mov [rbx + Hy41Ctx.idx_sz], rsi
    xor edi, edi
    mov edx, HY41_PROT_READ | HY41_PROT_WRITE
    mov r10d, HY41_MAP_PRIVATE | HY41_MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, HY41_SYS_mmap
    syscall
    test rax, rax
    js .err_mmap
    mov [rbx + Hy41Ctx.idx], rax
    mov r12, rax                    ; r12 = idx

    ; Scan pack directory
    mov rdi, r12
    mov rsi, [rsp + 672]
    mov rsi, [rsi + Hy41InitCfg.pack_dir]
    call hy41_scan_pack_dir
    test eax, eax
    js .ret_err

    ; Validate trunk_n (80 or 96)
    mov eax, [r12 + Hy41PackIndex.trunk_n]
    mov [rbx + Hy41Ctx.trunk_n], eax
    cmp eax, 80
    je .tn_ok
    cmp eax, 96
    jne .err_geom
.tn_ok:

    ; Determine active layer count (smoke_layers or 42)
    mov rsi, [rsp + 672]
    mov eax, [rsi + Hy41InitCfg.smoke_layers]
    test eax, eax
    jnz .have_nl
    mov eax, HY41_N_LAYERS
.have_nl:
    cmp eax, HY41_N_LAYERS
    jbe .nl_ok
    mov eax, HY41_N_LAYERS
.nl_ok:
    mov [rbx + Hy41Ctx.n_layers], eax

    ; Allocate 1 MiB host staging buffer
    xor edi, edi
    mov rsi, WL_STAGE_BYTES
    mov edx, HY41_PROT_READ | HY41_PROT_WRITE
    mov r10d, HY41_MAP_PRIVATE | HY41_MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, HY41_SYS_mmap
    syscall
    test rax, rax
    js .err_mmap
    mov [rsp + 664], rax            ; stage

    ; Compute resident weight arena size(s):
    ; If pp2 == 0: everything in weights_va_c0
    ; If pp2 == 1: Card 0 gets embed + L0..split-1; Card 1 gets lm_head + hc_head + norm + Lsplit..n_layers-1
    mov r14d, [rbx + Hy41Ctx.n_layers] ; c0_end
    cmp dword [rbx + Hy41Ctx.pp2], 0
    je .sz_c0
    mov r14d, [rbx + Hy41Ctx.split_layer]
.sz_c0:
    xor r13d, r13d                  ; total_c0
    lea rdi, [r12 + Hy41PackIndex.embed_tokens]
    call wl_size_stq
    add r13, rax
    cmp dword [rbx + Hy41Ctx.pp2], 0
    jne .sz_c0_lyrs
    lea rdi, [r12 + Hy41PackIndex.lm_head]
    call wl_size_stq
    add r13, rax
    lea rdi, [r12 + Hy41PackIndex.hc_head_fn]
    call wl_size_dense
    add r13, rax
    lea rdi, [r12 + Hy41PackIndex.hc_head_base]
    call wl_size_dense
    add r13, rax
    lea rdi, [r12 + Hy41PackIndex.hc_head_scale]
    call wl_size_dense
    add r13, rax
    lea rdi, [r12 + Hy41PackIndex.final_norm]
    call wl_size_dense
    add r13, rax

.sz_c0_lyrs:
    xor r15d, r15d
.sc0_lp:
    cmp r15d, r14d
    jae .alloc_c0
    mov rdi, r12
    mov esi, r15d
    call wl_size_layer
    add r13, rax
    inc r15d
    jmp .sc0_lp

.alloc_c0:
    add r13, 65535
    and r13, ~65535
    mov [rbx + Hy41Ctx.weights_bytes_c0], r13
    mov rdi, r13
    mov esi, WL_KFD_VRAM_PUBLIC
    cmp dword [rbx + Hy41Ctx.is_unified], 0
    je .c0_do_alloc
    mov esi, WL_KFD_GTT_NC
.c0_do_alloc:
    call ws_alloc_contig
    test rax, rax
    jz .err_kfd
    mov [rbx + Hy41Ctx.weights_va_c0], rax
    add [rbx + Hy41Ctx.total_gpu_bytes], r13
    mov [rsp + 656], rax            ; cursor

    ; Upload globals to Card 0 (embed always; lm_head/hc_head/norm if pp2==0)
    lea rdi, [rsp]
    lea rsi, [r12 + Hy41PackIndex.pack_dir]
    lea rdx, [s_wl_globals]
    mov ecx, -1
    xor r8d, r8d
    call wl_fmt_path
    lea rdi, [rsp]
    xor esi, esi
    xor edx, edx
    mov eax, HY41_SYS_open
    syscall
    test eax, eax
    js .err_open_st
    mov ebp, eax                    ; globals_fd

    mov edi, ebp
    lea rsi, [r12 + Hy41PackIndex.embed_tokens]
    lea rdx, [rsp + 656]
    mov rcx, [rsp + 664]
    call wl_upload_stq
    test eax, eax
    js .err_close_g

    cmp dword [rbx + Hy41Ctx.pp2], 0
    jne .close_g0
    mov edi, ebp
    lea rsi, [r12 + Hy41PackIndex.lm_head]
    lea rdx, [rsp + 656]
    mov rcx, [rsp + 664]
    call wl_upload_stq
    test eax, eax
    js .err_close_g
    mov edi, ebp
    lea rsi, [r12 + Hy41PackIndex.hc_head_fn]
    lea rdx, [rsp + 656]
    mov rcx, [rsp + 664]
    call wl_upload_dense
    test eax, eax
    js .err_close_g
    mov edi, ebp
    lea rsi, [r12 + Hy41PackIndex.hc_head_base]
    lea rdx, [rsp + 656]
    mov rcx, [rsp + 664]
    call wl_upload_dense
    test eax, eax
    js .err_close_g
    mov edi, ebp
    lea rsi, [r12 + Hy41PackIndex.hc_head_scale]
    lea rdx, [rsp + 656]
    mov rcx, [rsp + 664]
    call wl_upload_dense
    test eax, eax
    js .err_close_g
    mov edi, ebp
    lea rsi, [r12 + Hy41PackIndex.final_norm]
    lea rdx, [rsp + 656]
    mov rcx, [rsp + 664]
    call wl_upload_dense
    test eax, eax
    js .err_close_g

.close_g0:
    mov edi, ebp
    mov eax, HY41_SYS_close
    syscall

    ; Upload Card 0 layers 0 .. r14d-1
    xor r15d, r15d
.up_c0_lp:
    cmp r15d, r14d
    jae .c0_flush
    mov rdi, rbx
    mov esi, r15d
    lea rdx, [rsp + 656]
    mov rcx, [rsp + 664]
    call wl_upload_layer
    test eax, eax
    js .err_stage
    inc r15d
    jmp .up_c0_lp

.c0_flush:
%ifndef GFX1151
    call kfd_hdp_flush
%endif

    ; --- Optional DFly2.1 5-layer speculative drafter upload (single-GPU) ---
    mov rax, [rsp + 672]
    cmp dword [rax + Hy41InitCfg.use_dfly], 0
    je .after_dfly_load
    cmp dword [rbx + Hy41Ctx.pp2], 0
    jne .after_dfly_load
    cmp dword [r12 + Hy41PackIndex.dfly + Hy41DflyIndex.present], 0
    je .after_dfly_load
    mov rdi, rbx
    mov rsi, [rsp + 664]            ; stage_buf
    call wl_upload_dfly
    test eax, eax
    js .err_stage
    mov dword [rbx + Hy41Ctx.dfly_active], 1
    mov rax, [rsp + 672]
    mov eax, [rax + Hy41InitCfg.dfly_max_draft]
    test eax, eax
    jnz .df_md_ok
    mov eax, HY41_DFLY_DEFAULT_DRAFT
.df_md_ok:
    cmp eax, HY41_DFLY_DRAFT
    jbe .df_md_set
    mov eax, HY41_DFLY_DRAFT
.df_md_set:
    mov [rbx + Hy41Ctx.dfly_max_draft], eax
%ifndef GFX1151
    call kfd_hdp_flush
%endif
.after_dfly_load:

    ; --- Optional Card 1 upload when pp2 == 1 ---
    cmp dword [rbx + Hy41Ctx.pp2], 0
    je .setup_ws
%ifndef GFX1151
    mov edi, 1
    call kfd_set_device
    xor r13d, r13d
    lea rdi, [r12 + Hy41PackIndex.lm_head]
    call wl_size_stq
    add r13, rax
    lea rdi, [r12 + Hy41PackIndex.hc_head_fn]
    call wl_size_dense
    add r13, rax
    lea rdi, [r12 + Hy41PackIndex.hc_head_base]
    call wl_size_dense
    add r13, rax
    lea rdi, [r12 + Hy41PackIndex.hc_head_scale]
    call wl_size_dense
    add r13, rax
    lea rdi, [r12 + Hy41PackIndex.final_norm]
    call wl_size_dense
    add r13, rax
    mov r15d, r14d
.sc1_lp:
    cmp r15d, [rbx + Hy41Ctx.n_layers]
    jae .alloc_c1
    mov rdi, r12
    mov esi, r15d
    call wl_size_layer
    add r13, rax
    inc r15d
    jmp .sc1_lp
.alloc_c1:
    add r13, 65535
    and r13, ~65535
    mov [rbx + Hy41Ctx.weights_bytes_c1], r13
    mov rdi, r13
    mov esi, WL_KFD_VRAM_PUBLIC
    call ws_alloc_contig
    test rax, rax
    jz .err_kfd_c1
    mov [rbx + Hy41Ctx.weights_va_c1], rax
    add [rbx + Hy41Ctx.total_gpu_bytes], r13
    mov [rsp + 656], rax

    ; Upload lm_head + hc_head + final_norm to Card 1
    lea rdi, [rsp]
    lea rsi, [r12 + Hy41PackIndex.pack_dir]
    lea rdx, [s_wl_globals]
    mov ecx, -1
    xor r8d, r8d
    call wl_fmt_path
    lea rdi, [rsp]
    xor esi, esi
    xor edx, edx
    mov eax, HY41_SYS_open
    syscall
    test eax, eax
    js .err_open_st
    mov ebp, eax
    mov edi, ebp
    lea rsi, [r12 + Hy41PackIndex.lm_head]
    lea rdx, [rsp + 656]
    mov rcx, [rsp + 664]
    call wl_upload_stq
    test eax, eax
    js .err_close_g
    mov edi, ebp
    lea rsi, [r12 + Hy41PackIndex.hc_head_fn]
    lea rdx, [rsp + 656]
    mov rcx, [rsp + 664]
    call wl_upload_dense
    test eax, eax
    js .err_close_g
    mov edi, ebp
    lea rsi, [r12 + Hy41PackIndex.hc_head_base]
    lea rdx, [rsp + 656]
    mov rcx, [rsp + 664]
    call wl_upload_dense
    test eax, eax
    js .err_close_g
    mov edi, ebp
    lea rsi, [r12 + Hy41PackIndex.hc_head_scale]
    lea rdx, [rsp + 656]
    mov rcx, [rsp + 664]
    call wl_upload_dense
    test eax, eax
    js .err_close_g
    mov edi, ebp
    lea rsi, [r12 + Hy41PackIndex.final_norm]
    lea rdx, [rsp + 656]
    mov rcx, [rsp + 664]
    call wl_upload_dense
    test eax, eax
    js .err_close_g
    mov edi, ebp
    mov eax, HY41_SYS_close
    syscall

    mov r15d, r14d
.up_c1_lp:
    cmp r15d, [rbx + Hy41Ctx.n_layers]
    jae .c1_flush
    mov rdi, rbx
    mov esi, r15d
    lea rdx, [rsp + 656]
    mov rcx, [rsp + 664]
    call wl_upload_layer
    test eax, eax
    js .err_stage
    inc r15d
    jmp .up_c1_lp
.c1_flush:
    call kfd_hdp_flush
    xor edi, edi
    call kfd_set_device
%endif

.setup_ws:
    ; Free 1 MiB staging buffer
    mov rdi, [rsp + 664]
    mov rsi, WL_STAGE_BYTES
    mov eax, HY41_SYS_munmap
    syscall
    mov qword [rsp + 664], 0

    ; Build WsRecDesc[20992] + expert_grp_tbl[42*512]
    mov rsi, ((HY41_TOTAL_RECS * WsRecDesc_size) + 4095) & ~4095
    mov [rbx + Hy41Ctx.ws_recs_sz], rsi
    xor edi, edi
    mov edx, HY41_PROT_READ | HY41_PROT_WRITE
    mov r10d, HY41_MAP_PRIVATE | HY41_MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, HY41_SYS_mmap
    syscall
    test rax, rax
    js .err_mmap
    mov [rbx + Hy41Ctx.ws_recs], rax

    mov rsi, ((HY41_N_LAYERS * HY41_N_EXPERTS) + 4095) & ~4095
    mov [rbx + Hy41Ctx.expert_grp_sz], rsi
    xor edi, edi
    mov edx, HY41_PROT_READ | HY41_PROT_WRITE
    mov r10d, HY41_MAP_PRIVATE | HY41_MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, HY41_SYS_mmap
    syscall
    test rax, rax
    js .err_mmap
    mov [rbx + Hy41Ctx.expert_grp_tbl], rax

    mov rdi, r12
    mov rsi, [rbx + Hy41Ctx.ws_recs]
    mov rdx, [rbx + Hy41Ctx.expert_grp_tbl]
    call hy41_build_ws_recs

    ; Open model-layer-01..41.safetensors for WsEngine (only up to n_layers-1)
    mov r15d, 1
.open_ws_fds:
    cmp r15d, [rbx + Hy41Ctx.n_layers]
    jae .init_ws0
    lea rdi, [rsp]
    lea rsi, [r12 + Hy41PackIndex.pack_dir]
    lea rdx, [s_wl_layer]
    mov ecx, r15d
    lea r8, [s_wl_ext]
    call wl_fmt_path
    mov rax, [rsp + 672]
    mov esi, HY41_O_RDONLY
    cmp dword [rax + Hy41InitCfg.use_odirect], 0
    je .owf_go
    or esi, HY41_O_DIRECT
.owf_go:
    lea rdi, [rsp]
    xor edx, edx
    mov eax, HY41_SYS_open
    syscall
    test eax, eax
    jns .owf_ok
    ; Fallback without O_DIRECT
    lea rdi, [rsp]
    mov esi, HY41_O_RDONLY
    xor edx, edx
    mov eax, HY41_SYS_open
    syscall
    test eax, eax
    js .err_ws
.owf_ok:
    mov [rbx + Hy41Ctx.ws_fds + r15*4], eax
    inc r15d
    jmp .open_ws_fds

.init_ws0:
    ; Skip WsEngine if n_layers <= 1 (dense-only L0 smoke.)
    cmp dword [rbx + Hy41Ctx.n_layers], 1
    jbe .init_engram
    mov eax, [r12 + Hy41PackIndex.max_rec_bytes]
    test eax, eax
    jz .init_engram

    ; Pool B (RAM / Unified) and Pool A (VRAM on discrete) sizing
    mov r14, [rsp + 672]            ; cfg
    mov r13, [r14 + Hy41InitCfg.pool_b_bytes]
    test r13, r13
    jnz .have_pb
    mov r13, WL_DEFAULT_POOL_B
    cmp dword [rbx + Hy41Ctx.is_unified], 0
    jne .chk_pp2_pb
    mov r13, WL_DISCRETE_POOL_B
.chk_pp2_pb:
    cmp dword [rbx + Hy41Ctx.pp2], 0
    je .have_pb
    mov r13, WL_PP2_POOL_B
.have_pb:
    ; Cap Pool B to total records * slot_bytes (don't over-allocate for smoke tests.)
    mov eax, [rbx + Hy41Ctx.n_layers]
    dec eax
    shl eax, 9                      ; total_moe_recs = (n_layers - 1) * 512
    mov r15d, eax                   ; r15d = n_records_c0 (all if .pp2, else (split-1)*512)
    cmp dword [rbx + Hy41Ctx.pp2], 0
    je .c0_recs_ok
    mov r15d, [rbx + Hy41Ctx.split_layer]
    dec r15d
    shl r15d, 9
.c0_recs_ok:
    mov eax, [r12 + Hy41PackIndex.max_rec_bytes]
    mov rcx, rax
    imul rax, r15                   ; exact bytes for all c0 records
    add rax, rcx                    ; +1 spare slot
    cmp r13, rax
    jbe .pb_capped
    mov r13, rax
.pb_capped:
    ; n_host_slots = r13 / slot_bytes (min 64)
    mov rax, r13
    xor edx, edx
    div rcx
    cmp rax, 64
    jae .nh_ok
    mov eax, 64
.nh_ok:
    mov ebp, eax                    ; ebp = n_host_slots
    imul r13, rbp, 1
    imul r13, rcx                   ; exact Pool B bytes
    add r13, 65535
    and r13, ~65535
    mov [rbx + Hy41Ctx.ws_pool_b_bytes], r13

    mov rdi, r13
    mov esi, WL_KFD_GTT_POOL_B
    call ws_alloc_contig
    test rax, rax
    jz .err_kfd
    mov [rbx + Hy41Ctx.ws_pool_b_va], rax
    ; Unified mode counts Pool B as GPU memory; discrete mode counts Pool A + resident VRAM
    cmp dword [rbx + Hy41Ctx.is_unified], 0
    je .alloc_pa0
    add [rbx + Hy41Ctx.total_gpu_bytes], r13
    xor r14d, r14d                  ; n_vram_slots = 0
    jmp .do_ws0_init

.alloc_pa0:
    mov rax, [rsp + 672]
    mov rax, [rax + Hy41InitCfg.pool_a_bytes]
    test rax, rax
    jnz .have_pa0
    mov rax, WL_DEFAULT_POOL_A
    cmp dword [rbx + Hy41Ctx.pp2], 0
    je .have_pa0
    mov rax, WL_PP2_POOL_A
.have_pa0:
    mov ecx, [r12 + Hy41PackIndex.max_rec_bytes]
    mov rdx, rcx
    imul rdx, r15
    add rdx, rcx
    cmp rax, rdx
    jbe .pa0_cap
    mov rax, rdx
.pa0_cap:
    xor edx, edx
    div rcx
    cmp rax, 64
    jae .nv0_ok
    mov eax, 64
.nv0_ok:
    mov r14d, eax                   ; r14d = n_vram_slots
    imul rax, rcx
    add rax, 65535
    and rax, ~65535
    mov [rbx + Hy41Ctx.ws_pool_a_bytes], rax
    mov rdi, rax
    mov esi, WL_KFD_VRAM
    call ws_alloc_contig
    test rax, rax
    jz .err_kfd
    mov [rbx + Hy41Ctx.ws_pool_a_va], rax
    mov rax, [rbx + Hy41Ctx.ws_pool_a_bytes]
    add [rbx + Hy41Ctx.total_gpu_bytes], rax

.do_ws0_init:
    ; Allocate ws_meta
    mov edi, r15d                   ; n_records
    mov esi, ebp                    ; n_host_slots
    mov edx, r14d                   ; n_vram_slots
    call ws_meta_size
    add rax, 4095
    and rax, ~4095
    mov [rbx + Hy41Ctx.ws_meta_sz], rax
    mov rsi, rax
    xor edi, edi
    mov edx, HY41_PROT_READ | HY41_PROT_WRITE
    mov r10d, HY41_MAP_PRIVATE | HY41_MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, HY41_SYS_mmap
    syscall
    test rax, rax
    js .err_mmap
    mov [rbx + Hy41Ctx.ws_meta], rax

    ; Populate WsConfig at [rsp + 512]
    lea rdi, [rsp + 512]
    xor eax, eax
    mov ecx, WsConfig_size
    rep stosb
    lea r8, [rsp + 512]
    mov eax, WS_MODE_SSD_TO_RAM_TO_VRAM
    cmp dword [rbx + Hy41Ctx.is_unified], 0
    je .ws0_m_ok
    mov eax, WS_MODE_SSD_TO_UNIFIED
.ws0_m_ok:
    mov [r8 + WsConfig.mode], eax
    mov [r8 + WsConfig.n_records], r15d
    mov rax, [rsp + 672]
    mov ecx, [rax + Hy41InitCfg.promote_thresh]
    test ecx, ecx
    jnz .ws0_pt_ok
    mov ecx, 2
.ws0_pt_ok:
    mov [r8 + WsConfig.promote_thresh], ecx
    mov dword [r8 + WsConfig.ssd_fd], -1
    mov ecx, [r12 + Hy41PackIndex.max_rec_bytes]
    mov [r8 + WsConfig.slot_bytes], rcx
    mov rax, [rbx + Hy41Ctx.ws_pool_b_va]
    mov [r8 + WsConfig.host_arena_cpu], rax
    mov [r8 + WsConfig.host_arena_gpu], rax
    mov [r8 + WsConfig.n_host_slots], ebp
    mov [r8 + WsConfig.n_vram_slots], r14d
    mov rax, [rbx + Hy41Ctx.ws_pool_a_va]
    mov [r8 + WsConfig.vram_arena_gpu], rax
    mov rax, [rbx + Hy41Ctx.ws_meta]
    mov [r8 + WsConfig.meta_mem], rax
    mov rax, [rbx + Hy41Ctx.ws_meta_sz]
    mov [r8 + WsConfig.meta_bytes], rax
%ifndef GFX1151
    cmp dword [rbx + Hy41Ctx.is_unified], 0
    jne .ws0_no_cp
    lea rax, [rbx + Hy41Ctx.kfd_copy]
    mov [r8 + WsConfig.copy_ctx], rax
    lea rax, [ws_kfd_copy_submit]
    mov [r8 + WsConfig.copy_submit], rax
    lea rax, [ws_kfd_copy_done]
    mov [r8 + WsConfig.copy_done], rax
    lea rax, [ws_kfd_copy_flush]
    mov [r8 + WsConfig.copy_flush], rax
.ws0_no_cp:
%endif
    mov dword [r8 + WsConfig.use_uring], 1
    mov dword [r8 + WsConfig.num_files], HY41_N_LAYERS
    lea rax, [rbx + Hy41Ctx.ws_fds]
    mov [r8 + WsConfig.file_fds], rax
    mov rax, [rsp + 672]
    cmp dword [rax + Hy41InitCfg.use_odirect], 0
    je .ws0_call
    mov dword [r8 + WsConfig.cfg_flags], (WS_CFG_ODIRECT | WS_CFG_ODIRECT_BOUNCE)
.ws0_call:
    lea rdi, [rbx + Hy41Ctx.ws]
    mov rsi, r8
    call ws_init
    test eax, eax
    js .err_ws
    mov dword [rbx + Hy41Ctx.ws_active], 1

    ; Register records 0 .. r15d-1 in ws
    xor r13d, r13d
.reg0_lp:
    cmp r13d, r15d
    jae .chk_preload0
    lea rdi, [rbx + Hy41Ctx.ws]
    mov esi, r13d
    mov rdx, r13
    shl rdx, 6
    add rdx, [rbx + Hy41Ctx.ws_recs]
    call ws_set_rec
    lea rdi, [rbx + Hy41Ctx.ws]
    mov esi, r13d
    mov edx, r13d
    shr edx, 9
    inc edx                         ; file_idx = L = (rec_id / 512) + 1
    call ws_set_rec_file
    inc r13d
    jmp .reg0_lp

.chk_preload0:
    ; On unified APU when all routed records fit in Pool B (buffered I/O),
    ; preload all records sequentially into Pool B so inference has 0 SSD misses.
    cmp dword [rbx + Hy41Ctx.is_unified], 0
    je .init_ws1
    cmp ebp, r15d
    jb .init_ws1
    mov rax, [rsp + 672]
    cmp dword [rax + Hy41InitCfg.use_odirect], 0
    jne .init_ws1

    xor r13d, r13d                  ; rec_id = 0 .. r15d - 1
.pl0_lp:
    cmp r13d, r15d
    jae .pl0_res_tbl
    mov r14, r13
    shl r14, 6
    add r14, [rbx + Hy41Ctx.ws_recs] ; desc = &ws_recs[rec_id]
    mov eax, [r12 + Hy41PackIndex.max_rec_bytes]
    imul rax, r13
    add rax, [rbx + Hy41Ctx.ws_pool_b_va] ; slot_va
    mov r8, rax                     ; r8 = slot_va (saved across inner loop via stack)
    mov eax, r13d
    shr eax, 9
    inc eax                         ; file_idx = (rec_id >> 9) + 1
    mov r9d, [rbx + Hy41Ctx.ws_fds + rax*4] ; fd
    xor ecx, ecx                    ; seg = 0..2
.pl0_seg:
    cmp ecx, 3
    jae .pl0_mark
    mov edx, [r14 + WsRecDesc.seg_len + rcx*4]
    test edx, edx
    jz .pl0_seg_nx
    mov esi, [r14 + WsRecDesc.seg_dst_off + rcx*4]
    lea rdi, [r8 + rsi]             ; dst = slot_va + seg_dst_off
    mov r10, [r14 + WsRecDesc.seg_off + rcx*8] ; file_off
    push rcx
    push r8
    push r9
.pl0_rd:
    test rdx, rdx
    jz .pl0_rd_ok
    push rdi
    push rdx
    push r10
    mov rsi, rdi                    ; buf
    mov edi, r9d                    ; fd
    mov eax, HY41_SYS_pread64
    syscall
    pop r10
    pop rdx
    pop rdi
    cmp rax, -HY41_EINTR
    je .pl0_rd
    test rax, rax
    jle .pl0_rd_err
    add rdi, rax
    add r10, rax
    sub rdx, rax
    jmp .pl0_rd
.pl0_rd_err:
    pop r9
    pop r8
    pop rcx
    jmp .err_ws
.pl0_rd_ok:
    pop r9
    pop r8
    pop rcx
.pl0_seg_nx:
    inc ecx
    jmp .pl0_seg
.pl0_mark:
    lea rdi, [rbx + Hy41Ctx.ws]
    mov esi, r13d
    mov edx, r13d
    call ws_preload_host
    test eax, eax
    js .err_ws
    inc r13d
    jmp .pl0_lp

.pl0_res_tbl:
    ; All r15d routed experts are permanently resident in Pool B at
    ; ws_pool_b_va + rec_id * max_rec_bytes. Build GPU lookup table
    ; res_exp_tbl_va[r15d x 128B] for zero-sync B=1 resident MoE prep.
    mov rdi, r15
    shl rdi, 7                      ; r15d * 128 B (~2.56 MiB)
    add rdi, 4095
    and rdi, ~4095
    push rdi
    mov esi, WL_KFD_GTT_NC
    call kfd_alloc
    pop rcx
    test rax, rax
    jz .init_ws1                    ; non-fatal fallback if alloc fails
    mov [rbx + Hy41Ctx.res_exp_tbl_va], rax
    add [rbx + Hy41Ctx.total_gpu_bytes], rcx
    mov r14, rax                    ; tbl_base

    xor r13d, r13d                  ; rec_id = 0 .. r15d - 1
.rt_lp:
    cmp r13d, r15d
    jae .rt_done
    mov eax, r13d
    shr eax, 9
    inc eax                         ; L = (rec_id >> 9) + 1
    mov ecx, r13d
    and ecx, 511                    ; eid = rec_id & 511
    ; r8 = &idx->layers[L]
    imul r8, rax, Hy41Layer_size
    lea r8, [r12 + Hy41PackIndex.layers + r8]
    ; g = expert_grp_tbl[L * 512 + eid]
    shl eax, 9
    add eax, ecx
    mov r9, [rbx + Hy41Ctx.expert_grp_tbl]
    movzx edx, byte [r9 + rax]
    imul rdx, rdx, Hy41RateGroup_size
    lea r8, [r8 + Hy41Layer.rate_groups + rdx] ; &rg[g]
    movzx r9d, word [r8 + Hy41RateGroup.expert_start]
    sub ecx, r9d                    ; local_e = eid - expert_start
    imul r10, rcx, HY41_SUH_MOE_BYTES ; scale byte off

    ; slot_va = ws_pool_b_va + rec_id * max_rec_bytes
    mov eax, [r12 + Hy41PackIndex.max_rec_bytes]
    imul rax, r13
    add rax, [rbx + Hy41Ctx.ws_pool_b_va] ; gate_va
    mov rdi, r13
    shl rdi, 7
    add rdi, r14                    ; dst = &res_exp_tbl[rec_id]
    mov [rdi + 0x00], rax           ; gate_va
    mov edx, [r8 + Hy41RateGroup.up_dst_off]
    lea rsi, [rax + rdx]
    mov [rdi + 0x08], rsi           ; up_va
    mov edx, [r8 + Hy41RateGroup.dn_dst_off]
    lea rsi, [rax + rdx]
    mov [rdi + 0x10], rsi           ; dn_va

    mov rsi, [r8 + Hy41RateGroup.gate_suh_va]
    add rsi, r10
    mov [rdi + 0x18], rsi
    mov rsi, [r8 + Hy41RateGroup.gate_svh_va]
    add rsi, r10
    mov [rdi + 0x20], rsi
    mov rsi, [r8 + Hy41RateGroup.up_suh_va]
    add rsi, r10
    mov [rdi + 0x28], rsi
    mov rsi, [r8 + Hy41RateGroup.up_svh_va]
    add rsi, r10
    mov [rdi + 0x30], rsi
    mov rsi, [r8 + Hy41RateGroup.dn_suh_va]
    add rsi, r10
    mov [rdi + 0x38], rsi
    mov rsi, [r8 + Hy41RateGroup.dn_svh_va]
    add rsi, r10
    mov [rdi + 0x40], rsi

    movzx edx, word [r8 + Hy41RateGroup.n_gate]
    mov [rdi + 0x48], edx
    movzx edx, word [r8 + Hy41RateGroup.n_up]
    mov [rdi + 0x4C], edx
    movzx edx, word [r8 + Hy41RateGroup.n_dn]
    mov [rdi + 0x50], edx
    mov dword [rdi + 0x54], 0

    inc r13d
    jmp .rt_lp
.rt_done:
    mov dword [rbx + Hy41Ctx.all_experts_resident], 1

.init_ws1:
    ; Optional Card 1 WsEngine when pp2 == 1
    cmp dword [rbx + Hy41Ctx.pp2], 0
    je .init_engram
%ifndef GFX1151
    mov edi, 1
    call kfd_set_device
    mov eax, [rbx + Hy41Ctx.n_layers]
    sub eax, [rbx + Hy41Ctx.split_layer]
    shl eax, 9                      ; n_records_c1
    mov r14d, eax                   ; r14d = n_records_c1
    mov ecx, [r12 + Hy41PackIndex.max_rec_bytes]
    mov rax, [rsp + 672]
    mov rax, [rax + Hy41InitCfg.pool_a1_bytes]
    test rax, rax
    jnz .have_pa1
    mov rax, WL_PP2_POOL_A
.have_pa1:
    mov rdx, rcx
    imul rdx, r14
    add rdx, rcx
    cmp rax, rdx
    jbe .pa1_cap
    mov rax, rdx
.pa1_cap:
    xor edx, edx
    div rcx
    cmp rax, 64
    jae .nv1_ok
    mov eax, 64
.nv1_ok:
    mov ebp, eax                    ; ebp = n_vram_slots_c1
    imul rax, rcx
    add rax, 65535
    and rax, ~65535
    mov [rbx + Hy41Ctx.ws_c1_pool_a_bytes], rax
    mov rdi, rax
    mov esi, WL_KFD_VRAM
    call ws_alloc_contig
    test rax, rax
    jz .err_kfd_c1
    mov [rbx + Hy41Ctx.ws_c1_pool_a_va], rax
    mov rax, [rbx + Hy41Ctx.ws_c1_pool_a_bytes]
    add [rbx + Hy41Ctx.total_gpu_bytes], rax

    ; Share Pool B host staging or use same n_host_slots count on Card 1 (reuse ws_pool_b_va?
    ; Better: allocate dedicated Card 1 Pool B? Pool B on Card 1 needs Card 1 GPU mapping ->
    ; allocate 2 GiB GTT on Card 1.)
    mov rax, WL_PP2_POOL_B
    mov ecx, [r12 + Hy41PackIndex.max_rec_bytes]
    xor edx, edx
    div rcx
    mov r13d, eax                   ; n_host_slots_c1
    imul rax, rcx
    add rax, 65535
    and rax, ~65535
    mov rdi, rax
    mov esi, WL_KFD_GTT_POOL_B
    call ws_alloc_contig
    test rax, rax
    jz .err_kfd_c1
    mov [rsp + 664], rax            ; temp store pool_b_c1_va

    mov edi, r14d
    mov esi, r13d
    mov edx, ebp
    call ws_meta_size
    add rax, 4095
    and rax, ~4095
    mov [rbx + Hy41Ctx.ws_c1_meta_sz], rax
    mov rsi, rax
    xor edi, edi
    mov edx, HY41_PROT_READ | HY41_PROT_WRITE
    mov r10d, HY41_MAP_PRIVATE | HY41_MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, HY41_SYS_mmap
    syscall
    test rax, rax
    js .err_mmap
    mov [rbx + Hy41Ctx.ws_c1_meta], rax

    lea rdi, [rsp + 512]
    xor eax, eax
    mov ecx, WsConfig_size
    rep stosb
    lea r8, [rsp + 512]
    mov dword [r8 + WsConfig.mode], WS_MODE_SSD_TO_RAM_TO_VRAM
    mov [r8 + WsConfig.n_records], r14d
    mov dword [r8 + WsConfig.promote_thresh], 1
    mov dword [r8 + WsConfig.ssd_fd], -1
    mov ecx, [r12 + Hy41PackIndex.max_rec_bytes]
    mov [r8 + WsConfig.slot_bytes], rcx
    mov rax, [rsp + 664]
    mov [r8 + WsConfig.host_arena_cpu], rax
    mov [r8 + WsConfig.host_arena_gpu], rax
    mov [r8 + WsConfig.n_host_slots], r13d
    mov [r8 + WsConfig.n_vram_slots], ebp
    mov rax, [rbx + Hy41Ctx.ws_c1_pool_a_va]
    mov [r8 + WsConfig.vram_arena_gpu], rax
    mov rax, [rbx + Hy41Ctx.ws_c1_meta]
    mov [r8 + WsConfig.meta_mem], rax
    mov rax, [rbx + Hy41Ctx.ws_c1_meta_sz]
    mov [r8 + WsConfig.meta_bytes], rax
    lea rax, [rbx + Hy41Ctx.kfd_copy_c1]
    mov [r8 + WsConfig.copy_ctx], rax
    lea rax, [ws_kfd_copy_submit]
    mov [r8 + WsConfig.copy_submit], rax
    lea rax, [ws_kfd_copy_done]
    mov [r8 + WsConfig.copy_done], rax
    lea rax, [ws_kfd_copy_flush]
    mov [r8 + WsConfig.copy_flush], rax
    mov dword [r8 + WsConfig.use_uring], 1
    mov dword [r8 + WsConfig.num_files], HY41_N_LAYERS
    lea rax, [rbx + Hy41Ctx.ws_fds]
    mov [r8 + WsConfig.file_fds], rax
    lea rdi, [rbx + Hy41Ctx.ws_c1]
    mov rsi, r8
    call ws_init
    test eax, eax
    js .err_ws
    mov dword [rbx + Hy41Ctx.ws_c1_active], 1

    ; Register Card 1 records: local_id = 0..r14d-1 maps to global_id = r15d + local_id
    xor r13d, r13d
.reg1_lp:
    cmp r13d, r14d
    jae .ws1_done
    lea eax, [r15d + r13d]
    lea rdi, [rbx + Hy41Ctx.ws_c1]
    mov esi, r13d
    mov rdx, rax
    shl rdx, 6
    add rdx, [rbx + Hy41Ctx.ws_recs]
    call ws_set_rec
    lea eax, [r15d + r13d]
    shr eax, 9
    inc eax                         ; file_idx = L
    lea rdi, [rbx + Hy41Ctx.ws_c1]
    mov esi, r13d
    mov edx, eax
    call ws_set_rec_file
    inc r13d
    jmp .reg1_lp
.ws1_done:
    xor edi, edi
    call kfd_set_device
%endif

.init_engram:
    mov rax, [rsp + 672]
    cmp dword [rax + Hy41InitCfg.no_engram], 0
    jne .ok
    cmp qword [rbx + Hy41Ctx.engram_lookup], 0
    je .ok
    cmp dword [r12 + Hy41PackIndex.has_engram_primes], 0
    je .ok

    ; Init 4-module Engram PCG64 hash
    lea rdi, [rbx + Hy41Ctx.engram_hash]
    mov rsi, [rbx + Hy41Ctx.engram_lookup]
    mov edx, HY41_ENGRAM_LOOKUP_LEN
    lea rcx, [r12 + Hy41PackIndex.engram_primes]
    xor r8d, r8d                    ; don't fail if subset of shards present
    call hy41_engram_hash_init
    test eax, eax
    js .ok                          ; non-fatal if incomplete

    ; Open each present Engram shard
    xor r15d, r15d
.eg_open_lp:
    cmp r15d, 4
    jae .ok
    imul rax, r15, Hy41EngramLayerW_size
    lea r13, [r12 + Hy41PackIndex.engram + rax]
    cmp dword [r13 + Hy41EngramLayerW.present], 0
    je .eg_open_nx
    lea r9, [wl_eng_layers]
    mov ecx, [r9 + r15*4]
    cmp ecx, [rbx + Hy41Ctx.n_layers]
    jae .eg_open_nx
    lea rdi, [rsp]
    lea rsi, [r12 + Hy41PackIndex.pack_dir]
    lea rdx, [s_wl_engram]
    lea r8, [s_wl_ext]
    call wl_fmt_path

    imul rax, r15, Hy41EngramTable_size
    lea rdi, [rbx + Hy41Ctx.engram_tables + rax]
    lea rsi, [rsp]
    mov rdx, [r13 + Hy41EngramLayerW.emb_file_off]
    mov rcx, [r13 + Hy41EngramLayerW.emb_rows]
    mov r10, [rsp + 672]
    mov r8d, [r10 + Hy41InitCfg.engram_cache_rows]
    mov r9d, [r10 + Hy41InitCfg.use_odirect]
    call hy41_engram_table_open
    test eax, eax
    js .eg_open_nx
    mov eax, 1
    mov ecx, r15d
    shl eax, cl
    or [rbx + Hy41Ctx.engram_active_mask], eax
.eg_open_nx:
    inc r15d
    jmp .eg_open_lp

.ok:
    xor eax, eax
    jmp .ret

.err_close_g:
    mov r14d, eax
    mov edi, ebp
    mov eax, HY41_SYS_close
    syscall
    mov eax, r14d
    jmp .err_stage
.err_open_st:
    mov eax, HY41_ERR_OPEN
    jmp .err_stage
.err_kfd_c1:
%ifndef GFX1151
    xor edi, edi
    call kfd_set_device
%endif
.err_kfd:
    mov eax, HY41_ERR_KFD
    jmp .err_stage
.err_geom:
    mov eax, HY41_ERR_GEOMETRY
    jmp .ret_err
.err_ws:
    mov eax, HY41_ERR_WS
    jmp .ret_err
.err_mmap:
    mov eax, HY41_ERR_MMAP
    jmp .ret_err
.err_stage:
    mov r14d, eax
    mov rdi, [rsp + 664]
    test rdi, rdi
    jz .ret_r14
    mov rsi, WL_STAGE_BYTES
    mov eax, HY41_SYS_munmap
    syscall
.ret_r14:
    mov eax, r14d
.ret_err:
.ret:
    add rsp, 728
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; void hy41_weights_unload(Hy41Ctx *ctx [rdi])
; ============================================================================
hy41_weights_unload:
    push rbx
    push r12
    mov rbx, rdi

    ; Close Engram tables
    xor r12d, r12d
.ce_lp:
    cmp r12d, 4
    jae .ce_done
    mov eax, 1
    mov ecx, r12d
    shl eax, cl
    test [rbx + Hy41Ctx.engram_active_mask], eax
    jz .ce_nx
    imul rax, r12, Hy41EngramTable_size
    lea rdi, [rbx + Hy41Ctx.engram_tables + rax]
    call hy41_engram_table_close
.ce_nx:
    inc r12d
    jmp .ce_lp
.ce_done:
    mov dword [rbx + Hy41Ctx.engram_active_mask], 0

    ; Destroy WsEngines
    cmp dword [rbx + Hy41Ctx.ws_active], 0
    je .no_ws0
    lea rdi, [rbx + Hy41Ctx.ws]
    call ws_destroy
    mov dword [rbx + Hy41Ctx.ws_active], 0
.no_ws0:
    cmp dword [rbx + Hy41Ctx.ws_c1_active], 0
    je .no_ws1
    lea rdi, [rbx + Hy41Ctx.ws_c1]
    call ws_destroy
    mov dword [rbx + Hy41Ctx.ws_c1_active], 0
.no_ws1:

    ; Close ws_fds
    xor r12d, r12d
.cfd_lp:
    cmp r12d, HY41_N_LAYERS
    jae .unmaps
    mov edi, [rbx + Hy41Ctx.ws_fds + r12*4]
    test edi, edi
    js .cfd_nx
    mov eax, HY41_SYS_close
    syscall
    mov dword [rbx + Hy41Ctx.ws_fds + r12*4], -1
.cfd_nx:
    inc r12d
    jmp .cfd_lp

.unmaps:
    %macro UNMAP_FLD 2
        mov rdi, [rbx + %1]
        test rdi, rdi
        jz %%sk
        mov rsi, [rbx + %2]
        mov eax, HY41_SYS_munmap
        syscall
        mov qword [rbx + %1], 0
    %%sk:
    %endmacro
    UNMAP_FLD Hy41Ctx.engram_lookup,  Hy41Ctx.engram_lookup_sz
    UNMAP_FLD Hy41Ctx.ws_meta,        Hy41Ctx.ws_meta_sz
    UNMAP_FLD Hy41Ctx.ws_c1_meta,     Hy41Ctx.ws_c1_meta_sz
    UNMAP_FLD Hy41Ctx.ws_recs,        Hy41Ctx.ws_recs_sz
    UNMAP_FLD Hy41Ctx.expert_grp_tbl, Hy41Ctx.expert_grp_sz
    UNMAP_FLD Hy41Ctx.idx,            Hy41Ctx.idx_sz

    pop r12
    pop rbx
    ret

; ============================================================================
; i32 hy41_weights_resolve_experts(Hy41Ctx *ctx [rdi], u32 layer [esi],
;                                  const u32 *eids [rdx], u32 n_uniq [ecx],
;                                  u64 *out_vas [r8])
; Maps (layer, eids[0..n_uniq-1]) -> WsEngine rec_ids, prefetches/waits/pins
; in chunks of 64 (WsEngine batch limit), writes GPU VAs into out_vas.
; ============================================================================
hy41_weights_resolve_experts:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 24                     ; [0]=out_vas, [8]=flags
    mov rbx, rdi                    ; ctx
    mov r12d, esi                   ; layer (1..41)
    mov r13, rdx                    ; eids
    mov r14d, ecx                   ; n_uniq
    mov [rsp + 0], r8               ; out_vas

    ; Select ws (Card 0 vs Card 1) and rec_id base
    lea rbp, [rbx + Hy41Ctx.ws]
    lea eax, [r12d - 1]
    cmp dword [rbx + Hy41Ctx.pp2], 0
    je .base_ok
    cmp r12d, [rbx + Hy41Ctx.split_layer]
    jb .base_ok
    lea rbp, [rbx + Hy41Ctx.ws_c1]
    mov eax, r12d
    sub eax, [rbx + Hy41Ctx.split_layer]
.base_ok:
    shl eax, 9                      ; base = rel_layer * 512

    ; Build ctx->moe_rec_ids[0..n_uniq-1]
    xor ecx, ecx
.mk_rec:
    cmp ecx, r14d
    jae .flags_go
    mov edx, [r13 + rcx*4]
    add edx, eax
    mov [rbx + Hy41Ctx.moe_rec_ids + rcx*4], edx
    inc ecx
    jmp .mk_rec

.flags_go:
    mov dword [rsp + 8], WS_FLAG_ALLOW_DIRECT_GTT
    cmp dword [rbx + Hy41Ctx.pp2], 0
    je .chk_lm_pf
    mov dword [rsp + 8], WS_FLAG_FORCE_VRAM
    jmp .chunk_go
.chk_lm_pf:
    ; Layer-Major discrete prefill promotes each layer's 512 experts into Pool A once
    ; so all subsequent chunks of the same layer run from 640 GB/s GDDR6 VRAM.
    cmp dword [rbx + Hy41Ctx.is_unified], 0
    jne .chunk_go
    cmp dword [rbx + Hy41Ctx.lm_prefill_active], 0
    je .chk_nopromote
    mov dword [rsp + 8], (WS_FLAG_ALLOW_DIRECT_GTT | WS_FLAG_FORCE_VRAM)
    jmp .chunk_go
.chk_nopromote:
    ; Single-chunk wide discrete prefill (n_uniq > 128) reads directly from GTT
    cmp r14d, 128
    jbe .chunk_go
    mov dword [rsp + 8], (WS_FLAG_ALLOW_DIRECT_GTT | WS_FLAG_NO_PROMOTE)

.chunk_go:
    ; Process in chunks of 64 (WsEngine safe batch size)
    xor r15d, r15d
.ch_lp:
    cmp r15d, r14d
    jae .ok
    mov r12d, r14d
    sub r12d, r15d
    cmp r12d, 64
    jbe .ch_cnt
    mov r12d, 64
.ch_cnt:
    mov rdi, rbp
    lea rsi, [rbx + Hy41Ctx.moe_rec_ids + r15*4]
    mov edx, r12d
    mov ecx, [rsp + 8]
    call ws_prefetch_batch
    test eax, eax
    js .err

    mov rdi, rbp
    lea rsi, [rbx + Hy41Ctx.moe_rec_ids + r15*4]
    mov edx, r12d
    mov ecx, [rsp + 8]
    mov r8, [rsp + 0]
    lea r8, [r8 + r15*8]
    call ws_wait_batch
    test eax, eax
    js .err

    add r15d, r12d
    jmp .ch_lp

.ok:
    xor eax, eax
    add rsp, 24
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.err:
    mov eax, HY41_ERR_WS
    add rsp, 24
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; void hy41_weights_unpin_experts(Hy41Ctx *ctx [rdi], u32 layer [esi],
;                                 const u32 *eids [rdx], u32 n_uniq [ecx])
; ============================================================================
hy41_weights_unpin_experts:
    push rbx
    push rbp
    push r12
    push r13
    mov rbx, rdi
    mov r12d, ecx                   ; n_uniq

    lea rbp, [rbx + Hy41Ctx.ws]
    lea eax, [esi - 1]
    cmp dword [rbx + Hy41Ctx.pp2], 0
    je .base_ok
    cmp esi, [rbx + Hy41Ctx.split_layer]
    jb .base_ok
    lea rbp, [rbx + Hy41Ctx.ws_c1]
    mov eax, esi
    sub eax, [rbx + Hy41Ctx.split_layer]
.base_ok:
    shl eax, 9

    xor ecx, ecx
.mk:
    cmp ecx, r12d
    jae .unp
    mov r8d, [rdx + rcx*4]
    add r8d, eax
    mov [rbx + Hy41Ctx.moe_rec_ids + rcx*4], r8d
    inc ecx
    jmp .mk

.unp:
    xor r13d, r13d
.ulp:
    cmp r13d, r12d
    jae .done
    mov edx, r12d
    sub edx, r13d
    cmp edx, 64
    jbe .u_call
    mov edx, 64
.u_call:
    mov rdi, rbp
    lea rsi, [rbx + Hy41Ctx.moe_rec_ids + r13*4]
    push rdx
    call ws_unpin_batch
    pop rdx
    add r13d, edx
    jmp .ulp

.done:
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; Internal: wl_upload_dfly(Hy41Ctx *ctx [rdi], void *stage [rsi]) -> i32
; Allocates GPU VRAM/GTT arena for DFly2.1 weights + decoded kv_b + F32 sinks
; and uploads all tensors from model-dfly.safetensors.
; ============================================================================
wl_upload_dfly:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 568                    ; [rsp+0..511]=path, [rsp+512]=cursor, [rsp+520]=stage, [rsp+528]=fd
    mov rbx, rdi                    ; ctx
    mov [rsp + 520], rsi            ; stage
    mov r12, [rbx + Hy41Ctx.idx]
    lea r13, [r12 + Hy41PackIndex.dfly]

    ; 1. Compute exact GPU arena bytes for all DFly globals + 5 layers + 5*kv_b_bf16 + F32 sinks
    xor r14d, r14d                  ; total bytes
    %macro DF_ADD_D 2
        lea rdi, [%1 + %2]
        call wl_size_dense
        add r14, rax
    %endmacro
    %macro DF_ADD_S 2
        lea rdi, [%1 + %2]
        call wl_size_stq
        add r14, rax
    %endmacro

    DF_ADD_D r13, Hy41DflyIndex.enorm
    DF_ADD_D r13, Hy41DflyIndex.hnorm
    DF_ADD_S r13, Hy41DflyIndex.eh_proj
    DF_ADD_D r13, Hy41DflyIndex.gate0
    DF_ADD_D r13, Hy41DflyIndex.gate1
    DF_ADD_D r13, Hy41DflyIndex.gate2
    DF_ADD_D r13, Hy41DflyIndex.lc_embed_norm
    DF_ADD_D r13, Hy41DflyIndex.lc_hidden_norm
    DF_ADD_S r13, Hy41DflyIndex.lc_gate
    DF_ADD_S r13, Hy41DflyIndex.lc_up
    DF_ADD_S r13, Hy41DflyIndex.lc_down
    DF_ADD_S r13, Hy41DflyIndex.lc_out
    DF_ADD_D r13, Hy41DflyIndex.lc_slot_scale
    add r14, 256                    ; lc_slot_scale_f32 [7]
    DF_ADD_D r13, Hy41DflyIndex.conf_w
    DF_ADD_D r13, Hy41DflyIndex.conf_b
    DF_ADD_D r13, Hy41DflyIndex.final_norm

    xor r15d, r15d                  ; li = 0..4
.df_sz_lp:
    cmp r15d, HY41_DFLY_LAYERS
    jae .df_alloc
    imul rax, r15, Hy41DflyLayer_size
    lea rbp, [r13 + Hy41DflyIndex.layers + rax]
    DF_ADD_D rbp, Hy41DflyLayer.input_norm
    DF_ADD_D rbp, Hy41DflyLayer.post_attn_norm
    DF_ADD_D rbp, Hy41DflyLayer.q_a_norm
    DF_ADD_D rbp, Hy41DflyLayer.kv_a_norm
    DF_ADD_D rbp, Hy41DflyLayer.post_proj_norm
    DF_ADD_D rbp, Hy41DflyLayer.sink_param
    add r14, 256                    ; sink_f32 [32]
    DF_ADD_D rbp, Hy41DflyLayer.kv_a_proj
    DF_ADD_S rbp, Hy41DflyLayer.q_a_proj
    DF_ADD_S rbp, Hy41DflyLayer.q_b_proj
    DF_ADD_S rbp, Hy41DflyLayer.kv_b_proj
    DF_ADD_S rbp, Hy41DflyLayer.linear_gate
    DF_ADD_S rbp, Hy41DflyLayer.o_proj
    DF_ADD_S rbp, Hy41DflyLayer.mlp_gate
    DF_ADD_S rbp, Hy41DflyLayer.mlp_up
    DF_ADD_S rbp, Hy41DflyLayer.mlp_down
    ; Decoded kv_b_bf16: 32 * 448 * 512 * 2 = 14,680,064 B
    add r14, ((32 * 448 * 512 * 2) + 255) & ~255
    inc r15d
    jmp .df_sz_lp

.df_alloc:
    add r14, 65535
    and r14, ~65535
    mov [rbx + Hy41Ctx.dfly_weights_bytes], r14
    mov rdi, r14
    mov esi, WL_KFD_VRAM_PUBLIC
    cmp dword [rbx + Hy41Ctx.is_unified], 0
    je .df_do_alloc
    mov esi, WL_KFD_GTT_NC
.df_do_alloc:
    call ws_alloc_contig
    test rax, rax
    jz .df_err_kfd
    mov [rbx + Hy41Ctx.dfly_weights_va], rax
    add [rbx + Hy41Ctx.total_gpu_bytes], r14
    mov [rsp + 512], rax            ; cursor

    ; Open model-dfly.safetensors
    lea rdi, [rsp]
    lea rsi, [r12 + Hy41PackIndex.pack_dir]
    lea rdx, [s_wl_dfly]
    mov ecx, -1
    xor r8d, r8d
    call wl_fmt_path
    lea rdi, [rsp]
    xor esi, esi
    xor edx, edx
    mov eax, HY41_SYS_open
    syscall
    test eax, eax
    js .df_err_io
    mov [rsp + 528], eax            ; fd

    %macro DF_UP_D 2
        mov edi, [rsp + 528]
        lea rsi, [%1 + %2]
        lea rdx, [rsp + 512]
        mov rcx, [rsp + 520]
        call wl_upload_dense
        test eax, eax
        js .df_err_close
    %endmacro
    %macro DF_UP_S 2
        mov edi, [rsp + 528]
        lea rsi, [%1 + %2]
        lea rdx, [rsp + 512]
        mov rcx, [rsp + 520]
        call wl_upload_stq
        test eax, eax
        js .df_err_close
    %endmacro

    DF_UP_D r13, Hy41DflyIndex.enorm
    DF_UP_D r13, Hy41DflyIndex.hnorm
    DF_UP_S r13, Hy41DflyIndex.eh_proj
    DF_UP_D r13, Hy41DflyIndex.gate0
    DF_UP_D r13, Hy41DflyIndex.gate1
    DF_UP_D r13, Hy41DflyIndex.gate2
    DF_UP_D r13, Hy41DflyIndex.lc_embed_norm
    DF_UP_D r13, Hy41DflyIndex.lc_hidden_norm
    DF_UP_S r13, Hy41DflyIndex.lc_gate
    DF_UP_S r13, Hy41DflyIndex.lc_up
    DF_UP_S r13, Hy41DflyIndex.lc_down
    DF_UP_S r13, Hy41DflyIndex.lc_out
    DF_UP_D r13, Hy41DflyIndex.lc_slot_scale
    ; Convert lc_slot_scale BF16[7] -> F32[7] at cursor
    mov rax, [rsp + 512]
    mov [r13 + Hy41DflyIndex.lc_slot_scale_f32], rax
    add qword [rsp + 512], 256
    mov rsi, [r13 + Hy41DflyIndex.lc_slot_scale + Hy41DenseRef.gpu_va]
    mov rdi, rax
    xor ecx, ecx
.ss_cv:
    cmp ecx, HY41_DFLY_DRAFT
    jae .ss_done
    movzx edx, word [rsi + rcx*2]
    shl edx, 16
    mov [rdi + rcx*4], edx
    inc ecx
    jmp .ss_cv
.ss_done:
    DF_UP_D r13, Hy41DflyIndex.conf_w
    DF_UP_D r13, Hy41DflyIndex.conf_b
    DF_UP_D r13, Hy41DflyIndex.final_norm

    xor r15d, r15d
.df_up_lp:
    cmp r15d, HY41_DFLY_LAYERS
    jae .df_close_ok
    imul rax, r15, Hy41DflyLayer_size
    lea rbp, [r13 + Hy41DflyIndex.layers + rax]
    DF_UP_D rbp, Hy41DflyLayer.input_norm
    DF_UP_D rbp, Hy41DflyLayer.post_attn_norm
    DF_UP_D rbp, Hy41DflyLayer.q_a_norm
    DF_UP_D rbp, Hy41DflyLayer.kv_a_norm
    DF_UP_D rbp, Hy41DflyLayer.post_proj_norm
    DF_UP_D rbp, Hy41DflyLayer.sink_param
    ; Convert sink_param BF16[32] -> F32[32] at cursor
    mov rax, [rsp + 512]
    mov [rbp + Hy41DflyLayer.sink_f32_va], rax
    add qword [rsp + 512], 256
    mov rsi, [rbp + Hy41DflyLayer.sink_param + Hy41DenseRef.gpu_va]
    mov rdi, rax
    xor ecx, ecx
.sk_cv:
    cmp ecx, HY41_SPARSE_HEADS
    jae .sk_done
    movzx edx, word [rsi + rcx*2]
    shl edx, 16
    mov [rdi + rcx*4], edx
    inc ecx
    jmp .sk_cv
.sk_done:
    DF_UP_D rbp, Hy41DflyLayer.kv_a_proj
    DF_UP_S rbp, Hy41DflyLayer.q_a_proj
    DF_UP_S rbp, Hy41DflyLayer.q_b_proj
    DF_UP_S rbp, Hy41DflyLayer.kv_b_proj
    DF_UP_S rbp, Hy41DflyLayer.linear_gate
    DF_UP_S rbp, Hy41DflyLayer.o_proj
    DF_UP_S rbp, Hy41DflyLayer.mlp_gate
    DF_UP_S rbp, Hy41DflyLayer.mlp_up
    DF_UP_S rbp, Hy41DflyLayer.mlp_down
    ; Reserve decoded kv_b_bf16 slot (32 * 448 * 512 * 2 = 14,680,064 B)
    mov rax, [rsp + 512]
    mov [rbp + Hy41DflyLayer.kv_b_bf16_va], rax
    add qword [rsp + 512], ((32 * 448 * 512 * 2) + 255) & ~255
    inc r15d
    jmp .df_up_lp

.df_close_ok:
    mov edi, [rsp + 528]
    mov eax, HY41_SYS_close
    syscall
    xor eax, eax
    add rsp, 568
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.df_err_close:
    mov edi, [rsp + 528]
    mov eax, HY41_SYS_close
    syscall
.df_err_io:
    mov eax, HY41_ERR_READ
    jmp .df_ret
.df_err_kfd:
    mov eax, HY41_ERR_KFD
.df_ret:
    add rsp, 568
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

section .note.GNU-stack noalloc noexec nowrite progbits
