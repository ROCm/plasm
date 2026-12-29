; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/qwen38_stq/qwen38_safetensors.asm
; Zero-Libc Multi-Shard Safetensors Indexer for Qwen3.8-Flash-Next-Sushi-STQ.
;
; Scans all *.safetensors files in a pack directory via getdents64 (no hardcoded
; shard filenames), reads config.json for expert_quant format (PAIR1 vs SPEC1),
; parses each safetensors header, ignores vision_tower/visual/__pad__ keys, and
; populates Q38PackIndex with every trunk, global, PLE, MTP-1, and routed expert
; tensor location + shapes + rates, then builds the 24,576-record WsRecDesc table.
;
; Supports BOTH:
;   - 2bpw: PAIR1 (g0..g3) routed experts + SPEC1-w15 n=80 trunk
;   - 2.75bpw / 4bpw: SPEC1-w15 (grouped or uniform) routed experts + SPEC1 n=80/96 trunk
;
; Exports (x86-64 System V ABI, zero libc):
;   q38_pack_scan_dir(idx, dir_path, out_descs, out_exp_meta, out_layer_shard_idx) -> i32
; ============================================================================

bits 64
default rel

%include "qwen38_consts.inc"

; ============================================================================
; Pack Index Structures (exported via qwen38_pack_idx.inc or inline)
; Let's put the exact Q38PackIndex layout in qwen38_pack.inc so weights_load
; shares the single definition
; ============================================================================
%include "qwen38_pack.inc"

section .rodata
s_ext_st:           db '.safetensors',0
s_cfg_json:         db '/config.json',0
s_pfx_lm:           db 'language_model.',0
s_pfx_model:        db 'model.',0
s_pfx_layers:       db 'layers.',0
s_pfx_mtp:          db 'mtp.',0
s_pfx_lm_head:      db 'lm_head.',0
s_pfx_embed:        db 'embed_tokens.',0
s_pfx_hcmix:        db 'hyper_connection_mixer.',0
s_pfx_attn_hc:      db 'attn_hyper_connection.',0
s_pfx_mlp_hc:       db 'mlp_hyper_connection.',0
s_pfx_lin_attn:     db 'linear_attn.',0
s_pfx_self_attn:    db 'self_attn.',0
s_pfx_mlp:          db 'mlp.',0
s_pfx_ple:          db 'ple.',0
s_pfx_sh_exp:       db 'shared_expert.',0
s_pfx_sw_mlp:       db 'switch_mlp.',0
s_pfx_indexer:      db 'indexer.',0

s_k_trellis:        db 'trellis',0
s_k_trellis_pm:     db 'trellis_pm',0
s_k_suh:            db 'suh',0
s_k_svh:            db 'svh',0
s_k_weight:         db 'weight',0
s_k_scales:         db 'scales',0
s_k_biases:         db 'biases',0
s_k_hc_norm:        db 'hc_norm.weight',0
s_k_blk_inj:        db 'block_inject_weight.weight',0
s_k_in_down:        db 'input_mix_weight_down.',0
s_k_in_up:          db 'input_mix_weight_up.',0
s_k_in_qkv:         db 'in_proj_qkv.',0
s_k_in_z:           db 'in_proj_z.',0
s_k_out_proj:       db 'out_proj.',0
s_k_in_a:           db 'in_proj_a.',0
s_k_in_b:           db 'in_proj_b.',0
s_k_a_log:          db 'A_log',0
s_k_dt_bias:        db 'dt_bias',0
s_k_conv1d:         db 'conv1d.weight',0
s_k_norm_w:         db 'norm.weight',0
s_k_q_proj:         db 'q_proj.',0
s_k_k_proj:         db 'k_proj.',0
s_k_v_proj:         db 'v_proj.',0
s_k_o_proj:         db 'o_proj.',0
s_k_q_norm:         db 'q_norm.weight',0
s_k_k_norm:         db 'k_norm.weight',0
s_k_idx_qk:         db 'index_qk_proj.',0
s_k_idx_qn:         db 'q_layernorm.weight',0
s_k_idx_kn:         db 'k_layernorm.weight',0
s_k_gate_w:         db 'gate.weight',0
s_k_sh_gate_w:      db 'shared_expert_gate.weight',0
s_k_gate_p:         db 'gate_proj.',0
s_k_up_p:           db 'up_proj.',0
s_k_dn_p:           db 'down_proj.',0
s_k_key_p:          db 'key_proj.',0
s_k_val_p:          db 'value_proj.',0
s_k_norm_conv:      db 'norm_conv.weight',0
s_k_norm_key:       db 'norm_key.weight',0
s_k_norm_query:     db 'norm_query.weight',0
s_k_ple_mult:       db 'ple_embedding.layer_multipliers',0
s_k_ple_offs:       db 'ple_embedding.ngram_heads_offsets',0
s_k_ple_voc:        db 'ple_embedding.ngram_heads_vocab_sizes',0
s_k_fc_emb:         db 'fc_embedding.',0
s_k_fc_hid:         db 'fc_hidden.',0
s_k_pre_emb:        db 'pre_fc_norm_embedding.weight',0
s_k_pre_hid:        db 'pre_fc_norm_hidden.weight',0

s_j_shape:          db 'shape',0
s_j_data_off:       db 'data_offsets',0
s_j_meta:           db '__metadata__',0
s_j_exp_quant:      db '"expert_quant"',0
s_j_spec1:          db 'spec1',0
s_j_pair1:          db 'pair1',0
s_j_w18:            db '"window": 18',0
s_j_w18_ns:         db '"window":18',0

section .text
global q38_pack_scan_dir

; ============================================================================
; Internal string & IO helpers
; ============================================================================
st_read_exact:
    push rbx
    push r12
    push r13
    mov ebx, edi
    mov r12, rsi
    mov r13, rdx
.lp:
    test r13, r13
    jz .ok
    mov eax, Q38_SYS_read
    mov edi, ebx
    mov rsi, r12
    mov rdx, r13
    syscall
    cmp rax, 0
    jg .adv
    je .err
    cmp rax, -Q38_EINTR
    je .lp
.err:
    mov eax, Q38_ERR_READ
    pop r13
    pop r12
    pop rbx
    ret
.adv:
    add r12, rax
    sub r13, rax
    jmp .lp
.ok:
    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret

; st_streq(s1 [rdi], len1 [rsi], zstr2 [rdx]) -> eax (1/0)
st_streq_z:
    xor r8d, r8d
.lp:
    mov al, [rdx + r8]
    test al, al
    jz .end_z
    cmp r8, rsi
    jae .no
    cmp [rdi + r8], al
    jne .no
    inc r8
    jmp .lp
.end_z:
    cmp r8, rsi
    jne .no
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; st_strip_pfx(s [rdi], len [rsi], zpfx [rdx], out_s [rcx], out_len [r8]) -> eax (1 if matched)
st_strip_pfx:
    xor r9d, r9d
.lp:
    mov al, [rdx + r9]
    test al, al
    jz .match
    cmp r9, rsi
    jae .no
    cmp [rdi + r9], al
    jne .no
    inc r9
    jmp .lp
.match:
    lea rax, [rdi + r9]
    mov [rcx], rax
    mov rax, rsi
    sub rax, r9
    mov [r8], rax
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; st_ends_with_st(zstr [rdi]) -> eax (1 if ends with ".safetensors")
st_ends_with_st:
    xor ecx, ecx
.len:
    cmp byte [rdi + rcx], 0
    je .got_len
    inc ecx
    jmp .len
.got_len:
    cmp ecx, 12
    jb .no
    sub ecx, 12
    lea rsi, [rdi + rcx]
    lea rdx, [s_ext_st]
    xor r8d, r8d
.cmp:
    cmp r8d, 12
    je .yes
    mov al, [rsi + r8]
    cmp al, [rdx + r8]
    jne .no
    inc r8d
    jmp .cmp
.yes:
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; st_contains_z(buf [rdi], len [rsi], needle [rdx]) -> eax (1/0)
st_contains_z:
    xor rcx, rcx
.nl:
    cmp byte [rdx + rcx], 0
    je .got_nl
    inc rcx
    jmp .nl
.got_nl:
    cmp rsi, rcx
    jb .no
    sub rsi, rcx
    xor r8d, r8d
.o:
    xor r9d, r9d
.i:
    cmp r9, rcx
    je .yes
    lea r10, [r8 + r9]
    mov al, [rdi + r10]
    cmp al, [rdx + r9]
    jne .nx
    inc r9
    jmp .i
.nx:
    inc r8
    cmp r8, rsi
    jbe .o
.no:
    xor eax, eax
    ret
.yes:
    mov eax, 1
    ret

; store_ref(dst_ref [rdi], shard_idx [esi], file_off [rdx], nbytes [rcx], meta [r8d])
store_ref:
    mov [rdi + Q38TensorRef.file_off], rdx
    mov [rdi + Q38TensorRef.nbytes], rcx
    mov [rdi + Q38TensorRef.shard_idx], esi
    mov [rdi + Q38TensorRef.meta], r8d
    ret

; store_q8_field(q8ref, suf, slen, shard, foff, nbytes, dim1)
store_q8_field:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                    ; Q38Q8Ref*
    mov r12, rsi                    ; suf
    mov r13, rdx                    ; slen
    mov r14d, ecx                   ; shard_idx
    mov r15, r8                     ; foff
    mov r10, r9                     ; nbytes
    mov r11d, [rsp + 48]            ; dim1 (cols of this tensor)

    push r10
    push r11
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_k_weight]
    call st_streq_z
    pop r11
    pop r10
    test eax, eax
    jnz .is_w

    push r10
    push r11
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_k_scales]
    call st_streq_z
    pop r11
    pop r10
    test eax, eax
    jnz .is_sc

    push r10
    push r11
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_k_biases]
    call st_streq_z
    pop r11
    pop r10
    test eax, eax
    jnz .is_bi
    jmp .done

.is_w:
    lea rdi, [rbx + Q38Q8Ref.w]
    mov esi, r14d
    mov rdx, r15
    mov rcx, r10
    mov r8d, r11d                   ; meta = wcols = K / 4
    call store_ref
    jmp .done
.is_sc:
    lea rdi, [rbx + Q38Q8Ref.sc]
    mov esi, r14d
    mov rdx, r15
    mov rcx, r10
    mov r8d, r11d                   ; meta = scols = K / gs
    call store_ref
    jmp .done
.is_bi:
    lea rdi, [rbx + Q38Q8Ref.bi]
    mov esi, r14d
    mov rdx, r15
    mov rcx, r10
    mov r8d, r11d
    call store_ref
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; store_stq_field(stqref, suf, slen, shard, foff, nbytes, last_dim)
store_stq_field:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov r14d, ecx
    mov r15, r8
    mov r10, r9
    mov r11d, [rsp + 48]            ; last_dim (n_rate for trellis)

    push r10
    push r11
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_k_trellis]
    call st_streq_z
    pop r11
    pop r10
    test eax, eax
    jnz .is_tr_pack

    push r10
    push r11
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_k_trellis_pm]
    call st_streq_z
    pop r11
    pop r10
    test eax, eax
    jnz .is_tr_pm

    push r10
    push r11
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_k_suh]
    call st_streq_z
    pop r11
    pop r10
    test eax, eax
    jnz .is_suh

    push r10
    push r11
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_k_svh]
    call st_streq_z
    pop r11
    pop r10
    test eax, eax
    jnz .is_svh
    jmp .done

.is_tr_pack:
    lea rdi, [rbx + Q38StqRef.trellis]
    mov esi, r14d
    mov rdx, r15
    mov rcx, r10
    mov r8d, r11d                   ; bits 0..15 = n_rate, bit 16 = 0 (pack)
    call store_ref
    jmp .done
.is_tr_pm:
    lea rdi, [rbx + Q38StqRef.trellis]
    mov esi, r14d
    mov rdx, r15
    mov rcx, r10
    mov r8d, r11d
    or r8d, 0x10000                 ; bit 16 = 1 (pair_major)
    call store_ref
    jmp .done
.is_suh:
    lea rdi, [rbx + Q38StqRef.suh]
    mov esi, r14d
    mov rdx, r15
    mov rcx, r10
    xor r8d, r8d
    call store_ref
    jmp .done
.is_svh:
    lea rdi, [rbx + Q38StqRef.svh]
    mov esi, r14d
    mov rdx, r15
    mov rcx, r10
    xor r8d, r8d
    call store_ref
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal: route_hc_field(hcref [rdi], suf [rsi], slen [rdx], shard [ecx], foff [r8], nbytes [r9], dim1 [stack+8])
; ============================================================================
route_hc_field:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32
    ; [rsp+0]=sub_ptr, [rsp+8]=sub_len, [rsp+16]=nbytes, [rsp+24]=dim1
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov r14d, ecx
    mov r15, r8
    mov [rsp + 16], r9
    mov eax, [rsp + 80]             ; caller arg7 (5*8 + 32 + 8 = 80)
    mov [rsp + 24], eax

    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_k_hc_norm]
    call st_streq_z
    test eax, eax
    jnz .is_norm

    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_k_blk_inj]
    call st_streq_z
    test eax, eax
    jnz .is_inj

    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_k_in_down]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .is_down

    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_k_in_up]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .is_up
    jmp .done

.is_norm:
    lea rdi, [rbx + Q38HcRef.norm]
    mov esi, r14d
    mov rdx, r15
    mov rcx, [rsp + 16]
    xor r8d, r8d
    call store_ref
    jmp .done
.is_inj:
    lea rdi, [rbx + Q38HcRef.inject]
    mov esi, r14d
    mov rdx, r15
    mov rcx, [rsp + 16]
    xor r8d, r8d
    call store_ref
    jmp .done
.is_down:
    lea rdi, [rbx + Q38HcRef.down]
    mov rsi, [rsp + 0]
    mov rdx, [rsp + 8]
    mov ecx, r14d
    mov r8, r15
    mov r9, [rsp + 16]
    mov eax, [rsp + 24]
    push rax
    call store_q8_field
    add rsp, 8
    jmp .done
.is_up:
    lea rdi, [rbx + Q38HcRef.up]
    mov rsi, [rsp + 0]
    mov rdx, [rsp + 8]
    mov ecx, r14d
    mov r8, r15
    mov r9, [rsp + 16]
    mov eax, [rsp + 24]
    push rax
    call store_q8_field
    add rsp, 8
.done:
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal: dispatch_tensor(idx [rdi], name [rsi], nlen [rdx], shard [ecx],
;                           foff [r8], nbytes [r9], shape_ptr [stack+8], ndim [stack+16])
; ============================================================================
dispatch_tensor:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 64
    ; [rsp+0]=cur_p, [rsp+8]=cur_len, [rsp+16]=foff, [rsp+24]=nbytes,
    ; [rsp+32]=shape_ptr, [rsp+40]=ndim, [rsp+48]=dim0, [rsp+52]=dim1, [rsp+56]=last_dim
    mov rbx, rdi                    ; idx
    mov r14d, ecx                   ; shard_idx
    mov [rsp + 16], r8
    mov [rsp + 24], r9
    mov rax, [rsp + 120]            ; shape_ptr (6*8 + 64 + 8 = 120)
    mov [rsp + 32], rax
    mov r10d, [rsp + 128]           ; ndim
    mov [rsp + 40], r10d
    xor r11d, r11d
    xor r12d, r12d
    xor r13d, r13d
    test r10d, r10d
    jz .dims_ok
    mov r11d, [rax + 0]             ; dim0
    cmp r10d, 2
    jb .d_last
    mov r12d, [rax + 4]             ; dim1
.d_last:
    mov ecx, r10d
    dec ecx
    mov r13d, [rax + rcx*4]         ; last_dim
.dims_ok:
    mov [rsp + 48], r11d
    mov [rsp + 52], r12d
    mov [rsp + 56], r13d

    ; Strip optional "language_model." prefix (skip vision_tower/visual/etc.)
    mov rdi, rsi
    mov rsi, rdx
    lea rdx, [s_pfx_lm]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jz .done                        ; skip non-language_model tensors

    ; Check "lm_head."
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_lm_head]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .do_lm_head

    ; Check "mtp."
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_mtp]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .do_mtp

    ; Check "model."
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_model]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jz .done

    ; --- Inside model.* ---
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_embed]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .do_embed

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_hcmix]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .do_final_mixer

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_layers]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jz .done

    ; Parse layer index L followed by '.'
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    xor eax, eax
    xor ecx, ecx
.lnum:
    cmp rcx, rsi
    jae .done
    movzx edx, byte [rdi + rcx]
    cmp dl, '.'
    je .lnum_dot
    sub edx, '0'
    cmp edx, 9
    ja .done
    imul eax, eax, 10
    add eax, edx
    inc ecx
    jmp .lnum
.lnum_dot:
    test ecx, ecx
    jz .done
    cmp eax, Q38_N_LAYERS
    jae .done
    mov r15d, eax                   ; r15d = layer L (0..47)
    inc ecx
    add rdi, rcx
    sub rsi, rcx
    mov [rsp + 0], rdi
    mov [rsp + 8], rsi

    ; Compute Q38LayerRef* in rbp = idx->layers + L * Q38LayerRef_size
    imul rax, r15, Q38LayerRef_size
    lea rbp, [rbx + Q38PackIndex.layers + rax]

    ; Dispatch inside model.layers.L.*
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_attn_hc]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .l_attn_hc

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_mlp_hc]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .l_mlp_hc

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_lin_attn]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .l_gdn

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_self_attn]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .l_attn

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_mlp]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .l_mlp

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_ple]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .l_ple
    jmp .done

.do_lm_head:
    lea rdi, [rbx + Q38PackIndex.lm_head]
    mov rsi, [rsp + 0]
    mov rdx, [rsp + 8]
    mov ecx, r14d
    mov r8, [rsp + 16]
    mov r9, [rsp + 24]
    mov eax, [rsp + 56]
    push rax
    call store_stq_field
    add rsp, 8
    jmp .done

.do_embed:
    lea rdi, [rbx + Q38PackIndex.embed]
    mov rsi, [rsp + 0]
    mov rdx, [rsp + 8]
    mov ecx, r14d
    mov r8, [rsp + 16]
    mov r9, [rsp + 24]
    mov eax, [rsp + 52]
    push rax
    call store_q8_field
    add rsp, 8
    jmp .done

.do_final_mixer:
    lea rdi, [rbx + Q38PackIndex.final_mixer]
    mov rsi, [rsp + 0]
    mov rdx, [rsp + 8]
    mov ecx, r14d
    mov r8, [rsp + 16]
    mov r9, [rsp + 24]
    mov eax, [rsp + 52]
    push rax
    call route_hc_field
    add rsp, 8
    jmp .done

.l_attn_hc:
    lea rdi, [rbp + Q38LayerRef.hc_attn]
    mov rsi, [rsp + 0]
    mov rdx, [rsp + 8]
    mov ecx, r14d
    mov r8, [rsp + 16]
    mov r9, [rsp + 24]
    mov eax, [rsp + 52]
    push rax
    call route_hc_field
    add rsp, 8
    jmp .done

.l_mlp_hc:
    lea rdi, [rbp + Q38LayerRef.hc_mlp]
    mov rsi, [rsp + 0]
    mov rdx, [rsp + 8]
    mov ecx, r14d
    mov r8, [rsp + 16]
    mov r9, [rsp + 24]
    mov eax, [rsp + 52]
    push rax
    call route_hc_field
    add rsp, 8
    jmp .done

; --- GDN layer weights ---
.l_gdn:
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_in_qkv]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .gdn_qkv

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_in_z]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .gdn_z

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_out_proj]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .gdn_out

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_in_a]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .gdn_a

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_in_b]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .gdn_b

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_conv1d]
    call st_streq_z
    test eax, eax
    jnz .gdn_conv

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_a_log]
    call st_streq_z
    test eax, eax
    jnz .gdn_alog

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_dt_bias]
    call st_streq_z
    test eax, eax
    jnz .gdn_dt

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_norm_w]
    call st_streq_z
    test eax, eax
    jnz .gdn_norm
    jmp .done

.gdn_qkv:
    lea rdi, [rbp + Q38LayerRef.lin0]
    jmp .l_stq_common
.gdn_z:
    lea rdi, [rbp + Q38LayerRef.lin1]
    jmp .l_stq_common
.gdn_out:
    lea rdi, [rbp + Q38LayerRef.lin2]
    jmp .l_stq_common
.gdn_a:
    lea rdi, [rbp + Q38LayerRef.gdn_a]
    jmp .l_q8_common
.gdn_b:
    lea rdi, [rbp + Q38LayerRef.gdn_b]
    jmp .l_q8_common
.gdn_conv:
    lea rdi, [rbp + Q38LayerRef.p0]
    jmp .l_ref_common
.gdn_alog:
    lea rdi, [rbp + Q38LayerRef.p1]
    jmp .l_ref_common
.gdn_dt:
    lea rdi, [rbp + Q38LayerRef.p2]
    jmp .l_ref_common
.gdn_norm:
    lea rdi, [rbp + Q38LayerRef.p3]
    jmp .l_ref_common

; --- Full Attention + QSA layer weights ---
.l_attn:
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_q_proj]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .att_q

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_k_proj]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .att_k

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_v_proj]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .att_v

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_o_proj]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .att_o

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_q_norm]
    call st_streq_z
    test eax, eax
    jnz .att_qn

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_k_norm]
    call st_streq_z
    test eax, eax
    jnz .att_kn

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_indexer]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jz .done

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_idx_qk]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .att_idx_qk

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_idx_qn]
    call st_streq_z
    test eax, eax
    jnz .att_idx_qn

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_idx_kn]
    call st_streq_z
    test eax, eax
    jnz .att_idx_kn
    jmp .done

.att_q:
    lea rdi, [rbp + Q38LayerRef.lin0]
    jmp .l_stq_common
.att_k:
    lea rdi, [rbp + Q38LayerRef.lin1]
    jmp .l_stq_common
.att_v:
    lea rdi, [rbp + Q38LayerRef.lin2]
    jmp .l_stq_common
.att_o:
    lea rdi, [rbp + Q38LayerRef.lin3]
    jmp .l_stq_common
.att_idx_qk:
    lea rdi, [rbp + Q38LayerRef.lin4]
    jmp .l_stq_common
.att_qn:
    lea rdi, [rbp + Q38LayerRef.p0]
    jmp .l_ref_common
.att_kn:
    lea rdi, [rbp + Q38LayerRef.p1]
    jmp .l_ref_common
.att_idx_qn:
    lea rdi, [rbp + Q38LayerRef.p2]
    jmp .l_ref_common
.att_idx_kn:
    lea rdi, [rbp + Q38LayerRef.p3]
    jmp .l_ref_common

; --- MoE layer weights ---
.l_mlp:
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_gate_w]
    call st_streq_z
    test eax, eax
    jnz .mlp_router

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_sh_gate_w]
    call st_streq_z
    test eax, eax
    jnz .mlp_sh_gate_w

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_sh_exp]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .mlp_sh_exp

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_sw_mlp]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .mlp_sw_exp
    jmp .done

.mlp_router:
    lea rdi, [rbp + Q38LayerRef.router_w]
    jmp .l_ref_common
.mlp_sh_gate_w:
    lea rdi, [rbp + Q38LayerRef.sh_gate_w]
    jmp .l_ref_common

.mlp_sh_exp:
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_gate_p]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .sh_g
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_up_p]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .sh_u
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_dn_p]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .sh_d
    jmp .done
.sh_g:
    lea rdi, [rbp + Q38LayerRef.sh_gate]
    jmp .l_stq_common
.sh_u:
    lea rdi, [rbp + Q38LayerRef.sh_up]
    jmp .l_stq_common
.sh_d:
    lea rdi, [rbp + Q38LayerRef.sh_down]
    jmp .l_stq_common

; Routed experts: switch_mlp.{gate,up,down}_proj.[g0..g3.]{trellis,trellis_pm,suh,svh}
.mlp_sw_exp:
    xor r12d, r12d                  ; proj = 0 (gate), 1 (up), 2 (down)
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_gate_p]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .sw_got_proj
    mov r12d, 1
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_up_p]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .sw_got_proj
    mov r12d, 2
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_dn_p]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jz .done

.sw_got_proj:
    ; Check optional "g<0..3>." prefix (absent -> uniform group g=0)
    xor r13d, r13d                  ; g = 0
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    cmp rsi, 3
    jb .sw_got_grp
    cmp byte [rdi + 0], 'g'
    jne .sw_got_grp
    cmp byte [rdi + 2], '.'
    jne .sw_got_grp
    movzx eax, byte [rdi + 1]
    sub eax, '0'
    cmp eax, Q38_MAX_EXP_GROUPS
    jae .done
    mov r13d, eax
    add rdi, 3
    sub rsi, 3
    mov [rsp + 0], rdi
    mov [rsp + 8], rsi

.sw_got_grp:
    ; Q38ExpGrpRef* = rbp->exp_grp + (r13 * 3 + r12) * Q38StqRef_size; also save cnt = dim0
    imul eax, r13d, 3
    add eax, r12d
    imul rax, rax, Q38StqRef_size
    lea rdi, [rbp + Q38LayerRef.exp_grp + rax]
    ; Save expert count dim0 in rbp->exp_grp_cnt[g]
    mov ecx, [rsp + 48]             ; dim0 = expert count in this group
    mov [rbp + Q38LayerRef.exp_grp_cnt + r13*4], ecx
    jmp .l_stq_common

; --- PLE (Layer 1) ---
.l_ple:
    lea rbp, [rbx + Q38PackIndex.ple]
    mov dword [rbp + Q38PleRef.present], 1

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_key_p]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .ple_key

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_val_p]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .ple_val

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_conv1d]
    call st_streq_z
    test eax, eax
    jnz .ple_conv

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_norm_conv]
    call st_streq_z
    test eax, eax
    jnz .ple_nc

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_norm_key]
    call st_streq_z
    test eax, eax
    jnz .ple_nk

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_norm_query]
    call st_streq_z
    test eax, eax
    jnz .ple_nq

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_ple_mult]
    call st_streq_z
    test eax, eax
    jnz .ple_mult

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_ple_offs]
    call st_streq_z
    test eax, eax
    jnz .ple_offs

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_ple_voc]
    call st_streq_z
    test eax, eax
    jnz .ple_voc
    jmp .done

.ple_key:
    lea rdi, [rbp + Q38PleRef.key_proj]
    jmp .l_q8_common
.ple_val:
    lea rdi, [rbp + Q38PleRef.val_proj]
    jmp .l_q8_common
.ple_conv:
    lea rdi, [rbp + Q38PleRef.conv_w]
    jmp .l_ref_common
.ple_nc:
    lea rdi, [rbp + Q38PleRef.norm_conv]
    jmp .l_ref_common
.ple_nk:
    lea rdi, [rbp + Q38PleRef.norm_key]
    jmp .l_ref_common
.ple_nq:
    lea rdi, [rbp + Q38PleRef.norm_query]
    jmp .l_ref_common
.ple_mult:
    lea rdi, [rbp + Q38PleRef.layer_mult]
    jmp .l_ref_common
.ple_offs:
    lea rdi, [rbp + Q38PleRef.head_offs]
    jmp .l_ref_common
.ple_voc:
    lea rdi, [rbp + Q38PleRef.head_voc]
    jmp .l_ref_common

; --- MTP-1 (language_model.mtp.*) ---
.do_mtp:
    lea rbp, [rbx + Q38PackIndex.mtp]
    mov dword [rbp + Q38MtpRef.present], 1

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_pre_emb]
    call st_streq_z
    test eax, eax
    jnz .mtp_pne

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_pre_hid]
    call st_streq_z
    test eax, eax
    jnz .mtp_pnh

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_fc_emb]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .mtp_fce

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_fc_hid]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .mtp_fch

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_hcmix]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .mtp_mix

    ; Check "layers.0."
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_layers]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jz .done
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    cmp rsi, 2
    jb .done
    cmp byte [rdi + 0], '0'
    jne .done
    cmp byte [rdi + 1], '.'
    jne .done
    add rdi, 2
    sub rsi, 2
    mov [rsp + 0], rdi
    mov [rsp + 8], rsi

    lea rdx, [s_pfx_attn_hc]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .mtp_ahc

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_mlp_hc]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .mtp_mhc

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_self_attn]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .mtp_attn

    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_mlp]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .mtp_mlp
    jmp .done

.mtp_pne:
    lea rdi, [rbp + Q38MtpRef.pre_norm_emb]
    jmp .l_ref_common
.mtp_pnh:
    lea rdi, [rbp + Q38MtpRef.pre_norm_hid]
    jmp .l_ref_common
.mtp_fce:
    lea rdi, [rbp + Q38MtpRef.fc_emb]
    jmp .l_q8_common
.mtp_fch:
    lea rdi, [rbp + Q38MtpRef.fc_hid]
    jmp .l_q8_common
.mtp_mix:
    lea rdi, [rbp + Q38MtpRef.mixer]
    jmp .l_hc_common
.mtp_ahc:
    lea rdi, [rbp + Q38MtpRef.hc_attn]
    jmp .l_hc_common
.mtp_mhc:
    lea rdi, [rbp + Q38MtpRef.hc_mlp]
    jmp .l_hc_common

.mtp_attn:
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_q_proj]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .ma_q
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_k_proj]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .ma_k
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_v_proj]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .ma_v
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_o_proj]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .ma_o
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_q_norm]
    call st_streq_z
    test eax, eax
    jnz .ma_qn
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_k_norm]
    call st_streq_z
    test eax, eax
    jnz .ma_kn
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_indexer]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jz .done
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_idx_qk]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .ma_iqk
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_idx_qn]
    call st_streq_z
    test eax, eax
    jnz .ma_iqn
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_idx_kn]
    call st_streq_z
    test eax, eax
    jnz .ma_ikn
    jmp .done

.ma_q:
    lea rdi, [rbp + Q38MtpRef.q_proj]
    jmp .l_q8_common
.ma_k:
    lea rdi, [rbp + Q38MtpRef.k_proj]
    jmp .l_q8_common
.ma_v:
    lea rdi, [rbp + Q38MtpRef.v_proj]
    jmp .l_q8_common
.ma_o:
    lea rdi, [rbp + Q38MtpRef.o_proj]
    jmp .l_q8_common
.ma_iqk:
    lea rdi, [rbp + Q38MtpRef.idx_qk]
    jmp .l_q8_common
.ma_qn:
    lea rdi, [rbp + Q38MtpRef.q_norm]
    jmp .l_ref_common
.ma_kn:
    lea rdi, [rbp + Q38MtpRef.k_norm]
    jmp .l_ref_common
.ma_iqn:
    lea rdi, [rbp + Q38MtpRef.idx_q_norm]
    jmp .l_ref_common
.ma_ikn:
    lea rdi, [rbp + Q38MtpRef.idx_k_norm]
    jmp .l_ref_common

.mtp_mlp:
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_gate_w]
    call st_streq_z
    test eax, eax
    jnz .mm_router
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_sh_gate_w]
    call st_streq_z
    test eax, eax
    jnz .mm_shgw
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_sh_exp]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .mm_shexp
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_pfx_sw_mlp]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .mm_sw
    jmp .done

.mm_router:
    lea rdi, [rbp + Q38MtpRef.router_w]
    jmp .l_ref_common
.mm_shgw:
    lea rdi, [rbp + Q38MtpRef.sh_gate_w]
    jmp .l_ref_common
.mm_shexp:
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_gate_p]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .mms_g
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_up_p]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .mms_u
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_dn_p]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .mms_d
    jmp .done
.mms_g:
    lea rdi, [rbp + Q38MtpRef.sh_gate]
    jmp .l_q8_common
.mms_u:
    lea rdi, [rbp + Q38MtpRef.sh_up]
    jmp .l_q8_common
.mms_d:
    lea rdi, [rbp + Q38MtpRef.sh_down]
    jmp .l_q8_common

.mm_sw:
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_gate_p]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .mmw_g
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_up_p]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .mmw_u
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    lea rdx, [s_k_dn_p]
    lea rcx, [rsp + 0]
    lea r8, [rsp + 8]
    call st_strip_pfx
    test eax, eax
    jnz .mmw_d
    jmp .done
.mmw_g:
    lea rdi, [rbp + Q38MtpRef.exp_gate]
    jmp .l_stq_common
.mmw_u:
    lea rdi, [rbp + Q38MtpRef.exp_up]
    jmp .l_stq_common
.mmw_d:
    lea rdi, [rbp + Q38MtpRef.exp_down]
    jmp .l_stq_common

; Common store trampolines
.l_hc_common:
    mov rsi, [rsp + 0]
    mov rdx, [rsp + 8]
    mov ecx, r14d
    mov r8, [rsp + 16]
    mov r9, [rsp + 24]
    mov eax, [rsp + 52]
    push rax
    call route_hc_field
    add rsp, 8
    jmp .done

.l_stq_common:
    mov rsi, [rsp + 0]
    mov rdx, [rsp + 8]
    mov ecx, r14d
    mov r8, [rsp + 16]
    mov r9, [rsp + 24]
    mov eax, [rsp + 56]
    push rax
    call store_stq_field
    add rsp, 8
    jmp .done

.l_q8_common:
    mov rsi, [rsp + 0]
    mov rdx, [rsp + 8]
    mov ecx, r14d
    mov r8, [rsp + 16]
    mov r9, [rsp + 24]
    mov eax, [rsp + 52]
    push rax
    call store_q8_field
    add rsp, 8
    jmp .done

.l_ref_common:
    mov esi, r14d
    mov rdx, [rsp + 16]
    mov rcx, [rsp + 24]
    mov r8d, [rsp + 56]
    call store_ref

.done:
    add rsp, 64
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; Internal: parse_safetensors_file(idx [rdi], shard_idx [esi], path [rdx]) -> i32
; Reads 8B header length + JSON header and dispatches every tensor entry.
; ============================================================================
parse_safetensors_file:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 128
    ; [rsp+0]=fd(4), [rsp+4]=shard_idx(4), [rsp+8]=hdr_len(8), [rsp+16]=hdr_buf(8),
    ; [rsp+24]=hdr_mmap_sz(8), [rsp+32]=data_base(8), [rsp+40]=shape[8](32), [rsp+72]=ndim(4),
    ; [rsp+80]=off0(8), [rsp+88]=off1(8), [rsp+96]=key_ptr(8), [rsp+104]=key_len(8)

    mov rbx, rdi                    ; idx
    mov [rsp + 4], esi              ; shard_idx

    mov eax, Q38_SYS_open
    mov rdi, rdx
    xor esi, esi
    xor edx, edx
    syscall
    test rax, rax
    js .err_open
    mov [rsp + 0], eax

    ; Read 8-byte header length
    mov edi, eax
    lea rsi, [rsp + 8]
    mov edx, 8
    call st_read_exact
    test eax, eax
    js .close_err

    mov r12, [rsp + 8]              ; hdr_len
    cmp r12, 2
    jb .close_parse
    cmp r12, (64 * 1024 * 1024)
    ja .close_parse

    lea rax, [r12 + 8]
    mov [rsp + 32], rax             ; data_base

    ; mmap header buffer
    lea rsi, [r12 + 4096]
    and rsi, ~4095
    mov [rsp + 24], rsi
    xor edi, edi
    mov edx, Q38_PROT_READ | Q38_PROT_WRITE
    mov r10d, Q38_MAP_PRIVATE | Q38_MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, Q38_SYS_mmap
    syscall
    cmp rax, -4095
    jae .close_err
    mov [rsp + 16], rax

    ; Read JSON header bytes
    mov edi, [rsp + 0]
    mov rsi, rax
    mov rdx, r12
    call st_read_exact
    test eax, eax
    js .unmap_err

    ; Close fd right away (keeps fd count tiny while scanning 202 shards)
    mov edi, [rsp + 0]
    mov eax, Q38_SYS_close
    syscall
    mov dword [rsp + 0], -1

    ; Walk top-level JSON object: { "key": { ... }, ... }
    mov r13, [rsp + 16]             ; p
    lea r14, [r13 + r12]            ; end
    ; Find opening '{'
.find_open:
    cmp r13, r14
    jae .parse_ok
    cmp byte [r13], '{'
    je .after_open
    inc r13
    jmp .find_open
.after_open:
    inc r13

.entry_lp:
    ; Skip whitespace and commas until '"' or '}'
.skip_ws1:
    cmp r13, r14
    jae .parse_ok
    movzx eax, byte [r13]
    cmp al, '}'
    je .parse_ok
    cmp al, '"'
    je .got_key
    inc r13
    jmp .skip_ws1

.got_key:
    inc r13
    mov [rsp + 96], r13             ; key_ptr
    xor r15d, r15d                  ; key_len
.scan_key:
    cmp r13, r14
    jae .parse_ok
    movzx eax, byte [r13]
    cmp al, '"'
    je .end_key
    cmp al, '\'
    jne .sk_nx
    inc r13
    inc r15
.sk_nx:
    inc r13
    inc r15
    jmp .scan_key
.end_key:
    inc r13                         ; skip closing '"'
    mov [rsp + 104], r15            ; key_len

    ; Find '{' of tensor value object
.find_val:
    cmp r13, r14
    jae .parse_ok
    cmp byte [r13], '{'
    je .in_val
    inc r13
    jmp .find_val
.in_val:
    inc r13

    ; Parse inner object fields until matching '}' (tracking brace depth for __metadata__)
    mov dword [rsp + 72], 0         ; ndim = 0
    mov qword [rsp + 80], 0         ; off0 = 0
    mov qword [rsp + 88], 0         ; off1 = 0
    mov ebp, 1                      ; brace depth = 1

.val_lp:
    cmp r13, r14
    jae .parse_ok
    movzx eax, byte [r13]
    cmp al, '}'
    je .val_close
    cmp al, '{'
    je .val_open
    cmp al, '"'
    je .val_str
    inc r13
    jmp .val_lp

.val_open:
    inc ebp
    inc r13
    jmp .val_lp
.val_close:
    dec ebp
    inc r13
    test ebp, ebp
    jnz .val_lp

    ; Check if key == "__metadata__"
    mov rdi, [rsp + 96]
    mov rsi, [rsp + 104]
    lea rdx, [s_j_meta]
    call st_streq_z
    test eax, eax
    jnz .entry_lp

    ; Dispatch this tensor
    mov rdi, rbx
    mov rsi, [rsp + 96]
    mov rdx, [rsp + 104]
    mov ecx, [rsp + 4]              ; shard_idx
    mov r8, [rsp + 80]              ; off0
    mov r9, [rsp + 88]              ; off1
    sub r9, r8                      ; nbytes = off1 - off0
    add r8, [rsp + 32]              ; file_off = data_base + off0
    mov eax, [rsp + 72]             ; ndim
    push rax
    lea rax, [rsp + 48]             ; &shape[0] (shifted +8 by push)
    push rax
    call dispatch_tensor
    add rsp, 16
    jmp .entry_lp

.val_str:
    ; Only inspect field names at depth == 1
    inc r13
    mov r8, r13                     ; fptr
    xor r9d, r9d                    ; flen
.vs_scan:
    cmp r13, r14
    jae .parse_ok
    movzx eax, byte [r13]
    cmp al, '"'
    je .vs_end
    cmp al, '\'
    jne .vs_nx
    inc r13
    inc r9
.vs_nx:
    inc r13
    inc r9
    jmp .vs_scan
.vs_end:
    inc r13
    cmp ebp, 1
    jne .val_lp

    ; Check if next non-ws is ':'
.vs_col:
    cmp r13, r14
    jae .parse_ok
    movzx eax, byte [r13]
    cmp al, ' '
    je .vs_cadv
    cmp al, 9
    je .vs_cadv
    cmp al, 10
    je .vs_cadv
    cmp al, 13
    je .vs_cadv
    cmp al, ':'
    jne .val_lp
    inc r13
    jmp .vs_chk
.vs_cadv:
    inc r13
    jmp .vs_col

.vs_chk:
    push r8
    push r9
    mov rdi, r8
    mov rsi, r9
    lea rdx, [s_j_shape]
    call st_streq_z
    pop r9
    pop r8
    test eax, eax
    jnz .parse_shape

    mov rdi, r8
    mov rsi, r9
    lea rdx, [s_j_data_off]
    call st_streq_z
    test eax, eax
    jnz .parse_doff
    jmp .val_lp

.parse_shape:
    ; Find '['
.ps_open:
    cmp r13, r14
    jae .parse_ok
    cmp byte [r13], '['
    je .ps_in
    inc r13
    jmp .ps_open
.ps_in:
    inc r13
    xor r10d, r10d                  ; ndim
.ps_lp:
    cmp r13, r14
    jae .parse_ok
    movzx eax, byte [r13]
    cmp al, ']'
    je .ps_done
    cmp al, '0'
    jb .ps_adv
    cmp al, '9'
    ja .ps_adv
    xor r11d, r11d
.ps_dig:
    cmp r13, r14
    jae .ps_store
    movzx eax, byte [r13]
    sub eax, '0'
    cmp eax, 9
    ja .ps_store
    imul r11d, r11d, 10
    add r11d, eax
    inc r13
    jmp .ps_dig
.ps_store:
    cmp r10d, 8
    jae .ps_lp
    mov [rsp + 40 + r10*4], r11d
    inc r10d
    jmp .ps_lp
.ps_adv:
    inc r13
    jmp .ps_lp
.ps_done:
    inc r13
    mov [rsp + 72], r10d
    jmp .val_lp

.parse_doff:
    ; Parse [off0, off1]
.pd_open:
    cmp r13, r14
    jae .parse_ok
    cmp byte [r13], '['
    je .pd_in
    inc r13
    jmp .pd_open
.pd_in:
    inc r13
    xor r10d, r10d                  ; idx = 0..1
.pd_lp:
    cmp r13, r14
    jae .parse_ok
    movzx eax, byte [r13]
    cmp al, ']'
    je .pd_done
    cmp al, '0'
    jb .pd_adv
    cmp al, '9'
    ja .pd_adv
    xor r11, r11
.pd_dig:
    cmp r13, r14
    jae .pd_store
    movzx eax, byte [r13]
    sub eax, '0'
    cmp eax, 9
    ja .pd_store
    imul r11, r11, 10
    add r11, rax
    inc r13
    jmp .pd_dig
.pd_store:
    cmp r10d, 2
    jae .pd_lp
    mov [rsp + 80 + r10*8], r11
    inc r10d
    jmp .pd_lp
.pd_adv:
    inc r13
    jmp .pd_lp
.pd_done:
    inc r13
    jmp .val_lp

.parse_ok:
    mov rdi, [rsp + 16]
    mov rsi, [rsp + 24]
    mov eax, Q38_SYS_munmap
    syscall
    xor eax, eax
    jmp .ret

.unmap_err:
    mov rdi, [rsp + 16]
    mov rsi, [rsp + 24]
    mov eax, Q38_SYS_munmap
    syscall
.close_err:
    mov eax, Q38_ERR_READ
    jmp .do_close
.close_parse:
    mov eax, Q38_ERR_PARSE
.do_close:
    push rax
    mov edi, [rsp + 8]
    test edi, edi
    js .no_cl
    mov eax, Q38_SYS_close
    syscall
.no_cl:
    pop rax
    jmp .ret
.err_open:
    mov eax, Q38_ERR_OPEN
.ret:
    add rsp, 128
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; q38_pack_scan_dir(idx [rdi], dir_path [rsi], out_descs [rdx], out_exp_meta [rcx], out_layer_shards [r8]) -> i32
; ============================================================================
q38_pack_scan_dir:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 8760
    ; [rsp+0]    dir_path (8)
    ; [rsp+8]    out_descs (8)
    ; [rsp+16]   out_exp_meta (8)
    ; [rsp+24]   out_layer_shards (8)
    ; [rsp+32]   dir_fd (4)
    ; [rsp+36]   dir_len (4)
    ; [rsp+40]   path_buf (512)
    ; [rsp+552]  dent_buf (8192)
    mov rbx, rdi                    ; idx
    mov [rsp + 0], rsi
    mov [rsp + 8], rdx
    mov [rsp + 16], rcx
    mov [rsp + 24], r8

    ; Zero Q38PackIndex and set all shard_idx fields to 0xFFFFFFFF via zero-init + explicit present=0
    mov rdi, rbx
    xor eax, eax
    mov rcx, Q38PackIndex_size
    rep stosb
    mov dword [rbx + Q38PackIndex.exp_fmt], Q38_FMT_PAIR1

    ; Measure dir_path length
    mov rdi, [rsp + 0]
    xor ecx, ecx
.dlen:
    cmp byte [rdi + rcx], 0
    je .got_dlen
    inc ecx
    jmp .dlen
.got_dlen:
    cmp ecx, 380
    jae .err_open
    mov [rsp + 36], ecx

    ; Optional: sniff config.json for expert_quant format ("spec1" vs "pair1") and window=18
    lea rdi, [rsp + 40]
    mov rsi, [rsp + 0]
    mov ecx, [rsp + 36]
    rep movsb
    lea rsi, [s_cfg_json]
.cp_cfg:
    lodsb
    stosb
    test al, al
    jnz .cp_cfg
    mov eax, Q38_SYS_open
    lea rdi, [rsp + 40]
    xor esi, esi
    xor edx, edx
    syscall
    test rax, rax
    js .after_cfg
    mov r12d, eax
    mov eax, Q38_SYS_read
    mov edi, r12d
    lea rsi, [rsp + 552]
    mov edx, 8191
    syscall
    mov r13, rax
    mov eax, Q38_SYS_close
    mov edi, r12d
    syscall
    cmp r13, 16
    jl .after_cfg
    mov byte [rsp + 552 + r13], 0
    ; Look for "expert_quant" block
    lea rdi, [rsp + 552]
    mov rsi, r13
    lea rdx, [s_j_spec1]
    call st_contains_z
    test eax, eax
    jz .chk_w18
    ; Check if "pair1" is ALSO absent -> SPEC1 routed experts
    lea rdi, [rsp + 552]
    mov rsi, r13
    lea rdx, [s_j_pair1]
    call st_contains_z
    test eax, eax
    jnz .chk_w18
    mov dword [rbx + Q38PackIndex.exp_fmt], Q38_FMT_SPEC1
.chk_w18:
    lea rdi, [rsp + 552]
    mov rsi, r13
    lea rdx, [s_j_w18]
    call st_contains_z
    test eax, eax
    jnz .set_w18
    lea rdi, [rsp + 552]
    mov rsi, r13
    lea rdx, [s_j_w18_ns]
    call st_contains_z
    test eax, eax
    jz .after_cfg
.set_w18:
    mov dword [rbx + Q38PackIndex.exp_win_flags], 2 ; bits 2:1 = 1 (w18)
.after_cfg:

    ; Open pack_dir for getdents64
    mov eax, Q38_SYS_open
    mov rdi, [rsp + 0]
    mov esi, Q38_O_RDONLY | Q38_O_DIRECTORY
    xor edx, edx
    syscall
    test rax, rax
    js .err_open
    mov [rsp + 32], eax

.dent_read:
    mov eax, Q38_SYS_getdents64
    mov edi, [rsp + 32]
    lea rsi, [rsp + 552]
    mov edx, 8192
    syscall
    test rax, rax
    js .close_dir_err
    jz .dent_done
    mov r12, rax                    ; nread
    xor r13d, r13d                  ; pos = 0

.dent_lp:
    cmp r13, r12
    jae .dent_read
    lea r14, [rsp + 552 + r13]      ; linux_dirent64*
    movzx r15d, word [r14 + 16]     ; d_reclen
    lea rdi, [r14 + 19]             ; d_name
    call st_ends_with_st
    test eax, eax
    jz .dent_nx

    ; Append shard path into idx->shard_paths[n_shards]
    mov eax, [rbx + Q38PackIndex.n_shards]
    cmp eax, Q38_MAX_SHARDS
    jae .dent_nx
    mov ebp, eax                    ; shard_idx
    inc dword [rbx + Q38PackIndex.n_shards]

    imul rax, rbp, Q38_SHARD_PATH_MAX
    lea rdi, [rbx + Q38PackIndex.shard_paths + rax]
    push rdi
    mov rsi, [rsp + 8]              ; dir_path (+8 for push)
    mov ecx, [rsp + 44]             ; dir_len (+8 for push)
    rep movsb
    mov byte [rdi], '/'
    inc rdi
    lea rsi, [r14 + 19]             ; d_name
.cp_nm:
    lodsb
    stosb
    test al, al
    jnz .cp_nm
    pop rdx                         ; full path

    mov rdi, rbx
    mov esi, ebp
    call parse_safetensors_file
    test eax, eax
    js .close_dir_err

.dent_nx:
    add r13, r15
    jmp .dent_lp

.dent_done:
    mov eax, Q38_SYS_close
    mov edi, [rsp + 32]
    syscall

    ; Finalize routed experts -> build 24,576 WsRecDesc + Q38ExpMeta + layer_shards[48]
    ; For each layer L in 0..47:
    xor r12d, r12d                  ; L = 0..47
    xor r15, r15                    ; max_slot_bytes = 0
    xor ebp, ebp                    ; total_exp_bytes_lo -> store in idx
    mov qword [rbx + Q38PackIndex.total_exp_bytes], 0
.fin_layer:
    cmp r12d, Q38_N_LAYERS
    jae .fin_done

    imul rax, r12, Q38LayerRef_size
    lea r13, [rbx + Q38PackIndex.layers + rax] ; Q38LayerRef*
    ; Record this layer's routed expert shard index from g0 gate trellis
    mov eax, [r13 + Q38LayerRef.exp_grp + Q38StqRef.trellis + Q38TensorRef.shard_idx]
    mov rdx, [rsp + 24]             ; out_layer_shards
    mov [rdx + r12*4], eax

    ; Walk groups g = 0..3 -> experts e_cursor = 0..511
    xor r14d, r14d                  ; e_cursor = 0
    xor r8d, r8d                    ; g = 0
.fin_grp:
    cmp r8d, Q38_MAX_EXP_GROUPS
    jae .fin_chk_e
    mov r9d, [r13 + Q38LayerRef.exp_grp_cnt + r8*4]
    test r9d, r9d
    jz .fin_grp_nx

    ; Pointers to group g's gate(0), up(1), dn(2) Q38StqRef
    imul eax, r8d, 3
    imul rax, rax, Q38StqRef_size
    lea r10, [r13 + Q38LayerRef.exp_grp + rax] ; gate
    ; Extract rates & per-expert byte lengths:
    ;   gate_bytes = gate.nbytes / cnt, up_bytes = up.nbytes / cnt, dn_bytes = dn.nbytes / cnt
    mov rcx, r9                     ; cnt
    mov rax, [r10 + 0*Q38StqRef_size + Q38StqRef.trellis + Q38TensorRef.nbytes]
    xor edx, edx
    div rcx
    mov [rsp + 40], rax             ; g_ebytes
    mov rax, [r10 + 1*Q38StqRef_size + Q38StqRef.trellis + Q38TensorRef.nbytes]
    xor edx, edx
    div rcx
    mov [rsp + 48], rax             ; u_ebytes
    mov rax, [r10 + 2*Q38StqRef_size + Q38StqRef.trellis + Q38TensorRef.nbytes]
    xor edx, edx
    div rcx
    mov [rsp + 56], rax             ; d_ebytes

    ; Compute 256-aligned intra-slot dst offsets: g=0, u=align256(g_eb), d=align256(u+u_eb), tot=align256(d+d_eb)
    mov rax, [rsp + 40]
    add rax, 255
    and rax, ~255
    mov [rsp + 64], rax             ; u_dst_off
    add rax, [rsp + 48]
    add rax, 255
    and rax, ~255
    mov [rsp + 72], rax             ; d_dst_off
    add rax, [rsp + 56]
    add rax, 4095
    and rax, ~4095
    cmp rax, r15
    jbe .no_new_max
    mov r15, rax
.no_new_max:

    ; Rates & flags (meta bits 0..15 = n_rate, bit 16 = pair_major)
    mov eax, [r10 + 0*Q38StqRef_size + Q38StqRef.trellis + Q38TensorRef.meta]
    mov [rsp + 80], eax             ; g_meta
    mov eax, [r10 + 1*Q38StqRef_size + Q38StqRef.trellis + Q38TensorRef.meta]
    mov [rsp + 84], eax             ; u_meta
    mov eax, [r10 + 2*Q38StqRef_size + Q38StqRef.trellis + Q38TensorRef.meta]
    mov [rsp + 88], eax             ; d_meta

    ; Base file offsets of gate/up/dn in layer shard
    mov rax, [r10 + 0*Q38StqRef_size + Q38StqRef.trellis + Q38TensorRef.file_off]
    mov [rsp + 96], rax
    mov rax, [r10 + 1*Q38StqRef_size + Q38StqRef.trellis + Q38TensorRef.file_off]
    mov [rsp + 104], rax
    mov rax, [r10 + 2*Q38StqRef_size + Q38StqRef.trellis + Q38TensorRef.file_off]
    mov [rsp + 112], rax

    ; Fill records for local expert idx k = 0..cnt-1
    xor r11d, r11d
.fin_exp:
    cmp r11d, r9d
    jae .fin_grp_nx
    cmp r14d, Q38_N_EXPERTS
    jae .fin_grp_nx

    ; rec_id = L * 512 + e_cursor
    mov eax, r12d
    shl eax, 9
    add eax, r14d
    mov rdi, rax

    ; Populate WsRecDesc[rec_id] (64 B)
    shl rax, 6
    add rax, [rsp + 8]              ; out_descs
    mov rcx, [rsp + 40]
    imul rcx, r11
    add rcx, [rsp + 96]
    mov [rax + WsRecDesc.seg_off + 0], rcx
    mov rcx, [rsp + 48]
    imul rcx, r11
    add rcx, [rsp + 104]
    mov [rax + WsRecDesc.seg_off + 8], rcx
    mov rcx, [rsp + 56]
    imul rcx, r11
    add rcx, [rsp + 112]
    mov [rax + WsRecDesc.seg_off + 16], rcx
    mov qword [rax + WsRecDesc.seg_off + 24], 0

    mov ecx, [rsp + 40]
    mov [rax + WsRecDesc.seg_len + 0], ecx
    mov ecx, [rsp + 48]
    mov [rax + WsRecDesc.seg_len + 4], ecx
    mov ecx, [rsp + 56]
    mov [rax + WsRecDesc.seg_len + 8], ecx
    mov dword [rax + WsRecDesc.seg_len + 12], 0

    mov dword [rax + WsRecDesc.seg_dst_off + 0], 0
    mov ecx, [rsp + 64]
    mov [rax + WsRecDesc.seg_dst_off + 4], ecx
    mov ecx, [rsp + 72]
    mov [rax + WsRecDesc.seg_dst_off + 8], ecx
    mov dword [rax + WsRecDesc.seg_dst_off + 12], 0

    ; Populate Q38ExpMeta[rec_id] (16 B)
    shl rdi, 4
    add rdi, [rsp + 16]             ; out_exp_meta
    mov eax, [rsp + 80]
    mov [rdi + Q38ExpMeta.gate_n], ax
    mov ecx, [rsp + 84]
    mov [rdi + Q38ExpMeta.up_n], cx
    mov edx, [rsp + 88]
    mov [rdi + Q38ExpMeta.dn_n], dx
    ; flags: bit0 = SPEC1, bit1 = pair_major
    xor ecx, ecx
    cmp dword [rbx + Q38PackIndex.exp_fmt], Q38_FMT_SPEC1
    jne .f_pm
    or ecx, 1
.f_pm:
    test eax, 0x10000
    jz .f_st
    or ecx, 2
.f_st:
    mov [rdi + Q38ExpMeta.flags], cx
    mov ecx, [rsp + 64]
    mov [rdi + Q38ExpMeta.up_dst_off], ecx
    mov ecx, [rsp + 72]
    mov [rdi + Q38ExpMeta.dn_dst_off], ecx

    ; Accumulate exact total_exp_bytes (aligned to 256 per expert for contiguous resident pack)
    mov rax, [rsp + 72]
    add rax, [rsp + 56]
    add rax, 255
    and rax, ~255
    add [rbx + Q38PackIndex.total_exp_bytes], rax

    inc r14d
    inc r11d
    jmp .fin_exp

.fin_grp_nx:
    inc r8d
    jmp .fin_grp

.fin_chk_e:
    cmp r14d, Q38_N_EXPERTS
    jne .err_missing
    inc r12d
    jmp .fin_layer

.fin_done:
    mov [rbx + Q38PackIndex.max_slot_bytes], r15
    xor eax, eax
    jmp .ret

.close_dir_err:
    push rax
    mov eax, Q38_SYS_close
    mov edi, [rsp + 40]
    syscall
    pop rax
    jmp .ret
.err_missing:
    mov eax, Q38_ERR_MISSING
    jmp .ret
.err_open:
    mov eax, Q38_ERR_OPEN
.ret:
    add rsp, 8760
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
