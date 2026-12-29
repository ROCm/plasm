; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/hy41_flash/hy41_safetensors.asm
; Zero-Libc Hy4.1-Flash STQ Pack Scanner (safetensors headers + config.json).
;
; Scans:
;   - config.json (engram_layer_head_vocab_sizes explicit primes)
;   - model-globals.safetensors (embed_tokens, lm_head, hc_head, model.norm; skips vit.*)
;   - model-trunk-00..41.safetensors (iHC, GatedMLA, Indexer, Dense/MoE trunk, Engram gates)
;   - model-layer-01..41.safetensors (PAIR1 pair_major routed expert rate groups g0..gN)
;   - engram-layer-{01,11,21,31}.safetensors (sym_i8_row U8 [rows, 98])
;
; Builds all 41 * 512 = 20,992 WsRecDesc records for WsEngine streaming.
;
; Exports (x86-64 System V ABI, zero libc):
;   hy41_scan_pack_dir(Hy41PackIndex *idx, const char *pack_dir) -> i32
;   hy41_build_ws_recs(const Hy41PackIndex *idx, WsRecDesc *recs,
;                      u8 *expert_grp_tbl) -> i32
; ============================================================================

bits 64
default rel

%include "hy41_consts.inc"

section .rodata
s_cfg_json:         db '/config.json',0
s_globals_st:       db '/model-globals.safetensors',0
s_trunk_pfx:        db '/model-trunk-',0
s_layer_pfx:        db '/model-layer-',0
s_engram_pfx:       db '/engram-layer-',0
s_dfly_st:          db '/model-dfly.safetensors',0
s_st_ext:           db '.safetensors',0

; Sparse layer lookup (0..41 -> 0..11 or -1)
align 16
hy41_sparse_slot_tbl:
    dd  0,  1, -1, -1, -1,  2, -1, -1, -1,  3
    dd -1, -1, -1,  4, -1, -1, -1,  5, -1, -1
    dd -1,  6, -1, -1, -1,  7, -1, -1, -1,  8
    dd -1, -1, -1,  9, -1, -1, -1, 10, -1, -1
    dd -1, 11

align 16
hy41_swa_slot_tbl:
    dd -1, -1,  0,  1,  2, -1,  3,  4,  5, -1
    dd  6,  7,  8, -1,  9, 10, 11, -1, 12, 13
    dd 14, -1, 15, 16, 17, -1, 18, 19, 20, -1
    dd 21, 22, 23, -1, 24, 25, 26, -1, 27, 28
    dd 29, -1

align 16
hy41_engram_layers:
    dd 1, 11, 21, 31

; JSON keys for safetensors & config
k_dtype:            db 'dtype',0
k_shape:            db 'shape',0
k_data_offsets:     db 'data_offsets',0
k_meta:             db '__metadata__',0
k_engram_vocab:     db 'engram_layer_head_vocab_sizes',0
k_hash_str_0:       db '"2"',0
k_hash_str_1:       db '"12"',0
k_hash_str_2:       db '"22"',0
k_hash_str_3:       db '"32"',0
align 8
k_hash_strs:        dq k_hash_str_0, k_hash_str_1, k_hash_str_2, k_hash_str_3

; Tensor prefixes & exact names
p_pad:              db '__pad__.',0
p_vit:              db 'vit.',0
p_layers:           db 'model.layers.',0
p_dfly:             db 'model.dfly_layers.',0
n_dfly_enorm:       db 'mtp_fusion.enorm.weight',0
n_dfly_hnorm:       db 'mtp_fusion.hnorm.weight',0
n_dfly_eh:          db 'mtp_fusion.eh_proj.',0
n_dfly_g0:          db 'mtp_fusion.gate',0
n_dfly_g1:          db 'mtp_fusion.gate1',0
n_dfly_g2:          db 'mtp_fusion.gate2',0
n_dfly_lc_en:       db 'logit_correction.embed_norm.weight',0
n_dfly_lc_hn:       db 'logit_correction.hidden_norm.weight',0
n_dfly_lc_g:        db 'logit_correction.gate_proj.',0
n_dfly_lc_u:        db 'logit_correction.up_proj.',0
n_dfly_lc_d:        db 'logit_correction.down_proj.',0
n_dfly_lc_o:        db 'logit_correction.out_proj.',0
n_dfly_lc_ss:       db 'logit_correction.slot_scale',0
n_dfly_cw:          db 'confidence_head.proj.weight',0
n_dfly_cb:          db 'confidence_head.proj.bias',0
n_dfly_fn:          db 'final_norm.weight',0
align 16
hy41_dfly_targets:
    dd 25, 29, 33, 37, 41
n_embed_tr:         db 'model.embed_tokens.trellis',0
n_embed_suh:        db 'model.embed_tokens.suh',0
n_embed_svh:        db 'model.embed_tokens.svh',0
n_head_tr:          db 'lm_head.trellis',0
n_head_suh:         db 'lm_head.suh',0
n_head_svh:         db 'lm_head.svh',0
n_hchead_fn:        db 'model.hc_head.hc_head_fn',0
n_hchead_base:      db 'model.hc_head.hc_head_base',0
n_hchead_scale:     db 'model.hc_head.hc_head_scale',0
n_final_norm:       db 'model.norm.weight',0

; Per-layer suffixes (after "model.layers.<L>.")
n_hc_a_fn:          db 'hc_attn_layer.hc_pre.hc_fn',0
n_hc_a_base:        db 'hc_attn_layer.hc_pre.hc_base',0
n_hc_a_scale:       db 'hc_attn_layer.hc_pre.hc_scale',0
n_hc_m_fn:          db 'hc_mlp_layer.hc_pre.hc_fn',0
n_hc_m_base:        db 'hc_mlp_layer.hc_pre.hc_base',0
n_hc_m_scale:       db 'hc_mlp_layer.hc_pre.hc_scale',0
n_in_norm:          db 'input_layernorm.weight',0
n_pa_norm:          db 'post_attention_layernorm.weight',0
n_qa_norm:          db 'self_attn.q_a_layernorm.weight',0
n_kva_norm:         db 'self_attn.kv_a_layernorm.weight',0
n_pp_norm:          db 'self_attn.post_proj_norm.weight',0
n_sink:             db 'self_attn.learnable_sink_param',0
n_kva_w:            db 'self_attn.kv_a_proj_with_mqa.weight',0
n_qa_pfx:           db 'self_attn.q_a_proj.',0
n_qb_pfx:           db 'self_attn.q_b_proj.',0
n_kvb_pfx:          db 'self_attn.kv_b_proj.',0
n_lg_pfx:           db 'self_attn.linear_gate.',0
n_op_pfx:           db 'self_attn.o_proj.',0
n_idx_pfx:          db 'self_attn.compressed_indexer.',0
n_idx_q:            db 'query_projection.weight',0
n_idx_tk:           db 'token_key_projection.weight',0
n_idx_tkn:          db 'token_key_norm.weight',0
n_idx_hw:           db 'head_weight_projection.weight',0
n_idx_kv:           db 'key_value_projection.weight',0
n_idx_kg:           db 'key_gate_projection.weight',0
n_idx_ape:          db 'intra_group_ape',0
n_idx_kn:           db 'key_norm.weight',0

n_mlp_pfx:          db 'mlp.',0
n_mlp_gate:         db 'gate_proj.',0
n_mlp_up:           db 'up_proj.',0
n_mlp_dn:           db 'down_proj.',0
n_mlp_pfc2:         db 'post_fc2_norm.weight',0
n_mlp_rgate:        db 'gate.weight',0
n_mlp_rbias:        db 'gate.e_score_correction_bias',0
n_mlp_ldn:          db 'routed_expert_down_proj.',0
n_mlp_lup:          db 'routed_expert_up_proj.',0
n_mlp_shg:          db 'shared_experts.gate_proj.',0
n_mlp_shu:          db 'shared_experts.up_proj.',0
n_mlp_shd:          db 'shared_experts.down_proj.',0
n_mlp_comb:         db 'combine_output_norm.weight',0
n_mlp_sw:           db 'switch_mlp.',0

n_eng_pfx:          db 'engram_layer.',0
n_eng_lut:          db 'lookup_table',0
n_eng_hnorm:        db 'lookup_per_head_norms.',0
n_eng_kp:           db 'key_projs.',0
n_eng_nk:           db 'norm_key.',0
n_eng_nq:           db 'norm_query.',0
n_eng_sc:           db 'unified_per_hc_scales.',0
n_eng_vw:           db 'value_proj.weight',0
n_eng_vb:           db 'value_proj.bias',0
n_eng_gam:          db 'unified_pre_gamma',0
n_eng_emb:          db 'multi_head_embedding.embedding.weight',0

s_trellis_pm:       db 'trellis_pm',0
s_trellis:          db 'trellis',0
s_suh:              db 'suh',0
s_svh:              db 'svh',0

section .text

global hy41_scan_pack_dir
global hy41_build_ws_recs

; ============================================================================
; String & Path Helpers (zero libc, SysV ABI)
; ============================================================================
; st_eq(s [rdi], len [rsi], zstr [rdx]) -> eax (1 eq, 0 ne)
st_eq:
    xor ecx, ecx
.lp:
    cmp rcx, rsi
    je .end_s
    mov al, [rdx + rcx]
    test al, al
    jz .no
    cmp [rdi + rcx], al
    jne .no
    inc rcx
    jmp .lp
.end_s:
    cmp byte [rdx + rcx], 0
    jne .no
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; st_pfx(s [rdi], len [rsi], zstr [rdx]) -> rax (prefix len if match, else -1)
st_pfx:
    xor ecx, ecx
.lp:
    mov al, [rdx + rcx]
    test al, al
    jz .ok
    cmp rcx, rsi
    jae .no
    cmp [rdi + rcx], al
    jne .no
    inc rcx
    jmp .lp
.ok:
    mov rax, rcx
    ret
.no:
    mov rax, -1
    ret

; build_path_2d(dst [rdi], dir [rsi], pfx [rdx], num [ecx], ext [r8])
; Formats "<dir><pfx><02d><ext>\0". If ecx < 0, omits <02d>.
build_path:
    push rbx
    mov rbx, rdi
.cp_dir:
    mov al, [rsi]
    test al, al
    jz .cp_pfx
    mov [rbx], al
    inc rsi
    inc rbx
    jmp .cp_dir
.cp_pfx:
    mov al, [rdx]
    test al, al
    jz .num
    mov [rbx], al
    inc rdx
    inc rbx
    jmp .cp_pfx
.num:
    test ecx, ecx
    js .cp_ext
    mov eax, ecx
    mov r9d, 10
    xor edx, edx
    div r9d
    add al, '0'
    add dl, '0'
    mov [rbx], al
    mov [rbx + 1], dl
    add rbx, 2
.cp_ext:
    test r8, r8
    jz .term
.ext_lp:
    mov al, [r8]
    test al, al
    jz .term
    mov [rbx], al
    inc r8
    inc rbx
    jmp .ext_lp
.term:
    mov byte [rbx], 0
    pop rbx
    ret

; parse_u64(p [rdi], end [rsi]) -> rax (val), rdx (next ptr)
parse_u64:
    xor eax, eax
    mov rdx, rdi
.lp:
    cmp rdx, rsi
    jae .done
    movzx ecx, byte [rdx]
    sub ecx, '0'
    cmp ecx, 9
    ja .done
    imul rax, rax, 10
    add rax, rcx
    inc rdx
    jmp .lp
.done:
    ret

; skip_ws(p [rdi], end [rsi]) -> rax
skip_ws:
    mov rax, rdi
.lp:
    cmp rax, rsi
    jae .done
    movzx ecx, byte [rax]
    cmp cl, ' '
    je .nx
    cmp cl, 9
    je .nx
    cmp cl, 10
    je .nx
    cmp cl, 13
    je .nx
    ret
.nx:
    inc rax
    jmp .lp
.done:
    ret

; parse_json_str(p [rdi], end [rsi]) -> rax (start), rdx (len), rcx (ptr after closing '"')
; Expects [rdi] == '"'. Returns rcx = 0 on error.
parse_json_str:
    cmp rdi, rsi
    jae .err
    cmp byte [rdi], '"'
    jne .err
    inc rdi
    mov rax, rdi
.lp:
    cmp rdi, rsi
    jae .err
    mov cl, [rdi]
    cmp cl, '\'
    jne .chk_q
    add rdi, 2
    jmp .lp
.chk_q:
    cmp cl, '"'
    je .ok
    inc rdi
    jmp .lp
.ok:
    mov rdx, rdi
    sub rdx, rax
    lea rcx, [rdi + 1]
    ret
.err:
    xor eax, eax
    xor edx, edx
    xor ecx, ecx
    ret

; skip_json_val(p [rdi], end [rsi]) -> rax (next ptr)
skip_json_val:
    call skip_ws
    mov rdi, rax
    cmp rdi, rsi
    jae .done
    mov cl, [rdi]
    cmp cl, '"'
    je .s
    cmp cl, '{'
    je .blk
    cmp cl, '['
    je .blk
    ; primitive
.prim:
    cmp rdi, rsi
    jae .done
    mov cl, [rdi]
    cmp cl, ','
    je .done
    cmp cl, '}'
    je .done
    cmp cl, ']'
    je .done
    cmp cl, ' '
    jbe .done
    inc rdi
    jmp .prim
.s:
    call parse_json_str
    mov rax, rcx
    ret
.blk:
    xor r8d, r8d                    ; depth
.blk_lp:
    cmp rdi, rsi
    jae .done
    mov cl, [rdi]
    cmp cl, '"'
    je .blk_s
    cmp cl, '{'
    je .inc_d
    cmp cl, '['
    je .inc_d
    cmp cl, '}'
    je .dec_d
    cmp cl, ']'
    je .dec_d
    inc rdi
    jmp .blk_lp
.blk_s:
    call parse_json_str
    test rcx, rcx
    jz .done
    mov rdi, rcx
    jmp .blk_lp
.inc_d:
    inc r8d
    inc rdi
    jmp .blk_lp
.dec_d:
    inc rdi
    dec r8d
    jnz .blk_lp
.done:
    mov rax, rdi
    ret

; parse_dtype(s [rdi], len [rsi]) -> eax (HY41_DT_*)
parse_dtype:
    cmp rsi, 2
    je .len2
    cmp rsi, 3
    je .len3
    cmp rsi, 4
    je .len4
    xor eax, eax
    ret
.len2:
    mov ax, [rdi]
    cmp ax, 'U8'
    je .u8
    cmp ax, 'I8'
    je .i8
    xor eax, eax
    ret
.len3:
    cmp byte [rdi], 'U'
    jne .l3_i
    cmp word [rdi + 1], '16'
    je .u16
    cmp word [rdi + 1], '32'
    je .u32
    xor eax, eax
    ret
.l3_i:
    cmp byte [rdi], 'I'
    jne .l3_f
    cmp word [rdi + 1], '32'
    je .i32
    xor eax, eax
    ret
.l3_f:
    cmp byte [rdi], 'F'
    jne .unk
    cmp word [rdi + 1], '16'
    je .f16
    cmp word [rdi + 1], '32'
    je .f32
    jmp .unk
.len4:
    cmp dword [rdi], 'BF16'
    je .bf16
.unk:
    xor eax, eax
    ret
.u8:   mov eax, HY41_DT_U8
    ret
.i8:   mov eax, HY41_DT_I8
    ret
.u16:  mov eax, HY41_DT_U16
    ret
.i32:  mov eax, HY41_DT_I32
    ret
.u32:  mov eax, HY41_DT_U32
    ret
.f16:  mov eax, HY41_DT_F16
    ret
.bf16: mov eax, HY41_DT_BF16
    ret
.f32:  mov eax, HY41_DT_F32
    ret

; ============================================================================
; Internal: parse_config_engram_primes(Hy41PackIndex *idx [rdi], const char *dir [rsi])
; Parses config.json for engram_layer_head_vocab_sizes["2"|"12"|"22"|"32"] -> 4x16 u64.
; ============================================================================
parse_config_engram_primes:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 680                    ; [0..511]=path, [512..671]=stat (144 B)
    mov rbx, rdi                    ; idx

    lea rdi, [rsp]
    lea rdx, [s_cfg_json]
    mov ecx, -1
    xor r8d, r8d
    call build_path

    lea rdi, [rsp]
    xor esi, esi
    xor edx, edx
    mov eax, HY41_SYS_open
    syscall
    test eax, eax
    js .ret_ok                      ; optional if absent
    mov r12d, eax                   ; fd

    mov edi, r12d
    lea rsi, [rsp + 512]
    mov eax, HY41_SYS_fstat
    syscall
    test eax, eax
    js .close_ret
    mov r13, [rsp + 512 + HY41_STAT_SIZE_OFF]
    test r13, r13
    jz .close_ret

    xor edi, edi
    mov rsi, r13
    mov edx, HY41_PROT_READ
    mov r10d, HY41_MAP_PRIVATE
    mov r8d, r12d
    xor r9d, r9d
    mov eax, HY41_SYS_mmap
    syscall
    test rax, rax
    js .close_ret
    mov r14, rax                    ; buf
    lea r15, [r14 + r13]            ; end

    ; Find "engram_layer_head_vocab_sizes"
    mov rdi, r14
.find_key:
    cmp rdi, r15
    jae .unmap_ret
    cmp byte [rdi], '"'
    jne .fk_nx
    mov rsi, r15
    call parse_json_str
    test rcx, rcx
    jz .unmap_ret
    push rcx
    mov rdi, rax
    mov rsi, rdx
    lea rdx, [k_engram_vocab]
    call st_eq
    pop rcx
    mov rdi, rcx
    test eax, eax
    jnz .found_vocab
    jmp .find_key
.fk_nx:
    inc rdi
    jmp .find_key

.found_vocab:
    ; For each of the 4 module keys ("2", "12", "22", "32"), find and extract 16 integers
    mov rbp, rdi                    ; search start inside engram_layer_head_vocab_sizes
    xor r8d, r8d                    ; mod = 0..3
.m_lp:
    cmp r8d, 4
    jae .primes_done
    lea r9, [k_hash_strs]
    mov r9, [r9 + r8*8]             ; e.g. '"2"'
    mov rdi, rbp
.find_m:
    cmp rdi, r15
    jae .unmap_ret
    ; Check match against zstr r9
    xor ecx, ecx
.cm_lp:
    mov al, [r9 + rcx]
    test al, al
    jz .m_hit
    lea r10, [rdi + rcx]
    cmp r10, r15
    jae .unmap_ret
    cmp [r10], al
    jne .fm_nx
    inc ecx
    jmp .cm_lp
.fm_nx:
    inc rdi
    jmp .find_m
.m_hit:
    add rdi, rcx
    ; Extract next 16 decimal integers
    xor ecx, ecx                    ; col = 0..15
.n_lp:
    cmp ecx, 16
    jae .m_nx
.seek_d:
    cmp rdi, r15
    jae .unmap_ret
    movzx eax, byte [rdi]
    sub eax, '0'
    cmp eax, 9
    jbe .got_d
    inc rdi
    jmp .seek_d
.got_d:
    push rcx
    push r8
    mov rsi, r15
    call parse_u64                  ; rax = val, rdx = next
    pop r8
    pop rcx
    mov rdi, rdx
    mov r10, r8
    shl r10, 4
    add r10, rcx
    mov [rbx + Hy41PackIndex.engram_primes + r10*8], rax
    inc ecx
    jmp .n_lp
.m_nx:
    inc r8d
    jmp .m_lp

.primes_done:
    mov dword [rbx + Hy41PackIndex.has_engram_primes], 1
.unmap_ret:
    mov rdi, r14
    mov rsi, r13
    mov eax, HY41_SYS_munmap
    syscall
.close_ret:
    mov edi, r12d
    mov eax, HY41_SYS_close
    syscall
.ret_ok:
    xor eax, eax
    add rsp, 680
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; Internal: fill_dense(Hy41DenseRef *ref [rdi], u64 off [rsi], u64 len [rdx],
;                      u32 d0 [ecx], u32 d1 [r8d], u32 dt [r9d], u32 fidx [rsp+8])
; ============================================================================
fill_dense:
    mov [rdi + Hy41DenseRef.file_off], rsi
    mov [rdi + Hy41DenseRef.byte_len], rdx
    mov [rdi + Hy41DenseRef.dim0], ecx
    mov [rdi + Hy41DenseRef.dim1], r8d
    mov eax, [rsp + 8]
    mov [rdi + Hy41DenseRef.file_idx], ax
    mov [rdi + Hy41DenseRef.dtype], r9b
    mov byte [rdi + Hy41DenseRef.present], 1
    ret

; ============================================================================
; Internal: fill_stq_part(Hy41StqLin *lin [rdi], const char *suf [rsi], u64 suflen [rdx],
;                         const u64 *tinfo [rcx], u32 fidx [r8d])
; tinfo[0]=off, [1]=len, [2]=ndim, [3]=sh0, [4]=sh1, [5]=sh2, [6]=sh3, [7]=sh4, [8]=dtype
; ============================================================================
fill_stq_part:
    push rbx
    push r12
    push r13
    push r14
    mov rbx, rdi                    ; lin
    mov r12, rcx                    ; tinfo
    mov r13d, r8d                   ; fidx
    mov r14, rsi                    ; suf
    mov r9, rdx                     ; suflen

    mov rdi, r14
    mov rsi, r9
    lea rdx, [s_trellis]
    call st_eq
    test eax, eax
    jnz .do_tr

    mov rdi, r14
    mov rsi, r9
    lea rdx, [s_trellis_pm]
    call st_eq
    test eax, eax
    jnz .do_tr_pm

    mov rdi, r14
    mov rsi, r9
    lea rdx, [s_suh]
    call st_eq
    test eax, eax
    jnz .do_suh

    mov rdi, r14
    mov rsi, r9
    lea rdx, [s_svh]
    call st_eq
    test eax, eax
    jnz .do_svh
    jmp .done

.do_tr_pm:
    mov word [rbx + Hy41StqLin.tile_order], HY41_TILE_PAIR_MAJOR
    jmp .tr_common
.do_tr:
    mov word [rbx + Hy41StqLin.tile_order], HY41_TILE_PACK
.tr_common:
    mov rax, [r12 + 0]
    mov [rbx + Hy41StqLin.trellis_off], rax
    mov rax, [r12 + 8]
    mov [rbx + Hy41StqLin.trellis_bytes], rax
    mov [rbx + Hy41StqLin.file_idx], r13w
    ; ndim == 3: [IT, OT, n] -> K = IT*16, N = OT*16, rate_n = n
    mov rax, [r12 + 16]
    cmp rax, 3
    jne .tr_nd4
    mov rax, [r12 + 24]
    shl eax, 4
    mov [rbx + Hy41StqLin.in_dim], eax
    mov rax, [r12 + 32]
    shl eax, 4
    mov [rbx + Hy41StqLin.out_dim], eax
    mov rax, [r12 + 40]
    mov [rbx + Hy41StqLin.rate_n], ax
    jmp .tr_flag
.tr_nd4:
    ; pair_major [OT/2, IT, 2, n] -> K = IT*16, N = (OT/2)*32, rate_n = n
    mov rax, [r12 + 32]
    shl eax, 4
    mov [rbx + Hy41StqLin.in_dim], eax
    mov rax, [r12 + 24]
    shl eax, 5
    mov [rbx + Hy41StqLin.out_dim], eax
    mov rax, [r12 + 48]
    mov [rbx + Hy41StqLin.rate_n], ax
.tr_flag:
    or byte [rbx + Hy41StqLin.present], 1
    jmp .done

.do_suh:
    mov rax, [r12 + 0]
    mov [rbx + Hy41StqLin.suh_off], rax
    mov rax, [r12 + 8]
    mov [rbx + Hy41StqLin.suh_bytes], eax
    or byte [rbx + Hy41StqLin.present], 2
    jmp .done

.do_svh:
    mov rax, [r12 + 0]
    mov [rbx + Hy41StqLin.svh_off], rax
    mov rax, [r12 + 8]
    mov [rbx + Hy41StqLin.svh_bytes], eax
    or byte [rbx + Hy41StqLin.present], 4

.done:
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal: record_tensor(Hy41PackIndex *idx [rdi], const char *name [rsi],
;                         u64 nlen [rdx], const u64 *tinfo [rcx], u32 fidx [r8d])
; Routes a parsed safetensors entry into Hy41PackIndex.
; ============================================================================
record_tensor:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 24                     ; [0]=fidx
    mov rbx, rdi                    ; idx
    mov r12, rsi                    ; name
    mov r13, rdx                    ; nlen
    mov r14, rcx                    ; tinfo
    mov [rsp + 0], r8d

    ; Skip __pad__.* and vit.*
    mov rdi, r12
    mov rsi, r13
    lea rdx, [p_pad]
    call st_pfx
    test rax, rax
    jns .done
    mov rdi, r12
    mov rsi, r13
    lea rdx, [p_vit]
    call st_pfx
    test rax, rax
    jns .done

    ; Check "model.layers." prefix first (most common)
    mov rdi, r12
    mov rsi, r13
    lea rdx, [p_layers]
    call st_pfx
    test rax, rax
    jns .is_layer

    ; Check "model.dfly_layers." prefix
    mov rdi, r12
    mov rsi, r13
    lea rdx, [p_dfly]
    call st_pfx
    test rax, rax
    jns .is_dfly

    ; --- Global tensors ---
    %macro CHK_GLOB_DENSE 2
        mov rdi, r12
        mov rsi, r13
        lea rdx, [%1]
        call st_eq
        test eax, eax
        jz %%no
        lea rdi, [rbx + %2]
        jmp .set_dense
    %%no:
    %endmacro

    CHK_GLOB_DENSE n_hchead_fn,    Hy41PackIndex.hc_head_fn
    CHK_GLOB_DENSE n_hchead_base,  Hy41PackIndex.hc_head_base
    CHK_GLOB_DENSE n_hchead_scale, Hy41PackIndex.hc_head_scale
    CHK_GLOB_DENSE n_final_norm,   Hy41PackIndex.final_norm

    ; model.embed_tokens.*
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_embed_tr]
    call st_eq
    test eax, eax
    jz .chk_esuh
    lea rdi, [rbx + Hy41PackIndex.embed_tokens]
    lea rsi, [s_trellis]
    mov edx, 7
    jmp .set_stq
.chk_esuh:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_embed_suh]
    call st_eq
    test eax, eax
    jz .chk_esvh
    lea rdi, [rbx + Hy41PackIndex.embed_tokens]
    lea rsi, [s_suh]
    mov edx, 3
    jmp .set_stq
.chk_esvh:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_embed_svh]
    call st_eq
    test eax, eax
    jz .chk_htr
    lea rdi, [rbx + Hy41PackIndex.embed_tokens]
    lea rsi, [s_svh]
    mov edx, 3
    jmp .set_stq
.chk_htr:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_head_tr]
    call st_eq
    test eax, eax
    jz .chk_hsuh
    lea rdi, [rbx + Hy41PackIndex.lm_head]
    lea rsi, [s_trellis]
    mov edx, 7
    jmp .set_stq
.chk_hsuh:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_head_suh]
    call st_eq
    test eax, eax
    jz .chk_hsvh
    lea rdi, [rbx + Hy41PackIndex.lm_head]
    lea rsi, [s_suh]
    mov edx, 3
    jmp .set_stq
.chk_hsvh:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_head_svh]
    call st_eq
    test eax, eax
    jz .done
    lea rdi, [rbx + Hy41PackIndex.lm_head]
    lea rsi, [s_svh]
    mov edx, 3
    jmp .set_stq

.is_dfly:
    add r12, rax
    sub r13, rax
    ; Check if starts with digit 0..4 (layer tensor) vs global dfly tensor
    test r13, r13
    jz .done
    movzx eax, byte [r12]
    cmp al, '0'
    jb .dfly_glob
    cmp al, '4'
    ja .dfly_glob
    cmp r13, 3
    jb .done
    cmp byte [r12 + 1], '.'
    jne .done
    sub eax, '0'                    ; li = 0..4
    add r12, 2
    sub r13, 2
    imul rbp, rax, Hy41DflyLayer_size
    lea rbp, [rbx + Hy41PackIndex.dfly + Hy41DflyIndex.layers + rbp]

    %macro CHK_DF_DENSE 2
        mov rdi, r12
        mov rsi, r13
        lea rdx, [%1]
        call st_eq
        test eax, eax
        jz %%no
        lea rdi, [rbp + %2]
        jmp .set_dense
    %%no:
    %endmacro
    %macro CHK_DF_STQ 2
        mov rdi, r12
        mov rsi, r13
        lea rdx, [%1]
        call st_pfx
        test rax, rax
        js %%no
        lea rdi, [rbp + %2]
        lea rsi, [r12 + rax]
        mov rdx, r13
        sub rdx, rax
        jmp .set_stq
    %%no:
    %endmacro

    CHK_DF_DENSE n_in_norm,  Hy41DflyLayer.input_norm
    CHK_DF_DENSE n_pa_norm,  Hy41DflyLayer.post_attn_norm
    CHK_DF_DENSE n_qa_norm,  Hy41DflyLayer.q_a_norm
    CHK_DF_DENSE n_kva_norm, Hy41DflyLayer.kv_a_norm
    CHK_DF_DENSE n_pp_norm,  Hy41DflyLayer.post_proj_norm
    CHK_DF_DENSE n_sink,     Hy41DflyLayer.sink_param
    CHK_DF_DENSE n_kva_w,    Hy41DflyLayer.kv_a_proj
    CHK_DF_STQ   n_qa_pfx,   Hy41DflyLayer.q_a_proj
    CHK_DF_STQ   n_qb_pfx,   Hy41DflyLayer.q_b_proj
    CHK_DF_STQ   n_kvb_pfx,  Hy41DflyLayer.kv_b_proj
    CHK_DF_STQ   n_lg_pfx,   Hy41DflyLayer.linear_gate
    CHK_DF_STQ   n_op_pfx,   Hy41DflyLayer.o_proj
    ; mlp.{gate_proj, up_proj, down_proj}.*
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_mlp_pfx]
    call st_pfx
    test rax, rax
    js .done
    add r12, rax
    sub r13, rax
    CHK_DF_STQ   n_mlp_gate, Hy41DflyLayer.mlp_gate
    CHK_DF_STQ   n_mlp_up,   Hy41DflyLayer.mlp_up
    CHK_DF_STQ   n_mlp_dn,   Hy41DflyLayer.mlp_down
    jmp .done

.dfly_glob:
    lea rbp, [rbx + Hy41PackIndex.dfly]
    CHK_DF_DENSE n_dfly_enorm, Hy41DflyIndex.enorm
    CHK_DF_DENSE n_dfly_hnorm, Hy41DflyIndex.hnorm
    CHK_DF_DENSE n_dfly_g0,    Hy41DflyIndex.gate0
    CHK_DF_DENSE n_dfly_g1,    Hy41DflyIndex.gate1
    CHK_DF_DENSE n_dfly_g2,    Hy41DflyIndex.gate2
    CHK_DF_DENSE n_dfly_lc_en, Hy41DflyIndex.lc_embed_norm
    CHK_DF_DENSE n_dfly_lc_hn, Hy41DflyIndex.lc_hidden_norm
    CHK_DF_DENSE n_dfly_lc_ss, Hy41DflyIndex.lc_slot_scale
    CHK_DF_DENSE n_dfly_cw,    Hy41DflyIndex.conf_w
    CHK_DF_DENSE n_dfly_cb,    Hy41DflyIndex.conf_b
    CHK_DF_DENSE n_dfly_fn,    Hy41DflyIndex.final_norm
    CHK_DF_STQ   n_dfly_eh,    Hy41DflyIndex.eh_proj
    CHK_DF_STQ   n_dfly_lc_g,  Hy41DflyIndex.lc_gate
    CHK_DF_STQ   n_dfly_lc_u,  Hy41DflyIndex.lc_up
    CHK_DF_STQ   n_dfly_lc_d,  Hy41DflyIndex.lc_down
    CHK_DF_STQ   n_dfly_lc_o,  Hy41DflyIndex.lc_out
    jmp .done

.is_layer:
    ; Parse layer index L after "model.layers."
    lea rdi, [r12 + rax]
    lea rsi, [r12 + r13]
    call parse_u64                  ; rax = L, rdx = next ptr
    cmp rax, HY41_N_LAYERS
    jae .done
    cmp rdx, rsi
    jae .done
    cmp byte [rdx], '.'
    jne .done
    inc rdx                         ; rdx = suffix after "model.layers.<L>."
    mov r12, rdx
    mov r13, rsi
    sub r13, r12                    ; r13 = suffix len
    mov r15, rax                    ; r15 = L
    imul rbp, r15, Hy41Layer_size
    lea rbp, [rbx + Hy41PackIndex.layers + rbp] ; rbp = &idx->layers[L]

    ; --- Layer dense tensors ---
    %macro CHK_LYR_DENSE 2
        mov rdi, r12
        mov rsi, r13
        lea rdx, [%1]
        call st_eq
        test eax, eax
        jz %%no
        lea rdi, [rbp + %2]
        jmp .set_dense
    %%no:
    %endmacro

    CHK_LYR_DENSE n_hc_a_fn,    Hy41Layer.hc_attn_fn
    CHK_LYR_DENSE n_hc_a_base,  Hy41Layer.hc_attn_base
    CHK_LYR_DENSE n_hc_a_scale, Hy41Layer.hc_attn_scale
    CHK_LYR_DENSE n_hc_m_fn,    Hy41Layer.hc_mlp_fn
    CHK_LYR_DENSE n_hc_m_base,  Hy41Layer.hc_mlp_base
    CHK_LYR_DENSE n_hc_m_scale, Hy41Layer.hc_mlp_scale
    CHK_LYR_DENSE n_in_norm,    Hy41Layer.input_norm
    CHK_LYR_DENSE n_pa_norm,    Hy41Layer.post_attn_norm
    CHK_LYR_DENSE n_qa_norm,    Hy41Layer.q_a_norm
    CHK_LYR_DENSE n_kva_norm,   Hy41Layer.kv_a_norm
    CHK_LYR_DENSE n_pp_norm,    Hy41Layer.post_proj_norm
    CHK_LYR_DENSE n_sink,       Hy41Layer.sink_param
    CHK_LYR_DENSE n_kva_w,      Hy41Layer.kv_a_proj

    ; --- Layer self_attn STQ linears ---
    %macro CHK_LYR_STQ 2
        mov rdi, r12
        mov rsi, r13
        lea rdx, [%1]
        call st_pfx
        test rax, rax
        js %%no
        lea rsi, [r12 + rax]
        mov rdx, r13
        sub rdx, rax
        lea rdi, [rbp + %2]
        jmp .set_stq
    %%no:
    %endmacro

    CHK_LYR_STQ n_qa_pfx,  Hy41Layer.q_a_proj
    CHK_LYR_STQ n_qb_pfx,  Hy41Layer.q_b_proj
    CHK_LYR_STQ n_kvb_pfx, Hy41Layer.kv_b_proj
    CHK_LYR_STQ n_lg_pfx,  Hy41Layer.linear_gate
    CHK_LYR_STQ n_op_pfx,  Hy41Layer.o_proj

    ; --- Compressed indexer ---
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_idx_pfx]
    call st_pfx
    test rax, rax
    js .chk_mlp
    add r12, rax
    sub r13, rax
    CHK_LYR_DENSE n_idx_q,   Hy41Layer.idx_query
    CHK_LYR_DENSE n_idx_tk,  Hy41Layer.idx_tok_key
    CHK_LYR_DENSE n_idx_tkn, Hy41Layer.idx_tok_key_norm
    CHK_LYR_DENSE n_idx_hw,  Hy41Layer.idx_hw
    CHK_LYR_DENSE n_idx_kv,  Hy41Layer.idx_key_val
    CHK_LYR_DENSE n_idx_kg,  Hy41Layer.idx_key_gate
    CHK_LYR_DENSE n_idx_ape, Hy41Layer.idx_ape
    CHK_LYR_DENSE n_idx_kn,  Hy41Layer.idx_key_norm
    jmp .done

.chk_mlp:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_mlp_pfx]
    call st_pfx
    test rax, rax
    js .chk_engram
    add r12, rax
    sub r13, rax

    CHK_LYR_DENSE n_mlp_pfc2,  Hy41Layer.post_fc2_norm
    CHK_LYR_DENSE n_mlp_rgate, Hy41Layer.router_gate
    CHK_LYR_DENSE n_mlp_rbias, Hy41Layer.router_bias
    CHK_LYR_DENSE n_mlp_comb,  Hy41Layer.combine_norm

    CHK_LYR_STQ n_mlp_gate, Hy41Layer.dense_gate
    CHK_LYR_STQ n_mlp_up,   Hy41Layer.dense_up
    CHK_LYR_STQ n_mlp_dn,   Hy41Layer.dense_down
    CHK_LYR_STQ n_mlp_ldn,  Hy41Layer.lat_down
    CHK_LYR_STQ n_mlp_lup,  Hy41Layer.lat_up
    CHK_LYR_STQ n_mlp_shg,  Hy41Layer.shared_gate
    CHK_LYR_STQ n_mlp_shu,  Hy41Layer.shared_up
    CHK_LYR_STQ n_mlp_shd,  Hy41Layer.shared_down

    ; Routed switch_mlp.{gate_proj|up_proj|down_proj}.g<G>.{trellis_pm|suh|svh}
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_mlp_sw]
    call st_pfx
    test rax, rax
    js .done
    add r12, rax
    sub r13, rax

    ; Determine proj kind: 0=gate, 1=up, 2=down
    xor r15d, r15d
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_mlp_gate]
    call st_pfx
    test rax, rax
    jns .sw_proj_ok
    mov r15d, 1
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_mlp_up]
    call st_pfx
    test rax, rax
    jns .sw_proj_ok
    mov r15d, 2
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_mlp_dn]
    call st_pfx
    test rax, rax
    js .done
.sw_proj_ok:
    add r12, rax
    sub r13, rax
    ; Expect "g<G>.<part>"
    cmp r13, 4
    jb .done
    cmp byte [r12], 'g'
    jne .done
    lea rdi, [r12 + 1]
    lea rsi, [r12 + r13]
    call parse_u64                  ; rax = G, rdx = next
    cmp rax, HY41_MAX_RATE_GROUPS
    jae .done
    cmp rdx, rsi
    jae .done
    cmp byte [rdx], '.'
    jne .done
    inc rdx
    mov r12, rdx
    mov r13, rsi
    sub r13, r12                    ; part name len

    ; Update layer->n_rate_groups = max(n_rate_groups, G+1)
    lea ecx, [eax + 1]
    cmp ecx, [rbp + Hy41Layer.n_rate_groups]
    jbe .rg_ptr
    mov [rbp + Hy41Layer.n_rate_groups], ecx
.rg_ptr:
    imul rax, rax, Hy41RateGroup_size
    lea rbp, [rbp + Hy41Layer.rate_groups + rax] ; rbp = &layer->rate_groups[G]
    mov eax, [rsp + 0]
    mov [rbp + Hy41RateGroup.file_idx], ax

    ; Match part: trellis_pm / trellis / suh / svh
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_trellis_pm]
    call st_eq
    test eax, eax
    jnz .rg_tr
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_trellis]
    call st_eq
    test eax, eax
    jnz .rg_tr
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_suh]
    call st_eq
    test eax, eax
    jnz .rg_suh
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_svh]
    call st_eq
    test eax, eax
    jnz .rg_svh
    jmp .done

.rg_tr:
    ; Shape is [E_g, 48, 96, 2, n] (ndim=5)
    mov rax, [r14 + 24]             ; E_g
    mov [rbp + Hy41RateGroup.expert_count], ax
    mov rcx, [r14 + 56]             ; n (shape[4])
    mov r8, [r14 + 0]               ; off
    mov r9, [r14 + 8]               ; len
    cmp r15d, 0
    je .rg_tr_g
    cmp r15d, 1
    je .rg_tr_u
    mov [rbp + Hy41RateGroup.n_dn], cx
    mov [rbp + Hy41RateGroup.dn_tr_off], r8
    mov [rbp + Hy41RateGroup.dn_tr_len], r9
    or word [rbp + Hy41RateGroup.flags], 0x0004
    jmp .done
.rg_tr_g:
    mov [rbp + Hy41RateGroup.n_gate], cx
    mov [rbp + Hy41RateGroup.gate_tr_off], r8
    mov [rbp + Hy41RateGroup.gate_tr_len], r9
    or word [rbp + Hy41RateGroup.flags], 0x0001
    jmp .done
.rg_tr_u:
    mov [rbp + Hy41RateGroup.n_up], cx
    mov [rbp + Hy41RateGroup.up_tr_off], r8
    mov [rbp + Hy41RateGroup.up_tr_len], r9
    or word [rbp + Hy41RateGroup.flags], 0x0002
    jmp .done

.rg_suh:
    mov r8, [r14 + 0]
    cmp r15d, 0
    je .rg_suh_g
    cmp r15d, 1
    je .rg_suh_u
    mov [rbp + Hy41RateGroup.dn_suh_off], r8
    or word [rbp + Hy41RateGroup.flags], 0x0020
    jmp .done
.rg_suh_g:
    mov [rbp + Hy41RateGroup.gate_suh_off], r8
    or word [rbp + Hy41RateGroup.flags], 0x0008
    jmp .done
.rg_suh_u:
    mov [rbp + Hy41RateGroup.up_suh_off], r8
    or word [rbp + Hy41RateGroup.flags], 0x0010
    jmp .done

.rg_svh:
    mov r8, [r14 + 0]
    cmp r15d, 0
    je .rg_svh_g
    cmp r15d, 1
    je .rg_svh_u
    mov [rbp + Hy41RateGroup.dn_svh_off], r8
    or word [rbp + Hy41RateGroup.flags], 0x0100
    jmp .done
.rg_svh_g:
    mov [rbp + Hy41RateGroup.gate_svh_off], r8
    or word [rbp + Hy41RateGroup.flags], 0x0040
    jmp .done
.rg_svh_u:
    mov [rbp + Hy41RateGroup.up_svh_off], r8
    or word [rbp + Hy41RateGroup.flags], 0x0080
    jmp .done

; --- Engram layer tensors (L in {1, 11, 21, 31}) ---
.chk_engram:
    mov eax, [rbp + Hy41Layer.engram_slot]
    test eax, eax
    js .done
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_eng_pfx]
    call st_pfx
    test rax, rax
    js .done
    add r12, rax
    sub r13, rax

    mov eax, [rbp + Hy41Layer.engram_slot]
    imul rbp, rax, Hy41EngramLayerW_size
    lea rbp, [rbx + Hy41PackIndex.engram + rbp] ; rbp = &idx->engram[slot]

    ; Simple fields
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_eng_lut]
    call st_eq
    test eax, eax
    jz .ce_vw
    lea rdi, [rbp + Hy41EngramLayerW.lookup_table]
    jmp .set_dense
.ce_vw:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_eng_vw]
    call st_eq
    test eax, eax
    jz .ce_vb
    lea rdi, [rbp + Hy41EngramLayerW.value_w]
    jmp .set_dense
.ce_vb:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_eng_vb]
    call st_eq
    test eax, eax
    jz .ce_gam
    lea rdi, [rbp + Hy41EngramLayerW.value_b]
    jmp .set_dense
.ce_gam:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_eng_gam]
    call st_eq
    test eax, eax
    jz .ce_emb
    lea rdi, [rbp + Hy41EngramLayerW.gamma]
    jmp .set_dense
.ce_emb:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_eng_emb]
    call st_eq
    test eax, eax
    jz .ce_hn
    mov rax, [r14 + 0]
    mov [rbp + Hy41EngramLayerW.emb_file_off], rax
    mov rax, [r14 + 8]
    mov [rbp + Hy41EngramLayerW.emb_byte_len], rax
    mov rax, [r14 + 24]             ; shape[0] = rows
    mov [rbp + Hy41EngramLayerW.emb_rows], rax
    mov dword [rbp + Hy41EngramLayerW.present], 1
    jmp .done

.ce_hn:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_eng_hnorm]
    call st_pfx
    test rax, rax
    js .ce_kp
    lea rdi, [r12 + rax]
    lea rsi, [r12 + r13]
    call parse_u64
    cmp rax, 16
    jae .done
    imul rax, rax, Hy41DenseRef_size
    lea rdi, [rbp + Hy41EngramLayerW.head_norms + rax]
    jmp .set_dense

.ce_kp:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_eng_kp]
    call st_pfx
    test rax, rax
    js .ce_nk
    lea rdi, [r12 + rax]
    lea rsi, [r12 + r13]
    call parse_u64
    cmp rax, 4
    jae .done
    ; Check ".weight" vs ".bias" (byte after '.' is 'w' or 'b')
    cmp rdx, rsi
    jae .done
    cmp byte [rdx + 1], 'w'
    je .ce_kp_w
    imul rax, rax, Hy41DenseRef_size
    lea rdi, [rbp + Hy41EngramLayerW.key_b + rax]
    jmp .set_dense
.ce_kp_w:
    imul rax, rax, Hy41DenseRef_size
    lea rdi, [rbp + Hy41EngramLayerW.key_w + rax]
    jmp .set_dense

.ce_nk:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_eng_nk]
    call st_pfx
    test rax, rax
    js .ce_nq
    lea rdi, [r12 + rax]
    lea rsi, [r12 + r13]
    call parse_u64
    cmp rax, 4
    jae .done
    imul rax, rax, Hy41DenseRef_size
    lea rdi, [rbp + Hy41EngramLayerW.norm_key + rax]
    jmp .set_dense

.ce_nq:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_eng_nq]
    call st_pfx
    test rax, rax
    js .ce_sc
    lea rdi, [r12 + rax]
    lea rsi, [r12 + r13]
    call parse_u64
    cmp rax, 4
    jae .done
    imul rax, rax, Hy41DenseRef_size
    lea rdi, [rbp + Hy41EngramLayerW.norm_query + rax]
    jmp .set_dense

.ce_sc:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [n_eng_sc]
    call st_pfx
    test rax, rax
    js .done
    lea rdi, [r12 + rax]
    lea rsi, [r12 + r13]
    call parse_u64
    cmp rax, 4
    jae .done
    imul rax, rax, Hy41DenseRef_size
    lea rdi, [rbp + Hy41EngramLayerW.scales + rax]
    jmp .set_dense

.set_dense:
    mov rsi, [r14 + 0]              ; off
    mov rdx, [r14 + 8]              ; len
    mov ecx, [r14 + 24]             ; dim0
    mov r8d, [r14 + 32]             ; dim1
    mov r9d, [r14 + 64]             ; dtype
    sub rsp, 16
    mov eax, [rsp + 16]             ; fidx
    mov [rsp + 0], eax
    call fill_dense
    add rsp, 16
    jmp .done

.set_stq:
    mov rcx, r14
    mov r8d, [rsp + 0]
    call fill_stq_part

.done:
    add rsp, 24
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; Internal: scan_one_shard(Hy41PackIndex *idx [rdi], const char *path [rsi], u32 fidx [edx])
; Opens safetensors file, reads 8B hdr_len + JSON header, records every tensor.
; Returns 0 ok, <0 err (HY41_ERR_OPEN if missing).
; ============================================================================
scan_one_shard:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 104                    ; [0..7]=hdr_len, [8..79]=tinfo[9] (72B), [80]=fidx, [88]=map_sz
    mov rbx, rdi                    ; idx
    mov [rsp + 80], edx             ; fidx

    mov rdi, rsi
    xor esi, esi
    xor edx, edx
    mov eax, HY41_SYS_open
    syscall
    test eax, eax
    js .err_open
    mov r12d, eax                   ; fd

    ; Read 8-byte LE header length
    mov edi, r12d
    lea rsi, [rsp + 0]
    mov edx, 8
    xor r10d, r10d
    mov eax, HY41_SYS_pread64
    syscall
    cmp rax, 8
    jne .err_hdr
    mov r13, [rsp + 0]              ; hdr_len
    cmp r13, 2
    jb .err_hdr
    cmp r13, (64 * 1024 * 1024)
    ja .err_hdr

    ; mmap(8 + hdr_len) read-only from fd
    lea rsi, [r13 + 8 + 4095]
    and rsi, ~4095
    mov [rsp + 88], rsi
    xor edi, edi
    mov edx, HY41_PROT_READ
    mov r10d, HY41_MAP_PRIVATE
    mov r8d, r12d
    xor r9d, r9d
    mov eax, HY41_SYS_mmap
    syscall
    test rax, rax
    js .err_hdr
    mov r14, rax                    ; map base
    lea rbp, [r14 + 8]              ; JSON cursor
    lea r15, [r14 + 8 + r13]        ; JSON end

    ; Expect '{'
    mov rdi, rbp
    mov rsi, r15
    call skip_ws
    mov rbp, rax
    cmp rbp, r15
    jae .unmap_ok
    cmp byte [rbp], '{'
    jne .unmap_err
    inc rbp

.top_lp:
    mov rdi, rbp
    mov rsi, r15
    call skip_ws
    mov rbp, rax
    cmp rbp, r15
    jae .unmap_ok
    cmp byte [rbp], '}'
    je .unmap_ok
    cmp byte [rbp], ','
    jne .top_key
    inc rbp
    jmp .top_lp

.top_key:
    mov rdi, rbp
    mov rsi, r15
    call parse_json_str             ; rax=name, rdx=len, rcx=after
    test rcx, rcx
    jz .unmap_err
    push rax                        ; [rsp+8]=name
    push rdx                        ; [rsp+0]=len
    mov rdi, rcx
    mov rsi, r15
    call skip_ws
    cmp rax, r15
    jae .top_pop_err
    cmp byte [rax], ':'
    jne .top_pop_err
    lea rbp, [rax + 1]

    ; Skip "__metadata__"
    mov rdi, [rsp + 8]
    mov rsi, [rsp + 0]
    lea rdx, [k_meta]
    call st_eq
    test eax, eax
    jz .parse_t_obj
    add rsp, 16
    mov rdi, rbp
    mov rsi, r15
    call skip_json_val
    mov rbp, rax
    jmp .top_lp

.parse_t_obj:
    ; Zero tinfo[0..8] (at rsp+16+8 = rsp+24..95)
    xor eax, eax
    mov qword [rsp + 24], rax
    mov qword [rsp + 32], rax
    mov qword [rsp + 40], rax
    mov qword [rsp + 48], rax
    mov qword [rsp + 56], rax
    mov qword [rsp + 64], rax
    mov qword [rsp + 72], rax
    mov qword [rsp + 80], rax
    mov qword [rsp + 88], rax

    mov rdi, rbp
    mov rsi, r15
    call skip_ws
    cmp rax, r15
    jae .top_pop_err
    cmp byte [rax], '{'
    jne .top_pop_err
    lea rbp, [rax + 1]

.fld_lp:
    mov rdi, rbp
    mov rsi, r15
    call skip_ws
    mov rbp, rax
    cmp rbp, r15
    jae .top_pop_err
    cmp byte [rbp], '}'
    je .fld_end
    cmp byte [rbp], ','
    jne .fld_k
    inc rbp
    jmp .fld_lp
.fld_k:
    mov rdi, rbp
    mov rsi, r15
    call parse_json_str             ; rax=fk, rdx=flen, rcx=after
    test rcx, rcx
    jz .top_pop_err
    push rax
    push rdx
    mov rdi, rcx
    mov rsi, r15
    call skip_ws
    cmp rax, r15
    jae .fld_pop_err
    cmp byte [rax], ':'
    jne .fld_pop_err
    lea rbp, [rax + 1]
    mov rdi, rbp
    mov rsi, r15
    call skip_ws
    mov rbp, rax

    ; Check "dtype"
    mov rdi, [rsp + 8]
    mov rsi, [rsp + 0]
    lea rdx, [k_dtype]
    call st_eq
    test eax, eax
    jz .chk_sh
    add rsp, 16
    mov rdi, rbp
    mov rsi, r15
    call parse_json_str
    test rcx, rcx
    jz .top_pop_err
    mov rbp, rcx
    mov rdi, rax
    mov rsi, rdx
    call parse_dtype
    mov [rsp + 88], rax             ; tinfo[8] = dtype
    jmp .fld_lp

.chk_sh:
    mov rdi, [rsp + 8]
    mov rsi, [rsp + 0]
    lea rdx, [k_shape]
    call st_eq
    test eax, eax
    jz .chk_off
    add rsp, 16
    cmp byte [rbp], '['
    jne .top_pop_err
    inc rbp
    xor r8d, r8d                    ; ndim
.sh_lp:
    mov rdi, rbp
    mov rsi, r15
    call skip_ws
    mov rbp, rax
    cmp byte [rbp], ']'
    je .sh_done
    cmp byte [rbp], ','
    jne .sh_num
    inc rbp
    jmp .sh_lp
.sh_num:
    push r8
    mov rdi, rbp
    mov rsi, r15
    call parse_u64
    pop r8
    mov rbp, rdx
    cmp r8d, 5
    jae .sh_lp
    mov [rsp + 48 + r8*8], rax      ; tinfo[3+ndim]
    inc r8d
    jmp .sh_lp
.sh_done:
    inc rbp
    mov [rsp + 40], r8              ; tinfo[2] = ndim
    jmp .fld_lp

.chk_off:
    mov rdi, [rsp + 8]
    mov rsi, [rsp + 0]
    lea rdx, [k_data_offsets]
    call st_eq
    test eax, eax
    jz .fld_skip
    add rsp, 16
    cmp byte [rbp], '['
    jne .top_pop_err
    inc rbp
    mov rdi, rbp
    mov rsi, r15
    call skip_ws
    mov rdi, rax
    mov rsi, r15
    call parse_u64
    mov r8, rax                     ; start
    mov rdi, rdx
    mov rsi, r15
    call skip_ws
    cmp byte [rax], ','
    jne .top_pop_err
    inc rax
    mov rdi, rax
    mov rsi, r15
    call skip_ws
    mov rdi, rax
    mov rsi, r15
    call parse_u64
    mov r9, rax                     ; end
    mov rdi, rdx
    mov rsi, r15
    call skip_ws
    cmp byte [rax], ']'
    jne .top_pop_err
    lea rbp, [rax + 1]
    lea rax, [r13 + 8]
    add rax, r8                     ; abs file_off = 8 + hdr_len + start
    sub r9, r8                      ; byte_len = end - start
    mov [rsp + 24], rax             ; tinfo[0]
    mov [rsp + 32], r9              ; tinfo[1]
    jmp .fld_lp

.fld_skip:
    add rsp, 16
    mov rdi, rbp
    mov rsi, r15
    call skip_json_val
    mov rbp, rax
    jmp .fld_lp

.fld_end:
    inc rbp                         ; skip '}'
    pop rdx                         ; nlen
    pop rsi                         ; name
    mov rdi, rbx
    lea rcx, [rsp + 8]              ; &tinfo[0]
    mov r8d, [rsp + 80]             ; fidx
    call record_tensor
    jmp .top_lp

.fld_pop_err:
    add rsp, 16
.top_pop_err:
    add rsp, 16
.unmap_err:
    mov rdi, r14
    mov rsi, [rsp + 88]
    mov eax, HY41_SYS_munmap
    syscall
.err_hdr:
    mov edi, r12d
    mov eax, HY41_SYS_close
    syscall
    mov eax, HY41_ERR_HEADER
    jmp .ret
.unmap_ok:
    mov rdi, r14
    mov rsi, [rsp + 88]
    mov eax, HY41_SYS_munmap
    syscall
    mov edi, r12d
    mov eax, HY41_SYS_close
    syscall
    xor eax, eax
    jmp .ret
.err_open:
    mov eax, HY41_ERR_OPEN
.ret:
    add rsp, 104
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; i32 hy41_scan_pack_dir(Hy41PackIndex *idx [rdi], const char *pack_dir [rsi])
; ============================================================================
hy41_scan_pack_dir:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 536                    ; [0..511]=path
    mov rbx, rdi                    ; idx
    mov r12, rsi                    ; pack_dir

    ; Zero idx
    mov rdi, rbx
    xor eax, eax
    mov rcx, Hy41PackIndex_size
    shr rcx, 3
    rep stosq
    mov rcx, Hy41PackIndex_size
    and rcx, 7
    rep stosb

    ; Copy pack_dir (max 511 chars)
    lea rdi, [rbx + Hy41PackIndex.pack_dir]
    mov rsi, r12
    mov ecx, 511
.cp_d:
    mov al, [rsi]
    mov [rdi], al
    test al, al
    jz .init_lyrs
    inc rsi
    inc rdi
    dec ecx
    jnz .cp_d
    mov byte [rdi], 0

.init_lyrs:
    ; Initialize static per-layer geometry (sparse_slot, swa_slot, heads, engram_slot)
    xor ecx, ecx
.il_lp:
    cmp ecx, HY41_N_LAYERS
    jae .scan_cfg
    imul rbp, rcx, Hy41Layer_size
    lea rbp, [rbx + Hy41PackIndex.layers + rbp]
    mov [rbp + Hy41Layer.layer_idx], ecx
    lea r8, [hy41_sparse_slot_tbl]
    mov eax, [r8 + rcx*4]
    mov [rbp + Hy41Layer.sparse_slot], eax
    lea r8, [hy41_swa_slot_tbl]
    mov edx, [r8 + rcx*4]
    mov [rbp + Hy41Layer.swa_slot], edx
    test eax, eax
    js .il_swa
    mov dword [rbp + Hy41Layer.is_sparse], 1
    mov dword [rbp + Hy41Layer.n_heads], HY41_SPARSE_HEADS
    mov dword [rbp + Hy41Layer.log2_heads], 5
    jmp .il_eng
.il_swa:
    mov dword [rbp + Hy41Layer.is_sparse], 0
    mov dword [rbp + Hy41Layer.n_heads], HY41_SWA_HEADS
    mov dword [rbp + Hy41Layer.log2_heads], 6
.il_eng:
    mov dword [rbp + Hy41Layer.engram_slot], -1
    cmp ecx, 1
    jne .ie1
    mov dword [rbp + Hy41Layer.engram_slot], 0
    jmp .il_nx
.ie1:
    cmp ecx, 11
    jne .ie2
    mov dword [rbp + Hy41Layer.engram_slot], 1
    jmp .il_nx
.ie2:
    cmp ecx, 21
    jne .ie3
    mov dword [rbp + Hy41Layer.engram_slot], 2
    jmp .il_nx
.ie3:
    cmp ecx, 31
    jne .il_nx
    mov dword [rbp + Hy41Layer.engram_slot], 3
.il_nx:
    inc ecx
    jmp .il_lp

.scan_cfg:
    mov rdi, rbx
    lea rsi, [rbx + Hy41PackIndex.pack_dir]
    call parse_config_engram_primes

    ; 1. model-globals.safetensors (fidx = 0xFFFF)
    lea rdi, [rsp]
    lea rsi, [rbx + Hy41PackIndex.pack_dir]
    lea rdx, [s_globals_st]
    mov ecx, -1
    xor r8d, r8d
    call build_path
    mov rdi, rbx
    lea rsi, [rsp]
    mov edx, 0xFFFF
    call scan_one_shard
    test eax, eax
    js .ret

    ; 2. model-trunk-00..41.safetensors (fidx = 100 + L)
    xor r13d, r13d
.tr_lp:
    cmp r13d, HY41_N_LAYERS
    jae .scan_moe
    lea rdi, [rsp]
    lea rsi, [rbx + Hy41PackIndex.pack_dir]
    lea rdx, [s_trunk_pfx]
    mov ecx, r13d
    lea r8, [s_st_ext]
    call build_path
    mov rdi, rbx
    lea rsi, [rsp]
    lea edx, [r13 + 100]
    call scan_one_shard
    test eax, eax
    js .tr_skip
    inc dword [rbx + Hy41PackIndex.n_layers_found]
.tr_skip:
    inc r13d
    jmp .tr_lp

.scan_moe:
    ; 3. model-layer-01..41.safetensors (fidx = L)
    mov r13d, 1
.ml_lp:
    cmp r13d, HY41_N_LAYERS
    jae .scan_eng
    lea rdi, [rsp]
    lea rsi, [rbx + Hy41PackIndex.pack_dir]
    lea rdx, [s_layer_pfx]
    mov ecx, r13d
    lea r8, [s_st_ext]
    call build_path
    mov rdi, rbx
    lea rsi, [rsp]
    mov edx, r13d
    call scan_one_shard
    inc r13d
    jmp .ml_lp

.scan_eng:
    ; 4. engram-layer-{01,11,21,31}.safetensors (fidx = 200 + slot)
    xor r13d, r13d
.eg_lp:
    cmp r13d, 4
    jae .scan_dfly
    lea r9, [hy41_engram_layers]
    mov ecx, [r9 + r13*4]
    lea rdi, [rsp]
    lea rsi, [rbx + Hy41PackIndex.pack_dir]
    lea rdx, [s_engram_pfx]
    lea r8, [s_st_ext]
    call build_path
    mov rdi, rbx
    lea rsi, [rsp]
    lea edx, [r13 + 200]
    call scan_one_shard
    test eax, eax
    js .eg_nx
    inc dword [rbx + Hy41PackIndex.n_engram_found]
.eg_nx:
    inc r13d
    jmp .eg_lp

    ; 5. Optional model-dfly.safetensors (fidx = 300)
.scan_dfly:
    lea rdi, [rsp]
    lea rsi, [rbx + Hy41PackIndex.pack_dir]
    lea rdx, [s_dfly_st]
    mov ecx, -1
    xor r8d, r8d
    call build_path
    mov rdi, rbx
    lea rsi, [rsp]
    mov edx, 300
    call scan_one_shard
    test eax, eax
    js .finalize_rg
    mov dword [rbx + Hy41PackIndex.dfly + Hy41DflyIndex.present], 1
    ; Populate target_layer = [25, 29, 33, 37, 41]
    xor ecx, ecx
    lea r9, [hy41_dfly_targets]
.dft_lp:
    cmp ecx, HY41_DFLY_LAYERS
    jae .finalize_rg
    mov eax, [r9 + rcx*4]
    imul rdx, rcx, Hy41DflyLayer_size
    mov [rbx + Hy41PackIndex.dfly + Hy41DflyIndex.layers + rdx + Hy41DflyLayer.target_layer], eax
    inc ecx
    jmp .dft_lp

.finalize_rg:
    ; Detect trunk_n from L0 q_a_proj.rate_n (80 for 2.25bpw, 96 for 4bpw)
    movzx eax, word [rbx + Hy41PackIndex.layers + Hy41Layer.q_a_proj + Hy41StqLin.rate_n]
    mov [rbx + Hy41PackIndex.trunk_n], eax

    ; Compute expert_start, per-expert byte sizes, and max_rec_bytes across L1..41
    xor r14d, r14d                  ; max_rec_bytes
    mov r13d, 1
.fr_lp:
    cmp r13d, HY41_N_LAYERS
    jae .fr_done
    imul rbp, r13, Hy41Layer_size
    lea rbp, [rbx + Hy41PackIndex.layers + rbp]
    xor r15d, r15d                  ; running expert_start
    xor ecx, ecx                    ; g = 0..n_rate_groups-1
.rg_lp:
    cmp ecx, [rbp + Hy41Layer.n_rate_groups]
    jae .fr_nx
    imul rax, rcx, Hy41RateGroup_size
    lea r8, [rbp + Hy41Layer.rate_groups + rax]
    mov [r8 + Hy41RateGroup.expert_start], r15w
    movzx edx, word [r8 + Hy41RateGroup.expert_count]
    add r15d, edx

    ; gate_rec_bytes = n_gate * 18432 (48*96*2*2)
    movzx eax, word [r8 + Hy41RateGroup.n_gate]
    imul eax, eax, HY41_TRELLIS_BYTES_PER_N
    mov [r8 + Hy41RateGroup.gate_rec_bytes], eax
    mov r9d, eax                    ; up_dst_off = gate_rec_bytes (256B aligned already)
    mov [r8 + Hy41RateGroup.up_dst_off], r9d

    movzx eax, word [r8 + Hy41RateGroup.n_up]
    imul eax, eax, HY41_TRELLIS_BYTES_PER_N
    mov [r8 + Hy41RateGroup.up_rec_bytes], eax
    add r9d, eax                    ; dn_dst_off
    mov [r8 + Hy41RateGroup.dn_dst_off], r9d

    movzx eax, word [r8 + Hy41RateGroup.n_dn]
    imul eax, eax, HY41_TRELLIS_BYTES_PER_N
    mov [r8 + Hy41RateGroup.dn_rec_bytes], eax
    add r9d, eax                    ; total_rec_bytes
    mov [r8 + Hy41RateGroup.total_rec_bytes], r9d
    cmp r9d, r14d
    cmova r14d, r9d

    inc ecx
    jmp .rg_lp
.fr_nx:
    inc r13d
    jmp .fr_lp

.fr_done:
    add r14d, 4095
    and r14d, ~4095                 ; 4K-aligned slot stride for WsEngine
    mov [rbx + Hy41PackIndex.max_rec_bytes], r14d
    xor eax, eax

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
; i32 hy41_build_ws_recs(const Hy41PackIndex *idx [rdi], WsRecDesc *recs [rsi],
;                        u8 *expert_grp_tbl [rdx])
; Populates 41 * 512 = 20,992 WsRecDesc entries (rec_id = (L - 1)*512 + e)
; and expert_grp_tbl[L*512 + e] = g. Returns 0 on success.
; ============================================================================
hy41_build_ws_recs:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                    ; idx
    mov r12, rsi                    ; recs
    mov r13, rdx                    ; expert_grp_tbl

    mov r14d, 1                     ; L = 1..41
.l_lp:
    cmp r14d, HY41_N_LAYERS
    jae .ok
    imul rbp, r14, Hy41Layer_size
    lea rbp, [rbx + Hy41PackIndex.layers + rbp]
    xor r15d, r15d                  ; g = 0..n_rate_groups-1
.g_lp:
    cmp r15d, [rbp + Hy41Layer.n_rate_groups]
    jae .l_nx
    imul rax, r15, Hy41RateGroup_size
    lea r8, [rbp + Hy41Layer.rate_groups + rax]
    movzx r9d, word [r8 + Hy41RateGroup.expert_start]
    movzx r10d, word [r8 + Hy41RateGroup.expert_count]
    xor ecx, ecx                    ; local idx k = 0..E_g-1
.e_lp:
    cmp ecx, r10d
    jae .g_nx
    lea eax, [r9 + rcx]             ; global expert eid = expert_start + k
    cmp eax, HY41_N_EXPERTS
    jae .g_nx
    ; expert_grp_tbl[L * 512 + eid] = g
    mov edx, r14d
    shl edx, 9
    add edx, eax
    mov [r13 + rdx], r15b

    ; rec_id = (L - 1) * 512 + eid
    lea edx, [r14 - 1]
    shl edx, 9
    add edx, eax
    shl rdx, 6                      ; * 64 (WsRecDesc_size)
    lea rdi, [r12 + rdx]

    ; seg 0 = gate
    mov eax, [r8 + Hy41RateGroup.gate_rec_bytes]
    imul r11, rcx, 1
    imul r11, rax
    add r11, [r8 + Hy41RateGroup.gate_tr_off]
    mov [rdi + WsRecDesc.seg_off + 0], r11
    mov [rdi + WsRecDesc.seg_len + 0], eax
    mov dword [rdi + WsRecDesc.seg_dst_off + 0], 0

    ; seg 1 = up
    mov eax, [r8 + Hy41RateGroup.up_rec_bytes]
    mov r11, rcx
    imul r11, rax
    add r11, [r8 + Hy41RateGroup.up_tr_off]
    mov [rdi + WsRecDesc.seg_off + 8], r11
    mov [rdi + WsRecDesc.seg_len + 4], eax
    mov eax, [r8 + Hy41RateGroup.up_dst_off]
    mov [rdi + WsRecDesc.seg_dst_off + 4], eax

    ; seg 2 = down
    mov eax, [r8 + Hy41RateGroup.dn_rec_bytes]
    mov r11, rcx
    imul r11, rax
    add r11, [r8 + Hy41RateGroup.dn_tr_off]
    mov [rdi + WsRecDesc.seg_off + 16], r11
    mov [rdi + WsRecDesc.seg_len + 8], eax
    mov eax, [r8 + Hy41RateGroup.dn_dst_off]
    mov [rdi + WsRecDesc.seg_dst_off + 8], eax

    ; seg 3 unused
    mov qword [rdi + WsRecDesc.seg_off + 24], 0
    mov dword [rdi + WsRecDesc.seg_len + 12], 0
    mov dword [rdi + WsRecDesc.seg_dst_off + 12], 0

    inc ecx
    jmp .e_lp
.g_nx:
    inc r15d
    jmp .g_lp
.l_nx:
    inc r14d
    jmp .l_lp

.ok:
    xor eax, eax
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

section .note.GNU-stack noalloc noexec nowrite progbits
