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
    .mtp_depth:             resd 1      ; 0 = off, 1..3 = speculative draft depth
    .ring_n:                resd 1      ; state ring slots (1 when MTP off, else mtp_depth + 1)
    .ring_cur:              resd 1      ; committed state ring slot (0..ring_n-1)
    .verify_mode:           resd 1      ; internal: 1 during q38_forward_verify
    ._pad0:                 resd 1

    ; Telemetry counters
    .ctx_gpu_bytes:         resq 1
    .mtp_drafts:            resq 1
    .mtp_accepts:           resq 1
    .prof_t0:               resq 1
    ; Phase profile buckets (ns, active only when debug_stats != 0):
    ;   0=ple_io 1=ple_gpu 2=hc 3=gdn_proj 4=gdn_scan 5=attn_proj
    ;   6=attn_core 7=router_sh 8=moe_res 9=moe_gpu 10=lm_head 11=other
    .prof_ns:               resq 12

    ; Host buffers (mmap)
    .hist_buf:              resq 1      ; u32[max_seq]
    .hist_buf_sz:           resq 1
    .ple_host_buf:          resq 1      ; f32[MAX_PF_CHUNK * 2560]
    .ple_host_sz:           resq 1

    ; GPU arenas & handshake GTT
    .code_va:               resq 1
    .state_arena_va:        resq 1      ; GDN conv/ssm + PLE conv + KV + QSA idx caches
    .act_arena_va:          resq 1      ; activation & prefill scratch
    .lm_xhc_va:             resq 1      ; lazy Layer-Major prefill x_hc[n_prompt, 4, 2560]
    .lm_xhc_bytes:          resq 1
    .gtt_hs_va:             resq 1      ; GTT coherent host<->GPU handshake + kernarg ring
    .head_w2bit_va:         resq 1      ; 2-bit lm_head shadow

    ; GPU kernel descriptor VAs
    .k_embed_q8:            resq 1
    .k_q8_gemv:             resq 1
    .k_hc_ops:              resq 1
    .k_gdn_ops:             resq 1
    .k_attn_ops:            resq 1
    .k_moe_ops:             resq 1
    .k_moe_prep_res:        resq 1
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
    .res_exp_va_gpu:        resq 1      ; u64[24576] GPU-resident expert base VAs (zero-sync prep)
    .res_exp_meta_gpu:      resq 1      ; Q38ExpMeta[24576] GPU-resident metadata (zero-sync prep)

    ; Persistent per-layer state buffers (inside state_arena_va; ring_n slots for GDN/PLE)
    .gdn_conv_va:           resq 1      ; [ring_n, 36, 3, 10240] f32
    .gdn_ssm_va:            resq 1      ; [ring_n, 36, 48, 128, 128] f32
    .ple_conv_va:           resq 1      ; [ring_n, 9, 10240] f32
    .gdn_conv_ring_stride:  resq 1      ; 36 * 3 * 40960 = 4,423,680 B
    .gdn_ssm_ring_stride:   resq 1      ; 36 * 48 * 65536 = 113,246,208 B
    .ple_conv_ring_stride:  resq 1      ; 9 * 40960 = 368,640 B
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
%define Q38_HS_TOKS_OFF         0x80000     ; 256 * 4 = 1024 B
%define Q38_HS_TOPK_IDS_OFF     0x80400     ; 256 * 10 * 4 = 10240 B
%define Q38_HS_TOPK_W_OFF       0x82C00     ; 256 * 10 * 4 = 10240 B
%define Q38_HS_ARGMAX_ID_OFF    0x85400     ; 8 * 4 = 32 B
%define Q38_HS_ARGMAX_VAL_OFF   0x85420     ; 8 * 4 = 32 B
%define Q38_HS_MOE_GPTRS_OFF    0x86000     ; 1024 * 8 = 8192 B
%define Q38_HS_MOE_UPTRS_OFF    0x88000     ; 1024 * 8 = 8192 B
%define Q38_HS_MOE_DPTRS_OFF    0x8A000     ; 1024 * 8 = 8192 B
%define Q38_HS_MOE_GSUH_OFF     0x8C000     ; 1024 * 8 = 8192 B
%define Q38_HS_MOE_GSVH_OFF     0x8E000     ; 1024 * 8 = 8192 B
%define Q38_HS_MOE_USUH_OFF     0x90000     ; 1024 * 8 = 8192 B
%define Q38_HS_MOE_USVH_OFF     0x92000     ; 1024 * 8 = 8192 B
%define Q38_HS_MOE_DSUH_OFF     0x94000     ; 1024 * 8 = 8192 B
%define Q38_HS_MOE_DSVH_OFF     0x96000     ; 1024 * 8 = 8192 B
%define Q38_HS_MOE_GN_OFF       0x98000     ; 1024 * 4 = 4096 B
%define Q38_HS_MOE_UN_OFF       0x99000     ; 1024 * 4 = 4096 B
%define Q38_HS_MOE_DN_OFF       0x9A000     ; 1024 * 4 = 4096 B
%define Q38_HS_MOE_UCNT_OFF     0x9B000     ; 1024 * 4 = 4096 B
%define Q38_HS_MOE_UOFF_OFF     0x9C000     ; 1024 * 4 = 4096 B
%define Q38_HS_MOE_TLIST_OFF    0x9D000     ; 2560 * 4 = 10240 B (pad to 0xA0000)
%define Q38_HS_MOE_SLIST_OFF    0xA0000     ; 2560 * 4 = 10240 B (pad to 0xA3000)
%define Q38_HS_TOTAL_BYTES      0x100000    ; 1 MiB

%endif
