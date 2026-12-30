; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/safetensors_m5.asm — Zero-Libc Direct 6-Shard Safetensors Loader
;
; Loads Kusuriya 3.25bpw EXL3-INT8 (39.96 GiB, 6 safetensors shards) directly
; with zero disk repacking / duplication and uploads TP=1 or TP=2 (+ EP=2)
; sharded weights into GPU VRAM via kfd_mgpu_alloc_vram / kfd_mgpu_upload.
;
; Exports:
;   m5_load_model(rdi=model_dir, esi=tp, rdx=weight_vram_budget) -> 0 on success
;   m5_embed_token(edi=token_id, rsi=f32_out[3072])
;   g_m5_layers[M5_MAX_TP][M5_N_TOTAL_LAYERS]   (M5LayerGPU structs)
;   g_m5_globals[M5_MAX_TP]                     (M5GlobalGPU structs)
;   g_m5_tp                                     (u32: 1 or 2)
;   g_m5_layer_flags[45]                        (u8)
; ============================================================================
bits 64
default rel

%include "kfd_consts.inc"
%include "m5_consts.inc"

extern kfd_mgpu_alloc_vram
extern kfd_mgpu_alloc_gtt
extern kfd_mgpu_alloc_shared
extern kfd_mgpu_alloc_shared_wb
extern kfd_mgpu_upload
extern kfd_mgpu_enqueue_sys
extern kfd_mgpu_kick_all
extern kfd_mgpu_sync
extern kfd_mgpu_sync_all
extern k_vram_copy
extern kfd_print_str
extern kfd_print_hex64
extern m5_probe_config
extern m5_stq_load_model

%ifndef SYS_pread64
%define SYS_pread64     17
%endif
%ifndef SYS_madvise
%define SYS_madvise     28
%endif
%ifndef SYS_clone
%define SYS_clone       56
%endif
%define MADV_SEQUENTIAL 2
%define M5_CLONE_FLAGS  0x10F00     ; CLONE_VM|FS|FILES|SIGHAND|THREAD
%define M5_N_WORKERS    1           ; 1 worker + 1 main = 2 threads for pread on WB USERPTR
%define M5_MAX_TASKS    1024
%define M5_GTT_RANK_BYTES  (4 << 20)
%define M5_GTT_SLOT_BYTES  (8 << 20)
%define M5_GTT_KA_OFF      (16 << 20)

%ifndef SYS_fstat
%define SYS_fstat       5
%endif
%ifndef MAP_PRIVATE
%define MAP_PRIVATE     2
%endif
%ifndef MAP_ANONYMOUS
%define MAP_ANONYMOUS   0x20
%endif

%define ST_DTYPE_UNK    0
%define ST_DTYPE_BF16   1
%define ST_DTYPE_F32    2
%define ST_DTYPE_F16    3
%define ST_DTYPE_I8     4
%define ST_DTYPE_I16    5
%define ST_DTYPE_U32    6
%define ST_DTYPE_U16    7
%define ST_DTYPE_I32    8

%define M5_STAGE_BYTES  (16 << 20)  ; 16 MiB host staging buffer for slicing/upload

; Host pointer record (16 bytes)
struc HRec
    .ptr:   resq 1
    .len:   resd 1
    .dtype: resd 1
endstruc

; Host EXL3 record (3 x HRec = 48 bytes)
struc HExl3
    .tr:    resb HRec_size
    .suh:   resb HRec_size
    .svh:   resb HRec_size
endstruc

; Per-layer host tensor table (non-expert)
struc HLayer
    .attn_norm:         resb HRec_size
    .attn_read:         resb HRec_size
    .attn_write:        resb HRec_size
    .attn_ret:          resb HRec_size
    .ffn_norm:          resb HRec_size
    .ffn_read:          resb HRec_size
    .ffn_write:         resb HRec_size
    .ffn_ret:           resb HRec_size
    .wq:                resb HExl3_size
    .wk:                resb HExl3_size
    .wv:                resb HExl3_size
    .wo:                resb HExl3_size
    .wo_gate:           resb HExl3_size
    .w_decay:           resb HRec_size
    .w_beta:            resb HRec_size
    .q_conv1d:          resb HRec_size
    .k_conv1d:          resb HRec_size
    .v_conv1d:          resb HRec_size
    .decay_a_log:       resb HRec_size
    .decay_dt_bias:     resb HRec_size
    .o_norm:            resb HRec_size
    .idx_q_norm_w:      resb HRec_size
    .idx_q_norm_b:      resb HRec_size
    .idx_wq_b:          resb HRec_size
    .idx_wk:            resb HRec_size
    .idx_k_norm_w:      resb HRec_size
    .idx_k_norm_b:      resb HRec_size
    .idx_weights_proj:  resb HRec_size
    .ffn_w1:            resb HExl3_size
    .ffn_w2:            resb HExl3_size
    .sc_read:           resb HRec_size
    .sc_pre_norm:       resb HRec_size
    .gate_w:            resb HRec_size
    .router_biases:     resb HRec_size
    .down_proj:         resb HRec_size
    .latent_norm:       resb HRec_size
    .up_proj:           resb HRec_size
endstruc

section .rodata

; 6 Kusuriya 3.25bpw shard filenames
shard_0: db '/model-00001-of-00006.int8_w32.safetensors',0
shard_1: db '/model-00002-of-00006.safetensors',0
shard_2: db '/model-00003-of-00006.safetensors',0
shard_3: db '/model-00004-of-00006.safetensors',0
shard_4: db '/model-00005-of-00006.safetensors',0
shard_5: db '/model-00006-of-00006.int8_w32.safetensors',0
align 8
shard_names: dq shard_0, shard_1, shard_2, shard_3, shard_4, shard_5

; Exact checkpoint-index (0..71) -> grouped layer index (0..43), -1 if unused
ckpt_to_layer:
    db  0,  1,  2,  3,  4,  5, -1,  6, -1,  7, -1,  8
    db  9, -1, 10, -1, 11, -1, 12, -1, 13, 14, -1, 15
    db -1, 16, -1, 17, -1, 18, 19, -1, 20, -1, 21, -1
    db 22, -1, 23, 24, -1, 25, -1, 26, -1, 27, -1, 28
    db 29, -1, 30, -1, 31, -1, 32, -1, 33, 34, -1, 35
    db -1, 36, -1, 37, 38, -1, 39, -1, 40, 41, 42, 43

; Grouped layer (0..44) -> flags (M5_HAS_*, Nano static default)
global ro_m5_layer_flags
ro_m5_layer_flags:
    db M5_HAS_GDP, M5_HAS_DENSE, M5_HAS_GDP, M5_HAS_DENSE, M5_HAS_GDP
    db (M5_HAS_DSA | M5_HAS_MOE), (M5_HAS_GDP | M5_HAS_MOE), (M5_HAS_GDP | M5_HAS_MOE), M5_HAS_GDP
    db (M5_HAS_DSA | M5_HAS_MOE), (M5_HAS_GDP | M5_HAS_MOE), (M5_HAS_GDP | M5_HAS_MOE), (M5_HAS_GDP | M5_HAS_MOE), M5_HAS_GDP
    db (M5_HAS_DSA | M5_HAS_MOE), (M5_HAS_GDP | M5_HAS_MOE), (M5_HAS_GDP | M5_HAS_MOE), (M5_HAS_GDP | M5_HAS_MOE), M5_HAS_GDP
    db (M5_HAS_DSA | M5_HAS_MOE), (M5_HAS_GDP | M5_HAS_MOE), (M5_HAS_GDP | M5_HAS_MOE), (M5_HAS_GDP | M5_HAS_MOE), M5_HAS_GDP
    db (M5_HAS_DSA | M5_HAS_MOE), (M5_HAS_GDP | M5_HAS_MOE), (M5_HAS_GDP | M5_HAS_MOE), (M5_HAS_GDP | M5_HAS_MOE), M5_HAS_GDP
    db (M5_HAS_DSA | M5_HAS_MOE), (M5_HAS_GDP | M5_HAS_MOE), (M5_HAS_GDP | M5_HAS_MOE), (M5_HAS_GDP | M5_HAS_MOE), M5_HAS_GDP
    db (M5_HAS_DSA | M5_HAS_MOE), (M5_HAS_GDP | M5_HAS_MOE), (M5_HAS_GDP | M5_HAS_MOE), M5_HAS_GDP
    db (M5_HAS_DSA | M5_HAS_MOE), (M5_HAS_GDP | M5_HAS_MOE), M5_HAS_GDP, M5_HAS_DENSE, M5_HAS_GDP, M5_HAS_DENSE
    db (M5_HAS_DSA | M5_HAS_MOE | M5_IS_MTP)

; Grouped layer (0..44) -> MoE slot index (0..28) or -1
layer_to_moe:
    db -1, -1, -1, -1, -1,  0,  1,  2, -1,  3,  4,  5,  6, -1
    db  7,  8,  9, 10, -1, 11, 12, 13, 14, -1, 15, 16, 17, 18, -1
    db 19, 20, 21, 22, -1, 23, 24, 25, -1, 26, 27, -1, -1, -1, -1, 28

; Grouped layer (0..44) -> GDP index (0..31) or -1
layer_to_gdp:
    db  0, -1,  1, -1,  2, -1,  3,  4,  5, -1,  6,  7,  8,  9
    db -1, 10, 11, 12, 13, -1, 14, 15, 16, 17, -1, 18, 19, 20, 21
    db -1, 22, 23, 24, 25, -1, 26, 27, 28, -1, 29, 30, -1, 31, -1, -1

; Grouped layer (0..44) -> DSA index (0..8) or -1
layer_to_dsa:
    db -1, -1, -1, -1, -1,  0, -1, -1, -1,  1, -1, -1, -1, -1
    db  2, -1, -1, -1, -1,  3, -1, -1, -1, -1,  4, -1, -1, -1, -1
    db  5, -1, -1, -1, -1,  6, -1, -1, -1,  7, -1, -1, -1, -1, -1,  8

; Tensor suffix string table for layer matching: {dq str_ptr, dd field_offset, dd len}
%macro SUF 2
    dq %%s
    dd %2
    dd (%%e - %%s)
section .rodata
%%s: db %1
%%e:
section .rodata
%endmacro

; Put strings cleanly first, then descriptor table
s_g_tok_i8:     db 'tok_embeddings.int8_w32'
s_g_tok_sc:     db 'tok_embeddings.int8_w32_scales'
s_g_wread:      db 'wide_residual_readout.read_logit'
s_g_norm:       db 'norm.weight'
s_g_out_i8:     db 'output.int8_w32'
s_g_out_sc:     db 'output.int8_w32_scales'
s_g_mtp_ne:     db 'mtp_norm_e.weight'
s_g_mtp_nh:     db 'mtp_norm_h.weight'
s_g_mtp_n:      db 'mtp_norm.weight'
s_g_mtp_tr:     db 'mtp_linear.trellis'
s_g_mtp_suh:    db 'mtp_linear.suh'
s_g_mtp_svh:    db 'mtp_linear.svh'
s_g_mtp_mul1:   db 'mtp_linear.mul1'

s_l_anorm:      db 'attention_norm.weight'
s_l_aread:      db 'attention_connection.reader.read_logit'
s_l_awrite:     db 'attention_connection.writer.write_logit'
s_l_aret:       db 'attention_connection.writer.discount.retention_logit'
s_l_fnorm:      db 'ffn_norm.weight'
s_l_fread:      db 'ffn_connection.reader.read_logit'
s_l_fwrite:     db 'ffn_connection.writer.write_logit'
s_l_fret:       db 'ffn_connection.writer.discount.retention_logit'
s_l_wq_tr:      db 'attention.wq.trellis'
s_l_wq_suh:     db 'attention.wq.suh'
s_l_wq_svh:     db 'attention.wq.svh'
s_l_wk_tr:      db 'attention.wk.trellis'
s_l_wk_suh:     db 'attention.wk.suh'
s_l_wk_svh:     db 'attention.wk.svh'
s_l_wv_tr:      db 'attention.wv.trellis'
s_l_wv_suh:     db 'attention.wv.suh'
s_l_wv_svh:     db 'attention.wv.svh'
s_l_wo_tr:      db 'attention.wo.trellis'
s_l_wo_suh:     db 'attention.wo.suh'
s_l_wo_svh:     db 'attention.wo.svh'
s_l_wg_tr:      db 'attention.wo_gate.trellis'
s_l_wg_suh:     db 'attention.wo_gate.suh'
s_l_wg_svh:     db 'attention.wo_gate.svh'
s_l_wdec:       db 'attention.w_decay.weight'
s_l_wbet:       db 'attention.w_beta.weight'
s_l_qc:         db 'attention.q_conv1d.weight'
s_l_kc:         db 'attention.k_conv1d.weight'
s_l_vc:         db 'attention.v_conv1d.weight'
s_l_alog:       db 'attention.decay.A_log'
s_l_dtb:        db 'attention.decay.dt_bias'
s_l_onorm:      db 'attention.o_norm.weight'
s_l_iqnw:       db 'attention.indexer.q_input_norm.weight'
s_l_iqnb:       db 'attention.indexer.q_input_norm.bias'
s_l_iwqb:       db 'attention.indexer.wq_b.weight'
s_l_iwk:        db 'attention.indexer.wk.weight'
s_l_iknw:       db 'attention.indexer.k_norm.weight'
s_l_iknb:       db 'attention.indexer.k_norm.bias'
s_l_iwp:        db 'attention.indexer.weights_proj.weight'
s_l_dw1_tr:     db 'ffn.ffn.w1.trellis'
s_l_dw1_suh:    db 'ffn.ffn.w1.suh'
s_l_dw1_svh:    db 'ffn.ffn.w1.svh'
s_l_dw2_tr:     db 'ffn.ffn.w2.trellis'
s_l_dw2_suh:    db 'ffn.ffn.w2.suh'
s_l_dw2_svh:    db 'ffn.ffn.w2.svh'
s_l_sw1_tr:     db 'shared_experts.w1.trellis'
s_l_sw1_suh:    db 'shared_experts.w1.suh'
s_l_sw1_svh:    db 'shared_experts.w1.svh'
s_l_sw2_tr:     db 'shared_experts.w2.trellis'
s_l_sw2_suh:    db 'shared_experts.w2.suh'
s_l_sw2_svh:    db 'shared_experts.w2.svh'
s_l_scrd:       db 'shortcut_moe_reader.read_logit'
s_l_scpn:       db 'shortcut_moe_pre_norm.weight'
s_l_gate:       db 'gate.weight'
s_l_rbias:      db 'router_biases'
s_l_dproj:      db 'routed_expert_down_proj.weight'
s_l_lnorm:      db 'routed_expert_norm.weight'
s_l_uproj:      db 'routed_expert_up_proj.weight'

align 8
%macro LTBL 3
    dq %1
    dd %2
    dd %3
%endmacro

expert_tensor_bytes:
    dd M5_EXP_W1_TR_STRIDE, M5_EXP_W1_SUH_BYTES, M5_EXP_W1_SVH_BYTES
    dd M5_EXP_W2_TR_STRIDE, M5_EXP_W2_SUH_BYTES, M5_EXP_W2_SVH_BYTES

layer_suffix_tbl:
    LTBL s_l_anorm,  21, HLayer.attn_norm
    LTBL s_l_aread,  38, HLayer.attn_read
    LTBL s_l_awrite, 39, HLayer.attn_write
    LTBL s_l_aret,   52, HLayer.attn_ret
    LTBL s_l_fnorm,  15, HLayer.ffn_norm
    LTBL s_l_fread,  32, HLayer.ffn_read
    LTBL s_l_fwrite, 33, HLayer.ffn_write
    LTBL s_l_fret,   46, HLayer.ffn_ret
    LTBL s_l_wq_tr,  20, HLayer.wq + HExl3.tr
    LTBL s_l_wq_suh, 16, HLayer.wq + HExl3.suh
    LTBL s_l_wq_svh, 16, HLayer.wq + HExl3.svh
    LTBL s_l_wk_tr,  20, HLayer.wk + HExl3.tr
    LTBL s_l_wk_suh, 16, HLayer.wk + HExl3.suh
    LTBL s_l_wk_svh, 16, HLayer.wk + HExl3.svh
    LTBL s_l_wv_tr,  20, HLayer.wv + HExl3.tr
    LTBL s_l_wv_suh, 16, HLayer.wv + HExl3.suh
    LTBL s_l_wv_svh, 16, HLayer.wv + HExl3.svh
    LTBL s_l_wo_tr,  20, HLayer.wo + HExl3.tr
    LTBL s_l_wo_suh, 16, HLayer.wo + HExl3.suh
    LTBL s_l_wo_svh, 16, HLayer.wo + HExl3.svh
    LTBL s_l_wg_tr,  25, HLayer.wo_gate + HExl3.tr
    LTBL s_l_wg_suh, 21, HLayer.wo_gate + HExl3.suh
    LTBL s_l_wg_svh, 21, HLayer.wo_gate + HExl3.svh
    LTBL s_l_wdec,   24, HLayer.w_decay
    LTBL s_l_wbet,   23, HLayer.w_beta
    LTBL s_l_qc,     25, HLayer.q_conv1d
    LTBL s_l_kc,     25, HLayer.k_conv1d
    LTBL s_l_vc,     25, HLayer.v_conv1d
    LTBL s_l_alog,   21, HLayer.decay_a_log
    LTBL s_l_dtb,    23, HLayer.decay_dt_bias
    LTBL s_l_onorm,  23, HLayer.o_norm
    LTBL s_l_iqnw,   37, HLayer.idx_q_norm_w
    LTBL s_l_iqnb,   35, HLayer.idx_q_norm_b
    LTBL s_l_iwqb,   29, HLayer.idx_wq_b
    LTBL s_l_iwk,    27, HLayer.idx_wk
    LTBL s_l_iknw,   31, HLayer.idx_k_norm_w
    LTBL s_l_iknb,   29, HLayer.idx_k_norm_b
    LTBL s_l_iwp,    37, HLayer.idx_weights_proj
    LTBL s_l_dw1_tr, 18, HLayer.ffn_w1 + HExl3.tr
    LTBL s_l_dw1_suh,14, HLayer.ffn_w1 + HExl3.suh
    LTBL s_l_dw1_svh,14, HLayer.ffn_w1 + HExl3.svh
    LTBL s_l_dw2_tr, 18, HLayer.ffn_w2 + HExl3.tr
    LTBL s_l_dw2_suh,14, HLayer.ffn_w2 + HExl3.suh
    LTBL s_l_dw2_svh,14, HLayer.ffn_w2 + HExl3.svh
    LTBL s_l_sw1_tr, 25, HLayer.ffn_w1 + HExl3.tr
    LTBL s_l_sw1_suh,21, HLayer.ffn_w1 + HExl3.suh
    LTBL s_l_sw1_svh,21, HLayer.ffn_w1 + HExl3.svh
    LTBL s_l_sw2_tr, 25, HLayer.ffn_w2 + HExl3.tr
    LTBL s_l_sw2_suh,21, HLayer.ffn_w2 + HExl3.suh
    LTBL s_l_sw2_svh,21, HLayer.ffn_w2 + HExl3.svh
    LTBL s_l_scrd,   30, HLayer.sc_read
    LTBL s_l_scpn,   28, HLayer.sc_pre_norm
    LTBL s_l_gate,   11, HLayer.gate_w
    LTBL s_l_rbias,  13, HLayer.router_biases
    LTBL s_l_dproj,  30, HLayer.down_proj
    LTBL s_l_lnorm,  25, HLayer.latent_norm
    LTBL s_l_uproj,  28, HLayer.up_proj
    dq 0, 0

m_parsing:  db 'M5-EXL3: indexing 6 safetensors shards (120,656 tensors)...',10,0
m_upload:   db 'M5-EXL3: uploading sharded weights to GPU VRAM...',10,0
m_ready:    db 'M5-EXL3: weight load complete!',10,0
m_fatal:    db 'M5-EXL3 FATAL loader error=0x',0
m_nl:       db 10,0
m_lb_p:     db '[m5] load_bd_ms: parse=',0
m_lb_t:     db ' trunk=',0
m_lb_mc:    db ' moe_copy=',0
m_lb_md:    db ' moe_dma=',0
m_moe_pl1:  db '[m5] moe_placement: vram_layers=',0
m_moe_pl2:  db ' gtt_layers=',0

section .bss
align 16
global g_m5_layers
global g_m5_globals
global g_m5_tp
global g_m5_cfg
global g_m5_layer_flags
global g_m5_tok_i8_host
global g_m5_tok_sc_host
global g_ws_no_stream
global g_ws_vram_gb_opt
global g_ws_ram_gb_opt
global g_ws_mode_opt
global g_ws_odirect_opt
global g_ws_active
global g_ws_pool_a_slots
global g_ws_pool_a_va
global g_ws_pool_b_va
global g_ws_ptr_table

g_m5_tp:            resd 1
g_ws_no_stream:     resd 1
g_ws_vram_gb_opt:   resd 1
g_ws_ram_gb_opt:    resd 1
g_ws_mode_opt:      resd 1
g_ws_odirect_opt:   resd 1
g_ws_active:        resd 1
g_ws_pool_a_slots:  resd 1
g_ws_pool_a_va:     resq 1
g_ws_pool_b_va:     resq 1
g_ws_ptr_table:     resq 1
g_m5_cfg:           resb M5Config_size
g_m5_layer_flags:   resb M5_MAX_TOTAL_LAYERS
g_m5_layers:        resb M5_MAX_TP * M5_MAX_TOTAL_LAYERS * M5LayerGPU_size
g_m5_globals:       resb M5_MAX_TP * M5GlobalGPU_size
g_m5_tok_i8_host:   resq 1
g_m5_tok_sc_host:   resq 1

; Host parsed tables
h_tok_i8:           resb HRec_size
h_tok_sc:           resb HRec_size
h_wread:            resb HRec_size
h_norm:             resb HRec_size
h_out_i8:           resb HRec_size
h_out_sc:           resb HRec_size
h_mtp_ne:           resb HRec_size
h_mtp_nh:           resb HRec_size
h_mtp_n:            resb HRec_size
h_mtp_lin:          resb HExl3_size
h_layers:           resb M5_N_TOTAL_LAYERS * HLayer_size

; Expert host pointers: [29 moe_layers][512 experts][6 slots: w1_tr,w1_suh,w1_svh,w2_tr,w2_suh,w2_svh]
h_exp_ptrs:         resq (M5_N_MOE_TOTAL * M5_N_EXPERTS * 6)

shard_bases:        resq 6
shard_sizes:        resq 6
shard_fds:          resd 6
stage_buf:          resq 1
path_buf:           resb 1024
stat_buf:           resb 144

; Current upload rank scratch
cur_rank:           resd 1
g_moe_vram_cnt:     resd 1
g_moe_gtt_cnt:      resd 1
                    resd 1
g_weight_vram_bgt:  resq 1
cur_rank_vram_used: resq 1
cur_vram_ptr:       resq 1
cur_vram_end:       resq 1
gtt_up_buf:         resq 1
gtt_ping:           resd 1
gtt_inflight:       resd 1
ld_ts:              resq 2
ld_t_parse_ns:      resq 1
ld_t_moe_copy_ns:   resq 1
ld_t_moe_dma_ns:    resq 1
ld_t_total_up_ns:   resq 1
ld_num_buf:         resb 32

; 8-thread AVX2 non-temporal copy pool state
alignb 64
g_pool_epoch:       resd 1
g_pool_mode:        resd 1
g_pool_done:        resd 1
g_task_cnt:         resd 1
alignb 64
g_tasks:            resq (M5_MAX_TASKS * 3)  ; {dst, src, bytes}
alignb 16
g_worker_stacks:    resb (M5_N_WORKERS * 16384)

section .text
global m5_load_model
global m5_embed_token

ld_get_ns:
    push rdi
    push rsi
    push rcx
    push r11
    mov edi,CLOCK_MONOTONIC
    lea rsi,[ld_ts]
    mov eax,SYS_clock_gettime
    syscall
    mov rax,[ld_ts]
    imul rax,rax,1000000000
    add rax,[ld_ts+8]
    pop r11
    pop rcx
    pop rsi
    pop rdi
    ret

ld_print_u64:
    push rbx
    lea rsi,[ld_num_buf+30]
    mov byte [rsi+1],0
    mov rax,rdi
    mov rbx,10
    test rax,rax
    jnz .lp
    mov byte [rsi],'0'
    mov rdi,rsi
    call kfd_print_str
    pop rbx
    ret
.lp:
    xor edx,edx
    div rbx
    add dl,'0'
    mov [rsi],dl
    dec rsi
    test rax,rax
    jnz .lp
    lea rdi,[rsi+1]
    call kfd_print_str
    pop rbx
    ret

m5_fatal:
    push rdi
    lea rdi,[m_fatal]
    call kfd_print_str
    pop rdi
    call kfd_print_hex64
    lea rdi,[m_nl]
    call kfd_print_str
    mov edi,1
    mov eax,231
    syscall

; ----------------------------------------------------------------------------
; mmap_ro(rdi=path, esi=shard_idx) -> rax=base, rdx=size (keeps fd in shard_fds[esi])
; ----------------------------------------------------------------------------
mmap_ro:
    push r12
    push r13
    push r14
    mov r14d,esi
    mov rsi,rdi
    mov edi,AT_FDCWD
    mov edx,O_RDONLY
    xor r10d,r10d
    mov eax,SYS_openat
    syscall
    test rax,rax
    js .err
    mov r12,rax
    lea rax,[shard_fds]
    mov [rax+r14*4],r12d
    mov edi,r12d
    lea rsi,[stat_buf]
    mov eax,SYS_fstat
    syscall
    test rax,rax
    js .err
    mov r13,[stat_buf+48]
    xor edi,edi
    mov rsi,r13
    mov edx,PROT_READ
    mov r10d,MAP_PRIVATE
    mov r8d,r12d
    xor r9d,r9d
    mov eax,SYS_mmap
    syscall
    test rax,rax
    js .err
    mov rdx,r13
    pop r14
    pop r13
    pop r12
    ret
.err:
    mov rdi,rax
    jmp m5_fatal

; ----------------------------------------------------------------------------
; parse_uint(rsi=ptr, rcx=end) -> rax=val, rsi=after digits, edx=n_digits (0 if none)
; ----------------------------------------------------------------------------
parse_uint:
    xor eax,eax
    xor edx,edx
.lp:
    cmp rsi,rcx
    jae .done
    movzx r8d,byte [rsi]
    sub r8d,'0'
    cmp r8d,9
    ja .done
    imul rax,rax,10
    add rax,r8
    inc rsi
    inc edx
    jmp .lp
.done:
    ret

; ----------------------------------------------------------------------------
; mem_eq(rdi=a, rsi=b, rcx=len) -> ZF=1 if equal
; ----------------------------------------------------------------------------
mem_eq:
    push rdi
    push rsi
    push rcx
    repe cmpsb
    pop rcx
    pop rsi
    pop rdi
    ret

; ----------------------------------------------------------------------------
; register_tensor(rdi=name, esi=name_len, rdx=data_ptr, ecx=byte_len, r8d=dtype)
; ----------------------------------------------------------------------------
register_tensor:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    mov r12,rdi             ; name
    mov r13d,esi            ; name_len
    mov r14,rdx             ; data_ptr
    mov r15d,ecx            ; byte_len
    mov ebx,r8d             ; dtype

    ; Check "layers." (len >= 7)
    cmp r13d,7
    jb .check_global
    cmp dword [r12],'laye'
    jne .check_mtp_layer
    cmp word [r12+4],'rs'
    jne .check_mtp_layer
    cmp byte [r12+6],'.'
    jne .check_mtp_layer

    ; Parse ckpt_idx
    lea rsi,[r12+7]
    lea rcx,[r12+r13]
    call parse_uint
    test edx,edx
    jz .ret
    cmp rax,72
    jae .ret
    cmp rsi,rcx
    jae .ret
    cmp byte [rsi],'.'
    jne .ret
    inc rsi
    lea r9,[ckpt_to_layer]
    movsx ebp,byte [r9+rax] ; ebp = grouped layer 0..43
    test ebp,ebp
    js .ret
    jmp .dispatch_layer

.check_mtp_layer:
    cmp r13d,13
    jb .check_global
    lea r9,[.p_mtpl]
    mov rdi,r12
    mov rsi,r9
    mov ecx,13
    call mem_eq
    jne .check_global
    mov ebp,M5_MTP_LAYER_IDX
    lea rsi,[r12+13]
    lea rcx,[r12+r13]
    jmp .dispatch_layer
.p_mtpl: db 'mtp_layers.0.'

.dispatch_layer:
    ; rsi = suffix, rcx = end, ebp = layer_idx (0..44)
    mov rdx,rcx
    sub rdx,rsi             ; rdx = suf_len
    ; Check "experts." prefix (len >= 8)
    cmp rdx,8
    jb .layer_non_exp
    cmp dword [rsi],'expe'
    jne .layer_non_exp
    cmp dword [rsi+4],'rts.'
    jne .layer_non_exp

    ; Expert tensor: experts.<eid>.w<1|2>.<trellis|suh|svh|mul1>
    add rsi,8
    call parse_uint
    test edx,edx
    jz .ret
    cmp rax,M5_N_EXPERTS
    jae .ret
    mov r9,rax              ; r9 = expert_id (0..511)
    cmp rsi,rcx
    jae .ret
    cmp byte [rsi],'.'
    jne .ret
    inc rsi
    ; expect 'w', '1' or '2', '.'
    lea rax,[rsi+3]
    cmp rax,rcx
    ja .ret
    cmp byte [rsi],'w'
    jne .ret
    movzx eax,byte [rsi+1]
    sub eax,'1'
    cmp eax,1
    ja .ret
    cmp byte [rsi+2],'.'
    jne .ret
    add rsi,3
    imul eax,eax,3          ; 0 for w1, 3 for w2
    mov rdx,rcx
    sub rdx,rsi
    cmp rdx,7
    je .exp_tr
    cmp rdx,3
    je .exp_s
    cmp rdx,4
    je .exp_m1
    jmp .ret
.exp_tr:
    cmp dword [rsi],'trel'
    jne .ret
    cmp dword [rsi+3],'llis'
    jne .ret
    ; The same packed words may be stored as 16-bit or 32-bit integers.
    cmp ebx,ST_DTYPE_I16
    je .exp_store
    cmp ebx,ST_DTYPE_U16
    je .exp_store
    cmp ebx,ST_DTYPE_I32
    je .exp_store
    cmp ebx,ST_DTYPE_U32
    jne .bad_tensor
    jmp .exp_store
.exp_s:
    cmp byte [rsi+2],'h'
    jne .ret
    cmp word [rsi],'su'
    je .exp_suh
    cmp word [rsi],'sv'
    jne .ret
    add eax,2
    jmp .exp_scale
.exp_suh:
    add eax,1
.exp_scale:
    cmp ebx,ST_DTYPE_F16
    jne .bad_tensor
    jmp .exp_store
.exp_m1:
    ; Verify mul1 == 0x00DCD12D
    cmp dword [rsi],'mul1'
    jne .ret
    cmp r15d,4
    jb .bad_tensor
    cmp dword [r14],M5_EXL3_MUL24
    je .ret
    mov edi,0xBAD00001
    jmp m5_fatal
.exp_store:
    lea r8,[layer_to_moe]
    movsx r8d,byte [r8+rbp]
    test r8d,r8d
    js .ret
    lea r10,[expert_tensor_bytes]
    cmp r15d,[r10+rax*4]
    jne .bad_tensor
    imul r8,r8,M5_N_EXPERTS
    add r8,r9
    imul r8,r8,6
    add r8,rax
    lea r10,[h_exp_ptrs]
    mov [r10+r8*8],r14
    jmp .ret
.bad_tensor:
    mov edi,0xBAD0000A
    jmp m5_fatal

.layer_non_exp:
    ; Match rsi (len rdx) against layer_suffix_tbl
    lea r10,[layer_suffix_tbl]
.lt_lp:
    mov rdi,[r10]
    test rdi,rdi
    jz .ret
    mov ecx,[r10+8]
    cmp rdx,rcx
    jne .lt_next
    call mem_eq
    je .lt_hit
.lt_next:
    add r10,16
    jmp .lt_lp
.lt_hit:
    mov eax,[r10+12]        ; field offset inside HLayer
    imul r9,rbp,HLayer_size
    lea r11,[h_layers]
    add r11,r9
    add r11,rax
    mov [r11+HRec.ptr],r14
    mov [r11+HRec.len],r15d
    mov [r11+HRec.dtype],ebx
    jmp .ret

.check_global:
    %macro CHK_G 3
        cmp r13d,%2
        jne %%no
        lea rsi,[%1]
        mov rdi,r12
        mov ecx,%2
        call mem_eq
        jne %%no
        lea r11,[%3]
        mov [r11+HRec.ptr],r14
        mov [r11+HRec.len],r15d
        mov [r11+HRec.dtype],ebx
        jmp .ret
    %%no:
    %endmacro
    CHK_G s_g_tok_i8,  23, h_tok_i8
    CHK_G s_g_tok_sc,  30, h_tok_sc
    CHK_G s_g_wread,   32, h_wread
    CHK_G s_g_norm,    11, h_norm
    CHK_G s_g_out_i8,  15, h_out_i8
    CHK_G s_g_out_sc,  22, h_out_sc
    CHK_G s_g_mtp_ne,  17, h_mtp_ne
    CHK_G s_g_mtp_nh,  17, h_mtp_nh
    CHK_G s_g_mtp_n,   15, h_mtp_n
    CHK_G s_g_mtp_tr,  18, h_mtp_lin + HExl3.tr
    CHK_G s_g_mtp_suh, 14, h_mtp_lin + HExl3.suh
    CHK_G s_g_mtp_svh, 14, h_mtp_lin + HExl3.svh

.ret:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ----------------------------------------------------------------------------
; parse_safetensors_shard(rdi=base, rsi=file_size)
; Walks the JSON header and calls register_tensor for every tensor.
; ----------------------------------------------------------------------------
parse_safetensors_shard:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp,8               ; [rsp] = data_bytes; keeps 16B stack alignment

    cmp rsi,8
    jb .bad_st
    mov r12,rdi             ; base
    mov r13,[r12]           ; hdr_len
    lea rax,[rsi-8]
    cmp r13,rax
    ja .bad_st
    sub rax,r13
    mov [rsp],rax           ; data_bytes = file_size - 8 - hdr_len
    lea r14,[r12+8]         ; cursor (start of JSON)
    lea r15,[r14+r13]       ; hdr_end == data_base

    ; Skip leading '{'
.skip_open:
    cmp r14,r15
    jae .done
    mov al,[r14]
    inc r14
    cmp al,'{'
    jne .skip_open

.entry_lp:
    ; Skip whitespace and commas
.sw1:
    cmp r14,r15
    jae .done
    mov al,[r14]
    cmp al,'}'
    je .done
    cmp al,'"'
    je .got_key
    inc r14
    jmp .sw1

.got_key:
    inc r14                 ; past opening '"'
    mov rbx,r14             ; key_start
.key_scan:
    cmp r14,r15
    jae .done
    cmp byte [r14],'"'
    je .key_end
    inc r14
    jmp .key_scan
.key_end:
    mov rbp,r14
    sub rbp,rbx             ; rbp = key_len
    inc r14                 ; past '"'

    ; Find '{' of value object
.find_obj:
    cmp r14,r15
    jae .done
    mov al,[r14]
    inc r14
    cmp al,'{'
    jne .find_obj

    ; If key == "__metadata__" (len 12), skip balanced {...}
    cmp rbp,12
    jne .parse_tobj
    cmp dword [rbx],'__me'
    jne .parse_tobj
    mov ecx,1               ; brace depth
    xor edx,edx             ; in_str
.skip_meta:
    cmp r14,r15
    jae .done
    mov al,[r14]
    inc r14
    test edx,edx
    jnz .sm_str
    cmp al,'"'
    je .sm_enter
    cmp al,'{'
    je .sm_inc
    cmp al,'}'
    jne .skip_meta
    dec ecx
    jnz .skip_meta
    jmp .entry_lp
.sm_inc:
    inc ecx
    jmp .skip_meta
.sm_enter:
    mov edx,1
    jmp .skip_meta
.sm_str:
    cmp al,'\'
    jne .sm_q
    inc r14
    jmp .skip_meta
.sm_q:
    cmp al,'"'
    jne .skip_meta
    xor edx,edx
    jmp .skip_meta

.parse_tobj:
    ; Parse dtype + data_offsets inside {...} (nested only by [...] arrays)
    xor r8d,r8d             ; dtype
    xor r9,r9               ; off_start
    xor r10,r10             ; off_end
.tobj_lp:
    cmp r14,r15
    jae .done
    mov al,[r14]
    cmp al,'}'
    je .tobj_done
    cmp al,'"'
    jne .tobj_adv
    inc r14
    ; Check "dtype" or "data_offsets" (ensure 4 readable bytes remain)
    lea rax,[r14+4]
    cmp rax,r15
    ja .done
    cmp dword [r14],'dtyp'
    je .is_dtype
    cmp dword [r14],'data'
    je .is_offs
    ; Skip other field key
.sk_k:
    cmp r14,r15
    jae .done
    mov al,[r14]
    inc r14
    cmp al,'"'
    jne .sk_k
    jmp .tobj_lp
.tobj_adv:
    inc r14
    jmp .tobj_lp

.is_dtype:
    ; Advance to value opening '"'
    lea rax,[r14+6]
    cmp rax,r15
    ja .done
    add r14,6               ; past dtype"
.dt_q:
    cmp r14,r15
    jae .done
    mov al,[r14]
    inc r14
    cmp al,'"'
    jne .dt_q
    mov rsi,r14
.dt_end:
    cmp r14,r15
    jae .bad_st
    mov al,[r14]
    inc r14
    cmp al,'"'
    jne .dt_end
    mov rcx,r14
    sub rcx,rsi             ; includes closing quote
    xor r8d,r8d
    cmp rcx,3
    jne .dt_long
    cmp word [rsi],'I8'
    jne .tobj_lp
    mov r8d,ST_DTYPE_I8
    jmp .tobj_lp
.dt_long:
    cmp rcx,5
    jne .dt_three
    cmp dword [rsi],'BF16'
    jne .tobj_lp
    mov r8d,ST_DTYPE_BF16
    jmp .tobj_lp
.dt_three:
    cmp rcx,4
    jne .tobj_lp
    mov eax,[rsi]
%macro MATCH_DTYPE 2
    cmp eax,%1
    jne %%next
    mov r8d,%2
    jmp .tobj_lp
%%next:
%endmacro
    MATCH_DTYPE 'F32"',ST_DTYPE_F32
    MATCH_DTYPE 'F16"',ST_DTYPE_F16
    MATCH_DTYPE 'I16"',ST_DTYPE_I16
    MATCH_DTYPE 'U16"',ST_DTYPE_U16
    MATCH_DTYPE 'I32"',ST_DTYPE_I32
    MATCH_DTYPE 'U32"',ST_DTYPE_U32
    jmp .tobj_lp

.is_offs:
    lea rax,[r14+13]
    cmp rax,r15
    ja .done
    add r14,13              ; past data_offsets"
.of_br:
    cmp r14,r15
    jae .done
    mov al,[r14]
    inc r14
    cmp al,'['
    jne .of_br
    ; Skip whitespace, parse start
    mov rsi,r14
    mov rcx,r15
.of_ws1:
    cmp rsi,rcx
    jae .done
    cmp byte [rsi],' '
    jne .of_p1
    inc rsi
    jmp .of_ws1
.of_p1:
    push r8
    call parse_uint
    pop r8
    test edx,edx
    jz .bad_st
    mov r9,rax
    ; Skip comma/space
.of_cm:
    cmp rsi,rcx
    jae .done
    mov al,[rsi]
    cmp al,'0'
    jb .of_cm2
    cmp al,'9'
    jbe .of_p2
.of_cm2:
    inc rsi
    jmp .of_cm
.of_p2:
    push r8
    push r9
    call parse_uint
    pop r9
    pop r8
    test edx,edx
    jz .bad_st
    mov r10,rax
    mov r14,rsi
    jmp .tobj_lp

.tobj_done:
    inc r14                 ; past '}'
    ; Validate 0 <= off_start <= off_end <= data_bytes and len <= 0xFFFFFFFF
    cmp r9,r10
    ja .bad_st
    cmp r10,[rsp]
    ja .bad_st
    mov rcx,r10
    sub rcx,r9
    mov rax,0xFFFFFFFF
    cmp rcx,rax
    ja .bad_st
    ; Call register_tensor(rbx, ebp, r15+r9, r10-r9, r8d)
    mov rdi,rbx
    mov esi,ebp
    lea rdx,[r15+r9]
    call register_tensor
    jmp .entry_lp

.bad_st:
    mov edi,0xBAD0000A
    jmp m5_fatal

.done:
    add rsp,8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ----------------------------------------------------------------------------
; VRAM bump allocator + uploader helpers for current rank (cur_rank)
; vram_alloc_upload(rdi=host_src, rsi=bytes) -> rax=gpu_va
; ----------------------------------------------------------------------------
vram_alloc_aligned:
    ; rdi = bytes -> rax = gpu_va (64B aligned from cur_vram_ptr)
    mov rax,[cur_vram_ptr]
    add rdi,63
    and rdi,~63
    lea rdx,[rax+rdi]
    cmp rdx,[cur_vram_end]
    jbe .ok
    mov edi,0xBAD00002
    jmp m5_fatal
.ok:
    mov [cur_vram_ptr],rdx
    ret

; ----------------------------------------------------------------------------
; fast_copy_nt(rdi=dst, rsi=src, rcx=bytes)
; Zero-fault SYS_pread64 directly from Linux page cache into WB-cached USERPTR
; ----------------------------------------------------------------------------
fast_copy_nt:
    push rbx
    push r12
    push r13
    push r14
    mov r12, rdi                ; dst
    mov r13, rsi                ; src
    mov r14, rcx                ; rem bytes

    lea r8, [shard_bases]
    lea r9, [shard_sizes]
    xor ebx, ebx
.find_sh:
    cmp ebx, 6
    jae .do_memcpy
    mov rax, [r8 + rbx * 8]
    mov rdx, r13
    sub rdx, rax
    cmp rdx, [r9 + rbx * 8]
    jb .do_pread
    inc ebx
    jmp .find_sh

.do_pread:
    lea r8, [shard_fds]
    mov ebx, [r8 + rbx * 4]     ; fd
    mov r10, rdx                ; file_off
.pr_lp:
    test r14, r14
    jz .done
    mov edi, ebx
    mov rsi, r12
    mov rdx, r14
    mov eax, SYS_pread64
    syscall
    cmp rax, -4                 ; EINTR
    je .pr_lp
    test rax, rax
    jle .do_memcpy
    add r12, rax
    add r13, rax
    add r10, rax
    sub r14, rax
    jmp .pr_lp

.do_memcpy:
    mov rdi, r12
    mov rsi, r13
    mov rcx, r14
    shr rcx, 3
    rep movsq
    mov rcx, r14
    and rcx, 7
    rep movsb

.done:
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; pool_run_slice(edi=tid): executes contiguous block of tasks per thread
pool_run_slice:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    mov ebp, edi                ; tid
    mov r12d, [g_task_cnt]
    lea r13, [g_tasks]
    mov eax, ebp
    imul eax, r12d
    xor edx, edx
    mov ecx, (M5_N_WORKERS + 1)
    div ecx
    mov ebx, eax                ; start
    lea eax, [ebp + 1]
    imul eax, r12d
    xor edx, edx
    div ecx
    mov r14d, eax               ; end
.lp:
    cmp ebx, r14d
    jae .done
    imul rax, rbx, 24
    mov rdi, [r13 + rax + 0]
    mov rsi, [r13 + rax + 8]
    mov rcx, [r13 + rax + 16]
    call fast_copy_nt
    inc ebx
    jmp .lp
.done:
    sfence
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; worker_entry: stack top holds worker_id (1..7)
worker_entry:
    pop r12                     ; r12 = tid (1..7)
    xor r13d, r13d              ; my_epoch = 0
.wait_lp:
    mov eax, [g_pool_epoch]
    cmp eax, r13d
    jne .wake
    pause
    jmp .wait_lp
.wake:
    mov r13d, eax
    cmp dword [g_pool_mode], 2
    je .exit_thr
    mov edi, r12d
    call pool_run_slice
    lock inc dword [g_pool_done]
    jmp .wait_lp
.exit_thr:
    lock inc dword [g_pool_done]
    xor edi, edi
    mov eax, 60                 ; SYS_exit (single thread only)
    syscall

pool_start:
    push rbx
    mov dword [g_pool_epoch], 0
    mov dword [g_pool_mode], 0
    mov dword [g_pool_done], 0
    mov ebx, 1                  ; tid = 1..M5_N_WORKERS
.sp_lp:
    cmp ebx, M5_N_WORKERS
    ja .sp_done
    lea rsi, [g_worker_stacks]
    mov eax, ebx
    shl eax, 14                 ; tid * 16384 (top of stack)
    add rsi, rax
    sub rsi, 16
    mov [rsi], rbx              ; pass tid on child stack
    mov edi, M5_CLONE_FLAGS
    xor edx, edx
    xor r10d, r10d
    xor r8d, r8d
    mov eax, SYS_clone
    syscall
    test rax, rax
    jz worker_entry
    js .sp_err
    inc ebx
    jmp .sp_lp
.sp_done:
    pop rbx
    ret
.sp_err:
    mov edi, 0xBAD00008
    jmp m5_fatal

; pool_dispatch_copy(): runs all g_tasks[0..g_task_cnt-1] across 8 threads
pool_dispatch_copy:
    mov dword [g_pool_done], 0
    mov dword [g_pool_mode], 1
    sfence
    lock inc dword [g_pool_epoch]
    xor edi, edi                ; main thread = tid 0
    call pool_run_slice
.wait:
    cmp dword [g_pool_done], M5_N_WORKERS
    jae .done
    pause
    jmp .wait
.done:
    lfence
    ret

pool_stop:
    mov dword [g_pool_done], 0
    mov dword [g_pool_mode], 2
    sfence
    lock inc dword [g_pool_epoch]
.wait:
    cmp dword [g_pool_done], M5_N_WORKERS
    jae .done
    pause
    jmp .wait
.done:
    ret

; vram_upload_fast(edi=rank, rsi=gpu_dst, rdx=host_src, rcx=bytes)
; For large >= 64 KiB uploads (trunk EXL3, output_i8): uses 8-thread AVX2 copy
; into gtt_up_buf + k_vram_copy For small tensors: kfd_mgpu_upload.
vram_upload_fast:
    cmp rcx, 65536
    jae .big
    jmp kfd_mgpu_upload
.big:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    mov r12d, edi               ; rank
    mov r13, rsi                ; gpu_dst
    mov r14, rdx                ; host_src
    mov r15, rcx                ; rem bytes

.lp:
    test r15, r15
    jz .done
    mov rbx, M5_GTT_SLOT_BYTES  ; 16 MiB chunk
    cmp r15, rbx
    cmovb rbx, r15              ; chunk = min(16 MiB, rem)

    ; Split chunk into 2 tasks (64B aligned slices) into WB-cached USERPTR gtt_up_buf
    mov rax, rbx
    shr rax, 1                  ; chunk / 2
    and rax, ~63                ; align down to 64B
    mov rbp, rax                ; slice_bytes
    lea r8, [g_tasks]
    xor ecx, ecx                ; t = 0..1
    xor r9d, r9d                ; off = 0
.mk_t:
    mov r10, rbp
    cmp ecx, 1
    jne .sz_ok
    mov r10, rbx
    sub r10, r9                 ; last thread takes remainder
.sz_ok:
    imul rax, rcx, 24
    mov r11, [gtt_up_buf]
    add r11, r9
    mov [r8 + rax + 0], r11     ; dst in GTT
    lea r11, [r14 + r9]
    mov [r8 + rax + 8], r11     ; src
    mov [r8 + rax + 16], r10    ; bytes
    add r9, r10
    inc ecx
    cmp ecx, 2
    jb .mk_t
    mov dword [g_task_cnt], 2
    call pool_dispatch_copy

    ; Enqueue k_vram_copy on rank r12d and sync
    mov rax, [gtt_up_buf]
    add rax, M5_GTT_KA_OFF
    mov [rax + 0], r13          ; dst_vram
    mov rdx, [gtt_up_buf]
    mov [rax + 8], rdx          ; src_gtt
    mov rdx, rbx
    add rdx, 15
    and rdx, ~15
    mov [rax + 16], edx         ; n_bytes (16B aligned; VRAM alloc is 64B aligned)
    mov dword [rax + 20], 0
    mov qword [rax + 24], 0

    mov edi, r12d
    lea rsi, [k_vram_copy]
    mov rdx, rax
    mov ecx, (128 * 256)
    mov r8d, 256
    xor r9d, r9d
    call kfd_mgpu_enqueue_sys
    test eax, eax
    js .err
    mov edi, r12d
    call kfd_mgpu_sync
    test eax, eax
    js .err

    add r13, rbx
    add r14, rbx
    sub r15, rbx
    jmp .lp

.done:
    xor eax, eax
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.err:
    mov edi, 0xBAD00009
    jmp m5_fatal

vram_put:
    ; rdi = host_src, rsi = bytes -> rax = gpu_va
    push r12
    push r13
    push r14
    mov r12,rdi
    mov r13,rsi
    test r13,r13
    jz .zero
    mov rdi,r13
    call vram_alloc_aligned
    mov r14,rax
    ; Round upload size up to 4 bytes (kfd_mgpu_upload requires dword aligned)
    mov rcx,r13
    add rcx,3
    and rcx,~3
    mov edi,[cur_rank]
    mov rsi,r14
    mov rdx,r12
    call vram_upload_fast
    test eax,eax
    jnz .uerr
    mov rax,r14
    pop r14
    pop r13
    pop r12
    ret
.zero:
    xor eax,eax
    pop r14
    pop r13
    pop r12
    ret
.uerr:
    mov edi,0xBAD00003
    jmp m5_fatal

; Upload HRec directly (rdi=&HRec) -> rax=gpu_va
put_hrec:
    mov rsi,[rdi+HRec.ptr]
    test rsi,rsi
    jz .null
    mov edx,[rdi+HRec.len]
    mov rdi,rsi
    mov rsi,rdx
    jmp vram_put
.null:
    xor eax,eax
    ret

; Upload 1D/row slice of HRec (rdi=&HRec, esi=tp, edx=rank) -> rax=gpu_va
; Slices contiguous [rank*(len/tp) .. (rank+1)*(len/tp)]
put_hrec_half:
    mov rcx,[rdi+HRec.ptr]
    test rcx,rcx
    jz .null
    mov eax,[rdi+HRec.len]
    cmp esi,1
    je .full
    shr eax,1
    test edx,edx
    jz .go
    add rcx,rax
    jmp .go
.full:
.go:
    mov rdi,rcx
    mov esi,eax
    jmp vram_put
.null:
    xor eax,eax
    ret

; Upload EXL3-K12 tensor:
;   rdi=&HExl3, rsi=&Exl3W, edx=N_full, ecx=K_full, r8d=mode (0=repl, 1=col_split, 2=row_split)
put_exl3_k12:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    mov r12,rdi             ; &HExl3
    mov r13,rsi             ; &Exl3W
    mov r14d,edx            ; N_full
    mov r15d,ecx            ; K_full
    mov ebx,r8d             ; mode

    mov rax,[r12+HExl3.tr+HRec.ptr]
    test rax,rax
    jz .empty

    mov eax,[g_m5_tp]
    cmp eax,1
    je .do_repl
    cmp ebx,0
    je .do_repl
    cmp ebx,2
    je .do_row_split

    ; --- Column-split EXL3 (slice N/16 in half for each kb=0..K/16-1) ---
    mov ebp,r14d
    shr ebp,1               ; N_loc = N_full / 2
    ; dst bytes = (K/16)*(N_loc/16)*192
    mov eax,r15d
    shr eax,4               ; K_tiles
    mov ecx,ebp
    shr ecx,4               ; N_loc_tiles
    imul ecx,ecx,M5_TILE_K12_BYTES  ; row_bytes_loc
    mov r8d,ecx
    shl r8d,1               ; row_bytes_full
    imul r9,rax,1           ; K_tiles
    mov r10,r9
    imul r10,rcx            ; total_loc_bytes

    ; Allocate VRAM and copy chunked through stage_buf
    push r10
    mov rdi,r10
    call vram_alloc_aligned
    mov [r13+Exl3W.trellis],rax
    pop r10

    ; Copy all K_tiles rows into stage_buf (max K12 tensor is 12288x3072/2 = 22.5 MiB -> chunk if >16 MiB)
    ; Stream row-by-row or chunks of rows up to M5_STAGE_BYTES
    mov rdi,[r13+Exl3W.trellis] ; gpu_dst
    mov rsi,[r12+HExl3.tr+HRec.ptr] ; host_src_base
    cmp dword [cur_rank],0
    je .cs_r0
    add rsi,rcx             ; rank 1 offset within each kb row
.cs_r0:
    ; Loop kb = 0 .. K_tiles-1, batch into stage_buf
    xor r10d,r10d           ; kb
    mov r11,[stage_buf]
    xor edx,edx             ; staged_bytes
.cs_lp:
    cmp r10d,r9d
    jae .cs_flush
    lea rax,[rdx+rcx]
    cmp rax,M5_STAGE_BYTES
    jbe .cs_copy
    ; Flush stage_buf -> gpu_dst
    push rdi
    push rsi
    push rcx
    push rdx
    push r8
    push r9
    push r10
    push r11
    mov rsi,rdi
    mov edi,[cur_rank]
    mov rcx,rdx
    mov rdx,r11
    call vram_upload_fast
    test eax,eax
    jnz .uerr
    pop r11
    pop r10
    pop r9
    pop r8
    pop rdx
    pop rcx
    pop rsi
    pop rdi
    add rdi,rdx
    xor edx,edx
.cs_copy:
    ; memcpy(r11 + rdx, rsi, rcx)
    push rdi
    push rsi
    push rcx
    lea rdi,[r11+rdx]
    rep movsb
    pop rcx
    pop rsi
    pop rdi
    add rdx,rcx
    add rsi,r8
    inc r10d
    jmp .cs_lp
.cs_flush:
    test rdx,rdx
    jz .cs_vecs
    mov rsi,rdi
    mov edi,[cur_rank]
    mov rcx,rdx
    mov rdx,r11
    call vram_upload_fast
    test eax,eax
    jnz .uerr
.cs_vecs:
    ; suh replicated [K_full], svh halved [N_loc]
    lea rdi,[r12+HExl3.suh]
    call put_hrec
    mov [r13+Exl3W.suh],rax
    lea rdi,[r12+HExl3.svh]
    mov esi,[g_m5_tp]
    mov edx,[cur_rank]
    call put_hrec_half
    mov [r13+Exl3W.svh],rax
    ; dims = (K_full << 16) | N_loc
    mov eax,r15d
    shl eax,16
    or eax,ebp
    mov [r13+Exl3W.dims],eax
    mov dword [r13+Exl3W.k2],12
    jmp .done

.do_row_split:
    ; Row-split: trellis halved contiguously, suh halved, svh replicated
    lea rdi,[r12+HExl3.tr]
    mov esi,[g_m5_tp]
    mov edx,[cur_rank]
    call put_hrec_half
    mov [r13+Exl3W.trellis],rax
    lea rdi,[r12+HExl3.suh]
    mov esi,[g_m5_tp]
    mov edx,[cur_rank]
    call put_hrec_half
    mov [r13+Exl3W.suh],rax
    lea rdi,[r12+HExl3.svh]
    call put_hrec
    mov [r13+Exl3W.svh],rax
    mov eax,r15d
    shr eax,1               ; K_loc = K_full / 2
    shl eax,16
    or eax,r14d
    mov [r13+Exl3W.dims],eax
    mov dword [r13+Exl3W.k2],12
    jmp .done

.do_repl:
    lea rdi,[r12+HExl3.tr]
    call put_hrec
    mov [r13+Exl3W.trellis],rax
    lea rdi,[r12+HExl3.suh]
    call put_hrec
    mov [r13+Exl3W.suh],rax
    lea rdi,[r12+HExl3.svh]
    call put_hrec
    mov [r13+Exl3W.svh],rax
    mov eax,r15d
    shl eax,16
    or eax,r14d
    mov [r13+Exl3W.dims],eax
    mov dword [r13+Exl3W.k2],12
    jmp .done

.empty:
    xor eax,eax
    mov [r13+Exl3W.trellis],rax
.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.uerr:
    mov edi,0xBAD00004
    jmp m5_fatal

; ----------------------------------------------------------------------------
; Upload fused w_decay + w_beta (both col-split along rows)
; rdi=&HLayer -> rax=gpu_va
; ----------------------------------------------------------------------------
put_decay_beta:
    push r12
    push r13
    push r14
    mov r12,rdi
    mov esi,[g_m5_tp]
    mov edx,[cur_rank]
    ; w_decay slice size
    mov r13d,[r12+HLayer.w_decay+HRec.len]
    mov r14d,[r12+HLayer.w_beta+HRec.len]
    cmp esi,1
    je .no_div
    shr r13d,1
    shr r14d,1
.no_div:
    lea rdi,[r13+r14]
    call vram_alloc_aligned
    push rax                ; save base gpu_va
    ; Upload w_decay slice
    mov rcx,[r12+HLayer.w_decay+HRec.ptr]
    cmp dword [cur_rank],0
    je .d0
    add rcx,r13
.d0:
    mov edi,[cur_rank]
    mov rsi,rax
    mov rdx,rcx
    mov ecx,r13d
    call kfd_mgpu_upload
    ; Upload w_beta slice right after
    pop rax
    push rax
    mov rcx,[r12+HLayer.w_beta+HRec.ptr]
    cmp dword [cur_rank],0
    je .b0
    add rcx,r14
.b0:
    mov edi,[cur_rank]
    lea rsi,[rax+r13]
    mov rdx,rcx
    mov ecx,r14d
    call kfd_mgpu_upload
    pop rax
    pop r14
    pop r13
    pop r12
    ret

; ----------------------------------------------------------------------------
; Upload router_biases[512] promoted to F32 if BF16
; rdi=&HRec -> rax=gpu_va
; ----------------------------------------------------------------------------
put_router_biases:
    push r12
    mov r12,rdi
    mov rax,[r12+HRec.ptr]
    test rax,rax
    jz .null
    cmp dword [r12+HRec.dtype],ST_DTYPE_F32
    je .already_f32
    ; Promote 512 BF16 -> 512 F32 in stage_buf
    mov rsi,rax
    mov rdi,[stage_buf]
    mov ecx,M5_N_EXPERTS
.conv:
    movzx eax,word [rsi]
    shl eax,16
    mov [rdi],eax
    add rsi,2
    add rdi,4
    dec ecx
    jnz .conv
    mov rdi,[stage_buf]
    mov esi,(M5_N_EXPERTS * 4)
    call vram_put
    pop r12
    ret
.already_f32:
    mov rdi,r12
    call put_hrec
    pop r12
    ret
.null:
    xor eax,eax
    pop r12
    ret

; ----------------------------------------------------------------------------
; alloc_moe_experts(edi=moe_idx, rsi=&M5LayerGPU)
; Allocates contiguous VRAM block for local routed experts, automatically
; spilling overflow layers to GPU-mapped GTT when weight_vram_budget would be
; exceeded (e.g., TP=1 on a single 32 GiB discrete GPU) or if VRAM OOMs.
; ----------------------------------------------------------------------------
alloc_moe_experts:
    push rbx
    push r12
    push r13
    push r14

    mov r12d,edi            ; moe_idx (0..28)
    mov r13,rsi             ; &M5LayerGPU
    mov ebx,M5_N_EXPERTS
    cmp dword [g_m5_tp],1
    je .n_ok
    shr ebx,1               ; ebx = n_local_experts (256 TP2, 512 TP1)
.n_ok:
    ; When Pool A/B streaming is active (1x discrete GPU), keep only tiny suh/svh
    ; scales in VRAM (~9.5 MiB/layer = 275 MiB total) and point trellises to ptr_table.
    cmp dword [g_ws_active],0
    je .static_alloc
    mov eax,ebx
    imul rax,rax,(M5_EXP_W1_SUH_BYTES + M5_EXP_W1_SVH_BYTES + M5_EXP_W2_SUH_BYTES + M5_EXP_W2_SVH_BYTES)
    add rax,4096
    mov r14,rax
    mov edi,[cur_rank]
    mov rsi,r14
    call kfd_mgpu_alloc_vram
    test rax,rax
    jz .oome
    add [cur_rank_vram_used],r14
    mov rdx,r12
    imul rdx,rdx,(M5_N_EXPERTS * 8)
    add rdx,[g_ws_ptr_table]
    mov [r13+M5LayerGPU.exp_w1_trellis],rdx
    mov [r13+M5LayerGPU.exp_w2_trellis],rdx
    mov [r13+M5LayerGPU.exp_w1_suh],rax
    mov rdx,rbx
    imul rdx,rdx,M5_EXP_W1_SUH_BYTES
    add rax,rdx
    mov [r13+M5LayerGPU.exp_w1_svh],rax
    mov rdx,rbx
    imul rdx,rdx,M5_EXP_W1_SVH_BYTES
    add rax,rdx
    mov [r13+M5LayerGPU.exp_w2_suh],rax
    mov rdx,rbx
    imul rdx,rdx,M5_EXP_W2_SUH_BYTES
    add rax,rdx
    mov [r13+M5LayerGPU.exp_w2_svh],rax
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.static_alloc:
    mov eax,ebx
    imul rax,rax,M5_EXP_W1_TR_STRIDE
    mov r8,rax
    mov eax,ebx
    imul rax,rax,M5_EXP_W2_TR_STRIDE
    mov r9,rax
    mov eax,ebx
    imul rax,rax,(M5_EXP_W1_SUH_BYTES + M5_EXP_W1_SVH_BYTES + M5_EXP_W2_SUH_BYTES + M5_EXP_W2_SVH_BYTES)
    lea r14,[r8+r9]
    add r14,rax
    add r14,4096            ; r14 = total bytes for this MoE layer

    ; Decide VRAM vs GTT based on per-rank VRAM weight budget (0 = unlimited)
    mov rax,[g_weight_vram_bgt]
    test rax,rax
    jz .try_vram
    mov rcx,[cur_rank_vram_used]
    add rcx,r14
    cmp rcx,rax
    ja .try_gtt

.try_vram:
    push r8
    push r9
    mov edi,[cur_rank]
    mov rsi,r14
    call kfd_mgpu_alloc_vram
    pop r9
    pop r8
    test rax,rax
    jz .try_gtt
    add [cur_rank_vram_used],r14
    cmp dword [cur_rank],0
    jne .have_mem
    inc dword [g_moe_vram_cnt]
    jmp .have_mem

.try_gtt:
    push r8
    push r9
    mov edi,[cur_rank]
    mov rsi,r14
    call kfd_mgpu_alloc_gtt
    pop r9
    pop r8
    test rax,rax
    jz .oome
    cmp dword [cur_rank],0
    jne .have_mem
    inc dword [g_moe_gtt_cnt]

.have_mem:
    mov [r13+M5LayerGPU.exp_w1_trellis],rax
    add rax,r8
    mov [r13+M5LayerGPU.exp_w2_trellis],rax
    add rax,r9
    mov [r13+M5LayerGPU.exp_w1_suh],rax
    mov rdx,rbx
    imul rdx,rdx,M5_EXP_W1_SUH_BYTES
    add rax,rdx
    mov [r13+M5LayerGPU.exp_w1_svh],rax
    mov rdx,rbx
    imul rdx,rdx,M5_EXP_W1_SVH_BYTES
    add rax,rdx
    mov [r13+M5LayerGPU.exp_w2_suh],rax
    mov rdx,rbx
    imul rdx,rdx,M5_EXP_W2_SUH_BYTES
    add rax,rdx
    mov [r13+M5LayerGPU.exp_w2_svh],rax

    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.oome:
    mov edi,0xBAD00005
    jmp m5_fatal

; ----------------------------------------------------------------------------
; upload_moe_slot_parallel(edi=moe_idx, esi=layer_idx, edx=slot_off,
;                          ecx=elem_bytes, r8d=layer_field_off)
; Double-buffered ping-pong upload directly from mmap'd safetensors into
; 32 MiB coherent GTT + simultaneous dual-GPU k_vram_copy
; ----------------------------------------------------------------------------
upload_moe_slot_parallel:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp,48
    ; [rsp+0]=slot_off, [rsp+8]=elem_bytes, [rsp+16]=layer_field_off,
    ; [rsp+24]=layer_idx, [rsp+32]=max_cnt, [rsp+40]=n_local

    mov [rsp+0],rdx
    mov [rsp+8],rcx
    mov [rsp+16],r8
    mov [rsp+24],rsi

    ; n_local = 512 / tp
    mov eax,M5_N_EXPERTS
    cmp dword [g_m5_tp],1
    je .nl_ok
    shr eax,1
.nl_ok:
    mov [rsp+40],rax

    ; max_cnt = M5_GTT_RANK_BYTES / elem_bytes
    mov eax,M5_GTT_RANK_BYTES
    xor edx,edx
    div ecx
    mov [rsp+32],rax

    ; r12 = &h_exp_ptrs[moe_idx][0][0]
    mov eax,edi
    imul r12,rax,M5_N_EXPERTS * 6 * 8
    lea rax,[h_exp_ptrs]
    add r12,rax

    xor r13d,r13d               ; le = 0
.chunk_lp:
    cmp r13,[rsp+40]
    jae .done

    ; r14 = cnt = min(max_cnt, n_local - le)
    mov r14,[rsp+40]
    sub r14,r13
    cmp r14,[rsp+32]
    cmova r14,[rsp+32]

    ; r15 = buf_base = gtt_up_buf + gtt_ping * 16 MiB
    mov eax,[gtt_ping]
    imul r15,rax,M5_GTT_SLOT_BYTES
    add r15,[gtt_up_buf]

    ; --- 8-thread AVX2 direct copy into inactive ping-pong GTT buffer for all ranks ---
    call ld_get_ns
    push rax
    lea r8,[g_tasks]
    xor r9d,r9d                 ; task_cnt = 0
    xor ebx,ebx                 ; rk = 0..tp-1
.cp_rk:
    cmp ebx,[g_m5_tp]
    jae .cp_go
    mov rdi,rbx
    imul rdi,rdi,M5_GTT_RANK_BYTES
    add rdi,r15                 ; dst in GTT
    xor ebp,ebp                 ; i = 0..cnt-1
.cp_e:
    cmp rbp,r14
    jae .cp_rk_next
    lea rax,[r13+rbp]           ; le + i
    imul eax,[g_m5_tp]
    add eax,ebx                 ; global_e = (le+i)*tp + rk
    imul rax,rax,48
    add rax,r12
    mov rdx,[rsp+8]             ; slot_off (+8 due to pushed t0)
    mov rsi,[rax+rdx]           ; host mmap src
    mov rcx,[rsp+16]            ; elem_bytes (+8)
    imul r10,r9,24
    mov [r8+r10+0],rdi          ; task.dst
    mov [r8+r10+8],rsi          ; task.src
    mov [r8+r10+16],rcx         ; task.bytes
    inc r9d
    add rdi,rcx
    inc rbp
    jmp .cp_e
.cp_rk_next:
    inc ebx
    jmp .cp_rk
.cp_go:
    mov [g_task_cnt],r9d
    call pool_dispatch_copy
    call ld_get_ns
    pop rdx
    sub rax,rdx
    add [ld_t_moe_copy_ns],rax

    ; --- Wait for previous GPU batch (overlapped with CPU copy above) ---
    call ld_get_ns
    push rax
    cmp dword [gtt_inflight],0
    je .no_wait
    call kfd_mgpu_sync_all
    test eax,eax
    js .uerr
.no_wait:

    ; --- Enqueue k_vram_copy on ALL ranks for current buffer ---
    mov rbp,r14
    imul rbp,[rsp+16]           ; rbp = chunk_bytes = cnt * elem_bytes (+8)
    mov r10,r13
    imul r10,[rsp+16]           ; r10 = dst_off = le * elem_bytes (+8)

    xor ebx,ebx                 ; rk = 0..tp-1
.enq_rk:
    cmp ebx,[g_m5_tp]
    jae .do_kick

    ; ka = gtt_up_buf + M5_GTT_KA_OFF + (gtt_ping * 2 + rk) * 64
    mov eax,[gtt_ping]
    shl eax,1
    add eax,ebx
    shl eax,6
    add rax,[gtt_up_buf]
    add rax,M5_GTT_KA_OFF
    mov r8,rax                  ; ka

    ; dst_vram = g_m5_layers[rk][layer_idx].(layer_field_off) + dst_off
    mov eax,ebx
    imul rax,rax,M5_MAX_TOTAL_LAYERS
    add rax,[rsp+32]            ; + layer_idx (+8)
    imul rax,rax,M5LayerGPU_size
    lea rdx,[g_m5_layers]
    add rax,rdx
    mov rdx,[rsp+24]            ; layer_field_off (+8)
    mov rax,[rax+rdx]
    add rax,r10                 ; + le * elem_bytes
    mov [r8+0],rax              ; ka.dst_vram

    mov rax,rbx
    imul rax,rax,M5_GTT_RANK_BYTES
    add rax,r15                 ; src_gtt
    mov [r8+8],rax              ; ka.src_gtt
    mov [r8+16],ebp             ; ka.n_bytes
    mov dword [r8+20],0
    mov qword [r8+24],0

    push r10
    mov edi,ebx
    lea rsi,[k_vram_copy]
    mov rdx,r8
    mov ecx,(128 * 256)
    mov r8d,256
    xor r9d,r9d
    call kfd_mgpu_enqueue_sys
    pop r10
    test eax,eax
    js .uerr

    inc ebx
    jmp .enq_rk

.do_kick:
    call kfd_mgpu_kick_all
    mov dword [gtt_inflight],1
    xor dword [gtt_ping],1
    call ld_get_ns
    pop rdx
    sub rax,rdx
    add [ld_t_moe_dma_ns],rax

    add r13,r14
    jmp .chunk_lp

.done:
    add rsp,48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.uerr:
    mov edi,0xBAD00007
    jmp m5_fatal

; ----------------------------------------------------------------------------
; upload_broadcast_parallel(rdi=&HRec, esi=M5GlobalGPU_field_off)
; Double-buffered ping-pong broadcast: ONE 2-thread pread64 into GTT ->
; simultaneous k_vram_copy to ALL ranks Cuts CPU->GTT bytes in half for TP=2
; ----------------------------------------------------------------------------
upload_broadcast_parallel:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12, [rdi + HRec.ptr]       ; host src
    mov r13d, [rdi + HRec.len]      ; rem bytes (zero-extended 64-bit)
    mov r14d, esi                   ; M5GlobalGPU field offset
    xor r15d, r15d                  ; cur_off = 0

.lp:
    test r13, r13
    jz .done
    mov rbp, M5_GTT_SLOT_BYTES      ; 16 MiB
    cmp r13, rbp
    cmovb rbp, r13                  ; chunk = min(16 MiB, rem)

    ; Active ping-pong buffer in GTT
    mov eax, [gtt_ping]
    imul rax, rax, M5_GTT_SLOT_BYTES
    add rax, [gtt_up_buf]
    push rax                        ; [rsp] = gtt_buf

    ; Split chunk into 2 tasks (64B aligned) -> pool_dispatch_copy
    mov rcx, rbp
    shr rcx, 1
    and rcx, ~63
    lea r8, [g_tasks]
    mov [r8 + 0], rax
    lea rdx, [r12 + r15]
    mov [r8 + 8], rdx
    mov [r8 + 16], rcx
    lea r9, [rax + rcx]
    mov [r8 + 24], r9
    add rdx, rcx
    mov [r8 + 32], rdx
    mov rdx, rbp
    sub rdx, rcx
    mov [r8 + 40], rdx
    mov dword [g_task_cnt], 2
    call pool_dispatch_copy

    ; Wait for previous GPU batch (overlapped with CPU copy)
    cmp dword [gtt_inflight], 0
    je .no_w
    call kfd_mgpu_sync_all
    test eax, eax
    js .berr
.no_w:

    ; Enqueue k_vram_copy on ALL ranks from SAME gtt_buf
    xor ebx, ebx
.enq_rk:
    cmp ebx, [g_m5_tp]
    jae .kick
    mov eax, [gtt_ping]
    shl eax, 1
    add eax, ebx
    shl eax, 6
    add rax, [gtt_up_buf]
    add rax, M5_GTT_KA_OFF
    mov r8, rax

    imul rax, rbx, M5GlobalGPU_size
    lea rdx, [g_m5_globals]
    add rax, rdx
    mov rax, [rax + r14]
    add rax, r15
    mov [r8 + 0], rax               ; dst_vram
    mov rax, [rsp]
    mov [r8 + 8], rax               ; src_gtt
    mov rax, rbp
    add rax, 15
    and rax, ~15
    mov [r8 + 16], eax              ; n_bytes (16B aligned)
    mov dword [r8 + 20], 0
    mov qword [r8 + 24], 0

    mov edi, ebx
    lea rsi, [k_vram_copy]
    mov rdx, r8
    mov ecx, (128 * 256)
    mov r8d, 256
    xor r9d, r9d
    call kfd_mgpu_enqueue_sys
    test eax, eax
    js .berr
    inc ebx
    jmp .enq_rk

.kick:
    pop rax                         ; discard gtt_buf
    call kfd_mgpu_kick_all
    mov dword [gtt_inflight], 1
    xor dword [gtt_ping], 1
    add r15, rbp
    sub r13, rbp
    jmp .lp

.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.berr:
    mov edi, 0xBAD00007
    jmp m5_fatal

; ----------------------------------------------------------------------------
; m5_alloc_contig_mgpu(edi=is_vram, rsi=total_bytes) -> rax = base_va (0 on fail)
; Allocates multi-GiB contiguous VRAM (512 MiB chunks) or GTT (1 GiB chunks)
; on GPU 0 via kfd_mgpu. All chunks are exact multiples of 64 KiB -> VA-contiguous.
; ----------------------------------------------------------------------------
m5_alloc_contig_mgpu:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12d,edi
    mov r13,rsi
    add r13,0xFFFF
    and r13,-0x10000
    test r13,r13
    jz .ac_fail
    xor r14d,r14d
    xor r15d,r15d
.ac_lp:
    mov rbx,0x40000000          ; 1 GiB GTT chunk
    mov rax,0x20000000          ; 512 MiB VRAM chunk
    test r12d,r12d
    cmovnz rbx,rax
    cmp r13,rbx
    cmovb rbx,r13
    xor edi,edi
    mov rsi,rbx
    test r12d,r12d
    jz .ac_gtt
    call kfd_mgpu_alloc_vram
    jmp .ac_chk
.ac_gtt:
    call kfd_mgpu_alloc_gtt
.ac_chk:
    test rax,rax
    jz .ac_fail
    test r14,r14
    jnz .ac_contig
    mov r14,rax
    mov r15,rax
    jmp .ac_next
.ac_contig:
    cmp rax,r15
    jne .ac_fail
.ac_next:
    add r15,rbx
    sub r13,rbx
    jnz .ac_lp
    mov rax,r14
    jmp .ac_ret
.ac_fail:
    xor eax,eax
.ac_ret:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; upload_moe_stream_pool_b(edi=moe_idx)
; Uploads all 512 routed experts of moe_idx contiguously as [w1_tr | w2_tr]
; (M5_EXP_SLOT_BYTES = 2,555,904 B/slot) into Pool B GTT via ping-pong k_vram_copy.
; ----------------------------------------------------------------------------
upload_moe_stream_pool_b:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp,24                  ; [rsp+0]=moe_idx, [rsp+8]=dst_base_va (16B aligned)

    mov [rsp+0],rdi
    mov eax,edi
    imul rax,rax,(M5_N_EXPERTS * M5_EXP_SLOT_BYTES)
    add rax,[g_ws_pool_b_va]
    mov [rsp+8],rax             ; dst_base_va for moe_idx

    ; r12 = &h_exp_ptrs[moe_idx][0][0]
    mov eax,edi
    imul r12,rax,(M5_N_EXPERTS * 6 * 8)
    lea rax,[h_exp_ptrs]
    add r12,rax

    xor r13d,r13d               ; e = 0..511
.sb_lp:
    cmp r13d,M5_N_EXPERTS
    jae .sb_done

    ; Batch up to 3 experts per 8 MiB ping-pong slot (3 * 2,555,904 = 7,667,712 B < 8 MiB)
    mov r14d,M5_N_EXPERTS
    sub r14d,r13d
    cmp r14d,3
    jbe .sb_cnt_ok
    mov r14d,3
.sb_cnt_ok:
    mov eax,[gtt_ping]
    imul r15,rax,M5_GTT_SLOT_BYTES
    add r15,[gtt_up_buf]        ; r15 = ping-pong GTT staging buffer

    ; Queue 2 * cnt tasks: [w1_tr | w2_tr] contiguous per expert
    call ld_get_ns
    mov [rsp+16],rax
    lea r8,[g_tasks]
    xor r9d,r9d                 ; task_cnt
    mov rdi,r15                 ; dst cursor in gtt_up_buf
    xor ebx,ebx                 ; i = 0..cnt-1
.sb_t_lp:
    cmp ebx,r14d
    jae .sb_t_go
    lea rax,[r13+rbx]           ; expert_id
    imul rax,rax,48
    add rax,r12                 ; &h_exp_ptrs[moe_idx][e+i][0]

    ; Task A: w1_tr (slot 0)
    imul r10,r9,24
    mov [r8+r10+0],rdi
    mov rsi,[rax+0]
    mov [r8+r10+8],rsi
    mov qword [r8+r10+16],M5_EXP_W1_TR_STRIDE
    inc r9d
    add rdi,M5_EXP_W1_TR_STRIDE

    ; Task B: w2_tr (slot 3 = +24)
    imul r10,r9,24
    mov [r8+r10+0],rdi
    mov rsi,[rax+24]
    mov [r8+r10+8],rsi
    mov qword [r8+r10+16],M5_EXP_W2_TR_STRIDE
    inc r9d
    add rdi,M5_EXP_W2_TR_STRIDE

    inc ebx
    jmp .sb_t_lp
.sb_t_go:
    mov [g_task_cnt],r9d
    call pool_dispatch_copy
    call ld_get_ns
    sub rax,[rsp+16]
    add [ld_t_moe_copy_ns],rax

    ; Wait for previous GPU copy batch
    call ld_get_ns
    mov [rsp+16],rax
    cmp dword [gtt_inflight],0
    je .sb_nowait
    call kfd_mgpu_sync_all
    test eax,eax
    js .sb_err
.sb_nowait:
    ; Enqueue k_vram_copy on GPU 0 -> Pool B slot
    mov eax,[gtt_ping]
    shl eax,7                   ; ping * 2 * 64
    add rax,[gtt_up_buf]
    add rax,M5_GTT_KA_OFF
    mov r8,rax

    mov rax,r13
    imul rax,rax,M5_EXP_SLOT_BYTES
    add rax,[rsp+8]             ; dst_pool_b + e * M5_EXP_SLOT_BYTES
    mov [r8+0],rax
    mov [r8+8],r15              ; src_gtt
    mov eax,r14d
    imul eax,eax,M5_EXP_SLOT_BYTES
    mov [r8+16],eax             ; n_bytes
    mov dword [r8+20],0
    mov qword [r8+24],0

    xor edi,edi
    lea rsi,[k_vram_copy]
    mov rdx,r8
    mov ecx,(128 * 256)
    mov r8d,256
    xor r9d,r9d
    call kfd_mgpu_enqueue_sys
    test eax,eax
    js .sb_err
    call kfd_mgpu_kick_all
    mov dword [gtt_inflight],1
    xor dword [gtt_ping],1

    call ld_get_ns
    sub rax,[rsp+16]
    add [ld_t_moe_dma_ns],rax

    add r13d,r14d
    jmp .sb_lp

.sb_done:
    add rsp,24
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.sb_err:
    mov edi,0xBAD00007
    jmp m5_fatal

; ----------------------------------------------------------------------------
; upload_all_moe_parallel(): streams all 29 MoE layers to all ranks in parallel
; ----------------------------------------------------------------------------
upload_all_moe_parallel:
    push rbx
    push r12
    push r13
    mov dword [gtt_ping],0
    mov dword [gtt_inflight],0

    ; Broadcast tok_embeddings (855 MiB) to all ranks in one pass
    lea rdi,[h_tok_i8]
    mov esi,M5GlobalGPU.tok_i8
    call upload_broadcast_parallel
    lea rdi,[h_tok_sc]
    mov esi,M5GlobalGPU.tok_scales
    call upload_broadcast_parallel

    xor ebx,ebx                 ; L = 0..44
.lp:
    cmp ebx,M5_N_TOTAL_LAYERS
    jae .finish
    lea rax,[layer_to_moe]
    movsx r12d,byte [rax+rbx]
    test r12d,r12d
    js .next

    cmp dword [g_ws_active],0
    je .up_static

    ; Streaming mode: upload interleaved [w1_tr | w2_tr] -> Pool B RAM, scales -> VRAM
    mov edi,r12d
    call upload_moe_stream_pool_b
    jmp .up_scales

.up_static:
    mov edi,r12d
    mov esi,ebx
    xor edx,edx
    mov ecx,M5_EXP_W1_TR_STRIDE
    mov r8d,M5LayerGPU.exp_w1_trellis
    call upload_moe_slot_parallel

    mov edi,r12d
    mov esi,ebx
    mov edx,24
    mov ecx,M5_EXP_W2_TR_STRIDE
    mov r8d,M5LayerGPU.exp_w2_trellis
    call upload_moe_slot_parallel

.up_scales:
    mov edi,r12d
    mov esi,ebx
    mov edx,8
    mov ecx,M5_EXP_W1_SUH_BYTES
    mov r8d,M5LayerGPU.exp_w1_suh
    call upload_moe_slot_parallel

    mov edi,r12d
    mov esi,ebx
    mov edx,16
    mov ecx,M5_EXP_W1_SVH_BYTES
    mov r8d,M5LayerGPU.exp_w1_svh
    call upload_moe_slot_parallel

    mov edi,r12d
    mov esi,ebx
    mov edx,32
    mov ecx,M5_EXP_W2_SUH_BYTES
    mov r8d,M5LayerGPU.exp_w2_suh
    call upload_moe_slot_parallel

    mov edi,r12d
    mov esi,ebx
    mov edx,40
    mov ecx,M5_EXP_W2_SVH_BYTES
    mov r8d,M5LayerGPU.exp_w2_svh
    call upload_moe_slot_parallel

.next:
    inc ebx
    jmp .lp

.finish:
    call ld_get_ns
    push rax
    cmp dword [gtt_inflight],0
    je .no_tail
    call kfd_mgpu_sync_all
    test eax,eax
    js .tail_err
    mov dword [gtt_inflight],0
.no_tail:
    call ld_get_ns
    pop rdx
    sub rax,rdx
    add [ld_t_moe_dma_ns],rax

    pop r13
    pop r12
    pop rbx
    ret
.tail_err:
    mov dword [gtt_inflight],0
    mov edi,0xBAD00007
    jmp m5_fatal

; ----------------------------------------------------------------------------
; m5_load_model(rdi=model_dir, esi=tp, rdx=weight_vram_budget) -> 0
;   weight_vram_budget: max VRAM bytes per rank for trunk+MoE (0 = unlimited)
; ----------------------------------------------------------------------------
m5_load_model:
    cmp dword [g_m5_cfg + M5Config.dim],0
    jne .cfg_probed
    push rdi
    push rsi
    push rdx
    call m5_probe_config
    pop rdx
    pop rsi
    pop rdi
.cfg_probed:
    cmp dword [g_m5_cfg + M5Config.is_stq],0
    je .legacy_exl3
    jmp m5_stq_load_model
.legacy_exl3:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12,rdi             ; model_dir
    mov [g_m5_tp],esi
    mov [g_weight_vram_bgt],rdx
    mov dword [g_moe_vram_cnt],0
    mov dword [g_moe_gtt_cnt],0
    mov dword [g_ws_active],0
    mov dword [g_ws_pool_a_slots],0
    mov qword [g_ws_pool_a_va],0
    mov qword [g_ws_pool_b_va],0
    mov qword [g_ws_ptr_table],0

    ; Auto-activate dynamic Pool A VRAM + Pool B RAM streaming on 1x discrete GPU
    ; when all 29 MoE layers (~40.4 GiB total weights) exceed weight_vram_budget.
    cmp dword [g_m5_tp],1
    jne .ws_decide_done
    cmp dword [g_ws_no_stream],0
    jne .ws_decide_done
    mov rax,[g_weight_vram_bgt]
    test rax,rax
    jz .ws_decide_done
    mov rcx,43340000000         ; ~40.36 GiB (4.75 GiB trunk + 29 * 1.228 GiB MoE)
    cmp rax,rcx
    jae .ws_decide_done
    mov rcx,((4864 << 20) + (280 << 20) + (64 * M5_EXP_SLOT_BYTES))
    cmp rax,rcx
    jb .ws_decide_done
    mov rdi,(M5_WS_N_RECORDS * 8)
    call kfd_mgpu_alloc_shared
    test rax,rax
    jz .ws_decide_done
    mov [g_ws_ptr_table],rax
    mov dword [g_ws_active],1
.ws_decide_done:

    ; Allocate 16 MiB host staging buffer via anonymous mmap
    xor edi,edi
    mov rsi,M5_STAGE_BYTES
    mov edx,(PROT_READ | PROT_WRITE)
    mov r10d,(MAP_PRIVATE | MAP_ANONYMOUS)
    mov r8,-1
    xor r9d,r9d
    mov eax,SYS_mmap
    syscall
    test rax,rax
    js .serr
    mov [stage_buf],rax

    ; Allocate 32 MiB + 4 KiB coherent GTT double-buffer for parallel GPU upload
    mov rdi,(M5_GTT_KA_OFF + 4096)
    call kfd_mgpu_alloc_shared_wb
    test rax,rax
    jz .serr
    mov [gtt_up_buf],rax

    call pool_start

    lea rdi,[m_parsing]
    call kfd_print_str
    call ld_get_ns
    mov [ld_t_parse_ns],rax
    mov qword [ld_t_moe_copy_ns],0
    mov qword [ld_t_moe_dma_ns],0

    ; mmap and index all 6 shards
    xor ebx,ebx
.sh_lp:
    cmp ebx,6
    jae .sh_done
    ; Build path_buf = model_dir + shard_names[ebx] (bounds-checked to 1024B)
    lea rdi,[path_buf]
    lea r9,[path_buf+1023]
    mov rsi,r12
.cp1:
    mov al,[rsi]
    test al,al
    jz .cp2_init
    cmp rdi,r9
    jae .serr
    mov [rdi],al
    inc rsi
    inc rdi
    jmp .cp1
.cp2_init:
    lea r8,[shard_names]
    mov rsi,[r8+rbx*8]
.cp2:
    mov al,[rsi]
    test al,al
    jz .cp2_nul
    cmp rdi,r9
    jae .serr
    mov [rdi],al
    inc rsi
    inc rdi
    jmp .cp2
.cp2_nul:
    mov byte [rdi],0

    lea rdi,[path_buf]
    mov esi,ebx
    call mmap_ro
    lea r8,[shard_bases]
    mov [r8+rbx*8],rax
    lea r8,[shard_sizes]
    mov [r8+rbx*8],rdx
    mov rdi,rax
    mov rsi,rdx
    call parse_safetensors_shard
    inc ebx
    jmp .sh_lp

.sh_done:
    ; Validate all required global, layer, and expert tensors before GPU upload
%macro REQ_PTR 1
    cmp qword [%1],0
    je .missing_tensor
%endmacro
    REQ_PTR h_tok_i8 + HRec.ptr
    REQ_PTR h_tok_sc + HRec.ptr
    REQ_PTR h_wread + HRec.ptr
    REQ_PTR h_norm + HRec.ptr
    REQ_PTR h_out_i8 + HRec.ptr
    REQ_PTR h_out_sc + HRec.ptr
    REQ_PTR h_mtp_ne + HRec.ptr
    REQ_PTR h_mtp_nh + HRec.ptr
    REQ_PTR h_mtp_n + HRec.ptr
    REQ_PTR h_mtp_lin + HExl3.tr + HRec.ptr
    REQ_PTR h_mtp_lin + HExl3.suh + HRec.ptr
    REQ_PTR h_mtp_lin + HExl3.svh + HRec.ptr

    xor r14d,r14d
.val_lay:
    cmp r14d,M5_N_TOTAL_LAYERS
    jae .val_exp
    imul r15,r14,HLayer_size
    lea rax,[h_layers]
    add r15,rax
    lea r8,[g_m5_layer_flags]
    movzx ebp,byte [r8+r14]

    test ebp,(M5_HAS_GDP | M5_HAS_DSA)
    jz .val_ffn_chk
    REQ_PTR r15 + HLayer.attn_norm + HRec.ptr
    REQ_PTR r15 + HLayer.wq + HExl3.tr + HRec.ptr
    REQ_PTR r15 + HLayer.wk + HExl3.tr + HRec.ptr
    REQ_PTR r15 + HLayer.wv + HExl3.tr + HRec.ptr
    REQ_PTR r15 + HLayer.wo + HExl3.tr + HRec.ptr
    test ebp,M5_IS_MTP
    jnz .val_gdp
    REQ_PTR r15 + HLayer.attn_read + HRec.ptr
    REQ_PTR r15 + HLayer.attn_write + HRec.ptr
    REQ_PTR r15 + HLayer.attn_ret + HRec.ptr
.val_gdp:
    test ebp,M5_HAS_GDP
    jz .val_dsa
    REQ_PTR r15 + HLayer.wo_gate + HExl3.tr + HRec.ptr
    REQ_PTR r15 + HLayer.w_decay + HRec.ptr
    REQ_PTR r15 + HLayer.w_beta + HRec.ptr
    REQ_PTR r15 + HLayer.q_conv1d + HRec.ptr
    REQ_PTR r15 + HLayer.k_conv1d + HRec.ptr
    REQ_PTR r15 + HLayer.v_conv1d + HRec.ptr
    REQ_PTR r15 + HLayer.decay_a_log + HRec.ptr
    REQ_PTR r15 + HLayer.decay_dt_bias + HRec.ptr
    REQ_PTR r15 + HLayer.o_norm + HRec.ptr
.val_dsa:
    test ebp,M5_HAS_DSA
    jz .val_ffn_chk
    REQ_PTR r15 + HLayer.idx_q_norm_w + HRec.ptr
    REQ_PTR r15 + HLayer.idx_q_norm_b + HRec.ptr
    REQ_PTR r15 + HLayer.idx_wq_b + HRec.ptr
    REQ_PTR r15 + HLayer.idx_wk + HRec.ptr
    REQ_PTR r15 + HLayer.idx_k_norm_w + HRec.ptr
    REQ_PTR r15 + HLayer.idx_k_norm_b + HRec.ptr
    REQ_PTR r15 + HLayer.idx_weights_proj + HRec.ptr
.val_ffn_chk:
    test ebp,(M5_HAS_DENSE | M5_HAS_MOE)
    jz .val_next
    REQ_PTR r15 + HLayer.ffn_norm + HRec.ptr
    REQ_PTR r15 + HLayer.ffn_w1 + HExl3.tr + HRec.ptr
    REQ_PTR r15 + HLayer.ffn_w2 + HExl3.tr + HRec.ptr
    test ebp,M5_IS_MTP
    jnz .val_moe
    REQ_PTR r15 + HLayer.ffn_read + HRec.ptr
    REQ_PTR r15 + HLayer.ffn_write + HRec.ptr
    REQ_PTR r15 + HLayer.ffn_ret + HRec.ptr
.val_moe:
    test ebp,M5_HAS_MOE
    jz .val_next
    REQ_PTR r15 + HLayer.sc_pre_norm + HRec.ptr
    REQ_PTR r15 + HLayer.gate_w + HRec.ptr
    REQ_PTR r15 + HLayer.down_proj + HRec.ptr
    REQ_PTR r15 + HLayer.latent_norm + HRec.ptr
    REQ_PTR r15 + HLayer.up_proj + HRec.ptr
    test ebp,M5_IS_MTP
    jnz .val_next
    REQ_PTR r15 + HLayer.sc_read + HRec.ptr
.val_next:
    inc r14d
    jmp .val_lay

.val_exp:
    lea rax,[h_exp_ptrs]
    mov ecx,(M5_N_MOE_TOTAL * M5_N_EXPERTS * 6)
.val_exp_lp:
    cmp qword [rax],0
    je .missing_tensor
    add rax,8
    dec ecx
    jnz .val_exp_lp

    ; Save host pointers for tok_embeddings (kept in host RAM)
    mov rax,[h_tok_i8+HRec.ptr]
    mov [g_m5_tok_i8_host],rax
    mov rax,[h_tok_sc+HRec.ptr]
    mov [g_m5_tok_sc_host],rax

    lea rdi,[m_upload]
    call kfd_print_str
    call ld_get_ns
    mov rdx,rax
    sub rax,[ld_t_parse_ns]
    mov [ld_t_parse_ns],rax
    mov [ld_t_total_up_ns],rdx

    ; Upload per rank (0..tp-1)
    xor ebx,ebx
.rank_lp:
    cmp ebx,[g_m5_tp]
    jae .all_done
    mov [cur_rank],ebx

    ; Allocate single contiguous trunk VRAM block per rank:
    ; Exact trunk weights: ~4,521 MiB (TP=1) / ~2,836 MiB (TP=2)
    mov rsi,(4864 << 20)    ; 4.75 GiB (TP=1)
    cmp dword [g_m5_tp],1
    je .tr_alloc
    mov rsi,(3200 << 20)    ; 3.125 GiB (TP=2)
.tr_alloc:
    push rsi
    mov edi,ebx
    call kfd_mgpu_alloc_vram
    pop rsi
    test rax,rax
    jz .serr
    mov [cur_rank_vram_used],rsi
    mov [cur_vram_ptr],rax
    add rax,rsi
    mov [cur_vram_end],rax

    ; Global tensors for this rank -> g_m5_globals[rank]
    imul r13,rbx,M5GlobalGPU_size
    lea rax,[g_m5_globals]
    add r13,rax

%macro UP_HREC 2
    lea rdi,[%1]
    call put_hrec
    mov [%2],rax
%endmacro

%macro UP_HREC_HALF 2
    lea rdi,[%1]
    mov esi,[g_m5_tp]
    mov edx,ebx
    call put_hrec_half
    mov [%2],rax
%endmacro

%macro UP_EXL3 5
    lea rdi,[%1]
    lea rsi,[%2]
    mov edx,%3
    mov ecx,%4
    mov r8d,%5
    call put_exl3_k12
%endmacro

    UP_HREC      h_wread,  r13+M5GlobalGPU.wide_readout_logit
    UP_HREC      h_norm,   r13+M5GlobalGPU.final_norm
    UP_HREC_HALF h_out_i8, r13+M5GlobalGPU.output_i8
    UP_HREC_HALF h_out_sc, r13+M5GlobalGPU.output_scales
    ; Reserve tok_embeddings VRAM on each rank (broadcast-uploaded once in upload_all_moe_parallel)
    lea rax,[h_tok_i8]
    mov edi,[rax+HRec.len]
    call vram_alloc_aligned
    mov [r13+M5GlobalGPU.tok_i8],rax
    lea rax,[h_tok_sc]
    mov edi,[rax+HRec.len]
    call vram_alloc_aligned
    mov [r13+M5GlobalGPU.tok_scales],rax
    UP_HREC      h_mtp_ne, r13+M5GlobalGPU.mtp_norm_e
    UP_HREC      h_mtp_nh, r13+M5GlobalGPU.mtp_norm_h
    UP_HREC      h_mtp_n,  r13+M5GlobalGPU.mtp_norm
    UP_EXL3      h_mtp_lin, r13+M5GlobalGPU.mtp_linear, M5_DIM, (M5_DIM * 2), 0

    mov eax,M5_VOCAB
    cmp dword [g_m5_tp],1
    je .v_ok
    shr eax,1
.v_ok:
    mov [r13+M5GlobalGPU.vocab_loc],eax
    imul eax,ebx
    mov [r13+M5GlobalGPU.vocab_offset],eax

    ; Upload all 45 layers (L00..L43 + L44 MTP)
    xor r14d,r14d
.lay_lp:
    cmp r14d,M5_N_TOTAL_LAYERS
    jae .rank_next
    imul r15,r14,HLayer_size
    lea rax,[h_layers]
    add r15,rax             ; r15 = &h_layers[L]

    imul rax,rbx,M5_MAX_TOTAL_LAYERS
    add rax,r14
    imul r13,rax,M5LayerGPU_size
    lea rax,[g_m5_layers]
    add r13,rax             ; r13 = &g_m5_layers[rank][L]

    lea r8,[g_m5_layer_flags]
    movzx ebp,byte [r8+r14] ; ebp = flags
    mov [r13+M5LayerGPU.flags],ebp
    lea r8,[layer_to_gdp]
    movsx eax,byte [r8+r14]
    mov [r13+M5LayerGPU.gdp_idx],eax
    lea r8,[layer_to_dsa]
    movsx eax,byte [r8+r14]
    mov [r13+M5LayerGPU.dsa_idx],eax
    lea r8,[layer_to_moe]
    movsx eax,byte [r8+r14]
    mov [r13+M5LayerGPU.moe_idx],eax

    ; Common wide-residual + norms
    UP_HREC r15+HLayer.attn_norm,  r13+M5LayerGPU.attn_norm
    UP_HREC r15+HLayer.attn_read,  r13+M5LayerGPU.attn_read_logit
    UP_HREC r15+HLayer.attn_write, r13+M5LayerGPU.attn_write_logit
    UP_HREC r15+HLayer.attn_ret,   r13+M5LayerGPU.attn_ret_logit
    UP_HREC r15+HLayer.ffn_norm,   r13+M5LayerGPU.ffn_norm
    UP_HREC r15+HLayer.ffn_read,   r13+M5LayerGPU.ffn_read_logit
    UP_HREC r15+HLayer.ffn_write,  r13+M5LayerGPU.ffn_write_logit
    UP_HREC r15+HLayer.ffn_ret,    r13+M5LayerGPU.ffn_ret_logit

    ; --- GDP-3 mixer ---
    test ebp,M5_HAS_GDP
    jz .chk_dsa
    UP_EXL3 r15+HLayer.wq,      r13+M5LayerGPU.wq,      M5_GDP_Q_DIM, M5_DIM,       1
    UP_EXL3 r15+HLayer.wk,      r13+M5LayerGPU.wk,      M5_GDP_K_DIM, M5_DIM,       1
    UP_EXL3 r15+HLayer.wv,      r13+M5LayerGPU.wv,      M5_GDP_V_DIM, M5_DIM,       1
    UP_EXL3 r15+HLayer.wo_gate, r13+M5LayerGPU.wo_gate, M5_GDP_O_DIM, M5_DIM,       1
    UP_EXL3 r15+HLayer.wo,      r13+M5LayerGPU.wo,      M5_DIM,       M5_GDP_O_DIM, 2
    mov rdi,r15
    call put_decay_beta
    mov [r13+M5LayerGPU.w_decay_beta],rax
    UP_HREC_HALF r15+HLayer.q_conv1d,      r13+M5LayerGPU.q_conv1d
    UP_HREC_HALF r15+HLayer.k_conv1d,      r13+M5LayerGPU.k_conv1d
    UP_HREC_HALF r15+HLayer.v_conv1d,      r13+M5LayerGPU.v_conv1d
    UP_HREC_HALF r15+HLayer.decay_a_log,   r13+M5LayerGPU.decay_a_log
    UP_HREC_HALF r15+HLayer.decay_dt_bias, r13+M5LayerGPU.decay_dt_bias
    UP_HREC_HALF r15+HLayer.o_norm,        r13+M5LayerGPU.o_norm

.chk_dsa:
    test ebp,M5_HAS_DSA
    jz .chk_dense
    UP_EXL3 r15+HLayer.wq, r13+M5LayerGPU.wq, M5_DSA_Q_DIM,  M5_DIM,       1
    UP_EXL3 r15+HLayer.wk, r13+M5LayerGPU.wk, M5_DSA_KV_DIM, M5_DIM,       0
    UP_EXL3 r15+HLayer.wv, r13+M5LayerGPU.wv, M5_DSA_KV_DIM, M5_DIM,       0
    UP_EXL3 r15+HLayer.wo, r13+M5LayerGPU.wo, M5_DIM,        M5_DSA_Q_DIM, 2
    UP_HREC r15+HLayer.idx_q_norm_w,     r13+M5LayerGPU.idx_q_norm_w
    UP_HREC r15+HLayer.idx_q_norm_b,     r13+M5LayerGPU.idx_q_norm_b
    UP_HREC r15+HLayer.idx_wq_b,         r13+M5LayerGPU.idx_wq_b
    UP_HREC r15+HLayer.idx_wk,           r13+M5LayerGPU.idx_wk
    UP_HREC r15+HLayer.idx_k_norm_w,     r13+M5LayerGPU.idx_k_norm_w
    UP_HREC r15+HLayer.idx_k_norm_b,     r13+M5LayerGPU.idx_k_norm_b
    UP_HREC r15+HLayer.idx_weights_proj, r13+M5LayerGPU.idx_weights_proj

.chk_dense:
    test ebp,M5_HAS_DENSE
    jz .chk_moe
    UP_EXL3 r15+HLayer.ffn_w1, r13+M5LayerGPU.ffn_w1, M5_HIDDEN_DIM, M5_DIM,        1
    UP_EXL3 r15+HLayer.ffn_w2, r13+M5LayerGPU.ffn_w2, M5_DIM,        M5_HIDDEN_DIM, 2

.chk_moe:
    test ebp,M5_HAS_MOE
    jz .lay_next
    UP_EXL3 r15+HLayer.ffn_w1, r13+M5LayerGPU.ffn_w1, M5_SHARED_HIDDEN, M5_DIM,           1
    UP_EXL3 r15+HLayer.ffn_w2, r13+M5LayerGPU.ffn_w2, M5_DIM,           M5_SHARED_HIDDEN, 2
    UP_HREC r15+HLayer.sc_read,     r13+M5LayerGPU.sc_read_logit
    UP_HREC r15+HLayer.sc_pre_norm, r13+M5LayerGPU.sc_pre_norm
    UP_HREC r15+HLayer.gate_w,      r13+M5LayerGPU.gate_w
    lea rdi,[r15+HLayer.router_biases]
    call put_router_biases
    mov [r13+M5LayerGPU.router_biases],rax
    UP_HREC      r15+HLayer.down_proj,   r13+M5LayerGPU.down_proj
    UP_HREC      r15+HLayer.latent_norm, r13+M5LayerGPU.latent_norm
    UP_HREC_HALF r15+HLayer.up_proj,     r13+M5LayerGPU.up_proj

    lea r8,[layer_to_moe]
    movsx edi,byte [r8+r14]
    mov rsi,r13
    call alloc_moe_experts

.lay_next:
    inc r14d
    jmp .lay_lp

.rank_next:
    inc ebx
    jmp .rank_lp

.all_done:
    ; If dynamic VRAM streaming is active, allocate Pool A VRAM & Pool B RAM now
    ; (trunk + all 29 MoE scale arrays are already accounted for in cur_rank_vram_used).
    cmp dword [g_ws_active],0
    je .ws_pools_done
    mov rax,[g_weight_vram_bgt]
    sub rax,[cur_rank_vram_used]
    jbe .serr
    mov ecx,[g_ws_vram_gb_opt]
    test ecx,ecx
    jz .ws_bgt_ok
    mov rdx,rcx
    shl rdx,30
    cmp rdx,rax
    cmovb rax,rdx
.ws_bgt_ok:
    xor edx,edx
    mov rcx,M5_EXP_SLOT_BYTES
    div rcx                     ; rax = n_vram_slots
    cmp rax,64
    jb .serr
    mov rcx,(M5_WS_N_RECORDS - 1)
    cmp rax,rcx
    cmova rax,rcx
    mov [g_ws_pool_a_slots],eax
    imul rsi,rax,M5_EXP_SLOT_BYTES
    mov edi,1                   ; VRAM
    call m5_alloc_contig_mgpu
    test rax,rax
    jz .serr
    mov [g_ws_pool_a_va],rax

    mov edi,0                   ; GTT
    mov rsi,(M5_WS_N_RECORDS * M5_EXP_SLOT_BYTES)
    call m5_alloc_contig_mgpu
    test rax,rax
    jz .serr
    mov [g_ws_pool_b_va],rax
.ws_pools_done:

    call upload_all_moe_parallel
    call pool_stop
    ; Release host staging buffer (only used during weight slicing/upload)
    mov rdi,[stage_buf]
    test rdi,rdi
    jz .no_stage_unmap
    mov rsi,M5_STAGE_BYTES
    mov eax,SYS_munmap
    syscall
    mov qword [stage_buf],0
.no_stage_unmap:
    ; Close the 6 shard fds and munmap shards not holding host tok_embeddings
    xor ebx,ebx
.cl_sh:
    lea rax,[shard_fds]
    mov edi,[rax+rbx*4]
    mov eax,SYS_close
    syscall
    lea rax,[shard_bases]
    mov rdi,[rax+rbx*8]
    lea rax,[shard_sizes]
    mov rsi,[rax+rbx*8]
    lea rdx,[rdi+rsi]
    mov rax,[g_m5_tok_i8_host]
    cmp rax,rdi
    jb .chk_tok_sc
    cmp rax,rdx
    jb .keep_sh
.chk_tok_sc:
    mov rax,[g_m5_tok_sc_host]
    cmp rax,rdi
    jb .unmap_sh
    cmp rax,rdx
    jb .keep_sh
.unmap_sh:
    mov eax,SYS_munmap
    syscall
.keep_sh:
    inc ebx
    cmp ebx,6
    jb .cl_sh
    call ld_get_ns
    sub rax,[ld_t_total_up_ns]
    mov [ld_t_total_up_ns],rax

    cmp dword [g_moe_gtt_cnt],0
    je .no_moe_pl
    lea rdi,[m_moe_pl1]
    call kfd_print_str
    mov edi,[g_moe_vram_cnt]
    call ld_print_u64
    lea rdi,[m_moe_pl2]
    call kfd_print_str
    mov edi,[g_moe_gtt_cnt]
    call ld_print_u64
    lea rdi,[m_nl]
    call kfd_print_str
.no_moe_pl:

    lea rdi,[m_lb_p]
    call kfd_print_str
    mov rax,[ld_t_parse_ns]
    xor edx,edx
    mov rcx,1000000
    div rcx
    mov rdi,rax
    call ld_print_u64

    lea rdi,[m_lb_t]
    call kfd_print_str
    mov rax,[ld_t_total_up_ns]
    sub rax,[ld_t_moe_copy_ns]
    sub rax,[ld_t_moe_dma_ns]
    xor edx,edx
    mov rcx,1000000
    div rcx
    mov rdi,rax
    call ld_print_u64

    lea rdi,[m_lb_mc]
    call kfd_print_str
    mov rax,[ld_t_moe_copy_ns]
    xor edx,edx
    mov rcx,1000000
    div rcx
    mov rdi,rax
    call ld_print_u64

    lea rdi,[m_lb_md]
    call kfd_print_str
    mov rax,[ld_t_moe_dma_ns]
    xor edx,edx
    mov rcx,1000000
    div rcx
    mov rdi,rax
    call ld_print_u64

    lea rdi,[m_nl]
    call kfd_print_str

    lea rdi,[m_ready]
    call kfd_print_str
    xor eax,eax
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.missing_tensor:
    mov edi,0xBAD0000B
    jmp m5_fatal
.serr:
    mov edi,0xBAD00006
    jmp m5_fatal

; ----------------------------------------------------------------------------
; m5_embed_token(edi=token_id, rsi=f32_out[3072])
; Dequantizes row tid of tok_embeddings.int8_w32 * f16_to_f32(scales) on CPU.
; ----------------------------------------------------------------------------
m5_embed_token:
    push rbx
    mov eax,edi
    imul rdx,rax,M5_DIM
    add rdx,[g_m5_tok_i8_host]      ; rdx = i8[3072]
    imul rcx,rax,(M5_DIM / 32) * 2
    add rcx,[g_m5_tok_sc_host]      ; rcx = f16[96]
    mov r8d,(M5_DIM / 32)           ; 96 groups of 32
.grp_lp:
    ; Convert IEEE754 FP16 [rcx] -> FP32 in xmm0 (pure scalar SSE2, no F16C assumption)
    movzx eax,word [rcx]
    add rcx,2
    mov r9d,eax
    and r9d,0x8000
    shl r9d,16                      ; sign
    mov r10d,eax
    shr r10d,10
    and r10d,31                     ; exp
    and eax,1023                    ; mant
    test r10d,r10d
    jz .f16_sub
    add r10d,112
    shl r10d,23
    shl eax,13
    or eax,r10d
    or eax,r9d
    jmp .f16_ok
.f16_sub:
    test eax,eax
    jz .f16_zero
    ; subnormal f16 = mant * 2^-24
    cvtsi2ss xmm0,eax
    mov eax,0x33800000              ; 2^-24
    movd xmm1,eax
    mulss xmm0,xmm1
    test r9d,r9d
    jz .f16_have
    mov eax,0x80000000
    movd xmm1,eax
    xorps xmm0,xmm1
    jmp .f16_have
.f16_zero:
    mov eax,r9d
.f16_ok:
    movd xmm0,eax
.f16_have:
    mov r11d,32
.el_lp:
    movsx eax,byte [rdx]
    inc rdx
    cvtsi2ss xmm1,eax
    mulss xmm1,xmm0
    movss [rsi],xmm1
    add rsi,4
    dec r11d
    jnz .el_lp
    dec r8d
    jnz .grp_lp
    pop rbx
    ret
