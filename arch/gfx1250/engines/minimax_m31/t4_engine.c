/*
 * t4_engine.c - Freestanding Multi-Sequence Paged Forward & Batched Draft Dispatcher
 *
 * Zero libc dependencies. Works identically across 4-rank hardware, CPU replay
 * verification, and Mirage ROCjitsu simulator parity testing.
 */
#include "t4_engine.h"
#include "rope.h"

_Static_assert(sizeof(T4Engine) <= 16384u, "T4Engine size limit");

#define T4_KFD_VRAM_PUBLIC MM_KFD_VRAM_PUBLIC
#define T4_RMS_EPS_U32     MM_RMS_EPS_BITS
#define T4_ROUTED_SCALE    MM_ROUTED_SCALE_BITS
#define T4_LAMPORT_SENT    MM_LAMPORT_SENTINEL
#define T4_KARG_RING_BYTES (4u * 1024u * 1024u)
#define T4_IB_CACHE_SLOTS  8u
#define T4_IB_MAX_BYTES    (128u * 1024u)
#define T4_IB_KARG_BYTES   (256u * 1024u)
#define T4_DS_IB_CACHE_SLOTS 4u
#define T4_DS_IB_MAX_BYTES   (16u * 1024u)
#define T4_DS_IB_KARG_BYTES  (32u * 1024u)
#define T4_DS_MAX_MK_GROUPS  ((T4_MAX_REQS + MM_T4_MK_MAX_SEQS - 1u) / MM_T4_MK_MAX_SEQS)
#define T4_KARG_TRANSIENT_BYTES \
    (T4_KARG_RING_BYTES - T4_IB_CACHE_SLOTS * T4_IB_KARG_BYTES - \
     T4_DS_IB_CACHE_SLOTS * T4_DS_IB_KARG_BYTES)
#define T4_EXPERT_TAG_OFF  64u
#ifdef MM_TP_EXPERTS
#define T4_EXPERT_LAYOUT   0x32543457u /* 'W4T2' */
#else
#define T4_EXPERT_LAYOUT   0x31503457u /* 'W4P1' */
#endif

enum {
    ENG_FENCE_NOREL = 0,
    ENG_FENCE_SYS   = 1,
    ENG_FENCE_AGENT = 2,
    ENG_FENCE_NOBAR = 3,
    ENG_FENCE_NOBAR_NOREL = 4,
};

/* --- Exact GPU Kernel Argument Structs --- */

typedef struct __attribute__((packed)) {
    uint64_t k_base;
    uint64_t v_base;
    uint64_t ik_base;
    uint64_t cow_ops;
    uint64_t layer_stride_b;
    uint32_t n_ops;
    uint32_t n_layers;
} T4KaCowCopy;
_Static_assert(sizeof(T4KaCowCopy) == 48, "T4KaCowCopy size");

typedef struct __attribute__((packed)) {
    uint64_t out_f32;
    uint64_t embed_bf16;
    uint64_t tok_ids_ptr;
    uint32_t M_pad;
    uint32_t dim;
} T4KaEmbed;
_Static_assert(sizeof(T4KaEmbed) == 32, "T4KaEmbed size");

typedef struct __attribute__((packed)) {
    uint64_t y_out;
    uint64_t x_in;
    uint64_t w_bf16;
    uint32_t dim;
    uint32_t eps;
    uint32_t M_pad;
    uint32_t _pad;
} T4KaRmsNorm;
_Static_assert(sizeof(T4KaRmsNorm) == 40, "T4KaRmsNorm size");

typedef struct __attribute__((packed)) {
    uint64_t out;
    uint64_t w;
    uint64_t s;
    uint64_t x;
    uint32_t N;
    uint32_t K;
    uint32_t M_pad;
    uint32_t _pad;
} T4KaMxfp8Linear;
_Static_assert(sizeof(T4KaMxfp8Linear) == 48, "T4KaMxfp8Linear size");

typedef struct __attribute__((packed)) {
    uint64_t out;
    uint64_t w;
    uint64_t s;
    uint32_t N;
    uint32_t _pad;
} T4KaMxfp8ExtraProj;
_Static_assert(sizeof(T4KaMxfp8ExtraProj) == 32, "T4KaMxfp8ExtraProj size");

typedef struct __attribute__((packed)) {
    T4KaMxfp8Linear q;
    T4KaMxfp8ExtraProj extra[4]; /* K, V, IQ, IK */
} T4KaMxfp8GroupedQkv;
_Static_assert(sizeof(T4KaMxfp8GroupedQkv) == 176, "T4KaMxfp8GroupedQkv size");

typedef struct __attribute__((packed)) {
    uint64_t out;
    uint64_t wg;
    uint64_t sg;
    uint64_t wu;
    uint64_t su;
    uint64_t x;
    uint32_t N;
    uint32_t K;
    uint32_t M_pad;
    uint32_t _pad;
} T4KaMxfp8Gate;
_Static_assert(sizeof(T4KaMxfp8Gate) == 64, "T4KaMxfp8Gate size");

typedef struct __attribute__((packed)) {
    uint64_t q_io;
    uint64_t k_in;
    uint64_t v_in;
    uint64_t kv_cache_k;
    uint64_t kv_cache_v;
    uint64_t q_norm_w;
    uint64_t k_norm_w;
    uint32_t pos;
    uint32_t n_q;
    uint32_t n_kv;
    uint32_t use_table;
    uint32_t _pad[2];
    float inv_freq[32];
    uint64_t iq_io;
    uint64_t ik_in;
    uint64_t index_cache;
    uint64_t iq_norm_w;
    uint64_t ik_norm_w;
    uint64_t row_meta;
    uint64_t block_table;
    uint32_t M_pad;
    uint32_t bt_stride;
} T4KaQkRopeKv;
_Static_assert(sizeof(T4KaQkRopeKv) == 272, "T4KaQkRopeKv size");

typedef struct __attribute__((packed)) {
    uint64_t iq;
    uint64_t ik_cache;
    uint64_t scores;
    uint64_t row_meta;
    uint64_t block_table;
    uint32_t n_tiles;
    uint32_t iq_stride_b;
    uint32_t score_stride_b;
    uint32_t max_blocks;
    uint32_t bt_stride;
    uint32_t _pad;
    uint64_t tile_descs;
} T4KaIndexScore;
_Static_assert(sizeof(T4KaIndexScore) == 72, "T4KaIndexScore size");

typedef struct __attribute__((packed)) {
    uint64_t blocks;
    uint64_t scores;
    uint64_t row_meta;
    uint32_t M_pad;
    uint32_t score_stride_b;
} T4KaIndexTopk;
_Static_assert(sizeof(T4KaIndexTopk) == 32, "T4KaIndexTopk size");

typedef struct __attribute__((packed)) {
    uint64_t out;
    uint64_t q;
    uint64_t kv_k;
    uint64_t kv_v;
    uint64_t partials;
    uint64_t blocks;
    uint64_t row_meta;
    uint64_t block_table;
    uint64_t err_flag;
    uint32_t M_pad;
    uint32_t n_q;
    uint32_t n_kv;
    uint32_t grid_splits;
    uint32_t q_stride_b;
    uint32_t bt_stride;
} T4KaGqaHeads;
_Static_assert(sizeof(T4KaGqaHeads) == 96, "T4KaGqaHeads size");

typedef struct __attribute__((packed)) {
    uint64_t y_out;
    uint64_t w_f32;
    uint64_t x;
    uint32_t M_exp;
    uint32_t K;
    uint32_t M_pad;
    uint32_t _pad;
} T4KaRouterGemv;
_Static_assert(sizeof(T4KaRouterGemv) == 40, "T4KaRouterGemv size");

typedef struct __attribute__((packed)) {
    uint64_t local_ids;
    uint64_t local_w;
    uint64_t logits;
    uint64_t bias;
    uint32_t ep_rank;
    uint32_t epg;
    uint32_t routed_scale;
    uint32_t _pad;
    uint64_t row_meta;
    uint32_t M_pad;
    uint32_t _pad2;
} T4KaRouterTopk;
_Static_assert(sizeof(T4KaRouterTopk) == 64, "T4KaRouterTopk size");

typedef struct __attribute__((packed)) {
    uint64_t plan;
    uint64_t ids;
    uint32_t rows;
    uint32_t waves;
    uint64_t reserved;
} T4KaMoeGroup;
_Static_assert(sizeof(T4KaMoeGroup) == 32, "T4KaMoeGroup size");

typedef struct __attribute__((packed)) {
    uint64_t out;
    uint64_t w;
    uint64_t s;
    uint64_t w_up;
    uint64_t s_up;
    uint64_t x;
    uint64_t plan;
    uint64_t reserved;
} T4KaMoeW4a16;
_Static_assert(sizeof(T4KaMoeW4a16) == 64, "T4KaMoeW4a16 size");

typedef struct __attribute__((packed)) {
    uint64_t shared_inout;
    uint64_t moe_down;
    uint64_t moe_plan;
    uint64_t moe_w;
} T4KaMoeFold;
_Static_assert(sizeof(T4KaMoeFold) == 32, "T4KaMoeFold size");

typedef struct __attribute__((packed)) {
    uint64_t out_f32;
    uint64_t res_f32;
    uint64_t in_local;
    uint64_t inbox[8];
    uint32_t N;
    uint32_t my_rank;
    uint32_t cur_slot_bytes;
    uint32_t clr_slot_bytes;
    uint64_t timeout_rec;
} T4KaLamportArUnfused;
_Static_assert(sizeof(T4KaLamportArUnfused) == 112, "T4KaLamportArUnfused size");

typedef struct __attribute__((packed)) {
    uint64_t out_f32;
    uint64_t res_f32;
    uint64_t in_local;
    uint64_t inbox[8];
    uint32_t N;
    uint32_t my_rank;
    uint32_t cur_slot_bytes;
    uint32_t clr_slot_bytes;
    uint64_t timeout_rec;
    uint64_t norm_out;
    uint64_t norm_w;
    uint64_t moe_down;
    uint64_t moe_plan;
    uint64_t moe_w;
    uint32_t norm_eps;
    uint32_t pair_limit;
    uint32_t plan_off;
    uint32_t M_pad;
    uint64_t _pad;
} T4KaLamportAr;
_Static_assert(sizeof(T4KaLamportAr) == 176, "T4KaLamportAr size");

typedef struct __attribute__((packed)) {
    uint64_t dst_base;
    uint64_t src_f32;
    uint32_t dim;
    uint32_t dst_row_bytes;
    uint32_t start_pos;
    uint32_t ring_mask;
    uint64_t row_meta;
    uint32_t M_pad;
    uint32_t aux_ring_stride_b;
} T4KaAuxCapture;
_Static_assert(sizeof(T4KaAuxCapture) == 48, "T4KaAuxCapture size");

typedef struct __attribute__((packed)) {
    uint64_t y_out;
    uint64_t w_bf16;
    uint64_t x;
    uint32_t M_vocab;
    uint32_t K;
    uint64_t head_gather;
    uint32_t n_head;
    uint32_t h_tile_shift;
} T4KaLmHead;
_Static_assert(sizeof(T4KaLmHead) == 48, "T4KaLmHead size");

typedef struct __attribute__((packed)) {
    uint64_t out_val;
    uint64_t out_idx;
    uint64_t logits_in;
    uint32_t vocab_local;
    uint32_t vocab_offset;
} T4KaArgmax;
_Static_assert(sizeof(T4KaArgmax) == 32, "T4KaArgmax size");

/* --- Fixed-M_pad AQL Command Replay Cache --- */

typedef struct {
    uint64_t ib_va;
    uint32_t ib_dw;
    uint64_t karg_base;
    uint64_t karg_limit;
    uint32_t n_score;
    uint32_t n_gqa;
    uint32_t n_ar;
    T4KaIndexScore *score_ka[T4_MAX_LAYERS];
    uint32_t *score_gx[T4_MAX_LAYERS];
    T4KaGqaHeads *gqa_ka[T4_MAX_LAYERS];
    uint32_t *gqa_gx[T4_MAX_LAYERS];
    uint32_t *ar_cur[2u * T4_MAX_LAYERS];
    uint32_t *ar_clr[2u * T4_MAX_LAYERS];
    T4KaLmHead *lm_ka;
    uint32_t *lm_gx;
    uint32_t *am_gx;
} T4IbGpuRec;

typedef struct {
    uint8_t valid;
    uint8_t has_score;
    uint8_t has_head;
    uint8_t ar_phase;
    uint8_t moe_mode;
    uint8_t _pad[3];
    uint32_t m_pad;
    uint32_t last_n_tiles;
    uint32_t last_max_blocks;
    uint32_t last_grid_splits;
    uint32_t last_n_head;
    uint64_t last_use;
    T4IbGpuRec gpu[T4_MAX_GPUS];
} T4IbSlot;

typedef struct {
    uint64_t use_clock;
    T4IbSlot slots[T4_IB_CACHE_SLOTS];
} T4IbCache;

/* --- Per-n_seqs Batched Draft Phase 1+2 AQL Command Replay Cache --- */

typedef struct {
    uint64_t ib_va;
    uint32_t ib_dw;
    uint64_t karg_base;
    uint64_t karg_limit;
    uint32_t n_ar;
    uint32_t n_mk;
    uint32_t *ar_cur[2u * T4_DRAFT_LAYERS];
    uint32_t *ar_clr[2u * T4_DRAFT_LAYERS];
    T4DsparkMarkovKernarg *mk_ka[T4_DS_MAX_MK_GROUPS];
} T4DsIbGpuRec;

typedef struct {
    uint8_t valid;
    uint8_t ar_phase;
    uint8_t _pad[2];
    uint32_t n_seqs;
    uint32_t ds_splits;
    uint32_t mk_batch_mask;
    uint64_t last_use;
    T4DsIbGpuRec gpu[T4_MAX_GPUS];
} T4DsIbSlot;

typedef struct {
    uint64_t use_clock;
    T4DsIbSlot slots[T4_DS_IB_CACHE_SLOTS];
} T4DsIbCache;

typedef struct {
    uint32_t n_active;
    uint32_t batch_mask;
    uint32_t s0[T4_DS_MAX_MK_GROUPS];
    uint32_t batch_c[T4_DS_MAX_MK_GROUPS];
    uint32_t cur_slot[T4_DS_MAX_MK_GROUPS];
    uint32_t clr_slot[T4_DS_MAX_MK_GROUPS];
    uint32_t anchors[T4_DS_MAX_MK_GROUPS][MM_T4_MK_MAX_SEQS];
} T4DsMkPlan;

/* --- Freestanding Helpers --- */

static void eng_zero(void *dst, size_t n) {
    uint8_t *p = (uint8_t *)dst;
    for (size_t i = 0; i < n; i++)
        p[i] = 0;
}

static void eng_copy(void *dst, const void *src, size_t n) {
    uint8_t *d = (uint8_t *)dst;
    const uint8_t *s = (const uint8_t *)src;
    for (size_t i = 0; i < n; i++)
        d[i] = s[i];
}

static uint64_t eng_align64(uint64_t n) {
    return (n + 63ull) & ~63ull;
}

static void eng_copy_vram(uint64_t dst_va, const void *src, size_t n) {
    volatile uint8_t *d = (volatile uint8_t *)(uintptr_t)dst_va;
    const uint8_t *s = (const uint8_t *)src;
    size_t i = 0;
    if ((((uintptr_t)d | (uintptr_t)s) & 7u) == 0u) {
        for (; i + 8u <= n; i += 8u) {
            uint64_t v;
            eng_copy(&v, s + i, 8u);
            *(volatile uint64_t *)(d + i) = v;
        }
    }
    if ((((uintptr_t)d | (uintptr_t)s) & 3u) == 0u) {
        for (; i + 4u <= n; i += 4u) {
            uint32_t v;
            eng_copy(&v, s + i, 4u);
            *(volatile uint32_t *)(d + i) = v;
        }
    }
    for (; i < n; i++)
        d[i] = s[i];
}

static void eng_fill_u32(uint64_t va, uint32_t val, size_t count) {
    volatile uint32_t *p = (volatile uint32_t *)(uintptr_t)va;
    for (size_t i = 0; i < count; i++)
        p[i] = val;
}

static void eng_sfence(void) {
    __asm__ volatile("sfence" ::: "memory");
}

/* Drain CPU WC store buffers and force a non-posted BAR0 PCIe read-back from
 * every GPU's public VRAM slab before any subsequent AQL doorbell write. */
static void eng_flush_vram_writes(const uint64_t *vas, uint32_t ng) {
    eng_sfence();
    uint32_t sink = 0u;
    for (uint32_t g = 0; g < ng; g++) {
        if (vas[g])
            sink ^= *(const volatile uint32_t *)(uintptr_t)vas[g];
    }
    (void)sink;
    __asm__ volatile("lfence" ::: "memory");
}

static void eng_ensure_ds_rope_pos(T4Engine *eng, uint32_t target_end) {
    if (target_end > eng->ds_cos_cap)
        target_end = eng->ds_cos_cap;
    if (target_end <= eng->ds_cos_filled)
        return;
    uint32_t ng = eng->cfg.n_gpus;
    float c_row[32], s_row[32];
    for (uint32_t p = eng->ds_cos_filled; p < target_end; p++) {
        for (uint32_t j = 0; j < 32u; j++) {
            double ang = (double)p * (double)eng->inv_freq[j];
            mm_rope_sincos(ang, &s_row[j], &c_row[j]);
        }
        uint64_t off = (uint64_t)p * 32u * 4u;
        for (uint32_t g = 0; g < ng; g++) {
            eng_copy((void *)(uintptr_t)(eng->ds_cos_tab[g] + off), c_row, 128u);
            eng_copy((void *)(uintptr_t)(eng->ds_sin_tab[g] + off), s_row, 128u);
        }
    }
    eng->ds_cos_filled = target_end;
}
static void *karg_alloc(T4Engine *eng, uint32_t g, uint32_t bytes) {
    uint64_t align_b = (bytes + 63u) & ~63ull;
    uint64_t ring_lim = eng->karg_base[g] + T4_KARG_TRANSIENT_BYTES;
    if (eng->karg_cur[g] + align_b > ring_lim)
        eng->karg_cur[g] = eng->karg_base[g];
    uint64_t va = eng->karg_cur[g];
    eng->karg_cur[g] += align_b;
    eng_zero((void *)(uintptr_t)va, (size_t)align_b);
    return (void *)(uintptr_t)va;
}

static void *ib_karg_alloc(T4Engine *eng, uint32_t g,
                           uint64_t *rec_cur, uint64_t rec_limit, uint32_t bytes) {
    if (!rec_cur)
        return karg_alloc(eng, g, bytes);
    uint64_t align_b = (bytes + 63u) & ~63ull;
    if (*rec_cur + align_b > rec_limit)
        return NULL;
    uint64_t va = *rec_cur;
    *rec_cur += align_b;
    eng_zero((void *)(uintptr_t)va, (size_t)align_b);
    return (void *)(uintptr_t)va;
}

static void *step_karg_alloc(T4Engine *eng, uint32_t g, T4IbGpuRec *rec,
                             uint64_t *rec_cur, uint32_t bytes) {
    return ib_karg_alloc(eng, g, rec ? rec_cur : NULL, rec ? rec->karg_limit : 0ull, bytes);
}

static void *ds_karg_alloc(T4Engine *eng, uint32_t g, T4DsIbGpuRec *rec,
                           uint64_t *rec_cur, uint32_t bytes) {
    return ib_karg_alloc(eng, g, rec ? rec_cur : NULL, rec ? rec->karg_limit : 0ull, bytes);
}

static int t4_ar_shape_index(uint32_t M_pad, uint32_t ar_n_shapes) {
    uint32_t idx;
    if (M_pad == 8u) {
        idx = 0u;
    } else if (M_pad >= 16u && M_pad <= 256u && (M_pad & 15u) == 0u) {
        idx = M_pad >> 4;
    } else if (M_pad > 256u && (M_pad & 63u) == 0u) {
        idx = 16u + ((M_pad - 256u) >> 6);
    } else {
        return -1;
    }
    return (idx < ar_n_shapes) ? (int)idx : -1;
}

static int tap_index_for_layer(const T4EngineConfig *cfg, uint32_t layer) {
    for (int t = 0; t < 5; t++) {
        if (cfg->tap_layers[t] == layer)
            return t;
    }
    return -1;
}

int t4_parse_kernel_desc(uint64_t desc_va, T4KernelDescInfo *out) {
    if (!desc_va || (desc_va & 63ull) != 0 || !out)
        return -1;
    const volatile uint8_t *p = (const volatile uint8_t *)(uintptr_t)desc_va;
    uint32_t lds = 0, priv = 0, ksz = 0, rsrc2 = 0;
    uint64_t entry = 0;
    uint16_t props = 0;
    for (uint32_t i = 0; i < 4u; i++) {
        lds   |= (uint32_t)p[0x00u + i] << (8u * i);
        priv  |= (uint32_t)p[0x04u + i] << (8u * i);
        ksz   |= (uint32_t)p[0x08u + i] << (8u * i);
        rsrc2 |= (uint32_t)p[0x34u + i] << (8u * i);
    }
    for (uint32_t i = 0; i < 8u; i++)
        entry |= (uint64_t)p[0x10u + i] << (8u * i);
    props = (uint16_t)((uint16_t)p[0x38u] | ((uint16_t)p[0x39u] << 8u));

    out->lds_bytes = lds;
    out->priv_bytes = priv;
    out->kernarg_size = ksz;
    out->rsrc2 = rsrc2;
    out->entry_offset = entry;
    out->properties = props;
    out->valid = 0;
    out->_pad = 0;

    if (entry != 256ull)
        return -2;
    if (priv != 0u)
        return -3;
    if (props != 0x0408u)
        return -4;
    if (ksz == 0u || lds > 65536u)
        return -5;
    out->valid = 1;
    return 0;
}

static int validate_packet_info(const T4KernelDescInfo *d, uint64_t ka_va, uint32_t ka_bytes,
                                uint64_t ka_base, uint64_t ka_limit,
                                uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes) {
    if (!d || !d->valid)
        return -30;
    if (!ka_va || (ka_va & 63ull) != 0)
        return -31;
    if (ka_bytes < d->kernarg_size)
        return -32;
    if (ka_base < ka_limit) {
        if (ka_va < ka_base || (uint64_t)ka_bytes > ka_limit - ka_va)
            return -33;
    }
    if (lds_bytes != d->lds_bytes)
        return -34;
    if (block_x < 32u || block_x > 1024u || (block_x & 31u) != 0u)
        return -35;
    if (grid_x < block_x || (grid_x % block_x) != 0u)
        return -36;
    if ((d->rsrc2 & 0x80u) == 0u && grid_x != block_x)
        return -37;
    return 0;
}

int t4_validate_packet_desc(uint64_t desc_va, uint64_t ka_va, uint32_t ka_bytes,
                            uint64_t ka_base, uint64_t ka_limit,
                            uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes) {
    T4KernelDescInfo info;
    if (t4_parse_kernel_desc(desc_va, &info) != 0)
        return -30;
    return validate_packet_info(&info, ka_va, ka_bytes, ka_base, ka_limit,
                                grid_x, block_x, lds_bytes);
}

static int eng_emit(T4Engine *eng, uint32_t g, uint32_t kid,
                    const void *ka_ptr, uint32_t ka_bytes,
                    uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes, int fence_mode) {
    if (g >= eng->cfg.n_gpus || kid >= T4K_COUNT)
        return -30;
    uint64_t desc_va = eng->cfg.kcode_va[g][kid];
    uint64_t ka_va = (uint64_t)(uintptr_t)ka_ptr;
    int rc = validate_packet_info(&eng->kdesc[g][kid], ka_va, ka_bytes,
                                  eng->karg_base[g], eng->karg_limit[g],
                                  grid_x, block_x, lds_bytes);
    if (rc != 0)
        return rc;
    if (fence_mode == ENG_FENCE_SYS)
        eng->ops.enqueue_sys(eng->ops.ctx, g, desc_va, ka_va, grid_x, block_x, lds_bytes);
    else if (fence_mode == ENG_FENCE_AGENT)
        eng->ops.enqueue(eng->ops.ctx, g, desc_va, ka_va, grid_x, block_x, lds_bytes);
    else if (fence_mode == ENG_FENCE_NOBAR && eng->ops.enqueue_nobar)
        eng->ops.enqueue_nobar(eng->ops.ctx, g, desc_va, ka_va, grid_x, block_x, lds_bytes);
    else if (fence_mode == ENG_FENCE_NOBAR_NOREL && eng->ops.enqueue_nobar_norel)
        eng->ops.enqueue_nobar_norel(eng->ops.ctx, g, desc_va, ka_va, grid_x, block_x, lds_bytes);
    else if (fence_mode == ENG_FENCE_NOBAR)
        eng->ops.enqueue(eng->ops.ctx, g, desc_va, ka_va, grid_x, block_x, lds_bytes);
    else
        eng->ops.enqueue_norel(eng->ops.ctx, g, desc_va, ka_va, grid_x, block_x, lds_bytes);
    return 0;
}

int t4_engine_init(T4Engine *eng, const T4EngineConfig *cfg, const T4BackendOps *ops) {
    if (!eng || !cfg || !ops)
        return -1;
    if (cfg->n_gpus == 0 || cfg->n_gpus > T4_MAX_GPUS)
        return -2;
    if (cfg->max_rows == 0 || cfg->max_rows > T4_TOKEN_BUDGET ||
        (cfg->max_rows <= 256u ? ((cfg->max_rows & 15u) != 0u) : ((cfg->max_rows & 63u) != 0u)))
        return -3;

#ifdef MM_TP_EXPERTS
    if (cfg->experts_per_gpu != MM_EXPERTS_PER_GPU || cfg->n_gpus != 4u)
        return -12;
#endif
    eng_zero(eng, sizeof(*eng));
    eng->cfg = *cfg;
    if (eng->cfg.fused_ar_min_rows == 0)
        eng->cfg.fused_ar_min_rows = 32u;
    eng->ops = *ops;

    for (unsigned i = 0; i < 32; ++i)
        eng->inv_freq[i] = mm_rope_frequency(i);

    uint32_t M = cfg->max_rows;
    uint32_t H = cfg->hidden;
    uint32_t ng = cfg->n_gpus;
    uint32_t max_tiles = (M * 4u + cfg->experts_per_gpu * 15u) / 16u + 16u;
    uint32_t aux_slots = cfg->aux_ring_slots ? cfg->aux_ring_slots : 4096u;
    eng->aux_ring_stride_b = aux_slots * 5u * T4_ROW_BYTES;

    /* Host-visible coherent GPU-write-only status buffers + host block-table shadow */
    eng->sh_err_flags = ops->alloc_shared(ops->ctx, 64u);
    eng->sh_timeout_rec = ops->alloc_shared(ops->ctx, 64u);
    if (!eng->sh_err_flags || !eng->sh_timeout_rec)
        return -4;
    uint64_t bt_words = (uint64_t)cfg->max_reqs * cfg->max_pages_req;
    if (bt_words > 0u) {
        uint64_t bt_sh_va = ops->alloc_shared(ops->ctx, bt_words * 4u);
        if (!bt_sh_va)
            return -4;
        eng->bt_shadow = (uint32_t *)(uintptr_t)bt_sh_va;
        for (uint64_t i = 0; i < bt_words; i++)
            eng->bt_shadow[i] = 0xFFFFFFFFu;
    }

    /* Compute 64-byte-aligned per-GPU public VRAM metadata slab layout for all
     * host-written, kernel-read tables (zero GPU kernel reads from host GTT). */
    uint64_t off_tok_ids = 0u;
    uint64_t off_row_meta = eng_align64(off_tok_ids + (uint64_t)M * 4u);
    uint64_t off_score_tiles = eng_align64(off_row_meta + (uint64_t)M * sizeof(T4RowMeta));
    uint64_t off_head_gather = eng_align64(off_score_tiles + (uint64_t)T4_MAX_SCORE_TILES * sizeof(T4ScoreTileDesc));
    uint64_t off_cow_ops = eng_align64(off_head_gather + (uint64_t)M * sizeof(T4HeadGatherEntry));
    uint64_t off_block_table = eng_align64(off_cow_ops + (uint64_t)T4_MAX_COW_OPS * sizeof(T4CowCopyOp));
    uint64_t meta_end = eng_align64(off_block_table + (uint64_t)cfg->max_reqs * cfg->max_pages_req * 4u);
    uint64_t off_ds_pos = 0u, off_ds_ctx_pos = 0u, off_ds_slots = 0u, off_ds_aux_ptrs = 0u;
    uint64_t off_ds_seq_descs[T4_DRAFT_LAYERS] = {0};
    uint64_t off_ds_ring_ktab[T4_DRAFT_LAYERS] = {0};
    uint64_t off_ds_ring_vtab[T4_DRAFT_LAYERS] = {0};
    if (cfg->enable_dspark) {
        off_ds_pos = meta_end;
        off_ds_ctx_pos = eng_align64(off_ds_pos + (uint64_t)M * 4u);
        off_ds_slots = eng_align64(off_ds_ctx_pos + (uint64_t)M * 4u);
        off_ds_aux_ptrs = eng_align64(off_ds_slots + (uint64_t)M * 4u);
        meta_end = eng_align64(off_ds_aux_ptrs + (uint64_t)M * 8u);
        for (uint32_t dl = 0; dl < T4_DRAFT_LAYERS; dl++) {
            off_ds_seq_descs[dl] = meta_end;
            meta_end = eng_align64(meta_end + (uint64_t)cfg->max_reqs * sizeof(T4DsparkSeqDesc));
            off_ds_ring_ktab[dl] = meta_end;
            meta_end = eng_align64(meta_end + (uint64_t)cfg->max_reqs * 8u);
            off_ds_ring_vtab[dl] = meta_end;
            meta_end = eng_align64(meta_end + (uint64_t)cfg->max_reqs * 8u);
        }
    }
    if (meta_end < 64u)
        meta_end = 64u;
    eng->vram_meta_bytes = meta_end;

    uint32_t ar_n_shapes = (M <= 256u) ? (1u + (M / 16u)) : (1u + 16u + ((M - 256u) / 64u));
    if (ar_n_shapes <= 1u || ar_n_shapes > T4_AR_MAX_SHAPES)
        return -3;
    eng->ar_n_shapes = ar_n_shapes;
    uint64_t ar_inbox_sz = 0u;
    for (uint32_t s = 0u; s < ar_n_shapes; s++) {
        uint64_t m_s = (s == 0u) ? 8ull :
                       ((s <= 16u) ? ((uint64_t)s * 16ull) : (256ull + (uint64_t)(s - 16u) * 64ull));
        eng->ar_shape_off[s] = ar_inbox_sz;
        ar_inbox_sz += 3ull * 4ull * m_s * H * 4u;
    }
    eng->ar_inbox_bytes = ar_inbox_sz;
    uint64_t ar_sink_sz = 3ull * 4ull * (uint64_t)M * H * 4u;

    uint32_t ds_ar_n_shapes = 0u;
    uint64_t ds_ar_inbox_sz = 0u;
    if (cfg->enable_dspark) {
        ds_ar_n_shapes = cfg->max_reqs;
        uint32_t ds_row_cap = M / T4_DRAFT_K;
        if (ds_ar_n_shapes > ds_row_cap)
            ds_ar_n_shapes = ds_row_cap;
        if (ds_ar_n_shapes > T4_DS_AR_MAX_SHAPES)
            ds_ar_n_shapes = T4_DS_AR_MAX_SHAPES;
        eng->ds_ar_n_shapes = ds_ar_n_shapes;
        for (uint32_t d = 0u; d < ds_ar_n_shapes; d++) {
            uint64_t m_d = (uint64_t)(d + 1u) * T4_DRAFT_K;
            eng->ds_ar_shape_off[d] = ds_ar_inbox_sz;
            ds_ar_inbox_sz += 3ull * 4ull * m_d * H * 4u;
        }
        if (ds_ar_inbox_sz == 0u)
            ds_ar_inbox_sz = 4096u;
        eng->ds_ar_inbox_bytes = ds_ar_inbox_sz;
    }
    uint64_t part_sz = (uint64_t)M * 64u * cfg->q_per_gpu * 528u;
    uint64_t moe_gu_sz = (uint64_t)M * 4u * MM_EXPERT_INTER_GPU * 2u;
    uint64_t moe_dn_sz = (uint64_t)M * 4u * T4_ROW_BYTES;
    uint64_t lm_logits_sz = (uint64_t)M * cfg->vocab_local * 4u;

    for (uint32_t g = 0; g < ng; g++) {
        eng->vram_meta[g] = ops->alloc_vram(ops->ctx, g, meta_end, T4_KFD_VRAM_PUBLIC);
        if (!eng->vram_meta[g])
            return -4;
        eng_fill_u32(eng->vram_meta[g], 0u, (size_t)(meta_end / 4u));
        eng->vram_tok_ids[g] = eng->vram_meta[g] + off_tok_ids;
        eng->vram_row_meta[g] = eng->vram_meta[g] + off_row_meta;
        eng->vram_score_tiles[g] = eng->vram_meta[g] + off_score_tiles;
        eng->vram_head_gather[g] = eng->vram_meta[g] + off_head_gather;
        eng->vram_cow_ops[g] = eng->vram_meta[g] + off_cow_ops;
        eng->vram_block_table[g] = eng->vram_meta[g] + off_block_table;
        if (cfg->enable_dspark) {
            eng->vram_ds_pos[g] = eng->vram_meta[g] + off_ds_pos;
            eng->vram_ds_ctx_pos[g] = eng->vram_meta[g] + off_ds_ctx_pos;
            eng->vram_ds_slots[g] = eng->vram_meta[g] + off_ds_slots;
            eng->vram_ds_aux_ptrs[g] = eng->vram_meta[g] + off_ds_aux_ptrs;
            for (uint32_t dl = 0; dl < T4_DRAFT_LAYERS; dl++) {
                eng->vram_ds_seq_descs[g][dl] = eng->vram_meta[g] + off_ds_seq_descs[dl];
                eng->vram_ds_ring_ktab[g][dl] = eng->vram_meta[g] + off_ds_ring_ktab[dl];
                eng->vram_ds_ring_vtab[g][dl] = eng->vram_meta[g] + off_ds_ring_vtab[dl];
            }
        }
        eng->hidden[g] = ops->alloc_vram(ops->ctx, g, (uint64_t)M * T4_RES_BYTES, T4_KFD_VRAM_PUBLIC);
        eng->normed[g] = ops->alloc_vram(ops->ctx, g, (uint64_t)M * T4_ROW_BYTES, T4_KFD_VRAM_PUBLIC);
        eng->q_buf[g] = ops->alloc_vram(ops->ctx, g, (uint64_t)M * T4_ROW_BYTES, T4_KFD_VRAM_PUBLIC);
        eng->k_buf[g] = ops->alloc_vram(ops->ctx, g, (uint64_t)M * T4_ROW_BYTES, T4_KFD_VRAM_PUBLIC);
        eng->v_buf[g] = ops->alloc_vram(ops->ctx, g, (uint64_t)M * T4_ROW_BYTES, T4_KFD_VRAM_PUBLIC);
        eng->iq_buf[g] = ops->alloc_vram(ops->ctx, g, (uint64_t)M * T4_ROW_BYTES, T4_KFD_VRAM_PUBLIC);
        eng->ik_buf[g] = ops->alloc_vram(ops->ctx, g, (uint64_t)M * T4_ROW_BYTES, T4_KFD_VRAM_PUBLIC);
        eng->attn_out[g] = ops->alloc_vram(ops->ctx, g, (uint64_t)M * T4_ROW_BYTES, T4_KFD_VRAM_PUBLIC);
        eng->p_attn[g] = ops->alloc_vram(ops->ctx, g, (uint64_t)M * T4_ROW_BYTES, T4_KFD_VRAM_PUBLIC);
        eng->p_ffn[g] = ops->alloc_vram(ops->ctx, g, (uint64_t)M * T4_ROW_BYTES, T4_KFD_VRAM_PUBLIC);
        eng->act_buf[g] = ops->alloc_vram(ops->ctx, g, (uint64_t)M * T4_ROW_BYTES, T4_KFD_VRAM_PUBLIC);
        eng->scores[g] = ops->alloc_vram(ops->ctx, g, (uint64_t)M * T4_SCORE_STRIDE_BYTES, T4_KFD_VRAM_PUBLIC);
        eng->topk_blocks[g] = ops->alloc_vram(ops->ctx, g, (uint64_t)M * 64u, T4_KFD_VRAM_PUBLIC);
        eng->partials[g] = ops->alloc_vram(ops->ctx, g, part_sz, T4_KFD_VRAM_PUBLIC);
        eng->router_logits[g] = ops->alloc_vram(ops->ctx, g, (uint64_t)M * 128u * 4u, T4_KFD_VRAM_PUBLIC);
        eng->route_ids[g] = ops->alloc_vram(ops->ctx, g, (uint64_t)M * 64u, T4_KFD_VRAM_PUBLIC);
        eng->route_w[g] = ops->alloc_vram(ops->ctx, g, (uint64_t)M * 64u, T4_KFD_VRAM_PUBLIC);
        uint64_t moe_plan_sz = 0x6000u + (uint64_t)M * 16u;
        if (moe_plan_sz < 0x6000u + (uint64_t)max_tiles * 64u)
            moe_plan_sz = 0x6000u + (uint64_t)max_tiles * 64u;
        eng->moe_plan[g] = ops->alloc_vram(ops->ctx, g, moe_plan_sz, T4_KFD_VRAM_PUBLIC);
        eng->moe_gu[g] = ops->alloc_vram(ops->ctx, g, moe_gu_sz, T4_KFD_VRAM_PUBLIC);
        eng->moe_dn[g] = ops->alloc_vram(ops->ctx, g, moe_dn_sz, T4_KFD_VRAM_PUBLIC);
        eng->lm_logits[g] = ops->alloc_vram(ops->ctx, g, lm_logits_sz, T4_KFD_VRAM_PUBLIC);
        eng->ar_inbox[g] = ops->alloc_vram_p2p(ops->ctx, g, ar_inbox_sz);
        eng->karg_base[g] = ops->alloc_vram(ops->ctx, g, T4_KARG_RING_BYTES, T4_KFD_VRAM_PUBLIC);
        eng->karg_cur[g] = eng->karg_base[g];
        eng->karg_limit[g] = eng->karg_base[g] + T4_KARG_RING_BYTES;
        eng->sh_argmax_val[g] = ops->alloc_shared(ops->ctx, (uint64_t)M * 4u);
        eng->sh_argmax_idx[g] = ops->alloc_shared(ops->ctx, (uint64_t)M * 4u);

        if (!eng->hidden[g] || !eng->normed[g] || !eng->q_buf[g] || !eng->k_buf[g] ||
            !eng->v_buf[g] || !eng->iq_buf[g] || !eng->ik_buf[g] || !eng->attn_out[g] ||
            !eng->p_attn[g] || !eng->p_ffn[g] || !eng->act_buf[g] || !eng->scores[g] ||
            !eng->topk_blocks[g] || !eng->partials[g] || !eng->router_logits[g] ||
            !eng->route_ids[g] || !eng->route_w[g] || !eng->moe_plan[g] || !eng->moe_gu[g] ||
            !eng->moe_dn[g] || !eng->lm_logits[g] || !eng->ar_inbox[g] || !eng->karg_base[g] ||
            !eng->sh_argmax_val[g] || !eng->sh_argmax_idx[g])
            return -5;

        if (ng == 1) {
            /* Single-GPU mode: pre-fill peer slots 1..3 in slot 0 with +0.0f so
             * k_lamport_ar_8gpu_res_t4 executes verbatim without remote peers. */
            eng->ar_sink[g] = ops->alloc_vram_p2p(ops->ctx, g, ar_sink_sz);
            if (!eng->ar_sink[g])
                return -6;
            eng_fill_u32(eng->ar_inbox[g], 0x00000000u, (size_t)(ar_inbox_sz / 4u));
        } else {
            eng_fill_u32(eng->ar_inbox[g], T4_LAMPORT_SENT, (size_t)(ar_inbox_sz / 4u));
        }

        if (cfg->enable_dspark) {
            uint64_t aux_sz = (uint64_t)cfg->max_reqs * eng->aux_ring_stride_b;
            eng->aux_rings[g] = ops->alloc_vram(ops->ctx, g, aux_sz, T4_KFD_VRAM_PUBLIC);
            if (!eng->aux_rings[g])
                return -7;

            uint32_t d_slots = cfg->draft_ring_slots ? cfg->draft_ring_slots : T4_DRAFT_WINDOW;
            uint32_t n_leases = cfg->n_draft_leases ? cfg->n_draft_leases : cfg->max_reqs;
            uint32_t cos_max = cfg->draft_cos_max_pos ? cfg->draft_cos_max_pos : 4096u;
            eng->ds_cos_cap = cos_max;
            eng->ds_ring_layer_stride_b = (uint64_t)d_slots * cfg->kv_per_gpu * T4_HEAD_DIM * 2u;
            eng->ds_ring_lease_stride_b = (uint64_t)T4_DRAFT_LAYERS * eng->ds_ring_layer_stride_b;
            uint64_t total_ring_b = (uint64_t)n_leases * eng->ds_ring_lease_stride_b;
            eng->ds_ring_k[g] = ops->alloc_vram(ops->ctx, g, total_ring_b, T4_KFD_VRAM_PUBLIC);
            eng->ds_ring_v[g] = ops->alloc_vram(ops->ctx, g, total_ring_b, T4_KFD_VRAM_PUBLIC);
            eng->ds_ctx_fc[g] = ops->alloc_vram(ops->ctx, g, (uint64_t)M * T4_RES_BYTES, T4_KFD_VRAM_PUBLIC);
            eng->ds_ctx_norm[g] = ops->alloc_vram(ops->ctx, g, (uint64_t)M * T4_ROW_BYTES, T4_KFD_VRAM_PUBLIC);
            eng->ds_ctx_k[g] = ops->alloc_vram(ops->ctx, g, (uint64_t)M * cfg->kv_per_gpu * T4_HEAD_DIM * 2u, T4_KFD_VRAM_PUBLIC);
            eng->ds_ctx_v[g] = ops->alloc_vram(ops->ctx, g, (uint64_t)M * cfg->kv_per_gpu * T4_HEAD_DIM * 2u, T4_KFD_VRAM_PUBLIC);
            uint32_t ds_part_rows = ds_ar_n_shapes ? (ds_ar_n_shapes * T4_DRAFT_K) : M;
            if (ds_part_rows > M)
                ds_part_rows = M;
            eng->ds_attn_parts[g] = ops->alloc_vram(ops->ctx, g,
                                                    (uint64_t)ds_part_rows * cfg->q_per_gpu * MM_DS_ATTN_SPLITS * 528u,
                                                    T4_KFD_VRAM_PUBLIC);
            eng->ds_cos_tab[g] = ops->alloc_vram(ops->ctx, g, (uint64_t)cos_max * 32u * 4u, T4_KFD_VRAM_PUBLIC);
            eng->ds_sin_tab[g] = ops->alloc_vram(ops->ctx, g, (uint64_t)cos_max * 32u * 4u, T4_KFD_VRAM_PUBLIC);
            eng->ds_ar_inbox[g] = ops->alloc_vram_p2p(ops->ctx, g, ds_ar_inbox_sz);
            eng->ds_mk_inbox[g] = ops->alloc_vram_p2p(ops->ctx, g, MM_T4_MK_INBOX_BYTES);
            eng->ds_mk_wgsync[g] = ops->alloc_vram(ops->ctx, g, MM_T4_MK_WGSYNC_BYTES, T4_KFD_VRAM_PUBLIC);
            eng->ds_conf_b_f32[g] = ops->alloc_vram(ops->ctx, g, 64u, T4_KFD_VRAM_PUBLIC);
            if (!eng->ds_ring_k[g] || !eng->ds_ring_v[g] || !eng->ds_ctx_fc[g] ||
                !eng->ds_ctx_norm[g] || !eng->ds_ctx_k[g] || !eng->ds_ctx_v[g] ||
                !eng->ds_attn_parts[g] || !eng->ds_cos_tab[g] || !eng->ds_sin_tab[g] ||
                !eng->ds_ar_inbox[g] || !eng->ds_mk_inbox[g] || !eng->ds_mk_wgsync[g] ||
                !eng->ds_conf_b_f32[g])
                return -8;
            eng_fill_u32(eng->ds_ar_inbox[g], (ng == 1u) ? 0x00000000u : T4_LAMPORT_SENT,
                         (size_t)(ds_ar_inbox_sz / 4u));
            eng_fill_u32(eng->ds_mk_inbox[g], T4_LAMPORT_SENT, MM_T4_MK_INBOX_BYTES / 4u);
            eng_fill_u32(eng->ds_mk_wgsync[g], T4_LAMPORT_SENT, MM_T4_MK_WGSYNC_BYTES / 4u);

            /* Widen 1-element BF16 confidence bias into dedicated FP32 VRAM buffer. */
            uint16_t bf_cb = 0u;
            if (cfg->ds_conf_b_bf16[g])
                bf_cb = *(const volatile uint16_t *)(uintptr_t)cfg->ds_conf_b_bf16[g];
            *(volatile uint32_t *)(uintptr_t)eng->ds_conf_b_f32[g] = mm_bf16_to_f32_bits(bf_cb);
        }
    }

    if (cfg->enable_dspark) {
        eng->ds_out_rank_stride_b = ((uint64_t)cfg->max_reqs * T4_DRAFT_K * 4u + 63u) & ~63ull;
        eng->sh_ds_out_toks = ops->alloc_shared(ops->ctx, (uint64_t)ng * eng->ds_out_rank_stride_b);
        eng->sh_ds_out_conf = ops->alloc_shared(ops->ctx, (uint64_t)ng * eng->ds_out_rank_stride_b);
        eng->sh_ds_mk_to = ops->alloc_shared(ops->ctx, 64u);
        if (!eng->sh_ds_out_toks || !eng->sh_ds_out_conf || !eng->sh_ds_mk_to)
            return -10;
        /* Pre-populate initial 4096 RoPE rows; higher positions are extended lazily on demand. */
        eng_ensure_ds_rope_pos(eng, 4096u);
    }

    /* Parse and cache every populated 64-byte HSA kernel descriptor for dispatch validation,
     * and confirm packed expert kernels carry the selected in-memory layout tag. */
    for (uint32_t g = 0; g < ng; g++) {
        for (uint32_t k = 0; k < T4K_COUNT; k++) {
            uint64_t dva = cfg->kcode_va[g][k];
            if (!dva)
                continue;
            if (t4_parse_kernel_desc(dva, &eng->kdesc[g][k]) != 0)
                return -11;
            if (k == T4K_MOE_W4A16_GU || k == T4K_MOE_W4A16_DN ||
                k == T4K_MOE_W4A16_GU8 || k == T4K_MOE_W4A16_DN8) {
                uint32_t tag = *(const volatile uint32_t *)(uintptr_t)(dva + T4_EXPERT_TAG_OFF);
                if (tag != T4_EXPERT_LAYOUT)
                    return -12;
            }
        }
    }

    /* Optional fixed-M_pad forward (8 LRU slots) and per-n_seqs draft (4 LRU slots) AQL
     * command replay caches. Permanent kernarg slabs live in the upper 2176 KiB of
     * karg_base[g], disjoint from the 1920 KiB transient ring. */
    if (ops->ib_alloc && ops->ib_begin && ops->ib_end && ops->enqueue_ib) {
        uint64_t ic_va = ops->alloc_shared(ops->ctx, sizeof(T4IbCache));
        if (!ic_va)
            return -4;
        T4IbCache *cache = (T4IbCache *)(uintptr_t)ic_va;
        eng_zero(cache, sizeof(*cache));
        for (uint32_t si = 0; si < T4_IB_CACHE_SLOTS; si++) {
            for (uint32_t g = 0; g < ng; g++) {
                uint64_t ib_va = ops->ib_alloc(ops->ctx, g, T4_IB_MAX_BYTES);
                if (!ib_va)
                    return -5;
                cache->slots[si].gpu[g].ib_va = ib_va;
                cache->slots[si].gpu[g].karg_base =
                    eng->karg_base[g] + T4_KARG_TRANSIENT_BYTES + (uint64_t)si * T4_IB_KARG_BYTES;
                cache->slots[si].gpu[g].karg_limit =
                    cache->slots[si].gpu[g].karg_base + T4_IB_KARG_BYTES;
            }
        }
        eng->ib_cache = cache;

        if (cfg->enable_dspark) {
            uint64_t dic_va = ops->alloc_shared(ops->ctx, sizeof(T4DsIbCache));
            if (!dic_va)
                return -4;
            T4DsIbCache *dcache = (T4DsIbCache *)(uintptr_t)dic_va;
            eng_zero(dcache, sizeof(*dcache));
            uint64_t ds_ka_off =
                T4_KARG_TRANSIENT_BYTES + (uint64_t)T4_IB_CACHE_SLOTS * T4_IB_KARG_BYTES;
            for (uint32_t si = 0; si < T4_DS_IB_CACHE_SLOTS; si++) {
                for (uint32_t g = 0; g < ng; g++) {
                    uint64_t ib_va = ops->ib_alloc(ops->ctx, g, T4_DS_IB_MAX_BYTES);
                    if (!ib_va)
                        return -5;
                    dcache->slots[si].gpu[g].ib_va = ib_va;
                    dcache->slots[si].gpu[g].karg_base =
                        eng->karg_base[g] + ds_ka_off + (uint64_t)si * T4_DS_IB_KARG_BYTES;
                    dcache->slots[si].gpu[g].karg_limit =
                        dcache->slots[si].gpu[g].karg_base + T4_DS_IB_KARG_BYTES;
                }
            }
            eng->ds_ib_cache = dcache;
        }
    }

    eng_flush_vram_writes(eng->vram_meta, ng);
    eng_flush_vram_writes(eng->ar_inbox, ng);
    if (cfg->enable_dspark)
        eng_flush_vram_writes(eng->ds_ar_inbox, ng);
    eng->initialized = 1;
    return 0;
}

static int step_emit(T4Engine *eng, uint32_t g, uint32_t kid,
                     const void *ka_ptr, uint32_t ka_bytes,
                     uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes,
                     int fence_mode, uint32_t *pkt_idx) {
    int rc = eng_emit(eng, g, kid, ka_ptr, ka_bytes, grid_x, block_x, lds_bytes, fence_mode);
    if (rc == 0 && pkt_idx)
        (*pkt_idx)++;
    return rc;
}

static int emit_lamport_ar_with_inbox(T4Engine *eng, uint32_t g, uint32_t M_pad,
                                      const uint64_t *inboxes,
                                      uint64_t out_f32, uint64_t res_f32, uint64_t in_local,
                                      uint64_t norm_out, uint64_t norm_w,
                                      uint64_t moe_down, uint64_t moe_plan, uint64_t moe_w,
                                      uint32_t call_idx, int use_moe8,
                                      uint64_t *rec_cur, uint64_t rec_limit,
                                      uint32_t **out_ar_cur, uint32_t **out_ar_clr,
                                      uint32_t *pkt_idx) {
    uint32_t ng = eng->cfg.n_gpus;
    uint32_t H = eng->cfg.hidden;
    uint32_t msg_bytes = H * M_pad * 4u;
    uint32_t cur_sb = (ng == 1u) ? 0u : ((call_idx % 3u) * 4u * msg_bytes);
    uint32_t clr_sb = (ng == 1u) ? (4u * msg_bytes) : (((call_idx + 2u) % 3u) * 4u * msg_bytes);
    int rc;

    /* Use multi-WG (24 WGs/row) original reduction for small M_pad (< fused_ar_min_rows)
     * so small decode/verify batches saturate all CUs; use 1-WG/row fused reduction at >= threshold. */
    if (M_pad < eng->cfg.fused_ar_min_rows && eng->cfg.kcode_va[g][T4K_LAMPORT_AR_UNFUSED]) {
        if (moe_plan) {
            T4KaMoeFold *ka_f = (T4KaMoeFold *)ib_karg_alloc(eng, g, rec_cur, rec_limit, sizeof(T4KaMoeFold));
            if (!ka_f)
                return -39;
            ka_f->shared_inout = in_local;
            ka_f->moe_down = moe_down;
            ka_f->moe_plan = moe_plan;
            ka_f->moe_w = moe_w;
            uint32_t fold_kid = use_moe8 ? T4K_MOE_FOLD8 : T4K_MOE_FOLD;
            uint32_t fold_rows = use_moe8 ? 8u : M_pad;
            rc = step_emit(eng, g, fold_kid, ka_f, sizeof(*ka_f),
                           fold_rows * 12u * 128u, 128u, 0u, 0, pkt_idx);
            if (rc != 0)
                return rc;
        }
        T4KaLamportArUnfused *ka_u =
            (T4KaLamportArUnfused *)ib_karg_alloc(eng, g, rec_cur, rec_limit, sizeof(T4KaLamportArUnfused));
        if (!ka_u)
            return -39;
        ka_u->out_f32 = out_f32;
        ka_u->res_f32 = res_f32;
        ka_u->in_local = in_local;
        if (ng == 1u) {
            ka_u->inbox[0] = inboxes[0];
            ka_u->inbox[1] = eng->ar_sink[0];
            ka_u->inbox[2] = eng->ar_sink[0];
            ka_u->inbox[3] = eng->ar_sink[0];
        } else {
            for (uint32_t r = 0; r < ng; r++)
                ka_u->inbox[r] = inboxes[r];
        }
        ka_u->N = H * M_pad;
        ka_u->my_rank = g;
        ka_u->cur_slot_bytes = cur_sb;
        ka_u->clr_slot_bytes = clr_sb;
        ka_u->timeout_rec = eng->sh_timeout_rec + (uint64_t)g * 16u;
        if (out_ar_cur && out_ar_clr) {
            *out_ar_cur = (uint32_t *)((uintptr_t)ka_u + offsetof(T4KaLamportArUnfused, cur_slot_bytes));
            *out_ar_clr = (uint32_t *)((uintptr_t)ka_u + offsetof(T4KaLamportArUnfused, clr_slot_bytes));
        }
        rc = step_emit(eng, g, T4K_LAMPORT_AR_UNFUSED, ka_u, sizeof(*ka_u),
                       ((H * M_pad) / 256u) * 64u, 64u, 0u, 0, pkt_idx);
        if (rc != 0)
            return rc;
        if (norm_out) {
            T4KaRmsNorm *ka_n = (T4KaRmsNorm *)ib_karg_alloc(eng, g, rec_cur, rec_limit, sizeof(T4KaRmsNorm));
            if (!ka_n)
                return -39;
            ka_n->y_out = norm_out;
            ka_n->x_in = out_f32;
            ka_n->w_bf16 = norm_w;
            ka_n->dim = H;
            ka_n->eps = T4_RMS_EPS_U32;
            ka_n->M_pad = M_pad;
            rc = step_emit(eng, g, T4K_RMSNORM, ka_n, sizeof(*ka_n), M_pad * 256u, 256u, 32u, 0, pkt_idx);
            if (rc != 0)
                return rc;
        }
        return 0;
    }

    T4KaLamportAr *ka = (T4KaLamportAr *)ib_karg_alloc(eng, g, rec_cur, rec_limit, sizeof(T4KaLamportAr));
    if (!ka)
        return -39;
    ka->out_f32 = out_f32;
    ka->res_f32 = res_f32;
    ka->in_local = in_local;
    if (ng == 1u) {
        ka->inbox[0] = inboxes[0];
        ka->inbox[1] = eng->ar_sink[0];
        ka->inbox[2] = eng->ar_sink[0];
        ka->inbox[3] = eng->ar_sink[0];
    } else {
        for (uint32_t r = 0; r < ng; r++)
            ka->inbox[r] = inboxes[r];
    }
    ka->N = H;
    ka->my_rank = g;
    ka->cur_slot_bytes = cur_sb;
    ka->clr_slot_bytes = clr_sb;
    ka->timeout_rec = eng->sh_timeout_rec + (uint64_t)g * 16u;
    ka->norm_out = norm_out;
    ka->norm_w = norm_w;
    ka->moe_down = moe_down;
    ka->moe_plan = moe_plan;
    ka->moe_w = moe_w;
    ka->norm_eps = T4_RMS_EPS_U32;
    ka->pair_limit = moe_plan ? 4096u : 0u;
    ka->plan_off = moe_plan ? MM_MOE_PLAN_OFFSET : 0u;
    ka->M_pad = M_pad;
    if (out_ar_cur && out_ar_clr) {
        *out_ar_cur = (uint32_t *)((uintptr_t)ka + offsetof(T4KaLamportAr, cur_slot_bytes));
        *out_ar_clr = (uint32_t *)((uintptr_t)ka + offsetof(T4KaLamportAr, clr_slot_bytes));
    }

    return step_emit(eng, g, T4K_LAMPORT_AR, ka, sizeof(*ka), M_pad * 256u, 256u, 32u, 0, pkt_idx);
}

static int emit_lamport_ar(T4Engine *eng, uint32_t g, uint32_t M_pad,
                           uint64_t out_f32, uint64_t res_f32, uint64_t in_local,
                           uint64_t norm_out, uint64_t norm_w,
                           uint64_t moe_down, uint64_t moe_plan, uint64_t moe_w,
                           uint32_t call_idx, int use_moe8,
                           T4IbGpuRec *rec, uint64_t *rec_cur, uint32_t *pkt_idx) {
    int shape_i = t4_ar_shape_index(M_pad, eng->ar_n_shapes);
    if (shape_i < 0)
        return -2;
    uint32_t shape = (uint32_t)shape_i;
    uint64_t shape_inboxes[T4_MAX_GPUS];
    uint64_t off = eng->ar_shape_off[shape];
    for (uint32_t r = 0u; r < eng->cfg.n_gpus; r++)
        shape_inboxes[r] = eng->ar_inbox[r] + off;
    uint32_t **ar_cur_p = NULL;
    uint32_t **ar_clr_p = NULL;
    if (rec) {
        if (rec->n_ar >= 2u * T4_MAX_LAYERS)
            return -39;
        ar_cur_p = &rec->ar_cur[rec->n_ar];
        ar_clr_p = &rec->ar_clr[rec->n_ar];
    }
    int rc = emit_lamport_ar_with_inbox(eng, g, M_pad, shape_inboxes,
                                        out_f32, res_f32, in_local,
                                        norm_out, norm_w, moe_down, moe_plan, moe_w, call_idx,
                                        use_moe8, rec ? rec_cur : NULL,
                                        rec ? rec->karg_limit : 0ull,
                                        ar_cur_p, ar_clr_p, pkt_idx);
    if (rc == 0 && rec)
        rec->n_ar++;
    return rc;
}

void t4_engine_set_phase_logger(T4Engine *eng,
                                void (*fn)(void *ctx, const char *phase, uint32_t a, uint32_t b, int rc),
                                void *ctx) {
    if (!eng)
        return;
    eng->phase_log = fn;
    eng->phase_log_ctx = ctx;
}

static void eng_log_phase(const T4Engine *eng, const char *phase, uint32_t a, uint32_t b, int rc) {
    if (eng && eng->phase_log)
        eng->phase_log(eng->phase_log_ctx, phase, a, b, rc);
}

static int t4_step_use_moe8(const T4Engine *eng, const T4StepPlan *plan) {
#ifdef MM_TP_EXPERTS
    if (plan->m_valid != 8u || plan->m_pad != 8u)
        return 0;
    if (plan->m_pad >= eng->cfg.fused_ar_min_rows)
        return 0;
    for (uint32_t r = 0; r < 8u; r++) {
        if (plan->row_meta[r].seq_slot == T4_INVALID_SLOT)
            return 0;
    }
    for (uint32_t g = 0; g < eng->cfg.n_gpus; g++) {
        if (!eng->cfg.kcode_va[g][T4K_LAMPORT_AR_UNFUSED] ||
            !eng->cfg.kcode_va[g][T4K_MOE_GROUP8] ||
            !eng->cfg.kcode_va[g][T4K_MOE_W4A16_GU8] ||
            !eng->cfg.kcode_va[g][T4K_MOE_W4A16_DN8] ||
            !eng->cfg.kcode_va[g][T4K_MOE_FOLD8])
            return 0;
    }
    return 1;
#else
    (void)eng;
    (void)plan;
    return 0;
#endif
}

static int t4_emit_step_gpu(T4Engine *eng, const T4StepPlan *plan, uint32_t g,
                            uint32_t step_ar_base, int use_moe8,
                            T4IbGpuRec *rec, uint32_t *out_pkts) {
    const T4EngineConfig *cfg = &eng->cfg;
    uint32_t M_pad = plan->m_pad;
    uint32_t n_m_tiles = (M_pad + 15u) >> 4;
    uint32_t H = cfg->hidden;
    uint32_t q_dim = cfg->q_per_gpu * T4_HEAD_DIM;
    uint32_t kv_dim = cfg->kv_per_gpu * T4_HEAD_DIM;
    uint32_t total_qkv_cols = q_dim + 2u * kv_dim + 2u * T4_HEAD_DIM;
    uint32_t max_moe_tiles = (M_pad * 4u + cfg->experts_per_gpu * 15u) / 16u;
#ifdef MM_TP_EXPERTS
    /* A tile contains at least one of four routes per row. Bound by the
     * padded shape so dispatches can be reused for any valid row count. */
    if (max_moe_tiles > M_pad * 4u)
        max_moe_tiles = M_pad * 4u;
#endif
    if (max_moe_tiles == 0)
        max_moe_tiles = 1;
    uint32_t gemm_lin_kid = (M_pad == 8u && cfg->kcode_va[g][T4K_GEMM_LIN8])
                                ? T4K_GEMM_LIN8
                                : T4K_GEMM_LIN;
    /* The eight-row and unpacked paths use one weight panel per group. */
    uint32_t linear_cols = 16u, linear_lds = 8192u;
#ifdef MM_CHUNK_PREFILL
    if (gemm_lin_kid == T4K_GEMM_LIN) {
        linear_cols = 32u;
        linear_lds = 16384u;
    }
#endif
    uint32_t gemm_gate_kid = (M_pad == 8u && H == 6144u && cfg->kcode_va[g][T4K_GEMM_GATE8])
                                 ? T4K_GEMM_GATE8
                                 : T4K_GEMM_GATE;

    uint32_t local_ar_idx = step_ar_base;
    uint32_t pkt_idx = 0u;
    uint32_t *pkt_ptr = rec ? &pkt_idx : NULL;
    uint64_t rec_cur = rec ? rec->karg_base : 0ull;
    uint64_t *rec_cur_ptr = rec ? &rec_cur : NULL;
    int first_pkt = 1;
    int rc;

    /* 0. Partial-page CoW KV/IK copy before any layer writes into forked pages */
    if (plan->n_cow_ops > 0 && cfg->kv_k_pool[g] && cfg->kv_v_pool[g] && cfg->kv_ik_pool[g]) {
        T4KaCowCopy *ka = (T4KaCowCopy *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaCowCopy));
        if (!ka)
            return -39;
        ka->k_base = cfg->kv_k_pool[g];
        ka->v_base = cfg->kv_v_pool[g];
        ka->ik_base = cfg->kv_ik_pool[g];
        ka->cow_ops = eng->vram_cow_ops[g];
        ka->layer_stride_b = cfg->kv_layer_stride_b;
        ka->n_ops = plan->n_cow_ops;
        ka->n_layers = cfg->n_layers;
        rc = step_emit(eng, g, T4K_KV_COW_COPY, ka, sizeof(*ka),
                       plan->n_cow_ops * cfg->n_layers * 32u, 32u, 0u,
                       first_pkt ? ENG_FENCE_SYS : ENG_FENCE_NOREL, pkt_ptr);
        if (rc != 0)
            return rc;
        first_pkt = 0;
    }

    /* 1. Token embedding lookup [M_pad, H] FP32 */
    {
        T4KaEmbed *ka = (T4KaEmbed *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaEmbed));
        if (!ka)
            return -39;
        ka->out_f32 = eng->hidden[g];
        ka->embed_bf16 = cfg->embed_vram[g];
        ka->tok_ids_ptr = eng->vram_tok_ids[g];
        ka->M_pad = M_pad;
        ka->dim = H;
        rc = step_emit(eng, g, T4K_EMBED, ka, sizeof(*ka), M_pad * (H / 256u) * 64u, 64u, 0u,
                       first_pkt ? ENG_FENCE_SYS : ENG_FENCE_NOREL, pkt_ptr);
        if (rc != 0)
            return rc;
        first_pkt = 0;
    }

    /* 2. Initial input GemmaRMSNorm for layer 0 */
    const T4LayerPtrs *l0 = eng->ops.get_layer(eng->ops.ctx, g, 0);
    if (!l0)
        return -10;
    {
        T4KaRmsNorm *ka = (T4KaRmsNorm *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaRmsNorm));
        if (!ka)
            return -39;
        ka->y_out = eng->normed[g];
        ka->x_in = eng->hidden[g];
        ka->w_bf16 = l0->input_layernorm;
        ka->dim = H;
        ka->eps = T4_RMS_EPS_U32;
        ka->M_pad = M_pad;
        rc = step_emit(eng, g, T4K_RMSNORM, ka, sizeof(*ka), M_pad * 256u, 256u, 32u, 0, pkt_ptr);
        if (rc != 0)
            return rc;
    }

    /* 3. Layer loop (0 .. n_layers - 1) */
    for (uint32_t l = 0; l < cfg->n_layers; l++) {
        const T4LayerPtrs *lp = eng->ops.get_layer(eng->ops.ctx, g, l);
        const T4LayerPtrs *next_lp = (l + 1u < cfg->n_layers)
                                         ? eng->ops.get_layer(eng->ops.ctx, g, l + 1u)
                                         : NULL;
        if (!lp)
            return -11;

        /* 3a. Grouped Q/K/V/IQ/IK MXFP8 projection */
        {
            T4KaMxfp8GroupedQkv *ka =
                (T4KaMxfp8GroupedQkv *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaMxfp8GroupedQkv));
            if (!ka)
                return -39;
            ka->q.out = eng->q_buf[g];
            ka->q.w = lp->q_proj_w;
            ka->q.s = lp->q_proj_s;
            ka->q.x = eng->normed[g];
            ka->q.N = q_dim;
            ka->q.K = H;
            ka->q.M_pad = M_pad;
            ka->extra[0].out = eng->k_buf[g]; ka->extra[0].w = lp->k_proj_w; ka->extra[0].s = lp->k_proj_s; ka->extra[0].N = kv_dim;
            ka->extra[1].out = eng->v_buf[g]; ka->extra[1].w = lp->v_proj_w; ka->extra[1].s = lp->v_proj_s; ka->extra[1].N = kv_dim;
            ka->extra[2].out = eng->iq_buf[g]; ka->extra[2].w = lp->iq_w; ka->extra[2].s = lp->iq_s; ka->extra[2].N = T4_HEAD_DIM;
            ka->extra[3].out = eng->ik_buf[g]; ka->extra[3].w = lp->ik_w; ka->extra[3].s = lp->ik_s; ka->extra[3].N = T4_HEAD_DIM;
            rc = step_emit(eng, g, gemm_lin_kid, ka, sizeof(*ka),
                           (total_qkv_cols / linear_cols) * n_m_tiles * 256u, 256u, linear_lds, 0, pkt_ptr);
            if (rc != 0)
                return rc;
        }

        /* 3b. Combined Q/K/V + Index IQ/IK Norm, Partial RoPE, and Paged KV/IK Store */
        {
            T4KaQkRopeKv *ka =
                (T4KaQkRopeKv *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaQkRopeKv));
            if (!ka)
                return -39;
            ka->q_io = eng->q_buf[g];
            ka->k_in = eng->k_buf[g];
            ka->v_in = eng->v_buf[g];
            ka->kv_cache_k = lp->kv_cache_k;
            ka->kv_cache_v = lp->kv_cache_v;
            ka->q_norm_w = lp->q_norm;
            ka->k_norm_w = lp->k_norm;
            ka->n_q = cfg->q_per_gpu;
            ka->n_kv = cfg->kv_per_gpu;
            ka->use_table = 1u;
            eng_copy(ka->inv_freq, eng->inv_freq, sizeof(ka->inv_freq));
            ka->iq_io = eng->iq_buf[g];
            ka->ik_in = eng->ik_buf[g];
            ka->index_cache = lp->index_cache;
            ka->iq_norm_w = lp->iq_norm;
            ka->ik_norm_w = lp->ik_norm;
            ka->row_meta = eng->vram_row_meta[g];
            ka->block_table = eng->vram_block_table[g];
            ka->M_pad = M_pad;
            ka->bt_stride = cfg->max_pages_req;
            uint32_t heads_per_row = cfg->q_per_gpu + 2u * cfg->kv_per_gpu + 2u;
            rc = step_emit(eng, g, T4K_QK_ROPE_KV, ka, sizeof(*ka),
                           M_pad * heads_per_row * 32u, 32u, 0u, 0, pkt_ptr);
            if (rc != 0)
                return rc;
        }

        /* 3c. Per-sequence Indexer Score + Streaming Top-15 (when any row has >= 16 completed blocks) */
        if (plan->max_score_blocks >= 16u && plan->n_score_tiles > 0) {
            T4KaIndexScore *ka_sc =
                (T4KaIndexScore *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaIndexScore));
            if (!ka_sc)
                return -39;
            ka_sc->iq = eng->iq_buf[g];
            ka_sc->ik_cache = lp->index_cache;
            ka_sc->scores = eng->scores[g];
            ka_sc->row_meta = eng->vram_row_meta[g];
            ka_sc->block_table = eng->vram_block_table[g];
            ka_sc->n_tiles = plan->n_score_tiles;
            ka_sc->iq_stride_b = T4_ROW_BYTES;
            ka_sc->score_stride_b = T4_SCORE_STRIDE_BYTES;
            ka_sc->max_blocks = plan->max_score_blocks;
            ka_sc->bt_stride = cfg->max_pages_req;
            ka_sc->tile_descs = eng->vram_score_tiles[g];
            if (rec) {
                if (rec->n_score >= T4_MAX_LAYERS)
                    return -39;
                rec->score_ka[rec->n_score] = ka_sc;
                rec->score_gx[rec->n_score] =
                    (uint32_t *)(uintptr_t)(rec->ib_va + (uint64_t)pkt_idx * 64u + 12u);
                rec->n_score++;
            }
            rc = step_emit(eng, g, T4K_INDEX_SCORE, ka_sc, sizeof(*ka_sc),
                           plan->n_score_tiles * plan->max_score_blocks * 256u, 256u, 512u, 0, pkt_ptr);
            if (rc != 0)
                return rc;

            T4KaIndexTopk *ka_tk =
                (T4KaIndexTopk *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaIndexTopk));
            if (!ka_tk)
                return -39;
            ka_tk->blocks = eng->topk_blocks[g];
            ka_tk->scores = eng->scores[g];
            ka_tk->row_meta = eng->vram_row_meta[g];
            ka_tk->M_pad = M_pad;
            ka_tk->score_stride_b = T4_SCORE_STRIDE_BYTES;
            rc = step_emit(eng, g, T4K_INDEX_TOPK, ka_tk, sizeof(*ka_tk),
                           M_pad * 512u, 512u, 29696u, 0, pkt_ptr);
            if (rc != 0)
                return rc;
        }

        /* 3d. Paged GQA Heads + Split Merge */
        {
            T4KaGqaHeads *ka =
                (T4KaGqaHeads *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaGqaHeads));
            if (!ka)
                return -39;
            ka->out = eng->attn_out[g];
            ka->q = eng->q_buf[g];
            ka->kv_k = lp->kv_cache_k;
            ka->kv_v = lp->kv_cache_v;
            ka->partials = eng->partials[g];
            ka->blocks = eng->topk_blocks[g];
            ka->row_meta = eng->vram_row_meta[g];
            ka->block_table = eng->vram_block_table[g];
            ka->err_flag = eng->sh_err_flags + (uint64_t)g * 16u;
            ka->M_pad = M_pad;
            ka->n_q = cfg->q_per_gpu;
            ka->n_kv = cfg->kv_per_gpu;
            ka->grid_splits = plan->grid_splits;
            ka->q_stride_b = T4_ROW_BYTES;
            ka->bt_stride = cfg->max_pages_req;
            if (rec) {
                if (rec->n_gqa >= T4_MAX_LAYERS)
                    return -39;
                rec->gqa_ka[rec->n_gqa] = ka;
                rec->gqa_gx[rec->n_gqa] =
                    (uint32_t *)(uintptr_t)(rec->ib_va + (uint64_t)pkt_idx * 64u + 12u);
                rec->n_gqa++;
            }
            rc = step_emit(eng, g, T4K_GQA_HEADS, ka, sizeof(*ka),
                           M_pad * plan->grid_splits * 32u, 32u, 8192u, 0, pkt_ptr);
            if (rc != 0)
                return rc;
            rc = step_emit(eng, g, T4K_GQA_MERGE, ka, sizeof(*ka),
                           M_pad * cfg->q_per_gpu * 32u, 32u, 0u, 0, pkt_ptr);
            if (rc != 0)
                return rc;
        }

        /* 3e. O Projection MXFP8 */
        {
            T4KaMxfp8Linear *ka =
                (T4KaMxfp8Linear *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaMxfp8Linear));
            if (!ka)
                return -39;
            ka->out = eng->p_attn[g];
            ka->w = lp->o_proj_w;
            ka->s = lp->o_proj_s;
            ka->x = eng->attn_out[g];
            ka->N = H;
            ka->K = q_dim;
            ka->M_pad = M_pad;
            rc = step_emit(eng, g, gemm_lin_kid, ka, sizeof(*ka),
                           (H / linear_cols) * n_m_tiles * 256u, 256u, linear_lds, 0, pkt_ptr);
            if (rc != 0)
                return rc;
        }

        /* 3f. Fused Attention Lamport AR + Residual + Post-Attn GemmaRMSNorm */
        rc = emit_lamport_ar(eng, g, M_pad,
                             eng->hidden[g], eng->hidden[g], eng->p_attn[g],
                             eng->normed[g], lp->post_attn_layernorm,
                             0ull, 0ull, 0ull, local_ar_idx++, 0,
                             rec, rec_cur_ptr, pkt_ptr);
        if (rc != 0)
            return rc;

        /* 3g. FFN: Dense MLP (layers < n_dense_layers) OR Shared + Grouped MoE */
        if (!lp->is_moe) {
            T4KaMxfp8Gate *ka_g =
                (T4KaMxfp8Gate *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaMxfp8Gate));
            if (!ka_g)
                return -39;
            ka_g->out = eng->act_buf[g];
            ka_g->wg = lp->mlp_gate_w;
            ka_g->sg = lp->mlp_gate_s;
            ka_g->wu = lp->mlp_up_w;
            ka_g->su = lp->mlp_up_s;
            ka_g->x = eng->normed[g];
            ka_g->N = cfg->dense_inter_gpu;
            ka_g->K = H;
            ka_g->M_pad = M_pad;
            rc = step_emit(eng, g, gemm_gate_kid, ka_g, sizeof(*ka_g),
                           (cfg->dense_inter_gpu / 16u) * n_m_tiles * 256u, 256u, 16384u, 0, pkt_ptr);
            if (rc != 0)
                return rc;

            T4KaMxfp8Linear *ka_d =
                (T4KaMxfp8Linear *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaMxfp8Linear));
            if (!ka_d)
                return -39;
            ka_d->out = eng->p_ffn[g];
            ka_d->w = lp->mlp_down_w;
            ka_d->s = lp->mlp_down_s;
            ka_d->x = eng->act_buf[g];
            ka_d->N = H;
            ka_d->K = cfg->dense_inter_gpu;
            ka_d->M_pad = M_pad;
            rc = step_emit(eng, g, gemm_lin_kid, ka_d, sizeof(*ka_d),
                           (H / linear_cols) * n_m_tiles * 256u, 256u, linear_lds, 0, pkt_ptr);
            if (rc != 0)
                return rc;

            uint64_t next_norm_out = next_lp ? eng->normed[g] : 0ull;
            uint64_t next_norm_w = next_lp ? next_lp->input_layernorm : 0ull;
            rc = emit_lamport_ar(eng, g, M_pad,
                                 eng->hidden[g], eng->hidden[g], eng->p_ffn[g],
                                 next_norm_out, next_norm_w,
                                 0ull, 0ull, 0ull, local_ar_idx++, 0,
                                 rec, rec_cur_ptr, pkt_ptr);
            if (rc != 0)
                return rc;
        } else {
            /* Shared expert Gate+Up SwiGLU (waits for post-attn norm) + Router GEMV concurrently
             * (NOBAR_NOREL: both read normed, write disjoint act_buf vs router_logits). */
            T4KaMxfp8Gate *ka_sg =
                (T4KaMxfp8Gate *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaMxfp8Gate));
            if (!ka_sg)
                return -39;
            ka_sg->out = eng->act_buf[g];
            ka_sg->wg = lp->mlp_gate_w;
            ka_sg->sg = lp->mlp_gate_s;
            ka_sg->wu = lp->mlp_up_w;
            ka_sg->su = lp->mlp_up_s;
            ka_sg->x = eng->normed[g];
            ka_sg->N = cfg->shared_inter_gpu;
            ka_sg->K = H;
            ka_sg->M_pad = M_pad;
            rc = step_emit(eng, g, gemm_gate_kid, ka_sg, sizeof(*ka_sg),
                           (cfg->shared_inter_gpu / 16u) * n_m_tiles * 256u, 256u, 16384u,
                           ENG_FENCE_NOREL, pkt_ptr);
            if (rc != 0)
                return rc;

            /* Router GEMV (128 experts, variable M_pad) overlaps with Shared Gate+Up! */
            T4KaRouterGemv *ka_rg =
                (T4KaRouterGemv *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaRouterGemv));
            if (!ka_rg)
                return -39;
            ka_rg->y_out = eng->router_logits[g];
            ka_rg->w_f32 = lp->router_w;
            ka_rg->x = eng->normed[g];
            ka_rg->M_exp = 128u;
            ka_rg->K = H;
            ka_rg->M_pad = M_pad;
            rc = step_emit(eng, g, T4K_ROUTER_GEMV, ka_rg, sizeof(*ka_rg),
                           128u * (M_pad / 8u) * 256u, 256u, 256u, ENG_FENCE_NOBAR_NOREL, pkt_ptr);
            if (rc != 0)
                return rc;

            /* Shared Down (barrier waits for BOTH Shared Gate+Up and Router GEMV!) */
            T4KaMxfp8Linear *ka_sd =
                (T4KaMxfp8Linear *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaMxfp8Linear));
            if (!ka_sd)
                return -39;
            ka_sd->out = eng->p_ffn[g];
            ka_sd->w = lp->mlp_down_w;
            ka_sd->s = lp->mlp_down_s;
            ka_sd->x = eng->act_buf[g];
            ka_sd->N = H;
            ka_sd->K = cfg->shared_inter_gpu;
            ka_sd->M_pad = M_pad;
            rc = step_emit(eng, g, gemm_lin_kid, ka_sd, sizeof(*ka_sd),
                           (H / linear_cols) * n_m_tiles * 256u, 256u, linear_lds, ENG_FENCE_NOREL, pkt_ptr);
            if (rc != 0)
                return rc;

            /* Router Top-4 overlaps with Shared Down (NOBAR: reads completed router_logits,
             * writes disjoint route_ids/route_w with AGENT release for MoE Group)! */
            T4KaRouterTopk *ka_rt =
                (T4KaRouterTopk *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaRouterTopk));
            if (!ka_rt)
                return -39;
            ka_rt->local_ids = eng->route_ids[g];
            ka_rt->local_w = eng->route_w[g];
            ka_rt->logits = eng->router_logits[g];
            ka_rt->bias = lp->router_bias;
#ifdef MM_TP_EXPERTS
            ka_rt->ep_rank = 0u;
#else
            ka_rt->ep_rank = g;
#endif
            ka_rt->epg = cfg->experts_per_gpu;
            ka_rt->routed_scale = T4_ROUTED_SCALE;
            ka_rt->row_meta = eng->vram_row_meta[g];
            ka_rt->M_pad = M_pad;
            rc = step_emit(eng, g, T4K_ROUTER_TOPK, ka_rt, sizeof(*ka_rt),
                           M_pad * 32u, 32u, 0u, ENG_FENCE_NOBAR, pkt_ptr);
            if (rc != 0)
                return rc;

            /* MoE Group (barrier waits for BOTH Shared Down and Router Top-4!) */
            if (use_moe8) {
                T4KaMoeGroup *ka_mg =
                    (T4KaMoeGroup *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaMoeGroup));
                if (!ka_mg)
                    return -39;
                ka_mg->plan = eng->moe_plan[g];
                ka_mg->ids = eng->route_ids[g];
                ka_mg->rows = 8u;
                ka_mg->waves = 1u;
                rc = step_emit(eng, g, T4K_MOE_GROUP8, ka_mg, sizeof(*ka_mg),
                               32u, 32u, 0u, ENG_FENCE_AGENT, pkt_ptr);
                if (rc != 0)
                    return rc;

                T4KaMoeW4a16 *ka_gu =
                    (T4KaMoeW4a16 *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaMoeW4a16));
                if (!ka_gu)
                    return -39;
                ka_gu->out = eng->moe_gu[g];
                ka_gu->w = lp->exp_w1_w;
                ka_gu->s = lp->exp_w1_s;
                ka_gu->w_up = lp->exp_w3_w;
                ka_gu->s_up = lp->exp_w3_s;
                ka_gu->x = eng->normed[g];
                ka_gu->plan = eng->moe_plan[g];
                rc = step_emit(eng, g, T4K_MOE_W4A16_GU8, ka_gu, sizeof(*ka_gu),
                               32u * (MM_EXPERT_INTER_GPU / 16u) * 128u, 128u, 4096u, 0, pkt_ptr);
                if (rc != 0)
                    return rc;

                T4KaMoeW4a16 *ka_dn =
                    (T4KaMoeW4a16 *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaMoeW4a16));
                if (!ka_dn)
                    return -39;
                ka_dn->out = eng->moe_dn[g];
                ka_dn->w = lp->exp_w2_w;
                ka_dn->s = lp->exp_w2_s;
                ka_dn->x = eng->moe_gu[g];
                ka_dn->plan = eng->moe_plan[g];
                rc = step_emit(eng, g, T4K_MOE_W4A16_DN8, ka_dn, sizeof(*ka_dn),
                               32u * MM_MOE_DN_THREADS, MM_MOE_DN_BLOCK, MM_MOE_DN_LDS, 0, pkt_ptr);
                if (rc != 0)
                    return rc;
            } else {
                uint32_t waves = (M_pad + 31u) / 32u;
                T4KaMoeGroup *ka_mg =
                    (T4KaMoeGroup *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaMoeGroup));
                if (!ka_mg)
                    return -39;
                ka_mg->plan = eng->moe_plan[g];
                ka_mg->ids = eng->route_ids[g];
                ka_mg->rows = M_pad;
                ka_mg->waves = waves;
                rc = step_emit(eng, g, T4K_MOE_GROUP, ka_mg, sizeof(*ka_mg),
                               waves * 32u, waves * 32u, MM_MOE_GROUP_LDS, ENG_FENCE_AGENT, pkt_ptr);
                if (rc != 0)
                    return rc;

                T4KaMoeW4a16 *ka_gu =
                    (T4KaMoeW4a16 *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaMoeW4a16));
                if (!ka_gu)
                    return -39;
                ka_gu->out = eng->moe_gu[g];
                ka_gu->w = lp->exp_w1_w;
                ka_gu->s = lp->exp_w1_s;
                ka_gu->w_up = lp->exp_w3_w;
                ka_gu->s_up = lp->exp_w3_s;
                ka_gu->x = eng->normed[g];
                ka_gu->plan = eng->moe_plan[g];
                rc = step_emit(eng, g, T4K_MOE_W4A16_GU, ka_gu, sizeof(*ka_gu),
                               max_moe_tiles * (MM_EXPERT_INTER_GPU / 16u) * 128u, 128u, 8192u, 0, pkt_ptr);
                if (rc != 0)
                    return rc;

                T4KaMoeW4a16 *ka_dn =
                    (T4KaMoeW4a16 *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaMoeW4a16));
                if (!ka_dn)
                    return -39;
                ka_dn->out = eng->moe_dn[g];
                ka_dn->w = lp->exp_w2_w;
                ka_dn->s = lp->exp_w2_s;
                ka_dn->x = eng->moe_gu[g];
                ka_dn->plan = eng->moe_plan[g];
                rc = step_emit(eng, g, T4K_MOE_W4A16_DN, ka_dn, sizeof(*ka_dn),
                               max_moe_tiles * MM_MOE_DN_THREADS, MM_MOE_DN_BLOCK, MM_MOE_DN_LDS, 0, pkt_ptr);
                if (rc != 0)
                    return rc;
            }

            /* Fused MoE Fold + Lamport AR + Residual + Next Input GemmaRMSNorm */
            uint64_t next_norm_out = next_lp ? eng->normed[g] : 0ull;
            uint64_t next_norm_w = next_lp ? next_lp->input_layernorm : 0ull;
            rc = emit_lamport_ar(eng, g, M_pad,
                                 eng->hidden[g], eng->hidden[g], eng->p_ffn[g],
                                 next_norm_out, next_norm_w,
                                 eng->moe_dn[g], eng->moe_plan[g], eng->route_w[g],
                                 local_ar_idx++, use_moe8,
                                 rec, rec_cur_ptr, pkt_ptr);
            if (rc != 0)
                return rc;
        }

        /* 3h. Optional per-sequence aux tap capture (layers {3, 17, 31, 45, 59}) */
        if (cfg->enable_dspark) {
            int tap = tap_index_for_layer(cfg, l);
            if (tap >= 0) {
                uint32_t ring_slots = cfg->aux_ring_slots ? cfg->aux_ring_slots : 4096u;
                T4KaAuxCapture *ka_ax =
                    (T4KaAuxCapture *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaAuxCapture));
                if (!ka_ax)
                    return -39;
                ka_ax->dst_base = eng->aux_rings[g] + (uint64_t)tap * T4_ROW_BYTES;
                ka_ax->src_f32 = eng->hidden[g];
                ka_ax->dim = H;
                ka_ax->dst_row_bytes = 5u * T4_ROW_BYTES;
                ka_ax->ring_mask = ring_slots - 1u;
                ka_ax->row_meta = eng->vram_row_meta[g];
                ka_ax->M_pad = M_pad;
                ka_ax->aux_ring_stride_b = eng->aux_ring_stride_b;
                rc = step_emit(eng, g, T4K_AUX_CAPTURE, ka_ax, sizeof(*ka_ax),
                               M_pad * (H / 256u) * 64u, 64u, 0u, 0, pkt_ptr);
                if (rc != 0)
                    return rc;
            }
        }
    }

    /* 4. Final GemmaRMSNorm + Compacted LM-Head Gather + Local Argmax (only if n_head > 0) */
    if (plan->n_head > 0) {
        T4KaRmsNorm *ka_fn =
            (T4KaRmsNorm *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaRmsNorm));
        if (!ka_fn)
            return -39;
        ka_fn->y_out = eng->normed[g];
        ka_fn->x_in = eng->hidden[g];
        ka_fn->w_bf16 = cfg->final_norm_vram[g];
        ka_fn->dim = H;
        ka_fn->eps = T4_RMS_EPS_U32;
        ka_fn->M_pad = M_pad;
        rc = step_emit(eng, g, T4K_RMSNORM, ka_fn, sizeof(*ka_fn), M_pad * 256u, 256u, 32u, 0, pkt_ptr);
        if (rc != 0)
            return rc;

        uint32_t h_shift = 0u;
        while ((16u << h_shift) < plan->n_head && h_shift < 8u)
            h_shift++;
        T4KaLmHead *ka_lm =
            (T4KaLmHead *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaLmHead));
        if (!ka_lm)
            return -39;
        ka_lm->y_out = eng->lm_logits[g];
        ka_lm->w_bf16 = cfg->lm_head_vram[g];
        ka_lm->x = eng->normed[g];
        ka_lm->M_vocab = cfg->vocab_local;
        ka_lm->K = H;
        ka_lm->head_gather = eng->vram_head_gather[g];
        ka_lm->n_head = plan->n_head;
        ka_lm->h_tile_shift = h_shift;
        if (rec) {
            rec->lm_ka = ka_lm;
            rec->lm_gx = (uint32_t *)(uintptr_t)(rec->ib_va + (uint64_t)pkt_idx * 64u + 12u);
        }
        rc = step_emit(eng, g, T4K_LM_HEAD, ka_lm, sizeof(*ka_lm),
                       (cfg->vocab_local / 16u) * (1u << h_shift) * 32u, 32u, 0u, 0, pkt_ptr);
        if (rc != 0)
            return rc;

        T4KaArgmax *ka_am =
            (T4KaArgmax *)step_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaArgmax));
        if (!ka_am)
            return -39;
        ka_am->out_val = eng->sh_argmax_val[g];
        ka_am->out_idx = eng->sh_argmax_idx[g];
        ka_am->logits_in = eng->lm_logits[g];
        ka_am->vocab_local = cfg->vocab_local;
        ka_am->vocab_offset = g * cfg->vocab_local;
        if (rec)
            rec->am_gx = (uint32_t *)(uintptr_t)(rec->ib_va + (uint64_t)pkt_idx * 64u + 12u);
        rc = step_emit(eng, g, T4K_ARGMAX, ka_am, sizeof(*ka_am),
                       plan->n_head * 512u, 512u, 4096u, 1, pkt_ptr);
        if (rc != 0)
            return rc;
    }

    if (out_pkts)
        *out_pkts = pkt_idx;
    return 0;
}

int t4_engine_exec_step(T4Engine *eng, const T4Runtime *rt, const T4StepPlan *plan,
                        uint32_t *out_head_toks, float *out_head_logits) {
    if (!eng || !eng->initialized || !rt || !plan)
        return -1;
    if (plan->m_valid == 0 || plan->m_pad == 0)
        return 0;

    const T4EngineConfig *cfg = &eng->cfg;
    uint32_t ng = cfg->n_gpus;
    uint32_t v_total = ng * cfg->vocab_local;
    uint32_t M_pad = plan->m_pad;
    uint32_t H = cfg->hidden;
    int ar_shape_i = t4_ar_shape_index(M_pad, eng->ar_n_shapes);
    if (ar_shape_i < 0 || M_pad > cfg->max_rows)
        return -2;
    uint32_t ar_shape = (uint32_t)ar_shape_i;

    /* Reject out-of-range input tokens before embedding lookup can read OOB. */
    if (v_total > 0u) {
        for (uint32_t r = 0; r < plan->m_valid; r++) {
            if (plan->tok_ids[r] >= v_total) {
                eng_log_phase(eng, "step_bad_tok", r, plan->tok_ids[r], -27);
                return -27;
            }
        }
    }
    const char *step_begin = (plan->n_prefill_toks > 0u && plan->n_decode_toks == 0u)
                                 ? "prefill_begin"
                                 : ((plan->n_decode_toks > 0u && plan->n_prefill_toks == 0u)
                                        ? "verify_begin"
                                        : "mixed_step_begin");
    const char *step_end = (plan->n_prefill_toks > 0u && plan->n_decode_toks == 0u)
                               ? "prefill_end"
                               : ((plan->n_decode_toks > 0u && plan->n_prefill_toks == 0u)
                                      ? "verify_end"
                                      : "mixed_step_end");
    eng_log_phase(eng, step_begin, plan->m_valid, M_pad, 0);
    if (cfg->enable_dspark)
        eng_log_phase(eng, "aux_capture_enq", plan->m_valid, 5u, 0);

    /* Compute active per-slot block-table page span from row_meta and score_tiles. */
    uint32_t slot_pages[T4_MAX_REQS];
    eng_zero(slot_pages, sizeof(slot_pages));
    for (uint32_t r = 0; r < M_pad; r++) {
        uint32_t slot = plan->row_meta[r].seq_slot;
        if (slot < cfg->max_reqs && slot < T4_MAX_REQS) {
            uint32_t need = (plan->row_meta[r].pos >> T4_PAGE_SHIFT) + 1u;
            if (need > cfg->max_pages_req)
                need = cfg->max_pages_req;
            if (need > slot_pages[slot])
                slot_pages[slot] = need;
        }
    }
    for (uint32_t t = 0; t < plan->n_score_tiles; t++) {
        uint32_t slot = plan->score_tiles[t].seq_slot;
        if (slot < cfg->max_reqs && slot < T4_MAX_REQS) {
            uint32_t need = plan->score_tiles[t].max_blocks;
            if (need > cfg->max_pages_req)
                need = cfg->max_pages_req;
            if (need > slot_pages[slot])
                slot_pages[slot] = need;
        }
    }

    /* Publish step metadata and active block-table pages into each GPU's local public VRAM. */
    for (uint32_t g = 0; g < ng; g++) {
        eng_copy_vram(eng->vram_tok_ids[g], plan->tok_ids, (size_t)M_pad * 4u);
        eng_copy_vram(eng->vram_row_meta[g], plan->row_meta, (size_t)M_pad * sizeof(T4RowMeta));
        if (plan->n_score_tiles > 0)
            eng_copy_vram(eng->vram_score_tiles[g], plan->score_tiles,
                          (size_t)plan->n_score_tiles * sizeof(T4ScoreTileDesc));
        if (plan->n_head > 0)
            eng_copy_vram(eng->vram_head_gather[g], plan->head_gather,
                          (size_t)plan->n_head * sizeof(T4HeadGatherEntry));
        if (plan->n_cow_ops > 0)
            eng_copy_vram(eng->vram_cow_ops[g], plan->cow_ops,
                          (size_t)plan->n_cow_ops * sizeof(T4CowCopyOp));
    }
    /* Publish only changed contiguous block-table runs per active slot to each GPU. */
    for (uint32_t s = 0; s < cfg->max_reqs && s < T4_MAX_REQS; s++) {
        uint32_t np = slot_pages[s];
        if (np == 0u)
            continue;
        uint64_t row_off = (uint64_t)s * cfg->max_pages_req;
        const uint32_t *src = rt->bt_full + row_off;
        uint32_t *sh = eng->bt_shadow ? (eng->bt_shadow + row_off) : NULL;
        if (!sh) {
            for (uint32_t g = 0; g < ng; g++)
                eng_copy_vram(eng->vram_block_table[g] + row_off * 4u, src, (size_t)np * 4u);
            eng->stat_bt_writes += np;
            continue;
        }
        uint32_t p = 0u;
        while (p < np) {
            if (src[p] == sh[p]) {
                p++;
                continue;
            }
            uint32_t lo = p;
            while (p < np && src[p] != sh[p]) {
                sh[p] = src[p];
                p++;
            }
            uint32_t cnt = p - lo;
            for (uint32_t g = 0; g < ng; g++) {
                eng_copy_vram(eng->vram_block_table[g] + (row_off + lo) * 4u,
                              src + lo, (size_t)cnt * 4u);
            }
            eng->stat_bt_writes += cnt;
        }
    }
    eng_zero((void *)(uintptr_t)eng->sh_err_flags, 64u);
    eng_zero((void *)(uintptr_t)eng->sh_timeout_rec, 64u);
    eng_flush_vram_writes(eng->vram_meta, ng);

    /* Each M_pad shape owns a disjoint 3-slot Lamport ring pre-filled at init,
     * so shape transitions never alias prior rows or stall on CPU VRAM clears. */
    uint32_t step_ar_base = eng->ar_call_idx[ar_shape];
    uint8_t moe_mode = (uint8_t)t4_step_use_moe8(eng, plan);
    int rc = 0;

    if (eng->ib_cache && plan->n_cow_ops == 0u) {
        T4IbCache *cache = (T4IbCache *)eng->ib_cache;
        uint8_t has_score = (plan->max_score_blocks >= 16u && plan->n_score_tiles > 0u) ? 1u : 0u;
        uint8_t has_head = (plan->n_head > 0u) ? 1u : 0u;
        T4IbSlot *hit = NULL;
        for (uint32_t si = 0; si < T4_IB_CACHE_SLOTS; si++) {
            T4IbSlot *sl = &cache->slots[si];
            if (sl->valid && sl->m_pad == M_pad && sl->has_score == has_score &&
                sl->has_head == has_head && sl->moe_mode == moe_mode) {
                hit = sl;
                break;
            }
        }
        if (hit) {
            int score_dirty = has_score && (plan->n_score_tiles != hit->last_n_tiles ||
                                            plan->max_score_blocks != hit->last_max_blocks);
            int gqa_dirty = (plan->grid_splits != hit->last_grid_splits);
            int ar_dirty = (ng > 1u && (uint8_t)(step_ar_base % 3u) != hit->ar_phase);
            int head_dirty = has_head && (plan->n_head != hit->last_n_head);

            uint32_t sc_gx = 0u, gqa_gx = 0u, h_shift = 0u, lm_gx = 0u, am_gx = 0u;
            if (score_dirty) {
                sc_gx = plan->n_score_tiles * plan->max_score_blocks * 256u;
                if (plan->n_score_tiles == 0u || plan->max_score_blocks == 0u ||
                    sc_gx < 256u || (sc_gx % 256u) != 0u)
                    return -36;
            }
            if (gqa_dirty) {
                gqa_gx = M_pad * plan->grid_splits * 32u;
                if (plan->grid_splits == 0u || gqa_gx < 32u || (gqa_gx % 32u) != 0u)
                    return -36;
            }
            if (head_dirty) {
                while ((16u << h_shift) < plan->n_head && h_shift < 8u)
                    h_shift++;
                lm_gx = (cfg->vocab_local / 16u) * (1u << h_shift) * 32u;
                am_gx = plan->n_head * 512u;
                if (plan->n_head == 0u || lm_gx < 32u || am_gx < 512u)
                    return -36;
            }

            uint32_t msg_bytes = H * M_pad * 4u;
            for (uint32_t g = 0; g < ng; g++) {
                T4IbGpuRec *rec = &hit->gpu[g];
                if ((has_score && rec->n_score != cfg->n_layers) || rec->n_gqa != cfg->n_layers ||
                    (has_head && (!rec->lm_ka || !rec->lm_gx || !rec->am_gx)))
                    return -38;
                if (score_dirty) {
                    for (uint32_t i = 0; i < rec->n_score; i++) {
                        *(volatile uint32_t *)((uintptr_t)rec->score_ka[i] +
                                               offsetof(T4KaIndexScore, n_tiles)) = plan->n_score_tiles;
                        *(volatile uint32_t *)((uintptr_t)rec->score_ka[i] +
                                               offsetof(T4KaIndexScore, max_blocks)) = plan->max_score_blocks;
                        *(volatile uint32_t *)rec->score_gx[i] = sc_gx;
                    }
                }
                if (gqa_dirty) {
                    for (uint32_t i = 0; i < rec->n_gqa; i++) {
                        *(volatile uint32_t *)((uintptr_t)rec->gqa_ka[i] +
                                               offsetof(T4KaGqaHeads, grid_splits)) = plan->grid_splits;
                        *(volatile uint32_t *)rec->gqa_gx[i] = gqa_gx;
                    }
                }
                if (ar_dirty) {
                    for (uint32_t i = 0; i < rec->n_ar; i++) {
                        uint32_t c_idx = step_ar_base + i;
                        *(volatile uint32_t *)rec->ar_cur[i] = ((c_idx % 3u) * 4u * msg_bytes);
                        *(volatile uint32_t *)rec->ar_clr[i] = (((c_idx + 2u) % 3u) * 4u * msg_bytes);
                    }
                }
                if (head_dirty) {
                    *(volatile uint32_t *)((uintptr_t)rec->lm_ka +
                                           offsetof(T4KaLmHead, n_head)) = plan->n_head;
                    *(volatile uint32_t *)((uintptr_t)rec->lm_ka +
                                           offsetof(T4KaLmHead, h_tile_shift)) = h_shift;
                    *(volatile uint32_t *)rec->lm_gx = lm_gx;
                    *(volatile uint32_t *)rec->am_gx = am_gx;
                }
            }
            if (score_dirty) {
                hit->last_n_tiles = plan->n_score_tiles;
                hit->last_max_blocks = plan->max_score_blocks;
            }
            if (gqa_dirty)
                hit->last_grid_splits = plan->grid_splits;
            if (ar_dirty)
                hit->ar_phase = (uint8_t)(step_ar_base % 3u);
            if (head_dirty)
                hit->last_n_head = plan->n_head;
            hit->last_use = ++cache->use_clock;

            if (score_dirty || gqa_dirty || ar_dirty || head_dirty)
                eng_flush_vram_writes(eng->karg_base, ng);
            for (uint32_t g = 0; g < ng; g++)
                eng->ops.enqueue_ib(eng->ops.ctx, g, hit->gpu[g].ib_va, hit->gpu[g].ib_dw);
            eng->stat_ib_hits++;
        } else {
            /* Select free slot or LRU slot and record a fresh fixed-M_pad IB across all GPUs. */
            T4IbSlot *sl = &cache->slots[0];
            for (uint32_t si = 0; si < T4_IB_CACHE_SLOTS; si++) {
                if (!cache->slots[si].valid) {
                    sl = &cache->slots[si];
                    break;
                }
                if (cache->slots[si].last_use < sl->last_use)
                    sl = &cache->slots[si];
            }
            sl->valid = 0u;
            for (uint32_t g = 0; g < ng; g++) {
                T4IbGpuRec *rec = &sl->gpu[g];
                rec->ib_dw = 0u;
                rec->n_score = 0u;
                rec->n_gqa = 0u;
                rec->n_ar = 0u;
                rec->lm_ka = NULL;
                rec->lm_gx = NULL;
                rec->am_gx = NULL;

                eng->ops.ib_begin(eng->ops.ctx, g, rec->ib_va, T4_IB_MAX_BYTES);
                uint32_t pkts = 0u;
                rc = t4_emit_step_gpu(eng, plan, g, step_ar_base, (int)moe_mode, rec, &pkts);
                uint32_t dw = eng->ops.ib_end(eng->ops.ctx, g);
                if (rc != 0)
                    return rc;
                if (dw == 0u || dw != pkts * 16u)
                    return -38;
                rec->ib_dw = dw;
            }
            sl->valid = 1u;
            sl->m_pad = M_pad;
            sl->has_score = has_score;
            sl->has_head = has_head;
            sl->ar_phase = (uint8_t)(step_ar_base % 3u);
            sl->moe_mode = moe_mode;
            sl->last_n_tiles = plan->n_score_tiles;
            sl->last_max_blocks = plan->max_score_blocks;
            sl->last_grid_splits = plan->grid_splits;
            sl->last_n_head = plan->n_head;
            sl->last_use = ++cache->use_clock;

            eng_flush_vram_writes(eng->karg_base, ng);
            for (uint32_t g = 0; g < ng; g++)
                eng->ops.enqueue_ib(eng->ops.ctx, g, sl->gpu[g].ib_va, sl->gpu[g].ib_dw);
            eng->stat_ib_misses++;
        }
    } else {
        /* Reset per-step transient kernarg ring cursors and emit live. */
        for (uint32_t g = 0; g < ng; g++)
            eng->karg_cur[g] = eng->karg_base[g];
        for (uint32_t g = 0; g < ng; g++) {
            rc = t4_emit_step_gpu(eng, plan, g, step_ar_base, (int)moe_mode, NULL, NULL);
            if (rc != 0)
                return rc;
        }
        eng_flush_vram_writes(eng->karg_base, ng);
    }

    eng->ar_call_idx[ar_shape] = step_ar_base + 2u * cfg->n_layers;

    if (eng->ops.sync_all(eng->ops.ctx) != 0) {
        eng_log_phase(eng, step_end, plan->m_valid, M_pad, -20);
        return -20;
    }

    /* Check index/peer timeout flags across all ranks */
    const volatile uint32_t *errs = (const volatile uint32_t *)(uintptr_t)eng->sh_err_flags;
    const volatile uint32_t *tos = (const volatile uint32_t *)(uintptr_t)eng->sh_timeout_rec;
    for (uint32_t g = 0; g < ng; g++) {
        if (errs[g * 4u] != 0) {
            eng_log_phase(eng, step_end, g, errs[g * 4u], -21);
            return -21;
        }
        if (tos[g * 4u] != 0) {
            eng_log_phase(eng, step_end, g, tos[g * 4u], -22);
            return -22;
        }
    }

    /* Deterministic cross-rank argmax reduction (highest val, lowest global token ID on ties) */
    if (plan->n_head > 0 && out_head_toks) {
        for (uint32_t h = 0; h < plan->n_head; h++) {
            float best_v = ((const volatile float *)(uintptr_t)eng->sh_argmax_val[0])[h];
            uint32_t best_i = ((const volatile uint32_t *)(uintptr_t)eng->sh_argmax_idx[0])[h];
            for (uint32_t g = 1; g < ng; g++) {
                float cv = ((const volatile float *)(uintptr_t)eng->sh_argmax_val[g])[h];
                uint32_t ci = ((const volatile uint32_t *)(uintptr_t)eng->sh_argmax_idx[g])[h];
                if (cv > best_v || (cv == best_v && ci < best_i)) {
                    best_v = cv;
                    best_i = ci;
                }
            }
            if (v_total > 0u && best_i >= v_total) {
                eng_log_phase(eng, step_end, h, best_i, -28);
                return -28;
            }
            out_head_toks[h] = best_i;
        }
    }

    if (plan->n_head > 0 && out_head_logits) {
        eng_copy(out_head_logits, (const void *)(uintptr_t)eng->lm_logits[0],
                 (size_t)plan->n_head * cfg->vocab_local * sizeof(float));
    }
    eng_log_phase(eng, step_end, plan->m_valid, plan->n_head, 0);
    return 0;
}

static int t4_emit_draft_p12_gpu(T4Engine *eng, uint32_t g, uint32_t n_seqs,
                                 uint32_t ds_splits, uint32_t ds_ar_base,
                                 const uint64_t *ds_shape_inboxes,
                                 const T4DsMkPlan *mk_plan, uint32_t mk_nwgs,
                                 T4DsIbGpuRec *rec, uint32_t *out_pkts) {
    const T4EngineConfig *cfg = &eng->cfg;
    uint32_t ng = cfg->n_gpus;
    uint32_t H = cfg->hidden;
    uint32_t q_dim = cfg->q_per_gpu * T4_HEAD_DIM;
    uint32_t kv_dim = cfg->kv_per_gpu * T4_HEAD_DIM;
    uint32_t d_slots = cfg->draft_ring_slots ? cfg->draft_ring_slots : T4_DRAFT_WINDOW;
    uint32_t d_mask = d_slots - 1u;
    uint32_t M_draft = n_seqs * T4_DRAFT_K;
    uint32_t n_m_tiles = (M_draft + 15u) >> 4;
    uint32_t local_ar_idx = ds_ar_base;
    uint32_t pkt_idx = 0u;
    uint32_t *pkt_ptr = rec ? &pkt_idx : NULL;
    uint64_t rec_cur = rec ? rec->karg_base : 0ull;
    uint64_t *rec_cur_ptr = rec ? &rec_cur : NULL;
    uint64_t rec_lim = rec ? rec->karg_limit : 0ull;
    int rc;

    T4KaEmbed *ka_e = (T4KaEmbed *)ds_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaEmbed));
    if (!ka_e)
        return -39;
    ka_e->out_f32 = eng->hidden[g];
    ka_e->embed_bf16 = cfg->embed_vram[g];
    ka_e->tok_ids_ptr = eng->vram_tok_ids[g];
    ka_e->M_pad = M_draft;
    ka_e->dim = H;
    rc = step_emit(eng, g, T4K_EMBED, ka_e, sizeof(*ka_e),
                   M_draft * (H / 256u) * 64u, 64u, 0u, ENG_FENCE_SYS, pkt_ptr);
    if (rc != 0)
        return rc;

    for (uint32_t dl = 0; dl < T4_DRAFT_LAYERS; dl++) {
        const T4DraftLayerPtrs *dlp = eng->ops.get_draft_layer(eng->ops.ctx, g, dl);
        if (!dlp)
            return -12;

        /* Input RMSNorm */
        T4KaRmsNorm *ka_rn = (T4KaRmsNorm *)ds_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaRmsNorm));
        if (!ka_rn)
            return -39;
        ka_rn->y_out = eng->normed[g];
        ka_rn->x_in = eng->hidden[g];
        ka_rn->w_bf16 = dlp->input_layernorm;
        ka_rn->dim = H;
        ka_rn->eps = T4_RMS_EPS_U32;
        ka_rn->M_pad = M_draft;
        rc = step_emit(eng, g, T4K_RMSNORM, ka_rn, sizeof(*ka_rn),
                       M_draft * 256u, 256u, 32u, ENG_FENCE_NOREL, pkt_ptr);
        if (rc != 0)
            return rc;

        /* Q, K, V MXFP8 packed projections [M_draft, *] */
        T4KaMxfp8Linear *ka_q = (T4KaMxfp8Linear *)ds_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaMxfp8Linear));
        if (!ka_q)
            return -39;
        ka_q->out = eng->q_buf[g]; ka_q->w = dlp->q_proj_w; ka_q->s = dlp->q_proj_s;
        ka_q->x = eng->normed[g]; ka_q->N = q_dim; ka_q->K = H; ka_q->M_pad = M_draft;
        rc = step_emit(eng, g, T4K_GEMM_LIN_PK, ka_q, sizeof(*ka_q),
                       (q_dim / 16u) * n_m_tiles * 256u, 256u, 8192u, ENG_FENCE_AGENT, pkt_ptr);
        if (rc != 0)
            return rc;

        T4KaMxfp8Linear *ka_k = (T4KaMxfp8Linear *)ds_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaMxfp8Linear));
        if (!ka_k)
            return -39;
        ka_k->out = eng->k_buf[g]; ka_k->w = dlp->k_proj_w; ka_k->s = dlp->k_proj_s;
        ka_k->x = eng->normed[g]; ka_k->N = kv_dim; ka_k->K = H; ka_k->M_pad = M_draft;
        rc = step_emit(eng, g, T4K_GEMM_LIN_PK, ka_k, sizeof(*ka_k),
                       (kv_dim / 16u) * n_m_tiles * 256u, 256u, 8192u, ENG_FENCE_AGENT, pkt_ptr);
        if (rc != 0)
            return rc;

        T4KaMxfp8Linear *ka_v = (T4KaMxfp8Linear *)ds_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaMxfp8Linear));
        if (!ka_v)
            return -39;
        ka_v->out = eng->v_buf[g]; ka_v->w = dlp->v_proj_w; ka_v->s = dlp->v_proj_s;
        ka_v->x = eng->normed[g]; ka_v->N = kv_dim; ka_v->K = H; ka_v->M_pad = M_draft;
        rc = step_emit(eng, g, T4K_GEMM_LIN_PK, ka_v, sizeof(*ka_v),
                       (kv_dim / 16u) * n_m_tiles * 256u, 256u, 8192u, ENG_FENCE_AGENT, pkt_ptr);
        if (rc != 0)
            return rc;

        /* Query Q+K Norm + RoPE (flags=1) */
        DsparkRopeRingKernarg *ka_rr =
            (DsparkRopeRingKernarg *)ds_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(DsparkRopeRingKernarg));
        if (!ka_rr)
            return -39;
        ka_rr->q_out_ptr = eng->q_buf[g];
        ka_rr->k_out_ptr = eng->k_buf[g];
        ka_rr->q_in_ptr = eng->q_buf[g];
        ka_rr->k_in_ptr = eng->k_buf[g];
        ka_rr->q_norm_w_ptr = dlp->q_norm;
        ka_rr->k_norm_w_ptr = dlp->k_norm;
        ka_rr->cos_tab_ptr = eng->ds_cos_tab[g];
        ka_rr->sin_tab_ptr = eng->ds_sin_tab[g];
        ka_rr->pos_ptr = eng->vram_ds_pos[g];
        ka_rr->M = M_draft;
        ka_rr->n_q = cfg->q_per_gpu;
        ka_rr->n_kv = cfg->kv_per_gpu;
        ka_rr->ring_mask = d_mask;
        ka_rr->flags = 1u;
        rc = step_emit(eng, g, T4K_DS_ROPE_RING, ka_rr, sizeof(*ka_rr),
                       M_draft * (cfg->q_per_gpu + cfg->kv_per_gpu) * 32u, 32u, 0u, ENG_FENCE_AGENT, pkt_ptr);
        if (rc != 0)
            return rc;

        /* Batched C-sequence 4096-window non-causal GQA attention (split-KV + merge) */
        DsparkAttnKernarg *ka_at =
            (DsparkAttnKernarg *)ds_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(DsparkAttnKernarg));
        if (!ka_at)
            return -39;
        ka_at->out_ptr = eng->attn_out[g];
        ka_at->q_ptr = eng->q_buf[g];
        ka_at->k_q_ptr = eng->k_buf[g];
        ka_at->v_q_ptr = eng->v_buf[g];
        ka_at->M = T4_DRAFT_K;
        ka_at->n_q = cfg->q_per_gpu;
        ka_at->n_kv = cfg->kv_per_gpu;
        ka_at->ctx_len = n_seqs; /* C sequences */
        ka_at->window = T4_DRAFT_WINDOW;
        ka_at->ring_mask = d_mask;
        ka_at->n_splits = ds_splits;
        ka_at->partials_ptr = eng->ds_attn_parts[g];
        ka_at->reserved3 = eng->vram_ds_seq_descs[g][dl];
        rc = step_emit(eng, g, T4K_DS_ATTN, ka_at, sizeof(*ka_at),
                       M_draft * cfg->q_per_gpu * ds_splits * 32u, 32u, 0u, ENG_FENCE_AGENT, pkt_ptr);
        if (rc != 0)
            return rc;
        if (ds_splits > 1u) {
            rc = step_emit(eng, g, T4K_DS_ATTN_MERGE, ka_at, sizeof(*ka_at),
                           M_draft * cfg->q_per_gpu * 32u, 32u, 0u, ENG_FENCE_AGENT, pkt_ptr);
            if (rc != 0)
                return rc;
        }

        /* O proj + AR + Residual + Post-Attn RMSNorm */
        T4KaMxfp8Linear *ka_o = (T4KaMxfp8Linear *)ds_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaMxfp8Linear));
        if (!ka_o)
            return -39;
        ka_o->out = eng->p_attn[g]; ka_o->w = dlp->o_proj_w; ka_o->s = dlp->o_proj_s;
        ka_o->x = eng->attn_out[g]; ka_o->N = H; ka_o->K = q_dim; ka_o->M_pad = M_draft;
        rc = step_emit(eng, g, T4K_GEMM_LIN_PK, ka_o, sizeof(*ka_o),
                       (H / 16u) * n_m_tiles * 256u, 256u, 8192u, 0, pkt_ptr);
        if (rc != 0)
            return rc;

        {
            uint32_t **ar_cur_p = NULL;
            uint32_t **ar_clr_p = NULL;
            if (rec) {
                if (rec->n_ar >= 2u * T4_DRAFT_LAYERS)
                    return -39;
                ar_cur_p = &rec->ar_cur[rec->n_ar];
                ar_clr_p = &rec->ar_clr[rec->n_ar];
            }
            rc = emit_lamport_ar_with_inbox(eng, g, M_draft, ds_shape_inboxes,
                                            eng->hidden[g], eng->hidden[g], eng->p_attn[g],
                                            eng->normed[g], dlp->post_attn_layernorm,
                                            0ull, 0ull, 0ull, local_ar_idx++, 0,
                                            rec_cur_ptr, rec_lim, ar_cur_p, ar_clr_p, pkt_ptr);
            if (rc != 0)
                return rc;
            if (rec)
                rec->n_ar++;
        }

        /* Draft MLP Gate+Up SwiGLU + Down + AR */
        T4KaMxfp8Gate *ka_g = (T4KaMxfp8Gate *)ds_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaMxfp8Gate));
        if (!ka_g)
            return -39;
        ka_g->out = eng->act_buf[g]; ka_g->wg = dlp->mlp_gate_w; ka_g->sg = dlp->mlp_gate_s;
        ka_g->wu = dlp->mlp_up_w; ka_g->su = dlp->mlp_up_s; ka_g->x = eng->normed[g];
        ka_g->N = cfg->dense_inter_gpu; ka_g->K = H; ka_g->M_pad = M_draft;
        rc = step_emit(eng, g, T4K_GEMM_GATE_PK, ka_g, sizeof(*ka_g),
                       (cfg->dense_inter_gpu / 16u) * n_m_tiles * 256u, 256u, 16384u, 0, pkt_ptr);
        if (rc != 0)
            return rc;

        T4KaMxfp8Linear *ka_d = (T4KaMxfp8Linear *)ds_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaMxfp8Linear));
        if (!ka_d)
            return -39;
        ka_d->out = eng->p_ffn[g]; ka_d->w = dlp->mlp_down_w; ka_d->s = dlp->mlp_down_s;
        ka_d->x = eng->act_buf[g]; ka_d->N = H; ka_d->K = cfg->dense_inter_gpu; ka_d->M_pad = M_draft;
        rc = step_emit(eng, g, T4K_GEMM_LIN_PK, ka_d, sizeof(*ka_d),
                       (H / 16u) * n_m_tiles * 256u, 256u, 8192u, 0, pkt_ptr);
        if (rc != 0)
            return rc;

        {
            uint32_t **ar_cur_p = NULL;
            uint32_t **ar_clr_p = NULL;
            if (rec) {
                if (rec->n_ar >= 2u * T4_DRAFT_LAYERS)
                    return -39;
                ar_cur_p = &rec->ar_cur[rec->n_ar];
                ar_clr_p = &rec->ar_clr[rec->n_ar];
            }
            rc = emit_lamport_ar_with_inbox(eng, g, M_draft, ds_shape_inboxes,
                                            eng->hidden[g], eng->hidden[g], eng->p_ffn[g],
                                            0ull, 0ull, 0ull, 0ull, 0ull, local_ar_idx++, 0,
                                            rec_cur_ptr, rec_lim, ar_cur_p, ar_clr_p, pkt_ptr);
            if (rc != 0)
                return rc;
            if (rec)
                rec->n_ar++;
        }
    }

    /* Final Draft Norm + Batched Draft LM-Head (k_dspark_fc_bf16, flags=1 FP32) */
    T4KaRmsNorm *ka_dfn = (T4KaRmsNorm *)ds_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4KaRmsNorm));
    if (!ka_dfn)
        return -39;
    ka_dfn->y_out = eng->normed[g];
    ka_dfn->x_in = eng->hidden[g];
    ka_dfn->w_bf16 = cfg->ds_final_norm[g];
    ka_dfn->dim = H;
    ka_dfn->eps = T4_RMS_EPS_U32;
    ka_dfn->M_pad = M_draft;
    rc = step_emit(eng, g, T4K_RMSNORM, ka_dfn, sizeof(*ka_dfn),
                   M_draft * 256u, 256u, 32u, 0, pkt_ptr);
    if (rc != 0)
        return rc;

    DsparkFcKernarg *ka_dlm = (DsparkFcKernarg *)ds_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(DsparkFcKernarg));
    if (!ka_dlm)
        return -39;
    ka_dlm->y_ptr = eng->lm_logits[g];
    ka_dlm->w_ptr = cfg->lm_head_vram[g];
    ka_dlm->x_ptr = eng->normed[g];
    ka_dlm->M = M_draft;
    ka_dlm->N = cfg->vocab_local;
    ka_dlm->K = H;
    ka_dlm->y_stride_b = cfg->vocab_local * 4u;
    ka_dlm->w_stride_b = H * 2u;
    ka_dlm->x_stride_b = T4_ROW_BYTES;
    ka_dlm->flags = 1u;
    uint32_t n_ntiles = (cfg->vocab_local + 63u) >> 6;
    rc = step_emit(eng, g, T4K_DS_FC, ka_dlm, sizeof(*ka_dlm),
                   n_ntiles * n_m_tiles * 128u, 128u, 0u, 0, pkt_ptr);
    if (rc != 0)
        return rc;

    /* 2. Batched Markov + Confidence head (64-WG double-buffered, up to 4 seqs/launch) */
    for (uint32_t m = 0; m < mk_plan->n_active; m++) {
        uint32_t s0 = mk_plan->s0[m];
        uint32_t batch_c = mk_plan->batch_c[m];
        T4DsparkMarkovKernarg *ka_mk =
            (T4DsparkMarkovKernarg *)ds_karg_alloc(eng, g, rec, rec_cur_ptr, sizeof(T4DsparkMarkovKernarg));
        if (!ka_mk)
            return -39;
        uint64_t r_off = (uint64_t)g * eng->ds_out_rank_stride_b + (uint64_t)s0 * T4_DRAFT_K * 4u;
        ka_mk->base.draft_tokens_ptr = eng->sh_ds_out_toks + r_off;
        ka_mk->base.conf_probs_ptr = eng->sh_ds_out_conf + r_off;
        ka_mk->base.base_logits_ptr = eng->lm_logits[g] + (uint64_t)s0 * T4_DRAFT_K * cfg->vocab_local * 4u;
        ka_mk->base.markov_w1_ptr = cfg->ds_markov_w1[g];
        ka_mk->base.markov_w2_ptr = cfg->ds_markov_w2[g];
        ka_mk->base.head_hidden_ptr = eng->normed[g] + (uint64_t)s0 * T4_DRAFT_K * T4_ROW_BYTES;
        ka_mk->base.conf_w_ptr = cfg->ds_conf_w[g];
        ka_mk->base.conf_b_ptr = eng->ds_conf_b_f32[g];
        for (uint32_t r = 0; r < ng; r++) {
            if (r == 0) ka_mk->base.inbox_p0 = eng->ds_mk_inbox[r];
            else if (r == 1) ka_mk->base.inbox_p1 = eng->ds_mk_inbox[r];
            else if (r == 2) ka_mk->base.inbox_p2 = eng->ds_mk_inbox[r];
            else ka_mk->base.inbox_p3 = eng->ds_mk_inbox[r];
        }
        ka_mk->base.wg_sync_ptr = eng->ds_mk_wgsync[g];
        ka_mk->base.timeout_rec_ptr = eng->sh_ds_mk_to + (uint64_t)g * 16u;
        ka_mk->base.K = T4_DRAFT_K;
        ka_mk->base.V_local = cfg->vocab_local;
        ka_mk->base.vocab_base = g * cfg->vocab_local;
        ka_mk->base.H = H;
        ka_mk->base.last_token = mk_plan->anchors[m][0];
        ka_mk->base.my_rank = g;
        ka_mk->base.tp_size = ng;
        ka_mk->base.n_wgs = mk_nwgs;
        ka_mk->base.cur_slot_idx = mk_plan->cur_slot[m];
        ka_mk->base.clr_slot_idx = mk_plan->clr_slot[m];
        ka_mk->base.poll_limit = DSPARK_DEFAULT_POLL_LIMIT;
        ka_mk->base.reserved = batch_c;
        for (uint32_t b = 0; b < MM_T4_MK_MAX_SEQS; b++)
            ka_mk->last_tokens[b] = mk_plan->anchors[m][b];
        if (rec) {
            if (rec->n_mk >= T4_DS_MAX_MK_GROUPS)
                return -39;
            rec->mk_ka[rec->n_mk++] = ka_mk;
        }
        rc = step_emit(eng, g, T4K_DS_MARKOV, ka_mk, sizeof(*ka_mk),
                       mk_nwgs * 128u, 128u, MM_T4_MK_LDS_BYTES, ENG_FENCE_SYS, pkt_ptr);
        if (rc != 0)
            return rc;
    }

    if (out_pkts)
        *out_pkts = pkt_idx;
    return 0;
}

int t4_engine_exec_batched_draft(T4Engine *eng, T4Runtime *rt,
                                 const uint32_t *slots, uint32_t n_seqs) {
    if (!eng || !eng->initialized || !rt || !slots)
        return -1;
    if (!eng->cfg.enable_dspark || n_seqs == 0)
        return 0;
    if (n_seqs > eng->cfg.max_reqs)
        return -2;

    const T4EngineConfig *cfg = &eng->cfg;
    uint32_t ng = cfg->n_gpus;
    uint32_t v_total = ng * cfg->vocab_local;
    uint32_t H = cfg->hidden;
    uint32_t kv_dim = cfg->kv_per_gpu * T4_HEAD_DIM;
    uint32_t d_slots = cfg->draft_ring_slots ? cfg->draft_ring_slots : T4_DRAFT_WINDOW;
    uint32_t d_mask = d_slots - 1u;
    uint32_t aux_slots = cfg->aux_ring_slots ? cfg->aux_ring_slots : 4096u;
    uint32_t aux_mask = aux_slots - 1u;
    uint32_t M_draft = n_seqs * T4_DRAFT_K;
    uint32_t ds_ar_shape = n_seqs - 1u;
    if (M_draft > cfg->max_rows || ds_ar_shape >= eng->ds_ar_n_shapes)
        return -3;
    uint64_t ds_shape_inboxes[T4_MAX_GPUS];
    uint64_t ds_shape_off = eng->ds_ar_shape_off[ds_ar_shape];
    for (uint32_t r = 0u; r < ng; r++)
        ds_shape_inboxes[r] = eng->ds_ar_inbox[r] + ds_shape_off;
    int rc;

    /* Reject out-of-range anchor tokens before embedding or Markov table reads. */
    if (v_total > 0u) {
        for (uint32_t s = 0; s < n_seqs; s++) {
            const T4SeqState *seq = &rt->seqs[slots[s]];
            if (seq->state == T4_SEQ_DECODING && seq->pending_anchor >= v_total) {
                eng_log_phase(eng, "draft_bad_anchor", slots[s], seq->pending_anchor, -26);
                return -26;
            }
        }
    }

    /* Ensure draft RoPE cos/sin tables cover every sequence position in this round. */
    uint32_t max_pos_needed = 0u;
    for (uint32_t s = 0; s < n_seqs; s++) {
        const T4SeqState *seq = &rt->seqs[slots[s]];
        if (seq->state == T4_SEQ_DECODING && seq->seq_len + T4_DRAFT_K > max_pos_needed)
            max_pos_needed = seq->seq_len + T4_DRAFT_K;
    }
    eng_ensure_ds_rope_pos(eng, max_pos_needed);

    /* 0. Project any unprojected committed aux rows across ALL active sequences in a
     *    single batched pass (indirect aux row pointers + mixed-slot RoPE scatter).
     *    The final (and in steady state, ONLY) Phase-0 chunk flows straight into
     *    Phase 1 + Phase 2 on the same AQL stream with ZERO intermediate sync_all(). */
    eng_log_phase(eng, "draft_phase0_begin", n_seqs, M_draft, 0);
    uint32_t p_lo[T4_MAX_REQS];
    uint32_t p_end[T4_MAX_REQS];
    uint32_t total_rem = 0u;
    for (uint32_t s = 0; s < n_seqs; s++) {
        uint32_t slot = slots[s];
        const T4SeqState *seq = &rt->seqs[slot];
        if (seq->state != T4_SEQ_DECODING || seq->draft_projected_end >= seq->seq_len) {
            p_lo[s] = seq->seq_len;
            p_end[s] = seq->seq_len;
            continue;
        }
        uint32_t lo = seq->draft_projected_end;
        if (seq->seq_len > d_slots && lo < seq->seq_len - d_slots)
            lo = seq->seq_len - d_slots;
        if (lo < seq->draft_ring_oldest)
            lo = seq->draft_ring_oldest;
        p_lo[s] = lo;
        p_end[s] = seq->seq_len;
        if (p_end[s] > p_lo[s])
            total_rem += p_end[s] - p_lo[s];
    }

    for (uint32_t g = 0; g < ng; g++) {
        eng->karg_cur[g] = eng->karg_base[g];
        for (uint32_t s = 0; s < n_seqs; s++) {
            uint32_t slot = slots[s];
            const T4SeqState *seq = &rt->seqs[slot];
            uint32_t rid = (seq->draft_ring_id < cfg->n_draft_leases) ? seq->draft_ring_id : 0u;
            for (uint32_t dl = 0; dl < T4_DRAFT_LAYERS; dl++) {
                uint64_t lease_off = (uint64_t)rid * eng->ds_ring_lease_stride_b +
                                     (uint64_t)dl * eng->ds_ring_layer_stride_b;
                volatile uint64_t *ktab = (volatile uint64_t *)(uintptr_t)eng->vram_ds_ring_ktab[g][dl];
                volatile uint64_t *vtab = (volatile uint64_t *)(uintptr_t)eng->vram_ds_ring_vtab[g][dl];
                ktab[slot] = eng->ds_ring_k[g] + lease_off;
                vtab[slot] = eng->ds_ring_v[g] + lease_off;
            }
        }
    }

    /* Publish Phase-1 query embeddings, query positions, and per-layer T4DsparkSeqDesc
     * into disjoint vram_meta slices so the final Phase-0 chunk needs no host sync. */
    for (uint32_t g = 0; g < ng; g++) {
        volatile uint32_t *tok_ids = (volatile uint32_t *)(uintptr_t)eng->vram_tok_ids[g];
        volatile uint32_t *q_pos = (volatile uint32_t *)(uintptr_t)eng->vram_ds_pos[g];
        for (uint32_t s = 0; s < n_seqs; s++) {
            uint32_t slot = slots[s];
            const T4SeqState *seq = &rt->seqs[slot];
            for (uint32_t k = 0; k < T4_DRAFT_K; k++) {
                uint32_t r = s * T4_DRAFT_K + k;
                tok_ids[r] = (k == 0) ? seq->pending_anchor : DSPARK_NOISE_TOKEN;
                q_pos[r] = seq->seq_len + k;
            }
        }
        for (uint32_t dl = 0; dl < T4_DRAFT_LAYERS; dl++) {
            volatile T4DsparkSeqDesc *descs =
                (volatile T4DsparkSeqDesc *)(uintptr_t)eng->vram_ds_seq_descs[g][dl];
            for (uint32_t s = 0; s < n_seqs; s++) {
                uint32_t slot = slots[s];
                const T4SeqState *seq = &rt->seqs[slot];
                uint32_t rid = (seq->draft_ring_id < cfg->n_draft_leases) ? seq->draft_ring_id : 0u;
                uint64_t lease_off = (uint64_t)rid * eng->ds_ring_lease_stride_b +
                                     (uint64_t)dl * eng->ds_ring_layer_stride_b;
                descs[s].k_ring_ptr = eng->ds_ring_k[g] + lease_off;
                descs[s].v_ring_ptr = eng->ds_ring_v[g] + lease_off;
                descs[s].valid_ctx_start = seq->draft_ring_oldest;
                descs[s].ctx_len = (seq->state == T4_SEQ_DECODING) ? seq->seq_len : seq->draft_projected_end;
                descs[s].query_start_pos = seq->seq_len;
                descs[s].seq_active = (seq->state == T4_SEQ_DECODING) ? 1u : 0u;
            }
        }
    }

    eng_zero((void *)(uintptr_t)eng->sh_timeout_rec, 64u);
    eng_zero((void *)(uintptr_t)eng->sh_ds_mk_to, 64u);

    if (total_rem > 0u) {
        while (total_rem > 0u) {
            uint32_t chunk = 0u;
            for (uint32_t s = 0; s < n_seqs && chunk < cfg->max_rows; s++) {
                uint32_t slot = slots[s];
                while (p_lo[s] < p_end[s] && chunk < cfg->max_rows) {
                    uint32_t pos = p_lo[s]++;
                    uint32_t ring_pos = pos & aux_mask;
                    for (uint32_t g = 0; g < ng; g++) {
                        volatile uint32_t *c_pos = (volatile uint32_t *)(uintptr_t)eng->vram_ds_ctx_pos[g];
                        volatile uint32_t *c_slots = (volatile uint32_t *)(uintptr_t)eng->vram_ds_slots[g];
                        volatile uint64_t *c_ptrs = (volatile uint64_t *)(uintptr_t)eng->vram_ds_aux_ptrs[g];
                        c_pos[chunk] = pos;
                        c_slots[chunk] = slot;
                        c_ptrs[chunk] = eng->aux_rings[g] + (uint64_t)slot * eng->aux_ring_stride_b +
                                        (uint64_t)ring_pos * 5u * T4_ROW_BYTES;
                    }
                    chunk++;
                    total_rem--;
                }
            }
            uint32_t c_mtiles = (chunk + 15u) >> 4;
            eng_flush_vram_writes(eng->vram_meta, ng);

            for (uint32_t g = 0; g < ng; g++) {
                /* Batched indirect FC projection: BF16 [chunk, 5*H] -> FP32 [chunk, H], then hidden_norm -> BF16 */
                DsparkFcKernarg *ka_fc = (DsparkFcKernarg *)karg_alloc(eng, g, sizeof(DsparkFcKernarg));
                ka_fc->y_ptr = eng->ds_ctx_fc[g];
                ka_fc->w_ptr = cfg->ds_fc[g];
                ka_fc->x_ptr = eng->vram_ds_aux_ptrs[g];
                ka_fc->M = chunk;
                ka_fc->N = H;
                ka_fc->K = 5u * H;
                ka_fc->y_stride_b = T4_RES_BYTES;
                ka_fc->w_stride_b = 5u * T4_ROW_BYTES;
                ka_fc->x_stride_b = 5u * T4_ROW_BYTES;
                ka_fc->flags = 3u; /* bit0=FP32 out, bit1=indirect x_row_ptrs */
                rc = eng_emit(eng, g, T4K_DS_FC, ka_fc, sizeof(*ka_fc),
                              ((H + 63u) >> 6) * c_mtiles * 128u, 128u, 0u, ENG_FENCE_SYS);
                if (rc != 0)
                    return rc;

                T4KaRmsNorm *ka_hn = (T4KaRmsNorm *)karg_alloc(eng, g, sizeof(T4KaRmsNorm));
                ka_hn->y_out = eng->ds_ctx_norm[g];
                ka_hn->x_in = eng->ds_ctx_fc[g];
                ka_hn->w_bf16 = cfg->ds_hidden_norm[g];
                ka_hn->dim = H;
                ka_hn->eps = T4_RMS_EPS_U32;
                ka_hn->M_pad = chunk;
                rc = eng_emit(eng, g, T4K_RMSNORM, ka_hn, sizeof(*ka_hn), chunk * 256u, 256u, 32u, ENG_FENCE_NOREL);
                if (rc != 0)
                    return rc;

                /* Per-layer K/V proj + mixed-slot Mode-0 RoPE scatter into each sequence's ring */
                for (uint32_t dl = 0; dl < T4_DRAFT_LAYERS; dl++) {
                    const T4DraftLayerPtrs *dlp = eng->ops.get_draft_layer(eng->ops.ctx, g, dl);
                    if (!dlp)
                        return -11;

                    T4KaMxfp8Linear *ka_ck = (T4KaMxfp8Linear *)karg_alloc(eng, g, sizeof(T4KaMxfp8Linear));
                    ka_ck->out = eng->ds_ctx_k[g]; ka_ck->w = dlp->k_proj_w; ka_ck->s = dlp->k_proj_s;
                    ka_ck->x = eng->ds_ctx_norm[g]; ka_ck->N = kv_dim; ka_ck->K = H; ka_ck->M_pad = chunk;
                    rc = eng_emit(eng, g, T4K_GEMM_LIN_PK, ka_ck, sizeof(*ka_ck),
                                  (kv_dim / 16u) * c_mtiles * 256u, 256u, 8192u, ENG_FENCE_AGENT);
                    if (rc != 0)
                        return rc;

                    T4KaMxfp8Linear *ka_cv = (T4KaMxfp8Linear *)karg_alloc(eng, g, sizeof(T4KaMxfp8Linear));
                    ka_cv->out = eng->ds_ctx_v[g]; ka_cv->w = dlp->v_proj_w; ka_cv->s = dlp->v_proj_s;
                    ka_cv->x = eng->ds_ctx_norm[g]; ka_cv->N = kv_dim; ka_cv->K = H; ka_cv->M_pad = chunk;
                    rc = eng_emit(eng, g, T4K_GEMM_LIN_PK, ka_cv, sizeof(*ka_cv),
                                  (kv_dim / 16u) * c_mtiles * 256u, 256u, 8192u, ENG_FENCE_AGENT);
                    if (rc != 0)
                        return rc;

                    DsparkRopeRingKernarg *ka_cr = (DsparkRopeRingKernarg *)karg_alloc(eng, g, sizeof(DsparkRopeRingKernarg));
                    ka_cr->q_out_ptr = eng->vram_ds_slots[g];
                    ka_cr->k_out_ptr = eng->vram_ds_ring_ktab[g][dl];
                    ka_cr->v_out_ptr = eng->vram_ds_ring_vtab[g][dl];
                    ka_cr->k_in_ptr = eng->ds_ctx_k[g];
                    ka_cr->v_in_ptr = eng->ds_ctx_v[g];
                    ka_cr->q_norm_w_ptr = dlp->k_norm;
                    ka_cr->k_norm_w_ptr = dlp->k_norm;
                    ka_cr->cos_tab_ptr = eng->ds_cos_tab[g];
                    ka_cr->sin_tab_ptr = eng->ds_sin_tab[g];
                    ka_cr->pos_ptr = eng->vram_ds_ctx_pos[g];
                    ka_cr->M = chunk;
                    ka_cr->n_q = cfg->q_per_gpu;
                    ka_cr->n_kv = cfg->kv_per_gpu;
                    ka_cr->ring_mask = d_mask;
                    ka_cr->flags = 0u;
                    rc = eng_emit(eng, g, T4K_DS_ROPE_RING, ka_cr, sizeof(*ka_cr),
                                  chunk * cfg->kv_per_gpu * 32u, 32u, 0u, ENG_FENCE_AGENT);
                    if (rc != 0)
                        return rc;
                }
            }
            if (total_rem > 0u) {
                /* More Phase-0 chunks remain: flush + sync before reusing ds_ctx_* scratch. */
                eng_flush_vram_writes(eng->karg_base, ng);
                if (eng->ops.sync_all(eng->ops.ctx) != 0) {
                    eng_log_phase(eng, "draft_phase0_end", chunk, total_rem, -19);
                    return -19;
                }
                for (uint32_t g = 0; g < ng; g++)
                    eng->karg_cur[g] = eng->karg_base[g];
            }
        }
    } else {
        eng_flush_vram_writes(eng->vram_meta, ng);
    }
    eng_log_phase(eng, "draft_phase0_end", n_seqs, M_draft, 0);

    /* 1+2. Batched draft backbone (5 layers + FC lm_head) + 64-WG Markov head via
     *      per-n_seqs AQL command replay IB cache (patching AR phase + Markov slots/anchors). */
    eng_log_phase(eng, "draft_phase1_enq_begin", n_seqs, M_draft, 0);
    uint32_t max_ctx_len = 0u;
    for (uint32_t s = 0; s < n_seqs; s++) {
        const T4SeqState *seq = &rt->seqs[slots[s]];
        if (seq->state == T4_SEQ_DECODING && seq->seq_len > max_ctx_len)
            max_ctx_len = seq->seq_len;
    }
    uint32_t ds_splits = (max_ctx_len > 0u && eng->kdesc[0][T4K_DS_ATTN_MERGE].valid)
                             ? MM_DS_ATTN_SPLITS
                             : 1u;
    uint32_t ds_ar_base = eng->ds_ar_call_idx[ds_ar_shape];

    uint32_t useful_wgs = (cfg->vocab_local + 127u) >> 7;
    uint32_t mk_nwgs = (ng == 1u) ? 1u :
        ((useful_wgs == 0u) ? 1u : ((useful_wgs < MM_T4_MK_NWGS) ? useful_wgs : MM_T4_MK_NWGS));
    T4DsMkPlan mk_plan;
    eng_zero(&mk_plan, sizeof(mk_plan));
    for (uint32_t s0 = 0, grp = 0; s0 < n_seqs; s0 += MM_T4_MK_MAX_SEQS, grp++) {
        uint32_t batch_c = n_seqs - s0;
        if (batch_c > MM_T4_MK_MAX_SEQS)
            batch_c = MM_T4_MK_MAX_SEQS;
        uint32_t any_active = 0u;
        uint32_t anchors[MM_T4_MK_MAX_SEQS];
        for (uint32_t b = 0; b < MM_T4_MK_MAX_SEQS; b++)
            anchors[b] = 0u;
        for (uint32_t b = 0; b < batch_c; b++) {
            const T4SeqState *seq = &rt->seqs[slots[s0 + b]];
            if (seq->state == T4_SEQ_DECODING) {
                any_active = 1u;
                anchors[b] = seq->pending_anchor;
            }
        }
        if (!any_active)
            continue;
        if (mk_plan.n_active >= T4_DS_MAX_MK_GROUPS)
            return -39;
        uint32_t m = mk_plan.n_active++;
        mk_plan.batch_mask |= (1u << grp);
        mk_plan.s0[m] = s0;
        mk_plan.batch_c[m] = batch_c;
        t4_next_markov_slot(rt, &mk_plan.cur_slot[m], &mk_plan.clr_slot[m]);
        for (uint32_t b = 0; b < MM_T4_MK_MAX_SEQS; b++)
            mk_plan.anchors[m][b] = anchors[b];
    }

    if (eng->ds_ib_cache) {
        T4DsIbCache *dcache = (T4DsIbCache *)eng->ds_ib_cache;
        T4DsIbSlot *hit = NULL;
        for (uint32_t si = 0; si < T4_DS_IB_CACHE_SLOTS; si++) {
            T4DsIbSlot *sl = &dcache->slots[si];
            if (sl->valid && sl->n_seqs == n_seqs && sl->ds_splits == ds_splits &&
                sl->mk_batch_mask == mk_plan.batch_mask) {
                hit = sl;
                break;
            }
        }
        if (hit) {
            int ar_dirty = (ng > 1u && (uint8_t)(ds_ar_base % 3u) != hit->ar_phase);
            uint32_t msg_bytes = H * M_draft * 4u;
            for (uint32_t g = 0; g < ng; g++) {
                T4DsIbGpuRec *rec = &hit->gpu[g];
                if (rec->n_ar != 2u * T4_DRAFT_LAYERS || rec->n_mk != mk_plan.n_active)
                    return -38;
                if (ar_dirty) {
                    for (uint32_t i = 0; i < rec->n_ar; i++) {
                        uint32_t c_idx = ds_ar_base + i;
                        *(volatile uint32_t *)rec->ar_cur[i] = ((c_idx % 3u) * 4u * msg_bytes);
                        *(volatile uint32_t *)rec->ar_clr[i] = (((c_idx + 2u) % 3u) * 4u * msg_bytes);
                    }
                }
                for (uint32_t m = 0; m < rec->n_mk; m++) {
                    T4DsparkMarkovKernarg *ka_mk = rec->mk_ka[m];
                    *(volatile uint32_t *)((uintptr_t)ka_mk + offsetof(T4DsparkMarkovKernarg, base.last_token)) =
                        mk_plan.anchors[m][0];
                    *(volatile uint32_t *)((uintptr_t)ka_mk + offsetof(T4DsparkMarkovKernarg, base.cur_slot_idx)) =
                        mk_plan.cur_slot[m];
                    *(volatile uint32_t *)((uintptr_t)ka_mk + offsetof(T4DsparkMarkovKernarg, base.clr_slot_idx)) =
                        mk_plan.clr_slot[m];
                    for (uint32_t b = 0; b < MM_T4_MK_MAX_SEQS; b++) {
                        *(volatile uint32_t *)((uintptr_t)ka_mk +
                                               offsetof(T4DsparkMarkovKernarg, last_tokens) + b * 4u) =
                            mk_plan.anchors[m][b];
                    }
                }
            }
            if (ar_dirty)
                hit->ar_phase = (uint8_t)(ds_ar_base % 3u);
            hit->last_use = ++dcache->use_clock;
            eng_flush_vram_writes(eng->karg_base, ng);
            for (uint32_t g = 0; g < ng; g++)
                eng->ops.enqueue_ib(eng->ops.ctx, g, hit->gpu[g].ib_va, hit->gpu[g].ib_dw);
            eng->stat_ds_ib_hits++;
        } else {
            T4DsIbSlot *sl = &dcache->slots[0];
            for (uint32_t si = 0; si < T4_DS_IB_CACHE_SLOTS; si++) {
                if (!dcache->slots[si].valid) {
                    sl = &dcache->slots[si];
                    break;
                }
                if (dcache->slots[si].last_use < sl->last_use)
                    sl = &dcache->slots[si];
            }
            sl->valid = 0u;
            for (uint32_t g = 0; g < ng; g++) {
                T4DsIbGpuRec *rec = &sl->gpu[g];
                rec->ib_dw = 0u;
                rec->n_ar = 0u;
                rec->n_mk = 0u;
                eng->ops.ib_begin(eng->ops.ctx, g, rec->ib_va, T4_DS_IB_MAX_BYTES);
                uint32_t pkts = 0u;
                rc = t4_emit_draft_p12_gpu(eng, g, n_seqs, ds_splits, ds_ar_base,
                                           ds_shape_inboxes, &mk_plan, mk_nwgs, rec, &pkts);
                uint32_t dw = eng->ops.ib_end(eng->ops.ctx, g);
                if (rc != 0)
                    return rc;
                if (dw == 0u || dw != pkts * 16u)
                    return -38;
                rec->ib_dw = dw;
            }
            sl->valid = 1u;
            sl->ar_phase = (uint8_t)(ds_ar_base % 3u);
            sl->n_seqs = n_seqs;
            sl->ds_splits = ds_splits;
            sl->mk_batch_mask = mk_plan.batch_mask;
            sl->last_use = ++dcache->use_clock;
            eng_flush_vram_writes(eng->karg_base, ng);
            for (uint32_t g = 0; g < ng; g++)
                eng->ops.enqueue_ib(eng->ops.ctx, g, sl->gpu[g].ib_va, sl->gpu[g].ib_dw);
            eng->stat_ds_ib_misses++;
        }
    } else {
        for (uint32_t g = 0; g < ng; g++) {
            rc = t4_emit_draft_p12_gpu(eng, g, n_seqs, ds_splits, ds_ar_base,
                                       ds_shape_inboxes, &mk_plan, mk_nwgs, NULL, NULL);
            if (rc != 0)
                return rc;
        }
        eng_flush_vram_writes(eng->karg_base, ng);
    }

    eng->ds_ar_call_idx[ds_ar_shape] = ds_ar_base + 2u * T4_DRAFT_LAYERS;
    eng_log_phase(eng, "draft_phase1_enq_done", n_seqs, M_draft, 0);
    eng_log_phase(eng, "draft_phase2_enq_begin", n_seqs, M_draft, 0);
    (void)aux_mask;
    if (eng->ops.sync_all(eng->ops.ctx) != 0) {
        eng_log_phase(eng, "draft_phase12_sync_end", n_seqs, M_draft, -20);
        return -20;
    }

    const volatile uint32_t *tos = (const volatile uint32_t *)(uintptr_t)eng->sh_timeout_rec;
    const volatile uint32_t *mk_to = (const volatile uint32_t *)(uintptr_t)eng->sh_ds_mk_to;
    for (uint32_t g = 0; g < ng; g++) {
        if (tos[g * 4u] != 0) {
            eng_log_phase(eng, "draft_phase12_sync_end", g, tos[g * 4u], -22);
            return -22;
        }
        if (mk_to[g * 4u] != 0) {
            eng_log_phase(eng, "draft_phase12_sync_end", g, mk_to[g * 4u + 3u], -23);
            return -23;
        }
    }

    /* Copy drafted tokens from rank 0's private slice, verify cross-rank agreement and range,
     * and commit draft_projected_end only after the GPU draft pass succeeded. */
    const volatile uint32_t *r0_toks = (const volatile uint32_t *)(uintptr_t)eng->sh_ds_out_toks;
    for (uint32_t s = 0; s < n_seqs; s++) {
        uint32_t slot = slots[s];
        T4SeqState *seq = &rt->seqs[slot];
        if (seq->state != T4_SEQ_DECODING)
            continue;
        for (uint32_t k = 0; k < T4_DRAFT_K; k++) {
            uint32_t tok = r0_toks[s * T4_DRAFT_K + k];
            for (uint32_t g = 1u; g < ng; g++) {
                const volatile uint32_t *rg_toks =
                    (const volatile uint32_t *)(uintptr_t)(eng->sh_ds_out_toks + (uint64_t)g * eng->ds_out_rank_stride_b);
                if (rg_toks[s * T4_DRAFT_K + k] != tok) {
                    eng_log_phase(eng, "draft_phase12_sync_end", g, tok, -24);
                    return -24;
                }
            }
            if (v_total > 0u && tok >= v_total) {
                eng_log_phase(eng, "draft_phase12_sync_end", s, tok, -25);
                return -25;
            }
            seq->draft_toks[k] = tok;
        }
        if (seq->draft_projected_end < seq->seq_len)
            t4_mark_draft_projected(rt, slot, seq->seq_len);
    }
    eng_log_phase(eng, "draft_phase12_sync_end", n_seqs, M_draft, 0);
    return 0;
}
