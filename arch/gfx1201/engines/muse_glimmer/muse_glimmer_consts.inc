; ============================================================================
; arch/gfx1201/engines/muse_glimmer/muse_glimmer_consts.inc
; Model constants, state layout & per-layer descriptors for Muse-Glimmer-1.5-30B
; ============================================================================

; Additional Linux x86-64 syscalls & flags
%define SYS_fstat           5
%define SYS_poll            7
%define MAP_PRIVATE         0x02
%define POLLIN              1

; GGML quant types used by Muse Glimmer 1.5
%define GGML_TYPE_F32       0
%define GGML_TYPE_Q4_K      12

%define MG_N_LAYER          52
%define MG_D_MODEL          6656            ; 26 * 256 (exact Q4_K multiple)
%define MG_D_Q8_BLKS        208             ; 6656 / 32
%define MG_D_Q8_BYTES       (208 * 40)      ; 8320 bytes per token
%define MG_D_FF             19968           ; 78 * 256
%define MG_FF_Q8_BLKS       624             ; 19968 / 32
%define MG_FF_Q8_BYTES      (624 * 40)      ; 24960 bytes per token
%define MG_N_HEAD           32
%define MG_N_KV_HEAD        2
%define MG_HEAD_DIM         128
%define MG_Q_DIM            4096            ; 32 * 128 = 16 * 256
%define MG_Q_Q8_BLKS        128             ; 4096 / 32
%define MG_Q_Q8_BYTES       (128 * 40)      ; 5120 bytes per token
%define MG_KV_DIM           256             ; 2 * 128
%define MG_QKVG_DIM         8704            ; 4096 + 256 + 256 + 4096 (contiguous in GGUF)
%define MG_GU_DIM           39936           ; 19968 + 19968 (contiguous in GGUF)
%define MG_VOCAB            202048          ; 3157 * 64
%define MG_LMHEAD_WGS       3157            ; 202048 / 64

; Sliding-window & attention pattern: [Local, Local, Local, Global] x 13
; SWA ring is 4096 entries (> 2048 + 16) so B=16 prefill & DFlash-2 verify at pos >= 2048
; NEVER overwrite earlier positions still inside row 0's 2048-token attention window!
%define MG_SWA_WINDOW       2048
%define MG_SWA_RING         4096
%define MG_SWA_MASK         4095
%define MG_N_SWA_LAYERS     39
%define MG_N_FULL_LAYERS    13

; Maximum batch rows & concurrent slots for parallel decode (continuous batching)
%define MG_MAX_B            16
%ifndef MG_MAX_SLOTS
%define MG_MAX_SLOTS        16
%endif

; Context length per slot (compile-time overridable with -DMG_MAX_SEQ=...)
; F16 KV: 512 B/pos per layer for K, 512 B/pos for V (1 KiB K+V/pos/layer).
; At MG_MAX_SEQ=32768 & MG_MAX_SLOTS=16: 39*32 MiB + 13*512 MiB = 7.75 GiB total KV!
%ifndef MG_MAX_SEQ
%define MG_MAX_SEQ          32768
%endif
%define MG_KV_POS_BYTES     512             ; 2 KV heads * 128 * 2 B (FP16)
%define MG_SWA_SLOT_BYTES   (MG_SWA_RING * MG_KV_POS_BYTES)     ; 2 MiB (4096-entry ring)
%define MG_FULL_SLOT_BYTES  (MG_MAX_SEQ * MG_KV_POS_BYTES)      ; 16 MiB at 32K

; Special tokens (Muse Glimmer 1.5 GGUF)
%define MG_TOK_BOS          200000
%define MG_TOK_EOS          200001
%define MG_TOK_EOT          200008
%define MG_TOK_PAD          200018
%define MG_TOK_MASK         201818

; IEEE-754 float32 constants
%define F32_EPS_1E5         0x3727C5AC      ; 1e-5f
%define F32_EPS_1E8         0x322BCC77      ; 1e-8f
%define F32_INV_6656        0x391D89D9      ; 1.0f / 6656.0f
%define F32_INV_128         0x3C000000      ; 1.0f / 128.0f
%define F32_ATTN_SCALE      0x3DB504F3      ; 1.0f / sqrt(128.0f) = 0.0883883476f
%define F32_LOG2E           0x3FB8AA3B      ; log2(e)
%define F32_NEG_LOG2E       0xBFB8AA3B      ; -log2(e)
%define F32_LOGIT_SCALE     0x3E48D3BF      ; 0.1961161345f
%define F32_SOFTCAP         0x41A00000      ; 20.0f

; Per-layer GPU weight descriptor (128 bytes per layer)
struc MGLayer
    .attn_qkvg:         resq 1      ; Q4_K [8704, 6656] (Q, K, V, Gate contiguous)
    .attn_o:            resq 1      ; Q4_K [6656, 4096]
    .ffn_gu:            resq 1      ; Q4_K [39936, 6656] (Gate, Up contiguous)
    .ffn_down:          resq 1      ; Q4_K [6656, 19968]
    .attn_norm:         resq 1      ; F32 [6656]
    .post_attn_norm:    resq 1      ; F32 [6656]
    .attn_q_norm:       resq 1      ; F32 [128]
    .attn_k_norm:       resq 1      ; F32 [128]
    .ffn_norm:          resq 1      ; F32 [6656]
    .post_ffn_norm:     resq 1      ; F32 [6656]
    .k_cache:           resq 1      ; F32 [cap, 2, 128] (cap = 2048 if SWA else MG_MAX_SEQ)
    .v_cache:           resq 1      ; F32 [cap, 2, 128]
    .is_swa:            resd 1      ; 1 for local SWA (il % 4 != 3), 0 for global
    .kv_cap:            resd 1      ; 2048 or MG_MAX_SEQ
    ._pad:              resq 3
endstruc

; Activation buffer offsets inside g_act (32 MiB VRAM_PUBLIC, supports B=16 + DFlash-2)
; Each buffer is 4096-byte aligned.
%define ACT_X               0x000000        ; F32 [16, 6656] = 425,984 B
%define ACT_SUB             0x080000        ; F32 [16, 6656] = 425,984 B
%define ACT_X_Q8            0x100000        ; Q8_1 [16, 208] = 133,120 B
%define ACT_QKVG            0x140000        ; F32 [16, 8704] = 557,056 B
%define ACT_ATTN_Q8         0x200000        ; Q8_1 [16, 128] = 81,920 B
%define ACT_FFN_GU          0x240000        ; F32 [16, 39936] = 2,555,904 B
%define ACT_FFN_Q8          0x500000        ; Q8_1 [16, 624] = 399,360 B
%define ACT_LM_PVAL         0x580000        ; F32 [16, 3157] = 202,048 B
%define ACT_LM_PID          0x5C0000        ; U32 [16, 3157] = 202,048 B
%define ACT_ROPE_FREQ       0x600000        ; F32 [64] = 256 B
%define ACT_TAPS            0x610000        ; F32 [5, 16, 6656] = 2,129,920 B
; DFlash-2 drafter activation buffers
%define ACT_DF_FC_Q8        0x900000        ; Q8_1 [16, 1040] = 665,600 B
%define ACT_DF_X            0x9B0000        ; F32 [16, 6656] = 425,984 B
%define ACT_DF_NORM         0xA20000        ; F32 [16, 6656] = 425,984 B
%define ACT_DF_DYN          0xA90000        ; F32 [16, 1664] = 106,496 B
%define ACT_DF_Q            0xAB0000        ; F32 [16, 4096] = 262,144 B
%define ACT_DF_K            0xAF0000        ; F32 [16, 1024] = 65,536 B
%define ACT_DF_V            0xB00000        ; F32 [16, 1024] = 65,536 B
%define ACT_DF_TOPK_PV      0xB10000        ; F32 [16, 1024] = 65,536 B
%define ACT_DF_TOPK_PI      0xB20000        ; U32 [16, 1024] = 65,536 B
%define ACT_DF_LOGITS       0xC00000        ; F32 [16, 202048] = 12,931,072 B
%define ACT_TOTAL_BYTES     0x2000000       ; 32 MiB total

; DFlash-2 constants & per-layer descriptor (128 bytes x 5 layers)
%define DF_N_LAYER          5
%define DF_BLOCK_SIZE       16
%define DF_N_DRAFT          15
%define DF_KV_DIM           1024            ; 8 KV heads * 128
%define DF_CONV_PROJ_DIM    1664            ; 2 * 2 * (6656 / 16)
%define DF_SEL_RANK         256
%define DF_TOP_K            16
%define DF_KV_SLOT_BYTES    (2048 * 2048)   ; 4 MiB per slot per layer (2048 pos * 8 KV * 128 * 2B)

struc DFLayer
    .attn_norm:         resq 1      ; F32 [6656]
    .attn_conv_base:    resq 1      ; F32 [6656, 2, 2]
    .attn_conv_proj:    resq 1      ; BF16 [1664, 6656]
    .attn_q:            resq 1      ; Q4_K [4096, 6656]
    .attn_k:            resq 1      ; Q4_K [1024, 6656]
    .attn_v:            resq 1      ; Q4_K [1024, 6656]
    .attn_q_norm:       resq 1      ; F32 [128]
    .attn_k_norm:       resq 1      ; F32 [128]
    .attn_o:            resq 1      ; Q4_K [6656, 4096]
    .ffn_norm:          resq 1      ; F32 [6656]
    .ffn_conv_base:     resq 1      ; F32 [6656, 2, 2]
    .ffn_conv_proj:     resq 1      ; BF16 [1664, 6656]
    .ffn_gu:            resq 1      ; Q4_K [39936, 6656] (gate+up contiguous)
    .ffn_down:          resq 1      ; Q4_K [6656, 19968]
    .k_cache:           resq 1      ; F16 [MG_MAX_SLOTS, 2048, 8, 128]
    .v_cache:           resq 1      ; F16 [MG_MAX_SLOTS, 2048, 8, 128]
endstruc

; Host-coherent exchange offsets inside g_arena (1 MiB GTT_COHERENT)
%define ARENA_OUT_IDS       0x0000          ; U32 [16] argmax token ids (64 B)
%define ARENA_OUT_VALS      0x0040          ; F32 [16] argmax logit values (64 B)
%define ARENA_ROW_META      0x0100          ; {u32 pos, u32 slot}[16] (128 B)
%define ARENA_LM_ROW_IDX    0x0180          ; u32 [16] active row indices (64 B)
%define ARENA_DF_UNARY      0x0200          ; F32 [16, 16] top-k unary logits (1024 B)
%define ARENA_DF_CAND       0x0600          ; U32 [16, 16] top-k token ids (1024 B)
%define ARENA_DF_GATES      0x0A00          ; F32 [16, 256] selector gates (16384 B)
%define ARENA_KA_BASE       0x5000          ; kernarg ring starts at +20 KiB (up to 1 MiB)
%define ARENA_KA_MASK       0x0F0000        ; reset threshold (960 KiB)
