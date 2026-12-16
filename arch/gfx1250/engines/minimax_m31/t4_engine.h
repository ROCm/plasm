/*
 * t4_engine.h - Freestanding Multi-Sequence Paged Forward & Batched Draft Dispatcher
 *
 * Orchestrates variable-M paged forward passes (mixed prefill + decode/verify,
 * partial-page CoW KV/IK copy, per-sequence indexer scoring, paged GQA, grouped
 * MoE with padded-row neutralization, fused Lamport AllReduce + residual + norm,
 * compacted LM-head gather + argmax) and batched multi-sequence speculative draft
 * passes across 1..4 ranks.
 *
 * Zero libc dependencies: links cleanly into minimax_m31_kfd, CPU replay tests,
 * and shared libraries for Mirage ROCjitsu simulator parity testing.
 */
#ifndef MINIMAX_T4_ENGINE_H
#define MINIMAX_T4_ENGINE_H

#include "t4_batch.h"
#include "dspark_host.h"
#include "mm_common.h"
#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

enum {
    T4_MAX_GPUS = MM_N_GPUS,
    T4_MAX_LAYERS = MM_BASE_N_LAYERS,
    T4_DRAFT_LAYERS = MM_DRAFT_N_LAYERS,
    T4_HIDDEN = MM_HIDDEN,
    T4_HEAD_DIM = MM_HEAD_DIM,
    T4_ROW_BYTES = MM_ROW_BYTES,
    T4_RES_BYTES = MM_RES_BYTES,
    T4_SCORE_STRIDE_ELEMS = 8192,
    T4_SCORE_STRIDE_BYTES = T4_SCORE_STRIDE_ELEMS * 4,
    T4_KSLOT_BYTES = MM_KSLOT_BYTES,
    T4_AR_MAX_SHAPES = 1u + (256u / 16u) + ((T4_TOKEN_BUDGET - 256u) / 64u), /* 8, 16..256 (step 16), 320..1024 (step 64) */
    T4_DS_AR_MAX_SHAPES = 32u, /* M_draft = 7, 14, ..., 224 (1..32 sequences) */
};

/* Kernel slot indices inside each GPU's T4 kernel table (24 slots x 4096 B). */
enum T4KernelSlot {
    T4K_EMBED = 0,
    T4K_RMSNORM = 1,
    T4K_GEMM_LIN = 2,
    T4K_GEMM_GATE = 3,
    T4K_GEMM_LIN_PK = 4,
    T4K_GEMM_GATE_PK = 5,
    T4K_ROUTER_GEMV = 6,
    T4K_ROUTER_TOPK = 7,
    T4K_MOE_GROUP = 8,
    T4K_MOE_W4A16_GU = 9,
    T4K_MOE_W4A16_DN = 10,
    T4K_LAMPORT_AR = 11,
    T4K_LM_HEAD = 12,
    T4K_ARGMAX = 13,
    T4K_QK_ROPE_KV = 14,
    T4K_INDEX_SCORE = 15,
    T4K_INDEX_TOPK = 16,
    T4K_GQA_HEADS = 17,
    T4K_GQA_MERGE = 18,
    T4K_AUX_CAPTURE = 19,
    T4K_KV_COW_COPY = 20,
    T4K_DS_FC = 21,
    T4K_DS_ROPE_RING = 22,
    T4K_DS_ATTN = 23,
    T4K_DS_ATTN_MERGE = 24,
    T4K_DS_MARKOV = 25,
    T4K_MOE_FOLD = 26,
    T4K_LAMPORT_AR_UNFUSED = 27,
    T4K_MOE_GROUP8 = 28,
    T4K_MOE_W4A16_GU8 = 29,
    T4K_MOE_W4A16_DN8 = 30,
    T4K_MOE_FOLD8 = 31,
    T4K_GEMM_LIN8 = 32,
    T4K_GEMM_GATE8 = 33,
    T4K_COUNT = 34,
};

/* Matches MiniMaxLayer in minimax_consts.inc for SPX TP4 */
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
    uint64_t router_w;
    uint64_t router_bias;
    uint64_t exp_w1_w;
    uint64_t exp_w1_s;
    uint64_t exp_w3_w;
    uint64_t exp_w3_s;
    uint64_t exp_w2_w;
    uint64_t exp_w2_s;
    uint64_t kv_cache_k;
    uint64_t kv_cache_v;
    uint32_t is_moe;
    uint32_t _pad[7];
    uint64_t iq_w;
    uint64_t iq_s;
    uint64_t ik_w;
    uint64_t ik_s;
    uint64_t iq_norm;
    uint64_t ik_norm;
    uint64_t index_cache;
} T4LayerPtrs;

typedef MmDraftLayerPtrs T4DraftLayerPtrs;

/* 32-byte per-sequence descriptor for batched draft attention (k_dspark_attn_4096_t4). */
typedef struct __attribute__((packed)) {
    uint64_t k_ring_ptr;
    uint64_t v_ring_ptr;
    uint32_t valid_ctx_start;
    uint32_t ctx_len;
    uint32_t query_start_pos;
    uint32_t seq_active;
} T4DsparkSeqDesc;
_Static_assert(sizeof(T4DsparkSeqDesc) == 32, "T4DsparkSeqDesc ABI mismatch");

/* 192-byte kernarg for batched multi-sequence Markov + Confidence head (-DMM_T4_PAGED). */
typedef struct __attribute__((packed)) {
    DsparkMarkovKernarg base;     /* +0x00..+0x9F (base.reserved = n_seqs in 1..4) */
    uint32_t last_tokens[4];      /* +0xA0..+0xAF: initial prev token per sequence */
    uint32_t _pad[4];             /* +0xB0..+0xBF */
} T4DsparkMarkovKernarg;
_Static_assert(sizeof(T4DsparkMarkovKernarg) == 192, "T4DsparkMarkovKernarg ABI mismatch");

/* Backend callbacks for KFD hardware, CPU replay, or Mirage ROCjitsu. */
typedef struct {
    void *ctx;
    uint64_t (*alloc_vram)(void *ctx, uint32_t gpu, uint64_t size, uint32_t flags);
    uint64_t (*alloc_vram_p2p)(void *ctx, uint32_t gpu, uint64_t size);
    uint64_t (*alloc_shared)(void *ctx, uint64_t size);
    void (*enqueue)(void *ctx, uint32_t gpu, uint64_t desc_va, uint64_t kernarg_va,
                    uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
    void (*enqueue_norel)(void *ctx, uint32_t gpu, uint64_t desc_va, uint64_t kernarg_va,
                          uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
    void (*enqueue_sys)(void *ctx, uint32_t gpu, uint64_t desc_va, uint64_t kernarg_va,
                        uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
    void (*enqueue_nobar)(void *ctx, uint32_t gpu, uint64_t desc_va, uint64_t kernarg_va,
                          uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
    void (*enqueue_nobar_norel)(void *ctx, uint32_t gpu, uint64_t desc_va, uint64_t kernarg_va,
                                uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
    int64_t (*sync_all)(void *ctx);
    const T4LayerPtrs *(*get_layer)(void *ctx, uint32_t gpu, uint32_t layer_idx);
    const T4DraftLayerPtrs *(*get_draft_layer)(void *ctx, uint32_t gpu, uint32_t draft_layer_idx);
    /* Optional AQL command replay buffer callbacks (NULL disables IB caching). */
    uint64_t (*ib_alloc)(void *ctx, uint32_t gpu, uint64_t bytes);
    void (*ib_begin)(void *ctx, uint32_t gpu, uint64_t ib_va, uint32_t max_bytes);
    uint32_t (*ib_end)(void *ctx, uint32_t gpu);
    void (*enqueue_ib)(void *ctx, uint32_t gpu, uint64_t ib_va, uint32_t ib_dw_count);
} T4BackendOps;

typedef struct {
    uint32_t n_gpus;            /* 1 (simulator) or 4 (SPX TP4) */
    uint32_t n_layers;          /* 60 (production) or smaller (unit/simulator test) */
    uint32_t n_dense_layers;    /* 3 (production) */
    uint32_t hidden;            /* 6144 */
    uint32_t q_per_gpu;         /* 16 */
    uint32_t kv_per_gpu;        /* 1 */
    uint32_t dense_inter_gpu;   /* 3072 */
    uint32_t shared_inter_gpu;  /* 768 */
    uint32_t experts_per_gpu;   /* 32 whole experts or 128 tensor shards */
    uint32_t vocab_local;       /* 50016 (TP4) or smaller in simulator test */
    uint32_t max_rows;          /* 256 */
    uint32_t max_reqs;          /* <= 128 */
    uint32_t max_pages_req;     /* bt_stride */
    uint32_t kv_pool_pages;     /* physical 128-token pages per layer */
    uint32_t aux_ring_slots;    /* 4096 (production) or power-of-2 in test */
    uint32_t enable_dspark;     /* 1 = capture aux taps + batched draft */
    uint32_t fused_ar_min_rows; /* M_pad threshold for 1-WG/row fused AR (default 32) */
    uint32_t n_draft_leases;    /* number of 10 MiB draft KV rings per GPU */
    uint32_t draft_ring_slots;  /* 4096 */
    uint32_t draft_cos_max_pos; /* max RoPE positions in draft cos/sin table */
    uint32_t tap_layers[5];     /* default {3, 17, 31, 45, 59} */
    uint64_t kcode_va[T4_MAX_GPUS][T4K_COUNT];
    uint64_t embed_vram[T4_MAX_GPUS];
    uint64_t final_norm_vram[T4_MAX_GPUS];
    uint64_t lm_head_vram[T4_MAX_GPUS];
    uint64_t kv_k_pool[T4_MAX_GPUS];
    uint64_t kv_v_pool[T4_MAX_GPUS];
    uint64_t kv_ik_pool[T4_MAX_GPUS];
    uint64_t kv_layer_stride_b; /* bytes between contiguous layers for CoW copy */
    /* Optional draft model weights (used when enable_dspark == 1) */
    uint64_t ds_fc[T4_MAX_GPUS];
    uint64_t ds_hidden_norm[T4_MAX_GPUS];
    uint64_t ds_final_norm[T4_MAX_GPUS];
    uint64_t ds_conf_w[T4_MAX_GPUS];
    uint64_t ds_conf_b_bf16[T4_MAX_GPUS]; /* raw 1-element BF16 VRAM address; widened to FP32 at init */
    uint64_t ds_markov_w1[T4_MAX_GPUS];
    uint64_t ds_markov_w2[T4_MAX_GPUS];
} T4EngineConfig;

/* Parsed 64-byte HSA kernel descriptor metadata cached at engine init. */
typedef struct {
    uint32_t lds_bytes;
    uint32_t priv_bytes;
    uint32_t kernarg_size;
    uint32_t rsrc2;
    uint64_t entry_offset;
    uint16_t properties;
    uint8_t valid;
    uint8_t _pad;
} T4KernelDescInfo;

typedef struct {
    T4EngineConfig cfg;
    T4BackendOps ops;
    int initialized;
    uint32_t ar_n_shapes;
    uint32_t ds_ar_n_shapes;
    uint32_t ar_call_idx[T4_AR_MAX_SHAPES];
    uint32_t ds_ar_call_idx[T4_DS_AR_MAX_SHAPES];
    uint64_t ar_shape_off[T4_AR_MAX_SHAPES];
    uint64_t ar_inbox_bytes;
    uint64_t ds_ar_shape_off[T4_DS_AR_MAX_SHAPES];
    uint64_t ds_ar_inbox_bytes;
    uint32_t ds_cos_filled;
    uint32_t ds_cos_cap;
    T4KernelDescInfo kdesc[T4_MAX_GPUS][T4K_COUNT];

    /* Per-GPU scratch & dynamic metadata buffers */
    uint64_t hidden[T4_MAX_GPUS];
    uint64_t normed[T4_MAX_GPUS];
    uint64_t q_buf[T4_MAX_GPUS];
    uint64_t k_buf[T4_MAX_GPUS];
    uint64_t v_buf[T4_MAX_GPUS];
    uint64_t iq_buf[T4_MAX_GPUS];
    uint64_t ik_buf[T4_MAX_GPUS];
    uint64_t attn_out[T4_MAX_GPUS];
    uint64_t p_attn[T4_MAX_GPUS];
    uint64_t p_ffn[T4_MAX_GPUS];
    uint64_t act_buf[T4_MAX_GPUS];
    uint64_t scores[T4_MAX_GPUS];
    uint64_t topk_blocks[T4_MAX_GPUS];
    uint64_t partials[T4_MAX_GPUS];
    uint64_t router_logits[T4_MAX_GPUS];
    uint64_t route_ids[T4_MAX_GPUS];
    uint64_t route_w[T4_MAX_GPUS];
    uint64_t moe_plan[T4_MAX_GPUS];
    uint64_t moe_gu[T4_MAX_GPUS];
    uint64_t moe_dn[T4_MAX_GPUS];
    uint64_t lm_logits[T4_MAX_GPUS];
    uint64_t ar_inbox[T4_MAX_GPUS];
    uint64_t ar_sink[T4_MAX_GPUS]; /* single-GPU simulator peer sink */
    uint64_t karg_base[T4_MAX_GPUS];
    uint64_t karg_cur[T4_MAX_GPUS];
    uint64_t karg_limit[T4_MAX_GPUS];
    uint64_t aux_rings[T4_MAX_GPUS];
    uint32_t aux_ring_stride_b;

    /* Per-GPU host-writable public VRAM metadata slabs (all kernel-read host tables) */
    uint64_t vram_meta[T4_MAX_GPUS];
    uint64_t vram_meta_bytes;
    uint64_t vram_tok_ids[T4_MAX_GPUS];      /* u32[max_rows] */
    uint64_t vram_row_meta[T4_MAX_GPUS];     /* T4RowMeta[max_rows] */
    uint64_t vram_score_tiles[T4_MAX_GPUS];  /* T4ScoreTileDesc[T4_MAX_SCORE_TILES] */
    uint64_t vram_head_gather[T4_MAX_GPUS];  /* T4HeadGatherEntry[max_rows] */
    uint64_t vram_cow_ops[T4_MAX_GPUS];      /* T4CowCopyOp[T4_MAX_COW_OPS] */
    uint64_t vram_block_table[T4_MAX_GPUS];  /* u32[max_reqs * max_pages_req] */
    uint32_t *bt_shadow;                     /* host shadow of vram_block_table (init 0xFFFFFFFF) */
    uint64_t stat_bt_writes;                 /* total block-table u32 entries written per GPU */
    void *ib_cache;                          /* optional fixed-M_pad AQL command replay cache */
    uint64_t stat_ib_hits;                   /* total forward steps replayed from cached IB */
    uint64_t stat_ib_misses;                 /* total forward steps recorded into cached IB */
    void *ds_ib_cache;                       /* optional per-n_seqs draft Phase 1+2 IB replay cache */
    uint64_t stat_ds_ib_hits;                /* total draft rounds replayed from cached IB */
    uint64_t stat_ds_ib_misses;              /* total draft rounds recorded into cached IB */

    /* Host-visible coherent GPU-write-only status & reduction buffers */
    uint64_t sh_err_flags;    /* u32[T4_MAX_GPUS * 4] */
    uint64_t sh_timeout_rec;  /* u32[T4_MAX_GPUS * 4] */
    uint64_t sh_argmax_val[T4_MAX_GPUS]; /* f32[max_rows] */
    uint64_t sh_argmax_idx[T4_MAX_GPUS]; /* u32[max_rows] */

    /* Batched draft buffers (allocated when enable_dspark == 1) */
    uint64_t ds_ring_k[T4_MAX_GPUS]; /* [n_draft_leases, 5, draft_ring_slots, kv, 128] BF16 */
    uint64_t ds_ring_v[T4_MAX_GPUS];
    uint64_t ds_ring_layer_stride_b;
    uint64_t ds_ring_lease_stride_b;
    uint64_t ds_ctx_fc[T4_MAX_GPUS];
    uint64_t ds_ctx_norm[T4_MAX_GPUS];
    uint64_t ds_ctx_k[T4_MAX_GPUS];
    uint64_t ds_ctx_v[T4_MAX_GPUS];
    uint64_t ds_attn_parts[T4_MAX_GPUS];
    uint64_t ds_cos_tab[T4_MAX_GPUS];
    uint64_t ds_sin_tab[T4_MAX_GPUS];
    uint64_t ds_ar_inbox[T4_MAX_GPUS];
    uint64_t ds_mk_inbox[T4_MAX_GPUS];
    uint64_t ds_mk_wgsync[T4_MAX_GPUS];
    uint64_t ds_conf_b_f32[T4_MAX_GPUS]; /* dedicated 64 B FP32 VRAM buffer widened from BF16 */
    uint64_t ds_out_rank_stride_b;       /* cacheline-aligned per-rank output slice stride */
    uint64_t vram_ds_seq_descs[T4_MAX_GPUS][T4_DRAFT_LAYERS]; /* T4DsparkSeqDesc[max_reqs] */
    uint64_t vram_ds_ring_ktab[T4_MAX_GPUS][T4_DRAFT_LAYERS]; /* u64[max_reqs] */
    uint64_t vram_ds_ring_vtab[T4_MAX_GPUS][T4_DRAFT_LAYERS]; /* u64[max_reqs] */
    uint64_t vram_ds_pos[T4_MAX_GPUS];       /* u32[max_rows] (Phase 1 query positions) */
    uint64_t vram_ds_ctx_pos[T4_MAX_GPUS];   /* u32[max_rows] (Phase 0 context positions) */
    uint64_t vram_ds_slots[T4_MAX_GPUS];     /* u32[max_rows] (Phase 0 sequence slots) */
    uint64_t vram_ds_aux_ptrs[T4_MAX_GPUS];  /* u64[max_rows] (Phase 0 indirect aux row ptrs) */
    uint64_t sh_ds_out_toks;  /* u32[n_gpus][ds_out_rank_stride_b/4] rank-private */
    uint64_t sh_ds_out_conf;  /* f32[n_gpus][ds_out_rank_stride_b/4] rank-private */
    uint64_t sh_ds_mk_to;     /* u32[T4_MAX_GPUS * 4] */

    /* Cached RoPE inverse frequencies (32 FP32s) */
    float inv_freq[32];

    /* Optional host phase logger (called before/after each GPU phase) */
    void (*phase_log)(void *ctx, const char *phase, uint32_t a, uint32_t b, int rc);
    void *phase_log_ctx;
} T4Engine;

/* Register an optional flushed host phase logger callback. */
void t4_engine_set_phase_logger(T4Engine *eng,
                                void (*fn)(void *ctx, const char *phase, uint32_t a, uint32_t b, int rc),
                                void *ctx);

/* Parse a 64-byte HSA kernel descriptor at desc_va. Returns 0 if valid. */
int t4_parse_kernel_desc(uint64_t desc_va, T4KernelDescInfo *out);

/* Validate an AQL dispatch packet against the 64-byte HSA kernel descriptor at desc_va:
 * checks alignment, kernarg size/bounds, exact LDS match, wave32 block_x, and grid_x.
 * Returns 0 if valid, negative error code on mismatch. */
int t4_validate_packet_desc(uint64_t desc_va, uint64_t ka_va, uint32_t ka_bytes,
                            uint64_t ka_base, uint64_t ka_limit,
                            uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);

/* Initialize engine buffers and RoPE tables. Returns 0 on success. */
int t4_engine_init(T4Engine *eng, const T4EngineConfig *cfg, const T4BackendOps *ops);

/* Execute one multi-sequence forward step for plan (plus CoW copies, if any).
 * Copies compacted selected token IDs into out_head_toks[0..plan->n_head-1].
 * If out_head_logits != NULL, also copies rank-0 compacted logits
 * [plan->n_head * cfg.vocab_local] (useful for bit-exact simulator checks).
 * Returns 0 on success, negative on sync/index/peer timeout error. */
int t4_engine_exec_step(T4Engine *eng, const T4Runtime *rt, const T4StepPlan *plan,
                        uint32_t *out_head_toks, float *out_head_logits);

/* Execute one batched C-sequence draft pass for all active decoding slots listed
 * in slots[0..n_seqs-1], updating seq->draft_toks[0..6] and seq->draft_projected_end.
 * Uses global monotonic Markov Lamport slot rotation via t4_next_markov_slot().
 * Returns 0 on success. */
int t4_engine_exec_batched_draft(T4Engine *eng, T4Runtime *rt,
                                 const uint32_t *slots, uint32_t n_seqs);

#ifdef __cplusplus
}
#endif

#endif /* MINIMAX_T4_ENGINE_H */
