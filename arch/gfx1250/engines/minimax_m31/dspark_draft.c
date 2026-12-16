/*
 * dspark_draft.c - Freestanding GPU dispatcher for forward_dspark_draft_7.
 *
 * Orchestrates the 5-layer DSpark draft model + persistent TP4 Markov/confidence
 * head using the GPU-verified B20 and B18 kernels, plus the base engine's
 * 8-row embed, GemmaRMSNorm, and Lamport AllReduce kernels.
 *
 * Records two reusable AQL indirect buffers (IBs) per GPU on first call:
 *   - ctx_ib (12 pkts/GPU): steady-state 1..8-row context projection without wrap
 *   - bb_ib  (59 pkts/GPU): 5-layer non-causal backbone + lm_head + Markov/conf
 * Steady-state draft steps patch only the changing scalar fields, issue sfence,
 * and replay via kfd_mgpu_enqueue_ib + one kfd_mgpu_sync_all.
 *
 * Compiled into minimax_m31_kfd only when DSPARK=1 (-DMM_DSPARK).
 */
#include "dspark_host.h"

#define DS_N_GPUS           4u
#define DS_HIDDEN           6144u
#define DS_ROW_BYTES        (DS_HIDDEN * 2u)            /* 12288 B BF16 */
#define DS_RES_BYTES        (DS_HIDDEN * 4u)            /* 24576 B FP32 */
#define DS_AUX_ROW_BYTES    (5u * DS_ROW_BYTES)         /* 61440 B BF16 */
#define DS_Q_PER_GPU        16u
#define DS_KV_PER_GPU       1u
#define DS_HEAD_DIM         128u
#define DS_Q_ROW_BYTES      (DS_Q_PER_GPU * DS_HEAD_DIM * 2u)  /* 4096 B */
#define DS_KV_ROW_BYTES     (DS_KV_PER_GPU * DS_HEAD_DIM * 2u) /* 256 B */
#define DS_MLP_INTER_GPU    3072u
#define DS_MLP_ROW_BYTES    (DS_MLP_INTER_GPU * 2u)     /* 6144 B */
#define DS_VOCAB_PER_GPU    50016u
#define DS_NOISE_TOKEN_ID   200058u
#define DS_RMS_EPS_BITS     0x358637BDu                 /* 1e-6f */
#define DS_MAX_SEQ          1048576u
#define DS_N_DRAFT_LAYERS   5u
#define DS_BASE_N_LAYERS    60u
#define DS_KSLOT_SIZE       4096u
#define DS_LAMPORT_SENT     0x80000000u
#define DS_AR_SLOT_BYTES    (DS_N_GPUS * DS_RES_BYTES * 8u)
#define DS_KFD_VRAM         0x90000001u
#define DS_KFD_VRAM_PUBLIC  0xB0000001u
#define DS_MAX_CACHE_SLOTS  8u
#define DS_RING_LAYER_BYTES ((uint64_t)DSPARK_WINDOW * DS_KV_ROW_BYTES) /* 1 MiB */
#define DS_RING_POOL_BYTES  ((uint64_t)DS_N_DRAFT_LAYERS * DS_RING_LAYER_BYTES) /* 5 MiB */
#define DS_KARG_BYTES       (512u * 1024u)
#define DS_KARG_PERM_BYTES  (128u * 1024u)
#define DS_CTX_CHUNK_MAX    64u
#define DS_POS_BUF_BYTES    (32u * 1024u)
#define DS_QPOS_OFFSET      (4096u * 4u)
#define DS_MK_NWGS          64u
#define DS_MK_INBOX_BYTES   8192u
#define DS_MK_WGSYNC_BYTES  131072u
#define DS_MK_LDS_BYTES     8192u
#define DS_MK_KARG_BYTES    192u
#define DS_CTX_IB_BYTES     4096u
#define DS_BB_IB_BYTES      8192u
#define DS_CTX_IB_PKTS      12u
#define DS_BB_IB_PKTS       59u
#define DS_ATTN_SPLITS      32u
#define DS_ATTN_PART_BYTES  ((uint64_t)DSPARK_K * DS_Q_PER_GPU * DS_ATTN_SPLITS * 528u)

/* Base kernel slot IDs (must match minimax_main.asm) */
#define DS_KID_EMBED        0u
#define DS_KID_RMSNORM      1u
#define DS_KID_LAMPORT_AR   15u

/* Exported from minimax_main.asm when MM_DSPARK is enabled */
extern uint64_t g_kcode_va[DS_N_GPUS];
extern uint64_t g_dspark_kcode_base[DS_N_GPUS]; /* 9 slots: fc, rope, attn, markov, split_lin, split_gate, rms64, attn_merge, split_batch */
extern uint64_t g_dspark_prefill_off;           /* byte offset from g_kcode_va to prefill_code */
extern uint64_t g_hidden[DS_N_GPUS];
extern uint64_t g_normed[DS_N_GPUS];
extern uint64_t g_q_buf[DS_N_GPUS];
extern uint64_t g_k_buf[DS_N_GPUS];
extern uint64_t g_v_buf[DS_N_GPUS];
extern uint64_t g_attn_out[DS_N_GPUS];
extern uint64_t g_p_attn[DS_N_GPUS];
extern uint64_t g_p_ffn[DS_N_GPUS];
extern uint64_t g_act_buf[DS_N_GPUS];
extern uint64_t g_lm_logits[DS_N_GPUS];
extern uint64_t g_dspark_aux[DS_N_GPUS];
extern uint64_t g_replay_errors;
extern uint32_t g_cache_slots;

/* Exported from safetensors_minimax.asm */
extern uint64_t g_embed_tokens_vram[DS_N_GPUS];
extern uint64_t g_lm_head[DS_N_GPUS];
extern uint64_t g_dspark_fc[DS_N_GPUS];
extern uint64_t g_dspark_hidden_norm[DS_N_GPUS];
extern uint64_t g_dspark_final_norm[DS_N_GPUS];
extern uint64_t g_dspark_conf_w[DS_N_GPUS];
extern uint64_t g_dspark_conf_b[DS_N_GPUS];
extern uint64_t g_dspark_markov_w1[DS_N_GPUS];
extern uint64_t g_dspark_markov_w2[DS_N_GPUS];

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
} DsparkLayerPtrs;

extern const DsparkLayerPtrs *st_get_layer(uint32_t gpu, uint32_t layer_idx);

/* Exported from kfd_mgpu.asm */
extern uint64_t kfd_mgpu_alloc_vram(uint32_t gpu, uint64_t size, uint32_t flags);
extern uint64_t kfd_mgpu_alloc_vram_p2p(uint32_t owner_gpu, uint64_t size);
extern uint64_t kfd_mgpu_alloc_shared(uint64_t size);
extern uint64_t kfd_mgpu_ib_alloc(uint32_t gpu, uint64_t size);
extern void kfd_mgpu_ib_begin(uint32_t gpu, uint64_t ib_va, uint32_t max_bytes);
extern uint32_t kfd_mgpu_ib_end(uint32_t gpu);
extern void kfd_mgpu_enqueue_ib(uint32_t gpu, uint64_t ib_va, uint32_t ib_dw_count);
extern void kfd_mgpu_enqueue(
    uint32_t gpu, uint64_t desc_va, uint64_t kernarg_va,
    uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
extern void kfd_mgpu_enqueue_norel(
    uint32_t gpu, uint64_t desc_va, uint64_t kernarg_va,
    uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
extern void kfd_mgpu_enqueue_sys(
    uint32_t gpu, uint64_t desc_va, uint64_t kernarg_va,
    uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
extern int64_t kfd_mgpu_sync_all(void);

/* Dedicated DSpark runtime buffers + recorded reusable AQL IBs */
typedef struct {
    int ready;
    uint32_t ar_call_idx;
    uint32_t n_slots;
    uint32_t active_slot;
    uint64_t ring_k_pool[DS_MAX_CACHE_SLOTS][DS_N_GPUS];
    uint64_t ring_v_pool[DS_MAX_CACHE_SLOTS][DS_N_GPUS];
    uint64_t ring_k[DS_N_GPUS][DS_N_DRAFT_LAYERS];
    uint64_t ring_v[DS_N_GPUS][DS_N_DRAFT_LAYERS];
    uint64_t ctx_fc[DS_N_GPUS];
    uint64_t ctx_norm[DS_N_GPUS];
    uint64_t ctx_k[DS_N_GPUS];
    uint64_t ctx_v[DS_N_GPUS];
    uint64_t attn_partials[DS_N_GPUS];
    uint64_t cos_tab[DS_N_GPUS];
    uint64_t sin_tab[DS_N_GPUS];
    uint64_t pos_buf[DS_N_GPUS];
    uint64_t ar_inbox[DS_N_GPUS];
    uint64_t mk_inbox[DS_N_GPUS];
    uint64_t mk_wgsync[DS_N_GPUS];
    uint64_t conf_b_f32[DS_N_GPUS];
    uint64_t karg_base[DS_N_GPUS];
    uint64_t karg_cur[DS_N_GPUS];
    uint64_t karg_limit[DS_N_GPUS];
    uint64_t sh_io; /* coherent host page: [0..27] draft, [32..59] conf, [64..79] timeout */

    /* Recorded reusable AQL indirect buffers */
    uint64_t ctx_ib[DS_N_GPUS];
    uint64_t bb_ib[DS_N_GPUS];
    uint32_t ctx_ib_dw;
    uint32_t bb_ib_dw;

    /* Per-step patch pointers inside permanent IB kernargs and AQL headers */
    volatile uint64_t *p_ctx_fc_x[DS_N_GPUS];
    volatile uint32_t *p_ctx_fc_m[DS_N_GPUS];
    volatile uint32_t *p_ctx_kv_m[DS_N_GPUS][DS_N_DRAFT_LAYERS];
    volatile uint32_t *p_ctx_rope_m[DS_N_GPUS][DS_N_DRAFT_LAYERS];
    volatile uint32_t *p_ctx_rope_gx[DS_N_GPUS][DS_N_DRAFT_LAYERS];
    volatile uint64_t *p_ctx_rope_k[DS_N_GPUS][DS_N_DRAFT_LAYERS];
    volatile uint64_t *p_ctx_rope_v[DS_N_GPUS][DS_N_DRAFT_LAYERS];

    volatile uint32_t *p_bb_embed_tok0[DS_N_GPUS];
    volatile uint32_t *p_bb_embed_tok1[DS_N_GPUS];
    volatile uint32_t *p_bb_attn_ctx[DS_N_GPUS][DS_N_DRAFT_LAYERS];
    volatile uint32_t *p_bb_attn_qpos[DS_N_GPUS][DS_N_DRAFT_LAYERS];
    volatile uint64_t *p_bb_attn_k[DS_N_GPUS][DS_N_DRAFT_LAYERS];
    volatile uint64_t *p_bb_attn_v[DS_N_GPUS][DS_N_DRAFT_LAYERS];
    volatile uint32_t *p_bb_ar_cur[DS_N_GPUS][DS_N_DRAFT_LAYERS * 2u];
    volatile uint32_t *p_bb_ar_clr[DS_N_GPUS][DS_N_DRAFT_LAYERS * 2u];
    volatile uint32_t *p_bb_mk_tok[DS_N_GPUS];
    volatile uint32_t *p_bb_mk_cur[DS_N_GPUS];
    volatile uint32_t *p_bb_mk_clr[DS_N_GPUS];
    volatile uint32_t *p_bb_mk_poll[DS_N_GPUS];
} DsparkDraftRuntime;

static DsparkDraftRuntime g_ds_rt;
static uint8_t g_rope_done[DS_MAX_SEQ / 8u];

/* Exact inverse frequencies for rope_theta = 1e7, rotary_dim = 64 */
static const uint32_t g_rope_inv_freq_bits[32] = {
    0x3f800000u, 0x3f1ab32bu, 0x3ebaf81au, 0x3e61f836u,
    0x3e088d77u, 0x3da50957u, 0x3d47763fu, 0x3cf11176u,
    0x3c91ad39u, 0x3c301052u, 0x3bd4ca14u, 0x3b80967du,
    0x3b1b690du, 0x3abbd3ecu, 0x3a6301e2u, 0x3a092e02u,
    0x39a5cb5fu, 0x394860c1u, 0x38f22ce3u, 0x3892587fu,
    0x3830df51u, 0x37d5c442u, 0x37812dacu, 0x371c1fc4u,
    0x36bcb0c1u, 0x36640cc6u, 0x3609cf4bu, 0x35a68e4cu,
    0x35494c56u, 0x34f3499cu, 0x3493048eu, 0x3431af44u,
};

static float ds_u32_to_f32(uint32_t u) {
    union { uint32_t u; float f; } v;
    v.u = u;
    return v.f;
}

/* Freestanding double-precision range reduction + degree-11 minimax sin/cos (<1e-7 f32 error) */
static void ds_sincos_f32(double x, float *out_sin, float *out_cos) {
    const double inv_pi2 = 0.63661977236758134308;     /* 2 / pi */
    const double pi2_hi  = 1.57079632673412561417;     /* pi/2 hi */
    const double pi2_lo  = 6.07710050650619224932e-11; /* pi/2 lo */
    double kd = x * inv_pi2;
    int64_t k = (kd >= 0.0) ? (int64_t)(kd + 0.5) : (int64_t)(kd - 0.5);
    double r = (x - (double)k * pi2_hi) - (double)k * pi2_lo;
    double r2 = r * r;
    double s = r * (1.0 + r2 * (-1.66666666666666324348e-1
                  + r2 * ( 8.33333333332248946124e-3
                  + r2 * (-1.98412698298579493134e-4
                  + r2 * ( 2.75573137070700676789e-6
                  + r2 * (-2.50507602534068634195e-8))))));
    double c = 1.0 + r2 * (-0.5
                  + r2 * ( 4.16666666666666019037e-2
                  + r2 * (-1.38888888888741095749e-3
                  + r2 * ( 2.48015872894767294178e-5
                  + r2 * (-2.75573143513906633035e-7
                  + r2 * ( 2.08757232129817482790e-9))))));
    switch ((uint32_t)k & 3u) {
        case 0u: *out_sin = (float)s;  *out_cos = (float)c;  break;
        case 1u: *out_sin = (float)c;  *out_cos = (float)-s; break;
        case 2u: *out_sin = (float)-s; *out_cos = (float)-c; break;
        default: *out_sin = (float)-c; *out_cos = (float)s;  break;
    }
}

static void ds_fill_u32(uint64_t va, uint32_t count, uint32_t val) {
    volatile uint32_t *p = (volatile uint32_t *)(uintptr_t)va;
    for (uint32_t i = 0u; i < count; ++i)
        p[i] = val;
}

static void ds_copy_words(void *dst, const void *src, uint32_t n) {
    if ((((uintptr_t)dst | (uintptr_t)src | (uintptr_t)n) & 7u) == 0u) {
        volatile uint64_t *d64 = (volatile uint64_t *)dst;
        const uint64_t *s64 = (const uint64_t *)src;
        uint32_t q = n >> 3;
        for (uint32_t i = 0u; i < q; ++i)
            d64[i] = s64[i];
        return;
    }
    if ((((uintptr_t)dst | (uintptr_t)src | (uintptr_t)n) & 3u) == 0u) {
        volatile uint32_t *d32 = (volatile uint32_t *)dst;
        const uint32_t *s32 = (const uint32_t *)src;
        uint32_t w = n >> 2;
        for (uint32_t i = 0u; i < w; ++i)
            d32[i] = s32[i];
        return;
    }
    volatile uint8_t *d = (volatile uint8_t *)dst;
    const uint8_t *s = (const uint8_t *)src;
    for (uint32_t i = 0u; i < n; ++i)
        d[i] = s[i];
}

static uint64_t ds_karg_alloc(uint32_t gpu, uint32_t bytes) {
    uint32_t aligned = (bytes + 63u) & ~63u;
    uint64_t cur = g_ds_rt.karg_cur[gpu];
    if (cur + aligned > g_ds_rt.karg_limit[gpu])
        return 0u;
    g_ds_rt.karg_cur[gpu] = cur + aligned;
    return cur;
}

static void ds_fill_rope_rows(uint32_t start_pos, uint32_t count) {
    float c_row[32];
    float s_row[32];
    for (uint32_t r = 0u; r < count; ++r) {
        uint32_t p = start_pos + r;
        if (p >= DS_MAX_SEQ)
            continue;
        uint8_t bit = (uint8_t)(1u << (p & 7u));
        if (g_rope_done[p >> 3] & bit)
            continue;
        for (uint32_t j = 0u; j < 32u; ++j) {
            double ang = (double)p * (double)ds_u32_to_f32(g_rope_inv_freq_bits[j]);
            ds_sincos_f32(ang, &s_row[j], &c_row[j]);
        }
        uint64_t off = (uint64_t)p * 32u * 4u;
        for (uint32_t g = 0u; g < DS_N_GPUS; ++g) {
            ds_copy_words((void *)(uintptr_t)(g_ds_rt.cos_tab[g] + off), c_row, 128u);
            ds_copy_words((void *)(uintptr_t)(g_ds_rt.sin_tab[g] + off), s_row, 128u);
        }
        g_rope_done[p >> 3] |= bit;
    }
}

static uint64_t ds_kdesc(uint32_t gpu, uint32_t slot) {
    return g_dspark_kcode_base[gpu] + (uint64_t)slot * DS_KSLOT_SIZE;
}

static uint64_t ds_prefill_kdesc(uint32_t gpu, uint32_t kid) {
    return g_kcode_va[gpu] + g_dspark_prefill_off + (uint64_t)kid * DS_KSLOT_SIZE;
}

/* fence_mode: 0 = AGENT, 1 = SYS, 2 = AGENT_NOREL */
static uint64_t ds_emit_packed(uint32_t gpu, uint32_t slot, const DsparkDispatch *d, int fence_mode) {
    uint64_t ka = ds_karg_alloc(gpu, d->ka_size);
    if (!ka)
        return 0u;
    ds_copy_words((void *)(uintptr_t)ka, d->ka, d->ka_size);
    if (fence_mode == 1)
        kfd_mgpu_enqueue_sys(gpu, ds_kdesc(gpu, slot), ka, d->grid_x, d->block_x, d->lds_bytes);
    else if (fence_mode == 2)
        kfd_mgpu_enqueue_norel(gpu, ds_kdesc(gpu, slot), ka, d->grid_x, d->block_x, d->lds_bytes);
    else
        kfd_mgpu_enqueue(gpu, ds_kdesc(gpu, slot), ka, d->grid_x, d->block_x, d->lds_bytes);
    return ka;
}

typedef struct {
    uint64_t out_va;
    uint64_t w_va;
    uint64_t s_va;
    uint32_t N;
} DsSplitProj;

/* Emit generalized split-K MXFP8 linear (1..3 grouped projs, packed strides).
 * Returns kernarg VA (M sits at byte +40 for runtime patching) or 0 on error.
 * Uses slot 4 (M <= 8, 1 m-tile) or slot 8 (9..64, 4 m-tiles of 16 rows). */
static uint64_t ds_emit_split_linear(
    uint32_t gpu, const DsSplitProj *projs, uint32_t n_projs,
    uint64_t x_va, uint32_t K, uint32_t M, int use_batch64, int fence_mode) {
    uint32_t ka_bytes = 48u + (n_projs - 1u) * 32u;
    uint64_t ka = ds_karg_alloc(gpu, ka_bytes);
    if (!ka)
        return 0u;
    volatile uint64_t *p64 = (volatile uint64_t *)(uintptr_t)ka;
    volatile uint32_t *p32 = (volatile uint32_t *)(uintptr_t)ka;
    p64[0] = projs[0].out_va;
    p64[1] = projs[0].w_va;
    p64[2] = projs[0].s_va;
    p64[3] = x_va;
    p32[8] = projs[0].N;
    p32[9] = K;
    p32[10] = M;
    p32[11] = 0u;
    uint32_t total_n = projs[0].N;
    for (uint32_t i = 1u; i < n_projs; ++i) {
        uint64_t rec = ka + 48u + (uint64_t)(i - 1u) * 32u;
        volatile uint64_t *r64 = (volatile uint64_t *)(uintptr_t)rec;
        volatile uint32_t *r32 = (volatile uint32_t *)(uintptr_t)rec;
        r64[0] = projs[i].out_va;
        r64[1] = projs[i].w_va;
        r64[2] = projs[i].s_va;
        r32[6] = projs[i].N;
        r32[7] = 0u;
        total_n += projs[i].N;
    }
    uint32_t slot = use_batch64 ? 8u : 4u;
    uint32_t m_tiles = use_batch64 ? 4u : 1u;
    uint32_t grid_x = (total_n / 16u) * m_tiles * 256u;
    if (fence_mode == 1)
        kfd_mgpu_enqueue_sys(gpu, ds_kdesc(gpu, slot), ka, grid_x, 256u, 8192u);
    else if (fence_mode == 2)
        kfd_mgpu_enqueue_norel(gpu, ds_kdesc(gpu, slot), ka, grid_x, 256u, 8192u);
    else
        kfd_mgpu_enqueue(gpu, ds_kdesc(gpu, slot), ka, grid_x, 256u, 8192u);
    return ka;
}

/* Emit generalized split-K MXFP8 fused Gate+Up SwiGLU-OAI (slot 5, packed strides). */
static uint64_t ds_emit_split_swiglu(
    uint32_t gpu, uint64_t out_va,
    uint64_t wg_va, uint64_t sg_va, uint64_t wu_va, uint64_t su_va,
    uint64_t x_va, uint32_t N, uint32_t K, uint32_t M, int fence_mode) {
    uint64_t ka = ds_karg_alloc(gpu, 64u);
    if (!ka)
        return 0u;
    volatile uint64_t *p64 = (volatile uint64_t *)(uintptr_t)ka;
    volatile uint32_t *p32 = (volatile uint32_t *)(uintptr_t)ka;
    p64[0] = out_va;
    p64[1] = wg_va;
    p64[2] = sg_va;
    p64[3] = wu_va;
    p64[4] = su_va;
    p64[5] = x_va;
    p32[12] = N;
    p32[13] = K;
    p32[14] = M;
    p32[15] = 0u;
    uint32_t grid_x = (N / 16u) * 256u;
    if (fence_mode == 1)
        kfd_mgpu_enqueue_sys(gpu, ds_kdesc(gpu, 5u), ka, grid_x, 256u, 16384u);
    else if (fence_mode == 2)
        kfd_mgpu_enqueue_norel(gpu, ds_kdesc(gpu, 5u), ka, grid_x, 256u, 16384u);
    else
        kfd_mgpu_enqueue(gpu, ds_kdesc(gpu, 5u), ka, grid_x, 256u, 16384u);
    return ka;
}

static int ds_emit_rmsnorm8(uint32_t gpu, uint64_t y_va, uint64_t x_va, uint64_t w_va) {
    uint64_t ka = ds_karg_alloc(gpu, 64u);
    if (!ka)
        return -1;
    volatile uint64_t *p64 = (volatile uint64_t *)(uintptr_t)ka;
    volatile uint32_t *p32 = (volatile uint32_t *)(uintptr_t)ka;
    p64[0] = y_va;
    p64[1] = x_va;
    p64[2] = w_va;
    p32[6] = DS_HIDDEN;
    p32[7] = DS_RMS_EPS_BITS;
    kfd_mgpu_enqueue_norel(gpu, ds_prefill_kdesc(gpu, DS_KID_RMSNORM), ka, 256u * 8u, 256u, 32u);
    return 0;
}

static int ds_emit_rmsnorm64(uint32_t gpu, uint64_t y_va, uint64_t x_va, uint64_t w_va) {
    uint64_t ka = ds_karg_alloc(gpu, 64u);
    if (!ka)
        return -1;
    volatile uint64_t *p64 = (volatile uint64_t *)(uintptr_t)ka;
    volatile uint32_t *p32 = (volatile uint32_t *)(uintptr_t)ka;
    p64[0] = y_va;
    p64[1] = x_va;
    p64[2] = w_va;
    p32[6] = DS_HIDDEN;
    p32[7] = DS_RMS_EPS_BITS;
    kfd_mgpu_enqueue_norel(gpu, ds_kdesc(gpu, 6u), ka, 256u * 64u, 256u, 32u);
    return 0;
}

static uint64_t ds_emit_lamport_ar8(uint32_t gpu, uint64_t in_local_va, uint32_t call_idx) {
    uint64_t ka = ds_karg_alloc(gpu, 128u);
    if (!ka)
        return 0u;
    volatile uint64_t *p64 = (volatile uint64_t *)(uintptr_t)ka;
    volatile uint32_t *p32 = (volatile uint32_t *)(uintptr_t)ka;
    p64[0] = g_hidden[gpu];
    p64[1] = g_hidden[gpu];
    p64[2] = in_local_va;
    for (uint32_t r = 0u; r < DS_N_GPUS; ++r)
        p64[3u + r] = g_ds_rt.ar_inbox[r];
    p32[22] = DS_HIDDEN;
    p32[23] = gpu;
    uint32_t cur = call_idx % 3u;
    uint32_t clr = (cur + 2u) % 3u;
    p32[24] = cur * DS_AR_SLOT_BYTES;
    p32[25] = clr * DS_AR_SLOT_BYTES;
    p64[13] = g_replay_errors;
    kfd_mgpu_enqueue_norel(gpu, ds_prefill_kdesc(gpu, DS_KID_LAMPORT_AR), ka, (DS_HIDDEN / 256u) * 64u * 8u, 64u, 0u);
    return ka;
}

static int ds_record_ibs(void) {
    for (uint32_t g = 0u; g < DS_N_GPUS; ++g) {
        g_ds_rt.karg_cur[g] = g_ds_rt.karg_base[g];
        g_ds_rt.karg_limit[g] = g_ds_rt.karg_base[g] + DS_KARG_PERM_BYTES;

        /* --- 1. Steady-state Context Projection IB (12 packets, 1 <= M <= 8, no wrap) --- */
        kfd_mgpu_ib_begin(g, g_ds_rt.ctx_ib[g], DS_CTX_IB_BYTES);
        DsparkDispatch disp;
        DsparkFcKernarg fka;
        fka.y_ptr = g_ds_rt.ctx_fc[g];
        fka.w_ptr = g_dspark_fc[g];
        fka.x_ptr = g_dspark_aux[g];
        fka.M = 1u; /* patched per step; m_tiles == 1 for all 1..8 */
        fka.N = DS_HIDDEN;
        fka.K = 5u * DS_HIDDEN;
        fka.y_stride_b = DS_RES_BYTES;
        fka.w_stride_b = 5u * DS_ROW_BYTES;
        fka.x_stride_b = DS_AUX_ROW_BYTES;
        fka.flags = 1u;
        fka.reserved = 0u;
        fka.reserved2 = 0u;
        dspark_pack_fc_dispatch(&disp, &fka);
        uint64_t fka_va = ds_emit_packed(g, 0u, &disp, 1); /* SYS acquire on first packet */
        if (!fka_va)
            return -1;
        g_ds_rt.p_ctx_fc_x[g] = (volatile uint64_t *)(uintptr_t)(fka_va + __builtin_offsetof(DsparkFcKernarg, x_ptr));
        g_ds_rt.p_ctx_fc_m[g] = (volatile uint32_t *)(uintptr_t)(fka_va + __builtin_offsetof(DsparkFcKernarg, M));

        if (ds_emit_rmsnorm8(g, g_ds_rt.ctx_norm[g], g_ds_rt.ctx_fc[g], g_dspark_hidden_norm[g]) != 0)
            return -1;

        for (uint32_t l = 0u; l < DS_N_DRAFT_LAYERS; ++l) {
            const DsparkLayerPtrs *lp = st_get_layer(g, DS_BASE_N_LAYERS + l);
            DsSplitProj kv_projs[2] = {
                { g_ds_rt.ctx_k[g], lp->k_proj_w, lp->k_proj_s, 128u },
                { g_ds_rt.ctx_v[g], lp->v_proj_w, lp->v_proj_s, 128u },
            };
            uint64_t lka_va = ds_emit_split_linear(
                g, kv_projs, 2u, g_ds_rt.ctx_norm[g], DS_HIDDEN, 1u, 0, 0);
            if (!lka_va)
                return -1;
            g_ds_rt.p_ctx_kv_m[g][l] = (volatile uint32_t *)(uintptr_t)(lka_va + 40u);

            DsparkRopeRingKernarg rka = {
                0u, g_ds_rt.ring_k[g][l], g_ds_rt.ring_v[g][l],
                0u, g_ds_rt.ctx_k[g], g_ds_rt.ctx_v[g],
                0u, lp->k_norm, g_ds_rt.cos_tab[g], g_ds_rt.sin_tab[g],
                g_ds_rt.pos_buf[g], 1u, DS_Q_PER_GPU, DS_KV_PER_GPU,
                DSPARK_RING_MASK, 0u, 0u
            };
            dspark_pack_rope_ring_dispatch(&disp, &rka);
            uint64_t rka_va = ds_emit_packed(g, 1u, &disp, 0);
            if (!rka_va)
                return -1;
            g_ds_rt.p_ctx_rope_m[g][l] = (volatile uint32_t *)(uintptr_t)(rka_va + __builtin_offsetof(DsparkRopeRingKernarg, M));
            g_ds_rt.p_ctx_rope_k[g][l] = (volatile uint64_t *)(uintptr_t)(rka_va + __builtin_offsetof(DsparkRopeRingKernarg, k_out_ptr));
            g_ds_rt.p_ctx_rope_v[g][l] = (volatile uint64_t *)(uintptr_t)(rka_va + __builtin_offsetof(DsparkRopeRingKernarg, v_out_ptr));
            /* AQL grid_size_x sits at byte +12 of packet (3 + 2*l) */
            uint32_t pkt_idx = 3u + 2u * l;
            g_ds_rt.p_ctx_rope_gx[g][l] = (volatile uint32_t *)(uintptr_t)(g_ds_rt.ctx_ib[g] + (uint64_t)pkt_idx * 64u + 12u);
        }
        uint32_t ctx_dw = kfd_mgpu_ib_end(g);
        if (ctx_dw != DS_CTX_IB_PKTS * 16u)
            return -1;
        g_ds_rt.ctx_ib_dw = ctx_dw;

        /* --- 2. 5-layer Non-Causal Backbone + Head + Markov IB (54 packets) --- */
        kfd_mgpu_ib_begin(g, g_ds_rt.bb_ib[g], DS_BB_IB_BYTES);

        uint64_t eka = ds_karg_alloc(g, 64u);
        if (!eka)
            return -1;
        volatile uint64_t *ep64 = (volatile uint64_t *)(uintptr_t)eka;
        volatile uint32_t *ep32 = (volatile uint32_t *)(uintptr_t)eka;
        ep64[0] = g_hidden[g];
        ep64[1] = g_embed_tokens_vram[g];
        ep32[4] = 0u; /* patched */
        ep32[5] = DS_HIDDEN;
        ep32[6] = 0u; /* patched */
        for (uint32_t i = 1u; i < 8u; ++i)
            ep32[6u + i] = DS_NOISE_TOKEN_ID;
        g_ds_rt.p_bb_embed_tok0[g] = &ep32[4];
        g_ds_rt.p_bb_embed_tok1[g] = &ep32[6];
        kfd_mgpu_enqueue_sys(g, ds_prefill_kdesc(g, DS_KID_EMBED), eka, (DS_HIDDEN / 4u) * 8u, 64u, 0u);

        for (uint32_t l = 0u; l < DS_N_DRAFT_LAYERS; ++l) {
            const DsparkLayerPtrs *lp = st_get_layer(g, DS_BASE_N_LAYERS + l);

            if (ds_emit_rmsnorm8(g, g_normed[g], g_hidden[g], lp->input_layernorm) != 0)
                return -1;

            /* Grouped Q (2048) + K (128) + V (128) via generalized split-K MXFP8 */
            DsSplitProj qkv_projs[3] = {
                { g_q_buf[g], lp->q_proj_w, lp->q_proj_s, 2048u },
                { g_k_buf[g], lp->k_proj_w, lp->k_proj_s, 128u  },
                { g_v_buf[g], lp->v_proj_w, lp->v_proj_s, 128u  },
            };
            if (!ds_emit_split_linear(g, qkv_projs, 3u, g_normed[g], DS_HIDDEN, DSPARK_K, 0, 0))
                return -1;

            /* Query QK-Norm + partial NeoX RoPE (in-place) */
            DsparkRopeRingKernarg qr_ka = {
                g_q_buf[g], g_k_buf[g], 0u, g_q_buf[g], g_k_buf[g], 0u,
                lp->q_norm, lp->k_norm, g_ds_rt.cos_tab[g], g_ds_rt.sin_tab[g],
                g_ds_rt.pos_buf[g] + DS_QPOS_OFFSET, DSPARK_K, DS_Q_PER_GPU, DS_KV_PER_GPU,
                DSPARK_RING_MASK, 1u, 0u
            };
            dspark_pack_rope_ring_dispatch(&disp, &qr_ka);
            if (!ds_emit_packed(g, 1u, &disp, 0))
                return -1;

            /* Non-causal 4096-window split-KV GQA (32 splits) + pipelined merge */
            DsparkAttnKernarg aka = {
                g_attn_out[g], g_q_buf[g], g_ds_rt.ring_k[g][l], g_ds_rt.ring_v[g][l],
                g_k_buf[g], g_v_buf[g], DSPARK_K, DS_Q_PER_GPU, DS_KV_PER_GPU,
                0u, 0u, DSPARK_WINDOW, DSPARK_RING_MASK, DS_ATTN_SPLITS, g_ds_rt.attn_partials[g], 0u
            };
            dspark_pack_attn_dispatch(&disp, &aka);
            uint64_t aka_va = ds_emit_packed(g, 2u, &disp, 0);
            if (!aka_va)
                return -1;
            kfd_mgpu_enqueue(g, ds_kdesc(g, 7u), aka_va, DSPARK_K * DS_Q_PER_GPU * 32u, 32u, 0u);
            g_ds_rt.p_bb_attn_ctx[g][l] = (volatile uint32_t *)(uintptr_t)(aka_va + __builtin_offsetof(DsparkAttnKernarg, ctx_len));
            g_ds_rt.p_bb_attn_qpos[g][l] = (volatile uint32_t *)(uintptr_t)(aka_va + __builtin_offsetof(DsparkAttnKernarg, query_start_pos));
            g_ds_rt.p_bb_attn_k[g][l] = (volatile uint64_t *)(uintptr_t)(aka_va + __builtin_offsetof(DsparkAttnKernarg, k_ring_ptr));
            g_ds_rt.p_bb_attn_v[g][l] = (volatile uint64_t *)(uintptr_t)(aka_va + __builtin_offsetof(DsparkAttnKernarg, v_ring_ptr));

            /* O projection [7, 2048] -> [7, 6144] + TP4 Lamport AR + residual */
            DsSplitProj o_proj = { g_p_attn[g], lp->o_proj_w, lp->o_proj_s, DS_HIDDEN };
            if (!ds_emit_split_linear(g, &o_proj, 1u, g_attn_out[g], 2048u, DSPARK_K, 0, 2))
                return -1;
            uint64_t ar0_va = ds_emit_lamport_ar8(g, g_p_attn[g], 2u * l);
            if (!ar0_va)
                return -1;
            g_ds_rt.p_bb_ar_cur[g][2u * l] = &((volatile uint32_t *)(uintptr_t)ar0_va)[24];
            g_ds_rt.p_bb_ar_clr[g][2u * l] = &((volatile uint32_t *)(uintptr_t)ar0_va)[25];

            /* Post-attention norm + Fused Gate/Up SwiGLU-OAI + Down + TP4 Lamport AR */
            if (ds_emit_rmsnorm8(g, g_normed[g], g_hidden[g], lp->post_attn_layernorm) != 0)
                return -1;

            if (!ds_emit_split_swiglu(
                    g, g_act_buf[g],
                    lp->mlp_gate_w, lp->mlp_gate_s, lp->mlp_up_w, lp->mlp_up_s,
                    g_normed[g], DS_MLP_INTER_GPU, DS_HIDDEN, DSPARK_K, 2))
                return -1;

            DsSplitProj d_proj = { g_p_ffn[g], lp->mlp_down_w, lp->mlp_down_s, DS_HIDDEN };
            if (!ds_emit_split_linear(g, &d_proj, 1u, g_act_buf[g], DS_MLP_INTER_GPU, DSPARK_K, 0, 2))
                return -1;
            uint64_t ar1_va = ds_emit_lamport_ar8(g, g_p_ffn[g], 2u * l + 1u);
            if (!ar1_va)
                return -1;
            g_ds_rt.p_bb_ar_cur[g][2u * l + 1u] = &((volatile uint32_t *)(uintptr_t)ar1_va)[24];
            g_ds_rt.p_bb_ar_clr[g][2u * l + 1u] = &((volatile uint32_t *)(uintptr_t)ar1_va)[25];
        }

        /* --- Phase 3: Final norm + shared lm_head + persistent TP4 Markov/conf --- */
        if (ds_emit_rmsnorm8(g, g_normed[g], g_hidden[g], g_dspark_final_norm[g]) != 0)
            return -1;

        DsparkFcKernarg lm_ka = {
            g_lm_logits[g], g_lm_head[g], g_normed[g],
            DSPARK_K, DS_VOCAB_PER_GPU, DS_HIDDEN,
            DS_VOCAB_PER_GPU * 4u, DS_ROW_BYTES, DS_ROW_BYTES,
            1u, 0u, 0u
        };
        dspark_pack_fc_dispatch(&disp, &lm_ka);
        if (!ds_emit_packed(g, 0u, &disp, 2))
            return -1;

        uint64_t r_sh = g_ds_rt.sh_io + (uint64_t)g * 128u;
        DsparkMarkovKernarg mka = {
            r_sh,
            r_sh + 32u,
            g_lm_logits[g],
            g_dspark_markov_w1[g],
            g_dspark_markov_w2[g],
            g_normed[g],
            g_dspark_conf_w[g],
            g_ds_rt.conf_b_f32[g],
            g_ds_rt.mk_inbox[0],
            g_ds_rt.mk_inbox[1],
            g_ds_rt.mk_inbox[2],
            g_ds_rt.mk_inbox[3],
            g_ds_rt.mk_wgsync[g],
            r_sh + 64u,
            DSPARK_K,
            DS_VOCAB_PER_GPU,
            g * DS_VOCAB_PER_GPU,
            DS_HIDDEN,
            0u, /* patched */
            g,
            DS_N_GPUS,
            DS_MK_NWGS,
            0u, /* patched */
            0u, /* patched */
            DSPARK_DEFAULT_POLL_LIMIT, /* patched */
            0u  /* n_seqs == 0 -> single-sequence mode reading last_token at +0x80 */
        };
        /* Emit 192-byte kernarg for k_dspark_markov_conf_batched.bin (64 WGs, 8 KiB LDS,
         * double-buffered B128 markov_w2 stream, 32-lane parallel wg_sync poll). */
        uint64_t mka_va = ds_karg_alloc(g, DS_MK_KARG_BYTES);
        if (!mka_va)
            return -1;
        ds_fill_u32(mka_va, DS_MK_KARG_BYTES / 4u, 0u);
        ds_copy_words((void *)(uintptr_t)mka_va, &mka, (uint32_t)sizeof(mka));
        kfd_mgpu_enqueue_sys(g, ds_kdesc(g, 3u), mka_va, DS_MK_NWGS * 128u, 128u, DS_MK_LDS_BYTES);
        g_ds_rt.p_bb_mk_tok[g] = (volatile uint32_t *)(uintptr_t)(mka_va + __builtin_offsetof(DsparkMarkovKernarg, last_token));
        g_ds_rt.p_bb_mk_cur[g] = (volatile uint32_t *)(uintptr_t)(mka_va + __builtin_offsetof(DsparkMarkovKernarg, cur_slot_idx));
        g_ds_rt.p_bb_mk_clr[g] = (volatile uint32_t *)(uintptr_t)(mka_va + __builtin_offsetof(DsparkMarkovKernarg, clr_slot_idx));
        g_ds_rt.p_bb_mk_poll[g] = (volatile uint32_t *)(uintptr_t)(mka_va + __builtin_offsetof(DsparkMarkovKernarg, poll_limit));

        uint32_t bb_dw = kfd_mgpu_ib_end(g);
        if (bb_dw != DS_BB_IB_PKTS * 16u)
            return -1;
        g_ds_rt.bb_ib_dw = bb_dw;
    }
    return 0;
}

static int ds_ensure_init(void) {
    if (g_ds_rt.ready)
        return 0;
    uint32_t ns = g_cache_slots;
    if (ns == 0u)
        ns = 1u;
    if (ns > DS_MAX_CACHE_SLOTS)
        ns = DS_MAX_CACHE_SLOTS;
    g_ds_rt.n_slots = ns;
    if (g_ds_rt.active_slot >= ns)
        g_ds_rt.active_slot = 0u;
    g_ds_rt.sh_io = kfd_mgpu_alloc_shared(4096u);
    if (!g_ds_rt.sh_io)
        return -1;
    for (uint32_t g = 0u; g < DS_N_GPUS; ++g) {
        for (uint32_t s = 0u; s < ns; ++s) {
            g_ds_rt.ring_k_pool[s][g] = kfd_mgpu_alloc_vram(g, DS_RING_POOL_BYTES, DS_KFD_VRAM);
            g_ds_rt.ring_v_pool[s][g] = kfd_mgpu_alloc_vram(g, DS_RING_POOL_BYTES, DS_KFD_VRAM);
            if (!g_ds_rt.ring_k_pool[s][g] || !g_ds_rt.ring_v_pool[s][g])
                return -1;
        }
        uint32_t cur_s = g_ds_rt.active_slot;
        for (uint32_t l = 0u; l < DS_N_DRAFT_LAYERS; ++l) {
            g_ds_rt.ring_k[g][l] = g_ds_rt.ring_k_pool[cur_s][g] + (uint64_t)l * DS_RING_LAYER_BYTES;
            g_ds_rt.ring_v[g][l] = g_ds_rt.ring_v_pool[cur_s][g] + (uint64_t)l * DS_RING_LAYER_BYTES;
        }
        uint64_t tab_sz = (uint64_t)DS_MAX_SEQ * 32u * 4u;
        g_ds_rt.ctx_fc[g] = kfd_mgpu_alloc_vram(g, (uint64_t)DS_CTX_CHUNK_MAX * DS_RES_BYTES, DS_KFD_VRAM_PUBLIC);
        g_ds_rt.ctx_norm[g] = kfd_mgpu_alloc_vram(g, (uint64_t)DS_CTX_CHUNK_MAX * DS_ROW_BYTES, DS_KFD_VRAM_PUBLIC);
        g_ds_rt.ctx_k[g] = kfd_mgpu_alloc_vram(g, (uint64_t)DS_CTX_CHUNK_MAX * DS_KV_ROW_BYTES, DS_KFD_VRAM_PUBLIC);
        g_ds_rt.ctx_v[g] = kfd_mgpu_alloc_vram(g, (uint64_t)DS_CTX_CHUNK_MAX * DS_KV_ROW_BYTES, DS_KFD_VRAM_PUBLIC);
        g_ds_rt.attn_partials[g] = kfd_mgpu_alloc_vram(g, DS_ATTN_PART_BYTES, DS_KFD_VRAM_PUBLIC);
        g_ds_rt.cos_tab[g] = kfd_mgpu_alloc_vram(g, tab_sz, DS_KFD_VRAM_PUBLIC);
        g_ds_rt.sin_tab[g] = kfd_mgpu_alloc_vram(g, tab_sz, DS_KFD_VRAM_PUBLIC);
        g_ds_rt.pos_buf[g] = kfd_mgpu_alloc_vram(g, DS_POS_BUF_BYTES, DS_KFD_VRAM_PUBLIC);
        g_ds_rt.karg_base[g] = kfd_mgpu_alloc_vram(g, DS_KARG_BYTES, DS_KFD_VRAM_PUBLIC);
        g_ds_rt.conf_b_f32[g] = kfd_mgpu_alloc_vram(g, 64u, DS_KFD_VRAM_PUBLIC);
        g_ds_rt.ar_inbox[g] = kfd_mgpu_alloc_vram_p2p(g, 3u * DS_AR_SLOT_BYTES);
        g_ds_rt.mk_inbox[g] = kfd_mgpu_alloc_vram_p2p(g, DS_MK_INBOX_BYTES);
        g_ds_rt.mk_wgsync[g] = kfd_mgpu_alloc_vram(g, DS_MK_WGSYNC_BYTES, DS_KFD_VRAM_PUBLIC);
        g_ds_rt.ctx_ib[g] = kfd_mgpu_ib_alloc(g, DS_CTX_IB_BYTES);
        g_ds_rt.bb_ib[g] = kfd_mgpu_ib_alloc(g, DS_BB_IB_BYTES);
        if (!g_ds_rt.ctx_fc[g] || !g_ds_rt.ctx_norm[g] || !g_ds_rt.ctx_k[g] || !g_ds_rt.ctx_v[g] ||
            !g_ds_rt.attn_partials[g] || !g_ds_rt.cos_tab[g] || !g_ds_rt.sin_tab[g] || !g_ds_rt.pos_buf[g] ||
            !g_ds_rt.karg_base[g] || !g_ds_rt.conf_b_f32[g] || !g_ds_rt.ar_inbox[g] ||
            !g_ds_rt.mk_inbox[g] || !g_ds_rt.mk_wgsync[g] || !g_ds_rt.ctx_ib[g] || !g_ds_rt.bb_ib[g])
            return -1;

        ds_fill_u32(g_ds_rt.ar_inbox[g], (3u * DS_AR_SLOT_BYTES) / 4u, DS_LAMPORT_SENT);
        ds_fill_u32(g_ds_rt.mk_inbox[g], DS_MK_INBOX_BYTES / 4u, DS_LAMPORT_SENT);
        ds_fill_u32(g_ds_rt.mk_wgsync[g], DS_MK_WGSYNC_BYTES / 4u, DS_LAMPORT_SENT);

        /* Convert 1-element BF16 confidence bias from safetensors -> FP32 scalar */
        uint16_t bf = 0u;
        if (g_dspark_conf_b[g])
            bf = *(const volatile uint16_t *)(uintptr_t)g_dspark_conf_b[g];
        uint32_t f32_bits = (uint32_t)bf << 16;
        *(volatile uint32_t *)(uintptr_t)g_ds_rt.conf_b_f32[g] = f32_bits;
    }
    if (ds_record_ibs() != 0)
        return -1;
    g_ds_rt.ar_call_idx = 0u;
    g_ds_rt.ready = 1;
    return 0;
}

int dspark_select_slot(uint32_t slot) {
    uint32_t ns = g_ds_rt.ready ? g_ds_rt.n_slots : (g_cache_slots ? g_cache_slots : 1u);
    if (ns > DS_MAX_CACHE_SLOTS)
        ns = DS_MAX_CACHE_SLOTS;
    if (slot >= ns)
        return -1;
    g_ds_rt.active_slot = slot;
    if (!g_ds_rt.ready)
        return 0;
    for (uint32_t g = 0u; g < DS_N_GPUS; ++g) {
        for (uint32_t l = 0u; l < DS_N_DRAFT_LAYERS; ++l) {
            uint64_t rk = g_ds_rt.ring_k_pool[slot][g] + (uint64_t)l * DS_RING_LAYER_BYTES;
            uint64_t rv = g_ds_rt.ring_v_pool[slot][g] + (uint64_t)l * DS_RING_LAYER_BYTES;
            g_ds_rt.ring_k[g][l] = rk;
            g_ds_rt.ring_v[g][l] = rv;
            *g_ds_rt.p_ctx_rope_k[g][l] = rk;
            *g_ds_rt.p_ctx_rope_v[g][l] = rv;
            *g_ds_rt.p_bb_attn_k[g][l] = rk;
            *g_ds_rt.p_bb_attn_v[g][l] = rv;
        }
    }
    __asm__ volatile("sfence" ::: "memory");
    uint32_t sink = 0u;
    for (uint32_t g = 0u; g < DS_N_GPUS; ++g) {
        if (g_ds_rt.karg_base[g])
            sink ^= *(const volatile uint32_t *)(uintptr_t)g_ds_rt.karg_base[g];
    }
    (void)sink;
    __asm__ volatile("lfence" ::: "memory");
    return 0;
}

int dspark_get_ring_pools(uint32_t slot, uint32_t gpu, uint64_t *k_pool, uint64_t *v_pool) {
    if (!g_ds_rt.ready || slot >= g_ds_rt.n_slots || gpu >= DS_N_GPUS)
        return -1;
    if (k_pool)
        *k_pool = g_ds_rt.ring_k_pool[slot][gpu];
    if (v_pool)
        *v_pool = g_ds_rt.ring_v_pool[slot][gpu];
    return 0;
}

static int ds_emit_ctx_multichunk(uint32_t g, uint32_t ctx_pos0, uint32_t ctx_m) {
    /* Transient kernargs occupy [DS_KARG_PERM_BYTES .. DS_KARG_BYTES), keeping permanent IB kernargs intact. */
    g_ds_rt.karg_cur[g] = g_ds_rt.karg_base[g] + DS_KARG_PERM_BYTES;
    g_ds_rt.karg_limit[g] = g_ds_rt.karg_base[g] + DS_KARG_BYTES;
    uint32_t off = 0u;
    while (off < ctx_m) {
        uint32_t p0 = ctx_pos0 + off;
        uint32_t slot = p0 & DSPARK_AUX_RING_MASK;
        uint32_t rem = ctx_m - off;
        uint32_t to_wrap = DSPARK_AUX_RING_SLOTS - slot;
        uint32_t b_m = (rem < to_wrap) ? rem : to_wrap;
        if (b_m > DS_CTX_CHUNK_MAX)
            b_m = DS_CTX_CHUNK_MAX;

        DsparkFcKernarg fka;
        fka.y_ptr = g_ds_rt.ctx_fc[g];
        fka.w_ptr = g_dspark_fc[g];
        fka.x_ptr = g_dspark_aux[g] + (uint64_t)slot * DS_AUX_ROW_BYTES;
        fka.M = b_m;
        fka.N = DS_HIDDEN;
        fka.K = 5u * DS_HIDDEN;
        fka.y_stride_b = DS_RES_BYTES;
        fka.w_stride_b = 5u * DS_ROW_BYTES;
        fka.x_stride_b = DS_AUX_ROW_BYTES;
        fka.flags = 1u;
        fka.reserved = 0u;
        fka.reserved2 = 0u;
        DsparkDispatch disp;
        dspark_pack_fc_dispatch(&disp, &fka);
        if (!ds_emit_packed(g, 0u, &disp, (off == 0u) ? 1 : 0))
            return -1;
        int nrc = (b_m <= 8u)
            ? ds_emit_rmsnorm8(g, g_ds_rt.ctx_norm[g], g_ds_rt.ctx_fc[g], g_dspark_hidden_norm[g])
            : ds_emit_rmsnorm64(g, g_ds_rt.ctx_norm[g], g_ds_rt.ctx_fc[g], g_dspark_hidden_norm[g]);
        if (nrc != 0)
            return -1;

        for (uint32_t l = 0u; l < DS_N_DRAFT_LAYERS; ++l) {
            const DsparkLayerPtrs *lp = st_get_layer(g, DS_BASE_N_LAYERS + l);
            DsSplitProj kv_projs[2] = {
                { g_ds_rt.ctx_k[g], lp->k_proj_w, lp->k_proj_s, 128u },
                { g_ds_rt.ctx_v[g], lp->v_proj_w, lp->v_proj_s, 128u },
            };
            if (!ds_emit_split_linear(
                    g, kv_projs, 2u, g_ds_rt.ctx_norm[g], DS_HIDDEN, b_m, (b_m > 8u) ? 1 : 0, 0))
                return -1;

            DsparkRopeRingKernarg rka = {
                0u, g_ds_rt.ring_k[g][l], g_ds_rt.ring_v[g][l],
                0u, g_ds_rt.ctx_k[g], g_ds_rt.ctx_v[g],
                0u, lp->k_norm, g_ds_rt.cos_tab[g], g_ds_rt.sin_tab[g],
                g_ds_rt.pos_buf[g] + (uint64_t)off * 4u, b_m, DS_Q_PER_GPU, DS_KV_PER_GPU,
                DSPARK_RING_MASK, 0u, 0u
            };
            dspark_pack_rope_ring_dispatch(&disp, &rka);
            if (!ds_emit_packed(g, 1u, &disp, 0))
                return -1;
        }
        off += b_m;
    }
    return 0;
}

int forward_dspark_draft_7(
    uint32_t last_token,
    uint32_t ctx_start,
    uint32_t ctx_count,
    uint32_t query_start_pos,
    uint32_t cur_slot_idx,
    uint32_t clr_slot_idx,
    uint32_t poll_limit,
    uint32_t out_draft[DSPARK_K],
    float out_conf[DSPARK_K],
    uint32_t out_timeout[4]) {

    if (ds_ensure_init() != 0)
        return -1;

    /* Reset per-rank coherent timeout flags */
    for (uint32_t g = 0u; g < DS_N_GPUS; ++g) {
        volatile uint32_t *r_to = (volatile uint32_t *)(uintptr_t)(g_ds_rt.sh_io + (uint64_t)g * 128u + 64u);
        for (uint32_t i = 0u; i < 4u; ++i)
            r_to[i] = 0u;
    }

    /* Clamp aux projection rows to the 4096-row prompt-tail aux ring */
    uint32_t ctx_m = ctx_count;
    uint32_t ctx_pos0 = ctx_start;
    if (ctx_m > DSPARK_WINDOW) {
        ctx_pos0 += (ctx_m - DSPARK_WINDOW);
        ctx_m = DSPARK_WINDOW;
    }

    if (ctx_m > 0u) {
        ds_fill_rope_rows(ctx_pos0, ctx_m);
        for (uint32_t g = 0u; g < DS_N_GPUS; ++g) {
            volatile uint32_t *pos = (volatile uint32_t *)(uintptr_t)g_ds_rt.pos_buf[g];
            for (uint32_t r = 0u; r < ctx_m; ++r)
                pos[r] = ctx_pos0 + r;
        }
    }
    ds_fill_rope_rows(query_start_pos, DSPARK_K);
    for (uint32_t g = 0u; g < DS_N_GPUS; ++g) {
        volatile uint32_t *qpos = (volatile uint32_t *)(uintptr_t)(g_ds_rt.pos_buf[g] + DS_QPOS_OFFSET);
        for (uint32_t r = 0u; r < DSPARK_K; ++r)
            qpos[r] = query_start_pos + r;
    }

    uint32_t ctx_slot0 = ctx_pos0 & DSPARK_AUX_RING_MASK;
    int use_ctx_ib = (ctx_m > 0u && ctx_m <= 8u && (ctx_slot0 + ctx_m <= DSPARK_AUX_RING_SLOTS));
    uint32_t ctx_len = query_start_pos;
    uint32_t base_ar = g_ds_rt.ar_call_idx;

    /* Patch steady-state IB kernargs and grid sizes on all 4 ranks */
    for (uint32_t g = 0u; g < DS_N_GPUS; ++g) {
        if (use_ctx_ib) {
            *g_ds_rt.p_ctx_fc_x[g] = g_dspark_aux[g] + (uint64_t)ctx_slot0 * DS_AUX_ROW_BYTES;
            *g_ds_rt.p_ctx_fc_m[g] = ctx_m;
            for (uint32_t l = 0u; l < DS_N_DRAFT_LAYERS; ++l) {
                *g_ds_rt.p_ctx_kv_m[g][l] = ctx_m;
                *g_ds_rt.p_ctx_rope_m[g][l] = ctx_m;
                *g_ds_rt.p_ctx_rope_gx[g][l] = ctx_m * 32u;
            }
        }
        *g_ds_rt.p_bb_embed_tok0[g] = last_token;
        *g_ds_rt.p_bb_embed_tok1[g] = last_token;
        for (uint32_t l = 0u; l < DS_N_DRAFT_LAYERS; ++l) {
            *g_ds_rt.p_bb_attn_ctx[g][l] = ctx_len;
            *g_ds_rt.p_bb_attn_qpos[g][l] = query_start_pos;
        }
        for (uint32_t k = 0u; k < DS_N_DRAFT_LAYERS * 2u; ++k) {
            uint32_t cur = (base_ar + k) % 3u;
            uint32_t clr = (cur + 2u) % 3u;
            *g_ds_rt.p_bb_ar_cur[g][k] = cur * DS_AR_SLOT_BYTES;
            *g_ds_rt.p_bb_ar_clr[g][k] = clr * DS_AR_SLOT_BYTES;
        }
        *g_ds_rt.p_bb_mk_tok[g] = last_token;
        *g_ds_rt.p_bb_mk_cur[g] = cur_slot_idx;
        *g_ds_rt.p_bb_mk_clr[g] = clr_slot_idx;
        *g_ds_rt.p_bb_mk_poll[g] = poll_limit;
    }
    __asm__ volatile("sfence" ::: "memory");

    /* Replay recorded IBs (or multi-chunk Phase 1 on post-prefill / wrap) with one sync */
    for (uint32_t g = 0u; g < DS_N_GPUS; ++g) {
        if (use_ctx_ib) {
            kfd_mgpu_enqueue_ib(g, g_ds_rt.ctx_ib[g], g_ds_rt.ctx_ib_dw);
        } else if (ctx_m > 0u) {
            if (ds_emit_ctx_multichunk(g, ctx_pos0, ctx_m) != 0)
                return -1;
        }
        kfd_mgpu_enqueue_ib(g, g_ds_rt.bb_ib[g], g_ds_rt.bb_ib_dw);
    }

    g_ds_rt.ar_call_idx = base_ar + (DS_N_DRAFT_LAYERS * 2u);
    if (kfd_mgpu_sync_all() != 0)
        return -1;

    volatile uint32_t *sh_u32 = (volatile uint32_t *)(uintptr_t)g_ds_rt.sh_io;
    volatile float *sh_f32 = (volatile float *)(uintptr_t)(g_ds_rt.sh_io + 32u);
    for (uint32_t i = 0u; i < DSPARK_K; ++i) {
        out_draft[i] = sh_u32[i];
        out_conf[i] = sh_f32[i];
    }
    for (uint32_t i = 0u; i < 4u; ++i)
        out_timeout[i] = 0u;
    for (uint32_t g = 0u; g < DS_N_GPUS; ++g) {
        volatile uint32_t *r_to = (volatile uint32_t *)(uintptr_t)(g_ds_rt.sh_io + (uint64_t)g * 128u + 64u);
        if (r_to[0] != 0u) {
            for (uint32_t i = 0u; i < 4u; ++i)
                out_timeout[i] = r_to[i];
            break;
        }
    }
    return 0;
}
