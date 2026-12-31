; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/hy41_flash/hy41_engine.inc
; Runtime Context & Init Config Layout for Hy4.1-Flash STQ Engine.
; ============================================================================

%ifndef HY41_ENGINE_INC
%define HY41_ENGINE_INC

%include "hy41_consts.inc"

%define HY41_DEFAULT_MAX_SEQ        4096
%define HY41_DEFAULT_PF_CHUNK       512
%define HY41_MAX_PF_CHUNK           512
%define HY41_MAX_MOE_VIRT           1024        ; 512 experts + extra slices when cnt > 64
%define HY41_KARG_SLOTS             4096
%define HY41_KARG_STRIDE            256
%define HY41_HEAD_SCREEN_H          64
%define HY41_HEAD_W2BIT_BYTES       (((HY41_HEAD_CHUNKS * (HY41_HIDDEN / 128) * 4352) + 4095) & ~4095)
%define HY41_PP2_SPLIT_LAYER        21          ; Card 0 = L0..20 (~21.5 GiB), Card 1 = L21..41 (~22.3 GiB)
%define HY41_DEFAULT_ENGRAM_ROWS    65536       ; per module (~6.4 MiB x 4 = 25.6 MiB RAM default)

; ============================================================================
; Hy41InitCfg (96 bytes)
; ============================================================================
struc Hy41InitCfg
    .pack_dir:          resq 1      ; +0x00 NUL-terminated pack dir
    .ws_mode:           resd 1      ; +0x08 WS_MODE_* (0 = auto)
    .is_unified:        resd 1      ; +0x0C 1 = gfx1151 APU, 0 = gfx1201 discrete
    .pool_a_bytes:      resq 1      ; +0x10 Pool A VRAM budget (0 = default)
    .pool_b_bytes:      resq 1      ; +0x18 Pool B RAM/Unified budget (0 = default)
    .promote_thresh:    resd 1      ; +0x20 LFU threshold (0 = default 2)
    .use_odirect:       resd 1      ; +0x24 1 = O_DIRECT, 0 = buffered
    .max_seq:           resd 1      ; +0x28 max context length (0 = default 4096)
    .no_engram:         resd 1      ; +0x2C 1 = disable Engram
    .debug_stats:       resd 1      ; +0x30 1 = print layer norms + top token
    .engram_cache_rows: resd 1      ; +0x34 RowCache rows/table (0 = default)
    .no_head_screen:    resd 1      ; +0x38 1 = disable 2-bit lm_head screen
    .pf_chunk:          resd 1      ; +0x3C prefill chunk size (0 = 64, 1 = serial)
    .smoke_layers:      resd 1      ; +0x40 0 = all 42, >0 = partial smoke N
    .pp2:               resd 1      ; +0x44 1 = 2x R9700 Layer-21 resident split
    .split_layer:       resd 1      ; +0x48 split layer (0 = default 21)
    .use_dfly:          resd 1      ; +0x4C 1 = enable DFly2.1 speculative drafter
    .pool_a1_bytes:     resq 1      ; +0x50 Card 1 Pool A budget (0 = default)
    .dfly_max_draft:    resd 1      ; +0x58 max draft tokens (0 = default 3, 1..7)
    ._pad:              resd 1      ; +0x5C
endstruc                            ; 96 bytes

; ============================================================================
; Hy41Ctx - Complete zero-libc runtime state for Hy4.1-Flash
; ============================================================================
struc Hy41Ctx
    ; Embedded PackIndex pointer (mmap'd) + 2-Pool WsEngine (Card 0 & optional Card 1)
    .idx:                   resq 1                  ; Hy41PackIndex* (mmap)
    .idx_sz:                resq 1
    .ws:                    resb WsEngine_size      ; Card 0 (or unified) WsEngine
    .ws_c1:                 resb WsEngine_size      ; Card 1 WsEngine (when pp2=1)
    .ws_meta:               resq 1
    .ws_meta_sz:            resq 1
    .ws_c1_meta:            resq 1
    .ws_c1_meta_sz:         resq 1
    .ws_recs:               resq 1                  ; WsRecDesc[20992]
    .ws_recs_sz:            resq 1
    .ws_pool_a_va:          resq 1
    .ws_pool_a_bytes:       resq 1
    .ws_pool_b_va:          resq 1
    .ws_pool_b_bytes:       resq 1
    .ws_c1_pool_a_va:       resq 1
    .ws_c1_pool_a_bytes:    resq 1
    .ws_active:             resd 1
    .ws_c1_active:          resd 1
    .ws_fds:                resd HY41_N_LAYERS      ; open fds for model-layer-01..41

    ; Async copy queues for WsEngine Mode 1/2
    .kfd_copy:              resb 128
    .kfd_copy_c1:           resb 128
    .kfd_copy_active:       resd 1
    .kfd_copy_c1_active:    resd 1

    ; Engram hash & 4 SSD tables
    .engram_hash:           resb Hy41EngramHash_size
    .engram_tables:         resb (4 * Hy41EngramTable_size)
    .engram_lookup:         resq 1                  ; i32[120818] host mmap
    .engram_lookup_sz:      resq 1
    .engram_active_mask:    resd 1                  ; bits 0..3 for modules 0..3

    ; Runtime scalar config
    .is_unified:            resd 1
    .max_seq:               resd 1
    .n_layers:              resd 1
    .trunk_n:               resd 1                  ; 80 or 96
    .pf_chunk:              resd 1
    .debug_stats:           resd 1
    .head_screen_active:    resd 1
    .pp2:                   resd 1
    .split_layer:           resd 1
    .pp2_cur_dev:           resd 1
    .karg_cursor:           resd 1
    .last_err:              resd 1
    .all_experts_resident:  resd 1
    .lm_prefill_active:     resd 1
    .dfly_active:           resd 1                  ; 1 when DFly2.1 loaded & active
    .dfly_max_draft:        resd 1                  ; 1..7 (default 3)
    .dfly_picks_valid:      resd 1                  ; 1 when sparse picks saved for current pos
    .res_exp_tbl_va:        resq 1                  ; [41, 512, 128B] GPU resident expert table
    .dfly_weights_va:       resq 1                  ; DFly2.1 GPU weights + decoded kv_b
    .dfly_weights_bytes:    resq 1

    ; Total GPU memory allocated (for Peak memory GiB reporting)
    .total_gpu_bytes:       resq 1
    .weights_va_c0:         resq 1
    .weights_bytes_c0:      resq 1
    .weights_va_c1:         resq 1
    .weights_bytes_c1:      resq 1
    .kv_arena_c0:           resq 1
    .kv_arena_c1:           resq 1
    .act_arena_c0:          resq 1
    .act_arena_c1:          resq 1
    .lm_xhc_va:             resq 1                  ; lazy Layer-Major prefill x_hc[n_toks, 4, 3072]
    .lm_xhc_bytes:          resq 1
    .gtt_hs_va:             resq 1                  ; Coherent shared GTT handshake & karg ring
    .code_va:               resq 1                  ; Executable kernel blobs (shared across cards)
    .head_w2bit_va:         resq 1                  ; 2-bit screened lm_head shadow

    ; Host token history & per-expert group map
    .hist_buf:              resq 1                  ; u32[max_seq]
    .hist_buf_sz:           resq 1
    .expert_grp_tbl:        resq 1                  ; u8[42 * 512] -> rate_group idx
    .expert_grp_sz:         resq 1

    ; GPU Kernel Descriptor VAs (25 kernels)
    ; 11 custom Hy4.1 kernels
    .k_bf16_gemm:           resq 1
    .k_bf16_wmma:           resq 1
    .k_ihc_pre:             resq 1
    .k_ihc_post:            resq 1
    .k_mla_prep:            resq 1
    .k_mla_absorb:          resq 1
    .k_mla_attn:            resq 1
    .k_mla_attn_wmma:       resq 1
    .k_idx_pool:            resq 1
    .k_idx_score_topk:      resq 1
    .k_router_top16:        resq 1
    .k_engram:              resq 1
    .k_aux:                 resq 1
    .k_dfly:                resq 1
    ; Shared STQ & streaming kernels
    .k_embed_spec1:         resq 1
    .k_spec1_n64_fast:      resq 1
    .k_spec1_n80_fast:      resq 1
    .k_spec1_n96_fast:      resq 1
    .k_spec1_n64_wmma:      resq 1
    .k_spec1_n80_wmma:      resq 1
    .k_spec1_n96_wmma:      resq 1
    .k_had128_suh:          resq 1
    .k_had128_q8:           resq 1
    .k_dequant_i8:          resq 1
    .k_wmma_i8:             resq 1
    .k_split_reduce:        resq 1
    .k_moe_gu:              resq 1
    .k_moe_dn:              resq 1
    .k_wmma_moe_gu:         resq 1
    .k_wmma_moe_dn:         resq 1
    .k_build_head_2bit:     resq 1
    .k_head_screen_2bit:    resq 1
    .k_head_pick_toph:      resq 1
    .k_head_verify_n80:     resq 1
    .k_head_verify_n96:     resq 1
    .k_stream_copy:         resq 1

    ; Constant GPU tables (uploaded in gtt_hs_va)
    .pair1_table_va:        resq 1
    .freqs_10k_va:          resq 1
    .freqs_10m_va:          resq 1

    ; Per-layer KV & Indexer caches (indexed by layer 0..41.)
    .c_kv_va:               resq HY41_N_LAYERS      ; bf16[cap, 512]
    .k_pe_va:               resq HY41_N_LAYERS      ; bf16[cap, 64]
    .idx_tok_keys_va:       resq HY41_N_LAYERS      ; f32[max_seq, 128] (sparse only)
    .idx_pooled_va:         resq HY41_N_LAYERS      ; f32[max_seq/4, 128] (sparse only)
    .idx_pooled_cnt:        resd HY41_N_LAYERS      ; number of complete pooled groups so far

    ; Activation scratch VAs (active device, swapped on --pp2 handoff.)
    ; Sized for B <= 64 (HY41_MAX_PF_CHUNK) so decode & prefill share 1 clean arena.
    .x_hc_va:               resq 1                  ; f32[64, 4, 3072]   (3.0 MiB)
    .hc_post_va:            resq 1                  ; f32[64, 4]         (1 KiB)
    .h_norm_va:             resq 1                  ; f32[64, 3072]      (0.75 MiB)
    .x_had_va:              resq 1                  ; fp16[256, 16384] / i8_x (8.0 MiB)
    .i8_xsc_va:             resq 1                  ; f32[256, 128] (128 KiB)
    .i8_w_va:               resq 1                  ; i8[max trunk N*K = 48 MiB]
    .i8_wsc_va:             resq 1                  ; f32[max trunk N*(K/128) = 2 MiB]
    .q_a_va:                resq 1                  ; f32[64, 1024]      (0.25 MiB)
    .q_resid_va:            resq 1                  ; f32[64, 1024]      (0.25 MiB)
    .q_full_va:             resq 1                  ; f32[64, 64, 256]   (4.0 MiB)
    .kv_a_va:               resq 1                  ; f32[64, 576]       (144 KiB)
    .q_lat_va:              resq 1                  ; f32[64, 64, 512]   (8.0 MiB)
    .u_lat_va:              resq 1                  ; f32[64, 64, 512]   (8.0 MiB)
    .gate_buf_va:           resq 1                  ; f32[64, 16384]     (4.0 MiB)
    .v_gated_va:            resq 1                  ; f32[64, 16384]     (4.0 MiB)
    .sub_out_va:            resq 1                  ; f32[64, 3072]      (0.75 MiB)
    .idx_q_va:              resq 1                  ; f32[64, 2048]      (0.5 MiB)
    .idx_raw_k_va:          resq 1                  ; f32[64, 128]       (32 KiB)
    .idx_hw_va:             resq 1                  ; f32[64, 16]        (4 KiB)
    .idx_scores_va:         resq 1                  ; f32[64, max_seq/4] (up to 4 MiB)
    .idx_sel_va:            resq 1                  ; i32[64, 512]       (128 KiB)
    .dense_g_va:            resq 1                  ; f32[64, 13824]     (3.38 MiB)
    .dense_u_va:            resq 1                  ; f32[64, 13824]     (3.38 MiB)
    .router_lg_va:          resq 1                  ; f32[64, 512]       (128 KiB)
    .lat_in_va:             resq 1                  ; f32[64, 1536]      (384 KiB)
    .moe_mid_va:            resq 1                  ; f32[64, 16, 1536]  (6.0 MiB)
    .moe_dn_slot_va:        resq 1                  ; f32[64, 16, 1536]  (6.0 MiB)
    .moe_routed_va:         resq 1                  ; f32[64, 1536]      (384 KiB)
    .moe_up_va:             resq 1                  ; f32[64, 3072]      (0.75 MiB)
    .shared_g_va:           resq 1                  ; f32[64, 1536]      (384 KiB)
    .shared_u_va:           resq 1                  ; f32[64, 1536]      (384 KiB)
    .shared_out_va:         resq 1                  ; f32[64, 3072]      (0.75 MiB)
    .eng_u_va:              resq 1                  ; f32[64, 1536]      (384 KiB)
    .eng_v_va:              resq 1                  ; f32[64, 3072]      (0.75 MiB)
    .eng_keys_va:           resq 1                  ; f32[4, 64, 3072]   (3.0 MiB)
    .logits_va:             resq 1                  ; f32[120832]        (472 KiB)
    .split_buf_va:          resq 1                  ; f32[8, 16384]      (512 KiB)
    .head_pval_va:          resq 1                  ; f32[944]
    .head_pidx_va:          resq 1                  ; u32[944]
    .head_hot_va:           resq 1                  ; u32[64]
    .head_vval_va:          resq 1                  ; f32[64]
    .head_vidx_va:          resq 1                  ; u32[64]

    ; Card 1 activation arena base (for --pp2 device swap)
    .act_c0_base:           resq 1
    .act_c1_base:           resq 1
    .act_arena_sz:          resq 1
    .hop_x_hc_va:           resq 1                  ; shared GTT_NC f32[64, 4, 3072] for --pp2 L21 hop

    ; Coherent GTT handshake buffers (CPU + GPU visible)
    .karg_ring_va:          resq 1                  ; 2048 x 256 B
    .tok_ids_va:            resq 1                  ; u32[64]
    .eng_raw_va:            resq 1                  ; u8[64 * 16 * 98] (~100 KiB)
    .eng_live_va:           resq 1                  ; f32[64]
    .topk_ids_va:           resq 1                  ; u32[64 * 16]
    .topk_w_va:             resq 1                  ; f32[64 * 16]
    ; Per-unique-expert pointer arrays (up to 512 unique experts in a B=64 prefill batch.)
    .gate_ptrs_va:          resq 1                  ; u64[512]
    .up_ptrs_va:            resq 1                  ; u64[512]
    .dn_ptrs_va:            resq 1                  ; u64[512]
    .gate_suh_ptrs_va:      resq 1                  ; u64[512]
    .gate_svh_ptrs_va:      resq 1                  ; u64[512]
    .up_suh_ptrs_va:        resq 1                  ; u64[512]
    .up_svh_ptrs_va:        resq 1                  ; u64[512]
    .dn_suh_ptrs_va:        resq 1                  ; u64[512]
    .dn_svh_ptrs_va:        resq 1                  ; u64[512]
    .gate_n_va:             resq 1                  ; u32[512]
    .up_n_va:               resq 1                  ; u32[512]
    .dn_n_va:               resq 1                  ; u32[512]
    .uniq_mask_va:          resq 1                  ; u32[64]  (B=1 fast path)
    .uniq_slots_va:         resq 1                  ; u32[64]  (B=1 fast path)
    .uniq_cnt_va:           resq 1                  ; u32[512] (B>1 WMMA path)
    .uniq_off_va:           resq 1                  ; u32[512] (B>1 WMMA path)
    .tok_list_va:           resq 1                  ; u32[64*16]
    .slot_list_va:          resq 1                  ; u32[64*16]
    .argmax_id_va:          resq 1                  ; u32[1]
    .argmax_val_va:         resq 1                  ; f32[1]
    ; DFly2.1 coherent GTT IDs & persistent GPU handover buffers
    .dfly_tok_ids_va:       resq 1                  ; u32[8] (coherent GTT)
    .dfly_out_ids_va:       resq 1                  ; u32[8] (coherent GTT: drafted or verify argmax IDs)
    .dfly_h_verify_va:      resq 1                  ; f32[8, 3072] (GPU: target h_final handover)
    .dfly_picks_verify_va:  resq 1                  ; i32[5, 8, 512] (GPU: target sparse picks at 25..41)
    .dfly_x_va:             resq 1                  ; f32[7, 3072] (GPU: DFly residual stream)
    .dfly_e_va:             resq 1                  ; f32[2, 3072] (GPU: embed([t1, mask]))
    .dfly_f_va:             resq 1                  ; f32[3072]    (GPU: eh_proj output)
    .dfly_pair_va:          resq 1                  ; f32[6144]    (GPU: concat RMSNorm pair)
    .dfly_hf_va:            resq 1                  ; f32[7, 3072] (GPU: final_norm(dfly_x))
    .dfly_logits_va:        resq 1                  ; f32[8, 120832] (GPU: batched verify/draft logits, 3.7 MiB)
    .dfly_delta_va:         resq 1                  ; f32[120832]  (GPU: logit_correction delta)
    .dfly_lc_low_va:        resq 1                  ; f32[128]     (GPU: lc_down output)
    .dfly_picks_va:         resq 1                  ; i32[7, 514]  (GPU: prepared drafter sparse picks)

    ; Host scratch for MoE dedup & WsEngine pinning
    .moe_uniq_eids:         resd 512
    .moe_rec_ids:           resd 512
    .moe_rec_vas:           resq 512
    .moe_eid_to_u:          resw 512                ; 0xFFFF = unseen
    .moe_raw_cnt:           resd 512
    .moe_raw_off:           resd 512
    .eng_row_ids:           resd (HY41_MAX_PF_CHUNK * 16) ; up to 256 tokens x 16 heads
endstruc

%define HY41_PROF_N_PHASES          14
%define HY41_P_EMBED                0
%define HY41_P_ENG_IO               1
%define HY41_P_ENG_GPU              2
%define HY41_P_IHC                  3
%define HY41_P_MLA_STQ              4
%define HY41_P_MLA_KVA              5
%define HY41_P_MLA_ABSORB           6
%define HY41_P_MLA_ATTN             7
%define HY41_P_INDEXER              8
%define HY41_P_DENSE_FFN            9
%define HY41_P_ROUTER_SH            10
%define HY41_P_MOE_WS_HOST          11
%define HY41_P_MOE_ROUTED           12
%define HY41_P_LM_HEAD              13

struc Hy41Prof
    .enabled:               resd 1
    .pf_calls:              resd 1
    .dec_calls:             resd 1
    ._pad:                  resd 1
    .t0_ns:                 resq 1
    .pf_ns:                 resq HY41_PROF_N_PHASES
    .dec_ns:                resq HY41_PROF_N_PHASES
endstruc

%endif
