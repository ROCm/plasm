; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/qwen4-stq/qwen4_stq_loader.asm
; Pure Zero-Libc Safetensors Loader for Qwen4-35B-A3B Sushi 2.0 STQ Packs
;
; Loads directly from a pack directory (no offline packer):
;   1. config.json -> STQ codebook/window params (spec1-w15/w16, pair1-w16/w18)
;   2. model-trunk.safetensors -> skips vision; keeps embed_tokens in host mmap;
;      repacks MLX 8-bit affine dense tensors to Q8_0/BF16, converts norms
;      (already folded, no +1.0) to F32, permutes GDN V-heads (GDN_PERM),
;      computes ssm_a = -exp(A_log), converts ple.conv1d to F16, loads PLE hash
;   3. trunk-stq.safetensors -> uploads STQ SPEC1 trunk + lm_head (any rate n),
;      applying GDN_PERM to GDN in_proj_qkv/in_proj_z/out_proj
;   4. layer-0..39.safetensors + mtp-0.safetensors -> uploads STQ PAIR1 routed
;      experts (.g0..gN or ungrouped, any even n in [24..64]) and builds
;      per-layer Q4ExpDesc[256] lookup tables in VRAM
;   5. ngram-00000..00010.safetensors -> opens FDs and indexes 128 BF16 shards
;      for pread64 PLE lookups (0 VRAM)
;
; Exports:
;   qwen4_stq_load_model(rdi = model_dir) -> eax (0 ok)
;   qwen4_stq_embed_token(edi = tok_id, rsi = dst_f32_2048)
;   qwen4_stq_ple_lookup(rdi = tok_hist_u32, esi = pos, rdx = dst_f32_2048)
;   qwen4_stq_spec1_params(edi = rate_n, esi = win_mask) -> rax = (mask<<32)|mult
; ============================================================================

bits 64
default rel

%include "kfd_consts.inc"
%include "qwen4_stq_consts.inc"
%include "stq_tables.inc"
%include "ws_bridge.inc"

extern kfd_alloc
extern kfd_print_str
extern kfd_print_hex64
extern ws_alloc_contig
extern ws_print_banner
extern ws_meta_size
extern ws_init
extern ws_destroy
extern ws_set_rec
extern ws_set_rec_file
extern ws_preload_host
extern ws_prefetch_batch
extern ws_wait_batch
extern ws_unpin_batch
extern ws_get_stats
extern ws_kfd_copy_init
extern ws_kfd_copy_submit
extern ws_kfd_copy_done
extern ws_kfd_copy_flush
extern ws_kfd_copy_fini

%define WS_STAGE_BYTES          (2 * 1024 * 1024)
%define WS_EXP_TABLES_BYTES     (Q4_N_LAYER * Q4_N_EXPERT * Q4ExpDesc_size) ; 983040 B (< 1 MiB)
%define WS_HOST_IDS_BYTES       16384
%define WS_KFD_COPY_BYTES       256

%define VRAM_CHUNK_BYTES        0x20000000  ; 512 MiB bump chunks
%define MAX_MT_ENTRIES          2048
%define MAX_EXP_GROUPS          16
%define MAX_PLE_FILES           32
%define MAX_PLE_SHARDS          128
%define PLE_CACHE_ROWS          65536
%define PLE_CACHE_MASK          65535
%define PLE_URING_ENTRIES       256
%define PLE_WAVE_MAX            256
%define PLE_BATCH_BUF_SZ        0x40000     ; 256 KiB (supports up to 512 toks x 16 heads)
%define PLE_OFF_ROW_ID          0x00000     ; u64[8192] (64 KiB)
%define PLE_OFF_OUT_PTR         0x10000     ; u64[8192] (64 KiB)
%define PLE_OFF_MISS_IDX        0x20000     ; u32[8192] (32 KiB)
%define PLE_OFF_UNIQ_ROW        0x28000     ; u64[256]  (2 KiB)
%define PLE_OFF_UNIQ_SLOT       0x28800     ; u64[256]  (2 KiB)
%define PLE_OFF_UNIQ_FD         0x29000     ; u32[256]  (1 KiB)
%define PLE_OFF_UNIQ_OFF        0x29400     ; u64[256]  (2 KiB)
%define PLE_OFF_RAW_IO          0x2A000     ; 256 * 256B (64 KiB, ends 0x3A000)

; Safetensors dtype codes
%define DTYPE_F32               0
%define DTYPE_F16               1
%define DTYPE_BF16              2
%define DTYPE_U16               3
%define DTYPE_U32               4
%define DTYPE_I64               5
%define DTYPE_U8                6

; Parsed safetensors tensor descriptor passed to callbacks (96 bytes)
struc StTensor
    .name_ptr:      resq 1      ; +0x00
    .name_len:      resq 1      ; +0x08
    .data_ptr:      resq 1      ; +0x10 file_base + 8 + hdr_len + off_lo (or 0 if fd-only)
    .file_off:      resq 1      ; +0x18 8 + hdr_len + off_lo
    .byte_len:      resq 1      ; +0x20 off_hi - off_lo
    .dtype:         resd 1      ; +0x28
    .rank:          resd 1      ; +0x2C
    .shape:         resq 5      ; +0x30..0x57
    .pad:           resq 1      ; +0x58..0x5F
endstruc

; Model-trunk affine/dense triplet slot (48 bytes)
struc MtSlot
    .w_ptr:         resq 1      ; +0x00 weight data ptr
    .s_ptr:         resq 1      ; +0x08 scales data ptr
    .b_ptr:         resq 1      ; +0x10 biases data ptr
    .w_bytes:       resq 1      ; +0x18
    .rows:          resd 1      ; +0x20
    .cols:          resd 1      ; +0x24
    .w_dtype:       resd 1      ; +0x28
    .s_dtype:       resd 1      ; +0x2C
endstruc

; Per-layer model-trunk staging record (for 41 layers: 0..39 + 40 MTP)
; Indices into mt_slots:
;   0=hc_attn_norm, 1=hc_attn_dn, 2=hc_attn_inj, 3=hc_attn_up
;   4=hc_ffn_norm,  5=hc_ffn_dn,  6=hc_ffn_inj,  7=hc_ffn_up
;   8=aux_a (in_proj_a / q_norm), 9=aux_b (in_proj_b / k_norm)
;   10=aux_c (conv1d / idx_q_ln), 11=aux_d (dt_bias / idx_k_ln)
;   12=aux_e (A_log), 13=aux_f (linear_attn.norm)
;   14=router, 15=shexp_gate
;   16..23 (MTP layer 40 only): q, k, v, o, idx_qk, shg, shu, shd
%define MT_PER_LAYER            24
; Global slots at base 41*24 = 984:
;   0=embed, 1=out_hc_norm, 2=out_hc_dn, 3=out_hc_up
;   4=ple_key, 5=ple_val, 6=ple_nk, 7=ple_nq, 8=ple_nc, 9=ple_conv
;   10=ple_mult, 11=ple_off, 12=ple_voc
;   13=mtp_enorm, 14=mtp_hnorm, 15=mtp_fc_emb, 16=mtp_fc_hid
;   17=mtp_hc_norm, 18=mtp_hc_dn, 19=mtp_hc_up
%define MT_GLOBAL_BASE          (Q4_TOTAL_LAYERS * MT_PER_LAYER)
%define MT_TOTAL_SLOTS          (MT_GLOBAL_BASE + 24)

; Expert group staging entry (80 bytes) for one layer shard
struc ExpGrp
    .g_tr:          resq 1      ; +0x00 GPU VA
    .u_tr:          resq 1      ; +0x08
    .d_tr:          resq 1      ; +0x10
    .g_suh:         resq 1      ; +0x18
    .g_svh:         resq 1      ; +0x20
    .u_suh:         resq 1      ; +0x28
    .u_svh:         resq 1      ; +0x30
    .d_suh:         resq 1      ; +0x38
    .d_svh:         resq 1      ; +0x40
    .count:         resd 1      ; +0x48 experts in this group
    .g_n:           resd 1      ; +0x4C
    .u_n:           resd 1      ; +0x50
    .d_n:           resd 1      ; +0x54
endstruc

section .rodata
align 4
gdn_perm:
    dd  0,  2,  4,  6,  8, 10, 12, 14, 16, 18, 20, 22, 24, 26, 28, 30
    dd  1,  3,  5,  7,  9, 11, 13, 15, 17, 19, 21, 23, 25, 27, 29, 31

align 4
spec1_w15_tbl:
    STQ_EMIT_SPEC1_W15_TABLE
spec1_w16_tbl:
    STQ_EMIT_SPEC1_W16_TABLE

align 4
f_inv_127:      dd 0x3C010204   ; 1.0f / 127.0f
f_127:          dd 0x42FE0000   ; 127.0f
f_neg_127:      dd 0xC2FE0000   ; -127.0f
f_log2e:        dd 0x3FB8AA3B   ; log2(e)
f_ln2:          dd 0x3F317218   ; ln(2)
f_half:         dd 0x3F000000   ; 0.5f

; Strings
s_slash:            db '/',0
s_cfg_json:         db 'config.json',0
s_model_trunk:      db 'model-trunk.safetensors',0
s_trunk_stq:        db 'trunk-stq.safetensors',0
s_mtp_0:            db 'mtp-0.safetensors',0
s_layer_pfx:        db 'layer-',0
s_ngram_pfx:        db 'ngram-',0
s_st_ext:           db '.safetensors',0

s_meta_key:         db '__metadata__',0
s_k_dtype:          db 'dtype',0
s_k_shape:          db 'shape',0
s_k_offsets:        db 'data_offsets',0
s_dt_f32:           db 'F32',0
s_dt_f16:           db 'F16',0
s_dt_bf16:          db 'BF16',0
s_dt_u16:           db 'U16',0
s_dt_u32:           db 'U32',0
s_dt_i64:           db 'I64',0
s_dt_u8:            db 'U8',0

s_cfg_trunk_q:      db '"trunk_quant"',0
s_cfg_exp_q:        db '"expert_quant"',0
s_cfg_window:       db '"window"',0
s_cfg_tile_ord:     db '"tile_order"',0
s_cfg_pair_maj:     db 'pair_major',0

s_pfx_lm_m:         db 'language_model.model.',0
s_pfx_m_lm:         db 'model.language_model.',0
s_pfx_lm_mtp:       db 'language_model.mtp.',0
s_pfx_m_mtp:        db 'model.language_model.mtp.',0
s_pfx_lm_head:      db 'language_model.lm_head.',0
s_pfx_lm_head2:     db 'lm_head.',0
s_pfx_layers:       db 'layers.',0
s_pfx_embed:        db 'embed_tokens.',0
s_pfx_hcmix:        db 'hyper_connection_mixer.',0
s_pfx_ple:          db 'ple.',0
s_pfx_attn_hc:      db 'attn_hyper_connection.',0
s_pfx_mlp_hc:       db 'mlp_hyper_connection.',0
s_pfx_lin_attn:     db 'linear_attn.',0
s_pfx_self_attn:    db 'self_attn.',0
s_pfx_mlp:          db 'mlp.',0
s_pfx_switch:       db 'mlp.switch_mlp.',0
s_pfx_shexp:        db 'shared_expert.',0
s_pfx_idx:          db 'indexer.',0
s_pfx_fc_emb:       db 'fc_embedding.',0
s_pfx_fc_hid:       db 'fc_hidden.',0
s_pfx_pre_emb:      db 'pre_fc_norm_embedding.',0
s_pfx_pre_hid:      db 'pre_fc_norm_hidden.',0
s_pfx_ngram_sh:     db 'ple.ple_embedding.ngram_embedding.shard_',0

s_s_weight:         db 'weight',0
s_s_scales:         db 'scales',0
s_s_biases:         db 'biases',0
s_s_trellis:        db 'trellis',0
s_s_suh:            db 'suh',0
s_s_svh:            db 'svh',0
s_s_hc_norm:        db 'hc_norm.weight',0
s_s_in_dn:          db 'input_mix_weight_down.',0
s_s_blk_inj:        db 'block_inject_weight.weight',0
s_s_in_up:          db 'input_mix_weight_up.',0
s_s_in_qkv:         db 'in_proj_qkv.',0
s_s_in_z:           db 'in_proj_z.',0
s_s_in_a:           db 'in_proj_a.',0
s_s_in_b:           db 'in_proj_b.',0
s_s_out_proj:       db 'out_proj.',0
s_s_conv1d:         db 'conv1d.weight',0
s_s_dt_bias:        db 'dt_bias',0
s_s_a_log:          db 'A_log',0
s_s_norm_w:         db 'norm.weight',0
s_s_q_proj:         db 'q_proj.',0
s_s_k_proj:         db 'k_proj.',0
s_s_v_proj:         db 'v_proj.',0
s_s_o_proj:         db 'o_proj.',0
s_s_q_norm:         db 'q_norm.weight',0
s_s_k_norm:         db 'k_norm.weight',0
s_s_idx_qk:         db 'index_qk_proj.',0
s_s_idx_qn:         db 'q_layernorm.weight',0
s_s_idx_kn:         db 'k_layernorm.weight',0
s_s_gate_w:         db 'gate.weight',0
s_s_sh_gate_w:      db 'shared_expert_gate.weight',0
s_s_gate_proj:      db 'gate_proj.',0
s_s_up_proj:        db 'up_proj.',0
s_s_down_proj:      db 'down_proj.',0
s_s_key_proj:       db 'key_proj.',0
s_s_val_proj:       db 'value_proj.',0
s_s_norm_key:       db 'norm_key.weight',0
s_s_norm_qry:       db 'norm_query.weight',0
s_s_norm_conv:      db 'norm_conv.weight',0
s_s_ple_mult:       db 'ple_embedding.layer_multipliers',0
s_s_ple_off:        db 'ple_embedding.ngram_heads_offsets',0
s_s_ple_voc:        db 'ple_embedding.ngram_heads_vocab_sizes',0

m_load_start:       db '[QWEN4-STQ] Loading pack: ',0
m_load_vram:        db '[QWEN4-STQ] Resident GPU weights loaded: ',0
m_load_mib:         db ' MiB (PLE 128 BF16 shards via pread)',10,0
m_load_err:         db '[QWEN4-STQ] FATAL loader error code=0x',0
m_nl:               db 10,0

section .bss
align 16
global g_layers
global g_vram_weights_bytes
global g_out_hc_norm
global g_out_hc_down
global g_out_hc_up
global g_ple_key
global g_ple_val
global g_ple_nk
global g_ple_nq
global g_ple_nc
global g_ple_conv
global g_lm_trellis
global g_lm_suh
global g_lm_svh
global g_lm_n
global g_lm_w2bit
global g_mtp_enorm
global g_mtp_hnorm
global g_mtp_eh_proj
global g_mtp_hc_norm
global g_mtp_hc_down
global g_mtp_hc_up
global g_trunk_win_mask
global g_exp_flags
global g_has_mtp
global g_has_ple
global g_ws_opts
global g_ws_no_promote
global g_ws_explicit_mode
global g_ws_active
global g_ws_mode
global g_ws_pool_a_bytes
global g_ws_pool_b_bytes
global g_ws_host_ids
global g_ws_can_lookahead

g_layers:               resb Q4_TOTAL_LAYERS * Q4StqLayer_size
g_vram_weights_bytes:   resq 1
g_out_hc_norm:          resq 1
g_out_hc_down:          resq 1
g_out_hc_up:            resq 1
g_ple_key:              resq 1
g_ple_val:              resq 1
g_ple_nk:               resq 1
g_ple_nq:               resq 1
g_ple_nc:               resq 1
g_ple_conv:             resq 1
g_lm_trellis:           resq 1
g_lm_suh:               resq 1
g_lm_svh:               resq 1
g_lm_n:                 resd 1
g_trunk_win_mask:       resd 1
g_exp_flags:            resd 1
g_has_mtp:              resd 1
g_has_ple:              resd 1
g_pad0:                 resd 1
g_lm_w2bit:             resq 1
g_mtp_enorm:            resq 1
g_mtp_hnorm:            resq 1
g_mtp_eh_proj:          resq 1
g_mtp_hc_norm:          resq 1
g_mtp_hc_down:          resq 1
g_mtp_hc_up:            resq 1

; VRAM bump allocator state
vram_cur_va:            resq 1
vram_cur_rem:           resq 1

; Host embed_tokens MLX 8-bit affine pointers (inside mmap'd model-trunk)
emb_w_ptr:              resq 1
emb_s_ptr:              resq 1
emb_b_ptr:              resq 1
emb_s_dtype:            resd 1
emb_pad:                resd 1

; PLE hash params & sharded BF16 pread table
ple_mult:               resq 4
ple_off:                resq 16
ple_voc:                resq 16
ple_rows_per_shard:     resq 1
ple_n_files:            resd 1
ple_n_shards_found:     resd 1
ple_fds:                resd MAX_PLE_FILES
ple_shard_fd:           resd MAX_PLE_SHARDS
ple_shard_off:          resq MAX_PLE_SHARDS

; PLE RowCache (65536 direct-mapped BF16 rows) + io_uring (QD=256) state
ple_cache_keys:         resq 1
ple_cache_vals:         resq 1
ple_batch_buf:          resq 1
ple_uring_fd:           resd 1
ple_uring_sq_mask:      resd 1
ple_uring_cq_mask:      resd 1
ple_uring_pad:          resd 1
ple_uring_sq_ring:      resq 1
ple_uring_cq_ring:      resq 1
ple_uring_sqes:         resq 1
ple_uring_sq_head:      resq 1
ple_uring_sq_tail:      resq 1
ple_uring_sq_array:     resq 1
ple_uring_cq_head:      resq 1
ple_uring_cq_tail:      resq 1
ple_uring_cqes:         resq 1

; Temporary staging tables used during load
mt_slots:               resb MT_TOTAL_SLOTS * MtSlot_size
exp_grps:               resb MAX_EXP_GROUPS * ExpGrp_size
cur_exp_layer:          resd 1
cur_exp_max_g:          resd 1
cur_ple_fd:             resd 1
cur_pad:                resd 1

; Weight streaming state (active only when --stream-* options are set)
alignb 16
g_ws_opts:              resb WsCliOpts_size
alignb 16
g_ws:                   resb WsEngine_size
alignb 16
g_ws_copy:              resb WS_KFD_COPY_BYTES
g_ws_active:            resd 1
g_ws_mode:              resd 1
g_ws_no_promote:        resd 1
g_ws_explicit_mode:     resd 1
g_ws_copy_inited:       resd 1
g_ws_can_lookahead:     resd 1
g_ws_pend_n:            resd 1
g_ws_hot_cap:           resd 1
g_ws_last_io_seq:       resq 1
g_ws_slot_bytes:        resq 1
g_ws_total_exp_bytes:   resq 1
g_ws_pool_a_bytes:      resq 1
g_ws_pool_b_bytes:      resq 1
g_ws_pool_a_va:         resq 1
g_ws_pool_b_va:         resq 1
g_ws_meta_mem:          resq 1
g_ws_meta_bytes:        resq 1
g_ws_exp_tables_va:     resq 1
g_ws_host_ids:          resq 1
ws_descs_tmp:           resq 1
ws_stage_buf:           resq 1
g_ws_layer_fds:         resd Q4_N_LAYER
g_ws_pend_ids:          resd Q4_N_EXPERT

; Scratch buffers
path_buf:               resb 1024
stat_buf:               resb 144
cfg_buf:                resb 65536
hdr_small_buf:          resb 65536
ple_read_buf:           resb 256
alignb 16
q8_tmp_f32:             resd 64
alignb 16
exp_desc_tmp:           resb Q4_N_EXPERT * Q4ExpDesc_size

section .text
global qwen4_stq_load_model
global qwen4_stq_embed_token
global qwen4_stq_ple_lookup
global qwen4_stq_ple_lookup_batch
global qwen4_stq_spec1_params
global qwen4_stq_ws_init_copy
global qwen4_stq_ws_resolve_layer
global qwen4_stq_ws_unpin_layer
global qwen4_stq_ws_unpin_pending
global qwen4_stq_ws_defer_unpin
global qwen4_stq_ws_prefetch_all_layer
global qwen4_stq_ws_wait_all_layer
global qwen4_stq_ws_unpin_all_layer
global qwen4_stq_ws_touch_hot_layer
global qwen4_stq_ws_get_stats
global qwen4_stq_ws_fini

; ============================================================================
; loader_fatal(rdi = code)
; ============================================================================
loader_fatal:
    push rdi
    lea rdi, [m_load_err]
    call kfd_print_str
    pop rdi
    call kfd_print_hex64
    lea rdi, [m_nl]
    call kfd_print_str
    mov edi, 1
    mov eax, SYS_exit_group
    syscall

; print_u64_dec(rdi = val)
print_u64_dec:
    sub rsp, 32
    lea rsi, [rsp + 31]
    mov byte [rsi], 0
    mov rax, rdi
    mov r8d, 10
.lp:
    xor edx, edx
    div r8
    add dl, '0'
    dec rsi
    mov [rsi], dl
    test rax, rax
    jnz .lp
    mov rdi, rsi
    call kfd_print_str
    add rsp, 32
    ret

; ============================================================================
; qwen4_stq_spec1_params(edi = rate_n, esi = win_mask) -> rax = (mask<<32)|mult
; Looks up {mult, mask} for even rate_n in [16..128] in spec1-w15 or spec1-w16.
; ============================================================================
qwen4_stq_spec1_params:
    cmp edi, STQ_SPEC1_N_LO
    jb .bad
    cmp edi, STQ_SPEC1_N_HI
    ja .bad
    test edi, 1
    jnz .bad
    mov eax, edi
    sub eax, STQ_SPEC1_N_LO
    shr eax, 1                      ; index 0..56
    lea rdx, [spec1_w15_tbl]
    cmp esi, STQ_SPEC1_W16_MASK
    jne .use_tbl
    lea rdx, [spec1_w16_tbl]
.use_tbl:
    mov rax, [rdx + rax * 8]        ; lo32 = mult, hi32 = mask
    ret
.bad:
    mov rdi, 0x5101
    jmp loader_fatal

; ============================================================================
; vram_alloc(rdi = bytes) -> rax = 64B-aligned GPU VA
; ============================================================================
vram_alloc:
    push rbx
    push r12
    mov rbx, rdi
    add rbx, 63
    and rbx, ~63                    ; align to 64B
    test rbx, rbx
    jnz .non_zero
    mov rbx, 64
.non_zero:
    cmp rbx, [vram_cur_rem]
    jbe .bump

    ; Allocate a new chunk >= max(align64k(rbx), VRAM_CHUNK_BYTES)
    mov r12, rbx
    add r12, 0xFFFF
    and r12, ~0xFFFF
    mov rax, VRAM_CHUNK_BYTES
    cmp r12, rax
    cmovb r12, rax

    mov rdi, r12
    mov rsi, KFD_ALLOC_VRAM_PUBLIC
    call kfd_alloc
    test rax, rax
    jz .oom
    mov [vram_cur_va], rax
    mov [vram_cur_rem], r12

.bump:
    mov rax, [vram_cur_va]
    add [vram_cur_va], rbx
    sub [vram_cur_rem], rbx
    add [g_vram_weights_bytes], rbx
    pop r12
    pop rbx
    ret
.oom:
    mov rdi, 0x5102
    jmp loader_fatal

; ============================================================================
; Helper: build_path(rdi = dir, rsi = filename) -> rax = path_buf
; ============================================================================
build_path:
    lea rax, [path_buf]
    mov rcx, rax
.cp1:
    mov dl, [rdi]
    test dl, dl
    jz .sep
    mov [rcx], dl
    inc rdi
    inc rcx
    jmp .cp1
.sep:
    cmp rcx, rax
    je .cp2
    cmp byte [rcx - 1], '/'
    je .cp2
    mov byte [rcx], '/'
    inc rcx
.cp2:
    mov dl, [rsi]
    mov [rcx], dl
    test dl, dl
    jz .done
    inc rsi
    inc rcx
    jmp .cp2
.done:
    ret

; Helper: build_indexed_path(rdi = dir, rsi = prefix, edx = num, ecx = pad_digits) -> rax = path_buf
build_indexed_path:
    push rbx
    push r12
    push r13
    mov r12d, edx
    mov r13d, ecx
    call build_path                 ; path_buf = dir/prefix
    mov rcx, rax
.find_end:
    cmp byte [rcx], 0
    je .fmt_num
    inc rcx
    jmp .find_end
.fmt_num:
    ; Convert r12d to decimal with optional zero padding to r13d digits
    sub rsp, 32
    lea r8, [rsp + 31]
    mov eax, r12d
    xor ebx, ebx
.dig_lp:
    xor edx, edx
    mov r9d, 10
    div r9d
    add dl, '0'
    dec r8
    mov [r8], dl
    inc ebx
    test eax, eax
    jnz .dig_lp
.pad_lp:
    cmp ebx, r13d
    jae .cp_num
    dec r8
    mov byte [r8], '0'
    inc ebx
    jmp .pad_lp
.cp_num:
    test ebx, ebx
    jz .cp_ext
    mov al, [r8]
    mov [rcx], al
    inc r8
    inc rcx
    dec ebx
    jmp .cp_num
.cp_ext:
    add rsp, 32
    lea rsi, [s_st_ext]
.ext_lp:
    mov al, [rsi]
    mov [rcx], al
    test al, al
    jz .done
    inc rsi
    inc rcx
    jmp .ext_lp
.done:
    lea rax, [path_buf]
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; String matching helpers (slice: ptr=rdi, len=rsi; cstr=rdx)
; ============================================================================
; slice_eq_cstr(rdi=s, rsi=len, rdx=cstr) -> eax (1/0)
slice_eq_cstr:
    xor ecx, ecx
.lp:
    cmp rcx, rsi
    je .chk_end
    mov al, [rdx + rcx]
    test al, al
    jz .no
    cmp al, [rdi + rcx]
    jne .no
    inc rcx
    jmp .lp
.chk_end:
    cmp byte [rdx + rcx], 0
    jne .no
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; slice_strip_pfx(rdi=s, rsi=len, rdx=pfx_cstr) -> rax=new_s (0 if no match), rdx=new_len
slice_strip_pfx:
    xor ecx, ecx
.lp:
    mov al, [rdx + rcx]
    test al, al
    jz .matched
    cmp rcx, rsi
    jae .no
    cmp al, [rdi + rcx]
    jne .no
    inc rcx
    jmp .lp
.matched:
    lea rax, [rdi + rcx]
    mov rdx, rsi
    sub rdx, rcx
    ret
.no:
    xor eax, eax
    ret

; slice_parse_u32_dot(rdi=s, rsi=len) -> eax=val (-1 err), rdx=next_ptr, rcx=next_len (past '.')
slice_parse_u32_dot:
    test rsi, rsi
    jz .err
    xor eax, eax
    xor r8d, r8d
.lp:
    cmp r8, rsi
    jae .err
    movzx r9d, byte [rdi + r8]
    cmp r9b, '.'
    je .dot
    sub r9d, '0'
    cmp r9d, 9
    ja .err
    imul eax, eax, 10
    add eax, r9d
    inc r8
    jmp .lp
.dot:
    test r8, r8
    jz .err
    inc r8
    lea rdx, [rdi + r8]
    mov rcx, rsi
    sub rcx, r8
    ret
.err:
    mov eax, -1
    ret

; ============================================================================
; JSON primitives for safetensors header parsing
; ============================================================================
js_skip_ws:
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

; js_parse_str(rdi=p, rsi=end, rdx=out_ptr, rcx=out_len) -> rax=next_p (0 err)
js_parse_str:
    cmp rdi, rsi
    jae .err
    cmp byte [rdi], '"'
    jne .err
    inc rdi
    mov [rdx], rdi
    mov r8, rdi
.lp:
    cmp r8, rsi
    jae .err
    movzx eax, byte [r8]
    cmp al, '"'
    je .ok
    cmp al, '\'
    jne .adv
    add r8, 2
    cmp r8, rsi
    ja .err
    jmp .lp
.adv:
    inc r8
    jmp .lp
.ok:
    mov rax, r8
    sub rax, rdi
    mov [rcx], rax
    lea rax, [r8 + 1]
    ret
.err:
    xor eax, eax
    ret

; js_parse_u64(rdi=p, rsi=end, rdx=out_val) -> rax=next_p (0 err)
js_parse_u64:
    cmp rdi, rsi
    jae .err
    movzx eax, byte [rdi]
    sub eax, '0'
    cmp eax, 9
    ja .err
    xor r8d, r8d
.lp:
    cmp rdi, rsi
    jae .done
    movzx eax, byte [rdi]
    sub eax, '0'
    cmp eax, 9
    ja .done
    imul r8, r8, 10
    add r8, rax
    inc rdi
    jmp .lp
.done:
    mov [rdx], r8
    mov rax, rdi
    ret
.err:
    xor eax, eax
    ret

; js_skip_val(rdi=p, rsi=end) -> rax=next_p (0 err)
js_skip_val:
    cmp rdi, rsi
    jae .err
    movzx eax, byte [rdi]
    cmp al, '"'
    je .str
    cmp al, '{'
    je .nest
    cmp al, '['
    je .nest
.prim:
    cmp rdi, rsi
    jae .ok
    movzx eax, byte [rdi]
    cmp al, ','
    je .ok
    cmp al, '}'
    je .ok
    cmp al, ']'
    je .ok
    cmp al, ' '
    je .ok
    cmp al, 9
    je .ok
    cmp al, 10
    je .ok
    cmp al, 13
    je .ok
    inc rdi
    jmp .prim
.str:
    inc rdi
.str_lp:
    cmp rdi, rsi
    jae .err
    movzx eax, byte [rdi]
    cmp al, '"'
    je .str_end
    cmp al, '\'
    jne .str_nx
    add rdi, 2
    cmp rdi, rsi
    ja .err
    jmp .str_lp
.str_nx:
    inc rdi
    jmp .str_lp
.str_end:
    inc rdi
    mov rax, rdi
    ret
.nest:
    xor ecx, ecx                    ; depth
.nest_lp:
    cmp rdi, rsi
    jae .err
    movzx eax, byte [rdi]
    cmp al, '"'
    jne .not_q
    inc rdi
.q_lp:
    cmp rdi, rsi
    jae .err
    movzx eax, byte [rdi]
    cmp al, '"'
    je .q_end
    cmp al, '\'
    jne .q_nx
    add rdi, 2
    cmp rdi, rsi
    ja .err
    jmp .q_lp
.q_nx:
    inc rdi
    jmp .q_lp
.q_end:
    inc rdi
    jmp .nest_lp
.not_q:
    cmp al, '{'
    je .inc_d
    cmp al, '['
    je .inc_d
    cmp al, '}'
    je .dec_d
    cmp al, ']'
    je .dec_d
    inc rdi
    jmp .nest_lp
.inc_d:
    inc ecx
    inc rdi
    jmp .nest_lp
.dec_d:
    dec ecx
    inc rdi
    test ecx, ecx
    jnz .nest_lp
.ok:
    mov rax, rdi
    ret
.err:
    xor eax, eax
    ret

; ============================================================================
; parse_st_header_buf(rdi=hdr_ptr, rsi=hdr_len, rdx=data_base_ptr, rcx=file_data_off,
;                     r8=callback(StTensor*), r9=cb_ctx) -> eax (0 ok, <0 err)
; ============================================================================
parse_st_header_buf:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 152                    ; [rsp+0..95] StTensor, [rsp+96..143] locals

    ; Save args in locals:
    ;   [rsp+96]  = end ptr
    ;   [rsp+104] = data_base_ptr
    ;   [rsp+112] = file_data_off
    ;   [rsp+120] = callback
    ;   [rsp+128] = cb_ctx
    ;   [rsp+136] = tmp_ptr
    ;   [rsp+144] = tmp_len
    lea rax, [rdi + rsi]
    mov [rsp + 96], rax
    mov [rsp + 104], rdx
    mov [rsp + 112], rcx
    mov [rsp + 120], r8
    mov [rsp + 128], r9

    mov rbx, rdi                    ; p
    mov r12, rax                    ; end

    mov rdi, rbx
    mov rsi, r12
    call js_skip_ws
    mov rbx, rax
    cmp rbx, r12
    jae .err
    cmp byte [rbx], '{'
    jne .err
    inc rbx

.top_lp:
    mov rdi, rbx
    mov rsi, r12
    call js_skip_ws
    mov rbx, rax
    cmp rbx, r12
    jae .err
    cmp byte [rbx], '}'
    je .ok
    cmp byte [rbx], ','
    jne .parse_key
    inc rbx
    jmp .top_lp

.parse_key:
    mov rdi, rbx
    mov rsi, r12
    lea rdx, [rsp + StTensor.name_ptr]
    lea rcx, [rsp + StTensor.name_len]
    call js_parse_str
    test rax, rax
    jz .err
    mov rbx, rax

    mov rdi, rbx
    mov rsi, r12
    call js_skip_ws
    mov rbx, rax
    cmp rbx, r12
    jae .err
    cmp byte [rbx], ':'
    jne .err
    inc rbx

    mov rdi, rbx
    mov rsi, r12
    call js_skip_ws
    mov rbx, rax

    ; Check __metadata__
    mov rdi, [rsp + StTensor.name_ptr]
    mov rsi, [rsp + StTensor.name_len]
    lea rdx, [s_meta_key]
    call slice_eq_cstr
    test eax, eax
    jz .tensor_obj
    mov rdi, rbx
    mov rsi, r12
    call js_skip_val
    test rax, rax
    jz .err
    mov rbx, rax
    jmp .top_lp

.tensor_obj:
    cmp rbx, r12
    jae .err
    cmp byte [rbx], '{'
    jne .err
    inc rbx

    ; Init tensor fields
    mov dword [rsp + StTensor.dtype], -1
    mov dword [rsp + StTensor.rank], 0
    mov qword [rsp + StTensor.file_off], 0
    mov qword [rsp + StTensor.byte_len], 0
    xor r14d, r14d                  ; off_lo
    xor r15d, r15d                  ; off_hi

.field_lp:
    mov rdi, rbx
    mov rsi, r12
    call js_skip_ws
    mov rbx, rax
    cmp rbx, r12
    jae .err
    cmp byte [rbx], '}'
    je .tensor_done
    cmp byte [rbx], ','
    jne .field_key
    inc rbx
    jmp .field_lp

.field_key:
    mov rdi, rbx
    mov rsi, r12
    lea rdx, [rsp + 136]
    lea rcx, [rsp + 144]
    call js_parse_str
    test rax, rax
    jz .err
    mov rbx, rax

    mov rdi, rbx
    mov rsi, r12
    call js_skip_ws
    mov rbx, rax
    cmp rbx, r12
    jae .err
    cmp byte [rbx], ':'
    jne .err
    inc rbx

    mov rdi, rbx
    mov rsi, r12
    call js_skip_ws
    mov rbx, rax

    ; Match "dtype"
    mov rdi, [rsp + 136]
    mov rsi, [rsp + 144]
    lea rdx, [s_k_dtype]
    call slice_eq_cstr
    test eax, eax
    jnz .do_dtype

    ; Match "shape"
    mov rdi, [rsp + 136]
    mov rsi, [rsp + 144]
    lea rdx, [s_k_shape]
    call slice_eq_cstr
    test eax, eax
    jnz .do_shape

    ; Match "data_offsets"
    mov rdi, [rsp + 136]
    mov rsi, [rsp + 144]
    lea rdx, [s_k_offsets]
    call slice_eq_cstr
    test eax, eax
    jnz .do_offsets

    ; Skip unknown field
    mov rdi, rbx
    mov rsi, r12
    call js_skip_val
    test rax, rax
    jz .err
    mov rbx, rax
    jmp .field_lp

.do_dtype:
    mov rdi, rbx
    mov rsi, r12
    lea rdx, [rsp + 136]
    lea rcx, [rsp + 144]
    call js_parse_str
    test rax, rax
    jz .err
    mov rbx, rax
    ; Classify dtype
    mov rdi, [rsp + 136]
    mov rsi, [rsp + 144]
    lea rdx, [s_dt_bf16]
    call slice_eq_cstr
    test eax, eax
    jnz .set_bf16
    mov rdi, [rsp + 136]
    mov rsi, [rsp + 144]
    lea rdx, [s_dt_f16]
    call slice_eq_cstr
    test eax, eax
    jnz .set_f16
    mov rdi, [rsp + 136]
    mov rsi, [rsp + 144]
    lea rdx, [s_dt_u16]
    call slice_eq_cstr
    test eax, eax
    jnz .set_u16
    mov rdi, [rsp + 136]
    mov rsi, [rsp + 144]
    lea rdx, [s_dt_u32]
    call slice_eq_cstr
    test eax, eax
    jnz .set_u32
    mov rdi, [rsp + 136]
    mov rsi, [rsp + 144]
    lea rdx, [s_dt_f32]
    call slice_eq_cstr
    test eax, eax
    jnz .set_f32
    mov rdi, [rsp + 136]
    mov rsi, [rsp + 144]
    lea rdx, [s_dt_i64]
    call slice_eq_cstr
    test eax, eax
    jnz .set_i64
    mov dword [rsp + StTensor.dtype], DTYPE_U8
    jmp .field_lp
.set_bf16:
    mov dword [rsp + StTensor.dtype], DTYPE_BF16
    jmp .field_lp
.set_f16:
    mov dword [rsp + StTensor.dtype], DTYPE_F16
    jmp .field_lp
.set_u16:
    mov dword [rsp + StTensor.dtype], DTYPE_U16
    jmp .field_lp
.set_u32:
    mov dword [rsp + StTensor.dtype], DTYPE_U32
    jmp .field_lp
.set_f32:
    mov dword [rsp + StTensor.dtype], DTYPE_F32
    jmp .field_lp
.set_i64:
    mov dword [rsp + StTensor.dtype], DTYPE_I64
    jmp .field_lp

.do_shape:
    cmp rbx, r12
    jae .err
    cmp byte [rbx], '['
    jne .err
    inc rbx
    xor r13d, r13d                  ; rank
.sh_lp:
    mov rdi, rbx
    mov rsi, r12
    call js_skip_ws
    mov rbx, rax
    cmp rbx, r12
    jae .err
    cmp byte [rbx], ']'
    je .sh_end
    cmp byte [rbx], ','
    jne .sh_num
    inc rbx
    jmp .sh_lp
.sh_num:
    mov rdi, rbx
    mov rsi, r12
    lea rdx, [rsp + 136]
    call js_parse_u64
    test rax, rax
    jz .err
    mov rbx, rax
    cmp r13d, 5
    jae .sh_lp
    mov rdx, [rsp + 136]
    mov [rsp + StTensor.shape + r13 * 8], rdx
    inc r13d
    jmp .sh_lp
.sh_end:
    inc rbx
    mov [rsp + StTensor.rank], r13d
    jmp .field_lp

.do_offsets:
    cmp rbx, r12
    jae .err
    cmp byte [rbx], '['
    jne .err
    inc rbx
    mov rdi, rbx
    mov rsi, r12
    call js_skip_ws
    mov rdi, rax
    mov rsi, r12
    lea rdx, [rsp + 136]
    call js_parse_u64
    test rax, rax
    jz .err
    mov r14, [rsp + 136]
    mov rdi, rax
    mov rsi, r12
    call js_skip_ws
    cmp rax, r12
    jae .err
    cmp byte [rax], ','
    jne .err
    inc rax
    mov rdi, rax
    mov rsi, r12
    call js_skip_ws
    mov rdi, rax
    mov rsi, r12
    lea rdx, [rsp + 136]
    call js_parse_u64
    test rax, rax
    jz .err
    mov r15, [rsp + 136]
    mov rdi, rax
    mov rsi, r12
    call js_skip_ws
    cmp rax, r12
    jae .err
    cmp byte [rax], ']'
    jne .err
    lea rbx, [rax + 1]
    jmp .field_lp

.tensor_done:
    inc rbx                         ; skip '}'
    mov rax, [rsp + 104]            ; data_base_ptr
    test rax, rax
    jz .no_mptr
    add rax, r14
.no_mptr:
    mov [rsp + StTensor.data_ptr], rax
    mov rax, [rsp + 112]            ; file_data_off
    add rax, r14
    mov [rsp + StTensor.file_off], rax
    mov rax, r15
    sub rax, r14
    mov [rsp + StTensor.byte_len], rax

    ; Invoke callback(rdi = &StTensor, rsi = cb_ctx)
    lea rdi, [rsp]
    mov rsi, [rsp + 128]
    mov rax, [rsp + 120]
    call rax
    jmp .top_lp

.ok:
    xor eax, eax
    add rsp, 152
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret
.err:
    mov eax, -1
    add rsp, 152
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

; ============================================================================
; mmap_ro(rdi = path) -> rax = base (0 if open failed), rdx = size
; ============================================================================
mmap_ro:
    push r12
    push r13
    mov rsi, rdi
    mov edi, AT_FDCWD
    mov edx, O_RDONLY
    xor r10d, r10d
    mov eax, SYS_openat
    syscall
    test rax, rax
    js .fail
    mov r12, rax

    mov edi, r12d
    lea rsi, [stat_buf]
    mov eax, SYS_fstat
    syscall
    test rax, rax
    js .fail_close
    mov r13, [stat_buf + 48]

    xor edi, edi
    mov rsi, r13
    mov edx, PROT_READ
    mov r10d, MAP_PRIVATE
    mov r8d, r12d
    xor r9d, r9d
    mov eax, SYS_mmap
    syscall
    test rax, rax
    js .fail_close
    push rax
    mov edi, r12d
    mov eax, SYS_close
    syscall
    pop rax
    mov rdx, r13
    pop r13
    pop r12
    ret
.fail_close:
    mov edi, r12d
    mov eax, SYS_close
    syscall
.fail:
    xor eax, eax
    xor edx, edx
    pop r13
    pop r12
    ret

; ============================================================================
; Numeric helpers: f32_to_f16, f16_to_f32, f32_to_bf16, expf_scalar
; ============================================================================
; cvt_f32_to_f16(xmm0 = f32) -> ax = u16 f16 (RNE)
cvt_f32_to_f16:
    vcvtps2ph xmm0, xmm0, 0
    movd eax, xmm0
    movzx eax, ax
    ret

; cvt_f16_to_f32(edi = u16) -> xmm0 = f32
cvt_f16_to_f32:
    vmovd xmm0, edi
    vcvtph2ps xmm0, xmm0
    ret

; cvt_f32_to_bf16(xmm0 = f32) -> ax = u16 bf16 (RNE)
cvt_f32_to_bf16:
    movd eax, xmm0
    mov edx, eax
    shr edx, 16
    and edx, 1
    add eax, 0x7FFF
    add eax, edx
    shr eax, 16
    ret

; expf_x87(xmm0 = x) -> xmm0 = exp(x) via pure SSE2 range-reduced degree-6 polynomial
expf_x87:
    mov eax, 0x3FB8AA3B             ; log2(e)
    movd xmm1, eax
    mulss xmm1, xmm0                ; t = x * log2(e)
    cvtss2si eax, xmm1              ; n = round(t)
    cmp eax, 127
    jle .n_hi_ok
    mov eax, 127
.n_hi_ok:
    cmp eax, -126
    jge .n_lo_ok
    mov eax, -126
.n_lo_ok:
    cvtsi2ss xmm1, eax              ; float(n)
    mov edx, 0x3F317218             ; ln(2)
    movd xmm2, edx
    mulss xmm1, xmm2                ; n * ln(2)
    subss xmm0, xmm1                ; r = x - n * ln(2), |r| <= 0.3466

    ; Horner: p = (((((c6*r + c5)*r + c4)*r + c3)*r + c2)*r + 1)*r + 1
    mov edx, 0x3AB60B61             ; 1/720
    movd xmm1, edx
    mulss xmm1, xmm0
    mov edx, 0x3C088889             ; 1/120
    movd xmm2, edx
    addss xmm1, xmm2
    mulss xmm1, xmm0
    mov edx, 0x3D2AAAAB             ; 1/24
    movd xmm2, edx
    addss xmm1, xmm2
    mulss xmm1, xmm0
    mov edx, 0x3E2AAAAB             ; 1/6
    movd xmm2, edx
    addss xmm1, xmm2
    mulss xmm1, xmm0
    mov edx, 0x3F000000             ; 1/2
    movd xmm2, edx
    addss xmm1, xmm2
    mulss xmm1, xmm0
    mov edx, 0x3F800000             ; 1.0
    movd xmm2, edx
    addss xmm1, xmm2
    mulss xmm1, xmm0
    addss xmm1, xmm2                ; xmm1 = exp(r)

    add eax, 127
    shl eax, 23                     ; 2^n as IEEE-754 float32
    movd xmm0, eax
    mulss xmm0, xmm1                ; exp(x) = 2^n * exp(r)
    ret

; ============================================================================
; Repack helpers (CPU -> VRAM):
;   1. upload_bf16_to_f32(rdi=src_bf16, rsi=n_elems) -> rax=vram_va
;   2. upload_bf16_to_f16(rdi=src_bf16, rsi=n_elems) -> rax=vram_va
;   3. upload_raw_copy(rdi=src, rsi=bytes) -> rax=vram_va
;   4. quant_f32_block_q8_0(rdi=src_f32_32, rsi=dst_34B)
;   5. upload_mlx8_to_q8_0(rdi=MtSlot*) -> rax=vram_va
;   6. upload_mlx8_to_bf16(rdi=MtSlot*) -> rax=vram_va
; ============================================================================
upload_bf16_to_f32:
    push rbx
    push r12
    push r13
    mov r12, rdi
    mov r13, rsi
    lea rdi, [rsi * 4]
    call vram_alloc
    mov rbx, rax
    xor ecx, ecx
.lp:
    cmp rcx, r13
    jae .done
    movzx eax, word [r12 + rcx * 2]
    shl eax, 16
    mov [rbx + rcx * 4], eax
    inc rcx
    jmp .lp
.done:
    mov rax, rbx
    pop r13
    pop r12
    pop rbx
    ret

upload_bf16_to_f16:
    push rbx
    push r12
    push r13
    mov r12, rdi
    mov r13, rsi
    lea rdi, [rsi * 2]
    call vram_alloc
    mov rbx, rax
    xor ecx, ecx
.lp:
    cmp rcx, r13
    jae .done
    movzx eax, word [r12 + rcx * 2]
    shl eax, 16
    movd xmm0, eax
    vcvtps2ph xmm0, xmm0, 0
    movd eax, xmm0
    mov [rbx + rcx * 2], ax
    inc rcx
    jmp .lp
.done:
    mov rax, rbx
    pop r13
    pop r12
    pop rbx
    ret

upload_raw_copy:
    push rbx
    push r12
    push r13
    mov r12, rdi
    mov r13, rsi
    mov rdi, r13
    call vram_alloc
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r12
    mov rcx, r13
    shr rcx, 3
    rep movsq
    mov rcx, r13
    and rcx, 7
    rep movsb
    mov rax, rbx
    pop r13
    pop r12
    pop rbx
    ret

; quant_f32_32_to_q8_0(rdi = src_f32[32], rsi = dst_34B)
quant_f32_32_to_q8_0:
    ; Find amax
    xorps xmm0, xmm0                ; amax = 0
    mov eax, 0x7FFFFFFF
    movd xmm4, eax
    xor ecx, ecx
.amax_lp:
    movss xmm1, [rdi + rcx * 4]
    andps xmm1, xmm4
    maxss xmm0, xmm1
    inc ecx
    cmp ecx, 32
    jb .amax_lp

    mulss xmm0, [f_inv_127]         ; d = amax / 127.0f
    vcvtps2ph xmm1, xmm0, 0
    movd eax, xmm1
    mov [rsi], ax                   ; store f16 d
    vcvtph2ps xmm1, xmm1            ; dq = f16->f32(d)
    xorps xmm2, xmm2
    ucomiss xmm1, xmm2
    jbe .zero_id
    mov eax, 0x3F800000
    movd xmm2, eax
    divss xmm2, xmm1                ; id = 1.0f / dq
.zero_id:
    movss xmm5, [f_127]
    movss xmm6, [f_neg_127]
    xor ecx, ecx
.q_lp:
    movss xmm1, [rdi + rcx * 4]
    mulss xmm1, xmm2
    minss xmm1, xmm5
    maxss xmm1, xmm6
    cvtss2si eax, xmm1              ; RNE int
    mov [rsi + 2 + rcx], al
    inc ecx
    cmp ecx, 32
    jb .q_lp
    ret

; dequant_mlx8_row_to_q8_0(rdi=w_row_u8, rsi=s_row_u16, rdx=b_row_u16, ecx=cols, r8=dst_q8_0, r9d=s_dtype)
; cols must be multiple of 64.
dequant_mlx8_row_to_q8_0:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi                    ; w_u8
    mov r13, rsi                    ; s_u16
    mov r14, rdx                    ; b_u16
    mov r15d, ecx                   ; cols
    mov rbx, r8                     ; dst
    mov r10d, r9d                   ; s_dtype (DTYPE_BF16 or DTYPE_F16)

    shr r15d, 6                     ; n_groups = cols / 64
    xor r11d, r11d                  ; g = 0
.grp_lp:
    cmp r11d, r15d
    jae .done
    ; Load scale -> xmm6, bias -> xmm7
    movzx eax, word [r13 + r11 * 2]
    movzx edx, word [r14 + r11 * 2]
    cmp r10d, DTYPE_F16
    je .sb_f16
    shl eax, 16
    shl edx, 16
    movd xmm6, eax
    movd xmm7, edx
    jmp .sb_ok
.sb_f16:
    vmovd xmm6, eax
    vcvtph2ps xmm6, xmm6
    vmovd xmm7, edx
    vcvtph2ps xmm7, xmm7
.sb_ok:
    ; Dequant 64 u8 -> q8_tmp_f32[0..63]
    mov rax, r11
    shl rax, 6                      ; g * 64
    lea rcx, [r12 + rax]
    lea rdx, [q8_tmp_f32]
    xor eax, eax
.dq_lp:
    movzx r8d, byte [rcx + rax]
    cvtsi2ss xmm0, r8d
    mulss xmm0, xmm6
    addss xmm0, xmm7
    movss [rdx + rax * 4], xmm0
    inc eax
    cmp eax, 64
    jb .dq_lp

    ; Pack first 32 and second 32 to Q8_0
    push r10
    push r11
    lea rdi, [q8_tmp_f32]
    mov rsi, rbx
    call quant_f32_32_to_q8_0
    lea rdi, [q8_tmp_f32 + 128]
    lea rsi, [rbx + 34]
    call quant_f32_32_to_q8_0
    pop r11
    pop r10
    add rbx, 68
    inc r11d
    jmp .grp_lp
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; dequant_bf16_row_to_q8_0(rdi=src_bf16, ecx=cols, r8=dst_q8_0) (cols % 32 == 0)
dequant_bf16_row_to_q8_0:
    push rbx
    push r12
    push r13
    mov r12, rdi
    mov r13d, ecx
    mov rbx, r8
    shr r13d, 5                     ; n_blks = cols / 32
    xor r11d, r11d
.blk_lp:
    cmp r11d, r13d
    jae .done
    mov rax, r11
    shl rax, 6                      ; blk * 32 * 2
    lea rcx, [r12 + rax]
    lea rdx, [q8_tmp_f32]
    xor eax, eax
.cp_lp:
    movzx r8d, word [rcx + rax * 2]
    shl r8d, 16
    mov [rdx + rax * 4], r8d
    inc eax
    cmp eax, 32
    jb .cp_lp
    push r11
    lea rdi, [q8_tmp_f32]
    mov rsi, rbx
    call quant_f32_32_to_q8_0
    pop r11
    add rbx, 34
    inc r11d
    jmp .blk_lp
.done:
    pop r13
    pop r12
    pop rbx
    ret

; upload_mlx8_to_q8_0(rdi = MtSlot*) -> rax = vram_va
upload_mlx8_to_q8_0:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi
    mov r13d, [r12 + MtSlot.rows]
    mov r14d, [r12 + MtSlot.cols]
    mov eax, r14d
    shr eax, 5
    imul eax, eax, 34               ; row_q8_bytes
    mov r15d, eax
    mov edi, r13d
    imul rdi, rax
    call vram_alloc
    mov rbx, rax

    ; Loop rows 0..r13d-1 (supports MLX 8-bit affine or plain BF16 when s_ptr == 0)
    push rbx                        ; save base VA
    xor ecx, ecx                    ; r = 0
.row_lp:
    cmp ecx, r13d
    jae .done
    push rcx
    cmp qword [r12 + MtSlot.s_ptr], 0
    je .row_bf16
    ; w_row = w_ptr + r * cols
    mov eax, ecx
    imul rax, r14
    mov rdi, [r12 + MtSlot.w_ptr]
    add rdi, rax
    ; s_row, b_row = ptr + r * (cols/64) * 2 = ptr + r * (cols/32)
    mov eax, r14d
    shr eax, 5
    imul rax, rcx
    mov rsi, [r12 + MtSlot.s_ptr]
    add rsi, rax
    mov rdx, [r12 + MtSlot.b_ptr]
    add rdx, rax
    mov ecx, r14d
    mov r8, rbx
    mov r9d, [r12 + MtSlot.s_dtype]
    call dequant_mlx8_row_to_q8_0
    jmp .row_adv
.row_bf16:
    mov eax, ecx
    imul rax, r14
    shl rax, 1
    mov rdi, [r12 + MtSlot.w_ptr]
    add rdi, rax
    mov ecx, r14d
    mov r8, rbx
    call dequant_bf16_row_to_q8_0
.row_adv:
    add rbx, r15
    pop rcx
    inc ecx
    jmp .row_lp
.done:
    pop rax
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; upload_hc_down_inject(rdi = MtSlot* dn_256x8192, rsi = MtSlot* inj_4x8192) -> rax = vram_va
upload_hc_down_inject:
    push rbx
    push r12
    push r13
    push r14
    mov r12, rdi                    ; dn (MLX 8-bit 256x8192)
    mov r13, rsi                    ; inj (BF16 4x8192)
    ; Total bytes = 260 * (8192/32) * 34 = 260 * 8704 = 2,263,040
    mov rdi, 260 * 8704
    call vram_alloc
    mov rbx, rax
    mov r14, rax                    ; running dst

    ; 256 rows of MLX 8-bit
    xor ecx, ecx
.dn_lp:
    cmp ecx, 256
    jae .do_inj
    push rcx
    mov rax, rcx
    shl rax, 13                     ; r * 8192
    mov rdi, [r12 + MtSlot.w_ptr]
    add rdi, rax
    mov rax, rcx
    shl rax, 8                      ; r * (8192/64) * 2 = r * 256
    mov rsi, [r12 + MtSlot.s_ptr]
    add rsi, rax
    mov rdx, [r12 + MtSlot.b_ptr]
    add rdx, rax
    mov ecx, 8192
    mov r8, r14
    mov r9d, [r12 + MtSlot.s_dtype]
    call dequant_mlx8_row_to_q8_0
    add r14, 8704
    pop rcx
    inc ecx
    jmp .dn_lp

.do_inj:
    ; 4 rows of BF16 block_inject_weight
    xor ecx, ecx
.inj_lp:
    cmp ecx, 4
    jae .done
    push rcx
    mov rax, rcx
    shl rax, 14                     ; r * 8192 * 2
    mov rdi, [r13 + MtSlot.w_ptr]
    add rdi, rax
    mov ecx, 8192
    mov r8, r14
    call dequant_bf16_row_to_q8_0
    add r14, 8704
    pop rcx
    inc ecx
    jmp .inj_lp
.done:
    mov rax, rbx
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; upload_mlx8_to_bf16(rdi = MtSlot*) -> rax = vram_va
upload_mlx8_to_bf16:
    cmp qword [rdi + MtSlot.s_ptr], 0
    jne .mlx8
    mov rsi, [rdi + MtSlot.w_bytes]
    mov rdi, [rdi + MtSlot.w_ptr]
    jmp upload_raw_copy
.mlx8:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi
    mov r13d, [r12 + MtSlot.rows]
    mov r14d, [r12 + MtSlot.cols]
    mov rdi, r13
    imul rdi, r14
    shl rdi, 1                      ; rows * cols * 2
    call vram_alloc
    mov rbx, rax
    push rbx

    mov r15d, r14d
    shr r15d, 6                     ; n_groups = cols / 64
    xor ecx, ecx                    ; r = 0
.r_lp:
    cmp ecx, r13d
    jae .done
    mov rax, rcx
    imul rax, r14
    mov r8, [r12 + MtSlot.w_ptr]
    add r8, rax                     ; w_row
    mov rax, rcx
    imul rax, r15
    shl rax, 1
    mov r9, [r12 + MtSlot.s_ptr]
    add r9, rax                     ; s_row
    mov r10, [r12 + MtSlot.b_ptr]
    add r10, rax                    ; b_row
    xor r11d, r11d                  ; g = 0
.g_lp:
    cmp r11d, r15d
    jae .r_nx
    movzx eax, word [r9 + r11 * 2]
    movzx edx, word [r10 + r11 * 2]
    cmp dword [r12 + MtSlot.s_dtype], DTYPE_F16
    je .g_f16
    shl eax, 16
    shl edx, 16
    movd xmm6, eax
    movd xmm7, edx
    jmp .g_go
.g_f16:
    vmovd xmm6, eax
    vcvtph2ps xmm6, xmm6
    vmovd xmm7, edx
    vcvtph2ps xmm7, xmm7
.g_go:
    mov rax, r11
    shl rax, 6
    lea rsi, [r8 + rax]
    xor edx, edx
.e_lp:
    movzx eax, byte [rsi + rdx]
    cvtsi2ss xmm0, eax
    mulss xmm0, xmm6
    addss xmm0, xmm7
    movd eax, xmm0
    mov edi, eax
    shr edi, 16
    and edi, 1
    add eax, 0x7FFF
    add eax, edi
    shr eax, 16
    mov [rbx], ax
    add rbx, 2
    inc edx
    cmp edx, 64
    jb .e_lp
    inc r11d
    jmp .g_lp
.r_nx:
    inc ecx
    jmp .r_lp
.done:
    pop rax
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; upload_gdn_ba_q8_0(rdi = MtSlot* b_32x2048, rsi = MtSlot* a_32x2048) -> rax = vram_va
; Concatenates [b_perm[0..31]; a_perm[0..31]] -> Q8_0 [64, 2048]
upload_gdn_ba_q8_0:
    push rbx
    push r12
    push r13
    push r14
    mov r12, rdi                    ; b
    mov r13, rsi                    ; a
    ; 64 * (2048/32) * 34 = 64 * 2176 = 139,264
    mov rdi, 64 * 2176
    call vram_alloc
    mov rbx, rax
    mov r14, rax

    ; First 32 rows: in_proj_b permuted by gdn_perm
    xor ecx, ecx
.b_lp:
    cmp ecx, 32
    jae .a_start
    push rcx
    lea rax, [gdn_perm]
    mov eax, [rax + rcx * 4]        ; src_h
    mov rdx, rax
    shl rdx, 11                     ; src_h * 2048
    mov rdi, [r12 + MtSlot.w_ptr]
    add rdi, rdx
    shl rax, 6                      ; src_h * (2048/64) * 2 = src_h * 64
    mov rsi, [r12 + MtSlot.s_ptr]
    add rsi, rax
    mov rdx, [r12 + MtSlot.b_ptr]
    add rdx, rax
    mov ecx, 2048
    mov r8, r14
    mov r9d, [r12 + MtSlot.s_dtype]
    call dequant_mlx8_row_to_q8_0
    add r14, 2176
    pop rcx
    inc ecx
    jmp .b_lp

.a_start:
    xor ecx, ecx
.a_lp:
    cmp ecx, 32
    jae .done
    push rcx
    lea rax, [gdn_perm]
    mov eax, [rax + rcx * 4]
    mov rdx, rax
    shl rdx, 11
    mov rdi, [r13 + MtSlot.w_ptr]
    add rdi, rdx
    shl rax, 6
    mov rsi, [r13 + MtSlot.s_ptr]
    add rsi, rax
    mov rdx, [r13 + MtSlot.b_ptr]
    add rdx, rax
    mov ecx, 2048
    mov r8, r14
    mov r9d, [r13 + MtSlot.s_dtype]
    call dequant_mlx8_row_to_q8_0
    add r14, 2176
    pop rcx
    inc ecx
    jmp .a_lp
.done:
    mov rax, rbx
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; upload_mtp_eh_proj(rdi = MtSlot* fc_emb, rsi = MtSlot* fc_hid) -> rax = vram_va
; Row-concatenates [fc_emb[r, 0..2047] | fc_hid[r, 0..2047]] -> Q8_0 [2048, 4096]
upload_mtp_eh_proj:
    push rbx
    push r12
    push r13
    push r14
    mov r12, rdi
    mov r13, rsi
    ; 2048 * (4096/32) * 34 = 2048 * 4352 = 8,912,896
    mov rdi, 2048 * 4352
    call vram_alloc
    mov rbx, rax
    mov r14, rax

    xor ecx, ecx
.lp:
    cmp ecx, 2048
    jae .done
    push rcx
    ; Left half: fc_emb row r -> 2176 B
    mov rax, rcx
    shl rax, 11                     ; r * 2048
    mov rdi, [r12 + MtSlot.w_ptr]
    add rdi, rax
    mov rax, rcx
    shl rax, 6                      ; r * 64
    mov rsi, [r12 + MtSlot.s_ptr]
    add rsi, rax
    mov rdx, [r12 + MtSlot.b_ptr]
    add rdx, rax
    mov ecx, 2048
    mov r8, r14
    mov r9d, [r12 + MtSlot.s_dtype]
    call dequant_mlx8_row_to_q8_0
    add r14, 2176

    ; Right half: fc_hid row r -> 2176 B
    mov rcx, [rsp]
    mov rax, rcx
    shl rax, 11
    mov rdi, [r13 + MtSlot.w_ptr]
    add rdi, rax
    mov rax, rcx
    shl rax, 6
    mov rsi, [r13 + MtSlot.s_ptr]
    add rsi, rax
    mov rdx, [r13 + MtSlot.b_ptr]
    add rdx, rax
    mov ecx, 2048
    mov r8, r14
    mov r9d, [r13 + MtSlot.s_dtype]
    call dequant_mlx8_row_to_q8_0
    add r14, 2176

    pop rcx
    inc ecx
    jmp .lp
.done:
    mov rax, rbx
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; GDN V-head permutation upload helpers (STQ trellis, F16 svh/suh, F32 conv/dt/A)
; ============================================================================
; upload_trellis_perm_n(rdi=src, rsi=n_ktiles, edx=n_ntiles, ecx=tile_bytes, r8d=v_tile_off) -> rax=vram_va
upload_trellis_perm_n:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32
    ; [rsp+0]=src, [rsp+8]=n_ktiles, [rsp+16]=row_bytes, [rsp+24]=v_off_bytes, r14=blk_bytes (8*tile_bytes)
    mov [rsp + 0], rdi
    mov [rsp + 8], rsi
    mov eax, edx
    imul rax, rcx
    mov [rsp + 16], rax             ; row_bytes
    mov r14, rcx
    shl r14, 3                      ; blk_bytes = 8 * tile_bytes
    mov eax, r8d
    imul rax, rcx
    mov [rsp + 24], rax             ; v_off_bytes

    mov rdi, [rsp + 16]
    imul rdi, rsi
    call vram_alloc
    mov rbx, rax
    mov r12, rax                    ; dst_row
    mov r13, [rsp + 0]              ; src_row
    xor r15d, r15d                  ; kt = 0
.kt_lp:
    cmp r15, [rsp + 8]
    jae .done
    ; Copy prefix [0..v_off_bytes) verbatim
    mov rcx, [rsp + 24]
    test rcx, rcx
    jz .perm_v
    mov rdi, r12
    mov rsi, r13
    shr rcx, 3
    rep movsq
.perm_v:
    ; Permute 32 blocks of blk_bytes starting at v_off_bytes
    xor eax, eax                    ; dst_h = 0..31
.h_lp:
    cmp eax, 32
    jae .kt_nx
    lea rdx, [gdn_perm]
    mov edx, [rdx + rax * 4]        ; src_h
    mov rdi, rax
    imul rdi, r14
    add rdi, [rsp + 24]
    add rdi, r12
    mov rsi, rdx
    imul rsi, r14
    add rsi, [rsp + 24]
    add rsi, r13
    mov rcx, r14
    shr rcx, 3
    rep movsq
    inc eax
    jmp .h_lp
.kt_nx:
    add r12, [rsp + 16]
    add r13, [rsp + 16]
    inc r15
    jmp .kt_lp
.done:
    mov rax, rbx
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; upload_trellis_perm_k(rdi=src, esi=n_ntiles, edx=tile_bytes) -> rax=vram_va (for out_proj: 256 K-tiles)
upload_trellis_perm_k:
    push rbx
    push r12
    push r13
    push r14
    mov r12, rdi                    ; src
    mov eax, esi
    imul rax, rdx
    shl rax, 3                      ; blk_bytes = 8 * n_ntiles * tile_bytes
    mov r13, rax
    mov rdi, r13
    shl rdi, 5                      ; 32 * blk_bytes
    call vram_alloc
    mov rbx, rax
    xor r14d, r14d                  ; dst_h = 0..31
.lp:
    cmp r14d, 32
    jae .done
    lea rax, [gdn_perm]
    mov eax, [rax + r14 * 4]        ; src_h
    mov rdi, r14
    imul rdi, r13
    add rdi, rbx
    imul rax, r13
    lea rsi, [r12 + rax]
    mov rcx, r13
    shr rcx, 3
    rep movsq
    inc r14d
    jmp .lp
.done:
    mov rax, rbx
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; upload_f16_perm_vheads(rdi=src_f16, rsi=total_elems, rdx=v_off_elems) -> rax=vram_va
upload_f16_perm_vheads:
    push rbx
    push r12
    push r13
    push r14
    mov r12, rdi
    mov r13, rsi
    mov r14, rdx
    lea rdi, [r13 * 2]
    call vram_alloc
    mov rbx, rax
    ; Copy prefix [0..v_off_elems*2)
    mov rcx, r14
    shl rcx, 1
    test rcx, rcx
    jz .perm
    mov rdi, rbx
    mov rsi, r12
    shr rcx, 3
    rep movsq
.perm:
    shl r14, 1                      ; v_off_bytes
    xor eax, eax
.lp:
    cmp eax, 32
    jae .done
    lea rdx, [gdn_perm]
    mov edx, [rdx + rax * 4]
    mov rdi, rax
    shl rdi, 8                      ; dst_h * 256 (128 f16s)
    add rdi, r14
    add rdi, rbx
    mov rsi, rdx
    shl rsi, 8
    add rsi, r14
    add rsi, r12
    mov ecx, 32                     ; 256 / 8
    rep movsq
    inc eax
    jmp .lp
.done:
    mov rax, rbx
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; upload_gdn_conv_f32(rdi=src_bf16_8192x4) -> rax=vram_va (V-part 4096..8191 permuted)
upload_gdn_conv_f32:
    push rbx
    push r12
    mov r12, rdi
    mov rdi, 8192 * 4 * 4
    call vram_alloc
    mov rbx, rax
    ; First 4096*4 elements verbatim (Q, K)
    xor ecx, ecx
.qk_lp:
    cmp ecx, 4096 * 4
    jae .v_part
    movzx eax, word [r12 + rcx * 2]
    shl eax, 16
    mov [rbx + rcx * 4], eax
    inc ecx
    jmp .qk_lp
.v_part:
    xor r8d, r8d                    ; dst_h = 0..31
.h_lp:
    cmp r8d, 32
    jae .done
    lea rax, [gdn_perm]
    mov r9d, [rax + r8 * 4]         ; src_h
    ; 128 channels * 4 taps = 512 elems per head
    mov r10, r8
    shl r10, 9                      ; dst_h * 512
    add r10, 4096 * 4
    mov r11, r9
    shl r11, 9                      ; src_h * 512
    add r11, 4096 * 4
    xor ecx, ecx
.e_lp:
    cmp ecx, 512
    jae .h_nx
    movzx eax, word [r12 + r11 * 2]
    shl eax, 16
    mov [rbx + r10 * 4], eax
    inc r10
    inc r11
    inc ecx
    jmp .e_lp
.h_nx:
    inc r8d
    jmp .h_lp
.done:
    mov rax, rbx
    pop r12
    pop rbx
    ret

; upload_gdn_dt_f32(rdi=src_bf16_32) -> rax=vram_va
upload_gdn_dt_f32:
    push rbx
    push r12
    mov r12, rdi
    mov rdi, 32 * 4
    call vram_alloc
    mov rbx, rax
    xor ecx, ecx
.lp:
    cmp ecx, 32
    jae .done
    lea rax, [gdn_perm]
    mov edx, [rax + rcx * 4]
    movzx eax, word [r12 + rdx * 2]
    shl eax, 16
    mov [rbx + rcx * 4], eax
    inc ecx
    jmp .lp
.done:
    mov rax, rbx
    pop r12
    pop rbx
    ret

; upload_gdn_a_f32(rdi=src_bf16_32) -> rax=vram_va (ssm_a = -exp(A_log[GDN_PERM[h]]))
upload_gdn_a_f32:
    push rbx
    push r12
    push r13
    mov r12, rdi
    mov rdi, 32 * 4
    call vram_alloc
    mov rbx, rax
    xor r13d, r13d
.lp:
    cmp r13d, 32
    jae .done
    lea rax, [gdn_perm]
    mov edx, [rax + r13 * 4]
    movzx eax, word [r12 + rdx * 2]
    shl eax, 16
    movd xmm0, eax
    call expf_x87
    movd eax, xmm0
    xor eax, 0x80000000             ; negate -> -exp(A_log)
    mov [rbx + r13 * 4], eax
    inc r13d
    jmp .lp
.done:
    mov rax, rbx
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Phase 0: parse_config_json(rdi = model_dir)
; Sets g_trunk_win_mask (default W15) and g_exp_flags (default pack+w16).
; ============================================================================
parse_config_json:
    push rbx
    push r12
    push r13
    mov dword [g_trunk_win_mask], STQ_SPEC1_W15_MASK
    mov dword [g_exp_flags], 0      ; tile_order=0 (pack), win_mode=0 (w16)

    lea rsi, [s_cfg_json]
    call build_path
    mov rsi, rax
    mov edi, AT_FDCWD
    mov edx, O_RDONLY
    xor r10d, r10d
    mov eax, SYS_openat
    syscall
    test rax, rax
    js .done
    mov r12, rax

    mov edi, r12d
    lea rsi, [cfg_buf]
    mov edx, 65535
    mov eax, SYS_read
    syscall
    mov r13, rax
    mov edi, r12d
    mov eax, SYS_close
    syscall
    test r13, r13
    jle .done
    lea rbx, [cfg_buf]
    mov byte [rbx + r13], 0

    ; Search for "trunk_quant" then "window" inside its block
    mov rdi, rbx
    mov rsi, r13
    lea rdx, [s_cfg_trunk_q]
    call mem_find_cstr
    test rax, rax
    jz .chk_exp
    mov rdi, rax
    lea rcx, [rbx + r13]
    sub rcx, rax
    mov rsi, rcx
    lea rdx, [s_cfg_window]
    call mem_find_cstr
    test rax, rax
    jz .chk_exp
    mov rdi, rax
    call parse_first_u32
    cmp eax, 16
    jne .chk_exp
    mov dword [g_trunk_win_mask], STQ_SPEC1_W16_MASK

.chk_exp:
    mov rdi, rbx
    mov rsi, r13
    lea rdx, [s_cfg_exp_q]
    call mem_find_cstr
    test rax, rax
    jz .done
    mov r12, rax
    lea rcx, [rbx + r13]
    sub rcx, r12
    mov rdi, r12
    mov rsi, rcx
    lea rdx, [s_cfg_window]
    call mem_find_cstr
    test rax, rax
    jz .chk_pm
    mov rdi, rax
    call parse_first_u32
    cmp eax, 18
    jne .chk_pm
    or dword [g_exp_flags], 2       ; win_mode = w18
.chk_pm:
    lea rcx, [rbx + r13]
    sub rcx, r12
    mov rdi, r12
    mov rsi, rcx
    lea rdx, [s_cfg_pair_maj]
    call mem_find_cstr
    test rax, rax
    jz .done
    or dword [g_exp_flags], 1       ; tile_order = pair_major
.done:
    pop r13
    pop r12
    pop rbx
    ret

; mem_find_cstr(rdi=buf, rsi=len, rdx=needle) -> rax=ptr after needle (0 if not found)
mem_find_cstr:
    xor r8d, r8d
.nlen:
    cmp byte [rdx + r8], 0
    je .scan
    inc r8
    jmp .nlen
.scan:
    cmp rsi, r8
    jb .no
    mov r9, rsi
    sub r9, r8
    xor ecx, ecx
.outer:
    cmp rcx, r9
    ja .no
    xor r10d, r10d
.inner:
    cmp r10, r8
    jae .found
    mov al, [rdi + rcx]
    add rcx, r10
    mov al, [rdi + rcx]
    sub rcx, r10
    cmp al, [rdx + r10]
    jne .next
    inc r10
    jmp .inner
.next:
    inc rcx
    jmp .outer
.found:
    lea rax, [rdi + rcx]
    add rax, r8
    ret
.no:
    xor eax, eax
    ret

; parse_first_u32(rdi=p) -> eax (scans up to 32 bytes for digits)
parse_first_u32:
    xor ecx, ecx
.skip:
    cmp ecx, 32
    jae .zero
    movzx eax, byte [rdi + rcx]
    sub eax, '0'
    cmp eax, 9
    jbe .num
    inc ecx
    jmp .skip
.num:
    xor edx, edx
.dlp:
    movzx eax, byte [rdi + rcx]
    sub eax, '0'
    cmp eax, 9
    ja .ret
    imul edx, edx, 10
    add edx, eax
    inc ecx
    jmp .dlp
.ret:
    mov eax, edx
    ret
.zero:
    xor eax, eax
    ret

; ============================================================================
; Helper: store_mt_slot(rdi = slot_idx, rsi = StTensor*, edx = part 0=w,1=s,2=b)
; ============================================================================
store_mt_slot:
    imul rax, rdi, MtSlot_size
    lea r8, [mt_slots + rax]
    cmp edx, 0
    je .do_w
    cmp edx, 1
    je .do_s
    mov rax, [rsi + StTensor.data_ptr]
    mov [r8 + MtSlot.b_ptr], rax
    ret
.do_s:
    mov rax, [rsi + StTensor.data_ptr]
    mov [r8 + MtSlot.s_ptr], rax
    mov eax, [rsi + StTensor.dtype]
    mov [r8 + MtSlot.s_dtype], eax
    ret
.do_w:
    mov rax, [rsi + StTensor.data_ptr]
    mov [r8 + MtSlot.w_ptr], rax
    mov rax, [rsi + StTensor.byte_len]
    mov [r8 + MtSlot.w_bytes], rax
    mov eax, [rsi + StTensor.dtype]
    mov [r8 + MtSlot.w_dtype], eax
    mov eax, [rsi + StTensor.shape + 0]
    mov [r8 + MtSlot.rows], eax
    mov eax, [rsi + StTensor.shape + 8]
    ; For U32 MLX 8-bit affine, cols = shape[1] * 4
    cmp dword [rsi + StTensor.dtype], DTYPE_U32
    jne .cols_ok
    shl eax, 2
.cols_ok:
    mov [r8 + MtSlot.cols], eax
    ret

; Helper: classify_wsb(rdi=suffix, rsi=len) -> eax (0=weight, 1=scales, 2=biases, -1=none)
classify_wsb:
    push rdi
    push rsi
    lea rdx, [s_s_weight]
    call slice_eq_cstr
    pop rsi
    pop rdi
    test eax, eax
    jnz .r0
    push rdi
    push rsi
    lea rdx, [s_s_scales]
    call slice_eq_cstr
    pop rsi
    pop rdi
    test eax, eax
    jnz .r1
    lea rdx, [s_s_biases]
    call slice_eq_cstr
    test eax, eax
    jnz .r2
    mov eax, -1
    ret
.r0:
    xor eax, eax
    ret
.r1:
    mov eax, 1
    ret
.r2:
    mov eax, 2
    ret

; ============================================================================
; Phase 1 Callback: cb_model_trunk(rdi = StTensor*, rsi = ctx)
; Records every text/MTP tensor pointer into mt_slots; ignores vision tensors.
; ============================================================================
cb_model_trunk:
    push rbx
    push r12
    push r13
    push r14
    mov rbx, rdi                    ; StTensor*
    mov r12, [rbx + StTensor.name_ptr]
    mov r13, [rbx + StTensor.name_len]

    ; Check MTP prefix first: language_model.mtp. or model.language_model.mtp.
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_lm_mtp]
    call slice_strip_pfx
    test rax, rax
    jnz .is_mtp
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_m_mtp]
    call slice_strip_pfx
    test rax, rax
    jnz .is_mtp

    ; Check language_model.model. or model.language_model.
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_lm_m]
    call slice_strip_pfx
    test rax, rax
    jnz .is_model
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_m_lm]
    call slice_strip_pfx
    test rax, rax
    jz .ret                         ; skip vision_tower.* etc.

.is_model:
    mov r12, rax
    mov r13, rdx

    ; embed_tokens.{weight,scales,biases} -> global 0
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_embed]
    call slice_strip_pfx
    test rax, rax
    jz .chk_out_hc
    mov rdi, rax
    mov rsi, rdx
    call classify_wsb
    test eax, eax
    js .ret
    mov edi, MT_GLOBAL_BASE + 0
    mov rsi, rbx
    mov edx, eax
    call store_mt_slot
    jmp .ret

.chk_out_hc:
    ; hyper_connection_mixer.* -> global 1,2,3
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_hcmix]
    call slice_strip_pfx
    test rax, rax
    jz .chk_layers
    mov r12, rax
    mov r13, rdx
    mov edi, MT_GLOBAL_BASE + 1
    jmp .match_hc_mixer

.chk_layers:
    ; layers.<L>.*
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_layers]
    call slice_strip_pfx
    test rax, rax
    jz .ret
    mov rdi, rax
    mov rsi, rdx
    call slice_parse_u32_dot
    test eax, eax
    js .ret
    cmp eax, Q4_N_LAYER
    jae .ret
    mov r14d, eax                   ; layer index 0..39
    mov r12, rdx
    mov r13, rcx

    ; Check layer 1 ple.*
    cmp r14d, 1
    jne .match_layer_body
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_ple]
    call slice_strip_pfx
    test rax, rax
    jz .match_layer_body
    mov r12, rax
    mov r13, rdx
    ; key_proj / value_proj / norm_key / norm_query / norm_conv / conv1d / ple_embedding.*
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_key_proj]
    call slice_strip_pfx
    test rax, rax
    jz .ple_v
    mov rdi, rax
    mov rsi, rdx
    call classify_wsb
    test eax, eax
    js .ret
    mov edi, MT_GLOBAL_BASE + 4
    mov rsi, rbx
    mov edx, eax
    call store_mt_slot
    jmp .ret
.ple_v:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_val_proj]
    call slice_strip_pfx
    test rax, rax
    jz .ple_nk
    mov rdi, rax
    mov rsi, rdx
    call classify_wsb
    test eax, eax
    js .ret
    mov edi, MT_GLOBAL_BASE + 5
    mov rsi, rbx
    mov edx, eax
    call store_mt_slot
    jmp .ret
.ple_nk:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_norm_key]
    call slice_eq_cstr
    test eax, eax
    jz .ple_nq
    mov edi, MT_GLOBAL_BASE + 6
    mov rsi, rbx
    xor edx, edx
    call store_mt_slot
    jmp .ret
.ple_nq:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_norm_qry]
    call slice_eq_cstr
    test eax, eax
    jz .ple_nc
    mov edi, MT_GLOBAL_BASE + 7
    mov rsi, rbx
    xor edx, edx
    call store_mt_slot
    jmp .ret
.ple_nc:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_norm_conv]
    call slice_eq_cstr
    test eax, eax
    jz .ple_cv
    mov edi, MT_GLOBAL_BASE + 8
    mov rsi, rbx
    xor edx, edx
    call store_mt_slot
    jmp .ret
.ple_cv:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_conv1d]
    call slice_eq_cstr
    test eax, eax
    jz .ple_mlt
    mov edi, MT_GLOBAL_BASE + 9
    mov rsi, rbx
    xor edx, edx
    call store_mt_slot
    jmp .ret
.ple_mlt:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_ple_mult]
    call slice_eq_cstr
    test eax, eax
    jz .ple_off
    mov edi, MT_GLOBAL_BASE + 10
    mov rsi, rbx
    xor edx, edx
    call store_mt_slot
    jmp .ret
.ple_off:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_ple_off]
    call slice_eq_cstr
    test eax, eax
    jz .ple_voc
    mov edi, MT_GLOBAL_BASE + 11
    mov rsi, rbx
    xor edx, edx
    call store_mt_slot
    jmp .ret
.ple_voc:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_ple_voc]
    call slice_eq_cstr
    test eax, eax
    jz .ret
    mov edi, MT_GLOBAL_BASE + 12
    mov rsi, rbx
    xor edx, edx
    call store_mt_slot
    jmp .ret

.is_mtp:
    mov r12, rax
    mov r13, rdx
    mov dword [g_has_mtp], 1

    ; pre_fc_norm_embedding.weight -> global 13
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_pre_emb]
    call slice_strip_pfx
    test rax, rax
    jz .mtp_ph
    mov edi, MT_GLOBAL_BASE + 13
    mov rsi, rbx
    xor edx, edx
    call store_mt_slot
    jmp .ret
.mtp_ph:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_pre_hid]
    call slice_strip_pfx
    test rax, rax
    jz .mtp_fe
    mov edi, MT_GLOBAL_BASE + 14
    mov rsi, rbx
    xor edx, edx
    call store_mt_slot
    jmp .ret
.mtp_fe:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_fc_emb]
    call slice_strip_pfx
    test rax, rax
    jz .mtp_fh
    mov rdi, rax
    mov rsi, rdx
    call classify_wsb
    test eax, eax
    js .ret
    mov edi, MT_GLOBAL_BASE + 15
    mov rsi, rbx
    mov edx, eax
    call store_mt_slot
    jmp .ret
.mtp_fh:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_fc_hid]
    call slice_strip_pfx
    test rax, rax
    jz .mtp_hcm
    mov rdi, rax
    mov rsi, rdx
    call classify_wsb
    test eax, eax
    js .ret
    mov edi, MT_GLOBAL_BASE + 16
    mov rsi, rbx
    mov edx, eax
    call store_mt_slot
    jmp .ret
.mtp_hcm:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_hcmix]
    call slice_strip_pfx
    test rax, rax
    jz .mtp_lyr
    mov r12, rax
    mov r13, rdx
    mov edi, MT_GLOBAL_BASE + 17
    jmp .match_hc_mixer
.mtp_lyr:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_layers]
    call slice_strip_pfx
    test rax, rax
    jz .ret
    mov rdi, rax
    mov rsi, rdx
    call slice_parse_u32_dot
    test eax, eax
    jnz .ret                        ; only layers.0
    mov r14d, 40                    ; layer 40 = MTP
    mov r12, rdx
    mov r13, rcx
    jmp .match_layer_body

; Match hyper_connection_mixer.{hc_norm.weight, input_mix_weight_down.*, input_mix_weight_up.*}
; edi = base slot (norm, dn, up)
.match_hc_mixer:
    push rdi
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_hc_norm]
    call slice_eq_cstr
    pop rdi
    test eax, eax
    jz .hcm_dn
    mov rsi, rbx
    xor edx, edx
    call store_mt_slot
    jmp .ret
.hcm_dn:
    push rdi
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_in_dn]
    call slice_strip_pfx
    pop rdi
    test rax, rax
    jz .hcm_up
    push rdi
    mov rdi, rax
    mov rsi, rdx
    call classify_wsb
    pop rdi
    test eax, eax
    js .ret
    inc edi
    mov rsi, rbx
    mov edx, eax
    call store_mt_slot
    jmp .ret
.hcm_up:
    push rdi
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_in_up]
    call slice_strip_pfx
    pop rdi
    test rax, rax
    jz .ret
    push rdi
    mov rdi, rax
    mov rsi, rdx
    call classify_wsb
    pop rdi
    test eax, eax
    js .ret
    add edi, 2
    mov rsi, rbx
    mov edx, eax
    call store_mt_slot
    jmp .ret

; Match per-layer suffix for layer r14d (0..40)
.match_layer_body:
    imul r14d, r14d, MT_PER_LAYER   ; r14d = base slot for layer

    ; attn_hyper_connection.* (slots +0..+3)
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_attn_hc]
    call slice_strip_pfx
    test rax, rax
    jz .chk_mlp_hc
    mov r12, rax
    mov r13, rdx
    mov edi, r14d
    jmp .match_layer_hc

.chk_mlp_hc:
    ; mlp_hyper_connection.* (slots +4..+7)
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_mlp_hc]
    call slice_strip_pfx
    test rax, rax
    jz .chk_lin_attn
    mov r12, rax
    mov r13, rdx
    lea edi, [r14d + 4]
    jmp .match_layer_hc

.match_layer_hc:
    push rdi
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_hc_norm]
    call slice_eq_cstr
    pop rdi
    test eax, eax
    jz .lhc_dn
    mov rsi, rbx
    xor edx, edx
    call store_mt_slot
    jmp .ret
.lhc_dn:
    push rdi
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_in_dn]
    call slice_strip_pfx
    pop rdi
    test rax, rax
    jz .lhc_inj
    push rdi
    mov rdi, rax
    mov rsi, rdx
    call classify_wsb
    pop rdi
    test eax, eax
    js .ret
    inc edi
    mov rsi, rbx
    mov edx, eax
    call store_mt_slot
    jmp .ret
.lhc_inj:
    push rdi
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_blk_inj]
    call slice_eq_cstr
    pop rdi
    test eax, eax
    jz .lhc_up
    add edi, 2
    mov rsi, rbx
    xor edx, edx
    call store_mt_slot
    jmp .ret
.lhc_up:
    push rdi
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_in_up]
    call slice_strip_pfx
    pop rdi
    test rax, rax
    jz .ret
    push rdi
    mov rdi, rax
    mov rsi, rdx
    call classify_wsb
    pop rdi
    test eax, eax
    js .ret
    add edi, 3
    mov rsi, rbx
    mov edx, eax
    call store_mt_slot
    jmp .ret

.chk_lin_attn:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_lin_attn]
    call slice_strip_pfx
    test rax, rax
    jz .chk_self_attn
    mov r12, rax
    mov r13, rdx
    ; in_proj_a (+8), in_proj_b (+9), conv1d (+10), dt_bias (+11), A_log (+12), norm.weight (+13)
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_in_a]
    call slice_strip_pfx
    test rax, rax
    jz .la_b
    mov rdi, rax
    mov rsi, rdx
    call classify_wsb
    test eax, eax
    js .ret
    lea edi, [r14d + 8]
    mov rsi, rbx
    mov edx, eax
    call store_mt_slot
    jmp .ret
.la_b:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_in_b]
    call slice_strip_pfx
    test rax, rax
    jz .la_cv
    mov rdi, rax
    mov rsi, rdx
    call classify_wsb
    test eax, eax
    js .ret
    lea edi, [r14d + 9]
    mov rsi, rbx
    mov edx, eax
    call store_mt_slot
    jmp .ret
.la_cv:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_conv1d]
    call slice_eq_cstr
    test eax, eax
    jz .la_dt
    lea edi, [r14d + 10]
    mov rsi, rbx
    xor edx, edx
    call store_mt_slot
    jmp .ret
.la_dt:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_dt_bias]
    call slice_eq_cstr
    test eax, eax
    jz .la_al
    lea edi, [r14d + 11]
    mov rsi, rbx
    xor edx, edx
    call store_mt_slot
    jmp .ret
.la_al:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_a_log]
    call slice_eq_cstr
    test eax, eax
    jz .la_nm
    lea edi, [r14d + 12]
    mov rsi, rbx
    xor edx, edx
    call store_mt_slot
    jmp .ret
.la_nm:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_norm_w]
    call slice_eq_cstr
    test eax, eax
    jz .ret
    lea edi, [r14d + 13]
    mov rsi, rbx
    xor edx, edx
    call store_mt_slot
    jmp .ret

.chk_self_attn:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_self_attn]
    call slice_strip_pfx
    test rax, rax
    jz .chk_mlp
    mov r12, rax
    mov r13, rdx
    ; q_norm (+8), k_norm (+9), indexer.{q_layernorm (+10), k_layernorm (+11), index_qk_proj (+20)}
    ; MTP dense q/k/v/o (+16..+19)
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_q_norm]
    call slice_eq_cstr
    test eax, eax
    jz .sa_kn
    lea edi, [r14d + 8]
    mov rsi, rbx
    xor edx, edx
    call store_mt_slot
    jmp .ret
.sa_kn:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_k_norm]
    call slice_eq_cstr
    test eax, eax
    jz .sa_idx
    lea edi, [r14d + 9]
    mov rsi, rbx
    xor edx, edx
    call store_mt_slot
    jmp .ret
.sa_idx:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_idx]
    call slice_strip_pfx
    test rax, rax
    jz .sa_q
    mov r12, rax
    mov r13, rdx
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_idx_qn]
    call slice_eq_cstr
    test eax, eax
    jz .idx_kn
    lea edi, [r14d + 10]
    mov rsi, rbx
    xor edx, edx
    call store_mt_slot
    jmp .ret
.idx_kn:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_idx_kn]
    call slice_eq_cstr
    test eax, eax
    jz .idx_qk
    lea edi, [r14d + 11]
    mov rsi, rbx
    xor edx, edx
    call store_mt_slot
    jmp .ret
.idx_qk:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_idx_qk]
    call slice_strip_pfx
    test rax, rax
    jz .ret
    mov rdi, rax
    mov rsi, rdx
    call classify_wsb
    test eax, eax
    js .ret
    lea edi, [r14d + 20]
    mov rsi, rbx
    mov edx, eax
    call store_mt_slot
    jmp .ret
.sa_q:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_q_proj]
    call slice_strip_pfx
    test rax, rax
    jz .sa_k
    mov rdi, rax
    mov rsi, rdx
    call classify_wsb
    test eax, eax
    js .ret
    lea edi, [r14d + 16]
    mov rsi, rbx
    mov edx, eax
    call store_mt_slot
    jmp .ret
.sa_k:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_k_proj]
    call slice_strip_pfx
    test rax, rax
    jz .sa_v
    mov rdi, rax
    mov rsi, rdx
    call classify_wsb
    test eax, eax
    js .ret
    lea edi, [r14d + 17]
    mov rsi, rbx
    mov edx, eax
    call store_mt_slot
    jmp .ret
.sa_v:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_v_proj]
    call slice_strip_pfx
    test rax, rax
    jz .sa_o
    mov rdi, rax
    mov rsi, rdx
    call classify_wsb
    test eax, eax
    js .ret
    lea edi, [r14d + 18]
    mov rsi, rbx
    mov edx, eax
    call store_mt_slot
    jmp .ret
.sa_o:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_o_proj]
    call slice_strip_pfx
    test rax, rax
    jz .ret
    mov rdi, rax
    mov rsi, rdx
    call classify_wsb
    test eax, eax
    js .ret
    lea edi, [r14d + 19]
    mov rsi, rbx
    mov edx, eax
    call store_mt_slot
    jmp .ret

.chk_mlp:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_mlp]
    call slice_strip_pfx
    test rax, rax
    jz .ret
    mov r12, rax
    mov r13, rdx
    ; gate.weight (+14), shared_expert_gate.weight (+15), shared_expert.{gate,up,down}_proj (+21..+23)
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_gate_w]
    call slice_eq_cstr
    test eax, eax
    jz .mlp_shg_w
    lea edi, [r14d + 14]
    mov rsi, rbx
    xor edx, edx
    call store_mt_slot
    jmp .ret
.mlp_shg_w:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_sh_gate_w]
    call slice_eq_cstr
    test eax, eax
    jz .mlp_shexp
    lea edi, [r14d + 15]
    mov rsi, rbx
    xor edx, edx
    call store_mt_slot
    jmp .ret
.mlp_shexp:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_shexp]
    call slice_strip_pfx
    test rax, rax
    jz .ret
    mov r12, rax
    mov r13, rdx
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_gate_proj]
    call slice_strip_pfx
    test rax, rax
    jz .sh_u
    mov rdi, rax
    mov rsi, rdx
    call classify_wsb
    test eax, eax
    js .ret
    lea edi, [r14d + 21]
    mov rsi, rbx
    mov edx, eax
    call store_mt_slot
    jmp .ret
.sh_u:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_up_proj]
    call slice_strip_pfx
    test rax, rax
    jz .sh_d
    mov rdi, rax
    mov rsi, rdx
    call classify_wsb
    test eax, eax
    js .ret
    lea edi, [r14d + 22]
    mov rsi, rbx
    mov edx, eax
    call store_mt_slot
    jmp .ret
.sh_d:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_down_proj]
    call slice_strip_pfx
    test rax, rax
    jz .ret
    mov rdi, rax
    mov rsi, rdx
    call classify_wsb
    test eax, eax
    js .ret
    lea edi, [r14d + 23]
    mov rsi, rbx
    mov edx, eax
    call store_mt_slot

.ret:
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Phase 1B: finalize_model_trunk() - Converts & uploads mt_slots -> VRAM
; ============================================================================
finalize_model_trunk:
    push rbx
    push r12
    push r13
    push r14
    push r15

    ; 1. Host embed_tokens pointers (MADV_WILLNEED pre-populates table pages at load)
    lea rax, [mt_slots + (MT_GLOBAL_BASE + 0) * MtSlot_size]
    mov rdx, [rax + MtSlot.w_ptr]
    test rdx, rdx
    jz .missing
    mov [emb_w_ptr], rdx
    mov rcx, [rax + MtSlot.w_bytes]
    mov r8, [rax + MtSlot.s_ptr]
    mov [emb_s_ptr], r8
    mov r8, [rax + MtSlot.b_ptr]
    mov [emb_b_ptr], r8
    mov r8d, [rax + MtSlot.s_dtype]
    mov [emb_s_dtype], r8d
    mov rdi, rdx
    and rdi, ~4095
    sub rdx, rdi
    lea rsi, [rcx + rdx]
    mov edx, MADV_WILLNEED
    mov eax, SYS_madvise
    syscall
    mov rdx, [emb_s_ptr]
    test rdx, rdx
    jz .no_emb_sb_madv
    mov rdi, rdx
    and rdi, ~4095
    mov rsi, (Q4_N_VOCAB * 64 + 4096)
    mov edx, MADV_WILLNEED
    mov eax, SYS_madvise
    syscall
    mov rdx, [emb_b_ptr]
    test rdx, rdx
    jz .no_emb_sb_madv
    mov rdi, rdx
    and rdi, ~4095
    mov rsi, (Q4_N_VOCAB * 64 + 4096)
    mov edx, MADV_WILLNEED
    mov eax, SYS_madvise
    syscall
.no_emb_sb_madv:

    ; 2. Global out_hc_mixer
    lea rax, [mt_slots + (MT_GLOBAL_BASE + 1) * MtSlot_size]
    mov rdi, [rax + MtSlot.w_ptr]
    mov rsi, Q4_HC_DIM
    call upload_bf16_to_f32
    mov [g_out_hc_norm], rax

    lea rdi, [mt_slots + (MT_GLOBAL_BASE + 2) * MtSlot_size]
    call upload_mlx8_to_q8_0
    mov [g_out_hc_down], rax

    lea rdi, [mt_slots + (MT_GLOBAL_BASE + 3) * MtSlot_size]
    call upload_mlx8_to_q8_0
    mov [g_out_hc_up], rax

    ; 3. Layer 1 PLE (BF16 key/val, F32 norms, F16 conv1d, I64 hash params)
    lea rdi, [mt_slots + (MT_GLOBAL_BASE + 4) * MtSlot_size]
    cmp qword [rdi + MtSlot.w_ptr], 0
    je .skip_ple_fin
    mov dword [g_has_ple], 1
    call upload_mlx8_to_bf16
    mov [g_ple_key], rax

    lea rdi, [mt_slots + (MT_GLOBAL_BASE + 5) * MtSlot_size]
    call upload_mlx8_to_bf16
    mov [g_ple_val], rax

    lea rax, [mt_slots + (MT_GLOBAL_BASE + 6) * MtSlot_size]
    mov rdi, [rax + MtSlot.w_ptr]
    mov rsi, Q4_HC_DIM
    call upload_bf16_to_f32
    mov [g_ple_nk], rax

    lea rax, [mt_slots + (MT_GLOBAL_BASE + 7) * MtSlot_size]
    mov rdi, [rax + MtSlot.w_ptr]
    mov rsi, Q4_HC_DIM
    call upload_bf16_to_f32
    mov [g_ple_nq], rax

    lea rax, [mt_slots + (MT_GLOBAL_BASE + 8) * MtSlot_size]
    mov rdi, [rax + MtSlot.w_ptr]
    mov rsi, Q4_HC_DIM
    call upload_bf16_to_f32
    mov [g_ple_nc], rax

    lea rax, [mt_slots + (MT_GLOBAL_BASE + 9) * MtSlot_size]
    mov rdi, [rax + MtSlot.w_ptr]
    mov rsi, Q4_HC_DIM * 4
    call upload_bf16_to_f16
    mov [g_ple_conv], rax

    ; Copy I64 PLE hash parameters
    lea rax, [mt_slots + (MT_GLOBAL_BASE + 10) * MtSlot_size]
    mov rsi, [rax + MtSlot.w_ptr]
    lea rdi, [ple_mult]
    mov ecx, 3
    rep movsq
    lea rax, [mt_slots + (MT_GLOBAL_BASE + 11) * MtSlot_size]
    mov rsi, [rax + MtSlot.w_ptr]
    lea rdi, [ple_off]
    mov ecx, 16
    rep movsq
    lea rax, [mt_slots + (MT_GLOBAL_BASE + 12) * MtSlot_size]
    mov rsi, [rax + MtSlot.w_ptr]
    lea rdi, [ple_voc]
    mov ecx, 16
    rep movsq
.skip_ple_fin:

    ; 4. Trunk layers 0..39
    xor r12d, r12d                  ; il = 0..39
    xor r13d, r13d                  ; gdn_idx
    xor r14d, r14d                  ; qsa_idx
.lyr_lp:
    cmp r12d, Q4_N_LAYER
    jae .do_mtp_fin
    imul rbx, r12, Q4StqLayer_size
    lea rbx, [g_layers + rbx]
    imul r15, r12, MT_PER_LAYER * MtSlot_size
    lea r15, [mt_slots + r15]

    ; Determine full_attn (il % 4 == 3)
    mov eax, r12d
    and eax, 3
    cmp eax, 3
    sete al
    movzx eax, al
    mov [rbx + Q4StqLayer.is_full_attn], eax
    mov dword [rbx + Q4StqLayer.is_mtp], 0
    mov [rbx + Q4StqLayer.layer_idx], r12d
    test eax, eax
    jnz .set_qsa_idx
    mov [rbx + Q4StqLayer.state_idx], r13d
    inc r13d
    jmp .hc_upload
.set_qsa_idx:
    mov [rbx + Q4StqLayer.state_idx], r14d
    inc r14d

.hc_upload:
    ; Attn HC
    mov rdi, [r15 + 0 * MtSlot_size + MtSlot.w_ptr]
    mov rsi, Q4_HC_DIM
    call upload_bf16_to_f32
    mov [rbx + Q4StqLayer.hc_attn_norm], rax

    lea rdi, [r15 + 1 * MtSlot_size]
    lea rsi, [r15 + 2 * MtSlot_size]
    call upload_hc_down_inject
    mov [rbx + Q4StqLayer.hc_attn_down_inject], rax

    lea rdi, [r15 + 3 * MtSlot_size]
    call upload_mlx8_to_q8_0
    mov [rbx + Q4StqLayer.hc_attn_up], rax

    ; FFN HC
    mov rdi, [r15 + 4 * MtSlot_size + MtSlot.w_ptr]
    mov rsi, Q4_HC_DIM
    call upload_bf16_to_f32
    mov [rbx + Q4StqLayer.hc_ffn_norm], rax

    lea rdi, [r15 + 5 * MtSlot_size]
    lea rsi, [r15 + 6 * MtSlot_size]
    call upload_hc_down_inject
    mov [rbx + Q4StqLayer.hc_ffn_down_inject], rax

    lea rdi, [r15 + 7 * MtSlot_size]
    call upload_mlx8_to_q8_0
    mov [rbx + Q4StqLayer.hc_ffn_up], rax

    ; Router (BF16 [256, 2048]) & shared_expert_gate (BF16 -> F32 [2048])
    mov rdi, [r15 + 14 * MtSlot_size + MtSlot.w_ptr]
    mov rsi, 256 * 2048 * 2
    call upload_raw_copy
    mov [rbx + Q4StqLayer.router_bf16], rax

    mov rdi, [r15 + 15 * MtSlot_size + MtSlot.w_ptr]
    mov rsi, Q4_N_EMBD
    call upload_bf16_to_f32
    mov [rbx + Q4StqLayer.shexp_gate_f32], rax

    ; Token mixer aux
    cmp dword [rbx + Q4StqLayer.is_full_attn], 0
    jne .qsa_aux

    ; GDN aux: ssm_ba(Q8_0), conv1d(F32), dt_bias(F32), ssm_a(F32), ssm_norm(F32)
    lea rdi, [r15 + 9 * MtSlot_size] ; in_proj_b
    lea rsi, [r15 + 8 * MtSlot_size] ; in_proj_a
    call upload_gdn_ba_q8_0
    mov [rbx + Q4StqLayer.aux0], rax

    mov rdi, [r15 + 10 * MtSlot_size + MtSlot.w_ptr]
    call upload_gdn_conv_f32
    mov [rbx + Q4StqLayer.aux1], rax

    mov rdi, [r15 + 11 * MtSlot_size + MtSlot.w_ptr]
    call upload_gdn_dt_f32
    mov [rbx + Q4StqLayer.aux2], rax

    mov rdi, [r15 + 12 * MtSlot_size + MtSlot.w_ptr]
    call upload_gdn_a_f32
    mov [rbx + Q4StqLayer.aux3], rax

    mov rdi, [r15 + 13 * MtSlot_size + MtSlot.w_ptr]
    mov rsi, 128
    call upload_bf16_to_f32
    mov [rbx + Q4StqLayer.aux4], rax
    jmp .lyr_nx

.qsa_aux:
    mov rdi, [r15 + 8 * MtSlot_size + MtSlot.w_ptr]
    mov rsi, 256
    call upload_bf16_to_f32
    mov [rbx + Q4StqLayer.aux0], rax

    mov rdi, [r15 + 9 * MtSlot_size + MtSlot.w_ptr]
    mov rsi, 256
    call upload_bf16_to_f32
    mov [rbx + Q4StqLayer.aux1], rax

    mov rdi, [r15 + 10 * MtSlot_size + MtSlot.w_ptr]
    mov rsi, 128
    call upload_bf16_to_f32
    mov [rbx + Q4StqLayer.aux2], rax

    mov rdi, [r15 + 11 * MtSlot_size + MtSlot.w_ptr]
    mov rsi, 128
    call upload_bf16_to_f32
    mov [rbx + Q4StqLayer.aux3], rax

.lyr_nx:
    inc r12d
    jmp .lyr_lp

.do_mtp_fin:
    cmp dword [g_has_mtp], 0
    je .done

    ; MTP global norms & fc_embedding|fc_hidden & final hc_mixer
    lea rax, [mt_slots + (MT_GLOBAL_BASE + 13) * MtSlot_size]
    mov rdi, [rax + MtSlot.w_ptr]
    mov rsi, Q4_N_EMBD
    call upload_bf16_to_f32
    mov [g_mtp_enorm], rax

    lea rax, [mt_slots + (MT_GLOBAL_BASE + 14) * MtSlot_size]
    mov rdi, [rax + MtSlot.w_ptr]
    mov rsi, Q4_HC_DIM
    call upload_bf16_to_f32
    mov [g_mtp_hnorm], rax

    lea rdi, [mt_slots + (MT_GLOBAL_BASE + 15) * MtSlot_size]
    lea rsi, [mt_slots + (MT_GLOBAL_BASE + 16) * MtSlot_size]
    call upload_mtp_eh_proj
    mov [g_mtp_eh_proj], rax

    lea rax, [mt_slots + (MT_GLOBAL_BASE + 17) * MtSlot_size]
    mov rdi, [rax + MtSlot.w_ptr]
    mov rsi, Q4_HC_DIM
    call upload_bf16_to_f32
    mov [g_mtp_hc_norm], rax

    lea rdi, [mt_slots + (MT_GLOBAL_BASE + 18) * MtSlot_size]
    call upload_mlx8_to_q8_0
    mov [g_mtp_hc_down], rax

    lea rdi, [mt_slots + (MT_GLOBAL_BASE + 19) * MtSlot_size]
    call upload_mlx8_to_q8_0
    mov [g_mtp_hc_up], rax

    ; MTP layer 40 (full attention, state_idx = 10)
    lea rbx, [g_layers + 40 * Q4StqLayer_size]
    lea r15, [mt_slots + 40 * MT_PER_LAYER * MtSlot_size]
    mov dword [rbx + Q4StqLayer.is_full_attn], 1
    mov dword [rbx + Q4StqLayer.state_idx], 10
    mov dword [rbx + Q4StqLayer.is_mtp], 1
    mov dword [rbx + Q4StqLayer.layer_idx], 40

    mov rdi, [r15 + 0 * MtSlot_size + MtSlot.w_ptr]
    mov rsi, Q4_HC_DIM
    call upload_bf16_to_f32
    mov [rbx + Q4StqLayer.hc_attn_norm], rax

    lea rdi, [r15 + 1 * MtSlot_size]
    lea rsi, [r15 + 2 * MtSlot_size]
    call upload_hc_down_inject
    mov [rbx + Q4StqLayer.hc_attn_down_inject], rax

    lea rdi, [r15 + 3 * MtSlot_size]
    call upload_mlx8_to_q8_0
    mov [rbx + Q4StqLayer.hc_attn_up], rax

    mov rdi, [r15 + 4 * MtSlot_size + MtSlot.w_ptr]
    mov rsi, Q4_HC_DIM
    call upload_bf16_to_f32
    mov [rbx + Q4StqLayer.hc_ffn_norm], rax

    lea rdi, [r15 + 5 * MtSlot_size]
    lea rsi, [r15 + 6 * MtSlot_size]
    call upload_hc_down_inject
    mov [rbx + Q4StqLayer.hc_ffn_down_inject], rax

    lea rdi, [r15 + 7 * MtSlot_size]
    call upload_mlx8_to_q8_0
    mov [rbx + Q4StqLayer.hc_ffn_up], rax

    ; MTP QSA norms
    mov rdi, [r15 + 8 * MtSlot_size + MtSlot.w_ptr]
    mov rsi, 256
    call upload_bf16_to_f32
    mov [rbx + Q4StqLayer.aux0], rax

    mov rdi, [r15 + 9 * MtSlot_size + MtSlot.w_ptr]
    mov rsi, 256
    call upload_bf16_to_f32
    mov [rbx + Q4StqLayer.aux1], rax

    mov rdi, [r15 + 10 * MtSlot_size + MtSlot.w_ptr]
    mov rsi, 128
    call upload_bf16_to_f32
    mov [rbx + Q4StqLayer.aux2], rax

    mov rdi, [r15 + 11 * MtSlot_size + MtSlot.w_ptr]
    mov rsi, 128
    call upload_bf16_to_f32
    mov [rbx + Q4StqLayer.aux3], rax

    ; MTP router & shexp gate
    mov rdi, [r15 + 14 * MtSlot_size + MtSlot.w_ptr]
    mov rsi, 256 * 2048 * 2
    call upload_raw_copy
    mov [rbx + Q4StqLayer.router_bf16], rax

    mov rdi, [r15 + 15 * MtSlot_size + MtSlot.w_ptr]
    mov rsi, Q4_N_EMBD
    call upload_bf16_to_f32
    mov [rbx + Q4StqLayer.shexp_gate_f32], rax

    ; MTP dense Q8_0 projections (q, k, v, o, shg, shu, shd) & BF16 indexer
    lea rdi, [r15 + 16 * MtSlot_size]
    call upload_mlx8_to_q8_0
    mov [rbx + Q4StqLayer.mq_tr], rax

    lea rdi, [r15 + 17 * MtSlot_size]
    call upload_mlx8_to_q8_0
    mov [rbx + Q4StqLayer.mk_tr], rax

    lea rdi, [r15 + 18 * MtSlot_size]
    call upload_mlx8_to_q8_0
    mov [rbx + Q4StqLayer.mv_tr], rax

    lea rdi, [r15 + 19 * MtSlot_size]
    call upload_mlx8_to_q8_0
    mov [rbx + Q4StqLayer.mo_tr], rax

    lea rdi, [r15 + 20 * MtSlot_size]
    call upload_mlx8_to_bf16
    mov [rbx + Q4StqLayer.idx_tr], rax

    lea rdi, [r15 + 21 * MtSlot_size]
    call upload_mlx8_to_q8_0
    mov [rbx + Q4StqLayer.shg_tr], rax

    lea rdi, [r15 + 22 * MtSlot_size]
    call upload_mlx8_to_q8_0
    mov [rbx + Q4StqLayer.shu_tr], rax

    lea rdi, [r15 + 23 * MtSlot_size]
    call upload_mlx8_to_q8_0
    mov [rbx + Q4StqLayer.shd_tr], rax

.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.missing:
    mov rdi, 0x5103
    jmp loader_fatal

; ============================================================================
; Phase 2 Callback: cb_trunk_stq(rdi = StTensor*, rsi = ctx)
; Uploads STQ SPEC1 trunk & lm_head directly to VRAM with GDN V-head permute.
; ============================================================================
; Helper: classify_tsu(rdi=s, rsi=len) -> eax (0=trellis, 1=suh, 2=svh, -1=none)
classify_tsu:
    push rdi
    push rsi
    lea rdx, [s_s_trellis]
    call slice_eq_cstr
    pop rsi
    pop rdi
    test eax, eax
    jnz .r0
    push rdi
    push rsi
    lea rdx, [s_s_suh]
    call slice_eq_cstr
    pop rsi
    pop rdi
    test eax, eax
    jnz .r1
    lea rdx, [s_s_svh]
    call slice_eq_cstr
    test eax, eax
    jnz .r2
    mov eax, -1
    ret
.r0:
    xor eax, eax
    ret
.r1:
    mov eax, 1
    ret
.r2:
    mov eax, 2
    ret

cb_trunk_stq:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov r12, [rbx + StTensor.name_ptr]
    mov r13, [rbx + StTensor.name_len]

    ; Check lm_head.*
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_lm_head]
    call slice_strip_pfx
    test rax, rax
    jnz .is_lm
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_lm_head2]
    call slice_strip_pfx
    test rax, rax
    jz .chk_lm_m
.is_lm:
    mov rdi, rax
    mov rsi, rdx
    call classify_tsu
    test eax, eax
    js .ret
    mov r14d, eax
    mov rdi, [rbx + StTensor.data_ptr]
    mov rsi, [rbx + StTensor.byte_len]
    call upload_raw_copy
    cmp r14d, 0
    je .lm_tr
    cmp r14d, 1
    je .lm_su
    mov [g_lm_svh], rax
    jmp .ret
.lm_su:
    mov [g_lm_suh], rax
    jmp .ret
.lm_tr:
    mov [g_lm_trellis], rax
    mov eax, [rbx + StTensor.shape + 16]
    mov [g_lm_n], eax
    jmp .ret

.chk_lm_m:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_lm_m]
    call slice_strip_pfx
    test rax, rax
    jnz .stq_model
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_m_lm]
    call slice_strip_pfx
    test rax, rax
    jz .ret
.stq_model:
    mov rdi, rax
    mov rsi, rdx
    lea rdx, [s_pfx_layers]
    call slice_strip_pfx
    test rax, rax
    jz .ret
    mov rdi, rax
    mov rsi, rdx
    call slice_parse_u32_dot
    test eax, eax
    js .ret
    cmp eax, Q4_N_LAYER
    jae .ret
    imul r15, rax, Q4StqLayer_size
    lea r15, [g_layers + r15]       ; Q4StqLayer*
    mov r12, rdx
    mov r13, rcx

    ; Check linear_attn.* (GDN -> needs V-head permute.)
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_lin_attn]
    call slice_strip_pfx
    test rax, rax
    jz .stq_sa
    mov r12, rax
    mov r13, rdx

    ; in_proj_qkv
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_in_qkv]
    call slice_strip_pfx
    test rax, rax
    jz .gdn_z
    mov rdi, rax
    mov rsi, rdx
    call classify_tsu
    test eax, eax
    js .ret
    cmp eax, 0
    je .qkv_tr
    cmp eax, 1
    je .qkv_su
    ; svh [8192]: permute V-part at offset 4096
    mov rdi, [rbx + StTensor.data_ptr]
    mov rsi, 8192
    mov rdx, 4096
    call upload_f16_perm_vheads
    mov [r15 + Q4StqLayer.mq_svh], rax
    jmp .ret
.qkv_su:
    mov rdi, [rbx + StTensor.data_ptr]
    mov rsi, [rbx + StTensor.byte_len]
    call upload_raw_copy
    mov [r15 + Q4StqLayer.mq_suh], rax
    jmp .ret
.qkv_tr:
    mov eax, [rbx + StTensor.shape + 16]
    mov [r15 + Q4StqLayer.mq_n], eax
    mov ecx, eax
    shl ecx, 1                      ; tile_bytes = n * 2
    mov rdi, [rbx + StTensor.data_ptr]
    mov rsi, 128                    ; n_ktiles
    mov edx, 512                    ; n_ntiles
    mov r8d, 256                    ; v_tile_off
    call upload_trellis_perm_n
    mov [r15 + Q4StqLayer.mq_tr], rax
    jmp .ret

.gdn_z:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_in_z]
    call slice_strip_pfx
    test rax, rax
    jz .gdn_o
    mov rdi, rax
    mov rsi, rdx
    call classify_tsu
    test eax, eax
    js .ret
    cmp eax, 0
    je .z_tr
    cmp eax, 1
    je .z_su
    mov rdi, [rbx + StTensor.data_ptr]
    mov rsi, 4096
    xor edx, edx
    call upload_f16_perm_vheads
    mov [r15 + Q4StqLayer.mk_svh], rax
    jmp .ret
.z_su:
    mov rdi, [rbx + StTensor.data_ptr]
    mov rsi, [rbx + StTensor.byte_len]
    call upload_raw_copy
    mov [r15 + Q4StqLayer.mk_suh], rax
    jmp .ret
.z_tr:
    mov eax, [rbx + StTensor.shape + 16]
    mov [r15 + Q4StqLayer.mk_n], eax
    mov ecx, eax
    shl ecx, 1
    mov rdi, [rbx + StTensor.data_ptr]
    mov rsi, 128
    mov edx, 256
    xor r8d, r8d
    call upload_trellis_perm_n
    mov [r15 + Q4StqLayer.mk_tr], rax
    jmp .ret

.gdn_o:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_out_proj]
    call slice_strip_pfx
    test rax, rax
    jz .ret
    mov rdi, rax
    mov rsi, rdx
    call classify_tsu
    test eax, eax
    js .ret
    cmp eax, 0
    je .go_tr
    cmp eax, 1
    je .go_su
    mov rdi, [rbx + StTensor.data_ptr]
    mov rsi, [rbx + StTensor.byte_len]
    call upload_raw_copy
    mov [r15 + Q4StqLayer.mo_svh], rax
    jmp .ret
.go_su:
    mov rdi, [rbx + StTensor.data_ptr]
    mov rsi, 4096
    xor edx, edx
    call upload_f16_perm_vheads
    mov [r15 + Q4StqLayer.mo_suh], rax
    jmp .ret
.go_tr:
    mov eax, [rbx + StTensor.shape + 16]
    mov [r15 + Q4StqLayer.mo_n], eax
    mov edx, eax
    shl edx, 1                      ; tile_bytes
    mov rdi, [rbx + StTensor.data_ptr]
    mov esi, 128                    ; n_ntiles
    call upload_trellis_perm_k
    mov [r15 + Q4StqLayer.mo_tr], rax
    jmp .ret

.stq_sa:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_self_attn]
    call slice_strip_pfx
    test rax, rax
    jz .stq_mlp
    mov r12, rax
    mov r13, rdx

    ; q_proj, k_proj, v_proj, o_proj, indexer.index_qk_proj -> plain upload
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_q_proj]
    call slice_strip_pfx
    test rax, rax
    jz .sa_k2
    mov rdi, rax
    mov rsi, rdx
    call classify_tsu
    lea rdx, [r15 + Q4StqLayer.mq_tr]
    lea rcx, [r15 + Q4StqLayer.mq_n]
    jmp .store_plain_stq
.sa_k2:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_k_proj]
    call slice_strip_pfx
    test rax, rax
    jz .sa_v2
    mov rdi, rax
    mov rsi, rdx
    call classify_tsu
    lea rdx, [r15 + Q4StqLayer.mk_tr]
    lea rcx, [r15 + Q4StqLayer.mk_n]
    jmp .store_plain_stq
.sa_v2:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_v_proj]
    call slice_strip_pfx
    test rax, rax
    jz .sa_o2
    mov rdi, rax
    mov rsi, rdx
    call classify_tsu
    lea rdx, [r15 + Q4StqLayer.mv_tr]
    lea rcx, [r15 + Q4StqLayer.mv_n]
    jmp .store_plain_stq
.sa_o2:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_o_proj]
    call slice_strip_pfx
    test rax, rax
    jz .sa_idx2
    mov rdi, rax
    mov rsi, rdx
    call classify_tsu
    lea rdx, [r15 + Q4StqLayer.mo_tr]
    lea rcx, [r15 + Q4StqLayer.mo_n]
    jmp .store_plain_stq
.sa_idx2:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_idx]
    call slice_strip_pfx
    test rax, rax
    jz .ret
    mov rdi, rax
    mov rsi, rdx
    lea rdx, [s_s_idx_qk]
    call slice_strip_pfx
    test rax, rax
    jz .ret
    mov rdi, rax
    mov rsi, rdx
    call classify_tsu
    lea rdx, [r15 + Q4StqLayer.idx_tr]
    lea rcx, [r15 + Q4StqLayer.idx_n]
    jmp .store_plain_stq

.stq_mlp:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_mlp]
    call slice_strip_pfx
    test rax, rax
    jz .ret
    mov rdi, rax
    mov rsi, rdx
    lea rdx, [s_pfx_shexp]
    call slice_strip_pfx
    test rax, rax
    jz .ret
    mov r12, rax
    mov r13, rdx

    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_gate_proj]
    call slice_strip_pfx
    test rax, rax
    jz .sh_u2
    mov rdi, rax
    mov rsi, rdx
    call classify_tsu
    lea rdx, [r15 + Q4StqLayer.shg_tr]
    lea rcx, [r15 + Q4StqLayer.shg_n]
    jmp .store_plain_stq
.sh_u2:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_up_proj]
    call slice_strip_pfx
    test rax, rax
    jz .sh_d2
    mov rdi, rax
    mov rsi, rdx
    call classify_tsu
    lea rdx, [r15 + Q4StqLayer.shu_tr]
    lea rcx, [r15 + Q4StqLayer.shu_n]
    jmp .store_plain_stq
.sh_d2:
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_down_proj]
    call slice_strip_pfx
    test rax, rax
    jz .ret
    mov rdi, rax
    mov rsi, rdx
    call classify_tsu
    lea rdx, [r15 + Q4StqLayer.shd_tr]
    lea rcx, [r15 + Q4StqLayer.shd_n]

; eax = 0(tr)/1(suh)/2(svh), rdx = &tr_field (suh=+8, svh=+16), rcx = &n_field
.store_plain_stq:
    test eax, eax
    js .ret
    mov r14d, eax
    push rdx
    push rcx
    mov rdi, [rbx + StTensor.data_ptr]
    mov rsi, [rbx + StTensor.byte_len]
    call upload_raw_copy
    pop rcx
    pop rdx
    mov [rdx + r14 * 8], rax
    test r14d, r14d
    jnz .ret
    mov eax, [rbx + StTensor.shape + 16]
    mov [rcx], eax
.ret:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Phase 3 Callback: cb_expert_shard(rdi = StTensor*, rsi = ctx)
; Handles both grouped (.g0..g15) and ungrouped (mtp-0) PAIR1 expert shards.
; ============================================================================
cb_expert_shard:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov r12, [rbx + StTensor.name_ptr]
    mov r13, [rbx + StTensor.name_len]

    ; Locate "mlp.switch_mlp." substring inside key
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_switch]
    call mem_find_cstr
    test rax, rax
    jz .ret
    lea rdx, [r12 + r13]
    sub rdx, rax
    mov r12, rax
    mov r13, rdx

    ; Match gate_proj. (0), up_proj. (1), down_proj. (2)
    xor r14d, r14d
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_gate_proj]
    call slice_strip_pfx
    test rax, rax
    jnz .got_proj
    mov r14d, 1
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_up_proj]
    call slice_strip_pfx
    test rax, rax
    jnz .got_proj
    mov r14d, 2
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_down_proj]
    call slice_strip_pfx
    test rax, rax
    jz .ret
.got_proj:
    mov r12, rax
    mov r13, rdx

    ; Check optional "g<N>." group prefix (otherwise group 0)
    xor r15d, r15d                  ; group_idx = 0
    cmp r13, 3
    jb .got_grp
    cmp byte [r12], 'g'
    jne .got_grp
    lea rdi, [r12 + 1]
    lea rsi, [r13 - 1]
    call slice_parse_u32_dot
    test eax, eax
    js .got_grp
    cmp eax, MAX_EXP_GROUPS
    jae .ret
    mov r15d, eax
    mov r12, rdx
    mov r13, rcx
.got_grp:
    mov eax, r15d
    cmp eax, [cur_exp_max_g]
    jbe .no_max_upd
    mov [cur_exp_max_g], eax
.no_max_upd:
    ; Classify suffix: trellis / suh / svh
    mov rdi, r12
    mov rsi, r13
    call classify_tsu
    test eax, eax
    js .ret
    mov r12d, eax                   ; part: 0=tr, 1=suh, 2=svh

    ; Upload raw bytes directly to VRAM
    mov rdi, [rbx + StTensor.data_ptr]
    mov rsi, [rbx + StTensor.byte_len]
    call upload_raw_copy

    ; Record in exp_grps[r15d]
    imul rdx, r15, ExpGrp_size
    lea rdx, [exp_grps + rdx]
    mov ecx, [rbx + StTensor.shape + 0]
    mov [rdx + ExpGrp.count], ecx

    ; Select field by (proj=r14d, part=r12d)
    cmp r12d, 0
    je .set_tr
    cmp r12d, 1
    je .set_suh
    ; svh
    cmp r14d, 0
    je .g_svh
    cmp r14d, 1
    je .u_svh
    mov [rdx + ExpGrp.d_svh], rax
    jmp .ret
.g_svh:
    mov [rdx + ExpGrp.g_svh], rax
    jmp .ret
.u_svh:
    mov [rdx + ExpGrp.u_svh], rax
    jmp .ret
.set_suh:
    cmp r14d, 0
    je .g_suh
    cmp r14d, 1
    je .u_suh
    mov [rdx + ExpGrp.d_suh], rax
    jmp .ret
.g_suh:
    mov [rdx + ExpGrp.g_suh], rax
    jmp .ret
.u_suh:
    mov [rdx + ExpGrp.u_suh], rax
    jmp .ret
.set_tr:
    ; Rate n is the last shape dim: shape[rank - 1]
    mov ecx, [rbx + StTensor.rank]
    dec ecx
    mov ecx, [rbx + StTensor.shape + rcx * 8]
    cmp r14d, 0
    je .g_tr
    cmp r14d, 1
    je .u_tr
    mov [rdx + ExpGrp.d_tr], rax
    mov [rdx + ExpGrp.d_n], ecx
    jmp .ret
.g_tr:
    mov [rdx + ExpGrp.g_tr], rax
    mov [rdx + ExpGrp.g_n], ecx
    jmp .ret
.u_tr:
    mov [rdx + ExpGrp.u_tr], rax
    mov [rdx + ExpGrp.u_n], ecx
.ret:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; load_expert_shard(rdi = path, esi = layer_idx 0..40)
load_expert_shard:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12d, esi
    mov [cur_exp_layer], esi
    mov dword [cur_exp_max_g], 0

    ; Zero exp_grps
    lea rdi, [exp_grps]
    xor eax, eax
    mov ecx, (MAX_EXP_GROUPS * ExpGrp_size) / 8
    rep stosq

    ; mmap shard
    lea rdi, [path_buf]
    call mmap_ro
    test rax, rax
    jz .err_open
    mov r13, rax                    ; file_base
    mov r14, rdx                    ; file_size

    mov rsi, [r13]                  ; hdr_len
    lea rdi, [r13 + 8]
    lea rdx, [r13 + 8 + rsi]        ; data_base
    lea rcx, [rsi + 8]
    lea r8, [cb_expert_shard]
    xor r9d, r9d
    call parse_st_header_buf
    test eax, eax
    jnz .err_parse

    ; munmap shard immediately (weights are now in VRAM)
    mov rdi, r13
    mov rsi, r14
    mov eax, SYS_munmap
    syscall

    ; Build Q4ExpDesc[256] in exp_desc_tmp from exp_grps[0..cur_exp_max_g]
    lea rbx, [exp_desc_tmp]
    xor r15d, r15d                  ; e_total = 0
    xor ecx, ecx                    ; g = 0
.grp_lp:
    cmp ecx, [cur_exp_max_g]
    ja .grp_done
    imul rax, rcx, ExpGrp_size
    lea r8, [exp_grps + rax]
    mov r9d, [r8 + ExpGrp.count]
    test r9d, r9d
    jz .grp_nx

    ; Per-expert byte strides:
    ;   gate/up trellis: 128 * 32 * n * 2 = n * 8192
    ;   down trellis:     32 * 128 * n * 2 = n * 8192
    ;   gate/up suh: 2048 * 2 = 4096; svh: 512 * 2 = 1024
    ;   down suh:    512 * 2 = 1024;  svh: 2048 * 2 = 4096
    xor r10d, r10d                  ; local idx = 0..r9d-1
.e_lp:
    cmp r10d, r9d
    jae .grp_nx
    cmp r15d, Q4_N_EXPERT
    jae .err_cnt

    imul rdi, r15, Q4ExpDesc_size
    add rdi, rbx

    ; gate trellis VA = g_tr + local * g_n * 8192
    mov eax, [r8 + ExpGrp.g_n]
    mov [rdi + Q4ExpDesc.g_n], eax
    imul rax, r10
    shl rax, 13
    add rax, [r8 + ExpGrp.g_tr]
    mov [rdi + Q4ExpDesc.g_tr], rax

    ; up trellis VA = u_tr + local * u_n * 8192
    mov eax, [r8 + ExpGrp.u_n]
    mov [rdi + Q4ExpDesc.u_n], eax
    imul rax, r10
    shl rax, 13
    add rax, [r8 + ExpGrp.u_tr]
    mov [rdi + Q4ExpDesc.u_tr], rax

    ; down trellis VA = d_tr + local * d_n * 8192
    mov eax, [r8 + ExpGrp.d_n]
    mov [rdi + Q4ExpDesc.d_n], eax
    imul rax, r10
    shl rax, 13
    add rax, [r8 + ExpGrp.d_tr]
    mov [rdi + Q4ExpDesc.d_tr], rax

    ; suh/svh VAs
    mov rax, r10
    shl rax, 12                     ; local * 4096
    mov rdx, r10
    shl rdx, 10                     ; local * 1024

    mov r11, [r8 + ExpGrp.g_suh]
    add r11, rax
    mov [rdi + Q4ExpDesc.g_suh], r11
    mov r11, [r8 + ExpGrp.g_svh]
    add r11, rdx
    mov [rdi + Q4ExpDesc.g_svh], r11

    mov r11, [r8 + ExpGrp.u_suh]
    add r11, rax
    mov [rdi + Q4ExpDesc.u_suh], r11
    mov r11, [r8 + ExpGrp.u_svh]
    add r11, rdx
    mov [rdi + Q4ExpDesc.u_svh], r11

    mov r11, [r8 + ExpGrp.d_suh]
    add r11, rdx
    mov [rdi + Q4ExpDesc.d_suh], r11
    mov r11, [r8 + ExpGrp.d_svh]
    add r11, rax
    mov [rdi + Q4ExpDesc.d_svh], r11

    inc r15d
    inc r10d
    jmp .e_lp
.grp_nx:
    inc ecx
    jmp .grp_lp

.grp_done:
    cmp r15d, Q4_N_EXPERT
    jne .err_cnt

    ; Upload Q4ExpDesc[256] to VRAM and store pointer in g_layers[layer_idx]
    lea rdi, [exp_desc_tmp]
    mov rsi, Q4_N_EXPERT * Q4ExpDesc_size
    call upload_raw_copy
    imul rdx, r12, Q4StqLayer_size
    mov [g_layers + rdx + Q4StqLayer.exp_table_va], rax

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.err_open:
    mov rdi, 0x5110
    jmp loader_fatal
.err_parse:
    mov rdi, 0x5111
    jmp loader_fatal
.err_cnt:
    mov rdi, 0x5112
    jmp loader_fatal

; ============================================================================
; Streaming Expert Loader & 3-Mode WsEngine Integration
;   - Mode 1 (RAM -> VRAM): Pool B holds all 10,240 experts, Pool A is VRAM cache
;   - Mode 2 (SSD -> RAM -> VRAM): strict 2-hop discrete streaming (gfx1201)
;   - Mode 3 (SSD -> Unified): Pool B MTYPE_NC unified RAM, Pool A bypassed (gfx1151)
; ============================================================================

; ws_pread_exact(edi = fd, rsi = dst_ram, rdx = len, rcx = off) -> eax (0 ok, -1 err)
ws_pread_exact:
    push rbx
    push r12
    push r13
    push r14
    mov ebx, edi
    mov r12, rsi
    mov r13, rdx
    mov r14, rcx
.lp:
    test r13, r13
    jz .ok
    mov edi, ebx
    mov rsi, r12
    mov rdx, r13
    mov r10, r14
    mov eax, SYS_pread64
    syscall
    cmp rax, 0
    jg .adv
    cmp rax, -EINTR
    je .lp
    mov eax, -1
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.adv:
    add r12, rax
    add r14, rax
    sub r13, rax
    jmp .lp
.ok:
    xor eax, eax
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ws_upload_from_fd(edi = fd, rsi = file_off, rdx = byte_len) -> rax = vram_va
ws_upload_from_fd:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 8
    mov ebp, edi                    ; fd
    mov r12, rsi                    ; file_off
    mov r13, rdx                    ; rem_bytes
    mov rdi, rdx
    call vram_alloc
    mov rbx, rax                    ; base_va
    mov r14, rax                    ; cur_va
.lp:
    test r13, r13
    jz .done
    mov r15, WS_STAGE_BYTES
    cmp r13, r15
    jae .sz_ok
    mov r15, r13
.sz_ok:
    mov edi, ebp
    mov rsi, [ws_stage_buf]
    mov rdx, r15
    mov rcx, r12
    call ws_pread_exact
    test eax, eax
    js .err
    mov rdi, r14
    mov rsi, [ws_stage_buf]
    mov rcx, r15
    shr rcx, 3
    rep movsq
    mov rcx, r15
    and rcx, 7
    rep movsb
    add r14, r15
    add r12, r15
    sub r13, r15
    jmp .lp
.done:
    mov rax, rbx
    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.err:
    mov rdi, 0x5130
    jmp loader_fatal

; cb_expert_shard_stream(rdi = StTensor*, rsi = fd)
; Uploads suh/svh scales to VRAM and records trellis file offsets without reading trellis bytes.
cb_expert_shard_stream:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 8
    mov rbx, rdi
    mov ebp, esi                    ; fd
    mov r12, [rbx + StTensor.name_ptr]
    mov r13, [rbx + StTensor.name_len]

    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_pfx_switch]
    call mem_find_cstr
    test rax, rax
    jz .ret
    lea rdx, [r12 + r13]
    sub rdx, rax
    mov r12, rax
    mov r13, rdx

    xor r14d, r14d
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_gate_proj]
    call slice_strip_pfx
    test rax, rax
    jnz .got_proj
    mov r14d, 1
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_up_proj]
    call slice_strip_pfx
    test rax, rax
    jnz .got_proj
    mov r14d, 2
    mov rdi, r12
    mov rsi, r13
    lea rdx, [s_s_down_proj]
    call slice_strip_pfx
    test rax, rax
    jz .ret
.got_proj:
    mov r12, rax
    mov r13, rdx

    xor r15d, r15d
    cmp r13, 3
    jb .got_grp
    cmp byte [r12], 'g'
    jne .got_grp
    lea rdi, [r12 + 1]
    lea rsi, [r13 - 1]
    call slice_parse_u32_dot
    test eax, eax
    js .got_grp
    cmp eax, MAX_EXP_GROUPS
    jae .ret
    mov r15d, eax
    mov r12, rdx
    mov r13, rcx
.got_grp:
    mov eax, r15d
    cmp eax, [cur_exp_max_g]
    jbe .no_max_upd
    mov [cur_exp_max_g], eax
.no_max_upd:
    mov rdi, r12
    mov rsi, r13
    call classify_tsu
    test eax, eax
    js .ret
    mov r12d, eax                   ; 0=trellis, 1=suh, 2=svh

    imul rdx, r15, ExpGrp_size
    lea rdx, [exp_grps + rdx]
    mov ecx, [rbx + StTensor.shape + 0]
    mov [rdx + ExpGrp.count], ecx

    test r12d, r12d
    jz .rec_tr

    ; Upload suh or svh scales to resident VRAM
    mov edi, ebp
    mov rsi, [rbx + StTensor.file_off]
    mov rdx, [rbx + StTensor.byte_len]
    call ws_upload_from_fd

    imul rdx, r15, ExpGrp_size
    lea rdx, [exp_grps + rdx]
    cmp r12d, 1
    je .set_suh
    cmp r14d, 0
    je .g_svh
    cmp r14d, 1
    je .u_svh
    mov [rdx + ExpGrp.d_svh], rax
    jmp .ret
.g_svh:
    mov [rdx + ExpGrp.g_svh], rax
    jmp .ret
.u_svh:
    mov [rdx + ExpGrp.u_svh], rax
    jmp .ret
.set_suh:
    cmp r14d, 0
    je .g_suh
    cmp r14d, 1
    je .u_suh
    mov [rdx + ExpGrp.d_suh], rax
    jmp .ret
.g_suh:
    mov [rdx + ExpGrp.g_suh], rax
    jmp .ret
.u_suh:
    mov [rdx + ExpGrp.u_suh], rax
    jmp .ret

.rec_tr:
    ; Trellis: store file_off and rate n without reading bytes
    mov rax, [rbx + StTensor.file_off]
    mov ecx, [rbx + StTensor.rank]
    dec ecx
    mov ecx, [rbx + StTensor.shape + rcx * 8]
    cmp r14d, 0
    je .g_tr
    cmp r14d, 1
    je .u_tr
    mov [rdx + ExpGrp.d_tr], rax
    mov [rdx + ExpGrp.d_n], ecx
    jmp .ret
.g_tr:
    mov [rdx + ExpGrp.g_tr], rax
    mov [rdx + ExpGrp.g_n], ecx
    jmp .ret
.u_tr:
    mov [rdx + ExpGrp.u_tr], rax
    mov [rdx + ExpGrp.u_n], ecx
.ret:
    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; load_expert_shard_stream(rdi = path, esi = layer_idx 0..39)
load_expert_shard_stream:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 8
    mov r12d, esi
    mov [cur_exp_layer], esi
    mov dword [cur_exp_max_g], 0

    lea rdi, [exp_grps]
    xor eax, eax
    mov ecx, (MAX_EXP_GROUPS * ExpGrp_size) / 8
    rep stosq

    ; Open plain O_RDONLY fd to parse header and upload resident suh/svh scales
    mov edi, AT_FDCWD
    lea rsi, [path_buf]
    mov edx, O_RDONLY
    xor r10d, r10d
    mov eax, SYS_openat
    syscall
    test rax, rax
    js .err_open
    mov r13d, eax                   ; temp fd

    mov edi, r13d
    lea rsi, [hdr_small_buf]
    mov edx, 8
    xor ecx, ecx
    call ws_pread_exact
    test eax, eax
    js .err_parse
    mov r14, [hdr_small_buf]        ; hdr_len
    cmp r14, 65536
    ja .err_parse

    mov edi, r13d
    lea rsi, [hdr_small_buf]
    mov rdx, r14
    mov ecx, 8
    call ws_pread_exact
    test eax, eax
    js .err_parse

    lea rdi, [hdr_small_buf]
    mov rsi, r14
    xor edx, edx
    lea rcx, [r14 + 8]
    lea r8, [cb_expert_shard_stream]
    mov r9d, r13d
    call parse_st_header_buf
    push rax
    mov edi, r13d
    mov eax, SYS_close
    syscall
    pop rax
    test eax, eax
    jnz .err_parse

    ; Populate layer's coherent GTT Q4ExpDesc[256] table and ws_descs_tmp[L*256..L*256+255]
    imul rbx, r12, (Q4_N_EXPERT * Q4ExpDesc_size)
    add rbx, [g_ws_exp_tables_va]
    imul rax, r12, Q4StqLayer_size
    mov [g_layers + rax + Q4StqLayer.exp_table_va], rbx

    mov rbp, r12
    shl rbp, 8                      ; base rec_id = layer_idx * 256
    xor r15d, r15d                  ; e_total = 0
    xor ecx, ecx                    ; g = 0
.grp_lp:
    cmp ecx, [cur_exp_max_g]
    ja .grp_done
    imul rax, rcx, ExpGrp_size
    lea r8, [exp_grps + rax]
    mov r9d, [r8 + ExpGrp.count]
    test r9d, r9d
    jz .grp_nx

    xor r10d, r10d                  ; local = 0..count-1
.e_lp:
    cmp r10d, r9d
    jae .grp_nx
    cmp r15d, Q4_N_EXPERT
    jae .err_cnt

    ; Fill Q4ExpDesc[e_total] (trellis VAs = 0 until resolved by WsEngine)
    imul rdi, r15, Q4ExpDesc_size
    add rdi, rbx
    mov qword [rdi + Q4ExpDesc.g_tr], 0
    mov qword [rdi + Q4ExpDesc.u_tr], 0
    mov qword [rdi + Q4ExpDesc.d_tr], 0

    mov eax, [r8 + ExpGrp.g_n]
    mov [rdi + Q4ExpDesc.g_n], eax
    mov eax, [r8 + ExpGrp.u_n]
    mov [rdi + Q4ExpDesc.u_n], eax
    mov eax, [r8 + ExpGrp.d_n]
    mov [rdi + Q4ExpDesc.d_n], eax

    mov rax, r10
    shl rax, 12                     ; local * 4096
    mov rdx, r10
    shl rdx, 10                     ; local * 1024

    mov r11, [r8 + ExpGrp.g_suh]
    add r11, rax
    mov [rdi + Q4ExpDesc.g_suh], r11
    mov r11, [r8 + ExpGrp.g_svh]
    add r11, rdx
    mov [rdi + Q4ExpDesc.g_svh], r11
    mov r11, [r8 + ExpGrp.u_suh]
    add r11, rax
    mov [rdi + Q4ExpDesc.u_suh], r11
    mov r11, [r8 + ExpGrp.u_svh]
    add r11, rdx
    mov [rdi + Q4ExpDesc.u_svh], r11
    mov r11, [r8 + ExpGrp.d_suh]
    add r11, rdx
    mov [rdi + Q4ExpDesc.d_suh], r11
    mov r11, [r8 + ExpGrp.d_svh]
    add r11, rax
    mov [rdi + Q4ExpDesc.d_svh], r11

    ; Fill WsRecDesc for rec_id = rbp + r15d
    lea rax, [rbp + r15]
    shl rax, 6                      ; * 64
    add rax, [ws_descs_tmp]         ; rdi-free ptr to WsRecDesc

    mov edx, [r8 + ExpGrp.g_n]
    shl edx, 13                     ; g_len = g_n * 8192
    mov [rax + WsRecDesc.seg_len + 0], edx
    mov dword [rax + WsRecDesc.seg_dst_off + 0], 0
    mov r11, r10
    imul r11, rdx
    add r11, [r8 + ExpGrp.g_tr]
    mov [rax + WsRecDesc.seg_off + 0], r11
    mov r14d, edx                   ; running dst_off = g_len

    mov edx, [r8 + ExpGrp.u_n]
    shl edx, 13                     ; u_len = u_n * 8192
    mov [rax + WsRecDesc.seg_len + 4], edx
    mov [rax + WsRecDesc.seg_dst_off + 4], r14d
    mov r11, r10
    imul r11, rdx
    add r11, [r8 + ExpGrp.u_tr]
    mov [rax + WsRecDesc.seg_off + 8], r11
    add r14d, edx                   ; running dst_off = g_len + u_len

    mov edx, [r8 + ExpGrp.d_n]
    shl edx, 13                     ; d_len = d_n * 8192
    mov [rax + WsRecDesc.seg_len + 8], edx
    mov [rax + WsRecDesc.seg_dst_off + 8], r14d
    mov r11, r10
    imul r11, rdx
    add r11, [r8 + ExpGrp.d_tr]
    mov [rax + WsRecDesc.seg_off + 16], r11
    add r14d, edx                   ; total rec_bytes

    mov qword [rax + WsRecDesc.seg_off + 24], 0
    mov dword [rax + WsRecDesc.seg_len + 12], 0
    mov dword [rax + WsRecDesc.seg_dst_off + 12], 0

    add [g_ws_total_exp_bytes], r14
    cmp r14, [g_ws_slot_bytes]
    jbe .slot_max_ok
    mov [g_ws_slot_bytes], r14
.slot_max_ok:
    inc r15d
    inc r10d
    jmp .e_lp
.grp_nx:
    inc ecx
    jmp .grp_lp

.grp_done:
    cmp r15d, Q4_N_EXPERT
    jne .err_cnt

    ; Open persistent fd for WsEngine (O_DIRECT if requested and SSD mode)
    mov edx, O_RDONLY
    cmp dword [g_ws_mode], WS_MODE_RAM_TO_VRAM
    je .open_persist
    cmp dword [g_ws_opts + WsCliOpts.use_odirect], 0
    jle .open_persist
    or edx, O_DIRECT
.open_persist:
    mov edi, AT_FDCWD
    lea rsi, [path_buf]
    xor r10d, r10d
    mov eax, SYS_openat
    syscall
    test rax, rax
    jns .fd_ok
    ; Fallback without O_DIRECT if filesystem rejects it
    mov edi, AT_FDCWD
    lea rsi, [path_buf]
    mov edx, O_RDONLY
    xor r10d, r10d
    mov eax, SYS_openat
    syscall
    test rax, rax
    js .err_open
.fd_ok:
    lea rcx, [g_ws_layer_fds]
    mov [rcx + r12 * 4], eax

    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.err_open:
    mov rdi, 0x5131
    jmp loader_fatal
.err_parse:
    mov rdi, 0x5132
    jmp loader_fatal
.err_cnt:
    mov rdi, 0x5133
    jmp loader_fatal

; setup_ws_engine() - Allocates Pool A/B, initializes WsEngine, registers 10,240 records,
; and preloads Pool B for Mode 1 (WS_MODE_RAM_TO_VRAM).
setup_ws_engine:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 168                    ; [rsp+0..143]=WsConfig, [rsp+144]=n_host, [rsp+148]=n_vram

    ; Align g_ws_slot_bytes up to 4096
    mov r12, [g_ws_slot_bytes]
    add r12, 4095
    and r12, ~4095
    mov [g_ws_slot_bytes], r12

    ; Compute Pool B (host/unified) and Pool A (VRAM) slot counts
    mov eax, [g_ws_mode]
    cmp eax, WS_MODE_RAM_TO_VRAM
    jne .not_m1
    mov r13d, Q4_WS_N_RECS          ; Mode 1: all 10,240 records resident in Pool B RAM
    jmp .pb_bytes
.not_m1:
    mov rax, [g_ws_opts + WsCliOpts.ram_bytes]
    xor edx, edx
    div r12
    cmp rax, Q4_WS_MIN_SLOTS
    jae .pb_lo_ok
    mov eax, Q4_WS_MIN_SLOTS
.pb_lo_ok:
    cmp rax, Q4_WS_N_RECS
    jbe .pb_hi_ok
    mov eax, Q4_WS_N_RECS
.pb_hi_ok:
    mov r13d, eax
.pb_bytes:
    mov [rsp + 144], r13d
    mov rax, r13
    imul rax, r12
    mov [g_ws_pool_b_bytes], rax

    xor r14d, r14d                  ; n_vram_slots = 0 for Mode 3
    mov qword [g_ws_pool_a_bytes], 0
    cmp dword [g_ws_mode], WS_MODE_SSD_TO_UNIFIED
    je .pa_done
    mov rax, [g_ws_opts + WsCliOpts.vram_bytes]
    xor edx, edx
    div r12
    cmp rax, Q4_WS_MIN_SLOTS
    jae .pa_lo_ok
    mov eax, Q4_WS_MIN_SLOTS
.pa_lo_ok:
    cmp rax, Q4_WS_N_RECS
    jbe .pa_hi_ok
    mov eax, Q4_WS_N_RECS
.pa_hi_ok:
    mov r14d, eax
    mov rax, r14
    imul rax, r12
    mov [g_ws_pool_a_bytes], rax
.pa_done:
    mov [rsp + 148], r14d

    ; Enable 2-layer prefill lookahead when pools hold >= 2 layers (512 experts)
    mov dword [g_ws_can_lookahead], 0
    mov dword [g_ws_pend_n], 0
    mov qword [g_ws_last_io_seq], -1
    cmp r13d, (2 * Q4_N_EXPERT)
    jb .la_done
    cmp dword [g_ws_mode], WS_MODE_SSD_TO_UNIFIED
    je .la_yes
    cmp r14d, (2 * Q4_N_EXPERT)
    jb .la_done
.la_yes:
    mov dword [g_ws_can_lookahead], 1
.la_done:
    ; Cap per-layer hot-expert SLRU promotion to min(64, max(16, (target_slots*3/4)/40))
    ; so all 40 layers fit inside the 75% protected segment without evicting early layers.
    mov eax, r14d
    cmp dword [g_ws_mode], WS_MODE_SSD_TO_UNIFIED
    jne .hc_slots
    mov eax, r13d
.hc_slots:
    lea eax, [eax + eax * 2]        ; slots * 3
    shr eax, 2                      ; prot_cap = slots * 3 / 4
    xor edx, edx
    mov ecx, Q4_N_LAYER
    div ecx                         ; prot_cap / 40
    cmp eax, 64
    jbe .hc_lo
    mov eax, 64
.hc_lo:
    cmp eax, 16
    jae .hc_st
    mov eax, 16
.hc_st:
    mov [g_ws_hot_cap], eax

    ; Allocate Pool B (0xA0000002 MTYPE_NC cached GTT / Unified RAM)
    mov rdi, [g_ws_pool_b_bytes]
    mov esi, KFD_ALLOC_POOL_B
    call ws_alloc_contig
    test rax, rax
    jz .err_alloc
    mov [g_ws_pool_b_va], rax

    ; Allocate Pool A (VRAM_PUBLIC) when enabled
    mov qword [g_ws_pool_a_va], 0
    test r14d, r14d
    jz .pa_alloc_done
    mov rdi, [g_ws_pool_a_bytes]
    mov esi, KFD_ALLOC_VRAM_PUBLIC
    call ws_alloc_contig
    test rax, rax
    jz .err_alloc
    mov [g_ws_pool_a_va], rax
.pa_alloc_done:

    ; Account GPU weight memory (Pool B on unified APU, Pool A on discrete GPU)
    cmp dword [g_ws_mode], WS_MODE_SSD_TO_UNIFIED
    jne .acct_vram
    mov rax, [g_ws_pool_b_bytes]
    add [g_vram_weights_bytes], rax
    jmp .acct_done
.acct_vram:
    mov rax, [g_ws_pool_a_bytes]
    add [g_vram_weights_bytes], rax
.acct_done:

    ; Allocate metadata arena for WsEngine
    mov edi, Q4_WS_N_RECS
    mov esi, r13d
    mov edx, r14d
    call ws_meta_size
    add rax, 4095
    and rax, ~4095
    mov [g_ws_meta_bytes], rax
    xor edi, edi
    mov rsi, rax
    mov edx, PROT_READ | PROT_WRITE
    mov r10d, MAP_PRIVATE | MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, SYS_mmap
    syscall
    cmp rax, -4095
    jae .err_alloc
    mov [g_ws_meta_mem], rax

    ; Populate WsConfig on stack
    mov rdi, rsp
    xor eax, eax
    mov ecx, WsConfig_size / 8
    rep stosq

    mov eax, [g_ws_mode]
    mov [rsp + WsConfig.mode], eax
    mov dword [rsp + WsConfig.n_records], Q4_WS_N_RECS
    mov eax, [g_ws_opts + WsCliOpts.promote_thresh]
    test eax, eax
    jnz .pt_ok
    mov eax, 2
.pt_ok:
    mov [rsp + WsConfig.promote_thresh], eax
    mov dword [rsp + WsConfig.ssd_fd], -1
    mov [rsp + WsConfig.slot_bytes], r12
    mov rax, [g_ws_pool_b_va]
    mov [rsp + WsConfig.host_arena_cpu], rax
    mov [rsp + WsConfig.host_arena_gpu], rax
    mov [rsp + WsConfig.n_host_slots], r13d
    mov [rsp + WsConfig.n_vram_slots], r14d
    mov rax, [g_ws_pool_a_va]
    mov [rsp + WsConfig.vram_arena_gpu], rax
    mov rax, [g_ws_meta_mem]
    mov [rsp + WsConfig.meta_mem], rax
    mov rax, [g_ws_meta_bytes]
    mov [rsp + WsConfig.meta_bytes], rax

    cmp dword [g_ws_mode], WS_MODE_RAM_TO_VRAM
    je .cfg_copy
    mov dword [rsp + WsConfig.use_uring], 1
    mov dword [rsp + WsConfig.num_files], Q4_N_LAYER
    lea rax, [g_ws_layer_fds]
    mov [rsp + WsConfig.file_fds], rax
    cmp dword [g_ws_opts + WsCliOpts.use_odirect], 0
    jle .cfg_copy
    mov dword [rsp + WsConfig.cfg_flags], (WS_CFG_ODIRECT | WS_CFG_ODIRECT_BOUNCE)

.cfg_copy:
    cmp dword [g_ws_mode], WS_MODE_SSD_TO_UNIFIED
    je .do_init
    lea rax, [g_ws_copy]
    mov [rsp + WsConfig.copy_ctx], rax
    lea rax, [ws_kfd_copy_submit]
    mov [rsp + WsConfig.copy_submit], rax
    lea rax, [ws_kfd_copy_done]
    mov [rsp + WsConfig.copy_done], rax
    lea rax, [ws_kfd_copy_flush]
    mov [rsp + WsConfig.copy_flush], rax

.do_init:
    lea rdi, [g_ws]
    mov rsi, rsp
    call ws_init
    test eax, eax
    js .err_ws

    ; Register all 10,240 expert records
    xor ebx, ebx
.reg_lp:
    cmp ebx, Q4_WS_N_RECS
    jae .reg_done
    mov rax, rbx
    shl rax, 6
    add rax, [ws_descs_tmp]
    lea rdi, [g_ws]
    mov esi, ebx
    mov rdx, rax
    call ws_set_rec
    test eax, eax
    js .err_ws
    lea rdi, [g_ws]
    mov esi, ebx
    mov edx, ebx
    shr edx, 8                      ; file_idx = layer (0..39)
    call ws_set_rec_file
    inc ebx
    jmp .reg_lp
.reg_done:

    ; Mode 1 (RAM -> VRAM): preload all 10,240 experts into Pool B RAM permanently
    cmp dword [g_ws_mode], WS_MODE_RAM_TO_VRAM
    jne .ws_ready

    xor ebx, ebx                    ; rec_id = 0..10239
.pl_rec:
    cmp ebx, Q4_WS_N_RECS
    jae .pl_close_fds
    mov eax, ebx
    shr eax, 8                      ; layer_idx
    lea rcx, [g_ws_layer_fds]
    mov ebp, [rcx + rax * 4]        ; fd

    mov r15, rbx
    shl r15, 6
    add r15, [ws_descs_tmp]         ; WsRecDesc*

    mov r14, rbx
    imul r14, r12
    add r14, [g_ws_pool_b_va]       ; slot_dst_cpu

    xor r13d, r13d                  ; seg = 0..2
.pl_seg:
    mov r8d, [r15 + WsRecDesc.seg_len + r13 * 4]
    test r8d, r8d
    jz .pl_seg_nx
    mov edi, ebp
    mov rsi, [ws_stage_buf]
    mov rdx, r8
    mov rcx, [r15 + WsRecDesc.seg_off + r13 * 8]
    call ws_pread_exact
    test eax, eax
    js .err_ws

    mov eax, [r15 + WsRecDesc.seg_dst_off + r13 * 4]
    lea rdi, [r14 + rax]
    mov rsi, [ws_stage_buf]
    mov ecx, [r15 + WsRecDesc.seg_len + r13 * 4]
    mov edx, ecx
    shr ecx, 3
    rep movsq
    mov ecx, edx
    and ecx, 7
    rep movsb
.pl_seg_nx:
    inc r13d
    cmp r13d, 3
    jb .pl_seg

    lea rdi, [g_ws]
    mov esi, ebx
    mov edx, ebx
    call ws_preload_host
    test eax, eax
    js .err_ws

    inc ebx
    jmp .pl_rec

.pl_close_fds:
    sfence
    xor ebx, ebx
.cl_lp:
    cmp ebx, Q4_N_LAYER
    jae .ws_ready
    lea rcx, [g_ws_layer_fds]
    mov edi, [rcx + rbx * 4]
    test edi, edi
    js .cl_nx
    mov eax, SYS_close
    syscall
    lea rcx, [g_ws_layer_fds]
    mov dword [rcx + rbx * 4], -1
.cl_nx:
    inc ebx
    jmp .cl_lp

.ws_ready:
    lea rdi, [g_ws]
    call ws_print_banner

    ; Free temporary descriptor and staging buffers
    mov rdi, [ws_descs_tmp]
    test rdi, rdi
    jz .no_free_descs
    mov rsi, (Q4_WS_N_RECS * WsRecDesc_size)
    mov eax, SYS_munmap
    syscall
    mov qword [ws_descs_tmp], 0
.no_free_descs:
    mov rdi, [ws_stage_buf]
    test rdi, rdi
    jz .done
    mov rsi, WS_STAGE_BYTES
    mov eax, SYS_munmap
    syscall
    mov qword [ws_stage_buf], 0

.done:
    add rsp, 168
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.err_alloc:
    mov rdi, 0x5134
    jmp loader_fatal
.err_ws:
    mov rdi, 0x5135
    jmp loader_fatal

; ============================================================================
; qwen4_stq_ws_init_copy(rdi = k_stream_copy_desc_va)
; Initializes dedicated KFD Queue #2 for Pool B -> Pool A H2D copies (Modes 1/2).
; ============================================================================
qwen4_stq_ws_init_copy:
    cmp dword [g_ws_active], 0
    je .ret
    cmp dword [g_ws_mode], WS_MODE_SSD_TO_UNIFIED
    je .ret
    sub rsp, 8
    mov rsi, rdi
    lea rdi, [g_ws_copy]
    mov edx, 2                      ; wgs_shift = 2 (4 WGs/job: avoids Queue #1 CU starvation)
    call ws_kfd_copy_init
    test eax, eax
    js .err
    mov dword [g_ws_copy_inited], 1
    add rsp, 8
.ret:
    ret
.err:
    mov rdi, 0x5136
    jmp loader_fatal

; Internal: ws_check_need_gl2() -> eax (1 if SSD or Queue #2 copy advanced since last GL2 inv)
ws_check_need_gl2:
    push rbx
    mov rbx, [g_ws + WsEngine.stats + WsStats.ssd_reads]
    cmp dword [g_ws_copy_inited], 0
    je .no_cp
    lea rdi, [g_ws_copy]
    call ws_kfd_copy_done
    add rbx, rax
.no_cp:
    xor eax, eax
    cmp rbx, [g_ws_last_io_seq]
    je .done
    mov [g_ws_last_io_seq], rbx
    mov eax, 1
.done:
    pop rbx
    ret

; ============================================================================
; qwen4_stq_ws_resolve_layer(edi = layer_idx, rsi = rec_ids_u32, edx = n_uniq, ecx = flags) -> eax
; Prefetches & waits for n_uniq experts via WsEngine, patches Q4ExpDesc[e].{g,u,d}_tr,
; and returns 1 if GL2 invalidation (bar=3) is required, else 0.
; ============================================================================
qwen4_stq_ws_resolve_layer:
    xor eax, eax
    test edx, edx
    jz .empty
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, (Q4_N_EXPERT * 8 + 8)  ; u64 vas[256] + align
    mov r12d, edi                   ; layer_idx
    mov r13, rsi                    ; rec_ids
    mov r14d, edx                   ; n_uniq
    mov r15d, ecx                   ; flags

    lea rdi, [g_ws]
    mov rsi, r13
    mov edx, r14d
    mov ecx, r15d
    call ws_prefetch_batch
    test eax, eax
    js .err_pf

    lea rdi, [g_ws]
    mov rsi, r13
    mov edx, r14d
    mov ecx, r15d
    mov r8, rsp                     ; vas[256]
    call ws_wait_batch
    test eax, eax
    js .err_wait

    ; Patch coherent GTT Q4ExpDesc[e].{g_tr, u_tr, d_tr} for each resolved expert
    imul rax, r12, Q4StqLayer_size
    mov rbx, [g_layers + rax + Q4StqLayer.exp_table_va]
    xor ecx, ecx
.patch_lp:
    cmp ecx, r14d
    jae .patch_done
    mov eax, [r13 + rcx * 4]
    and eax, 255                    ; expert id e in 0..255
    imul rdx, rax, Q4ExpDesc_size
    lea rdx, [rbx + rdx]
    mov r8, [rsp + rcx * 8]         ; base_va
    mov [rdx + Q4ExpDesc.g_tr], r8
    mov r9d, [rdx + Q4ExpDesc.g_n]
    mov r10d, [rdx + Q4ExpDesc.u_n]
    shl r9, 13                      ; g_n * 8192
    lea r11, [r8 + r9]
    mov [rdx + Q4ExpDesc.u_tr], r11
    shl r10, 13                     ; u_n * 8192
    add r11, r10
    mov [rdx + Q4ExpDesc.d_tr], r11
    inc ecx
    jmp .patch_lp
.patch_done:
    sfence
    call ws_check_need_gl2
    add rsp, (Q4_N_EXPERT * 8 + 8)
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
.empty:
    ret
.err_pf:
    mov rdi, 0x5137
    jmp loader_fatal
.err_wait:
    mov rdi, 0x5138
    jmp loader_fatal

; ============================================================================
; qwen4_stq_ws_unpin_layer(rdi = rec_ids_u32, esi = n_uniq)
; ============================================================================
qwen4_stq_ws_unpin_layer:
    test esi, esi
    jz .ret
    mov edx, esi
    mov rsi, rdi
    lea rdi, [g_ws]
    jmp ws_unpin_batch
.ret:
    ret

; ============================================================================
; qwen4_stq_ws_unpin_pending() - Releases deferred layer pins after GPU sync
; ============================================================================
qwen4_stq_ws_unpin_pending:
    mov edx, [g_ws_pend_n]
    test edx, edx
    jz .ret
    mov dword [g_ws_pend_n], 0
    lea rdi, [g_ws]
    lea rsi, [g_ws_pend_ids]
    jmp ws_unpin_batch
.ret:
    ret

; ============================================================================
; qwen4_stq_ws_defer_unpin(rdi = rec_ids_u32, esi = n_uniq)
; Saves active layer expert IDs to unpin at the next GPU sync boundary.
; ============================================================================
qwen4_stq_ws_defer_unpin:
    test esi, esi
    jz .ret
    cmp esi, Q4_N_EXPERT
    jbe .cnt_ok
    mov esi, Q4_N_EXPERT
.cnt_ok:
    mov [g_ws_pend_n], esi
    mov ecx, esi
    mov rsi, rdi
    lea rdi, [g_ws_pend_ids]
    rep movsd
.ret:
    ret

; ============================================================================
; qwen4_stq_ws_prefetch_all_layer(edi = layer_idx, esi = flags)
; Queues async SSD / Queue #2 H2D prefetch for all 256 experts of a layer.
; ============================================================================
qwen4_stq_ws_prefetch_all_layer:
    push rbx
    sub rsp, (Q4_N_EXPERT * 4)      ; 1024 B (16B aligned with 1 push)
    mov eax, edi
    shl eax, 8
    xor ecx, ecx
.fill:
    lea edx, [eax + ecx]
    mov [rsp + rcx * 4], edx
    inc ecx
    cmp ecx, Q4_N_EXPERT
    jb .fill
    lea rdi, [g_ws]
    mov rbx, rsp
    mov ecx, esi                    ; flags
    mov rsi, rbx
    mov edx, Q4_N_EXPERT
    call ws_prefetch_batch
    test eax, eax
    js .err
    add rsp, (Q4_N_EXPERT * 4)
    pop rbx
    ret
.err:
    mov rdi, 0x5139
    jmp loader_fatal

; ============================================================================
; qwen4_stq_ws_wait_all_layer(edi = layer_idx, esi = flags) -> eax (need_gl2)
; Waits for all 256 experts of a layer, patches Q4ExpDesc[0..255], returns need_gl2.
; ============================================================================
qwen4_stq_ws_wait_all_layer:
    push rbx
    push r12
    push r13
    sub rsp, (Q4_N_EXPERT * 4 + Q4_N_EXPERT * 8) ; 3072 B (16B aligned with 3 pushes)
    mov r12d, edi                   ; layer_idx
    mov r13d, esi                   ; flags
    mov eax, edi
    shl eax, 8
    xor ecx, ecx
.fill:
    lea edx, [eax + ecx]
    mov [rsp + rcx * 4], edx
    inc ecx
    cmp ecx, Q4_N_EXPERT
    jb .fill

    lea rdi, [g_ws]
    mov rsi, rsp
    mov edx, Q4_N_EXPERT
    mov ecx, r13d
    lea r8, [rsp + Q4_N_EXPERT * 4] ; vas[256]
    call ws_wait_batch
    test eax, eax
    js .err

    imul rax, r12, Q4StqLayer_size
    mov rbx, [g_layers + rax + Q4StqLayer.exp_table_va]
    lea rsi, [rsp + Q4_N_EXPERT * 4]
    xor ecx, ecx
.patch:
    imul rdx, rcx, Q4ExpDesc_size
    lea rdx, [rbx + rdx]
    mov r8, [rsi + rcx * 8]
    mov [rdx + Q4ExpDesc.g_tr], r8
    mov r9d, [rdx + Q4ExpDesc.g_n]
    mov r10d, [rdx + Q4ExpDesc.u_n]
    shl r9, 13
    lea r11, [r8 + r9]
    mov [rdx + Q4ExpDesc.u_tr], r11
    shl r10, 13
    add r11, r10
    mov [rdx + Q4ExpDesc.d_tr], r11
    inc ecx
    cmp ecx, Q4_N_EXPERT
    jb .patch
    sfence
    call ws_check_need_gl2

    add rsp, (Q4_N_EXPERT * 4 + Q4_N_EXPERT * 8)
    pop r13
    pop r12
    pop rbx
    ret
.err:
    mov rdi, 0x513A
    jmp loader_fatal

; ============================================================================
; qwen4_stq_ws_unpin_all_layer(edi = layer_idx)
; ============================================================================
qwen4_stq_ws_unpin_all_layer:
    sub rsp, (Q4_N_EXPERT * 4 + 8)  ; 1032 B (16B aligned)
    mov eax, edi
    shl eax, 8
    xor ecx, ecx
.fill:
    lea edx, [eax + ecx]
    mov [rsp + rcx * 4], edx
    inc ecx
    cmp ecx, Q4_N_EXPERT
    jb .fill
    lea rdi, [g_ws]
    mov rsi, rsp
    mov edx, Q4_N_EXPERT
    call ws_unpin_batch
    add rsp, (Q4_N_EXPERT * 4 + 8)
    ret

; ============================================================================
; qwen4_stq_ws_touch_hot_layer(edi = layer_idx, esi = n_pairs)
; Promotes the hottest resident experts (>= 1.5x mean frequency, max 64) of
; layer_idx from SLRU probationary -> protected using g_ws_host_ids[0..n_pairs-1].
; Must be called right after qwen4_stq_ws_unpin_all_layer (0 SSD / 0 H2D I/O).
; ============================================================================
qwen4_stq_ws_touch_hot_layer:
    test esi, esi
    jz .th_empty
    push rbx
    push r12
    push r13
    ; Stack: [0..511]=u16 cnt[256], [512..767]=u32 hot_ids[64] (768 B, 16B aligned w/ 3 pushes)
    sub rsp, 768
    mov r12d, edi                   ; layer_idx
    mov r13d, esi                   ; n_pairs

    ; Zero cnt[256]
    mov rdi, rsp
    xor eax, eax
    mov ecx, 64
    rep stosq

    ; Histogram g_ws_host_ids[0..n_pairs-1]
    mov r8, [g_ws_host_ids]
    xor ecx, ecx
.th_hist:
    cmp ecx, r13d
    jae .th_thresh
    mov eax, [r8 + rcx * 4]
    cmp eax, Q4_N_EXPERT
    jae .th_h_nx
    inc word [rsp + rax * 2]
.th_h_nx:
    inc ecx
    jmp .th_hist

.th_thresh:
    ; thresh = max(2, (n_pairs * 3) >> 9)  (~1.5x mean count across 256 experts)
    lea ebx, [r13d + r13d * 2]
    shr ebx, 9
    cmp ebx, 2
    jae .th_col
    mov ebx, 2

.th_col:
    mov r9d, r12d
    shl r9d, 8
    mov r10d, [g_ws_hot_cap]
    xor ecx, ecx                    ; e = 0..255
    xor edx, edx                    ; n_hot = 0
.th_col_lp:
    cmp ecx, Q4_N_EXPERT
    jae .th_fire
    cmp edx, r10d
    jae .th_fire
    movzx eax, word [rsp + rcx * 2]
    cmp eax, ebx
    jb .th_c_nx
    lea eax, [r9d + ecx]
    mov [rsp + 512 + rdx * 4], eax
    inc edx
.th_c_nx:
    inc ecx
    jmp .th_col_lp

.th_fire:
    test edx, edx
    jz .th_done
    mov ebx, edx                    ; save n_hot
    lea rdi, [g_ws]
    lea rsi, [rsp + 512]
    mov edx, ebx
    mov ecx, (WS_FLAG_ALLOW_DIRECT_GTT | WS_FLAG_NO_PROMOTE)
    call ws_prefetch_batch
    test eax, eax
    js .th_done
    lea rdi, [g_ws]
    lea rsi, [rsp + 512]
    mov edx, ebx
    call ws_unpin_batch

.th_done:
    add rsp, 768
    pop r13
    pop r12
    pop rbx
.th_empty:
    ret

; ============================================================================
; qwen4_stq_ws_get_stats(rdi = WsStats* out)
; ============================================================================
qwen4_stq_ws_get_stats:
    mov rsi, rdi
    lea rdi, [g_ws]
    jmp ws_get_stats

; ============================================================================
; qwen4_stq_ws_fini()
; ============================================================================
qwen4_stq_ws_fini:
    cmp dword [g_ws_active], 0
    je .ret
    push rbx
    call qwen4_stq_ws_unpin_pending
    lea rdi, [g_ws]
    call ws_destroy
    cmp dword [g_ws_copy_inited], 0
    je .no_copy
    lea rdi, [g_ws_copy]
    call ws_kfd_copy_fini
    mov dword [g_ws_copy_inited], 0
.no_copy:
    xor ebx, ebx
.cl_fds:
    cmp ebx, Q4_N_LAYER
    jae .free_meta
    lea rcx, [g_ws_layer_fds]
    mov edi, [rcx + rbx * 4]
    test edi, edi
    js .cl_nx
    mov eax, SYS_close
    syscall
    lea rcx, [g_ws_layer_fds]
    mov dword [rcx + rbx * 4], -1
.cl_nx:
    inc ebx
    jmp .cl_fds
.free_meta:
    mov rdi, [g_ws_meta_mem]
    test rdi, rdi
    jz .done
    mov rsi, [g_ws_meta_bytes]
    mov eax, SYS_munmap
    syscall
    mov qword [g_ws_meta_mem], 0
.done:
    mov dword [g_ws_active], 0
    pop rbx
.ret:
    ret

; ============================================================================
; Phase 4 Callback: cb_ngram_shard(rdi = StTensor*, rsi = ctx)
; Indexes shard_<id>.weight -> ple_shard_fd[id], ple_shard_off[id].
; ============================================================================
cb_ngram_shard:
    push rbx
    mov rbx, rdi
    mov rdi, [rbx + StTensor.name_ptr]
    mov rsi, [rbx + StTensor.name_len]
    lea rdx, [s_pfx_ngram_sh]
    call mem_find_cstr
    test rax, rax
    jz .ret
    mov rdx, [rbx + StTensor.name_ptr]
    add rdx, [rbx + StTensor.name_len]
    sub rdx, rax
    mov rdi, rax
    mov rsi, rdx
    call slice_parse_u32_dot
    test eax, eax
    js .ret
    cmp eax, MAX_PLE_SHARDS
    jae .ret
    mov edx, [cur_ple_fd]
    lea rcx, [ple_shard_fd]
    mov [rcx + rax * 4], edx
    mov rdx, [rbx + StTensor.file_off]
    lea rcx, [ple_shard_off]
    mov [rcx + rax * 8], rdx
    mov rdx, [rbx + StTensor.shape + 0]
    mov [ple_rows_per_shard], rdx
    inc dword [ple_n_shards_found]
.ret:
    pop rbx
    ret

; load_ngram_shards(rdi = model_dir)
load_ngram_shards:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov dword [ple_n_files], 0
    mov dword [ple_n_shards_found], 0
    xor r12d, r12d                  ; file idx 0..31
.lp:
    cmp r12d, MAX_PLE_FILES
    jae .done
    mov rdi, rbx
    lea rsi, [s_ngram_pfx]
    mov edx, r12d
    mov ecx, 5                      ; ngram-00000.safetensors
    call build_indexed_path
    mov rsi, rax
    mov edi, AT_FDCWD
    mov edx, O_RDONLY
    xor r10d, r10d
    mov eax, SYS_openat
    syscall
    test rax, rax
    js .done
    mov r13, rax                    ; fd
    mov [cur_ple_fd], r13d
    mov eax, [ple_n_files]
    lea rdx, [ple_fds]
    mov [rdx + rax * 4], r13d
    inc dword [ple_n_files]

    ; Read 8-byte header len + header JSON via pread64
    mov edi, r13d
    lea rsi, [hdr_small_buf]
    mov edx, 8
    xor r10d, r10d
    mov eax, SYS_pread64
    syscall
    cmp rax, 8
    jne .err
    mov rdx, [hdr_small_buf]        ; hdr_len
    cmp rdx, 65536
    ja .err
    push rdx
    mov edi, r13d
    lea rsi, [hdr_small_buf]
    mov r10d, 8
    mov eax, SYS_pread64
    syscall
    pop rsi                         ; hdr_len
    cmp rax, rsi
    jne .err

    lea rdi, [hdr_small_buf]
    xor edx, edx                    ; data_base_ptr = 0 (fd-only)
    lea rcx, [rsi + 8]              ; file_data_off = 8 + hdr_len
    lea r8, [cb_ngram_shard]
    xor r9d, r9d
    call parse_st_header_buf
    test eax, eax
    jnz .err

    inc r12d
    jmp .lp
.done:
    cmp dword [ple_n_shards_found], MAX_PLE_SHARDS
    jne .err
    call ple_cache_uring_init
    pop r13
    pop r12
    pop rbx
    ret
.err:
    mov rdi, 0x5120
    jmp loader_fatal

; ============================================================================
; Internal: ple_cache_uring_init()
; Allocates 65K-row direct-mapped BF16 RowCache, 256 KiB batch scratch, and
; sets up a 256-entry io_uring (with transparent pread64 fallback on failure).
; ============================================================================
ple_cache_uring_init:
    push rbx
    push r12
    push r13
    sub rsp, 128                    ; struct io_uring_params (120 bytes)
    mov dword [ple_uring_fd], -1

    ; 1. Allocate RowCache: keys u64[65536] (512 KiB) + vals bf16[65536][128] (16 MiB)
    xor edi, edi
    mov rsi, (PLE_CACHE_ROWS * 8 + PLE_CACHE_ROWS * 256)
    mov edx, PROT_READ | PROT_WRITE
    mov r10d, MAP_PRIVATE | MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, SYS_mmap
    syscall
    cmp rax, -4095
    jae .err_alloc
    mov [ple_cache_keys], rax
    lea rdx, [rax + PLE_CACHE_ROWS * 8]
    mov [ple_cache_vals], rdx

    ; Fill cache keys with empty sentinel (-1)
    mov rdi, rax
    mov rax, -1
    mov ecx, PLE_CACHE_ROWS
    rep stosq

    ; 2. Allocate 256 KiB batch buffer
    xor edi, edi
    mov rsi, PLE_BATCH_BUF_SZ
    mov edx, PROT_READ | PROT_WRITE
    mov r10d, MAP_PRIVATE | MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, SYS_mmap
    syscall
    cmp rax, -4095
    jae .err_alloc
    mov [ple_batch_buf], rax

    ; 3. Best-effort io_uring_setup(256)
    mov rdi, rsp
    xor eax, eax
    mov ecx, 16
    rep stosq

    mov eax, SYS_io_uring_setup
    mov edi, PLE_URING_ENTRIES
    mov rsi, rsp
    syscall
    test rax, rax
    js .no_uring
    mov r12d, eax
    mov [ple_uring_fd], r12d

    ; sring_sz = sq_off.array + sq_entries * 4
    mov eax, [rsp + 0x40]
    mov ecx, [rsp + 0x00]
    shl rcx, 2
    add rax, rcx
    mov r13, rax

    ; cring_sz = cq_off.cqes + cq_entries * 16
    mov eax, [rsp + 0x64]
    mov ecx, [rsp + 0x04]
    shl rcx, 4
    add rax, rcx
    test dword [rsp + 0x14], 1      ; IORING_FEAT_SINGLE_MMAP
    jz .dual_sz
    cmp rax, r13
    cmova r13, rax
.dual_sz:
    mov eax, SYS_mmap
    xor edi, edi
    mov rsi, r13
    mov edx, PROT_READ | PROT_WRITE
    mov r10d, MAP_SHARED | MAP_POPULATE
    mov r8d, r12d
    mov r9, IORING_OFF_SQ_RING
    syscall
    cmp rax, -4095
    jae .fail_uring
    mov [ple_uring_sq_ring], rax
    mov rcx, rax

    mov eax, [rsp + 0x28]
    lea rdx, [rcx + rax]
    mov [ple_uring_sq_head], rdx
    mov eax, [rsp + 0x2C]
    lea rdx, [rcx + rax]
    mov [ple_uring_sq_tail], rdx
    mov eax, [rsp + 0x30]
    mov edx, [rcx + rax]
    mov [ple_uring_sq_mask], edx
    mov eax, [rsp + 0x40]
    lea rdx, [rcx + rax]
    mov [ple_uring_sq_array], rdx

    test dword [rsp + 0x14], 1
    jnz .cq_shared
    mov eax, [rsp + 0x64]
    mov r8d, [rsp + 0x04]
    shl r8, 4
    add rax, r8
    mov rsi, rax
    mov eax, SYS_mmap
    xor edi, edi
    mov edx, PROT_READ | PROT_WRITE
    mov r10d, MAP_SHARED | MAP_POPULATE
    mov r8d, r12d
    mov r9, IORING_OFF_CQ_RING
    syscall
    cmp rax, -4095
    jae .fail_uring
    mov [ple_uring_cq_ring], rax
    mov rcx, rax
    jmp .cq_ptrs
.cq_shared:
    mov qword [ple_uring_cq_ring], 0
    mov rcx, [ple_uring_sq_ring]
.cq_ptrs:
    mov eax, [rsp + 0x50]
    lea rdx, [rcx + rax]
    mov [ple_uring_cq_head], rdx
    mov eax, [rsp + 0x54]
    lea rdx, [rcx + rax]
    mov [ple_uring_cq_tail], rdx
    mov eax, [rsp + 0x58]
    mov edx, [rcx + rax]
    mov [ple_uring_cq_mask], edx
    mov eax, [rsp + 0x64]
    lea rdx, [rcx + rax]
    mov [ple_uring_cqes], rdx

    mov esi, [rsp + 0x00]
    shl rsi, 6
    mov eax, SYS_mmap
    xor edi, edi
    mov edx, PROT_READ | PROT_WRITE
    mov r10d, MAP_SHARED | MAP_POPULATE
    mov r8d, r12d
    mov r9, IORING_OFF_SQES
    syscall
    cmp rax, -4095
    jae .fail_uring
    mov [ple_uring_sqes], rax
    jmp .done_init

.fail_uring:
    mov edi, [ple_uring_fd]
    mov eax, SYS_close
    syscall
    mov dword [ple_uring_fd], -1
.no_uring:
.done_init:
    add rsp, 128
    pop r13
    pop r12
    pop rbx
    ret
.err_alloc:
    mov rdi, 0x5122
    jmp loader_fatal

; ============================================================================
; qwen4_stq_load_model(rdi = model_dir) -> eax (0 ok)
; ============================================================================
qwen4_stq_load_model:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi                    ; model_dir

    lea rdi, [m_load_start]
    call kfd_print_str
    mov rdi, r12
    call kfd_print_str
    lea rdi, [m_nl]
    call kfd_print_str

    ; 0. Parse config.json
    mov rdi, r12
    call parse_config_json

    ; 1. Load & convert model-trunk.safetensors (kept mapped for embed_tokens)
    mov rdi, r12
    lea rsi, [s_model_trunk]
    call build_path
    mov rdi, rax
    call mmap_ro
    test rax, rax
    jz .err_trunk
    mov r13, rax
    mov rsi, [r13]
    lea rdi, [r13 + 8]
    lea rdx, [r13 + 8 + rsi]
    lea rcx, [rsi + 8]
    lea r8, [cb_model_trunk]
    xor r9d, r9d
    call parse_st_header_buf
    test eax, eax
    jnz .err_trunk
    call finalize_model_trunk

    ; 2. Load trunk-stq.safetensors (and munmap after VRAM upload)
    mov rdi, r12
    lea rsi, [s_trunk_stq]
    call build_path
    mov rdi, rax
    call mmap_ro
    test rax, rax
    jz .err_stq
    mov r13, rax
    mov r14, rdx
    mov rsi, [r13]
    lea rdi, [r13 + 8]
    lea rdx, [r13 + 8 + rsi]
    lea rcx, [rsi + 8]
    lea r8, [cb_trunk_stq]
    xor r9d, r9d
    call parse_st_header_buf
    test eax, eax
    jnz .err_stq
    mov rdi, r13
    mov rsi, r14
    mov eax, SYS_munmap
    syscall

    ; 3. Load layer-0..39.safetensors (resident OR 3-mode WsEngine streaming)
    mov dword [g_ws_active], 0
    mov eax, [g_ws_opts + WsCliOpts.mode]
    test eax, eax
    jz .exp_lp_resident

    ; Activate streaming unless auto mode already fits all 10,240 experts (~9.375 GiB)
    mov [g_ws_mode], eax
    cmp dword [g_ws_explicit_mode], 0
    jne .ws_begin
    mov rcx, (10 * 1024 * 1024 * 1024)
    cmp eax, WS_MODE_SSD_TO_UNIFIED
    je .ws_chk_uni_fit
    cmp eax, WS_MODE_RAM_TO_VRAM
    je .ws_chk_m1_fit
    ; Mode 2: if VRAM fits all experts, stay resident; if RAM fits all experts, use Mode 1
    cmp [g_ws_opts + WsCliOpts.vram_bytes], rcx
    jae .exp_lp_resident
    cmp [g_ws_opts + WsCliOpts.ram_bytes], rcx
    jb .ws_begin
    mov dword [g_ws_mode], WS_MODE_RAM_TO_VRAM
    jmp .ws_begin
.ws_chk_m1_fit:
    cmp [g_ws_opts + WsCliOpts.vram_bytes], rcx
    jae .exp_lp_resident
    jmp .ws_begin
.ws_chk_uni_fit:
    cmp [g_ws_opts + WsCliOpts.ram_bytes], rcx
    jae .exp_lp_resident

.ws_begin:
    mov dword [g_ws_active], 1
    mov qword [g_ws_slot_bytes], 0
    mov qword [g_ws_total_exp_bytes], 0
    xor ecx, ecx
.ws_z_fds:
    lea rax, [g_ws_layer_fds]
    mov dword [rax + rcx * 4], -1
    inc ecx
    cmp ecx, Q4_N_LAYER
    jb .ws_z_fds

    ; Allocate coherent GTT buffer for 40 layers' Q4ExpDesc[256] tables and GPU->CPU ID readback
    mov rdi, WS_EXP_TABLES_BYTES
    mov rsi, KFD_ALLOC_GTT_COHERENT
    call kfd_alloc
    test rax, rax
    jz .err_stq
    mov [g_ws_exp_tables_va], rax

    mov rdi, WS_HOST_IDS_BYTES
    mov rsi, KFD_ALLOC_GTT_COHERENT
    call kfd_alloc
    test rax, rax
    jz .err_stq
    mov [g_ws_host_ids], rax

    ; Allocate temporary 2 MiB staging buffer + 640 KiB WsRecDesc array
    xor edi, edi
    mov rsi, WS_STAGE_BYTES
    mov edx, PROT_READ | PROT_WRITE
    mov r10d, MAP_PRIVATE | MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, SYS_mmap
    syscall
    cmp rax, -4095
    jae .err_stq
    mov [ws_stage_buf], rax

    xor edi, edi
    mov rsi, (Q4_WS_N_RECS * WsRecDesc_size)
    mov edx, PROT_READ | PROT_WRITE
    mov r10d, MAP_PRIVATE | MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, SYS_mmap
    syscall
    cmp rax, -4095
    jae .err_stq
    mov [ws_descs_tmp], rax

    xor r15d, r15d
.exp_lp_stream:
    cmp r15d, Q4_N_LAYER
    jae .ws_init_pools
    mov rdi, r12
    lea rsi, [s_layer_pfx]
    mov edx, r15d
    xor ecx, ecx
    call build_indexed_path
    mov rdi, rax
    mov esi, r15d
    call load_expert_shard_stream
    inc r15d
    jmp .exp_lp_stream

.ws_init_pools:
    call setup_ws_engine
    jmp .mtp_exp

.exp_lp_resident:
    xor r15d, r15d
.exp_lp:
    cmp r15d, Q4_N_LAYER
    jae .mtp_exp
    mov rdi, r12
    lea rsi, [s_layer_pfx]
    mov edx, r15d
    xor ecx, ecx                    ; no zero-pad: layer-0.safetensors
    call build_indexed_path
    mov rdi, rax
    mov esi, r15d
    call load_expert_shard
    inc r15d
    jmp .exp_lp

.mtp_exp:
    ; 4. Load mtp-0.safetensors if MTP present
    cmp dword [g_has_mtp], 0
    je .ple_sh
    mov rdi, r12
    lea rsi, [s_mtp_0]
    call build_path
    mov rdi, rax
    mov esi, 40
    call load_expert_shard

.ple_sh:
    ; 5. Open ngram-00000..00010.safetensors for pread PLE lookups
    cmp dword [g_has_ple], 0
    je .done_msg
    mov rdi, r12
    call load_ngram_shards

.done_msg:
    lea rdi, [m_load_vram]
    call kfd_print_str
    mov rdi, [g_vram_weights_bytes]
    shr rdi, 20                     ; MiB
    call print_u64_dec
    lea rdi, [m_load_mib]
    call kfd_print_str

    xor eax, eax
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.err_trunk:
    mov rdi, 0x5104
    jmp loader_fatal
.err_stq:
    mov rdi, 0x5105
    jmp loader_fatal

; ============================================================================
; qwen4_stq_embed_token(edi = tok_id, rsi = dst_f32_2048)
; Dequantizes 1 row of host MLX 8-bit affine embed_tokens (group_size=64).
; ============================================================================
qwen4_stq_embed_token:
    mov eax, edi
    cmp eax, Q4_N_VOCAB
    jb .in_range
    xor eax, eax
.in_range:
    cmp qword [emb_s_ptr], 0
    jne .mlx8
    ; Plain BF16 embed_tokens fallback
    shl rax, 12
    add rax, [emb_w_ptr]
    pxor xmm5, xmm5
    xor ecx, ecx
.bf_lp:
    movq xmm0, [rax + rcx * 2]
    movdqa xmm1, xmm5
    punpcklwd xmm1, xmm0
    movups [rsi + rcx * 4], xmm1
    add ecx, 4
    cmp ecx, Q4_N_EMBD
    jb .bf_lp
    ret
.mlx8:
    mov r8, rax
    shl r8, 11                      ; tok_id * 2048 (u8 bytes)
    add r8, [emb_w_ptr]
    mov r9, rax
    shl r9, 6                       ; tok_id * 32 * 2 = tok_id * 64 (scales/biases)
    mov r10, [emb_s_ptr]
    add r10, r9
    mov r11, [emb_b_ptr]
    add r11, r9

    xor ecx, ecx                    ; g = 0..31
    mov edx, [emb_s_dtype]
.grp_lp:
    cmp ecx, 32
    jae .done
    movzx eax, word [r10 + rcx * 2]
    movzx edi, word [r11 + rcx * 2]
    cmp edx, DTYPE_F16
    je .sb_f16
    shl eax, 16
    shl edi, 16
    movd xmm6, eax
    movd xmm7, edi
    jmp .sb_ok
.sb_f16:
    vmovd xmm6, eax
    vcvtph2ps xmm6, xmm6
    vmovd xmm7, edi
    vcvtph2ps xmm7, xmm7
.sb_ok:
    shufps xmm6, xmm6, 0
    shufps xmm7, xmm7, 0
    pxor xmm5, xmm5
    mov rax, rcx
    shl rax, 6                      ; g * 64
    push rcx
    xor ecx, ecx
.e_lp:
    movd xmm0, [r8 + rax]           ; 4 u8 bytes
    punpcklbw xmm0, xmm5            ; 4 u16
    punpcklwd xmm0, xmm5            ; 4 u32
    cvtdq2ps xmm0, xmm0             ; 4 f32
    mulps xmm0, xmm6
    addps xmm0, xmm7
    movups [rsi + rax * 4], xmm0    ; 16-byte coalesced store
    add rax, 4
    add ecx, 4
    cmp ecx, 64
    jb .e_lp
    pop rcx
    inc ecx
    jmp .grp_lp
.done:
    ret

; ============================================================================
; Internal: ple_pread256_exact(edi = fd, rsi = buf, rdx = file_off)
; ============================================================================
ple_pread256_exact:
    push rbx
    push r12
    push r13
    push r14
    mov ebx, edi
    mov r12, rsi
    mov r13d, 256
    mov r14, rdx
.lp:
    test r13d, r13d
    jz .ok
    mov edi, ebx
    mov rsi, r12
    mov edx, r13d
    mov r10, r14
    mov eax, SYS_pread64
    syscall
    cmp rax, 0
    jg .adv
    cmp rax, -EINTR
    je .lp
    mov rdi, 0x5121
    jmp loader_fatal
.adv:
    add r12, rax
    add r14, rax
    sub r13d, eax
    jmp .lp
.ok:
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal: ple_cvt_bf16_f32(rdi = dst_f32_512, rsi = src_bf16_256)
; Converts 128 BF16 elements (256B) to 128 F32 elements (512B).
; ============================================================================
ple_cvt_bf16_f32:
    pxor xmm5, xmm5
    xor ecx, ecx
.lp:
    movq xmm0, [rsi + rcx * 2]
    movdqa xmm1, xmm5
    punpcklwd xmm1, xmm0
    movups [rdi + rcx * 4], xmm1
    add ecx, 4
    cmp ecx, 128
    jb .lp
    ret

; ============================================================================
; Internal: ple_uring_push_read(edi = fd, rsi = buf, rdx = off, rcx = udata)
; Enqueues one 256-byte IORING_OP_READ SQE.
; ============================================================================
ple_uring_push_read:
    mov r9, [ple_uring_sq_tail]
    mov eax, [r9]
    mov r10d, eax
    and r10d, [ple_uring_sq_mask]
    mov r11, [ple_uring_sq_array]
    mov [r11 + r10 * 4], r10d
    mov r11, r10
    shl r11, 6
    add r11, [ple_uring_sqes]
    mov qword [r11 + 0x00], 0
    mov qword [r11 + 0x08], 0
    mov qword [r11 + 0x10], 0
    mov qword [r11 + 0x18], 0
    mov qword [r11 + 0x20], 0
    mov qword [r11 + 0x28], 0
    mov qword [r11 + 0x30], 0
    mov qword [r11 + 0x38], 0
    mov byte [r11 + 0x00], IORING_OP_READ
    mov [r11 + 0x04], edi           ; fd
    mov [r11 + 0x08], rdx           ; off
    mov [r11 + 0x10], rsi           ; addr
    mov dword [r11 + 0x18], 256     ; len
    mov [r11 + 0x20], rcx           ; user_data
    sfence
    inc eax
    mov [r9], eax
    ret

; ============================================================================
; Internal: ple_flush_wave(edi = n_wave, esi = wave_start, edx = wave_end)
; Submits up to 256 unique 256B PLE reads in one io_uring_enter (or pread64),
; populates RowCache, and converts into every matching miss in [wave_start..wave_end).
; ============================================================================
ple_flush_wave:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 24
    mov [rsp + 0], edi              ; n_wave
    mov [rsp + 4], esi              ; wave_start
    mov [rsp + 8], edx              ; wave_end
    mov r12, [ple_batch_buf]

    cmp dword [ple_uring_fd], 0
    jl .fallback_pread

    ; Enqueue n_wave SQEs
    xor r13d, r13d
.sq_lp:
    cmp r13d, [rsp + 0]
    jae .sq_submit
    mov edi, [r12 + PLE_OFF_UNIQ_FD + r13 * 4]
    mov rsi, r13
    shl rsi, 8
    lea rsi, [r12 + PLE_OFF_RAW_IO + rsi]
    mov rdx, [r12 + PLE_OFF_UNIQ_OFF + r13 * 8]
    mov rcx, r13
    call ple_uring_push_read
    inc r13d
    jmp .sq_lp

.sq_submit:
    mov r13d, [rsp + 0]             ; total_sqes
    mov r14d, r13d                  ; to_submit
    xor r15d, r15d                  ; reaped
.enter_lp:
    mov edx, r13d
    sub edx, r15d                   ; min_complete
    jz .scatter_all
    mov eax, SYS_io_uring_enter
    mov edi, [ple_uring_fd]
    mov esi, r14d
    mov r10d, IORING_ENTER_GETEVENTS
    xor r8d, r8d
    xor r9d, r9d
    syscall
    cmp rax, -EINTR
    je .enter_lp
    test rax, rax
    js .fallback_pread
    xor r14d, r14d

    mov r8, [ple_uring_cq_head]
    mov r9, [ple_uring_cq_tail]
    mov ecx, [r8]
    mov edx, [r9]
    lfence
.cqe_lp:
    cmp ecx, edx
    je .cqe_done
    mov eax, ecx
    and eax, [ple_uring_cq_mask]
    shl rax, 4
    add rax, [ple_uring_cqes]
    mov r10, [rax + 0x00]           ; k
    mov r11d, [rax + 0x08]          ; res
    cmp r11d, 256
    je .cqe_nx
    ; Short read or error: complete via pread64
    push rcx
    push rdx
    push r8
    push r9
    mov edi, [r12 + PLE_OFF_UNIQ_FD + r10 * 4]
    mov rsi, r10
    shl rsi, 8
    lea rsi, [r12 + PLE_OFF_RAW_IO + rsi]
    mov rdx, [r12 + PLE_OFF_UNIQ_OFF + r10 * 8]
    call ple_pread256_exact
    pop r9
    pop r8
    pop rdx
    pop rcx
.cqe_nx:
    inc ecx
    inc r15d
    jmp .cqe_lp
.cqe_done:
    sfence
    mov [r8], ecx
    jmp .enter_lp

.fallback_pread:
    xor r13d, r13d
.fb_lp:
    cmp r13d, [rsp + 0]
    jae .scatter_all
    mov edi, [r12 + PLE_OFF_UNIQ_FD + r13 * 4]
    mov rsi, r13
    shl rsi, 8
    lea rsi, [r12 + PLE_OFF_RAW_IO + rsi]
    mov rdx, [r12 + PLE_OFF_UNIQ_OFF + r13 * 8]
    call ple_pread256_exact
    inc r13d
    jmp .fb_lp

.scatter_all:
    xor r13d, r13d                  ; k = 0..n_wave-1
.sc_k:
    cmp r13d, [rsp + 0]
    jae .done
    mov r14, [r12 + PLE_OFF_UNIQ_ROW + r13 * 8]  ; row_id
    mov r15, [r12 + PLE_OFF_UNIQ_SLOT + r13 * 8] ; slot
    mov rbp, r13
    shl rbp, 8
    lea rbp, [r12 + PLE_OFF_RAW_IO + rbp]        ; raw 256B BF16

    ; Populate RowCache slot (256B copy + key commit)
    mov rdi, r15
    shl rdi, 8
    add rdi, [ple_cache_vals]
    mov rsi, rbp
    mov ecx, 32
    rep movsq
    mov rax, [ple_cache_keys]
    mov [rax + r15 * 8], r14

    ; Convert raw BF16 -> every matching miss in [wave_start..wave_end)
    mov r8d, [rsp + 4]
    mov r9d, [rsp + 8]
.sc_j:
    cmp r8d, r9d
    jae .sc_k_nx
    mov eax, [r12 + PLE_OFF_MISS_IDX + r8 * 4]
    cmp [r12 + PLE_OFF_ROW_ID + rax * 8], r14
    jne .sc_j_nx
    mov rdi, [r12 + PLE_OFF_OUT_PTR + rax * 8]
    mov rsi, rbp
    call ple_cvt_bf16_f32
.sc_j_nx:
    inc r8d
    jmp .sc_j
.sc_k_nx:
    inc r13d
    jmp .sc_k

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
; qwen4_stq_ple_lookup_batch(rdi = tok_hist_u32, esi = pos0, edx = n_toks,
;                            rcx = dst_f32, r8d = row_stride_bytes)
; Batched RowCache + QD=256 io_uring PLE lookup for 1..512 tokens.
; ============================================================================
qwen4_stq_ple_lookup_batch:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 48
    ; [rsp+0]=tok_hist, [rsp+8]=dst_f32, [rsp+16]=pos0, [rsp+20]=n_toks,
    ; [rsp+24]=row_stride, [rsp+28]=t_idx, [rsp+32]=n_req, [rsp+36]=n_miss
    mov [rsp + 0], rdi
    mov [rsp + 8], rcx
    mov [rsp + 16], esi
    mov [rsp + 20], edx
    mov [rsp + 24], r8d
    mov dword [rsp + 28], 0
    mov dword [rsp + 32], 0
    mov dword [rsp + 36], 0
    mov rbx, [ple_batch_buf]

.tok_lp:
    mov eax, [rsp + 28]
    cmp eax, [rsp + 20]
    jae .drain_misses
    mov esi, [rsp + 16]
    add esi, eax                    ; pos = pos0 + t
    mov rdi, [rsp + 0]              ; tok_hist

    mov r8d, [rdi + rsi * 4]        ; tok[pos]
    mov r9d, Q4_PLE_EOS_ID
    mov r10d, Q4_PLE_EOS_ID
    test esi, esi
    jz .ctx_ready
    mov eax, [rdi + rsi * 4 - 4]
    cmp eax, Q4_PLE_EOS_ID
    je .ctx_ready
    mov r9d, eax
    cmp esi, 1
    jbe .ctx_ready
    mov eax, [rdi + rsi * 4 - 8]
    cmp eax, Q4_PLE_EOS_ID
    je .ctx_ready
    mov r10d, eax
.ctx_ready:
    mov eax, r8d
    imul rax, [ple_mult + 0]
    mov edx, r9d
    imul rdx, [ple_mult + 8]
    xor rax, rdx
    mov r13, rax                    ; 2-gram hash (heads 0..7)
    mov edx, r10d
    imul rdx, [ple_mult + 16]
    xor rax, rdx
    mov r14, rax                    ; 3-gram hash (heads 8..15)

    ; Row base output pointer -> r12
    mov eax, [rsp + 28]
    imul eax, [rsp + 24]
    mov r12, [rsp + 8]
    add r12, rax

    xor r15d, r15d                  ; h = 0..15
.h_lp:
    mov rax, r13
    cmp r15d, 8
    jb .use_m2
    mov rax, r14
.use_m2:
    xor edx, edx
    div qword [ple_voc + r15 * 8]
    add rdx, [ple_off + r15 * 8]    ; rdx = global row_id

    ; Direct-mapped RowCache probe
    mov rax, 0x9E3779B97F4A7C15
    imul rax, rdx
    shr rax, 32
    and eax, PLE_CACHE_MASK
    mov r10, [ple_cache_keys]
    cmp [r10 + rax * 8], rdx
    jne .h_miss
    ; Cache hit: convert cached 256B BF16 -> 512B F32 directly into r12
    shl rax, 8
    add rax, [ple_cache_vals]
    mov rdi, r12
    mov rsi, rax
    call ple_cvt_bf16_f32
    jmp .h_nx

.h_miss:
    mov r11d, [rsp + 32]            ; req_i
    mov [rbx + PLE_OFF_ROW_ID + r11 * 8], rdx
    mov [rbx + PLE_OFF_OUT_PTR + r11 * 8], r12
    mov eax, [rsp + 36]             ; miss_i
    mov [rbx + PLE_OFF_MISS_IDX + rax * 4], r11d
    inc dword [rsp + 32]
    inc dword [rsp + 36]

.h_nx:
    add r12, 512
    inc r15d
    cmp r15d, 16
    jb .h_lp

    inc dword [rsp + 28]
    jmp .tok_lp

    ; Pass 2: drain misses in deduplicated waves of up to 256 unique rows
.drain_misses:
    xor r13d, r13d                  ; wave_start = 0
    mov r14d, [rsp + 36]            ; n_miss
.wave_outer:
    cmp r13d, r14d
    jae .ret
    mov r15d, r13d                  ; pos = wave_start
    xor ebp, ebp                    ; n_wave = 0
.wave_collect:
    cmp r15d, r14d
    jae .wave_flush
    mov eax, [rbx + PLE_OFF_MISS_IDX + r15 * 4]
    mov rdx, [rbx + PLE_OFF_ROW_ID + rax * 8]

    ; Re-check RowCache (earlier wave may have filled it)
    mov r8, 0x9E3779B97F4A7C15
    imul r8, rdx
    shr r8, 32
    and r8d, PLE_CACHE_MASK
    mov r9, [ple_cache_keys]
    cmp [r9 + r8 * 8], rdx
    jne .chk_dup
    mov rdi, [rbx + PLE_OFF_OUT_PTR + rax * 8]
    mov rsi, r8
    shl rsi, 8
    add rsi, [ple_cache_vals]
    mov qword [rbx + PLE_OFF_ROW_ID + rax * 8], -1
    call ple_cvt_bf16_f32
    inc r15d
    jmp .wave_collect

.chk_dup:
    xor ecx, ecx
.dup_lp:
    cmp ecx, ebp
    jae .add_uniq
    cmp [rbx + PLE_OFF_UNIQ_ROW + rcx * 8], rdx
    je .dup_hit
    inc ecx
    jmp .dup_lp
.dup_hit:
    inc r15d
    jmp .wave_collect

.add_uniq:
    cmp ebp, PLE_WAVE_MAX
    jae .wave_flush
    mov [rbx + PLE_OFF_UNIQ_ROW + rbp * 8], rdx
    mov [rbx + PLE_OFF_UNIQ_SLOT + rbp * 8], r8
    ; Compute shard_idx, fd, file_off
    mov rax, rdx
    xor edx, edx
    div qword [ple_rows_per_shard]
    shl rdx, 8
    lea rcx, [ple_shard_fd]
    mov r9d, [rcx + rax * 4]
    mov [rbx + PLE_OFF_UNIQ_FD + rbp * 4], r9d
    lea rcx, [ple_shard_off]
    add rdx, [rcx + rax * 8]
    mov [rbx + PLE_OFF_UNIQ_OFF + rbp * 8], rdx
    inc ebp
    inc r15d
    jmp .wave_collect

.wave_flush:
    test ebp, ebp
    jz .wave_adv
    mov edi, ebp
    mov esi, r13d
    mov edx, r15d
    call ple_flush_wave
.wave_adv:
    mov r13d, r15d
    jmp .wave_outer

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
; qwen4_stq_ple_lookup(rdi = tok_hist_u32, esi = pos, rdx = dst_f32_2048)
; Single-token wrapper around qwen4_stq_ple_lookup_batch.
; ============================================================================
qwen4_stq_ple_lookup:
    mov rcx, rdx
    mov edx, 1
    mov r8d, 8192
    jmp qwen4_stq_ple_lookup_batch
