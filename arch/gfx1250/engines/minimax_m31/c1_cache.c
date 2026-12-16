/*
 * c1_cache.c - Freestanding multi-slot prefix cache manager, slot switcher, and D2D copy
 */
#include "c1_cache.h"
#include "chunk_packet.h"

static uint32_t c1_lcp(const uint32_t *a, uint32_t a_len,
                       const uint32_t *b, uint32_t b_len) {
    uint32_t n = (a_len < b_len) ? a_len : b_len;
    uint32_t i = 0u;
    while (i < n && a[i] == b[i])
        i++;
    return i;
}

static uint32_t c1_pick_victim(const C1Cache *c, uint32_t exclude_slot) {
    uint32_t best = 0u;
    int have = 0;
    for (uint32_t s = 0u; s < c->n_slots; s++) {
        if (s == exclude_slot)
            continue;
        if (c->slots[s].valid == 0u)
            return s;
        if (!have || c->slots[s].last_used < c->slots[best].last_used) {
            best = s;
            have = 1;
        }
    }
    return have ? best : 0u;
}

static void c1_clear_slot(C1CacheSlot *s) {
    s->valid = 0u;
    s->aux_valid_lo = 0u;
    s->ds_ring_lo = 0u;
    s->ds_ring_valid = 0u;
    s->ds_pending_ctx_start = 0u;
    s->ds_pending_ctx_count = 0u;
    s->in_prefill = 0u;
}

static uint32_t c1_slot_aux_lo(const C1CacheSlot *s) {
    uint32_t wrap = (s->valid > C1_AUX_RING_SLOTS) ? (s->valid - C1_AUX_RING_SLOTS) : 0u;
    uint32_t lo = (s->aux_valid_lo > wrap) ? s->aux_valid_lo : wrap;
    return (lo <= s->valid) ? lo : s->valid;
}

static uint32_t c1_slot_ds_lo(const C1CacheSlot *s, uint32_t ds_valid) {
    uint32_t wrap = (ds_valid > C1_DSPARK_WINDOW) ? (ds_valid - C1_DSPARK_WINDOW) : 0u;
    uint32_t lo = (s->ds_ring_lo > wrap) ? s->ds_ring_lo : wrap;
    return (lo <= ds_valid) ? lo : ds_valid;
}

int c1_cache_init(C1Cache *c, uint32_t *token_storage, uint32_t n_slots, uint32_t max_seq) {
    if (!c || !token_storage || n_slots == 0u || n_slots > C1_MAX_CACHE_SLOTS || max_seq == 0u)
        return -1;
    c->n_slots = n_slots;
    c->max_seq = max_seq;
    c->active_slot = 0u;
    c->clock = 0u;
    for (uint32_t s = 0u; s < C1_MAX_CACHE_SLOTS; s++) {
        c->slots[s].tokens = (s < n_slots) ? (token_storage + (uint64_t)s * max_seq) : (uint32_t *)0;
        c1_clear_slot(&c->slots[s]);
        c->slots[s].last_used = 0u;
    }
    return 0;
}

void c1_cache_flush(C1Cache *c) {
    if (!c)
        return;
    c->active_slot = 0u;
    c->clock = 0u;
    for (uint32_t s = 0u; s < c->n_slots; s++) {
        c1_clear_slot(&c->slots[s]);
        c->slots[s].last_used = 0u;
    }
}

int c1_cache_plan(const C1Cache *c, const uint32_t *prompt, uint32_t prompt_len,
                  int has_dspark, int allow_d2d_copy, C1CachePlan *out) {
    if (!c || !prompt || prompt_len == 0u || prompt_len > c->max_seq || !out)
        return -1;

    uint32_t wrap_lo = (prompt_len > C1_AUX_RING_SLOTS) ? (prompt_len - C1_AUX_RING_SLOTS) : 0u;
    out->slot = 0u;
    out->hit = 0u;
    out->computed = prompt_len;
    out->copy_from_slot = C1_NO_COPY;
    out->copy_kv_tokens = 0u;
    out->copy_aux_lo = 0u;
    out->copy_aux_hi = 0u;
    out->copy_ds_lo = 0u;
    out->copy_ds_hi = 0u;
    out->keep_ds_ring_valid = 0u;
    out->post_aux_valid_lo = wrap_lo;
    out->post_ds_ring_lo = 0u;
    out->switched = 0;

    /* Always recompute at least the last prompt token so final logits are produced. */
    uint32_t max_hit = (prompt_len > 1u) ? (prompt_len - 1u) : 0u;
    uint32_t need_lo = (prompt_len > C1_DSPARK_WINDOW) ? (prompt_len - C1_DSPARK_WINDOW) : 0u;
    uint32_t best_s = 0u;
    uint32_t best_lcp = 0u;
    uint32_t best_eff_hit = 0u;
    uint32_t best_kds = 0u;
    int found = 0;

    for (uint32_t s = 0u; s < c->n_slots; s++) {
        if (c->slots[s].valid == 0u || c->slots[s].in_prefill != 0u)
            continue;
        uint32_t lcp = c1_lcp(c->slots[s].tokens, c->slots[s].valid, prompt, max_hit);
        if (lcp == 0u)
            continue;
        uint32_t eff = lcp;
        uint32_t kds = 0u;
        if (has_dspark && eff > need_lo) {
            uint32_t sv = c->slots[s].valid;
            uint32_t sds = (c->slots[s].ds_ring_valid <= sv) ? c->slots[s].ds_ring_valid : sv;
            uint32_t dlo = c1_slot_ds_lo(&c->slots[s], sds);
            uint32_t alo = c1_slot_aux_lo(&c->slots[s]);
            if (sds > need_lo && dlo <= need_lo)
                kds = (eff < sds) ? eff : sds;
            uint32_t aneed = (kds > need_lo) ? kds : need_lo;
            if (eff > aneed && alo > aneed) {
                eff = need_lo;
                kds = 0u;
            }
        }
        int better = !found || (eff > best_eff_hit);
        if (!better && eff == best_eff_hit) {
            if (lcp > best_lcp)
                better = 1;
            else if (lcp == best_lcp) {
                if (kds > best_kds)
                    better = 1;
                else if (kds == best_kds) {
                    int cont_cur = (c->slots[s].valid == lcp);
                    int cont_best = (c->slots[best_s].valid == best_lcp);
                    if (cont_cur != cont_best)
                        better = cont_cur;
                    else if (c->slots[s].last_used > c->slots[best_s].last_used)
                        better = 1;
                }
            }
        }
        if (better) {
            best_s = s;
            best_lcp = lcp;
            best_eff_hit = eff;
            best_kds = kds;
            found = 1;
        }
    }

    if (!found) {
        out->slot = (c->n_slots == 1u) ? 0u : c1_pick_victim(c, C1_NO_COPY);
        out->hit = 0u;
        out->computed = prompt_len;
        out->copy_from_slot = C1_NO_COPY;
        out->keep_ds_ring_valid = 0u;
        out->post_aux_valid_lo = wrap_lo;
        out->post_ds_ring_lo = 0u;
        out->switched = (out->slot != c->active_slot) ? 1 : 0;
        return 0;
    }

    const C1CacheSlot *src = &c->slots[best_s];
    uint32_t src_valid = src->valid;
    uint32_t src_ds_valid = (src->ds_ring_valid <= src_valid) ? src->ds_ring_valid : src_valid;
    uint32_t src_ds_lo = c1_slot_ds_lo(src, src_ds_valid);
    uint32_t src_aux_lo = c1_slot_aux_lo(src);
    uint32_t tail_lost = (src_valid > best_lcp) ? (src_valid - best_lcp) : 0u;
    int has_free = 0;
    for (uint32_t s = 0u; s < c->n_slots; s++) {
        if (s != best_s && c->slots[s].valid == 0u && c->slots[s].in_prefill == 0u) {
            has_free = 1;
            break;
        }
    }
    int deep_branch = (c->n_slots > 1u) &&
                      ((tail_lost > C1_BRANCH_TAIL_THRESHOLD) || (has_free && tail_lost > 16u));

    if (deep_branch && !allow_d2d_copy) {
        out->slot = c1_pick_victim(c, best_s);
        out->hit = 0u;
        out->computed = prompt_len;
        out->copy_from_slot = C1_NO_COPY;
        out->keep_ds_ring_valid = 0u;
        out->post_aux_valid_lo = wrap_lo;
        out->post_ds_ring_lo = 0u;
        out->switched = (out->slot != c->active_slot) ? 1 : 0;
        return 0;
    }

    uint32_t target = deep_branch ? c1_pick_victim(c, best_s) : best_s;
    uint32_t hit = best_lcp;
    uint32_t keep_ds = 0u;

    if (has_dspark) {
        if (hit > need_lo) {
            if (src_ds_valid > need_lo && src_ds_lo <= need_lo) {
                keep_ds = (hit < src_ds_valid) ? hit : src_ds_valid;
            }
            uint32_t aux_need_lo = (keep_ds > need_lo) ? keep_ds : need_lo;
            /* If the source physical aux ring no longer retains rows back to aux_need_lo,
             * clamp hit to need_lo so prefill freshly populates all min(prompt_len, 4096)
             * aux and draft ring rows. Logical draft attention window stays strictly 4096. */
            if (hit > aux_need_lo && src_aux_lo > aux_need_lo) {
                hit = need_lo;
                keep_ds = 0u;
            }
        } else {
            /* Prefill recomputes >= 4096 rows, replacing the entire draft window. */
            keep_ds = 0u;
        }
    }

    out->slot = target;
    out->hit = hit;
    out->computed = prompt_len - hit;
    out->keep_ds_ring_valid = keep_ds;
    out->switched = (target != c->active_slot) ? 1 : 0;

    if (deep_branch) {
        if (hit > 0u) {
            out->copy_from_slot = best_s;
            out->copy_kv_tokens = hit;
            if (has_dspark) {
                if (keep_ds > need_lo) {
                    out->copy_ds_lo = need_lo;
                    out->copy_ds_hi = keep_ds;
                    out->post_ds_ring_lo = need_lo;
                } else {
                    out->post_ds_ring_lo = 0u;
                }
                /* Copy intact source aux rows up to C1_AUX_COPY_MAX (never below src_aux_lo
                 * or wrap_lo). The child inherits ONLY the actually copied interval plus
                 * newly prefilled [hit .. prompt_len). */
                uint32_t want_lo = (hit > C1_AUX_COPY_MAX) ? (hit - C1_AUX_COPY_MAX) : 0u;
                uint32_t aux_copy_start = src_aux_lo;
                if (want_lo > aux_copy_start)
                    aux_copy_start = want_lo;
                if (wrap_lo > aux_copy_start)
                    aux_copy_start = wrap_lo;
                if (aux_copy_start < hit) {
                    out->copy_aux_lo = aux_copy_start;
                    out->copy_aux_hi = hit;
                    out->post_aux_valid_lo = aux_copy_start;
                } else {
                    out->post_aux_valid_lo = (hit > wrap_lo) ? hit : wrap_lo;
                }
            } else {
                out->post_aux_valid_lo = (hit > wrap_lo) ? hit : wrap_lo;
                out->post_ds_ring_lo = 0u;
            }
        } else {
            out->copy_from_slot = C1_NO_COPY;
            out->post_aux_valid_lo = wrap_lo;
            out->post_ds_ring_lo = 0u;
        }
    } else {
        out->copy_from_slot = C1_NO_COPY;
        out->post_ds_ring_lo = (keep_ds > 0u) ? src_ds_lo : 0u;
        if (hit > 0u && src_aux_lo <= hit) {
            out->post_aux_valid_lo = (src_aux_lo > wrap_lo) ? src_aux_lo : wrap_lo;
        } else {
            out->post_aux_valid_lo = (hit > wrap_lo) ? hit : wrap_lo;
        }
    }
    return 0;
}

void c1_cache_begin_prefill(C1Cache *c, const C1CachePlan *plan) {
    if (!c || !plan || plan->slot >= c->n_slots)
        return;
    C1CacheSlot *dst = &c->slots[plan->slot];
    c1_clear_slot(dst);
    dst->in_prefill = 1u;
}

void c1_cache_commit_prefill(C1Cache *c, const C1CachePlan *plan,
                             const uint32_t *prompt, uint32_t prompt_len) {
    if (!c || !plan || !prompt || plan->slot >= c->n_slots || prompt_len > c->max_seq)
        return;
    C1CacheSlot *dst = &c->slots[plan->slot];
    uint32_t copy_start = (plan->copy_from_slot == C1_NO_COPY) ? plan->hit : 0u;
    for (uint32_t i = copy_start; i < prompt_len; i++)
        dst->tokens[i] = prompt[i];
    dst->valid = prompt_len;
    dst->aux_valid_lo = (plan->post_aux_valid_lo <= prompt_len) ? plan->post_aux_valid_lo : prompt_len;
    dst->ds_ring_valid = plan->keep_ds_ring_valid;
    dst->ds_ring_lo = (plan->post_ds_ring_lo <= plan->keep_ds_ring_valid)
                      ? plan->post_ds_ring_lo : plan->keep_ds_ring_valid;
    dst->ds_pending_ctx_start = 0u;
    dst->ds_pending_ctx_count = 0u;
    dst->in_prefill = 0u;
    dst->last_used = ++c->clock;
    c->active_slot = plan->slot;
}

void c1_cache_abort_prefill(C1Cache *c, uint32_t slot) {
    if (!c || slot >= c->n_slots)
        return;
    c1_clear_slot(&c->slots[slot]);
}

int c1_fd_cancelled(int fd) {
    if (fd < 0)
        return 0;
    struct {
        int fd;
        short events;
        short revents;
    } pfd;
    pfd.fd = fd;
    pfd.events = 0x2018; /* POLLERR (0x08) | POLLHUP (0x10) | POLLRDHUP (0x2000) */
    pfd.revents = 0;
    long r;
    __asm__ volatile("syscall"
                     : "=a"(r)
                     : "a"(7), "D"(&pfd), "S"(1UL), "d"(0UL)
                     : "rcx", "r11", "memory");
    if (r > 0 && (pfd.revents & 0x2038) != 0)
        return 1;
    return 0;
}

#ifndef C1_CACHE_CPU_ONLY
#if defined(MM_SPX_TP4) && defined(MM_BF16_ACT)

#define C1_N_GPUS           4u
#define C1_N_LAYERS         60u
#define C1_N_DRAFT_LAYERS   5u
#define C1_KSLOT_BYTES      4096u
#define C1_KFD_VRAM_PUBLIC  0xB0000001u
#define C1_KFD_VRAM_EXEC    (C1_KFD_VRAM_PUBLIC | 0x40000000u) /* 0xF0000001: PUBLIC | EXEC */
#define C1_SLOT_KV_BYTES    (1048576ULL * 256ULL)          /* 256 MiB per layer per slot */
#define C1_AUX_TAP_STRIDE   (6144ULL * 2ULL)               /* 12288 B per tap */
#define C1_DS_LAYER_STRIDE  (4096ULL * 256ULL)             /* 1 MiB per draft layer */
#define C1_KID_GQA          7u
#define C1_KID_SCORE        17u
#define C1_MAX_DISPATCH_KA  8u                             /* up to 1 KV + 2 aux + 2 ds */

typedef struct __attribute__((packed)) {
    uint64_t src_base0;
    uint64_t dst_base0;
    uint64_t src_base1;
    uint64_t dst_base1;
    uint64_t src_base2;
    uint64_t dst_base2;
    uint64_t layer_stride_b;
    uint32_t n_chunks;
    uint32_t n_layers;
    uint32_t start_row;
    uint32_t total_rows;
    uint32_t chunk_rows;
    uint32_t reserved;
} C1KaPrefixCopy;

_Static_assert(sizeof(C1KaPrefixCopy) == 80, "C1KaPrefixCopy size mismatch");

/* Layer table layout prefix (matches MiniMaxLayer in minimax_consts.inc) */
extern void *st_get_layer(uint32_t gpu, uint32_t layer_idx);
/* MiniMaxLayer byte offsets from minimax_consts.inc:
 * kv_cache_k, kv_cache_v, index_cache are patched via st_get_layer? No —
 * forward/decode/chunk read kernargs directly; we also keep MiniMaxLayer in sync. */

extern uint64_t kfd_mgpu_alloc_vram(uint32_t gpu, uint64_t size, uint32_t flags);
extern void kfd_mgpu_enqueue_sys(uint32_t gpu, uint64_t desc_va, uint64_t ka_va,
                                 uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
extern void kfd_mgpu_enqueue(uint32_t gpu, uint64_t desc_va, uint64_t ka_va,
                             uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
extern int64_t kfd_mgpu_sync_all(void);

extern const uint8_t g_prefix_copy_bin[];
extern const uint64_t g_prefix_copy_len;

extern uint32_t g_cache_slots;
extern uint64_t g_kv_k_pool[C1_N_GPUS];
extern uint64_t g_kv_v_pool[C1_N_GPUS];
extern uint64_t g_kv_ik_pool[C1_N_GPUS];
extern uint64_t g_kv_layer_stride_b;
extern uint64_t g_karg_base[C1_N_GPUS];
extern uint64_t g_patch_rope[C1_N_GPUS * C1_N_LAYERS];
extern uint64_t g_patch_gqa[C1_N_GPUS * C1_N_LAYERS];
extern int32_t g_last_block;
extern int32_t g_last_splits;

#ifdef MM_CHUNK_PREFILL
extern uint64_t g_chunk_ib[C1_N_GPUS];
extern uint64_t g_chunk_code[C1_N_GPUS];
extern uint32_t g_chunk_dw[2];
#endif

#ifdef MM_DSPARK
extern uint64_t g_dspark_aux[C1_N_GPUS];
extern uint64_t g_c1_aux_slots[C1_N_GPUS * C1_MAX_CACHE_SLOTS];
extern uint64_t g_patch_aux[C1_N_GPUS * 5u];
extern int dspark_select_slot(uint32_t slot);
extern int dspark_get_ring_pools(uint32_t slot, uint32_t gpu, uint64_t *k_pool, uint64_t *v_pool);
#endif

static int g_copy_ready;
static uint64_t g_copy_code[C1_N_GPUS];
static uint64_t g_copy_karg[C1_N_GPUS];

static void c1_flush_vram_wc(const uint64_t *vas, uint32_t ng) {
    __asm__ volatile("sfence" ::: "memory");
    uint32_t sink = 0u;
    for (uint32_t g = 0u; g < ng; g++) {
        if (vas[g])
            sink ^= *(const volatile uint32_t *)(uintptr_t)vas[g];
    }
    (void)sink;
    __asm__ volatile("lfence" ::: "memory");
}

int c1_kv_select_slot(uint32_t slot) {
    if (g_cache_slots <= 1u)
        return 0;
    if (slot >= g_cache_slots)
        return -1;
    if (!g_kv_k_pool[0] || !g_kv_v_pool[0] || !g_kv_ik_pool[0] || g_kv_layer_stride_b == 0u)
        return -2;

    uint64_t slot_off = (uint64_t)slot * C1_SLOT_KV_BYTES;
#ifdef MM_INT8_INDEX_K
    uint64_t ik_slot_off = (slot_off >> 1) + (slot_off >> 6);
    uint64_t ik_layer_stride = (g_kv_layer_stride_b >> 1) + (g_kv_layer_stride_b >> 6);
#else
    uint64_t ik_slot_off = slot_off;
    uint64_t ik_layer_stride = g_kv_layer_stride_b;
#endif

    for (uint32_t g = 0u; g < C1_N_GPUS; g++) {
        uint64_t k_pool = g_kv_k_pool[g] + slot_off;
        uint64_t v_pool = g_kv_v_pool[g] + slot_off;
        uint64_t ik_pool = g_kv_ik_pool[g] + ik_slot_off;

        for (uint32_t l = 0u; l < C1_N_LAYERS; l++) {
            uint64_t loff = (uint64_t)l * g_kv_layer_stride_b;
            uint64_t ik_loff = (uint64_t)l * ik_layer_stride;
            uint64_t k_va = k_pool + loff;
            uint64_t v_va = v_pool + loff;
            uint64_t ik_va = ik_pool + ik_loff;
            uint32_t idx = g * C1_N_LAYERS + l;

            /* 0. Keep MiniMaxLayer metadata in sync (offsets 0xD0, 0xD8, 0x130). */
            uint8_t *layer_rec = (uint8_t *)st_get_layer(g, l);
            if (layer_rec) {
                *(uint64_t *)(layer_rec + 0xD0u) = k_va;
                *(uint64_t *)(layer_rec + 0xD8u) = v_va;
                *(uint64_t *)(layer_rec + 0x130u) = ik_va;
            }

            /* 1. Patch QK-RoPE-KV kernarg (shared across 1-row, 8-row, and chunk streams).
             * g_patch_rope[idx] points to &rope_ka + 56 (pos). */
            uint64_t p_rope = g_patch_rope[idx];
            if (p_rope) {
                *(volatile uint64_t *)(uintptr_t)(p_rope - 32u) = k_va;   /* +24: kv_cache_k */
                *(volatile uint64_t *)(uintptr_t)(p_rope - 24u) = v_va;   /* +32: kv_cache_v */
                *(volatile uint64_t *)(uintptr_t)(p_rope + 168u) = ik_va; /* +224: index_cache */
            }

            /* 2. Patch index/GQA kernargs for 1-row and 8-row streams.
             * g_patch_gqa[idx] points to &idx_ka + 32 (pos). */
            uint64_t p_gqa = g_patch_gqa[idx];
            if (p_gqa) {
                *(volatile uint64_t *)(uintptr_t)(p_gqa - 16u) = k_va;    /* +16: kv_cache_k */
                *(volatile uint64_t *)(uintptr_t)(p_gqa - 8u) = v_va;     /* +24: kv_cache_v */
                *(volatile uint64_t *)(uintptr_t)(p_gqa + 40u) = ik_va;   /* +72: index_cache */
#ifdef MM_CHUNK_GQA
                /* Independent GQA record sits at idx_ka + 128 (p_gqa + 96). */
                *(volatile uint64_t *)(uintptr_t)(p_gqa + 112u) = k_va;   /* +128+16 */
                *(volatile uint64_t *)(uintptr_t)(p_gqa + 120u) = v_va;   /* +128+24 */
#endif
            }
        }

#ifdef MM_CHUNK_PREFILL
        /* 3. Patch chunk prefill stream's copied GQA (K/V at +16/+24) and SCORE (IK at +8)
         * kernarg records by walking g_chunk_ib[g]. (MERGE shares GQA's args pointer.) */
        if (g_chunk_ib[g] && g_chunk_code[g] && g_chunk_dw[0] > 0u) {
            const Packet *pkts = (const Packet *)(uintptr_t)g_chunk_ib[g];
            uint32_t n_pkts = g_chunk_dw[0] / 16u;
            uint64_t code_base = g_chunk_code[g];
            uint32_t l_gqa = 0u;
            uint32_t l_score = 0u;
            for (uint32_t i = 0u; i < n_pkts; i++) {
                uint64_t delta = (uint64_t)pkts[i].code - code_base;
                uint32_t kid = (uint32_t)(delta / C1_KSLOT_BYTES);
                if (kid == C1_KID_GQA && l_gqa < C1_N_LAYERS) {
                    uint64_t loff = (uint64_t)l_gqa * g_kv_layer_stride_b;
                    volatile uint64_t *ka64 = (volatile uint64_t *)(uintptr_t)pkts[i].args;
                    ka64[2] = k_pool + loff; /* +16: kv_cache_k */
                    ka64[3] = v_pool + loff; /* +24: kv_cache_v */
                    l_gqa++;
                } else if (kid == C1_KID_SCORE && l_score < C1_N_LAYERS) {
                    uint64_t ik_loff = (uint64_t)l_score * ik_layer_stride;
                    volatile uint64_t *ka64 = (volatile uint64_t *)(uintptr_t)pkts[i].args;
                    ka64[1] = ik_pool + ik_loff; /* +8: index_cache */
                    l_score++;
                }
            }
            if (l_gqa != C1_N_LAYERS || l_score != C1_N_LAYERS)
                return -3;
        }
#endif

#ifdef MM_DSPARK
        /* 4. Patch DSpark 5-tap auxiliary ring pointers (shared across all 3 streams). */
        uint64_t aux_base = g_c1_aux_slots[g * C1_MAX_CACHE_SLOTS + slot];
        if (aux_base) {
            g_dspark_aux[g] = aux_base;
            for (uint32_t tap = 0u; tap < 5u; tap++) {
                uint64_t p_aux = g_patch_aux[g * 5u + tap];
                if (p_aux) {
                    *(volatile uint64_t *)(uintptr_t)(p_aux - 24u) =
                        aux_base + (uint64_t)tap * C1_AUX_TAP_STRIDE;
                }
            }
        }
#endif
    }

    /* Force repatch of split counts and score grids on the next step. */
    g_last_block = -1;
    g_last_splits = -1;

    c1_flush_vram_wc(g_karg_base, C1_N_GPUS);

#ifdef MM_DSPARK
    if (dspark_select_slot(slot) != 0)
        return -4;
#endif
    return 0;
}

static int c1_copy_ensure_init(void) {
    if (g_copy_ready)
        return 0;
    if (g_prefix_copy_len == 0u || g_prefix_copy_len > C1_KSLOT_BYTES)
        return -1;
    for (uint32_t g = 0u; g < C1_N_GPUS; g++) {
        uint64_t cva = kfd_mgpu_alloc_vram(g, C1_KSLOT_BYTES + 4096u, C1_KFD_VRAM_EXEC);
        uint64_t kva = kfd_mgpu_alloc_vram(g, 4096u, C1_KFD_VRAM_PUBLIC);
        if (!cva || !kva)
            return -1;
        volatile uint8_t *dst = (volatile uint8_t *)(uintptr_t)cva;
        for (uint64_t b = 0u; b < g_prefix_copy_len; b++)
            dst[b] = g_prefix_copy_bin[b];
        for (uint64_t b = g_prefix_copy_len; b < C1_KSLOT_BYTES + 4096u; b++)
            dst[b] = 0u;
        g_copy_code[g] = cva;
        g_copy_karg[g] = kva;
    }
    c1_flush_vram_wc(g_copy_code, C1_N_GPUS);
    g_copy_ready = 1;
    return 0;
}

static void c1_write_ka(uint64_t ka_va, const C1KaPrefixCopy *src) {
    volatile C1KaPrefixCopy *d = (volatile C1KaPrefixCopy *)(uintptr_t)ka_va;
    d->src_base0 = src->src_base0;
    d->dst_base0 = src->dst_base0;
    d->src_base1 = src->src_base1;
    d->dst_base1 = src->dst_base1;
    d->src_base2 = src->src_base2;
    d->dst_base2 = src->dst_base2;
    d->layer_stride_b = src->layer_stride_b;
    d->n_chunks = src->n_chunks;
    d->n_layers = src->n_layers;
    d->start_row = src->start_row;
    d->total_rows = src->total_rows;
    d->chunk_rows = src->chunk_rows;
    d->reserved = src->reserved;
}

int c1_kv_copy_prefix_gpu(const C1CachePlan *plan) {
    if (!plan || plan->copy_from_slot == C1_NO_COPY || plan->copy_kv_tokens == 0u)
        return 0;
    uint32_t src_slot = plan->copy_from_slot;
    uint32_t dst_slot = plan->slot;
    if (src_slot == dst_slot)
        return 0;
    if (src_slot >= g_cache_slots || dst_slot >= g_cache_slots)
        return -1;
    if (!g_kv_k_pool[0] || !g_kv_v_pool[0] || !g_kv_ik_pool[0] || g_kv_layer_stride_b == 0u)
        return -2;
    if (c1_copy_ensure_init() != 0)
        return -3;

    uint64_t src_off = (uint64_t)src_slot * C1_SLOT_KV_BYTES;
    uint64_t dst_off = (uint64_t)dst_slot * C1_SLOT_KV_BYTES;
#ifdef MM_INT8_INDEX_K
    uint64_t ik_src_off = (src_off >> 1) + (src_off >> 6);
    uint64_t ik_dst_off = (dst_off >> 1) + (dst_off >> 6);
#else
    uint64_t ik_src_off = src_off;
    uint64_t ik_dst_off = dst_off;
#endif

    typedef struct {
        uint64_t ka_va;
        uint32_t grid_x;
    } C1CopyLaunch;
    C1CopyLaunch launches[C1_N_GPUS][C1_MAX_DISPATCH_KA];
    uint32_t n_launches[C1_N_GPUS];

    for (uint32_t g = 0u; g < C1_N_GPUS; g++) {
        uint32_t idx = 0u;
        uint64_t ka_base = g_copy_karg[g];

        /* 1. Target KV + index_k copy (3 planes, 60 layers, arbitrary non-128-aligned token count). */
        uint32_t kv_chunks = (plan->copy_kv_tokens + C1_KV_COPY_CHUNK - 1u) / C1_KV_COPY_CHUNK;
        C1KaPrefixCopy kv_ka = {
            g_kv_k_pool[g] + src_off,
            g_kv_k_pool[g] + dst_off,
            g_kv_v_pool[g] + src_off,
            g_kv_v_pool[g] + dst_off,
            g_kv_ik_pool[g] + ik_src_off,
            g_kv_ik_pool[g] + ik_dst_off,
            g_kv_layer_stride_b,
            kv_chunks,
            C1_N_LAYERS,
            0u,
            plan->copy_kv_tokens,
            C1_KV_COPY_CHUNK,
            0u
        };
        uint64_t ka_va = ka_base + (uint64_t)idx * 128u;
        c1_write_ka(ka_va, &kv_ka);
        launches[g][idx].ka_va = ka_va;
        launches[g][idx].grid_x = kv_chunks * C1_N_LAYERS * 32u;
        idx++;

#ifdef MM_DSPARK
        /* 2. Target 5-tap auxiliary ring copy (1 plane, 1-2 linear segments if 16384-slot ring wraps). */
        if (plan->copy_aux_hi > plan->copy_aux_lo) {
            uint64_t aux_src = g_c1_aux_slots[g * C1_MAX_CACHE_SLOTS + src_slot];
            uint64_t aux_dst = g_c1_aux_slots[g * C1_MAX_CACHE_SLOTS + dst_slot];
            if (aux_src && aux_dst) {
                uint32_t rem = plan->copy_aux_hi - plan->copy_aux_lo;
                if (rem > C1_AUX_RING_SLOTS)
                    rem = C1_AUX_RING_SLOTS;
                uint32_t cur = plan->copy_aux_lo & C1_AUX_RING_MASK;
                while (rem > 0u && idx < C1_MAX_DISPATCH_KA) {
                    uint32_t seg = C1_AUX_RING_SLOTS - cur;
                    if (seg > rem)
                        seg = rem;
                    uint32_t start_r = cur * C1_AUX_ROWS_PER_TOK;
                    uint32_t total_r = seg * C1_AUX_ROWS_PER_TOK;
                    uint32_t chunks = (total_r + C1_KV_COPY_CHUNK - 1u) / C1_KV_COPY_CHUNK;
                    C1KaPrefixCopy aux_ka = {
                        aux_src, aux_dst, 0u, 0u, 0u, 0u, 0u,
                        chunks, 1u, start_r, total_r, C1_KV_COPY_CHUNK, 0u
                    };
                    ka_va = ka_base + (uint64_t)idx * 128u;
                    c1_write_ka(ka_va, &aux_ka);
                    launches[g][idx].ka_va = ka_va;
                    launches[g][idx].grid_x = chunks * 32u;
                    idx++;
                    cur = (cur + seg) & C1_AUX_RING_MASK;
                    rem -= seg;
                }
            }
        }

        /* 3. Draft 5-layer KV ring copy (2 planes, 1-2 linear segments if ring wraps). */
        if (plan->copy_ds_hi > plan->copy_ds_lo) {
            uint64_t ds_k_src = 0u, ds_v_src = 0u, ds_k_dst = 0u, ds_v_dst = 0u;
            if (dspark_get_ring_pools(src_slot, g, &ds_k_src, &ds_v_src) == 0 &&
                dspark_get_ring_pools(dst_slot, g, &ds_k_dst, &ds_v_dst) == 0 &&
                ds_k_src && ds_v_src && ds_k_dst && ds_v_dst) {
                uint32_t rem = plan->copy_ds_hi - plan->copy_ds_lo;
                if (rem > C1_DSPARK_WINDOW)
                    rem = C1_DSPARK_WINDOW;
                uint32_t cur = plan->copy_ds_lo & (C1_DSPARK_WINDOW - 1u);
                while (rem > 0u && idx < C1_MAX_DISPATCH_KA) {
                    uint32_t seg = C1_DSPARK_WINDOW - cur;
                    if (seg > rem)
                        seg = rem;
                    uint32_t chunks = (seg + C1_DS_COPY_CHUNK - 1u) / C1_DS_COPY_CHUNK;
                    C1KaPrefixCopy ds_ka = {
                        ds_k_src, ds_k_dst, ds_v_src, ds_v_dst, 0u, 0u,
                        C1_DS_LAYER_STRIDE,
                        chunks, C1_N_DRAFT_LAYERS, cur, seg, C1_DS_COPY_CHUNK, 0u
                    };
                    ka_va = ka_base + (uint64_t)idx * 128u;
                    c1_write_ka(ka_va, &ds_ka);
                    launches[g][idx].ka_va = ka_va;
                    launches[g][idx].grid_x = chunks * C1_N_DRAFT_LAYERS * 32u;
                    idx++;
                    cur = (cur + seg) & (C1_DSPARK_WINDOW - 1u);
                    rem -= seg;
                }
            }
        }
#endif
        n_launches[g] = idx;
    }

    c1_flush_vram_wc(g_copy_karg, C1_N_GPUS);

    for (uint32_t g = 0u; g < C1_N_GPUS; g++) {
        for (uint32_t i = 0u; i < n_launches[g]; i++) {
            if (i == 0u) {
                kfd_mgpu_enqueue_sys(g, g_copy_code[g], launches[g][i].ka_va,
                                     launches[g][i].grid_x, 32u, 0u);
            } else {
                kfd_mgpu_enqueue(g, g_copy_code[g], launches[g][i].ka_va,
                                 launches[g][i].grid_x, 32u, 0u);
            }
        }
    }
    return (kfd_mgpu_sync_all() == 0) ? 0 : -5;
}

#else
int c1_kv_select_slot(uint32_t slot) {
    (void)slot;
    return 0;
}
int c1_kv_copy_prefix_gpu(const C1CachePlan *plan) {
    (void)plan;
    return -1;
}
#endif
#endif /* !C1_CACHE_CPU_ONLY */
