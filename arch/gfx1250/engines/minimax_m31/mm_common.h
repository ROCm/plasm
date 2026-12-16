/*
 * mm_common.h - Shared MiniMax M3.1 constants, buffer strides, and layer layouts.
 *
 * Linked by both single-sequence and multi-sequence serving paths so model
 * constants, sentinel values, tap layers, and draft layer pointer tables exist
 * in a single authoritative definition.
 */
#ifndef MINIMAX_MM_COMMON_H
#define MINIMAX_MM_COMMON_H

#include <stdint.h>

enum {
    MM_N_GPUS           = 4u,
    MM_HIDDEN           = 6144u,
    MM_ROW_BYTES        = MM_HIDDEN * 2u,                 /* 12288 B BF16 */
    MM_RES_BYTES        = MM_HIDDEN * 4u,                 /* 24576 B FP32 */
    MM_AUX_ROW_BYTES    = 5u * MM_ROW_BYTES,              /* 61440 B BF16 */
    MM_Q_PER_GPU        = 16u,
    MM_KV_PER_GPU       = 1u,
    MM_HEAD_DIM         = 128u,
    MM_Q_ROW_BYTES      = MM_Q_PER_GPU * MM_HEAD_DIM * 2u,  /* 4096 B */
    MM_KV_ROW_BYTES     = MM_KV_PER_GPU * MM_HEAD_DIM * 2u, /* 256 B */
    MM_MLP_INTER_GPU    = 3072u,
    MM_MLP_ROW_BYTES    = MM_MLP_INTER_GPU * 2u,          /* 6144 B */
    MM_SHARED_INTER_GPU = 768u,
#ifdef MM_TP_EXPERTS
    MM_EXPERTS_PER_GPU  = 128u,
    MM_EXPERT_INTER_GPU = 768u,
    MM_MOE_PLAN_OFFSET  = 0x6000u,
    MM_MOE_GROUP_LDS    = 17408u,
    MM_MOE_DN_BLOCK     = 64u,
    MM_MOE_DN_THREADS   = (MM_HIDDEN / 64u) * MM_MOE_DN_BLOCK,
    MM_MOE_DN_LDS       = 0u,
#else
    MM_EXPERTS_PER_GPU  = 32u,
    MM_EXPERT_INTER_GPU = 3072u,
    MM_MOE_PLAN_OFFSET  = 0x5000u,
    MM_MOE_GROUP_LDS    = 4096u,
    MM_MOE_DN_BLOCK     = 128u,
    MM_MOE_DN_THREADS   = 384u * 128u,
    MM_MOE_DN_LDS       = 4096u,
#endif
    MM_VOCAB_TOTAL      = 200064u,
    MM_VOCAB_PER_GPU    = 50016u,
    MM_EOS_TOKEN_ID     = 200020u,
    MM_NOISE_TOKEN_ID   = 200058u,
    MM_MAX_SEQ          = 1048576u,
    MM_BASE_N_LAYERS    = 60u,
    MM_DENSE_N_LAYERS   = 3u,
    MM_DRAFT_N_LAYERS   = 5u,
    MM_KSLOT_BYTES      = 4096u,
    MM_MK_NWGS          = 16u,
    MM_MK_INBOX_BYTES   = 4096u,
    MM_MK_WGSYNC_BYTES  = 8192u,
    MM_T4_MK_MAX_SEQS   = 8u,
    MM_T4_MK_NWGS       = 64u,
    MM_T4_MK_LDS_BYTES  = 16384u,
    MM_T4_MK_INBOX_BYTES  = 16384u,
    MM_T4_MK_WGSYNC_BYTES = 262144u,
    MM_DS_ATTN_SPLITS   = 32u,
};

#define MM_RMS_EPS_BITS      0x358637BDu /* 1e-6f */
#define MM_ROUTED_SCALE_BITS 0x40000000u /* 2.0f */
#define MM_LAMPORT_SENTINEL  0x80000000u /* -0.0f */
#define MM_KFD_VRAM_PUBLIC   0xB0000001u
#define MM_KFD_VRAM_EXEC     0xF0000001u

/* Target layer indices whose post-FFN residual states feed the draft aux ring. */
static const uint32_t g_mm_dspark_tap_layers[5] = { 3u, 17u, 31u, 45u, 59u };

/* Draft transformer layer pointer layout (prefix-compatible with MiniMaxLayer). */
typedef struct {
    uint64_t input_layernorm;
    uint64_t post_attn_layernorm;
    uint64_t q_norm;
    uint64_t k_norm;
    uint64_t q_proj_w;
    uint64_t q_proj_s;
    uint64_t k_proj_w;
    uint64_t k_proj_s;
    uint64_t v_proj_w;
    uint64_t v_proj_s;
    uint64_t o_proj_w;
    uint64_t o_proj_s;
    uint64_t mlp_gate_w;
    uint64_t mlp_gate_s;
    uint64_t mlp_up_w;
    uint64_t mlp_up_s;
    uint64_t mlp_down_w;
    uint64_t mlp_down_s;
} MmDraftLayerPtrs;

/* Widen a single BF16 scalar (as u16) to IEEE-754 FP32 bits. */
static inline uint32_t mm_bf16_to_f32_bits(uint16_t bf) {
    return ((uint32_t)bf) << 16;
}

#endif /* MINIMAX_MM_COMMON_H */
