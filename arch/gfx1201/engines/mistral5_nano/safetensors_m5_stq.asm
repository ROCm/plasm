; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/safetensors_m5_stq.asm — Zero-Libc Mistral 5 STQ Loader
;
; Supports mistral5_stq_v1 checkpoints for BOTH:
;   - NemoChonk-Nano-95B-A7B STQ (2bpw / 2.75bpw, D=3072, 44+1 layers)
;   - NemoChonk-Flash-422B-A24B STQ (2.4bpw, D=5632, 56+1 layers)
;
; Loads FAST6-G1 dense/embed/output weights, BF16/F32 norms/router/indexer
; weights, and ragged-H PAIR1 routed MoE experts directly from multi-shard
; consolidated-00001..NN.safetensors with zero repacking.
;
; Placement:
;   - Auto 100% resident in VRAM/unified memory when weights fit the budget
;   - Strict 2-hop WsEngine (WS_MODE_SSD_TO_RAM_TO_VRAM or WS_MODE_RAM_TO_VRAM)
;     on discrete GPUs, or WS_MODE_SSD_TO_UNIFIED on unified-memory APUs
; ============================================================================
bits 64
default rel

%include "kfd_consts.inc"
%include "m5_consts.inc"
%include "weight_stream_consts.inc"
%include "fast_dense_tables.inc"
%include "stq_tables.inc"

extern kfd_mgpu_alloc_vram
extern kfd_mgpu_alloc_gtt
extern kfd_mgpu_alloc_raw
extern kfd_mgpu_alloc_shared
extern kfd_mgpu_upload
extern kfd_print_str
extern kfd_print_hex64

extern g_m5_cfg
extern g_m5_tp
extern g_m5_layers
extern g_m5_globals
extern g_m5_layer_flags
extern ro_m5_layer_flags
extern g_ws_no_stream
extern g_ws_vram_gb_opt
extern g_ws_ram_gb_opt
extern g_ws_mode_opt
extern g_ws_odirect_opt
extern g_ws_active
extern g_ws_pool_a_slots
extern g_ws_pool_a_va
extern g_ws_pool_b_va
extern g_ws_ptr_table

%ifndef SYS_fstat
%define SYS_fstat           5
%endif
%ifndef SYS_pread64
%define SYS_pread64         17
%endif
%ifndef KFD_MEM_USERPTR
%define KFD_MEM_USERPTR     0x00000004
%endif
%ifndef MAP_PRIVATE
%define MAP_PRIVATE         2
%endif
%ifndef MAP_ANONYMOUS
%define MAP_ANONYMOUS       0x20
%endif

%define ST_DTYPE_UNK        0
%define ST_DTYPE_BF16       1
%define ST_DTYPE_F32        2
%define ST_DTYPE_F16        3
%define ST_DTYPE_I8         4
%define ST_DTYPE_I16        5
%define ST_DTYPE_U32        6
%define ST_DTYPE_U16        7
%define ST_DTYPE_I32        8

%define STQ_MAX_SHARDS      160
%define STQ_MAX_GROUPS      128
%define STQ_JSON_MAX        65536
%define STQ_STAGE_BYTES     (64 << 20)
%define STQ_SLAB_BYTES      (128 << 20)

; Host tensor record (32 bytes)
struc SRec
    .ptr:       resq 1
    .file_off:  resq 1
    .len:       resd 1
    .dtype:     resd 1
    .shard_idx: resd 1
    ._pad:      resd 1
endstruc

; Host FAST6-G1 linear record (2 x SRec = 64 bytes)
struc SFast6
    .w:         resb SRec_size
    .sc:        resb SRec_size
endstruc

; Per-layer host tensor table (non-expert)
struc SLayer
    .attn_norm:         resb SRec_size
    .attn_read:         resb SRec_size
    .attn_write:        resb SRec_size
    .attn_ret:          resb SRec_size
    .ffn_norm:          resb SRec_size
    .ffn_read:          resb SRec_size
    .ffn_write:         resb SRec_size
    .ffn_ret:           resb SRec_size
    .wq:                resb SFast6_size
    .wk:                resb SFast6_size
    .wv:                resb SFast6_size
    .wo:                resb SFast6_size
    .wo_gate:           resb SFast6_size
    .w_decay:           resb SFast6_size
    .w_beta:            resb SFast6_size
    .q_conv1d:          resb SRec_size
    .k_conv1d:          resb SRec_size
    .v_conv1d:          resb SRec_size
    .decay_a_log:       resb SRec_size
    .decay_dt_bias:     resb SRec_size
    .o_norm:            resb SRec_size
    .idx_q_norm_w:      resb SRec_size
    .idx_q_norm_b:      resb SRec_size
    .idx_wq_b:          resb SFast6_size
    .idx_wk:            resb SRec_size
    .idx_k_norm_w:      resb SRec_size
    .idx_k_norm_b:      resb SRec_size
    .idx_weights_proj:  resb SRec_size
    .ffn_w1:            resb SFast6_size
    .ffn_w2:            resb SFast6_size
    .sc_read:           resb SRec_size
    .sc_pre_norm:       resb SRec_size
    .gate_w:            resb SRec_size
    .router_biases:     resb SRec_size
    .down_proj:         resb SFast6_size
    .latent_norm:       resb SRec_size
    .up_proj:           resb SFast6_size
endstruc

; Per-group PAIR1 expert tensors (6 x SRec = 192 bytes)
struc SGroup
    .w1_tr:     resb SRec_size
    .w1_suh:    resb SRec_size
    .w1_svh:    resb SRec_size
    .w2_tr:     resb SRec_size
    .w2_suh:    resb SRec_size
    .w2_svh:    resb SRec_size
endstruc

; Per-record 2-hop SSD descriptor exported to main.asm m5_ws_init (32 bytes)
struc StqWsRec
    .w1_off:        resq 1
    .w2_off:        resq 1
    .w1_len:        resd 1
    .w2_len:        resd 1
    .w2_slot_off:   resd 1
    .shard_idx:     resd 1
endstruc

section .rodata

align 64
stq_fd_tables_blob:
    FD_EMIT_GPU_TABLES

align 64
stq_pair1_table_blob:
    STQ_EMIT_PAIR1_GPU_TABLE

; JSON keys for params.json
k_pack:         db '"sushi_mistral5_pack"',0
k_dim:          db '"dim"',0
k_hidden:       db '"hidden_dim"',0
k_n_heads:      db '"n_heads"',0
k_pattern:      db '"hybrid_layer_pattern"',0
k_gdp:          db '"gdp"',0
k_n_qk_heads:   db '"n_qk_heads"',0
k_lower_bound:  db '"lower_bound"',0
k_dsa:          db '"dsa"',0
k_moe:          db '"moe"',0
k_exp_hidden:   db '"expert_hidden_dim"',0
k_exp_latent:   db '"expert_latent_dim"',0
k_bias_space:   db '"router_bias_space"',0
k_mtp:          db '"mtp"',0
k_shortcut_moe: db '"shortcut_moe"',0
k_window:       db '"window"',0
k_tile_order:   db '"tile_order"',0
s_params_rel:   db '/params.json',0
s_cons_pfx:     db '/consolidated-',0
s_st_ext:       db '.safetensors',0

; Global tensor names
sg_tok_w:       db 'tok_embeddings.weight'
sg_tok_sc:      db 'tok_embeddings.scales'
sg_wread:       db 'wide_residual_readout.read_logit'
sg_norm:        db 'norm.weight'
sg_out_w:       db 'output.weight'
sg_out_sc:      db 'output.scales'
sg_mtp_ne:      db 'mtp_norm_e.weight'
sg_mtp_nh:      db 'mtp_norm_h.weight'
sg_mtp_n:       db 'mtp_norm.weight'
sg_mtp_w:       db 'mtp_linear.weight'
sg_mtp_sc:      db 'mtp_linear.scales'

; Layer tensor suffixes
sl_anorm:       db 'attention_norm.weight'
sl_aread:       db 'attention_connection.reader.read_logit'
sl_awrite:      db 'attention_connection.writer.write_logit'
sl_aret:        db 'attention_connection.writer.discount.retention_logit'
sl_fnorm:       db 'ffn_norm.weight'
sl_fread:       db 'ffn_connection.reader.read_logit'
sl_fwrite:      db 'ffn_connection.writer.write_logit'
sl_fret:        db 'ffn_connection.writer.discount.retention_logit'
sl_wq_w:        db 'attention.wq.weight'
sl_wq_sc:       db 'attention.wq.scales'
sl_wk_w:        db 'attention.wk.weight'
sl_wk_sc:       db 'attention.wk.scales'
sl_wv_w:        db 'attention.wv.weight'
sl_wv_sc:       db 'attention.wv.scales'
sl_wo_w:        db 'attention.wo.weight'
sl_wo_sc:       db 'attention.wo.scales'
sl_wg_w:        db 'attention.wo_gate.weight'
sl_wg_sc:       db 'attention.wo_gate.scales'
sl_wdec_w:      db 'attention.w_decay.weight'
sl_wdec_sc:     db 'attention.w_decay.scales'
sl_wbet_w:      db 'attention.w_beta.weight'
sl_wbet_sc:     db 'attention.w_beta.scales'
sl_qc:          db 'attention.q_conv1d.weight'
sl_kc:          db 'attention.k_conv1d.weight'
sl_vc:          db 'attention.v_conv1d.weight'
sl_alog:        db 'attention.decay.A_log'
sl_dtb:         db 'attention.decay.dt_bias'
sl_onorm:       db 'attention.o_norm.weight'
sl_iqnw:        db 'attention.indexer.q_input_norm.weight'
sl_iqnb:        db 'attention.indexer.q_input_norm.bias'
sl_iwqb_w:      db 'attention.indexer.wq_b.weight'
sl_iwqb_sc:     db 'attention.indexer.wq_b.scales'
sl_iwk:         db 'attention.indexer.wk.weight'
sl_iknw:        db 'attention.indexer.k_norm.weight'
sl_iknb:        db 'attention.indexer.k_norm.bias'
sl_iwp:         db 'attention.indexer.weights_proj.weight'
sl_dw1_w:       db 'ffn.ffn.w1.weight'
sl_dw1_sc:      db 'ffn.ffn.w1.scales'
sl_dw2_w:       db 'ffn.ffn.w2.weight'
sl_dw2_sc:      db 'ffn.ffn.w2.scales'
sl_sw1_w:       db 'shared_experts.w1.weight'
sl_sw1_sc:      db 'shared_experts.w1.scales'
sl_sw2_w:       db 'shared_experts.w2.weight'
sl_sw2_sc:      db 'shared_experts.w2.scales'
sl_scrd:        db 'shortcut_moe_reader.read_logit'
sl_scpn:        db 'shortcut_moe_pre_norm.weight'
sl_gate:        db 'gate.weight'
sl_rbias:       db 'router_biases'
sl_dproj_w:     db 'routed_expert_down_proj.weight'
sl_dproj_sc:    db 'routed_expert_down_proj.scales'
sl_lnorm:       db 'routed_expert_norm.weight'
sl_uproj_w:     db 'routed_expert_up_proj.weight'
sl_uproj_sc:    db 'routed_expert_up_proj.scales'

align 8
%macro STBL 3
    dq %1
    dd %2
    dd %3
%endmacro

stq_layer_suffix_tbl:
    STBL sl_anorm,    21, SLayer.attn_norm
    STBL sl_aread,    38, SLayer.attn_read
    STBL sl_awrite,   39, SLayer.attn_write
    STBL sl_aret,     52, SLayer.attn_ret
    STBL sl_fnorm,    15, SLayer.ffn_norm
    STBL sl_fread,    32, SLayer.ffn_read
    STBL sl_fwrite,   33, SLayer.ffn_write
    STBL sl_fret,     46, SLayer.ffn_ret
    STBL sl_wq_w,     19, SLayer.wq + SFast6.w
    STBL sl_wq_sc,    19, SLayer.wq + SFast6.sc
    STBL sl_wk_w,     19, SLayer.wk + SFast6.w
    STBL sl_wk_sc,    19, SLayer.wk + SFast6.sc
    STBL sl_wv_w,     19, SLayer.wv + SFast6.w
    STBL sl_wv_sc,    19, SLayer.wv + SFast6.sc
    STBL sl_wo_w,     19, SLayer.wo + SFast6.w
    STBL sl_wo_sc,    19, SLayer.wo + SFast6.sc
    STBL sl_wg_w,     24, SLayer.wo_gate + SFast6.w
    STBL sl_wg_sc,    24, SLayer.wo_gate + SFast6.sc
    STBL sl_wdec_w,   24, SLayer.w_decay + SFast6.w
    STBL sl_wdec_sc,  24, SLayer.w_decay + SFast6.sc
    STBL sl_wbet_w,   23, SLayer.w_beta + SFast6.w
    STBL sl_wbet_sc,  23, SLayer.w_beta + SFast6.sc
    STBL sl_qc,       25, SLayer.q_conv1d
    STBL sl_kc,       25, SLayer.k_conv1d
    STBL sl_vc,       25, SLayer.v_conv1d
    STBL sl_alog,     21, SLayer.decay_a_log
    STBL sl_dtb,      23, SLayer.decay_dt_bias
    STBL sl_onorm,    23, SLayer.o_norm
    STBL sl_iqnw,     37, SLayer.idx_q_norm_w
    STBL sl_iqnb,     35, SLayer.idx_q_norm_b
    STBL sl_iwqb_w,   29, SLayer.idx_wq_b + SFast6.w
    STBL sl_iwqb_sc,  29, SLayer.idx_wq_b + SFast6.sc
    STBL sl_iwk,      27, SLayer.idx_wk
    STBL sl_iknw,     31, SLayer.idx_k_norm_w
    STBL sl_iknb,     29, SLayer.idx_k_norm_b
    STBL sl_iwp,      37, SLayer.idx_weights_proj
    STBL sl_dw1_w,    17, SLayer.ffn_w1 + SFast6.w
    STBL sl_dw1_sc,   17, SLayer.ffn_w1 + SFast6.sc
    STBL sl_dw2_w,    17, SLayer.ffn_w2 + SFast6.w
    STBL sl_dw2_sc,   17, SLayer.ffn_w2 + SFast6.sc
    STBL sl_sw1_w,    24, SLayer.ffn_w1 + SFast6.w
    STBL sl_sw1_sc,   24, SLayer.ffn_w1 + SFast6.sc
    STBL sl_sw2_w,    24, SLayer.ffn_w2 + SFast6.w
    STBL sl_sw2_sc,   24, SLayer.ffn_w2 + SFast6.sc
    STBL sl_scrd,     30, SLayer.sc_read
    STBL sl_scpn,     28, SLayer.sc_pre_norm
    STBL sl_gate,     11, SLayer.gate_w
    STBL sl_rbias,    13, SLayer.router_biases
    STBL sl_dproj_w,  30, SLayer.down_proj + SFast6.w
    STBL sl_dproj_sc, 30, SLayer.down_proj + SFast6.sc
    STBL sl_lnorm,    25, SLayer.latent_norm
    STBL sl_uproj_w,  28, SLayer.up_proj + SFast6.w
    STBL sl_uproj_sc, 28, SLayer.up_proj + SFast6.sc
    dq 0, 0

m_stq_hdr:      db '[m5-stq] indexing consolidated safetensors shards...',10,0
m_stq_sh:       db '[m5-stq] shards=',0
m_stq_dim:      db ' dim=',0
m_stq_lay:      db ' layers=',0
m_stq_moe:      db ' moe=',0
m_stq_res:      db ' experts=resident',10,0
m_stq_ws_r2v:   db ' experts=ws-ram2vram-slru',10,0
m_stq_ws_s2r:   db ' experts=ws-ssd2ram2vram-slru',10,0
m_stq_ws_uni:   db ' experts=ws-ssd2unified-slru',10,0
m_stq_done:     db '[m5-stq] weight load complete',10,0
m_stq_fatal:    db '[m5-stq] FATAL loader error=0x',0
m_stq_nl:       db 10,0

section .bss
alignb 64

global g_stq_shard_fds
global g_stq_n_shards
global g_stq_ws_recs

g_stq_n_shards:     resd 1
                    resd 1
g_stq_shard_fds:    resd STQ_MAX_SHARDS
stq_shard_bases:    resq STQ_MAX_SHARDS
stq_shard_sizes:    resq STQ_MAX_SHARDS
stq_shard_data_off: resq STQ_MAX_SHARDS

; Dynamic layer routing maps parsed from hybrid_layer_pattern
g_stq_ckpt_to_layer: resb M5_MAX_SUBLAYERS
g_stq_layer_to_gdp:  resb M5_MAX_TOTAL_LAYERS
g_stq_layer_to_dsa:  resb M5_MAX_TOTAL_LAYERS
g_stq_layer_to_moe:  resb M5_MAX_TOTAL_LAYERS

; Host tensor tables
hs_tok:             resb SFast6_size
hs_wread:           resb SRec_size
hs_norm:            resb SRec_size
hs_out:             resb SFast6_size
hs_mtp_ne:          resb SRec_size
hs_mtp_nh:          resb SRec_size
hs_mtp_n:           resb SRec_size
hs_mtp_lin:         resb SFast6_size
hs_layers:          resb M5_MAX_TOTAL_LAYERS * SLayer_size
hs_p1meta:          resb M5_MAX_MOE_TOTAL * SRec_size
hs_groups:          resb M5_MAX_MOE_TOTAL * STQ_MAX_GROUPS * SGroup_size

; Exported per-record 2-hop SSD descriptor table
alignb 64
g_stq_ws_recs:      resb M5_WS_MAX_RECORDS * StqWsRec_size

; Loader scratch
stq_json_buf:       resb STQ_JSON_MAX
stq_path_buf:       resb 1024
stq_stat_buf:       resb 144
stq_num_buf:        resb 32
stq_stage_buf:      resq 1
stq_cur_rank:       resd 1
stq_cur_shard:      resd 1
stq_vram_bgt:       resq 1
stq_vram_used:      resq 1
stq_vram_ptr:       resq 1
stq_vram_end:       resq 1
stq_tot_exp_tr:     resq 1
stq_tot_exp_sc:     resq 1
stq_max_slot_sz:    resq 1

; Per-layer temporary M5ExpDesc staging [512 * 64 = 32 KiB]
alignb 64
stq_desc_stage:     resb M5_N_EXPERTS * M5_EXP_DESC_BYTES

section .text
global m5_probe_config
global m5_stq_load_model

; ----------------------------------------------------------------------------
; Tiny utilities (SysV ABI compliant)
; ----------------------------------------------------------------------------
stq_fatal:
    push rdi
    lea rdi, [m_stq_fatal]
    call kfd_print_str
    pop rdi
    call kfd_print_hex64
    lea rdi, [m_stq_nl]
    call kfd_print_str
    mov edi, 1
    mov eax, 231
    syscall

stq_print_u64:
    push rbx
    lea rsi, [stq_num_buf + 30]
    mov byte [rsi + 1], 0
    mov rax, rdi
    mov rbx, 10
    test rax, rax
    jnz .lp
    mov byte [rsi], '0'
    mov rdi, rsi
    call kfd_print_str
    pop rbx
    ret
.lp:
    xor edx, edx
    div rbx
    add dl, '0'
    mov [rsi], dl
    dec rsi
    test rax, rax
    jnz .lp
    lea rdi, [rsi + 1]
    call kfd_print_str
    pop rbx
    ret

; stq_words_for_k(edi=K) -> eax = 24*(K/128) + 2*((K/128 + 3)/4)
stq_words_for_k:
    mov eax, edi
    shr eax, 7                  ; G = K / 128
    imul ecx, eax, 24           ; 24 * G
    add eax, 3
    shr eax, 2                  ; ceil(G / 4)
    shl eax, 1                  ; 2 * ceil(G / 4)
    add eax, ecx
    ret

; stq_mem_eq(rdi=a, rsi=b, rcx=len) -> ZF=1 if equal
stq_mem_eq:
    push rdi
    push rsi
    push rcx
    repe cmpsb
    pop rcx
    pop rsi
    pop rdi
    ret

; stq_parse_uint(rsi=ptr, rcx=end) -> rax=val, rsi=after digits, edx=n_digits
stq_parse_uint:
    xor eax, eax
    xor edx, edx
.lp:
    cmp rsi, rcx
    jae .dn
    movzx r8d, byte [rsi]
    sub r8d, '0'
    cmp r8d, 9
    ja .dn
    imul rax, rax, 10
    add rax, r8
    inc rsi
    inc edx
    jmp .lp
.dn:
    ret

; stq_skip_ws(rsi=ptr, rcx=end) -> rsi
stq_skip_ws:
.lp:
    cmp rsi, rcx
    jae .dn
    mov al, [rsi]
    cmp al, ' '
    je .adv
    cmp al, 9
    je .adv
    cmp al, 10
    je .adv
    cmp al, 13
    jne .dn
.adv:
    inc rsi
    jmp .lp
.dn:
    ret

; stq_find_substr(rdi=buf, rsi=end, rdx=needle_cstr) -> rax=ptr after needle or 0
stq_find_substr:
    push rbx
    push r12
    mov rbx, rdx
    ; compute needle len in r8
    xor r8d, r8d
.nl:
    cmp byte [rbx + r8], 0
    je .n_ok
    inc r8
    jmp .nl
.n_ok:
    mov r9, rdi
.scan:
    lea rax, [r9 + r8]
    cmp rax, rsi
    ja .nf
    mov rdi, r9
    mov r12, rsi
    mov rsi, rbx
    mov rcx, r8
    call stq_mem_eq
    mov rsi, r12
    je .hit
    inc r9
    jmp .scan
.hit:
    lea rax, [r9 + r8]
    pop r12
    pop rbx
    ret
.nf:
    xor eax, eax
    pop r12
    pop rbx
    ret

; stq_find_json_val(rdi=buf, rsi=end, rdx=quoted_key_cstr) -> rax=val_ptr or 0
stq_find_json_val:
    push r12
    mov r12, rsi
    call stq_find_substr
    test rax, rax
    jz .nf
    mov rsi, rax
    mov rcx, r12
    call stq_skip_ws
    cmp rsi, rcx
    jae .nf
    cmp byte [rsi], ':'
    jne .nf
    inc rsi
    call stq_skip_ws
    mov rax, rsi
    pop r12
    ret
.nf:
    xor eax, eax
    pop r12
    ret

; stq_find_json_obj_end(rdi=open_brace_ptr, rsi=buf_end) -> rax=close_brace_ptr+1 or buf_end
stq_find_json_obj_end:
    mov rax, rdi
    xor edx, edx                ; depth
    xor ecx, ecx                ; in_str
.lp:
    cmp rax, rsi
    jae .dn
    movzx r8d, byte [rax]
    test ecx, ecx
    jz .not_str
    cmp r8d, '\'
    jne .chk_q
    add rax, 2
    jmp .lp
.chk_q:
    cmp r8d, '"'
    jne .adv
    xor ecx, ecx
    jmp .adv
.not_str:
    cmp r8d, '"'
    jne .chk_ob
    mov ecx, 1
    jmp .adv
.chk_ob:
    cmp r8d, '{'
    jne .chk_cb
    inc edx
    jmp .adv
.chk_cb:
    cmp r8d, '}'
    jne .adv
    dec edx
    jz .found
.adv:
    inc rax
    jmp .lp
.found:
    inc rax
.dn:
    ret

; stq_build_path(rdi=dir, rsi=rel_suffix) -> stq_path_buf
stq_build_path:
    lea rax, [stq_path_buf]
.d_lp:
    mov dl, [rdi]
    test dl, dl
    jz .s_lp
    mov [rax], dl
    inc rdi
    inc rax
    jmp .d_lp
.s_lp:
    mov dl, [rsi]
    mov [rax], dl
    test dl, dl
    jz .dn
    inc rsi
    inc rax
    jmp .s_lp
.dn:
    ret

; ----------------------------------------------------------------------------
; m5_probe_config(rdi=model_dir) -> 0
; Populates g_m5_cfg and g_m5_layer_flags (STQ from params.json or legacy Nano).
; ----------------------------------------------------------------------------
m5_probe_config:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12, rdi                ; model_dir

    ; 1. Fill default Nano EXL3-INT8 config
    lea rdi, [g_m5_cfg]
    xor eax, eax
    mov ecx, (M5Config_size / 4)
    rep stosd
    mov dword [g_m5_cfg + M5Config.dim], M5_DIM
    mov dword [g_m5_cfg + M5Config.hidden_dim], M5_HIDDEN_DIM
    mov dword [g_m5_cfg + M5Config.n_main_layers], M5_N_MAIN_LAYERS
    mov dword [g_m5_cfg + M5Config.n_total_layers], M5_N_TOTAL_LAYERS
    mov dword [g_m5_cfg + M5Config.mtp_layer_idx], M5_MTP_LAYER_IDX
    mov dword [g_m5_cfg + M5Config.n_gdp_layers], M5_N_GDP_LAYERS
    mov dword [g_m5_cfg + M5Config.n_dsa_layers], M5_N_DSA_LAYERS
    mov dword [g_m5_cfg + M5Config.n_dsa_total], M5_N_DSA_TOTAL
    mov dword [g_m5_cfg + M5Config.n_moe_layers], M5_N_MOE_LAYERS
    mov dword [g_m5_cfg + M5Config.n_moe_total], M5_N_MOE_TOTAL
    mov dword [g_m5_cfg + M5Config.gdp_heads], M5_GDP_HEADS
    mov dword [g_m5_cfg + M5Config.dsa_q_heads], M5_DSA_Q_HEADS
    mov dword [g_m5_cfg + M5Config.idx_heads], M5_IDX_HEADS
    mov dword [g_m5_cfg + M5Config.latent_dim], M5_LATENT_DIM
    mov dword [g_m5_cfg + M5Config.expert_hidden], M5_EXPERT_HIDDEN
    mov dword [g_m5_cfg + M5Config.shared_hidden], M5_SHARED_HIDDEN
    mov dword [g_m5_cfg + M5Config.mtp_shortcut_moe], 1
    mov dword [g_m5_cfg + M5Config.ws_slot_bytes], M5_EXP_SLOT_BYTES
    mov dword [g_m5_cfg + M5Config.ws_n_records], M5_WS_N_RECORDS
    mov dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_RAM_TO_VRAM
    mov dword [g_m5_cfg + M5Config.ws_n_host_slots], M5_WS_N_RECORDS

    lea rsi, [ro_m5_layer_flags]
    lea rdi, [g_m5_layer_flags]
    mov ecx, M5_N_TOTAL_LAYERS
    rep movsb

    ; 2. Try opening <model_dir>/params.json
    mov rdi, r12
    lea rsi, [s_params_rel]
    call stq_build_path
    mov edi, AT_FDCWD
    lea rsi, [stq_path_buf]
    mov edx, O_RDONLY
    xor r10d, r10d
    mov eax, SYS_openat
    syscall
    test rax, rax
    js .probe_ret               ; no params.json -> legacy EXL3-INT8

    mov r13d, eax               ; fd
    xor r14d, r14d              ; bytes read
.rd_lp:
    mov edi, r13d
    lea rsi, [stq_json_buf + r14]
    mov edx, (STQ_JSON_MAX - 1)
    sub edx, r14d
    jle .rd_done
    mov eax, SYS_read
    syscall
    cmp rax, -4
    je .rd_lp
    test rax, rax
    jle .rd_done
    add r14, rax
    jmp .rd_lp
.rd_done:
    mov edi, r13d
    mov eax, SYS_close
    syscall
    lea r13, [stq_json_buf]
    mov byte [r13 + r14], 0
    lea r15, [r13 + r14]        ; r15 = json_end

    ; 3. Check for "sushi_mistral5_pack"
    mov rdi, r13
    mov rsi, r15
    lea rdx, [k_pack]
    call stq_find_json_val
    test rax, rax
    jz .probe_ret               ; not a sushi STQ pack

    mov dword [g_m5_cfg + M5Config.is_stq], 1
    mov rbx, rax                ; save pack_obj_start for later

    ; 4. Parse top-level dim, hidden_dim, n_heads
    mov rdi, r13
    mov rsi, r15
    lea rdx, [k_dim]
    call stq_find_json_val
    test rax, rax
    jz .no_dim
    mov rsi, rax
    mov rcx, r15
    call stq_parse_uint
    test edx, edx
    jz .no_dim
    mov [g_m5_cfg + M5Config.dim], eax
.no_dim:
    mov rdi, r13
    mov rsi, r15
    lea rdx, [k_hidden]
    call stq_find_json_val
    test rax, rax
    jz .no_hid
    mov rsi, rax
    mov rcx, r15
    call stq_parse_uint
    test edx, edx
    jz .no_hid
    mov [g_m5_cfg + M5Config.hidden_dim], eax
.no_hid:
    mov rdi, r13
    mov rsi, r15
    lea rdx, [k_n_heads]
    call stq_find_json_val
    test rax, rax
    jz .no_nh
    mov rsi, rax
    mov rcx, r15
    call stq_parse_uint
    test edx, edx
    jz .no_nh
    mov [g_m5_cfg + M5Config.dsa_q_heads], eax
.no_nh:

    ; 5. Parse "sushi_mistral5_pack" sub-object: window, tile_order
    mov rdi, rbx
    mov rsi, r15
    call stq_find_json_obj_end
    mov rbp, rax                ; pack_end
    mov dword [g_m5_cfg + M5Config.stq_pair1_flags], STQ_TILE_ORDER_PM
    mov rdi, rbx
    mov rsi, rbp
    lea rdx, [k_window]
    call stq_find_json_val
    test rax, rax
    jz .pk_to
    mov rsi, rax
    mov rcx, rbp
    call stq_parse_uint
    cmp eax, 18
    jne .pk_to
    or dword [g_m5_cfg + M5Config.stq_pair1_flags], (STQ_WIN_MODE_W18 << 1)
.pk_to:
    mov rdi, rbx
    mov rsi, rbp
    lea rdx, [k_tile_order]
    call stq_find_json_val
    test rax, rax
    jz .pk_done
    cmp byte [rax], '"'
    jne .pk_done
    cmp dword [rax + 1], 'pair'
    je .pk_done
    and dword [g_m5_cfg + M5Config.stq_pair1_flags], ~1
.pk_done:

    ; 6. Parse "dsa" sub-object: n_heads -> idx_heads
    mov rdi, r13
    mov rsi, r15
    lea rdx, [k_dsa]
    call stq_find_json_val
    test rax, rax
    jz .no_dsa
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r15
    call stq_find_json_obj_end
    mov rbp, rax
    mov rdi, rbx
    mov rsi, rbp
    lea rdx, [k_n_heads]
    call stq_find_json_val
    test rax, rax
    jz .no_dsa
    mov rsi, rax
    mov rcx, rbp
    call stq_parse_uint
    test edx, edx
    jz .no_dsa
    mov [g_m5_cfg + M5Config.idx_heads], eax
.no_dsa:

    ; 7. Parse "gdp" sub-object: n_qk_heads, lower_bound
    mov rdi, r13
    mov rsi, r15
    lea rdx, [k_gdp]
    call stq_find_json_val
    test rax, rax
    jz .no_gdp
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r15
    call stq_find_json_obj_end
    mov rbp, rax
    mov rdi, rbx
    mov rsi, rbp
    lea rdx, [k_n_qk_heads]
    call stq_find_json_val
    test rax, rax
    jz .gdp_lb
    mov rsi, rax
    mov rcx, rbp
    call stq_parse_uint
    test edx, edx
    jz .gdp_lb
    mov [g_m5_cfg + M5Config.gdp_heads], eax
.gdp_lb:
    mov rdi, rbx
    mov rsi, rbp
    lea rdx, [k_lower_bound]
    call stq_find_json_val
    test rax, rax
    jz .no_gdp
    cmp byte [rax], '-'
    jne .no_gdp
    ; Parse negative integer magnitude (e.g. -20.0 -> -20.0f = 0xC1A00000)
    lea rsi, [rax + 1]
    mov rcx, rbp
    call stq_parse_uint
    test edx, edx
    jz .no_gdp
    neg eax
    cvtsi2ss xmm0, eax
    movd [g_m5_cfg + M5Config.gdp_decay_lb], xmm0
.no_gdp:

    ; 8. Parse "moe" sub-object: expert_hidden_dim, expert_latent_dim, router_bias_space
    mov rdi, r13
    mov rsi, r15
    lea rdx, [k_moe]
    call stq_find_json_val
    test rax, rax
    jz .no_moe
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r15
    call stq_find_json_obj_end
    mov rbp, rax
    mov rdi, rbx
    mov rsi, rbp
    lea rdx, [k_exp_hidden]
    call stq_find_json_val
    test rax, rax
    jz .moe_lat
    mov rsi, rax
    mov rcx, rbp
    call stq_parse_uint
    test edx, edx
    jz .moe_lat
    mov [g_m5_cfg + M5Config.expert_hidden], eax
    mov [g_m5_cfg + M5Config.shared_hidden], eax
.moe_lat:
    mov rdi, rbx
    mov rsi, rbp
    lea rdx, [k_exp_latent]
    call stq_find_json_val
    test rax, rax
    jz .moe_bs
    mov rsi, rax
    mov rcx, rbp
    call stq_parse_uint
    test edx, edx
    jz .moe_bs
    mov [g_m5_cfg + M5Config.latent_dim], eax
.moe_bs:
    mov rdi, rbx
    mov rsi, rbp
    lea rdx, [k_bias_space]
    call stq_find_json_val
    test rax, rax
    jz .no_moe
    cmp byte [rax], '"'
    jne .no_moe
    cmp dword [rax + 1], 'logi'
    jne .no_moe
    mov dword [g_m5_cfg + M5Config.bias_on_logits], 1
.no_moe:

    ; 9. Parse "mtp" sub-object: shortcut_moe (default 0 when omitted, e.g. Flash)
    mov dword [g_m5_cfg + M5Config.mtp_shortcut_moe], 0
    mov rdi, r13
    mov rsi, r15
    lea rdx, [k_mtp]
    call stq_find_json_val
    test rax, rax
    jz .no_mtp
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r15
    call stq_find_json_obj_end
    mov rbp, rax
    mov rdi, rbx
    mov rsi, rbp
    lea rdx, [k_shortcut_moe]
    call stq_find_json_val
    test rax, rax
    jz .no_mtp
    cmp byte [rax], 't'
    jne .no_mtp
    mov dword [g_m5_cfg + M5Config.mtp_shortcut_moe], 1
.no_mtp:

    ; 10. Parse "hybrid_layer_pattern" -> dynamic layer tables
    mov rdi, r13
    mov rsi, r15
    lea rdx, [k_pattern]
    call stq_find_json_val
    test rax, rax
    jz .bad_pat
    cmp byte [rax], '"'
    jne .bad_pat
    inc rax                     ; pattern string start
    mov rbx, rax

    ; Init maps to -1
    lea rdi, [g_stq_ckpt_to_layer]
    mov al, -1
    mov ecx, M5_MAX_SUBLAYERS
    rep stosb
    lea rdi, [g_stq_layer_to_gdp]
    mov al, -1
    mov ecx, M5_MAX_TOTAL_LAYERS
    rep stosb
    lea rdi, [g_stq_layer_to_dsa]
    mov al, -1
    mov ecx, M5_MAX_TOTAL_LAYERS
    rep stosb
    lea rdi, [g_stq_layer_to_moe]
    mov al, -1
    mov ecx, M5_MAX_TOTAL_LAYERS
    rep stosb
    lea rdi, [g_m5_layer_flags]
    xor eax, eax
    mov ecx, M5_MAX_TOTAL_LAYERS
    rep stosb

    xor ecx, ecx                ; i = sublayer index
    xor edx, edx                ; n = grouped layer count
    xor r8d, r8d                ; n_gdp
    xor r9d, r9d                ; n_dsa
    xor r10d, r10d              ; n_moe
.pat_lp:
    cmp rbx, r15
    jae .pat_done
    movzx eax, byte [rbx]
    cmp al, '"'
    je .pat_done
    cmp ecx, M5_MAX_SUBLAYERS
    jae .bad_pat
    cmp al, 'M'
    je .pat_m
    cmp al, '*'
    je .pat_s
    cmp al, '-'
    je .pat_d
    cmp al, 'E'
    je .pat_e
    jmp .bad_pat
.pat_m:
    cmp edx, (M5_MAX_TOTAL_LAYERS - 1)
    jae .bad_pat
    lea r11, [g_stq_ckpt_to_layer]
    mov [r11 + rcx], dl
    lea r11, [g_m5_layer_flags]
    mov byte [r11 + rdx], M5_HAS_GDP
    lea r11, [g_stq_layer_to_gdp]
    mov [r11 + rdx], r8b
    inc r8d
    inc edx
    jmp .pat_nx
.pat_s:
    cmp edx, (M5_MAX_TOTAL_LAYERS - 1)
    jae .bad_pat
    lea r11, [g_stq_ckpt_to_layer]
    mov [r11 + rcx], dl
    lea r11, [g_m5_layer_flags]
    mov byte [r11 + rdx], M5_HAS_DSA
    lea r11, [g_stq_layer_to_dsa]
    mov [r11 + rdx], r9b
    inc r9d
    inc edx
    jmp .pat_nx
.pat_d:
    cmp edx, (M5_MAX_TOTAL_LAYERS - 1)
    jae .bad_pat
    lea r11, [g_stq_ckpt_to_layer]
    mov [r11 + rcx], dl
    lea r11, [g_m5_layer_flags]
    mov byte [r11 + rdx], M5_HAS_DENSE
    inc edx
    jmp .pat_nx
.pat_e:
    test edx, edx
    jz .bad_pat
    lea eax, [edx - 1]
    lea r11, [g_m5_layer_flags]
    or byte [r11 + rax], M5_HAS_MOE
    lea r11, [g_stq_layer_to_moe]
    mov [r11 + rax], r10b
    inc r10d
.pat_nx:
    inc ecx
    inc rbx
    jmp .pat_lp

.pat_done:
    ; Append MTP layer at index edx
    mov [g_m5_cfg + M5Config.n_main_layers], edx
    mov [g_m5_cfg + M5Config.mtp_layer_idx], edx
    lea eax, [edx + 1]
    mov [g_m5_cfg + M5Config.n_total_layers], eax
    mov [g_m5_cfg + M5Config.n_gdp_layers], r8d
    mov [g_m5_cfg + M5Config.n_dsa_layers], r9d
    mov [g_m5_cfg + M5Config.n_moe_layers], r10d

    lea r11, [g_m5_layer_flags]
    mov byte [r11 + rdx], (M5_HAS_DSA | M5_HAS_MOE | M5_IS_MTP)
    lea r11, [g_stq_layer_to_dsa]
    mov [r11 + rdx], r9b
    inc r9d
    lea r11, [g_stq_layer_to_moe]
    mov [r11 + rdx], r10b
    inc r10d
    mov [g_m5_cfg + M5Config.n_dsa_total], r9d
    mov [g_m5_cfg + M5Config.n_moe_total], r10d

.probe_ret:
    xor eax, eax
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.bad_pat:
    mov edi, 0xBAD50001
    jmp stq_fatal

; ----------------------------------------------------------------------------
; Safetensors multi-shard discovery + header parser
; ----------------------------------------------------------------------------

; stq_fmt_shard_path(rdi=dir, esi=shard_1based) -> stq_path_buf
stq_fmt_shard_path:
    lea rax, [stq_path_buf]
.cp_d:
    mov dl, [rdi]
    test dl, dl
    jz .cp_p
    mov [rax], dl
    inc rdi
    inc rax
    jmp .cp_d
.cp_p:
    lea rcx, [s_cons_pfx]
.cp_pl:
    mov dl, [rcx]
    test dl, dl
    jz .digits
    mov [rax], dl
    inc rcx
    inc rax
    jmp .cp_pl
.digits:
    ; 5 zero-padded decimal digits of esi
    mov r8d, esi
    mov r9, rax
    mov ecx, 5
.dig_lp:
    dec ecx
    mov eax, r8d
    xor edx, edx
    mov r10d, 10
    div r10d
    mov r8d, eax
    add dl, '0'
    mov [r9 + rcx], dl
    test ecx, ecx
    jnz .dig_lp
    lea rax, [r9 + 5]
    lea rcx, [s_st_ext]
.cp_e:
    mov dl, [rcx]
    mov [rax], dl
    test dl, dl
    jz .dn
    inc rcx
    inc rax
    jmp .cp_e
.dn:
    ret

; stq_register_tensor(rdi=name, esi=name_len, rdx=data_ptr, rcx=file_off, r8d=byte_len, r9d=dtype)
stq_register_tensor:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    push rcx                    ; [rsp] = file_off

    mov r12, rdi                ; name
    mov r13d, esi               ; name_len
    mov r14, rdx                ; data_ptr
    mov r15d, r8d               ; byte_len
    mov ebx, r9d                ; dtype

    ; Check "layers."
    cmp r13d, 7
    jb .chk_global
    cmp dword [r12], 'laye'
    jne .chk_mtp
    cmp word [r12 + 4], 'rs'
    jne .chk_mtp
    cmp byte [r12 + 6], '.'
    jne .chk_mtp
    lea rsi, [r12 + 7]
    lea rcx, [r12 + r13]
    call stq_parse_uint
    test edx, edx
    jz .reg_ret
    cmp rax, M5_MAX_SUBLAYERS
    jae .reg_ret
    cmp rsi, rcx
    jae .reg_ret
    cmp byte [rsi], '.'
    jne .reg_ret
    inc rsi
    lea r9, [g_stq_ckpt_to_layer]
    movsx ebp, byte [r9 + rax]
    test ebp, ebp
    js .reg_ret
    jmp .disp_layer

.chk_mtp:
    cmp r13d, 13
    jb .chk_global
    lea rsi, [.p_mtpl]
    mov rdi, r12
    mov ecx, 13
    call stq_mem_eq
    jne .chk_global
    mov ebp, [g_m5_cfg + M5Config.mtp_layer_idx]
    lea rsi, [r12 + 13]
    lea rcx, [r12 + r13]
    jmp .disp_layer
.p_mtpl: db 'mtp_layers.0.'

.disp_layer:
    ; rsi = suffix, rcx = end, ebp = grouped layer index
    mov rdx, rcx
    sub rdx, rsi                ; rdx = suf_len

    ; Check "experts." prefix
    cmp rdx, 8
    jb .layer_non_exp
    cmp dword [rsi], 'expe'
    jne .layer_non_exp
    cmp dword [rsi + 4], 'rts.'
    jne .layer_non_exp

    lea r8, [g_stq_layer_to_moe]
    movsx ebp, byte [r8 + rbp]
    test ebp, ebp
    js .reg_ret                 ; ebp = moe_idx

    add rsi, 8
    mov rdx, rcx
    sub rdx, rsi
    ; Check "pair1_meta" (len 10)
    cmp rdx, 10
    jne .chk_exp_g
    lea rdi, [.p_p1m]
    push rcx
    mov ecx, 10
    call stq_mem_eq
    pop rcx
    jne .chk_exp_g
    imul r9, rbp, SRec_size
    lea r11, [hs_p1meta]
    add r11, r9
    jmp .store_srec
.p_p1m: db 'pair1_meta'

.chk_exp_g:
    ; Expect "g<gid>.w<1|2>.<trellis_pm|suh|svh>"
    cmp rdx, 9
    jb .reg_ret
    cmp byte [rsi], 'g'
    jne .reg_ret
    inc rsi
    call stq_parse_uint
    test edx, edx
    jz .reg_ret
    cmp rax, STQ_MAX_GROUPS
    jae .reg_ret
    mov r9, rax                 ; r9 = gid
    cmp rsi, rcx
    jae .reg_ret
    cmp byte [rsi], '.'
    jne .reg_ret
    inc rsi
    lea rax, [rsi + 3]
    cmp rax, rcx
    ja .reg_ret
    cmp byte [rsi], 'w'
    jne .reg_ret
    movzx eax, byte [rsi + 1]
    sub eax, '1'
    cmp eax, 1
    ja .reg_ret
    cmp byte [rsi + 2], '.'
    jne .reg_ret
    add rsi, 3
    imul eax, eax, 3            ; 0=w1, 3=w2
    mov rdx, rcx
    sub rdx, rsi
    cmp rdx, 10
    je .eg_tr
    cmp rdx, 3
    je .eg_s
    jmp .reg_ret
.eg_tr:
    cmp dword [rsi], 'trel'
    jne .reg_ret
    cmp dword [rsi + 4], 'lis_'
    jne .reg_ret
    cmp word [rsi + 8], 'pm'
    jne .reg_ret
    jmp .eg_store
.eg_s:
    cmp byte [rsi + 2], 'h'
    jne .reg_ret
    cmp word [rsi], 'su'
    je .eg_suh
    cmp word [rsi], 'sv'
    jne .reg_ret
    add eax, 2
    jmp .eg_store
.eg_suh:
    add eax, 1
.eg_store:
    ; slot = ((moe_idx * STQ_MAX_GROUPS) + gid) * SGroup_size + eax * SRec_size
    imul r10, rbp, STQ_MAX_GROUPS
    add r10, r9
    imul r10, r10, SGroup_size
    imul rax, rax, SRec_size
    lea r11, [hs_groups]
    add r11, r10
    add r11, rax
    jmp .store_srec

.layer_non_exp:
    lea r10, [stq_layer_suffix_tbl]
.lt_lp:
    mov rdi, [r10]
    test rdi, rdi
    jz .reg_ret
    mov ecx, [r10 + 8]
    cmp rdx, rcx
    jne .lt_nx
    call stq_mem_eq
    je .lt_hit
.lt_nx:
    add r10, 16
    jmp .lt_lp
.lt_hit:
    mov eax, [r10 + 12]
    imul r9, rbp, SLayer_size
    lea r11, [hs_layers]
    add r11, r9
    add r11, rax
    jmp .store_srec

.chk_global:
    %macro CHK_SG 3
        cmp r13d, %2
        jne %%no
        lea rsi, [%1]
        mov rdi, r12
        mov ecx, %2
        call stq_mem_eq
        jne %%no
        lea r11, [%3]
        jmp .store_srec
    %%no:
    %endmacro
    CHK_SG sg_tok_w,  21, hs_tok + SFast6.w
    CHK_SG sg_tok_sc, 21, hs_tok + SFast6.sc
    CHK_SG sg_wread,  32, hs_wread
    CHK_SG sg_norm,   11, hs_norm
    CHK_SG sg_out_w,  13, hs_out + SFast6.w
    CHK_SG sg_out_sc, 13, hs_out + SFast6.sc
    CHK_SG sg_mtp_ne, 17, hs_mtp_ne
    CHK_SG sg_mtp_nh, 17, hs_mtp_nh
    CHK_SG sg_mtp_n,  15, hs_mtp_n
    CHK_SG sg_mtp_w,  17, hs_mtp_lin + SFast6.w
    CHK_SG sg_mtp_sc, 17, hs_mtp_lin + SFast6.sc
    jmp .reg_ret

.store_srec:
    mov [r11 + SRec.ptr], r14
    mov rax, [rsp]
    mov [r11 + SRec.file_off], rax
    mov [r11 + SRec.len], r15d
    mov [r11 + SRec.dtype], ebx
    mov eax, [stq_cur_shard]
    mov [r11 + SRec.shard_idx], eax

.reg_ret:
    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; stq_parse_shard_header(rdi=base, rsi=file_size, edx=shard_idx)
stq_parse_shard_header:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32                 ; [rsp+0]=name_ptr, [rsp+8]=name_len, [rsp+16]=data_base, [rsp+24]=data_off

    mov [stq_cur_shard], edx
    cmp rsi, 16
    jb .hdr_err
    mov r12, [rdi]              ; hdr_len
    lea rax, [r12 + 8]
    cmp rax, rsi
    ja .hdr_err
    mov [rsp + 24], rax         ; data_off = 8 + hdr_len
    lea rdx, [rdi + rax]
    mov [rsp + 16], rdx         ; data_base
    lea r13, [rdi + 8]          ; cursor
    lea r14, [r13 + r12]        ; hdr_end

    ; Expect '{'
    mov rsi, r13
    mov rcx, r14
    call stq_skip_ws
    cmp rsi, r14
    jae .hdr_done
    cmp byte [rsi], '{'
    jne .hdr_err
    inc rsi

.entry_lp:
    mov rcx, r14
    call stq_skip_ws
    cmp rsi, r14
    jae .hdr_done
    mov al, [rsi]
    cmp al, '}'
    je .hdr_done
    cmp al, ','
    jne .ent_key
    inc rsi
    jmp .entry_lp

.ent_key:
    cmp al, '"'
    jne .hdr_err
    inc rsi
    mov [rsp + 0], rsi          ; name_ptr
.key_scan:
    cmp rsi, r14
    jae .hdr_err
    cmp byte [rsi], '"'
    je .key_end
    inc rsi
    jmp .key_scan
.key_end:
    mov rax, rsi
    sub rax, [rsp + 0]
    mov [rsp + 8], rax          ; name_len
    inc rsi
    mov rcx, r14
    call stq_skip_ws
    cmp rsi, r14
    jae .hdr_err
    cmp byte [rsi], ':'
    jne .hdr_err
    inc rsi
    call stq_skip_ws
    cmp rsi, r14
    jae .hdr_err
    cmp byte [rsi], '{'
    jne .hdr_err
    mov r13, rsi                ; obj_start
    mov rdi, r13
    mov rsi, r14
    call stq_find_json_obj_end
    mov r15, rax                ; obj_end (next cursor)

    ; Skip "__metadata__"
    mov rdi, [rsp + 0]
    cmp qword [rsp + 8], 12
    jne .parse_obj
    cmp dword [rdi], '__me'
    je .obj_next

.parse_obj:
    ; Parse dtype
    mov rdi, r13
    mov rsi, r15
    lea rdx, [.k_dt]
    call stq_find_json_val
    xor ebx, ebx                ; dtype = UNK
    test rax, rax
    jz .parse_offs
    cmp byte [rax], '"'
    jne .parse_offs
    inc rax
    cmp dword [rax], 'BF16'
    je .dt_bf16
    cmp word [rax], 'F3'
    je .dt_f32
    cmp word [rax], 'F1'
    je .dt_f16
    cmp word [rax], 'I8'
    je .dt_i8
    cmp word [rax], 'I1'
    je .dt_i16
    cmp word [rax], 'U3'
    je .dt_u32
    cmp word [rax], 'U1'
    je .dt_u16
    cmp word [rax], 'I3'
    je .dt_i32
    jmp .parse_offs
.dt_bf16: mov ebx, ST_DTYPE_BF16
          jmp .parse_offs
.dt_f32:  mov ebx, ST_DTYPE_F32
          jmp .parse_offs
.dt_f16:  mov ebx, ST_DTYPE_F16
          jmp .parse_offs
.dt_i8:   mov ebx, ST_DTYPE_I8
          jmp .parse_offs
.dt_i16:  mov ebx, ST_DTYPE_I16
          jmp .parse_offs
.dt_u32:  mov ebx, ST_DTYPE_U32
          jmp .parse_offs
.dt_u16:  mov ebx, ST_DTYPE_U16
          jmp .parse_offs
.dt_i32:  mov ebx, ST_DTYPE_I32

.parse_offs:
    mov rdi, r13
    mov rsi, r15
    lea rdx, [.k_do]
    call stq_find_json_val
    test rax, rax
    jz .obj_next
    cmp byte [rax], '['
    jne .obj_next
    lea rsi, [rax + 1]
    mov rcx, r15
    call stq_skip_ws
    call stq_parse_uint
    test edx, edx
    jz .obj_next
    mov rbp, rax                ; start_off
    call stq_skip_ws
    cmp rsi, r15
    jae .obj_next
    cmp byte [rsi], ','
    jne .obj_next
    inc rsi
    call stq_skip_ws
    call stq_parse_uint
    test edx, edx
    jz .obj_next
    sub rax, rbp                ; byte_len = end - start

    mov rdi, [rsp + 0]          ; name
    mov esi, [rsp + 8]          ; name_len
    mov rdx, [rsp + 16]
    add rdx, rbp                ; data_ptr
    mov rcx, [rsp + 24]
    add rcx, rbp                ; file_off
    mov r8d, eax                ; byte_len
    mov r9d, ebx                ; dtype
    call stq_register_tensor

.obj_next:
    mov rsi, r15
    jmp .entry_lp

.k_dt: db '"dtype"',0
.k_do: db '"data_offsets"',0

.hdr_done:
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.hdr_err:
    mov edi, 0xBAD50002
    jmp stq_fatal

; ----------------------------------------------------------------------------
; VRAM bump allocator + upload helpers
; ----------------------------------------------------------------------------
stq_alloc_vram:
    ; rdi = bytes -> rax = GPU VA (64B aligned)
    push rbx
    push r12
    mov rax, rdi
    add rax, 63
    and rax, ~63
    mov r12, rax
    mov rax, [stq_vram_ptr]
    lea rdx, [rax + r12]
    cmp rdx, [stq_vram_end]
    jbe .fit
    mov rsi, STQ_SLAB_BYTES
    cmp r12, rsi
    cmova rsi, r12
    add rsi, 4095
    and rsi, ~4095
    mov rbx, rsi
    mov edi, [stq_cur_rank]
    call kfd_mgpu_alloc_vram
    test rax, rax
    jz .oom
    mov [stq_vram_ptr], rax
    lea rdx, [rax + rbx]
    mov [stq_vram_end], rdx
    mov rdx, [stq_vram_ptr]
    add rdx, r12
.fit:
    mov [stq_vram_ptr], rdx
    add [stq_vram_used], r12
    pop r12
    pop rbx
    ret
.oom:
    mov edi, 0xBAD50003
    jmp stq_fatal

; stq_alloc_pool_contig(rdi=total_bytes, esi=kind) -> rax = base_va (0 on fail)
; Allocates total_bytes in contiguous 1 GiB chunks to stay under per-BO KFD limits.
;   kind == 0: Pool A discrete GPU VRAM (kfd_mgpu_alloc_vram)
;   kind == 1: Pool B unified APU MTYPE_NC GTT (kfd_mgpu_alloc_gtt, 0xA0000002)
;   kind == 2: Pool B discrete MTYPE_NC WB USERPTR (0xA0000004, CPU VA == GPU VA)
stq_alloc_pool_contig:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 8                  ; 16-byte stack alignment
    mov r12, rdi
    add r12, 4095
    and r12, -4096
    test r12, r12
    jz .apc_fail
    mov r13d, esi               ; kind
    xor r14d, r14d              ; base_va
    xor r15d, r15d              ; expected next_va
.apc_lp:
    mov rbx, 0x40000000         ; 1 GiB chunk (64 KiB aligned)
    cmp r12, rbx
    cmovb rbx, r12
    cmp r13d, 0
    je .apc_vram
    cmp r13d, 1
    je .apc_gtt
    xor edi, edi
    mov rsi, rbx
    mov edx, (KFD_MEM_USERPTR | KFD_MEM_WRITABLE | KFD_MEM_PUBLIC)
    call kfd_mgpu_alloc_raw
    test rax, rax
    jnz .apc_chk
    ; Fallback to coherent GTT if KFD userptr limit (-EAGAIN/-ENOMEM) rejects chunk
    xor edi, edi
    mov rsi, rbx
    mov edx, KFD_ALLOC_GTT_COHERENT
    call kfd_mgpu_alloc_raw
    jmp .apc_chk
.apc_gtt:
    xor edi, edi
    mov rsi, rbx
    call kfd_mgpu_alloc_gtt
    jmp .apc_chk
.apc_vram:
    xor edi, edi
    mov rsi, rbx
    call kfd_mgpu_alloc_vram
.apc_chk:
    test rax, rax
    jz .apc_fail
    test r14, r14
    jnz .apc_cont
    mov r14, rax
    mov r15, rax
    jmp .apc_nx
.apc_cont:
    cmp rax, r15
    jne .apc_fail
.apc_nx:
    add r15, rbx
    sub r12, rbx
    jnz .apc_lp
    mov rax, r14
    jmp .apc_ret
.apc_fail:
    xor eax, eax
.apc_ret:
    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; stq_up_raw(rdi=host_src, rsi=bytes) -> rax = GPU VA
stq_up_raw:
    push r12
    push r13
    push r14
    mov r12, rdi
    mov r13, rsi
    mov rdi, r13
    call stq_alloc_vram
    mov r14, rax
    test r13, 3
    jz .aligned
    ; kfd_mgpu_upload requires 4-byte aligned length (e.g. bf16[3] = 6 B logits)
    mov rdi, [stq_stage_buf]
    mov rsi, r12
    mov rcx, r13
    rep movsb
    mov rax, r13
    add r13, 3
    and r13, ~3
    mov rcx, r13
    sub rcx, rax
    xor eax, eax
    rep stosb
    mov r12, [stq_stage_buf]
.aligned:
    mov edi, [stq_cur_rank]
    mov rsi, r14
    mov rdx, r12
    mov rcx, r13
    call kfd_mgpu_upload
    test eax, eax
    js .err
    mov rax, r14
    pop r14
    pop r13
    pop r12
    ret
.err:
    mov edi, 0xBAD50004
    jmp stq_fatal

; stq_up_srec(rdi=&SRec, esi=shard_rows_flag) -> rax = GPU VA (or 0 if ptr==0)
stq_up_srec:
    mov rax, [rdi + SRec.ptr]
    test rax, rax
    jz .z
    mov ecx, [rdi + SRec.len]
    test esi, esi
    jz .full
    cmp dword [g_m5_tp], 1
    je .full
    shr ecx, 1
    cmp dword [stq_cur_rank], 0
    je .full
    add rax, rcx
.full:
    mov rdi, rax
    mov esi, ecx
    jmp stq_up_raw
.z:
    xor eax, eax
    ret

; stq_up_router_biases(rdi=&SRec) -> rax = GPU VA (F32[512], widens BF16 if needed)
stq_up_router_biases:
    push r12
    mov rax, [rdi + SRec.ptr]
    test rax, rax
    jz .z
    cmp dword [rdi + SRec.dtype], ST_DTYPE_F32
    jne .widen
    mov rdi, rax
    mov esi, (M5_N_EXPERTS * 4)
    pop r12
    jmp stq_up_raw
.widen:
    mov r12, [stq_stage_buf]
    xor ecx, ecx
.wl:
    movzx edx, word [rax + rcx * 2]
    shl edx, 16
    mov [r12 + rcx * 4], edx
    inc ecx
    cmp ecx, M5_N_EXPERTS
    jb .wl
    mov rdi, r12
    mov esi, (M5_N_EXPERTS * 4)
    pop r12
    jmp stq_up_raw
.z:
    xor eax, eax
    pop r12
    ret

; stq_up_f6_row(rdi=&SFast6, rsi=&Exl3W, edx=N_full, ecx=K_full, r8d=shard_rows)
stq_up_f6_row:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12, rdi                ; &SFast6
    mov r13, rsi                ; &Exl3W
    mov r14d, edx               ; N_full
    mov r15d, ecx               ; K_full
    mov ebx, r8d                ; shard_rows

    mov edi, r15d
    call stq_words_for_k
    mov ebp, eax                ; ebp = k_words

    mov eax, r14d               ; N_loc
    xor ecx, ecx                ; row_start
    test ebx, ebx
    jz .nr_ok
    cmp dword [g_m5_tp], 1
    je .nr_ok
    shr eax, 1
    cmp dword [stq_cur_rank], 0
    je .nr_ok
    mov ecx, eax
.nr_ok:
    mov r14d, eax               ; r14d = N_loc
    mov ebx, ecx                ; ebx = row_start

    ; Upload w_i32[row_start .. +N_loc-1]
    mov eax, ebx
    imul rax, rbp
    shl rax, 2
    mov rdi, [r12 + SFast6.w + SRec.ptr]
    add rdi, rax
    mov eax, r14d
    imul rax, rbp
    shl rax, 2
    mov rsi, rax
    call stq_up_raw
    mov [r13 + Exl3W.trellis], rax

    ; Upload sc_f32[row_start .. +N_loc-1]
    mov eax, ebx
    shl rax, 2
    mov rdi, [r12 + SFast6.sc + SRec.ptr]
    add rdi, rax
    mov esi, r14d
    shl rsi, 2
    call stq_up_raw
    mov [r13 + Exl3W.suh], rax
    mov qword [r13 + Exl3W.svh], 0

    mov eax, r15d
    shl eax, 16
    or eax, r14d
    mov [r13 + Exl3W.dims], eax
    mov [r13 + Exl3W.k2], ebp   ; k_offset_g = 0, k_words = ebp

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; stq_up_f6_col(rdi=&SFast6, rsi=&Exl3W, edx=N_full, ecx=K_full)
; Column-shards FAST6-G1 along K when TP=2 (repacking 24*G_loc body + G_loc u16 meta).
stq_up_f6_col:
    cmp dword [g_m5_tp], 1
    jne .tp2
    xor r8d, r8d
    jmp stq_up_f6_row

.tp2:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 40                 ; [rsp+0]=N, [rsp+8]=K_loc, [rsp+16]=G_full, [rsp+24]=kw_full, [rsp+32]=kw_loc

    mov r12, rdi                ; &SFast6
    mov r13, rsi                ; &Exl3W
    mov [rsp + 0], rdx          ; N_full
    mov eax, ecx
    shr eax, 1
    mov [rsp + 8], rax          ; K_loc = K_full / 2
    mov eax, ecx
    shr eax, 7
    mov [rsp + 16], rax         ; G_full = K_full / 128

    mov edi, ecx
    call stq_words_for_k
    mov [rsp + 24], rax         ; kw_full
    mov edi, [rsp + 8]
    call stq_words_for_k
    mov [rsp + 32], rax         ; kw_loc

    mov r14, [rsp + 16]
    shr r14, 1                  ; r14 = G_loc = G_full / 2
    xor r15d, r15d              ; g_start = 0
    cmp dword [stq_cur_rank], 0
    je .gs_ok
    mov r15, r14                ; g_start = G_loc
.gs_ok:
    ; Repack N_full rows into stq_stage_buf
    mov rbx, [stq_stage_buf]    ; dst_row
    mov rbp, [r12 + SFast6.w + SRec.ptr] ; src_row
    xor r10d, r10d              ; r = 0..N_full-1
.row_lp:
    cmp r10, [rsp + 0]
    jae .rows_done
    ; 1. Copy 24 * G_loc u32 body words from src_row + 24 * g_start * 4
    imul rax, r15, 96           ; 24 * 4 * g_start
    lea rsi, [rbp + rax]
    mov rdi, rbx
    imul rcx, r14, 24           ; 24 * G_loc dwords
    rep movsd
    ; 2. Zero trailing meta words: (kw_loc - 24 * G_loc) dwords
    mov rcx, [rsp + 32]
    imul rax, r14, 24
    sub rcx, rax
    xor eax, eax
    rep stosd
    ; 3. Copy G_loc u16 meta entries from src_row + 24*G_full*4 + g_start*2 -> dst_row + 24*G_loc*4
    mov rax, [rsp + 16]
    imul rax, rax, 96           ; 24 * G_full * 4
    lea rsi, [rbp + rax]
    lea rsi, [rsi + r15 * 2]
    imul rax, r14, 96           ; 24 * G_loc * 4
    lea rdi, [rbx + rax]
    mov rcx, r14
    rep movsw

    mov rax, [rsp + 24]
    shl rax, 2
    add rbp, rax
    mov rax, [rsp + 32]
    shl rax, 2
    add rbx, rax
    inc r10
    jmp .row_lp

.rows_done:
    mov rax, [rsp + 0]
    imul rax, [rsp + 32]
    shl rax, 2
    mov rdi, [stq_stage_buf]
    mov rsi, rax
    call stq_up_raw
    mov [r13 + Exl3W.trellis], rax

    mov rdi, [r12 + SFast6.sc + SRec.ptr]
    mov esi, [rsp + 0]
    shl rsi, 2
    call stq_up_raw
    mov [r13 + Exl3W.suh], rax
    mov qword [r13 + Exl3W.svh], 0

    mov eax, [rsp + 8]          ; K_loc
    shl eax, 16
    or eax, [rsp + 0]           ; N_full
    mov [r13 + Exl3W.dims], eax
    mov eax, r15d               ; k_offset_g = g_start
    shl eax, 16
    or eax, [rsp + 32]          ; kw_loc
    mov [r13 + Exl3W.k2], eax

    add rsp, 40
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; stq_up_f6_decay_beta(rdi=&SLayer, rsi=&M5LayerGPU)
; Uploads row-concatenated [w_decay_loc; w_beta_loc] once and aliases w_decay_f6 / w_beta_f6.
stq_up_f6_decay_beta:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12, rdi                ; &SLayer
    mov r13, rsi                ; &M5LayerGPU
    mov r14d, [g_m5_cfg + M5Config.dim]
    mov edi, r14d
    call stq_words_for_k
    mov r15d, eax               ; r15d = k_words

    mov ebx, [g_m5_cfg + M5Config.gdp_heads]
    xor ebp, ebp                ; h_start
    cmp dword [g_m5_tp], 1
    je .hl_ok
    shr ebx, 1
    cmp dword [stq_cur_rank], 0
    je .hl_ok
    mov ebp, ebx
.hl_ok:
    ; Copy w_decay[h_start..+H_loc] then w_beta[3*h_start..+3*H_loc] into stage_buf
    mov r8, [stq_stage_buf]
    ; w_decay weights
    mov eax, ebp
    imul rax, r15
    shl rax, 2
    mov rsi, [r12 + SLayer.w_decay + SFast6.w + SRec.ptr]
    add rsi, rax
    mov rdi, r8
    mov ecx, ebx
    imul rcx, r15               ; H_loc * k_words dwords
    mov r9, rcx
    shl r9, 2                   ; r9 = w_decay_loc_bytes
    rep movsd
    ; w_beta weights
    imul eax, ebp, 3
    imul rax, r15
    shl rax, 2
    mov rsi, [r12 + SLayer.w_beta + SFast6.w + SRec.ptr]
    add rsi, rax
    imul ecx, ebx, 3
    imul rcx, r15               ; 3*H_loc * k_words dwords
    rep movsd

    mov rdi, r8
    mov rsi, r9
    shl rsi, 2                  ; 4 * H_loc * k_words * 4 bytes
    push r9
    call stq_up_raw
    mov r10, rax                ; w_db_va

    ; Scales: [sc_decay_loc; sc_beta_loc]
    mov r8, [stq_stage_buf]
    mov rsi, [r12 + SLayer.w_decay + SFast6.sc + SRec.ptr]
    lea rsi, [rsi + rbp * 4]
    mov rdi, r8
    mov ecx, ebx
    rep movsd
    imul eax, ebp, 3
    mov rsi, [r12 + SLayer.w_beta + SFast6.sc + SRec.ptr]
    lea rsi, [rsi + rax * 4]
    imul ecx, ebx, 3
    rep movsd

    mov rdi, r8
    mov esi, ebx
    shl rsi, 4                  ; 4 * H_loc * 4 bytes
    push r10
    call stq_up_raw
    pop r10
    pop r9                      ; rax = sc_db_va, r10 = w_db_va, r9 = w_decay_bytes

    ; Populate w_decay_beta_f6 [4*H_loc, D]
    mov [r13 + M5LayerGPU.w_decay_beta_f6 + Exl3W.trellis], r10
    mov [r13 + M5LayerGPU.w_decay_beta_f6 + Exl3W.suh], rax
    mov qword [r13 + M5LayerGPU.w_decay_beta_f6 + Exl3W.svh], 0
    mov edx, r14d
    shl edx, 16
    lea ecx, [ebx * 4]
    or edx, ecx
    mov [r13 + M5LayerGPU.w_decay_beta_f6 + Exl3W.dims], edx
    mov [r13 + M5LayerGPU.w_decay_beta_f6 + Exl3W.k2], r15d

    ; Alias w_decay_f6 [H_loc, D]
    mov [r13 + M5LayerGPU.w_decay_f6 + Exl3W.trellis], r10
    mov [r13 + M5LayerGPU.w_decay_f6 + Exl3W.suh], rax
    mov qword [r13 + M5LayerGPU.w_decay_f6 + Exl3W.svh], 0
    mov edx, r14d
    shl edx, 16
    or edx, ebx
    mov [r13 + M5LayerGPU.w_decay_f6 + Exl3W.dims], edx
    mov [r13 + M5LayerGPU.w_decay_f6 + Exl3W.k2], r15d

    ; Alias w_beta_f6 [3*H_loc, D]
    add r10, r9
    mov [r13 + M5LayerGPU.w_beta_f6 + Exl3W.trellis], r10
    lea r11, [rax + rbx * 4]
    mov [r13 + M5LayerGPU.w_beta_f6 + Exl3W.suh], r11
    mov qword [r13 + M5LayerGPU.w_beta_f6 + Exl3W.svh], 0
    mov edx, r14d
    shl edx, 16
    imul ecx, ebx, 3
    or edx, ecx
    mov [r13 + M5LayerGPU.w_beta_f6 + Exl3W.dims], edx
    mov [r13 + M5LayerGPU.w_beta_f6 + Exl3W.k2], r15d

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Expert sizing & upload (Resident OR Strict 2-Hop WsEngine + SLRU)
; ----------------------------------------------------------------------------
stq_measure_experts:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov qword [stq_tot_exp_tr], 0
    mov qword [stq_tot_exp_sc], 0
    mov qword [stq_max_slot_sz], 0

    mov r12d, [g_m5_cfg + M5Config.latent_dim]
    xor ebx, ebx                ; m = 0..n_moe_total-1
.m_lp:
    cmp ebx, [g_m5_cfg + M5Config.n_moe_total]
    jae .m_done
    imul r13, rbx, SRec_size
    lea rax, [hs_p1meta]
    add r13, rax
    mov r14, [r13 + SRec.ptr]
    test r14, r14
    jz .bad_meta
    mov r15d, [r13 + SRec.len]
    shr r15d, 4                 ; n_groups = len / 16
    xor ebp, ebp                ; g = 0..n_groups-1
.g_lp:
    cmp ebp, r15d
    jae .m_nx
    mov eax, ebp
    shl eax, 4
    mov r8d, [r14 + rax + 0]    ; count
    mov r9d, [r14 + rax + 4]    ; padded_H
    mov r10d, [r14 + rax + 8]   ; rate_n1
    mov r11d, [r14 + rax + 12]  ; rate_n2

    ; w1_tr_sz = (padded_H/32) * (L/16) * 4 * rate_n1
    mov ecx, r9d
    shr ecx, 5
    mov edx, r12d
    shr edx, 4
    imul ecx, edx
    shl ecx, 2
    imul ecx, r10d              ; ecx = w1_tr_sz
    add ecx, 63
    and ecx, ~63                ; aligned w1 span

    ; w2_tr_sz = (L/32) * (padded_H/16) * 4 * rate_n2
    mov edx, r12d
    shr edx, 5
    mov esi, r9d
    shr esi, 4
    imul edx, esi
    shl edx, 2
    imul edx, r11d              ; edx = w2_tr_sz
    add edx, 63
    and edx, ~63

    lea esi, [ecx + edx]        ; slot_sz for 1 expert in group g
    cmp rsi, [stq_max_slot_sz]
    jbe .ms_ok
    mov [stq_max_slot_sz], rsi
.ms_ok:
    mov eax, r8d
    imul rax, rsi
    add [stq_tot_exp_tr], rax

    ; scales per expert = 4*(L + padded_H) + 64B desc
    lea eax, [r12d + r9d]
    shl eax, 2
    add eax, 64
    imul rax, r8
    add [stq_tot_exp_sc], rax

    inc ebp
    jmp .g_lp
.m_nx:
    inc ebx
    jmp .m_lp

.m_done:
    ; Divide totals by TP for per-rank estimate
    cmp dword [g_m5_tp], 1
    je .tp_ok
    shr qword [stq_tot_exp_tr], 1
    shr qword [stq_tot_exp_sc], 1
.tp_ok:
    mov rax, [stq_max_slot_sz]
    add rax, 4095
    and rax, ~4095
    mov [stq_max_slot_sz], rax
    mov [g_m5_cfg + M5Config.ws_slot_bytes], eax

    mov eax, M5_N_EXPERTS
    cmp dword [g_m5_tp], 1
    je .nel_ok
    shr eax, 1
.nel_ok:
    mov [g_m5_cfg + M5Config.n_exp_loc], eax
    imul eax, [g_m5_cfg + M5Config.n_moe_total]
    mov [g_m5_cfg + M5Config.ws_n_records], eax

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.bad_meta:
    mov edi, 0xBAD50005
    jmp stq_fatal

; stq_upload_layer_experts(edi=rank, esi=layer_idx, edx=moe_idx)
stq_upload_layer_experts:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 88
    ; Stack locals:
    ;   [rsp+0]  = rank
    ;   [rsp+8]  = &M5LayerGPU
    ;   [rsp+16] = moe_idx
    ;   [rsp+24] = p1meta_ptr
    ;   [rsp+32] = n_groups
    ;   [rsp+40] = g (group idx)
    ;   [rsp+48] = global_e_base
    ;   [rsp+56] = k (index within group)
    ;   [rsp+64] = count
    ;   [rsp+72] = &SGroup
    ;   [rsp+80] = w1_tr_sz | (w2_tr_sz << 32)

    mov [rsp + 0], rdi
    mov [stq_cur_rank], edi
    mov [rsp + 16], rdx

    imul rax, rdi, M5_MAX_TOTAL_LAYERS
    mov ecx, esi
    add rax, rcx
    imul rax, rax, M5LayerGPU_size
    lea r8, [g_m5_layers]
    add rax, r8
    mov [rsp + 8], rax

    imul rcx, rdx, SRec_size
    lea r8, [hs_p1meta]
    mov rax, [r8 + rcx + SRec.ptr]
    mov [rsp + 24], rax
    mov eax, [r8 + rcx + SRec.len]
    shr eax, 4
    mov [rsp + 32], rax

    ; Zero stq_desc_stage
    lea rdi, [stq_desc_stage]
    xor eax, eax
    mov ecx, ((M5_N_EXPERTS * M5_EXP_DESC_BYTES) / 8)
    rep stosq

    mov qword [rsp + 40], 0     ; g = 0
    mov qword [rsp + 48], 0     ; global_e = 0

.grp_lp:
    mov rax, [rsp + 40]
    cmp rax, [rsp + 32]
    jae .grp_done

    ; &SGroup[moe_idx][g]
    mov rcx, [rsp + 16]
    imul rcx, rcx, STQ_MAX_GROUPS
    add rcx, rax
    imul rcx, rcx, SGroup_size
    lea r8, [hs_groups]
    add rcx, r8
    mov [rsp + 72], rcx

    mov r8, [rsp + 24]
    shl rax, 4
    mov r12d, [r8 + rax + 0]    ; count
    mov r13d, [r8 + rax + 4]    ; padded_H
    mov r14d, [r8 + rax + 8]    ; rate_n1
    mov r15d, [r8 + rax + 12]   ; rate_n2
    mov [rsp + 64], r12

    mov ebx, [g_m5_cfg + M5Config.latent_dim] ; L
    ; w1_tr_sz -> eax, w2_tr_sz -> edx
    mov eax, r13d
    shr eax, 5
    mov ecx, ebx
    shr ecx, 4
    imul eax, ecx
    shl eax, 2
    imul eax, r14d
    mov [rsp + 80], eax

    mov edx, ebx
    shr edx, 5
    mov ecx, r13d
    shr ecx, 4
    imul edx, ecx
    shl edx, 2
    imul edx, r15d
    mov [rsp + 84], edx

    mov qword [rsp + 56], 0     ; k = 0..count-1
.exp_lp:
    mov rbp, [rsp + 56]
    cmp rbp, [rsp + 64]
    jae .grp_next

    mov rax, [rsp + 48]
    add rax, rbp                ; global_e
    ; EP filter when TP=2: local iff (global_e & 1) == rank, le = global_e >> 1
    cmp dword [g_m5_tp], 1
    je .is_loc
    mov rcx, rax
    and ecx, 1
    cmp ecx, [rsp + 0]
    jne .exp_next
    shr eax, 1                  ; le
.is_loc:
    ; r10 = &stq_desc_stage[le]
    mov r10d, eax
    shl r10, 6
    lea r11, [stq_desc_stage]
    add r10, r11
    push rax                    ; [rsp_top] = le
    push r10                    ; [rsp_top] = desc_ptr (stack +16 below)

    mov dword [r10 + 0x20], r13d ; padded_H
    mov dword [r10 + 0x24], r14d ; rate_n1
    mov dword [r10 + 0x28], r15d ; rate_n2
    mov eax, [rsp + 80 + 16]    ; w1_tr_sz
    add eax, 63
    and eax, ~63
    mov dword [r10 + 0x2C], eax ; w2_slot_off

    ; Upload suh/svh (always resident in VRAM)
    mov r8, [rsp + 72 + 16]     ; &SGroup
    ; w1_suh: L * 2
    mov esi, ebx
    shl esi, 1
    mov rax, rbp
    imul rax, rsi
    mov rdi, [r8 + SGroup.w1_suh + SRec.ptr]
    add rdi, rax
    call stq_up_raw
    mov r10, [rsp]
    mov [r10 + 0x00], rax

    ; w1_svh: padded_H * 2
    mov r8, [rsp + 72 + 16]
    mov esi, r13d
    shl esi, 1
    mov rax, rbp
    imul rax, rsi
    mov rdi, [r8 + SGroup.w1_svh + SRec.ptr]
    add rdi, rax
    call stq_up_raw
    mov r10, [rsp]
    mov [r10 + 0x08], rax

    ; w2_suh: padded_H * 2
    mov r8, [rsp + 72 + 16]
    mov esi, r13d
    shl esi, 1
    mov rax, rbp
    imul rax, rsi
    mov rdi, [r8 + SGroup.w2_suh + SRec.ptr]
    add rdi, rax
    call stq_up_raw
    mov r10, [rsp]
    mov [r10 + 0x10], rax

    ; w2_svh: L * 2
    mov r8, [rsp + 72 + 16]
    mov esi, ebx
    shl esi, 1
    mov rax, rbp
    imul rax, rsi
    mov rdi, [r8 + SGroup.w2_svh + SRec.ptr]
    add rdi, rax
    call stq_up_raw
    mov r10, [rsp]
    mov [r10 + 0x18], rax

    ; Trellis placement: resident VRAM vs Pool B RAM vs 2-hop SSD descriptor
    cmp dword [g_ws_active], 0
    jne .exp_ws

    ; Resident: upload w1_tr and w2_tr directly to VRAM
    mov r8, [rsp + 72 + 16]
    mov esi, [rsp + 80 + 16]    ; w1_tr_sz
    mov rax, rbp
    imul rax, rsi
    mov rdi, [r8 + SGroup.w1_tr + SRec.ptr]
    add rdi, rax
    call stq_up_raw
    mov r10, [rsp]
    mov [r10 + 0x30], rax       ; w1_trellis_va

    mov r8, [rsp + 72 + 16]
    mov esi, [rsp + 84 + 16]    ; w2_tr_sz
    mov rax, rbp
    imul rax, rsi
    mov rdi, [r8 + SGroup.w2_tr + SRec.ptr]
    add rdi, rax
    call stq_up_raw
    mov r10, [rsp]
    mov [r10 + 0x38], rax       ; w2_trellis_va
    jmp .exp_pop

.exp_ws:
    ; rec_id = moe_idx * n_exp_loc + le
    mov r10, [rsp]
    mov qword [r10 + 0x30], 0
    mov qword [r10 + 0x38], 0
    mov rax, [rsp + 16 + 16]    ; moe_idx
    imul eax, [g_m5_cfg + M5Config.n_exp_loc]
    add eax, [rsp + 8]          ; + le -> rec_id
    mov r8, [rsp + 72 + 16]     ; &SGroup

    ; Always populate g_stq_ws_recs[rec_id] (used by SSD->RAM->VRAM mode)
    imul rcx, rax, StqWsRec_size
    lea r9, [g_stq_ws_recs]
    add r9, rcx
    mov edx, [rsp + 80 + 16]    ; w1_tr_sz
    mov [r9 + StqWsRec.w1_len], edx
    mov rcx, rbp
    imul rcx, rdx
    add rcx, [r8 + SGroup.w1_tr + SRec.file_off]
    mov [r9 + StqWsRec.w1_off], rcx
    mov edx, [rsp + 84 + 16]    ; w2_tr_sz
    mov [r9 + StqWsRec.w2_len], edx
    mov rcx, rbp
    imul rcx, rdx
    add rcx, [r8 + SGroup.w2_tr + SRec.file_off]
    mov [r9 + StqWsRec.w2_off], rcx
    mov edx, [r10 + 0x2C]       ; w2_slot_off
    mov [r9 + StqWsRec.w2_slot_off], edx
    mov edx, [r8 + SGroup.w1_tr + SRec.shard_idx]
    mov [r9 + StqWsRec.shard_idx], edx

    ; If WS_MODE_RAM_TO_VRAM, preload [w1_tr | w2_tr] into Pool B slot rec_id
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_RAM_TO_VRAM
    jne .exp_pop
    mov ecx, [g_m5_cfg + M5Config.ws_slot_bytes]
    imul rcx, rax
    add rcx, [g_ws_pool_b_va]   ; dst slot VA (coherent shared RAM)
    ; Copy w1_tr
    mov rdi, rcx
    mov edx, [rsp + 80 + 16]
    mov rsi, rbp
    imul rsi, rdx
    add rsi, [r8 + SGroup.w1_tr + SRec.ptr]
    push rcx
    mov ecx, edx
    shr ecx, 3
    rep movsq
    pop rcx
    ; Copy w2_tr at +w2_slot_off
    mov edx, [r10 + 0x2C]
    lea rdi, [rcx + rdx]
    mov edx, [rsp + 84 + 16]
    mov rsi, rbp
    imul rsi, rdx
    add rsi, [r8 + SGroup.w2_tr + SRec.ptr]
    mov ecx, edx
    shr ecx, 3
    rep movsq

.exp_pop:
    add rsp, 16                 ; pop desc_ptr, le
.exp_next:
    inc qword [rsp + 56]
    jmp .exp_lp

.grp_next:
    mov rax, [rsp + 64]
    add [rsp + 48], rax         ; global_e += count
    inc qword [rsp + 40]
    jmp .grp_lp

.grp_done:
    ; Upload M5ExpDesc[n_exp_loc] to VRAM
    lea rdi, [stq_desc_stage]
    mov esi, [g_m5_cfg + M5Config.n_exp_loc]
    shl esi, 6                  ; * 64B
    call stq_up_raw
    mov r8, [rsp + 8]
    mov [r8 + M5LayerGPU.exp_desc], rax

    xor eax, eax
    cmp dword [g_ws_active], 0
    je .sp_done
    mov rax, [rsp + 16]         ; moe_idx
    imul eax, [g_m5_cfg + M5Config.n_exp_loc]
    shl rax, 3
    add rax, [g_ws_ptr_table]
.sp_done:
    mov [r8 + M5LayerGPU.exp_slot_ptrs], rax

    add rsp, 88
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ----------------------------------------------------------------------------
; m5_stq_load_model(rdi=model_dir, esi=tp, rdx=weight_vram_budget) -> 0
; ----------------------------------------------------------------------------
m5_stq_load_model:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12, rdi                ; model_dir
    mov [g_m5_tp], esi
    mov [stq_vram_bgt], rdx
    mov dword [g_ws_active], 0
    mov dword [g_ws_pool_a_slots], 0
    mov qword [g_ws_pool_a_va], 0
    mov qword [g_ws_pool_b_va], 0
    mov qword [g_ws_ptr_table], 0

    ; Allocate 64 MiB host staging buffer
    xor edi, edi
    mov rsi, STQ_STAGE_BYTES
    mov edx, (PROT_READ | PROT_WRITE)
    mov r10d, (MAP_PRIVATE | MAP_ANONYMOUS)
    mov r8, -1
    xor r9d, r9d
    mov eax, SYS_mmap
    syscall
    test rax, rax
    js .stq_err_mm
    mov [stq_stage_buf], rax

    lea rdi, [m_stq_hdr]
    call kfd_print_str

    ; 1. Discover & mmap consolidated-00001..NN.safetensors
    xor ebx, ebx                ; shard_idx = 0..
.sh_lp:
    cmp ebx, STQ_MAX_SHARDS
    jae .sh_done
    mov rdi, r12
    lea esi, [ebx + 1]
    call stq_fmt_shard_path
    mov edi, AT_FDCWD
    lea rsi, [stq_path_buf]
    mov edx, O_RDONLY
    xor r10d, r10d
    mov eax, SYS_openat
    syscall
    test rax, rax
    js .sh_done                 ; no more shards
    mov r13d, eax               ; fd
    lea r8, [g_stq_shard_fds]
    mov [r8 + rbx * 4], r13d

    mov edi, r13d
    lea rsi, [stq_stat_buf]
    mov eax, SYS_fstat
    syscall
    test rax, rax
    js .stq_err_io
    mov r14, [stq_stat_buf + 48] ; file_size

    xor edi, edi
    mov rsi, r14
    mov edx, PROT_READ
    mov r10d, MAP_PRIVATE
    mov r8d, r13d
    xor r9d, r9d
    mov eax, SYS_mmap
    syscall
    test rax, rax
    js .stq_err_io
    lea r8, [stq_shard_bases]
    mov [r8 + rbx * 8], rax
    lea r8, [stq_shard_sizes]
    mov [r8 + rbx * 8], r14

    mov rdi, rax
    mov rsi, r14
    mov edx, ebx
    call stq_parse_shard_header

    inc ebx
    jmp .sh_lp

.sh_done:
    test ebx, ebx
    jz .stq_err_nosh
    mov [g_stq_n_shards], ebx

    ; 2. Measure expert sizes
    call stq_measure_experts

    ; 3. Upload tables, globals, and all dense/non-expert layer weights per rank
    xor ebx, ebx                ; rank = 0..tp-1
.rk_dense:
    cmp ebx, [g_m5_tp]
    jae .dense_done
    mov [stq_cur_rank], ebx
    mov qword [stq_vram_used], 0
    mov qword [stq_vram_ptr], 0
    mov qword [stq_vram_end], 0

    imul r13, rbx, M5GlobalGPU_size
    lea rax, [g_m5_globals]
    add r13, rax                ; r13 = &g_m5_globals[rank]

    ; Upload FastDenseTables & STQ_PAIR1_TABLE
    lea rdi, [stq_fd_tables_blob]
    mov esi, FD_TBL_TOTAL_BYTES
    call stq_up_raw
    mov [r13 + M5GlobalGPU.fd_tables], rax

    lea rdi, [stq_pair1_table_blob]
    mov esi, STQ_PAIR1_GPU_BYTES
    call stq_up_raw
    mov [r13 + M5GlobalGPU.pair1_table], rax

    ; Globals: wide_readout, norm, mtp norms
    lea rdi, [hs_wread]
    xor esi, esi
    call stq_up_srec
    mov [r13 + M5GlobalGPU.wide_readout_logit], rax

    lea rdi, [hs_norm]
    xor esi, esi
    call stq_up_srec
    mov [r13 + M5GlobalGPU.final_norm], rax

    lea rdi, [hs_mtp_ne]
    xor esi, esi
    call stq_up_srec
    mov [r13 + M5GlobalGPU.mtp_norm_e], rax

    lea rdi, [hs_mtp_nh]
    xor esi, esi
    call stq_up_srec
    mov [r13 + M5GlobalGPU.mtp_norm_h], rax

    lea rdi, [hs_mtp_n]
    xor esi, esi
    call stq_up_srec
    mov [r13 + M5GlobalGPU.mtp_norm], rax

    ; mtp_linear: [D, 2*D] FAST6-G1 replicated
    lea rdi, [hs_mtp_lin]
    lea rsi, [r13 + M5GlobalGPU.mtp_linear]
    mov edx, [g_m5_cfg + M5Config.dim]
    lea ecx, [edx * 2]
    xor r8d, r8d
    call stq_up_f6_row

    ; tok_embeddings: [vocab, D] FAST6-G1 replicated
    mov edi, [g_m5_cfg + M5Config.dim]
    call stq_words_for_k
    mov [r13 + M5GlobalGPU.tok_k_words], eax
    mov [r13 + M5GlobalGPU.out_k_words], eax
    mov r14d, eax               ; kw_D

    mov rdi, [hs_tok + SFast6.w + SRec.ptr]
    mov eax, M5_VOCAB
    imul rax, r14
    shl rax, 2
    mov rsi, rax
    call stq_up_raw
    mov [r13 + M5GlobalGPU.tok_i8], rax
    mov rdi, [hs_tok + SFast6.sc + SRec.ptr]
    mov esi, (M5_VOCAB * 4)
    call stq_up_raw
    mov [r13 + M5GlobalGPU.tok_scales], rax

    ; output: [vocab_loc, D] FAST6-G1 row-sharded by TP
    mov eax, M5_VOCAB
    cmp dword [g_m5_tp], 1
    je .vo_ok
    shr eax, 1
.vo_ok:
    mov [r13 + M5GlobalGPU.vocab_loc], eax
    imul ecx, ebx, 1
    imul ecx, eax
    mov [r13 + M5GlobalGPU.vocab_offset], ecx
    mov r15d, eax               ; vocab_loc
    mov r8d, ecx                ; vocab_offset

    mov eax, r8d
    imul rax, r14
    shl rax, 2
    mov rdi, [hs_out + SFast6.w + SRec.ptr]
    add rdi, rax
    mov eax, r15d
    imul rax, r14
    shl rax, 2
    mov rsi, rax
    push r8
    call stq_up_raw
    pop r8
    mov [r13 + M5GlobalGPU.output_i8], rax

    mov rdi, [hs_out + SFast6.sc + SRec.ptr]
    lea rdi, [rdi + r8 * 4]
    mov esi, r15d
    shl rsi, 2
    call stq_up_raw
    mov [r13 + M5GlobalGPU.output_scales], rax

    ; Upload all non-expert layer weights L = 0 .. n_total_layers - 1
    xor r14d, r14d              ; L
.lay_lp:
    cmp r14d, [g_m5_cfg + M5Config.n_total_layers]
    jae .rk_dense_next

    imul r15, r14, SLayer_size
    lea rax, [hs_layers]
    add r15, rax                ; r15 = &hs_layers[L]

    imul rax, rbx, M5_MAX_TOTAL_LAYERS
    add rax, r14
    imul r13, rax, M5LayerGPU_size
    lea rax, [g_m5_layers]
    add r13, rax                ; r13 = &g_m5_layers[rank][L]

    lea r8, [g_m5_layer_flags]
    movzx ebp, byte [r8 + r14]
    mov [r13 + M5LayerGPU.flags], ebp
    lea r8, [g_stq_layer_to_gdp]
    movsx eax, byte [r8 + r14]
    mov [r13 + M5LayerGPU.gdp_idx], eax
    lea r8, [g_stq_layer_to_dsa]
    movsx eax, byte [r8 + r14]
    mov [r13 + M5LayerGPU.dsa_idx], eax
    lea r8, [g_stq_layer_to_moe]
    movsx eax, byte [r8 + r14]
    mov [r13 + M5LayerGPU.moe_idx], eax

    ; Norms & wide-residual logits
    %macro UP_SR 3
        lea rdi, [r15 + SLayer.%1]
        mov esi, %3
        call stq_up_srec
        mov [r13 + M5LayerGPU.%2], rax
    %endmacro
    UP_SR attn_norm,  attn_norm,        0
    UP_SR attn_read,  attn_read_logit,  0
    UP_SR attn_write, attn_write_logit, 0
    UP_SR attn_ret,   attn_ret_logit,   0
    UP_SR ffn_norm,   ffn_norm,         0
    UP_SR ffn_read,   ffn_read_logit,   0
    UP_SR ffn_write,  ffn_write_logit,  0
    UP_SR ffn_ret,    ffn_ret_logit,    0

    ; --- GDP-3 mixer ---
    test ebp, M5_HAS_GDP
    jz .chk_dsa
    mov eax, [g_m5_cfg + M5Config.gdp_heads]
    ; wq [H*128, D] row-sharded
    lea rdi, [r15 + SLayer.wq]
    lea rsi, [r13 + M5LayerGPU.wq]
    mov edx, eax
    shl edx, 7
    mov ecx, [g_m5_cfg + M5Config.dim]
    mov r8d, 1
    call stq_up_f6_row
    ; wk [H*384, D] row-sharded
    mov eax, [g_m5_cfg + M5Config.gdp_heads]
    imul edx, eax, 384
    lea rdi, [r15 + SLayer.wk]
    lea rsi, [r13 + M5LayerGPU.wk]
    mov ecx, [g_m5_cfg + M5Config.dim]
    mov r8d, 1
    call stq_up_f6_row
    ; wv [H*192, D] row-sharded
    mov eax, [g_m5_cfg + M5Config.gdp_heads]
    imul edx, eax, 192
    lea rdi, [r15 + SLayer.wv]
    lea rsi, [r13 + M5LayerGPU.wv]
    mov ecx, [g_m5_cfg + M5Config.dim]
    mov r8d, 1
    call stq_up_f6_row
    ; wo_gate [H*64, D] row-sharded
    mov eax, [g_m5_cfg + M5Config.gdp_heads]
    shl eax, 6
    mov edx, eax
    lea rdi, [r15 + SLayer.wo_gate]
    lea rsi, [r13 + M5LayerGPU.wo_gate]
    mov ecx, [g_m5_cfg + M5Config.dim]
    mov r8d, 1
    call stq_up_f6_row
    ; wo [D, H*64] col-sharded
    mov ecx, [g_m5_cfg + M5Config.gdp_heads]
    shl ecx, 6
    lea rdi, [r15 + SLayer.wo]
    lea rsi, [r13 + M5LayerGPU.wo]
    mov edx, [g_m5_cfg + M5Config.dim]
    call stq_up_f6_col
    ; w_decay + w_beta fused FAST6-G1
    mov rdi, r15
    mov rsi, r13
    call stq_up_f6_decay_beta
    ; GDP BF16 conv1d / A_log / dt_bias / o_norm (row-sharded)
    UP_SR q_conv1d,      q_conv1d,      1
    UP_SR k_conv1d,      k_conv1d,      1
    UP_SR v_conv1d,      v_conv1d,      1
    UP_SR decay_a_log,   decay_a_log,   1
    UP_SR decay_dt_bias, decay_dt_bias, 1
    UP_SR o_norm,        o_norm,        1

    ; --- DSA mixer ---
.chk_dsa:
    test ebp, M5_HAS_DSA
    jz .chk_dense
    ; wq [Q*256, D] row-sharded
    mov edx, [g_m5_cfg + M5Config.dsa_q_heads]
    shl edx, 8
    lea rdi, [r15 + SLayer.wq]
    lea rsi, [r13 + M5LayerGPU.wq]
    mov ecx, [g_m5_cfg + M5Config.dim]
    mov r8d, 1
    call stq_up_f6_row
    ; wk, wv [256, D] replicated
    lea rdi, [r15 + SLayer.wk]
    lea rsi, [r13 + M5LayerGPU.wk]
    mov edx, M5_DSA_KV_DIM
    mov ecx, [g_m5_cfg + M5Config.dim]
    xor r8d, r8d
    call stq_up_f6_row
    lea rdi, [r15 + SLayer.wv]
    lea rsi, [r13 + M5LayerGPU.wv]
    mov edx, M5_DSA_KV_DIM
    mov ecx, [g_m5_cfg + M5Config.dim]
    xor r8d, r8d
    call stq_up_f6_row
    ; wo [D, Q*256] col-sharded
    mov ecx, [g_m5_cfg + M5Config.dsa_q_heads]
    shl ecx, 8
    lea rdi, [r15 + SLayer.wo]
    lea rsi, [r13 + M5LayerGPU.wo]
    mov edx, [g_m5_cfg + M5Config.dim]
    call stq_up_f6_col
    ; Indexer: idx_wq_b FAST6-G1 [idx_heads*128, D] replicated, rest BF16 replicated
    mov edx, [g_m5_cfg + M5Config.idx_heads]
    shl edx, 7
    lea rdi, [r15 + SLayer.idx_wq_b]
    lea rsi, [r13 + M5LayerGPU.idx_wq_b_f6]
    mov ecx, [g_m5_cfg + M5Config.dim]
    xor r8d, r8d
    call stq_up_f6_row
    UP_SR idx_q_norm_w,     idx_q_norm_w,     0
    UP_SR idx_q_norm_b,     idx_q_norm_b,     0
    UP_SR idx_wk,           idx_wk,           0
    UP_SR idx_k_norm_w,     idx_k_norm_w,     0
    UP_SR idx_k_norm_b,     idx_k_norm_b,     0
    UP_SR idx_weights_proj, idx_weights_proj, 0

    ; --- Dense FFN ---
.chk_dense:
    test ebp, M5_HAS_DENSE
    jz .chk_moe
    lea rdi, [r15 + SLayer.ffn_w1]
    lea rsi, [r13 + M5LayerGPU.ffn_w1]
    mov edx, [g_m5_cfg + M5Config.hidden_dim]
    mov ecx, [g_m5_cfg + M5Config.dim]
    mov r8d, 1
    call stq_up_f6_row
    lea rdi, [r15 + SLayer.ffn_w2]
    lea rsi, [r13 + M5LayerGPU.ffn_w2]
    mov edx, [g_m5_cfg + M5Config.dim]
    mov ecx, [g_m5_cfg + M5Config.hidden_dim]
    call stq_up_f6_col

    ; --- MoE Shared + Router + Down/Up ---
.chk_moe:
    test ebp, M5_HAS_MOE
    jz .lay_next
    lea rdi, [r15 + SLayer.ffn_w1]
    lea rsi, [r13 + M5LayerGPU.ffn_w1]
    mov edx, [g_m5_cfg + M5Config.shared_hidden]
    mov ecx, [g_m5_cfg + M5Config.dim]
    mov r8d, 1
    call stq_up_f6_row
    lea rdi, [r15 + SLayer.ffn_w2]
    lea rsi, [r13 + M5LayerGPU.ffn_w2]
    mov edx, [g_m5_cfg + M5Config.dim]
    mov ecx, [g_m5_cfg + M5Config.shared_hidden]
    call stq_up_f6_col

    UP_SR sc_read,     sc_read_logit, 0
    UP_SR sc_pre_norm, sc_pre_norm,   0
    UP_SR gate_w,      gate_w,        0
    UP_SR latent_norm, latent_norm,   0
    lea rdi, [r15 + SLayer.router_biases]
    call stq_up_router_biases
    mov [r13 + M5LayerGPU.router_biases], rax

    ; down_proj [L, D] FAST6-G1 replicated
    lea rdi, [r15 + SLayer.down_proj]
    lea rsi, [r13 + M5LayerGPU.down_proj_f6]
    mov edx, [g_m5_cfg + M5Config.latent_dim]
    mov ecx, [g_m5_cfg + M5Config.dim]
    xor r8d, r8d
    call stq_up_f6_row
    ; up_proj [D, L] FAST6-G1 row-sharded by TP
    lea rdi, [r15 + SLayer.up_proj]
    lea rsi, [r13 + M5LayerGPU.up_proj_f6]
    mov edx, [g_m5_cfg + M5Config.dim]
    mov ecx, [g_m5_cfg + M5Config.latent_dim]
    mov r8d, 1
    call stq_up_f6_row

.lay_next:
    inc r14d
    jmp .lay_lp

.rk_dense_next:
    inc ebx
    jmp .rk_dense

.dense_done:
    ; 4. Decide expert placement (100% resident vs WsEngine + SLRU)
    ; Streaming activates if TP==1 AND (user asked --stream-vram-gb / --stream-ram-gb
    ; / --stream-mode OR discrete VRAM budget > 0 and dense + experts exceed budget).
    cmp dword [g_m5_tp], 1
    jne .upload_experts         ; TP=2 uses resident EP=2
    cmp dword [g_ws_no_stream], 0
    jne .upload_experts

    mov eax, [g_ws_vram_gb_opt]
    or eax, [g_ws_ram_gb_opt]
    or eax, [g_ws_mode_opt]
    jnz .enable_ws
    mov rax, [stq_vram_bgt]
    test rax, rax
    jz .upload_experts          ; unified memory with unlimited budget -> 100% resident
    mov rdx, [stq_vram_used]
    add rdx, [stq_tot_exp_tr]
    add rdx, [stq_tot_exp_sc]
    cmp rdx, rax
    jbe .upload_experts         ; fits 100% resident in VRAM

.enable_ws:
    mov r8, [stq_max_slot_sz]
    ; Unified-memory APU (stq_vram_bgt == 0): always use WS_MODE_SSD_TO_UNIFIED
    ; (Pool A bypassed, Pool B in MTYPE_NC cached GTT 0xA0000002).
    cmp qword [stq_vram_bgt], 0
    jne .ws_discrete

    mov dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_SSD_TO_UNIFIED
    mov dword [g_m5_cfg + M5Config.ws_cfg_flags], 0
    mov dword [g_ws_pool_a_slots], 0
    mov qword [g_ws_pool_a_va], 0

    mov eax, [g_ws_ram_gb_opt]
    test eax, eax
    jnz .uni_ram_opt
    mov eax, 16                 ; default 16 GiB Pool B when --stream-mode unified alone
.uni_ram_opt:
    shl rax, 30
    xor edx, edx
    div r8                      ; rax = Pool B slots
    cmp eax, M5_N_EXPERTS
    jae .uni_min_ok
    mov eax, M5_N_EXPERTS       ; hold at least 1 full prefill layer (512 experts)
.uni_min_ok:
    mov ecx, [g_m5_cfg + M5Config.ws_n_records]
    cmp eax, ecx
    cmova eax, ecx
    mov [g_m5_cfg + M5Config.ws_n_host_slots], eax

    imul rdi, rax, 1
    imul rdi, [stq_max_slot_sz]
    mov esi, 1                  ; unified MTYPE_NC GTT (0xA0000002)
    call stq_alloc_pool_contig
    test rax, rax
    jz .stq_err_ws
    mov [g_ws_pool_b_va], rax
    jmp .ws_alloc_ptrtbl

.ws_discrete:
    ; Discrete GPU: enforce strict 2-hop (RAM->VRAM or SSD->RAM->VRAM; never SSD->VRAM).
    ; Compute safe available VRAM headroom for Pool A (reserve scales + 2.5 GiB slab/PT slack).
    mov r9, [stq_vram_bgt]
    sub r9, [stq_vram_used]
    sub r9, [stq_tot_exp_sc]
    mov rax, (2560 << 20)
    sub r9, rax
    jns .pa_avail_ok
    mov r9, (512 << 20)
.pa_avail_ok:
    mov rax, r9
    mov ecx, [g_ws_vram_gb_opt]
    test ecx, ecx
    jz .pa_div
    shl rcx, 30
    cmp rcx, r9
    cmovb rax, rcx              ; clamp --stream-vram-gb to safe available VRAM
.pa_div:
    xor edx, edx
    div r8                      ; rax = pool_a_slots
    cmp eax, 64
    jae .pa_min_ok
    mov eax, 64
.pa_min_ok:
    mov ecx, [g_m5_cfg + M5Config.ws_n_records]
    dec ecx
    cmp eax, ecx
    cmova eax, ecx
    mov [g_ws_pool_a_slots], eax

    ; Determine Pool B (RAM) slot count and strict 2-hop mode
    mov ecx, [g_m5_cfg + M5Config.ws_n_records]
    mov dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_RAM_TO_VRAM
    mov dword [g_m5_cfg + M5Config.ws_cfg_flags], 0
    mov eax, [g_ws_ram_gb_opt]
    test eax, eax
    jnz .pb_from_opt
    ; No --stream-ram-gb: if --stream-mode ssd (or unified clamped on discrete), default 32 GiB
    mov edx, [g_ws_mode_opt]
    cmp edx, WS_MODE_SSD_TO_RAM_TO_VRAM
    je .pb_def_ssd
    cmp edx, WS_MODE_SSD_TO_UNIFIED
    jne .pb_try_full
.pb_def_ssd:
    mov eax, 32
.pb_from_opt:
    shl rax, 30
    xor edx, edx
    div r8                      ; requested Pool B slots
    cmp eax, ecx
    jb .pb_set_ssd
    mov edx, [g_ws_mode_opt]
    cmp edx, WS_MODE_SSD_TO_RAM_TO_VRAM
    je .pb_set_ssd
    cmp edx, WS_MODE_SSD_TO_UNIFIED
    jne .pb_try_full
.pb_set_ssd:
    ; Strict 2-hop SSD -> RAM Pool B -> VRAM Pool A
    cmp eax, M5_N_EXPERTS
    jae .pb_ssd_min_ok
    mov eax, M5_N_EXPERTS       ; hold at least 1 full prefill layer (512 experts)
.pb_ssd_min_ok:
    cmp eax, ecx
    cmova eax, ecx
    mov [g_m5_cfg + M5Config.ws_n_host_slots], eax
    mov dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_SSD_TO_RAM_TO_VRAM
    jmp .pb_alloc

.pb_try_full:
    mov [g_m5_cfg + M5Config.ws_n_host_slots], ecx

.pb_alloc:
    ; Allocate Pool A VRAM in contiguous 1 GiB chunks
    mov eax, [g_ws_pool_a_slots]
    imul rdi, rax, 1
    imul rdi, [stq_max_slot_sz]
    xor esi, esi                ; kind 0 = VRAM
    call stq_alloc_pool_contig
    test rax, rax
    jz .stq_err_ws
    mov [g_ws_pool_a_va], rax

    ; Allocate Pool B RAM (MTYPE_NC WB USERPTR); fallback to 2-hop SSD on OOM
    mov eax, [g_m5_cfg + M5Config.ws_n_host_slots]
    imul rdi, rax, 1
    imul rdi, [stq_max_slot_sz]
    mov esi, 2                  ; kind 2 = discrete MTYPE_NC WB USERPTR
    call stq_alloc_pool_contig
    test rax, rax
    jnz .pb_ok
    ; Fallback: 2-hop SSD -> RAM (2048 slots) -> VRAM
    mov eax, 2048
    cmp eax, [g_m5_cfg + M5Config.ws_n_records]
    cmova eax, [g_m5_cfg + M5Config.ws_n_records]
    mov [g_m5_cfg + M5Config.ws_n_host_slots], eax
    mov dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_SSD_TO_RAM_TO_VRAM
    imul rdi, rax, 1
    imul rdi, [stq_max_slot_sz]
    mov esi, 2
    call stq_alloc_pool_contig
    test rax, rax
    jz .stq_err_ws
.pb_ok:
    mov [g_ws_pool_b_va], rax

.ws_alloc_ptrtbl:
    ; Allocate ptr_table[ws_n_records] in coherent GTT (CPU/GPU handshake)
    mov edi, [g_m5_cfg + M5Config.ws_n_records]
    shl rdi, 3
    add rdi, 4095
    and rdi, ~4095
    call kfd_mgpu_alloc_shared
    test rax, rax
    jz .stq_err_ws
    mov [g_ws_ptr_table], rax
    mov dword [g_ws_active], 1

.upload_experts:
    ; 5. Upload all routed experts per rank (resident VRAM or Pool B / SSD descriptors)
    xor ebx, ebx                ; rank
.rk_exp:
    cmp ebx, [g_m5_tp]
    jae .exp_done
    xor r14d, r14d              ; L
.le_lp:
    cmp r14d, [g_m5_cfg + M5Config.n_total_layers]
    jae .rk_exp_nx
    lea r8, [g_stq_layer_to_moe]
    movsx edx, byte [r8 + r14]
    test edx, edx
    js .le_nx
    mov edi, ebx
    mov esi, r14d
    call stq_upload_layer_experts
.le_nx:
    inc r14d
    jmp .le_lp
.rk_exp_nx:
    inc ebx
    jmp .rk_exp

.exp_done:
    ; Unmap shard mmaps (keep g_stq_shard_fds open when SSD streaming is active)
    xor ebx, ebx
.un_lp:
    cmp ebx, [g_stq_n_shards]
    jae .un_done
    lea r8, [stq_shard_bases]
    mov rdi, [r8 + rbx * 8]
    lea r8, [stq_shard_sizes]
    mov rsi, [r8 + rbx * 8]
    mov eax, SYS_munmap
    syscall
    cmp dword [g_ws_active], 0
    je .cl_fd
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_RAM_TO_VRAM
    jne .un_nx
.cl_fd:
    lea r8, [g_stq_shard_fds]
    mov edi, [r8 + rbx * 4]
    mov eax, SYS_close
    syscall
.un_nx:
    inc ebx
    jmp .un_lp
.un_done:
    ; Optional O_DIRECT reopen and probe when --stream-odirect is requested
    cmp dword [g_ws_active], 0
    je .od_skip
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_RAM_TO_VRAM
    je .od_skip
    cmp dword [g_ws_odirect_opt], 0
    je .od_skip

    xor ebx, ebx
.od_open_lp:
    cmp ebx, [g_stq_n_shards]
    jae .od_probe
    mov rdi, r12
    lea esi, [ebx + 1]
    call stq_fmt_shard_path
    mov edi, AT_FDCWD
    lea rsi, [stq_path_buf]
    mov edx, (O_RDONLY | WS_O_DIRECT)
    xor r10d, r10d
    mov eax, SYS_openat
    syscall
    test rax, rax
    js .od_reopen_buf
    mov r13d, eax
    lea r8, [g_stq_shard_fds]
    mov edi, [r8 + rbx * 4]
    mov [r8 + rbx * 4], r13d
    mov eax, SYS_close
    syscall
    inc ebx
    jmp .od_open_lp

.od_probe:
    ; Test direct O_DIRECT DMA into Pool B; if VM_PFNMAP rejects it, test bounce RAM
    lea r8, [g_stq_shard_fds]
    mov edi, [r8]
    mov rsi, [g_ws_pool_b_va]
    mov edx, 4096
    xor r10d, r10d
    mov eax, SYS_pread64
    syscall
    cmp rax, 4096
    jne .od_probe_bounce
    or dword [g_m5_cfg + M5Config.ws_cfg_flags], WS_CFG_ODIRECT
    jmp .od_skip

.od_probe_bounce:
    lea r8, [g_stq_shard_fds]
    mov edi, [r8]
    mov rsi, [stq_stage_buf]
    mov edx, 4096
    xor r10d, r10d
    mov eax, SYS_pread64
    syscall
    cmp rax, 4096
    jne .od_reopen_buf
    or dword [g_m5_cfg + M5Config.ws_cfg_flags], (WS_CFG_ODIRECT | WS_CFG_ODIRECT_BOUNCE)
    jmp .od_skip

.od_reopen_buf:
    xor ebx, ebx
.od_rb_lp:
    cmp ebx, [g_stq_n_shards]
    jae .od_skip
    mov rdi, r12
    lea esi, [ebx + 1]
    call stq_fmt_shard_path
    mov edi, AT_FDCWD
    lea rsi, [stq_path_buf]
    mov edx, O_RDONLY
    xor r10d, r10d
    mov eax, SYS_openat
    syscall
    test rax, rax
    js .stq_err_io
    mov r13d, eax
    lea r8, [g_stq_shard_fds]
    mov edi, [r8 + rbx * 4]
    mov [r8 + rbx * 4], r13d
    mov eax, SYS_close
    syscall
    inc ebx
    jmp .od_rb_lp

.od_skip:
    mov rdi, [stq_stage_buf]
    mov rsi, STQ_STAGE_BYTES
    mov eax, SYS_munmap
    syscall

    ; Print compact summary banner
    lea rdi, [m_stq_sh]
    call kfd_print_str
    mov edi, [g_stq_n_shards]
    call stq_print_u64
    lea rdi, [m_stq_dim]
    call kfd_print_str
    mov edi, [g_m5_cfg + M5Config.dim]
    call stq_print_u64
    lea rdi, [m_stq_lay]
    call kfd_print_str
    mov edi, [g_m5_cfg + M5Config.n_main_layers]
    call stq_print_u64
    lea rdi, [m_stq_moe]
    call kfd_print_str
    mov edi, [g_m5_cfg + M5Config.n_moe_total]
    call stq_print_u64
    cmp dword [g_ws_active], 0
    je .pr_res
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_SSD_TO_UNIFIED
    je .pr_uni
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_SSD_TO_RAM_TO_VRAM
    je .pr_s2r
    lea rdi, [m_stq_ws_r2v]
    jmp .pr_go
.pr_uni:
    lea rdi, [m_stq_ws_uni]
    jmp .pr_go
.pr_s2r:
    lea rdi, [m_stq_ws_s2r]
    jmp .pr_go
.pr_res:
    lea rdi, [m_stq_res]
.pr_go:
    call kfd_print_str
    lea rdi, [m_stq_done]
    call kfd_print_str

    xor eax, eax
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

.stq_err_mm:
    mov edi, 0xBAD50010
    jmp stq_fatal
.stq_err_io:
    mov edi, 0xBAD50011
    jmp stq_fatal
.stq_err_nosh:
    mov edi, 0xBAD50012
    jmp stq_fatal
.stq_err_ws:
    mov edi, 0xBAD50013
    jmp stq_fatal
