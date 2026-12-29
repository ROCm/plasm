; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/qwen38_stq/qwen38_engine.inc
; Runtime Context Struct (Q38Ctx) shared between qwen38_forward.asm and
; qwen38_main.asm (gfx1201 + gfx1151, zero libc).
; ============================================================================

%ifndef QWEN38_ENGINE_INC
%define QWEN38_ENGINE_INC

%include "qwen38_consts.inc"

struc Q38Ctx
    .weights:               resb Q38Weights_size
    .kfd_copy:              resb 128

    ; Runtime scalar config & state
    .is_unified:            resd 1
    .max_seq:               resd 1
    .pf_chunk:              resd 1
    .n_layers:              resd 1
    .ple_active:            resd 1
    .mtp_active:            resd 1
    .head_screen_active:    resd 1
    .debug_stats:           resd 1
    .karg_cursor:           resd 1
    .kfd_copy_active:       resd 1
    .cur_pos:               resd 1
    .mtp_pos:               resd 1
    .last_err:              resd 1
    ._pad0:                 resd 1

    ; Telemetry counters
    .ctx_gpu_bytes:         resq 1
    .mtp_drafts:            resq 1
    .mtp_accepts:           resq 1

    ; Host buffers (mmap)
    .hist_buf:              resq 1      ; u32[max_seq]
    .hist_buf_sz:           resq 1
    .ple_host_buf:          resq 1      ; f32[MAX_PF_CHUNK * 2560]
    .ple_host_sz:           resq 1

    ; GPU arenas & handshake GTT
    .code_va:               resq 1
    .state_arena_va:        resq 1      ; GDN conv/ssm + PLE conv + KV + QSA idx caches
    .act_arena_va:          resq 1      ; activation & prefill scratch
    .gtt_hs_va:             resq 1      ; GTT coherent host<->GPU handshake + kernarg ring
    .head_w2bit_va:         resq 1      ; 2-bit lm_head shadow

    ; GPU kernel descriptor VAs
    .k_embed_q8:            resq 1
    .k_q8_gemv:             resq 1
    .k_hc_ops:              resq 1
    .k_gdn_ops:             resq 1
    .k_attn_ops:            resq 1
    .k_moe_ops:             resq 1
    .k_had128_suh:          resq 1
    .k_spec1_n64_fast:      resq 1
    .k_spec1_n80_fast:      resq 1
    .k_spec1_n96_fast:      resq 1
    .k_spec1_n80_wmma:      resq 1
    .k_spec1_n96_wmma:      resq 1
    .k_split_reduce:        resq 1
    .k_pair1_moe_gu:        resq 1
    .k_pair1_moe_dn:        resq 1
    .k_pair1_wmma_gu:       resq 1
    .k_pair1_wmma_dn:       resq 1
    .k_spec1_moe_gu:        resq 1
    .k_spec1_moe_dn:        resq 1
    .k_build_head_n80:      resq 1
    .k_build_head_n96:      resq 1
    .k_head_screen:         resq 1
    .k_head_pick:           resq 1
    .k_head_verify_n80:     resq 1
    .k_head_verify_n96:     resq 1
    .k_stream_copy:         resq 1

    ; Constant tables on GPU
    .pair1_table_va:        resq 1      ; 21 x 16B
    .spec1_w15_va:          resq 1      ; 57 x 8B
    .yarn_inv_turns_va:     resq 1      ; 32 x f32 = inv_freq / (2*pi)

    ; Persistent per-layer state buffers (inside state_arena_va)
    .gdn_conv_va:           resq 1      ; [36, 3, 10240] f32 = 4.42 MiB
    .gdn_ssm_va:            resq 1      ; [36, 48, 128, 128] f32 = 113.2 MiB
    .ple_conv_va:           resq 1      ; [9, 10240] f32 = 360 KiB
    .kv_k_va:               resq 1      ; [13, 2, max_seq, 256] bf16x2 (12 trunk + 1 MTP)
    .kv_v_va:               resq 1      ; [13, 2, max_seq, 256] bf16x2
    .idx_k_raw_va:          resq 1      ; [13, max_seq, 128] f32
    .idx_k_pool_va:         resq 1      ; [13, max_seq/4, 128] bf16x2

    ; Activation scratch buffers (sized for B = MAX_PF_CHUNK = 64)
    .x_hc_va:               resq 1      ; [B, 4, 2560] f32 (2.56 MiB)
    .x_n4_va:               resq 1      ; [B, 4, 2560] f32
    .hc_down_va:            resq 1      ; [B, 320] f32
    .hc_up_va:              resq 1      ; [B, 4, 2560] f32
    .hc_inj_va:             resq 1      ; [B, 4] f32
    .x_mixed_va:            resq 1      ; [B, 2560] f32
    .x_h_fp16_va:           resq 1      ; [B, 6144] fp16 (for WMMA prefill)
    .ple_emb_va:            resq 1      ; [B, 2560] f32
    .ple_key_va:            resq 1      ; [B, 4, 2560] f32
    .ple_val_va:            resq 1      ; [B, 2560] f32
    .ple_gv_va:             resq 1      ; [B, 4, 2560] f32
    .ple_gvn_va:            resq 1      ; [B, 4, 2560] f32
    .qkv_buf_va:            resq 1      ; [B, 12288] f32 (GDN qkv 10240 OR Full q_gate 12288)
    .qkv_conv_va:           resq 1      ; [B, 10240] f32 (GDN conv_out OR Full Q_rope 6144)
    .gdn_z_va:              resq 1      ; [B, 6144] f32 (GDN z OR Full attn_out 6144)
    .gdn_a_va:              resq 1      ; [B, 48] f32 (or Full K_in 512)
    .gdn_b_va:              resq 1      ; [B, 48] f32 (or Full V_in 512)
    .idx_qk_va:             resq 1      ; [B, 640] f32
    .idx_q_va:              resq 1      ; [B, 4, 128] f32
    .qsa_scores_va:         resq 1      ; [B, max_seq/4] f32
    .qsa_sel_va:            resq 1      ; [B, 512] u32
    .sub_out_va:            resq 1      ; [B, 2560] f32
    .router_logits_va:      resq 1      ; [B, 512] f32
    .sh_gate_logit_va:      resq 1      ; [B] f32
    .sh_gate_va:            resq 1      ; [B, 640] f32
    .sh_up_va:              resq 1      ; [B, 640] f32
    .sh_down_va:            resq 1      ; [B, 2560] f32
    .moe_mid_va:            resq 1      ; [B, 10, 640] f32
    .moe_dn_slot_va:        resq 1      ; [B, 10, 2560] f32
    .split_buf_va:          resq 1      ; [8, 12288] f32 (split_k scratch)
    .logits_va:             resq 1      ; [248320] f32 (993 KiB)
    .head_scores_va:        resq 1      ; [1940] f32 (2-bit screen chunk scores)
    .head_hot_va:           resq 1      ; [64] u32 (top-H chunk indices)
    .head_pval_va:          resq 1      ; [64] f32
    .head_pidx_va:          resq 1      ; [64] u32
    .mtp_xhc_save_va:       resq 1      ; [4, 2560] f32 (saved post-L47 stream for MTP-1)
    .mtp_en_va:             resq 1      ; [2560] f32
    .mtp_hn_va:             resq 1      ; [4, 2560] f32

    ; GTT handshake offsets inside 1 MiB gtt_hs_va:
    ;   +0x00000 kernarg ring (512 KiB), +0x80000 tok_ids[64], +0x80100 topk_ids,
    ;   +0x80C00 topk_w, +0x81800 argmax, +0x82000..+0x98000 MoE ptr/rate/list arrays.
endstruc

%define Q38_HS_KARG_OFF         0x00000
%define Q38_HS_TOKS_OFF         0x80000
%define Q38_HS_TOPK_IDS_OFF     0x80100
%define Q38_HS_TOPK_W_OFF       0x80C00
%define Q38_HS_ARGMAX_ID_OFF    0x81800
%define Q38_HS_ARGMAX_VAL_OFF   0x81804
%define Q38_HS_MOE_GPTRS_OFF    0x82000
%define Q38_HS_MOE_UPTRS_OFF    0x83000
%define Q38_HS_MOE_DPTRS_OFF    0x84000
%define Q38_HS_MOE_GSUH_OFF     0x85000
%define Q38_HS_MOE_GSVH_OFF     0x86000
%define Q38_HS_MOE_USUH_OFF     0x87000
%define Q38_HS_MOE_USVH_OFF     0x88000
%define Q38_HS_MOE_DSUH_OFF     0x89000
%define Q38_HS_MOE_DSVH_OFF     0x8A000
%define Q38_HS_MOE_GN_OFF       0x8B000
%define Q38_HS_MOE_UN_OFF       0x8B800
%define Q38_HS_MOE_DN_OFF       0x8C000
%define Q38_HS_MOE_UCNT_OFF     0x8C800
%define Q38_HS_MOE_UOFF_OFF     0x8D000
%define Q38_HS_MOE_TLIST_OFF    0x8D800
%define Q38_HS_MOE_SLIST_OFF    0x8E800
%define Q38_HS_TOTAL_BYTES      0x100000    ; 1 MiB

%endif
