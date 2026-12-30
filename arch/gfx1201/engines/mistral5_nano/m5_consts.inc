; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/m5_consts.inc — Mistral 5 Nano (NemoChonk-Nano-95B-A7B-Preview)
; Pure-ASM ROCm/Plasm constants, layer table, tensor structs & arena offsets.
; Supports TP=1 (single GPU, e.g. Strix Halo 128 GiB) and TP=2 (2x R9700).
; ============================================================================

%define M5_DIM              3072
%define M5_HIDDEN_DIM       12288
%define M5_VOCAB            262144
%define M5_MAX_TP           2

; Maximum runtime capacities (cover both Nano-95B and Flash-422B)
%define M5_MAX_SUBLAYERS    128
%define M5_MAX_TOTAL_LAYERS 64
%define M5_MAX_GDP_LAYERS   48
%define M5_MAX_DSA_TOTAL    16
%define M5_MAX_MOE_TOTAL    40
%define M5_MAX_DIM          5632
%define M5_MAX_HIDDEN_DIM   22528
%define M5_MAX_LATENT_DIM   1536
%define M5_MAX_EXP_HIDDEN   7168
%define M5_WS_MAX_RECORDS   (M5_MAX_MOE_TOTAL * M5_N_EXPERTS)
%define M5_EXP_DESC_BYTES   64

; Checkpoint-grouped layers (Nano defaults; runtime counts live in g_m5_cfg)
%define M5_N_MAIN_LAYERS    44
%define M5_N_TOTAL_LAYERS   45
%define M5_MTP_LAYER_IDX    44
%define M5_N_GDP_LAYERS     32
%define M5_N_DSA_LAYERS     8
%define M5_N_DSA_TOTAL      9       ; 8 main + 1 MTP
%define M5_N_MOE_LAYERS     28
%define M5_N_MOE_TOTAL      29      ; 28 main + 1 MTP
%define M5_N_DENSE_LAYERS   4

; Layer kind flags (bitmask)
%define M5_HAS_GDP          1
%define M5_HAS_DSA          2
%define M5_HAS_MOE          4
%define M5_HAS_DENSE        8
%define M5_IS_MTP           16

; Wide-Residual
%define M5_N_STREAMS        3       ; S[3, 3072] in FP32 = 36,864 B

; GDP-3 linear attention (full dims; divided by TP per rank)
%define M5_GDP_HEADS        24
%define M5_GDP_DK           128
%define M5_GDP_DV           64
%define M5_GDP_HH           3       ; num_householder
%define M5_GDP_CONV_K       4
%define M5_GDP_Q_DIM        3072    ; 24 * 128
%define M5_GDP_K_DIM        9216    ; 24 * 3 * 128
%define M5_GDP_V_DIM        4608    ; 24 * 3 * 64
%define M5_GDP_O_DIM        1536    ; 24 * 64
%define M5_GDP_BETA_DIM     72      ; 24 * 3

; DSA Sparse MQA + FP8 Lightning Indexer (NoPE)
%define M5_DSA_Q_HEADS      16
%define M5_DSA_KV_HEADS     1
%define M5_DSA_HEAD_DIM     256
%define M5_DSA_Q_DIM        4096    ; 16 * 256
%define M5_DSA_KV_DIM       256     ; 1 * 256
%define M5_DSA_TOPK         2048
%define M5_IDX_HEADS        4
%define M5_IDX_DIM          128
%define M5_IDX_Q_DIM        512     ; 4 * 128

; Latent-768 Shortcut MoE
%define M5_N_EXPERTS        512
%define M5_TOPK_EXPERTS     10
%define M5_LATENT_DIM       768
%define M5_EXPERT_HIDDEN    4096
%define M5_SHARED_HIDDEN    4096

; MTP-3
%define M5_MTP_DEPTH        3
%define M5_MTP_MAX_M        4       ; depth + 1 verify rows

; EXL3-MUL24 tile byte sizes (16x16 tiles)
%define M5_TILE_K6_BYTES    96      ; K2=6 (3.0 bpw, 24 u32)
%define M5_TILE_K7_BYTES    112     ; K2=7 (3.5 bpw, 28 u32)
%define M5_TILE_K12_BYTES   192     ; K2=12 (6.0 bpw, 48 u32)
%define M5_EXL3_MUL24       0x00DCD12D

; Per-expert trellis byte sizes (exact)
; w1: [N=4096, K=768] -> (768/16)*(4096/16)*96  = 48*256*96  = 1,179,648 B
; w2: [N=768, K=4096] -> (4096/16)*(768/16)*112 = 256*48*112 = 1,376,256 B
%define M5_EXP_W1_TR_STRIDE 1179648
%define M5_EXP_W2_TR_STRIDE 1376256
%define M5_EXP_SLOT_BYTES   (M5_EXP_W1_TR_STRIDE + M5_EXP_W2_TR_STRIDE) ; 2,555,904 B (39 * 64 KiB)
%define M5_STRIDE_PTR_TABLE 1       ; stride_trellis == 1 => trellis_base is u64[512] slot VA table
%define M5_WS_N_RECORDS     (M5_N_MOE_TOTAL * M5_N_EXPERTS)             ; 14,848 routed experts
%define M5_EXP_W1_SUH_BYTES 1536    ; 768 * 2 (FP16)
%define M5_EXP_W1_SVH_BYTES 8192    ; 4096 * 2 (FP16)
%define M5_EXP_W2_SUH_BYTES 8192    ; 4096 * 2 (FP16)
%define M5_EXP_W2_SVH_BYTES 1536    ; 768 * 2 (FP16)

; Context & KV cache defaults (runtime --max-seq supports up to M5_MAX_SEQ_LIMIT)
%ifndef M5_MAX_SEQ
%define M5_MAX_SEQ          131072
%endif
%define M5_MAX_SEQ_LIMIT    1064960 ; 1M (1,048,576) + 16K output headroom
%define M5_PF_IDX_TILE      64      ; Tiled DSA indexer scoring width (caps PF_IDX_SCORES <= 260 MiB @ 1M)
%ifndef M5_MAX_B
%define M5_MAX_B            8
%endif
%ifndef M5_PF_MAX_M
%define M5_PF_MAX_M         1024
%endif

; FP8 E4M3FN KV + Indexer cache per-layer SoA layout (sized dynamically at init from g_max_seq):
;   k_fp8:    [g_max_seq, 256] U8
;   k_scale:  [g_max_seq] F32
;   v_fp8:    [g_max_seq, 256] U8
;   v_scale:  [g_max_seq] F32
;   ki_fp8:   [g_max_seq, 128] U8
;   ki_scale: [g_max_seq] F32

; Alignment helper
%define M5_ALIGN64(x)       (((x) + 63) & ~63)

; ============================================================================
; Runtime model geometry & pack configuration (Nano-95B / Flash-422B, EXL3 / STQ)
; ============================================================================
struc M5Config
    .is_stq:            resd 1      ; 0 = legacy EXL3-INT8, 1 = mistral5_stq_v1
    .dim:               resd 1      ; 3072 (Nano) | 5632 (Flash)
    .hidden_dim:        resd 1      ; 12288 (Nano) | 22528 (Flash)
    .n_main_layers:     resd 1      ; 44 (Nano) | 56 (Flash)
    .n_total_layers:    resd 1      ; 45 (Nano) | 57 (Flash)
    .mtp_layer_idx:     resd 1      ; 44 (Nano) | 56 (Flash)
    .n_gdp_layers:      resd 1      ; 32 (Nano) | 40 (Flash)
    .n_dsa_layers:      resd 1      ; 8 (Nano) | 12 (Flash)
    .n_dsa_total:       resd 1      ; 9 (Nano) | 13 (Flash)
    .n_moe_layers:      resd 1      ; 28 (Nano) | 36 (Flash)
    .n_moe_total:       resd 1      ; 29 (Nano) | 37 (Flash)
    .gdp_heads:         resd 1      ; 24 (Nano) | 40 (Flash)
    .dsa_q_heads:       resd 1      ; 16 (Nano) | 32 (Flash)
    .idx_heads:         resd 1      ; 4 (Nano) | 8 (Flash)
    .latent_dim:        resd 1      ; 768 (Nano) | 1536 (Flash)
    .expert_hidden:     resd 1      ; 4096 (Nano) | 7168 (Flash)
    .shared_hidden:     resd 1      ; 4096 (Nano) | 7168 (Flash)
    .bias_on_logits:    resd 1      ; 0 (Nano score) | 1 (Flash logit)
    .gdp_decay_lb:      resd 1      ; f32: 0 (-1e30f) | 0xC1A00000 (-20.0f)
    .mtp_shortcut_moe:  resd 1      ; 1 (Nano) | 0 (Flash)
    .stq_pair1_flags:   resd 1      ; bit0: pair_major(1), bits2:1: win_mode(0=w16,1=w18,2=w16_18)
    .n_exp_loc:         resd 1      ; 512 (TP1) | 256 (TP2)
    .ws_slot_bytes:     resd 1      ; slot size for WsEngine (2,555,904 EXL3, runtime max STQ)
    .ws_n_records:      resd 1      ; n_moe_total * n_exp_loc
    .ws_mode:           resd 1      ; WS_MODE_RAM_TO_VRAM or WS_MODE_SSD_TO_RAM_TO_VRAM
    .ws_n_host_slots:   resd 1      ; Pool B slot count
    .ws_cfg_flags:      resd 1      ; 0 or WS_CFG_SLRU
    ._pad_cfg:          resd 1
endstruc

; ============================================================================
; EXL3 / FAST6-G1 tensor descriptor (4 x u64 = 32 bytes, GPU VAs on a single rank)
;   EXL3:     trellis, suh, svh, dims=(K<<16)|N, k2=12
;   FAST6-G1: trellis=w_i32, suh=sc_f32, svh=0, dims=(K<<16)|N, k2=(k_off_g<<16)|k_words
; ============================================================================
struc Exl3W
    .trellis:   resq 1      ; GPU VA of trellis (EXL3) or w_i32 (FAST6-G1)
    .suh:       resq 1      ; GPU VA of suh fp16 (EXL3) or sc_f32 (FAST6-G1)
    .svh:       resq 1      ; GPU VA of svh fp16 (EXL3) or 0 (FAST6-G1)
    .dims:      resd 1      ; packed (K_loc << 16) | N_loc
    .k2:        resd 1      ; EXL3 K2 (6|7|12) or FAST6-G1 (k_offset_g << 16) | k_words
endstruc

; ============================================================================
; Per-layer GPU weight pointers (one M5LayerGPU per layer per rank)
; ============================================================================
struc M5LayerGPU
    .flags:             resd 1      ; M5_HAS_* bitmask
    .ckpt_idx:          resd 1      ; 0..71 (or 0 for MTP)
    .gdp_idx:           resd 1      ; 0..31 or -1
    .dsa_idx:           resd 1      ; 0..8  or -1
    ; Wide-residual & norms (BF16)
    .attn_norm:         resq 1
    .attn_read_logit:   resq 1
    .attn_write_logit:  resq 1
    .attn_ret_logit:    resq 1
    .ffn_norm:          resq 1
    .ffn_read_logit:    resq 1
    .ffn_write_logit:   resq 1
    .ffn_ret_logit:     resq 1
    ; Mixer EXL3-K12 projections (shared fields for GDP & DSA)
    .wq:                resb Exl3W_size
    .wk:                resb Exl3W_size
    .wv:                resb Exl3W_size
    .wo:                resb Exl3W_size
    .wo_gate:           resb Exl3W_size     ; GDP only
    ; GDP BF16 weights
    .w_decay_beta:      resq 1      ; fused [12+36, 3072] TP2 or [24+72, 3072] TP1
    .q_conv1d:          resq 1
    .k_conv1d:          resq 1
    .v_conv1d:          resq 1
    .decay_a_log:       resq 1
    .decay_dt_bias:     resq 1
    .o_norm:            resq 1
    ; DSA Lightning Indexer BF16 weights
    .idx_q_norm_w:      resq 1
    .idx_q_norm_b:      resq 1
    .idx_wq_b:          resq 1      ; [512, 3072] BF16
    .idx_wk:            resq 1      ; [128, 3072] BF16
    .idx_k_norm_w:      resq 1
    .idx_k_norm_b:      resq 1
    .idx_weights_proj:  resq 1      ; [4, 3072] BF16
    ; Dense FFN (-) or Shared Expert (E) EXL3-K12
    .ffn_w1:            resb Exl3W_size
    .ffn_w2:            resb Exl3W_size
    ; Shortcut Latent-768 MoE (E)
    .sc_read_logit:     resq 1
    .sc_pre_norm:       resq 1
    .gate_w:            resq 1      ; [512, 3072] BF16
    .router_biases:     resq 1      ; [512] F32 (promoted on load)
    .down_proj:         resq 1      ; [768, 3072] BF16
    .latent_norm:       resq 1      ; [768] BF16
    .up_proj:           resq 1      ; [1536, 768] TP2 or [3072, 768] TP1 BF16
    ; Contiguous local routed expert arrays (256 experts TP2 / 512 TP1)
    .exp_w1_trellis:    resq 1
    .exp_w1_suh:        resq 1
    .exp_w1_svh:        resq 1
    .exp_w2_trellis:    resq 1
    .exp_w2_suh:        resq 1
    .exp_w2_svh:        resq 1
    .moe_idx:           resd 1      ; 0..36 or -1
    ._pad_moe:          resd 1
    ; STQ FAST6-G1 dense projections & PAIR1 expert descriptors
    .w_decay_f6:        resb Exl3W_size
    .w_beta_f6:         resb Exl3W_size
    .w_decay_beta_f6:   resb Exl3W_size
    .idx_wq_b_f6:       resb Exl3W_size
    .down_proj_f6:      resb Exl3W_size
    .up_proj_f6:        resb Exl3W_size
    .exp_desc:          resq 1      ; M5ExpDesc[n_exp_loc] (64B/expert)
    .exp_slot_ptrs:     resq 1      ; u64[n_exp_loc] when WsEngine active, else 0
endstruc

; ============================================================================
; Global GPU weight pointers per rank
; ============================================================================
struc M5GlobalGPU
    .wide_readout_logit:    resq 1  ; [3] BF16
    .final_norm:            resq 1  ; [D] BF16
    .output_i8:             resq 1  ; [vocab_loc, D] I8 (EXL3) or w_i32 (FAST6-G1)
    .output_scales:         resq 1  ; [vocab_loc, D/32] F16 (EXL3) or sc_f32 (FAST6-G1)
    .tok_i8:                resq 1  ; [vocab, D] I8 (EXL3) or w_i32 (FAST6-G1)
    .tok_scales:            resq 1  ; [vocab, D/32] F16 (EXL3) or sc_f32 (FAST6-G1)
    .mtp_norm_e:            resq 1  ; [D] BF16
    .mtp_norm_h:            resq 1  ; [D] BF16
    .mtp_norm:              resq 1  ; [D] BF16
    .mtp_linear:            resb Exl3W_size ; [D, 2*D] EXL3 or FAST6-G1
    .vocab_offset:          resd 1  ; rank * vocab_loc
    .vocab_loc:             resd 1  ; 131072 (TP2) or 262144 (TP1)
    .fd_tables:             resq 1  ; FastDenseTables 6656B GPU VA (STQ)
    .pair1_table:           resq 1  ; STQ_PAIR1_TABLE 336B GPU VA (STQ)
    .tok_k_words:           resd 1  ; FAST6-G1 words_for_k(D)
    .out_k_words:           resd 1  ; FAST6-G1 words_for_k(D)
endstruc

; ============================================================================
; Per-rank activation scratch arena layout (allocated in VRAM)
; Sized for M5_MAX_B = 8 and Flash-422B max dims (D=5632, L=1536, H=7168)
; ============================================================================
%define ACT_S_STREAMS       0                                           ; f32[8, 3, 5632] = 540,672 B
%define ACT_NORM_OUT        (ACT_S_STREAMS + 589824)                    ; f32[8, 5632]    = 180,224 B
%define ACT_SC_IN           (ACT_NORM_OUT + 196608)                     ; f32[8, 5632]    = 180,224 B
%define ACT_MIXER_OUT       (ACT_SC_IN + 196608)                        ; f32[8, 7168]    = 229,376 B
%define ACT_LATENT_IN       (ACT_MIXER_OUT + 262144)                    ; f32[8, 1536]    =  49,152 B
%define ACT_LATENT_OUT      (ACT_LATENT_IN + 65536)                     ; f32[8, 1536]    =  49,152 B
%define ACT_FFN_OUT         (ACT_LATENT_OUT + 65536)                    ; f32[8, 5632]    = 180,224 B
%define ACT_GDP_Q           (ACT_FFN_OUT + 196608)                      ; f32[8, 5120]    = 163,840 B
%define ACT_GDP_K           (ACT_GDP_Q + 196608)                        ; f32[8, 15360]   = 491,520 B
%define ACT_GDP_V           (ACT_GDP_K + 524288)                        ; f32[8, 7680]    = 245,760 B
%define ACT_GDP_GATE        (ACT_GDP_V + 262144)                        ; f32[8, 2560]    =  81,920 B
%define ACT_GDP_DB          (ACT_GDP_GATE + 131072)                     ; f32[8, 160]     =   5,120 B
%define ACT_GDP_Y           (ACT_GDP_DB + 8192)                         ; f32[8, 2560]    =  81,920 B
%define ACT_DSA_Q           (ACT_GDP_Y + 131072)                        ; f32[8, 8192]    = 262,144 B
%define ACT_DSA_K           (ACT_DSA_Q + 262144)                        ; f32[8, 256]     =   8,192 B
%define ACT_DSA_V           (ACT_DSA_K + 16384)                         ; f32[8, 256]     =   8,192 B
%define ACT_DSA_O           (ACT_DSA_V + 16384)                         ; f32[8, 8192]    = 262,144 B
%define ACT_IDX_QIN         (ACT_DSA_O + 262144)                        ; f32[8, 5632]    = 180,224 B
%define ACT_IDX_Q           (ACT_IDX_QIN + 196608)                      ; f32[8, 1024]    =  32,768 B
%define ACT_IDX_K           (ACT_IDX_Q + 32768)                         ; f32[8, 128]     =   4,096 B
%define ACT_IDX_W           (ACT_IDX_K + 16384)                         ; f32[8, 8]       =     256 B
%define ACT_IDX_TOPK        (ACT_IDX_W + 4096)                          ; u32[8, 2048]    =  65,536 B
%define ACT_FFN_MID         (ACT_IDX_TOPK + 65536)                      ; f32[8, 22528]   = 720,896 B
%define ACT_ROUTER_LOGITS   (ACT_FFN_MID + 786432)                      ; f32[8, 512]     =  16,384 B
%define ACT_TOPK_IDS        (ACT_ROUTER_LOGITS + 32768)                 ; u32[8, 10]      =     320 B
%define ACT_TOPK_W          (ACT_TOPK_IDS + 4096)                       ; f32[8, 10]      =     320 B
%define ACT_UNIQ_IDS        (ACT_TOPK_W + 4096)                         ; u32[128]
%define ACT_UNIQ_MASK       (ACT_UNIQ_IDS + 1024)                       ; u32[128]
%define ACT_UNIQ_SLOTS      (ACT_UNIQ_MASK + 1024)                      ; u32[128]
%define ACT_EXP_MID         (ACT_UNIQ_SLOTS + 2048)                     ; f32[8, 10, 7168] = 2,293,760 B
%define ACT_MTP_CONCAT      (ACT_EXP_MID + 2359296)                     ; f32[8, 11264]   = 360,448 B
%define ACT_MTP_H           (ACT_MTP_CONCAT + 393216)                   ; f32[8, 5632]    = 180,224 B
%define ACT_LOGITS          (ACT_MTP_H + 196608)                        ; f32[4, 262144]  = 4,194,304 B
%define ACT_ARGMAX_VAL      (ACT_LOGITS + 4194304)                      ; f32[4, 2048]
%define ACT_ARGMAX_IDX      (ACT_ARGMAX_VAL + 32768)                    ; u32[4, 2048]
%define ACT_SPLITK_TMP      (ACT_ARGMAX_IDX + 32768)                    ; 4 MiB split-K scratch
%define ACT_X_ROT_0         (ACT_SPLITK_TMP + 0x280000)                 ; 768 KiB pre-rotated x_rot (B<=8, K<=22528)
%define ACT_X_ROT_1         (ACT_SPLITK_TMP + 0x340000)                 ; 768 KiB concurrent x_rot (up_proj)
%define ACT_TOTAL_BYTES     (ACT_SPLITK_TMP + 4194304)

; ============================================================================
; Per-rank Wide-M WMMA Prefill Scratch Arena (allocated in VRAM, M <= M5_PF_MAX_M=1024)
; Non-overlapping phases (A=MoE, B=GDP/DSA, C=FFN, MTP-History) share PF_OV.
; ============================================================================
%define PF_STREAMS          0                                           ; f32[1024, 3, 3072] = 36 MiB
%define PF_LATENT_OUT       0x02400000                                  ; f32[1024, 768]     =  3 MiB (live Phase A -> C)
%define PF_NORM_OUT         0x02700000                                  ; f32[1024, 3072]    = 12 MiB
%define PF_MIXER_OUT        0x03300000                                  ; f32[1024, 3072]    = 12 MiB (also FFN_OUT & FINAL_NORM)
%define PF_EXL3_QX          0x03F00000                                  ; i8[8*96*16384]     = 12 MiB (BM=128 preq up to K=12288)
%define PF_EXL3_AMAX        0x04B00000                                  ; f32[8*96*128]      = 384 KiB
%define PF_OV               0x04C00000                                  ; Phase overlay base = 76 MiB

; Phase A Overlay (Shortcut MoE, ~146.3 MiB)
%define PF_SC_IN            (PF_OV + 0x00000000)                        ; f32[1024, 3072] = 12 MiB
%define PF_LATENT_IN        (PF_OV + 0x00C00000)                        ; f32[1024, 768]  =  3 MiB
%define PF_ROUTER_LOGITS    (PF_OV + 0x00F00000)                        ; f32[1024, 512]  =  2 MiB
%define PF_TOPK_IDS         (PF_OV + 0x01100000)                        ; u32[1024, 10]   = 64 KiB
%define PF_TOPK_W           (PF_OV + 0x01110000)                        ; f32[1024, 10]   = 64 KiB
%define PF_SORTED_TOK       (PF_OV + 0x01120000)                        ; u32[10240]      = 64 KiB
%define PF_SORTED_W         (PF_OV + 0x01130000)                        ; f32[10240]      = 64 KiB
%define PF_TILE_EXP         (PF_OV + 0x01140000)                        ; u32[832]        = 16 KiB
%define PF_TILE_OFF         (PF_OV + 0x01144000)                        ; u32[832]        = 16 KiB
%define PF_TILE_CNT         (PF_OV + 0x01148000)                        ; u32[832]        = 16 KiB
%define PF_META             (PF_OV + 0x0114C000)                        ; u32[16]         = 16 KiB
%define PF_Z_Q8             (PF_OV + 0x01150000)                        ; 832*6*4224      = 21 MiB
%define PF_EXP_MID_Q8       (PF_OV + 0x02650000)                        ; 832*32*4224     = 108 MiB
%define PF_SORTED_SLOT      (PF_EXP_MID_Q8 + 0x06C00000)                ; u32[10240]      = 64 KiB
%define PF_MOE_PARTIAL      (PF_SORTED_SLOT + 0x00010000)               ; f32[1024,10,768]= 30 MiB

; Phase B-GDP Overlay (~146 MiB)
%define PF_GDP_Q            (PF_OV + 0x00000000)                        ; f32[1024, 3072] = 12 MiB
%define PF_GDP_K            (PF_OV + 0x00C00000)                        ; f32[1024, 9216] = 36 MiB
%define PF_GDP_V            (PF_OV + 0x03000000)                        ; f32[1024, 4608] = 18 MiB
%define PF_GDP_GATE         (PF_OV + 0x04200000)                        ; f32[1024, 1536] =  6 MiB
%define PF_GDP_DECAY        (PF_OV + 0x04800000)                        ; f32[1024, 24]   =  1 MiB
%define PF_GDP_BETA         (PF_OV + 0x04900000)                        ; f32[1024, 72]   =  1 MiB
%define PF_GDP_Y            (PF_OV + 0x04A00000)                        ; f32[1024, 1536] =  6 MiB
%define PF_GDP_WY_WS        (PF_OV + 0x05000000)                        ; 24*64*45056     = 66 MiB

; Phase B-DSA Overlay (58 MiB + M5_PF_IDX_TILE * scores_stride_bytes, dynamically sized at runtime)
%define PF_DSA_Q            (PF_OV + 0x00000000)                        ; f32[1024, 4096] = 16 MiB
%define PF_DSA_K            (PF_OV + 0x01000000)                        ; f32[1024, 256]  =  1 MiB
%define PF_DSA_V            (PF_OV + 0x01100000)                        ; f32[1024, 256]  =  1 MiB
%define PF_DSA_O            (PF_OV + 0x01200000)                        ; f32[1024, 4096] = 16 MiB
%define PF_IDX_QIN          (PF_OV + 0x02200000)                        ; f32[1024, 3072] = 12 MiB
%define PF_IDX_Q            (PF_OV + 0x02E00000)                        ; f32[1024, 512]  =  2 MiB
%define PF_IDX_K            (PF_OV + 0x03000000)                        ; f32[1024, 128]  =  1 MiB
%define PF_IDX_W            (PF_OV + 0x03100000)                        ; f32[1024, 4]    =  1 MiB
%define PF_IDX_TOPK         (PF_OV + 0x03200000)                        ; i32[1024, 2048] =  8 MiB
%define PF_IDX_SCORES       (PF_OV + 0x03A00000)                        ; f32[M5_PF_IDX_TILE, g_max_seq] (runtime sized)

; Phase C Overlay (FFN + MoE latent_norm + STQ up_proj scratch)
%define PF_FFN_MID          (PF_OV + 0x00000000)                        ; f32[1024, 12288] = 48 MiB
%define PF_C_LATENT_IN      (PF_OV + 0x03000000)                        ; f32[1024, 768]   =  3 MiB
%define PF_C_UP_OUT         (PF_OV + 0x03300000)                        ; f32[512, 5632]   = 11 MiB (12 MiB)

; MTP Prefill History Overlay (after L43; PF_MIXER_OUT holds final_norm[M, 3072])
%define PF_MTP_EMB          (PF_OV + 0x00000000)                        ; f32[1024, 3072] = 12 MiB
%define PF_MTP_CONCAT       (PF_OV + 0x00C00000)                        ; f32[1024, 6144] = 24 MiB
%define PF_MTP_H            (PF_OV + 0x02400000)                        ; f32[1024, 3072] = 12 MiB
%define PF_MTP_K            (PF_OV + 0x03000000)                        ; f32[1024, 256]  =  1 MiB
%define PF_MTP_V            (PF_OV + 0x03100000)                        ; f32[1024, 256]  =  1 MiB
%define PF_MTP_KI           (PF_OV + 0x03200000)                        ; f32[1024, 128]  =  1 MiB

%define PF_SCRATCH_END_A    (PF_MOE_PARTIAL + 0x01E00000)
%define PF_P2P_FLAG_OFF     0x638000                                    ; 3MiB INT8 + 96KiB sc (peer & local) + 256B flags
%define PF_P2P_SLOT_BYTES   0x640000                                    ; 6.25 MiB per slot
%define PF_P2P_INBOX_BYTES  (4 * PF_P2P_SLOT_BYTES)                     ; 25.0 MiB/GPU (4 call slots, init 0)
